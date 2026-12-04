// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// fight.scaling's copy of fight/tiers/tiers_worker.inc's ask, pass and status.
// Part of glue/tick.cpp, one translation unit with it (see there).
// Enemy scaling, the worker's side (fight/scaling/scaling.h): Lua's line handed to the job, its fault said once and the
// scaling status line.

namespace coop::pose {

namespace {
bool scaling_fault_logged = false;
} // namespace

// "scaling set <n> <hp> <balance> <attack> <boss>" and "scaling off" (link/protocol.h's Request::scaling 1 and 2).
// Refused off the pinned build, after coop off and after the latch. Returns the line for the log.
std::string ask_scaling(const coop::Request &request) {
  if (!game_pinned || blocked || scaling_faulted || scaling_beat.latched())
    return std::string("scaling: refused ") +
           (blocked ? "after coop off" : !game_pinned ? "off the pinned build" : "after its fault");
  std::lock_guard<std::mutex> lock(scaling_m);
  if (request.scaling == 2) {
    scaling_on = false;
    scaling_want.line = {};
    ++scaling_want.seq;
    return "scaling: off";
  }
  coop::scaling::Scaling check; // The core's own rule; link/protocol.h's bounds already hold it.
  const coop::scaling::Line l = coop::scaling::line_of(request.number, request.scales);
  if (request.scaling != 1 || !check.set(l))
    return "scaling: refused";
  scaling_want.line = check.line();
  ++scaling_want.seq;
  scaling_on = true;
  return "scaling: n=" + std::to_string(request.number);
}

// Each worker pass: the refused map and the fault, said once.
void scaling_pass() {
  static bool map_logged = false;
  if (scaling_beat.latched() && scaling_map_said[0] && !std::exchange(map_logged, true))
    say(scaling_map_said);
  if (!scaling_faulted || std::exchange(scaling_fault_logged, true))
    return;
  char text[300];
  std::snprintf(text, sizeof text, "scaling: fault 0x%08llx at %s reading 0x%llx, off until the game restarts",
                static_cast<unsigned long long>(scaling_fault_code.load()), fault_where(scaling_fault_rva).c_str(),
                static_cast<unsigned long long>(scaling_fault_address.load()));
  say(text);
}

// coop-status.txt's scaling line (fight/scaling/scaling.h's status_line): on while Lua's line is set and nothing
// latched; why the hold (or why off).
std::string scaling_status() {
  using coop::scaling::Hold;
  coop::scaling::Line l;
  {
    std::lock_guard<std::mutex> lock(scaling_m);
    l = scaling_want.line;
  }
  const bool latched = scaling_faulted || scaling_beat.latched();
  const bool on = game_pinned && !blocked && !latched && scaling_on && l.set;
  const char *why = scaling_faulted ? "fault"
                    : latched       ? scaling_beat.why()
                    : !game_pinned  ? "build"
                    : blocked       ? "off"
                    : !on           ? "none"
                                    : coop::scaling::hold_word(Hold(scaling_hold.load()));
  return coop::scaling::status_line(on, why, on ? l.n : 1, scaling_seen.load(), scaling_raised.load());
}

} // namespace coop::pose
