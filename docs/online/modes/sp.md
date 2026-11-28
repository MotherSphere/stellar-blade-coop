# Survival Protocol

Module `online.modes.sp`. It carries Survival Protocol's online-session lines on SBO's Steam link.
It ships no `spnet.dll`.

The line text follows Schizo's Survival Protocol scripts. Transport is the Link mode line, word `sp`.

## What players see

| Command | What it does |
| --- | --- |
| `coop sp` / `coop sp status` | Link role, whether a partner is linked, protocol version |
| `coop sp host` / `coop sp host friends` | Host a friends-only online session for 2 players |
| `coop sp host public` | Host a public online session for 2 players |
| `coop sp host invitation` | Host an invitation online session for 2 players |
| `coop sp host closed` | Host a closed online session for 2 players |
| `coop sp join` | Join a friend's online session |
| `coop sp leave` | Leave the session |
| `coop sp invite` | Open Steam's invite dialog |

`friends_ask=on` adds `ask` to a public host or an invitation host. `coop host` does the same.

The Survival Protocol menu, arenas, waves, modifiers and hazards are not in this module.
A match lobby's start line for `sp` does not launch a run.
Ghosts stay `online.partner`. Revive stays `online.group`. Shared enemies stay `fight.enemies`.

The lobby menu lists Survival Protocol. Search and Private match ask for mode `sp`. That lobby holds 2 players.
Mode lines are refused inside a match lobby.

The CO-OP menu's Survival Protocol row shows while this module is on and no session is open.
Select sets Players to 2. It then runs `coop sp host` with Who can join.

## How it works

`coop.lua` encodes host lines and guest lines (`h sp …` / `g sp …`, version `016`).
It sends them with `M.link.mode_line('sp', line)`.
It reads them with `M.link.take_mode('sp')`.
Session words call `M.link.request`.
A host word ends in `2`, so the session holds 2 players.
`sendFast` returns false. No position stream is sent.

`main/pass.lua` calls `M.sp.tick` every 250 ms while the mod is on.
The tick steps the bridge with an empty run until a caller passes `tick(env)`.
Idle lines go out while a partner is linked.
Mode lines are refused inside a match lobby (`link/core/lines.inc`). The 2-player match mode is a separate path.

## Tests

`tests/lua/online/modes/sp/off_test.lua` checks load isolation.
`tests/lua/online/modes/sp/sp_test.lua` checks `coop sp`.
`tests/lua/online/modes/sp/coop_test.lua` checks encode, decode and a host/guest run on two fake links.
