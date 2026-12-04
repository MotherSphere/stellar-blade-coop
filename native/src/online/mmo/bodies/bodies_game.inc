// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). The realm's bodies on the game thread (DESIGN 10.1):
// the one 256-slot table (online/mmo/bodies/table.h) that glue/steam.cpp's realm_pass writes through
// realm_table_write. The game thread's body work, which copies it with copy_if_new, comes with S6.
namespace coop::pose {
namespace {
coop::mmo::bodies::Table realm_bodies_table;
} // namespace

// ---- The worker's side (glue/tick.h) ----
void realm_table_write(const coop::mmo::bodies::Slots &slots) { coop::mmo::bodies::write(realm_bodies_table, slots); }
uint64_t realm_clock_us() { return clock_us(); }
} // namespace coop::pose
