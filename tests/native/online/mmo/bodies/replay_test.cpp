// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/replay.h on fake tables: an early move waits, a late one starts inside its clip, a clip started
// past its length is skipped unless it loops or holds, 16 plays a frame, an unresolved id asked of Lua, the newest aseq
// rule with its wrap, a rebuild that keeps the aseq, saturated and future times, a dropped slot, a show's anim keys at
// their times and id 0 back to locomotion. The realm AnimBP's side: a sender slot listed upper goes to UpperSlot, a
// jump sets JumpKind for a pulse and plays no montage, a stop blends out in 150 ms, a loop plays until the next
// record, the AnimBP's variables from a body slot.
#include "online/mmo/bodies/replay.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;
using coop::mmo::acts::Act;

namespace {
constexpr uint16_t kClip = 100, kLong = 101, kShow = 200;
uint32_t fake_len(uint16_t id) { return id == kClip ? 500 : id == kLong ? 10000 : 0; }
const ShowKey kKeys[] = {
    {1, 0, 0, 0, kClip, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
    {2, 100, 0, 1, 0, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}}, // A sound key: no play.
    {1, 300, 0, 0, kLong, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
};
const ShowRow kRow = {"Fake_Show", kShow, 0, 3, kClip};
const ShowRow *fake_show(uint16_t id) { return id == kShow ? &kRow : nullptr; }
Replay fresh() {
  Replay r(ReplayTables{fake_len, fake_show, kKeys});
  r.resolve(kClip, true);
  r.resolve(kLong, true);
  return r;
}
Act act(uint8_t aseq, uint16_t action, uint16_t ago_ms, uint8_t arg = 0) {
  Act a;
  a.aseq = aseq, a.action = action, a.ago_ms = ago_ms, a.arg = arg;
  return a;
}
constexpr uint64_t T = 10'000'000; // now
constexpr uint32_t D = 120'000;
} // namespace

int main() {
  Play out[32];
  { // wait_when_early: e 40, D 120: due at +80 ms, start 0
    Replay r = fresh();
    r.on_record(1, act(1, kClip, 40), T, 0, 0, T, D);
    assert(r.due(T + 79'000, out, 32) == 0);
    assert(r.due(T + 80'000, out, 32) == 1 && out[0].start_ms == 0 && out[0].action == kClip && out[0].slot == 1);
  }
  { // late_starts_inside: e 200, D 120: start 80
    Replay r = fresh();
    r.on_record(1, act(1, kLong, 200), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1 && out[0].start_ms == 80 && r.late_ms() == 80);
  }
  { // e counts the age ticks, the half rtt and the wait since arrival: 10 + 4 x 5 + 30 + 60 = 120
    Replay r = fresh();
    r.on_record(1, act(1, kLong, 10), T - 60'000, 5, 30, T, D);
    assert(r.due(T, out, 32) == 1 && out[0].start_ms == 0);
  }
  { // skip_past_length: clip 500 ms, start 400
    Replay r = fresh();
    r.on_record(1, act(1, kClip, 520), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 0 && r.skipped() == 1);
  }
  { // loop_and_hold_never_skipped
    Replay r = fresh();
    r.on_record(1, act(1, kClip, 520, coop::mmo::acts::kArgLoop), T, 0, 0, T, D);
    r.on_record(2, act(1, kClip, 520, coop::mmo::acts::kArgHold), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 2 && r.skipped() == 0);
  }
  { // sixteen_a_frame: 20 due, 16 then 4 the next frame with start grown
    Replay r = fresh();
    for (uint8_t s = 0; s < 20; ++s)
      r.on_record(s, act(1, kLong, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 16);
    assert(r.due(T + 33'000, out, 32) == 4 && out[0].start_ms == 33);
  }
  { // unresolved_asks
    Replay r = fresh();
    r.on_record(1, act(1, 300, 120), T, 0, 0, T, D);
    assert(r.needs(300));
    assert(r.due(T, out, 32) == 0 && r.needs(300)); // Stays on locomotion.
    uint16_t ids[16];
    assert(r.need(ids, 16) == 1 && ids[0] == 300);
    r.resolve(300, true);
    assert(!r.needs(300));
  }
  { // older_aseq_ignored
    Replay r = fresh();
    assert(r.on_record(1, act(10, kLong, 120), T, 0, 0, T, D));
    assert(r.due(T, out, 32) == 1);
    assert(!r.on_record(1, act(10, kLong, 120), T, 0, 0, T, D)); // The same one again (each frame's table copy).
    assert(!r.on_record(1, act(9, kLong, 120), T, 0, 0, T, D));
    assert(!r.on_record(1, act(140, kLong, 120), T, 0, 0, T, D)); // 130 ahead: behind.
    assert(r.due(T, out, 32) == 0);
  }
  { // wrap_newer: aseq 250 then 3 is newer, the jump of 9 counted as a gap of 8
    Replay r = fresh();
    r.on_record(1, act(250, kLong, 120), T, 0, 0, T, D);
    r.due(T, out, 32);
    r.on_record(1, act(3, kLong, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1 && r.gaps() == 8);
  }
  { // rebuild_keeps_aseq: no drop on a look change, the same aseq again plays nothing
    Replay r = fresh();
    r.on_record(1, act(5, kLong, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1);
    r.on_record(1, act(5, kLong, 120), T, 0, 0, T + 500'000, D);
    assert(r.due(T + 500'000, out, 32) == 0);
    r.drop(1); // Another player in the slot: the same aseq is new again.
    r.on_record(1, act(5, kLong, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1);
  }
  { // saturated_elapsed_skips: ago 65535, age 255, no overflow
    Replay r = fresh();
    r.on_record(1, act(1, kLong, 65535), T, 255, 65535, T, D);
    assert(r.due(T, out, 32) == 0 && r.skipped() == 1);
    r.on_record(2, act(1, kLong, 65535, coop::mmo::acts::kArgLoop), T, 255, 65535, T, D);
    assert(r.due(T, out, 32) == 1 && out[0].start_ms == 65535 + 1020 + 65535 - 120);
  }
  { // negative_never_scheduled: arrival in the future after a clock step
    Replay r = fresh();
    r.on_record(1, act(1, kLong, 0), T + 5'000'000, 0, 0, T, D);
    assert(r.due(T + 119'000, out, 32) == 0);
    assert(r.due(T + 120'000, out, 32) == 1 && out[0].at_us >= T && out[0].start_ms == 0);
  }
  { // dead_body_drops_pending
    Replay r = fresh();
    r.on_record(1, act(1, kClip, 0), T, 0, 0, T, D);
    r.on_record(2, act(1, kClip, 0), T, 0, 0, T, D);
    r.drop(1);
    assert(r.due(T + D, out, 32) == 1 && out[0].slot == 2);
  }
  { // show_plays_anim_keys_at_times: anim keys at 0 and 300 ms, the sound key between gives none
    Replay r = fresh();
    r.on_record(1, act(1, kShow, 120, coop::mmo::acts::kArgShow), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1 && out[0].action == kClip && out[0].start_ms == 0);
    assert(out[0].show == kShow); // The first anim key's play carries the show: its keys start with it.
    assert(r.due(T + 299'000, out, 32) == 0);
    assert(r.due(T + 300'000, out, 32) == 1 && out[0].action == kLong && out[0].start_ms == 0 && out[0].show == 0);
    r.on_record(2, act(1, kClip, 120), T, 0, 0, T, D); // A clip record carries no show.
    assert(r.due(T, out, 32) == 1 && out[0].show == 0);
  }
  { // lead_us: D - e, below 0 when the move started before now
    assert(Replay::lead_us(act(1, kClip, 40), T, 0, 0, T, D) == 80'000);
    assert(Replay::lead_us(act(1, kClip, 200), T, 0, 0, T, D) == -80'000);
  }
  { // a newer record drops the slot's waiting keys
    Replay r = fresh();
    r.on_record(1, act(1, kShow, 120, coop::mmo::acts::kArgShow), T, 0, 0, T, D);
    r.due(T, out, 32);
    r.on_record(1, act(2, kClip, 120), T + 100'000, 0, 0, T + 100'000, D);
    assert(r.due(T + 100'000, out, 32) == 1 && out[0].action == kClip);
    assert(r.due(T + 400'000, out, 32) == 0);
  }
  { // stop_returns_to_locomotion: id 0 is a play of action 0
    Replay r = fresh();
    r.on_record(1, act(1, 0, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1 && out[0].action == 0);
  }
  { // slot_map_upper: sender slots 2 and 5 listed upper go to UpperSlot (1), the others to DefaultSlot (0).
    constexpr uint16_t upper = (1u << 2) | (1u << 5);
    assert(montage_slot(2, upper) == 1 && montage_slot(5, upper) == 1);
    assert(montage_slot(0, upper) == 0 && montage_slot(3, upper) == 0 && montage_slot(15, upper) == 0);
    Play p;
    p.action = kClip, p.arg = 5;
    const MontageCall m = montage_for(p, upper);
    assert(m.kind == MontageCall::play && m.slot == 1);
  }
  { // jump_sets_kind: action 1 gives JumpKind 1 and no montage, action 2 JumpKind 2; the pulse ends after 250 ms.
    Play p;
    p.action = 1;
    MontageCall m = montage_for(p);
    assert(m.kind == MontageCall::jump && m.jump_kind == 1);
    p.action = 2;
    m = montage_for(p);
    assert(m.kind == MontageCall::jump && m.jump_kind == 2);
    JumpPulse pulse;
    assert(pulse.at(T) == 0);
    pulse.set(2, T);
    assert(pulse.at(T + 249'000) == 2 && pulse.at(T + 250'000) == 0 && pulse.at(T + 251'000) == 0);
  }
  { // stop_blends_150: action 0 stops every montage with 150 ms of blend.
    Play p;
    p.action = 0;
    const MontageCall m = montage_for(p);
    assert(m.kind == MontageCall::stop && m.blend_out == 0.15f);
  }
  { // A clip: blend in 100 ms, out 150 ms, rate 1, one loop from its start; the loop bit plays until the next record.
    Play p;
    p.action = kClip, p.start_ms = 80, p.arg = 3;
    MontageCall m = montage_for(p);
    assert(m.kind == MontageCall::play && m.slot == 0 && m.blend_in == 0.1f && m.blend_out == 0.15f && m.rate == 1.f);
    assert(m.loops == 1 && m.start_s == 0.08f);
    p.arg = coop::mmo::acts::kArgLoop;
    m = montage_for(p);
    assert(m.loops == MontageCall::kForever);
    p.arg = coop::mmo::acts::kArgHold;
    assert(montage_for(p).loops == 1);
  }
  { // vars_from_slot: speed from the ground velocity (capped at 800), direction its share to her right, the anim
    // byte's mode, sprint and rifle bits, lock-on for mode 7, battle from state bit 0.
    AnimVars v = anim_vars(300, 400, 0, 0x0001, 0x10 | 1);
    assert(v.speed == 500.f && v.mode == 1 && v.sprint && !v.rifle && !v.lock_on && v.battle);
    assert(v.direction > 0.79f && v.direction < 0.81f); // Yaw 0: right is +Y; 400 / 500.
    v = anim_vars(900, 0, 16384, 0, 0x20 | 7);           // Yaw 90: right is -X.
    assert(v.speed == 800.f && v.mode == 7 && v.lock_on && v.rifle && !v.sprint && !v.battle);
    assert(v.direction < -0.99f);
    v = anim_vars(3, 4, 0, 0, 0); // Standing: no direction.
    assert(v.speed == 5.f && v.direction == 0.f);
  }
  std::puts("online/mmo/bodies replay_test ok");
}
