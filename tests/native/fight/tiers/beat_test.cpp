// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// World tiers' job beat on the build machine: one arm, no second while it beats or the turn stands still, the re-arm
// after 500 ms, the pause, the task's wait, the latch after a ring of pushes that never ran, stale and doubled runs.
#include "fight/tiers/beat.h"

#include <cassert>
#include <cstdio>
#include <string>

using coop::fight::Job;
using coop::fight::tiers::Beat;

int main() {
  { // One arm; none again while it beats; a run of that job does the turn once.
    Beat b;
    Job *j = b.arm(true, 10, false, 0, 1000);
    assert(j && !b.arm(true, 11, false, 0, 1100));
    assert(b.fresh(*j, 11));
    b.worked(*j, 11, 1110);
    assert(!b.fresh(*j, 11) && b.fresh(*j, 12));
    // The job runs each turn: the beat keeps the game thread from arming another.
    b.worked(*j, 12, 1500);
    assert(!b.arm(true, 13, false, 0, 1600));
  }
  { // An arm that never ran: none while the turn stands still, a new one 500 ms later once it moved. The old one is
    // stale from then on.
    Beat b;
    Job *a = b.arm(true, 10, false, 0, 0);
    assert(a && !b.arm(true, 10, false, 0, 600));
    Job *c = b.arm(true, 11, false, 0, 700);
    assert(c && c != a && !b.fresh(*a, 12) && b.fresh(*c, 12));
    assert(b.stale(*a) && !b.stale(*c));
  }
  { // Off: no arm. The next on arms at once.
    Beat b;
    assert(!b.arm(false, 10, false, 0, 0));
    assert(b.arm(true, 10, false, 0, 10));
    assert(!b.arm(false, 11, false, 0, 20) && b.arm(true, 12, false, 0, 30));
  }
  { // Paused: no arm. The beat starts again at the resume.
    Beat b;
    Job *j = b.arm(true, 10, false, 0, 0);
    assert(j && !b.arm(true, 11, true, 0, 900) && !b.arm(true, 12, false, 0, 1000));
    assert(b.arm(true, 13, false, 0, 1500));
  }
  { // A logic task in flight: the arm waits 500 ms, then goes.
    Beat b;
    assert(!b.arm(true, 10, false, 1, 0) && !b.arm(true, 11, false, 1, 499) && b.arm(true, 12, false, 1, 500));
  }
  { // Nine arms that never ran latch the part with why noturn; a run in between starts the count again.
    Beat b;
    uint32_t turn = 0;
    uint64_t now = 0;
    for (int i = 0; i < 8; ++i, now += 600)
      assert(b.arm(true, ++turn, false, 0, now));
    assert(!b.arm(true, ++turn, false, 0, now) && b.latched() && std::string(b.why()) == "noturn");
    Beat c;
    Job *last = nullptr;
    for (int i = 0; i < 8; ++i, now += 600)
      last = c.arm(true, ++turn, false, 0, now);
    assert(c.fresh(*last, turn) && c.arm(true, ++turn, false, 0, now + 600) && !c.latched());
  }
  { // A latch keeps its first why and stops every arm.
    Beat b;
    b.latch("fault");
    b.latch("noturn");
    assert(!b.arm(true, 1, false, 0, 0) && std::string(b.why()) == "fault");
  }
  std::puts("beat_test ok");
  return 0;
}
