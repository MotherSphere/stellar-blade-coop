// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// The pause menu's Online and Shop tabs (ui/pause_tab.h): the hook in the GameMenu logic's input slot, SB's own close
// for coop_pause_close, the entry into tab 9 or 10 for coop_pause_enter and coop_pause_enter_shop and the tab read for
// coop_pause_page, on the game thread. pause_tab_worker.inc swaps the hook in and out; coop_pad hands its open to Lua as the pad's event 12.

namespace coop::pose {
namespace {
using GameMenuInput = void (*)(void *logic, void *event);
// pause_tab_want: Lua's pausetab on or off (on until Lua says off). pause_tab_live: the slot is ours.
// pause_tab_faulted: the hook's latch, every call straight on from then.
std::atomic<bool> pause_tab_want{true}, pause_tab_live{false}, pause_tab_faulted{false};
// pause_tab_asked: the tab (9 or 10) of an open waiting for coop_pad, 0 for none. pause_tab_target: the tab of the last
// open coop_pad handed on, for coop_pause_asked.
std::atomic<int32_t> pause_tab_asked{0}, pause_tab_target{0};
std::atomic<uint32_t> pause_tab_opens{0}, pause_tab_held{0}; // This run's, for the worker's lines.
// What the slot held before our hook (SB's input or another mod's hook), set by the worker before its swap: the hook
// calls it for every action it does not take.
std::atomic<uint64_t> pause_tab_next{0};
// The last RB on SB's tab 8 or LB on its tab 1 that went to SB, where SBO's page could have opened, for the worker's
// line: how many this run << 32 | the tab << 24 | the lock byte << 16 | the enabled count << 8 | 1 for RB.
std::atomic<uint64_t> pause_tab_passed{0};
std::atomic<uint64_t> pause_tab_fault_code{0}, pause_tab_fault_rva{0}, pause_tab_fault_address{0};
coop::pause_tab::Gate pause_tab_gate; // The game thread's only: SB calls the slot there.

// The reads the decision needs, from SB's own live logic and event in SB's own call: the tab shown, the enabled list,
// the tab lock and the action, compared with the three FName globals slot 14 compares it with besides Back's (a
// NAME_None global, before SB filled it, matches nothing).
__declspec(noinline) coop::pause_tab::Verdict pause_tab_decide(uintptr_t logic, uintptr_t event) {
  using namespace coop::pause_tab;
  const uint64_t name = at<uint64_t>(event + kEventName);
  const auto is = [name](uint64_t global) { return name && name == at<uint64_t>(base + (global - game::kImageBase)); };
  const Action action = is(kRightShoulder) ? Action::right_shoulder
                        : is(kLeftShoulder) ? Action::left_shoulder
                        : is(kGameMenu)     ? Action::passes
                                            : Action::other;
  const int32_t current = at<int32_t>(logic + kCurrent), count = at<int32_t>(logic + kEnabledCount);
  const uint8_t lock = at<uint8_t>(logic + kLock);
  const Verdict verdict =
      pause_tab_gate.decide(current, at<const int32_t *>(logic + kEnabled), count, lock, action, GetTickCount64());
  const bool rb = action == Action::right_shoulder;
  if (verdict == Verdict::pass && ((rb && current == 8) || (action == Action::left_shoulder && current == 1)))
    pause_tab_passed = ((pause_tab_passed.load() >> 32) + 1) << 32 | uint64_t(uint8_t(current)) << 24 |
                       uint64_t(lock) << 16 | uint64_t(uint8_t(count)) << 8 | (rb ? 1 : 0);
  return verdict;
}
// The slot's target once swapped. An open marks its tab for coop_pad and returns, a drop returns, a held action (on
// tab 9 or 10, anything but the shoulders and the pause key: Back, which Lua takes, or a name SB ignores there)
// returns and is counted, anything else (every other action, pausetab off, a fault) runs what the slot held before
// ours with the same arguments, outside the guard.
void pause_tab_input(void *logic, void *event) {
  using coop::pause_tab::Verdict;
  if (pause_tab_live && pause_tab_want && !pause_tab_faulted) {
    Verdict verdict = Verdict::pass;
    __try {
      verdict = pause_tab_decide(reinterpret_cast<uintptr_t>(logic), reinterpret_cast<uintptr_t>(event));
    } __except (fault_filter(GetExceptionInformation(), pause_tab_fault_code, pause_tab_fault_rva,
                             pause_tab_fault_address)) {
      pause_tab_faulted = true;
    }
    if (verdict == Verdict::open) {
      pause_tab_asked = pause_tab_gate.target();
      ++pause_tab_opens;
      return;
    }
    if (verdict == Verdict::held)
      ++pause_tab_held;
    if (verdict == Verdict::drop || verdict == Verdict::held)
      return;
  }
  reinterpret_cast<GameMenuInput>(pause_tab_next.load())(logic, event);
}

using MenuClose = void (*)(void *logic, uint8_t photo); // FUN_141d90b80; photo mode's close passes 1.
// The open pause menu's logic, found as SB's pause key finds it (debug_game.inc's UI calls): the UI manager's open
// entry of type 0x51, its logic at +0x60, checked by its vtable. 0 when SB has no pause menu open.
__declspec(noinline) uintptr_t pause_tab_menu() {
  using namespace coop::pause_tab;
  const devinfo::Reads r = ui_reads();
  if (devinfo::refuse(r, false) != devinfo::Why::none)
    return 0;
  const auto entry = reinterpret_cast<uintptr_t>(
      game_function<FindUi>(devinfo::kFindUi)(reinterpret_cast<void *>(r.manager), kMenuType));
  const uintptr_t logic = entry ? at<uintptr_t>(entry + kEntryLogic) : 0;
  return game::plausible(logic) && at<uintptr_t>(logic) == base + (kLogic - game::kImageBase) ? logic : 0;
}
// Lua's close (coop_pause_close, on the pinned build only): the lookup under the hook's latch, then SB's own close
// outside it, as SB calls it.
coop::pause_tab::Close pause_tab_close() {
  using coop::pause_tab::Close;
  if (pause_tab_faulted)
    return Close::off;
  uintptr_t logic = 0;
  __try {
    logic = pause_tab_menu();
  } __except (fault_filter(GetExceptionInformation(), pause_tab_fault_code, pause_tab_fault_rva,
                           pause_tab_fault_address)) {
    pause_tab_faulted = true;
  }
  if (pause_tab_faulted)
    return Close::off;
  if (!logic)
    return Close::none;
  game_function<MenuClose>(coop::pause_tab::kClose)(reinterpret_cast<void *>(logic), 0);
  return Close::closed;
}

using PageCall = void (*)(void *self); // A page's deactivate: SB's call at 0x141d9284d sets rcx only.
// Lua's entry into tab 9 or 10 (coop_pause_enter, coop_pause_enter_shop, on the pinned build before coop off): the
// reads under the hook's latch, then what FUN_141d926d0 does for the tab it leaves, the shown page's deactivate outside
// the guard as SB calls it, then the 4-byte write of the tab under the latch. A page SB never mapped, or one with no deactivate, is skipped as
// SB skips it.
coop::pause_tab::Enter pause_tab_enter(int32_t tab) {
  using namespace coop::pause_tab;
  if (pause_tab_faulted)
    return Enter::off;
  uintptr_t logic = 0, page = 0, deactivate = 0;
  int32_t current = 0;
  uint8_t lock = 0;
  __try {
    logic = pause_tab_menu();
    if (logic) {
      current = at<int32_t>(logic + kCurrent);
      lock = at<uint8_t>(logic + kLock);
      if (current != tab && lock != 1 && (page = page_of(logic, current)) != 0)
        deactivate = at<uintptr_t>(at<uintptr_t>(page + kPageCalls) + kDeactivate);
    }
  } __except (fault_filter(GetExceptionInformation(), pause_tab_fault_code, pause_tab_fault_rva,
                           pause_tab_fault_address)) {
    pause_tab_faulted = true;
  }
  if (pause_tab_faulted)
    return Enter::off;
  if (!logic)
    return Enter::none;
  if (current == tab)
    return Enter::shown;
  if (lock == 1) // FUN_141d926d0 refuses every tab change while it is 1.
    return Enter::locked;
  if (deactivate)
    reinterpret_cast<PageCall>(deactivate)(reinterpret_cast<void *>(page + kPageCalls));
  __try {
    std::memcpy(reinterpret_cast<void *>(logic + kCurrent), &tab, sizeof tab);
  } __except (fault_filter(GetExceptionInformation(), pause_tab_fault_code, pause_tab_fault_rva,
                           pause_tab_fault_address)) {
    pause_tab_faulted = true;
  }
  return pause_tab_faulted ? Enter::off : Enter::entered;
}
// Lua's poll while its page shows (coop_pause_page): the open pause menu's tab, ui/pause_tab.h's Tab past 1 to 10.
int pause_tab_tab() {
  using namespace coop::pause_tab;
  if (pause_tab_faulted)
    return int(Tab::off);
  uintptr_t logic = 0;
  int32_t current = 0;
  __try {
    logic = pause_tab_menu();
    if (logic)
      current = at<int32_t>(logic + kCurrent);
  } __except (fault_filter(GetExceptionInformation(), pause_tab_fault_code, pause_tab_fault_rva,
                           pause_tab_fault_address)) {
    pause_tab_faulted = true;
  }
  if (pause_tab_faulted)
    return int(Tab::off);
  return logic ? tab_answer(current) : int(Tab::none);
}
} // namespace
} // namespace coop::pose
