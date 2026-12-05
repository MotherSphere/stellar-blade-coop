// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/bench.h: the bench's n bodies from slot 192 on, nothing below it; one ring of the ring setting's
// radius around her, evenly spaced; acts a second per body, none at 0; the settings' words and bench off's reset.
#include "online/mmo/bodies/bench.h"

#include <cassert>
#include <cmath>
#include <cstdio>
#include <memory>

using namespace coop::mmo::bodies;

namespace {
struct Pass { // One worker pass's slots and ids, on the heap (256 slots).
  Slots slots{};
  Ids ids{};
};
coop::mmo::acts::LatestValue her() {
  coop::mmo::acts::LatestValue v;
  v.x = 1000, v.y = -2000, v.z = 300, v.yaw = 16384;
  return v;
}
const std::array<uint8_t, 24> kOutfit{1};
} // namespace

int main() {
  { // n_slots_from_192
    BenchSettings s;
    s.on = true, s.n = 10;
    Bench bench;
    auto p = std::make_unique<Pass>();
    bench.fill(s, her(), kOutfit, 1'000'000, p->slots, p->ids);
    for (size_t i = 0; i < kSlots; ++i) {
      const bool in = i >= kBenchFirst && i < kBenchFirst + 10;
      assert((p->slots[i].tier == 1) == in && (p->ids[i] != 0) == in);
      if (in)
        assert(p->ids[i] == kBenchId + (i - kBenchFirst) && p->slots[i].outfit == kOutfit && !p->slots[i].look);
    }
    s.n = 64, s.kind = BenchKind::mix, s.look = kBenchLookMix;
    p = std::make_unique<Pass>();
    bench.fill(s, her(), kOutfit, 1'000'000, p->slots, p->ids);
    assert(p->slots[kBenchFirst - 1].tier == 0 && p->slots[255].tier == 2 && p->slots[254].tier == 1);
    assert(p->slots[kBenchFirst + 3].look == 3 && p->slots[kBenchFirst + 19].look == 0);
    s.kind = BenchKind::simple, s.n = 0;
    p = std::make_unique<Pass>();
    bench.fill(s, her(), kOutfit, 1'000'000, p->slots, p->ids);
    for (size_t i = 0; i < kSlots; ++i)
      assert(!p->slots[i].tier && !p->ids[i]);
  }
  { // rings_spaced: radius ring m around her, neighbours 2 R sin(pi / n) apart, her z and yaw.
    BenchSettings s;
    s.on = true, s.n = 8, s.ring_m = 40;
    Bench bench;
    auto p = std::make_unique<Pass>();
    const auto h = her();
    bench.fill(s, h, kOutfit, 1'000'000, p->slots, p->ids);
    const double gap = 2 * 4000 * std::sin(3.14159265358979323846 / 8);
    for (size_t j = 0; j < 8; ++j) {
      const BodySlot &a = p->slots[kBenchFirst + j], &b = p->slots[kBenchFirst + (j + 1) % 8];
      assert(std::fabs(std::hypot(a.x - h.x, a.y - h.y) - 4000) <= 1);
      assert(std::fabs(std::hypot(a.x - b.x, a.y - b.y) - gap) <= 2);
      assert(a.z == h.z && a.yaw == h.yaw && a.stamp_us == 1'000'000);
    }
    s.ring_m = 5; // The default ring: 5 m.
    bench.fill(s, h, kOutfit, 1'000'000, p->slots, p->ids);
    assert(std::fabs(std::hypot(p->slots[kBenchFirst].x - h.x, p->slots[kBenchFirst].y - h.y) - 500) <= 1);
  }
  { // acts_rate: 3 a second gives each body 3 new records in a second of 50 ms passes, with clip ids; 0 gives none.
    BenchSettings s;
    s.on = true, s.n = 4, s.acts = 3;
    Bench bench;
    auto p = std::make_unique<Pass>();
    uint8_t first[4] = {};
    for (uint64_t t = 0; t < 1'000'000; t += 50'000) {
      bench.fill(s, her(), kOutfit, 1'000'000 + t, p->slots, p->ids);
      if (!t)
        for (size_t j = 0; j < 4; ++j)
          first[j] = p->slots[kBenchFirst + j].act.aseq;
    }
    for (size_t j = 0; j < 4; ++j) {
      const BodySlot &b = p->slots[kBenchFirst + j];
      assert(uint8_t(b.act.aseq - first[j]) == 3 && b.act.action >= kFirstClip);
      assert(b.act_arrival_us > 1'000'000 && b.act_arrival_us <= 2'000'000 && b.act.ago_ms == 0);
    }
    // A run started again after 60 s with no pass (bench off, then on): still 3 a second, no catch-up burst.
    for (size_t j = 0; j < 4; ++j)
      first[j] = p->slots[kBenchFirst + j].act.aseq;
    for (uint64_t t = 0; t < 1'000'000; t += 50'000)
      bench.fill(s, her(), kOutfit, 62'000'000 + t, p->slots, p->ids);
    for (size_t j = 0; j < 4; ++j)
      assert(uint8_t(p->slots[kBenchFirst + j].act.aseq - first[j]) <= 3);
    s.acts = 0;
    Bench quiet;
    for (uint64_t t = 0; t <= 1'000'000; t += 50'000)
      quiet.fill(s, her(), kOutfit, 1'000'000 + t, p->slots, p->ids);
    for (size_t j = 0; j < 4; ++j)
      assert(!p->slots[kBenchFirst + j].act.aseq && !p->slots[kBenchFirst + j].act.action);
    // cold: ids from the whole clip table, more than the core set's 12 in 200 records.
    s.acts = 8, s.cold = true, s.n = 1;
    Bench cold;
    bool seen[4096] = {};
    size_t kinds = 0;
    for (uint64_t t = 0; t <= 25'000'000; t += 50'000) {
      cold.fill(s, her(), kOutfit, 1'000'000 + t, p->slots, p->ids);
      const uint16_t id = p->slots[kBenchFirst].act.action;
      kinds += id && !seen[id], seen[id] = true;
    }
    assert(kinds > 12);
  }
  { // settings: each word in range, bench off back to the defaults.
    BenchSettings s;
    assert(!s.on && s.ring_m == 5 && !s.acts && !s.look && s.post && s.hair && s.springs && s.sounds && !s.cold);
    assert(set(s, "ring", 300) && s.ring_m == 300 && !set(s, "ring", 0) && !set(s, "ring", 301) && s.ring_m == 300);
    assert(set(s, "acts", 8) && s.acts == 8 && !set(s, "acts", 9));
    assert(set(s, "look", 18) && set(s, "look", kBenchLookMix) && s.look == kBenchLookMix && !set(s, "look", 19));
    for (const char *w : {"post", "hair", "springs", "sounds", "cold"})
      assert(set(s, w, 0) && set(s, w, 1) && !set(s, w, 2));
    assert(set(s, "sounds", 0) && !s.sounds && set(s, "cold", 1) && s.cold && !set(s, "speed", 1));
    s.n = 32;
    s = BenchSettings();
    assert(!s.on && !s.n && s.sounds && !s.cold && s.ring_m == 5);
    s.n = 8; // Off: no body, whatever the count.
    Bench off;
    auto p = std::make_unique<Pass>();
    off.fill(s, her(), kOutfit, 1'000'000, p->slots, p->ids);
    assert(!p->slots[kBenchFirst].tier && !p->ids[kBenchFirst]);
  }
  std::puts("bench_test ok");
}
