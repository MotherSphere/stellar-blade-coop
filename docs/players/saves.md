# Saves and save safety

The step-by-step procedures for players are in [INSTALL.md](../../INSTALL.md#saves-and-steam-cloud).

## What the mod reads and writes

- The mod writes one of your own saves (`StellarBladeSave00.sav` to `04.sav`) only when you export a co-op save over
  it with `coop saves export` (see [Co-op saves](#co-op-saves)), after a backup of that save. It never writes your
  unlocks or equipment. It changes the inventory only when you buy in Night Operation's shop (`coop nightop buy`) or
  send and take a gift (`coop gift`, see [cutmenus/menus.md](../cutmenus/menus.md#cut-mailbox-coop-gift)), on a co-op save, so the items
  land in or leave that co-op save, or when you pay 500 betacrystal to bring the bike back at Xion, on any save (see
  [vehicles/bike.md](../vehicles/bike.md#bringing-it-back-at-xion)).
  The shop's points (see [online/modes/nightop-shop.md](../online/modes/nightop-shop.md)), the gifts' mailbox and the place where
  you left the [bike](../vehicles/bike.md#where-the-bike-stays) (`coop-bike-<steamid>-<saves><index>.txt`, one file per Steam
  account and save) are kept in the mod folder, not in a save, so restoring a save backup does not change them.
- The native part reads your saves only to make their co-op copies, `StellarBladeCoop00.sav` to `04.sav`, on a
  `saves convert` or `saves coop` request at the title. The question on the title screen and `auto_coop_save=always`
  send `saves coop` (see [Co-op saves](#co-op-saves)); `coop saves convert` and `coop saves coop` send them by hand. It
  also writes `StellarCoopSaves.txt`, which records each copy's size and write time, and, whenever that file does not
  exist yet, a backup of every `StellarBlade*.sav` of the account in
  `%LOCALAPPDATA%\SB\Saved\StellarCoopBackups\<UTC time>\`, before the first copy. On a `saves export` request it
  reads a co-op copy and writes it over the save you named, after a backup of that save in the same folder. The rules
  are in [dev/safety.md](../dev/safety.md#safety-design).
- With the experimental shared quests on (the default), the native part also writes `StellarCoopQuests00.txt` to
  `04.txt` beside the co-op copies: the record of the quest steps shared on that co-op slot, through the same name
  check. On the guest's side, her game makes the host's quest steps through its own quest functions, in the co-op save
  it plays.
- `coop shortcut load` (with `shortcut_load=on`, the default) writes a cleaned developer save as `StellarBladeCoop04.sav`
  and its mark `StellarCoopShortcut04.txt` beside it, through the same name check (see [Co-op saves](#co-op-saves)).
- With `sbo_lobby=on` (the default), the native part keeps a copy of each co-op save before the game
  writes over it, and removes the oldest of those copies (see [Copies before each save](#copies-before-each-save)).
- When the question shows, Lua checks whether a co-op copy exists, to name its first choice: it opens each
  `StellarBladeCoop0N.sav` and closes it at once, without reading it.
- Apart from enemy stats with the experimental shared enemies (`coop fight`, on by default, co-op saves only), the quest
  steps of the experimental shared quests (`coop quests`, on by default, co-op saves only), a Night Operation run's
  state (its waves, timer, score and end) and the consumables sent with `coop gift` (co-op saves only, taken out of the
  sender's inventory and added to the receiver's when she takes them), nothing is copied between the two players'
  games. The ghost is display only: a plain actor that is not a Pawn, so lock-on, AI and saves skip it, and nothing of
  it is written to a save. The meshes it loads are only loaded into memory; nothing is worn or unlocked.
- In the save folder, the mod also reads the co-op marker `StellarCoopSlot.txt` (every 5 s), which names the
  [manual co-op slot](#manual-co-op-slot).
- Every 5 s the native part also lists the names, sizes and write times of the files in the save folder, without
  opening any save, and logs each change in `coop-link.log`. `coop report` sums the changes up. This log shows when
  the game itself writes its saves.
- On the pinned game build only, and until `coop off`, the mod reads which slot the game entered (every 250 ms), for
  the `slot=` line of `coop status`.

Apart from a restore, which puts a backup back, and the shortcut save above, the only saves anything in this project
writes are copies: the co-op save copies above, and the manual co-op slot, which `tools/save_guard.py slot` makes with
the game closed and after a safety backup. The one copy back is the export you ask for: a co-op copy, unchanged, over
one of your saves.

## Where the saves are

- Windows: `%LOCALAPPDATA%\SB\Saved\SaveGames\<your Steam ID>\`
- Linux (Proton): `<Steam library>/steamapps/compatdata/3489700/pfx/drive_c/users/steamuser/AppData/Local/SB/Saved/SaveGames/<your Steam ID>/`

The game has five save slots: the files `StellarBladeSave00.sav` to `StellarBladeSave04.sav`.

## Backups

Back up the saves before you play with any mod, and always before a new look, a Night Operation run, a challenge or a
Night Operation preview.

On Windows, with the game closed, copy the whole `SaveGames` folder to a place outside the game and Steam folders (see
[INSTALL.md](../../INSTALL.md#saves-and-steam-cloud)).

On Linux, use `tools/save_guard.py`, which comes with the repository (not with the release zip). It refuses to run
while the game runs.

| Command | What it does |
| --- | --- |
| `python3 tools/save_guard.py backup` | Copies the whole `SaveGames` folder into `~/StellarBlade-save-backups/<UTC time>/`, with a `SHA256SUMS.txt` |
| `python3 tools/save_guard.py check [--from BACKUP]` | Lists files added, removed or changed since a backup (the latest by default); exit code 0 if none, 1 if any |
| `python3 tools/save_guard.py restore BACKUP --yes` | Copies a backup back over the saves, after a safety backup of the current ones |
| `python3 tools/save_guard.py slot SOURCE TARGET` | Makes the manual co-op slot (see below) |

`--saves <folder>` sets your `SaveGames` folder (the default points at one particular Steam library; see `--help`), and
`--to <folder>` sets the backup folder. Backups must be outside the game, its Proton prefix and the save folder.

- A save folder that is missing (a mistyped path, an unmounted drive) or that holds symbolic links is refused. It is
  never read as "every save removed".
- `restore` needs `--yes` and checks the backup against its `SHA256SUMS.txt` first. It then makes a safety backup of
  the current saves. It never deletes a save: a file that is not in the backup stays in place, and `restore` reports
  it. If the backup is older than the manual co-op slot, `restore` removes `StellarCoopSlot.txt` (a copy is in the
  safety backup) and reports it, so the slot the marker named is an ordinary slot again. `backup`, `check` and
  `restore` treat the co-op copies and `StellarCoopSaves.txt` like any other file of the save folder.
- Exit code 2 means an error. Exit code 1 is reserved for "check found changes".

## Steam Cloud

Steam Cloud syncs the save folder. If a save looks wrong, do not start the game again. First turn Steam Cloud off
for Stellar Blade (right-click the game, Properties, General), so the bad save does not replace the good copy in the
cloud. Then restore your backup.

Keep Steam Cloud off during Night Operation runs, challenges and previews and while you test new features.

Steam Cloud syncs the co-op copies (`StellarBladeCoop0N.sav`), but not `StellarCoopSaves.txt`, the shared quests'
records `StellarCoopQuests0N.txt`, a shortcut save's mark `StellarCoopShortcut04.txt`, the SBO session records
`StellarCoopSBO0N.bin`, the backups in `StellarCoopBackups` or the `.coop-tmp` files. On another PC every
copy then counts as played in co-op, so the mod never replaces one there. Steam Cloud also syncs a manual co-op slot's
`.sav` copy but not `StellarCoopSlot.txt`: on another PC that copy counts as an ordinary save, and the previews,
Night Operation's run and the challenges refuse to run there.

## Co-op saves

Some features run only on a co-op save and never on your own saves: Night Operation's run and its shop (`coop nightop`),
the challenges (`coop challenge`) and the two Night Operation previews (`coop no` and `coop recruiter`). So do the
experimental shared enemies (`coop fight`), shared quests (`coop quests`), shared world (`coop world`) and story
together (`coop scenes`). So do [Doro races](../online/modes/race.md) (`coop race start` and the race rounds of a
match), the [fishing tournament](../online/modes/fishing.md), the [photo hunt](../online/modes/photohunt.md), gifts
([`coop gift`](../cutmenus/menus.md#cut-mailbox-coop-gift)) and the [PvP test](../online/lobby.md#the-pvp-test)
(`coop pvp`). So do these commands: `coop revive test`, `coop spectate test`, `coop race look on`,
`coop race probe doro`, `coop race drive probe`, a scene of `coop scene`, `coop mxiii`, `coop lily signal` and
`coop lily talk` (`coop lily signal status` works on any save), `coop lift place`, `coop lift remove`,
`coop lift ride`, `coop chainspin`, `coop glide on`, `coop fly on`, `coop slowmo on` and a row of `coop devmenu`. The
cut boss fights (`coop lion`, `coop gardener fight`, `coop tendril fight`) spawn only on a co-op save, as do the cut
enemy viewers' `show` and the `cam` that turns their camera on. See [usage.md](../usage.md#commands-that-need-a-co-op-save) for the exact words.
The ghost, the keys and the Steam link work on any save. Nothing is copied back from a co-op
save to your own saves unless you export it (below).

A co-op save is either a co-op copy, which the mod makes, or the manual co-op slot of `StellarCoopSlot.txt` (below).

The co-op copies are `StellarBladeCoop00.sav` to `04.sav`, one for each of your saves, beside them. The mod makes them
at the title, then switches the game's save file name from `StellarBladeSave` to `StellarBladeCoop`. From then on every
load and save of the game uses the copies, until the game restarts. `auto_coop_save` in `coop-settings.txt` (or in
Options) says when:

| Value | At the title |
| --- | --- |
| `ask` (default) | A question: Convert and play co-op (Play co-op once a copy exists), Play solo normally, Decide later, Don't ask again (see [INSTALL.md: Co-op saves](../../INSTALL.md#co-op-saves)). It asks once more on the same title screen when a friend's invite is accepted after an answer without co-op |
| `always` | The copies and the switch, without a question, each time the title screen shows while the game uses your own saves |
| `off` | Nothing: your own saves, and the manual co-op slot as the only co-op save |

The question and `always` show their result as a notice: `Co-op saves on: you play co-op copies of your saves. Your
own saves are not changed.`, or `Co-op saves off for this load: <why>. You play your own saves.` While the game uses
the copies, the title screen shows `CO-OP SAVES` at the top right. In a session on your
own save with shared enemies on, a notice says how to switch to the co-op copy (see
[fight/enemies.md: Shared enemies](../fight/enemies.md#shared-enemies-experimental)).

A copy pass:

- copies each of your saves that has no copy yet;
- copies a save again when its copy was not played in co-op since and the save changed (its size and write time are in
  `StellarCoopSaves.txt`);
- keeps every copy played in co-op, and every copy that file does not list (made by hand, or on another PC);
- checks each save as the game does (header and CRC-32) before it copies it, and reads each copy back;
- switches nothing if a check or a write fails (the other copies go on), and stops when the title screen goes.

`coop saves probe` logs the plan of the next pass without writing anything. `coop saves main` switches back to your
own saves at the title, as long as no co-op save has been loaded since the game started.

To start a co-op character over from your own save, use `coop saves refresh N` (N from 0 to 4) at the title, while
the game uses your own saves. The first time, it only says what it replaces; typed again within 10 s, it asks the
native part. That pass:

- copies the copy it replaces, `StellarBladeCoop0N.sav`, into a new folder of `StellarCoopBackups` and reads it back
  (with no `StellarCoopSaves.txt`, the backup of every `StellarBlade*.sav` comes first instead);
- then replaces it with a checked copy of `StellarBladeSave0N.sav`, as any copy, and writes its line in
  `StellarCoopSaves.txt`;
- leaves the other slots' copies alone and switches nothing (as at any pass, a copy played in co-op loses its line
  and stays kept);
- replaces nothing if the backup fails, and refuses a slot with no save of yours.

The `convert=` line shows the pass as any other, and `coop-link.log` has `slot N's co-op copy replaced` or why not.
`coop saves coop` is refused until that pass ends, since the other slots may have no copy or an older one; once it has
ended, `coop saves coop` runs its own pass over every slot first.

`coop shortcut load` ([cutmenus/menus.md](../cutmenus/menus.md#loading-one-coop-shortcut-load), with `shortcut_load=on`, the default) writes a
cleaned developer save as `StellarBladeCoop04.sav` through the same kind of pass, while the game uses the copies: the
old copy goes to a new folder of `StellarCoopBackups` first, and the new one gets no line in `StellarCoopSaves.txt`, so
later passes keep it as played. Before the save, it writes `StellarCoopShortcut04.txt` beside it, a mark that names
the file it came from (`shortcut F02 1`). `coop saves export` refuses co-op slot 4 while that mark is there, played
or not (below). `coop saves refresh 4` replaces the shortcut save with a copy of your own save again, at the title
while the game uses your own saves, and removes the mark once that copy is written; so does a pass that finds slot 4
without a copy and copies your save there. After a load of the shortcut save that means a restart first, since `coop
saves main` is refused once a co-op save has been loaded. With no `StellarBladeSave04.sav` the refresh refuses, and
the old copy is only in `StellarCoopBackups`. A shortcut load that fails before its rename leaves slot 4 as it was,
and removes a mark it wrote there.

To go on with a co-op character alone, without the mod, use `coop saves export N M` at the title: N is the co-op
copy, M the slot of yours it goes to, both from 0 to 4. It works while the game uses your own saves or the co-op
copies, and switches neither. As with a refresh, the first time it only says what it writes over; typed again within
10 s, it asks the native part. That pass:

- refuses it at once when `StellarCoopShortcut0N.txt` is beside it: that copy is a developer save `coop shortcut load`
  wrote, and an export would put the developer's progress (quests, skills, camps) and items the released game does not
  have in your own save;
- reads `StellarBladeCoop0N.sav` whole and checks it as the game does (header and CRC-32);
- refuses it, before it writes anything, when it is one of those developer saves anyway: its CRC-32 is one of the 12
  that `coop shortcut load` writes (a shortcut save not played since), or it names one of their items with no row in
  the released game's item table (`BS_Defender`, `Gear_NarrowVision_Rare`, `DesignPattern_Blue_Suit`,
  `DesignPattern_Sailor_Jean`, `DesignPattern_Black_Leather_bikini`), anywhere in the save;
- refuses it, before it writes anything, while it holds what the game without the mod does not know: one of the mod's
  items (`HP2Burst_Potion`, the Burst Stimpack; `Buff_HP2MP`, the Beta Stimpack; `Bullet_Shock`, the Shock Bolt;
  `Money_NightOperation`, the Beta Seed) in the inventory, in a pickup left in the world or on a quick slot; Shock
  Bolts as the selected ammo (`BulletItemSlotIndex` 5, past the five ammo types the game ships); or the cut Matrix XIII
  area as the save's map (`MXIII_P`), its camp, its last full camp or its last simple camp (any name that starts
  with `DLC02_`: the camps `coop mxiii` and `coop mxiii 30` add there, their rows, `DLC02_10_EnvS_906` once the kit is
  activated, `DLC02_30_EnvS_900` after the arrival at the third zone's camp, and the area's own rows, which no camp
  of the released game uses);
- refuses it, before it writes anything, while it names an item of the team shop (`coop teamshop`, see
  [world/teamshop.md](../world/teamshop.md)): an item name (`ItemAlias`) anywhere in the save or a quick slot name
  that starts with `SBOTeam_`. The inventory and a pickup left in the world hold such names. So does the game's record
  of limited buys (`SBShopHistory`). The team shop sells each item once, so that record may keep the item's name after
  the buy. Nobody has checked yet. The save may then stay a co-op save after EVE no longer holds the item. The refusal
  names each one;
- refuses it, before it writes anything, when any other name in the save starts with `DLC02_` (names that start with
  `Zone_DLC02_` excepted): the rows of the area's zones the save keeps once it has played there, such as an enemy's
  saved death, an opened box, a door's state or a pickup. None of the user's 15 released-game saves holds such a name.
  The game keeps a world's zone state for good, so such a save can never be exported, and the refusal says so;
- refuses it, before it writes anything, when the save names one of the mod's quests, A Second Signal
  (`Quest_Sub_MX13_00`) or On Time (`Quest_Sub_MX13_01`, both from Lily's signal, see [world/lily-signal.md](../world/lily-signal.md)),
  anywhere. The save keeps a quest's alias even once it is complete, so there is no way to clear it by playing, and the
  refusal says so;
- refuses it, before it writes anything, when the save names one of the Matrix XIII records (`Ach_Album_Unlock_MX13_...`
  or `Records_MX13_...`): nothing takes a record out of a save;
- copies `StellarBladeSave0M.sav`, when there is one, into a new folder of `StellarCoopBackups` and reads it back;
- reads the co-op copy again, refuses it if it changed since the check, scans those bytes again as above, refuses to
  go on if `StellarBladeSave0M.sav` changed since its backup (or appeared, when there was none), writes the copy's
  bytes unchanged as `StellarBladeSave0M.sav.coop-tmp`, renames that over `StellarBladeSave0M.sav` and reads it back;
- leaves the co-op copies and `StellarCoopSaves.txt` as they are, and stops before its write when the title screen
  goes or the save name changes.

`coop-link.log` has `StellarBladeCoop0N.sav exported to StellarBladeSave0M.sav (<size> bytes)`, or why not. A refusal
lists what it found and what to do before you export again: use up or sell the items and take them off the quick
slots, open and close `coop nightop shop` so that the Beta Seeds go back to the wallet, switch the gun to another
ammo, or rest at a full camp (one with a phone booth) outside the area; then save. The mod's camps in the area are
full camps, and the save keeps the last full camp you rested at apart from the camp you are at, so a rest at a simple
camp does not clear it. The game keeps every item you ever held in a list of its own (`ItemOtaineSet`), and every save
names every world and zone of the game's tables, Matrix XIII's `DLCMatrix13` and `Zone_DLC02_10` to `40` included, so
the check leaves both out. Quit the game after an export: until it restarts, the title's slot list shows the slot's
old details. The export has not been tested in game yet.

A save that went through New Game+ also holds a second copy of the inventory and the camps for New Game+
(`NewGamePlusBaseData`), which playing on does not change. If a co-op save started New Game+ while it held the mod's
items, a team shop item, Shock Bolts as the selected ammo or the area's camp, that copy keeps them, and the export
keeps refusing the save; the refusal says so. Only the copy by hand (see [Recovery](#recovery)) takes such a save out,
and nothing then checks it.

To get a copy of your own save back in slot 4, use `coop saves refresh 4`; never export a shortcut save. The mark stays
until a copy of your own save replaces the shortcut save, so if you removed `StellarBladeCoop04.sav` by hand and started
a new game in that slot before any pass copied your save there, the export refuses it too. Delete
`StellarCoopShortcut04.txt` by hand only when you are sure slot 4 no longer holds the shortcut save, or a save played on
from it.

The mark belongs to slot 4's file, not to the progress in it. Without the mark, the export knows a played shortcut save
only by the five items above, and the saves from `B07`, `F02 1`, `G03 1` and `G03 2` hold none of them. The export
takes a save that came from one of those in these cases, so do not export it:

- a New Game+ started from the shortcut save into another co-op slot (the game asks which slot to overwrite, see
  [Recovery](#recovery)), which has no mark;
- slot 4 on another PC, through Steam Cloud, which does not sync the mark;
- the shortcut save put back by hand from `StellarCoopBackups`, where `coop saves refresh 4` backed it up, or the mark
  deleted by hand.

The mod runs one pass at a time. A refresh, an export or a shortcut load asked while another pass runs is refused, and
`coop-link.log` says `a conversion is under way`.

To check, `coop status` (or the `[StellarCoop] link: slot=...` line in `UE4SS.log`) shows the slot line:

| Line | Meaning |
| --- | --- |
| `slot=coop index=2 marker=none saves=coop` | A co-op copy is loaded (here `StellarBladeCoop02.sav`) |
| `slot=main index=0 marker=none saves=main` | One of your own saves is loaded (here file 00) |
| `slot=none ... saves=coop` | No save is loaded yet (the title screen); the game uses the copies |
| `saves=off` | The mod cannot read the save file name (another game build, or a check failed): no copies, no question. On another game build, the title screen says so once |
| `slot=unknown`, `index=?` or `saves=?` | Not read yet, another game build, or after `coop off` |

The `convert=` line gives the last copy pass: `idle`, `busy <done>/<jobs>`, `done` or `error:<why>`.

### Copies before each save

With `sbo_lobby=on` in `coop-settings.txt`, Lua sends `sbo on` at each load, and from then until the game exits the
native part keeps a copy of a co-op save each time the game writes it. Once the game's save queue is empty again
after a write to `StellarBladeCoop0N.sav`, the mod reads the game's own copy of the version before that write,
`Backup\StellarBladeCoop0N_Old.sav` in the save folder, checks it as the game does (header and CRC-32), writes it as
`<UTC time>.sav` into `%LOCALAPPDATA%\SB\Saved\StellarCoopBackups\autosave\StellarBladeCoop0N\` and reads it back.
Only then does it remove the oldest copies in that folder, so that the 10 newest stay. A copy is the size of the save,
about 23 MB for the largest co-op save today, so a slot's folder holds up to about 230 MB.

The SBO lobby's session record, `StellarCoopSBO0N.bin` beside the co-op save, names two more copies in the same
folder: `<UTC time>-pre.sav` and `<UTC time>-session.sav`, the save before and after the save made at the start of a
session. While the record says the session is open, those two are never removed, even when they are older than the
10 newest. A failed copy removes nothing, a record that cannot be read stops the removal, and a file whose name is not
one of these three forms is never touched. Every rewrite of the record first copies the old one into
`StellarCoopBackups\sidecar\StellarCoopSBO0N\<UTC time>.bin`; those are all kept. Before the mod puts the session
copy back over `StellarBladeCoop0N.sav`, it writes the file it replaces into the same folder as
`<UTC time>-replaced.sav` and reads it back. If that fails, nothing is put back. The mod never removes a
`-replaced.sav` file: it can hold play made after the session (for example after `coop off` in the lobby and a reload
by the game), so only you delete it, once you no longer need it.

`coop-link.log` has `saves: copy of StellarBladeCoop0N.sav before the game's save: <name> (kept <k>, removed <r>)`,
or why no copy was made. These copies are the first backups the mod removes.

### Manual co-op slot

With the game using your own saves (`saves=main` or `saves=off`), the co-op save is the slot named in
`StellarCoopSlot.txt`, in the same folder as the saves. The file holds one line, the slot's file name (for example
`StellarBladeSave04.sav`), saved as UTF-8. Blank lines and lines starting with `#` are ignored. It is the only co-op
save with `auto_coop_save=off`.

Once the game uses the co-op copies (`saves=coop`), the manual slot no longer counts: co-op plays its copy,
`StellarBladeCoop0N.sav`. A copy not played in co-op follows `StellarBladeSave0N.sav` at each pass; a copy played in
co-op is kept, so progress you made later in `StellarBladeSave0N.sav` (through the manual slot, with the copies off) is
not in it; `coop saves refresh N` replaces that copy with it (the old copy is backed up first). A notice says once a
load which files co-op no longer needs. The mod moves nothing: with the game closed, you can move `StellarCoopSlot.txt`
out of the save folder, and `StellarBladeSave0N.sav` unless you played it after its copy was made, or keep both for
`auto_coop_save=off`.

[INSTALL.md: Manual co-op slot](../../INSTALL.md#manual-co-op-slot-auto_coop_saveoff) says how to make it; on Linux,
`tools/save_guard.py slot` does it:

- copies main slot SOURCE (0 to 4) onto free slot TARGET and names TARGET in `StellarCoopSlot.txt`;
- checks first that SOURCE passes the game's load check (header and CRC-32), and refuses an occupied TARGET that is
  not already the co-op slot, so it never overwrites one of your own saves;
- refuses unless the save folder holds exactly one Steam ID folder, and while `StellarCoopSlot.txt` names another
  slot or no valid slot;
- makes its own safety backup, then writes the marker, then the copy, each through a temporary file and a rename;
- writes nothing with `--dry-run`, and needs `--yes` to replace the co-op slot with a new copy.

Load the copy with Load Game. The slot line must show `slot=coop index=N marker=N`, where N is the copy's number:

| Line | Meaning |
| --- | --- |
| `slot=coop index=4 marker=4` | The manual co-op slot is loaded |
| `slot=main index=0 marker=4` | Another slot is loaded (here file 00) |
| `marker=none` | No `StellarCoopSlot.txt` in that folder, often because it is named `StellarCoopSlot.txt.txt` |
| `marker=bad` | The file's text or encoding is wrong: one line with the name, saved as UTF-8 |

## Recovery

The full steps are in [INSTALL.md: Recovery](../../INSTALL.md#recovery).

- To stop using the co-op copies, set `auto_coop_save=off` (or choose Play solo normally at the title) and restart the
  game. The copies stay beside your saves, unused. To keep a co-op character without the mod, export it at the title
  with `coop saves export N M` (see [Co-op saves](#co-op-saves)). By hand: close the game, back up, and copy
  `StellarBladeCoop0N.sav` to a free `StellarBladeSave0M.sav` name in the same folder. A save holds no slot name, so
  the game loads it, but nothing then checks it for the mod's items or for Matrix XIII.
- To stop using the manual co-op slot, close the game and move `StellarCoopSlot.txt` out of the folder. The copy then
  counts as an ordinary save.
- If you restore an older backup by hand, move `StellarCoopSlot.txt` out first. Otherwise it may name one of your own
  saves. `save_guard.py restore` does this itself.
- Continue loads whichever slot you played last. Use Load Game to pick the slot; `coop status` shows which slot is
  loaded. On the title screen where the switch happens, the game's slot list still shows your own saves' details (it
  reads the list when the game starts and at each return to the title): pick the slot by its number there, and start
  no New Game in a slot the list shows as empty, since it can hold a copy you played in co-op.
- New Game and New Game+ ask which slot to overwrite, among the co-op copies while the game uses them. That prompt
  comes from the game, not from the mod.
- After a Night Operation preview, kill the game instead of quitting from the menu (which saves), then check and
  restore your backup. See [online/modes/nightop-previews.md](../online/modes/nightop-previews.md#after-a-preview-run).
