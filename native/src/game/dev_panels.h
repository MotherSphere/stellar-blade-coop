// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// coop devinfo: two read-only panels of SB's developer UI that ship with their UI logic, opened and closed through the
// game's own UI manager (FSBUMGManager, at the client's +0x48) with the calls SB's code makes for its own UIs. The
// quest debugger (UI definition QuestDebuggerMaster, ESBUILogicType_HUDQuestDebugger 51): QuestDebugger_Master's rich
// text, which the logic's tick (FUN_141e9bd80, at vtable +0x48, called by the manager each frame) fills with every
// quest the quest manager holds, its task groups and its tasks. The player info (DebugPlayerInfo,
// ESBUILogicType_DebugPlayerInfo 232): WB_DebugPlayerInfo's one line, "PlayerTagName: " and the client's string at
// +0xe0, set once at its start (FUN_141d876e0). Both logics are among the prototypes SB registers at startup
// (FUN_141fc75c0, 218 types); the cheat menu's (DebugCommand, 191) and BossChallengeDebugInfo's (240) are not, so those
// cannot open. Neither logic calls a quest, stat, item or save function: they read and set their widget's text. The
// cheats meant to show them (SBQuestDebuggerShow, SBHUDPlayerInfoDetailToggle) are stubs in shipping.
// The calls: find (FUN_141fc93f0: the manager's open UI entry whose logic has that type, or null), open
// (FUN_141fc8cc0: the manager, the type, no child list, no parent, 0, an empty FString it frees when it holds data, 0;
// the new entry, or null), as the client tick (FUN_141cd5270) opens type 235, and close (FUN_141fc9340: the manager and
// the entry's own type, read through the virtual at +0x38 of the entry's +0x10), as FUN_141abf5d0 closes type 242. The
// guard is part of what the client tick checks before its open: the client in game (flow 2) and playing (phase 0xe),
// the reads of game/travel.h. An open then makes the tick's other tests, in its order (refuse_tick): the client's
// +0xa21 not 1, not both +0xb60 and +0xb61 at 1, the row of the client's zone (FUN_141d01910 on the zone's FName at the
// client's +0x68, null for None or no row) with its type (+0x25) at 3, then FUN_141cf29a0 on the client returning 1.
// The bytes' meaning is unknown. The game thread calls the two functions only once the earlier tests pass, as the tick
// does: FUN_141cf29a0 starts loads it keeps at the client's +0x35d0 and +0x35e0 when the zone's type is 3. A close
// needs only the client and its manager. The client is read from its global, never through FUN_141a987d0, which
// allocates it when it is null.
// Pure, so tests/native/game/dev_panels_test.cpp checks the guard and the plan; eve/debug_game.inc makes the
// calls on the game thread under its own SEH latch, on the pinned build only.
#pragma once

#include <cstddef>
#include <cstdint>

#include "game/memory.h"

namespace coop::devinfo {

constexpr uint64_t kClientAt = 0x1470373f8;
constexpr uint64_t kManager = 0x48, kFlow = 0xa00, kPhase = 0xb9c;
constexpr int32_t kInGame = 2, kPlaying = 0xe;
constexpr uint64_t kFindUi = 0x141fc93f0, kOpenUi = 0x141fc8cc0, kCloseUi = 0x141fc9340;
constexpr uint64_t kEntryWidget = 0x10, kTypeSlot = 0x38;
// The client tick's (FUN_141cd5270) other open tests: client bytes +0xa21, +0xb60, +0xb61; the zone row
// (FUN_141d01910, given the address of the client's zone FName at +0x68) and its type byte +0x25; FUN_141cf29a0(client).
constexpr uint64_t kA21 = 0xa21, kB60 = 0xb60, kB61 = 0xb61, kZone = 0x68, kZoneType = 0x25;
constexpr uint64_t kCurrentZoneRow = 0x141d01910, kClientReady = 0x141cf29a0;
constexpr int16_t kZoneWanted = 3;

enum Panel : uint8_t { kOff, kQuest, kPlayer, kPanels };
constexpr int32_t kTypes[kPanels] = {0, 51, 232};
constexpr const char *kNames[kPanels] = {"off", "quest", "player"};

// Why an ask did nothing: no client, no UI manager, the client not in game or not playing (an open only), the
// game's open returned null, or one of the client tick's other open tests failed (an open only). The shops cast
// refuse's whys up to phase into their own, so new whys go at the end.
enum class Why : uint8_t { none, client, manager, flow, phase, game, a21, b60, zone, ready };
inline const char *why_name(Why w) {
  static const char *const kWhy[] = {"none",
                                     "no client",
                                     "no UI manager",
                                     "not in game",
                                     "not playing",
                                     "the game opened nothing",
                                     "the client's +0xa21 is 1",
                                     "the client's +0xb60 and +0xb61 are 1",
                                     "the zone's type is not 3",
                                     "the client's FUN_141cf29a0 said no"};
  return size_t(w) < sizeof kWhy / sizeof *kWhy ? kWhy[size_t(w)] : "?";
}

// What the game thread read before the calls.
struct Reads {
  uint64_t client = 0, manager = 0;
  int32_t flow = 0, phase = 0;
};
// The first guard that fails, or Why::none. opening: the ask opens a panel (a quest or player ask), not only closes.
inline Why refuse(const Reads &r, bool opening) {
  return !game::plausible(r.client)            ? Why::client
         : !game::plausible(r.manager)         ? Why::manager
         : opening && r.flow != kInGame        ? Why::flow
         : opening && r.phase != kPlaying      ? Why::phase
                                               : Why::none;
}

// The client tick's other open tests, read only for an open. zone: the zone row's type, -1 when there is no row or
// before it is read; ready: FUN_141cf29a0's answer. A fresh Tick refuses at the zone, so the game thread reads the
// zone once the bytes pass and calls FUN_141cf29a0 once the zone passes.
struct Tick {
  uint8_t a21 = 0, b60 = 0, b61 = 0;
  int16_t zone = -1;
  bool ready = false;
};
inline Why refuse_tick(const Tick &t) {
  return t.a21 == 1                  ? Why::a21
         : t.b60 == 1 && t.b61 == 1  ? Why::b60
         : t.zone != kZoneWanted     ? Why::zone
         : !t.ready                  ? Why::ready
                                     : Why::none;
}

// For an ask over the panels open now (open[kQuest], open[kPlayer]): each open panel that is not the one wanted
// closes, and the one wanted opens unless it is open already (kOff: none).
struct Plan {
  bool close[kPanels] = {};
  Panel open = kOff;
};
inline Plan plan(Panel want, const bool (&open)[kPanels]) {
  Plan p;
  for (uint8_t i = kQuest; i < kPanels; ++i)
    p.close[i] = open[i] && i != want;
  if (want != kOff && !open[want])
    p.open = want;
  return p;
}

} // namespace coop::devinfo
