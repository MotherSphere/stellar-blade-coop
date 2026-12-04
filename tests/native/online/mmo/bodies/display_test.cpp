// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/display.h: each line of coop-realm-display.txt read; a malformed text keeps the last good Display.
// The realm AnimBP's lines: vars (offsets, bool masks), fn (the two UFunctions), slot (the two slot FNames) and a
// body's a word.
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
  { // The realm AnimBP's lines; a body without the a word stays single-node.
    Display d;
    assert(parse_display("gen 9\n"
                         "vars 0x2e8 0x2ec 0x2f0 0x2f1:0x1 0x2f2:0xff 0x2f3:0x1 0x2f4:0x1 0x2f5\n"
                         "fn play 0x7000\n"
                         "fn stop 0x7100\n"
                         "slot 0 310 0\n"
                         "slot 1 4021 2\n"
                         "body 3 1 0x10 0x20 0x30 f a\n"
                         "body 4 2 0x11 0x21 0x31 f\n",
                         d));
    assert(d.vars.has && d.vars.speed == 0x2e8 && d.vars.direction == 0x2ec && d.vars.mode == 0x2f0 &&
           d.vars.jump_kind == 0x2f5);
    assert(d.vars.sprint.offset == 0x2f1 && d.vars.sprint.mask == 1 && d.vars.battle.offset == 0x2f2 &&
           d.vars.battle.mask == 0xff && d.vars.lock_on.offset == 0x2f3 && d.vars.rifle.offset == 0x2f4);
    assert(d.fn_play == 0x7000 && d.fn_stop == 0x7100);
    assert(d.slots[0].has && d.slots[0].index == 310 && d.slots[0].number == 0);
    assert(d.slots[1].has && d.slots[1].index == 4021 && d.slots[1].number == 2);
    assert(d.bodies[0].animbp && !d.bodies[1].animbp);
    Display none;
    assert(parse_display("gen 1\nbody 3 1 0x10 0x20 0x30 f\n", none));
    assert(!none.vars.has && !none.fn_play && !none.slots[0].has && !none.bodies[0].animbp);
    const char *bad[] = {
        "gen 3\nvars 0x2e8 0x2ec 0x2f0 0x2f1:0x1 0x2f2:0x1 0x2f3:0x1 0x2f4:0x1\n",        // A word short.
        "gen 3\nvars 0x2e8 0x2ec 0x2f0 0x2f1 0x2f2:0x1 0x2f3:0x1 0x2f4:0x1 0x2f5\n",       // A bool without its mask.
        "gen 3\nvars 0x2e8 0x2ec 0x2f0 0x2f1:0x0 0x2f2:0x1 0x2f3:0x1 0x2f4:0x1 0x2f5\n",   // A mask of 0.
        "gen 3\nvars 0x2e8 0x2ec 0x2f0 0x2f1:0x100 0x2f2:0x1 0x2f3:0x1 0x2f4:0x1 0x2f5\n", // A mask past a byte.
        "gen 3\nvars 0x10000 0x2ec 0x2f0 0x2f1:0x1 0x2f2:0x1 0x2f3:0x1 0x2f4:0x1 0x2f5\n", // An offset past 0xffff.
        "gen 3\nfn walk 0x7000\n",                 // An unknown function.
        "gen 3\nfn play 0x0\n",
        "gen 3\nslot 2 310 0\n",                    // Only slots 0 and 1.
        "gen 3\nslot 0 0 0\n",                      // FName index 0 is None.
        "gen 3\nbody 1 1 0x1 0x2 0x3 f b\n",        // Only a.
    };
    for (const char *t : bad) {
      assert(!parse_display(t, d));
      assert(d.gen == 9);
    }
  }
  { // Sounds and effects' lines (DESIGN 10.10): the five UFunctions, the two default objects, assets, sockets, weapons.
    Display d;
    assert(parse_display("gen 4\n"
                         "fn sound 0x8000\n"
                         "fn system 0x8100\n"
                         "fn emitter 0x8200\n"
                         "fn begin 0x8300\n"
                         "fn end 0x8400\n"
                         "cdo gameplay 0x9000\n"
                         "cdo niagara 0x9100\n"
                         "asset 3 0xa000\n"
                         "asset 689 0xa100\n"
                         "sock 16 5120 0\n"
                         "sock 26 7001 2\n"
                         "weapon 7 0xb000\n"
                         "body 7 1 0x10 0x20 0x30 f\n",
                         d));
    assert(d.fx.sound == 0x8000 && d.fx.system == 0x8100 && d.fx.emitter == 0x8200 && d.fx.begin == 0x8300 &&
           d.fx.end == 0x8400 && d.fx.gameplay == 0x9000 && d.fx.niagara == 0x9100);
    assert(d.asset(3) == 0xa000 && d.asset(689) == 0xa100 && d.asset(4) == 0 && d.asset(0) == 0 && d.asset(4000) == 0);
    assert(d.sock(16) && d.socks[16].index == 5120 && d.socks[16].number == 0 && d.sock(26) &&
           d.socks[26].number == 2 && !d.sock(17) && !d.sock(0) && !d.sock(200));
    assert(d.weapons.size() == 1 && d.weapons[0].slot == 7 && d.weapons[0].component == 0xb000);
    Display none;
    assert(parse_display("gen 1\n", none) && !none.fx.sound && !none.asset(3) && !none.sock(16) && none.weapons.empty());
    const char *bad[] = {
        "gen 5\nfn shout 0x8000\n",           // An unknown function.
        "gen 5\ncdo engine 0x9000\n",         // Only gameplay and niagara.
        "gen 5\nasset 0 0xa000\n",            // Index 0 is none.
        "gen 5\nasset 4096 0xa000\n",
        "gen 5\nasset 3 0x0\n",
        "gen 5\nsock 0 5120 0\n",
        "gen 5\nsock 16 0 0\n",               // FName index 0 is None.
        "gen 5\nsock 16 5120\n",              // A word short.
        "gen 5\nweapon 7 0xb000\nweapon 7 0xb100\n", // A slot twice.
        "gen 5\nweapon 256 0xb000\n",
    };
    for (const char *t : bad) {
      assert(!parse_display(t, d));
      assert(d.gen == 4 && d.fx.sound == 0x8000);
    }
  }
  std::puts("online/mmo/bodies display_test ok");
}
