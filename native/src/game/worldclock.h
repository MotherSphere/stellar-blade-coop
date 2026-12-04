// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The shared world clock and the weather calendar, free of Windows, tested by tests/native/game/worldclock_test.cpp.
// One real hour is one game day: t is UTC ms plus the clock offset (0, Steam's or later the realm's), day = floor((t -
// 120 s) / 3600 s), hour = 24 * (((t - 120 s) mod 3600 s) / 3600 s). The calendar draws at most one spell a game day
// in each weather region, plus the mist and aurora overlays, from splitmix64 of (day * 2^32 + region, salt,
// kCalendar). Integers decide every draw; doubles only shape the ramps, so every x64 PC gets the same weather from the
// same t. kRegionTable gives each region its weights out of 48 game days (clear, rain, storm, snow, sand, toxic,
// wind) and whether it gets the dawn mist and the night aurora; its index is the region number every request
// carries (core/regions.lua holds the same list). A change of kCalendar or of a weight is a wire change: bump
// kProtocol (link/protocol.h).
#pragma once

#include <cstdint>

namespace coop::worldclock {

constexpr uint32_t kCalendar = 1;
constexpr int kRegions = 10;
constexpr uint8_t kNoRegion = 127;
constexpr int64_t kDayMs = 3600000, kHourMs = 150000, kMidnightMs = 120000; // A game day, a game hour, :02.

enum class Kind : uint8_t { clear, rain, storm, snow, sand, toxic, wind };
enum class Src : uint8_t { pc, steam, realm, test, server };
constexpr int kKinds = 7;

inline const char *word(Kind k) {
  static const char *const words[] = {"clear", "rain", "storm", "snow", "sand", "toxic", "wind"};
  return words[static_cast<int>(k)];
}
inline const char *word(Src s) {
  static const char *const words[] = {"pc", "steam", "realm", "test", "server"};
  return words[static_cast<int>(s)];
}

struct Region {
  const char *name;
  uint8_t w[kKinds]; // Game days out of 48: clear, rain, storm, snow, sand, toxic, wind.
  bool mist, aurora;
};
inline constexpr Region kRegionTable[kRegions] = {
    {"wasteland", {34, 6, 2, 2, 0, 2, 2}, true, true}, {"desert", {34, 0, 0, 0, 8, 2, 4}, false, true},
    {"eidos7", {36, 6, 2, 2, 0, 0, 2}, true, true},    {"eidos9", {36, 6, 2, 2, 0, 0, 2}, true, true},
    {"xion", {36, 6, 2, 2, 0, 0, 2}, true, true},      {"matrix11", {34, 6, 2, 2, 0, 2, 2}, true, true},
    {"spire4", {38, 0, 2, 4, 0, 0, 4}, true, true},    {"nikke", {40, 6, 2, 0, 0, 0, 0}, false, false},
    {"matrix13", {34, 0, 0, 0, 6, 4, 4}, false, false}, {"halls", {40, 6, 2, 0, 0, 0, 0}, false, false},
};

// The hour of the shared game day, in [0, 24).
inline double hour_at(uint64_t utc_ms) {
  int64_t ms = (static_cast<int64_t>(utc_ms) - 120000) % 3600000;
  if (ms < 0)
    ms += 3600000;
  return 24.0 * static_cast<double>(ms) / 3600000.0;
}

// The game day's index: floor((t - 120000) / 3600000).
inline int64_t day_at(uint64_t t_ms) {
  const int64_t x = static_cast<int64_t>(t_ms) - kMidnightMs;
  return x >= 0 ? x / kDayMs : -((-x + kDayMs - 1) / kDayMs);
}

inline uint64_t splitmix64(uint64_t x) {
  uint64_t z = x + 0x9E3779B97F4A7C15ULL;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
  return z ^ (z >> 31);
}

// The calendar's draw for (day, region, salt).
inline uint64_t draw(int64_t day, uint8_t region, uint32_t salt) {
  uint64_t h = splitmix64((static_cast<uint64_t>(day) << 32) + region);
  h = splitmix64(h ^ salt);
  return splitmix64(h ^ kCalendar);
}

// A day's spell: its kind, the game hour it starts, its length in game hours and its peak amount. clear: none.
struct Spell {
  Kind kind = Kind::clear;
  int64_t day = 0;
  double start_h = 0, length_h = 0, peak = 0;
};

inline Spell spell(int64_t day, uint8_t region) {
  Spell s;
  s.day = day;
  if (region >= kRegions)
    return s;
  const uint8_t *w = kRegionTable[region].w;
  uint64_t pick = draw(day, region, 1) % 48;
  int k = 0;
  while (k < kKinds - 1 && pick >= w[k])
    pick -= w[k++];
  s.kind = static_cast<Kind>(k);
  if (s.kind == Kind::clear)
    return s;
  s.start_h = static_cast<double>(draw(day, region, 2) % 24);
  const uint64_t h3 = draw(day, region, 3), h4 = draw(day, region, 4);
  switch (s.kind) {
  case Kind::sand:
    s.length_h = double(2 + h3 % 4), s.peak = 0.8 + 0.1 * double(h4 % 3);
    break;
  case Kind::toxic:
    s.length_h = double(2 + h3 % 3), s.peak = 1.0;
    break;
  default:
    s.length_h = double(3 + h3 % 6);
    s.peak = s.kind == Kind::rain    ? 0.5 + 0.1 * double(h4 % 4)
             : s.kind == Kind::storm ? 1.0
                                     : 0.6 + 0.1 * double(h4 % 5); // snow, wind
  }
  return s;
}

// A spell's start and end in t ms.
inline uint64_t spell_from(const Spell &s) {
  return static_cast<uint64_t>(kMidnightMs + s.day * kDayMs + static_cast<int64_t>(s.start_h) * kHourMs);
}
inline uint64_t spell_to(const Spell &s) {
  return spell_from(s) + static_cast<uint64_t>(static_cast<int64_t>(s.length_h) * kHourMs);
}

// How far a spell has ramped at t: 0 outside, 1 in its body, a linear ramp over its first and last game hour.
inline double ramp_at(const Spell &s, uint64_t t_ms) {
  if (s.kind == Kind::clear)
    return 0;
  const double x = (static_cast<double>(static_cast<int64_t>(t_ms) - static_cast<int64_t>(spell_from(s)))) / kHourMs;
  if (x <= 0 || x >= s.length_h)
    return 0;
  return x < 1 ? x : x > s.length_h - 1 ? s.length_h - x : 1;
}

struct Bolt {
  uint32_t n = 0, age_ms = 0; // n: the window of the last bolt (grows by one window or more a bolt); 0 for none.
  uint16_t metres = 0;
};
struct Weather {
  Kind kind = Kind::clear;
  float amount = 0, wind = 0, mist = 0;
  bool aurora = false;
  Bolt bolt;
  Src src = Src::pc; // pc for the calendar's value; test or server where an override covers t.
};
struct Override {
  uint8_t region = kNoRegion;
  uint64_t from_ms = 0, to_ms = 0;
  Kind kind = Kind::clear;
  float peak = 0;
  uint32_t ramp_ms = 60000;
  Src src = Src::test;
};
// Up to 32 overrides; the newest is the last. put drops the oldest when full.
struct Overrides {
  Override e[32];
  int n = 0;
  void put(const Override &o) {
    if (n == 32) {
      for (int i = 1; i < 32; ++i)
        e[i - 1] = e[i];
      n = 31;
    }
    e[n++] = o;
  }
  void clear(Src s) {
    int k = 0;
    for (int i = 0; i < n; ++i)
      if (e[i].src != s)
        e[k++] = e[i];
    n = k;
  }
};

constexpr double kStormBolts = 0.6; // Bolts only while a storm's amount is at least this.
constexpr int64_t kBoltWindowMs = 10000;

// The precipitation kind, its amount and its ramp fraction at t.
struct Value {
  Kind kind = Kind::clear;
  double amount = 0, frac = 0;
  Src src = Src::pc;
};

inline Value calendar_at(uint8_t region, uint64_t t_ms) {
  Value v;
  const int64_t day = day_at(t_ms);
  for (int64_t d = day; d >= day - 1; --d) { // Today's spell wins a tie with yesterday's that runs past midnight.
    const Spell s = spell(d, region);
    const double r = ramp_at(s, t_ms);
    if (r > 0 && r * s.peak > v.amount)
      v.kind = s.kind, v.amount = r * s.peak, v.frac = r;
  }
  return v;
}

// The newest override of the region that covers t (its ramp out included), or null.
inline const Override *covering(const Overrides *o, uint8_t region, uint64_t t_ms) {
  for (int i = o ? o->n - 1 : -1; i >= 0; --i) {
    const Override &e = o->e[i];
    if (e.region == region && t_ms >= e.from_ms && t_ms < e.to_ms + e.ramp_ms)
      return &e;
  }
  return nullptr;
}

// The calendar's value, or the newest covering override's glide from and back to it: the same kind blends its
// amount, another kind passes through 0 at half way.
inline Value value_at(uint8_t region, uint64_t t_ms, const Overrides *o) {
  const Value c = calendar_at(region, t_ms);
  const Override *e = covering(o, region, t_ms);
  if (!e)
    return c;
  const double ramp = e->ramp_ms ? double(e->ramp_ms) : 1.0;
  double f = t_ms < e->from_ms + e->ramp_ms ? double(t_ms - e->from_ms) / ramp
             : t_ms >= e->to_ms             ? 1 - double(t_ms - e->to_ms) / ramp
                                            : 1;
  f = f < 0 ? 0 : f > 1 ? 1 : f;
  const double peak = e->kind == Kind::clear ? 0 : e->peak; // A clear override always means amount 0.
  Value v;
  v.src = e->src;
  if (c.kind == e->kind || c.amount == 0) {
    v.kind = e->kind, v.amount = c.amount + (peak - c.amount) * f;
  } else if (f < 0.5) {
    v.kind = c.kind, v.amount = c.amount * (1 - 2 * f);
  } else {
    v.kind = e->kind, v.amount = peak * (2 * f - 1);
  }
  v.frac = peak > 0 && v.kind == e->kind ? v.amount / peak : c.frac;
  return v;
}

// A bolt window's draw: whether it holds a bolt, at which ms of the window and how far away (300 to 3000 m).
inline bool window_bolt(int64_t window, uint8_t region, uint32_t &moment_ms, uint16_t &metres) {
  const uint64_t h = draw(window, region, 7);
  if (h % 4 != 0)
    return false;
  moment_ms = static_cast<uint32_t>((h >> 8) % 8000);
  metres = static_cast<uint16_t>(300 + (h >> 24) % 2701);
  return true;
}

// Thunder's delay after a bolt: the sound's travel time, held between 1 s and 5 s.
inline uint32_t thunder_ms(uint16_t metres) {
  const uint32_t ms = uint32_t(metres) * 1000 / 343;
  return ms < 1000 ? 1000 : ms > 5000 ? 5000 : ms;
}

// The last bolt of the last minute at t: one per 10 s window at most, only while the storm's amount is at least 0.6.
inline Bolt bolt_at(uint8_t region, uint64_t t_ms, const Overrides *o) {
  Bolt b;
  const int64_t now = static_cast<int64_t>(t_ms) / kBoltWindowMs;
  for (int64_t w = now; w > now - 6; --w) {
    uint32_t moment = 0;
    uint16_t metres = 0;
    if (!window_bolt(w, region, moment, metres))
      continue;
    const uint64_t at = static_cast<uint64_t>(w * kBoltWindowMs + moment);
    if (at > t_ms)
      continue;
    const Value v = value_at(region, at, o);
    if (v.kind != Kind::storm || v.amount < kStormBolts)
      continue;
    b.n = static_cast<uint32_t>(w), b.age_ms = static_cast<uint32_t>(t_ms - at), b.metres = metres;
    return b;
  }
  return b;
}

// Whether a calendar spell of the region runs anywhere in [from, to) game hours of day d (hours may pass 24).
inline bool spell_over(uint8_t region, int64_t d, double from_h, double to_h) {
  const uint64_t a = static_cast<uint64_t>(kMidnightMs + d * kDayMs + static_cast<int64_t>(from_h * kHourMs));
  const uint64_t b = static_cast<uint64_t>(kMidnightMs + d * kDayMs + static_cast<int64_t>(to_h * kHourMs));
  for (int64_t k = d - 1; k <= d + 1; ++k) {
    const Spell s = spell(k, region);
    if (s.kind != Kind::clear && spell_from(s) < b && spell_to(s) > a)
      return true;
  }
  return false;
}

// The dawn mist of day d at hour h (0 to 1): rises 04:00 to 05:00, holds to 06:00, falls by 07:30, on a mist region's
// day with no spell over 04:00 to 07:00 and draw 5 mod 3 == 0.
inline double mist_at(uint8_t region, int64_t d, double h) {
  if (region >= kRegions || !kRegionTable[region].mist || h < 4 || h >= 7.5)
    return 0;
  if (draw(d, region, 5) % 3 != 0 || spell_over(region, d, 4, 7))
    return 0;
  return h < 5 ? h - 4 : h <= 6 ? 1 : (7.5 - h) / 1.5;
}

// The aurora of the night that starts at 22:00 of day d: an aurora region, no spell over 22:00 to 02:00, draw 6 mod 8.
inline bool aurora_night(uint8_t region, int64_t d) {
  return region < kRegions && kRegionTable[region].aurora && draw(d, region, 6) % 8 == 0 &&
         !spell_over(region, d, 22, 26);
}

inline Weather weather_at(uint8_t region, uint64_t t_ms, const Overrides *o) {
  Weather w;
  if (region >= kRegions)
    return w;
  const Value v = value_at(region, t_ms, o);
  w.src = v.src;
  w.kind = v.amount > 0 ? v.kind : Kind::clear;
  w.amount = static_cast<float>(v.amount);
  const double rider = w.kind == Kind::wind    ? 1.0
                       : w.kind == Kind::storm ? 0.7
                       : w.kind == Kind::sand  ? 1.0
                       : w.kind == Kind::snow  ? 0.4
                                               : 0.0;
  w.wind = static_cast<float>(w.kind == Kind::wind ? v.amount : rider * v.frac);
  const int64_t day = day_at(t_ms);
  const double h = hour_at(t_ms);
  w.mist = static_cast<float>(mist_at(region, day, h));
  w.aurora = h >= 22 ? aurora_night(region, day) : h < 2 ? aurora_night(region, day - 1) : false;
  w.bolt = bolt_at(region, t_ms, o);
  return w;
}

// A coming spell for the forecast, in t ms.
struct Coming {
  uint8_t region = kNoRegion;
  Kind kind = Kind::clear;
  uint64_t from_ms = 0, to_ms = 0;
};

// The calendar's next two spells of the region that run inside [now, now + horizon), in time order. Returns how many.
inline int forecast(uint8_t region, uint64_t now_ms, uint64_t horizon_ms, Coming out[2]) {
  int n = 0;
  if (region >= kRegions)
    return 0;
  for (int64_t d = day_at(now_ms) - 1; d <= day_at(now_ms + horizon_ms) && n < 2; ++d) {
    const Spell s = spell(d, region);
    if (s.kind == Kind::clear || spell_to(s) <= now_ms || spell_from(s) >= now_ms + horizon_ms)
      continue;
    out[n++] = Coming{region, s.kind, spell_from(s), spell_to(s)};
  }
  return n;
}

// The offset a new measure gives: used once above 3 s, kept while at least 1.5 s, dropped under 1.5 s.
inline int64_t next_offset(int64_t used, int64_t measured) {
  const int64_t m = measured < 0 ? -measured : measured;
  if (m > 3000 || (used != 0 && m >= 1500))
    return measured;
  return 0;
}

// current moved toward target by at most dt / 4 (250 ms a real second).
inline int64_t slew(int64_t current, int64_t target, uint64_t dt_ms) {
  const int64_t step = static_cast<int64_t>(dt_ms / 4);
  if (target > current)
    return target - current <= step ? target : current + step;
  return current - target <= step ? target : current - step;
}

// A realm measure holds this long over Steam's: a player who drops out of the shared world for a minute keeps the
// others' weather (realm-join DESIGN 1.7).
constexpr uint64_t kRealmHoldMs = 600000;

// The clock offset: the target from the measures, the one in use slewed toward it.
struct Offset {
  int64_t target = 0, used = 0;
  Src src = Src::pc;
  uint64_t carry = 0;       // The ms of step() not yet turned into slew (dt mod 4).
  uint64_t realm_until = 0; // Steam's measures are dropped before this time: kRealmHoldMs after the last realm one.
  // A measure of server time minus the PC clock, in ms, from Steam (every 60 s, whole seconds) or from the SBO relay
  // (each pong, online/mmo/session.h). now_ms: a monotonic clock. A realm measure sets the source to realm whatever
  // the offset; a Steam one counts kRealmHoldMs after the last realm one, steam with an offset, pc without. True when
  // the source changed.
  bool measure(int64_t measured_ms, Src from = Src::steam, uint64_t now_ms = 0) {
    if (from == Src::realm)
      realm_until = now_ms + kRealmHoldMs;
    else if (now_ms < realm_until)
      return false;
    target = next_offset(target, measured_ms);
    const Src was = src;
    src = from == Src::realm ? Src::realm : target != 0 ? from : Src::pc;
    return src != was;
  }
  void step(uint64_t dt_ms) {
    const uint64_t d = dt_ms + carry;
    carry = d % 4;
    used = slew(used, target, d - carry);
  }
};

} // namespace coop::worldclock
