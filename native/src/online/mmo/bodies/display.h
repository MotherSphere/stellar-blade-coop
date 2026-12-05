// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// coop-realm-display.txt (DESIGN 10.1): what Lua built for the realm's bodies, read by the native part on "realm
// display <gen>" only. Lua writes it after each change:
//   gen <n>
//   body <slot> <who> <actor> <mesh> <anim> <f|s|n> [a]
//   clip <id> <object>
//   vars <Speed> <Direction> <Mode> <Sprint off:mask> <Battle off:mask> <LockOn off:mask> <Rifle off:mask> <JumpKind>
//   fn <play|stop> <UFunction>
//   slot <0|1> <FName index> <FName number>
//   fn <sound|system|emitter|begin|end> <UFunction>
//   cdo <gameplay|niagara> <object>
//   asset <index> <object>
//   sock <index> <FName index> <FName number>
//   weapon <slot> <component>
// actor, mesh and anim (the body mesh's anim instance) and each object are UObject addresses in hex (0x...), as Lua's
// GetAddress gives them; the game part checks each against the object array before a write (bodies_game.inc). f a full
// body, s a simple one, n built and not drawn yet. clip 0 is the locomotion blend space, 16 to 4095 a clip of
// clips_table.h. The realm AnimBP's lines (DESIGN 10.3), written while its class loaded: a body's a word says it runs
// that AnimBP (else it is single-node); vars holds the class's variable offsets in hex (each bool with its byte mask),
// read by Lua through UE4SS reflection; fn the UFunctions AnimInstance.PlaySlotAnimationAsDynamicMontage (play) and
// Montage_Stop (stop); slot the FNames DefaultSlot (0) and UpperSlot (1). A malformed line refuses the whole text and
// the last good Display stays. Sounds and effects (DESIGN 10.10): fn also names GameplayStatics.SpawnSoundAttached
// (sound), NiagaraFunctionLibrary.SpawnSystemAttached (system), GameplayStatics.SpawnEmitterAttached (emitter) and
// ParticleSystemComponent.BeginTrails and EndTrails (begin, end); cdo the default objects of GameplayStatics and
// NiagaraFunctionLibrary the static ones run on; asset a show key's asset Lua loaded (index into shows_table.h's
// kShowAssets, 1 up); sock a socket name of kShowSockets (index 1 up) as an FName; weapon the sword component of a
// body (the trails and the keys aimed at the weapon go on it). Pure:
// tests/native/online/mmo/bodies/display_test.cpp checks it.
#pragma once

#include <cstdint>
#include <cstdlib>
#include <string>
#include <string_view>
#include <vector>

namespace coop::mmo::bodies {

struct DisplayBody {
  uint8_t slot = 0;
  uint32_t who = 0;
  uint64_t actor = 0, mesh = 0, anim = 0;
  uint8_t tier = 0; // 1 f, 2 s, 0 n.
  bool animbp = false; // The a word: the body runs the realm AnimBP.
};
struct DisplayClip {
  uint16_t id = 0;
  uint64_t object = 0;
};
struct DisplayBit {
  uint32_t offset = 0;
  uint8_t mask = 0;
};
struct DisplayVars {
  bool has = false;
  uint32_t speed = 0, direction = 0, mode = 0, jump_kind = 0;
  DisplayBit sprint, battle, lock_on, rifle;
};
struct DisplaySlot {
  bool has = false;
  int32_t index = 0, number = 0;
};
// The sounds and effects' UFunctions and the default objects the static ones run on (0: not named).
struct DisplayFx {
  uint64_t sound = 0, system = 0, emitter = 0, begin = 0, end = 0, gameplay = 0, niagara = 0;
};
struct DisplayWeapon {
  uint8_t slot = 0;
  uint64_t component = 0;
};
struct Display {
  uint32_t gen = 0;
  std::vector<DisplayBody> bodies;
  std::vector<DisplayClip> clips;
  DisplayVars vars;
  uint64_t fn_play = 0, fn_stop = 0;
  DisplaySlot slots[2];
  DisplayFx fx;
  std::vector<uint64_t> assets;  // By asset index; 0: not loaded.
  std::vector<DisplaySlot> socks; // By socket index; has false: not named.
  std::vector<DisplayWeapon> weapons;
  uint64_t asset(uint16_t i) const { return i && i < assets.size() ? assets[i] : 0; }
  bool sock(uint8_t i) const { return i && i < socks.size() && socks[i].has; }
};

namespace display_detail {
inline bool number(std::string_view w, uint64_t max, uint64_t &out) {
  if (w.empty() || w.size() > 10)
    return false;
  out = 0;
  for (char c : w) {
    if (c < '0' || c > '9')
      return false;
    out = out * 10 + uint64_t(c - '0');
  }
  return out <= max;
}
inline bool address(std::string_view w, uint64_t &out) {
  if (w.size() < 3 || w.size() > 18 || w[0] != '0' || w[1] != 'x')
    return false;
  out = 0;
  for (char c : w.substr(2)) {
    const int d = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
    if (d < 0)
      return false;
    out = out << 4 | uint64_t(d);
  }
  return out != 0;
}
// An offset into the anim instance: 0x1 to 0xffff.
inline bool offset(std::string_view w, uint32_t &out) {
  uint64_t v = 0;
  if (!address(w, v) || v > 0xffff)
    return false;
  out = uint32_t(v);
  return true;
}
// A bool variable: <offset>:<byte mask 0x1 to 0xff>.
inline bool bit(std::string_view w, DisplayBit &out) {
  const size_t colon = w.find(':');
  uint64_t mask = 0;
  if (colon == std::string_view::npos || !offset(w.substr(0, colon), out.offset) ||
      !address(w.substr(colon + 1), mask) || mask > 0xff)
    return false;
  out.mask = uint8_t(mask);
  return true;
}
} // namespace display_detail

// The text into out; false (out as it was) on a malformed line, a missing gen line or a slot listed twice.
inline bool parse_display(std::string_view text, Display &out) {
  using namespace display_detail;
  Display d;
  bool has_gen = false, seen[256] = {}, armed[256] = {};
  while (!text.empty()) {
    const size_t end = text.find('\n');
    std::string_view line = text.substr(0, end);
    text = end == std::string_view::npos ? std::string_view() : text.substr(end + 1);
    if (line.empty())
      continue;
    std::string_view w[9];
    size_t n = 0;
    while (!line.empty() && n < 9) {
      const size_t sp = line.find(' ');
      w[n++] = line.substr(0, sp);
      line = sp == std::string_view::npos ? std::string_view() : line.substr(sp + 1);
    }
    if (!line.empty())
      return false; // More than 9 words.
    uint64_t a = 0, b = 0;
    if (w[0] == "gen" && n == 2 && !has_gen && number(w[1], 0xffffffff, a)) {
      d.gen = uint32_t(a), has_gen = true;
    } else if (w[0] == "body" && (n == 7 || (n == 8 && w[7] == "a")) && number(w[1], 255, a) && !seen[a] &&
               number(w[2], 0xffffffff, b) && (w[6] == "f" || w[6] == "s" || w[6] == "n")) {
      DisplayBody body;
      body.slot = uint8_t(a), body.who = uint32_t(b), body.animbp = n == 8;
      if (!address(w[3], body.actor) || !address(w[4], body.mesh) || !address(w[5], body.anim))
        return false;
      body.tier = w[6] == "f" ? 1 : w[6] == "s" ? 2 : 0;
      seen[a] = true;
      d.bodies.push_back(body);
    } else if (w[0] == "clip" && n == 3 && number(w[1], 4095, a) && (a == 0 || a >= 16) && address(w[2], b)) {
      d.clips.push_back({uint16_t(a), b});
    } else if (w[0] == "vars" && n == 9 && !d.vars.has) {
      DisplayVars &v = d.vars;
      if (!offset(w[1], v.speed) || !offset(w[2], v.direction) || !offset(w[3], v.mode) || !bit(w[4], v.sprint) ||
          !bit(w[5], v.battle) || !bit(w[6], v.lock_on) || !bit(w[7], v.rifle) || !offset(w[8], v.jump_kind))
        return false;
      v.has = true;
    } else if (w[0] == "fn" && n == 3 && address(w[2], b)) {
      uint64_t *to = w[1] == "play"      ? &d.fn_play
                     : w[1] == "stop"    ? &d.fn_stop
                     : w[1] == "sound"   ? &d.fx.sound
                     : w[1] == "system"  ? &d.fx.system
                     : w[1] == "emitter" ? &d.fx.emitter
                     : w[1] == "begin"   ? &d.fx.begin
                     : w[1] == "end"     ? &d.fx.end
                                         : nullptr;
      if (!to)
        return false;
      *to = b;
    } else if (w[0] == "cdo" && n == 3 && (w[1] == "gameplay" || w[1] == "niagara") && address(w[2], b)) {
      (w[1] == "gameplay" ? d.fx.gameplay : d.fx.niagara) = b;
    } else if (w[0] == "asset" && n == 3 && number(w[1], 4095, a) && a && address(w[2], b)) {
      if (d.assets.size() <= a)
        d.assets.resize(a + 1);
      d.assets[a] = b;
    } else if (w[0] == "sock" && n == 4 && number(w[1], 255, a) && a && number(w[2], 0x7fffffff, b) && b) {
      uint64_t c = 0;
      if (!number(w[3], 0x7fffffff, c))
        return false;
      if (d.socks.size() <= a)
        d.socks.resize(a + 1);
      d.socks[a] = {true, int32_t(b), int32_t(c)};
    } else if (w[0] == "weapon" && n == 3 && number(w[1], 255, a) && !armed[a] && address(w[2], b)) {
      armed[a] = true;
      d.weapons.push_back({uint8_t(a), b});
    } else if (w[0] == "slot" && n == 4 && (w[1] == "0" || w[1] == "1") && number(w[2], 0x7fffffff, a) && a &&
               number(w[3], 0x7fffffff, b)) {
      d.slots[w[1][0] - '0'] = {true, int32_t(a), int32_t(b)};
    } else {
      return false;
    }
  }
  if (!has_gen)
    return false;
  out = std::move(d);
  return true;
}

} // namespace coop::mmo::bodies
