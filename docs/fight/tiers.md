# World tiers

World tiers raise the open world's enemies by Survival Protocol's (SP's) world tier lines and pay their kills in Beta
Seeds. The module is `fight.tiers`. SP is a separate mod: SBO reads its `sbo-catalogue.txt` at run time and holds no
SP file. Without SP's SBO mode the module opens no file of its own, shows no row and sends the native part
`tiers off` only.

Its lines go to `UE4SS.log` as `[StellarCoop][WT]`. It has not been tested in game. The native job that raises the
enemies and watches their deaths is `native/src/fight/tiers/tiers_game.inc`. It runs on SB's logic thread as the
shared enemies' job does, behind its own latch: the first fault ends world tiers until the game restarts. Its rules
are in `native/src/fight/tiers/tiers.h`, which makes no game call.

## When it is on

World tiers are on by default on every co-op save. `coop tiers off` turns them off for this save. They stay off while:

- SP is not installed or has no world tier lines;
- an online session is on;
- Night Operation's run is on, its shop screen is open or an SP trip is on;
- a race is armed;
- EVE is not on a co-op save.

The native part also holds new rolls by itself outside a Public zone (SB's zone row type is not `Zone_Public`), in a
theater scene, in photo mode, in a net mode other than 0 and during a map load. It skips an actor SB keeps inactive
(FSBActor +0x26a8 is 0), such as a story boss parked before its zone event. That actor rolls once SB wakes it. A
parked boss does not hold back the Monsters of its spawn row's zone.

Lua sends the native part its lines one a pass: `tiers off`, one `tiers set <n> <hp> <atk> <e1> <e2> <e3>` per SP line
(1 to 3 for the tier enemies, 4 to 6 for the boss lines up to SP's highest open tier), then `tiers on`.

## Pay

A kill pays once. The first kill of a spawn pays in full: tier `n` pays `n` seeds, a boss `10 x n`. Later kills of the
same spawn pay under a cap of 50 seeds an hour. The open kills are paid every 30 s as one ledger line `pay wt-<n>` in
SP's ledger for this save (see [Survival Protocol](../online/modes/sp.md)). `coop tiers pay` pays them now.

The journal is `coop-tiers-<steamid>-<index>.txt` in `Mods\StellarCoop`. It holds the setting, the kills not paid
yet, the first kills and the cap's lines of the last hour.

## Commands and page

| Command | What it does |
| --- | --- |
| `coop tiers` / `coop tiers status` | The state, this save's setting, the kills and the respawn seeds paid this hour. Then the nearest raised enemies (up to 4): tier, metres, clock hour from EVE's facing (12 ahead, 3 right) and height |
| `coop tiers on` / `coop tiers off` | This save's setting |
| `coop tiers pay` | Pays the open kills now |
| `coop tiers force <1-3\|boss>` | The next spawn that can roll gets that tier (a test word) |

The World tiers page under MODES in the co-op menu shows the setting, the state and the open seeds. Select turns the
setting over, says why the tiers are off or held, or pays now.

## Tests

`tests/lua/fight/tiers/`: `pay_test` (the journal, first kills, the cap, the batches), `tiers_test` (on and off, the
lines one a pass, the kill intake), `commands_test`, `ui/page_test`, `wiring_test` and `off_test`.
`tests/native/fight/tiers/tiers_test.cpp` checks the native rules. `tests/native/fight/tiers/beat_test.cpp` checks the
job's arm, its beat, the stale and doubled runs and its latch.
