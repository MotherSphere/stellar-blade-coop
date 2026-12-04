// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// fight.scaling's copy of fight/tiers' census and raise (fight/tiers/tiers.h: Tiers::census and raise_of) and of its job
// beat (fight/tiers/beat.h), without the rolls, the spawn rows, the kept actors and the kills. Pure: no Windows type, no
// game call. Enemy scaling raises every Monster and BossMonster by the player count: the job on SB's logic thread reads
// each actor into Actor, asks census() whom to raise, reads that actor's stats and makes the ApplyStat calls each Raise
// lists. One raise per actor: it keeps it until it leaves the map. Lua sends a new line only at a wave start in an SP
// run (or when the open world's count changes), so an actor alive at a change keeps the raise it got.
// tests/native/fight/scaling/scaling_test.cpp checks this file.
//
// The facts (build 26123051, read in Ghidra):
// - ESBActorStatType (enumerators 0x145e28920, {name, value} pairs): 1 HP, 3 MaxHPValue, 4 MaxHPRate, 12 Stamina,
//   13 MaxStamina, 28 PhysicAttackPowerRate. FSBActor holds stat t at +0x118 + 4t (SetStat 0x141a68770 stores it at
//   0x141a6879b).
// - SetStat derives MaxHP (2) = (1 + stat 4) x stat 3 and PhysicAttackPower (26) = (1 + stat 28) x stat 27 whenever
//   either changes. So a raise r of MaxHP is (1 + stat 4) x (r - 1) on stat 4; it gains stat 3 x that of MaxHP, which HP
//   then gets too. The attack raise goes through stat 28 the same way.
// - The stat apply 0x141a64f60 (ApplyStat 0x141ba9960 calls it at 0x141ba9a5e) clamps HP to MaxHP and Stamina (12) to
//   MaxStamina (13), and MaxStamina is stored as it comes. So the max goes first, then its value.
// - 0x141c78870 truncates the deltas of stats 1, 3, 12 and 13 to whole units, not those of 4 or 28: the balance deltas
//   are rounded here.
// - ApplyStat returns at once for stat 1 while logic actor +0x414 (pending death) is set or the FSBActor's (logic actor
//   +0x60) life +0x2600 is 3 to 5 (0x141ba99a4).
// - ESBActorType (enumerators 0x145e26ec0): 3 Monster, 4 BossMonster, at FSBActor +0x368 (SetBattleMode 0x141a7db90
//   reads it at 0x141a7e1a8). FSBActor +0x26a8: active (SetActiveActor 0x141a51c60 compares it at 0x141a51c79).
#pragma once

#include <array>
#include <atomic>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <string>
#include <unordered_map>
#include <vector>

#include "game/types.h" // fight::Job, kRing, kHeartbeatMs, kFallbackMs, kNever

namespace coop::scaling {

constexpr int kStatHp = 1, kStatMaxHpValue = 3, kStatMaxHpRate = 4, kStatStamina = 12, kStatMaxStamina = 13,
              kStatAttackRate = 28; // ESBActorStatType, from its enumerators at 0x145e28920
constexpr uint8_t kTypeMonster = 3, kTypeBoss = 4; // ESBActorType, from its enumerators at 0x145e26ec0
constexpr uint32_t kMaxPlayers = 4;
constexpr float kMaxScale = 10;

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
};

// The stats of one actor the raise reads (FSBActor +0x118 + 4t).
struct Stats {
  float max_hp_value = 0, max_hp_rate = 0; // stats 3 and 4
  float stamina = 0, max_stamina = 0;      // stats 12 and 13
  float attack_rate = 0;                   // stat 28
};

// One `scaling set` line: the players and the four scales (1 to kMaxScale).
struct Line {
  bool set = false;
  uint32_t n = 1;
  float hp = 1, balance = 1, attack = 1, boss = 1;
};

// What the job does to one actor: the stat deltas in order.
struct Raise {
  uint32_t guid = 0;
  bool boss = false;
  struct Stat {
    int id;
    float delta;
  };
  std::vector<Stat> stats;
};

// The deltas of a line on an actor: MaxHPRate and HP by the boss scale for a BossMonster (else the HP scale), then
// MaxStamina and Stamina by the balance scale (whole units), then PhysicAttackPowerRate by the attack scale. A scale of 1
// adds nothing.
inline Raise raise_of(const Line &l, bool boss, const Stats &s) {
  Raise r;
  const float hp = boss ? l.boss : l.hp;
  if (hp > 1) {
    const float rate = (1 + s.max_hp_rate) * (hp - 1);
    r.stats.push_back({kStatMaxHpRate, rate});
    r.stats.push_back({kStatHp, s.max_hp_value * rate}); // the MaxHP gained, so the actor keeps its share of HP
  }
  if (l.balance > 1) {
    const float max = std::round(s.max_stamina * (l.balance - 1)), now = std::round(s.stamina * (l.balance - 1));
    if (max >= 1)
      r.stats.push_back({kStatMaxStamina, max});
    if (max >= 1 && now >= 1)
      r.stats.push_back({kStatStamina, now});
  }
  if (l.attack > 1)
    r.stats.push_back({kStatAttackRate, (1 + s.attack_rate) * (l.attack - 1)});
  return r;
}

// A `scaling set` line as link/protocol.h parsed it: the scales in millionths.
inline Line line_of(uint32_t n, const std::array<uint32_t, 4> &scale) {
  Line l;
  l.n = n, l.hp = float(scale[0]) / 1e6f, l.balance = float(scale[1]) / 1e6f, l.attack = float(scale[2]) / 1e6f,
  l.boss = float(scale[3]) / 1e6f;
  return l;
}

// Why new raises are held (status line why=): a map load, a net mode other than 0, a cutscene or photo mode. Unlike
// world tiers, any zone type counts, an SP arena included.
enum class Hold : uint8_t { none, load, net, theater, photo };
inline const char *hold_word(Hold h) {
  static const char *const w[] = {"none", "load", "net", "theater", "photo"};
  return w[size_t(h)];
}

// coop-status.txt's scaling line (fight/scaling/scaling.lua reads it): scaling=<on|off> n=<players> seen=<n>
// raised=<n> why=<word>.
inline std::string status_line(bool on, const char *why, uint32_t n, size_t seen, uint32_t raised) {
  return std::string("scaling=") + (on ? "on" : "off") + " n=" + std::to_string(n) + " seen=" + std::to_string(seen) +
         " raised=" + std::to_string(raised) + " why=" + why;
}

class Scaling {
public:
  // `scaling set`; false for n outside 1 to kMaxPlayers or a scale outside 1 to kMaxScale (NaN too).
  bool set(const Line &l) {
    for (const float x : {l.hp, l.balance, l.attack, l.boss})
      if (!(x >= 1 && x <= kMaxScale))
        return false;
    if (l.n < 1 || l.n > kMaxPlayers)
      return false;
    line_ = l;
    line_.set = true;
    return true;
  }
  // `scaling off`: no new raise. The actors seen stay seen.
  void off() { line_ = {}; }
  bool on() const { return line_.set; }
  const Line &line() const { return line_; }
  // A map change: no actor of the old map counts.
  void clear() { seen_.clear(); }

  // The census over the actors of the map (fight/tiers' rule). rolling false (held) or no line: no actor is taken as
  // seen, so it is raised once both hold; dead ones are still noted, so a pooled body that comes back alive is raised
  // again. stats(guid) gives an actor's stats for its raise.
  template <class StatsOf> std::vector<Raise> census(const std::vector<Actor> &actors, bool rolling, StatsOf stats) {
    std::vector<Raise> out;
    for (const Actor &a : actors) {
      const auto s = seen_.find(a.guid);
      if (s != seen_.end() && !(s->second && alive(a.life))) {
        s->second = s->second || gone(a.life);
        continue;
      }
      if (!rolling || !line_.set)
        continue;
      if (!alive(a.life) && !gone(a.life))
        continue; // not made yet: look again next census
      if (!gone(a.life) && !a.active)
        continue; // parked by SB (a story boss before its event): look again once SB wakes it
      seen_[a.guid] = gone(a.life); // seen dead at first sight: it is raised when it comes back alive
      if (gone(a.life) || a.pending || a.controlled || a.player || (a.type != kTypeMonster && a.type != kTypeBoss))
        continue;
      Raise r = raise_of(line_, a.type == kTypeBoss, stats(a.guid));
      r.guid = a.guid, r.boss = a.type == kTypeBoss;
      ++raised_;
      out.push_back(std::move(r));
    }
    return out;
  }

  size_t seen() const { return seen_.size(); }
  uint32_t raised() const { return raised_; }

private:
  Line line_{};
  std::unordered_map<uint32_t, bool> seen_; // GUID: seen dead since it was taken
  uint32_t raised_ = 0;
};

// fight/tiers/beat.h's Beat, copied: the game thread arms one job of a ring of 8 when the last arm has not run for
// 500 ms and the logic turn moved. The job pushes itself again from inside SB's drain each turn, where it lands on the
// next turn. A ring's worth of pushes that never ran latches the part (why noturn). A bumped generation makes every
// older entry stale.
class Beat {
public:
  void init(const void *vtable) {
    for (fight::Job &j : ring_)
      j.vtable = vtable;
  }

  // Game thread, each frame. go: on, SB's globals made, the net mode 0 and the turn read. paused: SB holds a pause tag.
  // task: logic +0x5c0, a logic task in flight (an arm then waits up to 500 ms). The job to push now, or null.
  fight::Job *arm(bool go, uint32_t turn, bool paused, uint64_t task, uint64_t now_ms) {
    if (!go || latched_) {
      armed_ = waiting_ = false;
      return nullptr;
    }
    if (paused) {
      heartbeat_ms_ = now_ms;
      waiting_ = false;
      return nullptr;
    }
    const bool beats = now_ms < heartbeat_ms_ + fight::kHeartbeatMs, still = turn == seen_turn_;
    seen_turn_ = turn;
    if (armed_ && (beats || still)) {
      waiting_ = waiting_ && !beats;
      return nullptr;
    }
    if (task) {
      if (!waiting_)
        waiting_ = true, waiting_ms_ = now_ms;
      if (now_ms < waiting_ms_ + fight::kFallbackMs)
        return nullptr;
    }
    waiting_ = false;
    if (++idle_arms_ > fight::kRing) {
      latch("noturn");
      return nullptr;
    }
    fight::Job &j = ring_[next_++ % fight::kRing];
    j.last_turn = fight::kNever;
    j.generation = generation_ + 1;
    ++generation_;
    heartbeat_ms_ = now_ms;
    armed_ = true;
    return &j;
  }

  // Logic thread, before any read: an old arm's job, which returns with no latch.
  bool stale(const fight::Job &job) const { return job.generation != generation_; }
  // Logic thread, first in Simulate: false for an old arm's job or a second run in one turn.
  bool fresh(fight::Job &job, uint32_t turn) {
    if (job.generation != generation_)
      return false;
    idle_arms_ = 0;
    return job.last_turn != turn;
  }
  // Logic thread, once the turn's work is done.
  void worked(fight::Job &job, uint32_t turn, uint64_t now_ms) {
    job.last_turn = turn;
    heartbeat_ms_ = now_ms;
  }

  // A latch from either thread: no arm again until the game restarts. The first why stays.
  void latch(const char *why) {
    const char *none = nullptr;
    why_.compare_exchange_strong(none, why);
    latched_ = true;
  }
  bool latched() const { return latched_; }
  const char *why() const {
    const char *w = why_;
    return w ? w : "none";
  }

private:
  fight::Job ring_[fight::kRing]; // Never freed: SB's queue may hold one. The DLL is pinned.
  std::atomic<uint32_t> generation_{0}, idle_arms_{0};
  std::atomic<uint64_t> heartbeat_ms_{0};
  std::atomic<bool> latched_{false};
  std::atomic<const char *> why_{nullptr};
  uint32_t seen_turn_ = fight::kNever; // The game thread's.
  size_t next_ = 0;
  bool armed_ = false, waiting_ = false;
  uint64_t waiting_ms_ = 0;
};

} // namespace coop::scaling
