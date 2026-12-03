// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The world lines of realm wire 2 (SBO-Server's docs/relay.md 'world'), the game's side: each weather line becomes an
// override of game/worldclock.h's table with src=server, which the weather and the sky draw over the calendar.
//   wx <weather region> <from_ms> <to_ms> <kind> <peak 1..100> <ramp_s 1..600>
//   wx end <weather region> <from_ms>
// The region is a word of worldclock::kRegionTable, so one storm covers SBO Xion and Xion. A line with an unknown
// topic, region or kind, a span over 6 hours, a start more than 1 hour ahead of the shared clock or a number out of
// its range is dropped with one log line. The glue applies them under the table's counter
// (glue/tick/weather_worker_shared.inc). Pure: tests/native/online/mmo/world_test.cpp checks it.
#pragma once

#include "game/worldclock.h"

#include <algorithm>
#include <cstdint>
#include <string>
#include <string_view>
#include <vector>

namespace coop::mmo {

constexpr uint64_t kMaxWorldSpanMs = 6 * 3600000ull, kMaxWorldAheadMs = 3600000ull;

namespace world_detail {
// Words split on single spaces: an empty word (two spaces, a leading or trailing one) makes it fail.
inline bool words(std::string_view line, std::vector<std::string_view> &out) {
  out.clear();
  size_t at = 0;
  while (true) {
    const size_t sp = line.find(' ', at);
    const std::string_view w = line.substr(at, sp == std::string_view::npos ? std::string_view::npos : sp - at);
    if (w.empty())
      return false;
    out.push_back(w);
    if (sp == std::string_view::npos)
      return true;
    at = sp + 1;
  }
}
// Digits only, at most 19 of them, within [lo, hi].
inline bool number(std::string_view w, uint64_t lo, uint64_t hi, uint64_t &out) {
  if (w.empty() || w.size() > 19)
    return false;
  uint64_t v = 0;
  for (char c : w) {
    if (c < '0' || c > '9')
      return false;
    v = v * 10 + uint64_t(c - '0');
  }
  out = v;
  return v >= lo && v <= hi;
}
inline bool region(std::string_view w, uint8_t &out) {
  for (uint8_t i = 0; i < worldclock::kRegions; ++i)
    if (w == worldclock::kRegionTable[i].name)
      return out = i, true;
  return false;
}
inline bool kind(std::string_view w, worldclock::Kind &out) {
  for (int i = 0; i < worldclock::kKinds; ++i)
    if (w == worldclock::word(worldclock::Kind(i)))
      return out = worldclock::Kind(i), true;
  return false;
}
inline std::string drop(const char *why, std::string_view line) {
  return std::string("realm world line dropped: ") + why + ": " + std::string(line.substr(0, 200));
}
} // namespace world_detail

// One world line into the table at the shared clock now_ms. The log line: what it did, or why it was dropped.
inline std::string apply_world(worldclock::Overrides &t, std::string_view line, uint64_t now_ms) {
  using namespace world_detail;
  std::vector<std::string_view> w;
  if (!words(line, w) || w[0] != "wx")
    return drop("unknown topic", line);
  uint8_t r = 0;
  uint64_t from = 0, to = 0, peak = 0, ramp = 0;
  if (w.size() == 4 && w[1] == "end") {
    if (!region(w[2], r) || !number(w[3], 0, UINT64_MAX, from))
      return drop("bad end", line);
    for (int i = t.n - 1; i >= 0; --i) {
      worldclock::Override &e = t.e[i];
      if (e.src == worldclock::Src::server && e.region == r && e.from_ms == from) {
        e.to_ms = std::max(e.from_ms, std::min(e.to_ms, now_ms)); // It ramps out from now.
        return std::string("realm world: end of ") + worldclock::word(e.kind) + " in " + std::string(w[2]);
      }
    }
    return drop("no such override", line);
  }
  worldclock::Kind k = worldclock::Kind::clear;
  if (w.size() != 7)
    return drop("bad words", line);
  if (!region(w[1], r))
    return drop("unknown region", line);
  if (!kind(w[4], k))
    return drop("unknown kind", line);
  if (!number(w[2], 0, UINT64_MAX, from) || !number(w[3], 0, UINT64_MAX, to) || !number(w[5], 1, 100, peak) ||
      !number(w[6], 1, 600, ramp))
    return drop("bad number", line);
  if (to <= from || to - from > kMaxWorldSpanMs)
    return drop("bad span", line);
  if (from > now_ms + kMaxWorldAheadMs)
    return drop("too far ahead", line);
  const worldclock::Override o{r, from, to, k, float(peak) / 100.0f, uint32_t(ramp * 1000), worldclock::Src::server};
  bool replaced = false;
  for (int i = 0; i < t.n && !replaced; ++i)
    if (t.e[i].src == worldclock::Src::server && t.e[i].region == r && t.e[i].from_ms == from)
      t.e[i] = o, replaced = true;
  if (!replaced)
    t.put(o);
  return std::string("realm world: ") + worldclock::word(k) + " in " + std::string(w[1]) + " for " +
         std::to_string((to - from) / 60000) + " min, peak " + std::to_string(peak);
}

} // namespace coop::mmo
