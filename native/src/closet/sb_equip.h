// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// SB's equipped exterior items of our EVE, read for the closet's presets (closet/presets.lua: a preset is how EVE
// looks, SB's own suit, hair, earring and face accessory included). Read only: the closet never equips (SB's equip is
// FUN_141cc3750, its unequip FUN_141cc3bb0; neither is called).
// The items sit in EVE's FSBActor (not a UObject) as TMap<int32 ESBEquipType, FSBItemInstance>, read here the way SB's
// own lookup FUN_141a87e50 reads it, as SB's studio copy FUN_141cab890 calls it for types 5, 8, 10 and 11.
// EVE's FSBActor: the world (0x1470373d0, FUN_141a98b50's singleton), its actor manager at +0xc8, the manager's array
// at +0x28, count at +0x30, local index at +0x3c (FUN_141cab890) [game/pilot.h kWorldAt, kActorManager, kActorArray,
// kActorCount, kLocalIndex].
// The text Lua gets: one word per type, '<type>=<ItemTable row>:<VariationIndex>', or '<type>=-' for no entry or a
// None ItemAlias, joined by spaces ('5=BS_05:0 8=HR_Default:2 10=- 11=-'); 'none' with no EVE read. A name that does
// not read as plain ASCII without spaces, '=' or ':' reads '?'. The addresses are for Stellar Blade's Steam build
// 26123051. This part has no Windows call; tests/native/closet/sb_equip_test.cpp checks it.
#pragma once

#include <cstddef>
#include <cstdint>

#include "game/memory.h" // kImageBase, plausible
#include "game/pilot.h"  // kWorldAt, kActorManager, kActorArray, kActorCount, kLocalIndex, kNamePool, fname

namespace coop::sb_equip {

// FSBActor's equipped-item map (FUN_141a87e50): element data at +0x3e8, element count at +0x3f0, free count at +0x41c
// (empty when they are equal), the inline hash at +0x420 or the hash pointer at +0x428 when it is not null, the hash
// size at +0x430. Bucket = hash[(size - 1) & type], then each element's next index at +0x158 (-1 ends).
constexpr size_t kData = 0x3e8, kCount = 0x3f0, kFree = 0x41c, kHashInline = 0x420, kHashPtr = 0x428, kHashSize = 0x430;
// An element: 0x160 bytes, the key (int32 ESBEquipType) at +0, the FSBItemInstance at +8, the next index at +0x158.
// In it ItemAlias (an FName: comparison index, number) at item +0x20 and VariationIndex (int32) at item +0x40, as
// FUN_141cab890 reads its copy: element +0x28 and +0x48.
constexpr size_t kStride = 0x160, kNext = 0x158, kAlias = 0x28, kVariation = 0x48;
// None's FName comparison index, as FUN_141cab890 compares ItemAlias with it (DAT_147017b00).
constexpr uint64_t kNoneName = 0x147017b00;
// ESBEquipType (enumerator array 0x145e2cf70): NanoSuit 5, Hair1 8, Accessory1 (earring) 10, Accessory2 (face
// accessory) 11: the types FUN_141cab890 copies to the studio EVE.
constexpr int32_t kTypes[] = {5, 8, 10, 11};
constexpr int kChain = 64; // Elements walked at most in one bucket.

struct Item {
  bool found = false;
  uint32_t index = 0, number = 0; // ItemAlias.
  int32_t variation = 0;
};

// type's entry of the map of FSBActor actor into out (found false: no entry). False on a read that fails or a map that
// does not look like one.
template <class Read> bool find(Read &read, uint64_t actor, int32_t type, Item &out) {
  out = Item{};
  int32_t count = 0, free = 0, size = 0, i = -1;
  uint64_t hash = 0, data = 0;
  if (!read(actor + kCount, &count, sizeof count) || !read(actor + kFree, &free, sizeof free))
    return false;
  if (count == free)
    return true; // Empty.
  if (count < 0 || !read(actor + kHashPtr, &hash, sizeof hash) || !read(actor + kHashSize, &size, sizeof size) ||
      size <= 0 || (size & (size - 1)))
    return false;
  if (!hash)
    hash = actor + kHashInline;
  if (!read(hash + 4 * ((uint64_t(size) - 1) & uint64_t(int64_t(type))), &i, sizeof i) ||
      !read(actor + kData, &data, sizeof data) || !game::plausible(data))
    return false;
  for (int k = 0; i != -1 && k < kChain; ++k) {
    if (i < 0 || i >= count)
      return false;
    const uint64_t e = data + uint64_t(i) * kStride;
    int32_t key = 0;
    if (!read(e, &key, sizeof key))
      return false;
    if (key == type) {
      out.found = read(e + kAlias, &out.index, sizeof out.index) &&
                  read(e + kAlias + 4, &out.number, sizeof out.number) &&
                  read(e + kVariation, &out.variation, sizeof out.variation);
      return out.found;
    }
    if (!read(e + kNext, &i, sizeof i))
      return false;
  }
  return i == -1;
}

// EVE's FSBActor through the world at world_at (its address in the running image), or 0.
template <class Read> uint64_t eve(Read &read, uint64_t world_at) {
  uint64_t world = 0, manager = 0, array = 0, actor = 0;
  int32_t count = 0, index = -1;
  return read(world_at, &world, sizeof world) && game::plausible(world) &&
                 read(world + pilot::kActorManager, &manager, sizeof manager) && game::plausible(manager) &&
                 read(manager + pilot::kActorArray, &array, sizeof array) &&
                 read(manager + pilot::kActorCount, &count, sizeof count) &&
                 read(manager + pilot::kLocalIndex, &index, sizeof index) && index >= 0 && index < count &&
                 game::plausible(array) && read(array + 8 * uint64_t(index), &actor, sizeof actor) &&
                 game::plausible(actor)
             ? actor
             : 0;
}

// The text (see the header) into out (cap bytes, NUL-terminated); its length. world_at, pool and none: the world
// global, the FNamePool and None's index global in the running image.
template <class Read>
size_t text(Read &read, uint64_t world_at, uint64_t pool, uint64_t none, char *out, size_t cap) {
  size_t len = 0;
  const auto put = [&](const char *s, size_t n) {
    for (size_t k = 0; k < n && len + 1 < cap; ++k)
      out[len++] = s[k];
  };
  const auto put_int = [&](int64_t v) {
    char d[24];
    size_t n = 0;
    const bool minus = v < 0;
    uint64_t u = minus ? uint64_t(-v) : uint64_t(v);
    do
      d[n++] = char('0' + u % 10);
    while (u /= 10);
    if (minus)
      put("-", 1);
    while (n)
      put(&d[--n], 1);
  };
  if (cap)
    out[0] = 0;
  const uint64_t actor = eve(read, world_at);
  uint32_t none_index = 0;
  if (!actor || !read(none, &none_index, sizeof none_index)) {
    put("none", 4);
  } else {
    for (int32_t type : kTypes) {
      if (len)
        put(" ", 1);
      put_int(type);
      put("=", 1);
      Item it;
      if (!find(read, actor, type, it)) {
        put("?", 1);
        continue;
      }
      if (!it.found || (it.index == none_index && it.number == 0)) {
        put("-", 1);
        continue;
      }
      char name[256];
      size_t n = 0;
      bool good = pilot::fname(read, pool, it.index, it.number, name, sizeof name, n);
      for (size_t k = 0; good && k < n; ++k)
        good = name[k] != ' ' && name[k] != '=' && name[k] != ':';
      if (!good) {
        put("?", 1);
        continue;
      }
      put(name, n);
      put(":", 1);
      put_int(it.variation);
    }
  }
  if (cap)
    out[len] = 0;
  return len;
}

// One character a call (coop_closet_sb's result count, closet/native.lua's M.closet_sb): at the start of a text the
// caller reads it into buf. Each call then hands 1 + the next character (2 to 128). At its end a call hands 1; the
// next call starts a new text.
struct Stream {
  char buf[512] = {};
  size_t len = 0, at = 0;
  bool open = false;
  // read(buf, cap) -> length; called at a text's start.
  template <class Fill> int next(Fill &&fill) {
    if (!open) {
      len = fill(buf, sizeof buf);
      at = 0;
      open = true;
    }
    if (at < len)
      return 1 + int(uint8_t(buf[at++]) & 0x7f);
    open = false;
    return 1;
  }
};

} // namespace coop::sb_equip
