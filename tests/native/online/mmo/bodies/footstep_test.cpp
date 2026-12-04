// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/footstep.h, the copy's own test: 32 footsteps a second for all realm bodies, the rest dropped and
// counted; her surface's record, else surface 0's, else none.
#include "online/mmo/bodies/footstep.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;

int main() {
  { // cap_32_a_second
    FootCap c;
    constexpr uint64_t T = 7'000'000;
    for (int i = 0; i < 32; ++i)
      assert(c.admit(T + uint64_t(i) * 1000));
    assert(!c.admit(T + 40'000) && !c.admit(T + 999'999) && c.dropped() == 2);
    assert(c.admit(T + 1'000'000));                                  // The first step's second is over.
    assert(!c.admit(T + 1'000'500) && c.admit(T + 1'001'000));       // One a millisecond again as they age out.
    assert(c.dropped() == 3);
  }
  { // surface_zero_fallback
    int asked = 0;
    const auto find = [&asked](uint8_t s) -> uint64_t {
      ++asked;
      return s == 0 ? 0x500 : s == 7 ? 0x700 : 0;
    };
    assert(surface_record(find, 7) == 0x700 && asked == 1);
    assert(surface_record(find, 9) == 0x500 && asked == 3);   // No record for 9: surface 0's.
    assert(surface_record(find, 0x109) == 0x500);              // SB reads the byte.
    assert(surface_record(find, 0x107) == 0x700);
    const auto none = [](uint8_t) -> uint64_t { return 0; };
    assert(surface_record(none, 9) == 0 && surface_record(none, 0) == 0);
  }
  std::puts("online/mmo/bodies footstep_test ok");
}
