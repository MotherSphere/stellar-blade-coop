// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The link's logic against the shared fake Steam (fake_steam.h), on the build machine: host, join (by id, friend scan,
// invite, launch), cancel, the handshake and its rejects, the host leaving (D1), the guest's rejoin of a lost lobby, a
// lost peer, strangers, session requests, relay, the journal, the player's notices, a v0.1.1 friend (protocol 6); and
// two Links through it: the handshake both ways, channel 1 with its checks, channel 2 with its checks and its
// session-long queues, channel 2 wired to the shared fight's worker on each side as glue/steam.cpp wires it, join and
// leave cycles, the host leaving, a rejoin the host never saw, and the synced photo mode's line, pause, cap and notices
// on both sides.
#include "fake_steam.h"
#include "fight/enemies/worker.h"
#include "link/core.h"
#include "game/table.h"

#include <algorithm>
#include <cassert>
#include <cstdio>
#include <cstring>
#include <functional>
#include <iterator>
#include <map>
#include <memory>
#include <new>
#include <set>
#include <string>
#include <utility>
#include <vector>

using namespace coop;

static_assert(kMaxBinary == pose::kMaxTable, "channel 1 carries a whole component table");

namespace {
struct World {
  Api api = make_api<0>();
  Link link{api, "v1.2-dev", [](const std::string &e) { events.push_back(e); }};
  uint64_t now = 1000;
  void tick(const std::string &request = "", uint64_t join = 0, uint64_t session = 0, uint64_t step = 50) {
    now += step;
    link.tick(now, request, join, session);
  }
  std::string status() const { return link.status(Counters{}); }
  void to(uint64_t at) { tick("", 0, 0, at - now); } // One pass at this time.
};

// Two players, A (client 0, us) and B (client 1, Kaanta), each with her own Steam and a sink for what her channel 1
// hands on. Their events are told apart by "A: " and "B: ".
std::vector<std::string> sink[2];
// "throw" stands for the pose path running out of memory; event_throws, for A's next log line doing so.
bool event_throws = false;
void take(int side, const uint8_t *data, size_t size) {
  std::string bytes(reinterpret_cast<const char *>(data), size);
  if (bytes == "throw")
    throw std::bad_alloc();
  sink[side].push_back(bytes);
}
// The lines take_fight() handed on, without their sender.
std::vector<std::string> lines_of(const std::vector<FightLine> &taken) {
  std::vector<std::string> out;
  for (const FightLine &l : taken)
    out.push_back(l.line);
  return out;
}
struct Two {
  Two() {
    sink[0].clear();
    sink[1].clear();
  }
  Api api[2] = {make_api<0>(), make_api<1>()};
  Link a{api[0], "v1.2-dev",
         [](const std::string &e) {
           if (std::exchange(event_throws, false))
             throw std::bad_alloc();
           events.push_back("A: " + e);
         },
         [](size_t, const uint8_t *d, size_t n) { take(0, d, n); }};
  Link b{api[1], "v1.2-dev", [](const std::string &e) { events.push_back("B: " + e); },
         [](size_t, const uint8_t *d, size_t n) { take(1, d, n); }};
  uint64_t now = 1000;
  void tick(Link &link, uint64_t step, const std::string &request = "") {
    now += step;
    link.tick(now, request, 0, 0);
  }
};
// Alternate passes 600 ms apart until both are linked, six rounds at most; whether they are.
bool settle(Two &t) {
  for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
    t.tick(t.a, 600);
    t.tick(t.b, 600);
  }
  return t.a.linked() && t.b.linked();
}
// A hosts with who_can_join=code in the real lobby 109775241346428561 (code CCS-CBMH); B, a stranger to A unless
// friends says otherwise, joins with the code typed loosely, and A's next pass sees her.
void code_session(Two &t, bool friends = false) {
  F.names[kMe] = "Me";
  F.next_lobby = kCodeLobby;
  if (!friends) {
    F.client[1].id = kStranger;
    F.client[0].friends.clear();
    F.client[1].friends.clear();
  }
  assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
  t.tick(t.a, 50, "host code");
  finish_all();
  t.tick(t.a, 50);
  t.tick(t.b, 50, "join ccs cbmh");
  finish_all();
  t.tick(t.b, 50);
  t.tick(t.a, 600);
}
// A Link's notices numbered above mark, oldest first; mark moves to the newest.
using Texts = std::vector<std::string>;
Texts fresh_notices(const Link &link, uint64_t &mark) {
  Texts out;
  const std::string s = link.status(Counters{});
  for (size_t at = 0; (at = s.find("\nnotice=", at)) != std::string::npos; ++at) {
    const size_t space = s.find(' ', at), end = s.find('\n', at + 1);
    const uint64_t n = std::stoull(s.substr(at + 8, space - at - 8));
    if (n > mark) {
      out.push_back(s.substr(space + 1, end - space - 1));
      mark = n;
    }
  }
  return out;
}
// JoinLobby calls made so far.
int joins() {
  int n = 0;
  for (auto &[id, c] : F.calls)
    n += c.id == kEnterId;
  return n;
}
// Kaanta hosts lobby L, of this protocol and build unless the tag says otherwise.
void her_lobby(uint64_t lobby, const std::string &tag = lobby_tag(kBuild)) {
  F.members[lobby] = {kFriend};
  F.owner[lobby] = kFriend;
  F.data[lobby][kLobbyKey] = tag;
}

// A host with a lobby and Kaanta inside, after both hellos and accepts: the common start of several tests. A fight line
// given arrives on channel 2 in the pass of her accept.
void linked_host(World &w, const std::string &fight_line = "") {
  assert(w.link.ready(L"SB.exe") == Link::Ready::now);
  w.tick("host");
  finish_all();
  w.tick();
  uint64_t lobby = w.link.lobby();
  F.members[lobby].push_back(kFriend);
  w.tick("", 0, 0, 600);
  F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
  F.inbox.push_back({kFriend, accept()});
  if (!fight_line.empty())
    inbox(0, kFightChannel).push_back({kFriend, fight_line});
  w.tick();
}
// A guest in Kaanta's lobby 7000, joined by id, after both hellos and accepts.
void linked_guest(World &w) {
  assert(w.link.ready(L"SB.exe") == Link::Ready::now);
  her_lobby(7000);
  w.tick("join 7000");
  finish_all();
  w.tick();
  F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
  F.inbox.push_back({kFriend, accept()});
  w.tick();
  assert(w.link.linked() && w.status().find("\nlink=guest lobby=7000\n") != std::string::npos && joins() == 1);
}
} // namespace

int main() {
  // Missing export: named, nothing else.
  {
    Api api{};
    std::string missing = load(api, [](const char *name) -> void * {
      return std::strcmp(name, "SteamAPI_ISteamMatchmaking_CreateLobby") ? reinterpret_cast<void *>(&dummy) : nullptr;
    });
    assert(missing == "SteamAPI_ISteamMatchmaking_CreateLobby");
  }
  // Steam's server time is optional: without it the load goes on, the clock stays the PC's.
  {
    Api api{};
    std::string missing = load(api, [](const char *name) -> void * {
      return std::strcmp(name, "SteamAPI_ISteamUtils_GetServerRealTime") ? reinterpret_cast<void *>(&dummy) : nullptr;
    });
    assert(missing.empty() && api.server_time == nullptr);
    missing = load(api, [](const char *) -> void * { return reinterpret_cast<void *>(&dummy); });
    assert(missing.empty() && api.server_time != nullptr);
  }

  // Not ready until the game started Steam; ready once; relay unknown until measured.
  reset();
  {
    World w;
    F.user_handle = 0;
    assert(w.link.ready(L"SB.exe") == Link::Ready::no);
    // No Steam call before Steam is ready.
    assert(w.status() == "mod=v1.2-dev proto=" + std::to_string(kProtocol) + " steam=waiting\n");
    F.user_handle = 1;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now && w.link.ready(L"SB.exe") == Link::Ready::yes);
    assert(
        saw("Steam ready: Me, app 3489700, game build 24463856, mod v1.2-dev, protocol " + std::to_string(kProtocol)));
    assert(w.status().find("relay=unknown") != std::string::npos);
    w.tick();
    assert(w.status().find("relay=100") != std::string::npos &&
           w.status().find("mod=v1.2-dev proto=" + std::to_string(kProtocol)) == 0);
    F.relay = 3; // Outside a lobby the relay is read every 5 s.
    w.tick("", 0, 0, 1000);
    assert(w.status().find("relay=100") != std::string::npos);
    w.tick("", 0, 0, 5000);
    assert(w.status().find("relay=3") != std::string::npos);
  }

  // Host (no invite dialog: the Online tab's friend picker invites), the dialog on invite; the full handshake; pings
  // and RTT; peer lines in the status.
  reset();
  {
    World w;
    linked_host(w);
    uint64_t lobby = w.link.lobby();
    assert(w.link.host() && F.invites == 0 && F.data[lobby][kLobbyKey] == lobby_tag(kBuild));
    assert(saw("hosting lobby 5000 (friends only)") && saw("Kaanta is in the lobby"));
    // Our hello on her arrival, sent again with our accept since hers had not come yet; one accept per hello of hers.
    assert(sent_to(kFriend, "SBC hello " + std::to_string(kProtocol) + " v1.2-dev 24463856") == 2 &&
           sent_to(kFriend, "SBC accept") == 1);
    assert(saw("hello from Kaanta (mod v1.2-dev)") && saw("Kaanta accepted our hello"));
    assert(sent_to(kFriend, "SBC" + std::to_string(kProtocol) + " ping 1 ") == 1);
    F.inbox.push_back({kFriend, pong(1, w.now - 30)});
    w.tick("", 0, 0, 30);
    w.tick("", 0, 0, 1000); // Session state and ping are read once a second.
    std::string s = w.status();
    assert(s.find("link=host lobby=5000") != std::string::npos);
    assert(s.find("peer=2002 name=Kaanta hello=1 accepted=1 compatible=1 lost=0") != std::string::npos);
    assert(s.find("rtt_ms=60") != std::string::npos && s.find("session=3 session_ping=42") != std::string::npos);
    // After the peer lines: her line, name last, then the notices, oldest first.
    std::string tail = "\nfriend=1 0 Kaanta\nnotice=1 Invite a friend from the Online tab.\n"
                       "notice=2 Kaanta joined.\n";
    assert(s.size() > tail.size() && s.compare(s.size() - tail.size(), tail.size(), tail) == 0);
    assert(s.find("peer=") < s.find("friend="));
    w.tick("host");
    assert(F.invites == 0 && saw("already hosting: invite from the Online tab") &&
           noticed(w.status(), "Invite a friend from the Online tab."));
    w.tick("invite"); // The bare invite: the overlay, the picker's fallback.
    assert(F.invites == 1);
    assert(F.released == 3 && F.inbox.empty());
  }

  // The friend picker: online friends only, name last; invite <SteamID> to our lobby; friends stop.
  reset();
  { World w; linked_host(w);
    F.friend_lobby[9001] = 0; F.friend_lobby[9002] = 0; F.friend_lobby[9003] = 0;
    F.names[9001] = "Ann"; F.names[9003] = "Bea B"; F.states = {{9001, 1}, {9002, 0}, {9003, 3}};
    w.tick("friends");
    const std::string s = w.status();
    assert(s.find("pals=2\npal=9001 1 Ann\npal=9003 3 Bea B\n") != std::string::npos);
    const int dialogs = F.invites;
    w.tick("invite 9001");
    assert(F.invited.size() == 1 && F.invited[0].first == w.link.lobby() && F.invited[0].second == 9001 &&
           saw("invite sent to 9001") && F.invites == dialogs); // No overlay dialog for a picked friend.
    F.invite_ok = false; w.tick("invite 9003");
    assert(saw("Steam refused the invite to 9003"));
    w.tick("friends stop"); assert(w.status().find("pals=") == std::string::npos);
    // No friends request for 15 s (Lua asks again each 5 s while its picker is open): the list stops by itself.
    w.tick("friends"); w.tick("", 0, 0, 14000); assert(w.status().find("pals=2\n") != std::string::npos);
    w.tick("friends"); w.tick("", 0, 0, 14900); assert(w.status().find("pals=2\n") != std::string::npos);
    w.tick("", 0, 0, 100); // 15 s after the last friends.
    assert(w.status().find("pals=") == std::string::npos && saw("friend list stopped: no friends request for 15 s"));
  }
  reset();
  { World w; w.tick("invite 9001"); assert(F.invited.empty() && saw("not in a lobby: use coop host first")); }

  // A peer on another protocol or game build gets a typed reject. The host refuses her for this lobby and goes on
  // hosting for the others; a guest leaves the host who runs another version.
  struct Theirs {
    uint64_t protocol;
    std::string mod;
    uint64_t build;
  };
  // Protocol 6 is v0.1.1's, 7 v0.2.0's, 10 stage 2's (no SBE, no show lines). A channel-2 line from such a member
  // never gets through, nor can we send her one.
  static_assert(kProtocol > 10, "6 is v0.1.1's protocol, 7 v0.2.0's, 10 stage 2's: older ones");
  for (const Theirs &t : {Theirs{1, "old", kBuild}, Theirs{6, "v0.1.1", kBuild}, Theirs{7, "v0.2.0", kBuild},
                          Theirs{10, "v0.4.0", kBuild}, Theirs{kProtocol + 1, "new", kBuild},
                          Theirs{kProtocol, "v", 123}}) {
    std::string their = hello(t.protocol, t.mod, t.build);
    reset();
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    inbox(0, kFightChannel).push_back({kFriend, fight_tag() + " on"});
    w.tick();
    assert(saw("dropped fight data from Kaanta: before the handshake"));
    assert(!w.link.send_fight(fight_tag() + " on", true));
    F.inbox.push_back({kFriend, their});
    w.tick();
    const std::string why = "protocol " + std::to_string(t.protocol) + " build " + std::to_string(t.build) + " (mod " +
                            t.mod + "), mine protocol " + std::to_string(kProtocol) + " build 24463856 (mod v1.2-dev)";
    assert(sent_to(kFriend, "SBC reject " + why) == 1 && saw("refused Kaanta (2002): " + why));
    assert(w.link.take_fight().empty() && F.released == 2);
    assert(w.link.lobby() == 5000 && F.left.empty() && w.link.peers().empty());
    assert(noticed(w.status(), "Kaanta runs another version and was refused."));
    assert(!noticed(w.status(), "Left the session.")); // Only a leave the player asked for says so.
    reset();
    World g;
    assert(g.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    g.tick("join 7000");
    finish_all();
    g.tick();
    F.inbox.push_back({kFriend, their});
    g.tick();
    assert(sent_to(kFriend, "SBC reject " + why) == 1 && saw("rejected Kaanta: " + why));
    assert(saw("left lobby 7000: incompatible player") && g.link.lobby() == 0 && F.left.size() == 1);
    assert(noticed(g.status(), "Version mismatch with Kaanta: " + why + "."));
  }
  // A reject from the host: we leave with its reason. One from a guest says why and keeps our lobby: she leaves.
  reset();
  {
    World w;
    linked_guest(w);
    F.inbox.push_back({kFriend, reject("protocol 3 build 1, mine protocol 9 build 1 (mod x)")});
    F.inbox.push_back({kFriend, ping(9, 9)}); // Still released after we left mid-batch.
    w.tick();
    assert(saw("Kaanta rejected us: protocol 3 build 1") && saw("left lobby 7000: rejected by Kaanta"));
    assert(w.link.lobby() == 0 && F.inbox.empty() && F.released == 4);
    assert(noticed(w.status(), "Kaanta refused the link: protocol 3 build 1, mine protocol 9 build 1 (mod x)"));
  }
  reset();
  {
    World w;
    linked_host(w);
    F.inbox.push_back({kFriend, reject("protocol 3 build 1, mine protocol 9 build 1 (mod x)")});
    w.tick();
    assert(saw("Kaanta rejected us: protocol 3 build 1") && w.link.lobby() == 5000 && F.left.empty());
    assert(noticed(w.status(), "Kaanta refused the link: protocol 3 build 1, mine protocol 9 build 1 (mod x)"));
  }

  // A v0.1.1 (6), v0.2.0 (7), chat-only (8) or stage 2 build (10) friend's lobby carries her protocol in its tag: we
  // leave it before greeting her, and say why with both protocols, never silently (her hello's reject, above, is the
  // backstop). Her older version joining ours does the same on her side: the same code with her protocol.
  for (const char *theirs : {"6", "7", "8", "10"}) {
    reset();
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000, std::string(theirs) + ":24463856");
    w.tick("join 7000");
    finish_all();
    w.tick();
    assert(saw("lobby 7000 runs protocol " + std::string(theirs) + ", build 24463856, this game runs protocol " +
               std::to_string(kProtocol)));
    assert(saw("left lobby 7000: incompatible lobby") && w.link.lobby() == 0 && F.sent.empty());
    assert(noticed(w.status(), "Version mismatch: that game runs protocol " + std::string(theirs) +
                                   ", build 24463856; yours runs protocol " + std::to_string(kProtocol) +
                                   ", build 24463856."));
  }

  // More members than an online session holds (a lobby made elsewhere): we leave before greeting anyone.
  static_assert(kMaxMembers == 4, "the notices below name 4");
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    for (uint64_t id : {kFriend, kOther, kPlayer[2], kPlayer[3]})
      F.members[5000].push_back(id);
    w.tick("", 0, 0, 600);
    assert(saw("left lobby 5000: more than 4 players in it") && F.sent.empty());
    assert(noticed(w.status(), "Left: the lobby has more than 4 players."));
  }

  // Guest: join by id; the host leaving ends the session (D1), even though Steam hands the lobby over.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    F.members[7000] = {kFriend};
    F.owner[7000] = kFriend;
    F.data[7000][kLobbyKey] = lobby_tag(kBuild);
    w.tick("join 7000");
    assert(w.status().find("pending=1") != std::string::npos);
    finish_all();
    w.tick();
    assert(saw("joined lobby 7000 hosted by Kaanta") && !w.link.host() && w.link.lobby() == 7000);
    assert(noticed(w.status(), "Joined Kaanta's game.") && !noticed(w.status(), "Kaanta joined.")); // Host only.
    // Host asked as a guest: refused, nothing created, the session goes on.
    size_t calls = F.calls.size();
    w.tick("host");
    assert(F.calls.size() == calls && w.link.lobby() == 7000 && !w.link.host() && F.left.empty());
    assert(saw("already a guest of Kaanta: host ignored") &&
           noticed(w.status(), "You are in Kaanta's game: leave it first."));
    F.members[7000] = {kMe};
    F.owner[7000] = kMe;
    w.tick("", 0, 0, 600);
    assert(saw("left lobby 7000: host left, session ended") && w.link.lobby() == 0);
    assert(noticed(w.status(), "Session ended: Kaanta left.") && !noticed(w.status(), "Kaanta left."));
    // At once: no rejoin, then or later.
    w.tick("", 0, 0, 70000);
    assert(joins() == 1 && !saw("rejoin") && w.status().find("rejoin=") == std::string::npos);
  }

  // Guest dropped from her lobby (a network cut): we leave it and try again at +2, +12 and +42 s. Two tries fail, the
  // third gets back in with the same host: a new hello, and linked again.
  reset();
  {
    World w;
    linked_guest(w);
    assert(sent_to(kFriend, "SBC hello ") == 2);
    F.members[7000] = {kFriend};
    w.tick();
    uint64_t lost = w.now;
    assert(saw("lost the host's lobby 7000: rejoining within 60 s") &&
           saw("left lobby 7000: lost the host's lobby, rejoining"));
    assert(w.status().find("\nlink=none lobby=0 rejoin=0/3\n") != std::string::npos && !w.link.linked());
    assert(noticed(w.status(), "Lost Kaanta's game: rejoining.") &&
           !noticed(w.status(), "Session ended: Kaanta left."));
    F.join_response = 5;
    w.to(lost + 1999);
    assert(joins() == 1);
    w.to(lost + 2000);
    assert(joins() == 2 && saw("joining lobby 7000 (rejoin, try 1/3)"));
    assert(w.status().find("\nlink=none lobby=0 pending=1 rejoin=1/3\n") != std::string::npos);
    finish_all();
    w.tick();
    assert(saw("rejoin of lobby 7000 failed (response 5), next try in 10 s"));
    assert(!noticed(w.status(), join_refusal(5)));
    w.to(lost + 11999);
    assert(joins() == 2);
    w.to(lost + 12000);
    finish_all();
    w.tick();
    assert(joins() == 3 && saw("joining lobby 7000 (rejoin, try 2/3)") &&
           saw("rejoin of lobby 7000 failed (response 5), next try in 30 s"));
    F.join_response = 1;
    w.to(lost + 41999);
    assert(joins() == 3);
    w.to(lost + 42000);
    finish_all();
    w.tick();
    assert(joins() == 4 && saw("joining lobby 7000 (rejoin, try 3/3)") &&
           count("joined lobby 7000 hosted by Kaanta") == 2);
    assert(noticed(w.status(), "Rejoined Kaanta's game.") &&
           w.status().find("\nlink=guest lobby=7000\n") != std::string::npos);
    assert(sent_to(kFriend, "SBC hello ") == 3);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(w.link.linked() && w.status().find("\nfriend=1 0 Kaanta\n") != std::string::npos);
    w.to(lost + 70000);
    assert(joins() == 4 && w.link.lobby() == 7000 && !saw("rejoin given up"));
  }
  // Her lobby empty (she quit): one try, the game no longer exists, the session ends.
  reset();
  {
    World w;
    linked_guest(w);
    F.members[7000].clear();
    w.tick();
    uint64_t lost = w.now;
    w.to(lost + 2000);
    finish_all();
    w.tick();
    assert(joins() == 2 && saw("rejoin given up: lobby 7000 is gone"));
    assert(noticed(w.status(), "Session ended: Kaanta's game is gone.") &&
           !noticed(w.status(), "Could not join: that game no longer exists."));
    w.to(lost + 70000);
    assert(joins() == 2 && w.link.lobby() == 0 && w.status().find("rejoin=") == std::string::npos);
  }
  // Back in her lobby, but someone else owns it: she left, so the session ends (D1), with no further try.
  reset();
  {
    World w;
    linked_guest(w);
    F.members[7000] = {kFriend};
    w.tick();
    uint64_t lost = w.now;
    F.members[7000] = {kOther};
    F.owner[7000] = kOther;
    w.to(lost + 2000);
    finish_all();
    w.tick();
    assert(saw("rejoin given up: Kaanta no longer hosts lobby 7000") &&
           saw("left lobby 7000: host left, session ended"));
    assert(noticed(w.status(), "Session ended: Kaanta left.") && !noticed(w.status(), "Rejoined Kaanta's game."));
    assert(w.link.lobby() == 0 && F.members[7000] == std::vector<uint64_t>{kOther} && count("joined lobby") == 1);
    w.to(lost + 70000);
    assert(joins() == 2 && w.status().find("rejoin=") == std::string::npos);
  }
  // Three failed tries: given up after the third, before +60 s, and no fourth.
  reset();
  {
    World w;
    linked_guest(w);
    F.members[7000] = {kFriend};
    w.tick();
    uint64_t lost = w.now;
    F.join_response = 4;
    for (uint64_t at : kRejoinAt) {
      w.to(lost + at);
      finish_all();
      w.tick();
    }
    assert(joins() == 4 && saw("rejoin given up: 3 tries failed") && w.now < lost + kRejoinMs);
    assert(noticed(w.status(), "Session ended: could not rejoin Kaanta's game.") &&
           w.status().find("rejoin=") == std::string::npos);
    w.to(lost + 70000);
    assert(joins() == 4 && !saw("60 s are over"));
  }
  // Past +60 s, a try never starts late (here the worker was stalled): given up.
  reset();
  {
    World w;
    linked_guest(w);
    F.members[7000] = {kFriend};
    w.tick();
    w.to(w.now + kRejoinMs);
    assert(joins() == 1 && saw("rejoin given up: 60 s are over"));
    assert(noticed(w.status(), "Session ended: could not rejoin Kaanta's game.") &&
           w.status().find("rejoin=") == std::string::npos);
  }
  // The player's own choice while it waits cancels the rejoin: leave, host, join, or a new invite (callback 333).
  for (std::string asked : {"leave", "host", "join 7100", "333"}) {
    reset();
    World w;
    linked_guest(w);
    w.link.world(true);
    her_lobby(7100);
    F.members[7000] = {kFriend};
    w.tick();
    uint64_t lost = w.now;
    if (asked == "333")
      w.tick("", 7100);
    else
      w.tick(asked);
    std::string word = asked.substr(0, asked.find(' '));
    assert(saw("rejoin of lobby 7000 cancelled (" + (asked == "333" ? "a new invite" : word + " asked") + ")"));
    assert(w.status().find("rejoin=") == std::string::npos);
    w.to(lost + 70000);
    assert(!saw("rejoin, try") && !saw("rejoin given up") && joins() == (asked == "leave" || asked == "host" ? 1 : 2));
    assert(asked != "333" || saw("joining lobby 7100 (invite accepted)"));
    assert(word != "join" || saw("joining lobby 7100 (console)"));
    assert(asked != "host" || saw("creating a friends-only lobby"));
  }
  // An invite held on the title screen, then the loss: once a world loads, the held invite's release cancels the
  // rejoin too, so leaving that lobby later never takes her back to the old one.
  reset();
  {
    World w;
    linked_guest(w);
    her_lobby(7100);
    w.tick("", 7100);
    F.members[7000] = {kFriend};
    w.tick();
    assert(saw("lost the host's lobby 7000") && w.status().find(" held=7100 rejoin=0/3\n") != std::string::npos);
    w.link.world(true);
    w.tick();
    assert(saw("rejoin of lobby 7000 cancelled (a new invite)") && saw("releasing the held invite to lobby 7100"));
    assert(w.status().find("\nlink=none lobby=0 pending=1\n") != std::string::npos && joins() == 2);
  }
  // Host or join pressed while a try's call is pending is ignored as busy and leaves the rejoin armed: that try fails,
  // and the next still runs at +12 s.
  for (const char *asked : {"host", "join 7100"}) {
    reset();
    World w;
    linked_guest(w);
    w.link.world(true);
    her_lobby(7100);
    F.members[7000] = {kFriend};
    w.tick();
    uint64_t lost = w.now;
    F.join_response = 5;
    w.to(lost + 2000);
    w.tick(asked);
    assert(saw("busy: a lobby call is still pending") && !saw("cancelled"));
    finish_all();
    w.tick();
    assert(saw("rejoin of lobby 7000 failed (response 5), next try in 10 s") &&
           !noticed(w.status(), join_refusal(5)));
    w.to(lost + 12000);
    assert(joins() == 3 && saw("joining lobby 7000 (rejoin, try 2/3)"));
  }
  // A reject either way ends a guest's session for good: no rejoin.
  for (bool theirs : {true, false}) {
    reset();
    World w;
    linked_guest(w);
    F.inbox.push_back({kFriend, theirs ? reject("protocol 3 build 1, mine protocol 9 build 1 (mod x)")
                                       : hello(kProtocol + 1, "new", kBuild)});
    w.tick();
    assert(w.link.lobby() == 0 &&
           saw(theirs ? "left lobby 7000: rejected by Kaanta" : "left lobby 7000: incompatible player"));
    w.tick("", 0, 0, 70000);
    assert(joins() == 1 && !saw("rejoin") && w.status().find("rejoin=") == std::string::npos);
  }
  // Her messages stop for 10 s with the lobby unchanged: lost, then back, still her guest; never a rejoin.
  reset();
  {
    World w;
    linked_guest(w);
    w.tick("", 0, 0, 10000);
    assert(saw("Kaanta silent for 10 s: lost") && noticed(w.status(), "Kaanta: connection lost."));
    F.inbox.push_back({kFriend, ping(5, 5)});
    w.tick();
    assert(saw("Kaanta is back") && w.status().find("\nlink=guest lobby=7000\n") != std::string::npos);
    assert(joins() == 1 && !saw("rejoin"));
  }

  // An invite accepted on the title screen (callback 333, no world) is held: no join, held= on the link line, the
  // notice. Once a world loads, exactly one join. The lobby is from another protocol: refused with both versions.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000, "1:24463856");
    w.tick("", 7000); // Through the invite callback.
    assert(joins() == 0 && saw("invite to lobby 7000 held until a world loads (invite accepted)"));
    assert(w.status().find("\nlink=none lobby=0 held=7000\n") != std::string::npos);
    assert(noticed(w.status(), "Invite held: joining once your save has loaded."));
    w.tick();
    assert(joins() == 0);
    w.link.world(true);
    w.tick();
    assert(joins() == 1 && saw("releasing the held invite to lobby 7000") &&
           saw("joining lobby 7000 (invite accepted)"));
    assert(w.status().find("held=") == std::string::npos);
    w.tick();
    assert(joins() == 1);
    finish_all();
    w.tick();
    assert(saw("lobby 7000 runs protocol 1, build 24463856, this game runs protocol " + std::to_string(kProtocol) +
               ", build 24463856"));
    assert(saw("left lobby 7000: incompatible lobby"));
    assert(noticed(w.status(), "Version mismatch: that game runs protocol 1, build 24463856; yours runs protocol " +
                                   std::to_string(kProtocol) + ", build 24463856."));
  }

  // A join Steam answers with a failure: the reason by response (each EChatRoomEnterResponse Steamworks documents; its
  // number for any other) and no lobby.
  for (auto [response, text] : {
           std::pair<uint32_t, std::string>{2, "Could not join: that game no longer exists."},
           {3, "Could not join: that game is closed (a private session, or a match that started)."},
           {4, "Could not join: that game is full."},
           {5, "Could not join: Steam had an unexpected error. Try again."},
           {6, "Could not join: Steam has banned you from that game's lobby."},
           {7, "Could not join: your Steam account is limited. Spending 5 USD on Steam lifts the limit."},
           {8, "Could not join: that Steam group is locked or disabled."},
           {9, "Could not join: your Steam account has a community ban."},
           {10, "Could not join: a player in that game has blocked you on Steam."},
           {11, "Could not join: you have blocked a player in that game on Steam."},
           {12, "Could not join: Steam response 12."},
           {15, "Could not join: too many tries in a short time. Wait a moment and try again."},
           {16, "Could not join: Steam response 16."}}) {
    reset();
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    F.members[7000] = {kFriend};
    F.owner[7000] = kFriend;
    F.join_response = response;
    w.tick("join 7000");
    finish_all();
    w.tick();
    assert(saw("joining lobby 7000 failed (response " + std::to_string(response) + ")") && w.link.lobby() == 0);
    assert(noticed(w.status(), text) && F.members[7000] == std::vector<uint64_t>{kFriend});
  }
  // Leave while the join is pending: the joined lobby is left at once, and the player hears it.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    F.members[7000] = {kFriend};
    F.owner[7000] = kFriend;
    F.data[7000][kLobbyKey] = lobby_tag(kBuild);
    w.tick("join 7000");
    w.tick("leave");
    finish_all();
    w.tick();
    assert(saw("left lobby 7000: leave asked while joining") && w.link.lobby() == 0);
    assert(noticed(w.status(), "Left the session.") && !noticed(w.status(), "Joined Kaanta's game."));
  }

  // Launched by Steam with +connect_lobby: held the same way until a world loads, then joined.
  reset();
  {
    World w;
    her_lobby(7100);
    assert(w.link.ready(L"SB.exe -DistributionPlatform=Steam +connect_lobby 7100") == Link::Ready::now);
    assert(joins() == 0 && saw("invite to lobby 7100 held until a world loads (launched by an invite)"));
    assert(w.status().find("\nlink=none lobby=0 held=7100\n") != std::string::npos &&
           noticed(w.status(), "Invite held: joining once your save has loaded."));
    w.link.world(true);
    w.tick();
    assert(joins() == 1 && saw("joining lobby 7100 (launched by an invite)"));
    finish_all();
    w.tick();
    assert(w.link.lobby() == 7100 && saw("joined lobby 7100 hosted by Kaanta"));
  }
  // A newer invite replaces the held one: only the newest is joined.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    her_lobby(7100);
    w.tick("", 7000);
    w.tick("", 7100);
    assert(saw("newer invite to lobby 7100 replaces the one held for lobby 7000"));
    assert(w.status().find(" held=7100\n") != std::string::npos);
    w.link.world(true);
    w.tick();
    assert(joins() == 1 && saw("joining lobby 7100 (invite accepted)") && !saw("joining lobby 7000"));
  }
  // A newer invite in the pass where the world loads is joined at once and drops the held one, whose release would
  // otherwise leave it for the older lobby.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    her_lobby(7100);
    w.tick("", 7000);
    w.link.world(true);
    w.tick("", 7100);
    for (int i = 0; i < 2; ++i) {
      finish_all();
      w.tick();
    }
    assert(w.link.lobby() == 7100 && joins() == 1 && !saw("joining lobby 7000"));
  }
  // The player's own choice drops a held invite: leave (with its notice), host, and a console join, which is never held
  // itself, even with no world.
  for (const char *asked : {"leave", "host", "join 7100"}) {
    reset();
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    her_lobby(7100);
    w.tick("", 7000);
    w.tick(asked);
    std::string word = std::string(asked).substr(0, std::string(asked).find(' '));
    assert(saw("held invite to lobby 7000 dropped (" + word + " asked)"));
    assert(w.status().find("held=") == std::string::npos);
    if (word == "leave")
      assert(noticed(w.status(), "Held invite dropped.") && !noticed(w.status(), "Not in a session."));
    if (word == "join")
      assert(joins() == 1 && saw("joining lobby 7100 (console)"));
    finish_all();
    w.link.world(true);
    w.tick();
    w.tick();
    assert(!saw("releasing the held invite") && !saw("joining lobby 7000") && joins() == (word == "join" ? 1 : 0));
  }
  // With a world loaded, an invite joins at once; the world going away mid-session never leaves the lobby.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    w.link.world(true);
    w.tick("", 7000);
    assert(joins() == 1 && saw("joining lobby 7000 (invite accepted)") && !saw("held"));
    finish_all();
    w.tick();
    w.link.world(false); // To the title screen, and a save loaded again.
    for (int i = 0; i < 4; ++i)
      w.tick("", 0, 0, 600);
    assert(w.status().find("\nlink=guest lobby=7000\n") != std::string::npos && F.left.empty());
  }
  // An invite while a lobby is being created waits for the call's result, then is joined.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    w.link.world(true);
    w.tick("host");
    w.tick("", 7000);
    assert(saw("invite to lobby 7000 held until the pending lobby call ends (invite accepted)") && !saw("busy"));
    assert(w.status().find(" pending=1 held=7000\n") != std::string::npos);
    w.tick();
    assert(joins() == 0);
    finish_all();
    w.tick();
    assert(saw("hosting lobby 5000") && joins() == 1 && saw("left lobby 5000: joining another lobby"));
    assert(saw("joining lobby 7000 (invite accepted)") && w.status().find("held=") == std::string::npos);
  }
  // Friend scan with and without a friend in a lobby.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("join");
    assert(saw("no friend is in a Stellar Blade lobby"));
    F.friend_lobby[kFriend] = 7200;
    w.tick("join");
    assert(saw("joining lobby 7200 (friend Kaanta)"));
  }

  // Leave while the lobby is being created: it is left at once, no invite dialog.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    w.tick("leave");
    assert(saw("leave queued: a lobby call is pending"));
    finish_all();
    w.tick();
    assert(saw("left lobby 5000: leave asked while it was being created") && F.invites == 0 && w.link.lobby() == 0);
    assert(noticed(w.status(), "Left the session.") && !noticed(w.status(), "Hosting: invite a friend from the Steam "
                                                                             "overlay (Shift+Tab)."));
    F.refuse_create = true;
    w.tick("host");
    assert(saw("Steam refused to create a lobby") && w.status().find("pending=1") == std::string::npos);
    assert(noticed(w.status(), "Could not host: Steam refused."));
    F.refuse_create = false;
    w.tick("host");
    Call &c = F.calls.at(F.next_call - 1);
    store(c, LobbyCreated{2, 0}); // k_EResultFail
    c.on_done = nullptr;
    finish_all();
    w.tick();
    assert(saw("lobby creation failed (result 2)") && noticed(w.status(), "Could not host: Steam result 2."));
    assert(F.lobby_type == kFriendsOnly);
    // The older who_can_join=private reads as invitation: an invisible lobby, joined with its code or an invite; asked
    // again while hosting, the dialog.
    w.tick("host private");
    assert(F.lobby_type == kInvisible && saw("creating an invisible lobby (joined with its code or an invite)"));
    finish_all();
    w.tick();
    int invites = F.invites;
    w.tick("host private");
    assert(saw("already hosting: invite from the Online tab") && F.invites == invites);
  }

  // The notices: the last 8 kept, numbered for the run, oldest first; none writes an event of its own.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    for (int i = 0; i < 10; ++i)
      w.tick("leave");
    std::string s = w.status(), last;
    for (int n = 3; n <= 10; ++n)
      last += "notice=" + std::to_string(n) + " Not in a session.\n";
    assert(count("not in a lobby") == 10 && count("Not in a session.") == 0);
    assert(s.size() > last.size() && s.compare(s.size() - last.size(), last.size(), last) == 0);
    assert(s.find("notice=") == s.size() - last.size() && s.find("friend=") == std::string::npos);
  }

  // A silent peer is lost after 10 s and back on its next message; a failed first session is greeted again.
  reset();
  {
    World w;
    linked_host(w);
    assert(w.status().find("\nfriend=1 0 Kaanta\n") != std::string::npos);
    w.tick("", 0, 0, 10000);
    assert(saw("Kaanta silent for 10 s: lost") && w.status().find("lost=1") != std::string::npos);
    assert(w.status().find("\nfriend=1 1 Kaanta\n") != std::string::npos &&
           noticed(w.status(), "Kaanta: connection lost."));
    F.inbox.push_back({kFriend, ping(5, 5)});
    w.tick();
    assert(saw("Kaanta is back") && sent_to(kFriend, "SBC" + std::to_string(kProtocol) + " pong 5 5") == 1);
    assert(w.status().find("\nfriend=1 0 Kaanta\n") != std::string::npos && noticed(w.status(), "Kaanta is back."));
  }
  // A name with a space: last on her line, whole, so Lua's (.*) takes it all.
  reset();
  {
    World w;
    F.names[kFriend] = "Ka anta";
    linked_host(w);
    std::string s = w.status();
    assert(s.find("\nfriend=1 0 Ka anta\nnotice=1 ") != std::string::npos && noticed(s, "Ka anta joined."));
  }
  // Her hello alone does not make her linked: only her accept of ours does.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    w.tick();
    assert(w.status().find("\nfriend=0 0 Kaanta\n") != std::string::npos);
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(w.status().find("\nfriend=1 0 Kaanta\n") != std::string::npos);
  }
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    F.session_state = 5; // Problem detected locally, before any hello came back.
    w.tick("", 0, 0, 600);
    w.tick("", 0, 0, 1000);
    w.tick("", 0, 0, 600);
    assert(sent_to(kFriend, "SBC hello ") == 2);
  }

  // Race at T1: she joins, her session request and her hello arrive in the same pass. Her peer exists before receive()
  // reads her hello, so the handshake completes on both sides and pings start.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    w.tick("", 0, kFriend);
    assert(F.accepted.size() == 1 && saw("hello from Kaanta") && sent_to(kFriend, "SBC accept") == 1);
    assert(!saw("ignored messages from 2002"));
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(sent_to(kFriend, "SBC" + std::to_string(kProtocol) + " ping 1 ") == 1);
    // A second session after a broken one: her new hello is answered again, so she can finish too.
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    w.tick();
    assert(sent_to(kFriend, "SBC accept") == 2 && sent_to(kFriend, "SBC hello ") == 2);
    // The same 10 s after our last hello: she may have rejoined unseen and lost ours, so it goes again, once.
    w.tick("", 0, 0, 10000);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    w.tick();
    assert(sent_to(kFriend, "SBC accept") == 4 && sent_to(kFriend, "SBC hello ") == 3);
  }

  // Strangers: messages ignored and logged once per sender; session requests accepted only for live members.
  reset();
  {
    World w;
    linked_host(w);
    for (int i = 0; i < 5; ++i)
      F.inbox.push_back({kStranger, "junk"});
    w.tick();
    int logged = 0;
    for (auto &e : events)
      logged += e.find("ignored messages from 9009") != std::string::npos;
    assert(logged == 1);
    w.tick("", 0, kStranger);
    w.tick("", 0, kStranger);
    w.tick("", 0, kFriend);
    assert(F.accepted.size() == 1 && F.accepted[0] == kFriend && saw("accepted a session from Kaanta"));
    for (auto id : F.closed)
      assert(id != kStranger); // Never closed because of a stranger.
    F.inbox.push_back({kFriend, "SBC" + std::to_string(kProtocol) + " nonsense"});
    F.inbox.push_back({kFriend, "SBC" + std::to_string(kProtocol) + " nonsense"});
    w.tick();
    assert(w.status().find("invalid=2") != std::string::npos);
  }

  // Two Links: A hosts, B joins by id. Channel 1 hands on only a handshaken member's bytes, within the size bound and
  // the rate limit; the 60 s line counts both ways; a leave unlinks both.
  reset();
  {
    Two t;
    F.names[kMe] = "Me"; // So B can name A.
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    // a. Alternate passes 600 ms apart: both pass the handshake.
    t.tick(t.a, 600);
    t.tick(t.b, 600);
    // b. Her hello reaches A a pass before her accept: A is compatible, not accepted. Her bytes are dropped, A is not
    // linked and sends her nothing on channel 1.
    auto early = std::find(inbox(0, kChannel).begin(), inbox(0, kChannel).end(), Inbox::value_type{kFriend, accept()});
    assert(early != inbox(0, kChannel).end());
    inbox(0, kChannel).erase(early);
    inbox(0, kPoseChannel).push_back({kFriend, "SBT early"});
    int by_hand = 0; // Pushed by hand, less erased: the early message in, her accept out.
    t.tick(t.a, 600);
    size_t sends = F.sent.size();
    send_binary(t.a, "SBT early", true);
    assert(t.a.peers()[0].compatible && !t.a.linked() && F.sent.size() == sends);
    assert(saw("A: dropped pose data from Kaanta: before the handshake") && sink[0].empty());
    int rounds = 0; // Her next accept answers A's next hello.
    while (!(t.a.linked() && t.b.linked()) && rounds < 6) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
      ++rounds;
    }
    assert(t.a.linked() && t.b.linked() && saw("B: joined lobby 5000 hosted by Me"));
    assert(noticed(t.a.status(Counters{}), "Kaanta joined.") && noticed(t.b.status(Counters{}), "Joined Me's game."));
    assert(!noticed(t.b.status(Counters{}), "Me joined."));

    // c. A table at the size bound (reliable) and 20 poses (unreliable) each way: the same bytes in the same order,
    // over two passes (a batch is 16), on channel 1 only.
    std::vector<std::string> sent[2];
    for (int side = 0; side < 2; ++side) {
      sent[side].push_back("SBT " + std::string(kMaxBinary - 4, side ? 'b' : 'a')); // Its real start, for sent_to.
      for (int i = 0; i < 20; ++i)
        sent[side].push_back(std::string(side ? 7494 : 4704, static_cast<char>('0' + i)));
      for (size_t i = 0; i < sent[side].size(); ++i)
        send_binary(side ? t.b : t.a, sent[side][i], i == 0);
    }
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    assert(sink[0].size() == 16 && sink[1].size() == 16);
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    assert(sink[0] == sent[1] && sink[1] == sent[0]);
    int reliable = 0, unreliable = 0;
    for (auto &s : F.sent)
      if (s.channel == kPoseChannel) {
        reliable += s.flags == 40;
        unreliable += s.flags == 33;
      }
    assert(reliable == 2 && unreliable == 40 && sent_to(kFriend, "SBT") == 0 && sent_to(kMe, "SBT") == 0);

    // g. The 60 s line, on each side.
    t.tick(t.a, 60000);
    t.tick(t.b, 0);
    assert(saw("A: Kaanta, last 60 s: in 21 (3.5 KB/s), out 21 (2.6 KB/s), 1 dropped, 0 failed (last result 1); rtt "
               "avg 601 max 601 ms, 2 pings 1 pongs; quality 0.75/0.50, send rate 262144 B/s, pending 4096 B, queue "
               "25.0 ms"));
    assert(saw("B: Me, last 60 s: in 21 (2.6 KB/s), out 21 (3.5 KB/s), 0 dropped, 0 failed (last result 1); rtt avg "));

    // e. 250 messages of 100 B over 16 passes 1 ms apart, two poses then an SBE (game/pilot.h) in turn: 240 pass (her
    // 60 poses and 30 SBE a second with their table, 2.6 times over), handed on as they are, in order; the rest are
    // over the rate limit, whatever their kind. A new second lets them through again.
    sink[0].clear();
    std::vector<std::string> mixed;
    for (int i = 0; i < 250; ++i) {
      mixed.push_back(i % 3 == 2 ? "SBE" + std::string(97, char('a' + i % 26)) : std::string(100, 'p'));
      send_binary(t.b, mixed.back(), false);
    }
    for (int i = 0; i < 16; ++i)
      t.tick(t.a, 1);
    assert(sink[0] == std::vector<std::string>(mixed.begin(), mixed.begin() + 240));
    assert(saw("A: dropped pose data from Kaanta: over the rate limit"));
    send_binary(t.b, std::string(100, 'q'), false);
    t.tick(t.a, 1000);
    assert(sink[0].size() == 241 && sink[0].back() == std::string(100, 'q'));
    // 17 messages at the size bound in a new second: 16 make 1 MiB and pass, the 17th is over the rate limit.
    for (int i = 0; i < 17; ++i)
      send_binary(t.b, std::string(kMaxBinary, 'm'), false);
    t.tick(t.a, 1000);
    t.tick(t.a, 1);
    assert(sink[0].size() == 257);
    // A send Steam refuses is a failure with its EResult, never counted as out.
    F.send_result = 25;
    send_binary(t.a, "SBT refused", false);
    F.send_result = 1;
    t.tick(t.a, 60000);
    assert(saw("A: Kaanta, last 60 s: in 257 (17.5 KB/s), out 0 (0.0 KB/s), 11 dropped, 1 failed (last result 25)"));

    // d. Past the bound, or empty: a bad size, logged once a 60 s line. A throw in the pose path is a drop too, and
    // its message is still released (i).
    send_binary(t.b, std::string(kMaxBinary + 1, 'x'), true);
    send_binary(t.b, "", true);
    send_binary(t.b, "throw", true);
    t.tick(t.a, 1);
    assert(saw("A: dropped pose data from Kaanta: bad size") && sink[0].size() == 257);
    assert(t.a.peers()[0].dropped == 3 && count("A: dropped pose data from Kaanta") == 3);

    // f. A stranger on channel 1: ignored, logged once. A log line out of memory is lost, never the release of the
    // batch's other messages (i).
    inbox(0, kPoseChannel).push_back({kOther, "junk"});
    inbox(0, kPoseChannel).push_back({kStranger, "junk"});
    inbox(0, kPoseChannel).push_back({kStranger, "junk"});
    by_hand += 3;
    event_throws = true;
    t.tick(t.a, 1);
    assert(count("A: ignored pose data from 9009: not in our lobby") == 1 && !saw("from 3003"));
    assert(sink[0].size() == 257);

    // i. Every message pushed is released, once both read what is left.
    auto all_read = [] {
      return F.inbox.empty() && inbox(0, kPoseChannel).empty() && inbox(1, kChannel).empty() &&
             inbox(1, kPoseChannel).empty();
    };
    for (int i = 0; i < 10 && !all_read(); ++i) {
      t.tick(t.a, 1);
      t.tick(t.b, 1);
    }
    assert(all_read() && F.released == static_cast<int>(F.sent.size()) + by_hand);

    // h. She leaves: neither is linked any more, and a late message of hers is a stranger's.
    t.tick(t.b, 1, "leave");
    t.tick(t.a, 1);
    assert(!t.a.linked() && !t.b.linked() && saw("A: Kaanta left the lobby") && saw("B: left lobby 5000: asked"));
    assert(noticed(t.a.status(Counters{}), "Kaanta left.") && noticed(t.b.status(Counters{}), "Left the session."));
    inbox(0, kPoseChannel).push_back({kFriend, "late"});
    ++by_hand;
    t.tick(t.a, 1);
    assert(saw("A: ignored pose data from 2002: not in our lobby") && sink[0].size() == 257);
    assert(all_read() && F.released == static_cast<int>(F.sent.size()) + by_hand);

    // j. Ten more visits: she joins, links and leaves. A's lobby stays, B keeps nothing, and her asked leave never
    // starts a rejoin. Every round ends on B's pass, so she has read all A sent.
    for (int cycle = 0; cycle < 10; ++cycle) {
      size_t left = F.left.size();
      t.tick(t.b, 1, "join 5000");
      finish_all();
      for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
        t.tick(t.a, 600);
        t.tick(t.b, 600);
      }
      assert(t.a.linked() && t.b.linked());
      t.tick(t.b, 1, "leave");
      t.tick(t.a, 1);
      std::string b = t.b.status(Counters{});
      assert(b.find("\nlink=none lobby=0\n") != std::string::npos && t.b.peers().empty() && !t.a.linked());
      assert(t.a.lobby() == 5000 && F.left.size() == left + 1 && b.find("rejoin=") == std::string::npos);
      assert(all_read() && F.released == static_cast<int>(F.sent.size()) + by_hand);
    }
    assert(!saw("B: lost the host's lobby") && !saw("rejoin"));
  }

  // Two Links, channel 2: lines go only between friends past the handshake, reliable or not, in order, at the next
  // pass, on channel 2 only; the size bound, the rate limit and both queues' caps hold; the end of a session empties
  // both queues, and the next session starts empty.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    const std::string on = fight_tag() + " on", up = fight_tag() + " up 3 77 50110 2 15011001 1600",
                      hp = fight_tag() + " hp 3 1 0 77:1600:100:200", hit = fight_tag() + " hit 3 1 77 120 5 30 400 0";
    auto fight_sends = [] {
      return std::count_if(F.sent.begin(), F.sent.end(), [](const Sent &s) { return s.channel == kFightChannel; });
    };
    auto reset_drop_lines = [&t] { // The 60 s line allows one drop line again.
      t.tick(t.a, 60000);
      t.tick(t.b, 0);
    };

    // a. Before the handshake: nothing can be queued either way, and her line is dropped.
    assert(!t.a.send_fight(on, true) && !t.b.send_fight(on, true));
    t.tick(t.a, 600);
    inbox(0, kFightChannel).push_back({kFriend, on});
    int by_hand = 1;
    t.tick(t.a, 1);
    assert(saw("A: dropped fight data from Kaanta: before the handshake") && t.a.take_fight().empty());
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked() && fight_sends() == 0);

    // b. Linked: queued, sent at the sender's next pass, taken once, in order. Reliable lines (40) and hp (33) keep
    // their delivery; none goes on channels 0 or 1.
    size_t sends = F.sent.size();
    assert(t.a.send_fight(up, true) && t.a.send_fight(hp, false) && t.b.send_fight(hit, true));
    assert(F.sent.size() == sends);
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    assert(lines_of(t.b.take_fight()) == (std::vector<std::string>{up, hp}) &&
           lines_of(t.a.take_fight()) == std::vector<std::string>{hit});
    assert(t.a.take_fight().empty() && t.b.take_fight().empty());
    int reliable = 0, unreliable = 0;
    for (auto &s : F.sent)
      if (s.channel == kFightChannel) {
        reliable += s.flags == kReliable;
        unreliable += s.flags == kUnreliable;
      }
    assert(reliable == 2 && unreliable == 1 && sent_to(kFriend, "SBF") == 0 && sent_to(kMe, "SBF") == 0);
    assert(sink[0].empty() && sink[1].empty()); // Never handed to the pose path.

    // c. Size: a line of kMaxMessage goes, a longer or empty one is refused; one longer or empty from her is dropped.
    reset_drop_lines();
    const std::string widest = fight_tag() + " off " + std::string(kMaxMessage - fight_tag().size() - 5, 'r');
    assert(widest.size() == kMaxMessage && t.b.send_fight(widest, true));
    assert(!t.b.send_fight(widest + "r", true) && !t.b.send_fight("", true));
    inbox(0, kFightChannel).push_back({kFriend, widest + "r"});
    inbox(0, kFightChannel).push_back({kFriend, ""});
    by_hand += 2;
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    assert(lines_of(t.a.take_fight()) == std::vector<std::string>{widest} &&
           saw("A: dropped fight data from Kaanta: bad size"));

    // d. In one second, 64 poses and kFightPerSecond + 2 lines, queued kFightQueue at a time: the poses and
    // kFightPerSecond lines pass (a batch is 16), the rest are over the rate limit. Each channel has its own window. A
    // new second lets one through again.
    reset_drop_lines();
    for (int i = 0; i < 64; ++i)
      send_binary(t.b, std::string(100, 'p'), false);
    std::vector<std::string> got;
    for (uint64_t queued = 0, n; queued < kFightPerSecond + 2; queued += n) {
      n = std::min<uint64_t>(kFightQueue, kFightPerSecond + 2 - queued);
      for (uint64_t i = 0; i < n; ++i)
        assert(t.b.send_fight(hp + " " + std::to_string(queued + i), false));
      t.tick(t.b, 1);
      for (size_t i = 0; i <= kFightQueue / 16; ++i)
        t.tick(t.a, 1);
      std::vector<std::string> taken = lines_of(t.a.take_fight());
      got.insert(got.end(), taken.begin(), taken.end());
    }
    assert(got.size() == kFightPerSecond && got.front() == hp + " 0");
    assert(got.back() == hp + " " + std::to_string(kFightPerSecond - 1));
    assert(saw("A: dropped fight data from Kaanta: over the rate limit"));
    assert(sink[0].size() == 64 && !saw("A: dropped pose data"));
    assert(t.b.send_fight(on, true));
    t.tick(t.b, 1);
    t.tick(t.a, 1000);
    assert(lines_of(t.a.take_fight()) == std::vector<std::string>{on});

    // e. Lines nobody takes: kFightQueue wait, the next is dropped; taken, they come in order.
    reset_drop_lines();
    for (int burst = 0; burst < 2; ++burst) {
      for (int i = 0; i < 128; ++i)
        assert(t.b.send_fight(hp + " " + std::to_string(burst * 128 + i), false));
      t.tick(t.b, 1);
      t.tick(t.a, 1000);
      for (int i = 0; i < 7; ++i)
        t.tick(t.a, 1);
    }
    assert(t.b.send_fight(on, true));
    t.tick(t.b, 1);
    t.tick(t.a, 1000);
    assert(saw("A: dropped fight data from Kaanta: inbox full"));
    got = lines_of(t.a.take_fight());
    assert(got.size() == kFightQueue && got.front() == hp + " 0" && got.back() == hp + " 255");

    // f. Steam refuses: a reliable line waits for the next pass as long as Steam refuses, with the reliable lines after
    // it, so they arrive once and in order, a full queue of them within her rate limit. The hp lines behind it, queued
    // before or while it waits, are dropped and never fill the queue; so is a lone hp line refused. Each refused line
    // is one failure of the 60 s line, however many passes it waits; its in and out stay channel 1's.
    reset_drop_lines();
    F.send_result = 25;
    assert(t.a.send_fight(up, true) && t.a.send_fight(hp, false));
    t.tick(t.a, 1);
    std::vector<std::string> waiting{up};
    for (size_t i = 1; i < kFightQueue; ++i) {
      waiting.push_back(fight_tag() + " dead 3 " + std::to_string(i));
      assert(t.a.send_fight(waiting.back(), true) && t.a.send_fight(hp, false) == (i < kFightQueue - 1));
      t.tick(t.a, 1);
    }
    F.send_result = 1;
    t.tick(t.b, 1);
    assert(t.b.take_fight().empty());
    t.tick(t.a, 1);
    for (size_t i = 0; i <= kFightQueue / 16; ++i)
      t.tick(t.b, 1);
    assert(lines_of(t.b.take_fight()) == waiting);
    F.send_result = 25;
    assert(t.a.send_fight(hp, false));
    t.tick(t.a, 1);
    F.send_result = 1;
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    assert(t.b.take_fight().empty());
    t.tick(t.a, 60000);
    assert(saw("A: Kaanta, last 60 s: in 0 (0.0 KB/s), out 0 (0.0 KB/s), 0 dropped, 2 failed (last result 25)"));

    // g. A stranger's line: ignored, logged once.
    inbox(0, kFightChannel).push_back({kStranger, on});
    inbox(0, kFightChannel).push_back({kStranger, on});
    by_hand += 2;
    t.tick(t.a, 1);
    assert(count("A: ignored fight data from 9009: not in our lobby") == 1 && t.a.take_fight().empty());

    // h. The session ends with a line of hers not taken on A, A's queue full (kFightQueue, then refused) and a line
    // queued on B: she leaves. Nothing is sent, nothing is kept, and nothing can be queued until the next session.
    assert(t.b.send_fight(hit, true));
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    for (size_t i = 0; i < kFightQueue; ++i)
      assert(t.a.send_fight(hp, false));
    assert(!t.a.send_fight(hp, false) && t.b.send_fight(hit, true));
    sends = static_cast<size_t>(fight_sends());
    t.tick(t.b, 1, "leave");
    t.tick(t.a, 1);
    assert(!t.a.linked() && !t.b.linked() && static_cast<size_t>(fight_sends()) == sends);
    assert(t.a.take_fight().empty() && t.b.take_fight().empty());
    assert(!t.a.send_fight(on, true) && !t.b.send_fight(on, true));

    // i. She comes back: the new session starts with empty queues, and lines flow again.
    t.tick(t.b, 1, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked() && t.a.take_fight().empty() && t.b.take_fight().empty());
    assert(t.a.send_fight(up, true) && t.b.send_fight(on, true));
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    assert(lines_of(t.b.take_fight()) == std::vector<std::string>{up} &&
           lines_of(t.a.take_fight()) == std::vector<std::string>{on});

    // j. Every message pushed is released, once both read what is left.
    auto all_read = [] {
      for (int side = 0; side < 2; ++side)
        for (int channel = 0; channel < 3; ++channel)
          if (!inbox(side, channel).empty())
            return false;
      return true;
    };
    for (int i = 0; i < 10 && !all_read(); ++i) {
      t.tick(t.a, 1);
      t.tick(t.b, 1);
    }
    assert(all_read() && F.released == static_cast<int>(F.sent.size()) + by_hand);
  }

  // Two Links and the shared fight's worker on each, wired as glue/steam.cpp wires them: each pass gives the worker
  // whether a friend is linked, whether we own the lobby and her lines from take_fight(); its lines go out through
  // send_fight(). The lobby owner hosts, both on lines cross, what one job hands over reaches the other's in order (hp
  // unreliable), her photo mode pauses her side and stops the host's sharing until her new session, and her leaving
  // pauses both sides with nothing more sent. partner() names her while she is linked (the shared quests' record is
  // kept per partner), and the shared quests' SBQ lines ride channel 2 as they are, reliable, beside the fight's.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked() && t.a.host() && !t.b.host());
    assert(t.a.partner() == kFriend && t.b.partner() == kMe);
    {
      const size_t from = F.sent.size();
      assert(t.b.send_fight(quest_tag() + " on 0", true));
      t.tick(t.b, 1);
      t.tick(t.a, 1);
      assert(lines_of(t.a.take_fight()) == std::vector<std::string>{quest_tag() + " on 0"});
      assert(std::count_if(F.sent.begin() + std::ptrdiff_t(from), F.sent.end(), [](const Sent &x) {
               return x.text == quest_tag() + " on 0" && x.channel == kFightChannel && x.flags == kReliable;
             }) == 1);
    }
    struct Desk { // glue/tick.cpp's FightIo, with the Link as fight_pass's send.
      Link *link;
      std::vector<std::string> said;
      bool send(const std::string &line, bool reliable) { return link->send_fight(line, reliable); }
      void say(const std::string &line) { said.push_back(line); }
      void trace(const std::string &) {}
      bool save(const std::string &) { return false; }
      std::string load(bool &exists) { return exists = false, std::string(); }
    };
    struct Side {
      Link *link;
      std::unique_ptr<fight::Engine> engine = std::make_unique<fight::Engine>();
      std::unique_ptr<fight::Mail> mail = std::make_unique<fight::Mail>();
      fight::Worker worker{*engine, *mail};
      Desk io{link, {}};
    } a{&t.a}, b{&t.b};
    const auto gate = [] { return std::string(); };
    const auto pass = [&](Side &s, bool photo = false) {
      s.worker.pass(t.now, s.link->linked(), s.link->linked() && s.link->host(), true,
                    lines_from(s.link->take_fight(), s.link->partner()), gate, s.io, photo);
    };
    const auto ask = [&](Side &s) { return s.worker.ask(parse_request("fight on 15011001"), gate, s.io); };
    const auto line = [](const std::string &text) { return fight::parse(text.data(), text.size()); };
    // The lines each job takes at its next hand-over, as text.
    const auto taken = [](Side &s) {
      std::vector<std::string> lines;
      fight::Snapshot snap;
      assert(s.mail->exchange(snap));
      for (fight::Message m; s.mail->receive(m);)
        lines.push_back(fight::format(m));
      return lines;
    };
    const auto fight_sent = [](size_t from) { // Channel 2's sends from that index: text and reliable.
      std::vector<std::pair<std::string, bool>> out;
      for (size_t i = from; i < F.sent.size(); ++i)
        if (F.sent[i].channel == kFightChannel)
          out.emplace_back(F.sent[i].text, F.sent[i].flags == kReliable);
      return out;
    };
    const std::string on = fight_tag() + " on", up = fight_tag() + " up 3 77 50110 2 15011001 1600",
                      hp = fight_tag() + " hp 3 1 0 77:1600:100:200", hit = fight_tag() + " hit 3 1 77 120 5 30 400 0";
    // Asked before the first pass: waiting, as the worker has not seen the link yet.
    assert(ask(a) == "shared fight on: waiting for a linked friend");
    assert(ask(b) == "shared fight on: waiting for a linked friend" && b.worker.status() == " fight=waiting");
    pass(a);
    pass(b);
    assert(a.io.said.back() == "shared fight on: as host" && b.io.said.back() == "shared fight on: as guest");
    size_t sends = F.sent.size();
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    pass(a);
    pass(b);
    assert((fight_sent(sends) == std::vector<std::pair<std::string, bool>>{{on, true}, {on, true}}));
    assert(taken(a) == std::vector<std::string>{on} && taken(b) == std::vector<std::string>{on});
    // The host's job: an up and an hp to her job, in order, the hp unreliable; her claim back the same way.
    a.mail->send(line(up));
    a.mail->send(line(hp));
    taken(a);
    pass(a);
    sends = F.sent.size();
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    pass(b);
    assert((fight_sent(sends) == std::vector<std::pair<std::string, bool>>{{up, true}, {hp, false}}));
    assert((taken(b) == std::vector<std::string>{up, hp}));
    b.mail->send(line(hit));
    taken(b);
    pass(b);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    pass(a);
    assert(taken(a) == std::vector<std::string>{hit});
    // Her photo mode: her side pauses and its off reaches the host's job; the host's lines meanwhile never reach hers.
    // Back from it: her new session's on reaches the host's job.
    pass(b, true);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    pass(a);
    assert(b.io.said.back() == "shared fight paused: photo mode" && !b.engine->on() && a.engine->on());
    assert(a.io.said.back() == "fight: her shared fight off: photo mode");
    assert(taken(a) == std::vector<std::string>{fight_tag() + " off ?"}); // The job's off: the reason stays in the log.
    a.mail->send(line(hp));
    taken(a);
    pass(a);
    t.tick(t.a, 1);
    t.tick(t.b, 1);
    pass(b, true);
    assert(taken(b).empty());
    pass(b);
    t.tick(t.b, 1);
    t.tick(t.a, 1);
    pass(a);
    assert(b.io.said.back() == "shared fight on: as guest" && taken(a) == std::vector<std::string>{on});
    // She leaves: both pause, and the host's next line goes nowhere.
    t.tick(t.b, 1, "leave");
    t.tick(t.a, 1);
    pass(a);
    pass(b);
    assert(a.io.said.back() == "shared fight paused: no friend linked" && a.worker.status() == " fight=waiting");
    assert(b.io.said.back() == "shared fight paused: no friend linked" && b.worker.status() == " fight=waiting");
    assert(t.a.partner() == 0 && t.b.partner() == 0);
    a.mail->send(line(hp));
    taken(a);
    sends = F.sent.size();
    pass(a);
    t.tick(t.a, 1);
    assert(fight_sent(sends).empty() && !a.engine->on() && !b.engine->on());
  }

  // Channel 2 at a session's edges, one Link: her first line, in the pass whose accept links us, is kept; a guest who
  // leaves drops the lines she did not take.
  reset();
  {
    World w;
    linked_host(w, fight_tag() + " on");
    assert(w.link.linked() && lines_of(w.link.take_fight()) == std::vector<std::string>{fight_tag() + " on"});
  }
  reset();
  {
    World w;
    linked_guest(w);
    inbox(0, kFightChannel).push_back({kFriend, fight_tag() + " on"});
    w.tick();
    w.tick("leave");
    assert(!w.link.linked() && w.link.take_fight().empty() && !w.link.send_fight(fight_tag() + " on", true));
  }

  // Two Links: the host leaves, Steam hands her lobby to the guest, who ends the session at once (D1): no rejoin.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked());
    t.tick(t.a, 1, "leave");
    F.owner[5000] = kFriend;
    t.tick(t.b, 1);
    assert(saw("B: left lobby 5000: host left, session ended") &&
           noticed(t.b.status(Counters{}), "Session ended: Me left."));
    t.tick(t.b, 70000);
    assert(joins() == 1 && !saw("rejoin") && t.b.lobby() == 0);
  }

  // Two Links: B is dropped and rejoins before A's member list ever shows her gone, so A keeps her old peer, linked.
  // B's new hello gets A's hello again (at once after 10 s quiet, else on B's next greeting 10 s later): both relink.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked());
    F.members[5000] = {kMe};
    t.tick(t.b, 1);
    assert(saw("B: lost the host's lobby 5000") && !t.b.linked());
    t.tick(t.b, 2000);
    finish_all();
    t.tick(t.b, 1);
    assert(saw("B: joined lobby 5000 hosted by Me") && noticed(t.b.status(Counters{}), "Rejoined Me's game."));
    for (int round = 0; round < 20 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked() && t.b.status(Counters{}).find("\nfriend=1 0 Me\n") != std::string::npos);
    assert(!saw("A: Kaanta left the lobby"));
  }

  // The synced photo mode between two Links, A hosting (Me) and B (Kaanta). No photo line goes before photo() is first
  // called; then each sends its line once linked and on each change. A's photo mode pauses B (photo_sync=both on both)
  // at B's next pass, with a notice on B's screen and a line in A's log, until A leaves photo mode (P1); both in photo
  // mode, each holds a pause for the other until the other leaves (P3); a selfie gives a notice only (Q2); B's
  // photo_freeze_max ends its pause until A's next photo session; A silent for 10 s releases B, which pauses again when
  // A is back still in photo mode, and A leaving releases B at once (P4).
  struct Side {
    char photo = '0';
    Sync sync = Sync::both;
    uint32_t max = 600;
  };
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked());
    const std::string any = "SBC" + std::to_string(kProtocol) + " photo ";
    assert(sent_to(kFriend, any) == 0 && sent_to(kMe, any) == 0);
    Side sa, sb;
    auto pass = [&](uint64_t ms = 50) { // A, then B in the same instant: A's line reaches B in this pass.
      t.a.photo(sa.photo, sa.sync, sa.max);
      t.tick(t.a, ms);
      t.b.photo(sb.photo, sb.sync, sb.max);
      t.tick(t.b, 0);
    };
    uint64_t ma = 0, mb = 0;
    fresh_notices(t.a, ma), fresh_notices(t.b, mb); // The join's.
    pass();
    pass();
    pass();
    assert(sent_to(kFriend, photo_line('0', true)) == 1 && sent_to(kMe, photo_line('0', true)) == 1);
    assert(sent_to(kFriend, any) == 1 && sent_to(kMe, any) == 1 && !t.a.photo_freeze() && !t.b.photo_freeze());
    assert(t.b.photo_status(false) == "photo=0 peer_photo=0 frozen=0 sync=both");

    sa.photo = '1'; // P1.
    pass();
    assert(t.b.photo_freeze() && !t.a.photo_freeze() && last_photo(kMe, kFriend) == photo_line('1', true));
    assert(t.b.photo_status(true) == "photo=0 peer_photo=1 frozen=1 sync=both");
    assert(fresh_notices(t.b, mb) == Texts{"Me is taking photos: game paused. Esc > Photo Mode to join in."});
    assert(fresh_notices(t.a, ma).empty() && saw("A: photo mode: Kaanta's game is paused"));
    assert(saw("B: Me photo=1 both") && saw("B: photo pause on: Me is taking photos"));
    pass();
    assert(t.b.photo_freeze() && fresh_notices(t.b, mb).empty() && sent_to(kFriend, any) == 2);
    sa.photo = '0';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb) == Texts{"Game resumed."} && fresh_notices(t.a, ma).empty());
    assert(saw("B: photo pause off"));

    sa.photo = '1'; // P3.
    pass();
    sb.photo = '1';
    pass();
    pass(); // B's line reaches A at A's next pass.
    assert(t.a.photo_freeze() && t.b.photo_freeze());
    sa.photo = '0';
    pass();
    assert(!t.b.photo_freeze() && t.a.photo_freeze());
    sb.photo = '0';
    pass();
    pass();
    assert(!t.a.photo_freeze() && !t.b.photo_freeze());
    fresh_notices(t.a, ma), fresh_notices(t.b, mb);

    sa.photo = 's'; // A selfie.
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb) == Texts{"Me is taking a selfie."});
    assert(fresh_notices(t.a, ma).empty() && t.b.photo_status(false) == "photo=0 peer_photo=s frozen=0 sync=both");
    sa.photo = '0';
    pass();
    assert(fresh_notices(t.b, mb).empty());

    sb.max = 60; // The cap.
    sa.photo = '1';
    pass();
    for (int i = 0; i < 59; ++i)
      pass(1000);
    assert(t.b.photo_freeze());
    pass(1000);
    assert(!t.b.photo_freeze() && saw("B: photo pause off: photo_freeze_max (1 min) reached"));
    const Texts capped = {"Me is taking photos: game paused. Esc > Photo Mode to join in.",
                          "Paused for 1 min: game resumed."};
    assert(fresh_notices(t.b, mb) == capped);
    for (int i = 0; i < 10; ++i)
      pass(1000);
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb).empty());
    sa.photo = 's'; // The selfie camera and back within the same photo session: still capped.
    pass();
    sa.photo = '1';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb) == Texts({"Me is taking a selfie.", "Me is taking photos."}));
    sa.photo = '0';
    pass();
    sa.photo = '1';
    pass();
    assert(t.b.photo_freeze());
    sb.max = 0; // No cap.
    for (int i = 0; i < 700; ++i)
      pass(1000);
    assert(t.b.photo_freeze());
    fresh_notices(t.a, ma), fresh_notices(t.b, mb);

    int silent = 0; // P4: A silent. B resumes once A counts as lost: 10 s after A's last line (a ping or a pong).
    while (t.b.photo_freeze() && silent < 11) {
      t.tick(t.b, 1000);
      ++silent;
    }
    assert(silent >= 8 && silent <= 10 && t.b.photo_status(false) == "photo=0 peer_photo=0 frozen=0 sync=both");
    assert(fresh_notices(t.b, mb) == Texts({"Me: connection lost.", "Game resumed."}));
    pass();
    assert(t.b.photo_freeze() &&
           fresh_notices(t.b, mb) ==
               Texts({"Me is back.", "Me is taking photos: game paused. Esc > Photo Mode to join in."}));
    // A broken session: 11 s with nothing arriving either way, A leaving photo mode meanwhile, so its line is lost.
    // Each side sends its line again once it hears the other back: B pauses one pass on A's old line, then resumes.
    sa.photo = '0';
    for (int i = 0; i < 11; ++i) {
      t.a.photo(sa.photo, sa.sync, sa.max);
      t.tick(t.a, 1000);
      inbox(1, kChannel).clear();
      t.b.photo(sb.photo, sb.sync, sb.max);
      t.tick(t.b, 0);
      inbox(0, kChannel).clear();
    }
    assert(!t.b.photo_freeze() && last_photo(kMe, kFriend) == photo_line('0', true));
    assert(fresh_notices(t.b, mb) == Texts({"Me: connection lost.", "Game resumed."}));
    pass(1000); // A ping each 2 s: B hears A back, A hears B back at the next.
    pass(1000);
    assert(!t.b.photo_freeze() && t.b.photo_status(false) == "photo=0 peer_photo=0 frozen=0 sync=both");
    assert(fresh_notices(t.b, mb) ==
           Texts({"Me is back.", "Me is taking photos: game paused. Esc > Photo Mode to join in.", "Game resumed."}));
    sa.photo = '1';
    pass();
    assert(t.b.photo_freeze());
    fresh_notices(t.b, mb);
    t.tick(t.a, 50, "leave"); // P4: A leaves.
    F.owner[5000] = kFriend;  // Steam hands her lobby over.
    t.tick(t.b, 0);
    assert(!t.b.linked() && !t.b.photo_freeze());
    assert(fresh_notices(t.b, mb) == Texts({"Session ended: Me left.", "Game resumed."}));
  }

  // The host's cutscene ('c' on the photo line, which only the host's Lua writes): it pauses the guest whose Lua wrote
  // cut=1 (her cutscene_wait=on with the host on her map), with a log line each way and no notice; never the host, and
  // never a guest with cut=0. photo_freeze_max caps it as it caps photos, until the host's next cutscene. photo_sync
  // takes no part: the host sends it with photo_sync=off, and the guest pauses for it with hers off.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked() && t.a.host() && !t.b.host());
    Side sa, sb;
    bool cut_a = false, cut_b = true;
    auto pass = [&](uint64_t ms = 50) {
      t.a.photo(sa.photo, sa.sync, sa.max, cut_a);
      t.tick(t.a, ms);
      t.b.photo(sb.photo, sb.sync, sb.max, cut_b);
      t.tick(t.b, 0);
    };
    const auto since = [](size_t from, const std::string &text) {
      for (size_t i = from; i < events.size(); ++i)
        if (events[i] == text)
          return true;
      return false;
    };
    uint64_t ma = 0, mb = 0;
    fresh_notices(t.a, ma), fresh_notices(t.b, mb);
    pass();
    pass();
    size_t from = events.size();
    sa.photo = 'c';
    pass();
    assert(t.b.photo_freeze() && last_photo(kMe, kFriend) == photo_line('c', true));
    assert(t.b.photo_status(true) == "photo=0 peer_photo=c frozen=1 sync=both");
    assert(t.a.photo_status(false) == "photo=c peer_photo=0 frozen=0 sync=both");
    assert(since(from, "B: Me photo=c both") && since(from, "B: cutscene pause on: Me watches a cutscene"));
    assert(fresh_notices(t.b, mb).empty() && fresh_notices(t.a, ma).empty());
    sa.photo = '0';
    from = events.size();
    pass();
    assert(!t.b.photo_freeze() && since(from, "B: cutscene pause off") && fresh_notices(t.b, mb).empty());
    cut_b = false; // Her cutscene_wait=off, or the host on another map.
    sa.photo = 'c';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb).empty());
    sa.photo = '0', cut_a = true, sb.photo = 'c'; // A 'c' from the guest reaches the host: never a pause there.
    pass();
    pass();
    assert(!t.a.photo_freeze() && fresh_notices(t.a, ma).empty() && fresh_notices(t.b, mb).empty());
    sb.photo = '0', cut_a = false, cut_b = true, sb.max = 60; // The cap.
    sa.photo = 'c';
    pass();
    for (int i = 0; i < 59; ++i)
      pass(1000);
    assert(t.b.photo_freeze());
    from = events.size();
    pass(1000);
    assert(!t.b.photo_freeze() && since(from, "B: cutscene pause off: photo_freeze_max (1 min) reached"));
    assert(fresh_notices(t.b, mb).empty());
    pass(1000);
    assert(!t.b.photo_freeze());
    sa.photo = '1'; // Straight from the capped cutscene into photo mode: a new pause, with its own cap.
    pass();
    assert(t.b.photo_freeze());
    sa.photo = '0';
    pass();
    fresh_notices(t.b, mb);
    sa.photo = 'c'; // The host's next cutscene pauses her again.
    pass();
    assert(t.b.photo_freeze());
    sa.photo = '0';
    pass();
    sa.sync = Sync::off, sb.sync = Sync::off, sa.photo = 'c';
    pass();
    assert(t.b.photo_freeze() && last_photo(kMe, kFriend) == photo_line('c', false) && fresh_notices(t.b, mb).empty());
  }

  // The settings differ: B on photo_sync=notice gets a notice and no pause, and A hears once a session that B's game
  // does not pause for photos; A on notice pauses nobody, and B says why; B on off sends "0 notice", shows nothing and
  // pauses for nobody, and turning it off releases a friend B's photo mode paused. Her hello gets our line again (a
  // rejoin heals).
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.linked() && t.b.linked());
    Side sa, sb;
    sb.sync = Sync::notice;
    auto pass = [&](uint64_t ms = 50) {
      t.a.photo(sa.photo, sa.sync, sa.max);
      t.tick(t.a, ms);
      t.b.photo(sb.photo, sb.sync, sb.max);
      t.tick(t.b, 0);
    };
    uint64_t ma = 0, mb = 0;
    fresh_notices(t.a, ma), fresh_notices(t.b, mb);
    pass();
    assert(last_photo(kFriend, kMe) == photo_line('0', false));
    sa.photo = '1';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb) == Texts{"Me is taking photos."});
    assert(fresh_notices(t.a, ma) == Texts{"Kaanta's game does not pause for photos."});
    sa.photo = '0';
    pass();
    sa.photo = '1';
    pass();
    assert(fresh_notices(t.a, ma).empty() && fresh_notices(t.b, mb) == Texts{"Me is taking photos."});
    sa.photo = '0';
    sa.sync = Sync::notice, sb.sync = Sync::both;
    pass();
    sa.photo = '1';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.a, ma).empty());
    assert(fresh_notices(t.b, mb) == Texts{"Me is taking photos (their photo sync gives notices only)."});
    sa.photo = '0', sa.sync = Sync::both, sb.sync = Sync::off, sb.photo = '1';
    pass();
    assert(last_photo(kFriend, kMe) == photo_line('0', false) && !t.a.photo_freeze());
    assert(t.b.photo_status(false) == "photo=1 peer_photo=0 frozen=0 sync=off");
    sa.photo = '1';
    pass();
    assert(!t.b.photo_freeze() && fresh_notices(t.b, mb).empty());
    sa.photo = '0', sb.sync = Sync::both;
    pass();
    pass();
    assert(t.a.photo_freeze());
    fresh_notices(t.a, ma);
    sb.sync = Sync::off; // A Lua reload with photo_sync=off while in photo mode.
    pass();
    pass(); // Her line reaches A at A's next pass.
    assert(!t.a.photo_freeze() && fresh_notices(t.a, ma) == Texts{"Game resumed."});
    const std::string any = "SBC" + std::to_string(kProtocol) + " photo ";
    const int ours = sent_to(kFriend, any);
    pass();
    assert(sent_to(kFriend, any) == ours);
    inbox(0, kChannel).push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    pass();
    assert(sent_to(kFriend, any) == ours + 1 && last_photo(kMe, kFriend) == photo_line('0', true));
  }

  // One Link: her photo line before her accept is dropped and ours waits for it; a flood passes 8 lines a second, the
  // rest dropped and logged; a malformed one is an invalid message.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[w.link.lobby()].push_back(kFriend);
    w.tick("", 0, 0, 600);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, photo_line('1', true)});
    w.link.photo('0', Sync::both, 600);
    w.tick();
    assert(saw("dropped a photo line from Kaanta: before the handshake") && !w.link.photo_freeze());
    assert(sent_to(kFriend, "SBC" + std::to_string(kProtocol) + " photo ") == 0);
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(sent_to(kFriend, photo_line('0', true)) == 1 && !w.link.photo_freeze());
    w.tick("", 0, 0, 1000);
    for (int i = 0; i < 10; ++i)
      F.inbox.push_back({kFriend, photo_line(i % 2 ? '0' : '1', true)});
    w.tick();
    assert(count("dropped a photo line from Kaanta: over the rate limit") == 2 && !w.link.photo_freeze());
    w.tick("", 0, 0, 1000);
    F.inbox.push_back({kFriend, photo_line('1', true)});
    w.tick();
    assert(w.link.photo_freeze());
    F.inbox.push_back({kFriend, "SBC" + std::to_string(kProtocol) + " photo 1 maybe"});
    w.tick();
    assert(saw("invalid message from Kaanta") && w.link.photo_freeze());
  }

  // Chat between two Links (UI-DESIGN 4.2, 5): a line typed on A reaches B's lines for Lua, cleaned, reliable, and the
  // reverse; three a second leave, the fourth is refused with a fail line for Lua; B keeps ten of A's a second (no
  // text in the log line) and at most kChatInbox waiting for Lua. No chat text ever reaches an event, a notice or the
  // status. The session's end empties what waits and logs the counts only.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    assert(!t.a.chatting() && !t.a.say("too early") && t.a.take_chat() == Texts{"fail"});
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    for (int round = 0; round < 6 && !(t.a.linked() && t.b.linked()); ++round) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(t.a.chatting() && t.b.chatting() && !t.a.chat_waiting());
    const std::string say = "SBC" + std::to_string(kProtocol) + " say ";
    assert(t.a.say(" Salut \x1b\342\200\256é à tous ") && sent_to(kFriend, say + "Salut é à tous") == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(say, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel);
    t.tick(t.b, 50);
    assert(t.b.chat_waiting() && t.b.take_chat() == Texts{"in 1001 Salut é à tous"} && !t.b.chat_waiting());
    assert(t.b.say("Coucou") && t.b.say("ça va") && t.b.say("?"));
    assert(!t.b.say("a fourth in the same second") && t.b.take_chat() == Texts{"fail"}); // Lua paces 2 a second.
    assert(!t.b.say(" \x01 ") && !t.b.chat_waiting()); // Nothing left: nothing sent, nothing to tell.
    t.tick(t.a, 50);
    assert((t.a.take_chat() == Texts{"in 2002 Coucou", "in 2002 ça va", "in 2002 ?"}));
    t.now += 1000;
    t.tick(t.b, 0);
    assert(t.b.say("again"));
    t.tick(t.a, 0);
    assert(t.a.take_chat() == Texts{"in 2002 again"});
    // A refused send says so to Lua.
    F.send_result = 25;
    assert(!t.a.say("lost") && t.a.take_chat() == Texts{"fail"});
    F.send_result = 1;

    // Her flood: ten a second kept, the rest dropped, one log line a minute without the text.
    t.tick(t.a, 1000);
    for (int i = 0; i < 12; ++i)
      inbox(0, kChannel).push_back({kFriend, say_line("spam " + std::to_string(i))});
    t.tick(t.a, 0);
    assert(t.a.take_chat().size() == 10 && count("A: dropped chat lines from Kaanta: over the rate limit") == 1);
    // At most kChatInbox wait for Lua; the rest are dropped.
    static_assert(kChatInbox == 64, "room for a race's lines beside the chat's");
    for (int second = 0; second < 7; ++second) {
      t.tick(t.a, 1000);
      for (int i = 0; i < 10; ++i)
        inbox(0, kChannel).push_back({kFriend, say_line("waiting")});
      t.tick(t.a, 0);
    }
    assert(t.a.take_chat().size() == kChatInbox);
    for (auto &e : events)
      assert(e.find("Salut") == std::string::npos && e.find("Coucou") == std::string::npos &&
             e.find("spam") == std::string::npos && e.find("waiting") == std::string::npos);
    const std::string status = t.a.status(Counters{}) + t.b.status(Counters{});
    assert(status.find("spam") == std::string::npos && status.find("Salut") == std::string::npos);

    // B leaves: the lines waiting on either side go, and each logs its counts once.
    t.tick(t.a, 1000);
    inbox(0, kChannel).push_back({kFriend, say_line("last")});
    t.tick(t.a, 0);
    t.tick(t.b, 50, "leave");
    t.tick(t.a, 50);
    assert(!t.a.chatting() && !t.a.chat_waiting() && !t.b.chatting());
    assert(saw("A: chat this session: 79 in, 1 out, 8 dropped; race lines: 0 in, 0 out, 0 dropped") &&
           saw("B: chat this session: 1 in, 4 out, 0 dropped; race lines: 0 in, 0 out, 0 dropped"));
  }

  // coop mark, one Link: numbered from 1 by this game alone, logged and shown as the status's mark= line with or
  // without a text, with no lobby too; a held invite stays held, as a mark is no choice of lobby. Her mark line before
  // the handshake is ignored with no log line; past it, logged with her name and shown as the last mark. Her mode line
  // (the modes of online sessions') before the handshake is ignored the same way: it never reaches Lua.
  reset();
  {
    World w;
    const auto has = [](const std::string &e) { return std::find(events.begin(), events.end(), e) != events.end(); };
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    her_lobby(7000);
    w.tick("", 7000); // Accepted on the title screen: held.
    w.tick("mark title screen");
    assert(has("mark 1: title screen") && w.status().find("\nmark=1 ours: title screen\n") != std::string::npos);
    assert(w.status().find(" held=7000\n") != std::string::npos && !saw("dropped") && joins() == 0);
    w.tick("mark");
    assert(has("mark 2") && w.status().find("\nmark=2 ours\n") != std::string::npos &&
           w.status().find("mark=1") == std::string::npos);
    w.tick("leave"); // Drops the held invite: a lobby of our own next.
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    w.tick("mark pre"); // She is in the lobby but not past the handshake: counted and logged, sent to no one.
    assert(has("mark 3: pre") && sent_to(kFriend, "SBC" + std::to_string(kProtocol) + " mark ") == 0);
    F.inbox.push_back({kFriend, mark_line(4, "early")});
    F.inbox.push_back({kFriend, mode_line("fish go 7 10 1001,2002")});
    const size_t logged = events.size();
    w.tick();
    assert(events.size() == logged && w.status().find("\nmark=3 ours: pre\n") != std::string::npos &&
           w.link.take_chat().empty());
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    F.inbox.push_back({kFriend, mark_line(5, "hers")});
    w.tick();
    const std::string status = w.status();
    assert(has("mark 5 from Kaanta: hers") && status.find("\nmark=5 from Kaanta: hers\n") != std::string::npos);
    assert(status.find("\nmark=") > status.find("\npeer=") && status.find("\nmark=") > status.find("\nlink="));
    w.tick("mark mine again"); // Our count goes on from ours, whatever hers says.
    assert(has("mark 4: mine again") && sent_to(kFriend, mark_line(4, "mine again")) == 1);
  }

  // Night Operation's line between two Links (A hosts, B is her guest): nothing goes before the handshake; then an "h"
  // line goes only from A and a "g" line only from B, reliable on channel 0; each side keeps the other's last as its
  // status's night= line; a line of the wrong side, or one night_ok() refuses, is invalid there; eight a second each
  // way, the ninth dropped with one log line a minute; the line goes when the peer is lost or the session ends.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    assert(!t.a.night("h 1 2") && F.sent.empty()); // Not linked: nothing goes.
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t) && t.a.host() && !t.b.host());
    const std::string night = "SBC" + std::to_string(kProtocol) + " night ";
    assert(t.a.night("h 1 42 ask") && sent_to(kFriend, night + "h 1 42 ask") == 1);
    assert(!t.a.night("g 1 42 ready") && !t.b.night("h 1 42 ask") && !t.a.night("h 1  42") && !t.a.night("H 1"));
    assert(t.b.night("g 1 42 ready") && sent_to(kMe, night + "g 1 42 ready") == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(night, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel);
    t.tick(t.a, 50);
    t.tick(t.b, 50);
    assert(t.a.status(Counters{}).find("\nnight=g 1 42 ready\n") != std::string::npos);
    assert(t.b.status(Counters{}).find("\nnight=h 1 42 ask\n") != std::string::npos);
    assert(t.a.status(Counters{}).find("\nfriend=") < t.a.status(Counters{}).find("\nnight="));
    // The wrong side's line, or a malformed one: invalid, and the last good line stays.
    inbox(0, kChannel).push_back({kFriend, night + "h 9 9 forged"});
    inbox(1, kChannel).push_back({kMe, night + "h 2  42"});
    t.tick(t.a, 50);
    t.tick(t.b, 50);
    assert(saw("A: invalid message from Kaanta") && saw("B: invalid message from Me"));
    assert(t.a.status(Counters{}).find("\nnight=g 1 42 ready\n") != std::string::npos);
    assert(t.b.status(Counters{}).find("\nnight=h 1 42 ask\n") != std::string::npos);
    // Eight a second each way: our ninth is refused, her ninth dropped, each logged once a minute.
    t.tick(t.a, 1000);
    t.tick(t.b, 1000);
    for (int i = 0; i < 8; ++i)
      assert(t.a.night("h " + std::to_string(10 + i) + " 42 wave"));
    assert(!t.a.night("h 18 42 wave") && !t.a.night("h 19 42 wave"));
    assert(count("A: dropped our night lines: over the rate limit") == 1);
    for (int i = 0; i < 10; ++i)
      inbox(0, kChannel).push_back({kFriend, night_line("g " + std::to_string(20 + i) + " 42 run")});
    t.tick(t.a, 0);
    assert(t.a.status(Counters{}).find("\nnight=g 27 42 run\n") != std::string::npos);
    assert(count("A: dropped night lines from Kaanta: over the rate limit") == 1);
    t.tick(t.a, 1000);
    for (int i = 0; i < 10; ++i)
      inbox(0, kChannel).push_back({kFriend, night_line("g " + std::to_string(30 + i) + " 42 run")});
    t.tick(t.a, 0);
    assert(count("A: dropped night lines from Kaanta: over the rate limit") == 1); // Once a minute.
    t.tick(t.b, 0);
    assert(t.b.status(Counters{}).find("\nnight=h 17 42 wave\n") != std::string::npos);
    // Her silence of 10 s: lost, and her line goes from our status; it comes back with her next one.
    for (int i = 0; i < 11; ++i)
      t.tick(t.a, 1000);
    assert(saw("A: Kaanta silent for 10 s: lost") && t.a.status(Counters{}).find("\nnight=") == std::string::npos);
    assert(t.b.night("g 40 42 run"));
    t.tick(t.a, 50);
    assert(t.a.status(Counters{}).find("\nnight=g 40 42 run\n") != std::string::npos);
    // B leaves: the line goes on both sides, and nothing more goes from either.
    t.tick(t.b, 50, "leave");
    t.tick(t.a, 50);
    assert(!t.a.linked() && !t.b.linked());
    assert(t.a.status(Counters{}).find("\nnight=") == std::string::npos &&
           t.b.status(Counters{}).find("\nnight=") == std::string::npos);
    const size_t sent = F.sent.size();
    assert(!t.a.night("h 41 42 end") && !t.b.night("g 41 42 run") && F.sent.size() == sent);
  }

  // coop mark between two Links: A's line goes reliable on channel 0 to B, whose log and status name A; B's own count
  // starts at 1. A refused send is logged, the mark kept. Her flood: ten lines a second pass, chat and marks together
  // (the chat's window), the rest dropped with one log line a minute.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    const auto has = [](const std::string &e) { return std::find(events.begin(), events.end(), e) != events.end(); };
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const std::string mark = "SBC" + std::to_string(kProtocol) + " mark ";
    t.tick(t.a, 50, "mark boss start");
    assert(has("A: mark 1: boss start") && sent_to(kFriend, mark + "1 boss start") == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(mark, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel);
    assert(t.a.status(Counters{}).find("\nmark=1 ours: boss start\n") != std::string::npos);
    t.tick(t.b, 50);
    assert(has("B: mark 1 from Me: boss start") &&
           t.b.status(Counters{}).find("\nmark=1 from Me: boss start\n") != std::string::npos);
    t.tick(t.b, 50, "mark");
    t.tick(t.a, 50);
    assert(has("B: mark 1") && has("A: mark 1 from Kaanta"));
    assert(t.a.status(Counters{}).find("\nmark=1 from Kaanta\n") != std::string::npos &&
           t.a.status(Counters{}).find("\nmark=1 ours") == std::string::npos);
    F.send_result = 25;
    t.tick(t.a, 50, "mark lost");
    F.send_result = 1;
    assert(has("A: mark 2: lost") && has("A: mark 2 not sent to Kaanta") &&
           t.a.status(Counters{}).find("\nmark=2 ours: lost\n") != std::string::npos);
    for (int second = 0; second < 2; ++second) {
      t.tick(t.a, 1000);
      for (int i = 0; second == 0 && i < 5; ++i) // Five chat lines first: five marks left in that second.
        inbox(0, kChannel).push_back({kFriend, say_line("chat")});
      for (int i = 0; i < 12; ++i)
        inbox(0, kChannel).push_back({kFriend, mark_line(100 + 12 * second + i, "spam")});
      t.tick(t.a, 0);
    }
    assert(count("from Kaanta: spam") == 15 && count("A: dropped marks from Kaanta: over the rate limit") == 1);
    assert(t.a.linked() && t.b.linked() && count("invalid message") == 0);
  }

  // Pak mods: ours goes once to the friend past the handshake (again after her next hello); hers, once it came, shows
  // as the status's paks= line against ours and is logged when it changes; before the handshake it is ignored with no
  // log line.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.link.paks(2, 77);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    const std::string paks = "SBC" + std::to_string(kProtocol) + " paks ";
    F.inbox.push_back({kFriend, pak_line({"~mods/early", 1, 1})}); // Before the handshake too: no name kept.
    F.inbox.push_back({kFriend, paks_line(1, 5)});
    const size_t logged = events.size();
    w.tick();
    assert(sent_to(kFriend, paks) == 0 && w.status().find("\npaks=") == std::string::npos && events.size() == logged);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    F.inbox.push_back({kFriend, paks_line(1, 5)});
    w.tick();
    assert(sent_to(kFriend, paks_line(2, 77)) == 1 && w.status().find("\npaks=differ 2 1\n") != std::string::npos);
    assert(saw("Kaanta loads 1 .pak mods, not the same as ours (2 here)"));
    assert(w.status().find("\nmods_") == std::string::npos); // A .pak mod and no name: her mod_names=off.
    F.inbox.push_back({kFriend, paks_line(1, 5)}); // The same again: no new log line.
    w.tick();
    assert(sent_to(kFriend, paks) == 1 && count("Kaanta loads") == 1);
    F.inbox.push_back({kFriend, paks_line(2, 77)});
    w.tick();
    assert(w.status().find("\npaks=same 2 2\n") != std::string::npos &&
           saw("Kaanta loads 2 .pak mods, the same as ours"));
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)}); // Her session may be new: ours goes again.
    w.tick();
    assert(sent_to(kFriend, paks_line(2, 77)) == 2);
    // A hello each pass: ours goes again at most once each kHelloAgainMs, so a flood of hellos cannot fill her queue
    // with our up to kMaxMods + 1 lines each pass; the last one asked for goes when the wait is over.
    for (int pass = 0; pass < 100; ++pass) { // 5 s.
      F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
      w.tick();
    }
    assert(sent_to(kFriend, paks_line(2, 77)) == 2);
    w.to(w.now + kHelloAgainMs / 2); // kHelloAgainMs after the one sent above, her last hello 5 s ago: not lost.
    assert(sent_to(kFriend, paks_line(2, 77)) == 3);
    w.tick();
    assert(sent_to(kFriend, paks_line(2, 77)) == 3 && !saw("Kaanta silent for 10 s: lost"));
    // The pose cap (PoseCap) from Steam's view of her session: 2 s over the line steps it down, one line each step,
    // with the player's send_rate; 10 s calm steps it back up.
    w.link.pose_rate(60);
    assert(w.link.pose_cap() == 60);
    F.queue_us = 150'000;
    F.pending = 70'000;
    w.to(w.now + 1000);
    w.to(w.now + 1000);
    assert(w.link.pose_cap() == 30 && count("pose rate cap") == 1);
    assert(saw("pose rate cap 30 a second for Kaanta: Steam's queue 150.0 ms, 70000 B pending (2 s at 100 ms or 64 KiB "
               "or more); send rate 262144 B/s, quality 0.75/0.50; up again after 10 s calm"));
    w.link.pose_rate(30); // Under 30 now: the next step goes to 20.
    w.to(w.now + 1000);
    w.to(w.now + 1000);
    assert(w.link.pose_cap() == 20 && count("pose rate cap") == 2);
    F.queue_us = 1000;
    F.pending = 0;
    for (int k = 0; k < 9; ++k)
      w.to(w.now + 1000);
    assert(w.link.pose_cap() == 20);
    w.to(w.now + 1000);
    assert(w.link.pose_cap() == 30 && count("pose rate cap") == 3);
    assert(saw("pose rate cap 30 a second for Kaanta: 10 s calm (queue under 20 ms, pending under 16 KiB), now 1.0 "
               "ms, 0 B"));
    F.queue_us = 25000;
    F.pending = 4096;
    // Her pak lines past the handshake, more than kMaxMods: the first kMaxMods names are kept once her paks line ends
    // them, and the status lists hers we lack (all of them: we gave no names) within 400 bytes, the count first.
    for (size_t i = 0; i < kMaxMods + 10; ++i)
      F.inbox.push_back({kFriend, pak_line({"~mods/m" + std::to_string(1000 + i), 1, i})});
    F.inbox.push_back({kFriend, paks_line(300, 9)});
    for (int pass = 0; pass < 20; ++pass) // 16 messages a pass.
      w.tick();
    const std::string status = w.status();
    const size_t at = status.find("\nmods_missing=256 ~mods/m1000,~mods/m1001,");
    assert(at != std::string::npos && status.find("\nmods_other=0\nmods_extra=0\n") != std::string::npos);
    const size_t end = status.find('\n', at + 1);
    assert(end - at - 1 <= std::string("mods_missing=256 ").size() + kModsLine && status.find("~mods/m1255") > end);
    assert(saw("Kaanta has mods we lack (256 ~mods/m1000,") && saw("and mods we have in another version (0)"));
  }

  // Mod containers by name (protocol 13) between two Links: each side's pak lines go reliable on channel 0 before its
  // paks line, in order, once past the handshake; the paks line ends the list, and the status then compares hers with
  // ours by name (mods_missing=, mods_other=, mods_extra=), and the log names hers we lack once a change. mod_names=off
  // sends the paks line alone, again, and the other side forgets the names; on sends them again.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    const std::vector<PakMod> ours = {{"logicmods/menu_p", 3, 11}, {"~mods/a_p", 1, 22}, {"~mods/b_p", 2, 33}};
    const std::vector<PakMod> hers = {
        {"~mods/a_p", 1, 22}, {"~mods/b_p", 2, 34}, {"~mods/c_p", 5, 44}, {"~mods/d_p", 6, 55}};
    t.a.paks(2, 77, ours);
    t.b.paks(3, 78, hers);
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const auto passes = [&t] {
      for (int i = 0; i < 3; ++i)
        t.tick(t.a, 50), t.tick(t.b, 50);
    };
    passes();
    std::vector<std::string> out;
    for (auto &s : F.sent)
      if (s.to == kFriend && s.text.rfind("SBC" + std::to_string(kProtocol) + " pak", 0) == 0) {
        assert(s.flags == kReliable && s.channel == kChannel);
        out.push_back(s.text);
      }
    assert((out ==
            std::vector<std::string>{pak_line(ours[0]), pak_line(ours[1]), pak_line(ours[2]), paks_line(2, 77)}));
    assert(t.a.status(Counters{}).find("\npaks=differ 2 3\nmods_missing=2 ~mods/c_p,~mods/d_p\nmods_other=1 "
                                       "~mods/b_p\nmods_extra=1 logicmods/menu_p\n") != std::string::npos);
    assert(t.b.status(Counters{}).find("\npaks=differ 3 2\nmods_missing=1 logicmods/menu_p\nmods_other=1 "
                                       "~mods/b_p\nmods_extra=2 ~mods/c_p,~mods/d_p\n") != std::string::npos);
    const auto lacks = [] {
      return std::count_if(events.begin(), events.end(), [](const std::string &e) {
        return e == "A: Kaanta has mods we lack (2 ~mods/c_p,~mods/d_p) and mods we have in another version (1 "
                    "~mods/b_p)";
      });
    };
    assert(lacks() == 1 && saw("B: Me has mods we lack (1 logicmods/menu_p)"));
    // The ghost's shared containers: one name with one hash on both sides, and only that.
    using Names = std::vector<std::string>;
    assert(t.a.same_mods() == Names{"~mods/a_p"} && t.b.same_mods() == Names{"~mods/a_p"});
    const std::string pak = "SBC" + std::to_string(kProtocol) + " pak ";
    assert(sent_to(kMe, pak) == 4 && sent_to(kMe, paks_line(3, 78)) == 1);
    // B's mod_names=off: her paks line alone, again; A keeps her count and hash, no names. Unchanged: nothing sent.
    t.b.mod_names(false);
    passes();
    t.b.mod_names(false);
    passes();
    assert(sent_to(kMe, pak) == 4 && sent_to(kMe, paks_line(3, 78)) == 2);
    std::string status = t.a.status(Counters{});
    assert(status.find("\npaks=differ 2 3\n") != std::string::npos && status.find("\nmods_") == std::string::npos);
    assert(t.a.same_mods().empty()); // Hers off: nothing shared. Ours off: nothing either, below.
    // On again: her names come back, and the log says hers we lack again.
    t.b.mod_names(true);
    passes();
    assert(sent_to(kMe, pak) == 8 && sent_to(kMe, paks_line(3, 78)) == 3 && lacks() == 2);
    assert(t.a.status(Counters{}).find("\nmods_missing=2 ~mods/c_p,~mods/d_p\n") != std::string::npos);
    assert(t.a.same_mods() == Names{"~mods/a_p"});
    t.a.mod_names(false);
    assert(t.a.same_mods().empty());
    t.a.mod_names(true);
    // The same list again after her next hello: no new log line.
    inbox(0, kChannel).push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    passes();
    assert(sent_to(kFriend, paks_line(2, 77)) == 2 && lacks() == 2);
  }

  // Installed DLCs (protocol 21) between two Links: each side reads the game's DLCs from Steam once at ready (those
  // installed only, the first kMaxDlcs, a name Steam leaves empty as the app id) and sends a dlc line for each after
  // its paks line, then the dlcs line, reliable on channel 0, again after her next hello. The dlcs line ends her list:
  // the status then compares it with ours by app id (dlcs=, dlc_missing=, dlc_extra=) and the log says it once a
  // change.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    F.dlcs = {{100, "Alpha"}, {200, ""}, {300, "Gamma Pack"}, {400, "Delta, the second"}, {500, "Not installed"}};
    F.client[0].installed = {100, 200, 300};
    F.client[1].installed = {300, 400};
    t.a.paks(0, 0);
    t.b.paks(0, 0);
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    assert(saw("A: DLCs installed: 3 (Alpha; 200; Gamma Pack)") &&
           saw("B: DLCs installed: 2 (Gamma Pack; Delta, the second)"));
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const auto passes = [&t] {
      for (int i = 0; i < 3; ++i)
        t.tick(t.a, 50), t.tick(t.b, 50);
    };
    passes();
    std::vector<std::string> out;
    for (auto &s : F.sent)
      if (s.to == kFriend && (s.text.rfind("SBC" + std::to_string(kProtocol) + " paks", 0) == 0 ||
                              s.text.rfind("SBC" + std::to_string(kProtocol) + " dlc", 0) == 0)) {
        assert(s.flags == kReliable && s.channel == kChannel);
        out.push_back(s.text);
      }
    assert((out == std::vector<std::string>{paks_line(0, 0), dlc_line(100, "Alpha"), dlc_line(200, "200"),
                                            dlc_line(300, "Gamma Pack"), dlcs_line()}));
    assert(t.a.status(Counters{}).find("\ndlcs=differ 3 2\ndlc_missing=400 Delta, the second\ndlc_extra=100 "
                                       "Alpha\ndlc_extra=200 200\n") != std::string::npos);
    assert(t.b.status(Counters{}).find("\ndlcs=differ 2 3\ndlc_missing=100 Alpha\ndlc_missing=200 200\n"
                                       "dlc_extra=400 Delta, the second\n") != std::string::npos);
    assert(count("A: Kaanta has 2 DLCs installed; we lack Delta, the second; she lacks Alpha; 200") == 1 &&
           count("B: Me has 3 DLCs installed; we lack Alpha; 200; she lacks Delta, the second") == 1);
    // Her next hello: ours go again, her list again changes nothing, so no new log line.
    inbox(0, kChannel).push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    passes();
    assert(sent_to(kFriend, dlcs_line()) == 2 && sent_to(kFriend, dlc_line(100, "Alpha")) == 2);
    assert(count("A: Kaanta has 2 DLCs installed") == 1);
  }
  // One Link: her dlc lines before the handshake are ignored with no log line; past it, the same DLCs as ours read
  // dlcs=same with no dlc_ line; a dlcs line alone is a list of none; she keeps kMaxDlcs of hers at most; we send
  // the first kMaxDlcs Steam says are installed.
  reset();
  {
    World w;
    for (uint32_t id = 1; id <= kMaxDlcs + 6; ++id) {
      F.dlcs.push_back({id, "DLC number " + std::to_string(id)});
      F.client[0].installed.insert(id);
    }
    w.link.paks(0, 0);
    assert(w.link.ready(L"SB.exe") == Link::Ready::now && saw("DLCs installed: 64 (DLC number 1; "));
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    F.inbox.push_back({kFriend, dlc_line(1, "DLC number 1")});
    F.inbox.push_back({kFriend, dlcs_line()});
    const size_t logged = events.size();
    w.tick();
    assert(sent_to(kFriend, dlcs_line()) == 0 && w.status().find("\ndlcs=") == std::string::npos &&
           events.size() == logged);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    for (int pass = 0; pass < 10; ++pass)
      w.tick();
    assert(sent_to(kFriend, dlcs_line()) == 1 && sent_to(kFriend, dlc_line(kMaxDlcs, "DLC number 64")) == 1 &&
           sent_to(kFriend, dlc_line(kMaxDlcs + 1, "DLC number 65")) == 0);
    F.inbox.push_back({kFriend, dlcs_line()}); // No DLC on her side: all of ours she lacks.
    w.tick();
    std::string status = w.status();
    assert(status.find("\ndlcs=differ 64 0\ndlc_extra=1 DLC number 1\ndlc_extra=2 DLC number 2\n") !=
               std::string::npos &&
           status.find("dlc_missing=") == std::string::npos && saw("Kaanta has 0 DLCs installed; we lack none;"));
    for (uint32_t id = 1; id <= kMaxDlcs; ++id)
      F.inbox.push_back({kFriend, dlc_line(id, "DLC number " + std::to_string(id))});
    F.inbox.push_back({kFriend, dlc_line(kMaxDlcs + 1, "One too many")});
    F.inbox.push_back({kFriend, dlcs_line()});
    for (int pass = 0; pass < 10; ++pass)
      w.tick();
    status = w.status();
    assert(status.find("\ndlcs=same 64 64\n") != std::string::npos && status.find("\ndlc_") == std::string::npos &&
           saw("Kaanta has 64 DLCs installed, the same as ours"));
  }

  // The cycle line (protocol 23): each side sends its New Game+ count and difficulty once known, reliable on channel
  // 0 after its dlcs line, again on a change and after her next hello, never while unknown; mycycle= is ours,
  // cycle=<SteamID> <count> <difficulty> <name> hers, logged once a change.
  reset();
  {
    Two t; // Linked as in the DLC block above.
    F.names[kMe] = "Me";
    F.dlcs = {{100, "Alpha"}};
    F.client[0].installed = {100};
    t.a.paks(0, 0);
    t.b.paks(0, 0);
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const auto passes = [&t] {
      for (int i = 0; i < 3; ++i)
        t.tick(t.a, 50), t.tick(t.b, 50);
    };
    passes();
    assert(sent_to(kFriend, cycle_line(0, 0)) == 0 && t.a.status(Counters{}).find("\nmycycle=") == std::string::npos);
    t.a.cycle(1, 2), t.b.cycle(0, 0);
    passes();
    assert(sent_to(kFriend, cycle_line(1, 2)) == 1);
    std::vector<std::string> out; // After our dlcs line.
    for (auto &s : F.sent)
      if (s.to == kFriend && (s.text == dlcs_line() || s.text == cycle_line(1, 2))) {
        assert(s.flags == kReliable && s.channel == kChannel);
        out.push_back(s.text);
      }
    assert((out == std::vector<std::string>{dlcs_line(), cycle_line(1, 2)}));
    assert(t.a.status(Counters{}).find("\nmycycle=1 2\n") != std::string::npos &&
           t.a.status(Counters{}).find("\ncycle=" + std::to_string(kFriend) + " 0 0 Kaanta\n") != std::string::npos);
    assert(t.b.status(Counters{}).find("\ncycle=" + std::to_string(kMe) + " 1 2 Me\n") != std::string::npos);
    assert(count("A: our game: New Game+ 1, difficulty 2") == 1 &&
           count("B: Me's game: New Game+ 1, difficulty 2") == 1);
    t.a.cycle(1, 2);
    passes();
    assert(sent_to(kFriend, cycle_line(1, 2)) == 1); // Unchanged: not again.
    t.a.cycle(1, 0);
    passes();
    assert(sent_to(kFriend, cycle_line(1, 0)) == 1 && count("B: Me's game: New Game+ 1, difficulty 0") == 1 &&
           t.b.status(Counters{}).find("\ncycle=" + std::to_string(kMe) + " 1 0 Me\n") != std::string::npos);
    inbox(0, kChannel).push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    passes();
    assert(sent_to(kFriend, cycle_line(1, 0)) == 2);
    assert(count("A: Kaanta's game: New Game+ 0, difficulty 0") == 1);
  }
  // One Link: her cycle line before the handshake is ignored, with no log line and no cycle= line; with paks unknown
  // ours goes once she is past the handshake.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.link.cycle(0, 1);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    F.inbox.push_back({kFriend, cycle_line(2, 2)});
    const size_t logged = events.size();
    w.tick();
    assert(sent_to(kFriend, cycle_line(0, 1)) == 0 && w.status().find("\ncycle=") == std::string::npos &&
           events.size() == logged);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    w.tick();
    F.inbox.push_back({kFriend, cycle_line(2, 2)});
    w.tick();
    assert(sent_to(kFriend, cycle_line(0, 1)) == 1 && saw("Kaanta's game: New Game+ 2, difficulty 2") &&
           w.status().find("\ncycle=" + std::to_string(kFriend) + " 2 2 Kaanta\n") != std::string::npos);
  }

  // Vitals between two Links: ours go unreliable on change, at most one each 100 ms, and each second; hers show as the
  // status's mate= line while she is linked and her last one is under 3 s old; before the handshake they are ignored
  // with no log line; a malformed one is an invalid message. A session's end forgets hers.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    const Vitals hers = {900, 1600, 0, 50, 5, 200, 1000, 0, 0, 0, 0, 1, 1};
    F.inbox.push_back({kFriend, vit_line(hers)});
    F.inbox.push_back({kFriend, say_line("before")});
    const size_t logged = events.size();
    w.tick();
    assert(w.status().find("\nmate=") == std::string::npos && !w.link.chat_waiting() && events.size() == logged);
    const Vitals mine = {1500, 1600, 30, 50, 5, 400, 1000, 0, 0, 0, 0, 1, 1};
    w.link.vitals(mine);
    const std::string vit = "SBC" + std::to_string(kProtocol) + " vit ";
    assert(sent_to(kFriend, vit) == 0); // Not linked: nothing goes.
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    F.inbox.push_back({kFriend, vit_line(hers)});
    w.tick();
    assert(w.status().find("\nmate=900 1600 0 50 5 200 1000 0 0 0 0 1 1\n") != std::string::npos);
    assert(w.status().find("\nfriend=") < w.status().find("\nmate=") &&
           w.status().find("\nmate=") < w.status().find("\nnotice="));
    w.link.vitals(mine);
    assert(sent_to(kFriend, vit_line(mine)) == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(vit, 0) == 0)
        assert(s.flags == kUnreliable && s.channel == kChannel);
    w.tick("", 0, 0, 250);
    w.link.vitals(mine);
    assert(sent_to(kFriend, vit) == 1); // Unchanged: it waits for the keepalive.
    Vitals hit = mine;
    hit[vital::hp] = 1200;
    w.link.vitals(hit);
    assert(sent_to(kFriend, vit_line(hit)) == 1);
    Vitals healed = hit; // Changed again within 90 ms: it waits, so at most about 11 lines a second go.
    healed[vital::hp] = 1300;
    w.link.vitals(healed);
    w.tick();
    w.link.vitals(healed);
    assert(sent_to(kFriend, vit_line(healed)) == 0 && sent_to(kFriend, vit) == 2);
    w.tick("", 0, 0, 44); // The next read, 100 ms later on its clock, which the link's saw 6 ms short: it goes.
    w.link.vitals(healed);
    assert(sent_to(kFriend, vit_line(healed)) == 1);
    w.tick("", 0, 0, 1000);
    w.link.vitals(healed);
    assert(sent_to(kFriend, vit_line(healed)) == 2); // The keepalive.
    F.inbox.push_back({kFriend, "SBC" + std::to_string(kProtocol) + " vit 1601 1600 0 0 0 0 0 0 0 0 0 1 0"});
    w.tick();
    assert(saw("invalid message from Kaanta") && w.status().find("\nmate=900 ") != std::string::npos);
    w.tick("", 0, 0, 1700); // Her last line is 3 s old: gone from the status, so the card greys.
    assert(w.status().find("\nmate=") == std::string::npos);
    F.inbox.push_back({kFriend, vit_line(mine)});
    w.tick();
    assert(w.status().find("\nmate=1500 ") != std::string::npos);
    // solo_pair(ours): our type or the pair's last one solo; a public type: false. No vit line for 4 s (a load, lost
    // unreliable lines) keeps her last type while the session holds; its end forgets it.
    {
      Vitals solo{900, 1600, 0, 50, 5, 200, 1000, 0, 0, 0, 0, 1, 5};
      assert(!w.link.solo_pair(1) && w.link.solo_pair(2));
      F.inbox.push_back({kFriend, vit_line(solo)});
      w.tick();
      assert(w.link.solo_pair(1));
      w.tick("", 0, 0, 4000);
      assert(w.link.solo_pair(1) && w.status().find("\nmate=") == std::string::npos);
      solo[vital::zone] = 1;
      F.inbox.push_back({kFriend, vit_line(solo)});
      w.tick();
      assert(!w.link.solo_pair(1) && w.link.solo_pair(6) && !w.link.solo_pair(0));
      solo[vital::zone] = 5;
      F.inbox.push_back({kFriend, vit_line(solo)});
      w.tick();
    }
    // solo_pair_false_in_same_party: her vit line's party id equal to ours (set_party, not 0) makes no solo area
    // between us, in her solo zone or ours. Ours goes at once with the field (a change), hers shows on mate= and vit=.
    // solo_pair_true_other_party: another run's id, ours alone, or hers gone from her line keeps the pause.
    {
      const Vitals arena{900, 1600, 0, 50, 5, 200, 1000, 0, 0, 0, 0, 1, 5};
      F.inbox.push_back({kFriend, vit_line(arena, 77)});
      w.tick();
      assert(w.link.solo_pair(1) && w.link.solo_pair(5)); // Ours is 0: no party.
      assert(w.status().find("\nmate=900 1600 0 50 5 200 1000 0 0 0 0 1 5 77\n") != std::string::npos);
      assert(w.status().find("\nvit=" + std::to_string(kFriend) + " 900 1600 0 50 5 200 1000 0 0 0 0 1 5 77\n") !=
             std::string::npos);
      w.link.set_party(77);
      assert(!w.link.solo_pair(5) && !w.link.solo_pair(1));
      w.tick("", 0, 0, 200);
      w.link.vitals(mine);
      assert(sent_to(kFriend, vit_line(mine, 77)) == 1);
      w.link.set_party(78);
      assert(w.link.solo_pair(5) && w.link.solo_pair(1));
      w.link.set_party(77);
      F.inbox.push_back({kFriend, vit_line(arena)}); // She left the run.
      w.tick();
      assert(w.link.solo_pair(1) &&
             w.status().find("\nmate=900 1600 0 50 5 200 1000 0 0 0 0 1 5\n") != std::string::npos);
      w.link.set_party(0);
    }
    w.tick("leave");
    assert(w.status().find("\nmate=") == std::string::npos && saw("chat this session: 0 in, 0 out, 0 dropped"));
    assert(!w.link.solo_pair(1));
  }

  // The follow's camps lines (online/group/travel.lua). Outside a session nothing goes. Between two Links, A hosting
  // (Me) and B (Kaanta): her camps? goes reliable on channel 0 to A, whose status keeps the last as camps?=<n>, A's own
  // number for it; another within 2 s is dropped there with a log line. A's answer to that number reaches B's status
  // as camps=<her id> ...; an answer with another id is dropped, as is one that comes after she asked again. The host
  // never asks and the guest never answers: both requests are refused. Such a line from the friend is dropped. A
  // session's end forgets both.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("camps? 1");
    assert(saw("camps line not sent: no session") && F.sent.empty());
  }
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const auto status = [](const Link &l) { return l.status(Counters{}); };
    t.tick(t.b, 50, "camps? 1");
    assert(sent_to(kMe, camps_ask_line(1)) == 1 && saw("B: sent camps? 1"));
    for (auto &s : F.sent)
      if (s.text.find(" camps") != std::string::npos)
        assert(s.flags == kReliable && s.channel == kChannel);
    t.tick(t.a, 50);
    assert(status(t.a).find("\ncamps?=1\n") != std::string::npos && saw("A: camps? 1 from Kaanta"));
    assert(status(t.a).find("\ncamps?=1\n") < status(t.a).find("\nnotice="));
    t.tick(t.a, 50, "camps 1 Xion Xion_Camp_10:12 SE01_Camp_00:300");
    assert(sent_to(kFriend, camps_line(1, "Xion", {{"Xion_Camp_10", 12}, {"SE01_Camp_00", 300}})) == 1);
    t.tick(t.b, 50);
    assert(status(t.b).find("\ncamps=1 Xion Xion_Camp_10:12 SE01_Camp_00:300\n") != std::string::npos);
    t.tick(t.b, 500, "camps? 2");                              // 1.2 s after her first: dropped on A.
    assert(status(t.b).find("\ncamps=") == std::string::npos); // Her new request: the old answer goes.
    t.tick(t.a, 50);
    assert(saw("A: dropped a camps line from Kaanta: over the rate limit (one each 2 s)") &&
           status(t.a).find("\ncamps?=1\n") != std::string::npos);
    t.tick(t.a, 50, "camps 1 Xion Xion_Camp_10:12"); // An answer to her last request but one.
    t.tick(t.b, 50);
    assert(saw("B: dropped a camps line from Me: not the id of our last request") &&
           status(t.b).find("\ncamps=") == std::string::npos);
    t.tick(t.b, 2000, "camps? 3");
    t.tick(t.a, 50);
    assert(status(t.a).find("\ncamps?=2\n") != std::string::npos);
    t.tick(t.a, 50, "camps 2 none busy");
    t.tick(t.b, 50);
    assert(status(t.b).find("\ncamps=3 none busy\n") != std::string::npos);
    t.tick(t.a, 50, "camps? 4");
    t.tick(t.b, 50, "camps 3 Xion A:1");
    assert(saw("A: camps line not sent: the host does not ask") &&
           saw("B: camps line not sent: only the host answers"));
    F.inbox.push_back({kFriend, camps_line(3, "Xion", {{"A", 1}})}); // From her, to the host.
    t.tick(t.a, 50);
    assert(saw("A: dropped a camps line from Kaanta: an answer to the host"));
    t.b.tick(t.now, "", 0, 0); // Unchanged: the request and the answer stay for Lua.
    assert(status(t.a).find("\ncamps?=2\n") != std::string::npos &&
           status(t.b).find("\ncamps=3 none busy\n") != std::string::npos);
    t.tick(t.b, 50, "leave");
    t.tick(t.a, 600);
    assert(!t.a.linked() && !t.b.linked());
    assert(status(t.a).find("camps") == std::string::npos && status(t.b).find("camps") == std::string::npos);
  }
  // The spot lines (online/group/travel.lua) belong to one session: B's spot? and A's answer show in both statuses.
  // After B leaves and joins again, neither shows a spot line.
  reset();
  {
    Two t;
    F.names[kMe] = "Me";
    assert(t.a.ready(L"SB.exe") == Link::Ready::now && t.b.ready(L"SB.exe") == Link::Ready::now);
    t.tick(t.a, 50, "host");
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    const auto status = [](const Link &l) { return l.status(Counters{}); };
    t.tick(t.b, 50, "spot? 1 " + std::to_string(kMe));
    t.tick(t.a, 50);
    assert(status(t.a).find("\nspot?=1\n") != std::string::npos);
    t.tick(t.a, 50, "spot 1 10 20 30 40");
    t.tick(t.b, 50);
    assert(status(t.b).find("\nspot=1 10 20 30 40\n") != std::string::npos);
    t.tick(t.b, 50, "leave");
    t.tick(t.a, 600);
    assert(!t.a.linked() && !t.b.linked());
    t.tick(t.b, 50, "join 5000");
    finish_all();
    assert(settle(t));
    assert(status(t.a).find("\nspot") == std::string::npos && status(t.b).find("\nspot") == std::string::npos);
  }

  // Our life= line and her life for the shared fight's job (mate_life()). life=<state> <hp> comes from our last vitals
  // read while a chat session holds and that read is under 3 s old (a load reads none), before the notices. Hers is
  // down in life state 3-5 or at 0 HP of a MaxHP above 0, alive in 1 or 6, unknown in any other state, before her first
  // line, once her last one is 3 s old, and once the session ends.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    Vitals mine = {1500, 1600, 30, 50, 5, 400, 1000, 0, 0, 0, 0, 1, 1};
    w.link.vitals(mine);
    assert(w.status().find("\nlife=") == std::string::npos); // No session yet.
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(w.link.mate_life() == Life::unknown && w.status().find("\nlife=") == std::string::npos);
    w.link.vitals(mine);
    assert(w.status().find("\nlife=1 1500\n") != std::string::npos);
    assert(w.status().find("\nlife=") < w.status().find("\nnotice="));
    mine[vital::life] = 3, mine[vital::hp] = 0;
    w.tick();
    w.link.vitals(mine);
    assert(w.status().find("\nlife=3 0\n") != std::string::npos);
    w.tick("", 0, 0, 2999);
    assert(w.status().find("\nlife=3 0\n") != std::string::npos);
    w.tick("", 0, 0, 1);
    assert(w.status().find("\nlife=") == std::string::npos); // Our last read is 3 s old.
    Vitals hers = {900, 1600, 0, 50, 5, 200, 1000, 0, 0, 0, 0, 1, 1};
    const auto heard = [&](uint32_t life, uint32_t hp, uint32_t max_hp = 1600) {
      hers[vital::life] = life, hers[vital::hp] = hp, hers[vital::max_hp] = max_hp;
      F.inbox.push_back({kFriend, vit_line(hers)});
      w.tick();
      return w.link.mate_life();
    };
    assert(heard(1, 900) == Life::alive && heard(6, 1600) == Life::alive);
    assert(heard(3, 900) == Life::down && heard(4, 0) == Life::down && heard(5, 0) == Life::down);
    assert(heard(1, 0) == Life::down && heard(1, 0, 0) == Life::alive);
    assert(heard(0, 900) == Life::unknown && heard(7, 900) == Life::unknown);
    assert(heard(2, 900) == Life::coma && heard(2, 0) == Life::coma); // Coma: the game leaves her at HP 0.
    assert(heard(3, 0) == Life::down);
    w.tick("", 0, 0, 2999);
    assert(w.link.mate_life() == Life::down);
    w.tick("", 0, 0, 1);
    assert(w.link.mate_life() == Life::unknown); // Her last line is 3 s old.
    assert(heard(1, 900) == Life::alive);
    w.link.vitals(mine);
    w.tick("leave");
    assert(w.link.mate_life() == Life::unknown && w.status().find("\nlife=") == std::string::npos);
  }

  // coop loopback with no friend (UI-DESIGN 5.4, the solo tests): a chat session of its own, where our lines come
  // back as hers and our vitals stand in for hers; turning it off ends that session.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.link.loopback(true);
    w.tick();
    assert(w.link.chatting() && w.link.say("écho 😀") && F.sent.empty());
    assert(w.link.take_chat() == Texts{"in 1001 écho 😀"});
    const Vitals mine = {1500, 1600, 30, 50, 5, 400, 1000, 0, 0, 0, 0, 1, 1};
    w.link.vitals(mine);
    assert(w.status().find("\nmate=1500 1600 30 50 5 400 1000 0 0 0 0 1 1\n") != std::string::npos);
    assert(w.status().find("écho") == std::string::npos);
    w.link.loopback(false);
    w.tick();
    assert(!w.link.chatting() && w.status().find("\nmate=") == std::string::npos);
    assert(saw("chat this session: 1 in, 1 out, 0 dropped") && !w.link.say("alone") &&
           w.link.take_chat() == Texts{"fail"});
    for (auto &e : events)
      assert(e.find("écho") == std::string::npos);
  }

  // Race lines (online/modes/race/model.lua's, from coop-race.txt): reliable on channel 0 to the friend past the
  // handshake only, or back as hers in the loopback with no friend; anything parse() would not read as a race line
  // never goes. 40 a second each way: our 41st is dropped and counted, hers past 40 too, with one log line a minute and
  // never a text.
  // Hers wait for Lua in the chat's inbox as "race <text>", kChatInbox lines with the chat's; the session's end
  // empties them and logs the counts.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    assert(!w.link.race("ready 7 1") && F.sent.empty()); // No session.
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    const std::string race = "SBC" + std::to_string(kProtocol) + " race ";
    assert(!w.link.race("ready 7 1") && sent_to(kFriend, race) == 0); // In the lobby, before the handshake.
    F.inbox.push_back({kFriend, race_line("cp 7 1 1 900")});          // Hers before it: ignored, no log line.
    size_t logged = events.size();
    w.tick();
    assert(!w.link.chat_waiting() && events.size() == logged);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(w.link.linked() && w.link.race("ready 7 1") && sent_to(kFriend, race_line("ready 7 1")) == 1);
    for (const char *bad : {"", "caf\xc3\xa9", "a\tb"})
      assert(!w.link.race(bad));
    assert(!w.link.race(std::string(kMaxMessage, '~')) && sent_to(kFriend, race) == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(race, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel && s.to == kFriend);
    // Ours: 40 in a second, then the 41st is dropped; the next second takes lines again.
    w.tick("", 0, 0, 1000);
    for (int i = 1; i <= 40; ++i)
      assert(w.link.race("cp 7 1 2 " + std::to_string(i)));
    assert(!w.link.race("fin 7 41 0") && sent_to(kFriend, race) == 41 && sent_to(kFriend, race_line("fin")) == 0);
    w.tick("", 0, 0, 1000);
    assert(w.link.race("fin 7 41 0") && sent_to(kFriend, race_line("fin 7 41 0")) == 1);
    // A refused send is a dropped line.
    F.send_result = 25;
    assert(!w.link.race("end 7"));
    F.send_result = 1;
    // Hers, beside her chat lines, in order.
    F.inbox.push_back({kFriend, race_line("go 7 4000")});
    F.inbox.push_back({kFriend, say_line("salut")});
    F.inbox.push_back({kFriend, race_line("abort 7 false_start")});
    w.tick();
    assert((w.link.take_chat() == Texts{"race go 7 4000", "in 2002 salut", "race abort 7 false_start"}));
    // Her flood: 40 a second kept, the rest dropped with one log line, which never holds a text.
    w.tick("", 0, 0, 1000);
    for (int i = 0; i < 45; ++i)
      F.inbox.push_back({kFriend, race_line("cp 7 1 3 " + std::to_string(1000 + i))});
    for (int pass = 0; pass < 3; ++pass)
      w.tick("", 0, 0, 0);
    Texts got = w.link.take_chat();
    assert(got.size() == 40 && got.front() == "race cp 7 1 3 1000" && got.back() == "race cp 7 1 3 1039");
    assert(count("dropped race lines from Kaanta: over the rate limit") == 1);
    // 64 wait for Lua at most, race and chat lines together; the rest are dropped, still without a second log line.
    for (int second = 0; second < 2; ++second) {
      w.tick("", 0, 0, 1000);
      for (int i = 0; i < 40; ++i)
        F.inbox.push_back({kFriend, race_line("cp 7 2 4 " + std::to_string(i))});
      for (int pass = 0; pass < 3; ++pass)
        w.tick("", 0, 0, 0);
    }
    assert(w.link.chat_waiting() && w.link.take_chat().size() == kChatInbox);
    assert(count("dropped race lines from Kaanta") == 1);
    // The 60 s line lets the next drop be logged again.
    w.tick("", 0, 0, 60000);
    w.tick("", 0, 0, 1000);
    for (int i = 0; i < 41; ++i)
      F.inbox.push_back({kFriend, race_line("cp 7 3 5 " + std::to_string(i))});
    for (int pass = 0; pass < 3; ++pass)
      w.tick("", 0, 0, 0);
    assert(count("dropped race lines from Kaanta: over the rate limit") == 2);
    // The session ends with lines waiting: they go, and the counts reach the log.
    assert(w.link.chat_waiting());
    w.tick("leave");
    assert(!w.link.chatting() && !w.link.chat_waiting());
    assert(saw("chat this session: 1 in, 0 out, 0 dropped; race lines: 146 in, 42 out, 28 dropped"));
    for (auto &e : events)
      assert(e.find("cp 7") == std::string::npos && e.find("go 7") == std::string::npos);
  }

  // coop loopback with no friend: our race lines come back as hers, under our own 40 a second; its end empties them.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.link.loopback(true);
    w.tick();
    assert(w.link.race("track 7 2 1 0 0 0 90 /game/map") && w.link.race("ready 7 1") && F.sent.empty());
    assert((w.link.take_chat() == Texts{"race track 7 2 1 0 0 0 90 /game/map", "race ready 7 1"}));
    for (int i = 0; i < 38; ++i)
      assert(w.link.race("cp 7 1 1 " + std::to_string(i)));
    assert(!w.link.race("fin 7 40 0") && w.link.take_chat().size() == 38);
    assert(w.link.race("caf\xc3\xa9") == false && !w.link.chat_waiting());
    w.tick("", 0, 0, 1000);
    assert(w.link.race("end 7"));
    w.link.loopback(false);
    w.tick();
    assert(!w.link.chat_waiting() && saw("race lines: 41 in, 41 out, 2 dropped") && !w.link.race("end 7"));
  }

  // coop gift's lines (cutmenus/mailbox.lua, through gift requests): reliable on channel 0 to the friend past the
  // handshake, or back as hers in the loopback with no friend, 8 a second each way; each one in the log, ours and hers.
  // A gift that cannot go (no session, past the rate, Steam refused it) comes back to Lua at once as her refusal, "gift
  // n <id> nolink"; an answer that cannot go is only logged. Hers wait for Lua in the chat's inbox as "gift <payload>".
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("gift s 17 HP_Potion 3"); // No session.
    assert(F.sent.empty() && (w.link.take_chat() == Texts{"gift n 17 nolink"}) &&
           saw("gift line not sent: s 17 HP_Potion 3"));
    w.tick("gift a 17");
    assert(!w.link.chat_waiting() && saw("gift line not sent: a 17"));
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick("", 0, 0, 600);
    const std::string gift = "SBC" + std::to_string(kProtocol) + " gift ";
    F.inbox.push_back({kFriend, gift_line("s 9 PulseGrenade 1")}); // Hers before the handshake: ignored.
    w.tick();
    assert(!w.link.chat_waiting() && !saw("gift line from"));
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, accept()});
    w.tick();
    assert(w.link.linked());
    w.tick("gift s 18 HP_Potion 3");
    assert(sent_to(kFriend, gift_line("s 18 HP_Potion 3")) == 1 && !w.link.chat_waiting());
    for (auto &s : F.sent)
      if (s.text.rfind(gift, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel && s.to == kFriend);
    F.send_result = 25; // Refused by Steam: back to Lua at once.
    w.tick("gift s 19 HP_Potion 1");
    F.send_result = 1;
    assert((w.link.take_chat() == Texts{"gift n 19 nolink"}));
    // Hers, beside her chat lines, in order, each in the log; a line gift_ok() refuses is invalid, never Lua's.
    F.inbox.push_back({kFriend, gift_line("a 18")});
    F.inbox.push_back({kFriend, say_line("merci")});
    F.inbox.push_back({kFriend, gift + "s 5 FlashGrenade 11"});
    F.inbox.push_back({kFriend, gift_line("s 5 FlashGrenade 2")});
    w.tick();
    assert((w.link.take_chat() == Texts{"gift a 18", "in 2002 merci", "gift s 5 FlashGrenade 2"}));
    assert(saw("gift line from Kaanta: a 18") && saw("gift line from Kaanta: s 5 FlashGrenade 2") &&
           saw("invalid message from Kaanta"));
    // Her flood: 8 a second kept, the rest dropped, each in the log.
    w.tick("", 0, 0, 1000);
    for (int i = 1; i <= 10; ++i)
      F.inbox.push_back({kFriend, gift_line("a " + std::to_string(100 + i))});
    for (int pass = 0; pass < 3; ++pass)
      w.tick("", 0, 0, 0);
    Texts got = w.link.take_chat();
    assert(got.size() == 8 && got.front() == "gift a 101" && got.back() == "gift a 108");
    assert(saw("gift line from Kaanta dropped (over the rate limit): a 110"));
    // Ours: 8 a second, the 9th gift back to Lua at once.
    w.tick("", 0, 0, 1000);
    for (int i = 1; i <= 9; ++i)
      w.tick("gift s " + std::to_string(200 + i) + " HP_Potion 1", 0, 0, 0);
    assert(sent_to(kFriend, gift_line("s 208 HP_Potion 1")) == 1 && sent_to(kFriend, gift + "s 209") == 0);
    assert((w.link.take_chat() == Texts{"gift n 209 nolink"}));
  }
  // coop loopback with no friend: our gift lines come back as hers.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.link.loopback(true);
    w.tick();
    w.tick("gift s 20 HP_Potion 2");
    w.tick("gift a 20");
    assert(F.sent.empty() && (w.link.take_chat() == Texts{"gift s 20 HP_Potion 2", "gift a 20"}));
  }

  // who_can_join=invitation (here its older word code), one Link: an invisible lobby (joined by id) with the invite
  // dialog. Its code shows on the status (code= and refused=, while we host) and in a notice. The copy request hands
  // the code to the caller once (the clipboard is glue/steam.cpp's); with no code it says so. A lobby whose id has
  // another high part gets no code: the invite dialog opens alone. A friends-only lobby has code=none.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("copy");
    assert(w.link.take_copy().empty() && saw("copy asked with no join code") &&
           noticed(w.status(), "No join code to copy."));
    F.next_lobby = kCodeLobby;
    w.tick("host code");
    assert(F.lobby_type == kInvisible && saw("creating an invisible lobby (joined with its code or an invite)"));
    finish_all();
    w.tick();
    std::string s = w.status();
    assert(F.invites == 0 && saw("hosting lobby 109775241346428561, join code CCS-CBMH"));
    assert(s.find("\nlink=host lobby=109775241346428561\ncode=CCS-CBMH refused=0\n") != std::string::npos);
    assert(noticed(s, "Hosting. Your join code is CCS-CBMH.") && F.data[kCodeLobby][kLobbyKey] == lobby_tag(kBuild));
    w.tick("copy");
    assert(w.link.take_copy() == "CCS-CBMH" && w.link.take_copy().empty());
    w.tick("leave");
    assert(w.status().find("\ncode=") == std::string::npos);
    w.tick("host code"); // The fake's next id is kCodeLobby + 1, under the same high part.
    finish_all();
    w.tick();
    assert(w.status().find("\ncode=" + join_code(kCodeLobby + 1) + " refused=0\n") != std::string::npos);
    w.tick("leave");
    F.next_lobby = 5000;
    w.tick("host code");
    finish_all();
    w.tick();
    s = w.status();
    assert(F.invites == 0 && s.find("\ncode=none refused=0\n") != std::string::npos);
    assert(saw("hosting lobby 5000 without a join code: its high part is not 0x01860000"));
    assert(noticed(s, "Hosting without a join code (unexpected lobby id). Invite a friend from the Online tab."));
    w.tick("copy");
    assert(w.link.take_copy().empty() && count("copy asked with no join code") == 2);
    w.tick("leave");
    w.tick("host");
    finish_all();
    w.tick();
    assert(F.lobby_type == kFriendsOnly && w.status().find("\ncode=none refused=0\n") != std::string::npos);
  }

  // Joining with a code, one Link: a malformed one never calls Steam and says so; a code with no game behind it, a full
  // game, a lobby that is not StellarCoop's and one of another version are each refused with their own notice.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("join CCS-CBMI");
    assert(joins() == 0 && saw("join code refused: not a valid code") &&
           noticed(w.status(), "That is not a join code: check its 7 characters."));
    her_lobby(7000);
    w.tick("", 7000); // An invite held on the title screen: a mistyped code leaves it held.
    w.tick("join CCS-CBMI");
    assert(w.status().find("\nlink=none lobby=0 held=7000\n") != std::string::npos && !saw("dropped"));
    w.tick("join CCS-CBMH");
    finish_all();
    w.tick();
    assert(saw("joining lobby 109775241346428561 (join code)") && w.link.lobby() == 0 &&
           noticed(w.status(), "Could not join: that game no longer exists."));
    her_lobby(kCodeLobby);
    F.join_response = 4;
    w.tick("join CCS-CBMH");
    finish_all();
    w.tick();
    assert(w.link.lobby() == 0 && noticed(w.status(), "Could not join: that game is full."));
    F.join_response = 1;
    F.data[kCodeLobby][kLobbyKey] = "";
    w.tick("join CCS-CBMH");
    finish_all();
    w.tick();
    assert(saw("lobby 109775241346428561 is not a StellarCoop game (no stellarcoop tag)") && w.link.lobby() == 0);
    assert(saw("left lobby 109775241346428561: not a StellarCoop lobby") && F.sent.empty() &&
           noticed(w.status(), "Could not join: that is not a StellarCoop game."));
    F.data[kCodeLobby][kLobbyKey] = "7:24463856";
    w.tick("join CCS-CBMH");
    finish_all();
    w.tick();
    assert(w.link.lobby() == 0 && noticed(w.status(), "Version mismatch: that game runs protocol 7, build 24463856; "
                                                      "yours runs protocol " +
                                                          std::to_string(kProtocol) + ", build 24463856."));
    assert(joins() == 4 && F.sent.empty());
  }
  reset();
  {
    World w; // A guest rejoining her friend's game: a mistyped code does not cancel the rejoin.
    linked_guest(w);
    F.members[7000] = {kFriend};
    w.tick();
    w.tick("join CCS-CBMI");
    assert(w.status().find("\nlink=none lobby=0 rejoin=0/3\n") != std::string::npos && !saw("cancelled"));
  }

  // The host's approval, one Link: a member who is not our Steam friend waits (pending= on the status, a notice, no
  // hello, nothing of hers read, pings so her game never calls us lost) in any kind of lobby; friends never wait.
  // Answers and removals go by SteamID: a stale one, one from a guest, or a deny for someone already linked is ignored.
  // Removing a friend sends her a reject and keeps her out of this lobby: never greeted again, a reject at once each
  // time she comes back, her session requests ignored. A new lobby forgets every answer. The removal also put her on
  // the block list, which keeps her out of that lobby before any hello, until coop unblock.
  reset();
  {
    World w;
    linked_host(w);
    const size_t hellos = static_cast<size_t>(sent_to(kFriend, "SBC hello "));
    w.tick("deny 2002");
    assert(saw("deny 2002 ignored: not waiting for an answer") && w.link.linked());
    w.tick("allow 3003");
    assert(saw("allow 3003 ignored: not in the lobby"));
    w.tick("remove 2002");
    std::string s = w.status();
    assert(!w.link.linked() && sent_to(kFriend, "SBC reject you were removed from this session") == 1);
    assert(saw("refused Kaanta (2002): you were removed from this session") &&
           noticed(s, "Kaanta was removed and blocked."));
    assert(s.find("\nblocked=1\n") != std::string::npos && !w.link.take_blocks().empty());
    assert(s.find("\ncode=none refused=1\n") != std::string::npos && s.find("\npeer=") == std::string::npos);
    assert(s.find("\nfriend=") == std::string::npos && saw("chat this session: 0 in, 0 out, 0 dropped"));
    // Her game has not left yet: no second reject within 10 s, no hello, her lines ignored and logged once, her session
    // request ignored.
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kFriend, say_line("let me back")});
    w.tick();
    w.tick("", 0, kFriend);
    assert(sent_to(kFriend, "SBC reject ") == 1 && static_cast<size_t>(sent_to(kFriend, "SBC hello ")) == hellos);
    assert(count("ignored messages from 2002: refused by the host") == 1 && !w.link.chat_waiting());
    assert(F.accepted.empty() && sent_to(kFriend, "SBC accept") == 1);
    // She leaves, then comes back: told at once, never greeted, never asked about.
    F.members[5000] = {kMe};
    w.tick();
    F.members[5000].push_back(kFriend);
    w.tick();
    assert(sent_to(kFriend, "SBC reject you cannot join this session again") == 1);
    assert(count("refused Kaanta came back: told to leave") == 1);
    w.tick("", 0, 0, 10000); // Still there 10 s later: told again.
    assert(sent_to(kFriend, "SBC reject you cannot join this session again") == 2);
    assert(static_cast<size_t>(sent_to(kFriend, "SBC hello ")) == hellos &&
           w.status().find("\npending=") == std::string::npos);
    assert(count("Kaanta is in the lobby") == 1);
    // A guest's answers are ignored. A new lobby forgets every answer, yet the block list refuses her at once, her
    // session request in the same pass too: one notice, never greeted. coop unblock lets her in at the same pass.
    w.tick("leave");
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5001].push_back(kFriend);
    w.tick("", 0, kFriend);
    s = w.status();
    assert(sent_to(kFriend, "SBC reject you cannot join this session again") == 3 && F.accepted.empty());
    assert(saw("Kaanta (2002) is on the block list: refused") && count("refused Kaanta came back: told to leave") == 1);
    assert(noticed(s, "A player on your block list tried to join and was refused."));
    assert(s.find("\ncode=none refused=1\n") != std::string::npos &&
           static_cast<size_t>(sent_to(kFriend, "SBC hello ")) == hellos);
    w.tick("", 0, 0, 10000); // Still there 10 s later: told again, with no second notice.
    assert(sent_to(kFriend, "SBC reject you cannot join this session again") == 4 &&
           count("Kaanta (2002) is on the block list: refused") == 1);
    w.tick("unblock 2002");
    assert(w.status().find("\ncode=none refused=0\n") != std::string::npos &&
           w.status().find("\nblocked=0\n") != std::string::npos &&
           static_cast<size_t>(sent_to(kFriend, "SBC hello ")) == hellos + 1);
    assert(saw("unblocked Kaanta (2002)") && noticed(w.status(), "Player unblocked.") && !w.link.take_blocks().empty());
    w.tick("unblock 2002"); // Not on the list any more: said so, no write.
    assert(noticed(w.status(), "That player is not on your block list.") && w.link.take_blocks().empty());
  }
  reset();
  {
    World w;
    linked_guest(w);
    w.tick("remove 2002");
    w.tick("allow 2002");
    assert(saw("remove 2002 ignored: not hosting") && saw("allow 2002 ignored: not hosting") && w.link.linked());
    assert(w.status().find("\ncode=") == std::string::npos);
  }

  // The block list, one Link: block_hash() never changes, so coop-blocked.txt from an earlier run still matches. The
  // file never holds the SteamID. coop block works in any state, once a player; the status counts the list;
  // take_blocks() gives the file's text once for each change; blocks() reads it back with CRLF ends, skipping any other
  // line. Blocking a member of the lobby we host removes her; unblock all empties the list with the refusals it made,
  // so she is greeted again. A guest's list never applies: she stays linked to the host she blocked.
  reset();
  {
    assert(block_hash(76561198000000009ull) == 0x7a46acb03c8829bbull);
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    assert(w.status().find("\nblocked=0\n") != std::string::npos && w.link.take_blocks().empty());
    w.tick("block 76561198000000009");
    const std::string file = w.link.take_blocks();
    assert(file.rfind("# ", 0) == 0 && file.find("\n7a46acb03c8829bb\n") != std::string::npos);
    assert(file.find("76561198000000009") == std::string::npos && w.link.take_blocks().empty());
    assert(w.status().find("\nblocked=1\n") != std::string::npos && noticed(w.status(), "Player blocked."));
    w.tick("block 76561198000000009");
    assert(w.link.take_blocks().empty() && w.status().find("\nblocked=1\n") != std::string::npos);
    // The status names each player blocked in this game run whole (coop unblock takes her last 4 digits from it).
    assert(w.status().find("\nblocked=1\nblock=76561198000000009 \n") != std::string::npos);
    w.tick("unblock 76561198000000009");
    assert(w.status().find("\nblock=") == std::string::npos && !w.link.take_blocks().empty());
    w.tick("block 76561198000000009");
    assert(!w.link.take_blocks().empty());
    std::string crlf = "junk\n7A46ACB03C8829BB\n";
    for (char c : file)
      crlf += c == '\n' ? std::string("\r\n") : std::string(1, c);
    World v;
    v.link.blocks(crlf + "7a46acb03c8829b\n");
    assert(v.link.ready(L"SB.exe") == Link::Ready::now && v.status().find("\nblocked=1\n") != std::string::npos);
    assert(v.link.take_blocks().empty());
    // A file there but not read in full (another program held it, a read cut short): what was read applies, the file
    // is never written in this game run, so the players it held that were not read stay on it.
    World u;
    u.link.blocks(file.substr(0, file.size() / 2), false);
    assert(u.link.ready(L"SB.exe") == Link::Ready::now && saw("coop-blocked.txt could not be read in full"));
    assert(noticed(u.status(), "Could not read the whole block list: changes to it are not saved until the game "
                               "restarts."));
    u.tick("block 2002");
    assert(u.status().find("\nblocked=1\n") != std::string::npos && u.link.take_blocks().empty());
    assert(noticed(u.status(), "Could not save the block list: it holds until the game closes."));
  }
  reset();
  {
    World w;
    linked_host(w);
    const int hellos = sent_to(kFriend, "SBC hello ");
    w.tick("block 2002");
    assert(!w.link.linked() && sent_to(kFriend, "SBC reject you were removed from this session") == 1);
    assert(saw("blocked Kaanta (2002)") && noticed(w.status(), "Kaanta was removed and blocked."));
    assert(w.status().find("\nblocked=1\nblock=2002 Kaanta\n") != std::string::npos && !w.link.take_blocks().empty());
    w.tick("unblock all");
    std::string s = w.status();
    assert(s.find("\nblocked=0\n") != std::string::npos && s.find("\ncode=none refused=0\n") != std::string::npos);
    assert(s.find("\nblock=") == std::string::npos); // Only the players still on the list.
    assert(noticed(s, "Block list emptied.") && sent_to(kFriend, "SBC hello ") == hellos + 1);
    const std::string emptied = w.link.take_blocks(); // The two comment lines alone.
    assert(emptied.rfind("# ", 0) == 0 && std::count(emptied.begin(), emptied.end(), '\n') == 2);
    assert(emptied.find("keep this file private") != std::string::npos); // Hashing every SteamID finds them.
    w.tick("unblock all"); // Already empty: no write.
    assert(w.link.take_blocks().empty());
  }
  reset();
  {
    World w;
    linked_guest(w);
    w.tick("block 2002");
    for (int i = 0; i < 3; ++i)
      w.tick("", 0, 0, 1000);
    assert(w.link.linked() && sent_to(kFriend, "SBC reject ") == 0 && noticed(w.status(), "Player blocked."));
  }
  reset();
  {
    World w; // A stranger in a friends-only lobby (as if Steam let her in by id) waits like one with a code.
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kStranger);
    w.tick("", 0, kStranger);
    std::string s = w.status();
    assert(saw("Stranger is in the lobby, not a Steam friend: waiting for the host's answer"));
    // Relay only before her session opens, so our IP address never reaches her game.
    assert(op_index("config 1001 104 0") >= 0 && op_index("config 1001 104 0") < op_index("session 1001 9009"));
    assert(saw("relay only (ICE off): Stranger is not a Steam friend"));
    assert(noticed(s, "A player who is not your Steam friend is asking to join.") && !noticed(s, "Stranger joined."));
    assert(s.find("\ncode=none refused=0\npending=9009 Stranger\n") != std::string::npos);
    assert(F.accepted == std::vector<uint64_t>{kStranger} && sent_to(kStranger, "SBC hello ") == 0);
    // Her hello and lines are not read: no accept, no chat, no invalid count. Our pings keep going.
    F.inbox.push_back({kStranger, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kStranger, accept()});
    F.inbox.push_back({kStranger, "junk"});
    w.tick("", 0, 0, 2000);
    assert(sent_to(kStranger, "SBC accept") == 0 && !w.link.linked() &&
           w.status().find("invalid=0") != std::string::npos);
    assert(sent_to(kStranger, "SBC" + std::to_string(kProtocol) + " ping ") >= 2 && !saw("Stranger silent"));
    w.tick("allow 9009");
    assert(saw("let Stranger in") && noticed(w.status(), "Stranger was let in.") &&
           sent_to(kStranger, "SBC hello ") == 1);
    assert(w.status().find("\npending=") == std::string::npos);
    F.inbox.push_back({kStranger, hello(kProtocol, "v1.2-dev", kBuild)});
    F.inbox.push_back({kStranger, accept()});
    w.tick();
    assert(w.link.linked() && sent_to(kStranger, "SBC accept") == 1);
    // Let in once, let in for this lobby: back from a drop, she is greeted with no new question.
    const int hellos = sent_to(kStranger, "SBC hello ");
    F.members[5000] = {kMe};
    w.tick();
    F.members[5000].push_back(kStranger);
    w.tick();
    assert(sent_to(kStranger, "SBC hello ") == hellos + 1 && count("waiting for the host's answer") == 1);
  }
  reset();
  {
    World w; // Gone before the answer is a no: back, she is told to leave at once and never asked again.
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.members[5000].push_back(kStranger);
    w.tick("", 0, 0, 50000);
    F.members[5000] = {kMe};
    w.tick();
    assert(noticed(w.status(), "Stranger left.") && w.status().find("\ncode=none refused=1\n") != std::string::npos);
    F.members[5000].push_back(kStranger);
    w.tick();
    assert(sent_to(kStranger, "SBC reject you cannot join this session again") == 1);
    assert(count("waiting for the host's answer") == 1 && w.status().find("\npending=") == std::string::npos);
    w.tick("", 0, 0, 60000); // Her first minute ran out while she was away: still no second question.
    assert(count("waiting for the host's answer") == 1 && sent_to(kStranger, "SBC hello ") == 0);
  }

  // Join by code and the host's approval, two Links. A hosts with who_can_join=code; B, not A's Steam friend, joins
  // with the code and hears she waits. A shows her as pending for the whole minute minus a little, greets her not,
  // reads nothing of hers and pings her, so neither side calls the other lost. A lets her in: the handshake runs as
  // with a friend. A removes her: B leaves with the reason on screen and no rejoin. B comes back with the code: A tells
  // her at once, B leaves again, and A never greets her or asks about her again.
  reset();
  {
    Two t;
    code_session(t);
    std::string a = t.a.status(Counters{}), b = t.b.status(Counters{});
    assert(saw("B: joining lobby 109775241346428561 (join code)") &&
           saw("B: joined lobby 109775241346428561 hosted by Me, not a Steam friend: waiting to be let in"));
    assert(noticed(b, "Joined Me's game. Waiting to be let in."));
    assert(a.find("\ncode=CCS-CBMH refused=0\npending=9009 Stranger\n") != std::string::npos);
    for (int i = 0; i < 58; ++i) {
      t.tick(t.a, 500);
      t.tick(t.b, 500);
    }
    assert(t.a.status(Counters{}).find("\npending=9009 Stranger\n") != std::string::npos && !t.a.linked());
    assert(sent_to(kStranger, "SBC hello ") == 0 && sent_to(kStranger, "SBC accept") == 0);
    assert(!saw("B: Me silent for 10 s") && !saw("A: Stranger silent") && !saw("A: hello from Stranger"));
    t.tick(t.a, 50, "allow 9009");
    assert(settle(t) && saw("A: hello from Stranger") && saw("B: Me accepted our hello"));
    assert(noticed(t.a.status(Counters{}), "Stranger was let in."));
    assert(t.a.say("salut"));
    t.tick(t.b, 50);
    assert(t.b.take_chat() == Texts{"in 1001 salut"});
    t.tick(t.a, 50, "remove 9009");
    t.tick(t.b, 50);
    b = t.b.status(Counters{});
    assert(!t.a.linked() && t.b.lobby() == 0 && saw("B: left lobby 109775241346428561: rejected by Me"));
    assert(noticed(b, "Me refused the link: you were removed from this session") &&
           b.find("rejoin=") == std::string::npos);
    assert(t.a.status(Counters{}).find("\ncode=CCS-CBMH refused=1\n") != std::string::npos);
    const int hellos = sent_to(kStranger, "SBC hello ");
    t.tick(t.a, 50); // A pass sees her gone, as one always does between a leave and a join a second apart.
    t.tick(t.b, 50, "join CCS-CBMH");
    finish_all();
    t.tick(t.b, 50);
    t.tick(t.a, 50);
    t.tick(t.b, 50);
    assert(t.b.lobby() == 0 &&
           noticed(t.b.status(Counters{}), "Me refused the link: you cannot join this session again"));
    for (int i = 0; i < 4; ++i) {
      t.tick(t.a, 600);
      t.tick(t.b, 600);
    }
    assert(sent_to(kStranger, "SBC hello ") == hellos &&
           t.a.status(Counters{}).find("\npending=") == std::string::npos);
    assert(count("A: Stranger is in the lobby") == 1 && !t.a.linked() && !t.b.linked());
  }

  // Deny and the minute's end, two Links: B hears why and leaves; A counts her in refused=; an answer after she left is
  // ignored. With no answer for 60 s she is refused the same way, at 60 s and not before.
  reset();
  {
    Two t;
    code_session(t);
    t.tick(t.a, 50, "deny 9009");
    t.tick(t.b, 50);
    assert(t.b.lobby() == 0 && noticed(t.b.status(Counters{}), "Me refused the link: you were not let in"));
    assert(noticed(t.a.status(Counters{}), "Stranger was not let in.") &&
           saw("A: refused Stranger (9009): you were not let in"));
    assert(t.a.status(Counters{}).find("\ncode=CCS-CBMH refused=1\n") != std::string::npos);
    t.tick(t.a, 50);
    t.tick(t.a, 50, "allow 9009");
    assert(saw("A: allow 9009 ignored: not in the lobby") && sent_to(kStranger, "SBC hello ") == 0);
  }
  reset();
  {
    Two t;
    code_session(t);
    const uint64_t asked = t.now;
    t.now = asked + kApprovalMs - 1;
    t.tick(t.a, 0);
    assert(t.a.status(Counters{}).find("\npending=9009 Stranger\n") != std::string::npos);
    t.tick(t.a, 1);
    t.tick(t.b, 50);
    assert(t.b.lobby() == 0 && noticed(t.b.status(Counters{}), "Me refused the link: no answer within 60 s"));
    assert(noticed(t.a.status(Counters{}), "Stranger was not let in: no answer within 60 s."));
    assert(t.a.status(Counters{}).find("\ncode=CCS-CBMH refused=1\npending=") == std::string::npos &&
           t.a.status(Counters{}).find("\ncode=CCS-CBMH refused=1\n") != std::string::npos);
  }

  // A stranger flooding lines while she waits, two Links: whatever she sends on channels 0, 1 and 2 (hellos, accepts,
  // chat, junk, pose and fight data) is released and dropped, logged once per channel at most, never handed to Lua,
  // never answered, and her place stays pending. Once refused, her flood is ignored and logged once.
  reset();
  {
    Two t;
    code_session(t);
    const int notices = count("A: ");
    for (int i = 0; i < 100; ++i) {
      inbox(0, kChannel)
          .push_back({kStranger, i % 4 == 0   ? hello(kProtocol, "x", kBuild)
                                 : i % 4 == 1 ? accept()
                                 : i % 4 == 2 ? say_line("spam " + std::to_string(i))
                                              : std::string(600, 'j')});
      inbox(0, kPoseChannel).push_back({kStranger, "SBT flood"});
      inbox(0, kFightChannel).push_back({kStranger, fight_tag() + " on"});
    }
    const int released = F.released;
    for (int i = 0; i < 8; ++i)
      t.tick(t.a, 5);
    assert(F.released == released + 300 && inbox(0, kChannel).empty());
    assert(!t.a.linked() && !t.a.chat_waiting() && t.a.take_fight().empty() && sink[0].empty());
    assert(sent_to(kStranger, "SBC accept") == 0 && sent_to(kStranger, "SBC hello ") == 0);
    assert(count("A: dropped pose data from Stranger: before the handshake") == 1);
    assert(count("A: dropped fight data from Stranger: before the handshake") == 1 && !saw("A: invalid message"));
    assert(count("A: ") <= notices + 2 &&
           t.a.status(Counters{}).find("\npending=9009 Stranger\n") != std::string::npos);
    for (auto &e : events)
      assert(e.find("spam") == std::string::npos);
    t.tick(t.a, 50, "deny 9009");
    for (int i = 0; i < 40; ++i)
      inbox(0, kChannel).push_back({kStranger, say_line("more spam")});
    t.tick(t.a, 5);
    t.tick(t.a, 5);
    t.tick(t.a, 5);
    assert(inbox(0, kChannel).empty() && count("A: ignored messages from 9009: refused by the host") == 1);
    assert(!t.a.chat_waiting());
  }

  // Relay only with a stranger, two Links: each game turns ICE off before its first session with the other (the host
  // before she pings her, the joiner before her hello), so neither learns the other's IP address. It stays off through
  // the handshake, and hosting again gives the Steam client's setting back. A friend's session never changes it.
  reset();
  {
    Two t;
    code_session(t);
    assert(op_index("config 1001 104 0") >= 0 && op_index("config 1001 104 0") < op_index("session 1001 9009"));
    assert(op_index("config 9009 104 0") >= 0 && op_index("config 9009 104 0") < op_index("session 9009 1001"));
    assert(saw("A: relay only (ICE off): Stranger is not a Steam friend") &&
           saw("B: relay only (ICE off): Me is not a Steam friend"));
    t.tick(t.a, 50, "allow 9009");
    assert(settle(t) && ops_with("config ") == 2);
    t.tick(t.a, 50, "leave");
    t.tick(t.a, 50, "host");
    assert(ops_with("config 1001 104 -1") == 1 && ops_with("config ") == 3);
  }
  // Relay only refused (fail closed): ICE stays on, her session request waits and nothing goes to her, her answer
  // included. The next try comes 1 s later; once Steam takes it, the hello goes out after it.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.refuse_ice = kMe;
    F.members[5000].push_back(kStranger);
    w.tick("", 0, kStranger);
    assert(has_op("config 1001 104 0 refused") && !has_op("config 1001 104 0"));
    assert(saw("Steam refused relay only, try 1/3: Stranger is not a Steam friend"));
    assert(saw("session request from Stranger held: no relay only yet") && F.accepted.empty());
    assert(noticed(w.status(), "A player who is not your Steam friend is asking to join."));
    w.tick("allow 9009", 0, 0, 600); // Let in under 1 s after the try: no new try, no hello.
    assert(ops_with("config 1001 104 0") == 1 && F.sent.empty() && F.sessions.empty());
    F.refuse_ice = 0;
    w.tick("", 0, 0, 400);
    assert(op_index("config 1001 104 0") >= 0 && op_index("config 1001 104 0") < op_index("session 1001 9009"));
    assert(saw("relay only (ICE off): Stranger is not a Steam friend") && sent_to(kStranger, "SBC hello ") == 1);
    w.tick("", 0, kStranger);
    assert(F.accepted == std::vector<uint64_t>{kStranger});
  }
  // Three refusals 1 s apart: the host refuses her with a notice. Nothing ever went to her, the reject included.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("host");
    finish_all();
    w.tick();
    F.refuse_ice = kMe;
    F.members[5000].push_back(kStranger);
    w.tick("", 0, kStranger);
    w.tick("", 0, 0, 1000);
    assert(ops_with("config 1001 104 0 refused") == 2 && w.status().find("\npending=9009 ") != std::string::npos);
    w.tick("", 0, 0, 1000);
    std::string s = w.status();
    assert(ops_with("config 1001 104 0 refused") == 3 && s.find("\npending=") == std::string::npos);
    assert(saw("no link with Stranger: Steam refused relay only 3 times") &&
           saw("refused Stranger (9009): relay only failed"));
    assert(noticed(s, "Stranger was refused: Steam would not set relay only."));
    w.tick("", 0, kStranger, 10000); // Her new request and our reject 10 s later stay held too.
    assert(F.sent.empty() && F.sessions.empty() && F.accepted.empty() && w.link.lobby() == 5000);
    // Her rejects each 10 s ask Steam again, counted for nobody: once she leaves, the next stranger who joins gets her
    // own 3 tries 1 s apart.
    for (int i = 0; i < 4; ++i)
      w.tick("", 0, 0, 10000);
    assert(!saw("try 4/3") && count("Steam refused relay only: Stranger is not a Steam friend") >= 4);
    F.members[5000] = {kMe, kOther};
    w.tick("", 0, 0, 1000);
    assert(saw("Steam refused relay only, try 1/3: Third is not a Steam friend"));
    w.tick("", 0, 0, 1000);
    assert(saw("try 2/3: Third") && !saw("no link with Third"));
    w.tick("", 0, 0, 1000);
    assert(saw("try 3/3: Third") && saw("no link with Third: Steam refused relay only 3 times"));
  }
  // Refusals outside any lobby (three cancelled match searches) count for none: the stranger who joins the lobby
  // hosted next gets her 3 tries 1 s apart.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    F.refuse_ice = kMe;
    for (int i = 0; i < 3; ++i) {
      w.tick("match search ffa xion xion");
      w.tick("match cancel");
    }
    assert(ops_with("config 1001 104 0 refused") == 3 && count("Steam refused relay only: match session") == 3);
    w.tick("host");
    finish_all();
    w.tick("", 0, 0, 1000); // Past the 1 s after the last refusal.
    F.members[5000].push_back(kStranger);
    w.tick("", 0, kStranger);
    assert(saw("Steam refused relay only, try 1/3: Stranger is not a Steam friend"));
    w.tick("", 0, 0, 1000);
    assert(ops_with("config 1001 104 0 refused") == 5 && w.status().find("\npending=9009 ") != std::string::npos);
    w.tick("", 0, 0, 1000);
    assert(saw("refused Stranger (9009): relay only failed") && !saw("try 4/3"));
  }
  // A friend needs no relay only: a Steam that refuses it changes nothing for her.
  reset();
  {
    World w;
    F.refuse_ice = kMe;
    linked_host(w);
    assert(w.link.linked() && ops_with("config ") == 0 && sent_to(kFriend, "SBC accept") == 1);
  }
  // Two Links, the joiner's Steam refusing relay only: she answers nothing of the host's (no session of hers opens),
  // then leaves after 3 tries with a notice.
  reset();
  {
    Two t;
    F.refuse_ice = kStranger;
    code_session(t);
    assert(has_op("config 9009 104 0 refused") &&
           saw("B: Steam refused relay only, try 1/3: Me is not a Steam friend"));
    t.tick(t.a, 50, "allow 9009"); // The host's hello waits in her inbox.
    t.tick(t.b, 1000);
    assert(t.b.lobby() == kCodeLobby && ops_with("config 9009 104 0 refused") == 2);
    t.tick(t.b, 1000);
    assert(ops_with("config 9009 104 0 refused") == 3 && t.b.lobby() == 0);
    assert(saw("B: no link with Me: Steam refused relay only 3 times"));
    assert(noticed(t.b.status(Counters{}), "Left Me's game: Steam would not set relay only."));
    assert(sent_to(kMe, "SBC hello ") == 0 && !F.sessions.count({kStranger, kMe}));
    for (auto &sent : F.sent)
      assert(sent.from != kStranger);
  }
  // A friend with the code: no question, the usual handshake, the usual notices on both sides.
  reset();
  {
    Two t;
    code_session(t, true);
    assert(settle(t) && t.a.status(Counters{}).find("\npending=") == std::string::npos && ops_with("config ") == 0);
    assert(noticed(t.a.status(Counters{}), "Kaanta joined.") && noticed(t.b.status(Counters{}), "Joined Me's game."));
    assert(!saw("not a Steam friend") &&
           t.a.status(Counters{}).find("\ncode=CCS-CBMH refused=0\n") != std::string::npos);
  }

  // Answers end with the lobby, two Links: A removes Kaanta and leaves; Kaanta hosts and A joins her: they link.
  reset();
  {
    Two t;
    code_session(t, true);
    assert(settle(t));
    t.tick(t.a, 50, "remove 2002");
    t.tick(t.b, 50);
    assert(t.b.lobby() == 0 && sent_to(kFriend, "SBC reject ") == 1);
    t.tick(t.a, 50, "leave");
    t.tick(t.b, 50, "host");
    finish_all();
    t.tick(t.b, 50);
    t.tick(t.a, 50, "join " + std::to_string(t.b.lobby()));
    finish_all();
    t.tick(t.a, 50);
    t.tick(t.b, 50);
    assert(settle(t));
    for (int i = 0; i < 12; ++i) {
      t.tick(t.a, 1000);
      t.tick(t.b, 1000);
    }
    assert(t.a.linked() && t.b.linked() && sent_to(kFriend, "SBC reject ") == 1 && sent_to(kMe, "SBC reject ") == 0);
  }

  // coop report is passed to the caller once.
  reset();
  {
    World w;
    assert(w.link.ready(L"SB.exe") == Link::Ready::now);
    w.tick("report");
    assert(w.link.take_report() && !w.link.take_report());
  }

  // Journal: numbered, repeats collapsed into a count, the last 100 lines kept.
  {
    Journal j;
    assert(j.last() == "none");
    assert(j.add("a", "T1") == std::vector<std::string>{"T1 #1 a"});
    assert(j.add("b", "T2") == std::vector<std::string>{"T2 #2 b"});
    assert(j.add("b", "T3").empty() && j.add("b", "T4").empty());
    assert(j.last() == "#2 b (x3)");
    auto lines = j.add("c", "T5");
    assert(lines.size() == 2 && lines[0] == "T4 #2 repeated 3 times in all" && lines[1] == "T5 #3 c");
    for (int i = 0; i < 200; ++i)
      j.add("e" + std::to_string(i), "T");
    assert(j.recent().size() == 100 && j.recent().back() == "T #203 e199");
  }

  // One Link hosting Kaanta (linked_host): nothing before Lua's first payload; a payload bike_ok() refuses is not kept;
  // ours goes once to her past the handshake, reliable on channel 0, and once at each change; a send Steam refuses goes
  // at the next pass; her hello again and her return from lost send ours again; hers is her bike_of= line after the
  // member= lines, the latest only; it goes when she leaves the lobby.
  reset();
  {
    World w;
    const std::string bike = "SBC" + std::to_string(kProtocol) + " bike ";
    linked_host(w);
    w.tick();
    assert(sent_to(kFriend, bike) == 0 && !w.link.bike("park /a 1 2 3") && !w.link.bike(""));
    assert(w.link.bike("park /game/map 1 2 3 4 5 6"));
    w.tick();
    w.tick();
    assert(sent_to(kFriend, bike + "park /game/map 1 2 3 4 5 6") == 1);
    for (auto &s : F.sent)
      if (s.text.rfind(bike, 0) == 0)
        assert(s.flags == kReliable && s.channel == kChannel);
    assert(w.link.bike("none"));
    F.send_result = 25;
    w.tick();
    F.send_result = 1;
    w.tick();
    assert(sent_to(kFriend, bike + "none") == 1);
    F.inbox.push_back({kFriend, hello(kProtocol, "v1.2-dev", kBuild)});
    w.tick();
    w.tick();
    assert(sent_to(kFriend, bike + "none") == 2);
    w.tick("", 0, 0, 10000);
    assert(saw("Kaanta silent for 10 s: lost"));
    F.inbox.push_back({kFriend, ping(5, 5)});
    w.tick();
    w.tick();
    assert(saw("Kaanta is back") && sent_to(kFriend, bike + "none") == 3);
    F.inbox.push_back({kFriend, bike + "park /game/b 0 0 0 0 0 0"});
    F.inbox.push_back({kFriend, bike + "park /game/b 9 0 0 0 0 0"});
    w.tick();
    const std::string s = w.status();
    assert(s.find("\nbike_of=" + std::to_string(kFriend) + " park /game/b 9 0 0 0 0 0\n") != std::string::npos &&
           s.find(" park /game/b 0 0 0 0 0 0\n") == std::string::npos && s.rfind("\nmember=") < s.find("\nbike_of="));
    auto &members = F.members[w.link.lobby()];
    members.erase(std::remove(members.begin(), members.end(), kFriend), members.end());
    w.tick();
    assert(saw("Kaanta left the lobby") && w.status().find("\nbike_of=") == std::string::npos);
  }

  std::puts("link_core_test: ok");
}
