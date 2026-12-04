// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// world/weather/weather.h on the build machine: the state words, the wx= and wxf= status lines.
#include "world/weather/weather.h"

#include "game/poise.h"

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
  assert(weather::line(State::on, 4, w, worldclock::Src::steam, 0) ==
         "wx=on r=xion k=storm a=0.750 w=0.525 m=0.000 au=0 bolt=170000123,2500,1029 src=steam cal=1 tox=0");
  worldclock::Weather clear;
  assert(weather::line(State::none, 127, clear, worldclock::Src::pc, 0) ==
         "wx=none r=none k=clear a=0.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1 tox=0");
  clear.src = worldclock::Src::test, clear.aurora = true, clear.mist = 1;
  assert(weather::line(State::held, 0, clear, worldclock::Src::steam, 4294967295u) ==
         "wx=held r=wasteland k=clear a=0.000 w=0.000 m=1.000 au=1 bolt=0,0,0 src=test cal=1 tox=4294967295");

  // 3. The wxf= line: the shared clock's now, then none, one, two entries, in UTC seconds.
  assert(weather::forecast_line(1763380000999ULL, nullptr, 0) == "wxf=now=1763380000");
  const worldclock::Coming c[2] = {{1, worldclock::Kind::sand, 1763380920000ULL, 1763381370000ULL},
                                   {9, worldclock::Kind::rain, 1763384000999ULL, 1763385000000ULL}};
  assert(weather::forecast_line(1763380000999ULL, c, 1) == "wxf=now=1763380000;desert:sand:1763380920:1763381370");
  assert(weather::forecast_line(1763380000999ULL, c, 2) ==
         "wxf=now=1763380000;desert:sand:1763380920:1763381370;halls:rain:1763384000:1763385000");

  // 4. The bench's wxt= line: frame p50, p95, p99 in us and the frame count of the window.
  assert(weather::bench_line(16667, 17012, 33340, 3598) == "wxt=p50=16667 p95=17012 p99=33340 n=3598");
  assert(weather::bench_line(0, 0, 0, 0) == "wxt=p50=0 p95=0 p99=0 n=0");

  // 5. The toxic tick: armed at amount 0.5, kept down to 0.4, one tick every 2 s while EVE is exposed.
  using weather::toxic::due;
  weather::toxic::Tick t{};
  weather::toxic::Input in{};
  in.amount = 0.49f, in.exposed = true, in.eve_present = true;
  assert(!due(t, in) && !t.armed); // Below the arm level.
  in.amount = 0.5f;
  assert(due(t, in) && t.armed); // Arms and ticks at 0 ms.
  in.now_ms = in.exposed_at_ms = 1999;
  assert(!due(t, in));
  in.now_ms = in.exposed_at_ms = 2000;
  assert(due(t, in));
  in.amount = 0.45f, in.now_ms = in.exposed_at_ms = 4000;
  assert(due(t, in) && t.armed); // Still armed between 0.4 and 0.5.
  in.amount = 0.39f, in.now_ms = in.exposed_at_ms = 6000;
  assert(!due(t, in) && !t.armed); // Disarmed under 0.4.
  in.amount = 0.45f, in.now_ms = in.exposed_at_ms = 8000;
  assert(!due(t, in) && !t.armed); // Not armed again under 0.5.

  // Each pause, a stale exposure, no EVE and a pending death give no tick; low HP is not a condition.
  auto fresh = [](uint64_t now) {
    weather::toxic::Input i{};
    i.amount = 1.0f, i.exposed = true, i.eve_present = true, i.now_ms = now, i.exposed_at_ms = now;
    return i;
  };
  bool weather::toxic::Input::*pauses[] = {&weather::toxic::Input::theater, &weather::toxic::Input::dialogue,
                                           &weather::toxic::Input::photo, &weather::toxic::Input::frozen,
                                           &weather::toxic::Input::pending_death};
  for (auto pause : pauses) {
    weather::toxic::Tick p{};
    auto i = fresh(10000);
    i.*pause = true;
    assert(!due(p, i));
    i.*pause = false;
    assert(due(p, i)); // Ticks once the pause ends.
  }
  {
    weather::toxic::Tick p{};
    auto i = fresh(10000);
    i.exposed = false;
    assert(!due(p, i)); // Under cover.
    i.eve_present = false, i.exposed = true;
    assert(!due(p, i)); // No EVE.
    i = fresh(10000);
    i.exposed_at_ms = 8499; // Exposure 1501 ms old.
    assert(!due(p, i));
    i.exposed_at_ms = 8500; // 1500 ms old: still fresh.
    assert(due(p, i));
  }

  // 6. Why no tick runs: the first reason in the order of the log line, none while one may run.
  {
    using weather::toxic::Stop;
    using weather::toxic::stop;
    weather::toxic::Tick p{};
    auto i = fresh(10000);
    assert(stop(p, i) == Stop::calm); // Not armed yet.
    assert(due(p, i) && stop(p, i) == Stop::none);
    i.theater = i.photo = true;
    assert(stop(p, i) == Stop::scene); // The first of two.
    i = fresh(10000);
    i.exposed = false, i.eve_present = false;
    assert(stop(p, i) == Stop::covered);
    i = fresh(10000);
    i.exposed_at_ms = 8499;
    assert(stop(p, i) == Stop::stale);
    const char *words[] = {"none",          "calm",  "covered", "stale exposure", "no EVE", "pending death",
                           "scene",         "talk",  "photo mode", "paused",       "fault",  "coop off"};
    for (int k = 0; k < 12; ++k)
      assert(std::strcmp(weather::toxic::word(Stop(k)), words[k]) == 0);
  }

  // 7. The damage: SB's LV_FireZone_Damage at 1 % of max HP, its life left to the row; the poison show's row.
  static_assert(weather::toxic::kEffect == 7000013 && weather::toxic::kShow == 6100025);
  static_assert(weather::toxic::kLife == 0.0f && weather::toxic::kValue == -1.0f);
  {
    uint8_t ctx[poise::kContextSize] = {};
    std::memset(ctx, 0x55, sizeof ctx);
    poise::fill_context(ctx, weather::toxic::kLife, weather::toxic::kValue);
    float life = 1, value = 0;
    std::memcpy(&life, ctx + 0x0c, sizeof life);
    std::memcpy(&value, ctx + 0x10, sizeof value);
    assert(life == 0.0f && value == -1.0f);
  }

  // 8. The clock's amount: the toxic storm's while on or held, so a pause keeps it armed; 0 in any other state or kind.
  {
    worldclock::Weather w;
    w.kind = worldclock::Kind::toxic, w.amount = 0.8f;
    assert(weather::toxic::amount(State::on, w) == 0.8f && weather::toxic::amount(State::held, w) == 0.8f);
    for (State s : {State::off, State::still, State::none, State::down})
      assert(weather::toxic::amount(s, w) == 0.0f);
    w.kind = worldclock::Kind::sand;
    assert(weather::toxic::amount(State::on, w) == 0.0f);
  }
  return 0;
}
