// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/acts/acts.h on fake slots (DESIGN 6.4 to 6.6, 16): a new play is one record, a torn read none, the stop
// and the jumps their fixed ids, the loop and hold bits, an unknown name counted and logged once, the newest record
// within a presence, same-frame pairs, a show replacing its clip's record, a second key of a recorded show, the age
// saturated, aseq wrapping; the anim byte's priority and the native state bits.
#include "online/mmo/acts/acts.h"

#include <cassert>
#include <cstdio>
#include <cstring>
#include <string_view>

using namespace coop::mmo::acts;

namespace {
// FName index n names kNames[n].
constexpr const char *kNames[] = {"", "A", "B", "Loop", "Zed"};
bool fake_name(int32_t index, int32_t, char *out, size_t cap, size_t &len) {
  if (index <= 0 || index >= 5 || std::strlen(kNames[index]) >= cap)
    return false;
  len = std::strlen(kNames[index]);
  std::memcpy(out, kNames[index], len);
  return true;
}
uint16_t fake_clip(std::string_view name) {
  return name == "A" ? 100 : name == "B" ? 200 : name == "Loop" ? 300 : 0;
}
// Show 600 starts with clip 100; show 601 with clip 200.
const coop::mmo::bodies::ShowRow kRows[] = {{"ShowA", 600, 0, 0, 100}, {"ShowB", 601, 0, 0, 200}};
const coop::mmo::bodies::ShowRow *fake_row(uint16_t id) {
  return id == 600 ? &kRows[0] : id == 601 ? &kRows[1] : nullptr;
}
Watch make() { return Watch(fake_name, fake_clip, fake_row); }
// The show names of the gun filter's case: index 7 SB's NIKKE shot show, 8 another show; the reads counted.
int gun_reads = 0;
bool gun_name(int32_t index, int32_t, char *out, size_t cap, size_t &len) {
  ++gun_reads;
  const char *n = index == 7 ? "P_Eve_GunNikke_ShootSlug1" : index == 8 ? "P_Eve_Sword_Normal_Attack1" : nullptr;
  if (!n || std::strlen(n) >= cap)
    return false;
  len = std::strlen(n);
  std::memcpy(out, n, len);
  return true;
}
Slot play(uint8_t guid, int32_t name) {
  Slot s;
  s.playing = true;
  s.guid_a[0] = s.guid_b[0] = guid;
  s.name_index = name;
  s.weight = 1;
  return s;
}
FrameIn at(uint64_t us, uint8_t count = 1) {
  FrameIn f;
  f.now_us = us;
  f.count = count;
  return f;
}
} // namespace

int main() {
  { // new_guid_one_record
    Watch w = make();
    FrameIn f = at(1000, 3);
    f.slots[2] = play(7, 1);
    w.frame(f);
    Act a = w.newest(1000);
    assert(a.aseq == 1 && a.action == 100 && (a.arg & kArgSlot) == 2 && w.counters().records == 1);
    f.now_us = 20000; // The same play the next frame: nothing new.
    w.frame(f);
    assert(w.counters().records == 1);
  }
  { // torn_read_none
    Watch w = make();
    FrameIn f = at(1000);
    f.slots[0] = play(7, 1);
    f.slots[0].guid_b[0] = 8;
    w.frame(f);
    assert(w.counters().records == 0 && w.counters().tears == 1);
    f.slots[0].guid_b[0] = 7; // Read whole the next frame: its record now.
    f.now_us = 20000;
    w.frame(f);
    assert(w.counters().records == 1);
  }
  { // stop_gives_zero
    Watch w = make();
    FrameIn f = at(1000);
    f.slots[0] = play(7, 1);
    w.frame(f);
    f.slots[0].playing = false;
    f.now_us = 50000;
    w.frame(f);
    Act a = w.newest(50000);
    assert(a.aseq == 2 && a.action == 0 && w.counters().records == 2);
    f.now_us = 90000; // Still stopped: no second zero.
    w.frame(f);
    assert(w.counters().records == 2);
    // Weight 0 while the byte stays set: back to locomotion after 100 ms only.
    Watch v = make();
    FrameIn g = at(1000);
    g.slots[0] = play(9, 2);
    v.frame(g);
    g.slots[0].weight = 0;
    g.now_us = 20000;
    v.frame(g);
    g.now_us = 110000;
    v.frame(g);
    assert(v.counters().records == 1);
    g.now_us = 121000;
    v.frame(g);
    assert(v.counters().records == 2 && v.newest(121000).action == 0);
  }
  { // stopped_slot_forgets_weight_zero: a slot that blended out to weight 0, then stopped, starts its next play at
    // weight 0; that play is not a stop until its own 100 ms at weight 0.
    Watch w = make();
    FrameIn f = at(1000);
    f.slots[0] = play(7, 1);
    w.frame(f);
    f.slots[0].weight = 0, f.now_us = 20000;
    w.frame(f);
    f.slots[0].playing = false, f.now_us = 40000; // Stopped: the zero record.
    w.frame(f);
    assert(w.counters().records == 2);
    f.slots[0] = play(8, 2), f.slots[0].weight = 0, f.now_us = 1000000;
    w.frame(f);
    f.now_us = 1016000;
    w.frame(f);
    assert(w.counters().records == 3 && w.newest(1016000).action == 200);
    f.now_us = 1101000;
    w.frame(f);
    assert(w.counters().records == 4 && w.newest(1101000).action == 0);
  }
  { // jump_counts
    Watch w = make();
    FrameIn f = at(1000);
    w.frame(f);
    f.jumps = 1, f.now_us = 200000;
    w.frame(f);
    assert(w.newest(200000).action == kJump && w.counters().records == 1);
    f.jumps = 2, f.now_us = 400000;
    w.frame(f);
    assert(w.newest(400000).action == kDoubleJump && w.counters().records == 2);
    f.jumps = 0, f.now_us = 600000; // Landing: no record.
    w.frame(f);
    assert(w.counters().records == 2);
  }
  { // loop_and_hold_bits
    Watch w = make();
    FrameIn f = at(1000, 2);
    f.slots[0] = play(1, 3);
    f.slots[0].marker = -1.0f;
    w.frame(f);
    assert((w.newest(1000).arg & (kArgLoop | kArgHold)) == kArgLoop);
    f.slots[1] = play(2, 1);
    f.slots[1].marker = -1.0f, f.slots[1].hold = true, f.now_us = 300000;
    w.frame(f);
    assert((w.newest(300000).arg & (kArgLoop | kArgHold)) == kArgHold && (w.newest(300000).arg & kArgSlot) == 1);
  }
  { // unknown_name_counter
    Watch w = make();
    FrameIn f = at(1000);
    f.slots[0] = play(1, 4);
    w.frame(f);
    int32_t index = 0, number = 0;
    assert(w.counters().records == 0 && w.counters().unknown == 1 && w.take_unknown(index, number) && index == 4);
    f.slots[0] = play(2, 4), f.now_us = 300000; // A second play of the same name: counted, not logged again.
    w.frame(f);
    assert(w.counters().unknown == 2 && !w.take_unknown(index, number));
  }
  { // newest_within_presence
    Watch w = make();
    FrameIn f = at(1000, 2);
    f.slots[0] = play(1, 1);
    w.frame(f);
    f.slots[1] = play(2, 2), f.now_us = 41000;
    w.frame(f);
    assert(w.newest(41000).action == 200 && w.counters().superseded == 1 && w.counters().same_frame_pairs == 0);
  }
  { // same_frame_pair_counted
    Watch w = make();
    FrameIn f = at(1000, 2);
    f.slots[0] = play(1, 1), f.slots[1] = play(2, 2);
    w.frame(f);
    assert(w.counters().records == 2 && w.counters().same_frame_pairs == 1 && w.newest(1000).action == 200);
  }
  { // show_replaces_clip: the show before the frame, then after it.
    Watch w = make();
    w.show(1000, 600, 0);
    FrameIn f = at(1000);
    f.slots[0] = play(1, 1);
    w.frame(f);
    Act a = w.newest(1000);
    assert(w.counters().records == 1 && a.action == 600 && (a.arg & kArgShow) && w.counters().shows == 1);
    Watch v = make();
    FrameIn g = at(1000);
    g.slots[0] = play(1, 2);
    v.frame(g);
    v.show(1000, 601, 0);
    a = v.newest(1000);
    assert(v.counters().records == 1 && a.aseq == 1 && a.action == 601 && (a.arg & kArgShow));
    // A show whose clip never comes: its own record once 100 ms passed.
    Watch u = make();
    u.show(1000, 601, 3);
    FrameIn h = at(1000);
    u.frame(h);
    assert(u.counters().records == 0);
    h.now_us = 102000;
    u.frame(h);
    assert(u.counters().records == 1 && u.newest(102000).action == 601 && (u.newest(102000).arg & kArgShow));
  }
  { // same_show_second_key_not_new
    Watch w = make();
    w.show(1000, 600, 0);
    FrameIn f = at(1000);
    f.slots[0] = play(1, 1);
    w.frame(f);
    w.show(150000, 600, 1); // A second anim key of the same show.
    f.now_us = 300000;
    w.frame(f);
    assert(w.counters().records == 1 && w.counters().shows == 1);
  }
  { // ago_saturates
    Watch w = make();
    FrameIn f = at(1000);
    f.slots[0] = play(1, 1);
    w.frame(f);
    assert(w.newest(1000 + 250000).ago_ms == 250 && w.newest(1000 + 70'000'000).ago_ms == 65535);
  }
  { // aseq_wraps
    Watch w = make();
    FrameIn f = at(0);
    for (int i = 1; i <= 256; ++i) {
      f.slots[0] = play(uint8_t(i % 2 ? 1 : 2), 1); // A new GUID each frame.
      f.now_us = uint64_t(i) * 200000;
      w.frame(f);
    }
    assert(w.counters().records == 256 && w.newest(f.now_us).aseq == 0);
  }
  { // anim_byte_priority
    const auto only = [](int which) {
      Flags f{};
      bool *b[] = {&f.interaction, &f.glide, &f.swim, &f.climb, &f.air, &f.aim, &f.lock_on};
      for (int i = which; i < 7; ++i) // Every flag of a lower priority is set too.
        *b[i] = true;
      return f;
    };
    assert(anim_byte(only(0)) == kModeInteraction && anim_byte(only(1)) == kModeGlide &&
           anim_byte(only(2)) == kModeSwim && anim_byte(only(3)) == kModeClimb && anim_byte(only(4)) == kModeAir &&
           anim_byte(only(5)) == kModeAim && anim_byte(only(6)) == kModeLockOn && anim_byte(Flags{}) == kModeGround);
    Flags s{};
    s.sprint = true;
    assert(anim_byte(s) == 0x10);
    s.rifle = true, s.aim = true;
    assert(anim_byte(s) == (0x30 | kModeAim));
  }
  { // state_bits_native
    assert(state_bits(Flags{}, false, false, false) == 0);
    assert(state_bits(Flags{}, true, false, false) == 1 && state_bits(Flags{}, false, true, false) == 2 &&
           state_bits(Flags{}, false, false, true) == 0x10 && state_bits(Flags{}, true, true, true) == 0x13);
  }
  { // gun_stance_drops_shoot_show: with the stance on, SB's NIKKE shot show is dropped (the gunshot record sends it),
    // by its FName pair once learnt; another show, another number or the stance off pass.
    GunShowFilter g(gun_name);
    assert(!g.drops(false, 7, 0) && gun_reads == 0); // Stance off: no name read, nothing dropped.
    assert(!g.drops(true, 8, 0));
    assert(g.drops(true, 7, 0));
    const int reads = gun_reads;
    assert(g.drops(true, 7, 0) && gun_reads == reads); // Learnt: a pair compare, no name read.
    assert(!g.drops(true, 7, 1) && !g.drops(true, 8, 0) && gun_reads == reads);
    assert(!g.drops(false, 7, 0));
  }
  std::puts("mmo_acts_test ok");
}
