// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/acts/outfit.h on a fake equip map (DESIGN 6.7): two agreeing reads give the names, two different reads
// nothing; the walk stops at the map's count and at 18 entries on a cycle; the 2 s quiet rule; a read asked only on a
// mesh or option change; the ponytail's player gate; a new outfit record replacing the old one.
#include "online/mmo/acts/outfit.h"

#include <cassert>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>

using namespace coop::mmo::acts;

namespace {
// A fake logic actor at 0x1000 with its equip map: elements at 0x10000, hash at 0x20000 (inline at actor +0x420 when
// heap is 0), names by index.
struct Fake {
  std::map<uint64_t, uint8_t> bytes;
  std::map<uint32_t, std::string> names;
  mutable int entries = 0; // Element keys read.
  template <class T> void put(uint64_t a, T v) {
    for (size_t i = 0; i < sizeof v; ++i)
      bytes[a + i] = uint8_t(uint64_t(v) >> (8 * i));
  }
  bool read(uint64_t a, void *out, size_t n) const {
    auto *o = static_cast<uint8_t *>(out);
    for (size_t i = 0; i < n; ++i) {
      const auto it = bytes.find(a + i);
      if (it == bytes.end())
        return false;
      o[i] = it->second;
    }
    if (n == 4 && a >= 0x10000 && a < 0x20000 && (a - 0x10000) % kEntryBytes == 0)
      ++entries;
    return true;
  }
  bool name(uint32_t index, uint32_t, std::string &out) const {
    const auto it = names.find(index);
    if (it == names.end())
      return false;
    out = it->second;
    return true;
  }
};
constexpr uint64_t kActor = 0x1000, kElems = 0x10000, kHash = 0x20000;
// count entries, hash size, player byte.
Fake map_of(int32_t count, int32_t hash_size, uint8_t player) {
  Fake f;
  f.put<uint64_t>(kActor + kEquipElements, kElems);
  f.put<int32_t>(kActor + kEquipCount, count);
  f.put<int32_t>(kActor + kEquipFree, 0);
  f.put<uint64_t>(kActor + kEquipHashHeap, kHash);
  f.put<int32_t>(kActor + kEquipHashSize, hash_size);
  f.put<uint8_t>(kActor + kPlayerFlag, player);
  return f;
}
void entry(Fake &f, int32_t i, int32_t type, uint32_t name, int32_t colour, int32_t next) {
  const uint64_t e = kElems + uint64_t(i) * kEntryBytes;
  f.put<int32_t>(e, type);
  f.put<uint32_t>(e + kRecord + kRecordRow, name);
  f.put<uint32_t>(e + kRecord + kRecordRow + 4, 0);
  f.put<int32_t>(e + kRecord + kRecordColour, colour);
  f.put<int32_t>(e + kEntryNext, next);
}
// Suit row 11 in entry 0, hair row 12 colour 3 in entry 1; hash size 1: one chain 0 -> 1.
Fake outfit(uint8_t player = 1) {
  Fake f = map_of(2, 1, player);
  f.names = {{11, "Suit_A"}, {12, "Hair_B"}};
  f.put<int32_t>(kHash, 0);
  entry(f, 0, 5, 11, 0, 1);
  entry(f, 1, 8, 12, 3, -1);
  return f;
}
EquipRead walk(const Fake &f) {
  EquipRead r;
  walk_equip(f, kActor, r);
  return r;
}
const std::array<uint64_t, 16> kMeshes = {1, 2, 3};
} // namespace

int main() {
  { // two_agreeing_reads_give_names
    const EquipRead a = walk(outfit());
    assert(a.ok && a.parts[0].row == "Suit_A" && a.parts[0].colour == 0 && a.parts[1].row == "Hair_B" &&
           a.parts[1].colour == 3 && a.parts[2].row.empty() && a.parts[2].colour == -1 && a.player == 1);
    OutfitWatch w;
    w.tick(1000, kMeshes, 1, a, a);
    assert(!w.due(2999) && w.status_line().empty() && w.due(3000));
    w.tick(3000, kMeshes, 1, EquipRead{}, EquipRead{});
    assert(w.status_line() ==
           "realm_outfit gen=1 suit=Suit_A hair=Hair_B ear=- face=- colours=0,3,-1,-1 pony=1 player=1");
  }
  { // two_different_reads_give_nothing
    EquipRead a = walk(outfit()), b = a;
    b.parts[1].colour = 2;
    OutfitWatch w;
    w.tick(1000, kMeshes, 0, a, b);
    w.tick(5000, kMeshes, 0, EquipRead{}, EquipRead{});
    assert(!w.due(5000) && w.status_line().empty());
  }
  { // walk_stops_at_count: a cycle 0 -> 1 -> 2 -> 0 with no type found.
    Fake f = map_of(3, 1, 0);
    f.put<int32_t>(kHash, 0);
    entry(f, 0, 1, 0, 0, 1), entry(f, 1, 2, 0, 0, 2), entry(f, 2, 3, 0, 0, 0);
    EquipRead r;
    assert(walk_equip(f, kActor, r) && r.ok && f.entries == 4 * 3);
  }
  { // walk_caps_18: a count of 100 with a cycle 0 -> 0.
    Fake f = map_of(100, 1, 0);
    f.put<int32_t>(kHash, 0);
    entry(f, 0, 1, 0, 0, 0);
    EquipRead r;
    assert(walk_equip(f, kActor, r) && f.entries == 4 * int(kMaxEntries));
    // An index past the count: no read.
    Fake g = map_of(1, 1, 0);
    g.put<int32_t>(kHash, 5);
    assert(!walk_equip(g, kActor, r) && !r.ok);
  }
  { // quiet_two_seconds
    const EquipRead a = walk(outfit());
    EquipRead b = a;
    b.parts[0].row = "Suit_C";
    OutfitWatch w;
    w.tick(10000, kMeshes, 0, a, a);
    w.tick(11500, kMeshes, 0, b, b);
    assert(!w.due(13499) && w.due(13500));
  }
  { // mesh_change_triggers
    const EquipRead a = walk(outfit());
    OutfitWatch w;
    assert(w.wants(0, kMeshes, 0)); // Nothing read yet.
    w.tick(1000, kMeshes, 0, a, a);
    assert(!w.wants(2000, kMeshes, 0));
    std::array<uint64_t, 16> m = kMeshes;
    m[4] = 9;
    assert(w.wants(2000, m, 0) && w.wants(2000, kMeshes, 1));
    assert(w.wants(1000 + kRecheckMs, kMeshes, 0)); // The recheck: a colour changes no mesh.
  }
  { // pony_gate
    assert(pony(1, 0) == 0 && pony(1, 1) == 1 && pony(0, 1) == 0 && pony(2, 0) == 2 && pony(7, 1) == 0);
    const EquipRead a = walk(outfit(0));
    OutfitWatch w;
    w.tick(1000, kMeshes, 1, a, a);
    w.tick(3000, kMeshes, 1, EquipRead{}, EquipRead{});
    assert(w.status_line().find(" pony=0 player=0") != std::string::npos);
  }
  { // new_record_replaces
    OutfitRecord r;
    std::array<uint8_t, 24> one{}, two{};
    one[0] = two[0] = 1, two[8] = 101;
    r.set(one);
    r.set(two);
    assert(r.bytes == two && r.gen == 2);
  }
  std::puts("mmo_outfit_test ok");
}
