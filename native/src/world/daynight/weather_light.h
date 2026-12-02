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

inline void weather_light(Values &v, const worldclock::Weather &w) {
  if (w.kind != worldclock::Kind::rain || !(w.amount > 0))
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
}

} // namespace coop::sky
