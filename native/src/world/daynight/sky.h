// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The day/night cycle's light, free of Windows, tested by tests/native/world/daynight/sky_test.cpp. The clock is the
// shared game/worldclock.h's: one real hour is one game day, hour = 24 * (((t - 120 s) mod 3600 s) / 3600 s), so
// midnight falls at :02 past each real hour, sunrise (04:00) at :12, noon at :32 and sunset (20:00) at :52. The sun
// runs two sine arcs: by day (04:00 to 20:00) p = (hour - 4) / 16, elevation 65 sin(pi p), heading H + 180 (p - 0.5);
// by night q = ((hour - 20) mod 24) / 8, elevation -30 sin(pi q), heading H + 90 + 180 q. H is the map's noon heading.
// Under -4 degrees the moon, the point opposite the sun, is the light. Every dawn and dusk ramp runs on the sun's
// elevation, so it is the same on every PC.
#pragma once

#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>

#include "game/worldclock.h"

namespace coop::sky {

constexpr double kPeak = 65, kDeep = 30; // The sun's noon peak and midnight depth, degrees.
// Full night's factors at the night darkness 0, 50 and 100 (the daynight_dark setting, DESIGN-A 6.3), linear between:
// the moon's light, the sky light, EVE's lights, the fog colour and the exposure offset (EV). 50 is the default.
struct Night {
  double moon, sky, eve, fog, ev;
};
constexpr Night kNight[3] = {
    {0.30, 0.45, 0.75, 0.35, -0.4}, {0.15, 0.20, 0.50, 0.15, -1.0}, {0.06, 0.06, 0.30, 0.05, -1.8}};
inline Night night_at(int dark) {
  dark = dark < 0 ? 0 : dark > 100 ? 100 : dark;
  const Night &a = kNight[dark <= 50 ? 0 : 1], &b = kNight[dark <= 50 ? 1 : 2];
  const double t = (dark <= 50 ? dark : dark - 50) / 50.0;
  const auto mix = [t](double x, double y) { return x + (y - x) * t; };
  return {mix(a.moon, b.moon), mix(a.sky, b.sky), mix(a.eve, b.eve), mix(a.fog, b.fog), mix(a.ev, b.ev)};
}
constexpr double kPi = 3.14159265358979323846;

// The hour of the shared game day, in [0, 24): the shared clock's (game/worldclock.h).
using worldclock::hour_at;

// Smoothstep: 0 at a, 1 at b, either way round.
inline double ramp(double x, double a, double b) {
  double t = (x - a) / (b - a);
  t = t < 0 ? 0 : t > 1 ? 1 : t;
  return t * t * (3 - 2 * t);
}

// The sun's colour: warm (1.00, 0.55, 0.30) at the horizon hz, white from hz + 15 degrees up.
inline void sun_tint(double el, int hz, float out[3]) {
  const double w = ramp(el, hz, hz + 15.0);
  out[0] = 1.0f;
  out[1] = static_cast<float>(0.55 + 0.45 * w);
  out[2] = static_cast<float>(0.30 + 0.70 * w);
}

struct Light {
  double hour, el, le, ly, k, amb, eve, fog, glow, ev; // el: the sun's signed elevation; le, ly: the light's.
  float tint[3];
  float dir[3]; // The light's travel vector (cos le cos ly, cos le sin ly, -sin le).
  bool moon;    // The moon is the light: the sun is under -4 degrees.
};

inline Light light_at(double hour, int hz, int heading, int dark = 50) {
  const Night night = night_at(dark);
  Light l{};
  l.hour = hour;
  double yaw;
  if (hour >= 4 && hour < 20) {
    const double p = (hour - 4) / 16;
    l.el = kPeak * std::sin(kPi * p);
    yaw = heading + 180 * (p - 0.5);
  } else {
    const double q = std::fmod(hour - 20 + 24, 24) / 8;
    l.el = -kDeep * std::sin(kPi * q);
    yaw = heading + 90 + 180 * q;
  }
  const double sun = ramp(l.el, hz, hz + 10.0);
  l.moon = l.el < -4;
  if (l.moon) {
    l.le = -l.el;
    l.ly = std::fmod(yaw + 180 + 720, 360);
    l.k = night.moon * ramp(l.el, -4, -12);
    l.tint[0] = 0.70f;
    l.tint[1] = 0.80f;
    l.tint[2] = 1.00f;
  } else {
    l.le = l.el;
    l.ly = std::fmod(yaw + 720, 360);
    l.k = sun;
    sun_tint(l.el, hz, l.tint);
  }
  const double n = 1 - ramp(l.el, -12, 6);
  l.amb = 1 - (1 - night.sky) * n;
  l.eve = 1 - (1 - night.eve) * n;
  l.fog = 1 - (1 - night.fog) * n;
  l.glow = sun;
  l.ev = night.ev * n;
  const double le = l.le * kPi / 180, ly = l.ly * kPi / 180;
  l.dir[0] = static_cast<float>(std::cos(le) * std::cos(ly));
  l.dir[1] = static_cast<float>(std::cos(le) * std::sin(ly));
  l.dir[2] = static_cast<float>(-std::sin(le));
  return l;
}

// A glide's direction at s: the normalised blend of a and b, or b where the blend is shorter than 1e-3 (two nearly
// opposite directions, the moon's swap at -4 degrees). out may be a or b.
inline void glide_dir(const float a[3], const float b[3], double s, float out[3]) {
  double v[3], len = 0;
  for (int i = 0; i < 3; ++i)
    v[i] = a[i] + (b[i] - a[i]) * s, len += v[i] * v[i];
  len = std::sqrt(len);
  for (int i = 0; i < 3; ++i)
    out[i] = len < 1e-3 ? b[i] : static_cast<float>(v[i] / len);
}

// The light a glide draws at s from a to b: the factors and el blended (el never wraps, so the star fade and Xion's
// night dome follow it), le and ly from the blended direction. hour and moon switch at half way: a SkyCreator's
// SetTime steps once.
inline Light mix_light(const Light &a, const Light &b, double s) {
  const auto mix = [s](double x, double y) { return x + (y - x) * s; };
  Light l = s < 0.5 ? a : b;
  l.el = mix(a.el, b.el), l.k = mix(a.k, b.k), l.amb = mix(a.amb, b.amb), l.eve = mix(a.eve, b.eve);
  l.fog = mix(a.fog, b.fog), l.glow = mix(a.glow, b.glow), l.ev = mix(a.ev, b.ev);
  for (int i = 0; i < 3; ++i)
    l.tint[i] = static_cast<float>(mix(a.tint[i], b.tint[i]));
  glide_dir(a.dir, b.dir, s, l.dir);
  l.le = std::asin(-l.dir[2]) * 180 / kPi;
  l.ly = std::fmod(std::atan2(l.dir[1], l.dir[0]) * 180 / kPi + 360, 360);
  return l;
}

// SB's env settings on AWorldSettings, read in UWorld::AddPostProcessingSettings 0x1446A36C0 (WorldSettings from
// UWorld+0x30 then ULevel+0x268; +0x1420 the env-active byte and +0x1430 the main view's blended copy, written each
// frame) and in the blend FUN_1446B00A0 (array data +0x2E0, Num +0x2E8 int32, stride 0xB30; forced byte +0x2F0 with
// its settings pointer +0x2F8, which skips the array; the bUse-gated blend byte +0x2018; each element's volume +0x18
// whose vtable +0x6C0 gives its weight, data pointer +0x20). The blend reads the array afresh each frame, so a value
// written into an element is what SB draws from the next frame on. Build 26123051.
constexpr size_t kArray = 0x2E0, kNum = 0x2E8, kForcedFlag = 0x2F0, kForced = 0x2F8, kGated = 0x2018;
constexpr size_t kViewFlag = 0x1420, kViewSun = 0x14A0; // +0x1430 copy + kSun.
// The overlay TArray at +0x300 the same blend sums on top of the array (FUN_1446B00A0 at 0x1446b0954: its Num, int32,
// stride 0x20): a sequence's env track adds it. Read for the log line, never written.
constexpr size_t kOverlayNum = 0x308;
// One element (FSBEnvControlSettings), its fields summed by FUN_1444F60D0: Direction_Sun +0x4C, Color_Sun +0x5C,
// Intensity_Sun +0x70, Intensity_SkyLight +0x180, Intensity_Character +0x1D8 and Sub +0x20C, FogInscatteringColor
// +0x254, DirectionalInscatteringColor +0x2AC; PostProcessData at +0x430 applied by FUN_1445031D0, whose
// AutoExposureBias (+0x33C, so +0x76C) counts only with bit 0x02 of its override byte +0xB (+0x43B).
constexpr size_t kStride = 0xB30, kVolume = 0x18, kData = 0x20, kDir = 0x4C, kColor = 0x5C, kSun = 0x70, kSky = 0x180;
constexpr size_t kEve = 0x1D8, kEveSub = 0x20C, kFog = 0x254, kGlow = 0x2AC, kBiasBits = 0x43B, kBias = 0x76C;
constexpr uint8_t kBiasBit = 0x02;
// The element's fog fields, summed by FUN_1444F60D0 with no bUse test (weather/ghidra/env.md #20, #21, #26, #27, #39,
// #40, #43): FogDensity +0x234, FogHeightFalloff +0x23C, FogMaxOpacity +0x284, StartDistance +0x28C, haze
// AerialPespectiveViewDistanceScale +0x3D8 and HeightFogContribution +0x3E0. The renderer's fog constants
// (FUN_142FC1CD0) copy the view's sum into the map's height fog through FUN_14331D2B0 when the map holds one (env.md,
// build read of stage 3). No clamp of FogMaxOpacity was found there: ours stays in [0, 1].
constexpr size_t kFogDensity = 0x234, kFogFalloff = 0x23C, kFogMaxOpacity = 0x284, kFogStart = 0x28C;
constexpr size_t kAerialScale = 0x3D8, kHazeFog = 0x3E0;
// Color_SkyLight +0x158 (property record 0x146647A48, name 0x14663AAD8), an FLinearColor summed by FUN_1444F60D0 with
// no bUse test, its A set to 1 (weather/ghidra/env.md, build read of stage 6). Drawn by the toxic storm only.
constexpr size_t kSkyColor = 0x158;
// PostProcessData's ColorGain (record 0x1466432D0, struct offset 0x70, 4 floats, W last) at +0x430 + 0x70, counted by
// FUN_1445031D0 only with bOverride_ColorGain, bit 0x20 of the struct's first byte (set-bit stub 0x1417C31E0) at
// +0x430 (weather/ghidra/env.md, build read of stage 6). Drawn by the toxic storm only.
constexpr size_t kGain = 0x4A0, kGainBits = 0x430;
constexpr uint8_t kGainBit = 0x20;
constexpr int kMaxElements = 256; // The largest array in the map dump holds 114.
// Xion's night twins (DESIGN-A 6.6): an SBEnvSettingData (a night preset) holds the element's struct,
// EnvControlSetting, at +0x90 (property record 0x145E5C9E0; ApplySBEnvSettingDataToScene 0x142660980 points WS +0x2F8
// at data + 0x90; weather/ghidra/env.md #16, #17, build read of Task 8.1), so a field of the preset is at
// data + kPreset + the element's offset. Read only: the asset is shared (env.md section 2).
constexpr size_t kPreset = 0x90;
constexpr int kMaxTwins = 16; // Pairs Lua sends for one world (world/daynight/rule.lua's Rule.twins).
struct Twin {
  uint64_t volume; // The day volume an element points at (+0x18, env.md #5).
  uint64_t night;  // Its night twin's SBEnvSettingData (the night volume's EnvSettingData, env.md #47).
};
constexpr uint64_t kPassMs = 100; // The sun moves 0.01 degree in that time.
constexpr uint64_t kGlideMs = 2000; // A change of draw (a hold released, a pinned hour) moves the light over this time.

enum class Mode : uint8_t { off, cycle, pinned, held };
struct Want {
  Mode mode = Mode::off;
  uint16_t minute = 0; // Pinned: the minute of the game day.
  uint8_t hz = 8;      // The map's horizon, degrees.
  uint16_t heading = 0; // The map's noon heading, degrees.
  uint8_t dark = 50;    // The night's darkness, 0 to 100 (the daynight_dark setting).
  bool wx = false;      // The weather's light and fog drawn with the hour.
  uint8_t region = worldclock::kNoRegion; // The map's weather region (game/worldclock.h's kRegionTable index).
  bool operator==(const Want &o) const {
    return mode == o.mode && minute == o.minute && hz == o.hz && heading == o.heading && dark == o.dark &&
           wx == o.wx && region == o.region;
  }
};
// The ask in one word for the worker and the game thread: bits 0-7 the mode, 8-23 the minute, 24-31 the horizon,
// 32-47 the heading, 48-55 the darkness, 56 wx, 57-63 the region.
inline uint64_t pack(const Want &w) {
  return uint64_t(w.mode) | uint64_t(w.minute) << 8 | uint64_t(w.hz) << 24 | uint64_t(w.heading) << 32 |
         uint64_t(w.dark) << 48 | uint64_t(w.wx) << 56 | uint64_t(w.region & 0x7f) << 57;
}
inline Want unpack(uint64_t v) {
  Want w;
  w.mode = Mode(v & 0xff);
  w.minute = uint16_t(v >> 8);
  w.hz = uint8_t(v >> 24);
  w.heading = uint16_t(v >> 32);
  w.dark = uint8_t(v >> 48);
  w.wx = (v >> 56) & 1;
  w.region = uint8_t(v >> 57);
  return w;
}
enum class State : uint8_t { off, cycle, pinned, held, waiting, forced, gated, full, fault, refused };

inline const char *word(State s) {
  static const char *const words[] = {"off",    "cycle", "pinned", "held",  "waiting",
                                      "forced", "gated", "full",   "fault", "refused"};
  return words[static_cast<int>(s)];
}

// ESBZoneType of the client's zone (enumerator table 0x145e29730: 2 Zone_TrainningRoom, 5 Zone_BossChallenge; build
// 26123051, weather/ghidra/zone.md #6), read by sky_game.inc; kNoZone before a read or for a zone with no row.
constexpr uint8_t kZoneTraining = 2, kZoneBoss = 5, kNoZone = 255;

// The status line's sky= row, no newline. Adding 0.0 prints a negative zero as 0. h, le and ly carry what Lua turns
// with each 250 ms (the light moves about 0.02 degree, a SkyCreator's sky 0.025): coarser, they would move in visible
// steps (0.1 degree every 1.2 s, 0.15 every 1.5 s). zt: the client's zone type, - for kNoZone.
inline std::string line(State s, const Light &l, int n, int lit, bool seen, uint8_t zt = kNoZone) {
  char b[256], z[4] = "-";
  if (zt != kNoZone)
    std::snprintf(z, sizeof z, "%u", unsigned(zt));
  std::snprintf(b, sizeof b,
                "sky=%s h=%.4f el=%.1f le=%.3f ly=%.3f k=%.3f moon=%d amb=%.3f eve=%.3f ev=%.2f tint=%.2f,%.2f,%.2f "
                "n=%d lit=%d seen=%d zt=%s",
                word(s), l.hour + 0.0, l.el + 0.0, l.le + 0.0, l.ly + 0.0, l.k + 0.0, l.moon ? 1 : 0, l.amb + 0.0,
                l.eve + 0.0, l.ev + 0.0, l.tint[0] + 0.0, l.tint[1] + 0.0, l.tint[2] + 0.0, n, lit, seen ? 1 : 0, z);
  return b;
}

// The 23 floats a write puts in an element.
struct Values {
  float sun, color[3], sky, eve, eve_sub, fog[3], glow[3], bias, dir[3];
  float density, falloff, max_opacity, start, aerial, haze_fog; // The fog fields, drawn by the weather only.
  float sky_color[3];                                           // Drawn by the weather only.
  float gain[4];                                                // ColorGain, drawn by the weather only.
  bool gain_set;                                                // Its override bit.
};

} // namespace coop::sky

#include "world/daynight/weather_light.h" // After Values: the weather's factors on an element's values.

namespace coop::sky {

// Writes the light of the hour into every element of SB's env array from the originals it read there, so SB's own
// blend does the per-frame work. Memory is reached by address: the caller runs it under its own fault guard. SB's
// array changes only when a volume registers or leaves (Transient, no Interp; DESIGN section 4), so the caller runs a
// pass in the frame moved() says it changed.
class Sky {
public:
  // Lua's night twins for world (link/protocol.h's sky twin), at most kMaxTwins; n 0 clears them. Only a pass in
  // that world draws them: a pair of an older world never meets a new world's array.
  void twins(uintptr_t world, const Twin *list, int n) {
    twin_world_ = world;
    twin_settings_ = 0;
    twin_count_ = n < 0 ? 0 : n > kMaxTwins ? kMaxTwins : n;
    for (int i = 0; i < twin_count_; ++i)
      twins_[i] = list[i];
  }

  // overrides: the server's and the test's weather (glue/tick/weather_worker_shared.inc's copy), or null.
  State pass(uintptr_t world, uintptr_t settings, const Want &want, uint64_t utc_ms,
             const worldclock::Overrides *overrides = nullptr) {
    elements_ = sunlit_ = twinned_ = 0;
    wx_ = want.wx;
    if (want.mode != Mode::held)
      held_ = false;
    else if (!held_)
      held_ms_ = utc_ms; // Photo mode holds the weather with the hour.
    double hour = hour_at(utc_ms);
    if (want.mode == Mode::pinned)
      hour = want.minute / 60.0;
    else if (want.mode == Mode::held) {
      if (!held_) { // The hour drawn when the hold came: a pinned one (Night Operation, a test) stays, not the clock's.
        held_hour_ = last_ == Mode::pinned ? light_.hour : hour;
        held_ = true;
      }
      hour = held_hour_;
    }
    weather_ = want.wx ? worldclock::weather_at(want.region, want.mode == Mode::held ? held_ms_ : utc_ms, overrides)
                       : worldclock::Weather{};
    // A held sky draws no flash: a hold that starts inside a pulse never leaves the sky lit. Else the last bolt's and
    // the next one's moments, so the game thread runs a pass each frame through their pulses (flashing()).
    flash_lit_ = false;
    last_bolt_ms_ = next_bolt_ms_ = 0;
    if (want.mode == Mode::held)
      weather_.bolt = {};
    else if (want.wx) {
      if (weather_.bolt.n)
        last_bolt_ms_ = utc_ms - weather_.bolt.age_ms;
      if (weather_.kind == worldclock::Kind::storm)
        next_bolt_ms_ = next_bolt(want.region, utc_ms, overrides);
    }
    // A change of draw between two live wants (a hold released, a pinned minute set, changed or cleared). It waits in
    // pending_ for the first pass that reaches the element loop, even with no element (a hall's empty array), so a
    // change seen under SB's forced settings glides once they end. A new world, an off or a fault drop it (drop()).
    const bool was_live = last_ == Mode::cycle || last_ == Mode::pinned || last_ == Mode::held;
    if (was_live && (want.mode == Mode::cycle || want.mode == Mode::pinned) &&
        (last_ != want.mode || (want.mode == Mode::pinned && want.minute != last_minute_)))
      pending_ = true;
    last_ = want.mode;
    last_minute_ = want.minute;
    light_ = light_at(hour, want.hz, want.heading, want.dark);
    if (settings == 0 || world != world_ || settings != settings_) { // The old array died with its world.
      drop();
      world_ = world;
      settings_ = settings;
    }
    // Lua's pairs hold for the first WorldSettings a pass in their world finds. A pass with a world that finds none,
    // other ones or another world drops them: a load in place at the old addresses never draws an old night preset.
    // A pass with no world (an off) keeps them, as Lua sends a world's pairs once.
    if (world && twin_count_) {
      if (!twin_settings_)
        twin_settings_ = world == twin_world_ ? settings : 0;
      else if (world != twin_world_ || settings != twin_settings_)
        twin_count_ = 0;
    }
    if (gliding_ && (utc_ms < glide_ms_ || utc_ms - glide_ms_ >= kGlideMs))
      gliding_ = false; // Its time is up, or the PC clock went back: the target is written below.
    seen_ = settings && rd<uint8_t>(settings + kViewFlag) != 0 && rd<float>(settings + kViewSun) > 0;
    // What moved() compares with: the array as this pass found it, whatever the branch below.
    array_ = settings ? rd<uintptr_t>(settings + kArray) : 0;
    num_ = settings ? rd<int32_t>(settings + kNum) : 0;
    overlay_ = settings ? rd<int32_t>(settings + kOverlayNum) : 0;
    if (want.mode == Mode::off) { // Even under SB's forced settings: the array is ours to put back.
      restore();
      return State::off;
    }
    if (settings == 0)
      return State::waiting;
    if (rd<uint8_t>(settings + kForcedFlag) != 0 && rd<uint64_t>(settings + kForced) != 0) {
      if (gliding_) // No pass each frame while forced: the glide starts again from what the elements hold.
        gliding_ = false, pending_ = true;
      return State::forced; // SB draws its forced block, not the array: leave the array as it is.
    }
    if (rd<uint8_t>(settings + kGated) != 0) {
      restore();
      return State::gated;
    }
    const int32_t n = rd<int32_t>(settings + kNum);
    const uintptr_t array = rd<uintptr_t>(settings + kArray);
    if (n > kMaxElements) {
      restore();
      return State::full;
    }
    if (n < 0 || (n > 0 && array == 0)) {
      if (gliding_)
        gliding_ = false, pending_ = true;
      return State::waiting;
    }
    // A world no pass drew in yet (its first passes forced or waiting) has no light of ours to glide from: at once.
    const bool starting = pending_ && drew_;
    if (starting)
      gliding_ = true, glide_ms_ = utc_ms, start_ = drawn_;
    pending_ = false;
    const double s = gliding_ ? ramp(double(utc_ms - glide_ms_), 0, double(kGlideMs)) : 1;
    const Entry *old = cache_[cur_];
    Entry *next = cache_[cur_ ^ 1];
    for (int i = 0; i < n; ++i) {
      const uintptr_t e = array + static_cast<uintptr_t>(i) * kStride;
      Entry &c = next[i];
      const Entry *was = find(old, count_, i, rd<uint64_t>(e + kVolume), rd<uint64_t>(e + kData));
      const float now = rd<float>(e + kSun);
      if (was && (now == was->orig.sun || now == was->wrote_sun)) {
        c = *was;
        if (starting) // The glide starts from what the element holds; one read as new gets the new hour at once.
          c.from = take(e), c.glides = true;
      } else
        read(c, e); // New, or SB copied other values in: these are its originals now.
      const Twin *t = twin_of(world, c.volume);
      Values night;
      if (t) {
        night = take(static_cast<uintptr_t>(t->night) + kPreset);
        c.lit = true; // A covered element draws its twin too, and so gets its originals back at an off.
        ++twinned_;
      }
      write(c, e, s, t ? &night : nullptr);
      sunlit_ += c.lit;
    }
    flash_lit_ = wx_ && weather_.bolt.n && flash_at(weather_.bolt.age_ms) > 0 && n > 0;
    drawn_ = gliding_ ? mix_light(start_, light_, s) : light_; // Only a pass that gets here: start_ is a drawn light.
    drew_ = true;
    cur_ ^= 1;
    count_ = elements_ = n;
    holding_ = n > 0;
    return want.mode == Mode::cycle ? State::cycle : want.mode == Mode::pinned ? State::pinned : State::held;
  }

  // Every element of the current array this cache knows gets its originals back once, where it still holds the value
  // written last or its original; then nothing is held.
  void restore() {
    const int32_t n = settings_ ? rd<int32_t>(settings_ + kNum) : 0;
    const uintptr_t array = settings_ ? rd<uintptr_t>(settings_ + kArray) : 0;
    for (int i = 0; array && count_ && i < n && i < kMaxElements; ++i) {
      const uintptr_t e = array + static_cast<uintptr_t>(i) * kStride;
      const Entry *c = find(cache_[cur_], count_, i, rd<uint64_t>(e + kVolume), rd<uint64_t>(e + kData));
      const float now = c ? rd<float>(e + kSun) : 0;
      if (c && (now == c->orig.sun || now == c->wrote_sun))
        put(e, c->orig, *c);
    }
    drop();
  }

  bool holding() const { return holding_; }
  int elements() const { return elements_; }
  int sunlit() const { return sunlit_; }
  int twinned() const { return twinned_; } // The elements the last pass drew a night twin into.
  bool seen() const { return seen_; }
  const Light &light() const { return light_; } // A glide's target: the hold logic reads its hour.
  // From the pass that starts a glide until the one that reaches kGlideMs, or the first that stops before the elements.
  bool gliding() const { return gliding_; }
  // While a bolt's kFlashMs run at now (the last pass's bolt, or the one it saw coming next). Also until a pass has
  // drawn the unlit values back over a pulse. The game thread runs a pass each frame then, as during a glide.
  bool flashing(uint64_t now_ms) const {
    const auto in = [now_ms](uint64_t at) { return at && now_ms >= at && now_ms - at < kFlashMs; };
    return wx_ && !held_ && (flash_lit_ || in(last_bolt_ms_) || in(next_bolt_ms_));
  }
  const Light &drawn() const { return drawn_; } // The light the last live pass drew: a glide's mix, else light().
  uintptr_t settings() const { return settings_; } // The last pass's WorldSettings and world, 0 for none.
  uintptr_t world() const { return world_; }
  bool moved(uintptr_t array, int32_t n) const { return array != array_ || n != num_; }
  int overlay() const { return overlay_; }

private:
  struct Entry {
    uint64_t volume, data;
    Values orig, from; // The element's originals; what it held when a glide started.
    float wrote_sun;
    uint8_t bias_bits;
    bool lit, glides;
  };

  template <class T> static T rd(uintptr_t a) {
    T v;
    std::memcpy(&v, reinterpret_cast<const void *>(a), sizeof v);
    return v;
  }
  static void wr(uintptr_t a, double v) {
    const float f = static_cast<float>(v);
    std::memcpy(reinterpret_cast<void *>(a), &f, sizeof f);
  }
  static void wr3(uintptr_t a, const float v[3]) { std::memcpy(reinterpret_cast<void *>(a), v, 3 * sizeof(float)); }
  static void rd3(uintptr_t a, float v[3]) { std::memcpy(v, reinterpret_cast<const void *>(a), 3 * sizeof(float)); }

  // The entry of element i: where it was last pass, else anywhere (SB moved it), else none.
  static const Entry *find(const Entry *old, int n, int i, uint64_t volume, uint64_t data) {
    if (i < n && old[i].volume == volume && old[i].data == data)
      return &old[i];
    for (int k = 0; k < n; ++k)
      if (old[k].volume == volume && old[k].data == data)
        return &old[k];
    return nullptr;
  }

  // The moment of the region's next bolt after t in this window or the next (worldclock::bolt_at's rule: a storm of
  // kStormBolts or more at that moment), 0 for none.
  static uint64_t next_bolt(uint8_t region, uint64_t t, const worldclock::Overrides *o) {
    const int64_t now = static_cast<int64_t>(t) / worldclock::kBoltWindowMs;
    for (int64_t w = now; w <= now + 1; ++w) {
      uint32_t moment = 0;
      uint16_t metres = 0;
      if (!worldclock::window_bolt(w, region, moment, metres))
        continue;
      const uint64_t at = static_cast<uint64_t>(w * worldclock::kBoltWindowMs + moment);
      const worldclock::Value v = at > t ? worldclock::value_at(region, at, o) : worldclock::Value{};
      if (v.kind == worldclock::Kind::storm && v.amount >= worldclock::kStormBolts)
        return at;
    }
    return 0;
  }

  static Values take(uintptr_t e) {
    Values v;
    v.sun = rd<float>(e + kSun);
    rd3(e + kColor, v.color);
    v.sky = rd<float>(e + kSky);
    v.eve = rd<float>(e + kEve);
    v.eve_sub = rd<float>(e + kEveSub);
    rd3(e + kFog, v.fog);
    rd3(e + kGlow, v.glow);
    v.bias = rd<float>(e + kBias);
    rd3(e + kDir, v.dir);
    v.density = rd<float>(e + kFogDensity);
    v.falloff = rd<float>(e + kFogFalloff);
    v.max_opacity = rd<float>(e + kFogMaxOpacity);
    v.start = rd<float>(e + kFogStart);
    v.aerial = rd<float>(e + kAerialScale);
    v.haze_fog = rd<float>(e + kHazeFog);
    rd3(e + kSkyColor, v.sky_color);
    std::memcpy(v.gain, reinterpret_cast<const void *>(e + kGain), sizeof v.gain);
    v.gain_set = (rd<uint8_t>(e + kGainBits) & kGainBit) != 0;
    return v;
  }

  static void read(Entry &c, uintptr_t e) {
    c.volume = rd<uint64_t>(e + kVolume);
    c.data = rd<uint64_t>(e + kData);
    c.orig = take(e);
    c.wrote_sun = c.orig.sun;
    c.bias_bits = rd<uint8_t>(e + kBiasBits);
    c.lit = c.orig.sun > 0; // A covered element (cave, room) gets only the direction, which changes nothing there.
    c.glides = false;
  }

  // The twin of an element's volume in this pass's world, or null.
  const Twin *twin_of(uintptr_t world, uint64_t volume) const {
    for (int i = 0; world == twin_world_ && i < twin_count_; ++i)
      if (twins_[i].volume == volume)
        return &twins_[i];
    return nullptr;
  }

  // The hour's values for an element from its originals; with a night twin, its sun, colour, sky light, EVE's
  // lights, fog colour and inscattering moved toward the twin's by the night's share n (1 at full night, 0 by day).
  Values target(const Entry &c, const Values *night) const {
    const Light &l = light_;
    const Values &o = c.orig;
    Values v = o; // The fog fields keep the originals unless the weather draws them.
    // 0 culls the light (FUN_1430FA210): no sunlight through the ground at night.
    v.sun = static_cast<float>(o.sun * l.k);
    for (int i = 0; i < 3; ++i) {
      v.color[i] = o.color[i] * l.tint[i];
      v.fog[i] = static_cast<float>(o.fog[i] * l.fog);
      v.glow[i] = static_cast<float>(o.glow[i] * l.glow);
      v.dir[i] = l.dir[i];
    }
    v.sky = static_cast<float>(o.sky * l.amb);
    v.eve = static_cast<float>(o.eve * l.eve);
    v.eve_sub = static_cast<float>(o.eve_sub * l.eve);
    v.bias = static_cast<float>(o.bias + l.ev);
    if (night) {
      const double n = 1 - ramp(l.el, -12, 6);
      const auto to = [n](float &x, float y) { x = static_cast<float>(x + (y - x) * n); };
      to(v.sun, night->sun), to(v.sky, night->sky), to(v.eve, night->eve), to(v.eve_sub, night->eve_sub);
      for (int i = 0; i < 3; ++i)
        to(v.color[i], night->color[i]), to(v.fog[i], night->fog[i]), to(v.glow[i], night->glow[i]);
    }
    if (wx_ && o.sun > 0) // Not into a covered element that draws a twin: no rain fog in a cave.
      weather_light(v, weather_);
    return v;
  }

  // The direction always; the rest only into a sunlit element, the exposure bias only where its override bit is set.
  static void put(uintptr_t e, const Values &v, const Entry &c) {
    wr3(e + kDir, v.dir);
    if (!c.lit)
      return;
    wr(e + kSun, v.sun);
    wr3(e + kColor, v.color);
    wr(e + kSky, v.sky);
    wr(e + kEve, v.eve);
    wr(e + kEveSub, v.eve_sub);
    wr3(e + kFog, v.fog);
    wr3(e + kGlow, v.glow);
    if (c.bias_bits & kBiasBit)
      wr(e + kBias, v.bias);
    wr(e + kFogDensity, v.density);
    wr(e + kFogFalloff, v.falloff);
    wr(e + kFogMaxOpacity, v.max_opacity);
    wr(e + kFogStart, v.start);
    wr(e + kAerialScale, v.aerial);
    wr(e + kHazeFog, v.haze_fog);
    wr3(e + kSkyColor, v.sky_color);
    std::memcpy(reinterpret_cast<void *>(e + kGain), v.gain, sizeof v.gain);
    const uint8_t bits = rd<uint8_t>(e + kGainBits); // The byte's other override bits stay SB's.
    const uint8_t want = static_cast<uint8_t>(v.gain_set ? bits | kGainBit : bits & ~kGainBit);
    if (want != bits)
      std::memcpy(reinterpret_cast<void *>(e + kGainBits), &want, 1); // One byte: wr() writes a float.
  }

  // The hour's values, or during a glide each field's blend at s from what the element held when it started.
  void write(Entry &c, uintptr_t e, double s, const Values *night) const {
    Values v = target(c, night);
    if (gliding_ && c.glides) {
      const Values &f = c.from;
      const auto mix = [s](float &to, float from) { to = static_cast<float>(from + (to - from) * s); };
      mix(v.sun, f.sun), mix(v.sky, f.sky), mix(v.eve, f.eve), mix(v.eve_sub, f.eve_sub), mix(v.bias, f.bias);
      mix(v.density, f.density), mix(v.falloff, f.falloff), mix(v.max_opacity, f.max_opacity), mix(v.start, f.start);
      mix(v.aerial, f.aerial), mix(v.haze_fog, f.haze_fog);
      for (int i = 0; i < 3; ++i)
        mix(v.color[i], f.color[i]), mix(v.fog[i], f.fog[i]), mix(v.glow[i], f.glow[i]),
            mix(v.sky_color[i], f.sky_color[i]), mix(v.gain[i], f.gain[i]);
      glide_dir(f.dir, v.dir, s, v.dir);
    }
    put(e, v, c);
    if (c.lit)
      c.wrote_sun = v.sun;
  }

  void drop() {
    count_ = 0;
    holding_ = gliding_ = pending_ = drew_ = false;
  }

  Entry cache_[2][kMaxElements]; // Last pass's entries and this pass's, swapped each pass: no heap.
  int cur_ = 0, count_ = 0, elements_ = 0, sunlit_ = 0, twinned_ = 0;
  Twin twins_[kMaxTwins] = {}; // Lua's pairs for twin_world_.
  int twin_count_ = 0;
  uintptr_t twin_world_ = 0;
  uintptr_t twin_settings_ = 0; // The WorldSettings the pairs hold for, 0 before a pass in twin_world_ found one.
  uintptr_t world_ = 0, settings_ = 0, array_ = 0;
  int32_t num_ = 0, overlay_ = 0;
  Light light_{}, start_{}, drawn_{}; // start_: the light drawn when the running glide started.
  Mode last_ = Mode::off; // The last pass's mode and pinned minute: light_ holds the hour it drew.
  uint16_t last_minute_ = 0;
  double held_hour_ = 0;
  uint64_t held_ms_ = 0; // The UTC ms the running hold started: the weather it draws.
  worldclock::Weather weather_{}; // The weather of this pass's region and time, drawn when the ask has wx.
  bool wx_ = false;
  bool flash_lit_ = false;                     // This pass drew a pulse's lit values into the elements.
  uint64_t last_bolt_ms_ = 0, next_bolt_ms_ = 0; // The UTC ms of the last bolt and of the next one seen, 0 for none.
  uint64_t glide_ms_ = 0; // The UTC ms the running glide started.
  bool held_ = false, holding_ = false, seen_ = false, gliding_ = false, pending_ = false;
  bool drew_ = false; // A pass of this world and WorldSettings reached the elements: drawn_ is a light of this world.
};

} // namespace coop::sky
