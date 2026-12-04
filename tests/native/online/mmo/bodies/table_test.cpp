// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/table.h: a reader never sees half a write while a writer thread writes, an unchanged table and an
// odd counter give no copy.
#include "online/mmo/bodies/table.h"

#include <cassert>
#include <cstdio>
#include <memory>
#include <thread>

using namespace coop::mmo::bodies;

// Every field of slot 0 and the last slot set from i.
static void fill(Slots &s, uint32_t i) {
  for (BodySlot *b : {&s[0], &s[kSlots - 1]}) {
    b->tier = uint8_t(i), b->who = i, b->look = i, b->outfit.fill(uint8_t(i));
    b->x = b->y = b->z = int32_t(i), b->yaw = uint16_t(i), b->vx = b->vy = b->vz = int16_t(i);
    b->stamp_us = b->act_arrival_us = i, b->state = uint16_t(i), b->anim = uint8_t(i);
    b->act.aseq = uint8_t(i), b->act.action = b->act.ago_ms = uint16_t(i), b->act.arg = uint8_t(i);
    b->act_age = uint8_t(i), b->half_rtt_ms = uint16_t(i);
  }
}
static bool whole(const Slots &s) {
  const uint32_t i = s[0].who;
  for (const BodySlot *b : {&s[0], &s[kSlots - 1]})
    if (b->tier != uint8_t(i) || b->who != i || b->look != i || b->outfit[23] != uint8_t(i) || b->x != int32_t(i) ||
        b->z != int32_t(i) || b->yaw != uint16_t(i) || b->vz != int16_t(i) || b->stamp_us != i ||
        b->act_arrival_us != i || b->state != uint16_t(i) || b->anim != uint8_t(i) || b->act.aseq != uint8_t(i) ||
        b->act.action != uint16_t(i) || b->act.arg != uint8_t(i) || b->act_age != uint8_t(i) ||
        b->half_rtt_ms != uint16_t(i))
      return false;
  return true;
}

int main() {
  { // reader_never_sees_half_write
    auto t = std::make_unique<Table>();
    std::atomic<bool> done{false};
    std::thread writer([&] {
      auto s = std::make_unique<Slots>();
      for (uint32_t i = 1; i <= 20000; ++i) {
        fill(*s, i);
        write(*t, *s);
      }
      done = true;
    });
    auto out = std::make_unique<Slots>();
    uint32_t last = 0, copies = 0;
    for (int n = 0; n < 200000 || !done; ++n)
      if (copy_if_new(*t, last, *out)) {
        assert(whole(*out));
        ++copies;
      }
    writer.join();
    copy_if_new(*t, last, *out);
    assert(copies > 0 && (*out)[0].who == 20000 && whole(*out));
  }
  { // unchanged_returns_false
    auto t = std::make_unique<Table>();
    auto s = std::make_unique<Slots>(), out = std::make_unique<Slots>();
    uint32_t last = 0;
    assert(!copy_if_new(*t, last, *out)); // Never written.
    fill(*s, 5);
    write(*t, *s);
    assert(copy_if_new(*t, last, *out) && (*out)[0].who == 5 && last == 2);
    (*out)[0].who = 9;
    assert(!copy_if_new(*t, last, *out) && (*out)[0].who == 9);
  }
  { // odd_returns_false
    auto t = std::make_unique<Table>();
    auto s = std::make_unique<Slots>(), out = std::make_unique<Slots>();
    fill(*s, 7);
    write(*t, *s);
    t->seq.store(t->seq.load() + 1);
    uint32_t last = 0;
    assert(!copy_if_new(*t, last, *out) && last == 0 && (*out)[0].who == 0);
    t->seq.store(t->seq.load() + 1);
    assert(copy_if_new(*t, last, *out) && (*out)[0].who == 7 && last == 4);
  }
  std::puts("mmo_bodies_table_test ok");
}
