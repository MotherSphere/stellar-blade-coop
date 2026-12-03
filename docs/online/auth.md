# SBO sign-in

Public play in Stellar Blade Online needs a sign-in with the SBO server, `auth.stellarbladeonline.com`. Public play is
a Public online session, the Public tab of Find a session, a Public match lobby and Search in the
[SBO lobby](lobby.md#search), whichever mode it searches. Solo play never contacts the server. Neither do Friends
only, Invitation and Private online sessions, the Friends tab's search or a Private match (one that only a join code
opens).

No game has signed in yet: the in-game test waits for the server to go online.

Only the owner's local test build signs in (`tools/install.py --auth-local`, see
[Building](../dev/building.md)). Every other build, releases included, keeps public play as it was before the sign-in:
it never contacts the server, sends no SBO peer proof and asks none. The status then reads `auth=off 0 0 0`. The
switch is `kSignIn` in `native/src/link/protocol.h`, set by the CMake option `SBO_AUTH_LOCAL`.

## When the mod signs in

The mod signs in when you do one of these without a valid sign-in:

- host a Public online session. Public is the default of Who can join on the
  [Create a session screen](../players/interface.md#create-a-session-screen), so Host a session signs in unless you
  pick Friends only, Invitation or Private;
- open the Public tab of [Find a session](../players/playing-with-a-friend.md#finding-a-session), or run
  `coop list public`;
- join a Public online session or a Public match lobby, from a row, a Steam invite, the Friends tab or `coop join`;
- start Search in the SBO lobby with free-for-all, score attack or Doro race picked, or run
  `coop match search <mode>`.

The notice `Signing in to SBO for public play.` shows. The request waits for the sign-in, then goes on: the session is
hosted, the list searches or Search starts. Only the newest public request waits: a later host, join, list, match or
leave request drops it. A join waits in another way: you enter the lobby at once, then your game holds its first
message to the host until the sign-in ends. If the sign-in fails, you leave that lobby.

After `coop off` no sign-in starts until the game restarts.

## What the mod sends

The mod asks Steam for a Web API ticket for the identity `sbo-auth` (`GetAuthTicketForWebApi`, SDK 1.59). It opens one
HTTPS connection to `auth.stellarbladeonline.com` on port 443. It reads the server's public keys there with
`GET /.well-known/jwks.json`, then sends the ticket as lower-case hex in `POST /v1/login`, with the body
`{"ticket":"<hex>"}`. The server asks Steam whose ticket it is. The mod cancels the ticket once the server has answered.

The request carries nothing else of yours: no save, no setting, no Steam name. Its User-Agent is
`StellarCoop/<mod version>`. The server sees the PC's IP address, as any web server does. WinHTTP uses Windows' proxy
settings.

## What the mod keeps

A sign-in gives two credentials, both signed by the server with ES256 and valid for 12 h:

- the API token (audience `sbo-api`), for calls to the server. This version makes none. The token never goes to
  another player;
- the peer proof (audience `sbo-peer`), at most 512 bytes, which other players check. It names your SteamID. It gives
  no right on the server, so a copied proof lets nobody act as you there.

Both stay in the game's memory. They never go into a file, a log line, `coop-status.txt` or Lua.
`tests/tools/auth_secrets_scan_test.py` checks this in `native/src/glue/steam.cpp`, `native/src/glue/auth.h`,
`native/src/online/auth/` and `native/src/link/`: no log, file or notice call there names the ticket, the token or a
proof. A game restart forgets them: the next public request signs in again.

While you stay in public play (in a Public online session or a Public match lobby, as host or guest, or with a public
request waiting), the mod signs in again 30 min before the proof ends. Outside public play it does not renew.

The mod checks its own proof before it uses it: the signature must verify with the server's keys. The keys come from the
JWKS fetched at each sign-in. A slot holds one key built into the mod, used only while no JWKS fetch of this game run
gave a key. Once one did, a key the server took out of its JWKS is trusted no more, the built-in one included. The slot
is empty in this version, so a sign-in whose JWKS fetch fails cannot check its proof (see [Building:
Releases](../dev/building.md#releases)). A proof that does not verify counts as no answer from the server.

Proofs are judged on the server's clock: the PC's clock plus the difference between the issue time (`iat`) of your own
proof and the PC's clock when it came. A PC clock hours off still accepts valid proofs. A proof is valid from 60 s
before its `iat` to 60 s after its end.

## What other players see

- The host of a Public online session or a Public match lobby writes her proof in the lobby key `sbo_proof`. When a
  Public match lobby changes owner, the new owner writes hers.
- A joiner checks the host's proof right before her first message to the host. It must verify with the server's keys,
  name the SteamID of the lobby's owner and be within its 12 h. A host whose proof fails is left before any message. In
  a quick match, Search leaves that lobby and searches again.
- The joiner sends her own proof in that first message, the hello. The host checks it with the joiner's SteamID. A
  joiner whose proof fails is refused. She sees `<host> refused the link: this public session needs a valid SBO
  sign-in`.
- A Public online session holds up to 4 players. Each guest proves herself to the host only. The host's `let` line
  names the members it let in, all of them past its check, so guests greet each other with hellos of five fields and
  check no proof.
- A Public match lobby holds up to 8 players. Every guest greets every member. Each of her hellos carries her proof.
  She sends none of them before the host's proof passed. A guest checks another guest's proof at that guest's first
  hello. A guest whose proof fails is refused: that guest never links with her while the lobby lasts.
- The Public tab hides a session whose `sbo_proof` does not pass the check for the SteamID in its `sbo_owner`. The
  Friends tab checks none.
- A running online session or match is never checked again. A proof that ends or a ban that lands while you play
  changes nothing until the next join.

If the host's proof ends while she hosts (every renewal failed), `sbo_proof` becomes empty. New joiners then leave
before any message. The players already in the session stay.

## A proof signed with a newer key

The server can change its signing key. During the change its JWKS lists the new key and the previous one. A proof whose
key id (`kid`) is not among the mod's keys waits for one new JWKS fetch before it is judged. The mod fetches the keys
for that reason at most once each 10 min. Meanwhile the host leaves that hello unanswered (the joiner's game sends it
again each 10 s) and a joiner holds her hello to the host. If the key is still missing after the fetch, the proof
fails.

## Bans

The server refuses a banned account's sign-in with HTTP 403 and the error `banned`. The mod drops its proof and token at
once and shows `SBO has banned this account from public play: <reason>`, with the server's reason cut to 60 bytes, or
`no reason given`. The ban takes effect at the account's next sign-in. A proof given before the ban stays valid until
its end, so other games accept it for at most 12 h after the ban. Solo play and Friends only, Invitation and Private
online sessions are not affected.

## When the server does not answer

A sign-in lasts 12 h, so a short outage stops nobody who signed in before it. A failure other than a ban keeps a proof
that is still valid. Once that proof ends, a public request shows the notice that the server does not answer. Solo play,
the Friends tab's search and Friends only, Invitation and Private online sessions work as always.

These count as no answer: no connection, a timeout, an answer over 64 KiB, an answer the mod cannot read, any HTTP
status other than 200 or the ban, a proof that does not verify, no ticket from Steam within 10 s or a ticket Steam
refused. WinHTTP's timeouts are 10 s to resolve the name, 10 s to connect, 10 s to send and 15 s to receive.
The mod never follows a redirect: a 3xx answer counts as no answer, so the ticket never goes to another host. A
sign-in or a fetch of the keys starts no read of an answer 60 s after it began: an answer still coming in by then
counts as no answer.

After a failure the next sign-in waits 30 s. Each further failure doubles the wait, up to 15 min. A sign-in that works
resets it. A public request made during the wait without a valid proof is refused with the notice of the last outcome.

## Notices

Every language table in `mod/StellarCoop/Scripts/ui/text/` has these notices under `auth`. The English ones:

| When | Notice |
| --- | --- |
| A sign-in starts | `Signing in to SBO for public play.` |
| The sign-in worked | `Signed in to SBO: public play is open.` |
| The account is banned | `SBO has banned this account from public play: <reason>` |
| The last sign-in got no answer | `The SBO server does not answer: public play stays closed until it does. Friends only and Invitation sessions still work.` |
| The proof ended while the next sign-in waits | `Your SBO sign-in expired: public play stays closed until the server answers. Friends only and Invitation sessions still work.` |
| You left a host whose proof failed | `Could not join: that public session's host has no valid SBO sign-in.` |
| As host, you refused a joiner whose proof failed | `A player without a valid SBO sign-in was refused.` |

The signing notice shows only when no outcome has shown since the state was last `off`, so renewals and retries show
none. Each outcome shows when it differs from the last one shown. A public request refused while the account is
banned, the server does not answer or the proof expired shows that notice again.

## How it works

The module is `online.auth` (see [Structure](../dev/structure.md)):

| File | Holds |
| --- | --- |
| `native/src/online/auth/ticket.h` | The Steam Web API ticket's facts: callback 168, the flat call names, the 2560-byte ticket, the identity `sbo-auth` |
| `native/src/online/auth/json.h` | The JSON reader for the server's answers and base64url, with a 64 KiB cap |
| `native/src/online/auth/jwt.h` | The proof's parser and claim checks, the JWKS reader, the key id lookup |
| `native/src/online/auth/keys.h` | The built-in key slot and the key ring |
| `native/src/online/auth/login.h` | The endpoint, the login's state, renewal and retry waits, the server's answers, the gate on public requests with the release of a held one, the wait for an unknown kid, the status line |
| `native/src/glue/auth.h` | WinHTTP on a thread of its own for each job (no redirect followed, 60 s of reads at most), the ES256 check with CNG (bcrypt) |
| `native/src/glue/steam.cpp` | The login's pass on the Steam worker (run right before the link's tick) with the link's proof checker |
| `native/src/link/core/proofs.inc` | The proofs in the link: `sbo_proof`, the hello's proof, the hold of a joiner's hello |
| `mod/StellarCoop/Scripts/online/auth/` | The status line turned into notices |

The headers under `native/src/online/auth/` make no Windows call and build on Linux for their tests. The link carries
proofs as opaque text and asks the glue's checker, which answers pass, fail or wait. With no checker set, every proof
fails. The hello's sixth field and `sbo_proof` came with protocol 33 (see
[The Steam link: Handshake](steam-link-internals.md#handshake)). Protocol 34 raised a proof's cap from 440 to 512
characters, as SBO-Server's `docs/api.md` sets it: a proof carries her SBO name in its `nam` claim, 433 characters with
a name of 48 bytes. A hello may then be 577 bytes (`kMaxHello`), every other message 512.

In a Public lobby the link shows the SBO name of a proof that passed in place of the Steam name: the host sees each
joiner's, a joiner sees the host's, every member of a Public match lobby sees the others'. A guest of a Public online
session holds no other guest's proof, so she sees the other guests' Steam names. The host of a Public online session
writes her SBO name in `sbo_host`. The Public tab of Find a session shows the name from each row's proof. Friends only
and Invitation sessions keep Steam names.

The native part writes one line to `coop-status.txt`:

```
auth=<state> <asks refused> <bad hosts> <players refused>[ <ban reason>]
```

The state is `off`, `signing`, `ok`, `banned`, `unreachable` or `expired`. The first count is the public requests
refused, plus the joins left because the sign-in failed. The second is the hosts left because their proof failed, the
third the joiners this game refused as host, plus the other guests of a Public match lobby whose proof failed. The ban
reason follows `banned` only, cleaned and cut to 60 bytes. `online/auth/auth.lua` reads the line every 250 ms and shows
a notice for each change.

`coop-link.log` names each step without the ticket, the token or the proof: `signed in until <UTC time>`,
`sign-in failed: <cause>` (the server's error word cut to 40 bytes, `http <status>`, `no answer`,
`proof did not verify` or a Steam cause), `sign-in refused: banned`, `public request refused: <state>`,
`held public request dropped`, `keys fetched again: <n> keys` and `keys not fetched: http <status>`.
