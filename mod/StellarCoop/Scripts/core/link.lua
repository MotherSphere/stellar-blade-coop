-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Lua side of the files shared with the native part. Lua writes whole files beside and renames them, so the native
-- part never reads one half-written: coop-request.txt (a console request), coop-session.txt (a token per Lua load),
-- coop-components.txt (EVE's capture), coop-display.txt (the ghost built for the remote table), coop-puppet.txt (the
-- ghost's object path, for the next load) and coop-state.txt (a save loaded, the send rate). The native part writes
-- coop-remote.txt (the table the ghost is built from) the same way. Each line of the native coop-status.txt that
-- changed is returned once, for the log; peer lines change with every ping, the shared fight's counts (its fight= line)
-- every second and her vitals (mate=) and our life state (life=) up to 10 times a second, so they stay in coop status,
-- out of the log. The chat has two files of its own that live a moment only (coop-say.txt and coop-chat.txt, see
-- say()), and the race one more (coop-race.txt, see race()); her race lines come in coop-chat.txt, and her gift lines
-- (coop gift, cutmenus/mailbox.lua, whose own lines go as gift requests). The same read gives
-- the session's mode, the friend and the notices for the screen, each from the start of its own line: a Steam name is
-- never at the start of one.
-- While we host, the read also gives our join code and the joiners who wait for our answer, in the order the native
-- part asks about them (online/session/join.lua asks the host about the first). It keeps who waited in this lobby (the
-- menu's Remove row); as a joiner, the seconds left of the host's answer (wait()); the session list's rows (list());
-- in an online session, its host and pair (host()) and each member's vitals (vitals()). Lua tells the native part the
-- host's place and rules for the list's rows with where() and rules(), each sent only when it changed.
-- coop-settings.txt's shared_enemies, fight_chars, guest_kills, enemy_hp_scale, enemy_balance_scale, kill_credit,
-- same_place, aggro, same_spawns, enemy_extra, spawn_filter, bosses, boss_hp_scale, boss_finish, hit_reactions and
-- stagger_resist (Phase 11, phases 3 and 8, experimental) are fight/enemies/commands.lua's coop fight (main.lua's loop
-- asks it on or off);
-- its photo_sync, photo_freeze_max, photo_ghost and photo_name_tag the synced photo mode's (main.lua, and the native
-- part through coop-state.txt), photo_pause main.lua's own; its auto_coop_save the co-op saves'
-- (online/saves/saves.lua), which also read saves() here; its shared_quests and quest_deny story/quests/commands.lua's
-- coop quests (Phase 12, experimental); main.lua's loop, which asks it on or off, reads quests() and quest_notes()
-- here; its shared_world world/objects/commands.lua's coop world (main.lua's loop asks it on or off and reads world()
-- here); its shared_story story/together/commands.lua's coop scenes (main.lua's loop asks it on or off and reads
-- story() here); its revive and cutscene_wait online/group/group.lua's (the friend's revive, the wait during the host's
-- cutscene); its follow_host and follow_key online/group/travel.lua's and main.lua's (the guest's travel to the
-- host), which reads camps() and spots() here; its collide online/partner/puppet.lua's (the solid partner); its
-- drift_keys the Doro races' driving (online/modes/race/drive.lua); its mod_names the native part's (through
-- coop-state.txt: names=0 keeps the names of our .pak mods from the friend); its shortcut_load
-- online/saves/commands.lua's (coop shortcut load, a test tool with no menu row); its pvp_spike
-- fight/enemies/commands.lua's (coop pvp, the PvP test, a test tool with no menu row; main.lua's reload ends it when
-- off); its sbo_lobby online/lobby/sbo.lua's (the SBO lobby in Xion, on by default, no menu row), which also reads
-- sbo() here; its bike, bike_pose and bike_key vehicles/bike/ride.lua's and main.lua's (the bike); its gun_mode,
-- gun_key and gun_ test lines fight/gunmode/mode.lua's (gun mode, which checks the test lines itself); its spectate
-- fight/enemies/wiring.lua's (it asks the native part spectate on or off). The co-op menu
-- (ui/kit/menu.lua) changes the file, one line at a time (D-UI4).
local K=require('core.keybind')
local SF=require('core.settings_file')
local T=require('ui.text')
local clean=require('core.line').clean
local Link={}
-- coop-settings.txt is the user's (N5): written with these defaults when absent, changed by the co-op menu one line at a
-- time (write_settings) and once for the old default send rate (Link.migrate_rate), never shipped (an update would
-- replace it). F-key codes do not depend on the keyboard layout, and Stellar Blade binds none of them.
Link.DEFAULT=[[
# StellarCoop settings, read when the mod loads (game start, or Ctrl+R). The SBO menu (its Online tab opens on menu_key)
# changes them too, one line at a time, and keeps the file as it was as coop-settings.old.txt. Delete this file to get
# the defaults back.
# Keys: F1 to F12 except F10, optionally with Shift+, Ctrl+ or Alt+ in front (for example Shift+F7). menu_key opens the
# SBO menu on its Online tab, whose first row hosts; host_key hosts at once, or none. follow_key travels to the host
# (follow_host below), or none. race_key drops a checkpoint while you record a race track (coop race record). bike_key
# gets EVE on the bike or off it (bike below), or none. gun_key brings the rifle out or puts it away (gun_mode below),
# or none. emote_key, held, opens the emote wheel; releasing it plays the emote you point at; or none. closet_key, held,
# opens the function wheel (gun mode, the bike, SBO Xion, the last camp); releasing it runs the one you point at.
# Pressed while the SBO menu is open, menu_key or closet_key closes it; or none.
menu_key=F5
host_key=none
status_key=F6
leave_key=F8
follow_key=F7
race_key=F9
bike_key=F3
gun_key=F4
emote_key=F2
closet_key=F1
# The emote wheel on a controller: dpad_left (D-pad Left held 0.3 s opens it, its release plays) or off.
emote_pad=dpad_left
# The keys you hold to drift in a Doro race: Unreal key names separated by spaces (at most 4), or none. Steering hard
# at speed drifts too, with no key. The defaults are R2 on a pad (it still picks up items in reach, as outside a race)
# and B on the keyboard, which Stellar Blade leaves free.
drift_keys=Gamepad_RightTrigger B
# The bike: on or off, on by default. On, the mod keeps Stellar Blade's own bike loaded. bike_key, the function wheel's
# Bike or the console command coop bike puts EVE on it or takes her off, on any save. The bike stays where she gets off:
# its place is kept for each save, in the mod folder. Off gets her off the bike, removes her parked bike from every
# world (its place stays), hides the other players' parked bikes and frees the bike's files. bike_pose, a test of two
# ways to show EVE's riding pose, read at each mount: rig (a hidden copy of her plays the pose, her body follows it) or
# hold (the pose plays on EVE herself, kept above the game's own animations). rig by default.
bike=on
bike_pose=rig
# Gun mode: on or off, on by default. On, gun_key or a tap of D-pad Right gives EVE the NIKKE rifle on any save, or
# puts it away. Off, gun mode does nothing. Both are read when the mod loads.
gun_mode=on
# Who can join a session you host: public (any player of your version, from Find a session), friends (your Steam
# friends, from their friends list or the Friends tab of Find a session), invitation (the friends you invite or anyone
# you give your join code to; the co-op menu shows and copies it) or closed (nobody; Private in the co-op menu). A
# player who is not your Steam friend waits until you accept or deny them. friends_ask, with public or invitation: off
# (your Steam friends join at once) or on (they wait for your answer too). max_players: 2 to 4, the players a session
# you host holds, you included. Only you and your first guest share enemies, the world and the story.
who_can_join=public
friends_ask=off
max_players=4
# Co-op saves, the co-op copies of your saves (StellarBladeCoop00.sav to 04.sav): ask (a question on the title
# screen), always (the copies at every title, no question) or off (no copies; the manual co-op slot that
# StellarCoopSlot.txt names is then the only co-op save).
auto_coop_save=ask
# Your friend's Steam name above her ghost: on or off.
name_tag=on
# Poses sent to your friend a second: 10 to 60.
send_rate=60
# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in solo; it sends
# nothing), dyes (hair colours and material variants), effects (her attack and skill effects), drone (her drone),
# sounds (her steps, voice, swings and hits) and faces (her eyes, face and shape keys). Each one but cloth also stops
# sending yours when off.
# For example: dyes=off
# Shared enemies, experimental: on or off. On, the enemies you and your friend both fight share one HP bar and one
# death, while both of you play a co-op save. fight_chars: auto (every common enemy, and with bosses=on the bosses
# and Alpha Naytibas) or the enemy character ids to share instead, separated by spaces (coop fight probe logs them),
# for example fight_chars=15011001.
shared_enemies=on
fight_chars=auto
# guest_kills: when you are the guest, at_once (an enemy your hit kills dies at once on your screen) or confirmed (it
# stays at 1 HP until the host's game agrees, about one ping later, so it never dies on your screen alone).
guest_kills=at_once
# Two-player scaling, the host's values for both games (the guest's are not used): enemy_hp_scale multiplies a shared
# enemy's maximum HP, enemy_balance_scale its balance gauge, each from 1.0 (no change) to 4.0; enemy_damage_scale
# the damage it deals, 1.0 to 2.0. kill_credit is yours:
# a shared enemy dies in your game, with its rewards, drops and achievements, only if you took part in its fight.
# together: you hit it, it targeted you, or you stood within 30 m when it died. fought: you hit it or it targeted you.
enemy_hp_scale=1.35
enemy_balance_scale=1.15
enemy_damage_scale=1.10
kill_credit=together
# Same place, experimental, the host's for both games: on or off. As guest, yours decides nothing at a start; the
# co-op menu's row can still stop it on your screen, and start it again, while shared enemies wait or run. On, each
# shared enemy stands in the same place on both screens. aggro, the host's too: game (an enemy fights whoever hit it
# last, or else the nearer player) or host (enemies fight the host only).
same_place=on
aggro=game
# Same spawns, experimental, the host's for both games: on or off. On, while both players stand within 100 m of each
# other in one zone, the guest's game adds the common enemies the host's game has there and removes those it lacks.
# Bosses, quest and event enemies, and the enemies a save records, stay as they are.
same_spawns=on
# Extra enemies, experimental, the host's for both games, used only with same_spawns=on: enemy_extra adds 0 to 3 more
# of each common enemy where both players stand within 100 m of each other in one zone, in both games. Each one stands
# 2 to 4 m from its enemy and goes once both players are more than 120 m from it, or when shared enemies stop. Bosses,
# Alpha Naytibas, Elites, quest and event enemies, and the enemies a save records get none.
enemy_extra=0
# Spawn filter, experimental, yours, used when you are the guest and the host has same_spawns=on: on or off, on by
# default, not tested in game yet. On, the mod changes one pointer in the game's memory on your PC. An enemy your
# game removed because the host's game no longer has it, or a shared enemy you fought that died in both games, then
# stays away when your zone resets after your death or your camp rest, instead of appearing for a moment before it is
# removed.
spawn_filter=on
# Shared bosses, experimental, the host's for both games: on or off. On, a boss or an Alpha Naytiba that both games
# hold shares one HP bar and one death, as a common enemy does. With same_place=on, aggro decides whom it fights.
# boss_hp_scale, the host's too, multiplies a shared boss's maximum HP in place of enemy_hp_scale, from 1.0 (no change)
# to 4.0.
bosses=on
boss_hp_scale=2.0
# boss_finish, the host's: first (the first finisher press on any screen counts) or host (the host's press only).
boss_finish=first
# Shared flinches and stagger resistance, experimental, the host's for every game: on or off, on by default, not
# tested in game yet. hit_reactions: a light hit that makes a shared enemy flinch on one screen makes it flinch on the
# other screens too. stagger_resist: after a shared enemy reacts to hits from two or more players, light hits stop
# making it flinch for a short time. That time grows by 1.5 s for each extra player, 6 s at most.
hit_reactions=on
stagger_resist=on
# Shared quests, experimental: on or off, on by default. On, while you and your friend both play a co-op save, a
# quest step the host makes while you stand in the same zone, with that quest at the same point in your game, is made
# in your game too (Epic, Sub and Request quests). A step made without you is never given to you. As the guest, a
# step you make first in the host's zone, with that quest where his stands, is made in his game too (not a kill, item
# or warp step). A kill step waits for your own kill. A step that stands for an item waits for your own pickup. A
# Request waits until you hand it in at your own request board. quest_deny, the host's: quests never shared, by name
# or number, separated by spaces or commas (for example quest_deny=Quest_Epic_14_1).
shared_quests=on
quest_deny=
# Shared world, experimental: on or off, on by default, not tested in game yet. On, while you and your friend both
# play a co-op save and both have it on, a door, lever, switch, crane, lift or shortcut that one of you works through
# the game changes in the other's game too, at once or, for most of them, when that zone next loads. Chests, supply
# boxes, collectibles and anything that gives an item stay each player's own, and the doors the main story opens move
# with quest steps only. A camp rest also brings the enemies of its area back in each other player's game there.
# Off, your changes and rests are not sent and other players' are not made in your game.
shared_world=on
# Story together, experimental: on or off, on by default, not tested in game yet. On, while you and your friend both
# play a co-op save and both have it on, a story scene the host plays (a cutscene or a talk) plays in the guest's game
# too, with the host's choices, QTE results and skips. A story trip the host starts, such as Lily's warp, takes the
# guest along. A scene the guest's game cannot play keeps the cutscene wait. Off, the host's scenes are not sent and
# none plays in your game.
shared_story=on
# Revive, experimental: on or off, on by default. Yours, for your own EVE: on, while you are on the death screen and
# your friend stands within 2 m of your EVE for 3 s, your game revives you where you fell, with full health and your
# recovery items refilled as at a camp. It needs the shared enemies running (shared_enemies=on, on a co-op save), and
# never happens during a boss fight on your side. In a co-op Night Operation run, on also turns your death into a 30 s
# down: your friend revives you by holding the interact key next to your EVE, or you type coop nightop revive.
revive=on
# Spectate, yours: on or off. Down in a shared boss fight, you watch a friend until the boss falls or changes phase.
spectate=on
# Synced photo mode: while your friend is in photo mode, your game pauses. both: pause and be paused (both PCs need
# both), notice: a notice only, off: nothing. photo_freeze_max: the longest pause in seconds, 30 to 3600, or 0 for no
# limit. photo_ghost: your friend's ghost in your own photos; photo_name_tag: its name tag in them. photo_pause,
# experimental: full (photo mode stops your whole game, as without the mod) or scenery (the game's own experimental
# method: enemies, combat and shared enemies stay stopped while animations, cloth and effects go on moving), from your
# next photo mode.
photo_sync=both
photo_freeze_max=600
photo_ghost=on
photo_name_tag=on
photo_pause=full
# Cutscene wait: on or off. Yours, as the guest: on, your game pauses while a cutscene plays in the host's game and you
# are both on one map, with the same pause as photo sync and for at most photo_freeze_max.
cutscene_wait=on
# Follow the host, as the guest, on a co-op save: ask, always or off. When the host is on another map, or more than
# 150 m from you on yours, ask shows a notice once. follow_key then takes you to where the host last stood on solid
# ground: at once on his map, from another map through the game's own fast travel to the camp nearest him first (one
# of the camps you have found). always starts that travel by itself 5 s later unless you press follow_key; off does
# neither. On the death screen, with revive=on and a friend alive on your map, follow_key takes you back to that
# friend (always: by itself after 5 s). With follow_key=none, only the console command coop travel host travels.
follow_host=ask
# Solid partner, experimental: on or off, on by default. Yours: on, your EVE cannot walk through your friend's ghost
# while she walks, runs or falls. The ghost lets her through while it overlaps her, while your feet are 60 cm or more
# apart in height, after 2 s of contact (until you are 50 cm apart) and while your friend is down. A dodge into it
# stops at it. Enemies, NPCs and the camera pass through it.
collide=on
# The co-op menu: ui_scale 75 to 150 (%), ui_sounds on or off, ui_language game (the game's language) or english.
ui_scale=100
ui_sounds=on
ui_language=game
# The session chat (Enter opens it during a session or in the PvP lobby): on or off. Off hides your friend's lines
# and sends none.
chat=on
# Mod names: on or off. On, your friend's game gets the names of the .pak mods your game loads (beyond the base game's,
# under SB/Content/Paks), so each of you is told which mods the other uses and you lack. Off sends only how many there
# are and one hash of them, and the parts of your outfit from a mod's own folder reach your friend's ghost of you as
# the base suit or not at all.
mod_names=on
# Your friend on screen, each on or off: partner_bar her name, HP and shield over her head; partner_arrow an arrow at
# the screen's edge toward her when she is out of view; partner_card her card at the top left; card_details the ping
# and her map on it. While partner_bar shows her name, the name tag above her ghost hides.
partner_bar=on
partner_arrow=on
partner_card=on
card_details=on
# status_overlay, a strip above her card: off, compact (the status line and the ping) or detailed (and what is shared).
status_overlay=compact
# Day and night: on or off, on by default. On, the sky follows one clock shared by every player: one real hour is one
# game day, with the night from about :52 to :12 past each hour (UTC). Off gives each map Stellar Blade's own light in
# solo only: in an online session, a match or the realm the cycle stays on.
daynight=on
# Night darkness: 0 (light nights) to 100 (dark nights), 50 by default.
daynight_dark=50
# Weather: on or off, on by default. On, each region has its own weather from the same clock, the same for every
# player. Off keeps the sky clear in solo only: in an online session, a match or the realm the weather stays on.
weather=on
# Shortcut saves, a test tool: on or off, on by default. On, coop shortcut load <map> <1-4> writes one of the game's
# cut developer saves as your co-op slot 5 (StellarBladeCoop04.sav, backed up first), without its achievement list.
# A Steam achievement it still unlocks cannot be taken back: use it only on a Steam account whose achievements do not
# matter (docs/usage.md, Cut Load Shortcut saves).
shortcut_load=on
# PvP test, a test tool: on or off, on by default. On, coop pvp on starts it while you and your friend both play a
# co-op save with shared_enemies=off. A stand-in enemy follows your friend's ghost in your game, and your hits on it
# take HP from your friend's EVE in their game, down to 1 HP.
pvp_spike=on
# SBO lobby: on or off, on by default. On, the recruiter's Join saves the co-op game and opens the PvP lobby in Xion,
# and each co-op save is copied before the game rewrites it (the 10 newest kept per slot).
sbo_lobby=on
# Online tab: on or off, on by default. On, the pause menu gets an Online tab after Settings. RB on Settings (E on
# the keyboard) or a click on the tab opens the Online page inside the pause menu.
pause_tab=on
# Popups during online play: on or off, on by default. On, the game's tutorial popups and record popups are off while
# you play online with at least one other player. Your own values come back when you leave. The game's settings file
# keeps them the whole time. Turn one on in the game's Settings during online play and it stays on.
hide_popups=on
# Score attack: on or off, on by default. On, you play each round of a score attack match in the SBO lobby. Off, you
# sit out its rounds.
scoreattack=on
# Fishing tournament: on or off, on by default. On, you fish in each tournament the host of your online session starts
# with coop fish start. Off, you sit out its tournaments. As the host you cannot start one.
fishing=on
# Doro races in matches: on or off, on by default. On, you race each round of a Doro race match in the SBO lobby.
# Off, you sit out its rounds. Doro races in an online session do not read it.
race_match=on
# Photo hunt: on or off, on by default. On, you photograph the targets of each photo hunt the host of your
# online session starts with coop photohunt start. Off, you sit out its rounds. As the host you cannot start one.
photohunt=on
]]
-- The looks are comments only in the file above: an old file and a new one both follow the code's default here. A file
-- written before shared_enemies and fight_chars existed lacks them: on and auto, as here; one written before the photo
-- settings, or the menu's, lacks those: the defaults here. One written before menu_key: see parse_settings.
local DEFAULTS={menu_key='F5',host_key='none',status_key='F6',leave_key='F8',race_key='F9',bike_key='F3',bike='on',
    bike_pose='rig',
    drift_keys='Gamepad_RightTrigger B',name_tag='on',
    send_rate='60',cloth='on',dyes='on',effects='on',drone='on',sounds='on',faces='on',shared_enemies='on',
    fight_chars='auto',guest_kills='at_once',
    enemy_hp_scale='1.35',enemy_balance_scale='1.15',enemy_damage_scale='1.10',kill_credit='together',same_place='on',aggro='game',
    same_spawns='on',enemy_extra='0',spawn_filter='on',bosses='on',boss_hp_scale='2.0',hit_reactions='on',
    stagger_resist='on',boss_finish='first',spectate='on',
    photo_sync='both',photo_freeze_max='600',photo_ghost='on',photo_name_tag='on',photo_pause='full',ui_scale='100',
    ui_sounds='on',ui_language='game',chat='on',partner_bar='on',partner_arrow='on',partner_card='on',card_details='on',
    status_overlay='compact',who_can_join='public',friends_ask='off',max_players='4',auto_coop_save='ask',
    shared_quests='on',
    quest_deny='',revive='on',cutscene_wait='on',follow_host='ask',follow_key='F7',collide='on',mod_names='on',shortcut_load='on',
    pvp_spike='on',sbo_lobby='on',shared_world='on',shared_story='on',daynight='on',daynight_dark='50',weather='on',
    pause_tab='on',hide_popups='on',
    gun_mode='on',gun_key='F4',scoreattack='on',fishing='on',race_match='on',emote_key='F2',emote_pad='dpad_left',
    photohunt='on',closet_key='F1'}
-- Gun mode's test lines (fight/gunmode/config.lua): no template line, no menu row. Kept as written, empty when absent;
-- gun mode checks them and logs what it refuses.
local GUN_TESTS={gun_aim_key=true,gun_zoom=true,gun_upper=true,gun_fire=true,gun_probe=true,gun_trace=true,
    gun_facts=true,gun_g0=true,gun_bs=true,gun_carry_ovr=true,gun_carry_spare=true,gun_carry_idle=true,
    gun_fire_key=true,gun_airtrace=true,gun_g1=true,gun_g1_tag=true,gun_spread=true}
for name in pairs(GUN_TESTS) do DEFAULTS[name]='' end
-- On or off.
local SWITCHES={name_tag=true,shared_enemies=true,same_place=true,same_spawns=true,spawn_filter=true,bosses=true,
    hit_reactions=true,stagger_resist=true,
    photo_ghost=true,photo_name_tag=true,ui_sounds=true,chat=true,partner_bar=true,partner_arrow=true,partner_card=true,
    card_details=true,shared_quests=true,revive=true,cutscene_wait=true,collide=true,mod_names=true,shortcut_load=true,
    pvp_spike=true,sbo_lobby=true,shared_world=true,shared_story=true,friends_ask=true,bike=true,daynight=true,weather=true,
    pause_tab=true,hide_popups=true,gun_mode=true,scoreattack=true,fishing=true,race_match=true,
    photohunt=true,spectate=true}
-- What the ghost shows (online/partner/puppet.lua), each on or off.
local LOOKS={cloth=true,dyes=true,effects=true,drone=true,sounds=true,faces=true}
local KEYS={'menu_key','host_key','status_key','leave_key','follow_key','race_key','bike_key','gun_key','emote_key',
    'closet_key'}
local CHOICES={photo_sync={'both','notice','off'},ui_language={'game','english'},guest_kills={'at_once','confirmed'},
    kill_credit={'together','fought'},who_can_join={'public','friends','invitation','closed'},
    auto_coop_save={'ask','always','off'},aggro={'game','host'},photo_pause={'full','scenery'},
    follow_host={'ask','always','off'},status_overlay={'off','compact','detailed'},boss_finish={'first','host'},
    bike_pose={'rig','hold'},emote_pad={'dpad_left','off'}}
-- The session list's rules word (the rules request, the sbo_rules lobby key the native part writes): a letter for each
-- session rule on in the host's settings, in this order: e shared enemies, b shared bosses (with shared enemies only),
-- w shared world, s shared story, q shared quests, r revive; then the boss HP scale in whole percent. ebwqr200: all
-- of them on but the story, a boss's HP doubled. Any SBO client can write the key, so read_rules takes that shape only
-- (each letter once at most, in that order, a scale of 100 to 400) and gives nil for anything else.
local RULES={{'e','shared_enemies'},{'b','bosses'},{'w','shared_world'},{'s','shared_story'},{'q','shared_quests'},
    {'r','revive'}}
function Link.rules(s)
    local word=''
    for _,r in ipairs(RULES) do
        if s[r[2]]==true and (r[1]~='b' or s.shared_enemies==true) then word=word..r[1] end
    end
    return word..math.floor((tonumber(s.boss_hp_scale) or 1)*100+0.5)
end
-- {shared_enemies=true, ... (the rules on), boss_hp_scale=2.0}, or nil.
function Link.read_rules(word)
    local letters,pct=tostring(word):match('^(%l*)(%d%d%d)$')
    pct=tonumber(pct)
    if not pct or pct<100 or pct>400 then return nil end
    local rules,at={boss_hp_scale=pct/100},1
    for _,r in ipairs(RULES) do
        if letters:sub(at,at)==r[1] then rules[r[2]],at=true,at+1 end
    end
    if at<=#letters then return nil end
    return rules
end
-- The mate= line's thirteen numbers, in the native part's order (link/protocol.h's vital); zone: her zone's type.
-- A fourteenth, her SP run's party id, follows while she is in one: party, 0 without it.
local VITALS={'hp','max_hp','shield','max_shield','blocks','beta','max_beta','burst','max_burst','tachy','max_tachy',
    'life','zone'}
local MATE='^mate='..('(%d+) '):rep(12)..'(%d+) ?(%d*)$'
local VIT='^vit=(%d+) '..('(%d+) '):rep(12)..'(%d+) ?(%d*)$' -- A member's: her SteamID, then the same numbers.
local function vitals_of(v,from)
    local out={}
    for i,key in ipairs(VITALS) do out[key]=tonumber(v[from+i]) end
    out.party=tonumber(v[from+#VITALS+1]) or 0
    return out
end
-- Whether a zone type (ZoneTable's, as the vitals and zone() carry it) is a solo area: 2 TrainningRoom, 3 SpiritRoom,
-- 4 TestZone, 5 BossChallenge, 6 Nikke (link/protocol.h's solo_zone). Anything else, nil included, is not.
function Link.solo(type) return math.type(type)=='integer' and type>=2 and type<=6 end
-- A setting's value from its text, or nil and why it is refused. A key is core/keybind.lua's ({key='F7', mod='SHIFT' or
-- nil, name='Shift+F7'}; host_key none: no key); fight_chars a list of whole numbers (the native part takes at most 16,
-- each from 1 to 2^32-1), empty for auto (every Monster, the native part's rule), which an empty value means too (a
-- file written before auto); a choice (CHOICES: photo_sync, ui_language, guest_kills, kill_credit, who_can_join,
-- auto_coop_save, aggro, photo_pause, follow_host, status_overlay, boss_finish, bike_pose) one of its words;
-- photo_freeze_max a whole number of seconds; ui_scale one of percent; daynight_dark a whole number from 0 to 100; max_players a whole number from 2 to 4; the
-- scales a number from 1 to 4, digits with a decimal point or none
-- (fight/enemies/commands.lua sends them in whole percents); quest_deny its text, letters, digits, '_', spaces and
-- commas only, at most 200 bytes (the native part's request limit; it names the entries that are no shared quest);
-- drift_keys a list of Unreal key names (online/modes/race/drive.lua reads them with IsInputKeyDown), at most 4, empty
-- for none; a gun mode test line (GUN_TESTS) its text.
local function setting(name,text)
    if name=='drift_keys' then
        local keys,why={},'use none, or at most 4 Unreal key names separated by spaces, such as Gamepad_RightTrigger B'
        if text:lower()=='none' then return keys end
        for word in text:gmatch('%S+') do
            if #keys==4 or #word>40 or not word:find('^%a[%w_]*$') then return nil,why end
            keys[#keys+1]=word
        end
        if not keys[1] then return nil,why end
        return keys
    elseif name=='fight_chars' then
        local ids={}
        if text:lower()=='auto' then return ids end
        for word in text:gmatch('%S+') do
            local id=word:match('^%d+$') and tonumber(word)
            if not id or id<1 or id>4294967295 or #ids==16 then
                return nil,'use auto, or at most 16 character ids, whole numbers separated by spaces'
            end
            ids[#ids+1]=id
        end
        return ids
    elseif CHOICES[name] then
        local list=CHOICES[name]
        text=text:lower()
        -- who_can_join's words up to 0.11: code (the join code) and private (invited only), both invitation now. The
        -- file keeps them as written.
        if name=='who_can_join' and (text=='code' or text=='private') then return 'invitation' end
        for _,v in ipairs(list) do if text==v then return v end end
        return nil,'use '..table.concat(list,', ',1,#list-1)..' or '..list[#list]
    elseif name=='photo_freeze_max' then
        local seconds=text:match('^%d+$') and tonumber(text)
        if seconds and (seconds==0 or seconds>=30 and seconds<=3600) then return math.tointeger(seconds) end
        return nil,'use 0 (no limit) or 30 to 3600 seconds'
    elseif SWITCHES[name] or LOOKS[name] then
        text=text:lower()
        if text=='on' or text=='off' then return text=='on' end
        return nil,'use on or off'
    elseif name=='send_rate' then
        local rate=text:match('^%d+$') and tonumber(text)
        if rate and rate>=10 and rate<=60 then return rate end
        return nil,'use 10 to 60'
    elseif name=='enemy_hp_scale' or name=='enemy_balance_scale' or name=='boss_hp_scale' then
        local x=text:match('^%d+%.?%d*$') and tonumber(text)
        if x and x>=1 and x<=4 then return x end
        return nil,'use 1.0 to 4.0'
    elseif name=='enemy_damage_scale' then
        local x=text:match('^%d+%.?%d*$') and tonumber(text)
        if x and x>=1 and x<=2 then return x end
        return nil,'use 1.0 to 2.0'
    elseif name=='max_players' then
        local n=text:match('^%d$') and tonumber(text)
        if n and n>=2 and n<=4 then return n end
        return nil,'use 2 to 4'
    elseif name=='enemy_extra' then
        local n=text:match('^%d$') and tonumber(text)
        if n and n<=3 then return n end
        return nil,'use 0 to 3'
    elseif name=='quest_deny' then
        if #text<=200 and text:match('^[%w_, ]*$') then return text end
        return nil,'use quest names or numbers separated by spaces or commas, at most 200 characters'
    elseif name=='daynight_dark' then
        local dark=text:match('^%d+$') and tonumber(text)
        if dark and dark<=100 then return math.tointeger(dark) end
        return nil,'use 0 to 100'
    elseif name=='ui_scale' then
        local pct=text:match('^%d+$') and tonumber(text)
        if pct and pct>=75 and pct<=150 then return pct end
        return nil,'use 75 to 150'
    elseif GUN_TESTS[name] then
        return text
    end
    return K.parse(name,text)
end
-- send_rate=20 was the default up to 30 poses a second. A file from then (no RATE_NOTE, the comment Link.DEFAULT now
-- has) that still says 20: its text with send_rate=60 and RATE_NOTE (in place of the old comment, else at the end), so
-- it is changed once and a 20 picked later stays. nil for any other file, and nil, why when the line cannot be set.
-- ponytail: an old file that kept another rate and gets 20 from the menu later is still changed at the next load; the
-- menu's write (ui/kit/model.lua) could add RATE_NOTE too if that ever matters.
local RATE_NOTE='# Poses sent to your friend a second: 10 to 60.'
local OLD_RATE_NOTE='# Poses sent to your friend a second: 10 to 30.'
function Link.migrate_rate(text)
    local rate=SF.get(text,'send_rate',function(value) return setting('send_rate',value)~=nil end)
    if tonumber(rate)~=20 or text:find(RATE_NOTE,1,true) then return nil end
    local new,why=SF.set(text,'send_rate','60')
    if not new then return nil,why end
    local at,stop=new:find(OLD_RATE_NOTE,1,true)
    if at then return new:sub(1,at-1)..RATE_NOTE..new:sub(stop+1) end
    local nl=new:find('\r\n',1,true) and '\r\n' or '\n'
    return new..((new=='' or new:sub(-1)=='\n') and '' or nl)..RATE_NOTE..nl
end
-- Development builds before 0.4.0-beta.1 wrote same_place, same_spawns and bosses as off, with "off until it has been
-- tested in game" in the same spawns comment. A file with that comment: its text with each of the three that says off
-- set to on and the comment's first sentence as Link.DEFAULT has it, so it is changed once and an off picked later
-- stays. nil for any other file, and nil, why when a line cannot be set.
local OLD_ON_NOTE="# Same spawns, experimental, the host's for both games: on or off, off until it has been tested in game."
local ON_NOTE="# Same spawns, experimental, the host's for both games: on or off."
function Link.migrate_on(text)
    local at,stop=text:find(OLD_ON_NOTE,1,true)
    if not at then return nil end
    local new=text:sub(1,at-1)..ON_NOTE..text:sub(stop+1)
    for _,key in ipairs({'same_place','same_spawns','bosses'}) do
        if (SF.get(new,key) or ''):lower()=='off' then
            local set,why=SF.set(new,key,'on')
            if not set then return nil,why end
            new=set
        end
    end
    return new
end
-- 0.4.0-beta.1 wrote kill_credit=all, under a comment that names all: the other player's kill killed your copy too,
-- wherever you stood. all is gone. A file with that comment: its text with the comment as Link.DEFAULT has it and an
-- all set to together, so it is changed once (fought stays). nil for any other file, where a hand-written all is
-- refused when read, and nil, why when the line cannot be set.
local OLD_CREDIT_NOTE={'(no change) to 4.0. kill_credit: all (every',
    '# shared enemy that dies gives you the kill rewards in your game) or fought (only those your EVE hit).'}
local CREDIT_NOTE={'(no change) to 4.0. kill_credit is yours:',
    '# a shared enemy dies in your game, with its rewards, drops and achievements, only if you took part in its fight.',
    '# together: you hit it, it targeted you, or you stood within 30 m when it died. fought: you hit it or it targeted you.'}
function Link.migrate_credit(text)
    local nl=text:find('\r\n',1,true) and '\r\n' or '\n'
    local at,stop=text:find(table.concat(OLD_CREDIT_NOTE,nl),1,true)
    if not at then return nil end
    local new=text:sub(1,at-1)..table.concat(CREDIT_NOTE,nl)..text:sub(stop+1)
    if (SF.get(new,'kill_credit') or ''):lower()~='all' then return new end
    return SF.set(new,'kill_credit','together')
end
-- 0.5.0-beta.1 to 0.9.0 wrote spawn_filter, photo_name_tag, shared_quests, revive, collide and status_overlay as off,
-- 0.7.0-beta.1 and later shortcut_load too, and the PvP test builds pvp_spike. Each has a comment that says off, but
-- photo_name_tag and status_overlay: the shared quests comment, which the same builds wrote, stands for them. Their
-- ghost comment said dyes and effects are off unless set. 0.11's ghost comment lacks drone, sounds and faces. A file
-- with one of those comments: its text with each as Link.DEFAULT has it and the settings it stands for that say off
-- set to their default, so it is changed once and an off picked later stays, then true when no setting changed (only
-- comments). nil for any other file, and nil, why when a line cannot be set.
local OLD_OFF_NOTES={
    {"same_spawns=on: on or off, off\n# until it has been tested in game.",
        "same_spawns=on: on or off, on by\n# default, not tested in game yet.",{'spawn_filter'}},
    {'# Shared quests, experimental: on or off, off by default.',
        '# Shared quests, experimental: on or off, on by default.',{'shared_quests','photo_name_tag','status_overlay'}},
    {'# Revive, experimental: on or off, off by default.','# Revive, experimental: on or off, on by default.',
        {'revive'}},
    {'# Solid partner, experimental: on or off, off by default.',
        '# Solid partner, experimental: on or off, on by default.',{'collide'}},
    {'# Shortcut saves, a test tool: on or off, off by default.',
        '# Shortcut saves, a test tool: on or off, on by default.',{'shortcut_load'}},
    {'# PvP test, a test tool: on or off, off by default.','# PvP test, a test tool: on or off, on by default.',
        {'pvp_spike'}},
    {"# What the ghost shows, each on or off: cloth (her ponytail swings as in solo; on unless set here, and it "
        .."sends\n# nothing), dyes (hair colours and material variants) and effects (her attack and skill effects), "
        .."both off unless set\n# here. dyes and effects off also stop sending yours.\n# For example: dyes=on",
    "# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in solo; it sends\n"
        .."# nothing), dyes (hair colours and material variants) and effects (her attack and skill effects). dyes and "
        .."effects off\n# also stop sending yours.\n# For example: dyes=off",{}},
    {"# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in solo; it sends\n"
        .."# nothing), dyes (hair colours and material variants) and effects (her attack and skill effects). dyes and "
        .."effects off\n# also stop sending yours.\n# For example: dyes=off",
    "# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in solo; it sends\n"
        .."# nothing), dyes (hair colours and material variants), effects (her attack and skill effects), drone (her "
        .."drone),\n# sounds (her steps, voice, swings and hits) and faces (her eyes, face and shape keys). Each one "
        .."but cloth also stops\n# sending yours when off.\n# For example: dyes=off",{}}}
function Link.migrate_off(text)
    local nl=text:find('\r\n',1,true) and '\r\n' or '\n'
    local new,keys=text,{}
    for _,note in ipairs(OLD_OFF_NOTES) do
        local at,stop=new:find((note[1]:gsub('\n',nl)),1,true)
        if at then
            new=new:sub(1,at-1)..(note[2]:gsub('\n',nl))..new:sub(stop+1)
            for _,key in ipairs(note[3]) do keys[#keys+1]=key end
        end
    end
    if new==text then return nil end
    local comments=true
    for _,key in ipairs(keys) do
        if (SF.get(new,key) or ''):lower()=='off' then
            local set,why=SF.set(new,key,DEFAULTS[key])
            if not set then return nil,why end
            new,comments=set,false
        end
    end
    return new,comments
end
-- The settings from the file's text, and the log lines for what was refused: a bad value keeps its default.
function Link.parse_settings(text)
    local settings,notes,n={},{},0
    for name,value in pairs(DEFAULTS) do settings[name]=setting(name,value) end
    text=text:gsub('^\239\187\191','') -- Notepad's "UTF-8 with BOM".
    local named={} -- The settings a line names, taken or not.
    for line in ((text:gsub('\r',''))..'\n'):gmatch('([^\n]*)\n') do
        n=n+1
        if not line:find('^%s*$') and not line:find('^%s*#') then
            local name,value=line:match('^%s*([%w_]+)%s*=%s*(.-)%s*$')
            local key=name and name:lower()
            if key then named[key]=true end
            if not DEFAULTS[key] then
                notes[#notes+1]=string.format("settings: line %d: unknown setting '%s', ignored",n,name or line:match('^%s*(.-)%s*$'))
            else
                local parsed,why=setting(key,value)
                if why then
                    notes[#notes+1]=string.format("settings: line %d: '%s' is not allowed for %s (%s); %s stays %s",
                        n,value,key,why,key,DEFAULTS[key]~='' and DEFAULTS[key] or 'empty')
                else
                    settings[key]=parsed
                end
            end
        end
    end
    -- A file with no menu_key line (every file written before the menu, D-UI2): the menu opens on host_key's key and
    -- Host is its first row, so host_key goes off. The user's Shift+F5 file keeps Shift+F5.
    if not named.menu_key then
        if settings.host_key.key then settings.menu_key=settings.host_key end
        settings.host_key=setting('host_key','none')
    end
    -- A file written before follow_key that gives its F7 to another action keeps it there: follow_key reads none.
    if not named.follow_key then
        for _,name in ipairs(KEYS) do
            if name~='follow_key' and settings[name].name==settings.follow_key.name then
                settings.follow_key=setting('follow_key','none')
                break
            end
        end
    end
    -- A file from before race_key whose own keys hold F9: race_key has none there (coop race cp still drops a
    -- checkpoint), so the rule below never puts back the keys the player chose. The same for bike_key and F3 (coop bike
    -- still gets her on the bike), for gun_key and F4 (coop gun and D-pad Right still bring the rifle out) and for
    -- emote_key and F2 (coop emote and the pad still play the emotes) and for closet_key and F1 (coop closet menu
    -- still opens the closet menu).
    for _,new in ipairs({'race_key','bike_key','gun_key','emote_key','closet_key'}) do
        if not named[new] then
            for _,name in ipairs(KEYS) do
                if name~=new and settings[name].name==settings[new].name then
                    notes[#notes+1]='settings: '..settings[name].name..' is '..name..': '..new..' has no key'
                    settings[new]=setting(new,'none')
                    break
                end
            end
        end
    end
    -- Two actions on one key would both run on each press: all the keys go back to the defaults.
    local keys={}
    for _,name in ipairs(KEYS) do keys[name]=settings[name] end
    for _,name in ipairs(KEYS) do
        if K.clash(keys,name,settings[name]) then
            notes[#notes+1]='settings: '..settings[name].name..' is set for two actions: default keys used'
            for _,key in ipairs(KEYS) do settings[key]=setting(key,DEFAULTS[key]) end
            break
        end
    end
    return settings,notes
end
Link.files={
    -- nil, then io.open's message and errno, when the file cannot be opened (errno 2: there is none). limit: at most
    -- that many bytes (the whole file without it); offset: from that byte (the start without it).
    read=function(path,limit,offset)
        local f,e,code=io.open(path,'rb')
        if not f then return nil,e,code end
        if offset and not f:seek('set',offset) then f:close(); return '' end
        local text=f:read(limit or 'a') or ''; f:close(); return text
    end,
    -- A full disk fails at the write or only at the close's flush: either one is a failed write.
    write=function(path,text)
        local f=io.open(path,'wb'); if not f then return false end
        local wrote=f:write(text); local closed=f:close()
        return wrote~=nil and closed==true
    end,
    -- Onto the end of the file (made when there is none), for files the native part reads from an offset.
    append=function(path,text)
        local f=io.open(path,'ab'); if not f then return false end
        local wrote=f:write(text); local closed=f:close()
        return wrote~=nil and closed==true
    end,
    remove=os.remove,
    rename=os.rename,
}
-- A join code as typed (the code box, coop join <code>): either case, the dash or a space after the third character or
-- nothing there, spaces around. Returned as the native part takes it, 'XXX-XXXX' in capitals with I and L read as 1
-- and O as 0 (link/protocol.h's code_lobby does the same), so the request line UE4SS.log keeps is masked
-- (core/mask.lua knows only the code's own characters); nil for anything else. Its letters and its check digit are the
-- native part's to judge (code_lobby), which answers a wrong one on screen.
local ALNUM=('[0-9A-Za-z]'):rep(3)
function Link.join_code(text)
    if type(text)~='string' or #text>32 then return nil end
    local a,b=text:match('^[ \t]*('..ALNUM..')[- ]?('..ALNUM..'[0-9A-Za-z])[ \t]*$')
    return a and ((a..'-'..b):upper():gsub('[IL]','1'):gsub('O','0')) or nil
end
-- How many other players a status text's session holds: its members past the handshake with us (member= lines with
-- linked 1), or the host's count when more (players=, us included: on a guest, the members the host let in whose link
-- with us is not made yet count too). More than 1 is a session of more than 2 players, where Doro races and Night
-- Operation end or are refused, on the pair as soon as on the host.
function Link.crowd(text)
    local n=0
    for _ in ('\n'..(text or '')):gmatch('\nmember=%d+ %d 1 ') do n=n+1 end
    return math.max(n,(tonumber(('\n'..(text or '')):match('\nplayers=(%d+)')) or 0)-1)
end
function Link.new(folder,fs)
    fs=fs or Link.files
    local function path(name) return folder..'\\'..name end
    local status_path=path('coop-status.txt')
    -- coop-status.txt reads refused in a row while the last one worked. Under Proton a read can meet the native part's
    -- rename of the next status and fail: each failed read is tried again at once. Up to MISSED refusals in a row (an
    -- error other than ENOENT, 2) keep the last state (ghost, session, bike); past that, or with the file gone, all is
    -- reset.
    local missed,MISSED,read_once,said_refused=0,8,false,nil
    local seen,remote,engine={},{},'' -- engine: the pose path's line as of the last changes() (remote(k)).
    -- As of the last changes(); dead: the worker stopped for good (a fault or another Steamworks build); held: an
    -- invite waits for a save; rejoin: the tries started to get back into a lost game; shown: the last notice number
    -- handed out; fight: the shared fight's line; pilot: same-place enemies' line; photo: the photo line's {mine=,
    -- peer=,frozen=}; mate: her vitals; life: our life state and HP (life()); ping: the RTT in ms of the member the
    -- status line names (ping());
    -- loopback: coop loopback runs; rejoined: a rejoin got her lobby back and waits for the handshake (kept across
    -- changes() until she is linked or we are no longer a guest); saves: the co-op saves' state (saves()); paks: her
    -- .pak mods against ours (paks()); mods: her mod containers against ours by name (mods()); dlcs: her installed
    -- DLCs against ours (dlcs()); cns: our CNS packs (cns()); quests: the shared quests' line; noted: their notes
    -- listed; noted_shown: the last note number handed out; sbo: the SBO lobby's line (sbo()); cycle, cycles: our
    -- New Game+ count and difficulty and each member's (cycles()).
    local mode,friend,listed,dead,held,rejoin,shown,fight,photo,pilot=nil,nil,nil,false,nil,nil,nil,nil,nil,nil
    local mate,life,ping,loopback,rejoined,saves,paks,mods,cns=nil,nil,nil,false,false,{},nil,nil,nil
    local dlcs,cycle,cycles=nil,nil,{}
    local quests,noted,noted_shown,sbo,world,story=nil,nil,nil,nil,nil,nil
    local shared_version=0 -- The status's shared= line's version (shared_assets()); kept across changes().
    local camps_asked,camps_answer=nil,nil -- The follow's camps lines (camps()).
    local spot_asked,spot_answer=nil,nil -- The travel's spot lines (spots()).
    local match,round=nil,nil -- The match line and our last round's line (match(), round()).
    local uidev,my_name,owner=nil,nil,nil -- uidev(), me(), owner(): SB's input device, our name, the lobby's owner.
    local room,hall=nil,nil -- room(), hall(): the match lobby's map and lobby pak version words.
    local hour=nil -- hour(): a private match's pinned minute of the game day.
    -- list(): the session list's list= line and its session= rows; wait(): a joiner's wait= line; pals(): the friend
    -- picker's pal= rows after their pals= line (ui/kit/friend_picker.lua).
    local search,found,wait,pals=nil,{},nil,nil
    -- As of the last changes() too: lobby, the link line's; code, our join code while we host with one; refused, the
    -- players refused in this lobby; pending, the joiners waiting for our answer in the status's order ({id=, name=}
    -- each); members, the lobby members' SteamIDs (peer lines); roster, the member lines (members()); session, the
    -- online session's host and pair ({id=, pair=}, host()); vits, each member's vitals by SteamID (vitals()).
    -- strangers: each joiner seen waiting in the lobby strangers_in names (SteamID to her last name), none a Steam
    -- friend.
    -- ponytail: Lua memory only: a Lua reload forgets them, and the Remove row with them (coop remove still works); a
    -- flag on her peer line from the native part would outlive the reload.
    local lobby,code,refused,pending,members,strangers,strangers_in=nil,nil,nil,{},{},{},nil
    local roster,session,vits={},nil,{}
    local players=nil -- The status's players= line: the host's count of its session's players (crowd()).
    local bikes={} -- bikes(): each member's bike_of= payload by her SteamID, as of the last changes().
    local self={}
    local function put(name,text,keep)
        local final=path(name)
        local temp=final..'.tmp'
        if not fs.write(temp,text) then return false,'cannot write '..temp end
        if not keep then fs.remove(final) end -- An untaken file: the newest wins (rename never replaces on Windows).
        local ok,why=fs.rename(temp,final)
        if not ok then return false,'cannot write '..name..': '..tostring(why),true end -- true: written beside it.
        return true
    end
    -- The native part takes one coop-request.txt a pass, and a write before it took the last one replaced it: two
    -- requests in one Lua tick (coop fight on and saves coop at a game start) lost the first. So a request waits here,
    -- in order, while one is on disk, and changes() writes the next once the native part took it. While the native
    -- part reads the last one, Lua cannot read it either: the rename fails and the request waits the same way. The
    -- file on disk is never removed, since it may be a request the native part has not read yet.
    -- ponytail: 8 at most, the newest kept, for a native part that never takes them (a fault, another build).
    local queue={}
    -- The status text changes() read, served by status() until settle() (main.lua, at the end of its 250 ms pass and
    -- at the top of each frame) or the next request(). nil: status() reads the file.
    local pass=nil
    local function send()
        if queue[1] and not fs.read(path('coop-request.txt')) and put('coop-request.txt',queue[1]..'\n',true) then
            table.remove(queue,1)
        end
    end
    function self.request(line)
        pass=nil -- Whatever reads next may look for its answer.
        if not queue[1] and not fs.read(path('coop-request.txt')) then
            local ok,why,beside=put('coop-request.txt',line..'\n',true)
            if ok then return true,'asked the native part: '..line end
            if not beside then return false,why end
        end
        if #queue>=8 then table.remove(queue,1) end
        queue[#queue+1]=line
        return true,'asked the native part: '..line
    end
    function self.session(token) return put('coop-session.txt',token..'\n') end
    -- Night Operation's night line (online/modes/nightop/run.lua): coop-night.txt, which the native part takes at every
    -- pass and sends to the partner. An untaken one is replaced: the newest state wins.
    function self.night(line) return put('coop-night.txt',line..'\n') end
    -- Her parked bike's line (vehicles/bike/ride.lua: park ... or none): coop-parked.txt, which the native part takes
    -- at every pass and sends to every member. An untaken one is replaced: the newest state wins.
    function self.bike(payload) return put('coop-parked.txt',payload..'\n') end
    -- coop-state.txt: whether a save is loaded (held invites wait for one) or else the title screen is shown
    -- (world=title: the only time the native part changes the co-op saves), the poses sent a second, and the synced
    -- photo mode's: ours ('0', '1' or 's'; 'c' while the host's cutscene plays, online/group/group.lua's), photo_sync
    -- and photo_freeze_max; then cut=1 while the guest asks for the pause during the host's cutscene (cut), and names=0
    -- with mod_names=off (names false: the native part then sends no pak line), sounds=0 with the sounds look off
    -- (sounds false: the native part then records and plays no sound) and collide=0 when no enemy is to be pushed out
    -- of a ghost (collide false: the solid partner off, or an SBO session). Written when its text changes, and
    -- remembered only once written, so a failed write is tried again; returns the line it wrote.
    local state=nil
    function self.state(world,rate,photo_now,sync,max,title,cut,names,sounds,collide)
        local line=string.format('world=%s rate=%d photo=%s sync=%s max=%d%s%s%s%s',
            world and '1' or title and 'title' or '0',rate,photo_now,sync,max,cut and ' cut=1' or '',
            names==false and ' names=0' or '',sounds==false and ' sounds=0' or '',collide==false and ' collide=0' or '')
        if line==state or not put('coop-state.txt',line..'\n') then return nil end
        state=line
        return line
    end
    local function put_or_remove(name,text)
        if text then return put(name,text) end
        fs.remove(path(name))
        return true
    end
    -- EVE's capture, or nil when it is withdrawn.
    function self.components(text) return put_or_remove('coop-components.txt',text) end
    -- The ghost built for the remote table, or nil when there is none.
    function self.display(text) return put_or_remove('coop-display.txt',text) end
    function self.remote_table() return fs.read(path('coop-remote.txt')) end
    -- A ghost's asset names (game/events.h's SBA lines as 'name <k> <kind> <asset> <a> <b>[ <params>]' in
    -- coop-names.txt, which the native part appends to after a head line 'book <n>', new at each reset of the slot):
    -- the whole lines past byte from, the offset past them and the file's head (nil for none); '' and from while no
    -- whole line came; false when the file is gone, shorter than from or has another head than head, the one the
    -- read at 0 gave (its slot was reset: read it again from 0); nil with no file at 0. The byte before from must
    -- still be the newline the last read ended on.
    local function head_of(text) return text and text:match('^(book %d+)\r?\n') end
    local function names(name,from,head)
        local text=fs.read(path(name),nil,from>0 and from-1 or nil)
        if not text then
            if from>0 then return false end
            return nil
        end
        local now=head_of(from>0 and fs.read(path(name),32) or text)
        if from>0 then
            if text:sub(1,1)~='\n' or now~=head then return false end
            text=text:sub(2)
        end
        local whole=text:match('^.*\n') or ''
        return whole,from+#whole,now
    end
    -- Our loaded objects for a ghost's names ('loaded <k> 0x<object> 0x<class> 0x<a|0> 0x<b|0>'), one line appended
    -- to coop-loaded.txt, which the native part reads from its last offset; nil removes the file.
    local function loaded(name,line)
        if line==nil then fs.remove(path(name)); return true end
        return fs.append(path(name),line..'\n')
    end
    function self.names(from,head) return names('coop-names.txt',from,head) end
    function self.loaded(line) return loaded('coop-loaded.txt',line) end
    -- Her drone as the native part found it ("drone 0x<actor>" in coop-drone.txt): the address text, or nil.
    function self.drone()
        local text=fs.read(path('coop-drone.txt'))
        return text and text:match('^drone (0x%x+)\r?\n?$') or nil
    end
    function self.status()
        if pass then return pass end
        return fs.read(status_path)
    end
    function self.settle() pass=nil end
    -- A whole file of ours beside coop-settings.txt (a race track, coop-track-<name>.txt): its text or nil, and
    -- written through a temporary file (true, or false and why).
    function self.read_file(name) return fs.read(path(name)) end
    function self.write_file(name,text) return put(name,text) end
    -- A small file of ours written in place, with no temporary file: one write (online/partner/sentinel.lua's marker,
    -- paid at each call it covers).
    function self.write_now(name,text) return fs.write(path(name),text) end
    -- An object path kept across Lua loads, so a reload can sweep what an earlier one left: the ghost's in
    -- coop-puppet.txt unless named (the UI root's: coop-ui.txt).
    function self.store(name)
        name=name or 'coop-puppet.txt'
        return {
            save=function(object_path) return put(name,object_path..'\n') end,
            -- Its first line; nil and io.open's message and errno when the file cannot be opened (errno 2: none).
            load=function()
                local text,e,code=fs.read(path(name))
                if not text then return nil,e,code end
                return text:match('^[^\r\n]+')
            end,
            clear=function() fs.remove(path(name)) end,
        }
    end
    -- The remote table the native part holds, from its status ("remote=<generation> <count> <source>") as of the last
    -- changes(): its generation, how many times it wrote coop-remote.txt (a new count: read it again) and where it came
    -- from ('loopback', 'replay' or 'peer'); all nil when there is none. Ghost slot k from 1: its own table, from
    -- " remote<k>=<generation> <count>" (always a member's: 'peer').
    function self.remote(k)
        if (k or 0)==0 then return remote[1],remote[2],remote[3] end
        local generation,count=engine:match(' remote'..k..'=(%d+) (%d+)')
        if generation then return tonumber(generation),tonumber(count),'peer' end
    end
    -- Chat (UI-DESIGN 4.2, 5.2). A typed line goes into coop-say.txt, written only while the native part has taken the
    -- last one (else false, 'busy'), whole and never left as a temporary; false, 'cannot write' when it cannot be.
    -- No message here ever holds the text: callers log them.
    function self.say(text)
        local final=path('coop-say.txt')
        if fs.read(final) then return false,'busy' end
        local temp=final..'.tmp'
        if fs.write(temp,text..'\n') and fs.rename(temp,final) then return true end
        fs.remove(temp)
        return false,'cannot write'
    end
    -- Race lines (online/modes/race/model.lua's). The native part takes coop-race.txt at every pass and sends each
    -- line, in order; a write before it took the last file would replace it, so a cp and a fin sent close together lost
    -- the cp. So race() queues each line, and race_flush() writes every pending one into one new file once the last is
    -- gone: changes() calls it, and the race each frame. It never removes the last: one the native part holds open
    -- while it takes it cannot be read, so the rename fails while it is there and the lines wait for the next flush.
    -- ponytail: 512 lines at most, the oldest dropped, for a native part that never takes them (a fault, another
    -- build); glue/steam.cpp reads that many.
    local race_queue={}
    function self.race(line)
        if #race_queue>=512 then table.remove(race_queue,1) end
        race_queue[#race_queue+1]=line
    end
    function self.race_flush()
        if race_queue[1] and not fs.read(path('coop-race.txt'))
            and put('coop-race.txt',table.concat(race_queue,'\n')..'\n',true) then
            race_queue={}
        end
    end
    -- Score attack lines (online/modes/scoreattack/round.lua's): score() asks the native part to send one to every
    -- member of the match lobby (a score request, so it waits in the request queue above). Each member's comes in
    -- coop-chat.txt as "score <her SteamID> <text>". take_chat() keeps it here. take_score() hands them over, {from=,
    -- text=} each, oldest first.
    -- ponytail: 64 at most, the oldest dropped, for a pass that never takes them (the module off).
    local scores={}
    function self.score(text) return self.request('score '..text) end
    function self.take_score()
        local out=scores
        scores={}
        return out
    end
    -- Doro race lines of a match round (online/modes/race/match/round.lua's), the same way: dr() is a dr request, each
    -- member's comes as "dr <her SteamID> <text>" and take_dr() hands them over.
    -- shortcut: 64 at most, the oldest dropped, as the score lines.
    local drs={}
    function self.dr(text) return self.request('dr '..text) end
    function self.take_dr()
        local out=drs
        drs={}
        return out
    end
    -- Lines of the modes of online sessions (online/modes/fishing/round.lua's), keyed by the mode's word: mode_line()
    -- asks the native part to send one to every member of the online session (a mode request, so it waits in the
    -- request queue above). Each member's comes in coop-chat.txt as "mode <her SteamID> <word> <text>". take_chat()
    -- keeps it here under its word. take_mode(word) hands over that word's lines only, {from=, text=} each, oldest
    -- first. The name is not mode(), which says our role.
    -- ponytail: 64 at most a word, the oldest dropped, for a pass that never takes them (the module off).
    local modes={}
    function self.mode_line(word,text) return self.request('mode '..word..' '..text) end
    function self.take_mode(word)
        local out=modes[word] or {}
        modes[word]=nil
        return out
    end
    -- The native part's coop-chat.txt, taken and deleted at once: {text=,from=} for each member's line (from: her
    -- SteamID as digits; ours in the loopback), {fail=true} when one of ours could not go, {race=} for each of her race
    -- lines, {gift=} for each of her gift lines (or a gift of ours that could not go, as her refusal), {rest=,from=} for
    -- each member's camp rest (the zone's alias, her SteamID as digits), oldest first; a score line goes to
    -- take_score(), a dr line to take_dr(), a mode line to take_mode(); anything else is ignored.
    function self.take_chat()
        local name=path('coop-chat.txt')
        local text,lines=fs.read(name),{}
        if not text or not fs.remove(name) then return lines end -- Not deleted: taken next time, never shown twice.
        for line in text:gmatch('[^\n]+') do
            local from,said=line:match('^in (%d+) (.+)$')
            local raced,gifted=line:match('^race (.+)$'),line:match('^gift (.+)$')
            local rested,by=line:match('^rest ([%w_]+) (%d+)$')
            local scorer,scored=line:match('^score (%d+) (.+)$')
            local dr_from,dr_text=line:match('^dr (%d+) (.+)$')
            local moder,word,moded=line:match('^mode (%d+) (%l+) (.+)$')
            if scorer then
                if #scores>=64 then table.remove(scores,1) end
                scores[#scores+1]={from=scorer,text=scored}
            elseif dr_from then
                if #drs>=64 then table.remove(drs,1) end
                drs[#drs+1]={from=dr_from,text=dr_text}
            elseif moder then
                local list=modes[word] or {}
                modes[word]=list
                if #list>=64 then table.remove(list,1) end
                list[#list+1]={from=moder,text=moded}
            elseif said then lines[#lines+1]={text=said,from=from}
            elseif rested then lines[#lines+1]={rest=rested,from=by}
            elseif raced then lines[#lines+1]={race=raced}
            elseif gifted then lines[#lines+1]={gift=gifted}
            elseif line=='fail' then lines[#lines+1]={fail=true} end
        end
        return lines
    end
    function self.changes()
        send()
        self.race_flush()
        local text,why,errno=fs.read(status_path)
        if not text then text,why,errno=fs.read(status_path) end -- Once more at once, whatever the error.
        local now,new={},{}
        if not text and errno~=2 and read_once and missed<MISSED then
            missed=missed+1
            if said_refused==nil then -- Once a Lua load: the error a test needs to see.
                said_refused=tostring(why)
                new[1]='coop-status.txt read refused for a moment ('..said_refused..', code '..tostring(errno)
                    ..'): the last state stays'
            end
            return new
        end
        missed,read_once=0,text~=nil
        pass=text
        -- From the pose path's line only: a peer line before it carries a Steam name the other player chooses.
        engine=('\n'..(text or '')):match('\nengine=[^\r\n]*') or ''
        local generation,count,source=engine:match(' remote=(%d+) (%d+) (%a+)')
        remote={tonumber(generation),tonumber(count),source}
        mode,friend,listed,dead,held,rejoin,fight,photo,pilot=nil,nil,nil,false,nil,nil,nil,nil,nil
        mate,life,ping,loopback,saves,paks,mods,cns=nil,nil,nil,engine:find(' loopback=')~=nil,{},nil,nil,nil
        dlcs,cycle,cycles=nil,nil,{}
        quests,noted,sbo,world,story=nil,nil,nil,nil,nil
        camps_asked,camps_answer,match,round=nil,nil,nil,nil
        spot_asked,spot_answer=nil,nil
        uidev,my_name,owner,room,hall,hour=nil,nil,nil,nil,nil,nil
        local waited=wait~=nil
        search,found,wait,pals=nil,{},nil,nil
        -- The engine off on another game build (check_build's reasons): a game update, said at the title
        -- (online/saves/saves.lua).
        if engine:find(' reason=build stamp ',1,true) or engine:find(' reason=code bytes differ',1,true) then
            saves.build=true
        end
        lobby,code,refused,pending,members,roster,session,vits,bikes=nil,nil,nil,{},{},{},nil,{},{}
        players=nil
        if not text then return new end
        listed,noted={},{}
        for line in text:gmatch('[^\r\n]+') do
            -- The engine line's items= carries the ask's number, new at each read: gun mode reads its rounds once a
            -- second while the rifle is out. The line is logged when anything else in it changes, the count included.
            local key=line:find('^engine=') and line:gsub(' items=%d+ ',' items=# ',1) or line
            now[key]=true
            if not seen[key] and not line:find('^peer=') and not line:find('^member=') and not line:find('^fight=')
                and not line:find('^mate=') and not line:find('^vit=')
                and not line:find('^match=') -- Its countdown changes each second.
                and not (waited and line:find('^wait=')) -- Likewise: the first of a wait only.
                and not line:find('^life=')
                and not line:find('^pal=') -- Each online Steam friend's name: they would flood the log.
                and not line:find('^bike_of=') -- vehicles/bike/others.lua logs what it does with each.
                and not line:find('^night=') -- online/modes/nightop/run.lua logs each night line itself.
                -- Their spawns= moves with every enemy; fight/bosses/enemy.lua and core/enemy.lua log what they read.
                and not line:find('^lion=') and not line:find('^gardener=') and not line:find('^tendril=')
                and not line:find('^bolt=') and not line:find('^mxiii=')
                -- Its sent= and received= move with each position of a shared scene; the native log has its events.
                and not line:find('^story=')
                -- Its hour and sun move each second; the native log has each change of its state.
                and not line:find('^sky=')
                -- The weather's amount and bolt move each 250 ms; the native log has each change of its state.
                and not line:find('^wx=') and not line:find('^wxf=') then
                new[#new+1]=line
            end
            if line:find('^mate=') then
                local v={line:match(MATE)}
                if v[13] then mate=vitals_of(v,0) end
            end
            if line:find('^vit=') then
                local v={line:match(VIT)}
                if v[14] then vits[v[1]]=vitals_of(v,1) end
            end
            local host_id,pair_id,most=line:match('^host=(%d+) pair=(%d+) max=(%d+)$')
            if host_id then
                session={id=host_id,pair=pair_id~='0' and pair_id or nil,max=most~='0' and tonumber(most) or nil}
            end
            players=tonumber(line:match('^players=(%d+)$')) or players
            local own,hp=line:match('^life=(%d+) (%d+)$')
            if own then life={state=tonumber(own),hp=tonumber(hp)} end
            if not mode and line:find('^link=') then
                mode,held,rejoin=line:match('^link=(%a+)'),line:match(' held=(%d+)'),line:match(' rejoin=(%d)/3')
                lobby,owner=line:match(' lobby=(%d+)'),line:match(' owner=(%d+)')
                room,hall=line:match(' room=([%w_]+)'),line:match(' hall=([%w_]+)')
                hour=tonumber(line:match(' hour=(%d+)'))
            end
            uidev=tonumber(line:match('^uidev=(%d+)$')) or uidev
            local named=line:match('^me=(.*)$')
            if named then my_name=named~='' and named or nil end
            local ours,out=line:match('^code=([%w%-]+) refused=(%d+)$')
            if ours then code,refused=ours~='none' and ours or nil,tonumber(out) end
            local id,name=line:match('^pending=(%d+) (.*)$')
            if id then pending[#pending+1]={id=id,name=name} end
            local left,host_name=line:match('^wait=(%d+) (.*)$')
            if left then wait={left=tonumber(left),host=host_name} end
            local tab,listing,rows=line:match('^list=(%a+) (%a+) (%d+)$')
            if tab then search={tab=tab,state=listing,rows=tonumber(rows)} end
            local lobby_id,owner_id,players,ms,pal,zone,camp,rules,host=line:match(
                '^session=(%d+) (%d+) (%d+/%d+) ([%d%-]+) ([01]) (%S+) (%S+) (%S+) (.*)$')
            if lobby_id and search then -- Rows follow their list= line.
                local function word(w) return w~='-' and w or nil end
                found[#found+1]={lobby=lobby_id,owner=owner_id,players=players,ping=tonumber(ms),pal=pal=='1',
                    zone=word(zone),camp=word(camp),rules=word(rules),name=host}
            end
            if line:find('^pals=%d+$') then pals={} end
            local pal_id,state,pal_name=line:match('^pal=(%d+) (%d) (.*)$')
            if pal_id and pals then pals[#pals+1]={id=pal_id,state=tonumber(state),name=pal_name} end -- After pals=.
            id=line:match('^peer=(%d+) ')
            if id then members[#members+1]=id end
            local rider,parked=line:match('^bike_of=(%d+) (.+)$')
            if rider then bikes[rider]=parked end
            local slot,on,gone,muted,rtt
            id,slot,on,gone,muted,rtt,name=line:match('^member=(%d+) (%d) ([01]) ([01]) ([01]) (%-?%d+) (.*)$')
            if id then
                roster[#roster+1]={id=id,slot=tonumber(slot),linked=on=='1',lost=gone=='1',muted=muted=='1',
                    rtt=tonumber(rtt),name=name}
            end
            local state,game,count,limit,left=line:match('^match=(%a+) (%S+) ?(%d*) ?(%d*) ?(%d*)$')
            if state then
                match={state=state,mode=game,members=tonumber(count),limit=tonumber(limit),left=tonumber(left)}
            end
            local rn,rkind,rest=line:match('^round=(%d+) (%a+) (.*)$')
            if rkind=='start' then
                local played,map,seed,ids=rest:match('^(%S+) (%S+) (%d+) ?([%d,]*)$')
                if played then
                    round={n=tonumber(rn),kind=rkind,mode=played,map=map,seed=tonumber(seed),ids={}}
                    for each in ids:gmatch('%d+') do round.ids[#round.ids+1]=each end
                end
            elseif rkind=='end' then
                round={n=tonumber(rn),kind=rkind,why=rest}
            end
            dead=dead or line:find('^stopped=')~=nil or line:find('^missing=')~=nil
            if line:find('^fight=') then fight=line end
            if line:find('^pilot=') then pilot=line end
            if line:find('^quests=') then quests=line end
            if line:find('^world=') then world=line end
            if line:find('^story=') then story=line end
            local on,join,record,slot,arrivals,zone,loader,copy,last,verb,result=line:match('^sbo=(%a+) join=(%d+) '
                ..'record=(%a+) slot=(%S+) arrivals=(%d+) zone=(%d+:%d+) loader=(%-?%d+) copy=(%S+) last=(%d+) '
                ..'(%S+) (%S+)$')
            if on then
                sbo={state=on,join=tonumber(join),record=record,slot=tonumber(slot),arrivals=tonumber(arrivals),
                    zone=zone,loader=tonumber(loader),copy=copy~='-' and copy or nil,
                    last={n=tonumber(last),verb=verb~='-' and verb or nil,result=result~='-' and result or nil}}
            end
            camps_asked=tonumber(line:match('^camps%?=(%d+)$')) or camps_asked
            camps_answer=line:match('^camps=(%d+ %S.*)$') or camps_answer
            spot_asked=tonumber(line:match('^spot%?=(%d+)$')) or spot_asked
            spot_answer=line:match('^spot=(%d+ %S.*)$') or spot_answer
            local qn,kind,id,alias,zone,from=line:match('^quest_note=(%d+) ([%a_]+) (%d+) ([%w_]+) ([%w_%-]+) (%d+)$')
            if not qn then qn,kind,id,alias,zone=line:match('^quest_note=(%d+) ([%a_]+) (%d+) ([%w_]+) ([%w_%-]+)$') end
            if qn then
                noted[#noted+1]={n=tonumber(qn),kind=kind,id=id,alias=alias,zone=zone~='-' and zone or nil,from=from}
            end
            local same,ours_n,hers_n=line:match('^paks=(%a+) (%d+) (%d+)$')
            if same then paks={same=same=='same',ours=tonumber(ours_n),hers=tonumber(hers_n)} end
            local kind,count,list=line:match('^mods_(%a+)=(%d+) ?([^ ]*)$')
            if kind=='missing' or kind=='other' or kind=='extra' then
                mods=mods or {}
                local names={}
                for name in list:gmatch('[^,]+') do names[#names+1]=name end
                mods[kind]={n=tonumber(count),names=names}
            end
            local differ,ours_d,hers_d=line:match('^dlcs=(%a+) (%d+) (%d+)$')
            if differ=='same' or differ=='differ' then
                dlcs={same=differ=='same',ours=tonumber(ours_d),hers=tonumber(hers_d),missing={},extra={}}
            end
            local side,dlc_name=line:match('^dlc_(%a+)=%d+ (.+)$')
            if dlcs and (side=='missing' or side=='extra') then table.insert(dlcs[side],dlc_name) end
            local cn,cd=line:match('^mycycle=(%d+) (%d+)$')
            cn,cd=tonumber(cn),tonumber(cd)
            if cn and cn<=99 and cd<=2 then cycle={count=cn,difficulty=cd} end
            local cid,mn,md,cname=line:match('^cycle=(%d+) (%d+) (%d+) (.+)$')
            mn,md=tonumber(mn),tonumber(md)
            if cid and mn<=99 and md<=2 then cycles[#cycles+1]={id=cid,count=mn,difficulty=md,name=cname} end
            local version_of=line:match('^shared=(%d+) %d+$')
            if version_of then shared_version=tonumber(version_of) end
            local packs,outfits=line:match('^cns=(%d+) (%d+)$')
            if packs then cns=string.format('CNS detected (%s packs, %s outfits)',packs,outfits) end
            local mine,peer,frozen=line:match('^photo=(%S) peer_photo=(%S) frozen=([01]) ')
            if mine then photo={mine=mine,peer=peer,frozen=frozen=='1'} end
            local linked,lost,name=line:match('^friend=([01]) ([01]) (.*)$')
            if name then friend={name,linked=='1',lost=='1'} end
            local n,notice=line:match('^notice=(%d+) (.*)$')
            if n then listed[#listed+1]={tonumber(n),notice} end
            local verdict,names=line:match('^slot=(%a+) .* saves=(%S+)$')
            if verdict then saves.slot,saves.saves,saves.marker=verdict,names,line:match(' marker=(%d) ') end
            saves.convert=saves.convert or line:match('^convert=(.+)$')
            if line:find('^mod=') then saves.steamid=line:match(' steamid=(%d+) ') end
        end
        -- The member summary() names: the slot-0 one, else on the host the first one past the handshake. Her ping
        -- once she is past it.
        local named=nil
        for _,m in ipairs(roster) do if m.slot==0 then named=m; break end end
        if mode=='host' and not (named and named.linked) then
            named=nil
            for _,m in ipairs(roster) do if m.linked then named=m; break end end
        end
        ping=named and named.linked and named.rtt>=0 and named.rtt or nil
        if held then saves.held=true end -- The question at the title says an invite waits (online/saves/saves.lua).
        -- Back in her lobby, the native part drops rejoin= before the handshake: the rejoin holds until she is linked.
        if rejoin then rejoined=true elseif mode~='guest' or (friend and friend[2]) then rejoined=false end
        if lobby and lobby~=strangers_in then strangers,strangers_in={},lobby end
        for _,p in ipairs(pending) do strangers[p.id]=p.name end
        seen=now
        return new
    end
    -- 'none', 'host' or 'guest'; nil before Steam is ready.
    function self.mode() return mode end
    -- Her vitals for the partner card ({hp=, max_hp=, shield=, max_shield=, blocks=, beta=, max_beta=, burst=,
    -- max_burst=, tachy=, max_tachy=, life=, zone= her zone's type}, whole units; your own during coop loopback), or
    -- nil: none for 3 s.
    function self.mate() return mate end
    -- Our life state (1 Spawn, 6 Spawning; 3-5 dying or dead) and HP from our last vitals read ({state=, hp=}), or nil:
    -- no session, or no read for 3 s.
    function self.life() return life end
    -- The photo line ({mine=, peer=, frozen=}: ours, hers, our pause held), or nil without one.
    function self.photo() return photo end
    -- Whether coop loopback runs, as of the last changes(): with no friend linked, our race lines come back as hers.
    function self.loopback() return loopback end
    -- The round trip in ms of the member the status line names (the slot-0 one, else on the host the first one past
    -- the handshake), or nil before she is past it or before the first pong.
    function self.ping() return ping end
    -- A chat session holds once Steam is ready: a friend linked (lost or not; the slot-0 member, or any member past the
    -- handshake while slot 0 is free), a rejoin under way (until she is linked again), or coop loopback. Its end clears
    -- the chat (online/session/chat.lua's session()); the native part's own ends with the link, so a line typed during
    -- a rejoin fails. nil when the status was not read: that ends nothing.
    function self.chatting()
        if not listed then return nil end
        return mode~=nil and ((friend~=nil and friend[2]) or self.others()>0 or rejoin~=nil or rejoined or loopback)
    end
    -- The shared fight's line ("fight=on mode=on role=host enemies=3 ...", "fight=off why=..."; native fight_status());
    -- nil without one.
    function self.fight() return fight end
    -- Same-place enemies' line ("pilot=on piloted=3 owned=1 drawn=2", "pilot=off why=host", "pilot=stopped",
    -- "pilot=refused why=..."; native pilot_status()), from the start of its own line; nil without one.
    function self.pilot() return pilot end
    -- Her .pak mods against ours, once her game said them: {same=, ours=, hers=} (the counts beyond the base game's
    -- paks), or nil.
    function self.paks() return paks end
    -- Her mod containers against ours by name, once her game sent their names (the mods_ lines): {missing=, other=,
    -- extra=}, hers we lack, one name with another version, ours she lacks, each {n=how many, names=the first ones
    -- (as many as the native part's line holds), each its path from SB/Content/Paks in lower case, without the
    -- extension}; nil without them (her mod_names=off, or no friend).
    function self.mods()
        if not mods then return nil end
        for _,kind in ipairs({'missing','other','extra'}) do mods[kind]=mods[kind] or {n=0,names={}} end
        return mods
    end
    -- Her installed DLCs against ours, once her game listed them (the dlcs= line and the dlc_ lines after it):
    -- {same=, ours=, hers=, missing=, extra=}, the counts, then the names of hers we lack and of ours she lacks; nil
    -- before her list.
    function self.dlcs() return dlcs end
    -- Our game's New Game+ count and difficulty (0 Normal, 1 Story, 2 Hard) once the native part read them (the
    -- mycycle= line): {count=, difficulty=} or nil; then each member's past the handshake whose cycle line came, in
    -- the status's order: {id=her SteamID's digits, count=, difficulty=, name=}. A line out of range is dropped.
    function self.cycles() return cycle,cycles end
    -- Our CNS packs (the Custom Nanosuit System's .dekcns.json files under ~mods) in words, 'CNS detected (<n> packs,
    -- <m> outfits)', from the status's cns= line; nil without one.
    function self.cns() return cns end
    -- The assets our CNS packs declare, from coop-cns.txt (the native part writes it once at its start, a
    -- '<path> <outfit>' line each): path to outfit ('-' for none), read once found, {} until then.
    -- online/partner/puppet.lua loads a mod's asset a friend's table names only when it is here;
    -- online/partner/capture.lua tags her parts with these outfits.
    local declared,none=nil,{}
    function self.cns_assets()
        if declared then return declared end
        local text=fs.read(path('coop-cns.txt'))
        if not text then return none end -- One table, so mod_assets() keeps its merge.
        declared={}
        for line in text:gmatch('[^\n]+') do
            local asset,fit=line:match('^(%S+) (%S+)$')
            if asset then declared[asset]=fit end
        end
        return declared
    end
    -- The assets of the mods both players have in one version (her pak lines name the container with the hash ours
    -- has): coop-shared-assets.txt, a '<path> <container>' line each, path to container; read again when the status's
    -- shared= version changes, {} at version 0. And that version, which a new list bumps (main.lua rebuilds the ghost).
    local shared,shared_read={},0
    function self.shared_assets()
        if shared_read==shared_version then return shared end
        local text=fs.read(path('coop-shared-assets.txt'))
        if not text then return shared end -- Not there yet: read again next time.
        shared,shared_read={},shared_version
        for line in text:gmatch('[^\n]+') do
            local asset,container=line:match('^(%S+) (%S+)$')
            if asset then shared[asset]=container end
        end
        return shared
    end
    function self.shared_version() return shared_version end
    -- What a ghost may load of a mod (online/partner/puppet.lua, online/partner/sentinel.lua) and the capture may name:
    -- the assets our CNS packs declare (their outfit), then those of a mod both players have (its container).
    local merged,merged_of,merged_cns=nil,nil,nil
    function self.mod_assets()
        local cns_now,shared_now=self.cns_assets(),self.shared_assets()
        if merged and merged_of==shared_now and merged_cns==cns_now then return merged end
        merged,merged_of,merged_cns={},shared_now,cns_now
        for k,v in pairs(shared_now) do merged[k]=v end
        for k,v in pairs(cns_now) do merged[k]=v end
        return merged
    end
    -- The shared quests' line ("quests=on mode=on role=guest partner=on", "quests=waiting mode=on why=save",
    -- "quests=off", "quests=stopped"; native game/quests/engine.h's Worker::status()), from the start of its own line;
    -- nil without one.
    function self.quests() return quests end
    -- The shared world's line ("world=on sent=3 ...", "world=waiting why=save sent=0 ...", "world=off ...",
    -- "world=stopped"; native world_status()), from the start of its own line; nil without one.
    function self.world() return world end
    -- Story together's line ("story=on scene=shared sent=3 ...", "story=waiting why=partner scene=none ...",
    -- "story=off scene=none ...", "story=off why=build", "story=stopped"; native story_status()), from the start of its
    -- own line; nil without one.
    function self.story() return story end
    -- The SBO lobby's line (the native part's game/sbo.h status_line), from the start of its own line: {state='off',
    -- 'on' or 'armed', join=the Joins counted, record=the session record's state, slot=its save slot (nil for none),
    -- arrivals=the type-5 arrivals seen, zone='<index>:<number>' of the last, loader=SB's loader state, copy=the last
    -- co-op save copy's name (nil for none), last={n=the requests answered, verb=, result=} (nil for none)}, or nil.
    function self.sbo() return sbo end
    -- Their notes numbered above the last one handed out, oldest first, each {kind=, id=, alias=, zone=, from=} (kind:
    -- ahead, behind, zone, board, locked, kill, unseen, forced, forced_warp or not_forced; id the quest's number as
    -- text; alias its row name; zone for kind zone only; from, on the host's ahead note, the SteamID of the guest whose
    -- line it is). The first call only primes the count, as notices() does.
    function self.quest_notes()
        if not noted then return {} end
        local out,top={},noted[#noted]
        for _,item in ipairs(noted) do
            if noted_shown and item.n>noted_shown then out[#out+1]=item end
        end
        noted_shown=math.max(noted_shown or 0,top and top.n or 0)
        return out
    end
    -- The follow's camps lines as of the last changes(), each from the start of its own line: as the host, the native
    -- part's number for the oldest camps? still waiting, else for the last one (the answer goes by that number); as
    -- the guest, the host's answer to ours ('<id> <world> <alias>:<m> ...' or '<id> none <why>'); nil without them.
    function self.camps() return camps_asked,camps_answer end
    -- The travel's spot lines as of the last changes(), the same way: the native part's number for the oldest spot?
    -- still waiting for our answer, else for the last one taken; the answer to our last spot? ('<id> <x> <y> <z> <yaw>'
    -- in whole cm and degrees, or '<id> none <why>'); nil without them (a session's end drops both).
    function self.spots() return spot_asked,spot_answer end
    -- Our zone's type from the engine line (0 unknown: no line yet, or the zone row's fault) and its area (the zone's
    -- alias), nil for none: no engine line, or the world and SB's logic name different zones.
    function self.zone()
        local area=engine:match(' area=([%w_]+)')
        return tonumber(engine:match(' zonetype=(%d+)')) or 0,area~='none' and area or nil
    end
    -- The slot-0 member: her Steam name, linked (hello accepted, compatible), lost; nil without one. On a guest of an
    -- online session that is the host; on the host, the pair (the guest who shares the fight, world and story).
    function self.friend() if friend then return friend[1],friend[2],friend[3] end end
    -- The lobby members as of the last changes(), in the status's order: each {id=her SteamID (digits), slot=her ghost
    -- slot (0 to 6), linked=, lost=, muted=, rtt=her round trip in ms (-1 before the first pong), name=her Steam name
    -- as the native part cleaned it, maybe ''}.
    function self.members() return roster end
    -- Each member's parked bike as of the last changes(): her SteamID (digits) to her bike line's payload ('none' or
    -- 'park <map> <x> <y> <z> <pitch> <yaw> <roll>'), for those who sent one past the handshake.
    function self.bikes() return bikes end
    -- How many members are past the handshake with us: more than 1 is a session of more than 2 players.
    function self.others()
        local n=0
        for _,m in ipairs(roster) do if m.linked then n=n+1 end end
        return n
    end
    -- The other players as Link.crowd() counts them: others(), or the host's count when more.
    function self.crowd() return math.max(self.others(),(players or 0)-1) end
    -- In an online session (not a match lobby): {id=the host's SteamID (ours while we host), pair=the pair's SteamID
    -- (ours when we are the pair), nil for none, max=the players it holds at most, nil before a guest heard it}; nil
    -- outside one. On a guest, the host's member line is member(host().id).
    function self.host() return session end
    -- A member's vitals by her SteamID (digits), as mate() gives them, while her last line is under 3 s old; nil
    -- otherwise.
    function self.vitals(id) return vits[id] end
    -- The players the online session holds at most (the host's max_players, from the status's host= line), or nil.
    function self.cap() return session and session.max end
    -- The match line ({state='searching'|'open'|'countdown'|'playing', mode=, members= (past the handshake, us
    -- included), limit=, left= (whole seconds of the countdown)}; members and limit nil while searching, left nil
    -- outside the countdown), or nil outside matchmaking.
    function self.match() return match end
    -- Our last round this run: {n=, kind='start', mode=, map=, seed=, ids={SteamIDs (digits), host first}} while it
    -- plays, {n=, kind='end', why=} once over; nil before the first.
    function self.round() return round end
    -- SB's input device as the native part last read it (1 a QWERTY keyboard, 2 an AZERTY one, 3 to 6 a pad type), or
    -- nil before its first read.
    function self.uidev() return uidev end
    -- Our Steam name as the native part cleaned it, or nil before Steam is ready and when it is empty.
    function self.me() return my_name end
    -- A match lobby's owner (her SteamID, digits), or nil outside a match lobby.
    function self.owner() return owner end
    -- A match lobby's map (online/lobby/sbo.lua's key of a lobby target) and lobby pak version ('xion' without the
    -- pak), as its owner's lobby data names them; nil outside a match lobby or when it names none.
    function self.room() return room end
    function self.hall() return hall end
    -- A private match's pinned minute of the game day (0 to 1439) as its owner's lobby data names it, nil for none.
    function self.hour() return hour end
    -- Ghost slot k's files (1 to 6, online/partner/ghosts.lua), shaped as online/partner/puppet.lua reads this link:
    -- coop-remote-<k>.txt, coop-display-<k>.txt, coop-puppet-<k>.txt, coop-names-<k>.txt and coop-loaded-<k>.txt;
    -- the name of the member holding slot k.
    function self.slot(k)
        local function file(stem) return stem..'-'..k..'.txt' end
        return {
            remote_table=function() return fs.read(path(file('coop-remote'))) end,
            display=function(text) return put_or_remove(file('coop-display'),text) end,
            names=function(from,head) return names(file('coop-names'),from,head) end,
            loaded=function(line) return loaded(file('coop-loaded'),line) end,
            store=function() return self.store(file('coop-puppet')) end,
            friend=function() for _,m in ipairs(roster) do if m.slot==k then return m.name end end end,
            mate=function() for _,m in ipairs(roster) do if m.slot==k then return vits[m.id] end end end,
            mod_assets=self.mod_assets,
        }
    end
    -- The member with this SteamID (digits), or nil.
    function self.member(id)
        for _,m in ipairs(roster) do if m.id==id then return m end end
    end
    -- Whether her photo mode pauses our game now: linked to her, and the photo line's frozen=1 with peer_photo=1.
    function self.paused() return (friend and friend[2] and photo and photo.frozen and photo.peer=='1')==true end
    -- The notices numbered above the last one handed out, oldest first. The first call only primes the count, so a
    -- Lua reload never shows old ones again (changes() already logged them). Only a status that was read primes it.
    function self.notices()
        if not listed then return {} end
        local texts,top={},listed[#listed]
        for _,item in ipairs(listed) do
            if shown and item[1]>shown then texts[#texts+1]=item[2] end
        end
        shown=math.max(shown or 0,top and top[1] or 0)
        return texts
    end
    -- The link line's lobby id (digits, '0' outside a lobby), nil when the status was not read.
    function self.lobby() return lobby end
    -- Our join code ('XXX-XXXX', nil when we host without one or do not host) and the players refused in this lobby
    -- (nil when we do not host).
    function self.code() return code,refused end
    -- The first joiner who waits for our answer (not our Steam friend, or any with friends_ask=on), {id=her SteamID
    -- (digits), name=her Steam name as the native part cleaned it, maybe ''}; nil when none. The native part asks about
    -- one at a time, in the order they came: this one's minute runs.
    function self.pending() return pending[1] end
    -- Every joiner who waits for our answer, the first one first; {} when none.
    function self.pendings() return pending end
    -- As a joiner the host has not let in yet: {left=the whole seconds left of the host's minute, host=the host's
    -- Steam name as the native part cleaned it, maybe ''}; nil when we do not wait.
    function self.wait() return wait end
    -- The session list as of the last changes(): {tab='public'|'friends', state='searching'|'done'|'failed', rows=the
    -- count the native part gave} and its rows in its order (best ping first once done), each {lobby=, owner=the
    -- host's SteamID (digits), players='1/2', ping=ms or nil, pal=the host is our Steam friend, zone=, camp=, rules=
    -- (words, or nil), name=the host's Steam name as the native part cleaned it, maybe ''}; nil and {} without a list.
    function self.list() return search,found end
    -- The online Steam friends ({id=, state= EPersonaState 1 to 6, name=}, Steam's order), or nil before a pals= line.
    function self.pals() return pals end
    -- The rows' place and rules words for the native part (link/core.h writes them as lobby data while we host a
    -- Public or Friends only online session; it keeps them for the next one): where <map segment> [<camp alias>] and
    -- rules <word>, each asked only when it changed since the last one asked. A word is letters, digits and _, 32
    -- bytes at most, a camp alias 24 (link/protocol.h's kMaxPlace, kMaxCamp and kMaxRules). nil when unchanged, else as
    -- request(), or false and why for a word the native part would refuse.
    local told={}
    local function tell(kind,line,...)
        for i=1,select('#',...) do
            local w=select(i,...)
            if not (w:match('^[%w_]+$') and #w<=32) then return false,kind..': not a word of 32 bytes at most: '..w end
        end
        if told[kind]==line then return nil end
        local ok,why=self.request(line)
        if ok then told[kind]=line end
        return ok,why
    end
    function self.where(zone,camp)
        if camp and #camp>24 then return false,'where: not a camp alias of 24 bytes at most: '..camp end
        if camp then return tell('where','where '..zone..' '..camp,zone,camp) end
        return tell('where','where '..zone,zone)
    end
    function self.rules(word) return tell('rules','rules '..word,word) end
    -- The first lobby member who waited for our answer in this lobby and no longer does (we let her in), {id=, name=};
    -- nil when none.
    function self.stranger()
        for _,id in ipairs(members) do
            local waiting=false
            for _,p in ipairs(pending) do waiting=waiting or p.id==id end
            if strangers[id] and not waiting then return {id=id,name=strangers[id]} end
        end
    end
    -- The co-op saves' state as of the last changes(), each from its own line: {slot=the verdict ('coop', 'main',
    -- 'none', 'unknown'), saves=the save files the game uses ('main', 'coop', 'off', '?'), convert=the last copy pass
    -- ('idle', 'busy <done>/<jobs>', 'done', 'error:<why>'), steamid=ours (digits), build=true when the engine is off
    -- on another game build, held=true while an invite waits for a save (the link line's held=), marker=the slot digit
    -- StellarCoopSlot.txt names (the manual co-op slot)}; a field unread is nil.
    function self.saves() return saves end
    -- The status key's line, in words (ui/text.lua's T.en or T.fr; English when not given). Her name is an argument
    -- to the words' formats, never one itself, and cleaned as a chat line: a stranger waiting for the host's answer
    -- may hold a line separator or a bidi override in it. It names the slot-0 member, or on the host the first member
    -- past the handshake while that one is not; with more members past the handshake, ' +<n>' after the name. The
    -- pause words name her alone: one player pauses us.
    function self.summary(words)
        local w=(words or T.en).summary
        if dead then return w.stopped end
        if not mode then return w.waiting end
        if held then return w.held end
        if rejoin then return w.rejoin:format(rejoin) end
        if mode=='none' then return w.none end
        local name,linked,lost=self.friend()
        if mode=='host' and not linked then
            for _,m in ipairs(roster) do
                if m.linked then name,linked,lost=m.name,true,m.lost; break end
            end
        end
        local who=name and clean(name)
        if who=='' then who=w.friend end
        local pauser=who
        if linked and self.others()>1 then who=who..' +'..(self.others()-1) end
        local text
        if not name and mode=='host' then text=w.alone
        elseif not linked then text=w.connecting:format(who or w.friend)
        elseif mode=='host' then text=w.hosting:format(who)
        else text=w.guest:format(who) end
        if self.paused() then text=text..w.paused:format(pauser) end
        return lost and text..w.lost or text
    end
    -- The settings and their log lines. A file that cannot be read is kept as well: the rename fails if it exists.
    function self.settings()
        local text,wrote,turned,credited,switched=fs.read(path('coop-settings.txt')),nil,nil,nil,nil
        if not text then
            text=Link.DEFAULT
            local ok,why=put('coop-settings.txt',text,true)
            wrote=ok and 'settings: coop-settings.txt written with the defaults'
                or 'settings: cannot write coop-settings.txt ('..tostring(why)..'): defaults used'
        else -- The old default send rate, read as the new one even when the file cannot be rewritten.
            local new,why=Link.migrate_rate(text)
            if new then
                local ok
                ok,why=self.write_settings(new)
                text=new
                wrote=ok and 'settings: send_rate=20, the old default, is now 60 in coop-settings.txt'
                    or 'settings: send_rate=20, the old default, read as 60 (coop-settings.txt not rewritten: '
                        ..tostring(why)..')'
            elseif why then
                wrote='settings: send_rate=20, the old default, kept: '..why
            end
            local on,why_on=Link.migrate_on(text) -- 0.4.0-beta.1's three off lines, read as on.
            if on then
                local ok
                ok,why_on=self.write_settings(on)
                text=on
                turned=ok and 'settings: same_place, same_spawns and bosses are now on in coop-settings.txt'
                    or 'settings: same_place, same_spawns and bosses read as on (coop-settings.txt not rewritten: '
                        ..tostring(why_on)..')'
            elseif why_on then
                turned='settings: same_place, same_spawns and bosses kept as they are: '..why_on
            end
            local all=(SF.get(text,'kill_credit') or ''):lower()=='all'
            local credit,why_credit=Link.migrate_credit(text) -- 0.4.0-beta.1's kill_credit=all, read as together.
            if credit then
                local ok
                ok,why_credit=self.write_settings(credit)
                text=credit
                credited=all and (ok and 'settings: kill_credit=all is gone: coop-settings.txt now says '
                    ..'kill_credit=together (a shared enemy dies in your game only if you took part in its fight)'
                    or 'settings: kill_credit=all is gone, read as together (coop-settings.txt not rewritten: '
                        ..tostring(why_credit)..')') or nil
            elseif why_credit then
                credited='settings: kill_credit=all is gone, read as together: '..why_credit
            end
            local off,why_off=Link.migrate_off(text) -- 0.5.0-beta.1 to 0.9.0's off lines, read as the new defaults.
            if off then
                local ok,comments=nil,why_off -- With a new text, true when only comments changed.
                ok,why_off=self.write_settings(off)
                text=off
                if comments then
                    switched=ok and 'settings: the comments in coop-settings.txt now read as this version writes '
                        ..'them; no setting changed'
                        or 'settings: the comments in coop-settings.txt kept as they were (not rewritten: '
                            ..tostring(why_off)..')'
                else
                    switched=ok and 'settings: spawn_filter, photo_name_tag, shared_quests, revive, collide, '
                        ..'shortcut_load and pvp_spike are now on and status_overlay compact in coop-settings.txt, '
                        ..'where they said off'
                        or 'settings: the old off defaults read as the new ones (coop-settings.txt not rewritten: '
                            ..tostring(why_off)..')'
                end
            elseif why_off then
                switched='settings: the old off defaults kept as they are: '..why_off
            end
        end
        local settings,notes=Link.parse_settings(text)
        if switched then table.insert(notes,1,switched) end
        if credited then table.insert(notes,1,credited) end
        if turned then table.insert(notes,1,turned) end
        if wrote then table.insert(notes,1,wrote) end
        return settings,notes
    end
    -- The menu's changes (D-UI4): the file's text (nil when it cannot be read), and the whole file written back
    -- through a temporary one; before the first change of a Lua load, the file as it was then is kept as
    -- coop-settings.old.txt.
    local backed=false
    function self.settings_text() return fs.read(path('coop-settings.txt')) end
    function self.write_settings(text)
        if not backed then
            local old=self.settings_text()
            if old then
                local ok,why=put('coop-settings.old.txt',old)
                if not ok then return false,why end
            end
            backed=true
        end
        local ok,why=put('coop-settings.txt',text)
        local final=path('coop-settings.txt')
        -- The rename refused once the old file went (a virus scanner holding the .tmp): written in place, so the next
        -- load never falls back to the defaults (F5, F6, F8, which other mods bind).
        if not ok and not fs.read(final) and fs.write(final,text) then return true end
        return ok,why
    end
    function self.valid_lobby(text) return text:match('^%d+$')~=nil and text:match('^0+$')==nil end
    self.join_code=Link.join_code
    return self
end
return Link
