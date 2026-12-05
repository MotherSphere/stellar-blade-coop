# Characters

`coop character` puts one of SBO's characters on EVE in place of her own look. It is display only: EVE keeps her
moves, her equipment and her save. The character creator picks the character other players see. Its first open comes
at the first Online arrival.

The characters' meshes are in SBO's pak `zSBO_Characters_P`. That pak is not published yet. It ships with the next
release. Without it `coop character <name>` answers that the character is missing on this PC.

None of the character creator has been tested in game yet.

## The characters

`characters/roster.lua` holds 18 rows: 12 characters, with Lily in 7 outfits. The id is the console word. The look is
the number other players of the shared world receive for the character. A look number is never moved or reused. EVE
has no row: her look is 0.

| Id | Name | Look |
| --- | --- | --- |
| `tachy` | Tachy | 1 |
| `raven` | Raven | 2 |
| `kaya` | Kaya | 3 |
| `scarlet` | Scarlet | 4 |
| `hazel` | Hazel | 5 |
| `kara` | Kara | 6 |
| `enya` | Enya | 7 |
| `mothersphere` | Mother Sphere | 8 |
| `rael` | Rael | 9 |
| `roxanne` | Roxanne | 10 |
| `lily` | Lily | 11 |
| `lily_stargazer` | Lily (Stargazer Coat) | 12 |
| `lily_rainy` | Lily (Rainy Day) | 13 |
| `lily_shower` | Lily (Shower Day) | 14 |
| `lily_offduty` | Lily (Off-duty) | 15 |
| `lily_dayoff` | Lily (Day Off) | 16 |
| `lily_yorha` | Lily (YoRHa No.9 Type S) | 17 |
| `iberis` | Iberis | 18 |

## Console words

| Word | Does |
| --- | --- |
| `coop character <id>` | Puts that character on EVE. A Stellar Closet look is set aside first. It comes back at `coop character off` |
| `coop character <id> mix` | The same, with EVE's suit materials kept on the character's body |
| `coop character off` | Gives EVE her own look back |
| `coop character list` | Names the 18 ids with their names |
| `coop character` or `coop character status` | Prints the wear's status line |
| `coop character pick` | Opens the [character creator](#the-character-creator) on its Character tab |
| `coop character stage <id>` or `coop character stage eve` | Test word: shows that character, or EVE again, on SB's menu stage. It needs no Steam link |
| `coop character stage on` | Test word: the native part enters SB's menu stage. While it is on, SB's menu show plays on the stage |
| `coop character stage off` | Test word: gives the stage EVE her look back, then the native part leaves the stage |

Each answer shows as a notice on screen. `coop character <id>`, `off`, `status` and `pick` need the Steam link.
`coop character stage on` needs the native part. Without it `coop character stage off` only gives the stage EVE her
look back.

The worn character is kept in `coop-character.txt`. It goes on again at the next game start, once EVE is in the
world. A cutscene gives EVE's look back while it plays. A body the game puts on (a suit from SB's menu, `coop wear`)
sets the character aside until the next `coop character <id>`. EVE's own body back, at the end of Tachy Mode, brings
the character back. A row that keeps the character's own size changes how EVE's clips scale her bones while it is
worn.

## The character creator

The creator is one screen in SB's menu style with three tabs: Identity, Character and Confirm. It draws over SB's own
menu stage, the studio where SB's Esc menu shows EVE (`BP_Studio_GameMenu_C`).

### When it opens

- At the first Online arrival while no character is stored. An Online arrival is the first of these to turn on: an
  online session as host or guest, an arrival in the SBO lobby once its black hold is over, a join of the
  [shared world](../online/mmo.md), a shared world join refused with 428 `name_required`, or the SBO sign-in. The
  creator opens on the Identity tab. A renewal of the sign-in proof (`auth=` signing, expired or unreachable, then
  `ok` again) is no new arrival. The sign-in counts again only after a sign-out.
- `coop character pick` opens it on the Character tab.
- The Online page of the pause menu has a Characters block with one row, Character. The row shows the stored pick, or
  EVE when none is stored. Select closes the pause menu, then opens the creator on the Character tab. SB's menu close
  leaves the menu stage itself, so the stage is often still busy at that moment. The open then asks again every 250
  ms for 3 s. A refusal shows a notice on screen: the map has no menu stage, the menu stage is still busy after 3 s,
  or the creator cannot open now.

The arrival is checked once a second. The creator opens at the first check where every guard below passes. Once it
opened, Back on the Identity tab or a failed guard closes it with nothing saved. The next Online arrival asks again.
An arrival while the creator is already open (opened from the Online page) is spent.

The creator opens in the game world only. It needs EVE in the world and no cutscene, photo mode or pause. It stays
shut during a fight: EVE in battle, or an engaged enemy within 30 m. It also stays shut while EVE rides the bike,
wears the Doro look, holds the rifle out, plays an emote or wears a `coop wear` suit. A match, the lobby's arrival
hold, another SBO screen or another SBO panel that holds the game's keys keeps it shut as well. While it is open the
same guards run each second. A failed guard closes it with nothing saved. `coop off` and `coop ui reset` close it
the same way.

`Ending_P`, `Epilogue_P` and SB's title map have no menu stage. There the creator does not open. It waits for the next
map. A notice on screen says so. The wait reason goes to `UE4SS.log`: `creator: waits: no menu stage in this map: it
waits for the next map`. Two menu stages in the player's world refuse too (`two menu stages in this map: it waits for
one`), since the native part enters the one SB's tag finds.

### The viewer

The native part enters SB's menu stage the way SB's Esc menu does, with SB's own fade and view switch. Before the
enter it hides SB's HUD through SB's keyed HUD request, with its own key `SBOCreator`. The SBO chat entry and the gun
mode entry sit inside SB's HUD, so they go with it. Right after the enter it calls SB's own dressing of the stage EVE
(`FSBGameWorld::StudioPlayerEveAttaches`), the call SB's menu makes at the same point. She wears the player's suit,
hair and accessories with SB's physics, whatever row the player wears in the world.

The stage EVE wears the entry the list shows. The EVE entry gives back her dressed look and asks SB's dressing again.
On a new entry the creator plays SB's equip page shows: `Menu_Start` first, then `Menu_Loop` once `Menu_Start` is
over. `Menu_Loop` is played once per entry, as SB's equip page does. The studio drops it from its list of shows after
one pass (about 1.55 s). EVE's idle goes on. A row change plays no show. The game is not paused. The creator holds
the game's keys, so EVE does not move and Esc never reaches SB.

Left alone, the shows' camera sequences move the view closer and to the right. So from the first frame on the stage,
before `Menu_Start`, the creator places a camera of its own at a fixed view taken from the studio's place and turn
(`Stage.VIEW`, field of view 37.8). It switches the view to it with no blend. The whole figure stays centred above the arrows while the idle goes on. Before the native part
leaves the stage, the view goes back to the stage with no blend. SB's leave then gives the view back to EVE as after
its own menu.

The stage EVE shares her skeleton with the EVE in the world. A row that keeps the character's own size takes the
real size on that skeleton while it shows, whatever row EVE wears in the world. A row without it, the EVE entry and
the close give it back. While EVE wears such a row in the world, the real size stays on after the close.

At the close the stage EVE gets her dressed look back. Then the native part shows SB's HUD again and leaves the stage
with SB's fade. The HUD also comes back after a map change, after `coop off`, after SB's own menu closed the stage and
after a fault in the stage's game calls.

### Identity

A text box holds the SBO name. Select checks the name with the SBO server alone: nothing is set yet. A free name moves
on to the Character tab. The current SBO name moves on with no check. A name refused as too soon shows the date of
the next change. The next Select then moves on. Confirm sends no name after it. Every other answer stays on the tab
with its words under the box. An empty name, or one over 48 bytes, shows the length rule and sends nothing.

A build without the SBO sign-in shows the Steam name read only, with a line saying the SBO name comes with the
sign-in. Select moves on.

### Character

The list holds 13 entries: EVE first, then Tachy, Raven, Kaya, Scarlet, Enya, Mother Sphere, Rael, Roxanne, Lily,
Iberis, Kara and Hazel. It shows 12 rows and scrolls to keep the shown entry in view. An arrow under the list shows
while entries lie below it.

Under the figure the name sits between two arrows, with the count `n / 13`. Lily's seven rows are one entry. For Lily
a second row shows the outfit with `k / 7`. The outfit is the text between parentheses in the row's name. The plain
`lily` row shows "Default outfit".

Left and right change the entry, or the outfit while the outfit row has the focus. Up and down move between the two
rows. A mouse click on a list entry or an arrow does the same. The right pane reads the row: the size (her own or
EVE's), the animated face, the hair (physics or part of the body) and the number of outfits.

### Confirm

Select on Confirm does these steps in order:

1. Sets the checked name on the SBO server, when signed in and a new name was checked free.
2. Writes the pick to `coop-creator.txt` and to `coop-creator-unsent.txt`, the mark of a pick the server has not
   taken yet.
3. Sends the pick to the SBO server, when signed in.
4. Puts the pick on EVE through `coop character <id>`, or `coop character off` for EVE.
5. Gives the stage EVE her own look back, leaves the stage and closes.

### Keys

| Key | Pad | Does |
| --- | --- | --- |
| Q | LB | One tab back. It never closes the creator |
| E | RB | Select on the Identity and Character tabs. Nothing on Confirm |
| Arrows | D-pad | Move on the Character tab |
| Enter | A | Select |
| Esc | B | Back: one tab back. On the Identity tab it closes the creator |

Back on the Identity tab asks "Keep this choice?" when the pick changed since the open or a new name was checked
free. Select keeps it as
Confirm does. No (F, or Y on a pad) closes with nothing saved. Back stays in the creator.

While the Identity text box has the keys, letters, Space, Q and E type into it. Only the arrows, Enter and Esc reach
the creator.

## Where the choice goes

`coop-creator.txt` holds the pick: `eve` or a roster id. It is a separate file from `coop-character.txt`, which holds
the row worn now. The two differ after a `coop character <id>` typed in the console.

Signed in to SBO, the game asks the server for the stored character once per sign-in (`GET /v1/me/character`). It
waits up to 10 checks for the answer before it trusts the file alone.

- The server holds none and the file holds a pick: the game sends the file's pick (`PUT /v1/me/character`).
- The server holds another id: the server wins. The file takes the server's id. EVE wears it once, at the next check
  where every guard passes, unless a new pick changed the file in between.
- The server holds another id while `coop-creator-unsent.txt` holds the file's pick: the pick wins. The game sends it
  again. This covers a pick whose `PUT` failed: the server unreachable, a 429, or a character request still running.
- No answer, an older server without the route, or any refusal: the file decides.

The server's `set` answer, or a row that holds the marked pick, clears the mark.

The pick reaches other players in two ways:

- A friend over the Steam link: no new message. The ghost copies the meshes EVE wears, once the friend's game has
  `zSBO_Characters_P`. This comes from reading the code. No two-PC test has checked it.
- The shared world: the worn row's look number (0 for EVE) goes in `hello` and `presence`. A change while seated sends
  one `profile`. See [SBO shared world](../online/mmo.md#what-the-game-sends). Each viewer draws that player as the
  look's character ([Realm bodies for modders](../online/realm-bodies.md#the-body-build)). No game test has
  checked it yet.

## How it works

| File | What it holds |
| --- | --- |
| `mod/StellarCoop/Scripts/characters/roster.lua` | The 18 rows: meshes, face, hair, size, look number, Lily's group |
| `mod/StellarCoop/Scripts/characters/wear.lua` | A row on EVE's own components, kept in `coop-character.txt` |
| `mod/StellarCoop/Scripts/characters/size.lua` | The character's own size while a row with it is worn: a claim on the shared `core/skeleton_size.lua` |
| `mod/StellarCoop/Scripts/characters/front.lua` | `coop character`'s notices, the Stellar Closet look set aside first |
| `mod/StellarCoop/Scripts/characters/aside.lua` | The Stellar Closet look set aside, kept in `coop-character-closet.txt` |
| `mod/StellarCoop/Scripts/characters/commands.lua` | The console words |
| `mod/StellarCoop/Scripts/characters/stage.lua` | A row on the stage EVE's components, the post-hook on SB's rebuild of her (`NotifyBP_SetupTarget`), the menu shows, the view pin, the real size of a shown row, the native part's calls |
| `mod/StellarCoop/Scripts/characters/ui/creator.lua` | The creator's model: entries, tabs, counts, Select and Back, the guards' run |
| `mod/StellarCoop/Scripts/characters/ui/creator_view.lua` | The creator's screen in the kit |
| `mod/StellarCoop/Scripts/characters/arrival.lua` | The first Online arrival and the server's stored character |
| `mod/StellarCoop/Scripts/characters/wiring.lua` | The guards, the exports `character_creator`, `character_look` and `character_block`, the tick and stop |
| `native/src/characters/stage.h` | The stage's enter and leave as a state machine, tested on the host |
| `native/src/characters/stage_game.inc` | The game calls behind the stage's fault guard |
| `native/src/characters/stage_worker.inc` | The stage's log lines |

The characters tick runs every 250 ms: the wear first, then the stage, then the creator, then the arrival. Each part
runs in its own guard, so an error in one stops none of the others. It gives the shared world the worn row's look at
its first tick, then at each change (`realm look <n>`). `coop off` closes the creator, gives the
stage EVE her look back, leaves the stage, then stops the wear.

The native part exports `coop_stage_enter`, `coop_stage_leave`, `coop_stage_state` and `coop_stage_dress`. Lua loads
them from `StellarCoop.dll`. Each answers one word: `on`, `entering`, `busy`, `missing`, `off`, `leaving`, `wait` or
`idle`. The enter runs only while SB's studio is idle. A leave answered `wait` is asked again at each tick. The native part
finishes it itself after `coop off`. After a map change with the stage still entered, the native part calls SB's leave,
sets `SB.HLOD` back to 1, then counts the stage's scan effect out as SB's own finalizer does. While the map loads it
waits for the new world. A fault in the game calls turns the stage off for the run. When that happens while the stage
is entered, a notice asks the player to open and close the game menu: SB's own leave then gives the game view back. At the first tick of a new
Lua load, a stage still entered from the old load is left.

Log lines in `UE4SS.log` start with `[StellarCoop][CH]`:

- `creator: Online arrival (<entry>)`, with the entry `session`, `lobby`, `realm`, `named` or `signin`
- `creator: waits: <reason>`, once for each new reason
- `creator: open on tab <n> with <id>`
- `creator: the server holds no character: filled with <id>`
- `creator: the server holds <id>: coop-creator.txt takes it`
- `creator: the server holds <id>: <pick> was not sent yet, sent again`
- `creator: the menu stage is busy: asked again for 3 s`
- `creator: not opened from the Online page: <reason>`
- `stage <id>: real size on <n> bones` (`real size already on` when it was on), `stage <id>: real size not on: <reason>`
- `stage: view pinned at <x> <y> <z> pitch <p> yaw <y>, FOV <f>`, `stage: view not pinned: <reason>`
- `stage: entered (<answer>)`, `stage: left`
- `stage eve: not dressed again: <answer>`
- `stage: the native part stopped while the stage was entered: open and close the game menu to leave it`

`coop-link.log` gets `menu stage: left with SB's leave and SB.HLOD back to 1 after a map change (<n> this run)` for
each repair. A fault writes one `menu stage fault` line.
