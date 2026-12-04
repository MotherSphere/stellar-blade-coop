// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm sender's moves (DESIGN 6.4 to 6.6), free of Windows: what one frame of her EVE's custom animation slots,
// jump count and show starts makes into action records. online/mmo/acts/acts_game.inc reads the game and feeds Watch on
// the game thread; tests/native/online/mmo/acts/acts_test.cpp checks it on fakes.
//
// The rules: a slot that plays with a FGuid other than the last one seen there is a new play, one record with its
// clip's id (the FGuid is read before and after the other fields: two different reads are a tear, the slot waits a
// frame). A name not in the clip table makes no record; it is counted, and logged once per name. The jump count going
// up to 1 or 2 gives the fixed ids 1 and 2. All slots stopped (the playing byte clear, or a weight of 0 for 100 ms)
// after a play gives id 0. A show start whose first clip is the record of the same 100 ms becomes that record (the
// show's id with arg bit 7); a show with no such clip gets its own record after 100 ms; a second anim key of the show
// last recorded, inside the show's longest key, is not new. Only the newest record rides in a presence: one made less
// than 100 ms after the last supersedes it (counted), two in one frame are a same-frame pair (counted, test A's rule
// for a second record). Watch allocates nothing. GunShowFilter: while her gun stance is on, SB's NIKKE shot show
// started on her is dropped before Watch sees it (the gunshot record of realm at is its one sender).
#pragma once

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <string_view>

#include "online/mmo/acts/latest.h"     // Act
#include "online/mmo/bodies/shows_table.h" // ShowRow, kShowKeys

namespace coop::mmo::acts {

constexpr uint16_t kLocomotion = 0, kJump = 1, kDoubleJump = 2;
constexpr uint64_t kPairUs = 100'000;      // A show and its clip, a presence interval, the weight-0 stop.
constexpr uint64_t kShowMinUs = 500'000;   // A show with no key length: its second key within this is not new.
constexpr size_t kSlotsMax = 16;           // arg bits 0 to 3.
constexpr size_t kUnknownSeen = 64, kUnknownQueue = 8, kSeenQueue = 16;

// The locomotion mode in anim bits 0 to 3 (DESIGN 6.6), bit 4 sprint, bit 5 rifle.
constexpr uint8_t kModeGround = 0, kModeAir = 1, kModeSwim = 2, kModeGlide = 3, kModeClimb = 4, kModeInteraction = 5,
                  kModeAim = 6, kModeLockOn = 7;
struct Flags {
  bool interaction = false, glide = false, swim = false, climb = false, air = false, aim = false, lock_on = false,
       sprint = false, rifle = false;
};
inline uint8_t anim_byte(const Flags &f) {
  const uint8_t mode = f.interaction ? kModeInteraction
                       : f.glide     ? kModeGlide
                       : f.swim      ? kModeSwim
                       : f.climb     ? kModeClimb
                       : f.air       ? kModeAir
                       : f.aim       ? kModeAim
                       : f.lock_on   ? kModeLockOn
                                     : kModeGround;
  return uint8_t(mode | (f.sprint ? 0x10 : 0) | (f.rifle ? 0x20 : 0));
}
// The native state bits (relay.md's): combat 0, cutscene 1, down 4. Lua's realm at bits 2, 3, 5, 6, 7 merge on the
// worker.
inline uint16_t state_bits(const Flags &, bool combat, bool cutscene, bool down) {
  return uint16_t((combat ? 0x01 : 0) | (cutscene ? 0x02 : 0) | (down ? 0x10 : 0));
}

// One custom animation slot as one frame read it: guid_a before the other fields, guid_b after.
struct Slot {
  bool playing = false;
  std::array<uint8_t, 16> guid_a{}, guid_b{};
  int32_t name_index = 0, name_number = 0;
  float rate = 1, start = 0, marker = 0, weight = 0;
  bool hold = false;
};
struct FrameIn {
  std::array<Slot, kSlotsMax> slots{};
  uint8_t count = 0;
  int32_t jumps = 0;
  uint64_t now_us = 0;
};
struct Counters {
  uint32_t records = 0, superseded = 0, unknown = 0, tears = 0, same_frame_pairs = 0, shows = 0;
};
// A record made, for the probe's log line: the record, the clip's FName (0, 0 for a jump, a stop or a show alone) and
// its slot's rate and start.
struct Seen {
  Act act;
  int32_t name_index = 0, name_number = 0;
  float rate = 1, start = 0;
};

// An FName as text into out (cap bytes, no NUL needed), false when unread. clip_id and show_row: the tables'
// (online/mmo/bodies/), fakes in the tests.
using NameFn = bool (*)(int32_t index, int32_t number, char *out, size_t cap, size_t &len);
using ClipIdFn = uint16_t (*)(std::string_view);
using ShowRowFn = const bodies::ShowRow *(*)(uint16_t);

class Watch {
public:
  Watch(NameFn name, ClipIdFn clip_id, ShowRowFn show_row) : name_(name), clip_id_(clip_id), show_row_(show_row) {}

  void frame(const FrameIn &f) {
    frame_records_ = 0;
    const uint64_t now = f.now_us;
    const size_t n = std::min<size_t>(f.count, kSlotsMax);
    bool all_stopped = true;
    for (size_t i = 0; i < n; ++i) {
      const Slot &s = f.slots[i];
      if (!s.playing || s.weight > 0) // A stopped slot forgets its weight-0 time: its next play counts its own.
        zero_since_[i] = 0;
      else if (s.playing && !zero_since_[i])
        zero_since_[i] = now ? now : 1;
      const bool stopped = !s.playing || (zero_since_[i] && now - zero_since_[i] >= kPairUs);
      all_stopped = all_stopped && stopped;
      if (!s.playing)
        continue;
      if (s.guid_a != s.guid_b) {
        ++c_.tears;
        continue;
      }
      if (s.guid_a == last_guid_[i] || s.guid_a == std::array<uint8_t, 16>{})
        continue;
      last_guid_[i] = s.guid_a;
      char text[256];
      size_t len = 0;
      const uint16_t id = name_(s.name_index, s.name_number, text, sizeof text, len)
                              ? clip_id_(std::string_view(text, len))
                              : 0;
      if (!id) {
        ++c_.unknown;
        unknown(s.name_index, s.name_number);
        continue;
      }
      const uint8_t arg = uint8_t((i & kArgSlot) | (s.hold ? kArgHold : (s.marker == -1.0f ? kArgLoop : 0)));
      if (pending_show_ && now - pending_at_ <= kPairUs && show_clip(pending_show_) == id) {
        record(now, pending_show_, uint8_t(arg | kArgShow), s);
        ++c_.shows;
        pending_show_ = 0;
      } else {
        record(now, id, arg, s);
      }
      active_ = true;
    }
    if (f.jumps > jumps_ && (f.jumps == 1 || f.jumps == 2))
      record(now, f.jumps == 1 ? kJump : kDoubleJump, 0, Slot{});
    jumps_ = f.jumps;
    if (pending_show_ && now - pending_at_ > kPairUs) { // Its clip never came: the show alone.
      record(now, pending_show_, uint8_t((pending_slot_ & kArgSlot) | kArgShow), Slot{});
      ++c_.shows;
      pending_show_ = 0;
      active_ = true;
    }
    if (active_ && all_stopped && !frame_records_) {
      record(now, kLocomotion, 0, Slot{});
      active_ = false;
    }
  }

  // A show's anim key started on her (the show hook, drained on the game thread).
  void show(uint64_t now_us, uint16_t show_id, uint8_t slot) {
    const bodies::ShowRow *row = show_row_(show_id);
    if (!row)
      return;
    if (show_id == last_show_ && now_us >= last_show_at_ && now_us - last_show_at_ < show_us(*row))
      return; // A second anim key of the show already recorded.
    last_show_ = show_id, last_show_at_ = now_us;
    if (c_.records && !(newest_.arg & kArgShow) && newest_.action == row->first_clip && row->first_clip &&
        now_us >= newest_at_ && now_us - newest_at_ <= kPairUs) {
      newest_.action = show_id; // The record of the play it started becomes the show's.
      newest_.arg |= kArgShow;
      ++c_.shows;
      return;
    }
    pending_show_ = show_id, pending_at_ = now_us, pending_slot_ = slot;
  }

  // The newest record with its age at now_us; all zero before any.
  Act newest(uint64_t now_us) const {
    Act a = newest_;
    if (c_.records)
      a.ago_ms = uint16_t(std::min<uint64_t>(65535, (now_us > newest_at_ ? now_us - newest_at_ : 0) / 1000));
    return a;
  }
  uint64_t newest_us() const { return newest_at_; }
  Counters counters() const { return c_; }
  // An unknown clip name to log, once per name: false when none waits.
  bool take_unknown(int32_t &index, int32_t &number) {
    if (!unknown_queued_)
      return false;
    --unknown_queued_;
    index = unknown_queue_[unknown_queued_][0], number = unknown_queue_[unknown_queued_][1];
    return true;
  }
  // The records made since the last take, oldest first, kSeenQueue at most (the probe's log; older ones are lost).
  bool take_seen(Seen &out) {
    if (seen_read_ == seen_write_)
      return false;
    out = seen_[seen_read_++ % kSeenQueue];
    return true;
  }

private:
  uint16_t show_clip(uint16_t show_id) const {
    const bodies::ShowRow *row = show_row_(show_id);
    return row ? row->first_clip : 0;
  }
  // The show's longest key end, at least kShowMinUs.
  static uint64_t show_us(const bodies::ShowRow &row) {
    uint64_t end = 0;
    constexpr size_t keys = sizeof(bodies::kShowKeys) / sizeof(bodies::kShowKeys[0]);
    for (size_t k = row.first_key; k < size_t(row.first_key) + row.key_count && k < keys; ++k)
      end = std::max<uint64_t>(end, uint64_t(bodies::kShowKeys[k].at_ms) + bodies::kShowKeys[k].dur_ms);
    return std::max<uint64_t>(end * 1000, kShowMinUs);
  }
  void record(uint64_t now, uint16_t action, uint8_t arg, const Slot &s) {
    if (c_.records && now >= newest_at_ && now - newest_at_ < kPairUs)
      ++c_.superseded;
    if (frame_records_)
      ++c_.same_frame_pairs;
    ++frame_records_, ++c_.records;
    newest_ = Act{uint8_t(newest_.aseq + 1), action, 0, arg};
    newest_at_ = now;
    if (seen_write_ - seen_read_ == kSeenQueue)
      ++seen_read_; // The oldest is lost.
    seen_[seen_write_++ % kSeenQueue] = Seen{newest_, action >= 16 && !(arg & kArgShow) ? s.name_index : 0,
                                             action >= 16 && !(arg & kArgShow) ? s.name_number : 0, s.rate, s.start};
  }
  void unknown(int32_t index, int32_t number) {
    for (size_t k = 0; k < unknown_count_; ++k)
      if (unknown_seen_[k][0] == index && unknown_seen_[k][1] == number)
        return;
    if (unknown_count_ < kUnknownSeen)
      unknown_seen_[unknown_count_++] = {index, number};
    if (unknown_queued_ < kUnknownQueue)
      unknown_queue_[unknown_queued_++] = {index, number};
  }

  NameFn name_;
  ClipIdFn clip_id_;
  ShowRowFn show_row_;
  std::array<std::array<uint8_t, 16>, kSlotsMax> last_guid_{};
  std::array<uint64_t, kSlotsMax> zero_since_{};
  int32_t jumps_ = 0;
  bool active_ = false;
  uint32_t frame_records_ = 0;
  Act newest_;
  uint64_t newest_at_ = 0;
  uint16_t last_show_ = 0, pending_show_ = 0;
  uint64_t last_show_at_ = 0, pending_at_ = 0;
  uint8_t pending_slot_ = 0;
  Counters c_;
  std::array<std::array<int32_t, 2>, kUnknownSeen> unknown_seen_{};
  std::array<std::array<int32_t, 2>, kUnknownQueue> unknown_queue_{};
  size_t unknown_count_ = 0, unknown_queued_ = 0;
  std::array<Seen, kSeenQueue> seen_{};
  uint32_t seen_read_ = 0, seen_write_ = 0;
};

// While her gun stance is on (realm at's stance word), the gunshot record (online/mmo/session.h's Mine, from realm at)
// is the only sender of gun mode's shot (DESIGN 6.4): the show hook's start of SB's NIKKE shot show on her is dropped.
// Its FName pair is learnt from its text once (the name read only while the stance is on and the pair unknown); then a
// pair compare.
constexpr std::string_view kGunShotShow = "P_Eve_GunNikke_ShootSlug1";
class GunShowFilter {
public:
  explicit GunShowFilter(NameFn name) : name_(name) {}
  // A show start of the ring by its FName: true when it is dropped.
  bool drops(bool stance, int32_t index, int32_t number) {
    if (!stance)
      return false;
    if (!known_) {
      char text[64];
      size_t len = 0;
      if (!name_(index, number, text, sizeof text, len) || std::string_view(text, len) != kGunShotShow)
        return false;
      known_ = true, index_ = index, number_ = number;
    }
    return index == index_ && number == number_;
  }

private:
  NameFn name_;
  bool known_ = false;
  int32_t index_ = 0, number_ = 0;
};

} // namespace coop::mmo::acts
