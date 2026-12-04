// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/name.h against SBO-Server docs/api.md "SBO names": the PUT bodies, the show, the check then the change,
// every error of the PUT table as its word, one fresh sign-in after a 401, one call at a time, the status line.
#include "online/mmo/name.h"

#include <cassert>
#include <string>

using namespace coop::mmo;

int main() {
  assert(name_body("Lyra", false) == R"({"name":"Lyra"})" && name_body("Lyra", true) == R"({"name":"Lyra","check":true})");
  assert(name_body("a\"b\\c\x01", false) == R"({"name":"a\"b\\c\u0001"})");
  assert(name_body("\xc3\x89lodie", false) == "{\"name\":\"\xc3\x89lodie\"}"); // UTF-8 stays as it is.
  assert(hex_of("") == "-" && hex_of("Ana Lia") == "416e61204c6961");

  Namer n;
  assert(n.status_line() == "name=- shown=- next=0 note=0:- why=- until=0 busy=0" && !n.due());
  // coop name: a GET, then her name and state.
  assert(n.show() && n.due() && !n.show() && !n.set("x"));
  Namer::Call c = n.next();
  assert(!c.put && !n.due());
  assert(!n.answer(200, R"({"name":"Ana Lia","next_at":1796000000,"state":"set"})"));
  assert(n.status_line() == "name=set shown=416e61204c6961 next=1796000000 note=1:shown why=- until=0 busy=0");
  assert(!n.answer(200, R"({"name":null,"next_at":0,"state":"none"})")); // Ignored: no call was posted.
  assert(n.status_line().find(" note=1:shown ") != std::string::npos);
  assert(n.show() && (n.next(), !n.answer(200, R"({"name":null,"next_at":5,"state":"reset"})")));
  assert(n.status_line() == "name=reset shown=- next=5 note=2:shown why=- until=0 busy=0");

  // coop name Lyra: the check, then the change; take_set() once.
  assert(n.set("Lyra"));
  c = n.next();
  assert(c.put && c.body == R"({"name":"Lyra","check":true})");
  assert(!n.answer(200, R"({"free":true})") && n.due());
  c = n.next();
  assert(c.put && c.body == R"({"name":"Lyra"})" && !n.take_set());
  assert(!n.answer(200, R"({"name":"Lyra"})") && n.take_set() && !n.take_set());
  assert(n.status_line() == "name=set shown=4c797261 next=5 note=3:set why=- until=0 busy=0");

  // Every refusal of the check ends the call with its word; nothing is set.
  struct Case {
    int status;
    const char *body, *word;
  };
  const Case cases[] = {
      {400, R"({"error":"name_invalid","why":"mixed_scripts"})", "name_invalid"},
      {400, R"({"error":"bad_request"})", "refused"},
      {403, R"({"error":"name_reserved"})", "name_reserved"},
      {403, R"({"error":"name_blocked"})", "name_blocked"},
      {403, R"({"error":"name_sanction"})", "name_sanction"},
      {409, R"({"error":"name_taken"})", "name_taken"},
      {429, R"({"error":"too_soon","until":1797000000})", "too_soon"},
      {429, R"({"error":"rate_limited","retry_after":60})", "rate_limited"},
      {0, "", "unreachable"},
      {503, "<html>", "unreachable"},
  };
  uint64_t note = 3;
  for (const Case &k : cases) {
    assert(n.set("Lyra2"));
    n.next();
    assert(!n.answer(k.status, k.body) && !n.due() && !n.take_set());
    const std::string line = n.status_line();
    assert(line.find("note=" + std::to_string(++note) + ":" + k.word + " ") != std::string::npos);
    assert(line.find(" busy=0") != std::string::npos);
    if (std::string(k.word) == "name_invalid")
      assert(line.find(" why=mixed_scripts ") != std::string::npos);
    else
      assert(line.find(" why=- ") != std::string::npos);
    if (std::string(k.word) == "too_soon")
      assert(line.find(" until=1797000000 ") != std::string::npos);
  }
  // A why the server never sends is not shown.
  assert(n.set("x") && (n.next(), !n.answer(400, R"({"error":"name_invalid","why":"a b"})")));
  assert(n.status_line().find(" why=- ") != std::string::npos);

  // A check alone: one PUT with "check":true, then free; nothing is set and no change follows.
  assert(n.check("Mira") && n.due() && !n.check("x") && !n.set("x") && !n.show());
  c = n.next();
  assert(c.put && c.body == R"({"name":"Mira","check":true})");
  assert(!n.answer(200, R"({"free":true})") && !n.due() && !n.take_set());
  assert(n.status_line().find(" note=" + std::to_string(note + 2) + ":free ") != std::string::npos);
  assert(n.status_line().find(" shown=4c797261 ") != std::string::npos);
  assert(n.status_line().find(" busy=0") != std::string::npos);
  // Its refusals are the check's words.
  assert(n.check("Lyra") && (n.next(), !n.answer(409, R"({"error":"name_taken"})")) && !n.take_set());
  assert(n.status_line().find(":name_taken ") != std::string::npos);
  assert(n.check("x") && (n.next(), !n.answer(400, R"({"error":"name_invalid","why":"length"})")));
  assert(n.status_line().find(":name_invalid why=length ") != std::string::npos);
  assert(n.check("Lyra") && (n.next(), n.answer(401, "")) && n.due());
  c = n.next();
  assert(c.body == R"({"name":"Lyra","check":true})" && !n.answer(200, R"({"free":true})"));
  assert(n.status_line().find(":free ") != std::string::npos && !n.due());

  // 401: one fresh sign-in, then the same call again; a second 401 ends it as refused.
  assert(n.set("Lyra"));
  n.next();
  assert(n.answer(401, R"({"error":"bad_token"})") && n.due());
  c = n.next();
  assert(c.body == R"({"name":"Lyra","check":true})");
  assert(!n.answer(401, R"({"error":"bad_token"})") && !n.due() && n.status_line().find(":refused ") != std::string::npos);
  // A call that waits for a sign-in that failed ends as unreachable; a posted one waits for its answer.
  assert(n.set("Lyra") && (n.drop(), !n.due()) && n.status_line().find(":unreachable ") != std::string::npos);
  assert(n.set("Lyra") && (n.next(), n.drop(), !n.due()) && n.status_line().find(" busy=1") != std::string::npos);
  assert(!n.answer(409, R"({"error":"name_taken"})") && n.status_line().find(":name_taken ") != std::string::npos);
  // A new call may retry once again.
  assert(n.show() && (n.next(), n.answer(401, "")) && n.due());
  return std::puts("mmo_name_test ok") < 0;
}
