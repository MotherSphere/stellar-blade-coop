// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). What the day/night writer (world/daynight/
// sky_game.inc) reads of the weather's worker part (world/weather/weather_worker.inc): the one table of weather
// overrides (game/worldclock.h's Overrides: the test spells, the SBO relay's from weather_world). Only the worker
// writes it, with the sequence counter odd while it writes; the game thread copies it when the counter is even and the
// same across the copy, so it never draws a table torn between two writes.
namespace coop::pose {
namespace {
worldclock::Overrides weather_overrides;
std::atomic<uint32_t> weather_overrides_seq{0};

// Worker thread: one change of the table under the counter.
template <class F> void weather_overrides_write(F change) {
  weather_overrides_seq.fetch_add(1, std::memory_order_acq_rel); // Odd: writing.
  change(weather_overrides);
  weather_overrides_seq.fetch_add(1, std::memory_order_acq_rel); // Even: done.
}

// Game thread: the table into out when it changed since seen and the copy is whole. seen is the reader's last count.
bool weather_overrides_copy(worldclock::Overrides &out, uint32_t &seen) {
  const uint32_t before = weather_overrides_seq.load(std::memory_order_acquire);
  if (before == seen || (before & 1))
    return false;
  worldclock::Overrides copy;
  std::memcpy(static_cast<void *>(&copy), static_cast<const void *>(&weather_overrides), sizeof copy);
  std::atomic_thread_fence(std::memory_order_acquire);
  if (weather_overrides_seq.load(std::memory_order_relaxed) != before)
    return false;
  out = copy;
  seen = before;
  return true;
}
} // namespace

// Worker thread: the SBO relay's world lines (online/mmo/world.h) under the counter, after the old session's server
// overrides when fresh. Test spells stay.
std::vector<std::string> weather_world(bool fresh, const std::vector<std::string> &lines) {
  std::vector<std::string> said;
  const uint64_t now = now_ms();
  weather_overrides_write([&](worldclock::Overrides &t) {
    if (fresh)
      t.clear(worldclock::Src::server);
    for (const std::string &line : lines)
      said.push_back(mmo::apply_world(t, line, now));
  });
  return said;
}
} // namespace coop::pose
