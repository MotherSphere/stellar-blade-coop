// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The sound, Niagara and trail keys of the shows realm bodies play (DESIGN 10.10). start() takes a show when its first
// clip starts on a body (or, for a show with no clip, when its record would have started it): each kept key of the
// show (shows_table.h, kinds 2 sound, 3 Niagara, 4 trail) waits until its StartTime after the show's start, the show's
// start being the first clip's start less that clip key's own time. due() hands the keys whose time came, for the
// bodies of the audible set only: a key of a body out of it is dropped, a key more than 100 ms past its time is
// dropped (a show caught late, a frame cap that held it), a key whose asset or socket the display file does not hold
// yet is skipped (its asset index asked of Lua through need()). Caps: 16 keys a second a body, 4 spawns a frame (the
// rest wait a frame), 8 trails at once. A trail ends at StartTime + Duration (ended()). leave() drops a body's waiting
// keys and hands its trails to end (it left the audible set or hid); drop() forgets them with nothing to end (its body
// is gone: no write may reach a freed object); cut() drops the waiting keys only (a newer record replaced the move).
// Fixed arrays, no allocation. Pure: tests/native/online/mmo/bodies/showkeys_test.cpp checks it; online/mmo/bodies/
// bodies_game.inc runs it.
#pragma once

#include "online/mmo/bodies/display.h"     // Display
#include "online/mmo/bodies/shows_table.h" // ShowKey, ShowRow, show_row, kShowKeys

#include <array>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

// The slots of the audible set this frame (rules.h's audible, by slot).
struct Audible {
  std::array<uint8_t, 8> slots{};
  uint8_t n = 0;
  bool has(uint8_t slot) const {
    for (uint8_t i = 0; i < n && i < slots.size(); ++i)
      if (slots[i] == slot)
        return true;
    return false;
  }
};
// One key to start now: on slot's body, kind 2 sound, 3 Niagara, 4 trail (trail: its place in the 8).
struct Spawn {
  uint8_t slot = 0, kind = 0;
  uint16_t asset = 0;
  uint8_t sock = 0, sock2 = 0;
  const ShowKey *key = nullptr;
  uint8_t trail = 0;
};
// One trail to end: slot's, of asset, at its place in the 8.
struct EndTrail {
  uint8_t slot = 0;
  uint16_t asset = 0;
  uint8_t trail = 0;
};
// The tables ShowKeys reads: the real ones by default, fakes in the tests.
struct ShowKeysTables {
  const ShowRow *(*show)(uint16_t id) = show_row;
  const ShowKey *keys = kShowKeys;
};

class ShowKeys {
public:
  static constexpr size_t kPending = 128, kPerBodySecond = 16, kPerFrame = 4, kTrails = 8, kNeed = 16;
  static constexpr uint64_t kLateUs = 100'000, kSecondUs = 1'000'000;
  explicit ShowKeys(ShowKeysTables t = ShowKeysTables()) : t_(t) {}

  // Show show_id's kept keys on slot's body, its first clip started at clip_start_us. The slot's earlier keys go.
  void start(uint8_t slot, uint16_t show_id, uint64_t clip_start_us) {
    cut(slot);
    const ShowRow *row = t_.show(show_id);
    if (!row)
      return;
    uint64_t show_start = clip_start_us;
    for (uint16_t k = 0; k < row->key_count; ++k) {
      const ShowKey &key = t_.keys[row->first_key + k];
      if (key.kind == 1 && key.clip) { // The first clip key: the show began its own time earlier.
        const uint64_t back = uint64_t(key.at_ms) * 1000;
        show_start = clip_start_us > back ? clip_start_us - back : 0;
        break;
      }
    }
    for (uint16_t k = 0; k < row->key_count; ++k) {
      const ShowKey &key = t_.keys[row->first_key + k];
      if (key.kind < 2 || key.kind > 4)
        continue;
      size_t i = 0;
      while (i < kPending && used_[i])
        ++i;
      if (i == kPending) {
        ++capped_; // Full: the key is lost.
        continue;
      }
      used_[i] = true;
      pending_[i] = {slot, &key, show_start + uint64_t(key.at_ms) * 1000};
    }
  }
  // The same for a body of the audible set only: a body out of it keeps no key waiting, so up to 39 full bodies'
  // shows never take the places of the audible ones' keys (DESIGN 10.10: keys start for audible bodies).
  void start(uint8_t slot, uint16_t show_id, uint64_t clip_start_us, const Audible &heard) {
    if (heard.has(slot))
      start(slot, show_id, clip_start_us);
  }
  // The keys due at now_us, earliest first, at most max and 4 a frame.
  size_t due(uint64_t now_us, const Display &d, const Audible &a, Spawn *out, size_t max) {
    size_t n = 0;
    max = max < kPerFrame ? max : kPerFrame;
    while (n < max) {
      size_t best = kPending;
      for (size_t i = 0; i < kPending; ++i)
        if (used_[i] && pending_[i].at_us <= now_us && (best == kPending || pending_[i].at_us < pending_[best].at_us))
          best = i;
      if (best == kPending)
        break;
      used_[best] = false;
      const Pending p = pending_[best];
      const ShowKey &key = *p.key;
      if (!a.has(p.slot)) {
        ++quiet_;
        continue;
      }
      if (now_us - p.at_us > kLateUs) {
        ++past_;
        continue;
      }
      const bool trail = key.kind == 4; // A trail runs between its two sockets: both needed.
      const bool socks = trail ? d.sock(key.sock) && d.sock(key.sock2) : !key.sock || d.sock(key.sock);
      if (!d.asset(key.asset) || !socks) {
        if (key.asset && !d.asset(key.asset))
          ask(key.asset);
        ++missing_;
        continue;
      }
      if (!per_body(p.slot, now_us)) {
        ++capped_;
        continue;
      }
      Spawn s;
      s.slot = p.slot, s.kind = key.kind, s.asset = key.asset, s.sock = key.sock, s.sock2 = key.sock2, s.key = &key;
      if (trail) {
        size_t t = 0;
        while (t < kTrails && trails_[t].used)
          ++t;
        if (t == kTrails) {
          ++capped_;
          continue;
        }
        trails_[t] = {true, p.slot, key.asset, now_us + uint64_t(key.dur_ms) * 1000};
        s.trail = uint8_t(t);
      }
      stamp(p.slot, now_us);
      ++spawned_;
      out[n++] = s;
    }
    return n;
  }
  // The trails whose time ran out at now_us, at most max.
  size_t ended(uint64_t now_us, EndTrail *out, size_t max) {
    size_t n = 0;
    for (size_t t = 0; t < kTrails && n < max; ++t)
      if (trails_[t].used && trails_[t].end_us <= now_us) {
        trails_[t].used = false;
        out[n++] = {trails_[t].slot, trails_[t].asset, uint8_t(t)};
      }
    return n;
  }
  // slot's body left the audible set or hid: its waiting keys dropped, its trails (at most 8) into out to end.
  size_t leave(uint8_t slot, EndTrail *out) {
    cut(slot);
    size_t n = 0;
    for (size_t t = 0; t < kTrails; ++t)
      if (trails_[t].used && trails_[t].slot == slot) {
        trails_[t].used = false;
        out[n++] = {slot, trails_[t].asset, uint8_t(t)};
      }
    return n;
  }
  // slot's body is gone or another player has the slot: its keys and trails forgotten, nothing to end.
  void drop(uint8_t slot) {
    cut(slot);
    for (Trail &t : trails_)
      if (t.used && t.slot == slot)
        t.used = false;
    stamps_[slot] = {};
  }
  // slot's waiting keys dropped (a newer record replaced the move); its trails run to their end.
  void cut(uint8_t slot) {
    for (size_t i = 0; i < kPending; ++i)
      if (used_[i] && pending_[i].slot == slot)
        used_[i] = false;
  }
  // The asset indexes keys found missing, for Lua to load (at most 16); resolve() takes off the ones d holds now.
  size_t need(uint16_t *out, size_t max) const {
    size_t n = 0;
    for (; n < n_need_ && n < max; ++n)
      out[n] = need_[n];
    return n;
  }
  void resolve(const Display &d) {
    for (size_t i = 0; i < n_need_;)
      if (d.asset(need_[i]))
        need_[i] = need_[--n_need_];
      else
        ++i;
  }
  size_t trails() const {
    size_t n = 0;
    for (const Trail &t : trails_)
      n += t.used;
    return n;
  }
  uint32_t spawned() const { return spawned_; }
  uint32_t capped() const { return capped_; }
  uint32_t missing() const { return missing_; }
  uint32_t past() const { return past_; }
  uint32_t quiet() const { return quiet_; }

private:
  struct Pending {
    uint8_t slot = 0;
    const ShowKey *key = nullptr;
    uint64_t at_us = 0;
  };
  struct Trail {
    bool used = false;
    uint8_t slot = 0;
    uint16_t asset = 0;
    uint64_t end_us = 0;
  };
  // The last 16 spawn times of a body: a 17th within a second of the oldest is over the cap.
  struct Stamps {
    std::array<uint64_t, kPerBodySecond> at{};
    uint8_t next = 0, n = 0;
  };
  bool per_body(uint8_t slot, uint64_t now_us) const {
    const Stamps &s = stamps_[slot];
    return s.n < kPerBodySecond || now_us - s.at[s.next] >= kSecondUs;
  }
  void stamp(uint8_t slot, uint64_t now_us) {
    Stamps &s = stamps_[slot];
    s.at[s.next] = now_us;
    s.next = uint8_t((s.next + 1) % kPerBodySecond);
    if (s.n < kPerBodySecond)
      ++s.n;
  }
  void ask(uint16_t asset) {
    for (size_t i = 0; i < n_need_; ++i)
      if (need_[i] == asset)
        return;
    if (n_need_ < kNeed)
      need_[n_need_++] = asset;
  }

  ShowKeysTables t_;
  std::array<Pending, kPending> pending_{};
  std::array<bool, kPending> used_{};
  std::array<Trail, kTrails> trails_{};
  std::array<Stamps, 256> stamps_{};
  std::array<uint16_t, kNeed> need_{};
  size_t n_need_ = 0;
  uint32_t spawned_ = 0, capped_ = 0, missing_ = 0, past_ = 0, quiet_ = 0;
};

} // namespace coop::mmo::bodies
