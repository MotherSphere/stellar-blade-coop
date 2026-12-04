// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO menu's Closet row opens SB's pause menu on its Equipment page (tab 1), where Stellar Closet lives
// (closet/wiring.lua's closet_open, closet/native.lua's M.pause_open_equip, closet/pause_open_game.inc's call).
// SB's pause key opens the menu through FUN_141fca5c0(UI manager): it builds a 0x80-byte request on its stack (vtable
// 0x145c0f6a0 at +0, zero but the tab at +0x18, which is the GameMenu_OpenShortCut setting, 1 by default) and calls
// FUN_141fcaa50(manager, &request, 0, 0, 0) at 0x141fca8d7, with no destructor after. FUN_141fcaa50 opens nothing: it
// returns while the manager's +0xc0 holds a request; it refuses unless the client may pause (FUN_141cd5e20) and photo
// mode is off (FUN_141add5a0's +0x38); else it writes 1 at +0xc0 and copies the request to +0xc8. The manager's tick
// (FUN_141fc9660) later runs FUN_141fcac70(manager, manager + 0xc8, ...), which opens the menu (type 0x51) and hands
// the request to the logic's FUN_141d90750, whose tab change FUN_141d926d0 reads the tab at +0x18 (0x141d926fa). With
// the menu already open FUN_141fcac70 closes it instead, so the call is made only with no pause menu open. With the
// menu open on another tab, SB's tab change by number FUN_141d91780(logic, tab) moves it to Equipment, as FUN_141b893a0
// and FUN_141fcac70 call it. 'opened' means only that SB took the request: its manager tick checks again
// (FUN_141fc9660, then FUN_141fcac70's own guard) and may still open nothing, which is SB's own behaviour. A request
// already waiting answers 'opened' only when its tab, which FUN_141fcaa50 copies from the request's +0x18 to the
// manager's +0xe0 (0x141fcab37, 0x141fcab3a), is Equipment. The addresses are for Stellar Blade's Steam build 26123051.
// This part has no Windows call; tests/native/closet/pause_open_test.cpp checks it.
#pragma once

#include <cstddef>
#include <cstdint>

namespace coop::pause_open {

constexpr uint64_t kAsk = 0x141fcaa50;       // SB's request to open the pause menu: (manager, request, 0, 0, 0).
constexpr uint64_t kAskVtable = 0x145c0f6a0; // The request's vtable, as FUN_141fca5c0 writes it (0x141fca86a).
constexpr size_t kAskSize = 0x80;            // The request: FUN_141fcaa50 reads it up to +0x7d.
constexpr size_t kAskTab = 0x18;             // int32: the tab the menu opens on (FUN_141d926d0 at 0x141d926fa).
constexpr size_t kPending = 0xc0;            // int32 in the UI manager: the waiting request, 1 for the pause menu.
constexpr size_t kPendingTab = 0xe0;         // int32 in the UI manager: the waiting request's tab (0x141fcab3a).
constexpr int32_t kEquipment = 1;            // SB's Equipment tab.
constexpr uint64_t kTabChange = 0x141d91780; // SB's tab change by number: (logic, tab), called at 0x141b895f7.
constexpr int32_t kMenuType = 0x51;          // The pause menu's UI type, as FUN_141fcaa50 finds it (FUN_141fc93f0).

// What coop_pause_open_equip hands Lua, as its result count: SB's request made, the menu already open (now on
// Equipment), locked (SB's tab lock, not playing, a request waiting or SB's own refusal) or off (not the pinned build,
// coop off, or after the part's fault).
enum class Open : uint8_t { opened = 1, shown = 2, locked = 3, off = 4 };
// What the game thread does: ask SB for the menu, change the open menu's tab, or nothing.
enum class Step : uint8_t { ask, enter, none };
struct Plan {
  Step step;
  Open answer;
};
// open: SB's pause menu is open with its live logic (current: its tab, lock: its tab lock byte); entry: the UI manager
// has a type 0x51 entry (FUN_141fc93f0), live or not; playing: the client in game and playing; pending: the manager's
// +0xc0 (1: a pause request already waiting for SB's UI tick); pending_tab: that request's tab, the manager's +0xe0.
inline Plan plan(bool open, bool entry, int32_t current, uint8_t lock, bool playing, int32_t pending,
                 int32_t pending_tab) {
  if (open) {
    if (current == kEquipment)
      return {Step::none, Open::shown};
    if (lock == 1) // FUN_141d926d0 refuses every tab change while it is 1 (0x141d926db).
      return {Step::none, Open::locked};
    return {Step::enter, Open::shown};
  }
  if (entry) // An entry with no live logic: SB's request would close it (FUN_141fcac70), so nothing is asked.
    return {Step::none, Open::locked};
  if (!playing)
    return {Step::none, Open::locked};
  if (pending == 1) // A request before SB's UI tick: ours opens Equipment; SB's pause key may open another tab.
    return {Step::none, pending_tab == kEquipment ? Open::opened : Open::locked};
  if (pending != 0)
    return {Step::none, Open::locked};
  return {Step::ask, Open::opened};
}
// The manager's +0xc0 after SB's request: 1 when SB took it, else SB refused it.
inline Open asked(int32_t pending) { return pending == 1 ? Open::opened : Open::locked; }

} // namespace coop::pause_open
