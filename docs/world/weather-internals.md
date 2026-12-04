# Weather: how it works

The player's side is in [Weather](weather.md). This page covers the clock, the calendar, the switches, the status lines,
the rain, the frame time bench and the parts of the later stages. Rain has not run in game yet.

The code:

- `native/src/game/worldclock.h` (shared): the clock, the region table, the calendar, the overlays, the bolts, the
  overrides, the forecast and the clock offset, with no Windows types, tested on the build machine;
- `native/src/glue/tick/clock_shared.inc` (shared): the offset in use and `now_ms()`, which the sky and weather parts
  read;
- `native/src/glue/tick/weather_worker_shared.inc` (shared): the one table of overrides, written by the weather's
  worker part, copied by the day/night writer;
- `native/src/world/weather/weather.h`: the state words and the two status lines;
- `native/src/world/weather/weather_worker.inc`: Lua's requests, the log lines and the status lines;
- `native/src/world/weather/weather_game.inc`: the toxic storm's damage clock on the game thread and its job on SB's
  logic thread;
- `native/src/world/weather/effect_job.h`: the weather's copy of the shared fight's effect start and job push;
- `mod/StellarCoop/Scripts/world/weather/toxic/toxic.lua`: when a toxic storm can hurt EVE, her exposure, the notice;
- `mod/StellarCoop/Scripts/world/weather/ui/notice.lua`: the notices' texts and the Xion notices;
- `mod/StellarCoop/Scripts/world/weather/ui/forecast.lua`: the forecast's rows and the Online page's block;
- `mod/StellarCoop/Scripts/core/regions.lua` (shared): the map of each weather region;
- `mod/StellarCoop/Scripts/world/weather/rule.lua`: the lines' parse, solo, the state, the sky bits;
- `mod/StellarCoop/Scripts/world/weather/weather.lua`: the 250 ms pass and the test commands;
- `mod/StellarCoop/Scripts/world/weather/commands.lua`: `coop weather`;
- `mod/StellarCoop/Scripts/world/weather/rain/rain.lua`: the falling rain and the screen drops;
- `mod/StellarCoop/Scripts/world/weather/air/engine_fog.lua`: the fog of the engine maps;
- `native/src/world/daynight/weather_light.h`: the weather's factors on one env element, used by the day/night writer;
- `native/src/game/frametime.h` (shared): the percentiles of the last 4096 frame spacings.

## The clock

The clock is day and night's: `t` is UTC ms plus the clock offset, the game day `floor((t - 120000) / 3600000)`, the hour
`24 * (((t - 120000) mod 3600000) / 3600000)`. The offset comes from Steam's server time
(`SteamAPI_ISteamUtils_GetServerRealTime`, an optional export of `steam_api64.dll` resolved in `link/steam.h`). The link
worker reads it every 60 s in whole seconds. `worldclock::next_offset` uses a measure above 3 s, keeps one of 1.5 s or
more while an offset is in use and drops one under 1.5 s. `worldclock::Offset::step` moves the offset in use toward it
by at most 250 ms a real second, on the game thread. `coop-link.log` gets `clock: steam, offset <ms> ms` or
`clock: pc, offset 0 ms` when the source changes. A PC 3 s off sits 0.05 game hours away from the others: a ramp moves
2 % in that time.

## The calendar

`kRegionTable` gives each region its weights out of 48 game days (clear, rain, storm, snow, sand, toxic, wind) and
whether it gets the mist and the aurora. Its index is the region number of the requests. `core/regions.lua` holds the
same names in the same order; `tests/tools/regions_test.py` checks that.

| Region | Clear | Rain | Storm | Snow | Sand | Toxic | Wind | Mist | Aurora |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 `wasteland` | 34 | 6 | 2 | 2 | 0 | 2 | 2 | yes | yes |
| 1 `desert` | 34 | 0 | 0 | 0 | 8 | 2 | 4 | no | yes |
| 2 `eidos7` | 36 | 6 | 2 | 2 | 0 | 0 | 2 | yes | yes |
| 3 `eidos9` | 36 | 6 | 2 | 2 | 0 | 0 | 2 | yes | yes |
| 4 `xion` | 36 | 6 | 2 | 2 | 0 | 0 | 2 | yes | yes |
| 5 `matrix11` | 34 | 6 | 2 | 2 | 0 | 2 | 2 | yes | yes |
| 6 `spire4` | 38 | 0 | 2 | 4 | 0 | 0 | 4 | yes | yes |
| 7 `nikke` | 40 | 6 | 2 | 0 | 0 | 0 | 0 | no | no |
| 8 `matrix13` | 34 | 0 | 0 | 0 | 6 | 4 | 4 | no | no |
| 9 `halls` | 40 | 6 | 2 | 0 | 0 | 0 | 0 | no | no |

Every draw is `draw(day, region, salt)`: splitmix64 of `day * 2^32 + region`, then of the salt, then of `kCalendar`
(1). Integers decide each draw. Doubles only shape the ramps, so every x64 PC gets the same bits.

- A day's spell: its kind from the weights at `draw(.., 1) mod 48`; its start hour `draw(.., 2) mod 24`; its length
  `3 + draw(.., 3) mod 6` game hours for rain, storm, snow and wind, `2 + .. mod 4` for sand, `2 + .. mod 3` for toxic;
  its peak 0.5 to 0.8 for rain, 1.0 for storm and toxic, 0.6 to 1.0 for snow and wind, 0.8 to 1.0 for sand.
- The amount ramps up over the first game hour and down over the last one. A spell may cross midnight: the value at
  `t` looks at the spells of the day and of the day before.
- Wind rides other kinds: 0.7 in a storm, 1.0 in a sandstorm, 0.4 in snow, scaled by the ramp.
- Mist: on a mist region, on a day with no spell over 04:00 to 07:00, when `draw(.., 5) mod 3 == 0`. It rises from
  04:00 to 05:00, holds to 06:00 and falls by 07:30.
- Aurora: on an aurora region, on a night with no spell over 22:00 to 02:00, when `draw(.., 6) mod 8 == 0`.
- Bolts: real time in 10 s windows. A window holds a bolt when `draw(window, region, 7) mod 4 == 0`, at
  `(h >> 8) mod 8000` ms into it, 300 to 3000 m away, counted only while a storm's amount is 0.6 or more. Thunder
  follows after `metres / 343` s, held between 1 s and 5 s (`thunder_ms`).

A change of `kCalendar` or of a weight is a wire change: it bumps `kProtocol`. Protocol 30 brings calendar 1.
`tests/native/game/worldclock_test.cpp` pins 20 spells, so a refactor that changes a draw fails.

## Overrides

`worldclock::Overrides` holds up to 32 entries `{region, from_ms, to_ms, kind, peak, ramp_ms, src}`. The newest entry
that covers `t` (its ramp out included) wins. It glides over `ramp_ms` from the calendar's value and back to it: the
same kind blends its amount, another kind passes through 0 at half way. A 33rd entry drops the oldest. This build fills
it from `coop weather set` only (`src=test`, 60 s ramps, solo only, never saved). The server's lines fill it later
(`src=server`).

## The requests

Lua asks through `coop-request.txt`:

```
weather want <on|off|held|still|none|down> <region 0 to 127> <exposed 0|1>
weather set <clear|rain|storm|snow|sand|toxic|wind> <game hours 1 to 24>
weather clear
weather bench
```

`set` puts a test override on the region of the last `want`; it is refused with a log line while that region is 127.
`coop-link.log` gets `weather: <state> in <region>` at each new state or region, one line per `set` and one per `clear`
that took a test spell away. `bench` starts a new frame time window (below).

## The status lines

The worker writes two lines into `coop-status.txt`, again after each request and at most every 250 ms:

```
wx=on r=xion k=storm a=0.750 w=0.525 m=0.000 au=0 bolt=170000123,2500,1029 src=steam cal=1 tox=0
wxf=now=1763380000;desert:sand:1763380920:1763381370;halls:rain:1763384000:1763385000
```

`wx=` gives the state, the region, the kind, its amount, the wind, the mist, the aurora, the last bolt (its window
number, its age in ms, its distance in metres; 0,0,0 for none), the clock's source (`pc` or `steam`, or `test` or
`server` where an override covers `t`), the calendar and the toxic ticks started on EVE. `wxf=` gives the shared clock's now, then every region's next two
spells inside the next 120 real minutes, in UTC seconds on that clock. Both stay out of the `link:` lines of `UE4SS.log`. From the first `weather bench` of
the run a third line follows: `wxt=p50=16667 p95=17012 p99=33340 n=3598`, the frame time of the window since the last
`weather bench`, in us, with its frame count.

## The state

`world/weather/weather.lua` runs in the 250 ms loop after day and night. It reads EVE's map when her address changes,
finds its region in `core/regions.lua` and decides the state with `Rule.state`. The first case that matches wins:

| Case | State |
| --- | --- |
| No region on this map | `none` |
| Day and night's reason is `Boss Challenge`, `training room` or `SBO lobby` | `down` |
| The kind is `sand` while SB's story sandstorm blows (`air/sand.lua`'s `sb()`), reason `SB sandstorm` | `down` |
| `weather=off` in solo | `off` |
| Day and night's reason is `photo mode` or `another player's pause` | `held` |
| Day and night's reason is `pinned`, `Night Operation` or `match hour` | `still` |
| Anything else | `on` |

Talks and cutscenes are no input: the weather keeps running through them. The module asks `weather want` when the line
changes. While a toxic storm can hurt EVE it asks every second pass (see Toxic storm damage). Its export `M.weather`
gives `now()` (the parsed `wx=` line) and `sky_bits()`, which gives `wx` (true while `on` or `held`) with the region's
index. Day and night puts both in its sky request.
With the weather module off, day and night sends 0 and 127.

## The solo rule

Solo is `Rule.solo`: no member linked (hosting with nobody linked counts), no match, no realm join (false until a realm
module exists). `weather=off` and `daynight=off` count in solo only. When an online session, a match or the realm
starts with one of them off, `UE4SS.log` gets one line and the screen one notice ("Weather and day/night stay on in an
online session"). When solo ends, Lua asks `weather clear` once, so a test spell never outlives solo.

## Rain light and fog

The day/night writer (`world/daynight/sky.h`) draws the weather into each sunlit element of SB's env array when its
sky request carries `wx`. Besides the fields it writes for the hour it now holds six fog fields of the element, each
read from SB's reflection table on build 26123051:

| Field | Offset |
| --- | --- |
| FogDensity | +0x234 |
| FogHeightFalloff | +0x23C |
| FogMaxOpacity | +0x284 |
| StartDistance | +0x28C |
| AerialPespectiveViewDistanceScale (SB's spelling) | +0x3D8 |
| HeightFogContribution | +0x3E0 |

SB's blend sums them with no `bUse` test, so a scaled field scales the view's sum. The renderer's fog constants
(`FUN_142FC1CD0`) copy the view's sum into the map's height fog (`FUN_14331D2B0`, density and falloff times 0.001)
when the map holds a height fog actor and the view's blend gave a result. The two haze fields are not read by that copy;
the writer keeps them at their originals. A covered element (no sun) gets no fog write. Under SB's gated blend the writer
writes nothing, as before. `coop off` puts every field back.

Rain at amount `a` (`weather_light.h`, values to tune in game): sun and directional inscattering times `1 - 0.6a`, sky
light times `1 - 0.25a`, fog colour toward (0.50, 0.55, 0.60) by `0.5a`, density times `1 + 1.5a`, max opacity toward 1
by `0.3a`. Every value it writes stays finite and at 0 or more. Max opacity stays at 1 or under: SB's fog copy does not
clamp it. In photo mode the writer holds the weather of the hold's start along with the hour.

Snow at amount `a`: sky light times `1 + 0.1a`, sun colour times (0.90, 0.95, 1.05) by `a`, fog colour toward (0.80,
0.85, 0.95) by `a`, density times `1 + a`. The dawn mist `m` (the `wx=` line's `m`): density times `1 + 3m`, falloff
times `1 + 2m`, the colour kept. The kinds and the mist add their part to one density factor, so snow and mist at 1
give `1 + 1 + 3` = 5 times the density. The mist works in clear weather too.

Sand at amount `a`: fog colour toward SB's desert fog (0.458, 0.609, 0.124) by `a`, density times `1 + 4a`, max opacity
toward 1 by `a`, AerialPespectiveViewDistanceScale times `1 + a`. Toxic at amount `a`: directional inscattering toward
(0.542, 0.833, 0.704) by `a`, sky light colour toward (0.483, 0.552, 0.348) by `a`, density times `1 + 2a`, colour gain
toward Altess Levoire's (0.73, 1.05, 0.76) by `a`. Two more element fields carry these, read on build 26123051:
`Color_SkyLight` at +0x158 (an FLinearColor that SB's blend sums with no `bUse` test, its A set to 1) and the element's
PostProcessData `ColorGain` at +0x4A0 (+0x430 + 0x70, four floats, W last). SB's post process blend (`FUN_1445031D0`)
counts `ColorGain` only with `bOverride_ColorGain`, bit 0x20 of the byte at +0x430. Where the element has the bit, the
gain moves from its own value; where it does not, from 1 with W at 1. The writer sets the bit while it draws the toxic
gain and leaves the byte's other bits as SB has them. `coop off` and clear weather put the gain and the bit back.

A storm draws rain's light at its amount (a storm's peak is 1.0) plus the flash of its last bolt: sun and sky light
times `1 + 3f`, where `f` is 1 during two 40 ms pulses, at the bolt's moment and 80 ms after it (`flash_at` in
`weather_light.h`). One bolt gives 2 flashes. The calendar allows one bolt per 10 s window, so flashes stay under 3 a
second. The writer looks up the region's next bolt at each pass (`worldclock::window_bolt` in this window and the next,
a storm of 0.6 or more at that moment). `Sky::flashing(now)` is true from that moment for 120 ms and until a pass has
drawn the unlit values back; `sky_tick` runs a pass each frame while it is true, as during a glide. A held sky (photo
mode) draws no flash, even when the hold starts inside a pulse.

## The falling rain

`rain/rain.lua` spawns `/SkyCreatorPlugin/Effects/SC_WeatherFX_System` and the prologue's screen drops
`NS_B_CameraEnv_Rain_01` once on the root of the player camera manager. SB's camera-particle removal walks only the
camera component's children, so it leaves them alone. At spawn it sets the values SB set on the Eidos 7 component
(spawn radius 1000, precipitation spawn radius 600, max view distance 4000, rain gravity -1000 to -1200, lifetime 0.3 to
0.6, size 0.2 to 0.4, length 10 to 20, wind direction 60, speed 4, snow rates 0). Each pass sets `Rain Spawn Rate` to
4000 times the amount, `Rain Distant Spawn Rate` and `Rain Splash Spawn Rate` to 2000 times it: SkyCreator's own
`RainSpawnRateMax` defaults, which no placed actor changes. A change under 0.02 writes nothing. Niagara's user
parameter store maps the bare name to `User.<name>`.

Snow uses the same system. At spawn it also sets the snow values SB set on the Eidos 7 component (gravity -100 to
-200, turbulence 100, size 1 to 2). In snow `Snow Spawn Rate` is 2000 times the amount and `Snow Distant Spawn Rate`
1000 times it (SkyCreator's `SnowSpawnRateMax` +0x7B0 and `SnowDistantSpawnRateMax` +0x7B4 defaults, constructor
`FUN_1414E9CF0` at 0x1414EA02C and 0x1414EA036); the rain rates are 0. A spell has one kind. When the kind changes, the
old kind's rates fall by a quarter of their last value each pass (1 s) while the new kind's come at once. The screen
drops show in rain only. The wind `w` sets `Wind Speed` to `4 + 8w` on a change of 0.05 or more.

The rate fades over 1 s (4 passes) when the state stops drawing or starts again. A new world or a Lua load starts at the
current amount. Photo mode hides the screen drops. `coop off` destroys both systems.

The asset keep (`core/keep.lua`, `game/keep.h`) takes paths under `/Game/`, `/Engine/` and `/SkyCreatorPlugin/`
(`Keep.ROOTS`, `kRoots`), so it asks for the SkyCreator system like any other kept path. Two reads in Ghidra are still
open for that mount. The first is whether SB's async loader (`FStreamableManager::RequestAsyncLoad`, called by
`glue/tick/keep_game.inc`) resolves a `/SkyCreatorPlugin/` package. The second is whether the keep's soft path find
finds the loaded object. The `not kept: no falling rain` line stays as the fallback when `o.asset` returns nothing.

## Lightning and thunder

`storm/storm.lua` reads the `bolt=<n>,<age ms>,<metres>` field of the `wx=` line. A counter it has not seen spawns
`NS_A_LightingStrike_1` (even counters) or `_2` (odd ones) with `SpawnSystemAtLocation` at the bolt's distance from the
camera, at the camera's height, in the heading `(n * 2654435761) mod 360` degrees. No strike in a held sky or for a bolt
older than 1 s (a Lua load during a storm). The strike is destroyed after 8 passes (2 s). Thunder plays once, as a 2D
sound, when the age passes `thunder_ms` (metres / 343 s, held between 1 and 5 s, the same rule as `worldclock.h`):
`AMB_Thunder_Close_Cue` under 800 m, `AMB_Thunder_Mid_Cue` under 1800 m, `AMB_Thunder_Far_Cue` beyond, all under
`/Game/Sound/World/Ambient/Thunder/`. A counter first seen past its delay plays nothing. `weather.lua` passes a storm's
amount to the rain parts as rain, except on a `dry` map of `core/regions.lua` (Spire 4). The heavy rain loop with
thunder (`F02_Amb_Rain_Heavy_Thunder_01_Cue`) comes with the rain sounds of the roof rule's build.

## EVE in the rain

`rain/wet.lua` spawns SB's `BP_RainAreaVol` (a box with begin and end overlap events) on EVE and attaches it to her
while she is exposed to rain of 0.2 or more. Its overlap sets her Blueprint's `IsInsideRainVol`, which goes with her
`BodyRainSplashFX` and her `RainHaptic` component. No native code reads that flag (`IsInsideRainVol` is not a string of
the exe), so its effect is only known in game. Her loop `EVE_SE_Rain01_Loop_Cue` plays with the volume. Under cover,
in a stopped state or under 0.1 both go. If the flag, read by reflection, stays false for 8 passes (2 s) after the
volume came, the volume goes for the rest of the run and `NS_A_BodyRainSplash_1` is attached to her `Mesh` in its
place, with one log line. SB has no wet-skin value on EVE.

Rain rings: `GlobalMaterialParameterCollection.WaterSurfaceRainOffset` (default 0) follows the amount and falls back by
1/1200 a pass (5 real minutes from 1 to 0). It is written on a change of 0.01 or more. The collection's own value is
read before the first write of a world and put back at `coop off`. The exe holds no literal of that name, so no
native code writes it by name; a Blueprint or a name from config data cannot be ruled out in Ghidra.

## The roof rule

Not in this build. The covered test (`Rule.covered`: the native `seen` field, the boxes of `data/cover.lua`, SBO
Xion's indoor places) comes with SBO Xion's next door build. Until then `covered` is false everywhere.

## Engine maps

On a map whose `core/regions.lua` row says `engine` (the halls, Matrix XIII) there is no SB env array to write.
`air/engine_fog.lua` finds the map's `ExponentialHeightFog` once a world, keeps its `FogDensity` and sets it through
`SetFogDensity` to the original times `1 + 1.5a`, on a change of 0.02 or more. It puts the original back at amount 0
and at `coop off`. A new world drops the old component with its world.

## Wind

`air/wind.lua` writes `MPC_WindParam.WindStrength` = `w` and `MPC_MW_Wind.WindIntensity` = `1 + w` (both under
`/Game/Art/BG/MasterMaterial/Master_MPC/`) through `UKismetMaterialLibrary.SetScalarParameterValue`, on a change of 0.05
or more, one write each a pass (4 a second at most). A new world's collections start at the asset defaults, so the
wind is written again there. Stopped or at `coop off` it writes the defaults back: `WindStrength` 0, `WindIntensity` 1.
The exe holds no name of these collections or parameters, so no native code writes them; a Blueprint writer cannot be
ruled out in Ghidra. Above 0.6 `AMB_Howling_Wind_Cue` (`/Game/Sound/World/Ambient/`) plays as a 2D sound, spawned
again when its component is gone; at 0.6 or under it stops.

## SkyCreator clouds

`air/clouds.lua` lists the world's `SkyCreator` actors through the class hash once a world (again after `coop off`).
For each it saves the cloud block: `WeatherSettings` (+0x838) holds what SB applied, its `VolumetricCloudSettings` at
+0x70 (26 fields, 0x8C bytes, `LowCloudCoverage` first, `HighCloudCoverage` at +0x20). A creator listed before and
still valid keeps its saved block when EVE respawns in the same world. In rain, a storm, snow or a sandstorm at amount
`a` it calls `SetVolumetricCloudSettings` (thunk 0x1414FBCF0, setter 0x1414EDFC0, which returns early when the cloud
component +0x2E8 or its material +0xB68 is null) with the saved block and `LowCloudCoverage = orig + (1 - orig) *
0.7a`. It calls on a change of 0.05 or more, once a second at most. Clear weather, a stopped state and `coop off` call
it with the saved block.

It never calls `UpdateSettings`: with the placed preset flag set that puts SB's preset weather back. `UpdateSettings`
runs on its own from the vtable slot that is `OnConstruction` (called from `AActor::ExecuteConstruction` at spawn or
when construction runs again), not each frame. Day/night's `SetTime` (exec 0x1414F8560) stores the hour at +0x834 and
calls `FUN_1414F4F20`, which calls no weather or cloud setter. A SkyCreator streamed in after the list is made gets no
clouds. A Lua reload in bad weather saves the thickened block as SB's.

## Aurora

`aurora/aurora.lua` reads the `au` field of the `wx=` line (or `coop weather aurora`'s test, Lua only, solo only, never
saved, cleared by `coop weather clear` and the end of solo). It adds SB's aurora curtain
`/Game/Art/BG/Actor/Nature/Aurora/001_A_SM` (610 m x 4917 m x 300 m, pivot at its base, no collision, no shadow, default
material `001_A_MI2`, Translucent and Unlit) as one `StaticMeshComponent` of ours. The keep holds the mesh and its
material. It goes on day/night's sky host (its export's `sky_host()`): the first dome's actor on a real sky, Xion's
night dome's actor on a painted one, else the first SkyCreator. It is made at the first aurora night of a host and
tagged `SBO_Aurora`, so a Lua reload finds it. A new host (a new world, a dome's sublevel gone and back) is searched
again. The old host's component is destroyed then, so hidden ones never pile up. `sky_host()` returns only a valid
actor: the parts it reads are looked at again only every 2 s, a freed host is never called. A host where it cannot be
made gets one log line and no retry until the host or EVE changes.

Its transform is absolute (`USceneComponent.SetAbsolute`, natives table entry 0x14664BC50): a dome's scale of 350 to
25000 would stretch it. `K2_SetWorldLocationAndRotation` (0x14664BBC0) and `SetWorldScale3D` (0x14664BCB0) put it
5.5 km from EVE on world +X and 1.2 km above her, yaw 0, pitch 6, scale (1, 4.53, 8.97). These are SB's values for
`001_A_SM2_8` in `C05_ENV_Ending_Night`, read from that level's origin and reused as an offset from EVE: the curtain
stays on the map's +X side whichever way she or the camera faces. It moves after EVE each time she is 20 m from where
it was placed.

The star layer is opaque. On the Wasteland its sphere is 14.3 km in radius, while the curtain's far ends are 12.4 km
from EVE. On a dome host the wiring reads the sphere once a host: the root's `K2_GetComponentLocation` (entry
0x14664BB30) and its `RelativeScale3D` (offset +0x154) times 4096, the bounds radius of SB's dome mesh `001_A_SM`
(and `001_A_SM1` in E04), with the smallest of the three scales. The offset and the scale are then multiplied by
`k = clamp((R - d - 500 m) / 12.4 km, 0.3, 1)`, d being EVE's distance from the sphere's centre across the ground. The
curtain keeps its size on screen. The other domes (41 to 1024 km) keep `k = 1`. A SkyCreator host has no sphere read.

The calendar's `au` turns on at 22:00 and off at 02:00 with no ramp, when the star fade is already 1. A Lua ramp r
goes from 0 to 1 over 60 s while the aurora runs, back to 0 over 60 s once it stops (0.25/60 a 250 ms pass). The
curtain shows while r, the state draws (not `stopped`) and day/night's star fade (its export's `stars()`, 0 at -4
degrees, 1 at -8) give a value above 0. Its own dynamic material instance gets `Intensity = 100 * fade * r` and
`Opacity = fade * r` on a change: 100 and 1 are `001_A_MI2`'s own values. EVE's place is read only after those checks
pass. The parent `001_A_MM` lists only `EmissiveColor` and `WorldPositionOffset` as connected pins, so which of the
two reaches the screen is not proven from the pak. Never on an engine map. `coop off` removes the component.

## Sandstorm

`air/sand.lua` spawns `NS_A_AirThickDust_01` (`/Game/Art/FX/Enviroment/Common/`) and `NS_SandWind_01`
(`/Game/Art/FX/Enviroment/Matrix_XI/`) once on the camera manager's root, as the rain part does. Their spawn rates are
their asset defaults times the amount: `SpawnRate` 6, `Particles_SpawnRate` 40, `Mesh_SpawnRate` 2, written on a change
of 0.02 or more. `AMB_E05_Sandstorm_Cue` (`/Game/Sound/World/Ambient/E05/`) plays as a 2D sound. Stopped, covered or at
0, both systems and the sound go. A new camera root drops the old systems.

SB's story sandstorm in the Great Desert is the env volume `Base_FogArea` of `E05_ENV_VOL`. It is active by default.
`MV_WLB20_SandtowerOn` turns its `bActiveVolume` (+0x320) off and turns `Base_FogArea_AfterFog` on. In the `desert`
region the part finds `Base_FogArea` once a world with `StaticFindObject` and reads its `bActiveVolume` every 2 s. While
it reads true and the kind is `sand`, `Rule.state` gives `down` with the reason `SB sandstorm`: no weather light, no
dust. A missing volume or a read that raises gives one log line and no stand-down in that world.

## Toxic storm look

`air/toxic_look.lua` plays `AMB_Lab_WavveBattle_Gas_Cue` (`/Game/Sound/World/Ambient/AltesLab/`) as a 2D sound during
a toxic storm, spawned again when its component is gone. `EVE_SE_Stepin_PoisonZone` (`/Game/Sound/Character/FootSteps/`)
plays once when EVE goes from covered to exposed in it. While she is exposed it writes `MPC_ScreenNoiseParam`
(`/Game/Art/FX/MPC/`) `NoiseMult` = `a` and `VignetteBlend` = `0.5a` on a change of 0.05 or more. Covered, stopped and
`coop off` write the asset defaults back: `NoiseMult` 1, `VignetteBlend` 0. The exe holds no name of this collection or
its parameters, so no native code writes them; a Blueprint writer cannot be ruled out in Ghidra. The grain shows only
where a post process material reads the collection.

## Toxic storm damage

Lua (`toxic/toxic.lua`) counts a toxic storm as running while the state is `on` or `held` and the `wx=` line gives kind
`toxic` with an amount above 0. While one runs, `weather.lua` sends `weather want <state> <region> <exposed>` every
second 250 ms pass, with exposed 1 when no roof covers EVE (the roof rule is not in yet, so 1 everywhere). The link
writes one queued request a pass: a want every pass would keep the other modules' requests waiting. Each time a storm
starts where she is, one log line and one notice: `toxic: a toxic storm in <region>, notice shown`.

The worker hands the game thread the toxic amount (0 unless the state is `on` or `held`) and the exposure with its
time. Each frame on the pinned build `weather_game.inc` runs `weather::toxic::due()` (`weather.h`): armed at amount
0.5, disarmed under 0.4, one tick every 2000 ms. A hold keeps the clock armed, so leaving photo mode does not tick at
once. No tick while EVE is covered, while the exposure is older than 1500 ms (Lua stopped), while SB's theater plays
(`theater=`), while the dialogue box is open (the UI root's dialogue widget, block result +0x6a0 below 0), in photo
mode (the photo manager's +0x38) or while SB holds a pause tag. There is no HP condition.

A due tick pushes one job on SB's logic list with `FUN_141af4b70(nullptr, job, 0)`, the way the shared fight arms its
own: in net mode 0, once the logic turn moved since the last push, once no logic task is in flight (logic +0x5c0) or
500 ms later. SB's drain looks the turn key up without the lock (the same for the fight's push). Four job objects take
turns and are never freed. Each push carries a new generation: a job of an older one, or one SB runs twice, does
nothing. In the logic turn the job reads EVE's logic actor (`FUN_141ad7d90`), skips her pending death (+0x414) and
starts SB's `LV_FireZone_Damage` (EffectTable 7000013) on her with `FUN_141ad1af0`. The effect context (filled by
`FUN_141acb6f0`) keeps the row's 0.01 s life and sets the value to -1.0: MaxHPRate takes value / 100 x MaxHP, so 1 %.
The same call starts `HitImpactTiny_Poison` (6100025), the tiny poison hit show, while `kToxicShow` is on. SB's own
death code runs when HP reaches 0. NoDamage and NoDamageNoHit refuse the drop. FinalHPDamageReduceRate cuts it.

The `wx=` line ends with `tox=<n>`, the ticks started since the DLL loaded. `coop-link.log` says `toxic: hurting` when
ticks may run and `toxic: stopped (<reason>)` when they stop: `calm`, `covered`, `stale exposure`, `no EVE`,
`pending death`, `scene`, `talk`, `photo mode`, `paused`, `fault` or `coop off`. A fault on either thread turns the
toxic damage off for the run with one line `toxic fault ...`. After `coop off` no job is pushed. A job still queued then
does nothing.

## Forecast and the Xion notices

Lua reads `wxf=` with `Rule.forecast` at each pass. `Forecast.rows` keeps her region first, then the regions of the
members past the handshake, each once, with the first two spells of each. A member's region comes from her ghost's map
(`online.partner`'s puppet for slot 0, `ghost_of` for the others) through `core/regions.lua`. With the partner module
off no member has a map. The `forecast` export turns the rows into a block in the menu's words; `main/input.lua` hands
it to the Online page, which puts it in Display after Sky. A spell that already runs shows its end only. The times
are `os.date('%H:%M')` of the UTC seconds: the PC's local time. Whether a spell runs or comes is measured against
the line's `now=`, never against `os.time`. The 10 minutes of the notices below use the same `now=`. On a PC whose clock
is wrong the shared clock carries the Steam correction. `coop weather forecast` prints the same rows with the
native kind words.

The Xion notices are a part of the pass (`ui/notice.lua`). A new map of the `xion` region (`e04` or SBO Xion's
`xion_p`) is an arrival: a loading screen in between and the same map again are not. The arrival's notice names the
next spell of the region (running or coming) or calm. It waits while the state draws nothing (`off`, `none`, `down`)
or the `wxf=` line is missing, as long as she stays on that map. While she stays, a spell that starts within 10 real
minutes gets one notice, once per start time. This holds for a spell that starts while another one runs. A spell named by the arrival inside its 10 minutes gets no second one.
Each notice writes one line, `weather: xion notice at arrival: rain at 14:05` or `weather: xion notice: rain at
14:05`. `coop off` forgets the map: the next pass in Xion is an arrival.

## Ground snow and wet ground

Left out. A scan of the master materials and the BG material instances found `MPC_MW_Winter` read only by two
`MTL_MW_General` masters that no scanned material uses. `MPC_Weather` (a plugin demo collection) is read only by
`M_PalmTree`, for its wind. No ground material of the open maps reads `MW_Winter` or `WetSurface`.

## Frame time and the bench

`coop_tick` adds the spacing of its calls (under 1 ms counts as a second Lua loop's call in the same frame and is left
out) to two windows of `game/frametime.h`, behind a lock it never waits on. The native tick line of `coop-link.log`
gains `frame p50 .. us p95 .. us p99 .. us` for its 60 s. `coop weather bench` sets each kind for 2 game hours, waits 60
s for the override's ramp, asks `weather bench` (the second window starts again), then after 60 s more logs the `wxt=`
numbers for that kind. The budget for a full storm against clear at the same spot is p50 +0.5 ms and p95 +1.0 ms.
