# Weather (experimental)

Each map with a weather region gets its own weather from the clock that drives [day and night](daynight-internals.md):
one real hour is one game day. Every PC computes the same weather from the same clock, so players on one map see the
same spell with no network message. The calendar holds clear days, rain, storms, snow, sandstorms, toxic storms and wind,
plus a dawn mist and a night aurora. Rain or a storm comes on about 1 game day in 6 where rain fits; it lasts 3 to 8
game hours (7.5 to 20 real minutes). Snow comes on about 1 game day in 24, 1 in 12 on Spire 4.

This build draws rain, storms, snow, wind, the dawn mist, sandstorms, toxic storms and the aurora. A toxic storm hurts
EVE. `coop weather` and the status lines show what the calendar gives.

## Rain

When rain comes the sun and the sky light get dimmer and the fog thickens and turns grey. Rain falls around the camera
with splashes. Drops run on the screen. On the halls and in Matrix XIII the map's own fog thickens instead. Photo
mode keeps the rain in the picture and hides the drops on the screen. Rooms, caves and labs keep their own light.

The rain has no roof test yet: it falls the same under a bridge or in a room. When you see rain where a roof should
stop it, write down the map and the place (a screenshot helps) and send it in. Those reports become the covered boxes
of the next build.

In the rain EVE gets wet: SB's own rain volume follows her, which should turn on her body splash and the rain haptics
as in Eidos 7's flooded quarter. Her rain sound plays with it. Rain rings show on water, then fade over 5 real minutes
after the rain stops. If the volume does not set her rain flag within 2 s, `UE4SS.log` says so once. SBO then puts SB's
splash effect on her instead.

The falling rain comes from SB's SkyCreator weather plugin. The asset keep now takes its `/SkyCreatorPlugin/` paths.
That SB's loader finds and holds an asset under that mount has not been checked in the game code yet. If it does not,
`UE4SS.log` says `weather: /SkyCreatorPlugin/Effects/SC_WeatherFX_System.SC_WeatherFX_System not kept: no falling rain`
once. Then only the light, the fog and the drops on the screen show.

## Storms

A storm is heavy rain with lightning. About once every 40 s a bolt strikes 300 m to 3 km away. The sky flashes twice
in 120 ms, at the same moment on every PC, then thunder follows 1 to 5 s later: a close, middle or far thunder sound by
the bolt's distance. Each player sees the bolt in another place around their own camera. In photo mode the sky does not
flash and no bolt shows. On Spire 4 a storm brings lightning and thunder with no rain.

## Snow, wind and mist

In snow the sky light gets a little brighter, the sun turns colder and the fog thickens and turns pale blue. Snow falls
around the camera from the same SkyCreator system as the rain. When a rain spell ends and a snow spell starts, the rain
fades out over 1 s while the snow comes. The ground does not turn white: no ground material of the open maps reads SB's
winter switch.

Wind bends grass and foliage on the maps whose materials read SB's wind values. It also slants the falling rain and
snow. Above a wind of 0.6 a howling wind sound plays. Storms, sandstorms and snow bring wind of their own.

On the regions with a dawn mist the fog gets 4 times denser and hugs the ground between 04:00 and 07:30, strongest
from 05:00 to 06:00.

## Aurora

On about 1 night in 8, from 22:00 to 02:00 with no spell over that time, an aurora shows on the Wasteland, the Great
Desert, Eidos 7, Eidos 9, Xion, Matrix 11 and Spire 4. It is SB's own aurora curtain from the Nest's night ending: 22 km
long, 2.7 km tall, 5.5 km from EVE. It always stands on the same side of the map, along the map's X axis, whichever
way she looks: turn around to find it. It fades in over a minute when the aurora starts and out over a minute when it
ends. It also follows the stars, so it shows only in a dark sky. It follows EVE as she moves. On the Wasteland it
gets smaller away from the middle of the map, so it stays inside the night sky. There is none on the halls or in
Matrix XIII. Spire 4's Area 08 already has SB's own aurora at any hour: SBO adds one more on its nights.

To see one without waiting for the calendar, in solo on one of those regions: `coop daynight hour 23`, then
`coop weather aurora`. The same word again, `coop weather clear` or the end of solo takes it away. It shows only on
those regions: it follows EVE to another of them, never to NIKKE, a hall or Matrix XIII. This build is untested in
game: which of the material's two values (`Intensity`, `Opacity`) fades it on screen is not proven yet, so both are
written. If the curtain looks too faint, too strong or flat, say so with the map and a screenshot.

## Sandstorms and toxic storms

In a sandstorm the fog turns the yellow of SB's desert fog and gets 5 times denser. Thick dust and sand wind blow
around the camera with the Great Desert's sandstorm sound. Matrix XIII has no SB light array: there only the dust and
the sound show. While SB's own story sandstorm blows in the Great Desert (before the sand tower starts), SBO's
sandstorm stands down and the log says `SB sandstorm`.

A toxic storm turns the light green like Matrix 11. The fog gets 3 times denser and the picture takes the colour gain
of the Altess lab. The lab's gas sound plays. While EVE is out in it the screen gets grain and a dark border, if the
map's post process uses SB's screen noise values. Once the roof test is in, SB's poison zone step sounds when she walks
out from cover into the storm. Until then she counts as out everywhere.

A toxic storm hurts. When one starts where EVE is, a notice says "Toxic storm. Get under a roof." Once the storm is at
half strength, EVE loses 1 % of her max HP every 2 s while she is out in it: about 200 s from full health to 0. It can
kill her. Gear that cuts HP damage cuts it too. Dodge frames skip a tick. It pauses in cutscenes, talks, the dialogue
box, photo mode, the pause menu and while she is dying. Each tick may also give Tachy gauge and cancel an interaction:
SB's fire zone row that it uses does both. The weather's off switch (solo only) turns the damage off too. Xion and the
SBO halls get no toxic storm. In an online session each player's game hurts only their own EVE. Until the roof test is
in, a roof gives no shelter.

On maps with a SkyCreator sky, rain, storms, snow and sandstorms thicken the low clouds. Clear weather and `coop off`
put SB's clouds back.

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

## Forecast

The Online page (pause menu, Online tab) shows the forecast under Display, after Sky. It has one row for the region
you are in and one for each region where a member of your online session stands. Each row gives the next spell in the
coming 2 real hours, in your local time: "Rain 14:05 to 14:40", or "Sandstorm until 14:40" when it already runs. The
pane on the right lists the next two. "Clear for 2 hours" means no spell comes. Every PC reads the same calendar, so
everyone sees the same times. `coop weather forecast` prints the same rows.

When EVE arrives in Xion (the city of the story or SBO Xion), a notice names the next spell there. While she stays,
another notice comes 10 real minutes before each spell starts. With `weather=off` in solo the notices stay quiet.

## Settings

`weather=on` (Options, Display, Weather) is the default. `weather=off` keeps the sky clear in solo only. In an online
session, a match or the realm the weather stays on, as does day and night. When one starts with `weather=off` or
`daynight=off`, one notice says so: "Weather and day/night stay on in an online session."

## Commands

| Command | What it does |
| --- | --- |
| `coop weather` or `coop weather status` | The weather here: its state, region, kind, amount, wind, mist, aurora and the clock's source. |
| `coop weather forecast` | The forecast's rows: your region, then the members' regions, the next two spells of each in the coming 120 real minutes, in local time. |
| `coop weather set <kind> [hours]` | A test spell on this map's region: `clear`, `rain`, `storm`, `snow`, `sand`, `toxic` or `wind`, for 1 to 24 game hours (4 by default). Solo only. |
| `coop weather clear` | The test spells and the test aurora taken away. Solo only. Leaving solo clears them too. |
| `coop weather aurora` | A test aurora on the regions that get one, until the same word again, `coop weather clear` or the end of solo. It shows only in a dark sky: `coop daynight hour 23` gives one. Lua only: the calendar and the other players are left as they are. Solo only. |
| `coop weather bench` | A frame time test of 12 minutes: clear, rain, storm, snow, sand and toxic, 2 minutes each (1 to ramp in, 1 measured). Stand still. Each kind writes one line in `UE4SS.log`: `weather bench: rain frame p50 16667 us p95 17012 us p99 33340 us, 3598 frames`. Solo only; it stops when solo ends. |

How it works: [Weather: how it works](weather-internals.md).
