// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm's bodies feed (DESIGN 10.1), on glue/steam.cpp's worker in realm_pass: who per slot (counted up when the
// slot's SteamID changes, so Lua frees the old body and builds a new one), coop-realm-bodies.txt for Lua's body pass
// and the mirror slot (coop realm mirror <0-18>: her own sender drawn 3 m to her right, no wire). The file:
//   gen <n>
//   b <slot> <f|s> <who> <look> <outfit: 48 hex> <name: hex of its UTF-8 bytes, or -> <gear>
// one b line per slot with tier 1 (f) or 2 (s), slots ascending. gear (DESIGN 10.2): 1 the sword (combat, or a move
// plays: a clip or show record other than gun mode's shot or reload clip, 0 coming back when her slots stop), 2 gun
// mode's rifle (anim bit 5), 4 the bike (state bit 3); the bike leaves out the weapons, the rifle the sword. It is
// written when the set of slots, a who, a look, an outfit, a name, a tier or the gear changed, at most twice a second.
// It is never written while no slot was ever drawn.
// Pure: tests/native/online/mmo/bodies/feed_test.cpp checks it.
#pragma once

#include "online/mmo/acts/latest.h" // LatestValue
#include "online/mmo/bodies/clips_table.h" // clip_id
#include "online/mmo/bodies/table.h"
#include "online/mmo/name.h" // hex_of

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <string>

namespace coop::mmo::bodies {

constexpr size_t kMirrorSlot = 191;     // Bench slots are 192 to 255 (S9).
constexpr uint64_t kMirrorId = 1;       // The mirror's stand-in SteamID: never a real one.
constexpr uint64_t kFileGapUs = 500'000; // At most 2 writes a second.
constexpr double kMirrorCm = 300;
using Ids = std::array<uint64_t, kSlots>;
using Names = std::array<std::string, kSlots>;
constexpr uint8_t kGearSword = 1, kGearRifle = 2, kGearBike = 4;

// The gear a body shows, from its presence: state bit 0 combat, bit 3 bike; anim bit 5 rifle; a move plays while the
// newest record is a clip or a show (ids 16 and up). Gun mode's shot and reload clips are no move: realm at's gunshot
// record has no stop record after it, so it stays the newest once the rifle is away.
inline uint8_t gear(const BodySlot &b) {
  if (b.state & 0x08)
    return kGearBike;
  if (b.anim & 0x20)
    return kGearRifle;
  static const uint16_t shot = clip_id("P_Eve_GunNikke_Shoot"), reload = clip_id("P_Eve_GunNikke_Reload");
  const bool gun = !(b.act.arg & acts::kArgShow) && (b.act.action == shot || b.act.action == reload);
  return (b.state & 0x01) || (b.act.action >= 16 && !gun) ? kGearSword : 0;
}

inline std::string bodies_file(uint32_t gen, const Slots &slots, const Names &names) {
  std::string out = "gen " + std::to_string(gen) + "\n";
  for (size_t i = 0; i < kSlots; ++i) {
    const BodySlot &b = slots[i];
    if (b.tier != 1 && b.tier != 2)
      continue;
    out += "b " + std::to_string(i) + (b.tier == 1 ? " f " : " s ") + std::to_string(b.who) + " " +
           std::to_string(b.look) + " " +
           hex_of(std::string_view(reinterpret_cast<const char *>(b.outfit.data()), b.outfit.size())) + " " +
           hex_of(names[i]) + " " + std::to_string(gear(b)) + "\n";
  }
  return out;
}

// Whether the file would say the same: per drawn slot its tier, who, look, outfit, name and gear.
inline bool same_set(const Slots &a, const Names &an, const Slots &b, const Names &bn) {
  for (size_t i = 0; i < kSlots; ++i) {
    const bool da = a[i].tier == 1 || a[i].tier == 2, db = b[i].tier == 1 || b[i].tier == 2;
    if (da != db)
      return false;
    if (da && (a[i].tier != b[i].tier || a[i].who != b[i].who || a[i].look != b[i].look ||
               a[i].outfit != b[i].outfit || an[i] != bn[i] || gear(a[i]) != gear(b[i])))
      return false;
  }
  return true;
}

// The mirror: a full body 300 cm on her right vector (UE yaw: forward (cos, sin), right (-sin, cos)), her yaw, speed,
// state and act, stamped now with no age. Its act's ago counts from when her game thread saw it.
inline void fill_mirror(BodySlot &b, const acts::LatestValue &v, uint32_t look, const std::array<uint8_t, 24> &outfit,
                        uint64_t now_us) {
  const double yaw = double(v.yaw) * (2 * 3.14159265358979323846 / 65536);
  b = BodySlot{};
  b.tier = 1, b.look = look, b.outfit = outfit;
  b.x = v.x + int32_t(std::lround(-std::sin(yaw) * kMirrorCm));
  b.y = v.y + int32_t(std::lround(std::cos(yaw) * kMirrorCm));
  b.z = v.z, b.yaw = v.yaw, b.vx = v.vx, b.vy = v.vy, b.vz = v.vz;
  b.stamp_us = now_us, b.state = v.state, b.anim = v.anim;
  b.act = v.act;
  b.act.ago_ms = v.act_seen_us && now_us > v.act_seen_us
                     ? uint16_t(std::min<uint64_t>((now_us - v.act_seen_us) / 1000, 65535))
                     : 0;
  b.act_arrival_us = now_us;
}

class Feed {
public:
  // One worker pass. ids: each slot's SteamID (0 for none, kMirrorId for the mirror); each slot's who is set from it.
  // Returns the file's text when a write is due, else empty.
  std::string pass(uint64_t now_us, Slots &slots, const Ids &ids, const Names &names) {
    for (size_t i = 0; i < kSlots; ++i) {
      if (ids[i] != ids_[i] && ids[i])
        ++who_[i];
      ids_[i] = ids[i];
      slots[i].who = who_[i];
    }
    if (same_set(slots, names, written_, written_names_))
      return std::string();
    if (gen_ && now_us >= written_us_ && now_us - written_us_ < kFileGapUs)
      return std::string(); // Waits; a later pass writes the newest set.
    written_ = slots, written_names_ = names, written_us_ = now_us;
    return bodies_file(++gen_, slots, names);
  }

private:
  Ids ids_{};
  std::array<uint32_t, kSlots> who_{};
  Slots written_{};
  Names written_names_;
  uint64_t written_us_ = 0;
  uint32_t gen_ = 0;
};

} // namespace coop::mmo::bodies
