// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). After fight_worker_shared.inc (swap_slot) and
// pose_game_shared.inc (clock_us, base); before online/mmo/bodies/bodies_game.inc, which feeds it.
// The realm bodies' notify gate (DESIGN 10.10, online/mmo/bodies/notify.h) in SB: both HandleNotify slots and the
// vibration state's begin slot swapped to ours by compare-and-swap from SB's value only (another value: left, one log
// line), given back only where ours still sits, at coop off and after the bodies' fault. Each hook answers as SB's own
// code while the gate is off or its owner is no realm body. A fault inside a hook turns the gate off for the run.
//
// Game facts (Ghidra, build 26123051, each read twice for S6):
// - TriggerSingleAnimNotify FUN_143fa1710(anim instance, const FAnimNotifyEvent *event): a state notify (event +0x50)
//   returns first; then CALL [vtable +0x2f8] HandleNotify(instance, event): true skips the notify (0x143fa1737). A
//   notify with a class (event +0x48) then needs its mesh (instance +0x20) vtable +0x9f8 to return true (0x143fa1761)
//   before its Notify (vtable +0x270) runs with that mesh. USkeletalMeshComponent's vtable 0x1463ef0b0 (its
//   constructor 0x144112010) holds 0x140e34500 there: MOV AL,1; RET. A realm body's engine mesh passes it.
// - HandleNotify: UAnimInstance's vtable 0x145947b70 +0x2f8 = slot 0x145947e68 and the single-node instance's vtable
//   0x1463c5090 +0x2f8 = slot 0x1463c5388 both hold the stub 0x140e43a70: 32 c0 c3 (XOR AL,AL; RET). 0x1463c5090 is
//   UAnimSingleNodeInstance's: its class getter 0x143fb8790 ("AnimSingleNodeInstance", the class PlayAnimation's body
//   0x14411b6b0 checks) registers the constructor thunk 0x1446e5f80 (JMP 0x153114700), which stores that vtable.
// - The notify classes by vtable, each set by the constructor its class getter names: SBAnimNotify_Vibration
//   0x145c61050 (getter 0x142657620, constructor 0x142658950), SBAnimNotify_FootStep 0x145c51940 (0x142656120,
//   0x142658780), AnimNotify_PlaySound 0x1463c30e8 (0x1446dc450, 0x1446e04b0), AnimNotify_PlayNiagaraEffect
//   0x1459cf5e8 (0x14116ef50, 0x14116f610). Each Notify is at vtable +0x270; FootStep's 0x142019370 reads the mesh's
//   owner at +0xb0 (0x1420194a0).
// - SBAnimNotifyState_Vibration: vtable 0x145c60840 (class getter 0x142658f90, constructor 0x14266e6c0); its
//   NotifyBegin slot +0x270 = 0x145c60ab0 holds 0x142028b80(state, mesh, anim, float total duration).
namespace coop::pose {
namespace {
constexpr uint64_t kRealmHandleSlotA = 0x145947e68, kRealmHandleSlotB = 0x1463c5388; // HandleNotify slots.
constexpr uint64_t kRealmHandleStub = 0x140e43a70;                                    // XOR AL,AL; RET.
constexpr uint64_t kRealmVibrationSlot = 0x145c60ab0, kRealmVibrationBegin = 0x142028b80; // Its slot, SB's value.
constexpr uint64_t kRealmNotifyVibration = 0x145c61050, kRealmNotifyFootStep = 0x145c51940,
                   kRealmNotifySound = 0x1463c30e8, kRealmNotifyNiagara = 0x1459cf5e8; // Notify vtables.
constexpr size_t kRealmEventNotify = 0x48, kRealmNotifyMesh = 0x20, kRealmMeshOwner = 0xb0;
using RealmStateBegin = void (*)(uint64_t state, uint64_t mesh, uint64_t anim, float duration);

coop::mmo::bodies::Sets realm_gate;
coop::mmo::bodies::FootRing realm_feet;
std::atomic<bool> realm_gate_on{false}, realm_bodies_faulted{false}, realm_bodies_hooked{false};
std::atomic<uint64_t> realm_bodies_fault_code{0}, realm_bodies_fault_rva{0}, realm_bodies_fault_address{0};
std::atomic<uint32_t> realm_gate_swallowed{0}, realm_count_audible{0};
std::atomic<uint32_t> realm_gate_calls{0}; // Each notify the gate looked at (the bench line's gate=).
std::atomic<uint32_t> realm_hooks_held{0}; // Bit 0, 1 the HandleNotify slots, bit 2 the vibration slot.
std::atomic<uint64_t> realm_notify_refused{0}; // The value a refused slot held (the first refusal), for the log.

bool realm_handle_notify(uint64_t instance, uint64_t event) {
  if (!realm_gate_on.load(std::memory_order_relaxed))
    return false; // The stub's answer.
  realm_gate_calls.fetch_add(1, std::memory_order_relaxed);
  bool swallow = false;
  __try {
    const uint64_t mesh = at<uint64_t>(instance + kRealmNotifyMesh);
    const uint64_t owner = game::plausible(mesh) ? at<uint64_t>(mesh + kRealmMeshOwner) : 0;
    const uint64_t notify = at<uint64_t>(event + kRealmEventNotify);
    const uint64_t vtable = game::plausible(notify) ? at<uint64_t>(notify) : 0;
    swallow = coop::mmo::bodies::gate(owner, notify, vtable, realm_gate, realm_feet, clock_us()) ==
              coop::mmo::bodies::Gate::swallow;
  } __except (fault_filter(GetExceptionInformation(), realm_bodies_fault_code, realm_bodies_fault_rva,
                           realm_bodies_fault_address)) {
    realm_gate_on = false;
    realm_bodies_faulted = true;
  }
  if (swallow)
    ++realm_gate_swallowed;
  return swallow;
}
void realm_vibration_begin(uint64_t state, uint64_t mesh, uint64_t anim, float duration) {
  bool ours = false;
  if (realm_gate_on.load(std::memory_order_relaxed)) {
    __try {
      const uint64_t owner = game::plausible(mesh) ? at<uint64_t>(mesh + kRealmMeshOwner) : 0;
      ours = owner && coop::mmo::bodies::notify_detail::in(realm_gate.bodies, realm_gate.n_bodies, owner);
    } __except (EXCEPTION_EXECUTE_HANDLER) {
      ours = false;
    }
  }
  if (!ours) // Her pad never rumbles from a stranger; anything else runs SB's own.
    game_function<RealmStateBegin>(kRealmVibrationBegin)(state, mesh, anim, duration);
}

// The three slots swapped to ours (on) or given back (off), each by compare-and-swap through notify.h's swap and
// restore. A slot that held another value is left as it is (one log line through realm_bodies_lines). After a refused
// swap no slot is tried again this run.
void realm_notify_hook(bool on) {
  if (on && realm_notify_refused)
    return;
  struct One {
    uint64_t slot, sb, ours;
  };
  const uint64_t stub = base + (kRealmHandleStub - game::kImageBase);
  const uint64_t handle = reinterpret_cast<uint64_t>(&realm_handle_notify);
  const One slots[3] = {{kRealmHandleSlotA, stub, handle},
                        {kRealmHandleSlotB, stub, handle},
                        {kRealmVibrationSlot, base + (kRealmVibrationBegin - game::kImageBase),
                         reinterpret_cast<uint64_t>(&realm_vibration_begin)}};
  if (on) {
    realm_gate.kinds = {base + (kRealmNotifyVibration - game::kImageBase),
                        base + (kRealmNotifyFootStep - game::kImageBase),
                        base + (kRealmNotifySound - game::kImageBase), base + (kRealmNotifyNiagara - game::kImageBase)};
  }
  for (uint32_t i = 0; i < 3; ++i) {
    const One &s = slots[i];
    uint64_t held = 0;
    const auto cas = [&s, &held](uint64_t from, uint64_t to) {
      return swap_slot(s.slot, from, to, held) ? held : ~uint64_t(0);
    };
    const bool mine = realm_hooks_held & (1u << i);
    if (on && !mine) {
      if (coop::mmo::bodies::swap(cas, s.sb, s.ours))
        realm_hooks_held |= 1u << i;
      else if (!realm_notify_refused)
        realm_notify_refused = held ? held : 1;
    } else if (!on && mine) {
      if (!coop::mmo::bodies::restore(cas, s.ours, s.sb) && !realm_notify_refused)
        realm_notify_refused = held ? held : 1; // Another hook sits on ours: ours stays (it answers as SB's code).
      realm_hooks_held &= ~(1u << i);
    }
  }
  realm_bodies_hooked = on && realm_hooks_held;
  realm_gate_on = on && realm_hooks_held && !realm_bodies_faulted;
}

// The bodies of this frame into the gate: every realm body actor, then the audible ones (rules.h).
void realm_gate_sets(const coop::mmo::bodies::Body *bodies, size_t n, const coop::mmo::bodies::View &view) {
  namespace mb = coop::mmo::bodies;
  n = std::min(n, mb::kGateBodies);
  for (size_t i = 0; i < n; ++i)
    realm_gate.bodies[i].store(bodies[i].actor, std::memory_order_relaxed);
  realm_gate.n_bodies.store(uint8_t(n), std::memory_order_release);
  std::array<uint64_t, mb::kAudible> heard{};
  const size_t k = mb::audible(bodies, n, view, heard);
  for (size_t i = 0; i < k; ++i)
    realm_gate.audible[i].store(heard[i], std::memory_order_relaxed);
  realm_gate.n_audible.store(uint8_t(k), std::memory_order_release);
  realm_count_audible = uint32_t(k);
}
void realm_gate_clear() {
  realm_gate.n_audible = 0;
  realm_gate.n_bodies = 0;
  realm_count_audible = 0;
}
} // namespace
} // namespace coop::pose
