// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online/mmo/bodies/clips_table.h and shows_table.h, as tools/realm_tables.py wrote them: every name finds its id and
// its length or row, ids run from 16 with no gap, an unknown name or id finds nothing, each key points inside the
// tables (asset, sockets, clip id) and each show's keys run in start order.
#include "online/mmo/bodies/clips_table.h"
#include "online/mmo/bodies/shows_table.h"

#include <cassert>
#include <cstdio>
#include <cstring>

using namespace coop::mmo::bodies;

namespace {
template <class T, size_t N> constexpr size_t count(const T (&)[N]) { return N; }
} // namespace

int main() {
  const size_t clips = count(kClips), shows = count(kShows);
  assert(clips == count(kClipLen) && shows == count(kShowById));
  for (size_t i = 0; i < clips; ++i) {
    if (i) assert(std::strcmp(kClips[i - 1].name, kClips[i].name) < 0);
    assert(kClips[i].id >= kFirstClip && kClips[i].id < kFirstClip + clips && kClips[i].id <= 4095);
    assert(clip_id(kClips[i].name) == kClips[i].id);
    assert(clip_len(kClips[i].id) == kClips[i].len_ms);
  }
  assert(clip_id("") == 0 && clip_id("P_Eve_No_Such_Clip") == 0 && clip_id("Proto_Run_") == 0);
  assert(clip_len(0) == 0 && clip_len(kFirstClip - 1) == 0 && clip_len(uint16_t(kFirstClip + clips)) == 0);
  // The NIKKE shot clip of gun mode (DLC_2) has its row.
  assert(clip_id("P_Eve_GunNikke_Shoot") != 0 && clip_id("P_Eve_GunNikke_Reload") != 0);

  size_t keys = 0;
  for (size_t i = 0; i < shows; ++i) {
    const ShowRow &r = kShows[i];
    if (i) assert(std::strcmp(kShows[i - 1].name, r.name) < 0);
    assert(r.id >= kFirstShow && r.id < kFirstShow + shows && r.id <= 4095);
    assert(show_id(r.name) == r.id && show_row(r.id) == &r);
    bool clip_seen = false;
    for (uint16_t k = r.first_key; k < r.first_key + r.key_count; ++k) {
      const ShowKey &key = kShowKeys[k];
      assert(key.kind >= 1 && key.kind <= 4);
      if (k > r.first_key) assert(kShowKeys[k - 1].at_ms <= key.at_ms);
      if (key.kind == 1) {
        assert(clip_len(key.clip) != 0 && key.asset == 0);
        if (!clip_seen) assert(r.first_clip == key.clip);
        clip_seen = true;
      } else {
        assert(key.clip == 0 && key.asset != 0 && key.asset < count(kShowAssets));
        assert(key.sock < count(kShowSockets) && key.sock2 < count(kShowSockets) && key.width_mode <= 2);
      }
    }
    if (!clip_seen) assert(r.first_clip == 0);
    keys += r.key_count;
  }
  assert(keys == count(kShowKeys) || (keys == 0 && count(kShowKeys) == 1));
  assert(show_id("") == 0 && show_id("No_Such_Show") == 0);
  assert(show_row(0) == nullptr && show_row(uint16_t(kFirstShow + shows)) == nullptr);
  std::puts("online/mmo/bodies tables_test ok");
}
