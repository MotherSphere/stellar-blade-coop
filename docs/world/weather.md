# Weather (experimental)

Each map with a weather region gets its own weather from the clock that drives [day and night](daynight-internals.md):
one real hour is one game day. Every PC computes the same weather from the same clock, so players on one map see the
same spell with no network message. The calendar holds clear days, rain, storms, snow, sandstorms, toxic storms and wind,
plus a dawn mist and a night aurora. Rain or a storm comes on about 1 game day in 6 where rain fits; it lasts 3 to 8
game hours (7.5 to 20 real minutes). Snow comes on about 1 game day in 24, 1 in 12 on Spire 4.

This build draws rain. The other kinds run in the calendar only: nothing of them shows on screen yet. `coop weather`
and the status lines show what the calendar gives.

## Rain

When rain comes the sun and the sky light get dimmer and the fog thickens and turns grey. Rain falls around the camera
with splashes. Drops run on the screen. On the halls and in Matrix XIII the map's own fog thickens instead. Photo
mode keeps the rain in the picture and hides the drops on the screen. Rooms, caves and labs keep their own light.

The rain has no roof test yet: it falls the same under a bridge or in a room. When you see rain where a roof should
stop it, write down the map and the place (a screenshot helps) and send it in. Those reports become the covered boxes
of the next build.

The falling rain needs a change to the asset keep that is not in this build: until then `UE4SS.log` says
`weather: /SkyCreatorPlugin/Effects/SC_WeatherFX_System.SC_WeatherFX_System not kept: no falling rain` and only the
light, the fog and the drops on the screen show.

The regions:

| Region | Maps |
| --- | --- |
| `wasteland` | The Wasteland |
| `desert` | The Great Desert |
| `eidos7` | Eidos 7 |
| `eidos9` | Eidos 9 |
| `xion` | Xion and SBO Xion |
| `matrix11` | Matrix 11 |
| `spire4` | Spire 4 (storms without rain) |
| `nikke` | The two NIKKE minigame maps |
| `matrix13` | Matrix XIII |
| `halls` | The five hall lobbies (no rain or snow in the Station and the Foyer) |

The Nest, the labs, the ending, the beach, the FFA arena and the title screen have no region. They never get weather.

## Settings

`weather=on` (Options, Display, Weather) is the default. `weather=off` keeps the sky clear in solo only. In an online
session, a match or the realm the weather stays on, as does day and night. When one starts with `weather=off` or
`daynight=off`, one notice says so: "Weather and day/night stay on in an online session."

## Commands

| Command | What it does |
| --- | --- |
| `coop weather` or `coop weather status` | The weather here: its state, region, kind, amount, wind, mist, aurora and the clock's source. |
| `coop weather forecast` | Every region's spells in the next 120 real minutes, in local time. |
| `coop weather set <kind> [hours]` | A test spell on this map's region: `clear`, `rain`, `storm`, `snow`, `sand`, `toxic` or `wind`, for 1 to 24 game hours (4 by default). Solo only. |
| `coop weather clear` | The test spells taken away. Solo only. Leaving solo clears them too. |
| `coop weather bench` | A frame time test of 12 minutes: clear, rain, storm, snow, sand and toxic, 2 minutes each (1 to ramp in, 1 measured). Stand still. Each kind writes one line in `UE4SS.log`: `weather bench: rain frame p50 16667 us p95 17012 us p99 33340 us, 3598 frames`. Solo only; it stops when solo ends. |

How it works: [Weather: how it works](weather-internals.md).
