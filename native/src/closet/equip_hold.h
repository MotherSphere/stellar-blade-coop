// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The closet's hold on SB's Equipment and Hair Salon input: while a closet row, tile, button or page is under the
// cursor, SB's Confirm and Cancel must reach only Lua (closet/equip/page.lua sets the level through coop_equip_hold).
// The pause menu's GameMenu logic sees only Back on SB's pages (ui/pause_tab.h). Each page logic takes its UI actions
// through its own vtable slot 14, the slot the GameMenu logic uses for its input (ui/pause_tab.h's kSlot):
// - The Equipment logic (vtable 0x145c28570, written by its constructor FUN_14bd2af00) holds FUN_141db2c60 there. It
//   acts only when event+0x30 is 0 (a press) and compares event+0x28, an action FName, with seven names: Confirm and
//   Cancel (each built for the call by FUN_1424fafc0 and FUN_1424fb070, UI_FaceButton_Bottom or UI_FaceButton_Right as
//   the confirm button setting swaps them), DAT_146f52eb8, DAT_146f52ec8, UI_LeftTrigger DAT_146f52ee8,
//   UI_RightTrigger DAT_146f52ef0 and DAT_146f52f08. It then calls the shown state's handler for that name.
// - The Hair Salon logic (vtable 0x145c31e78, written by FUN_141e23350) holds FUN_141e25f10 there. It looks the
//   event's FName up in its own action maps (+0xd0, +0x170 on a tile with its +0x40 byte set), which FUN_141e234f0
//   fills with Cancel (Back), Confirm (Apply: press and hold), UI_LeftTrigger and UI_RightTrigger (the dyes).
//   The salon has no Apply name of its own: Apply is Confirm.
// The Nano Suit list's sort is UI_FaceButton_Top (DAT_146f52eb8, filled by FUN_14076e9d0): state 2's handler
// FUN_141db72a0 steps SB's sort (FUN_141dcda10: the next of the slot's sort modes, then the refill). While the closet's
// own Custom or Stock sort is on, Lua turns the top hold on: each press of it (event+0x30 0, as the dispatcher acts
// only then) is kept from SB and counted for Lua (TopPresses), at any level.
// The stick hold (the closet camera mode, where the right stick pans the studio): SB's studio turns and zooms from its
// input singleton's right stick floats, +0x410 (written by FUN_142500bc0, bound to UI_RightStick_XAxis by
// FUN_1425002f0) and +0x414 (FUN_142500c00, UI_RightStick_YAxis), read on a pad by FUN_141dbe790. Only the Equipment
// logic's tick, its vtable slot 9 FUN_141db2960, calls FUN_141dbe790. While the stick hold is on, a hook in slot 9
// writes both floats 0 and then runs SB's tick, so SB's read sees a still stick; the next axis event writes them again.
// The singleton is DAT_1470375a8, made by FUN_1421343b0 (0x588 bytes); the hook only reads the global, a null one is
// skipped. equip_hold_game.inc swaps both slots for one hook each, both asking decide below. Neither logic compares
// UI_GameMenu (the pause key), so passing it changes nothing in them. The mouse reaches neither slot: a list click goes
// through the list's own listeners (FUN_141df1220, FUN_141df12c0) and a salon tile through Blueprint events. The
// addresses are for Stellar Blade's Steam build 26123051. This part has no Windows call;
// tests/native/closet/equip_hold_test.cpp checks it.
#pragma once

#include <array>
#include <cstddef>
#include <cstdint>

namespace coop::equip_hold {

// Lua's level: SB gets every action, none but the pause key (a closet page where Lua takes Back), none of the two
// triggers and Cancel (the closet camera: SB's page keys and Back), or none of Confirm and the two triggers (our row
// or tile under the cursor: SB's Back still leaves its list or the salon).
enum class Hold : uint8_t { off = 0, all = 1, camera = 2, pick = 3 };
enum class Action : uint8_t { game_menu, left_trigger, right_trigger, cancel, confirm, face_top, other };
enum class Verdict : uint8_t { pass, held };

// on: false after coop off, when everything reaches SB.
constexpr Verdict decide(Hold h, bool on, Action a) {
  if (!on || a == Action::game_menu)
    return Verdict::pass;
  if (h == Hold::all)
    return Verdict::held;
  const bool trigger = a == Action::left_trigger || a == Action::right_trigger;
  if (h == Hold::camera && (trigger || a == Action::cancel))
    return Verdict::held;
  if (h == Hold::pick && (trigger || a == Action::confirm))
    return Verdict::held;
  return Verdict::pass;
}

// The top hold (the closet's own sort on): UI_FaceButton_Top kept from SB whatever the level, unless coop is off.
constexpr bool keeps_top(bool top, bool on, Action a) { return on && top && a == Action::face_top; }

// The top hold's presses for Lua: at most kTopRead a read, the rest kept for the next one. Counted only while the hold
// is on; turning it on or off drops the count, so a press from before the hold (the one that opened Custom) never
// reaches Lua.
constexpr int kTopRead = 16;
struct TopPresses {
  int n = 0;
  bool on = false;
  void hold(bool v) {
    on = v;
    n = 0;
  }
  void add() {
    if (on && n < 1000)
      ++n;
  }
  int read() {
    const int r = n < kTopRead ? n : kTopRead;
    n -= r;
    return r;
  }
  void drop() { n = 0; }
};

// The FNames to compare an event's with, read for the call: four globals and the Cancel and Confirm names SB builds.
struct Names {
  uint64_t game_menu, left_trigger, right_trigger, cancel, confirm, face_top;
};
// NAME_None (0) matches nothing: a global SB has not filled yet, or a Cancel or Confirm name not asked for.
constexpr Action to_action(uint64_t name, const Names &n) {
  if (!name)
    return Action::other;
  if (name == n.game_menu)
    return Action::game_menu;
  if (name == n.left_trigger)
    return Action::left_trigger;
  if (name == n.right_trigger)
    return Action::right_trigger;
  if (name == n.cancel)
    return Action::cancel;
  if (name == n.confirm)
    return Action::confirm;
  if (name == n.face_top)
    return Action::face_top;
  return Action::other;
}

constexpr uint64_t kEquipVtable = 0x145c28570; // .rdata: the Equipment logic's vtable (FUN_14bd2af00 writes it).
constexpr uint64_t kSalonVtable = 0x145c31e78; // .rdata: the Hair Salon logic's vtable (FUN_141e23350 writes it).
struct Slot {
  uint64_t slot;  // A vtable's slot 14: the logic's UI action input.
  uint64_t input; // What SB put there.
};
constexpr uint64_t kEquipInput = 0x141db2c60; // FUN_141db2c60, the Equipment logic's dispatcher, in 0x145c285e0.
constexpr uint64_t kSalonInput = 0x141e25f10; // FUN_141e25f10, the Hair Salon logic's dispatcher, in 0x145c31ee8.
constexpr std::array<Slot, 2> kSlots{{
    {kEquipVtable + 14 * 8, kEquipInput},
    {kSalonVtable + 14 * 8, kSalonInput},
}};
// The stick hold's slot: the Equipment logic's tick (0x145c285b8, slot 9: FUN_141db2960, SB's per-frame update of the
// page, which calls the studio's input read FUN_141dbe790).
constexpr uint64_t kEquipTickFn = 0x141db2960; // FUN_141db2960, the Equipment logic's tick, in 0x145c285b8.
constexpr Slot kEquipTick{kEquipVtable + 9 * 8, kEquipTickFn};
// A copy of ui/pause_tab.h's may_swap. Whether a slot that holds held may get our hook, which then calls held for
// every action it does not keep: SB's function or another mod's hook, never 0 or our hook itself.
inline bool may_chain(uint64_t held, uint64_t hook) { return held != 0 && held != hook; }
constexpr uint64_t kInputSingleton = 0x1470375a8; // DAT_1470375a8: FUN_1421343b0's input singleton, null until made.
constexpr size_t kInputSingletonSize = 0x588;      // FUN_1421343b0 allocates 0x588 bytes for it.
constexpr size_t kRightStickX = 0x410;             // float: UI_RightStick_XAxis (FUN_142500bc0 writes it).
constexpr size_t kRightStickY = 0x414;             // float: UI_RightStick_YAxis (FUN_142500c00 writes it).
// sticks: Lua's stick hold (the camera mode); on: false after coop off.
constexpr bool pauses_sticks(bool sticks, bool on) { return on && sticks; }
// Both right stick floats of the singleton at s written 0; no singleton: nothing.
inline void zero_sticks(void *s) {
  if (!s)
    return;
  auto *const p = static_cast<unsigned char *>(s);
  *reinterpret_cast<volatile float *>(p + kRightStickX) = 0.f;
  *reinterpret_cast<volatile float *>(p + kRightStickY) = 0.f;
}
// SB's list close for Back on the closet's Custom list (Schizo 1 Dec 2026: one press reaches the grid). The Equipment
// logic keeps its state at +0x1e8 (1 the grid, 2 an open list). FUN_141db0f80 binds state 2's Cancel handler
// LAB_141db7280 (at 0x141db1281): it returns while 0 < the state-change delay +0x240 (COMISS, JC), else calls
// FUN_141db5360(logic, 1), SB's state change, which runs state 2's exit FUN_141db6680 (InvenClose) and sets the delay
// again. The logic's tick FUN_141db2960 counts the delay down (0x141db2a87). SB's input dispatcher FUN_141db2c60 runs
// no handler while the byte +0x340 is set. Lua asks (coop_equip_list_close); the stick hold's tick hook, which SB
// calls with the live logic, acts at its next call: the same checks as SB's Cancel, then SB's own state change.
constexpr uint64_t kSetState = 0x141db5360;  // void (logic, int state): SB's Equipment state change.
constexpr size_t kState = 0x1e8;             // int: the Equipment logic's state (FUN_141db5360 writes it).
constexpr size_t kStateDelay = 0x240;        // float: s before the next state change (LAB_141db7280 reads it).
constexpr size_t kInputOff = 0x340;          // byte: FUN_141db2c60 runs no input handler while it is set.
constexpr int kGridState = 1, kListState = 2; // FUN_141dc0110 sets 2 from 1 (a list opens); Cancel sets 1.
constexpr uint64_t kCloseWaitUs = 500000;    // An ask not acted on in 0.5 s is dropped (no Equipment tick meanwhile).
enum class Close : uint8_t { wait, act, drop };
// on: false after coop off. age_us: since Lua's ask. Acts only in state 2 with the delay run out, as SB's Cancel.
constexpr Close close_verdict(bool on, uint64_t age_us, int state, float delay, bool input_off) {
  if (!on || age_us > kCloseWaitUs || state != kListState)
    return Close::drop;
  if (input_off || !(delay <= 0.f)) // LAB_141db7280 returns while 0 < delay (a NaN too: COMISS unordered sets CF).
    return Close::wait;
  return Close::act;
}

constexpr uint64_t kGameMenu = 0x146f52f38;     // The FName global of UI_GameMenu (FUN_14076f4d0 fills it).
constexpr uint64_t kLeftTrigger = 0x146f52ee8;  // The FName global of UI_LeftTrigger (FUN_14076edf0 fills it).
constexpr uint64_t kRightTrigger = 0x146f52ef0; // The FName global of UI_RightTrigger (FUN_14076eea0 fills it).
constexpr uint64_t kFaceTop = 0x146f52eb8;      // The FName global of UI_FaceButton_Top (FUN_14076e9d0 fills it).
constexpr uint64_t kCancelName = 0x1424fb070;   // FName *(FName *out): SB's Cancel name, as both dispatchers ask it.
constexpr uint64_t kConfirmName = 0x1424fafc0;  // FName *(FName *out): SB's Confirm name (the salon's Apply), the same.
constexpr size_t kEventName = 0x28;             // The action event's FName.
constexpr size_t kEventPhase = 0x30;            // The action event's phase: 0 a press (FUN_141db2c60 acts only then).

} // namespace coop::equip_hold
