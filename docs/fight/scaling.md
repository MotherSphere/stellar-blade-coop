# Enemy scaling

Module `fight.scaling`. Untested in game.

## What players see

Enemies get tougher with each player. In a Survival Protocol run, the count is SP's player count. In the open world, it
is 2 while the pair of an online session is linked, else 1. `coop sp players <1-4>` sets a fake count for tests.

Each scale is `1 + (setting - 1) x (n - 1)`. The settings keep their meaning as the 2-player value. With 1 player every
scale is 1, so nothing changes.

| n | Enemy HP (`enemy_hp_scale` 1.35) | Balance (`enemy_balance_scale` 1.15) | Damage (`enemy_damage_scale` 1.10) | Boss HP (`boss_hp_scale` 2.0) |
|---|---|---|---|---|
| 1 | 1.00 | 1.00 | 1.00 | 1.0 |
| 2 | 1.35 | 1.15 | 1.10 | 2.0 |
| 3 | 1.70 | 1.30 | 1.20 | 3.0 |
| 4 | 2.05 | 1.45 | 1.30 | 4.0 |

Until `fight.enemies` has the `enemy_damage_scale` setting, the module uses 1.10.

`coop scaling` (or `coop scaling status`) shows the native part's line: `scaling=<on|off> n=<n> seen=<n> raised=<n>
why=<word>`. `why` is the hold while on (`none`, `load`, `net`, `theater`, `photo`) or why it is off (`none`, `off`
after coop off, `build` off the pinned build, `fault`, or the latch's word).

## How it works

- `mod/StellarCoop/Scripts/fight/scaling/scaling.lua` decides n every 250 ms (`main/pass.lua` ticks `M.scaling`).
  - In an SP run (`sp_party.in_run()`), n moves only when SP's wave seq (`sp_party.wave().seq`) rises. A joiner or a
    leaver counts from the next wave, so an enemy alive at the change keeps its raise.
  - Out of a run, n is `sp_party.n()`. While `online.modes.sp` is off, n is 2 while the pair is linked, else 1.
  - It sends `scaling set <n> <hp> <balance> <attack> <boss>` with the four scales, or `scaling off` at 1 player. It
    sends a line only when it changes. A refused ask is asked again at the next tick. The native part starts off, so
    a first `scaling off` is sent only while its line says on (a Lua load after an earlier one).
  - It asks nothing after `coop off`.
- `native/src/fight/scaling/scaling.h` holds the decisions: the census, the raise of each stat, the line checks and the
  status line. It is a copy of `fight/tiers`' census and raise and of its job beat (`fight/tiers/beat.h`).
- `native/src/fight/scaling/scaling_game.inc` runs a job on SB's logic thread, as world tiers do. Every 15 logic turns
  it walks the logic actor map. Each Monster and BossMonster seen while the line is set and nothing holds gets one raise
  through SB's ApplyStat:
  - MaxHPRate (stat 4) by `(1 + rate) x (scale - 1)`, then HP (stat 1) by the MaxHP that adds. A BossMonster takes the
    boss scale, a Monster the HP scale.
  - MaxStamina (stat 13), then Stamina (stat 12), each by its own value x `(balance - 1)`, in whole units.
  - PhysicAttackPowerRate (stat 28) by `(1 + rate) x (attack - 1)`.
  - An actor keeps its raise until it leaves the map. A map load forgets every actor seen. A pooled body that comes back
    alive is raised again.
  - The player, a controlled actor, an NPC and an actor pending death are skipped. An actor parked by SB is raised once
    SB wakes it.
- Unlike world tiers, it does not hold for the zone's type: an SP arena (a Boss Challenge zone) counts too.
- `native/src/fight/scaling/scaling_worker.inc` takes Lua's line, logs the first fault and writes the status line.
- The first fault ends the module until the game restarts. The raises already made stay on their actors.

## Tests

- `tests/lua/fight/scaling/scaling_test.lua`: the formula against the table above, the line, n moved only at a wave
  start in an SP run, off at one player, a refused ask asked again, nothing after coop off.
- `tests/lua/fight/scaling/commands_test.lua`: `coop scaling`.
- `tests/lua/fight/scaling/wiring_test.lua`: the module loads through `main.lua` and ticks.
- `tests/lua/fight/scaling/off_test.lua`: a failure of this module at load turns this module off alone.
- `tests/native/fight/scaling/scaling_test.cpp`: one raise per actor, who is skipped, the boss scale for bosses, the
  deltas, the line checks and the status line.
- `tests/native/link/protocol_test.cpp`: `scaling set` and `scaling off`.
