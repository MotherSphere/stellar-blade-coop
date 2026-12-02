# Weather: how it works

The player's side is in [Weather](weather.md). This page covers stage 1: the clock, the calendar, the switches and the
status lines. Nothing is drawn on screen yet. No game address is read or written by the weather in this build. It has
not run in game yet.

The code:

- `native/src/game/worldclock.h` (shared): the clock, the region table, the calendar, the overlays, the bolts, the
  overrides, the forecast and the clock offset, with no Windows types, tested on the build machine;
- `native/src/glue/tick/clock_shared.inc` (shared): the offset in use and `now_ms()`, which the sky and weather parts
  read;
- `native/src/glue/tick/weather_worker_shared.inc` (shared): the one table of overrides, written by the weather's
  worker part, copied by the day/night writer;
- `native/src/world/weather/weather.h`: the state words and the two status lines;
- `native/src/world/weather/weather_worker.inc`: Lua's requests, the log lines and the status lines;
- `mod/StellarCoop/Scripts/core/regions.lua` (shared): the map of each weather region;
- `mod/StellarCoop/Scripts/world/weather/rule.lua`: the lines' parse, solo, the state, the sky bits;
- `mod/StellarCoop/Scripts/world/weather/weather.lua`: the 250 ms pass and the test commands;
- `mod/StellarCoop/Scripts/world/weather/commands.lua`: `coop weather`.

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
- Mist: on a mist region, on a day with no spell over 04:00 to 07:30, when `draw(.., 5) mod 3 == 0`. It rises from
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
weather bench                   not built yet: one log line
```

`set` puts a test override on the region of the last `want`; it is refused with a log line while that region is 127.
`coop-link.log` gets `weather: <state> in <region>` at each new state or region, one line per `set` and one per `clear`
that took a test spell away.

## The status lines

The worker writes two lines into `coop-status.txt`, again after each request and at most every 250 ms:

```
wx=on r=xion k=storm a=0.750 w=0.525 m=0.000 au=0 bolt=170000123,2500,1029 src=steam cal=1
wxf=desert:sand:1763380920:1763381370;halls:rain:1763384000:1763385000
```

`wx=` gives the state, the region, the kind, its amount, the wind, the mist, the aurora, the last bolt (its window
number, its age in ms, its distance in metres; 0,0,0 for none), the clock's source (`pc` or `steam`, or `test` or
`server` where an override covers `t`) and the calendar. `wxf=` gives every region's next two spells inside the next
120 real minutes, in UTC seconds. Both stay out of the `link:` lines of `UE4SS.log`.

## The state

`world/weather/weather.lua` runs in the 250 ms loop after day and night. It reads EVE's map when her address changes,
finds its region in `core/regions.lua` and decides the state with `Rule.state`. The first case that matches wins:

| Case | State |
| --- | --- |
| No region on this map | `none` |
| Day and night's reason is `Boss Challenge`, `training room` or `SBO lobby` | `down` |
| `weather=off` in solo | `off` |
| Day and night's reason is `photo mode` or `another player's pause` | `held` |
| Day and night's reason is `pinned`, `Night Operation` or `match hour` | `still` |
| Anything else | `on` |

Talks and cutscenes are no input: the weather keeps running through them. The module asks `weather want` only when the
line changes. The want carries `exposed 0` in this build. Its export `M.weather` gives `now()` (the parsed `wx=` line)
and `sky_bits()`, which gives `wx` (true while `on` or `held`) with the region's index. Day and night puts both in its sky request.
With the weather module off, day and night sends 0 and 127.

## The solo rule

Solo is `Rule.solo`: no member linked (hosting with nobody linked counts), no match, no realm join (false until a realm
module exists). `weather=off` and `daynight=off` count in solo only. When an online session, a match or the realm
starts with one of them off, `UE4SS.log` gets one line and the screen one notice ("Weather and day/night stay on in an
online session"). When solo ends, Lua asks `weather clear` once, so a test spell never outlives solo.
