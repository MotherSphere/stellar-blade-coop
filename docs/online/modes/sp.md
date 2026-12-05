# Survival Protocol

Module `online.modes.sp`. It starts a run of Schizo's Survival Protocol (SP) from the co-op save and brings EVE back
to that save after the run. It pays SP's runs in Beta Seeds and sells SP's rewards for them. It relays SP's own
online-session lines on SBO's Steam link. It ships SP's scripts (see
[Legacy scripts](#legacy-scripts-port-phase-1)) and no `spnet.dll`.

The module's own code holds no SP stage, tier or reward name. They come from SP's files at run time. Only SP's scripts
in `legacy/` hold them.

## Without Survival Protocol

SBO shows SP's parts only while SP's SBO mode is installed: SP's `Mods\RoguelikeMode\sbo-catalogue.txt` exists and
holds an `sbo=` line of 1 or more (`economy.installed()`). Otherwise:

- The SBO menu shows no Modes tab, no Survival Protocol row and no SP page. The menu reads as it did before SP was
  added.
- The cabinet and vending spots in SBO Xion show no hint. F5 there opens the SBO menu on its Online tab. View held
  there does nothing.
- `coop sp start` refuses: `no reward list yet: start Survival Protocol once` with no catalogue, or `this Survival
  Protocol has no SBO mode: update it` with a catalogue that has no `sbo=` line. Nothing is written.
- The relay neither reads `sbo-link-out.txt` nor writes `coop-sp-link-in.txt`. The economy writes no file:
  `coop-sp-player.txt` and the ledger wait for SP. Only the catalogue is looked for, at most every 2 s.

The check reads the catalogue at most every 2 s. Installing or removing SP shows at the next menu draw after that.

One case still shows SP's parts without a working SP: SP turned off in UE4SS's `Mods\mods.txt` while its catalogue
file stays. The row, page and spots show. A start goes to SP's stage without SP's scripts: no result comes.
The game's own Exit or `coop sp back` bring EVE back.

## What players see

| Command | What it does |
| --- | --- |
| `coop sp` / `coop sp status` | `sp: <mode>[ linked][ with <friend>], n=<players>[ (fake)], relay <n> out <m> in`: the link role, the partner, the player count and the SP lines relayed each way |
| `coop sp host` / `coop sp host friends` | Host the normal online session, friends only. It sends `coop host`'s line: `host friends <max_players>` |
| `coop sp host public` | Host the normal online session, public |
| `coop sp host invitation` | Host the normal online session, invitation only |
| `coop sp host closed` | Host the normal online session, closed |
| `coop sp join` | Join a friend's online session |
| `coop sp leave` | Leave the session |
| `coop sp invite` | Open Steam's invite dialog |
| `coop sp start <tier>` | Start a run of SP's tier 1 to 6 from the co-op save. Alone with no session, or as the host of any online session that is not a match lobby |
| `coop sp players <1-4>` / `coop sp players off` | Set a fake player count for tests, or clear it. It counts only while no one is linked: a linked pair is always 2. The status line shows `n=<n> (fake)` |
| `coop sp back` | Leave the run now: SB reloads the co-op save |
| `coop sp seeds` | The Beta Seeds on this co-op save |
| `coop sp shop` | SP's rewards, one a line: number, name, tier, price, then `owned`, `not for sale`, `locked` or `needs …` |
| `coop sp buy <n>` / `coop sp buy <id>` | Buy reward `n` of `coop sp shop`, or the reward of that id, with Beta Seeds. The reply names the reward |
| `coop sp pay` | Pay the last run now instead of at the next 2 s check |
| `coop sp menu` / `coop sp menu <tab>` | Open SP's menu on its last tab, or on `protocol`, `rewards`, `jukebox`, `online` or `settings`. A refusal gives the reason |

`friends_ask=on` adds `ask` to a public host or an invitation host. `coop host` does the same.

### SP's menu

SP has a full-screen menu of its own in Stellar Blade's Settings-page widgets (`ui/menu.lua` for its rows,
`ui/menu_view.lua` for the drawing). It opens from:

- the first row of SP's page, Open Survival Protocol (it closes the SBO menu first);
- the cabinet spot (PROTOCOL) and the vending spot (REWARDS) in SBO Xion;
- the SP clerk's Survival Protocol (PROTOCOL) and Beta Seeds shop (REWARDS) choices;
- `coop sp menu [tab]` in the console.

It opens in the game world only. It refuses with the game paused or showing a menu, in photo mode, during a cutscene
or while another screen holds the input. The same reasons close it, as do a map change and `coop ui reset`.

| Tab | Left list | Rows |
| --- | --- | --- |
| PROTOCOL | SP's tiers | Start run (Leave the run while a run is on, Select twice within 3 s), the tier's best wave and clears, its owned colourways, accessories and tracks |
| REWARDS | SP's tiers | The wallet, then the tier's rewards with Owned, Locked, Needs ..., Not for sale or the price. Select twice within 3 s buys |
| JUKEBOX | none | Track (left and right step through SP's unlocked tracks), Play or Stop, Now playing. A close stops a track the menu started |
| ONLINE | none | Status, then the page's online rows: host, join, invite, leave (twice) |
| SETTINGS | none | Music volume and SP sounds: Quieter, Normal or Louder |

LB and RB on a pad, E and Q on a keyboard, or a mouse click on a tab, change the tab. Up and down move. Right or Select goes from the left
list into the rows. Left and Back go back to the list. Back on the list closes. The mouse picks a tab, list item or row once it moves onto it.
Every action works by pad and by keyboard and mouse.

Its art is Survival Protocol's own, read from `Mods\RoguelikeMode`: the focused tier's three background layers
`Backgrounds\<d1..d5|omega>\sp_bg_<tier>_<L0_sky|L1_far|L2_mid>_2048x1152_v02.png`, dimmed under Stellar Blade's
menu shades. The detail pane's icons come from `Icons\` (`sp_icon_<n>_<colour>.png` for a tier, `reward_*.png` and
`track_<role>.png` for rewards and tracks, their `_sil.png` silhouette when not owned). One PNG is imported per frame
at most. Two tiers' backgrounds are held at a time. A missing file leaves the black screen behind it and is logged
once. The record, the owned counts, the jukebox and the audio need SP's scripts (`legacy/`): without them those rows
fall back to the catalogue or to one row that says why.

### SP's page

The SBO menu's Modes tab has a Survival Protocol row while SP's SBO mode is installed, in every session state.
Select opens SP's page and puts its title on the status line. Back returns to that row. LB and RB (Q and E) reach the
tab like any other. Every row works by pad and by keyboard and mouse. Each row runs its
`coop sp` word through the console's checks, so `coop off` refuses it and the log line is the console's. The answer
shows as the note under the rows.

| Heading | Rows |
| --- | --- |
| (none) | Open Survival Protocol: closes the SBO menu, then opens SP's menu on PROTOCOL |
| Runs | Leave the run, while a run is on: a second Select within 3 s runs `coop sp back`. Then one row per tier of SP's catalogue, its name and Open or Locked. Select on an open tier runs `coop sp start <tier>`. A locked tier says to clear the one before it in SP |
| Runs | Not available now, when the catalogue cannot be read or the save is not a co-op save: Select shows why |
| Online | With no session: Host a session and Join a friend. Host opens the normal online session with the Who can join and Players settings. As the host: Invite a friend (Steam) and Leave the session. As a guest: Leave the session. Leave needs a second Select within 3 s. No rows before the Steam link is up |
| Beta Seeds: n | SP's rewards under a heading per tier, each with Owned, Not for sale, Locked, Needs another reward or its price. A refused buy answers at once. Otherwise the first Select asks and a second Select of the same row within 3 s buys |
| Outfits show after a game restart | A note under the shop |

A heading with no row under it is not shown. The page is never empty.

### The spots in SBO Xion

Two spots in SBO Xion open SP's menu: the cabinet on PROTOCOL, the vending kiosk on REWARDS. Within 1.5 m of a
spot the hint reads `F5  Survival Protocol` or `F5  Beta Seeds shop`. F5, or View held on a pad, opens the menu
there.

Both spots are in the underground district, read in game on 3 December 2026. The vending spot is in front of the
vending kiosk's two machines at (-385, 6648, -962). The cabinet spot is 3.8 m away, between the pillars next to the
kiosk, at (-84, 6875, -962). There is no cabinet model yet.

The menu's Start run starts the run as the page does. EVE first leaves SBO Xion for her last co-op save. After the
run she stands where that save put her, not at the cabinet.

### The SP clerk in SBO Xion

A Xion guard, the SP clerk, stands beside the stall keeper at the vending kiosk. Talk to him with the game's own Talk
prompt. His choice box lists `Survival Protocol`, `Raid bosses`, `Beta Seeds shop` and End Conversation. Each of the
first three plays the end of his dialogue. 3 s later, once the game is not paused, SP's menu opens on PROTOCOL, the
co-op menu opens on the raid page's first raid row, or SP's menu opens on REWARDS. The labels are the
menu's words in the menu's language, written when he comes. The kiosk's machines stay scenery. The two spots above
stay as they are.

He comes at each SBO Xion load with SP installed, on any save. `xion/clerk.lua` does this in memory for the game run
and saves nothing:

1. Three unused test rows of `TheaterSelectDataTable` get the labels and the exec `Success4`, his graph's End
   Conversation: `Test_TS_SYS01_Spotter_Choice_1` (ID 180), `Test_TS_SYS01_Spotter_Choice_2` (181) and
   `Test_TS_Emil_Choice_2` (185). Each is checked, written and read back.
2. `spclerk on`: the native part points the cache entry of his choice list `TS_Xion_Barry_Choice_TEST` at those three
   rows and Barry's End Conversation `TS_Xion_Barry_Choice_TEST_4` (`native/src/online/modes/sp/xion/clerk.h`, a copy
   of Night Operation's `roxanne.h`). He comes only once the `spclerk` line reads `on`, so the list's own rows (Barry's
   shop and two SubQuest017 rows) never show. Until it reads `on` Lua asks `on` again every 2 s (a load can keep the
   rows' gate shut). After 10 s without `on` the clerk stops for that load.
3. The unused spawn row `Test_Dialogue_01_E_CharS_022` (ID 75024022) becomes a ZoneEvent spawn of `N_XionGuardA` in
   zone `Zone_SBO_Xion`, at `TeleportPoint_Xion_MultiPlay`, with SaveType 0, no path and the graph
   `Xion00_NPC_Barry_Test`. Its despawn filter `LV_TempTestMap_LevelTargetFilter_001` (ID 6604001) is pointed at it.
   Then `CreateSBZoneEvent(0, row)`. He is looked for every 3 s until +30 s and moved to the kiosk at
   (-484.6, 6624.0, -962), yaw 159.

Leaving SBO Xion takes him with the map and asks `spclerk off`. `coop off` fires `CreateSBZoneEvent(5, filter)` while
EVE is in SBO Xion. The native part takes no request after `coop off`: his list keeps our four names until the game
restarts. Only his test graph shows that list. No other SBO module edits these rows.

`coop sp clerk` (or `coop sp clerk status`) gives his step and the `spclerk` line. `coop sp clerk here` moves him to
EVE and logs the place as a `KIOSK={...}` line, to set his place after a game test. `coop sp clerk go`, a test tool,
moves EVE to 1.5 m from his place at the kiosk, in SBO Xion only. The log lines start with
`[StellarCoop][SP] clerk:`.

## A run from the co-op save

`coop sp start <tier>`, the page's tier rows and the cabinet start a run the same way:

1. SBO checks first. A refusal writes no file and asks nothing of the native part. It refuses after `coop off`, off a
   co-op save, before the Steam link is up, in an online session as a guest (the host starts the run), for a tier SP
   does not list or has locked, while a run is under way, while Night Operation's shop screen is open or its run is
   on, while an SBO lobby session record is open or while `sbo-result.txt` holds an unpaid run. It also refuses when
   `coop-status.txt` has no `sprun` line (the native part is off or older).
2. In SBO Xion, EVE first goes back to the co-op save (`sprun back`). The start goes on 5 s after she is there
   (`Run.SETTLE`). A start on the frame her map load ended crashed SB in the stage's load.
3. SBO writes SP's run request `coop-sp-request.txt` with a new run id, then asks `sprun start <tier> <stage>`. The
   stage word is the tier's stage in SP's catalogue.
4. The native part checks the game state, makes SB's full save of the co-op save and waits for its write. It then
   starts SP's stage through SB's Boss Challenge entry. The game's own Boss Challenge screen never shows. SP arms the
   run from the request.
5. SP writes `sbo-result.txt` at the end: a clear, a death or its own leave (ESC or its EXIT row, `ended=quit`). 3 s
   later SBO asks `sprun back`. SB reloads the co-op save as it was before the run. A way back that the game refuses
   for now (a cutscene, photo mode, the death screen past its prompt) is asked again every 2 s.
6. The run's Beta Seeds are paid on that save once (see [Payout](#payout)).

`coop sp back` and the page's Leave the run end a run at once. The game's own Exit buttons still lead to the title:
load the co-op save there.

SBO removes the request after a refusal, a result, the game leaving the run and at each Lua load with no run on. It
tries again each tick until the file is gone, so a request left behind never arms a later run.

A Lua reload during a run takes it up again from the native part's status line.

The outcome of a run goes to `UE4SS.log` as `[StellarCoop][SP] run over: …`. No notice shows on screen.

### The native part's words

Lua writes `sprun list`, `sprun start <tier 1-6> <stage word>` and `sprun back` to `coop-request.txt`. The stage word
is 1 to 40 of `A-Z a-z 0-9 _`. `coop-status.txt` gets one line:

```
sprun=<verb> asks=<n> why=<word> tier=<t> saved=<0|1> start=<al> arrived=<0|1> back=<al> returned=<0|1> left=<0|1> ended=<none|results|death> newest=<slot> slot=<slot> held=<byte>
```

`sprun=off` before the first request of a game run. `sprun=fault asks=<n> where=<text>` after a fault, which stops
the part until the game restarts. `-` is a value not read or a call not made.

`why=` is `none` or the refusal: `off`, `build`, `fault`, `client`, `names`, `coop`, `slot`, `newest`, `busy`, `run`,
`retry`, `flow`, `phase`, `warp`, `camp`, `reload`, `logic`, `theater`, `photo`, `nosave`, `inzone`, `manager`,
`queue`, `unsaved`, `timeout`, `key`, `game`, `nostart`, `left`, `dying`, `exiting`, `source`, `notrun`, `notarena`,
`stuck` or `verb`. `native/src/online/modes/sp/run.h` says what each means. `newest` refuses a start when the title's
newest save slot is not the loaded slot: SB builds the arena loadout from the newest slot.

`stuck` means SB refused its reload after the run's flags were written. Quit to the title without saving.

The native part runs on the game thread behind its own fault latch. `held=` is read for the game test only.

For the SP clerk, Lua writes `spclerk on` and `spclerk off` (`Command::sprun` 4 and 5 in `link/protocol.h`, through
the `sprun` dispatch). `coop-status.txt` gets a second line after the `sprun` line:

```
spclerk=<unread|absent|on|off|other> asks=<n> want=<on|off> why=<none|unread|absent|other|name|alloc|busy|net|gate>
spclerk=fault asks=<n> where=<text>
```

`off` is the list's own four rows. `absent` means SB's select cache has no entry for the list. `other` is an entry
that holds anything else: it is never touched. The swap runs on the game thread from the `sprun` part's tick, under
its own fault latch and the rows' gate (net mode 0, no logic task in flight), so not after `coop off` or after a
fault of the run part.

## Online sessions

A run is played in the normal SBO online session: any session we host that is not a match lobby (`coop host`, the
menu's Host a session or `coop sp host`). A match lobby does not carry SP's lines: `coop sp start` refuses there.

- The host's `coop sp start <tier>` (or the page) starts the host's run. Once SB's entry has started it, SBO sends
  `spstart <tier> <run id>` on the mode line.
- Stage 1 is pair-only. With 2 or more guests linked the host's start is refused with the on-screen line
  `Survival Protocol takes 2 players for now` (`sp.start.pair_only` in every `ui/text/` file). A guest who joins
  while another guest is in the run gets no `spstart`: she stays in the open world. The host's `UE4SS.log` says so.
- The guest's SBO then starts its own run of that tier with role `guest`. SP decides whether the tier is open for the
  guest. A refused guest start shows only in the guest's `UE4SS.log`.
- SP's own lines go through SBO as they are. SBO never reads them.

The relay's files:

- SP writes `sbo-link-out.txt` in `Mods\RoguelikeMode\`: lines `<seq>|<line>`, the newest 64. SBO sends each line
  with a seq above the last one taken on the mode line with word `sp`, 2 a pass at most. Lines from before the Lua
  load, or that come while no one is linked, are not sent. The file is not read while no one is linked.
- SBO writes `coop-sp-link-in.txt` in `Mods\StellarCoop\`: first `link=<up|down> role=<host|guest|none> n=<players>`
  with ` rev=<k>` (online.group's revives of us in this run, none while 0) and ` fail=alldown` when they apply, then
  `<seq>|<line>` for each `sp` line heard, the newest 64. The seq only rises. The first pass, the session's end and
  `coop off` write `link=down`. Without SP installed the file is not written.
  `n` is 2 while the pair is linked. Otherwise it is the fake count of `coop sp players`, or 1.
- SP writes `sbo-wave.txt` in its folder: `run=<id> wave=<n> seq=<k> state=<hold|run|end>`, with `down=<0|1>` once SP writes it. The
  `sp_party` export (`n()`, `in_run()`, `wave()`) hands the player count, the run's phase (`in_run()` is true while
  the phase is `run`) and that line (`{run, wave, seq, state, down}`, `down` a boolean, nil when the file is missing
  or bad) to `online.group`.

Both files are rewritten whole through a `.tmp`, a remove and a rename. A reader takes the `.tmp` while the file is
missing.

Ghosts stay `online.partner`. Revive stays `online.group`. Shared enemies stay `fight.enemies`. SP's partner puppet
stays off in SBO mode: the partner is not seen in the arena.

The SBO lobby has no Survival Protocol match mode: a match lobby does not carry SP's lines. Players use the normal
online session.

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
An `unclear` line keeps its key, as `done` and `pending` lines do: the same run, item or key is never paid or charged
again. Only a `dropped` line frees its key.
A rewrite keeps only the newest 100 `done` world tier lines (`pay wt-<n>`, `Ledger.WORLD_KEEP`). Every other line
stays.
The 2 s check parses the ledger only when the ledger or `sbo-result.txt` changed, or a line is still `pending`.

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
The run (`run/run.lua`) calls it right before `sprun start`, never before a reload of SBO's own.

### The files

| File | Folder | Written by | Holds |
| --- | --- | --- | --- |
| `coop-night-<steamid>-<index>.txt` | `Mods\StellarCoop` | Night Operation | The wallet: one line, the count |
| `coop-sp-ledger-<steamid>-<index>.txt` | `Mods\StellarCoop` | SBO | The ledger lines of this co-op save |
| `coop-sp-bought-<steamid>.txt` | `Mods\StellarCoop` | SBO | The reward ids bought, one a line, for every save |
| `coop-sp-request.txt` | `Mods\StellarCoop` | SBO | The run request: run id, SteamID, slot, tier, role. Removed after the run |
| `coop-sp-player.txt` | `Mods\StellarCoop` | SBO | This player's SteamID: its digits only, no line end |
| `sbo-result.txt` | `Mods\RoguelikeMode` | SP | The last run's result. A request SP refused gives `ended=quit` and `why=<word>` |
| `sbo-catalogue.txt` | `Mods\RoguelikeMode` | SP | The rewards, the cleared count of each tier, `sbo=<n>` (SP's SBO mode) and one line a tier: `tier=<1-6>\|<open 0/1>\|<stage word>\|<name>` |
| `sbo-link-out.txt` | `Mods\RoguelikeMode` | SP | SP's online-session lines for the partner |
| `sbo-wave.txt` | `Mods\RoguelikeMode` | SP | The run's wave, its start seq and state |
| `coop-sp-link-in.txt` | `Mods\StellarCoop` | SBO | The link state, the player count and the partner's SP lines |

SBO writes its files through a `.tmp` file and a rename.
When the rename fails, the complete `.tmp` stays. The file is never written in place.
While the file is missing, SBO reads its `.tmp`.
Seeds belong to a co-op save. Bought rewards belong to the SteamID.

SP reads `coop-sp-player.txt` to find `coop-sp-bought-<steamid>.txt`.
SBO writes it the first time the economy reads this player's SteamID and co-op slot in a Lua load.
`coop sp seeds` and `coop sp shop` write it too when it is not written yet.
A later check, buy or request writes it again only when the SteamID changed.

## How it works

| File | Job |
| --- | --- |
| `wiring.lua` | Builds the economy, the run, the relay (`M.sp`), the page (`M.sp_page`), the spots (`M.sp_spots`) and the clerk. `uses` Night Operation (the wallet), the SBO lobby (its record) and raid bosses (its `raid_page`, for the clerk) |
| `commands.lua` | `coop sp` and its words |
| `coop.lua` | The relay of SP's lines and SBO's `spstart`. `coop sp start` picks the role here: solo, or host in a session |
| `run/run.lua` | The run: the checks, the way out of SBO Xion, the request, `sprun start`, SP's result, `sprun back`, the request's removal |
| `economy/` | Beta Seeds: the catalogue and result files, the ledger, the shop, the payout, the run request |
| `ui/page.lua` | SP's page on the SBO menu's Modes tab |
| `xion/spots.lua` | The cabinet and vending spots in SBO Xion and their hint |
| `xion/clerk.lua` | The SP clerk: his rows, `spclerk on`, his spawn and despawn, his picks. A copy of Night Operation's recruiter spawn and Roxanne's choices |
| `native/src/online/modes/sp/xion/clerk.h` | The clerk's select cache swap with no Windows call, a copy of Night Operation's `roxanne.h`. `run_game.inc` runs it on the game thread, `run_worker.inc` takes `spclerk on` and `off` |
| `native/src/online/modes/sp/run.h` | The native trip with no Windows call: the guards, the stage pick by its word, the trip's states, the status line. `run_game.inc` reads the game and calls SB on the game thread. `run_worker.inc` takes Lua's requests |

`main/pass.lua` calls `M.sp.tick` every 250 ms, also after `coop off` (the relay then writes `link=down` once and
does nothing more). The clerk ticks after the relay, also after `coop off`. The relay runs the run's tick after its own. The run's tick runs the economy's payout only while
no run is under way.

The shared menu code reaches the module only through its exports. `main/ui.lua` hands `M.sp_page` to the menu.
`main/pass.lua` asks `M.sp_spots.hint` for the hint. `main/keys.lua` and `main/input.lua` ask `M.sp_spots.press` before
they open the normal menu.

### Legacy scripts (port phase 1)

SP's scripts at its tag `sp-port-base` (2e9967b) are in `mod/StellarCoop/Scripts/online/modes/sp/legacy/`: all of
them except `spnet.lua`. Each copy has SBO's license lines and one line that names its source. In `main.lua` the
`RL_ONELOOP` line is set to `true`. The other edits are marked `(SBO port)` and named in each copy's source line:
`main.lua` loses its dead UE4SS 3.x timer branch and sends its zone events through one guarded call. One of its comments that named
`SBBlueprintLibrary`'s `CreateSBZoneEvent` with a dot is reworded. `hazards.lua`'s
Ctrl+I hi-res shot only logs a line.

- `legacy/host.lua` loads them when the module starts, in an environment of their own. SP's globals, its
  replacements of `RegisterHook`, `ExecuteWithDelay`, `print` and the other UE4SS functions and its timer queue stay
  there. `_G` and the other modules see no change.
- Each copy is loaded under the name `Mods\RoguelikeMode\Scripts\<file>.lua`. SP's own path code then finds
  `Mods\RoguelikeMode`: SP's state files and media stay there in this phase. No file is read from
  `Mods\RoguelikeMode\Scripts`.
- The installed SP must be off: `RoguelikeMode : 0` in UE4SS's `Mods\mods.txt` and no `Mods\RoguelikeMode\enabled.txt`.
  With it on, or without a `Mods\RoguelikeMode` folder, nothing loads and `UE4SS.log` gets one line that says why.
- SP's timers run from `main/frame.lua` through the `sp_frame` export, once a frame.
- `coop off`, or this module off in SBO's settings, pauses SP: its hooks, keys, map hooks and timers return at once.
- `spnet.lua` is not shipped. SP's `dofile` and `require` of it get a stand-in whose net is never available. With SBO
  installed SP's co-op then runs on `sbonet.lua`, whose files SBO's relay carries over the link.
- A raise while SP loads stops the load there. `UE4SS.log` gets one line with the message.
- SP's zone events pass `RL_ZONE.allowed` (`tests/tools/matchmaking_scan_test.py` holds the Ghidra proof and the
  check of SP's installed pak): a fixed list of named rows. Kind 2 goes to 88 of the effect rows SP's scripts name and
  to the heal row `SE_10_E_ActorEff_011`. `RL_AE_RavenPhase2`, `RL_AE_ScarletPhase2`, `RL_AE_ElderPhase2` and
  `T_Item_RecoveryItems` stay refused. Kind 13 goes to SP's refill and LP rows. Kind 32 goes to the six arenas' finish
  rows. Any other row is refused.
- Kind 22 (ZonePhaseEvent) goes to SP's 318 RL phase rows only: for each prefix `RL_`, `RL2_` .. `RL6_` the rows
  `Phase_001` to `Phase_008`, `Phase_010` to `Phase_018` and `PB1_<boss>`, `PB2_<boss>` for the 18 bosses of
  `generated.lua`. SP's waves, its boss waves (wave 10, wave 20 and a raid's final boss), a join at a wave, SP's wave
  kicks and resyncs and the host's phase relay therefore run in SBO. Why: SP's pak replaces the game's
  ZonePhaseEventTable. Each of those rows runs only kinds 0 and 2. Its spawns (kind 0) name SP's own spawn rows, whose
  event fields are all empty. Its actor effects (kind 2) name SP's own effect rows, which have no event field. It starts the next phase only
  through its NextPhaseEvent, which names another row of the list. No row in that closure has kind 15, 16 or 19 (the
  matchmaking kinds) or a nested kind 22. The names SP's script can build with no row behind them (`Phase_000`,
  `Phase_009`, `Phase_019` and `Phase_020` of each prefix) stay refused. The game would fire nothing for them, so no
  SP feature is lost. Any other name sent with kind 22, also by the host's relay, is refused.
- Kind 0 (Spawn) goes to SP's 150 split and Tachy spawn rows only: for each prefix `RL_`, `RL2_` .. `RL6_` the rows
  `SPLIT_01_E_CharS_001` to `SPLIT_12_E_CharS_002` (`GEN.SPLIT_ROWS`) and `TACHY_E_CharS_001`. SP's split, zombie
  swap, wave floor, online extra enemies and Tachy therefore run in SBO. Why: all five event arrays of those rows are
  empty. Their characters and those characters' effects name no zone event or phase row. The game fires a spawned
  actor's events only from its own row, which it finds by the row's Id. The arena starter rows (for example
  `Xion_Boss_Mann_E_CharS_001`, whose death starts the waves through a ZonePhaseEvent) stay refused. Any other name
  sent with kind 0 is refused.
  The first refusal of each kind and row logs one line.
- SP's UE4SS 1.3 thread gate (`RL_ONELOOP` in `main.lua`) reads `IsInGameThread` as UE4SS gives it. On "Stellar
  Blade UE4SS 1.3" it drops new objects made off the game thread, as with SP alone. SBO UE4SS v4 queues those
  constructions and runs them later on the game thread, so they reach SP.

`tests/lua/online/modes/sp/legacy/host_test.lua` checks the host with the real copies and fake UE4SS functions.

### The waiting notice

During a solo run while you host with no one linked, one line sits on the right edge of the screen (`ui/notice.lua`,
kit group `sp_notice`): `SP host · open to join (1/4)`. The second number is the `max_players` setting (4 when it is
missing). An SBO host session with no run shows no line. It is hidden when linked, as a guest, in the run's other
phases, with the game paused (menus, cutscenes) and in photo mode. Its words are `sp.notice.open` in every `ui/text/`
file.
`tests/lua/online/modes/sp/ui/notice_test.lua` checks it over a fake kit.

## Not done yet

- Tested in game on 3 December 2026, solo by keyboard: SP's leave, a death paid once, the page's start and leave, no
  second payout, both spots in SBO Xion and the cabinet's start. Not tested yet: the way back from a clear, a buy, the
  pad, two players over the link.
- No on-screen notice for a run's end, a refused start after the save or a refused guest start. They go to
  `UE4SS.log`. The page does not show a run's last outcome.
- The guest answers nothing to the host's start. Only SP's own lines tell the host the guest's state.
- A start the native part refuses on the host (a cutscene, photo mode) never starts the guest.
- In a match lobby the host's run runs alone: mode lines do not pass there. Nothing refuses a host start in one.
- A Lua reload on the host between its start and the arena loses the start sent to the guest.
- With this module off in SBO's settings, an old `link=up` left in `coop-sp-link-in.txt` by a crash stays until the
  module is on again.
- SP turned off in UE4SS with its catalogue file kept: see [Without Survival Protocol](#without-survival-protocol).
- The page's words are English in every language file until they are translated.
- The SP clerk has not run in game. To read there: whether `CreateSBZoneEvent(0, row)` spawns him with zone
  `Zone_SBO_Xion`, whether the Lua write of `CharacterAlias[1]` sticks, whether the select cache holds his list
  (`spclerk=on`), his place at the kiosk, the camera on his choice box (the theater attaches `N_Barry`), the picks by
  pad and by keyboard. SB may spawn a row once per game run: a second SBO Xion load may need a game restart.

## Tests

`tests/lua/online/modes/sp/off_test.lua` checks load isolation.
`tests/lua/online/modes/sp/sp_test.lua` checks `coop sp`.
`tests/lua/online/modes/sp/coop_test.lua` checks the relay on a fake link and in-memory files: the seq rules, the
lines not sent, the per-pass cap, the `link=` line, the host's `spstart` and the guest's start.
`tests/lua/online/modes/sp/run/run_test.lua` checks the run: each refusal with no file written, the way out of SBO
Xion, the order of the request and `sprun start`, the result and the way back, the request's removal and a Lua
reload mid-run.
`tests/lua/online/modes/sp/ui/page_test.lua` checks the page's rows and selects.
`tests/lua/online/modes/sp/xion/spots_test.lua` checks the spots with made-up places (in the test file only).
`tests/lua/online/modes/sp/economy/` checks earning and prices (`rules_test`), the file formats (`contract_test`),
the ledger (`ledger_test`), the shop (`shop_test`) and the payout, the console words' bodies, the request, the file
errors and `coop-sp-player.txt` (`economy_test`).
`tests/native/online/modes/sp/run_test.cpp` checks the native trip's guards, stage pick, states and status line.
`tests/lua/online/modes/sp/xion/clerk_test.lua` checks the clerk over a fake game side: his rows (none of another
module's, in `clerk.h`'s order), the labels, no spawn before `spclerk=on`, the look and the kiosk, a pick and its page,
nothing without SP, `spclerk off` on leaving, the despawn on `coop off` and `coop sp clerk`.
`tests/native/online/modes/sp/xion/clerk_test.cpp` checks the swap against fake memory: on, off, a moved element
array, an entry the game rebuilt and the refusals.
`tests/lua/main/menu_test.lua` checks the Modes tab, the page and the spots with the real `main.lua`, with SP and
without it.
