// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm's 256 body slots (DESIGN 8.3), from glue/steam.cpp's worker to the game thread: per slot the tier, who
// (counted up when the slot's SteamID changes; no SteamID leaves the worker), the look, the outfit record, the newest
// place sample and the newest action record with its arrival. One writer (the worker's realm_pass, through
// glue/tick.h's realm_table_write), one reader (the game thread, online/mmo/bodies/bodies_game.inc). A sequence
// counter guards the copy, the weather's way (glue/tick/weather_worker_shared.inc): odd while the worker writes; the
// reader copies when the counter is even and changed. It refuses a copy the writer touched. It never waits.
#pragma once

#include "online/mmo/acts/latest.h" // Act

#include <array>
#include <atomic>
#include <cstdint>
#include <cstring>
#include <type_traits>

namespace coop::mmo::bodies {

constexpr size_t kSlots = 256;

struct BodySlot {
  uint8_t tier = 0; // 0 none, 1 full, 2 simple.
  uint32_t who = 0;
  uint32_t look = 0; // 0 EVE, 1 to 18 the roster's look.
  std::array<uint8_t, 24> outfit{}; // DESIGN 8.1's outfit record (online/mmo/acts/outfit.h).
  int32_t x = 0, y = 0, z = 0;      // Whole centimetres.
  uint16_t yaw = 0;                 // Degrees / 360 * 65536.
  int16_t vx = 0, vy = 0, vz = 0;   // cm/s.
  uint64_t stamp_us = 0;            // The sample's time: arrival - 4 x age, on the game thread's clock.
  uint16_t state = 0;
  uint8_t anim = 0;
  acts::Act act;
  uint64_t act_arrival_us = 0; // When the record arrived, on the game thread's clock.
  uint8_t act_age = 0;         // The mid entry's age ticks.
  uint8_t act_epoch = 0;       // Counted up when the session forgot the slot's aseq (a mid re-entry, another player).
  uint16_t half_rtt_ms = 0;
};
static_assert(std::is_trivially_copyable_v<BodySlot>);
using Slots = std::array<BodySlot, kSlots>;

struct Table {
  std::atomic<uint32_t> seq{0};
  Slots slots{};
};

// The worker: the counter odd, the slots, the counter even again.
inline void write(Table &t, const Slots &s) {
  t.seq.fetch_add(1, std::memory_order_acq_rel);
  std::memcpy(static_cast<void *>(t.slots.data()), s.data(), sizeof s);
  t.seq.fetch_add(1, std::memory_order_acq_rel);
}

// The game thread: the slots into out when the counter is even, not last and the same across the copy; last then takes
// it. False (out and last left as they were) when odd, unchanged or torn.
inline bool copy_if_new(const Table &t, uint32_t &last, Slots &out) {
  const uint32_t before = t.seq.load(std::memory_order_acquire);
  if (before == last || (before & 1))
    return false;
  Slots copy; // 20 KB on the stack, no allocation (no thread_local: the DLL loads into threads that already run).
  std::memcpy(static_cast<void *>(copy.data()), static_cast<const void *>(t.slots.data()), sizeof copy);
  std::atomic_thread_fence(std::memory_order_acquire);
  if (t.seq.load(std::memory_order_relaxed) != before)
    return false;
  out = copy;
  last = before;
  return true;
}

} // namespace coop::mmo::bodies
