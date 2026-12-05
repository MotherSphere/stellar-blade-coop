// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm sender's latest state (DESIGN 8.3), from the game thread to glue/steam.cpp's worker: her root place, yaw
// and velocity, the state and anim bytes, and the newest action record with the time it was seen. One writer (the game
// thread, online/mmo/acts/acts_game.inc), any number of readers. A sequence counter guards the copy: odd while the
// writer copies, read() refuses an odd or changed counter. Plain atomics, no lock, no allocation.
#pragma once

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <type_traits>

namespace coop::mmo::acts {

// The 6-byte action record of DESIGN 6.5. action: 0 back to locomotion, 1 jump, 2 double jump, 16 to 4095 a clip id,
// or a show id when arg bit 7 is set. ago_ms: ms from the moment the sender saw it, saturated at 65535. arg: bits 0 to
// 3 the slot, bit 4 loop, bit 5 hold, bit 6 reserved (0), bit 7 show.
struct Act {
  uint8_t aseq = 0;
  uint16_t action = 0;
  uint16_t ago_ms = 0;
  uint8_t arg = 0;
};
constexpr uint8_t kArgSlot = 0x0f, kArgLoop = 0x10, kArgHold = 0x20, kArgShow = 0x80;

struct LatestValue {
  int32_t x = 0, y = 0, z = 0; // Whole centimetres.
  uint16_t yaw = 0;            // Degrees / 360 * 65536.
  int16_t vx = 0, vy = 0, vz = 0; // cm/s.
  uint16_t state = 0;          // The native bits (acts.h's state_bits); Lua's realm at bits merge on the worker.
  uint8_t anim = 0;            // acts.h's anim_byte.
  Act act;                     // The newest record; ago_ms is 0 here, the worker counts it from act_seen_us.
  uint64_t act_seen_us = 0;    // 0 while no record was made.
  uint64_t at_us = 0;          // When the game thread published it (the worker's freshness check).
};
static_assert(std::is_trivially_copyable_v<LatestValue>);

struct Latest {
  static constexpr size_t kWords = (sizeof(LatestValue) + 7) / 8;
  std::atomic<uint32_t> seq{0};
  std::array<std::atomic<uint64_t>, kWords> words{};
};

// The writer: the counter odd, the words, the counter even again.
inline void publish(Latest &l, const LatestValue &v) {
  uint64_t raw[Latest::kWords] = {};
  std::memcpy(raw, &v, sizeof v);
  const uint32_t s = l.seq.load(std::memory_order_relaxed);
  l.seq.store(s + 1, std::memory_order_relaxed);
  std::atomic_thread_fence(std::memory_order_release);
  for (size_t i = 0; i < Latest::kWords; ++i)
    l.words[i].store(raw[i], std::memory_order_relaxed);
  l.seq.store(s + 2, std::memory_order_release);
}

// A reader: false before the first write, while the writer copies (odd) or when it wrote during this copy; out is
// then left as it was.
inline bool read(const Latest &l, LatestValue &out) {
  const uint32_t s = l.seq.load(std::memory_order_acquire);
  if (s == 0 || (s & 1))
    return false;
  uint64_t raw[Latest::kWords];
  for (size_t i = 0; i < Latest::kWords; ++i)
    raw[i] = l.words[i].load(std::memory_order_relaxed);
  std::atomic_thread_fence(std::memory_order_acquire);
  if (l.seq.load(std::memory_order_relaxed) != s)
    return false;
  std::memcpy(&out, raw, sizeof out);
  return true;
}

// Her velocity from two root samples at least kVelocityUs apart (a frame's step is too noisy): cm/s clamped to int16.
// The game thread keeps the older sample and moves it once kVelocityUs passed.
constexpr uint64_t kVelocityUs = 100'000;
struct Motion {
  bool has = false;
  uint64_t at_us = 0;
  int32_t x = 0, y = 0, z = 0;
  int16_t vx = 0, vy = 0, vz = 0;
  void sample(uint64_t now_us, int32_t nx, int32_t ny, int32_t nz) {
    if (!has || now_us < at_us || now_us - at_us > 2'000'000) { // First sample, a clock step or a long gap: no speed.
      has = true, at_us = now_us, x = nx, y = ny, z = nz, vx = vy = vz = 0;
      return;
    }
    if (now_us - at_us < kVelocityUs)
      return;
    const double dt = double(now_us - at_us) / 1e6;
    const auto v = [dt](int32_t a, int32_t b) {
      return static_cast<int16_t>(std::clamp<double>(std::lround(double(a - b) / dt), -32767, 32767));
    };
    vx = v(nx, x), vy = v(ny, y), vz = v(nz, z);
    at_us = now_us, x = nx, y = ny, z = nz;
  }
};

} // namespace coop::mmo::acts
