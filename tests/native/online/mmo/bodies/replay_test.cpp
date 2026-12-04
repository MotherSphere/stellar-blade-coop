// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/replay.h on fake tables: an early move waits, a late one starts inside its clip, a clip started
// past its length is skipped unless it loops or holds, 16 plays a frame, an unresolved id asked of Lua, the newest aseq
// rule with its wrap, a rebuild that keeps the aseq, saturated and future times, a dropped slot, a show's anim keys at
// their times and id 0 back to locomotion.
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
    r.on_record(1, act(10, kLong, 120), T, 0, 0, T, D);
    assert(r.due(T, out, 32) == 1);
    r.on_record(1, act(10, kLong, 120), T, 0, 0, T, D); // The same one again (each frame's table copy).
    r.on_record(1, act(9, kLong, 120), T, 0, 0, T, D);
    r.on_record(1, act(140, kLong, 120), T, 0, 0, T, D); // 130 ahead: behind.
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
    assert(r.due(T + 299'000, out, 32) == 0);
    assert(r.due(T + 300'000, out, 32) == 1 && out[0].action == kLong && out[0].start_ms == 0);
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
  std::puts("online/mmo/bodies replay_test ok");
}
