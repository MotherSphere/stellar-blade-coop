// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO login's state and the gate on Lua's public requests: the server's answer read, when a login is due (first
// sign-in, renewal 30 min before the proof's exp, retry after a failure), the state the status line shows and which
// requests wait for the login. Time on the proof is server time: our clock plus the offset from our proof's iat. The
// glue runs the login; this header has no Windows call and keeps the proof and the token out of every text it makes.
// tests/native/online/auth/login_test.cpp checks it.
#pragma once

#include "link/protocol.h"
#include "online/auth/jwt.h"

#include <algorithm>
#include <cstdint>
#include <map>
#include <string>
#include <string_view>

namespace coop::auth {

constexpr char kServerHost[] = "auth.stellarbladeonline.com", kLoginPath[] = "/v1/login",
               kJwksPath[] = "/.well-known/jwks.json";
constexpr int64_t kRenewBeforeS = 1800;
// kKeysAgainMs: the least time between two JWKS fetches for a kid our keys lack.
constexpr uint64_t kFirstRetryMs = 30000, kMaxRetryMs = 900000, kTicketMs = 10000, kKeysAgainMs = 600000;
constexpr size_t kMaxBanReason = 60, kMaxCode = 40;

enum class State : uint8_t { off, signing, ok, banned, unreachable, expired };
inline const char *word(State s) {
  static const char *const kWords[] = {"off", "signing", "ok", "banned", "unreachable", "expired"};
  return kWords[static_cast<uint8_t>(s)];
}

enum class Outcome : uint8_t { ok, banned, unreachable };
struct Answer {
  Outcome outcome = Outcome::unreachable;
  std::string proof, token, reason, code; // code: a log word for an unreachable answer.
};

// POST kLoginPath's answer. 200 with a string proof and token: ok. 403 with error banned: banned, with the reason
// when it is a string. Anything else: unreachable, code the error string (cleaned, it reaches a log line), else
// "http <status>", else "no answer" for status 0.
inline Answer parse_answer(int http_status, std::string_view body) {
  using jwt_detail::text;
  Answer a;
  std::map<std::string, Value> f;
  const bool read = fields(body, f);
  if (read && http_status == 200 && text(f, "proof", a.proof) && text(f, "token", a.token)) {
    a.outcome = Outcome::ok;
    return a;
  }
  a.proof.clear(), a.token.clear();
  if (read && http_status == 403 && jwt_detail::is(f, "error", "banned")) {
    a.outcome = Outcome::banned;
    text(f, "reason", a.reason);
    return a;
  }
  if (read)
    text(f, "error", a.code);
  a.code = clean(a.code, kMaxCode);
  if (a.code.empty())
    a.code = http_status ? "http " + std::to_string(http_status) : "no answer";
  return a;
}

inline std::string login_body(const std::string &ticket_hex) { return R"({"ticket":")" + ticket_hex + R"("})"; }

class Login {
public:
  // A login is due when it is wanted, none runs, the retry wait has passed and we hold no valid proof or the proof
  // ends within kRenewBeforeS.
  bool due(bool wanted, uint64_t now_ms, int64_t unix_s) const {
    return wanted && !running_ && now_ms >= retry_at_ms_ &&
           (proof(unix_s).empty() || server_time(unix_s) >= exp_ - kRenewBeforeS);
  }
  bool running() const { return running_; }
  void start(uint64_t) { running_ = true; }
  // iat and exp come from the verified proof.
  void end_ok(std::string proof, std::string token, int64_t iat, int64_t exp, int64_t unix_s) {
    proof_ = std::move(proof), token_ = std::move(token), exp_ = exp, offset_ = iat - unix_s;
    running_ = false, last_ = Last::ok, last_at_ = iat, wait_ms_ = 0, retry_at_ms_ = 0;
  }
  // A ban drops the proof and the token; another failure keeps them until exp.
  void end_failed(Outcome why, std::string reason, uint64_t now_ms, int64_t unix_s) {
    running_ = false, reason_ = std::move(reason), last_at_ = server_time(unix_s);
    last_ = why == Outcome::banned ? Last::banned : Last::unreachable;
    if (why == Outcome::banned)
      proof_.clear(), token_.clear();
    wait_ms_ = wait_ms_ ? std::min(wait_ms_ * 2, kMaxRetryMs) : kFirstRetryMs;
    retry_at_ms_ = now_ms + wait_ms_;
  }
  // Our proof, or "" when we hold none or it reached its exp.
  std::string proof(int64_t unix_s) const {
    return proof_.empty() || server_time(unix_s) >= exp_ ? std::string() : proof_;
  }
  const std::string &token() const { return token_; }
  const std::string &reason() const { return reason_; }
  int64_t server_time(int64_t unix_s) const { return unix_s + offset_; }
  State state(int64_t unix_s, bool wanted) const {
    if (!proof(unix_s).empty())
      return State::ok;
    if (running_)
      return State::signing;
    if (!proof_.empty()) // Lapsed.
      return last_ == Last::unreachable && last_at_ >= exp_ ? State::unreachable
             : wanted                                       ? State::expired
                                                            : State::off;
    return last_ == Last::banned ? State::banned : last_ == Last::unreachable ? State::unreachable : State::off;
  }

private:
  enum class Last : uint8_t { none, ok, banned, unreachable };
  std::string proof_, token_, reason_;
  int64_t exp_ = 0, offset_ = 0, last_at_ = 0; // last_at_: server time of the last result.
  Last last_ = Last::none;
  bool running_ = false;
  uint64_t wait_ms_ = 0, retry_at_ms_ = 0;
};

// The requests that wait for the login: host public, list public, match search.
inline bool gated(const Request &r) {
  return (r.command == Command::host && r.who == Who::everyone) ||
         (r.command == Command::list && r.who == Who::everyone && !r.off) ||
         (r.command == Command::match && r.match == MatchAsk::search);
}

// The requests that drop a held public ask.
inline bool drops_held(const Request &r) {
  return r.command == Command::leave || r.command == Command::host || r.command == Command::join ||
         r.command == Command::list || r.command == Command::match;
}

enum class Ask : uint8_t { pass, hold, refuse };
inline Ask ask(const Request &r, const Login &l, uint64_t now_ms, int64_t unix_s) {
  if (!gated(r) || !l.proof(unix_s).empty())
    return Ask::pass;
  return l.running() || l.due(true, now_ms, unix_s) ? Ask::hold : Ask::refuse;
}

// Lua's request of this pass against the held one: a held ask is dropped by a newer host, join, list, match or leave;
// a request that must wait becomes the held one; a refused one is cleared.
inline Ask take(std::string &request, std::string &held, const Login &l, uint64_t now_ms, int64_t unix_s) {
  if (request.empty())
    return Ask::pass;
  const Request r = parse_request(request);
  if (!held.empty() && drops_held(r))
    held.clear();
  const Ask a = ask(r, l, now_ms, unix_s);
  if (a == Ask::hold)
    held = std::move(request);
  if (a != Ask::pass)
    request.clear();
  return a;
}

// auth=<state> <asks refused> <bad hosts> <players refused>, plus the ban reason (cleaned to kMaxBanReason) for
// banned. No line end.
inline std::string status_line(State s, uint32_t asks, uint32_t hosts, uint32_t players, const std::string &reason) {
  std::string line = std::string("auth=") + word(s) + " " + std::to_string(asks) + " " + std::to_string(hosts) + " " +
                     std::to_string(players);
  if (const std::string why = clean(reason, kMaxBanReason); s == State::banned && !why.empty())
    line += " " + why;
  return line;
}

} // namespace coop::auth
