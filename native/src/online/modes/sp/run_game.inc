// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there).

namespace coop::pose {
namespace {
// ---- coop sp start and coop sp back (online/modes/sp/run.h), the game thread's reads and SB's calls ----
// The worker hands over a request with its number. While no start waits for its save, each frame takes the newest
// request with try_lock only and runs its step in that frame, out of line under this part's own latch. A start that
// passed its guards saves first: the next frames wait for the write without taking another request. Then they make
// the start. Only then do they answer. Once a request was taken, each frame also steps the trip (the arrival, the game
// leaving the run, the way back) and every sprun::kSnapMs makes the status line's plain reads. Every game read and SB
// call goes into locals first; sprun_view_m is taken only to copy them (no game read under it, so a fault never leaves
// it held). The first fault ends the part for the run. After coop off the tick is not called: no reload comes from
// here.
// SB's functions, each called as SB's own code calls it (addresses in run.h and game/sbo.h): the Boss Challenge entry
// 0x141ce4150 (RCX the client, RDX and R8 pointers into this frame, R9B the difficulty), the full save 0x141ce8050,
// the type-5 test 0x141cf7630, the zone row 0x141d01910, the difficulty of an alias 0x141cf41e0 (FName by value) and
// the in-game reload 0x141cf2610.
using SprunStart = uint8_t (*)(void *client, const uint64_t *key, const uint8_t *preset, uint8_t difficulty);
using SprunSave = void (*)(void *client, uint8_t keep, uint8_t notice, FStringArg *a, FStringArg *b, int32_t zero);
using SprunIsType5 = uint8_t (*)(void *client);
using SprunZoneRowOf = uint8_t *(*)(const uint64_t *zone);
using SprunDifficultyOf = uint8_t (*)(uint64_t alias);
using SprunReload = uint8_t (*)(void *client, uint64_t, uint64_t, uint8_t difficulty, uint8_t, uint8_t);
std::atomic<bool> sprun_faulted{false};
std::atomic<uint64_t> sprun_fault_code{0}, sprun_fault_rva{0}, sprun_fault_address{0};
std::mutex sprun_m;    // The worker's request.
sprun::Ask sprun_ask;  // Under sprun_m.
std::atomic<uint64_t> sprun_done{0}; // The answer to the last request handled (sprun::pack).
std::mutex sprun_view_m; // The status line's values: copies only.
sprun::Snap sprun_snap;  // Under sprun_view_m.
sprun::Steps sprun_steps; // Under sprun_view_m.
// The last list's key texts, written by the game thread before the list's answer word. The worker reads them only
// after that word changed. Only the worker hands over the next request, so no list writes them while it reads.
struct SprunListed {
  char key[64] = {};
  bool ok = false;
};
SprunListed sprun_listed[sprun::kMaxStages];
std::atomic<uint32_t> sprun_listed_count{0}, sprun_listed_total{0};
// Set while SB's entry or the way back's writes and reload run: a fault then may leave the run flags half written.
std::atomic<bool> sprun_writing{false};
// The game thread's own.
sprun::Ask sprun_work;   // The request taken last.
sprun::Steps sprun_mine; // Copied to sprun_steps after each change.
sprun::Trip sprun_trip = sprun::Trip::idle;
bool sprun_saw_travel = false;
int32_t sprun_slot_at_start = -1;
uint8_t sprun_d = 0;                 // D read before the start, for the reload.
uint64_t sprun_manager_at = 0, sprun_last_save = 0, sprun_snap_next = 0;
sbo::SaveWait sprun_save_wait;
sbo::ReloadWatch sprun_watch;

uintptr_t sprun_global(uint64_t where) { return at<uintptr_t>(base + (where - game::kImageBase)); }
uint32_t sprun_none_index() { return at<uint32_t>(base + (sprun::kNoneIndex - game::kImageBase)); }
// A plain read for run.h's walks and pilot::fname: a fault is the latch's.
bool sprun_read(uint64_t from, void *out, size_t n) {
  std::memcpy(out, reinterpret_cast<const void *>(from), n);
  return true;
}
// An FName's text from SB's pool (game/pilot.h's fname, no engine call).
bool sprun_text(uint64_t name, char *out, size_t cap) {
  size_t n = 0;
  return pilot::fname(sprun_read, base + (pilot::kNamePool - game::kImageBase), uint32_t(name), uint32_t(name >> 32),
                      out, cap, n);
}
// online.modes.sp's copy of online/lobby/sbo_game.inc's sbo_manager: SB's save manager as 0x141ce8050 reaches it, or 0
// when a pointer on the way is implausible. Read only.
uintptr_t sprun_manager() {
  const uintptr_t world = sprun_global(sbo::kWorldContext);
  const uintptr_t instance = game::plausible(world) ? at<uintptr_t>(world + sbo::kGameInstance) : 0;
  const uintptr_t manager = game::plausible(instance) ? at<uintptr_t>(instance + sbo::kSaveManager) : 0;
  return game::plausible(manager) ? manager : 0;
}
// Our EVE's actor in the world's actor map (world +0xc8), found as SB's save 0x141ce8050 finds her (0x141ce80ee), or 0.
uintptr_t sprun_eve(uintptr_t client) {
  const uintptr_t world = sprun_global(travel::kWorldAt);
  if (!game::plausible(world))
    return 0;
  const uintptr_t actors = at<uintptr_t>(world + travel::kActors);
  if (!game::plausible(actors))
    return 0;
  const uintptr_t eve = reinterpret_cast<uintptr_t>(game_function<FindFsb>(kFindFsb)(
      reinterpret_cast<void *>(actors), at<int32_t>(client + slot::kPlayerGuid)));
  return game::plausible(eve) ? eve : 0;
}
// The death and result screens in SB's UI manager (client +0x48).
sprun::Screens sprun_screens(uintptr_t client) {
  return sprun::screens(sprun_read, at<uintptr_t>(client + sprun::kUi), base + (sprun::kDeathVtable - game::kImageBase),
                        base + (sprun::kResultsVtable - game::kImageBase));
}
// The guards' reads, in one frame. SB's functions are called only once the client, the world and the tables are
// made: their getters allocate while their global is null.
sprun::Reads sprun_reads(uintptr_t client, bool coop_saves) {
  sprun::Reads r;
  r.coop = coop_saves;
  r.ready = game::plausible(client) && game::plausible(sprun_global(travel::kWorldAt)) &&
            game::plausible(sprun_global(travel::kTablesAt));
  r.names = at<uint8_t>(base + (sprun::kNamesReady - game::kImageBase)) != 0;
  r.manager = sprun_manager();
  if (r.manager)
    r.queue = at<uint32_t>(r.manager + sbo::kQueue);     // +0x50: saves queued.
  if (!r.ready)
    return r;
  r.slot = at<int32_t>(client + slot::kEntered);         // +0x54: the entered slot.
  r.newest = sprun::newest_slot(sprun_read, at<uintptr_t>(client + sprun::kSlotList),
                                at<int32_t>(client + slot::kCacheCount)); // +0xa08 list, +0xa10 count.
  r.flow = at<int32_t>(client + travel::kFlow);          // +0xa00: 2 in game.
  r.phase = at<int32_t>(client + travel::kPhase);        // +0xb9c: 0xe playing.
  r.warp = at<uint8_t>(client + travel::kWarp);          // +0xa20: a warp is written.
  r.camp = at<uint8_t>(client + travel::kAsked);         // +0xb60: the death screen's camp request.
  r.reload = at<uint8_t>(client + slot::kReloading);     // +0x2f9c: SB's reload under way.
  r.no_save = at<int32_t>(client + sbo::kNoSave);        // +0x100: 0x141ce8050 saves only on 0.
  r.save_block = at<uint8_t>(client + sprun::kSaveBlock); // +0xa18: SB's deferred save test 0x141cd5e20 needs 0.
  r.run = at<uint8_t>(client + sbo::kBc);                // +0x3688: a run is on.
  r.retry = at<uint8_t>(client + sprun::kRetry);         // +0x36f0: StartLobby's retry.
  r.source = at<uint8_t>(client + sbo::kNoReturnA) | at<uint8_t>(client + sbo::kNoReturnB); // +0x3fc8, +0x2f9f.
  r.type5 = game_function<SprunIsType5>(sbo::kIsType5)(reinterpret_cast<void *>(client)) != 0;
  const uint64_t zone = at<uint64_t>(client + sbo::kZone); // A copy, as 0x141ce8050 passes its local.
  if (const uint8_t *row = game_function<SprunZoneRowOf>(sbo::kCurrentZoneRow)(&zone))
    r.zone_nosave = row[sbo::kZoneType] == 3 || row[sbo::kZoneType] == 6;
  const uintptr_t eve = sprun_eve(client);
  r.logic = eve != 0;
  r.life = eve ? at<int32_t>(eve + fight::kLife) : 0; // +0x2600, as SB reads it at 0x141cd5f93.
  r.theater = theater_was.plays || theater_faulted;     // theater_game.inc's last read, or its fault.
  const uintptr_t photo = sprun_global(fight::kPhotoMode); // Read from its global, never made (its getter allocates).
  r.photo = game::plausible(photo) && at<uint8_t>(photo + fight::kPhotoActive);
  const sprun::Screens s = sprun_screens(client);
  r.death = s.death, r.results = s.results;
  return r;
}
void sprun_publish() {
  std::lock_guard<std::mutex> lock(sprun_view_m);
  sprun_steps = sprun_mine;
}
// The status line's plain reads.
void sprun_read_snap(uintptr_t client) {
  sprun::Snap s;
  s.slot = at<int32_t>(client + slot::kEntered);
  s.newest = sprun::newest_slot(sprun_read, at<uintptr_t>(client + sprun::kSlotList),
                                at<int32_t>(client + slot::kCacheCount));
  s.keep = at<uint8_t>(client + sprun::kKeep);
  s.screens = sprun_screens(client);
  if (sprun_view_m.try_lock()) {
    sprun_snap = s;
    sprun_view_m.unlock();
  }
}
// The stage map's usable stage whose key text is word, read now.
bool sprun_key(uintptr_t client, const char *word, uint64_t &key) {
  sprun::Stage found[sprun::kMaxStages];
  uint32_t seen = 0;
  const size_t n =
      sprun::walk_map(sprun_read, client + sprun::kStageMap, sprun_none_index(), found, sprun::kMaxStages, seen);
  return sprun::pick(found, n, word, sprun_text, key);
}
// coop sp list (sprun list): the stage map's key texts for the log.
__declspec(noinline) sprun::Why sprun_list() {
  const uintptr_t client = sprun_global(travel::kClientAt);
  const sprun::Reads r = sprun_reads(client, sprun_work.coop);
  if (!r.ready)
    return sprun::Why::client;
  if (!r.names)
    return sprun::Why::names;
  sprun::Stage found[sprun::kMaxStages];
  uint32_t seen = 0;
  const size_t n =
      sprun::walk_map(sprun_read, client + sprun::kStageMap, sprun_none_index(), found, sprun::kMaxStages, seen);
  for (size_t i = 0; i < n; ++i) {
    SprunListed &d = sprun_listed[i];
    d.ok = found[i].ok;
    if (!sprun_text(found[i].key, d.key, sizeof d.key))
      std::snprintf(d.key, sizeof d.key, "?%u_%u", unsigned(uint32_t(found[i].key)), unsigned(found[i].key >> 32));
  }
  sprun_listed_total = seen;
  sprun_listed_count = uint32_t(n);
  return sprun::Why::none;
}
// coop sp start's first frame: the trip and the guards, the key, then SB's save with the queue 0 before and 1 after
// (online.modes.sp's copy of online/lobby/sbo_game.inc's E4). Why::none: the save is queued, the start waits for it.
__declspec(noinline) sprun::Why sprun_save() {
  if (const sprun::Why w = sprun::trip_refusal(sprun_trip); w != sprun::Why::none)
    return w;
  const uintptr_t client = sprun_global(travel::kClientAt);
  const sprun::Reads r = sprun_reads(client, sprun_work.coop);
  uint64_t key = 0;
  const bool key_ok = r.ready && r.names && sprun_key(client, sprun_work.stage, key);
  if (const sprun::Why w = sprun::start_guard(r, key_ok); w != sprun::Why::none)
    return w;
  sprun_mine = sprun::Steps{};
  sprun_mine.tier = int32_t(sprun_work.tier);
  sprun_publish();
  sprun_manager_at = r.manager;
  sprun_last_save = at<uint64_t>(r.manager + sbo::kLastSave); // +0x60: the time of SB's last save.
  FStringArg empty_a{}, empty_b{};
  game_function<SprunSave>(sbo::kSave)(reinterpret_cast<void *>(client), 0, 0, &empty_a, &empty_b, 0);
  if (const sbo::Why w = sbo::queued(at<uint32_t>(r.manager + sbo::kQueue)); w != sbo::Why::none)
    return sprun::Why::unsaved;
  sprun_save_wait.start(GetTickCount64());
  sprun_trip = sprun::Trip::saving;
  return sprun::Why::none;
}
// Each frame while the save is written (a partial copy of the lobby's E5): nothing until the queue reads 0 again or
// 30 s passed. Then the time of SB's last save must have moved. The guards and the key must hold again in this frame.
// Then SB's entry runs with preset 0 and D. done: the start's answer is ready in why. shortcut: the lobby's E5 also
// reads the .sav back and compares it with the copy before the save. This copy checks the time alone (R5 3.2, G1 6).
// A failed first save of a game run leaves the time moved (G1 3) and passes here. Copy the read-back when the trip
// gets a file reader of its own.
__declspec(noinline) bool sprun_start(sprun::Why &why) {
  const uintptr_t manager = sprun_manager();
  if (manager != sprun_manager_at) {
    sprun_trip = sprun::Trip::idle;
    return why = sprun::Why::manager, true;
  }
  const sbo::SaveWait::Step step = sprun_save_wait.step(at<uint32_t>(manager + sbo::kQueue), GetTickCount64());
  if (step == sbo::SaveWait::Step::wait)
    return false;
  sprun_trip = sprun::Trip::idle;
  if (step == sbo::SaveWait::Step::timeout)
    return why = sprun::Why::timeout, true;
  if (at<uint64_t>(manager + sbo::kLastSave) == sprun_last_save)
    return why = sprun::Why::unsaved, true;
  sprun_mine.saved = true;
  sprun_publish();
  const uintptr_t client = sprun_global(travel::kClientAt);
  const sprun::Reads r = sprun_reads(client, sprun_work.coop);
  // The key lives in this frame: the entry reads it again after its warp (0x141ce4197 passes RDX on to the find).
  uint64_t key = 0;
  const bool key_ok = r.ready && r.names && sprun_key(client, sprun_work.stage, key);
  if (why = sprun::start_guard(r, key_ok); why != sprun::Why::none)
    return true;
  // D: the story difficulty of the client's alias (+0x8c), read once before the entry, which stores it again.
  const uint8_t d =
      game_function<SprunDifficultyOf>(sbo::kDifficultyOf)(at<uint64_t>(client + sbo::kDifficultyAlias));
  const uint8_t preset = 0; // LastSaveSlot: the arena loadout from the newest save, the slot the guard checked.
  sprun_writing = true;
  const uint8_t al = game_function<SprunStart>(sprun::kStart)(reinterpret_cast<void *>(client), &key, &preset, d);
  sprun_writing = false;
  sprun_mine.start = al;
  if (al == 1) {
    // Skip the first type-5 tick's diary and settings save (0x141cd5aca), as SBO Xion does after its warp.
    *reinterpret_cast<uint8_t *>(client + sbo::kSkipDiary) = 1;
    sprun_trip = sprun::Trip::started;
    sprun_saw_travel = false;
    sprun_slot_at_start = r.slot;
    sprun_d = d;
  }
  sprun_publish();
  return why = al == 1 ? sprun::Why::none : sprun::Why::game, true;
}
// coop sp back: the plan for this trip state, then from a run the nine writes (run.h) and SB's reload, or out of SBO
// Xion the reload alone, in this frame.
__declspec(noinline) sprun::Why sprun_back() {
  const uintptr_t client = sprun_global(travel::kClientAt);
  const sprun::Reads r = sprun_reads(client, sprun_work.coop);
  const sprun::Plan p = sprun::back_plan(r, sprun_trip, sprun_slot_at_start);
  if (p.call == sprun::Call::none)
    return p.why;
  uint8_t d = sprun_d;
  sprun_writing = true;
  if (p.call == sprun::Call::trip) {
    *reinterpret_cast<uint8_t *>(client + sbo::kBc) = 0;           // +0x3688 = 0 (0x141ce46cf).
    *reinterpret_cast<uint8_t *>(client + sprun::kRetry) = 0;      // +0x36f0 = 0 (StartLobby's gate 0x141cca6dd).
    *reinterpret_cast<uint16_t *>(client + sprun::kStep) = 0x0003; // Word +0x3696 = 3 (0x141cdaadd).
    *reinterpret_cast<int32_t *>(client + sprun::kCount) = 0;      // +0xa4 = 0 (0x141cdaaeb).
    if (const uintptr_t registry = sprun_global(travel::kRegistryAt); game::plausible(registry))
      *reinterpret_cast<int32_t *>(registry + sprun::kRegistryCount) = 0; // [0x1470373c8]+0xe4 = 0 (0x141cdaaf6).
    *reinterpret_cast<int32_t *>(client + sprun::kNgCopy) = 0;     // +0x3b90 = 0 (0x141cdaafc).
    *reinterpret_cast<uint8_t *>(client + sprun::kLoadout) = 0;    // +0x3ec1 = 0 (0x141cdab02).
    if (const uintptr_t cache = sprun_global(sprun::kResourceCache); game::plausible(cache))
      *reinterpret_cast<uint8_t *>(cache + sprun::kCacheByte) = 0; // [cache]+0x8c1 = 0 (0x141ab4675).
    if (const uintptr_t photo = sprun_global(fight::kPhotoMode); game::plausible(photo))
      *reinterpret_cast<uint8_t *>(photo + sprun::kPhotoPause) = 0; // [0x147037440]+0x41 = 0 (0x141ab4667).
  } else {
    // Out of SBO Xion: the difficulty read now (+0x8c), so the reload changes none.
    d = game_function<SprunDifficultyOf>(sbo::kDifficultyOf)(at<uint64_t>(client + sbo::kDifficultyAlias));
    sprun_mine = sprun::Steps{};
  }
  // Argument 6 at 1: no 0.5 s countdown before the leave (0x141cf2884).
  const uint8_t al = game_function<SprunReload>(sbo::kReloadSave)(reinterpret_cast<void *>(client), 0, 0, d, 0, 1);
  sprun_writing = false;
  sprun_mine.back = al;
  sprun_publish();
  if (al != 1) {
    sprun_trip = sprun::Trip::idle; // Nothing is waited for. From a run the nine writes stay: the log says so.
    return p.call == sprun::Call::trip ? sprun::Why::stuck : sprun::Why::game;
  }
  sprun_trip = sprun::Trip::back;
  sprun_watch.start(GetTickCount64());
  return sprun::Why::none;
}
// Each frame once a request came: the trip's next state from this frame's reads.
__declspec(noinline) void sprun_step(uintptr_t client) {
  const int32_t flow = at<int32_t>(client + travel::kFlow);
  const int32_t phase = at<int32_t>(client + travel::kPhase);
  sprun::Trip next = sprun_trip;
  if (sprun_trip == sprun::Trip::back) {
    const bool logic = flow == travel::kInGame && phase == travel::kPlaying && sprun_eve(client);
    next = sprun::back_step(
        sprun_watch.step(at<uint8_t>(client + slot::kReloading), flow, phase, logic, GetTickCount64()), flow);
  } else if (sprun_trip == sprun::Trip::started || sprun_trip == sprun::Trip::arrived) {
    // run_step reads logic only while started: no FindFsb call each frame of the run.
    const bool logic = sprun_trip == sprun::Trip::started && phase == travel::kPlaying && sprun_eve(client);
    next = sprun::run_step(sprun_trip, sprun_saw_travel, at<uint8_t>(client + sbo::kBc), flow, phase, logic);
  }
  if (next == sprun_trip)
    return;
  sprun_trip = next;
  sprun_mine.arrived = sprun_mine.arrived || next == sprun::Trip::arrived;
  sprun_mine.returned = next == sprun::Trip::returned;
  sprun_mine.left = next == sprun::Trip::left;
  sprun_publish();
}
// One frame: a fresh request's step, the save's wait, then the trip and the status reads. True when an answer for
// the request taken is ready in why.
__declspec(noinline) bool sprun_frame(bool fresh, sprun::Why &why) {
  bool answered = false;
  if (fresh && sprun_work.verb == sprun::Verb::start) {
    why = sprun_save();
    answered = why != sprun::Why::none;
  } else if (fresh) {
    why = sprun_work.verb == sprun::Verb::list   ? sprun_list()
          : sprun_work.verb == sprun::Verb::back ? sprun_back()
                                                 : sprun::Why::verb; // ask_sprun hands over no other verb.
    answered = true;
  } else if (sprun_trip == sprun::Trip::saving) {
    answered = sprun_start(why);
  }
  const uintptr_t client = sprun_global(travel::kClientAt);
  if (!game::plausible(client))
    return answered;
  sprun_step(client);
  if (const uint64_t now = GetTickCount64(); now >= sprun_snap_next) {
    sprun_snap_next = now + sprun::kSnapMs;
    sprun_read_snap(client);
  }
  return answered;
}
// ---- The SP clerk's choice list (online/modes/sp/xion/clerk.h), the game thread's calls ----
// online.modes.sp's copy of online/modes/nightop/nightop_game.inc's swap_tick for Roxanne's list. The worker hands over
// on or off with its number; the game thread takes it with try_lock only and, once the rows' gate holds (refused after
// lion::kGateTicks shut frames), points the list's entry in SB's select cache at our names or puts the list's own back,
// out of line under the clerk's own latch; reads go through safe_read, the find and the allocation are SB's. Every
// spclerk::kReadMs after the first ask it looks at the entry again (a game rebuild of the cache shows as off). It runs
// from sprun_tick, so not after coop off nor after SP's run's fault: the entry then stays as it is (only Barry's test
// graph, which the clerk alone plays in SBO Xion, shows that list). The first fault ends the clerk's choices for the
// run, as they stand.
struct WinClerkGame : WinShockGame {
  int32_t find(uint64_t map, uint64_t name) {
    int32_t index = -1;
    game_function<MapFind>(spclerk::kMapFind)(reinterpret_cast<const void *>(map), &index, name);
    return index;
  }
};
std::atomic<bool> spclerk_faulted{false};
std::atomic<uint64_t> spclerk_fault_code{0}, spclerk_fault_rva{0}, spclerk_fault_address{0};
std::mutex spclerk_m; // The worker's ask: its number and on or off.
uint32_t spclerk_asked = 0;
bool spclerk_want = false;
// The game thread's word for the worker: asks 32-63, want 24, why 16-23, shape 8-15, waiting 0.
std::atomic<uint64_t> spclerk_word{0};
spclerk::Swap spclerk_swap; // The game thread's own, with the rest below.
uint32_t spclerk_taken = 0, spclerk_waited = 0, spclerk_done = 0;
bool spclerk_pending = false, spclerk_wanted = false;
spclerk::Why spclerk_why = spclerk::Why::none;
uint64_t spclerk_next_read = 0;
void spclerk_publish(spclerk::Shape shape) {
  spclerk_word = uint64_t(spclerk_done) << 32 | uint64_t(spclerk_wanted) << 24 | uint64_t(spclerk_why) << 16 |
                 uint64_t(shape) << 8 | uint64_t(spclerk_pending);
}
// One try at the ask: the gate, then on or off. Out of line for the __try below.
__declspec(noinline) spclerk::Why spclerk_body(bool on, bool &gated, spclerk::Shape &shape) {
  uint32_t mode = 0;
  const lion::Why gate = lion_gate(mode);
  gated = gate == lion::Why::none;
  WinClerkGame g;
  if (!gated) {
    shape = spclerk::shape(g, base, spclerk::kClerk, spclerk_swap);
    return gate == lion::Why::busy ? spclerk::Why::busy : gate == lion::Why::net ? spclerk::Why::net
                                                                                 : spclerk::Why::gate;
  }
  const spclerk::Why why = on ? spclerk::arm(g, base, spclerk::kClerk, spclerk_swap)
                              : (spclerk::disarm(g, base, spclerk::kClerk, spclerk_swap), spclerk::Why::none);
  shape = spclerk::shape(g, base, spclerk::kClerk, spclerk_swap);
  return why;
}
__declspec(noinline) spclerk::Shape spclerk_look() {
  WinClerkGame g;
  return spclerk::shape(g, base, spclerk::kClerk, spclerk_swap);
}
void spclerk_tick() {
  if (spclerk_faulted)
    return;
  bool got = false, want = false;
  uint32_t asked = 0;
  if (spclerk_m.try_lock()) {
    asked = spclerk_asked, want = spclerk_want;
    spclerk_m.unlock();
    got = asked != spclerk_taken;
  }
  if (got)
    spclerk_taken = asked, spclerk_wanted = want, spclerk_pending = true, spclerk_waited = 0;
  spclerk::Shape shape = spclerk::Shape::unread;
  bool looked = false;
  if (spclerk_pending) {
    bool gated = false;
    __try {
      spclerk_why = spclerk_body(spclerk_wanted, gated, shape);
    } __except (fault_filter(GetExceptionInformation(), spclerk_fault_code, spclerk_fault_rva,
                             spclerk_fault_address)) {
      spclerk_faulted = true;
      return;
    }
    looked = true;
    if (gated || ++spclerk_waited >= lion::kGateTicks)
      spclerk_pending = false, spclerk_done = spclerk_taken;
  } else if (const uint64_t now = GetTickCount64(); spclerk_taken && now >= spclerk_next_read) {
    spclerk_next_read = now + spclerk::kReadMs;
    __try {
      shape = spclerk_look();
    } __except (fault_filter(GetExceptionInformation(), spclerk_fault_code, spclerk_fault_rva,
                             spclerk_fault_address)) {
      spclerk_faulted = true;
      return;
    }
    looked = true;
  }
  if (looked)
    spclerk_publish(shape);
}

// Each frame on the pinned build before coop off until the latch, once any request came. A request not taken yet is
// taken only while no start waits for its save. The SP clerk's list first, under its own latch.
void sprun_tick() {
  spclerk_tick();
  bool fresh = false;
  if (sprun_trip != sprun::Trip::saving && sprun_m.try_lock()) {
    if (sprun_ask.asks != sprun_work.asks) {
      sprun_work = sprun_ask;
      fresh = true;
    }
    sprun_m.unlock();
  }
  if (!sprun_work.asks)
    return;
  sprun::Why why = sprun::Why::fault; // What a fault leaves.
  bool answered = false;
  __try {
    answered = sprun_frame(fresh, why);
  } __except (fault_filter(GetExceptionInformation(), sprun_fault_code, sprun_fault_rva, sprun_fault_address)) {
    sprun_faulted = true;
  }
  if (answered || sprun_faulted) {
    sprun::Answer a;
    a.asks = sprun_work.asks, a.verb = sprun_work.verb, a.why = sprun_faulted ? sprun::Why::fault : why;
    sprun_done = sprun::pack(a);
  }
}
} // namespace
} // namespace coop::pose
