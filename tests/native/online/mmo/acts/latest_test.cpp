// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/acts/latest.h: a reader never sees half a write while a writer thread publishes. An odd counter and a
// block never written are refused. The velocity comes from samples at least 100 ms apart.
#include "online/mmo/acts/latest.h"

#include <cassert>
#include <cstdio>
#include <thread>

using namespace coop::mmo::acts;

int main() {
  { // reader_never_sees_half_write
    Latest l;
    std::atomic<bool> done{false};
    std::thread writer([&] {
      for (int32_t i = 1; i <= 200000; ++i) {
        LatestValue v;
        v.x = v.y = v.z = i;
        v.act_seen_us = uint64_t(i);
        publish(l, v);
      }
      done = true;
    });
    uint64_t seen = 0;
    for (int n = 0; n < 1000000 || !done; ++n) {
      LatestValue v;
      if (read(l, v)) {
        assert(v.x == v.y && v.y == v.z && uint64_t(v.x) == v.act_seen_us);
        ++seen;
      }
    }
    writer.join();
    LatestValue last;
    assert(read(l, last) && last.x == 200000 && seen > 0);
  }
  { // none_before_the_first: a block never written gives no read (the mirror never stands at 0, 0, 0).
    Latest l;
    LatestValue out;
    out.x = 3;
    assert(!read(l, out) && out.x == 3);
  }
  { // odd_seq_refused
    Latest l;
    LatestValue v, out;
    v.x = 7;
    publish(l, v);
    l.seq.store(l.seq.load() + 1);
    out.x = 3;
    assert(!read(l, out) && out.x == 3);
    l.seq.store(l.seq.load() + 1);
    assert(read(l, out) && out.x == 7);
  }
  { // velocity_from_samples
    Motion m;
    m.sample(1'000'000, 0, 0, 0);
    assert(m.vx == 0);
    m.sample(1'050'000, 500, 0, 0); // 50 ms: too close, kept.
    assert(m.vx == 0);
    m.sample(1'200'000, 100, -200, 40000); // 200 ms after the first: 500 cm/s, -1000 cm/s, clamped up.
    assert(m.vx == 500 && m.vy == -1000 && m.vz == 32767);
    m.sample(9'000'000, 0, 0, 0); // A long gap: no speed.
    assert(m.vx == 0 && m.vy == 0 && m.vz == 0);
  }
  std::puts("mmo_latest_test ok");
}
