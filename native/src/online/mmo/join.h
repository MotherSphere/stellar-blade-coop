// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm join over HTTPS (relay.md "Join over HTTPS") and the realm's state between joins: the join body, every
// answer read, the retry rule of each (realm-join DESIGN 4.1 and 4.2), the 60 s grace of the joined flag and the
// status line. A join happens only while realm is on and the map has a hash. The glue posts the body with the API
// token of the SBO sign-in and opens the UDP session (glue/realm.h). Pure: tests/native/online/mmo/join_test.cpp
// checks it.
#pragma once

#include "link/protocol.h" // clean
#include "online/mmo/json.h"
#include "online/mmo/session.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <deque>
#include <map>
#include <string>
#include <string_view>
#include <vector>

namespace coop::mmo {

constexpr char kJoinPath[] = "/v1/realm/join";
constexpr uint64_t kHostAbsentMs = 7000, kGraceMs = 60000, kJoinWindowMs = 60000;
constexpr int kHostAbsentTries = 8, kJoinsPerWindow = 8;
// The backoff after full, an unreachable server and a lost session: 60 s, 120 s, 240 s, then 300 s.
constexpr uint64_t kBackoffMs[] = {60000, 120000, 240000, 300000};

// A seat from a 200 answer.
struct Seat {
  uint32_t session = 0;
  std::array<uint8_t, 16> key{};
  uint16_t channel = 0;
  std::string host;
  uint16_t port = 0;
};

enum class Answer : uint8_t {
  seat, refused, bad_token, banned, update, region_closed, host_absent, old_wire, rate_limited, full, unreachable,
  name_required
};

struct Read {
  Answer answer = Answer::unreachable;
  Seat seat;
  std::string code;        // The error word for the log, cleaned; "no answer" for status 0, "http <n>" without one.
  int64_t until = 0;       // banned: Unix seconds of its end, 0 for no end.
  uint64_t retry_ms = 0;   // rate_limited: retry_after.
};

namespace join_detail {
inline bool hex(std::string_view t, uint8_t *out, size_t bytes) {
  if (t.size() != bytes * 2)
    return false;
  for (size_t i = 0; i < t.size(); ++i) {
    const char c = t[i];
    const int v = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
    if (v < 0)
      return false;
    out[i / 2] = static_cast<uint8_t>(i % 2 ? (out[i / 2] | v) : v << 4);
  }
  return true;
}
inline bool text(const std::map<std::string, Value> &f, const char *key, std::string &out) {
  auto it = f.find(key);
  if (it == f.end() || it->second.kind != 's')
    return false;
  out = it->second.text;
  return true;
}
inline bool whole(const std::map<std::string, Value> &f, const char *key, int64_t lo, int64_t hi, int64_t &out) {
  auto it = f.find(key);
  return it != f.end() && integer(it->second, out) && out >= lo && out <= hi;
}
// A relay host from the api's settings: a name or an IPv4 address, letters, digits, dots and dashes, 1 to 253 bytes.
inline bool host_text(const std::string &h) {
  if (h.empty() || h.size() > 253)
    return false;
  for (char c : h)
    if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '.' || c == '-'))
      return false;
  return true;
}
} // namespace join_detail

// The answer to POST kJoinPath. status 0: no answer. A 200 whose seat breaks a rule counts as unreachable.
inline Read read_answer(int status, std::string_view body) {
  using namespace join_detail;
  Read r;
  std::map<std::string, Value> f;
  const bool json = fields(body, f);
  std::string error;
  if (json)
    text(f, "error", error);
  r.code = clean(error, 40);
  if (r.code.empty())
    r.code = status ? "http " + std::to_string(status) : "no answer";
  if (status == 200 && json) {
    std::string session, key;
    int64_t channel = 0, port = 0;
    uint8_t id[4];
    if (text(f, "session", session) && hex(session, id, 4) && text(f, "key", key) && hex(key, r.seat.key.data(), 16) &&
        whole(f, "channel", 1, 65535, channel) && text(f, "host", r.seat.host) && host_text(r.seat.host) &&
        whole(f, "port", 1, 65535, port)) {
      r.seat.session = uint32_t(id[0]) << 24 | uint32_t(id[1]) << 16 | uint32_t(id[2]) << 8 | id[3];
      r.seat.channel = uint16_t(channel), r.seat.port = uint16_t(port);
      r.answer = Answer::seat, r.code = "ok";
      return r;
    }
    r.seat = Seat();
    r.code = "bad seat";
    return r; // unreachable.
  }
  if (status == 400 || status == 500)
    r.answer = Answer::refused;
  else if (status == 401)
    r.answer = Answer::bad_token;
  else if (status == 403 && error == "banned") {
    r.answer = Answer::banned;
    int64_t until = 0;
    if (whole(f, "until", 1, INT64_MAX, until))
      r.until = until;
  } else if (status == 403 && (error == "update_required" || error == "game_build_unsupported"))
    r.answer = Answer::update;
  else if (status == 404 && error == "region_closed")
    r.answer = Answer::region_closed;
  else if (status == 409 && error == "host_absent")
    r.answer = Answer::host_absent;
  else if (status == 426)
    r.answer = Answer::old_wire;
  else if (status == 428) // name_required (wire 3): she never picked an SBO name.
    r.answer = Answer::name_required;
  else if (status == 429) {
    r.answer = Answer::rate_limited;
    int64_t after = 60;
    whole(f, "retry_after", 1, 3600, after);
    r.retry_ms = uint64_t(after) * 1000;
  } else if (status == 503 && error == "full")
    r.answer = Answer::full;
  else if (status == 403)
    r.answer = Answer::refused;
  return r; // 503 world_unreachable, no answer and anything else: unreachable.
}

// The first x.y.z of a version text ("v0.11.0-1464-g5474096e" gives "0.11.0"), "0.0.0" without one. The api wants
// x.y.z.
inline std::string semver(std::string_view v) {
  for (size_t i = 0; i < v.size(); ++i) {
    if (v[i] < '0' || v[i] > '9' || (i && v[i - 1] >= '0' && v[i - 1] <= '9'))
      continue;
    size_t at = i, dots = 0;
    while (at < v.size() && ((v[at] >= '0' && v[at] <= '9') || (v[at] == '.' && dots < 2 && at + 1 < v.size() &&
                                                                 v[at + 1] >= '0' && v[at + 1] <= '9'))) {
      dots += v[at] == '.';
      ++at;
    }
    if (dots == 2)
      return std::string(v.substr(i, at - i));
  }
  return "0.0.0";
}

// The group her joins name (DESIGN 1.8). leader: her host when she is a member of an online session, else 0. members:
// her members past the handshake when she hosts one. with: the SteamID of realm with (a member bot of SBO-Server's
// sbo-world-bots --host on one PC), 0 for none. A member names her host and lists none. A host or a solo player names
// herself with her members and with's SteamID, sorted: the same members in a new order are the same group.
struct Group {
  uint64_t host = 0;
  std::vector<uint64_t> members;
  bool operator==(const Group &o) const { return host == o.host && members == o.members; }
  bool operator!=(const Group &o) const { return !(*this == o); }
};
inline Group group_of(uint64_t me, uint64_t leader, std::vector<uint64_t> members, uint64_t with) {
  if (leader)
    return Group{leader, {}};
  if (with && with != me && std::find(members.begin(), members.end(), with) == members.end())
    members.push_back(with);
  std::sort(members.begin(), members.end());
  return Group{me, std::move(members)};
}

// The join body (DESIGN 1.5, 1.8): a solo player and a host name themselves as host, a host lists her members (at
// most kMaxMembers), a member names her host and lists none. caps 0: no near stranger streams over Steam P2P in
// milestone 1. watch: a staff member's hidden watch (wire 3, "watch":true; sbo-api checks her staff row).
constexpr size_t kMaxMembers = 7; // relay.md: a host lists at most 7.
inline std::string join_body(int protocol, uint32_t region, uint64_t host, const std::vector<uint64_t> &members,
                             std::string_view version, uint32_t build, bool watch = false) {
  std::string list;
  for (size_t i = 0; i < members.size() && i < kMaxMembers; ++i)
    list += (i ? ",\"" : "\"") + std::to_string(members[i]) + "\"";
  return "{\"wire\":" + std::to_string(kRealmWire) + ",\"protocol\":" + std::to_string(protocol) +
         ",\"region\":" + std::to_string(region) + ",\"caps\":0,\"group\":{\"host\":\"" + std::to_string(host) +
         "\",\"members\":[" + list + "]},\"mod_version\":\"" + semver(version) + "\",\"build\":" +
         std::to_string(build) + (watch ? ",\"watch\":true}" : "}");
}

// The realm's state, as the status line names it.
enum class Phase : uint8_t { off, signing, joining, hello, on, lost, closed };
inline const char *word(Phase p) {
  static const char *const kWords[] = {"off", "signing", "joining", "hello", "on", "lost", "closed"};
  return kWords[static_cast<uint8_t>(p)];
}

// What the glue does at this pass.
enum class Do : uint8_t { nothing, sign_in, post, renew };

// The realm between joins: Lua's on and off, the map's hash, when to post a join, what each answer and each end of a
// session does, the notice Lua shows (a word of ui/text's mmo table), the joined flag with its grace.
class Realm {
public:
  // On again while closed (a refusal, a ban, the host's absence): one more try, or the ban's notice again.
  void want(bool on, uint64_t now_ms) {
    if (on == wanted_ && !(on && phase_ == Phase::closed))
      return;
    wanted_ = on;
    if (on) {
      if (banned_ || stopped_) {
        notice_ = banned_ ? "banned" : "update";
        return;
      }
      phase_ = Phase::signing, next_ms_ = now_ms, tries_ = 0, step_ = 0, token_retry_ = false, told_ = "";
      held_ = false;
    } else {
      phase_ = Phase::off;
      lost_ms_ = 0;
    }
  }
  // Lua's map hash; 0 for a map with no region. A new map while on starts a new join, unless a close waits for realm
  // on (held_).
  void map(uint32_t hash, uint64_t now_ms) {
    if (hash == map_)
      return;
    map_ = hash, told_closed_ = false;
    rejoin(now_ms);
  }
  // Her group changed (a member came or left, she became a member): a new join lists it, under the same rule as a
  // new map.
  void regroup(uint64_t now_ms) { rejoin(now_ms); }
  uint32_t map() const { return map_; }

  // Each pass: sign in, post a join or nothing. signed_in: the sign-in holds a token. signing: one runs.
  Do pass(uint64_t now_ms, bool signed_in, bool signing) {
    if (!wanted_ || (phase_ != Phase::signing && phase_ != Phase::joining && phase_ != Phase::lost) ||
        now_ms < next_ms_ || posting_)
      return Do::nothing;
    if (!map_) {
      phase_ = Phase::closed, err_ = "no map";
      return Do::nothing;
    }
    if (!signed_in) {
      phase_ = Phase::signing;
      return signing ? Do::nothing : Do::sign_in;
    }
    while (!joins_.empty() && now_ms >= joins_.front() + kJoinWindowMs)
      joins_.pop_front();
    if (int(joins_.size()) >= kJoinsPerWindow) { // Never the server's 10 joins in 60 s from the game alone.
      next_ms_ = joins_.front() + kJoinWindowMs;
      return Do::nothing;
    }
    joins_.push_back(now_ms);
    if (phase_ != Phase::lost) // A lost session keeps its word through the joins that try to get it back.
      phase_ = Phase::joining;
    posting_ = true, posted_gen_ = gen_;
    return Do::post;
  }

  // The answer to the posted join. True: open the UDP session on r.seat. The answer for a map she left since, or for
  // her old group, is dropped: map() or regroup() already asked a new join.
  bool answer(const Read &r, uint64_t now_ms) {
    posting_ = false;
    if (!wanted_ || posted_gen_ != gen_)
      return false;
    err_ = r.code;
    switch (r.answer) {
    case Answer::seat:
      phase_ = Phase::hello, tries_ = 0, token_retry_ = false;
      return true;
    case Answer::bad_token:
      if (!token_retry_) { // Sign in again, then join once more.
        token_retry_ = true, phase_ = Phase::signing, renew_ = true;
        return false;
      }
      return close("refused");
    case Answer::refused:
      return close("refused");
    case Answer::banned:
      banned_ = true, until_ = r.until;
      return close("banned");
    case Answer::name_required: // Closed until named(): coop name or the Name block sets one.
      return close("name_required");
    case Answer::update:
    case Answer::old_wire:
      stopped_ = true;
      return close("update");
    case Answer::region_closed: // Waits for a map change.
      phase_ = Phase::closed;
      if (!told_closed_)
        told_closed_ = true, notice_ = "no_region";
      return false;
    case Answer::host_absent:
      if (++tries_ >= kHostAbsentTries)
        return close("host_absent");
      again(now_ms + kHostAbsentMs);
      return false;
    case Answer::rate_limited:
      again(now_ms + r.retry_ms);
      return false;
    case Answer::full:
      tell("full");
      backoff(now_ms);
      return false;
    case Answer::unreachable:
      tell("unreachable");
      backoff(now_ms);
      return false;
    }
    return false;
  }
  // The sign-in asked by sign_in or renew ended without a token: the realm waits like an unreachable server.
  void sign_in_failed(uint64_t now_ms) {
    if (!wanted_ || phase_ != Phase::signing)
      return;
    err_ = "no sign-in";
    tell("unreachable");
    backoff(now_ms);
  }
  // Take a renewal ask (after a 401): the glue drops the token so the sign-in runs again.
  bool take_renew() {
    const bool r = renew_;
    renew_ = false;
    return r;
  }

  // She set an SBO name: a realm closed by 428 name_required joins once more.
  void named(uint64_t now_ms) {
    if (wanted_ && phase_ == Phase::closed && err_ == "name_required")
      want(true, now_ms);
  }

  // The session's welcome came.
  void welcomed() {
    phase_ = Phase::on, step_ = 0, lost_ms_ = 0, lost_told_ = false, told_.clear();
    notice_ = "joined";
  }
  // The session ended (not by our leave).
  void ended(End e, Bye b, uint64_t now_ms) {
    if (!wanted_ || e == End::left)
      return;
    const bool was_on = phase_ == Phase::on;
    if (was_on && !lost_ms_)
      lost_ms_ = now_ms;
    err_ = e == End::bye ? std::string("bye ") + word(b) : e == End::silent ? "silent" : "no welcome";
    if (e == End::bye && b == Bye::replaced) {
      lost_ms_ = 0;
      close("replaced");
      return;
    }
    if (e == End::bye && b == Bye::kicked) { // Staff closed her session (wire 3): no join until realm on again.
      lost_ms_ = 0;
      close("kicked");
      return;
    }
    if (e == End::bye && (b == Bye::wire || b == Bye::caps || b == Bye::flood)) {
      lost_ms_ = 0;
      close("refused");
      return;
    }
    phase_ = was_on ? Phase::lost : Phase::signing;
    if (e == End::bye && b == Bye::server_stop) {
      again(now_ms); // At once, then the backoff.
      return;
    }
    backoff(now_ms);
  }

  // joined: from the welcome until the session is given up, kGraceMs after a loss (DESIGN 4.3).
  bool joined(uint64_t now_ms) const {
    return wanted_ && (phase_ == Phase::on || (lost_ms_ && now_ms < lost_ms_ + kGraceMs));
  }
  // Each pass: the lost notice once the grace ran out.
  void tick(uint64_t now_ms) {
    if (lost_ms_ && !lost_told_ && now_ms >= lost_ms_ + kGraceMs)
      lost_told_ = true, notice_ = "lost";
  }

  Phase phase() const { return phase_; }
  bool wanted() const { return wanted_; }
  const std::string &err() const { return err_; }
  int64_t until() const { return until_; }
  // The notice since the last call, "" for none: joined, refused, banned, update, no_region, host_absent, full,
  // unreachable, replaced, lost, name_required, kicked.
  std::string take_notice() { return std::move(notice_); }

private:
  void rejoin(uint64_t now_ms) {
    ++gen_;
    if (wanted_ && !banned_ && !stopped_ && !held_ && phase_ != Phase::off)
      phase_ = Phase::signing, next_ms_ = now_ms, tries_ = 0, step_ = 0;
  }
  // Closed until realm on again: a map change does not join.
  bool close(const char *notice) {
    phase_ = Phase::closed, notice_ = notice, held_ = true;
    return false;
  }
  void tell(const char *notice) {
    if (told_ != notice)
      told_ = notice, notice_ = notice; // Once a streak.
  }
  void again(uint64_t at_ms) {
    if (phase_ != Phase::lost) // A lost session keeps its word while it tries again within the grace.
      phase_ = Phase::signing;
    next_ms_ = at_ms;
  }
  void backoff(uint64_t now_ms) {
    const size_t n = sizeof kBackoffMs / sizeof kBackoffMs[0];
    again(now_ms + kBackoffMs[std::min<size_t>(step_, n - 1)]);
    ++step_;
  }

  bool wanted_ = false, posting_ = false, banned_ = false, stopped_ = false, token_retry_ = false, renew_ = false;
  bool told_closed_ = false, lost_told_ = false, held_ = false;
  Phase phase_ = Phase::off;
  uint32_t map_ = 0, gen_ = 0, posted_gen_ = 0; // gen_: one more at each new map or group.
  uint64_t next_ms_ = 0, lost_ms_ = 0;
  size_t step_ = 0;
  int tries_ = 0;
  int64_t until_ = 0;
  std::deque<uint64_t> joins_;
  std::string err_, notice_, told_;
};

// realm=<phase> joined=<0|1> map=<hex8> r=<hex8> ch=<n> n=<roster> rtt=<ms> mid=<n> far=<n> err=<word or -> (DESIGN
// 1.10; joined and map added). No line end.
inline std::string status_line(Phase p, bool joined, uint32_t map, uint32_t region, uint16_t channel, size_t roster,
                               uint32_t rtt, uint32_t mids, uint32_t fars, const std::string &err) {
  char hex[2][9];
  std::snprintf(hex[0], sizeof hex[0], "%08x", map);
  std::snprintf(hex[1], sizeof hex[1], "%08x", region);
  std::string e = clean(err, 40);
  std::replace(e.begin(), e.end(), ' ', '_');
  return std::string("realm=") + word(p) + " joined=" + (joined ? "1" : "0") + " map=" + hex[0] + " r=" + hex[1] +
         " ch=" + std::to_string(channel) + " n=" + std::to_string(roster) + " rtt=" + std::to_string(rtt) +
         " mid=" + std::to_string(mids) + " far=" + std::to_string(fars) + " err=" + (e.empty() ? "-" : e);
}

} // namespace coop::mmo
