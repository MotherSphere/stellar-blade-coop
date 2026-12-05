// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO shared world's Windows side, for glue/steam.cpp's worker (online/mmo/ holds its logic): the join's HTTPS POST
// on a thread of its own through glue/auth.h's WinHTTP path, to online/auth/login.h's kEndpoint only, with the API
// token of the SBO sign-in; the relay's address resolved on that thread too; one non-blocking Winsock UDP socket
// connected to the relay; AES-128-GCM through glue/realm_crypt.h. It never touches game memory: EVE's place comes from
// Lua's realm at line. The key and the token stay in memory and never reach a file or a log line. Every Windows fact
// is from xwin's SDK 10.0.26100 headers: sdk/include/um/winsock2.h and sdk/include/um/ws2tcpip.h.
#pragma once

#include <winsock2.h>
#include <ws2tcpip.h>
#pragma comment(lib, "ws2_32.lib")

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "glue/auth.h"        // Http, auth_detail::request, wide
#include "glue/realm_crypt.h" // RealmCipher
#include "glue/tick.h"        // ask_realm_game, realm_game_status, realm_game_lines (online/mmo/acts/)
#include "online/mmo/acts/outfit.h" // OutfitRecord
#include "online/mmo/bodies/bench.h" // BenchSettings, set
#include "online/mmo/character.h"
#include "online/mmo/join.h"
#include "online/mmo/name.h"
#include "online/mmo/session.h"
#include "online/staff/staff.h"

namespace coop::net {

// One request to sbo-api with the API token: the join's POST, then the relay's IPv4 address from its 200 answer; or a
// name call, a character call or a staff request (verb and path set by the caller). phase 0 idle, 1 running (the
// thread owns it), 2 done.
struct RealmJob {
  const wchar_t *verb = L"POST";
  std::string path = coop::mmo::kJoinPath, body, token;
  Http answer;
  sockaddr_in to{};
  bool resolved = false;
  std::atomic<int> phase{0};
};

namespace realm_detail {

inline void work(RealmJob &job) {
  using coop::auth::kEndpoint;
  const uint64_t end_ms = GetTickCount64() + coop::auth::kJobMs;
  HINTERNET session = WinHttpOpen(L"StellarCoop/" STELLARCOOP_VERSION,
                                  kEndpoint.system_proxy ? WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
                                                         : WINHTTP_ACCESS_TYPE_NO_PROXY,
                                  WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
  if (!session)
    return;
  // As auth_detail::work: never a redirect; resolve, connect, send and receive timeouts in ms.
  DWORD redirects = coop::auth::kRedirectPolicy;
  HINTERNET connection =
      WinHttpSetOption(session, WINHTTP_OPTION_REDIRECT_POLICY, &redirects, sizeof redirects) &&
              WinHttpSetTimeouts(session, 10000, 10000, 10000, 10000)
          ? WinHttpConnect(session, auth_detail::wide(kEndpoint.host).c_str(), kEndpoint.port, 0)
          : nullptr;
  if (connection) {
    job.answer = auth_detail::request(connection, job.verb, job.path.c_str(), job.body, end_ms,
                                      "Authorization: Bearer " + job.token + "\r\n");
    WinHttpCloseHandle(connection);
  }
  WinHttpCloseHandle(session);
  job.token.clear();
  if (job.path != coop::mmo::kJoinPath)
    return; // A name call, a character call or a staff request: its answer is all.
  const coop::mmo::Read r = coop::mmo::read_answer(job.answer.status, job.answer.body);
  if (r.answer != coop::mmo::Answer::seat)
    return;
  // The relay's host is a name or an IPv4 address from the api's settings: IPv4 only, as relay.md's example.
  addrinfo hints{}, *found = nullptr;
  hints.ai_family = AF_INET, hints.ai_socktype = SOCK_DGRAM, hints.ai_protocol = IPPROTO_UDP;
  if (getaddrinfo(r.seat.host.c_str(), std::to_string(r.seat.port).c_str(), &hints, &found) == 0 && found) {
    if (found->ai_addrlen == sizeof job.to) {
      std::memcpy(&job.to, found->ai_addr, sizeof job.to);
      job.resolved = true;
    }
    freeaddrinfo(found);
  }
}

// As auth_detail::guarded_work: a fault inside WinHTTP or the resolver ends the job with no answer.
inline void guarded_work(RealmJob *job) {
  __try {
    work(*job);
  } __except (EXCEPTION_EXECUTE_HANDLER) {
    job->answer.status = 0;
    job->resolved = false;
  }
}

inline DWORD WINAPI thread(void *param) {
  RealmJob *job = static_cast<RealmJob *>(param);
  guarded_work(job);
  job->phase.store(2, std::memory_order_release);
  return 0;
}

} // namespace realm_detail

// Runs job on a new thread: phase 1 now, 2 once it ended. False when no thread could start.
inline bool start(RealmJob &job) {
  job.answer = Http{};
  job.resolved = false;
  job.phase.store(1, std::memory_order_relaxed);
  HANDLE t = CreateThread(nullptr, 0, realm_detail::thread, &job, 0, nullptr);
  if (!t) {
    job.phase.store(0, std::memory_order_relaxed);
    return false;
  }
  CloseHandle(t);
  return true;
}

// One non-blocking UDP socket connected to the relay. Winsock starts once a run.
class RealmSocket {
public:
  RealmSocket() = default;
  RealmSocket(const RealmSocket &) = delete;
  RealmSocket &operator=(const RealmSocket &) = delete;
  ~RealmSocket() { close(); }

  bool open(const sockaddr_in &to) {
    close();
    static const bool started = [] {
      WSADATA data;
      return WSAStartup(MAKEWORD(2, 2), &data) == 0;
    }();
    if (!started)
      return false;
    s_ = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    u_long on = 1; // FIONBIO: non-blocking.
    if (s_ == INVALID_SOCKET || ioctlsocket(s_, FIONBIO, &on) != 0 ||
        connect(s_, reinterpret_cast<const sockaddr *>(&to), sizeof to) != 0) {
      close();
      return false;
    }
    return true;
  }
  bool is_open() const { return s_ != INVALID_SOCKET; }
  bool send(const std::string &datagram) {
    return is_open() && ::send(s_, datagram.data(), int(datagram.size()), 0) == int(datagram.size());
  }
  // The next datagram waiting, false when none (or an error: WSAECONNRESET after an ICMP port unreachable included).
  bool receive(std::string &out) {
    if (!is_open())
      return false;
    char buf[2048];
    const int n = recv(s_, buf, sizeof buf, 0);
    if (n <= 0)
      return false;
    out.assign(buf, size_t(n));
    return true;
  }
  void close() {
    if (s_ != INVALID_SOCKET)
      closesocket(s_);
    s_ = INVALID_SOCKET;
  }

private:
  SOCKET s_ = INVALID_SOCKET;
};

// The realm on the worker: Lua's realm requests, the join, the session, the status line and the notices.
class RealmLink {
public:
  // What the worker's sign-in does for the realm at this pass (a sign-in it wants: wants_sign_in()).
  struct Ask {
    bool renew = false; // A 401 came: drop the held token, sign in again.
  };

  // realm at's extra words, as Lua last sent them (zero for the four-word line): Lua's state bits, the gun stance, the
  // newest shot's clip id (0 for none) and its start on the game thread's clock. Merged into presence (session.h's
  // Mine).
  const coop::mmo::AtExtra &at_extra() const { return at_extra_; }
  // Her outfit record, as realm outfit last sent it.
  const coop::mmo::acts::OutfitRecord &outfit() const { return outfit_; }
  // The mirror slot's look as realm mirror last sent it (online/mmo/bodies/feed.h), kRealmMirrorOff for none.
  uint32_t mirror() const { return mirror_; }
  // The body bench's settings as realm bench and realm benchset last set them (online/mmo/bodies/bench.h).
  const coop::mmo::bodies::BenchSettings &bench() const { return bench_; }

  // Lua's realm request; the log line, "" for none.
  std::string request(const coop::Request &r, uint64_t now_ms) {
    switch (r.realm) {
    case coop::RealmAsk::on:
      if (!coop::kSignIn)
        return "realm on refused: the shared world needs the SBO sign-in of the local test build";
      realm_.want(true, now_ms);
      coop::pose::ask_realm_game(r); // The sender runs while the realm is on.
      return "realm on";
    case coop::RealmAsk::off:
      realm_.want(false, now_ms);
      leave();
      coop::pose::ask_realm_game(r);
      return "realm off";
    case coop::RealmAsk::name: // coop name: shown (no name) or checked then set (online/mmo/name.h).
      if (!coop::kSignIn)
        return "realm name refused: SBO names need the SBO sign-in of the local test build";
      if (!(r.text.empty() ? namer_.show() : namer_.set(r.text)))
        return "realm name refused: a name request runs";
      return r.text.empty() ? "realm name asked" : "realm name check asked";
    case coop::RealmAsk::name_check: // The creator's Identity tab: a check alone (online/mmo/name.h).
      if (!coop::kSignIn)
        return "realm name refused: SBO names need the SBO sign-in of the local test build";
      if (!namer_.check(r.text))
        return "realm name refused: a name request runs";
      return "realm name check alone asked";
    case coop::RealmAsk::character: // Her stored character: read (no id) or set (online/mmo/character.h).
      if (!coop::kSignIn)
        return "realm character refused: the stored character needs the SBO sign-in of the local test build";
      if (!(r.text.empty() ? chooser_.show() : chooser_.set(r.text)))
        return "realm character refused: a character request runs";
      return r.text.empty() ? "realm character asked" : "realm character " + r.text + " asked";
    case coop::RealmAsk::look: // The worn character's look (characters calls it at each change): kept, the session
                               // carries it (online/mmo/session.h).
      look_ = r.map_hash;
      session_.look(look_);
      session_.outfit(worn());
      return "realm look " + std::to_string(look_);
    case coop::RealmAsk::probe: // The sender's probe log (online/mmo/acts/acts_game.inc).
      return coop::pose::ask_realm_game(r);
    case coop::RealmAsk::outfit: { // Her outfit record (online/mmo/acts/items.lua's 24 bytes): S4's hello and profile.
      std::array<uint8_t, 24> bytes{};
      std::memcpy(bytes.data(), r.text.data(), std::min(r.text.size(), bytes.size()));
      outfit_.set(bytes);
      session_.outfit(worn());
      return "realm outfit " + std::to_string(outfit_.gen);
    }
    case coop::RealmAsk::mirror: // Her own sender drawn in the mirror slot, with or without a session: the sender runs.
      mirror_ = r.map_hash;
      if (const std::string refused = coop::pose::ask_realm_game(r); !refused.empty())
        return refused; // After coop off nothing draws.
      return mirror_ == coop::kRealmMirrorOff ? "realm mirror off" : "realm mirror " + std::to_string(mirror_);
    case coop::RealmAsk::bench: // The body bench (online/mmo/bodies/bench.h): fake bodies in slots 192 to 255, drawn
    case coop::RealmAsk::benchset: { // with or without a session; the game thread keeps its line and sounds off.
      if (const std::string refused = coop::pose::ask_realm_game(r); !refused.empty())
        return refused; // After coop off nothing draws.
      if (r.realm == coop::RealmAsk::benchset) {
        coop::mmo::bodies::set(bench_, r.text, r.map_hash); // The parse checked each word's range.
        return "realm benchset " + r.text + " " + std::to_string(r.map_hash);
      }
      if (r.map_hash == coop::kRealmBenchOff) {
        bench_ = coop::mmo::bodies::BenchSettings(); // Every setting back to its default.
        return "realm bench off";
      }
      bench_.on = true, bench_.n = uint8_t(r.map_hash), bench_.kind = coop::mmo::bodies::BenchKind(r.realm_state);
      static const char *const kinds[] = {"full", "simple", "mix"};
      return "realm bench " + std::to_string(r.map_hash) + " " + kinds[r.realm_state % 3];
    }
    case coop::RealmAsk::display: // Lua's coop-realm-display.txt, read on this word (online/mmo/bodies/bodies_game.inc).
    case coop::RealmAsk::view:    // Her side of the bodies' hide rules.
      return coop::pose::ask_realm_game(r);
    case coop::RealmAsk::watch: // A staff member's hidden watch: her next joins carry "watch":true.
      if (r.on && role_.empty())
        return "realm watch refused: not staff";
      if (watch_ != r.on) {
        watch_ = r.on;
        if (realm_.wanted()) { // A seated session ends with bye and joins again with the new flag.
          leave();
          realm_.regroup(now_ms);
        }
      }
      return watch_ ? "realm watch on" : "realm watch off";
    case coop::RealmAsk::with:
      if (!coop::kSignIn)
        return "realm with refused: the shared world needs the SBO sign-in of the local test build";
      with_ = r.realm_with;
      return with_ ? "realm with #" + std::to_string(with_ % 10000) : "realm with off";
    case coop::RealmAsk::map:
      if (r.map_hash != realm_.map())
        leave(); // The old map's session ends with bye; a new join follows for the new one.
      realm_.map(r.map_hash, now_ms);
      has_place_ = false;
      return std::string();
    case coop::RealmAsk::at: {
      coop::mmo::Presence p = place_;
      p.map = realm_.map();
      p.x = r.at[0], p.y = r.at[1], p.z = r.at[2];
      p.yaw = static_cast<uint16_t>((uint32_t((r.at[3] % 360 + 360) % 360) * 65536u) / 360u); // -360 to 360 read.
      if (has_place_ && now_ms > place_ms_ && now_ms - place_ms_ <= 2000) {
        const double dt = double(now_ms - place_ms_) / 1000.0;
        const auto v = [dt](int32_t a, int32_t b) {
          return static_cast<int16_t>(std::clamp<double>(std::lround(double(a - b) / dt), -32767, 32767));
        };
        p.vx = v(p.x, place_.x), p.vy = v(p.y, place_.y), p.vz = v(p.z, place_.z);
      } else {
        p.vx = p.vy = p.vz = 0;
      }
      place_ = p, place_ms_ = now_ms, has_place_ = true;
      if (r.realm_stance != at_extra_.stance) // The game thread's drain drops SB's NIKKE shot show while it holds.
        coop::pose::ask_realm_game(r);
      // The shot's start: now less its ms since; a saturated wait (65535) has no start to keep.
      const uint64_t clock_us = coop::pose::realm_clock_us();
      at_extra_ = coop::mmo::AtExtra{r.realm_state, r.realm_stance, r.shot_ms < 65535 ? r.shot_id : uint16_t(0),
                                     r.shot_id && r.shot_ms < 65535 && clock_us > uint64_t(r.shot_ms) * 1000
                                         ? clock_us - uint64_t(r.shot_ms) * 1000
                                         : 0};
      return std::string();
    }
    }
    return std::string();
  }

  // Each worker pass. token: the sign-in's API token, "" when none holds; signing: a sign-in runs; sign_failed: the
  // last sign-in failed (unreachable or banned), so the realm waits as for an unreachable server. leader: her host in
  // an online session when she is a member, else 0; members: the members past the handshake when she hosts one, else
  // none (DESIGN 1.8). A new group leaves the session and joins again with it.
  Ask pass(uint64_t now_ms, int64_t utc_ms, const std::string &token, bool signing, bool sign_failed, uint64_t me,
           uint64_t leader, const std::vector<uint64_t> &members, int protocol, uint32_t build, const char *version,
           const std::function<void(const std::string &)> &event) {
    Ask ask;
    if (!token.empty())
      signed_once_ = true, role_ = coop::staff::role_of(token);
    names(now_ms, token, signing, sign_failed, ask, event);
    characters(token, signing, sign_failed, ask, event);
    staff(token, signing, sign_failed, ask, event);
    if (coop::mmo::Group g = coop::mmo::group_of(me, leader, members, with_); g != group_) {
      group_ = std::move(g);
      if (realm_.wanted()) {
        leave();
        realm_.regroup(now_ms);
      }
    }
    if (job_.phase.load(std::memory_order_acquire) == 2) {
      job_.phase.store(0, std::memory_order_relaxed);
      const coop::mmo::Read r = coop::mmo::read_answer(job_.answer.status, job_.answer.body);
      job_.answer.body.clear();
      event("realm join: " + r.code);
      if (realm_.answer(r, now_ms))
        open(r.seat, now_ms, event);
    }
    switch (realm_.pass(now_ms, !token.empty(), signing)) {
    case coop::mmo::Do::sign_in:
      if (sign_failed)
        realm_.sign_in_failed(now_ms);
      break;
    case coop::mmo::Do::post:
      job_.body =
          coop::mmo::join_body(protocol, realm_.map(), group_.host, group_.members, version, build, watch_);
      job_.token = token;
      if (!start(job_)) {
        job_.token.clear();
        realm_.answer(coop::mmo::read_answer(0, ""), now_ms);
      }
      break;
    default:
      break;
    }
    for (const std::string &line : coop::pose::realm_game_lines()) // The sender's probe lines and its fault.
      event(line);
    ask.renew = realm_.take_renew() || ask.renew;
    if (socket_.is_open())
      udp(now_ms, utc_ms, event);
    realm_.tick(now_ms);
    if (std::string n = realm_.take_notice(); !n.empty()) {
      ++note_, note_word_ = n;
      event("realm notice: " + n);
    }
    return ask;
  }

  // Lua's coop gm words (online/staff/staff.h). The log line. Her role is the stf claim of the last token held. With no
  // token yet, the words wait for the sign-in they ask (coop gm on a game that never signed in).
  std::string gm(const std::string &line, uint64_t) {
    if (!coop::kSignIn)
      return "gm refused: the staff tools need the SBO sign-in of the local test build";
    if (!signed_once_) {
      gm_wait_ = line;
      return "gm waits for the SBO sign-in";
    }
    return desk_.ask(line, role_, [this](int slot) { return slot_id(slot); });
  }

  // The world lines of wire 2 since the last call (online/mmo/world.h). True when a session opened since: the server's
  // overrides of the old one go first.
  bool take_world(std::vector<std::string> &lines) {
    lines = std::move(world_), world_.clear();
    const bool fresh = world_fresh_;
    world_fresh_ = false;
    return fresh;
  }
  // A new realm clock sample (Session::clock()), ms of server time minus the PC's UTC clock.
  bool clock(int64_t &measured_ms) { return socket_.is_open() && session_.welcomed() && session_.clock(measured_ms); }
  bool joined(uint64_t now_ms) const { return realm_.joined(now_ms); }
  uint32_t map() const { return realm_.map(); }
  // Whether the realm wants the sign-in to run: on, with a map, waiting to post; or a name, character or staff call
  // waits.
  bool wants_sign_in() const {
    return (realm_.wanted() && realm_.map() && realm_.phase() == coop::mmo::Phase::signing) || namer_.due() ||
           chooser_.due() || desk_.due() || !gm_wait_.empty();
  }

  // realm=... note=<n>:<word> until=<unix s> signin=<0|1> watch=<0|1>: the status line with the newest notice and its
  // count (Lua shows each new count once), a ban's end (0: none), whether this build has the sign-in (link/protocol.h's
  // kSignIn: Lua refuses realm on where request() would) and the watch flag. Then the name= line (online/mmo/name.h),
  // the chr= line (online/mmo/character.h) and the gm= line (online/staff/staff.h) on lines of their own; for staff,
  // gmr= with each roster slot and its name as hex (the staff block and coop gm's confirmations show them).
  std::string status(uint64_t now_ms) const {
    const bool live = socket_.is_open();
    return coop::mmo::status_line(realm_.phase(), realm_.joined(now_ms), realm_.map(), live ? session_.region() : 0,
                                  live ? session_.channel() : 0, live ? session_.roster() : 0,
                                  live ? session_.rtt() : 0, live ? session_.mids() : 0, live ? session_.fars() : 0,
                                  realm_.err()) +
           " note=" + std::to_string(note_) + ":" + (note_word_.empty() ? "-" : note_word_) +
           " until=" + std::to_string(realm_.until()) + " signin=" + (coop::kSignIn ? "1" : "0") +
           " watch=" + (watch_ ? "1" : "0") + " gap=" + std::to_string(live ? session_.gaps() : 0) +
           " bad=" + std::to_string(live ? session_.bad() : 0) + "\n" + namer_.status_line() + "\n" +
           chooser_.status_line() + "\n" + desk_.status_line(role_) +
           (role_.empty() ? std::string() : "\n" + roster_line()) + sender_lines();
  }

  // The session's roster slots for the bodies' table (online/mmo/session.h's fill), none while no session is welcomed.
  void bodies(coop::mmo::bodies::Slots &slots, std::array<uint64_t, coop::mmo::bodies::kSlots> &ids,
              std::array<std::string, coop::mmo::bodies::kSlots> &names) {
    if (socket_.is_open() && session_.welcomed())
      session_.fill(slots, ids, names);
  }

  // coop off, a quit or realm off: bye three times now when a session lives.
  void leave() {
    if (!socket_.is_open())
      return;
    session_.leave();
    for (const std::string &plain : session_.due(0, nullptr))
      send(plain);
    socket_.close();
  }

private:
  // The name calls: an answer taken (a 401 asks a fresh sign-in; a change lets a realm closed by name_required join
  // again), then the next call posted once a token holds. A failed sign-in ends a waiting call as unreachable. No call
  // goes out in the pass that asked a fresh sign-in: the old token is still held then.
  void names(uint64_t now_ms, const std::string &token, bool signing, bool sign_failed, Ask &ask,
             const std::function<void(const std::string &)> &event) {
    if (name_job_.phase.load(std::memory_order_acquire) == 2) {
      name_job_.phase.store(0, std::memory_order_relaxed);
      const int status = name_job_.answer.status;
      ask.renew = namer_.answer(status, name_job_.answer.body);
      name_job_.answer.body.clear();
      event("realm name: " + (status ? "http " + std::to_string(status) : std::string("no answer")));
      if (namer_.take_set())
        realm_.named(now_ms);
      if (ask.renew)
        return;
    }
    if (!namer_.due() || name_job_.phase.load(std::memory_order_acquire) != 0)
      return;
    if (token.empty()) {
      if (sign_failed && !signing)
        namer_.drop();
      return;
    }
    const coop::mmo::Namer::Call call = namer_.next();
    name_job_.verb = call.put ? L"PUT" : L"GET";
    name_job_.path = coop::mmo::kNamePath;
    name_job_.body = call.body;
    name_job_.token = token;
    if (!start(name_job_)) {
      name_job_.token.clear();
      namer_.answer(0, "");
    }
  }

  // The character calls, as the staff requests: an answer taken (a first 401 asks one fresh sign-in, a 404 is named in
  // the log line), then the next call posted once a token holds. No call goes out in a pass that asked a sign-in.
  void characters(const std::string &token, bool signing, bool sign_failed, Ask &ask,
                  const std::function<void(const std::string &)> &event) {
    if (chr_job_.phase.load(std::memory_order_acquire) == 2) {
      chr_job_.phase.store(0, std::memory_order_relaxed);
      const int status = chr_job_.answer.status;
      const bool renew = chooser_.answer(status, chr_job_.answer.body);
      chr_job_.answer.body.clear();
      event(coop::mmo::Chooser::log_line(status));
      if (renew) {
        ask.renew = true;
        return;
      }
    }
    if (ask.renew || !chooser_.due() || chr_job_.phase.load(std::memory_order_acquire) != 0)
      return;
    if (token.empty()) {
      if (sign_failed && !signing)
        chooser_.drop();
      return;
    }
    const coop::mmo::Chooser::Call call = chooser_.next();
    chr_job_.verb = call.put ? L"PUT" : L"GET";
    chr_job_.path = coop::mmo::kCharacterPath;
    chr_job_.body = call.body;
    chr_job_.token = token;
    if (!start(chr_job_)) {
      chr_job_.token.clear();
      chooser_.answer(0, "");
    }
  }

  // The staff requests, as the name calls: an answer taken (a first 401 asks one fresh sign-in), then the next request
  // posted once a token holds. coop gm words that waited for the first sign-in go to the desk once it came.
  void staff(const std::string &token, bool signing, bool sign_failed, Ask &ask,
             const std::function<void(const std::string &)> &event) {
    if (!gm_wait_.empty() && !token.empty()) {
      event(desk_.ask(gm_wait_, role_, [this](int slot) { return slot_id(slot); }));
      gm_wait_.clear();
    } else if (!gm_wait_.empty() && sign_failed && !signing) {
      desk_.refuse("unreachable");
      gm_wait_.clear();
    }
    if (staff_job_.phase.load(std::memory_order_acquire) == 2) {
      staff_job_.phase.store(0, std::memory_order_relaxed);
      const int status = staff_job_.answer.status;
      const bool renew = desk_.answer(status, staff_job_.answer.body);
      staff_job_.answer.body.clear();
      event("gm: " + (status ? "http " + std::to_string(status) : std::string("no answer")));
      if (renew) {
        ask.renew = true;
        return;
      }
    }
    if (ask.renew || !desk_.due() || staff_job_.phase.load(std::memory_order_acquire) != 0)
      return;
    if (token.empty()) {
      if (sign_failed && !signing)
        desk_.drop();
      return;
    }
    const coop::staff::Call &call = desk_.next();
    staff_job_.verb = call.post ? L"POST" : L"GET";
    staff_job_.path = call.path;
    staff_job_.body = call.body;
    staff_job_.token = token;
    if (!start(staff_job_)) {
      staff_job_.token.clear();
      desk_.answer(0, "");
    }
  }
  // The sender's realm_acts and realm_outfit lines (online/mmo/acts/), each after a newline; empty for none.
  static std::string sender_lines() {
    const std::string s = coop::pose::realm_game_status();
    return s.empty() ? s : "\n" + s;
  }
  // The SteamID in a roster slot of her channel, 0 for none.
  uint64_t slot_id(int slot) const {
    if (!socket_.is_open() || slot < 0 || slot > 255)
      return 0;
    const auto it = session_.members().find(uint8_t(slot));
    return it == session_.members().end() ? 0 : it->second.id;
  }
  // gmr=<slot>:<name as hex>,... for the staff block, - for none.
  std::string roster_line() const {
    std::string out;
    if (socket_.is_open())
      for (const auto &m : session_.members())
        out += (out.empty() ? "" : ",") + std::to_string(m.first) + ":" + coop::mmo::hex_of(m.second.name);
    return "gmr=" + (out.empty() ? std::string("-") : out);
  }

  void open(const coop::mmo::Seat &seat, uint64_t now_ms, const std::function<void(const std::string &)> &event) {
    if (!job_.resolved || !cipher_.key(seat.key) || !socket_.open(job_.to)) {
      event("realm: the relay's address or socket failed");
      socket_.close();
      realm_.ended(coop::mmo::End::no_welcome, coop::mmo::Bye::leave, now_ms);
      return;
    }
    sid_ = seat.session, seq_ = 0, replay_ = coop::mmo::Replay();
    // Wire 3: sbo-api names her (n=); the hello's name is ignored. mine_ keeps its aseq: a viewer that kept her slot
    // across the new session sees the next record as newer.
    session_.open(0, look_, worn(), std::string());
    world_fresh_ = true, world_.clear();
    event("realm session open: channel " + std::to_string(seat.channel));
  }
  // The outfit record on the wire: hers while she plays EVE and the sender read one, else ver 1 and zeros (relay.md).
  coop::mmo::Outfit worn() const { return look_ == 0 && outfit_.gen ? outfit_.bytes : coop::mmo::kNoOutfit; }
  void send(const std::string &plain) {
    const std::string d = cipher_.seal(sid_, ++seq_, coop::mmo::kGameDir, plain);
    if (!d.empty())
      socket_.send(d);
  }
  void udp(uint64_t now_ms, int64_t utc_ms, const std::function<void(const std::string &)> &event) {
    const bool was = session_.welcomed();
    const uint64_t clock_us = coop::pose::realm_clock_us();
    std::string d, plain;
    for (int i = 0; i < 64 && socket_.receive(d); ++i) { // At most 64 a pass: a flood never holds the worker.
      uint64_t seq = 0;
      std::vector<coop::mmo::In> in;
      if (!cipher_.open(reinterpret_cast<const uint8_t *>(d.data()), d.size(), sid_, coop::mmo::kRelayDir, seq,
                        plain) ||
          !replay_.accept(seq) || !coop::mmo::read(reinterpret_cast<const uint8_t *>(plain.data()), plain.size(), in)) {
        ++dropped_;
        continue;
      }
      session_.take(in, now_ms, utc_ms, clock_us);
    }
    if (!was && session_.welcomed())
      realm_.welcomed();
    if (coop::mmo::acts::LatestValue v; coop::pose::realm_latest(v)) // Refused while the game thread writes: the last
      latest_ = v, has_latest_ = true;                                // whole one stands in.
    coop::mmo::Presence p;
    const bool placed = mine_.make(has_latest_ ? &latest_ : nullptr, has_place_ ? &place_ : nullptr, at_extra_,
                                   realm_.map(), clock_us, p);
    for (const std::string &plain_out : session_.due(now_ms, placed ? &p : nullptr))
      send(plain_out);
    for (const std::string &line : session_.take_lines())
      event("realm " + line);
    for (std::string &line : session_.take_world()) // Kept past the session's end: steam.cpp takes them this pass.
      world_.push_back(std::move(line));
    if (session_.end() != coop::mmo::End::none) {
      event(std::string("realm session ended: ") +
            (session_.end() == coop::mmo::End::bye ? std::string("bye ") + coop::mmo::word(session_.bye())
             : session_.end() == coop::mmo::End::silent ? "silent"
                                                       : "no welcome") +
            (dropped_ ? ", " + std::to_string(dropped_) + " datagrams dropped" : std::string()));
      realm_.ended(session_.end(), session_.bye(), now_ms);
      socket_.close();
      dropped_ = 0;
    }
  }

  coop::mmo::Realm realm_;
  coop::mmo::Session session_;
  coop::mmo::Replay replay_;
  coop::mmo::Presence place_;
  coop::mmo::AtExtra at_extra_;
  coop::mmo::Mine mine_;
  coop::mmo::acts::LatestValue latest_;
  bool has_latest_ = false;
  coop::mmo::acts::OutfitRecord outfit_;
  RealmJob job_, name_job_, chr_job_, staff_job_;
  coop::mmo::Namer namer_;
  coop::mmo::Chooser chooser_;
  coop::staff::Desk desk_;
  std::string role_, gm_wait_; // The stf claim of the last token; coop gm words that wait for the first sign-in.
  bool signed_once_ = false;
  RealmCipher cipher_;
  RealmSocket socket_;
  uint32_t sid_ = 0, look_ = 0; // look_: the worn character's, 0 for EVE, kept across sessions.
  uint32_t mirror_ = coop::kRealmMirrorOff;
  coop::mmo::bodies::BenchSettings bench_;
  uint64_t seq_ = 0, place_ms_ = 0, dropped_ = 0, note_ = 0;
  uint64_t with_ = 0;       // realm with's SteamID, 0 for none.
  coop::mmo::Group group_; // The group her joins name.
  bool has_place_ = false, world_fresh_ = false, watch_ = false;
  std::string note_word_;
  std::vector<std::string> world_; // World lines not taken yet.
};

} // namespace coop::net
