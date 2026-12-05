// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// SB's Esc-menu stage (the studio actor of tag UIStudioGameMenuTag, BP_Studio_GameMenu_C) entered and left the way
// SB's menu does it, for the character creator (characters/stage.lua). SB's four enter callers and four leave callers
// build the tag with kTag and pass it with the studio registry singleton to the enter wrapper kEnter or the leave
// wrapper kLeave. Each wrapper finds the studio with kFind, runs the studio's enter (FUN_1424bae50, only at state 2)
// or exit (FUN_1424bbb70, only at state 0), then writes its singleton-side values whether a studio was found or not.
// So Machine calls kEnter only after its own lookup found the studio at state 2. Enter sets kRemain to 2. The studio's
// Tick FUN_1424ba860 (vtable entry 0x145d01378) counts it down in FUN_1424c3960 (call at 0x1424baa38) and switches the
// view at 0. Exit does not reset it, so a leave sent before 0 skips the view switch: leave answers wait until then.
// Enter also counts scan effect mode 2 in on the registry owner's +0x30 object: kScan(object, 2, 1, 0, ...) at
// 0x1424bb798. The finalizer FUN_1424c6880 runs at the next studio Tick at state 1. It writes state 2, counts mode 2
// out with kScan(object, 2, 0, 0, 0.0f) at 0x1424c6d47 and sets SB.HLOD back to 1 with kHlod.
// A map change takes the studio with its level before that. The studio's EndPlay FUN_1424ba780 (vtable entry
// 0x145d01240) then sets p.UseWind and SB.HLOD back (kHlod(1, 0), the jump at 0x1424ba848) on a studio not at state 2.
// It never counts mode 2 out, so the HLOD call is not the whole repair. The repair runs SB's leave wrapper (its exit
// does nothing on a studio that is not at state 0), kHlod(1, 0) and the finalizer's kScan call. kScan on an object that
// never counted mode 2 in changes no count: its count-out FUN_14c9fb600 (the jump at 0x1425b5c00) returns when the
// mode is not in the map.
// The map signal is kWorld, which the map load FUN_14469fcf0 writes (0, then the new world). kScan returns at once
// while kWorld is 0, so the repair waits for the new world: until then the DLL holds the stage as SB's (leave answers
// wait). A new world can reuse the old address, so a fresh lookup that finds no studio, or one at state 2, while
// entered is a map change too. A studio at state 0 then is SB's own menu on the new map's stage: the repair waits
// until SB leaves it.
// SB's menu open FUN_141f88f20 calls kDress right after kEnter (calls at 0x141f89645, then 0x141f8965e with
// (tag, 0, 0, 0)): it dresses the stage EVE from the player's equipment and ends with NotifyBP_SetupTarget. Enter does
// the same, so the stage EVE wears her suit, hair and accessories with SB's own physics; coop_stage_dress asks it again
// while entered. Before its enter SB's Esc menu hides the HUD with its keyed request kHud and key "WorkShop"
// (FUN_141f8a710(_, 0) at 0x141f88cbc), then shows it at its close (FUN_141f8a710(_, 1) at 0x141f89939). Enter hides
// it with our own key. Every way out of our entry shows it again: the leave asked (wait too), the repair, SB's own exit
// on our stage, coop off, the fault latch.
// The addresses and offsets are for Stellar Blade's Steam build 26123051. This part has no Windows call:
// characters/stage_game.inc makes the game calls on the game thread; tests/native/characters/stage_test.cpp checks it.
#pragma once

#include <cstddef>
#include <cstdint>

namespace coop::stage {

constexpr uint64_t kRegistry = 0x141a98bc0; // FUN_141a98bc0(): the studio registry singleton (cache DAT_1470373c8).
constexpr size_t kOwner = 0x58;             // The singleton's registry owner: both wrappers pass it to kFind.
constexpr uint64_t kTag = 0x141fcfc70;      // FUN_141fcfc70(FName *out): tuning UIStudioGameMenuTag's FName, None if unset.
constexpr uint64_t kFind = 0x1425ce8b0;     // FUN_1425ce8b0(owner, FName *tag): the studio of that tag, or null.
constexpr uint64_t kEnter = 0x1422aa200;    // FUN_1422aa200(singleton, FName *tag): SB's enter wrapper.
constexpr uint64_t kLeave = 0x1422aa2a0;    // FUN_1422aa2a0(singleton, FName *tag): SB's leave wrapper.
constexpr uint64_t kHlod = 0x142330020;     // Jumps to FUN_14c72f430(uint8 value, int32 priority): sets cvar SB.HLOD.
// FUN_1425b4a40(object, int32 mode, bool on, bool flag, float time): SwitchScanEffect, counts a scan effect mode in or out.
constexpr uint64_t kScan = 0x1425b4a40;
constexpr size_t kScanOwner = 0x30;         // The registry owner's scan effect object, the first argument of kScan.
constexpr int32_t kScanMode = 2;            // The studio's mode: enter counts it in, the finalizer counts it out.
constexpr uint64_t kWorld = 0x146ffef08;    // DAT_146ffef08: the world, written at each map load by FUN_14469fcf0.
// FUN_141cab890(FName *tag, uint32 filter, uint8, bool): FSBGameWorld::StudioPlayerEveAttaches, the stage EVE dressed
// from the player's equipment (filter 0: every slot). SB's menu open passes (tag, 0, 0, 0).
constexpr uint64_t kDress = 0x141cab890;
// characters' copy of online/lobby/hud_game.inc's kHudVisible: FUN_141fca0f0(const FName *key, bool visible), SB's
// keyed HUD request. Its handler (0x141e76370) puts the key in or out of the set at HUD widget +0x238 through
// FUN_14ca33340, whose listener runs only when the set turns empty or non-empty: a key that is not in the set changes
// nothing, our key never shows the HUD while one of SB's own hides it.
constexpr uint64_t kHud = 0x141fca0f0;
constexpr size_t kState = 0x40c;            // int32 on the studio: 2 idle, 0 entered, 1 leaving.
constexpr size_t kRemain = 0x430;           // int32 RemainSetViewTargetCount: 2 at enter, the view switches at 0.
constexpr int32_t kIdle = 2, kEntered = 0, kLeaving = 1;
constexpr uint64_t kTickMs = 100; // coop_tick's stage pass: one each 100 ms while the DLL holds the stage.

// What coop_stage_enter, coop_stage_leave, coop_stage_state and coop_stage_dress hand Lua, as the result count. on:
// entered and the view switched; entering: entered, the switch not done yet; busy: the studio is not at state 2, try
// later; missing: no studio in this map; off: not the pinned build, coop off (enter only) or after the fault; leaving:
// SB's leave was sent; wait: entered, the view switch not done yet, ask again; idle: the DLL holds no stage.
enum class Answer : uint8_t { on = 1, entering, busy, missing, off, leaving, wait, idle };

// One lookup of the studio, never kept across calls: SB's registry holds weak pointers.
struct Studio {
  bool found = false;
  int32_t state = kIdle, remain = 0;
};

// The DLL's own count of the stage, on the game thread only. G makes the game calls: world() reads kWorld, look()
// finds the studio, enter(), leave() and hlod() call kEnter, kLeave and kHlod(1, 0), scan() calls kScan(object,
// kScanMode, 0, 0, 0.0f) as the finalizer does, dress() calls kDress(tag, 0, 0, 0), hud(hide) calls kHud with our key.
class Machine {
public:
  template <class G> Answer enter(G &g, bool blocked) {
    if (blocked || faulted_)
      return Answer::off;
    const Studio s = check(g);
    if (phase_ == Phase::entered)
      return foreign_ ? Answer::busy : s.remain > 0 ? Answer::entering : Answer::on;
    if (phase_ == Phase::leaving)
      return Answer::busy;
    if (!s.found)
      return Answer::missing;
    if (s.state != kIdle)
      return Answer::busy;
    world_ = g.world();
    hidden_ = true; // Before the call: a fault inside it may come after our key went into SB's set.
    g.hud(true);    // SB's Esc menu hides the HUD before its enter.
    g.enter();
    phase_ = Phase::entered;
    g.dress();
    return Answer::entering;
  }
  // coop_stage_dress: SB's dressing again while our entry is on (on or entering), else the state's answer, no call.
  template <class G> Answer dress(G &g) {
    const Answer a = state(g);
    if (a == Answer::on || a == Answer::entering)
      g.dress();
    return a;
  }
  // Never refused while entered, after coop off too.
  template <class G> Answer leave(G &g) {
    if (faulted_)
      return Answer::off;
    const Studio s = check(g);
    if (phase_ == Phase::idle)
      return Answer::idle;
    if (phase_ == Phase::leaving)
      return Answer::leaving;
    show(g); // At the ask, also while the view switch makes it wait.
    if (foreign_ || s.remain > 0)
      return Answer::wait;
    g.leave();
    phase_ = Phase::leaving;
    return Answer::leaving;
  }
  template <class G> Answer state(G &g) {
    if (faulted_)
      return Answer::off;
    const Studio s = check(g);
    if (phase_ == Phase::idle)
      return s.found ? Answer::idle : Answer::missing;
    if (phase_ == Phase::leaving || foreign_)
      return Answer::leaving;
    return s.remain > 0 ? Answer::entering : Answer::on;
  }
  // coop_tick's pass while the DLL holds the stage: the repair. After coop off it also sends the leave once kRemain is 0.
  template <class G> void tick(G &g, bool blocked) {
    if (phase_ == Phase::idle || faulted_)
      return;
    if (blocked)
      leave(g);
    else
      check(g);
  }
  // The fault latch (stage_game.inc's guard): no game call for the rest of the run, every answer off.
  void fault() { faulted_ = true; }
  bool holding() const { return phase_ != Phase::idle && !faulted_; }
  // Our key may be in SB's HUD set: after the fault latch the glue takes it out once, under its own guard.
  bool hiding() const { return hidden_; }
  uint32_t repairs() const { return repairs_; }

private:
  enum class Phase : uint8_t { idle, entered, leaving };
  // A fresh lookup, then the repair or the phase SB moved the studio to.
  template <class G> Studio check(G &g) {
    const Studio s = g.look();
    foreign_ = false;
    if (phase_ == Phase::idle)
      return s;
    const bool moved = g.world() != world_ || !s.found || (phase_ == Phase::entered && s.state == kIdle);
    if (moved && ((s.found && s.state == kEntered) || g.world() == 0)) {
      foreign_ = true; // SB's own menu holds the new map's stage, or the map loads: the repair waits.
      return s;
    }
    if (moved) {
      show(g);
      g.leave();
      g.hlod();
      g.scan();
      phase_ = Phase::idle;
      ++repairs_;
    } else if (phase_ == Phase::entered && s.state == kLeaving) {
      show(g);
      phase_ = Phase::leaving; // SB's own exit ran on our stage.
    } else if (phase_ == Phase::leaving && s.state != kLeaving) {
      phase_ = Phase::idle; // The finalizer ran.
    }
    return s;
  }
  // SB's HUD back: our key out of its set. Cleared after the call, so a fault inside it leaves hiding() for the glue.
  template <class G> void show(G &g) {
    if (!hidden_)
      return;
    g.hud(false);
    hidden_ = false;
  }
  Phase phase_ = Phase::idle;
  uintptr_t world_ = 0;
  bool foreign_ = false, faulted_ = false, hidden_ = false;
  uint32_t repairs_ = 0;
};

} // namespace coop::stage
