// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO peer proofs in the link against the shared fake Steam (fake_steam.h), several Links through its Mesh: the
// host of a Public online session or a Public match lobby writes her proof in sbo_proof, a joiner checks it before her
// first hello and sends her own in that hello, the host refuses a joiner whose proof fails and leaves a hello whose
// check waits unanswered, the Public tab hides rows whose proof fails, Friends and Invitation sessions carry no proof,
// a running session is never checked again and a guest who left checks the next host again.
#include "fake_steam.h"

namespace {
using Texts = std::vector<std::string>;
const std::string kTag = lobby_tag(kBuild);
std::string id(uint64_t n) { return std::to_string(n); }

// The channel-0 hellos from one id, to another (0: to anyone), in the order sent.
Texts hellos(uint64_t from, uint64_t to = 0) {
  Texts out;
  for (auto &s : F.sent)
    if (s.from == from && (!to || s.to == to) && s.channel == kChannel && s.text.rfind("SBC hello ", 0) == 0)
      out.push_back(s.text);
  return out;
}
// Every channel-0 hello any link sent.
Texts all_hellos() {
  Texts out;
  for (auto &s : F.sent)
    if (s.channel == kChannel && s.text.rfind("SBC hello ", 0) == 0)
      out.push_back(s.text);
  return out;
}
size_t fields(const std::string &line) { return static_cast<size_t>(std::count(line.begin(), line.end(), ' ')) + 1; }
// The notices of a status, oldest first, without their numbers.
Texts notices(const std::string &status) {
  Texts out;
  for (size_t at = 0, end; at < status.size(); at = end + 1) {
    end = status.find('\n', at);
    if (status.compare(at, 7, "notice=") == 0) {
      const size_t space = status.find(' ', at);
      out.push_back(status.substr(space + 1, end - space - 1));
    }
  }
  return out;
}
// Time moves on by ms, in rounds of 50 ms.
void advance(Mesh &m, uint64_t ms) {
  for (uint64_t t = 0; t < ms; t += 50)
    m.round();
}
// Link i hosts an online session with these words after host; its lobby id.
uint64_t host(Mesh &m, int i, const std::string &how) {
  m.tick(i, "host " + how);
  m.round();
  return m[i].lobby();
}
// Whether link i keeps the member with this SteamID as a peer past the handshake both ways.
bool linked_to(Mesh &m, int i, uint64_t other) {
  for (auto &p : m[i].peers())
    if (p.id == other)
      return p.compatible && p.accepted;
  return false;
}
// A lobby made by hand: its owner (its one member), its ELobbyType, its member limit and its data.
void lobby_of(uint64_t lobby, uint64_t owner, int type, int limit, const std::map<std::string, std::string> &data) {
  F.members[lobby] = {owner};
  F.owner[lobby] = owner;
  F.type[lobby] = type;
  F.limit[lobby] = limit;
  F.data[lobby] = data;
}
// The rows of an online session hosted by owner, as her game writes them, without a proof.
std::map<std::string, std::string> rows(uint64_t owner) {
  return {{kLobbyKey, kTag}, {kListKey, "1"}, {kOwnerKey, id(owner)}, {kHostKey, "Host"}, {kPlayersKey, "1/2"}};
}
const std::map<std::string, std::string> kOpenFfa = {{kLobbyKey, kTag},     {kModeKey, "ffa"}, {kStateKey, "open"},
                                                     {kRoomKey, "xion"},    {kHallKey, "xion"}};
const std::string kNeedsSignIn = "SBC reject this public session needs a valid SBO sign-in";
} // namespace

int main() {
  // no_sign_in: a build without the sign-in (link/protocol.h's kSignIn) keeps public play as before it. The host of a
  // Public online session writes no sbo_proof and asks none: a joiner with no proof links with 5-field hellos.
  // tools/install.py builds this test a second time with SBO_AUTH_LOCAL for the checks below.
  if (!kSignIn) {
    reset();
    Mesh m(2);
    m[0].set_proof("ok.x.sig");
    m[1].set_proof("");
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    assert(L && m.settle(2) && !F.data[L].count(kProofKey) && !m[0].public_play() && !m[1].public_play());
    assert(!m[1].waits_proof() && linked_to(m, 0, kPlayer[1]) && linked_to(m, 1, kPlayer[0]));
    for (auto &h : all_hellos())
      assert(fields(h) == 5);
    // Its Public tab shows rows with no proof or a bad one: it checks none.
    reset();
    Mesh l(1);
    auto bad = rows(kPlayer[4]);
    bad[kProofKey] = "bad";
    lobby_of(7000, kPlayer[3], kPublic, 2, rows(kPlayer[3]));
    lobby_of(7001, kPlayer[4], kPublic, 2, bad);
    l.tick(0, "list public");
    l.round();
    assert(l.status(0).find("\nlist=public done 2\n") != std::string::npos);
    std::puts("link_proof_test: ok (no sign-in)");
    return 0;
  }

  // public_host_writes_proof: the host of a Public online session writes her proof in sbo_proof at create, and again
  // when it changes.
  reset();
  {
    Mesh m(1);
    const uint64_t L = host(m, 0, "public");
    assert(L && F.data[L][kProofKey] == fake_proof(kPlayer[0]) && m[0].public_play() && !m[0].waits_proof());
    m[0].set_proof("ok.x.sig");
    m.round();
    assert(F.data[L][kProofKey] == "ok.x.sig");
  }

  // friends_untouched: a Friends only and an Invitation session ask no proof: a joiner with none links. No sbo_proof is
  // written. Every hello has its 5 fields.
  for (const char *how : {"friends", "invitation"}) {
    reset();
    Mesh m(2);
    m[1].set_proof("");
    const uint64_t L = host(m, 0, how);
    m.tick(1, "join " + id(L));
    assert(m.settle(2) && !F.data[L].count(kProofKey) && !m[0].public_play() && !m[1].public_play());
    assert(!m[1].waits_proof() && !hellos(kPlayer[0]).empty() && !hellos(kPlayer[1]).empty());
    for (auto &h : all_hellos())
      assert(fields(h) == 5);
  }

  // joiner_sends_proof: the joiner's first hello to the host of a Public online session ends with her proof. The
  // host's hellos carry none.
  reset();
  {
    Mesh m(2);
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    assert(m.settle(2) && m[1].public_play());
    const Texts mine = hellos(kPlayer[1], kPlayer[0]);
    const std::string end = " " + fake_proof(kPlayer[1]);
    assert(!mine.empty() && fields(mine[0]) == 6 &&
           mine[0].compare(mine[0].size() - end.size(), end.size(), end) == 0);
    for (auto &h : hellos(kPlayer[0]))
      assert(fields(h) == 5);
  }

  // host_refuses_bad_proof and no_checker_fails_closed: a joiner whose proof fails (another player's, or any with no
  // checker set) is refused with the reason and leaves. The host keeps hosting, counts her and shows no notice for it.
  for (const bool no_checker : {false, true}) {
    reset();
    Mesh m(2);
    if (no_checker)
      m[0].set_proof_check(nullptr);
    else
      m[1].set_proof(fake_proof(kPlayer[2]));
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    advance(m, 2000);
    assert(sent_to(kPlayer[1], kNeedsSignIn) >= 1 && m[1].lobby() == 0 && m[0].proof_counts().players == 1);
    assert(m[0].lobby() == L && m[0].host() && m[0].proof_counts().hosts == 0 && !linked_to(m, 0, kPlayer[1]));
    assert((notices(m.status(0)) ==
            Texts{"Hosting a public session: other players can find it in Find a session.", "P2 joined."}));
    assert(saw("P1: refused P2 (" + id(kPlayer[1]) + "): this public session needs a valid SBO sign-in"));
  }

  // joiner_leaves_bad_host: a host whose proof fails is left before any hello, and counted.
  reset();
  {
    Mesh m(2);
    const uint64_t L = host(m, 0, "public");
    F.data[L][kProofKey] = "bad";
    m.tick(1, "join " + id(L));
    advance(m, 2000);
    assert(m[1].lobby() == 0 && m[1].proof_counts().hosts == 1 && hellos(kPlayer[1]).empty());
    assert(saw("P2: the host of lobby " + id(L) + " has no valid SBO sign-in") && m[0].proof_counts().players == 0);
  }

  // joiner_waits_for_proof: a joiner with no proof yet holds her hello and stays in the lobby. Once her login brings
  // one, she checks the host and links.
  reset();
  {
    Mesh m(2);
    m[1].set_proof("");
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    advance(m, 2000);
    assert(m[1].lobby() == L && m[1].waits_proof() && m[1].public_play() && hellos(kPlayer[1]).empty());
    assert(!m[0].waits_proof() && !m[1].linked());
    m[1].set_proof(fake_proof(kPlayer[1]));
    assert(m.settle(2) && !m[1].waits_proof());
  }

  // proof_failed_leaves: the login ended with no proof: a joiner who waits for one leaves, once. The host stays.
  reset();
  {
    Mesh m(2);
    m[1].set_proof("");
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    advance(m, 500);
    assert(m[1].waits_proof() && m[1].proof_failed() && m[1].lobby() == 0 && !m[1].public_play());
    assert(!m[1].proof_failed() && !m[0].proof_failed() && m[0].lobby() == L && m[0].host());
  }

  // no_recheck: a running session is never checked again, whatever the checker says later.
  reset();
  {
    Mesh m(2);
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    assert(m.settle(2));
    m[0].set_proof_check([](uint64_t, const std::string &) { return ProofCheck::fail; });
    m[1].set_proof_check([](uint64_t, const std::string &) { return ProofCheck::fail; });
    advance(m, 30000);
    assert(linked_to(m, 0, kPlayer[1]) && linked_to(m, 1, kPlayer[0]) && m[1].lobby() == L);
    assert(m[0].proof_counts().players == 0 && m[1].proof_counts().hosts == 0);
  }

  // public_rows_need_proofs: the Public tab hides a row whose proof fails or is missing. The Friends tab checks none.
  reset();
  {
    Mesh m(1);
    auto good = rows(kPlayer[3]), bad = rows(kPlayer[4]);
    good[kProofKey] = fake_proof(kPlayer[3]);
    bad[kProofKey] = "bad";
    lobby_of(7000, kPlayer[3], kPublic, 2, good);
    lobby_of(7001, kPlayer[4], kPublic, 2, bad);
    lobby_of(7002, kPlayer[5], kPublic, 2, rows(kPlayer[5]));
    m.tick(0, "list public");
    m.round();
    const std::string s = m.status(0);
    assert(s.find("\nlist=public done 1\n") != std::string::npos && s.find("\nsession=7000 ") != std::string::npos);
    assert(saw("P1: list public done: 1 shown, 2 hidden"));
  }
  reset();
  {
    Mesh m(1);
    auto pal = rows(kFriend);
    pal.erase(kListKey);
    pal[kProofKey] = "bad";
    lobby_of(7100, kFriend, kFriendsOnly, 2, pal);
    F.friend_lobby = {{kFriend, 7100}};
    m.tick(0, "list friends");
    m.round();
    const std::string s = m.status(0);
    assert(s.find("\nlist=friends done 1\n") != std::string::npos && s.find("\nsession=7100 ") != std::string::npos);
  }

  // sbo_names: with the glue's reader of a proof's SBO name, the host of a Public online session writes her SBO name
  // in sbo_host. Each side shows the other's SBO name from the proof that passed. The Public tab shows a row's SBO
  // name from its proof. A Friends only session keeps Steam names and writes the host's Steam name.
  {
    const auto nam = [](const std::string &proof) {
      return proof == fake_proof(kPlayer[0])   ? std::string("Lyra")
             : proof == fake_proof(kPlayer[1]) ? std::string("Ana Lia")
             : proof == fake_proof(kPlayer[3]) ? std::string("Kaya")
                                               : std::string();
    };
    reset();
    Mesh m(2);
    m[0].set_proof_name(nam);
    m[1].set_proof_name(nam);
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    assert(m.settle(2) && F.data[L][kHostKey] == "Lyra");
    assert(m.status(0).find("\nmember=" + id(kPlayer[1]) + " ") != std::string::npos &&
           m.status(0).find(" Ana Lia\n") != std::string::npos);
    assert(m.status(1).find("peer=" + id(kPlayer[0]) + " name=Lyra ") != std::string::npos);
    // A name kept from a lobby she left does not follow her: the next lobby shows what its own proofs name.
    m.tick(1, "leave");
    m.round();
    m[1].set_proof_name([](const std::string &) { return std::string(); });
    m.tick(1, "join " + id(L));
    assert(m.settle(2) && m.status(1).find("peer=" + id(kPlayer[0]) + " name=P1 ") != std::string::npos);
    reset();
    Mesh f(2);
    f[0].set_proof_name(nam);
    f[1].set_proof_name(nam);
    const uint64_t P = host(f, 0, "friends");
    f.tick(1, "join " + id(P));
    // The fake Steam's own persona is "Me".
    assert(f.settle(2) && F.data[P][kHostKey] == "Me" && f.status(1).find(" name=P1 ") != std::string::npos);
    reset();
    Mesh l(1);
    l[0].set_proof_name(nam);
    auto good = rows(kPlayer[3]);
    good[kProofKey] = fake_proof(kPlayer[3]);
    lobby_of(7000, kPlayer[3], kPublic, 2, good);
    l.tick(0, "list public");
    l.round();
    assert(l.status(0).find("\nsession=7000 ") != std::string::npos &&
           l.status(0).find(" Kaya\n") != std::string::npos);
    // The Friends tab checks no proof: its rows keep sbo_host even when a proof there would name someone.
    reset();
    Mesh fl(1);
    fl[0].set_proof_name(nam);
    auto pal = rows(kFriend);
    pal.erase(kListKey);
    pal[kProofKey] = fake_proof(kPlayer[3]);
    lobby_of(7100, kFriend, kFriendsOnly, 2, pal);
    F.friend_lobby = {{kFriend, 7100}};
    fl.tick(0, "list friends");
    fl.round();
    assert(fl.status(0).find("\nsession=7100 ") != std::string::npos &&
           fl.status(0).find(" Host\n") != std::string::npos && fl.status(0).find("Kaya") == std::string::npos);
  }

  // quick_match_skips_bad_host: quick match leaves a Public match lobby whose owner's proof fails, skips it and
  // searches again.
  reset();
  {
    Mesh m(1);
    auto bad = kOpenFfa;
    bad[kProofKey] = "bad";
    lobby_of(7000, kPlayer[7], kPublic, kMatchMembers, bad);
    m.tick(0, "match search ffa xion xion");
    advance(m, 500);
    assert(has_op("join 1001 7000") && m[0].lobby() && m[0].lobby() != 7000 && m[0].host() && m[0].match());
    assert(ops_with("search 1001") == 2 && m[0].proof_counts().hosts == 1);
    assert(saw("P1: the host of lobby 7000 has no valid SBO sign-in") && hellos(kPlayer[0], kPlayer[7]).empty());
  }

  // new_owner_writes_proof: the owner of a Public match lobby leaves: the new owner writes her proof.
  reset();
  {
    Mesh m(2);
    m.tick(0, "match search ffa xion xion");
    advance(m, 200);
    const uint64_t L = m[0].lobby();
    assert(L && m[0].host() && F.data[L][kProofKey] == fake_proof(kPlayer[0]) && m[0].public_play());
    m.tick(1, "match search ffa xion xion");
    advance(m, 200);
    assert(m[1].lobby() == L && m.settle(2) && m[1].public_play());
    m.tick(0, "leave");
    advance(m, 200);
    assert(m[1].lobby() == L && m[1].host() && F.data[L][kProofKey] == fake_proof(kPlayer[1]));
  }

  // host_proof_lapses (Review Focus 5): the host's proof lapses while she hosts: a new joiner leaves before any hello,
  // the running session stays.
  reset();
  {
    Mesh m(3);
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    assert(m.settle(2));
    m[0].set_proof("");
    assert(F.data[L][kProofKey].empty());
    m.tick(2, "join " + id(L));
    advance(m, 2000);
    assert(m[2].lobby() == 0 && m[2].proof_counts().hosts == 1 && hellos(kPlayer[2], kPlayer[0]).empty());
    assert(m[1].lobby() == L && linked_to(m, 0, kPlayer[1]) && linked_to(m, 1, kPlayer[0]));
  }

  // next_host_checked: leave() forgets that a host's proof passed. A guest who linked with the host of a Public online
  // session, then left, checks the next host she joins: one whose proof fails is left before any hello, and counted.
  reset();
  {
    Mesh m(3);
    const uint64_t A = host(m, 0, "public");
    m.tick(1, "join " + id(A));
    assert(m.settle(2) && m[1].proof_counts().hosts == 0);
    m.tick(1, "leave");
    m.round();
    const uint64_t B = host(m, 2, "public");
    F.data[B][kProofKey] = "bad";
    m.tick(1, "join " + id(B));
    advance(m, 2000);
    assert(m[1].lobby() == 0 && m[1].proof_counts().hosts == 1 && hellos(kPlayer[1], kPlayer[2]).empty());
    assert(!linked_to(m, 1, kPlayer[2]) && m[2].proof_counts().players == 0);
  }
  // The same in a Public match lobby: a guest who linked, left, then found the lobby again once its host's proof
  // failed leaves it before any new hello and searches again (requeue()).
  reset();
  {
    Mesh m(2);
    m.tick(0, "match search ffa xion xion");
    advance(m, 200);
    const uint64_t L = m[0].lobby();
    m.tick(1, "match search ffa xion xion");
    advance(m, 200);
    assert(m[1].lobby() == L && m.settle(2) && m[1].proof_counts().hosts == 0);
    m.tick(1, "leave");
    advance(m, 200);
    F.data[L][kProofKey] = "bad";
    const size_t greeted = hellos(kPlayer[1], kPlayer[0]).size();
    m.tick(1, "match search ffa xion xion");
    advance(m, 500);
    assert(m[1].lobby() != L && m[1].proof_counts().hosts == 1 && hellos(kPlayer[1], kPlayer[0]).size() == greeted);
    assert(!linked_to(m, 1, kPlayer[0]) && !linked_to(m, 0, kPlayer[1]));
  }

  // unknown_kid_waits: a proof signed with a key we do not have yet waits. The host leaves that hello unanswered, with
  // no reject and no count; her hello goes again each 10 s, so a later one is checked. A joiner whose check of the
  // host waits holds her hello and stays in the lobby.
  reset();
  {
    Mesh m(3);
    m[1].set_proof("wait." + id(kPlayer[1]) + ".sig");
    const uint64_t L = host(m, 0, "public");
    m.tick(1, "join " + id(L));
    advance(m, 3000);
    assert(m[1].lobby() == L && sent_to(kPlayer[1], "SBC reject") == 0 && m[0].proof_counts().players == 0);
    assert(std::none_of(m[0].peers().begin(), m[0].peers().end(), [](const Peer &p) { return p.compatible; }));
    m[1].set_proof(fake_proof(kPlayer[1]));
    advance(m, 12000);
    assert(m.settle(2) && m[0].proof_counts().players == 0);
    F.data[L][kProofKey] = "wait." + id(kPlayer[0]) + ".sig";
    m.tick(2, "join " + id(L));
    advance(m, 3000);
    assert(m[2].lobby() == L && hellos(kPlayer[2], kPlayer[0]).empty() && m[2].proof_counts().hosts == 0);
  }

  // match_guests_check_each_other: in a Public match lobby every guest greets every member. A third member with no
  // valid proof (a patched game that never greets the host) greets the honest guest: she is refused and counted, never
  // answered or linked. The honest guest's hello to her carries her proof.
  reset();
  {
    Mesh m(2);
    m.tick(0, "match search ffa xion xion");
    advance(m, 200);
    const uint64_t L = m[0].lobby();
    m.tick(1, "match search ffa xion xion");
    advance(m, 200);
    assert(m[1].lobby() == L && m.settle(2));
    F.members[L].push_back(kPlayer[2]);
    advance(m, 200);
    const Texts mine = hellos(kPlayer[1], kPlayer[2]);
    assert(!mine.empty() && fields(mine[0]) == 6 && mine[0].find(fake_proof(kPlayer[1])) != std::string::npos);
    inbox(1, kChannel).push_back({kPlayer[2], hello(kProtocol, "v1.2-dev", kBuild)});
    inbox(1, kChannel).push_back({kPlayer[2], accept()});
    advance(m, 2000);
    assert(std::none_of(F.sent.begin(), F.sent.end(), [](const Sent &s) {
      return s.from == kPlayer[1] && s.to == kPlayer[2] && s.text == accept();
    }));
    assert(!linked_to(m, 1, kPlayer[2]) && m[1].proof_counts().players == 1 && m[1].lobby() == L);
    assert(saw("P2: refused P3 (" + id(kPlayer[2]) + "): this public session needs a valid SBO sign-in"));
    assert(linked_to(m, 1, kPlayer[0]) && linked_to(m, 0, kPlayer[1]) && m[0].proof_counts().players == 0);
  }

  // match_guest_waits_for_proof: a guest of a Public match lobby with no proof yet greets nobody, the other guests
  // included. Once her login brings one, all three link, each guest checking the other's proof.
  reset();
  {
    Mesh m(3);
    m[2].set_proof("");
    m.tick(0, "match search ffa xion xion");
    advance(m, 200);
    const uint64_t L = m[0].lobby();
    m.tick(1, "match search ffa xion xion");
    advance(m, 200);
    m.tick(2, "match search ffa xion xion");
    advance(m, 2000);
    assert(m[1].lobby() == L && m[2].lobby() == L && m[2].waits_proof() && hellos(kPlayer[2]).empty());
    assert(!linked_to(m, 1, kPlayer[2]) && !linked_to(m, 0, kPlayer[2]));
    m[2].set_proof(fake_proof(kPlayer[2]));
    assert(m.settle(3) && m[1].proof_counts().players == 0 && m[2].proof_counts().players == 0);
    const Texts theirs = hellos(kPlayer[2], kPlayer[1]);
    assert(!theirs.empty() && fields(theirs[0]) == 6);
  }

  std::puts("link_proof_test: ok");
}
