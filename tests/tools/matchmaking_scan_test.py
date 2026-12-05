#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""No script or native source of the mod can reach Stellar Blade's matchmaking. The cut recruiter's Join fires zone
event MultiplayTest_ZoneE_059 (type 15) -> RunEvent_StartMatchMaking -> RequestMatchRequest, an HTTP client to Shift
Up's stage servers; types 16 and 19 sit on the same path. Native code calls RunZoneEvent at two sites, with its address
held once in game/sbo.h: sbo_game.inc, for coop sbo seq's four PlayLevelSeq rows, with the native part's own FNames, and
world_game_shared.inc. That one serves the shared world's env control rows, which game/objects/engine.h checks against
game/objects/rows.h's list (kind 10 rows whose chains are kind 10) right before the call. It also serves story
together's scene starts and trips (game/story/engine.h), whose rows are on game/story/rows.h's lists (scene_row(),
trip_sent()). A text scan: scan(root) lists the violations. It first runs on planted trees, one violation each, so no
rule passes vacuously, then on this repository, which must be clean.
Run: python3 tests/tools/matchmaking_scan_test.py"""
import re
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = 'mod/StellarCoop/Scripts'
NATIVE = ('native/src', 'tests/wine')
# The one guarded CreateSBZoneEvent per file that has one, and what each file may hold of the rationed calls and names.
SITES = {'story/scenes/scene.lua', 'world/maps/matrix13/level/boss.lua', 'online/modes/nightop/probe.lua',
         'online/modes/nightop/recruiter.lua', 'fight/gunmode/mode.lua', 'online/modes/scoreattack/run.lua',
         'online/modes/sp/xion/clerk.lua', 'online/modes/sp/legacy/main.lua'}
ADD_ROWS = {'online/modes/nightop/probe.lua': 1}
# Raw counts, comments and strings included, so a call no pattern below sees (obj['AddRow'](obj,...)) still shows. A
# new mention, even in a log line, is a deliberate edit here. ServerRequest_*: coop no's ChangeRule and CreateActor,
# coop nightop's one CreateActor (its spawn choke point), the shop's one ItemBucketItemAdd (its grant choke point, in
# core/items.lua) and the Beta Seeds' ItemBucketItemAdd and ItemBucketItemRemove (the shop screen's one seed choke
# point), the friend's revive's ActorRespawn and ActorRevival on our own EVE (one call each, their log lines, the
# probe's answer and the header) and the camp rest's one ResetZone on our own EVE and our own current zone (its call,
# its log line and the header). coop lion, coop gardener fight and coop tendril fight: fight/bosses/enemy.lua's one
# CreateActor (their spawn choke point) and its header, which also names SB's AddRow (the native part calls it) and
# UE4SS's (never called); core/enemy.lua, which the row batches keep, holds the same lines.
# fight/bosses/lion.lua's header names SB's AddRow. coop scene: its guarded call (kind 6, its two
# theater rows only), its header, its three log lines and one refusal. coop mxiii boss: its guarded call (kind 10, the
# Lion's three lever rows only, on the fallback Lion's death) and its header. coop chainspin: its header. The one Cheat
# request (SBApplyEffectMe on our EVE, its choke point, in core/effect.lua) applies the ChainSpin's effect or one of
# coop devmenu's fixed list of 23 in cutmenus/devmenu.lua, which only reaches it through ChainSpin.apply. coop gift:
# its one ItemBucketItemRemove (a send's choke point; its grants go through core/items.lua's) and its header. The
# bike's paid fetch: its one ItemBucketItemRemove (BetaCrystal, its price only). Gun mode's rounds
# (fight/gunmode/nikke.lua): its one ItemBucketItemRemove of Bullet_Nikke, once a reload and at most a magazine, only
# while its rows are in and the slot line reads slot=coop, and its header. On 26123051 that remove (0x1423bfa00 ->
# 0x141afa620) queues its packet on SB's local logic queue and sends it (0x1423b8700) only in the UE client net mode
# (3), never to a Shift Up endpoint.
# The Join row: coop recruiter's constant only, which it reads and neutralizes, never fires. Gun mode: its guarded call
# (each shot's kind 2, ZoneEvent_AttachActorEffect, on its EventActorEffectTable row only). On 26123051 RunEvent
# (0x141ca5a10) hands kind 2 to 0x141c9e690, from which no chain of direct calls reaches RunEvent, RunZoneEvent or
# StartMatchMaking. gun_probe's bullet test (a dev setting, off unless set): ServerRequest_ChangeBulletItem once in its
# list of names, then twice as a call with its log label. That request is SB's server RPC (exec 0x14275f350): on a
# standalone game its implementation (0x1423c0180 -> 0x141b02890) queues SB's local server job, which reaches no
# host (only a client net mode sends it, 0x1423b8700). The job (0x141b15b90 -> 0x141a8da30) sets the drone's current
# round in EVE's character data and on her pawn. SB's own round switch (0x141a8d9c0) sends the same request. Whether a
# save keeps that round was not traced, so the probe stays behind its setting.
# Score attack (online/modes/scoreattack/run.lua, a copy of Night Operation's run with its heal and group play's
# respawn): its guarded call (kind 2, the heal row SE_10_E_ActorEff_011 only) and its header; its one CreateActor
# (its spawn choke point), its one ActorRespawn on our own EVE after a death, that call's log line and the header's two
# mentions. On 26123051 CreateActor (0x1423bdd20) queues its job on SB's local logic queue (0x141af4b70) and sends it
# only in the UE client net mode 3; RunEvent hands kind 2 to 0x141c9e690 (its call at 0x141ca627d); the respawn's job
# (0x141b10b30) finds EVE by her GUID and refills her recovery items, reading no zone type.
# Spectate (fight/enemies/spectate.lua, a copy of group play's respawn call): ActorRespawn and ActorRevival on our own
# EVE (each call with its log line, coop spectate test's one ActorRespawn and the header's two mentions).
# SBO Xion's recovery (world/maps/sboxion, a copy of score attack's respawn call): engine.lua's one ActorRespawn on our
# own EVE in place after a death in SBO Xion and its header, recover.lua's log line of that call and its header.
# SP's clerk (online/modes/sp/xion/clerk.lua, a copy of coop recruiter's spawn): its guarded call (kind 0 on its spawn
# row Test_Dialogue_01_E_CharS_022 only, kind 5 on its filter LV_TempTestMap_LevelTargetFilter_001 only; Clerk.allowed),
# its header's two mentions, one comment and its two log lines.
# Survival Protocol's main.lua (online/modes/sp/legacy/main.lua, SP's own script loaded by the sp module): its guarded
# call in runZoneEvent (RL_ZONE.allowed, a fixed list of named rows: kind 2 ZoneEvent_AttachActorEffect on 88 of the
# effect rows SP's scripts name (RL_AE_, RL_HZ_, RL_MX_, RL_TA_; RL_AE_RavenPhase2, RL_AE_ScarletPhase2,
# RL_AE_ElderPhase2 and T_Item_RecoveryItems stay refused) and on the heal row SE_10_E_ActorEff_011, kind 13
# ZoneEvent_ItemAction on its 12 RL_ItemA_Refill_, 12 RL_ZE_Refill_ and 20 RL_ItemA_LP_ rows, kind 32
# ZoneEvent_FinishBossChallenge on its six arenas' finish rows only, kind 22 ZoneEvent_ZonePhaseEvent on its 318 RL
# phase rows only: per prefix RL_, RL2_ .. RL6_ the rows Phase_001..008, Phase_010..018, PB1_<boss> and PB2_<boss> for
# 18 bosses, kind 0 ZoneEvent_Spawn on its 150 split and Tachy spawn rows only: per prefix SPLIT_01..12_E_CharS_001
# and _002 and TACHY_E_CharS_001), three comments and one line of SP's history at its top. On 26123051 ESBZoneEventType's names
# (0x145e29b00) give 0, 2, 13, 22 and 32 those names. RunEvent (0x141ca5a10) hands kind 2 to 0x141c9e690 (its call at
# 0x141ca627d), kind 13 to 0x141ca3cd0 (0x141ca6725) and kind 32 to 0x141ce4720 (0x141ca6c8b). Every function from which
# a chain of direct calls reaches RunEvent, RunZoneEvent, StartMatchMaking or RequestMatchRequest was listed (a closed
# set): none of those three is in it. SP's installed pak (Paks/~mods/RoguelikeMode_P, read with retoc and UAssetGUI)
# holds the tables those kinds read. Its ZoneEventTable has four rows of type 15, 16 or 19 (MultiplayTest_ZoneE_059,
# DED10_ZoneE_136, _137, _138). No row of its ZoneEventTable, ZonePhaseEventTable, EventSpawnTable,
# EventActorEffectTable, EventItemActionTable, EffectTable or CharacterTable names one of them. No ZonePhaseEventTable
# entry has type 15, 16 or 19. EventActorEffectTable and EventItemActionTable rows have no event field. Kind 22
# (0x141ca46d0, its call at 0x141ca6ac2) does reach RunEvent, so its rows are proven one by one. The handler reads the
# row through table id 0x46 (0x141cb6440, FindRow 0x141cb8d50, which returns a row only for RowStruct
# FSBZonePhaseEventTableProperty, StaticStruct 0x1426c6780; asset Data/ZonePhaseEventTable, 0x145bf7e98), checks
# EventCondition (row+0xbc) and EventConditionGroup (row+0xc4) in 0x141c8d850, then 0x141fd9150 builds a phase object
# in 0x141ff5c70. On PhaseEventType (row+0x14) 0 General it copies only the Start (row+0x38 kinds, row+0x48 aliases),
# Active (row+0x18, row+0x28) and Complete (row+0x58, row+0x68) pairs. The three *ZoneEventList arrays (row+0x78,
# +0x88, +0x98) are read only on type 1. 0x141ff6a80 fires each pair: kind 0 to 0x141c9ed90, any other kind to RunEvent.
# On completion 0x141ff6b80 calls the handler directly with NextPhaseEvent (row+0xb0). No direct call to
# StartMatchMaking or RequestMatchRequest is on that chain: they are reached only through a row's kind 15, 16 or 19.
# SP's pak replaces /Game/Local/Data/ZonePhaseEventTable: 533 rows, 215 vanilla and the 318 RL rows above, all
# PhaseEventType General with no EventCondition or EventConditionGroup. The closure of each RL row (its pairs, its
# NextPhaseEvent chain, kind 0 into EventSpawnTable's EventOnSpawning, EventOnDead, EventOnBattle,
# EventFirstTimeOnBattle and ConditionTriggerEvent, the zone event lists and their FinishEvents and AddEvents as if the
# row were type 1) reaches only RL phase rows, kinds 0 and 2 from the pairs and kinds 2, 13 and 32 in the lists: 699
# RL_ spawn rows whose five event arrays are all empty, 35 SP_PhaseAE_ effect rows with no event field, RL_ZE_Refill_
# and RL_AE_Recover rows and six vanilla finish rows with no FinishEvents or AddEvents. No kind 15, 16, 19 or 22 entry
# and no unknown kind. Phases chain only by NextPhaseEvent (Phase_001 to 008, PB1_<boss> to Phase_010 to 018, PB2_ to
# none), every one naming an existing RL row, with no cycle. SP's Lua names four more phases per prefix (Phase_000,
# _009, _019, _020) that have no row: they stay refused. Kind 0 ZoneEvent_Spawn (0x141c9ed90, its call at 0x141ca626a)
# looks the alias up in table id 0x13 (0x141a9ef90, FindRow 0x141aa83b0, which returns a row only for RowStruct
# FSBZoneEventSpawnTableProperty, StaticStruct 0x1426ca510). It spawns only on SpawnType (row+0x30) 1 ZoneEvent. It
# reads SpawnPointName (row+0x14) only as a spawn point name: an FName map lookup (0x1425ba630) and its transform
# (0x14258eb60). It fires no event itself. When the world flag (0x141a987d0 +0x3ef8) and row+0x281 are 1 on a
# net client it queues the call instead (mgr+0x150, entry kind 0 with the same alias). The manager tick (0x141c9d790)
# runs each entry again through RunEvent with kind 0. Its first use of a row calls the row's vtable+0x20 (vtable
# 0x145d50f10, set in 0x14262e890): slot 4 is 0x140e333c0, a bare RET. One spawn command (0x141caa1a0) per CharacterAlias (row+0x20) carries the
# row Id (row+0x10). 0x141a6a150 stores it at actor+0x47c. The actor's events all go through RunZoneEvent with names
# from the row it finds again by that Id (0x141a9eba0): EventOnDead (row+0x70, 0x141a6efe0), EventOnBattle (row+0x80)
# and EventFirstTimeOnBattle (row+0x90, 0x141a68440), ConditionTriggerEvent (row+0x148, set up in 0x141a6a440, run
# from the actor tick through 0x141a4dc30). No reader of EventOnSpawning (row+0x60) was found. One more path: the
# death handler calls SetLifeState (0x141a85f10), which calls the phase death counter (0x141fd8af0). On a match it
# completes the phase (0x141ff6b80): its end actions run through 0x141ff6a80 and NextPhaseEvent through 0x141ca46d0.
# The counter matches only when the actor's owner list (actor+0x440, count actor+0x448) starts with the phase name
# (phase+0x20). Script kind 0 spawns leave that list empty: CreateSBZoneEvent queues only kind and name. Its consumer
# (0x141abdd80) calls RunEvent with every owner argument 0. Data: SP's
# EventSpawnTable (4485 rows) holds all 150 rows with unique Ids, SpawnType ZoneEvent and all five event arrays empty.
# No other reference field is set. Their characters DED_M_ClriketA_01 and RL_N_TachyAlly and the 12 effect rows those
# name (followed by name) name no ZoneEventTable or ZonePhaseEventTable row. The arena starter rows
# (Xion_Boss_Mann_E_CharS_001 and the five others, EventOnDead RL<n>_ZE_StartWaves, a ZonePhaseEvent) stay refused.
# Not checked: assets outside SP's pak (the game's maps and
# blueprints) that name one of the four rows. Also not checked: what an actor killed by RL_AE_KillMobs or spawned by a
# phase or by kind 0 fires from such assets (its vanilla behavior tree, its virtual methods). Also not checked: the row virtual at vtable+0x20 the phase build calls once per row,
# and the extra table map at mgr+0x60 searched before the base map. Also not checked: whether a boss challenge finish
# (kind 32) makes any other online upload. Also not checked: the listener virtuals (+0x68) SetLifeState calls, the
# character row's vtable+0x20, which flag sits at row+0x281 and that FName None has the value 0 the owner check uses.
RATIONED = {'MultiplayTest_ZoneE_059': {'online/modes/nightop/recruiter.lua': 1},
            'CreateSBZoneEvent': {'online/modes/nightop/probe.lua': 3, 'online/modes/nightop/recruiter.lua': 4,
                                  'story/scenes/scene.lua': 6,
                                  'world/maps/matrix13/level/boss.lua': 2, 'fight/gunmode/mode.lua': 1,
                                  'online/modes/scoreattack/run.lua': 2, 'online/modes/sp/xion/clerk.lua': 6,
                                  'online/modes/sp/legacy/main.lua': 4},
            'AddRow': {'online/modes/nightop/probe.lua': 3, 'core/enemy.lua': 2, 'fight/bosses/enemy.lua': 2,
                       'fight/bosses/lion.lua': 1},
            'ServerRequest_': {'online/modes/nightop/probe.lua': 10, 'online/modes/nightop/run.lua': 1,
                               'online/modes/nightop/shop.lua': 2,
                               'core/items.lua': 1, 'online/group/group.lua': 10, 'core/enemy.lua': 2,
                               'fight/bosses/enemy.lua': 2, 'eve/chainspin.lua': 1, 'core/effect.lua': 1,
                               'cutmenus/mailbox.lua': 2, 'vehicles/bike/fetch.lua': 1,
                               'fight/gunmode/probe.lua': 5, 'fight/gunmode/nikke.lua': 2,
                               'online/modes/scoreattack/run.lua': 5, 'fight/enemies/spectate.lua': 7,
                               'world/maps/sboxion/engine.lua': 2, 'world/maps/sboxion/recover.lua': 2}}

# Calls are matched with every string literal turned into '', so log prose such as 'heal: CreateSBZoneEvent(2, ...)' is
# not one. Lua allows space after the ':' and a string or table argument without '(': obj: f(x), obj:f'x', obj:f{}.
STRINGS = re.compile(r"'(?:\\.|[^'\\\n])*'" r'|"(?:\\.|[^"\\\n])*"')
SITE = re.compile(r"[:.]\s*CreateSBZoneEvent\s*[('{]")
HEADER = 'local function zone_event(kind,name)'
GUARD = re.compile(r"assert\(\w+\.allowed\(kind,name\),'zone event refused'\)")
FIRE = "U.find('/Script/SB.Default__SBBlueprintLibrary'):CreateSBZoneEvent(kind,find_name(name))"  # The whole line.
# Zone events run directly (bypassing CreateSBZoneEvent's guard), table wipes, the console, anything matchmaking.
CALL = re.compile(r'[:.]\s*(RunZoneEvent|NotifyClientRunEvent|EnterZone|ServerRequest_EnterZone|RemoveRow|EmptyTable|'
                  r"SetRemainTime|ExecuteConsoleCommand|\w*RunEvent\w*|\w*[Mm]atch[Mm]ak\w*)\s*[('{]")
# The one console call: online/photo/wiring.lua's photo pause sets SB.PhotoMode.PauseMethod (a constant assigned once)
# to 0 or 1.
PAUSE = "local PAUSE_METHOD='SB.PhotoMode.PauseMethod'"
CONSOLE = "library:ExecuteConsoleCommand(pc,PAUSE_METHOD..' '..want,pc)"  # The whole line.
NAMES = ('Develop_NetworkPlay', 'DED10_ZoneE_13')  # The network-play option and the vanilla matchmaking rows.
ADD_ROW = re.compile(r"[:.]\s*AddRow\s*[('{]")
# StartMatchMaking, RequestMatchRequest, RunEvent, RunZoneEvent and the CreateSBZoneEvent job, as image offsets.
ADDRESSES = re.compile('1ca3ea0|230b090|1ca5a10|1ca5790|1abdd80', re.I)
NATIVE_NAMES = re.compile('MatchMaking|RequestMatch')  # Case-sensitive: Steam's Matchmaking lobby API stays allowed.
# RunZoneEvent's two sites, coop sbo seq's (L15-R3) and world_game_shared.inc's (the shared world's env rows, story
# together's scene and trip rows), raw counts with comments: its address only in game/sbo.h (N1 anywhere else), its
# constant there and at each call. The address is counted case-insensitively.
RUN_ZONE_EVENT = '1ca5790'
NATIVE_RATIONED = {RUN_ZONE_EVENT: {'native/src/game/sbo.h': 1},
                   'kRunZoneEvent': {'native/src/game/sbo.h': 1, 'native/src/online/lobby/sbo_game.inc': 1,
                                     'native/src/glue/tick/world_game_shared.inc': 1}}


def scan(root):
    """Every violation under root, as '<rule> <file>[:<line>]: <what>'."""
    out = []
    sites, adds, counts = set(), {}, {word: {} for word in RATIONED}
    for path in sorted((root / SCRIPTS).rglob('*.lua')):
        name, text = path.relative_to(root / SCRIPTS).as_posix(), path.read_text(encoding='utf-8')
        lines, code = text.splitlines(), STRINGS.sub("''", text)  # Same lines: no literal spans a newline.

        def at(m): return '%s:%d' % (name, code.count('\n', 0, m.start()) + 1)

        found = list(SITE.finditer(code))
        if found: sites.add(name)
        if len(found) > 1: out.append(f'L1 {name}: {len(found)} CreateSBZoneEvent calls, at most one per file')
        for m in found:
            row = code.count('\n', 0, m.start())
            before = [line.strip() for line in lines[:row] if line.strip()]
            if (len(before) < 2 or not GUARD.fullmatch(before[-1]) or before[-2] != HEADER
                    or lines[row].strip() != FIRE):
                out.append(f'L1 {at(m)}: CreateSBZoneEvent is not the guarded call of zone_event(kind,name)')
        allow = (name == 'online/photo/wiring.lua' and [line.strip() for line in lines].count(PAUSE) == 1
                 and len(re.findall(r'\bPAUSE_METHOD\s*=(?!=)', code)) == 1)
        for m in CALL.finditer(code):
            if allow and lines[code.count('\n', 0, m.start())].strip() == CONSOLE: allow = False  # The first one only.
            else: out.append(f'L2 {at(m)}: {m.group(1)} call')
        out += [f'L3 {name}: {word}' for word in NAMES if word in text]
        adds[name] = len(ADD_ROW.findall(code))
        for word in RATIONED: counts[word][name] = text.count(word)
    if sites != SITES: out.append(f'L1 {SCRIPTS}: CreateSBZoneEvent in {sorted(sites)}, expected {sorted(SITES)}')
    for rule, got, expected, what in [('L4', adds, ADD_ROWS, 'AddRow calls')] + [
            ('L5', counts[word], RATIONED[word], word) for word in RATIONED]:
        for name in sorted(set(got) | set(expected)):
            if got.get(name, 0) != expected.get(name, 0):
                out.append(f'{rule} {name}: {got.get(name, 0)} {what}, expected {expected.get(name, 0)}')
    native = {word: {} for word in NATIVE_RATIONED}
    for folder in NATIVE:
        files = sorted(p for p in (root / folder).rglob('*') if p.is_file())
        if not files: out.append(f'N0 {folder}: no file to scan')
        for path in files:
            text, rel = path.read_bytes().decode('utf-8', 'replace'), path.relative_to(root).as_posix()
            held = rel in NATIVE_RATIONED[RUN_ZONE_EVENT]  # There N3 counts the address; N1 everywhere else.
            out += [f'N1 {rel}: {m.group(0)}' for m in ADDRESSES.finditer(text)
                    if not (held and m.group(0).lower() == RUN_ZONE_EVENT)]
            out += [f'N2 {rel}: {m.group(0)}' for m in NATIVE_NAMES.finditer(text)]
            if held: native[RUN_ZONE_EVENT][rel] = text.lower().count(RUN_ZONE_EVENT)
            native['kRunZoneEvent'][rel] = text.count('kRunZoneEvent')
    for word, expected in NATIVE_RATIONED.items():
        got = native[word]
        for name in sorted(set(got) | set(expected)):
            if got.get(name, 0) != expected.get(name, 0):
                out.append(f'N3 {name}: {got.get(name, 0)} {word}, expected {expected.get(name, 0)}')
    return out


def scan_of(files):
    with tempfile.TemporaryDirectory() as tmp:
        for rel, text in files.items():
            if text is None: continue
            path = Path(tmp, rel)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        return scan(Path(tmp))


N, M, H, W = (f'{SCRIPTS}/online/modes/nightop/probe.lua', f'{SCRIPTS}/main.lua', 'native/src/link/core.h',
              'tests/wine/smoke.cpp')
P = f'{SCRIPTS}/online/photo/wiring.lua'
R, NR, GR = (f'{SCRIPTS}/online/modes/nightop/recruiter.lua', f'{SCRIPTS}/online/modes/nightop/run.lua',
             f'{SCRIPTS}/online/group/group.lua')
NS, LI, SC = (f'{SCRIPTS}/online/modes/nightop/shop.lua', f'{SCRIPTS}/fight/bosses/lion.lua',
              f'{SCRIPTS}/story/scenes/scene.lua')
BO = f'{SCRIPTS}/world/maps/matrix13/level/boss.lua'
GM, GP = f'{SCRIPTS}/fight/gunmode/mode.lua', f'{SCRIPTS}/fight/gunmode/probe.lua'
SA = f'{SCRIPTS}/online/modes/scoreattack/run.lua'
SP = f'{SCRIPTS}/fight/enemies/spectate.lua'
XE, XR = f'{SCRIPTS}/world/maps/sboxion/engine.lua', f'{SCRIPTS}/world/maps/sboxion/recover.lua'
CK = f'{SCRIPTS}/online/modes/sp/xion/clerk.lua'
SL = f'{SCRIPTS}/online/modes/sp/legacy/main.lua'
SH, SG, WG = ('native/src/game/sbo.h', 'native/src/online/lobby/sbo_game.inc',
              'native/src/glue/tick/world_game_shared.inc')
SEQ_CONST, SEQ_CALL = ('constexpr uint64_t kRunZoneEvent = 0x141ca5790;\n',
                       'game_function<RunZoneEvent>(sbo::kRunZoneEvent)(world, id, &sbo_seq_names[k], 0);\n')
WORLD_CALL = 'game_function<RunZoneEvent>(sbo::kRunZoneEvent)(world, caster, &row, 0);\n'

CS, EN, MB = f'{SCRIPTS}/eve/chainspin.lua', f'{SCRIPTS}/core/enemy.lua', f'{SCRIPTS}/cutmenus/mailbox.lua'
BF = f'{SCRIPTS}/vehicles/bike/fetch.lua'
NK = f'{SCRIPTS}/fight/gunmode/nikke.lua'
IT, EF = f'{SCRIPTS}/core/items.lua', f'{SCRIPTS}/core/effect.lua'
GUARDED = ("local function zone_event(kind,name)\n\n    assert(NightOp.allowed(kind,name),'zone event refused')\n    "
           + FIRE + '\nend\n')


def padded(name, text):  # The rest of a file's rationed counts, as comments.
    return text + ''.join(f'-- {w}\n' * (n.get(name, 0) - text.count(w)) for w, n in RATIONED.items())


NIGHTOP = padded('online/modes/nightop/probe.lua',
                 GUARDED + "dt:AddRow(RULE,row)\npc:ServerRequest_MultiPlayChangeRule(name)\n"
                 "log('heal: CreateSBZoneEvent(2, x) called; no RemoveRow, EnterZone or AddRow here')\n")
RECRUITER = padded('online/modes/nightop/recruiter.lua',
                   GUARDED.replace('NightOp', 'Recruiter') + "local JOIN='MultiplayTest_ZoneE_059'\n")
RUN = padded('online/modes/nightop/run.lua',
             "pc:ServerRequest_CreateActor(id,at,rot,false,true,0,key,key&0xFF,n,false)\n")
GROUP = padded('online/group/group.lua',
               'pc:ServerRequest_ActorRespawn(me,false)\npc:ServerRequest_ActorRevival(me,false)\n'
               'pc:ServerRequest_ResetZone(me,FName(zone,EFindName.FNAME_Find))\n')
SHOP = padded('online/modes/nightop/shop.lua',
              "pc:ServerRequest_ItemBucketItemAdd(1,guid,FName(alias),count,0,true,false,false,{})\n")
ENEMY = padded('core/enemy.lua', "pc:ServerRequest_CreateActor(id,at,rot,false,true,0,0,0,n,false)\n")
LION = padded('fight/bosses/lion.lua', '')
SCENE = padded('story/scenes/scene.lua', GUARDED.replace('NightOp', 'Scene'))
BOSS = padded('world/maps/matrix13/level/boss.lua', GUARDED.replace('NightOp', 'Boss'))
GUN = padded('fight/gunmode/mode.lua', GUARDED.replace('NightOp', 'GunMode'))
SCORE = padded('online/modes/scoreattack/run.lua', GUARDED.replace('NightOp', 'Run')
               + "pc:ServerRequest_CreateActor(id,at,rot,false,true,0,key,key&0xFF,n,false)\n"
               + 'pc:ServerRequest_ActorRespawn(me,false)\n')
SPECTATE = padded('fight/enemies/spectate.lua',
                  'pc:ServerRequest_ActorRespawn(me,false)\npc:ServerRequest_ActorRevival(c.me,false)\n')
XION_ENGINE = padded('world/maps/sboxion/engine.lua',
                     'function Engine.respawn(pc,me) pc:ServerRequest_ActorRespawn(me,false) end\n')
XION_RECOVER = padded('world/maps/sboxion/recover.lua',
                      "log('respawn: ServerRequest_ActorRespawn(%d, false) asked')\n")
CLERK = padded('online/modes/sp/xion/clerk.lua', GUARDED.replace('NightOp', 'Clerk'))
SP_MAIN = padded('online/modes/sp/legacy/main.lua', GUARDED.replace('NightOp', 'RL_ZONE'))
GUN_PROBE = padded('fight/gunmode/probe.lua', "pc:ServerRequest_ChangeBulletItem(pawn,FName('Bullet_Nikke'))\n")
CHAINSPIN = padded('eve/chainspin.lua', "pc:ServerRequest_Cheat(guid,0,'SBApplyEffectMe',tostring(ChainSpin.ID))\n")
MAILBOX = padded('cutmenus/mailbox.lua', "pc:ServerRequest_ItemBucketItemRemove(1,guid,FName(alias),count,-1)\n")
FETCH = padded('vehicles/bike/fetch.lua',
               "pc:ServerRequest_ItemBucketItemRemove(1,guid,FName(Fetch.ALIAS),Fetch.PRICE,-1)\n")
NIKKE = padded('fight/gunmode/nikke.lua',
               "pc:ServerRequest_ItemBucketItemRemove(1,guid,FName(R.ROUND),n,-1)\n")
CLEAN = {N: NIGHTOP, R: RECRUITER, NR: RUN, GR: GROUP, NS: SHOP, LI: LION, EN: ENEMY, SC: SCENE, BO: BOSS, CS: CHAINSPIN,
         MB: MAILBOX, BF: FETCH, NK: NIKKE, M: 'local coop=1 -- Steam lobby, friends matchmaking later\n',
         H: 'get(api.create_lobby, "SteamAPI_ISteamMatchmaking_CreateLobby");\n', W: 'int main() { return 0; }\n',
         SH: SEQ_CONST, SG: SEQ_CALL, WG: WORLD_CALL,
         IT: padded('core/items.lua', ''), EF: padded('core/effect.lua', ''), GM: GUN, GP: GUN_PROBE, SA: SCORE,
         SP: SPECTATE, XE: XION_ENGINE, XR: XION_RECOVER, CK: CLERK, SL: SP_MAIN}
CE = f'{SCRIPTS}/fight/bosses/enemy.lua'
CLEAN[CE] = padded('fight/bosses/enemy.lua', '')  # fight.bosses' copy of core/enemy.lua (November 2026).
assert scan_of(CLEAN) == [], scan_of(CLEAN)  # A blank line in zone_event and Steam's Matchmaking are fine.
PHOTO = f'{PAUSE}\n    {CONSOLE}\n'
assert scan_of({**CLEAN, P: PHOTO}) == [], scan_of({**CLEAN, P: PHOTO})

calls = ['x:RunZoneEvent(1)', 'x.NotifyClientRunEvent(1)', 'x:EnterZone(1)', 'x:RemoveRow(n)', 'x . EmptyTable ()',
         'x:\n  SetRemainTime\n(0)', "x:ExecuteConsoleCommand('a')", 'w:RunEvent_StartMatchMaking()',
         'w:K2_RunEventNow()', 'm:RequestMatchmaking()', 'm:GetMatchMakingManager()', 'm:matchmake()',
         'x:EmptyTable{}', "x:RemoveRow'n'", 'x:RemoveRow"it\'s"', "log('it\\'s') x:EmptyTable('t')"]
PLANTS = [({'L1'}, {N: NIGHTOP.replace("    assert(NightOp.allowed(kind,name),'zone event refused')\n", '')}),
          ({'L1'}, {N: NIGHTOP.replace("    assert(NightOp", "    -- assert(NightOp")}),
          ({'L1'}, {N: NIGHTOP.replace("'zone event refused'", "'zone event blocked'")}),
          ({'L1'}, {N: NIGHTOP.replace('NightOp.allowed(kind,name)', 'NightOp.allowed(15,name)')}),
          ({'L1'}, {N: NIGHTOP.replace(HEADER, 'local function fire(kind,name)')}),
          ({'L1'}, {N: NIGHTOP.replace(HEADER, '-- ' + HEADER)}),
          ({'L1'}, {N: NIGHTOP.replace('    U.find', '    kind=15\n    U.find')}),
          ({'L1'}, {N: NIGHTOP.replace('    U.find', '    kind=15 U.find')}),
          ({'L1'}, {N: NIGHTOP.replace('CreateSBZoneEvent(kind,', 'CreateSBZoneEvent(15,')}),
          ({'L1'}, {N: NIGHTOP.replace('CreateSBZoneEvent(kind,', 'CreateSBZoneEvent(kind+13,')}),
          # A rationed name in a comment turned into a call keeps the raw counts: only the call patterns see it.
          ({'L1'}, {N: NIGHTOP.replace('-- CreateSBZoneEvent\n', 'bpl: CreateSBZoneEvent (15,n)\n')}),
          ({'L1'}, {N: NIGHTOP.replace('-- CreateSBZoneEvent\n', "bpl:CreateSBZoneEvent{15,n}\n")}),
          ({'L1', 'L5'}, {N: NIGHTOP.replace(FIRE, FIRE + ' x:CreateSBZoneEvent(kind,y)')}),
          ({'L1', 'L5'}, {N: NIGHTOP + GUARDED}),
          ({'L1', 'L5'}, {N: NIGHTOP.replace(GUARDED, '')}),
          ({'L1', 'L5'}, {M: GUARDED}),
          ({'L1', 'L5'}, {R: RECRUITER.replace(GUARDED.replace('NightOp', 'Recruiter'), '')}),
          ({'L1', 'L5'}, {R: None}),
          ({'L1', 'L5'}, {SC: None}),
          ({'L1'}, {SC: SCENE.replace('Scene.allowed(kind,name)', 'Scene.allowed(6,name)')}),
          ({'L1'}, {BO: BOSS.replace('Boss.allowed(kind,name)', 'Boss.allowed(15,name)')}),
          ({'L1', 'L5'}, {BO: None}),
          ({'L1'}, {GM: GUN.replace('GunMode.allowed(kind,name)', 'GunMode.allowed(15,name)')}),
          ({'L1', 'L5'}, {GM: None}),
          ({'L1'}, {SA: SCORE.replace('Run.allowed(kind,name)', 'Run.allowed(15,name)')}),
          ({'L1', 'L5'}, {SA: None}),
          ({'L1'}, {SL: SP_MAIN.replace('RL_ZONE.allowed(kind,name)', 'RL_ZONE.allowed(15,name)')}),
          # Kind 22 on any name, or on a row outside the list (RL_ZE_StartWaves is the starter's ZoneEvent row).
          ({'L1'}, {SL: SP_MAIN.replace('RL_ZONE.allowed(kind,name)', 'RL_ZONE.allowed(22,name)')}),
          ({'L1'}, {SL: SP_MAIN.replace('CreateSBZoneEvent(kind,find_name(name))',
                                        "CreateSBZoneEvent(22,find_name('RL_ZE_StartWaves'))")}),
          # Kind 0 on an arena starter row, whose EventOnDead starts a phase.
          ({'L1'}, {SL: SP_MAIN.replace('CreateSBZoneEvent(kind,find_name(name))',
                                        "CreateSBZoneEvent(0,find_name('Xion_Boss_Mann_E_CharS_001'))")}),
          ({'L1', 'L5'}, {SL: None}),
          ({'L5'}, {SA: SCORE + 'pc:ServerRequest_ActorRevival(me,false)\n'}),
          ({'L5'}, {SP: SPECTATE + 'pc:ServerRequest_ResetZone(me,zone)\n'}),
          ({'L5'}, {XE: XION_ENGINE + 'pc:ServerRequest_ActorRevival(me,false)\n'}),
          ({'L5'}, {XE: None}),
          ({'L5'}, {XR: XION_RECOVER + 'pc:ServerRequest_ActorRespawn(me,false)\n'}),
          ({'L5'}, {XR: None}),
          ({'L1'}, {R: RECRUITER.replace('Recruiter.allowed(kind,name)', 'Recruiter.allowed(15,name)')}),
          ({'L1', 'L5'}, {M: 'bpl.CreateSBZoneEvent(bpl,15,n)\n'}),
          ({'L1', 'L5'}, {M: 'bpl: CreateSBZoneEvent(15,n)\n'}),
          *[({'L2'}, {M: f'{call}\n'}) for call in calls],
          ({'L2', 'L5'}, {N: NIGHTOP + 'pc:ServerRequest_EnterZone(1)\n'}),
          ({'L2', 'L5'}, {M: 'pc:ServerRequest_EnterZone(1)\n'}),
          ({'L2'}, {P: PHOTO + CONSOLE + '\n'}),
          ({'L2'}, {P: PHOTO.replace('PauseMethod', 'Pause')}),
          ({'L2'}, {P: PHOTO + "PAUSE_METHOD='open x'\n"}),
          ({'L2'}, {P: PAUSE + '\n' + CONSOLE.replace("' '", "' 1;'") + '\n'}),
          ({'L2'}, {M: 'local x=1\n', N: NIGHTOP + PHOTO}),
          ({'L2'}, {M: PHOTO}),
          ({'L3'}, {M: '-- Develop_NetworkPlay\n'}),
          *[({'L3'}, {N: NIGHTOP + f"local row='DED10_ZoneE_13{i}'\n"}) for i in (6, 7, 8)],
          ({'L4'}, {N: NIGHTOP.replace('-- AddRow\n', 'dt: AddRow (B,row)\n')}),
          ({'L4'}, {N: NIGHTOP.replace('-- AddRow\n', "dt:AddRow'B'\n")}),
          ({'L4', 'L5'}, {N: NIGHTOP + 'dt:AddRow(B,row)\n'}),
          ({'L4', 'L5'}, {N: NIGHTOP.replace('dt:AddRow(RULE,row)\n', '')}),
          ({'L4', 'L5'}, {M: 't.AddRow(t,n,row)\n'}),
          ({'L5'}, {M: "local JOIN='MultiplayTest_ZoneE_059'\n"}),
          ({'L5'}, {R: RECRUITER + "log('join row: MultiplayTest_ZoneE_059')\n"}),
          ({'L5'}, {R: RECRUITER.replace("local JOIN='MultiplayTest_ZoneE_059'\n", '')}),
          ({'L5'}, {M: "bpl['CreateSBZoneEvent'](bpl,15,n)\n"}),
          ({'L5'}, {M: "dt['AddRow'](dt,n,row)\n"}),
          ({'L5'}, {M: 'pc: ServerRequest_CreateActor (pc,1)\n'}),
          ({'L5'}, {N: NIGHTOP + '-- ServerRequest_\n'}),
          ({'L5'}, {NR: RUN + 'pc:ServerRequest_CreateActor(id,at,rot,false,true,0,0,0,n,false)\n'}),
          ({'L5'}, {NR: None}),
          ({'L5'}, {NK: NIKKE + "pc:ServerRequest_ItemBucketItemAdd(1,guid,FName(R.ROUND),n,0,true,false,false,{})\n"}),
          ({'L5'}, {GR: GROUP + 'pc:ServerRequest_ActorRevival(me,true)\n'}),
          ({'L5'}, {GR: None}),
          ({'L5'}, {NS: SHOP + "log('no ServerRequest_ItemBucketItemRemove here')\n"}),
          ({'L5'}, {NS: None}),
          ({'L5'}, {GP: GUN_PROBE + "pc:ServerRequest_ChangeBulletItem(pawn,FName('Bullet_Normal'))\n"}),
          ({'L5'}, {GP: None}),
          ({'L5'}, {EN: ENEMY + 'pc:ServerRequest_CreateActor(id,at,rot,false,true,0,0,0,n,false)\n'}),
          *[({'N1'}, {H: f'// {a}\n'}) for a in ('0x141ca3ea0', '0x14230B090', 'FUN_141CA5A10', '1ca5790', '1aBdd80')],
          ({'N1'}, {W: 'auto job = 0x141abdd80;\n'}),
          ({'N1'}, {SG: SEQ_CALL + '// 0x141ca5790\n'}),
          ({'N1'}, {SH: SEQ_CONST + '// RunEvent 0x141ca5a10\n'}),
          ({'N3'}, {SH: SEQ_CONST + '// FUN_141CA5790\n'}),
          ({'N3'}, {SH: '#pragma once\n'}),
          ({'N3'}, {SH: SEQ_CONST.replace('kRunZoneEvent', 'kPlaySequence')}),
          ({'N3'}, {SH: '// kRunZoneEvent\n' + SEQ_CONST}),
          ({'N3'}, {H: '// kRunZoneEvent\n'}),
          ({'N3'}, {SG: SEQ_CALL * 2}),
          ({'N3'}, {SG: 'void sbo_step_tick();\n'}),
          ({'N3'}, {WG: WORLD_CALL * 2}),
          ({'N3'}, {WG: 'void world_tick();\n'}),
          ({'N1'}, {WG: WORLD_CALL + '// FUN_141ca5790\n'}),
          ({'N3'}, {'native/src/game/objects/engine.h': '// kRunZoneEvent\n'}),
          ({'N2'}, {H: 'void StartMatchMaking();\n'}),
          ({'N2'}, {W: '// RequestMatchRequest\n'}),
          ({'N0', 'N3'}, {H: None, SH: None, SG: None, WG: None}),
          ({'N0'}, {W: None})]
for tags, change in PLANTS:
    got = scan_of({**CLEAN, **change})
    assert {v.split()[0] for v in got} == tags, (tags, change, got)

assert scan(ROOT) == [], scan(ROOT)
print('matchmaking_scan_test: ok')
