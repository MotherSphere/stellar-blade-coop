// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). After acts_game.inc (acts_name, acts_read,
// realm_latest_block), notify_game.inc (the gate), pose_game_shared.inc (clock_us, objects) and worker.inc (dir,
// read_file).
// The realm's bodies on the game thread (DESIGN 10.1, 10.5 to 10.9): the one 256-slot table glue/steam.cpp's
// realm_pass writes through realm_table_write. Each frame's body work in bodies_tick: the table copied when new,
// the bodies Lua built (coop-realm-display.txt, read when Lua asks realm display) checked against the object array,
// each root placed D late (smooth.h), the moves replayed (replay.h) with SB's single-node calls, each body hidden or
// shown on change (rules.h), the audible set and the realm body set handed to the notify gate (notify_game.inc).
// Under its own SEH latch: the first fault hides every body it can, gives the hook slots back and stops the part for
// the run (one log line); the realm session keeps running. coop off does the same without the log line: Lua's pass
// stops with coop off, so the bodies stay hidden until a map change or the sweep of the next Lua load.
//
// Game facts (Ghidra, build 26123051, each read twice for S6):
// - FUN_1441088f0(component, const FVector *, const FRotator *, bool sweep, FHitResult *hit, uint8 teleport): SB's
//   SetWorldLocationAndRotation with an FRotator: with no attach parent (+0xd8) it sets the relative place through
//   FUN_144105a60, else it turns the rotator into a quat for FUN_1441089a0, the FQuat form (online/partner/
//   play_game.inc calls it too). K2_SetWorldLocationAndRotation's exec 0x14490a790 goes to that FQuat form through
//   0x144110c30, not here. No sweep, no hit; teleport 1 on a snap (ETeleportType TeleportPhysics).
// - USkeletalMeshComponent.PlayAnimation exec 0x14491fd00 calls FUN_14411b6b0(component, UAnimationAsset *, bool
//   looping): single-node mode (FUN_14411b630(component, 1)), the asset set, then on the single-node instance
//   (component +0x890) playing on and its looping.
// - USkeletalMeshComponent.SetPosition exec 0x14491f8a0 calls FUN_14411b860(component, float seconds, bool
//   fire_notifies) on the instance at component +0x890.
// - UAnimSingleNodeInstance.SetBlendSpaceInput exec 0x1446e14b0: the instance's proxy at +0x2a0 (made through vtable
//   +0x308 when null), the input FVector at proxy +0x7f8; first it waits for the mesh's parallel tasks at +0x1180 and
//   +0xf80 (game/partner/engine.h's kAnimTask, kAnimTask2). The part writes the input only while both are null and the
//   proxy exists, else it tries again next frame.
// - USceneComponent.SetHiddenInGame exec 0x14490b100 calls FUN_14410e1a0(component, bool hidden, uint8 propagation):
//   2 propagates to the attached children (bHiddenInGame, +0x171 bit 2).
// - AActor RootComponent +0x178; UActorComponent owner +0xb0 (SB's notifies read the mesh's owner there, FootStep
//   0x1420194a0); an anim instance's outer +0x20 is its mesh (TriggerSingleAnimNotify 0x143fa1751).
namespace coop::pose {
namespace {
namespace mb = coop::mmo::bodies;
constexpr uint64_t kRealmPlaceRoot = 0x1441088f0;   // SetWorldLocationAndRotation's body.
constexpr uint64_t kRealmPlayAnim = 0x14411b6b0;    // PlayAnimation's body.
constexpr uint64_t kRealmSetPosition = 0x14411b860; // SetPosition's body.
constexpr uint64_t kRealmSetHidden = 0x14410e1a0;   // SetHiddenInGame's body.
constexpr size_t kRealmRoot = 0x178, kRealmOwner = 0xb0, kRealmOuter = 0x20, kRealmInstance = 0x890,
                 kRealmProxy = 0x2a0, kRealmBlendInput = 0x7f8;
constexpr uint8_t kRealmPropagate = 2;
using RealmPlaceRoot = void (*)(uint64_t comp, const float *location, const float *rotator, bool sweep, uint64_t hit,
                                uint8_t teleport);
using RealmPlayAnim = void (*)(uint64_t comp, uint64_t asset, bool looping);
using RealmSetPosition = void (*)(uint64_t comp, float seconds, bool fire_notifies);
using RealmSetHidden = void (*)(uint64_t comp, bool hidden, uint8_t propagation);
constexpr float kRealmTopSpeed = 800;         // IdleRun_BS_Peaceful's Speed axis (its pak data).
constexpr uint32_t kRealmDisplayMax = 1 << 20; // coop-realm-display.txt: 256 bodies and every clip line fit.

mb::Table realm_bodies_table;
// The worker's hand-over: the display Lua last asked for (under realm_bodies_m), her view bits, the status counters.
std::mutex realm_bodies_m;
mb::Display realm_display_next;
bool realm_display_ready = false; // Under realm_bodies_m.
std::atomic<uint32_t> realm_view_bits{0};
bool realm_bodies_done = false; // The game thread's: coop off or the fault cleaned up, bodies_tick no more.
std::atomic<uint32_t> realm_count_drawn{0}, realm_count_full{0}, realm_count_simple{0}, realm_count_plays{0}, realm_count_skipped{0}, realm_count_late{0}, realm_count_gaps{0}, realm_count_slots{0},
    realm_count_refused{0};
std::array<std::atomic<uint16_t>, mb::Replay::kNeed> realm_need_ids{};
std::atomic<uint32_t> realm_need_count{0};
bool realm_bodies_said = false, realm_hook_said = false; // The worker's: the fault and refusal lines said.

// The game thread's own.
struct RealmBody {
  bool listed = false, ok = false; // In the display; its objects passed the first checks.
  uint32_t who = 0;
  uint64_t actor = 0, mesh = 0, anim = 0;
  int32_t actor_index = 0, actor_serial = 0, mesh_index = 0, mesh_serial = 0;
  bool hidden_now = true, placed = false, on_loco = true;
  mb::Sampled drawn;
  float speed_set = -1;
  uint64_t clip_end_us = 0; // A clip that neither loops nor holds: back to locomotion then.
};
std::array<RealmBody, mb::kSlots> realm_bodies;
mb::Slots realm_slots;
uint32_t realm_slots_seq = 0;
std::array<uint32_t, mb::kSlots> realm_slot_who{};
std::array<mb::Samples, mb::kSlots> realm_samples;
std::array<uint64_t, 4096> realm_clip_object{};
std::array<int32_t, 4096> realm_clip_index{}, realm_clip_serial{};
mb::Replay realm_replay;
mb::View realm_view;
uint16_t realm_jump_clip = 0, realm_double_clip = 0; // Ids 1 and 2 on a single-node body.


// The object still the one first seen: alive at its index with its serial.
bool realm_still(uint64_t object, int32_t index, int32_t serial) {
  int32_t i = 0, s = 0;
  return pilot::live(acts_read, objects, object, &i, &s) && i == index && s == serial;
}
// A clip id's object name: the locomotion blend space for 0, else its row of clips_table.h.
const char *realm_clip_name(uint16_t id) {
  if (id == 0)
    return "IdleRun_BS_Peaceful";
  for (const mb::ClipRow &c : mb::kClips)
    if (c.id == id)
      return c.name;
  return nullptr;
}
bool realm_named(uint64_t object, const char *want) {
  char text[256];
  size_t len = 0;
  return want && acts_name(at<int32_t>(object + kObjectFName), at<int32_t>(object + kObjectFName + 4), text,
                           sizeof text, len) &&
         std::string_view(text, len) == want;
}

// A new display: its clips checked by name, its bodies by their objects' ties (the mesh's owner is the actor, the
// anim instance's outer is the mesh and the mesh's instance), each kept with its index and serial.
__declspec(noinline) void realm_take(const mb::Display &d) {
  realm_clip_object.fill(0);
  for (const mb::DisplayClip &c : d.clips) {
    int32_t i = 0, s = 0;
    if (pilot::live(acts_read, objects, c.object, &i, &s) && realm_named(c.object, realm_clip_name(c.id)))
      realm_clip_object[c.id] = c.object, realm_clip_index[c.id] = i, realm_clip_serial[c.id] = s;
    else
      ++realm_count_refused;
  }
  for (uint16_t id = 0; id < 4096; ++id)
    realm_replay.resolve(id, realm_clip_object[id] != 0);
  std::array<bool, mb::kSlots> listed{};
  for (const mb::DisplayBody &b : d.bodies) {
    listed[b.slot] = true;
    RealmBody &rb = realm_bodies[b.slot];
    if (rb.listed && rb.actor == b.actor && rb.mesh == b.mesh && rb.who == b.who)
      continue; // The same body: its state stays.
    rb = RealmBody();
    rb.listed = true, rb.who = b.who, rb.actor = b.actor, rb.mesh = b.mesh, rb.anim = b.anim;
    int32_t ai = 0, as = 0;
    rb.ok = pilot::live(acts_read, objects, b.actor, &rb.actor_index, &rb.actor_serial) &&
            pilot::live(acts_read, objects, b.mesh, &rb.mesh_index, &rb.mesh_serial) &&
            pilot::live(acts_read, objects, b.anim, &ai, &as) && at<uint64_t>(b.mesh + kRealmOwner) == b.actor &&
            at<uint64_t>(b.anim + kRealmOuter) == b.mesh && at<uint64_t>(b.mesh + kRealmInstance) == b.anim &&
            game::plausible(at<uint64_t>(b.actor + kRealmRoot));
    if (!rb.ok)
      ++realm_count_refused;
  }
  for (size_t s = 0; s < mb::kSlots; ++s)
    if (!listed[s])
      realm_bodies[s] = RealmBody(); // Freed by Lua: never written again.
}

void realm_show(RealmBody &b, bool hidden) {
  game_function<RealmSetHidden>(kRealmSetHidden)(at<uint64_t>(b.actor + kRealmRoot), hidden, kRealmPropagate);
  b.hidden_now = hidden;
}
void realm_locomotion(RealmBody &b) {
  const uint64_t loco = realm_clip_object[0];
  if (loco && realm_still(loco, realm_clip_index[0], realm_clip_serial[0])) {
    game_function<RealmPlayAnim>(kRealmPlayAnim)(b.mesh, loco, true);
    b.on_loco = true, b.speed_set = -1, b.clip_end_us = 0;
  }
}
// The locomotion blend space's Speed, only while the mesh runs no parallel task and its instance has a proxy.
void realm_speed(RealmBody &b, const mb::BodySlot &s) {
  const float speed = std::min(kRealmTopSpeed, std::sqrt(float(s.vx) * s.vx + float(s.vy) * s.vy));
  if (std::fabs(speed - b.speed_set) < 5)
    return;
  const uint64_t instance = at<uint64_t>(b.mesh + kRealmInstance);
  if (instance != b.anim || at<uint64_t>(b.mesh + kAnimTask) || at<uint64_t>(b.mesh + kAnimTask2))
    return;
  const uint64_t proxy = at<uint64_t>(instance + kRealmProxy);
  if (!game::plausible(proxy))
    return;
  const float input[3] = {speed, 0, 0};
  std::memcpy(reinterpret_cast<void *>(proxy + kRealmBlendInput), input, sizeof input);
  b.speed_set = speed;
}
void realm_play(RealmBody &b, const mb::Play &p, uint64_t now) {
  uint16_t id = p.action;
  if (id == 0) {
    realm_locomotion(b);
    return;
  }
  if (id == 1 || id == 2) // A single-node body plays SB's jump clips (the realm AnimBP takes JumpKind in S7).
    id = id == 1 ? realm_jump_clip : realm_double_clip;
  const uint64_t clip = id ? realm_clip_object[id] : 0;
  if (!clip || !realm_still(clip, realm_clip_index[id], realm_clip_serial[id])) {
    realm_replay.ask(id);
    return;
  }
  const bool loop = p.arg & coop::mmo::acts::kArgLoop, hold = p.arg & coop::mmo::acts::kArgHold;
  game_function<RealmPlayAnim>(kRealmPlayAnim)(b.mesh, clip, loop);
  if (p.start_ms)
    game_function<RealmSetPosition>(kRealmSetPosition)(b.mesh, float(p.start_ms) / 1000.f, false);
  const uint32_t len = mb::clip_len(id);
  b.on_loco = false;
  b.clip_end_us = loop || hold || !len ? 0 : now + uint64_t(len > p.start_ms ? len - p.start_ms : 0) * 1000;
}

__declspec(noinline) void realm_bodies_frame() {
  const uint64_t now = clock_us();
  if (realm_bodies_m.try_lock()) {
    if (realm_display_ready) {
      realm_display_ready = false;
      realm_take(realm_display_next);
    }
    realm_bodies_m.unlock();
  }
  if (!realm_bodies_table.seq.load(std::memory_order_relaxed))
    return; // No realm slot was ever written: nothing to draw.
  if (!realm_jump_clip)
    realm_jump_clip = mb::clip_id("Proto_Jump_Start"), realm_double_clip = mb::clip_id("Proto_Jump_Double");
  const uint32_t d_us = mb::draw_delay_us(0); // S4 brings the measured jitter.
  if (mb::copy_if_new(realm_bodies_table, realm_slots_seq, realm_slots)) {
    uint32_t slots = 0;
    for (size_t i = 0; i < mb::kSlots; ++i) {
      const mb::BodySlot &s = realm_slots[i];
      if (s.who != realm_slot_who[i]) { // Another player has the slot: no old move or place carries over.
        realm_slot_who[i] = s.who;
        realm_replay.drop(uint8_t(i));
        realm_samples[i].clear();
      }
      if (!s.tier)
        continue;
      ++slots;
      mb::Sample sample;
      sample.stamp_us = s.stamp_us, sample.x = s.x, sample.y = s.y, sample.z = s.z, sample.yaw = s.yaw;
      sample.vx = s.vx, sample.vy = s.vy, sample.vz = s.vz;
      realm_samples[i].push(sample);
      realm_replay.on_record(uint8_t(i), s.act, s.act_arrival_us, s.act_age, s.half_rtt_ms, now, d_us);
    }
    realm_count_slots = slots;
  }
  const uint32_t bits = realm_view_bits.load(std::memory_order_relaxed);
  realm_view.photo = bits & 1, realm_view.solo = bits & 2, realm_view.inside = bits & 4;
  realm_view.cutscene = theater_was.plays;
  if (coop::mmo::acts::LatestValue her; coop::mmo::acts::read(realm_latest_block, her)) // Her place as the listener.
    realm_view.cam[0] = float(her.x), realm_view.cam[1] = float(her.y), realm_view.cam[2] = float(her.z);

  std::array<mb::Body, mb::kGateBodies> listed{};
  size_t n = 0;
  uint32_t full = 0, simple = 0;
  for (size_t i = 0; i < mb::kSlots; ++i) {
    RealmBody &b = realm_bodies[i];
    if (!b.ok)
      continue;
    if (!realm_still(b.actor, b.actor_index, b.actor_serial) || !realm_still(b.mesh, b.mesh_index, b.mesh_serial)) {
      b = RealmBody(); // Gone under us (a map change): never written again.
      continue;
    }
    const mb::BodySlot &s = realm_slots[i];
    const bool hide = !s.tier || s.who != b.who || mb::hidden(s, realm_view) || !realm_samples[i].size();
    if (!hide) {
      const mb::Sampled was = b.drawn;
      b.drawn = mb::draw_at(realm_samples[i], b.drawn, now > d_us ? now - d_us : 0);
      if (!b.placed || b.drawn.snap || b.drawn.x != was.x || b.drawn.y != was.y || b.drawn.z != was.z ||
          b.drawn.yaw != was.yaw) {
        const float location[3] = {float(b.drawn.x), float(b.drawn.y), float(b.drawn.z)};
        const float rotator[3] = {0, float(b.drawn.yaw) * 360.f / 65536.f, 0}; // Pitch, yaw, roll.
        game_function<RealmPlaceRoot>(kRealmPlaceRoot)(at<uint64_t>(b.actor + kRealmRoot), location, rotator, false,
                                                     0, uint8_t(!b.placed || b.drawn.snap));
        b.placed = true;
      }
    }
    if (hide != b.hidden_now)
      realm_show(b, hide);
    if (!b.on_loco && b.clip_end_us && now >= b.clip_end_us)
      realm_locomotion(b);
    if (b.on_loco && !hide)
      realm_speed(b, s);
    if (s.tier == 1)
      ++full;
    else if (s.tier == 2)
      ++simple;
    if (n < listed.size()) {
      mb::Body &l = listed[n++];
      l.actor = b.actor, l.slot = uint8_t(i), l.tier = s.tier, l.hidden = hide;
      l.loc[0] = float(b.drawn.x), l.loc[1] = float(b.drawn.y), l.loc[2] = float(b.drawn.z);
    }
  }
  mb::Play plays[mb::Replay::kPerFrame];
  const size_t due = realm_replay.due(now, plays, mb::Replay::kPerFrame);
  for (size_t k = 0; k < due; ++k) {
    RealmBody &b = realm_bodies[plays[k].slot];
    if (b.ok && !b.hidden_now) // A body gone or hidden drops its move.
      realm_play(b, plays[k], now);
  }
  realm_gate_sets(listed.data(), n, realm_view);
  realm_count_drawn = full + simple, realm_count_full = full, realm_count_simple = simple;
  realm_count_plays = realm_replay.plays(), realm_count_skipped = realm_replay.skipped();
  realm_count_late = realm_replay.late_ms(), realm_count_gaps = realm_replay.gaps();
  uint16_t need[mb::Replay::kNeed];
  const size_t needs = realm_replay.need(need, mb::Replay::kNeed);
  for (size_t k = 0; k < needs; ++k)
    realm_need_ids[k].store(need[k], std::memory_order_relaxed);
  realm_need_count.store(uint32_t(needs), std::memory_order_release);
  if (n && !realm_bodies_hooked)
    realm_notify_hook(true);
}
// Each body hidden, after a fault: only the live ones, each in its own try.
void realm_hide_all() {
  for (RealmBody &b : realm_bodies) {
    __try {
      if (b.ok && !b.hidden_now && realm_still(b.actor, b.actor_index, b.actor_serial))
        realm_show(b, true);
    } __except (EXCEPTION_EXECUTE_HANDLER) {
    }
  }
}
// Each frame on the pinned build until coop off or the latch; then once more to hide every body and give the hook
// slots back.
void bodies_tick() {
  if (blocked && !realm_bodies_faulted) {
    realm_gate_clear();
    realm_hide_all();
  }
  if (blocked || realm_bodies_faulted) {
    if (realm_bodies_hooked)
      realm_notify_hook(false);
    realm_bodies_done = true;
    return;
  }
  __try {
    realm_bodies_frame();
  } __except (fault_filter(GetExceptionInformation(), realm_bodies_fault_code, realm_bodies_fault_rva,
                           realm_bodies_fault_address)) {
    realm_bodies_faulted = true;
  }
  if (realm_bodies_faulted) {
    realm_gate_clear();
    realm_hide_all();
    if (realm_bodies_hooked)
      realm_notify_hook(false);
    realm_bodies_done = true;
  }
}

// ---- The worker's side ----
std::string realm_bodies_ask(const coop::Request &r) {
  if (r.realm == coop::RealmAsk::view) {
    realm_view_bits = r.map_hash;
    return std::string();
  }
  if (r.realm != coop::RealmAsk::display)
    return std::string();
  if (blocked)
    return "realm display refused: coop off";
  bool exists = false;
  const std::string text = read_file(dir + L"coop-realm-display.txt", exists, kRealmDisplayMax + 1);
  mb::Display d;
  if (!exists || text.size() > kRealmDisplayMax || !mb::parse_display(text, d))
    return "realm display " + std::to_string(r.map_hash) + " refused: the file is missing or malformed";
  if (d.gen != r.map_hash)
    return "realm display " + std::to_string(r.map_hash) + " refused: the file holds gen " + std::to_string(d.gen);
  const size_t bodies = d.bodies.size(), clips = d.clips.size();
  {
    std::lock_guard<std::mutex> lock(realm_bodies_m);
    realm_display_next = std::move(d);
    realm_display_ready = true;
  }
  return "realm display " + std::to_string(r.map_hash) + ": " + std::to_string(bodies) + " bodies, " +
         std::to_string(clips) + " clips";
}
// The realm_bodies line, with its fault once.
std::string realm_bodies_status() {
  if (!realm_count_slots && !realm_count_drawn && !realm_hooks_held && !realm_need_count)
    return std::string(); // Nothing drawn, nothing asked: no line.
  char line[400];
  int len = std::snprintf(line, sizeof line,
                          "realm_bodies slots=%u drawn=%u full=%u simple=%u audible=%u plays=%u skipped=%u gate=%u "
                          "refused=%u hooks=%u rb_late=%u rb_gap=%u rb_need=",
                          unsigned(realm_count_slots), unsigned(realm_count_drawn), unsigned(realm_count_full),
                          unsigned(realm_count_simple), unsigned(realm_count_audible), unsigned(realm_count_plays),
                          unsigned(realm_count_skipped), unsigned(realm_gate_swallowed), unsigned(realm_count_refused),
                          unsigned(realm_hooks_held), unsigned(realm_count_late), unsigned(realm_count_gaps));
  std::string out(line, size_t(std::max(len, 0)));
  const uint32_t needs = std::min<uint32_t>(realm_need_count.load(std::memory_order_acquire), mb::Replay::kNeed);
  for (uint32_t k = 0; k < needs; ++k)
    out += (k ? "," : "") + std::to_string(realm_need_ids[k].load(std::memory_order_relaxed));
  if (!needs)
    out += "-";
  return out;
}
// The bodies' log lines, each once: the fault, a hook slot that held another value.
void realm_bodies_lines(std::vector<std::string> &out) {
  char line[200];
  if (realm_bodies_faulted && !realm_bodies_said) {
    realm_bodies_said = true;
    std::snprintf(line, sizeof line,
                  "realm bodies off until the game restarts: fault 0x%llx at DLL offset 0x%llx, address 0x%llx",
                  static_cast<unsigned long long>(realm_bodies_fault_code.load()),
                  static_cast<unsigned long long>(realm_bodies_fault_rva.load()),
                  static_cast<unsigned long long>(realm_bodies_fault_address.load()));
    out.push_back(line);
  }
  if (const uint64_t held = realm_notify_refused.load(); held && !realm_hook_said) {
    realm_hook_said = true;
    std::snprintf(line, sizeof line, "realm bodies: a notify slot held %s, left as it is", slot_value(held).c_str());
    out.push_back(line);
  }
}
} // namespace

// ---- The worker's side (glue/tick.h) ----
void realm_table_write(const coop::mmo::bodies::Slots &slots) { coop::mmo::bodies::write(realm_bodies_table, slots); }
uint64_t realm_clock_us() { return clock_us(); }
} // namespace coop::pose
