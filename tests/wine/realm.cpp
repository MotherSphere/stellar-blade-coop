// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Wine test of the realm wire's Windows side, built and run by tools/wine_realm.py. glue/realm_crypt.h's CNG
// AES-128-GCM against SBO-Server docs/relay.md's two test vectors (seal the game's ping, open the relay's pong), a
// flipped tag bit, another session and a datagram out of size refused; then glue/realm.h's UDP socket: two sockets on
// 127.0.0.1 send each other a datagram, non-blocking, with nothing waiting at first.
// With "live <port> <session hex8> <key hex32>" it also plays one session against a running sbo-world on 127.0.0.1
// (a seat the caller took over the control socket): hello until the welcome, presence and pings for 6 s, then bye
// leave three times. It prints the welcome's channel, the roster, each world line with what online/mmo/world.h did
// with it, the mid and far counts and the lowest rtt.
// Exit code 0 on success.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>

#include <cstdio>
#include <cstring>
#include <string>

#include "glue/realm.h"
#include "online/mmo/world.h"

namespace {
int failures = 0;
uint64_t utc_now() { // The PC's UTC clock in ms, for the world lines' range checks.
  FILETIME ft;
  GetSystemTimePreciseAsFileTime(&ft);
  return ((uint64_t(ft.dwHighDateTime) << 32 | ft.dwLowDateTime) - 116444736000000000ULL) / 10000;
}
void check(bool ok, const char *what) {
  std::printf("%s: %s\n", ok ? "ok" : "FAILED", what);
  failures += !ok;
}
std::string unhex(const char *h) {
  std::string out;
  for (; h[0] && h[1]; h += 2) {
    const auto nib = [](char c) { return c <= '9' ? c - '0' : c - 'a' + 10; };
    out.push_back(char(nib(h[0]) << 4 | nib(h[1])));
  }
  return out;
}
std::array<uint8_t, 16> key_of(const char *h) {
  const std::string k = unhex(h);
  std::array<uint8_t, 16> out{};
  std::memcpy(out.data(), k.data(), 16);
  return out;
}

int live(int port, uint32_t session, const char *key) {
  coop::net::RealmCipher cipher;
  coop::net::RealmSocket sock;
  sockaddr_in to{};
  to.sin_family = AF_INET, to.sin_port = htons(uint16_t(port));
  inet_pton(AF_INET, "127.0.0.1", &to.sin_addr);
  check(cipher.key(key_of(key)) && sock.open(to), "live: key and socket");
  coop::mmo::Session s;
  coop::mmo::Replay replay;
  s.open(0, 0, "wine");
  coop::mmo::Presence here;
  uint64_t seq = 0, start = GetTickCount64(), dropped = 0, rtt_min = 999999;
  bool welcomed = false;
  coop::worldclock::Overrides table;
  int worlds = 0;
  while (GetTickCount64() < start + 8000 && s.end() == coop::mmo::End::none) {
    const uint64_t now = GetTickCount64();
    std::string d, plain;
    while (sock.receive(d)) {
      uint64_t got = 0;
      std::vector<coop::mmo::In> in;
      if (!cipher.open(reinterpret_cast<const uint8_t *>(d.data()), d.size(), session, coop::mmo::kRelayDir, got,
                       plain) ||
          !replay.accept(got) || !coop::mmo::read(reinterpret_cast<const uint8_t *>(plain.data()), plain.size(), in)) {
        ++dropped;
        continue;
      }
      s.take(in, now, 0);
      if (s.rtt() && s.rtt() < rtt_min)
        rtt_min = s.rtt();
    }
    if (!welcomed && s.welcomed()) {
      welcomed = true;
      std::printf("live: welcome, channel %u\n", unsigned(s.channel()));
    }
    for (auto &l : s.take_lines())
      std::printf("live: %s\n", l.c_str());
    for (auto &l : s.take_world()) { // Wire 2: each world line through online/mmo/world.h, as the glue does.
      ++worlds;
      std::printf("live: world %s -> %s\n", l.c_str(), coop::mmo::apply_world(table, l, utc_now()).c_str());
    }
    here.map = s.region();
    for (const std::string &p : s.due(now, welcomed ? &here : nullptr))
      sock.send(cipher.seal(session, ++seq, coop::mmo::kGameDir, p));
    if (welcomed && now >= start + 6000)
      s.leave();
    Sleep(20);
  }
  for (const std::string &p : s.due(GetTickCount64(), nullptr))
    sock.send(cipher.seal(session, ++seq, coop::mmo::kGameDir, p));
  std::printf("live: world lines %d, server overrides %d\n", worlds, table.n);
  std::printf("live: roster %zu, mid %u, far %u, batches %llu, rtt min %llu ms, dropped %llu, end %d\n", s.roster(),
              s.mids(), s.fars(), (unsigned long long)s.batches(), (unsigned long long)rtt_min,
              (unsigned long long)dropped, int(s.end()));
  check(welcomed, "live: welcome came");
  check(s.end() == coop::mmo::End::left, "live: left with bye three times");
  check(dropped == 0, "live: no datagram dropped");
  check(rtt_min < 1000, "live: a pong came");
  return failures ? 1 : 0;
}
} // namespace

int main(int argc, char **argv) {
  const auto k = key_of("000102030405060708090a0b0c0d0e0f");
  coop::net::RealmCipher c;
  check(c.key(k), "CNG takes the key");
  const std::string ping = unhex("03e8030000");
  const std::string sealed = c.seal(0x0a1b2c3du, 1, coop::mmo::kGameDir, ping);
  check(sealed == unhex("3d2c1b0a0100000000000000" "77f80d5c42" "e11732052a7303323a318796502fb159"),
        "seal: relay.md's game to relay vector");
  const std::string pong = unhex("3d2c1b0a0200000001000000" "cd7c198fc89d69bfb06da9dac5" "ecca903fe8c9402323ef0fc9748d8ff6");
  uint64_t seq = 0;
  std::string plain;
  check(c.open(reinterpret_cast<const uint8_t *>(pong.data()), pong.size(), 0x0a1b2c3du, coop::mmo::kRelayDir, seq,
               plain) &&
            seq == 4294967298ull && plain == unhex("12e803000000880010a2010000"),
        "open: relay.md's relay to game vector");
  std::string bad = pong;
  bad.back() ^= 1;
  check(!c.open(reinterpret_cast<const uint8_t *>(bad.data()), bad.size(), 0x0a1b2c3du, coop::mmo::kRelayDir, seq,
                plain),
        "open: a flipped tag bit is refused");
  check(!c.open(reinterpret_cast<const uint8_t *>(pong.data()), pong.size(), 0x0a1b2c3eu, coop::mmo::kRelayDir, seq,
                plain),
        "open: another session is refused");
  check(!c.open(reinterpret_cast<const uint8_t *>(pong.data()), pong.size(), 0x0a1b2c3du, coop::mmo::kGameDir, seq,
                plain),
        "open: the other direction's nonce is refused");
  check(!c.open(reinterpret_cast<const uint8_t *>(pong.data()), 28, 0x0a1b2c3du, coop::mmo::kRelayDir, seq, plain),
        "open: 28 bytes is refused");
  check(c.seal(1, 1, 0, std::string()).empty() && c.seal(1, 1, 0, std::string(1201, 'x')).empty(),
        "seal: empty and 1201 bytes are refused");

  // Two sockets on 127.0.0.1: b bound to a port Winsock picks, a connected to it, then b connected back to a.
  {
    WSADATA data;
    WSAStartup(MAKEWORD(2, 2), &data);
    SOCKET b = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    sockaddr_in at{};
    at.sin_family = AF_INET;
    inet_pton(AF_INET, "127.0.0.1", &at.sin_addr);
    int len = sizeof at;
    bind(b, reinterpret_cast<sockaddr *>(&at), sizeof at);
    getsockname(b, reinterpret_cast<sockaddr *>(&at), &len);
    coop::net::RealmSocket a;
    std::string got;
    check(a.open(at) && !a.receive(got), "udp: open, nothing waiting, no block");
    check(a.send("hello relay"), "udp: send");
    char buf[64];
    sockaddr_in from{};
    int flen = sizeof from;
    Sleep(50);
    const int n = recvfrom(b, buf, sizeof buf, 0, reinterpret_cast<sockaddr *>(&from), &flen);
    check(n == 11 && std::string(buf, size_t(n)) == "hello relay", "udp: the other side reads it");
    sendto(b, "hello game", 10, 0, reinterpret_cast<sockaddr *>(&from), flen);
    Sleep(50);
    check(a.receive(got) && got == "hello game", "udp: the answer comes back");
    closesocket(b);
  }

  if (argc == 5 && std::string(argv[1]) == "live") {
    const std::string sid = unhex(argv[3]);
    const uint32_t session = uint32_t(uint8_t(sid[0])) << 24 | uint32_t(uint8_t(sid[1])) << 16 |
                             uint32_t(uint8_t(sid[2])) << 8 | uint8_t(sid[3]);
    live(std::atoi(argv[2]), session, argv[4]);
  }
  std::printf("%s\n", failures ? "realm wine test FAILED" : "realm wine test ok");
  return failures ? 1 : 0;
}
