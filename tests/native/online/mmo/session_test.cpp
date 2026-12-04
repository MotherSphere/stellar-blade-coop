// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/session.h on a fake clock: hello every 500 ms and the end after 10, the welcome, presence at 10 a second
// and never before a place, ping every 2 s, the ack of a rel at the next datagram, rel numbers delivered in order only,
// the roster, mid and far sets by tick, chat and notice lines with no full SteamID, the clock sample of the lowest rtt,
// 15 s of silence, the relay's bye and our leave sent three times; the look in hello and presence, a profile on the
// reliable queue at a change, its resends and the give-up with bye lost.
#include "online/mmo/session.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo;

namespace {
void le(std::string &s, uint64_t v, int n) {
  for (int i = 0; i < n; ++i)
    s.push_back(char(v >> (8 * i)));
}
std::vector<In> parse(const std::string &s) {
  std::vector<In> out;
  assert(read(reinterpret_cast<const uint8_t *>(s.data()), s.size(), out));
  return out;
}
std::string welcome(uint16_t channel, uint64_t server_ms = 1795564800000ull) {
  std::string s(1, char(kWelcome));
  le(s, 1, 2), le(s, 0x77c240fe, 4), le(s, channel, 2), le(s, server_ms, 8);
  return s;
}
std::string pong(uint32_t echo, uint64_t server_ms) {
  std::string s(1, char(kPong));
  le(s, echo, 4), le(s, server_ms, 8);
  return s;
}
std::string rel(uint16_t n, const std::string &inner) {
  std::string s(1, char(kRel));
  le(s, n, 2);
  return s + inner;
}
std::string add(uint8_t slot, uint64_t id, const std::string &name, uint8_t flags = 0) {
  std::string s(1, char(kRosterAdd));
  s += char(slot), le(s, id, 8), le(s, 0, 4), s += char(flags), s += char(name.size()), s += name;
  return s;
}
std::string batch(Kind k, uint16_t tick, uint8_t count) {
  std::string s(1, char(k));
  le(s, tick, 2), s += char(count), s += std::string((k == kMid ? 25 : 8) * count, '\0');
  return s;
}
bool has(const std::vector<std::string> &out, uint8_t kind) {
  for (auto &d : out)
    for (size_t i = 0; i < d.size();) {
      const uint8_t k = uint8_t(d[i]);
      if (k == kind)
        return true;
      i += k == kAck ? 3 : k == kPresence ? 34 : k == kPing ? 5 : k == kBye ? 2 : d.size();
    }
  return false;
}
} // namespace

int main() {
  // Hellos every 500 ms, ten of them, then no_welcome.
  {
    Session s;
    s.open(0, 7, "EVE");
    uint64_t t = 1000;
    for (int i = 0; i < kHellos; ++i) {
      auto out = s.due(t, nullptr);
      assert(out.size() == 1 && out[0] == hello_msg(0, 7, "EVE"));
      assert(s.due(t + 499, nullptr).empty());
      t += 500;
    }
    assert(s.due(t, nullptr).empty() && s.end() == End::no_welcome);
  }

  Session s;
  s.open(0, 0, "EVE");
  assert(s.due(0, nullptr).size() == 1);
  s.take(parse(welcome(3)), 100, 1795564800000ll);
  assert(s.welcomed() && s.channel() == 3 && s.region() == 0x77c240fe);
  auto lines = s.take_lines();
  assert(lines.size() == 1 && lines[0] == "welcome: channel 3");
  // No place yet: no presence, nothing to send until the ping 2 s after the welcome.
  assert(s.due(150, nullptr).empty());
  Presence here;
  here.x = 5;
  auto out = s.due(200, &here);
  assert(out.size() == 1 && out[0] == presence_msg(1, here)); // One presence, pseq 1.
  assert(s.due(250, &here).empty() && s.due(300, &here).size() == 1); // 10 a second.
  out = s.due(2100, &here);
  assert(out.size() == 1 && has(out, kPresence) && has(out, kPing) && out[0].size() == 34 + 5);

  // Reliable: 0 and 1 in order are delivered; 3 (ahead) and 0 again (old) are dropped; each asks an ack.
  s.take(parse(rel(0, add(4, 76561198100000001ull, "Bot one", 1)) + rel(1, add(5, 76561198100000002ull, "Bot two"))),
         2150, 0);
  assert(s.roster() == 2 && s.members().at(4).group && !s.members().at(5).group);
  out = s.due(2160, nullptr);
  assert(out.size() == 1 && out[0] == ack_msg(2)); // Within the next pass: the next number expected.
  s.take(parse(rel(3, add(6, 3, "Ahead")) + rel(0, add(7, 4, "Old"))), 2200, 0);
  assert(s.roster() == 2 && s.due(2210, nullptr)[0] == ack_msg(2));
  std::string chat(1, char(kChatIn));
  chat += char(0), le(chat, 76561198100009999ull, 8), chat += char(5), chat += "he\x01ll";
  std::string note(1, char(kNotice));
  le(note, 5, 2), le(note, 0, 4);
  std::string gone(1, char(kRosterRemove));
  gone += char(5);
  s.take(parse(rel(2, chat) + rel(3, note) + rel(4, gone)), 2300, 0);
  lines = s.take_lines();
  assert(s.roster() == 1 && lines.size() == 5);
  assert(lines[2] == "chat say #9999: he?ll" && lines[3] == "notice: busy" && lines[4] == "roster remove: slot 5");
  // World lines (wire 2) go to take_world() in order, once each, not to the log lines.
  std::string world_a(1, char(kWorld)), world_b(1, char(kWorld));
  world_a += char(4), world_a += "wx a", world_b += char(4), world_b += "wx b";
  assert(s.take_world().empty());
  s.take(parse(rel(5, world_a) + rel(6, world_b)), 2310, 0);
  const std::vector<std::string> world = s.take_world();
  assert(world.size() == 2 && world[0] == "wx a" && world[1] == "wx b" && s.take_world().empty());
  assert(s.take_lines().empty());
  // A rename (wire 3, the relay's rename line): a new roster_add for a slot the same SteamID holds is a rename. The
  // same slot with another SteamID is a new player.
  s.take(parse(rel(7, add(4, 76561198100000001ull, "Lyra", 1)) + rel(8, add(4, 76561198100000003ull, "Ana"))), 2320,
         0);
  lines = s.take_lines();
  assert(lines.size() == 2 && lines[0] == "roster rename: slot 4, Lyra" && lines[1] == "roster add: slot 4, Ana" &&
         s.members().at(4).name == "Ana" && s.roster() == 1);

  // mid and far: a newer tick starts a set, the same tick adds to it, an older tick is dropped.
  s.take(parse(batch(kMid, 10, 3) + batch(kFar, 10, 2)), 2400, 0);
  s.take(parse(batch(kMid, 10, 2)), 2410, 0);
  assert(s.mids() == 5 && s.fars() == 2);
  s.take(parse(batch(kMid, 9, 7)), 2420, 0);
  assert(s.mids() == 5);
  s.take(parse(batch(kMid, 11, 1)), 2430, 0);
  assert(s.mids() == 1 && s.batches() == 5);

  // The clock: rtt 40 then 10 then 30; the lowest rtt's sample wins. measured = server_ms + rtt/2 - utc.
  int64_t measured = 0;
  assert(!s.clock(measured));
  s.take(parse(pong(4060 - 40, 1795564805000ull)), 4060, 1795564805000ll); // rtt 40: +20.
  assert(s.clock(measured) && measured == 20 && s.rtt() == 40 && !s.clock(measured));
  s.take(parse(pong(6010 - 10, 1795564807000ull)), 6010, 1795564806900ll); // rtt 10: +105.
  assert(s.clock(measured) && measured == 105);
  s.take(parse(pong(8030 - 30, 1795564809000ull)), 8030, 1795564809000ll); // rtt 30: kept 105.
  assert(s.clock(measured) && measured == 105);
  // Pings wrap at 2^32 ms: an echo of 0xffffffe0 answered at 2^32 + 16 is rtt 48.
  {
    Session w;
    w.open(0, 0, "");
    w.take(parse(welcome(1)), 4294967296ull, 0);
    w.take(parse(pong(0xffffffe0u, 1000)), 4294967296ull + 16, 0);
    assert(w.rtt() == 48);
  }

  // 15 s with no datagram: silent.
  assert(s.due(8030 + kSilenceMs - 1, nullptr).size() <= 1 && s.end() == End::none);
  assert(s.due(8030 + kSilenceMs, nullptr).empty() && s.end() == End::silent);

  // The relay's bye ends it; our leave sends bye leave three times, each in its own datagram.
  {
    Session b;
    b.open(0, 0, "");
    b.take(parse(welcome(1)), 0, 0);
    b.take(parse(std::string{char(kBye), 3}), 10, 0);
    assert(b.end() == End::bye && b.bye() == Bye::timeout && b.due(20, nullptr).empty());
    Session l;
    l.open(0, 0, "");
    l.take(parse(welcome(1)), 0, 0);
    l.leave();
    out = l.due(5, nullptr);
    assert(out.size() == 3 && out[0] == bye_msg(Bye::leave) && out[2] == bye_msg(Bye::leave) && l.end() == End::left);
  }

  // The look (DESIGN 6.2): hello and presence carry the kept one. A change while seated queues one profile on the
  // reliable queue with the session's name; the same value sends none.
  {
    Session k;
    k.open(0, 9, "");
    k.look(4); // Before the first hello: the hello carries it and no profile follows.
    assert(k.due(0, nullptr)[0] == hello_msg(0, 4, ""));
    k.take(parse(welcome(1)), 10, 0);
    Presence at;
    at.look = 77; // The glue's place holds no look: the session's own goes out.
    Presence sent = at;
    sent.look = 4;
    out = k.due(200, &at);
    assert(out.size() == 1 && out[0] == presence_msg(1, sent));
    k.look(4);
    assert(k.due(250, nullptr).empty());
    k.look(13);
    out = k.due(330, &at);
    sent.look = 13;
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(13, "")) + presence_msg(2, sent));
    k.look(13);
    assert(k.due(340, nullptr).empty()); // Nothing new, nothing resent before 500 ms.
    // No ack: resent at 500 ms, then 1 s later. The relay's ack of 1 frees it: nothing after.
    out = k.due(830, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(13, "")));
    assert(k.due(1829, nullptr).empty() && k.due(1830, nullptr) == out);
    k.take(parse(ack_msg(1)), 1900, 0);
    assert(!has(k.due(5000, nullptr), kRel));
    k.take(parse(ack_msg(1)), 5100, 0); // An ack that covers nothing in flight is ignored.
    k.look(0); // Back to EVE: profile number 1.
    out = k.due(5200, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(1, profile_msg(0, "")));
    k.take(parse(ack_msg(2)), 5300, 0);
    assert(k.due(6000, nullptr).empty());
  }
  // A change after the first hello and before the welcome: the relay keeps the first hello's look, so a profile goes
  // after the welcome.
  {
    Session w;
    w.open(0, 0, "");
    assert(w.due(0, nullptr)[0] == hello_msg(0, 0, ""));
    w.look(6);
    assert(w.due(500, nullptr)[0] == hello_msg(0, 6, ""));
    w.take(parse(welcome(1)), 600, 0);
    out = w.due(610, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(6, "")));
  }
  // No ack at all: sends at 0, 0.5, 1.5, 3.5 and 7.5 s, then at 15.5 s bye lost three times.
  {
    Session g;
    g.open(0, 0, "");
    g.due(0, nullptr);
    g.take(parse(welcome(1)), 0, 0);
    g.look(2);
    int sends = 0;
    for (uint64_t t = 0; t < 15500; t += 50) {
      g.take(parse(pong(0, 0)), t, 0); // The relay is not silent.
      sends += has(g.due(t, nullptr), kRel);
    }
    assert(sends == 5 && g.end() == End::none);
    out = g.due(15500, nullptr);
    assert(out.size() == 3 && out[0] == bye_msg(Bye::lost) && g.end() == End::bye && g.bye() == Bye::lost);
  }
  std::puts("mmo_session_test ok");
}
