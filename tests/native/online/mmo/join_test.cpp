// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/join.h: the join body; every answer of relay.md's table read, with a 200 whose seat breaks a rule; the
// version's x.y.z; then the realm on a fake clock: a join only with realm on, a map and a token; each answer's action
// and notice (DESIGN 4.1); the backoff steps; never more than 8 joins in 60 s; each end of a session (DESIGN 4.2);
// the joined flag's 60 s grace and the lost notice; a map change; the status line.
#include "online/mmo/join.h"

#include <cassert>
#include <cstdio>
#include <string>
#include <vector>

using namespace coop::mmo;

namespace {
const char *kSeat = R"({"session":"0a1b2c3d","key":"000102030405060708090a0b0c0d0e0f","channel":1,)"
                    R"("host":"127.0.0.1","port":7780})";
Read answer_of(int status, const char *error, const char *more = "") {
  return read_answer(status, std::string("{\"error\":\"") + error + "\"" + more + "}");
}
// A realm on with a map, signed in, that posted its first join at t.
Realm posted(uint64_t t) {
  Realm r;
  r.want(true, t);
  r.map(0x77c240fe, t);
  assert(r.pass(t, true, false) == Do::post && r.phase() == Phase::joining);
  return r;
}
} // namespace

int main() {
  assert(join_body(31, 2009219326u, 76561198000000001ull, {}, "v0.11.0-1464-g5474096e", 26123051) ==
         R"({"wire":)" + std::to_string(kRealmWire) +
             R"(,"protocol":31,"region":2009219326,"caps":0,"group":{"host":"76561198000000001","members":[]},)"
             R"("mod_version":"0.11.0","build":26123051})");
  // A staff member's hidden watch adds "watch":true at the end (relay.md "Join over HTTPS", wire 3).
  assert(join_body(34, 7, 1, {}, "0.12.0", 26123051, true).size() ==
             join_body(34, 7, 1, {}, "0.12.0", 26123051).size() + 13 &&
         join_body(34, 7, 1, {}, "0.12.0", 26123051, true).rfind(R"(,"build":26123051,"watch":true})") !=
             std::string::npos);
  // A host lists her members, 7 at most.
  std::vector<uint64_t> eight;
  for (uint64_t i = 2; i < 10; ++i)
    eight.push_back(76561198000000000ull + i);
  const std::string host = join_body(31, 7, 76561198000000001ull, eight, "0.11.0", 26123051);
  assert(host.find(R"("group":{"host":"76561198000000001","members":["76561198000000002","76561198000000003",)") !=
             std::string::npos &&
         host.find("76561198000000008\"]}") != std::string::npos &&
         host.find("76561198000000009") == std::string::npos);
  // The group: a member names her host and lists none; a host lists her members and with's SteamID, sorted, once.
  assert(group_of(1, 9, {2, 3}, 4) == (Group{9, {}}));
  assert(group_of(1, 0, {3, 2}, 0) == (Group{1, {2, 3}}));
  assert(group_of(1, 0, {3, 2}, 4) == (Group{1, {2, 3, 4}}) && group_of(1, 0, {3}, 3) == (Group{1, {3}}));
  assert(group_of(1, 0, {}, 1) == (Group{1, {}}) && group_of(1, 0, {2, 3}, 0) != group_of(1, 0, {2}, 0));
  assert(semver("dev") == "0.0.0" && semver("1.2") == "0.0.0" && semver("x10.20.30-4") == "10.20.30" &&
         semver("0.11.0") == "0.11.0" && semver("v1.2.3.4") == "1.2.3");

  // Every answer.
  Read r = read_answer(200, kSeat);
  assert(r.answer == Answer::seat && r.seat.session == 0x0a1b2c3du && r.seat.key[0] == 0 && r.seat.key[15] == 15 &&
         r.seat.channel == 1 && r.seat.host == "127.0.0.1" && r.seat.port == 7780 && r.code == "ok");
  for (const char *bad : {R"({"session":"0A1B2C3D","key":"000102030405060708090a0b0c0d0e0f","channel":1,"host":"h","port":1})",
                          R"({"session":"0a1b2c3d","key":"0001","channel":1,"host":"h","port":1})",
                          R"({"session":"0a1b2c3d","key":"000102030405060708090a0b0c0d0e0f","channel":0,"host":"h","port":1})",
                          R"({"session":"0a1b2c3d","key":"000102030405060708090a0b0c0d0e0f","channel":1,"host":"a b","port":1})",
                          R"({"session":"0a1b2c3d","key":"000102030405060708090a0b0c0d0e0f","channel":1,"host":"h","port":70000})",
                          "not json"}) {
    r = read_answer(200, bad);
    assert(r.answer == Answer::unreachable && r.seat.session == 0);
  }
  assert(answer_of(400, "bad_request").answer == Answer::refused && answer_of(400, "bad_request").code == "bad_request");
  assert(answer_of(400, "https_required").answer == Answer::refused);
  assert(answer_of(500, "server_error").answer == Answer::refused);
  assert(answer_of(401, "bad_token").answer == Answer::bad_token);
  r = answer_of(403, "banned", R"(,"reason":"x","until":1800000000)");
  assert(r.answer == Answer::banned && r.until == 1800000000);
  assert(answer_of(403, "banned", R"(,"reason":"x","until":null)").until == 0);
  assert(answer_of(403, "update_required", R"(,"version":"0.12.0")").answer == Answer::update);
  assert(answer_of(403, "game_build_unsupported").answer == Answer::update);
  assert(answer_of(404, "region_closed").answer == Answer::region_closed);
  assert(answer_of(409, "host_absent").answer == Answer::host_absent);
  assert(answer_of(426, "old_wire", R"(,"wire":2)").answer == Answer::old_wire);
  r = answer_of(429, "rate_limited", R"(,"retry_after":60)");
  assert(r.answer == Answer::rate_limited && r.retry_ms == 60000);
  assert(answer_of(503, "full").answer == Answer::full);
  assert(answer_of(503, "world_unreachable").answer == Answer::unreachable);
  assert(read_answer(0, "").answer == Answer::unreachable && read_answer(0, "").code == "no answer");
  assert(read_answer(502, "<html>").code == "http 502");
  assert(answer_of(428, "name_required").answer == Answer::name_required);
  assert(answer_of(401, "fresh_token").answer == Answer::bad_token && answer_of(403, "not_staff").answer ==
                                                                          Answer::refused);

  // No join while off, with no map, or with no token: a sign-in is asked first.
  {
    Realm off;
    off.map(1, 0);
    assert(off.pass(0, true, false) == Do::nothing && off.phase() == Phase::off);
    Realm nomap;
    nomap.want(true, 0);
    assert(nomap.pass(0, true, false) == Do::nothing && nomap.phase() == Phase::closed);
    Realm nosign;
    nosign.want(true, 0);
    nosign.map(5, 0);
    assert(nosign.pass(0, false, false) == Do::sign_in && nosign.pass(10, false, true) == Do::nothing);
    assert(nosign.phase() == Phase::signing);
    nosign.sign_in_failed(20); // Waits like an unreachable server: 60 s.
    assert(nosign.take_notice() == "unreachable" && nosign.pass(60019, true, false) == Do::nothing);
    assert(nosign.pass(60020, true, false) == Do::post);
  }

  // 200: hello, then on at the welcome with the joined notice.
  {
    Realm a = posted(0);
    assert(a.pass(10, true, false) == Do::nothing); // One post at a time.
    assert(a.answer(read_answer(200, kSeat), 50) && a.phase() == Phase::hello && !a.joined(50));
    a.welcomed();
    assert(a.phase() == Phase::on && a.joined(60) && a.take_notice() == "joined" && a.take_notice().empty());
  }
  // 400 and 500: refused, no retry until realm on again.
  for (int status : {400, 500}) {
    Realm a = posted(0);
    assert(!a.answer(answer_of(status, "x"), 10) && a.phase() == Phase::closed && a.take_notice() == "refused");
    assert(a.pass(999999, true, false) == Do::nothing);
    a.want(false, 1000000);
    a.want(true, 1000000);
    assert(a.pass(1000000, true, false) == Do::post);
  }
  // coop realm on again after a refusal joins once more with no realm off first. A refusal, a ban, an update, the
  // host's absence, another game's seat or a refused session waits for realm on: a map change never joins again.
  {
    Realm a = posted(0);
    a.answer(answer_of(400, "x"), 10);
    a.map(0xe1b64c71, 20);
    assert(a.phase() == Phase::closed && a.pass(20, true, false) == Do::nothing);
    a.want(true, 30);
    assert(a.pass(30, true, false) == Do::post);
    a.answer(read_answer(200, kSeat), 40);
    a.welcomed();
    a.ended(End::bye, Bye::replaced, 50);
    a.map(0x77c240fe, 60);
    assert(a.phase() == Phase::closed && a.pass(60, true, false) == Do::nothing);
  }
  // 428 name_required: closed with its notice until a name is set (named()), then one more join. named() does
  // nothing to a realm closed for another reason.
  {
    Realm a = posted(0);
    assert(!a.answer(answer_of(428, "name_required"), 10) && a.phase() == Phase::closed &&
           a.take_notice() == "name_required" && a.pass(999999, true, false) == Do::nothing);
    a.map(0xe1b64c71, 20);
    assert(a.pass(20, true, false) == Do::nothing);
    a.named(30);
    assert(a.pass(30, true, false) == Do::post);
    a.answer(answer_of(400, "x"), 40);
    a.named(50);
    assert(a.phase() == Phase::closed && a.pass(50, true, false) == Do::nothing);
  }
  // bye kicked (revision 3): closed with its notice, no join at a map change, joined dropped at once.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.take_notice();
    a.ended(End::bye, Bye::kicked, 20);
    assert(a.phase() == Phase::closed && a.take_notice() == "kicked" && !a.joined(21));
    a.map(0xe1b64c71, 30);
    assert(a.pass(30, true, false) == Do::nothing);
    a.want(true, 40);
    assert(a.pass(40, true, false) == Do::post);
  }
  // An answer to the join of a map she left is dropped: the next pass joins on the new map. A 404 there leaves the
  // new map open with no notice.
  for (Read old : {read_answer(200, kSeat), answer_of(404, "region_closed")}) {
    Realm a = posted(0);
    a.map(0xe1b64c71, 5);
    assert(!a.answer(old, 10) && a.take_notice().empty() && a.phase() == Phase::signing);
    assert(a.pass(10, true, false) == Do::post && a.phase() == Phase::joining);
  }
  // 401: sign in again, join once more; a second 401 is refused.
  {
    Realm a = posted(0);
    assert(!a.answer(answer_of(401, "bad_token"), 10) && a.take_renew() && !a.take_renew());
    assert(a.take_notice().empty() && a.pass(20, true, false) == Do::post);
    assert(!a.answer(answer_of(401, "bad_token"), 30) && a.take_notice() == "refused" && a.phase() == Phase::closed);
  }
  // 403 banned: off for this run, even after realm on again; 403 update and 426: the same with the update notice.
  {
    Realm a = posted(0);
    assert(!a.answer(answer_of(403, "banned", R"(,"until":null)"), 10) && a.take_notice() == "banned");
    a.want(false, 20);
    a.want(true, 30);
    assert(a.take_notice() == "banned" && a.pass(40, true, false) == Do::nothing);
    for (Read u : {answer_of(403, "update_required"), answer_of(426, "old_wire")}) {
      Realm b = posted(0);
      assert(!b.answer(u, 10) && b.take_notice() == "update" && b.phase() == Phase::closed);
    }
  }
  // 404: waits for a map change, the notice once per map.
  {
    Realm a = posted(0);
    assert(!a.answer(answer_of(404, "region_closed"), 10) && a.take_notice() == "no_region");
    assert(a.pass(999999, true, false) == Do::nothing);
    a.map(0xe1b64c71, 1000000);
    assert(a.pass(1000000, true, false) == Do::post);
    assert(!a.answer(answer_of(404, "region_closed"), 1000010) && a.take_notice() == "no_region");
  }
  // 409: every 7 s, 8 tries, then the host_absent notice.
  {
    Realm a = posted(0);
    uint64_t t = 0;
    for (int i = 1; i < kHostAbsentTries; ++i) {
      assert(!a.answer(answer_of(409, "host_absent"), t) && a.take_notice().empty());
      assert(a.pass(t + kHostAbsentMs - 1, true, false) == Do::nothing);
      t += kHostAbsentMs;
      assert(a.pass(t, true, false) == Do::post);
    }
    assert(!a.answer(answer_of(409, "host_absent"), t) && a.take_notice() == "host_absent");
  }
  // 429: waits retry_after, then once more, no notice.
  {
    Realm a = posted(0);
    assert(!a.answer(answer_of(429, "rate_limited", R"(,"retry_after":60)"), 0) && a.take_notice().empty());
    assert(a.pass(59999, true, false) == Do::nothing && a.pass(60000, true, false) == Do::post);
  }
  // 503 full and unreachable: notice once a streak, then 60, 120, 240, 300, 300 s.
  for (Read bad : {answer_of(503, "full"), read_answer(0, "")}) {
    Realm a = posted(0);
    uint64_t t = 0;
    for (uint64_t wait : {60000ull, 120000ull, 240000ull, 300000ull, 300000ull}) {
      assert(!a.answer(bad, t));
      assert(a.take_notice() == (t == 0 ? (bad.answer == Answer::full ? "full" : "unreachable") : ""));
      assert(a.pass(t + wait - 1, true, false) == Do::nothing);
      t += wait;
      assert(a.pass(t, true, false) == Do::post);
    }
  }
  // Never more than 8 joins in 60 s, whatever answers come.
  {
    Realm a = posted(0);
    for (int i = 1; i < kJoinsPerWindow; ++i) {
      a.answer(answer_of(429, "rate_limited", R"(,"retry_after":1)"), i * 1000);
      assert(a.pass(i * 1000 + 1000, true, false) == Do::post);
    }
    a.answer(answer_of(429, "rate_limited", R"(,"retry_after":1)"), 8000);
    assert(a.pass(9000, true, false) == Do::nothing && a.pass(59999, true, false) == Do::nothing);
    assert(a.pass(60000, true, false) == Do::post);
  }

  // Ends of a live session: lost keeps joined 60 s, then the lost notice; a rejoin inside it keeps everything.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.take_notice();
    a.ended(End::silent, Bye::leave, 1000);
    assert(a.phase() == Phase::lost && a.joined(1000) && a.joined(60999) && !a.joined(61000));
    a.tick(60999);
    assert(a.take_notice().empty());
    assert(a.pass(60999, true, false) == Do::nothing && a.pass(61000, true, false) == Do::post); // Backoff 60 s.
    a.tick(61000);
    assert(a.take_notice() == "lost");
    a.answer(read_answer(200, kSeat), 61010);
    a.welcomed();
    assert(a.joined(61020) && a.take_notice() == "joined");
    // server_stop: a new join at once.
    a.ended(End::bye, Bye::server_stop, 70000);
    assert(a.joined(70000) && a.pass(70000, true, false) == Do::post);
    a.answer(read_answer(200, kSeat), 70010);
    a.welcomed();
    // replaced: closed with its notice, joined false at once.
    a.ended(End::bye, Bye::replaced, 80000);
    assert(a.phase() == Phase::closed && !a.joined(80000) && a.take_notice() == "replaced");
  }
  for (Bye b : {Bye::wire, Bye::caps, Bye::flood}) {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.ended(End::bye, b, 100);
    assert(a.phase() == Phase::closed && !a.joined(100) && a.err() == std::string("bye ") + word(b));
  }
  // Stage 5: bye timeout and bye lost keep joined through the grace and rejoin on the backoff. A rejoin that finds the
  // server unreachable keeps the lost phase and the grace, tells it once and steps to 120 s; past 60 s the lost notice
  // and joined false; the next seat clears it all.
  for (Bye b : {Bye::timeout, Bye::lost}) {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.take_notice();
    a.ended(End::bye, b, 1000);
    assert(a.phase() == Phase::lost && a.joined(1000) && a.err() == std::string("bye ") + word(b));
    assert(a.pass(60999, true, false) == Do::nothing && a.pass(61000, true, false) == Do::post);
    a.answer(read_answer(503, R"({"error":"world_unreachable"})"), 61010);
    assert(a.phase() == Phase::lost && a.take_notice() == "unreachable");
    assert(a.pass(181009, true, false) == Do::nothing && a.pass(181010, true, false) == Do::post); // 120 s.
    a.answer(read_answer(0, ""), 181020);
    assert(a.take_notice().empty()); // Once a streak.
    a.tick(181020);
    assert(!a.joined(181020) && a.take_notice() == "lost");
    assert(a.pass(421019, true, false) == Do::nothing && a.pass(421020, true, false) == Do::post); // 240 s.
    a.answer(read_answer(200, kSeat), 421030);
    a.welcomed();
    assert(a.joined(421040) && a.phase() == Phase::on && a.take_notice() == "joined");
    // The streak ended: the next loss tells unreachable again and starts at 60 s.
    a.ended(End::silent, Bye::leave, 500000);
    assert(a.pass(560000, true, false) == Do::post);
    a.answer(read_answer(0, ""), 560010);
    assert(a.take_notice() == "unreachable");
  }
  // server_stop: a new join at once; an unreachable answer to it then waits 60 s, the first backoff step.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.ended(End::bye, Bye::server_stop, 1000);
    assert(a.pass(1000, true, false) == Do::post);
    a.answer(read_answer(0, ""), 1010);
    assert(a.joined(1010) && a.pass(61009, true, false) == Do::nothing && a.pass(61010, true, false) == Do::post);
  }
  // No welcome after 10 hellos: a new join after the backoff; not joined, no lost notice.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.ended(End::no_welcome, Bye::leave, 5010);
    assert(!a.joined(5010) && a.phase() == Phase::signing && a.pass(65009, true, false) == Do::nothing &&
           a.pass(65010, true, false) == Do::post);
  }
  // realm off: joined false at once, our own leave changes nothing after it.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.want(false, 100);
    a.ended(End::left, Bye::leave, 110);
    assert(!a.joined(110) && a.phase() == Phase::off);
  }
  // A new group while on starts a new join. The answer to the join of the old group is dropped.
  {
    Realm a = posted(0);
    a.regroup(5);
    assert(!a.answer(read_answer(200, kSeat), 10) && a.phase() == Phase::signing);
    assert(a.pass(10, true, false) == Do::post && a.answer(read_answer(200, kSeat), 20));
    a.welcomed();
    a.regroup(500);
    assert(a.phase() == Phase::signing && a.pass(500, true, false) == Do::post);
  }
  // A map change while on starts a new join.
  {
    Realm a = posted(0);
    a.answer(read_answer(200, kSeat), 10);
    a.welcomed();
    a.map(0xe1b64c71, 500);
    assert(a.phase() == Phase::signing && a.pass(500, true, false) == Do::post);
  }

  assert(status_line(Phase::on, true, 0x77c240fe, 0x77c240fe, 3, 20, 4, 16, 4, "") ==
         "realm=on joined=1 map=77c240fe r=77c240fe ch=3 n=20 rtt=4 mid=16 far=4 err=-");
  assert(status_line(Phase::closed, false, 0, 0, 0, 0, 0, 0, 0, "bye server_stop") ==
         "realm=closed joined=0 map=00000000 r=00000000 ch=0 n=0 rtt=0 mid=0 far=0 err=bye_server_stop");
  std::puts("mmo_join_test ok");
}
