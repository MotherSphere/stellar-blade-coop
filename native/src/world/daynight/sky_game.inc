// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).

namespace coop::pose {
namespace {
// ---- The day/night cycle (world/daynight/sky.h, world/daynight/daynight.lua's sky request), the game thread's writes
// ---- Every sky::kPassMs: SB's player controller (kController, FUN_142321EE0: GEngine's first local player's, null
// before one exists; it makes nothing), its GetWorld (virtual +0x158), the world's persistent level (+0x30) and the
// level's WorldSettings (+0x268), the reach of freeze_game.inc's FreezeGame::paused, each pointer checked. Then
// sky::Sky writes the hour's light into SB's env array there; SB's own blend does the per-frame work. Between two
// passes, while the array holds our values, each frame the same reach and the array's pointer and count read with plain
// reads.
// The worker's ask, packed by sky::pack: the mode, the pinned minute, the map's horizon and noon heading, the night's
// darkness, the weather flag and the weather region.
std::atomic<uint64_t> sky_want_word{sky::pack(sky::Want{})};
// What the game thread did, for the worker's line and log: world/daynight/sky.h's State, the worlds seen, the elements
// and the sunlit ones, whether EVE stands in env sunlight and the latch. The light the last pass drew sits under a
// mutex the game thread only try-locks, so the worker never prints a light torn between two passes.
std::atomic<uint8_t> sky_state{uint8_t(sky::State::off)};
std::atomic<uint32_t> sky_worlds{0};
std::atomic<int> sky_elements{0}, sky_sunlit{0}, sky_overlay{0}, sky_twinned{0};
std::atomic<bool> sky_seen{false}, sky_faulted{false};
std::mutex sky_drawn_m;
sky::Light sky_drawn_light{}; // Both under sky_drawn_m.
bool sky_drawn_set = false;
std::atomic<uint64_t> sky_fault_code{0}, sky_fault_rva{0}, sky_fault_address{0};
// The game thread's.
sky::Sky sky_writer; // Two caches of 256 elements: a global, never on the stack.
uint64_t sky_next_ms = 0;
worldclock::Overrides sky_overrides; // The game thread's copy of glue/tick/weather_worker_shared.inc's table.
uint32_t sky_overrides_seen = 0;
uintptr_t sky_last_world = 0;
// Xion's night twins as the worker took them (sky twin): the worker writes them under sky_twins_m and counts each
// change; the game thread copies them into sky_writer when the count moved, with a try-lock, outside the __try.
std::mutex sky_twins_m;
sky::Twin sky_twins_ask[sky::kMaxTwins] = {}; // These three under sky_twins_m.
int sky_twins_n = 0;
uintptr_t sky_twins_world = 0;
std::atomic<uint32_t> sky_twins_seq{0};
uint32_t sky_twins_seen = 0; // The game thread's.
// The client's zone type for the sky line's zt= (world/daynight/rule.lua keeps SB's light in a Boss Challenge zone and
// the training room). The client is the global 0x1470373F8, read directly: its getter FUN_141a987d0 allocates while
// it is 0 (weather/ghidra/zone.md #1). Its zone FName is the 8 bytes at client +0x68 (#2). FUN_141d01910(&FName) gives
// the zone's ZoneTable row or null (#3); it runs the row's first use, as SB's own calls do, and allocates the tables
// holder 0x1470373B0 through FUN_141a98e30 while that global is 0 (#4): so it is called only with a world loaded and
// that global set, and only when the FName changed since its last call, on a local copy as SB's FUN_141ce8050 passes
// its own. The type is the row's byte +0x25 (#5). Build 26123051.
std::atomic<uint8_t> sky_zone_type{sky::kNoZone};
uint64_t sky_zone_name = 0; // The FName of the last call.
bool sky_zone_called = false;
using SkyZoneRowOf = const uint8_t *(*)(const uint64_t *zone);
void sky_zone(uintptr_t world) {
  const uintptr_t client = at<uintptr_t>(base + (travel::kClientAt - game::kImageBase)); // DAT_1470373f8 (#1)
  const uintptr_t tables = at<uintptr_t>(base + (travel::kTablesAt - game::kImageBase)); // DAT_1470373b0 (#4)
  if (!game::plausible(world) || !game::plausible(client) || !game::plausible(tables))
    return;
  const uint64_t zone = at<uint64_t>(client + sbo::kZone); // client +0x68, the zone FName (#2)
  if (sky_zone_called && zone == sky_zone_name)
    return;
  sky_zone_called = true, sky_zone_name = zone;
  const uint8_t *row = game_function<SkyZoneRowOf>(sbo::kCurrentZoneRow)(&zone); // FUN_141d01910 (#3)
  sky_zone_type = row ? row[sbo::kZoneType] : sky::kNoZone; // row +0x25, ESBZoneType (#5, #6)
}


// SB's player controller, its world and that world's WorldSettings, each pointer checked: 0 for a missing link.
void sky_reach(uintptr_t &world, uintptr_t &settings) {
  const uintptr_t pc = game_function<Controller>(kController)();
  world = game::plausible(pc) ? reinterpret_cast<GetWorld>(at<uintptr_t>(at<uintptr_t>(pc) + kGetWorld))(pc) : 0;
  const uintptr_t level = game::plausible(world) ? at<uintptr_t>(world + kLevel) : 0;
  settings = game::plausible(level) ? at<uintptr_t>(level + kWorldSettings) : 0;
  if (!game::plausible(settings))
    settings = 0;
}

__declspec(noinline) void sky_body(const sky::Want &want) {
  uintptr_t world = 0, settings = 0;
  sky_reach(world, settings);
  sky_zone(world);
  weather_overrides_copy(sky_overrides, sky_overrides_seen); // Only when the worker changed it.
  // The shared clock (glue/tick/clock_shared.inc) and the weather's overrides.
  const sky::State s = sky_writer.pass(world, settings, want, now_ms(), &sky_overrides);
  sky_elements = sky_writer.elements();
  sky_sunlit = sky_writer.sunlit();
  sky_twinned = sky_writer.twinned();
  sky_overlay = sky_writer.overlay();
  sky_seen = sky_writer.seen();
  sky_state = uint8_t(s);
  if (world && world != sky_last_world) { // Last: the worker's line for a new world reads this pass's numbers.
    sky_last_world = world;
    ++sky_worlds;
  }
}
bool sky_holding() { return sky_writer.holding(); }
// With the cycle off and nothing of ours in SB's array: the zone only, while it is one that keeps SB's light, so the
// cycle comes back when EVE leaves it. Out of line: sky_tick's __try catches a fault only in a function it calls.
__declspec(noinline) void sky_zone_off() {
  uintptr_t world = 0, settings = 0;
  sky_reach(world, settings);
  sky_zone(world);
}
// Between two passes, while the array holds our values: did SB change it since the last pass (a volume registered,
// DESIGN 5.2)? Only when the frame reaches the last pass's world and WorldSettings, which that world's level holds, so
// plain reads: no safe_read, which is ReadProcessMemory on the pinned build (a wineserver round trip a read). Another
// world waits for the next pass. Out of line: sky_tick's __try catches a fault only in a function it calls.
__declspec(noinline) bool sky_moved() {
  uintptr_t world = 0, settings = 0;
  sky_reach(world, settings);
  return settings && world == sky_writer.world() && settings == sky_writer.settings() &&
         sky_writer.moved(at<uintptr_t>(settings + sky::kArray), at<int32_t>(settings + sky::kNum));
}
// Each frame one clock read; while the array holds our values, the watch too (two SB calls, six reads). A pass each
// kPassMs, in the frame the array changed, or each frame while a glide or a lightning flash runs on our array. A map
// with no element glides its printed light at the kPassMs passes. coop off asks for SB's light back: tick.cpp calls this after it only
// while the array still holds our values. The first fault latches the cycle off for the run, after one try to put
// SB's values back.
void sky_tick() {
  const uint64_t now = clock_us() / 1000;
  const bool due = now >= sky_next_ms;
  if (!due && !sky_writer.holding()) // Between passes only our own array is watched.
    return;
  if (due)
    sky_next_ms = sky_next_ms + sky::kPassMs > now ? sky_next_ms + sky::kPassMs : now + sky::kPassMs;
  sky::Want want = sky::unpack(sky_want_word);
  if (blocked)
    want.mode = sky::Mode::off;
  // Nothing of ours in SB's array: no engine access, except the zone read while the zone keeps SB's light.
  const bool idle = want.mode == sky::Mode::off && !sky_writer.holding();
  if (idle) {
    sky_writer.pass(0, 0, want, 0); // No world: it reads no memory, it only forgets a hold's hour.
    sky_state = uint8_t(sky::State::off);
    const uint8_t zt = sky_zone_type;
    if (blocked || !due || (zt != sky::kZoneBoss && zt != sky::kZoneTraining))
      return;
  }
  if (sky_twins_seq.load() != sky_twins_seen && sky_twins_m.try_lock()) { // A busy lock waits for the next frame.
    sky_writer.twins(sky_twins_world, sky_twins_ask, sky_twins_n);
    sky_twins_seen = sky_twins_seq.load();
    sky_twins_m.unlock();
  }
  __try {
    if (idle)
      sky_zone_off();
    else if (due || sky_writer.gliding() || sky_writer.flashing(now_ms()) || sky_moved())
      sky_body(want);
  } __except (fault_filter(GetExceptionInformation(), sky_fault_code, sky_fault_rva, sky_fault_address)) {
    sky_faulted = true;
  }
  if (!sky_faulted) { // Outside the __try: a fault never leaves the mutex held. A busy lock skips one copy.
    if (sky_drawn_m.try_lock()) {
      sky_drawn_light = sky_writer.drawn();
      sky_drawn_set = true;
      sky_drawn_m.unlock();
    }
    return;
  }
  __try {
    sky_writer.restore();
  } __except (passed_on(GetExceptionCode()) ? EXCEPTION_CONTINUE_SEARCH : EXCEPTION_EXECUTE_HANDLER) {
  }
  sky_state = uint8_t(sky::State::fault);
}
} // namespace
} // namespace coop::pose
