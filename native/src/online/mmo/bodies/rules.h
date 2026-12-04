// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// When a realm body hides, gets a name tag or is heard (DESIGN 10.7, 10.8, 10.10). Every body hides during her
// cutscene, her photo mode and in an SB solo area. A stranger hides while she is in her own cutscene (state bit 1) and
// while she is inside an interior (bit 7) that the viewer is not in. A stranger in photo mode or a menu (bits 2, 5)
// stays drawn. A tag only under 30 m from her camera. The audible set: the nearest 8 full bodies within 30 m that are
// not hidden, none while every body hides or the bench's sounds off mutes them (bench.h). Pure:
// tests/native/online/mmo/bodies/rules_test.cpp checks it.
#pragma once

#include "online/mmo/bodies/table.h" // BodySlot

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

constexpr float kNearCm = 3000; // Tags and sounds.
constexpr uint16_t kStateCutscene = 0x02, kStateInterior = 0x80;
constexpr size_t kAudible = 8;

// One drawn body, as the game part keeps it.
struct Body {
  uint64_t actor = 0;
  uint8_t slot = 0;
  uint8_t tier = 0; // 1 full, 2 simple.
  float loc[3] = {0, 0, 0};
  bool hidden = false;
};
// Her side: her cutscene (the theater), her photo mode, an SB solo area, whether she is inside an interior, her
// camera's place. muted: the bench's sounds off, no body heard.
struct View {
  bool cutscene = false, photo = false, solo = false, inside = false, muted = false;
  float cam[3] = {0, 0, 0};
};

inline bool all_hidden(const View &v) { return v.cutscene || v.photo || v.solo; }
inline bool hidden(const BodySlot &b, const View &v) {
  return all_hidden(v) || (b.state & kStateCutscene) || ((b.state & kStateInterior) && !v.inside);
}
inline bool tagged(float dist_cm) { return dist_cm < kNearCm; }

// The audible bodies' actors into out, nearest first; returns how many.
inline size_t audible(const Body *bodies, size_t n, const View &v, std::array<uint64_t, kAudible> &out) {
  if (all_hidden(v) || v.muted)
    return 0;
  std::array<float, kAudible> d2{};
  size_t k = 0;
  for (size_t i = 0; i < n; ++i) {
    const Body &b = bodies[i];
    if (b.hidden || b.tier != 1 || !b.actor)
      continue;
    const float dx = b.loc[0] - v.cam[0], dy = b.loc[1] - v.cam[1], dz = b.loc[2] - v.cam[2];
    const float d = dx * dx + dy * dy + dz * dz;
    if (d >= kNearCm * kNearCm)
      continue;
    size_t at = k < kAudible ? k++ : kAudible;
    if (at == kAudible) { // Full: in only when nearer than the farthest kept.
      if (d >= d2[kAudible - 1])
        continue;
      at = kAudible - 1;
    }
    for (; at > 0 && d2[at - 1] > d; --at) // Insertion: kept sorted, nearest first.
      d2[at] = d2[at - 1], out[at] = out[at - 1];
    d2[at] = d, out[at] = b.actor;
  }
  return k;
}

} // namespace coop::mmo::bodies
