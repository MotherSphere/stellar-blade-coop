// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).
// SB's menu stage, the worker's side (stage_game.inc): its repairs and its fault in the log.

namespace coop::pose {

namespace {
bool stage_fault_logged = false;
uint32_t stage_repairs_said = 0;
} // namespace

// Every pass: a line for each repair after a map change. The fault is said once.
void stage_pass() {
  if (const uint32_t n = stage_repairs; n != stage_repairs_said) {
    stage_repairs_said = n;
    say("menu stage: left with SB's leave and SB.HLOD back to 1 after a map change (" + std::to_string(n) +
        " this run)");
  }
  if (!stage_faulted || stage_fault_logged)
    return;
  stage_fault_logged = true;
  char text[200];
  std::snprintf(text, sizeof text, "menu stage fault 0x%08llx in %s reading 0x%llx: the stage stops for the run",
                static_cast<unsigned long long>(stage_fault_code.load()), fault_where(stage_fault_rva).c_str(),
                static_cast<unsigned long long>(stage_fault_address.load()));
  say(text);
}

} // namespace coop::pose
