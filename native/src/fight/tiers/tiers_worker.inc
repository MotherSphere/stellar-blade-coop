// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// World tiers, the worker's side (fight/tiers/tiers.h): Lua's lines handed to the job, its fault said once and the
// tiers status line.

namespace coop::pose {

namespace {
bool tiers_fault_logged = false;
} // namespace

// "tiers on", "tiers off", "tiers set <1-6> ..." and "tiers force <0-4>" (link/protocol.h's Request::tiers 1 to 4).
// Off drops every line, as tiers.lua expects before a new group. Refused off the pinned build, after coop off and after
// the latch. Returns the line for the log, or an empty one for an accepted on, off or set (tiers.lua sends a group of
// up to 8 of them at each change).
std::string ask_tiers(const coop::Request &request) {
  if (!game_pinned || blocked || tiers_faulted || tiers_beat.latched())
    return std::string("tiers: refused ") + (blocked ? "after coop off" : !game_pinned ? "off the pinned build" : "after its fault");
  std::lock_guard<std::mutex> lock(tiers_m);
  switch (request.tiers) {
  case 1:
    tiers_on = true;
    return {};
  case 2:
    tiers_on = false;
    tiers_want.lines = {};
    ++tiers_want.seq;
    return {};
  case 3: {
    fight::tiers::Tiers check; // The core's own rule; link/protocol.h's bounds already hold it.
    const fight::tiers::Line l = fight::tiers::line_of(request.rate, request.effects);
    if (!check.set(int(request.number), l))
      return "tiers set: refused";
    tiers_want.lines[request.number - 1] = l;
    tiers_want.lines[request.number - 1].set = true;
    ++tiers_want.seq;
    return {};
  }
  case 4:
    tiers_want.force = uint8_t(request.number), tiers_want.forced = true;
    ++tiers_want.seq;
    return "tiers force " + std::to_string(request.number) + ": the next eligible spawn";
  default:
    return "tiers: refused";
  }
}

// Each worker pass: the fault, said once.
void tiers_pass() {
  static bool map_logged = false;
  if (tiers_beat.latched() && tiers_map_said[0] && !std::exchange(map_logged, true))
    say(tiers_map_said);
  if (!tiers_faulted || std::exchange(tiers_fault_logged, true))
    return;
  char text[300];
  std::snprintf(text, sizeof text, "tiers: fault 0x%08llx at %s reading 0x%llx, off until the game restarts",
                static_cast<unsigned long long>(tiers_fault_code.load()), fault_where(tiers_fault_rva).c_str(),
                static_cast<unsigned long long>(tiers_fault_address.load()));
  say(text);
}

// coop-status.txt's tiers line (fight/tiers/tiers.h's status_line). run: this DLL's start, so tiers.lua tells a new
// game run's kill numbers from the last one's.
std::string tiers_status() {
  static const uint64_t run = uint64_t(std::time(nullptr));
  using fight::tiers::Hold;
  fight::tiers::View v;
  {
    std::lock_guard<std::mutex> lock(tiers_view_m);
    v = tiers_view;
  }
  std::vector<fight::tiers::Paint> paint; // The last list, also while latched: tiers.lua reads it only while on.
  {
    std::lock_guard<std::mutex> lock(tiers_paint_m);
    paint = tiers_paint;
  }
  const Hold h = Hold(tiers_hold.load());
  const char *state = tiers_faulted || tiers_beat.latched() ? "faulted"
                      : !game_pinned || blocked || !tiers_on ? "off"
                      : h != Hold::none                     ? "held"
                                                            : "on";
  const char *why = tiers_faulted         ? "fault"
                    : tiers_beat.latched() ? tiers_beat.why()
                    : !game_pinned         ? "build"
                    : blocked              ? "off"
                    : !tiers_on            ? "none"
                                           : fight::tiers::hold_word(h);
  return fight::tiers::status_line(state, why, run, v, paint);
}

} // namespace coop::pose
