// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Raid bosses' native half, free of Windows: the parse of `raid spawn`'s fields, the spawn guards, the states, the
// death rule, the killer match and coop-status.txt's raid line (world/raids/raid.lua reads it). The logic job on SB's
// logic thread fills Env and Seen each turn, asks turn() what to do, makes the call and reports back with spawned()
// or watch(). tests/native/world/raids/raid_test.cpp checks this file.
//
// The facts (build 26123051, read in Ghidra):
// - ZoneTable row byte +0x25 is ESBZoneType (enumerators at 0x145e29730): 0 None, 1 Public, 2 TrainningRoom,
//   3 SpiritRoom, 4 TestZone, 5 BossChallenge, 6 Nikke. The boss spawns only in a Public zone.
// - FSBActor +0x2600 is ESBActorLifeState (enumerators at 0x145e279d0): 0 None, 1 Spawn, 2 Coma, 3 Dead, 4 Despawn,
//   5 Destroy, 6 Spawning. 0x141a6f32c writes 3 at death. 4 and 5 come only from the despawn path (the actor
//   manager's list 0x141ab0810, then the actor tick 0x141a590e0), with or without a death before. Only 3 is a death.
// - Logic actor +0x638 is the logic death's fallback killer GUID (0x141bafd31). EVE's own GUID is client +0x58.
//   Equal and not 0 is a kill by EVE. A kill whose cause argument was set may read 0 here: killer=0, no pay. It is
//   set when the boss targeted EVE or her hit landed (game/types.h's kLastPlayer): EVE engaged it, not only hit last.
// - World +0x1c4 is the camp process type (ESBInteractCamp at 0x145e2b1a0: 0 Interact, 1 InteractWithResetZone,
//   2 OnlyResetZone). 0x141ca7040 sets it to 1 at rest. 2 is a respawn request (read in game, game/travel.h).
#pragma once

#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <sstream>
#include <string>

namespace coop::raids {

constexpr uint8_t kZonePublic = 1;   // ESBZoneType Zone_Public (0x145e29730)
constexpr int32_t kLifeDead = 3;     // ESBActorLifeState_Dead at FSBActor +0x2600, written at death by 0x141a6f32c
constexpr int32_t kRespawning = 2;   // world +0x1c4 from a respawn request on
constexpr float kMaxRate = 50;       // catalogue hp and atk rates: 0 to 50

// The death rule: 4 (Despawn) and 5 (Destroy) also follow a plain despawn, so they are not a kill.
inline bool dead(int32_t life) { return life == kLifeDead; }

// `raid spawn <tier> <char> <spawn id> <index> <x> <y> <z> <yaw> <hp> <atk>`, the words after `raid spawn`.
struct Spawn {
  int tier = 0;
  int32_t char_id = 0;
  uint32_t spawn_id = 0, spawn_index = 0;
  float x = 0, y = 0, z = 0, yaw = 0, hp = 0, atk = 0;
};

namespace detail {
inline bool whole(const std::string &w, long long lo, long long hi, long long &out) {
  char *end = nullptr;
  out = std::strtoll(w.c_str(), &end, 10);
  return !w.empty() && *end == '\0' && out >= lo && out <= hi;
}
inline bool real(const std::string &w, float &out) {
  char *end = nullptr;
  out = std::strtof(w.c_str(), &end);
  return !w.empty() && *end == '\0' && std::isfinite(out);
}
} // namespace detail

// False for a field count other than 10, a tier outside 1-6, a negative id, an index outside 0-255, a place or yaw
// not finite or a rate outside 0-50. Char 0 is taken: NewActor returns null for it and the job answers nospawn.
inline bool parse_spawn(const std::string &line, Spawn &s) {
  std::istringstream in(line);
  std::string w[11];
  int n = 0;
  while (n < 11 && in >> w[n])
    ++n;
  if (n != 10)
    return false;
  long long v[4];
  const long long hi[4] = {6, INT32_MAX, UINT32_MAX, UINT8_MAX}; // SpawnIndex: NewActor's byte, logic actor +0x620.
  for (int i = 0; i < 4; ++i)
    if (!detail::whole(w[i], i == 0 ? 1 : 0, hi[i], v[i]))
      return false;
  float f[6];
  for (int i = 0; i < 6; ++i)
    if (!detail::real(w[4 + i], f[i]))
      return false;
  if (!(f[4] >= 0 && f[4] <= kMaxRate && f[5] >= 0 && f[5] <= kMaxRate))
    return false;
  s.tier = int(v[0]), s.char_id = int32_t(v[1]), s.spawn_id = uint32_t(v[2]), s.spawn_index = uint32_t(v[3]);
  s.x = f[0], s.y = f[1], s.z = f[2], s.yaw = f[3], s.hp = f[4], s.atk = f[5];
  return true;
}

enum class State { off, idle, asked, up, killed, gone, fault, refused };
// nospot: no raid spot is read in game yet (world/raids/spots.lua), so the native part spawns nothing and refuses.
enum class Why { none, theater, photo, eve, world, zone, nospawn, lost, drop, nospot };
enum class Do { none, spawn, watch }; // what the job does this turn

inline const char *state_word(State s) {
  static const char *const w[] = {"off", "idle", "asked", "up", "killed", "gone", "fault", "refused"};
  return w[int(s)];
}
inline const char *why_word(Why y) {
  static const char *const w[] = {"none",    "theater", "photo", "eve",  "world",
                                  "zone",    "nospawn", "lost",  "drop", "nospot"};
  return w[int(y)];
}

// The job's reads of the turn.
struct Env {
  bool theater = false, photo = false;
  uint32_t world = 0;    // the world FName's index at client +0x60
  uint8_t zone_type = 0; // ZoneTable row +0x25 of the zone at client +0x68; 0 without a row
  int32_t respawn = 0;   // world +0x1c4
  uint32_t eve = 0;      // client +0x58
};

// What FindActor gave for our GUID.
struct Seen {
  bool found = false;
  int32_t life = 0;         // FSBActor +0x2600
  int32_t hp = 0;           // stat 1
  uint32_t last_player = 0; // logic actor +0x638
};

class Raid {
public:
  // `raid spawn`. world: the world FName index the game thread read at the ask. False while off, faulted or with a
  // boss of ours asked or alive.
  bool ask_spawn(const Spawn &s, uint32_t world) {
    if (state_ == State::off || state_ == State::fault || state_ == State::asked || state_ == State::up)
      return false;
    spawn_ = s, world_ = world, guid_ = 0, hp_ = 0, by_ = 0, killer_ = false;
    set(State::asked, Why::none);
    return true;
  }

  // One turn of the logic job. Asked: the guards in order, then Do::spawn. Up: Do::watch, also in a cutscene or
  // photo mode, which only stop a spawn.
  Do turn(const Env &e) {
    if (state_ == State::up)
      return Do::watch;
    if (state_ != State::asked)
      return Do::none;
    const Why w = e.theater                  ? Why::theater
                  : e.photo                  ? Why::photo
                  : e.respawn >= kRespawning ? Why::eve
                  : e.world != world_        ? Why::world
                  : e.zone_type != kZonePublic ? Why::zone
                                               : Why::none;
    if (w != Why::none) {
      set(State::refused, w);
      return Do::none;
    }
    return Do::spawn;
  }

  // An asked spawn refused before any game read (the glue's: no spot is read in game yet).
  void refuse(Why w) {
    if (state_ == State::asked)
      set(State::refused, w);
  }

  // NewActor's answer: the GUID, or 0 for a null actor.
  void spawned(uint32_t guid) {
    if (state_ != State::asked)
      return;
    if (guid == 0)
      return set(State::refused, Why::nospawn);
    guid_ = guid;
    set(State::up, Why::none);
  }

  // The watch of one turn while up.
  void watch(const Seen &s, const Env &e) {
    if (state_ != State::up)
      return;
    if (!s.found)
      return set(State::gone, Why::lost);
    hp_ = s.hp;
    if (dead(s.life)) {
      by_ = s.last_player, killer_ = e.eve != 0 && s.last_player == e.eve;
      return set(State::killed, Why::none);
    }
    if (e.respawn >= kRespawning)
      return end(Why::eve);
    if (e.world != world_)
      return end(Why::world);
  }

  // `raid drop`: our boss despawns. A raid already over keeps its state.
  void drop() {
    if (state_ == State::up)
      end(Why::drop);
    else if (state_ == State::asked)
      set(State::gone, Why::drop);
  }

  // coop off and on. Off despawns a live boss once and refuses every spawn.
  void set_off(bool off) {
    if (state_ == State::fault || off == (state_ == State::off))
      return;
    if (!off)
      return set(State::idle, Why::none);
    const uint32_t g = state_ == State::up ? guid_ : 0;
    *this = Raid{};
    state_ = State::off, despawn_ = g;
  }

  // A fault caught by the part's guard: latched until the game restarts. A live boss despawns once.
  void fault() {
    if (state_ == State::up)
      despawn_ = guid_;
    set(State::fault, why_);
  }

  // The GUID the job sends to the despawn job, once; 0 for none. The job tries FindActor first.
  uint32_t take_despawn() {
    const uint32_t g = despawn_;
    despawn_ = 0;
    return g;
  }

  State state() const { return state_; }
  Why why() const { return why_; }
  uint32_t guid() const { return guid_; }
  bool killer() const { return killer_; }
  const Spawn &spawn() const { return spawn_; }

  // raid=<state> why=<word> tier=<t> guid=<n> hp=<n> killer=<0|1> by=<guid> world=<fname index>
  std::string status_line() const {
    return std::string("raid=") + state_word(state_) + " why=" + why_word(why_) + " tier=" +
           std::to_string(spawn_.tier) + " guid=" + std::to_string(guid_) + " hp=" + std::to_string(hp_) +
           " killer=" + (killer_ ? "1" : "0") + " by=" + std::to_string(by_) + " world=" + std::to_string(world_);
  }

private:
  void set(State s, Why w) { state_ = s, why_ = w; }
  void end(Why w) {
    despawn_ = guid_;
    set(State::gone, w);
  }

  State state_ = State::idle;
  Why why_ = Why::none;
  Spawn spawn_;
  uint32_t world_ = 0, guid_ = 0, by_ = 0, despawn_ = 0;
  int32_t hp_ = 0;
  bool killer_ = false;
};

} // namespace coop::raids
