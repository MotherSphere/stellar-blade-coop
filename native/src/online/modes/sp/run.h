// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Survival Protocol's run started from the co-op save (coop sp start, online/modes/sp/run/run.lua), the native half,
// free of Windows: the guards, the stage map's walk and the pick by the stage word, the newest slot of the title's
// list, the death and result screens, the trip's states, the answer word, coop-status.txt's sprun line and the log
// lines. online/modes/sp/run_game.inc makes the reads and SB's calls on the game thread under its own SEH latch,
// run_worker.inc takes Lua's three requests. tests/native/online/modes/sp/run_test.cpp checks this file.
//
// The trip: SB's full save 0x141ce8050 (client, 0, 0, &empty, &empty, 0), as the SBO lobby's entry makes it, with
// SB's save queue at 0 before the call and 1 after it, then each frame until the queue reads 0 again (30 s at most)
// with the time of SB's last save moved. Then, in one frame, the guards again, the stage whose key text is the asked
// stage word (Lua reads that word from SP's own files) and SB's Boss Challenge entry 0x141ce4150 (client, &key,
// &preset 0, D). The entry looks the key up in the stage map at client +0x3628 (0x141ab1f00), queues SB's URL warp
// into the stage's zone and sets the run byte +0x3688 (0x141ce4298). Preset 0 rebuilds the arena loadout from the
// newest slot of the title's slot list (0x141cf3750, read by the entry right after the warp), so the guard needs that
// slot to be the entered one (+0x54).
//
// The way back is SB's in-game reload 0x141cf2610 (client, 0, 0, D, 0, 1) of the entered slot. Argument 6 at 1 sets
// the countdown +0x2fa4 to 0 (0x141cf2884), so the leave starts at the next client tick even while a result screen
// pauses the world. From a run it follows nine writes taken from SB's own exits: +0x3688 = 0 (0x141ce46cf), +0x36f0 =
// 0 (StartLobby re-enters a run while +0x3688 and +0x36f0 are 1: 0x141cca6d0, 0x141cca6dd), word +0x3696 = 3
// (0x141cdaadd; byte +0x3696 must stay non-zero, lobby state 3 removes the result pause only then: 0x141cd4779),
// client +0xa4 = 0 (0x141cdaaeb) and the registry's +0xe4 = 0 (0x141cdaaf6; the entry set both to the
// newest save's count when it is above 0), +0x3b90 = 0 (0x141cdaafc), +0x3ec1 = 0 (0x141cdab02), the photo manager's
// +0x41 = 0 (0x141ab4667; the Boss Challenge finish sets it) and the resource cache's +0x8c1 = 0 (0x141ab4675; the
// entry set it to 1 at 0x141ce4528). The exit 0x141cdaa70 also restores the loadout (0x141ab6e10 through 0x141ab4620)
// and calls 0x14249c2f0: the back leaves those two to the reload of the save. In a type-5 zone with no run (SBO Xion)
// the back is the reload alone.
//
// The death screen (UI type 0x14, controller vtable 0x145c341e0) is opened by the actor's death 0x141a6efe0
// (0x141a70533), which sets EVE's life state +0x2600 to 3 (0x141a6f32c) and writes neither the phase +0xb9c nor the
// camp request +0xb60. The phase is set only by 0x141cd2c80 (0x141cd2c88), called by the load, warp, leave and lobby
// flows; the client's constructor 0x141cc7e00 and reset 0x141cc9740 zero it. The camp request is set by 0x141cdbbc0
// (0x141cdbbcc) once a respawn is asked (0x141cdb440); the client tick 0x141cd5270 and others only zero it. EVE stays
// in the actor map: the respawn looks her up there (0x141cdb484). So the guards above hold on that screen. SB's save
// has no death test of its own. So a start reads EVE's life state +0x2600 on the actor 0x141aae0d0 finds by the
// client's +0x58, as SB reads it at 0x141cd5f93 (2 to 5 refused there). SB's own deferred save test 0x141cd5e20
// refuses 2 and 3 (0x141cd5ed3) and a set byte +0xa18 (0x141cd5ee3). A start is refused while she is down, while the
// death screen is past its state 0 and while +0xa18 is set. The screen opens in state 0 (0x141e452bc) and keeps it
// while its float +0xb4 is above 0 (0x141e46750). The life state covers that time. The back acts on a down EVE only
// in the screen's prompt state 2: its input handler 0x141e46860 takes Left (respawn, state 3) and Right (Exit, state
// 9 then ExitToLobby) only in state 2 (0x141e4688e, 0x141e469bb). The result screen (UI type 0xef, controller vtable
// 0x145c1fc98) runs LeaveKeepActive or ExitToLobby from its states 3 and 4 and closes in 5 (0x141d60810): the back
// waits while it is in one of them.
//
// Addresses and offsets are for Stellar Blade's Steam build 26123051. Those shared with the SBO lobby and SBO Xion
// come from game/sbo.h, game/travel.h and game/slot.h; the ones below are this module's own.
#pragma once

#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <iterator>
#include <string>
#include <string_view>

#include "game/memory.h" // plausible
#include "game/sbo.h"    // ReloadWatch
#include "game/slot.h"   // kSlots
#include "game/travel.h" // kInGame, kPlaying
#include "online/modes/sp/xion/clerk.h" // The SP clerk's choice list: run_game.inc and run_worker.inc swap it.

namespace coop::sprun {

// ---- SB's function and globals, this module's own (image addresses) ----
// Boss Challenge entry: (client, const FName *key, const u8 *preset, u8 D).
constexpr uint64_t kStart = 0x141ce4150;
constexpr uint64_t kNamesReady = 0x146fb0aaa;     // Byte: the FName pool is made once it is not 0 (0x14293d2e4).
// u32: NAME_None's comparison index (0x141ce4167 compares the key with it).
constexpr uint64_t kNoneIndex = 0x147017b00;
constexpr uint64_t kResourceCache = 0x147037418;  // The resource cache's pointer (getter 0x141a984c0; never made here).
constexpr size_t kCacheByte = 0x8c1;              // Its byte the entry sets (0x141ce4528) and 0x141ab4675 clears.
// The registry's int32 (game/travel.h's kRegistryAt, getter 0x141a98bc0) the entry sets to the save's count
// (0x141ce4150) and the exit zeroes (0x141cdaaf6).
constexpr size_t kRegistryCount = 0xe4;
constexpr size_t kPhotoPause = 0x41; // u8 of the photo manager (fight::kPhotoMode), cleared at 0x141ab4667.
// ---- Client fields (client = u64 [0x1470373f8]) ----
constexpr uint64_t kStageMap = 0x3628; // TMap stage key -> stage value (0x141ab1f00 finds a key in it).
constexpr uint64_t kStep = 0x3696;     // u8 step and u8 +0x3697 next to it, written as one word by the exits.
constexpr uint64_t kCount = 0xa4;      // int32: the entry's copy of the save's count above 0; the exit zeroes it.
constexpr uint64_t kRetry = 0x36f0;    // u8: StartLobby re-enters a run while this and +0x3688 are 1 (0x141cca6dd).
constexpr uint64_t kNgCopy = 0x3b90;   // int32: the entry's copy of the newest save's count; the exits zero it.
constexpr uint64_t kLoadout = 0x3ec1;  // u8: the generic exit zeroes it (0x141cdab02).
constexpr uint64_t kKeep = 0x13d0;     // u8: SB's DontDestroy record is held (backup 0x141ce6647 sets it; restore
                                       // 0x141ce72d9 needs it). Read for the status line only, never written.
constexpr uint64_t kUi = 0x48;         // SB's UI manager (0x141fc93f0 walks it for a screen of a type).
constexpr uint64_t kSaveBlock = 0xa18; // u8: SB's deferred save test 0x141cd5e20 refuses while it is set (0x141cd5ee3).
constexpr uint64_t kSlotList = 0xa08;  // The title's slot list (0xa8-byte entries); its count is slot::kCacheCount.
// ---- The title's slot list entry, as 0x141cf3750 reads it: two times (the newest has the largest of the two) and
// the slot's number ----
constexpr size_t kListStride = 0xa8, kListTimeA = 0x50, kListTimeB = 0x58, kListSlot = 0x48;
constexpr int32_t kMaxListed = 64; // A longer list is not SB's (its slot files are 00 to 04).
// ---- The UI manager: screen entries +0x10, count +0x18; an entry's controller +0x60, whose vtable slot +0x10 gives
// its type (0x141fc93f0). The two controllers by vtable, and the state each keeps ----
constexpr size_t kUiList = 0x10, kUiCount = 0x18, kUiController = 0x60;
constexpr uint64_t kDeathVtable = 0x145c341e0;   // Death screen controller (slot +0x10 = 0x141619b70: type 0x14).
constexpr uint64_t kResultsVtable = 0x145c1fc98; // Result screen controller (slot +0x10 = 0x141d5fd40: type 0xef).
constexpr size_t kDeathState = 0xb0;   // u8: 1 dead animation, 2 prompts, 3 respawn asked, 9 Exit asked (0x141e46b70).
constexpr size_t kResultsState = 0xb4; // int32: 1 and 6 count down to 2, 3 Retry, 4 Exit, 5 closing (0x141d60810).
constexpr int32_t kDeathPrompt = 2;
constexpr int32_t kMaxScreens = 256; // A longer screen list is not SB's.
// ---- The stage map, as 0x141ab1f00 finds and 0x141ae0bf0 empties it: element data +0, element count +8, inline
// allocation bits +0x10, heap bits +0x20 (used when not 0), bit count +0x28; each element 0x48 bytes: key FName +0
// (compared as one 64-bit value), value +8 whose row alias FName is at +8, rows pointer at +0x10, row count at +0x18
// (0x141aba250) ----
constexpr size_t kMapNum = 0x08, kMapInlineBits = 0x10, kMapHeapBits = 0x20, kMapNumBits = 0x28;
constexpr size_t kElement = 0x48, kElemKey = 0x00, kElemAlias = 0x10, kElemRows = 0x18, kElemRowCount = 0x20;
constexpr size_t kMaxStages = 64;  // The list keeps this many; more are counted, not listed.
constexpr size_t kStageChars = 40; // The longest stage word (link/protocol.h checks it).
constexpr uint64_t kSnapMs = 500;  // The status line's plain reads, this often.

enum class Verb : uint8_t { none, list, start, back };
// link/protocol.h's Request::sprun: 1 list, 2 start, 3 back. Any other number is no verb.
inline Verb verb_of(uint8_t n) {
  return n == 1 ? Verb::list : n == 2 ? Verb::start : n == 3 ? Verb::back : Verb::none;
}
inline const char *verb_word(Verb v) {
  static const char *const kWords[] = {"none", "list", "start", "back"};
  return size_t(v) < std::size(kWords) ? kWords[size_t(v)] : "?";
}

// Why a request did nothing. off: coop off. build: not the pinned build. fault: this part's latch. client: the
// client, the world or the tables are not made. names: the FName pool is not made. coop: the game is not on the
// co-op save files. slot: no entered slot, or (back) another slot than at the start. newest: the title list's newest
// slot is not the entered slot. busy: a start's save or a way back is under way. run: a Boss Challenge run is on.
// retry: SB's retry is armed. flow, phase, warp, camp, reload: not in game, not playing, a warp written, the death
// screen's camp request, SB's reload under way. logic: our EVE is not in the world's actor map. theater: a cutscene
// or talk plays, or its read stopped. photo: SB's photo mode is active. nosave: SB's save refuses here (+0x100, or a
// zone of type 3 or 6), or SB's own deferred save would (+0xa18). inzone: already in a type-5 zone. manager: SB's save
// manager is not there or changed. queue:
// a save is queued. unsaved: the save was not queued, or its write did not move the time of the last save. timeout:
// the write took more than 30 s. key: no usable stage, or more than one, has the asked word. game: SB's entry returned
// 0. nostart: back with no start this game run. left: the game left the run on its own. dying: (start) EVE is down or
// the death screen is past its state 0; (back) EVE is down or the death screen is open past its state 0, out of its
// prompts. exiting: the result screen runs its Retry or Exit. source: the reload would take another source than the
// slot's file. notrun: back while the run byte is 0. notarena: back outside a type-5 zone. stuck: SB's reload returned
// 0 after the run's nine writes, which stay: quit to the title without saving. verb: the request's number is no verb.
enum class Why : uint8_t {
  none, off, build, fault, client, names, coop, slot, newest, busy, run, retry, flow, phase, warp, camp, reload, logic,
  theater, photo, nosave, inzone, manager, queue, unsaved, timeout, key, game, nostart, left, dying, exiting, source,
  notrun, notarena, stuck, verb
};
inline const char *why_word(Why w) {
  static const char *const kWords[] = {
      "none",    "off",    "build",  "fault",   "client",  "names",   "coop",  "slot",    "newest",  "busy",
      "run",     "retry",  "flow",   "phase",   "warp",    "camp",    "reload", "logic",  "theater", "photo",
      "nosave",  "inzone", "manager", "queue",  "unsaved", "timeout", "key",   "game",    "nostart", "left",
      "dying",   "exiting", "source", "notrun", "notarena", "stuck",  "verb"};
  static_assert(std::size(kWords) == size_t(Why::verb) + 1);
  return size_t(w) < std::size(kWords) ? kWords[size_t(w)] : "?";
}

// What the game thread read in the frame of a step. ready: the client, the world and the tables are made. names: the
// FName pool byte. coop: the saves read slot::Saves::coop (the worker's, at the ask). slot +0x54; newest: the title
// list's newest slot (-1 for none). flow +0xa00, phase +0xb9c, warp +0xa20, camp +0xb60, reload +0x2f9c, run
// +0x3688, retry +0x36f0, source: +0x3fc8 or +0x2f9f set. no_save +0x100 and zone_nosave (the zone row's type 3 or 6):
// SB's save refuses. save_block +0xa18: SB's deferred save test 0x141cd5e20 refuses. type5: 0x141cf7630's answer.
// logic: our EVE in the actor map; life: her life state +0x2600 there (0 when not read). theater, photo: as SBO Xion
// reads them. manager: SB's save manager (0 when not there); queue: its count. death, results: each screen's state,
// -1 while it is not open.
struct Reads {
  bool ready = false, names = false, coop = false, logic = false, theater = false, photo = false, type5 = false,
       zone_nosave = false;
  int32_t flow = 0, phase = 0, slot = -1, newest = -1, no_save = 0, death = -1, results = -1, life = 0;
  uint8_t run = 0, retry = 0, reload = 0, source = 0, warp = 0, camp = 0, save_block = 0;
  uint32_t queue = 0;
  uint64_t manager = 0;
};

// The trip on the game thread. saving: the save is queued, the start waits for its write. started: SB's entry
// returned 1, the warp runs. arrived: in the arena. back: SB's reload is queued and watched. returned: the reload
// ended in game. left: the game left the run on its own, or the reload ended on the title.
enum class Trip : uint8_t { idle, saving, started, arrived, back, returned, left };

// The guards every step shares: in game, playing, nothing queued, EVE there, no theater, no photo mode.
inline Why common_guard(const Reads &r) {
  if (r.flow != travel::kInGame)
    return Why::flow;
  if (r.phase != travel::kPlaying)
    return Why::phase;
  if (r.warp)
    return Why::warp;
  if (r.camp)
    return Why::camp;
  if (r.reload)
    return Why::reload;
  if (!r.logic)
    return Why::logic;
  if (r.theater)
    return Why::theater;
  if (r.photo)
    return Why::photo;
  return Why::none;
}
// EVE down: life state 2 Coma, 3 Dead, 4 Despawn or 5 Destroy (game/types.h's fight::kLife; SB's test 0x141cd5f93).
inline bool down(int32_t life) { return life >= 2 && life <= 5; }
// A start refused by the trip alone: one under way, or a run on.
inline Why trip_refusal(Trip t) {
  return t == Trip::saving || t == Trip::back       ? Why::busy
         : t == Trip::started || t == Trip::arrived ? Why::run
                                                    : Why::none;
}
// The first guard of coop sp start that fails, or Why::none, before the save and again right before SB's entry.
// key_ok: exactly one usable stage has the asked word.
inline Why start_guard(const Reads &r, bool key_ok) {
  if (!r.ready)
    return Why::client;
  if (!r.names)
    return Why::names;
  if (!r.coop)
    return Why::coop;
  if (r.slot < 0 || r.slot >= slot::kSlots)
    return Why::slot;
  if (r.newest != r.slot)
    return Why::newest;
  if (r.run)
    return Why::run;
  if (r.retry)
    return Why::retry;
  if (r.source)
    return Why::source;
  if (const Why w = common_guard(r); w != Why::none)
    return w;
  if (down(r.life) || r.death > 0)
    return Why::dying;
  if (r.no_save || r.zone_nosave || r.save_block)
    return Why::nosave;
  if (r.type5)
    return Why::inzone;
  if (!r.manager)
    return Why::manager;
  if (r.queue)
    return Why::queue;
  if (!key_ok)
    return Why::key;
  return Why::none;
}
// EVE down or the death screen past its state 0, out of its prompts; or the result screen in its Retry, Exit or
// closing state.
inline Why screen_guard(const Reads &r) {
  if ((down(r.life) || r.death > 0) && r.death != kDeathPrompt)
    return Why::dying;
  if (r.results >= 3 && r.results <= 5)
    return Why::exiting;
  return Why::none;
}
// The way back from a run: the slot of the start, the screens, the shared guards, the run on in a type-5 zone.
inline Why trip_guard(const Reads &r, int32_t slot_at_start) {
  if (!r.ready)
    return Why::client;
  if (r.slot < 0 || r.slot != slot_at_start)
    return Why::slot;
  if (const Why w = screen_guard(r); w != Why::none)
    return w;
  if (const Why w = common_guard(r); w != Why::none)
    return w;
  if (r.source)
    return Why::source;
  if (r.run != 1)
    return Why::notrun;
  if (!r.type5)
    return Why::notarena;
  return Why::none;
}
// The way out of SBO Xion (a type-5 zone with no run): the co-op slot, the shared guards. This side does not name the
// map (that is world.maps.sboxion's): run.lua asks sprun back with no run only while core.where puts EVE on
// /game/sbo_world/xion_p.
inline Why xion_guard(const Reads &r) {
  if (!r.coop)
    return Why::coop;
  if (r.slot < 0 || r.slot >= slot::kSlots)
    return Why::slot;
  if (const Why w = common_guard(r); w != Why::none)
    return w;
  if (r.source)
    return Why::source;
  return Why::none;
}
// What coop sp back does this frame: a refusal, nothing more (one is under way, or done), the reload after the run's
// nine writes, or the reload alone. Asked again it makes no second call.
enum class Call : uint8_t { none, trip, xion };
struct Plan {
  Why why = Why::none;
  Call call = Call::none;
};
inline Plan back_plan(const Reads &r, Trip t, int32_t slot_at_start) {
  if (t == Trip::saving)
    return {Why::busy, Call::none};
  if (t == Trip::back)
    return {Why::none, Call::none};
  if (t == Trip::started || t == Trip::arrived) {
    const Why w = trip_guard(r, slot_at_start);
    return {w, w == Why::none ? Call::trip : Call::none};
  }
  if (r.ready && r.type5 && !r.run) {
    const Why w = xion_guard(r);
    return {w, w == Why::none ? Call::xion : Call::none};
  }
  return {t == Trip::returned ? Why::none : t == Trip::left ? Why::left : Why::nostart, Call::none};
}

// After an accepted start, each frame: the warp's travel seen (SB's URL warp keeps +0xa00 at 2 and moves the phase off
// playing, 0x141cd2c80 from 0x141cdfb8c), then the arrival in game, playing, EVE there. The run byte dropping before
// or after the arrival is the game leaving the run (SB's exits clear it: 0x141ce46cf, 0x141cdaad7).
inline Trip run_step(Trip t, bool &saw_travel, uint8_t run, int32_t flow, int32_t phase, bool logic) {
  if (t != Trip::started && t != Trip::arrived)
    return t;
  if (!run)
    return Trip::left;
  if (t == Trip::arrived)
    return t;
  if (flow != travel::kInGame || phase != travel::kPlaying)
    saw_travel = true;
  return saw_travel && flow == travel::kInGame && phase == travel::kPlaying && logic ? Trip::arrived : t;
}
// The way back after SB's reload was queued, from game/sbo.h's ReloadWatch: done is the return; past its 60 s on the
// title (flow 0) or in the lobby flow (flow 1) the reload will not come back, the trip ends as left; else it is
// still watched.
inline Trip back_step(sbo::ReloadWatch::Step w, int32_t flow) {
  using Step = sbo::ReloadWatch::Step;
  return w == Step::done                                ? Trip::returned
         : w == Step::timeout && (flow == 0 || flow == 1) ? Trip::left
                                                          : Trip::back;
}

// An FName as SB stores it: comparison index in the low dword, number in the high dword. None is NAME_None's index
// with number 0.
inline bool is_none(uint64_t name, uint32_t none_index) { return uint32_t(name) == none_index && !(name >> 32); }
// A stage is usable when its value names a row alias or holds rows (0x141aba250 takes the alias, else the first row).
inline bool usable(uint64_t alias, int32_t rows, uint32_t none_index) {
  return !is_none(alias, none_index) || rows > 0;
}

// One set element of the stage map: its key, and whether it is usable.
struct Stage {
  uint64_t key = 0;
  bool ok = false;
};
// The stage map at map into out (cap at most), read through read(address, out, size) -> bool. seen: the set elements
// counted, cap or not. Returns the stages kept; 0 when the data or the heap bits are no pointer, or a read fails.
template <class Read>
size_t walk_map(Read &&read, uint64_t map, uint32_t none_index, Stage *out, size_t cap, uint32_t &seen) {
  seen = 0;
  uint64_t data = 0, heap_bits = 0;
  int32_t num = 0, numbits = 0;
  if (!read(map, &data, sizeof data) || !read(map + kMapNum, &num, sizeof num) ||
      !read(map + kMapHeapBits, &heap_bits, sizeof heap_bits) || !read(map + kMapNumBits, &numbits, sizeof numbits))
    return 0;
  if (!game::plausible(data) || num <= 0 || numbits <= 0 || (heap_bits && !game::plausible(heap_bits)))
    return 0;
  const uint64_t bits = heap_bits ? heap_bits : map + kMapInlineBits;
  const int32_t n = num < numbits ? num : numbits;
  size_t kept = 0;
  for (int32_t i = 0; i < n; ++i) {
    uint32_t word = 0;
    if (!read(bits + uint64_t(i >> 5) * 4, &word, sizeof word))
      return kept;
    if (!(word >> (i & 31) & 1))
      continue;
    ++seen;
    if (kept >= cap)
      continue;
    const uint64_t elem = data + uint64_t(i) * kElement;
    uint64_t alias = 0;
    int32_t rows = 0;
    Stage s;
    if (!read(elem + kElemKey, &s.key, sizeof s.key) || !read(elem + kElemAlias, &alias, sizeof alias) ||
        !read(elem + kElemRowCount, &rows, sizeof rows))
      return kept;
    s.ok = usable(alias, rows, none_index);
    out[kept++] = s;
  }
  return kept;
}
// The asked stage word and a key's text are the same in ASCII with case ignored (SB's FName compare folds case).
inline bool same_word(std::string_view a, std::string_view b) {
  if (a.size() != b.size())
    return false;
  for (size_t i = 0; i < a.size(); ++i) {
    const auto low = [](char c) { return c >= 'A' && c <= 'Z' ? char(c - 'A' + 'a') : c; };
    if (low(a[i]) != low(b[i]))
      return false;
  }
  return true;
}
// The key of the one stage whose text (text(key, out, cap) -> bool) is word. False with none, more than one, or an
// unusable one. An empty word matches nothing.
template <class Text> bool pick(const Stage *stages, size_t n, std::string_view word, Text &&text, uint64_t &key) {
  size_t found = 0;
  bool ok = false;
  for (size_t i = 0; i < n && !word.empty(); ++i) {
    char name[kStageChars + 2] = {};
    if (!text(stages[i].key, name, sizeof name) || !same_word(name, word))
      continue;
    ++found;
    key = stages[i].key;
    ok = stages[i].ok;
  }
  return found == 1 && ok;
}

// The newest slot of the title's slot list (list = [client+0xa08], count = [client+0xa10]) as 0x141cf3750 picks it:
// the entry with the largest of its two times, the first one on a tie. -1 for an empty or implausible list, or a
// failed read.
template <class Read> int32_t newest_slot(Read &&read, uint64_t list, int32_t count) {
  if (count <= 0 || count > kMaxListed || !game::plausible(list))
    return -1;
  int32_t slot = -1;
  int64_t best = 0;
  for (int32_t i = 0; i < count; ++i) {
    const uint64_t e = list + uint64_t(i) * kListStride;
    int64_t a = 0, b = 0;
    int32_t number = -1;
    if (!read(e + kListTimeA, &a, sizeof a) || !read(e + kListTimeB, &b, sizeof b) ||
        !read(e + kListSlot, &number, sizeof number))
      return -1;
    const int64_t t = a >= b ? a : b;
    if (i == 0 || t > best)
      best = t, slot = number;
  }
  return slot;
}

// The death and result screens' states in SB's UI manager, -1 for a screen not open. death_vtable and results_vtable
// are the runtime addresses of the two controller vtables.
struct Screens {
  int32_t death = -1, results = -1;
};
template <class Read> Screens screens(Read &&read, uint64_t manager, uint64_t death_vtable, uint64_t results_vtable) {
  Screens s;
  uint64_t list = 0;
  int32_t count = 0;
  if (!game::plausible(manager) || !read(manager + kUiList, &list, sizeof list) ||
      !read(manager + kUiCount, &count, sizeof count) || count <= 0 || count > kMaxScreens || !game::plausible(list))
    return s;
  for (int32_t i = 0; i < count; ++i) {
    uint64_t entry = 0, controller = 0, vtable = 0;
    if (!read(list + uint64_t(i) * 8, &entry, sizeof entry) || !game::plausible(entry) ||
        !read(entry + kUiController, &controller, sizeof controller) || !game::plausible(controller) ||
        !read(controller, &vtable, sizeof vtable))
      continue;
    if (vtable == death_vtable) {
      uint8_t state = 0;
      if (read(controller + kDeathState, &state, sizeof state))
        s.death = state;
    } else if (vtable == results_vtable) {
      int32_t state = -1;
      if (read(controller + kResultsState, &state, sizeof state))
        s.results = state;
    }
  }
  return s;
}
// How the run shows its end: the death screen out of its state 0, else the result screen open, else none.
inline const char *ended_word(const Screens &s) {
  return s.death > 0 ? "death" : s.results >= 0 ? "results" : "none";
}

// A request as the worker hands it to the game thread: its number, its verb, whether the saves are the co-op ones,
// and for a start the tier (for the status line) and the stage word.
struct Ask {
  uint32_t asks = 0;
  Verb verb = Verb::none;
  bool coop = false;
  uint32_t tier = 0;
  char stage[kStageChars + 1] = {};
};
// The answer to the last request handled, one word: asks 32-63, verb 8-15, why 0-7.
struct Answer {
  uint32_t asks = 0;
  Verb verb = Verb::none;
  Why why = Why::none;
};
inline uint64_t pack(const Answer &a) { return uint64_t(a.asks) << 32 | uint64_t(a.verb) << 8 | uint64_t(a.why); }
inline Answer unpack(uint64_t w) {
  Answer a;
  a.asks = uint32_t(w >> 32), a.verb = Verb(w >> 8 & 0xff), a.why = Why(w & 0xff);
  return a;
}

// What the trip did, for the status line: the tier asked, the save's write seen, SB's entry and reload answers (-1
// before the call), the arrival, the return, the leave.
struct Steps {
  int32_t tier = -1, start = -1, back = -1;
  bool saved = false, arrived = false, returned = false, left = false;
};
// The plain reads of the status line, every kSnapMs once asked: the title list's newest slot, the entered slot, the
// DontDestroy byte and the screens.
struct Snap {
  int32_t newest = -1, slot = -1, keep = -1;
  Screens screens;
};

inline std::string num(int32_t v) { return v < 0 ? std::string("-") : std::to_string(v); }
// coop-status.txt's sprun line (online/modes/sp/run/run.lua reads it):
//   sprun=off                                       (never asked this game run)
//   sprun=fault asks=<a> where=<text, maybe with spaces>
//   sprun=<verb> asks=<a> why=<word> tier=<t> saved=<0|1> start=<al> arrived=<0|1> back=<al> returned=<0|1>
//        left=<0|1> ended=<none|results|death> newest=<slot> slot=<slot> held=<byte>
// One line. "-" is a value not read or a call not made. held= is client+kKeep. Its key is not keep=: core/keep.lua
// reads keep= anywhere in coop-status.txt.
inline std::string status_line(uint64_t word, bool faulted, const std::string &where, const Snap &s, const Steps &t) {
  const Answer a = unpack(word);
  const std::string asks = " asks=" + std::to_string(a.asks);
  if (faulted)
    return "sprun=fault" + asks + " where=" + where;
  if (!a.asks)
    return "sprun=off";
  const auto bit = [](bool b) { return b ? "1" : "0"; };
  return std::string("sprun=") + verb_word(a.verb) + asks + " why=" + why_word(a.why) + " tier=" + num(t.tier) +
         " saved=" + bit(t.saved) + " start=" + num(t.start) + " arrived=" + bit(t.arrived) + " back=" + num(t.back) +
         " returned=" + bit(t.returned) + " left=" + bit(t.left) + " ended=" + ended_word(s.screens) +
         " newest=" + num(s.newest) + " slot=" + num(s.slot) + " held=" + num(s.keep);
}
// The log line for an answer (coop-link.log and, through Lua, UE4SS.log). stages: the list's count.
inline std::string describe(const Answer &a, const Steps &t, uint32_t stages) {
  const std::string head = std::string("sprun ") + verb_word(a.verb) + ": ";
  if (a.why == Why::stuck)
    return head + "stuck: SB refused the reload after the run flags were written; quit to the title without saving";
  if (a.why != Why::none)
    return head + "refused " + why_word(a.why);
  if (a.verb == Verb::list)
    return head + std::to_string(stages) + " stages";
  if (a.verb == Verb::start)
    return head + "saved, SB's entry returned 1: the warp is queued";
  return head + (t.returned ? "EVE is back on the co-op save" : "SB's reload is under way");
}
// One listed stage for the log: "sprun list <n>: <key text> usable=<0|1>".
inline std::string list_line(size_t n, const char *key, bool ok) {
  return "sprun list " + std::to_string(n) + ": " + key + " usable=" + (ok ? "1" : "0");
}

} // namespace coop::sprun
