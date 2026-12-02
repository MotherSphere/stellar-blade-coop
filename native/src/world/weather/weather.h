// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The weather's state words and its status lines, free of Windows, tested by
// tests/native/world/weather/weather_test.cpp. The weather itself is the shared calendar's (game/worldclock.h): every
// PC computes the same one from the same clock, with no network line. Lua (world/weather/rule.lua) reads the lines.
#pragma once

#include <cstdint>
#include <cstdio>
#include <string>

#include "game/worldclock.h"

namespace coop::weather {

// on: drawn; off: the setting, in solo; held: photo mode or another player's pause; still: a pinned hour; none: no
// region on this map; down: the zone rule (Boss Challenge, training room, the SBO lobby).
enum class State : uint8_t { on, off, held, still, none, down };

inline const char *word(State s) {
  static const char *const words[] = {"on", "off", "held", "still", "none", "down"};
  return words[static_cast<int>(s)];
}

inline const char *region_name(uint8_t region) {
  return region < worldclock::kRegions ? worldclock::kRegionTable[region].name : "none";
}

// The wx= row, no newline. src is the clock's; an override's source (test, server) shows instead where one covers t.
inline std::string line(State s, uint8_t region, const worldclock::Weather &w, worldclock::Src src) {
  const worldclock::Src shown = w.src == worldclock::Src::test || w.src == worldclock::Src::server ? w.src : src;
  char b[256];
  std::snprintf(b, sizeof b, "wx=%s r=%s k=%s a=%.3f w=%.3f m=%.3f au=%d bolt=%u,%u,%u src=%s cal=%u", word(s),
                region_name(region), worldclock::word(w.kind), double(w.amount) + 0.0, double(w.wind) + 0.0,
                double(w.mist) + 0.0, w.aurora ? 1 : 0, unsigned(w.bolt.n), unsigned(w.bolt.age_ms),
                unsigned(w.bolt.metres), worldclock::word(shown), unsigned(worldclock::kCalendar));
  return b;
}

// The wxf= row, no newline: each coming spell as region:kind:from:to in UTC seconds, separated by ';'.
inline std::string forecast_line(const worldclock::Coming *c, int n) {
  std::string s = "wxf=";
  for (int i = 0; i < n; ++i) {
    if (i)
      s += ';';
    s += std::string(region_name(c[i].region)) + ":" + worldclock::word(c[i].kind) + ":" +
         std::to_string(c[i].from_ms / 1000) + ":" + std::to_string(c[i].to_ms / 1000);
  }
  return s;
}

// The wxt= row of coop weather bench, no newline: the window's frame p50, p95, p99 in us and its frame count.
inline std::string bench_line(uint32_t p50, uint32_t p95, uint32_t p99, int n) {
  char b[96];
  std::snprintf(b, sizeof b, "wxt=p50=%u p95=%u p99=%u n=%d", unsigned(p50), unsigned(p95), unsigned(p99), n);
  return b;
}

// The toxic storm's damage clock, on the game thread. It hurts EVE only while she is exposed and out of every pause;
// it has no HP condition, so it can kill her (her decision).
namespace toxic {

struct Input {
  float amount = 0;           // The toxic storm's amount in her region, 0 when another kind runs.
  bool exposed = false;       // No roof over EVE, from Lua's last cover pass.
  uint64_t exposed_at_ms = 0; // When Lua sent that exposure.
  bool theater = false, dialogue = false, photo = false, frozen = false;
  bool eve_present = false, pending_death = false;
  uint64_t now_ms = 0;
};
struct Tick {
  bool armed = false;
  uint64_t last_ms = 0;
};

constexpr float kArm = 0.5f, kDisarm = 0.4f; // Two levels, so an amount near one of them does not flap.
constexpr uint64_t kEveryMs = 2000;          // One tick every 2 s.
constexpr uint64_t kStaleMs = 1000;          // Lua sends the exposure every 250 ms; older than 1 s means it stopped.

// True when one damage tick is due now; it then counts from now.
inline bool due(Tick &t, const Input &in) {
  if (!t.armed && in.amount >= kArm) {
    t.armed = true;
    t.last_ms = in.now_ms - kEveryMs; // Unsigned wrap on purpose: the first tick is due at once.
  } else if (t.armed && in.amount < kDisarm) {
    t.armed = false;
  }
  if (!t.armed || !in.exposed || !in.eve_present || in.pending_death) return false;
  if (in.theater || in.dialogue || in.photo || in.frozen) return false;
  if (in.now_ms > in.exposed_at_ms + kStaleMs) return false;
  if (in.now_ms - t.last_ms < kEveryMs) return false;
  t.last_ms = in.now_ms;
  return true;
}

} // namespace toxic

} // namespace coop::weather
