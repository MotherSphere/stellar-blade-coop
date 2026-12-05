// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/session.h on a fake clock: hello every 500 ms and the end after 10, the welcome, presence at 10 a second
// and never before a place, ping every 2 s, the ack of a rel at the next datagram, rel numbers delivered in order only,
// the roster, mid and far sets by tick, chat and notice lines with no full SteamID, the clock sample of the lowest rtt,
// 15 s of silence, the relay's bye and our leave sent three times; the look in hello and presence, a profile on the
// reliable queue at a change, its resends and the give-up with bye lost. Wire 4 (DESIGN 8.2, 16): the newest aseq per
// slot with its wrap and resets, the elapsed math, the viewer's range rules, look and outfit per member, rb_gap, one
// profile a second, her presence from the latest state (Mine) and a tier flip that keeps who.
#include "online/mmo/session.h"
#include "online/mmo/bodies/feed.h"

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
std::string add(uint8_t slot, uint64_t id, const std::string &name, uint8_t flags = 0, uint32_t look = 0,
                const Outfit &outfit = kNoOutfit) {
  std::string s(1, char(kRosterAdd));
  s += char(slot), le(s, id, 8), le(s, look, 4), s += char(flags);
  s.append(reinterpret_cast<const char *>(outfit.data()), outfit.size());
  s += char(name.size()), s += name;
  return s;
}
std::string batch(Kind k, uint16_t tick, uint8_t count) {
  std::string s(1, char(k));
  le(s, tick, 2), s += char(count), s += std::string((k == kMid ? 31 : 10) * count, '\0');
  return s;
}
// One mid entry: the slot at x 100 * slot, then its action record.
std::string entry(uint8_t slot, uint8_t aseq, uint16_t action, uint8_t age = 0, uint16_t ago = 0, uint8_t anim = 0) {
  std::string e(1, char(slot));
  le(e, 100 * slot, 4), le(e, 0, 8), le(e, 0x4000, 2), le(e, 0, 6), le(e, 0, 2);
  e += char(anim), e += char(age), e += char(aseq), le(e, action, 2), le(e, ago, 2), e += char(0);
  return e;
}
std::string mid(uint16_t tick, const std::string &entries) {
  std::string s(1, char(kMid));
  le(s, tick, 2), s += char(entries.size() / 31);
  return s + entries;
}
std::string far(uint16_t tick, uint8_t slot) {
  std::string s(1, char(kFar));
  le(s, tick, 2), s += char(1), s += char(slot), le(s, 4, 2), le(s, 0, 4), s += char(0x40), s += char(0), s += char(0);
  return s;
}
// A session past its welcome at 0, slot 4 held by SteamID 11.
Session seated() {
  Session s;
  s.open(0, 0, kNoOutfit, "");
  s.due(0, nullptr);
  s.take(parse(welcome(1)), 0, 0);
  s.take(parse(rel(0, add(4, 11, "Ann"))), 0, 0);
  return s;
}
bodies::Slots slots;
bodies::Ids ids;
bodies::Names names;
const bodies::BodySlot &slot_of(Session &s, uint8_t n) {
  slots = {}, ids = {}, names = {};
  s.fill(slots, ids, names);
  return slots[n];
}
bool has(const std::vector<std::string> &out, uint8_t kind) {
  for (auto &d : out)
    for (size_t i = 0; i < d.size();) {
      const uint8_t k = uint8_t(d[i]);
      if (k == kind)
        return true;
      i += k == kAck ? 3 : k == kPresence ? 40 : k == kPing ? 5 : k == kBye ? 2 : d.size();
    }
  return false;
}
} // namespace

int main() {
  // Hellos every 500 ms, ten of them, then no_welcome.
  {
    Session s;
    s.open(0, 7, kNoOutfit, "EVE");
    uint64_t t = 1000;
    for (int i = 0; i < kHellos; ++i) {
      auto out = s.due(t, nullptr);
      assert(out.size() == 1 && out[0] == hello_msg(0, 7, kNoOutfit, "EVE"));
      assert(s.due(t + 499, nullptr).empty());
      t += 500;
    }
    assert(s.due(t, nullptr).empty() && s.end() == End::no_welcome);
  }

  Session s;
  s.open(0, 0, kNoOutfit, "EVE");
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
  assert(out.size() == 1 && has(out, kPresence) && has(out, kPing) && out[0].size() == 40 + 5);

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
    w.open(0, 0, kNoOutfit, "");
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
    b.open(0, 0, kNoOutfit, "");
    b.take(parse(welcome(1)), 0, 0);
    b.take(parse(std::string{char(kBye), 3}), 10, 0);
    assert(b.end() == End::bye && b.bye() == Bye::timeout && b.due(20, nullptr).empty());
    Session l;
    l.open(0, 0, kNoOutfit, "");
    l.take(parse(welcome(1)), 0, 0);
    l.leave();
    out = l.due(5, nullptr);
    assert(out.size() == 3 && out[0] == bye_msg(Bye::leave) && out[2] == bye_msg(Bye::leave) && l.end() == End::left);
  }

  // The look (DESIGN 6.2): hello and presence carry the kept one. A change while seated queues one profile on the
  // reliable queue with the session's name; the same value sends none.
  {
    Session k;
    k.open(0, 9, kNoOutfit, "");
    k.look(4); // Before the first hello: the hello carries it and no profile follows.
    assert(k.due(0, nullptr)[0] == hello_msg(0, 4, kNoOutfit, ""));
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
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(13, kNoOutfit, "")) + presence_msg(2, sent));
    k.look(13);
    assert(k.due(340, nullptr).empty()); // Nothing new, nothing resent before 500 ms.
    // No ack: resent at 500 ms, then 1 s later. The relay's ack of 1 frees it: nothing after.
    out = k.due(830, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(13, kNoOutfit, "")));
    assert(k.due(1829, nullptr).empty() && k.due(1830, nullptr) == out);
    k.take(parse(ack_msg(1)), 1900, 0);
    assert(!has(k.due(5000, nullptr), kRel));
    k.take(parse(ack_msg(1)), 5100, 0); // An ack that covers nothing in flight is ignored.
    k.look(0); // Back to EVE: profile number 1.
    out = k.due(5200, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(1, profile_msg(0, kNoOutfit, "")));
    k.take(parse(ack_msg(2)), 5300, 0);
    assert(k.due(6000, nullptr).empty());
  }
  // A change after the first hello and before the welcome: the relay keeps the first hello's look, so a profile goes
  // after the welcome.
  {
    Session w;
    w.open(0, 0, kNoOutfit, "");
    assert(w.due(0, nullptr)[0] == hello_msg(0, 0, kNoOutfit, ""));
    w.look(6);
    assert(w.due(500, nullptr)[0] == hello_msg(0, 6, kNoOutfit, ""));
    w.take(parse(welcome(1)), 600, 0);
    out = w.due(610, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(6, kNoOutfit, "")));
  }
  // No ack at all: sends at 0, 0.5, 1.5, 3.5 and 7.5 s, then at 15.5 s bye lost three times.
  {
    Session g;
    g.open(0, 0, kNoOutfit, "");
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
  // Wire 4 (DESIGN 8.2, 16). newest_aseq_wrap: newer is ahead by 1 to 127 modulo 256; 255 then 0 is newer, 200 then
  // not. Only a newer record moves the slot's record and its arrival.
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 255, 16))), 100, 0, 1'000'000);
    assert(slot_of(w, 4).tier == 1 && slots[4].act.aseq == 255 && slots[4].act_arrival_us == 1'000'000);
    w.take(parse(mid(2, entry(4, 0, 17))), 200, 0, 1'100'000);
    assert(slot_of(w, 4).act.aseq == 0 && slots[4].act.action == 17 && slots[4].act_arrival_us == 1'100'000);
    w.take(parse(mid(3, entry(4, 0, 17))), 300, 0, 1'200'000); // The same record again.
    w.take(parse(mid(4, entry(4, 200, 18))), 400, 0, 1'300'000); // Ahead by 200: older.
    assert(slot_of(w, 4).act.aseq == 0 && slots[4].act_arrival_us == 1'100'000 && w.gaps() == 0);
    assert(ids[4] == 11 && names[4] == "Ann" && slots[4].x == 400 && slots[4].yaw == 0x4000);
  }
  // reset_new_steamid: another SteamID in the slot forgets the aseq (and counts act_epoch up).
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 10, 16))), 100, 0, 1000);
    const uint8_t epoch = slot_of(w, 4).act_epoch;
    w.take(parse(rel(1, add(4, 12, "Bea"))), 150, 0, 1500);
    w.take(parse(mid(2, entry(4, 5, 20))), 200, 0, 2000);
    assert(slot_of(w, 4).act.aseq == 5 && slots[4].act_epoch != epoch && ids[4] == 12 && w.gaps() == 0);
  }
  // reset_roster_remove: the slot leaves the table; the next player there starts with a fresh aseq.
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 10, 16))), 100, 0, 1000);
    const uint8_t epoch = slot_of(w, 4).act_epoch;
    w.take(parse(rel(1, std::string{char(kRosterRemove), 4})), 150, 0, 1500);
    assert(slot_of(w, 4).tier == 0 && ids[4] == 0);
    w.take(parse(rel(2, add(4, 11, "Ann"))), 160, 0, 1600);
    w.take(parse(mid(2, entry(4, 5, 20))), 200, 0, 2000);
    assert(slot_of(w, 4).act.aseq == 5 && slots[4].act_epoch != epoch);
  }
  // reset_mid_reentry: back in the mid set after the far set (or after 3 mid ticks without it): aseq forgotten. One
  // lost mid batch is no re-entry.
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 10, 16))), 100, 0, 1000);
    const uint8_t epoch = slot_of(w, 4).act_epoch;
    w.take(parse(mid(3, entry(4, 5, 20))), 300, 0, 3000); // Tick 2 lost: still the mid set, 5 is older than 10.
    assert(slot_of(w, 4).act.aseq == 10 && slots[4].act_epoch == epoch);
    w.take(parse(far(5, 4)), 500, 0, 5000);
    assert(slot_of(w, 4).tier == 2 && slots[4].x == 200 && slots[4].act.aseq == 10);
    w.take(parse(mid(6, entry(4, 5, 20))), 600, 0, 6000);
    assert(slot_of(w, 4).tier == 1 && slots[4].act.aseq == 5 && slots[4].act_epoch != epoch);
    const uint8_t again = slots[4].act_epoch;
    w.take(parse(mid(10, entry(4, 4, 21))), 1000, 0, 10000); // Absent from ticks 7 to 9.
    assert(slot_of(w, 4).act.aseq == 4 && slots[4].act_epoch != again);
    w.take(parse(mid(14, "")), 1400, 0, 14000); // Gone from the mid set for good.
    assert(slot_of(w, 4).tier == 0);
  }
  // no_reset_same_steamid_profile: a roster_add for the same SteamID (look, outfit, name) keeps the aseq: her last
  // move does not replay. Its look, outfit and name are taken.
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 10, 16))), 100, 0, 1000);
    const uint8_t epoch = slot_of(w, 4).act_epoch;
    Outfit o = kNoOutfit;
    o[8] = 101;
    w.take(parse(rel(1, add(4, 11, "Lyra", 0, 3, o))), 150, 0, 1500);
    w.take(parse(mid(2, entry(4, 10, 16))), 200, 0, 2000);
    assert(slot_of(w, 4).act_arrival_us == 1000 && slots[4].act_epoch == epoch && slots[4].look == 3 &&
           slots[4].outfit == o && names[4] == "Lyra");
  }
  // elapsed_math: ago 30, act_age 2, rtt 40: e = 30 + 4 x 2 + 40 / 2 = 58 ms. The sample is stamped arrival - 4 x age.
  {
    Session w = seated();
    w.take(parse(pong(1000 - 40, 0)), 1000, 0);
    w.take(parse(mid(1, entry(4, 1, 16, 2, 30))), 1010, 0, 50'000);
    const bodies::BodySlot &b = slot_of(w, 4);
    assert(b.act.ago_ms + 4 * b.act_age + b.half_rtt_ms == 58 && b.stamp_us == 50'000 - 8'000);
  }
  // action_high_bits_dropped, anim_reserved_bits_dropped: the entry is left out and counted; the slot keeps its record.
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 1, 16))), 100, 0, 1000);
    w.take(parse(mid(2, entry(4, 2, 0x1010))), 200, 0, 2000);
    assert(w.bad() == 1 && slot_of(w, 4).act.aseq == 1);
    w.take(parse(mid(3, entry(4, 2, 16, 0, 0, 0x80))), 300, 0, 3000);
    assert(w.bad() == 2 && slot_of(w, 4).act.aseq == 1 && w.mids() == 1);
  }
  // bad_outfit_is_zero: a roster_add with a malformed outfit keeps the player with kNoOutfit (ver 1 and zeros).
  {
    Session w = seated();
    Outfit o = kNoOutfit;
    o[0] = 2, o[8] = 101;
    w.take(parse(rel(1, add(5, 13, "Cy", 0, 0, o))), 100, 0, 1000);
    w.take(parse(mid(1, entry(5, 1, 16))), 200, 0, 2000);
    assert(w.bad() == 1 && w.members().at(5).outfit == kNoOutfit && slot_of(w, 5).outfit == kNoOutfit);
  }
  // look_outfit_kept: each member's look and outfit go into its slot.
  {
    Session w = seated();
    Outfit o = kNoOutfit;
    o[1] = 1, o[4] = 3, o[12] = 0xca;
    w.take(parse(rel(1, add(6, 14, "Di", 1, 7, o))), 100, 0, 1000);
    w.take(parse(mid(1, entry(6, 1, 16) + entry(4, 1, 16))), 200, 0, 2000);
    assert(slot_of(w, 6).look == 7 && slots[6].outfit == o && slots[4].look == 0 && slots[4].outfit == kNoOutfit);
    assert(w.members().at(6).group && w.members().at(6).look == 7);
  }
  // rb_gap_counted: aseq 4 then 7 is a gap of 2 (two moves never seen).
  {
    Session w = seated();
    w.take(parse(mid(1, entry(4, 4, 16))), 100, 0, 1000);
    w.take(parse(mid(2, entry(4, 7, 16))), 200, 0, 2000);
    assert(w.gaps() == 2 && slot_of(w, 4).act.aseq == 7);
  }
  // profile_one_a_second: two changes 300 ms apart give one profile now, then one more 1 s after it with the newest
  // values.
  {
    Session w = seated();
    w.due(10, nullptr);
    Outfit o = kNoOutfit;
    o[8] = 101;
    w.outfit(o);
    out = w.due(100, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(0, o, "")));
    w.take(parse(std::string{char(kAck), 1, 0}), 150, 0);
    w.look(2);
    w.outfit(kNoOutfit);
    assert(!has(w.due(400, nullptr), kRel) && !has(w.due(1149, nullptr), kRel));
    out = w.due(1150, nullptr); // 1 s after the relay's ack of the first.
    assert(out.size() == 1 && out[0] == rel_msg(1, profile_msg(2, kNoOutfit, "")));
    w.take(parse(std::string{char(kAck), 2, 0}), 1200, 0);
    assert(!has(w.due(3000, nullptr), kRel));
  }
  // profile_waits_for_ack: the relay counts its second from when it took the last profile, so a resend or a slower
  // datagram would get the next one dropped. The next profile goes 1 s after the last one's ack.
  {
    Session w = seated();
    w.due(10, nullptr);
    w.look(3);
    out = w.due(100, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(0, profile_msg(3, kNoOutfit, "")));
    w.look(4);
    const std::string second = profile_msg(4, kNoOutfit, "");
    for (uint64_t t : {1100u, 1600u, 2000u}) // No ack yet: only the first one's resends go out.
      for (const std::string &d : w.due(t, nullptr))
        assert(d.find(second) == std::string::npos);
    w.take(parse(std::string{char(kAck), 1, 0}), 2100, 0);
    assert(!has(w.due(3099, nullptr), kRel));
    out = w.due(3100, nullptr);
    assert(out.size() == 1 && out[0] == rel_msg(1, second));
  }
  // presence_from_latest: the game thread's latest state while it is fresh, else realm at's place; Lua's state bits
  // and the gun stance merged in; one aseq over the game thread's records and realm at's shots.
  {
    Mine me;
    Presence at, p;
    at.x = 5, at.y = 6, at.z = 7, at.yaw = 9;
    acts::LatestValue v;
    v.x = 1000, v.y = 2000, v.z = 3000, v.yaw = 0x8000, v.vx = 50, v.state = 0x01, v.anim = acts::kModeAir;
    v.act = {3, 100, 0, 0x10}, v.act_seen_us = 9'950'000, v.at_us = 9'990'000;
    AtExtra x;
    x.state = 0x04;
    assert(!me.make(nullptr, nullptr, x, 0x77, 10'000'000, p));
    assert(me.make(&v, &at, x, 0x77, 10'000'000, p));
    assert(p.map == 0x77 && p.x == 1000 && p.z == 3000 && p.yaw == 0x8000 && p.vx == 50 && p.state == 0x05 &&
           p.anim == acts::kModeAir && p.act.aseq == 1 && p.act.action == 100 && p.act.arg == 0x10 &&
           p.act.ago_ms == 50);
    x.stance = true; // Air stays air; the rifle bit goes on.
    assert(me.make(&v, &at, x, 0x77, 10'000'000, p) && p.anim == (acts::kModeAir | 0x20) && p.act.aseq == 1);
    v.anim = acts::kModeLockOn | 0x10; // Lock-on gives way to aim; sprint stays.
    assert(me.make(&v, &at, x, 0x77, 10'000'000, p) && p.anim == (acts::kModeAim | 0x10 | 0x20));
    // Stale (500 ms): realm at's place and Lua's bits only.
    assert(me.make(&v, &at, x, 0x77, 10'489'999, p) && p.x == 1000);
    assert(me.make(&v, &at, x, 0x77, 10'490'000, p) && p.x == 5 && p.y == 6 && p.yaw == 9 && p.state == 0x04 &&
           p.anim == (acts::kModeAim | 0x20) && p.act.aseq == 1 && p.act.ago_ms == 540);
    // A shot newer than the last record: the next aseq. realm at repeats it 60 ms off: the same shot.
    x.shot_id = 400, x.shot_us = 10'500'000;
    assert(me.make(&v, &at, x, 0x77, 10'600'000, p) && p.act.aseq == 2 && p.act.action == 400 && p.act.arg == 0 &&
           p.act.ago_ms == 100);
    x.shot_us = 10'560'000;
    assert(me.make(&v, &at, x, 0x77, 10'700'000, p) && p.act.aseq == 2 && me.superseded() == 0);
    // A game thread record seen before that shot: dropped and counted. One seen after it: the next aseq.
    v.act = {4, 101, 0, 0}, v.act_seen_us = 10'400'000;
    assert(me.make(&v, &at, x, 0x77, 10'800'000, p) && p.act.aseq == 2 && me.superseded() == 1);
    v.act = {5, 102, 0, 0}, v.act_seen_us = 10'750'000, v.at_us = 10'790'000;
    assert(me.make(&v, &at, x, 0x77, 10'800'000, p) && p.act.aseq == 3 && p.act.action == 102 && p.x == 1000);
    // The session sends it with the record at offset 34.
    Session w = seated();
    w.due(100, nullptr); // The roster_add's ack.
    out = w.due(200, &p);
    assert(out.size() == 1 && out[0].size() == 40 && uint8_t(out[0][34]) == 3 && uint8_t(out[0][35]) == 102);
  }
  // tier_flip_keeps_who: mid, far, then mid again: the same SteamID, so the feed's who stays.
  {
    Session w = seated();
    bodies::Feed feed;
    uint32_t who = 0;
    const uint16_t ticks[] = {1, 5, 6};
    const uint8_t tiers[] = {1, 2, 1};
    for (int i = 0; i < 3; ++i) {
      w.take(parse(i == 1 ? far(ticks[i], 4) : mid(ticks[i], entry(4, 1, 16))), 100 * ticks[i], 0, 1000 * ticks[i]);
      assert(slot_of(w, 4).tier == tiers[i]);
      feed.pass(1'000'000 * ticks[i], slots, ids, names);
      assert(slots[4].who != 0 && (i == 0 || slots[4].who == who));
      who = slots[4].who;
    }
  }
  std::puts("mmo_session_test ok");
}
