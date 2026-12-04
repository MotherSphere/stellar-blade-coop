// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// world/daynight/sky.h on the build machine: the hour from UTC, the sun and moon path, the light factors and the env
// writer.
#include "world/daynight/sky.h"

#include <cassert>
#include <cmath>
#include <cstring>
#include <string>
#include <vector>

using namespace coop::sky;

namespace {
bool near(double a, double b, double eps = 1e-4) { return std::fabs(a - b) <= eps; }
constexpr uint64_t kBase = 1763380800000ULL; // 2025-11-17 12:00:00 UTC.
template <class T> void put(uintptr_t base, size_t off, T v) {
  std::memcpy(reinterpret_cast<void *>(base + off), &v, sizeof v);
}
template <class T> T get(uintptr_t base, size_t off) {
  T v;
  std::memcpy(&v, reinterpret_cast<const void *>(base + off), sizeof v);
  return v;
}
} // namespace

int main() {
  // 1. The clock: midnight at :02, sunrise at :12, noon at :32, sunset at :52, under 24 just before the wrap.
  assert(near(hour_at(kBase + 120000), 0) && near(hour_at(kBase + 720000), 4) && near(hour_at(kBase + 1920000), 12));
  assert(near(hour_at(kBase + 3120000), 20) && near(hour_at(kBase + 3600000 + 120000), 0));
  assert(hour_at(kBase + 119999) < 24 && near(hour_at(kBase + 119999), 23.9999933, 1e-6));
  assert(hour_at(0) >= 0 && hour_at(0) < 24 && near(hour_at(0), 23.2)); // Before :02 of the epoch's first hour.
  // 2. The ramps.
  assert(near(ramp(13, 8, 18), 0.5) && ramp(7, 8, 18) == 0 && ramp(19, 8, 18) == 1 && near(ramp(-8, -4, -12), 0.5));
  // 3. Noon on a map whose noon heading is 0: full sun along heading 0, every factor 1.
  Light a = light_at(12, 8, 0);
  assert(near(a.el, 65) && near(a.le, 65) && near(a.ly, 0) && a.k == 1 && !a.moon && a.amb == 1 && a.eve == 1);
  assert(a.ev == 0 && a.tint[0] == 1 && a.tint[1] == 1 && a.tint[2] == 1 && a.glow == 1);
  assert(near(a.dir[0], 0.42262) && near(a.dir[1], 0) && near(a.dir[2], -0.90631));
  // 4. Sunrise and sunset: on the horizon, light off (under hz 8), headings 270 and 90.
  Light r = light_at(4, 8, 0), s = light_at(20, 8, 0);
  assert(near(r.el, 0) && r.k == 0 && near(r.ly, 270) && near(s.el, 0) && s.k == 0 && near(s.ly, 90));
  // 5. Midnight: the moon 30 degrees up opposite the sun, darker night factors, cold colour.
  Light m = light_at(0, 8, 0);
  assert(m.moon && near(m.el, -30) && near(m.le, 30) && near(m.ly, 0) && near(m.k, 0.15) && near(m.amb, 0.2));
  assert(near(m.eve, 0.5) && near(m.fog, 0.15) && m.glow == 0 && near(m.ev, -1.0));
  assert(near(m.tint[0], 0.70) && near(m.tint[1], 0.80) && near(m.tint[2], 1.00));
  assert(near(m.dir[0], 0.86603) && near(m.dir[1], 0) && near(m.dir[2], -0.5));
  // 6. Mid-morning on a map whose noon heading is 100: el 65 sin(pi/4), heading 100 - 45.
  Light b = light_at(8, 8, 100);
  assert(near(b.el, 45.9619) && near(b.ly, 55));
  // 7. Dusk colour: warm at hz, half-way at hz + 7.5, white from hz + 15.
  float t[3];
  sun_tint(8, 8, t);
  assert(near(t[0], 1) && near(t[1], 0.55) && near(t[2], 0.30));
  sun_tint(15.5, 8, t);
  assert(near(t[1], 0.775) && near(t[2], 0.65));
  sun_tint(23, 8, t);
  assert(t[0] == 1 && t[1] == 1 && t[2] == 1);

  // A fake WorldSettings whose env array holds three elements: 0 sunlit with its own exposure bias, 1 covered (a cave),
  // 2 sunlit without the bias override bit.
  std::vector<uint8_t> settings_mem(0x2100), array_mem(3 * kStride);
  const uintptr_t ws = reinterpret_cast<uintptr_t>(settings_mem.data());
  const uintptr_t e0 = reinterpret_cast<uintptr_t>(array_mem.data()), e1 = e0 + kStride, e2 = e1 + kStride;
  put<uint64_t>(ws, kArray, e0);
  put<int32_t>(ws, kNum, 3);
  put<uint64_t>(e0, kVolume, 0x1000), put<uint64_t>(e0, kData, 0x2000), put<float>(e0, kSun, 18);
  for (int i = 0; i < 3; ++i)
    put<float>(e0, kColor + 4 * i, 1);
  put<float>(e0, kSky, 4), put<float>(e0, kEve, 2), put<float>(e0, kEveSub, 1);
  put<float>(e0, kFog, 0.5f), put<float>(e0, kFog + 4, 0.4f), put<float>(e0, kFog + 8, 0.3f);
  put<float>(e0, kGlow, 1), put<float>(e0, kGlow + 4, 0.8f), put<float>(e0, kGlow + 8, 0.6f);
  put<float>(e0, kBias, -1), put<uint8_t>(e0, kBiasBits, kBiasBit), put<float>(e0, kDir + 8, -1);
  put<uint64_t>(e1, kVolume, 0x1001), put<uint64_t>(e1, kData, 0x2001), put<float>(e1, kSun, 0);
  put<float>(e1, kSky, 0.5f), put<float>(e1, kEve, 1), put<float>(e1, kEveSub, 1), put<float>(e1, kDir + 8, -1);
  put<uint64_t>(e2, kVolume, 0x1002), put<uint64_t>(e2, kData, 0x2002), put<float>(e2, kSun, 10);
  put<float>(e2, kSky, 1), put<float>(e2, kBias, 0.7f);
  const Want cyc{Mode::cycle, 0, 8, 0};
  const uint64_t noon = kBase + 1920000, midnight = kBase + 120000;
  const uintptr_t world = 0xAAAA;
  static Sky sky; // Its cache is 256 entries: kept off the stack as the DLL keeps it in a global.

  // 8. Noon: the direction in every element, the sun's values in the sunlit ones, the covered one left alone.
  assert(sky.pass(world, ws, cyc, noon) == State::cycle && sky.elements() == 3 && sky.sunlit() == 2 && sky.holding());
  assert(near(get<float>(e0, kDir), 0.42262) && near(get<float>(e1, kDir + 8), -0.90631) && get<float>(e0, kSun) == 18);
  assert(get<float>(e1, kSun) == 0 && get<float>(e1, kSky) == 0.5f && near(get<float>(e2, kBias), 0.7));
  // 9. Midnight: moon light, darker sky and EVE, dim fog, no glow, one EV down where the preset sets its bias.
  sky.pass(world, ws, cyc, midnight);
  assert(near(get<float>(e0, kSun), 2.7) && near(get<float>(e0, kColor), 0.70) && near(get<float>(e0, kSky), 0.8));
  assert(near(get<float>(e0, kEve), 1.0) && near(get<float>(e0, kEveSub), 0.5) && near(get<float>(e0, kFog), 0.075));
  assert(get<float>(e0, kGlow) == 0 && near(get<float>(e0, kBias), -2) && near(get<float>(e2, kSun), 1.5));
  assert(near(get<float>(e2, kBias), 0.7) && !(get<uint8_t>(e2, kBiasBits) & kBiasBit) && get<float>(e1, kSky) == 0.5f);
  // 10. Restore: every original back, the direction of the covered element too; off then writes nothing.
  sky.restore();
  assert(get<float>(e0, kSun) == 18 && get<float>(e0, kSky) == 4 && near(get<float>(e0, kBias), -1));
  assert(get<float>(e1, kDir + 8) == -1 && !sky.holding());
  put<float>(e0, kSun, 3);
  assert(sky.pass(world, ws, Want{}, midnight) == State::off && get<float>(e0, kSun) == 3);
  put<float>(e0, kSun, 18);
  // 11. A re-copy by SB (the original back) is written again; a value matching neither is read again as new.
  sky.pass(world, ws, cyc, midnight);
  put<float>(e0, kSun, 18);
  sky.pass(world, ws, cyc, midnight);
  assert(near(get<float>(e0, kSun), 2.7));
  put<float>(e0, kSun, 5);
  sky.pass(world, ws, cyc, midnight);
  assert(near(get<float>(e0, kSun), 0.75));
  // 12. Review Focus 4: another world at the same addresses. Its element holds 0.75, the value the old cache last
  //     wrote: the cache is gone, so 0.75 is read as this element's original (a kept cache would have written 5 at
  //     noon).
  put<float>(e0, kSun, 0.75f);
  sky.pass(0xBBBB, ws, cyc, noon);
  assert(near(get<float>(e0, kSun), 0.75));
  // 13. Review Focus 5: SB's forced settings: nothing written while they hold; a restore then still puts the array
  //     back.
  sky.pass(0xBBBB, ws, cyc, midnight);
  assert(near(get<float>(e0, kSun), 0.1125));
  put<uint8_t>(ws, kForcedFlag, 1), put<uint64_t>(ws, kForced, 0x5000), put<float>(e0, kSun, 9);
  assert(sky.pass(0xBBBB, ws, cyc, noon) == State::forced && get<float>(e0, kSun) == 9);
  put<float>(e0, kSun, 0.1125f);
  sky.restore();
  assert(near(get<float>(e0, kSun), 0.75));
  put<uint8_t>(ws, kForcedFlag, 0); // An off asked while SB's forced settings hold puts the array back too.
  assert(sky.pass(0xBBBB, ws, cyc, midnight) == State::cycle && near(get<float>(e0, kSun), 0.1125));
  put<uint8_t>(ws, kForcedFlag, 1);
  assert(sky.pass(0xBBBB, ws, Want{}, noon) == State::off && near(get<float>(e0, kSun), 0.75) && !sky.holding());
  put<uint8_t>(ws, kForcedFlag, 0);
  // 14. Gated blend, too many elements, no world, an empty array.
  put<uint8_t>(ws, kGated, 1);
  assert(sky.pass(0xBBBB, ws, cyc, noon) == State::gated);
  put<uint8_t>(ws, kGated, 0);
  put<int32_t>(ws, kNum, 257);
  assert(sky.pass(0xBBBB, ws, cyc, noon) == State::full);
  put<int32_t>(ws, kNum, 3);
  assert(sky.pass(0, 0, cyc, noon) == State::waiting && !sky.holding());
  put<int32_t>(ws, kNum, 0);
  assert(sky.pass(0xCCCC, ws, cyc, noon) == State::cycle && sky.elements() == 0);
  put<int32_t>(ws, kNum, 3);
  // 15. Pinned and held: minute 0 at noon gives midnight. A hold keeps the hour the pass before it drew: a pinned
  //     midnight stays midnight at the clock's noon (Night Operation's photo mode); after the clock, the clock's hour.
  assert(sky.pass(0xCCCC, ws, Want{Mode::pinned, 0, 8, 0}, noon) == State::pinned && near(sky.light().el, -30));
  assert(sky.pass(0xCCCC, ws, Want{Mode::held, 0, 8, 0}, noon) == State::held && near(sky.light().el, -30));
  assert(sky.pass(0xCCCC, ws, Want{Mode::held, 0, 8, 0}, midnight) == State::held && near(sky.light().el, -30));
  assert(sky.pass(0xCCCC, ws, cyc, noon) == State::cycle && near(sky.light().el, 65));
  assert(sky.pass(0xCCCC, ws, Want{Mode::held, 0, 8, 0}, noon) == State::held && near(sky.light().el, 65));
  assert(sky.pass(0xCCCC, ws, Want{Mode::held, 0, 8, 0}, midnight) == State::held && near(sky.light().el, 65));
  sky.pass(0, 0, Want{}, 0); // An off between them (the DLL's off pass): the hold that follows starts at the clock.
  assert(sky.pass(0xCCCC, ws, Want{Mode::pinned, 0, 8, 0}, noon) == State::pinned);
  sky.pass(0, 0, Want{}, 0);
  assert(sky.pass(0xCCCC, ws, Want{Mode::held, 0, 8, 0}, noon) == State::held && near(sky.light().el, 65));
  // 16. The status line; the main view's read-back says whether EVE stands in env sunlight. The hour and the light's
  //     angles keep a 250 ms pass's step (about 0.02 degree): 3 real seconds after 13:00, h 13.02 and ly 11.475.
  assert(line(State::cycle, light_at(12, 8, 0), 114, 20, true) ==
         "sky=cycle h=12.0000 el=65.0 le=65.000 ly=0.000 k=1.000 moon=0 amb=1.000 eve=1.000 ev=0.00 "
         "tint=1.00,1.00,1.00 n=114 lit=20 seen=1 zt=-");
  // The zone type SB gives the client's zone (ESBZoneType 0 to 6), - before any read.
  const std::string boss = line(State::cycle, light_at(12, 8, 0), 0, 0, false, kZoneBoss);
  assert(boss.size() > 5 && boss.compare(boss.size() - 5, 5, " zt=5") == 0 && kZoneBoss == 5 && kZoneTraining == 2);
  const std::string none = line(State::off, light_at(12, 8, 0), 0, 0, false, kNoZone);
  assert(none.compare(none.size() - 5, 5, " zt=-") == 0);
  const std::string later = line(State::cycle, light_at(13 + 3.0 / 150, 8, 0), 0, 0, false);
  assert(later.find(" h=13.0200 el=63.7 le=63.701 ly=11.475 ") != std::string::npos);
  assert(!sky.seen());
  put<uint8_t>(ws, kViewFlag, 1), put<float>(ws, kViewSun, 3);
  sky.pass(0xCCCC, ws, cyc, noon);
  assert(sky.seen());
  // 17. An element SB moved in its array keeps its originals (no compounding); one that left is forgotten.
  put<float>(e2, kSun, 10); // Neither its cached original nor what was written: read again as new.
  sky.pass(0xCCCC, ws, cyc, midnight);
  assert(near(get<float>(e2, kSun), 1.5));
  std::vector<uint8_t> moved(2 * kStride);
  std::memcpy(moved.data(), array_mem.data() + kStride, 2 * kStride); // Element 0 removed: 1 and 2 shift down.
  put<uint64_t>(ws, kArray, reinterpret_cast<uintptr_t>(moved.data()));
  put<int32_t>(ws, kNum, 2);
  assert(sky.pass(0xCCCC, ws, cyc, midnight) == State::cycle && sky.elements() == 2 && sky.sunlit() == 1);
  assert(near(get<float>(reinterpret_cast<uintptr_t>(moved.data()) + kStride, kSun), 1.5));
  sky.restore();
  assert(get<float>(reinterpret_cast<uintptr_t>(moved.data()) + kStride, kSun) == 10);
  // 18. The array watch: moved() is false right after a pass and true once the array's data pointer or count differs
  //     from what that pass read (SB registered or dropped a volume between two passes); the next pass clears it, a
  //     forced pass too. The overlay's count reaches overlay() and is never written.
  put<uint64_t>(ws, kArray, e0);
  put<int32_t>(ws, kNum, 3);
  put<float>(e0, kSun, 18), put<float>(e0, kSky, 4);
  assert(sky.pass(0xDDDD, ws, cyc, midnight) == State::cycle && near(get<float>(e0, kSun), 2.7));
  assert(sky.settings() == ws && sky.world() == 0xDDDD && !sky.moved(e0, 3) && sky.moved(e0, 2) && sky.moved(e1, 3));
  put<int32_t>(ws, kNum, 2);
  assert(sky.pass(0xDDDD, ws, cyc, midnight) == State::cycle && sky.elements() == 2 && !sky.moved(e0, 2));
  put<int32_t>(ws, kNum, 3), put<uint8_t>(ws, kForcedFlag, 1), put<uint64_t>(ws, kForced, 0x5000);
  assert(sky.pass(0xDDDD, ws, cyc, midnight) == State::forced && !sky.moved(e0, 3));
  put<uint8_t>(ws, kForcedFlag, 0), put<uint64_t>(ws, kForced, 0);
  assert(sky.overlay() == 0);
  put<int32_t>(ws, kOverlayNum, 2);
  sky.pass(0xDDDD, ws, cyc, midnight);
  assert(sky.overlay() == 2 && get<int32_t>(ws, kOverlayNum) == 2);
  put<int32_t>(ws, kOverlayNum, 0);
  assert(sky.pass(0, 0, Want{}, 0) == State::off && sky.settings() == 0 && sky.world() == 0);
  assert(std::string(word(State::gated)) == "gated" && std::string(word(State::refused)) == "refused");
  // 19. A hold released after 300 s glides from the held hour's light (18:00) to the clock's (20:00) over 2000 ms: a
  //     pass each 16 ms frame, no step above one frame's share (1.5 times the mean), the target exact at its end. A
  //     second change at 1000 ms (noon pinned) starts from the mix with no step.
  put<uint64_t>(ws, kArray, e0), put<int32_t>(ws, kNum, 3), put<float>(e0, kSun, 18), put<float>(e2, kSun, 10);
  const uint64_t six = kBase + 2820000, t0 = six + 300000;
  const float share = 1.5f * 18 * 16 / 2000 + 1e-4f;
  assert(sky.pass(0xF000, ws, cyc, six) == State::cycle && get<float>(e0, kSun) == 18 && !sky.gliding());
  sky.pass(0xF000, ws, Want{Mode::held, 0, 8, 0}, six);
  assert(sky.pass(0xF000, ws, Want{Mode::held, 0, 8, 0}, t0) == State::held && get<float>(e0, kSun) == 18);
  sky.pass(0xF000, ws, cyc, t0);
  assert(sky.gliding() && get<float>(e0, kSun) == 18);
  float last = 18;
  for (uint64_t ms = 16; ms < 1000; ms += 16) {
    sky.pass(0xF000, ws, cyc, t0 + ms);
    const float v = get<float>(e0, kSun);
    assert(sky.gliding() && v < last && last - v <= share);
    last = v;
  }
  const Want noon_pin{Mode::pinned, 720, 8, 0};
  sky.pass(0xF000, ws, noon_pin, t0 + 1000);
  assert(sky.gliding() && std::fabs(get<float>(e0, kSun) - last) < 1e-5f);
  for (uint64_t ms = 1016; ms < 3000; ms += 16) {
    sky.pass(0xF000, ws, noon_pin, t0 + ms);
    const float v = get<float>(e0, kSun);
    assert(sky.gliding() && v >= last && v - last <= share);
    last = v;
  }
  sky.pass(0xF000, ws, noon_pin, t0 + 3000);
  assert(!sky.gliding() && get<float>(e0, kSun) == 18);
  // 20. An off 1000 ms into a glide: the originals back in that pass, nothing held; the mix never read as an original.
  sky.pass(0xF000, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 4000);
  sky.pass(0xF000, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 5000);
  assert(sky.gliding() && near(get<float>(e0, kSun), 9));
  assert(sky.pass(0xF000, ws, Want{}, t0 + 5000) == State::off && get<float>(e0, kSun) == 18);
  assert(!sky.holding() && !sky.gliding());
  // 21. The direction stays a unit vector, also from 20:20 (el -3.92, the sun's) to 20:21 (el -4.11, the moon's,
  //     nearly opposite). Exactly opposite directions give the target's at the midpoint.
  sky.pass(0xF000, ws, Want{Mode::pinned, 1220, 8, 0}, t0 + 6000); // After an off: one step.
  assert(!sky.gliding() && !light_at(1220 / 60.0, 8, 0).moon && light_at(1221 / 60.0, 8, 0).moon);
  for (uint64_t ms = 0; ms <= 2000; ms += 16) {
    sky.pass(0xF000, ws, Want{Mode::pinned, 1221, 8, 0}, t0 + 7000 + ms);
    for (const uintptr_t e : {e0, e1}) {
      const double x = get<float>(e, kDir), y = get<float>(e, kDir + 4), z = get<float>(e, kDir + 8);
      assert(std::isfinite(x) && std::isfinite(y) && std::isfinite(z));
      assert(near(std::sqrt(x * x + y * y + z * z), 1, 1e-5));
    }
  }
  const float east[3] = {1, 0, 0}, west[3] = {-1, 0, 0};
  float out[3];
  glide_dir(east, west, 0.5, out);
  assert(out[0] == -1 && out[1] == 0 && out[2] == 0);
  glide_dir(east, west, 0.25, out);
  assert(near(out[0], 1));
  // 22. The light the status line prints during a glide (18:00 to 20:00 pinned): mixed factors and el; le and ly from
  //     the mixed direction; h the old draw's under the midpoint, the new one's from it. light() is the target.
  a = light_at(18, 8, 0), b = light_at(20, 8, 0); // Sections 3 and 6 are done with them.
  sky.pass(0xF000, ws, Want{Mode::pinned, 1080, 8, 0}, t0 + 10000);
  sky.pass(0xF000, ws, Want{Mode::pinned, 1080, 8, 0}, t0 + 13000);
  assert(!sky.gliding() && near(sky.drawn().k, a.k));
  sky.pass(0xF000, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 14000);
  sky.pass(0xF000, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 14999);
  assert(near(sky.drawn().hour, 18) && sky.drawn().el > b.el && sky.drawn().el < a.el && near(sky.light().hour, 20));
  sky.pass(0xF000, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 15000);
  const Light d = sky.drawn();
  assert(near(d.hour, 20) && near(d.el, (a.el + b.el) / 2) && near(d.k, (a.k + b.k) / 2));
  assert(near(d.amb, (a.amb + b.amb) / 2));
  assert(near(d.eve, (a.eve + b.eve) / 2) && near(d.ev, (a.ev + b.ev) / 2));
  assert(near(d.tint[2], (a.tint[2] + b.tint[2]) / 2));
  assert(near(d.le, std::asin(-d.dir[2]) * 180 / kPi));
  assert(near(d.ly, std::fmod(std::atan2(d.dir[1], d.dir[0]) * 180 / kPi + 360, 360)));
  // 23. Review Focus 3 and 4: another world ends a glide (its first pass writes its hour at once); so does a clock
  //     that steps back. An element that comes during a glide gets the new hour at once.
  sky.pass(0xF000, ws, noon_pin, t0 + 20000);
  assert(sky.gliding());
  put<float>(e0, kSun, 18);
  assert(sky.pass(0xF100, ws, noon_pin, t0 + 20500) == State::pinned && !sky.gliding() && get<float>(e0, kSun) == 18);
  sky.pass(0xF100, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 21000);
  assert(sky.gliding());
  sky.pass(0xF100, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 20000); // The PC clock went back 1 s.
  assert(!sky.gliding() && get<float>(e0, kSun) == 0);
  put<int32_t>(ws, kNum, 2);
  sky.pass(0xF100, ws, Want{Mode::pinned, 0, 8, 0}, t0 + 22000);
  put<int32_t>(ws, kNum, 3), put<float>(e2, kSun, 10);
  sky.pass(0xF100, ws, Want{Mode::pinned, 0, 8, 0}, t0 + 23000);
  assert(sky.gliding() && near(get<float>(e0, kSun), 1.35) && near(get<float>(e2, kSun), 1.5));
  // 24. A change of draw with no element (a hall's empty array) glides the light the status line prints. A change seen
  //     under SB's forced settings glides once they end, from what the elements hold. A forced pass ends a running
  //     glide (gliding() false: no pass each frame while forced) and the first pass after it glides again.
  put<int32_t>(ws, kNum, 0);
  sky.pass(0xF200, ws, Want{Mode::pinned, 1080, 8, 0}, t0 + 30000);
  sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 31000);
  sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 32000);
  assert(sky.gliding() && sky.elements() == 0 && near(sky.drawn().k, (a.k + b.k) / 2));
  put<int32_t>(ws, kNum, 3), put<float>(e0, kSun, 18);
  sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 34000); // Read as new: 20:00 at once.
  assert(!sky.gliding() && get<float>(e0, kSun) == 0);
  put<uint8_t>(ws, kForcedFlag, 1), put<uint64_t>(ws, kForced, 0x5000);
  assert(sky.pass(0xF200, ws, noon_pin, t0 + 36000) == State::forced && !sky.gliding() && get<float>(e0, kSun) == 0);
  put<uint8_t>(ws, kForcedFlag, 0), put<uint64_t>(ws, kForced, 0);
  sky.pass(0xF200, ws, noon_pin, t0 + 37000);
  assert(sky.gliding() && get<float>(e0, kSun) == 0);
  sky.pass(0xF200, ws, noon_pin, t0 + 38000);
  assert(near(get<float>(e0, kSun), 9));
  sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 40000);
  assert(sky.gliding());
  put<uint8_t>(ws, kForcedFlag, 1), put<uint64_t>(ws, kForced, 0x5000);
  assert(sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 40500) == State::forced && !sky.gliding());
  put<uint8_t>(ws, kForcedFlag, 0), put<uint64_t>(ws, kForced, 0);
  sky.pass(0xF200, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 50000);
  assert(sky.gliding() && near(get<float>(e0, kSun), 9)); // From what the element held when forced came.
  // 25. A world whose passes all stopped before the elements (SB's forced settings on arrival) draws a change at once:
  //     the printed light never glides from the last world's (k 0.5 here). A waiting array stops a running glide like
  //     a forced pass; the first pass after it glides on from what the elements hold.
  put<uint8_t>(ws, kForcedFlag, 1), put<uint64_t>(ws, kForced, 0x5000), put<float>(e0, kSun, 18);
  assert(sky.pass(0xF300, ws, Want{Mode::pinned, 1080, 8, 0}, t0 + 60000) == State::forced);
  sky.pass(0xF300, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 60100);
  put<uint8_t>(ws, kForcedFlag, 0), put<uint64_t>(ws, kForced, 0);
  assert(sky.pass(0xF300, ws, Want{Mode::pinned, 1200, 8, 0}, t0 + 60200) == State::pinned && !sky.gliding());
  assert(near(sky.drawn().k, b.k) && near(sky.drawn().hour, 20) && get<float>(e0, kSun) == 0);
  sky.pass(0xF300, ws, noon_pin, t0 + 61000);
  sky.pass(0xF300, ws, noon_pin, t0 + 62000);
  assert(sky.gliding() && near(get<float>(e0, kSun), 9));
  put<uint64_t>(ws, kArray, 0);
  assert(sky.pass(0xF300, ws, noon_pin, t0 + 62500) == State::waiting && !sky.gliding());
  put<uint64_t>(ws, kArray, e0);
  sky.pass(0xF300, ws, noon_pin, t0 + 70000);
  assert(sky.gliding() && near(get<float>(e0, kSun), 9));
  // 26. The ask's packed word: every field comes back, each at its largest too.
  const Want wants[] = {Want{},
                        Want{Mode::cycle, 0, 8, 205, 50, false, 127},
                        Want{Mode::pinned, 1439, 30, 359, 100, true, 4},
                        Want{Mode::held, 720, 0, 0, 0, true, 0},
                        Want{Mode::cycle, 1, 2, 3, 80, true, 9},
                        Want{Mode::held, 65535, 255, 65535, 255, true, 127}};
  for (const Want &w : wants)
    assert(unpack(pack(w)) == w);
  assert(!(unpack(pack(wants[1])) == wants[2]));
  // 27. A pass with the weather asked under a clear sky writes what a pass without it writes.
  {
    std::vector<uint8_t> set_a(0x2100), set_b(0x2100), arr_a(kStride), arr_b(kStride);
    const uintptr_t wa = reinterpret_cast<uintptr_t>(set_a.data()), wb = reinterpret_cast<uintptr_t>(set_b.data());
    const uintptr_t ea = reinterpret_cast<uintptr_t>(arr_a.data()), eb = reinterpret_cast<uintptr_t>(arr_b.data());
    for (uintptr_t e : {ea, eb}) {
      put<uint64_t>(e, kVolume, 0x1000), put<uint64_t>(e, kData, 0x2000), put<float>(e, kSun, 18);
      put<float>(e, kSky, 4), put<float>(e, kEve, 2), put<float>(e, kFog, 0.5f), put<float>(e, kGlow, 1);
    }
    put<uint64_t>(wa, kArray, ea), put<int32_t>(wa, kNum, 1), put<uint64_t>(wb, kArray, eb), put<int32_t>(wb, kNum, 1);
    static Sky plain, wet;
    assert(plain.pass(0xA000, wa, Want{Mode::cycle, 0, 8, 0, 50, false, 127}, kBase + 1920000) == State::cycle);
    assert(wet.pass(0xB000, wb, Want{Mode::cycle, 0, 8, 0, 50, true, 127}, kBase + 1920000) == State::cycle);
    assert(std::memcmp(arr_a.data(), arr_b.data(), kStride) == 0);
  }
  // 28. The night darkness (daynight_dark): 50 is the night above; 0 and 100 the ends of DESIGN-A 6.3's table; linear
  //     between. The day is the same at every darkness. The pass draws the ask's darkness.
  {
    const Light d50 = light_at(0, 8, 0, 50), d0 = light_at(0, 8, 0, 0), d100 = light_at(0, 8, 0, 100);
    const Light d25 = light_at(0, 8, 0, 25), dflt = light_at(0, 8, 0);
    assert(near(d50.k, 0.15) && near(d50.amb, 0.2) && near(d50.eve, 0.5) && near(d50.fog, 0.15) && near(d50.ev, -1));
    assert(near(dflt.k, d50.k) && near(dflt.ev, d50.ev));
    assert(near(d0.k, 0.30) && near(d0.amb, 0.45) && near(d0.eve, 0.75) && near(d0.fog, 0.35) && near(d0.ev, -0.4));
    assert(near(d100.k, 0.06) && near(d100.amb, 0.06) && near(d100.eve, 0.30) && near(d100.fog, 0.05));
    assert(near(d100.ev, -1.8));
    assert(near(d25.k, 0.225) && near(d25.amb, 0.325) && near(d25.eve, 0.625) && near(d25.fog, 0.25));
    assert(near(d25.ev, -0.7));
    const Light noon0 = light_at(12, 8, 0, 0), noon100 = light_at(12, 8, 0, 100);
    assert(noon0.k == 1 && noon100.k == 1 && noon0.amb == 1 && noon100.ev == 0);
    std::vector<uint8_t> set(0x2100), arr(kStride);
    const uintptr_t w = reinterpret_cast<uintptr_t>(set.data()), e = reinterpret_cast<uintptr_t>(arr.data());
    put<uint64_t>(e, kVolume, 0x1000), put<uint64_t>(e, kData, 0x2000), put<float>(e, kSun, 10), put<float>(e, kSky, 4);
    put<uint64_t>(w, kArray, e), put<int32_t>(w, kNum, 1);
    static Sky dark;
    assert(dark.pass(0xD000, w, Want{Mode::pinned, 0, 8, 0, 100, false, 127}, kBase) == State::pinned);
    assert(near(get<float>(e, kSun), 0.6) && near(get<float>(e, kSky), 0.24) && near(dark.light().k, 0.06));
  }
  // 29. Rain's light and fog (DESIGN-A 4.1) at a = 1 on a sunlit element: sun 10 -> 4, sky 2 -> 1.5, glow 1 -> 0.4,
  //     fog colour 0.2 half way to (0.50, 0.55, 0.60), density 0.02 -> 0.05, max opacity 0.6 -> 0.72. a = 0 changes
  //     nothing. Through the writer: a covered element gets no fog write, the gated path writes nothing, every written
  //     float is finite and >= 0, max opacity stays <= 1, off puts the fog fields back.
  {
    Values v{};
    v.sun = 10, v.sky = 2, v.density = 0.02f, v.max_opacity = 0.6f, v.falloff = 0.2f, v.start = 100;
    for (int i = 0; i < 3; ++i)
      v.glow[i] = 1, v.fog[i] = 0.2f;
    Values r = v;
    coop::worldclock::Weather w;
    w.kind = coop::worldclock::Kind::rain, w.amount = 1;
    weather_light(r, w);
    assert(near(r.sun, 4) && near(r.sky, 1.5) && near(r.glow[0], 0.4) && near(r.glow[2], 0.4));
    assert(near(r.fog[0], 0.35) && near(r.fog[1], 0.375) && near(r.fog[2], 0.40));
    assert(near(r.density, 0.05) && near(r.max_opacity, 0.72) && r.falloff == v.falloff && r.start == v.start);
    Values z = v;
    w.amount = 0;
    weather_light(z, w);
    assert(std::memcmp(&z, &v, sizeof v) == 0);
    Values big = v; // Max opacity never goes over 1, a broken original never writes a NaN or a negative.
    big.max_opacity = 1.4f, big.density = -1, big.sky = std::nanf("");
    w.amount = 1;
    weather_light(big, w);
    assert(big.max_opacity == 1 && big.density == 0 && big.sky == 0);

    std::vector<uint8_t> set(0x2100), arr(2 * kStride);
    const uintptr_t ws2 = reinterpret_cast<uintptr_t>(set.data()), sl = reinterpret_cast<uintptr_t>(arr.data());
    const uintptr_t cv = sl + kStride;
    put<uint64_t>(sl, kVolume, 0x1000), put<uint64_t>(sl, kData, 0x2000), put<float>(sl, kSun, 10);
    put<float>(sl, kSky, 2), put<float>(sl, kFogDensity, 0.02f), put<float>(sl, kFogMaxOpacity, 0.6f);
    put<float>(sl, kFogFalloff, 0.2f), put<float>(sl, kFogStart, 100), put<float>(sl, kAerialScale, 1);
    put<float>(sl, kHazeFog, 1);
    put<uint64_t>(cv, kVolume, 0x1001), put<uint64_t>(cv, kData, 0x2001), put<float>(cv, kSky, 1);
    put<float>(cv, kFogDensity, 0.02f), put<float>(cv, kFogMaxOpacity, 0.6f);
    put<uint64_t>(ws2, kArray, sl), put<int32_t>(ws2, kNum, 2);
    coop::worldclock::Overrides ov;
    coop::worldclock::Override o;
    o.region = 0, o.from_ms = 0, o.to_ms = kBase + 10 * 3600000ULL, o.kind = coop::worldclock::Kind::rain, o.peak = 1;
    ov.put(o);
    const uint64_t noon = kBase + 1920000; // 12:00 of the game day.
    static Sky rain;
    const Want wet{Mode::cycle, 0, 8, 0, 50, true, 0};
    put<uint8_t>(ws2, kGated, 1);
    assert(rain.pass(0xE000, ws2, wet, noon, &ov) == State::gated);
    assert(get<float>(sl, kSun) == 10 && get<float>(sl, kFogDensity) == 0.02f); // Gated: nothing written.
    put<uint8_t>(ws2, kGated, 0);
    assert(rain.pass(0xE000, ws2, wet, noon, &ov) == State::cycle);
    assert(near(get<float>(sl, kSun), 4) && near(get<float>(sl, kFogDensity), 0.05));
    assert(near(get<float>(sl, kFogMaxOpacity), 0.72));
    assert(get<float>(cv, kFogDensity) == 0.02f && get<float>(cv, kFogMaxOpacity) == 0.6f); // Covered: no fog write.
    for (size_t off : {kFogDensity, kFogFalloff, kFogMaxOpacity, kFogStart, kAerialScale, kHazeFog, kSun, kSky})
      assert(std::isfinite(get<float>(sl, off)) && get<float>(sl, off) >= 0);
    assert(get<float>(sl, kFogMaxOpacity) <= 1);
    // Photo mode holds the weather with the hour: past the override's end the held pass still draws the rain.
    const Want held{Mode::held, 0, 8, 0, 50, true, 0};
    rain.pass(0xE000, ws2, held, noon + 1000, &ov);
    rain.pass(0xE000, ws2, held, o.to_ms + 120000, &ov);
    assert(near(get<float>(sl, kFogDensity), 0.05));
    assert(rain.pass(0xE000, ws2, Want{}, noon, &ov) == State::off);
    assert(get<float>(sl, kSun) == 10 && get<float>(sl, kFogDensity) == 0.02f);
    assert(get<float>(sl, kFogMaxOpacity) == 0.6f);
  }
  // 30. Lightning (DESIGN-A 4.2): a storm draws rain's light at its amount; a bolt's flash is two 40 ms pulses, at 0
  //     and at 80 ms after it, that raise sun and sky light by 1 + 3f. One bolt never gives more than 2 flashes.
  //     flashing() is true inside the 120 ms of a bolt, including the one a pass sees coming before the next, and
  //     until a pass has drawn the unlit values back; a held sky (photo mode) gives no flash, even from inside a pulse.
  {
    assert(flash_at(0) == 1 && flash_at(39) == 1 && flash_at(40) == 0 && flash_at(79) == 0 && flash_at(80) == 1);
    assert(flash_at(119) == 1 && flash_at(120) == 0 && flash_at(5000) == 0 && kFlashMs == 120);
    int flashes = 0;
    for (uint32_t ms = 0; ms < 10000; ++ms)
      flashes += flash_at(ms) > 0 && (ms == 0 || flash_at(ms - 1) == 0);
    assert(flashes == 2);
    Values v{};
    v.sun = 10, v.sky = 2;
    coop::worldclock::Weather w;
    w.kind = coop::worldclock::Kind::storm, w.amount = 1, w.bolt.n = 5, w.bolt.age_ms = 10;
    Values f = v;
    weather_light(f, w);
    assert(near(f.sun, 16) && near(f.sky, 6)); // Rain at 1: 4 and 1.5, then times 4.
    w.bolt.age_ms = 50, f = v;
    weather_light(f, w);
    assert(near(f.sun, 4) && near(f.sky, 1.5));
    w.bolt.n = 0, w.bolt.age_ms = 10, f = v;
    weather_light(f, w);
    assert(near(f.sun, 4)); // No bolt, no flash.
    w.kind = coop::worldclock::Kind::rain, w.bolt.n = 5, f = v;
    weather_light(f, w);
    assert(near(f.sun, 4)); // A bolt counts only in a storm.

    std::vector<uint8_t> set(0x2100), arr(kStride);
    const uintptr_t ws = reinterpret_cast<uintptr_t>(set.data()), e = reinterpret_cast<uintptr_t>(arr.data());
    put<uint64_t>(e, kVolume, 0x1000), put<uint64_t>(e, kData, 0x2000), put<float>(e, kSun, 10), put<float>(e, kSky, 2);
    put<uint64_t>(ws, kArray, e), put<int32_t>(ws, kNum, 1);
    coop::worldclock::Overrides ov;
    coop::worldclock::Override o;
    o.region = 0, o.from_ms = 0, o.to_ms = kBase + 10 * 3600000ULL, o.kind = coop::worldclock::Kind::storm;
    o.peak = 1;
    ov.put(o);
    const uint64_t noon = kBase + 1920000;
    uint64_t t0 = 0; // The first bolt of region 0 after noon at least 200 ms into its window.
    for (int64_t win = int64_t(noon / 10000) + 1; !t0; ++win) {
      uint32_t moment = 0;
      uint16_t metres = 0;
      if (coop::worldclock::window_bolt(win, 0, moment, metres) && moment >= 200)
        t0 = uint64_t(win) * 10000 + moment;
    }
    static Sky storm;
    const Want wet{Mode::cycle, 0, 8, 0, 50, true, 0};
    assert(storm.pass(0xF000, ws, wet, t0 - 50, &ov) == State::cycle);
    assert(near(get<float>(e, kSun), 4) && near(get<float>(e, kSky), 1.5));
    assert(!storm.flashing(t0 - 1) && storm.flashing(t0) && storm.flashing(t0 + 119) && !storm.flashing(t0 + 120));
    storm.pass(0xF000, ws, wet, t0 + 10, &ov);
    assert(near(get<float>(e, kSun), 16) && near(get<float>(e, kSky), 6) && storm.flashing(t0 + 10));
    storm.pass(0xF000, ws, wet, t0 + 50, &ov);
    assert(near(get<float>(e, kSun), 4) && storm.flashing(t0 + 50));
    storm.pass(0xF000, ws, wet, t0 + 90, &ov);
    assert(near(get<float>(e, kSun), 16));
    assert(storm.flashing(t0 + 130)); // Lit values on the elements: one more pass draws them back.
    storm.pass(0xF000, ws, wet, t0 + 130, &ov);
    assert(near(get<float>(e, kSun), 4) && !storm.flashing(t0 + 130));
    // Photo mode from inside a pulse: no flash, never lit.
    const Want held{Mode::held, 0, 8, 0, 50, true, 0};
    storm.pass(0xF000, ws, held, t0 + 10, &ov);
    assert(near(get<float>(e, kSun), 4) && !storm.flashing(t0 + 10) && !storm.flashing(t0 + 90));
    // Without the weather in the ask, nothing flashes.
    static Sky dry;
    put<float>(e, kSun, 10), put<float>(e, kSky, 2);
    dry.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0, 50, false, 0}, t0 + 10, &ov);
    assert(near(get<float>(e, kSun), 10) && !dry.flashing(t0 + 10));
  }
  // 31. Mist and snow (DESIGN-A 4.1, stage 5): mist m = 1 gives density times 4, falloff times 3, the colour kept. Snow
  //     a = 1 gives sky light times 1.1, sun colour times (0.90, 0.95, 1.05), fog colour fully at (0.80, 0.85, 0.95),
  //     density times 2. Mixed snow and mist add their density factors (1 + 3 + 1). Mist works in clear weather.
  {
    Values v{};
    v.sun = 10, v.sky = 2, v.density = 0.02f, v.falloff = 0.2f, v.max_opacity = 0.6f;
    for (int i = 0; i < 3; ++i)
      v.color[i] = 1, v.fog[i] = 0.2f, v.glow[i] = 1;
    coop::worldclock::Weather w;
    w.mist = 1;
    Values m = v;
    weather_light(m, w);
    assert(near(m.density, 0.08) && near(m.falloff, 0.6) && near(m.fog[0], 0.2) && near(m.sun, 10));
    assert(near(m.sky, 2) && near(m.color[2], 1) && near(m.max_opacity, 0.6));
    w.mist = 0, w.kind = coop::worldclock::Kind::snow, w.amount = 1;
    Values s = v;
    weather_light(s, w);
    assert(near(s.sky, 2.2) && near(s.color[0], 0.90) && near(s.color[1], 0.95) && near(s.color[2], 1.05));
    assert(near(s.fog[0], 0.80) && near(s.fog[1], 0.85) && near(s.fog[2], 0.95) && near(s.density, 0.04));
    assert(near(s.falloff, 0.2) && near(s.sun, 10));
    w.amount = 0.5f;
    s = v;
    weather_light(s, w);
    assert(near(s.sky, 2.1) && near(s.color[0], 0.95) && near(s.fog[0], 0.5) && near(s.density, 0.03));
    w.amount = 1, w.mist = 1;
    Values both = v;
    weather_light(both, w);
    assert(near(both.density, 0.10) && near(both.falloff, 0.6)); // 0.02 * (1 + 3 + 1).
    w.mist = 0.5f, w.kind = coop::worldclock::Kind::clear, w.amount = 0;
    Values half = v;
    weather_light(half, w);
    assert(near(half.density, 0.05) && near(half.falloff, 0.4));
    w.mist = 0;
    Values none = v;
    weather_light(none, w);
    assert(std::memcmp(&none, &v, sizeof v) == 0);
  }
  // 32. Sand and toxic (DESIGN-A 4.5, 4.6, stage 6). Sand a = 1: fog colour fully at SB's desert fog (0.458, 0.609,
  //     0.124), density times 5, max opacity 1, aerial perspective distance scale times 2. Toxic a = 1: directional
  //     inscattering fully at (0.542, 0.833, 0.704), sky light colour fully at (0.483, 0.552, 0.348), density times 3.
  //     Half the amount goes half way. Neither changes the sun or the sky light's intensity.
  {
    Values v{};
    v.sun = 10, v.sky = 2, v.density = 0.02f, v.falloff = 0.2f, v.max_opacity = 0.6f, v.aerial = 1;
    for (int i = 0; i < 3; ++i)
      v.color[i] = 1, v.fog[i] = 0.2f, v.glow[i] = 1, v.sky_color[i] = 1;
    coop::worldclock::Weather w;
    w.kind = coop::worldclock::Kind::sand, w.amount = 1;
    Values s = v;
    weather_light(s, w);
    assert(near(s.fog[0], 0.458) && near(s.fog[1], 0.609) && near(s.fog[2], 0.124) && near(s.density, 0.10));
    assert(near(s.max_opacity, 1) && near(s.aerial, 2) && near(s.sun, 10) && near(s.sky, 2) && near(s.glow[0], 1));
    assert(near(s.sky_color[0], 1) && near(s.falloff, 0.2));
    w.amount = 0.5f;
    s = v;
    weather_light(s, w);
    assert(near(s.fog[0], 0.329) && near(s.density, 0.06) && near(s.max_opacity, 0.8) && near(s.aerial, 1.5));
    w.kind = coop::worldclock::Kind::toxic, w.amount = 1;
    Values t = v;
    weather_light(t, w);
    assert(near(t.glow[0], 0.542) && near(t.glow[1], 0.833) && near(t.glow[2], 0.704) && near(t.density, 0.06));
    assert(near(t.sky_color[0], 0.483) && near(t.sky_color[1], 0.552) && near(t.sky_color[2], 0.348));
    assert(near(t.fog[0], 0.2) && near(t.sun, 10) && near(t.sky, 2) && near(t.max_opacity, 0.6) && near(t.aerial, 1));
    w.amount = 0.5f;
    t = v;
    weather_light(t, w);
    assert(near(t.glow[0], 0.771) && near(t.sky_color[2], 0.674) && near(t.density, 0.04));
    w.amount = 0;
    t = v;
    weather_light(t, w);
    assert(std::memcmp(&t, &v, sizeof v) == 0);
  }
  // 33. The toxic colour gain (DESIGN-A 4.6, Altess Levoire's (0.73, 1.05, 0.76)): from an element that does not
  //     override ColorGain the gain goes from 1 toward it and the override bit is set; from one that does, from its
  //     own gain. W is kept. Through the writer: the bit and the gain go in, the other bits of that byte stay, off puts
  //     both back.
  {
    Values v{};
    v.sun = 10;
    for (int i = 0; i < 4; ++i)
      v.gain[i] = 0.5f; // Not used while the bit is off.
    coop::worldclock::Weather w;
    w.kind = coop::worldclock::Kind::toxic, w.amount = 1;
    Values t = v;
    weather_light(t, w);
    assert(t.gain_set && near(t.gain[0], 0.73) && near(t.gain[1], 1.05) && near(t.gain[2], 0.76) && near(t.gain[3], 1));
    w.amount = 0.5f, t = v;
    weather_light(t, w);
    assert(t.gain_set && near(t.gain[0], 0.865) && near(t.gain[1], 1.025) && near(t.gain[2], 0.88));
    v.gain_set = true, v.gain[0] = 2, v.gain[3] = 0.9f, t = v;
    weather_light(t, w);
    assert(near(t.gain[0], 1.365) && near(t.gain[3], 0.9));
    w.kind = coop::worldclock::Kind::sand, t = v;
    weather_light(t, w);
    assert(t.gain[0] == 2 && t.gain_set); // Sand keeps the gain.

    std::vector<uint8_t> set(0x2100), arr(kStride);
    const uintptr_t ws = reinterpret_cast<uintptr_t>(set.data()), e = reinterpret_cast<uintptr_t>(arr.data());
    put<uint64_t>(e, kVolume, 0x1000), put<uint64_t>(e, kData, 0x2000), put<float>(e, kSun, 10), put<float>(e, kSky, 2);
    put<uint8_t>(e, kGainBits, 0x11); // Two other override bits of the same byte.
    for (int i = 0; i < 4; ++i)
      put<float>(e, kGain + 4 * i, 1);
    put<uint64_t>(ws, kArray, e), put<int32_t>(ws, kNum, 1);
    coop::worldclock::Overrides ov;
    coop::worldclock::Override o;
    o.region = 0, o.from_ms = 0, o.to_ms = kBase + 10 * 3600000ULL, o.kind = coop::worldclock::Kind::toxic, o.peak = 1;
    ov.put(o);
    static Sky gas;
    assert(gas.pass(0xE100, ws, Want{Mode::cycle, 0, 8, 0, 50, true, 0}, kBase + 1920000, &ov) == State::cycle);
    assert(get<uint8_t>(e, kGainBits) == 0x31 && near(get<float>(e, kGain), 0.73));
    assert(near(get<float>(e, kGain + 4), 1.05) && get<float>(e, kGain + 12) == 1);
    assert(gas.pass(0xE100, ws, Want{}, kBase + 1920000, &ov) == State::off);
    assert(get<uint8_t>(e, kGainBits) == 0x11 && get<float>(e, kGain) == 1 && get<float>(e, kGain + 8) == 1);
  }
  // 34. Xion's night twins (DESIGN-A 6.6): an element whose volume has a twin holds at full night (n = 1) the twin's
  //     sun, colour, sky light, EVE's lights, fog colour and inscattering, read from its night preset's settings
  //     (SBEnvSettingData + kPreset); by day (n = 0) its originals; between, the day's scaled value moved n of the way
  //     to the twin's. The direction stays ours. An element without a twin keeps today's scaling. A covered element
  //     with a twin draws it too, then gets its originals back at an off. Twins of another world count for nothing.
  {
    std::vector<uint8_t> set(0x2100), arr(3 * kStride), night_a(kPreset + kStride), night_b(kPreset + kStride);
    const uintptr_t ws = reinterpret_cast<uintptr_t>(set.data()), a = reinterpret_cast<uintptr_t>(arr.data());
    const uintptr_t b = a + kStride, c = b + kStride;
    const uintptr_t na = reinterpret_cast<uintptr_t>(night_a.data()), nb = reinterpret_cast<uintptr_t>(night_b.data());
    put<uint64_t>(ws, kArray, a), put<int32_t>(ws, kNum, 3);
    for (uintptr_t e : {a, c}) {
      put<float>(e, kSun, 10), put<float>(e, kSky, 2), put<float>(e, kEve, 1), put<float>(e, kEveSub, 1);
      for (int i = 0; i < 3; ++i)
        put<float>(e, kColor + 4 * i, 1), put<float>(e, kFog + 4 * i, 0.5f), put<float>(e, kGlow + 4 * i, 1);
    }
    put<uint64_t>(a, kVolume, 0x1000), put<uint64_t>(b, kVolume, 0x1001), put<uint64_t>(c, kVolume, 0x1002);
    put<float>(b, kSky, 0.5f), put<float>(b, kEve, 1); // Covered: no sun.
    const uintptr_t pa = na + kPreset, pb = nb + kPreset;
    put<float>(pa, kSun, 3), put<float>(pa, kSky, 0.5f), put<float>(pa, kEve, 0.4f), put<float>(pa, kEveSub, 0.3f);
    put<float>(pa, kColor, 0.2f), put<float>(pa, kColor + 4, 0.3f), put<float>(pa, kColor + 8, 0.6f);
    put<float>(pa, kFog, 0.1f), put<float>(pa, kFog + 8, 0.2f);
    put<float>(pa, kGlow, 0.05f), put<float>(pa, kGlow + 8, 0.1f);
    put<float>(pb, kSun, 1), put<float>(pb, kSky, 0.25f);
    static Sky twin;
    const Twin pairs[] = {{0x1000, na}, {0x1001, nb}};
    twin.twins(0xF100, pairs, 2);
    const uint64_t noon = kBase + 1920000, midnight = kBase + 120000, dusk = kBase + 3120000;
    assert(twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight) == State::cycle && twin.twinned() == 2);
    assert(get<float>(a, kSun) == 3 && get<float>(a, kSky) == 0.5f && near(get<float>(a, kEve), 0.4));
    assert(near(get<float>(a, kEveSub), 0.3) && near(get<float>(a, kColor + 8), 0.6) && near(get<float>(a, kFog), 0.1));
    assert(near(get<float>(a, kFog + 4), 0) && near(get<float>(a, kGlow + 8), 0.1));
    assert(near(get<float>(a, kDir), 0.86603) && near(get<float>(a, kDir + 8), -0.5)); // The moon's, ours.
    assert(near(get<float>(c, kSun), 1.5) && near(get<float>(c, kSky), 0.4)); // No twin: midnight's scaling.
    assert(get<float>(b, kSun) == 1 && get<float>(b, kSky) == 0.25f && get<float>(b, kEve) == 0);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, noon);
    assert(get<float>(a, kSun) == 10 && get<float>(a, kSky) == 2 && get<float>(a, kColor + 8) == 1);
    assert(get<float>(b, kSun) == 0 && get<float>(b, kSky) == 0.5f && get<float>(b, kEve) == 1);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, dusk); // el 0: the day's sun is off (k 0), n about 0.26.
    const double n = 1 - ramp(0, -12, 6), amb = 1 - 0.8 * n;
    assert(near(get<float>(a, kSun), 3 * n) && near(get<float>(a, kSky), 2 * amb + (0.5 - 2 * amb) * n));
    assert(twin.pass(0xF100, ws, Want{}, dusk) == State::off);
    assert(get<float>(a, kSun) == 10 && get<float>(b, kSun) == 0 && get<float>(b, kSky) == 0.5f);
    assert(get<float>(b, kEve) == 1 && get<float>(a, kColor + 8) == 1);
    // Another world at the same addresses: the twins are not its own.
    twin.pass(0xF200, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 0 && near(get<float>(a, kSun), 1.5) && get<float>(b, kSun) == 0);
    twin.pass(0xF200, ws, Want{}, midnight);
    // No more than kMaxTwins are kept; none at all clears them.
    Twin many[kMaxTwins + 4] = {};
    for (int i = 0; i < kMaxTwins + 4; ++i)
      many[i] = {0x5000u + 8u * i, na};
    many[kMaxTwins] = {0x1000, na};
    twin.twins(0xF100, many, kMaxTwins + 4);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 0 && near(get<float>(a, kSun), 1.5));
    twin.twins(0xF100, pairs, 2);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 2);
    twin.twins(0xF100, nullptr, 0);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 0);
    // The weather goes on the sunlit twinned element, never on the covered one (a toxic storm: density times 3).
    twin.pass(0xF100, ws, Want{}, midnight);
    put<float>(a, kFogDensity, 0.02f), put<float>(b, kFogDensity, 0.02f);
    twin.twins(0xF100, pairs, 2);
    coop::worldclock::Overrides ov;
    coop::worldclock::Override o;
    o.region = 0, o.from_ms = 0, o.to_ms = kBase + 10 * 3600000ULL, o.kind = coop::worldclock::Kind::toxic, o.peak = 1;
    ov.put(o);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0, 50, true, 0}, midnight, &ov);
    assert(twin.twinned() == 2 && near(get<float>(a, kFogDensity), 0.06) && get<float>(b, kFogDensity) == 0.02f);
    assert(get<float>(b, kSun) == 1);
    // A load in place: the same world address with no WorldSettings for a pass, then the same addresses again. The
    // pairs died with their world: no twin is drawn, even before Lua's "sky twin clear".
    twin.pass(0xF100, 0, Want{Mode::cycle, 0, 8, 0}, midnight);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 0);
    // An off (passes with no world) keeps them: the cycle back on in the same world draws them again.
    twin.twins(0xF100, pairs, 2);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    twin.pass(0xF100, ws, Want{}, midnight);
    twin.pass(0, 0, Want{}, 0);
    twin.pass(0xF100, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 2);
    // Pairs that come while the world has no WorldSettings yet hold for the WorldSettings it gets.
    twin.pass(0xF300, 0, Want{Mode::cycle, 0, 8, 0}, midnight);
    twin.twins(0xF300, pairs, 2);
    twin.pass(0xF300, 0, Want{Mode::cycle, 0, 8, 0}, midnight);
    twin.pass(0xF300, ws, Want{Mode::cycle, 0, 8, 0}, midnight);
    assert(twin.twinned() == 2);
  }
  return 0;
}
