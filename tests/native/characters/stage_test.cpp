// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// SB's menu stage entered and left from the DLL (characters/stage.h), checked on the build machine against a fake of
// SB's studio: enter only at state 2, never the enter wrapper on a busy or missing studio; leave answers wait until
// the view switch; enter refused after coop off while leave is not; coop off while entered leads to SB's leave once
// the countdown is 0; a map change (a new world, no studio, or a studio at state 2) runs SB's leave wrapper and the
// HLOD setter once, then the finalizer's scan effect count-out, never while SB's own menu holds the new stage and
// never while the map loads (kWorld 0); after the fault latch every answer is off. Enter hides SB's HUD with our key,
// enters, then dresses the stage EVE the way SB's menu open does; the dress export calls it again only while entered;
// the HUD comes back once on every way out (the leave asked, wait too; the repair; SB's own exit; coop off), and after
// the fault latch hiding() tells the glue to take our key out.
#include "characters/stage.h"

#include <cassert>
#include <cstdio>
#include <string>

using namespace coop::stage;

namespace {
// SB's side: the world, the studio's fields and what the wrappers do to them.
struct Fake {
  uintptr_t world_value = 0x1000;
  Studio studio{true, kIdle, 0};
  int enters = 0, leaves = 0, hlods = 0, scans = 0, dresses = 0, hides = 0, shows = 0;
  bool hidden = false; // Our key in SB's HUD set.
  char order[16] = {};
  int calls = 0;
  void did(char c) {
    if (calls < 15)
      order[calls++] = c;
  }
  uintptr_t world() { return world_value; }
  Studio look() { return studio; }
  void dress() { ++dresses, did('d'); }
  void hud(bool hide) {
    hide ? ++hides : ++shows;
    hidden = hide;
    did(hide ? 'h' : 's');
  }
  void enter() { // FUN_1424bae50 runs only at state 2.
    ++enters, did('e');
    if (studio.found && studio.state == kIdle)
      studio.state = kEntered, studio.remain = 2;
  }
  void leave() { // FUN_1424bbb70 runs only at state 0.
    ++leaves;
    if (studio.found && studio.state == kEntered)
      studio.state = kLeaving;
  }
  void hlod() { ++hlods; }
  void scan() { ++scans; }
  void tick() { // The studio's Tick: the countdown, or the finalizer at state 1.
    if (studio.state == kLeaving)
      studio.state = kIdle;
    else if (studio.remain > 0)
      --studio.remain;
  }
};
} // namespace

int main() {
  static_assert(kRegistry == 0x141a98bc0 && kOwner == 0x58 && kTag == 0x141fcfc70 && kFind == 0x1425ce8b0);
  static_assert(kEnter == 0x1422aa200 && kLeave == 0x1422aa2a0 && kHlod == 0x142330020 && kWorld == 0x146ffef08);
  static_assert(kState == 0x40c && kRemain == 0x430 && kIdle == 2 && kEntered == 0 && kLeaving == 1);
  static_assert(kScan == 0x1425b4a40 && kScanOwner == 0x30 && kScanMode == 2);
  static_assert(kDress == 0x141cab890 && kHud == 0x141fca0f0);
  // Lua's result counts (characters/stage.lua's Stage.ANSWERS).
  static_assert(int(Answer::on) == 1 && int(Answer::entering) == 2 && int(Answer::busy) == 3 &&
                int(Answer::missing) == 4 && int(Answer::off) == 5 && int(Answer::leaving) == 6 &&
                int(Answer::wait) == 7 && int(Answer::idle) == 8);
  { // Enter at state 2, the view switch two studio ticks later, then leave and SB's finalizer.
    Fake g;
    Machine m;
    assert(m.state(g) == Answer::idle && !m.holding());
    assert(m.enter(g, false) == Answer::entering && g.enters == 1 && m.holding());
    assert(m.state(g) == Answer::entering);
    assert(m.enter(g, false) == Answer::entering && g.enters == 1); // A second ask: no second call.
    assert(m.leave(g) == Answer::wait && g.leaves == 0);              // Before the view switch.
    g.tick();
    assert(m.leave(g) == Answer::wait && g.leaves == 0);
    g.tick();
    assert(m.state(g) == Answer::on && m.enter(g, false) == Answer::on);
    assert(m.leave(g) == Answer::leaving && g.leaves == 1);
    assert(m.leave(g) == Answer::leaving && g.leaves == 1);
    g.tick(); // The finalizer: state 2.
    assert(m.state(g) == Answer::idle && !m.holding() && g.hlods == 0 && m.repairs() == 0);
    assert(m.leave(g) == Answer::idle && g.leaves == 1);
  }
  { // Busy (SB's menu has the stage, or is leaving it) and missing never call the enter wrapper.
    Fake g;
    Machine m;
    g.studio.state = kEntered;
    assert(m.enter(g, false) == Answer::busy);
    g.studio.state = kLeaving;
    assert(m.enter(g, false) == Answer::busy);
    g.studio = Studio{};
    assert(m.enter(g, false) == Answer::missing && m.state(g) == Answer::missing);
    assert(g.enters == 0 && !m.holding());
  }
  { // Coop off: enter refused, no call; leave answers while not entered.
    Fake g;
    Machine m;
    assert(m.enter(g, true) == Answer::off && g.enters == 0 && m.leave(g) == Answer::idle);
  }
  { // Coop off while entered: leave is never refused; coop_tick sends SB's leave once the countdown is 0.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    m.tick(g, true);
    assert(g.leaves == 1 && m.leave(g) == Answer::leaving);
    g.tick();
    m.tick(g, true);
    assert(!m.holding() && g.hlods == 0);
  }
  { // Coop off right after enter: coop_tick waits while the countdown runs, then leaves.
    Fake g;
    Machine m;
    m.enter(g, false);
    m.tick(g, true);
    assert(g.leaves == 0 && m.holding());
    assert(m.leave(g) == Answer::wait);
    g.tick();
    m.tick(g, true);
    assert(g.leaves == 0);
    g.tick();
    m.tick(g, true);
    assert(g.leaves == 1);
  }
  { // A map change while on: SB's leave wrapper and the HLOD setter, once each, then idle.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    g.world_value = 0x2000; // The new map's stage, at state 2.
    g.studio = Studio{true, kIdle, 0};
    m.tick(g, false);
    assert(g.leaves == 1 && g.hlods == 1 && g.scans == 1 && !m.holding() && m.repairs() == 1);
    m.tick(g, false);
    assert(m.state(g) == Answer::idle && g.leaves == 1 && g.hlods == 1 && g.scans == 1);
  }
  { // The map loads (kWorld 0, no studio): the repair waits for the new world, the DLL holding the stage as SB's.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    g.world_value = 0;
    g.studio = Studio{};
    m.tick(g, false);
    assert(g.leaves == 0 && g.hlods == 0 && g.scans == 0 && m.holding());
    assert(m.leave(g) == Answer::wait && m.state(g) == Answer::leaving && m.enter(g, false) == Answer::busy);
    assert(g.leaves == 0 && g.enters == 1);
    g.world_value = 0x2000;
    g.studio = Studio{true, kIdle, 0};
    m.tick(g, false);
    assert(g.leaves == 1 && g.hlods == 1 && g.scans == 1 && !m.holding() && m.repairs() == 1);
  }
  { // The same address for the new world, no studio there (Ending_P): repaired once.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.studio = Studio{};
    assert(m.leave(g) == Answer::idle && g.leaves == 1 && g.hlods == 1);
    assert(m.state(g) == Answer::missing && g.leaves == 1 && g.hlods == 1);
  }
  { // The same address, the new stage at state 2: repaired once.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.studio = Studio{true, kIdle, 0};
    assert(m.state(g) == Answer::idle && g.leaves == 1 && g.hlods == 1 && m.repairs() == 1);
  }
  { // A new world whose stage SB's own menu entered (state 0): no repair while it holds it, then the repair.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.world_value = 0x2000;
    g.studio = Studio{true, kEntered, 0};
    m.tick(g, false);
    assert(g.leaves == 0 && g.hlods == 0 && m.holding());
    assert(m.leave(g) == Answer::wait && m.state(g) == Answer::leaving && m.enter(g, false) == Answer::busy);
    assert(g.leaves == 0 && g.enters == 1);
    g.studio.state = kLeaving; // SB's menu closes it.
    m.tick(g, false);
    assert(g.leaves == 1 && g.hlods == 1 && !m.holding());
  }
  { // A map change after our leave, before the finalizer: the HLOD setter goes back to 1.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    m.leave(g);
    g.world_value = 0x2000;
    g.studio = Studio{true, kIdle, 0};
    m.tick(g, false);
    assert(g.hlods == 1 && !m.holding());
  }
  { // Our own leave and the finalizer: SB counts the scan effect out, the DLL does not.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    m.leave(g);
    g.tick();
    assert(m.state(g) == Answer::idle && g.scans == 0);
  }
  { // SB's own exit on our stage (its Esc menu closed it): leaving, then idle with no call of ours.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    g.studio.state = kLeaving;
    assert(m.state(g) == Answer::leaving);
    g.tick();
    assert(m.state(g) == Answer::idle && g.leaves == 0 && g.hlods == 0);
  }
  { // The fault latch: every answer off, no game call, nothing held, after coop off too.
    Fake g;
    Machine m;
    m.enter(g, false);
    m.fault();
    assert(m.enter(g, false) == Answer::off && m.leave(g) == Answer::off && m.state(g) == Answer::off);
    m.tick(g, true);
    assert(!m.holding() && g.enters == 1 && g.leaves == 0 && g.hlods == 0 && g.scans == 0);
  }
  { // Enter: the HUD hidden, SB's enter, then SB's dressing, once; the dress export only while entered.
    Fake g;
    Machine m;
    assert(m.dress(g) == Answer::idle && g.dresses == 0);
    assert(m.enter(g, false) == Answer::entering);
    assert(std::string(g.order) == "hed" && g.hidden && m.hiding());
    assert(m.enter(g, false) == Answer::entering && g.dresses == 1 && g.hides == 1); // A second ask: no second call.
    assert(m.dress(g) == Answer::entering && g.dresses == 2);
    g.tick(), g.tick();
    assert(m.dress(g) == Answer::on && g.dresses == 3);
    m.leave(g);
    assert(m.dress(g) == Answer::leaving && g.dresses == 3);
    g.tick();
    assert(m.dress(g) == Answer::idle && g.dresses == 3);
  }
  { // Busy, missing and coop off: no hide, no dress.
    Fake g;
    Machine m;
    g.studio.state = kEntered;
    m.enter(g, false);
    g.studio = Studio{};
    m.enter(g, false);
    g.studio = Studio{true, kIdle, 0};
    m.enter(g, true);
    assert(g.hides == 0 && g.dresses == 0 && !m.hiding() && m.dress(g) == Answer::idle);
  }
  { // The leave asked before the view switch: the HUD back at once, once; the leave itself later.
    Fake g;
    Machine m;
    m.enter(g, false);
    assert(m.leave(g) == Answer::wait && !g.hidden && g.shows == 1 && !m.hiding());
    g.tick(), g.tick();
    assert(m.leave(g) == Answer::leaving && g.leaves == 1 && g.shows == 1);
    g.tick();
    assert(m.state(g) == Answer::idle && g.shows == 1);
  }
  { // The repair after a map change: the HUD back once.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    g.world_value = 0;
    g.studio = Studio{};
    m.tick(g, false);
    assert(g.hidden && g.shows == 0); // The map loads: held as SB's, still hidden.
    g.world_value = 0x2000;
    g.studio = Studio{true, kIdle, 0};
    m.tick(g, false);
    assert(!g.hidden && g.shows == 1 && m.repairs() == 1);
    m.tick(g, false);
    assert(g.shows == 1);
  }
  { // SB's own exit on our stage: the HUD back once.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    g.studio.state = kLeaving;
    assert(m.state(g) == Answer::leaving && !g.hidden && g.shows == 1);
    g.tick();
    assert(m.state(g) == Answer::idle && g.shows == 1);
  }
  { // Coop off while entered: the HUD back with the leave.
    Fake g;
    Machine m;
    m.enter(g, false);
    g.tick(), g.tick();
    m.tick(g, true);
    assert(g.leaves == 1 && !g.hidden && g.shows == 1);
  }
  { // The fault latch while hidden: hiding() for the glue, no call of the machine's own.
    Fake g;
    Machine m;
    m.enter(g, false);
    m.fault();
    assert(m.hiding() && m.leave(g) == Answer::off && m.dress(g) == Answer::off && g.shows == 0 && g.dresses == 1);
  }
  std::puts("characters stage ok");
  return 0;
}
