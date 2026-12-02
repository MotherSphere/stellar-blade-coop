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
  const bool storm = w.kind == worldclock::Kind::storm;
  if ((w.kind != worldclock::Kind::rain && !storm) || !(w.amount > 0))
    return;
  // DESIGN-A 4.1, values to tune in game: the sun and directional inscattering lose 60 %, the sky light 25 %, the fog
  // colour goes half way to grey, the density gets 2.5 times, the max opacity goes 30 % of the way to 1.
  const double a = w.amount > 1 ? 1.0 : w.amount;
  static const float grey[3] = {0.50f, 0.55f, 0.60f};
  v.sun = wx_clean(v.sun * (1 - 0.6 * a));
  v.sky = wx_clean(v.sky * (1 - 0.25 * a));
  for (int i = 0; i < 3; ++i) {
    v.glow[i] = wx_clean(v.glow[i] * (1 - 0.6 * a));
    v.fog[i] = wx_clean(v.fog[i] + (grey[i] - v.fog[i]) * 0.5 * a);
  }
  v.density = wx_clean(v.density * (1 + 1.5 * a));
  const float opacity = wx_clean(v.max_opacity + (1 - v.max_opacity) * 0.3 * a);
  v.max_opacity = opacity > 1 ? 1.0f : opacity; // No clamp in SB's fog copy (env.md, stage 3 build read).
  // A storm is rain at its amount (its peak is 1.0) plus the flash of its last bolt on sun and sky light.
  const double f = storm && w.bolt.n ? flash_at(w.bolt.age_ms) : 0;
  v.sun = wx_clean(v.sun * (1 + 3 * f));
  v.sky = wx_clean(v.sky * (1 + 3 * f));
}

} // namespace coop::sky
