// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// fight.scaling's copy of fight/tiers/tiers_game.inc's hold, arm and job, without the spawn rows, the kill watch and the
// colours, and with no hold for the zone's type (the SP arena counts too).
// Part of glue/tick.cpp, one translation unit with it (see there).

namespace coop::pose {
namespace {
// ---- Enemy scaling (fight/scaling/scaling.h): the game thread's hold and arm, the job on SB's logic thread ----
// The worker hands Lua's line over under scaling_m; the job takes it with try_lock only. The game thread reads the hold
// each frame (a map load, the net mode, a cutscene, photo mode) and arms the job by the Beat's rule. The job runs once
// per logic turn, pushing itself again from inside SB's drain as the fight's job does: a census every
// fight::kCensusTurns turns (new raises only while nothing holds them). Both threads run under this part's latch: the
// first fault ends Enemy scaling for the run. The raises already made stay on their actors until these leave the map.
// After coop off or scaling off the job ends at its next turn.
// SB's functions, called only from inside the job and as world tiers' job calls them (glue/tick/fight_game_shared.inc):
// ApplyStat 0x141ba9960 (stat, 0, delta, 0, no cause, 0, 0, 0, no notify, ignore NoDamage).
coop::scaling::Scaling scaling_core; // The logic thread's.
coop::scaling::Beat scaling_beat;
char scaling_map_said[200] = {}; // The refused actor map's values, written once before the latch; scaling_pass says them.
std::atomic<bool> scaling_faulted{false}, scaling_on{false};
std::atomic<uint64_t> scaling_fault_code{0}, scaling_fault_rva{0}, scaling_fault_address{0};
std::atomic<uint8_t> scaling_hold{uint8_t(coop::scaling::Hold::load)}; // The game thread's last read.
std::atomic<uint32_t> scaling_epoch{0};                                 // Moved at each map load the game thread sees.
// Lua's line, under scaling_m: the worker's copy, numbered so the job takes each change once.
struct ScalingWant {
  uint32_t seq = 0;
  coop::scaling::Line line{};
};
std::mutex scaling_m;
ScalingWant scaling_want;
std::atomic<size_t> scaling_seen{0}; // The job's counts, for the status line.
std::atomic<uint32_t> scaling_raised{0};
bool scaling_inited = false; // The game thread's: the ring's vtable set.
// The logic thread's.
uint32_t scaling_seq = 0, scaling_epoch_seen = 0, scaling_census_turn = fight::kNever;
std::vector<coop::scaling::Actor> scaling_actors;
std::vector<uint64_t> scaling_las, scaling_fsbs; // Each census actor's logic actor and FSBActor, in that order.

constexpr size_t kScalingActive = 0x26a8; // FSBActor +0x26a8: active (SetActiveActor 0x141a51c60 compares it at 0x141a51c79)

// The logic thread's reads of one logic actor (world tiers' tiers_read). False when the slot holds no logic actor of
// that GUID.
bool scaling_read(uint64_t la, uint32_t guid, coop::scaling::Actor &a, uint64_t &fsb) {
  if (!game::plausible(la) || at<uint64_t>(la) != base + (fight::kActorVtable - game::kImageBase) ||
      at<uint32_t>(la + fight::kGuid) != guid)
    return false;
  fsb = at<uint64_t>(la + fight::kFsb); // Logic actor +0x60: its FSBActor (ApplyStat reads it there, 0x141ba9979).
  if (!game::plausible(fsb))
    return false;
  a = coop::scaling::Actor();
  a.guid = guid;
  a.controlled = at<uint8_t>(la + fight::kControlled) == 1;
  a.pending = at<uint8_t>(la + fight::kPendingDeath) != 0; // Logic actor +0x414 (ApplyStat checks it at 0x141ba99a4).
  a.life = at<int32_t>(fsb + fight::kLife);                // FSBActor +0x2600 (ApplyStat reads it at 0x141ba99b1).
  a.type = at<uint8_t>(fsb + fight::kActorType);           // FSBActor +0x368, ESBActorType (0x141a7e1a8).
  a.active = at<uint8_t>(fsb + kScalingActive) != 0;
  a.player = at<uint8_t>(fsb + fight::kPlayer) != 0;
  return true;
}
// One actor's stats for its raise: FSBActor +0x118 + 4t (SetStat 0x141a68770 stores stat t there, 0x141a6879b).
coop::scaling::Stats scaling_stats(uint64_t fsb) {
  using namespace coop::scaling;
  const auto stat = [&](int t) { return at<float>(fsb + fight::kStatBase + 4 * size_t(t)); };
  Stats s;
  s.max_hp_value = stat(kStatMaxHpValue), s.max_hp_rate = stat(kStatMaxHpRate);
  s.stamina = stat(kStatStamina), s.max_stamina = stat(kStatMaxStamina), s.attack_rate = stat(kStatAttackRate);
  return s;
}
// The census: the logic actor map walked as world tiers' census walks it (at most fight::kMaxCensus slots), each actor
// read, then SB's ApplyStat for each stat of each raise census() makes.
void scaling_census(uint64_t logic, bool rolling) {
  using namespace fight; // kMaxSlots is named fight:: below: game/table.h's coop::pose::kMaxSlots (64) would hide it.
  const uint64_t data = at<uint64_t>(logic + kMapData), heap = at<uint64_t>(logic + kMapBitsHeap);
  const int32_t num = at<int32_t>(logic + kMapNum), bits = at<int32_t>(logic + kMapNumBits);
  const int32_t slots = std::min(num, bits);
  if (num < 0 || bits < 0 || num > fight::kMaxSlots || bits > fight::kMaxSlots || (slots && !game::plausible(data)) ||
      (heap ? !game::plausible(heap) : bits > kInlineBits)) {
    std::snprintf(scaling_map_said, sizeof scaling_map_said,
                  "scaling: actor map refused: logic 0x%llx data 0x%llx num %d bits %d heap 0x%llx",
                  static_cast<unsigned long long>(logic), static_cast<unsigned long long>(data), num, bits,
                  static_cast<unsigned long long>(heap));
    return scaling_beat.latch("map");
  }
  const uint64_t words = heap ? heap : logic + kMapBits;
  scaling_actors.clear(), scaling_las.clear(), scaling_fsbs.clear();
  scaling_actors.reserve(kMaxCensus), scaling_las.reserve(kMaxCensus), scaling_fsbs.reserve(kMaxCensus); // Once.
  for (int32_t w = 0; w * 32 < slots && scaling_actors.size() < kMaxCensus; ++w) {
    const uint32_t word = at<uint32_t>(words + 4 * uint64_t(w));
    for (int32_t b = 0; b < 32 && w * 32 + b < slots && scaling_actors.size() < kMaxCensus; ++b) {
      if (!(word >> b & 1))
        continue;
      const uint64_t element = data + uint64_t(w * 32 + b) * kElement;
      coop::scaling::Actor a;
      uint64_t fsb = 0;
      const uint64_t la = at<uint64_t>(element + 8);
      if (!scaling_read(la, at<uint32_t>(element), a, fsb))
        continue;
      scaling_actors.push_back(a), scaling_las.push_back(la), scaling_fsbs.push_back(fsb);
    }
  }
  const auto index = [](uint32_t guid) {
    for (size_t i = 0; i < scaling_actors.size(); ++i)
      if (scaling_actors[i].guid == guid)
        return i;
    return scaling_actors.size();
  };
  const auto stats = [&](uint32_t guid) {
    const size_t i = index(guid);
    return i < scaling_fsbs.size() ? scaling_stats(scaling_fsbs[i]) : coop::scaling::Stats();
  };
  for (const coop::scaling::Raise &r : scaling_core.census(scaling_actors, rolling, stats)) {
    void *const la = reinterpret_cast<void *>(scaling_las[index(r.guid)]);
    for (const coop::scaling::Raise::Stat &s : r.stats)
      game_function<ApplyStat>(kApplyStat)(la, s.id, 0, s.delta, 0, nullptr, 0, 0, 0, 0, 1);
  }
}
// One run of the job on SB's logic thread.
__declspec(noinline) void scaling_simulate_body(fight::Job &job) {
  const uint64_t block = base + (game::kGlobalsBlock - game::kImageBase);
  const uint64_t net = at<uint64_t>(block + fight::kNetAt), logic = at<uint64_t>(block + fight::kLogicAt);
  if (scaling_beat.stale(job)) // First: a stale job never latches the run.
    return;
  if (!game::plausible(logic))
    return scaling_beat.latch("nologic");
  const uint32_t turn = at<uint32_t>(logic + fight::kTurn);
  if (!scaling_beat.fresh(job, turn))
    return;
  // Off, coop off or latched: no push, so the job ends. A net mode other than 0: no call; the arm comes back at 0.
  if (!scaling_on || blocked || scaling_beat.latched() || !game::plausible(net) ||
      at<int32_t>(net + fight::kNetMode) != 0)
    return;
  scaling_beat.worked(job, turn, clock_us() / 1000);
  if (scaling_m.try_lock()) {
    if (scaling_want.seq != scaling_seq) {
      scaling_seq = scaling_want.seq;
      if (!scaling_want.line.set || !scaling_core.set(scaling_want.line))
        scaling_core.off();
    }
    scaling_m.unlock();
  }
  if (const uint32_t e = scaling_epoch; e != scaling_epoch_seen) { // A map load since the last turn.
    scaling_epoch_seen = e;
    scaling_core.clear();
    scaling_census_turn = fight::kNever;
  }
  if (scaling_census_turn == fight::kNever || turn < scaling_census_turn ||
      turn - scaling_census_turn >= fight::kCensusTurns) {
    scaling_census_turn = turn;
    scaling_census(logic, scaling_hold == uint8_t(coop::scaling::Hold::none));
    scaling_seen = scaling_core.seen(), scaling_raised = scaling_core.raised();
  }
  if (!scaling_beat.latched())
    game_function<SendJob>(kSendJob)(nullptr, &job, 0); // Pushed from inside a drain: it lands on turn + 1.
}
// Slot 1, which SB's drain calls with the job on its logic thread. The first fault ends Enemy scaling for the run.
void scaling_job_simulate(void *self) {
  __try {
    scaling_simulate_body(*static_cast<fight::Job *>(self));
  } __except (fault_filter(GetExceptionInformation(), scaling_fault_code, scaling_fault_rva, scaling_fault_address)) {
    scaling_beat.latch("fault");
    scaling_faulted = true;
  }
}
const JobVtable kScalingJobVtable = {fight::job_release, scaling_job_simulate, fight::job_nothing};

// A plain read for game/types.h's photo_mode and world_paused: a fault is the latch's.
bool scaling_plain(uint64_t from, void *out, size_t n) {
  std::memcpy(out, reinterpret_cast<const void *>(from), n);
  return true;
}
// The game thread's frame: the map load (also while off, so a map changed meanwhile forgets the actors seen), then
// while on the rest of the hold and the arm.
__declspec(noinline) void scaling_frame(bool on) {
  using coop::scaling::Hold;
  const uint64_t block = base + (game::kGlobalsBlock - game::kImageBase);
  const uint64_t net = at<uint64_t>(block + fight::kNetAt), logic = at<uint64_t>(block + fight::kLogicAt),
                 world = at<uint64_t>(block + fight::kWorldAt);
  const uintptr_t client = at<uintptr_t>(base + (travel::kClientAt - game::kImageBase));
  const uintptr_t tables = at<uintptr_t>(base + (travel::kTablesAt - game::kImageBase));
  const bool made = game::plausible(client) && game::plausible(tables) && game::plausible(world) &&
                    game::plausible(logic) && game::plausible(net);
  const bool load = !made || at<int32_t>(client + travel::kFlow) != travel::kInGame ||
                    at<int32_t>(client + travel::kPhase) != travel::kPlaying;
  if (load && scaling_hold != uint8_t(Hold::load))
    ++scaling_epoch;
  if (load || !on) {
    scaling_hold = uint8_t(load ? Hold::load : Hold::none);
    scaling_beat.arm(false, 0, false, 0, 0); // Forget the last arm: the next on arms at once.
    return;
  }
  const int32_t mode = at<int32_t>(net + fight::kNetMode);
  scaling_hold = uint8_t(mode != 0                                      ? Hold::net
                         : theater_was.plays || theater_faulted          ? Hold::theater
                         : fight::photo_mode(base, scaling_plain)        ? Hold::photo
                                                                         : Hold::none);
  const bool go = mode == 0;
  const uint32_t turn = go ? at<uint32_t>(logic + fight::kTurn) : 0;
  const uint64_t task = go ? at<uint64_t>(logic + fight::kTask) : 0;
  const bool paused = go && fight::world_paused(base, scaling_plain);
  if (fight::Job *j = scaling_beat.arm(go, turn, paused, task, clock_us() / 1000))
    game_function<SendJob>(kSendJob)(nullptr, j, 0);
}
// Each frame on the pinned build before coop off until the latch.
void scaling_tick() {
  if (!std::exchange(scaling_inited, true))
    scaling_beat.init(&kScalingJobVtable);
  __try {
    scaling_frame(scaling_on);
  } __except (fault_filter(GetExceptionInformation(), scaling_fault_code, scaling_fault_rva, scaling_fault_address)) {
    scaling_beat.latch("fault");
    scaling_faulted = true;
  }
}
} // namespace
} // namespace coop::pose
