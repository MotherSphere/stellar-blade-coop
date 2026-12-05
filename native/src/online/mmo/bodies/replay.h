// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// A realm body's moves on the viewer (DESIGN 8.2, 10.6): each slot keeps its newest aseq (newer is ahead by 1 to 127
// modulo 256; a jump of more than 1 is counted as a gap). A newer record's elapsed time is e = ago + 4 x age + half rtt
// plus the wait since its arrival. Moves follow the draw delay D of the positions: e < D waits D - e and starts at 0;
// e >= D starts now at e - D (the skipped part counts in late_ms). A show id (arg bit 7) gives one play per anim key of
// the show, each at its own time after the show's start; the first one carries the show id (its sound, effect and
// trail keys start with it, showkeys.h). A newer record drops the slot's waiting plays. At most 16 plays leave a
// frame; the rest wait a frame and start later in the clip. A clip that starts past its length less 150 ms is skipped
// unless arg says loop or hold. A clip id with no object yet is asked of Lua (need) and leaves no
// play: the body stays on locomotion. Ids 0 (locomotion), 1 and 2 (jumps) need no object here: the game part maps
// them. Fixed arrays, no allocation. Pure: tests/native/online/mmo/bodies/replay_test.cpp checks it.
// A body on the realm AnimBP (DESIGN 10.3) takes each play as a montage call (montage_for): a clip goes to DefaultSlot
// or UpperSlot by the sender's slot (montage_slot), blends in 100 ms and out 150 ms at rate 1, once from its start
// (the loop bit: until the next record); id 0 stops every montage in 150 ms; ids 1 and 2 set JumpKind for a 250 ms
// pulse (JumpPulse) and play no montage. Its variables come from the body slot each frame (anim_vars).
#pragma once

#include "online/mmo/acts/latest.h"         // Act, kArgShow, kArgLoop, kArgHold
#include "online/mmo/bodies/clips_table.h"  // clip_len
#include "online/mmo/bodies/shows_table.h"  // show_row, kShowKeys

#include <algorithm>
#include <array>
#include <bitset>
#include <cmath>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

struct Play {
  uint8_t slot = 0;
  uint16_t action = 0;
  uint32_t start_ms = 0;
  uint64_t at_us = 0;
  uint8_t arg = 0;
  uint16_t show = 0; // The show id on the play of a show's first anim key: its keys start with it (showkeys.h).
};
// The tables a Replay reads: the real ones by default, fakes in the tests.
struct ReplayTables {
  uint32_t (*len)(uint16_t id) = clip_len;
  const ShowRow *(*show)(uint16_t id) = show_row;
  const ShowKey *keys = kShowKeys;
};

class Replay {
public:
  static constexpr size_t kPending = 64, kPerFrame = 16, kNeed = 16;
  static constexpr uint32_t kTailMs = 150;
  explicit Replay(ReplayTables t = ReplayTables()) : t_(t) {}

  // Whether clip id has an object (the display file's clip lines).
  void resolve(uint16_t id, bool has) {
    if (id >= resolved_.size())
      return;
    resolved_[id] = has;
    if (!has)
      return;
    for (size_t i = 0; i < n_need_; ++i)
      if (need_[i] == id) {
        need_[i] = need_[--n_need_];
        break;
      }
  }
  // Asks Lua for clip id (at most 16 at once).
  void ask(uint16_t id) {
    if (id < 16 || id >= resolved_.size() || resolved_[id])
      return;
    for (size_t i = 0; i < n_need_; ++i)
      if (need_[i] == id)
        return;
    if (n_need_ < kNeed)
      need_[n_need_++] = id;
  }
  bool needs(uint16_t id) const {
    for (size_t i = 0; i < n_need_; ++i)
      if (need_[i] == id)
        return true;
    return false;
  }
  size_t need(uint16_t *out, size_t max) const {
    size_t n = 0;
    for (; n < n_need_ && n < max; ++n)
      out[n] = need_[n];
    return n;
  }

  // When a record's move starts, from now_us (below 0: it started that long ago).
  static int64_t lead_us(const acts::Act &act, uint64_t arrival_us, uint8_t act_age, uint16_t half_rtt_ms,
                         uint64_t now_us, uint32_t d_us) {
    const uint64_t waited = now_us > arrival_us ? now_us - arrival_us : 0; // A clock step: never negative.
    const int64_t e_us = int64_t((uint64_t(act.ago_ms) + 4u * act_age + half_rtt_ms) * 1000u + waited);
    return int64_t(d_us) - e_us;
  }
  // A newer record of slot: its plays scheduled. False for an older or a repeated one (nothing changes).
  bool on_record(uint8_t slot, const acts::Act &act, uint64_t arrival_us, uint8_t act_age, uint16_t half_rtt_ms,
                 uint64_t now_us, uint32_t d_us) {
    if (act.action >= resolved_.size()) // Bits 12 to 15 are zero on the wire.
      return false;
    if (has_[slot]) {
      const uint8_t ahead = uint8_t(act.aseq - aseq_[slot]);
      if (ahead == 0 || ahead > 127)
        return false;
      gaps_ += ahead - 1u;
    }
    has_[slot] = true, aseq_[slot] = act.aseq;
    forget(slot);
    const int64_t lead = lead_us(act, arrival_us, act_age, half_rtt_ms, now_us, d_us);
    if (!(act.arg & acts::kArgShow)) {
      schedule(slot, act.action, act.arg, lead, now_us, 0);
      return true;
    }
    const ShowRow *row = t_.show(act.action);
    if (!row)
      return true;
    uint16_t show = act.action; // On the first anim key's play only.
    for (uint16_t k = 0; k < row->key_count; ++k) {
      const ShowKey &key = t_.keys[row->first_key + k];
      if (key.kind == 1 && key.clip) {
        schedule(slot, key.clip, act.arg, lead + int64_t(key.at_ms) * 1000, now_us, show);
        show = 0;
      }
    }
    return true;
  }

  // The plays due at now_us, earliest first, at most max and 16 a frame.
  size_t due(uint64_t now_us, Play *out, size_t max) {
    size_t n = 0;
    max = max < kPerFrame ? max : kPerFrame;
    while (n < max) {
      size_t best = kPending;
      for (size_t i = 0; i < kPending; ++i)
        if (used_[i] && pending_[i].at_us <= now_us && (best == kPending || pending_[i].at_us < pending_[best].at_us))
          best = i;
      if (best == kPending)
        break;
      used_[best] = false;
      Play p = pending_[best];
      const uint64_t waited_ms = (now_us - p.at_us) / 1000;
      p.start_ms = uint32_t(std::min<uint64_t>(uint64_t(p.start_ms) + waited_ms, 0xffffffffu));
      p.at_us = now_us;
      if (p.action >= 16 && !resolved_[p.action]) {
        ask(p.action);
        continue;
      }
      const uint32_t len = p.action >= 16 ? t_.len(p.action) : 0;
      if (len && p.start_ms && uint64_t(p.start_ms) + kTailMs > len && !(p.arg & (acts::kArgLoop | acts::kArgHold))) {
        ++skipped_;
        continue;
      }
      if (p.start_ms)
        late_sum_ms_ += p.start_ms, ++late_n_;
      ++plays_;
      out[n++] = p;
    }
    return n;
  }

  // The slot's waiting plays dropped and its aseq forgotten: its body is gone or another player has the slot.
  void drop(uint8_t slot) {
    forget(slot);
    has_[slot] = false;
  }

  uint32_t plays() const { return plays_; }
  uint32_t skipped() const { return skipped_; }
  uint32_t gaps() const { return gaps_; }
  uint32_t late_ms() const { return late_n_ ? uint32_t(late_sum_ms_ / late_n_) : 0; } // Mean ms skipped at a start.

private:
  void forget(uint8_t slot) {
    for (size_t i = 0; i < kPending; ++i)
      if (used_[i] && pending_[i].slot == slot)
        used_[i] = false;
  }
  void schedule(uint8_t slot, uint16_t action, uint8_t arg, int64_t lead_us, uint64_t now_us, uint16_t show) {
    Play p;
    p.slot = slot, p.action = action, p.arg = arg, p.show = show;
    if (lead_us >= 0)
      p.at_us = now_us + uint64_t(lead_us);
    else
      p.at_us = now_us, p.start_ms = uint32_t(std::min<int64_t>(-lead_us / 1000, 0xffffffff));
    if (action >= 16 && !resolved_[action])
      ask(action);
    for (size_t i = 0; i < kPending; ++i)
      if (!used_[i]) {
        used_[i] = true, pending_[i] = p;
        return;
      }
    ++skipped_; // Full: the move is lost.
  }

  ReplayTables t_;
  std::bitset<4096> resolved_;
  std::array<uint16_t, kNeed> need_{};
  size_t n_need_ = 0;
  std::array<Play, kPending> pending_{};
  std::array<bool, kPending> used_{};
  std::array<bool, 256> has_{};
  std::array<uint8_t, 256> aseq_{};
  uint32_t plays_ = 0, skipped_ = 0, gaps_ = 0, late_n_ = 0;
  uint64_t late_sum_ms_ = 0;
};

// The sender's custom animation slots (arg bits 0 to 3) whose clips play on the upper body, one bit a slot. None until
// test A's probe (PROBE.md) names them: every clip plays on the full body until then.
constexpr uint16_t kUpperSlots = 0;
// The montage slot of a sender slot: 0 DefaultSlot (full body), 1 UpperSlot (from Bip001-Spine1 up).
inline uint8_t montage_slot(uint8_t sender_slot, uint16_t upper = kUpperSlots) {
  return uint8_t((upper >> (sender_slot & 0x0f)) & 1u);
}

struct MontageCall {
  enum Kind : uint8_t { none, stop, play, jump };
  static constexpr int32_t kForever = 100000; // A looping clip's count: the next record replaces it.
  Kind kind = none;
  uint8_t slot = 0, jump_kind = 0;
  float blend_in = 0, blend_out = 0, rate = 1, start_s = 0;
  int32_t loops = 1;
};
// A play on a realm AnimBP body.
inline MontageCall montage_for(const Play &p, uint16_t upper = kUpperSlots) {
  MontageCall m;
  if (p.action == 0) {
    m.kind = MontageCall::stop, m.blend_out = 0.15f;
  } else if (p.action == 1 || p.action == 2) {
    m.kind = MontageCall::jump, m.jump_kind = uint8_t(p.action);
  } else {
    m.kind = MontageCall::play, m.slot = montage_slot(p.arg & acts::kArgSlot, upper);
    m.blend_in = 0.1f, m.blend_out = 0.15f, m.rate = 1.f, m.start_s = float(p.start_ms) / 1000.f;
    m.loops = p.arg & acts::kArgLoop ? MontageCall::kForever : 1; // Hold: one play (the montage blends out at its end).
  }
  return m;
}

// JumpKind on a realm AnimBP body: set by a jump record, back to 0 after 250 ms (the AnimBP enters its jump state on
// the change).
struct JumpPulse {
  static constexpr uint64_t kPulseUs = 250'000;
  uint8_t kind = 0;
  uint64_t until_us = 0;
  void set(uint8_t k, uint64_t now_us) { kind = k, until_us = now_us + kPulseUs; }
  uint8_t at(uint64_t now_us) {
    if (kind && now_us >= until_us)
      kind = 0;
    return kind;
  }
};

// The realm AnimBP's variables from a body slot's velocity (cm/s), yaw (degrees / 360 * 65536), state and anim bytes
// (online/mmo/acts/acts.h): Speed the ground speed (the blend spaces' axis ends at 800), Direction its share along her
// right vector (-sin yaw, cos yaw), 0 under 10 cm/s; Mode anim bits 0 to 3, Sprint bit 4, Rifle bit 5, LockOn mode 7;
// Battle state bit 0 (combat).
struct AnimVars {
  float speed = 0, direction = 0;
  uint8_t mode = 0;
  bool sprint = false, battle = false, lock_on = false, rifle = false;
};
inline AnimVars anim_vars(int16_t vx, int16_t vy, uint16_t yaw, uint16_t state, uint8_t anim) {
  AnimVars v;
  const float speed = std::sqrt(float(vx) * vx + float(vy) * vy);
  v.speed = std::min(speed, 800.f);
  if (speed >= 10.f) {
    const float a = float(yaw) * 6.2831853f / 65536.f;
    v.direction = std::clamp((-std::sin(a) * vx + std::cos(a) * vy) / speed, -1.f, 1.f);
  }
  v.mode = anim & 0x0f, v.sprint = anim & 0x10, v.rifle = anim & 0x20, v.lock_on = v.mode == 7;
  v.battle = state & 0x01;
  return v;
}

} // namespace coop::mmo::bodies
