// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// world/weather/weather.h on the build machine: the state words, the wx= and wxf= status lines.
#include "world/weather/weather.h"

#include <cassert>
#include <cstring>
#include <string>

using namespace coop;
using weather::State;

int main() {
  // 1. The state words, in the order of the weather request.
  const char *words[] = {"on", "off", "held", "still", "none", "down"};
  for (int i = 0; i < 6; ++i)
    assert(std::strcmp(weather::word(State(i)), words[i]) == 0);

  // 2. The wx= line: the clock's source, or the override's where one covers t.
  worldclock::Weather w;
  w.kind = worldclock::Kind::storm, w.amount = 0.75f, w.wind = 0.525f, w.mist = 0, w.aurora = false;
  w.bolt = worldclock::Bolt{170000123, 2500, 1029};
  assert(weather::line(State::on, 4, w, worldclock::Src::steam) ==
         "wx=on r=xion k=storm a=0.750 w=0.525 m=0.000 au=0 bolt=170000123,2500,1029 src=steam cal=1");
  worldclock::Weather clear;
  assert(weather::line(State::none, 127, clear, worldclock::Src::pc) ==
         "wx=none r=none k=clear a=0.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1");
  clear.src = worldclock::Src::test, clear.aurora = true, clear.mist = 1;
  assert(weather::line(State::held, 0, clear, worldclock::Src::steam) ==
         "wx=held r=wasteland k=clear a=0.000 w=0.000 m=1.000 au=1 bolt=0,0,0 src=test cal=1");

  // 3. The wxf= line: none, one, two entries, in UTC seconds.
  assert(weather::forecast_line(nullptr, 0) == "wxf=");
  const worldclock::Coming c[2] = {{1, worldclock::Kind::sand, 1763380920000ULL, 1763381370000ULL},
                                   {9, worldclock::Kind::rain, 1763384000999ULL, 1763385000000ULL}};
  assert(weather::forecast_line(c, 1) == "wxf=desert:sand:1763380920:1763381370");
  assert(weather::forecast_line(c, 2) ==
         "wxf=desert:sand:1763380920:1763381370;halls:rain:1763384000:1763385000");

  // 4. The bench's wxt= line: frame p50, p95, p99 in us and the frame count of the window.
  assert(weather::bench_line(16667, 17012, 33340, 3598) == "wxt=p50=16667 p95=17012 p99=33340 n=3598");
  assert(weather::bench_line(0, 0, 0, 0) == "wxt=p50=0 p95=0 p99=0 n=0");
  return 0;
}
