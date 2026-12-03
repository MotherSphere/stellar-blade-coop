// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/auth/login.h: the server's answers, the gated and dropping requests, the login's states, renewal and retry
// waits, a ban, a PC clock hours off, the held public ask, its release, the guest who gives up, the wait for an unknown
// kid and the status line. u0 is a local time 400 s behind the server.
#include "online/auth/login.h"
#include "vectors.h"

#include <cassert>
#include <cstdio>

using coop::parse_request; // Not all of coop: its State would clash with auth::State.
using coop::Request;
using namespace coop::auth;
using namespace vectors;

int main() {
  const int64_t u0 = 1795046000;
  // answers
  Answer a = parse_answer(200, kLoginOk);
  assert(a.outcome == Outcome::ok && a.proof == kGood && a.token == kApiToken);
  assert(parse_answer(200, "{}").outcome == Outcome::unreachable &&
         parse_answer(200, R"({"proof":"x"})").code == "http 200");
  a = parse_answer(403, R"({"error":"banned","reason":"cheating"})");
  assert(a.outcome == Outcome::banned && a.reason == "cheating");
  assert(parse_answer(403, R"({"error":"banned"})").reason.empty());
  assert(parse_answer(400, R"({"error":"bad_ticket"})").code == "bad_ticket" &&
         parse_answer(502, "<html>").code == "http 502");
  assert(parse_answer(0, "").code == "no answer" &&
         parse_answer(429, R"({"error":"rate_limited"})").outcome == Outcome::unreachable);
  assert(parse_answer(400, R"({"error":"a\nb"})").code == "a?b");
  assert(parse_answer(400, R"({"error":")" + std::string(80, 'e') + R"("})").code.size() == kMaxCode);
  assert(login_body("0a") == R"({"ticket":"0a"})");
  // gate words
  assert(gated(parse_request("host public")) && gated(parse_request("list public")));
  assert(gated(parse_request("match search ffa xion xion")));
  for (const char *no : {"host friends", "host invitation", "host closed", "list friends", "list stop",
                         "match create ffa xion xion", "join 109775241234567890", "leave"})
    assert(!gated(parse_request(no)));
  for (const char *d : {"leave", "host friends", "join 109775241234567890", "list friends", "match cancel"})
    assert(drops_held(parse_request(d)));
  for (const char *k : {"where b07 WLB10_Camp_01", "rules ewq_r150"})
    assert(!drops_held(parse_request(k)));
  // fresh, start, ok
  Login l;
  assert(l.state(u0, true) == State::off && l.due(true, 0, u0) && !l.due(false, 0, u0));
  l.start(0);
  assert(l.running() && l.state(u0, true) == State::signing && !l.due(true, 0, u0));
  l.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  assert(!l.running() && l.server_time(u0) == 1795046400 && l.proof(u0) == kGood && l.token() == kApiToken);
  assert(l.state(u0, false) == State::ok);
  // renewal: due 30 min before exp, while wanted only
  const int64_t renew = 1795089600 - 1800 - 400; // local time of server exp - 1800
  assert(!l.due(true, 0, renew - 1) && l.due(true, 0, renew) && !l.due(false, 0, renew));
  // a failed renewal keeps the proof; retry 30 s, then doubled to 15 min at most
  uint64_t t = 1000;
  for (uint64_t wait : {30000, 60000, 120000, 240000, 480000, 900000, 900000}) {
    l.start(t);
    l.end_failed(Outcome::unreachable, "", t, renew);
    assert(l.state(renew, true) == State::ok && !l.due(true, t + wait - 1, renew) && l.due(true, t + wait, renew));
    t += wait;
  }
  // lapsed: the last failure came before exp
  const int64_t after = 1795089600 - 400; // local time of server exp
  assert(l.proof(after).empty() && l.state(after, false) == State::off && l.state(after, true) == State::expired);
  // a failure after exp
  l.start(t);
  l.end_failed(Outcome::unreachable, "", t, after);
  assert(l.state(after, true) == State::unreachable && l.state(after, false) == State::unreachable);
  // a ban drops a valid proof
  Login b;
  b.start(0);
  b.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  b.start(1);
  b.end_failed(Outcome::banned, "cheating", 1, u0);
  assert(b.proof(u0).empty() && b.token().empty() && b.state(u0, false) == State::banned && b.reason() == "cheating");
  // a success resets the retry wait to 30 s
  Login z;
  z.start(0);
  z.end_failed(Outcome::unreachable, "", 0, u0);
  z.start(30000);
  z.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  z.start(31000);
  z.end_failed(Outcome::unreachable, "", 31000, renew);
  assert(!z.due(true, 60999, renew) && z.due(true, 61000, renew));
  // skewed_clock (Review Focus 1): local clock 3 h behind the server
  Login s;
  s.start(0);
  s.end_ok(kGood, kApiToken, 1795046400, 1795089600, 1795046400 - 10800);
  assert(s.proof(1795046400 - 10800) == kGood && s.server_time(1795046400 - 10800) == 1795046400);
  // held_asks (Review Focus 4): fresh -> hold; while running -> hold; failed -> refuse until the wait ends; ok -> pass
  Login g;
  const Request hp = parse_request("host public"), hf = parse_request("host friends");
  assert(ask(hp, g, 0, u0) == Ask::hold && ask(hf, g, 0, u0) == Ask::pass);
  g.start(0);
  assert(ask(hp, g, 10, u0) == Ask::hold);
  g.end_failed(Outcome::unreachable, "", 10, u0);
  assert(ask(hp, g, 29999, u0) == Ask::refuse && ask(hp, g, 30010, u0) == Ask::hold &&
         g.state(u0, true) == State::unreachable);
  g.start(30010);
  g.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  assert(ask(hp, g, 30020, u0) == Ask::pass);
  // held_asks, take(): the newest public ask is held, another word passes beside it, a leave drops it
  Login h;
  std::string held, req = "host public";
  assert(take(req, held, h, 0, u0) == Ask::hold && req.empty() && held == "host public");
  h.start(0);
  req = "list public";
  assert(take(req, held, h, 10, u0) == Ask::hold && req.empty() && held == "list public");
  req = "rules ewq_r150";
  assert(take(req, held, h, 20, u0) == Ask::pass && req == "rules ewq_r150" && held == "list public");
  req = "leave";
  assert(take(req, held, h, 30, u0) == Ask::pass && req == "leave" && held.empty());
  req.clear();
  assert(take(req, held, h, 40, u0) == Ask::pass && held.empty());
  assert(h.running() && !h.due(true, 40, u0)); // only one login runs
  // release(): after the login's pass a held ask waits while the login runs. It goes back as Lua's request once we
  // hold a proof and Lua sent nothing this pass, else it waits a pass beside Lua's request. It is dropped (refuse)
  // when the login ended with no proof.
  Login r;
  std::string lua, kept = "host public";
  assert(release(lua, held, r, u0) == Ask::pass && lua.empty() && held.empty()); // nothing held
  r.start(0);
  assert(release(lua, kept, r, u0) == Ask::hold && lua.empty() && kept == "host public");
  r.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  lua = "rules ewq_r150";
  assert(release(lua, kept, r, u0) == Ask::hold && lua == "rules ewq_r150" && kept == "host public");
  lua.clear();
  assert(release(lua, kept, r, u0) == Ask::pass && lua == "host public" && kept.empty());
  lua.clear();
  kept = "list public";
  assert(release(lua, kept, r, 1795089600 - 400) == Ask::refuse && lua.empty() && kept.empty()); // lapsed
  Login f;
  f.start(0);
  f.end_failed(Outcome::unreachable, "", 0, u0);
  kept = "match search ffa xion xion";
  assert(release(lua, kept, f, u0) == Ask::refuse && lua.empty() && kept.empty());
  // gives_up(): a guest who waits for a proof stops when no login runs and none is due.
  Login w;
  assert(!gives_up(w, 0, u0)); // a first login is due
  w.start(0);
  assert(!gives_up(w, 10, u0));
  w.end_failed(Outcome::unreachable, "", 10, u0);
  assert(gives_up(w, 20, u0) && gives_up(w, 30009, u0) && !gives_up(w, 30010, u0)); // the retry is due at 30010
  // kid_waits(): a proof whose kid our keys lack waits while the JWKS fetch for that kid is due or runs. A new fetch
  // starts when none is due or runs and kKeysAgainMs passed since the last one began. Else it fails.
  std::string fetching;
  assert(!kid_waits("", fetching, 0, 0) && fetching.empty()); // no unknown kid
  assert(kid_waits("k2", fetching, 0, 5) && fetching == "k2"); // never fetched: ask one
  assert(kid_waits("k2", fetching, 5, 6) && fetching == "k2"); // the same kid waits for it
  assert(!kid_waits("k3", fetching, 5, 7) && fetching == "k2"); // another kid fails meanwhile
  fetching.clear();                                             // the fetch that began at 5 ended
  assert(!kid_waits("k3", fetching, 5, 5 + kKeysAgainMs - 1) && fetching.empty());
  assert(kid_waits("k3", fetching, 5, 5 + kKeysAgainMs) && fetching == "k3");
  // status line
  assert(status_line(State::ok, 0, 0, 0, "x") == "auth=ok 0 0 0");
  assert(status_line(State::banned, 2, 1, 0, "cheating\nnow") == "auth=banned 2 1 0 cheating?now");
  assert(status_line(State::banned, 0, 0, 0, std::string(80, 'r')).size() ==
         std::string("auth=banned 0 0 0 ").size() + 60);
  // lapse (the realm join's 401): the proof counts as lapsed, so a sign-in is due at once.
  Login lp;
  lp.end_ok(kGood, kApiToken, 1795046400, 1795089600, u0);
  assert(!lp.proof(u0).empty() && !lp.due(true, 0, u0));
  lp.lapse();
  assert(lp.proof(u0).empty() && lp.due(true, 0, u0));
  std::puts("login_test ok");
}
