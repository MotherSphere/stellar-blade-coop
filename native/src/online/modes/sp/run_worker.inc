// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// coop sp start and coop sp back, the worker's side (online/modes/sp/run.h): Lua's three requests, the log lines of
// the game thread's answers and the sprun status line.

namespace coop::pose {

namespace {
uint32_t sprun_count = 0;  // The requests answered or handed over, the worker's.
uint32_t sprun_logged = 0; // The last answer said.
uint32_t sprun_said = 0;   // The request whose answer is awaited.
bool sprun_fault_logged = false;
} // namespace

// "sprun list", "sprun start <tier 1-6> <stage word>" and "sprun back" (link/protocol.h's Request::sprun 1, 2 or 3,
// the tier in Request::number and the stage word in Request::stage), for the game thread's next frame. A request it
// has not taken yet is replaced. Refused off the pinned build, after coop off and after the latch's fault: the answer
// then reads off, build or fault with no call made. Another number than 1 to 3 is refused with verb, no call made.
std::string ask_sprun(const coop::Request &request) {
  sprun::Ask ask;
  ask.asks = ++sprun_count;
  ask.verb = sprun::verb_of(request.sprun);
  ask.tier = request.number;
  // A longer word would be cut here and could name another stage.
  static_assert(coop::kMaxStage <= sprun::kStageChars, "the parse's cap must fit the stage word's room");
  std::snprintf(ask.stage, sizeof ask.stage, "%s", request.stage.c_str()); // At most kStageChars, cut by the parse.
  const std::string head = std::string("sprun ") + sprun::verb_word(ask.verb);
  if (!game_pinned || sprun_faulted || blocked || ask.verb == sprun::Verb::none) {
    sprun::Answer a;
    a.asks = ask.asks, a.verb = ask.verb;
    a.why = blocked         ? sprun::Why::off
            : sprun_faulted ? sprun::Why::fault
            : !game_pinned  ? sprun::Why::build
                            : sprun::Why::verb;
    sprun_done = sprun::pack(a);
    sprun_logged = a.asks;
    return head + ": refused " + sprun::why_word(a.why);
  }
  ask.coop = saves_now() == slot::Saves::coop;
  {
    std::lock_guard<std::mutex> lock(sprun_m);
    sprun_ask = ask;
  }
  sprun_said = ask.asks;
  return head + " asked: at the game thread's next frame";
}

// Each worker pass: one line for each answer of the game thread, a list's key texts after its line. The fault is said
// once, with a warning when it came while SB's entry or the way back's writes ran.
void sprun_pass() {
  if (sprun_faulted) {
    if (std::exchange(sprun_fault_logged, true))
      return;
    char text[400];
    std::snprintf(text, sizeof text, "sprun: fault 0x%08llx at %s reading 0x%llx, off until the game restarts%s",
                  static_cast<unsigned long long>(sprun_fault_code.load()), fault_where(sprun_fault_rva).c_str(),
                  static_cast<unsigned long long>(sprun_fault_address.load()),
                  sprun_writing ? "; it came while the run flags were written: quit to the title without saving" : "");
    say(text);
    return;
  }
  const sprun::Answer a = sprun::unpack(sprun_done);
  if (a.asks == sprun_logged || a.asks != sprun_said)
    return;
  sprun_logged = a.asks;
  sprun::Steps t;
  {
    std::lock_guard<std::mutex> lock(sprun_view_m);
    t = sprun_steps;
  }
  say(sprun::describe(a, t, sprun_listed_total));
  if (a.verb != sprun::Verb::list || a.why != sprun::Why::none)
    return;
  for (uint32_t i = 0, n = sprun_listed_count; i < n && i < sprun::kMaxStages; ++i)
    say(sprun::list_line(i + 1, sprun_listed[i].key, sprun_listed[i].ok));
}

// coop-status.txt's sprun line (online/modes/sp/run.h's status_line).
std::string sprun_status() {
  sprun::Snap s;
  sprun::Steps t;
  {
    std::lock_guard<std::mutex> lock(sprun_view_m);
    s = sprun_snap, t = sprun_steps;
  }
  return sprun::status_line(sprun_done, sprun_faulted, sprun_faulted ? fault_where(sprun_fault_rva) : std::string(), s,
                            t);
}

} // namespace coop::pose
