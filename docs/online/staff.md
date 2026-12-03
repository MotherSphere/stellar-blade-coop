# Staff tools

The SBO staff (admins and moderators) act on players of the shared world from the game. Every action goes through
sbo-api's staff routes (SBO-Server `docs/api.md`, "Staff routes"). The server checks her staff row and her role at each
request and writes each action into the moderation log with `"via":"game"`. In this build the tools run in the owner's
local test build only (`tools/install.py --auth-local`), against her own `sbo-api` on 127.0.0.1:8787.

Cases, appeals, the export and the erasure of a player's data and the staff list stay on the server console.

## Who sees the tools

The API token of a staff member carries a `stf` claim, `admin` or `moderator`, when she plays on her own license. The
claim shows the staff block and opens the `coop gm` words. It grants nothing: the server reads her staff row again at
each request. Without the claim every `coop gm` word but `coop gm` itself answers "You are not staff on this account."
with no request sent.

## Commands

The slot is the roster slot of a player of her channel in the shared world. The staff block lists them.

- `coop gm`: her role, as the server reads it. It signs in first when the game never did.
- `coop gm who <slot>`: that player's SBO name and the sanctions in force. The server logs the look.
- `coop gm kick <slot> <reason>`: closes her shared world session (`bye kicked`).
- `coop gm mute <slot> 24h|7d <rule> <reason>`: drops her chat lines for that time.
- `coop gm ban <slot> 24h|3d|7d|30d|permanent <rule> <reason>`: a play ban. A moderator bans for 7 days at most.
- `coop gm warn <slot> <rule> <reason>` and `coop gm note <slot> <rule> <reason>`.
- `coop gm unban <sanction id> <reason>`: lifts a sanction.
- `coop gm name reset <slot> <reason>`: her SBO name goes. She shows as `EVE #` and the last 4 digits of her SteamID
  until she picks another.
- `coop gm weather <region> <kind> <minutes> [peak] <reason>` and `coop gm weather end <id> <reason>`: admins only.
- `coop gm tp <slot>` or `coop gm tp <steamid>` (17 digits): her EVE goes to that player on her map. sbo-api moves
  her to the player's channel first when it differs (two staff seats over the channel's cap). A player on another map
  is not reached: the notice names that map's region and channel. The teleport does not change the hidden watch: the
  confirmation says whether it is on.
- `coop gm watch on|off`: the hidden watch. The other players of her channel do not see her. Her chat is dropped. A
  change ends her session with `bye` and joins again with `"watch":true` (relay.md "watch").

A rule is a rule number such as `4.2`. A reason is 1 to 400 bytes of text: the rest of the line.

An action on a player runs only when the same command comes twice within 10 s. The first one names the player of that
slot: "kick slot 3 (Lyra): type the same command again within 10 s to confirm." `who` and `watch` run at once.

A teleport's answer is acted on once: only when it names her realm map and comes within 15 s of the ask. Outside a solo
area her EVE takes SB's spot warp (with its fade). In a solo area (SBO Xion, a Boss Challenge zone), where SB refuses
that warp, she is put there by `K2_TeleportTo`. A cutscene, photo mode, a menu, a fight, a load, another travel or a
travel under 10 s ago refuses it. She lands at the player's actor place: a player in the air or on the bike leaves her
to fall to the floor.

Each answer shows as a notice in the player's language: done with the server's lines, refused with the server's
reason, the world server did not answer, too many requests, not staff, no player in that slot, the server cannot be
reached. A request that got no answer may have gone through. The game never sends it again on its own: the notice
says to check the moderation log first.

A staff route wants a token at most 15 minutes old. On 401 `fresh_token` the game signs in again with a new Steam
ticket and sends the same request once more.

## The staff block

The Online page's SBO category shows a Staff section with the `stf` claim only: her role, the hidden watch (left or
right turns it on or off) and one row a player of her channel, with her slot and SBO name. Select on a player asks her
profile. Select on the role asks `coop gm`. The page has no text box: actions with a reason go through `coop gm`.

## How it works

| File | What it holds |
| --- | --- |
| `mod/StellarCoop/Scripts/online/staff/staff.lua` | `coop gm`'s words as gm lines, the confirmations, the notices, the staff block |
| `mod/StellarCoop/Scripts/online/staff/hash.lua` | online.staff's copy of `online/mmo/hash.lua`, to name a region |
| `mod/StellarCoop/Scripts/online/group/travel.lua` | `travel.place`, the teleport's move (online.group owns it) |
| `mod/StellarCoop/Scripts/online/staff/commands.lua` | `coop gm`; `coop staff` shows the `gm=` line |
| `native/src/online/staff/staff.h` | The `stf` claim, each staff route's request, every answer as one word, the one fresh sign-in, the status line |
| `native/src/online/staff/json.h` | online.staff's copy of `online/auth/json.h` |
| `native/src/glue/realm.h` | The requests' HTTPS thread with the API token, the roster's slots |

The status lines:

```
gm=<admin|moderator|-> note=<count>:<word> msg=<hex of the message or -> busy=<0|1>
gmr=<slot>:<hex of her name>,...      (staff only)
```

`coop-link.log` gets a line for each request asked or refused (`gm act asked`, `gm refused: slot`) and each answer's
status (`gm: http 200`). It never holds the token.

## Tests

`tests/native/online/staff/staff_test.cpp` checks every request against `docs/api.md`, the refusals before a request,
every answer and the desk. `tests/lua/online/staff/staff_test.lua` checks the words, the confirmations, the notices,
the teleport's answer and the block. `tests/lua/online/group/travel_test.lua` checks `travel.place`. `tests/lua/online/staff/off_test.lua` checks that a failure of this module at load turns this module off
alone.
