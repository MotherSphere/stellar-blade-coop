// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/world.h: the world lines of realm wire 2 written into the weather's override table as src=server, the
// end of one, every range check (relay.md 'world') and the region words of game/worldclock.h.
#include "online/mmo/world.h"

#include <cassert>
#include <cstdio>
#include <string>

using namespace coop;
using namespace coop::mmo;

namespace {
constexpr uint64_t kNow = 1800000000000ull;
bool dropped(const std::string &said) { return said.rfind("realm world line dropped: ", 0) == 0; }
} // namespace

int main() {
  // relay.md 'Weather regions': the words in kRegionTable's order.
  const char *const words[] = {"wasteland", "desert", "eidos7", "eidos9", "xion",
                               "matrix11",  "spire4", "nikke",  "matrix13", "halls"};
  for (uint8_t i = 0; i < worldclock::kRegions; ++i)
    assert(std::string(worldclock::kRegionTable[i].name) == words[i]);

  worldclock::Overrides t;
  // A forced storm in xion: src=server, peak in hundredths, ramp in s.
  const std::string storm = "wx xion " + std::to_string(kNow) + " " + std::to_string(kNow + 600000) + " storm 80 60";
  assert(apply_world(t, storm, kNow) == "realm world: storm in xion for 10 min, peak 80");
  assert(t.n == 1 && t.e[0].region == 4 && t.e[0].from_ms == kNow && t.e[0].to_ms == kNow + 600000 &&
         t.e[0].kind == worldclock::Kind::storm && t.e[0].peak == 0.8f && t.e[0].ramp_ms == 60000 &&
         t.e[0].src == worldclock::Src::server);
  assert(worldclock::weather_at(4, kNow + 120000, &t).src == worldclock::Src::server);
  // The same line again replaces it: one row.
  apply_world(t, storm, kNow);
  assert(t.n == 1);
  // A test spell of the same region is not the server's: wx end leaves it.
  t.put(worldclock::Override{4, kNow, kNow + 600000, worldclock::Kind::rain, 1.0f, 60000, worldclock::Src::test});
  // wx end: its end becomes now, so it ramps out.
  assert(apply_world(t, "wx end xion " + std::to_string(kNow), kNow + 300000) == "realm world: end of storm in xion");
  assert(t.e[0].to_ms == kNow + 300000 && t.e[1].to_ms == kNow + 600000);
  // An end before its start keeps it empty, never negative.
  apply_world(t, "wx desert " + std::to_string(kNow + 60000) + " " + std::to_string(kNow + 120000) + " sand 50 30",
              kNow);
  apply_world(t, "wx end desert " + std::to_string(kNow + 60000), kNow);
  assert(t.n == 3 && t.e[2].to_ms == kNow + 60000);
  assert(dropped(apply_world(t, "wx end desert 1", kNow)) && t.n == 3); // No such override.

  // Every bad line is dropped with one log line and changes nothing.
  const std::string from = std::to_string(kNow), to = std::to_string(kNow + 60000);
  for (const std::string &bad : {
           "wx moon " + from + " " + to + " storm 80 60",                                  // Unknown region.
           "wx xion " + from + " " + to + " hail 80 60",                                   // Unknown kind.
           std::string("event start xion"),                                                // Unknown topic.
           "wx xion " + from + " " + std::to_string(kNow + 21600001) + " storm 80 60",     // Over 6 hours.
           "wx xion " + std::to_string(kNow + 3600001) + " " + std::to_string(kNow + 3700000) + " storm 80 60", // Ahead.
           "wx xion " + to + " " + from + " storm 80 60",                                  // Ends before it starts.
           "wx xion " + from + " " + to + " storm 0 60", "wx xion " + from + " " + to + " storm 101 60", // Peak.
           "wx xion " + from + " " + to + " storm 80 0", "wx xion " + from + " " + to + " storm 80 601", // Ramp.
           "wx xion " + from + " " + to + " storm 80", "wx xion " + from + " " + to + " storm 80 60 1",  // Words.
           "wx xion -1 " + to + " storm 80 60", "wx xion " + from + "  " + to + " storm 80 60",         // Numbers.
           "wx xion 99999999999999999999 " + to + " storm 80 60", std::string("wx end xion"), std::string("wx end xion x"), std::string(),
       }) {
    const int n = t.n;
    assert(dropped(apply_world(t, bad, kNow)) && t.n == n);
  }
  // Exactly 6 hours and exactly 1 hour ahead pass.
  assert(!dropped(apply_world(t, "wx halls " + from + " " + std::to_string(kNow + 21600000) + " rain 1 600", kNow)));
  assert(!dropped(apply_world(t,
                              "wx halls " + std::to_string(kNow + 3600000) + " " + std::to_string(kNow + 3660000) +
                                  " clear 100 1",
                              kNow)));
  // A new session drops every server override and keeps the test spells.
  t.clear(worldclock::Src::server);
  assert(t.n == 1 && t.e[0].src == worldclock::Src::test);
  std::puts("online/mmo world_test ok");
}
