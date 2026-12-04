// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The SBO realm wire, revision 2, the game's side: the datagram header and the AES-GCM nonce, the messages the game
// sends, the strict reader of what the relay sends and the 64-datagram replay window. Written from SBO-Server's
// docs/relay.md ("Realm wire, revision 2"), never from the server's code. No Windows types and no cipher here: the
// glue seals and opens (glue/realm.h). tests/native/online/mmo/wire_test.cpp checks it.
#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace coop::mmo {

// relay.md's kRealmWire: the join's wire, the hello's and the welcome's. 2: world. 3: SBO names (the hello's name is
// ignored, the game sends none), the staff lines and the close reason kicked.
constexpr uint16_t kRealmWire = 3;
constexpr size_t kHeader = 12, kTag = 16, kMaxPlain = 1200;
constexpr size_t kMinDatagram = kHeader + 1 + kTag, kMaxDatagram = kHeader + kMaxPlain + kTag; // 29 and 1228.
constexpr size_t kMaxName = 48, kMaxChat = 200;
constexpr uint8_t kGameDir = 0, kRelayDir = 1; // The nonce's dir: game to relay, relay to game.

// Kind bytes. Top level both ways, then the inner kinds a rel carries.
enum Kind : uint8_t {
  kHello = 0x01, kPresence = 0x02, kPing = 0x03, kWelcome = 0x11, kPong = 0x12, kMid = 0x13, kFar = 0x14,
  kAck = 0x21, kRel = 0x22, kBye = 0x23,
  kChatOut = 0x41, kProfile = 0x43, kRosterAdd = 0x51, kRosterRemove = 0x52, kNear = 0x53, kChannel = 0x54, kChatIn = 0x55,
  kNotice = 0x56, kPullAsk = 0x57, kWorld = 0x58,
};
// bye's reason byte.
enum class Bye : uint8_t { leave, server_stop, replaced, timeout, lost, wire, caps, flood, kicked };
inline const char *word(Bye b) {
  static const char *const kWords[] = {"leave", "server_stop", "replaced", "timeout", "lost",
                                       "wire",  "caps",        "flood",    "kicked"};
  return static_cast<uint8_t>(b) < 9 ? kWords[static_cast<uint8_t>(b)] : "?";
}
// notice's code, 1 to 9 (0: none).
inline const char *notice_word(uint16_t code) {
  static const char *const kWords[] = {"?",    "unsupported", "no_channel", "full",   "cooldown",
                                       "busy", "not_host",    "declined",   "expired", "offline"};
  return code <= 9 ? kWords[code] : "?";
}

namespace wire_detail {
inline void put(std::string &out, uint64_t v, int bytes) {
  for (int i = 0; i < bytes; ++i)
    out.push_back(static_cast<char>((v >> (8 * i)) & 0xff));
}
inline uint64_t get(const uint8_t *p, int bytes) {
  uint64_t v = 0;
  for (int i = 0; i < bytes; ++i)
    v |= uint64_t(p[i]) << (8 * i);
  return v;
}
// UTF-8 text cut to at most max bytes, never inside a character.
inline std::string cut(const std::string &text, size_t max) {
  if (text.size() <= max)
    return text;
  size_t n = max;
  while (n > 0 && (static_cast<uint8_t>(text[n]) & 0xc0) == 0x80)
    --n;
  return text.substr(0, n);
}
} // namespace wire_detail

// The 12 header bytes: session (u32 LE) then seq (u64 LE). They are also the AAD.
inline std::array<uint8_t, kHeader> header(uint32_t session, uint64_t seq) {
  std::array<uint8_t, kHeader> h{};
  for (int i = 0; i < 4; ++i)
    h[i] = static_cast<uint8_t>(session >> (8 * i));
  for (int i = 0; i < 8; ++i)
    h[4 + i] = static_cast<uint8_t>(seq >> (8 * i));
  return h;
}
// The 12-byte nonce: dir (u32 LE) then seq (u64 LE).
inline std::array<uint8_t, 12> nonce(uint8_t dir, uint64_t seq) {
  std::array<uint8_t, 12> n{};
  n[0] = dir;
  for (int i = 0; i < 8; ++i)
    n[4 + i] = static_cast<uint8_t>(seq >> (8 * i));
  return n;
}

// The presence record, 34 bytes on the wire.
struct Presence {
  uint32_t map = 0;
  int32_t x = 0, y = 0, z = 0; // Whole centimetres in the map's frame.
  uint16_t yaw = 0;            // Degrees / 360 * 65536, modulo 65536.
  int16_t vx = 0, vy = 0, vz = 0; // cm/s, clamped to +-32767.
  uint16_t state = 0;          // relay.md's state flags; bits 8 to 15 are 0.
  uint8_t anim = 0;
  uint32_t look = 0;
};

// Messages from the game. Each is one message; the session packs one or more into a datagram's plaintext.
inline std::string hello_msg(uint8_t caps, uint32_t look, const std::string &name) {
  using wire_detail::put;
  const std::string n = wire_detail::cut(name, kMaxName);
  std::string m(1, char(kHello));
  put(m, kRealmWire, 2), put(m, caps, 1), put(m, look, 4), put(m, n.size(), 1);
  return m + n;
}
inline std::string presence_msg(uint16_t pseq, const Presence &p) {
  using wire_detail::put;
  std::string m(1, char(kPresence));
  put(m, pseq, 2), put(m, p.map, 4), put(m, uint32_t(p.x), 4), put(m, uint32_t(p.y), 4), put(m, uint32_t(p.z), 4);
  put(m, p.yaw, 2), put(m, uint16_t(p.vx), 2), put(m, uint16_t(p.vy), 2), put(m, uint16_t(p.vz), 2);
  put(m, p.state & 0xff, 2), put(m, p.anim, 1), put(m, p.look, 4);
  return m;
}
inline std::string ping_msg(uint32_t ms) {
  std::string m(1, char(kPing));
  wire_detail::put(m, ms, 4);
  return m;
}
inline std::string ack_msg(uint16_t next) {
  std::string m(1, char(kAck));
  wire_detail::put(m, next, 2);
  return m;
}
inline std::string bye_msg(Bye why) { return std::string{char(kBye), char(why)}; }
// A message inside rel n: the reliable layer's number, then the inner message.
inline std::string rel_msg(uint16_t n, const std::string &inner) {
  std::string m(1, char(kRel));
  wire_detail::put(m, n, 2);
  return m + inner;
}
// profile (0x43), inside a rel: a new look while seated. Its name counts as hello's does (never for a session sbo-api
// named).
inline std::string profile_msg(uint32_t look, const std::string &name) {
  using wire_detail::put;
  const std::string n = wire_detail::cut(name, kMaxName);
  std::string m(1, char(kProfile));
  put(m, look, 4), put(m, n.size(), 1);
  return m + n;
}

// One message the relay sent: a top-level kind, or an inner kind a rel carried (rel then holds its number).
struct In {
  uint8_t kind = 0;
  bool reliable = false;
  uint16_t rel = 0;        // rel: its number. ack: the next number expected. mid, far: the tick.
  uint16_t wire = 0, channel = 0, code = 0;
  uint32_t region = 0, echo = 0, arg = 0, look = 0;
  uint64_t server_ms = 0, id = 0; // welcome, pong: the relay's clock. roster_add, chat, pull_ask: a SteamID.
  uint8_t slot = 0, flags = 0, scope = 0, count = 0; // count: mid and far entries, near ids.
  Bye bye = Bye::leave;
  std::string text;        // roster_add: the name. chat: the line. world: the world line.
};

// The plaintext of a relay datagram, every message or none: false (and out unchanged in meaning) on an unknown kind, a
// kind of the game's way, an inner kind at the top level, a top-level kind inside a rel, a value out of its range, a
// count or length over its limit, a short read or bytes left after the last message (relay.md "Rules for every
// message").
inline bool read(const uint8_t *p, size_t n, std::vector<In> &out) {
  using wire_detail::get;
  std::vector<In> got;
  size_t at = 0;
  const auto has = [&](size_t k) { return n - at >= k; };
  while (at < n) {
    In m;
    m.kind = p[at];
    bool reliable = false;
    if (m.kind == kRel) {
      if (!has(4))
        return false;
      reliable = true, m.rel = uint16_t(get(p + at + 1, 2));
      at += 3;
      m.kind = p[at];
    }
    const uint8_t *q = p + at;
    size_t size = 0;
    if (!reliable) {
      switch (m.kind) {
      case kWelcome:
        if (!has(17))
          return false;
        size = 17, m.wire = uint16_t(get(q + 1, 2)), m.region = uint32_t(get(q + 3, 4));
        m.channel = uint16_t(get(q + 7, 2)), m.server_ms = get(q + 9, 8);
        break;
      case kPong:
        if (!has(13))
          return false;
        size = 13, m.echo = uint32_t(get(q + 1, 4)), m.server_ms = get(q + 5, 8);
        break;
      case kMid:
      case kFar: {
        if (!has(4))
          return false;
        m.rel = uint16_t(get(q + 1, 2)), m.count = q[3];
        const size_t entry = m.kind == kMid ? 25 : 8, cap = m.kind == kMid ? 47 : 149;
        size = 4 + entry * m.count;
        if (m.count > cap || !has(size))
          return false;
        break;
      }
      case kAck:
        if (!has(3))
          return false;
        size = 3, m.rel = uint16_t(get(q + 1, 2));
        break;
      case kBye:
        if (!has(2) || q[1] > 8)
          return false;
        size = 2, m.bye = Bye(q[1]);
        break;
      default:
        return false;
      }
    } else {
      switch (m.kind) {
      case kRosterAdd:
        if (!has(16) || q[14] > 1 || q[15] > kMaxName || !has(size_t(16) + q[15]))
          return false;
        size = 16 + q[15], m.slot = q[1], m.id = get(q + 2, 8), m.look = uint32_t(get(q + 10, 4)), m.flags = q[14];
        m.text.assign(reinterpret_cast<const char *>(q + 16), q[15]);
        break;
      case kRosterRemove:
        if (!has(2))
          return false;
        size = 2, m.slot = q[1];
        break;
      case kNear:
        if (!has(2) || q[1] > 8 || !has(size_t(2) + 8 * q[1]))
          return false;
        size = 2 + 8 * q[1], m.count = q[1];
        break;
      case kChannel:
        if (!has(7))
          return false;
        size = 7, m.region = uint32_t(get(q + 1, 4)), m.channel = uint16_t(get(q + 5, 2));
        break;
      case kChatIn:
        if (!has(11) || q[1] > 1 || q[10] < 1 || q[10] > kMaxChat || !has(size_t(11) + q[10]))
          return false;
        size = 11 + q[10], m.scope = q[1], m.id = get(q + 2, 8);
        m.text.assign(reinterpret_cast<const char *>(q + 11), q[10]);
        break;
      case kNotice:
        if (!has(7))
          return false;
        size = 7, m.code = uint16_t(get(q + 1, 2)), m.arg = uint32_t(get(q + 3, 4));
        if (m.code < 1 || m.code > 9)
          return false;
        break;
      case kPullAsk:
        if (!has(9))
          return false;
        size = 9, m.id = get(q + 1, 8);
        break;
      case kWorld: // 1 to 200 bytes of 0x20 to 0x7e.
        if (!has(2) || q[1] < 1 || q[1] > kMaxChat || !has(size_t(2) + q[1]))
          return false;
        size = 2 + q[1];
        m.text.assign(reinterpret_cast<const char *>(q + 2), q[1]);
        for (char c : m.text)
          if (c < 0x20 || c > 0x7e)
            return false;
        break;
      default:
        return false;
      }
    }
    m.reliable = reliable;
    at += size;
    got.push_back(std::move(m));
  }
  if (got.empty())
    return false;
  out = std::move(got);
  return true;
}

// The receiver's replay window of 64 datagrams (relay.md "Datagram"): seq 0 never; above the highest, once; within
// 63 below it, once each; older, never. Checked after the tag, so a forged datagram never moves it.
struct Replay {
  uint64_t high = 0, seen = 0; // seen: bit k for high - k.
  bool accept(uint64_t seq) {
    if (seq == 0)
      return false;
    if (seq > high) {
      const uint64_t shift = seq - high;
      seen = shift >= 64 ? 0 : seen << shift;
      seen |= 1, high = seq;
      return true;
    }
    const uint64_t back = high - seq;
    if (back >= 64 || (seen >> back & 1))
      return false;
    seen |= uint64_t(1) << back;
    return true;
  }
};

// A u16 ahead of b by 1 to 32767, modulo 65536 (relay.md: ticks and reliable numbers wrap).
inline bool newer(uint16_t a, uint16_t b) {
  const uint16_t d = uint16_t(a - b);
  return d >= 1 && d <= 32767;
}

} // namespace coop::mmo
