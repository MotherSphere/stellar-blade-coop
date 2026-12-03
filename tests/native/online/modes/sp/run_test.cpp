// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// coop sp start's native half (online/modes/sp/run.h): the guards (one case each: reads that pass every guard, with
// that guard's field changed), the back's plan in each trip state, the trip's steps, the stage map walk and the pick
// by word, the title list's newest slot, the screens, the answer word, the status line and the log lines. The walk,
// the list and the screens read a fake memory made of byte arrays. Stage names here are made up.
#include "online/modes/sp/run.h"

#include <array>
#include <cassert>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
#include <vector>

using namespace coop::sprun;

namespace {
constexpr uint32_t kNone = 0x1d; // NAME_None's index in these cases.
// On a co-op save, in game and playing on slot 2 (the newest), EVE there and alive, SB's save manager idle, not in a
// type-5 zone, no screen open.
Reads clear() {
  Reads r;
  r.ready = r.names = r.coop = r.logic = true;
  r.life = 1;
  r.flow = coop::travel::kInGame, r.phase = coop::travel::kPlaying, r.slot = 2, r.newest = 2;
  r.manager = 0x500000;
  return r;
}
// The same in the arena: the run on, a type-5 zone.
Reads arena() {
  Reads r = clear();
  r.run = 1, r.type5 = true;
  return r;
}
// SBO Xion: a type-5 zone with no run.
Reads xion() {
  Reads r = clear();
  r.type5 = true;
  return r;
}
// A fake memory: regions of bytes at addresses; a read outside every region fails.
struct Memory {
  std::map<uint64_t, std::vector<uint8_t>> at;
  template <class T> void put(uint64_t where, T v) {
    for (auto &[start, bytes] : at)
      if (where >= start && where + sizeof v <= start + bytes.size()) {
        std::memcpy(bytes.data() + (where - start), &v, sizeof v);
        return;
      }
    assert(!"put outside every region");
  }
  bool read(uint64_t where, void *out, size_t n) const {
    for (const auto &[start, bytes] : at)
      if (where >= start && where + n <= start + bytes.size()) {
        std::memcpy(out, bytes.data() + (where - start), n);
        return true;
      }
    return false;
  }
  auto reader() const {
    return [this](uint64_t a, void *o, size_t n) { return read(a, o, n); };
  }
};
constexpr uint64_t kMap = 0x100000, kData = 0x200000, kHeapBits = 0x300000;
// A map of count elements, all set unless cleared, with inline or heap bits. Element i's key is 0x1000 + i; odd ones
// name an alias, every third holds one row, so 0, 1, 3 are usable and 2 is not.
Memory map_of(int32_t count, int32_t numbits, bool heap, std::vector<int> cleared = {}) {
  Memory m;
  m.at[kMap] = std::vector<uint8_t>(0x30);
  m.at[kData] = std::vector<uint8_t>(size_t(count) * kElement);
  m.at[kHeapBits] = std::vector<uint8_t>(64);
  m.put<uint64_t>(kMap, kData);
  m.put<int32_t>(kMap + kMapNum, count);
  m.put<uint64_t>(kMap + kMapHeapBits, heap ? kHeapBits : 0);
  m.put<int32_t>(kMap + kMapNumBits, numbits);
  const uint64_t bits = heap ? kHeapBits : kMap + kMapInlineBits;
  for (int32_t i = 0; i < numbits; ++i) {
    bool set = true;
    for (int c : cleared)
      set = set && c != i;
    if (set) {
      uint32_t word = 0;
      m.read(bits + uint64_t(i >> 5) * 4, &word, sizeof word);
      m.put<uint32_t>(bits + uint64_t(i >> 5) * 4, word | 1u << (i & 31));
    }
  }
  for (int32_t i = 0; i < count; ++i) {
    const uint64_t e = kData + uint64_t(i) * kElement;
    m.put<uint64_t>(e + kElemKey, 0x1000 + uint64_t(i));
    m.put<uint64_t>(e + kElemAlias, i % 2 ? 0x2000 + uint64_t(i) : kNone);
    m.put<int32_t>(e + kElemRowCount, i % 3 == 0 ? 1 : 0);
  }
  return m;
}
size_t walk(const Memory &m, Stage *out, size_t cap, uint32_t &seen) {
  return walk_map(m.reader(), kMap, kNone, out, cap, seen);
}
// Made-up key texts: 0x1000 "Stage_A", 0x1001 "stage_b", 0x1002 "Stage_C", 0x1003 "Stage_B_0" (a number suffix),
// 0x1004 a text that does not read.
bool text(uint64_t key, char *out, size_t cap) {
  const char *t = key == 0x1000 ? "Stage_A" : key == 0x1001 ? "stage_b" : key == 0x1002 ? "Stage_C"
                  : key == 0x1003 ? "Stage_B_0" : nullptr;
  if (!t || std::strlen(t) >= cap)
    return false;
  std::snprintf(out, cap, "%s", t);
  return true;
}
constexpr uint64_t kList = 0x600000;
// A title slot list of n entries: (time a, time b, slot number) each.
Memory list_of(std::vector<std::array<int64_t, 3>> entries) {
  Memory m;
  m.at[kList] = std::vector<uint8_t>(entries.size() * kListStride + 8);
  for (size_t i = 0; i < entries.size(); ++i) {
    const uint64_t e = kList + i * kListStride;
    m.put<int64_t>(e + kListTimeA, entries[i][0]);
    m.put<int64_t>(e + kListTimeB, entries[i][1]);
    m.put<int32_t>(e + kListSlot, int32_t(entries[i][2]));
  }
  return m;
}
constexpr uint64_t kManager = 0x700000, kScreens = 0x710000, kDeathAt = 0x720000, kResultsAt = 0x730000,
                   kOtherAt = 0x740000, kDeathVt = 0x7f0000, kResultsVt = 0x7f0100;
// A UI manager: a null entry, another screen, then the death and the result screens when asked. Each entry sits at
// +0x80 of its controller's block.
Memory ui_of(int death, int results) {
  Memory m;
  m.at[kManager] = std::vector<uint8_t>(0x20);
  m.at[kScreens] = std::vector<uint8_t>(5 * 8);
  for (uint64_t c : {kDeathAt, kResultsAt, kOtherAt})
    m.at[c] = std::vector<uint8_t>(0x100);
  m.put<uint64_t>(kManager + kUiList, kScreens);
  int32_t count = 2;
  m.put<uint64_t>(kScreens + 8, kOtherAt + 0x80);
  m.put<uint64_t>(kOtherAt + 0x80 + kUiController, kOtherAt);
  m.put<uint64_t>(kOtherAt, 0x7f0200);
  if (death >= 0) {
    m.put<uint64_t>(kScreens + 8 * count++, kDeathAt + 0x80);
    m.put<uint64_t>(kDeathAt + 0x80 + kUiController, kDeathAt);
    m.put<uint64_t>(kDeathAt, kDeathVt);
    m.put<uint8_t>(kDeathAt + kDeathState, uint8_t(death));
  }
  if (results >= 0) {
    m.put<uint64_t>(kScreens + 8 * count++, kResultsAt + 0x80);
    m.put<uint64_t>(kResultsAt + 0x80 + kUiController, kResultsAt);
    m.put<uint64_t>(kResultsAt, kResultsVt);
    m.put<int32_t>(kResultsAt + kResultsState, results);
  }
  m.put<int32_t>(kManager + kUiCount, count);
  return m;
}
Screens screens_of(const Memory &m) { return screens(m.reader(), kManager, kDeathVt, kResultsVt); }
} // namespace

int main() {
  // ---- coop sp start's guards, in their order ----
  assert(start_guard(clear(), true) == Why::none);
  Reads r = clear();
  r.ready = false;
  assert(start_guard(r, true) == Why::client);
  r = clear(), r.names = false;
  assert(start_guard(r, true) == Why::names);
  r = clear(), r.coop = false;
  assert(start_guard(r, true) == Why::coop);
  r = clear(), r.slot = r.newest = -1;
  assert(start_guard(r, true) == Why::slot);
  r = clear(), r.slot = r.newest = coop::slot::kSlots;
  assert(start_guard(r, true) == Why::slot);
  r = clear(), r.newest = 1; // Another slot is the title's newest: preset 0 would load its loadout.
  assert(start_guard(r, true) == Why::newest);
  r = clear(), r.newest = -1; // An empty title list.
  assert(start_guard(r, true) == Why::newest);
  r = clear(), r.run = 1;
  assert(start_guard(r, true) == Why::run);
  r = clear(), r.retry = 1;
  assert(start_guard(r, true) == Why::retry);
  r = clear(), r.flow = 1;
  assert(start_guard(r, true) == Why::flow);
  r = clear(), r.phase = 7;
  assert(start_guard(r, true) == Why::phase);
  r = clear(), r.warp = 1;
  assert(start_guard(r, true) == Why::warp);
  r = clear(), r.camp = 1;
  assert(start_guard(r, true) == Why::camp);
  r = clear(), r.reload = 1;
  assert(start_guard(r, true) == Why::reload);
  r = clear(), r.logic = false;
  assert(start_guard(r, true) == Why::logic);
  r = clear(), r.theater = true;
  assert(start_guard(r, true) == Why::theater);
  r = clear(), r.photo = true;
  assert(start_guard(r, true) == Why::photo);
  // EVE down (2 Coma, 3 Dead, 4 Despawn, 5 Destroy): SB's save would write her so and the way back would load it.
  for (int32_t life : {2, 3, 4, 5}) {
    r = clear(), r.life = life;
    assert(start_guard(r, true) == Why::dying);
  }
  for (int32_t life : {1, 6}) {
    r = clear(), r.life = life;
    assert(start_guard(r, true) == Why::none);
  }
  // The death screen past its state 0, whatever the life read says.
  for (int state : {1, 2, 3, 4, 5, 7, 8, 9}) {
    r = clear(), r.death = state;
    assert(start_guard(r, true) == Why::dying);
  }
  r = clear(), r.death = 0;
  assert(start_guard(r, true) == Why::none);
  r = clear(), r.death = 0, r.life = 3; // State 0 before the dead animation: EVE is already dead.
  assert(start_guard(r, true) == Why::dying);
  r = clear(), r.source = 1; // The way back refuses a reload from another source: the trip could not come back.
  assert(start_guard(r, true) == Why::source);
  r = clear(), r.no_save = 1;
  assert(start_guard(r, true) == Why::nosave);
  r = clear(), r.save_block = 1; // Byte +0xa18: SB's own deferred save refuses.
  assert(start_guard(r, true) == Why::nosave);
  r = clear(), r.zone_nosave = true;
  assert(start_guard(r, true) == Why::nosave);
  r = clear(), r.type5 = true;
  assert(start_guard(r, true) == Why::inzone);
  r = clear(), r.manager = 0;
  assert(start_guard(r, true) == Why::manager);
  r = clear(), r.queue = 1; // A save is written: the start's own save would wait behind it.
  assert(start_guard(r, true) == Why::queue);
  assert(start_guard(clear(), false) == Why::key);
  // A start while a trip is on.
  assert(trip_refusal(Trip::idle) == Why::none);
  assert(trip_refusal(Trip::returned) == Why::none);
  assert(trip_refusal(Trip::left) == Why::none);
  assert(trip_refusal(Trip::saving) == Why::busy);
  assert(trip_refusal(Trip::back) == Why::busy);
  assert(trip_refusal(Trip::started) == Why::run);
  assert(trip_refusal(Trip::arrived) == Why::run);

  // ---- coop sp back from a run ----
  assert(trip_guard(arena(), 2) == Why::none);
  r = arena(), r.ready = false;
  assert(trip_guard(r, 2) == Why::client);
  assert(trip_guard(arena(), 3) == Why::slot);
  r = arena(), r.slot = -1;
  assert(trip_guard(r, -1) == Why::slot);
  // The death screen: only its prompts (2), or no death state (0).
  for (int state : {1, 3, 4, 5, 7, 8, 9}) {
    r = arena(), r.death = state;
    assert(trip_guard(r, 2) == Why::dying);
  }
  r = arena(), r.death = kDeathPrompt;
  assert(trip_guard(r, 2) == Why::none);
  r = arena(), r.death = 0;
  assert(trip_guard(r, 2) == Why::none);
  r = arena(), r.death = 0, r.life = 3; // State 0 before the dead animation: EVE is already dead.
  assert(trip_guard(r, 2) == Why::dying);
  r = arena(), r.life = 3; // EVE dead with no death screen in the list.
  assert(trip_guard(r, 2) == Why::dying);
  r = arena(), r.death = kDeathPrompt, r.life = 3; // The prompts while EVE is dead: the back acts.
  assert(trip_guard(r, 2) == Why::none);
  // The result screen: not in its Retry, Exit or closing state.
  for (int state : {3, 4, 5}) {
    r = arena(), r.results = state;
    assert(trip_guard(r, 2) == Why::exiting);
  }
  for (int state : {0, 1, 2, 6}) {
    r = arena(), r.results = state;
    assert(trip_guard(r, 2) == Why::none);
  }
  r = arena(), r.phase = 7;
  assert(trip_guard(r, 2) == Why::phase);
  r = arena(), r.camp = 1; // A respawn was asked on the death screen.
  assert(trip_guard(r, 2) == Why::camp);
  r = arena(), r.reload = 1;
  assert(trip_guard(r, 2) == Why::reload);
  r = arena(), r.theater = true;
  assert(trip_guard(r, 2) == Why::theater);
  r = arena(), r.photo = true;
  assert(trip_guard(r, 2) == Why::photo);
  r = arena(), r.source = 1;
  assert(trip_guard(r, 2) == Why::source);
  r = arena(), r.run = 0;
  assert(trip_guard(r, 2) == Why::notrun);
  r = arena(), r.type5 = false; // The warp has not arrived yet.
  assert(trip_guard(r, 2) == Why::notarena);
  // ---- coop sp back out of SBO Xion ----
  assert(xion_guard(xion()) == Why::none);
  r = xion(), r.coop = false;
  assert(xion_guard(r) == Why::coop);
  r = xion(), r.slot = -1;
  assert(xion_guard(r) == Why::slot);
  r = xion(), r.flow = 1;
  assert(xion_guard(r) == Why::flow);
  r = xion(), r.source = 1;
  assert(xion_guard(r) == Why::source);

  // ---- The back's plan in each trip state ----
  Plan p = back_plan(arena(), Trip::arrived, 2);
  assert(p.why == Why::none && p.call == Call::trip);
  p = back_plan(arena(), Trip::started, 2); // Arrived by the reads, not yet by the watch.
  assert(p.why == Why::none && p.call == Call::trip);
  r = arena(), r.death = 1;
  p = back_plan(r, Trip::arrived, 2);
  assert(p.why == Why::dying && p.call == Call::none);
  r = arena(), r.death = 0, r.life = 3;
  p = back_plan(r, Trip::arrived, 2);
  assert(p.why == Why::dying && p.call == Call::none);
  p = back_plan(arena(), Trip::saving, 2);
  assert(p.why == Why::busy && p.call == Call::none);
  p = back_plan(arena(), Trip::back, 2); // Asked again while the reload runs: accepted, no second call.
  assert(p.why == Why::none && p.call == Call::none);
  p = back_plan(clear(), Trip::returned, 2); // Asked again once back: accepted, no call.
  assert(p.why == Why::none && p.call == Call::none);
  p = back_plan(clear(), Trip::left, 2);
  assert(p.why == Why::left && p.call == Call::none);
  p = back_plan(clear(), Trip::idle, -1); // A new game run never reloads by itself.
  assert(p.why == Why::nostart && p.call == Call::none);
  for (Trip t : {Trip::idle, Trip::returned, Trip::left}) { // SBO Xion: the reload alone, whatever came before.
    p = back_plan(xion(), t, -1);
    assert(p.why == Why::none && p.call == Call::xion);
  }
  r = xion(), r.theater = true;
  p = back_plan(r, Trip::idle, -1);
  assert(p.why == Why::theater && p.call == Call::none);
  r = arena(); // A run the game itself started (no trip of ours): never touched.
  p = back_plan(r, Trip::idle, -1);
  assert(p.why == Why::nostart && p.call == Call::none);
  r = xion(), r.ready = false;
  p = back_plan(r, Trip::idle, -1);
  assert(p.why == Why::nostart && p.call == Call::none);

  // ---- The trip's steps ----
  bool saw = false;
  using coop::travel::kInGame;
  using coop::travel::kPlaying;
  assert(run_step(Trip::started, saw, 1, kInGame, kPlaying, true) == Trip::started && !saw); // No travel seen yet.
  assert(run_step(Trip::started, saw, 1, kInGame, 7, false) == Trip::started && saw);        // The warp's phases.
  assert(run_step(Trip::started, saw, 1, kInGame, kPlaying, false) == Trip::started);        // EVE not there yet.
  assert(run_step(Trip::started, saw, 1, kInGame, kPlaying, true) == Trip::arrived);
  saw = false;
  assert(run_step(Trip::started, saw, 1, 1, kPlaying, false) == Trip::started && saw); // A flow change counts too.
  saw = false;
  assert(run_step(Trip::started, saw, 0, kInGame, 7, false) == Trip::left); // The run dropped before the arena.
  assert(run_step(Trip::arrived, saw, 1, kInGame, kPlaying, true) == Trip::arrived);
  assert(run_step(Trip::arrived, saw, 0, kInGame, kPlaying, true) == Trip::left); // SB's own exit.
  for (Trip t : {Trip::idle, Trip::saving, Trip::back, Trip::returned, Trip::left}) // Our own nine writes are no leave.
    assert(run_step(t, saw, 0, kInGame, kPlaying, true) == t);
  using Step = coop::sbo::ReloadWatch::Step;
  assert(back_step(Step::wait, 1) == Trip::back);
  assert(back_step(Step::done, kInGame) == Trip::returned);
  assert(back_step(Step::timeout, kInGame) == Trip::back); // Late, still watched.
  assert(back_step(Step::timeout, 0) == Trip::left);       // On the title.
  assert(back_step(Step::timeout, 1) == Trip::left);       // In the lobby flow.

  // ---- The stage map ----
  Stage found[kMaxStages];
  uint32_t seen = 0;
  Memory m = map_of(5, 5, false);
  assert(walk(m, found, kMaxStages, seen) == 5 && seen == 5);
  assert(found[0].key == 0x1000 && found[0].ok);  // Even, one row.
  assert(found[1].key == 0x1001 && found[1].ok);  // Odd: an alias.
  assert(found[2].key == 0x1002 && !found[2].ok); // Even, no row.
  assert(found[3].key == 0x1003 && found[3].ok);
  m = map_of(40, 40, true, {1, 33});
  assert(walk(m, found, kMaxStages, seen) == 38 && seen == 38 && found[1].key == 0x1002 && found[32].key == 0x1022);
  assert(walk(m, found, 4, seen) == 4 && seen == 38); // Past the cap: counted, not kept.
  m = map_of(5, 5, false);
  m.put<uint64_t>(kMap, 0); // No data.
  assert(walk(m, found, kMaxStages, seen) == 0);
  m = map_of(5, 5, false);
  m.put<int32_t>(kMap + kMapNum, 0); // Empty.
  assert(walk(m, found, kMaxStages, seen) == 0 && seen == 0);
  m = map_of(5, 5, false);
  m.put<uint64_t>(kMap + kMapHeapBits, 0x123); // Heap bits that are no pointer.
  assert(walk(m, found, kMaxStages, seen) == 0);
  assert(walk(Memory{}, found, kMaxStages, seen) == 0); // The map does not read.
  // The pick by word: case ignored, exactly one, usable.
  m = map_of(5, 5, false);
  const size_t n = walk(m, found, kMaxStages, seen);
  uint64_t key = 0;
  assert(pick(found, n, "Stage_A", text, key) && key == 0x1000);
  key = 0;
  assert(pick(found, n, "STAGE_a", text, key) && key == 0x1000);
  assert(pick(found, n, "Stage_B", text, key) && key == 0x1001);
  assert(!pick(found, n, "Stage_C", text, key)); // Not usable.
  assert(!pick(found, n, "Stage_D", text, key)); // Missing.
  assert(!pick(found, n, "Stage_B_", text, key));
  assert(pick(found, n, "Stage_B_0", text, key) && key == 0x1003); // The suffixed key only by its whole text.
  assert(!pick(found, n, "", text, key));
  assert(!pick(found, 0, "Stage_A", text, key)); // An empty map.
  Stage twice[2] = {{0x1000, true}, {0x1000, true}};
  assert(!pick(twice, 2, "Stage_A", text, key)); // Two stages with one word: no pick.
  assert(same_word("Ab_9", "aB_9") && !same_word("Ab", "Ab_") && !same_word("a[", "A{"));

  // ---- The title list's newest slot ----
  const auto newest = [](const Memory &l, int32_t count) { return newest_slot(l.reader(), kList, count); };
  Memory l = list_of({{100, 50, 0}, {300, 400, 3}, {200, 100, 1}});
  assert(newest(l, 3) == 3);
  l = list_of({{100, 500, 0}, {300, 400, 3}}); // The larger of the two times counts.
  assert(newest(l, 2) == 0);
  l = list_of({{100, 0, 4}, {0, 100, 2}}); // A tie keeps the first.
  assert(newest(l, 2) == 4);
  l = list_of({{100, 0, 1}});
  assert(newest(l, 1) == 1);
  assert(newest(l, 0) == -1);              // Empty: SB returns -1 too.
  assert(newest(l, kMaxListed + 1) == -1); // Not SB's list.
  assert(newest(l, 2) == -1);              // A read past the list fails.
  assert(newest_slot(l.reader(), 0, 1) == -1);

  // ---- The screens ----
  Screens s = screens_of(ui_of(-1, -1));
  assert(s.death == -1 && s.results == -1 && std::string(ended_word(s)) == "none");
  s = screens_of(ui_of(2, -1));
  assert(s.death == 2 && s.results == -1 && std::string(ended_word(s)) == "death");
  s = screens_of(ui_of(0, -1)); // The death screen with no death state: no end.
  assert(s.death == 0 && std::string(ended_word(s)) == "none");
  s = screens_of(ui_of(-1, 4));
  assert(s.death == -1 && s.results == 4 && std::string(ended_word(s)) == "results");
  s = screens_of(ui_of(9, 2));
  assert(s.death == 9 && s.results == 2 && std::string(ended_word(s)) == "death");
  assert(screens(Memory{}.reader(), kManager, kDeathVt, kResultsVt).death == -1);
  assert(screens(ui_of(2, 2).reader(), 0, kDeathVt, kResultsVt).death == -1); // No manager.
  Memory u = ui_of(2, -1);
  u.put<int32_t>(kManager + kUiCount, kMaxScreens + 1); // Not SB's list.
  assert(screens_of(u).death == -1);

  // ---- The request's verb: 1 list, 2 start, 3 back; any other number is no verb (never a way back) ----
  assert(verb_of(1) == Verb::list && verb_of(2) == Verb::start && verb_of(3) == Verb::back);
  for (int n : {0, 4, 255})
    assert(verb_of(uint8_t(n)) == Verb::none);

  // ---- The answer word, the status line, the log ----
  Answer a;
  a.asks = 7, a.verb = Verb::back, a.why = Why::notarena;
  const Answer b = unpack(pack(a));
  assert(b.asks == 7 && b.verb == Verb::back && b.why == Why::notarena);
  assert(std::string(why_word(Why::stuck)) == "stuck" && std::string(why_word(Why::none)) == "none");
  assert(std::string(why_word(Why::verb)) == "verb");
  Snap snap;
  Steps t;
  assert(status_line(0, false, "", snap, t) == "sprun=off");
  assert(status_line(pack(a), true, "SB+0x1 (x)", snap, t) == "sprun=fault asks=7 where=SB+0x1 (x)");
  a.verb = Verb::start, a.why = Why::newest;
  assert(status_line(pack(a), false, "", snap, t) ==
         "sprun=start asks=7 why=newest tier=- saved=0 start=- arrived=0 back=- returned=0 left=0 ended=none newest=- "
         "slot=- held=-");
  t.tier = 3, t.saved = true, t.start = 1, t.arrived = true, t.back = 1, t.returned = true;
  snap.newest = 2, snap.slot = 2, snap.keep = 1, snap.screens.death = 2;
  a.verb = Verb::back, a.why = Why::none;
  assert(status_line(pack(a), false, "", snap, t) ==
         "sprun=back asks=7 why=none tier=3 saved=1 start=1 arrived=1 back=1 returned=1 left=0 ended=death newest=2 "
         "slot=2 held=1");
  t.left = true, t.back = 0;
  const std::string line = status_line(pack(a), false, "", snap, t);
  assert(line.find(" back=0 ") != std::string::npos && line.find(" left=1 ") != std::string::npos);
  // Every key is letters only (core/enemy.lua's parse takes " (%a+)=(%S+)").
  for (size_t at = line.find(' '); at != std::string::npos; at = line.find(' ', at + 1)) {
    const size_t eq = line.find('=', at);
    for (size_t k = at + 1; k < eq; ++k)
      assert((line[k] >= 'a' && line[k] <= 'z'));
  }
  Steps none;
  a.verb = Verb::start, a.why = Why::key;
  assert(describe(a, none, 0) == "sprun start: refused key");
  a.why = Why::none;
  assert(describe(a, none, 0) == "sprun start: saved, SB's entry returned 1: the warp is queued");
  a.verb = Verb::back;
  assert(describe(a, none, 0) == "sprun back: SB's reload is under way");
  none.returned = true;
  assert(describe(a, none, 0) == "sprun back: EVE is back on the co-op save");
  a.why = Why::stuck;
  assert(describe(a, none, 0).find("quit to the title without saving") != std::string::npos);
  a.verb = Verb::list, a.why = Why::none;
  assert(describe(a, none, 27) == "sprun list: 27 stages");
  assert(list_line(3, "Stage_A", true) == "sprun list 3: Stage_A usable=1");
  std::puts("sprun_test: ok");
  return 0;
}
