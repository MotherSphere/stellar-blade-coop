// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Enemy scaling's decisions on the build machine (fight/scaling/scaling.h): one raise per actor, who is skipped, the
// boss rate for bosses, the deltas of each stat, the line checks and the status line. Neutral numbers.
#include "fight/scaling/scaling.h"

#include <cassert>
#include <cmath>
#include <cstdio>
#include <limits>

using namespace coop::scaling;

namespace {

Actor monster(uint32_t guid) {
  Actor a;
  a.guid = guid, a.life = 1, a.active = true, a.type = kTypeMonster;
  return a;
}

Actor boss(uint32_t guid) {
  Actor a = monster(guid);
  a.type = kTypeBoss;
  return a;
}

Line line(uint32_t n, float hp, float balance, float attack, float boss) {
  Line l;
  l.n = n, l.hp = hp, l.balance = balance, l.attack = attack, l.boss = boss;
  return l;
}

Stats stats_of(uint32_t) {
  Stats s;
  s.max_hp_value = 1000, s.max_hp_rate = 0, s.stamina = 200, s.max_stamina = 200, s.attack_rate = 0;
  return s;
}

bool near(float a, float b) { return std::fabs(a - b) < 1e-3f; }

float delta(const Raise &r, int id) {
  for (const Raise::Stat &s : r.stats)
    if (s.id == id)
      return s.delta;
  return std::numeric_limits<float>::quiet_NaN();
}

} // namespace

int main() {
  // census_raises_once_per_actor: each Monster or BossMonster once, while rolling and with a line set.
  {
    Scaling s;
    std::vector<Actor> map = {monster(1), boss(2)};
    assert(s.census(map, true, stats_of).empty()); // No line yet: nothing raised, nothing taken as seen.
    assert(s.seen() == 0);
    assert(s.set(line(2, 1.35f, 1.15f, 1.1f, 2.0f)));
    std::vector<Raise> r = s.census(map, true, stats_of);
    assert(r.size() == 2 && r[0].guid == 1 && !r[0].boss && r[1].guid == 2 && r[1].boss);
    assert(s.census(map, true, stats_of).empty()); // Seen: never again.
    assert(s.raised() == 2 && s.seen() == 2);
    // A new line (n moved at a wave start): the ones seen keep their raise, a new one gets the new line.
    assert(s.set(line(3, 1.7f, 1.3f, 1.2f, 3.0f)));
    map.push_back(monster(3));
    r = s.census(map, true, stats_of);
    assert(r.size() == 1 && r[0].guid == 3 && near(delta(r[0], kStatMaxHpRate), 0.7f));
    // Not rolling (held): not taken as seen, so it rolls once the hold ends.
    map.push_back(monster(4));
    assert(s.census(map, false, stats_of).empty());
    r = s.census(map, true, stats_of);
    assert(r.size() == 1 && r[0].guid == 4);
    // Skipped for good: the player, a controlled actor, an NPC, one pending death.
    Actor eve = monster(10);
    eve.player = true;
    Actor ours = monster(11);
    ours.controlled = true;
    Actor npc = monster(12);
    npc.type = 2;
    Actor dying = monster(13);
    dying.pending = true;
    assert(s.census({eve, ours, npc, dying}, true, stats_of).empty());
    // Not made yet, or parked by SB (alive, not active): looked at again.
    Actor making = monster(20);
    making.life = 0;
    Actor parked = monster(21);
    parked.active = false;
    assert(s.census({making, parked}, true, stats_of).empty());
    making.life = 6, parked.active = true;
    assert(s.census({making, parked}, true, stats_of).size() == 2);
    // Seen dead first: raised once it comes back alive (a pooled body). Dead again and back: once more.
    Actor pooled = monster(30);
    pooled.life = 3;
    assert(s.census({pooled}, true, stats_of).empty());
    pooled.life = 1;
    assert(s.census({pooled}, true, stats_of).size() == 1);
    assert(s.census({pooled}, true, stats_of).empty());
    // Off: no raise; the ones seen stay seen.
    s.off();
    assert(!s.on() && s.census({monster(40)}, true, stats_of).empty());
    // A map change forgets every actor.
    assert(s.set(line(2, 1.35f, 1.15f, 1.1f, 2.0f)));
    s.clear();
    assert(s.seen() == 0 && s.census({monster(1)}, true, stats_of).size() == 1);
  }

  // boss_uses_boss_rate: MaxHPRate and HP by the boss rate for a BossMonster, by the HP rate for a Monster. Balance and
  // attack the same for both.
  {
    const Line l = line(2, 1.35f, 1.15f, 1.1f, 2.0f);
    const Raise m = raise_of(l, false, stats_of(0)), b = raise_of(l, true, stats_of(0));
    assert(near(delta(m, kStatMaxHpRate), 0.35f) && near(delta(m, kStatHp), 350));
    assert(near(delta(b, kStatMaxHpRate), 1.0f) && near(delta(b, kStatHp), 1000));
    for (const Raise *r : {&m, &b}) {
      assert(near(delta(*r, kStatMaxStamina), 30) && near(delta(*r, kStatStamina), 30));
      assert(near(delta(*r, kStatAttackRate), 0.1f));
    }
    // Order: MaxHPRate before HP (HP is clamped to MaxHP), MaxStamina before Stamina (Stamina is clamped to it).
    assert(m.stats.size() == 5 && m.stats[0].id == kStatMaxHpRate && m.stats[1].id == kStatHp &&
           m.stats[2].id == kStatMaxStamina && m.stats[3].id == kStatStamina && m.stats[4].id == kStatAttackRate);
    // A rate already raised scales the whole: MaxHP = (1 + rate) x MaxHPValue gains (1 + rate) x (r - 1) of it.
    Stats raised = stats_of(0);
    raised.max_hp_rate = 0.5f, raised.attack_rate = 1;
    const Raise k = raise_of(l, false, raised);
    assert(near(delta(k, kStatMaxHpRate), 0.525f) && near(delta(k, kStatHp), 525) &&
           near(delta(k, kStatAttackRate), 0.2f));
    // Balance on a half-empty bar: Stamina by its own share, whole units.
    Stats half = stats_of(0);
    half.stamina = 101;
    assert(near(delta(raise_of(l, false, half), kStatStamina), 15));
    // n = 1 (every scale 1): no stat at all.
    assert(raise_of(line(1, 1, 1, 1, 1), true, stats_of(0)).stats.empty());
  }

  // The line checks: n 1 to kMaxPlayers, each scale 1 to kMaxScale, NaN refused.
  {
    Scaling s;
    assert(!s.set(line(0, 1, 1, 1, 1)) && !s.set(line(5, 1, 1, 1, 1)) && !s.on());
    assert(!s.set(line(2, 0.5f, 1, 1, 1)) && !s.set(line(2, 1, 1, 1, 10.5f)));
    assert(!s.set(line(2, std::nanf(""), 1, 1, 1)));
    assert(s.set(line(4, 10, 10, 10, 10)) && s.on() && s.line().n == 4);
    const Line l = line_of(3, {1'700'000, 1'300'000, 1'200'000, 3'000'000});
    assert(l.n == 3 && near(l.hp, 1.7f) && near(l.balance, 1.3f) && near(l.attack, 1.2f) && near(l.boss, 3.0f));
  }

  // The status line: scaling=<on|off> n=<n> seen=<n> raised=<n> why=<word>.
  {
    assert(status_line(true, "none", 2, 5, 3) == "scaling=on n=2 seen=5 raised=3 why=none");
    assert(status_line(false, hold_word(Hold::load), 1, 0, 0) == "scaling=off n=1 seen=0 raised=0 why=load");
  }

  std::puts("scaling_test ok");
  return 0;
}
