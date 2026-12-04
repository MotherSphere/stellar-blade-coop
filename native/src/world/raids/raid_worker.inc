// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// Raid bosses, the worker's side (world/raids/raid.h): Lua's raid spawn and raid drop, and the raid status line. No
// raid spot is read in game yet (every one in world/raids/spots.lua has no place), so a spawn is checked and refused
// with why nospot, with no game read and no SB call. The game half (NewActor, the watch on SB's logic thread) comes
// with the first spot read in game. Everything here runs on the worker only.

namespace coop::pose {

namespace {
raids::Raid raid_core; // The worker's.
} // namespace

// "raid spawn <ten fields>" (Request::raid 1, the fields in Request::text) and "raid drop" (2). Returns the log line.
std::string ask_raid(const coop::Request &request) {
  raid_core.set_off(blocked || !game_pinned);
  if (request.raid == 2) {
    raid_core.drop();
    return std::string("raid drop: ") + raids::state_word(raid_core.state());
  }
  raids::Spawn s;
  if (!raids::parse_spawn(request.text, s))
    return "raid spawn: refused, a field is out of bounds";
  if (!raid_core.ask_spawn(s, 0))
    return std::string("raid spawn: refused while ") + raids::state_word(raid_core.state());
  raid_core.refuse(raids::Why::nospot);
  return "raid spawn: refused, no raid spot is read in game yet";
}

// coop-status.txt's raid line (world/raids/raid.h's status_line); off after coop off and off the pinned build.
std::string raid_status() {
  raid_core.set_off(blocked || !game_pinned);
  return raid_core.status_line();
}

} // namespace coop::pose
