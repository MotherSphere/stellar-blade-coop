// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// The weather, the worker's side: Lua's asks (world/weather/weather.lua), the log and coop-status.txt's wx= and wxf=
// lines (world/weather/weather.h). The weather is the shared calendar's at the shared clock (game/worldclock.h,
// glue/tick/clock_shared.inc), with the overrides of glue/tick/weather_worker_shared.inc. Lua alone decides solo: it
// asks set only in solo and clear when solo ends. coop weather bench (Lua, solo only) asks weather bench at the start of
// each window it measures: the frame times start again (glue/tick/worker.inc's frame_bench) and, from the first ask
// on, the status carries a third line wxt= with that window's frame p50, p95, p99 in us and its frame count.

namespace coop::pose {

namespace {
weather::State weather_state = weather::State::none; // Lua's last want.
uint8_t weather_region = worldclock::kNoRegion;
bool weather_exposed = false;
int weather_logged_state = -1; // The DLL says nothing until the first want.
uint8_t weather_logged_region = worldclock::kNoRegion;
std::string weather_lines;     // The two status lines as last written, with their newlines.
uint64_t weather_lines_ms = 0; // When they were written; 0 asks for a new write.
constexpr uint64_t kWeatherLinesMs = 250;
constexpr uint64_t kForecastMs = 7200000; // The forecast's horizon: 120 real minutes.
bool weather_bench_on = false; // A bench ask came: the wxt= line is written.
} // namespace

// Lua's weather request.
void ask_weather(const Request &r) {
  weather_lines_ms = 0;
  switch (r.weather) {
  case WeatherAsk::want:
    weather_state = weather::State(r.wx_state);
    weather_region = r.region;
    weather_exposed = r.exposed;
    break;
  case WeatherAsk::set: {
    if (weather_region >= worldclock::kRegions) {
      say("weather: set refused: no weather region on this map");
      break;
    }
    const uint64_t now = now_ms();
    const worldclock::Override o{weather_region, now, now + uint64_t(r.hours) * uint64_t(worldclock::kHourMs),
                                 r.kind, 1.0f, 60000, worldclock::Src::test};
    weather_overrides_write([&](worldclock::Overrides &t) { t.put(o); });
    say(std::string("weather: test ") + worldclock::word(r.kind) + " for " + std::to_string(r.hours) +
        " game hours in " + weather::region_name(weather_region));
    break;
  }
  case WeatherAsk::clear: {
    bool had = false;
    for (int i = 0; i < weather_overrides.n; ++i)
      had = had || weather_overrides.e[i].src == worldclock::Src::test;
    if (had) {
      weather_overrides_write([](worldclock::Overrides &t) { t.clear(worldclock::Src::test); });
      say("weather: test spells cleared");
    }
    break;
  }
  case WeatherAsk::bench: {
    std::lock_guard<std::mutex> lock(frame_m);
    frame_bench.clear();
    weather_bench_on = true;
    break;
  }
  }
}

// Each worker pass: a line for each new state or region Lua asks. Nothing on a timer.
void weather_pass() {
  if (int(weather_state) == weather_logged_state && weather_region == weather_logged_region)
    return;
  weather_logged_state = int(weather_state);
  weather_logged_region = weather_region;
  say(std::string("weather: ") + weather::word(weather_state) + " in " + weather::region_name(weather_region));
}

// coop-status.txt's wx= and wxf= lines, each with its newline: rewritten after an ask and at most every 250 ms.
std::string weather_status() {
  const uint64_t now = now_ms();
  if (weather_lines_ms && now >= weather_lines_ms && now - weather_lines_ms < kWeatherLinesMs)
    return weather_lines;
  const worldclock::Weather w = worldclock::weather_at(weather_region, now, &weather_overrides);
  worldclock::Coming all[2 * worldclock::kRegions];
  int n = 0;
  for (uint8_t r = 0; r < worldclock::kRegions; ++r)
    n += worldclock::forecast(r, now, kForecastMs, all + n);
  weather_lines = weather::line(weather_state, weather_region, w, worldclock::Src(clock_src.load())) + "\n" +
                  weather::forecast_line(all, n) + "\n";
  if (weather_bench_on) {
    static FrameTimes window; // A copy taken under the lock, read outside it: the game thread never waits long.
    {
      std::lock_guard<std::mutex> lock(frame_m);
      window = frame_bench;
    }
    weather_lines += weather::bench_line(window.pct(50), window.pct(95), window.pct(99), window.size()) + "\n";
  }
  weather_lines_ms = now ? now : 1;
  return weather_lines;
}

} // namespace coop::pose
