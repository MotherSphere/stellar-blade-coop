// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The weather's factors on one env element's values (world/daynight/sky.h's Values), free of Windows, tested through
// tests/native/world/daynight/sky_test.cpp. sky.h includes it right after Values; Sky::target() calls it on each
// element's hour values when the ask has wx. Stage 1 changes nothing: each later stage grows this one function.
#pragma once

#include "game/worldclock.h"

namespace coop::sky {

inline void weather_light(Values &, const worldclock::Weather &) {}

} // namespace coop::sky
