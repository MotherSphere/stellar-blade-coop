// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/staff/staff.h against SBO-Server docs/api.md "Staff routes": the stf claim, each coop gm request with its
// path and body, every refusal before a request, every answer of the table as its word, one fresh sign-in after a 401,
// a POST with no answer never sent again, one request at a time, the status line; G7's teleport (tp) and its answers.
#include "online/staff/staff.h"

#include <cassert>
#include <cstdio>
#include <string>

using namespace coop::staff;

namespace {
std::string b64(const std::string &in) {
  static const char kAbc[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
  std::string out;
  for (size_t i = 0; i < in.size(); i += 3) {
    uint32_t v = uint32_t(uint8_t(in[i])) << 16;
    if (i + 1 < in.size())
      v |= uint32_t(uint8_t(in[i + 1])) << 8;
    if (i + 2 < in.size())
      v |= uint8_t(in[i + 2]);
    for (size_t k = 0; k < 4 && k <= in.size() - i; ++k)
      out += kAbc[(v >> (18 - 6 * k)) & 63];
  }
  return out;
}
std::string token(const std::string &payload) { return b64(R"({"alg":"ES256","kid":"k"})") + "." + b64(payload) + ".c2ln"; }
uint64_t slots(int slot) { return slot == 3 ? 76561198100000003ull : slot == 4 ? 76561198100000004ull : 0; }
const char *kWhy = "73706565642068616b65"; // "speed hake"
} // namespace

int main() {
  // The stf claim: admin or moderator, else none.
  assert(role_of(token(R"({"sub":"1","stf":"admin"})")) == "admin");
  assert(role_of(token(R"({"sub":"1","stf":"moderator"})")) == "moderator");
  assert(role_of(token(R"({"sub":"1"})")).empty() && role_of(token(R"({"stf":"owner"})")).empty());
  assert(role_of(token(R"({"stf":1})")).empty() && role_of("junk").empty() && role_of("").empty());

  // Each request.
  Call c;
  assert(build("me", slots, c).empty() && !c.post && c.path == "/v1/staff/me" && c.what == "me");
  assert(build("who 3", slots, c).empty() && !c.post && c.path == "/v1/staff/players/76561198100000003");
  assert(build("kick 3 " + std::string(kWhy), slots, c).empty() && c.post && c.path == "/v1/staff/actions" &&
         c.body == R"({"action":"kick","target":"76561198100000003","why":"speed hake"})");
  assert(build("name_reset 4 " + std::string(kWhy), slots, c).empty() &&
         c.body == R"({"action":"name_reset","target":"76561198100000004","why":"speed hake"})");
  assert(build("warn 3 4.2 " + std::string(kWhy), slots, c).empty() &&
         c.body == R"({"action":"warn","target":"76561198100000003","rule":"4.2","why":"speed hake"})");
  assert(build("mute 3 7d 4 " + std::string(kWhy), slots, c).empty() &&
         c.body == R"({"action":"mute","target":"76561198100000003","duration":"7d","rule":"4","why":"speed hake"})");
  assert(build("ban 3 permanent 1.2.3 " + std::string(kWhy), slots, c).empty() &&
         c.body ==
             R"({"action":"ban","target":"76561198100000003","duration":"permanent","rule":"1.2.3","why":"speed hake"})");
  assert(build("unban 12 " + std::string(kWhy), slots, c).empty() &&
         c.body == R"({"action":"unban","sanction":12,"why":"speed hake"})");
  assert(build("weather_end 7 " + std::string(kWhy), slots, c).empty() &&
         c.body == R"({"action":"weather_end","id":7,"why":"speed hake"})");
  assert(build("weather xion storm 10 80 " + std::string(kWhy), slots, c).empty() &&
         c.body ==
             R"({"action":"weather_force","region":"xion","kind":"storm","minutes":10,"peak":80,"why":"speed hake"})");
  assert(build("weather xion storm 360 0 " + std::string(kWhy), slots, c).empty() &&
         c.body.find("peak") == std::string::npos);
  // A reason with a quote, a backslash and UTF-8 is escaped for JSON.
  assert(build("kick 3 22205cc3a9", slots, c).empty() && c.body.find(R"("why":"\" \\é")") != std::string::npos);
  // Refusals before any request.
  for (const char *bad : {"", "me x", "who", "who x", "kick 3", "kick x 6162", "mute 3 3d 4 6162", "ban 3 1y 4 6162",
                          "warn 3 4.x 6162", "warn 3 1234 6162", "warn 3 1.2.3.4 6162", "unban 0 6162", "unban x 6162",
                          "weather xion storm 0 0 6162", "weather xion storm 361 0 6162", "weather xion storm 10 101 6162",
                          "weather Xion storm 10 0 6162", "teleport 3 6162", "kick 3 6162 x"})
    assert(build(bad, slots, c) == "usage" && c.path.empty());
  for (const char *bad : {"kick 3 616", "kick 3 6G", "kick 3 2061", "kick 3 6120", "kick 3 610a62", "kick 3 7f"})
    assert(build(bad, slots, c) == "reason");
  assert(build("kick 3 " + std::string(2 * kMaxWhy + 2, '6'), slots, c) == "reason");
  assert(build("kick 3 " + std::string(2 * kMaxWhy, '6'), slots, c).empty());
  assert(build("kick 5 6162", slots, c) == "slot" && build("who 5", slots, c) == "slot");

  // Every answer.
  Call me, who, act;
  build("me", slots, me), build("who 3", slots, who), build("kick 3 6162", slots, act);
  assert(read(me, 200, R"({"steamid":"1","role":"moderator","powers":[]})").word == "me" &&
         read(me, 200, R"({"steamid":"1","role":"moderator","powers":[]})").message == "moderator");
  Result r = read(who, 200,
                  R"({"player":null,"sanctions":[{"id":7,"scope":"chat","state":"in force","ends_utc":"2026-12-31 )"
                  R"(12:00:00"},{"id":8,"scope":"play","state":"lifted"},{"id":9,"scope":"play","state":"in force",)"
                  R"("ends_utc":"no end"}],"name":{"name":"Ana Lia","next_at":0,"state":"set"},"seat":null})");
  assert(r.word == "profile" && r.message == "Ana Lia\tchat #7 2026-12-31 12:00:00, play #9 no end");
  r = read(who, 200, R"({"sanctions":[],"name":{"name":null,"state":"reset"}})");
  assert(r.message == "#0003\t");
  r = read(act, 200, R"({"ok":true,"lines":["76561198000001003 kicked from the relay","log head 9 abc"]})");
  assert(r.word == "done" && r.message == "76561198000001003 kicked from the relay");
  // A ban prints the relay's kick after its log head (SBO-Server api/test/staff.test.ts).
  r = read(act, 200, R"({"ok":true,"lines":["sanction 1 on 7","log head 3 ab","7: kicked from the relay"]})");
  assert(r.message == "sanction 1 on 7; 7: kicked from the relay");
  assert(read(act, 200, R"({"ok":true,"lines":["log head 9 abc"]})").message == "ok");
  assert(read(act, 403, R"({"error":"not_staff"})").word == "not_staff");
  r = read(act, 403, R"({"error":"refused","message":"a moderator suspends play for 7 days at most"})");
  assert(r.word == "refused" && r.message == "a moderator suspends play for 7 days at most");
  assert(read(act, 401, R"({"error":"fresh_token"})").word == "refused" &&
         read(act, 401, R"({"error":"fresh_token"})").message == "fresh_token");
  assert(read(act, 400, R"({"error":"bad_request"})").word == "bad_request" && read(me, 404, "").word == "bad_request");
  assert(read(act, 429, R"({"error":"rate_limited","retry_after":60})").word == "rate_limited");
  r = read(act, 503, R"({"error":"world_unreachable","message":"sbo-world did not answer","lines":[]})");
  assert(r.word == "world" && r.message == "sbo-world did not answer");
  assert(read(act, 0, "").word == "unknown" && read(me, 0, "").word == "unreachable" &&
         read(act, 502, "<html>").word == "unreachable");
  assert(read(act, 403, std::string(R"({"error":"refused","message":")") + std::string(200, 'm') + "\"}").message.size() ==
         kMaxMessage);

  // G7's teleport: a slot of her channel or a SteamID of 17 digits, its body, its answers.
  Call tp;
  assert(build("tp 3", slots, tp).empty() && tp.post && tp.path == "/v1/staff/teleport" && tp.what == "tp" &&
         tp.body == R"({"target":"76561198100000003"})");
  assert(build("tp 76561198000000001", slots, c).empty() && c.body == R"({"target":"76561198000000001"})");
  assert(build("tp 12345678901234567", slots, c).empty() && c.body == R"({"target":"12345678901234567"})");
  for (const char *bad : {"tp", "tp x", "tp 256", "tp 7656119800000000", "tp 765611980000000011", "tp 06561198000000001",
                          "tp 7656119800000000x", "tp 3 4"})
    assert(build(bad, slots, c) == "usage" && c.path.empty());
  assert(build("tp 5", slots, c) == "slot");
  r = read(tp, 200, R"({"map":3735928559,"x":-120050,"y":4000,"z":-7,"yaw":359,"age_ms":120,"channel":2,"moved":true})");
  assert(r.word == "tp" && r.message == "deadbeef -120050 4000 -7 359 1 2");
  r = read(tp, 200, R"({"map":7,"x":0,"y":0,"z":0,"yaw":0,"age_ms":0,"channel":1,"moved":false})");
  assert(r.word == "tp" && r.message == "00000007 0 0 0 0 0 1");
  for (const char *bad : {R"({"map":7,"x":0.5,"y":0,"z":0,"yaw":0,"channel":1,"moved":false})",
                          R"({"map":7,"x":0,"y":0,"z":0,"yaw":360,"channel":1,"moved":false})",
                          R"({"map":-1,"x":0,"y":0,"z":0,"yaw":0,"channel":1,"moved":false})",
                          R"({"map":7,"x":2147483648,"y":0,"z":0,"yaw":0,"channel":1,"moved":false})",
                          R"({"map":7,"x":99999999999999999999,"y":0,"z":0,"yaw":0,"channel":1,"moved":false})",
                          R"({"map":7,"x":0,"y":0,"z":0,"yaw":0,"moved":false})",
                          R"({"map":7,"x":0,"y":0,"z":0,"yaw":0,"channel":65536,"moved":false})",
                          R"({"map":7,"x":0,"y":0,"z":0,"yaw":0,"channel":1})",
                          R"({"map":7,"x":0,"y":0,"z":0,"yaw":0,"channel":1,"moved":null})"})
    assert(read(tp, 200, bad).word == "unreachable");
  assert(read(tp, 404, R"({"error":"absent"})").word == "absent" && read(who, 404, R"({"error":"absent"})").word == "bad_request");
  assert(read(tp, 409, R"({"error":"no_seat"})").word == "no_seat" &&
         read(tp, 409, R"({"error":"no_place"})").word == "no_place");
  r = read(tp, 409, R"({"error":"elsewhere","region":305419896,"channel":3})");
  assert(r.word == "elsewhere" && r.message == "12345678 3");
  for (const char *why : {"group", "not_host", "no_channel", "cooldown", "busy", "full"}) {
    r = read(tp, 409, std::string(R"({"error":"move","why":")") + why + "\"}");
    assert(r.word == "move" && r.message == why);
  }
  assert(read(tp, 409, R"({"error":"move","why":"other"})").word == "unreachable");
  assert(read(tp, 400, R"({"error":"bad_request"})").word == "bad_request" && read(tp, 0, "").word == "unknown" &&
         read(tp, 403, R"({"error":"not_staff"})").word == "not_staff" && read(tp, 429, "").word == "rate_limited");

  // The desk: not staff, one at a time, a 401 answered once by a fresh sign-in, the notes.
  Desk d;
  assert(d.status_line("") == "gm=- note=0:- msg=- busy=0");
  assert(d.ask("me", "", slots) == "gm refused: not staff" && !d.due() &&
         d.status_line("") == "gm=- note=1:not_staff msg=- busy=0");
  assert(d.ask("kick 5 6162", "admin", slots) == "gm refused: slot" &&
         d.status_line("admin") == "gm=admin note=2:slot msg=35 busy=0");
  assert(d.ask("kick 3 6162", "admin", slots) == "gm act asked" && d.due());
  assert(d.ask("me", "admin", slots) == "gm refused: a staff request runs" &&
         d.status_line("admin").find("note=3:busy") != std::string::npos);
  assert(!d.answer(200, "{}")); // Nothing posted yet: ignored.
  assert(d.next().body.find("kick") != std::string::npos && !d.due());
  assert(d.answer(401, R"({"error":"fresh_token"})") && d.due()); // A fresh sign-in, then the same request.
  d.next();
  assert(!d.answer(200, R"({"ok":true,"lines":["kicked from the relay","log head 1 a"]})") && !d.due());
  assert(d.status_line("admin") == "gm=admin note=4:done msg=6b69636b65642066726f6d207468652072656c6179 busy=0");
  // A second 401 ends it as refused; a POST with no answer reads unknown and is not sent again.
  d.ask("kick 3 6162", "admin", slots), d.next(), d.answer(401, "");
  d.next();
  assert(!d.answer(401, R"({"error":"fresh_token"})") && d.status_line("admin").find(":refused ") != std::string::npos);
  d.ask("kick 3 6162", "admin", slots), d.next();
  assert(!d.answer(0, "") && !d.due() && d.status_line("admin").find(":unknown ") != std::string::npos);
  // coop gm keeps the role the server names; a failed sign-in ends a waiting request as unreachable.
  d.ask("me", "moderator", slots), d.next(), d.answer(200, R"({"role":"moderator","powers":[]})");
  assert(d.role_seen() == "moderator");
  d.ask("me", "moderator", slots);
  d.drop();
  assert(!d.due() && d.status_line("moderator").find(":unreachable ") != std::string::npos);
  d.refuse("not_staff");
  assert(d.status_line("").find(":not_staff ") != std::string::npos);
  return std::puts("staff_test ok") < 0;
}
