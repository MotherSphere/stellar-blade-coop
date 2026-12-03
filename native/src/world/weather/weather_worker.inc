// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// The weather, the worker's side: Lua's asks (world/weather/weather.lua), the log and coop-status.txt's wx= and wxf=
// lines (world/weather/weather.h). The weather is the shared calendar's at the shared clock (game/worldclock.h,
// glue/tick/clock_shared.inc), with the overrides of glue/tick/weather_worker_shared.inc. Lua alone decides solo: it
// asks set only in solo and clear when solo ends. coop weather bench (Lua, solo only) asks weather bench at the start
// of each window it measures: the frame times start again (glue/tick/worker.inc's frame_bench) and, from the first
// ask on, the status carries a third line wxt= with that window's frame p50, p95, p99 in us and its frame count.
// The toxic storm's damage (world/weather/weather_game.inc, after this part): the worker hands the game thread the
// toxic amount where she is (0 unless the state is on) and Lua's last exposure with its time. The wx= line's tox=
// counts the ticks the job started. One log line when the damage starts ("toxic: hurting"), one when it stops with its
// reason, the toxic part's fault once.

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
// The toxic damage's handover. The worker's to the game thread: the amount, the exposure and its time (clock_us() in
// ms).
std::atomic<float> toxic_amount{0};
std::atomic<bool> toxic_exposed{false};
std::atomic<uint64_t> toxic_exposed_ms{0};
// The game part's to the worker: the ticks started on EVE, why none runs (weather::toxic::Stop, none while it hurts),
// its latch (the first fault on either thread turns the toxic damage off for the run).
std::atomic<uint32_t> toxic_ticks{0};
std::atomic<uint8_t> toxic_why{uint8_t(weather::toxic::Stop::calm)};
std::atomic<bool> toxic_faulted{false};
std::atomic<uint64_t> toxic_fault_code{0}, toxic_fault_rva{0}, toxic_fault_address{0};
uint8_t toxic_logged = uint8_t(weather::toxic::Stop::calm); // The worker's last logged reason.
bool toxic_fault_logged = false;
} // namespace

// Lua's weather request.
void ask_weather(const Request &r) {
  weather_lines_ms = 0;
  switch (r.weather) {
  case WeatherAsk::want:
    weather_state = weather::State(r.wx_state);
    weather_region = r.region;
    weather_exposed = r.exposed;
    toxic_exposed = r.exposed;
    toxic_exposed_ms = clock_us() / 1000;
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

// Each worker pass: a line for each new state or region Lua asks, one when the toxic damage starts or stops, the toxic
// part's fault once. Nothing on a timer.
void weather_pass() {
  if (toxic_faulted && !toxic_fault_logged) {
    toxic_fault_logged = true;
    char text[200];
    std::snprintf(text, sizeof text, "toxic fault 0x%08llx in %s reading 0x%llx: the toxic damage off for the run",
                  static_cast<unsigned long long>(toxic_fault_code.load()), fault_where(toxic_fault_rva).c_str(),
                  static_cast<unsigned long long>(toxic_fault_address.load()));
    say(text);
  }
  using weather::toxic::Stop;
  if (const uint8_t why = toxic_why; why != toxic_logged) {
    if (why == uint8_t(Stop::none))
      say("toxic: hurting");
    else if (toxic_logged == uint8_t(Stop::none))
      say(std::string("toxic: stopped (") + weather::toxic::word(Stop(why)) + ")");
    toxic_logged = why;
  }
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
  toxic_amount = weather_state == weather::State::on && w.kind == worldclock::Kind::toxic ? w.amount : 0.0f;
  worldclock::Coming all[2 * worldclock::kRegions];
  int n = 0;
  for (uint8_t r = 0; r < worldclock::kRegions; ++r)
    n += worldclock::forecast(r, now, kForecastMs, all + n);
  weather_lines = weather::line(weather_state, weather_region, w, worldclock::Src(clock_src.load()), toxic_ticks) +
                  "\n" + weather::forecast_line(all, n) + "\n";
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
