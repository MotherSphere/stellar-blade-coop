// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// game/frametime.h on the build machine: the percentiles of the last 4096 frame spacings.
#include "game/frametime.h"

#include <cassert>

using coop::FrameTimes;

int main() {
  static FrameTimes t;
  assert(t.pct(50) == 0 && t.pct(99) == 0 && t.size() == 0); // Empty gives 0.
  for (uint32_t i = 100; i >= 1; --i) // Any order.
    t.add(i);
  assert(t.size() == 100 && t.pct(50) == 50 && t.pct(95) == 95 && t.pct(99) == 99 && t.pct(100) == 100);
  t.clear();
  assert(t.size() == 0 && t.pct(50) == 0);
  // 5000 samples keep the last 4096: 1..904 drop out, 905..5000 stay.
  for (uint32_t i = 1; i <= 5000; ++i)
    t.add(i);
  assert(t.size() == 4096 && t.pct(0) == 905 && t.pct(100) == 5000 && t.pct(50) == 905 + 2047);
  return 0;
}
