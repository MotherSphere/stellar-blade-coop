// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// SB's equipped exterior items of our EVE (closet/sb_equip.h) for coop_closet_sb, on the game thread (Lua calls the
// export there). Each text is read fresh at its first character, behind this part's SEH latch: nothing is kept from
// one text to the next, so a map change reads 'none' while EVE is gone and the new EVE after it. A cutscene or photo
// mode changes nothing (a plain read of SB's map, no engine call). After coop off or the part's fault the export
// answers off before any read. Nothing is written to the game.

namespace coop::pose {
namespace {
std::atomic<bool> sb_equip_faulted{false}; // The latch: off for the run after a fault of the reads.
std::atomic<uint64_t> sb_equip_fault_code{0}, sb_equip_fault_rva{0}, sb_equip_fault_address{0};
coop::sb_equip::Stream sb_equip_stream; // Game thread only.

// Out of line with plain values in and out: the __try below catches a fault only in a function it calls.
__declspec(noinline) size_t sb_equip_body(char *out, size_t cap) {
  const auto read = [](uint64_t at, void *to, size_t size) {
    std::memcpy(to, reinterpret_cast<const void *>(at), size);
    return true;
  };
  const auto image = [](uint64_t a) { return base + (a - game::kImageBase); };
  return coop::sb_equip::text(read, image(pilot::kWorldAt), image(pilot::kNamePool),
                              image(coop::sb_equip::kNoneName), out, cap);
}
size_t sb_equip_fill(char *out, size_t cap) {
  size_t n = 0;
  __try {
    n = sb_equip_body(out, cap);
  } __except (fault_filter(GetExceptionInformation(), sb_equip_fault_code, sb_equip_fault_rva,
                           sb_equip_fault_address)) {
    sb_equip_faulted = true;
    n = 0;
  }
  return n;
}
// coop_closet_sb's answer: 1 + the next character, 1 at a text's end, 0 off.
int sb_equip_next() {
  if (sb_equip_faulted)
    return 0;
  const int r = sb_equip_stream.next(sb_equip_fill);
  return sb_equip_faulted ? 0 : r;
}
} // namespace
} // namespace coop::pose
