# SBO shared world

The shared world puts players of one map in channels on the SBO server's relay, `sbo-world`. In this build it runs in
the owner's local test build only (`tools/install.py --auth-local`, see [SBO sign-in](auth.md)). It talks to her own
`sbo-api` on 127.0.0.1:8787. Other players of her channel fill the realm's body slots (see Realm bodies).

The server side is SBO-Server's `docs/relay.md` (realm wire revision 4) with `docs/api.md` for SBO names. The mod's
code is written from those pages.

## Commands

- `coop realm on` joins the shared world on the current map. The game signs in to SBO first when it holds no valid
  sign-in. A build without the sign-in refuses it on screen and with `realm on refused` in `coop-link.log`.
- `coop realm off` leaves it. The game sends `bye` three times, so the relay frees the seat at once.
- `coop realm` or `coop realm status` shows the native part's `realm=` line.
- `coop realm with <steamid>` adds that SteamID to the members her join lists. `coop realm with off` drops it. It is
  for the one-PC group test with a member bot (`sbo-world-bots --host <her steamid>`). A build without the sign-in
  refuses it.
- `coop realm probe on` logs what the realm sender reads of her EVE into `coop-link.log`: each action record, each
  clip or show name missing from the tables and one counter line a second (`realm act:` and `realm probe:` lines).
  The status gets a `realm_acts` counter line. `coop realm probe off` stops the log. It is refused after `coop off`.
- `coop realm mirror <0-18>` feeds her own sender into the realm's body slot 191, 3 m to her right: look 0 is EVE in
  her outfit, 1 to 18 a roster body. It needs no sign-in and no session. The native part writes the drawn slots to
  `coop-realm-bodies.txt` (`gen <n>`, then one `b <slot> <f|s> <who> <look> <outfit hex> <name hex|-> <gear>` line a
  slot), at most twice a second. `coop realm mirror off` empties the slot. The mirror takes `realm at`'s state bits,
  gun stance and gun shots as her presence does, so her bike, her rifle and her shots show on it.
- `coop realm bench <0-64> [full|simple|mix]` puts that many test bodies in slots 192 to 255 on a ring around her,
  with or without a session, with one `realm bench:` line a second of frame times in `coop-link.log`.
  `coop realm benchset <word> <value>` changes one bench setting until `coop realm bench off`. The words are on
  [Realm bodies for modders](realm-bodies.md#debug-words).

## Realm bodies

[Realm bodies for modders](realm-bodies.md) gives the wire records, the events, the rates, the body build and how to
add a move or a character.

Each realm slot the native part draws becomes a plain actor built by Lua (`online/mmo/bodies/bodies.lua`): look 0 is
EVE built from the outfit record with SB's own tables (`ItemTable`, `EquipmentTable`, `EquipmentMaterialTable`),
looks 1 to 18 are the roster rows copied in `online/mmo/bodies/looks.lua` (`python3 -I tools/realm_tables.py looks`
writes it). An unknown look or a body mesh that does not load gives EVE's base suit and one log line. Each body runs
the realm AnimBP `SBO_Realm_AnimBP` of the realm pak `zSBO_Realm_P` (`tools/realm/README.md`) with shadows and URO on.
Without that pak every body is single-node (SB's locomotion blend space, one log line). Lua writes
`coop-realm-display.txt` (`gen <n>`, `body <slot> <who> <actor> <mesh> <anim> <f|s|n> [a]`, `clip <id> <object>`,
objects as addresses; with the AnimBP also `vars` with its variable offsets read through reflection, `fn play|stop`
with the two montage UFunctions and `slot 0|1` with the FNames `DefaultSlot` and `UpperSlot`) and asks
`realm display <gen>`. It sends `realm view <bits>` when her photo mode (1) or an SB solo area (2) changes. Bit 4,
inside an interior, is not sent yet: no module says when EVE is inside an SBO Xion room. A slot of the far set is a
simple body on the same actor: single-node on the locomotion blend space, no shadow, the last LOD on every mesh, no
hair AnimBP, no earrings or face accessory, the post-process AnimBP off, no moves. Its speed comes from its two newest
places in steps of 0, 150, 300, 500 and 700 cm/s. A full body with a name gets a name tag while it is drawn and
under 30 m from her camera; `realm_frame` (run by `main/frame.lua`) turns the tags to the camera each frame. The gear
number of each `b` line adds pieces on the same actor (no rebuild): 1 EVE's sword `LightSword1` at the hand socket
`Weapon` while the slot is in combat or plays a move (a clip or show record other than gun mode's shot or reload clip),
2 gun mode's rifle there while its animation byte has the rifle bit, 4 SB's bike under it while its state has the bike
bit. The bike leaves out the weapons and the rifle the sword. A simple body draws the bike only. Each mesh loads the
first time a body wants it. One that does not load gives one log line. The native part checks each object against the
object array, places each root 100 ms late (a far body 500 ms late) and
hides the bodies in her cutscene, her photo mode and SB solo areas. A stranger marked interior (state bit 7) hides
while she is not inside. On an AnimBP body it writes
`Speed`, `Direction`, `Mode`, `Sprint`, `Battle`, `LockOn`, `Rifle` and `JumpKind` each frame and plays each move as a
dynamic montage (`PlaySlotAnimationAsDynamicMontage` through `ProcessEvent`, blend in 100 ms, out 150 ms); a stop is
`Montage_Stop` with 150 ms, a jump sets `JumpKind` for 250 ms. A single-node body replays the moves with SB's
single-node calls. Its status line `realm_bodies` gives `slots`, `drawn`, `full`, `simple`, `audible`, `plays`, `skipped`, `gate`
(notifies swallowed), `refused` (objects that failed the check), `hooks`, `fx` (show keys started), `fx_capped`,
`fx_missing` (keys whose asset or socket was not loaded yet), `steps` (footsteps played), `steps_capped`, `rb_late`,
`rb_gap`, `rb_need` (clip ids Lua loads next) and `rb_fx` (show asset indexes Lua loads next). Lua sweeps the actors
listed in `coop-realm-actors.txt` after a Lua reload.

Sounds and effects play for the audible set only: the nearest 8 full bodies within 30 m of her, none while the bodies
hide. When a show's first clip starts on such a body, the native part starts the show's sound, Niagara and trail keys
of `shows_table.h` at their times (`online/mmo/bodies/showkeys.h`): `SpawnSoundAttached` and `SpawnSystemAttached` on
the body mesh at the key's socket, a trail through `SpawnEmitterAttached` on the body's sword, then `BeginTrails`
between its two sockets and `EndTrails` at the key's end. Keys aimed at the weapon also go on the sword; with no sword
shown they are skipped. A key more than 100 ms late is dropped. Caps: 16 keys a second a body, 4 spawns a frame, 8
trails at once. A body that leaves the set drops its waiting keys and ends its trails. For this Lua adds to
`coop-realm-display.txt` the five UFunctions (`fn sound|system|emitter|begin|end`), the two default objects the static
ones run on (`cdo gameplay|niagara`), each socket name of `shows.lua` as an FName (`sock <index> <FName index>
<number>`), each body's sword while shown (`weapon <slot> <component>`) and each show asset the native part asked in
`rb_fx` (`asset <index> <object>`, one loaded a pass). The first show that needs an asset plays without that key.
SB's own footstep notify needs an SBCharacter owner, so the notify gate passes each footstep of an audible body to the
native part, which plays the sounds of her own EVE's footstep set for that key and her last surface (surface 0 when
hers has no record), 32 a second for all bodies (`online/mmo/bodies/footstep.h`). Known limits: a sound key that does
not follow its socket still follows it; a Niagara key's scale stays 1; the 31 clips with SB's held sound notify state
(ladder slide, wall run) play those sounds on any full body.

- `coop name` asks her SBO name from the server. `coop name <pseudo>` checks the name first (`PUT /v1/me/name` with
  `"check":true`, nothing stored), then sets it. The answer comes as a notice in the player's language. A name over 48
  bytes is refused before any request. Spaces stay: `coop name Ana Lia` asks for `Ana Lia`. A build without the
  sign-in refuses it.

While realm is on, a map change leaves the session and joins the new map's region.

## SBO names

Other players in the shared world see her SBO name, never her Steam name. The game sends an empty name in `hello`.
sbo-api gives the relay her name at each join (`n=`). After a change, a staff reset or a grant the relay sends a new
`roster_add` for her slot: `coop-link.log` writes `realm roster rename: slot n, <name>`.

The rules of a name are the server's (api.md "SBO names"). Every refusal has its own words: the length, a character
SBO names do not take, two alphabets mixed, the digits, the separators, reserved, not allowed, a name sanction, taken,
too soon (with the day of her next change), too many requests. The game shows the server's word only: it never says
which list matched.

A first join without a name answers 428 `name_required`. The realm closes with the notice "Choose an SBO name to join
the shared world". Once `coop name <pseudo>` sets a name, the game joins once more on its own. While no character is
stored, this answer also counts as an Online arrival: the character creator opens on its Identity tab.

## Her character

The SBO server keeps the character she picked in the [character creator](../characters/characters.md): `eve` or a
roster id, never an asset path. The game reads it with `GET /v1/me/character` and sets it with
`PUT /v1/me/character`, with the API token of the sign-in. A build without the sign-in refuses both. The creator asks
the stored character once per sign-in and sends the pick at Confirm.

Lua asks the native part through `online.mmo`'s `realm` export:

| Lua | Request line | Does |
| --- | --- | --- |
| `realm.name_check(text)` | `realm name check <hex>` | Checks a name alone (`PUT /v1/me/name` with `"check":true`). The `name=` line's word is `free` when no one holds it. Nothing is set |
| `realm.character()` | `realm character` | Asks her stored character |
| `realm.character(id)` | `realm character <id>` | Sets it. An id is 1 to 32 bytes of a-z, 0-9 and `_`. Lua refuses any other id before the request |
| `realm.character_state()` | none | The `chr=` line read: state, id, note, word, busy |
| `realm.name_state()` | none | The `name=` line read |
| `realm.look(n)` | `realm look <n>` | Keeps the look for `hello` and `presence`, sends `profile` on a change while seated. A whole number from 0 to 4294967295. It needs no sign-in |

One character call runs at a time. A second one is refused while the first runs.

| Answer | Word on the `chr=` line |
| --- | --- |
| 200 to the GET | `shown`, with the state `none` (never picked) or `set` and the id |
| 200 to the PUT | `set`, with the id |
| 400 `character_unknown` | `character_unknown` (an id the server does not list) |
| Any other 400 | `bad_request` |
| 401 | none the first time: one new sign-in, then the same call once more. A second 401 gives `refused` |
| 429 | `rate_limited` |
| 404, a 5xx, no answer, a 200 the game cannot read | `unreachable`. The stored state and id stay as they were |

`coop-link.log` gets one line for each answer, for example `realm character: http 404, the server has no character
route: unreachable` from a server older than the route.

The Online page shows her name in the SBO category, section SBO name. Select reads it again from the server. The page
has no text box: she types the name with `coop name` in the console. Until she selects the row or types `coop name`,
the row shows "Not read yet". The character creator's Identity tab has a text box for the name
([Characters](../characters/characters.md#identity)). It checks the name alone first (`realm name check`), then sets
it at Confirm.

## What the game sends

- The join over HTTPS, `POST /v1/realm/join` with the API token of the sign-in. Its body names the map's hash as
  `region`, the link protocol, the mod's x.y.z version and the game build. A solo player names herself as host with no
  members. The host of an online session lists her members past the handshake, 7 at most. A member names her host and
  lists none. A match lobby is no group. When the group changes while realm is on, the game leaves the session and
  joins again with the new group. A member whose host has no seat yet gets 409 and tries again every 7 s.
- Over UDP, sealed with AES-128-GCM and the join's key: `hello` with an empty name, then `presence` 10 times a second,
  `ping` every 2 s and `ack` for each reliable message. `presence` (40 bytes) carries the map's hash, EVE's place in
  centimetres, her yaw, her velocity, the state flags, the animation class and her newest action record (wire 4).
  While the realm sender runs on the game thread, the place, the velocity, the native state bits, the animation class
  and the records come from its latest state. A latest state older than 500 ms (a load, a fault) gives way to
  `realm at`'s place. Lua's state bits of `realm at` (photo, bike, menu, passage, interior) are added to it. Its gun
  stance (the rifle out) sets the rifle bit and the aim mode (air, swim, glide, climb and interaction keep theirs).
  Its newest gun shot is a record too: one `aseq` counts over the game thread's records and the shots, a newer one of
  either gets the next `aseq` and an older one is dropped. Lua reads gun mode's `gunshot` export once a frame: a count
  that changed keeps the clip's id (`P_Eve_GunNikke_Shoot` or `P_Eve_GunNikke_Reload`) and the time, sent once as
  `<id>,<ms since>` in the next `realm at`, so the replay starts as late as the shot did. While the stance holds, the
  game thread drops SB's NIKKE shot show (`P_Eve_GunNikke_ShootSlug1`) its show hook sees, so each shot is sent once.
- The look and the outfit: `hello` and `presence` carry the worn character's look number (`characters/roster.lua`'s
  `look`, 0 for EVE). Lua gives it with `realm look <n>` at each change of the worn character. `hello` and `profile`
  carry her 24-byte outfit record (`realm outfit`) while she plays EVE, else version 1 and zeros. A change of either
  after the first `hello` sends one `profile` (0x43) with an empty name, inside `rel`, after the `welcome`. The relay
  takes one a second, counted from the last one it took: the next one goes 1 s after the relay's ack of the last one.
  A later change waits. The one sent then holds the newest values. The same value sends nothing.
- Other players: `roster_add` gives each slot's SteamID, look, outfit record and name. `mid` entries (31 bytes, 10 a
  second, at most 38 a batch) and `far` entries (10 bytes, 2 a second, at most 119 a batch) give each slot's place and
  state. A slot is a full body while it is in one of the last three mid sets, a simple body while it is in the far set
  only. Each slot keeps its newest action record: a record is newer when its `aseq` is ahead by 1 to 127 modulo 256.
  The `aseq` is forgotten when another SteamID takes the slot, at `roster_remove` and when the slot comes back into the
  mid set. A `roster_add` for the same SteamID keeps it, so her last move does not play again. The viewer checks the
  relay's bytes again: a mid or far entry with state bits 8 to 15, animation bits 6 and 7 or action bits 12 to 15 set
  is left out, a malformed outfit record counts as version 1 and zeros. Both count in `bad=`. `gap=` counts the moves
  a jump of `aseq` skipped.
- The game's reliable messages (`rel`) are numbered from 0, with at most 64 in flight. Each one is sent again after
  500 ms, with the wait doubled at each resend. An ack that frees one sets the wait back to 500 ms. With no ack 8 s
  after the fifth send, the game sends `bye lost` three times and joins again after the backoff.

EVE's place also comes from Lua every 250 ms (`K2_GetActorLocation` and `K2_GetActorRotation`): `presence` uses it while
the realm sender's latest state is missing or stale.

## The map hash

A region is one map. Its number is FNV-1a 32 of the map's world package path in lower case
(`online/mmo/hash.lua`). SBO Xion is 2009219326 (`77c240fe`). Xion is 3786820721 (`e1b64c71`). Lua sends the hash at
each map change with `realm map <hash>`. It also fills the map field of every pose the link sends to a friend. No peer
reads that field yet.

## When the server says no

| Answer | Notice | What the game does |
| --- | --- | --- |
| 200 | Joined the shared world, channel n. | Opens the UDP session |
| 400, 500 | The SBO server refused the join. | Nothing until `coop realm on` again |
| 401 | none the first time | Signs in again and joins once more. A second 401 is refused |
| 403 banned | SBO has banned this account from the shared world. End of the ban: date. | Realm off for this run |
| 403 update, 426 | Update SBO to join the shared world. | Realm off for this run |
| 404 | No shared world on this map. | Waits for a map change |
| 409 | Your host is not in the shared world. (after 8 tries) | Tries again every 7 s |
| 428 | Choose an SBO name to join the shared world: type coop name followed by the name you want. | Nothing until a name is set, then one more join |
| 429 | none | Waits `retry_after`, then tries once more |
| 503 full | The shared world is full. | Tries again after 60 s, 120 s, 240 s, then every 300 s |
| No answer, 503 | The SBO server cannot be reached. Friends only and Invitation sessions still work. | The same backoff |

The game never posts more than 8 joins in 60 s. The server allows 10.

A live session that ends:

- 15 s with no datagram, `bye timeout` or `bye lost`: a new join after the backoff.
- `bye server_stop`: a new join at once.
- `bye replaced`: another game of hers took the seat. Notice: You joined the shared world from another game.
- `bye wire`, `bye caps`, `bye flood`: the realm closes. The log names the reason.
- `bye kicked` (close reason 8): staff closed her session. Notice: Staff removed you from the shared world. The realm
  closes until `coop realm on`. sbo-api checks her sanctions at that join.

A refusal, a ban, an update, the host's absence, a replaced seat or a closed session waits for `coop realm on`: a map
change does not join again. A join answer that comes after a map change is dropped. The game joins on the new map.
- No `welcome` after 10 hellos: a new join after the backoff.

The joined flag stays on for 60 s after a lost session. Past that the notice says: Lost the SBO server. Your game
goes on alone.

## Weather from the server

Realm wire 2 adds the `world` message. Each one carries one line:

```
wx <weather region> <from_ms> <to_ms> <kind> <peak 1..100> <ramp_s 1..600>
wx end <weather region> <from_ms>
```

The region is a word of `game/worldclock.h`'s region table, so one storm covers SBO Xion and Xion. The game writes
each `wx` line into the weather's override table with `src=server`, so the `wx=` status line shows `src=server` while
it runs. `wx end` moves its end to now and the weather ramps out. A new session first drops every override of the
server, then takes the relay's snapshot. A lost session keeps them until their own end. The game drops a line with an
unknown region, kind or topic, a span over 6 hours, a start more than 1 hour ahead or a number out of its range, with
one `realm world line dropped` line in `coop-link.log`. Staff force a storm with `sbo-admin weather force`.

## The clock and the shared features

Each `pong` gives a sample of the relay's clock: `server_ms + rtt / 2` minus the PC's UTC clock at receipt. The
sample with the lowest rtt of the last 8 pongs goes to the world clock (`game/worldclock.h`). From the first one the
clock's source is `realm`, which the `wx=` status line shows as `src=realm`. Steam's 60 s measure stays unused until
10 minutes after the last realm sample.

While the joined flag is on, the weather and the day/night cycle count as not solo. Their Options toggles lock on with
the reason shown. `coop weather set` is refused. The flag holds 60 s past a lost session.

## How it works

| File | What it holds |
| --- | --- |
| `mod/StellarCoop/Scripts/online/mmo/hash.lua` | FNV-1a 32 of a map path |
| `mod/StellarCoop/Scripts/online/mmo/rule.lua` | The `realm=`, `name=` and `chr=` lines read, a map's hash, its weather region, the words of a name answer |
| `mod/StellarCoop/Scripts/online/mmo/mmo.lua` | The 250 ms tick: `realm map`, `realm at`, the notices; `state()`, the name check, the character calls and the look for other modules; `coop name`; the Online page's name block |
| `native/src/online/mmo/wire.h` | Realm wire 4: header, nonce, the game's messages (`profile` and `rel` among them), the outfit record, the strict reader with the mid and far entries, the replay window |
| `native/src/online/mmo/name.h` | `GET` and `PUT /v1/me/name`: the check then the change, or the check alone, every answer as one word, one fresh sign-in after a 401 |
| `native/src/online/mmo/character.h` | `GET` and `PUT /v1/me/character`: every answer as one word, one fresh sign-in after a 401 |
| `native/src/online/mmo/session.h` | One session's timers, the look and outfit, the reliable send and receive, the roster, the mid and far sets per slot for the bodies' table, the clock sample; `Mine`, her presence from the latest state |
| `native/src/online/mmo/join.h` | The group, the join body, every answer, the backoff, the 60 s grace, the status line |
| `native/src/online/mmo/world.h` | The `wx` lines into the weather's override table |
| `native/src/online/mmo/json.h` | online.mmo's copy of `online/auth/json.h` |
| `native/src/glue/realm.h` | The join's HTTPS thread, the UDP socket, the worker's pass |
| `native/src/glue/realm_crypt.h` | AES-128-GCM on CNG |

The status line, written at each change:

```
realm=<off|signing|joining|hello|on|lost|closed> joined=<0|1> map=<hex8> r=<hex8> ch=<n> n=<roster> rtt=<ms>
      mid=<n> far=<n> err=<word or -> note=<count>:<notice> until=<unix s> signin=<0|1> watch=<0|1> gap=<n> bad=<n>
name=<none|set|reset|sanctioned|-> shown=<hex of her name or -> next=<unix s> note=<count>:<word> why=<word or ->
     until=<unix s> busy=<0|1>
chr=<none|set|-> id=<id or -> note=<count>:<word> busy=<0|1>
```

The `chr=` line comes between `name=` and `gm=`. `-` as its state means not asked yet. The note's count goes up at
each answer, so Lua takes two equal answers in a row once each, as on the `name=` line.

`coop-link.log` gets a line for each join answer (`realm join: ok`, `realm join: region_closed`), each look Lua gives
(`realm look <n>`), the session's start and end, each roster change, each world line, each chat line, each relay notice and each notice Lua shows. It never holds the
key, the token or a full SteamID.

`tools/wine_realm.py` checks the CNG sealing under wine against `docs/relay.md`'s two test vectors. With `--live` it
also plays one session against a running `sbo-world`.
