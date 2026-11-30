// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// SB's equipped exterior items (closet/sb_equip.h), checked on the build machine over a fake memory: EVE's FSBActor
// through the world, the map lookup of FUN_141a87e50 (bucket, chain, empty map), the text Lua reads and the stream of
// one character a call.
#include "closet/sb_equip.h"

#include <cassert>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>

using namespace coop::sb_equip;

namespace {
// Bytes by address; a read of any byte not written fails.
struct Memory {
  std::map<uint64_t, uint8_t> bytes;
  template <class T> void put(uint64_t a, T v) {
    uint8_t raw[sizeof v];
    std::memcpy(raw, &v, sizeof v);
    for (size_t k = 0; k < sizeof v; ++k)
      bytes[a + k] = raw[k];
  }
  bool operator()(uint64_t a, void *out, size_t n) const {
    auto *o = static_cast<uint8_t *>(out);
    for (size_t k = 0; k < n; ++k) {
      auto it = bytes.find(a + k);
      if (it == bytes.end())
        return false;
      o[k] = it->second;
    }
    return true;
  }
};
constexpr uint64_t kWorldGlobal = 0x10000, kWorld = 0x20000, kManager = 0x30000, kArray = 0x40000, kActor = 0x50000,
                   kElements = 0x60000, kPool = 0x70000, kBlock = 0x80000, kNone = 0x90000;
// An FName entry of the fake pool at block 0 offset off: its name narrow.
void name(Memory &m, uint32_t off, const char *s) {
  const uint16_t n = uint16_t(std::strlen(s));
  m.put<uint16_t>(kBlock + 2ull * off, uint16_t(n << 6));
  for (uint16_t k = 0; k < n; ++k)
    m.put<uint8_t>(kBlock + 2ull * off + 2 + k, uint8_t(s[k]));
}
// The world, manager, actor array (EVE at index 1 of 2), the pool's block 0, None (index 0).
Memory base() {
  Memory m;
  m.put<uint64_t>(kWorldGlobal, kWorld);
  m.put<uint64_t>(kWorld + 0xc8, kManager);
  m.put<uint64_t>(kManager + 0x28, kArray);
  m.put<int32_t>(kManager + 0x30, 2);
  m.put<int32_t>(kManager + 0x3c, 1);
  m.put<uint64_t>(kArray, 0x12340);
  m.put<uint64_t>(kArray + 8, kActor);
  m.put<uint32_t>(kPool + 8, 0);
  m.put<uint64_t>(kPool + 0x10, kBlock);
  m.put<uint32_t>(kNone, 0);
  name(m, 0, "None");
  return m;
}
// An element i: key, ItemAlias index (number 0), variation, next.
void element(Memory &m, int32_t i, int32_t key, uint32_t alias, int32_t variation, int32_t next) {
  const uint64_t e = kElements + uint64_t(i) * 0x160;
  m.put<int32_t>(e, key);
  m.put<uint32_t>(e + 0x28, alias);
  m.put<uint32_t>(e + 0x2c, 0);
  m.put<int32_t>(e + 0x48, variation);
  m.put<int32_t>(e + 0x158, next);
}
// The map: n elements, free count free, a hash of 4 buckets b[0..3] at its pointer (+0x428).
void map(Memory &m, int32_t n, int32_t free, const int32_t (&b)[4]) {
  m.put<uint64_t>(kActor + 0x3e8, kElements);
  m.put<int32_t>(kActor + 0x3f0, n);
  m.put<int32_t>(kActor + 0x41c, free);
  m.put<uint64_t>(kActor + 0x428, 0xa0000);
  m.put<int32_t>(kActor + 0x430, 4);
  for (int k = 0; k < 4; ++k)
    m.put<int32_t>(0xa0000 + 4 * k, b[k]);
}
std::string text_of(const Memory &m) {
  char out[512];
  const size_t n = text(m, kWorldGlobal, kPool, kNone, out, sizeof out);
  assert(std::strlen(out) == n);
  return out;
}
} // namespace

int main() {
  // The pinned addresses and offsets of build 26123051.
  static_assert(kData == 0x3e8 && kCount == 0x3f0 && kFree == 0x41c && kHashInline == 0x420 && kHashPtr == 0x428 &&
                kHashSize == 0x430);
  static_assert(kStride == 0x160 && kNext == 0x158 && kAlias == 0x28 && kVariation == 0x48);
  static_assert(kNoneName == 0x147017b00);
  static_assert(kTypes[0] == 5 && kTypes[1] == 8 && kTypes[2] == 10 && kTypes[3] == 11);

  Memory m = base();
  name(m, 10, "BS_05");
  name(m, 20, "HR_Default");
  name(m, 40, "FaceAccessory_029");
  // Type 5 in bucket 1, 8 in bucket 0, 11 in bucket 3 behind a type-7 element of the same chain; 10 has no entry
  // (bucket 2 empty).
  element(m, 0, 5, 10, 0, -1);
  element(m, 1, 8, 20, 2, -1);
  element(m, 2, 7, 999, 0, 3);
  element(m, 3, 11, 40, 1, -1);
  map(m, 4, 0, {1, 0, -1, 2});
  assert(text_of(m) == "5=BS_05:0 8=HR_Default:2 10=- 11=FaceAccessory_029:1");

  // A null hash pointer: the inline hash at +0x420 (one bucket, hash size 1): every type in that one chain.
  m.put<uint64_t>(kActor + 0x428, 0);
  m.put<int32_t>(kActor + 0x430, 1);
  m.put<int32_t>(kActor + 0x420, 0);
  element(m, 0, 5, 10, 0, 1);
  element(m, 1, 8, 20, 2, -1);
  assert(text_of(m) == "5=BS_05:0 8=HR_Default:2 10=- 11=-");
  map(m, 4, 0, {1, 0, -1, 2});
  element(m, 0, 5, 10, 0, -1);

  // A None ItemAlias is no item; a name with a space reads '?'; an element index past the count reads '?'.
  element(m, 0, 5, 0, 0, -1);
  name(m, 20, "HR Default");
  element(m, 3, 11, 40, 1, 9);
  m.put<int32_t>(0xa0000 + 4 * 3, 3);
  element(m, 3, 7, 40, 1, 9);
  assert(text_of(m) == "5=- 8=? 10=- 11=?");

  // An empty map (count == free): every type '-'.
  map(m, 4, 4, {-1, -1, -1, -1});
  assert(text_of(m) == "5=- 8=- 10=- 11=-");

  // No EVE (index out of the array, no world): 'none'.
  m.put<int32_t>(kManager + 0x3c, 2);
  assert(text_of(m) == "none");
  Memory empty;
  char out[8];
  assert(text(empty, kWorldGlobal, kPool, kNone, out, sizeof out) == 4 && std::string(out) == "none");

  // The stream: 1 + each character, then 1; the next call reads a new text.
  Stream s;
  int fills = 0;
  const auto fill = [&](char *buf, size_t cap) {
    ++fills;
    std::snprintf(buf, cap, "5=-");
    return size_t(3);
  };
  assert(s.next(fill) == 1 + '5' && s.next(fill) == 1 + '=' && s.next(fill) == 1 + '-' && s.next(fill) == 1);
  assert(fills == 1);
  assert(s.next(fill) == 1 + '5' && fills == 2);
  std::puts("closet_sb_equip_test ok");
  return 0;
}
