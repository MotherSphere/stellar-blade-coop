// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// The toxic storm's damage on EVE (world/weather/weather.h's toxic), behind its own latch (weather_worker.inc's
// toxic_faulted). The game thread, each frame on the pinned build: weather::toxic::due() over the worker's amount and
// Lua's exposure, SB's theater (glue/tick/theater_game.inc), the dialogue box, photo mode and SB's pause tags. A due
// tick pushes one job on SB's logic list the way the shared fight arms its own (fight/enemies/fight_game.inc's push()):
// in net mode 0 only, once the logic turn moved since the last push, once no logic task is in flight (or after
// kToxicTaskMs). SB's drain looks its turn key up without the lock (weather/ghidra/damage.md, Build read 2026-12-03);
// the mod accepts that, as for the fight's push. The job runs once in SB's logic turn: EVE's logic actor, her
// pending death clear, then SB's LV_FireZone_Damage at 1 % of max HP with the tiny poison show while kToxicShow. It can
// kill her, by design. A fault on either thread latches the toxic damage off for the run (one log line). Map
// changes: no logic singleton, or a turn that stands still, give no push; the job finds EVE itself. coop off: no push.
// A job still queued then does nothing. The drain calls slot 1 then slot 2 of each job (FUN_141accf80).
#include "world/weather/effect_job.h"

namespace coop::pose {
namespace {
// FUN_141ad7d90: the logic singleton's first actor (map +0x170, count +0x198) whose vtable +0x28 says alive and whose
// +0xbc byte (controlled) is set: EVE's logic actor, or null (damage.md #13). Logic thread only.
constexpr uint64_t kToxicFindEve = 0x141ad7d90;
using ToxicFindEve = void *(*)(void *logic);
// The poison show beside each tick (HitImpactTiny_Poison): on for her game test, which decides whether it stays.
constexpr bool kToxicShow = true;
// A logic task in flight (logic +0x5c0, FUN_141ace800's) delays the push at most this long, as the fight's kFallbackMs.
constexpr uint64_t kToxicTaskMs = 500;
constexpr size_t kToxicRing = 4; // Never freed: SB's queue may still hold one after a map change.
fight::Job toxic_jobs[kToxicRing];
std::atomic<uint32_t> toxic_live{0}; // The generation of the last push: an older job does nothing.
std::atomic<uint32_t> toxic_ran{0};  // The last generation that ran: a push runs once.
// The job's last look at EVE (weather::toxic::Stop): none, no_eve or dying. Shown, never a condition of the push: the
// job looks again at each tick.
std::atomic<uint8_t> toxic_found{uint8_t(weather::toxic::Stop::none)};
// The game thread's.
weather::toxic::Tick toxic_clock;
uint32_t toxic_next = 0;          // The ring slot of the next push.
uint32_t toxic_turn = UINT32_MAX; // The logic turn at the last push.
bool toxic_wanted = false;        // A due tick not pushed yet...
uint64_t toxic_wanted_ms = 0;     // ...since then.

// Logic thread, from SB's drain. Plain values only: toxic_job_run's __try catches a fault only in a function it calls.
__declspec(noinline) void toxic_job_body(fight::Job &job) {
  using weather::toxic::Stop;
  const uint32_t generation = job.generation;
  if (generation != toxic_live || generation == toxic_ran || blocked || toxic_faulted)
    return;
  toxic_ran = generation;
  // SB's globals block 0x1470373c8 (game/memory.h): +0x18 the logic singleton DAT_1470373e0 (FUN_141a98a30's), +0x20
  // the net-mode cache DAT_1470373e8 (FUN_141a989b0's) whose +0x14 is the mode, 0 standalone; read, never made.
  const uintptr_t block = base + (game::kGlobalsBlock - game::kImageBase);
  const uintptr_t logic = at<uintptr_t>(block + fight::kLogicAt), net = at<uintptr_t>(block + fight::kNetAt);
  if (!game::plausible(logic) || !game::plausible(net) || at<int32_t>(net + fight::kNetMode) != 0) {
    toxic_found = uint8_t(Stop::no_eve);
    return;
  }
  const uintptr_t eve =
      reinterpret_cast<uintptr_t>(game_function<ToxicFindEve>(kToxicFindEve)(reinterpret_cast<void *>(logic)));
  if (!eve) {
    toxic_found = uint8_t(Stop::no_eve);
    return;
  }
  if (at<uint8_t>(eve + fight::kPendingDeath)) { // Logic actor +0x414, ApplyStat's early out (damage.md #35).
    toxic_found = uint8_t(Stop::dying);
    return;
  }
  toxic_found = uint8_t(Stop::none);
  if (toxic_job::effect_ctx(logic, eve, eve, weather::toxic::kEffect, weather::toxic::kLife, weather::toxic::kValue))
    ++toxic_ticks;
  if (kToxicShow) // 0 and 0: the row's own life and value.
    toxic_job::effect_ctx(logic, eve, eve, weather::toxic::kShow, 0.0f, 0.0f);
}
// Slot 1, which SB's drain calls with the job on its logic thread (the game thread in non-threaded mode).
void toxic_job_run(void *self) {
  __try {
    toxic_job_body(*static_cast<fight::Job *>(self));
  } __except (fault_filter(GetExceptionInformation(), toxic_fault_code, toxic_fault_rva, toxic_fault_address)) {
    toxic_faulted = true;
  }
}
// The vtable SB's queue sees: slot 0 frees nothing (our jobs are static), slot 1 the job, slot 2 nothing.
struct ToxicVtable {
  void *(*release)(void *, unsigned);
  void (*run)(void *);
  void (*nothing)(void *);
};
const ToxicVtable kToxicVtable = {fight::job_release, toxic_job_run, fight::job_nothing};

// The game thread's reads and the push, plain values in and out (toxic_guarded's __try).
__declspec(noinline) uint8_t toxic_body(uint64_t now) {
  using weather::toxic::Stop;
  const uintptr_t block = base + (game::kGlobalsBlock - game::kImageBase);
  const uintptr_t logic = at<uintptr_t>(block + fight::kLogicAt), net = at<uintptr_t>(block + fight::kNetAt);
  weather::toxic::Input in;
  in.amount = toxic_amount;
  in.exposed = toxic_exposed;
  in.exposed_at_ms = toxic_exposed_ms;
  in.now_ms = now;
  // The logic singleton and net mode 0, as in the job (the job finds EVE herself, on its thread).
  in.eve_present = game::plausible(logic) && game::plausible(net) && at<int32_t>(net + fight::kNetMode) == 0;
  in.theater = theater_was.plays || theater_faulted; // A theater plays: a cutscene or a talk scene.
  // The dialogue box: the UI singleton 0x1470375a8 (FUN_1421343b0's, read, never made), its weak root at +0x520 (read
  // by FUN_142ba9510), the root's dialogue widget +0x690, open while its block result +0x6a0 is below 0 (zone.md #19,
  // #20, #21: FUN_142549990 sets it to -1 at a block's start, FUN_142549a60 to the result at its end).
  const uintptr_t ui = at<uintptr_t>(base + (story::kUiAt - game::kImageBase));
  const uintptr_t root =
      game::plausible(ui) ? game_function<uintptr_t (*)(uintptr_t)>(story::kWeak)(ui + story::kRoot) : 0;
  const uintptr_t dialogue = game::plausible(root) ? at<uintptr_t>(root + story::kDialogue) : 0;
  in.dialogue = game::plausible(dialogue) && at<int32_t>(dialogue + story::kBlockResult) < 0;
  // Photo mode: the manager 0x147037440 (FUN_141add5a0's, read, never made), active at +0x38, any camera (zone.md #23,
  // #24).
  const uintptr_t photo = at<uintptr_t>(base + (fight::kPhotoMode - game::kImageBase));
  in.photo = game::plausible(photo) && at<uint8_t>(photo + fight::kPhotoActive);
  // SB's pause tags (the pause menu, a movie, a lost focus, another player's pause): the registry 0x1470373c8 +0x1e8,
  // its count +0x1f0 above its free slots +0x21c (FUN_1422b07b0's test).
  in.frozen = fight::world_paused(base, [](uint64_t a, void *out, size_t n) {
    std::memcpy(out, reinterpret_cast<const void *>(a), n);
    return true;
  });
  if (weather::toxic::due(toxic_clock, in) && !toxic_wanted)
    toxic_wanted = true, toxic_wanted_ms = now;
  const Stop why = weather::toxic::stop(toxic_clock, in);
  if (why != Stop::none) {
    toxic_wanted = false; // A pause, a roof or a calm drops a tick not pushed yet.
    return uint8_t(why);
  }
  if (toxic_wanted) {
    const uint32_t turn = at<uint32_t>(logic + fight::kTurn); // Logic +0x14, the turn (FUN_141accf80).
    // Logic +0x5c0, the logic task in flight (FUN_141ace800 waits for it, clears it and starts the next).
    const bool busy = at<uint64_t>(logic + fight::kTask) && now < toxic_wanted_ms + kToxicTaskMs;
    if (turn != toxic_turn && !busy) {
      fight::Job &j = toxic_jobs[toxic_next++ % kToxicRing];
      j.vtable = &kToxicVtable;
      const uint32_t generation = toxic_live + 1;
      j.generation = generation;
      toxic_live = generation;
      toxic_turn = turn;
      toxic_wanted = false;
      toxic_job::push(&j);
    }
  }
  return toxic_found; // none while it hurts, else what the job's last look found.
}
// __try may not hold objects with destructors itself: plain values in and out. False after a fault.
__declspec(noinline) bool toxic_guarded(uint64_t now, uint8_t &why) {
  __try {
    why = toxic_body(now);
  } __except (fault_filter(GetExceptionInformation(), toxic_fault_code, toxic_fault_rva, toxic_fault_address)) {
    toxic_faulted = true;
    return false;
  }
  return true;
}
} // namespace

// Each frame on the pinned build until the toxic latch: the damage clock and its push; coop off stops both.
void weather_tick() {
  using weather::toxic::Stop;
  uint8_t why = uint8_t(Stop::off);
  if (blocked)
    toxic_wanted = false, toxic_clock = weather::toxic::Tick();
  else if (!toxic_guarded(clock_us() / 1000, why))
    why = uint8_t(Stop::fault);
  toxic_why = why;
}
} // namespace coop::pose
