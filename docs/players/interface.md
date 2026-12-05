# The SBO menu, chat and HUD

The keys and console commands are in [Keys and commands](../usage.md). The settings file that the Settings tab writes
is in [Settings](settings.md). How the menu takes the game's input is in
[Architecture](../dev/architecture.md#the-co-op-uis-input).

## SBO menu
The SBO menu opens on the left of the screen: a strip of tabs at the top, the tab's rows under it, EVE visible on the
right. Its tabs are Online, Shop, Modes, Settings and Help, in that order. The Shop tab is not in the strip with no shop
module on. The Modes tab lists the pages of [Survival Protocol](../online/modes/sp.md), [World tiers](../fight/tiers.md)
and [Raid bosses](../world/raids.md). It is not in the strip without SP's SBO mode. At SP's cabinet and vending kiosk in
SBO Xion, F5 or View held opens the Modes tab on SP's page. Stellar Closet has a row on the Online tab, no tab: it opens
the pause menu's [Equipment page](#equipment-page).
The [Online page](#pause-menu) of the game's pause menu stays as it was.

| Opener | Keyboard | Controller |
| --- | --- | --- |
| The [function wheel](#function-wheel) | F1 held (`closet_key`, the Settings row "Function wheel") | D-pad Right held 1 s |
| The SBO menu on its Online tab | F5 (`menu_key`, the Settings row "Online menu") | (none) |
| [Chat](#session-chat) on its keyboard | Enter opens the box without the strip | LB held, then D-pad Left; or the Chat entry of the function wheel |

Within 3 m of a camp phone booth every opener of the menu opens the Online tab ([Co-op line](#co-op-line)). In the
[SBO lobby](../online/lobby.md#the-lobby-menu) world F5 opens the lobby menu. There View held sits EVE down on a hall
seat within 1.5 m that has no chair, or stands her up. Pressed while the menu is open, F1 or F5 closes it from any
tab.

The menu opens in a world only. It does not open on the title screen, while a map loads, while the game is paused or
shows the mouse cursor for one of its own screens, in photo mode, during a cutscene, in combat or while another screen
of the mod holds the input. A notice says why. It opens on the bike and with the rifle out. While it is open, the game
ignores its own keys and controller buttons, so EVE stands still. Combat (read once a second), a cutscene, photo mode,
a map change or a pause closes it from any tab. The game gets
its input back 0.15 s after the menu closes, so the key that closed it never reaches the game.

| Key | Controller | In the menu |
| --- | --- | --- |
| Q (A on an AZERTY keyboard), E, or a click on a tab | LB, RB | The previous or next tab; the strip wraps around |
| Up arrow, W or Z | D-pad or left stick up | Up |
| Down arrow or S | D-pad or left stick down | Down |
| Left arrow, A or Q | D-pad or left stick left | The previous value of a setting |
| Right arrow or D | D-pad or left stick right | The next value of a setting |
| Enter or Space | A | Select |
| Esc, or a right click | B | Back inside the tab, then close |
| F1, F5 | View held 1 s | Close |

The key hints at the bottom of the menu (Move, Select, Back) are the game's own hint widget
(`WB_Common_IndicatorBtnDefault`, as on the Sessions screen), with the icons of the device you used last. On a keyboard
the icons are the keys the game's own key map gives those actions. If that widget cannot be made, the menu shows its
own key images instead and `UE4SS.log` says that the part is left out until the mod reloads.

The HUD's item column shows the menu's entry: a chat glyph (a speech bubble), then Enter's key cell on a keyboard. On
a controller it shows the chat glyph, then the LB and D-pad Left glyphs. Every controller shows the PlayStation
glyphs. The entry shows with the Stellar Closet module on or off.

### Online tab

The Online tab shows the session rows that fit your session, then the chat rows, each group under its header:

| Row | Shown | What it does |
| --- | --- | --- |
| Host a session | Outside a session | Closes the menu and opens the [Create a session screen](#create-a-session-screen), where Start hosts |
| Leave the session | In a session | Runs `coop leave` when you select it a second time within 3 s |
| Invite a friend (Steam) | While you host | Opens the [friend picker](#friend-picker) in the tab. The menu stays open. |
| Copy my code | While you host with a [join code](playing-with-a-friend.md#join-codes) | Shows the code and runs `coop copy`, which puts it on the clipboard |
| Remove <name> | While a player who is not your Steam friend is in the session you host | Runs `coop remove <SteamID>` when you select it a second time within 3 s. The player goes on your [block list](playing-with-a-friend.md#block-list) too. |
| Find a session | Outside a session | Closes the menu and opens the [Sessions screen](#sessions-screen) |
| Join with a code | Outside a session | Closes the menu and opens the [code box](playing-with-a-friend.md#join-codes) |
| Lobby menu | In the SBO lobby world | Closes the menu and opens the [lobby menu](../online/lobby.md#the-lobby-menu) |
| Chat | During a session, with chat on | Closes the menu and opens the [chat](#session-chat) box |
| Closet | With the Stellar Closet module on, under STELLAR CLOSET | Closes the menu and opens the pause menu on its [Equipment page](#equipment-page). When the game does not open it, a notice says to open the pause menu |

The focus skips the headers. Under the rows, the detail line shows the row's message, such as
`Select again within 3 s to leave.`. With no such message it shows the newest chat notice under 8 s old (for example a
join that Steam refused). With none of them it shows the F6 text and the ping of the player it names, once that player
is linked (with more than 2 players: the host on a guest, the pair or the guest standing in for her on the host). If
the session ends or the player leaves in the 3 s between the two selects of Leave the session or Remove <name>, the
second select runs nothing.

#### Friend picker

Invite a friend lists your Steam friends who are online, sorted by name, under the header INVITE A FRIEND. Each row
shows the friend's Steam name and state: Online, Busy or Away. Up to 10 rows show at once. Up and down (D-pad, left
stick or the arrow keys) move and wrap. A, Enter or a click on a friend sends that friend a Steam invite to your
online session. The line under the rows then says `Invite sent to <name>.` The line shows as soon as the mod asks
Steam. A refusal comes later as the notice `Could not invite: Steam refused.` B or Esc goes back to the session rows.
The list is read again every 5 s while it shows, so friends who come online or go offline appear or leave. Until
Steam answers, the one row reads `Reading your Steam friends...`. With no friend online it reads `No Steam friend is
online.` When Steam gives no list within 3 s, the one row is `Invite with the Steam overlay`. It closes the menu and
opens Steam's invite overlay, as `coop invite`.

### Shop tab

The Shop tab lists the [team shop](../world/teamshop.md) and Night Operation's shop. Outside a
[co-op save](playing-with-a-friend.md#co-op-saves) both rows read `Co-op save only`. Select then only shows that word.
On a co-op save, Select closes the menu. The shop opens once the menu has given the game its input back. If the shop
refuses (the game is paused or shows one of its screens, for example), a notice says why.

### Help tab

The Help tab shows Guide (the menu closes, then the [guide](#guide) opens on its first page), Write a bug report (runs
`coop report`, its message in the detail line) and one row for each page of [test tools](#test-tools) whose module is
on. Its status line shows the mod's version.

### Test tools

Three pages of the Help tab run test commands without the console. Each row runs its command as the console does:
`UE4SS.log` gets the same `OK:` or `STOP:` line. A refusal shows under the rows. Esc or B goes back to the Help tab's
rows. No row runs `coop off`.

| Page | Rows |
| --- | --- |
| EVE's cut moves | Debug flight, Slow motion and Glide, each On or Off: [`coop fly`](../eve/eve.md#debug-flight-and-slow-motion-coop-fly-and-coop-slowmo), `coop slowmo` and [`coop glide`](../eve/eve.md#cut-glide-coop-glide) |
| Developer menu | The rows of [`coop devmenu`](../cutmenus/menus.md#developer-menu-coop-devmenu-and-coop-devinfo) as switches and buttons, with the developer panel (`coop devinfo`) |
| Cut models | The model viewer of [`coop leviathan`](../fight/bosses.md#cut-enemy-preview-coop-leviathan-coop-gardener-and-coop-tendril) and its six other commands: a model, a part, a skin, Show, Free camera and Remove |

A switch shows what the mod asked in this Lua load and the game took. The mod does not read the game's own state, so
a save load or a Ctrl+R can leave a switch out of step with the game. Most rows need a
[co-op save](playing-with-a-friend.md#co-op-saves), as their commands do. None of these pages has been tested in game
yet.

### Co-op line

The camp phone booths are the co-op line. The booths are the phone booth of every full camp, Xion's five booths and the
warp phones of the Wasteland and the Great Desert. Tetrapods are not booths here. Within 3 m of a booth, a hint at the
bottom centre of the screen shows `Co-op line` with F5's name (`menu_key`), on a keyboard and on a controller.
Every opener of the SBO menu then opens its Online tab. The hint hides while the menu is open or the game is paused or
shows the mouse cursor. It also hides while the chat box, the code box, a [join popup](#join-popups), the co-op saves'
question, the Sessions screen or the Create a session screen is open. The hint and the line use the menu's language.

While the Online tab is active near a booth, its status line says the line's state:

| Session | Status line |
| --- | --- |
| None | `The line is free. Host a session or join a friend.` |
| You host | `Your session is open. Invite a friend from here.`, or `On the line with <name>.` while a guest is linked |
| You joined | `On the line with <name>.` while you are linked, none while connecting or after a connection loss |
| Steam not ready yet | none |

With more than one other member linked, the name reads `<name> +<n>`: the host on a guest, the pair on the host (or the
first guest linked while there is no pair), then how many others are linked.

The booth keeps its own interaction: the game's Fast travel prompt still shows. Using the booth with the game's key
travels and saves as it does without the mod. The line works on any save, as the menu does, and changes nothing in the
game. Each time the menu opens on the Online tab near a booth, `UE4SS.log` names the booth, for example
`line: booth Xion_10_EnvS_016 (Env_Camp_TeleportMachine_C) at 1.8 m`.

### Create a session screen

Host a session closes the menu and opens the Create a session screen, drawn with the game's own setting rows, headers
and key hints. `coop host` typed alone opens it too. Nothing is hosted until you select Start.

| Row | Shown | What it sets |
| --- | --- | --- |
| Who can join | Always | Public, Friends only, Invitation or Private (`who_can_join`, see [Settings](settings.md)) |
| Friends join without asking | Under Public and Invitation | On lets your Steam friends in at once. Off makes them wait for your answer like other players (`friends_ask=on`). |
| Players | Always | 2 to 4: the players the session holds, you included (`max_players`) |
| Shared enemies | Always, under SESSION RULES | [Shared enemies](../fight/enemies.md) on or off |
| Same place, Same spawns, Extra enemies, Shared bosses, Enemy HP, Boss HP, Enemies attack | While Shared enemies is On | The same values as on the Settings tab |
| Shared world, Story together, Shared quests, Friend can revive me | Always | On or Off |
| Start | Always | Closes the screen and hosts with the Who can join value shown |
| Back | Always | Closes the screen without hosting |

Each setting row is the Settings tab's own setting. A change rewrites that setting's line in `coop-settings.txt` and
applies as it does from the Settings tab, so the screen opens on the values in effect and the Settings tab shows the
same values. The right pane names the focused row. On Who can join it also says in one sentence who can join with that
value. What each value does once you host is in [Playing with a friend](playing-with-a-friend.md).

If `coop-settings.txt` cannot be read, every setting row shows the game's locked look and the right pane says
`coop-settings.txt cannot be read: this setting cannot change now.` Start still hosts with the values in effect. A
change that cannot be written (a read-only file, a full disk) plays no sound, keeps the value and puts
`Not saved: <why>` in the right pane until the next key or click.

| Key | Controller | On the Create a session screen |
| --- | --- | --- |
| Up arrow, W or Z; down arrow or S | D-pad or left stick, up or down | Move |
| Left arrow, A or Q; right arrow or D | D-pad or left stick, left or right | Previous or next value |
| Enter or Space | A | Next value; on Start, host; on Back, close |
| Esc, F5 | B, View held 1 s | Close without hosting |

The row you move the mouse onto takes the focus, a left click on a row does what Enter does and a right click closes
the screen.

The screen opens where the SBO menu would (in a world, the game not paused) and only while you are in no lobby. Where
it cannot open, `coop host` hosts at once with `who_can_join` as before. While you host, it says `Invite a friend from
the Online tab.`, or `Nobody can join a private session.` in a Private one. `coop host public` (or `friends`,
`invitation`, `closed`) and `host_key` always host at once. While you host, a host request whose word (the one typed,
else `who_can_join`) differs from your session's is refused: leave first. The screen closes by itself outside a world,
when the game pauses or shows the mouse cursor for one of its own screens, when the UI turns off and once you are in a
lobby (after an invite you accepted, for example). `coop ui reset` and the [focus watchdog](#focus-watchdog) close it too.

If one of the game's widgets cannot be made, the screen draws the same rows, headers and hints with the menu's own
parts. `UE4SS.log` then says `[StellarCoop][UI] create: part <class>: <why>; left out until the mod reloads` once. It
also says `[StellarCoop][UI] create: open`, `create: start <word>` and `create: closed`. Each change logs
`[StellarCoop] menu: <setting>=<value> saved in coop-settings.txt`. Start then logs `[StellarCoop] OK: asked the
native part: host <word> <players>`, with `ask` before the players under `friends_ask=on`. The Create a session screen
has not been tested in game yet.

### Sessions screen

Find a session closes the menu and opens the Sessions screen, drawn with the game's own setting rows, headers and key
hints. It lists the open online sessions of players on your version of the mod and of the game, in two tabs:

- Public: the sessions hosted with Who can join set to Public.
- Friends (the game's own word, Comrades in English): the sessions your Steam friends host with Public or Friends only.

Sessions hosted with Invitation or Private never show. Full sessions do not show either. Nor do sessions of another
protocol or game build, sessions hosted by a player you blocked on Steam or on your
[block list](playing-with-a-friend.md#block-list), or your own. A tab holds 50 rows at most, sorted by ping, best
first, rows with no ping last.

Each row shows the host's Steam name, then the region, the players (`1/4`) and the ping (Steam's estimate in ms, `-`
when Steam has none). Eight rows show at once and the list scrolls with the focus. The right pane shows the focused
row: the host's name, the region, the travel camp nearest the host, the players and ping, the
[session rules](settings.md) the host has on (shared enemies, shared bosses with the boss HP scale, shared world,
[story together](../story/together.md), shared quests; the host's `revive` shows as `You can revive the host`, since it
covers the host's EVE only), `Steam friend` when the host is your Steam friend and Steam shows them in that session,
then the version. The bottom left names your own protocol and game build, which a session must share to show. A region
shows in the game's words for the story regions; another map shows its short name, such as `f01`.

The screen asks Steam for a search when it opens, when you change tabs and on Refresh. One search runs at a time, at
least 5 s after the last one, never by itself. Refresh while a search runs stops it; its key hint then reads Cancel. A
tab change leaves a running search alone, so its rows are there when you come back to its tab. The
line under the rows says what the search is doing: the game's `Searching for team members`, `No open session.`, `The
search failed. Refresh to try again.`, `Press Refresh to search.` (the other tab was searched last) or `You can search
again in <n> s.`

Select on a row asks to join that session at once and closes the screen. A Steam friend of the host gets in at once,
unless the host set Friends join without asking to Off. Anyone else waits until the host accepts or denies them (see
[Asking to join](playing-with-a-friend.md#asking-to-join)).

| Key | Controller | On the Sessions screen |
| --- | --- | --- |
| Up arrow, W or Z; down arrow or S | D-pad or left stick, up or down | Move |
| Q (A on an AZERTY keyboard), E | LB, RB | Public or Friends tab |
| F | Y | Refresh, or stop the search that runs |
| Enter or Space | A | Ask to join the focused session |
| Esc, F5 | B, View held 1 s | Close |

The row you move the mouse onto takes the focus, a left click on a row asks to join it and a left click on a tab opens
that tab. A right click closes the screen. The screen closes by itself outside a world, when the game pauses or
shows the mouse cursor for one of its own screens, when the UI turns off and once you are in a lobby. `coop ui reset`
and the [focus watchdog](#focus-watchdog) close it too. Its words follow the menu's language; the game's own words
(Comrades, the search line, Cancel, the regions and camps) come from the game in its text language. With
`ui_language=english` the screen shows SBO's English words in their place: Friends only, `Searching…`, Cancel and the
maps' short names, with no camp.

If one of the game's widgets cannot be made, the screen draws the same rows, headers and hints with the menu's own
parts. `UE4SS.log` then says `[StellarCoop][UI] sessions: part <class>: <why>; left out until the mod reloads` once.
It also says `[StellarCoop][UI] sessions: open public` (or `friends`), `sessions: ask to join lobby <id>` and
`sessions: closed`. Each search shows as `[StellarCoop] OK: asked the native part: list public`. The console's
`coop list` and `coop join <row>` read the same list ([Keys and commands](../usage.md)). The Sessions screen has not been
tested in game yet.

### Join popups

The host's question (a player asks to join your online session) and the joiner's wait (you joined a host who asks)
show in the game's own popup, the one it uses for its yes or no questions.
[Asking to join](playing-with-a-friend.md#asking-to-join) says who waits for an answer.

| Popup | Title | Text | Buttons |
| --- | --- | --- | --- |
| The host's question | `<name> wants to join` | `They wait for your answer before they enter your game.` `Declined in <n> s if you do not answer.`, then `Players waiting after this one: <n>.` while others wait | The game's Accept and Decline. Decline has the focus. |
| The joiner's wait | `Waiting for <host>'s answer` | `Close cancels your request to join.` `The host has <n> s left to answer.` | The game's Close |

The buttons read the game's own words in its text language (Accept, Deny and Close with `ui_language=english`). The
titles and texts follow the menu's language. The seconds count down while the popup shows. A Steam name is cut to 16
characters and loses any `<` or `>` (the popup would read them as a text style tag). The first time a player's question
opens, the host's game plays the game's alert in place of the popup's open sound. The open sound plays when that
question shows again (after a pause or the chat box) and when the joiner's wait opens. Accept or a let in plays the
popup's confirm sound; Decline or Close plays its close sound. With `ui_sounds=off` none of these play.

Several players asking at once wait in a queue. The host's question is about the first of them only, in the order they
joined: her 60 s run from the moment her question is the first. Once she is answered or gone, the next player gets
her own question, with its keys dead again for 1 s. Each joiner's wait popup counts down the most the host's answer
may take: what is left of the current question's minute, plus a minute for each player after that one, hers
included.

| Key | Controller | Mouse | On the host's question | On the joiner's wait |
| --- | --- | --- | --- | --- |
| Arrows | D-pad or left stick | | Move between Accept and Decline | Nothing |
| Enter | A | Left click on a button | Answer with the focused button (with the mouse: the button clicked) | Close |
| Esc | B | Right click | Decline | Close |

Close leaves the host's lobby. For 1 s after a popup shows, every key, button and click does nothing. Decline has the
focus, so a stray Enter or A declines. A direction less than 0.5 s after the last one moves nothing, so a stick or
D-pad held to run or fight (it repeats every 0.12 s) moves the focus once at most. The mouse over a button does not
move the focus. The highlight stays on the focused button, which Enter and A answer. W, S and Space never answer a
popup. While a popup is open the mouse cursor shows (as it does for the game's own popups) and the game ignores its own
keys and controller. A popup opens in a world only and closes the SBO menu as it opens. It waits while the game is
paused or the chat box is open.

If the game's popup cannot be made, a panel of the mod in the middle of the screen shows the same words with Accept
and Deny rows (one Close row on the joiner's wait). `UE4SS.log` then says
`[StellarCoop][UI] join: part WB_Common_Popup_C: <why>; left out until the mod reloads` once. A call the popup refuses
is logged once as `[StellarCoop][UI] join: popup <what> refused: <why>`. The join popups have not been tested in game
yet.

### Controller

A controller drives the SBO menu, the [chat](#session-chat) box, the [join popups](#join-popups) and the [co-op saves'
question](playing-with-a-friend.md#co-op-saves). A tap of D-pad Left stays the game's: it opens nothing of the mod.
Hold LB, then press D-pad Left to open the [chat](#chat-on-a-controller) box on its keyboard. The Chat entry of the
[function wheel](#function-wheel) opens it too. The game still gets LB and D-pad Left. View is also the game's Scan button: the game still gets the press. The controller in the menu has not
been tested in game yet. Outside the menu, D-pad Right held for 1 s opens the [function wheel](#function-wheel), in a
world with none of the mod's screens or the game's menus open; the game still gets the press as D-pad Right.

| Button | In the menu |
| --- | --- |
| D-pad or left stick, up or down | Up or down; held, it repeats after 0.4 s, then every 0.12 s |
| D-pad or left stick, left or right | Previous or next value of a setting, once a press |
| LB, RB | Previous or next tab |
| A | Select |
| B | Back, then close |
| View held 1 s | Close the menu |

- A D-pad diagonal counts as up or down. The stick counts along the axis it is pushed further on (up or down when both
  are equal), as pressed past half of its range and as released under 30 %. Once an axis counts, it keeps counting
  until the other one is pushed more than 10 % further.
- With the game's own controller events (the usual case) the mod reads the controller while another window is in
  front too, so a wheel you open while another window is in front works. A wheel held open while the focus changes
  (alt-tab, an overlay) closes and plays nothing. Press the D-pad again to open a new one. Through XInput it reads the
  controller only while the game's window is in front. A button held when the focus changes counts as released.
- While a key row waits for a key, only A and B act: A puts back that key's default and B stops the wait. A new key
  has to come from the keyboard.
- In the [chat](#session-chat) box the controller drives the quick-reply strip and the on-screen keyboard. B closes
  the [code box](playing-with-a-friend.md#join-codes) as Esc does: nothing is typed. A controller cannot type in the
  code box.
- The [join popups](#join-popups) take the D-pad, the left stick, A and B. A is Jump and the D-pad uses heal and
  utility items in a fight, so a popup ignores every button for 1 s after it shows and opens with Decline focused: a
  stray A declines. To let a player in with the controller, move to Accept, then press A.
- The key hints at the bottom of the menu show the controller's icons once you use it (the game's hint widget).

The native part reads the controller through the game's own input, so any controller the game reads works in the menu:
Xbox controllers, the Steam Deck, controllers under Steam Input and a DualSense with Steam Input off (the menu reads
it wherever the game's own PlayStation support does). `coop-link.log` says
`pad: the game's controller input (Slate's handler)` once at start. This path has not been tested in game yet.

When the mod cannot take the game's input, `coop-link.log` says why and the mod reads XInput, as versions before it
did: `pad: the game has no FName <name>; XInput instead`, `pad: Slate's handler is not at 0x145fe5430 (it holds
<value>); XInput instead` or `pad: Slate's handler refused (<slot> holds <value>); XInput instead`. A missing name of X,
L3, R3 or a trigger axis does not stop it: the mod logs `pad: the game has no FName <name>; that key is not read` and
reads every other key through the game's input. XInput sees Xbox
controllers, the Steam Deck and controllers under Steam Input. It does not see a DualSense that the game reads through
its own PlayStation support: turn Steam Input on for Stellar Blade (Steam, right-click the game, Properties,
Controller) to use one in the menu then. On XInput, `coop-link.log` says at start and at each change which controllers
it sees: `pad: XInput pads connected: 0` (the slots, 0 to 3), `pad: no XInput pad`, or
`pad: no XInput in System32: the controller works only through Slate's handler`. At coop off the mod gives the game's
input back and reads XInput: `pad: Slate's handler given back (coop off); XInput instead`. The `engine=` line of
`coop-status.txt` says which one it reads, `pad=slate` or `pad=xinput`. `UE4SS.log` says `[StellarCoop] pad: menu` each
time a View hold reaches an open screen of the mod; `[StellarCoop] pad: function wheel` each time a D-pad Right hold asks for the function wheel;
`[StellarCoop] pad: chat` each time LB and D-pad Left ask for the chat box, or `pad: chat ignored: <why>`;
`[StellarCoop] pad: wheel` each time a D-pad Left hold asks for the [emote wheel](#emote-wheel), or
`pad: wheel ignored: <why>`. With an older `StellarCoop.dll` it says
`Native pad unavailable (no controller in the co-op menu): <why>` once. The keyboard works as before.

While you watch a friend after a fall in a shared boss fight
([spectate](../fight/enemies.md#down-in-a-boss-fight-spectate)), D-pad or left stick left and right watch the previous
or next member alive on your map, when no menu or screen of the mod takes them. A tap of D-pad Right then switches
only: gun mode does not take it. On the keyboard the Left and Right arrows do the same; A, Q and D do not. The camera
stays 4 m from the member you watch, first on the side where your EVE lies, 1.6 m above her feet and aimed at her
chest. It keeps that direction while she moves. It gives way to the camera of a scene that plays.

### Mouse

While the SBO menu is open, it shows the mouse cursor. A click on a tab of the strip shows that tab. The row you move
the mouse onto takes the focus (the mouse is read
every 100 ms, and a mouse at rest never takes the focus back from the keys). A left click selects the row under the
mouse, as Enter does: Leave the session, Remove <name> and Reset all keys still need a second click within 3 s. A right click goes
back, then closes the menu. A click on a heading or on no row does nothing. On the Settings tab, a click on a section on the left shows its
rows. While a key row waits for a key, the mouse moves nothing. The mouse in
the menu has not been tested in game yet.

The cursor goes when the menu closes, and also after `coop ui reset`, `coop off` and a Ctrl+R with the menu open. While
the menu is closed, the mouse buttons are the game's. The middle and side buttons stay the game's even with the menu
open; a click with one of them can take the focus from the menu, which the [focus watchdog](#focus-watchdog) then
closes.

### Settings tab

The Settings tab shows the sections on the left and the rows of the focused section on the right, with the focused
row's description under them, in the layout of the game's Settings page. Select or right on a section goes into its
rows. Back in the rows goes back to the sections. Back on the sections closes the menu.

Each row of the Settings tab is a setting of [coop-settings.txt](settings.md#coop-settingstxt), except Reset all keys.
The rows are in groups: Controls (the SBO menu and Online menu keys, the status, leave, travel and race checkpoint
keys, the [bike](../vehicles/bike.md) on or
off, its key and its riding pose test, [gun mode](../fight/gunmode.md) on or off and its key (read when the mod loads), the [emote wheel](#emote-wheel)'s
key and its D-pad Left hold, the [Online tab in the pause menu](#pause-menu), then Reset all keys), Photo mode, Partner (the name
tag and the [partner HUD](#partner-hud)), Ghost (the looks: cloth, dyes, effects, her drone, her sounds, her face and
shape keys; the [solid partner](../online/partner.md#solid-partner-experimental) and the send rate), Session (who
can join a session you host, whether your Steam friends join without asking, the
players it holds (Players, 2 to 4), the [revive](playing-with-a-friend.md#revive-by-your-friend-experimental), Watch a
friend when I fall ([spectate](../fight/enemies.md#down-in-a-boss-fight-spectate)), the
[cutscene wait](playing-with-a-friend.md#cutscene-wait),
[following the host](playing-with-a-friend.md#following-the-host), the [shared world](../world/objects.md),
[story together](../story/together.md) and Hide popups online, which turns the game's tutorial and record popups off
during online play), Modes ([score attack](../online/modes/scoreattack.md), the
[fishing tournament](../online/modes/fishing.md),
[Doro races in matches](../online/modes/race.md#races-in-a-match) and the [photo hunt](../online/modes/photohunt.md),
each on or off), Saves (the [co-op saves](playing-with-a-friend.md#co-op-saves) at the title and
[shared quests](playing-with-a-friend.md#shared-quests-experimental)), Combat (shared enemies, same place, shared
flinches, stagger resistance, who same-place enemies attack, same spawns, extra enemies, shared bosses, the host's
[boss finisher](../fight/enemies.md#the-finisher) rule (First press or The host only), the host's enemy and boss
scaling and your kill rewards), Display (the [status strip](#status-strip-above-the-card)
above the partner card; the size, sounds and
language of the menu, the chat and the partner HUD; the [day and night cycle](../world/daynight-internals.md)) and Chat.
In a session, Chat ends with a row for each other member past the handshake, `Mute <name>` with On or Off: Enter runs
`coop mute` or `coop unmute` for her, for the game run.

Left and right change a value, and Enter does the same as right. Each change rewrites only that setting's line in
`coop-settings.txt`; comments and other lines stay as they are. Reset all keys rewrites the line of every key setting
(`host_key` included) and adds those the file lacks. The first change since the mod loaded keeps the file as
it was as `coop-settings.old.txt`. A change applies at once, except for the Name tag, Gun mode, Bring out or put away
the rifle, Enemies attack, Same spawns, Extra enemies, Shared bosses, Boss finisher, scaling and kill reward rows. The
Name tag, Gun mode and Bring out or put away the rifle rows say `Saved. It takes effect when the mod reloads (game
start or Ctrl+R).` The other rows count from the next time shared enemies start
(turn the Shared enemies row off and on again, or restart the game). The Same place row applies at once while shared
enemies wait or run. Otherwise it applies from their next start (as guest, only on your screen while they wait or
run).

Shared flinches (experimental) and Stagger resistance (experimental) sit next to Same place. Both are the host's for
every game of the fight pair. Shared flinches makes a light hit's flinch on a shared enemy show in the other game too.
Stagger resistance raises a shared enemy's poise for a short time after it reacted to hits from two or more players
(see [Flinches and stagger resistance](../fight/enemies.md#flinches-and-stagger-resistance)). A change of either row
applies at once while shared enemies wait or run. Otherwise it applies from their next start. As guest, your rows
change nothing in a session the host runs.

To change a key, select its row, then press the new key: `F1` to `F12` except `F10`, alone or with Shift, Ctrl or Alt.
A key that another action already holds is refused: the menu names that action. Esc stops waiting. Enter (or Space)
puts back that key's default; while the row waits, the Enter key hint reads Default. The default is refused the same
way when another action holds it. Reset all keys, the last row of Controls, puts every key back to its default on a
second Select within 3 s: `F1` for the function wheel, `F5` for the Online menu, `F6` for the status, `F8` to leave,
`F7` to travel, `F9` for race checkpoints, `F3` for the bike, `F4` for the rifle, `F2` for the emote wheel and `none`
for `host_key`, which has no row. The new keys work at once, except `F4` for the rifle: gun mode reads its key when
the mod loads, so that one works from the next game start or Ctrl+R. The menu does not say so after a reset. The
console command `coop keys reset` does the same.

The menu, the Sessions and Create a session screens, the guide, the chat, the partner HUD, the code box, the join
popups, the co-op saves' question and notices, the shared enemies', same place, same spawns and shared quests notices,
Night Operation's card, result panel and notices, score attack's card, board, result panel and notices, the fishing
tournament's corner board, result panel and notices, the photo hunt's card, result panel and notices as well as the
Doro race's panel, banners, results and notices use
the game's text language, any of the 23 that the game ships. So do the status line (under the menu and on F6), the
ghost's notices and the notices of a join Steam refused
(`Could not join: ...`). `ui_language=english` keeps them all in English. Without it, a player who joined or left shows in the feed in the game's own words
(`<name> has joined the game.`, `<name> has left the game.`). The other notices of the Steam link (your join code, for
example) and `UE4SS.log` stay in English. So do the error messages from the coop commands, shown in the menu or the code
box.

If the SBO menu or the chat box ever leaves the game without its own keys, open the console (F10 or `~`) and type
`coop ui reset`: the menu, the Sessions and Create a session screens and the boxes close, an open
[host's question](playing-with-a-friend.md#asking-to-join) is answered with Deny, a joiner's wait popup hides (the
player still waits in the lobby) and the game gets its keys back. `coop ui off` removes the SBO menu, the Sessions and
Create a session screens, the chat box, the code box, the join popups, the feed, the partner HUD, Night Operation's card
and result panel, score attack's card, board and result panel, the fishing tournament's corner board and result panel,
the photo hunt's card and result panel and the co-op saves' question until the mod reloads
(game start or Ctrl+R). Notices then go back to the line above your EVE. Your friend's name goes back to the name tag above their ghost. With the UI off,
`auto_coop_save=ask` plays your own saves and `always` still switches to the copies.

### Focus watchdog

While the menu, the Sessions or Create a session screen, the chat box, the code box, a join popup or the co-op saves'
question holds the game's keys, the mod checks every 250 ms that the keyboard focus is still on its UI. When something
else has kept the focus for 1 s (one of the game's screens, another mod, a window switch that does not give the focus
back), the mod does what `coop ui reset` does: the menu, the screens and the boxes close, an open host's question is
answered with Deny, a joiner's wait popup hides, the co-op saves' question closes as Decide later and the mouse cursor
goes. The game gets its keys back at once. One difference: if you already chose co-op and the copies are being made,
that choice stays. The result shows as a notice when the copy ends. Nothing else shows on screen.
`UE4SS.log` says `[StellarCoop] focus watchdog: <who> lost the focus for 1 s: co-op UI closed, the game has its input
back`, where who is `menu`, `sessions` (the Sessions screen), `create` (the Create a session screen), `chat`, `code`,
`ask` (a join popup) or `saves`.
The line before it, `focus watchdog: focus on <widgets>; game paused or its cursor shown: <true or false>; <time since
the last mouse button>`, names the game's widgets that held the focus, or `none` when the game's view, a widget the
mod cannot list or another window had it. `coop-link.log` says `window: another window is in front` and
`window: the game is in front` each time the game's window loses or gets back the foreground (alt-tab, a screenshot
tool).
The watchdog has not been tested in game yet.

- The Steam overlay (Shift+Tab) should leave the focus where it was and then not trip the watchdog (not tested in
  game yet).
- A left or right click on none of the mod's widgets moves the focus to the game. The mod puts it back 50 ms later and
  starts the second over, so such a click closes nothing.
- The watchdog starts once it has seen the focus on the mod's UI. If that has not happened 2 s after the UI took the
  keys, `focus watchdog: our root never took the focus` shows once until the mod reloads, and nothing closes by itself.
  `focus watchdog off: the UI root refused bIsFocusable (<why>)` means it is off until the mod reloads.

## Emote wheel

Hold F2 to open the emote wheel at the centre of the screen, in the look of the game's own item wheel. Point at an
emote with the mouse and release F2: EVE plays it, as `coop emote <name>` does. On a controller, hold D-pad Left for
0.3 s, point with the right stick and release D-pad Left. The game keeps running and the camera stays still while the
wheel is open. A tap of D-pad Left (let go before 0.3 s) stays the game's.

| Input | Keyboard and mouse | Controller |
| --- | --- | --- |
| Open | Hold F2 (`emote_key`) | Hold D-pad Left 0.3 s (`emote_pad`) |
| Point | Move the mouse away from the centre | Push the right stick past half its range |
| Play | Release F2, or a left click | Release D-pad Left, or A |
| Previous or next page | Q (A on an AZERTY keyboard) or E; a right click is the next page | LB or RB |
| Cancel | Esc | B |

- The wheel has 8 pages: Greeting, Expression, Orders, Emotions, Pose 1, Pose 2, Dance and Cut. The pages and the
  emotes have the game's own names in the game's language. The Cut clips and every name with `ui_language=english`
  use the mod's words. It opens on the page you used last.
- The emote you point at stays lit until you point at another one. Releasing with nothing pointed at plays nothing.
- It does not open while EVE rides the bike, is in the air, attacks, dodges, takes a hit, fights or is held by a
  cutscene, nor while the game is paused or one of the mod's screens is open. A notice says why. It closes with nothing
  played when one of these starts while it is open, when the game's window loses the focus, in photo mode and at
  `coop off`.
- The game gets its input back 0.15 s after the wheel closes, so the key that closed it never reaches the game.
- `UE4SS.log` says `[StellarCoop][EM] wheel: open on Greeting (F2)`, then `wheel: emote cutie (release)` or
  `wheel: closed (<why>)`, or `wheel: not opened: <why>`.
- It needs the `StellarCoop.dll` of this version. With an older one, `UE4SS.log` says
  `Native emote wheel reads unavailable (no emote wheel): <why>` once and the wheel does not open.
- If the wheel itself fails to build, `UE4SS.log` says `wheel: off until the mod reloads: <why>`. The wheel does not
  open. The SBO menu, the keys and `coop emote` work as before.

The wheel has not been tested in game yet. What the game does with a 0.3 s
hold and whether a hit always closes the wheel are part of its game test ([Tests](../dev/tests.md)).

## Function wheel

D-pad Right held 1 s on a controller, or F1 (`closet_key`) held on the keyboard, opens the function wheel in a
world with the game's HUD shown and none of the mod's screens or the game's menus open. A fight or a cutscene
refuses it. Point with the right stick or the mouse and let go of the button to run the entry. Letting go with
nothing pointed at closes it. A tap of D-pad Right is still gun mode. The slots, in this order:

1. Gun mode: the same as a tap of D-pad Right or `coop gun`.
2. Bike: the same as F3 or `coop bike`.
3. Warp to Xion: `coop xion`.
4. Warp to last camp.
5. Chat: the chat box. Opened with D-pad Right, it shows its on-screen keyboard (see
   [Chat on a controller](#chat-on-a-controller)). Opened with the closet key, it opens for typing as Enter does,
   without the on-screen keyboard.
6. Blank.

Warp to Xion needs the optional `zSBO_Xion` test pak. Without it the entry says so and travels nowhere.

Warp to last camp takes EVE to the camp she last rested at or fast-travelled to, on a co-op save. Solo it moves her
alone. In an online session the host may use it at any time. The guests follow the host's travel as their
`follow_host` setting says (always, ask or off). A warp to a camp on the same map within 150 m starts no follow. A guest's press is refused: the host leads. With no such camp it
asks you to rest at one first.

A slot whose module is off shows blank. `UE4SS.log` says `functions: <entry> (release): ...` for the entry run.

## Session chat

During a session, in the PvP lobby (Xion's training room or a hall lobby) or with `coop loopback`, Enter opens a text
box at the top left of the screen, under the feed. It opens in a world only, and not while the game is paused or shows
the mouse cursor for one of its own screens. In a hall lobby it does not open while EVE sits on one of the game's
chairs: Enter there picks the game's Get up. While the box is open, the game ignores its own keys, so EVE stands still,
and the mod's keys (F5, F6, F8) do nothing. If the game pauses or shows the mouse cursor while the box is open (EVE
dies, or your friend's photo mode pauses your game), the box closes and what you typed is lost. Alt+Enter never opens
it.

| Key | In the chat box |
| --- | --- |
| Enter | Send the line; on an empty line, close the box. With the quick-reply strip shown, send the focused reply |
| Esc | Close the box; what you typed is lost. With the quick-reply strip shown, hide the strip and keep typing |
| Tab | Show the quick-reply strip with the mouse cursor; press it again to hide the strip |
| Left, right, up and down arrows | With the strip shown, pick a reply (W, A, S, D and Space keep typing) |
| Left click | Show the strip with the mouse cursor; on a reply, send it |

The quick replies have no menu row: Tab, a click or a controller button shows them in the box. The box keeps what you
typed while the strip shows.

### Chat on a controller

Hold LB, then press D-pad Left to open the box on its keyboard. The Chat entry of the [function wheel](#function-wheel)
does the same. LB pressed after D-pad Left opens nothing. LB and D-pad Left open the box in a world with the HUD shown,
none of the mod's screens open, the game neither paused nor on one of its menus and no fight or cutscene. A fight here
means an enemy engaged near EVE. LB is the game's Guard: EVE guards and takes her battle stance, which alone does not
block the chat. Its Replies
key opens the quick-reply strip. The mouse cursor shows,
so the keys and the chips take clicks too. The box opened by Enter shows the strip at the first controller button, at
Tab or at a left click.

The strip is a grid of 3 rows of 3 chips: the 8 quick replies (Follow me, Wait here, Ready, Thanks!, Nice!, Need help,
Heading to camp, Be right back) and Keyboard. The D-pad picks a chip (left and right wrap over the 9). A sends the
reply and keeps the box open. A on Keyboard, or Down on the last row, opens the on-screen keyboard. B closes the box.
A quick reply goes out as its number with the English line. Each player sees it in their own menu language, also
after a later change of language. A player on an older version sees a box glyph, the number and the English line.

| Button | On the on-screen keyboard |
| --- | --- |
| D-pad or left stick | Move between the keys |
| A | Type the focused key; on Send, send the line as Enter does; on Replies, go back to the strip |
| B | Delete the last character; on an empty line, close the box |
| Y | Type a space |
| LB | Shift |
| RB | The accents and symbols page |

The keyboard has the digits, the QWERTY letters, an apostrophe, a comma, a period and a question mark, then Shift,
the accents page, Space, Delete, Send and Replies. Shift gives the capitals and symbols. The accents page holds accented
letters, ¡ and ¿. It types at the end of the line only, in the same box the physical keyboard types in, which
keeps working. Other scripts than the Latin one need the keyboard and the input methods of Windows.

- Any keyboard layout works, with accents: the game's own text box turns your keys into characters. A line holds at
  most 200 bytes (200 letters, fewer with accents or emoji), and the rest is cut. From 160 bytes, a counter at the
  right of the box shows how many you typed, for example `172/200`. It turns red past 200.
- Your lines show at once in white, your friend's in teal and notices in grey, each with the time. A line that could
  not be sent turns red and ends with `(not sent)`. At most two lines a second are sent. When four lines are waiting,
  the line you typed stays in the box: press Enter again.
- While the box is closed, the feed shows the lines of the last 8 s, at most 6 rows. While it is open, the feed shows
  the last 12 rows. The feed hides while the SBO menu is open. Its Online tab shows the newest notice instead.
- A sound plays when a line from your friend arrives (unless `ui_sounds=off`).
- In the PvP lobby, your lines go to every player of your match lobby who has finished connecting. With nobody
  connected, they stay on your screen only, and the first one adds a grey notice:
  `No other player is connected yet: your messages stay on your screen.` The notice comes back each time you are alone
  again, after a connected player left or after you come back to the lobby. A player who connects later does not get
  the lines typed before. With nobody connected, leaving the lobby world clears the history as the end of a session
  does, and a warp to another hall, the hop to an arena or the return to Xion each leave it.
- While you host or have joined an online session and nobody is connected yet, the box opens too. Your lines stay on
  your screen, with the same grey notice once. The pad chat (LB and D-pad Left, the function wheel's Chat, the
  quick-reply strip, the on-screen keyboard) works then.
- Outside an online session and the PvP lobby, Enter shows `Chat needs a session or the PvP lobby.`, at most once every 10 s.
- `chat=off` in [coop-settings.txt](settings.md#coop-settingstxt), or the Chat section of the Settings tab, hides your
  friend's lines and sends none. Enter then shows `Chat is off (SBO menu, Settings, Chat).`
- The history is kept in memory only, 50 lines at most. It is cleared when the session ends, at `coop off` and when
  the mod reloads (game start or Ctrl+R). Chat text never goes into a log, a report or the console, and its two files
  exist for a moment only (see [Files in the mod folder](settings.md#files-in-the-mod-folder)). A crash or a forced kill can leave
  the last line in `coop-say.txt` or `coop-chat.txt` until the next game start, which deletes it. A crash dump holds
  the game's memory, so it may hold lines of the session.
- Key binds of other mods still run while you type.
- The mod cannot tell when the game's console has the keyboard. During a session, the Enter that runs a console command
  other than `coop ...` also opens the box a moment later. Press Esc to close it.
- If the on-screen UI stopped after an engine error (`UE4SS.log` says why), the box does not open
  (`The chat box is off (the UI stopped, see UE4SS.log).`), and your friend's lines show on the line above your EVE.

## Partner HUD

During a session (or `coop loopback`, where your own values stand in for your friend's), three parts show your
friend, in teal:

- The card, at the top left above the feed: their Steam name, then one row each for their HP (three lines of dots),
  shield blocks and Beta cubes, filled by the same rules as your own gauges at the bottom left. The right end of the
  name's line shows their ping and map, for example `118 ms · e04` (`card_details`), `DOWN` in red while they are down,
  or `elsewhere · b07` while they are on another map. It shows `connection lost`, or `—` when no HP has come from them
  for 3 s; both grey the card out and keep their last values.
- The marker over their ghost's head: their name, a row of HP dots, a shield line, and the distance once they are more
  than 15 m away. While the marker shows their name, the ghost's own name tag is hidden. With the marker off, or the
  on-screen UI stopped, the name tag is back (`name_tag`). The tag draws only Latin-1 letters: others show as `?`,
  and a name that would lose more than half of them reads `Partner` (in your language when the tag can draw it).
- The arrow at the edge of the screen, which points to them when they are out of view or behind you, with the distance
  and three HP pips.

In a session of more than 2 players, the card, the marker and the arrow follow one member: the host on a guest, the
pair on the host (see [More than 2 players](playing-with-a-friend.md#more-than-2-players)), or the first guest linked
while the host has no pair. Each other member past the handshake gets a row to the right of the card, in the game's
fonts and HUD dots: her name, her state on the same line and a row of HP dots under them. The state reads as on the
card: `DOWN` in red, `elsewhere · <map>`, `connection lost`, `—` with no HP from her for 3 s, else her ping and map
with `card_details`. A row greys out as the card does. The alert sounds once when she goes down and when her
connection is lost. The rows go three to a column, six at most, right of the card as `ui_scale` sizes it. They show
with `partner_card` and hide when the card does. They never show in a match lobby. Their HP shows each reading as it
comes, without the card's 300 ms move.

While nothing comes from your friend (connection lost, or no HP for 3 s), the marker and the arrow turn grey and stay
where your friend was last seen, until they are back or one of you changes map. On another map there is no marker and
no arrow; the card says where they are. The card, the marker and the arrow stay inside the screen at any resolution
and `ui_scale`. From `ui_scale=125` the card covers the top line of the chat while the chat box is open.

The gauges move over 300 ms. They run up to about 0.65 s behind your friend's own screen, plus the network delay. The
game's alert sound plays when your friend goes down and when the connection is lost (unless `ui_sounds=off`). Settings >
Partner turns each part on or off at once: `partner_bar` (the marker), `partner_arrow`, `partner_card` and
`card_details`. The card, the marker and the arrow hide while the game is paused or shows one of its own screens (a
shop, a dialogue choice). Your own photo mode hides them too, like the rest of the mod's screen.

### Status strip above the card

Settings > Display > Status line (`status_overlay`) adds a status strip above the card: Off, Compact (the default) or
Detailed. Each player's setting is their own, and a change shows at once. The strip shows whenever the
[status line](../usage.md#the-status-key-f6) says something other than `not in a session` or `waiting for Steam`: while you host
(alone too), while a friend connects or you play in their game, while an invite is held or you rejoin, and after the
Steam link stopped.

- Compact: the status line without its `Co-op:` start, and the ping at the right end, for example `hosting Alex.` and
  `118 ms`. While the link is lost, the row starts with `connection lost`, turns red and shows no ping.
- Detailed: the same, and a second row with what is shared now: `Enemies <n>` while shared enemies run (the `enemies=`
  count of `coop fight status` as host, `pairs=` as guest), `Same place <n>` while same place runs (`piloted=`),
  `Quests on` while shared quests run, and the poses you send a second. For example
  `Enemies 3 · Same place 2 · Quests on · 60/s`.

A row too long for the strip ends with `…`. The strip uses the menu's language. It grows with `ui_scale` up to 100 %
only, so it never covers the card, and it hides when the card does: while the game is paused (your friend's photo mode
included) or shows one of its own screens, and in your own photo mode.

## Guide

The guide has nine pages on what the mod adds, with the Mother Sphere art by timediffer24 on the left. At the mod's
first run it opens on the title screen once the on-screen UI has loaded, and the [co-op saves](playing-with-a-friend.md#co-op-saves) question
waits until it closes. You can open it again from the Guide row of the SBO menu's Help tab or with `coop guide`, on the title screen
or in the world, but not while the game is paused or shows one of its own screens, and not while the co-op saves'
question, the host's question, the chat box or the code box is open.

| Key | In the guide |
| --- | --- |
| Left arrow, A or Q | Previous page |
| Right arrow or D | Next page |
| Up arrow, W or Z; D-pad or left stick up | Up |
| Down arrow or S; D-pad or left stick down | Down |
| Enter or Space; A | Select |
| Esc; B | Close |
| Mouse | The row under the mouse takes the focus; a left click selects it |

The rows are Next, Back, Don't show again and Close. For 1 s after the guide opens, Enter, Space, A and a click do
nothing. Don't show again, or a close on the last page, writes `coop-guide.txt` in the mod folder, and while that file
exists the guide does not open by itself. Delete it to see the guide at the next start. With no key for 3 minutes the
guide closes, so a controller the mod cannot read does not keep you on it. If the art does not load, `UE4SS.log` says
why and the guide shows without it.

The key hints under the rows (Move, Select, Close) are the game's own hint widget, as in the SBO menu: the icons of
the device you used last, on a keyboard the keys of the game's own key map. If that widget cannot be made, the guide
shows its own key images and `UE4SS.log` says
`[StellarCoop] guide: part WB_Common_IndicatorBtnDefault_C: <why>; left out until the mod reloads` once.

## Pause menu

The game's pause menu gets an Online tab after Settings, then a Shop tab ([Shop page](#shop-page)). The Online tab
opens the Online page inside the pause menu, laid
out like the game's Settings page: a list of categories on the left, the rows of the chosen category with their
values in the middle, the name of the focused row on the right. Its rows change a value or run as the game's
Settings rows do. The page and the SBO menu's Settings tab run the same code: a value changed on one shows on the other, written on
the same line of [coop-settings.txt](settings.md#coop-settingstxt). Host a session and Write a bug
report run with the pause menu open. Find a session, Join with a code, Guide and Invite a friend open their own rows
on the page ([below](#find-a-session-join-with-a-code-and-guide)). Chat and Lobby menu close the pause menu first,
then run once the game runs. The test tools pages stay in the [SBO menu](#sbo-menu)'s Help tab (F5): the page has
none.

### Opening the page

- Click the Online tab. Under the mouse it lights up as the game's own tabs do.
- On Settings, press RB on a controller or E on the keyboard (the game's next-tab key).
- On the first tab (Equipment, or the first one the game has unlocked), press LB on a controller or the game's
  previous-tab key on the keyboard (Q, or A on an AZERTY keyboard).

The tab row reads as one ring of ten tabs: Settings, Online, Shop, then Equipment (or the first tab the game has
unlocked). From the Online page, LB goes to Settings and RB to Shop. From the Shop page, LB goes to Online and RB to
the first tab. On the first tab, LB goes to Shop. The game's own 8 tabs stay as they are. The arrows at the ends of the
tab row still skip Online and Shop: the game runs them without the key path the mod watches.

### What the page shows

The left list depends on the state. With no online session: Session, Shared world, Combat, Game modes, Controls,
Display, Other players, Photo mode, Saves and Help. A host sets her rules before she hosts, as on the SBO menu's
Settings tab. In an online session the list also has Players, second. Each category has sections with a header, as in
the game's Settings page. With no online session, Session starts with Play online: Host a session, Find a session and
Join with a code. In the SBO lobby's world Play online also has Lobby menu. Help ends with Version, our version. In
an online session it starts with This session: Invite a friend, Copy my code, Chat and Leave the
session. Each row shows its value as the SBO menu shows it: On or Off, a choice, a number, a key name. The pane on the
right shows the name of the focused row, or of the category while you are in the list. Under the name it shows what the
last press asked or why it was refused: the question of a row that asks twice, which keys a key row takes, the SBO
menu's note when a value could not be saved. A move clears it. No row has a picture.

The page is made of the game's own Settings parts: the list item, the section header, the action row, the row with
a choice, the slider row and the description pane. A part that cannot be made outside the game's Settings page is
drawn in the SBO menu's style instead. `UE4SS.log` says which for each part.

| Key | On the page |
| --- | --- |
| Up arrow, W or Z; D-pad or left stick up | Up in the list or in the rows |
| Down arrow or S; D-pad or left stick down | Down in the list or in the rows |
| Right arrow or D, Enter or Space; D-pad right or A | From the list into the rows of that category |
| Left arrow, A or Q; D-pad or left stick left | On a row: its previous value |
| Right arrow or D; D-pad or left stick right | On a row: its next value |
| Enter or Space; A | On a row: its next value, run it, or wait for a key (see the table below) |
| Esc; B | From the rows back to the list. In the list: close the pause menu, as Back does on Settings. While a key row waits for a key: stop waiting |
| Mouse | A row under the mouse takes the focus. A list item under it lights up. A mouse at rest moves nothing |
| Left click | Show the rows of the list item under the mouse. On a row's value: its left half gives the previous value, its right half the next one. Elsewhere on a row: as Enter |
| LB, RB, a click on one of the game's tabs | Go to that tab of the game's pause menu |
| The key that opened the pause menu (Start on a controller) | Close the pause menu |

In the rows, up and down skip the headers and wrap around. A long category scrolls.

| Row | Left or right | Enter, A, or a click on the row's name | Sound |
| --- | --- | --- | --- |
| A choice or On and Off (Who can join, HP marker) | The previous or next value; the end wraps to the start | The next value | Settings select |
| A number (Players, Enemy HP, Menu size) | One step down or up, held at both ends | One step up | Settings select; the refusal beep at an end |
| A key (Open this menu, Show the status) | Nothing | The row reads Press a key. The next F-key, with Shift, Ctrl or Alt if you like, is checked against your other keys as in the SBO menu. Enter (A) puts back its default; Esc (B) stops waiting | Settings confirm; Settings select when the key is taken, the refusal beep when it is refused |
| Copy my code | Nothing | Copies the code | Settings confirm |
| Invite a friend | Nothing | Shows the friend picker's rows in place of the category's ([below](#find-a-session-join-with-a-code-and-guide)) | Settings focus |
| Write a bug report | Nothing | Runs `coop report`. The pane names `coop-report.txt`. The pause menu stays open | Settings confirm |
| Host a session | Nothing | Asks first. A second Enter within 3 s on the same row hosts with the Who can join value set on the page, the request that Start sends on the Create a session screen. The pause menu stays open. A refusal shows in the pane | Settings confirm |
| Leave the session, Remove a player, Reset all keys | Nothing | Asks first; a second Enter within 3 s on the same row runs it, as in the SBO menu | Settings confirm |
| Mute a player | Mute or unmute | Mute or unmute | Settings select |
| Find a session, Join with a code, Guide | Nothing | Shows its own rows in place of the category's ([below](#find-a-session-join-with-a-code-and-guide)) | Settings focus |
| Chat | Nothing | Closes the pause menu, then opens the chat box once the game runs | Settings confirm |
| Lobby menu | Nothing | Closes the pause menu, then opens the SBO lobby's menu, as the SBO menu's Lobby menu row | Settings confirm |
| Version | Nothing | Nothing: the row shows our version | The refusal beep |

A press the SBO menu would refuse changes nothing and plays the refusal beep of the game's Settings rows
(`ui_beep`): a number at its end, a row that is no longer shown (the session ended, the code went), a key another
action holds, a value that could not be saved, a row the SBO menu could not run. Online tab in the pause menu set to
Off on the page closes the pause menu; the next pause menu has no Online tab.

Chat waits for the game to run after the pause menu closed. If the game stays paused for 2 s, the chat box does not
open and the notice of the Online tab shows. Every other row runs with the pause menu open. The page draws its rows
again after each press. It also reads the state every 0.25 s while it shows: an
online session that begins or ends changes the list and the rows at once. The cursor stays on its row. When that row
went, the cursor goes to the first row of its category.

A list item reached by the mouse or the keys plays `ui_move`, the sound the game's Settings list items hold. A row
reached, and a click that shows another category, play the focus sound of the game's Settings page (`UI_Tab_2_Cue`).
A value changed plays the select sound of its rows (`UI_Setting_Select_Cue`), a row run their confirm sound
(`UI_Setting_Confirm_Cue`). Entering the page plays `ui_move` too. The mouse arriving on the Online tab plays
`UI_Common_Hover_Cue`. These last two are picks: the cues the game plays for its own tab row are not read yet.

F5 opens the SBO menu on its Online tab. Its Help tab holds the test tools.

`pause_tab=off` in [coop-settings.txt](settings.md#coop-settingstxt) or Online tab in the pause menu (Settings,
Controls) removes the tab from the next pause menu. RB on Settings then goes to Equipment as in the game. LB on
Equipment goes to Settings.

### Shop page

The Shop tab opens the Shop page, laid out as the Online page: one list item, Shop, then a row each for the
[team shop](../world/teamshop.md) and Night Operation's shop. A shop whose module is off is not listed. With both off
the page is empty: Esc, B and Back close the pause menu. Open it with a click on the Shop tab (also from the Online
page), RB on the Online page (E on the keyboard) or LB on the first tab (Q, or A on an AZERTY keyboard).

Up and down (the arrows, the D-pad or the left stick) move between the shops. Enter, A or a click on a shop closes the
pause menu. The shop opens once the game runs. If the shop refuses, a notice says why. If the game stays paused for
2 s, the shop does not open and a notice says so. Outside a [co-op save](playing-with-a-friend.md#co-op-saves) both
rows read `Co-op save only`: Enter, A or a click then plays the refusal beep and the pane says `Co-op save only`. Esc
or B goes from the rows back to the list, then closes the pause menu.

### Equipment page

With the Stellar Closet module on, the game's Equipment page (the first tab) holds all of
[Stellar Closet](../closet/closet.md#the-equipment-page). The closet is display only: it never writes the game's
equipment, inventory or save. Open it from the game's pause menu, from the Closet row of the SBO menu's Online tab or
with `coop closet menu`.

- The Nano Suit list gets our rows after the game's suits: Save look as preset, the presets, Show (All, Favourites,
  Original, Custom), Colour and options, the custom outfits, the game's suits you do not own ("(preview only)"), Make
  preview pictures, Clear preview pictures and Reset Stellar Closet. The Earring list gets the pack earrings after the
  game's.
- The Hair slot opens the game's Hair Salon. Our hairs and ponytails are extra tiles after the game's styles.
- Our Exterior icons Head, Torso, Arms, Hips, Legs and Body sit under the game's seven, each only when its region has
  pieces. Each opens its region's page in the game's suit-list style: a header row per slot, then its pieces with None
  first. On Body the Colour key or the Shape row opens the Shape page.
- The studio EVE shows the row or tile under the cursor. Select on ours wears it at once.

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Wear our row, tile or piece; run an action row | A | Enter, Space or a click |
| Favourite a custom outfit | R3 | F |
| The Colour key: the Colour and options page (Global colours alone on a game suit), a preset's page, the Shape page on Body | D-pad Right | Right arrow, or the Colour and options row (or the Shape row) with a click |
| Back one page | B | Esc or a right click |
| Preview picture of the outfit under the cursor | View held 1 s | P |
| Camera mode on and off | L3 | C |
| Turn, zoom, raise the studio camera | Camera mode: the right stick turns and zooms, LT held with the right stick pans and raises, the mouse wheel zooms | J and L turn, U and O zoom, I and K raise; Shift with I, J, K or L held pans and raises; a right drag turns, a middle drag pans |
| Reset the studio camera | Camera mode: R3 | Backspace |
| Next light preset | Camera mode: D-pad Left or Right | V (camera mode: the Left and Right arrows too) |
| Light intensity down and up | Camera mode: Square held with LT, RT | Shift+U, Shift+O |

The closet's pages (Colour and options, a preset's page, the name page, the Yes/No pages, the Shape page) show in
the game's settings style over the game's list, the studio EVE still visible. Up and down walk the rows, left and
right change a value, A or Enter runs a row, B or Esc goes back one page. The camera works on the Nano Suit and
Earring lists only. A closing pause menu, a tab change, `coop ui reset` or `coop off` closes every closet page.

### Find a session, Join with a code and Guide

Each of these rows shows its own rows in place of the category's. The left list stays, its category in the game's
select look. Esc or B goes back to the row that opened them. A click on a list item shows that category's rows. The
page reads them again every 0.25 s while it shows.

Find a session runs the code of the [Sessions screen](#sessions-screen) without its screen. Opening it asks for a search
of the tab used last, as the screen does. Search shows that tab: left or right switches between Public and Friends, then
searches the new tab as the screen does. Refresh searches again, 5 s after the last search at the earliest. Pressed
sooner, it plays the refusal beep. The pane then says how many seconds are left. While a search runs, Refresh reads
Cancel and stops it. Under a header naming the tab come the sessions found, each with the host's name, the region, the
players and the ping. While no session shows, the header gives the status instead, such as Searching… or No open
session. On Search and Refresh the pane shows the status and your version. On a session it shows its details: the
region, the camp, the players and ping, the rules, Steam friend, the version. Enter on a session asks to join it and
closes the pause menu. The join then goes on over the game, as after the Sessions screen. Find a session shows only with
no online session: when one begins, the cursor goes to the first row of Session.

Join with a code has seven places, one for each character of the code, then Join. Left and right on a place go through
the 32 characters a code is made of (the digits and the letters without I, L, O and U). From an empty place, right
gives 0 and left gives Z. Join shows the code the places make. Enter on it checks the code as the code box does. With a
place left empty it plays the refusal beep. The pane says what a code looks like. A code that passes asks to join and
closes the pause menu. The places are empty each time you open it. Typing or pasting a code stays in the
code box (F5, Join with a code): a text field inside the game's pause menu needs native work.

Guide shows one row a page of the [guide](#guide), with the page's title. The pane shows the page's text. Enter on a
page does nothing.

Invite a friend shows the [friend picker](#friend-picker) as rows: a header, then one row a Steam friend who is online,
with the state as the value. Up and down (D-pad, left stick or the arrow keys) move. A, Enter or a click on a friend
invites that friend. The pane then says `Invite sent to <name>.` The pause menu stays open. Esc or B goes back to
Invite a friend. Leaving the rows any way (Esc or B, a click on a list item, closing the pause menu, the online
session ending) stops the friend list. With no answer from Steam, Enter on `Invite with the Steam overlay` opens
Steam's invite overlay, as `coop invite`. The pause menu stays open.

### When the page cannot open

Then the Online tab does what it did before the page. A click on it, RB on Settings or LB on the first tab closes the
pause menu through the game's own close (the one Back uses). The SBO menu opens on its Online tab once the game is no longer paused. If
the game stays paused for 2 s after the pause menu closed, the SBO menu does not open: a notice says so. This happens
when:

- the page could not load or be made (`UE4SS.log` says why once);
- `StellarCoop.dll` is older than the page (no `coop_pause_enter` or `coop_pause_page`).

When the native part answers off (not the game build it knows, after `coop off`, or after its fault), nothing opens.
A click on the tab stops the tab with the `[PT] STOP` line, as before the page. RB on Settings goes to Equipment. LB
on Equipment goes to Settings.

If the page fails while it shows, it hides. The pause menu closes and the SBO menu opens on its Online tab. At `coop off` the page
hides and the pause menu closes as Back closes it.

### Testing the page in the game

The game tests of the first build showed the page, its keys, the mouse and its former row that opened the co-op menu
working. The steps below check the rows that change a value, run or show their own rows. Before the test, install the
build when the game is closed. After each step keep `UE4SS.log` (the `[PT]`, `menu:` and `sessions:` lines) and
`coop-link.log`. The steps go from the least risky to the most.

1. Pause and open Online with no online session. Expect: Shared world, Combat and Game modes in the list, Help last
   and no Test tools. Session starts with Play online and Host a session. Close the pause menu, press F5. Expect: the co-op menu
   with every row, its Test tools included.
2. Help: Guide. Expect: the nine page titles in the rows, each page's text in the pane as you move, Help lit in the
   list. Night Operation and Doro races show `<n>` and `<name>` with their brackets. The text of Doro races shows to
   its end. Esc: back on Guide. Open it again, then click Session in the list: Session's rows.
3. Other players: HP marker. Press right, left, then Enter. Then click the left half of its value, then the right half.
   Expect: On and Off switch at each press, with the select sound of the game's Settings rows. Close the pause menu,
   open the co-op menu (F5), Options: HP marker shows the same value.
4. Session: Players. Left to 2, right to 4, right again. Expect: the refusal beep at 4 and no change. Who can join:
   right through Public, Friends only, Invitation and Private. Expect: Friends join without asking only under Public
   and Invitation, the focus staying on Who can join.
5. Controls: Show the status. Enter. Expect: the row reads Press a key, the pane says which keys it takes. Press F5.
   Expect: the beep, the pane says Open this menu already uses this key. Press Shift+F6. Expect: taken. Enter on it,
   then Enter again: F6 is back. Enter, then Esc: it stops waiting. Note whether the F-keys reach the page at all.
6. Controls: Reset all keys. Enter once. Expect: the pane asks. Wait 4 s, Enter: it asks again. Enter twice fast: the
   keys go back to their defaults.
7. Help: Write a bug report. Expect: the pause menu stays open, the pane names `coop-report.txt`. After the test,
   check the time of that file in the mod folder.
8. Session: Join with a code. Expect: seven rows reading `_`, then Join reading `___-____`. Left and right change a
   place. Join with a place left `_`: the refusal beep, the pane says what a code looks like. Esc: back on Join with a
   code. Note whether `_` shows in the value's font.
9. Session: Find a session. Expect: Search reading Public, Refresh, then the sessions or a status under a header.
   `UE4SS.log`: `sessions: on the Online page, public`. Note whether Searching… turns into sessions or
   `No open session.` while the game stays paused. Right on Search: Friends. Refresh twice fast: the beep, the pane says
   `You can search again in <n> s.` Esc: back on Find a session.
10. Session: Host a session. Enter: the pane asks. Wait 4 s, Enter: it asks again. Enter twice fast. Expect: the pause
    menu stays open, no Create a session screen. Within a second or two the Session rows change to Invite a friend,
    Copy my code and Leave the session. `UE4SS.log`: `OK: asked the native part: host <who> <n>`. Note whether the
    rows change while the game stays paused.
11. While you host: Copy my code. Expect: no screen changes, the code is copied. Invite a friend: the rows list your
    online Steam friends. Enter on one: the pane says `Invite sent to <name>.` The friend gets a Steam invite. Esc:
    back on Invite a friend. Chat: the chat box after the pause menu closes.
12. Display: Online tab in the pause menu, Off. Expect: the pause menu closes and the next pause menu has no Online
    tab. Put it back On in the co-op menu's Options.
13. With a friend, on the friend's PC: Join with a code with your code, then Join. Expect: the pause menu closes, the
    join goes on as with the code box. Another time: Find a session, Public, your session, Enter. Expect the same.
14. With a friend: Players, Mute <name> with Enter, then with right. The co-op menu's Options show the same. Last,
    Session: Leave the session with two Enters. It runs while the game is paused, which the co-op menu never did.
15. In an SBO lobby: Session: Lobby menu. Press A on the pad. Expect: the pause menu closes, the lobby menu opens.
    Another time click the row. Expect the same.
16. Help: Version. Expect: the mod's version as the value. A, Enter and a click give the refusal beep. Left and right
    do nothing.
17. The Shop tab: from Online press RB, then from Equipment press LB. Expect: Shop each time, with the team shop
    and Night Operation's shop. A on a shop row, then a click on one. Expect: the pause menu closes, the shop opens.
    On a save that is not a co-op save: the refusal beep, the pane says Co-op save only. B and Esc twice close the
    pause menu.
18. The friend picker on the pad, then with the mouse, in the pause menu's Online tab and in the F5 menu's Online tab.
    Pad: D-pad and stick move, A invites, B goes back. Mouse: the friend under the mouse takes the focus, a click
    invites. Esc goes back. A or a click on Reading… or No Steam friend is online. gives the refusal beep in both
    menus. Leave the picker open for 30 s with a friend online. Expect: the friend stays listed.

Stop on a crash, a freeze, a pause menu that does not close, or the game paused with no menu. Note without stopping: a
row that flashes its focus look when its value changes, a row that flashes every quarter second, a sound that does not
play, a click half that acts on the wrong side, a pane note you cannot read, a guide page cut in the pane, Chat that
does not open after the pause menu closed, a list that does not change after Host a session or Find a session while
the game stays paused, an overlay or a notice that does not show over the pause menu.

### What is not known before the test

Most points have their own log line.

1. Whether the game's Settings page hides itself when the page opens. The mod runs the game's own step for leaving a
   page; whether that step hides its widget was not readable. The line `SB's pages after the deactivate` lists the
   game's 8 pages with their state, once at the opening and once 0.5 s later.
2. Whether the game's Settings parts can be made outside the game's Settings page (one line per part). Whether a
   choice row or a slider row shows SBO's value or the one of the game's setting it was made for.
3. What the game does with a click on a tab button it did not make. The game binds each tab's click by the tab's name
   when the pause menu's logic starts, so no binding of the game's should reach the Online tab (`one frame later SB's
   pause menu shows tab 9`).
4. Whether the mouse over the Online tab counts as over its button (`Button_Action yes`; the line also gives the
   tab's own answer, `tab button`). Whether the game's hover sound plays on it: the sound is not in the tab button's
   own asset, so where the game plays it from was not found.
5. Whether the item under the mouse on the page is the one that takes the focus at your screen size (no line: watch
   the page).
6. What the game does with up, down, select, the arrows and the mouse wheel while none of its pages is open.
7. Which key the game uses for Back on the keyboard. Whether Esc is also the pause key: if it is, Esc in the rows
   closes the pause menu instead of going back to the list. Whether your controller's confirm and back buttons are
   swapped.
8. Whether the game's tab lock is already off when you click (`SB's tab lock is on`).
9. How the game's focus look on the tab buttons shows together with the mod's.
10. Where the page draws against the key hints, the covers and the fade; which key hints show on the page.
11. Whether the game reads the open tab elsewhere, for example to reopen the pause menu on the tab it showed last.
12. Whether the confirm sound and the refusal beep play (`ui_beep` is a sound wave, as `ui_move`, which plays).
13. Whether the pane shows its note under the name where you can read it. The game's pane had no text there before.
14. Whether a row whose value changed flashes its focus look: the mod makes the row again with its new value.
15. Whether the two halves of a value match where the game draws it at your screen size. The value part runs from 610
    to 1570 of the row's 1640 units, as the game's Settings rows lay it out.
16. Whether the F-keys reach the mod while the pause menu is open. Enter, the arrows and Esc do.
17. What a change of a ghost look, of Shared world or Leave the session does while the game is paused. The co-op menu
    only ever changed them with the game running.
18. Whether a slider row's bar follows its value.
19. Whether Chat runs once the pause menu closed. The first build's row that opened the co-op menu took the same path
    and worked. If it fails, `UE4SS.log` says `[PT] pause tab: chat failed: <why>`.
20. The notice after 2 s still paused says the co-op menu did not open, also when the row was another one.
21. Whether Steam's answers reach the mod while the game is paused: the lobby made (Host a session), a search's
    sessions (Find a session), the first steps of a join. The request goes to the native part at once. Steam's
    callbacks run on the game's own thread, which the mod has not measured while paused. Until an answer comes, the
    rows stay as they were.
22. Whether Steam's invite overlay opens over the pause menu (the friend picker's overlay row, with no answer from
    Steam).
23. Whether the native part writes `coop-report.txt` while the game is paused, as it does with the game running.
24. Whether a notice of the native part (a host refused) shows over the pause menu.
25. Whether reading the state every 0.25 s shows on screen. A row is made again only when its words or its value
    change: a status of Find a session that changes may flash its header.
26. Whether the pane shows a long guide page to its end. Its text wraps in the pane's scroll box. The page's parts
    take no mouse, so a text cut at the bottom stays cut.
27. Whether `<n>` and `<name>` in the guide's Night Operation and Doro races pages show as text in the pane, which is
    a rich text block.
28. Whether `_` shows in the font of the game's row values (Join with a code).

### Log lines

- `coop-link.log`: `pause tab on: 0x145c26768 swapped from the GameMenu logic's input to our hook` at start. When
  another mod's hook was in that pointer first, the line is `pause tab on: 0x145c26768 swapped from <address>
  (another mod's hook) ...`: the Online tab works and every other press goes on to that mod. Then
  `pause tab: RB on Settings or LB on the first tab opened the Online tab (<n> this run)` at each of those presses.
  `pause tab: RB on tab 8 went to SB (lock <n>, <n> tabs enabled)`, or `LB on tab 1`, says the game took a press where
  the Online page could have opened, with the game's tab lock byte. It is written 8 times a run at most.
  `pause tab: an action kept from SB on the Online page, Back or one SB ignores there (<n> this run)` counts the presses
  the native part keeps from the game while the page shows. `pause tab refused: ...` means that pointer holds 0 or
  changed during the swap, or its page would not change: RB on Settings goes to Equipment as in the game. A click on the tab still opens
  the page. `pause tab fault ...: off for this run` means a fault in the mod's hook or in its reads of the open pause
  menu: RB on Settings goes to Equipment. A click on the tab stops the tab with the `[PT] STOP` line. `pause tab: asked
  off, ...` and `pause tab: asked on, ...` follow the setting.
- `UE4SS.log`: a value changed on the page logs `menu: <setting>=<value> saved in coop-settings.txt`, as the co-op
  menu does; one not saved logs `menu: <setting>=<value> not saved: <why>`. Host a session, Invite a friend, Write a
  bug report and Join with a code's Join log the console's line: `OK: asked the native part: host <who> <n>`
  (`invite`, `report`, `join <code>`), or `STOP: <why>`. Find a session logs `sessions: on the Online page, <tab>` as it
  opens and `sessions: ask to join lobby <lobby>` at a join.
- `UE4SS.log`: `[PT] hook on: WB_GameMenu_Master_C:Construct` once a Lua load, or `[PT] STOP: <why>; the pause menu
  keeps its 8 tabs until the mod reloads`, after which the mod asks the native part `pausetab off`.
  - `[PT] online page: <part> built from SB's class` or `[PT] online page: <part> not built (<why>); the kit's drawing
    in its place`, once per part, then `[PT] online page: built in <ms> ms: <n> SB parts, <m> drawn by the kit`.
  - `[PT] online page shown (from tab <t>, by <LB or RB|a click>)` and `[PT] online page: SB's pages after the
    deactivate: WB_Equip_Set=<state> ...`, then the same 0.5 s later.
  - `[PT] online page hidden: SB shows tab <t>`, `... the pause menu closed`, `... the pause menu is gone` or
    `... coop off`.
  - `[PT] click: Online tab hovered: Button_Action <yes|no>, tab button <yes|no>` at each click while a pause menu
    holds the tab. The page opens on `Button_Action yes`. Then `[PT] click: one frame later SB's pause menu shows tab
    <t>` (or `is closed`).
  - `[PT] online page: SB's tab lock is on; nothing changed` and `[PT] online page: the game has no pause menu open`:
    the page did not open, nothing else changed.
  - `[PT] online page: find not shown: the online session module is off` (or `join_code`): the online sessions are
    off until the mod reloads, so Find a session or Join with a code plays the refusal beep and shows nothing.
  - `[PT] online page: <part> look refused: <why>` once per part, when the game refuses a focus look. `[PT] online
    page: detail media refused: <why>` once, when the pane's picture part cannot be hidden.
  - `[PT] online page: off until the mod reloads: <why>; the Online tab opens the co-op menu as before`, or `[PT]
    online page: off while shown; the pause menu closes and the co-op menu opens as before`.
  - `[PT] pause tab: the game stayed paused for 2 s; the pause menu is the player's` comes with the notice. Nothing
    runs then: neither the co-op menu nor the page's row. `[PT] pause tab: <what> failed: <why>` means the step that
    runs once the pause menu closed raised (`the co-op menu`, or `chat`); the tab goes on.
    `[PT] pause tab: LB or RB at an end of the tab row with no Online tab shown; nothing opened` means the native part
    took LB or RB on a pause menu the mod had not seen built. `[PT] pause tab: nothing closed: the game has no pause
    menu open` means the game closed its pause menu first. When the native part cannot close the pause menu at all (an
    older `StellarCoop.dll`, a game build it does not know, or after its fault), the STOP line gives that reason. `[PT]
    pause tab: pausetab on not asked: <why>` means the request could not be written; the mod asks again every 250 ms.

## Teleport screen

The game's between-regions teleport screen has 7 tabs and drops every active Tetrapod past the 7th. The mod adds up to 2
more tabs, so it shows up to 9 regions, in the game's own order. Holding on a tab travels as on the game's own tabs, with
the mouse, the keyboard or a gamepad. Tabs without a region stay hidden.

8 tabs fit on the screen. With 9, a horizontal bar appears under the row: drag it with the mouse or use the wheel. With
the keyboard or a gamepad, moving left and right should follow the focus. A region past the 9th still does not show.
Added tabs appear at once, without the game's fade-in.

The screen writes nothing to your save and unlocks no trophy. After `coop off`, or if a check fails, the screen goes back to the game's 7
tabs. Screens already open keep their tabs until they close. These lines tell you what happened:

- `coop-link.log`: `region tabs on: 0x145c44978 swapped from the Region logic's init to our hook` at start, and
  `region tabs: <n> records added, <n> in the list, <n> tabs in the Region logic` once, for the first screen opened. With
  0 records added on a screen that opened with the mod's hooks on, the screen was built in another order than expected.
- `coop-link.log`: `region tabs refused: ...` means another mod holds that pointer or its page would not change.
  `region tabs fault ...: off for this run` means a fault in the mod's hook. The screen keeps its 7 tabs in both cases.
- `UE4SS.log`: `[RT] hooks on: ...` once a Lua load, or `[RT] STOP: <why>; the teleport screen keeps its 7 tabs until the
  mod reloads`.

## Notices

Each session event shows in the feed at the top left of the screen, in grey with the time, for 8 s (see
[Session chat](#session-chat)). `UE4SS.log` gets each one once as `[StellarCoop] link: notice=<n> <text>`. On the
title screen they show in the feed too, once the on-screen UI has loaded.

While the on-screen UI is not up (in the first seconds after a load or a map change, during your own photo mode, or
after an engine error), a notice shows instead as a line of text about 30 cm above your EVE, turned to the camera, for
4 s, one after another. At most 4 wait; when more arrive, the oldest is dropped. If the engine refuses that line too,
it stays off until the next Lua load (`Screen notices off: <why>; notices stay in UE4SS.log.`). That line uses the
engine's default font, which has the Latin-1 characters only. A notice whose words need other letters (Russian,
Polish, Turkish, Arabic, Thai, Chinese, Japanese, Korean) shows there in English, and any character outside Latin-1 in
a Steam name or a chat line shows as `?`.

| Event | Notice |
| --- | --- |
| Hosting a Public session | `Hosting a public session: other players can find it in Find a session.` |
| Hosting a Friends only session, or `coop host` while you host | `Invite a friend from the Online tab.` |
| Hosting an Invitation session | `Hosting. Your join code is <code>.` |
| Hosting a Private session | `Hosting a private session: nobody can join it.` |
| `coop host` or `coop invite` while you host a Private session | `Nobody can join a private session.` |
| Host asked with another Who can join while you host | `You already host a session: leave it first to host with another Who can join.` |
| A player tried to join your Private session | `A player tried to join your private session and was refused.` |
| Join code copied | `Join code <code> copied.`, `Could not copy the join code <code>.` or `No join code to copy.` |
| Could not host | `Could not host: Steam refused.` or `Could not host: Steam result <n>.` |
| Host asked as a guest | `You are in <host>'s game: leave it first.` |
| Joined | `Joined <host>'s game.`, with ` Waiting to be let in.` when the host is not your Steam friend or asks Steam friends too (`friends_ask=on`) |
| A wrong join code | `That is not a join code: check its 7 characters.` or `Could not join: that is not a StellarCoop game.` |
| A player who is not your Steam friend asks to join | `A player who is not your Steam friend is asking to join.` |
| A Steam friend asks to join while you host with `friends_ask=on` | `<name> is asking to join.` |
| A session list search (Find a session, `coop list`) refused or failed | `A search is already running.`, `Wait 5 s between two searches.`, `Leave this game first.`, `Could not search: Steam refused.` or `Could not search: Steam failed. Try again.` |
| Your answer | `<name> was let in.` (in the feed as the game's `<name> has joined the game.`), `<name> was not let in.`, `<name> was not let in: no answer within 60 s.` or `<name> was removed and blocked.` |
| Your [block list](playing-with-a-friend.md#block-list) | `A player on your block list tried to join and was refused.`, `<name> is on your block list and was removed.` (a match lobby that came to you), `Left the match: a player on your block list is in it. Searching again.` (quick match), `Player blocked.`, `Player unblocked.`, `That player is not on your block list.`, `Block list emptied.`, `Could not save the block list: it holds until the game closes.` or `Could not read the whole block list: changes to it are not saved until the game restarts.` |
| Could not join | `Could not join: <reason>` for each answer Steam documents (listed in [Troubleshooting](troubleshooting.md#my-friend-cannot-join)), or `Could not join: Steam response <n>.` for any other |
| A friend joined, left, came back | `<name> joined.`, `<name> left.`, `<name> is back.` In the feed, the first two show in the game's own words: `<name> has joined the game.` and `<name> has left the game.` |
| Connection lost | `<name>: connection lost.` |
| Version mismatch | `Version mismatch: that game runs protocol ..., build ...; yours runs ...` (on joining) or `Version mismatch with <name>: ...` |
| Refused link | `<name> refused the link: <reason>` |
| Invite held | `Invite held: joining once your save has loaded.` |
| Rejoin | `Lost <host>'s game: rejoining.`, then `Rejoined <host>'s game.` |
| Session ended | `Session ended: <host> left.`, `Session ended: <host>'s game is gone.` or `Session ended: could not rejoin <host>'s game.` |
| Too many players | `Left: the lobby has more than 4 players.`, or `... 8 players.` in a match lobby |
| You are a guest out of the pair in a session of more than 2 players, once a session | `Shared enemies, the shared world and story together run between <host> and <pair> only. Your game keeps its own.`, or with no pair `Shared enemies, the shared world and story together are off for you in <host>'s session. Your game keeps its own.` ([More than 2 players](playing-with-a-friend.md#more-than-2-players)) |
| You become the pair after the pair before you left | `Shared enemies, the shared world and story together now run between <host> and you.` |
| A gift in a session of more than 2 players | `Gifts need a session of 2 players.` |
| A guest's photo mode in a session of more than 2 players you host | `<name> is taking photos (no pause with more than 2 players).` |
| Your photo mode as a guest in a session of more than 2 players, once a session | `<host>'s game does not pause for photos with more than 2 players.` |
| A Night Operation level picked at Roxanne's in a session of more than 2 players | `Night Operation does not run in a session of more than 2 players.` |
| Leaving | `Left the session.`, `Not in a session.` or `Held invite dropped.` |
| `coop match search` or `create` with a mode this version does not have | `No such mode: <mode>. Modes: <modes>.` |
| `coop match search` or `create` while you are in a lobby | `Leave this game first.` |
| Steam refused the match search | `Could not search: Steam refused.` |
| Quick match found no open lobby of that mode | `No <mode> match found (SBO protocol <n>, build <n>): hosting one.` |
| Hosting a public match lobby | `Hosting a <mode> match: waiting for players.` |
| Hosting a private match lobby | `Hosting a private <mode> match. Your join code is <code>.` |
| Joining a match lobby whose mode this version does not have | `Could not join: unknown match mode <mode>.` |
| The host started a round without you (your link to the host was not ready when the countdown ended); you stay in the lobby | `A round started without you.` |
| The match lobby has a new host (a round in play ends) | `<name> hosts the match now.` |
| The match host was silent for 10 s during a round | `Round ended: the host stopped answering.` |
| Your game is no longer in the match lobby's member list | `Left the match: lost the lobby.` |
| The match lobby's owner cleared or changed its mode while you were in it | `Left the match: the lobby changed its mode.` |
| In the SBO lobby, you joined a match lobby on a hall lobby map you do not have, or on another build of the hall lobby pak | `Left the match: its lobby map is missing or a different version here.` |
| `coop mute`, `coop unmute` | `Muted <name>.` or `Unmuted <name>.` |
| A player on another protocol or game build joins a lobby you host (a match lobby or an online session) | `<name> runs another version and was refused.` |
| A player in your match lobby stays over a channel's rate limit for 5 s; you keep the lobby | `<name> sent too many messages and was refused.` |
| Steam refused relay only 3 times, 1 s apart (needed in a match and with a player who is not your Steam friend) | `<name> was refused: Steam would not set relay only.` (co-op host), `Left <host>'s game: Steam would not set relay only.` (co-op guest, with the host), `No link with <name>: Steam would not set relay only.` (co-op guest, with another guest) or `Left the match: Steam would not set relay only.` |
| The match host stays over a channel's rate limit for 5 s; you leave | `Left the match: <name> sent too many messages.` |
| Friend on another map | `<name> is in <map>, you are in <map>.` |
| [Following the host](playing-with-a-friend.md#following-the-host) (guest) | `<host> is in <map>. Press F7 to travel to them.`, `Following <host> in 5 s. Press F7 to stay.`, `Travelling to <host>.`, `<host> is not on solid ground. Try again in a moment.`, `No camp you have found is near <host>.`, `You cannot travel now. Try again in a moment.` or `The travel did not start. UE4SS.log says why.` |
| Your friend down | `<name> is down. Stand next to them for 3 s to revive them.`, then `You revived <name>.` when they get up next to you |
| You down, with your friend alive on your map | `<name> can revive you: wait, or respawn at a camp.`, then `Revived by <name>.` ([revive](playing-with-a-friend.md#revive-by-your-friend-experimental)) |
| You down, with your follow target alive on your map | `<name> is alive. Press F7 to go back to them.` or, with `follow_host=always`, `Going back to <name> in 5 s. Press F7 to stay.` ([Back to a friend after a death](playing-with-a-friend.md#back-to-a-friend-after-a-death)) |
| A member's camp rest in your area, with `shared_world=on` | `<name> rested at a camp. The enemies of this area are back.`, `<name> rested at a camp. This area did not reset in your game: you were busy for a minute.` or, after more than 3 resets in 30 s, `Other players' camp rests no longer reset your area until the game restarts. UE4SS.log says why.` ([Camp rests in a shared area](playing-with-a-friend.md#camp-rests-in-a-shared-area)) |
| A camp rest in a shared area (guest), with `shared_world=off` | `Enemies are back: the area reset in <host>'s game.` or `Shared area: only <host>'s camp rest brings its enemies back.` |
| A member in a [solo area](playing-with-a-friend.md#solo-areas) | `<name> is in <place>. Online play waits until they are back.`, then `<name> is back.` |
| The host's cutscene (guest) | `<host> is watching a cutscene. Your game waits until it ends.` |
| Ghost failed 3 times on one table | `Ghost failed 3 times: the reason is in UE4SS.log.` |
| Your friend's photo mode pauses you | `<name> is taking photos: game paused. Esc > Photo Mode to join in.`, then `Game resumed.` or `Paused for <n> min: game resumed.` (`photo_freeze_max`) |
| Your friend's photo mode, no pause | `<name> is taking photos.` (your `photo_sync=notice`), `<name> is taking photos (their photo sync gives notices only).` or `<name> is taking a selfie.` |
| Your photo mode | Once a session, `<name>'s game does not pause for photos.` (shown when you leave photo mode) |
| The photo pause failed | `Photo sync can no longer pause this game: notices only until the game restarts.` |
| Co-op saves switched on | `Co-op saves on: you play co-op copies of your saves. Your own saves are not changed.` |
| Co-op saves not switched on (`auto_coop_save=always`, or the title screen left while the copies were made) | `Co-op saves off for this load: <why>. You play your own saves.` |
| Co-op copies on with a manual co-op slot N, once a load | `Co-op now plays StellarBladeCoop0N.sav. With the game closed, you can move StellarCoopSlot.txt out of the save folder, and StellarBladeSave0N.sav unless you played it after that copy was made.` |
| Another game version (a game update), on the title screen with `auto_coop_save=ask` or `always`, once a load | `Co-op saves are off: StellarCoop does not support this version of the game. You play your own saves until StellarCoop is updated.` |
| Another player's New Game+ cycle or difficulty differs from yours (the guest: the host's; the host: each member's), once and again on a change | `<name> is on New Game+ <n> (<difficulty>); you are on your first playthrough (<difficulty>). Enemies with another max HP stay unshared.`; see [The Steam link](../online/steam-link-internals.md#the-cycle-line) |
| Your friend's installed DLCs differ from yours, once a session | `<name> has DLCs you don't have: <DLCs>. You have DLCs <name> doesn't have: <DLCs>.`, either part alone when the other list is empty; see [The Steam link](../online/steam-link-internals.md#the-dlc-and-dlcs-lines) |
| Your friend's `.pak` mods differ from yours, once a session | `<name> uses mods you don't have: <mods>. ...`, `<name> uses other versions of mods you have: <mods>. ...` or `<name> loads other .pak mods than you (<n> there, <n> here). ...`; see [Shared enemies](../fight/enemies.md#shared-enemies-experimental) |
| Shared enemies started, stopped, or waiting for something | See [Shared enemies](../fight/enemies.md#shared-enemies-experimental) |
| Same place moving enemies, or stopped | See [Same place](../fight/enemies.md#same-place-experimental) |
| Shared quests on, off or waiting for a co-op save, and quest steps that wait or that were made apart | See [Shared quests](playing-with-a-friend.md#shared-quests-experimental) |
| Shared world on with your friend, or stopped after an error | `Shared world on with <name>.` or `Shared world stopped until the game restarts. coop-link.log says why.` ([shared world](../world/objects.md)) |
| Story together on with your friend, or stopped after an error | `Story together on with <name>.` or `Story together stopped until the game restarts. coop-link.log says why.` ([story together](../story/together.md)) |
| Night Operation: a partner's run starting, a partner who cannot join, the points a run gave | See [online/modes/nightop.md](../online/modes/nightop.md#the-co-op-run) and [the reward shop](../online/modes/nightop-shop.md) |
| Score attack: a round you sit out, a round that ends with no ranking, your run's start, waves, end and place with the UI off | See [Score attack](../online/modes/scoreattack.md#what-you-see) |
| Fishing tournament: a start, a tournament you sit out, one that ends with no ranking, a reloaded game; with the UI off GO, your place and points, your end, the first three and your place | See [Fishing tournament](../online/modes/fishing.md#what-you-see) |
| Doro races in matches: a round you sit out, a room with no track, a round that ends with no ranking, your place and best time with the UI off | See [Races in a match](../online/modes/race.md#a-round) |
| Photo hunt: a start and the Camera's notice, a round you sit out, each target taken, a photo's words once your selfie mode closes, the photo checks stopping, one that ends with no ranking, a reloaded game; with the UI off GO, your end, the first three and your place | See [Photo hunt](../online/modes/photohunt.md#what-you-see) |
