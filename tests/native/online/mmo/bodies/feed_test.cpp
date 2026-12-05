// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/feed.h: coop-realm-bodies.txt's exact lines, a name as hex on one line, who counted up when a slot's
// SteamID changes (not for a look change), at most two writes a second, no file while no slot is drawn, the mirror
// slot 3 m to her right.
#include "online/mmo/bodies/feed.h"

#include <cassert>
#include <cstdio>
#include <memory>
#include <string>

using namespace coop::mmo::bodies;

namespace {
struct Pass { // One worker pass's input, on the heap (256 slots).
  Slots slots{};
  Ids ids{};
  Names names;
};
size_t count(const std::string &s, const std::string &what) {
  size_t n = 0;
  for (size_t at = s.find(what); at != std::string::npos; at = s.find(what, at + 1))
    ++n;
  return n;
}
} // namespace

int main() {
  { // file_lines
    auto p = std::make_unique<Pass>();
    p->slots[3].tier = 1, p->slots[3].who = 1, p->slots[3].look = 0;
    p->slots[3].outfit = {1, 1, 0, 0, 0, 3, 0xff, 0xff};
    p->names[3] = "Ana";
    p->slots[191].tier = 2, p->slots[191].who = 4, p->slots[191].look = 13;
    p->slots[200].tier = 0, p->slots[200].who = 9, p->names[200] = "gone"; // Tier 0: no line.
    assert(bodies_file(7, p->slots, p->names) ==
           "gen 7\n"
           "b 3 f 1 0 010100000003ffff00000000000000000000000000000000 416e61 0\n"
           "b 191 s 4 13 000000000000000000000000000000000000000000000000 - 0\n");
  }
  { // name_is_hex: spaces, a newline, # and UTF-8 bytes stay inside one line.
    auto p = std::make_unique<Pass>();
    p->slots[0].tier = 1;
    p->names[0] = "a b\n#\xc3\xa9";
    const std::string f = bodies_file(1, p->slots, p->names);
    assert(f == "gen 1\nb 0 f 0 0 000000000000000000000000000000000000000000000000 6120620a23c3a9 0\n");
    assert(count(f, "\n") == 2);
  }
  { // slot_reuse_bumps_who: the same slot, another SteamID: who + 1 and a rewrite.
    Feed feed;
    auto p = std::make_unique<Pass>();
    p->slots[5].tier = 1, p->ids[5] = 76561198100000001ull, p->names[5] = "A";
    const std::string first = feed.pass(1'000'000, p->slots, p->ids, p->names);
    assert(first.find("b 5 f 1 ") != std::string::npos && p->slots[5].who == 1);
    p->ids[5] = 76561198100000002ull, p->names[5] = "B";
    const std::string second = feed.pass(2'000'000, p->slots, p->ids, p->names);
    assert(p->slots[5].who == 2 && second.find("gen 2\nb 5 f 2 ") == 0);
  }
  { // same_steamid_keeps_who: a look change keeps who and gives a rewrite.
    Feed feed;
    auto p = std::make_unique<Pass>();
    p->slots[5].tier = 1, p->ids[5] = 76561198100000001ull;
    assert(!feed.pass(1'000'000, p->slots, p->ids, p->names).empty());
    p->slots[5].look = 3;
    const std::string f = feed.pass(2'000'000, p->slots, p->ids, p->names);
    assert(p->slots[5].who == 1 && f.find("b 5 f 1 3 ") != std::string::npos);
    p->slots[5].x = 900; // A move alone: no rewrite.
    assert(feed.pass(3'000'000, p->slots, p->ids, p->names).empty() && p->slots[5].who == 1);
  }
  { // rate_two_a_second: three changes in 300 ms give two writes, the last one carrying the newest look.
    Feed feed;
    auto p = std::make_unique<Pass>();
    p->slots[9].tier = 1, p->ids[9] = 76561198100000001ull;
    int writes = 0;
    std::string last;
    for (uint64_t ms = 0; ms <= 1000; ms += 50) {
      if (ms == 100 || ms == 300)
        p->slots[9].look = uint32_t(ms);
      if (std::string f = feed.pass(5'000'000 + ms * 1000, p->slots, p->ids, p->names); !f.empty())
        ++writes, last = f;
    }
    assert(writes == 2 && last.find("gen 2\nb 9 f 1 300 ") == 0);
  }
  { // empty_never_writes: no slot drawn (online.mmo off, no mirror, no session): no file. The set back to empty: one.
    Feed feed;
    auto p = std::make_unique<Pass>();
    for (uint64_t ms = 0; ms <= 2000; ms += 100)
      assert(feed.pass(ms * 1000, p->slots, p->ids, p->names).empty());
    p->slots[kMirrorSlot].tier = 1, p->ids[kMirrorSlot] = kMirrorId;
    assert(!feed.pass(3'000'000, p->slots, p->ids, p->names).empty());
    p->slots[kMirrorSlot].tier = 0, p->ids[kMirrorSlot] = 0;
    assert(feed.pass(4'000'000, p->slots, p->ids, p->names) == "gen 2\n");
    assert(feed.pass(5'000'000, p->slots, p->ids, p->names).empty());
  }
  { // gear_bits: the sword while combat or a move plays, the rifle while anim bit 5, the bike while state bit 3; the
    // bike leaves out the weapons, the rifle the sword. A jump or a stop is no move.
    BodySlot b;
    assert(gear(b) == 0);
    b.state = 0x01;
    assert(gear(b) == kGearSword); // sword while combat
    b.state = 0, b.act.action = 1600;
    assert(gear(b) == kGearSword); // a move plays
    b.act.action = 1;
    assert(gear(b) == 0); // a jump
    b.act.action = 0;
    assert(gear(b) == 0); // back to locomotion
    b.state = 0x01, b.anim = 0x26;
    assert(gear(b) == kGearRifle); // rifle while bit 5
    b.state = 0x09;
    assert(gear(b) == kGearBike); // bike while bit 3
    // gun_record_no_sword: her last gun shot or reload stays the newest record once the rifle is away (no stop record
    // follows a realm at shot): no sword. The same id as a show record is a move.
    b.state = 0, b.anim = 0, b.act.arg = 0;
    b.act.action = clip_id("P_Eve_GunNikke_Shoot");
    assert(b.act.action && gear(b) == 0);
    b.act.action = clip_id("P_Eve_GunNikke_Reload");
    assert(b.act.action && gear(b) == 0);
    b.act.arg = coop::mmo::acts::kArgShow;
    assert(gear(b) == kGearSword);
  }
  { // gear_change_rewrites: the gear is part of the file; a change gives a rewrite, the same gear none.
    Feed feed;
    auto p = std::make_unique<Pass>();
    p->slots[4].tier = 1, p->ids[4] = 76561198100000001ull;
    assert(!feed.pass(1'000'000, p->slots, p->ids, p->names).empty());
    p->slots[4].state = 0x01;
    const std::string f = feed.pass(2'000'000, p->slots, p->ids, p->names);
    assert(f.find(" - 1\n") != std::string::npos);
    p->slots[4].act.action = 700; // Still the sword: no rewrite.
    assert(feed.pass(3'000'000, p->slots, p->ids, p->names).empty());
    p->slots[4].state = 0x08;
    assert(feed.pass(4'000'000, p->slots, p->ids, p->names).find(" - 4\n") != std::string::npos);
  }
  { // mirror_placed_3m: 300 cm on her right vector, her yaw and her act, same z.
    coop::mmo::acts::LatestValue v;
    v.x = 1000, v.y = -500, v.z = 120, v.yaw = 0, v.vx = 300, v.state = 4, v.anim = 2;
    v.act.aseq = 6, v.act.action = 512, v.act.arg = 0x11, v.act_seen_us = 9'000'000;
    const std::array<uint8_t, 24> outfit = {1, 2};
    BodySlot b;
    fill_mirror(b, v, 3, outfit, 9'250'000);
    assert(b.tier == 1 && b.look == 3 && b.outfit == outfit && b.x == 1000 && b.y == -200 && b.z == 120);
    assert(b.yaw == 0 && b.vx == 300 && b.state == 4 && b.anim == 2 && b.stamp_us == 9'250'000);
    assert(b.act.aseq == 6 && b.act.action == 512 && b.act.arg == 0x11 && b.act.ago_ms == 250 &&
           b.act_arrival_us == 9'250'000 && b.act_age == 0 && b.half_rtt_ms == 0);
    v.yaw = 16384; // 90 degrees: she faces +y, her right is -x.
    fill_mirror(b, v, 0, outfit, 9'250'000);
    assert(b.x == 700 && b.y == -500 && b.z == 120 && b.yaw == 16384 && b.look == 0);
    v.act_seen_us = 0; // No record yet: no act, no ago.
    v.act = {};
    fill_mirror(b, v, 0, outfit, 100'000'000);
    assert(b.act.aseq == 0 && b.act.action == 0 && b.act.ago_ms == 0);
    v.act_seen_us = 1; // A record 100 s old: ago saturates.
    fill_mirror(b, v, 0, outfit, 100'000'001);
    assert(b.act.ago_ms == 65535);
  }
  std::puts("mmo_bodies_feed_test ok");
}
