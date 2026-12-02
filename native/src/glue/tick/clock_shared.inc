// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). The world clock every native part reads
// (game/worldclock.h): the PC's UTC plus the offset in use. glue/steam.cpp measures Steam's server time every 60 s on
// the link worker (clock_measure); the game thread slews the offset in use toward it at most 250 ms a real second
// (clock_step), so a late measure never makes the sky or the weather jump. The day/night writer and the weather part
// read now_ms() and clock_src.
namespace coop::pose {
namespace {
// The PC's UTC clock in ms since 1970.
uint64_t utc_ms() {
  FILETIME ft;
  GetSystemTimePreciseAsFileTime(&ft);
  const uint64_t t = uint64_t(ft.dwHighDateTime) << 32 | ft.dwLowDateTime; // 100 ns since 1601.
  return (t - 116444736000000000ULL) / 10000;
}
std::atomic<int64_t> clock_offset_ms{0}; // The offset in use, written by the game thread.
std::atomic<uint8_t> clock_src{uint8_t(worldclock::Src::pc)};
std::mutex clock_m;
worldclock::Offset clock_offset; // Under clock_m: the worker's measure, the game thread's step.
uint64_t clock_stepped_ms = 0;   // The game thread's: its last step.

// The shared clock: every SBO player's sky and weather follow it.
uint64_t now_ms() { return uint64_t(int64_t(utc_ms()) + clock_offset_ms.load()); }

// Game thread, each frame: the offset in use slewed by the time since the last step. A busy lock skips a frame; its
// time goes into the next step.
void clock_step() {
  const uint64_t now = clock_us() / 1000;
  if (!clock_stepped_ms)
    clock_stepped_ms = now;
  if (!clock_m.try_lock())
    return;
  clock_offset.step(now - clock_stepped_ms);
  clock_offset_ms = clock_offset.used;
  clock_m.unlock();
  clock_stepped_ms = now;
}
} // namespace

// Worker thread, every 60 s with Steam: Steam's server time in Unix seconds. The log line when the source changed,
// else empty.
std::string clock_measure(uint32_t server_s) {
  const int64_t measured = (int64_t(server_s) - int64_t(utc_ms() / 1000)) * 1000; // Whole seconds both sides.
  std::lock_guard<std::mutex> lock(clock_m);
  if (!clock_offset.measure(measured, worldclock::Src::steam, clock_us() / 1000)) // Not within a realm's hold.
    return std::string();
  clock_src = uint8_t(clock_offset.src);
  return "clock: " + std::string(worldclock::word(clock_offset.src)) + ", offset " + std::to_string(clock_offset.target) +
         " ms";
}
// Worker thread, at each pong of the SBO relay (glue/realm.h): its measure in ms. The log line when the source
// changed, else empty.
std::string clock_measure_realm(int64_t measured_ms) {
  std::lock_guard<std::mutex> lock(clock_m);
  if (!clock_offset.measure(measured_ms, worldclock::Src::realm, clock_us() / 1000))
    return std::string();
  clock_src = uint8_t(clock_offset.src);
  return "clock: realm, offset " + std::to_string(clock_offset.target) + " ms";
}
} // namespace coop::pose
