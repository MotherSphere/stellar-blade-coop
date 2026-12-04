// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// A realm body's root place (DESIGN 10.5): the last 4 samples of its slot, each stamped arrival - 4 x age on the game
// thread's clock, drawn D late. Between two samples a linear blend, the yaw on the short arc; past the last one the
// velocity carries it up to 300 ms, then it holds. A snap (no blend, a teleport) when the drawn root is more than 2 m
// from the target or the two samples around it are more than 10 m apart (a warp). D is 100 ms plus the measured jitter,
// at most 250 ms. A far body (the simple tier, DESIGN 10.4) is drawn 500 ms late between its 2 Hz samples; its speed
// comes from its two newest places, as one of the locomotion blend space's buckets. Its own buffer, not game/pilot.h's
// Track: Track's constants (150 ms, 3 m) are fixed in shared game/.
// Pure: tests/native/online/mmo/bodies/smooth_test.cpp checks it.
#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

constexpr uint64_t kExtrapolateUs = 300'000;
constexpr double kSnapCm = 200, kWarpCm = 1000;
constexpr uint32_t kDelayBaseUs = 100'000, kDelayMaxUs = 250'000, kFarDelayUs = 500'000;

struct Sample {
  uint64_t stamp_us = 0;
  int32_t x = 0, y = 0, z = 0;
  uint16_t yaw = 0; // Degrees / 360 * 65536.
  int16_t vx = 0, vy = 0, vz = 0;
};
struct Sampled {
  int32_t x = 0, y = 0, z = 0;
  uint16_t yaw = 0;
  bool snap = false;
};

class Samples {
public:
  // A sample not newer than the newest is left out (the table repeats a slot each frame).
  void push(const Sample &s) {
    if (n_ && s.stamp_us <= s_[n_ - 1].stamp_us)
      return;
    if (n_ == s_.size()) {
      std::move(s_.begin() + 1, s_.end(), s_.begin());
      --n_;
    }
    s_[n_++] = s;
  }
  void clear() { n_ = 0; }
  size_t size() const { return n_; }
  const Sample &operator[](size_t i) const { return s_[i]; } // Oldest first.

private:
  std::array<Sample, 4> s_{};
  size_t n_ = 0;
};

inline uint32_t draw_delay_us(uint32_t jitter_us) {
  return uint32_t(std::min<uint64_t>(uint64_t(kDelayBaseUs) + jitter_us, kDelayMaxUs));
}

namespace smooth_detail {
inline double apart(double ax, double ay, double az, double bx, double by, double bz) {
  return std::sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by) + (az - bz) * (az - bz));
}
inline int32_t mix(int32_t a, int32_t b, double f) { return int32_t(std::lround(a + (double(b) - a) * f)); }
} // namespace smooth_detail

// The simple tier's speeds in cm/s (IdleRun_BS_Peaceful's Speed axis): the nearest of 0, 150, 300, 500, 700.
inline float speed_bucket(float cm_s) {
  constexpr float kBuckets[] = {0, 150, 300, 500, 700};
  float best = 0;
  for (float b : kBuckets)
    if (std::fabs(cm_s - b) <= std::fabs(cm_s - best))
      best = b; // A tie goes up: 75 is 150.
  return best;
}
// A far body's speed bucket from its two newest samples on the ground plane (far entries carry no velocity); 0 with
// fewer than two (push keeps the stamps rising: no division by zero).
inline float far_speed(const Samples &s) {
  if (s.size() < 2)
    return 0;
  const Sample &p = s[s.size() - 2], &q = s[s.size() - 1];
  const double dx = double(q.x) - p.x, dy = double(q.y) - p.y;
  return speed_bucket(float(std::sqrt(dx * dx + dy * dy) * 1e6 / double(q.stamp_us - p.stamp_us)));
}

// The root at t_us (now - D). drawn: the root as last drawn; its snap is ignored.
inline Sampled draw_at(const Samples &s, const Sampled &drawn, uint64_t t_us) {
  using namespace smooth_detail;
  Sampled out = drawn;
  out.snap = false;
  if (!s.size())
    return out;
  bool warp = false;
  if (t_us <= s[0].stamp_us) { // Before the oldest: its place.
    out.x = s[0].x, out.y = s[0].y, out.z = s[0].z, out.yaw = s[0].yaw;
  } else if (t_us >= s[s.size() - 1].stamp_us) { // Past the newest: its velocity, up to 300 ms.
    const Sample &l = s[s.size() - 1];
    const double dt = double(std::min<uint64_t>(t_us - l.stamp_us, kExtrapolateUs)) / 1e6;
    out.x = int32_t(std::lround(l.x + l.vx * dt)), out.y = int32_t(std::lround(l.y + l.vy * dt));
    out.z = int32_t(std::lround(l.z + l.vz * dt)), out.yaw = l.yaw;
  } else {
    size_t b = 1;
    while (s[b].stamp_us < t_us)
      ++b;
    const Sample &p = s[b - 1], &q = s[b];
    warp = apart(p.x, p.y, p.z, q.x, q.y, q.z) > kWarpCm;
    const double f = warp ? 1.0 : double(t_us - p.stamp_us) / double(q.stamp_us - p.stamp_us);
    out.x = mix(p.x, q.x, f), out.y = mix(p.y, q.y, f), out.z = mix(p.z, q.z, f);
    out.yaw = uint16_t(p.yaw + int32_t(std::lround(int16_t(uint16_t(q.yaw - p.yaw)) * f)));
  }
  out.snap = warp || apart(out.x, out.y, out.z, drawn.x, drawn.y, drawn.z) > kSnapCm;
  return out;
}

} // namespace coop::mmo::bodies
