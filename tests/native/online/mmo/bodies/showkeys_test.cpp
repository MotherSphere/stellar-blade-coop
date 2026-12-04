// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/showkeys.h on fake tables (DESIGN 10.10, 16): a show's keys at their StartTime after its first
// clip started, a key already past dropped, the caps (16 keys a second a body, 4 spawns a frame, 8 trails at once), a
// body leaving the audible set drops its keys and ends its trails, a key with no asset or socket in the display file
// skipped (its asset asked of Lua), a body gone drops its keys and leaves no trail to end, a body out of the audible
// set starts no key.
#include "online/mmo/bodies/showkeys.h"

#include <cassert>
#include <cstdio>

using namespace coop::mmo::bodies;

namespace {
constexpr uint16_t kShow = 300, kBusy = 301, kTrails = 302, kLateClip = 303;
// kShow: a clip at 0, a sound at 100 ms (asset 1, socket 1), a Niagara key at 400 ms (asset 2, no socket), a trail at
// 200 ms for 300 ms (asset 3, sockets 2 and 3).
// kBusy: 20 sounds at 0 ms. kTrails: 10 trails at 0 ms for 1 s. kLateClip: its clip key at 250 ms, a sound at 300 ms.
const ShowKey kKeys[] = {
    {1, 0, 0, 0, 900, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
    {2, 100, 0, 1, 0, 1, 0, 1, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
    {4, 200, 300, 3, 0, 2, 3, 0, 1, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
    {3, 400, 0, 2, 0, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},
#define SOUND0 {2, 0, 0, 1, 0, 1, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}}
    SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, // 4 to 13
    SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, SOUND0, // 14 to 23
#define TRAIL0 {4, 0, 1000, 3, 0, 2, 3, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}}
    TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, TRAIL0, // 24 to 33
    {1, 250, 0, 0, 901, 0, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}}, // 34
    {2, 300, 0, 1, 0, 1, 0, 0, 0, 1, 1, 1, {0, 0, 0}, {0, 0, 0}},  // 35
};
const ShowRow kRows[] = {{"Show", kShow, 0, 4, 900},
                         {"Busy", kBusy, 4, 20, 0},
                         {"Trails", kTrails, 24, 10, 0},
                         {"LateClip", kLateClip, 34, 2, 901}};
const ShowRow *fake_show(uint16_t id) { return id >= kShow && id <= kLateClip ? &kRows[id - kShow] : nullptr; }
ShowKeys fresh() { return ShowKeys(ShowKeysTables{fake_show, kKeys}); }
Display full() {
  Display d;
  d.assets = {0, 0x100, 0x200, 0x300};
  d.socks.resize(4);
  for (int i = 1; i < 4; ++i)
    d.socks[i] = {true, 100 + i, 0};
  return d;
}
Audible heard(uint8_t slot) {
  Audible a;
  a.slots[0] = slot, a.n = 1;
  return a;
}
constexpr uint64_t T = 50'000'000;
} // namespace

int main() {
  Spawn out[16];
  EndTrail ends[16];
  const Display d = full();
  { // keys_at_start_time: each key at its StartTime after the frame the show's first clip started
    ShowKeys k = fresh();
    k.start(5, kShow, T);
    assert(k.due(T + 99'000, d, heard(5), out, 16) == 0);
    assert(k.due(T + 100'000, d, heard(5), out, 16) == 1 && out[0].kind == 2 && out[0].slot == 5 &&
           out[0].asset == 1 && out[0].sock == 1 && out[0].key == &kKeys[1]);
    assert(k.due(T + 200'000, d, heard(5), out, 16) == 1 && out[0].kind == 4 && out[0].sock == 2 &&
           out[0].sock2 == 3 && k.trails() == 1);
    assert(k.due(T + 400'000, d, heard(5), out, 16) == 1 && out[0].kind == 3 && out[0].asset == 2);
    // The trail ends at its StartTime + Duration.
    assert(k.ended(T + 499'000, ends, 16) == 0);
    assert(k.ended(T + 500'000, ends, 16) == 1 && ends[0].slot == 5 && ends[0].asset == 3 && k.trails() == 0);
    // A clip key at 250 ms: the show began 250 ms before the clip, its sound at 300 ms comes 50 ms after the clip.
    k.start(6, kLateClip, T);
    assert(k.due(T + 49'000, d, heard(6), out, 16) == 0);
    assert(k.due(T + 50'000, d, heard(6), out, 16) == 1);
  }
  { // past_key_dropped: a show caught 350 ms late keeps only the keys still ahead (within 100 ms of their time)
    ShowKeys k = fresh();
    k.start(5, kShow, T - 350'000);
    assert(k.due(T, d, heard(5), out, 16) == 0 && k.past() == 2);
    assert(k.due(T + 50'000, d, heard(5), out, 16) == 1 && out[0].kind == 3);
  }
  { // cap_16_a_second: 20 keys at once on one body: 16 in the first second, the rest dropped
    ShowKeys k = fresh();
    k.start(5, kBusy, T);
    size_t got = 0;
    for (int f = 0; f < 10; ++f)
      got += k.due(T + uint64_t(f) * 10'000, d, heard(5), out, 16);
    assert(got == 16 && k.capped() == 4);
    k.start(5, kBusy, T + 1'000'000); // A second later the body may again.
    assert(k.due(T + 1'000'000, d, heard(5), out, 16) == 4);
  }
  { // cap_4_a_frame: the rest wait a frame
    ShowKeys k = fresh();
    k.start(5, kBusy, T);
    assert(k.due(T, d, heard(5), out, 16) == 4);
    assert(k.due(T + 16'000, d, heard(5), out, 16) == 4 && k.capped() == 0);
  }
  { // cap_8_trails: 10 trails at once, 8 run, 2 dropped
    ShowKeys k = fresh();
    k.start(5, kTrails, T);
    size_t got = 0;
    for (int f = 0; f < 4; ++f)
      got += k.due(T + uint64_t(f) * 10'000, d, heard(5), out, 16);
    assert(got == 8 && k.trails() == 8 && k.capped() == 2);
  }
  { // leave_drops_and_ends_trails
    ShowKeys k = fresh();
    k.start(5, kShow, T);
    k.due(T + 200'000, d, heard(5), out, 16); // The sound and the trail.
    assert(k.trails() == 1);
    assert(k.leave(5, ends) == 1 && ends[0].slot == 5 && ends[0].asset == 3 && k.trails() == 0);
    assert(k.due(T + 400'000, d, heard(5), out, 16) == 0); // Its Niagara key went too.
    assert(k.ended(T + 600'000, ends, 16) == 0);
    // Out of the audible set when due: dropped, not spawned.
    k.start(5, kShow, T);
    assert(k.due(T + 100'000, d, heard(9), out, 16) == 0 && k.quiet() == 1);
  }
  { // missing_asset_or_socket_skipped: the asset asked of Lua, a later display holding it takes the ask off
    ShowKeys k = fresh();
    Display some = d;
    some.assets[1] = 0;  // The sound's asset.
    some.socks[3] = {}; // The trail's second socket.
    k.start(5, kShow, T);
    assert(k.due(T + 100'000, some, heard(5), out, 16) == 0 && k.due(T + 200'000, some, heard(5), out, 16) == 0);
    assert(k.due(T + 400'000, some, heard(5), out, 16) == 1 && out[0].kind == 3 && k.missing() == 2);
    uint16_t need[16];
    assert(k.need(need, 16) == 1 && need[0] == 1 && k.trails() == 0);
    k.resolve(some);
    assert(k.need(need, 16) == 1);
    k.resolve(d);
    assert(k.need(need, 16) == 0);
  }
  { // dead_body_drops_keys: nothing of that slot comes out, no trail is left to end
    ShowKeys k = fresh();
    k.start(5, kShow, T);
    k.start(6, kShow, T);
    Audible both = heard(5);
    both.slots[1] = 6, both.n = 2;
    assert(k.due(T + 200'000, d, both, out, 16) == 4 && k.trails() == 2);
    k.drop(5);
    assert(k.trails() == 1);
    assert(k.due(T + 400'000, d, both, out, 16) == 1 && out[0].slot == 6);
    assert(k.ended(T + 600'000, ends, 16) == 1 && ends[0].slot == 6);
    assert(k.leave(5, ends) == 0);
  }
  { // a newer record cuts the waiting keys; a running trail goes on to its end
    ShowKeys k = fresh();
    k.start(5, kShow, T);
    k.due(T + 200'000, d, heard(5), out, 16);
    k.cut(5);
    assert(k.due(T + 400'000, d, heard(5), out, 16) == 0 && k.trails() == 1);
    assert(k.ended(T + 500'000, ends, 16) == 1);
  }
  { // unheard_takes_no_place: shows on 30 bodies out of the audible set keep no key waiting, so the 128 places stay
    // free for the audible body's keys
    ShowKeys k = fresh();
    for (uint8_t s = 10; s < 40; ++s)
      k.start(s, kBusy, T, heard(5));
    k.start(5, kShow, T, heard(5));
    assert(k.capped() == 0);
    assert(k.due(T + 100'000, d, heard(5), out, 16) == 1 && out[0].slot == 5 && out[0].kind == 2);
  }
  std::puts("online/mmo/bodies showkeys_test ok");
}
