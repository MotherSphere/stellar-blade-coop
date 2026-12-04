// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/character.h against SBO-Server's GET and PUT /v1/me/character: the ids, the PUT body, the read, the
// change, every answer of the PUT as its word, one fresh sign-in after a 401, a 404 as unreachable with its log line,
// one call at a time, the status line.
#include "online/mmo/character.h"

#include <cassert>
#include <string>

using namespace coop::mmo;

int main() {
  assert(character_id("eve") && character_id("lily_stargazer") && character_id(std::string(32, 'a')));
  for (const char *bad : {"", "Eve", "lily-yorha", "kaya ", "\xc3\x89ve", "a\"b"})
    assert(!character_id(bad));
  assert(!character_id(std::string(33, 'a')));
  assert(character_body("kaya") == R"({"character":"kaya"})");

  Chooser c;
  assert(c.status_line() == "chr=- id=- note=0:- busy=0" && !c.due());
  // The read: a GET, then the stored id or none.
  assert(c.show() && c.due() && !c.show() && !c.set("kaya"));
  Chooser::Call call = c.next();
  assert(!call.put && call.body.empty() && !c.due());
  assert(!c.answer(200, R"({"character":null})"));
  assert(c.status_line() == "chr=none id=- note=1:shown busy=0");
  assert(!c.answer(200, R"({"character":"kaya"})")); // Ignored: no call was posted.
  assert(c.status_line() == "chr=none id=- note=1:shown busy=0");
  assert(c.show() && (c.next(), !c.answer(200, R"({"character":"lily_rainy"})")));
  assert(c.status_line() == "chr=set id=lily_rainy note=2:shown busy=0");

  // The change: a PUT with the id, then the id the server holds.
  assert(!c.set("Kaya") && !c.set("") && !c.due()); // Not an id: nothing asked.
  assert(c.set("kaya") && c.due() && !c.set("eve") && !c.show());
  call = c.next();
  assert(call.put && call.body == R"({"character":"kaya"})");
  assert(!c.answer(200, R"({"character":"kaya"})") && !c.due());
  assert(c.status_line() == "chr=set id=kaya note=3:set busy=0");

  // A read the server answers with junk is unreachable; what was known stays.
  assert(c.show() && (c.next(), !c.answer(200, R"({"character":"Kaya!"})")));
  assert(c.status_line() == "chr=set id=kaya note=4:unreachable busy=0");
  assert(c.show() && (c.next(), !c.answer(200, "<html>")));
  assert(c.status_line() == "chr=set id=kaya note=5:unreachable busy=0");

  // Every refusal of the change ends the call with its word; the stored id stays.
  struct Case {
    int status;
    const char *body, *word;
  };
  const Case cases[] = {
      {400, R"({"error":"character_unknown"})", "character_unknown"},
      {400, R"({"error":"bad_request"})", "bad_request"},
      {400, "", "bad_request"},
      {429, R"({"error":"rate_limited","retry_after":60})", "rate_limited"},
      {404, R"({"error":"not_found"})", "unreachable"}, // An older server without the route.
      {0, "", "unreachable"},
      {503, "<html>", "unreachable"},
  };
  uint64_t note = 5;
  for (const Case &k : cases) {
    assert(c.set("iberis"));
    c.next();
    assert(!c.answer(k.status, k.body) && !c.due());
    assert(c.status_line() == "chr=set id=kaya note=" + std::to_string(++note) + ":" + k.word + " busy=0");
  }

  // One log line a call: the status, with the 404 named as an older server.
  assert(Chooser::log_line(200) == "realm character: http 200");
  assert(Chooser::log_line(0) == "realm character: no answer");
  assert(Chooser::log_line(404) == "realm character: http 404, the server has no character route: unreachable");

  // 401: one fresh sign-in, then the same call again; a second 401 ends it as refused.
  assert(c.set("eve"));
  c.next();
  assert(c.answer(401, R"({"error":"bad_token"})") && c.due());
  call = c.next();
  assert(call.put && call.body == R"({"character":"eve"})");
  assert(!c.answer(401, R"({"error":"bad_token"})") && !c.due());
  assert(c.status_line() == "chr=set id=kaya note=" + std::to_string(++note) + ":refused busy=0");
  // A call that waits for a sign-in that failed ends as unreachable; a posted one waits for its answer.
  assert(c.show() && (c.drop(), !c.due()) && c.status_line().find(":unreachable busy=0") != std::string::npos);
  assert(c.set("eve") && (c.next(), c.drop(), !c.due()) && c.status_line().find(" busy=1") != std::string::npos);
  assert(!c.answer(200, R"({"character":"eve"})") && c.status_line().find("id=eve note=") != std::string::npos);
  // A new call may retry once again.
  assert(c.show() && (c.next(), c.answer(401, "")) && c.due());
  return std::puts("mmo_character_test ok") < 0;
}
