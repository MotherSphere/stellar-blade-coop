// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). After fight_worker_shared.inc: its swap_slot and
// Filter.
// The closet's hold on SB's Equipment and Hair Salon input (closet/equip_hold.h), all on the game thread: the first
// coop_equip_hold_* call on the pinned build before coop off swaps both logics' slot 14 for our hooks, both or neither,
// each by a compare-and-swap from the value the slot holds then: SB's function or another mod's hook
// (ui/pause_tab.h's may_swap, a shared piece). A hook asks decide under its own SEH latch and runs that value with the
// same arguments unless the verdict is held. Coop off and a fault give both slots back at the next coop_tick by a
// compare-and-swap from our hook only, so a mod that swapped in after us is never overwritten: our hook then stays in
// the chain and passes every action on. The level goes back to off. The stick hold (closet/equip_hold.h) swaps the
// Equipment logic's slot 9 the same way at the first coop_equip_sticks_* call, alone, with its own state and SEH latch;
// coop off and its fault give it back the same way. coop_equip_list_close swaps slot 9 the same way; its ask is read in
// that hook (SB's live logic) under its own latch, then SB's state change runs outside it. Its hook runs the slot's
// earlier value (SB's tick) each time, so a map change, a cutscene or photo mode (no Equipment page ticking) calls it
// not at all. The DLL is pinned, so a call still inside a hook after the give-back is safe. Nothing is logged here: the
// worker's log is not the game thread's, so Lua logs the exports' answer (closet/equip/page.lua).

namespace coop::pose {
namespace {
using LogicInput = void (*)(void *logic, void *event);   // FUN_141db2c60 and FUN_141e25f10: (logic, event).
// FUN_1424fb070 (Cancel) and FUN_1424fafc0 (Confirm): write the FName to out, return out.
using EquipHoldName = uint64_t *(*)(uint64_t *out);
std::atomic<uint8_t> equip_hold_level{0};                 // coop::equip_hold::Hold, Lua's last.
std::atomic<bool> equip_hold_top{false};                  // The top hold: the closet's own sort is on.
coop::equip_hold::TopPresses equip_top_presses;           // Its kept presses; game thread only (hooks and exports).
std::atomic<bool> equip_hold_live{false}, equip_hold_faulted{false};
std::atomic<uint64_t> equip_hold_fault_code{0}, equip_hold_fault_rva{0}, equip_hold_fault_address{0};
Filter equip_hold_state = Filter::untried; // The game thread's.

// The reads of the decision, from SB's own event in SB's own call: the event's FName against the four FName globals
// and the Cancel and Confirm names (0 when the level does not need one). A kept top press is counted.
__declspec(noinline) coop::equip_hold::Verdict equip_hold_decide(uintptr_t event, coop::equip_hold::Hold h,
                                                                 uint64_t cancel, uint64_t confirm) {
  using namespace coop::equip_hold;
  const auto global = [](uint64_t g) { return at<uint64_t>(base + (g - game::kImageBase)); };
  const Names names{global(kGameMenu), global(kLeftTrigger), global(kRightTrigger), cancel, confirm, global(kFaceTop)};
  const Action a = to_action(at<uint64_t>(event + kEventName), names);
  if (keeps_top(equip_hold_top, true, a)) {
    if (at<int32_t>(event + kEventPhase) == 0)
      equip_top_presses.add();
    return Verdict::held;
  }
  return decide(h, true, a);
}
// True when the action is kept from SB. Cancel's and Confirm's names are SB's own calls, outside the guard as SB makes
// them, each only at the level that needs it (Cancel: camera, Confirm: pick); all keeps every name but the pause key's.
bool equip_hold_keeps(void *event) {
  using namespace coop::equip_hold;
  const Hold h = static_cast<Hold>(equip_hold_level.load());
  if ((h == Hold::off && !equip_hold_top) || !equip_hold_live || equip_hold_faulted || blocked)
    return false;
  uint64_t cancel[2] = {}, confirm[2] = {}; // SB compares 8 bytes; 16 so a longer FName write stays in the buffer.
  if (h == Hold::camera)
    game_function<EquipHoldName>(kCancelName)(cancel);
  if (h == Hold::pick)
    game_function<EquipHoldName>(kConfirmName)(confirm);
  Verdict verdict = Verdict::pass;
  __try {
    verdict = equip_hold_decide(reinterpret_cast<uintptr_t>(event), h, cancel[0], confirm[0]);
  } __except (fault_filter(GetExceptionInformation(), equip_hold_fault_code, equip_hold_fault_rva,
                           equip_hold_fault_address)) {
    equip_hold_faulted = true;
    verdict = Verdict::pass;
  }
  return verdict == Verdict::held;
}
// What each slot 14 held before our hook (SB's dispatcher or another mod's hook), set before the swap: the hook calls
// it for every action it does not keep.
std::array<std::atomic<uint64_t>, 2> equip_hold_next{};
void equip_hold_equip(void *logic, void *event) { // In 0x145c285e0, the Equipment logic's slot 14.
  if (!equip_hold_keeps(event))
    reinterpret_cast<LogicInput>(equip_hold_next[0].load())(logic, event);
}
void equip_hold_salon(void *logic, void *event) { // In 0x145c31ee8, the Hair Salon logic's slot 14.
  if (!equip_hold_keeps(event))
    reinterpret_cast<LogicInput>(equip_hold_next[1].load())(logic, event);
}
uint64_t equip_hold_hook(size_t i) {
  return reinterpret_cast<uintptr_t>(i == 0 ? &equip_hold_equip : &equip_hold_salon);
}

using LogicTick = void (*)(void *logic, float dt); // FUN_141db2960: (logic, delta seconds).
std::atomic<bool> equip_sticks_on{false};          // The stick hold: Lua's camera mode is on.
std::atomic<bool> equip_sticks_live{false}, equip_sticks_faulted{false};
std::atomic<uint64_t> equip_sticks_fault_code{0}, equip_sticks_fault_rva{0}, equip_sticks_fault_address{0};
Filter equip_sticks_state = Filter::untried; // The game thread's.
// What slot 9 held before our hook (SB's tick or another mod's hook), set before the swap: the hook calls it each time.
std::atomic<uint64_t> equip_sticks_next{0};
// The singleton's right stick floats written 0 (FUN_1421343b0's global read, never the function: it would make one).
__declspec(noinline) void equip_sticks_zero() {
  using coop::equip_hold::kInputSingleton;
  coop::equip_hold::zero_sticks(reinterpret_cast<void *>(at<uintptr_t>(base + (kInputSingleton - game::kImageBase))));
}
// The list close Lua asked for (coop_equip_list_close, closet/equip_hold.h's close_verdict): its clock_us, 0 none.
// Game thread only. Its own SEH latch: a fault drops the ask and ends the close for the run, the stick hold kept.
uint64_t equip_close_asked = 0;
std::atomic<bool> equip_close_faulted{false};
std::atomic<uint64_t> equip_close_fault_code{0}, equip_close_fault_rva{0}, equip_close_fault_address{0};
using SetState = void (*)(void *logic, int state); // FUN_141db5360.
// SB's live logic (slot 9's this) read as SB's Cancel would. True when SB's state change is due. A map change, a
// cutscene or photo mode (no Equipment tick) lets the ask run out; coop off drops it.
__declspec(noinline) bool equip_close_try(void *logic) {
  using namespace coop::equip_hold;
  const uintptr_t p = reinterpret_cast<uintptr_t>(logic);
  const uint64_t now = clock_us();
  const Close c = close_verdict(!blocked, now >= equip_close_asked ? now - equip_close_asked : 0,
                                at<int32_t>(p + kState), at<float>(p + kStateDelay), at<uint8_t>(p + kInputOff) != 0);
  if (c == Close::wait)
    return false;
  equip_close_asked = 0;
  return c == Close::act;
}
// The verdict under the latch; SB's state change (FUN_141db5360: the old state's exit, +0x1e8, the new state's enter,
// +0x240) after it, as SB makes it, so a fault in SB's own handlers is never swallowed here.
void equip_close_tick(void *logic) {
  if (!equip_close_asked || equip_close_faulted)
    return;
  bool act = false;
  __try {
    act = equip_close_try(logic);
  } __except (fault_filter(GetExceptionInformation(), equip_close_fault_code, equip_close_fault_rva,
                           equip_close_fault_address)) {
    equip_close_faulted = true;
    equip_close_asked = 0;
    act = false;
  }
  if (act)
    game_function<SetState>(coop::equip_hold::kSetState)(logic, coop::equip_hold::kGridState);
}
void equip_sticks_tick(void *logic, float dt) { // In 0x145c285b8, the Equipment logic's slot 9.
  equip_close_tick(logic); // Before SB's tick, as SB's input dispatch runs its Cancel.
  if (coop::equip_hold::pauses_sticks(equip_sticks_on, !blocked) && equip_sticks_live && !equip_sticks_faulted) {
    __try {
      equip_sticks_zero();
    } __except (fault_filter(GetExceptionInformation(), equip_sticks_fault_code, equip_sticks_fault_rva,
                             equip_sticks_fault_address)) {
      equip_sticks_faulted = true;
    }
  }
  reinterpret_cast<LogicTick>(equip_sticks_next.load())(logic, dt);
}
// Once a run: slot 9 ours by a compare-and-swap from the value it holds then (SB's tick or another mod's hook).
void equip_sticks_install() {
  using coop::equip_hold::kEquipTick;
  equip_sticks_state = Filter::refused;
  const uint64_t hook = reinterpret_cast<uintptr_t>(&equip_sticks_tick);
  const uint64_t next = *reinterpret_cast<const volatile uint64_t *>(base + (kEquipTick.slot - game::kImageBase));
  if (!coop::pause_tab::may_swap(next, hook))
    return; // 0 or our hook already: left as it is.
  equip_sticks_next = next; // Before the swap: the hook calls it from its first call.
  uint64_t held = 0;
  if (!swap_slot(kEquipTick.slot, next, hook, held) || held != next)
    return;
  equip_sticks_state = Filter::on;
  equip_sticks_live = true;
}
// Each coop_tick: after coop off or its fault, the hold off and slot 9 back, once.
void equip_sticks_give_back() {
  if (!(blocked || equip_sticks_faulted) || equip_sticks_state != Filter::on)
    return;
  equip_sticks_live = false;
  equip_sticks_on = false;
  equip_close_asked = 0;
  equip_sticks_state = Filter::off;
  // Not ours any more (another mod swapped in after us): left, our hook passes every call on.
  uint64_t held = 0;
  swap_slot(coop::equip_hold::kEquipTick.slot, reinterpret_cast<uintptr_t>(&equip_sticks_tick), equip_sticks_next,
            held);
}

// Once a run: both slots ours, or neither (a refused second swap puts the first back).
void equip_hold_install() {
  using coop::equip_hold::kSlots;
  equip_hold_state = Filter::refused;
  for (size_t i = 0; i < kSlots.size(); ++i) {
    const uint64_t next = *reinterpret_cast<const volatile uint64_t *>(base + (kSlots[i].slot - game::kImageBase));
    if (!coop::pause_tab::may_swap(next, equip_hold_hook(i)))
      return; // 0 or our hook already: left as it is.
    equip_hold_next[i] = next; // Before the swap: the hook calls it from its first call.
  }
  uint64_t held = 0;
  if (!swap_slot(kSlots[0].slot, equip_hold_next[0], equip_hold_hook(0), held) || held != equip_hold_next[0])
    return;
  if (!swap_slot(kSlots[1].slot, equip_hold_next[1], equip_hold_hook(1), held) || held != equip_hold_next[1]) {
    swap_slot(kSlots[0].slot, equip_hold_hook(0), equip_hold_next[0], held);
    return;
  }
  equip_hold_state = Filter::on;
  equip_hold_live = true;
}
// Each coop_tick: after coop off or a fault, the level off and the slots back, once.
void equip_hold_tick() {
  equip_sticks_give_back();
  if (!(blocked || equip_hold_faulted) || equip_hold_state != Filter::on)
    return;
  equip_hold_live = false;
  equip_hold_level = 0;
  equip_hold_top = false;
  equip_top_presses.hold(false);
  equip_hold_state = Filter::off;
  // A slot not ours any more (another mod swapped in after us) is left: our hook passes every action on.
  uint64_t held = 0;
  for (size_t i = 0; i < coop::equip_hold::kSlots.size(); ++i)
    swap_slot(coop::equip_hold::kSlots[i].slot, equip_hold_hook(i), equip_hold_next[i], held);
}
} // namespace

// coop_equip_hold_*'s answer: 1 the level is set, 2 off (not the pinned build, coop off, a slot that would not swap or
// after a fault: SB gets every action).
int equip_hold_set(coop::equip_hold::Hold h) {
  if (!game_pinned || blocked || equip_hold_faulted)
    return 2;
  if (equip_hold_state == Filter::untried)
    equip_hold_install();
  if (equip_hold_state != Filter::on)
    return 2;
  equip_hold_level = static_cast<uint8_t>(h);
  return 1;
}
// coop_equip_top_on and _off's answer, as equip_hold_set's: 1 the top hold is set (on and off drop the presses not
// read), 2 off.
int equip_top_set(bool on) {
  if (!game_pinned || blocked || equip_hold_faulted)
    return 2;
  if (equip_hold_state == Filter::untried)
    equip_hold_install();
  if (equip_hold_state != Filter::on)
    return 2;
  equip_hold_top = on;
  equip_top_presses.hold(on); // On or off: the presses counted before are dropped.
  return 1;
}
// coop_equip_sticks_on and _off's answer, as equip_hold_set's: 1 the stick hold is set, 2 off.
int equip_sticks_set(bool on) {
  if (!game_pinned || blocked || equip_sticks_faulted)
    return 2;
  if (equip_sticks_state == Filter::untried)
    equip_sticks_install();
  if (equip_sticks_state != Filter::on)
    return 2;
  equip_sticks_on = on;
  return 1;
}
// coop_equip_list_close's answer: 1 SB's list close is asked (SB's next Equipment tick acts in state 2 once its delay
// ran out, within kCloseWaitUs), 2 off (not the pinned build, coop off, slot 9 refused or after a fault). The first ask
// swaps slot 9 as the stick hold's first call does.
int equip_close_ask() {
  if (!game_pinned || blocked || equip_sticks_faulted || equip_close_faulted)
    return 2;
  if (equip_sticks_state == Filter::untried)
    equip_sticks_install();
  if (equip_sticks_state != Filter::on)
    return 2;
  equip_close_asked = clock_us();
  if (!equip_close_asked)
    equip_close_asked = 1; // 0 means none.
  return 1;
}
// coop_equip_top_read's answer: 2 + the kept top presses since the last read (0 to kTopRead, the rest kept), 1 off.
int equip_top_read() {
  if (!game_pinned || blocked || equip_hold_faulted || equip_hold_state != Filter::on)
    return 1;
  return 2 + equip_top_presses.read();
}
} // namespace coop::pose
