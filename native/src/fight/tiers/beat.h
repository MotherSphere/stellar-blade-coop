// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// fight.tiers' copy of fight.enemies' job beat (fight/enemies/engine_run.h: Engine::arm and the start of
// Engine::simulate), without the fight's counts, sessions and lifts. Pure: the glue reads the globals and calls SB.
// The game thread arms one job of a ring of 8 when the last arm has not run for 500 ms and the logic turn moved. The
// job pushes itself again from inside SB's drain each turn, where it lands on the next turn. A push that never runs
// stays in SB's queue until a Logic Reset: a ring's worth of them latches the part (why noturn). A bumped generation
// makes every older entry stale, whichever object it holds. tests/native/fight/tiers/beat_test.cpp checks this file.
#pragma once

#include <atomic>
#include <cstddef>
#include <cstdint>

#include "game/types.h" // fight::Job, kRing, kHeartbeatMs, kFallbackMs, kNever

namespace coop::fight::tiers {

class Beat {
public:
  void init(const void *vtable) {
    for (fight::Job &j : ring_)
      j.vtable = vtable;
  }

  // Game thread, each frame. go: on, not held off, SB's globals made, the net mode 0 and the turn read. paused: SB
  // holds a pause tag (its 0 s ticks move the turn while our entry waits). task: logic +0x5c0, a logic task in flight
  // (an arm then waits up to 500 ms). The job to push now, or null.
  fight::Job *arm(bool go, uint32_t turn, bool paused, uint64_t task, uint64_t now_ms) {
    if (!go || latched_) {
      armed_ = waiting_ = false;
      return nullptr;
    }
    if (paused) {
      heartbeat_ms_ = now_ms;
      waiting_ = false;
      return nullptr;
    }
    const bool beats = now_ms < heartbeat_ms_ + fight::kHeartbeatMs, still = turn == seen_turn_;
    seen_turn_ = turn;
    if (armed_ && (beats || still)) {
      waiting_ = waiting_ && !beats;
      return nullptr;
    }
    if (task) {
      if (!waiting_)
        waiting_ = true, waiting_ms_ = now_ms;
      if (now_ms < waiting_ms_ + fight::kFallbackMs)
        return nullptr;
    }
    waiting_ = false;
    if (++idle_arms_ > fight::kRing) {
      latch("noturn");
      return nullptr;
    }
    fight::Job &j = ring_[next_++ % fight::kRing];
    j.last_turn = fight::kNever;
    j.generation = generation_ + 1;
    ++generation_;
    heartbeat_ms_ = now_ms;
    armed_ = true;
    return &j;
  }

  // Logic thread, before any read: an old arm's job, which returns with no latch, as fight's Engine::simulate does.
  bool stale(const fight::Job &job) const { return job.generation != generation_; }
  // Logic thread, first in Simulate: false for an old arm's job or a second run in one turn (nothing done, no push).
  bool fresh(fight::Job &job, uint32_t turn) {
    if (job.generation != generation_)
      return false;
    idle_arms_ = 0; // The live arm's push reached its turn.
    return job.last_turn != turn;
  }
  // Logic thread, once the turn's work is done: this turn counts. The beat goes on.
  void worked(fight::Job &job, uint32_t turn, uint64_t now_ms) {
    job.last_turn = turn;
    heartbeat_ms_ = now_ms;
  }

  // A latch from either thread: no arm again until the game restarts. The first why stays.
  void latch(const char *why) {
    const char *none = nullptr;
    why_.compare_exchange_strong(none, why);
    latched_ = true;
  }
  bool latched() const { return latched_; }
  const char *why() const {
    const char *w = why_;
    return w ? w : "none";
  }

private:
  fight::Job ring_[fight::kRing]; // Never freed: SB's queue may hold one. The DLL is pinned.
  std::atomic<uint32_t> generation_{0}, idle_arms_{0};
  std::atomic<uint64_t> heartbeat_ms_{0};
  std::atomic<bool> latched_{false};
  std::atomic<const char *> why_{nullptr};
  uint32_t seen_turn_ = fight::kNever; // The game thread's.
  size_t next_ = 0;
  bool armed_ = false, waiting_ = false;
  uint64_t waiting_ms_ = 0;
};

} // namespace coop::fight::tiers
