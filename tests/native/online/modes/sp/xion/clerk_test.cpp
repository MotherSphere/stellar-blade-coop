// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online.modes.sp's copy of tests/native/online/modes/nightop/roxanne_test.cpp, for the SP clerk's choice list
// (online/modes/sp/xion/clerk.h) against fake memory laid out like the pinned build: the world global, its +0xe0
// holder, the TMap's elements at +0x5f0, Barry's test list among others. Its four rows are checked as a set in the cache's own
// order; on points the entry at our four names alone (three SP rows, then Barry's End Conversation), off puts the old
// pointer, count and max back; a moved element array, an entry the game changed and reads that fail.
#include "online/modes/sp/xion/clerk.h"

#include <cassert>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
#include <vector>

using namespace coop::spclerk;

namespace {
constexpr uint64_t kBase = 0x7ff600000000, kWorld = 0x20000, kHolderAt = 0x30000, kElements = 0x40000,
                   kTheirNames = 0x50000, kHeap = 0x60000;

struct Game {
  std::map<uint64_t, std::vector<uint8_t>> regions;
  std::map<std::pair<std::string, uint32_t>, uint32_t> interned;
  std::vector<uint64_t> writes;
  int mallocs = 0;
  bool no_memory = false;
  uint64_t next = kHeap;

  void map(uint64_t at, size_t n) { regions[at].assign(n, 0); }
  uint8_t *at(uint64_t a, size_t n) {
    auto r = regions.upper_bound(a);
    if (r == regions.begin())
      return nullptr;
    --r;
    return a + n <= r->first + r->second.size() ? r->second.data() + (a - r->first) : nullptr;
  }
  template <class T> void put(uint64_t a, T v) { std::memcpy(at(a, sizeof v), &v, sizeof v); }
  template <class T> T get(uint64_t a) {
    T v;
    std::memcpy(&v, at(a, sizeof v), sizeof v);
    return v;
  }
  bool read(uint64_t a, void *out, size_t n) {
    const uint8_t *p = at(a, n);
    if (p)
      std::memcpy(out, p, n);
    return p;
  }
  void write(uint64_t a, const void *in, size_t n) {
    uint8_t *p = at(a, n);
    assert(p);
    std::memcpy(p, in, n);
    writes.push_back(a);
  }
  uint64_t name(const char *text, size_t len, uint32_t number) {
    const std::string s(text, len);
    auto it = interned.find({s, number});
    if (it == interned.end())
      it = interned.emplace(std::make_pair(s, number), uint32_t(interned.size() + 1)).first;
    return uint64_t(number) << 32 | it->second;
  }
  uint64_t name(const char *text) {
    const coop::lion::NameParts p = coop::lion::split_number(text);
    return name(text, p.len, p.number);
  }
  uint64_t elements_at = kElements;
  int32_t count = 0;
  int32_t find(uint64_t map, uint64_t key) {
    assert(map == kHolderAt + kMap);
    for (int32_t i = 0; i < count; ++i)
      if (get<uint64_t>(elements_at + uint64_t(i) * kStride) == key)
        return i;
    return -1;
  }
  uint64_t malloc(size_t n) {
    if (no_memory)
      return 0;
    ++mallocs;
    const uint64_t p = next;
    map(p, n);
    next += 0x1000;
    return p;
  }
};

// The cache with three entries, Barry's second, holding his four rows in reverse order.
Game cache() {
  Game g;
  g.map(kBase + (kWorldAt - kImageBase), 8);
  g.put(kBase + (kWorldAt - kImageBase), kWorld);
  g.map(kWorld, 0x100);
  g.put(kWorld + kHolder, kHolderAt);
  g.map(kHolderAt, 0x700);
  g.put(kHolderAt + kMap, kElements);
  g.map(kElements, 3 * kStride);
  g.count = 3;
  g.put(kElements, g.name("TS_Xion_Roxane_Choice"));
  g.put(kElements + kStride, g.name(kClerk.name));
  g.put(kElements + 2 * kStride, g.name("TS_GoToTest"));
  g.map(kTheirNames, 32);
  for (int32_t i = 0; i < 4; ++i)
    g.put(kTheirNames + 8 * uint64_t(i), g.name(kClerk.theirs[3 - i]));
  g.put(kElements + kStride + kData, kTheirNames);
  g.put<int32_t>(kElements + kStride + kCount, 4);
  g.put<int32_t>(kElements + kStride + kMax, 4);
  return g;
}
constexpr uint64_t kEntry = kElements + kStride;
} // namespace

int main() {
  // The list and its rows: never Night Operation's or Matrix XIII's rows; Barry's End Conversation stays the last.
  {
    assert(!std::strcmp(kClerk.word, "spclerk") && !std::strcmp(kClerk.name, "TS_Xion_Barry_Choice_TEST"));
    assert(kClerk.their_count == 4 && kClerk.our_count == 4);
    assert(!std::strcmp(kClerk.ours[3], "TS_Xion_Barry_Choice_TEST_4"));
    for (int32_t i = 0; i < kClerk.our_count; ++i)
      for (const char *taken : {"Temp_TS_Select_Test_1", "Temp_TS_Select_Test_2", "Temp_TS_Select_Test_3",
                                "TS_GoToTest_1", "TS_GoToTest_2"})
        assert(std::strcmp(kClerk.ours[i], taken));
    Game g;
    assert(make(g, "TS_Xion_Barry_Choice_TEST_4") == g.name("TS_Xion_Barry_Choice_TEST", 25, 5));
  }
  // Off: his four rows; on: our four names alone in a GMalloc array; the old pointer, count and max kept.
  {
    Game g = cache();
    Swap s;
    assert(shape(g, kBase, kClerk, s) == Shape::theirs);
    assert(arm(g, kBase, kClerk, s) == Why::none && g.mallocs == 1 && s.ours == kHeap && s.old_data == kTheirNames &&
           s.old_count == 4 && s.old_max == 4);
    assert(g.get<uint64_t>(kEntry + kData) == kHeap && g.get<int32_t>(kEntry + kCount) == 4 &&
           g.get<int32_t>(kEntry + kMax) == 4);
    for (int32_t i = 0; i < kClerk.our_count; ++i)
      assert(g.get<uint64_t>(kHeap + 8 * uint64_t(i)) == g.name(kClerk.ours[i]));
    for (const uint64_t w : g.writes)
      assert(w - kTheirNames >= 32); // His old array is never written.
    assert(shape(g, kBase, kClerk, s) == Shape::ours);
    g.writes.clear();
    assert(arm(g, kBase, kClerk, s) == Why::none && g.writes.empty() && g.mallocs == 1); // A second on: nothing.
    assert(disarm(g, kBase, kClerk, s));
    assert(g.get<uint64_t>(kEntry + kData) == kTheirNames && g.get<int32_t>(kEntry + kCount) == 4 &&
           g.get<int32_t>(kEntry + kMax) == 4 && shape(g, kBase, kClerk, s) == Shape::theirs);
    assert(g.writes.size() >= 3 && g.writes[g.writes.size() - 3] == kEntry + kCount &&
           g.writes.back() == kEntry + kData);
    assert(!disarm(g, kBase, kClerk, s)); // Nothing left to put back.
    assert(!s.installed && arm(g, kBase, kClerk, s) == Why::none && g.mallocs == 1 && s.installed); // Reused.
  }
  // The element array moved (a rehash): found again by name.
  {
    Game g = cache();
    Swap s;
    assert(arm(g, kBase, kClerk, s) == Why::none);
    const uint64_t moved = 0x48000;
    g.map(moved, 4 * kStride);
    std::memcpy(g.at(moved + kStride, 3 * kStride), g.at(kElements, 3 * kStride), 3 * kStride);
    g.put(moved, g.name("TS_Other"));
    g.put(kHolderAt + kMap, moved);
    g.regions.erase(kElements);
    g.elements_at = moved, g.count = 4;
    assert(shape(g, kBase, kClerk, s) == Shape::ours && disarm(g, kBase, kClerk, s));
    assert(g.get<uint64_t>(moved + 2 * kStride + kData) == kTheirNames);
  }
  // The game rebuilt the entry with an array of its own: off leaves it, the next on allocates anew.
  {
    Game g = cache();
    Swap s;
    assert(arm(g, kBase, kClerk, s) == Why::none);
    g.map(0x58000, 32);
    for (int32_t i = 0; i < 4; ++i)
      g.put(0x58000 + 8 * uint64_t(i), g.name(kClerk.theirs[i]));
    g.put(kEntry + kData, uint64_t(0x58000));
    assert(shape(g, kBase, kClerk, s) == Shape::theirs);
    g.writes.clear();
    assert(!disarm(g, kBase, kClerk, s) && g.writes.empty());
    assert(arm(g, kBase, kClerk, s) == Why::none && s.old_data == 0x58000 && g.mallocs == 2 &&
           s.ours == kHeap + 0x1000);
  }
  // Rebuilt into the very block of ours that SB freed, with his four names (the same count as ours): theirs, not ours,
  // so off leaves it and on allocates anew.
  {
    Game g = cache();
    Swap s;
    assert(arm(g, kBase, kClerk, s) == Why::none && s.ours == kHeap);
    for (int32_t i = 0; i < 4; ++i)
      g.put(kHeap + 8 * uint64_t(i), g.name(kClerk.theirs[i]));
    assert(shape(g, kBase, kClerk, s) == Shape::theirs && !disarm(g, kBase, kClerk, s));
    assert(arm(g, kBase, kClerk, s) == Why::none && g.mallocs == 2 && s.ours == kHeap + 0x1000 &&
           s.old_data == kHeap && s.old_count == 4);
  }
  // Refusals, nothing written: no world, no holder, the list absent, another shape (three rows, a row twice, a name of
  // another list), no memory.
  {
    Game g;
    Swap s;
    assert(arm(g, kBase, kClerk, s) == Why::unread && shape(g, kBase, kClerk, s) == Shape::unread && g.writes.empty());
    g = cache();
    g.put(kWorld + kHolder, uint64_t(0));
    assert(arm(g, kBase, kClerk, s) == Why::unread && g.writes.empty());
    g = cache();
    g.put(kEntry, g.name("TS_Xion_Barry_Choice"));
    assert(arm(g, kBase, kClerk, s) == Why::absent && shape(g, kBase, kClerk, s) == Shape::absent && g.writes.empty());
    g = cache();
    g.put<int32_t>(kEntry + kCount, 3);
    assert(arm(g, kBase, kClerk, s) == Why::other && g.writes.empty());
    g = cache();
    g.put(kTheirNames, g.name(kClerk.theirs[0]));
    g.put(kTheirNames + 8, g.name(kClerk.theirs[0]));
    assert(arm(g, kBase, kClerk, s) == Why::other && g.writes.empty());
    g = cache();
    g.put(kTheirNames + 16, g.name("TS_Xion_Roxane_Choice_1"));
    assert(shape(g, kBase, kClerk, s) == Shape::other && arm(g, kBase, kClerk, s) == Why::other && g.writes.empty());
    g = cache();
    g.no_memory = true;
    assert(arm(g, kBase, kClerk, s) == Why::alloc && g.writes.empty() && !s.ours);
  }
  // The status line.
  {
    Status st;
    assert(status_line(kClerk, st) == "spclerk=unread asks=0 want=off why=none");
    st.shape = Shape::ours, st.asks = 2, st.want = true;
    assert(status_line(kClerk, st) == "spclerk=on asks=2 want=on why=none");
    st.shape = Shape::theirs, st.asks = 3, st.why = Why::busy;
    assert(status_line(kClerk, st) == "spclerk=off asks=3 want=on why=busy");
    st.shape = Shape::absent, st.why = Why::absent;
    assert(status_line(kClerk, st) == "spclerk=absent asks=3 want=on why=absent");
    st.faulted = true, st.fault = "SB-Win64-Shipping.exe+0x17024e0";
    assert(status_line(kClerk, st) == "spclerk=fault asks=3 where=SB-Win64-Shipping.exe+0x17024e0");
  }
  std::puts("online_modes_sp_xion_clerk_test: ok");
  return 0;
}
