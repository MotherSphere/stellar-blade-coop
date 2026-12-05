// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// The realm bodies' clip notify gate (DESIGN 10.10), free of Windows. SB's TriggerSingleAnimNotify skips a notify when
// the anim instance's HandleNotify returns true (swallow); the stub there returns false (pass_to_sb). For a notify on a
// realm body: vibration always swallowed; a footstep swallowed, pushed to the footstep ring when the body is audible;
// an engine sound or a Niagara effect passed when the body is audible, else swallowed; anything else passed (those
// skip on a plain actor). A notify on any other owner passes, as the stub. The gate only reads atomics and pushes to a
// fixed ring: the thread that runs notifies is not known. The slots are swapped by compare-and-swap from the expected
// value only and given back only where ours still sits. Pure: tests/native/online/mmo/bodies/notify_test.cpp checks
// it; online/mmo/bodies/notify_game.inc runs it.
#pragma once

#include <array>
#include <atomic>
#include <cstddef>
#include <cstdint>

namespace coop::mmo::bodies {

enum class Gate { pass_to_sb /*false*/, swallow /*true*/ };

// The four notify classes the gate tells apart, by their vtable (relocated by the game part).
struct Kinds {
  uint64_t vibration = 0, footstep = 0, sound = 0, niagara = 0;
};
constexpr size_t kGateBodies = 64;
// The audible actors and every realm body actor, written by the game thread once a frame.
struct Sets {
  Kinds kinds;
  std::array<std::atomic<uint64_t>, 8> audible{};
  std::atomic<uint8_t> n_audible{0};
  std::array<std::atomic<uint64_t>, kGateBodies> bodies{};
  std::atomic<uint8_t> n_bodies{0};
};

// The footsteps of audible bodies, for the game thread to play (S8c). Any number of pushers, one popper; full: the
// step is dropped.
struct FootRing {
  struct Step {
    uint64_t owner = 0, notify = 0, at_us = 0;
  };
  std::array<Step, 32> steps{};
  std::array<std::atomic<uint32_t>, 32> state{}; // 0 free, 2 being written, 1 ready.
  std::atomic<uint32_t> head{0}, tail{0};
  bool push(const Step &s) {
    const uint32_t i = head.fetch_add(1, std::memory_order_relaxed) % 32;
    uint32_t free_state = 0;
    if (!state[i].compare_exchange_strong(free_state, 2, std::memory_order_acquire))
      return false;
    steps[i] = s;
    state[i].store(1, std::memory_order_release);
    return true;
  }
  bool pop(Step &out) {
    for (uint32_t k = 0; k < 32; ++k) {
      const uint32_t i = (tail.load(std::memory_order_relaxed) + k) % 32;
      if (state[i].load(std::memory_order_acquire) == 1) {
        out = steps[i];
        state[i].store(0, std::memory_order_release);
        tail.store(i + 1, std::memory_order_relaxed);
        return true;
      }
    }
    return false;
  }
};

namespace notify_detail {
template <size_t N> bool in(const std::array<std::atomic<uint64_t>, N> &a, const std::atomic<uint8_t> &n, uint64_t v) {
  const size_t count = n.load(std::memory_order_acquire);
  for (size_t i = 0; i < count && i < N; ++i)
    if (a[i].load(std::memory_order_relaxed) == v)
      return true;
  return false;
}
} // namespace notify_detail

inline Gate gate(uint64_t owner, uint64_t notify, uint64_t notify_vtable, const Sets &sets, FootRing &ring,
                 uint64_t now_us) {
  using notify_detail::in;
  if (!owner || !in(sets.bodies, sets.n_bodies, owner))
    return Gate::pass_to_sb;
  const Kinds &k = sets.kinds;
  if (notify_vtable == k.vibration)
    return Gate::swallow;
  const bool heard = in(sets.audible, sets.n_audible, owner);
  if (notify_vtable == k.footstep) {
    if (heard)
      ring.push({owner, notify, now_us});
    return Gate::swallow;
  }
  if (notify_vtable == k.sound || notify_vtable == k.niagara)
    return heard ? Gate::pass_to_sb : Gate::swallow;
  return Gate::pass_to_sb;
}

// cas(from, to): what the slot held, written to only when it held from.
template <class Cas> bool swap(Cas &&cas, uint64_t expect, uint64_t ours) { return cas(expect, ours) == expect; }
template <class Cas> bool restore(Cas &&cas, uint64_t ours, uint64_t stub) { return cas(ours, stub) == ours; }

} // namespace coop::mmo::bodies
