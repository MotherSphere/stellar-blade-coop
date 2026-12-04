# Raid bosses

Raid bosses are Survival Protocol's (SP's) raid lines, fought for Beta Seeds. The module is `world.raids`. SP is a
separate mod: the bosses' names and stats come from its `sbo-catalogue.txt` at run time. Without SP's raid lines the
page has no row, the kiosk shows no hint and the flow writes nothing.

Its lines go to `UE4SS.log` as `[StellarCoop][RAID]`. It has not been tested in game.

## A raid

A warp costs 10 Beta Seeds. A kill pays `25 x tier` for the first kill of that tier on a day, then `5 x tier`. The
boss is down for one hour of real time after a kill. Raids are single play: an online session refuses them.

Every tier is fought in SP's arena for now. `world/raids/spots.lua` has no open-world place yet, so the open-world
path (leave SBO Xion, travel, `raid spawn`) is not reached. The kiosk in SBO Xion has no place either.

An arena raid writes the pending file, spends the seeds, then starts SP's raid trip. A won fight pays the kill. A lost
fight pays nothing. A trip that ends with no result gives the 10 seeds back. A refund is paid only for a warp the
ledger spent.

## Files

The money goes through SP's ledger for this save (see [Survival Protocol](../online/modes/sp.md)) under the keys
`raidwarp<tier>#<unix>`, `raidback<tier>#<unix>` and `raid<tier>@<day>#<kill id>`. The pending file
`coop-raid-<steamid>-<index>.txt` in `Mods\StellarCoop` holds the step under way (`trip`, `kill` or `back`). It is
written through a `.tmp` and a rename. A Lua reload finishes that step with the same key, so it pays once.

## Commands and page

| Command | What it does |
| --- | --- |
| `coop raid` / `coop raid status` | The flow's state, the native raid line and each tier's state |
| `coop raid list` | One line per SP raid: its tier, name, map and state |
| `coop raid go <tier>` | Starts a raid of that tier, with no confirm |
| `coop raid leave` | Ends an open-world raid, with no refund |
| `coop raid spot` | EVE's map and place, for filling `spots.lua` |

The Raid bosses page on the SBO menu's Modes tab lists one row per raid. Select asks, a second Select within 3 s
starts it. During a raid the page starts with Leave the raid and Co-op menu. Co-op menu switches to the SBO menu's
Online tab.

## Tests

`tests/lua/world/raids/`: `rules_test`, `clock_test` (the keys, the respawn, the first kill of a day), `raid_test`
(the flow, the refunds, a reload), `kiosk_test`, `spots_test`, `commands_test`, `ui/page_test`, `wiring_test` and
`off_test`. `tests/native/world/raids/raid_test.cpp` checks the native raid states.
