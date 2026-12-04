// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// The closet's open of SB's pause menu on its Equipment page (closet/pause_open.h) for coop_pause_open_equip, on the
// game thread. The reads (the client and its UI manager as ui_reads gives them, the open menu's logic as
// ui/pause_tab_game.inc's pause_tab_menu finds it) run under this part's latch. SB's calls run outside it, as SB makes
// them. A map change or a title screen reads as not playing; a cutscene and photo mode are SB's own refusals inside
// FUN_141fcaa50, read back from the manager's +0xc0. 'opened' is SB taking the request: its next UI tick may still
// refuse (SB's own behaviour), so the menu can stay shut. After coop off the export answers off before any read.

namespace coop::pose {
namespace {
std::atomic<bool> pause_open_faulted{false}; // The latch: off for the run after a fault of the reads.
std::atomic<uint64_t> pause_open_fault_code{0}, pause_open_fault_rva{0}, pause_open_fault_address{0};
// FUN_141fcaa50 (manager, request, force: 0, tab now: 0, flag: 0), as the pause key's FUN_141fca5c0 calls it.
using PauseAsk = void (*)(void *manager, void *request, uint8_t force, uint8_t tab_now, uint8_t flag);
using TabChange = void (*)(void *logic, int32_t tab); // FUN_141d91780.

coop::pause_open::Open pause_open_equip() {
  using namespace coop::pause_open;
  if (pause_open_faulted)
    return Open::off;
  uintptr_t manager = 0, logic = 0, entry = 0;
  int32_t current = 0, pending = 0, pending_tab = 0;
  uint8_t lock = 0;
  bool playing = false;
  __try {
    const devinfo::Reads r = ui_reads();
    playing = devinfo::refuse(r, true) == devinfo::Why::none; // Client, manager, in game, playing.
    if (playing) {
      manager = r.manager;
      pending = at<int32_t>(manager + kPending);
      pending_tab = at<int32_t>(manager + kPendingTab); // The waiting request's tab (FUN_141fcaa50 at 0x141fcab3a).
      // The type 0x51 entry as FUN_141fcaa50 finds it: one with no live logic is never asked over.
      entry = reinterpret_cast<uintptr_t>(game_function<FindUi>(devinfo::kFindUi)(reinterpret_cast<void *>(manager),
                                                                                kMenuType));
    }
    logic = pause_tab_menu();
    if (logic) {
      current = at<int32_t>(logic + coop::pause_tab::kCurrent);
      lock = at<uint8_t>(logic + coop::pause_tab::kLock);
    }
  } __except (fault_filter(GetExceptionInformation(), pause_open_fault_code, pause_open_fault_rva,
                           pause_open_fault_address)) {
    pause_open_faulted = true;
  }
  if (pause_open_faulted)
    return Open::off;
  const Plan p = plan(logic != 0, entry != 0, current, lock, playing, pending, pending_tab);
  if (p.step == Step::enter)
    game_function<TabChange>(kTabChange)(reinterpret_cast<void *>(logic), kEquipment);
  if (p.step != Step::ask)
    return p.answer;
  // The request as FUN_141fca5c0 fills it: the vtable, the tab, every other byte 0 (its arrays empty: nothing to free).
  alignas(8) uint8_t request[kAskSize] = {};
  const uint64_t vtable = base + (kAskVtable - game::kImageBase);
  std::memcpy(request, &vtable, sizeof vtable);
  std::memcpy(request + kAskTab, &kEquipment, sizeof kEquipment);
  game_function<PauseAsk>(kAsk)(reinterpret_cast<void *>(manager), request, 0, 0, 0);
  __try {
    pending = at<int32_t>(manager + kPending);
  } __except (fault_filter(GetExceptionInformation(), pause_open_fault_code, pause_open_fault_rva,
                           pause_open_fault_address)) {
    pause_open_faulted = true;
  }
  return pause_open_faulted ? Open::off : asked(pending);
}
} // namespace
} // namespace coop::pose
