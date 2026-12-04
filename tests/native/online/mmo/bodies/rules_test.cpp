// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/rules.h: what hides a realm body, the 30 m tag and the audible set (nearest 8 within 30 m, none
// while every body hides or the bench mutes them).
#include "online/mmo/bodies/rules.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;

namespace {
BodySlot slot(uint16_t state = 0) {
  BodySlot b;
  b.tier = 1, b.state = state;
  return b;
}
} // namespace

int main() {
  const View none;
  assert(!hidden(slot(), none));
  { // hide_cutscene
    View v;
    v.cutscene = true;
    assert(hidden(slot(), v));
  }
  { // hide_photo
    View v;
    v.photo = true;
    assert(hidden(slot(), v));
  }
  { // hide_solo
    View v;
    v.solo = true;
    assert(hidden(slot(), v));
  }
  { // hide_interior_unless_inside
    View v;
    assert(hidden(slot(kStateInterior), v));
    v.inside = true;
    assert(!hidden(slot(kStateInterior), v));
  }
  { // far_interior_hidden_while_outside: a simple body (far set) with state bit 7 hides while she is outside, shows
    // while she is inside; bit 7 alone decides, with or without the other bits.
    BodySlot far = slot(kStateInterior);
    far.tier = 2;
    View v;
    assert(hidden(far, v));
    v.inside = true;
    assert(!hidden(far, v));
    far.state = kStateInterior | 0x01; // In combat too.
    assert(!hidden(far, v));
    v.inside = false;
    assert(hidden(far, v));
    far.state = 0x01; // Out of the interior: drawn outside.
    assert(!hidden(far, v));
    far.state = kStateCutscene; // A far stranger in her own cutscene hides too.
    assert(hidden(far, v));
  }
  assert(hidden(slot(kStateCutscene), none));          // hide_cutscene_bit
  assert(!hidden(slot(0x04), none) && !hidden(slot(0x20), none)); // photo_menu_bits_draw_idle
  assert(tagged(2999) && !tagged(3000));                 // tag_under_30m
  { // audible_nearest_8: 12 full bodies, 10 within 30 m, a simple one and a hidden one left out
    Body b[14];
    for (int i = 0; i < 12; ++i)
      b[i].actor = uint64_t(100 + i), b[i].tier = 1, b[i].loc[0] = float(2900 - 200 * i); // 2900 down to 700.
    b[10].loc[0] = 3100, b[11].loc[0] = 3500;
    b[12].actor = 50, b[12].tier = 2, b[12].loc[0] = 10;
    b[13].actor = 51, b[13].tier = 1, b[13].loc[0] = 20, b[13].hidden = true;
    std::array<uint64_t, kAudible> out{};
    assert(audible(b, 14, none, out) == 8);
    for (size_t i = 0; i < 8; ++i)
      assert(out[i] == uint64_t(109 - i)); // 700, 900, ... 2100 cm.
  }
  { // audible_empty_hidden
    Body b[1];
    b[0].actor = 1, b[0].tier = 1;
    View v;
    v.photo = true;
    std::array<uint64_t, kAudible> out{};
    assert(audible(b, 1, v, out) == 0);
  }
  { // muted_hears_none: the bench's sounds off (bench.h), the body still drawn.
    Body b[1];
    b[0].actor = 1, b[0].tier = 1;
    View v;
    v.muted = true;
    std::array<uint64_t, kAudible> out{};
    assert(audible(b, 1, v, out) == 0 && !hidden(slot(), v));
  }
  std::puts("online/mmo/bodies rules_test ok");
}
