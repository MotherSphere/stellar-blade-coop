// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/wire.h against SBO-Server's docs/relay.md, revision 4: the header and nonce of its two test vectors, the
// size of each message the game sends, every relay message read back, each rule that drops a whole datagram, the
// replay window and the wrap of u16 numbers; the byte vectors of SBO-Server's world/tests/wire_test.cpp (revision 4),
// the viewer's range rules on mid and far entries and on the outfit record, the batch caps 38 and 119.
#include "online/mmo/wire.h"

#include <cassert>
#include <cstdio>
#include <cstring>

using namespace coop::mmo;

namespace {
std::string hex(const uint8_t *p, size_t n) {
  static const char *d = "0123456789abcdef";
  std::string s;
  for (size_t i = 0; i < n; ++i)
    s += d[p[i] >> 4], s += d[p[i] & 15];
  return s;
}
std::string bytes(std::initializer_list<int> b) {
  std::string s;
  for (int v : b)
    s.push_back(char(v));
  return s;
}
void le(std::string &s, uint64_t v, int n) {
  for (int i = 0; i < n; ++i)
    s.push_back(char(v >> (8 * i)));
}
bool read_text(const std::string &s, std::vector<In> &out) {
  return read(reinterpret_cast<const uint8_t *>(s.data()), s.size(), out);
}
std::string rel(uint16_t n, const std::string &inner) {
  std::string s(1, char(kRel));
  le(s, n, 2);
  return s + inner;
}
std::string unhex(const char *h) {
  std::string s;
  for (; h[0] && h[1]; h += 2)
    s.push_back(char(std::stoi(std::string(h, 2), nullptr, 16)));
  return s;
}
std::string text(const Outfit &o) { return std::string(reinterpret_cast<const char *>(o.data()), o.size()); }
// SBO-Server's kOutfit: ver 1, ponytail length 2 (Removed), pad 0, colours 0 3 255 254, suit 101, hair 202, ear 0,
// face 301.
const char *const kOutfitHex = "010200000003fffe65000000ca000000000000002d010000";
Outfit outfit_of(const char *h) {
  Outfit o{};
  const std::string b = unhex(h);
  std::memcpy(o.data(), b.data(), o.size());
  return o;
}
// A mid entry of 31 bytes: slot, place, yaw, velocity, state, anim, age, then the action record.
std::string mid_entry(uint8_t slot, uint16_t state, uint8_t anim, uint16_t action) {
  std::string e(1, char(slot));
  le(e, 100, 4), le(e, 200, 4), le(e, 300, 4), le(e, 0, 2), le(e, 0, 6), le(e, state, 2);
  e += char(anim), e += char(1), e += char(7), le(e, action, 2), le(e, 50, 2), e += char(0);
  return e;
}
} // namespace

int main() {
  // The vectors' header and nonce bytes: session 0a1b2c3d, seq 1, then dir 1 with seq 4294967298.
  const auto h = header(0x0a1b2c3du, 1);
  assert(hex(h.data(), h.size()) == "3d2c1b0a0100000000000000");
  const auto n = nonce(kRelayDir, 4294967298ull);
  assert(hex(n.data(), n.size()) == "010000000200000001000000");
  assert(hex(nonce(kGameDir, 1).data(), 12) == "000000000100000000000000");
  assert(kMinDatagram == 29 && kMaxDatagram == 1228);

  // The game's messages, sized as relay.md's table says. The vector's ping: 03e8030000.
  const std::string ping = ping_msg(1000);
  assert(hex(reinterpret_cast<const uint8_t *>(ping.data()), ping.size()) == "03e8030000");
  assert(hello_msg(0, 0, kNoOutfit, "").size() == 33 && hello_msg(1, 7, kNoOutfit, "EVE").size() == 36);
  const std::string hello = hello_msg(0, 0x01020304, kNoOutfit, "EVE");
  assert(kRealmWire == 4 && hello == bytes({0x01, 4, 0, 0, 4, 3, 2, 1}) + text(kNoOutfit) + bytes({3, 'E', 'V', 'E'}));
  // Since revision 3 the game sends an empty name: sbo-api names her (relay.md "Join over HTTPS", n=).
  assert(hello_msg(0, 0, kNoOutfit, "") == bytes({0x01, 4, 0, 0, 0, 0, 0, 0, 1}) + std::string(23, '\0') + bytes({0}));
  assert(hello_msg(0, 0, kNoOutfit, std::string(60, 'a')).size() == 33 + 48);
  // A 48-byte cut never splits a character: 47 ASCII bytes then a 2-byte é keeps 47.
  assert(hello_msg(0, 0, kNoOutfit, std::string(47, 'a') + "\xc3\xa9").size() == 33 + 47);
  Presence p;
  p.map = 0x77c240fe, p.x = -100, p.y = 2, p.z = 3, p.yaw = 0x4000, p.vx = -1, p.state = 0x0102, p.anim = 9, p.look = 5;
  const std::string pres = presence_msg(0x0201, p);
  assert(pres.size() == 40 && pres[0] == char(kPresence) && pres.substr(1, 2) == bytes({1, 2}));
  assert(pres.substr(3, 4) == bytes({0xfe, 0x40, 0xc2, 0x77}) && pres.substr(7, 4) == bytes({0x9c, 0xff, 0xff, 0xff}));
  assert(pres.substr(19, 2) == bytes({0, 0x40}) && pres.substr(21, 2) == bytes({0xff, 0xff}));
  assert(pres.substr(27, 2) == bytes({2, 0}) && pres[29] == 9); // Bits 8 to 15 never go out: the relay would drop it.
  assert(ack_msg(0x1234) == bytes({0x21, 0x34, 0x12}) && bye_msg(Bye::leave) == bytes({0x23, 0}));
  // profile (0x43), inside a rel: look u32, the outfit record, name_len, name (30 + name_len bytes, the name cut at 48
  // as in hello).
  assert(profile_msg(0x01020304, kNoOutfit, "") == bytes({0x43, 4, 3, 2, 1}) + text(kNoOutfit) + bytes({0}));
  assert(profile_msg(13, kNoOutfit, "EVE") == bytes({0x43, 13, 0, 0, 0}) + text(kNoOutfit) + bytes({3, 'E', 'V', 'E'}));
  assert(profile_msg(0, kNoOutfit, std::string(60, 'a')).size() == 30 + 48);

  // Everything the relay sends, in one plaintext: welcome, pong, mid (1 entry), far (0), ack, bye, then each inner kind.
  std::string all;
  all += char(kWelcome), le(all, 1, 2), le(all, 0x77c240fe, 4), le(all, 3, 2), le(all, 1795564800000ull, 8);
  all += char(kPong), le(all, 1000, 4), le(all, 1795564800123ull, 8);
  all += char(kMid), le(all, 9, 2), all += char(1), all += std::string(31, '\0');
  all += char(kFar), le(all, 9, 2), all += char(0);
  all += char(kAck), le(all, 4, 2);
  {
    std::string add(1, char(kRosterAdd));
    add += char(5), le(add, 76561198100000001ull, 8), le(add, 7, 4), add += char(1), add += unhex(kOutfitHex);
    add += char(3), add += "Bot";
    all += rel(0, add);
  }
  all += rel(1, bytes({kRosterRemove, 5}));
  all += rel(2, bytes({kNear, 0}));
  {
    std::string ch(1, char(kChannel));
    le(ch, 0x77c240fe, 4), le(ch, 2, 2);
    all += rel(3, ch);
    std::string chat(1, char(kChatIn));
    chat += char(1), le(chat, 76561198100000002ull, 8), chat += char(2), chat += "hi";
    all += rel(4, chat);
    std::string note(1, char(kNotice));
    le(note, 8, 2), le(note, 0, 4);
    all += rel(5, note);
    std::string pull(1, char(kPullAsk));
    le(pull, 76561198100000003ull, 8);
    all += rel(6, pull);
    all += rel(7, bytes({kWorld, 4}) + "wx a");
  }
  all += bytes({kBye, 1});
  std::vector<In> in;
  assert(read_text(all, in) && in.size() == 14);
  assert(in[0].kind == kWelcome && in[0].wire == 1 && in[0].region == 0x77c240fe && in[0].channel == 3 &&
         in[0].server_ms == 1795564800000ull);
  assert(in[1].kind == kPong && in[1].echo == 1000 && in[1].server_ms == 1795564800123ull);
  assert(in[2].kind == kMid && in[2].count == 1 && in[2].rel == 9 && in[3].kind == kFar && in[3].count == 0);
  assert(in[4].kind == kAck && in[4].rel == 4 && !in[4].reliable);
  assert(in[5].kind == kRosterAdd && in[5].reliable && in[5].rel == 0 && in[5].slot == 5 &&
         in[5].id == 76561198100000001ull && in[5].look == 7 && in[5].flags == 1 && in[5].text == "Bot" &&
         in[5].outfit == outfit_of(kOutfitHex) && in[5].bad == 0);
  assert(in[2].entries.size() == 1 && in[2].entries[0].slot == 0 && in[3].entries.empty());
  assert(in[6].kind == kRosterRemove && in[6].slot == 5 && in[6].rel == 1 && in[7].kind == kNear);
  assert(in[8].kind == kChannel && in[8].channel == 2 && in[9].kind == kChatIn && in[9].scope == 1 && in[9].text == "hi");
  assert(in[10].kind == kNotice && in[10].code == 8 && std::strcmp(notice_word(8), "expired") == 0);
  assert(in[11].kind == kPullAsk && in[11].id == 76561198100000003ull);
  assert(in[12].kind == kWorld && in[12].reliable && in[12].rel == 7 && in[12].text == "wx a");
  assert(in[13].kind == kBye && in[13].bye == Bye::server_stop && std::strcmp(word(in[13].bye), "server_stop") == 0);
  // Revision 3: close reason 8, kicked by staff.
  {
    std::vector<In> k;
    assert(read(reinterpret_cast<const uint8_t *>("\x23\x08"), 2, k) && k.size() == 1 && k[0].bye == Bye::kicked &&
           std::strcmp(word(Bye::kicked), "kicked") == 0);
  }

  // Each rule drops the whole datagram. out keeps what it held.
  for (const std::string &bad : {
           std::string(),                                        // Empty.
           all + "\x13",                                         // A short read at the end.
           all + std::string(1, '\0'),                           // An unknown kind.
           bytes({kPing, 0, 0, 0, 0}),                           // A kind of the game's way.
           bytes({kRosterRemove, 1}),                            // An inner kind at the top level.
           rel(0, bytes({kAck, 0, 0})),                          // A top-level kind inside a rel.
           rel(0, bytes({kChatOut, 0, 1, 'x'})),                 // An inner kind of the game's way.
           bytes({kBye, 9}),                                     // A close reason out of range.
           rel(0, bytes({kNotice, 0, 0, 0, 0, 0, 0})),            // Notice code 0.
           rel(0, bytes({kNotice, 10, 0, 0, 0, 0, 0})),           // Notice code 10.
           rel(0, bytes({kNear, 9}) + std::string(72, '\0')),     // Near over 8.
           bytes({kFar, 0, 0, 120}) + std::string(1200, '\0'),   // Far over 119.
           bytes({kMid, 0, 0, 39}) + std::string(39 * 31, '\0'), // Mid over 38.
           bytes({kMid, 0, 0, 2}) + std::string(31, '\0'),       // Mid shorter than its count.
           bytes({kFar, 0, 0, 2}) + std::string(10, '\0'),       // Far shorter than its count.
       }) {
    std::vector<In> keep = in;
    assert(!read_text(bad, keep) && keep.size() == in.size());
  }
  {
    std::string chat0(1, char(kChatIn));
    chat0 += char(0), le(chat0, 1, 8), chat0 += char(0); // A chat of 0 bytes.
    std::string scope2(1, char(kChatIn));
    scope2 += char(2), le(scope2, 1, 8), scope2 += char(1), scope2 += "x";
    std::string flag2(1, char(kRosterAdd));
    flag2 += char(0), le(flag2, 1, 8), le(flag2, 0, 4), flag2 += char(2), flag2 += text(kNoOutfit), flag2 += char(0);
    std::string name49(1, char(kRosterAdd));
    name49 += char(0), le(name49, 1, 8), le(name49, 0, 4), name49 += char(0), name49 += text(kNoOutfit);
    name49 += char(49), name49 += std::string(49, 'a');
    std::string short_add(1, char(kRosterAdd)); // A revision 3 roster_add: no outfit record.
    short_add += char(0), le(short_add, 1, 8), le(short_add, 0, 4), short_add += char(0), short_add += char(0);
    // A world line of 0 bytes, of 201, or with a byte outside 0x20 to 0x7e.
    const std::string world0 = bytes({kWorld, 0}), world201 = bytes({kWorld, 201}) + std::string(201, 'a');
    const std::string world_tab = bytes({kWorld, 2}) + "a\t", world_high = bytes({kWorld, 1}) + "\x80";
    for (const std::string &bad : {chat0, scope2, flag2, name49, short_add, world0, world201, world_tab, world_high}) {
      std::vector<In> out;
      assert(!read_text(rel(0, bad), out));
    }
  }

  // SBO-Server's revision 4 byte vectors (world/tests/wire_test.cpp vectors()), copied as hex.
  {
    Presence v;
    v.map = 0x03040506, v.x = 1, v.y = -1, v.z = 2, v.yaw = 0x0708, v.vx = -2, v.vy = 3, v.vz = 4, v.state = 0x00a5;
    v.anim = 0x09, v.look = 0x0a0b0c0d, v.act = {0x11, 0x0fed, 0x1234, 0x56};
    assert(presence_msg(0x0102, v) ==
           unhex("02020106050403010000" "00ffffffff020000000807feff03000400a500090d0c0b0a11ed0f341256"));
    const Outfit o = outfit_of(kOutfitHex);
    assert(hello_msg(1, 0x0a0b0c0d, o, "Ann") == unhex("010400010d0c0b0a") + unhex(kOutfitHex) + unhex("03416e6e"));
    assert(rel_msg(0x0102, profile_msg(7, o, "")) == unhex("2202014307000000") + unhex(kOutfitHex) + unhex("00"));
    std::vector<In> got;
    assert(read_text(unhex("1301020105010000" "00ffffffff020000000807feff03000400a500090c11ed0f341256"), got));
    const Entry &m = got[0].entries.at(0);
    assert(got[0].kind == kMid && got[0].rel == 0x0201 && got[0].count == 1 && m.slot == 5 && m.x == 1 && m.y == -1 &&
           m.z == 2 && m.yaw == 0x0708 && m.vx == -2 && m.vy == 3 && m.vz == 4 && m.state == 0xa5 && m.anim == 9 &&
           m.age == 0x0c && m.act.aseq == 0x11 && m.act.action == 0x0fed && m.act.ago_ms == 0x1234 &&
           m.act.arg == 0x56);
    assert(read_text(unhex("1400000109ffff0200fdff04a507"), got)); // far: 50 cm steps, yaw byte, state, anim.
    const Entry &f = got[0].entries.at(0);
    assert(got[0].kind == kFar && f.slot == 9 && f.x == -50 && f.y == 100 && f.z == -150 && f.yaw == 0x0400 &&
           f.state == 0xa5 && f.anim == 7 && f.act.action == 0 && f.age == 0);
    assert(read_text(unhex("220201510388776655443322110700000001") + unhex(kOutfitHex) + unhex("0142"), got));
    assert(got[0].kind == kRosterAdd && got[0].slot == 3 && got[0].id == 0x1122334455667788ull && got[0].look == 7 &&
           got[0].flags == 1 && got[0].outfit == o && got[0].text == "B");
  }
  // The viewer's range rules (DESIGN 3: a viewer never trusts the relay): an entry with action bits 12 to 15, anim bits
  // 6 and 7 or state bits 8 to 15 set is left out and counted; the batch and the other entries stay.
  {
    std::string b = bytes({kMid, 3, 0, 6});
    b += mid_entry(1, 0, 0, 0x0fff) + mid_entry(2, 0, 0, 0x1000) + mid_entry(3, 0, 0, 0xf000);
    b += mid_entry(4, 0, 0x40, 16) + mid_entry(5, 0x100, 0, 16) + mid_entry(6, 0xff, 0x3f, 0);
    std::vector<In> got;
    assert(read_text(b, got) && got[0].count == 6 && got[0].bad == 4 && got[0].entries.size() == 2);
    assert(got[0].entries[0].slot == 1 && got[0].entries[0].act.action == 0x0fff && got[0].entries[1].slot == 6);
    const std::string far = bytes({kFar, 3, 0, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0x80, 2, 0, 0, 0, 0, 0, 0, 0, 0, 5});
    assert(read_text(far, got) && got[0].bad == 1 && got[0].entries.size() == 1 && got[0].entries[0].slot == 2);
  }
  // The outfit record: ver 1, ponytail length 0 to 2, flags bits 2 to 7 and pad zero. A roster_add with another one
  // is kept with kNoOutfit (counted): its name and look still count. Colours and item ids are not checked.
  {
    const Outfit good = outfit_of(kOutfitHex);
    assert(outfit_ok(good) && outfit_ok(kNoOutfit) && kNoOutfit[0] == 1);
    for (const auto &[at, value] : std::vector<std::pair<size_t, uint8_t>>{
             {0, 0}, {0, 2}, {0, 0xff}, {1, 3}, {1, 0x04}, {1, 0x80}, {1, 0xff}, {2, 1}, {3, 0x80}}) {
      Outfit o = good;
      o[at] = value;
      assert(!outfit_ok(o));
      std::string add(1, char(kRosterAdd));
      add += char(2), le(add, 9, 8), le(add, 4, 4), add += char(0), add += text(o), add += char(1), add += "x";
      std::vector<In> got;
      assert(read_text(rel(0, add), got) && got[0].outfit == kNoOutfit && got[0].bad == 1 && got[0].look == 4 &&
             got[0].text == "x");
    }
    Outfit any = good;
    for (size_t i = 4; i < any.size(); ++i)
      any[i] = 0xff;
    assert(outfit_ok(any));
  }
  // The batch caps: 38 mid entries and 119 far entries fit one plaintext of 1200 bytes; one more does not.
  assert(kMaxMid == 38 && kMaxFar == 119 && 4 + 31 * kMaxMid <= kMaxPlain && 4 + 31 * (kMaxMid + 1) > kMaxPlain);
  assert(4 + 10 * kMaxFar <= kMaxPlain && 4 + 10 * (kMaxFar + 1) > kMaxPlain);
  {
    std::vector<In> got;
    assert(read_text(bytes({kMid, 0, 0, 38}) + std::string(38 * 31, '\0'), got) && got[0].entries.size() == 38);
    assert(read_text(bytes({kFar, 0, 0, 119}) + std::string(119 * 10, '\0'), got) && got[0].entries.size() == 119);
  }

  // The replay window: seq 0 never, each seq once, 63 back still taken, 64 back never.
  Replay r;
  assert(!r.accept(0) && r.accept(1) && !r.accept(1) && r.accept(3) && r.accept(2) && !r.accept(2));
  assert(r.accept(100) && r.accept(37) && !r.accept(36) && !r.accept(37) && r.accept(99));
  assert(r.accept(1000) && !r.accept(100) && r.accept(4294967298ull) && !r.accept(4294967298ull));

  // u16 numbers wrap: 0 is newer than 65535, 32768 ahead is not.
  assert(newer(0, 65535) && newer(5, 4) && !newer(4, 4) && !newer(4, 5) && !newer(32772, 4) && newer(32771, 4));

  std::puts("mmo_wire_test ok");
}
