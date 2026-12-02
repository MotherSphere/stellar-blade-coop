// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The weather's factors on one env element's values (world/daynight/sky.h's Values), free of Windows, tested through
// tests/native/world/daynight/sky_test.cpp. sky.h includes it right after Values; Sky::target() calls it on each
// element's hour values when the ask has wx. Each later stage grows this one function.
#pragma once

#include <cmath>

#include "game/worldclock.h"

namespace coop::sky {

// A written value stays finite and non-negative.
inline float wx_clean(double x) { return std::isfinite(x) && x > 0 ? static_cast<float>(x) : 0.0f; }

// A bolt's flash at age ms after it (DESIGN-A 4.2, to tune in game): two 40 ms pulses, at 0 and at 80 ms, so one bolt
// gives 2 flashes and the calendar's one bolt per 10 s window at most keeps them under 3 a second (WCAG 2.3.1).
constexpr uint32_t kFlashMs = 120;
inline double flash_at(uint32_t age_ms) { return age_ms < 40 || (age_ms >= 80 && age_ms < kFlashMs) ? 1 : 0; }

inline void weather_light(Values &v, const worldclock::Weather &w) {
  using worldclock::Kind;
  const double a = !(w.amount > 0) ? 0.0 : w.amount > 1 ? 1.0 : w.amount;
  const double m = !(w.mist > 0) ? 0.0 : w.mist > 1 ? 1.0 : w.mist;
  const bool storm = w.kind == Kind::storm;
  const bool wet = (w.kind == Kind::rain || storm) && a > 0, snow = w.kind == Kind::snow && a > 0;
  const bool sand = w.kind == Kind::sand && a > 0, toxic = w.kind == Kind::toxic && a > 0;
  // DESIGN-A 4.1, values to tune in game. Each kind and the mist add their part to one density factor.
  double density = 1;
  if (wet) {
    // The sun and directional inscattering lose 60 %, the sky light 25 %, the fog colour goes half way to grey, the
    // density gets 2.5 times, the max opacity goes 30 % of the way to 1.
    static const float grey[3] = {0.50f, 0.55f, 0.60f};
    v.sun = wx_clean(v.sun * (1 - 0.6 * a));
    v.sky = wx_clean(v.sky * (1 - 0.25 * a));
    for (int i = 0; i < 3; ++i) {
      v.glow[i] = wx_clean(v.glow[i] * (1 - 0.6 * a));
      v.fog[i] = wx_clean(v.fog[i] + (grey[i] - v.fog[i]) * 0.5 * a);
    }
    density += 1.5 * a;
    const float opacity = wx_clean(v.max_opacity + (1 - v.max_opacity) * 0.3 * a);
    v.max_opacity = opacity > 1 ? 1.0f : opacity; // No clamp in SB's fog copy (env.md, stage 3 build read).
  }
  if (snow) {
    // The sky light gets 10 % more, the sun colour goes cold, the fog colour goes all the way to a pale blue, the
    // density doubles.
    static const float sun[3] = {0.90f, 0.95f, 1.05f}, pale[3] = {0.80f, 0.85f, 0.95f};
    v.sky = wx_clean(v.sky * (1 + 0.1 * a));
    for (int i = 0; i < 3; ++i) {
      v.color[i] = wx_clean(v.color[i] * (1 + (sun[i] - 1) * a));
      v.fog[i] = wx_clean(v.fog[i] + (pale[i] - v.fog[i]) * a);
    }
    density += a;
  }
  if (sand) {
    // The fog colour goes all the way to SB's desert fog, the density gets 5 times, the max opacity goes to 1, the
    // aerial perspective distance scale doubles.
    static const float desert[3] = {0.458f, 0.609f, 0.124f};
    for (int i = 0; i < 3; ++i)
      v.fog[i] = wx_clean(v.fog[i] + (desert[i] - v.fog[i]) * a);
    density += 4 * a;
    const float opacity = wx_clean(v.max_opacity + (1 - v.max_opacity) * a);
    v.max_opacity = opacity > 1 ? 1.0f : opacity;
    v.aerial = wx_clean(v.aerial * (1 + a));
  }
  if (toxic) {
    // Matrix 11's green: the directional inscattering and the sky light colour go all the way to its values, the
    // density gets 3 times.
    static const float glow[3] = {0.542f, 0.833f, 0.704f}, sky[3] = {0.483f, 0.552f, 0.348f};
    for (int i = 0; i < 3; ++i) {
      v.glow[i] = wx_clean(v.glow[i] + (glow[i] - v.glow[i]) * a);
      v.sky_color[i] = wx_clean(v.sky_color[i] + (sky[i] - v.sky_color[i]) * a);
    }
    density += 2 * a;
    // Altess Levoire's colour gain: from the element's own gain where it overrides it, else from 1; W kept.
    static const float gain[3] = {0.73f, 1.05f, 0.76f};
    for (int i = 0; i < 3; ++i) {
      const double from = v.gain_set ? v.gain[i] : 1.0;
      v.gain[i] = wx_clean(from + (gain[i] - from) * a);
    }
    if (!v.gain_set)
      v.gain[3] = 1;
    v.gain_set = true;
  }
  if (m > 0) { // The dawn mist: density times 4, falloff times 3, the colour kept.
    density += 3 * m;
    v.falloff = wx_clean(v.falloff * (1 + 2 * m));
  }
  if (wet || snow || sand || toxic || m > 0)
    v.density = wx_clean(v.density * density);
  // A storm is rain at its amount (its peak is 1.0) plus the flash of its last bolt on sun and sky light.
  const double f = storm && a > 0 && w.bolt.n ? flash_at(w.bolt.age_ms) : 0;
  if (f > 0) {
    v.sun = wx_clean(v.sun * (1 + 3 * f));
    v.sky = wx_clean(v.sky * (1 + 3 * f));
  }
}

} // namespace coop::sky
