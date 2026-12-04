// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// A realm body's moves on the viewer (DESIGN 8.2, 10.6): each slot keeps its newest aseq (newer is ahead by 1 to 127
// modulo 256; a jump of more than 1 is counted as a gap). A newer record's elapsed time is e = ago + 4 x age + half rtt
// plus the wait since its arrival. Moves follow the draw delay D of the positions: e < D waits D - e and starts at 0;
// e >= D starts now at e - D (the skipped part counts in late_ms). A show id (arg bit 7) gives one play per anim key of
// the show, each at its own time after the show's start. A newer record drops the slot's waiting plays. At most 16
// plays leave a frame; the rest wait a frame and start later in the clip. A clip that starts past its length less
// 150 ms is skipped unless arg says loop or hold. A clip id with no object yet is asked of Lua (need) and leaves no
// play: the body stays on locomotion. Ids 0 (locomotion), 1 and 2 (jumps) need no object here: the game part maps
// them. Fixed arrays, no allocation. Pure: tests/native/online/mmo/bodies/replay_test.cpp checks it.
#pragma once

#include "online/mmo/acts/latest.h"         // Act, kArgShow, kArgLoop, kArgHold
#include "online/mmo/bodies/clips_table.h"  // clip_len
#include "online/mmo/bodies/shows_table.h"  // show_row, kShowKeys

#include <algorithm>
#include <array>
#include <bitset>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

struct Play {
  uint8_t slot = 0;
  uint16_t action = 0;
  uint32_t start_ms = 0;
  uint64_t at_us = 0;
  uint8_t arg = 0;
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

  void on_record(uint8_t slot, const acts::Act &act, uint64_t arrival_us, uint8_t act_age, uint16_t half_rtt_ms,
                 uint64_t now_us, uint32_t d_us) {
    if (act.action >= resolved_.size()) // Bits 12 to 15 are zero on the wire.
      return;
    if (has_[slot]) {
      const uint8_t ahead = uint8_t(act.aseq - aseq_[slot]);
      if (ahead == 0 || ahead > 127)
        return;
      gaps_ += ahead - 1u;
    }
    has_[slot] = true, aseq_[slot] = act.aseq;
    forget(slot);
    const uint64_t waited = now_us > arrival_us ? now_us - arrival_us : 0; // A clock step: never negative.
    const int64_t e_us = int64_t((uint64_t(act.ago_ms) + 4u * act_age + half_rtt_ms) * 1000u + waited);
    const int64_t lead_us = int64_t(d_us) - e_us; // When the move starts, from now.
    if (!(act.arg & acts::kArgShow)) {
      schedule(slot, act.action, act.arg, lead_us, now_us);
      return;
    }
    const ShowRow *row = t_.show(act.action);
    if (!row)
      return;
    for (uint16_t k = 0; k < row->key_count; ++k) {
      const ShowKey &key = t_.keys[row->first_key + k];
      if (key.kind == 1 && key.clip)
        schedule(slot, key.clip, act.arg, lead_us + int64_t(key.at_ms) * 1000, now_us);
    }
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
  void schedule(uint8_t slot, uint16_t action, uint8_t arg, int64_t lead_us, uint64_t now_us) {
    Play p;
    p.slot = slot, p.action = action, p.arg = arg;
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

} // namespace coop::mmo::bodies
