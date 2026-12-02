// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Frame time from the spacing of native ticks, free of Windows, tested by tests/native/game/frametime_test.cpp: the
// last 4096 spacings in a ring and their percentiles. glue/tick.cpp adds one each frame; the native tick line and the
// weather bench (world/weather/weather_worker.inc) read p50, p95 and p99. No heap.
#pragma once

#include <algorithm>
#include <cstdint>
#include <cstring>

namespace coop {

struct FrameTimes {
  static constexpr int kSize = 4096;
  void add(uint32_t us) {
    ring_[next_] = us;
    next_ = (next_ + 1) % kSize;
    if (n_ < kSize)
      ++n_;
  }
  // The p-th percentile (0 to 100) of what the ring holds, nearest rank; 0 when empty.
  uint32_t pct(int p) const {
    if (n_ == 0)
      return 0;
    p = p < 0 ? 0 : p > 100 ? 100 : p;
    uint32_t copy[kSize]; // 16 KB of stack: the worker thread calls it.
    std::memcpy(copy, ring_, sizeof(uint32_t) * n_); // The ring's first n_ slots hold every sample until it wraps.
    const int k = p == 0 ? 0 : (p * n_ + 99) / 100 - 1;
    std::nth_element(copy, copy + k, copy + n_);
    return copy[k];
  }
  int size() const { return n_; }
  void clear() { n_ = next_ = 0; }

private:
  uint32_t ring_[kSize] = {};
  int n_ = 0, next_ = 0;
};

} // namespace coop
