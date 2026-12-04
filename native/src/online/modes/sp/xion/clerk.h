// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online.modes.sp's copy of online/modes/nightop/roxanne.h's select cache swap, for the SP clerk in SBO Xion
// (online/modes/sp/xion/clerk.lua), free of Windows: tests/native/online/modes/sp/xion/clerk_test.cpp checks it against
// fake memory. The clerk's graph, Xion00_NPC_Barry_Test, plays a theater whose one section is the choice list
// TS_Xion_Barry_Choice_TEST: four test rows, Trade (Barry's shop), two SubQuest017 rows and End Conversation. SB does not
// read a list from the table when a dialogue starts: it reads a cache built before play, a TMap from a select list's
// name to the TArray of its row names, at the world singleton's (the global at 0x1470373d0, read by 0x141a98b54) +0xe0
// object's +0x5f0 (FUN_141b422d0: holder at 0x141b422f4, the find FUN_1417024c0 at 0x141b4230c, the element at
// elements + index * 0x28 at 0x141b42342, its value at element +8 at 0x141b42352, the names' data at value +8
// at 0x141b42470 and their count at value +0x10 at 0x141b4244f; each named row's fields are read live). Here the list's
// entry is pointed at a TArray of our four names alone: three unused test rows that clerk.lua relabels (Survival
// Protocol, Raid kiosk, Beta Seeds shop, their exec the graph's End Conversation, Success4), then Barry's own End
// Conversation row, which stays the last slot (the cancel input picks the last one). His three other rows (his shop and
// SubQuest017's templates) never show. All four of ours read priority 1, as his do.
// The new array is SB's GMalloc's (FMalloc at 0x1470703c0, read by 0x141a98b60), so SB may free it like its own: from
// the moment the entry points at it, it is SB's, reused only once off took it back, and an entry the game rebuilt
// meanwhile gets a new one. The old one is kept untouched, and off puts the old pointer, count and max back while the
// entry still points at ours. The entry is found again by name at each step (a rehash may move the map's elements),
// and it is changed only when it holds exactly the list's own four rows, in any order. The count does not change, so
// the writes need no order between pointer and count. They run on the game thread under the rows' gate (net mode 0,
// no logic task in flight), online/modes/sp/run_game.inc, under the clerk's own SEH latch.
#pragma once

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <string>

#include "game/memory.h"
#include "rows/rows.h"

namespace coop::spclerk {

constexpr uint64_t kImageBase = 0x140000000, kWorldAt = 0x1470373d0, kMapFind = 0x1417024c0;
constexpr size_t kHolder = 0xe0, kMap = 0x5f0;
constexpr uint64_t kReadMs = 250; // The game thread's look at the entry after the first ask.
// A map element: the list's name at +0, its TArray of row names at +0x10 (data), +0x18 (count), +0x1c (max).
constexpr size_t kStride = 0x28, kData = 0x10, kCount = 0x18, kMax = 0x1c;
// The list: its status line's word, its name in the cache, its own rows (in any order) and ours (in this order).
struct List {
  const char *word, *name;
  const char *const *theirs;
  int32_t their_count;
  const char *const *ours;
  int32_t our_count;
};
constexpr int32_t kMaxNames = 8;
constexpr const char *kTheirs[] = {"TS_Xion_Barry_Choice_TEST_1", "TS_Xion_Barry_Choice_TEST_2",
                                   "TS_Xion_Barry_Choice_TEST_3", "TS_Xion_Barry_Choice_TEST_4"};
// The SP rows of clerk.lua's ROWS, in its order, then Barry's End Conversation.
constexpr const char *kOurs[] = {"Test_TS_SYS01_Spotter_Choice_1", "Test_TS_SYS01_Spotter_Choice_2",
                                 "Test_TS_Emil_Choice_2", "TS_Xion_Barry_Choice_TEST_4"};
constexpr List kClerk{"spclerk", "TS_Xion_Barry_Choice_TEST", kTheirs, 4, kOurs, 4};
static_assert(kClerk.their_count <= kMaxNames && kClerk.our_count <= kMaxNames, "the list's names fit");

// What the entry holds: no world or cache yet, no entry for the list, ours, theirs (the list's own rows), or something
// else (changed by the game or another mod, never touched).
enum class Shape : uint8_t { unread, absent, ours, theirs, other };
// Why an ask did nothing: the cache unread, the list absent, the entry not the list's own, no FName, no allocation,
// or the gate shut for kGateTicks (busy, net, unread).
enum class Why : uint8_t { none, unread, absent, other, name, alloc, busy, net, gate };
inline const char *why_word(Why w) {
  static const char *const kWords[] = {"none", "unread", "absent", "other", "name", "alloc", "busy", "net", "gate"};
  return size_t(w) < sizeof kWords / sizeof *kWords ? kWords[size_t(w)] : "?";
}
inline const char *shape_word(Shape s) {
  static const char *const kWords[] = {"unread", "absent", "on", "off", "other"};
  return size_t(s) < sizeof kWords / sizeof *kWords ? kWords[size_t(s)] : "?";
}

// Ours, what the entry held before it pointed at ours, and whether the entry was left pointing at ours (no off since).
struct Swap {
  uint64_t ours = 0, old_data = 0;
  int32_t old_count = 0, old_max = 0;
  bool installed = false;
};

// Game: read(address, out, n) (false when unmapped), write(address, in, n), name(text, len, number) (FName's
// MakeWithNumber, 0 for none), find(map, name) (SB's FUN_1417024c0: the element's index, or -1), malloc(n) (SB's
// GMalloc, 0 for none).
template <class Game> uint64_t make(Game &g, const char *text) {
  const lion::NameParts p = lion::split_number(text); // FName's own split of a trailing number.
  return g.name(text, p.len, p.number);
}
// The address of the list's element in the cache, or 0 with shape unread or absent.
template <class Game> uint64_t element(Game &g, uint64_t base, const List &l, Shape &shape) {
  uint64_t world = 0, holder = 0, elements = 0;
  shape = Shape::unread;
  if (!g.read(base + (kWorldAt - kImageBase), &world, 8) || !game::plausible(world) ||
      !g.read(world + kHolder, &holder, 8) || !game::plausible(holder) || !g.read(holder + kMap, &elements, 8) ||
      !game::plausible(elements))
    return 0;
  const uint64_t list = make(g, l.name);
  const int32_t index = list ? g.find(holder + kMap, list) : -1;
  shape = Shape::absent;
  return index < 0 ? 0 : elements + uint64_t(index) * kStride;
}
// Whether names (count of them) are the list's own rows, each once in any order.
template <class Game> bool theirs(Game &g, const List &l, const uint64_t *names, int32_t count) {
  if (count != l.their_count)
    return false;
  bool seen[kMaxNames] = {};
  for (int32_t i = 0; i < count; ++i) {
    int32_t k = 0;
    while (k < count && (seen[k] || names[i] != make(g, l.theirs[k])))
      ++k;
    if (k == count || !names[i])
      return false;
    seen[k] = true;
  }
  return true;
}
// What the list's entry holds now.
template <class Game> Shape shape(Game &g, uint64_t base, const List &l, const Swap &s) {
  Shape at = Shape::unread;
  const uint64_t e = element(g, base, l, at);
  if (!e)
    return at;
  uint64_t data = 0, read[kMaxNames] = {};
  int32_t count = 0;
  if (!g.read(e + kData, &data, 8) || !g.read(e + kCount, &count, 4))
    return Shape::unread;
  // The names too: SB may hand a freed array of ours out again.
  if (s.ours && data == s.ours && count == l.our_count && g.read(data, read, 8 * size_t(count))) {
    int32_t i = 0;
    while (i < count && read[i] == make(g, l.ours[i]))
      ++i;
    if (i == count)
      return Shape::ours;
  }
  if (count != l.their_count || !game::plausible(data) || !g.read(data, read, 8 * size_t(count)) ||
      !theirs(g, l, read, count))
    return Shape::other;
  return Shape::theirs;
}
// On: the entry pointed at our names (reused after an off, a new array once the game rebuilt the entry). Why::none
// once it is ours.
template <class Game> Why arm(Game &g, uint64_t base, const List &l, Swap &s) {
  const Shape now = shape(g, base, l, s);
  if (now == Shape::ours)
    return Why::none;
  if (now != Shape::theirs)
    return now == Shape::unread ? Why::unread : now == Shape::absent ? Why::absent : Why::other;
  if (s.installed) // Theirs again with no off: the game rebuilt the entry, and its TArray freed ours or holds it.
    s.ours = 0, s.installed = false;
  uint64_t names[kMaxNames] = {};
  for (int32_t i = 0; i < l.our_count; ++i)
    if (!(names[i] = make(g, l.ours[i])))
      return Why::name;
  if (!s.ours && !(s.ours = g.malloc(8 * size_t(l.our_count))))
    return Why::alloc;
  Shape at = Shape::unread;
  const uint64_t e = element(g, base, l, at);
  g.write(s.ours, names, 8 * size_t(l.our_count));
  g.read(e + kData, &s.old_data, 8);
  g.read(e + kCount, &s.old_count, 4);
  g.read(e + kMax, &s.old_max, 4);
  g.write(e + kData, &s.ours, 8); // The pointer first: a reader in between reads its own count from ours.
  g.write(e + kCount, &l.our_count, 4);
  g.write(e + kMax, &l.our_count, 4);
  s.installed = true;
  return Why::none;
}
// Off: the list's own names back (the old pointer, count and max) while the entry still points at ours; true when it
// did.
template <class Game> bool disarm(Game &g, uint64_t base, const List &l, Swap &s) {
  if (!s.ours || shape(g, base, l, s) != Shape::ours)
    return false;
  Shape at = Shape::unread;
  const uint64_t e = element(g, base, l, at);
  g.write(e + kCount, &s.old_count, 4); // The count first: never more names than the array behind the pointer.
  g.write(e + kMax, &s.old_max, 4);
  g.write(e + kData, &s.old_data, 8);
  s.installed = false; // Ours again: the next on reuses it.
  return true;
}

// coop-status.txt's spclerk line (online/modes/sp/xion/clerk.lua reads it):
//   spclerk=<unread|absent|on|off|other> asks=<a> want=<on|off> why=<word>
//   spclerk=fault asks=<a> where=<text, maybe with spaces>
// The entry's shape as of the game thread's last look (every 250 ms after the first ask; off: the list's own rows),
// the asks it handled, what the last one wanted and why it did nothing (none: done).
struct Status {
  Shape shape = Shape::unread;
  uint32_t asks = 0;
  bool want = false;
  Why why = Why::none;
  bool faulted = false;
  std::string fault;
};
inline std::string status_line(const List &l, const Status &s) {
  if (s.faulted)
    return std::string(l.word) + "=fault asks=" + std::to_string(s.asks) + " where=" + s.fault;
  return std::string(l.word) + "=" + shape_word(s.shape) + " asks=" + std::to_string(s.asks) +
         " want=" + (s.want ? "on" : "off") + " why=" + why_word(s.why);
}

} // namespace coop::spclerk
