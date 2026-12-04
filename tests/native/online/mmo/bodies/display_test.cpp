// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/display.h: each line of coop-realm-display.txt read; a malformed text keeps the last good Display.
#include "online/mmo/bodies/display.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;

int main() {
  { // parses_each_line
    Display d;
    assert(parse_display("gen 7\n"
                         "body 191 3 0x1a2b 0x3c4d 0x5e6f f\n"
                         "body 4 9 0x10 0x20 0x30 n\n"
                         "clip 0 0xabc\n"
                         "clip 1583 0xdef0\n",
                         d));
    assert(d.gen == 7 && d.bodies.size() == 2 && d.clips.size() == 2);
    assert(d.bodies[0].slot == 191 && d.bodies[0].who == 3 && d.bodies[0].actor == 0x1a2b &&
           d.bodies[0].mesh == 0x3c4d && d.bodies[0].anim == 0x5e6f && d.bodies[0].tier == 1);
    assert(d.bodies[1].slot == 4 && d.bodies[1].tier == 0);
    assert(d.clips[0].id == 0 && d.clips[0].object == 0xabc && d.clips[1].id == 1583 && d.clips[1].object == 0xdef0);
  }
  { // malformed_keeps_last
    Display d;
    assert(parse_display("gen 2\nbody 1 1 0x1 0x2 0x3 s\n", d));
    const char *bad[] = {
        "gen 3\nbody 1 1 0x1 0x2 0x3 x\n",   // Tier word.
        "gen 3\nbody 256 1 0x1 0x2 0x3 f\n", // Slot past 255.
        "gen 3\nbody 1 1 0x1 0x2 0x3 f\nbody 1 2 0x1 0x2 0x3 f\n", // A slot twice.
        "gen 3\nclip 5 0x1\n",               // Ids 1 to 15 are no clip.
        "gen 3\nclip 4096 0x1\n",
        "gen 3\nclip 16 0x0\n",              // A null object.
        "gen 3\nclip 16 12\n",               // No 0x.
        "body 1 1 0x1 0x2 0x3 f\n",          // No gen line.
        "gen 3\nvars 1 2\n",                 // A line kind this build does not know.
        "gen 3\nbody 1 1 0x1 0x2 0x3 f extra\n",
    };
    for (const char *t : bad) {
      assert(!parse_display(t, d));
      assert(d.gen == 2 && d.bodies.size() == 1 && d.bodies[0].tier == 2);
    }
  }
  std::puts("online/mmo/bodies display_test ok");
}
