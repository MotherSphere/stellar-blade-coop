// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// online.mmo's copy of the play calls of online/partner/play_game.inc (December 2026), with the footstep cap of
// online/partner/sound.h's viewer (32 a second for all): its own from then on, in coop::mmo::bodies.
// A realm body's footsteps (DESIGN 10.10). SB's footstep notify needs an SBCharacter owner, so the gate (notify.h)
// swallows it on a realm body and pushes it to the footstep ring; the game thread plays the sound part itself with her
// own EVE's footstep set, the way SB's footstep notify FUN_142019370 makes it (Ghidra, build 26123051, read twice):
// - The set: FUN_14213cbb0(&eve+0x2ed8 array, unused, count at +0x2ee0) walks the 16-byte entries from the last for
//   one whose object is a footstep set, returns its index or -1; FUN_142144310(entry's first word) gives that set,
//   -1 takes the default set at eve +0x2ef8.
// - The record: FUN_142191f70(set + 0x30, int *out, FName key by value) finds the notify's FootStepSetKey (notify
//   +0x38) in the set's map: 0x50-byte entries from the map's data (set +0x30), the value at +8: +0x00 the surface
//   table, +0x08 the socket FName, +0x10 the place offset (3 floats), +0x30 volume, +0x34 pitch, +0x38 the attach
//   byte. FUN_142364fc0(surface table, uint8 surface) gives the surface's record or null: +0x20 the sounds (8-byte
//   pointers), +0x28 their count, +0x30 the class override, +0x38 the attenuation.
// - The surface: SB's footstep stores the surface it traced at the owner's +0xb28 (0x14201aed3), so her EVE's last
//   one stands for every stranger; a surface with no record falls back to 0, then nothing (surface_record).
// - Each sound: FUN_1441ff120 makes the audio component (context, sound, volume 1.0, pitch 1.0, concurrency 0, a bool
//   0, a byte 1, the owner, the pool flag; the realm never takes SB's pool); FUN_1441088f0 places it; its
//   SoundClassOverride (+0x278) and AttenuationSettings (+0x2d0) from the record; FUN_144094850 and FUN_144094900 set
//   volume (notify +0x40 x value +0x30) and pitch (notify +0x44 x value +0x34); FUN_1441090b0 attaches it when the
//   attach byte is set (the rules at 0x146e15994, the socket FName in R9); FUN_1440944c0 sets each int parameter of
//   the notify (+0x48 data of 12-byte entries, FName then int; +0x50 count; None skipped); then the component's vtable
//   +0x570, Play (StartTime 0.0).
// Pure: tests/native/online/mmo/bodies/footstep_test.cpp checks the cap and the surface fallback; online/mmo/bodies/
// bodies_game.inc makes the calls.
#pragma once

#include <array>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

// SB's play calls (online/partner/play_game.inc's, renamed).
constexpr uint64_t kFootMakeSound = 0x1441ff120, kFootPlaceSound = 0x1441088f0, kFootAttachSound = 0x1441090b0,
                   kFootSetIntParam = 0x1440944c0, kFootSetVolume = 0x144094850, kFootSetPitch = 0x144094900,
                   kFootAttachRules = 0x146e15994;
constexpr size_t kFootPlaySlot = 0x570, kFootClassOverride = 0x278, kFootAttenuation = 0x2d0;
using FootMakeSound = uintptr_t (*)(uintptr_t context, uintptr_t sound, float volume, float pitch,
                                    uintptr_t concurrency, bool arg6, uint8_t arg7, uintptr_t owner, bool pool);
using FootPlaceSound = void (*)(uintptr_t comp, const float *location, const float *rotator, bool sweep,
                                uintptr_t hit, uint8_t teleport);
using FootAttachSound = uint64_t (*)(uintptr_t comp, uintptr_t parent, const uint8_t *rules, uint64_t socket);
using FootSetIntParam = void (*)(uintptr_t comp, uint64_t name, int32_t value);
using FootSetFloat = void (*)(uintptr_t comp, float value);
using FootPlay = void (*)(uintptr_t comp, float start);
// Her footstep set and the record of a surface.
constexpr uint64_t kFootFindSet = 0x14213cbb0, kFootSetOf = 0x142144310, kFootFindKey = 0x142191f70,
                   kFootSurfaceRecord = 0x142364fc0;
using FootFindSet = int32_t (*)(uintptr_t array, uint64_t unused, int32_t count);
using FootSetOf = uintptr_t (*)(uintptr_t object);
using FootFindKey = int32_t *(*)(uintptr_t map, int32_t *out, uint64_t key);
using FootSurfaceRecord = uintptr_t (*)(uintptr_t table, uint8_t surface);
constexpr size_t kFootSets = 0x2ed8, kFootSetCount = 0x2ee0, kFootDefaultSet = 0x2ef8, kFootSurface = 0xb28,
                 kFootMap = 0x30, kFootEntry = 0x50, kFootValue = 0x8;
constexpr size_t kFootValueTable = 0x0, kFootValueSocket = 0x8, kFootValuePlace = 0x10, kFootValueVolume = 0x30,
                 kFootValuePitch = 0x34, kFootValueAttach = 0x38;
constexpr size_t kFootRecordSounds = 0x20, kFootRecordCount = 0x28, kFootRecordClass = 0x30,
                 kFootRecordAttenuation = 0x38;
constexpr size_t kFootNotifyKey = 0x38, kFootNotifyVolume = 0x40, kFootNotifyPitch = 0x44, kFootNotifyParams = 0x48,
                 kFootNotifyParamCount = 0x50, kFootParamBytes = 0xc;
constexpr int32_t kFootSoundsMax = 4; // Sounds of one record played at most.
// The None FName's index, which SB's footstep compares a parameter's name with (0x14201a926) before setting it.
constexpr uint64_t kFootNoneName = 0x147017b00;

// 32 footsteps a second for all realm bodies; over it a step is dropped and counted.
class FootCap {
public:
  static constexpr size_t kPerSecond = 32;
  static constexpr uint64_t kSecondUs = 1'000'000;
  bool admit(uint64_t now_us) {
    if (n_ == kPerSecond && now_us - at_[next_] < kSecondUs) {
      ++dropped_;
      return false;
    }
    at_[next_] = now_us;
    next_ = (next_ + 1) % kPerSecond;
    if (n_ < kPerSecond)
      ++n_;
    return true;
  }
  uint32_t dropped() const { return dropped_; }

private:
  std::array<uint64_t, kPerSecond> at_{};
  size_t next_ = 0, n_ = 0;
  uint32_t dropped_ = 0;
};

// The record of her surface, else of surface 0, else 0. find(uint8_t surface) is FUN_142364fc0 on the value's table.
template <class Find> uint64_t surface_record(Find &&find, uint32_t her_surface) {
  if (const uint64_t r = find(uint8_t(her_surface)))
    return r;
  return uint8_t(her_surface) ? find(uint8_t(0)) : 0;
}

} // namespace coop::mmo::bodies
