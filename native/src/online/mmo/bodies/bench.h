// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm body bench (DESIGN 13, coop realm bench): up to 64 fake bodies in slots 192 to 255 of the 256-slot table,
// filled on glue/steam.cpp's worker in realm_pass with the session's slots, so the game thread draws them on the real
// viewer path with no server. A port of online/partner/bench.lua's ring placement (Bench.ring): body j at the angle
// 2 pi j / n on one circle of the ring setting's radius around her, at her height and yaw, standing. Each body gets a
// new clip record acts times a second (staggered over the bodies), a clip of the core set Lua preloads
// (online/mmo/bodies/bodies.lua's Bodies.CORE) or, with cold on, any clip of the table. The look: one for all, or mix
// (body j look j % 19). Kind full, simple or mix (even bodies full, odd ones simple). Each body's stand-in SteamID is
// kBenchId + j, never a real one. post, hair and springs are Lua's (bodies.lua builds the bodies), sounds the game
// thread's (no audible body); cold is both: Lua skips its core preload. Pure: tests/native/online/mmo/bodies/
// bench_test.cpp checks it.
#pragma once

#include "online/mmo/acts/latest.h"        // LatestValue, Act
#include "online/mmo/bodies/clips_table.h" // clip_id, kFirstClip, kClipLen
#include "online/mmo/bodies/feed.h"        // Ids
#include "online/mmo/bodies/table.h"       // Slots, kSlots

#include <array>
#include <cmath>
#include <cstdint>
#include <iterator>
#include <string_view>

namespace coop::mmo::bodies {

constexpr size_t kBenchFirst = 192, kBenchMax = 64; // Slots 192 to 255; the mirror is 191.
constexpr uint64_t kBenchId = 2;                    // Body j's stand-in SteamID kBenchId + j (feed.h's mirror is 1).
constexpr uint32_t kBenchLookMix = 255, kBenchLooks = 18;
constexpr uint16_t kBenchRingMax = 300;
constexpr uint8_t kBenchActsMax = 8;
enum class BenchKind : uint8_t { full, simple, mix };

// coop realm bench and benchset's settings, each kept until bench off (back to these defaults).
struct BenchSettings {
  bool on = false; // bench 0 is on: the baseline run, its line and no body.
  uint8_t n = 0;   // 0 to 64 bodies.
  BenchKind kind = BenchKind::full;
  uint16_t ring_m = 5;   // The partner bench's default ring.
  uint8_t acts = 0;      // Records a second per body.
  uint32_t look = 0;     // 0 to 18, or kBenchLookMix.
  bool post = true, hair = true, springs = true, sounds = true, cold = false;
};

// One benchset word with its value (on 1, off 0; look's mix as kBenchLookMix); false, s unchanged, when out of range.
inline bool set(BenchSettings &s, std::string_view word, uint32_t value) {
  bool *flag = word == "post"      ? &s.post
               : word == "hair"    ? &s.hair
               : word == "springs" ? &s.springs
               : word == "sounds"  ? &s.sounds
               : word == "cold"    ? &s.cold
                                   : nullptr;
  if (flag) {
    if (value > 1)
      return false;
    *flag = value == 1;
  } else if (word == "ring" && value >= 1 && value <= kBenchRingMax) {
    s.ring_m = uint16_t(value);
  } else if (word == "acts" && value <= kBenchActsMax) {
    s.acts = uint8_t(value);
  } else if (word == "look" && (value <= kBenchLooks || value == kBenchLookMix)) {
    s.look = value;
  } else {
    return false;
  }
  return true;
}

class Bench {
public:
  // One worker pass: the n bodies from kBenchFirst around her place now, their ids; the slots past them are left.
  void fill(const BenchSettings &s, const acts::LatestValue &her, const std::array<uint8_t, 24> &outfit,
            uint64_t now_us, Slots &slots, Ids &ids) {
    const size_t n = !s.on ? 0 : s.n < kBenchMax ? s.n : kBenchMax;
    cold_ = s.cold;
    const uint64_t period = s.acts ? 1'000'000 / s.acts : 0;
    for (size_t j = 0; j < n; ++j) {
      const double a = 2 * 3.14159265358979323846 * double(j) / double(n), r = double(s.ring_m) * 100;
      BodySlot &b = slots[kBenchFirst + j];
      b = BodySlot{};
      b.tier = s.kind == BenchKind::simple || (s.kind == BenchKind::mix && (j & 1)) ? 2 : 1;
      b.look = s.look == kBenchLookMix ? uint32_t(j % (kBenchLooks + 1)) : s.look;
      b.outfit = outfit;
      b.x = her.x + int32_t(std::lround(r * std::cos(a)));
      b.y = her.y + int32_t(std::lround(r * std::sin(a)));
      b.z = her.z, b.yaw = her.yaw, b.stamp_us = now_us;
      if (!period) {
        next_us_[j] = 0;
      } else if (!next_us_[j] || next_us_[j] > now_us + period || next_us_[j] + period <= now_us) {
        // A first pass, a new rate or a run started again after a pause (no burst of missed records): staggered.
        next_us_[j] = now_us + period * j / n;
      } else if (now_us >= next_us_[j]) {
        next_us_[j] += period;
        ++aseq_[j];
        action_[j] = pick();
        arrival_us_[j] = now_us;
      }
      b.act.aseq = aseq_[j], b.act.action = action_[j], b.act_arrival_us = arrival_us_[j];
      ids[kBenchFirst + j] = kBenchId + j;
    }
  }

private:
  uint16_t pick() {
    static const uint16_t core[] = {
        clip_id("Proto_Jump_Start"), clip_id("Proto_Jump_Run"), clip_id("Proto_Jump_Sprint"),
        clip_id("Proto_Jump_Double"), clip_id("Proto_Fall"), clip_id("Proto_Jump_End"),
        clip_id("P_Eve_Peaceful_Evade_Forward"), clip_id("P_Eve_Peaceful_Evade_Backward"),
        clip_id("Proto_Lockon_Evade_Forward"), clip_id("Proto_Lockon_Evade_Backward"),
        clip_id("Proto_Lockon_Evade_Left"), clip_id("Proto_Lockon_Evade_Right")};
    ++picks_;
    if (cold_) // A step coprime with the table's size walks every id.
      return uint16_t(kFirstClip + (picks_ * 7919u) % std::size(kClipLen));
    return core[picks_ % std::size(core)];
  }
  std::array<uint64_t, kBenchMax> next_us_{}, arrival_us_{};
  std::array<uint8_t, kBenchMax> aseq_{};
  std::array<uint16_t, kBenchMax> action_{};
  uint32_t picks_ = 0;
  bool cold_ = false;
};

} // namespace coop::mmo::bodies
