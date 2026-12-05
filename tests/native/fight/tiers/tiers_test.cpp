// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// World tiers' decisions on the build machine: the spawn row read from fake memory, the roll's odds over a fixed seed,
// who rolls and who is skipped, the boss swap, one raise per GUID, the line checks and reset, the kill watch and the
// kill ring. Neutral numbers.
#include "fight/tiers/tiers.h"

#include <cassert>
#include <cstdio>
#include <cstring>
#include <limits>
#include <map>

using namespace coop::fight::tiers;

namespace {

constexpr uint32_t kEve = 77;

// A fake spawn row block: the zone FName at +0x34, optionally one count set.
std::vector<uint8_t> row_block(uint64_t zone, size_t count_at = 0, int32_t count = 0) {
  std::vector<uint8_t> b(kRowRead, 0);
  std::memcpy(b.data() + 0x34, &zone, sizeof zone);
  if (count_at)
    std::memcpy(b.data() + count_at, &count, sizeof count);
  return b;
}

Actor monster(uint32_t guid, uint64_t zone = 1) {
  Actor a;
  a.guid = guid, a.life = 1, a.active = true, a.type = kTypeMonster, a.spawn_id = 1000 + guid, a.spawn_index = 2;
  a.row = row_of(row_block(zone).data());
  return a;
}

Actor boss(uint32_t guid, uint64_t zone) {
  Actor a = monster(guid, zone);
  a.type = kTypeBoss;
  return a;
}

Line line(float hp, float atk, std::array<int32_t, 3> e = {}) {
  Line l;
  l.hp = hp, l.atk = atk, l.effects = e;
  return l;
}

Tiers armed() {
  Tiers t;
  t.set(1, line(0.5f, 0.25f, {11, 0, 12}));
  t.set(2, line(1, 0.5f));
  t.set(3, line(2, 1));
  t.set(4, line(1, 1, {13, 0, 0}));
  return t;
}

float hp100(uint32_t) { return 100; }

// The map as watch() sees it.
struct Map {
  std::map<uint32_t, Seen> at;
  Seen operator()(uint32_t guid) const {
    const auto i = at.find(guid);
    return i == at.end() ? Seen{} : i->second;
  }
};

bool ends_with(const std::string &s, const std::string &end) {
  return s.size() >= end.size() && s.compare(s.size() - end.size(), end.size(), end) == 0;
}

} // namespace

int main() {
  { // row_read: a missing row, the zone, each count alone marks the row scripted; a count of 0 or below does not.
    assert(!row_of(nullptr).found);
    const auto plain = row_block(0x1122334455667788ull);
    const Row r = row_of(plain.data());
    assert(r.found && !r.scripted && r.zone == 0x1122334455667788ull);
    for (const size_t at : {size_t(0x78), size_t(0x88), size_t(0x98), size_t(0x140)}) {
      assert(row_of(row_block(1, at, 1).data()).scripted);
      assert(!row_of(row_block(1, at, 0).data()).scripted);
      assert(!row_of(row_block(1, at, -1).data()).scripted);
    }
  }
  { // roll_odds: about 5 % hit, then about 60/30/10, over a fixed seed.
    Rng rng;
    int n[4] = {};
    for (int i = 0; i < 200000; ++i)
      ++n[roll(rng)];
    const int hits = n[1] + n[2] + n[3];
    assert(hits > 9000 && hits < 11000);
    assert(n[1] > hits * 55 / 100 && n[1] < hits * 65 / 100);
    assert(n[2] > hits * 25 / 100 && n[2] < hits * 35 / 100);
    assert(n[3] > hits * 7 / 100 && n[3] < hits * 13 / 100);
  }
  { // raise_of: rate, HP by the MaxHP gained, attack rate, effects without id 0; hp off leaves the first two out.
    const Raise r = raise_of(line(0.5f, 0.25f, {11, 0, 12}), 200, true);
    assert(r.stats.size() == 3);
    assert(r.stats[0].id == kStatMaxHpRate && r.stats[0].delta == 0.5f);
    assert(r.stats[1].id == kStatHp && r.stats[1].delta == 100);
    assert(r.stats[2].id == kStatAttackRate && r.stats[2].delta == 0.25f);
    assert((r.effects == std::vector<int32_t>{11, 12}));
    const Raise b = raise_of(line(0.5f, 0.25f), 200, false);
    assert(b.stats.size() == 1 && b.stats[0].id == kStatAttackRate && b.effects.empty());
    assert(raise_of(line(0, 0), 200, true).stats.empty());
  }
  { // forced: force 2 gives the next eligible Monster tier 2 once; the ones after roll about 5 %.
    Tiers t = armed();
    t.rng.s = 1;
    t.force(2);
    auto out = t.census({monster(1)}, true, hp100);
    assert(out.size() == 1 && out[0].guid == 1 && out[0].tier == 2 && !out[0].boss);
    assert(out[0].stats[1].delta == 100);
    assert(t.raised() == 1 && t.kept() == 1 && t.seen() == 1);
    t.force(9); // out of range: none
    int raised = 0;
    for (uint32_t g = 2; g < 2002; ++g)
      raised += int(t.census({monster(g)}, true, hp100).size());
    assert(raised > 50 && raised < 150);
  }
  { // once_per_guid: a raised actor is never raised again while it lives, even forced.
    Tiers t = armed();
    t.force(1);
    assert(t.census({monster(5)}, true, hp100).size() == 1);
    t.force(1);
    assert(t.census({monster(5)}, true, hp100).empty());
    assert(t.raised() == 1 && t.seen() == 1);
  }
  { // skips: players, pending death, EventSpawnId 0, no row, scripted rows, other types. The force waits for the
    // next eligible Monster.
    Tiers t = armed();
    t.force(1);
    std::vector<Actor> v;
    Actor a = monster(1);
    a.controlled = true, v.push_back(a);
    a = monster(2), a.player = true, v.push_back(a);
    a = monster(3), a.pending = true, v.push_back(a);
    a = monster(4), a.spawn_id = 0, v.push_back(a);
    a = monster(5), a.row = Row{}, v.push_back(a);
    a = monster(6), a.row = row_of(row_block(1, 0x140, 2).data()), v.push_back(a);
    a = monster(7), a.type = 2, v.push_back(a);
    assert(t.census(v, true, hp100).empty());
    assert(t.seen() == 7 && t.raised() == 0);
    const auto out = t.census({monster(8)}, true, hp100);
    assert(out.size() == 1 && out[0].tier == 1);
  }
  { // boss_alive: a live boss's zone keeps its adds from rolling; a Monster in another zone still rolls.
    Tiers t;
    t.set(1, line(1, 1));
    t.force(1);
    assert(t.census({boss(1, 9), monster(2, 9)}, true, hp100).empty()); // no boss line: no swap
    t.force(1);
    const auto out = t.census({boss(1, 9), monster(3, 9), monster(4, 8)}, true, hp100);
    assert(out.size() == 1 && out[0].guid == 4);
    Actor dead = boss(5, 7); // a dead boss holds no zone
    dead.life = 3;
    t.force(1);
    assert(t.census({dead, monster(6, 7)}, true, hp100).size() == 1);
  }
  { // parked: an inactive boss (FSBActor +0x26a8 0) is not raised and holds no zone. Its zone's Monsters roll. Once
    // SB activates it, it rolls at the next census: it was never taken as seen.
    Tiers t = armed();
    Actor parked = boss(1, 9);
    parked.active = false;
    t.force(1);
    auto out = t.census({parked, monster(2, 9)}, true, hp100);
    assert(out.size() == 1 && out[0].guid == 2 && !out[0].boss);
    assert(t.seen() == 1 && t.raised() == 1);
    Actor add = monster(3, 9); // an inactive Monster waits too
    add.active = false;
    t.force(1);
    assert(t.census({parked, add}, true, hp100).empty() && t.seen() == 1);
    out = t.census({boss(1, 9)}, true, hp100);
    assert(out.size() == 1 && out[0].guid == 1 && out[0].boss);
    assert(t.census({add}, true, hp100).empty()); // the active boss holds zone 9 again
  }
  { // boss_swap: the highest boss line set; the MaxHP raise only with boss_hp; force boss on a Monster.
    Tiers t = armed();
    auto out = t.census({boss(1, 9)}, true, hp100);
    assert(out.size() == 1 && out[0].boss && out[0].tier == 1);
    assert(out[0].stats.size() == 1 && out[0].stats[0].id == kStatAttackRate);
    assert((out[0].effects == std::vector<int32_t>{13}));
    t.set(6, line(3, 3));
    t.boss_hp = true;
    out = t.census({boss(2, 9)}, true, hp100);
    assert(out.size() == 1 && out[0].tier == 3 && out[0].stats.size() == 3 && out[0].stats[1].delta == 300);
    t.force(kForceBoss);
    out = t.census({monster(3)}, true, hp100);
    assert(out.size() == 1 && out[0].boss && out[0].tier == 3);
  }
  { // held: rolling false takes nobody as seen; they roll when rolling comes back. Not-yet-made actors wait too.
    Tiers t = armed();
    t.force(1);
    assert(t.census({monster(1)}, false, hp100).empty() && t.seen() == 0);
    Actor unborn = monster(2);
    unborn.life = 0;
    assert(t.census({unborn}, true, hp100).empty() && t.seen() == 0);
    assert(t.census({monster(1)}, true, hp100).size() == 1);
  }
  { // pooled: a seen GUID that died and comes back alive rolls again, even when its death was seen while held.
    Tiers t = armed();
    assert(t.census({boss(1, 9)}, true, hp100).size() == 1);
    Actor d = boss(1, 9);
    d.life = 3;
    assert(t.census({d}, false, hp100).empty());
    Map m;
    m.at[1] = {true, 3, 0};
    t.watch(kEve, m);
    assert(t.kept() == 0 && t.kills() == 0);
    assert(t.census({boss(1, 9)}, true, hp100).size() == 1);
    assert(t.seen() == 1 && t.raised() == 2);
  }
  { // pooled_dead_first: a GUID whose first census finds it dead rolls when it comes back alive.
    Tiers t = armed();
    Actor d = monster(1);
    d.life = 3;
    assert(t.census({d}, true, hp100).empty() && t.seen() == 1);
    t.force(1);
    assert(t.census({monster(1)}, true, hp100).size() == 1);
  }
  { // kept_once: a kept actor seen dead, then alive again before watch() runs, is not raised a second time.
    Tiers t = armed();
    t.force(1);
    assert(t.census({monster(1)}, true, hp100).size() == 1);
    Actor d = monster(1);
    d.life = 3;
    assert(t.census({d}, true, hp100).empty());
    t.force(1);
    assert(t.census({monster(1)}, true, hp100).empty());
    assert(t.kept() == 1 && t.raised() == 1);
  }
  { // reset_lines: dropped lines no longer count; a boss gets the highest boss line set after the reset.
    Tiers t = armed();
    t.set(6, line(3, 3));
    t.reset_lines();
    t.set(4, line(1, 1));
    const auto out = t.census({boss(1, 9)}, true, hp100);
    assert(out.size() == 1 && out[0].boss && out[0].tier == 1);
    t.reset_lines();
    assert(t.census({boss(2, 9)}, true, hp100).empty());
  }
  { // force_boss_waits: force boss with no boss line raises nothing and stays for the next Monster.
    Tiers t;
    t.set(1, line(1, 1));
    t.force(kForceBoss);
    assert(t.census({monster(1)}, true, hp100).empty());
    t.set(4, line(1, 1));
    const auto out = t.census({monster(2)}, true, hp100);
    assert(out.size() == 1 && out[0].boss && out[0].tier == 1);
  }
  { // watch: our kill counts; a death with no player or another player's, despawn, destroy and a vanished actor do
    // not.
    Tiers t = armed();
    std::vector<Actor> v;
    for (uint32_t g = 1; g <= 6; ++g) {
      t.force(uint8_t(g % 3 + 1));
      v.push_back(monster(g));
      assert(t.census(v, true, hp100).size() == 1);
    }
    t.census({boss(9, 4)}, true, hp100);
    assert(t.kept() == 7);
    Map m;
    m.at[1] = {true, 1, kEve}; // alive: stays
    m.at[2] = {true, 3, kEve}; // our kill
    m.at[3] = {true, 3, 0};    // died, no player: no pay
    m.at[4] = {true, 4, kEve}; // despawn
    m.at[5] = {true, 5, kEve}; // destroy
    m.at[9] = {true, 3, kEve}; // our boss kill
    t.watch(kEve, m);          // 6 is gone from the map
    assert(t.kept() == 1 && t.kills() == 2);
    assert(t.ring_words() == " tk=1.3.0.1002.2;2.1.1.1009.2");
    m.at[1] = {true, 3, 5}; // another player
    t.watch(kEve, m);
    assert(t.kept() == 0 && t.kills() == 2);
    assert(Tiers().ring_words() == " tk=-");
  }
  { // no_eve: with our EVE's GUID unread (0), a death with no player is no kill.
    Tiers t = armed();
    t.force(1);
    t.census({monster(1)}, true, hp100);
    Map m;
    m.at[1] = {true, 3, 0};
    t.watch(0, m);
    assert(t.kept() == 0 && t.kills() == 0);
  }
  { // ring: only the newest 16 events, oldest first.
    Tiers t = armed();
    for (uint32_t g = 1; g <= 20; ++g) {
      t.force(1);
      t.census({monster(g)}, true, hp100);
      Map m;
      m.at[g] = {true, 3, kEve};
      t.watch(kEve, m);
    }
    assert(t.kills() == 20);
    const std::string w = t.ring_words();
    assert(w.rfind(" tk=5.1.0.1005.2;", 0) == 0 && ends_with(w, ";20.1.0.1020.2"));
  }
  { // full: 128 kept actors refuse a new raise and count it; a map change clears seen and kept.
    Tiers t = armed();
    for (uint32_t g = 1; g <= kMaxKept + 2; ++g) {
      t.force(1);
      t.census({monster(g)}, true, hp100);
    }
    assert(t.kept() == kMaxKept && t.full() == 2 && t.raised() == kMaxKept);
    t.clear();
    assert(t.kept() == 0 && t.seen() == 0);
  }
  { // set: n outside 1-6 is refused.
    Tiers t;
    assert(!t.set(0, line(1, 1)) && !t.set(7, line(1, 1)) && t.set(6, line(1, 1)));
    // rates outside 0-10, NaN or infinity, and negative effect ids are refused; 0 and 10 pass.
    assert(t.set(1, line(0, 10)) && t.set(1, line(10, 0)));
    assert(!t.set(1, line(10.5f, 1)) && !t.set(1, line(1, -0.5f)));
    assert(!t.set(1, line(std::numeric_limits<float>::infinity(), 1)) && !t.set(1, line(1, std::numeric_limits<float>::quiet_NaN())));
    assert(!t.set(1, line(1, 1, {11, -1, 0})));
  }
  { // needs_row: a new actor and a boss each census; one seen alive no more; one seen dead again (pooled).
    Tiers t = armed();
    assert(t.needs_row(1, kTypeMonster) && t.needs_row(2, kTypeBoss));
    t.census({monster(1)}, true, hp100);
    assert(!t.needs_row(1, kTypeMonster) && t.needs_row(1, kTypeBoss));
    Actor dead = monster(1);
    dead.life = 3;
    t.census({dead}, true, hp100);
    assert(t.needs_row(1, kTypeMonster));
  }
  { // The status line: the state, why, the run, the counts and the ring as tiers.lua parses them.
    Tiers t = armed();
    assert(status_line("off", "none", 5, t.view(), {}) ==
           "tiers=off why=none run=5 seen=0 raised=0 kept=0 full=0 tk=- tw=- tc=-");
    t.force(2);
    t.census({monster(1)}, true, hp100);
    Map m;
    m.at[1] = {true, 3, kEve};
    t.watch(kEve, m);
    assert(status_line("held", hold_word(Hold::zone), 9, t.view(), {{2, false, 0xab}}) ==
           "tiers=held why=zone run=9 seen=1 raised=1 kept=0 full=0 tk=1.2.0.1001.2 tw=- tc=2.0.ab");
    assert(std::string(hold_word(Hold::none)) == "none" && std::string(hold_word(Hold::photo)) == "photo");
  }
  { // line_of: millionths to rates, the ids as given; a line of 10 passes set(), above it does not.
    const Line l = line_of({1'500'000, 1}, {7, 0, 9});
    assert(l.hp == 1.5f && l.atk == 1e-6f && l.effects[0] == 7 && l.effects[2] == 9);
    Tiers t;
    assert(t.set(1, line_of({10'000'000, 0}, {})) && !t.set(1, line_of({10'000'001, 0}, {})));
  }
  { // way_to: metres in 3D, metres up and the clock hour from EVE's yaw (12 ahead, 3 right, 6 behind, 9 left).
    const float eve[3] = {0, 0, 0};
    const float ahead[3] = {4000, 0, 0}, right[3] = {0, 3000, 500}, behind[3] = {-1000, 0, -300};
    Way w = way_to(eve, 0, ahead);
    assert(w.metres == 40 && w.up == 0 && w.hour == 12);
    w = way_to(eve, 0, right);
    assert(w.metres == 30 && w.up == 5 && w.hour == 3);
    assert(way_to(eve, 0, behind).hour == 6 && way_to(eve, 90, ahead).hour == 9);
    assert(way_to(eve, -90, ahead).hour == 3 && way_to(eve, 450, ahead).hour == 9);
  }
  { // tw=: watch() keeps the place of a live kept actor; the nearest kSpots, nearest first; none without EVE's place,
    // a dead actor leaves, a non-finite place is left out.
    Tiers t = armed();
    t.force(1);
    t.census({monster(1)}, true, hp100);
    t.force(2);
    t.census({monster(1), monster(2)}, true, hp100);
    Map m;
    m.at[1] = {true, 1, 0, true, {5000, 0, 0}};
    m.at[2] = {true, 1, 0, true, {0, -2000, 0}};
    t.watch(kEve, m);
    View v = t.view();
    assert(v.spots.size() == 2 && way_words(v) == " tw=-");
    v.eve_ok = true;
    assert(way_words(v) == " tw=2.0.20.0.9;1.0.50.0.12");
    m.at[2] = {true, 3, kEve};
    t.watch(kEve, m);
    v = t.view();
    v.eve_ok = true;
    assert(way_words(v) == " tw=1.0.50.0.12");
    v.spots[0].at[0] = std::numeric_limits<float>::quiet_NaN();
    assert(way_words(v) == " tw=-");
    Tiers many = armed();
    std::vector<Actor> six;
    for (uint32_t g = 1; g <= 6; ++g) {
      many.force(1);
      six.push_back(monster(g));
      many.census(six, true, hp100);
    }
    Map far;
    for (uint32_t g = 1; g <= 6; ++g)
      far.at[g] = {true, 1, 0, true, {float(g) * 1000, 0, 0}};
    many.watch(kEve, far);
    v = many.view();
    v.eve_ok = true;
    assert(way_words(v) == " tw=1.0.10.0.12;1.0.20.0.12;1.0.30.0.12;1.0.40.0.12");
  }
  { // marks: every kept actor, placed or not, with its tier and boss; one the watch erases leaves.
    Tiers t = armed();
    t.force(1);
    t.census({monster(1)}, true, hp100);
    t.force(kForceBoss);
    t.census({monster(1), monster(2)}, true, hp100);
    Map m;
    m.at[1] = {true, 1, 0, true, {5000, 0, 0}};
    m.at[2] = {true, 1, 0, false, {}};
    t.watch(kEve, m);
    View v = t.view();
    assert(v.spots.size() == 1 && v.marks.size() == 2);
    assert(v.marks[0].guid == 1 && v.marks[0].tier == 1 && !v.marks[0].boss);
    assert(v.marks[1].guid == 2 && v.marks[1].tier == 1 && v.marks[1].boss);
    m.at[1] = {true, 3, kEve};
    t.watch(kEve, m);
    v = t.view();
    assert(v.marks.size() == 1 && v.marks[0].guid == 2);
  }
  { // tc=: tier, boss and the character's hex address; an address of 0 is left out; none gives "-".
    assert(paint_words({{1, false, 0x1a2b3c}, {2, true, 0}}) == " tc=1.0.1a2b3c");
    assert(paint_words({{1, false, 0x1a2b3c}, {3, true, 0x7ff6aa00}}) == " tc=1.0.1a2b3c;3.1.7ff6aa00");
    assert(paint_words({}) == " tc=-" && paint_words({{2, true, 0}}) == " tc=-");
  }
  std::puts("tiers_test ok");
  return 0;
}
