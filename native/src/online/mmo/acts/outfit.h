// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Her outfit for the realm (DESIGN 6.7, look 0 only), free of Windows: the bounded walk of her logic actor's equip map,
// the two-read rule, the 2 s quiet rule, the status line Lua turns into "realm outfit <hex>", and the worker's store of
// the 24 bytes Lua sent. online/mmo/acts/acts_game.inc reads the game; glue/realm.h holds the record.
//
// Facts (Ghidra, build 26123051, read twice for this task):
// - The equip map is a TMap<int32 equip type, record> at FSBActor +0x3e8 as FUN_141a87e50 finds a type: elements
//   +0x3e8, ArrayNum +0x3f0 (equal to the free count +0x41c: empty), hash buckets inline at +0x420 or on the heap at
//   +0x428 when set, hash size +0x430 (bucket = type & size - 1, an int32 key hashes to itself), entries of 0x160
//   bytes: key +0x0, record +0x8, next index +0x158 (-1 ends the chain).
// - The record (FUN_141a87f50 copies it): +0x20 the ItemTable row FName (FUN_141cab890 compares it with None at
//   0x141cab9ed and looks the ItemTable row up with it, then reads the row's EquipmentAlias +0x15c), +0x40 the colour
//   (VariationIndex, int32), which FUN_141cab890 passes as the 4th argument of FUN_141caddf0 for the suit (type 5 at
//   0x141cab9d3, the call at 0x141caba4a), the hair (8), the earrings (10) and the face accessory (11).
// - FSBActor +0x49a: the player flag the setter FUN_141a692b0 stores from CreateActor FUN_141aad480's 4th argument.
//   SB's world path FUN_141a72340 reads the ponytail option (0x58, through FUN_1422a34f0, its only caller) only when
//   it is set (0x141a723dc) and acts only on Short (1, 0x141a7240f); the studio path FUN_141caddf0 acts only on Short
//   too (0x141cadf22). Where SB applies RemovePonyTail (2, enum table 0x145e2ff10) is not in either path: the sender
//   sends 2 as it reads it, test A checks it.
#pragma once

#include <algorithm>
#include <array>
#include <cstdint>
#include <string>

namespace coop::mmo::acts {

constexpr size_t kEquipElements = 0x3e8, kEquipCount = 0x3f0, kEquipFree = 0x41c, kEquipHashInline = 0x420,
                 kEquipHashHeap = 0x428, kEquipHashSize = 0x430;
constexpr size_t kEntryBytes = 0x160, kRecord = 0x8, kEntryNext = 0x158, kRecordRow = 0x20, kRecordColour = 0x40;
constexpr size_t kPlayerFlag = 0x49a; // FSBActor's bPlayer (FUN_141a692b0 stores it).
constexpr int32_t kEquipTypes[4] = {5, 8, 10, 11}; // NanoSuit, Hair1, Accessory1 (earrings), Accessory2 (face).
constexpr size_t kMaxEntries = 18;                  // At most this many entries a walk (one chain).
constexpr uint64_t kQuietMs = 2000, kRecheckMs = 5000;

struct Part {
  std::string row; // The ItemTable row name, empty for none.
  int32_t colour = -1; // -1: no record.
  bool operator==(const Part &o) const { return row == o.row && colour == o.colour; }
  bool operator!=(const Part &o) const { return !(*this == o); }
};
struct EquipRead {
  bool ok = false;
  std::array<Part, 4> parts; // kEquipTypes' order.
  uint8_t player = 0;
  bool operator==(const EquipRead &o) const { return ok == o.ok && parts == o.parts && player == o.player; }
  bool operator!=(const EquipRead &o) const { return !(*this == o); }
};

// The ponytail length the sender sends: SB's field rule for Short (player actors only), Removed as read, else Long.
inline uint8_t pony(int option, uint8_t player) { return option == 1 ? (player ? 1 : 0) : option == 2 ? 2 : 0; }

// One walk of the equip map of the logic actor at actor. m: read(address, out, n) -> bool and name(index, number,
// std::string &) -> bool, both const. Each type follows its chain at most min(count, kMaxEntries) entries; an index
// outside the count, an unread word or a name not read fail the walk (out.ok false).
template <class Mem> bool walk_equip(const Mem &m, uint64_t actor, EquipRead &out) {
  out = EquipRead{};
  uint64_t elements = 0, heap = 0;
  int32_t count = 0, free_count = 0, size = 0;
  uint8_t player = 0;
  if (!m.read(actor + kEquipElements, &elements, 8) || !m.read(actor + kEquipCount, &count, 4) ||
      !m.read(actor + kEquipFree, &free_count, 4) || !m.read(actor + kEquipHashHeap, &heap, 8) ||
      !m.read(actor + kEquipHashSize, &size, 4) || !m.read(actor + kPlayerFlag, &player, 1) || count < 0)
    return false;
  EquipRead r;
  r.player = player ? 1 : 0;
  if (count != free_count) {
    if (size <= 0 || (size & (size - 1)) || !elements)
      return false;
    const uint64_t hash = heap ? heap : actor + kEquipHashInline;
    const size_t steps = std::min<size_t>(size_t(count), kMaxEntries);
    for (size_t t = 0; t < 4; ++t) {
      const int32_t type = kEquipTypes[t];
      int32_t index = -1;
      if (!m.read(hash + 4 * uint64_t(type & (size - 1)), &index, 4))
        return false;
      for (size_t step = 0; index != -1 && step < steps; ++step) {
        if (index < 0 || index >= count)
          return false;
        const uint64_t e = elements + uint64_t(index) * kEntryBytes;
        int32_t key = 0;
        if (!m.read(e, &key, 4))
          return false;
        if (key == type) {
          uint32_t name[2] = {};
          int32_t colour = -1;
          if (!m.read(e + kRecord + kRecordRow, name, 8) || !m.read(e + kRecord + kRecordColour, &colour, 4) ||
              (name[0] && !m.name(name[0], name[1], r.parts[t].row)))
            return false;
          r.parts[t].colour = colour;
          break;
        }
        if (!m.read(e + kEntryNext, &index, 4))
          return false;
      }
    }
  }
  r.ok = true;
  out = r;
  return true;
}

// The game thread's watch, once a second: reads asked on a mesh or option change and every kRecheckMs (a colour
// changes no mesh); a candidate when two reads agree; published (gen + 1) after kQuietMs with no further change.
class OutfitWatch {
public:
  bool wants(uint64_t now_ms, const std::array<uint64_t, 16> &meshes, int option) const {
    return !read_once_ || meshes != meshes_ || option != option_ || now_ms - read_ms_ >= kRecheckMs;
  }
  // a and b: two reads made this second (ok false when none was made).
  void tick(uint64_t now_ms, const std::array<uint64_t, 16> &meshes, int option, const EquipRead &a,
            const EquipRead &b) {
    meshes_ = meshes, option_ = option;
    if (a.ok || b.ok)
      read_once_ = true, read_ms_ = now_ms;
    if (a.ok && b.ok && a == b) {
      const Outfit c{a, pony(option, a.player)};
      if (!has_pending_ || c != pending_)
        pending_ = c, has_pending_ = true, changed_ms_ = now_ms;
    }
    if (due(now_ms))
      published_ = pending_, ++gen_;
  }
  bool due(uint64_t now_ms) const {
    return has_pending_ && (!gen_ || pending_ != published_) && now_ms >= changed_ms_ + kQuietMs;
  }
  uint32_t gen() const { return gen_; }
  // realm_outfit gen=<n> suit=<row> hair=<row> ear=<row> face=<row> colours=<a>,<b>,<c>,<d> pony=<0|1|2>
  // player=<0|1>, - for an empty row; empty before the first publish.
  std::string status_line() const {
    if (!gen_)
      return std::string();
    const auto &p = published_.read.parts;
    const auto row = [](const Part &x) { return x.row.empty() ? std::string("-") : x.row; };
    return "realm_outfit gen=" + std::to_string(gen_) + " suit=" + row(p[0]) + " hair=" + row(p[1]) +
           " ear=" + row(p[2]) + " face=" + row(p[3]) + " colours=" + std::to_string(p[0].colour) + "," +
           std::to_string(p[1].colour) + "," + std::to_string(p[2].colour) + "," + std::to_string(p[3].colour) +
           " pony=" + std::to_string(published_.pony) + " player=" + std::to_string(published_.read.player);
  }

private:
  struct Outfit {
    EquipRead read;
    uint8_t pony = 0;
    bool operator!=(const Outfit &o) const { return read != o.read || pony != o.pony; }
  };
  std::array<uint64_t, 16> meshes_{};
  int option_ = -1;
  bool read_once_ = false, has_pending_ = false;
  uint64_t read_ms_ = 0, changed_ms_ = 0;
  Outfit pending_, published_;
  uint32_t gen_ = 0;
};

// The 24 bytes realm outfit sent (DESIGN 8.1), on the worker (glue/realm.h's RealmLink): a new record replaces the old
// one, gen + 1. S4's hello and profile and S5's mirror read it.
struct OutfitRecord {
  std::array<uint8_t, 24> bytes{};
  uint32_t gen = 0;
  void set(const std::array<uint8_t, 24> &b) {
    bytes = b;
    ++gen;
  }
};

} // namespace coop::mmo::acts
