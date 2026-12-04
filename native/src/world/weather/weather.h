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
// tox: the toxic storm's damage ticks started on EVE since the DLL loaded.
inline std::string line(State s, uint8_t region, const worldclock::Weather &w, worldclock::Src src, uint32_t tox) {
  const worldclock::Src shown = w.src == worldclock::Src::test || w.src == worldclock::Src::server ? w.src : src;
  char b[256];
  std::snprintf(b, sizeof b, "wx=%s r=%s k=%s a=%.3f w=%.3f m=%.3f au=%d bolt=%u,%u,%u src=%s cal=%u tox=%u", word(s),
                region_name(region), worldclock::word(w.kind), double(w.amount) + 0.0, double(w.wind) + 0.0,
                double(w.mist) + 0.0, w.aurora ? 1 : 0, unsigned(w.bolt.n), unsigned(w.bolt.age_ms),
                unsigned(w.bolt.metres), worldclock::word(shown), unsigned(worldclock::kCalendar), unsigned(tox));
  return b;
}

// The wxf= row, no newline: now=<the shared clock in UTC seconds>, then each coming spell as region:kind:from:to in UTC
// seconds on that clock, separated by ';'. Lua compares the spells with that now, never with the PC's own clock.
inline std::string forecast_line(uint64_t now_ms, const worldclock::Coming *c, int n) {
  std::string s = "wxf=now=" + std::to_string(now_ms / 1000);
  for (int i = 0; i < n; ++i) {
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
// Lua sends the exposure every 500 ms (every second pass, so its asks never fill the link's request queue); older
// than 1.5 s means it stopped.
constexpr uint64_t kStaleMs = 1500;

// The damage: SB's own environment hit LV_FireZone_Damage (EffectTable 7000013: HP, MaxHPRate, -2.0,
// IndependentTime 0.01 s, ends by itself; weather/ghidra/damage.md #5, #20), never 7000012 or another Infinite row.
constexpr int32_t kEffect = 7000013;
// Its context life: 0 keeps the row's 0.01 s (effect +0x74 = ctx +0x0c takes row +0x19c when 0 or less, damage.md #18).
constexpr float kLife = 0.0f;
// Its context value: -1.0 for 1 % of max HP a tick (effect +0x78 = ctx +0x10 replaces the row's -2.0 when not 0,
// damage.md #18; MaxHPRate deals value / 100 x MaxHP, #30).
constexpr float kValue = -1.0f;
// HitImpactTiny_Poison (EffectTable 6100025: no stat, 0.5 s, show Hit/Result_Hit_Impact_TinyPoison; damage.md #8),
// started beside each tick while the glue's show switch is on.
constexpr int32_t kShow = 6100025;

// Why no tick runs, in the order stop() tests them: the log line's word after "toxic: stopped".
enum class Stop : uint8_t { none, calm, covered, stale, no_eve, dying, scene, talk, photo, paused, fault, off };
inline const char *word(Stop s) {
  static const char *const words[] = {"none",  "calm", "covered",    "stale exposure", "no EVE", "pending death",
                                      "scene", "talk", "photo mode", "paused",         "fault",  "coop off"};
  return words[static_cast<int>(s)];
}
// The first reason no tick may run now (t as due() left it), none when one may.
inline Stop stop(const Tick &t, const Input &in) {
  if (!t.armed) return Stop::calm;
  if (!in.exposed) return Stop::covered;
  if (in.now_ms > in.exposed_at_ms + kStaleMs) return Stop::stale;
  if (!in.eve_present) return Stop::no_eve;
  if (in.pending_death) return Stop::dying;
  if (in.theater) return Stop::scene;
  if (in.dialogue) return Stop::talk;
  if (in.photo) return Stop::photo;
  if (in.frozen) return Stop::paused;
  return Stop::none;
}

// The amount the clock sees: the toxic storm's while the state is on or held, else 0. A hold (photo mode, another
// player's pause) keeps the clock armed, so the resume does not tick at once; the pause itself stops the ticks.
inline float amount(State s, const worldclock::Weather &w) {
  return (s == State::on || s == State::held) && w.kind == worldclock::Kind::toxic ? w.amount : 0.0f;
}

// True when one damage tick is due now; it then counts from now.
inline bool due(Tick &t, const Input &in) {
  if (!t.armed && in.amount >= kArm) {
    t.armed = true;
    t.last_ms = in.now_ms - kEveryMs; // Unsigned wrap on purpose: the first tick is due at once.
  } else if (t.armed && in.amount < kDisarm) {
    t.armed = false;
  }
  if (stop(t, in) != Stop::none) return false;
  if (in.now_ms - t.last_ms < kEveryMs) return false;
  t.last_ms = in.now_ms;
  return true;
}

} // namespace toxic

} // namespace coop::weather
