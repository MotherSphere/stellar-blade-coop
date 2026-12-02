# Weather (experimental)

Each map with a weather region gets its own weather from the clock that drives [day and night](daynight-internals.md):
one real hour is one game day. Every PC computes the same weather from the same clock, so players on one map see the
same spell with no network message. The calendar holds clear days, rain, storms, snow, sandstorms, toxic storms and wind,
plus a dawn mist and a night aurora. Rain or a storm comes on about 1 game day in 6 where rain fits; it lasts 3 to 8
game hours (7.5 to 20 real minutes). Snow comes on about 1 game day in 24, 1 in 12 on Spire 4.

This build runs the calendar and the switches only. Nothing of the weather shows on screen yet: no rain, fog or light
change. `coop weather` and the status lines show what the calendar gives.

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

How it works: [Weather: how it works](weather-internals.md).
