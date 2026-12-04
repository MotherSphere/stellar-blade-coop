// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// World tiers' decisions: which new enemy of the logic actor map rolls a tier, which boss is swapped, the stat raise of
// each, the kept actors and their kills. Pure: no Windows type, no game call. The job on SB's logic thread reads each
// actor into Actor (its spawn row through row_of()), asks census() what to raise, makes the calls each Raise lists,
// then asks watch() about the actors it keeps. Lua reads the kill ring from the status line and pays the seeds.
//
// The facts (build 26123051, read in Ghidra):
// - Logic actor: +0x20 GUID, +0xbc controlled (1: the local player's), +0x414 pending death (ApplyStat 0x141ba9960
//   returns for stat 1 while it is non-zero), +0x61c EventSpawnId, +0x620 SpawnIndex (a byte: the constructor
//   0x141b9f7c0 zeroes one at 0x141b9fbf9), +0x638 the last player's GUID (0 or our EVE: one player per world; logic
//   death 0x141baf820 takes it as the killer). FSBActor +0x49a player flag,
//   +0x368 ActorType (3 Monster, 4 BossMonster, from game/types.h), +0x2600 life state (1 Spawn, 6 Spawning, 3 Dead,
//   4 Despawn, 5 Destroy). +0x638 is set when the actor targeted EVE or her hit landed (game/types.h's kLastPlayer):
//   a kill is a death of an actor EVE engaged, not only of one she hit last. The job casts each effect with the actor
//   as its own caster, so no cast of ours sets it.
// - Spawn row (EventSpawnTable, from SpawnRow 0x141a9eba0): +0x34 Zone, an 8-byte FName (actor storage 0x141d13a30
//   compares it whole). TArray<FName> EventOnDead +0x70, EventOnBattle +0x80, EventFirstTimeOnBattle +0x90 and
//   ConditionsTrigger +0x138, each with its int32 count at data +8: +0x78, +0x88, +0x98 and +0x140. The offsets are
//   the row struct's reflection data (property params 0x145e04598, 0x145e045a8, 0x145e045b8, 0x145e046a8; Zone
//   0x145e04518); SB's code reads +0x88 and +0x98 at 0x141a68440 and +0x140 at 0x141a6a440. EventOnSpawning +0x60
//   (0x145e04588) is not counted.
// - FSBActor +0x26a8: active. SetActiveActor 0x141a51c60 writes it. Spawn 0x141caa350 calls it with 0 at 0x141caaeee
//   when the spawn row's bSpawnToActive (+0x4a) is 0; ZoneEvent_ActorActive's handler 0x141ca4980 sets it later. An
//   inactive actor gets no logic tick (0x141acfda0), no AI (0x141a67e80) and no hit (0x141c73660): a parked story boss.
// - Stats: MaxHP (2) = (1 + stat 4, MaxHPRate) x stat 3 (SetStat 0x141a68770), so a rate raise r gains stat 3 x r of
//   MaxHP, which stat 1 (HP) then gets too. Stat 28, PhysicAttackRate, derives stat 26. 0x141c78870 truncates 1, 2, 3,
//   26 and 27 but not 4 or 28, so the raise goes through the rates.
// - ApplyEffect 0x141ad1af0 returns null at once for effect id 0: id 0 means no call.
#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <string>
#include <unordered_map>
#include <vector>

#include "game/memory.h" // get

namespace coop::fight::tiers {

// The spawn row's fields read, in one block of kRowRead bytes from the row's start.
constexpr size_t kRowZone = 0x34, kRowRead = 0x144;
constexpr size_t kRowCounts[] = {0x78, 0x88, 0x98, 0x140}; // EventOnDead, EventOnBattle, EventFirstTimeOnBattle, Cond.
constexpr uint8_t kTypeMonster = 3, kTypeBoss = 4;
constexpr size_t kActive = 0x26a8; // FSBActor +0x26a8, SetActiveActor 0x141a51c60's flag (see above)
constexpr uint8_t kZonePublic = 1; // ZoneTable row +0x25, ESBZoneType Zone_Public (enumerators 0x145e29730).
constexpr int kStatHp = 1, kStatMaxHpRate = 4, kStatAttackRate = 28;
constexpr size_t kMaxKept = 128, kRingSize = 16, kSpots = 4; // kSpots: the nearest kept actors on the status line
constexpr uint32_t kChancePerMille = 50;          // 5 % of the eligible Monsters roll a tier
constexpr uint32_t kWeights[3] = {600, 300, 100}; // tiers 1, 2, 3 out of 1000
constexpr uint8_t kForceNone = 0, kForceBoss = 4; // tiers force <0-4>: 1-3 a tier, 4 the boss line

struct Row {
  bool found = false;
  bool scripted = false; // any EventOnDead, EventOnBattle, EventFirstTimeOnBattle or ConditionsTrigger entry
  uint64_t zone = 0;     // the Zone FName, compared whole
};

// A row block the job read (kRowRead bytes), or nullptr for a missing row. A count above 0 is scripted; that also
// counts a row whose entries are all None, which only errs toward no roll.
inline Row row_of(const uint8_t *block) {
  Row r;
  if (!block)
    return r;
  r.found = true;
  r.zone = game::get<uint64_t>(block, kRowZone);
  for (const size_t at : kRowCounts)
    r.scripted = r.scripted || game::get<int32_t>(block, at) > 0;
  return r;
}

inline bool alive(int32_t life) { return life == 1 || life == 6; }
inline bool gone(int32_t life) { return life == 3 || life == 4 || life == 5; }

// One logic actor as the job read it this turn.
struct Actor {
  uint32_t guid = 0;
  bool controlled = false, player = false; // la +0xbc, FSBActor +0x49a
  bool pending = false;                    // la +0x414 non-zero
  int32_t life = 0;                        // FSBActor +0x2600
  bool active = false;                     // FSBActor +0x26a8 non-zero
  uint8_t type = 0;                        // FSBActor +0x368
  uint32_t spawn_id = 0, spawn_index = 0;  // la +0x61c, +0x620
  Row row;                                 // its spawn row; read only when spawn_id is not 0
};

// One `tiers set` line: n 1-3 the tier enemies, 4-6 the boss tiers 1-3. Rates 0 to 10; effect ids, 0 for none.
struct Line {
  bool set = false;
  float hp = 0, atk = 0;
  std::array<int32_t, 3> effects{};
};

// What the job does to one actor: the stat deltas in order, then the effects (never id 0).
struct Raise {
  uint32_t guid = 0;
  uint8_t tier = 0; // 1-3
  bool boss = false;
  struct Stat {
    int id;
    float delta;
  };
  std::vector<Stat> stats;
  std::vector<int32_t> effects;
};

// The deltas of a line on an actor whose stat 3 (MaxHPValue) reads max_hp_value. hp_on false: no MaxHP raise (bosses
// while G3, the HP trigger kind, is open).
inline Raise raise_of(const Line &l, float max_hp_value, bool hp_on) {
  Raise r;
  if (hp_on && l.hp > 0) {
    r.stats.push_back({kStatMaxHpRate, l.hp});
    r.stats.push_back({kStatHp, max_hp_value * l.hp}); // the MaxHP gained, so the actor stays at full HP
  }
  if (l.atk > 0)
    r.stats.push_back({kStatAttackRate, l.atk});
  for (const int32_t id : l.effects)
    if (id != 0)
      r.effects.push_back(id);
  return r;
}

// A deterministic generator (xorshift32), seeded by the job: tests fix the seed.
struct Rng {
  uint32_t s = 2463534242u;
  uint32_t next() {
    s ^= s << 13, s ^= s >> 17, s ^= s << 5;
    return s;
  }
  uint32_t below(uint32_t n) { return next() % n; }
};

// The roll of one eligible Monster: 0 for none, else tier 1-3.
inline uint8_t roll(Rng &rng) {
  if (rng.below(1000) >= kChancePerMille)
    return 0;
  uint32_t pick = rng.below(1000);
  for (uint8_t t = 0; t < 3; ++t) {
    if (pick < kWeights[t])
      return uint8_t(t + 1);
    pick -= kWeights[t];
  }
  return 3;
}

struct Kill {
  uint32_t seq = 0;
  uint8_t tier = 0;
  bool boss = false;
  uint32_t spawn_id = 0, spawn_index = 0;
};

// Why new rolls are held (status line why=): a map load, a net mode other than 0, a zone that is not Public (an SP
// arena, SBO Xion), a cutscene or photo mode. The kill watch goes on while held.
enum class Hold : uint8_t { none, load, net, zone, theater, photo };
inline const char *hold_word(Hold h) {
  static const char *const w[] = {"none", "load", "net", "zone", "theater", "photo"};
  return w[size_t(h)];
}

// A kept actor's place for the status line's tw= (coop tiers' way to it): its tier and its FSBActor +0x4cc location
// (cm) at the last kill watch that found it alive.
struct Spot {
  uint8_t tier = 0;
  bool boss = false;
  float at[3] = {};
};

// A kept actor for the colours (tiers_game.inc's tiers_paint_look finds its character on the game thread).
struct Mark {
  uint32_t guid = 0;
  uint8_t tier = 0;
  bool boss = false;
};

// The counts and the ring, copied on the logic thread for coop-status.txt. spots: the kept actors with a place, at most
// kMaxKept. marks: every kept actor, placed or not. eve: our EVE's FSBActor +0x4cc location and +0x4e4 rotation (pitch, yaw, roll, degrees), when eve_ok.
struct View {
  size_t seen = 0, kept = 0;
  uint32_t raised = 0, full = 0, kills = 0;
  std::array<Kill, kRingSize> ring{};
  std::vector<Spot> spots;
  std::vector<Mark> marks;
  bool eve_ok = false;
  float eve_at[3] = {}, eve_rot[3] = {};
};

// One spot as EVE sees it: metres away (3D), metres above her (negative below) and the clock hour from her facing
// (12 ahead, 3 right, 6 behind, 9 left). UE's yaw turns clockwise seen from above, as atan2(dy, dx) does here.
struct Way {
  uint32_t metres = 0;
  int32_t up = 0;
  uint32_t hour = 12;
};
inline Way way_to(const float eve[3], float yaw, const float at[3]) {
  const float dx = at[0] - eve[0], dy = at[1] - eve[1], dz = at[2] - eve[2];
  Way w;
  w.metres = uint32_t(std::lround(std::sqrt(dx * dx + dy * dy + dz * dz) / 100.f));
  w.up = int32_t(std::lround(dz / 100.f));
  float rel = std::atan2(dy, dx) * 57.29578f - yaw;
  rel = std::fmod(std::fmod(rel, 360.f) + 360.f, 360.f);
  const uint32_t h = uint32_t(std::lround(rel / 30.f)) % 12;
  w.hour = h == 0 ? 12 : h;
  return w;
}

// The nearest kSpots kept actors, nearest first: " tw=<tier>.<boss>.<metres>.<up>.<hour>;..." (" tw=-" with none or
// with EVE unread). A non-finite place is left out.
inline std::string way_words(const View &v) {
  std::vector<std::pair<Way, const Spot *>> ways;
  if (v.eve_ok && std::isfinite(v.eve_rot[1]))
    for (const Spot &s : v.spots)
      if (std::isfinite(s.at[0]) && std::isfinite(s.at[1]) && std::isfinite(s.at[2]))
        ways.push_back({way_to(v.eve_at, v.eve_rot[1], s.at), &s});
  std::sort(ways.begin(), ways.end(), [](const auto &a, const auto &b) { return a.first.metres < b.first.metres; });
  std::string s = " tw=";
  for (size_t i = 0; i < ways.size() && i < kSpots; ++i)
    s += (i ? ";" : "") + std::to_string(ways[i].second->tier) + '.' + (ways[i].second->boss ? '1' : '0') + '.' +
         std::to_string(ways[i].first.metres) + '.' + std::to_string(ways[i].first.up) + '.' +
         std::to_string(ways[i].first.hour);
  return ways.empty() ? s + '-' : s;
}

// The newest kills, oldest first: " tk=<seq>.<tier>.<boss>.<id>.<index>;..." (" tk=-" with none).
inline std::string ring_words(const View &v) {
  std::string s = " tk=";
  const uint32_t first = v.kills > kRingSize ? v.kills - uint32_t(kRingSize) : 0;
  for (uint32_t q = first; q < v.kills; ++q) {
    const Kill &k = v.ring[q % kRingSize];
    if (q != first)
      s += ';';
    s += std::to_string(k.seq) + '.' + std::to_string(k.tier) + '.' + (k.boss ? '1' : '0') + '.' +
         std::to_string(k.spawn_id) + '.' + std::to_string(k.spawn_index);
  }
  return v.kills ? s : s + '-';
}

// A kept actor's character as the game thread found it: fight/tiers/paint.lua colours the actor at that address.
struct Paint {
  uint8_t tier = 0;
  bool boss = false;
  uint64_t character = 0; // its ASBCharacter, 0 when not found
};

// " tc=<tier>.<boss>.<hex address>;..." (" tc=-" with none). Hex in lower case without 0x; a character of 0 is left
// out.
inline std::string paint_words(const std::vector<Paint> &p) {
  std::string s = " tc=";
  bool any = false;
  for (const Paint &x : p) {
    if (!x.character)
      continue;
    char hex[17];
    std::snprintf(hex, sizeof hex, "%llx", static_cast<unsigned long long>(x.character));
    s += (any ? ";" : "") + std::to_string(x.tier) + '.' + (x.boss ? '1' : '0') + '.' + hex;
    any = true;
  }
  return any ? s : s + '-';
}

// coop-status.txt's tiers line (fight/tiers/tiers.lua reads it): tiers=<on|off|held|faulted> why=<word> run=<this
// DLL's run> seen=<n> raised=<n> kept=<n> full=<n> tk=<ring> tw=<ways> tc=<characters>.
inline std::string status_line(const char *state, const char *why, uint64_t run, const View &v,
                               const std::vector<Paint> &paint) {
  return std::string("tiers=") + state + " why=" + why + " run=" + std::to_string(run) +
         " seen=" + std::to_string(v.seen) + " raised=" + std::to_string(v.raised) + " kept=" + std::to_string(v.kept) +
         " full=" + std::to_string(v.full) + ring_words(v) + way_words(v) + paint_words(paint);
}

// A `tiers set` line as link/protocol.h parsed it: rates in millionths, effect ids.
inline Line line_of(const std::array<uint32_t, 2> &rate, const std::array<int32_t, 3> &effects) {
  Line l;
  l.hp = float(rate[0]) / 1e6f, l.atk = float(rate[1]) / 1e6f, l.effects = effects;
  return l;
}

// What watch() needs of a kept actor this turn.
struct Seen {
  bool present = false; // still in the logic actor map
  int32_t life = 0;
  uint32_t last_player = 0; // la +0x638
  bool placed = false;      // at read (FSBActor +0x4cc)
  float at[3] = {};
};

class Tiers {
public:
  Rng rng;
  bool boss_hp = false; // the boss MaxHP raise: off until game test 6 shows percent HP triggers (G3)

  // `tiers set <n> ...`; false for n outside 1-6, a rate outside 0-10 (NaN too) or a negative effect id.
  bool set(int n, const Line &l) {
    if (n < 1 || n > 6 || !(l.hp >= 0 && l.hp <= 10) || !(l.atk >= 0 && l.atk <= 10))
      return false;
    for (const int32_t id : l.effects)
      if (id < 0)
        return false;
    lines_[size_t(n - 1)] = l;
    lines_[size_t(n - 1)].set = true;
    return true;
  }
  // Drops every line: Lua sends this before each full group of `tiers set`, so a tier SP no longer marks open stops.
  void reset_lines() { lines_ = {}; }
  void force(uint8_t f) { force_ = f <= kForceBoss ? f : kForceNone; }
  // A map change (the arm generation moved): no actor of the old map counts.
  void clear() { seen_.clear(), kept_.clear(); }

  // The census over the actors of the map. rolling false (off or held): no actor is taken as seen, so it rolls when
  // rolling comes back; dead ones are still noted, so a pooled body that comes back alive rolls again. hp_value(guid)
  // gives an actor's stat 3 for the raise.
  template <class HpValue> std::vector<Raise> census(const std::vector<Actor> &actors, bool rolling, HpValue hp_value) {
    std::vector<Raise> out;
    std::vector<uint64_t> boss_zones; // zones of a live active boss's spawn row: that arena's adds never roll
    for (const Actor &a : actors)
      if (a.type == kTypeBoss && alive(a.life) && a.active && a.row.found)
        boss_zones.push_back(a.row.zone);
    for (const Actor &a : actors) {
      const auto s = seen_.find(a.guid);
      if (s != seen_.end() && !(s->second && alive(a.life))) {
        s->second = s->second || gone(a.life);
        continue;
      }
      if (!rolling)
        continue;
      if (!alive(a.life) && !gone(a.life))
        continue; // not made yet: look again next census
      if (!gone(a.life) && !a.active)
        continue; // parked by SB (a story boss before its event): look again once SB wakes it
      seen_[a.guid] = gone(a.life); // seen dead at first sight: it rolls when it comes back alive
      if (gone(a.life) || a.pending || a.controlled || a.player || a.spawn_id == 0 || !a.row.found)
        continue;
      uint8_t tier = 0;
      bool boss = false;
      if (a.type == kTypeBoss) {
        tier = boss_tier(), boss = tier != 0;
      } else if (a.type == kTypeMonster && !a.row.scripted && !in(boss_zones, a.row.zone)) {
        if (force_ == kForceBoss)
          tier = boss_tier(), boss = tier != 0;
        else if (force_ != kForceNone)
          tier = force_;
        else
          tier = roll(rng);
        if (tier != 0)
          force_ = kForceNone; // force boss with no boss line waits for one
      }
      if (tier == 0 || kept(a.guid))
        continue;
      const Line &l = lines_[size_t(boss ? tier + 2 : tier - 1)];
      if (!l.set)
        continue;
      if (kept_.size() >= kMaxKept) {
        ++full_;
        continue;
      }
      Raise r = raise_of(l, hp_value(a.guid), !boss || boss_hp);
      r.guid = a.guid, r.tier = tier, r.boss = boss;
      kept_.push_back({a.guid, tier, boss, a.spawn_id, a.spawn_index, false, {}});
      ++raised_;
      out.push_back(std::move(r));
    }
    return out;
  }

  // The kill watch over the kept actors, each turn. look(guid) gives what the map holds of it. Life 3 with our EVE as
  // the last player is a kill; life 3 by anyone else, 4 or 5, or an actor gone from the map leaves with no pay.
  template <class Look> void watch(uint32_t eve, Look look) {
    for (size_t i = 0; i < kept_.size();) {
      const Seen s = look(kept_[i].guid);
      if (s.present && !gone(s.life)) {
        if (s.placed)
          std::copy(s.at, s.at + 3, kept_[i].at), kept_[i].placed = true;
        ++i;
        continue;
      }
      if (s.present && s.life == 3 && eve != 0 && s.last_player == eve) {
        const Kept &k = kept_[i];
        ring_[seq_ % kRingSize] = {seq_ + 1, k.tier, k.boss, k.spawn_id, k.spawn_index};
        ++seq_;
      }
      kept_.erase(kept_.begin() + std::ptrdiff_t(i));
    }
  }

  // Whether census() needs this actor's spawn row: a boss each time (its zone holds adds back), else one not seen yet
  // or seen dead (a pooled body back alive rolls again). Rows of the others are never read.
  bool needs_row(uint32_t guid, uint8_t type) const {
    const auto s = seen_.find(guid);
    return type == kTypeBoss || s == seen_.end() || s->second;
  }
  View view() const {
    View v{seen_.size(), kept_.size(), raised_, full_, seq_, ring_, {}, {}, false, {}, {}};
    for (const Kept &k : kept_) {
      v.marks.push_back({k.guid, k.tier, k.boss});
      if (k.placed) {
        Spot s;
        s.tier = k.tier, s.boss = k.boss;
        std::copy(k.at, k.at + 3, s.at);
        v.spots.push_back(s);
      }
    }
    return v;
  }

  size_t seen() const { return seen_.size(); }
  uint32_t raised() const { return raised_; }
  size_t kept() const { return kept_.size(); }
  uint32_t full() const { return full_; }
  uint32_t kills() const { return seq_; }

  std::string ring_words() const { return tiers::ring_words(view()); }

private:
  struct Kept {
    uint32_t guid;
    uint8_t tier;
    bool boss;
    uint32_t spawn_id, spawn_index;
    bool placed;
    float at[3];
  };
  static bool in(const std::vector<uint64_t> &v, uint64_t x) {
    for (const uint64_t y : v)
      if (y == x)
        return true;
    return false;
  }
  bool kept(uint32_t guid) const {
    for (const Kept &k : kept_)
      if (k.guid == guid)
        return true;
    return false;
  }
  // The highest boss line Lua set (Lua sends lines 4-6 only up to SP's highest open tier); 0 with none.
  uint8_t boss_tier() const {
    for (uint8_t t = 3; t >= 1; --t)
      if (lines_[size_t(t + 2)].set)
        return t;
    return 0;
  }

  std::array<Line, 6> lines_{};
  std::unordered_map<uint32_t, bool> seen_; // GUID: seen dead since it was taken
  std::vector<Kept> kept_;
  std::array<Kill, kRingSize> ring_{};
  uint32_t seq_ = 0, raised_ = 0, full_ = 0;
  uint8_t force_ = kForceNone;
};

} // namespace coop::fight::tiers
