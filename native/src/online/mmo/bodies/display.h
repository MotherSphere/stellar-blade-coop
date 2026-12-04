// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// coop-realm-display.txt (DESIGN 10.1): what Lua built for the realm's bodies, read by the native part on "realm
// display <gen>" only. Lua writes it after each change:
//   gen <n>
//   body <slot> <who> <actor> <mesh> <anim> <f|s|n>
//   clip <id> <object>
// actor, mesh and anim (the body mesh's anim instance) and each object are UObject addresses in hex (0x...), as Lua's
// GetAddress gives them; the game part checks each against the object array before a write (bodies_game.inc). f a full
// body, s a simple one, n built and not drawn yet. clip 0 is the locomotion blend space, 16 to 4095 a clip of
// clips_table.h. A malformed line refuses the whole text and the last good Display stays. Pure:
// tests/native/online/mmo/bodies/display_test.cpp checks it.
#pragma once

#include <cstdint>
#include <cstdlib>
#include <string>
#include <string_view>
#include <vector>

namespace coop::mmo::bodies {

struct DisplayBody {
  uint8_t slot = 0;
  uint32_t who = 0;
  uint64_t actor = 0, mesh = 0, anim = 0;
  uint8_t tier = 0; // 1 f, 2 s, 0 n.
};
struct DisplayClip {
  uint16_t id = 0;
  uint64_t object = 0;
};
struct Display {
  uint32_t gen = 0;
  std::vector<DisplayBody> bodies;
  std::vector<DisplayClip> clips;
};

namespace display_detail {
inline bool number(std::string_view w, uint64_t max, uint64_t &out) {
  if (w.empty() || w.size() > 10)
    return false;
  out = 0;
  for (char c : w) {
    if (c < '0' || c > '9')
      return false;
    out = out * 10 + uint64_t(c - '0');
  }
  return out <= max;
}
inline bool address(std::string_view w, uint64_t &out) {
  if (w.size() < 3 || w.size() > 18 || w[0] != '0' || w[1] != 'x')
    return false;
  out = 0;
  for (char c : w.substr(2)) {
    const int d = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
    if (d < 0)
      return false;
    out = out << 4 | uint64_t(d);
  }
  return out != 0;
}
} // namespace display_detail

// The text into out; false (out as it was) on a malformed line, a missing gen line or a slot listed twice.
inline bool parse_display(std::string_view text, Display &out) {
  using namespace display_detail;
  Display d;
  bool has_gen = false, seen[256] = {};
  while (!text.empty()) {
    const size_t end = text.find('\n');
    std::string_view line = text.substr(0, end);
    text = end == std::string_view::npos ? std::string_view() : text.substr(end + 1);
    if (line.empty())
      continue;
    std::string_view w[8];
    size_t n = 0;
    while (!line.empty() && n < 8) {
      const size_t sp = line.find(' ');
      w[n++] = line.substr(0, sp);
      line = sp == std::string_view::npos ? std::string_view() : line.substr(sp + 1);
    }
    if (!line.empty())
      return false; // More than 8 words.
    uint64_t a = 0, b = 0;
    if (w[0] == "gen" && n == 2 && !has_gen && number(w[1], 0xffffffff, a)) {
      d.gen = uint32_t(a), has_gen = true;
    } else if (w[0] == "body" && n == 7 && number(w[1], 255, a) && !seen[a] && number(w[2], 0xffffffff, b) &&
               (w[6] == "f" || w[6] == "s" || w[6] == "n")) {
      DisplayBody body;
      body.slot = uint8_t(a), body.who = uint32_t(b);
      if (!address(w[3], body.actor) || !address(w[4], body.mesh) || !address(w[5], body.anim))
        return false;
      body.tier = w[6] == "f" ? 1 : w[6] == "s" ? 2 : 0;
      seen[a] = true;
      d.bodies.push_back(body);
    } else if (w[0] == "clip" && n == 3 && number(w[1], 4095, a) && (a == 0 || a >= 16) && address(w[2], b)) {
      d.clips.push_back({uint16_t(a), b});
    } else {
      return false;
    }
  }
  if (!has_gen)
    return false;
  out = std::move(d);
  return true;
}

} // namespace coop::mmo::bodies
