// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). After theater_game.inc (theater_was),
// freeze_game_shared.inc (kController), anim_game_shared.inc and fight_worker_shared.inc (swap_slot).
// The realm sender (online/mmo/acts/, DESIGN 6): once a frame while the realm is on or its probe runs, her EVE's custom
// animation slots, jump count, flags and root place go through acts.h's Watch into the latest-state block glue/steam.cpp's
// worker reads (realm_latest); a hook on the show anim key's start slot pushes the shows played on her into a fixed
// ring; once a second her outfit (outfit.h) is read from her logic actor. Under its own SEH latch: the first fault
// ends the sender for the run and gives the hook slot back; coop off gives it back too. While the probe is on, each
// record, each unknown clip name and a line a second go to the log.
//
// Game facts (Ghidra, build 26123051, each read twice for this task):
// - ASBCharacter: custom animation slots at +0x21b8 (data) and +0x21c0 (count), 0x70 bytes a slot (PlayCustomAnim
//   FUN_1420b2d70 at 0x1420b2e56..0x1420b2e67). A slot: +0x18 playing (1 at 0x1420b3121), +0x20 the play's FGuid (16
//   bytes, 0x1420b3633), +0x3c the clip's FName (the clip's UObject +0x18, 0x1420b36bc), +0x54 rate (0x1420b36f4),
//   +0x58 start (0x1420b3703), +0x34 hold (0x1420b36e0), +0x04 time marker (-1.0, 0x146750838, for a loop with a
//   negative count, 0x1420b3840), +0x14 weight (0x1420b3780), +0x30 priority, +0x10 elapsed (0 at play, 0x1420b371f).
// - ASBCharacter bools, each from its property's SetBit function: bBattleState +0x2a38 (0x142692280), bTPSMode
//   +0x1528 (0x142691e80), bSprint +0x10ec (0x142691a50), bGlide +0x1100 (0x142691ab0), bRunningInteractionGraph
//   +0x3493 (0x142692630). IsLockOn (exec 0x14268a8c0, body FUN_1420ba090) tests +0x1386 then the target +0x1438: the
//   sender reads both (the body's later checks and its lock release are left to SB). IsAttachedToLevelSequenceWithout
//   Playable (exec 0x142686f40): int +0xc9c > 0. GetSBSpeedForAnimGraph (exec 0x1426885c0): float FUN_1420d3c00
//   (character), called by the probe only.
// - ACharacter: JumpCurrentCount +0x3e8 (property params 0x14651b770), CharacterMovement +0x330 (0x14651b660). Its
//   MovementMode +0x19c (0x146519ff8): 3 falling (IsFalling, vtable +0x568, 0x1440ab6f0), 4 swimming (vtable +0x578,
//   0x1440ab710); CustomMovementMode +0x19d (the probe logs both).
// - AActor RootComponent +0x178 (0x1464ca8f0); USceneComponent ComponentToWorld at +0x1f0: rotation quaternion
//   +0x1f0, translation +0x200 (K2_GetComponentLocation, exec 0x14490cf80).
// - MeshInfoList +0x1fa8 (TArray, count +0x1fb0; params 0x145d7be90), SBMeshInfo 0x2f0 bytes with MeshComponent
//   +0x28 (struct params 0x146d9b160); USkinnedMeshComponent SkeletalMesh +0x568 (0x14665d7e0).
// - Her logic actor: the singleton at 0x1470373d0 (FUN_141a98b50), its actor manager +0xc8, the actor array +0x28,
//   its count +0x30, the local player's index +0x3c (CreateActor FUN_141aad480 at 0x141aad59f). FSBActor life state
//   +0x2600 (SetLifeState FUN_141a85f10), ESBActorLifeState_Coma 2 (enumerators 0x145e279d0).
// - The ponytail option 0x58: FUN_1422a34f0(unused, 0x58, int32 *out), true when read; it first takes the option
//   manager from FUN_141cb2360, which makes it when the global 0x1470374f8 is null, so the sender calls it only once
//   that global is set.
// - The show anim key's start: vtable slot 0x145cf5e50 holds FUN_1424397b0(updater, index, key). The stage is
//   [updater +0x20]; key byte +0x139 picks the actor: 0 FUN_14242dd60(stage), 1 FUN_14242de10(stage, key int +0x140),
//   any other value none (0x142439d3d..0x142439d8c). Both getters only read (a weak pointer check, the interface's
//   vtable +0x8 call, an SBCharacter IsA). The show is the key's outer (UObject +0x20, as GetOuterObject 0x14482f0a0
//   reads it), its name the outer's FName at +0x18.

namespace coop::pose {
namespace {
namespace acts = coop::mmo::acts;
constexpr size_t kActsSlots = 0x21b8, kActsSlotCount = 0x21c0, kActsSlotBytes = 0x70;
constexpr size_t kSlotMarker = 0x04, kSlotWeightAt = 0x14, kSlotPlayingByte = 0x18, kSlotGuidAt = 0x20,
                 kSlotHold = 0x34, kSlotClip = 0x3c, kSlotRate = 0x54, kSlotStart = 0x58;
constexpr size_t kBattle = 0x2a38, kTps = 0x1528, kSprint = 0x10ec, kGlide = 0x1100, kInteraction = 0x3493,
                 kLockOn = 0x1386, kLockTarget = 0x1438, kSequenceHold = 0xc9c, kJumps = 0x3e8, kMovement = 0x330,
                 kMoveMode = 0x19c, kCustomMode = 0x19d, kRoot = 0x178, kRootQuat = 0x1f0, kRootAt = 0x200,
                 kMeshInfos = 0x1fa8, kMeshInfoCount = 0x1fb0, kMeshInfoBytes = 0x2f0, kMeshInfoComponent = 0x28,
                 kSkeletalMesh = 0x568;
constexpr uint8_t kMoveFalling = 3, kMoveSwimming = 4;
constexpr uint64_t kLogicAt = 0x1470373d0;         // The logic singleton FUN_141a98b50 returns.
constexpr size_t kManagerAt = 0xc8, kActorsAt = 0x28, kActorsCount = 0x30, kLocalAt = 0x3c, kLifeAt = 0x2600;
constexpr int32_t kLifeComa = 2;
constexpr uint64_t kOptionGet = 0x1422a34f0, kOptionManagerAt = 0x1470374f8; // The option read; its manager global.
constexpr uint8_t kPonytailOption = 0x58;
constexpr uint64_t kSpeedBody = 0x1420d3c00;       // GetSBSpeedForAnimGraph's body.
constexpr uint64_t kShowSlot = 0x145cf5e50, kShowStart = 0x1424397b0; // The show anim key's start slot, its value.
constexpr uint64_t kStageMainActor = 0x14242dd60, kStageActorAt = 0x14242de10;
constexpr size_t kUpdaterStage = 0x20, kKeyActorByte = 0x139, kKeyActorIndex = 0x140, kObjectOuter = 0x20,
                 kObjectFName = 0x18;
using ShowStart = uint64_t (*)(void *updater, int32_t index, void *key);
using StageActor = uint64_t (*)(uint64_t stage);
using StageActorAt = uint64_t (*)(uint64_t stage, int32_t index);
using OptionGet = bool (*)(void *unused, uint8_t option, int32_t *out);
using SpeedBody = float (*)(uint64_t character);
// The worker's asks and what it reads back.
std::atomic<bool> realm_want{false}, realm_probe{false}, realm_faulted{false}, realm_hooked{false};
// The worker's: realm on, the mirror slot drawn, the body bench on (online/mmo/bodies/bench.h). realm_want is any.
bool realm_on = false, realm_mirror = false, realm_bench = false;
bool realm_hook_refused = false; // The game thread's: the slot held another value once, no second try this run.
std::atomic<uint64_t> realm_fault_code{0}, realm_fault_rva{0}, realm_fault_address{0};
acts::Latest realm_latest_block;
std::atomic<uint32_t> realm_counts[6] = {}; // acts::Counters in its order, published each frame.
std::atomic<uint32_t> realm_shows_dropped{0};
std::atomic<bool> realm_gun_stance{false}; // realm at's stance, from the worker (ask_realm_game) when it changes.
std::mutex realm_m;
std::vector<std::string> realm_lines; // Under realm_m: probe lines for the worker's log.
std::string realm_outfit_text;        // Under realm_m: outfit.h's status line, empty before the first.
bool realm_fault_said = false;        // The worker's.
// Her actor for the hook (which also runs on SB's logic thread) and the shows it saw on her: a fixed ring, each entry
// taken with a compare-and-swap of its state (0 free, 2 being written, 1 ready), drained on the game thread.
std::atomic<uint64_t> realm_her{0};
uint64_t realm_show_run = 0; // The original, relocated; written before the swap.
struct RealmShow {
  std::atomic<uint32_t> state{0};
  uint32_t index = 0, number = 0;
  uint64_t us = 0;
};
std::array<RealmShow, 64> realm_shows;
std::atomic<uint32_t> realm_show_next{0};

// The game thread's own.
__declspec(noinline) bool acts_name(int32_t index, int32_t number, char *out, size_t cap, size_t &len) {
  const auto read = [](uint64_t a, void *to, size_t n) {
    std::memcpy(to, reinterpret_cast<const void *>(a), n);
    return true;
  };
  return pilot::fname(read, base + (pilot::kNamePool - game::kImageBase), uint32_t(index), uint32_t(number), out, cap,
                      len);
}
acts::Watch realm_watch(acts_name, coop::mmo::bodies::clip_id, coop::mmo::bodies::show_row);
acts::GunShowFilter realm_gun_show(acts_name);
acts::OutfitWatch realm_outfit;
acts::Motion realm_motion;
std::vector<std::string> realm_pending; // Probe lines not handed over yet.
uint64_t realm_next_second = 0, realm_next_life = 0;
bool realm_down = false;
uint32_t realm_outfit_gen = 0;

bool acts_read(uint64_t address, void *out, size_t n) { return safe_read(address, out, n); }
bool acts_live(uint64_t object, int32_t *index, int32_t *serial) {
  return pilot::live(acts_read, objects, object, index, serial);
}
bool acts_is_eve(uint64_t object) {
  uint64_t cls = 0;
  return acts_read(base + (pilot::kCharacterClassAt - game::kImageBase), &cls, sizeof cls) &&
         pilot::is_a(acts_read, object, cls);
}
template <class T> T acts_at(uint64_t a) { return game::plausible(a) ? at<T>(a) : T{}; }
// outfit.h's Mem: plain reads of her logic actor's map (inside the latch), names from the pool.
struct ActsMem {
  bool read(uint64_t a, void *out, size_t n) const {
    if (!game::plausible(a))
      return false;
    std::memcpy(out, reinterpret_cast<const void *>(a), n);
    return true;
  }
  bool name(uint32_t index, uint32_t number, std::string &out) const {
    char text[256];
    size_t len = 0;
    if (!acts_name(int32_t(index), int32_t(number), text, sizeof text, len))
      return false;
    out.assign(text, len);
    return true;
  }
};
// Her FSBActor (the actor manager's local player), 0 when none.
uint64_t acts_logic_actor() {
  const uint64_t logic = acts_at<uint64_t>(base + (kLogicAt - game::kImageBase));
  const uint64_t manager = acts_at<uint64_t>(logic + kManagerAt);
  if (!game::plausible(manager))
    return 0;
  const uint64_t array = at<uint64_t>(manager + kActorsAt);
  const int32_t count = at<int32_t>(manager + kActorsCount), index = at<int32_t>(manager + kLocalAt);
  return index >= 0 && index < count && game::plausible(array) ? acts_at<uint64_t>(array + 8 * uint64_t(index)) : 0;
}
void acts_say(std::string line) {
  if (realm_pending.size() < 256)
    realm_pending.push_back(std::move(line));
}

// ---- The hook: SB's function first, on whatever thread runs it; a show of hers pushed to the ring. ----
__declspec(noinline) void realm_show_read(uint64_t updater, uint64_t key, uint64_t her) {
  const uint64_t stage = at<uint64_t>(updater + kUpdaterStage);
  if (!game::plausible(stage) || !game::plausible(key))
    return;
  const uint8_t which = at<uint8_t>(key + kKeyActorByte);
  const uint64_t actor = which == 0   ? game_function<StageActor>(kStageMainActor)(stage)
                         : which == 1 ? game_function<StageActorAt>(kStageActorAt)(stage, at<int32_t>(key + kKeyActorIndex))
                                      : 0;
  if (!actor || actor != her)
    return;
  const uint64_t show = at<uint64_t>(key + kObjectOuter);
  if (!game::plausible(show))
    return;
  RealmShow &e = realm_shows[realm_show_next.fetch_add(1) % realm_shows.size()];
  uint32_t free_state = 0;
  if (!e.state.compare_exchange_strong(free_state, 2)) {
    ++realm_shows_dropped;
    return;
  }
  e.index = at<uint32_t>(show + kObjectFName), e.number = at<uint32_t>(show + kObjectFName + 4), e.us = clock_us();
  e.state.store(1, std::memory_order_release);
}
uint64_t realm_show_hook(void *updater, int32_t index, void *key) {
  const uint64_t her = realm_her.load(std::memory_order_relaxed);
  if (her && !realm_faulted && (realm_want || realm_probe)) {
    __try {
      realm_show_read(reinterpret_cast<uint64_t>(updater), reinterpret_cast<uint64_t>(key), her);
    } __except (fault_filter(GetExceptionInformation(), realm_fault_code, realm_fault_rva, realm_fault_address)) {
      realm_faulted = true;
    }
  }
  return reinterpret_cast<ShowStart>(realm_show_run)(updater, index, key);
}
// The slot swapped to ours, or back to SB's (only from ours: another value stays, one log line).
void realm_hook(bool on) {
  if (on == realm_hooked)
    return;
  uint64_t held = 0;
  const uint64_t sb = base + (kShowStart - game::kImageBase), ours = reinterpret_cast<uint64_t>(&realm_show_hook);
  realm_show_run = sb;
  if (!swap_slot(kShowSlot, on ? sb : ours, on ? ours : sb, held)) {
    acts_say("realm sender: the show slot's page would not become writable");
    if (!on) // Ours stays in the slot (it calls SB's function, the DLL stays loaded): one line, no retry each frame.
      realm_hooked = false;
    realm_hook_refused = true;
    return;
  }
  if (held != (on ? sb : ours)) {
    char line[160];
    std::snprintf(line, sizeof line, "realm sender: the show slot holds 0x%llx, left as it is",
                  static_cast<unsigned long long>(held));
    acts_say(line);
    if (!on)
      realm_hooked = false;
    realm_hook_refused = realm_hook_refused || on;
    return;
  }
  realm_hooked = on;
}

// ---- One frame ----
__declspec(noinline) void realm_frame() {
  const uint64_t now = clock_us();
  int32_t index = 0, serial = 0;
  const uint64_t her = anim::eve(acts_read, acts_live, acts_is_eve, game_function<Controller>(kController)(), index,
                                 serial);
  realm_her = her;
  for (RealmShow &e : realm_shows) // The shows the hook saw on her, in no order (a few a second).
    if (e.state.load(std::memory_order_acquire) == 1) {
      if (realm_gun_show.drops(realm_gun_stance.load(std::memory_order_relaxed), int32_t(e.index),
                               int32_t(e.number))) { // The gunshot record sends this one.
        e.state.store(0, std::memory_order_release);
        continue;
      }
      char text[256];
      size_t len = 0;
      const uint16_t id =
          acts_name(int32_t(e.index), int32_t(e.number), text, sizeof text, len)
              ? coop::mmo::bodies::show_id(std::string_view(text, len))
              : 0;
      const uint64_t us = e.us;
      e.state.store(0, std::memory_order_release);
      if (id)
        realm_watch.show(us, id, 0);
      else if (realm_probe)
        acts_say("realm act: show " + std::string(text, len) + " not in the table");
    }
  if (!her)
    return;
  acts::FrameIn in;
  in.now_us = now;
  const uint64_t slots = at<uint64_t>(her + kActsSlots);
  const int32_t count = at<int32_t>(her + kActsSlotCount);
  in.count = game::plausible(slots) && count > 0 ? uint8_t(std::min<int32_t>(count, int32_t(acts::kSlotsMax))) : 0;
  for (size_t i = 0; i < in.count; ++i) {
    const uint64_t s = slots + i * kActsSlotBytes;
    acts::Slot &o = in.slots[i];
    std::memcpy(o.guid_a.data(), reinterpret_cast<const void *>(s + kSlotGuidAt), 16);
    o.playing = at<uint8_t>(s + kSlotPlayingByte) != 0;
    o.name_index = at<int32_t>(s + kSlotClip), o.name_number = at<int32_t>(s + kSlotClip + 4);
    o.rate = at<float>(s + kSlotRate), o.start = at<float>(s + kSlotStart), o.marker = at<float>(s + kSlotMarker);
    o.weight = at<float>(s + kSlotWeightAt), o.hold = at<uint8_t>(s + kSlotHold) != 0;
    std::memcpy(o.guid_b.data(), reinterpret_cast<const void *>(s + kSlotGuidAt), 16);
  }
  in.jumps = at<int32_t>(her + kJumps);
  realm_watch.frame(in);

  acts::Flags f;
  f.interaction = at<uint8_t>(her + kInteraction) != 0, f.glide = at<uint8_t>(her + kGlide) != 0;
  f.aim = at<uint8_t>(her + kTps) != 0, f.sprint = at<uint8_t>(her + kSprint) != 0;
  f.lock_on = at<uint8_t>(her + kLockOn) != 0 && at<uint64_t>(her + kLockTarget) != 0;
  const uint64_t movement = at<uint64_t>(her + kMovement);
  const uint8_t mode = acts_at<uint8_t>(movement + kMoveMode);
  f.air = mode == kMoveFalling, f.swim = mode == kMoveSwimming;
  const uint64_t ms = now / 1000;
  if (ms >= realm_next_life) { // Her life state four times a second.
    realm_next_life = ms + 250;
    const uint64_t fsb = acts_logic_actor();
    realm_down = fsb && at<int32_t>(fsb + kLifeAt) == kLifeComa;
  }
  const bool cutscene = at<int32_t>(her + kSequenceHold) > 0 || theater_was.plays;

  acts::LatestValue v;
  const uint64_t root = at<uint64_t>(her + kRoot);
  // No root read: nothing published, the worker keeps the last state (never her at 0, 0, 0).
  if (!game::plausible(root) || !std::isfinite(at<float>(root + kRootAt)) ||
      !std::isfinite(at<float>(root + kRootAt + 4)) || !std::isfinite(at<float>(root + kRootAt + 8)))
    return;
  {
    const float px = at<float>(root + kRootAt), py = at<float>(root + kRootAt + 4), pz = at<float>(root + kRootAt + 8);
    const float qx = at<float>(root + kRootQuat), qy = at<float>(root + kRootQuat + 4),
                qz = at<float>(root + kRootQuat + 8), qw = at<float>(root + kRootQuat + 12);
    // Clamped before the rounding: lround of a huge float is undefined.
    const auto cm = [](float x) { return int32_t(std::lround(std::clamp<double>(x, -1e9, 1e9))); };
    v.x = cm(px), v.y = cm(py), v.z = cm(pz);
    const double yaw = std::atan2(2.0 * (qw * qz + qx * qy), 1.0 - 2.0 * (qy * qy + qz * qz)) * 180.0 / 3.14159265358979;
    v.yaw = uint16_t(int64_t(std::lround((yaw < 0 ? yaw + 360.0 : yaw) * 65536.0 / 360.0)) & 0xffff);
    realm_motion.sample(now, v.x, v.y, v.z);
    v.vx = realm_motion.vx, v.vy = realm_motion.vy, v.vz = realm_motion.vz;
  }
  v.state = acts::state_bits(f, at<uint8_t>(her + kBattle) != 0, cutscene, realm_down);
  v.anim = acts::anim_byte(f);
  v.act = realm_watch.newest(realm_watch.newest_us());
  v.act_seen_us = realm_watch.counters().records ? realm_watch.newest_us() : 0;
  v.at_us = now;
  acts::publish(realm_latest_block, v);
  const acts::Counters c = realm_watch.counters();
  const uint32_t counts[6] = {c.records, c.superseded, c.unknown, c.tears, c.same_frame_pairs, c.shows};
  for (size_t i = 0; i < 6; ++i)
    realm_counts[i].store(counts[i], std::memory_order_relaxed);

  if (realm_probe) { // Each record, each unknown name.
    acts::Seen seen;
    while (realm_watch.take_seen(seen)) {
      char text[256] = "-";
      size_t len = 1;
      if (seen.name_index && !acts_name(seen.name_index, seen.name_number, text, sizeof text, len))
        len = 0;
      char line[400];
      // t: this frame's clock in us, the one bodies_game.inc's realm play line uses (the echo delay measure).
      std::snprintf(line, sizeof line,
                    "realm act: aseq=%u action=%u arg=0x%02x clip=%.*s rate=%g start=%g t=%llu",
                    unsigned(seen.act.aseq), unsigned(seen.act.action), unsigned(seen.act.arg), int(len), text,
                    double(seen.rate), double(seen.start), static_cast<unsigned long long>(now));
      acts_say(line);
    }
    int32_t ui = 0, un = 0;
    while (realm_watch.take_unknown(ui, un)) {
      char text[256];
      size_t len = 0;
      if (acts_name(ui, un, text, sizeof text, len))
        acts_say("realm act: clip " + std::string(text, len) + " not in the table");
    }
  } else {
    acts::Seen seen;
    int32_t ui = 0, un = 0;
    while (realm_watch.take_seen(seen)) {
    }
    while (realm_watch.take_unknown(ui, un)) {
    }
  }

  if (ms < realm_next_second)
    return;
  realm_next_second = ms + 1000;
  // Her outfit once a second: the mesh pointers and the ponytail option, then two reads when the watch asks.
  std::array<uint64_t, 16> meshes{};
  const uint64_t infos = at<uint64_t>(her + kMeshInfos);
  const int32_t infos_count = at<int32_t>(her + kMeshInfoCount);
  for (int32_t i = 0; game::plausible(infos) && i < infos_count && i < 16; ++i) {
    const uint64_t comp = at<uint64_t>(infos + uint64_t(i) * kMeshInfoBytes + kMeshInfoComponent);
    const uint64_t mesh = acts_at<uint64_t>(comp + kSkeletalMesh);
    meshes[size_t(i)] = mesh ? mesh : comp;
  }
  int32_t option = 0;
  if (acts_at<uint64_t>(base + (kOptionManagerAt - game::kImageBase)) &&
      !game_function<OptionGet>(kOptionGet)(nullptr, kPonytailOption, &option))
    option = 0;
  option &= 0xff;
  const uint64_t fsb = acts_logic_actor();
  acts::EquipRead a, b;
  if (fsb && realm_outfit.wants(ms, meshes, option)) {
    ActsMem m;
    acts::walk_equip(m, fsb, a);
    acts::walk_equip(m, fsb, b);
  }
  realm_outfit.tick(ms, meshes, option, a, b);
  if (realm_outfit.gen() != realm_outfit_gen) {
    realm_outfit_gen = realm_outfit.gen();
    const std::string text = realm_outfit.status_line();
    {
      std::lock_guard<std::mutex> lock(realm_m); // Once an outfit: the worker holds it only to copy a line.
      realm_outfit_text = text;
    }
    if (realm_probe)
      acts_say("realm act: " + text);
  }
  if (realm_probe) { // The probe's second line: the counters, the raw modes, the speed, the player flag.
    char line[400];
    std::snprintf(line, sizeof line,
                  "realm probe: records=%u superseded=%u unknown=%u tears=%u pairs=%u shows=%u dropped=%u "
                  "anim=0x%02x state=0x%04x move=%u/%u speed=%.1f player=%u option=%d life_down=%d slots=%d",
                  c.records, c.superseded, c.unknown, c.tears, c.same_frame_pairs, c.shows,
                  unsigned(realm_shows_dropped), unsigned(v.anim), unsigned(v.state), unsigned(mode),
                  unsigned(acts_at<uint8_t>(movement + kCustomMode)),
                  double(game_function<SpeedBody>(kSpeedBody)(her)), fsb ? unsigned(at<uint8_t>(fsb + acts::kPlayerFlag)) : 0u,
                  int(option), int(realm_down), int(count));
    acts_say(line);
  }
}
void realm_hand_over() {
  if (realm_pending.empty() || !realm_m.try_lock())
    return;
  for (std::string &l : realm_pending)
    if (realm_lines.size() < 512)
      realm_lines.push_back(std::move(l));
  realm_m.unlock();
  realm_pending.clear();
}
// Each frame on the pinned build until the latch while the realm is on or its probe runs; after coop off and after
// the latch only to give the hook slot back.
void realm_tick() {
  const bool run = (realm_want || realm_probe) && !blocked && !realm_faulted;
  if (!run) {
    realm_her = 0;
    if (realm_hooked)
      realm_hook(false);
    for (RealmShow &e : realm_shows) { // No stale show for the next run.
      uint32_t ready = 1;
      e.state.compare_exchange_strong(ready, 0);
    }
    realm_hand_over();
    return;
  }
  __try {
    if (!realm_hooked && !realm_hook_refused)
      realm_hook(true);
    realm_frame();
  } __except (fault_filter(GetExceptionInformation(), realm_fault_code, realm_fault_rva, realm_fault_address)) {
    realm_faulted = true;
  }
  if (realm_faulted) {
    realm_her = 0;
    if (realm_hooked)
      realm_hook(false);
  }
  realm_hand_over();
}

// online/mmo/bodies/bodies_game.inc's worker side, defined there: realm display, realm view and the bench's words,
// the realm_bodies line, its log lines (the bench line among them).
std::string realm_bodies_ask(const coop::Request &r);
std::string realm_bodies_status();
void realm_bodies_lines(std::vector<std::string> &out);
} // namespace

// ---- The worker's side (glue/tick.h) ----
bool realm_latest(coop::mmo::acts::LatestValue &out) { return coop::mmo::acts::read(realm_latest_block, out); }

std::string ask_realm_game(const coop::Request &r) {
  switch (r.realm) {
  case coop::RealmAsk::on:
  case coop::RealmAsk::off:
    realm_on = r.realm == coop::RealmAsk::on;
    realm_want = realm_on || realm_mirror || realm_bench;
    return std::string();
  case coop::RealmAsk::mirror: // online/mmo/bodies/feed.h's mirror slot reads realm_latest: the sender runs for it.
    realm_mirror = r.map_hash != coop::kRealmMirrorOff;
    realm_want = realm_on || realm_mirror || realm_bench;
    return blocked && realm_mirror ? "realm mirror refused: coop off" : std::string();
  case coop::RealmAsk::bench: // The bench's slots read realm_latest too: the sender runs for them.
    if (blocked && r.map_hash != coop::kRealmBenchOff)
      return "realm bench refused: coop off";
    realm_bench = r.map_hash != coop::kRealmBenchOff;
    realm_want = realm_on || realm_mirror || realm_bench;
    return realm_bodies_ask(r);
  case coop::RealmAsk::benchset:
  case coop::RealmAsk::display:
  case coop::RealmAsk::view:
    return realm_bodies_ask(r);
  case coop::RealmAsk::at: // glue/realm.h passes realm at on when its gun stance changed.
    realm_gun_stance.store(r.realm_stance, std::memory_order_relaxed);
    return std::string();
  case coop::RealmAsk::probe:
    if (blocked)
      return "realm probe refused: coop off";
    if (realm_faulted)
      return "realm probe refused: the sender faulted";
    realm_probe = r.on;
    return r.on ? "realm probe on" : "realm probe off";
  default:
    return std::string();
  }
}

std::string realm_game_status() {
  std::string out;
  if (realm_probe) {
    char line[200];
    std::snprintf(line, sizeof line, "realm_acts records=%u superseded=%u unknown=%u tears=%u pairs=%u shows=%u",
                  unsigned(realm_counts[0]), unsigned(realm_counts[1]), unsigned(realm_counts[2]),
                  unsigned(realm_counts[3]), unsigned(realm_counts[4]), unsigned(realm_counts[5]));
    out = line;
  }
  {
    std::lock_guard<std::mutex> lock(realm_m);
    if (!realm_outfit_text.empty())
      out += (out.empty() ? "" : "\n") + realm_outfit_text;
  }
  if (const std::string bodies = realm_bodies_status(); !bodies.empty())
    out += (out.empty() ? "" : "\n") + bodies;
  return out;
}

std::vector<std::string> realm_game_lines() {
  std::vector<std::string> out;
  {
    std::lock_guard<std::mutex> lock(realm_m);
    out.swap(realm_lines);
  }
  if (realm_faulted && !realm_fault_said) {
    realm_fault_said = true;
    char line[200];
    std::snprintf(line, sizeof line,
                  "realm sender off until the game restarts: fault 0x%llx at DLL offset 0x%llx, address 0x%llx",
                  static_cast<unsigned long long>(realm_fault_code.load()),
                  static_cast<unsigned long long>(realm_fault_rva.load()),
                  static_cast<unsigned long long>(realm_fault_address.load()));
    out.push_back(line);
  }
  realm_bodies_lines(out);
  return out;
}
} // namespace coop::pose
