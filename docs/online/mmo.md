# SBO shared world

The shared world puts players of one map in channels on the SBO server's relay, `sbo-world`. In this build it runs in
the owner's local test build only (`tools/install.py --auth-local`, see [SBO sign-in](auth.md)). It talks to her own
`sbo-api` on 127.0.0.1:8787. Other players are counted, not drawn: drawing strangers comes later.

The server side is SBO-Server's `docs/relay.md` (realm wire revision 3) with `docs/api.md` for SBO names. The mod's
code is written from those pages.

## Commands

- `coop realm on` joins the shared world on the current map. The game signs in to SBO first when it holds no valid
  sign-in. A build without the sign-in refuses it on screen and with `realm on refused` in `coop-link.log`.
- `coop realm off` leaves it. The game sends `bye` three times, so the relay frees the seat at once.
- `coop realm` or `coop realm status` shows the native part's `realm=` line.
- `coop realm with <steamid>` adds that SteamID to the members her join lists. `coop realm with off` drops it. It is
  for the one-PC group test with a member bot (`sbo-world-bots --host <her steamid>`). A build without the sign-in
  refuses it.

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
the shared world". Once `coop name <pseudo>` sets a name, the game joins once more on its own.

The Online page shows her name in the SBO category, section SBO name. Select reads it again from the server. The page
has no text box: she types the name with `coop name` in the console. The game reads her name once after each sign-in
that the shared world or a name request asked.

## What the game sends

- The join over HTTPS, `POST /v1/realm/join` with the API token of the sign-in. Its body names the map's hash as
  `region`, the link protocol, the mod's x.y.z version and the game build. A solo player names herself as host with no
  members. The host of an online session lists her members past the handshake, 7 at most. A member names her host and
  lists none. A match lobby is no group. When the group changes while realm is on, the game leaves the session and
  joins again with the new group. A member whose host has no seat yet gets 409 and tries again every 7 s.
- Over UDP, sealed with AES-128-GCM and the join's key: `hello` with an empty name, then `presence` 10 times a second,
  `ping` every 2 s and `ack` for each reliable message. `presence` carries the map's hash, EVE's place in centimetres,
  her yaw and a velocity from two places. The state flags and the animation class stay 0 until a read of the game in
  Ghidra backs each one.

EVE's place comes from Lua every 250 ms (`K2_GetActorLocation` and `K2_GetActorRotation`). The native part reads no game
memory for the shared world.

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
| `mod/StellarCoop/Scripts/online/mmo/rule.lua` | The `realm=` and `name=` lines read, a map's hash, its weather region, the words of a name answer |
| `mod/StellarCoop/Scripts/online/mmo/mmo.lua` | The 250 ms tick: `realm map`, `realm at`, the notices; `state()` for other modules; `coop name`; the Online page's name block |
| `native/src/online/mmo/wire.h` | Realm wire 3: header, nonce, the game's messages, the strict reader, the replay window |
| `native/src/online/mmo/name.h` | `GET` and `PUT /v1/me/name`: the check then the change, every answer as one word, one fresh sign-in after a 401 |
| `native/src/online/mmo/session.h` | One session's timers, the reliable receive, the roster, the mid and far counts, the clock sample |
| `native/src/online/mmo/join.h` | The group, the join body, every answer, the backoff, the 60 s grace, the status line |
| `native/src/online/mmo/world.h` | The `wx` lines into the weather's override table |
| `native/src/online/mmo/json.h` | online.mmo's copy of `online/auth/json.h` |
| `native/src/glue/realm.h` | The join's HTTPS thread, the UDP socket, the worker's pass |
| `native/src/glue/realm_crypt.h` | AES-128-GCM on CNG |

The status line, written at each change:

```
realm=<off|signing|joining|hello|on|lost|closed> joined=<0|1> map=<hex8> r=<hex8> ch=<n> n=<roster> rtt=<ms>
      mid=<n> far=<n> err=<word or -> note=<count>:<notice> until=<unix s> signin=<0|1> watch=<0|1>
name=<none|set|reset|sanctioned|-> shown=<hex of her name or -> next=<unix s> note=<count>:<word> why=<word or ->
     until=<unix s> busy=<0|1>
```

`coop-link.log` gets a line for each join answer (`realm join: ok`, `realm join: region_closed`), the session's
start and end, each roster change, each world line, each chat line, each relay notice and each notice Lua shows. It never holds the
key, the token or a full SteamID.

`tools/wine_realm.py` checks the CNG sealing under wine against `docs/relay.md`'s two test vectors. With `--live` it
also plays one session against a running `sbo-world`.
