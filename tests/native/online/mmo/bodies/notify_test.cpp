// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/notify.h: a notify of another owner passes, vibration is swallowed, a footstep is pushed only for
// an audible body, an engine sound and a Niagara effect pass only for an audible body, the swap refuses a slot that
// does not hold the stub and the give-back writes only where ours sits.
#include "online/mmo/bodies/notify.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;

namespace {
constexpr uint64_t kVib = 0x10, kFoot = 0x20, kSound = 0x30, kNiagara = 0x40, kOther = 0x50;
constexpr uint64_t kNear = 1000, kFar = 2000, kHer = 3000;
void fill(Sets &s) {
  s.kinds = {kVib, kFoot, kSound, kNiagara};
  s.bodies[0] = kNear, s.bodies[1] = kFar, s.n_bodies = 2;
  s.audible[0] = kNear, s.n_audible = 1;
}
} // namespace

int main() {
  Sets s;
  fill(s);
  FootRing ring;
  FootRing::Step step;
  { // not_realm_false
    for (uint64_t vt : {kVib, kFoot, kSound, kNiagara, kOther})
      assert(gate(kHer, 7, vt, s, ring, 1) == Gate::pass_to_sb);
    assert(gate(0, 7, kVib, s, ring, 1) == Gate::pass_to_sb);
  }
  assert(gate(kNear, 7, kVib, s, ring, 1) == Gate::swallow && gate(kFar, 7, kVib, s, ring, 1) == Gate::swallow); // vibration_true
  { // footstep_pushed_only_audible
    assert(gate(kFar, 7, kFoot, s, ring, 1) == Gate::swallow && !ring.pop(step));
    assert(gate(kNear, 8, kFoot, s, ring, 5) == Gate::swallow && ring.pop(step));
    assert(step.owner == kNear && step.notify == 8 && step.at_us == 5 && !ring.pop(step));
    for (int i = 0; i < 40; ++i) // Full at 32: the rest dropped, nothing waits.
      gate(kNear, 8, kFoot, s, ring, 5);
    int n = 0;
    while (ring.pop(step))
      ++n;
    assert(n == 32);
  }
  { // sound_niagara_by_audible: audible false, not audible true
    assert(gate(kNear, 7, kSound, s, ring, 1) == Gate::pass_to_sb);
    assert(gate(kNear, 7, kNiagara, s, ring, 1) == Gate::pass_to_sb);
    assert(gate(kFar, 7, kSound, s, ring, 1) == Gate::swallow);
    assert(gate(kFar, 7, kNiagara, s, ring, 1) == Gate::swallow);
  }
  assert(gate(kNear, 7, kOther, s, ring, 1) == Gate::pass_to_sb); // other_false
  uint64_t slot = 0;
  auto cas = [&slot](uint64_t from, uint64_t to) {
    const uint64_t held = slot;
    if (held == from)
      slot = to;
    return held;
  };
  { // swap_refused_when_not_stub
    slot = 0x999;
    assert(!swap(cas, 0x111, 0x222) && slot == 0x999);
    slot = 0x111;
    assert(swap(cas, 0x111, 0x222) && slot == 0x222);
  }
  { // restore_only_ours
    slot = 0x333; // Another hook went in after ours.
    assert(!restore(cas, 0x222, 0x111) && slot == 0x333);
    slot = 0x222;
    assert(restore(cas, 0x222, 0x111) && slot == 0x111);
  }
  std::puts("online/mmo/bodies notify_test ok");
}
