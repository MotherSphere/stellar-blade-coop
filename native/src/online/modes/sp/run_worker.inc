// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// coop sp start and coop sp back, the worker's side (online/modes/sp/run.h): Lua's three requests, the log lines of
// the game thread's answers and the sprun status line. The SP clerk's choice list (online/modes/sp/xion/clerk.h): its
// on and off, their log lines and the spclerk status line.

namespace coop::pose {

namespace {
uint32_t spclerk_logged = 0; // The clerk's last answer said.
bool spclerk_fault_logged = false;
spclerk::Status spclerk_read() {
  const uint64_t w = spclerk_word;
  spclerk::Status s;
  s.asks = uint32_t(w >> 32), s.want = (w >> 24) & 1, s.why = spclerk::Why((w >> 16) & 0xff);
  s.shape = spclerk::Shape((w >> 8) & 0xff);
  s.faulted = spclerk_faulted;
  if (s.faulted)
    s.fault = fault_where(spclerk_fault_rva);
  return s;
}
// Each worker pass: the clerk's answers and fault, said once each.
void spclerk_pass() {
  if (spclerk_faulted) {
    if (std::exchange(spclerk_fault_logged, true))
      return;
    char text[300];
    std::snprintf(text, sizeof text,
                  "spclerk fault 0x%08llx in %s reading 0x%llx: the SP clerk's choices stay as they are until the "
                  "game restarts",
                  static_cast<unsigned long long>(spclerk_fault_code.load()), fault_where(spclerk_fault_rva).c_str(),
                  static_cast<unsigned long long>(spclerk_fault_address.load()));
    say(text);
  } else if (const spclerk::Status s = spclerk_read(); s.asks != spclerk_logged) {
    spclerk_logged = s.asks;
    say(std::string("spclerk") + (s.want ? " on" : " off") +
        (s.why == spclerk::Why::none ? std::string(": his list reads ") + spclerk::shape_word(s.shape)
                                     : std::string(" refused: ") + spclerk::why_word(s.why) + ", his list reads " +
                                           spclerk::shape_word(s.shape)));
  }
}
uint32_t sprun_count = 0;  // The requests answered or handed over, the worker's.
uint32_t sprun_logged = 0; // The last answer said.
uint32_t sprun_said = 0;   // The request whose answer is awaited.
bool sprun_fault_logged = false;
} // namespace

// "sprun list", "sprun start <tier 1-6> <stage word>" and "sprun back" (link/protocol.h's Request::sprun 1, 2 or 3,
// the tier in Request::number and the stage word in Request::stage), for the game thread's next frame. A request it
// has not taken yet is replaced. Refused off the pinned build, after coop off and after the latch's fault: the answer
// then reads off, build or fault with no call made. Another number than 1 to 3 is refused with verb, no call made.
// The SP clerk's choice list (online/modes/sp/xion/clerk.lua): spclerk on or off (Request::sprun 4 or 5) at the first
// frame the rows' gate holds. Refused off the pinned build, after coop off and after the clerk's or SP's run's fault.
// online.modes.sp's copy of online/modes/nightop/nightop_worker.inc's ask_roxanne.
std::string ask_spclerk(bool on) {
  const std::string word = std::string("spclerk") + (on ? " on" : " off");
  if (!game_pinned || spclerk_faulted || sprun_faulted || blocked)
    return word + " refused: " +
           (spclerk_faulted || sprun_faulted ? std::string("the SP clerk's choices stopped for this run (a fault)")
            : blocked                        ? std::string("coop off")
                                             : engine_reason);
  {
    std::lock_guard<std::mutex> lock(spclerk_m);
    ++spclerk_asked;
    spclerk_want = on;
  }
  return word + " asked: at the first frame with net mode 0 and no logic task in flight (at most " +
         std::to_string(lion::kGateTicks) + " frames)";
}

std::string ask_sprun(const coop::Request &request) {
  if (request.sprun == 4 || request.sprun == 5) // link/protocol.h's spclerk on and off.
    return ask_spclerk(request.sprun == 4);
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
  spclerk_pass();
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

// coop-status.txt's sprun line (online/modes/sp/run.h's status_line), then the spclerk line
// (online/modes/sp/xion/clerk.h's status_line).
std::string sprun_status() {
  sprun::Snap s;
  sprun::Steps t;
  {
    std::lock_guard<std::mutex> lock(sprun_view_m);
    s = sprun_snap, t = sprun_steps;
  }
  return sprun::status_line(sprun_done, sprun_faulted, sprun_faulted ? fault_where(sprun_fault_rva) : std::string(), s,
                            t) +
         "\n" + spclerk::status_line(spclerk::kClerk, spclerk_read());
}

} // namespace coop::pose
