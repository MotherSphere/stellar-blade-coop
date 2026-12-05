// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Raid bosses' native decisions on the build machine: the request parse and its bounds, the spawn guards in order, the
// states, the death rule, the killer match, EVE's death and the map change, drop, coop off, the fault latch, the
// despawn asked once and the status line. Neutral numbers.
#include "world/raids/raid.h"

#include <cassert>
#include <cstdio>
#include <string>

using namespace coop::raids;

namespace {

constexpr uint32_t kEve = 77, kWorld = 5, kBoss = 900;

// The turn's reads with every guard passing.
Env env() {
  Env e;
  e.world = kWorld, e.zone_type = kZonePublic, e.respawn = 1, e.eve = kEve;
  return e;
}

Spawn spawn_of(const std::string &line) {
  Spawn s;
  const bool ok = parse_spawn(line, s);
  assert(ok);
  return s;
}

// A raid with tier 2 up: asked in world kWorld, spawned as kBoss.
Raid up() {
  Raid r;
  assert(r.ask_spawn(spawn_of("2 4100 0 0 10.5 -20 300 90 1.5 0.25"), kWorld));
  assert(r.turn(env()) == Do::spawn);
  r.spawned(kBoss);
  return r;
}

Seen alive() {
  Seen s;
  s.found = true, s.life = 1, s.hp = 5000;
  return s;
}

bool has(const std::string &s, const std::string &part) { return s.find(part) != std::string::npos; }

} // namespace

int main() {
  { // parse_spawn: the ten fields, then each bound refused.
    Spawn s;
    assert(parse_spawn("3 4100 7 2 10.5 -20 300 90 1.5 0.25", s));
    assert(s.tier == 3 && s.char_id == 4100 && s.spawn_id == 7 && s.spawn_index == 2);
    assert(s.x == 10.5f && s.y == -20 && s.z == 300 && s.yaw == 90 && s.hp == 1.5f && s.atk == 0.25f);
    const char *bad[] = {
        "",                                       // nothing
        "3 4100 7 2 10.5 -20 300 90 1.5",         // nine fields
        "3 4100 7 2 10.5 -20 300 90 1.5 0.25 9",  // eleven
        "0 4100 7 2 0 0 0 0 0 0",                 // tier 0
        "7 4100 7 2 0 0 0 0 0 0",                 // tier 7
        "3 -1 7 2 0 0 0 0 0 0",                   // negative char
        "3 4100 -7 2 0 0 0 0 0 0",                // negative spawn id
        "3 4100 7 2 nan 0 0 0 0 0",               // NaN place
        "3 4100 7 2 0 0 inf 0 0 0",               // infinite place
        "3 4100 7 2 0 0 0 0 51 0",                // hp rate over 50
        "3 4100 7 2 0 0 0 0 0 -1",                // negative atk rate
        "3 4100 7 2 0 0 0 0 0 x",                 // not a number
        "3x 4100 7 2 0 0 0 0 0 0",                // trailing text in a field
    };
    for (const char *b : bad)
      assert(!parse_spawn(b, s));
    assert(parse_spawn("1 0 0 0 0 0 0 0 0 50", s) && s.char_id == 0); // char 0 goes on: NewActor's null is nospawn
  }

  { // A fresh raid is idle, asks nothing of the job and prints its line.
    Raid r;
    assert(r.state() == State::idle && r.turn(env()) == Do::none && r.take_despawn() == 0);
    assert(r.status_line() == "raid=idle why=none tier=0 guid=0 hp=0 killer=0 by=0 world=0");
  }

  { // The guards, in order: theater, photo, EVE respawning, another world, a zone not Public.
    struct Case {
      void (*bend)(Env &);
      const char *why;
    } cases[] = {
        {[](Env &e) { e.theater = true, e.photo = true; }, "theater"},
        {[](Env &e) { e.photo = true, e.zone_type = 5; }, "photo"},
        {[](Env &e) { e.respawn = 2, e.world = 6; }, "eve"},
        {[](Env &e) { e.world = 6, e.zone_type = 5; }, "world"},
        {[](Env &e) { e.zone_type = 5; }, "zone"},
        {[](Env &e) { e.zone_type = 0; }, "zone"},
    };
    for (const Case &c : cases) {
      Raid r;
      assert(r.ask_spawn(spawn_of("1 4100 0 0 0 0 0 0 0 0"), kWorld));
      assert(r.state() == State::asked);
      Env e = env();
      c.bend(e);
      assert(r.turn(e) == Do::none);
      assert(r.state() == State::refused && std::string(why_word(r.why())) == c.why);
      assert(r.turn(env()) == Do::none); // a refusal is not retried
    }
  }

  { // A null NewActor: refused why=nospawn, no GUID kept.
    Raid r;
    assert(r.ask_spawn(spawn_of("1 0 0 0 0 0 0 0 0 0"), kWorld));
    assert(r.turn(env()) == Do::spawn);
    r.spawned(0);
    assert(r.state() == State::refused && r.why() == Why::nospawn && r.guid() == 0);
    assert(has(r.status_line(), "raid=refused why=nospawn tier=1 guid=0"));
  }

  { // Up: the job watches the GUID each turn and the line carries the boss's HP and world.
    Raid r = up();
    assert(r.state() == State::up && r.guid() == kBoss);
    assert(r.turn(env()) == Do::watch);
    r.watch(alive(), env());
    assert(r.state() == State::up);
    assert(r.status_line() == "raid=up why=none tier=2 guid=900 hp=5000 killer=0 by=0 world=5");
    // A second spawn while ours is alive is refused and leaves the watch on.
    assert(!r.ask_spawn(spawn_of("3 4100 0 0 0 0 0 0 0 0"), kWorld));
    assert(r.state() == State::up && r.guid() == kBoss && r.turn(env()) == Do::watch);
  }

  { // The death rule: only life 3 (Dead) is a death. 4 (Despawn) and 5 (Destroy) also end a plain despawn.
    assert(dead(3));
    for (const int32_t life : {0, 1, 2, 4, 5, 6})
      assert(!dead(life));
  }

  { // A death with EVE's GUID at +0x638: killed killer=1.
    Raid r = up();
    Seen s = alive();
    s.life = 3, s.hp = 0, s.last_player = kEve;
    r.watch(s, env());
    assert(r.state() == State::killed && r.killer());
    assert(r.status_line() == "raid=killed why=none tier=2 guid=900 hp=0 killer=1 by=77 world=5");
    assert(r.turn(env()) == Do::none && r.take_despawn() == 0); // the body stays; the level removes it
  }

  { // A death with another GUID, or with 0 for both: killed killer=0.
    for (const uint32_t by : {uint32_t(12), uint32_t(0)}) {
      Raid r = up();
      Seen s = alive();
      s.life = 3, s.last_player = by;
      Env e = env();
      e.eve = by == 0 ? 0 : kEve;
      r.watch(s, e);
      assert(r.state() == State::killed && !r.killer());
      assert(has(r.status_line(), "killer=0 by=" + std::to_string(by)));
    }
  }

  { // Life 4 or 5 is a despawn, not a kill: the watch goes on until FindActor gives null.
    for (const int32_t life : {4, 5}) {
      Raid r = up();
      Seen s = alive();
      s.life = life;
      r.watch(s, env());
      assert(r.state() == State::up);
    }
  }

  { // FindActor null: gone why=lost, nothing to despawn.
    Raid r = up();
    r.watch(Seen{}, env());
    assert(r.state() == State::gone && r.why() == Why::lost && r.take_despawn() == 0);
  }

  { // EVE's death or reload while up: gone why=eve, the despawn asked once.
    Raid r = up();
    Env e = env();
    e.respawn = 2;
    r.watch(alive(), e);
    assert(r.state() == State::gone && r.why() == Why::eve);
    assert(r.take_despawn() == kBoss && r.take_despawn() == 0);
  }

  { // A new world while up: gone why=world, the despawn asked once.
    Raid r = up();
    Env e = env();
    e.world = 6;
    r.watch(alive(), e);
    assert(r.state() == State::gone && r.why() == Why::world);
    assert(r.take_despawn() == kBoss && r.take_despawn() == 0);
  }

  { // A cutscene or photo mode while up: the watch goes on, reads only.
    Raid r = up();
    Env e = env();
    e.theater = true, e.photo = true;
    assert(r.turn(e) == Do::watch);
    r.watch(alive(), e);
    assert(r.state() == State::up);
  }

  { // raid drop: up gives gone why=drop and one despawn; asked gives gone with none; idle stays idle.
    Raid r = up();
    r.drop();
    assert(r.state() == State::gone && r.why() == Why::drop && r.take_despawn() == kBoss && r.take_despawn() == 0);
    Raid a;
    assert(a.ask_spawn(spawn_of("1 4100 0 0 0 0 0 0 0 0"), kWorld));
    a.drop();
    assert(a.state() == State::gone && a.why() == Why::drop && a.take_despawn() == 0 && a.turn(env()) == Do::none);
    Raid i;
    i.drop();
    assert(i.state() == State::idle);
  }

  { // A drop after the kill keeps killed, so Lua still pays it.
    Raid r = up();
    Seen s = alive();
    s.life = 3, s.last_player = kEve;
    r.watch(s, env());
    r.drop();
    assert(r.state() == State::killed && r.take_despawn() == 0);
  }

  { // A new spawn after the end of the last one is taken.
    Raid r = up();
    r.drop();
    (void)r.take_despawn();
    assert(r.ask_spawn(spawn_of("4 4100 0 0 0 0 0 0 0 0"), kWorld));
    assert(r.state() == State::asked && r.guid() == 0 && r.turn(env()) == Do::spawn);
  }

  { // coop off: despawn once, then raid=off; a spawn is refused until coop on.
    Raid r = up();
    r.set_off(true);
    assert(r.state() == State::off && r.take_despawn() == kBoss && r.take_despawn() == 0);
    assert(r.status_line() == "raid=off why=none tier=0 guid=0 hp=0 killer=0 by=0 world=0");
    assert(!r.ask_spawn(spawn_of("1 4100 0 0 0 0 0 0 0 0"), kWorld) && r.turn(env()) == Do::none);
    r.set_off(false);
    assert(r.state() == State::idle && r.ask_spawn(spawn_of("1 4100 0 0 0 0 0 0 0 0"), kWorld));
  }

  { // A fault: latched, despawn once, raid=fault for good.
    Raid r = up();
    r.fault();
    assert(r.state() == State::fault && r.take_despawn() == kBoss && r.take_despawn() == 0);
    r.set_off(false);
    r.drop();
    assert(!r.ask_spawn(spawn_of("1 4100 0 0 0 0 0 0 0 0"), kWorld));
    assert(r.state() == State::fault && r.turn(env()) == Do::none);
    assert(has(r.status_line(), "raid=fault"));
  }

  { // refuse: an asked spawn refused before any read keeps the asked tier; a raid not asked is left alone.
    Raid r;
    assert(r.ask_spawn(spawn_of("2 5004001 41 0 1 2 3 90 1.5 0.5"), kWorld));
    r.refuse(Why::nospot);
    assert(r.state() == State::refused && std::string(why_word(r.why())) == "nospot" &&
           r.status_line().rfind("raid=refused why=nospot tier=2 ", 0) == 0);
    Raid idle;
    idle.refuse(Why::nospot);
    assert(idle.state() == State::idle);
    // The spawn index is a byte (logic actor +0x620): 255 passes, 256 does not.
    Spawn s;
    assert(parse_spawn("2 5004001 41 255 1 2 3 90 1.5 0.5", s) && !parse_spawn("2 5004001 41 256 1 2 3 90 1.5 0.5", s));
  }
  std::puts("raid_test: ok");
  return 0;
}
