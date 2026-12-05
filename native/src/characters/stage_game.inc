// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// SB's menu stage for the character creator (characters/stage.h): the game calls of coop_stage_enter,
// coop_stage_leave, coop_stage_state, coop_stage_dress and coop_tick's stage pass, on the game thread, behind the
// stage's fault latch. After freeze_game_shared.inc: its MakeName.

namespace coop::pose {
namespace {
using StageRegistry = uintptr_t (*)();                         // kRegistry, FUN_141a98bc0: makes it when null.
using StageTag = uint64_t *(*)(uint64_t *out);                 // kTag, FUN_141fcfc70: the 8-byte FName, out returned.
using StageFind = uintptr_t (*)(uintptr_t owner, const uint64_t *tag); // kFind, FUN_1425ce8b0.
using StageWrapper = void (*)(uintptr_t singleton, const uint64_t *tag); // kEnter FUN_1422aa200, kLeave FUN_1422aa2a0.
using StageHlod = void (*)(uint8_t value, int32_t priority);    // kHlod, 0x142330020 (jumps to FUN_14c72f430).
using StageScan = void (*)(uintptr_t object, int32_t mode, bool on, bool flag, float time); // kScan, FUN_1425b4a40.
using StageDress = void (*)(const uint64_t *tag, uint32_t filter, uint8_t a, bool b); // kDress, FUN_141cab890.
using StageHud = void (*)(const uint64_t *key, bool visible); // kHud, FUN_141fca0f0.
coop::stage::Machine stage_machine; // The game thread's only.
std::atomic<bool> stage_faulted{false};
std::atomic<uint32_t> stage_repairs{0}; // stage_machine's count, for the worker's line.
std::atomic<uint64_t> stage_fault_code{0}, stage_fault_rva{0}, stage_fault_address{0};
uint64_t stage_next_ms = 0;
uint64_t stage_hud_name = 0; // FName "SBOCreator" (ComparisonIndex, Number), our key in SB's HUD set, made once.
// SB's calls as the menu makes them: the singleton and the tag are taken again at each call, never kept.
struct StageGame {
  static uintptr_t singleton() { return game_function<StageRegistry>(coop::stage::kRegistry)(); }
  static uint64_t tag() {
    uint64_t name = 0;
    game_function<StageTag>(coop::stage::kTag)(&name);
    return name;
  }
  uintptr_t world() { return at<uintptr_t>(base + (coop::stage::kWorld - game::kImageBase)); }
  coop::stage::Studio look() {
    using namespace coop::stage;
    const uintptr_t one = singleton();
    const uintptr_t owner = game::plausible(one) ? at<uintptr_t>(one + kOwner) : 0;
    if (!game::plausible(owner)) // The wrappers skip the lookup on a null owner.
      return {};
    const uint64_t name = tag();
    const uintptr_t studio = game_function<StageFind>(kFind)(owner, &name);
    if (!game::plausible(studio))
      return {};
    return {true, at<int32_t>(studio + kState), at<int32_t>(studio + kRemain)};
  }
  void enter() { wrapper(coop::stage::kEnter); }
  // SB's menu open's own call after its enter (0x141f8965e): (tag, 0, 0, 0).
  void dress() {
    const uint64_t name = tag();
    game_function<StageDress>(coop::stage::kDress)(&name, 0, 0, false);
  }
  // kHud calls the client getter FUN_141a987d0, which allocates the client when its global is null: no call before
  // the client is there (online/lobby/hud_game.inc's check). A name the game could not make ("None") is never sent.
  __declspec(noinline) static void hud(bool hide) { // Out of line: stage_call's second guard catches it.
    if (!game::plausible(at<uintptr_t>(base + (slot::kClient - game::kImageBase))))
      return;
    if (!stage_hud_name) {
      const NameView name{L"SBOCreator", 10, false};
      game_function<MakeName>(kMakeName)(&stage_hud_name, &name, 1, 0); // 1: FNAME_Add.
      if (!stage_hud_name)
        return;
    }
    game_function<StageHud>(coop::stage::kHud)(&stage_hud_name, !hide);
  }
  void leave() { wrapper(coop::stage::kLeave); }
  void hlod() { game_function<StageHlod>(coop::stage::kHlod)(1, 0); } // The finalizer's own call.
  // The finalizer's count-out of the studio's scan effect mode (0x1424c6d17 to 0x1424c6d47): the registry owner at
  // +0x58, its scan effect object at +0x30, each skipped when null as SB does.
  void scan() {
    using namespace coop::stage;
    const uintptr_t one = singleton();
    const uintptr_t owner = game::plausible(one) ? at<uintptr_t>(one + kOwner) : 0;
    const uintptr_t object = game::plausible(owner) ? at<uintptr_t>(owner + kScanOwner) : 0;
    if (game::plausible(object))
      game_function<StageScan>(kScan)(object, kScanMode, false, false, 0.0f);
  }
  static void wrapper(uint64_t address) {
    const uintptr_t one = singleton();
    if (!game::plausible(one)) // Both wrappers read +0x58 first.
      return;
    const uint64_t name = tag();
    game_function<StageWrapper>(address)(one, &name);
  }
};
enum class StageOp : uint8_t { enter, leave, state, dress, tick };
// Out of line: the guard's __try catches a fault only in a function it calls.
__declspec(noinline) coop::stage::Answer stage_run(StageOp op) {
  StageGame g;
  coop::stage::Answer answer = coop::stage::Answer::idle;
  switch (op) {
  case StageOp::enter: answer = stage_machine.enter(g, blocked); break;
  case StageOp::leave: answer = stage_machine.leave(g); break;
  case StageOp::state: answer = stage_machine.state(g); break;
  case StageOp::dress: answer = stage_machine.dress(g); break;
  case StageOp::tick: stage_machine.tick(g, blocked); break;
  }
  stage_repairs = stage_machine.repairs();
  return answer;
}
// Each call under the stage's latch. The first fault turns the stage off for the run. The only game call after it is
// one try to take our key out of SB's HUD set, so the HUD does not stay hidden for the run.
coop::stage::Answer stage_call(StageOp op) {
  if (stage_faulted)
    return coop::stage::Answer::off;
  coop::stage::Answer answer = coop::stage::Answer::off;
  __try {
    answer = stage_run(op);
  } __except (fault_filter(GetExceptionInformation(), stage_fault_code, stage_fault_rva, stage_fault_address)) {
    stage_faulted = true;
  }
  if (!stage_faulted)
    return answer;
  stage_machine.fault();
  if (stage_machine.hiding() && stage_hud_name) {
    __try {
      StageGame::hud(false);
    } __except (passed_on(GetExceptionCode()) ? EXCEPTION_CONTINUE_SEARCH : EXCEPTION_EXECUTE_HANDLER) {
    }
  }
  return coop::stage::Answer::off;
}
bool stage_holding() { return stage_machine.holding(); }
// coop_tick's pass, each kTickMs while the DLL holds the stage: the repair after a map change. After coop off it also
// sends the leave once the view switch is done.
void stage_tick() {
  if (!stage_machine.holding())
    return;
  const uint64_t now = GetTickCount64();
  if (now < stage_next_ms)
    return;
  stage_next_ms = now + coop::stage::kTickMs;
  stage_call(StageOp::tick);
}
} // namespace
} // namespace coop::pose
