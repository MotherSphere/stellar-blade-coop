// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// game/worldclock.h on the build machine: the clock, the region table, the calendar's rates, ramps and overlays, the
// bolts, the overrides, the forecast, the offset rules, the offset itself and 20 pinned spells.
#include "game/worldclock.h"

#include <cassert>
#include <cmath>
#include <cstring>

using namespace coop::worldclock;

namespace {
bool near(double a, double b, double eps = 1e-4) { return std::fabs(a - b) <= eps; }
constexpr uint64_t kBase = 1763380800000ULL; // 2025-11-17 12:00:00 UTC.
uint64_t at(int64_t day, double hour) {
  return static_cast<uint64_t>(kMidnightMs + day * kDayMs + static_cast<int64_t>(hour * kHourMs));
}
bool same(const Weather &a, const Weather &b) {
  return a.kind == b.kind && a.amount == b.amount && a.wind == b.wind && a.mist == b.mist && a.aurora == b.aurora &&
         a.bolt.n == b.bolt.n && a.bolt.age_ms == b.bolt.age_ms && a.bolt.metres == b.bolt.metres && a.src == b.src;
}
// The first day from `from` whose spell in the region has that kind.
int64_t find_day(uint8_t region, Kind kind, int64_t from = 20000) {
  for (int64_t d = from;; ++d)
    if (spell(d, region).kind == kind)
      return d;
}
} // namespace

int main() {
  // 1. The clock: sky_test's section 1 values; the day turns at :02.
  assert(near(hour_at(kBase + 120000), 0) && near(hour_at(kBase + 720000), 4) && near(hour_at(kBase + 1920000), 12));
  assert(near(hour_at(kBase + 3120000), 20) && near(hour_at(kBase + 3600000 + 120000), 0));
  assert(hour_at(kBase + 119999) < 24 && near(hour_at(kBase + 119999), 23.9999933, 1e-6));
  assert(hour_at(0) >= 0 && hour_at(0) < 24 && near(hour_at(0), 23.2));
  assert(day_at(kBase + 120000) + 1 == day_at(kBase + 3720000));
  assert(day_at(kBase + 119999) + 1 == day_at(kBase + 120000) && day_at(0) == -1 && day_at(120000) == 0);

  // 2. The region table: each row sums to 48, the names in index order.
  const char *names[kRegions] = {"wasteland", "desert", "eidos7", "eidos9", "xion",
                                 "matrix11",  "spire4", "nikke",  "matrix13", "halls"};
  for (int i = 0; i < kRegions; ++i) {
    int sum = 0;
    for (uint8_t w : kRegionTable[i].w)
      sum += w;
    assert(sum == 48 && std::strcmp(kRegionTable[i].name, names[i]) == 0);
  }

  // 3. Determinism: the same (region, t) twice gives the same weather.
  for (uint64_t i = 0; i < 1000; ++i) {
    const uint64_t h = splitmix64(i);
    const uint8_t r = static_cast<uint8_t>(h % kRegions);
    const uint64_t t = kBase + (h >> 8) % (400ULL * kDayMs);
    assert(same(weather_at(r, t, nullptr), weather_at(r, t, nullptr)));
  }

  // 4. Rates over 100,000 game days; 5. lengths.
  {
    int wet = 0, snow = 0, spire_snow = 0, dry_rain = 0, toxic_safe = 0;
    for (int64_t d = 0; d < 100000; ++d) {
      const Spell w = spell(d, 0);
      wet += w.kind == Kind::rain || w.kind == Kind::storm;
      snow += w.kind == Kind::snow;
      spire_snow += spell(d, 6).kind == Kind::snow;
      dry_rain += spell(d, 1).kind == Kind::rain || spell(d, 6).kind == Kind::rain || spell(d, 8).kind == Kind::rain;
      toxic_safe += spell(d, 4).kind == Kind::toxic || spell(d, 9).kind == Kind::toxic;
      for (uint8_t r = 0; r < kRegions; ++r) {
        const Spell s = spell(d, r);
        const double L = s.length_h;
        switch (s.kind) {
        case Kind::clear:
          assert(L == 0);
          break;
        case Kind::sand:
          assert(L >= 2 && L <= 5 && s.peak >= 0.8 - 1e-9 && s.peak <= 1.0 + 1e-9);
          break;
        case Kind::toxic:
          assert(L >= 2 && L <= 4 && s.peak == 1.0);
          break;
        default:
          assert(L >= 3 && L <= 8);
        }
        assert(s.start_h >= 0 && s.start_h <= 23);
      }
    }
    assert(near(wet / 100000.0, 8.0 / 48, 0.01) && near(snow / 100000.0, 2.0 / 48, 0.01));
    assert(near(spire_snow / 100000.0, 4.0 / 48, 0.01));
    assert(dry_rain == 0 && toxic_safe == 0);
  }

  // 6. The ramp: 0 at the start, the peak from one game hour in to one hour before the end, 0 at the end, rising in
  // the first hour. A day whose spell starts after the previous day's spell is over.
  {
    int64_t d = 20000;
    while (spell(d, 0).kind != Kind::rain || calendar_at(0, spell_from(spell(d, 0))).amount != 0)
      ++d;
    const Spell s = spell(d, 0);
    const uint64_t from = spell_from(s), to = spell_to(s);
    assert(weather_at(0, from, nullptr).amount == 0);
    assert(near(weather_at(0, from + kHourMs, nullptr).amount, s.peak));
    assert(near(weather_at(0, to - kHourMs, nullptr).amount, s.peak));
    assert(weather_at(0, to, nullptr).amount == 0 || calendar_at(0, to).kind != Kind::rain);
    float last = 0;
    for (uint64_t t = from; t <= from + kHourMs; t += 1000) {
      const float a = weather_at(0, t, nullptr).amount;
      assert(a >= last);
      last = a;
    }
    assert(weather_at(0, from + kHourMs / 2, nullptr).kind == Kind::rain);
  }

  // 7. Midnight: a spell of day d from 22 h, 6 h long, still runs at hour 2 of day d + 1.
  {
    int64_t d = 20000;
    for (;; ++d) {
      const Spell s = spell(d, 0);
      if (s.kind != Kind::clear && s.start_h == 22 && s.length_h == 6)
        break;
    }
    assert(weather_at(0, at(d + 1, 2), nullptr).amount > 0 && calendar_at(0, at(d + 1, 2)).kind == spell(d, 0).kind);
  }

  // 8. The overlays: mist only on mist regions on days with no spell over 04:00 to 07:00, holding 05:00 to 06:00;
  // aurora only on aurora regions, 22:00 to 02:00, about one night in 8 of those with no spell.
  {
    int misty = 0;
    for (int64_t d = 0; d < 20000; ++d) {
      assert(mist_at(7, d, 5.5) == 0 && mist_at(8, d, 5.5) == 0 && mist_at(1, d, 5.5) == 0);
      const double m = mist_at(0, d, 5.5);
      if (m > 0) {
        ++misty;
        assert(!spell_over(0, d, 4, 7) && m == 1 && mist_at(0, d, 5) == 1 && mist_at(0, d, 5.75) == 1);
        assert(mist_at(0, d, 4) == 0 && near(mist_at(0, d, 4.5), 0.5) && mist_at(0, d, 7.5) == 0);
        assert(weather_at(0, at(d, 5.5), nullptr).mist == 1.0f);
      } else {
        assert(spell_over(0, d, 4, 7) || draw(d, 0, 5) % 3 != 0);
      }
    }
    assert(misty > 0);
    int nights = 0, lit = 0;
    for (int64_t d = 0; d < 100000; ++d) {
      assert(!aurora_night(7, d) && !aurora_night(9, d));
      if (spell_over(0, d, 22, 26))
        continue;
      ++nights;
      lit += aurora_night(0, d);
    }
    assert(near(double(lit) / nights, 0.125, 0.01));
    int64_t d = 20000;
    while (!aurora_night(0, d))
      ++d;
    assert(weather_at(0, at(d, 23), nullptr).aurora && weather_at(0, at(d + 1, 1), nullptr).aurora);
    assert(!weather_at(0, at(d, 21.9), nullptr).aurora && !weather_at(0, at(d + 1, 2.1), nullptr).aurora);
  }

  // 9. Bolts: a quarter of the windows hold one, one at most; none under a storm of 0.5; thunder's delay.
  {
    int bolts = 0;
    for (int64_t w = 170000000; w < 170010000; ++w) {
      uint32_t moment = 0;
      uint16_t metres = 0;
      if (window_bolt(w, 4, moment, metres)) {
        ++bolts;
        assert(moment < 8000 && metres >= 300 && metres <= 3000);
      }
    }
    assert(near(bolts / 10000.0, 0.25, 0.02));
    const uint64_t t0 = kBase + 600000;
    Overrides weak, full;
    weak.put(Override{4, t0, t0 + 3600000, Kind::storm, 0.5f, 1000, Src::test});
    full.put(Override{4, t0, t0 + 3600000, Kind::storm, 1.0f, 1000, Src::test});
    uint32_t last = 0;
    int seen = 0;
    for (uint64_t t = t0 + 60000; t < t0 + 3000000; t += 1000) {
      assert(weather_at(4, t, &weak).bolt.n == 0);
      const Bolt b = weather_at(4, t, &full).bolt;
      if (b.n != 0) {
        assert(b.n >= last && b.age_ms < 60000);
        seen += b.n != last;
        last = b.n;
      }
    }
    assert(seen > 50);
    assert(thunder_ms(300) == 1000 && thunder_ms(3000) == 5000 && thunder_ms(1029) == 3000);
  }

  // 10. Overrides: the calendar value at from, the peak once the ramp is done, the calendar again after to + ramp; the
  // newest covering entry wins; a 33rd put drops the oldest; clear by source.
  {
    const int64_t d = find_day(4, Kind::clear);
    const uint64_t from = at(d, 12), to = from + 600000;
    Overrides o;
    o.put(Override{4, from, to, Kind::rain, 1.0f, 60000, Src::test});
    const Weather cal = weather_at(4, from, nullptr);
    assert(weather_at(4, from, &o).amount == cal.amount && weather_at(4, from, &o).kind == cal.kind);
    assert(weather_at(4, from + 60000, &o).kind == Kind::rain && weather_at(4, from + 60000, &o).amount == 1.0f);
    assert(weather_at(4, from + 60000, &o).src == Src::test && weather_at(4, from - 1, &o).src == Src::pc);
    assert(near(weather_at(4, to + 30000, &o).amount, 0.5));
    assert(same(weather_at(4, to + 60000, &o), weather_at(4, to + 60000, nullptr)));
    assert(weather_at(3, from + 60000, &o).kind == Kind::clear); // Another region.
    o.put(Override{4, from, to, Kind::snow, 0.8f, 60000, Src::server});
    assert(weather_at(4, from + 60000, &o).kind == Kind::snow && near(weather_at(4, from + 60000, &o).amount, 0.8));
    o.clear(Src::server);
    assert(o.n == 1 && weather_at(4, from + 60000, &o).kind == Kind::rain);
    // A clear override: amount 0 all through its glide on a clear day; a rain day fades out, then clear.
    Overrides dry;
    dry.put(Override{4, from, to, Kind::clear, 1.0f, 60000, Src::test});
    for (uint64_t t = from; t < to + 60000; t += 5000)
      assert(weather_at(4, t, &dry).amount == 0 && weather_at(4, t, &dry).kind == Kind::clear);
    {
      const int64_t r = find_day(4, Kind::rain);
      const Spell s = spell(r, 4);
      const uint64_t mid = spell_from(s) + kHourMs + (spell_to(s) - spell_from(s) - 2 * kHourMs) / 2;
      Overrides stop;
      stop.put(Override{4, mid, mid + 600000, Kind::clear, 1.0f, 60000, Src::test});
      assert(weather_at(4, mid, &stop).kind == Kind::rain && weather_at(4, mid, &stop).amount > 0);
      assert(weather_at(4, mid + 15000, &stop).amount < weather_at(4, mid, &stop).amount);
      assert(weather_at(4, mid + 30000, &stop).amount == 0 && weather_at(4, mid + 60000, &stop).kind == Kind::clear);
    }
    Overrides full;
    for (int i = 0; i < 33; ++i)
      full.put(Override{uint8_t(i % kRegions), uint64_t(i), uint64_t(i + 1), Kind::rain, 1.0f, 0, Src::test});
    assert(full.n == 32 && full.e[0].from_ms == 1 && full.e[31].from_ms == 32);
  }

  // 11. The forecast: the next two spells inside the horizon, in time order; none without a spell.
  {
    const int64_t d = find_day(0, Kind::rain);
    const uint64_t now = at(d - 1, 0);
    Coming c[2];
    const int n = forecast(0, now, 3 * kDayMs, c);
    assert(n >= 1 && n <= 2);
    assert(c[0].from_ms < now + 3 * kDayMs && c[0].to_ms > now && c[0].region == 0 && c[0].kind != Kind::clear);
    if (n == 2)
      assert(c[1].from_ms >= c[0].from_ms);
    for (int64_t k = d - 2; k < d + 3; ++k) // The first is the first spell that ends after now.
      if (const Spell s = spell(k, 0); s.kind != Kind::clear && spell_to(s) > now)
        assert(spell_from(s) >= c[0].from_ms || k < d - 1);
    assert(forecast(kNoRegion, now, kDayMs, c) == 0);
    const int64_t e = find_day(0, Kind::clear);
    int64_t f = e;
    while (spell(f - 1, 0).kind != Kind::clear || spell(f, 0).kind != Kind::clear || spell(f + 1, 0).kind != Kind::clear)
      ++f;
    assert(forecast(0, at(f, 6), 3600000, c) == 0);
  }

  // 12. The offset rules.
  assert(next_offset(0, 2000) == 0 && next_offset(0, 3500) == 3500 && next_offset(3500, 2000) == 2000);
  assert(next_offset(3500, 1000) == 0 && next_offset(0, -3500) == -3500 && next_offset(0, 3000) == 0);
  assert(slew(0, 3500, 1000) == 250 && slew(3500, 0, 100) == 3475 && slew(10, 12, 1000) == 12);
  {
    Offset off;
    assert(off.measure(3500) && off.src == Src::steam && off.target == 3500);
    assert(!off.measure(3400) && off.src == Src::steam && off.target == 3400);
    off.target = 3500;
    for (int i = 0; i < 20; ++i) {
      const int64_t was = off.used;
      off.step(250);
      assert(off.used - was >= 0 && off.used - was <= 63);
    }
    assert(off.used == 1250);
    assert(off.measure(1000) && off.target == 0 && off.src == Src::pc);
  }
  {
    // The realm's measure: realm even at offset 0 (a relay on the same PC); Steam's dropped for 10 minutes after the
    // last realm one, then back to steam.
    Offset off;
    assert(off.measure(4000, Src::steam, 1000) && off.src == Src::steam && off.target == 4000);
    assert(off.measure(20, Src::realm, 2000) && off.src == Src::realm && off.target == 0);
    assert(!off.measure(4000, Src::steam, 62000) && off.src == Src::realm && off.target == 0);
    assert(!off.measure(3600, Src::realm, 4000) && off.target == 3600);
    assert(!off.measure(4000, Src::steam, 4000 + kRealmHoldMs - 1) && off.target == 3600);
    assert(off.measure(4000, Src::steam, 4000 + kRealmHoldMs) && off.src == Src::steam && off.target == 4000);
  }

  // 13. Golden: 20 spells pinned, (day, region day % 10) -> kind, start, length. A change here is a calendar change.
  {
    struct G {
      int64_t day;
      Kind kind;
      int start, length;
    };
    const G golden[] = {
        {20000, Kind::rain, 19, 6},
        {20001, Kind::sand, 17, 3},
        {20002, Kind::storm, 8, 8},
        {20003, Kind::clear, 0, 0},
        {20004, Kind::clear, 0, 0},
        {20005, Kind::snow, 2, 3},
        {20006, Kind::clear, 0, 0},
        {20007, Kind::clear, 0, 0},
        {20008, Kind::clear, 0, 0},
        {20009, Kind::clear, 0, 0},
        {20010, Kind::clear, 0, 0},
        {20011, Kind::clear, 0, 0},
        {20012, Kind::clear, 0, 0},
        {20013, Kind::clear, 0, 0},
        {20014, Kind::clear, 0, 0},
        {20015, Kind::snow, 17, 7},
        {20016, Kind::clear, 0, 0},
        {20017, Kind::clear, 0, 0},
        {20018, Kind::clear, 0, 0},
        {20019, Kind::clear, 0, 0},
    };
    for (const G &g : golden) {
      const Spell s = spell(g.day, uint8_t(g.day % 10));
      assert(s.kind == g.kind && s.start_h == g.start && s.length_h == g.length);
    }
    assert(sizeof golden / sizeof golden[0] == 20);
  }
  return 0;
}
