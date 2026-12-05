// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/smooth.h: a blend between two samples, 300 ms of velocity then a hold, a snap past 2 m from the
// drawn root, a warp past 10 m between samples, the yaw's short arc, the draw delay capped at 250 ms; a far body's
// speed from its two newest samples, as one of the simple tier's buckets.
#include "online/mmo/bodies/smooth.h"

#include <cassert>
#include <cstdio>
#include <cstdlib>

using namespace coop::mmo::bodies;

namespace {
Sample at(uint64_t us, int32_t x, uint16_t yaw = 0, int16_t vx = 0) {
  Sample s;
  s.stamp_us = us, s.x = x, s.yaw = yaw, s.vx = vx;
  return s;
}
Sampled drawn_at(int32_t x) {
  Sampled d;
  d.x = x;
  return d;
}
} // namespace

int main() {
  { // blend_between_samples
    Samples s;
    s.push(at(1'000'000, 0));
    s.push(at(1'100'000, 100));
    s.push(at(1'050'000, 999)); // Older than the newest: left out.
    assert(s.size() == 2);
    const Sampled d = draw_at(s, drawn_at(40), 1'050'000);
    assert(d.x == 50 && !d.snap);
  }
  { // extrapolate_cap_300ms
    Samples s;
    s.push(at(1'000'000, 0, 0, 100)); // 100 cm/s.
    assert(draw_at(s, drawn_at(0), 1'200'000).x == 20);
    assert(draw_at(s, drawn_at(0), 1'300'000).x == 30);
    assert(draw_at(s, drawn_at(0), 3'000'000).x == 30); // Held after 300 ms.
  }
  { // snap_at_2m
    Samples s;
    s.push(at(1'000'000, 500));
    assert(!draw_at(s, drawn_at(301), 1'000'000).snap); // 199 cm.
    assert(draw_at(s, drawn_at(299), 1'000'000).snap);  // 201 cm.
  }
  { // warp_at_10m
    Samples s;
    s.push(at(1'000'000, 0));
    s.push(at(1'100'000, 1001));
    const Sampled d = draw_at(s, drawn_at(0), 1'010'000);
    assert(d.snap && d.x == 1001); // No blend: straight to the newer sample.
    Samples t;
    t.push(at(1'000'000, 0));
    t.push(at(1'100'000, 999));
    const Sampled e = draw_at(t, drawn_at(0), 1'010'000);
    assert(!e.snap && e.x == 100);
  }
  { // yaw_short_arc: 350 to 10 degrees passes 0
    const uint16_t y350 = uint16_t(350.0 / 360 * 65536), y10 = uint16_t(10.0 / 360 * 65536);
    Samples s;
    s.push(at(1'000'000, 0, y350));
    s.push(at(1'100'000, 0, y10));
    const Sampled d = draw_at(s, drawn_at(0), 1'050'000);
    assert(d.yaw < 200 || d.yaw > 65536 - 200); // About 0, never 180.
  }
  { // delay_capped_250ms
    assert(draw_delay_us(0) == 100'000);
    assert(draw_delay_us(40'000) == 140'000);
    assert(draw_delay_us(400'000) == 250'000);
    assert(draw_delay_us(0xffffffffu) == 250'000);
  }
  { // far_speed_from_two_positions: 150 cm in 500 ms is 300 cm/s; one sample or none is 0; the height is left out.
    Samples s;
    assert(far_speed(s) == 0);
    s.push(at(1'000'000, 0));
    assert(far_speed(s) == 0);
    Sample q = at(1'500'000, 150);
    q.z = 400; // A stair: no speed from the height.
    s.push(q);
    assert(far_speed(s) == 300);
    s.push(at(2'000'000, 150)); // Stood still since: idle.
    assert(far_speed(s) == 0);
  }
  { // speed_bucket: the nearest of 0, 150, 300, 500, 700; past 700 stays 700.
    assert(speed_bucket(0) == 0 && speed_bucket(74) == 0 && speed_bucket(75) == 150);
    assert(speed_bucket(224) == 150 && speed_bucket(225) == 300 && speed_bucket(399) == 300);
    assert(speed_bucket(400) == 500 && speed_bucket(599) == 500 && speed_bucket(600) == 700);
    assert(speed_bucket(5000) == 700);
  }
  { // speed bucket only on change: the samples of a jog at 280 to 320 cm/s give one bucket, so the blend space input
    // the game part writes on a change of the value is written once.
    Samples s;
    float set = -1;
    int writes = 0;
    uint64_t t = 1'000'000;
    int32_t x = 0;
    for (int i = 0; i < 8; ++i) {
      s.push(at(t, x));
      const float v = far_speed(s);
      if (s.size() > 1 && v != set)
        set = v, ++writes;
      t += 500'000, x += i % 2 ? 140 : 160;
    }
    assert(set == 300 && writes == 1);
  }
  assert(kFarDelayUs == 500'000); // far_draw_delay: far bodies are drawn 500 ms late (DESIGN 10.5).
  std::puts("online/mmo/bodies smooth_test ok");
}
