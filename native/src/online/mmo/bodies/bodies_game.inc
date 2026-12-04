// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Part of glue/tick.cpp, one translation unit with it (see there). After acts_game.inc (acts_name, acts_read,
// realm_latest_block), notify_game.inc (the gate), pose_game_shared.inc (clock_us, objects) and worker.inc (dir,
// read_file).
// The realm's bodies on the game thread (DESIGN 10.1, 10.5 to 10.9): the one 256-slot table glue/steam.cpp's
// realm_pass writes through realm_table_write. Each frame's body work in bodies_tick: the table copied when new,
// the bodies Lua built (coop-realm-display.txt, read when Lua asks realm display) checked against the object array,
// each root placed D late (smooth.h), the moves replayed (replay.h) with SB's single-node calls or, on a body that runs
// the realm AnimBP (DESIGN 10.3), as dynamic montages through the montage UFunctions with the AnimBP's variables
// written each frame, each body hidden or shown on change (rules.h), the audible set and the realm body set handed to
// the notify gate (notify_game.inc), then the audible bodies' show keys and footsteps (showkeys.h, footstep.h).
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
// Read twice for S7:
// - FUN_142b7a660(UObject *, UFunction *, void *parms): UObject::ProcessEvent, the slot +0x218 of UAnimInstance's
//   vtable 0x145947b70 and of the single-node vtable 0x1463c5090 (it checks the object's pending-kill flag in the
//   object array, FunctionFlags +0xb0 bit 0x400 native, ParmsSize +0xb6, then runs the function's exec on a frame of
//   the parms). AnimInstance.PlaySlotAnimationAsDynamicMontage's exec 0x1446d1550 holds its body inline (it builds the
//   montage, then calls Montage_Play's body FUN_143fa22a0): there is no body to call, so the part calls the
//   UFunction through ProcessEvent. Its parms (FPropertyParams 0x1464db500 to 0x1464db258): Asset +0x0, SlotNodeName
//   (FName) +0x8, BlendInTime +0x10, BlendOutTime +0x14, InPlayRate +0x18, LoopCount (int32) +0x1c,
//   BlendOutTriggerTime +0x20, InTimeToStartMontageAt +0x24, ReturnValue (UAnimMontage *) +0x28. Montage_Stop's
//   (exec 0x1446d0840; FPropertyParams 0x1464dafc8, 0x1464daf98): InBlendOutTime +0x0, Montage +0x8 (null: every
//   montage).
// Read twice for S8c (DESIGN 10.10). The sound, Niagara and trail keys of shows (showkeys.h) start through
// ProcessEvent on the UFunctions Lua names in the display file, their parms read from each function's FFunctionParams
// and FPropertyParams (UE 4.26 layout: StructureSize +0x28, the property array +0x30, their count +0x38; a property's
// offset at +0x24, a bool's byte from its set-bit function, MOV byte [RCX+off],1):
// - GameplayStatics.SpawnSoundAttached (FFunctionParams 0x146e351d0, native pair 0x14655a9a0 to exec 0x144765020,
//   static: the exec reads the parms off the frame and calls FUN_1441ffcc0 without its context, 0x60 bytes): Sound
//   +0x0, AttachToComponent +0x8, AttachPointName +0x10, Location +0x18, Rotation +0x24,
//   LocationType +0x30, bStopWhenAttachedToDestroyed +0x31, VolumeMultiplier +0x34, PitchMultiplier +0x38, StartTime
//   +0x3c, AttenuationSettings +0x40, ConcurrencySettings +0x48, bAutoDestroy +0x50, ReturnValue +0x58.
// - NiagaraFunctionLibrary.SpawnSystemAttached (FFunctionParams 0x146d57f50, native pair 0x1459bf8e0 to exec
//   0x14115d960, static, 0x40 bytes): SystemTemplate +0x0,
//   AttachToComponent +0x8, AttachPointName +0x10, Location +0x18, Rotation +0x24, LocationType +0x30, bAutoDestroy
//   +0x31, bAutoActivate +0x32, PoolingMethod +0x33, bPreCullCheck +0x34, ReturnValue +0x38.
// - GameplayStatics.SpawnEmitterAttached (FFunctionParams 0x146e34ff0, native pair 0x14655a940 to exec 0x14476b5d0,
//   static, 0x48 bytes):
//   EmitterTemplate +0x0, AttachToComponent +0x8, AttachPointName +0x10, Location +0x18, Rotation +0x24, Scale +0x30,
//   LocationType +0x3c, bAutoDestroy +0x3d, PoolingMethod +0x3e, bAutoActivate +0x3f, ReturnValue +0x40.
// - ParticleSystemComponent.BeginTrails (FFunctionParams 0x146e5aca0, native pair 0x146604640 to exec 0x1448bbb30,
//   0x18 bytes): InFirstSocketName +0x0, InSecondSocketName +0x8, InWidthMode +0x10, InWidth +0x14.
//   ParticleSystemComponent.EndTrails (FFunctionParams 0x146e5ad40, native pair 0x146604660 to exec 0x1448bbb10,
//   no parms: it steps the frame's code past its end and jumps to the body with the component). The design's
//   lead 0x146604650 names CreateNamedDynamicMaterialInstance (exec 0x1448bb6d0), not EndTrails.
// - Enums (FEnumParams): EAttachLocation 0x146d4a8a0 KeepRelativeOffset 0; ENCPoolMethod 0x146d2cbb0 None 0;
//   EPSCPoolMethod 0x146d4fb20 None 0; ETrailWidthMode 0x146d4ada0 FromCentre 0, FromFirst 1, FromSecond 2 (the
//   table's width_mode).
// The footstep set and play calls: online/mmo/bodies/footstep.h.
// The body bench (DESIGN 13, online/mmo/bodies/bench.h): while realm bench runs, one line a second through the
// worker's log: the frame times of that second (game/frametime.h, from the spacing of these ticks), bodies_tick's own
// mean and worst time, the bodies drawn, full, simple and heard, the plays started and skipped and the notifies the
// gate looked at in that second. Its sounds off mutes every body (rules.h's View.muted). No held sound is counted: the realm
// hooks no state notify, so nothing sees them. While realm probe runs each play that starts logs its slot, the slot's
// aseq and this clock (the echo delay measure, DESIGN 9).
namespace coop::pose {
namespace {
namespace mb = coop::mmo::bodies;
constexpr uint64_t kRealmPlaceRoot = 0x1441088f0;   // SetWorldLocationAndRotation's body.
constexpr uint64_t kRealmPlayAnim = 0x14411b6b0;    // PlayAnimation's body.
constexpr uint64_t kRealmSetPosition = 0x14411b860; // SetPosition's body.
constexpr uint64_t kRealmSetHidden = 0x14410e1a0;   // SetHiddenInGame's body.
constexpr uint64_t kRealmProcessEvent = 0x142b7a660; // UObject::ProcessEvent (vtable +0x218).
constexpr size_t kRealmRoot = 0x178, kRealmOwner = 0xb0, kRealmOuter = 0x20, kRealmInstance = 0x890,
                 kRealmProxy = 0x2a0, kRealmBlendInput = 0x7f8;
constexpr uint8_t kRealmPropagate = 2;
using RealmPlaceRoot = void (*)(uint64_t comp, const float *location, const float *rotator, bool sweep, uint64_t hit,
                                uint8_t teleport);
using RealmPlayAnim = void (*)(uint64_t comp, uint64_t asset, bool looping);
using RealmSetPosition = void (*)(uint64_t comp, float seconds, bool fire_notifies);
using RealmSetHidden = void (*)(uint64_t comp, bool hidden, uint8_t propagation);
using RealmProcessEvent = void (*)(uint64_t object, uint64_t function, void *parms);
// AnimInstance.PlaySlotAnimationAsDynamicMontage's and Montage_Stop's parms (offsets above).
struct RealmPlaySlotParms {
  uint64_t asset = 0;
  int32_t slot_index = 0, slot_number = 0;
  float blend_in = 0, blend_out = 0, rate = 1;
  int32_t loops = 1;
  float blend_out_trigger = -1.f, start = 0; // -1: the engine's own blend-out time.
  uint64_t montage = 0;
};
static_assert(offsetof(RealmPlaySlotParms, slot_index) == 0x8 && offsetof(RealmPlaySlotParms, blend_in) == 0x10 &&
              offsetof(RealmPlaySlotParms, loops) == 0x1c && offsetof(RealmPlaySlotParms, start) == 0x24 &&
              offsetof(RealmPlaySlotParms, montage) == 0x28 && sizeof(RealmPlaySlotParms) == 0x30);
struct RealmStopParms {
  float blend_out = 0;
  uint64_t montage = 0;
};
static_assert(offsetof(RealmStopParms, montage) == 0x8 && sizeof(RealmStopParms) == 0x10);
// The sounds and effects' parms (offsets above). Each spawn attaches to its parent with KeepRelativeOffset (0), auto
// destroyed, never pooled; a sound stops when its parent goes.
struct RealmSoundParms {
  uint64_t sound = 0, parent = 0;
  int32_t socket_index = 0, socket_number = 0;
  float location[3] = {0, 0, 0}, rotation[3] = {0, 0, 0};
  uint8_t location_type = 0, stop_with_parent = 1;
  float volume = 1, pitch = 1, start = 0;
  uint64_t attenuation = 0, concurrency = 0;
  uint8_t auto_destroy = 1;
  uint64_t component = 0;
};
static_assert(offsetof(RealmSoundParms, socket_index) == 0x10 && offsetof(RealmSoundParms, location) == 0x18 &&
              offsetof(RealmSoundParms, rotation) == 0x24 && offsetof(RealmSoundParms, location_type) == 0x30 &&
              offsetof(RealmSoundParms, stop_with_parent) == 0x31 && offsetof(RealmSoundParms, volume) == 0x34 &&
              offsetof(RealmSoundParms, start) == 0x3c && offsetof(RealmSoundParms, attenuation) == 0x40 &&
              offsetof(RealmSoundParms, auto_destroy) == 0x50 && offsetof(RealmSoundParms, component) == 0x58 &&
              sizeof(RealmSoundParms) == 0x60);
struct RealmSystemParms {
  uint64_t system = 0, parent = 0;
  int32_t socket_index = 0, socket_number = 0;
  float location[3] = {0, 0, 0}, rotation[3] = {0, 0, 0};
  uint8_t location_type = 0, auto_destroy = 1, auto_activate = 1, pooling = 0, pre_cull = 1;
  uint64_t component = 0;
};
static_assert(offsetof(RealmSystemParms, location) == 0x18 && offsetof(RealmSystemParms, rotation) == 0x24 &&
              offsetof(RealmSystemParms, location_type) == 0x30 && offsetof(RealmSystemParms, pooling) == 0x33 &&
              offsetof(RealmSystemParms, pre_cull) == 0x34 && offsetof(RealmSystemParms, component) == 0x38 &&
              sizeof(RealmSystemParms) == 0x40);
struct RealmEmitterParms {
  uint64_t emitter = 0, parent = 0;
  int32_t socket_index = 0, socket_number = 0;
  float location[3] = {0, 0, 0}, rotation[3] = {0, 0, 0}, scale[3] = {1, 1, 1};
  uint8_t location_type = 0, auto_destroy = 1, pooling = 0, auto_activate = 1;
  uint64_t component = 0;
};
static_assert(offsetof(RealmEmitterParms, scale) == 0x30 && offsetof(RealmEmitterParms, location_type) == 0x3c &&
              offsetof(RealmEmitterParms, pooling) == 0x3e && offsetof(RealmEmitterParms, auto_activate) == 0x3f &&
              offsetof(RealmEmitterParms, component) == 0x40 && sizeof(RealmEmitterParms) == 0x48);
struct RealmBeginTrailsParms {
  int32_t first_index = 0, first_number = 0, second_index = 0, second_number = 0;
  uint8_t width_mode = 0;
  float width = 1;
};
static_assert(offsetof(RealmBeginTrailsParms, second_index) == 0x8 &&
              offsetof(RealmBeginTrailsParms, width_mode) == 0x10 && offsetof(RealmBeginTrailsParms, width) == 0x14 &&
              sizeof(RealmBeginTrailsParms) == 0x18);
constexpr uint8_t kRealmTargetWeapon = 0x04; // shows_table.h flags bit 2: the key goes on the weapon.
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
  uint8_t tier = 0;                // The display's: 1 full, 2 simple (DESIGN 10.4: no moves), 0 not drawn yet.
  uint32_t who = 0;
  uint64_t actor = 0, mesh = 0, anim = 0;
  int32_t actor_index = 0, actor_serial = 0, mesh_index = 0, mesh_serial = 0;
  bool hidden_now = true, placed = false, on_loco = true;
  mb::Sampled drawn;
  float speed_set = -1;
  uint64_t clip_end_us = 0; // A clip that neither loops nor holds: back to locomotion then.
  // On the realm AnimBP: its instance's index and serial, the jump pulse and a montage call that waits for the mesh's
  // parallel tasks.
  // single: Lua built it single-node; a body built on the AnimBP whose lines were refused gets neither path (its
  // proxy is not a single-node one): placed and hidden only.
  bool animbp = false, single = true;
  int32_t instance_index = 0, instance_serial = 0;
  mb::JumpPulse jump;
  mb::MontageCall waiting;
  uint16_t waiting_id = 0;
};
// The realm AnimBP's lines of the display (DESIGN 10.3), checked when taken: the montage UFunctions alive and named,
// the slot FNames named DefaultSlot and UpperSlot. ok false: every body stays single-node.
struct RealmAnimBP {
  bool ok = false;
  mb::DisplayVars vars;
  uint64_t play = 0, stop = 0;
  int32_t play_index = 0, play_serial = 0, stop_index = 0, stop_serial = 0;
  mb::DisplaySlot slots[2];
};
RealmAnimBP realm_animbp;
std::array<RealmBody, mb::kSlots> realm_bodies;
mb::Slots realm_slots;
uint32_t realm_slots_seq = 0;
std::array<uint32_t, mb::kSlots> realm_slot_who{};
std::array<uint8_t, mb::kSlots> realm_slot_epoch{}; // The table's act_epoch per slot, as last copied.
std::array<mb::Samples, mb::kSlots> realm_samples;
std::array<uint64_t, 4096> realm_clip_object{};
std::array<int32_t, 4096> realm_clip_index{}, realm_clip_serial{};
mb::Replay realm_replay;
mb::View realm_view;
uint16_t realm_jump_clip = 0, realm_double_clip = 0; // Ids 1 and 2 on a single-node body.
// Sounds and effects (DESIGN 10.10): the keys of shows, the display's assets and sockets as checked (realm_fx), the
// UFunctions and default objects, each body's sword, the trails' components, last frame's audible slots, the footsteps.
struct RealmObject {
  uint64_t object = 0;
  int32_t index = 0, serial = 0;
};
mb::ShowKeys realm_keys;
mb::Display realm_fx; // Only its assets (alive, named as their path) and socks.
std::array<RealmObject, 4096> realm_fx_assets{};
struct RealmFxCalls {
  RealmObject sound, system, emitter, begin, end, gameplay, niagara;
} realm_fx_calls;
std::array<RealmObject, mb::kSlots> realm_weapons{};
std::array<RealmObject, mb::ShowKeys::kTrails> realm_trails{};
mb::Audible realm_heard;
mb::FootCap realm_foot_cap;
std::atomic<uint32_t> realm_count_fx{0}, realm_count_fx_capped{0}, realm_count_fx_missing{0}, realm_count_steps{0},
    realm_count_steps_capped{0};
std::array<std::atomic<uint16_t>, mb::ShowKeys::kNeed> realm_fx_need{};
std::atomic<uint32_t> realm_fx_need_count{0};
uint32_t realm_steps = 0;
// The bench line, the game thread's own except realm_bench_on and realm_bench_sounds (the worker sets them): the
// window's start, the last tick's start, the frame spacings, bodies_tick's time and the cumulative counters as the
// window began. The line waits under realm_bodies_m for the worker.
std::atomic<bool> realm_bench_on{false}, realm_bench_sounds{true};
FrameTimes realm_bench_frames;
uint64_t realm_bench_window_us = 0, realm_bench_last_us = 0, realm_bench_took_us = 0, realm_bench_worst_us = 0;
uint32_t realm_bench_ticks = 0, realm_bench_plays = 0, realm_bench_skipped = 0, realm_bench_gate = 0;
std::string realm_bench_text; // Under realm_bodies_m.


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
bool realm_fname_is(const mb::DisplaySlot &n, const char *want) {
  char text[64];
  size_t len = 0;
  return n.has && acts_name(n.index, n.number, text, sizeof text, len) && std::string_view(text, len) == want;
}
void realm_show(RealmBody &b, bool hidden) {
  game_function<RealmSetHidden>(kRealmSetHidden)(at<uint64_t>(b.actor + kRealmRoot), hidden, kRealmPropagate);
  b.hidden_now = hidden;
}
// An object of the display alive and named want, kept with its index and serial; else none.
RealmObject realm_object(uint64_t object, const char *want) {
  RealmObject o;
  if (object && pilot::live(acts_read, objects, object, &o.index, &o.serial) && realm_named(object, want))
    o.object = object;
  else if (object)
    ++realm_count_refused;
  return o;
}
// The sounds and effects' lines (DESIGN 10.10): each asset alive and named as its path's object, each socket FName
// naming its kShowSockets row, the UFunctions and default objects named, each sword alive on its body's actor.
void realm_take_fx(const mb::Display &d) {
  constexpr size_t kAssets = sizeof(mb::kShowAssets) / sizeof(mb::kShowAssets[0]);
  constexpr size_t kSockets = sizeof(mb::kShowSockets) / sizeof(mb::kShowSockets[0]);
  realm_fx_assets.fill(RealmObject());
  realm_fx.assets.assign(std::min(d.assets.size(), kAssets), 0);
  for (size_t i = 1; i < realm_fx.assets.size(); ++i) {
    const std::string_view path = mb::kShowAssets[i];
    const size_t dot = path.rfind('.');
    if (!d.assets[i] || dot == std::string_view::npos)
      continue;
    const std::string name(path.substr(dot + 1));
    realm_fx_assets[i] = realm_object(d.assets[i], name.c_str());
    realm_fx.assets[i] = realm_fx_assets[i].object;
  }
  realm_fx.socks.assign(std::min(d.socks.size(), kSockets), mb::DisplaySlot());
  for (size_t i = 1; i < realm_fx.socks.size(); ++i)
    if (d.socks[i].has) {
      if (realm_fname_is(d.socks[i], mb::kShowSockets[i]))
        realm_fx.socks[i] = d.socks[i];
      else
        ++realm_count_refused;
    }
  RealmFxCalls &c = realm_fx_calls;
  c.sound = realm_object(d.fx.sound, "SpawnSoundAttached");
  c.system = realm_object(d.fx.system, "SpawnSystemAttached");
  c.emitter = realm_object(d.fx.emitter, "SpawnEmitterAttached");
  c.begin = realm_object(d.fx.begin, "BeginTrails");
  c.end = realm_object(d.fx.end, "EndTrails");
  c.gameplay = realm_object(d.fx.gameplay, "Default__GameplayStatics");
  c.niagara = realm_object(d.fx.niagara, "Default__NiagaraFunctionLibrary");
  realm_weapons.fill(RealmObject());
  for (const mb::DisplayWeapon &w : d.weapons) {
    const RealmBody &b = realm_bodies[w.slot];
    RealmObject o;
    if (b.ok && pilot::live(acts_read, objects, w.component, &o.index, &o.serial) &&
        at<uint64_t>(w.component + kRealmOwner) == b.actor)
      o.object = w.component, realm_weapons[w.slot] = o;
    else
      ++realm_count_refused;
  }
  realm_keys.resolve(realm_fx);
}
__declspec(noinline) void realm_take(const mb::Display &d) {
  RealmAnimBP a;
  a.vars = d.vars, a.play = d.fn_play, a.stop = d.fn_stop, a.slots[0] = d.slots[0], a.slots[1] = d.slots[1];
  a.ok = d.vars.has && pilot::live(acts_read, objects, d.fn_play, &a.play_index, &a.play_serial) &&
         realm_named(d.fn_play, "PlaySlotAnimationAsDynamicMontage") &&
         pilot::live(acts_read, objects, d.fn_stop, &a.stop_index, &a.stop_serial) &&
         realm_named(d.fn_stop, "Montage_Stop") && realm_fname_is(d.slots[0], "DefaultSlot") &&
         realm_fname_is(d.slots[1], "UpperSlot");
  if (d.vars.has && !a.ok)
    ++realm_count_refused;
  realm_animbp = a;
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
    const bool same = rb.listed && rb.actor == b.actor && rb.mesh == b.mesh && rb.who == b.who;
    if (same && rb.anim == b.anim && rb.tier == b.tier) {
      rb.animbp = b.animbp && realm_animbp.ok, rb.single = !b.animbp;
      continue; // The same body: its state stays.
    }
    // A tier switch on the same actor (DESIGN 10.4: no rebuild) keeps the place and the hidden state; the anim
    // instance (SetAnimationMode makes a new one) and its move state start again.
    const RealmBody kept = rb;
    rb = RealmBody();
    if (same && kept.ok)
      rb.hidden_now = kept.hidden_now, rb.placed = kept.placed, rb.drawn = kept.drawn;
    rb.listed = true, rb.tier = b.tier, rb.who = b.who, rb.actor = b.actor, rb.mesh = b.mesh, rb.anim = b.anim;
    rb.animbp = b.animbp && realm_animbp.ok, rb.single = !b.animbp;
    rb.ok = pilot::live(acts_read, objects, b.actor, &rb.actor_index, &rb.actor_serial) &&
            pilot::live(acts_read, objects, b.mesh, &rb.mesh_index, &rb.mesh_serial) &&
            pilot::live(acts_read, objects, b.anim, &rb.instance_index, &rb.instance_serial) &&
            at<uint64_t>(b.mesh + kRealmOwner) == b.actor &&
            at<uint64_t>(b.anim + kRealmOuter) == b.mesh && at<uint64_t>(b.mesh + kRealmInstance) == b.anim &&
            game::plausible(at<uint64_t>(b.actor + kRealmRoot));
    if (!rb.ok) {
      ++realm_count_refused;
      if (same && kept.ok && !kept.hidden_now && realm_still(kept.actor, kept.actor_index, kept.actor_serial))
        realm_show(rb, true); // A body drawn before, refused after its switch: out of sight, never frozen in place.
    }
  }
  for (size_t s = 0; s < mb::kSlots; ++s)
    if (!listed[s]) {
      realm_bodies[s] = RealmBody(); // Freed by Lua: never written again.
      realm_keys.drop(uint8_t(s));
    }
  realm_take_fx(d);
}

void realm_locomotion(RealmBody &b) {
  const uint64_t loco = realm_clip_object[0];
  if (loco && realm_still(loco, realm_clip_index[0], realm_clip_serial[0])) {
    game_function<RealmPlayAnim>(kRealmPlayAnim)(b.mesh, loco, true);
    b.on_loco = true, b.speed_set = -1, b.clip_end_us = 0;
  }
}
// The locomotion blend space's Speed, only while the mesh runs no parallel task and its instance has a proxy. A far
// body's (DESIGN 10.4) is a bucket from its two newest places, written only when the bucket changes.
void realm_speed(RealmBody &b, const mb::BodySlot &s, const mb::Samples &samples) {
  const float speed = s.tier == 2 ? mb::far_speed(samples)
                                  : std::min(kRealmTopSpeed, std::sqrt(float(s.vx) * s.vx + float(s.vy) * s.vy));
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
// The realm AnimBP's instance of b, only while it is the one first seen, still the mesh's and the mesh runs no
// parallel task (the instance's variables and montages are read there).
bool realm_animbp_ready(const RealmBody &b) {
  return realm_still(b.anim, b.instance_index, b.instance_serial) && at<uint64_t>(b.mesh + kRealmInstance) == b.anim &&
         !at<uint64_t>(b.mesh + kAnimTask) && !at<uint64_t>(b.mesh + kAnimTask2);
}
void realm_store_bit(uint64_t anim, const mb::DisplayBit &bit, bool on) {
  uint8_t &byte = *reinterpret_cast<uint8_t *>(anim + bit.offset);
  byte = uint8_t((byte & ~bit.mask) | (on ? bit.mask : 0));
}
// The AnimBP's variables from the body's slot (replay.h's anim_vars), plain stores at the offsets Lua read.
void realm_vars(RealmBody &b, const mb::BodySlot &s, uint64_t now) {
  const mb::DisplayVars &v = realm_animbp.vars;
  const mb::AnimVars a = mb::anim_vars(s.vx, s.vy, s.yaw, s.state, s.anim);
  *reinterpret_cast<float *>(b.anim + v.speed) = a.speed;
  *reinterpret_cast<float *>(b.anim + v.direction) = a.direction;
  *reinterpret_cast<uint8_t *>(b.anim + v.mode) = a.mode;
  *reinterpret_cast<uint8_t *>(b.anim + v.jump_kind) = b.jump.at(now);
  realm_store_bit(b.anim, v.sprint, a.sprint);
  realm_store_bit(b.anim, v.battle, a.battle);
  realm_store_bit(b.anim, v.lock_on, a.lock_on);
  realm_store_bit(b.anim, v.rifle, a.rifle);
}
// A montage call on the AnimBP through ProcessEvent: false while the instance is not ready (it waits a frame).
bool realm_montage(RealmBody &b, const mb::MontageCall &m, uint16_t id, uint64_t now) {
  if (m.kind == mb::MontageCall::jump) {
    b.jump.set(m.jump_kind, now);
    return true;
  }
  if (!realm_animbp_ready(b))
    return false;
  const auto event = game_function<RealmProcessEvent>(kRealmProcessEvent);
  if (m.kind == mb::MontageCall::stop) {
    if (!realm_still(realm_animbp.stop, realm_animbp.stop_index, realm_animbp.stop_serial))
      return true;
    RealmStopParms parms;
    parms.blend_out = m.blend_out;
    event(b.anim, realm_animbp.stop, &parms);
    return true;
  }
  const uint64_t clip = realm_clip_object[id];
  if (!clip || !realm_still(clip, realm_clip_index[id], realm_clip_serial[id])) {
    realm_replay.ask(id);
    return true;
  }
  if (!realm_still(realm_animbp.play, realm_animbp.play_index, realm_animbp.play_serial))
    return true;
  RealmPlaySlotParms parms;
  parms.asset = clip;
  parms.slot_index = realm_animbp.slots[m.slot].index, parms.slot_number = realm_animbp.slots[m.slot].number;
  parms.blend_in = m.blend_in, parms.blend_out = m.blend_out, parms.rate = m.rate, parms.loops = m.loops;
  parms.start = m.start_s;
  event(b.anim, realm_animbp.play, &parms);
  return true;
}
void realm_play(RealmBody &b, const mb::Play &p, uint64_t now) {
  if (b.animbp) {
    const mb::MontageCall m = mb::montage_for(p);
    b.waiting = mb::MontageCall(), b.waiting_id = 0;
    if (!realm_montage(b, m, p.action, now))
      b.waiting = m, b.waiting_id = p.action; // The newest waits a frame; an older one is dropped.
    return;
  }
  if (!b.single)
    return;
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

bool realm_alive(const RealmObject &o) { return o.object && realm_still(o.object, o.index, o.serial); }
// One show key on b's body mesh, or on its sword for a trail or a key aimed at the weapon (DESIGN 10.10). Nothing when
// an object it needs is gone: the key is lost.
void realm_spawn(const mb::Spawn &sp) {
  if (sp.kind == 4) // The place may hold a trail of a body dropped since: never ended through this one.
    realm_trails[sp.trail] = RealmObject();
  RealmBody &b = realm_bodies[sp.slot];
  const RealmObject &asset = realm_fx_assets[sp.asset];
  if (!b.ok || b.hidden_now || !realm_alive(asset))
    return;
  uint64_t parent = b.mesh;
  if (sp.kind == 4 || (sp.key->flags & kRealmTargetWeapon)) {
    if (!realm_alive(realm_weapons[sp.slot]))
      return;
    parent = realm_weapons[sp.slot].object;
  }
  const mb::DisplaySlot sock = sp.sock && sp.kind != 4 ? realm_fx.socks[sp.sock] : mb::DisplaySlot();
  const auto event = game_function<RealmProcessEvent>(kRealmProcessEvent);
  const RealmFxCalls &c = realm_fx_calls;
  const mb::ShowKey &key = *sp.key;
  if (sp.kind == 2 && realm_alive(c.sound) && realm_alive(c.gameplay)) {
    RealmSoundParms p;
    p.sound = asset.object, p.parent = parent, p.socket_index = sock.index, p.socket_number = sock.number;
    p.volume = key.volume, p.pitch = key.pitch;
    event(c.gameplay.object, c.sound.object, &p);
    ++realm_count_fx;
  } else if (sp.kind == 3 && realm_alive(c.system) && realm_alive(c.niagara)) {
    RealmSystemParms p;
    p.system = asset.object, p.parent = parent, p.socket_index = sock.index, p.socket_number = sock.number;
    std::memcpy(p.location, key.loc, sizeof p.location);
    std::memcpy(p.rotation, key.rot, sizeof p.rotation); // Pitch, yaw, roll.
    event(c.niagara.object, c.system.object, &p);
    ++realm_count_fx;
  } else if (sp.kind == 4 && realm_alive(c.emitter) && realm_alive(c.gameplay) && realm_alive(c.begin)) {
    RealmEmitterParms p;
    p.emitter = asset.object, p.parent = parent;
    event(c.gameplay.object, c.emitter.object, &p);
    RealmObject trail;
    if (p.component && pilot::live(acts_read, objects, p.component, &trail.index, &trail.serial)) {
      trail.object = p.component;
      realm_trails[sp.trail] = trail;
      RealmBeginTrailsParms t;
      const mb::DisplaySlot &first = realm_fx.socks[sp.sock], &second = realm_fx.socks[sp.sock2];
      t.first_index = first.index, t.first_number = first.number;
      t.second_index = second.index, t.second_number = second.number;
      t.width_mode = key.width_mode;
      event(trail.object, c.begin.object, &t);
      ++realm_count_fx;
    }
  }
}
// A trail's EndTrails, only while its component is the one it began on.
void realm_end_trail(const mb::EndTrail &e) {
  RealmObject &t = realm_trails[e.trail];
  if (realm_alive(t) && realm_alive(realm_fx_calls.end)) {
    uint64_t none = 0; // EndTrails has no parms.
    game_function<RealmProcessEvent>(kRealmProcessEvent)(t.object, realm_fx_calls.end.object, &none);
  }
  t = RealmObject();
}
// One footstep of an audible body with her own EVE's footstep set (online/mmo/bodies/footstep.h).
void realm_footstep(const mb::FootRing::Step &step, uint64_t now) {
  const RealmBody *body = nullptr;
  for (uint8_t i = 0; i < realm_heard.n; ++i) {
    const RealmBody &b = realm_bodies[realm_heard.slots[i]];
    if (b.ok && !b.hidden_now && b.actor == step.owner)
      body = &b;
  }
  if (!body)
    return; // Not audible any more.
  if (!realm_foot_cap.admit(now)) {
    ++realm_count_steps_capped;
    return;
  }
  const uint64_t her = realm_her.load(std::memory_order_relaxed);
  if (!her || !pilot::live(acts_read, objects, her) || !pilot::live(acts_read, objects, step.notify))
    return;
  const uint64_t key = at<uint64_t>(step.notify + mb::kFootNotifyKey);
  if (!key)
    return;
  const int32_t which = game_function<mb::FootFindSet>(mb::kFootFindSet)(
      static_cast<uintptr_t>(her + mb::kFootSets), 0, at<int32_t>(her + mb::kFootSetCount));
  const uint64_t set =
      which < 0 ? at<uint64_t>(her + mb::kFootDefaultSet)
                : game_function<mb::FootSetOf>(mb::kFootSetOf)(at<uintptr_t>(at<uint64_t>(her + mb::kFootSets) +
                                                                             uint64_t(which) * 16));
  if (!game::plausible(set))
    return;
  int32_t found = -1;
  game_function<mb::FootFindKey>(mb::kFootFindKey)(static_cast<uintptr_t>(set + mb::kFootMap), &found, key);
  if (found < 0)
    return;
  const uint64_t value = at<uint64_t>(set + mb::kFootMap) + uint64_t(found) * mb::kFootEntry + mb::kFootValue;
  const uint64_t table = at<uint64_t>(value + mb::kFootValueTable);
  if (!game::plausible(table))
    return;
  const auto record_of = game_function<mb::FootSurfaceRecord>(mb::kFootSurfaceRecord);
  const uint64_t record = mb::surface_record([&](uint8_t s) { return uint64_t(record_of(table, s)); },
                                             at<uint32_t>(her + mb::kFootSurface));
  if (!record)
    return;
  const uint64_t sounds = at<uint64_t>(record + mb::kFootRecordSounds);
  const int32_t count = std::min(at<int32_t>(record + mb::kFootRecordCount), mb::kFootSoundsMax);
  const float volume = at<float>(step.notify + mb::kFootNotifyVolume) * at<float>(value + mb::kFootValueVolume);
  const float pitch = at<float>(step.notify + mb::kFootNotifyPitch) * at<float>(value + mb::kFootValuePitch);
  const float location[3] = {float(body->drawn.x) + at<float>(value + mb::kFootValuePlace),
                             float(body->drawn.y) + at<float>(value + mb::kFootValuePlace + 4),
                             float(body->drawn.z) + at<float>(value + mb::kFootValuePlace + 8)};
  const float rotator[3] = {0, 0, 0};
  const uint32_t none = at<uint32_t>(base + (mb::kFootNoneName - game::kImageBase));
  const uintptr_t actor = static_cast<uintptr_t>(body->actor);
  for (int32_t k = 0; game::plausible(sounds) && k < count; ++k) {
    const uintptr_t sound = at<uintptr_t>(sounds + uint64_t(k) * 8);
    if (!game::plausible(sound))
      continue;
    const uintptr_t comp =
        game_function<mb::FootMakeSound>(mb::kFootMakeSound)(actor, sound, 1.f, 1.f, 0, false, 1, actor, false);
    if (!comp)
      continue;
    game_function<mb::FootPlaceSound>(mb::kFootPlaceSound)(comp, location, rotator, false, 0, 0);
    *reinterpret_cast<uint64_t *>(comp + mb::kFootClassOverride) = at<uint64_t>(record + mb::kFootRecordClass);
    *reinterpret_cast<uint64_t *>(comp + mb::kFootAttenuation) = at<uint64_t>(record + mb::kFootRecordAttenuation);
    game_function<mb::FootSetFloat>(mb::kFootSetVolume)(comp, volume);
    game_function<mb::FootSetFloat>(mb::kFootSetPitch)(comp, pitch);
    if (at<uint8_t>(value + mb::kFootValueAttach))
      game_function<mb::FootAttachSound>(mb::kFootAttachSound)(
          comp, static_cast<uintptr_t>(body->mesh),
          reinterpret_cast<const uint8_t *>(base + (mb::kFootAttachRules - game::kImageBase)),
          at<uint64_t>(value + mb::kFootValueSocket));
    const uint64_t params = at<uint64_t>(step.notify + mb::kFootNotifyParams);
    const int32_t n_params = std::min(at<int32_t>(step.notify + mb::kFootNotifyParamCount), 8);
    for (int32_t j = 0; game::plausible(params) && j < n_params; ++j) {
      const uint64_t at_j = params + uint64_t(j) * mb::kFootParamBytes;
      if (at<uint32_t>(at_j) != none || at<uint32_t>(at_j + 4))
        game_function<mb::FootSetIntParam>(mb::kFootSetIntParam)(comp, at<uint64_t>(at_j), at<int32_t>(at_j + 8));
    }
    reinterpret_cast<mb::FootPlay>(at<uintptr_t>(at<uintptr_t>(comp) + mb::kFootPlaySlot))(comp, 0.f);
  }
  ++realm_steps;
}
// After the gate's sets: the audible slots this frame. A body that left them drops its keys and ends its trails; the
// trails whose time ran out end; the keys due start (4 a frame); the footsteps of audible bodies play (32 a second).
void realm_fx_frame(const mb::Body *listed, size_t n, uint64_t now) {
  mb::Audible heard;
  const uint8_t k = realm_gate.n_audible.load(std::memory_order_acquire);
  for (uint8_t i = 0; i < k && i < mb::kAudible; ++i) {
    const uint64_t actor = realm_gate.audible[i].load(std::memory_order_relaxed);
    for (size_t j = 0; j < n; ++j)
      if (listed[j].actor == actor && heard.n < heard.slots.size())
        heard.slots[heard.n++] = listed[j].slot;
  }
  mb::EndTrail ends[mb::ShowKeys::kTrails];
  for (uint8_t i = 0; i < realm_heard.n; ++i)
    if (!heard.has(realm_heard.slots[i])) {
      const size_t e = realm_keys.leave(realm_heard.slots[i], ends);
      for (size_t t = 0; t < e; ++t)
        realm_end_trail(ends[t]);
    }
  realm_heard = heard;
  const size_t over = realm_keys.ended(now, ends, mb::ShowKeys::kTrails);
  for (size_t t = 0; t < over; ++t)
    realm_end_trail(ends[t]);
  mb::Spawn spawns[mb::ShowKeys::kPerFrame];
  const size_t due = realm_keys.due(now, realm_fx, heard, spawns, mb::ShowKeys::kPerFrame);
  for (size_t i = 0; i < due; ++i)
    realm_spawn(spawns[i]);
  mb::FootRing::Step step;
  while (realm_feet.pop(step))
    realm_footstep(step, now);
  realm_count_fx_capped = realm_keys.capped(), realm_count_fx_missing = realm_keys.missing();
  realm_count_steps = realm_steps;
  uint16_t need[mb::ShowKeys::kNeed];
  const size_t needs = realm_keys.need(need, mb::ShowKeys::kNeed);
  for (size_t i = 0; i < needs; ++i)
    realm_fx_need[i].store(need[i], std::memory_order_relaxed);
  realm_fx_need_count.store(uint32_t(needs), std::memory_order_release);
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
        realm_keys.drop(uint8_t(i));
        realm_samples[i].clear();
      } else if (s.act_epoch != realm_slot_epoch[i]) { // The session forgot the slot's aseq (a mid re-entry).
        realm_replay.drop(uint8_t(i));
        realm_keys.cut(uint8_t(i));
      }
      realm_slot_epoch[i] = s.act_epoch;
      if (!s.tier)
        continue;
      ++slots;
      mb::Sample sample;
      sample.stamp_us = s.stamp_us, sample.x = s.x, sample.y = s.y, sample.z = s.z, sample.yaw = s.yaw;
      sample.vx = s.vx, sample.vy = s.vy, sample.vz = s.vz;
      realm_samples[i].push(sample);
      if (realm_replay.on_record(uint8_t(i), s.act, s.act_arrival_us, s.act_age, s.half_rtt_ms, now, d_us)) {
        realm_keys.cut(uint8_t(i)); // A newer move: the last show's waiting keys go.
        const mb::ShowRow *row = s.act.arg & coop::mmo::acts::kArgShow ? mb::show_row(s.act.action) : nullptr;
        if (row && !row->first_clip) { // A show with no clip: its keys from when its record says it started.
          const int64_t lead =
              mb::Replay::lead_us(s.act, s.act_arrival_us, s.act_age, s.half_rtt_ms, now, d_us);
          const uint64_t back = uint64_t(lead < 0 ? -lead : 0);
          realm_keys.start(uint8_t(i), s.act.action,
                           lead >= 0 ? now + uint64_t(lead) : now > back ? now - back : 0, realm_heard);
        }
      }
    }
    realm_count_slots = slots;
  }
  const uint32_t bits = realm_view_bits.load(std::memory_order_relaxed);
  realm_view.photo = bits & 1, realm_view.solo = bits & 2, realm_view.inside = bits & 4;
  realm_view.muted = !realm_bench_sounds.load(std::memory_order_relaxed);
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
      realm_keys.drop(uint8_t(i));
      continue;
    }
    const mb::BodySlot &s = realm_slots[i];
    const bool hide = !s.tier || s.who != b.who || mb::hidden(s, realm_view) || !realm_samples[i].size();
    if (!hide) {
      const mb::Sampled was = b.drawn;
      const uint64_t d = s.tier == 2 ? mb::kFarDelayUs : d_us; // A far body: 500 ms late between 2 Hz samples.
      b.drawn = mb::draw_at(realm_samples[i], b.drawn, now > d ? now - d : 0);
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
    if (b.animbp) {
      if (hide)
        b.waiting = mb::MontageCall(), b.waiting_id = 0; // A hidden body drops its move, as a single-node one does.
      else if (realm_animbp_ready(b)) {
        realm_vars(b, s, now);
        if (b.waiting.kind != mb::MontageCall::none && realm_montage(b, b.waiting, b.waiting_id, now))
          b.waiting = mb::MontageCall(), b.waiting_id = 0;
      }
    } else if (b.single) {
      if (!b.on_loco && b.clip_end_us && now >= b.clip_end_us)
        realm_locomotion(b);
      if (b.on_loco && !hide)
        realm_speed(b, s, realm_samples[i]);
    }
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
    // A body gone or hidden drops its move; a simple body (either tier says so) plays none (DESIGN 10.4).
    if (b.ok && !b.hidden_now && b.tier != 2 && realm_slots[plays[k].slot].tier != 2) {
      realm_play(b, plays[k], now);
      if (realm_probe.load(std::memory_order_relaxed)) {
        char line[160];
        std::snprintf(line, sizeof line, "realm play: slot=%u aseq=%u action=%u start=%u t=%llu",
                      unsigned(plays[k].slot), unsigned(realm_slots[plays[k].slot].act.aseq),
                      unsigned(plays[k].action), unsigned(plays[k].start_ms), static_cast<unsigned long long>(now));
        acts_say(line);
      }
      if (plays[k].show) // The show's first clip starts: its keys count from it (last frame's audible bodies only).
        realm_keys.start(plays[k].slot, plays[k].show, now - std::min<uint64_t>(now, plays[k].start_ms * 1000ull),
                         realm_heard);
    }
  }
  realm_gate_sets(listed.data(), n, realm_view);
  realm_fx_frame(listed.data(), n, now);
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
// The bench's second (start and end: this tick's clock before and after its body work): the frame spacing kept, the
// tick's time summed; once a second the line handed to the worker, the window started again. The first tick of a run
// only starts the window.
void realm_bench_tick(uint64_t start, uint64_t end) {
  const uint64_t gap = realm_bench_last_us && start > realm_bench_last_us ? start - realm_bench_last_us : 0;
  realm_bench_last_us = start;
  const uint32_t plays = realm_replay.plays(), skipped = realm_replay.skipped(),
                 gate = realm_gate_calls.load(std::memory_order_relaxed);
  if (realm_bench_window_us && gap >= 1000) { // Under 1 ms: a second Lua loop's call in the same frame.
    realm_bench_frames.add(gap > 0xffffffffull ? 0xffffffffu : uint32_t(gap));
    const uint64_t took = end > start ? end - start : 0;
    realm_bench_took_us += took, realm_bench_worst_us = std::max(realm_bench_worst_us, took), ++realm_bench_ticks;
  }
  if (realm_bench_window_us && start - realm_bench_window_us < 1'000'000)
    return;
  if (realm_bench_window_us && realm_bench_ticks) {
    char line[320];
    std::snprintf(line, sizeof line,
                  "realm bench: frames=%u p50=%u p95=%u p99=%u us tick mean=%llu max=%llu us drawn=%u full=%u "
                  "simple=%u audible=%u plays=%u skipped=%u gate=%u",
                  unsigned(realm_bench_ticks), unsigned(realm_bench_frames.pct(50)),
                  unsigned(realm_bench_frames.pct(95)), unsigned(realm_bench_frames.pct(99)),
                  static_cast<unsigned long long>(realm_bench_took_us / realm_bench_ticks),
                  static_cast<unsigned long long>(realm_bench_worst_us), unsigned(realm_count_drawn),
                  unsigned(realm_count_full), unsigned(realm_count_simple), unsigned(realm_count_audible),
                  unsigned(plays - realm_bench_plays), unsigned(skipped - realm_bench_skipped),
                  unsigned(gate - realm_bench_gate));
    if (!realm_bodies_m.try_lock())
      return; // The worker holds it: the line goes out next frame, the window one frame longer.
    realm_bench_text = line; // An unread line gives way to the newer one.
    realm_bodies_m.unlock();
  }
  realm_bench_window_us = start ? start : 1;
  realm_bench_frames.clear();
  realm_bench_took_us = realm_bench_worst_us = 0, realm_bench_ticks = 0;
  realm_bench_plays = plays, realm_bench_skipped = skipped, realm_bench_gate = gate;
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
  const uint64_t start = clock_us();
  __try {
    realm_bodies_frame();
  } __except (fault_filter(GetExceptionInformation(), realm_bodies_fault_code, realm_bodies_fault_rva,
                           realm_bodies_fault_address)) {
    realm_bodies_faulted = true;
  }
  if (realm_bench_on.load(std::memory_order_relaxed))
    realm_bench_tick(start, clock_us());
  else
    realm_bench_window_us = 0; // The next run starts a new window.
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
  if (r.realm == coop::RealmAsk::bench) { // Off: the sounds back on with every other setting.
    if (r.map_hash == coop::kRealmBenchOff)
      realm_bench_sounds = true;
    realm_bench_on = r.map_hash != coop::kRealmBenchOff;
    return std::string();
  }
  if (r.realm == coop::RealmAsk::benchset) {
    if (r.text == "sounds")
      realm_bench_sounds = r.map_hash == 1;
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
  if (!realm_count_slots && !realm_count_drawn && !realm_hooks_held && !realm_need_count && !realm_fx_need_count)
    return std::string(); // Nothing drawn, nothing asked: no line.
  char line[512];
  int len = std::snprintf(line, sizeof line,
                          "realm_bodies slots=%u drawn=%u full=%u simple=%u audible=%u plays=%u skipped=%u gate=%u "
                          "refused=%u hooks=%u fx=%u fx_capped=%u fx_missing=%u steps=%u steps_capped=%u "
                          "rb_late=%u rb_gap=%u rb_need=",
                          unsigned(realm_count_slots), unsigned(realm_count_drawn), unsigned(realm_count_full),
                          unsigned(realm_count_simple), unsigned(realm_count_audible), unsigned(realm_count_plays),
                          unsigned(realm_count_skipped), unsigned(realm_gate_swallowed), unsigned(realm_count_refused),
                          unsigned(realm_hooks_held), unsigned(realm_count_fx), unsigned(realm_count_fx_capped),
                          unsigned(realm_count_fx_missing), unsigned(realm_count_steps),
                          unsigned(realm_count_steps_capped), unsigned(realm_count_late), unsigned(realm_count_gaps));
  std::string out(line, size_t(std::max(len, 0)));
  const uint32_t needs = std::min<uint32_t>(realm_need_count.load(std::memory_order_acquire), mb::Replay::kNeed);
  for (uint32_t k = 0; k < needs; ++k)
    out += (k ? "," : "") + std::to_string(realm_need_ids[k].load(std::memory_order_relaxed));
  if (!needs)
    out += "-";
  out += " rb_fx="; // Show key assets to load (an index into shows.lua's assets each).
  const uint32_t fx = std::min<uint32_t>(realm_fx_need_count.load(std::memory_order_acquire), mb::ShowKeys::kNeed);
  for (uint32_t k = 0; k < fx; ++k)
    out += (k ? "," : "") + std::to_string(realm_fx_need[k].load(std::memory_order_relaxed));
  if (!fx)
    out += "-";
  return out;
}
// The bodies' log lines, each once: the fault, a hook slot that held another value; the bench's line of each second.
void realm_bodies_lines(std::vector<std::string> &out) {
  {
    std::lock_guard<std::mutex> lock(realm_bodies_m);
    if (!realm_bench_text.empty())
      out.push_back(std::move(realm_bench_text)), realm_bench_text.clear();
  }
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
