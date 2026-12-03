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
| `coop sp seeds` | The Beta Seeds on this co-op save |
| `coop sp shop` | SP's rewards, one a line: number, name, tier, price, then `owned`, `not for sale`, `locked` or `needs …` |
| `coop sp buy <n>` / `coop sp buy <id>` | Buy reward `n` of `coop sp shop`, or the reward of that id, with Beta Seeds. The reply names the reward |
| `coop sp pay` | Pay the last run now instead of at the next 2 s check |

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

## Beta Seeds and the reward shop

A Survival Protocol run started from SBO pays Beta Seeds into Night Operation's wallet of this co-op save.
SP's rewards are bought with them. The code is in `economy/`.
`economy.lua` reads Night Operation's wallet only through its `seeds` export (`points`, `change`).
While Night Operation is off, nothing is paid or sold.

### Earning

A clear or a fail pays the waves reached times the tier's seeds per wave.
It adds each bonus whose boss died. A quit pays 0.
A payout of 0 (a quit, or a run that reached no wave) gets its ledger line `done` at once.
The wallet is not changed and no notice shows.

| Tier | Per wave reached | Sub-boss bonus | Final boss bonus | Full clear (20 waves) |
| --- | --- | --- | --- | --- |
| 1 | 1 | 5 | 15 | 40 |
| 2 | 2 | 7 | 20 | 67 |
| 3 | 2 | 10 | 25 | 75 |
| 4 | 3 | 12 | 30 | 102 |
| 5 | 4 | 15 | 35 | 130 |
| 6 | 5 | 20 | 60 | 180 |

### Prices

A colour version costs 15, an accessory version 25 and a track 15.
Each price is multiplied by the tier factor and rounded down: tier 1 x1, 2 x1.5, 3 x2, 4 x2.5, 5 x3, 6 x4.
A reward of kind `prime` costs 150.
A reward of a kind other than `colour`, `accessory`, `track` or `prime` has no price: `coop sp shop` shows it as
`not for sale`.

A reward is for sale only when its tier was cleared at least once.
An owned reward is never sold: owned in SP's catalogue or in SBO's bought list.
A reward with `needs` ids is sold once all of them are owned. SP's catalogue says which ids a reward needs.
SBO's repository holds no reward name: the names come from SP's catalogue.
A bought outfit shows after a game restart.

`coop sp buy` takes the reward's number in `coop sp shop` or its id.
An id is a word with an underscore, as `d1_c2`. A number is read first.
While a payout or a purchase is still pending, a buy answers that it is still being settled. Try again in a moment.

### Payout

`main/pass.lua` ticks `M.sp` every 250 ms. After the bridge, the economy works at most every 2 s.
It settles the ledger, then reads `sbo-result.txt`.
It pays the run when the result names this player's SteamID and co-op slot index and the ledger has no line for it.
A result for another slot of this SteamID stays on disk for its own save: `economy.request` refuses until that save's
ledger has its line.
A result for another SteamID is not held: the next request lets SP write over it.
A file that is half written, of another `version` or with a bad number is logged once and not paid.
While Night Operation's shop screen is open or its run is on, the payout waits for a later check.
The notice says `Survival Protocol: +N Beta Seeds, M in all.`
When the ledger, the bought list or the wallet cannot be written, the notice says the seeds could not be saved, once per
run. `UE4SS.log` says why.
`Ledger.pay` marks that case with a third value, `unwritten` (`Ledger.UNWRITTEN`).
For the wallet, the mark comes from the `seeds` export's `change`. The notice follows the mark, not the words of why.

Each payout and each purchase has a ledger line: `pay <run id>` or `buy <item id>`, the amount, the wallet count before,
the state. The line is written `pending` before the wallet changes and `done` after.
A pending line is settled by the wallet count alone, so a crash never pays twice.
A count that matches neither side marks the line `unclear`, changes nothing and is logged.

A ledger line that does not parse stops the ledger. Nothing is paid or bought. The file is not rewritten, so the line is
not lost.
The check logs `<ledger file> needs a look` once. `coop sp pay` and `coop sp buy` answer the same.

A file of SBO's that exists but cannot be opened is never written over.
The check logs why once and tries again at each later check.
`coop sp pay`, `shop`, `buy` and `economy.request` answer false and why. They do not raise.

`economy.request(tier, role)` writes SP's run request with a new run id, `<steamid>-<index>-<time>-<counter>`.
The tier is a whole number from 1 to 6. The role is `solo`, `host` or `guest`.
It refuses while `sbo-result.txt` holds an unpaid run of this save, or cannot be read or parsed.
It also refuses while that file holds a run of another save of this SteamID that the save's own ledger has no line for:
`another save has an unpaid Survival Protocol run`.
The cabinet will call it.

### The files

| File | Folder | Written by | Holds |
| --- | --- | --- | --- |
| `coop-night-<steamid>-<index>.txt` | `Mods\StellarCoop` | Night Operation | The wallet: one line, the count |
| `coop-sp-ledger-<steamid>-<index>.txt` | `Mods\StellarCoop` | SBO | The ledger lines of this co-op save |
| `coop-sp-bought-<steamid>.txt` | `Mods\StellarCoop` | SBO | The reward ids bought, one a line, for every save |
| `coop-sp-request.txt` | `Mods\StellarCoop` | SBO | The run request: run id, SteamID, slot, tier, role |
| `coop-sp-player.txt` | `Mods\StellarCoop` | SBO | This player's SteamID: its digits only, no line end |
| `sbo-result.txt` | `Mods\RoguelikeMode` | SP | The last run's result |
| `sbo-catalogue.txt` | `Mods\RoguelikeMode` | SP | The rewards and the cleared count of each tier |

SBO writes its files through a `.tmp` file and a rename.
When the rename fails, the complete `.tmp` stays. The file is never written in place.
While the file is missing, SBO reads its `.tmp`.
Seeds belong to a co-op save. Bought rewards belong to the SteamID.

SP reads `coop-sp-player.txt` to find `coop-sp-bought-<steamid>.txt`.
SBO writes it the first time the economy reads this player's SteamID and co-op slot in a Lua load.
`coop sp seeds` and `coop sp shop` write it too when it is not written yet.
A later check, buy or request writes it again only when the SteamID changed.

## Tests

`tests/lua/online/modes/sp/off_test.lua` checks load isolation.
`tests/lua/online/modes/sp/sp_test.lua` checks `coop sp`.
`tests/lua/online/modes/sp/coop_test.lua` checks encode, decode and a host/guest run on two fake links.
`tests/lua/online/modes/sp/economy/` checks earning and prices (`rules_test`), the file formats (`contract_test`),
the ledger (`ledger_test`), the shop (`shop_test`) and the payout, the console words' bodies, the request, the file
errors and `coop-sp-player.txt` (`economy_test`).
