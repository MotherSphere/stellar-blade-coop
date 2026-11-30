# Xion lift (experimental)

The Xion lift links SB's Xion with [SBO Xion](maps/sboxion.md). Its top end stands in SB's Xion (map E04). Its bottom
end stands in SBO Xion (`/Game/SBO_World/Xion_P`). The player places each end where EVE stands with
`coop lift place`. Nothing appears until an end is placed.

The cabin is SB's own: the two Blueprints of the Great Desert end of SB's Xion lift, `BP_WLB10_LiftBody` and
`BP_WLB10_LiftDoor`, with the cable that hangs over Xion's cabin (`Deco/TowerCrane/001_L_SM`). The mod spawns them at
run time. SB's files, levels and save stay as SB ships them. SB's own Great Desert lift is never touched or played.

The module `world.xionlift` is a test tool. It needs the Steam link, a
[co-op save](../players/playing-with-a-friend.md#co-op-saves) and the zSBO_Xion test pak that SBO Xion needs. Its
lines go to `UE4SS.log` as `[StellarCoop][LF]`.

## Commands

| Command | What it does |
| --- | --- |
| `coop lift place` | Places the end of the map EVE is in (Xion: the top, SBO Xion: the bottom) where she stands. The open side of the cabin faces where she looks. Placing again moves that end. |
| `coop lift remove` | Removes the end of the map EVE is in. |
| `coop lift ride` | Presses the lift, as menu_key does in its cabin. |
| `coop lift` or `coop lift status` | The record's file, the two ends, the cabin's pieces, the ride and SB's word for its lift prompt. |

`coop lift place` is refused off a co-op save, outside Xion and SBO Xion, for a guest of an online session, during a
cutscene or a talk, in photo mode, during a warp and while EVE is off the ground. It is also refused when the cabin
would stand within 2 m of any of SB's zone triggers (`SBZoneTriggerActor`). Those triggers start SB's lifts, arrivals
and story moments. The refusal names the trigger.

The two ends are kept per Steam account and co-op save in `coop-lift-<steamid>-<saves><index>.txt`, beside
`coop-settings.txt`. A plain solo save has no record and shows no lift.

## The ride

In the cabin the menu's hint line shows menu_key's name and Operate. menu_key, or View held 1 s on a pad, starts the
ride. The press is refused when the other end is not placed, during a cutscene, a warp or photo mode, on the bike and,
going down, when SBO Xion's own checks refuse (`coop xion`'s co-op save, test pak, rows and busy checks). After a
refused press menu_key opens the co-op menu as elsewhere. The pause tab's way to the co-op menu never presses the lift.

Going down, EVE's move input is held. The gate drops in 2.73 s and the cabin goes down 213.8 cm between 4.27 s and
6.07 s, with SB's sounds of its outside lift at SB's times. SB's black comes at 8.067 s. At 9.067 s the lift asks
SBO Xion's warp to the bottom end (`M.sboxion.enter_at`). These times and distances are those of SB's sequence
`MV_Xion04_OutsideLift_GoingDown_Enter`. In SBO Xion the bottom cabin is spawned at once with the gate down. The gate
rises after 2.83 s, as in SB's arrival sequence, then EVE's input is given back.

Going up is the same with the cabin rising and SB's `GoingUp_Enter` sounds. At 10.667 s the lift asks SBO Xion's way
out (`M.sboxion.leave`), SB's reload of the co-op save. Back in SB's Xion the top cabin is spawned under SB's black,
EVE is put on its floor and the gate rises.

When SBO Xion refuses the warp, or the map does not change within 20 s going down (40 s for the reload going up),
the cabin goes back to its place. The gate rises and a notice says the lift went back. A map change that is not the
lift's own (a fast travel, a death) ends the ride there with EVE's input given back. In an online session each player rides alone on their own lift, as with `coop xion`.

`coop off` ends a ride with EVE's input given back and removes the cabin.

## Files

| File | Holds |
| --- | --- |
| `mod/StellarCoop/Scripts/world/xionlift/data.lua` | The paths, offsets, times and distances, each with where it was read |
| `mod/StellarCoop/Scripts/world/xionlift/spot.lua` | The record per account and co-op save |
| `mod/StellarCoop/Scripts/world/xionlift/lift.lua` | Placing, the cabin near EVE, the press and the rides, with no engine call |
| `mod/StellarCoop/Scripts/world/xionlift/engine.lua` | The game calls |
| `mod/StellarCoop/Scripts/world/xionlift/commands.lua` | `coop lift` |

The module reads SBO Xion through `M.sboxion` (`can_enter`, `enter_at` and `leave`). Its shared lines are one tick
and one hint in `main/pass.lua`, one frame call in `main/frame.lua`, one press in `main/keys.lua` and `main/input.lua`
and one stop in `main/commands.lua`.

## Tests

`tests/lua/world/xionlift/lift_test.lua` runs the logic over a fake engine: placing and its refusals, the cabin near
EVE, both rides with their steps, the arrivals, the way back after a refusal and `coop off`.
`spot_test.lua` checks the record. `xionlift_test.lua` checks `coop lift` and the wiring. `wiring_test.lua` checks the
lines in the runtime. `off_test.lua` checks that a failure of this module at load turns this module off alone.
