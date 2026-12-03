// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Copy of fight/enemies/fight_game.inc's effect_ctx and push, for world.weather.
// Windows only: world/weather/weather_game.inc includes it inside glue/tick.cpp's translation unit, after
// glue/tick/fight_game_shared.inc (its kApplyEffect, kSendJob and game_function).
#pragma once

namespace coop::pose {
namespace {
namespace toxic_job {
// FUN_141acb6f0, SB's effect context init: zeroes and fills 0x9c bytes (+0x40 = 1.0f), which FUN_141bc6af0 copies to
// effect +0x68 (weather/ghidra/damage.md #16, #17).
constexpr uint64_t kEffectInit = 0x141acb6f0;
using EffectInit = void (*)(void *ctx);
// FUN_141ad1af0, SB's effect start (kApplyEffect): the logic singleton, the target, the caster, the EffectTable ID,
// where (a zero vector: the target's place), 0 to start it now, the context. The effect started, or null when its row
// or the target refused it (damage.md #11).
using ApplyEffect = void *(*)(void *logic, void *target, void *caster, int32_t id, const float *at, uint8_t deferred,
                              const void *ctx);
// FUN_141af4b70, SB's job push (kSendJob): null, the job, 0 for the next turn's list under the SRW lock at
// logic +0xb8 (damage.md #45), never 1.
using SendJob = uint8_t (*)(void *, fight::Job *job, uint8_t unlocked_queue);

// Logic thread only: an effect with a context whose life (ctx +0x0c) and value (ctx +0x10) replace the row's when not 0
// (damage.md #18; game/poise.h's fill_context).
inline uint64_t effect_ctx(uint64_t logic, uint64_t la, uint64_t caster, int32_t id, float life_s, float value) {
  static const float kZero[3] = {};
  alignas(16) uint8_t ctx[poise::kContextSize];
  game_function<EffectInit>(kEffectInit)(ctx);
  poise::fill_context(ctx, life_s, value);
  return reinterpret_cast<uintptr_t>(game_function<ApplyEffect>(kApplyEffect)(
      reinterpret_cast<void *>(logic), reinterpret_cast<void *>(la), reinterpret_cast<void *>(caster), id, kZero, 0,
      ctx));
}
// From the game thread: the job joins the next logic turn's list.
inline void push(fight::Job *job) { game_function<SendJob>(kSendJob)(nullptr, job, 0); }
} // namespace toxic_job
} // namespace
} // namespace coop::pose
