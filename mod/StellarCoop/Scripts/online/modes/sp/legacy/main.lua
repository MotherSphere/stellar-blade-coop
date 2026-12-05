-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's main.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header, the RL_ONELOOP line and the edits marked (SBO port): the UE4SS 3.x timer branch removed, zone events sent through RL_ZONE.allowed and one guarded zone_event, SP's comment that named the blueprint library's zone event function with a dot reworded.
-- main lua493 (12-03, night run, SP tidy) = lua492 + a raid's end names the raid boss fight, not a wave: a lost raid logs 'RAID boss fight lost (<why>)' instead of 'Eve died on wave 19' and its fail screen says 'Raid boss fight lost' instead of 'Reached wave 19 / 20'; a won raid's splash says 'Raid boss defeated' instead of '<tier> survived - 20 waves'. sbo-result.txt is unchanged (waves=19 or 20, kind=raid).
-- main lua492 (12-03, night run, SP tidy) = lua491 + TITLETRACE and RUNTRACE lines are written only with debugflag 'trace' (debugflags.txt). Without it they filled UE4SS.log at about 20 lines a second. AUTOTEST and beta builds no longer turn RUNTRACE on. The crash crumbs (crumbs.txt) are unchanged.
-- main lua491 (12-03, desktop Claude, SBO milestone 4 step 11) = lua490 + a raid runs: sbo v4 arms a kind=raid request like any run of its tier (the same stage, the same lock rule). At GET READY (EVE in the arena) rlRaidBegin moves the counter to the gate wave 19 and starts the final boss phase alone (PB2 of the boss rlChooseBosses drew for the tier, rlStartBossPhase through CreateSBZoneEvent; log 'RAID: tier <t> final boss <key> alone'). The stage's waves start natively only when the starter enemy dies (its EventOnDead runs RL<n>_ZE_StartWaves, a 3 s ZonePhaseEvent of RL<n>_Phase_001). While the raid runs SP's own wave phase starts are refused ('RAID: wave phase <alias> not started'), RL_AE_KillMobs is not sent because it would kill the starter (the boss bodies are force-killed instead; 'RAID: RL_AE_KillMobs not sent') and the stall guard is off. A wave phase notice during the raid means the starter died: the raid ends as a loss (log 'RAID LOST: wave phase notice <signal>'), its result says ended=fail, final=0, kind=raid and why=waves. The final boss's kill is the run's win: its result says final=1 and kind=raid. A raid records nothing in SP's menu (log 'SBO mode: raid, not counted (<kind>)'). Without kind=raid nothing changes.
-- main lua490 (12-03, desktop Claude, SBO milestone 4 step 11) = lua489 + sbo v3 reads kind= in coop-sp-request.txt (none or raid; any other value refuses the request) and writes kind=raid into sbo-result.txt for a raid request. A raid (the tier's final boss alone) is refused at the pre-hook and at ClientRestart with why=raid (log 'SBO mode: result <run> quit (raid)'): the stage's waves start natively from SP's pak and SP has no proven way to hold them, so nothing is played. spmenu v73 writes raid=<t>|<open>|<char id>|0|0|<hp>|<atk>|<name> lines for the tiers in M.RAID_BOSSES, which is empty until each raid boss's CharacterTable id is read from the game's data: no raid= line is written today. Without SBO nothing changes.
-- main lua489 (12-03, desktop Claude, SBO milestone 3 step 11) = lua488 + spmenu v72 writes SBO's world tier lines (world=1, wtier= and wboss= for tiers 1-3) into sbo-catalogue.txt. Without SBO nothing changes.
-- main lua488 (12-03, desktop Claude, SBO milestone 1 task P1) = lua487 + SBO mode arms a Boss Challenge SBO started natively from the co-op save (SP's menu never opened): the LoadMap pre-hook calls rlSboStart, which arms the run from SBO's coop-sp-request.txt (rlRunArmedBy "sbo"; tier 1-5 = that difficulty, 6 = difficulty 5 as Omega) by SBO mode's lock rule (menu.unlocked(t, true), Omega = D5 cleared, a guest on any tier), with no standalone lock (lua190) and no "collect everything" Omega gate (log 'SBO mode: start <run> tier <t> role <r>'). Refused: no request, a run with a result, a request seen at an earlier map load (rlSboSeenRun, set at every ClientRestart with SBO installed: a request left by a crash is seen at the title's ClientRestart and never arms a later load; a request left by a failed start is armed by the next load's pre-hook before that load's ClientRestart sees it, so SBO removes it after a refused start), a tier locked for a solo or a host (log 'SBO mode: start not armed (<why>)'). A refusal SBO waits for (a locked tier at the pre-hook, a stage that plays another tier at ClientRestart) writes sbo-result.txt with ended=quit and why=<locked|stage> (rlSboRefuse, sbo v2 refused_text; log 'SBO mode: result <run> quit (<word>)'). An SBO start that lands on a world outside SP's stage table (the title, a co-op save outside the stage worlds) is no run and keeps no difficulty (log 'SBO mode: map <world> is no stage world -> not a run'). Story worlds share stage names (the Xion camp's co-op save is E04, D1's stage), so SBO writes its request after its reload, right before its start. The pre-hook calls rlSboStart through pcall: an error there logs 'SBO mode: start check failed (<error>)' and the rest of the pre-hook runs. spmenu v71 writes sbo=1 and tier=<t>|<open 0/1>|BC_RL_D<t>|<name> lines into sbo-catalogue.txt (menu.init gets tiers = DIFFICULTIES). Without SBO, under AUTOTEST or with SBO's DLL off nothing changes. + task P2 (the way back to SBO): rlSboRun is true from the ClientRestart of a run map SBO's start armed until the ClientRestart of the next story map. In such a run the win sends no FinishBossChallenge zone event 32, so no results screen comes (log 'SBO mode: no finish event - SBO brings EVE back'). The death screen shows 'Returning to Stellar Blade Online', arms no 25 s auto-exit and hides the kept Exit button (its press leads to the title; the death screen hooks are off since lua99). SP's leave (ESC on the death screen) calls no FinishExistBossChallenge: it writes the quit result when the run has none yet (a death wrote fail) and waits (log 'SBO mode: leave (<why>) - waiting for SBO to bring EVE back'). The revive path fails the run (rlRunFailed, unless the death screen did) and calls no FinishExistBossChallenge. On LOBBY in passing (SBO's reload) SP's menu curtain, the Retry window and the title's census stay off. The first story map after an SBO run runs the arena census (census, full garbage collection, census): a world named like the run map, other than the loaded map's own world, is the old arena. It sets rlArenaLeaked with the RESTART REQUIRED splash (log 'SAFETY NET: the old arena (<map>) is still in memory after SBO's reload - SBO's next start is refused until a restart'). rlSboStart then refuses a fresh request with why=restart (benchflag nosafety skips it). P2 fix 1: a same-world respawn in the arena (the pawn watch's ClientRestart) is no map load: rlSboRun stays true and no census runs there. P2 fix 2: the default ClientRestart hook passes no why on every possess. The census check now compares the map load count with rlSboRunLoad (set with rlSboRun at the run map): a ClientRestart with no map load since the run map keeps rlSboRun. + task P3 (co-op over SBO's link): in SBO mode coopmenu v17 runs SP's co-op on sbonet.lua v1 (two relay files with SBO, spnet.dll never loaded). GET READY then builds no partner Eve (log 'CO-OP: partner Eve off (SBO mode)').
-- main lua487 (12-02, desktop Claude, P1 fixes of SP_FIXUP_TRIAGE Step 1) = lua486 + one mover gate (G08 fixes 1-2, G10 fix 2): rlWarpToEve gives true or false with its reason (dead, boss, skill, battle, downed, busy, move) and logs 'WARP REFUSED <tag> <class>: <why>' once per body, reason and 10 s (busy only as the crumb 'warp busy <tag>'); a busy shimmer slot (hazards v64 H.warpBusy) refuses before the move; the rim, track, gate fall, still, stray and air brings count and log only real moves; the Rusher blink goes through it (10-30 m out, 8-12 s apart, 2 s after a refusal) with a 'TIER BLINK wave <w>' count line at the next wave's count; INVISIBLE FIX logs 'kept showing' when rlRemoveAlive refuses a living enemy; sfx_warp at most once per 3.0 s (hazards v64) + Royal Guards (G15 fixes 1-4a): rlBossMatch puts RL_BOSS_EXTRA_MATCH first, so ^CH_NPC_Rael_ is RoyalGuards' pattern #1 again (lua470 keeps only pattern #1 after 20 s, which had switched off BOSS FROZEN, HP HOLD, SLIVER HOLD and the boss exemptions for the pair); every Rael of the boss batch goes into bossBodies and gets rlBossNudge; rlBiEverSkill (IsRunningSkill at any distance, never IsBattle alone) sits next to the 12 m rlBiFought (rlBiMarkFought, rlBiResetRun); on a Royal Guard wave a Rael with neither flag is nudged again at most once per 30 s with a 'BOSS ROYAL NO-ENGAGE' line instead of lua441's 40 s kill; the Royal Guard kill logs 'BOSS ROYAL FROZEN' first; BOSSDIAG shows skill=; rlBossHpProbe returns rlBossHpBar's value from one ProgressBar pass, which rlBossHpHoldTick uses on Royal Guard waves (the BOSSHP line every scan, step hold) + gate-wave counter lag (G07 cause 1, fix 1, fix 6's log): the native clear of gate wave 9 or 19 with the counter one behind moves it on through rlSkipToWave(w, why, true) (a native skip is no longer refused), which arms the boss gate through rlWatchWaveClear; a repeat start notice logs 'NATIVE PHASE START wave N again - ignored (target T)'; NATIVE WAVE COUNT tries at 2.5, 4.5 and 8.0 s through rlNativeCountable, which also counts a never-engaged unaware arrival (IS 1, not downed) and tests death with rlIsDeadNow. + STALL GUARD holders (G07 fixes 2-3): LAST STRAGGLER moves a holder only through rlWarpToEve (at most 3 accepted warps; a refused or downed body is never moved; the old 4th-try retire is gone); an accepted holder that never runs a skill 10 s after arriving as the last body gets RL_AE_KillMobs 3 times; a last body more than 12 m from Eve gets the '1 ENEMY LEFT' notice with its distance every 15 s and after 60 s the line 'LAST STRAGGLER wave <w>: <class> held the wave <s> s as the last body (<reason>)'; both kills of a living body (that far last body, an untagged holder that never fights) are an in-place rlForceKill(c, why, true) behind debugflag stragglerkill; an empty tagged scan looks again without the RL_Mob tag ('no tagged enemy, <n> untagged bodies hold the wave'); the empty-arena check runs again every 15 s instead of once per wave; the IS 1, OMEGA ZONE and FORCEKILL retire lines say 'retire refused (alive), kept' when rlRetireBody refuses a living body. + boss watchdog notices and the passive guest watchdog (G07 fixes 4 and 5b): a following guest's boss watchdog (rlCoop.follower) no longer retries or re-picks; it logs 'BOSS WATCHDOG: waiting, the host's line drives the boss (slot <n>)' once and moves its clock on; coopmenu v16 stamps rlCoopPBAt[slot] when the host's PB1 or PB2 alias comes (cleared at each run start); 60 s after that stamp with no boss (counted from the last unpause) the guest gets one 'BOSS DELAYED' notice with its log line; a boss phase held back by living wave bodies logs '<n> living wave bodies hold the arena - no retry while they live' with one 'BOSS DELAYED' notice; each rlRepickBoss give-up (re-picked twice, no pool, no other boss) shows 'BOSS DID NOT ARRIVE' (the no-pool exit now logs too). + death and gravity (G13 fixes 1-4): rlSeedEveGravBase reads Eve's real GravityScale into rlEveGravBase at run loops start (before rlFallGuard), so Moon Walker or Featherweight rolled while LOW GRAVITY is up no longer takes the lowered value as its base (x0.39 of the real gravity for the rest of the run); rlRunLastWave (set at the wave count and in rlSkipToWave, cleared by startDeathWatch) keeps the death watch on after a resetRun inside the run ('left the arena'); rlRunFailed holds the run-end half of onEveDied (record, SBO result, fail screen) with the wave from before such a reset; a same-world respawn during a run (the pawn watch passes 'respawn', rlRespawnFails) logs 'RUN FAILED: Eve respawned in the arena on wave <n>' and fails the run with no FinishExistBossChallenge; a failed ESC try no longer cancels rlDeathAutoExit's 25 s exit; 8 s after a third try with no map load rlDeathLeave frees ESC again ('death screen: 3 tries, no map load - ESC and the auto-exit work again'); the death screen puts the focus on the kept Exit button for the pad ('death screen: focus on the Exit button'). + final check: the reset 8 s after a third failed death-screen try also calls rlDeathAutoExit, so the 25 s auto-exit comes back for a pad player (gamepad parity). + polish: a confirmed run map clears rlRunLastWave; STALL GUARD keeps a far last body that ran a skill during its clock ('-> kept'); STALL GUARD's 60 s and 10 s clocks count from the last unpause; Settled 13 named constants RL_BLINK_MIN_M, RL_BLINK_MAX_M, RL_BLINK_GAP_MIN_S, RL_BLINK_GAP_MAX_S, RL_BLINK_RETRY_S, RL_NATIVE_COUNT_LATE_MS and RL_STALL_UNTAGGED_LOG_S (same values); resetRun clears the Rusher blink counts; INVISIBLE FIX logs rlRemoveAlive's error instead of '-> removed'; the death screen's Exit focus line reads HasKeyboardFocus after SetFocus ('(focus=true)'); rlBossHpHoldTick calls rlBossHpProbe through pcall; the re-pick 8 s after the 4th boss retry skips a following guest; 'BOSS DELAYED' says '1 enemy'; 'BOSS ROYAL FROZEN' says 'both Raels' only with two alive.
-- main lua486 (12-02, desktop Claude) = lua485 + SBO mode: sbo.lua (v1, next to this file) reads Stellar Blade Online's request and bought list in Mods\StellarCoop\ and writes SP's result; spmenu v70 makes the rewards an owned set (earned or bought), keeps SBO runs in their own sbo_* counts and writes the reward catalogue; with SBO installed (StellarCoop.dll there, plus "StellarCoop : 1" in mods.txt or enabled.txt in its folder with no "StellarCoop : 0" line; a BOM in mods.txt ignored) a run map arms the run SBO asked for (log 'SBO mode: armed <run> tier <t> role <r>'). The armed run's sub-boss win and clear go to the sbo_* counts (sbo_subwins_<d>, sbo_clears_<d>, sbo_final_clears; a guest's clear counts only on a tier open for them at the start); a death raises only best_<d>, as in a standalone run. The clear, the death or the next map load (a quit) writes sbo-result.txt once (log 'SBO mode: result <run> <ended>'). With SBO installed a run map SBO did not arm (a refused request, the Retry hop) records nothing (log 'SBO mode: run not armed, not counted'). SP's title entry stays hidden with SBO installed. A press on it opens nothing whichever slot has the focus (log 'SBO mode: title entry off (SBO installed)' once per map; installed() is read once per map load). SP reads SBO's <name>.tmp when <name> is missing. A failed write of SP's .tmp or a failed rename is logged with its reason ('sbo: could not write ...' or 'sbo: could not rename ...'). Without SBO nothing changes. SBO UE4SS (UE4SS v4.0.0 with SBO's UE4SS.dll: Git SHA 9a61a393, or 4c8e4f4d from SBO's tools/ue4ss_build.py) is a supported build: the log names it and the menu shows no UNKNOWN UE4SS warning (RL_UE4SS_BUILDS). The one-loop timers stay on 08a0733 only. rlBossActor is dropped with rlBoss once that boss is dead or gone: UE4SS v4 compares UObjects by address, so a body built later at the freed address matched it. A boss still alive stays. The object registry drops an invalid address and clears rlBossActor when it holds that address. The title setup reads the same per-map installed() (rlSboInstalled) with no log line.
-- main lua485 (11-13 02:35, desktop Claude, Schizo 02:28 'I want full co-op if it's busted it's busted and I'll receive bug reports') = lua484 + co-op phase 2 ON for players: the partner Eve (lua457-467 puppet, driven by the partner's 'pe' stream) is built at GET READY whenever two players are linked (debugflag coopprobe still forces it), and is hidden while no partner is linked; coopmenu v15 turns follower mode on by default (the guest's waves follow the host's phase events; debugflag nocoopfollow turns it off).
-- main lua484 (11-13 01:55, desktop Claude, Schizo 01:44 FIND GAMES closed itself) = lua483 + rlBlockedEscAt when the helper is asked for the Esc that closes a blocked start popup (coopmenu v12 ignores that Esc; it was taken as BACK).
-- main lua483 (11-13 01:40, desktop Claude, Schizo 01:36 'when I select host the boss rush menu is briefly visible before switching back') = lua482 + while a blocked start popup is being closed (Esc from the helper) the SP menu stays up (it stepped aside for ~1 s, showing the game's screen).
-- main lua482 (11-13 01:40, desktop Claude, Schizo 01:27 / 01:28: a blocked start left the game's popup up - the SP menu stepped aside and the Boss Rush warning showed) = lua481 + a blocked start popup stays invisible and is closed with a real Esc tap from the audio helper (helper v14), so the SP menu comes straight back; with coopmenu v7 the CO-OP menu's A / Cross no longer reaches the game's list at all. WAIT FOR A PLAYER says so on screen (splash + header).
-- main lua481 (11-13 01:25, desktop Claude, Schizo active test 01:20 'Selecting search for game automatically launched into the game. Likely because X/A button is bound to the same selection for the SP menu') = lua480 + the game's start popup is CANCELLED, not auto-confirmed, while the CO-OP menu is open, for 1 s after it closes, or while WAIT FOR A PLAYER holds the list (coopmenu v6 sets rlCoopPopClosedAt / rlCoopGateOn). Log 01:19:09-10: the A that picked FIND GAMES also opened the game's start popup and rlAutoStart confirmed it.
-- main lua480 (11-13 01:20, desktop Claude, Schizo active test 01:12 'Stalker is down to a sliver of health but isn't dying') = lua479 + BOSS SLIVER HOLD: a boss bar under 1.5 % (left to the game since lua476) that is still there after 45 s gets the BOSS HP STUCK kill (pulled next to Eve, RL_AE_KillMobs, 3 tries). The game finished Raven itself at 0.010 after 43 s (lua476's case), so 45 s leaves the game its chance first.
-- main lua479 (11-13 01:00, desktop Claude, Schizo active test 00:48 'The game is still dragging downed enemies toward Eve I want that disabled') = lua478 + a body counts as DOWNED (no move / warp / activate toward Eve) when it is at InteractionState 1 after it was seen standing (IS 0) in this life - before, only bodies the fight tracker had marked 'aware' counted, so a body knocked down before that mark (wave-3 Swarmer 00:42:19 moved 3.8 m at IS 1) was still pushed at Eve. Never-engaged unaware arrivals (IS 1 from the start) are still brought in. Players only; the autotest is unchanged. + hazards env.down (hazards v63: Volatile Foes blasts when an enemy goes down - Brutes never register as dead).
-- main lua478 (11-12 22:10, laptop Claude, boss cycle) = lua477 + the autotest's 4 follow-up kill pulses (250-1000 ms after 'AUTOTEST: kill wave w') stop once the wave count has moved on (D5 run 23, 21:34:10: a follow-up pulse for wave 9 landed 1 s after Tachy's boss wave 10 arrived - 'zone event w10 RL_AE_KillMobs' - and the game started phase 11 at once = the 'boss phase skipped' cases (Tachy, Royal Guards, Abaddon) were the autotest's own pulses, not a player issue).
-- main lua477 (11-12 21:45, laptop Claude, boss cycle) = lua476 + BOSS LEFT OVER leaves a boss alone when the game started the next phase within 20 s of the boss wave (D5 run 23, 21:34:10: Tachy's wave 10 and the game's phase 11 started in the same second, so she was never fought, and lua474 pooled her 30 s later - the player would have lost the boss fight; seen before with Abaddon (D1 run 1) and the Royal Guards (D4 run 20, 21:05:36)). Such a boss keeps fighting into the next waves, logged as BOSS SKIPPED BY GAME.
-- main lua476 (11-12 21:05, laptop Claude, boss cycle) = lua475 + BOSS LOW HOLD leaves a bar under 1.5 % alone (D5 run 23, 20:43:52-20:44:25: Raven sat at 0.010 for 43 s and the game finished her itself; the hold logged every 3 s because HP STUCK never acts below 1.5 %). lua475's boss pick proven 20:46:44 (Corrupter Pack: BOSS CH_M_NA_07_02, run won).
-- main lua475 (11-12 20:20, laptop Claude, boss cycle) = lua474 + the boss pick at a boss wave prefers a body of the slot's FIRST match pattern (the real boss) over its escorts (D4 boss cycle run 17, 20:00:42: the Corrupter Pack wave listed the plain CH_M_NA_07 first, it became THE boss - tier, boss look, phase test - while the real Corrupter CH_M_NA_07_02 was treated as an add; the escort then lingered as 'boss' to wave 16, BOSSPHASE STUCK 151 s).
-- main lua474 (11-12 19:15, laptop Claude, boss cycle) = lua473 with BOSS LEFT OVER reworked: RL_AE_KillMobs at the next phase start killed none of the 6 left-over bosses (18:32-19:04: Juggernaut, Karakuri x2, Stalker WL x2, Tachy); the game itself pools Juggernaut / Karakuri / Stalker WL within ~20 s (hidden at X 0 Y 0 Z 0), but Tachy fought on into wave 12 (run 23 again, 4th time). Now: a boss body still shown and in battle 30 s after the next phase started is pooled the game's way (moved to X 0 Y 0 Z 0, hidden, no collision).
-- main lua473 (11-12 18:25, laptop Claude, boss cycle) = lua472 + BOSS LEFT OVER: when the game starts the phase after a boss wave (NATIVE PHASE START w, wave w-1 a boss wave) a boss body that is still up, shown and in battle is pulled next to Eve and given RL_AE_KillMobs before the next wave spawns (Tachy as the wave-10 boss, boss cycle runs 23, 31 and its two replays: at ~5 % the game cleared her phase and started wave 11 while she fought on, unhurt by 28 pulses, into waves 11-12 until the autotest's STUCK removal at 151 s; a player would have had an unkillable Tachy alongside the next waves). Lua471's BOSS LOW HOLD proven 18:07:27 (Scarlet killed at 0.050, run went on to wave 20).
-- main lua472 (11-12 18:05, laptop Claude, boss cycle) = lua471 with BOSS LOW HOLD after 8 s in the autotest (players keep 20 s): Omega run 30 replay 17:48:13-26, Scarlet reached 0.050 and the autotest Eve was dead 13 s later although the phase test keeps her bCanBeDamaged false, so 20 s never came and the kill at the floor was never tried.
-- main lua471 (11-12 17:50, laptop Claude, boss cycle) = lua470 with BOSS LOW HOLD after 20 s instead of 45 s (Omega run 30, 17:34: Scarlet reached 0.050 and Eve was dead about 20-40 s later in all 6 D5 / Omega Scarlet runs, so 45 s never came).
-- main lua470 (11-12 17:45, laptop Claude, boss cycle) = lua469 + a boss's ESCORT classes (match patterns after the first, e.g. the Corrupter Pack's plain CH_M_NA_07) stop counting as the boss 20 s after its boss wave was counted (Omega boss cycle run 27, 17:10:16: a re-used NA_07 arriving for the game's wave 11 was taken for the Corrupter Pack boss: 'WAVE 11 ... BOSS (BOSS WAVE) blue tier', boss camera / music on a plain enemy, then WAVE 11 counted a second time 3 s later) + BOSS LOW HOLD: a boss bar sitting at 6 % or less for 45 s (small heal blips do not restart the clock) goes to the BOSS HP STUCK kill (Scarlet sat at 0.050 with a 0.150 blip in all 5 D5 / Omega boss cycle runs, which reset the 75 s HP STUCK clock every time).
-- main lua469 (11-12 16:30, laptop Claude, boss cycle) = lua468 + BOSS HP HOLD without a bar: a boss with a known phase trigger (Scarlet, Raven) whose HUD boss bar never shows gets its trigger after 75 s of fight (boss cycle run 17, D4 Scarlet: only a stance bar, 30 pulses, phase 2 never came, BOSSPHASE STUCK at 151 s; a player would have faced an unkillable Scarlet) + BOSS TO CENTRE (autotest only) leaves hidden / dead / earlier-wave boss bodies alone (every wave-20 arrival also moved and UN-HID the wave-10 boss's old body).
-- main lua468 (11-12 14:00, laptop Claude, Schizo 13:53 'check each difficulty with the gradual boss health depletion method ... additional bosses ... snags, faulty spawn points - it all must be ironed out') = lua467 + Mods\RoguelikeMode\autotest_plus.txt (extra autotest keywords, read after autotest.txt, not checked by the harness) + autotest keyword 'bosscycle': the loop runs D1..D5 then Omega and forces every boss of each difficulty's two pools in turn (slot 1 / slot 2 lists cycled together), one entry per run, position kept in bosscycle_state.txt across game restarts; BOSSCYCLE lines; the co-op puppet probe stays off in bosscycle runs.
-- main lua467 (11-12 13:50, laptop Claude, co-op phase 2) = lua466 + the puppet's locomotion by exact path (from ANIMNAMES): Proto_Idle / Proto_Walk / Proto_Jog / Proto_Run / Proto_Sprint_Run / proto_Fall_sprint, and a STATE word in each 'pe' message from the sender's own Eve (idle / walk / jog / run / sprint by speed, air while CharacterMovement falls); the puppet plays the partner's state (speed bands from the stream as fallback).
-- main lua466 (11-12 13:35, laptop Claude, co-op phase 2) = lua465 + ANIMNAMES: once per session every loaded Eve sequence whose name has idle / run / jog / walk / sprint is logged (in 1 KB lines) to pick the puppet's locomotion by name (lua465 picked P_Eve_Gun_Normal_Idle and Eve_WorldSliding_0_Run).
-- main lua465 (11-12 13:10, laptop Claude, co-op phase 2) = lua464 + the puppet is destroyed in the map-load pre-hook (with the mod's effects, BEFORE the old world goes) and on a won run (rlVictory) - lua463 launch 10 crashed on the map load at 12:51:20: the run was won at 12:51:14 but the puppet tick only stopped on rlRunOver, so the puppet was still alive and moved while the arena was torn down. + better idle / run picks (no Acc / Wall / Fly / Swim / Facial sequences; prefer names with 'Run_F' / 'Jog' / 'Idle').
-- main lua464 (11-12 13:00, laptop Claude, co-op phase 2) = lua463 + the puppet body ANIMATES ITSELF: no master pose on the body; the loaded Eve AnimSequences are listed once (ANIMLIST), and the body plays Eve's own sequence by name (SkeletalMeshComponent PlayAnimation, looping): a run loop while the partner moves (speed from the 'pe' stream), an idle loop when she stands; hair / face / accessories follow the PUPPET body (master pose). lua463 showed the autotest Eve plays no montages (she never attacks), so attacks wait for a player test.
-- main lua463 (11-12 12:45, laptop Claude, co-op phase 2) = lua462 + ANIMPROBE (debugflag coopprobe, read-only): once a second for the first 90 s of a run, Eve's AnimInstance class, its active montage (name + position), her speed and CharacterMovement mode are logged - what a remote puppet would need to play the partner's moves itself (lua462 proved the position stream: 1300 'pe' messages, 0-2 lost, 50-150 ms round trip).
-- main lua462 (11-12 12:30, laptop Claude, co-op phase 2) = lua461 + the puppet is driven THROUGH THE NETWORK when linked: every 100 ms Eve's mesh place + yaw goes out as an unreliable 'pe' message (rlCoop.sendFast -> spnet.dll; loopback echoes it), rlCoop.onMessage takes the partner's newest 'pe' and the puppet stands there (+3 m to the side, so the loopback copy is visible). COOPPROBE net lines: messages sent / received, newest age, round trip.
-- main lua461 (11-12 12:20, laptop Claude) = lua460 + COOPPROBE never touches part 7+: lua460 (body only) crashed exactly at part 7's line too, so READING the 7th skeletal component found under Eve.Mesh crashes the game (a stale entry in an attach list). The search stops at 6 parts and all 6 are built.
-- main lua460 (11-12 12:10, laptop Claude) = lua459 + COOPPROBE builds ONLY part 1 (the body, CharacterMesh0) and logs a line after the loop: lua459 crashed right after part 6 again (12:04:35), before part 7's line - narrowing it down one step at a time.
-- main lua459 (11-12 12:05, laptop Claude) = lua458 + COOPPROBE logs every part (mesh, class, owner) BEFORE touching it and builds only the first 6 parts (body, hairpin, hair, face, ponytail, earring); the 11:57:13 run crashed the game right after part 6 (9 parts found).
-- main lua458 (11-12 11:55, laptop Claude) = lua457 + BOSS COUNT honours rlBossPatSkip (Omega 11:44:57: a Royal Guard wave counted an NA_41 add as the boss on Scarlet's stage, where NA_41 is not the boss) + COOPPROBE finds Eve's mesh parts through Eve.Mesh and its attach children (K2_GetComponentsByClass gave 0).
-- main lua457 (11-12 10:50, laptop Claude, co-op phase 2 research) = lua456 + debugflag coopprobe: 3 s after GET READY a PUPPET EVE is built from plain SkeletalMeshActors (one per skeletal mesh component of Eve: body, suit, hair ...), each copying its mesh and following Eve's pose (SetMasterPoseComponent), moved every 50 ms to 3 m beside Eve - the loopback stand-in for a partner Eve driven by network position / facing; COOPPROBE lines say what worked. Destroyed when the run ends.
-- main lua456 (11-12 10:00, laptop Claude, 0.1.8 list 2 'bosses always spawn') = lua455 + BOSS COUNT: 3 / 6 / 9 s after a boss phase starts, a living boss body of that slot that no batch counted (a RE-USED boss body sends no spawn event: stress76o 09:35, Stalker as both bosses, the wave-20 Stalker came back on the wave-10 body, was never counted, the run sat on wave 19 for 300 s) is handed to the batch, which counts the boss wave.
-- main lua455 (11-12 09:50, laptop Claude, 0.1.8 list 4 'outfit unlocks without a restart') = lua454 + debugflag dekprobe: 15 s after each map load the DekCNS ModActor's own functions and properties are listed (DEKPROBE), read-only, to find a rescan it already has (DekCNS scans its .dekcns.json files once per session with LoadOutfitsWhenOpenUI=false and caches each file by path).
-- main lua454 (11-12 08:45, laptop Claude, 0.1.8 list 2 'every new spawn group starts a new wave') = lua453 + NATIVE WAVE COUNT: when the game starts its wave w and no batch has counted it 2.5 s later (a wave made only of RE-USED bodies sends no spawn event; a 1-body wave never reaches WAVE SYNC's 2-body group), the living uncounted bodies in the arena are counted as wave w now (laptop C3 08:29: game waves 3 / 7 / 12 / 17 of a D1 run had no banner).
-- main lua453 (11-12 08:30, laptop Claude, co-op C3) = lua452 + autotest.txt keyword 'tier<N>' (tier1..tier5): the autotest loop always opens that difficulty (C3 coopecho loopback runs D1; handoff 0750 section 2).
-- main lua452 (11-12 08:15, laptop Claude) = lua451 + desktop's coopnet1 hook: co-op on Survival Protocol's own networking (coopmenu.lua + spnet.lua + spnet.dll, no StellarCoop); the lua392-396 StellarCoop bridge block is gone.
-- main lua451 (11-12 08:10, laptop Claude, passive grind fixes) = lua450 + every run after the first in a game session gets its arena load-in again (rlRunOver from the last run stayed true until the run loops started 8 s in, so the load-in stopped on its first tick: no placement, no GET READY, Eve left on the ramp 44 m out, wave 1 missed) + WAVEGAP no longer measured from the last run + rlRescueTick passes no false to valid() + VALID non-object logs up to 5 callers.
-- main lua450 (11-12 07:15, laptop Claude, passive grind fixes) = lua449 + valid() returns false for anything that is not a UObject (TRYERR main.lua:657 'attempt to index' 150-950 times per 30 s, 7800 per session: o:IsValid() on a non-object) and logs the first caller once (VALID non-object).
-- main lua449 (11-12 06:35, laptop Claude, boss phase round) = lua448 without Elder's phase trigger: 06:15:31 RL_AE_ElderPhase2 fired during her normal 40 s hover hold (bar 0.700) and after the return she stuck at 0.610 until the kill; without it (lua438-447) she fought on down to 10 %. Scarlet: RL_AE_ScarletPhase2 WORKS (06:19:54 and 06:28:20: hold 0.600 -> 0.50 -> 0.20 -> 0.10 -> 0.05, phase 2 fought out).
-- main lua448 (11-12 06:10, laptop Claude, boss phase round) = lua447 + (1) the player path may move a boss for BOSS PHASE RETURN / BOSS FROZEN / BOSS HP HOLD (rlEnemyMoveBlocked refuses every boss move outside the autotest, so for players these pulls - and Elder's return - did nothing); (2) BOSS HP HOLD / BOSS FROZEN name and pull only the CURRENT wave's boss bodies (06:00:58 Raven's hold fired RL_AE_ScarletPhase2 because the wave-10 Scarlet body was first in the list; 05:52:24 Elder's hold was reported as CH_NPC_Rael); (3) BOSS PHASE RETURN tries Eve's side, the arena centre and the spawn point and logs whether the teleport took (05:52:30-33 four returns in 4 s did not stop Elder falling).
-- main lua447 (11-12 05:45, laptop Claude, boss phase round) = lua446 + BOSS HP HOLD actually finds the bar (its full name is ...WB_MainHUD_EnemyInfo.WidgetTree.ProgressBar_HP, lua445 looked for 'EnemyInfo.ProgressBar_HP' and never matched: 05:29-05:39 Scarlet and Raven held at 0.600 for 150 s with no HOLD line) and reads it at most every 3 s (the scan cost 26-30 ms per idle-watch tick).
-- main lua446 (11-12 05:15, laptop Claude, boss phase round, data1111g) = lua445 + BOSS FROZEN tries the boss's phase-2 trigger first (RL_AE_ScarletPhase2 / RL_AE_RavenPhase2 / RL_AE_ElderPhase2 from data1111g) and gives it 25 s before the kill: Scarlet has no big HP bar, so her freeze on her spot is the only sign of her hold (desktop 05:30).
-- main lua445 (11-12 04:55, laptop Claude, boss phase round) = lua444 + BOSS HP HOLD (native phases, player path + phase test): the boss bar (WB_MainHUD_EnemyInfo.ProgressBar_HP) is read every idle-watch tick; a boss alive in a boss wave whose bar has not moved for 30 s fires RL_AE_<boss>Phase2 if the data has it (asked of desktop; harmless if absent), and after 75 s it is pulled next to Eve and given RL_AE_KillMobs. 04:45-04:47 Raven's bar sat at 0.600 for 140 s and 25 pulses (a 60 % immortal hold waiting for M_Raven_PhaseChange) = the Nexus Raven freeze; Elder holds 40 s while hovering at her spot, so 75 s.
-- main lua444 (11-12 04:35, laptop Claude, boss phase round) = lua443 + BOSSHP logs only the HP bars (names ending ProgressBar_HP*) except Eve's PlayerInfo bar, all of them: 04:18-04:27 Scarlet / Raven have no big EnemyInfo boss bar (Scarlet is Rank_Elite) and their small EnemyStateBar HP bar was cut off by the 8-entry cap behind the shield pips.
-- main lua443 (11-12 04:15, laptop Claude, boss phase round) = lua442 + BOSSHP probe in the phase test: SBCharacter has no HP field reachable from Lua, so every BOSSPHASE step reads the HUD's progress bars (ProgressBar.Percent) whose path names Boss / HP / Gauge / Shield and logs them (desktop 04:10: does Scarlet's / Raven's HP stop at a floor (Immortal hold) or never move (effect not landing)?).
-- main lua442 (11-12 01:15, laptop Claude, boss phase round) = lua441 + phase test ENGAGE: Eve goes to the boss (4 m away) when it stands more than 15 m off, at most every 20 s, like a player walking up (01:07-01:13 with Eve standing at the spawn point Scarlet and Raven walked to their own spot near X 0 Y 1850, 25-28 m from Eve, and stood there; 30 pulses never took them down - a boss that has disengaged may reset).
-- main lua441 (11-12 01:05, laptop Claude, boss phase round) = lua440 + BOSS FROZEN for the Royal Guards no longer needs each Rael to have been seen fighting next to Eve: 40 s into the wave, out of battle + still is enough (00:59:38-01:00:58: both Rael at 0 HP and out of battle 80 s, one never came within 12 m of the standing Eve, so its 'fought' flag never set and the net never fired).
-- main lua440 (11-12 00:50, laptop Claude, boss phase round) = lua439 + the phase test also stops the autotest teleporting Eve around while a boss is up (00:43:01-00:45:25 Raven stood still 142 s at X -65 Y 1840 while Eve was jumped between the spawn point and far bodies every few seconds; a boss chasing a teleporting Eve is no test of a player fight).
-- main lua439 (11-12 00:40, laptop Claude, boss phase round) = lua438 + BOSS FROZEN for the Royal Guards no longer needs them near Eve (00:31:07-00:32:42: both Rael out of battle at 0 HP for 95 s, but one always 28-31 m from Eve, so the 25 m rule never let it fire).
-- main lua438 (11-12 00:25, laptop Claude, boss phase round) = lua437 + BOSS PHASE RETURN: a boss that left the arena after being in it is left alone while it hovers (movement mode 5 = its phase-change sequence) and brought back next to Eve the moment it starts to fall (mode 3) far out. 00:19:20-00:20:00 (lua436): Elder's phase change puts her at her home-map spot X -51055 Y -38031 Z -1067 (669 m out) hovering 40 s, then she fell through the world (Z -35107); lua435's 3 s rescue moved her mid-sequence and froze her. Autotest final-boss removal 200 s under the phase test (was 75).
-- main lua437 (11-12 00:20, laptop Claude, boss phase round) = lua436 + BOSS FROZEN for non-Royal-Guard bosses needs the boss to keep the same spot (< 1.5 m) for the whole 12 s, not only rlStillFor (00:11:01 Scarlet was killed mid-fight: 'still 16s' while dashing 12-32 m around Eve); the entrance shield's timer leaves Eve unhurtable while the phase test owns a boss wave.
-- main lua436 (11-12 00:15, laptop Claude, boss phase round) = lua435 + BOSS PHASE-CHANGE FIX: BOSS RESCUE no longer grabs a boss that was already in the arena (shown, inside the radius) this wave until it has been hidden / out for 90 s. 00:07:19 data1111f phase test: Elder Naytiba's phase change takes her to X -51055 Y -38031 (669 m out, hidden, movement mode 5); BOSS RESCUE pulled her back to the spawn point 3 s later and she froze there (InteractionState 0, never moved again, bars locked) = the Nexus phase 1->2 hang (Y0DASTICH 11-09: Elder / Scarlet always, Raven often). Arrival rescues (never in the arena yet) are unchanged.
-- main lua435 (11-12 00:05, laptop Claude, boss phase round) = lua434 + the phase test leaves the boss alone: no autotest pull of boss bodies and no phase-test pull (RL_AE_Dmg10 targets every RL_Mob, near or far). 23:47-23:49 Scarlet 'froze' for 30 pulses at the autotest's pull spot (55 autotest pulls, 'fought after NEVER', d 5 m / yaw 44 fixed) and Elder was 643 m out at pulse 5 (X -51055 Y -38031) and pulled back: a pull in the middle of a boss's phase change is the suspect - BOSS RESCUE does the same for players (hidden or > arena radius for 3 s).
-- main lua434 (11-11 23:55, laptop Claude, boss phase round on data1111f) = lua433 + (1) BOSS FROZEN for the Royal Guards only once they are out of battle (23:40:28 data1111f phase test: the Rael pair fought ~10 pulses = 100 % HP, then IsBattle false and stood 3 m from Eve for 95 s = the Nexus 'sore losers'; standing still while still fighting must not count) and the boss idle watch also runs under the autotest phase test so the grind proves BOSS FROZEN; (2) phase test keeps Eve unhurtable while it owns a boss wave (23:44:19 Elder killed the idle autotest Eve at pulse 10).
-- main lua433 (11-11 19:45, laptop Claude, Nexus round) = lua432 + VOICE HELPER AT BOOT (Schizo 19:4x 'start it at game boot'): the audio helper (io.popen start wscript launch.vbs) starts 4 s after the mod loads instead of when the Survival Protocol entry is used. Its console window took focus from the fullscreen game at the SP menu (Y0DASTICH 11-09: screen grey, game minimised, menu input half dead). debugflag 'helperondemand' = old behaviour.
-- main lua432 (11-11 20:00, laptop Claude, Nexus round) = lua431 + (1) BOSS FROZEN (native phases): a boss that fought and then stands still next to Eve (Royal Guards 4 s - Y0DASTICH 11-09 'sore losers' at 0 HP; other bosses 12 s - Elder / Scarlet / Raven freezing at the phase change with locked bars) is pulled next to Eve and given RL_AE_KillMobs (the kill the victory clear uses; at 19:19:21 it took the Rael pair and the native clear came at once); up to 3 tries 6 s apart, never cloakers (NA_13 / NA_39); (2) BOSS ENTRANCE SHIELD: Eve can't be hurt for 6 s after a boss arrives (Karakuri / Scarlet firing their biggest attack during the entrance); (3) the autotest boss phase test only with keyword 'phase' (RL_AE_Dmg10 did nothing to the Rael pair: 29 pulses, 151 s).
-- main lua431 (11-11 16:50, laptop Claude, Omega grind round 2: boss phases) = lua430 + AUTOTEST BOSS PHASE TEST: under 'omega' (unless 'nophase') a boss wave is no longer killed at once by RL_AE_KillMobs - the boss is worn down with RL_AE_Dmg10 pulses (10 %, every 3 s, pulled next to Eve when >12 m away) so its phase 1->2 change really happens; BOSSPHASE lines log every step; a boss still up 150 s after its first pulse = 'BOSSPHASE STUCK' (Nexus Y0DASTICH 11-09: Elder Naytiba / Scarlet always, Raven often freeze at the phase change, Royal Guards stand at 0 HP), then the old kill pulse takes over so the grind goes on; autotest give-up 300 s under the phase test.
-- main lua430 (11-11 16:10, laptop Claude, Omega grind) = lua429 + OMEGA ROYAL GUARDS: on Omega (arena nk) the Royal Guard Pair is only its CH_NPC_Rael bodies; the generated match ^CH_M_NA_41_Blueprint is skipped there (Omega's wave rows carry NA_41 Revenants: at 15:58:57 re-used NA_41s arriving with the boss phase were counted as WAVE 10 + 'BOSS', the real pair came 4 s later as WAVE 11 and wave 11 was counted 4 times).
-- main lua429 (11-11 16:00, laptop Claude, Omega grind) = lua428 + SPAWNPOINT PROBE: once per game session, 12 s into an Omega run, every actor whose name or class says 'spawn' / 'zone' / starts 'NK_' is logged with X/Y/Z and its distance from the Omega centre (desktop 15:50: look for a named spawn point inside the arena = the clean fix for the far stage-point spawns); Tachy stateOf() IsSimulatingPhysics gets its bone-name argument (TRYERR main.lua:10508 ~36/min).
-- main lua428 (11-11 15:36, laptop Claude, Omega grind) = lua427 + the 'omega' autotest never ends the grind as 'ALL UNLOCKS COLLECTED' (open_tiers '6 all' made launch 1 finish at the title in 79 s).
-- main lua427 (11-11, laptop Claude, Omega grind per HANDOFF_CLAUDE_LAPTOP_2026-11-11_1525_SP_omega_grind.md) = lua426b + autotest.txt keyword 'omega': the autotest loop always opens Omega (row 6) instead of the lowest unfinished difficulty; the autotest now runs the PLAYER native-phase path (rlATOld() = AUTOTEST and not RL_NATIVE_PHASES replaces the AUTOTEST exemptions on the native gates, stall/still/stray watches, insist track, OMEGA ZONE, rlRetireBody) and its stall census no longer kicks phases or resyncs under native phases (handoff: the harness and autotest must not start phases).
-- main lua426b: the stall guard no longer starts the next phase itself (it doubled waves); hidden pooled bodies (parked at the Omega stage spawn point) are never counted, pulled in or warped.
-- main lua425b: a pooled body that is up again (IS 0 + AI) after a zero-HP notice counts as alive (it was hidden / shown every 2 s: the invisible enemy).
-- main lua425: LAST STRAGGLERS - with 2 or fewer enemies left, one 12 m+ out and still 4 s is teleported to Eve (3 tries, then retired).
-- main lua424: no 'surge' - a new batch after a cleared wave is always the next wave (missed phase notices are filled in).
-- main lua423 (e): Omega arrivals left at the stage entrance are pulled in after 1 s; a second spawn group inside a wave is announced (WAVE n - SURGE k); Omega enemies standing 20 m+ out (stage entrance / Scarlet trigger zone) are moved in with a shimmer; the stall guard never drags a body (IS 1 for 20 s -> vanishes in a shimmer); an empty arena moves on after 4 s (was 10).
-- main lua422: round-1 fixes - STALL GUARD (alive enemies stuck unaware are brought to Eve and woken, retired after 45 s;
--   an empty arena the game still waits on moves the run on), arena intro replays (Scarlet's entrance trigger) put Eve back,
--   Tachy rises inside a light pillar + warp shimmer.
-- main lua421: round-1 test kit - testboss.txt forces the boss picks; debugflag bosstrace logs boss state every second,
--   the boss's own show events, zone events and mod moves during boss waves (BOSSTRACE lines). No gameplay change.
-- main lua420: saved SP music and added-sound presets, menu-only V/B controls.
-- main lua419: eliminate recurring music scans, isolate audio and start arena music early.
-- main lua418: music-only bus ownership and retryable inactivity recovery.
-- main lua417: native corpse notices, protected rescue, recovery countdown and audio isolation.
-- main lua416: engaged regular enemies cannot be rescue-warped.
-- main lua415: native boss completion, compact Tachy notices and wandering enemy wake.
-- main lua414: bound inactive rescues to active wave enemies and suppress failed warp effects.
-- main lua413 (2026-11-04): fast inactive-enemy rescue, dead-body cleanup, native final-boss completion.
-- main lua412 (2026-11-04): native wave phase signals; no live retirement; D2 spawn placement; boss gate waits for native clear.
-- main lua411 (2026-11-04): native zero-health knockdown, 20-second recovery, full heal and explicit down/back animation notices; no respawn.
-- main lua410 (2026-11-04): both Tachy AI target markers; roster tentacles hold wave/boss clear; phase arrays fixed in data1104b; D2 dig variant replaced.
-- main lua409 (2026-11-04): proactive Tachy combat; safer wave clear/reuse; earlier arrival sync; manual results exit; frame-locked boss camera.
-- main lua408 (11-01 19:30, desktop Claude, Schizo 19:13 'down and back back to back ... went down during the boss, wasn't getting up,
-- sliding around') = lua407 + Tachy is never killed (data 1101x keeps Immortal_Infinite: a killed Tachy can't be told apart or brought
-- back); TACHY IS DOWN / BACK follow the game's own knockdown (movement off 3 s+ / on again); no hide / respawn / revive timer.
-- main lua407 (11-01 19:10, desktop Claude, Schizo 18:49 'Stalker went invisible before it was defeated and next wave triggered') =
-- lua406 + BOSS DEFEATED-IDLE never for the cloakers (Stalker CH_M_NA_13, Abaddon CH_M_NA_39) + Tachy: collision is no down signal
-- and a revive never hides / respawns her (she gets up where she is once her movement is back).
-- main lua406 (11-01 19:00, desktop Claude, Schizo 18:48 'it said Tachy was down but she didn't go down') = lua405 + a down signal
-- (dead test / movement off / collision off) must hold 4 s without a break (they flip for a moment during her moves).
-- main lua405 (11-01 18:55, desktop Claude, Schizo 18:45 'the waves aren't triggering correctly and taking way too long') = lua404 +
-- 'engaged with Tachy' only for ACTIVE enemies (InteractionState 0) or a boss: lua402 also shielded limbo bodies (IS 1, in battle) that
-- Tachy had been walked up to, so the limbo rules never cleared them (wave 2 held 65 s).
-- main lua404 (11-01 12:45, desktop Claude, Schizo 12:35 'it said Tachy is down when she got hit and then she disappeared even though she
-- wasn't down') = lua403 without the stillness down test (it fired next to a limbo enemy): down = dead test, movement mode 0 or capsule
-- collision off; TACHYSTATE line every 5 s (IS / os / battle / controller / movement / collision / speed / physics).
-- main lua403 (11-01 10:50, desktop Claude, Schizo 10:37 'tachy gets downed way too easy. doesn't get back up. and slides around the
-- ground in a downed state') = lua402 + Tachy DOWN also = not moved 1 m for 5 s with an enemy within 5 m (a fallen Tachy keeps IS 1 and
-- her controller) + no idle walk while an enemy is within 5 m of her (it dragged the fallen body) + pairs with data 1101w (HP 12000).
-- main lua402 (11-01 10:30, desktop Claude, Schizo 10:13 'so just fix the problems') = lua401 + ENGAGED WITH TACHY: enemies in battle
-- within 8 m of Tachy are not still / limbo / defeated-idle and aren't pushed at Eve (Abaddon was hidden as 'beaten' while he fought
-- her) + BOSS FIRST CONTACT: no Tachy mark and no idle walk to the boss until it has gone for Eve (or 12 s), so the boss bar comes.
-- main lua401 (11-01 10:20, desktop Claude, Schizo 10:07 'she should be waking up and actively seeking targets on her own') = lua400
-- + the idle nudge searches the whole arena (90 m, bosses too) after 2.5 s still, every 3 s.
-- main lua400 (11-01 10:15, desktop Claude, Schizo 10:04 'start of wave 4 tachy is just standing there' + 10:05 'her health seems much
-- too high') = lua399 + Tachy IDLE NUDGE (still 4 s with a wave enemy within 30 m -> focus + walk to it) + pairs with data 1101v
-- (RL_N_TachyAlly HP 4500 / shield 800 / attack 900, was 102362 / 5860 / 2600).
-- main lua399 (11-01 10:05, desktop Claude, Schizo 09:58 'it immediately said she was down and she disappeared' + 'she was attacking
-- but she was invisible') = lua398 + Tachy's down test is the enemies' dead test only (a living Tachy stands at InteractionState 1;
-- lua398 called that down after 3 s and hid her live body) + if no fresh body comes after a revive, the old body stands back up.
-- main lua398 (11-01 10:20, desktop Claude, Schizo 09:46 'ok go ahead and build it') = lua397 + TACHY PARTNER downed / revive
-- (25 s alone, 6 s with Eve within 4 m) + T on the SP menu turns her on / off (tachy.txt) + data 1101u (RL_N_TachyAlly: no
-- Immortal_Infinite, no Off_HUD). Needs spmenu v65 (menu.tachyHint).
-- main lua397 (11-01 10:00, desktop Claude, Schizo 06:26 'Optional cpu controlled co-op partner. Let's make it Tachy') = lua396 +
-- TACHY PARTNER test 1 (end of this file): the game's ally Tachy (N_TachyNPC, data 1101t row {prefix}TACHY_E_CharS_001) joins at
-- wave 1 when Mods\RoguelikeMode\tachy.txt says "on"; RL_TA_Tag marks the enemies for her brain; 25 m leash.
-- main lua396 (11-01 04:15, desktop Claude, Schizo 04:03 'a popup so you can just select a player to invite to game rather than
-- having to type in and search for them') = lua395 + H on the SP menu opens an invite popup (spmenu v64): Steam friends in
-- Stellar Blade first, then online ones, numbered; 1-9 sends Steam's invite straight to that friend through Online's new
-- 'invite <SteamID>' (Online hosts first when there is no lobby). Needs Online's DLL with the online lines (stellar-blade-coop
-- branch sp-friend-invite); an older DLL keeps the old H (host + Steam's overlay invite dialog). coop v3.
-- main lua395 (11-01 03:50, desktop Claude, Schizo 03:21 'getting this error' + 03:43 'still playing the music after I left the game') =
-- lua394 + the AUDIO HELPER NOT RUNNING warning clears once musicpos.txt moves (the helper had started after the 12 s check);
-- spmenu v63 (M.warn(nil)); announcer helper v10 stops the music within ~1 s of the game closing.
-- main lua394 (10-31 21:45, desktop Claude, Schizo 21:29 'it should automatically detect friends that own stellar blade') = lua393 +
-- the menu's co-op line lists the Steam friends playing Stellar Blade now (hosts first; Steam does not tell who owns it) from
-- Online's new ingame status lines; J joins the hosting friend shown (join <lobby>), K picks the next host. Older Online DLL:
-- the old H / J line.
-- main lua393 (10-31 21:35, desktop Claude, Schizo 21:28 'J doesn't seem to do anything': J worked - Online answered 'no friend
-- is in a Stellar Blade lobby' - but nothing showed: co-op messages and Online's notices now show on our menu's header line
-- for 5-6 s; the splash was hidden under the menu) = lua392.
-- main lua392 (10-31 16:40, desktop Claude, Schizo 16:18 'let's work on adding the survival protocol co-op mode') = lua391 + CO-OP
-- PHASE 1 (coop.lua, end of this file): H / J / L on our menu host / join / leave a Stellar Blade Online session; linked, the
-- host's Start moves the guest's menu onto the same difficulty, both runs use the host's bosses, PARTNER READY when both are
-- in the arena; debugflag coopfollow = Phase 2 follower test (the guest starts only the host's phase events); nocoop = off.
-- main lua387 (10-31, desktop Claude, Schizo 15:16 '12 seconds is way too long') = lua386 + BOSS DEFEATED-IDLE after 4 s still (was 12 s).
-- main lua386 (10-31, desktop Claude, Schizo active test 15:12 'it just hangs after the royal guard pair are defeated - they both stand there doing nothing') = lua385 + BOSS DEFEATED-IDLE: on a boss wave 20 s+ old, boss bodies that all stood still 12 s+ within 25 m of Eve count as beaten (warp out; wave 10: next phase started; final: victory); BOSSDIAG every 10 s; debugflag nobossidle.
-- main lua385 (10-31, desktop Claude, Schizo active test 15:00 'downed enemies were being sucked towards Eve') = lua384 + downed enemies (were fighting, now IS 1) are never warped or limbo-woken in player runs, wherever they lie (debugflag bringdowned = old).
-- main lua384 (10-31, desktop Claude, Schizo active test 14:54 'D4 drops Eve in already hurt') = lua383 + Eve gets the game's full-HP event when the arena load-in puts her on the floor and again 4.3 s later (after the damage shield).
-- main lua383 (10-31, desktop Claude, Schizo active test 14:49 'lag between waves reduced further', 'took too long to trigger the complete screen') = lua382 + next wave after 0.5 s empty (was 1.5-2 s), from 4 s after the count (was 6 s), EARLY KICK from 8 s (was 12 s); finish event 1.5 s after PROTOCOL COMPLETE (was 3.5 s).
-- main lua382 (10-31, desktop Claude, Schizo active test 14:20-14:22 on UE4SS 1.3: invisible stuck enemies waves 3-4, an invisible enemy held wave 6; pad X did nothing on the title) = lua381 + removed living enemies are killed instead of hidden alive (carryover, leftover clear, zombie, resync, hold release); INVISIBLE FIX checks the mesh too and kills a body it cannot show after 3 tries; HOLD WATCH from 30 s, release after 45 s incl. holders not drawn for 8 s; title press hook on by default on 1.3 (debugflag noslothook).
-- main lua381 (10-31, laptop Claude, loop grind 18 check 20:16 UTC: 5/5 wins, 0 give-ups; dead time 4-6 s via fast kick = 1.5 s empty + ~3 s for the kicked phase to spawn) = lua380 + EARLY KICK: when one live body is left in the arena (none outside the wave) and the wave was counted 12 s+ ago, the next phase is started as if the arena were empty (its wave lands as the last one falls; the straggler is swept with the new count). debugflag noearlykick switches it off.
-- main lua380 (10-31, laptop Claude, grind 17 check 19:41 UTC on lua379: 0 give-ups, the second-kick resync worked; wave 8 -> boss 1 still took ~20 s (kick, 12 s hold, resync, boss) and the pre-boss wave 9 got WAVE FLOOR top-ups after the boss phase had already started) = lua379 + re-kick / resync hold 8 s (was 12 s; a kick that works brings its wave in 2-6 s); no WAVE FLOOR on the wave before a boss.
-- main lua379 (10-31, laptop Claude, grind 17 launch 9 GIVE-UP at wave 8: every fast kick re-ran phase 008, which only handed back recycled wave-8 bodies (never counted as a new wave); their arrival reset rlLastBatchAt, so the 8 s FAST RESYNC was cancelled each time and the kick repeated every 30 s until the 150 s give-up) = lua378 + a wave already kicked once that still has no new count is resynced (skipped ahead) instead of kicked again, and the re-kick hold is 12 s (was 30 s).
-- main lua378 (10-31, laptop Claude, grind 17 launch 7 GIVE-UP: wave 1's two NA_03 (InteractionState 1) were 'retired unkillable' by the autotest after 3 pulls; retiring only hides a body, the game still counted them alive, its phases never advanced - 9 stall resyncs brought nothing, 362 s to the give-up) = lua377 + FORCE KILL: before the autotest retires an unkillable body it is given lethal damage the engine's own way (GameplayStatics ApplyDamage) and only retired if it is still alive 1 s later (FORCEKILL log line); the stall census does the same for live bodies outside the counted wave; AUTOTEST GIVE-UP after 150 s (was 360 s).
-- main lua377 (10-31, laptop Claude, grind 17 check 18:31 UTC on lua376: one 9 s dead time - after the fast kick at wave 7, 3 live outsiders 4 m from Eve held the game's next wave; the leftover clear sat behind the 30 s 'kicked recently' return and never ran) = lua376 + the leftover clear runs before that return and may clear again later in the same wave.
-- main lua376 (10-31, laptop Claude, Schizo 10:52 'get the wait time down to almost nothing'; grind 17 lua374/375: dead time after a wave went down still 7-8 s via fast kick and 7-11 s via stall kick - the autotest's kick rules waited up to 20 s after the count for unknown / timer phases) = lua375 + one rule for players and the autotest: the next phase starts once the arena has been empty 1.5 s and the wave was counted 6 s+ ago (was players 4 s / 10 s, autotest up to 20 s); debugflag autokick = the old autotest rules.
-- main lua375 (10-31, laptop Claude, Schizo 10:54 'every wave 1 always starts with a single enemy ... Wave 1 should be an actual wave, same as the rest'; the data's early waves are 1-2 bodies: average counted size wave 1 = 1.0, 2 = 1.1, 3 = 1.9, 4 = 1.4) = lua374 + WAVE FLOOR: 3 s after a non-boss wave is counted, if fewer than RL_WAVE_FLOOR_EARLY (4, waves 1-3) / RL_WAVE_FLOOR (3, later) of its bodies are up, fresh enemies are added (the Splitter's spawn rows) at the arena gates in the warp shimmer and join the wave. debugflag nofloor switches it off.
-- main lua374 (10-31, laptop Claude, Schizo 10:47 'Crawlers are still surviving between waves' + photo wave 8: the game's timer sends a wave every ~10 s, the autotest kill fired every 5 s, leftovers piled next to Eve until the carryover sweep 1.5 s after the next count) = lua373 + carryover sweep 0.3 s after a count (was 1.5 s); leftover clear as soon as the counted wave is down (0.5 s, was 3 s); boss gate holds an outsider at most 3 s (was 8 s); autotest kill pulse every 2.5 s (was 5 s).
-- main lua373 (10-31, laptop Claude, grind 17 check 17:06 UTC: 16 zombie swaps fired, but every replacement (and every Splitter child on a re-used body) stayed on the spawn point - the batch's reserve used up the job's one slot, so the placement found no job) = lua372 + a split / swap job keeps a separate placement count (a child is still moved to its spot after the batch reserved it), and a placed child is sent at Eve at once.
-- main lua372 (10-31, laptop Claude, Schizo 09:51 'make the mode work however we can ... deleting zombie enemies and swapping them for new ones') = lua371 + ZOMBIE SWAP: an enemy the zombie watch removes is replaced by a fresh one that arrives next to Eve in the warp shimmer (the Splitter's spawn rows; at most 3 per wave, none on boss waves); the unused enemy-ID / targeting experiments of lua359-369 removed.
-- main lua371 (10-31, laptop Claude, grind 16 launch 11 title crash 3 s after the post-run full garbage collection) = lua370 + after that GC request every cached title / menu widget is dropped and the title setup waits 2 s.
-- main lua370 (10-31, laptop Claude, grind 16: 25 s / 13 s stalls - the next wave came as recycled bodies the batch never received) = lua369 + a recycled body is handed to the wave batch itself.
-- main lua368 (10-31, laptop Claude, grind 16: boss gate held 26 s by an enemy outside the counted wave) = lua367 + BOSS GATE: such an enemy holds the boss at most 8 s, then fades out.
-- main lua367 (10-31, laptop Claude, grind 16: wave 8 down, 2 outsiders held the next wave 25 s) = lua366 + LEFTOVER CLEAR: wave down + outsiders still up 3 s later -> faded out.
-- main lua365 (10-31, laptop Claude, Schizo 07:27 crawlers surviving between waves / wave-20 hang / teleport spam) = lua364 + CARRYOVER SWEEP (earlier-wave enemies fade out 1.5 s after a new wave is counted), the final boss is a visible in-arena body, BOSS RESCUE (a hidden / far boss is brought next to the spawn point, 3 tries then removed), autotest final-boss failsafe at 75 s.
-- main lua364 (10-31, laptop Claude) = lua363 + diagnostic probes only with debugflag diag (they raised script errors).
-- main lua363 (10-31, laptop Claude, grind 16 wave 15 -> 17 gap 61 s) = lua362 + the zombie watch covers every wave body wherever it stands; a resync removes idle bodies instead of being refused by them; a refused merge resync is retried every second; a known merge phase resyncs at once on a stall; players: next phase after the arena is empty 4 s (was 6 s).
-- main lua362 (10-31, laptop Claude, grind 16 run 4) = lua358 + in the AUTOTEST a half-down body no longer holds off the zombie watch (players keep the finisher window). (lua359-361: read-only diagnostics, removed in lua372.)
-- main lua358 (10-31, laptop Claude, grind15 totals: the wave 19 -> final boss gap was still 12-45 s in D4/D5/Omega - the boss gate waited on an uncounted crawler (NA_29) that the autotest's kill can't kill, and its pull only starts 15 s after the count) = lua357 + AUTOTEST ONLY: on the wave right before a boss the pull / retire of what the autotest can't kill starts 5 s after the count (was 15 s). Players unaffected.
-- main lua355 (10-31, laptop Claude, grind15 run 1: the grind-14 AI probes still ran once per launch and threw 10 TRYERRs inside UE4SS calls (nullptr UFunction / property method) - a suspected crash path on 1.3, and nothing left to learn from them) = lua354 + every AI probe (AIPROBE2/3/5, STEALTHCMP, STANCE) only with debugflag diag; LIMBO WAKE lines no longer read the MetaAI stance.
-- main lua354 (10-31, laptop Claude, Schizo 02:48 "no more jank ... premium quality ... polished to a professional sheen") = lua353 + a zombie never just blinks out: it phases out inside the warp shimmer (hazards warpFx, capped like every warp) and is retired 0.3 s later, inside the effect - the same look as an enemy warping in.
-- main lua353 (10-31, laptop Claude, Schizo 02:43 "All enemies must be woken up almost immediately or removed. No stalled/zombie enemies on any wave ever") = lua352 + ZOMBIE WATCH (players and autotest): every 1 s, a live non-boss enemy in the arena that is IDLE (never engaged and unaware 4 s+, or force-activated and still not moving / not in battle) for RL_ZOMBIE_S (6 s) more is removed (the mod's retire: hidden, no collision, AI off); ACTIVATE (2 s) gets it moving first in ~40 % of cases. Downed bodies Eve fought keep their finisher window. A ZOMBIE line per removal; debugflag nozombie switches it off.
-- main lua352 (10-31, laptop Claude, grind14 final Omega runs: with the character's behaviour tree restarted, ACTIVATE brought only 7 of 52 into battle - worse than without it (lua345-350: 23 of 55)) = lua351 with the brain restart OFF by default (debugflag brain turns it on). Recommended build after grind 14.
-- main lua351 (10-31, laptop Claude, AIPROBE5: the behaviour tree lives on the CHARACTER (SBCharacter.BrainComponent = SBBehaviorTreeComponent), not on the controller - lua339/340 looked on the controller) = lua350 + ACTIVATE also restarts the enemy's own behaviour tree (BrainComponent:RestartLogic, else RestartTree); the ACTIVATE result line says whether the restart ran. debugflag nobrain switches the restart off.
-- main lua349 (10-31, laptop Claude, grind14 D5: wave 10 gap now 4 s, but wave 19 -> final boss still 39-40 s: the boss gate waits on uncounted crawlers (NA_29_Var2, InteractionState 0) that the autotest's kill effect can't kill and its pull never reached) = lua348 + AUTOTEST ONLY: the autotest pull / retire also takes uncounted live enemies in the arena (not only counted / adopted bodies). Players are unaffected (they kill crawlers themselves).
-- main lua347 (10-31, laptop Claude, grind14 D4 launch 7: 39-42 s before each boss - BOSS GATE waited on crawlers (NA_29_Var2) that never fight; under the autotest a limbo body held the gate with no time cap, and a force-activated body (InteractionState 0, standing still) counted as a fighter) = lua346 + the boss gate skips idle unaware / force-activated-but-still bodies (rlLimboIdle) and the RL_GATE_LIMBO_S (5 s) cap on limbo bodies applies under the autotest too.
-- main lua346 (10-31, laptop Claude, Schizo 01:20 "I don't like how under enemies sighted it only lists size/speed variations. These types should each be distinct in other ways and given a more interesting, distinct description for each") = lua345 + (1) ENEMIES SIGHTED shows what each tier DOES (its ability), not its size / speed numbers; (2) Swarmers get their own ability, PACK FRENZY: when a Swarmer falls, the other Swarmers within 20 m surge 35% faster for 6 s (each tier now has one: Swarmer frenzy, Rusher blink-dash, Brute ground-pound, Splitter split, Juggernaut quake, Revenant phase-blink).
-- main lua345 (10-31, laptop Claude, grind14 D4 launch 6: ACTIVATE brought 13 of 31 unaware arrivals into battle; several dropped back to InteractionState 1 within 3 s) = lua344 + ACTIVATE is repeated at the 3rd and 5th wake (up to 3 tries per body, each logged) while the body is still idle.
-- main lua344 (10-31, laptop Claude, grind14 00:39: armed as difficulty 4 but the game loaded Matrix_XI = difficulty 3's stage; D4's phases never spawn there -> no wave for 22 min) = lua343 + STAGE MISMATCH: at ClientRestart the stage the game really loaded decides the difficulty (E04 = 1, E05_GreatDesert_P = 2, Matrix_XI = 3, B07 = 4, C05 = 5, NK_P = 5 / Omega); a mismatch is logged and the run plays as the loaded stage's difficulty (the lua337 Omega rule, for every stage).
-- main lua343 (10-31, laptop Claude, Schizo 00:47 "whatever path is necessary to get the enemies activated ... long stalls between waves are to be eliminated completely") = lua342 + (1) ACTIVATE: an unaware arrival that was never engaged (InteractionState 1, not downed) gets, at its first wake (2 s), InteractionState set to 0 + the game's battle state + focus + move; 3 s later an ACTIVATE result line says whether it is moving / fighting; (2) the fast kick no longer waits for idle unaware bodies: a never-engaged body in limbo 4 s+, or an activated one that has not moved for 4 s, does not hold the 'arena empty' check (it stays in the arena and keeps being woken / brought to Eve; the next wave starts on time). Switch off: debugflag noforce (1) / limbohold (2).
-- main lua342 (10-31, laptop Claude, grind14 AIPROBE: SB's AI is MetaAI - SBCharacter has GetMetaAIBehaviorStance / IsMetaAITiredState / GetArriveMetaAIBehaviorNode, SBAIController has nothing of its own) = lua341 + every LIMBO WAKE line carries the body's MetaAI stance and tired flag, and a STANCE line compares them with a fighting enemy of the same wave; AIPROBE2 lists SBCharacter / SBAIController PROPERTY names about MetaAI / stance / tired / awareness once (read only).
-- main lua341 (10-31, laptop Claude, grind14 runs 2-3: every brain restart failed - SB's SBAIController has no BrainComponent and no BehaviorTreeComponent) = lua340 with the restart off (debugflag brain turns it back on) + AIPROBE: once per launch, at the first limbo wake, the function names of the stuck enemy's controller class and character class that look like awareness / target / battle / perception switches are logged (names only, nothing called), to pick the next lever.
-- main lua340 (10-31, laptop Claude, grind14 run 1: all 19 LIMBO BRAIN restarts FAILED, reason not logged) = lua339 + the brain restart also tries the controller's BehaviorTreeComponent (GetComponentByClass -> RestartTree) and the AI's own StopLogic/StartLogic pair; the failure reason is logged.
-- main lua339 (10-31, laptop Claude, Schizo 10-30 22:58 "fix the problem of any unaware enemies") = lua338 + limbo (unaware, InteractionState 1) bodies that are not downed get their first wake at 2 s (was 5 s), and the first and fourth wake also restart the AI's brain (AIController.BrainComponent:RestartLogic, the behaviour tree starts over and re-reads what it perceives); LIMBO BRAIN lines count how many came back active within 6 s of a restart. Switch off: debugflag nobrain.
-- main lua338 (10-30 20:30, laptop Claude, grind13 Omega run 20:01: 'no wave counted for 361 s at wave 8', a hang for players too) = lua337 + (1) the fast kick may kick the same wave again 30 s after its last kick (before: once a resync/kick had marked wave w, the fast kick never fired for w again, so a kicked phase whose wave never came held the run for ever); + (2) HOLD WATCH: no new wave for 75 s on a normal wave -> one line every 30 s naming what holds the arena (alive wave bodies / live enemies with InteractionState, CharacterObjectState, battle, distance); after 90 s, enemies that are still out of battle the whole time (Omega's burrowers parked under Scarlet's floor, state 3, never surfacing) are retired so the fast kick can start the next phase.
-- main lua337 (10-30 19:55, laptop Claude, grind13 1.3 Omega run 19:33) = lua336 + Omega is checked against the map the game actually loaded: OMEGA PROTOCOL only on Omega's stage (NK_*); a run armed as Omega that lands on another stage plays as plain difficulty 5 with that stage's profile (19:33: the game started the D5 list entry (Nest, C05) while the mod's Omega flag was still set from its own focus -> Eve placed at Scarlet's coordinates 646 m from the Nest arena, 0 waves counted for 12 min), and a run that lands on NK_* is Omega. + the selection watch logs the list index whenever it changes (to see why the list sat on D5).
-- main lua336 (10-30 19:25, laptop Claude, grind13 1.3 crash 5 at 19:12) = lua335 + the death watch does not look for the death screen (FindAllOf WB_MainHUD_Master_C + reading its WB_MainHUD_Dead) during the first 20 s after a map load: the 16th arena load of one session crashed inside UE4SS reading 0xFFFFFFFFFFFFFFFF from that search 14 s after the load (crumbs end '> gt' death watch, LOADTRACE on), i.e. a HUD widget of the map being torn down. Eve cannot die that early; the search simply waits.
-- main lua335 (10-30 18:35, laptop Claude, grind13 1.3) = lua334 + diagnostics only: HITCH also names nested blocks of 40 ms+ ('HITCH in <outer>: <inner> N ms') and the Boss Challenge menu draw / skin / icon pass run as named blocks, to find the 180-450 ms Boss Challenge menu freeze (selection watch).
-- main lua334 (10-30 18:20, laptop Claude, grind13 1.3) = lua333 with the autotest back on its own learned kick rules (lua333 launch 3: the autotest 'kills' by hiding bodies, so the game's phase never sees AllDie and EVERY wave needed a kick - the players' 6 s rule made every autotest wave 8-10 s late and doubled up with the stall kicks; debugflag 'playerkick' = lua333 behaviour) + the learned 'merge phase' direct resync is never used on a BOSS wave (D2 17:51: after Gigas the shortcut resynced 10 -> 11 before the boss phase's own next wave came, 80 s lost).
-- main lua333 (10-30 18:05, laptop Claude, grind13 1.3) = lua332 + (1) the 1.3 NotifyOnNewObject thread gate is pcall'd (IsInGameThread errors before the engine tick exists: 'GetGameThreadId called too early' at start-up) + (2) the autotest uses the PLAYERS' wave-kick rules (arena empty 6 s and 10 s+ after the count -> next phase; 8 s fast resync): no learned 'merge phase' direct resyncs, no learned kill phases - so the grind exercises exactly the wave path players get (D2 run 17:51: a stale learned merge after the Gigas wave cost 80 s and skipped the counter twice). debugflag 'autokick' = the old autotest rules.
-- main lua332 (10-30 17:45, laptop Claude, Schizo 17:21 'make this mod compatible with the new version of ue4ss') = lua330 + on UE4SS 1.3 (SHA 08a0733) the mod makes NO UE4SS scheduling call after start-up: ExecuteWithDelay and ExecuteInGameThread only add to the mod's own Lua queue, and ONE LoopInGameThreadAfterFrames(1) loop (game thread, every frame) runs what is due. Every 1.3 title crash (UE4SS walking its game-thread action list, memcpy UE4SS+0x279ed3 via +0x39d72e / +0x3a715a) came right after our timers re-queued actions from inside UE4SS's own action callbacks; lua331's LoopAsync pump crashed in the Lua VM instead (Lua on the async thread). NotifyOnNewObject callbacks that arrive off the game thread return at once (no Lua work there). debugflag egtd13 = lua330 behaviour.
-- main lua330 (10-30 13:15, desktop Claude, Schizo 13:08 'port Survival Protocol to the newer UE4SS like Ultra Violence') = lua329 + UE4SS from Nexus 2952 (SB UE4SS 1.3, Git SHA 08a0733) is the supported build: no menu warning on it (an unknown build gets one); every 2952 safety branch (game-thread timers via ExecuteInGameThreadWithDelay, no slot hook, menu entry rules) stays on. #148 still runs as before.
-- main lua329 (10-26 17:25, desktop Claude, active test 10-26 17:18 Omega 'hanging after wave 2') = lua328 + FAST KICK for players: once the arena has been empty RL_PLAYER_KICK_EMPTY_S = 6 s, 10 s+ after the wave was counted, the next phase is started (and the 8 s fast resync covers a merged wave); before, players only had the 40 s stall kick.
-- main lua328 (10-26 17:20, desktop Claude, active test 10-26 17:16 Omega wave 1) = lua327 + TRACK brings an arrival that is not coming at Eve 4 s after its reveal also when it arrived unaware (InteractionState 1); before, those waited for the limbo rules (wave 1: 34 s).
-- main lua327 (10-26 17:15, desktop Claude) = lua326 + the mod's Niagara effects are destroyed before every map change and when the run loops stop (hazards v52 H.killAllFx; LEAKSCAN 16:22: the leaked Matrix 11 world kept only its skeleton + 2 NiagaraComponents, nothing pointed into it) + LEAKSCAN names every non-skeleton survivor (Niagara: asset, active, auto-destroy).
-- main lua326 (10-26 16:35, desktop Claude, active test 10-26 16:19-16:21) = lua325 + (1) DOWNED bodies get no limbo wake (focus + move to Eve) inside their 45 s downed window - the moves made them slide toward Eve almost at once; (2) SPAWN IDLERS: a never-engaged unaware body on the centre / spawn point is brought next to Eve after 5 s (was 15 s), moving or not.
-- main lua325 (10-26 16:25, desktop Claude, Schizo 16:13 'let's fix it' - the second-run crash) = lua324 + LEAKSCAN: when the old arena world survives the post-run GC (any arena), log what of it survived (count by class, RootSet / Standalone flags) and run REFSCAN for that world's package (which objects outside it still point into it) - on by default, debugflag 'noleakscan' turns it off. REFSCAN now takes any world, not only D1's E04.
-- main lua324 (10-26 16:20, desktop Claude, Schizo 16:10 'It should take 10 seconds MAX to trigger the boss wave') = lua323 + BOSS GATE for players: a body only holds the boss while it is really in the fight - released (and retired) when it stood still 10 s, was moved by the mod and 10 s have passed, or has been more than 15 m from Eve for 10 s; unaware / executable bodies hold at most 5 s (was 8). Bodies actively fighting Eve still have to die (120 s cap).
-- main lua323 (10-26 16:15, desktop Claude, Schizo 16:10 'took way too long' about the 2+ min wait for boss 1) = lua322 + BOSS GATE tighter for players: a counted body the mod moved 2+ times is released after 30 s (was 3x / 45 s), a body still 40 s is released (was 60 s), and no counted body holds the boss more than RL_GATE_CAP_S = 120 s after the wave was counted (it is retired; before, only the uncounted 'others' had a 300 s cap).
-- main lua391 (10-31 15:50, desktop Claude, 0.1.5-beta release copy) = lua390 + the enemy removals that could hide living enemies the
-- game still counts (wave floor top-up, swap, carryover sweep, leftover clear, zombie swap) are OFF by default, as in the 10-31 active test
-- (debugflags nofloor noswap nocarryover noleftover nozombie); debugflags word 'removals' turns them back on.
-- main lua390 (10-31 15:45, desktop Claude, active test 10-31 15:25-15:33 Omega) = lua389 + (1) BOSS TO CENTRE: a boss that arrives
-- more than 15 m from the arena centre (Omega's bosses came in at the stage entrance, 59 m out, Schizo 15:32 'needs to be the
-- center') is moved to the centre when its splash plays (pairs spread 4 m), then pushed at Eve (2) BOSS DEFEATED-IDLE only for a
-- boss that has fought (seen in battle within 12 m of Eve): 15:33 'boss disappeared but the bar is still there, I didn't fight it'
-- (the unaware wave-10 boss stood still 29 m out and was removed) (3) shorter waits (Schizo 15:32 'shave it down'): a body left in
-- IS 1 (downed / limbo) for RL_DOWNED_PASS_S (8 s) no longer holds the wave kick (15:28-15:30: six IS 1 crawlers held wave 8 for
-- 96 s); EARLY KICK also with 2 bodies left once the wave is 20 s old; HOLD WATCH looks at 20 s, releases at 30 s (was 30 / 45).
-- main lua389 (10-31 15:35, desktop Claude, Schizo 15:30 teleport effect flashier + sound) = lua388 + rlWarpToEve passes the
-- enemy's old spot to hazards v56 warpFx (shimmer where it left + arrival burst + Announcer\sfx_warp.wav).
-- main lua388 (10-31 15:30, desktop Claude, active test 10-31 15:19-15:21 Omega: 'first enemy wasn't moving and hard to find',
-- 'waves hanging', 'enemy stuck hanging in the air' wave 6 Juggernaut) = lua387 + (1) STRAY WATCH: a wave enemy (IS 0/1, not downed, not a boss)
-- more than RL_STRAY_M (20 m) from Eve and not coming closer on two passes in a row (~3 s) is brought next to her (every 8 s, max 5);
-- log 15:19-15:21: bodies 27-67 m out held waves 2, 5, 6 for 35-46 s (2) AIR WATCH: a visible enemy that hangs RL_AIR_CM (3.5 m)+ above
-- the floor without falling on two passes is put down next to Eve (max 3) (3) STILL WATCH wake 20 -> 8 s, bring 30 -> 12 s
-- (4) TRACK: an arrival still more than 12 m out at 4 s is brought even if it is slowly closing in. Debugflags nostray / noair.
-- main lua322 (10-26 16:12, desktop Claude, active test 10-26 16:06 D4 boss 1 never came) = lua321 + BOSS GATE: a counted body the mod already moved 3+ times (STUCK / STILL WATCH / LIMBO BRING) stops holding the boss once the gate has waited 45 s, and is retired (the moves kept resetting the 60 s stillness release).
-- main lua321 (10-26 16:05, desktop Claude, active test 10-26 15:55 D2 wave 2 -> 3 hang) = lua320 + LIMBO BRING: the lua313 'still 8 s' rule only for bodies within 15 m of Eve; an unaware (IS 1) body farther out is brought on the old timing even while it moves (a wandering Swarmer 34 m out held wave 3 forever).
-- main lua320 (10-26 16:00, desktop Claude, active test 10-26 15:53 D3) = lua319 + SUB-BOSS NEXT WAVE: during the sub-boss wave, 2+ uncounted living enemies seen on two watchdog passes 20 s+ after the boss came are the game's next wave (it only comes once the boss is dead) and are counted as wave 11 at once. The sub-boss reports InteractionState 1 the whole fight so its death is never seen, the game's wave 11 came on re-used bodies without a spawn event, and boss waves skipped the uncounted count -> wave 11 was only counted when the game's wave 12 arrived.
-- main lua319 (10-26 08:35, laptop Claude, laptop unlock grind 3) = lua318 + a 'timer' phase (one that once came by itself) is no longer barred from the fast kick for good: it is kicked once the arena has been empty 4 s and 20 s have passed since the count (the game's own timers send their wave within 18 s). stress75 launch 10, D3: phase after wave 8 / 18 came by itself once, then not -> 25 s / 16 s dead time until the old stall census.
-- main lua318 (10-26 08:05, laptop Claude, laptop unlock grind 3) = lua317 + the results screen's auto-Exit tapper and Retry guard stop as soon as a map load begins (stress75 launch 9, 07:55: D3 win -> Exit -> map load; one more auto-exit tick 0.4 s after 'pre-hook done' read Button_Exit on the torn-down results widget -> UE4SS+0x71b7df freed-object read ~1 s later). The Retry guard (every 200 ms, players) had the same shape.
-- main lua317 (10-26 06:50, laptop Claude, laptop unlock grind 3) = lua316e + MERGE PHASES: a phase whose fast kick needed a FAST RESYNC in 2 runs (the game sends that wave merged into the previous one, e.g. D1 after wave 11 every run: 37 s W11 -> W13) is resynced directly once the arena is empty 1 s, without the kick + 8 s wait (merge_phases.txt, autotest only).
-- main lua316e (10-25 20:18, laptop Claude, laptop unlock grind 2) = lua316d + autotest pulls of unkillable bodies from 15 s after the count (was 20) and retire after 2 pull + kill rounds next to Eve (was 3): D3 run 1 wave 19 -> final boss 37 s, two unkillables (NA_16, NA_46) retired only after 3 rounds.
-- main lua316d (10-25 20:05, laptop Claude, laptop unlock grind 2) = lua316c + (1) FAST RESYNC: a fast kick that brought nothing in 8 s means the next wave already came merged -> counter +1 and the next phase kicked at once (stress74b launch 2 W15 -> W17 63 s via census + 2 kicks + resync); (2) learned phases kick after 1 s empty (was 2 s); (3) autotest pulls of an unkillable body from 20 s after the count (was 30 s from the first tick) and retire after 3 pulls (was 6: W11 = one NA_03_Var01, 65 s); (4) Eve-teleport crumb carries the target (19:40 hang ended on that crumb).
-- main lua316c (10-25 19:50, laptop Claude, laptop unlock grind 2) = lua316b + Schizo 19:42 'keep testing until the lag in between waves is eliminated': WAVETIME line for every wave (count -> down -> next, and how the next came: natural / kick); autotest FAST KICK: a 1 s check, the arena empty 2 s -> the phase is kicked once, at once for a phase learned this session / earlier launches (kill_phases.txt) to never advance by itself under the autotest, otherwise 20 s after the count (the natural phase timer is <= 18 s). Phases that advanced by themselves are never fast-kicked.
-- main lua316b (10-25 19:30, laptop Claude, laptop unlock grind 2) = lua315 + WAVE GAPS (Schizo 18:39 'make sure you are logging and looking for any long gaps between waves and why they are happening. This must be fixed'): stress74 launches 1-4 = autotest gaps of 33-36 s at waves 3/4/6/8/13/15 every run (the stall census waited 20 s from the autotest's first tick + 6 s to the first kick) and one 110 s gap (wave 14's unaware arrivals were never counted under the autotest -> 3 kicks + resync). (1) WAVEGAP log line for every gap >= 20 s, players and autotest: when the last wave went down, the dead time, and what ran in the gap. (2) autotest census 20 s from the wave COUNT with the arena empty 3 s, first kick after 1 s. (3) autotest counts fresh unaware arrivals of the next wave like players do. (4) players: a never-engaged unaware enemy that is the only thing left once the wave is down is brought to Eve after RL_GAP_BRING_S (6 s) instead of 15 / 20 s. (5) autotest stall chain: 2 kicks 13 s apart + resync 12 s later (was 3 kicks 25 s apart + 25 s; launches 3 + 4 gaps of 107 / 113 s). (6) 19:30: after a stall resync the kicked phase's arrivals count as a new wave (were folded into the body-less skipped wave by the sub-batch rule: D2 121 s gap after the sub-boss).
-- main lua315 (10-25 17:42, desktop Claude) = lua314 + boss gate: an unaware / executable (InteractionState 1) body holds the boss at most RL_GATE_LIMBO_S = 8 s (was 30) - Schizo 17:37 'still a long wait between 9 and 10, needs to be way shorter' (wave 9 cleared after 42 s, three IS 1 bodies). Pairs with hazards v51 (boss darkening through the level's post-process volume).
-- main lua314 (10-25 17:35, desktop Claude, Schizo 17:27 'install crumbs on every map') = lua313 + CRUMBS EVERYWHERE: every timer / game-thread callback, engine hook, new-object notify and key bind of this mod and its modules (hazards, menu, announcer) writes '> file:line' when it starts and '<' when it ends, on every map (story, title, runs), plus '. label' for each script block - so a crash either ends inside one of ours (named) or after a clean '<' (= not our Lua: another mod or the game). The last session's crumbs are kept as crumbs_lastsession.txt (the file was wiped at every game start). 40000 lines per file. debugflag 'nocrumbs' turns it off, 'lesscrumbs' keeps only the old run crumbs.
-- main lua313 (10-25 17:30, desktop Claude, active test 2 10-25 17:15-17:23, D4 Spire 4) = lua312 + STILLNESS: every enemy's position is sampled (rlStillFor = seconds since it last moved 1.5 m). (1) LIMBO BRING only for bodies that stood still 8 s (Schizo 17:20 'enemies pulled towards Eve that didn't require it': 8 brings of moving / shooting IS 1 bodies) (2) STILL WATCH: a non-limbo wave enemy (IS 0) standing 20 s more than 12 m from Eve is woken; at 30 s it is brought next to her (max 3x) - 17:18 robot NA_29 rated 'fighting' after 1.6 s, stood ~100 s (3) GATE FALL: an enemy that fell off the floor goes next to Eve, never back to the spawn point (17:22 NA_23 fell 2 km, was put back on the Spire 4 spawn point, stuck there 4 m from Eve, held boss 1 for 100+ s = soft-lock) (4) BOSS GATE: a body that stood still 60 s no longer holds the boss and is retired (5) Brute stomps / Juggernaut quakes only from bodies that moved in the last 10 s (17:22 'random explosions').
-- main lua312 (10-25 17:15, desktop Claude, active test 10-25 16:50-17:05) = lua311 + (1) ROYAL GUARDS: the RL3_PB2_RoyalGuards phase spawns CH_NPC_Rael_Blueprint_C (2), which the class filter dropped as 'not an enemy' (only CH_M_) - no boss wave, the watchdog re-ran the phase, Eve died; the laptop's 'Royal Guards never spawn' was the same. CH_NPC_Rael_ counts as an enemy during a run and as the Royal Guard Pair boss + (2) SPLITTERS split on RL_SPLIT_CHANCE (20%) of deaths instead of every death (Schizo 17:03 'way too many enemies').
-- main lua311 (10-25 13:50, desktop Claude) = lua310 + second-run leak hunt: (1) WORLDCENSUS names each arena body still alive with hid / retired / dead / controller / boss flags; (2) debugflag 'freeleft': when a run map is left, every non-Eve enemy body of that map that is dead or hidden is destroyed (K2_DestroyActor) before the engine tears the world down - A/B test of 'a leftover enemy body keeps the old arena alive'. Default off.
-- main lua310 (10-25 09:20, laptop Claude, laptop unlock grind) = lua309 + (1) BOSS WATCHDOG re-pick: a boss that has not come 8 s after the 4th phase retry is replaced by another boss of the same tier pool (failed key excluded, family rule kept, at most 2 re-picks per slot per run) - stress73 launch 6, D3: RL3_PB2_RoyalGuards (Royal Guard Pair) never spawned, 4 retries, the run hung; also a player soft-lock + (2) the lua308 stall resync never moves the counter ONTO a boss wave (D3: it moved 19 -> 20 with no boss and kicked RL3_Phase_020) + (3) AUTOTEST give-up: no wave counted for 360 s -> one log line that asks the stress73 harness for a fresh game (the run is lost, progress is kept). All three crashes UE4SS+0x71b7df today came 8-12 min into a stuck wave.
-- main lua309 (10-25 08:15, laptop Claude, laptop unlock grind) = lua308 + second-run leak check covers EVERY arena: after the title GC any world that is not the Lobby (or /Temp/) counts as a leaked arena (was: names containing '/Level_P/', which only matches D1's E04 - stress73 launch 4: after D2 run 2 'title after GC: 2 world(s): Lobby, /Game/Art/BG/WorldMap/E05_GreatDesert_P/E05_GreatDesert_P' + a leftover CH_M_NA_11, no SAFETY NET line, the next run started and crashed 6 s into the load at SB-Win64-Shipping.exe+0x41edceb, null read 0x1f98 = the second-run crash). Affects player builds too (D2 is released).
-- main lua308 (10-25 07:20, laptop Claude, laptop unlock grind) = lua307 + AUTOTEST stall resync: when a stalled wave is still the same ~25 s after STALL kick 3/3, the counter is one behind (the game's next wave came merged into the counted one) -> rlSkipToWave(w+1) (banner, counter, boss gate at 9 / 19) and, unless the new counter is a boss / pre-boss wave, phase RL_Phase_(w+1) starts the game's next wave (stress73 launch 2: sub-boss died at once, the game's waves 11 + 12 arrived as ONE batch of 6, counted WAVE 11, kicks re-ran phase 011 for 12 min; stress72 launch 4 the same at 18) + live character list every 3 s while a wave is in a STALL census (both UE4SS+0x71b7df crashes, 06:05 and 07:05, came after 11-12 min stuck waves; last RUNTRACE boss watch / retire watch).
-- main lua307 (10-25 06:45, laptop Claude, laptop unlock grind) = lua306 + the second-run safety net stays ON while the AUTOLOOP grind runs, even with benchflag 'nosafety' (stress72 launch 5: run 2 WON, results auto-exit OK, then 'WORLDCENSUS title after GC: 2 world(s): .../Level_P/E04.E04, Lobby' + 'SAFETY NET: the old arena is still in memory - a new run would crash', the autoloop started run 3 anyway and the game crashed 6 s into the arena load at SB-Win64-Shipping.exe+0x41edceb, null read 0x1f98 = the known second-run crash). With a leaked arena the autoloop logs once 'AUTOLOOP: old arena still in memory ...', writes Mods\RoguelikeMode\restart_request.txt and starts nothing; the harness relaunches the game (a fresh process continues the grind). Runs whose arena was freed still chain in one session.
-- main lua306 (10-25 06:20, laptop Claude, laptop unlock grind) = lua305 + live character list refreshed every 10 s (was 120 s) while the current wave is older than 45 s, and at every STALL kick (stress72 launch 4: wave 18 hung 11 min, STALL kicks + autotest pulses every 5 s, then UE4SS.dll+0x71b7df - stack +0xc6d515 / +0x13bc4 / +0x4af68b / +0x1206808 / +0x4adb0f / +0xc62de4, the lua267 / lua291 freed-body signature - with the boss watch walking the registry against a list up to 2 min old).
-- main lua305 (10-25 06:10, laptop Claude, laptop unlock grind) = lua304 + WAVE RULE sub-batch join only when the batch constructed NOTHING (split children aside), as its lua280 comment says - it tested nNew == 0 ('counted new'), so a batch with 1 constructed body that was not counted fresh (not on the spawn point yet) + 1 re-used body was merged into the previous wave (stress72 launch 4, 05:53:07: the game's wave 18 joined wave 17 9.7 s after it; the game's wave 19 was then counted as WAVE 18, the STALL kicks re-ran phase 018 three times and the final boss never came).
-- main lua304 (10-25 05:50, laptop Claude, laptop unlock grind) = lua303 + (1) results-screen auto-Exit also with benchflag 'nosafety' while the AUTOLOOP grind runs (stress72 launch 1: after the first win the results screen sat 12 min - nosafety had switched the auto-Exit off, so the loop never got back to the title) + (2) the ClientRestart hook only captures the controller and runs rlOnClientRestart on the next game-thread tick (stress72 launch 2 and stress71 launch 15: UE4SS.dll+0xc6a5a0 null read inside the ProcessEvent hook dispatch right after our ClientRestart callback returned, the same dispatch in which DekCNS registers its character hooks); debugflag 'crinline' = old inline call.
-- main lua303 (10-25 05:15, desktop Claude) = lua302 + laptop unlock grind: autoloop targets Omega's entry once tiers 1-5 are complete, writes Mods\RoguelikeMode\autotest_done.txt and stops when every reward is collected; benchflags.txt 'nosafety' honoured.
-- main lua302 (10-25 05:00, desktop Claude) = lua301 + gates at the measured floor height (Omega arrivals fell through the floor: gates took the entrance spawn point's height) + a far spawn point is never the fall-back (next to Eve) + per-arena spawn radius for counting (Scarlet 10 m).
-- main lua301 (10-25 04:35, desktop Claude) = lua300 + splits use the arena's own RLn_SPLIT_ rows (data 1025s) and split children are recognised on every arena + Omega (Scarlet's arena) measured: centre at the fight area, start spot.
-- main lua300 (10-25 04:20, desktop Claude) = lua299 + Nest (D5) measured: centre, spawn, floor, start spot (Eve placed on load-in), radius 60.
-- main lua299 (10-25 04:20, desktop Claude) = lua298 + OMEGA ON ITS OWN STAGE: data entry BC_RL_D6 on Scarlet's NIKKE arena (RL6_ rows, recon profile 'nk'); the game's list entry after D5 is row 6 (keyboard + pad), locked Omega snaps back to D5, boss-mode filter removes it.
-- main lua298 (10-25 03:50, desktop Claude) = lua297 + wave of the per-tier roster rows added by data build 1025r (ids x38000-x39999 encode the wave).
-- main lua297 (10-25 03:35, desktop Claude) = lua296 + Spire 4 (D4) measured: centre, spawn, floor, start spot (Eve placed on load-in), radius 60.
-- main lua296 (10-25 03:30, desktop Claude, D4 scout) = lua295 + the 45 s downed wait only for bodies that fought Eve and lie within 15 m of her; never-engaged arrivals stuck at the spawn are brought at 15 s / 20 s again.
-- main lua295 (10-25 03:20, desktop Claude) = lua294 + jukebox stop (M / L2 + R2) is silence instead of the menu theme; a menu-music restart (popup closed) keeps the silence.
-- main lua294 (10-25 03:25, desktop Claude) = lua293 + list focus restored after a clean rewards-screen close (could not start a run after Square) + reopening the SP menu within 4 s of closing it no longer gets the game's Boss Challenge list (black screen).
-- main lua293 (10-25 03:15, desktop Claude) = lua292 + pad play / stop moved from Square (opened the game's Boss Rush screen) to L2 + R2 together; a single trigger changes the track after a 0.3 s chord window.
-- main lua292 (10-25 03:05, desktop Claude) = lua291 + gamepad music controls in the SP menu on by default (L2 / R2 previous / next track, Square / X play / stop, via the helper's pad.txt; debugflag nopad = off).
-- main lua291 (10-25 02:55, desktop Claude, D3 scout 3 exit crash) = lua290 + bodies are stamped with the map load they were tracked in; valid() never touches (IsValid / name read) a body from an earlier load, and the live list is rebuilt at every map load (exit-to-title crashes 01:57 + 02:42, identical UE4SS +0x71b7df stacks).
-- main lua290 (10-25 02:30, desktop Claude, D3 scout 2) = lua289 + counter-8 / 18 ARRIVALS read game bodies only (split children and bodies of the counted batch made a false WAVE SKIP replace real wave 9 with the boss) + RECON ignores 0,0 / hidden / far points and prints each summary once + Matrix 11 measured: centre, spawn, floor, start spot (Eve placed on load-in), radius 60, centre no longer overwritten by calibration.
-- main lua250 (10-19) = lua249 + DEATH PROBE off (crashes right after it at wave 3), BENCH only with debugflag bench.
-- main lua249 (10-19) = lua248 + results screen relabelled as soon as it appears (quick passes every 100 ms), no "Mann" flash.
-- main lua248 (10-19) = lua247 + title-entry slot hook off (debugflag slothook restores it): keyboard / pad / mouse on our entry by polling (focus signals + button press + ENTER/SPACE).
-- main lua247 (10-19) = lua246 + BossChallengeButtonAcceptAction no longer hooked (the mod calls it itself: 2952 hook frame-copy crash at "open boss challenge"); the lobby poll finds the game's own Boss Challenge screen by itself.
-- main lua246 (10-19) = lua245 + spread() timing per step + StaticFindObject cached for the mod and its modules (2952: 10-15 ms per lookup = the wave-start freeze).
-- main lua245 (10-19) = lua244 + PROF marks inside the wave batch (2952 wave-start freeze) + Boss Challenge entry hook OnListItemObjectSet off (2952 frame-copy crash).
-- main lua244 (10-19) = lua243 + BENCH also times ExecuteWithDelay / ExecuteInGameThread themselves.
-- main lua243 (10-19) = lua242 + BENCH (per-call cost of basic UE4SS calls at wave 3, 2952 perf hunt) + Boss Challenge list: entries regenerated only when a label changed (never twice within 1 s), duplicate list set-up within 3 s skipped (2952 crash after a double RegenerateAllEntries).
-- main lua242 (10-19) = lua241 + name check by FName index (cheaper), ActorDead hook off, Boss Challenge list-entry focus hooks replaced by the selection watch (2952 frame-copy crash).
-- main lua241 (10-19) = lua240 + every ExecuteWithDelay runs on the game thread when UE4SS has ExecuteInGameThreadWithDelay (2952 = UE4SS 4.0-rc1): no more Lua from two threads at once.
-- main lua240 (10-19) = lua239 + name-checked valid(): an address whose object name changed = the old object was freed and the memory re-used (2952 runs without the UObject array cache).
-- main lua239 (10-19) = lua237 + TRYERR logging (every error swallowed by try(), per call site + 30 s summary) for the 2952 crash hunt. lua238 (path-checked valid) dropped: StaticFindObject costs 10-15 ms per lookup on 2952.
-- main lua284 (10-24 07:45, desktop Claude) = lua283 + ARENA LOAD-IN behind a per-tier loading screen (Eve placed on the floor, GET READY after) + INSIST tracking (every new enemy pushed until it fights, brought to Eve at 3 s) + Rusher blink without its effect (wave-19 freeze lead) + start spots in the D1 / D2 profiles.
-- main lua283 (10-24 07:20, desktop Claude) = lua282 + ENEMY BEHAVIOUR TRACKING (EBEHAV lines: per wave, per slow / stuck enemy, per class at run end; Schizo 07:13).
-- main lua282 (10-24, desktop Claude, 0.1.3 full build) = lua281c + SP STATE FILE sp_state.lua (handoff §17: last 3 runs, bests; checksum, tmp/bak, quarantine, read-only on a newer version) + CURATED BOSS POOLS per difficulty with families and cross-run anti-repeat (§12.8) + Omega as tier 6 + BATCHIDS from wave 1 + SPAWNINFO probe (Hard spawn-id question).
-- main lua281c (10-23 17:50, D2 test 2) = lua281b + edge guard armed only once Eve is on the floor (it pulled her off the ramp at wave 1: jerky arrival, intro trigger skipped) and 40 m (the spawn point is 30 m out) + a second arena intro in the same run is only sped up (wave 5 replayed GET READY).
-- main lua281b (10-23 17:45, D2 test 1: no wave counted / no spread / no aggro / no music) = lua281 + SPAWN CALIBRATE: the desert arena learns its real spawn point from the first enemy on the floor (the recon point was the Behemoth after its entrance walk).
-- main lua281 (10-23 17:25, desktop Claude, Difficulty 2) = lua280c + ARENA PROFILES (RL_ARENAS / rlApplyArena: Difficulty 2 runs in the Great Desert Behemoth arena - centre, radius, spawn point, 19 m gate ring over 220 deg, intro match, finish event, RL2_ data rows / spawn ids 1593xxxxxx) + EDGE GUARD on the open desert floor + boss gate: COUNTED limbo bodies brought once and hold at most RL_GATE_LIMBO_S (active test 5 wave 19 -> boss 2 took 192 s).
-- main lua280c (10-23 17:00, desktop Claude) = lua280b + debugflag arenaprobe: read-only arena recon log in a plain boss challenge (Difficulty 2 arena pick).
-- main lua280b (10-23 16:45, desktop Claude, active test 5) = lua280 + smoke burst at the centre spawn point too, on every regular wave (Schizo 16:22).
-- main lua280 (10-23, Fable + Grok rounds 2-3) = lua279d + B1: a counted body is counted again only after it was seen pooled / dead / un-retired (rlRecountable; 13:16:20 "WAVE 16" was a wave-14 survivor) + a batch of only re-used bodies < 12 s after a count is the rest of that wave (13:19:03 "WAVE 19"; the 279d rule also merged constructed batches and is gone) + BATCH line per batch + players: one stall kick at 40 s after a blocker census (STALL blocker: retired-alive bodies are left to the retire watch), counter 8 / 18 with an empty arena: one kick if nothing arrived since the count, else WAVE SKIP with banner (test 4 Phase_008 re-sends) + B2: every limbo body woken (focus + move) at 5 s / every 4 s x6 (4 m grace 8 s), first bring at 15 s when far; queued aggro retries while paused instead of dropping + B3: boss gate brings limbo bodies at once, 30 s cap (BOSS GATE override); late batch after a boss phase fights (players) instead of being hidden + B4: clear watch / blink loop / tier tick hold while paused, reveal honours tombstones, all counting / gate / win clocks shifted by the pause + B5: boom independent of the warp mask, GATE FX ok line.
-- main lua279d (10-23 14:15, active test 4) = lua279c + players: a living stuck body is never hidden (brought to Eve every 15 s) + pause time doesn't age the stuck timers (13:47:58 invisible enemy right after a 2-min pause) + fresh unaware arrivals (< 15 s) count as the next wave when the current one is down (13:52-13:54 wave-8 ambush rounds never counted).
-- main lua279c (10-23 14:05) = lua279b + gate smoke bursts back on (hazards gatePuff) + one spawn boom per wave; screen mask off (Schizo 13:47).
-- main lua279b (10-23 13:55) = lua279 + BOSS PUFF at boss arrivals (Schizo 13:39).
-- main lua279 (10-23 13:45, desktop Claude, active test 3) = lua278 + body loops hold while paused / 1.5 s after + live list refreshed on unpause + death-screen widget re-found (crash on return from the pause menu, UE4SS +0x71b7df) + a batch within 20 s of a wave that still has fighters joins that wave (wave 19 counted 8 s after 18, then the real 19 uncounted) + player runs: limbo bodies brought next to Eve at 20 / 35 / 50 s, hidden only at 90 s (swept bodies stayed alive unseen: invisible enemy, 88 s wave gap) + in-battle idlers > 15 m moved (~9 s) + BOSS NUDGE always logged + wave-start WARP MASK on every arrival (hazards v44), world gate effects off + BOSS PUFF (big burst + spawn boom) at boss arrivals only (Schizo 13:39).
-- main lua278 (10-23 08:30, action plan HANDOFF_CLAUDE_LAPTOP_2026-10-23_0815 + Grok A-H, merged by hand onto lua277k) = rlBodyGone / rlLiveMobsInArena / rlNamesOf (P1); boss gate counts IS 1 bodies, no 120 s cap (300 s backstop), BOSS GATE log (P2); victory hold 15 s then retire (P3); STALL census + kicks skip with live enemies (P4); unaware arrivals aggroed / late-batch / held batch via rlBodyGone, in-battle-but-far move, boss nudge +5 / +12 s, watchdog + stuck mover in boss waves (P5); one gate burst per gate regardless of the teleport, puffAt result, GATE VFX log (P6); bench nogates + arrival path / interaction-move flags at limbo entry (P8); COMPPROBE removed.
-- main lua277k (10-23 07:00) = lua277j + benchflags.txt (laptop only; noarrivalfx) + COMPPROBE2 (full factor-set component + hit / finish / balance members).
-- main lua277j (10-23 06:40) = lua277i + COMPPROBE reads the components from the character's own properties (K2_GetComponentsByClass gave 0).
-- main lua277i (10-23 06:30, active test 2) = lua277h without the RELEASE TEST (made downed bodies look alive -> re-adopted -> WAVE SYNC extra wave) + downed bodies never adopted / counted as a wave + late batch at boss start removed / held batch aggroed incl. unaware arrivals (InteractionState 1) + centre idlers moved after ~3 s + COMPPROBE (components of a stuck body).
-- main lua277h (10-23 05:10) = lua277g with the tier A/B off again (no effect) and the KILL TEST (0 of 30) replaced by an INTERACTION RELEASE TEST on bodies stuck 18 s (log the interaction fields, end the interaction, re-aggro, check 2.5 s later).
-- main lua277g (10-23 04:15, Schizo 04:07 crawlers still surviving) = lua277f + NA_29 / NA_41 keep normal size and speed (tier A/B in code) + STUCKPROBE (death / execute names of a stuck class, once per run) + KILL TEST (ApplyDamage 1e6 on every body stuck 18 s, state logged 1.5 s later).
-- main lua277f (10-23 04:05) = lua277e + no big centre arrival burst on any wave (4 freezes ended on it).
-- main lua277e (10-23 03:00) = lua277d + limbo: removal back to 20 s (12 s took corpses), wake-ups only for unaware bodies, DIAG only for bodies stuck past the 18 s corpse window + results-screen auto-Exit keeps trying every 5 s for 5 min after its 8 quick taps + retire watch and death watch stop touching bodies after the win (launch 37: 9 min on a stuck results screen, then a UE4SS crash at +0x71b7df).
-- main lua277d (10-23, Schizo 02:04 all spawns must be active) = lua277c + LIMBO DIAG enter / exit lines (class, time since counted / arrival teleport, battle state, how it left), to find where the unaware state comes from. Removal stays only as a safety net.
-- main lua277c (10-23, Schizo 02:02 no sneak takedowns) = lua277b + limbo enemies woken and sent at Eve after 2 s (every 3 s), removed after 12 s (was 20 s).
-- main lua277 (10-23 overnight, Schizo 01:48) = lua276 + no big arrival burst on boss waves (launch 31 froze there) + LIMBO SWEEP in the wave watchdog: enemies stuck alive in InteractionState 1 (AI on) for 20 s - NA_29 crawlers / squids, NA_41 - are removed between waves instead of piling up; SPROBE shows limbo / swept counts.
-- main lua276 (10-22 overnight batch 7) = lua274 (lua275's aggro-move removal reverted: wrong suspect) + autotest hands off for 3 s after a wave is counted, breadcrumbs on its tick / Eve teleport / pull / kill pulse (the 23:21 and 23:55 freezes both ended in the autotest tick right after a big wave).
-- main lua274 (10-22 overnight batch 2) = lua273 + icon pass touches only live stamp widgets and the icon / tab caches are emptied at every map load (2 post-win crashes on "stamp back": stale widgets from the menu before the run).
-- main lua273 (10-22 overnight batch 1) = lua272 + every rlAggro call queued (max one enemy per 120 ms, all callers) + breadcrumbs inside promoteWave / resetLook / applyTier (2 freezes stopped right after the wave-batch crumb).
-- main lua272 (10-22 overnight) = lua271 + wave-arrival bursts 150 ms after the teleport in their own tick (gate reveal 0.35 -> 0.5 s) + arrival aggro staggered 120 ms per enemy + SPROBE line per wave (registry, adopted, carried, Eve, Lua heap).
-- main lua271 (10-22 laptop, from active test 1) = lua270 + WAVE SYNC (adopted groups of 2+ counted as the next wave 30 s after the last wave, survivors carried, never before a boss wave) + boss start waits for tentacles / unaware enemies (players only) + victory sweep of every living arena enemy (x3) + stuck mover also takes centre / spawn-point idlers (3 moves) + menu curtain at the LOBBY ClientRestart after a run.
-- main lua270 (10-22 laptop) = lua269 + live enemies with CharacterObjectState 3 (visible, in battle, in the arena) count as enemies, not parked spares (STALLDIAG 04:39: the stall kick's NA_18/NA_17/NA_40 were never counted); autotest stall kick up to 3x + batch re-armed 3 s / 6 s after each kick.
-- main lua269 (10-22 laptop) = lua268 + STALLDIAG: on a wave stall, the full state of every arena enemy body (hidden ones too) at once and every 10 s (8x), and the body state on every autotest pull. Diagnostics only, no behaviour change.
-- main lua268 (10-20 03:45) = lua267 + title-entry slot hook back ON on #148 (instant pad X/A + ENTER on Survival Protocol); poll kept as fallback.
-- main lua267 (10-20 03:40) = lua266 + dead-body tombstones in valid() (release active test 03:22: +0x71b7df in the wave watchdog during the wave-10 boss) + live-list refresh at boss waves.
-- main lua266 (10-20 03:10) = lua265 + aggro moves enemies with SimpleMoveToActor (MoveToActor's nil FilterClass is the suspect for the silent exits).
-- main lua265 (10-19 23:35) = lua264 + summoned floor tentacles leave the enemy list as soon as they are down (deleted-object crash during stalls).
-- main lua264 (10-19 22:20) = lua263 + UE4SS 3.x (Nexus #148): the mod's own game-thread timer queue (ExecuteWithDelay callbacks no longer run on UE4SS's async thread).
-- main lua263 (10-19 21:45) = lua262 + leftover enemies (also ones with no AI controller) hold the final boss back (up to 120 s); controller-less bodies get their default controller and are sent at Eve; stuck bodies are moved toward Eve; no enemy-list scans in the final-boss wave (post-victory crash).
-- main lua262 (10-19 21:25) = lua261 + Nexus #148 (= Build 6 SHA d3d1004) logged as the supported UE4SS; on 2952 the menu says it is not supported.
-- main lua261 (10-19 21:05) = lua258 + Boss Challenge list setup 3 s after the open (was 1.5 s), first Hard tap 1.0 s (was 0.3 s): nothing touches the screen during its build / intro. No veil (lua259/260 crashed).
-- main lua258 (10-19 20:05) = lua257 + results screen: Mann / Xion held on our names every 50 ms for 12 s (the screen re-set them during its intro).
-- main lua257 (10-19 19:25) = lua256 with the ClientRestart hook back as the default (the poll crashed 3/3 in stress51; with the hook 5/5 wins, 0 crashes in stress52). debugflag crpoll = the lua256 poll.
-- main lua256 (10-19 19:00, Fable second-opinion fix order) = lua255 + no hooks on native / screen functions (ClientRestart polled, Boss Challenge screen events polled, quit hooks off; debugflags crhook / bchook / quithook bring them back) + GetDisplayedEntryWidgets off + K2_SetActorLocation (FHitResult out param) replaced by TeleportTo + diagnostics (RETRYDUMP, results / function / audio dumps) behind diag + every timer callback in pcall + breadcrumbs (Mods\RoguelikeMode\crumbs.txt) + watchdog adopts re-used bodies (auto-test pulls them after 8 s) + pad A / Cross on the title entry via IsInputKeyDown + no actor reference across a map load.
-- main lua255 (10-19 18:00) = lua254 + straggler aggro only for living enemies seen twice (lua254 also picked dead bodies).
-- main lua254 (10-19 17:55) = lua253 + material / tag diagnostic dumps off (debugflag diag) + uncounted enemies (re-used bodies with no spawn event) sent at Eve as soon as the watchdog sees them, counted 2 s after the wave is down (was 5 s).
-- main lua253 (10-19 17:45) = lua252 + every new enemy sent at Eve 0.6 s after arriving (was 2.5 s, and none for recycled / game-spread ones), arrives facing Eve.
-- main lua252 (10-19 17:35) = lua251 + Hard tap sent ~1 s sooner when the menu opens.
-- main lua251 (10-19 17:30) = lua250 + title wait keeps looking for 10 more min (shader-compile launches) + Ctrl+F2 restarts the title setup.
-- main lua237 (10-19) = lua236 + Nexus UE4SS 2952 work (Vera pack P1-P5): liveLobby keeps its cache and never rescans once the title entry is up (2952 menu-idle crash), calmer title polls, UE4SS build logged, TITLETRACE 120 s, run difficulty cleared after a pause-quit; wave watchdog counts uncounted enemies as the next wave (stuck after 18 / 8 / 9) and no longer starts a phase on top of them; menu.record protected; death screen auto-exit after 25 s + retries; invisible-enemy safety net; low-gravity fall guard; music follows the Music slider while playing; helper-not-running warning on the menu (spmenu v50, announcer v5).
-- main lua236 (10-18 17:00) = lua235 + gate reveal can never be skipped (raw IsValid, second reveal at 1.5 s).
-- main lua235 (10-18 16:25) = lua234 + enemies hidden while moving to their gate, revealed 0.35 s after the gate burst.
-- main lua234 (10-18 15:40) = lua232 (lua233 wave rule reverted: Hard advances phases with enemies still up) + autotest retire via rlRetireBody.
-- main lua232 (10-18 15:15) = lua231 + faster auto-Exit + debugflag phaseprobe.
-- main lua231 (10-18 15:05) = lua230 + results screen auto-Exit (helper ENTER tap; announcer v9).
-- main lua230 (10-18 14:50) = lua229 + Retry slot disabled/collapsed + LoadMap target logged + results EventNotification args.
-- main lua229 (10-18 14:45) = lua228 + BATCHIDS log from wave 15 on.
-- main lua228 (10-18 14:35) = lua227 + debugflag resulttrace.
-- main lua227 (10-18 14:50) = lua226 + Hard via a real "next tab" key tap from the audio helper (announcer v8 key_request.txt).
-- main lua226 (10-18 14:45) = lua225 + debugflag rightprobe.
-- main lua225 (10-18 14:35) = lua224 + Hard via the tab bar's own EventNotification("Refresh") (refills the list with the Hard entries).
-- main lua224 (10-18 14:30) = lua223 + held batches spread + aggroed 1.5 s later.
-- main lua223 (10-18 14:20) = lua222 + debugflag evtrace.
-- main lua222 (10-18 14:15) = lua221 + safety net at the start popup too.
-- main lua221 (10-18 14:10) = lua220 + debugflag propdiff.
-- main lua220 (10-18 14:05) = lua219 + late wave batch after a boss phase start is removed (idle mobs in the centre).
-- main lua219 (10-18 14:00) = lua218 (Retry state dump RETRYDUMP) + Hard mode forced on the menu (rlForceHard: tab focus + SelectedDifficultyMode 2).
-- main lua217 (10-18 13:50) = lua216 + debugflag hardprobe (find how to switch the Boss Challenge mode to Hard).
-- main lua216 (10-18 13:30) = lua215 (Retry guard every 200 ms + Retry-press log) + debugflag tabtrace (find the Hard tab switch) + sleek intro splash (ann.intro). lua214 = pad music off; lua213 = rewards screen closed; lua212 = auto start only for the start popup.
-- main lua211 (10-18 07:35, 0.1.1 release) = lua210 + second-run safety net (old arena still in memory -> Survival Protocol entry shows RESTART REQUIRED instead of crashing; Retry hidden on the results screen) + Hard-tab forcing off (didn't work). lua210 (10-18 07:15) = lua209 + census names the arena characters still alive on the title map. lua209 (10-18 06:45) = lua208 + Hard forced through SelectedDifficultyMode + RefreshStageProperties; REFSCAN v2 (every package outside the arena, struct fields one level deep). lua208 (10-18 04:00) = lua207 + mode tab read from bFocused, Hard forced through the tab widget's right-button handler, Boss Challenge screen property dump (BCPROPS), the hidden info / rewards screen is closed again at once while our menu is up. lua207 (10-18 03:55) = lua206 + REFSCAN (debugflag refscan: when the old arena world is still in memory on the title map after the GC, find the objects outside it that point into it). lua206 (10-18 03:40) = lua205 + smooth fast enemies (speed as movement speed, time dilation capped x1.08; only Revenants keep the erratic full dilation) + boss darkness from the end of waves 9/19 + Boss Challenge tab dump / force Hard + game-tab guard. lua205 (10-18 03:10) = lua204 + music progress bar feed (Announcer\musicpos.txt -> menu.setProgress, every 240 ms while the menu is up). lua204 (10-18 03:00) = lua203 + WORLD CENSUS (old arena world still in memory? = the second-load crash theory from the 0x41edceb disassembly) + full GC on the title map after a run (debugflag nogc disables). lua203 (10-18 02:40) = lua202 + findChild only walks PanelWidgets (no Lua errors; LunnarTears/2952 crash). lua202 (10-18 02:20) = lua201 + zone-event quiesce at run end / map load (Fable+Grok H1', default on; debugflag noquiesce disables) + per-map zone-event counts + load heartbeat + LoadMap post-hook marker. lua201 (10-18 01:35) = lua200 + Retry keyboard focus for autoretry. lua200 (10-18 01:12) = lua199 + results-screen dump + debugflag autoretry. lua199 (10-18 00:47) = lua198 + debugflag resetbodies. lua198 (10-17 22:32) = lua197 + debugflag cleanwidgets. lua197 (10-17 21:47) = lua196 + debugflags noaggro / nogates / notier. lua196 (10-17 21:15) = lua195 + debugflags.txt (nohazards) for the second-run crash hunt. lua195 (10-17 20:30) = lua194 + gamepad music controls (LB/RB/Y). lua194 (10-17 20:08) = lua193 + protected print. lua193 = lua190; the lua191/192 in-script Start presses removed (they only animated the popup). The stress test presses the keys.
--[[
  RoguelikeMode  -  v20.0 "wave manager" (+ menu recon for the title-menu entry)
  ------------------------------------
  Works together with the RoguelikeMode_P data mod (waves in the Mann boss-challenge arena).
  This script only acts while Eve is inside the Presence Chamber arena.

    * Spreads each new wave into a ring so enemies don't spawn stacked on one point
    * Counts waves and kills, logs them (HUD comes later)
    * Fast-forwards the Mann entrance cutscene (Eve still walks in, the arena still locks)

  Hotkeys (Ctrl+): F8 = census of nearby characters, F9 = print wave stats
]]

local MOD = "[RoguelikeMode]"
-- (lua241, UE4SS 2952 = UE4SS 4.0-rc1 + Lua 5.4.7) ExecuteWithDelay runs its callbacks on UE4SS's async thread, while hooks,
-- NotifyOnNewObject and ExecuteInGameThread run on the game thread - the same Lua state from two threads at once. With
-- this mod's many timers that corrupted the Lua VM on 2952 (crashes INSIDE the Lua interpreter in UE4SS.dll, impossible
-- errors like "attempt to call a number value", silent exits on the idle title). 4.0 has a game-thread timer system:
-- when ExecuteInGameThreadWithDelay exists, every ExecuteWithDelay of this mod (and of its modules) goes through it,
-- so all of the mod's Lua runs on the game thread. Older UE4SS builds (Chrisr0 Build 6) keep the old behaviour.
RL_TIMER_MODE = "async (ExecuteWithDelay)"
-- (lua256, Fable diagnosis) every timer / game-thread callback runs inside pcall and logs its error (a Lua error inside a
-- 4.0-rc1 callback can abort mid-marshalling); at most 60 such lines per session
RL_CB_ERRS = 0
-- (lua314) where a callback was written: "main:1234" (file name without .lua, line of the function), found once when it is wrapped
function rlCbTag(fn, kind)
    local ok, i = pcall(debug.getinfo, fn, "S")
    if not ok or not i then return kind or "?" end
    local f = tostring(i.short_src or i.source or "?"):match("([^/\\]+)$") or "?"
    return string.format("%s %s:%s", kind or "cb", (f:gsub("%.lua$", "")), tostring(i.linedefined or "?"))
end
function rlCbIn(tag) if rlCrumbAll and rlCrumb then rlCrumb("> " .. tag) end end
function rlCbOut() if rlCrumbAll and rlCrumb then rlCrumb("<") end end
function rlGuard(fn, where)
    if type(fn) ~= "function" then return fn end
    local tag = rlCbTag(fn, where == "game thread" and "gt" or "tm")
    return function(...)
        rlCbIn(tag)
        local ok, err = pcall(fn, ...)
        rlCbOut()
        if not ok then
            RL_CB_ERRS = RL_CB_ERRS + 1
            if RL_CB_ERRS <= 60 then pcall(print, string.format("%s [RoguelikeMode] CALLBACK ERROR (%s): %s\n", os.date("%H:%M:%S"), where or "timer", tostring(err))) end
            if rlCrumb then pcall(rlCrumb, "CALLBACK ERROR " .. tostring(err):sub(1, 160)) end
        end
    end
end
-- (lua314) engine hooks, new-object notifies and key binds: crumb in / out around the handler (values and errors passed through)
function rlCrumbWrap(fn, tag)
    if type(fn) ~= "function" then return fn end
    return function(...)
        rlCbIn(tag)
        local r = table.pack(pcall(fn, ...))
        rlCbOut()
        if not r[1] then error(r[2], 0) end
        return table.unpack(r, 2, r.n)
    end
end
-- (lua332, from lua331) which UE4SS is this? read UE4SS.log's Git SHA before anything is registered; debugflag egtd13 = old timers
RL_SHA_EARLY, RL_EGTD13 = nil, false
pcall(function()
    local src = debug.getinfo(1, "S").source or ""
    local dir = src:match("^@(.*)[/\\]Mods[/\\][^/\\]+[/\\][Ss]cripts[/\\][^/\\]+$")
    local f = dir and io.open(dir .. "\\UE4SS.log", "r")
    if f then RL_SHA_EARLY = (f:read(4000) or ""):match("Git SHA #(%x+)"); f:close() end
    local d = src:match("^@(.*)[/\\][Ss]cripts[/\\][^/\\]+$")
    local g = d and io.open(d .. "\\debugflags.txt", "r")
    if g then RL_EGTD13 = (g:read("*l") or ""):lower():find("egtd13") ~= nil; g:close() end
end)
RL_ONELOOP = true -- (SBO port) host.lua supplies LoopInGameThreadAfterFrames: this one-loop queue runs from SBO's frame loop.
RL_OFFTHREAD_NEW = 0                  -- (lua332) NotifyOnNewObject calls that arrived off the game thread (counted on the next game-thread call)
if type(RegisterHook) == "function" then
    local rh0 = RegisterHook
    RegisterHook = function(path, pre, post, ...)
        local short = tostring(path):match("([^%.:/]+:[^:]+)$") or tostring(path)
        return rh0(path, rlCrumbWrap(pre, "hook " .. short), post and rlCrumbWrap(post, "hook post " .. short) or nil, ...)
    end
end
if type(NotifyOnNewObject) == "function" then
    local nn0 = NotifyOnNewObject
    NotifyOnNewObject = function(cls, fn, ...)
        local w = rlCrumbWrap(fn, "new " .. (tostring(cls):match("([^%.]+)$") or "?"))
        if RL_ONELOOP and type(IsInGameThread) == "function" then           -- (lua332) 1.3: loader-thread constructions are not ours
            local igt = IsInGameThread
            return nn0(cls, function(...) local ok, gt = pcall(igt); if not (ok and gt) then return end return w(...) end, ...)
        end
        return nn0(cls, w, ...)
    end
end
if type(RegisterKeyBind) == "function" then
    local kb0 = RegisterKeyBind
    RegisterKeyBind = function(key, a, b, ...)
        if b ~= nil then return kb0(key, a, rlCrumbWrap(b, rlCbTag(b, "key")), ...) end
        return kb0(key, rlCrumbWrap(a, rlCbTag(a, "key")), ...)
    end
end
RL_EIGT_RAW = ExecuteInGameThread                                -- (lua264) the unwrapped UE4SS function
if type(ExecuteInGameThread) == "function" then
    local eigt0 = ExecuteInGameThread
    ExecuteInGameThread = function(fn) return eigt0(rlGuard(fn, "game thread")) end
end
if RL_ONELOOP then
    -- (lua332) UE4SS 1.3: ONE game-thread loop runs the mod's own queue every frame; nothing is ever added to UE4SS's
    -- action list from inside one of its actions (or from another thread) after this point.
    local clock = os.clock
    RL_TQ, RL_TQ_NEXT, RL_TQ_SEQ = {}, 1e18, 0
    RL_TQ_STATS = { pumps = 0, ran = 0, maxq = 0, maxms = 0, slow = 0 }
    ExecuteWithDelay = function(ms, fn)
        if type(fn) ~= "function" then return end
        RL_TQ_SEQ = RL_TQ_SEQ + 1
        local due = clock() + math.max(0, tonumber(ms) or 0) / 1000
        RL_TQ[#RL_TQ + 1] = { due, rlGuard(fn, "timer"), RL_TQ_SEQ }
        if due < RL_TQ_NEXT then RL_TQ_NEXT = due end
    end
    ExecuteInGameThread = function(fn)
        if type(fn) ~= "function" then return end
        RL_TQ_SEQ = RL_TQ_SEQ + 1
        RL_TQ[#RL_TQ + 1] = { 0, rlGuard(fn, "game thread"), RL_TQ_SEQ }
        RL_TQ_NEXT = 0
    end
    local function pump()
        if rlBossCameraFrame then
            local ok = pcall(rlBossCameraFrame)
            if not ok then rlBossCameraFrame = nil end
        end
        if clock() < RL_TQ_NEXT then return end
        local t0 = clock()
        local now = t0
        local due, keep = {}, {}
        for _, it in ipairs(RL_TQ) do if it[1] <= now then due[#due + 1] = it else keep[#keep + 1] = it end end
        RL_TQ = keep
        if #due > 1 then table.sort(due, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[3] < b[3] end) end
        RL_TQ_STATS.pumps = RL_TQ_STATS.pumps + 1
        for _, it in ipairs(due) do it[2](); RL_TQ_STATS.ran = RL_TQ_STATS.ran + 1 end
        local nxt = 1e18
        for _, it in ipairs(RL_TQ) do if it[1] < nxt then nxt = it[1] end end
        RL_TQ_NEXT = nxt
        if #RL_TQ > RL_TQ_STATS.maxq then RL_TQ_STATS.maxq = #RL_TQ end
        local ms = (clock() - t0) * 1000
        if ms > RL_TQ_STATS.maxms then RL_TQ_STATS.maxms = ms end
        if ms > 25 then RL_TQ_STATS.slow = RL_TQ_STATS.slow + 1 end
    end
    local loopOk, loopErr
    if type(LoopInGameThreadAfterFrames) == "function" then
        loopOk, loopErr = pcall(LoopInGameThreadAfterFrames, 1, function() local ok, e = pcall(pump); if not ok then pcall(print, "[RoguelikeMode] PUMP ERROR " .. tostring(e) .. "\n") end end)
        RL_TIMER_MODE = "one game-thread loop (lua332, UE4SS 1.3, every frame)"
    else
        loopOk, loopErr = pcall(LoopInGameThreadWithDelay, 10, function() local ok, e = pcall(pump); if not ok then pcall(print, "[RoguelikeMode] PUMP ERROR " .. tostring(e) .. "\n") end end)
        RL_TIMER_MODE = "one game-thread loop (lua332, UE4SS 1.3, 10 ms)"
    end
    if not loopOk then RL_TIMER_MODE = RL_TIMER_MODE .. " - LOOP FAILED: " .. tostring(loopErr) end
    -- key binds: the handler runs from the queue on the game thread (only the hand-over runs in the key callback)
    local rkb, eigt = RegisterKeyBind, ExecuteInGameThread
    RegisterKeyBind = function(key, a, b)
        if b ~= nil then return rkb(key, a, function() eigt(b) end) end
        return rkb(key, function() eigt(a) end)
    end
elseif type(ExecuteInGameThreadWithDelay) == "function" then
    local egtd0 = ExecuteInGameThreadWithDelay
    local egtd = function(ms, fn) return egtd0(ms, rlGuard(fn, "timer")) end
    RL_EWD_ORIG = ExecuteWithDelay                               -- (lua244) kept for the timer benchmark only
    ExecuteWithDelay = function(ms, fn)
        ms = math.max(0, math.floor(tonumber(ms) or 0))
        return egtd(ms, fn)
    end
    RL_TIMER_MODE = "game thread (ExecuteInGameThreadWithDelay)"
    -- key binds: the whole handler runs on the game thread too (only the hand-over runs on the key thread)
    local rkb, eigt = RegisterKeyBind, ExecuteInGameThread
    RegisterKeyBind = function(key, a, b)
        if b ~= nil then return rkb(key, a, function() eigt(b) end) end
        return rkb(key, function() eigt(a) end)
    end
end
-- (lua264, overnight test 10-19 21:58 on Nexus #148 = UE4SS 3.x: crash INSIDE UE4SS's Lua interpreter at the arena start,
-- the busiest moment for timers). UE4SS 3.x runs every ExecuteWithDelay callback on its async thread with a lua_newthread
-- of the SAME Lua state the game thread is using (UE4SS's own source: "until we switch to lua_newstate"), and each
-- callback's ExecuteInGameThread builds another thread on that state from the async side. On 3.x this mod now keeps its
-- own timer queue: ExecuteWithDelay only adds to a Lua table, ONE tiny async loop asks for a game-thread "pump" when
-- something is due, and the pump runs every due callback on the game thread. ExecuteInGameThread called from inside the
-- pump is queued too (UE4SS 3.x would add to the action list it is walking). debugflag "oldtimers" = the old behaviour.
-- (SBO port) the UE4SS 3.x queue this comment describes is removed: RL_ONELOOP is true, so it never ran.
math.randomseed(os.time())
local ARENA = { X = 31820.0, Y = -1275.0, Z = -34660.0 }   -- Presence Chamber (measured during the Mann fight)
local ARENA_RADIUS_M = 80                                   -- only act within this distance of the arena
local WAVE1_RADIUS_M = 50                                   -- (lua113) 30 m held wave 1 with Eve inside the arena (34 m)
RL_GATES = 4                                               -- (lua171) spawn gates around the arena (1 = old single spawn point)
RL_GATE_ARC = 110                                          -- (lua175) degrees of arena edge the gates share, centred on the spawn point
RL_AGGRO = true                                            -- (lua175) new enemies are told where Eve is (no idle "Ambush" spawns)
local RING_RADIUS = 400.0                                   -- cm between enemies when a wave is spread
local SPAWN = { X = 34300.0, Y = -1330.0, Z = -34660.0 }    -- the arena's one spawn point (from the log)
local INTRO_MATCH = "Mann_Entrance"                         -- cutscene to fast-forward (lua281: set per arena by rlApplyArena)
local INTRO_RATE = 150.0                                     -- (lua285, Schizo 10-24: "needs to be almost instant"; was 20x)
-- (lua285) arena cutscenes the game starts DURING a run (test 10-24 07:34:02: TheaterFadeTransit_MonsterWarp, then the
-- Behemoth entrance at wave 1) run at RL_SKIP_RATE: a few frames, and they still end the normal way (their end events fire)
RL_SKIP_RATE = 150.0
RL_SKIP_SEQ = { "TheaterFadeTransit", "_Entrance" }
function rlSeqIsSkip(name)
    if INTRO_MATCH and name:find(INTRO_MATCH) then return true end
    for _, m in ipairs(RL_SKIP_SEQ) do if name:find(m, 1, true) then return true end end
    return false
end
local INTRO_BLACKOUT_MS = 2500                              -- screen stays black while the intro races through

-- enemy tiers: colour, speed (animation + AI time scale), size
local TIERS = {   -- archetypes (data-side buffs for damage / splitting come in the next data build)
    -- (lua127, user 07:06 "rushers less of a threat than swarmers"): every tier is now a step up from the one below
    { name = "green", traits = "Pack hunters: each one that falls sends the rest into a frenzy",  title = "Swarmer",    plural = "Swarmers",    role = "swift: small and quick", color = { 0.10, 1.00, 0.15 }, speed = 1.30, scale = 0.80 },
    { name = "blue", traits = "Blink-dash: close the gap to you in an instant",   title = "Rusher",     plural = "Rushers",     role = "relentless: never slows down", color = { 0.10, 0.35, 1.00 }, speed = 1.55, scale = 1.00 },
    { name = "red", traits = "Ground-pound shockwave when you get in close",    title = "Brute",      plural = "Brutes",      role = "brute: big and fast",         color = { 1.00, 0.05, 0.05 }, speed = 1.45, scale = 1.35 },
    { name = "purple", traits = "Can burst into Swarmers when cut down", title = "Splitter",   plural = "Splitters",   role = "splitter: fast and big",   color = { 0.70, 0.05, 1.00 }, speed = 1.65, scale = 1.15 },
    { name = "gold", traits = "Telegraphed quake: clear the ring or get flattened",   title = "Juggernaut", plural = "Juggernauts", role = "juggernaut: huge",     color = { 1.00, 0.70, 0.05 }, speed = 1.40, scale = 1.60 },
    -- (v26) OMEGA PROTOCOL only: spectral white, fast, and they blink behind Eve every few seconds
    { name = "omega", traits = "Phase out and strike from behind you", title = "Revenant", plural = "Revenants", role = "revenant: teleports behind Eve", color = { 1.00, 0.38, 0.00 }, speed = 1.60, scale = 1.20, blink = true },
}
-- difficulties (title menu "Roguelike" -> boss challenge list); each caps the highest tier that can appear
local DIFFICULTIES = {
    { name = "Just Warming Up",   cap = 1, sub = "Survive the Swarmers" },
    { name = "Bring It On",       cap = 2, sub = "Face the Rushers" },
    { name = "Blade Dancer",      cap = 3, sub = "Break the Brutes" },
    { name = "Don't Blink",       cap = 4, sub = "Shatter the Splitters" },
    { name = "Nightmare Descent", cap = 5, sub = "Fear the Juggernauts" },
}
rlDifficulty = rlDifficulty or nil      -- 1..5 while a Roguelike run is active (nil = plain boss challenge)
rlLastPicked = rlLastPicked or 1
-- (lua70) THE gate for everything run-related: true only on a map that was loaded for a Survival Protocol run
-- (set provisionally in the LoadMap pre-hook when a run is armed, confirmed / cleared in ClientRestart, cleared on
-- every map load and when the title sequence starts). While false the mod leaves the game alone (story play).
rlRunActive = false
local BASE_TINT, GLOW_COLOR, GLOW_PARAM, GLOW_POWER = "Base Color Tint", "EmissiveColor", "EmissivePower", 4.0
local BASE_TINT_BOOST = 1.8     -- overdrive the body colour so the tier colour saturates
local hasBaseTint = {   -- (lua254) known from the old material dumps (28 classes logged 10-19), the dump itself is now off
    CH_M_NA_03_BP_C = true, CH_M_NA_03_Var01_BP_C = true, CH_M_NA_03_Var02_BP_C = true, CH_M_NA_07_02_Blueprint_C = true,
    CH_M_NA_09_Blueprint_C = true, CH_M_NA_29_Blueprint_C = true, CH_M_NA_29_Var1_Blueprint_C = true, CH_M_NA_43_Blueprint_C = true }

-------------------------------------------------------------------------------
-- (lua194, overnight test 19:55: "lua state ... has no instance inside lua_instances" raised by print() inside the
-- auto-test tick killed that loop: no more kills, wave 5 stalled for 6 min). UE4SS's print can throw from a callback;
-- a log line must never stop a loop, so print is protected for this mod (main, hazards, spmenu share this state).
do local rawPrint = print; print = function(...) local ok = pcall(rawPrint, ...); return ok end end
local function log(msg) local s0 = tostring(msg); print(string.format("%s %s %s\n", os.date("%H:%M:%S"), MOD, s0)); if rlGapTap then pcall(rlGapTap, s0) end end   -- (lua316, laptop grind 18:45) WAVEGAP tags
-- (lua239, UE4SS 2952 crash hunt) on 2952 a Lua error raised INSIDE a UE4SS function (nullptr object, missing property,
-- wrong argument) is the suspected crash path: unwinding it through UE4SS's C++ crashed LunnarTears' game (+0x910750).
-- Every error swallowed by try() is now logged once per call site (TRYERR, with the line of the try() call) and counted.
RL_TRYERR, RL_TRYERR_U, RL_TRYERR_N = {}, 0, 0
local function try(fn)
    local ok, v = pcall(fn)
    if ok then return v end
    RL_TRYERR_N = RL_TRYERR_N + 1
    local info = debug.getinfo(2, "Sl")
    local k = (info and (info.short_src:match("[^/\\]+$") or "?") .. ":" .. tostring(info.currentline) or "?") .. " " .. tostring(v):sub(1, 140)
    local c = RL_TRYERR[k]
    if not c then
        RL_TRYERR_U = RL_TRYERR_U + 1
        if RL_TRYERR_U <= 80 then print(string.format("%s [RoguelikeMode] TRYERR #%d %s\n", os.date("%H:%M:%S"), RL_TRYERR_U, k)) end
    end
    RL_TRYERR[k] = (c or 0) + 1
    return nil
end
-- (lua106) enemy bodies are kept in tables across waves, and the game frees some of them later (pooled corpses).
-- IsValid() on a freed body reads garbage (its object index) and crashed the game inside UE4SS - 10-14 night: wave
-- starts and ~3 min after a death, "reading address 0x...04c". A tracked body is only touched while its address is in
-- the game's object table (lua108: checked by path name).
rlBodyAddr = rlBodyAddr or {}          -- (lua108) address -> object path of every tracked enemy body
local liveMap, liveAt = nil, -1
local function liveBodies()          -- (lua106) the game's live character list, refreshed at most every 0.25 s
    local now = os.clock()
    -- (lua146 perf) the scan costs 50-140 ms; bodies built since the last scan are added as they are constructed, so the
    -- scan only has to catch FREED bodies: every 4th wave start (armBatch) and otherwise at most every 2 minutes
    -- (lua306, laptop grind 06:20) a long / stuck wave has no wave starts to refresh the list: 10 s once the wave is older than 45 s
    local ttl = (rlWaveCountedAt and now - rlWaveCountedAt > 45) and 10.0 or 120.0
    if rlStallWaveNow and rlStallWaveNow == rlWaveNow then ttl = 3.0 end   -- (lua308, laptop grind 07:20) stalled wave: freed pooled bodies are likely
    if liveMap and now - liveAt < ttl then return liveMap end   -- (lua112) refreshed at every wave start by armBatch; mid-wave scans were 50 ms hitches
    local m = {}
    local ok = pcall(function()
        for _, o in ipairs(FindAllOf("SBCharacter") or {}) do
            local okA, a = pcall(function() return o:GetAddress() end)
            if okA and a then m[a] = true end
        end
    end)
    if not ok then m = {} end
    liveMap, liveAt = m, os.clock()
    rlLiveRefresh = (rlLiveRefresh or 0) + 1
    rlLiveMs = (rlLiveMs or 0) + (liveAt - now) * 1000
    return m
end
-- (lua279, active test 3 13:22:34 crash: UE4SS +0x71b7df the moment Schizo came back from the pause menu, retire watch
-- running) the live list is only rebuilt every 2 min; bodies the game freed while paused still looked valid. Unpausing
-- forces a fresh list, and every body loop holds while paused and for 1.5 s after.
function rlForceLiveRefresh() liveAt = -1000 end
function rlLoopsHold() return rlGamePausedNow == true or (rlUnpausedAt ~= nil and os.clock() - rlUnpausedAt < 1.5) end
rlBodyLoad = {}                                              -- (lua291) address -> map load the body was tracked in
rlGoneAddr = {}                                              -- (lua267) address -> true: tracked body destroyed, never touched again
rlNameOf, rlNameCheckOn = {}, true                         -- (lua240) debugflag "nonamecheck" turns it off
local function valid(o)
    if o == nil then return false end
    local to = type(o)
    if to ~= "userdata" and to ~= "table" then   -- (lua450) not a UObject: say who passed it, once
        local tb = (rlValidBadN or 0) < 5 and tostring(debug.traceback("", 2)) or ""; local site = tb:match("main%.lua:%d+") or "?"   -- (lua451) up to 5 different callers
        rlValidBadSites = rlValidBadSites or {}
        if tb ~= "" and not rlValidBadSites[site] then rlValidBadSites[site] = true; rlValidBadN = (rlValidBadN or 0) + 1; print("[RoguelikeMode] VALID non-object (" .. to .. "): " .. tostring(debug.traceback("", 2)):gsub("\n", " | "):sub(1, 600) .. "\n") end
        return false
    end
    local okA, a = pcall(function() return o:GetAddress() end)
    if okA and a and rlBodyAddr[a] then
        -- (lua110) a tracked body: only touched while it is in the game's live character list. lua108/109 looked it
        -- up by path with StaticFindObject, but that never finds level actors here and a failed lookup searches
        -- everything: 1-3 s of script time per wave by wave 7 (the wave-6+ lag). The list is refreshed at every wave
        -- start (when the game recycles / frees its pooled bodies) and otherwise at most every 3 s.
        -- (lua267, release active test 10-20 03:22: UE4SS +0x71b7df crash = IsValid() on a freed body, in the wave
        -- watchdog 2 min 40 s into the wave-10 boss fight; the live list is only refreshed every 4th wave / 2 min).
        -- Tombstone: once a tracked body reads as not valid (destroyed = pending kill, before the game frees it) it is
        -- never touched again and leaves the enemy list; a NEW body built at that address clears the tombstone.
        if rlGoneAddr[a] then return false end
        -- (lua291, exit crashes 10-25 01:57 / 02:42, same UE4SS +0x71b7df stack both times: the title map was up, the old
        -- Matrix 11 world still held 2 enemies, the live list was the in-run copy (2-min cache) and a queued body job called
        -- IsValid() on a body the game had just freed). A body tracked in an earlier map load is never touched again.
        if (rlBodyLoad[a] or -1) ~= (rlLoadCount or 0) then rlGoneAddr[a] = true; if rlRegistry then rlRegistry[a] = nil end; return false end
        if not liveBodies()[a] then rlGoneAddr[a] = true; if rlRegistry then rlRegistry[a] = nil end; return false end
    end
    if try(function() return o:IsValid() end) ~= true then
        if okA and a and rlBodyAddr[a] then
            rlGoneAddr[a] = true; rlGoneN = (rlGoneN or 0) + 1
            if rlRegistry then rlRegistry[a] = nil end
        end
        return false
    end
    -- (lua240, UE4SS 2952: no UObject array cache by default) a freed object's memory can be re-used by a NEW object
    -- at the same address; IsValid() then says yes and the mod calls methods meant for the old one on the new one
    -- (null reads inside UE4SS.dll: title idle, Boss Challenge list refill). The object's name is stored the first time
    -- an address is seen; a different name at that address = the old object is gone.
    if okA and a and rlNameCheckOn then
        local n = try(function() return o:GetFName():GetComparisonIndex() end)   -- (lua242) a number: no string building
        if n == nil then n = try(function() return o:GetFName():ToString() end) end
        if not n then return false end
        local k = rlNameOf[a]
        if k == nil then rlNameOf[a] = n
        elseif k ~= n then
            rlNameStats = (rlNameStats or 0) + 1
            if rlNameStats <= 20 then print(string.format("%s [RoguelikeMode] NAMECHECK: object at %x was name #%s, is now #%s - old handle dropped\n", os.date("%H:%M:%S"), a, tostring(k), tostring(n))) end
            rlNameOf[a] = n
            return false
        end
    end
    return true
end
-- (lua246, the 2952 wave-start freeze: spread() 400 ms per wave) on UE4SS 2952 one StaticFindObject costs 10-15 ms
-- (no UObject array cache: every lookup walks all objects), and the gate puffs alone made ~20 lookups per wave start.
-- Every lookup by path is now cached for this mod and its modules: classes / defaults (/Script/...) for the session,
-- everything else until the next map load. A cached object is only handed out while valid().
RL_SFO_CACHE, RL_SFO_STATS = {}, { hit = 0, miss = 0, t = 0 }
if not RL_SFO_ORIG then RL_SFO_ORIG = StaticFindObject end
StaticFindObject = function(path, ...)
    if type(path) ~= "string" or select("#", ...) > 0 then return RL_SFO_ORIG(path, ...) end
    local c = RL_SFO_CACHE[path]
    if c ~= nil and valid(c) then RL_SFO_STATS.hit = RL_SFO_STATS.hit + 1; return c end
    local t0 = os.clock()
    c = RL_SFO_ORIG(path)
    RL_SFO_STATS.miss = RL_SFO_STATS.miss + 1; RL_SFO_STATS.t = RL_SFO_STATS.t + (os.clock() - t0)
    if c ~= nil and valid(c) then RL_SFO_CACHE[path] = c else RL_SFO_CACHE[path] = nil end
    return c
end
function rlSfoForgetMap()
    for k in pairs(RL_SFO_CACHE) do if not k:find("^/Script/") then RL_SFO_CACHE[k] = nil end end
end
local rlPanelCls
local function isPanel(w)
    if not rlPanelCls or not valid(rlPanelCls) then rlPanelCls = try(function() return StaticFindObject("/Script/UMG.PanelWidget") end) end
    if not valid(rlPanelCls) then return true end              -- class not found: old behaviour
    local r = try(function() return w:IsA(rlPanelCls) end)
    if r == nil then return true end
    return r == true
end
-- (lua163) "hidden" for the script = hidden by the game (its pool flag) OR retired by us. The script no longer writes
-- bCharacterHiddenInGame: that is the game's own "free in the pool" flag, and setting it on a body the game had not
-- finished with let the pool hand it out again mid-despawn. All three in-run crashes on 10-17 were the same null read:
-- SBCharacter + 0x338 (CapsuleComponent) gone, at SB-Win64-Shipping.exe+0x20949e7.
rlRetiredPooled = {}
function rlHid(c)
    local a = try(function() return c:GetAddress() end)
    local g = try(function() return c.bCharacterHiddenInGame end)
    if a and g == true then rlPooledAt = rlPooledAt or {}; rlPooledAt[a] = os.clock() end   -- (lua280 B1-a) last seen in the game's pool (re-countability)
    if a and rlRetired and rlRetired[a] then
        if g == true then rlRetiredPooled[a] = true; return true end      -- the game has taken it into its pool
        if rlRetiredPooled[a] then                                       -- ...and handed it out again: a new spawn
            rlRetiredPooled[a] = nil
            if rlUnretireBody then pcall(rlUnretireBody, c) end
            return false
        end
        return true
    end
    return g
end
rlLuaTime = 0      -- (v27 perf) wall time spent inside safe() blocks (most of the mod's game-thread work)
rlLuaBy = rlLuaBy or {}   -- (lua109) time per safe() label, for the PERF line
local safeDepth = 0
-- (lua125) diagnostics: HITCH = one script block that held the game frame for 25 ms or more (named, so the stutters
-- can be traced to their cause); LOADTRACE = every script block that runs during a map load (the second-run crash
-- happens there - the last LOADTRACE line before a crash names what was running)
rlHitchMs = 25
RL_TRACE_QUIET = { ["perf"] = true, ["perf sample"] = true, ["fall guard"] = true, ["music volume"] = true }
rlQuitting = false   -- (lua189) set when the game starts quitting: every script block is skipped from then on
local function safe(label, fn)
    if rlQuitting then return end
    local t0 = os.clock()
    if rlLoadTrace and t0 - rlLoadTrace < 25 then print(string.format("%s [RoguelikeMode] LOADTRACE %s\n", os.date("%H:%M:%S"), label))
    elseif RL_FLAGS and RL_FLAGS.trace and RL_TITLE_TRACE_AT and not rlRunActive and t0 - RL_TITLE_TRACE_AT < 120 and not RL_TRACE_QUIET[label] then   -- (lua237) title map: 120 s; (lua492) debugflag trace only
        print(string.format("%s [RoguelikeMode] TITLETRACE %s\n", os.date("%H:%M:%S"), label)) end
    -- (lua154) crash breadcrumbs: while a run is live, name every block as it starts, so the last
    -- RUNTRACE line before a crash says what was running (the crash dumps carry no usable callstack)
    -- (lua492) TITLETRACE and RUNTRACE need debugflag 'trace': about 20 lines a second pushed the useful lines out of
    -- UE4SS.log. The crash crumbs below (crumbs.txt) name every block without it.
    if RL_FLAGS and RL_FLAGS.trace and rlRunActive and not rlRunOver and safeDepth == 0 and not RL_TRACE_QUIET[label] then   -- (lua160) beta builds too; (lua492) debugflag trace only
        print(string.format("%.3f [RoguelikeMode] RUNTRACE %s\n", t0, label))
    end
    if rlCrumbAll and safeDepth == 0 and not RL_TRACE_QUIET[label] and rlCrumb then rlCrumb(". " .. label) end   -- (lua314)
    safeDepth = safeDepth + 1
    local ok, err = pcall(fn)
    safeDepth = safeDepth - 1
    local dt = os.clock() - t0
    if safeDepth == 0 then rlLuaTime = rlLuaTime + dt end      -- (lua109) nested blocks were counted twice
    rlLuaBy[label] = (rlLuaBy[label] or 0) + dt
    if safeDepth == 0 and dt * 1000 >= rlHitchMs then
        print(string.format("%s [RoguelikeMode] HITCH %s %.0f ms (wave %s)\n", os.date("%H:%M:%S"), label, dt * 1000, tostring(rlWaveNow)))
    elseif safeDepth > 0 and dt * 1000 >= 40 then                   -- (lua335) which inner block made the outer one slow
        print(string.format("%s [RoguelikeMode] HITCH in depth %d: %s %.0f ms (wave %s)\n", os.date("%H:%M:%S"), safeDepth, label, dt * 1000, tostring(rlWaveNow)))
    end
    if not ok then log("ERROR in " .. label .. ": " .. tostring(err)) end
end
-- (v27 perf) class names never change: cache them per object address (cleared when the registry drops a body)
local clsCache = {}
local function className(o)
    local ok, a = pcall(function() return o:GetAddress() end)
    if ok and a and clsCache[a] then return clsCache[a] end
    local n = o:GetClass():GetFName():ToString()
    if ok and a then clsCache[a] = n end
    return n
end
rlClsCache = clsCache
DEBUG = false                                 -- (v27 perf) per-enemy diagnostics off: logging every body every wave cost frames
local function dlog(msg) if DEBUG then log(msg) end end
local function dist3d(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2) / 100 end
-- (lua70) register each UFunction hook at most once per session (a retry after a partly failed hook setup used to
-- register the same hooks again, and every duplicate fired the title-entry re-apply once more)
local hookedPaths = {}
local function hookOnce(path, pre, post)
    if hookedPaths[path] then return true end
    local ok, err = pcall(function()
        if post then RegisterHook(path, pre, post) else RegisterHook(path, pre) end
    end)
    if ok then hookedPaths[path] = true end
    return ok, err
end

-- (lua218) Retry crashed twice although the Retry button was hidden + disabled and its press delegate never fired
-- (13:36:58): the game's retry runs another way. Dump the game instance's retry / challenge state on the results
-- screen and when the title map loads, to find the flag that sends the title straight back into the arena.
function rlRetryDump(where)
    if not (RL_FLAGS and RL_FLAGS.diag) then return end      -- (lua256) reads every property value: diagnostics only
    local pat = { "retry", "restart", "again", "challenge", "boss", "replay", "continue", "travel", "next" }
    for _, cn in ipairs({ "GameInstance", "SBBossChallengeSubsystem", "SBGameInstance" }) do
        local o = FindFirstOf(cn)
        if o and o.IsValid and o:IsValid() then
            local out, cl, depth = {}, o:GetClass(), 0
            while cl and depth < 6 do
                pcall(function() cl:ForEachProperty(function(pr)
                    local n = pr:GetFName():ToString(); local l = n:lower()
                    for _, k in ipairs(pat) do if l:find(k) then
                        local ok, v = pcall(function() return o[n] end)
                        if ok and (type(v) == "number" or type(v) == "boolean") then out[#out + 1] = n .. "=" .. tostring(v)
                        elseif ok and v ~= nil then out[#out + 1] = n .. "=<" .. type(v) .. ">" end
                        break
                    end end
                end) end)
                local ok2, sc = pcall(function() return cl:GetSuperStruct() end)
                if ok2 and sc and sc.IsValid and sc:IsValid() then cl = sc else cl = nil end
                depth = depth + 1
            end
            print(string.format("%s [RoguelikeMode] RETRYDUMP %s %s: %s\n", os.date("%H:%M:%S"), where, cn, table.concat(out, ", "):sub(1, 1800)))
        end
    end
end
-- (lua189, playtest 10-17 #51: UE4SS.dll+0x71b7df on exit with Lua on the stack) when the game starts quitting, stop
-- every mod loop before the engine tears the world down: delayed callbacks touching freed objects crash UE4SS
function rlOnQuit(why)
    if rlQuitting then return end
    log("game is quitting (" .. tostring(why) .. "): every mod loop stopped")
    pcall(function() if rlBgmMute and rlBgmSaved then rlBgmMute(false) end end)   -- give the player's music back first
    pcall(function() if rlStopRunLoops then rlStopRunLoops() end end)
    pcall(function() if rlCancelTitleWait then rlCancelTitleWait() end end)
    rlRunActive = false; rlRunOver = true
    rlQuitting = true
end
do
    -- (lua256, Fable diagnosis: no hooks on native functions) QuitGame / ConsoleCommand are native: not hooked any more.
    -- debugflag "quithook" brings them back (the lua189 exit crash guard).
    local okQ, okC = false, false
    if RL_FLAGS and RL_FLAGS.quithook then
    okQ = hookOnce("/Script/Engine.KismetSystemLibrary:QuitGame", function() rlOnQuit("QuitGame") end)
    okC = hookOnce("/Script/Engine.PlayerController:ConsoleCommand", function(self, cmd)
        local c = try(function() return cmd:get():ToString() end) or ""
        c = c:lower()
        if c:match("^%s*quit") or c:match("^%s*exit") then rlOnQuit("console " .. c) end
    end)
    end
    log("quit hooks: " .. ((RL_FLAGS and RL_FLAGS.quithook) and ("QuitGame " .. (okQ and "ok" or "FAILED") .. ", ConsoleCommand " .. (okC and "ok" or "FAILED")) or "off (lua256)"))
end

-- (lua256, Fable diagnosis) BREADCRUMBS: Mods\RoguelikeMode\crumbs.txt gets one line before each risky engine call in
-- the wave path (spread, aggro, tint, blinks, watchdog), flushed at once. If the game dies without a dump, the last line
-- names the call. 4000 lines per file, then it moves to crumbs_prev.txt. debugflag "nocrumbs" turns it off.
RL_CRUMB_N = 0
RL_CRUMB_ROT = 40000       -- (lua314) lines per file (was 4000: with crumbs everywhere that was well under a minute)
rlCrumbAll = true          -- (lua314) crumbs on every map; debugflags 'nocrumbs' (all off) / 'lesscrumbs' (run crumbs only) - see below
function rlCrumb(tag)
    if RL_FLAGS and RL_FLAGS.nocrumbs then return end
    if not RL_CRUMB_F then
        if not RL_MOD_DIR or RL_CRUMB_FAILED then return end
        if not RL_CRUMB_KEPT then          -- (lua314) the previous session's crumbs (often the crash) survive the next game start
            RL_CRUMB_KEPT = true
            pcall(os.remove, RL_MOD_DIR .. "\\crumbs_lastsession.txt"); pcall(os.rename, RL_MOD_DIR .. "\\crumbs.txt", RL_MOD_DIR .. "\\crumbs_lastsession.txt")
        end
        RL_CRUMB_F = io.open(RL_MOD_DIR .. "\\crumbs.txt", "w")
        if not RL_CRUMB_F then RL_CRUMB_FAILED = true; return end
    end
    RL_CRUMB_N = RL_CRUMB_N + 1
    RL_CRUMB_F:write(string.format("%s %.3f w%s %s\n", os.date("%H:%M:%S"), os.clock(), tostring(rlWaveNowG or "-"), tostring(tag)))
    RL_CRUMB_F:flush()
    if RL_CRUMB_N % RL_CRUMB_ROT == 0 then
        RL_CRUMB_F:close(); RL_CRUMB_F = nil
        pcall(os.remove, RL_MOD_DIR .. "\\crumbs_prev.txt"); pcall(os.rename, RL_MOD_DIR .. "\\crumbs.txt", RL_MOD_DIR .. "\\crumbs_prev.txt")
    end
end
-- (lua256) moves an actor without K2_SetActorLocation: that call has an FHitResult OUT parameter the script filled from an
-- empty Lua table ({}), one of the "struct built from a Lua table" patterns suspected for the heap corruption. TeleportTo
-- takes only a location and a rotation.
function rlMoveActor(a, loc, yaw, tag)
    if not (a and a.IsValid and a:IsValid()) then return false end
    if rlEnemyMoveBlocked and rlEnemyMoveBlocked(a, tag) then return false end
    if yaw == nil then yaw = (function() local ok, r = pcall(function() return a:K2_GetActorRotation().Yaw end); return ok and r or 0.0 end)() end
    rlCrumb("TeleportTo " .. tostring(tag))
    local ok, r = pcall(function() return a:K2_TeleportTo({ X = loc.X, Y = loc.Y, Z = loc.Z }, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) end)
    return ok and r
end

-- generated data (datamod/build_v15.py): spawn row id -> wave, and the 50 run modifiers
local GEN = { SPAWN_WAVE = {}, MODS = {} }
do
    local ok, g = pcall(require, "generated")
    if not ok then
        local src = try(function() return debug.getinfo(1, "S").source end) or ""
        local dir = src:match("^@(.*[/\\])[^/\\]+$")
        if dir then ok, g = pcall(dofile, dir .. "generated.lua") end
    end
    if ok and type(g) == "table" then GEN = g else print("[RoguelikeMode] generated.lua missing: " .. tostring(g) .. "\n") end
end
local function spawnWaveOf(c)
    local id = try(function() return c.BroadcastSpawnInfo.EventSpawnId end)
    -- (lua298, roster data 1025r) rows added for bigger waves: low id 38000 + (tier-1)*400 + wave*20 + k on any tier's base
    if id and id > 0 and (id // 1000000 == 1692 or RL_ARENA_ID_BASES[id // 1000000]) then
        local low = id % 1000000
        if low >= 38000 and low < 40000 then return ((low - 38000) % 400) // 20, id end
    end
    -- (lua281/282) arena clones (D2 1593, D3 1291, D4 1391, D5 1892 million): same wave as the D1 row they copy
    if id and id > 0 and RL_ARENA_ID_BASES[id // 1000000] then
        local low = id % 1000000
        local d1 = (low == 24001) and 1692024001 or (low > 30000 and low < 40000 and (1692000000 + low)) or nil
        if d1 then return GEN.SPAWN_WAVE[d1], id end
    end
    return id and GEN.SPAWN_WAVE[id] or nil, id
end
rlSpawnWaveOf = spawnWaveOf      -- (lua188) for the wave watchdog

-- splash text, wave counter and announcer voice (announcer.lua next to this file)
local ann = nil
do
    local ok, mod = pcall(require, "announcer")
    if not ok then
        local src = try(function() return debug.getinfo(1, "S").source end) or ""
        local dir = src:match("^@(.*[/\\])[^/\\]+$")
        if dir then ok, mod = pcall(dofile, dir .. "announcer.lua") end
    end
    if ok and type(mod) == "table" then
        ann = mod
        safe("announcer init", function() ann.init({ log = log, try = try, valid = valid, safe = safe }) end)
        ann.volFn = function() return rlMusicVolume and rlMusicVolume() or 1 end     -- (lua189)
    else
        log("announcer not loaded: " .. tostring(mod))
    end
end
-- (v21) our own menu over the boss challenge screen + unlock progress (spmenu.lua next to this file)
local menu = nil
do
    local ok,audio=pcall(require,"spaudio")
    if not ok and ann and ann.dir() then ok,audio=pcall(dofile,ann.dir():gsub("\\Announcer$","\\Scripts\\spaudio.lua")) end
    if ok and ann and ann.dir() then
        RL_AUDIO=audio;audio.init(ann.dir():gsub("\\Announcer$",""));ann.audio=audio
        audio.onChanged=function(kind)
            if kind=="music" and ann.track then ann.musicVolume(rlMusicVolume()) end
        end
    else log("audio presets unavailable: " .. tostring(audio)) end
end
-- (lua486) SBO mode: sbo.lua (next to this file) reads Stellar Blade Online's files in Mods\StellarCoop\ and writes
-- SP's in this mod's folder. RL_SBO stays nil when it cannot load: SP then plays as without SBO.
do
    local ok, mod = pcall(require, "sbo")
    if not ok then
        local src = try(function() return debug.getinfo(1, "S").source end) or ""
        local dir = src:match("^@(.*[/\\])[^/\\]+$")
        if dir then ok, mod = pcall(dofile, dir .. "sbo.lua") end
    end
    if ok and type(mod) == "table" and ann and ann.dir() then
        RL_SBO = mod
        mod.init({ dir = ann.dir():gsub("\\Announcer$", ""), log = log, io = {
            read = function(p) local f = io.open(p, "rb"); if not f then return nil end; local t = f:read("*a"); f:close(); return t end,
            write = function(p, t) local f, e = io.open(p, "wb"); if not f then return false, e end; local w, we = f:write(t); f:close(); return w ~= nil, we end,   -- (lua486) false plus the reason, which sbo.write logs
            remove = os.remove, rename = os.rename,
            exists = function(p) local f = io.open(p, "rb"); if f then f:close() end; return f ~= nil end } })
    else
        log("sbo not loaded: " .. tostring(mod))
    end
end
-- (lua486) SBO mode: the one result of the armed run (ended clear, fail or quit), then the run is no longer armed
function rlSboResult(ended, waves, subboss, final)   -- (online) final: the host won (ended=host pays the final bonus)
    local a = rlSbo
    if not (a and RL_SBO) then return end
    if ended == "quit" and a.role == "guest" then ended = "left" end   -- (online) a guest who leaves the host's run
    if rlWaveFile then rlWaveFile("end") end   -- (online) sbo-wave.txt: the run ended
    rlSbo = nil
    local ok, w = pcall(function() return RL_SBO.write("sbo-result.txt", RL_SBO.result_text(RL_SBO.result_for(a, ended, waves, subboss, ended == "clear" or final == true, rlJoined))) end)   -- (online) joined= the first wave played
    log("SBO mode: result " .. a.run .. " " .. ended .. (a.why and (" (" .. a.why .. ")") or "") .. ((ok and w) and "" or (" NOT WRITTEN: " .. tostring(w))))   -- (lua491) why=waves: a raid lost to the waves
end
-- (lua491) an SBO raid (kind=raid) is armed and has no result yet: the tier's final boss alone, no wave may start
function rlRaidLive() return rlSbo ~= nil and rlSbo.kind == "raid" end
-- (online) the raid's starter guards: a raid, or a run she joined mid-way (rlJoined) for the rest of it. Her starter enemy
-- lives (its death starts the stage's waves): no RL_AE_KillMobs (boss bodies force-killed), no straggler pull, no stall guard.
function rlStarterKept() return rlRaidLive() or (rlJoined ~= nil and rlRunActive == true) end
-- (lua491) RL_AE_KillMobs during a raid: it kills every RL_Mob body near EVE, the starter enemy too. The starter's death
-- starts the stage's waves. Only the boss bodies are force-killed (the boss's own clear, as BOSS FROZEN and HP STUCK want it).
function rlRaidKillBoss()
    local n = 0
    for a, c in pairs(rlRegistry or {}) do
        if bossBodies and bossBodies[a] and valid(c) and not rlIsDeadNow(c) then rlForceKill(c, "raid boss", true); n = n + 1 end
    end
    log(string.format("%s: RL_AE_KillMobs not sent (it would kill the starter enemy) - %d boss bodies force-killed", rlRaidLive() and "RAID" or "JOIN", n))
    return n > 0
end
-- (lua488) SBO mode: a refused start SBO waits for. The result says ended=quit and why=<word>, so SBO brings EVE back.
function rlSboRefuse(req, word)
    local ok, w = pcall(function() return RL_SBO.write("sbo-result.txt", RL_SBO.refused_text(req, word)) end)
    log("SBO mode: result " .. req.run .. " quit (" .. word .. ")" .. ((ok and w) and "" or (" NOT WRITTEN: " .. tostring(w))))
end
-- (lua488) SBO mode, LoadMap pre-hook: SBO starts the Boss Challenge natively from the co-op save, so SP's menu never
-- opened. The run is armed from SBO's request: the tier from the request, SBO mode's lock rule (Omega = D5 cleared), a
-- guest on any tier. RL_SBO.start refuses a run with a result and a request seen at an earlier map load (rlSboSeenRun).
-- Sets rlDifficulty and rlFinalChallenge and gives true when armed. Not in the unattended test loop, not without SBO.
function rlSboStart()
    if not RL_SBO or AUTOTEST or not rlSboInstalled() then return false end
    local req, why = RL_SBO.request()
    if not req then return false end
    local s, word
    s, why, word = RL_SBO.start(req, RL_SBO.last_result_run(), rlSboSeenRun, function(t) return menu and menu.unlocked and menu.unlocked(t, true) end)
    if not s then
        log("SBO mode: start not armed (" .. tostring(why) .. ")")
        if word then rlSboRefuse(req, word) end
        return false
    end
    -- (lua488 P2) the census after SBO's reload found the old arena still in memory (the known second-run crash): SP
    -- plays no run on this load. SBO gets a result (why=restart) and brings EVE back.
    if rlArenaLeaked and not (RL_FLAGS and RL_FLAGS.nosafety) then
        log("SAFETY NET: SBO's start refused (old arena still in memory)")
        rlSboRefuse(req, "restart")
        return false
    end
    rlDifficulty, rlFinalChallenge = s.difficulty, s.omega
    log(string.format("SBO mode: start %s tier %d role %s", req.run, req.tier, req.role))
    return true
end
-- (lua486) SBO mode: menu.record with the armed run's sbo_* argument. With SBO installed a run SBO did not arm
-- (rlSboNoCount) records nothing: its rewards are bought in SBO, so it must not earn standalone ones.
function rlRecord(tier, kind, w)
    if rlSboNoCount then log("SBO mode: run not armed, not counted (" .. tostring(kind) .. ")"); return {} end
    if rlRaidLive() then log("SBO mode: raid, not counted (" .. tostring(kind) .. ")"); return {} end   -- (lua491) SBO pays a raid, SP's menu does not
    return menu.record(tier, kind, w, rlSbo and { guest = rlSbo.role == "guest", open = rlSbo.open })
end
do
    local ok, mod = pcall(require, "spmenu")
    if not ok then
        local src = try(function() return debug.getinfo(1, "S").source end) or ""
        local dir = src:match("^@(.*[/\\])[^/\\]+$")
        if dir then ok, mod = pcall(dofile, dir .. "spmenu.lua") end
    end
    if ok and type(mod) == "table" and ann then
        menu = mod
        if RL_SBO then menu.sbo, menu.bought = RL_SBO, RL_SBO.bought end   -- (lua486) before init: M.load reads the bought list
        safe("menu init", function() menu.init({ log = log, try = try, valid = valid, safe = safe, dir = ann.dir():gsub("\\Announcer$", ""), audio = RL_AUDIO,
            tiers = DIFFICULTIES,   -- (lua488) the tier names of SBO's catalogue (sbo-catalogue.txt tier= lines)
            sfx = function(c) if ann and ann.sfx then ann.sfx(c) end end,
            -- (lua113, user 10-14 04:03) the Survival Protocol menu plays one of our tracks
            menuMusic = function(on)
                if not (ann and ann.music) or rlRunActive then return end
                if on and menu.musicSilent then return end                   -- (lua295) stopped by the player: stays silent
                if on then
                    ann.music("full\\d2_a", true, 1500); log("MUSIC menu -> d2_a (Arena Protocol)")
                    if rlBgmMute then rlBgmMute(true) end              -- (lua114) the Boss Challenge music played under it
                    if rlBgmSilence then rlBgmSilence("menu") end      -- (lua116) the volume setting only reaches new sounds
                else
                    if ann.track and (tostring(ann.track):find("d2_a") or menu.playingId) then ann.musicStop(1000) end
                    menu.playingId = nil; menu.musicSilent = false        -- (v32) the music player's pick ends with the menu
                    if rlBgmMute and os.clock() - (rlBattleStartAt or -100) > 15 then rlBgmMute(false) end
                end
            end }) end)
    else
        log("menu not loaded: " .. tostring(mod))
    end
end
-- (lua282, 0.1.3 full build, Schizo 10-24 decision C) SP STATE FILE: Mods\RoguelikeMode\sp_state.lua next to progress.txt.
-- Holds the last 3 runs (tier, sub-boss, final boss, result, wave, time) for the cross-run boss anti-repeat, and personal
-- bests. progress.txt stays the authority for unlocks. Read as text and evaluated with an empty environment (no code can
-- run), checked with an FNV-1a checksum, written tmp -> verify -> bak -> rename. A file that fails is quarantined
-- (sp_state.corrupt_1/_2) and the .bak is tried. A newer schema version is used read-only. No failure ever blocks a run.
RL_STATE_V = 1
do
local function stFnv(str)
    local h = 2166136261
    for i = 1, #str do h = ((h ~ str:byte(i)) * 16777619) & 0xffffffff end
    return string.format("%08x", h)
end
local function stSer(v, ind)
    ind = ind or ""
    local t = type(v)
    if t == "number" then return (math.type(v) == "integer") and tostring(v) or string.format("%.3f", v)
    elseif t == "boolean" then return tostring(v)
    elseif t == "string" then return string.format("%q", v)
    elseif t ~= "table" then return "nil" end
    local keys, arr = {}, (#v > 0)
    if arr then local out = {}; for _, x in ipairs(v) do out[#out + 1] = ind .. "  " .. stSer(x, ind .. "  ") end; return "{\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "}" end
    for k in pairs(v) do if type(k) == "string" and k ~= "ck" then keys[#keys + 1] = k end end
    table.sort(keys)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = ind .. "  " .. k .. " = " .. stSer(v[k], ind .. "  ") end
    return "{\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "}"
end
local function stPath(ext) return RL_MOD_DIR and (RL_MOD_DIR .. "\\sp_state." .. ext) or nil end
local function stReadFile(p)
    local f = p and io.open(p, "r"); if not f then return nil, "missing" end
    local txt = f:read("a") or ""; f:close()
    local chunk = load(txt, "sp_state", "t", {})
    if not chunk then return nil, "does not parse" end
    local ok, t = pcall(chunk)
    if not ok or type(t) ~= "table" then return nil, "not a table" end
    if type(t.ck) ~= "string" or stFnv(stSer(t)) ~= t.ck then return nil, "checksum" end
    if math.type(t.v) ~= "integer" then return nil, "no version" end
    return t
end
local function stClean(t)                    -- field validation: a bad field is dropped, not the whole file
    local out = { v = t.v, seq = math.type(t.seq) == "integer" and t.seq or 0, runs = {}, best = {} }
    for _, r in ipairs(type(t.runs) == "table" and t.runs or {}) do
        if type(r) == "table" and math.type(r.tier) == "integer" and r.tier >= 1 and r.tier <= 6 then
            out.runs[#out.runs + 1] = { t = math.type(r.t) == "integer" and r.t or 0, tier = r.tier, sub = type(r.sub) == "string" and r.sub or nil,
                fin = type(r.fin) == "string" and r.fin or nil, result = type(r.result) == "string" and r.result or "?", wave = math.type(r.wave) == "integer" and r.wave or 0 }
            if #out.runs >= 3 then break end
        end
    end
    for k, b in pairs(type(t.best) == "table" and t.best or {}) do
        if type(k) == "string" and type(b) == "table" then out.best[k] = { time = math.type(b.time) == "integer" and b.time or nil, wave = math.type(b.wave) == "integer" and b.wave or nil } end
    end
    return out
end
function rlStateLoad()
    rlState, rlStateReadOnly = { v = RL_STATE_V, seq = 0, runs = {}, best = {} }, false
    if not RL_MOD_DIR then return rlState end
    for _, ext in ipairs({ "lua", "tmp", "bak" }) do
        local t, why = stReadFile(stPath(ext))
        if t then
            rlState = stClean(t)
            if t.v > RL_STATE_V then rlStateReadOnly = true; log("SP STATE: written by a newer version (v" .. t.v .. ") - used read-only") end
            if ext ~= "lua" then log("SP STATE: sp_state.lua unusable, restored from sp_state." .. ext) end
            return rlState
        elseif why ~= "missing" then
            pcall(os.remove, stPath("corrupt_2")); pcall(os.rename, stPath("corrupt_1"), stPath("corrupt_2"))
            pcall(os.rename, stPath(ext), stPath("corrupt_1"))
            log("SP STATE: sp_state." .. ext .. " " .. why .. " - quarantined as sp_state.corrupt_1")
        end
    end
    return rlState
end
function rlStateSave()
    if not rlState or rlStateReadOnly or not RL_MOD_DIR then return false end
    local ok, err = pcall(function()
        rlState.v = RL_STATE_V; rlState.seq = (rlState.seq or 0) + 1
        local body = stSer(rlState)
        local txt = "-- Survival Protocol state (anti-repeat history and bests). Safe to delete.\nreturn " ..
            body:sub(1, -2) .. "  ,ck = " .. string.format("%q", stFnv(body)) .. "\n}\n"
        local f = assert(io.open(stPath("tmp"), "w")); f:write(txt); f:close()
        assert(stReadFile(stPath("tmp")), "tmp did not verify")
        pcall(os.remove, stPath("bak"))
        local cur = io.open(stPath("lua"), "r"); if cur then cur:close(); assert(os.rename(stPath("lua"), stPath("bak"))) end
        assert(os.rename(stPath("tmp"), stPath("lua")))
    end)
    if not ok then log("SP STATE: write failed (" .. tostring(err) .. ") - history kept in memory for this session") end
    return ok
end
function rlStateRunEnd(result, waveReached)
    if rlEBRunSummary then rlEBRunSummary(result) end                      -- (lua283)
    pcall(function()
        if not rlState then rlStateLoad() end
        local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
        local r = { t = os.time(), tier = d, sub = rlBossPick and rlBossPick[1] and rlBossPick[1].key or nil,
            fin = rlBossPick and rlBossPick[2] and rlBossPick[2].key or nil, result = result, wave = math.floor(waveReached or 0) }
        table.insert(rlState.runs, 1, r); while #rlState.runs > 3 do table.remove(rlState.runs) end
        local key = "D" .. d
        local b = rlState.best[key] or {}
        if (r.wave or 0) > (b.wave or 0) then b.wave = r.wave end
        if result == "win" and rlRunArmedAt then
            local secs = math.floor(os.clock() - rlRunArmedAt)
            if not b.time or secs < b.time then b.time = secs end
        end
        rlState.best[key] = b
        local ok = rlStateSave()
        log(string.format("SP STATE: run recorded (D%d %s, wave %d, bosses %s / %s)%s", d, result, r.wave, tostring(r.sub), tostring(r.fin), ok and "" or " - not written"))
    end)
end
end

-- (lua196) test switches for the second-run crash hunt: Mods\RoguelikeMode\debugflags.txt, words on the first line
-- ("nohazards" = hazards module not loaded). Missing file = everything on (the normal case).
RL_FLAGS = {}
do
    local src = try(function() return debug.getinfo(1, "S").source end) or ""
    local dir = src:match("^@(.*)[/\\][Ss]cripts[/\\][^/\\]+$")
    RL_MOD_DIR = dir
    if rlStateLoad then pcall(rlStateLoad) end     -- (lua282)
    local f = dir and io.open(dir .. "\\debugflags.txt", "r")
    if f then local l = f:read("*l") or ""; f:close(); for w in l:gmatch("%a+") do RL_FLAGS[w:lower()] = true end end
    -- (lua391) removals off unless debugflags says 'removals'
    if not RL_FLAGS.removals then for _, k in ipairs({ "nofloor", "noswap", "nocarryover", "noleftover", "nozombie" }) do RL_FLAGS[k] = true end end
    if RL_FLAGS.lesscrumbs then rlCrumbAll = false end      -- (lua314) back to the run-only crumbs
    local t = {}; for k in pairs(RL_FLAGS) do t[#t + 1] = k end
    log("debug flags: " .. (#t > 0 and table.concat(t, " ") or "none"))
    -- (lua197) round 2 of the second-run crash hunt (hazards were cleared at 21:44)
    if RL_FLAGS.noaggro then RL_AGGRO = false end
    if RL_FLAGS.nogates then RL_GATES = 1 end
    if RL_FLAGS.nonamecheck then rlNameCheckOn = false end      -- (lua240)
end
-- (lua277k) laptop test-bench switches: Mods\RoguelikeMode\benchflags.txt (the stress harness deletes debugflags.txt but
-- not this file; never shipped). "noarrivalfx" = no wave-arrival effects (the GTX 1650 test laptop froze on them 6 times).
RL_BENCH = {}
pcall(function()
    local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\benchflags.txt", "r")
    if f then local l = f:read("*l") or ""; f:close(); for w in l:gmatch("%a+") do RL_BENCH[w:lower()] = true end end
    local t = {}; for k in pairs(RL_BENCH) do t[#t + 1] = k end
    log("bench flags: " .. (#t > 0 and table.concat(t, " ") or "none"))
    -- (lua303) laptop unlock grind: the harness deletes debugflags.txt, so "nosafety" (runs chained in one game session) also works here
    if RL_BENCH.nosafety then RL_FLAGS = RL_FLAGS or {}; RL_FLAGS.nosafety = true end
end)
-- (lua237) which UE4SS build is running (Nexus 2952 v1.3 = Git SHA 08a0733; the supported builds are in RL_UE4SS_BUILDS; Chrisr0 Build 6 =
-- d3d1004). The log line names the build by its SHA, because the version text alone does not tell the builds apart (the 1.3
-- package logs "v3.0.1 Beta #0", SBO UE4SS logs "v4.0.0"). The menu warning (lua330) names any SHA not in this table.
-- (lua486) SBO UE4SS logs "v4.0.0" with its own SHA: 9a61a393 (SBO's pinned UE4SS.dll) or 4c8e4f4d (a UE4SS.dll built
-- with SBO's tools/ue4ss_build.py). The SHA alone names a build: any other v4.0.0 DLL stays unknown and keeps the menu
-- warning (the official one can freeze, UE4SS issue 1504). The menu warning (lua330) reads this table too.
RL_UE4SS_BUILDS = {
    -- (lua262, decision 10-19 21:11: the mode targets Nexus #148 only; its current file SB-UE4SS-3.1.0-20250927 is
    -- SB-UE4SS_v3.1.0-6, the same UE4SS.dll as Chrisr0 Build 6 = SHA d3d1004)
    d3d1004 = "Nexus #148 UE4SS 3.1.0 for StellarBlade (Chrisr0 3.1.0-6) - supported",
    ["08a0733"] = "Nexus 2952 SB UE4SS 1.3 (RevOGUwU) - supported (lua330 1.3 port; the 2952 safety branches stay on)",
    ["9a61a393"] = "SBO UE4SS v4.0.0 (SBO's UE4SS.dll) - supported",
    ["4c8e4f4d"] = "SBO UE4SS v4.0.0 (SBO's UE4SS.dll built with tools/ue4ss_build.py) - supported",
}
pcall(function()
    local src = try(function() return debug.getinfo(1, "S").source end) or ""
    local dir = src:match("^@(.*)[/\\]Mods[/\\][^/\\]+[/\\][Ss]cripts[/\\][^/\\]+$")
    local f = dir and io.open(dir .. "\\UE4SS.log", "r")
    local head = f and (f:read(4000) or "") or ""; if f then f:close() end
    local sha = head:match("Git SHA #(%x+)")
    local mvl = dir and io.open(dir .. "\\MemberVariableLayout.ini", "r"); if mvl then mvl:close() end
    local name = RL_UE4SS_BUILDS[sha] or ("unknown build" .. (mvl and ", has MemberVariableLayout.ini" or ""))   -- (lua486) the table above
    RL_UE4SS_SHA = sha
    log("UE4SS build: Git SHA " .. tostring(sha) .. " = " .. name .. " | timers: " .. RL_TIMER_MODE)
end)
-- (v23) wave hazards + portrait helper (hazards.lua next to this file)
local hz = nil
-- (lua281, Difficulty 2, Schizo 16:40 "each difficulty gets its own arena") ARENA PROFILES. ARENA / SPAWN / ARENA_RADIUS_M are
-- the same upvalues every check uses; rlApplyArena(d) fills them from the difficulty's profile when a run is armed and on
-- every map load. Data side (pak lua281 / data_d2): D2 = BC_RL_D2 on Zone_WLB_Boss_Behemoth, every wave / boss row and
-- phase cloned as RL2_* (spawn ids 1593xxxxxx), finish event WLB_Boss_Behemoth_ZoneE_003. D1 and D3-D5 stay on Mann's stage.
RL_ARENAS = {
    e04 = { key = "e04", name = "Xion Presence Chamber", centre = { X = 31820.0, Y = -1275.0, Z = -34660.0 }, radius = 80,
            spawn = { X = 34300.0, Y = -1330.0, Z = -34660.0 }, arc = 110, gateR = nil, intro = "Mann_Entrance",
            revive = "Chamber_Phase_Battle_Mann", finish = "Xion_Boss_Mann_ZoneE_008", prefix = "RL_", tag = "ARENA E-04",
            start = { X = 31020.0, Y = -1275.0, Z = -34560.0, yaw = 0.0 } },      -- (lua284) 8 m from the centre, facing the spawn point
    -- Great Desert, the Behemoth arena (recon 10-23 16:45 / 16:52, arenaprobe): round floor, walkable radius ~27 m, floor
    -- Z -19930..-19914, Eve enters down the NW ramp (starts 56 m out at X 83597 Y -65747 Z -19490), stage boss start 14 m
    -- from the centre. No post-process volumes; 5 directional + 2 sky lights.
    e05 = { key = "e05", name = "Great Desert - Behemoth Arena", centre = { X = 88408.0, Y = -68251.0, Z = -19929.0 }, radius = 70,
            spawn = { X = 90840.0, Y = -70042.0, Z = -19927.0 }, arc = 220, gateR = 1900, intro = "Behemoth",
            revive = "^%$never%$", finish = "WLB_Boss_Behemoth_ZoneE_003", prefix = "RL2_", tag = "ARENA E-05",
            edgeR = 4000, floorZ = -19929.0, edgeDrop = 470, calibrate = true,
            start = { X = 87603.0, Y = -67658.0, Z = -19829.0, yaw = -36.4 } },   -- (lua284) 10 m from the centre, facing the spawn point
}
-- (lua282) D3-D5 arenas from the handoff's recommended picks (data rows built 10-24: sp_build_data_1024b). RECON PENDING: centre,
-- floor, radius, intro and edges are not measured yet, so these profiles run in "recon mode": the spawn point AND the arena
-- centre are learned from the first enemy (SPAWN CALIBRATE), the act-on radius is wide (90 m), no edge guard. The tiers are
-- gated in the menu (open_tiers.txt opens them for testing). Omega (row 6) runs on the D5 stage, so it shares D5's arena.
-- (lua290) Matrix 11 measured in D3 scout 2 (10-25 02:05-02:18, 57 Eve samples without the 0,0 points): fight floor Z 4390..4411,
-- Eve stayed inside X 31000..33569 / Y -63839..-60636 (18 m from her average at most), calibrated spawn X 33153 Y -63522 Z 4394,
-- stage start 38 m out (X 30893 Y -58651). Edges not measured yet: recon log stays on, no edge guard, spawn still calibrates.
RL_ARENAS.m11 = { key = "m11", name = "Matrix 11 - Rail Yard (Stalker)", centre = { X = 32400.0, Y = -62300.0, Z = 4394.0 }, radius = 60,
    spawn = { X = 33153.0, Y = -63522.0, Z = 4394.0 }, arc = 220, gateR = 1500, intro = "Sawshark", revive = "^%$never%$",
    finish = "ME_Boss_Sawshark_ZoneE_008", prefix = "RL3_", tag = "ARENA M-11", calibrate = true, recon = true, measured = true, floorZ = 4394.0,
    start = { X = 31980.0, Y = -61619.0, Z = 4494.0, yaw = -58.4 } }     -- 8 m from the centre, facing the spawn point
-- (lua297) Spire 4 measured in the D4 scout (10-25 03:16-03:23, waves 1-11, 41 Eve samples on the floor): fight floor Z 139450..139558
-- (flat), Eve inside X -1821..1862 / Y -229105..-224286 (35 m from her average at most), calibrated spawn X -770 Y -225640 Z 139513
-- (7 m from the centre), the stage drops Eve ~45 m out on +Y. Start spot 10 m on the far side of the centre, facing the spawn.
RL_ARENAS.s04 = { key = "s04", name = "Spire 4 - Central Core (Democrawler)", centre = { X = -500.0, Y = -226300.0, Z = 139505.0 }, radius = 60,
    spawn = { X = -770.0, Y = -225640.0, Z = 139513.0 }, arc = 220, gateR = 1500, intro = "Crawler", revive = "^%$never%$",
    finish = "SE_Boss_Crawler_E_ZoneWarp_001", prefix = "RL4_", tag = "ARENA S-04", calibrate = true, recon = true, measured = true,
    floorZ = 139505.0, start = { X = -500.0, Y = -227300.0, Z = 139605.0, yaw = 99.2 } }
-- (lua300) Nest measured in the D5 run 10-25 04:03-04:08 (waves 1-10, 27 Eve samples on the floor): floor Z -2555..-2451, Eve inside
-- X -39972..-36577 / Y 40217..43341, calibrated spawn X -38523 Y 41464 Z -2554 (5 m from the centre). Start spot 10 m on the far
-- side of the centre, facing the spawn.
RL_ARENAS.n05 = { key = "n05", name = "Nest - Exospine stage", centre = { X = -38540.0, Y = 41940.0, Z = -2530.0 }, radius = 60,
    spawn = { X = -38523.0, Y = 41464.0, Z = -2554.0 }, arc = 220, gateR = 1500, intro = "ExoSuit", revive = "^%$never%$",
    finish = "Nest_Boss_ExoSuit_ZoneE_010", prefix = "RL5_", tag = "ARENA N-05", calibrate = true, recon = true, measured = true,
    floorZ = -2530.0, start = { X = -38540.0, Y = 42940.0, Z = -2430.0, yaw = -89.3 } }
-- (lua299, Schizo 03:43 "Omega needs its own arena", pick: Scarlet's NIKKE stage) Omega = data entry BC_RL_D6 on Zone_NK_Boss_Scarlet,
-- RL6_ rows (ids 3191 03xxxx), finish NK_Boss_Scarlet_ZoneE_011. RECON mode until measured.
-- (lua301) first Omega probe 10-25 04:15-04:17: Eve fought around X 104 Y -84 (floor Z ~200-580, uneven), the game's spawn point is
-- the stage entrance (X -103 Y 5067 Z -110, ~51 m out): the measured centre keeps the gate ring around the fight area
RL_ARENAS.nk = { key = "nk", name = "NIKKE - Scarlet's Arena (Omega)", centre = { X = 100.0, Y = -100.0, Z = 220.0 }, radius = 70,
    spawn = { X = -103.0, Y = 5067.0, Z = -110.0 }, arc = 220, gateR = 1500, intro = "Scarlet", revive = "^%$never%$",
    finish = "NK_Boss_Scarlet_ZoneE_011", prefix = "RL6_", tag = "ARENA OMEGA", calibrate = true, recon = true, measured = true,
    floorZ = 210.0, spawnR = 10.0,                                       -- (lua302) Eve's floor Z 192..225 in the 04:33 run
    start = { X = 100.0, Y = -1000.0, Z = 330.0, yaw = 91.9 } }
RL_ARENA_OF_DIFF = { "e04", "e05", "m11", "s04", "n05" }
RL_ARENA_ID_BASES = { [1593] = 2, [1291] = 3, [1391] = 4, [1892] = 5, [3191] = 6 }
rlArena = RL_ARENAS.e04
function rlApplyArena(d, why)
    local A = RL_ARENAS[(d and RL_ARENA_OF_DIFF[d]) or "e04"] or RL_ARENAS.e04
    if rlFinalChallenge then A = RL_ARENAS.nk end      -- (lua299) Omega has its own stage (was: the D5 stage)
    ARENA.X, ARENA.Y, ARENA.Z = A.centre.X, A.centre.Y, A.centre.Z
    SPAWN.X, SPAWN.Y, SPAWN.Z = A.spawn.X, A.spawn.Y, A.spawn.Z
    ARENA_RADIUS_M = A.radius
    RL_GATE_ARC = (RL_FLAGS and RL_FLAGS.gatearc and tonumber(RL_FLAGS.gatearc)) or A.arc
    INTRO_MATCH = A.intro
    if rlArena ~= A or why == "arm" then log(string.format("ARENA PROFILE %s (%s) for difficulty %s [%s]", A.key, A.name, tostring(d), why or "?")) end
    rlArena = A
    if hz then hz.ARENA = ARENA; hz.ARENA_KEY = A.key end
    return A
end
-- data row names of the current arena: "RL_Phase_005" -> "RL2_Phase_005" on Difficulty 2
function rlPh(name)
    local pre = rlArena and rlArena.prefix or "RL_"
    if pre ~= "RL_" and type(name) == "string" and name:sub(1, 3) == "RL_" then return pre .. name:sub(4) end
    return name
end
do
    local ok, mod = false, "disabled by debugflags (nohazards)"
    if not RL_FLAGS.nohazards then ok, mod = pcall(require, "hazards") end
    if not ok and not RL_FLAGS.nohazards then
        local src = try(function() return debug.getinfo(1, "S").source end) or ""
        local dir = src:match("^@(.*[/\\])[^/\\]+$")
        if dir then ok, mod = pcall(dofile, dir .. "hazards.lua") end
    end
    if ok and type(mod) == "table" then
        hz = mod
        safe("hazards init", function() hz.init({ log = log, try = try, valid = valid, safe = safe, dir = ann and ann.dir():gsub("\\Announcer$", ""),
            setFont = ann and ann.setFont, arena = ARENA, sfx = ann and ann.sfx,
            alive = function() return rlAliveWaveBodies and rlAliveWaveBodies() or {} end,
            down = function(c) return (rlIsDowned and rlIsDowned(c)) == true end,   -- (lua479) Volatile Foes: down counts as dead
            tierUp = function(c) if rlHzTierUp then rlHzTierUp(c) end end,
            heal = function() rlRunZoneEvent(2, "SE_10_E_ActorEff_011") end,
            inRun = function() return rlRunActive == true and rlDifficulty ~= nil and not rlRunOver end }) end)
    else
        log("hazards not loaded: " .. tostring(mod))
    end
end
local WAVES_TO_WIN = 20
local MODE_NAME = "Survival Protocol"
-- bosses (data v1.0): wave 15 and wave 30. Matched by class name so test builds can spawn them anywhere.
local BOSSES = {
    -- classes confirmed in game: Gigas (CHAL_DED_M_GorillaB_01) = CH_M_NA_05, Behemoth (CHAL_WLB_M_Behemoth_01) = CH_M_NA_46_Var01.
    -- A body only counts as the boss on its own wave (or as the very first enemy, for test builds), so a lesser
    -- look-alike in a normal wave is never mistaken for it.
    { match = { "^CH_M_NA_05_" },        wave = 10, offset = -1, label = "BOSS WAVE",  clip = "boss_wave" },
    { match = { "^CH_M_NA_46_Var01_" },  wave = 20, offset = 0,  label = "FINAL BOSS", clip = "final_boss" },
}
-- (v25) boss title by its colour tier (0 = no colour, 1 green .. 5 gold)
BOSS_EPITHET = { [0] = "Rogue", "Relentless Savage", "Storm-Born", "Bloodrage", "Voidborn Nightmare", "Godking", "Omega" }
-- (v25) a unique title for every boss in every colour: [0] = no colour, then green, blue, red, purple, gold
BOSS_NAMES = {
    ["Brute"] = { [0] = "Rogue Brute", "Relentless Savage Brute", "Thunderfist Brute", "Bloodrage Brute", "Voidmaw Brute", "Godking Brute", "Worldbreaker Brute" },
    ["Abaddon"] = { [0] = "Fallen Abaddon", "Plague-Winged Abaddon", "Stormcaller Abaddon", "Crimson Herald Abaddon", "Abyss Lord Abaddon", "Sun-Eater Abaddon", "Endbringer Abaddon" },
    ["Corrupter"] = { [0] = "Rusted Corrupter", "Venomspine Corrupter", "Frostbite Corrupter", "Bloodletter Corrupter", "Hollow-Eyed Corrupter", "Supreme Corrupter", "Omega Corrupter" },
    ["Corrupter Pack"] = { [0] = "Corrupter Pack", "Feral Corrupter Swarm", "Stormlink Corrupter Pair", "Blood-Twin Corrupters", "Nightmare Corrupter Twins", "Gilded Corrupter Twins", "Revenant Corrupter Legion" },
    ["Stalker"] = { [0] = "Lurking Stalker", "Viper-Fang Stalker", "Shiver-Blade Stalker", "Red Reaper Stalker", "Shadowstep Stalker", "Golden Phantom Stalker", "Phantom Revenant Stalker" },
    ["Gigas"] = { [0] = "Scarred Gigas", "Wild-Hearted Gigas", "Thunderclap Gigas", "Warbringer Gigas", "Void Titan Gigas", "Colossus King Gigas", "Titanfall Gigas" },
    ["Juggernaut"] = { [0] = "Iron Juggernaut", "Overgrown Juggernaut", "Glacier Juggernaut", "Molten Juggernaut", "Doom Juggernaut", "Emperor Juggernaut", "Unstoppable Juggernaut" },
    ["Karakuri"] = { [0] = "Broken Karakuri", "Spring-Coiled Karakuri", "Tempest Karakuri", "Bloodgear Karakuri", "Void Puppet Karakuri", "Shogun Karakuri", "Deus Ex Karakuri" },
    ["Democrawler"] = { [0] = "Scrap Democrawler", "Acid-Leg Democrawler", "Arc-Charged Democrawler", "Siege-Red Democrawler", "Abyssal Democrawler", "Overlord Democrawler", "Doomsday Democrawler" },
    ["Tachy"] = { [0] = "Rogue Tachy", "Emerald Fury Tachy", "Azure Edge Tachy", "Crimson Blade Tachy", "Void Dancer Tachy", "Blade Queen Tachy", "Last Blade Tachy" },
    ["Raven"] = { [0] = "Grim Raven", "Venomwing Raven", "Stormwing Raven", "Bloodfeather Raven", "Abyss-Wing Raven", "Gilded Valkyrie Raven", "Eclipse Wing Raven" },
    ["Elder Naytiba"] = { [0] = "Ancient Elder Naytiba", "Overgrown Elder Naytiba", "Frozen Elder Naytiba", "Blood Elder Naytiba", "Nightmare Elder Naytiba", "God-Mind Elder Naytiba", "Primordial Elder Naytiba" },
    ["Scarlet"] = { [0] = "Fading Scarlet", "Thorned Scarlet", "Storm-Veiled Scarlet", "True Scarlet", "Eclipse Scarlet", "Gold-Crowned Scarlet", "Blood Moon Empress Scarlet" },
    ["Behemoth"] = { [0] = "Wounded Behemoth", "Ravager Behemoth", "Avalanche Behemoth", "Hellfire Behemoth", "Void-Born Behemoth", "Wasteland Godking Behemoth", "Extinction Behemoth" },
}
-- (v20) boss pool: data build v1.7 has one phase per pool boss (RL_PB1_<key> at wave 10, RL_PB2_<key> at wave 20) and
-- the wave-9 / wave-19 phases end the chain; the script picks the bosses for the run from the difficulty's tiers
-- and starts the chosen phase once the wave before it is cleared.
-- tiers: 1 = easier, 2 = mid, 3 = hardest. Per difficulty: { sub-boss tier, final-boss tier }
local BOSS_TIERS_BY_DIFF = { { 1, 1 }, { 1, 2 }, { 2, 2 }, { 2, 3 }, { 3, 3 } }
-- (v21) for the menu's detail panel: what kind of boss each difficulty draws
do
    local TIER_WORD = { "standard", "elite", "apex" }
    local count = {}
    for _, b in ipairs(GEN.BOSSPOOL or {}) do count[b.tier] = (count[b.tier] or 0) + 1 end
    rlBossInfo = {}
    for d, t in ipairs(BOSS_TIERS_BY_DIFF) do
        rlBossInfo[d] = {}
        for k = 1, 2 do rlBossInfo[d][k] = string.format("random %s boss (%d possible)", TIER_WORD[t[k]], count[t[k]] or 0) end
    end
end
rlBossPick = nil
-- (lua282, 0.1.3 full build, handoff §12.8) CURATED BOSS POOLS per difficulty: weights per slot (sub-boss wave 10, final
-- boss wave 20); the two bosses of a run never share a FAMILY; the last 3 runs' bosses (sp_state.lua) are avoided as far as
-- the pool allows (weight x0.2, never zero, so a draw can't get stuck). Keys = generated.lua G.BOSSPOOL keys; every key has
-- its RL_PB1_ / RL_PB2_ phases in the data for every arena. Omega (row 6): sub-boss = heavy T2 + light T3, final = any T3.
-- (lua287, Schizo 10-25 01:36 "build the boss pools"; design claude/DESIGN_SP_ROSTERS_BOSSPOOLS_2026-10-25.md) each tier has its
-- own identity: D2 final = the wasteland trio + Juggernaut (Karakuri moved to D3), D3 final = Royal Guards / Corrupter Pack,
-- D4 sub-boss leads with the pack fights, D5 final weighted to the two giants. Every boss is a final at most two tiers apart.
RL_BOSS_POOLS = {
    { { Brute = 1, Stalker = 1, Abaddon = 1, Corrupter = 1 },
      { Gigas = 2, Brute = 1, Stalker = 1, Abaddon = 1, Corrupter = 1 } },
    { { Brute = 1, Stalker = 1, Abaddon = 1, Corrupter = 1, Gigas = 1 },
      { GigasWL = 1.5, StalkerWL = 1.5, AbaddonWL = 1, Juggernaut = 1 } },
    { { Juggernaut = 1, StalkerWL = 1, AbaddonWL = 1, GigasWL = 1, Karakuri = 1.5 },
      { RoyalGuards = 1.5, DoubleTrouble = 1, Democrawler = 1, Karakuri = 0.5 } },
    { { DoubleTrouble = 1.5, Democrawler = 1, RoyalGuards = 1, Karakuri = 1, Juggernaut = 0.5 },
      { Tachy = 1.5, Raven = 1.5, Scarlet = 1 } },
    { { Tachy = 1, Raven = 1, Scarlet = 1 },
      { Elder = 1.5, Behemoth = 1.5, Scarlet = 0.5, Raven = 0.5, Tachy = 0.5 } },
    { { RoyalGuards = 1, DoubleTrouble = 1, Democrawler = 1, Tachy = 1, Raven = 1, Scarlet = 1 },
      { Elder = 1, Behemoth = 1, Tachy = 1, Raven = 1, Scarlet = 1 } },
}
RL_BOSS_FAMILY = { AbaddonWL = "Abaddon", StalkerWL = "Stalker", GigasWL = "Gigas", DoubleTrouble = "Corrupter" }
do                                          -- the menu's detail panel: how many bosses each slot can draw
    local words = { "sub-boss", "final boss" }
    rlBossInfo = rlBossInfo or {}
    for d = 1, 5 do
        rlBossInfo[d] = {}
        for k = 1, 2 do local n = 0; for _ in pairs(RL_BOSS_POOLS[d][k]) do n = n + 1 end; rlBossInfo[d][k] = string.format("random %s (%d possible)", words[k], n) end
    end
end
function rlChooseBosses()
    local pool = GEN and GEN.BOSSPOOL
    if not pool or #pool == 0 then log("boss pool: none in generated.lua (old data build) - fixed Gigas / Behemoth"); return end
    local byKey = {}; for _, b in ipairs(pool) do byKey[b.key] = b end
    local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
    local W = RL_BOSS_POOLS[d] or RL_BOSS_POOLS[1]
    local recent = {}
    for _, r in ipairs((rlState and rlState.runs) or {}) do if r.sub then recent[r.sub] = true end; if r.fin then recent[r.fin] = true end end
    local fam = function(k) return RL_BOSS_FAMILY[k] or k end
    local pick, notes = {}, {}
    for slot = 1, 2 do
        local cands, total = {}, 0
        for k, w in pairs(W[slot]) do
            if byKey[k] and not (pick[1] and fam(pick[1].key) == fam(k)) then
                local ww = recent[k] and w * 0.2 or w
                cands[#cands + 1] = { b = byKey[k], w = ww }; total = total + ww
            end
        end
        table.sort(cands, function(x, y) return x.b.key < y.b.key end)
        if #cands == 0 then                                -- old generated.lua without these keys: the old tier rule
            local tiers = BOSS_TIERS_BY_DIFF[math.min(rlDifficulty or 1, 5)] or { 1, 1 }
            for _, b in ipairs(pool) do if b.tier == tiers[slot] and not (pick[1] and pick[1].label == b.label) then cands[#cands + 1] = { b = b, w = 1 }; total = total + 1 end end
        end
        local r, chosen = math.random() * total, cands[#cands].b
        for _, c in ipairs(cands) do r = r - c.w; if r <= 0 then chosen = c.b; break end end
        pick[slot] = chosen
        BOSSES[slot].match = rlBossMatch(chosen)
        BOSSES[slot].name = chosen.label
        notes[slot] = string.format("%d candidates%s", #cands, recent[chosen.key] and ", repeat of a recent run (pool too small)" or "")
    end
    rlBossPick = pick
    if rlCoopApplyBosses then pcall(rlCoopApplyBosses, "bosses chosen") end   -- (lua392) a co-op guest uses the host's bosses
    log(string.format("boss pool D%d: wave %d = %s (%s; %s), wave %d = %s (%s; %s)", d, BOSSES[1].wave, pick[1].label, pick[1].key, notes[1],
        BOSSES[2].wave, pick[2].label, pick[2].key, notes[2]))
end
-- the zone-event type number of "ZoneEvent_ZonePhaseEvent" (CreateSBZoneEvent takes the enum value)
rlPhaseType = nil
local function findPhaseType()
    if rlPhaseType then return rlPhaseType end
    for _, path in ipairs({ "/Script/SB.ESBZoneEventType", "/Script/SB.EZoneEventType", "/Script/SB.ESBZoneEvent" }) do
        local e = StaticFindObject(path)
        if valid(e) then
            local all = {}
            safe("enum scan", function()
                e:ForEachName(function(n, v)
                    local name = n:ToString()
                    all[#all + 1] = name .. "=" .. tostring(v)
                    if name:find("ZonePhaseEvent$") then rlPhaseType = v end
                end)
            end)
            log("zone event types (" .. path .. "): " .. table.concat(all, ", "):sub(1, 1500))
            if rlPhaseType then return rlPhaseType end
        end
    end
    log("zone event type enum not found; boss phases can't be started")
    return nil
end
rlBossStarted = {}
function rlStartBossPhase(slot, why)
    if rlBossStarted[slot] then return end
    local pick = rlBossPick and rlBossPick[slot]
    if not pick then log("boss phase: no boss picked"); return end
    local t = findPhaseType()
    if not t then return end
    rlBossStarted[slot] = true
    local phase = rlPh(slot == 1 and pick.phase1 or pick.phase2)   -- (lua281) RL2_PB* on Difficulty 2
    log(string.format("boss phase start (%s): %s via zone event type %s", why or "?", phase, tostring(t)))
    rlRunZoneEvent(t, phase)
    startBossWatch(900)
    -- (lua456) a re-used boss body: no spawn event, no batch -> counted from the registry
    for _, ms in ipairs({ 3000, 6000, 9000 }) do
        local startedTbl, lc = rlBossStarted, rlLoadCount
        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("boss count", function()
            if startedTbl ~= rlBossStarted or lc ~= rlLoadCount or not rlRunActive or rlRunOver then return end
            local B = BOSSES[slot]
            if (rlBoss and rlBoss.def == B) or (rlWaveNow or 0) >= B.wave then return end
            for a, c in pairs(rlRegistry or {}) do
                local n = valid(c) and className(c) or ""
                local hit = false
                for _, pat in ipairs(B.match or {}) do if n:find(pat) and not rlBossPatSkip(slot, pat) then hit = true end end   -- (lua458) same skips as bossDef
                if hit and rlHid(c) ~= true and not rlBodyDead(c) and not (rlWaveSet and rlWaveSet[a])
                   and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                    log(string.format("BOSS COUNT: %s is up %.0f s after its phase started but no batch counted it (re-used body) -> counted now", n, ms / 1000))
                    rlForceBatch({ c })
                    return
                end
            end
        end) end) end)
    end
    -- (lua159) boss watchdog. Beta run 2 hung on wave 19: the game was still spawning the rest of phase 19 when the
    -- boss phase started, and the boss never came. If the arena is empty and the boss has not shown up, start its
    -- phase again (every 8 s, at most 4 times).
    local started, tries, t0 = rlBossStarted, 0, os.clock()
    local noticeLogged, waitLogged, blockedLogged = false, false, false   -- (lua487) each once per watchdog (upvalues of watch)
    local function watch()
        if started ~= rlBossStarted or not rlBossStarted[slot] or not rlRunActive or rlRunOver then return end
        ExecuteInGameThread(function() safe("boss watchdog", function()
            if started ~= rlBossStarted or not rlBossStarted[slot] or not rlRunActive or rlRunOver then return end
            local B = BOSSES[slot]
            if rlBoss and rlBoss.def == B then return end                      -- the boss arrived
            if (rlWaveNow or 0) >= B.wave then return end
            -- (lua487) the host's PB event came after this start (a following guest): count from it
            local pb = rlCoopPBAt and rlCoopPBAt[slot]
            if pb and pb > t0 then t0 = pb end
            -- (lua172) the pause menu stops the game but not this clock: on 15:26 it re-started the boss phase 4 times
            -- while the player sat in the pause menu. Paused time no longer counts.
            if rlGamePausedNow then t0 = t0 + 8; ExecuteWithDelay(8000, watch); return end
            -- (lua487) a following guest: the host's phase events drive her boss. Her own retries are refused. A re-pick
            -- would give her another boss than the host's. So wait without counting a try. 60 s after the host's PB event
            -- with no boss (counted from the last unpause) say so once.
            if rlCoop and rlCoop.follower then
                t0 = t0 + 8
                if not waitLogged then
                    waitLogged = true
                    log(string.format("BOSS WATCHDOG: waiting, the host's line drives the boss (slot %d)", slot))
                end
                if pb and not noticeLogged and os.clock() - math.max(pb, rlUnpausedAt or pb) >= 60 then
                    noticeLogged = true
                    log(string.format("BOSS WATCHDOG: the host's PB alias came %.0f s ago, no boss (slot %d): the host is paused, its boss is blocked, it gave up or this side missed it", os.clock() - pb, slot))
                    if ann then ann.splash("BOSS DELAYED", "No boss 60 s after the host's boss event. The host may be paused", { 1.0, 0.7, 0.2 }, 5.0) end
                end
                ExecuteWithDelay(8000, watch); return
            end
            local alive = rlAliveWaveBodies and #rlAliveWaveBodies() or 0
            if alive == 0 and os.clock() - t0 > 10 then
                tries = tries + 1
                log(string.format("BOSS WATCHDOG: no %s %.0f s after its phase started, arena empty -> phase %s again (%d/4)", B.name or "boss", os.clock() - t0, phase, tries))
                rlRunZoneEvent(t, phase)
            elseif alive > 0 and os.clock() - t0 > 10 and not blockedLogged then
                -- (lua487) say why no retry comes: living wave bodies hold the arena
                blockedLogged = true
                log(string.format("BOSS WATCHDOG: no %s %.0f s after its phase started, %d living wave bodies hold the arena - no retry while they live", B.name or "boss", os.clock() - t0, alive))
                if ann then ann.splash("BOSS DELAYED", string.format("%d %s from wave %d still up - defeat %s to call the boss", alive,   -- (lua487) polish: plural only above 1
                    alive > 1 and "enemies" or "enemy", B.wave - 1, alive > 1 and "them" or "it"), { 1.0, 0.7, 0.2 }, 4.0) end
            end
            if tries < 4 then ExecuteWithDelay(8000, watch)
            elseif not (rlBoss and rlBoss.def == B) and rlRepickBoss then
                -- (lua310, laptop grind 09:20) 8 s after the 4th retry the boss is still missing: try another boss of this tier
                ExecuteWithDelay(8000, function() ExecuteInGameThread(function() safe("boss re-pick", function()
                    if started ~= rlBossStarted or not rlRunActive or rlRunOver then return end
                    if rlCoop and rlCoop.follower then return end   -- (lua487) polish: a following guest runs no re-pick (as the watchdog above)
                    if rlBoss and rlBoss.def == B then return end
                    if (rlWaveNow or 0) >= B.wave then return end
                    rlRepickBoss(slot)
                end) end) end)
            end
        end) end)
    end
    ExecuteWithDelay(12000, watch)
end
-- (lua310, laptop grind 09:20) a picked boss whose phase never spawned it (D3 RL3_PB2_RoyalGuards): replace it once or twice per run
function rlRepickBoss(slot)
    rlRepicks = rlRepicks or {}
    local key = rlBossPick and rlBossPick[slot] and rlBossPick[slot].key
    local tag = tostring(rlLoadCount or 0) .. ":" .. slot
    rlRepicks[tag] = (rlRepicks[tag] or 0) + 1
    rlRepickBad = rlRepickBad or {}
    if key then rlRepickBad[key] = true end
    -- (lua487) every give-up shows a notice: the boss wave is never marked cleared (bosses are never skipped)
    local function gaveUp(line)
        log(line)
        if ann then ann.splash("BOSS DID NOT ARRIVE", "The boss could not be started. Please send UE4SS.log", { 1.0, 0.25, 0.2 }, 6.0) end
    end
    if rlRepicks[tag] > 2 then return gaveUp(string.format("BOSS RE-PICK: slot %d already re-picked twice this run - giving up", slot)) end
    local pool = GEN and GEN.BOSSPOOL
    if not pool then return gaveUp("BOSS RE-PICK: no boss pool loaded - giving up") end
    local byKey = {}; for _, b in ipairs(pool) do byKey[b.key] = b end
    local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
    local W = (RL_BOSS_POOLS[d] or RL_BOSS_POOLS[1])[slot] or {}
    local fam = function(k) return RL_BOSS_FAMILY[k] or k end
    local other = rlBossPick[3 - slot]
    local cands, total = {}, 0
    for k, w in pairs(W) do
        if byKey[k] and not rlRepickBad[k] and not (other and fam(other.key) == fam(k)) then cands[#cands + 1] = { b = byKey[k], w = w }; total = total + w end
    end
    table.sort(cands, function(x, y) return x.b.key < y.b.key end)
    if #cands == 0 then return gaveUp(string.format("BOSS RE-PICK: no other boss for slot %d in pool D%d - giving up", slot, d)) end   -- (lua487) with the notice
    local r, chosen = math.random() * total, cands[#cands].b
    for _, c in ipairs(cands) do r = r - c.w; if r <= 0 then chosen = c.b; break end end
    log(string.format("BOSS RE-PICK: %s (%s) never came after 4 phase retries -> %s (%s) (re-pick %d this run)", BOSSES[slot].name or "?", tostring(key), chosen.label, chosen.key, rlRepicks[tag]))
    rlBossPick[slot] = chosen
    BOSSES[slot].match = rlBossMatch(chosen)
    BOSSES[slot].name = chosen.label
    rlBossStarted[slot] = nil
    rlStartBossPhase(slot, "re-pick after a no-show")
end
-- (v27) summoned floor tentacles (CH_M_NA_14) are not part of any wave: the game moves on without them, so they piled up
-- from wave to wave. Retire them (puff, hide, no collision, parked far under the arena; bodies are pooled by the game
-- so they are never destroyed). minAge: only those first seen at least this many seconds ago.
-- (v27 perf) frame-time sampler: 4 samples a second of the last frame's delta; one summary line per wave
rlPerf = { n = 0, sum = 0, worst = 0, gen = 0 }
-------------------------------------------------------------------------------
-- (lua283, Schizo 10-24 07:13 "add to the performance tracking an expanded section that logs and tracks enemy behaviour")
-- ENEMY BEHAVIOUR TRACKING. Every counted wave body gets a record: class, wave, when it first fought (InteractionState 0 and
-- in battle), how long it stood still, closest approach to Eve, how often the mod had to push it (aggro orders, wakes,
-- brings, blinks), how it ended (killed / retired / still up at the next wave). Sampled once a second (holds while
-- paused). One EBEHAV summary line per wave next to the PERF lines, one EBEHAV slow line per enemy that idled or stuck,
-- and a per-class table at the end of the run. Log only: nothing in the fight is changed by this.
-------------------------------------------------------------------------------
rlEB = { recs = {}, list = {}, cls = {}, gen = 0 }
function rlEBTrack(bodies, w)
    for _, c in ipairs(bodies or {}) do
        local a = try(function() return c:GetAddress() end)
        if a and not rlEB.recs[a] then
            local r = { c = c, a = a, cls = (className(c) or "?"):gsub("_Blue[Pp]rint_C$", ""):gsub("_BP_C$", ""), w = w, t0 = os.clock(),
                aware = nil, minD = nil, still = 0, maxStill = 0, aggro = 0, moves = {}, done = nil, how = nil }
            rlEB.recs[a] = r; rlEB.list[#rlEB.list + 1] = r
        end
    end
end
function rlEBRec(c) local a = c and try(function() return c:GetAddress() end); return a and rlEB.recs[a] end
-- (lua288) RECON LOG for arenas without measured numbers (D3-D5 scouting): every 2 s Eve's position, and the spread of the
-- enemies; at each wave start / the run end one RECON summary (bounding box of everything seen, floor height, suggested centre)
function rlReconStart(gen)
    local A = rlArena
    if not (A and A.recon) then return end
    rlRecon = { n = 0 }
    local R = rlRecon
    local function add(l, who, e)
        if not l then return end
        -- (lua290, D3 scout 2) pooled / unplaced bodies sit at 0,0 and dragged the box to X 0 / Y 0: skip near-origin points and
        -- enemies more than 60 m from Eve
        if math.abs(l.X) < 500 and math.abs(l.Y) < 500 then return end
        if who == "mob" and e and dist3d(l, e) > 60 then return end
        R.n = R.n + 1
        R.minX = math.min(R.minX or l.X, l.X); R.maxX = math.max(R.maxX or l.X, l.X)
        R.minY = math.min(R.minY or l.Y, l.Y); R.maxY = math.max(R.maxY or l.Y, l.Y)
        if who == "eve" then R.minZ = math.min(R.minZ or l.Z, l.Z); R.maxZ = math.max(R.maxZ or l.Z, l.Z)
            R.ex = (R.ex or 0) + l.X; R.ey = (R.ey or 0) + l.Y; R.en = (R.en or 0) + 1 end
    end
    local k = 0
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive or rlRunOver then return end
        ExecuteInGameThread(function() safe("recon log", function()
            if rlLoopsHold and rlLoopsHold() then return end
            local p = rlGetPawnG and rlGetPawnG(); local e = p and try(function() return p:K2_GetActorLocation() end)
            add(e, "eve")
            for _, r in ipairs((rlEB and rlEB.list) or {}) do
                if not r.done and valid(r.c) and rlHid(r.c) ~= true then add(try(function() return r.c:K2_GetActorLocation() end), "mob", e) end
            end
            k = k + 1
            if e and k % 5 == 0 and not (math.abs(e.X) < 500 and math.abs(e.Y) < 500) then log(string.format("RECON eve X=%.0f Y=%.0f Z=%.0f", e.X, e.Y, e.Z)) end
        end) end)
        ExecuteWithDelay(2000, tick)
    end
    ExecuteWithDelay(2000, tick)
end
function rlReconSummary(why)
    local R = rlRecon; if not (R and R.n > 0 and R.minX) then return end
    if R.lastN == R.n then return end      -- (lua290) nothing new since the last summary (the run end printed it 20x)
    R.lastN = R.n
    log(string.format("RECON summary (%s): X %.0f..%.0f  Y %.0f..%.0f (%.0f x %.0f m) | Eve Z %.0f..%.0f | Eve average X=%.0f Y=%.0f | box centre X=%.0f Y=%.0f | %d samples",
        tostring(why), R.minX, R.maxX, R.minY, R.maxY, (R.maxX - R.minX) / 100, (R.maxY - R.minY) / 100, R.minZ or 0, R.maxZ or 0,
        (R.ex or 0) / math.max(1, R.en or 1), (R.ey or 0) / math.max(1, R.en or 1), (R.minX + R.maxX) / 2, (R.minY + R.maxY) / 2, R.n))
end
function rlEBStart(gen)
    pcall(rlReconStart, gen)
    rlEB = { recs = {}, list = {}, cls = {}, gen = gen }
    rlWarpN, rlWarpNoFx = 0, 0
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive then return end
        ExecuteInGameThread(function() safe("enemy behaviour", function()
            if rlRunOver or (rlLoopsHold and rlLoopsHold()) then return end
            local p = rlGetPawnG and rlGetPawnG(); local e = p and try(function() return p:K2_GetActorLocation() end)
            local now = os.clock()
            for _, r in ipairs(rlEB.list) do
                if not r.done then
                    local c = r.c
                    -- (lua285, test 10-24: arrivals were logged "retired after 0 s" - the game still has them hidden for their
                    -- arrival) a hidden body counts as ended only after 2.5 s; ended = "retired" (by the mod) or "pooled" (game)
                    local hid = valid(c) and rlHid(c) == true
                    if hid and now - r.t0 < 2.5 then
                    elseif not valid(c) or hid then
                        r.done = now
                        r.how = (not valid(c)) and "gone" or ((rlRetired and rlRetired[r.a]) and "retired" or "pooled")
                    elseif rlIsDeadNow and rlIsDeadNow(c) then r.done, r.how = now, "killed"
                    else
                        local is = try(function() return c.InteractionState end)
                        local bat = try(function() return c:IsBattle() end)
                        local l = try(function() return c:K2_GetActorLocation() end)
                        local d = (l and e) and dist3d(l, e) or nil
                        if d then if not r.minD or d < r.minD then r.minD = d end end
                        -- (lua285) fighting = InteractionState 0 and (within 4 m, or in battle and within 7 m / closing in on Eve)
                        local closing = d and r.lastD and d < r.lastD - 0.8
                        if not r.aware and is == 0 and d and (d <= 4 or (bat == true and (d <= 7 or closing))) then r.aware = now - r.t0 end
                        r.lastD = d
                        if l and r.last then
                            if dist3d(l, r.last) < 0.5 then r.still = r.still + 1; if r.still > r.maxStill then r.maxStill = r.still end else r.still = 0 end
                        end
                        r.last = l
                        if is == 1 then r.limbo = (r.limbo or 0) + 1 end
                    end
                end
            end
        end) end)
        ExecuteWithDelay(1000, tick)
    end
    ExecuteWithDelay(1000, tick)
end
-- the mod's own pushes, counted per body (wrapped once, see the end of the file)
function rlEBNoteAggro(c) local r = rlEBRec(c); if r then r.aggro = r.aggro + 1 end end
function rlEBNoteMove(c, tag) local r = rlEBRec(c); if r and tag then r.moves[tag] = (r.moves[tag] or 0) + 1 end end
function rlEBReport(w)
    if rlRecon then pcall(rlReconSummary, "wave " .. tostring(w)) end
    local n, aw, awMax, never, kills, ret, up, idle, stuck, pushes, life = 0, 0, 0, 0, 0, 0, 0, {}, {}, 0, 0
    local moveT = {}
    local now = os.clock()
    for _, r in ipairs(rlEB.list) do
        if r.w == w and not r.reported then
            r.reported = true; n = n + 1
            if r.aware then aw = aw + r.aware; awMax = math.max(awMax, r.aware) else never = never + 1 end
            if r.how == "killed" then kills = kills + 1 elseif r.how == "retired" or r.how == "gone" or r.how == "pooled" then ret = ret + 1 else up = up + 1 end
            life = life + ((r.done or now) - r.t0)
            pushes = pushes + r.aggro
            for k, v in pairs(r.moves) do moveT[k] = (moveT[k] or 0) + v end
            local slow = (not r.aware) or r.aware > 3
            if slow then idle[#idle + 1] = string.format("%s %s", r.cls, r.aware and string.format("%.0fs", r.aware) or "never") end
            if r.maxStill >= 8 then stuck[#stuck + 1] = string.format("%s %ds", r.cls, r.maxStill) end
            if slow or r.maxStill >= 8 then
                local mv = {}; for k, v in pairs(r.moves) do mv[#mv + 1] = k .. " x" .. v end
                log(string.format("EBEHAV slow w%d %s: fought after %s, longest still %d s, in limbo %d s, closest to Eve %s, aggro orders %d%s, ended %s after %.0f s",
                    w, r.cls, r.aware and string.format("%.1f s", r.aware) or "NEVER", r.maxStill, r.limbo or 0, r.minD and string.format("%.0f m", r.minD) or "?",
                    r.aggro, #mv > 0 and (", moves: " .. table.concat(mv, ", ")) or "", r.how or "still up", (r.done or now) - r.t0))
            end
            local C = rlEB.cls[r.cls] or { n = 0, aw = 0, nAw = 0, slow = 0, life = 0, pushes = 0 }
            C.n = C.n + 1; if r.aware then C.aw = C.aw + r.aware; C.nAw = C.nAw + 1 end
            if slow then C.slow = C.slow + 1 end
            C.life = C.life + ((r.done or now) - r.t0); C.pushes = C.pushes + r.aggro
            rlEB.cls[r.cls] = C
        end
    end
    if n == 0 then return end
    local mv = {}; for k, v in pairs(moveT) do mv[#mv + 1] = k .. " x" .. v end
    log(string.format("EBEHAV wave %d: %d enemies | fought after avg %.1f s, max %.1f s, never %d | killed %d, retired %d, still up %d | avg time alive %.0f s | aggro orders %d%s%s%s",
        w, n, (n - never) > 0 and aw / (n - never) or 0, awMax, never, kills, ret, up, life / n, pushes,
        #mv > 0 and (" | moves: " .. table.concat(mv, ", ")) or "",
        #idle > 0 and (" | slow to fight: " .. table.concat(idle, ", ")) or "",
        #stuck > 0 and (" | stood still 8 s+: " .. table.concat(stuck, ", ")) or ""))
end
function rlEBRunSummary(why)
    pcall(function()
        for w = 1, 20 do rlEBReport(w) end
        local t = {}
        for k, C in pairs(rlEB.cls) do t[#t + 1] = { k, C } end
        table.sort(t, function(x, y) return x[2].n > y[2].n end)
        local parts = {}
        for _, kv in ipairs(t) do
            local C = kv[2]
            parts[#parts + 1] = string.format("%s n%d fight %.1fs slow%d alive %.0fs push%d", kv[1], C.n, C.nAw > 0 and C.aw / C.nAw or -1, C.slow, C.life / C.n, C.pushes)
        end
        log("EBEHAV run (" .. tostring(why) .. ") by class: " .. table.concat(parts, " | "))
        log(string.format("EBEHAV run warps next to Eve: %d (%d without the shimmer: capped / not loaded)", rlWarpN or 0, rlWarpNoFx or 0))
    end)
end
function rlPerfReport(w)
    local P = rlPerf
    if P.n > 0 then
        local hidden, total = 0, 0
        for _, c in pairs(rlRegistry or {}) do total = total + 1; if rlHid(c) == true then hidden = hidden + 1 end end
        local secs = math.max(0.001, os.clock() - (P.t0 or os.clock()))
        local nfx = 0
        local byAsset = {}
        nfx, byAsset = rlFxCount or 0, rlFxByAsset or {}       -- (lua111) counted by the (deferred) loot sweep
        local top = {}
        for k, v in pairs(byAsset) do top[#top + 1] = { k, v } end
        table.sort(top, function(x, y) return x[2] > y[2] end)
        local tl = {}
        for i = 1, math.min(4, #top) do tl[#tl + 1] = top[i][1] .. "x" .. top[i][2] end
        P.fxTop = table.concat(tl, " ")
        log(string.format("PERF wave %d: frame avg %.1f ms (%.0f fps), worst %.1f ms | enemies standing %d, pooled %d | active fx %d | mod Lua %.1f ms/s",
            w - 1, P.sum / P.n * 1000, P.n / P.sum, P.worst * 1000, total - hidden, hidden, nfx, rlLuaTime / secs * 1000) .. " | top fx: " .. (P.fxTop or ""))
    end
    do                                                   -- (lua109) where the mod's time went this wave
        local t = {}
        for k, v in pairs(rlLuaBy) do t[#t + 1] = { k, v } end
        table.sort(t, function(x, y) return x[2] > y[2] end)
        local parts = {}
        for i = 1, math.min(6, #t) do parts[#parts + 1] = string.format("%s %.0f", t[i][1], t[i][2] * 1000) end
        if P.n > 0 then log("PERF lua by block (ms this wave): " .. table.concat(parts, ", ") .. string.format(" | live list refreshes %d (%.0f ms) | path lookups: %d cached, %d real (%.0f ms)", rlLiveRefresh or 0, rlLiveMs or 0, RL_SFO_STATS.hit, RL_SFO_STATS.miss, RL_SFO_STATS.t * 1000)) end
        RL_SFO_STATS.hit, RL_SFO_STATS.miss, RL_SFO_STATS.t = 0, 0, 0
        rlLuaBy = {}; rlLiveRefresh = 0; rlLiveMs = 0
    end
    if rlEBReport then safe("enemy behaviour report", function() rlEBReport(w - 1) end) end   -- (lua283)
    P.t0 = os.clock(); rlLuaTime = 0
    if false then
    end
    P.n, P.sum, P.worst = 0, 0, 0
    if P.running then return end
    P.running = true; P.gen = P.gen + 1
    local gen = P.gen
    local GSo = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    local function tick()
        if gen ~= P.gen or rlRunOver or not rlDifficulty then P.running = false; return end
        ExecuteInGameThread(function()
            local pc = rlGetPC()
            local dt = pc and try(function() return GSo:GetWorldDeltaSeconds(pc) end)
            if dt and dt > 0 and dt < 1 then P.n = P.n + 1; P.sum = P.sum + dt; if dt > P.worst then P.worst = dt end end
            ExecuteWithDelay(250, tick)
        end)
    end
    ExecuteWithDelay(250, tick)
end
-- (v27 perf) dropped loot piles up on the arena floor (each drop runs an idle effect: 71 Beta crystals by wave 17).
-- At each wave start, a drop effect seen at two earlier wave starts is switched off (the drop itself is left alone:
-- moving drops to Eve crashed the game once, when a drop was being picked up at the same moment).
rlLootSeen = {}
function rlLootSweep(w)
    local off = 0
    rlFxCount, rlFxByAsset = 0, {}
    for _, nc in ipairs(FindAllOf("NiagaraComponent") or {}) do
        if valid(nc) and try(function() return nc:IsActive() end) then
            local nm = try(function() return nc:GetAsset():GetFName():ToString() end)
            rlFxCount = rlFxCount + 1; rlFxByAsset[nm or "?"] = (rlFxByAsset[nm or "?"] or 0) + 1
            -- (all item drops: Beta crystals, upgrade / costume materials, coins - not the arena's own "Can" props)
            -- (lua112) + corpse dust / drop trails that linger (frame time climbed with them by wave 15)
            if nm and (nm:find("^NS_A_ItemIdle_") or nm:find("^NS_Idle_") or nm:find("^NS_A_DeadSurfacePar") or nm:find("^NS_A_ItemSpawnTrail"))
               and not nm:find("_Can") then
                local a = nc:GetAddress()
                rlLootSeen[a] = (rlLootSeen[a] or 0) + 1
                if rlLootSeen[a] >= 1 then   -- (lua119) swept every 2nd wave now: off at the first sighting
                    pcall(function() nc:Deactivate() end)
                    off = off + 1
                end
            end
        end
    end
    if off > 0 then log(string.format("LOOT: %d left-behind drop effects switched off (wave %d)", off, w)) end
end
rlTentSeen = {}
-- (v27) leftovers: summoned floor tentacles (CH_M_NA_14) and any body of an EARLIER wave still standing when a new
-- wave starts (stragglers the game no longer counts, corpses that never hid). They piled up from wave to wave and the
-- frame rate fell with them. Each is retired: a warp shimmer, hidden, no collision, AI and ticking stopped, parked far
-- under the arena (bodies are pooled by the game, so they are never destroyed). Bosses are never touched.
rlRetired = rlRetired or {}
-- (lua116) the game RECYCLES retired bodies into later waves (wave 18: two retired bodies came back hidden, frozen
-- and without collision - invisible, unkillable, the run stalled). Counting a retired body into a wave undoes it.
rlUnretiredAt = rlUnretiredAt or {}
rlRetiredLoc = rlRetiredLoc or {}
function rlUnretireBody(c)
    if rlIsDeadNow and rlIsDeadNow(c) then return false end
    local a = try(function() return c:GetAddress() end)
    if not (a and rlRetired[a]) then return false end
    rlRetired[a] = nil
    rlUnretiredAt[a] = os.clock()                 -- (lua130) the wave-start sweep must not retire it again straight away
    local l0, l = rlRetiredLoc[a], try(function() return c:K2_GetActorLocation() end)
    if l0 and l and l.Z < l0.Z - 10000 then          -- (lua130) still parked under the arena: bring it back to where it was
        pcall(function() c:K2_TeleportTo({ X = l0.X, Y = l0.Y, Z = l0.Z + 50 }, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }) end)
    end
    rlRetiredLoc[a] = nil
    pcall(function() c:SetActorHiddenInGame(false) end)
    pcall(function() c:SetActorEnableCollision(true) end)
    pcall(function() c.CapsuleComponent:SetCollisionEnabled(3) end)      -- QueryAndPhysics
    pcall(function() c.CustomTimeDilation = 1.0 end)
    -- (lua155) no more tick / AI restarts here: retiring only hides a body now (lua140/152), and the game is
    -- re-initialising a recycled body at this very moment (run 7 crashed with a null read right after one)
    log("recycled a retired body back into play: " .. className(c))
    -- (lua151) THE wave-8 hang: the game reuses pooled bodies for the next wave. One we had retired comes back without a
    -- "new character" event, so no wave batch ran and the wave was never counted (the game moved on, the counter and
    -- the auto-test stayed on the old wave). A recycled body now arms the wave batch like a newly built one.
    if rlRunActive and not rlRunOver then
        if rlForceBatch and not (RL_FLAGS and RL_FLAGS.norecyclecount) then pcall(rlForceBatch, { c })   -- (lua370) counted by the batch
        elseif rlArmBatch then pcall(rlArmBatch) end
    end
    return true
end
-- (lua117) the game also brings retired bodies back WITHOUT them being counted by us (wave 18 again: a recycled
-- NA_41 stood next to Eve unhidden but frozen and without collision, so wave 19 never came). Every 2 s during a run:
-- any retired body the game has un-hidden is put back into play.
function rlRetireWatch(gen)
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive or rlRunOver then return end
        ExecuteInGameThread(function()
            safe("retire watch", function()
                -- (lua277e, overnight launch 37: the results-screen Exit taps failed, the game sat on the results screen
                -- for 9 min and crashed in UE4SS at +0x71b7df - the freed-object read of lua267 - with this loop and the
                -- death watch still walking arena bodies every 1-2 s). Nothing is recycled after the win: hands off.
                if rlVictory then return end
                if rlLoopsHold and rlLoopsHold() then return end   -- (lua279) paused / just unpaused
                for a in pairs(rlRetired) do
                    local c = (rlRegistry or {})[a]
                    if c and valid(c) then
                        local sw = spawnWaveOf(c)
                        local ist = try(function() return c.InteractionState end)
                        local pooled = try(function() return c.bCharacterHiddenInGame end) == true    -- read only, never written
                        rlRetAliveSeen = rlRetAliveSeen or {}
                        local aliveNow = (rlCosMap() and not rlIsDeadNow(c)) or ist == 0        -- (lua179) executable counts as alive
                        if aliveNow and not pooled then rlRetAliveSeen[a] = (rlRetAliveSeen[a] or 0) + 1 else rlRetAliveSeen[a] = nil end
                        if rlHid(c) == false then rlUnretireBody(c)
                        elseif ist == 0
                            and ((rlRetiredAlive and rlRetiredAlive[a]) or (sw and rlWaveNow and sw >= rlWaveNow)) then   -- (lua131) retired ALIVE, or recycled into this wave
                            log("retire watch: a retired body is still alive (" .. className(c) .. ", wave " .. tostring(sw) .. ") - back into play")
                            rlUnretireBody(c)
                        elseif (rlRetAliveSeen[a] or 0) >= 2 then
                            -- (lua170, playtest 15:24 invisible "Ambush" enemy on wave 5, again): the game revived a body we
                            -- had hidden as a corpse straight into a new wave, without passing it through its pool, so
                            -- nothing above caught it. A hidden body that is alive and NOT in the game's pool for two checks
                            -- in a row (2-4 s) is in play: show it.
                            log("retire watch: hidden body came back to life (" .. className(c) .. ") - shown again")
                            rlRetAliveSeen[a] = nil
                            rlUnretireBody(c)
                        end
                    else rlRetired[a] = nil end
                end
            end)
            -- (lua147 perf) corpses: a body dead for 4 s is retired (hidden, no collision, no ticking) instead of waiting
            -- for the next wave start - by wave 14 of a Nightmare Descent run 26 bodies were standing (frame rate 37)
            if RL_CORPSE_CLEANUP then safe("corpse cleanup", function()   -- (lua163) off: the game despawns its own corpses
                local now = os.clock(); rlDeadSince = rlDeadSince or {}
                for a, c in pairs(rlRegistry or {}) do
                    if not rlRetired[a] and not (bossBodies and bossBodies[a]) and valid(c)
                       and rlHid(c) ~= true then
                        local st = try(function() return c.InteractionState end)
                        if type(st) == "number" and st ~= 0 then
                            rlDeadSince[a] = rlDeadSince[a] or now
                            if now - rlDeadSince[a] >= 4 then rlRetireBody(c); rlDeadSince[a] = nil; rlCorpsesHidden = (rlCorpsesHidden or 0) + 1 end
                        else rlDeadSince[a] = nil end
                    end
                end
            end) end
            ExecuteWithDelay(2000, tick)
        end)
    end
    ExecuteWithDelay(2000, tick)
end
function rlRetireBody(c)
    if rlRunActive and not rlATOld() and not rlRunOver and not rlVictory and not rlIsDeadNow(c) then return false end
    local ra = try(function() return c:GetAddress() end); if ra then rlRetired[ra] = true end
    local l = try(function() return c:K2_GetActorLocation() end)
    if ra and l then rlRetiredLoc = rlRetiredLoc or {}; rlRetiredLoc[ra] = { X = l.X, Y = l.Y, Z = l.Z } end
    if ra then rlRetiredAlive = rlRetiredAlive or {}; rlRetiredAlive[ra] = (try(function() return c.InteractionState end) == 0) and (rlHid(c) ~= true) end
    pcall(function() c:SetActorHiddenInGame(true) end)
    pcall(function() c:SetActorEnableCollision(false) end)
    pcall(function() c.CapsuleComponent:SetCollisionEnabled(0) end)
    -- (lua146 perf) a hidden corpse still ticked its actor + mesh every frame (34 of them by wave 16 = the fps slide):
    -- ticking off again (safe on its own; the un-retire turns it back on). Still no AI stop / time dilation / parking.
    -- (lua152) ticking left ON again: with it off (lua146) the game crashed at a wave start while reusing a body
    -- (lua140) no longer frozen (AI stopped, ticking off, time dilation 0) or parked 200 m under the arena: the game
    -- recycles these pooled bodies into later waves, and the overnight test crashed 4 times and froze once right
    -- around bodies coming back from that state. Hidden + no collision is enough (only dead bodies are retired).
end
function rlSweepTentacles(minAge, why, keep)
    local n, now, live, names = 0, os.clock(), 0, {}
    local retiredNow = {}
    for a, c in pairs(rlRegistry or {}) do
        if valid(c) and not (bossBodies and bossBodies[a]) and rlHid(c) ~= true then
            local tent = className(c):find("^CH_M_NA_14_") ~= nil
            local picked = rlPickedAt and rlPickedAt[a]
            local old = picked and now - picked > 6
            local sw = spawnWaveOf(c)                                            -- (lua130) wave-4 stall: a recycled body
            local current = (sw and rlWaveNow and sw >= rlWaveNow)                -- of THIS wave was retired as a leftover
                or (rlUnretiredAt and rlUnretiredAt[a] and now - rlUnretiredAt[a] < 20)
            -- (lua131) wave-3 stall: the game starts the next wave while some of the last one still FIGHT; those were
            -- retired alive (hidden, frozen, parked) and the wave after never came. Only dead bodies are cleared now.
            local alive = not rlIsDeadNow(c)          -- (lua179) was InteractionState == 0
            if (tent or old) and not current and not alive then
                live = live + 1
                rlTentSeen[a] = rlTentSeen[a] or now
                if not (keep and keep[a]) and (old or now - rlTentSeen[a] >= (minAge or 0)) then
                    rlRetireBody(c)
                    retiredNow[#retiredNow + 1] = c
                    rlTentSeen[a] = nil
                    n = n + 1
                    names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", ""))
                end
            end
        end
    end
    if n > 0 then log(string.format("LEFTOVERS: retired %d of %d (%s): %s", n, live, why or "", table.concat(names, ", "))) end
    -- (lua169, playtest 10-17 15:09 "an invisible enemy at the end of wave 3 that I had to execute"): at a wave start
    -- the game can hand a just-dead body to the NEW wave before it reports itself alive again; the sweep hid it and
    -- the enemy fought on invisible. Check every body retired here again 1.5 s and 4 s later: alive -> shown again.
    if n > 0 and #retiredNow > 0 then
        local loads = rlLoadCount or 0
        for _, ms in ipairs({ 1500, 4000 }) do
            ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("leftover recheck", function()
                if (rlLoadCount or 0) ~= loads or not rlRunActive or rlRunOver then return end
                if rlLoadTrace and os.clock() - rlLoadTrace < 30 then return end
                for _, c in ipairs(retiredNow) do
                    local a = try(function() return c:GetAddress() end)
                    if a and rlRetired[a] and valid(c) and not rlIsDeadNow(c) then
                        log("LEFTOVERS: " .. className(c) .. " came back ALIVE after being retired -> shown again")
                        rlUnretireBody(c)
                    end
                end
            end) end) end)
        end
    end
    return n
end
rlClearGen = 0
-- (lua122) death signal found by the lua121 probe: InteractionState is 0 while an enemy lives and turns non-zero
-- the moment it dies (the corpse becomes interactable); the body only hides 6-15 s later, and its AI controller stays
-- (lua179, playtest 16:48 "enemies stuck at the spawn point, invisible and executable"): InteractionState is NOT a
-- death flag - 1 means "can be executed" (an unaware or staggered enemy shows the takedown prompt). Every check that
-- read "InteractionState ~= 0" as dead hid LIVE unaware enemies: the invisible, executable enemies seen all day (and
-- on Nexus). Death now comes from CharacterObjectState, read through the game's own enum names (Dead/Die/Despawn...).
-- (lua182) CharacterObjectState turned out to be a spawn state (None/PreSpawn/PostSpawn/Spawn) with no death value, and
-- the lua179 lookup re-ran on every call. Death is now: InteractionState non-zero AND the AI controller gone (a dying
-- body loses its controller at once - lua119; an executable but living enemy keeps it).
function rlCosMap() return true end
function rlIsDeadNow(c)          -- true only for a body that is really dead (not merely executable)
    local address = try(function() return c:GetAddress() end)
    local life = address and RL_MOB_LIFE and RL_MOB_LIFE[address]
    if life and life.dead then
        -- (lua425b, Schizo 14:58 'Tachy is fighting an invisible enemy') a pooled body the game hands out again keeps its old
        -- "zero HP" record when no new SP_MobAlive comes. Up (IS 0) with its AI controller = alive again: the record is
        -- cleared. Before, the retire watch showed it (IS 0) and the corpse sweep hid it again (record dead) every 2 s -
        -- a live, invisible enemy that Tachy fought and the wave waited on.
        local st0 = try(function() return c.InteractionState end)
        local ctl0 = try(function() return c.Controller end)
        if st0 == 0 and ctl0 and valid(ctl0) then
            RL_MOB_LIFE[address] = nil
            log("MOB LIFE: " .. tostring(className(c)) .. " is up again after a zero-HP notice -> counted alive")
            return false
        end
        return true
    end
    if life then return false end
    local st = try(function() return c.InteractionState end)
    if not (type(st) == "number" and st ~= 0) then return false end
    local ctl = try(function() return c.Controller end)
    if ctl and valid(ctl) then return false end
    local a = try(function() return c:GetAddress() end)   -- (lua280 B1-a) last seen dead (re-countability)
    if a then rlDeadSeenAt = rlDeadSeenAt or {}; rlDeadSeenAt[a] = os.clock() end
    return true
end
-- (lua280 B1-a / F1, active test 3 13:16:14-13:16:20: a wave-14 NA_41 still alive 33 s after its pick stood on the spawn point and was
-- counted as "WAVE 16"; rlWaveSet is replaced at every count, so every survivor looked "uncounted") a body counted into a wave may be
-- counted again only if, after that pick, it was seen in the game's pool, dead, or un-retired (= the game handed it out again), and
-- at least 20 s have passed (the old rule). Used by the batch count, the watchdog's "wave down -> next wave" and WAVE SYNC.
function rlRecountable(a, recycled)
    -- A pooled corpse is not a fresh arrival until the game makes it active again.
    if recycled and (rlBodyDead(recycled) or rlIsDeadNow(recycled)) then return false end
    local pk = a and rlPickedAt and rlPickedAt[a]
    if not pk then return true end
    if not recycled and os.clock() - pk < 20 then return false end
    local function after(t, slack) return t ~= nil and t > pk + (slack or 0) end
    return after(rlPooledAt and rlPooledAt[a]) or after(rlDeadSeenAt and rlDeadSeenAt[a]) or after(rlUnretiredAt and rlUnretiredAt[a], 1.0)
end
function rlBodyDead(c)          -- wave-clear / victory checks keep the old, proven signal (an executable enemy may
    if rlHid(c) == true or rlIsDeadNow(c) then return true end
    local st = try(function() return c.InteractionState end)
    return type(st) == "number" and st ~= 0
end
function rlWatchWaveClear(slot)
    if RL_NATIVE_PHASES and not rlATOld() then return rlNativeBossGate(slot) end
    rlClearGen = rlClearGen + 1
    rlGateCapLogged = nil
    rlGateCountedLimbo, rlGateCountedOver = {}, {}                       -- (lua281) counted limbo bodies: first sighting / override logged
    rlGateOthersAt, rlGateBrought, rlGateOverrideLogged = nil, {}, nil   -- (lua280 B3-a) limbo "others": first sighting, brought once, override logged once
    local gen, clearTicks, t0, sawAlive = rlClearGen, 0, os.clock(), true   -- (lua123) counted bodies were alive: with the
    -- auto-test they all died in the first kill pulse, so "never seen alive" made every boss wait for the 20 s fallback
    log(string.format("wave %d counted: waiting for it to be cleared, then boss %d", BOSSES[slot].wave - 1, slot))
    local function tick()
        if gen ~= rlClearGen or rlRunOver then return end
        ExecuteInGameThread(function()
            if gen ~= rlClearGen then return end
            if rlLoopsHold and rlLoopsHold() then ExecuteWithDelay(500, tick); return end   -- (lua280 B4-a) walks bodies: hold while paused / just unpaused
            local alive = 0
            safe("wave clear watch", function()
                for _, c in ipairs(rlWaveBodies or {}) do
                    -- (summoned tentacles, CH_M_NA_14, arrive on the spawn point with a wave but aren't part of its
                    -- phase - the game moves on without them, and the auto-test can't kill them)
                    -- (lua119) a dying body loses its AI controller at once; it only HIDES when the corpse has dissolved
                    -- (10-15 s later) - waiting for that was the long pause before each boss
                    if valid(c) and not rlBodyGone(c) then   -- (lua278 P2) IS 1 bodies hold the boss
                        -- (lua281, active test 5 16:29:57-16:33:10: two COUNTED wave-19 bodies, NA_29_Var1 + NA_46, stayed in limbo
                        -- (InteractionState 1, AI on) 1-4 m from Eve for over 2 minutes and held boss 2 for 192 s) a counted limbo body
                        -- is brought next to Eve once and holds the gate at most RL_GATE_LIMBO_S, like the uncounted "others"
                        local holds = true
                        if not AUTOTEST and try(function() return c.InteractionState end) == 1 and valid(try(function() return c.Controller end)) then
                            local a = try(function() return c:GetAddress() end)
                            if a then
                                rlGateCountedLimbo = rlGateCountedLimbo or {}
                                local t1 = rlGateCountedLimbo[a]
                                if not t1 then
                                    t1 = os.clock(); rlGateCountedLimbo[a] = t1
                                    local pawn = rlGetPawnG and rlGetPawnG()
                                    local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
                                    local l = try(function() return c:K2_GetActorLocation() end)
                                    if e and l and dist3d(e, l) > 4 and not (rlDownedTooShort and rlDownedTooShort(c)) then   -- (lua289)
                                        local d = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                        local to = { X = e.X + (l.X - e.X) / d * 300, Y = e.Y + (l.Y - e.Y) / d * 300, Z = e.Z + 50 }
                                        pcall(function() c:SetActorHiddenInGame(false) end)
                                        rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "gate bring counted")
                                    end
                                    if rlAggro then rlAggro(c) end
                                    log(string.format("BOSS GATE counted limbo wave %d: %s (is=1) %s -> brought / aggro, holds the gate at most %d s", BOSSES[slot].wave - 1, className(c):gsub("_Blueprint_C$", ""), (e and l) and string.format("%.0f m from Eve", dist3d(e, l)) or "?", RL_GATE_LIMBO_S or 30))
                                elseif os.clock() - t1 >= (RL_GATE_LIMBO_S or 30) then
                                    holds = false
                                    rlGateCountedOver = rlGateCountedOver or {}
                                    if not rlGateCountedOver[a] then rlGateCountedOver[a] = true
                                        log(string.format("BOSS GATE override wave %d: counted %s still in limbo %.0f s -> no longer holds the boss", BOSSES[slot].wave - 1, className(c):gsub("_Blueprint_C$", ""), os.clock() - t1)) end
                                end
                            end
                        end
                        -- (lua313) any counted body that has stood still RL_GATE_STILL_S (stuck in the scenery, unhittable) stops holding the boss
                        -- (lua322, active test 10-26 16:06 D4 "boss wave isn't triggering": a counted NA_44_Type_B stood around 13 m out for 2+ min;
                        -- STUCK (3/3) and STILL WATCH (2x) kept moving it next to Eve, which reset its stillness clock, so the 60 s release never came)
                        -- a counted body the mod has already had to move 3+ times no longer holds the boss once the gate has waited 45 s
                        local movedN = 0
                        do local a2 = try(function() return c:GetAddress() end)
                           if a2 then movedN = ((rlStillBrought and rlStillBrought[a2]) or 0) + ((rlStuck and rlStuck[a2] and rlStuck[a2].moves) or 0) + ((rlLimboBrought and rlLimboBrought[a2]) or 0) end end
                        if holds and not rlATOld() and (rlStillFor(c) >= (RL_GATE_STILL_S or 60) or (movedN >= 1 and os.clock() - t0 >= 10) or rlGateFar(c) or os.clock() - t0 >= (RL_GATE_CAP_S or 120)) then
                            holds = false
                            local a = try(function() return c:GetAddress() end)
                            rlGateStillDone = rlGateStillDone or {}
                            if a and not rlGateStillDone[a] then rlGateStillDone[a] = true
                                log(string.format("BOSS GATE wave %d: %s stood still %.0f s / moved by the mod %d x -> removed, no longer holds the boss", BOSSES[slot].wave - 1, className(c):gsub("_Blueprint_C$", ""), rlStillFor(c), movedN))
                                pcall(rlRetireBody, c)
                            end
                        end
                        if holds then alive = alive + 1 end
                    end
                end
            end)
            -- (lua216, active test 10-18 13:10 "wave 19's enemies spawned, halfway through the fight it said wave 19, and the
            -- boss came before it was finished"): the game reused pooled bodies for wave 19, so only one late body was
            -- counted as the wave. Once the counted bodies are down, any other live enemy still up in the arena also
            -- holds the boss back (at most 60 s, so a stuck body can't block the boss for ever).
            -- (lua278 P2 / Grok B) the 120 s cap is gone (active test 2: boss 2 started over live enemies after 131 s); a downed
            -- body holds the boss until it dies or the LIMBO SWEEP (20 s) retires it. A 300 s backstop stays, logged.
            if alive == 0 and sawAlive and os.clock() - t0 >= 300 and not rlGateCapLogged then rlGateCapLogged = true; log("BOSS GATE wave " .. (BOSSES[slot].wave - 1) .. ": still held after 300 s -> boss starts anyway") end
            if alive == 0 and sawAlive and os.clock() - t0 < 300 then safe("wave clear others", function()
                local pawn = rlGetPawnG and rlGetPawnG()
                local pa = pawn and try(function() return pawn:GetAddress() end)
                local others = {}
                -- (lua271, active test 10-22 16:18 "boss at wave 10 spawned in before wave 9 was completed": a floor tentacle and
                -- an unaware NA_17 were still up). For players, floor tentacles and living enemies the game marks as
                -- executable (InteractionState 1) hold the boss too; the auto-test keeps the old rule (it can't kill them).
                local deadFn = rlBodyGone   -- (lua278 P2)
                local limbo = {}
                for a, c in pairs(rlRegistry or {}) do
                    if a ~= pa and not (rlWaveSet and rlWaveSet[a]) and valid(c) and rlHid(c) ~= true and not deadFn(c)
                       and (not AUTOTEST or not className(c):find("^CH_M_NA_14_"))
                       and (rlIsMobBody == nil or rlIsMobBody(c) or className(c):find("^CH_M_NA_14_"))
                       and (valid(try(function() return c.Controller end)) or try(function() return c.InteractionState end) == 0)   -- (lua263) no-controller bodies hold the boss too
                       and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                        local nm = className(c):gsub("_Blueprint_C$", "")
                        if not AUTOTEST and rlStillFor(c) >= (RL_GATE_STILL_S or 60) then      -- (lua313) stuck for good: released
                            rlGateStillDone = rlGateStillDone or {}
                            if not rlGateStillDone[a] then rlGateStillDone[a] = true
                                log(string.format("BOSS GATE wave %d: other %s stood still %.0f s -> removed, no longer holds the boss", BOSSES[slot].wave - 1, nm, rlStillFor(c)))
                                pcall(rlRetireBody, c)
                            end
                        elseif rlLimboIdle and rlLimboIdle(c) then   -- (lua347) idle unaware / activated but still: never holds the boss
                            rlGateIdleSkip = (rlGateIdleSkip or 0) + 1
                        elseif try(function() return c.InteractionState end) == 0 then   -- a fighter holds the boss, (lua368) at most 8 s
                            local gk = tostring(rlLoopStartGen) .. ":" .. tostring(slot)
                            if rlGateOtherKey ~= gk then rlGateOtherKey, rlGateOtherAt = gk, {} end   -- per run and per gate
                            rlGateOtherAt[a] = rlGateOtherAt[a] or os.clock()
                            if not (RL_FLAGS and RL_FLAGS.nogateclear) and os.clock() - rlGateOtherAt[a] >= (RL_GATE_OTHER_S or 3) then
                                local l = try(function() return c:K2_GetActorLocation() end)
                                if l and hz and hz.warpFx then pcall(hz.warpFx, l) end
                                pcall(rlRetireBody, c)
                                log(string.format("BOSS GATE wave %d: other %s still up %.0f s after the counted bodies went down -> removed", BOSSES[slot].wave - 1, nm, os.clock() - rlGateOtherAt[a]))
                            else others[#others + 1] = nm end
                        else
                            -- (lua280 B3-a / C4, active test 3 13:21:18: a recycled NA_29_Var2 51 m from Eve, unaware, held the gate) a limbo
                            -- body (IS 1, AI on) is brought next to Eve ONCE, at once, for her to finish (downed crawlers die when attacked),
                            -- and holds the gate at most RL_GATE_LIMBO_S after the counted bodies went down; then BOSS GATE override
                            limbo[#limbo + 1] = nm
                            rlGateBrought = rlGateBrought or {}
                            if not AUTOTEST and not rlGateBrought[a] then
                                rlGateBrought[a] = true
                                local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
                                local l = try(function() return c:K2_GetActorLocation() end)
                                if e and l and dist3d(e, l) > 4 and not (rlDownedTooShort and rlDownedTooShort(c)) then   -- (lua289)
                                    local d = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                    local to = { X = e.X + (l.X - e.X) / d * 300, Y = e.Y + (l.Y - e.Y) / d * 300, Z = e.Z + 50 }
                                    pcall(function() c:SetActorHiddenInGame(false) end)
                                    rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "gate bring")
                                    if rlAggro then rlAggro(c) end
                                    log(string.format("BOSS GATE bring wave %d: %s (is=%s) %.0f m from Eve -> moved next to her", BOSSES[slot].wave - 1, nm, tostring(try(function() return c.InteractionState end)), dist3d(e, l)))
                                end
                            end
                        end
                    end
                end
                rlGateOthersAt = (#limbo > 0) and (rlGateOthersAt or os.clock()) or nil
                if #limbo > 0 then
                    if os.clock() - rlGateOthersAt < (RL_GATE_LIMBO_S or 30) then   -- (lua347) the autotest too
                        for _, n in ipairs(limbo) do others[#others + 1] = n end
                    elseif not rlGateOverrideLogged then
                        rlGateOverrideLogged = true
                        log(string.format("BOSS GATE override wave %d: %d limbo bodies (%s) still up %.0f s after the counted bodies went down -> boss starts over them", BOSSES[slot].wave - 1, #limbo, table.concat(limbo, ", "), os.clock() - rlGateOthersAt))
                    end
                end
                if #others > 0 then
                    alive = #others
                    if not rlOthersLogged or os.clock() - rlOthersLogged > (os.clock() - t0 > 120 and 10 or 4) then
                        rlOthersLogged = os.clock()
                        log(string.format("BOSS GATE wave %d: counted bodies down, %d other enemies still up after %.0f s: %s", BOSSES[slot].wave - 1, #others, os.clock() - t0, table.concat(others, ", ")))
                    end
                end
            end) end
            if alive > 0 then sawAlive = true end
            -- (lua120) what is the wave still waiting for? (user: long wait before each boss) every 4 s
            if alive > 0 and math.floor(os.clock() - t0) % 4 == 0 then safe("clear diag", function()
                local parts, pawn = {}, rlGetPawnG and rlGetPawnG(); local here = pawn and pawn:K2_GetActorLocation()
                for _, c in ipairs(rlWaveBodies or {}) do
                    if valid(c) and rlHid(c) ~= true and not className(c):find("^CH_M_NA_14_") then
                        local l = try(function() return c:K2_GetActorLocation() end)
                        parts[#parts + 1] = string.format("%s ctl=%s d=%s", className(c):gsub("_Blueprint_C$", ""), tostring(valid(try(function() return c.Controller end))),
                            (l and here) and string.format("%.0fm", dist3d(l, here)) or "?")
                    end
                end
                log(string.format("wave %d still alive after %.0f s: %s", BOSSES[slot].wave - 1, os.clock() - t0, table.concat(parts, " | ")))
            end) end
            if alive == 0 and sawAlive then clearTicks = clearTicks + 1 else clearTicks = 0 end
            if not sawAlive and os.clock() - t0 > 20 then sawAlive = true end      -- never saw it alive: fall back to the old rule
            if clearTicks >= 2 then
                log(string.format("wave %d cleared after %.0f s", BOSSES[slot].wave - 1, os.clock() - t0))
                -- (lua206, playtest 03:11 "the boss arena fading to dark takes too long"): the darkness starts the moment
                -- the wave before the boss is cleared, so the arena is dark when the boss arrives
                if hz and hz.bossMood then safe("boss mood early", function() hz.bossMood(true) end) end
                rlSweepTentacles(0, "boss wave next")
                ExecuteWithDelay(400, function() ExecuteInGameThread(function() safe("boss start", function() rlStartBossPhase(slot, "wave cleared") end) end) end)
                return
            end
            ExecuteWithDelay(500, tick)          -- (lua127) twice a second: 2 quiet ticks = 1 s (was 2 s + 1.5 s)
        end)
    end
    ExecuteWithDelay(1000, tick)
end
local BOSS_MAX_SCALE = 1.15     -- coloured bosses get colour + speed, but only a little extra size
local getReadyAt = -100        -- os.clock() when "Get ready" started (wave 1 waits for it to finish)

-- (v27 perf) FindFirstOf scans every object in the game: cache the player controller while it stays valid
local cachedPC = nil
function rlDropPC() cachedPC = nil end
function rlForgetActors() cachedPC = nil end   -- (lua256) called at every map load
function rlGetPC()
    if cachedPC and valid(cachedPC) then return cachedPC end
    cachedPC = FindFirstOf("SBPlayerController")
    if not valid(cachedPC) then cachedPC = nil end
    return cachedPC
end
local function getPawn()
    local pc = rlGetPC()
    if not valid(pc) then return nil end
    local p = pc.Pawn
    if valid(p) then return p end
    return nil
end
rlGetPawnG = getPawn          -- (lua125) for code above this point (the clear diag errored: getPawn was nil there)

local bossWaveNow = function() return 0 end     -- replaced below once the wave counter exists
-- (lua430) Omega's Royal Guard Pair = CH_NPC_Rael only (NA_41 Revenants are regular Omega enemies)
function rlBossPatSkip(slot, pat)
    local b = rlBossPick and rlBossPick[slot]
    return (b and b.key == "RoyalGuards" and rlArena and rlArena.key == "nk" and pat:find("NA_41", 1, true)) and true or false
end
local function bossDef(c, target)
    local n = className(c)
    local next = target or (bossWaveNow() + 1)
    for slot, B in ipairs(BOSSES) do
        -- (v20.1) with the boss pool the script starts each boss phase itself, so a body only counts as the boss
        -- once that phase has been started (the Corrupter's class also turns up as a normal wave-18 enemy)
        local gated = rlBossPick and rlBossPick[slot] and not (rlBossStarted and rlBossStarted[slot])
        if not gated and (math.abs(next - B.wave) <= 2 or next == 1) then   -- (count can lag a wave behind; snapped below)
            local late = rlBossWaveAt and rlBossWaveAt[B.wave] and os.clock() - rlBossWaveAt[B.wave] > 20   -- (lua470) escorts only at the arrival
            for pi, pat in ipairs(B.match) do if not (late and pi > 1) and n:find(pat) and not rlBossPatSkip(slot, pat) then return B end end
        end
    end
    return nil
end

local seenClassLog = {}
-- (v23) the current wave's enemies that are still standing (hazards end with their wave)
function rlAliveWaveBodies()
    local out = {}
    for _, c in ipairs(rlWaveBodies or {}) do
        -- (lua184, playtest 17:31 "Second Wind didn't seem to function"): corpses stay visible ~10-15 s and were still
        -- counted here, so "half the wave is down" never happened (and hazards ended late). Dead bodies are left out now.
        if valid(c) and rlHid(c) ~= true and not rlIsDeadNow(c) then out[#out + 1] = c end
    end
    return out
end
-- (lua278, action plan P1 / Grok A) one wrong predicate: rlBodyDead counts InteractionState ~= 0 as dead, but IS 1 also
-- covers living bosses (the Stalker fought 283 s at IS 1), unaware arrivals and downed crawlers. rlBodyDead stays for the
-- act-on loops (tier abilities, stuck mover, autotest pull). rlBodyGone = hidden, or IS ~= 0 with no controller (really
-- dead); the autotest keeps the IS rule (its kill effect leaves controllers on corpses for up to 18 s).
function rlBodyGone(c)
    if rlHid(c) == true then return true end
    if AUTOTEST then return rlBodyDead(c) end
    return rlIsDeadNow(c)
end
-- live, visible, non-boss, non-tentacle enemies inside the arena (optionally without one actor)
function rlLiveMobsInArena(except)
    local out = {}
    for a, c in pairs(rlRegistry or {}) do
        if valid(c) and c ~= except and rlHid(c) ~= true and not rlBodyGone(c) and not bossDef(c) and rlBossActor ~= c
           and not (bossBodies and bossBodies[a])
           and (rlIsMobBody == nil or rlIsMobBody(c))
           and (not className(c):find("^CH_M_NA_14_") or (rlWaveSet and rlWaveSet[a]) or (rlCarry and rlCarry[a]))
           and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
            out[#out + 1] = c
        end
    end
    return out
end
function rlNamesOf(list)
    local t = {}
    for _, c in ipairs(list) do t[#t + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) .. string.format("(is=%s)", tostring(try(function() return c.InteractionState end))) end
    return table.concat(t, ", ")
end
-- (lua278, P5 / Grok E) bosses are nudged 5 s and 12 s after their entrance: battle state, focus, move if still out of
-- battle or more than 12 m from Eve (active test 2: the Stalker stood off for a long time)
function rlBossNudge(boss)
    local loads = rlLoadCount or 0
    for _, ms in ipairs({ 5000, 12000 }) do
        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("boss nudge", function()
            if (rlLoadCount or 0) ~= loads or not rlRunActive or rlRunOver or not valid(boss) or rlBodyGone(boss) then return end
            local pawn = rlGetPawnG and rlGetPawnG(); if not valid(pawn) then return end
            local d = dist3d(boss:K2_GetActorLocation(), pawn:K2_GetActorLocation())
            local bat = try(function() return boss:IsBattle() end)
            if bat == true and d <= 12 then log(string.format("BOSS NUDGE +%d s: %s in battle %.0f m from Eve - nothing to do", ms / 1000, className(boss), d)); return end   -- (lua279) logged (active test 3: no NUDGE lines at all)
            local ctrl = try(function() return boss:GetController() end)
            if not (ctrl and valid(ctrl)) then log(string.format("BOSS NUDGE +%d s: %s has no controller (bat=%s d=%.0f m) - left alone", ms / 1000, className(boss), tostring(bat), d)); return end
            local okB = bat == true or pcall(function() boss:Event_ChangeBattleState(true) end)
            pcall(function() ctrl:K2_SetFocus(pawn) end)
            local okM = pcall(function() StaticFindObject("/Script/AIModule.Default__AIBlueprintHelperLibrary"):SimpleMoveToActor(ctrl, pawn) end)
            log(string.format("BOSS NUDGE +%d s: %s bat=%s d=%.0f m -> battle %s, focus, move %s", ms / 1000, className(boss), tostring(bat), d, tostring(okB), okM and "sent" or "FAILED"))
        end) end) end)
    end
end
-- (lua269) one body's state for the stall diagnostics: hidden flags (ours / the game's pool / the actor), spawn state,
-- InteractionState, AI controller, battle state, where it is
function rlBodyState(c)
    if not valid(c) then return "invalid" end
    local a = try(function() return c:GetAddress() end)
    local ctl = try(function() return c.Controller end)
    local l = try(function() return c:K2_GetActorLocation() end)
    local pawn = rlGetPawnG and rlGetPawnG()
    local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
    return string.format("%s wave=%s adopt=%s ret=%s hidG=%s hidA=%s os=%s is=%s ctl=%s bat=%s dE=%s dZ=%s dA=%s",
        (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BluePrint_C$", ""),
        tostring(a and rlWaveSet and rlWaveSet[a] or false), tostring(a and rlAdopted and rlAdopted[a] ~= nil or false),
        tostring(a and rlRetired and rlRetired[a] or false),
        tostring(try(function() return c.bCharacterHiddenInGame end)), tostring(try(function() return c.bHidden end)),
        tostring(try(function() return c.CharacterObjectState end)), tostring(try(function() return c.InteractionState end)),
        tostring(ctl ~= nil and valid(ctl)), tostring(try(function() return c:IsBattle() end)),
        (l and e) and string.format("%.0f", dist3d(l, e)) or "?", (l and e) and string.format("%.1f", (l.Z - e.Z) / 100) or "?",
        l and string.format("%.0f", dist3d(l, ARENA)) or "?")
end
function rlStallDiag(w, tag)
    local parts, seen = {}, {}
    for _, c in ipairs(rlWaveBodies or {}) do
        local a = try(function() return c:GetAddress() end)
        if a then seen[a] = true end
        parts[#parts + 1] = "W:" .. rlBodyState(c)
    end
    for a, c in pairs(rlRegistry or {}) do
        if not seen[a] and valid(c) and not rlIsDeadNow(c)
           and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
            parts[#parts + 1] = "R:" .. rlBodyState(c)
        end
    end
    log(string.format("STALLDIAG wave %d %s: %d bodies | %s", w, tag, #parts, table.concat(parts, " || "):sub(1, 2500)))
end
-- (lua312) boss bodies that are not CH_M_ classes (the Royal Guard Pair is CH_NPC_Rael_Blueprint_C)
RL_EXTRA_ENEMY = { "^CH_NPC_Rael_" }
RL_BOSS_EXTRA_MATCH = { RoyalGuards = { "^CH_NPC_Rael_" } }
function rlBossMatch(b)
    local m = {}
    for _, p in ipairs((b and RL_BOSS_EXTRA_MATCH[b.key or ""]) or {}) do m[#m + 1] = p end   -- (lua487) first: lua470 keeps only pattern #1 after 20 s, so Rael is RoyalGuards' #1
    for _, p in ipairs((b and b.match) or {}) do m[#m + 1] = p end
    return m
end
local function isEnemyClass(n)
    if n:find("^CH_M_") then return true end
    for _, p in ipairs(RL_EXTRA_ENEMY) do if n:find(p) then return true end end
    -- (bosses are CH_M_ classes too)
    return false
end

local function isMob(c)
    local n = className(c)
    if not n then return false end
    if not isEnemyClass(n) then return false end
    local hidden = rlHid(c)
    if hidden == true then return false end
    if rlNativeArenaArrival and rlNativeArenaArrival(c) then return true end
    if bossDef(c) then return true end              -- bosses report state 3 even while fighting
    if bossWaveNow() == 0 then return true end      -- so does the first enemy, waiting for Eve
    local state  = try(function() return c.CharacterObjectState end)
    -- (lua270, laptop STALLDIAG 10-22 04:39: wave 8 NA_18 went back to the pool; the stall phase kick then brought NA_18,
    -- NA_17, NA_40_Type_B and floor tentacles into the arena, visible and in battle, but all with state 3 - so they were
    -- read as parked spares, never counted, and the run sat on wave 8 for 12 min). State 3 + visible + in battle + in the
    -- arena is a live enemy, not a spare.
    if state == 3 then
        if try(function() return c.bHidden end) == true then return false end
        if try(function() return c:IsBattle() end) ~= true then return false end
        local l = try(function() return c:K2_GetActorLocation() end)
        return l ~= nil and dist3d(l, ARENA) <= ARENA_RADIUS_M
    end
    return true                                     -- (state 3 bodies outside the rule above = parked spares)
end
rlIsMobBody = function(c) return isMob(c) and not bossDef(c) end   -- (lua237) wave watchdog: regular enemies only

-------------------------------------------------------------------------------
-- running the game's own data events from script (v17.5)
-- (SBO port) the next line named the function with a dot before it, which matchmaking_scan_test reads as a call.
-- CreateSBZoneEvent(type, alias) of SBBlueprintLibrary runs one zone event of the given type; type 2 =
-- AttachActorEffect, whose alias is an EventActorEffectTable row (our rows put an EffectTable effect on Eve).
-------------------------------------------------------------------------------
-- (lua202, second-run crash, Fable/Grok H1') stop every mod zone event (effects on Eve) from the end of a run until the
-- next map's ClientRestart, so nothing is active or in flight on Eve when the arena is left. Type 32 (finish) still goes out.
rlQuiesced, rlLoadInProgress = false, false
rlZeCount, rlZeLastAt, rlZeSuppressed = {}, nil, 0
local ZE_ALLOW_WHEN_QUIET = { [32] = true }
function rlQuiesce(why)
    if RL_FLAGS and RL_FLAGS.noquiesce then return end
    if rlQuiesced then return end
    rlQuiesced = true
    if rlStopAutotest then pcall(rlStopAutotest) end
    log("QUIESCE: no more mod zone events (" .. tostring(why) .. ")")
end
-- (SBO port) the zone events SBO lets SP fire (matchmaking_scan_test; ESBZoneEventType and RunEvent read in Ghidra on
-- 26123051, the rows read in SP's installed pak): kind 2 AttachActorEffect on the effect rows SP's scripts name and on
-- the game's heal row SE_10_E_ActorEff_011, kind 13 ItemAction on SP's refill and LP rows, kind 32 FinishBossChallenge
-- on the six arenas' finish rows. No other row. Kind 0 Spawn is refused: SP's spawn rows chain actor events (the
-- starter's EventOnDead runs RL<n>_ZE_StartWaves, a ZonePhaseEvent). Kind 22 ZonePhaseEvent is refused: it runs further
-- zone events through RunEvent. SP's runs therefore spawn no split, Tachy or starter enemy, cannot start a wave phase
-- from script and cannot reach their boss waves (wave 10, wave 20, a raid's final boss) in SBO.
RL_ZONE = { said = {}, FINISH = { Xion_Boss_Mann_ZoneE_008 = true, WLB_Boss_Behemoth_ZoneE_003 = true,
    ME_Boss_Sawshark_ZoneE_008 = true, SE_Boss_Crawler_E_ZoneWarp_001 = true, Nest_Boss_ExoSuit_ZoneE_010 = true,
    NK_Boss_Scarlet_ZoneE_011 = true }, ROWS = { [2] = { SE_10_E_ActorEff_011 = true }, [13] = {} } }
for r in ("RL_AE_Dmg10 RL_AE_KillMobs RL_AE_NoRevive RL_AE_Recover RL_HZ_E_Hurt05 RL_HZ_E_Hurt10 RL_HZ_E_Hurt20 RL_HZ_E_Slow "
    .. "RL_HZ_E_Stun RL_HZ_M_Stun RL_TA_Tag RL_TA_Detect RL_MX_M_028 RL_MX_M_029 RL_MX_M_066 RL_MX_M_082"):gmatch("%S+") do
    RL_ZONE.ROWS[2][r] = true
end
for n in ("002 003 004 005 006 007 008 009 010 011 012 013 014 015 016 017 018 019 020 021 022 023 024 025 026 027 030 "
    .. "031 032 033 034 036 037 038 039 040 041 042 043 044 045 046 047 048 049 051 052 053 054 055 056 057 059 060 061 "
    .. "062 063 064 065 067 069 071 072 073 074 075 076 077 078 079 080 081"):gmatch("%d+") do
    RL_ZONE.ROWS[2]["RL_MX_P_" .. n] = true
end
for i = 1, 12 do
    RL_ZONE.ROWS[13][string.format("RL_ItemA_Refill_%03d", i)] = true
    RL_ZONE.ROWS[13][string.format("RL_ZE_Refill_%03d", i)] = true
end
for id in ("d1_a d1_b win_a fail_a d2_a d2_b win_b fail_b d3_a d3_b sub_a d4_a d4_b sub_b final_a d5_a d5_b final_b d5_c "
    .. "omega_a"):gmatch("%S+") do
    RL_ZONE.ROWS[13]["RL_ItemA_LP_" .. id] = true
end
function RL_ZONE.allowed(kind, name)
    if type(name) ~= "string" then return false end
    if kind == 32 then return RL_ZONE.FINISH[name] == true end
    return RL_ZONE.ROWS[kind] ~= nil and RL_ZONE.ROWS[kind][name] == true
end
local ZE_ATTACH_EFFECT = 2
local function runZoneEvent(zeType, alias)
    if rlQuitting then return false end
    if rlRaidLive() then   -- (lua491) a raid is the final boss alone: SP starts no wave phase and kills no starter enemy
        if type(alias) == "string" and alias:match("^RL%d?_Phase_%d%d%d$") then log("RAID: wave phase " .. alias .. " not started (a raid is the final boss alone)"); return false end
    end
    if alias == "RL_AE_KillMobs" and rlStarterKept() then return rlRaidKillBoss() end   -- (online) a joined run too
    -- (online) a guest held until the host's next normal wave: no wave or boss phase of her own, no RL_AE_KillMobs (the starter lives)
    if rlJoinHeld() and type(alias) == "string" and (alias:match("^RL%d?_Phase_%d%d%d$") or alias:find("_PB[12]_") or alias == "RL_AE_KillMobs") then
        log("JOIN: " .. alias .. " not started (held until the host's next normal wave)"); return false
    end
    local quiet = rlQuiesced or (rlLoadInProgress and not (RL_FLAGS and RL_FLAGS.noquiesce))
    if quiet and not ZE_ALLOW_WHEN_QUIET[zeType] then
        rlZeSuppressed = rlZeSuppressed + 1
        if rlZeSuppressed <= 5 or rlZeSuppressed % 50 == 0 then log("zone event " .. tostring(alias) .. " suppressed (quiesced) #" .. rlZeSuppressed) end
        return false
    end
    local k = tostring(zeType) .. ":" .. tostring(alias)
    rlZeCount[k] = (rlZeCount[k] or 0) + 1; rlZeLastAt = os.clock()
    if not RL_ZONE.allowed(zeType, alias) then   -- (SBO port) a refused kind or row: one log line per kind
        if not RL_ZONE.said[tostring(zeType)] then
            RL_ZONE.said[tostring(zeType)] = true
            log("zone event kind " .. tostring(zeType) .. " (" .. tostring(alias) .. ") refused in SBO: SP's feature that fires it is off" .. (zeType == 22 and " (wave and boss phases: SP runs cannot reach their boss waves)" or zeType == 0 and " (SP's split, Tachy and starter enemies)" or ""))
        end
        return false
    end
    local lib = StaticFindObject("/Script/SB.Default__SBBlueprintLibrary")
    if not valid(lib) then log("zone event: no SBBlueprintLibrary"); return false end
    -- (SBO port) the one guarded call matchmaking_scan_test allows; U.find and find_name are StaticFindObject and FName.
    local U, find_name = { find = StaticFindObject }, FName
    local function zone_event(kind,name)
        assert(RL_ZONE.allowed(kind,name),'zone event refused')
        U.find('/Script/SB.Default__SBBlueprintLibrary'):CreateSBZoneEvent(kind,find_name(name))
    end
    local ok, err = pcall(zone_event, zeType, alias)
    if not ok then log("zone event " .. alias .. " failed: " .. tostring(err)) end
    return ok
end
rlRunZoneEvent = runZoneEvent

-- refill = the data's own ItemAction rows (type 13); the alias may mean the zone-event row or the item-action
-- row, so both are tried and the log shows which one does something. Heal = an existing game event that puts
-- "recover 100% HP" on Eve (type 2), used as the visible proof that this path works at all.
local ZE_ITEM_ACTION = 13
local REFILL_EVENTS = {}
for i = 1, 12 do
    REFILL_EVENTS[#REFILL_EVENTS + 1] = { ZE_ITEM_ACTION, string.format("RL_ItemA_Refill_%03d", i) }
    REFILL_EVENTS[#REFILL_EVENTS + 1] = { ZE_ITEM_ACTION, string.format("RL_ZE_Refill_%03d", i) }
end
local HEAL_EVENT = { ZE_ATTACH_EFFECT, "SE_10_E_ActorEff_011" }
-- potions are carried in a limited stack that only a camp rest refills (EffectAction_RecoveryItems); try the
-- camp effect by its effect name (works only if the alias can be an effect; otherwise the data row in v1.3 will)
REFILL_EVENTS[#REFILL_EVENTS + 1] = { ZE_ATTACH_EFFECT, "T_Item_RecoveryItems" }
REFILL_EVENTS[#REFILL_EVENTS + 1] = { ZE_ATTACH_EFFECT, "RL_AE_Recover" }
local function refillSupplies(why, heal)
    local n = 0
    for _, e in ipairs(REFILL_EVENTS) do if runZoneEvent(e[1], e[2]) then n = n + 1 end end
    if heal then runZoneEvent(HEAL_EVENT[1], HEAL_EVENT[2]) end
    log(string.format("supplies restock (%s): %d/%d events sent%s", why, n, #REFILL_EVENTS, heal and " + heal" or ""))
end

-------------------------------------------------------------------------------
-- wave tracking
-------------------------------------------------------------------------------
local seen = {}          -- address -> { actor=, alive=, name= }
local wave, kills, aliveCount = 0, 0, 0
bossWaveNow = function() return wave end

bossBodies = {}
local function resetRun(reason)
    if next(seen) ~= nil or wave > 0 then log("run reset (" .. reason .. ")") end
    seen, wave, kills, aliveCount = {}, 0, 0, 0
    bossBodies = {}
    rlBossWaveAt = nil   -- (lua470)
    rlRefilled = false
    rlMods, rlModRolled, rlMobSpeedMul = {}, {}, 1.0
    rlRetired, rlRetiredPooled, rlRetiredLoc = {}, {}, {}      -- (lua163) per run: addresses are reused by new bodies
    rlBlinkers = {}; rlWaveSet = nil
    rlBlinkMoved, rlBlinkRefused = 0, {}   -- (lua487) polish: the last wave's blinks never show up as 'TIER BLINK wave 0' in the next run
    -- (lua70) only inside a run (a run modifier may have changed Eve's speed); never touch her in story play
    if rlRunActive then safe("eve speed reset", function() local p = getPawn(); if valid(p) then p.CustomTimeDilation = 1.0
        if rlEveGravBase then p.CharacterMovement.GravityScale = rlEveGravBase end end end) end
    rlEveGravBase = nil; rlPrevWaveN = 0
    if rlTierAbilitiesStop then rlTierAbilitiesStop() end
    if ann and ann.setMods then ann.setMods({}) end
    rlSeenTiers = {}
    if ann and ann.setRoster then ann.setRoster({}) end
    if ann then ann.hide() end
    if hz then safe("hazard stop", function() hz.stop("run reset") end) end
    if hz and hz.untint then safe("arena untint", function() hz.untint() end) end
    if hz and hz.bossMood then safe("boss mood off", function() hz.bossMood(false) end) end
    rlMusicSubDown = false
    if rlMusicEvent and ann and ann.track and not rlRunOver then rlMusicEvent("stop") end
    if menu and menu.listenStop then menu.listenStop() end
    if startBossWatch then startBossWatch(0) end
end
rlResetRun = resetRun

-------------------------------------------------------------------------------
-- run modifiers (v18): one random modifier at wave 5 and at wave 15, listed top-left for the rest of the run
-------------------------------------------------------------------------------
-- (lua206, playtest 10-18 03:20 "the fast enemies' animations are still strange while attacking: little hiccups before
-- their attacks land"): speeding enemies up with time dilation speeds up their animations, but the game's own attack
-- timers (hit windows, parry flashes) run on world time, so a sped-up swing waits at the hit frame = the hiccup. Speed
-- now comes from MOVEMENT speed (walk / run, acceleration, turning); animations run at a near-normal x1.08 at most.
-- Only the erratic "unpredictable" type (Revenant, Omega) keeps full time dilation and its hiccups on purpose.
RL_MOB_DIL_SMOOTH = 1.08
rlBaseMove = rlBaseMove or {}
function rlSetMobSpeed(c, mul, erratic)
    mul = math.min(RL_MOB_DIL_MAX, mul or 1.0)
    local a = try(function() return c:GetAddress() end); if not a then return end
    a = tostring(a) .. className(c)
    local dil = erratic and mul or math.min(mul, RL_MOB_DIL_SMOOTH)
    pcall(function() c.CustomTimeDilation = dil end)
    local cm = try(function() local m = c.CharacterMovement; if valid(m) then return m end end)
    if not cm then return end
    local b = rlBaseMove[a]
    if not b then
        b = { walk = try(function() return cm.MaxWalkSpeed end), acc = try(function() return cm.MaxAcceleration end),
              rot = try(function() local r = cm.RotationRate; return { Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll } end) }
        rlBaseMove[a] = b
    end
    local k = mul / dil                      -- what the animations don't carry, movement does
    pcall(function() if b.walk then cm.MaxWalkSpeed = b.walk * k end end)
    pcall(function() if b.acc then cm.MaxAcceleration = b.acc * k end end)
    pcall(function() if b.rot then cm.RotationRate = { Pitch = b.rot.Pitch, Yaw = b.rot.Yaw * k, Roll = b.rot.Roll } end end)
end
function rlResetMobSpeed(c)
    pcall(function() c.CustomTimeDilation = 1.0 end)
    local a = try(function() return c:GetAddress() end); local b = a and rlBaseMove[tostring(a) .. className(c)]
    if not b then return end
    local cm = try(function() local m = c.CharacterMovement; if valid(m) then return m end end)
    if cm then
        pcall(function() if b.walk then cm.MaxWalkSpeed = b.walk end end)
        pcall(function() if b.acc then cm.MaxAcceleration = b.acc end end)
        pcall(function() if b.rot then cm.RotationRate = b.rot end end)
    end
end
local MOD_WAVES = { [5] = true, [15] = true }
rlMods, rlModRolled = {}, {}
rlMobSpeedMul = 1.0
-- (lua153) balance limits: no pair of modifiers (plus difficulty, Omega and hazards) may make a run impossible
RL_MOB_DIL_MAX   = 1.6    -- an enemy never runs faster than x1.6 (tier x modifiers x Omega x hazard). (lua185, playtest 17:35
                         -- "sped up enemies have jerky movements": x1.8-2.1 time dilation made animation / movement stutter; was 2.1)
RL_MODSPEED_MAX  = 1.45   -- modifiers + Omega together add at most x1.45 enemy speed
RL_EVE_SPEED_MIN = 0.85   -- Eve is never slowed below x0.85 by modifiers
RL_EVE_GRAV_MIN  = 0.60   -- modifier gravity never below x0.60 (lua187, playtest 17:59 "low gravity needs to drop down a bit": was 0.40;
                         -- Moon Walker x Featherweight stacked to the floor)
RL_MOB_SIZE_MAX  = 2.0    -- no regular enemy grows past x2.0 (bosses are never resized by modifiers)
-- extra damage taken per effect row (melee, ranged; negative = reduction). Shared rows don't stack, so rows are de-duplicated.
local RL_HURT_ROWS = {
    RL_MX_P_002 = { 57, 0 }, RL_MX_P_003 = { 0, 30 }, RL_MX_P_053 = { 0, 100 }, RL_MX_P_014 = { 30, 0 },
    RL_MX_P_032 = { 23, 0 }, RL_MX_P_024 = { 0, 23 }, RL_MX_M_028 = { 15, 15 },
    RL_MX_P_005 = { -30, -30 }, RL_MX_P_038 = { -10, 0 }, RL_MX_P_039 = { -10, 0 }, RL_MX_P_040 = { -10, 0 },
    RL_MX_P_037 = { -18, 0 }, RL_MX_P_041 = { 0, -21 }, RL_MX_P_042 = { 0, -10 }, RL_MX_P_043 = { 0, -10 }, RL_MX_P_044 = { 0, -10 },
}
local RL_HURT_MAX = 100   -- net extra damage taken of one kind may not pass +100%
function rlModsCompatible(list)
    local seen, me, ra = {}, 0, 0
    for _, d in ipairs(list) do
        for _, grp in ipairs({ d.eve or {}, d.mobs or {} }) do
            for _, r in ipairs(grp) do
                if not seen[r] and RL_HURT_ROWS[r] then seen[r] = true; me = me + RL_HURT_ROWS[r][1]; ra = ra + RL_HURT_ROWS[r][2] end
            end
        end
    end
    return me <= RL_HURT_MAX and ra <= RL_HURT_MAX, me, ra
end
local function applyEveSpeed()
    local m, g = 1.0, 1.0
    for _, d in ipairs(rlMods) do m = m * (d.eveSpeed or 1.0); g = g * (d.gravity or 1.0) end
    m = math.max(m, RL_EVE_SPEED_MIN); if g < 1.0 then g = math.max(g, RL_EVE_GRAV_MIN) end
    local p = getPawn()
    if valid(p) then safe("eve speed", function() p.CustomTimeDilation = m end) end
    -- (lua126) modifier knob: Eve's gravity (Featherweight / Moon Walker)
    if g ~= 1.0 and valid(p) then safe("eve gravity", function()
        local cm = p.CharacterMovement
        if not rlEveGravBase then rlEveGravBase = cm.GravityScale end
        cm.GravityScale = rlEveGravBase * g
    end) end
end
-- (lua487) G13 fix 1: Eve's real gravity, read once at run loops start. Hazards start at wave 2 at the earliest, so a
-- modifier rolled while LOW GRAVITY is up no longer takes the lowered value as its base (x0.39 for the rest of the run).
function rlSeedEveGravBase(p)
    if valid(p) and rlEveGravBase == nil then safe("eve gravity base", function() rlEveGravBase = p.CharacterMovement.GravityScale end) end
end
-- (lua237, Vera P3 "after a jump the player floated, then fell to their death"): low gravity (the LOW GRAVITY hazard,
-- Featherweight / Moon Walker) makes every jump climb much higher, and the fall back down from that height can kill.
-- While Eve's gravity is below its normal value, her climb stops 5 m above the point she left the ground.
-- The highest climb of each jump is logged (FALL GUARD) so the limit can be tuned.
RL_FALL_CAP_CM = 500
function rlFallGuard(gen)
    local groundZ, peak, capped, normal = nil, 0, false, nil
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive or rlRunOver then return end
        ExecuteInGameThread(function() safe("fall guard", function()
            local p = getPawn(); if not valid(p) then return end
            local cm = p.CharacterMovement; if not valid(cm) then return end
            local gs = cm.GravityScale
            normal = normal or rlEveGravBase or gs
            if rlEveGravBase and rlEveGravBase > (normal or 0) then normal = rlEveGravBase end
            local low = gs < (normal or gs) * 0.95
            local z = p:K2_GetActorLocation().Z
            if cm.MovementMode ~= 3 then                                         -- not falling: on the ground
                if peak > 0 and low then log(string.format("FALL GUARD: jump peaked %.0f cm above take-off (gravity x%.2f)%s", peak, gs / (normal or gs), capped and " - capped" or "")) end
                groundZ, peak, capped = z, 0, false
                return
            end
            if not groundZ then groundZ = z end
            peak = math.max(peak, z - groundZ)
            if low and z - groundZ > RL_FALL_CAP_CM then
                local v = cm.Velocity
                if v and v.Z > 0 then cm.Velocity = { X = v.X, Y = v.Y, Z = 0.0 }; capped = true end
            end
        end) end)
        ExecuteWithDelay(150, tick)
    end
    ExecuteWithDelay(150, tick)
end
-- (lua281, Difficulty 2) EDGE GUARD: the desert arena is a round floor with an open ramp and drops past the rim. Once wave 1 is
-- under way, Eve beyond edgeR from the centre (or edgeDrop under the floor) is put back on the floor, 15 m from the centre on
-- her own side. Arenas without edgeR (Difficulty 1 chamber) don't run it.
function rlEdgeGuard(gen)
    local last = -100
    local armed = false        -- (lua281c, D2 test 2 17:43:40: it fired at wave 1 while Eve was still on the entrance ramp, 43 m out
                               -- = the jerky arrival, and she skipped the arena's intro trigger) armed once Eve is on the floor
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive or rlRunOver then return end
        ExecuteInGameThread(function() safe("edge guard", function()
            local A = rlArena
            if not (A and A.edgeR) or (bossWaveNow() or 0) < 1 or rlVictory then return end
            if rlLoopsHold and rlLoopsHold() then return end
            local p = getPawn(); if not valid(p) then return end
            local l = p:K2_GetActorLocation()
            local dx, dy = l.X - A.centre.X, l.Y - A.centre.Y
            local r = math.sqrt(dx * dx + dy * dy)
            local low = A.floorZ and A.edgeDrop and l.Z < A.floorZ - A.edgeDrop
            if not armed then
                if r < 2500 and not low then armed = true; log(string.format("EDGE GUARD armed: Eve on the arena floor (%.1f m from the centre)", r / 100)) end
                return
            end
            if (r > A.edgeR or low) and os.clock() - last > 2 then
                last = os.clock()
                local k = r > 1 and 1500 / r or 0
                local dest = { X = A.centre.X + dx * k, Y = A.centre.Y + dy * k, Z = (A.floorZ or l.Z) + 120 }
                pcall(function() p:K2_TeleportTo(dest, { Pitch = 0.0, Yaw = math.deg(math.atan(-dy, -dx)), Roll = 0.0 }) end)
                log(string.format("EDGE GUARD: Eve %.1f m from the centre, Z %.0f (%s) -> back on the floor at 15 m", r / 100, l.Z, low and "under the floor" or "past the rim"))
            end
            -- (lua285, test 10-24: a CH_M_NA_29_Var2 wandered 37 m out and held the boss gate 66 s) ENEMY EDGE GUARD: a counted,
            -- living, non-boss wave enemy past the rim (or under the floor) on two checks 2 s apart is warped (shimmer) next to Eve
            if os.clock() - (rlEnemyEdgeAt or -100) >= 2 then
                rlEnemyEdgeAt = os.clock()
                for _, rec in ipairs((rlEB and rlEB.list) or {}) do
                    local c = rec.c
                    if not rec.done and valid(c) and not bossDef(c) and rlHid(c) ~= true and not (rlIsDeadNow and rlIsDeadNow(c)) then
                        local m = try(function() return c:K2_GetActorLocation() end)
                        local out = false
                        if m then
                            local mr = math.sqrt((m.X - A.centre.X) ^ 2 + (m.Y - A.centre.Y) ^ 2)
                            out = mr > A.edgeR or (A.floorZ and A.edgeDrop and m.Z < A.floorZ - A.edgeDrop)
                        end
                        if out then rec.rimN = (rec.rimN or 0) + 1 else rec.rimN = 0 end
                        if out and rec.rimN >= 2 and (rec.rimWarps or 0) < 2 then
                            rec.rimN = 0
                            local d = math.max(1, math.sqrt((m.X - l.X) ^ 2 + (m.Y - l.Y) ^ 2))
                            local k2 = math.min(1, 500 / d)
                            local to = { X = l.X + (m.X - l.X) * k2, Y = l.Y + (m.Y - l.Y) * k2, Z = l.Z + 50 }
                            local moved = rlWarpToEve(c, to, math.deg(math.atan(l.Y - to.Y, l.X - to.X)), "rim bring")
                            if rlAggro then pcall(rlAggro, c) end
                            if moved then      -- (lua487) G10 fix 2: a warp counts and logs only when rlWarpToEve moved the body
                                rec.rimWarps = (rec.rimWarps or 0) + 1
                                log(string.format("ENEMY EDGE GUARD: %s %.0f m from the centre (past the rim) -> warped next to Eve (%d/2)", rec.cls, math.sqrt((m.X - A.centre.X) ^ 2 + (m.Y - A.centre.Y) ^ 2) / 100, rec.rimWarps))
                            end
                        end
                    end
                end
            end
        end) end)
        ExecuteWithDelay(500, tick)
    end
    ExecuteWithDelay(500, tick)
end
-- (lua126) modifier knobs on each wave's enemies: one colour tier up by chance (tierUp), bigger (mobScale)
function rlModMobKnobs(mobs)
    local ms, tu = 1.0, 0
    for _, d in ipairs(rlMods or {}) do ms = ms * (d.mobScale or 1.0); tu = math.max(tu, d.tierUp or 0) end
    ms = math.min(ms, 1.4)
    if tu > 0 and rlHzTierUp then
        for _, c in ipairs(mobs) do if math.random() < tu then safe("mod tier up", function() rlHzTierUp(c) end) end end
    end
    if ms ~= 1.0 then
        for _, c in ipairs(mobs) do
            if not className(c):find("^CH_M_NA_14_") and not (bossBodies and bossBodies[c:GetAddress()]) then safe("mod size", function()
                local sc = c:GetActorScale3D()
                local ms = math.min(ms, RL_MOB_SIZE_MAX / math.max(0.1, sc.X))
                if ms <= 1.001 then return end
                local hh = c.CapsuleComponent:GetScaledCapsuleHalfHeight()
                c:SetActorScale3D({ X = sc.X * ms, Y = sc.Y * ms, Z = sc.Z * ms })
                local l = c:K2_GetActorLocation()
                rlMoveActor(c, { X = l.X, Y = l.Y, Z = l.Z + hh * (ms - 1.0) + 5.0 }, nil, "mob size lift")
            end) end
        end
    end
end
-- (lua216, active test 10-18 13:22 "Tachy Unbound is too powerful, it makes you immortal"): out of the roll until it
-- is reworked (a timed Tachy burst per wave instead of a gauge that never runs out needs a data build)
local MOD_OFF = { ["Tachy Unbound"] = true }
local function rollModifier(w)
    local pool = {}
    for i, d in ipairs(GEN.MODS) do
        local taken = MOD_OFF[d.name] and not (rlForceMod == d.name)
        for _, a in ipairs(rlMods) do if a.name == d.name then taken = true end end
        if not taken then
            local test = {}; for _, a in ipairs(rlMods) do test[#test + 1] = a end; test[#test + 1] = d
            if rlModsCompatible(test) then pool[#pool + 1] = d end
        end
    end
    if #pool == 0 then return end
    local d = pool[math.random(1, #pool)]
    if rlForceMod then for _, x in ipairs(GEN.MODS) do if x.name == rlForceMod then d = x end end end
    rlMods[#rlMods + 1] = d
    rlMobSpeedMul = math.min(RL_MODSPEED_MAX, rlMobSpeedMul * (d.mobSpeed or 1.0))
    local n = 0
    for _, row in ipairs(d.eve) do if rlRunZoneEvent(2, row) then n = n + 1 end end
    for _, row in ipairs(d.mobs) do rlRunZoneEvent(2, row) end
    applyEveSpeed()
    log(string.format("MODIFIER on wave %d: %s (+ %s / - %s) | %d Eve effects, %d enemy effects, eve speed x%.2f, enemy speed x%.2f%s%s%s%s%s",
        w, d.name, d.up, d.down, n, #d.mobs, d.eveSpeed or 1, rlMobSpeedMul,
        d.mobScale and (", enemy size x" .. d.mobScale) or "", d.tierUp and (", tier-up " .. d.tierUp) or "",
        d.gravity and (", gravity x" .. d.gravity) or "", d.pulse and (", " .. #d.pulse .. " wave pulses") or "", d.perKill and ", kill heal" or ""))
    if ann then
        safe("mods panel", function() ann.setMods(rlMods) end)        -- (lua127) the panel at once, the splash after the wave's
        ExecuteWithDelay(1300, function() ExecuteInGameThread(function() safe("mod splash", function()   -- (was 3 s)
            ann.splash(d.name:upper(), "+ " .. d.up .. "    - " .. d.down, { 1.0, 0.78, 0.2 }, 3.2)
        end) end) end)
    end
end
function onWaveCounted(w)
    if w == 1 then
        local ok = rlRunZoneEvent(2, "RL_AE_NoRevive")
        log("one life: revive blocked (" .. tostring(ok) .. ")")
    end
    if MOD_WAVES[w] and not rlModRolled[w] then rlModRolled[w] = true; rollModifier(w) end
    -- enemy-side modifier effects only reach enemies that exist, so re-send them each wave
    local rows = {}
    for _, d in ipairs(rlMods) do for _, r in ipairs(d.mobs) do rows[#rows + 1] = r end end
    if #rows > 0 then
        for _, ms in ipairs({ 800, 3000 }) do
            ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("mob mods", function()
                for _, r in ipairs(rows) do rlRunZoneEvent(2, r) end
            end) end) end)
        end
    end
    if #rlMods > 0 then applyEveSpeed() end
    -- (lua126) knobs fired at each wave start: pulses (short buffs / costs) and one heal per enemy of the last wave
    local killed = rlPrevWaveN or 0
    rlPrevWaveN = #(rlWaveBodies or {})
    for _, d in ipairs(rlMods) do
        if d.pulse then for i, r in ipairs(d.pulse) do
            if d.name == "Blood Price" and i == 1 then r = "RL_HZ_E_Hurt20" end   -- (lua153) % of current HP: costly, never lethal
            rlRunZoneEvent(2, r)
        end end
        if d.perKill and killed > 0 and w > 1 then
            local n = math.min(6, killed)
            for i = 1, n do
                ExecuteWithDelay(i * 200, function() ExecuteInGameThread(function() safe("kill heal", function() rlRunZoneEvent(2, d.perKill) end) end) end)
            end
            log(string.format("MODIFIER %s: %d kill heals", d.name, n))
        end
    end
end

-------------------------------------------------------------------------------
-- tiers
-------------------------------------------------------------------------------
local dumpedClass, dumpedFuncs = {}, false

local function dumpOnce(c)
    -- one-time diagnostics: material parameter names per enemy type, effect/buff functions on SBCharacter
    -- (lua254) diagnostics only, now behind debugflag "diag": they walk material / class reflection data (struct arrays,
    -- property values), the kind of read 2952 has been unsafe with, and the 10-19 17:10 heap-corruption crash came right
    -- after one. The one thing the material dump fed (which classes have a body tint) is now the known list above.
    if not (RL_FLAGS and RL_FLAGS.diag) then return end
    local cn = className(c)
    if not dumpedClass[cn] then
        dumpedClass[cn] = true
        safe("material dump", function()
            local mesh = c.Mesh
            local n = mesh:GetNumMaterials()
            for i = 0, math.min(n, 3) - 1 do
                local m = mesh:GetMaterial(i)
                if valid(m) then
                    local vec, sca = {}, {}
                    try(function() m.VectorParameterValues:ForEach(function(_, e) vec[#vec + 1] = e:get().ParameterInfo.Name:ToString() end) end)
                    try(function() m.ScalarParameterValues:ForEach(function(_, e) sca[#sca + 1] = e:get().ParameterInfo.Name:ToString() end) end)
                    for _, v in ipairs(vec) do if v == BASE_TINT then hasBaseTint[cn] = true end end
                    log(string.format("MAT %s [%d/%d] %s | vec: %s | scalar: %s", cn, i, n, m:GetFName():ToString(),
                        table.concat(vec, ","), table.concat(sca, ",")))
                end
            end
        end)
    end
    if not dumpedFuncs then
        dumpedFuncs = true
        safe("function dump", function()
            local found = {}
            local cls = StaticFindObject("/Script/SB.SBCharacter")
            cls:ForEachFunction(function(f)
                local fn = f:GetFName():ToString()
                if fn:find("Effect") or fn:find("Buff") or fn:find("Stat") or fn:find("HP") or fn:find("Material") or fn:find("Color") then
                    found[#found + 1] = fn
                end
            end)
            log("FUNCS SBCharacter: " .. table.concat(found, ", "))
        end)
    end
end

local function tierRange(w)
    local cap = rlFinalChallenge and 6 or (rlDifficulty and DIFFICULTIES[rlDifficulty].cap or 5)
    -- a new tier every 2 waves; (lua127) higher difficulties start higher up the ladder (D3-4 +1, D5 +2, Omega +2)
    local base = rlFinalChallenge and 3 or (1 + math.floor(((rlDifficulty or 1) - 1) / 2))
    local top = math.min(#TIERS, cap, base + math.floor((w - 2) / 2))
    return math.max(1, top - 2), top
end

local function shuffle(t) for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end; return t end

local function applyTier(c, t, maxScale, maxSpeed)
    if RL_FLAGS and RL_FLAGS.notier then return end            -- (lua197) crash hunt: no tier speed / size / colour
    local T = TIERS[t]
    local scale = math.min(T.scale, maxScale or 99)
    -- (lua277g, Schizo 04:07 "crawlers are still surviving"; the stuck bodies are mostly NA_29 crawlers / squids and NA_41
    -- Revenants) A/B in code (the harness clears debugflags.txt): these classes keep their normal size and speed, only the
    -- tier colour is applied. If they stop getting stuck, the size / speed change is the cause.
    -- (lua277h) RESULT launch 48: with normal size / speed NA_29_Var2 5 + NA_41 2 were still stuck (= baseline) -> not the
    -- cause; A/B switched off again (debugflag "tierab" brings it back)
    local cnT = className(c) or ""
    if RL_FLAGS and RL_FLAGS.tierab and (cnT:find("^CH_M_NA_29") or cnT:find("^CH_M_NA_41_")) then
        if not rlTierSkipLogged then rlTierSkipLogged = true; log("TIER A/B (lua277g): NA_29 / NA_41 keep their normal size and speed (colour only)") end
        rlCrumb("tier skip size/speed " .. cnT)
        scale = 1.0
    else
    rlCrumb("tier speed " .. tostring(t))   -- (lua273)
    safe("tier speed", function() rlSetMobSpeed(c, math.min(T.speed, maxSpeed or 99) * (rlMobSpeedMul or 1.0), T.blink == true) end)
    end
    if scale ~= 1.0 then
        rlCrumb("tier size " .. string.format("%.2f", scale))   -- (lua273)
        safe("tier size", function()
            local hh = c.CapsuleComponent:GetScaledCapsuleHalfHeight()
            c:SetActorScale3D({ X = scale, Y = scale, Z = scale })
            local l = c:K2_GetActorLocation()
            if not (RL_BENCH and RL_BENCH.nogates) then   -- (lua278 P8) nogates: no teleport of any kind at arrival
            rlMoveActor(c, { X = l.X, Y = l.Y, Z = l.Z + hh * (scale - 1.0) + 5.0 }, nil, "tier lift")
            end
        end)
    end
    safe("tier tint", function()
        -- (lua256) no dynamic material is created by the script: SetVector/ScalarParameterValueOnMaterials makes the
        -- engine turn each slot into a MID once per mesh and re-uses it on later calls (recycled bodies included)
        if not (c and c:IsValid()) then return end
        rlCrumb("tint " .. className(c))
        local col = { X = T.color[1], Y = T.color[2], Z = T.color[3] }
        if hasBaseTint[className(c)] then
            local b = BASE_TINT_BOOST
            c.Mesh:SetVectorParameterValueOnMaterials(FName(BASE_TINT), { X = col.X * b, Y = col.Y * b, Z = col.Z * b })
            c.Mesh:SetVectorParameterValueOnMaterials(FName(GLOW_COLOR), col)       -- glow recoloured, brightness untouched
        else
            c.Mesh:SetVectorParameterValueOnMaterials(FName(GLOW_COLOR), col)       -- no body tint: colour the glow
            c.Mesh:SetScalarParameterValueOnMaterials(FName(GLOW_PARAM), GLOW_POWER)
        end
    end)
end

local function resetLook(c)
    -- recycled bodies keep last wave's look unless we reset it
    -- (lua273, overnight: 2 freezes stopped right after "WAVE N batch of K" with no later crumb) a crumb per step
    rlCrumb("look reset speed " .. tostring(className(c)))
    safe("reset speed", function() rlResetMobSpeed(c) end)
    rlCrumb("look reset size")
    safe("reset size", function() c:SetActorScale3D({ X = 1.0, Y = 1.0, Z = 1.0 }) end)
end

-- (v18.8) enemy roster: the first time a tier shows up in a run it is added to the top-right trait panel
rlSeenTiers = {}
function rlSawTier(t)
    if rlSeenTiers[t] then return end
    rlSeenTiers[t] = true
    local list = {}
    for i, T in ipairs(TIERS) do
        if rlSeenTiers[i] then list[#list + 1] = { title = T.plural, traits = T.traits, color = T.color, new = (i == t) } end
    end
    if ann and ann.setRoster then ann.setRoster(list) end
    log("roster: first " .. TIERS[t].plural .. " of the run")
end
local lastTier = {}      -- tint can't be undone, so a recycled tinted body keeps (at least) its old tier
local function promoteWave(mobs, w)
    -- wave 1 (starter) is plain; from wave 2 a guaranteed share of each wave is promoted, growing to 90%
    local n = #mobs
    local promote = 0
    if w >= 2 then promote = math.max(1, math.floor(n * math.min(0.90, 0.40 + (w - 2) * 0.08) + 0.5)) end
    local order = {}
    for i = 1, n do order[i] = i end
    shuffle(order)
    local chosen = {}
    for k = 1, promote do chosen[order[k]] = true end
    local low, top = tierRange(math.max(w, 2))
    local tally = {}
    rlCrumb("promote " .. n .. " (" .. promote .. " tiered)")   -- (lua273)
    for i, c in ipairs(mobs) do
        dumpOnce(c)
        resetLook(c)
        local a = c:GetAddress()
        local t = chosen[i] and math.random(low, top) or nil
        if lastTier[a] and (not t or t < lastTier[a]) then t = lastTier[a] end
        if t and not rlFinalChallenge and rlDifficulty and DIFFICULTIES[rlDifficulty] then t = math.min(t, DIFFICULTIES[rlDifficulty].cap + 1) end   -- (lua180)
        lastTier[a] = t
        -- diagnostic for the next data build: what tags does the game put on this enemy?
        local tags = {}
        if DEBUG then try(function() c.CharacterTags:ForEach(function(_, e) tags[#tags + 1] = e:get():ToString() end) end) end
        if t then applyTier(c, t); rlSawTier(t); tally[#tally + 1] = TIERS[t].name else tally[#tally + 1] = "normal" end
        if t and TIERS[t].blink then rlAddBlinker(c) end
        tally[#tally] = tally[#tally] .. "[" .. table.concat(tags, "/") .. "]"
    end
    dlog("  tiers: " .. table.concat(tally, ", "))
    rlCrumb("mod knobs")   -- (lua273)
    safe("mod knobs", function() rlModMobKnobs(mobs) end)
    if (rlMobSpeedMul or 1.0) ~= 1.0 then      -- modifier: enemy speed for the untiered ones too
        for i, c in ipairs(mobs) do if not lastTier[c:GetAddress()] then safe("mod speed", function() rlSetMobSpeed(c, rlMobSpeedMul, false) end) end end
    end
end

-- (v23) hazard Elite Escort: one tier up for this enemy
function rlHzTierUp(c)
    local a = c:GetAddress()
    -- (user 10-14 05:48) one tier above the cap is intended - (lua180, playtest 16:54 "I had Brutes spawn in on the run",
    -- Difficulty 1): a recycled body keeps its old tint, and Bounty Hunter's tier-up was added on top again each time it
    -- came back (Swarmer -> Rusher -> Brute). Now never past the difficulty's cap + 1.
    local cap = rlFinalChallenge and 6 or math.min(5, ((rlDifficulty and DIFFICULTIES[rlDifficulty] and DIFFICULTIES[rlDifficulty].cap) or 5) + 1)
    local t = math.min(cap, (lastTier[a] or 0) + 1)
    lastTier[a] = t
    applyTier(c, t); rlSawTier(t)
    if TIERS[t].blink then rlAddBlinker(c) end
end

-------------------------------------------------------------------------------
-- (lua129, user 07:13 "set them up") tier abilities - every tier now does something, not just speed / size:
--   Rusher (2): every 8-12 s jumps up to 9 m toward Eve from 10-30 m out, through rlWarpToEve (shimmer and sound; never while it fights) (lua487)
--   Brute (3): within 7 m, stomps every 6-9 s (small boom + jolt; 5% HP if Eve is within 3.5 m)
--   Splitter (4): bursts into two small Swarmers when it dies (data v2.3 rows RL_SPLIT_nn)
--   Juggernaut (5): within 12 m, every 9-12 s a 1.2 s charge-up shimmer, then a shockwave (10% HP within 5 m)
--   Revenant (6): blinks behind Eve (unchanged, below)
-------------------------------------------------------------------------------
RL_SPLIT_CHANCE = 0.2          -- (lua312) share of Splitter deaths that burst into two Swarmers (was every death)
RL_BLINK_MIN_M, RL_BLINK_MAX_M = 10, 30          -- (lua487) Settled 13: the Rusher blinks only from 10-30 m out
RL_BLINK_GAP_MIN_S, RL_BLINK_GAP_MAX_S = 8, 12   -- (lua487) Settled 13: its next blink comes 8-12 s after a move
RL_BLINK_RETRY_S = 2                             -- (lua487) Settled 13: its next try comes 2 s after a refused blink
local TA = { gen = 0, next = {}, aliveSeen = {}, childSeen = {}, pending = {}, splitIdx = 0 }
local function taEve() local p = getPawn(); if p and valid(p) then return p:K2_GetActorLocation(), p end end
local function taDist(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) / 100 end
local function taSfx(n) if ann and ann.sfx then ann.sfx(n) end end
local function taSplit(c)
    local loc = try(function() return c:K2_GetActorLocation() end); if not loc then return end
    local rows = GEN.SPLIT_ROWS or {}
    if #rows < 2 then return end
    TA.splitIdx = TA.splitIdx % math.floor(#rows / 2) + 1
    local r1, r2 = rows[TA.splitIdx * 2 - 1], rows[TA.splitIdx * 2]
    -- (lua301, Schizo 04:21 "Splitters don't seem to be splitting"): every arena has its own split rows (data 1025s: RLn_SPLIT_nn;
    -- before, the clones all kept the name RL_SPLIT_nn and only one arena's copy could spawn)
    local pre = (rlArena and rlArena.prefix) or "RL_"
    r1, r2 = r1:gsub("^RL_", pre), r2:gsub("^RL_", pre)
    TA.pending[#TA.pending + 1] = { loc = loc, untilT = os.clock() + 8, need = 2, place = 2 }
    rlSplitQuietUntil = os.clock() + 4          -- no spawn-point explosion for the children
    if hz and hz.warnFx then hz.warnFx(loc, 1.4, 700) end
    taSfx("tier_split")
    local ok1, ok2 = runZoneEvent(0, r1), runZoneEvent(0, r2)
    log(string.format("TIER split: %s burst (%s %s / %s %s)", className(c), r1, tostring(ok1), r2, tostring(ok2)))
end
-- (lua372) ZOMBIE SWAP: a removed idle enemy is replaced by one fresh Swarmer that arrives next to Eve (the split rows; the
-- arrival goes through the split-child path: moved to the spot, made a Swarmer, added to the wave)
rlSwapN, rlSwapW, rlSwapRun = 0, -1, 0
function rlZombieSwap(why)
    if RL_FLAGS and RL_FLAGS.noswap then return false end
    if not (rlRunActive and not rlRunOver and not rlVictory) then return false end
    local w = wave or 0
    for _, B in ipairs(BOSSES or {}) do if w == B.wave then return false end end
    if w >= (WAVES_TO_WIN or 20) then return false end
    if rlSwapW ~= w then rlSwapW, rlSwapN = w, 0 end
    if rlSwapN >= (RL_SWAP_MAX or 3) then return false end
    local rows = GEN.SPLIT_ROWS or {}
    if #rows < 1 then return false end
    local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
    if not e then return false end
    rlSwapN = rlSwapN + 1; rlSwapRun = rlSwapRun + 1
    TA.splitIdx = TA.splitIdx % math.max(1, #rows) + 1
    local pre = (rlArena and rlArena.prefix) or "RL_"
    local r = rows[TA.splitIdx]:gsub("^RL_", pre)
    local ang = math.random() * 6.283
    local loc = { X = e.X + math.cos(ang) * 650, Y = e.Y + math.sin(ang) * 650, Z = e.Z }
    TA.pending[#TA.pending + 1] = { loc = loc, untilT = os.clock() + 8, need = 1, place = 1 }
    rlSplitQuietUntil = os.clock() + 4
    if hz and hz.warpFx then pcall(hz.warpFx, loc) end
    local ok = runZoneEvent(0, r)
    log(string.format("ZOMBIE SWAP w%d: %s -> fresh enemy %s (%s) next to Eve | wave %d of %d, run %d", w, tostring(why), r, tostring(ok), rlSwapN, RL_SWAP_MAX or 3, rlSwapRun))
    return ok
end
-- (lua375) WAVE FLOOR: tops a thin wave up with fresh enemies (same spawn path as the zombie swap), around the arena
-- (online) EXTRAS: n-1 extra enemies per normal wave of an online run of n players (none on waves 10 and 20)
function rlExtraCount(w, n)
    if w == 10 or w == 20 then return 0 end
    return math.max(0, (n or 1) - 1)
end
-- (online) a pick both games make alike: LCG (glibc constants) seeded from the run id, the wave and the index
function rlSeededPick(run, w, i)
    local x = ((run or 0) * 7919 + (w or 0) * 104729 + (i or 0) * 1299709 + 12345) % 2147483648
    local function nxt() x = (x * 1103515245 + 12345) % 2147483648; return x / 2147483648 end
    nxt()
    local ang = nxt() * 360
    local dist = 900 + nxt() * 500
    nxt()
    return ang, dist, 1 + math.floor(x / 65536)
end
-- the online player count: the host counts a guest only while her line is in his run (coop v9 players()), a guest reads
-- the host's line (1 when not linked)
function rlOnlinePlayers()
    local c = rlCoop; local role = c and c.role and c.role()
    if not (c and role and c.linked and c.linked()) then return 1 end
    local n = role == "host" and c.players and c.players() or role == "guest" and c.partner and c.partner.players
    return math.max(1, math.min(4, tonumber(n) or 1))
end
-- (online) the extras: once a wave, after the wave floor, same spawn path, seeded so both games place them alike
rlExtraWave = -1
function rlWaveExtras(w)
    -- a new run (new run id or, with no link and run 0, a new run map load) may extend the same wave again
    local key = string.format("%d:%d:%d", rlLoopStartGen or 0, (rlCoop and rlCoop.run) or 0, w)
    if rlExtraWave == key then return 0 end
    local n = rlOnlinePlayers()
    -- coop sp players <n>: SBO's head carries its fake count while no one is linked (a test aid; extras only, no down rule)
    if n == 1 and rlSboRun and rlCoop and rlCoop.status and not (rlCoop.linked and rlCoop.linked()) then n = math.max(1, math.min(4, tonumber(rlCoop.status.members) or 1)) end
    local k = rlExtraCount(w, n)
    if k <= 0 then return 0 end
    rlExtraWave = key
    return rlWaveTopUp(w, k, true)
end
function rlWaveTopUp(w, n, seeded)
    if not seeded and RL_FLAGS and RL_FLAGS.nofloor then return 0 end   -- (online) nofloor (on by default since lua391) stops the floor only, not the extras
    if not (rlRunActive and not rlRunOver and not rlVictory) or wave ~= w or n <= 0 then return 0 end
    local rows = GEN.SPLIT_ROWS or {}
    if #rows < 1 then return 0 end
    local pre = (rlArena and rlArena.prefix) or "RL_"
    local base = SPAWN or ARENA
    local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
    local z = (e and e.Z) or base.Z
    local sent = 0
    for i = 1, n do
        local ang, d
        if seeded then
            local a, dd, ri = rlSeededPick(rlCoop and rlCoop.run, w, i)
            ang, d = math.rad(a), dd
            TA.splitIdx = (ri - 1) % #rows + 1
        else
            TA.splitIdx = TA.splitIdx % math.max(1, #rows) + 1
            ang = math.random() * 6.283
            d = 900 + math.random() * 500
        end
        local r = rows[TA.splitIdx]:gsub("^RL_", pre)
        local cx, cy = (e and e.X) or base.X, (e and e.Y) or base.Y
        local loc = { X = cx + math.cos(ang) * d, Y = cy + math.sin(ang) * d, Z = z }
        TA.pending[#TA.pending + 1] = { loc = loc, untilT = os.clock() + 8, need = 1, place = 1 }
        if hz and hz.warpFx and i <= 3 then pcall(hz.warpFx, loc) end
        if runZoneEvent(0, r) then sent = sent + 1 end
    end
    rlSplitQuietUntil = os.clock() + 4
    return sent
end
-- a split child arrived (handleBatch): move it to the Splitter's corpse, make it a Swarmer, add it to this wave
function rlSplitPending(reserve)
    local now = os.clock()
    for _, j in ipairs(TA.pending) do if j.need > 0 and j.untilT > now then
        if reserve then j.need = j.need - 1 end
        return true
    end end
    return false
end
function rlTierSplitChild(c)
    local a = c:GetAddress()
    if TA.childSeen[a] and os.clock() - TA.childSeen[a] < 20 then return end
    TA.childSeen[a] = os.clock()
    local job
    for _, j in ipairs(TA.pending) do if (j.place or j.need) > 0 and j.untilT > os.clock() then job = j; break end end
    if job then
        job.place = (job.place or job.need) - 1          -- (lua373) placement has its own count; the batch's reserve only uses need
        if job.need > job.place then job.need = job.need - 1 end
        local ang = math.random() * 6.283
        safe("split move", function() c:K2_TeleportTo({ X = job.loc.X + math.cos(ang) * 150, Y = job.loc.Y + math.sin(ang) * 150, Z = job.loc.Z + 40 }, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }) end)
    end
    resetLook(c)
    lastTier[a] = 1; applyTier(c, 1); rlSawTier(1)
    rlWaveBodies = rlWaveBodies or {}; rlWaveBodies[#rlWaveBodies + 1] = c
    rlWaveSet = rlWaveSet or {}; rlWaveSet[a] = true
    if job and rlAggro then pcall(rlAggro, c) end      -- (lua373) sent at Eve at once
    log("TIER split child placed: " .. className(c) .. (job and "" or " (no pending split - left on the spawn point)"))
end
local function taProbeTags(c)
    if TA.probed or not (RL_FLAGS and RL_FLAGS.diag) then return end   -- (lua254) diagnostics only (see dumpOnce)
    TA.probed = true
    safe("tag probe", function()
        local out, cl, depth = {}, c:GetClass(), 0
        while cl and depth < 6 do
            try(function() cl:ForEachProperty(function(pr)
                local n = pr:GetFName():ToString()
                if n:find("Tag") or n:find("Zone") or n:find("Spawn") then
                    local v = try(function() local x = c[n]; return type(x) == "userdata" and (try(function() return x:ToString() end) or "obj") or tostring(x) end)
                    out[#out + 1] = n .. "=" .. tostring(v)
                end
            end) end)
            cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
        end
        log("TAG PROBE " .. className(c) .. ": " .. table.concat(out, ", "))
    end)
end
-- (lua346) PACK FRENZY: a Swarmer down -> the other living Swarmers within 20 m run 35% faster for 6 s
function TA.frenzy(dead)
    if RL_FLAGS and RL_FLAGS.nofrenzy then return end
    local l0 = try(function() return dead:K2_GetActorLocation() end); if not l0 then return end
    local now = os.clock()
    if now - (TA.frenzyAt or -100) < 1.0 then return end
    TA.frenzyAt = now
    local n, g = 0, TA.gen
    for a2, o in pairs(rlRegistry or {}) do
        if lastTier[a2] == 1 and o ~= dead and valid(o) and not rlBodyDead(o) then
            local l = try(function() return o:K2_GetActorLocation() end)
            if l and taDist(l, l0) < 20 then
                n = n + 1
                safe("frenzy speed", function() rlSetMobSpeed(o, TIERS[1].speed * 1.35 * (rlMobSpeedMul or 1.0), false) end)
                TA.frenzyUntil = TA.frenzyUntil or {}; TA.frenzyUntil[a2] = now + 6
                ExecuteWithDelay(6100, function() ExecuteInGameThread(function()
                    if g ~= TA.gen or not valid(o) or rlBodyDead(o) then return end
                    if (TA.frenzyUntil[a2] or 0) > os.clock() then return end          -- a newer frenzy owns it
                    if lastTier[a2] == 1 then safe("frenzy end", function() rlSetMobSpeed(o, TIERS[1].speed * (rlMobSpeedMul or 1.0), false) end) end
                end) end)
            end
        end
    end
    if n > 0 then
        rlFrenzyN = (rlFrenzyN or 0) + 1
        if rlFrenzyN <= 5 or rlFrenzyN % 10 == 0 then log(string.format("SWARM FRENZY #%d: a Swarmer fell -> %d Swarmers nearby 35%% faster for 6 s", rlFrenzyN, n)) end
    end
end
local function taTick()
    local here = taEve(); if not here then return end
    local now = os.clock()
    for a, c in pairs(rlRegistry or {}) do
        local t = lastTier[a]
        if t and t >= 1 and t <= 5 and valid(c) then
            local dead = rlBodyDead(c)
            if t == 1 then
                if dead then if TA.aliveSeen[a] then pcall(TA.frenzy, c) end; TA.aliveSeen[a] = nil else TA.aliveSeen[a] = true end
            elseif dead then
                if t == 4 and TA.aliveSeen[a] then TA.aliveSeen[a] = nil
                    -- (lua312, Schizo 17:03 "way too many enemies ... only a low chance of splitting"): D3 run, 8 splits in waves 14-18
                    if math.random() < (RL_SPLIT_CHANCE or 0.2) then safe("tier split", function() taSplit(c) end)
                    else log("TIER split: " .. className(c) .. " died without splitting (chance " .. tostring(RL_SPLIT_CHANCE) .. ")") end
                end
                TA.aliveSeen[a] = nil
            else
                TA.aliveSeen[a] = true
                taProbeTags(c)
                local nx = TA.next[a]
                if not nx then TA.next[a] = now + 1.5 + math.random() * 2.5
                elseif now >= nx then
                    local loc = c:K2_GetActorLocation()
                    local dist = taDist(loc, here)
                    if t == 2 then
                        if dist > RL_BLINK_MIN_M and dist < RL_BLINK_MAX_M then        -- (lua487) G08 fix 1: from 10 m out (was 5 m); polish: named constants
                            local step = math.min(dist - 2.5, 9) * 100
                            local dx, dy = (here.X - loc.X) / (dist * 100), (here.Y - loc.Y) / (dist * 100)
                            -- (lua284, run 1 10-24 07:11:47: the game froze in wave 19 right after this blink's effect - every freeze so
                            -- far ended on a freshly spawned effect) the Rusher blink no longer spawns an effect, only the dash
                            -- (lua487) G08 fix 1: the blink goes through rlWarpToEve. It does not move a body that fights or runs a skill.
                            -- It plays the capped warp shimmer and sound (debugflag nowarpfx turns them off). Next try 8-12 s after a move, 2 s after a refusal.
                            local ok, why = rlWarpToEve(c, { X = loc.X + dx * step, Y = loc.Y + dy * step, Z = loc.Z + 20 }, math.deg(math.atan(dy, dx)), "tier blink")
                            if ok then rlBlinkMoved = rlBlinkMoved + 1 else rlBlinkRefused[why] = (rlBlinkRefused[why] or 0) + 1 end
                            TA.next[a] = now + (ok and (RL_BLINK_GAP_MIN_S + math.random() * (RL_BLINK_GAP_MAX_S - RL_BLINK_GAP_MIN_S)) or RL_BLINK_RETRY_S)   -- (lua487) polish: named constants
                        else TA.next[a] = now + 1 end
                    elseif t == 3 then
                        if dist < 7 and rlStillFor(c) < 10 then      -- (lua313) a stuck body doesn't stomp
                            if hz and hz.fxAt then hz.fxAt(nil, { X = loc.X, Y = loc.Y, Z = loc.Z - 60 }, 0.6) end
                            if hz and hz.shakeCam then hz.shakeCam(0.22) end
                            taSfx("tier_stomp")
                            if dist < 3.5 then runZoneEvent(2, "RL_HZ_E_Hurt05") end
                            TA.next[a] = now + 6 + math.random() * 3
                        else TA.next[a] = now + 1 end
                    elseif t == 5 then
                        if dist < 12 and rlStillFor(c) < 10 then     -- (lua313) a stuck body doesn't quake
                            TA.next[a] = now + 9 + math.random() * 3
                            if hz and hz.warnFx then hz.warnFx(loc, 2.4, 1300) end
                            taSfx("tier_warn")
                            local g = TA.gen
                            ExecuteWithDelay(1200, function() ExecuteInGameThread(function() safe("tier quake", function()
                                if g ~= TA.gen or not rlRunActive or rlRunOver or not valid(c) or rlBodyDead(c) then return end
                                local l2 = c:K2_GetActorLocation()
                                if hz and hz.fxAt then hz.fxAt(nil, { X = l2.X, Y = l2.Y, Z = l2.Z - 60 }, 1.7) end
                                if hz and hz.shakeCam then hz.shakeCam(0.55) end
                                taSfx("tier_quake")
                                local e = taEve()
                                if e and taDist(l2, e) < 5 then runZoneEvent(2, "RL_HZ_E_Hurt10") end
                            end) end) end)
                        else TA.next[a] = now + 1 end
                    else TA.next[a] = now + 5 end           -- tier 4: its ability is the split on death
                end
            end
        end
    end
end
function rlTierAbilitiesStart()
    TA.gen = TA.gen + 1
    local g = TA.gen
    TA.next, TA.aliveSeen, TA.childSeen, TA.pending = {}, {}, {}, {}
    local function tick()
        if g ~= TA.gen then return end
        ExecuteInGameThread(function()
            if g ~= TA.gen or not rlRunActive or rlRunOver then return end
            if not (rlLoopsHold and rlLoopsHold()) and wave >= 1 then safe("tier abilities", taTick) end   -- (lua280 B4-a) incl. the 1.5 s after a pause
            ExecuteWithDelay(400, tick)
        end)
    end
    ExecuteWithDelay(400, tick)
    log("tier abilities on")
end
function rlTierAbilitiesStop() TA.gen = TA.gen + 1 end

-- (v26) Revenant behaviour: every 5-8 s each one vanishes in a burst and reappears ~2.6 m behind Eve, facing her
rlBlinkers = {}
local blinkLoop = false
-- (v27) death test for blink targets: never move a body that is dying (that left a corpse standing and stalled wave 19)
local deathProbed = false
function rlIsDeadish(c)
    if not valid(c) then return true end
    if rlIsDeadNow(c) or (rlIsDowned and rlIsDowned(c)) then return true end
    if rlHid(c) == true then return true end
    -- (no death flag on SBCharacter - the probe found none) a dying body loses its AI controller and is no longer
    -- part of the current wave
    if not valid(try(function() return c.Controller end)) then return true end
    if rlWaveSet and not rlWaveSet[c:GetAddress()] then return true end
    return false
end
function rlAddBlinker(c)
    if className(c):find("^CH_M_NA_14_") then return end          -- floor tentacles don't blink
    if DEBUG and not deathProbed then
        deathProbed = true
        safe("death probe", function()
            local names, cl = {}, c:GetClass()
            local depth = 0
            while cl and depth < 8 and try(function() return cl:IsValid() end) do
                local cn = cl:GetFName():ToString()
                pcall(function() cl:ForEachFunction(function(f) local n = f:GetFName():ToString()
                    if n:find("Dead") or n:find("Die") or n:find("Death") or n:find("Alive") or n:find("Hp") or n:find("HP") then names[#names + 1] = cn .. "." .. n end end) end)
                pcall(function() cl:ForEachProperty(function(pr) local n = pr:GetFName():ToString()
                    if n:find("Dead") or n:find("Die") or n:find("Death") or n:find("Alive") or n:find("Hp") or n:find("HP") then names[#names + 1] = cn .. ".p:" .. n end end) end)
                cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
            end
            log("DEATH PROBE: " .. table.concat(names, ", "):sub(1, 3000))
        end)
    end
    rlBlinkers[c:GetAddress()] = { c = c, nxt = os.clock() + 3 + math.random() * 4 }
    if blinkLoop then return end
    blinkLoop = true
    local function tick()
        ExecuteInGameThread(function()
            if not rlRunActive or rlRunOver then blinkLoop = false; rlBlinkers = {}; return end       -- (lua280 B4-a) run over / map load: the loop ends
            if rlLoopsHold and rlLoopsHold() then ExecuteWithDelay(400, tick); return end              -- (lua280 B4-a) paused / just unpaused
            safe("revenant blink", function()
                local pawn = getPawn()
                local now = os.clock()
                local n = 0
                for a, b in pairs(rlBlinkers) do
                    n = n + 1
                    if rlRunOver or rlVictory or rlIsDeadish(b.c) then rlBlinkers[a] = nil
                    elseif pawn and now >= b.nxt then
                        b.nxt = now + 5 + math.random() * 3
                        if not rlIsDeadish(b.c) then
                            local e = pawn:K2_GetActorLocation(); local f = pawn:GetActorForwardVector()
                            local from = b.c:K2_GetActorLocation()
                            local side = (math.random() - 0.5) * 140
                            local to = { X = e.X - f.X * 260 - f.Y * side, Y = e.Y - f.Y * 260 + f.X * side, Z = from.Z }
                            local moved = rlMoveActor(b.c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "blinker")
                            if moved and hz and hz.blinkFx then hz.blinkFx(from); hz.blinkFx(to) end
                            rlBlinkCount = (rlBlinkCount or 0) + (moved and 1 or 0)
                            if rlBlinkCount <= 3 or rlBlinkCount % 10 == 0 then log("REVENANT BLINK #" .. rlBlinkCount .. " " .. className(b.c)) end
                        end
                    end
                end
                if n == 0 then blinkLoop = false end
            end)
            if blinkLoop then ExecuteWithDelay(400, tick) end
        end)
    end
    ExecuteWithDelay(400, tick)
end

-- (lua175, user 15:42 "enemies should spawn in already aware of your location") a just-spawned enemy stood idle until
-- it noticed Eve (the "Ambush" takedown prompt). The engine's own AI stimuli are reported for it: a tiny damage
-- event from Eve and a noise at Eve's position, which wake standard UE4 perception. Logged once whether the calls work.
local aggroLogged = false
-- (lua273, overnight batch 1: aggro bursts still came 4 per frame from paths other than rlAggroSoon - watchdog adoption,
-- held batches): every caller now goes through a queue, at most one enemy per 120 ms
function rlAggro(m)
    local now = os.clock()
    rlAggroSlot = math.max(now, (rlAggroSlot or 0) + 0.12)
    local delay = rlAggroSlot - now
    if delay < 0.01 and not (rlLoopsHold and rlLoopsHold()) then return rlAggroNow(m) end
    local lc, tries = rlLoadCount or 0, 0
    -- (lua280 G2) while paused / just unpaused the push is RE-SCHEDULED (every 500 ms, up to 20x), never dropped: an arrival that
    -- lands right before a pause still gets its aggro once the game runs again
    local function fire()
        if (rlLoadCount or 0) ~= lc or not rlRunActive or rlRunOver then return end
        if rlLoopsHold and rlLoopsHold() then
            tries = tries + 1
            if tries <= 20 then ExecuteWithDelay(500, function() ExecuteInGameThread(fire) end) end
            return
        end
        pcall(rlAggroNow, m)
    end
    ExecuteWithDelay(math.max(1, math.floor(delay * 1000)), function() ExecuteInGameThread(fire) end)
end
-- (lua285, Schizo 10-24 "if an enemy needs to be teleported to Eve, make sure it arrives with a strong shimmering style
-- teleportation visual effect"): WARP. Every bring next to Eve (track / limbo / stuck / boss-gate brings) hides the body,
-- moves it, plays the arrival shimmer (hazards H.warpFx: capped, never force-loaded) and shows the body 0.32 s later,
-- inside the shimmer. Bodies retired in between stay hidden. Without the effect (capped / not loaded) the reveal is quick.
RL_WARP_REVEAL_MS = 320
-- (lua289, Schizo 10-25 02:08 "downed state enemies don't need to be dragged towards Eve unless they are stuck that way for too
-- long"): a body in InteractionState 1 (downed / executable) is only ever warped to Eve after RL_DOWNED_BRING_S in that state
RL_DOWNED_BRING_S = 45
-- (lua296, Schizo D4 scout 03:18 "some enemies were stuck at spawn and not teleport toward me"): InteractionState 1 is also
-- a fresh, never-engaged arrival standing at the spawn point (D4: 30-34 m away), not only a body Eve knocked down. DOWNED =
-- state 1 AND the enemy fought Eve at some point AND it lies within RL_DOWNED_NEAR_M of her; anything else keeps the old
-- limbo timing (first bring at 15 s when more than 8 m away, 20 s otherwise)
RL_DOWNED_NEAR_M = 15
-- (lua313) seconds since this body last moved more than RL_STILL_CM; sampled wherever it is called (limbo / still watch 3 s,
-- boss gate 0.5 s, tier abilities 1 s). A body seen for the first time counts as having just moved.
RL_STILL_CM = 150
rlStillPos = rlStillPos or {}
function rlStillFor(c)
    local a = try(function() return c:GetAddress() end)
    local l = try(function() return c:K2_GetActorLocation() end)
    if not (a and l) then return 0 end
    local now, s = os.clock(), rlStillPos[a]
    if not s or (l.X - s.X) ^ 2 + (l.Y - s.Y) ^ 2 + (l.Z - s.Z) ^ 2 > RL_STILL_CM * RL_STILL_CM or (rlStillLoad or -1) ~= (rlLoadCount or 0) then
        if (rlStillLoad or -1) ~= (rlLoadCount or 0) then rlStillPos = {}; rlStillLoad = rlLoadCount or 0 end
        rlStillPos[a] = { X = l.X, Y = l.Y, Z = l.Z, t = now }
        return 0
    end
    return now - s.t
end
function rlIsDowned(c, dEve)
    if try(function() return c.InteractionState end) ~= 1 then return false end
    local okR, rec = pcall(function() return rlEBRec and rlEB and rlEBRec(c) end)
    local upSeen = not AUTOTEST and rlUpSeen and rlUpSeen[try(function() return c:GetAddress() end) or 0]   -- (lua479)
    if not ((okR and rec and rec.aware) or upSeen) then return false end
    if not AUTOTEST then return true end      -- (lua385) players: downed wherever it lies (was: only within RL_DOWNED_NEAR_M of Eve)
    if dEve == nil then
        local p = getPawn and getPawn(); local e = p and try(function() return p:K2_GetActorLocation() end)
        local l = try(function() return c:K2_GetActorLocation() end)
        dEve = (e and l) and dist3d(e, l) or nil
    end
    return dEve ~= nil and dEve <= RL_DOWNED_NEAR_M
end
function rlDownedTooShort(c)
    if not rlIsDowned(c) then return false end
    local a = try(function() return c:GetAddress() end)
    local t = a and rlLimboSince and rlLimboSince[a]
    return not t or os.clock() - t < RL_DOWNED_BRING_S
end
function rlWarpToEve(c, to, yaw, tag)
    -- (lua487) G08 fixes 1-2, G10 fix 2: the one mover gate. Gives true, or false and the reason: dead, boss, skill, battle,
    -- downed, busy or move. A refusal is logged once per body, reason and 10 s (busy only as a crumb).
    local function no(why)
        if why == "busy" then rlCrumb("warp busy " .. tostring(tag)); return false, why end
        if rlWarpRefusedLoad ~= rlLoadCount then rlWarpRefusedAt, rlWarpRefusedLoad = {}, rlLoadCount end
        local k = tostring(c and try(function() return c:GetAddress() end)) .. " " .. why
        local now = os.clock()
        if now - (rlWarpRefusedAt[k] or -100) >= 10 then
            rlWarpRefusedAt[k] = now
            log("WARP REFUSED " .. tostring(tag) .. " " .. (c and try(function() return className(c) end) or "?") .. ": " .. why)
        end
        return false, why
    end
    if not (c and valid(c)) or rlIsDeadNow(c) then return no("dead") end
    -- Rescue must leave an enemy's active combat and attacks alone.
    if bossDef(c) then return no("boss") end
    if try(function() return c:IsRunningSkill() end) == true then return no("skill") end
    if try(function() return c:IsBattle() end) == true and tag ~= "verified inactive rescue" then return no("battle") end
    -- (lua385, Schizo 10-31 15:00 "downed enemies were being sucked towards Eve") a downed enemy is left where it fell
    if not AUTOTEST and not (RL_FLAGS and RL_FLAGS.bringdowned) and rlIsDowned and rlIsDowned(c) then return no("downed") end
    local fxOn = hz and hz.warpFx and not (RL_BENCH and RL_BENCH.noarrivalfx) and not (RL_FLAGS and RL_FLAGS.nowarpfx)
    -- (lua487) Settled 8: a busy shimmer slot refuses before the move. An effect that is not loaded does not: the warp goes without it.
    if fxOn and hz.warpBusy and hz.warpBusy() then return no("busy") end
    rlCrumb("warp " .. tostring(tag) .. " " .. className(c))
    local from = try(function() return c:K2_GetActorLocation() end)   -- (lua389) for the departure shimmer
    local ok = rlMoveActor(c, to, yaw, tag)
    if not ok then return no("move") end
    pcall(function() c:SetActorHiddenInGame(true) end)
    local fx = false
    if fxOn then
        local okf, r = pcall(hz.warpFx, to, from); fx = okf and r == true
    end
    rlWarpN = (rlWarpN or 0) + 1
    if not fx then rlWarpNoFx = (rlWarpNoFx or 0) + 1 end
    local load, generation = rlLoadCount, rlLoopStartGen
    ExecuteWithDelay(fx and RL_WARP_REVEAL_MS or 60, function() ExecuteInGameThread(function()
        if load ~= rlLoadCount or generation ~= rlLoopStartGen or not valid(c) or rlIsDeadNow(c) then return end
        local a = try(function() return c:GetAddress() end)
        if a and rlRetired and rlRetired[a] then return end
        pcall(function() c:SetActorHiddenInGame(false) end)
    end) end)
    return true
end
-- (lua487) the WARP REFUSED throttle (per map load) and the Rusher blink counts of the current wave
rlWarpRefusedAt, rlWarpRefusedLoad = {}, -1
rlBlinkMoved, rlBlinkRefused = 0, {}
-- (lua487) Settled 11: crumbs rotate too fast to cover a run. One UE4SS.log line per wave, written at the next wave's count.
function rlBlinkReport(w)
    local r, parts = 0, {}
    for why, n in pairs(rlBlinkRefused) do r = r + n; parts[#parts + 1] = why .. "=" .. n end
    if rlBlinkMoved > 0 or r > 0 then
        table.sort(parts)
        log(string.format("TIER BLINK wave %d: %d moved, %d refused%s", w, rlBlinkMoved, r, r > 0 and (" (" .. table.concat(parts, " ") .. ")") or ""))
    end
    rlBlinkMoved, rlBlinkRefused = 0, {}
end

-- (lua284, Schizo 10-24 06:56 "all enemies must immediately start tracking Eve upon entry by any means necessary"): INSIST.
-- Every counted enemy is checked every 0.5 s from the moment it is revealed (0.6 s after the count) for 8 s: until it is in
-- battle (InteractionState 0, IsBattle) with an AI controller it gets a controller if it has none and the full aggro push
-- each check; still not fighting 3 s after its reveal -> moved next to Eve (once) and pushed again. Bosses are never moved
-- (their own nudge handles them). Burrowing enemies (RL_BURROWERS by class, filled from the EBEHAV logs) are left alone
-- for 6 s so they can surface on their own. Logged as TRACK lines (only when an enemy needed help).
-- (lua339) LIMBO BRAIN: restart an unaware body's behaviour tree; LIMBO BRAIN result lines say whether it came back active
rlBrainAt, rlBrainN, rlBrainOk, rlBrainFail, rlBrainWin, rlBrainLose = {}, 0, 0, 0, 0, 0
function rlLimboBrain(c, a, cn, w, wn)
    local how = "?"
    local ok, why = pcall(function()
        local ctl = try(function() return c.Controller end)
        if not valid(ctl) then pcall(function() c:SpawnDefaultController() end); ctl = try(function() return c.Controller end) end
        if not valid(ctl) then error("no controller") end
        local errs = {}
        local bc = try(function() return ctl.BrainComponent end)
        if valid(bc) then
            rlCrumb("limbo brain restart " .. cn)
            local okR, eR = pcall(function() bc:RestartLogic() end)
            if okR then how = "BrainComponent:RestartLogic"; return end
            errs[#errs + 1] = "RestartLogic: " .. tostring(eR)
        else errs[#errs + 1] = "no BrainComponent (" .. tostring(bc) .. ")" end
        local btc = StaticFindObject("/Script/AIModule.BehaviorTreeComponent")
        local bt = valid(btc) and try(function() return ctl:GetComponentByClass(btc) end)
        if valid(bt) then
            rlCrumb("limbo bt restart " .. cn)
            local okT, eT = pcall(function() bt:RestartTree() end)
            if okT then how = "BehaviorTreeComponent:RestartTree"; return end
            errs[#errs + 1] = "RestartTree: " .. tostring(eT)
        else errs[#errs + 1] = "no BehaviorTreeComponent on " .. tostring(try(function() return ctl:GetFullName() end)) end
        error(table.concat(errs, " | "))
    end)
    if not ok then how = tostring(why) end
    rlBrainN = rlBrainN + 1
    if ok then rlBrainOk = rlBrainOk + 1; rlBrainAt[a] = os.clock() else rlBrainFail = rlBrainFail + 1 end
    if rlBrainN <= 40 or not ok and rlBrainFail <= 5 then
        log(string.format("LIMBO BRAIN w%d %s: wake %d -> %s (is=%s bat=%s) | run: %d restarts, %d failed", w or -1, cn, wn + 1, ok and how or ("FAILED: " .. how),
            tostring(try(function() return c.InteractionState end)), tostring(try(function() return c:IsBattle() end)), rlBrainOk, rlBrainFail))
    end
end
-- (lua341) AIPROBE: names of functions on the stuck enemy's controller / character classes (and their parents) that look
-- like awareness switches. Read-only: nothing is called.
function rlAiProbe(c)
    local pat = { "aware", "alert", "detect", "target", "battle", "percep", "sense", "notice", "aggro", "combat", "hostile", "sight", "meta", "think", "ai", "brain", "stealth", "ambush", "wake", "sleep", "idle", "spawn" }
    local function scan(obj, tag)
        local cl = try(function() return obj:GetClass() end)
        local depth = 0
        while cl and valid(cl) and depth < 8 do
            local cname = try(function() return cl:GetFName():ToString() end) or "?"
            if cname == "Actor" or cname == "Object" or cname == "Pawn" or cname == "Controller" then break end
            local hits = {}
            pcall(function() cl:ForEachFunction(function(f)
                local n = try(function() return f:GetFName():ToString() end) or ""
                local ln = n:lower()
                for _, p in ipairs(pat) do if ln:find(p, 1, true) then hits[#hits + 1] = n; break end end
            end) end)
            log(string.format("AIPROBE %s class %s: %d matching functions: %s", tag, cname, #hits, table.concat(hits, ", "):sub(1, 1800)))
            cl = try(function() return cl:GetSuperStruct() end)
            depth = depth + 1
        end
    end
    scan(c, "character")
    local ctl = try(function() return c.Controller end)
    if valid(ctl) then scan(ctl, "controller") end
end
-- (lua342) MetaAI stance / tired flag of a body, and of the fighting enemies for comparison
function rlStanceStr(c)
    local st = try(function() return c:GetMetaAIBehaviorStance() end)
    local ti = try(function() return c:IsMetaAITiredState() end)
    local nd = try(function() local n = c:GetArriveMetaAIBehaviorNode(); return n and (type(n) == "userdata" and (try(function() return n:ToString() end) or tostring(n)) or tostring(n)) end)
    return string.format("stance=%s tired=%s node=%s", tostring(st), tostring(ti), tostring(nd))
end
-- (lua348) AIPROBE3 / STEALTHCMP (read only)
rlP3Getters = rlP3Getters or nil
function rlAiProbe3(c, fighter)
    local pats = { "interaction", "condition", "stealth", "alert", "notice", "combat", "battle", "detect", "aware", "aggro", "actorstate" }
    local function hit(n) local l = n:lower(); for _, p in ipairs(pats) do if l:find(p, 1, true) then return true end end; return false end
    for _, path in ipairs({ "/Script/SB.ESBActorCondition", "/Script/SB.ESBActorState", "/Script/SB.ESBInteractionState", "/Script/SB.ESBCharacterInteractionState", "/Script/SB.ESBActorStateType" }) do
        local e = StaticFindObject(path)
        if valid(e) then
            local all = {}
            pcall(function() e:ForEachName(function(n, v) all[#all + 1] = n:ToString() .. "=" .. tostring(v) end) end)
            log("AIPROBE3 enum " .. path .. ": " .. table.concat(all, ", "):sub(1, 1800))
        else log("AIPROBE3 enum " .. path .. ": not found") end
    end
    local getters = {}
    local function scan(obj, tag)
        local cl = try(function() return obj:GetClass() end); local depth = 0
        while cl and valid(cl) and depth < 8 do
            local cname = try(function() return cl:GetFName():ToString() end) or "?"
            if cname == "Actor" or cname == "Object" or cname == "Pawn" or cname == "Controller" then break end
            local fn, pr = {}, {}
            pcall(function() cl:ForEachFunction(function(f)
                local n = try(function() return f:GetFName():ToString() end) or ""
                if hit(n) then
                    local np = try(function() return f:GetNumParms() end)
                    if np == nil then np = try(function() return f.NumParms end) end
                    fn[#fn + 1] = n .. "(" .. tostring(np) .. ")"
                    if tag == "character" and np == 1 and (n:find("^Is") or n:find("^Get") or n:find("^Has")) then getters[#getters + 1] = n end
                end
            end) end)
            pcall(function() cl:ForEachProperty(function(p)
                local n = try(function() return p:GetFName():ToString() end) or ""
                local l = n:lower()
                if l:find("condition", 1, true) or l:find("stealth", 1, true) or l:find("actorstate", 1, true) or n == "InteractionState" then
                    local v = try(function() local x = obj[n]; return (type(x) == "userdata") and "obj" or tostring(x) end)
                    pr[#pr + 1] = n .. "=" .. tostring(v)
                    if n == "InteractionState" then
                        local en = try(function() return p:GetEnum() end)
                        if en and valid(en) then
                            local all = {}
                            pcall(function() en:ForEachName(function(nn, vv) all[#all + 1] = nn:ToString() .. "=" .. tostring(vv) end) end)
                            log("AIPROBE3 InteractionState enum " .. (try(function() return en:GetFullName() end) or "?") .. ": " .. table.concat(all, ", "):sub(1, 1500))
                        else log("AIPROBE3 InteractionState: no enum on the property (" .. (try(function() return p:GetClass():GetFName():ToString() end) or "?") .. ")") end
                    end
                end
            end) end)
            log(string.format("AIPROBE3 %s %s: functions %s | properties %s", tag, cname, table.concat(fn, ", "):sub(1, 1500), table.concat(pr, ", "):sub(1, 800)))
            cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
        end
    end
    scan(c, "character")
    local ctl = try(function() return c.Controller end)
    if valid(ctl) then scan(ctl, "controller") end
    rlP3Getters = getters
    log("AIPROBE3 no-argument getters to compare: " .. (#getters > 0 and table.concat(getters, ", ") or "none"))
end
-- (lua349) AIPROBE4: the stuck body's components and their state / condition / stealth functions (names only)
function rlAiProbe4(c)
    local acc = StaticFindObject("/Script/Engine.ActorComponent")
    if not valid(acc) then log("AIPROBE4: ActorComponent class not found"); return end
    local arr = try(function() return c:K2_GetComponentsByClass(acc) end)
    if not arr then log("AIPROBE4: no component list"); return end
    local pats = { "state", "condition", "stealth", "interaction", "alert", "detect", "aware", "battle", "combat", "perception", "target", "aggro" }
    local n = 0
    pcall(function() arr:ForEach(function(i, el)
        local comp = el:get(); if not valid(comp) then return end
        n = n + 1
        local cl = try(function() return comp:GetClass() end)
        local cname = cl and (try(function() return cl:GetFName():ToString() end) or "?") or "?"
        local fns, depth = {}, 0
        while cl and valid(cl) and depth < 4 do
            local nm = try(function() return cl:GetFName():ToString() end) or "?"
            if nm == "ActorComponent" or nm == "SceneComponent" or nm == "PrimitiveComponent" or nm == "Object" then break end
            pcall(function() cl:ForEachFunction(function(f)
                local fnm = try(function() return f:GetFName():ToString() end) or ""
                local l = fnm:lower()
                for _, q in ipairs(pats) do if l:find(q, 1, true) then fns[#fns + 1] = fnm; break end end
            end) end)
            cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
        end
        log(string.format("AIPROBE4 component %d %s: %d matching functions: %s", n, cname, #fns, table.concat(fns, ", "):sub(1, 1500)))
    end) end)
    log("AIPROBE4: " .. n .. " components listed")
end
function rlAiProbe5(c, tag)
    local pats = { "state", "condition", "battle", "stealth", "block", "combat", "alert", "aware", "detect", "target" }
    local function hit(n) local l = n:lower(); for _, q in ipairs(pats) do if l:find(q, 1, true) then return true end end; return false end
    local cl = try(function() return c:GetClass() end); local depth, seen, n = 0, {}, 0
    while cl and valid(cl) and depth < 8 do
        local cname = try(function() return cl:GetFName():ToString() end) or "?"
        if cname == "Actor" or cname == "Object" then break end
        pcall(function() cl:ForEachProperty(function(p)
            local pn = try(function() return p:GetFName():ToString() end) or ""
            local pc = try(function() return p:GetClass():GetFName():ToString() end) or ""
            if pc ~= "ObjectProperty" then return end
            local v = try(function() return c[pn] end)
            if not (v and valid(v)) then return end
            local vc = try(function() return v:GetClass() end)
            local vcn = vc and (try(function() return vc:GetFName():ToString() end) or "?") or "?"
            if not vcn:find("Component") or seen[vcn] then return end
            seen[vcn] = true; n = n + 1
            local fns, d2, k = {}, 0, vc
            while k and valid(k) and d2 < 4 do
                local kn = try(function() return k:GetFName():ToString() end) or "?"
                if kn == "ActorComponent" or kn == "SceneComponent" or kn == "PrimitiveComponent" or kn == "MeshComponent" or kn == "SkinnedMeshComponent" or kn == "SkeletalMeshComponent" then break end
                pcall(function() k:ForEachFunction(function(f)
                    local fnm = try(function() return f:GetFName():ToString() end) or ""
                    if hit(fnm) then fns[#fns + 1] = fnm .. "(" .. tostring(try(function() return f:GetNumParms() end) or try(function() return f.NumParms end)) .. ")" end
                end) end)
                k = try(function() return k:GetSuperStruct() end); d2 = d2 + 1
            end
            log(string.format("AIPROBE5 %s %s.%s = %s: %s", tag, cname, pn, vcn, table.concat(fns, ", "):sub(1, 1500)))
        end) end)
        cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
    end
    log("AIPROBE5 " .. tag .. ": " .. n .. " component properties")
end
-- (lua356) AIPROBE6: targeting / blackboard (read only)
function rlAiProbe6(c, w)
    local pats = { "target", "blackboard", "enemy", "aggro", "threat", "hostile", "lockon" }
    local function hit(n) local l = n:lower(); for _, q in ipairs(pats) do if l:find(q, 1, true) then return true end end; return false end
    local function val(obj, n)
        return try(function() local x = obj[n]
            if type(x) == "userdata" then
                local ok, fn = pcall(function() return x:GetFullName() end)
                if ok and fn then return "obj " .. tostring(fn):sub(1, 90) end
                local ok2, s = pcall(function() return x:ToString() end)
                if ok2 and s then return "'" .. tostring(s) .. "'" end
                return "userdata"
            end
            return tostring(x) end)
    end
    local function scan(obj, tag, stop)
        if not (obj and valid(obj)) then log("AIPROBE6 " .. tag .. ": none"); return end
        local cl = try(function() return obj:GetClass() end); local depth = 0
        while cl and valid(cl) and depth < 9 do
            local cname = try(function() return cl:GetFName():ToString() end) or "?"
            if stop[cname] then break end
            local fn, pr = {}, {}
            pcall(function() cl:ForEachFunction(function(f)
                local n = try(function() return f:GetFName():ToString() end) or ""
                if hit(n) then fn[#fn + 1] = n .. "(" .. tostring(try(function() return f:GetNumParms() end)) .. ")" end
            end) end)
            pcall(function() cl:ForEachProperty(function(p)
                local n = try(function() return p:GetFName():ToString() end) or ""
                if hit(n) then pr[#pr + 1] = n .. "=" .. tostring(val(obj, n)) end
            end) end)
            if #fn > 0 or #pr > 0 then log(string.format("AIPROBE6 %s %s: functions %s | properties %s", tag, cname, table.concat(fn, ", "):sub(1, 1200), table.concat(pr, ", "):sub(1, 1200))) end
            cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
        end
    end
    local stopA = { Actor = true, Object = true }
    local stopC = { ActorComponent = true, Object = true }
    scan(c, "stuck w" .. tostring(w), stopA)
    scan(try(function() return c.Controller end), "stuck-controller", stopA)
    local bt = try(function() return c.BrainComponent end)
    scan(bt, "stuck-BT", stopC)
    -- blackboard: on the BT component, the controller or the character
    local bb = nil
    for _, get in ipairs({ function() return bt.BlackboardComp end, function() return bt.Blackboard end, function() return c.Controller.Blackboard end,
                           function() return c.Controller.BlackboardComponent end, function() return c.Blackboard end, function() return c.BlackboardComponent end }) do
        local x = try(get); if x and valid(x) then bb = x; break end
    end
    if bb then
        scan(bb, "blackboard", stopC)
        local keys = {}
        pcall(function()
            local asset = bb.DefaultBlackboardAsset or bb.BlackboardAsset
            local arr = asset and asset.Keys
            if arr then arr:ForEach(function(i, e) local k = e:get(); keys[#keys + 1] = (try(function() return k.EntryName:ToString() end) or "?") .. ":" .. (try(function() return k.KeyType:GetClass():GetFName():ToString() end) or "?") end) end
        end)
        log("AIPROBE6 blackboard keys: " .. (#keys > 0 and table.concat(keys, ", "):sub(1, 1500) or "none read"))
    else log("AIPROBE6 blackboard: not found (BT / controller / character)") end
    scan(getPawn(), "eve", stopA)
    for _, o in ipairs(rlLiveMobsInArena() or {}) do
        if try(function() return o.InteractionState end) == 0 and try(function() return o:IsBattle() end) == true then scan(o, "fighting", stopA); break end
    end
end
-- (lua357) AIPROBE7: actor-state enum names + every in-memory UFUNCTION about actor states / battle mode / targeting (read only)
function rlAiProbe7()
    local t0 = os.clock()
    local e = StaticFindObject("/Script/SB.ESBActorState")
    if valid(e) then
        local all = {}
        pcall(function() e:ForEachName(function(n, v) if v >= 20 then all[#all + 1] = n:ToString() .. "=" .. tostring(v) end end) end)
        log("AIPROBE7 ESBActorState (>= 20): " .. table.concat(all, ", "):sub(1, 2400))
    end
    local pats = { "actorstate", "battlemode", "stealth", "targetedby", "blackboard", "battlestate", "addstate", "removestate" }
    local hits, n = {}, 0
    pcall(function()
        for _, f in ipairs(FindAllOf("Function") or {}) do
            n = n + 1
            local nm = try(function() return f:GetFName():ToString() end) or ""
            local l = nm:lower()
            for _, q in ipairs(pats) do
                if l:find(q, 1, true) then
                    local owner = try(function() return f:GetOuter():GetFName():ToString() end) or "?"
                    hits[#hits + 1] = owner .. "." .. nm .. "(" .. tostring(try(function() return f:GetNumParms() end)) .. ")"
                    break
                end
            end
        end
    end)
    table.sort(hits)
    log(string.format("AIPROBE7 %d of %d UFUNCTIONs match (%.0f ms): %s", #hits, n, (os.clock() - t0) * 1000, table.concat(hits, ", "):sub(1, 3500)))
end
function rlStealthStr(c)
    local out = {}
    for _, n in ipairs(rlP3Getters or {}) do
        local v = try(function() local x = c[n](c); return (type(x) == "userdata") and (try(function() return x:ToString() end) or "obj") or tostring(x) end)
        out[#out + 1] = n .. "=" .. tostring(v)
    end
    return table.concat(out, " ")
end
function rlStanceCompare(w)
    rlStanceCmpN = (rlStanceCmpN or 0) + 1
    if rlStanceCmpN > 12 then return end
    local fights = {}
    for _, c in ipairs(rlLiveMobsInArena() or {}) do
        local is = try(function() return c.InteractionState end)
        if is == 0 and #fights < 3 then fights[#fights + 1] = (className(c) or "?") .. " " .. rlStanceStr(c) end
    end
    log(string.format("STANCE w%d fighting (is=0): %s", w or -1, #fights > 0 and table.concat(fights, " ; ") or "none"))
end
function rlAiProbe2(c)
    local pat = { "metaai", "stance", "tired", "aware", "alert", "detect", "notice", "sense", "combatstate", "battlestate", "aggro", "wake", "sleep", "ambush" }
    local function scan(obj, tag)
        local cl = try(function() return obj:GetClass() end); local depth = 0
        while cl and valid(cl) and depth < 8 do
            local cname = try(function() return cl:GetFName():ToString() end) or "?"
            if cname == "Actor" or cname == "Object" or cname == "Pawn" or cname == "Controller" then break end
            local hits = {}
            pcall(function() cl:ForEachProperty(function(p)
                local n = try(function() return p:GetFName():ToString() end) or ""
                local ln = n:lower()
                for _, q in ipairs(pat) do if ln:find(q, 1, true) then
                    local v = try(function() local x = obj[n]; return (type(x) == "userdata") and "obj" or tostring(x) end)
                    hits[#hits + 1] = n .. "=" .. tostring(v); break end end
            end) end)
            log(string.format("AIPROBE2 %s class %s: %d matching properties: %s", tag, cname, #hits, table.concat(hits, ", "):sub(1, 1800)))
            cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
        end
    end
    scan(c, "character")
    local ctl = try(function() return c.Controller end)
    if valid(ctl) then scan(ctl, "controller") end
end
-- (lua343) an idle unaware body that must not hold the wave: never engaged and in limbo 4 s+, or force-activated 4 s+ ago and still not moving
RL_LIMBO_PASS_S = RL_LIMBO_PASS_S or 4
RL_DOWNED_PASS_S = 8                 -- (lua390)
RL_HOLD_LOOK_S, RL_HOLD_RELEASE_S = 20, 30   -- (lua390) was 30 / 45
RL_EARLY2_S = 20                     -- (lua390) early kick with 2 bodies left after this
rlForcedAt = rlForcedAt or {}
function rlLimboIdle(c)
    if RL_FLAGS and RL_FLAGS.limbohold then return false end
    local a = try(function() return c:GetAddress() end); if not a then return false end
    local now = os.clock()
    local ls = rlLimboSince and rlLimboSince[a]
    if ls and now - ls >= RL_LIMBO_PASS_S and (AUTOTEST or not rlIsDowned(c) or now - ls >= (RL_DOWNED_PASS_S or 8)) then return true end   -- (lua390) downed 8 s+ no longer holds   -- (lua362) the autotest never finishes downed bodies
    local fa = rlForcedAt[a]
    if fa and rlForcedGen ~= rlLoopStartGen then rlForcedAt = {}; rlForcedGen = rlLoopStartGen; fa = nil end
    if fa and now - fa >= RL_LIMBO_PASS_S and rlStillFor(c) >= RL_LIMBO_PASS_S and try(function() return c:IsBattle() end) ~= true then return true end
    return false
end
function rlNotIdle(list)
    local out, n = {}, 0
    for _, c in ipairs(list or {}) do
        -- Never declare a player's arena empty merely because a living enemy is idle.
        if rlIsDeadNow(c) or (AUTOTEST and rlLimboIdle(c)) then n = n + 1
        else out[#out + 1] = c end
    end
    return out, n
end
rlActN, rlActOk = 0, 0
function rlActivate(c, a, cn, w)
    if RL_FLAGS and RL_FLAGS.noforce then return end
    if rlForcedGen ~= rlLoopStartGen then rlForcedAt = {}; rlForcedGen = rlLoopStartGen end
    rlForcedN = (rlForcedGenN == rlLoopStartGen) and rlForcedN or {}; rlForcedGenN = rlLoopStartGen
    if (rlForcedN[a] or 0) >= 3 then return end
    rlForcedN[a] = (rlForcedN[a] or 0) + 1
    rlForcedAt[a] = os.clock()
    local pawn = getPawn()
    local l0 = try(function() return c:K2_GetActorLocation() end)
    pcall(function() c.InteractionState = 0 end)
    pcall(function() c:Event_ChangeBattleState(true) end)
    -- (lua351) the character's own behaviour tree starts over (it re-reads perception / battle state)
    local brain = "off"
    if RL_FLAGS and RL_FLAGS.brain then   -- (lua352) off by default
        brain = "none"
        local bc = try(function() return c.BrainComponent end)
        if bc and valid(bc) then
            if pcall(function() bc:RestartLogic() end) then brain = "RestartLogic"
            elseif pcall(function() bc:RestartTree() end) then brain = "RestartTree"
            else brain = "failed" end
        end
    end
    rlBrainHow = rlBrainHow or {}; rlBrainHow[a] = brain
    local ctl = try(function() return c.Controller end)
    if valid(ctl) and valid(pawn) then
        pcall(function() ctl:K2_SetFocus(pawn) end)
        pcall(function() StaticFindObject("/Script/AIModule.Default__AIBlueprintHelperLibrary"):SimpleMoveToActor(ctl, pawn) end)
    end
    rlActN = rlActN + 1
    local gen = rlLoopStartGen
    ExecuteWithDelay(3000, function() ExecuteInGameThread(function() safe("activate result", function()
        if gen ~= rlLoopStartGen or not valid(c) or rlHid(c) == true then return end
        local l1 = try(function() return c:K2_GetActorLocation() end)
        local moved = (l0 and l1) and dist3d(l0, l1) or -1
        local is = try(function() return c.InteractionState end)
        local bat = try(function() return c:IsBattle() end)
        local ok = (is == 0) and (moved >= 1.5 or bat == true)
        if ok then rlActOk = rlActOk + 1 end
        if rlActN <= 60 then
            log(string.format("ACTIVATE w%d %s (try " .. tostring(rlForcedN and rlForcedN[a] or 1) .. ", brain " .. tostring(rlBrainHow and rlBrainHow[a]) .. "): 3 s later is=%s bat=%s moved %.1f m -> %s | run: %d of %d active", w or -1, cn, tostring(is), tostring(bat), moved, ok and "ACTIVE" or "still idle", rlActOk, rlActN))
        end
    end) end) end)
end
function rlLimboBrainResult(c, a, cn, now)
    local t = now - rlBrainAt[a]; rlBrainAt[a] = nil
    local gone = cn == "" or rlHid(c) == true or (rlIsDeadNow and rlIsDeadNow(c))
    if gone then return end
    if t <= 6 then rlBrainWin = rlBrainWin + 1 else rlBrainLose = rlBrainLose + 1 end
    if rlBrainWin + rlBrainLose <= 40 then
        log(string.format("LIMBO BRAIN result %s: active again %.1f s after the restart | run: %d within 6 s, %d later", cn, t, rlBrainWin, rlBrainLose))
    end
end
RL_BURROWERS = RL_BURROWERS or {}
function rlInsistTrack(c, w)
    if not (c and valid(c)) then return end
    local cn = className(c) or "?"
    local boss = bossDef(c) ~= nil
    local t0, brought, pushes, gen = os.clock() + 0.6, false, 0, rlLoopStartGen
    local lastD, closing = nil, 0                -- (lua285) distance to Eve per check: is it coming at her?
    local function tick()
        if gen ~= rlLoopStartGen or not rlRunActive or rlRunOver or rlVictory then return end
        ExecuteInGameThread(function() safe("insist track", function()
            if not valid(c) or rlHid(c) == true or (rlIsDeadNow and rlIsDeadNow(c)) then return end
            if rlLoopsHold and rlLoopsHold() then ExecuteWithDelay(500, tick); return end
            local el = os.clock() - t0
            if RL_BURROWERS[cn] and el < 6 then ExecuteWithDelay(500, tick); return end
            local is = try(function() return c.InteractionState end)
            local bat = try(function() return c:IsBattle() end)
            local ctl = valid(try(function() return c.Controller end))
            -- (lua285, test 10-24: IsBattle alone is not "fighting" - enemies in battle stood still and others walking at Eve
            -- were brought anyway; Schizo: "no teleporting around") fighting = in battle AND close to Eve or coming at her
            local p = getPawn(); local e = p and try(function() return p:K2_GetActorLocation() end)
            local l = try(function() return c:K2_GetActorLocation() end)
            local dNow = (e and l) and dist3d(e, l) or nil
            if dNow and lastD then if dNow < lastD - 0.4 then closing = closing + 1 else closing = 0 end end
            lastD = dNow
            local near = dNow and dNow <= 7
            if is == 0 and ctl and (near or (bat == true and closing >= 1)) then
                if pushes > 1 or brought then log(string.format("TRACK w%d %s: fighting after %.1f s (%d pushes%s)", w or -1, cn, el, pushes, brought and ", brought to Eve" or "")) end
                return
            end
            if is ~= 0 and is ~= 1 then return end        -- downed / executable: the limbo rules own it
            if not ctl then pcall(function() c:SpawnDefaultController() end) end
            pushes = pushes + 1
            if rlAggroNow then pcall(rlAggroNow, c) end
            -- (lua285) only an enemy that is NOT coming at Eve 4 s after its reveal is warped (shimmer) next to her, once
            -- is=1 (seen in battle, standing, never attacking - burrowed / entrance state) is left to the limbo rules: a warp
            -- does not wake it (test 10-24: 6 such brings, none of them fought after)
            -- (lua328, active test 10-26 17:16 Omega "first enemy is not teleporting to my location ... it took a while": the arrival came
            -- in unaware (is=1), TRACK skipped it, the limbo rules only brought it 34 s later) Schizo 16:21: arrivals must track or be
            -- teleported to Eve - an unaware arrival (is=1) is brought at 4 s too, and keeps getting pushed
            if el >= 4 and not brought and not boss and (closing == 0 or (dNow and dNow > 12)) and (is == 0 or is == 1) then
                brought = true
                if e and l and dist3d(e, l) > 7 then
                    local d = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                    local to = { X = e.X + (l.X - e.X) / d * 400, Y = e.Y + (l.Y - e.Y) / d * 400, Z = e.Z + 50 }
                    -- (lua487) G10 fix 2: brought only when rlWarpToEve moved it (a refused bring is tried again on the next check)
                    brought = rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "track bring")
                    if brought then log(string.format("TRACK w%d %s: not fighting %.1f s after arrival (is=%s battle=%s ctl=%s) -> brought next to Eve", w or -1, cn, el, tostring(is), tostring(bat), tostring(ctl))) end
                end
            end
            if el < 8 then ExecuteWithDelay(500, tick)
            else log(string.format("TRACK w%d %s: still not fighting after 8 s (%d pushes) - the limbo rules take over", w or -1, cn, pushes)) end
        end) end)
    end
    ExecuteWithDelay(600, tick)
end
function rlAggroNow(m)
    if not RL_AGGRO or not (valid(m) and rlRunActive and not rlRunOver) then return end
    local pawn = getPawn(); if not valid(pawn) then return end
    if rlIsDeadNow(m) or (rlIsDowned and rlIsDowned(m)) then return end
    if rlMobHook then rlMobHook(m) end
    if rlD2PlaceArrival then rlD2PlaceArrival(m) end
    local w = try(function() return pawn:GetWorld() end) or pawn
    local e, l = pawn:K2_GetActorLocation(), m:K2_GetActorLocation()
    if not m:IsValid() then return end
    rlCrumb("aggro stimuli " .. className(m))
    local okD = pcall(function()
        local D = StaticFindObject("/Script/AIModule.Default__AISense_Damage")
        D:ReportDamageEvent(w, m, pawn, 0.01, e, l)
    end)
    local okN = pcall(function()
        local H = StaticFindObject("/Script/AIModule.Default__AISense_Hearing")
        H:ReportNoiseEvent(w, e, 1.0, pawn, 0.0, FName("None"))
    end)
    if not aggroLogged then aggroLogged = true; log(string.format("AGGRO: damage stimulus %s, noise stimulus %s", okD and "sent" or "FAILED", okN and "sent" or "FAILED")) end
    -- (lua178, playtest 16:45 "some enemies are still spawning in not aware of Eve, standing still, walking aimlessly"):
    -- the perception stimuli alone don't do it. If the enemy is not in battle yet: put it into battle state (the game's
    -- own Event_ChangeBattleState), point its AI at Eve (focus) and send it towards her. Checked again 4 s later.
    local function push(tag)
        if not (valid(m) and valid(pawn) and m:IsValid() and pawn:IsValid()) then return end
        rlCrumb("aggro push " .. tag .. " " .. className(m))
        local inBattle = try(function() return m:IsBattle() end)
        if inBattle == true then
            -- (lua253, user 10-19 17:31 "many enemies still don't immediately track Eve upon spawning"): in battle
            -- already, but make sure its AI is looking at Eve
            -- (lua278 P5 / Grok E, active test 2 "idle in the centre with IsBattle true"): in battle but more than 8 m from
            -- Eve also gets a move (it already runs on the aggro queue, one enemy per 120 ms)
            local ctrl = try(function() return m:GetController() end)
            if ctrl and valid(ctrl) then
                pcall(function() ctrl:K2_SetFocus(pawn) end)
                local d = try(function() return dist3d(m:K2_GetActorLocation(), pawn:K2_GetActorLocation()) end) or 0
                if d > 8 then
                    rlCrumb("aggro move (in battle) " .. className(m))
                    local okM = pcall(function() StaticFindObject("/Script/AIModule.Default__AIBlueprintHelperLibrary"):SimpleMoveToActor(ctrl, pawn) end)
                    rlAggroBattleMoves = (rlAggroBattleMoves or 0) + 1
                    if rlAggroBattleMoves <= 6 then log(string.format("AGGRO %s: %s in battle but %.0f m away -> move %s", tag, className(m), d, okM and "sent" or "FAILED")) end
                end
            end
            return
        end
        rlCrumb("aggro battle state")
        local okB = pcall(function() m:Event_ChangeBattleState(true) end)
        local ctrl = try(function() return m:GetController() end)
        local okF, okM = false, false
        if ctrl and valid(ctrl) then
            okF = pcall(function() ctrl:K2_SetFocus(pawn) end)
            -- (lua266, overnight 10-20 01:03 / 02:48: two silent exits 2-4 s after this call, and yesterday's wave-2 heap
            -- corruption fits too): AIController:MoveToActor takes a FilterClass (TSubclassOf) that the script passed as nil.
            -- Now AIBlueprintHelperLibrary:SimpleMoveToActor(controller, goal), which has no class parameter.
            rlCrumb("aggro SimpleMoveToActor")
            okM = pcall(function()
                local lib = StaticFindObject("/Script/AIModule.Default__AIBlueprintHelperLibrary")
                lib:SimpleMoveToActor(ctrl, pawn)
            end)
        end
        rlAggroPushes = (rlAggroPushes or 0) + 1
        if rlAggroPushes <= 4 then
            log(string.format("AGGRO %s: %s was not in battle -> battle state %s, focus %s, move %s", tag, className(m),
                okB and "set" or "FAILED", okF and "set" or "FAILED", okM and "sent" or "FAILED"))
        end
    end
    push("spawn")
    local loads = rlLoadCount or 0
    ExecuteWithDelay(4000, function() ExecuteInGameThread(function() safe("aggro recheck", function()
        if (rlLoadCount or 0) ~= loads or not rlRunActive or rlRunOver then return end
        if rlLoopsHold and rlLoopsHold() then rlAggro(m); return end   -- (lua280 G2) paused: the whole push comes back through the queue
        if valid(m) and rlHid(m) ~= true then push("+4 s") end
    end) end) end)
end

-- (lua253, user 10-19 17:31 "many enemies still don't immediately track Eve upon spawning. They must do that"):
-- the only aggro was the gate check 2.5 s after arrival, and enemies that skip the gates (recycled bodies, a wave the
-- game spread itself, the ring fallback) got none at all. Every new enemy is now sent at Eve 0.6 s after it arrives
-- (just after the gate reveal; not in the arrival frame, lua136) and checked again 4 s later (rlAggro).
function rlAggroSoon(list, ms)
    if not RL_AGGRO then return end
    local loads, tries = rlLoadCount or 0, 0
    local function go()
        ExecuteInGameThread(function() safe("aggro on arrival", function()
            if (rlLoadCount or 0) ~= loads or not rlRunActive or rlRunOver then return end
            if rlLoopsHold and rlLoopsHold() then   -- (lua280 G2) paused / just unpaused: try again in 500 ms (up to 20x), never drop the arrival
                tries = tries + 1
                if tries <= 20 then ExecuteWithDelay(500, go) end
                return
            end
            -- (lua272, laptop overnight: a mid-run freeze at 19:02 came right after aggro pushes to 4+ enemies in one frame)
            -- one enemy per 120 ms instead of all in the same frame (each push = perception stimuli + battle state + move)
            local n = 0
            for i, m in ipairs(list) do      -- (lua273) the rlAggro queue spaces them (120 ms each)
                if valid(m) and rlHid(m) ~= true and not rlBodyGone(m) and not bossDef(m) then rlAggro(m); n = n + 1 end   -- (lua277i) unaware arrivals are aggroed too
            end
            dlog(string.format("aggro on arrival: %d of %d enemies sent at Eve (staggered 120 ms)", n, #list))
        end) end)
    end
    ExecuteWithDelay(ms or 600, go)
end

RL_GATE_FX = true      -- (lua279c, Schizo 13:47 "puffs of smoke and boom worked better"): smoke burst at each gate used + one boom per wave (the lua279 screen mask is off in hazards v44c)
local function spread(newMobs)
    rlAggroSoon(newMobs, 600)
    -- (lua279, Schizo 10-23 13:29: option 2, "a distortion effect strong enough and long enough to mask the spawn-ins"):
    -- every arrival (counted wave, rest of a wave, held batch) runs the hazards WARP MASK - ~2 s of full-screen static +
    -- colour fringing + grain - over the hide / gate teleport / reveal (0.5 s, 1.5 s). Boss arrivals keep their own entrance.
    if #newMobs >= 1 and rlRunActive and not rlRunOver and hz then   -- (lua280 B5-a) the boom no longer hangs on hz.warpMask existing
        local bossArr = false
        for _, m in ipairs(newMobs) do if bossDef(m) then bossArr = true; break end end
        if not bossArr then
            if hz.WARP_MASK and hz.warpMask then rlCrumb("warp mask (" .. #newMobs .. ")"); safe("warp mask", function() hz.warpMask() end) end
            -- (lua279c) one spawn boom per arrival (+150 ms, with the gate smoke); laptop bench word noarrivalfx: off
            if hz.waveBoom and not (RL_BENCH and RL_BENCH.noarrivalfx) then
                local lcB = rlLoadCount or 0
                ExecuteWithDelay(150, function() ExecuteInGameThread(function()
                    if (rlLoadCount or 0) ~= lcB or not rlRunActive or rlRunOver then return end
                    safe("wave boom", function() hz.waveBoom() end)
                end) end)
            end
        end
    end
    -- (lua278 P8 / Grok H1) laptop A/B for the downed-crawler root cause: bench word "nogates" leaves every enemy where the
    -- game spawned it (no hide, no gate teleport, no arrival burst); aggro above still runs
    if RL_BENCH and RL_BENCH.nogates then
        if not rlNoGatesLogged then rlNoGatesLogged = true; log("BENCH nogates: arrivals stay where the game spawned them (no hide / gate teleport / burst)") end
        rlCrumb("spread skipped (bench nogates)")
        return
    end
    local locs = {}
    for i, m in ipairs(newMobs) do
        local l = m:K2_GetActorLocation(); locs[i] = l
        dlog(string.format("  spawn %s at X=%.0f Y=%.0f Z=%.0f", className(m), l.X, l.Y, l.Z))
    end
    if #newMobs < 1 then return end
    local stacked = #newMobs == 1
    for i = 2, #locs do if dist3d(locs[i], locs[1]) < 1.5 then stacked = true end end
    if not stacked then log("wave already spread by the game, leaving it"); return end
    local center = locs[1]
    -- (lua171, playtest 10-17 15:27: "all coming from the same spawn point makes it too easy to camp that spot")
    -- the arena has one real spawn point; enemies now arrive through RL_GATES gates spaced around the arena on the
    -- spawn point's own circle (same floor height), each enemy at a random gate, a small ring per gate.
    if RL_GATES and RL_GATES > 1 then
        local dx, dy = center.X - ARENA.X, center.Y - ARENA.Y
        local r = math.sqrt(dx * dx + dy * dy)
        local a0 = math.atan(dy, dx)
        -- (lua174) the spawn point is ~24.6 m from the centre; the old 15 m cap put gates in the plants and the
        -- floor check (r + 8 m) then sent them back. Gates now sit at 80 % of the spawn point's distance (~19.7 m,
        -- where Eve herself starts wave 1).
        if r < 600 then r = 1000 else r = r * 0.8 end
        if rlArena and rlArena.gateR then r = rlArena.gateR end   -- (lua281) Difficulty 2: 19 m ring on the round desert floor
        local gates = {}
        -- (lua175, user 15:42 "a little too spread out") the gates share an arc of RL_GATE_ARC degrees centred on the
        -- real spawn point (was: the whole circle)
        local arc = math.rad(RL_GATE_ARC or 110)
        for g = 1, RL_GATES do
            local ang = a0 + (RL_GATES > 1 and ((g - 1) / (RL_GATES - 1) - 0.5) * arc or 0)
            -- (lua302, Omega 04:33 "wave 1 enemy spawned somewhere strange"): Scarlet's spawn point is the entrance, 3 m below the
            -- fight floor - gates at its height were under the floor and every arrival fell 40-55 m. Measured arenas use their floor.
            local gz = center.Z
            if rlArena and rlArena.measured then gz = (rlArena.floorZ or ARENA.Z) + 60 end
            gates[g] = { X = ARENA.X + math.cos(ang) * r, Y = ARENA.Y + math.sin(ang) * r, Z = gz }
        end
        local start = math.random(RL_GATES)
        -- (lua183, user 17:26) one BIG burst + the boom on the real spawn point, small ones at each gate used (below)
        local tq = { puff = 0, tp = 0, hide = 0, timers = 0, n = 0 }          -- (lua246) where spread's time goes
        local tq0 = os.clock()
        -- (lua272, laptop overnight: 3 of 37 lua271 launches froze; the newest (19:51) froze on the first explosion of this
        -- burst, spawned in the SAME frame as the new enemy's TeleportTo / tint): the burst now goes off 150 ms later, in
        -- its own game-thread tick (the gate reveals move from 0.35 s to 0.5 s so the enemy still appears inside it)
        -- (lua277, overnight launch 31: froze at the final boss arrival, last crumb this burst's first effect
        -- (NS_A_BlinkLightningGround) 0.2 s after the boss entrance's strobe + shake + camera move in the same tick;
        -- launch 23 froze on the same burst at wave 18). A boss wave keeps its own entrance; no big burst on top of it.
        local bossIn = false
        for _, m in ipairs(newMobs) do if bossDef(m) then bossIn = true; break end end
        for _, B in ipairs(BOSSES) do if wave == B.wave then bossIn = true end end
        if bossIn then rlCrumb("spread big puff skipped (boss wave)") end
        -- (lua277f, overnight launch 43: froze at the wave-17 arrival, last crumb again this burst's lightning effect
        -- NS_A_BlinkLightningGround at scale ~6.5 - the 4th freeze tonight ending on the big centre burst: missile explosion
        -- twice (19:51, launch 23), lightning twice (launches 31, 43)). The big burst is off for every wave now; the
        -- smaller gate bursts where the enemies appear stay.
        if not bossIn then rlCrumb("spread big puff skipped (lua277f)") end
        -- (lua280b, Schizo 10-23 16:22 "the explosion effect isn't happening at the center spawn point as well - needs to happen
        -- at every enemy's spawn point"): the game builds every enemy on its one real spawn point before we move it to a gate,
        -- so the same smoke burst (explosion + shimmer, hazards gatePuff) now also goes off there, 150 ms after arrival in its
        -- own tick like the gate bursts. Not on boss waves (the boss has its own burst); laptop bench word noarrivalfx: off.
        if not bossIn and RL_GATE_FX and not (RL_BENCH and RL_BENCH.noarrivalfx) and hz and hz.gatePuff then
            local lcP, cP, wP = rlLoadCount or 0, center, wave
            ExecuteWithDelay(150, function() ExecuteInGameThread(function()
                if (rlLoadCount or 0) ~= lcP or not rlRunActive or rlRunOver then return end
                rlCrumb("centre smoke (+150 ms)")
                local okC, resC = pcall(hz.gatePuff, cP)
                if rlCentreFxWave ~= wP then rlCentreFxWave = wP
                    log(string.format("CENTRE FX wave %d: smoke burst at the spawn point %s", wP, (okC and resC) and "ok" or ("missed (" .. tostring(resC) .. ")"))) end
            end) end)
        end
        tq.bigpuff = os.clock() - tq0
        local perGate = {}
        for i, m in ipairs(newMobs) do
            local ua = try(function() return m:GetAddress() end)
            -- bosses stay on the real spawn point (the boss watch looks for them there)
            if not (ua and rlUnretiredAt and rlUnretiredAt[ua] and os.clock() - rlUnretiredAt[ua] < 3) and not bossDef(m) then
                local g = ((start + i - 2) % RL_GATES) + 1
                perGate[g] = (perGate[g] or 0) + 1
                local k = perGate[g]
                local gp = gates[g]
                local off = (k == 1) and 0 or 250
                local ang = k * 2.1
                local dest = { X = gp.X + math.cos(ang) * off, Y = gp.Y + math.sin(ang) * off, Z = gp.Z }
                local yaw = math.deg(math.atan(ARENA.Y - dest.Y, ARENA.X - dest.X))
                pcall(function() local ep = getPawn():K2_GetActorLocation(); yaw = math.deg(math.atan(ep.Y - dest.Y, ep.X - dest.X)) end)   -- (lua253) face Eve
                local okTp = false
                -- (lua235, live test 10-18 16:23 "the enemies appear before the explosion now"): the enemy is hidden
                -- while it moves to its gate, the gate burst goes off first, and the enemy appears inside it 0.35 s later
                local t1 = os.clock()
                rlCrumb("spread hide+teleport " .. className(m))
                pcall(function() m:SetActorHiddenInGame(true) end)
                local t2 = os.clock()
                safe("spread", function() okTp = m:K2_TeleportTo(dest, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) and true or false end)
                pcall(function() rlSpreadTP = rlSpreadTP or {}; rlSpreadTP[m:GetAddress()] = os.clock() end)   -- (lua277d) for LIMBO DIAG
                local t3 = os.clock()
                -- (lua278 P6 / Grok F, active test 2 C13 "no visible arrival effect"): one burst per gate that has arrivals,
                -- whether or not the teleport worked (a failed teleport still leaves the enemy near the gate); if nothing
                -- spawned, the blink effect stands in and it's logged once per wave
                if k == 1 then
                    local lcG, dG, gG, wG = rlLoadCount or 0, dest, g, wave
                    ExecuteWithDelay(150, function() ExecuteInGameThread(function()
                        if (rlLoadCount or 0) ~= lcG or not rlRunActive or rlRunOver then return end
                        if RL_BENCH and RL_BENCH.noarrivalfx then rlCrumb("gate puff skipped (bench noarrivalfx)"); return end   -- (lua277k)
                        if not RL_GATE_FX then return end                                        -- (lua279) replaced by the warp mask
                        rlCrumb("gate puff g" .. tostring(gG) .. " (+150 ms)")
                        local okP, res = false, nil
                        if hz and hz.gatePuff then okP, res = pcall(hz.gatePuff, dG)                -- (lua279c) smoke burst
                        elseif hz and hz.puffAt then okP, res = pcall(hz.puffAt, dG, false, 0.8) end
                        if okP and res and rlGateFxOkWave ~= wG then rlGateFxOkWave = wG; log(string.format("GATE FX wave %d: smoke burst at gate %d ok (%s)", wG, gG, (hz and hz.gatePuff) and "gatePuff" or "puffAt")) end   -- (lua280 B5-b) one ok line per wave (misses were logged, successes never)
                        if not (okP and res) then
                            if hz and hz.blinkFx then pcall(hz.blinkFx, dG) end
                            if rlGatePuffMissWave ~= wG then rlGatePuffMissWave = wG
                                log(string.format("GATE VFX wave %d: puffAt returned %s (%s) -> blink fallback", wG, tostring(res), okP and "ok" or "error")) end
                        end
                    end) end)
                end
                local t4 = os.clock()
                tq.hide, tq.tp, tq.puff, tq.n = tq.hide + (t2 - t1), tq.tp + (t3 - t2), tq.puff + (t4 - t3), tq.n + 1
                local mm = m
                -- (lua236, live test 16:52 stuck after wave 18) the reveal must never be skipped: an enemy left hidden
                -- but alive can't be seen or killed and the game waits for it for ever. Raw IsValid (the script's
                -- valid() can miss a recycled body until the live list refreshes), and a second reveal at 1.5 s.
                for _, ms in ipairs({ 500, 1500 }) do           -- (lua272) first reveal 0.35 -> 0.5 s (burst moved +150 ms)
                    ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("gate reveal", function()
                        local ma = try(function() return mm:GetAddress() end)
                        if ma and rlGoneAddr and rlGoneAddr[ma] then return end        -- (lua280 B4-a) tombstoned (freed) meanwhile: never touched again
                        if try(function() return mm:IsValid() end) ~= true then return end
                        rlCrumb("gate reveal " .. ms)
                        if ma and rlRetired and rlRetired[ma] then return end          -- retired meanwhile: stays hidden
                        pcall(function() mm:SetActorHiddenInGame(false) end)
                    end) end) end)
                end
                -- safety: 2.5 s later, an enemy that fell through the floor or got stuck far off goes back to the spawn point
                local loads = rlLoadCount or 0
                ExecuteWithDelay(2500, function() ExecuteInGameThread(function() safe("gate check", function()
                    if (rlLoadCount or 0) ~= loads or not valid(m) or rlHid(m) == true then return end
                    rlAggro(m)
                    local l = m:K2_GetActorLocation()
                    local dxy = math.sqrt((l.X - ARENA.X) ^ 2 + (l.Y - ARENA.Y) ^ 2)
                    if l.Z < dest.Z - 400 or dxy > r / 0.8 + 600 then
                        -- (lua302) a spawn point far from the fight area (Scarlet's entrance, 51 m) is no fallback: next to Eve instead
                        -- (lua313, 17:22 Spire 4: put back on the spawn point, NA_23 stuck there for good) always next to Eve now
                        local ep = try(function() return getPawn():K2_GetActorLocation() end)
                        if ep then
                            local to = { X = ep.X + 300, Y = ep.Y, Z = ep.Z + 50 }
                            local moved = true
                            if rlWarpToEve then moved = rlWarpToEve(m, to, 180.0, "gate fall") else m:K2_TeleportTo(to, { Pitch = 0.0, Yaw = 180.0, Roll = 0.0 }) end
                            -- (lua487) G10 fix 2: the line comes after the call. It says "next to Eve" only for a real move.
                            log(string.format("GATE: %s ended up off the floor (z %.0f, %.1f m out) -> %s", className(m), l.Z - dest.Z, dxy / 100, moved and "next to Eve" or "left there (warp refused)"))
                        else
                            log(string.format("GATE: %s ended up off the floor (z %.0f, %.1f m out) -> back to the spawn point", className(m), l.Z - dest.Z, dxy / 100))
                            m:K2_TeleportTo({ X = center.X, Y = center.Y, Z = center.Z + 30 }, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 })
                        end
                    end
                end) end) end)
            end
        end
        log(string.format("spread %d enemies over %d gates (r=%.0fcm around the arena centre) | ms: big puff %.0f, gate puffs %.0f, teleports %.0f, hides %.0f, total %.0f",
            #newMobs, RL_GATES, r, tq.bigpuff * 1000, tq.puff * 1000, tq.tp * 1000, tq.hide * 1000, (os.clock() - tq0) * 1000))
        return
    end
    if #newMobs < 2 then return end
    for i, m in ipairs(newMobs) do
        -- (lua138) the game crashed twice and froze once right after moving a body that had just been brought back
        -- from retirement (it had been teleported up from under the arena the same frame). Those stay where they are.
        local ua = try(function() return m:GetAddress() end)
        if ua and rlUnretiredAt and rlUnretiredAt[ua] and os.clock() - rlUnretiredAt[ua] < 3 then goto continue end
        do
        local ang = (i - 1) * (2 * math.pi / #newMobs)
        local dest = { X = center.X + math.cos(ang) * RING_RADIUS, Y = center.Y + math.sin(ang) * RING_RADIUS, Z = center.Z }
        safe("spread", function() m:K2_TeleportTo(dest, { Pitch = 0.0, Yaw = math.deg(ang) + 180.0, Roll = 0.0 }) end)
        end
        ::continue::
    end
    log(string.format("spread %d enemies into a ring (r=%.0fcm)", #newMobs, RING_RADIUS))
end

-- No polling. The engine tells us when a character is constructed; a wave's enemies are all
-- constructed within the same few frames, so we collect them for a moment and handle the batch once.
local batch, batchArmed = {}, false
local BATCH_MS = 350

local registry = {}       -- every enemy body ever built this session (the game recycles them)
rlRegistry = registry       -- (lua129) for the tier abilities (defined above this point)
rlRegistry = registry      -- (v27) global alias for rlSweepTentacles
local pickedAt = {}       -- address -> os.clock() when it was counted into a wave
rlPickedAt = pickedAt
-- (v18.2) bodies belong to their map: forget them all before a map change (touching a freed body = crash)
function rlForgetBodies()
    registry, pickedAt, batch = {}, {}, {}; rlRegistry = registry; rlPickedAt = pickedAt; for k in pairs(clsCache) do clsCache[k] = nil end
    rlPooledAt, rlDeadSeenAt, rlLastBatchAt, rlStallBlockLogged = {}, {}, nil, {}   -- (lua280 B1-a / G1) re-countability stamps and the stall-blocker log belong to this map's bodies
    for k in pairs(lastTier) do lastTier[k] = nil end      -- (lua119) a new run: no tier carried over from a body address of the last run
    rlBodyAddr = {}                                -- (lua106) the old map's bodies are gone with it
    rlGoneAddr = {}                                -- (lua267)
    seen, bossBodies = {}, {}
end

-- A boss body is built when the map loads and only switched on when its wave starts, so no "new enemy" event
-- fires for it. While a boss wave is due, look once a second for a boss standing on the spawn point.
local bossWatchGen = 0
local armBatch
-- regular enemies appear exactly on the arena spawn point; a boss spawned by a wave phase lands somewhere in the
-- chamber (Gigas at wave 10 in the 10-12 test was never within 3 m), so bosses only need to be inside the chamber
function onSpawnPoint(c)
    if rlNativeArenaArrival and rlNativeArenaArrival(c) then return true end
    local d = dist3d(c:K2_GetActorLocation(), SPAWN)
    if d < ((rlArena and rlArena.spawnR) or 3.0) then return true end   -- (lua302) per-arena radius (Scarlet: 10 m, 2 of 5 were missed)
    return bossDef(c) ~= nil and d < 40.0 and rlHid(c) ~= true
end

function startBossWatch(seconds, anyEnemy)
    bossWatchGen = bossWatchGen + 1
    if seconds <= 0 then return end
    local gen, left = bossWatchGen, seconds
    local function tick()
        if gen ~= bossWatchGen then return end
        left = left - 1
        ExecuteInGameThread(function()
            local found = false
            safe("boss watch", function()
                for a, c in pairs(registry) do
                    -- (v27 perf) pooled bodies are hidden: one read rules them out before the costly checks
                    if valid(c) and rlHid(c) ~= true then
                        if not bossBodies[a] and (bossDef(c) or (anyEnemy and isMob(c))) and not (pickedAt[a] and os.clock() - pickedAt[a] < 20)
                           and onSpawnPoint(c) then found = true end
                        if not found and (spawnWaveOf(c) or 0) > wave then found = true end
                    end
                    if found then break end
                end
            end)
            if DEBUG and not found and (seconds - left == 30 or (not anyEnemy and (seconds - left) % 60 == 0)) then   -- one diagnostic line if nothing showed up
                local parts = {}
                for _, c in pairs(registry) do
                    if valid(c) then
                        parts[#parts + 1] = string.format("%s h=%s s=%s d=%.1fm", className(c):gsub("_Blueprint_C$", ""),
                            tostring(rlHid(c)), tostring(try(function() return c.CharacterObjectState end)),
                            dist3d(c:K2_GetActorLocation(), SPAWN))
                    end
                end
                log("spawn watch: nothing on the spawn point yet; known bodies: " .. table.concat(parts, " | "))
            end
            -- (lua172, playtest 15:29 "stuck on wave 9 but I'm actually on wave 11, already defeated the midboss"):
            -- the Gigas body was built during the map load (the boss challenge caches boss bodies) and our list of
            -- bodies is cleared when the run starts, so the boss the phase revealed was never seen: no boss, the count
            -- held at 9 forever. While a boss phase has started and no boss is found, look through the game's own
            -- character list every 4 s (costs ~100 ms, only while waiting) and adopt a visible body of the boss class.
            local waited = seconds - left
            -- (lua177 perf) only while a STARTED boss phase still waits for its boss (lua172 also scanned on waves 17-19,
            -- because the sub-boss phase counted as "started": 22 x ~60 ms)
            local pendingBoss = false
            for slot, B in ipairs(BOSSES) do
                if rlBossStarted and rlBossStarted[slot] and (rlWaveNow or wave or 0) < B.wave and not (rlBoss and rlBoss.def == B) then pendingBoss = true end
            end
            if not found and not anyEnemy and waited >= 6 and waited % 4 == 2 and pendingBoss then
                safe("boss scan", function()
                    for _, o in ipairs(FindAllOf("SBCharacter") or {}) do
                        local a = try(function() return o:GetAddress() end)
                        if a and not registry[a] and valid(o) and bossDef(o)
                           and try(function() return o.bCharacterHiddenInGame end) ~= true
                           and dist3d(o:K2_GetActorLocation(), ARENA) < ARENA_RADIUS_M then
                            registry[a] = o; rlBodyAddr[a] = true; rlBodyLoad[a] = rlLoadCount or 0
                            if liveMap then liveMap[a] = true end
                            log("BOSS SCAN: found " .. className(o) .. " that was built before the run - adopted as the boss")
                            found = true
                            break
                        end
                    end
                end)
            end
            -- keep watching until the boss has actually been counted into a wave (Eve may still be outside)
            if found then armBatch() end
            if left > 0 then ExecuteWithDelay(1000, tick) end
        end)
    end
    ExecuteWithDelay(1000, tick)
end

-- (lua245, 2952: every wave start froze 300-700 ms) where does the wave batch spend its time? Marks inside handleBatch;
-- one PROF line when a batch took 150 ms or more.
RL_PROF = nil
function rlProfMark(name)
    local now = os.clock()
    if name == "start" then RL_PROF = { t0 = now, last = now, parts = {} }; return end
    local P = RL_PROF; if not P then return end
    P.parts[#P.parts + 1] = string.format("%s %.0f", name, (now - P.last) * 1000); P.last = now
end
function rlProfEnd()
    local P = RL_PROF; RL_PROF = nil
    if not P then return end
    local now = os.clock()
    P.parts[#P.parts + 1] = string.format("rest %.0f", (now - P.last) * 1000)
    if now - P.t0 >= 0.15 then log(string.format("PROF wave batch %.0f ms: %s", (now - P.t0) * 1000, table.concat(P.parts, ", "))) end
end
local function handleBatch()
    rlCrumb("wave batch start")
    local mobs = batch; batch = {}; batchArmed = false
    if wave > 0 and wave % 4 == 0 and os.clock() - liveAt > 1.5 then liveAt = -100 end   -- (lua146) only on the scan waves
    if not rlRunActive then return end          -- (lua70) story play / not a run map: never tint, spread or retire
    if rlRunOver then return end                -- Eve is dead: nothing more to count
    if rlVictory then                           -- (lua176) the run is won: whatever the game still spawns is removed
        local n = 0
        for _, c in ipairs(mobs) do if valid(c) and not bossDef(c) then safe("post-victory retire", function() rlRetireBody(c) end); n = n + 1 end end
        if n > 0 then log("post-victory spawn removed: " .. n) end
        return
    end
    local pawn = getPawn(); if not pawn then return end
    if RL_NATIVE_PHASES then rlNativeBindPawn(pawn) end
    local here = pawn:K2_GetActorLocation()
    if dist3d(here, ARENA) > ARENA_RADIUS_M then
        -- (v20.1) a knock-back can carry Eve through the chamber door for a moment: only end the run if she is
        -- still outside 10 s later (a real exit / fast travel), otherwise just skip this batch
        if wave > 0 and not rlLeaveCheck then
            rlLeaveCheck = true
            local w0 = wave
            ExecuteWithDelay(10000, function() ExecuteInGameThread(function()
                rlLeaveCheck = false
                local p = getPawn()
                if wave == w0 and wave > 0 and (not p or dist3d(p:K2_GetActorLocation(), ARENA) > ARENA_RADIUS_M) then
                    resetRun("left the arena")
                else log("Eve was briefly outside the arena; run continues") end
            end) end)
        end
        if wave > 0 then for _, c in ipairs(mobs) do batch[#batch + 1] = c end end   -- keep the bodies for the next batch
        if wave > 0 and #batch > 0 then ExecuteWithDelay(3000, function() armBatch() end) end
        return
    end
    -- (lua111, user 10-14) wave 1 started while Eve was still at the door: count it only once she is inside
    if wave == 0 and rlWave1HoldUntil and os.clock() < rlWave1HoldUntil then    -- (lua285) not before GET READY
        for _, c in ipairs(mobs) do batch[#batch + 1] = c end
        ExecuteWithDelay(400, function() armBatch() end)
        return
    end
    if wave == 0 then
        local dd = dist3d(here, ARENA)
        rlW1Hold = rlW1Hold or os.clock()
        if dd > WAVE1_RADIUS_M and os.clock() - rlW1Hold < 12 then
            if not rlW1Logged then rlW1Logged = true; log(string.format("wave 1 held: Eve %.1f m from the arena centre (> %d m)", dd, WAVE1_RADIUS_M)) end
            for _, c in ipairs(mobs) do batch[#batch + 1] = c end
            ExecuteWithDelay(700, function() armBatch() end)
            return
        end
        log(string.format("wave 1: Eve %.1f m from the arena centre", dd)); rlW1Hold = nil; rlW1Logged = nil
    end
    local fresh, picked = {}, {}
    local function add(c, why)
        if not valid(c) then return end
        local a = c:GetAddress()
        local _, sid = spawnWaveOf(c)                               -- (lua129) a Splitter's child: never a new wave
        if sid and sid > 0 and RL_ARENA_ID_BASES[sid // 1000000] then sid = 1692000000 + sid % 1000000 end   -- (lua301) arena clone -> D1 id
        -- (lua155) a split child that reuses a pooled body carries no split id: it was counted as a new wave (run 8:
        -- "WAVE 20" = one Swarmer before the final boss). Swarmers turning up during a pending split are its children;
        -- they are placed half a second later, once the game has finished re-using the body.
        if not (sid and GEN.SPLIT_IDS and GEN.SPLIT_IDS[sid]) and rlSplitPending and rlSplitPending()
           and className(c):find("^CH_M_NA_03") and not picked[a] and not (pickedAt[a] and os.clock() - pickedAt[a] < 20)
           and isMob(c) and onSpawnPoint(c) then          -- (lua158) only a body the game actually placed (run 10: pooled bodies 478 m away were grabbed)
            rlSplitPending(true)                                     -- this child is accounted for (no later move)
            picked[a] = true; pickedAt[a] = os.clock()
            if rlRetired[a] then rlUnretireBody(c) end
            seen[a] = { actor = c, alive = true, name = className(c) }
            ExecuteWithDelay(600, function() ExecuteInGameThread(function()
                if valid(c) and rlRunActive and not rlRunOver and rlTierSplitChild then safe("split child", function() rlTierSplitChild(c) end) end
            end) end)
            log("split child on a reused body: " .. className(c))
            rlSplitArrivals = (rlSplitArrivals or 0) + 1   -- (lua290) a split child is not a game arrival
            return
        end
        if sid and GEN.SPLIT_IDS and GEN.SPLIT_IDS[sid] then
            if rlHid(c) ~= true and rlTierSplitChild then safe("split child", function() rlTierSplitChild(c) end) end
            rlSplitArrivals = (rlSplitArrivals or 0) + 1   -- (lua290) a split child is not a game arrival
            return
        end
        if picked[a] then return end
        local forced = rlForceAdd and rlForceAdd[a]                          -- (lua237) straggler handed in by the watchdog
        if not forced and not rlRecountable(a, why == "recycled" and c or nil) then return end               -- (lua280 B1-b) counted before and not seen pooled / dead / un-retired since (was: picked < 20 s ago)
        if bossBodies[a] then return end                                     -- a boss counts once (its body lingers)
        local sw = spawnWaveOf(c)
        local ok
        if sw then ok = sw > wave and rlHid(c) ~= true and isEnemyClass(className(c))
        else ok = isMob(c) and (onSpawnPoint(c) or forced) end
        if ok then
            picked[a] = true; pickedAt[a] = os.clock(); fresh[#fresh + 1] = c
            if rlRetired[a] then rlUnretireBody(c) end
            seen[a] = { actor = c, alive = true, name = className(c) }
        end
    end
    rlProfMark("start")
    rlSplitArrivals = 0
    rlConstructedAt = rlConstructedAt or {}
    for _, c in ipairs(mobs) do local ca = try(function() return c:GetAddress() end); if ca then rlConstructedAt[ca] = os.clock() end end
    for _, c in ipairs(mobs) do add(c, "new") end
    local nNew = #fresh
    for a, c in pairs(registry) do                               -- recycled bodies standing on the spawn point
        if valid(c) then add(c, "recycled") else
            registry[a] = nil; clsCache[a] = nil
            -- (lua486) a freed boss address must not stay in rlBossActor (UE4SS v4 compares UObjects by address); pcall, not try(): a freed object logs no TRYERR, a failed read means it is gone
            if rlBossActor then local okB, ba = pcall(function() return rlBossActor:GetAddress() end); if not okB or ba == a then rlBossActor = nil end end
        end
    end
    rlForceAdd = nil
    if #mobs > 0 or #fresh > 0 then rlLastBatchAt = os.clock() end   -- (lua280 B1-e) the stall / skip clocks restart on any batch
    -- (lua290, D3 scout 2 02:13:12) the counter-8 / 18 decision reads ARRIVALS: only game bodies after the count, never the
    -- Splitter's children (02:12:17) - those made "arrivals were seen" true and a WAVE SKIP replaced the game's real wave 9
    if #fresh > 0 or #mobs - (rlSplitArrivals or 0) > 0 then
        if #fresh > 0 or os.clock() - (rlWaveCountedAt or 0) > 1 then rlLastArrivalAt = os.clock() end
    end
    -- (lua280 B1-c2) one line per batch in release: the constructed / re-used split is what the count rules below decide on
    if #fresh > 0 then log(string.format("BATCH at wave %d: %d constructed, %d counted new, %d re-used (%.1f s after the last count)", wave, #mobs, nNew, #fresh - nNew, os.clock() - (rlWaveCountedAt or rlLastWaveAt or os.clock()))) end
    if #fresh == 0 then return end
    -- (lua229, waves 18-20 "hairy" on Hard) which spawn rows does each late-run batch carry?
    -- (lua282, handoff §3.1: why does every Hard body report EventSpawnId 0? the rows DO carry ids) BATCHIDS from wave 1, and once
    -- per run the other spawn-info fields of one body, to find what still names its row
    -- (lua286) answered 10-24 08:25 (EventSpawnId 0, Tags "Water,RL_Mob"): the probe runs only with debugflag spawnprobe
    if RL_FLAGS and RL_FLAGS.spawnprobe and wave <= 3 and not rlSpawnInfoProbed and fresh[1] then rlSpawnInfoProbed = true; safe("spawn info probe", function()
        local c = fresh[1]; local bi = try(function() return c.BroadcastSpawnInfo end)
        local parts = {}
        for _, f in ipairs({ "EventSpawnId", "SpawnId", "EventSpawnAlias", "EventSpawnName", "SpawnName", "SpawnPointName", "SpawnPointAlias", "ZoneAlias", "TagName", "SpawnType", "GroupId", "Index" }) do
            local v = bi and try(function() local x = bi[f]; if type(x) == "userdata" then return (try(function() return x:ToString() end) or "<obj>") end; return x end)
            if v ~= nil then parts[#parts + 1] = f .. "=" .. tostring(v) end
        end
        local tags = try(function() local out = {}; c.Tags:ForEach(function(_, e) out[#out + 1] = e:get():ToString() end); return table.concat(out, ",") end)
        log(string.format("SPAWNINFO %s: %s | Tags=%s | Hard=%s", className(c), table.concat(parts, " "), tostring(tags), tostring(rlHardSeen)))
    end) end
    if wave >= 1 then safe("batch ids", function()
        local parts = {}
        for _, c in ipairs(fresh) do
            local sw, sid = spawnWaveOf(c)
            parts[#parts + 1] = string.format("%s id=%s w=%s%s", className(c):gsub("_Blueprint_C$", ""):gsub("_BluePrint_C$", ""), tostring(sid), tostring(sw), rlRetired[c:GetAddress()] and " (was retired)" or "")
        end
        log(string.format("BATCHIDS at wave %d (%.1f s after the last wave): %s", wave, os.clock() - (rlLastWaveAt or 0), table.concat(parts, " | ")))
    end) end
    -- (v18) the true wave comes from the spawn row id every enemy carries (data build v1.5 table); fall back to
    -- counting when no id is known
    local maxW, nativeW, nativeJoin = nil, nil, false
    for _, c in ipairs(fresh) do local sw = spawnWaveOf(c); if sw and (not maxW or sw > maxW) then maxW = sw end end
    if RL_NATIVE_PHASES and not rlATOld() then
        local bossArrival = false
        for _, c in ipairs(fresh) do if bossDef(c) then bossArrival = true end end
        nativeW = rlNativeBatchTarget(wave, RL_NATIVE_TARGET, bossArrival)
        if not bossArrival then
            maxW = nativeW
            nativeJoin = wave > 0 and nativeW == nil
        end
    end
    if maxW then
        local keep = {}
        for _, c in ipairs(fresh) do if nativeW or spawnWaveOf(c) == maxW then keep[#keep + 1] = c end end
        if maxW ~= wave + 1 then log(string.format("wave from spawn ids: %d (count said %d)", maxW, wave + 1)) end
        fresh = keep
        wave = maxW
        rlWaveCountedAt = os.clock(); rlWaveLoad = rlLoadCount or 0
    else
        -- (v18.5) a big wave can spawn over 1-2 seconds and arrive as several batches; the next wave can't start
        -- sooner than 3 s after the last enemy of this one died, so a batch right after a counted wave is the
        -- rest of that wave (bosses always count)
        local hasBoss = false
        for _, c in ipairs(fresh) do if bossDef(c) then hasBoss = true end end
        -- (lua134) the over-count (user saw WAVE 21 before the final boss): the game's own wave table keeps spawning
        -- normal waves while the script waits to start a boss phase, and a batch of only summoned tentacles
        -- (CH_M_NA_14) was counted as a wave. Neither moves the count on now: they join the current wave.
        local onlyTent, holdFor = #fresh > 0, nil
        for _, c in ipairs(fresh) do if not className(c):find("^CH_M_NA_14_") then onlyTent = false end end
        if not hasBoss and wave >= 1 and rlBossPick then
            for slot, B in ipairs(BOSSES) do
                if rlBossPick[slot] and wave == B.wave - 1 then holdFor = slot end   -- (lua156) also after the boss phase started, until the boss itself arrives (run 9: a regular batch counted as WAVE 20)
            end
        end
        -- (lua156) run 9 hang: a regular batch the game spawned during the final boss fight was counted as WAVE 21,
        -- which dropped the boss (rlBoss = nil) and the victory never came. While a boss is up, or once the last
        -- wave is reached, regular batches only join the current wave.
        -- (lua157) only at the final wave: during a sub-boss the game's own wave table keeps running and those waves
        -- must still count (holding them piled 30+ enemies into wave 10 in run 10)
        if not hasBoss and wave >= WAVES_TO_WIN and not holdFor then holdFor = "final fight" end
        if not hasBoss and wave >= 1 and (onlyTent or holdFor) then
            log(string.format("batch: %d enemies joined wave %d (%s)", #fresh, wave, onlyTent and "summoned tentacles only" or ("held until boss " .. holdFor)))
        end
        -- (lua280 B1-c, active test 3 13:19:03: three un-retired bodies 8.2 s after "WAVE 18" (1 body) were counted as WAVE 19, and the
        -- game's real wave 19 came uncounted 44 s later) the game sends a big wave in parts; a part made only of RE-USED bodies
        -- (nothing constructed this batch: nNew == 0) within RL_SUBBATCH_S of the last real count is the rest of that wave.
        -- Constructed bodies keep the 2.5 s rule. Evidence for 12 s: in two full runs no real wave followed the one before by less
        -- than 15 s (13:07:04 -> 13:07:19; test 4 13:48:47 -> 13:49:02 -> 13:49:17). The lua279d version of this rule (any batch
        -- < 20 s while the wave had fighters) would also have merged wave 3 into wave 2 at 13:06:22; it is gone.
        local subJoin = nativeJoin
        if not hasBoss and wave >= 1 and not onlyTent and not holdFor and nNew == 0 and (#mobs - (rlSplitArrivals or 0)) <= 0 and os.clock() - (rlWaveCountedAt or -100) < (RL_SUBBATCH_S or 12) then   -- (lua305, laptop grind 06:10) nothing CONSTRUCTED this batch (was: nothing counted new)
            subJoin = true
            log(string.format("WAVE RULE: %d re-used bodies %.1f s after wave %d was counted, nothing constructed -> the rest of wave %d", #fresh, os.clock() - (rlWaveCountedAt or 0), wave, wave))
        end
        if not hasBoss and wave >= 1 and (onlyTent or holdFor or subJoin or os.clock() - (rlLastWaveAt or -100) < 2.5) then
            log(string.format("batch: %d late spawn(s) joined wave %d", #fresh, wave))
            for _, c in ipairs(fresh) do rlWaveBodies = rlWaveBodies or {}; rlWaveBodies[#rlWaveBodies + 1] = c; rlWaveSet = rlWaveSet or {}; rlWaveSet[c:GetAddress()] = true end
            if onlyTent or holdFor then
                -- (lua136) run 3 froze (game Not Responding) inside this step on a held batch whose bodies had been
                -- un-retired the same frame (teleported up from under the arena, collision back on). Held batches
                -- are no longer moved, and their colour tier is applied half a second later.
                local w0, held = wave, fresh
                -- (lua220, active test 10-18 13:35 "boss wave triggered and a few mobs were bunched in the centre, not
                -- moving or tracking Eve"): the rest of the game's wave-19 phase arrived 3 s after the boss phase
                -- started and was held (not moved / aggroed) until the boss. Once the boss phase has started, such
                -- a late batch is removed instead: the boss fight is the boss alone.
                -- (lua280 B3-b / C3) players: a living body is never hidden - a late batch is promoted, spread through the gates
                -- (smoke + boom + aggro, the "held promote" / "held spread" steps below) and fights alongside the boss; the victory
                -- watch holds for it (rlLiveMobsInArena, 15 s) before its end-of-run sweep. The autotest keeps the removal.
                if type(holdFor) == "number" and rlBossStarted and rlBossStarted[holdFor] and not onlyTent and not rlATOld() then
                    log(string.format("LATE BATCH after boss %d phase start: %d enemies join the fight (promoted, spread, sent at Eve)", holdFor, #held))
                end
                if type(holdFor) == "number" and rlBossStarted and rlBossStarted[holdFor] and not onlyTent and AUTOTEST then
                    ExecuteWithDelay(500, function() ExecuteInGameThread(function() safe("late batch removal", function()
                        local n = 0
                        for _, c in ipairs(held) do if valid(c) and rlHid(c) ~= true and not rlBodyGone(c) and not bossDef(c) then rlRetireBody(c); n = n + 1 end end   -- (lua277i) was rlBodyDead: unaware arrivals (InteractionState 1) were skipped ('0 removed', active test 2 06:00:10)
                        log(string.format("late batch after boss %d phase start: %d enemies removed", holdFor, n))
                    end) end) end)
                    held = {}
                end
                if not rlBossTest then
                    ExecuteWithDelay(500, function() ExecuteInGameThread(function() safe("held promote", function()
                        local ok = {}
                        for _, c in ipairs(held) do if valid(c) then ok[#ok + 1] = c end end
                        if #ok > 0 and rlRunActive and not rlRunOver then promoteWave(ok, w0) end
                    end) end) end)
                    -- (lua224, 10-18 13:59 Hard run: 2 late wave-19 enemies were held before the boss phase, stood
                    -- bunched on the spawn point and never came for Eve) a held batch is spread through the gates and
                    -- aggroed 1.5 s later, once the game has finished setting the bodies up (lua136 froze moving them
                    -- in the same frame)
                    ExecuteWithDelay(1500, function() ExecuteInGameThread(function() safe("held spread", function()
                        local ok = {}
                        for _, c in ipairs(held) do if valid(c) and rlHid(c) ~= true and not rlBodyGone(c) then ok[#ok + 1] = c end end   -- (lua277i) unaware arrivals too
                        if #ok > 0 and rlRunActive and not rlRunOver then spread(ok); log(string.format("held batch: %d enemies spread and sent at Eve", #ok)) end
                    end) end) end)
                end
            else
                if not rlBossTest then promoteWave(fresh, wave) end
                spread(fresh)
            end
            aliveCount = aliveCount + #fresh
            rlLastWaveAt = os.clock()
            return
        end
        wave = wave + 1; rlWaveNow = wave
        rlWaveCountedAt = os.clock()           -- (lua279) when this wave was counted (sub-batch rule above)
        rlWaveLoad = rlLoadCount or 0          -- (lua168) the map load this wave was counted in (wave watchdog)
    end
    if wave == 1 then startBossWatch(0) end
    rlLastWaveAt = os.clock()
    local names = {}
    for _, c in ipairs(fresh) do names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) end
    rlWaveNow = wave                                          -- (lua130) also when the wave came from spawn ids
    rlRunLastWave = wave                                      -- (lua487) G13 fix 2: kept through a resetRun inside the run
    rlProfMark("count")
    log(string.format("WAVE %d  %d enemies: %s", wave, #fresh, table.concat(names, ", ")))
    rlWaveFile("run", true)                                   -- (online) sbo-wave.txt: a wave started
    rlBlinkReport(wave - 1)                                   -- (lua487) Settled 11: the previous wave's Rusher blinks
    if rlIsBossWave and rlIsBossWave(wave) then rlBossWaveAt = rlBossWaveAt or {}; rlBossWaveAt[wave] = os.clock() end   -- (lua470)
    do   -- (lua365) leftovers from earlier waves are removed 1.5 s after a new wave is counted
        local fs, wc = {}, wave
        for _, c in ipairs(fresh) do local fa = try(function() return c:GetAddress() end); if fa then fs[fa] = true end end
        ExecuteWithDelay(300, function() ExecuteInGameThread(function() safe("carryover sweep", function() rlCarryoverSweep(wc, fs) end) end) end)
        -- (lua375) WAVE FLOOR: a thin non-boss wave is topped up 3 s after its count (sub-batches have arrived by then)
        local isBossW = false
        for _, B in ipairs(BOSSES) do if wc == B.wave or wc == B.wave - 1 then isBossW = true end end   -- (lua380) not before a boss either
        if not isBossW and wc < WAVES_TO_WIN and not rlJoinHeld() then   -- (online) a held guest gets no floor
            ExecuteWithDelay(3000, function() ExecuteInGameThread(function() safe("wave floor", function()
                if wave ~= wc or not rlRunActive or rlRunOver then return end
                local up = #(rlAliveWaveBodies() or {})
                local floor = (wc <= 3) and (RL_WAVE_FLOOR_EARLY or 4) or (RL_WAVE_FLOOR or 3)
                if up < floor then
                    local sent = rlWaveTopUp(wc, floor - up)
                    log(string.format("WAVE FLOOR wave %d: %d up, floor %d -> %d fresh enemies sent in", wc, up, floor, sent))
                end
            end) end) end)
        end
        if wc < WAVES_TO_WIN and not rlJoinHeld() then   -- (online) extras for the other players, 0.5 s after the floor check; none while held
            ExecuteWithDelay(3500, function() ExecuteInGameThread(function() safe("wave extras", function()
                if wave ~= wc or not rlRunActive or rlRunOver then return end
                local sent = rlWaveExtras(wc)
                if sent > 0 then log(string.format("WAVE EXTRAS wave %d: %d extra enemies for %d players", wc, sent, rlOnlinePlayers())) end
            end) end) end)
        end
    end
    -- (lua272, overnight probe) one SPROBE line per counted wave: body registry, hidden / retired / adopted / carried,
    -- Eve's place, time since the last wave and the Lua heap (a growing heap across waves = a leak)
    pcall(function()
        local tot, hid, ret, ad, ca = 0, 0, 0, 0, 0
        for a2, c in pairs(registry) do tot = tot + 1; if rlHid(c) == true then hid = hid + 1 end; if rlRetired and rlRetired[a2] then ret = ret + 1 end end
        for _ in pairs(rlAdopted or {}) do ad = ad + 1 end
        for _ in pairs(rlCarry or {}) do ca = ca + 1 end
        local li = 0; for _ in pairs(rlLimboSince or {}) do li = li + 1 end   -- (lua277) bodies in limbo right now
        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
        log(string.format("SPROBE wave %d: new %d | registry %d, hidden %d, retired %d, adopted %d, carried %d, limbo %d (swept %d, woke %d) | eve dA %s dZ %s | since last wave %.1f s | lua heap %.0f KB | paused %s",
            wave, #fresh, tot, hid, ret, ad, ca, li, rlLimboSwept or 0, rlLimboRecovered or 0, e and string.format("%.1f", dist3d(e, ARENA)) or "?", e and string.format("%.1f", (e.Z - ARENA.Z) / 100) or "?",
            os.clock() - (rlProbePrevAt or os.clock()), collectgarbage("count"), tostring(rlGamePausedNow or false)))
        -- (lua316, laptop grind 18:45) WAVEGAP: a long gap, when the last wave went down and what ran meanwhile
        local gap = os.clock() - (rlProbePrevAt or os.clock())
        if rlProbePrevAt and gap >= RL_GAP_LOG_S then
            local down = (rlWaveDownWave == wave - 1 and rlWaveDownAt) or nil
            local tl = {}
            for _, tg in ipairs(RL_GAP_TAGS) do if (rlGapEv[tg] or 0) > 0 then tl[#tl + 1] = tg .. " x" .. rlGapEv[tg] end end
            log(string.format("WAVEGAP wave %d: %.0f s after wave %d | wave %d down %s | dead time %s | %s | in the gap: %s", wave, gap, wave - 1, wave - 1,
                down and string.format("%.0f s after it was counted", down - rlProbePrevAt) or "not seen down (watchdog)",
                down and string.format("%.0f s", os.clock() - down) or "?", AUTOTEST and "autotest" or "player", #tl > 0 and table.concat(tl, ", ") or "nothing"))
        end
        -- (lua316c, laptop grind 19:50) WAVETIME for every wave: previous wave count -> down -> this wave, and how it came
        if rlProbePrevAt then
            local down = (rlWaveDownWave == wave - 1 and rlWaveDownAt) or nil
            local via = rlLearnPhase and rlLearnPhase(wave - 1) or "?"
            log(string.format("WAVETIME wave %d: %.0f s after wave %d | it went down %s | then %s to this wave | via %s", wave, gap, wave - 1,
                down and string.format("%.0f s after its count", down - rlProbePrevAt) or "(not seen)", down and string.format("%.0f s", os.clock() - down) or "?", via))
        end
        rlGapEv = {}
        rlProbePrevAt = os.clock()
    end)
    rlWaveNowG = wave; rlCrumb("WAVE " .. wave .. " batch of " .. #fresh)
    if wave == 1 and hz and hz.clearMiss then pcall(hz.clearMiss) end   -- (lua278 P6) stale effect-lookup misses from the lobby
    -- (lua243, 2952 perf hunt: wave batch 400-700 ms on 2952 vs ~10 ms on Build 6) once per session, at wave 3: what does
    -- each basic call cost on this UE4SS build? 200 calls each on one enemy, microseconds per call.
    -- (lua250) BENCH only with debugflag "bench"
    if RL_FLAGS and RL_FLAGS.bench and wave == 3 and fresh[1] and not rlBenchDone then rlBenchDone = true; safe("bench", function()
        local c = fresh[1]
        local function b(name, f)
            local t0 = os.clock(); for _ = 1, 200 do pcall(f) end
            return string.format("%s %.0f", name, (os.clock() - t0) * 1e6 / 200)
        end
        local r = {
            b("GetAddress", function() return c:GetAddress() end),
            b("IsValid", function() return c:IsValid() end),
            b("valid()", function() return valid(c) end),
            b("GetFName", function() return c:GetFName():GetComparisonIndex() end),
            b("className", function() return className(c) end),
            b("int prop", function() return c.CharacterObjectState end),
            b("bool prop", function() return c.bCharacterHiddenInGame end),
            b("struct prop", function() return c.BroadcastSpawnInfo.EventSpawnId end),
            b("location", function() return c:K2_GetActorLocation() end),
            b("rlHid", function() return rlHid(c) end),
            b("rlIsDeadNow", function() return rlIsDeadNow(c) end),
            b("isMob", function() return isMob(c) end),
            b("onSpawnPoint", function() return onSpawnPoint(c) end),
            b("spawnWaveOf", function() return spawnWaveOf(c) end),
            b("bossDef", function() return bossDef(c) end),
            b("liveBodies", function() return liveBodies() end),
        }
        -- (lua244) the timer calls themselves: 50 each, microseconds per call (os.clock is coarse, so in bulk)
        local function bt(name, f, n)
            local t0 = os.clock(); for _ = 1, n do pcall(f) end
            r[#r + 1] = string.format("%s %.0f", name, (os.clock() - t0) * 1e6 / n)
        end
        local noop = function() end
        bt("ExecuteWithDelay", function() ExecuteWithDelay(600000, noop) end, 50)
        bt("ExecuteInGameThread", function() ExecuteInGameThread(noop) end, 50)
        if RL_EWD_ORIG then bt("old ExecuteWithDelay", function() RL_EWD_ORIG(600000, noop) end, 50) end
        log("BENCH (us per call, " .. tostring(RL_UE4SS_SHA) .. "): " .. table.concat(r, " | ") .. string.format(" | registry %d bodies", (function() local n = 0; for _ in pairs(registry) do n = n + 1 end; return n end)()))
    end) end
    if RL_FLAGS and RL_FLAGS.phaseprobe and fresh[1] and (wave == 3 or wave == 12 or wave == 18 or wave == 19) and rlPhaseProbe then safe("phase probe", function() rlPhaseProbe(fresh[1], wave) end) end
    -- boss wave? colour the boss by difficulty instead of the normal promotion
    local boss = nil
    for _, c in ipairs(fresh) do
        local B = bossDef(c, wave)
        if B then   -- (wave already counted) (lua365) a game-hidden / far body never becomes THE boss while a visible in-arena one exists
            local bad = rlBossBad(c)
            if bad then pcall(rlBossRescue, c, "batch") end
            local prim = B.match and B.match[1] and (className(c) or ""):find(B.match[1]) ~= nil   -- (lua475) the real boss before its escorts
            if not boss or (boss.bad and not bad) or ((not boss.bad == not bad) and prim and not boss.prim) then boss = { actor = c, def = B, bad = bad, prim = prim } end
        end
    end
    if boss then
        startBossWatch(0)
        if wave ~= boss.def.wave and wave > 1 then
            log(string.format("wave count corrected %d -> %d (boss wave)", wave, boss.def.wave)); wave = boss.def.wave
        end
        local d = rlDifficulty or 0
        local t = math.max(0, math.min(5, d + boss.def.offset))
        if rlFinalChallenge then                            -- (v26) OMEGA PROTOCOL: sub-boss any colour tier, final boss Revenant
            t = (boss.def.wave == WAVES_TO_WIN) and 6 or math.random(1, 6)
        end
        safe("boss look", function() dumpOnce(boss.actor); resetLook(boss.actor) end)
        if t >= 1 then applyTier(boss.actor, t, BOSS_MAX_SCALE, 1.35); rlSawTier(t) end   -- (bosses: speed capped so their attacks stay readable)
        rlBoss = { def = boss.def, tier = t }; rlBossActor = boss.actor
        if boss.def.wave == WAVES_TO_WIN and rlStartVictoryWatch then rlStartVictoryWatch(boss.actor) end
        bossBodies[boss.actor:GetAddress()] = true
        for _, c in ipairs(fresh) do   -- (lua487) the Royal Guard Pair is two bodies: every other Rael of the batch is a boss body and is nudged
            if (className(c) or ""):find("^CH_NPC_Rael_") then
                local a = try(function() return c:GetAddress() end)
                if a and a ~= boss.actor:GetAddress() then bossBodies[a] = true; pcall(rlBossNudge, c) end
            end
        end
        log(string.format("BOSS %s (%s): %s", className(boss.actor), boss.def.label, t >= 1 and (TIERS[t].name .. " tier") or "normal"))
        if rlBossNudge then pcall(rlBossNudge, boss.actor) end   -- (lua278 P5)
        if rlBossEntranceShield then pcall(rlBossEntranceShield, boss.actor) end   -- (lua432)
    else
        rlBoss = nil
        -- (lua486) a dead or gone boss leaves rlBossActor too: UE4SS v4 compares UObjects by address, so a body built later
        -- at the freed address matched it. A boss still alive stays (the game's next wave can count during a sub-boss, lua157).
        if not (valid(rlBossActor) and not rlIsDeadNow(rlBossActor)) then rlBossActor = nil end
        rlProfMark("before promote")
        if not rlBossTest then promoteWave(fresh, wave) end
    end
    if ann and rlDifficulty then
        local w = wave
        local _, top = tierRange(math.max(w, 2))
        local color = (w == 1) and { 1.0, 1.0, 1.0 } or TIERS[top].color
        local big = "WAVE " .. w
        local small = (w == 1) and (rlFinalChallenge and "OMEGA PROTOCOL" or DIFFICULTIES[rlDifficulty].name) or (TIERS[top].plural:upper() .. " INCOMING")
        local clip = "@wave"
        if w > BOSSES[1].wave and not rlRefilled then
            rlRefilled = true
            small = "SUPPLIES RESTOCKED"
            -- (lua186, playtest 17:36 "my health didn't get restocked after the sub-boss"): the restock refilled items only;
            -- it now also restores Eve's HP (the game's own "recover 100% HP" event)
            safe("refill", function() refillSupplies("boss 1 down", true) end)   -- (the data also does it when the boss phase ends)
            if menu and not rlBossTest and (not AUTOTEST or AUTOTEST_COUNTS) then          -- (v21) unlock progress (auto-tests don't count unless "count")
                -- (lua237, player report CID 177808569: wave counting broke here for them) never let the unlock record
                -- break the wave start: protected, and anything but a table counts as "nothing unlocked"
                local okr, new = pcall(rlRecord, rlFinalChallenge and 6 or rlDifficulty, "subboss", w)   -- (lua109) Omega sub-boss = the Omega track; (lua486) SBO mode: sbo_* counts, an unarmed run records nothing
                if not okr then log("unlock record failed: " .. tostring(new)) end
                if type(new) ~= "table" then new = {} end
                if #new > 0 then small = new[1]; log("unlocked: " .. table.concat(new, ", ")) end
            end
        end
        if rlBoss then
            local t = rlBoss.tier
            big, clip = rlBoss.def.label, "@boss"
            color = t >= 1 and TIERS[t].color or { 1.0, 1.0, 1.0 }
            -- (v25) "BOSS APPEARS!" + a title per colour: e.g. a green Brute = RELENTLESS SAVAGE BRUTE, gold = GODKING BRUTE
            big = (rlBoss.def.wave == WAVES_TO_WIN) and "FINAL BOSS APPEARS!" or "BOSS APPEARS!"
            local nm = rlBoss.def.name or "Boss"
            local named = BOSS_NAMES[nm] and BOSS_NAMES[nm][t]
            small = (named or ((BOSS_EPITHET[t] or "Rogue") .. " " .. nm)):upper()
        end
        local function go()
            safe("wave splash", function()
                ann.say(clip)
                if rlBoss then
                    ann.splash(big, small, color, 3.0, false, true)
                    if not (RL_FLAGS and RL_FLAGS.nobosscentre) then safe("boss to centre", rlBossToCentre) end   -- (lua390)
                    -- (lua279, Schizo 13:39 "the boss needs some kind of effect to mask its spawn-in - the sound effect and large
                    -- puff of smoke, only for the boss"): the big burst + spawn boom at the boss's spot (laptop: bench word
                    -- noarrivalfx turns it off - that GPU hangs on these explosions)
                    if hz and hz.bossPuff and rlBossActor and not (RL_BENCH and RL_BENCH.noarrivalfx) then
                        safe("boss puff", function() hz.bossPuff(rlBossActor:K2_GetActorLocation()) end)
                    end
                    if hz and hz.bossImpact then hz.bossImpact(color) end
                    if hz and hz.bossCam and rlBossActor then hz.bossCam(rlBossActor) end
                    if ann.sfx then ann.sfx("boss_impact_" .. math.random(1, 4)) end         -- (v25) sub boom + mechanical transform clicks
                else ann.splash(big, small, color, 2.2) end
                ann.counter(string.format("WAVE %d / %d", math.min(w, WAVES_TO_WIN), WAVES_TO_WIN), color)
            end)
        end
        if w == 1 and getReadyAt < 0 then
            -- wave 1 is counted the moment Eve walks in, a few seconds BEFORE the intro's "Get ready": hold it
            -- until "Get ready" has played (or 8 s, if there is no intro)
            pendingWave1 = go
            ExecuteWithDelay(8000, function() if pendingWave1 == go then pendingWave1 = nil; ExecuteInGameThread(go) end end)
        else
            local wait = math.floor((2.8 - (os.clock() - getReadyAt)) * 1000)   -- don't talk over "Get ready"
            if wait > 0 then ExecuteWithDelay(wait, function() ExecuteInGameThread(go) end) else go() end
        end
    end
    rlProfMark("splash+boss")
    if rlDifficulty then safe("perf", function() rlPerfReport(wave) end) end
    -- (lua111) the loot sweep scans every Niagara component (~45 ms): never in the wave-start frame
    -- (lua125) OFF: its Niagara scan was a 55-70 ms freeze 2.5 s into every 2nd wave, and the left-behind effects never
    -- cost measurable frame time (frame avg stayed ~12 ms with 60-90 of them)
    if rlLootSweepOn and rlDifficulty and wave > 1 and wave % 2 == 0 then
        local w0 = wave
        ExecuteWithDelay(2500, function() ExecuteInGameThread(function()
            if rlRunActive and not rlRunOver and wave == w0 then safe("loot sweep", function() rlLootSweep(w0) end) end
        end) end)
    end
    rlProfMark("perf+loot")
    if wave > 1 then safe("tentacles", function()
        local keep = {}
        for _, c in ipairs(fresh) do keep[c:GetAddress()] = true end
        rlSweepTentacles(0, "wave " .. wave .. " started", keep)
    end) end
    rlProfMark("tentacles")
    spread(fresh)
    aliveCount = #fresh
    rlWaveBodies = {}; rlWaveSet = {}
    for _, c in ipairs(fresh) do rlWaveBodies[#rlWaveBodies + 1] = c; rlWaveSet[c:GetAddress()] = true end
    if rlEBTrack then safe("enemy behaviour track", function() rlEBTrack(fresh, wave) end) end      -- (lua283)
    if rlInsistTrack and not rlATOld() then for _, c in ipairs(fresh) do pcall(rlInsistTrack, c, wave) end end   -- (lua284)
    rlProfMark("spread")
    if rlDifficulty then safe("run events", function() onWaveCounted(wave) end) end
    -- (lua121) death-signal probe: a body only HIDES 10-15 s after dying and the AI controller test did not work for
    -- wave bodies. Find the property that changes when it dies: at wave 3 list the HP / state / death-like properties
    -- of one enemy and log every change of them once a second until it is gone.
    local probeBody = nil
    for _, b in ipairs(fresh) do if not className(b):find("^CH_M_NA_14_") then probeBody = b; break end end
    -- (lua250) OFF: 4 of 8 crashes in stress45 came right after this probe's first line (wave 3); it walks and reads
    -- every HP / state property of a body once a second for 40 s - a diagnostic from lua121 that is no longer needed
    if false and wave >= 3 and probeBody and not rlDeathProbeDone then
        rlDeathProbeDone = true
        local c = probeBody
        safe("death probe", function()
            local names = {}
            local cls = c:GetClass()
            local depth = 0
            while cls and valid(cls) and depth < 12 do
                pcall(function() cls:ForEachProperty(function(pr)
                    local n = pr:GetFName():ToString()
                    local l = n:lower()
                    if l:find("hp") or l:find("health") or l:find("dead") or l:find("die") or l:find("alive") or l:find("state")
                       or l:find("death") or l:find("battle") or l:find("kill") then names[#names + 1] = n end
                end) end)
                cls = try(function() local sc = cls:GetSuperStruct(); if valid(sc) then return sc end end); depth = depth + 1
            end
            local function snap()
                local t = {}
                for _, n in ipairs(names) do
                    local v = try(function() return c[n] end)
                    if type(v) == "number" or type(v) == "boolean" then t[n] = v end
                end
                return t
            end
            local last = snap()
            local parts = {}
            for k, v in pairs(last) do parts[#parts + 1] = k .. "=" .. tostring(v) end
            log("DEATH PROBE " .. className(c) .. ": " .. table.concat(parts, ", "):sub(1, 1500))
            local n0 = 0
            local function tick()
                n0 = n0 + 1
                if n0 > 40 or not rlRunActive then return end
                ExecuteInGameThread(function()
                    if not (valid(c) and liveBodies()[c:GetAddress()]) then log("DEATH PROBE: body gone"); return end
                    local now = snap(); local ch = {}
                    for k, v in pairs(now) do if last[k] ~= v then ch[#ch + 1] = k .. ":" .. tostring(last[k]) .. "->" .. tostring(v) end end
                    if #ch > 0 then log(string.format("DEATH PROBE +%ds: %s | ctl=%s hidden=%s", n0, table.concat(ch, ", "),
                        tostring(valid(try(function() return c.Controller end))), tostring(rlHid(c)))) end
                    last = now
                    ExecuteWithDelay(1000, tick)
                end)
            end
            ExecuteWithDelay(1000, tick)
        end)
    end
    rlProfMark("run events+probe")
    if hz and rlDifficulty and not rlBossTest then safe("hazards", function() hz.onWave(wave, rlBoss ~= nil) end) end
    if hz and hz.bossMood and rlDifficulty then safe("boss mood", function()
        local bw = rlBoss ~= nil
        for _, B in ipairs(BOSSES) do if wave == B.wave then bw = true end end      -- (lua206) boss wave: keep the early darkness
        hz.bossMood(bw)
    end) end
    if hz and rlDifficulty and wave == 1 and hz.tint then safe("arena tint", function() hz.tint(rlFinalChallenge and 6 or rlDifficulty) end) end
    if rlFinalChallenge and wave == 1 then rlMobSpeedMul = math.min(RL_MODSPEED_MAX, (rlMobSpeedMul or 1.0) * 1.2); log("FINAL CHALLENGE: enemies x1.2 speed") end
    if rlDifficulty and not rlBossTest then
        if wave == 1 then rlMusicEvent("start")
        elseif rlBoss and rlBoss.def.wave == WAVES_TO_WIN then rlMusicEvent("final")
        elseif rlBoss then rlMusicEvent("subboss")
        elseif wave > BOSSES[1].wave and not rlMusicSubDown then rlMusicSubDown = true; rlMusicEvent("subdown") end
    end
    if rlDifficulty and rlWatchWaveClear then
        for slot, B in ipairs(BOSSES) do if wave == B.wave - 1 then rlWatchWaveClear(slot) end end
    end
    for _, B in ipairs(BOSSES) do local gap = B.wave - wave; if gap >= 1 and gap <= 3 then startBossWatch(900) end end
end

rlArmBatch = function() if armBatch then armBatch() end end
-- (lua237) the watchdog found living enemies that no batch ever counted (re-used pooled bodies that left the spawn
-- point before a batch looked): hand them to the next batch, which counts them even off the spawn point
rlForceBatch = function(list)
    rlForceAdd = rlForceAdd or {}
    for _, c in ipairs(list) do if valid(c) then rlForceAdd[c:GetAddress()] = true; batch[#batch + 1] = c end end
    if armBatch then armBatch() end
end
armBatch = function()
    if batchArmed or not rlRunActive then return end     -- (lua70) no batches outside a run
    batchArmed = true
    ExecuteWithDelay(math.floor(BATCH_MS / 2), function() ExecuteInGameThread(function()    -- (lua111) split the wave-start work
        -- (lua127) not before wave 1: the starter's batch re-arms every second while Eve walks in = a 50 ms freeze per second
        if wave > 0 and (wave % 4 == 0 or wave == 9 or wave == 10 or wave >= 18) then safe("live list", function() liveAt = -100; liveBodies() end) end    -- (lua146) every 4th wave
    end) end)
    ExecuteWithDelay(BATCH_MS, function()
        ExecuteInGameThread(function() safe("wave batch", handleBatch); rlProfEnd() end)
    end)
end
-- (lua280 B1-e / C2) WAVE SKIP. RL_Phase_w spawns wave w+1 (the stall kick's own naming, data "wave w = phase RL_Phase_(w-1)"); phases 8
-- and 18 end with Next=None and the mod starts the boss phases itself once the counter says 9 / 19. If the counter is one behind
-- (test 4: the mod's "WAVE 8" at 13:51:38 was the game's phase-8 ambush group = wave 9; the kicks at 13:52:41 / 13:53:59 re-sent it as
-- "second / third round") the arena stays empty for ever. The watchdog calls this at counter 8 / 18 after RL_SKIP_S of a truly empty
-- arena (nothing visible, hidden-alive or in limbo, no batch): the skipped wave gets its normal banner + counter and the boss gate
-- starts (it clears in ~1.5 s); no phase kick.
-- (lua491) an SBO raid: the tier's final boss alone. Once EVE is in the arena (GET READY) the counter goes to the gate wave
-- (19, as after a cleared wave 19) and the final boss phase starts at once: PB2 of the boss rlChooseBosses drew for the tier,
-- through rlStartBossPhase (CreateSBZoneEvent). The stage's waves start only when the starter enemy dies (rlRaidWaves).
function rlRaidBegin()
    if not (rlRaidLive() and rlRunActive and not rlRunOver) or rlBossStarted[2] then return false end
    local B = BOSSES[2]
    wave = B.wave - 1; rlWaveNow = wave; rlWaveNowG = wave; rlRunLastWave = wave
    rlWaveCountedAt = os.clock(); rlLastWaveAt = os.clock(); rlWaveLoad = rlLoadCount or 0
    rlWaveBodies = {}; rlWaveSet = {}; aliveCount = 0; rlBoss = nil
    local pick = rlBossPick and rlBossPick[2]
    log(string.format("RAID: tier %d final boss %s alone (counter at wave %d, no wave phase)", rlSbo.tier, pick and pick.key or "none picked", wave))
    rlStartBossPhase(2, "raid")
    return true
end
-- (online) drop-in: a guest who linked to a run past wave 1 is held (coop.lua v7 rlCoop.hold) until the host's next normal
-- wave. While held she spawns nothing: no wave phase of her own, no RL_AE_KillMobs, no floor, no stall guard, no native count.
function rlJoinHeld() return rlCoop ~= nil and rlCoop.hold ~= nil and rlRunActive == true and not rlRunOver end
-- (online) she joins at the host's wave w: the counter goes to w-1, so the phase that spawns wave w (RL_Phase_(w-1)) counts
-- as wave w. Gives that phase event (type, alias) for coop.lua to start. rlJoined keeps the first wave she played.
function rlJoinAtWave(w)
    if not (rlRunActive and not rlRunOver) or w < 2 or w >= WAVES_TO_WIN then return nil end
    wave = w - 1; rlWaveNow = wave; rlWaveNowG = wave; rlRunLastWave = wave
    rlWaveCountedAt = os.clock(); rlLastWaveAt = os.clock(); rlWaveLoad = rlLoadCount or 0
    rlWaveBodies = {}; rlWaveSet = {}; aliveCount = 0
    rlJoined = rlJoined or w
    local ph = rlPh(string.format("RL_Phase_%03d", w - 1))
    log(string.format("JOIN: wave %d with the host (counter at %d, phase %s, joined %d)", w, wave, ph, rlJoined))
    return rlPhaseType or 22, ph
end
-- (online) sbo-wave.txt for SBO while an SBO run is armed: run=<id> wave=<n> seq=<k> state=<hold|run|end>, written whole
-- through a .tmp (RL_SBO.write). seq rises at each wave start (rise); a held guest writes hold and her seq stays.
-- An unchanged line is not written again.
function rlWaveFile(state, rise)
    if not (RL_SBO and rlSbo) then return end
    if state ~= "end" and rlJoinHeld() then state, rise = "hold", false end
    if rise then rlWaveSeq = (rlWaveSeq or 0) + 1; if rlDown then rlDownAsk = true end end   -- (online) down: SBO respawns her at this wave start
    local line = string.format("run=%s wave=%d seq=%d state=%s%s\n", tostring(rlSbo.run), wave, rlWaveSeq or 0, state, rlDownAsk and " down=1" or "")
    if line == rlWaveLine then return end
    rlWaveLine = line
    local ok, w = pcall(RL_SBO.write, "sbo-wave.txt", line)
    if not (ok and w) then log("SBO mode: sbo-wave.txt NOT WRITTEN: " .. tostring(w)) end
end
function rlSkipToWave(target, why, native)
    if RL_NATIVE_PHASES and not rlATOld() and not native then return false end   -- (lua487) G07 fix 1: a native skip is not refused
    if target ~= wave + 1 or not rlRunActive or rlRunOver then return false end
    wave = target; rlWaveNow = wave; rlWaveNowG = wave; rlRunLastWave = wave   -- (lua487) G13 fix 2: as at the wave count
    rlWaveCountedAt = os.clock(); rlLastWaveAt = os.clock(); rlWaveLoad = rlLoadCount or 0
    rlWaveBodies = {}; rlWaveSet = {}; aliveCount = 0; rlBoss = nil
    if not (valid(rlBossActor) and not rlIsDeadNow(rlBossActor)) then rlBossActor = nil end   -- (lua486) as at the wave count
    rlCrumb("WAVE SKIP " .. wave)
    log(string.format("WAVE SKIP: counter %d -> %d (%s)", wave - 1, wave, tostring(why)))
    rlWaveFile("run", true)   -- (online) sbo-wave.txt: a wave started
    -- (lua280 G3) what the normal count does and a body-less wave still needs: perf line, leftover sweep, wave pulses / kill heals,
    -- the running hazard ends with its wave (none is rolled for an empty one), boss mood stays off until the gate clears it
    if rlDifficulty then safe("perf (skip)", function() rlPerfReport(wave) end) end
    safe("tentacles (skip)", function() rlSweepTentacles(0, "wave " .. wave .. " skipped") end)
    if rlDifficulty then safe("run events (skip)", function() onWaveCounted(wave) end) end
    if hz and hz.stop then safe("hazard stop (skip)", function() hz.stop("wave " .. wave .. " skipped") end) end
    if hz and hz.bossMood and rlDifficulty then safe("boss mood (skip)", function() hz.bossMood(false) end) end
    if ann and rlDifficulty then safe("wave splash (skip)", function()
        local _, top = tierRange(math.max(wave, 2))
        local color = TIERS[top].color
        ann.say("@wave")
        ann.splash("WAVE " .. wave, TIERS[top].plural:upper() .. " INCOMING", color, 2.2)
        ann.counter(string.format("WAVE %d / %d", math.min(wave, WAVES_TO_WIN), WAVES_TO_WIN), color)
    end) end
    if rlDifficulty and rlWatchWaveClear then
        for slot, B in ipairs(BOSSES) do if wave == B.wave - 1 then rlWatchWaveClear(slot) end end
    end
    for _, B in ipairs(BOSSES) do local gap = B.wave - wave; if gap >= 1 and gap <= 3 then startBossWatch(900) end end
    return true
end

-- (v24) arena music: stage track (random of the difficulty's two) for waves 1-9, sub-boss track at wave 10, the
-- other stage track after it, final-boss track at wave 20, mission success / failed at the end
rlMusic = nil
-- (lua111, user 10-14 03:34) Mann's own boss music (with vocals) played quietly under ours: the game's BGM volume
-- (SBGameUserSettings.SoundBGMVolume) is set to 0 for the run and restored afterwards. The original value is also
-- kept in bgm_restore.txt so a crash mid-run cannot leave the player's music muted.
local function bgmFile() local d = ann and ann.dir and ann.dir():gsub("\\Announcer$", ""); return d and (d .. "\\bgm_restore.txt") end
local function gus()
    if rlGusObj and valid(rlGusObj) then return rlGusObj end                     -- (lua237) cached: read every 2 s now
    local g = FindFirstOf("SBGameUserSettings"); if valid(g) then rlGusObj = g; return g end
end
function rlIsGameMusicCue(name)
    local leaf = name:match("%.([%w_]+)$") or ""
    return leaf:upper():match("^BGM_.+_CUE$") ~= nil
end
-- (lua112) SoundBGMVolume alone did nothing: also find the game's own music players and silence them
function rlBgmBus(on)
    if on and RL_BGM_MIX and RL_BGM_MIX.pushed and RL_BGM_MIX.load==rlLoadCount
       and valid(RL_BGM_MIX.object) then return true end
    local world = getPawn() or FindFirstOf("GameInstance")
    if not valid(world) then return false end
    local gs = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    if not valid(gs) then return false end
    if not on then
        if RL_BGM_MIX and valid(RL_BGM_MIX.object) and RL_BGM_MIX.pushed then
            gs:PopSoundMixModifier(world,RL_BGM_MIX.object)
            RL_BGM_MIX.pushed=false
        end
        RL_BGM_MIX=nil
        return true
    end
    if not RL_BGM_MIX or not valid(RL_BGM_MIX.object) then
        local cls=StaticFindObject("/Script/Engine.SoundMix")
        local outer=FindFirstOf("GameInstance")
        if not (valid(cls) and valid(outer)) then return false end
        RL_BGM_SERIAL=(RL_BGM_SERIAL or 0)+1
        local mix=StaticConstructObject(cls,outer,FName("SP_MusicOnly_" .. tostring(os.time()) .. "_" .. tostring(RL_BGM_SERIAL)))
        if not valid(mix) then return false end
        mix.Duration=-1;mix.FadeInTime=0;mix.FadeOutTime=0;mix.InitialDelay=0
        RL_BGM_MIX={object=mix,classes={}}
    end
    local state=RL_BGM_MIX
    if state.load ~= rlLoadCount then
        if state.pushed then gs:PopSoundMixModifier(world,state.object) end
        state.pushed=false;state.classes={};state.load=rlLoadCount
    end
    -- These are the actual music classes recorded in the previous live run. No global object scans.
    for _,name in ipairs({"BGM","bgm_event_sub","BGM_VendingMachine","BGM_Actor","BGM_Training",
        "BGM_Cinematic","bgm_event_EnyaVocal","BGM_Oasis","BGM_VIP_P","BGM_VIP","BGM_GROUP",
        "BGM_BATTLE","BGM_BOSS","BGM_Field_ActorDuck","BGM_GROUP_SPECIAL","BGM_ActorMute",
        "bgm_event","BGM_BossChallenge","BGM_Filter","BGM_BATTLE_SPECIAL","BGM_BOSS_duckAMB",
        "BGM_Field","BGM_AMBDuck_P","BGM_SYSTEM","BGM_FINISH","BGM_Field_Special",
        "bgm_event_Goodbye","bgm_Event_P"}) do
        local sc=StaticFindObject("/Game/Sound/SoundAsset/SoundClass/" .. name .. "." .. name)
        if valid(sc) then
            gs:SetSoundMixClassOverride(world,state.object,sc,0.0,1.0,0.0,false)
            state.classes[sc:GetAddress()]=true
        end
    end
    if not state.pushed then gs:PushSoundMixModifier(world,state.object);state.pushed=true end
    return true
end
function rlIsMusicClass(name)
    local n=name:upper()
    return n=="BGM" or n:match("^BGM_")~=nil
end
function rlBgmSilence(tag)
    local ok,result=pcall(rlBgmBus,true)
    if (not ok or not result) and not RL_BGM_ERROR then
        RL_BGM_ERROR=true;log("BGM BUS unavailable: " .. tostring(result))
    end
end
function rlBgmRestoreComponents()
    -- No per-component writes: combat sounds always keep the game's own volume.
end
function rlBgmMute(on)
    if on then
        if not rlBgmSaved then
            local g=gus()
            rlBgmSaved=valid(g) and try(function() return g.SoundBGMVolume end) or 1
        end
        RL_BGM_OWNED=true;RL_BGM_RELEASE_AT=nil
        rlBgmSilence("acquire")
    elseif (ann and ann.track) and not rlQuitting then
        -- A result/menu track still owns the music, even after returning from the arena.
        return
    else
        RL_BGM_OWNED=false
        if not RL_BGM_RELEASE_AT or os.clock()>=RL_BGM_RELEASE_AT or rlQuitting then
            pcall(rlBgmBus,false);rlBgmRestoreComponents();rlBgmSaved=nil;RL_BGM_RELEASE_AT=nil
        end
    end
end
function rlBgmPump()
    ExecuteInGameThread(function() safe("music ownership",function()
        if rlQuitting then rlBgmMute(false);return end
        if RL_BGM_OWNED or (ann and ann.track) or (RL_BGM_RELEASE_AT and os.clock()<RL_BGM_RELEASE_AT) then
            rlBgmSilence("watch")
        elseif RL_BGM_MIX or rlBgmSaved then rlBgmMute(false) end
    end) end)
    ExecuteWithDelay(1000,rlBgmPump)
end
ExecuteWithDelay(1000,rlBgmPump)
-- (lua189, Nexus request 10-17) our music follows the game's Music volume slider (and Master, if the game has one).
-- During a run the game's BGM is muted by us, so the player's value saved before the mute is used.
local function volNorm(v) v = tonumber(v); if not v then return nil end; if v > 10.01 then v = v / 100 elseif v > 1.01 then v = v / 10 end; return math.max(0, math.min(1, v)) end
function rlMusicVolume()
    local g = gus(); if not g then return 1 end
    local bgm = volNorm(try(function() return g.SoundBGMVolume end)) or volNorm(rlBgmSaved) or 1
    local master = volNorm(try(function() return g.SoundMasterVolume end)) or 1
    local v = bgm * master
    if not rlVolLogged then rlVolLogged = true; log(string.format("music volume: game BGM %s, master %s -> %.2f", tostring(bgm), tostring(master), v)) end
    return v
end
-- (lua237, Nexus: BD99 + LunnarTears "the new music ignores the music volume") the volume was only read when a track
-- started. Every 2 s while our music plays it is read again and sent to the helper when it changed. During a run the
-- game's own music is muted by us (SoundBGMVolume 0); a slider change in the pause menu shows up as a new non-zero
-- value: it is taken as the player's new setting (also for the restore after the run). The game's arena music stays
-- silent anyway (its players are muted one by one, rlBgmSilence).
rlVolLast = nil
function rlVolFollow()
    if not (ann and ann.track and ann.musicVolume) or rlQuitting or rlLoadInProgress then ExecuteWithDelay(2000, rlVolFollow); return end
    ExecuteInGameThread(function()
        if not (ann and ann.track and ann.musicVolume) or rlQuitting or rlLoadInProgress then return end
        safe("music volume", function()
            local g = gus(); if not g then return end
            if rlBgmSaved then
                local cur = try(function() return g.SoundBGMVolume end)
                if cur and cur > 0.01 and math.abs(cur - rlBgmSaved) > 0.001 then
                    rlBgmSaved = cur
                    local BGM_FILE = bgmFile()
                    if BGM_FILE then local f = io.open(BGM_FILE, "w"); if f then f:write(tostring(cur)); f:close() end end
                    log("music volume: the Music slider was changed during the run -> " .. tostring(cur))
                end
            end
            local v = rlMusicVolume()
            if not rlVolLast or math.abs(v - rlVolLast) > 0.02 then
                if rlVolLast then log(string.format("music volume -> %.2f", v)); ann.musicVolume(v) end
                rlVolLast = v
            end
        end)
    end)
    ExecuteWithDelay(2000, rlVolFollow)
end
ExecuteWithDelay(5000, rlVolFollow)
-- (lua239) TRYERR summary every 30 s: which try() call sites keep failing (and how often)
RL_TRYERR_LAST = {}
function rlTryErrSummary()
    local parts = {}
    for k, n in pairs(RL_TRYERR) do
        local d = n - (RL_TRYERR_LAST[k] or 0)
        if d > 0 then parts[#parts + 1] = { k = k, d = d } end
        RL_TRYERR_LAST[k] = n
    end
    table.sort(parts, function(x, y) return x.d > y.d end)
    if #parts > 0 then
        local t = {}
        for i = 1, math.min(8, #parts) do t[#t + 1] = parts[i].d .. "x " .. parts[i].k:sub(1, 90) end
        print(string.format("%s [RoguelikeMode] TRYERR last 30 s (total %d): %s\n", os.date("%H:%M:%S"), RL_TRYERR_N, table.concat(t, " || ")))
    end
    ExecuteWithDelay(30000, rlTryErrSummary)
end
ExecuteWithDelay(30000, rlTryErrSummary)
local function pick2(prefix) return prefix .. (math.random(2) == 1 and "_a" or "_b") end
function rlMusicEvent(what)
    if not (ann and ann.music and rlDifficulty) then return end
    if what=="start" then
        if RL_MUSIC_STARTED_LOAD==rlLoadCount then return end
        RL_MUSIC_STARTED_LOAD=rlLoadCount
    end
    safe("music " .. what, function()
        if what ~= "stop" and rlBgmMute then rlBgmMute(true) end
        if what == "start" and not rlAudioDumped and RL_FLAGS and RL_FLAGS.diag then   -- (lua256) diag only      -- one-time: what can mute the game's own battle music?
            rlAudioDumped = true
            for _, cp in ipairs({ "/Script/AkAudio.AkGameplayStatics", "/Script/SB.SBGameUserSettings", "/Script/SB.SBSoundManager", "/Script/SB.SBAudioSubsystem" }) do
                local c = StaticFindObject(cp)
                if valid(c) then
                    local names = {}
                    pcall(function() c:ForEachFunction(function(f) local n = f:GetFName():ToString()
                        if n:find("Music") or n:find("Volume") or n:find("RTPC") or n:find("Bgm") or n:find("BGM") or n:find("State") then names[#names + 1] = n end end) end)
                    pcall(function() c:ForEachProperty(function(pr) local n = pr:GetFName():ToString()
                        if n:find("Music") or n:find("Volume") or n:find("Bgm") or n:find("BGM") then names[#names + 1] = "p:" .. n end end) end)
                    log("AUDIO " .. cp .. ": " .. table.concat(names, ", "):sub(1, 1500))
                else log("AUDIO " .. cp .. ": not found") end
            end
        end
        -- (lua107, user 10-14) OMEGA PROTOCOL plays only its own tracks: Nightmare Overdrive (d5_c) on the stage waves,
        -- Final Boss Overdrive (omega_a) for the wave-10 and wave-20 bosses
        if rlFinalChallenge and (what == "start" or what == "subboss" or what == "subdown" or what == "final") then
            local pick = (what == "subboss" or what == "final") and "omega_a" or "d5_c"
            if pick ~= ann.track then ann.music(pick, true, (what == "start" or what == "subdown") and 2500 or 1200) end
            log("MUSIC " .. what .. " (omega) -> " .. pick)
            return
        end
        if what == "start" then
            local first = pick2("d" .. rlDifficulty)
            rlMusic = { first = first, second = first:sub(-1) == "a" and first:sub(1, -2) .. "b" or first:sub(1, -2) .. "a" }
            if rlDifficulty == 5 then                       -- (v27) Nightmare Descent has a third stage track: Nightmare Overdrive
                local st = { "d5_a", "d5_b", "d5_c" }
                local i = math.random(3); local j = (i + math.random(2) - 1) % 3 + 1
                first = st[i]; rlMusic = { first = first, second = st[j] }
            end
            ann.music(first, true, 2500)
        elseif what == "subboss" then ann.music(pick2("sub"), true, 1200)
        elseif what == "subdown" then ann.music(rlMusic and rlMusic.second or pick2("d" .. rlDifficulty), true, 2500)
        elseif what == "final" then ann.music(pick2("final"), true, 1200)
        elseif what == "win" then ann.music(pick2("win"), false, 800)
        elseif what == "fail" then ann.music(pick2("fail"), false, 800)
        elseif what == "stop" then ann.musicStop(1500) end
        log("MUSIC " .. what .. " -> " .. tostring(ann.track))
    end)
end

-- (v23.2) hide our HUD while the game is paused (pause / equipment menu): poll 4x a second while a run is on
local pauseGen = 0
function rlPauseWatch()
    pauseGen = pauseGen + 1
    local gen = pauseGen
    local GSo = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    local function tick()
        if gen ~= pauseGen or not rlRunActive then return end      -- (lua70) the loop ends with the run
        ExecuteInGameThread(function()
            if gen ~= pauseGen or not rlRunActive then return end
            local p = getPawn()
            local paused = p and try(function() return GSo:IsGamePaused(p) end) == true or false
            if paused ~= (rlGamePausedNow == true) then   -- (lua279) pause / unpause: fresh live list, loops hold 1.5 s after
                if rlForceLiveRefresh then rlForceLiveRefresh() end
                if paused then rlPausedAt = os.clock() end
                if not paused then
                    rlUnpausedAt = os.clock(); rlDeathWidgetStale = true
                    rlPauseSeq = (rlPauseSeq or 0) + 1   -- (lua280 B4-b) the wave watchdog restarts its empty-arena clock on its next pass
                    -- (lua279d) time in the pause menu doesn't count toward the stuck-enemy timers (13:47:58: hidden right after a 2-min pause)
                    local d = rlPausedAt and (os.clock() - rlPausedAt) or 0
                    if d > 0 then
                        for k, t in pairs(rlLimboSince or {}) do rlLimboSince[k] = t + d end
                        for k, t in pairs(rlLimboAggroAt or {}) do rlLimboAggroAt[k] = t + d end
                        for k, t in pairs(rlLimboSeenAt or {}) do rlLimboSeenAt[k] = t + d end   -- (lua280 B4-b) the 30 s "downed recently" window
                        -- (lua280 B4-b) the clocks that decide counting, the boss gate and the win: paused time doesn't age them either
                        if rlVicHoldAt then rlVicHoldAt = rlVicHoldAt + d end
                        if rlGateOthersAt then rlGateOthersAt = rlGateOthersAt + d end
                        for k, t in pairs(rlGateCountedLimbo or {}) do rlGateCountedLimbo[k] = t + d end   -- (lua281)
                        if rlLastWaveAt then rlLastWaveAt = rlLastWaveAt + d end
                        if rlWaveCountedAt then rlWaveCountedAt = rlWaveCountedAt + d end
                        if rlLastBatchAt then rlLastBatchAt = rlLastBatchAt + d end
                        if rlLastArrivalAt then rlLastArrivalAt = rlLastArrivalAt + d end
                    end
                    log(string.format("unpaused after %.0f s: body loops hold 1.5 s, live list refreshed, stuck / wave / gate / win clocks shifted", d))
                end
            end
            rlGamePausedNow = paused                   -- (lua129) tier abilities wait while paused
            if ann and ann.setPaused then ann.setPaused(paused) end
            if hz and hz.setPaused then hz.setPaused(paused) end
            ExecuteWithDelay(250, tick)
        end)
    end
    ExecuteWithDelay(250, tick)
end

-- (v23.1) smoke + sparks + firecracker on the spawn point as a wave appears (from wave 1 on, during a run)
function rlSpawnPuff()
    -- (lua182, playtest 17:13 "wave start explosion sound happening randomly for no reason"): this fired for every new
    -- AI controller (recycled bodies, splits, re-possessions), not just waves. The arrival burst + boom now come from
    -- spread(), at the gates the wave actually uses.
    if RL_GATES and RL_GATES > 1 then return end
    if not (hz and hz.puff and rlDifficulty) or rlRunOver or wave < 1 then return end
    if os.clock() < (rlSplitQuietUntil or 0) then return end      -- (lua129) a Splitter's children, not a wave
    ExecuteWithDelay(1, function() ExecuteInGameThread(function()
        safe("spawn puff", function()
            local p = getPawn()
            if p and dist3d(p:K2_GetActorLocation(), ARENA) < ARENA_RADIUS_M then hz.puff(SPAWN) end
        end)
    end) end)
end

-- (lua100) the construction callbacks only queue the object; all work (class read, spawn puff = new Niagara
-- effects, batch) runs on the next game-thread tick. Doing it inside the construction callback crashed the game
-- (10-14: 3 crashes, EXCEPTION_ACCESS_VIOLATION in UE4SS called from the game, Lua 3 frames deep, at a wave start
-- and on the death screen). Nothing is tracked once the run is over (death / victory).
local function onNewCharacter(obj)
    do local okA, a = pcall(function() return obj:GetAddress() end); if okA and a and rlGoneAddr[a] then rlGoneAddr[a] = nil; rlNameOf[a] = nil end
        if okA and a then rlBodyLoad[a] = rlLoadCount or 0 end end   -- (lua267) a new body at a dead body's address; (lua291) built in this map load
    if not valid(obj) or not rlRunActive or rlRunOver then return end
    local cn = className(obj)
    if not isEnemyClass(cn) then
        if not seenClassLog[cn] then seenClassLog[cn] = true; log("character class (not an enemy): " .. cn) end
        return
    end
    if #batch == 0 then rlSpawnPuff() end
    batch[#batch + 1] = obj
    registry[obj:GetAddress()] = obj
    rlBodyAddr[obj:GetAddress()] = true
    if liveMap then liveMap[obj:GetAddress()] = true end   -- (lua118) a body built after the last live-list refresh is alive:
                                                          -- with the 12 s cache (lua112) new wave-19 bodies were treated as gone -> wave 18 stalled
    armBatch()
end
-- (lua281b, D2 test 1 17:32: no wave was ever counted - the recon "stage boss start" X 87379 Y -69212 was the Behemoth AFTER it
-- had walked its entrance path, not the spawn point, so onSpawnPoint() (3 m) never matched and nothing was counted, spread or
-- told where Eve is). Arenas with calibrate = true learn the real spawn point: the first enemy that appears on the arena floor
-- (the starter, placed by the game on the spawn point) sets SPAWN. Logged as SPAWN CALIBRATED.
function rlSpawnCalibrate(lc)
    rlSpawnCalibrated = nil
    if not (rlArena and rlArena.calibrate) then return end
    local t0 = os.clock()
    local function tick()
        if (rlLoadCount or 0) ~= lc or rlSpawnCalibrated or not rlRunActive or rlRunOver then return end
        if os.clock() - t0 > 240 then log("SPAWN CALIBRATE: no enemy seen on the arena floor in 240 s - spawn point left at the profile value"); return end
        ExecuteInGameThread(function() safe("spawn calibrate", function()
            if (rlLoadCount or 0) ~= lc or rlSpawnCalibrated then return end
            for _, c in pairs(registry) do
                if valid(c) and rlHid(c) ~= true and isEnemyClass(className(c) or "") and not bossDef(c)
                   and try(function() return c.bHidden end) ~= true then
                    local l = try(function() return c:K2_GetActorLocation() end)
                    if l then
                        local ref = ARENA
                        if rlArena and rlArena.recon and not rlArena.measured then        -- (lua282; lua290: not once measured) recon arena: no centre yet -> near Eve, never the pool at 0,0,0
                            local p = getPawn(); ref = p and try(function() return p:K2_GetActorLocation() end)
                            if math.abs(l.X) < 500 and math.abs(l.Y) < 500 then ref = nil end
                        end
                        local dxy = ref and math.sqrt((l.X - ref.X) ^ 2 + (l.Y - ref.Y) ^ 2) / 100 or 1e9
                        if dxy < (rlArena and rlArena.recon and 80 or 40) and ref and math.abs(l.Z - ref.Z) < 800 then
                            log(string.format("SPAWN CALIBRATED: %s at X=%.0f Y=%.0f Z=%.0f (%.1f m from the centre; profile had X=%.0f Y=%.0f Z=%.0f)",
                                className(c), l.X, l.Y, l.Z, dxy, SPAWN.X, SPAWN.Y, SPAWN.Z))
                            SPAWN.X, SPAWN.Y, SPAWN.Z = l.X, l.Y, l.Z
                            if rlArena and rlArena.recon and not rlArena.measured then ARENA.X, ARENA.Y, ARENA.Z = l.X, l.Y, l.Z; log("SPAWN CALIBRATED (recon arena): arena centre set to the spawn point too") end
                            rlSpawnCalibrated = true
                            if batch and #batch > 0 and armBatch then armBatch() end
                            return
                        end
                    end
                end
            end
        end) end)
        ExecuteWithDelay(200, tick)
    end
    ExecuteWithDelay(200, tick)
end
NotifyOnNewObject("/Script/SB.SBCharacter", function(obj)
    if not rlRunActive or rlRunOver then return end              -- (lua70) story play: not even a class-name read
    local lc = rlLoadCount                                       -- (lua291) built before a map load started: belongs to the old map
    ExecuteInGameThread(function() safe("new character", function() if rlLoadCount == lc then onNewCharacter(obj) end end) end)
end)

-- Recycled enemies are not rebuilt, but each spawn gets a fresh AI controller (testing this theory):
-- any new AI controller also triggers a batch check, which picks up recycled bodies on the spawn point.
local aiSeen = 0
NotifyOnNewObject("/Script/AIModule.AIController", function(obj)
    if not rlRunActive or rlRunOver then return end              -- (lua70) story play: nothing to do
    aiSeen = aiSeen + 1
    ExecuteInGameThread(function() safe("new controller", function()     -- (lua100) deferred, see above
        if not rlRunActive or rlRunOver then return end
        if #batch == 0 then rlSpawnPuff() end         -- recycled bodies get a new controller, not a new body
        armBatch()
    end) end)
end)

-------------------------------------------------------------------------------
-- intro cutscene fast-forward
-------------------------------------------------------------------------------
-- (v17.7) "Revive" on the death screen puts Eve back outside the chamber and replays the arena's reset
-- sequences, but our starter enemy (spawned once on entry) does not come back, so the waves never restart.
-- Detect that reset and start the run over: respawn the starter (its death starts wave 2 as usual).
local REVIVE_MATCH = "Chamber_Phase_Battle_Mann"
local STARTER_SPAWN = "Xion_Boss_Mann_E_CharS_001"
function onArenaReset()
    if not rlDifficulty or bossWaveNow() == 0 then return end
    -- (online) a down player gets no revive here: the game's Revive button is hidden (SBO's revive is a respawn)
    local was = bossWaveNow()
    -- (lua488 P2) an SBO run: the run failed (once: the death screen may have failed it) and SBO's reload brings EVE
    -- back. No FinishExistBossChallenge: it leads to the title.
    if rlSboRun then
        log(string.format("arena reset after a revive (was on wave %d) -> SBO mode: the run failed, SBO brings EVE back", was))
        if not rlRunOver then rlRunFailed("revive", "Returning to Stellar Blade Online") end
        rlResetRun("revive")
        return
    end
    log(string.format("arena reset after a revive (was on wave %d) -> Survival is one life: leaving the challenge", was))
    rlResetRun("revive")
    if ann then ann.splash("PROTOCOL FAILED", "Reached wave " .. was .. " / " .. WAVES_TO_WIN, { 1.0, 0.15, 0.10 }, 3.0) end
    ExecuteWithDelay(2500, function() ExecuteInGameThread(function() safe("exit after revive", function()
        local d = (rlGetDeadW and rlGetDeadW()) or (rlFindDeathScreen and rlFindDeathScreen())
        if d and not valid(d) then d = rlFindDeathScreen and rlFindDeathScreen() end
        if valid(d) then
            log("calling death screen FinishExistBossChallenge")
            d:FinishExistBossChallenge()
        else
            log("no death screen widget to exit through")
        end
    end) end) end)
end

-- (lua284) "GET READY TO FIGHT" + wave 1's release, run by the arena intro or by the arena load-in (whichever comes first)
-- (lua457) co-op phase 2 research: a puppet Eve out of SkeletalMeshActors (debugflag coopprobe)
function rlCoopPuppetProbe()
    local pawn = getPawn(); if not valid(pawn) then log("COOPPROBE: no pawn"); return end
    local gs = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    local w = try(function() return pawn:GetWorld() end)
    local smaCls = StaticFindObject("/Script/Engine.SkeletalMeshActor")
    local smcCls = StaticFindObject("/Script/Engine.SkeletalMeshComponent")
    if not (gs and w and valid(smaCls) and valid(smcCls)) then log("COOPPROBE: classes missing"); return end
    local comps, seen = {}, {}
    local function addTree(c, depth)   -- (lua458) Eve.Mesh and the skeletal meshes attached under it (suit, hair ...)
        if not (c and valid(c)) or depth > 3 then return end
        local a = try(function() return c:GetAddress() end) or tostring(c)
        if seen[a] then return end
        seen[a] = true
        local cn = try(function() return c:GetClass():GetFName():ToString() end) or ""
        if #comps >= 6 then return end   -- (lua461) the 7th entry crashed the game when read
        if cn:find("SkeletalMeshComponent") then comps[#comps + 1] = c end
        pcall(function() c.AttachChildren:ForEach(function(_, e) addTree(e:get(), depth + 1) end) end)
    end
    addTree(try(function() return pawn.Mesh end), 0)
    log("COOPPROBE: Eve has " .. #comps .. " skeletal mesh components")
    local e = pawn:K2_GetActorLocation()
    local parts = {}
    for i, src in ipairs(comps) do
        local mesh = try(function() return src.SkeletalMesh end)
        local mname = mesh and try(function() return mesh:GetFName():ToString() end) or "none"
        log(string.format("COOPPROBE part %d: mesh %s | component %s (%s)", i, mname, try(function() return src:GetFName():ToString() end) or "?",
            try(function() return src:GetClass():GetFName():ToString() end) or "?"))
        if i <= 6 and mesh and valid(mesh) then
            local xf = { Rotation = { X = 0.0, Y = 0.0, Z = 0.0, W = 1.0 }, Translation = { X = e.X, Y = e.Y + 300, Z = e.Z }, Scale3D = { X = 1.0, Y = 1.0, Z = 1.0 } }
            local a
            local okS, errS = pcall(function() a = gs:BeginDeferredActorSpawnFromClass(w, smaCls, xf, 1, nil); if a and valid(a) then gs:FinishSpawningActor(a, xf) end end)
            if okS and a and valid(a) then
                local c = try(function() return a.SkeletalMeshComponent end)
                local okM = c and pcall(function() c:SetSkeletalMesh(mesh, false) end)
                local okP
                if i == 1 then okP = "own anim (lua464)"
                else
                    local body = parts[1] and try(function() return parts[1].a.SkeletalMeshComponent end)
                    okP = c and body and pcall(function() c:SetMasterPoseComponent(body, false) end)   -- (lua464) follow the PUPPET body
                end
                parts[#parts + 1] = { a = a, src = src }
                log(string.format("COOPPROBE part %d (%s): spawned, mesh %s, pose follow %s", i, mname, tostring(okM), tostring(okP)))
            else log(string.format("COOPPROBE part %d (%s): spawn failed %s", i, mname, tostring(errS))) end
        end
    end
    log("COOPPROBE: parts loop done, " .. #parts .. " built")
    if #parts == 0 then return end
    rlCoopPuppet = parts
    -- (lua464) Eve's loaded sequences: idle / run candidates
    local idleA, runA, idleScore, runScore = nil, nil, 0, 0
    pcall(function()
        local all = FindAllOf("AnimSequence") or {}
        local names, nEve = {}, 0
        for _, s in ipairs(all) do
            local fn = try(function() return s:GetFullName() end) or ""
            if fn:find("CH_P_EVE", 1, true) or fn:find("/PC/", 1, true) then
                nEve = nEve + 1
                if not rlAnimNamesLogged then   -- (lua466) the locomotion candidates, full paths, once per session
                    local lw = fn:lower()
                    if lw:find("idle") or lw:find("run") or lw:find("jog") or lw:find("walk") or lw:find("sprint") then
                        rlAnimNameBuf = (rlAnimNameBuf or "") .. (fn:match("%s(/.*)$") or fn) .. " ; "
                        if #rlAnimNameBuf > 900 then log("ANIMNAMES " .. rlAnimNameBuf); rlAnimNameBuf = "" end
                    end
                end
                local short = fn:match("([^/%.]+)$") or fn
                if #names < 40 then names[#names + 1] = short end
                local low = short:lower()
                local skip = low:find("acc") or low:find("wall") or low:find("fly") or low:find("swim") or low:find("facial") or low:find("ledge") or low:find("fish")
                    or low:find("potion") or low:find("lockon") or low:find("proto") or low:find("climb") or low:find("battle")
                if not skip then   -- (lua465) plain locomotion only; the best-named one wins
                    local iscore = (low:find("idle") and 1 or 0) + ((low:find("^eve_idle") or low:find("_idle$") or low:find("idle_01")) and 2 or 0)
                    local rscore = ((low:find("run") or low:find("jog")) and 1 or 0) + ((low:find("run_f") or low:find("jog_f") or low:find("run_loop") or low:find("run_01")) and 2 or 0)
                    if low:find("start") or low:find("stop") or low:find("end") or low:find("turn") then rscore = 0 end
                    if iscore > 0 and iscore > (idleScore or 0) then idleA, idleScore = s, iscore end
                    if rscore > 0 and rscore > (runScore or 0) then runA, runScore = s, rscore end
                end
            end
        end
        if not rlAnimNamesLogged then rlAnimNamesLogged = true; if rlAnimNameBuf and rlAnimNameBuf ~= "" then log("ANIMNAMES " .. rlAnimNameBuf) end; rlAnimNameBuf = nil end
        log(string.format("ANIMLIST: %d AnimSequences loaded, %d of Eve's | idle %s | run %s | first: %s", #all, nEve,
            idleA and (try(function() return idleA:GetFName():ToString() end) or "?") or "none", runA and (try(function() return runA:GetFName():ToString() end) or "?") or "none",
            table.concat(names, ", ")))
    end)
    local puppetBody = try(function() return parts[1].a.SkeletalMeshComponent end)
    local playing = nil
    local function playLoop(seq, tag)
        if not (seq and puppetBody) or playing == tag then return end
        local ok, err = pcall(function() puppetBody:PlayAnimation(seq, true) end)
        playing = tag
        log("COOPPROBE anim: puppet plays " .. tag .. " -> " .. tostring(ok) .. (ok and "" or (" " .. tostring(err))))
    end
    -- (lua467) Eve's own locomotion loops by exact path; the scored picks above are only the fallback
    local P = "/Game/Art/Character/PC/CH_P_EVE_01/Animation/"
    local LOCO = { idle = P .. "Proto_Idle.proto_Idle", walk = P .. "Proto_Walk.Proto_Walk", jog = P .. "Proto_Jog.Proto_Jog",
        run = P .. "Proto_Run.Proto_Run", sprint = P .. "Proto_Sprint_Run.Proto_Sprint_Run", air = P .. "proto_Fall_sprint.proto_Fall_sprint" }
    local seqs, found = {}, {}
    for k, path in pairs(LOCO) do
        local s = StaticFindObject(path)
        if s and valid(s) then seqs[k] = s; found[#found + 1] = k end
    end
    seqs.idle = seqs.idle or idleA; seqs.run = seqs.run or runA
    log("COOPPROBE anim: locomotion loops found: " .. table.concat(found, ", "))
    playLoop(seqs.idle, "idle")
    rlCoopPuppetAnim = function(speed, state)
        local st = state
        if not (st and seqs[st]) then
            local v = speed or 0
            st = (v < 40 and "idle") or (v < 180 and "walk") or (v < 420 and "jog") or (v < 650 and "run") or "sprint"
            if not seqs[st] then st = v < 40 and "idle" or "run" end
        end
        playLoop(seqs[st] or seqs.idle, st)
    end
    -- (lua463) ANIMPROBE: what drives Eve's pose right now
    do
        local lcA, k, lastM = rlLoadCount, 0, nil
        local function aprobe()
            k = k + 1
            if k > 90 or lcA ~= rlLoadCount or not rlRunActive or rlRunOver then return end
            ExecuteInGameThread(function() safe("animprobe", function()
                local p0 = getPawn(); if not valid(p0) then return end
                local mesh = try(function() return p0.Mesh end)
                local ai = mesh and try(function() return mesh:GetAnimInstance() end)
                local aicls = ai and valid(ai) and try(function() return ai:GetClass():GetFullName() end) or "none"
                local mont = ai and valid(ai) and try(function() return ai:GetCurrentActiveMontage() end)
                local mname = mont and valid(mont) and try(function() return mont:GetFullName() end) or "-"
                local mpos = (mont and valid(mont)) and try(function() return ai:Montage_GetPosition(mont) end) or nil
                local v = try(function() return p0:GetVelocity() end)
                local spd = v and math.sqrt((v.X or 0) ^ 2 + (v.Y or 0) ^ 2) or -1
                local mm = try(function() return p0.CharacterMovement.MovementMode end)
                if k == 1 or k % 10 == 0 or mname ~= lastM then
                    log(string.format("ANIMPROBE t=%ds anim %s | montage %s %s | speed %.0f cm/s | move mode %s", k, aicls:sub(1, 120), mname:sub(1, 140),
                        mpos and string.format("@%.2f", mpos) or "", spd, tostring(mm)))
                end
                lastM = mname
            end) end)
            ExecuteWithDelay(1000, aprobe)
        end
        aprobe()
    end
    -- (lua462) the partner's position stream: 'pe <x> <y> <z> <yaw> <clock>' on the unreliable channel
    rlCoopPE = nil; rlCoopPEsent, rlCoopPErecv, rlCoopPErtt = 0, 0, nil
    if rlCoop then
        rlCoop.onMessage = function(m)
            local x, y, z, yaw, ck = tostring(m.text or ""):match("^pe (%S+) (%S+) (%S+) (%S+) (%S+)")
            local stw = tostring(m.text or ""):match("^pe %S+ %S+ %S+ %S+ %S+ (%a+)")   -- (lua467) the sender's state word
            if x then
                local prev = rlCoopPE
                rlCoopPE = { X = tonumber(x), Y = tonumber(y), Z = tonumber(z), Yaw = tonumber(yaw), at = os.clock(), state = stw }
                if prev and rlCoopPE.at > prev.at then   -- (lua464) the partner's speed, cm/s
                    rlCoopPE.speed = math.sqrt((rlCoopPE.X - prev.X) ^ 2 + (rlCoopPE.Y - prev.Y) ^ 2) / (rlCoopPE.at - prev.at)
                    if rlCoopPuppetAnim then pcall(rlCoopPuppetAnim, rlCoopPE.speed, rlCoopPE.state) end
                end
                rlCoopPErecv = rlCoopPErecv + 1
                local c0 = tonumber(ck); if c0 then rlCoopPErtt = os.clock() - c0 end
            end
        end
    end
    local lc, n = rlLoadCount, 0
    local function tick()
        if lc ~= rlLoadCount or not rlRunActive or rlRunOver or rlVictory or rlLoadInProgress or rlCoopPuppet ~= parts then   -- (lua465) + victory / map load
            for _, p in ipairs(parts) do pcall(function() if valid(p.a) then p.a:K2_DestroyActor() end end) end
            rlCoopPuppetAnim = nil   -- (lua464) never touch a destroyed puppet
            log("COOPPROBE: puppet removed (run over / map change)")
            if rlCoopPuppet == parts then rlCoopPuppet = nil end
            return
        end
        ExecuteInGameThread(function() pcall(function()
            local p0 = getPawn(); if not valid(p0) then return end
            local l, r = p0:K2_GetActorLocation(), p0:K2_GetActorRotation()
            local yaw = math.rad(r.Yaw or 0)
            local dx, dy = -math.sin(yaw) * 300, math.cos(yaw) * 300   -- 3 m to Eve's right
            -- (lua462) send our body's place; use the partner's newest place when one arrived in the last second
            local linked = rlCoop and rlCoop.linked and rlCoop.linked()
            local bodyL = parts[1].src:K2_GetComponentLocation(); local bodyR = parts[1].src:K2_GetComponentRotation()
            if linked and n % 2 == 0 and rlCoop.sendFast then
                local v0 = try(function() return p0:GetVelocity() end); local sp0 = v0 and math.sqrt((v0.X or 0) ^ 2 + (v0.Y or 0) ^ 2) or 0
                local mm0 = try(function() return p0.CharacterMovement.MovementMode end)
                local st0 = (mm0 == 3 and "air") or (sp0 < 40 and "idle") or (sp0 < 180 and "walk") or (sp0 < 420 and "jog") or (sp0 < 650 and "run") or "sprint"
                if rlCoop.sendFast(string.format("pe %.0f %.0f %.0f %.1f %.3f %s", bodyL.X, bodyL.Y, bodyL.Z, bodyR.Yaw or 0, os.clock(), st0)) then rlCoopPEsent = rlCoopPEsent + 1 end
            end
            local pe = rlCoopPE and os.clock() - rlCoopPE.at < 1.0 and rlCoopPE or nil
            -- (lua485) players: the partner Eve only shows while linked (a solo run, or a partner who left, shows nothing)
            local showP = linked or (RL_FLAGS and RL_FLAGS.coopprobe) and true or false
            if showP ~= rlCoopPuppetShown then
                rlCoopPuppetShown = showP
                for _, p in ipairs(parts) do pcall(function() if valid(p.a) then p.a:SetActorHiddenInGame(not showP) end end) end
                log("CO-OP: partner Eve " .. (showP and "shown" or "hidden (no partner linked)"))
            end
            for _, p in ipairs(parts) do
                if valid(p.a) then
                    local ml = p.src:K2_GetComponentLocation(); local mr = p.src:K2_GetComponentRotation()   -- the mesh's own world place (feet, mesh yaw)
                    if pe then   -- the part keeps its offset from the body; the body goes where the partner is
                        ml = { X = pe.X + (ml.X - bodyL.X), Y = pe.Y + (ml.Y - bodyL.Y), Z = pe.Z + (ml.Z - bodyL.Z) }
                        mr = { Pitch = mr.Pitch, Yaw = (pe.Yaw or 0) + ((mr.Yaw or 0) - (bodyR.Yaw or 0)), Roll = mr.Roll }
                    end
                    p.a:K2_SetActorLocation({ X = ml.X + dx, Y = ml.Y + dy, Z = ml.Z }, false, {}, true)
                    p.a:K2_SetActorRotation(mr, true)
                end
            end
            if n % 200 == 1 then
                log(string.format("COOPPROBE net: linked %s | pe sent %d, received %d | newest %s | round trip %s", tostring(linked), rlCoopPEsent, rlCoopPErecv,
                    rlCoopPE and string.format("%.2f s old", os.clock() - rlCoopPE.at) or "none", rlCoopPErtt and string.format("%.0f ms", rlCoopPErtt * 1000) or "?"))
            end
            n = n + 1
            if n % 200 == 1 then
                local pl = valid(parts[1].a) and parts[1].a:K2_GetActorLocation()
                log(string.format("COOPPROBE alive: %d parts, %.1f m from Eve", #parts, pl and dist3d(pl, l) or -1))
            end
        end) end)
        ExecuteWithDelay(50, tick)
    end
    tick()
end
function rlGetReady(why)
    if rlGetReadyLc == (rlLoadCount or 0) then return end
    rlGetReadyLc = rlLoadCount or 0
    if rlRaidLive() then safe("raid start", rlRaidBegin) end   -- (lua491) EVE is in the arena: the final boss alone
    rlWave1HoldUntil = os.clock() + 2.6                 -- (lua285) wave 1 is counted only after the GET READY splash
    if not (ann and rlDifficulty) then return end
    getReadyAt = os.clock()
    log("GET READY (" .. tostring(why) .. ")")
    -- (lua485) the partner Eve for players: built whenever two players are linked (coopprobe still forces it for tests)
    local coopLinked = rlCoop and rlCoop.linked and rlCoop.linked()
    -- (lua488 P3) SBO mode (coopmenu v17 sets rlCoopSbo): no partner Eve. The partner is not seen in the arena (plan decision).
    if coopLinked and rlCoopSbo then log("CO-OP: partner Eve off (SBO mode)"); coopLinked = false end
    if ((RL_FLAGS and RL_FLAGS.coopprobe) or coopLinked) and not AT_BOSSCYCLE then
        log("CO-OP: partner Eve will be built (" .. (coopLinked and "linked" or "coopprobe") .. ")")
        ExecuteWithDelay(3000, function() ExecuteInGameThread(function() safe("coopprobe", function() rlCoopPuppetProbe() end) end) end)
    end
    ExecuteWithDelay(250, function()
        ExecuteInGameThread(function()
            safe("get ready", function()
                ann.say("@intro")
                if ann.intro then ann.intro("GET READY TO FIGHT", "SURVIVAL PROTOCOL  //  " .. DIFFICULTIES[rlDifficulty].name:upper(), { 1.0, 0.78, 0.15 }, 3.0)
                else ann.splash("GET READY TO FIGHT!", DIFFICULTIES[rlDifficulty].name, { 1.0, 0.78, 0.15 }, 2.5) end
            end)
            local p = pendingWave1
            if p then
                pendingWave1 = nil
                ExecuteWithDelay(2800, function() ExecuteInGameThread(p) end)
            end
        end)
    end)
end
-- (lua284, Schizo 10-24 06:55 "each difficulty should just load in to the arena - you shouldn't have to run there; mask the
-- transition with a full screen stylized now loading image"): ARENA LOAD-IN. From the map load a per-tier loading screen
-- (spmenu M.loading) covers everything; Eve is put on the arena floor at the profile's start spot (re-placed until she stays
-- there 0.8 s - the game may still move her to its own start point), then the screen fades and GET READY plays. Arenas
-- without a start spot (recon) only get the screen. The vanilla entrance cutscene is skipped (its trigger is on the way in);
-- if it plays anyway it is sped up under the screen, and a later one only sped up.
-- (lua285) the game's own load (its loading movie / black) still runs ~5 s after ClientRestart and puts Eve on its own
-- player start at its end (test 10-24: 07:33:46 restart, Eve back on the ramp by 07:33:51): our screen stays 8 s minimum
RL_LOADIN_MIN_S = 8.0
function rlArenaLoadIn(lc)
    local A = rlArena; if not A then return end
    rlLoadInActive = true
    local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
    local D = DIFFICULTIES[math.min(d, #DIFFICULTIES)]
    local info = { d = d, name = rlFinalChallenge and "OMEGA PROTOCOL" or (D and D.name or "?"), arena = A.name,
        color = (TIERS[math.min(d, 6)] or TIERS[1]).color }
    if menu and menu.loading then local ok, e = pcall(menu.loading, true, info); if not ok then log("ARENA LOAD-IN: loading screen failed: " .. tostring(e)) end end
    -- (lua285, test 10-24 07:33: the screen came down 1.4 s after the map load, while the game was still showing its own
    -- loading / fade - Schizo saw black - and the game then put Eve back on its own start point on the ramp, 54 m out)
    -- the screen now stays at least RL_LOADIN_MIN_S, Eve is re-placed whenever she is not on the spot, and only 1.5 s of
    -- standing still on the spot after that minimum ends it. Wave 1 is not counted before GET READY has played.
    rlWave1HoldUntil = os.clock() + 30
    -- nothing can hurt Eve while she is behind the screen (wave 1's bodies may already be up); back on after GET READY
    -- (lua288) set from the first load-in tick (0.25 s later), never inside ClientRestart itself (see the exit crash above)
    local t0, stableAt, tries, done = os.clock(), nil, 0, false
    local shielded = false
    local function finish(why)
        if done then return end
        done = true; rlLoadInActive = false
        rlIntroDoneLc = rlLoadCount or 0                       -- a later arena intro is skipped
        if hz and hz.ppRescan then safe("pp rescan", hz.ppRescan) end
        local pc = rlGetPC()                                   -- (lua285) no game fade-to-black left behind our screen
        if valid(pc) then pcall(function() local cm = pc.PlayerCameraManager; if valid(cm) then cm:StopCameraFade() end end) end
        if menu and menu.loading then pcall(menu.loading, false) end
        log(string.format("ARENA LOAD-IN: %s after %.1f s (%d placements)", why, os.clock() - t0, tries))
        rlCoopArenaLc = rlLoadCount                            -- (lua392) co-op: Eve is on the arena floor
        rlWave1HoldUntil = os.clock() + 30                     -- released by GET READY
        -- (lua384, Schizo 10-31 14:54 "D4 drops Eve in already hurt"): full HP at the start of every run (on the floor, and
        -- again just after the damage shield comes off, for a landing that hurt late)
        safe("load-in heal", function() runZoneEvent(HEAL_EVENT[1], HEAL_EVENT[2]) end)
        ExecuteWithDelay(3800, function() ExecuteInGameThread(function()
            pcall(function() local p1 = getPawn(); if valid(p1) then p1.bCanBeDamaged = true end end)
        end) end)
        ExecuteWithDelay(4300, function() ExecuteInGameThread(function()
            if (rlLoadCount or 0) == lc and rlRunActive and not rlRunOver then
                safe("load-in heal", function() runZoneEvent(HEAL_EVENT[1], HEAL_EVENT[2]); log("ARENA LOAD-IN: Eve healed to full (start of run)") end)
            end
        end) end)
        ExecuteWithDelay(500, function() ExecuteInGameThread(function() if (rlLoadCount or 0) == lc then rlGetReady("arena load-in") end end) end)
    end
    local function tick()
        if done then return end
        if (rlLoadCount or 0) ~= lc or not rlRunActive or rlRunOver then
            done = true; rlLoadInActive = false; if menu and menu.loading then pcall(menu.loading, false) end; return
        end
        ExecuteInGameThread(function() safe("arena load-in", function()
            if done or (rlLoadCount or 0) ~= lc then return end
            if os.clock() - t0 > 24 then finish("timeout"); return end
            local p = getPawn()
            local l = p and try(function() return p:K2_GetActorLocation() end)
            if not l then ExecuteWithDelay(250, tick); return end
            if not shielded then shielded = true; pcall(function() p.bCanBeDamaged = false end)
                if A.recon then log(string.format("RECON start: Eve placed by the stage at X=%.0f Y=%.0f Z=%.0f", l.X, l.Y, l.Z)) end end
            local S = A.start
            if not S then
                if os.clock() - t0 > (RL_LOADIN_MIN_S or 6.0) then finish("no start spot (recon arena): screen only") else ExecuteWithDelay(250, tick) end
                return
            end
            local dd = math.sqrt((l.X - S.X) ^ 2 + (l.Y - S.Y) ^ 2) / 100
            if dd < 2.5 then
                stableAt = stableAt or os.clock()
                -- (lua286) 2 s still (test 10-24 08:25: the game moved Eve again at 3.4 s and 7.0 s)
                if os.clock() - t0 >= (RL_LOADIN_MIN_S or 6.0) and os.clock() - stableAt >= 2.0 then finish("Eve on the arena floor"); return end
            else
                stableAt = nil; tries = tries + 1
                if tries <= 40 then
                    pcall(function() p:K2_TeleportTo({ X = S.X, Y = S.Y, Z = S.Z }, { Pitch = 0.0, Yaw = S.yaw, Roll = 0.0 }) end)
                    local pc = rlGetPC(); if valid(pc) then pcall(function() pc:SetControlRotation({ Pitch = -8.0, Yaw = S.yaw, Roll = 0.0 }) end) end
                    if tries <= 3 or tries % 10 == 0 then log(string.format("ARENA LOAD-IN: Eve %.0f m from the start spot at %.1f s -> placed (try %d)", dd, os.clock() - t0, tries)) end
                else finish("Eve could not be placed (left where the game put her)"); return end
            end
            ExecuteWithDelay(250, tick)
        end) end)
    end
    ExecuteWithDelay(250, tick)
end
local function checkSequence(player, tag)
    if not rlRunActive then return end              -- (lua70) story cutscenes are never touched (no 20x skip)
    if not valid(player) then return end
    local seq = try(function() return player.Sequence end)
    local name = (seq and valid(seq)) and seq:GetFName():ToString() or "?"
    log(string.format("cutscene %s: %s (%s)", tag, name, className(player)))
    if name:find((rlArena and rlArena.revive) or REVIVE_MATCH) then safe("arena reset", onArenaReset) end
    -- (v27) "Exit to Main Menu" from a run plays the title intro without our LoadMap pre-hook firing first: stop
    -- every run loop right away (the auto-test kept pulling bodies of the dying map and the game crashed)
    if (name:find("Menu_Start") or name:find("UIStudio")) and not rlTitleSeqConfirmed then
        -- (lua127) the PAUSE menu plays this same sequence (10-14 07:04: opening it ended the run - splashes gone).
        -- Only a real exit to the title stops the run: check 0.5 s later whether the game is paused (pause menu).
        ExecuteWithDelay(500, function() ExecuteInGameThread(function() safe("title or pause", function()
            if not rlRunActive then return end
            local p = getPawn()
            local GSo = StaticFindObject("/Script/Engine.Default__GameplayStatics")
            local paused = p and valid(p) and try(function() return GSo:IsGamePaused(p) end) == true
            if paused then log("pause menu opened (" .. name .. "): the run goes on"); return end
            rlTitleSeqConfirmed = true
            checkSequence(player, tag)
            rlTitleSeqConfirmed = nil
        end) end) end)
    elseif name:find("Menu_Start") or name:find("UIStudio") then
        log("title sequence started: stopping all run loops")
        rlRunOver = true
        rlQuiesce("title")
        rlRunActive = false                         -- (lua70) back at the title: the run is over
        safe("stop loops", function() if rlStopRunLoops then rlStopRunLoops() end end)
        if hz and hz.forget then safe("hz forget", hz.forget) end
        if ann and ann.forget then safe("ann forget", ann.forget) end
    end
    if name:find(INTRO_MATCH) and rlIntroDoneLc == (rlLoadCount or 0) then
        -- (lua281c, D2 test 2 17:45:36: the Behemoth arena's entrance cutscene replayed at wave 5 - its trigger sits on the ramp - and
        -- "GET READY TO FIGHT" played again mid-run) a second intro in the same run is only sped up: no blackout, no announcer
        safe("intro speed", function() player:SetPlayRate(RL_SKIP_RATE) end)
        log(string.format("  -> intro replay mid-run: skipped at %.0fx (no blackout / Get Ready)", RL_SKIP_RATE))
        if rlIntroReplayGuard then safe("intro replay guard", function() rlIntroReplayGuard(name) end) end
    elseif not name:find(INTRO_MATCH) and rlSeqIsSkip(name) then
        safe("seq skip", function() player:SetPlayRate(RL_SKIP_RATE) end)
        log(string.format("  -> arena cutscene during the run: skipped at %.0fx", RL_SKIP_RATE))
    elseif name:find(INTRO_MATCH) then
        rlIntroDoneLc = rlLoadCount or 0
        if hz and hz.ppRescan then safe("pp rescan", hz.ppRescan) end     -- (lua127) behind the blackout: the arena's volumes are loaded now
        safe("intro speed", function() player:SetPlayRate(INTRO_RATE) end)
        local pc = rlGetPC()
        local cam = valid(pc) and pc.PlayerCameraManager or nil
        local black = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }
        if valid(cam) then
            safe("intro fade out", function() cam:StartCameraFade(1.0, 1.0, 0.0, black, true, true) end)
            ExecuteWithDelay(INTRO_BLACKOUT_MS, function()
                ExecuteInGameThread(function()
                    safe("intro fade in", function() if valid(cam) then cam:StartCameraFade(1.0, 0.0, 0.6, black, true, false) end end)
                end)
            end)
        end
        if not rlLoadInActive then rlGetReady("arena intro") end      -- (lua284) under the loading screen the load-in does it
        log(string.format("  -> intro at %.0fx behind a %.1fs blackout", INTRO_RATE, INTRO_BLACKOUT_MS / 1000))
    end
end

NotifyOnNewObject("/Script/MovieScene.MovieSceneSequencePlayer", function(obj)
    if not rlRunActive then return end
    -- (lua285) an early speed-up one tick after the player is built (the 150 ms check below can be 150 ms of visible
    -- cutscene); the check sets the rate again in case the game's own setup reset it
    ExecuteWithDelay(16, function()
        ExecuteInGameThread(function() pcall(function()
            if not (rlRunActive and valid(obj)) then return end
            local seq = obj.Sequence
            local nm = (seq and valid(seq)) and seq:GetFName():ToString() or ""
            if nm ~= "" and rlSeqIsSkip(nm) then obj:SetPlayRate(RL_SKIP_RATE) end
        end) end)
    end)
    -- (lua100) runs on after death too (Revive replays the arena sequences)              -- (lua70) story play: no sequence checks at all
    ExecuteWithDelay(150, function()
        ExecuteInGameThread(function() safe("sequence check", function() checkSequence(obj, "started") end) end)
    end)
end)

-------------------------------------------------------------------------------
-- menu recon (for the title-menu entry). Watching widgets as they are built crashes this game, so instead:
-- a few seconds after each map load, scan the loaded widget CLASSES once (classes stay loaded) and log new ones.
-------------------------------------------------------------------------------
local seenWidget = {}
local RECON_MATCH = { "Lobby", "Title", "BossChallenge", "Challenge", "Menu", "Popup", "Result", "Trial" }
local function reconScan(tag)
    -- read live widgets only at this moment (never later), log each new menu class once
    local n, new = 0, 0
    for _, w in ipairs(FindAllOf("UserWidget") or {}) do
        n = n + 1
        local cls = w:GetClass()
        local cn = cls:GetFName():ToString()
        if not seenWidget[cn] then
            seenWidget[cn] = true
            for _, m in ipairs(RECON_MATCH) do
                if cn:find(m) then
                    new = new + 1
                    local fns = {}
                    try(function() cls:ForEachFunction(function(f) fns[#fns + 1] = f:GetFName():ToString() end) end)
                    log(string.format("UI %s | %s | funcs: %s", cn, w:GetFullName(), table.concat(fns, ", ")))
                    break
                end
            end
        end
    end
    if new > 0 then log(string.format("recon (%s): %d widgets alive, %d new menu classes logged", tag, n, new)) end
end

local reconRunning = false
local function reconBurst(tag)
    -- recon only: scan every 4 s for 3 minutes after a map load (title menu, boss challenge screens)
    if reconRunning then return end
    reconRunning = true
    local left = 45
    local function step()
        ExecuteInGameThread(function() safe("recon", function() reconScan(tag) end) end)
        left = left - 1
        if left > 0 then ExecuteWithDelay(4000, step) else reconRunning = false; log("recon burst finished") end
    end
    ExecuteWithDelay(3000, step)
end
-- recon finished 2026-10-11 (title + boss challenge classes captured); scans removed: they crash during map loads

-- death screen during a run: hide our splash/counter (they would sit on top of "YOU DIED").
-- The death widget's class is only loaded in the arena, so this is retried on every map load.

-- (v17.5) The death widget is built once at map load and only shown when Eve dies, so its Construct never
-- fires at death. Instead, during a run, check once a second whether it is on screen.
-- (v18.1) The death screen is a child of the main HUD (WB_MainHUD_Master_C.WB_MainHUD_Dead); it is shown and
-- hidden, never rebuilt. During a run, check once a second whether it is visible.
local deadW, deadVisible, deadSearchAt, runOver = nil, nil, -100, false
local function widgetTexts(w, out, depth)
    depth = depth or 0
    if depth > 6 or not valid(w) then return end
    if className(w) == "TextBlock" then out[#out + 1] = { tb = w, text = try(function() return w:GetText():ToString() end) or "" } end
    local root = try(function() return w.WidgetTree.RootWidget end)
    if root and valid(root) then widgetTexts(root, out, depth + 1) end
    local n = (isPanel(w) and try(function() return w:GetChildrenCount() end) or nil)
    if n and n > 0 then for i = 0, n - 1 do widgetTexts(try(function() return w:GetChildAt(i) end), out, depth + 1) end end
end
local function findDeathScreen()
    for _, m in ipairs(FindAllOf("WB_MainHUD_Master_C") or {}) do
        if valid(m) and m:GetFullName():find("GameEngine") then
            local d = try(function() local v = m.WB_MainHUD_Dead; if valid(v) then return v end end)
            if d then return d end
        end
    end
    return nil
end
rlFindDeathScreen = findDeathScreen
rlGetDeadW = function() if valid(deadW) then return deadW end return nil end
-- (lua237) still on the death screen 25 s later (no key / button worked, pad without the helper): leave by itself.
-- (lua487) G13 fix 3: a failed ESC try sets rlDeathExitDone. It no longer cancels the auto-exit.
function rlDeathAutoExit()
    local lc, at0 = rlLoadCount, rlDeathExitAt
    ExecuteWithDelay(25000, function()
        if rlLoadCount == lc and rlDeathExitAt == at0 and rlDeathLeave then rlDeathLeave("auto after 25 s") end
    end)
end
-- (lua487) G13 fix 2: a respawn in the same world (the pawn watch) during a run that counted a wave is a death the
-- death watch missed (a fall death with no death screen animation, a resetRun before it)
function rlRespawnFails(why)
    return why == "respawn" and rlRunActive == true and not rlRunOver and not rlVictory and not rlDown and ((wave or 0) > 0 or rlRunLastWave ~= nil)   -- (online) not while down
end
-- (lua487) G13 fix 2: the run-end half of onEveDied, also used by a respawn in the arena. Its wave is the run's last
-- counted one when a resetRun inside the run set wave to 0. It never sets rlDeathExitAt.
-- (lua491) a raid lost to the stage's waves: the result says why=waves (rlSboResult), SP's menu records nothing
function rlRaidWaves(signal)
    log("RAID LOST: wave phase notice " .. tostring(signal) .. " - the starter enemy died and the stage's waves started")
    rlSbo.why = "waves"
    rlRunFailed("raid: the waves started", "The waves started - returning to Stellar Blade Online")
end
function rlRunFailed(why, hint, ended, won)   -- (online) ended: the result's word (default fail; host = the host ended it); won: the host won (no death record, no fail screen)
    local w0 = (wave > 0 and wave) or rlRunLastWave or 0
    local raid = rlRaidLive and rlRaidLive()   -- (lua493) read before rlSboResult clears rlSbo
    runOver = true
    rlRunOver = true
    rlQuiesce("death")
    if hz then safe("hazard stop", function() hz.stop("Eve died") end) end
    if not won then rlMusicEvent("fail") end
    atDeathDoneGlobal = true
    -- (lua493) a raid has no waves to reach: its counter sits at the gate wave 19, so the log and the screen name the fight
    if raid then log("RAID boss fight lost (" .. tostring(why) .. ")")
    else log(string.format("Eve died on wave %d (%s)", w0, tostring(why))) end
    local reached = raid and "Raid boss fight lost" or ("Reached wave " .. w0 .. " / " .. WAVES_TO_WIN)
    if menu and rlDifficulty and not won and (not AUTOTEST or AUTOTEST_COUNTS) then safe("best wave", function() rlRecord(rlDifficulty, "died", w0) end) end   -- (lua486) SBO mode: sbo_* counts, an unarmed run records nothing
    rlSboResult(ended or "fail", w0, rlRefilled, won)   -- (lua486) SBO mode: the run's result (rlRefilled = the sub-boss is down)
    if rlDifficulty and not won and not AUTOTEST and rlStateRunEnd then rlStateRunEnd("loss", w0) end     -- (lua282)
    if ann then ann.hide() end
    if won then
        if ann then ann.splash("PROTOCOL COMPLETE", hint, { 1.0, 0.85, 0.25 }, 4.5) end
        return
    end
    if ann then ExecuteWithDelay(900, function() ExecuteInGameThread(function() safe("fail line", function() ann.say("@fail") end) end) end) end
    ExecuteWithDelay(1200, function() ExecuteInGameThread(function() safe("run over splash", function()
        if ann and ann.failScreen then
            ann.failScreen(true, "PROTOCOL FAILED", reached, { 1.0, 0.15, 0.10 }, hint)
        elseif ann then ann.splash("PROTOCOL FAILED", reached .. "  -  press Exit", { 1.0, 0.15, 0.10 }, 3.5) end
    end) end) end)
end
-- (online) down players: in an SBO run of 2+ players (or a held join) Eve's death does not fail the run. She is down
-- until SBO's group revives her or respawns her at the next wave start. A solo run and spnet co-op keep one life
-- (nothing revives her there).
function rlRunShared() return rlSboRun == true and (rlOnlinePlayers() >= 2 or rlJoinHeld()) end
function rlDownClear(why, line)   -- line: the log line in place of 'DOWN: up again (<why>)'
    if not rlDown then return false end
    rlDown, rlDownAsk = nil, nil
    rlDeathExitAt, rlDeathExitDone = nil, nil   -- ESC opens the pause menu again
    log(line or ("DOWN: up again (" .. tostring(why) .. ")"))
    if rlWaveFile then rlWaveFile("run") end    -- sbo-wave.txt without down=1
    return true
end
-- SBO's group revived us on the same pawn (coop v13: the head's rev=<k> rose): no respawn comes, so stand up here
function rlRevived(k)
    return rlDownClear(nil, string.format("DOWN: revived by a teammate (rev %d)", tonumber(k) or 0))
end
-- the pawn watch's respawn while down (SBO's revive or its next-wave respawn) is no map load: the run goes on as it is
function rlDownRespawn(why)
    if why ~= "respawn" or not (rlRunActive and not rlRunOver) then return false end
    return rlDownClear("respawn in the arena")
end
-- SBO's fail=alldown on the host, the host's end on a guest: the run ends, down or not
function rlDownEnd(why, ended, won)   -- (a global: main.lua has 200 locals)
    if not (rlSboRun and rlRunActive and not rlRunOver) then return end
    rlDown, rlDownAsk = nil, nil
    rlRunFailed(why, won and "The host cleared the last wave - returning to Stellar Blade Online" or "Returning to Stellar Blade Online", ended, won)
end
function rlAllDown() rlDownEnd("all players down") end
-- won: the host's line said win (coop v12). It is the team's win: a down or bled-out guest in the run gets it too.
function rlHostEnded(won)
    if won then rlDownEnd("the host won the run", "host", true) else rlDownEnd("the host ended the run", "host") end
end
local function onEveDied(w)
    local shared = rlRunShared()   -- (online) down, not dead: no fail. The game's Revive button is hidden too (SBO revives by a respawn).
    if shared then
        rlDown = true
        log(string.format("DOWN: Eve is down on wave %d (%d players) - the run goes on", wave or 0, rlOnlinePlayers()))
    -- (lua488 P2) an SBO run: SBO's reload brings EVE back. ESC is SP's leave (rlDeathLeave), no 25 s auto-exit.
    elseif rlSboRun then rlRunFailed("death screen", "Returning to Stellar Blade Online")
    else rlRunFailed("death screen", "[ESC] or EXIT button  -  leave  (auto in 25 s)") end   -- (lua487) G13 fix 2: the run-end half
    rlDeathExitAt = os.clock(); rlDeathExitDone = false              -- (lua189) ESC leaves the death screen
    if not rlSboRun then rlDeathAutoExit() end                       -- (lua487) G13 fix 3 (lua237's 25 s auto-exit)
    local texts = {}
    widgetTexts(w, texts)
    local all = {}
    for _, t in ipairs(texts) do all[#all + 1] = t.text end
    log("death screen texts: " .. table.concat(all, " | "))
    -- one life: take the Revive button away (Exit stays)
    for _, nm in ipairs({ "WB_Common_btn_1", "WB_Common_btn_2" }) do
        local b = try(function() local v = w[nm]; if valid(v) then return v end end)
        if b then
            local bt = {}
            widgetTexts(b, bt)
            local t = ""
            for _, x in ipairs(bt) do t = t .. x.text .. "|" end
            log("death screen button " .. nm .. ": " .. t)
            if t:lower():find("reviv") then safe("hide revive", function() b:SetVisibility(1) end); log("  -> Revive hidden") end
        end
    end
    -- (v20.1) hide the game's own "YOU DIED" artwork under our splash: every part of the death screen except
    -- the Exit button is set to Hidden (2), re-applied a few times because the death animation runs on.
    local keep, keepBtn = {}, nil                             -- (lua487) G13 fix 4: keepBtn = the Exit button for the focus
    for _, nm in ipairs({ "WB_Common_btn_1", "WB_Common_btn_2" }) do
        local b = try(function() local v = w[nm]; if valid(v) then return v end end)
        if b then
            local bt = {}; widgetTexts(b, bt)
            local t = ""; for _, x in ipairs(bt) do t = t .. x.text .. "|" end
            if not t:lower():find("reviv") then keep[b:GetAddress()] = true; keepBtn = b end
        end
    end
    local function hideAllBut(x, depth)
        if depth > 14 or not valid(x) then return false end
        if keep[x:GetAddress()] then return true end
        local kids = {}
        local root = try(function() return x.WidgetTree.RootWidget end)
        if root and valid(root) then kids[#kids + 1] = root end
        local n = (isPanel(x) and try(function() return x:GetChildrenCount() end) or nil) or 0
        for i = 0, n - 1 do local c = try(function() return x:GetChildAt(i) end); if c and valid(c) then kids[#kids + 1] = c end end
        local any = false
        for _, c in ipairs(kids) do
            if hideAllBut(c, depth + 1) then any = true
            else try(function() c:SetVisibility(2) end) end
        end
        return any
    end
    local focusLogged = false
    local function hideYouDied()
        if not valid(w) or not next(keep) then return end
        safe("hide YOU DIED", function() hideAllBut(w, 0) end)
        -- (lua488 P2) an SBO run: the Exit button's press leads to the title and SP cannot catch it (no death screen
        -- hooks since lua99). Hidden: SBO's reload brings EVE back.
        if rlSboRun then if keepBtn and valid(keepBtn) then try(function() keepBtn:SetVisibility(1) end) end return end
        -- (lua487) G13 fix 4 (pad parity): the kept Exit button takes the focus, as the results screen's Exit does
        if keepBtn and valid(keepBtn) and not (try(function() return keepBtn:HasKeyboardFocus() end)) then
            local okF = pcall(function() keepBtn:SetFocus() end)
            if okF and not focusLogged then
                focusLogged = true
                local okH, has = pcall(function() return keepBtn:HasKeyboardFocus() end)   -- (lua487) polish: the line says whether the focus landed
                log("death screen: focus on the Exit button (focus=" .. (okH and tostring(has) or "error") .. ")")
            end
        end
    end
    hideYouDied()
    for _, ms in ipairs({ 300, 900, 2000, 4000 }) do
        ExecuteWithDelay(ms, function() ExecuteInGameThread(hideYouDied) end)
    end
    log("death screen: game art hidden, " .. (next(keep) and (rlSboRun and "Exit button hidden (SBO mode)" or "Exit button kept") or "no Exit button found - left as is"))   -- (lua488 P2)
end
local deathGen = 0
-- (v18.2) The death widget is never rebuilt or re-shown (visibility stays 4); its blueprint events fire when Eve
-- dies, so hook those: PlayDieSoundEvent / FinishYouDieAnimation = died, WB_Common_btn_1/2 = the two buttons.
local deathHooked = false
local function hookDeathScreen()
    if deathHooked then return end
    -- (lua99) no longer registered: these were BP POST hooks (UE4SS 3.0.1 copies the BP frame for post callbacks and can
    -- read past its end -> EXCEPTION_ACCESS_VIOLATION inside UE4SS, see lua97). They never fired in a run (death is
    -- detected by the death watch below), and the game crashed on the death screen ~3 min after Eve died (10-14 01:09,
    -- PCallStack: game -> UE4SS hook -> Lua). Kept here switched off.
    if not RL_DEATH_HOOKS then deathHooked = true; log("death screen hooks: off (lua99)"); return end
    local DEAD = "/Game/Art/UI/Widget/HUD/WB_MainHUD_Dead.WB_MainHUD_Dead_C"
    if not valid(StaticFindObject(DEAD)) then return end
    local function died(self, why)
        log("death screen event: " .. why)
        if rlDifficulty and wave > 0 and not runOver then
            local w = try(function() return self:get() end)
            if valid(w) then deadW = w end
            onEveDied(deadW)
        end
    end
    local n = 0
    for _, fn in ipairs({ "PlayDieSoundEvent", "FinishYouDieAnimation", "RefreshState", "WB_Common_btn_1_Event_0", "WB_Common_btn_2_Event_0" }) do
        local ok = hookOnce(DEAD .. ":" .. fn, function(self) end, function(self)
            if not rlRunActive then return end      -- (lua70) the story death screen is left alone
            if fn == "PlayDieSoundEvent" or fn == "FinishYouDieAnimation" then died(self, fn)
            else log("death screen event: " .. fn) end
        end)
        if ok then n = n + 1 end
    end
    deathHooked = n > 0
    log("death screen hooks: " .. n .. "/5")
end
-- (v18.3) the blueprint events above did not fire either; the reliable sign is the death screen's own
-- animation ("YOU DIED" plays when Eve dies, nothing plays while she is alive): poll it once a second
local function startDeathWatch()
    rlRunLastWave = nil                                       -- (lua487) G13 fix 2: a new run has no last wave yet
    deathGen = deathGen + 1
    local gen = deathGen
    deadW, deadVisible, deadSearchAt, runOver = nil, nil, -100, false
    rlRunOver = false
    ExecuteWithDelay(5000, function()
        if gen ~= deathGen then return end
        ExecuteInGameThread(function() safe("death hooks", hookDeathScreen) end)
    end)
    local function tick()
        if gen ~= deathGen then return end
        ExecuteInGameThread(function()
            if gen ~= deathGen then return end
            safe("death watch", function()
                if (wave == 0 and not rlRunLastWave) or runOver or rlVictory then return end   -- (lua277e) no death screen after the win; (lua487) G13 fix 2: a resetRun inside the run no longer silences it
                if rlLoopsHold and rlLoopsHold() then return end        -- (lua279) paused / just unpaused
                if rlDeathWidgetStale then rlDeathWidgetStale = nil; deadW = nil; deadVisible = nil; deadSearchAt = -100 end   -- (lua279) the pause menu may rebuild UI: find the death screen again
                if not valid(deadW) then
                    if os.clock() - deadSearchAt < 10 then return end
                    if rlLoadTrace and os.clock() - rlLoadTrace < 20 then return end     -- (lua336) never while the map is still settling
                    deadSearchAt = os.clock()
                    deadW = findDeathScreen()
                    log("death watch: death screen " .. (valid(deadW) and "found" or "not found yet"))
                    if not valid(deadW) then return end
                end
                local playing = try(function() return deadW:IsAnyAnimationPlaying() end) == true
                if deadVisible == nil then
                    log("death watch: first look, animation playing = " .. tostring(playing))
                    deadVisible = playing
                    return
                end
                if playing and not deadVisible then onEveDied(deadW) end
                deadVisible = playing
            end)
            ExecuteWithDelay(1000, tick)
        end)
    end
    ExecuteWithDelay(6000, tick)
end
function rlStopRunLoops()
    rlVictory = false
    if hz and hz.killAllFx then pcall(hz.killAllFx, "run loops stop") end   -- (lua327) leaving the run (exit to title skips the LoadMap pre-hook)
    -- (v27) caches and loops that hold actors of the old map: drop them before it is torn down (touching a freed
    -- object crashed the game when leaving the arena mid-run)
    rlBlinkers = {}; rlWaveSet = nil; rlWaveBodies = {}; rlLootSeen = {}
    if rlPerf then rlPerf.gen = rlPerf.gen + 1; rlPerf.running = false end
    if rlDropPC then rlDropPC() end
    rlClearGen = (rlClearGen or 0) + 1
    deathGen = deathGen + 1
    rlLoopStartGen = (rlLoopStartGen or 0) + 1
    rlVictoryGen = (rlVictoryGen or 0) + 1
    if rlForgetBodies then rlForgetBodies() end
    if rlStopAutotest then rlStopAutotest() end
    if startBossWatch then startBossWatch(0) end
    pauseGen = pauseGen + 1                     -- (lua70) the pause watch stops with the other run loops
end

-- (v18.2 diagnostic) does the game report each actor death through this RPC in single player?
rlDeaths = 0
do
    -- (lua242) not registered any more: it never fired in single player, and on UE4SS 2952 every hooked function with
    -- parameters is a candidate for the frame-copy crash (VCRUNTIME140 memcpy from UE4SS.dll+0x279ed3, 10-19 runs)
    local ok, err = false, "off (lua242)"
    if false then pcall(function()
        RegisterHook("/Script/SB.SBNetworkPlayerController:ClientBroadcast_ActorDead", function(self, turn, guid, skill, effect, proj, cause)
            if not rlRunActive then return end      -- (lua70) diagnostic only: silent in story play
            rlDeaths = rlDeaths + 1
            if rlDeaths <= 40 then
                log(string.format("ActorDead #%d guid=%s cause=%s (wave %d)", rlDeaths,
                    tostring(try(function() return guid:get() end)), tostring(try(function() return cause:get() end)), wave))
            end
        end)
    end) end
    log("ActorDead hook: " .. (ok and "ok" or tostring(err)))
end

-- (v18.5) victory: the data's "finish challenge" event never fired after the final boss, so the script ends the
-- run itself: when the wave-20 boss is gone (dead, then despawned), show PROTOCOL COMPLETE and run the game's own
-- FinishBossChallenge zone event (type 32), which brings up the challenge results screen.
rlVictoryGen = rlVictoryGen or 0
VICTORY_HOLD_S = 15   -- (lua278 P3)
function rlBossBad(c)
    if not valid(c) then return false end
    local hid = try(function() return c.bCharacterHiddenInGame end) == true
    local d = try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9
    return hid or d > ARENA_RADIUS_M
end
rlBossRescueN = rlBossRescueN or {}
function rlBossRescue(c, why)
    if RL_FLAGS and RL_FLAGS.nobossrescue then return end
    local a = try(function() return c:GetAddress() end); if not a then return end
    if rlRetired and rlRetired[a] then return end
    rlBossRescueN[a] = (rlBossRescueN[a] or 0) + 1
    local cn = className(c) or "?"
    if rlBossRescueN[a] > 3 then
        pcall(rlRetireBody, c)
        log(string.format("BOSS RESCUE %s: still hidden / out of the arena after 3 tries -> removed (%s)", cn, why))
        return
    end
    local d0 = try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or -1
    local ang = math.random() * 6.283
    local base = SPAWN or ARENA
    local to = { X = base.X + math.cos(ang) * 500, Y = base.Y + math.sin(ang) * 500, Z = base.Z + 80 }
    pcall(function() c:SetActorHiddenInGame(false) end)
    pcall(function() c:SetActorEnableCollision(true) end)
    pcall(function() c.CapsuleComponent:SetCollisionEnabled(3) end)
    pcall(function() c.CustomTimeDilation = 1.0 end)
    if hz and hz.warpFx then pcall(hz.warpFx, to) end
    pcall(function() c:K2_TeleportTo(to, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }) end)
    pcall(function() c.InteractionState = 0 end)
    pcall(function() c:Event_ChangeBattleState(true) end)
    local pawn = getPawn(); local ctl = try(function() return c.Controller end)
    if valid(ctl) and valid(pawn) then pcall(function() ctl:K2_SetFocus(pawn) end) end
    log(string.format("BOSS RESCUE %s (%s, try %d): was %s, %.0f m from the arena -> brought next to the spawn point", cn, why, rlBossRescueN[a],
        try(function() return c.bCharacterHiddenInGame end) and "hidden" or "shown", d0))
end
rlBrGen, rlBrSeen = -1, {}
function rlBossRescueWatch()
    ExecuteInGameThread(function() safe("boss rescue watch", function()
        if rlBrGen ~= rlLoopStartGen then rlBrGen, rlBrSeen = rlLoopStartGen, {}; rlBossRescueN = {}; rlBrNote = {} end
        rlBrNote = rlBrNote or {}
        if not (rlRunActive and not rlRunOver and not rlVictory) then return end
        if rlLoopsHold and rlLoopsHold() then return end
        local isBossWave = false
        for _, B in ipairs(BOSSES) do if wave == B.wave then isBossWave = true end end
        if not isBossWave then return end
        local now, seen = os.clock(), {}
        rlBrIn = (rlBrInGen == rlLoopStartGen .. ":" .. wave) and rlBrIn or {}
        rlBrInGen = rlLoopStartGen .. ":" .. wave
        for a, c in pairs(registry) do
            if valid(c) and not (rlRetired and rlRetired[a]) and (bossBodies[a] or bossDef(c, wave)) and not rlIsDeadNow(c) then
                if not rlBossBad(c) then
                    rlBrIn[a] = true   -- (lua436) this boss has been in the arena this wave
                else
                    seen[a] = true
                    rlBrSeen[a] = rlBrSeen[a] or now
                    local wait = rlBrIn[a] and 90 or 3   -- (lua436) a boss that was in the arena and leaves / hides = phase change: leave it alone
                    if rlBrIn[a] and not rlBrNote[a] then
                        rlBrNote[a] = true
                        log(string.format("BOSS RESCUE held: %s left / hid after being in the arena (phase change?) -> left alone for up to 90 s (lua436)", (className(c) or "?"):gsub("_Blueprint_C$", "")))
                    end
                    if rlBrIn[a] and rlBossPhaseReturn and rlBossPhaseReturn(c, a) then rlBrSeen[a] = now
                    elseif now - rlBrSeen[a] >= wait then rlBrSeen[a] = now; pcall(rlBossRescue, c, "watch") end
                end
            end
        end
        for a in pairs(rlBrSeen) do if not seen[a] then rlBrSeen[a] = nil end end
    end) end)
    ExecuteWithDelay(1000, rlBossRescueWatch)
end
ExecuteWithDelay(11000, rlBossRescueWatch)
-- (lua386, Schizo 10-31 15:12 "it just hangs after the royal guard pair are defeated - they both stand there doing nothing")
RL_BOSS_IDLE_S, RL_BOSS_IDLE_NEAR_M, RL_BOSS_IDLE_MINAGE_S = 4, 25, 20   -- (lua387, Schizo 15:16 "12 seconds is way too long") was 12 s
rlBiGen, rlBiDone, rlBiDiagAt, rlBiWaveAt = -1, {}, 0, {}
rlBiFought = {}
function rlBossDefeatedIdle(c, e)
    if not valid(c) or rlIsDeadNow(c) or rlHid(c) == true then return true end      -- gone counts as done
    local l = try(function() return c:K2_GetActorLocation() end)
    local d = (l and e) and dist3d(l, e) or 1e9
    -- (lua390) only a boss that has fought: seen in battle within 12 m of Eve during this load
    local a = try(function() return c:GetAddress() end)
    if a and not rlBiFought[a] then return false end
    return rlStillFor(c) >= RL_BOSS_IDLE_S and d <= RL_BOSS_IDLE_NEAR_M
end
-- (lua390) BOSS TO CENTRE: boss bodies that arrive more than 15 m from the arena centre are moved there and pushed at Eve
function rlBossToCentre()
    if not AUTOTEST then return end -- Native boss entrances own their position.
    local list, seen = {}, {}
    if rlBossActor and valid(rlBossActor) then list[1] = rlBossActor; local a = try(function() return rlBossActor:GetAddress() end); if a then seen[a] = true end end
    for a, c in pairs(bossBodies or {}) do
        local cc = (type(c) == "userdata" and c) or (registry and registry[a])
        if cc and valid(cc) and not seen[a] and not rlIsDeadNow(cc) and rlHid(cc) ~= true and bossDef(cc, wave) then seen[a] = true; list[#list + 1] = cc end   -- (lua469) not hidden / not an earlier boss
    end
    local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
    local fz = (rlArena and rlArena.floorZ) or ARENA.Z
    for i, c in ipairs(list) do
        local l = try(function() return c:K2_GetActorLocation() end)
        local dc = l and math.sqrt((l.X - ARENA.X) ^ 2 + (l.Y - ARENA.Y) ^ 2) / 100 or 0
        if l and dc > 15 then
            local off = (#list > 1) and ((i - 1.5) * 400) or 0
            local to = { X = ARENA.X + off, Y = ARENA.Y, Z = fz + 150 }
            local yaw = e and math.deg(math.atan(e.Y - to.Y, e.X - to.X)) or nil
            local ok = rlMoveActor(c, to, yaw, "boss centre")
            pcall(function() c:SetActorHiddenInGame(false) end)
            if rlAggro then pcall(rlAggro, c) end
            log(string.format("BOSS TO CENTRE: %s arrived %.0f m from the arena centre -> moved to the centre (%s)", (className(c) or "?"):gsub("_Blueprint_C$", ""), dc, tostring(ok)))
        end
    end
end
-- (lua487) a new run's boss idle state: the 12 m fought flags, the ever-used-a-skill flags and the no-engage nudge stamps
function rlBiResetRun()
    rlBiGen, rlBiDone, rlBiWaveAt, rlBiFought = rlLoopStartGen, {}, {}, {}
    rlBiEverSkill, rlBiNudgeAt = {}, {}
end
-- (lua487) fought? In battle within 12 m of Eve sets rlBiFought (lua390). A running skill at any distance sets rlBiEverSkill.
-- IsBattle alone never sets rlBiEverSkill: rlBossNudge forces the battle state of a boss that never engaged.
function rlBiMarkFought(c, e, w)
    local l = try(function() return c:K2_GetActorLocation() end)
    local a = try(function() return c:GetAddress() end)
    if a and l and try(function() return c:IsBattle() end) == true and dist3d(l, e) <= 12 then
        if not rlBiFought[a] then log(string.format("BOSSDIAG wave %d: %s is fighting (in battle, %.0f m from Eve)", w, (className(c) or "?"):gsub("_Blueprint_C$", ""), dist3d(l, e))) end
        rlBiFought[a] = true
    end
    if a and try(function() return c:IsRunningSkill() end) == true then rlBiEverSkill[a] = true end
end
function rlBossIdleWatch()
    ExecuteInGameThread(function() safe("boss idle watch", function()
        if rlBiGen ~= rlLoopStartGen then rlBiResetRun() end   -- (lua487) one reset for every run flag
        if (AUTOTEST and not AT_PHASE) or (RL_FLAGS and RL_FLAGS.nobossidle) then return end   -- (lua434) phase test runs it too
        if not (rlRunActive and not rlRunOver and not rlVictory) then return end
        if rlLoopsHold and rlLoopsHold() then return end
        local w = wave
        if not rlIsBossWave(w) or rlBiDone[w] then return end
        rlBiWaveAt[w] = rlBiWaveAt[w] or os.clock()
        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
        if not e then return end
        local bodies = {}
        for a, c in pairs(registry) do
            if valid(c) and not (rlRetired and rlRetired[a]) and (bossBodies[a] or bossDef(c, w)) and not rlIsDeadNow(c) and rlHid(c) ~= true then bodies[#bodies + 1] = c end
        end
        if RL_NATIVE_PHASES and rlBossHpHoldTick then pcall(rlBossHpHoldTick, w, bodies, e) end   -- (lua445)
        for _, c in ipairs(bodies) do rlBiMarkFought(c, e, w) end   -- (lua390) fought? (lua487) one body at a time in rlBiMarkFought
        if os.clock() - rlBiDiagAt >= 10 and #bodies > 0 then
            rlBiDiagAt = os.clock()
            local t = {}
            for _, c in ipairs(bodies) do
                local l = try(function() return c:K2_GetActorLocation() end)
                t[#t + 1] = string.format("%s is=%s os=%s bat=%s skill=%s still=%.0fs d=%.0fm", (className(c) or "?"):gsub("_Blueprint_C$", ""),   -- (lua487) skill= is rlBiEverSkill's source
                    tostring(try(function() return c.InteractionState end)), tostring(try(function() return c.CharacterObjectState end)),
                    tostring(try(function() return c:IsBattle() end)), tostring(try(function() return c:IsRunningSkill() end)), rlStillFor(c), l and dist3d(l, e) or -1)
            end
            log(string.format("BOSSDIAG wave %d (%.0f s): %s", w, os.clock() - rlBiWaveAt[w], table.concat(t, " | ")))
        end
        if #bodies == 0 or os.clock() - rlBiWaveAt[w] < RL_BOSS_IDLE_MINAGE_S then return end
        -- (lua407, Schizo 18:49 'Stalker went invisible before it was defeated and next wave triggered'; 10:10 the same with
        -- Abaddon) the Stalker (CH_M_NA_13) and Abaddon (CH_M_NA_39) cloak and stand still while invisible - that is their attack,
        -- not a beaten boss. The rule was made for the Royal Guard Pair; cloakers are never counted as beaten by standing still.
        for _, c in ipairs(bodies) do
            local cn = className(c) or ""
            if cn:find("^CH_M_NA_13") or cn:find("^CH_M_NA_39") then return end
        end
        if RL_NATIVE_PHASES then if rlBossFrozenNative then rlBossFrozenNative(w, bodies, e) end return end   -- (lua432)
        for _, c in ipairs(bodies) do if not rlBossDefeatedIdle(c, e) then return end end
        rlBiDone[w] = true
        local nm = {}
        for _, c in ipairs(bodies) do
            nm[#nm + 1] = (className(c) or "?"):gsub("_Blueprint_C$", "")
            local l = try(function() return c:K2_GetActorLocation() end)
            if l and hz and hz.warpFx then pcall(hz.warpFx, l) end
            pcall(rlRetireBody, c)
        end
        log(string.format("BOSS DEFEATED-IDLE wave %d: %d boss bodies stood still %d s+ next to Eve (%s) -> counted as beaten, removed", w, #bodies, RL_BOSS_IDLE_S, table.concat(nm, ", ")))
        if w < WAVES_TO_WIN then
            ExecuteWithDelay(800, function() ExecuteInGameThread(function() safe("boss idle kick", function()
                if wave ~= w or not rlRunActive or rlRunOver then return end
                local ph = rlPh(string.format("RL_Phase_%03d", w))
                local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
                if rlNoteKick then rlNoteKick(w, "boss idle") end
                log(string.format("BOSS DEFEATED-IDLE wave %d: %s started (%s)", w, ph, tostring(ok)))
                for _, ms in ipairs({ 2000, 4000, 6000 }) do
                    ExecuteWithDelay(ms, function() ExecuteInGameThread(function() if wave == w and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end end) end)
                end
            end) end) end)
        end
    end) end)
    ExecuteWithDelay(1000, rlBossIdleWatch)
end
ExecuteWithDelay(12000, rlBossIdleWatch)
function rlCarryoverSweep(w, freshSet)
    if RL_FLAGS and RL_FLAGS.nocarryover then return end
    if not (rlRunActive and not rlRunOver and not rlVictory) or wave ~= w or w < 2 then return end
    local nLive, nDead, fx, names = 0, 0, 0, {}
    for a, c in pairs(registry) do
        if valid(c) and not freshSet[a] and rlHid(c) ~= true and not bossBodies[a] and c ~= rlBossActor and not bossDef(c, w)
           and isEnemyClass(className(c) or "") and not (rlWaveSet and rlWaveSet[a]) then
            local cdA = rlConstructedAt and rlConstructedAt[a]
            if not (cdA and os.clock() - cdA < 4) then      -- a body built for this wave's own batch stays
                local dead = rlIsDeadNow(c)
                if not dead and fx < 4 and hz and hz.warpFx then
                    local l = try(function() return c:K2_GetActorLocation() end)
                    if l and select(2, pcall(hz.warpFx, l)) == true then fx = fx + 1 end
                end
                pcall(rlRemoveAlive, c, "carryover")
                if dead then nDead = nDead + 1 else nLive = nLive + 1; names[#names + 1] = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "") end
            end
        end
    end
    if nLive + nDead > 0 then log(string.format("CARRYOVER wave %d: %d leftover enemies from earlier waves removed (%s) + %d corpses", w, nLive, table.concat(names, ", "), nDead)) end
end
-- (lua378) FORCE KILL: lethal damage through the engine (the game counts a hidden body as alive; a dead one lets its phase move on)
rlForceKillN = 0
function rlForceKill(c, why, inRun)
    -- (lua487) inRun: the last-straggler kill runs in a player run (Settled 12, HANDOFF:50)
    if not AUTOTEST and rlRunActive and not rlRunOver and not rlVictory and not inRun then return false end
    if not valid(c) or (RL_FLAGS and RL_FLAGS.noforcekill) then return false end
    local gs = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    local pawn = getPawn()
    local ok, e = pcall(function() gs:ApplyDamage(c, 1000000.0, nil, pawn, nil) end)
    rlForceKillN = rlForceKillN + 1
    local cn = className(c) or "?"
    ExecuteWithDelay(1000, function() ExecuteInGameThread(function() safe("force kill check", function()
        if not valid(c) then return end
        local dead = rlIsDeadNow(c)
        local res = "DEAD"
        if not dead then   -- (lua487) retire first, so the line says whether it took (rlRetireBody refuses a living body in a player run)
            local okc, r = pcall(rlRetireBody, c)
            res = (okc and r ~= false) and "still alive -> retired" or "still alive -> retire refused (alive), kept"
        end
        if rlForceKillN <= 40 then log(string.format("FORCEKILL %s (%s): damage %s -> %s", cn, why, ok and "sent" or ("ERR " .. tostring(e):sub(1, 60)), res)) end
    end) end) end)
    return ok
end
-- (lua382, Schizo active test 10-31 14:20: invisible stuck enemies, one held wave 6) take an enemy out of play: a living
-- one is KILLED (hiding it left its AI running, invisible, and the game kept it in its wave); a dead one is retired as before.
function rlRemoveAlive(c, why)
    if not AUTOTEST and rlRunActive and not rlRunOver and not rlVictory and not rlIsDeadNow(c) then return false end
    if not valid(c) then return end
    if rlIsDeadNow(c) or (RL_FLAGS and RL_FLAGS.nokillremove) then return rlRetireBody(c) end
    if not rlForceKill(c, why) then rlRetireBody(c) end
end
function rlStartVictoryWatch(bossActor)
    rlVictoryGen = rlVictoryGen + 1
    rlVicHoldAt, rlVicHoldLog = nil, nil
    local gen, t0 = rlVictoryGen, os.clock()
    log("victory watch: waiting for the final boss to die")
    rlBossSawAlive = false
    local function gone()
        if RL_NATIVE_CLEARED and RL_NATIVE_CLEARED[20] then return true end
        -- (lua119) dead = no AI controller (the corpse stays visible while it dissolves: that was the long wait for
        -- PROTOCOL COMPLETE)
        local shown = valid(bossActor) and try(function() return bossActor.bCharacterHiddenInGame end) ~= true
        -- (lua181, playtest 16:56 "took a while after the final boss before the success screen"): bosses report a
        -- non-zero InteractionState while fighting, so this only fired once the corpse had dissolved. With the game's
        -- own death state (rlIsDeadNow, CharacterObjectState) the win is seen the moment the boss dies.
        local ctl
        if rlCosMap and rlCosMap() then ctl = shown and not rlIsDeadNow(bossActor) else ctl = shown and not rlBodyDead(bossActor) end
        if AUTOTEST and os.clock() - t0 > (AT_PHASE and 200 or 75) then   -- (lua365) the autotest can't hurt some final bosses: remove them (lua438: 200 s under the phase test)
            local nb = 0
            for a, c in pairs(registry) do
                if valid(c) and rlHid(c) ~= true and (bossBodies[a] or c == bossActor or bossDef(c, WAVES_TO_WIN)) and not rlIsDeadNow(c) then pcall(rlRetireBody, c); nb = nb + 1 end
            end
            log(string.format("victory watch (autotest): final boss still up after 75 s -> %d boss bodies removed", nb))
            return true
        end
        if ctl then
            rlBossSawAlive = true
            -- (lua120) user: long wait after the final boss died -> log its state every 4 s
            local now = os.clock()
            if now - (rlVicDiagAt or 0) > 4 then
                rlVicDiagAt = now
                log(string.format("victory watch: boss alive (interaction=%s state=%s)", tostring(try(function() return bossActor.InteractionState end)), tostring(try(function() return bossActor.CharacterObjectState end))))
            end
            return false
        end
        if shown and not rlBossSawAlive then return false end   -- not possessed yet (entrance): not dead
        -- (v20) a two-body final boss (Corrupter Pack): every body of a final-boss class in the chamber must be gone
        for _, c in pairs(registry) do
            if valid(c) and c ~= bossActor and not rlBodyDead(c) then
                local n = className(c)
                for _, pat in ipairs(BOSSES[2].match) do
                    if n:find(pat) and dist3d(c:K2_GetActorLocation(), ARENA) < ARENA_RADIUS_M then return false end
                end
            end
        end
        -- (lua278 P3 / Grok C, active test 2: PROTOCOL COMPLETE with regular enemies alive) wait up to VICTORY_HOLD_S for
        -- live non-boss enemies in the arena, then retire them (a stuck body never blocks the win)
        local live = rlLiveMobsInArena(bossActor)
        if #live > 0 then
            rlVicHoldAt = rlVicHoldAt or os.clock()
            local left = (VICTORY_HOLD_S or 15) - (os.clock() - rlVicHoldAt)
            if left > 0 then
                if os.clock() - (rlVicHoldLog or 0) > 4 then
                    rlVicHoldLog = os.clock()
                    log(string.format("victory watch: boss down, %d enemies still up (%s) - waiting %.0f s more", #live, rlNamesOf(live), left))
                end
                return false
            end
            for _, c in ipairs(live) do pcall(rlRetireBody, c) end
            log(string.format("victory watch: %d enemies still up %.0f s after the boss died -> retired (%s)", #live, os.clock() - rlVicHoldAt, rlNamesOf(live)))
        end
        return true
    end
    local function tick()
        if gen ~= rlVictoryGen then return end
        ExecuteInGameThread(function()
            if gen ~= rlVictoryGen then return end
            local done = false
            safe("victory watch", function()
                if rlRunOver or wave ~= WAVES_TO_WIN then done = true; return end
                if rlLoopsHold and rlLoopsHold() then return end          -- (lua279) paused / just unpaused
                if gone() then
                    done = true
                    log(string.format("FINAL BOSS DOWN after %.0f s -> PROTOCOL COMPLETE", os.clock() - t0))
                    if hz then safe("hazard stop", function() hz.stop("victory") end) end
                    -- (lua139) Eve died 6 s AFTER the final boss (stragglers still fighting before the results screen),
                    -- and YOU DIED was drawn over Challenge Successful: the arena is cleared and Eve kept alive now
                    safe("victory clear", function()
                        rlRunZoneEvent(2, "RL_AE_KillMobs")
                        for k = 1, 3 do ExecuteWithDelay(k * 400, function() ExecuteInGameThread(function() safe("victory clear", function() rlRunZoneEvent(2, "RL_AE_KillMobs") end) end) end) end
                        rlRunZoneEvent(2, "SE_10_E_ActorEff_011")
                    end)
                    -- (lua176, user 15:48 "it spawned in another wave after I defeated the final boss"): the game's own
                    -- wave table spawned 5 more (15:47:25) while the dead boss was despawning, away from Eve where
                    -- KillMobs doesn't reach. Every other enemy in the arena is retired (hidden) now, and any batch that
                    -- arrives after the victory is retired as it appears.
                    -- (lua271, active test 10-22 16:31 "several enemies bunched in the centre after the final boss"): the sweep
                    -- skipped living enemies the game marks as executable / unaware (InteractionState 1 = rlBodyDead), i.e.
                    -- exactly the idlers. Now every enemy that is not really dead (rlIsDeadNow) goes, and the sweep runs again
                    -- 3 s and 8 s later for bodies the game was still placing.
                    local function victorySweep(tag)
                        local n = 0
                        for a, c in pairs(registry) do
                            if valid(c) and c ~= bossActor and rlHid(c) ~= true and not rlIsDeadNow(c)
                               and isEnemyClass(className(c) or "")
                               and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) < ARENA_RADIUS_M then rlRetireBody(c); n = n + 1 end
                        end
                        if n > 0 then log("victory sweep" .. tag .. ": " .. n .. " leftover enemies removed") end
                    end
                    safe("victory sweep", function() victorySweep("") end)
                    for _, ms in ipairs({ 3000, 8000 }) do
                        ExecuteWithDelay(ms, function() ExecuteInGameThread(function()
                            if rlVictory and rlRunActive then safe("victory sweep", function() victorySweep(" (+" .. ms / 1000 .. " s)") end) end
                        end) end)
                    end
                    rlMusicEvent("win")
                    rlVictory = true
                    if menu and (not AUTOTEST or AUTOTEST_COUNTS) then
                        local okr, new = pcall(rlRecord, rlFinalChallenge and 6 or (rlDifficulty or 1), "clear", WAVES_TO_WIN)   -- (lua486) SBO mode: sbo_* counts, an unarmed run records nothing
                        if not AUTOTEST and rlStateRunEnd then rlStateRunEnd("win", WAVES_TO_WIN) end   -- (lua282)
                        if not okr then log("unlock record failed: " .. tostring(new)) end
                        if type(new) ~= "table" then new = {} end   -- (lua237)
                        if #new > 0 then log("unlocked: " .. table.concat(new, ", ")); rlUnlockText = table.concat(new, "  -  ") end
                    end
                    local raidWon = rlRaidLive()   -- (lua493) read before rlSboResult clears rlSbo
                    rlSboResult("clear", WAVES_TO_WIN, rlRefilled)   -- (lua486) SBO mode: the run's result
                    if ann then
                        ann.say("@victory")
                        ann.splash("PROTOCOL COMPLETE", rlUnlockText or (raidWon and "Raid boss defeated") or ((rlFinalChallenge and "Omega Protocol" or DIFFICULTIES[rlDifficulty or 1].name) .. " survived - " .. WAVES_TO_WIN .. " waves"), { 1.0, 0.85, 0.25 }, 4.5)
                        rlUnlockText = nil
                    end
                    ExecuteWithDelay(RL_FINISH_DELAY_MS or 1500, function() ExecuteInGameThread(function() safe("finish challenge", function()      -- (lua181) was 5 s; (lua383) was 3.5 s
                        rlQuiesce("victory")                                    -- (lua202) after the lua139 clear pulses, before finish
                        -- (lua488 P2) an SBO run: no results screen (its Exit and Retry lead to the title). SBO's reload brings EVE back.
                        if rlSboRun then log("SBO mode: no finish event - SBO brings EVE back"); return end
                        local ok = rlRunZoneEvent(32, (rlArena and rlArena.finish) or "Xion_Boss_Mann_ZoneE_008")
                        log("finish challenge event sent: " .. tostring(ok))
                        ExecuteWithDelay(2500, function() ExecuteInGameThread(function() if ann then ann.hide() end end) end)
                        -- the results screen names the stage "Mann / Xion": put our names there
                        -- (lua249, user 12:26 "the screen showed Mann instead of Survival Protocol for half a second"): the
                        -- results screen comes up before the 1.5 s relabel; quick text-only passes every 100 ms from 0.2 s
                        -- relabel it as soon as it exists (the 1.5 s / 3.5 s passes below still do everything else)
                        -- (lua258, user 10-19 19:57 "it still shows Mann on the completion screen momentarily"): lua249 relabelled
                        -- once (at ~300 ms) and stopped, but the results screen sets its texts again while its intro plays, so
                        -- "Mann" came back until the 3.5 s pass. Now: look for the screen every 50 ms from the finish event;
                        -- once found, keep the text blocks that said Mann / Xion and put our names back every 50 ms for 12 s
                        rlQuickRelabelDone = false
                        rlResGen = (rlResGen or 0) + 1
                        local rgen, rt0, rtbs, rfound = rlResGen, os.clock(), nil, nil
                        local function relabelTick()
                            if rgen ~= rlResGen or rlQuitting then return end
                            safe("quick relabel", function()
                                local D = DIFFICULTIES[rlDifficulty or 1]
                                if not rtbs then
                                    for _, w in ipairs(FindAllOf("WB_BossChallenge_result_C") or {}) do
                                        if valid(w) and w:GetFullName():find("GameEngine") then
                                            local tbs = {}; widgetTexts(w, tbs)
                                            local keep = {}
                                            for _, t in ipairs(tbs) do
                                                if t.text == "Mann" then keep[#keep + 1] = { tb = t.tb, want = D.name }
                                                elseif t.text == "Xion" then keep[#keep + 1] = { tb = t.tb, want = MODE_NAME } end
                                            end
                                            if #keep > 0 then rtbs, rfound = keep, w; log(string.format("results screen found after %d ms: %d texts held on our names", math.floor((os.clock() - rt0) * 1000), #keep)) end
                                        end
                                    end
                                end
                                if rtbs then
                                    for _, k in ipairs(rtbs) do
                                        if k.tb and k.tb:IsValid() and try(function() return k.tb:GetText():ToString() end) ~= k.want then
                                            pcall(function() k.tb:SetText(FText(k.want)) end)
                                        end
                                    end
                                    rlQuickRelabelDone = true
                                end
                            end)
                            local alive = not rfound or (rfound:IsValid() and try(function() return rfound:IsInViewport() end) ~= false)
                            if os.clock() - rt0 < (rtbs and 12 or 6) and alive then ExecuteWithDelay(rtbs and 50 or 50, relabelTick) end
                        end
                        ExecuteWithDelay(50, relabelTick)
                        for _, ms in ipairs({ 1500, 3500 }) do
                            ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("relabel results", function()
                                local D = DIFFICULTIES[rlDifficulty or 1]
                                for _, w in ipairs(FindAllOf("WB_BossChallenge_result_C") or {}) do
                                    if valid(w) and w:GetFullName():find("GameEngine") then
                                        local tbs = {}
                                        widgetTexts(w, tbs)
                                        local n = 0
                                        for _, t in ipairs(tbs) do
                                            if t.text == "Mann" then t.tb:SetText(FText(D.name)); n = n + 1
                                            elseif t.text == "Xion" then t.tb:SetText(FText(MODE_NAME)); n = n + 1 end
                                        end
                                        if n > 0 then log("results screen relabelled (" .. n .. " texts)") end
                                        -- (lua200, user 01:07 "prioritize Retry and see if it is a temporary fix"): list the results
                                        -- screen's texts + Retry-ish functions once; debugflag "autoretry" presses Retry through them
                                        if not rlResultsDumped and RL_FLAGS and RL_FLAGS.diag then   -- (lua256) diag only
                                            rlResultsDumped = true
                                            local all = {}; for _, t in ipairs(tbs) do all[#all + 1] = t.text end
                                            log("RESULTS texts: " .. table.concat(all, " | "):sub(1, 600))
                                            local fn = {}
                                            pcall(function() w:GetClass():ForEachFunction(function(f) fn[#fn + 1] = f:GetFName():ToString() end) end)
                                            log("RESULTS funcs: " .. table.concat(fn, ", "):sub(1, 2500))
                                        end
                                        -- (lua211, 0.1.1 safety net) Retry reloads the arena = the known second-run crash: hide it
                                        -- (lua215, active test 10-18 13:11: Retry was still pressed 6 s after "hidden" and the game
                                        -- crashed) the results screen's own animations show Retry again: keep it collapsed AND disabled
                                        -- every 200 ms while the screen exists, and say what was actually read back
                                        if ms == 1500 then pcall(rlRetryDump, "results screen") end
                                        if ms == 1500 and RL_FLAGS and RL_FLAGS.resulttrace and rlResultTrace then safe("result trace", function() rlResultTrace(w) end) end
                                        -- (lua231, retry probes 14:35 / 15:00: the results screen's R shortcut (Triangle /
                                        -- Y hold on a pad) still starts Retry with the whole Retry slot hidden + disabled,
                                        -- and Retry is the known second-run crash) the results screen leaves by itself:
                                        -- with Exit focused, the audio helper taps ENTER (only while the game is in front)
                                        -- from 3 s on, every 2 s, until the screen is gone. debugflag "keepresults" = off.
                                        if ms == 1500 and AUTOLOOP and not (RL_FLAGS and (RL_FLAGS.autoretry or RL_FLAGS.keepresults)) then   -- (lua304, laptop grind 05:50) the grind needs Exit -> title -> AUTOLOOP even with nosafety
                                            local ew, tries = w, 0
                                            local lcE = rlLoadCount or 0      -- (lua318, laptop grind 3 08:05)
                                            local function autoExit()
                                                if (rlLoadCount or 0) ~= lcE then return end   -- (lua318, laptop grind 3 08:05) a map load began: the screen is being torn down
                                                -- (lua277e, launch 37: 8 taps went nowhere - the helper only taps while the game is in
                                                -- front - and the screen sat there for 9 min until a crash) after 8 quick taps it keeps
                                                -- trying every 5 s for up to 5 min instead of giving up
                                                if not valid(ew) or tries >= 68 or rlQuitting then return end
                                                tries = tries + 1
                                                if tries == 9 then log("SAFETY NET: results screen still up after 8 taps (game not in front?) - retrying every 5 s") end
                                                pcall(function() local e = ew.Button_Exit; if valid(e) then e:SetFocus() end end)
                                                if ann and ann.dir then
                                                    RL_KEYSEQ = (RL_KEYSEQ or 0) + 1
                                                    local f = io.open(ann.dir() .. "\\key_request.txt", "w")
                                                    if f then f:write(string.format("%d ENTER %d\n", RL_KEYSEQ, os.time())); f:close() end
                                                end
                                                if tries <= 8 or tries % 6 == 0 then log("SAFETY NET: results screen -> Exit (ENTER tap " .. tries .. ")") end
                                                ExecuteWithDelay(tries < 8 and 1100 or 5000, function() ExecuteInGameThread(function() safe("auto exit", autoExit) end) end)
                                            end
                                            ExecuteWithDelay(400, function() ExecuteInGameThread(function() safe("auto exit", autoExit) end) end)   -- (lua232) sooner: tap 1 skips the count-up, tap 2 exits
                                        end
                                        if ms == 1500 and not (RL_FLAGS and (RL_FLAGS.autoretry or RL_FLAGS.nosafety)) then
                                            local rw, ticks, focused = w, 0, false
                                            local lcG = rlLoadCount or 0      -- (lua318, laptop grind 3 08:05)
                                            local function guard()
                                                if (rlLoadCount or 0) ~= lcG then log("SAFETY NET: Retry guard ended (map load) after " .. ticks .. " ticks"); return end   -- (lua318, laptop grind 3 08:05)
                                                if not valid(rw) then log("SAFETY NET: results screen gone, Retry guard ended after " .. ticks .. " ticks"); return end
                                                ticks = ticks + 1
                                                local b = try(function() return rw.Button_Retry end)
                                                if b and valid(b) then
                                                    local v0 = try(function() return b:GetVisibility() end)
                                                    pcall(function() b:SetIsEnabled(false) end)
                                                    pcall(function() b:SetVisibility(1) end)
                                                    pcall(function() b:SetRenderOpacity(0.0) end)
                                                    -- (lua230, retry probe 14:35: the R key (hold) still retried with the
                                                    -- button collapsed; it belongs to the button's whole slot) the slot too
                                                    pcall(function()
                                                        local slot = b:GetParent()
                                                        if slot and valid(slot) then slot:SetIsEnabled(false); slot:SetVisibility(1) end
                                                    end)
                                                    if ticks == 1 or (v0 ~= nil and v0 ~= 1) and ticks % 25 == 1 then
                                                        log("SAFETY NET: Retry guard tick " .. ticks .. ": visibility was " .. tostring(v0) .. " -> " .. tostring(try(function() return b:GetVisibility() end)))
                                                    end
                                                elseif ticks == 1 then log("SAFETY NET: Button_Retry not found on the results screen") end
                                                if not focused or ticks % 5 == 0 then
                                                    local e = try(function() return rw.Button_Exit end)
                                                    if e and valid(e) and not (try(function() return e:HasKeyboardFocus() end)) then pcall(function() e:SetFocus() end) end
                                                    focused = true
                                                end
                                                if ticks < 1500 and not rlQuitting then ExecuteWithDelay(200, function() ExecuteInGameThread(function() safe("retry guard", guard) end) end) end
                                            end
                                            guard()
                                            log("SAFETY NET: Retry guard on (results screen)")
                                            -- if Retry is ever pressed anyway, say so in the log
                                            if RL_FLAGS and RL_FLAGS.diag then pcall(function()   -- (lua256) diag only: a hook
                                                local rp = rw:GetClass():GetFullName():gsub("^%S+%s+", "")
                                                hookOnce(rp .. ":BndEvt__WB_BossChallenge_result_Button_Retry_K2Node_ComponentBoundEvent_4_OnButtonPressedEvent__DelegateSignature",
                                                    function() log("SAFETY NET FAILED: Retry was pressed on the results screen") end)
                                            end) end
                                        end
                                        if RL_FLAGS and RL_FLAGS.autoretry and ms == 3500 then
                                            local called = {}
                                            pcall(function() w:GetClass():ForEachFunction(function(f)
                                                local nm = f:GetFName():ToString()
                                                local l = nm:lower()
                                                if (l:find("retry") or l:find("restart") or l:find("again")) and (l:find("press") or l:find("releas") or l:find("click") or l:find("action")) then
                                                    local ok2 = pcall(function() w[nm](w) end); called[#called + 1] = nm .. (ok2 and "" or "(x)")
                                                end
                                            end) end)
                                            log("AUTORETRY: " .. (#called > 0 and table.concat(called, ", ") or "no Retry function found"))
                                            -- (lua201) the delegate calls don't press anything: put keyboard focus on Retry so the
                                            -- stress test's ENTER presses it (the focus starts on Exit)
                                            local b = try(function() local v = w.Button_Retry; if valid(v) then return v end end)
                                            local okF = b and pcall(function() b:SetFocus() end)
                                            local okK = b and pcall(function() b:SetKeyboardFocus() end)
                                            local inner = b and try(function() local v = b.Button_Action or b.Button; if valid(v) then return v end end)
                                            if inner then pcall(function() inner:SetFocus() end) end
                                            log(string.format("AUTORETRY: focus on Retry %s / %s%s", tostring(okF), tostring(okK), inner and " (+inner button)" or ""))
                                        end
                                    end
                                end
                            end) end) end)
                        end
                    end) end) end)
                end
            end)
            if not done then ExecuteWithDelay(500, tick) end      -- (lua127) was 1 s
        end)
    end
    ExecuteWithDelay(1000, tick)
end
local startTitleWait          -- defined with the title-menu code below
-- (lua204, second-arena-load crash, disassembly 10-18): SB-Win64-Shipping+0x41edceb is in the game-mode-for-URL step
-- of LoadMap (it loops over the URL options looking for "GAME="), and reads World->PersistentLevel->[0x268]->[0x1f98]
-- with the level's pointer NULL. The URL on the stack is the arena map again. A NULL there on a SECOND load of the same
-- map is what happens when the OLD arena world is still in memory (not garbage collected): the load picks up the
-- torn-down level. Census: which worlds and how many arena characters exist on the title map, before and after a forced
-- garbage collection, and right before the next arena load.
function rlWorldCensus(tag)
    local worlds = {}
    for _, w in ipairs(FindAllOf("World") or {}) do
        local n = try(function() return w:GetFullName() end) or "?"
        worlds[#worlds + 1] = (n:gsub("^World ", ""))
    end
    local chars, arena = 0, 0
    for _, c in ipairs(FindAllOf("SBCharacter") or {}) do
        chars = chars + 1
        local n = try(function() return c:GetFullName() end) or ""
        if not n:find("Lobby", 1, true) and not n:find("LOBBY", 1, true) then
            arena = arena + 1
            if arena <= 6 then
                -- (lua311) what state is the leftover body in? hidden (game pool), retired by us, dead, controlled, boss
                local a = try(function() return c:GetAddress() end)
                local hid = try(function() return c.bCharacterHiddenInGame end)
                local st = try(function() return c.InteractionState end)
                local ctl = try(function() local k = c.Controller; return k and valid(k) end)
                local fl = string.format(" hid=%s ret=%s st=%s ctl=%s boss=%s", tostring(hid), tostring(a and rlRetired and rlRetired[a] or false),
                    tostring(st), tostring(ctl or false), tostring((bossDef and try(function() return bossDef(c) ~= nil end)) or false))
                rlCensusNames = (rlCensusNames or "") .. " [" .. n:sub(1, 160) .. fl .. "]"
            end
        end
    end
    log(string.format("WORLDCENSUS %s: %d world(s): %s | SBCharacters %d (not on the title map: %d)%s", tag, #worlds, table.concat(worlds, ", "), chars, arena, rlCensusNames or ""))
    rlCensusNames = nil
    return worlds, arena
end
-- (lua207, second-load crash) the old arena world stays in memory on the title map (census, 10-18 03:00-03:35, with or
-- without hazards). Something outside the arena holds a pointer into it. REFSCAN walks the transient objects (game
-- instance, local player, viewport, widgets, subsystems) and the class defaults and logs every object / array
-- property that points at an object of the arena map. Debugflag "refscan" only (it takes a few seconds, in chunks).
local REF_SKIP_CLASS = { Texture2D = true, Font = true, FontFace = true, Material = true, MaterialInstanceConstant = true,
    StaticMesh = true, SkeletalMesh = true, SoundWave = true, SoundCue = true, AnimSequence = true, AnimMontage = true,
    NiagaraSystem = true, NiagaraEmitter = true, Function = true, Class = true, ScriptStruct = true, Enum = true,
    BlueprintGeneratedClass = true, WidgetBlueprintGeneratedClass = true, AnimBlueprintGeneratedClass = true,
    PhysicsAsset = true, Skeleton = true, DataTable = true, StringTable = true, CurveFloat = true, Package = true,
    BodySetup = true, MaterialFunction = true, TextureCube = true, LevelSequence = true, MovieScene = true }
-- (lua209) REFSCAN v2: every object outside the arena packages (not only transient / script ones), and the object
-- fields of struct properties one level deep (brushes, settings structs ...)
function rlRefScan(tag, token)
    token = token or "/E04"        -- (lua325) the leaked world's package path, e.g. "/Game/Art/BG/WorldMap/Level_P/B07"
    local cands = {}
    local t0 = os.clock()
    pcall(function()
        ForEachUObject(function(o)
            local n = try(function() return o:GetFullName() end) or ""
            if not n:find(token, 1, true) then
                local cn = n:match("^(%S+)") or ""
                if not REF_SKIP_CLASS[cn] then cands[#cands + 1] = o end
            end
        end)
    end)
    log(string.format("REFSCAN %s: %d candidate objects (%.1f s)", tag, #cands, os.clock() - t0))
    local propCache, hits, i, lc = {}, 0, 0, rlLoadCount
    local hitClass = {}
    local function inArena(v)
        if v == nil or type(v) ~= "userdata" then return false end
        local n = try(function() if v.GetFullName and valid(v) then return v:GetFullName() end end)
        if not n then return false end
        -- an object of the arena WORLD (map / sublevel packages), not an asset that just has E04 in its path
        if n:find(token, 1, true) then return n end
        return false
    end
    local function report(o, what, hit)
        hits = hits + 1
        local on = (try(function() return o:GetFullName() end) or "?")
        local cn = on:match("^(%S+)") or "?"
        hitClass[cn] = (hitClass[cn] or 0) + 1
        if hits <= 80 then log(string.format("REFSCAN HIT %s .%s -> %s", on:sub(1, 220), what, hit:sub(1, 200))) end
    end
    local function propsFor(o)
        local cl = try(function() return o:GetClass() end); if not cl then return {} end
        local key = try(function() return cl:GetAddress() end) or 0
        if propCache[key] then return propCache[key] end
        local list = {}
        local c, depth = cl, 0
        while c and valid(c) and depth < 14 do
            pcall(function() c:ForEachProperty(function(pr)
                local pt = try(function() return pr:GetClass():GetFName():ToString() end) or ""
                local n = pr:GetFName():ToString()
                if pt == "ObjectProperty" or pt == "ArrayProperty" or pt == "ClassProperty" or pt == "InterfaceProperty" or pt == "SetProperty" then
                    list[#list + 1] = { n = n, t = pt }
                elseif pt == "StructProperty" then
                    local sub = {}
                    pcall(function()
                        local st = pr:GetStruct()
                        st:ForEachProperty(function(sp)
                            local spt = try(function() return sp:GetClass():GetFName():ToString() end) or ""
                            if spt == "ObjectProperty" or spt == "ClassProperty" then sub[#sub + 1] = sp:GetFName():ToString() end
                        end)
                    end)
                    if #sub > 0 then list[#list + 1] = { n = n, t = pt, sub = sub } end
                end
            end) end)
            c = try(function() local sc = c:GetSuperStruct(); if valid(sc) then return sc end end); depth = depth + 1
        end
        propCache[key] = list
        return list
    end
    local function chunk()
        if rlLoadCount ~= lc then log("REFSCAN " .. tag .. ": stopped (map load) at " .. i .. "/" .. #cands); return end
        local stop = math.min(#cands, i + 500)
        while i < stop do
            i = i + 1
            local o = cands[i]
            if valid(o) then
                for _, p in ipairs(propsFor(o)) do
                    local v = try(function() return o[p.n] end)
                    if p.t == "ArrayProperty" or p.t == "SetProperty" then
                        if type(v) == "userdata" then pcall(function() v:ForEach(function(k, e)
                            local hit = inArena(try(function() return e:get() end))
                            if hit then report(o, p.n .. "[" .. tostring(k) .. "]", hit) end
                        end) end) end
                    elseif p.t == "StructProperty" then
                        if v then for _, f in ipairs(p.sub) do
                            local hit = inArena(try(function() return v[f] end))
                            if hit then report(o, p.n .. "." .. f, hit) end
                        end end
                    else
                        local hit = inArena(v)
                        if hit then report(o, p.n, hit) end
                    end
                end
            end
        end
        if i % 12500 == 0 then log(string.format("REFSCAN %s: progress %d/%d, %d hits", tag, i, #cands, hits)) end
        if i < #cands then ExecuteWithDelay(10, function() ExecuteInGameThread(chunk) end)
        else
            local parts = {}
            for k, v in pairs(hitClass) do parts[#parts + 1] = k .. "=" .. v end
            log(string.format("REFSCAN %s: done, %d hits (%.0f s) by holder class: %s", tag, hits, os.clock() - t0, table.concat(parts, ", ")))
        end
    end
    ExecuteWithDelay(15, function() ExecuteInGameThread(chunk) end)
end
-- (lua256, Fable diagnosis: no hooks on native functions) ClientRestart is native: the map-loaded setup below is now
-- called by a poll (rlRestartPoll: after every map load, the first player pawn in the NEW world) and a slow pawn watch
-- (respawn in the same world). debugflag "crhook" brings the hook back.
function rlOnClientRestart(self, NewPawn, why)   -- (lua487) why = "respawn" from the pawn watch
    if rlDownRespawn(why) then return end   -- (online) a down player stood up in the arena: no map load, no resetRun
    if rlLoadInProgress or rlQuiesced then
        log("QUIESCE cleared at ClientRestart (" .. string.format("%.1f", os.clock() - (rlLoadTrace or os.clock())) .. " s after load start)")
    end
    rlLoadInProgress, rlQuiesced = false, false
    rlBcSetupAddr = nil
    rlWatchGen = (rlWatchGen or 0) + 1      -- any selection watcher still running belongs to the old map: stop it
    getReadyAt, pendingWave1 = -100, nil
    rlWave1HoldUntil = nil                  -- (lua285) set again by the arena load-in / GET READY
    -- (lua288, scouting run 10-25 01:57 crash on exit to the title: UE4SS+0x71b7df right here) lua285's "make Eve damageable
    -- again" read the player pawn INSIDE ClientRestart, through a cached / first-found controller that can still be the old
    -- map's (its pawn already freed). Removed: a new map always builds a new pawn, which is damageable by default.
    -- (lua487) G13 fix 2: a same-world respawn during a run is a death the death watch missed. Eve is alive, so the run
    -- fails here with its result and the fail screen. No FinishExistBossChallenge on this path.
    if rlRespawnFails(why) then safe("respawn fail", function()
        log(string.format("RUN FAILED: Eve respawned in the arena on wave %d", (wave > 0 and wave) or rlRunLastWave or 0))
        rlRunFailed("respawn in the arena", "Eve was revived in the arena - the run is over")
    end) end
    local sboWave, sboSub = wave, rlRefilled   -- (lua486) the last run's wave and sub-boss for an SBO quit result (resetRun clears them)
    rlSboNoCount = nil                          -- (lua486) per map: set again below when SBO is installed
    safe("ClientRestart", function() resetRun("new map / respawn") end)
    -- (v18.2) only the arena map runs waves; on the title screen (map "Lobby") nothing run-related may start
    local worldName = try(function() return self:get():GetWorld():GetFName():ToString() end) or "?"
    local isLobby = worldName:lower() == "lobby"
    local runMap = (not isLobby) and rlDifficulty ~= nil and rlRunArmed == true
    local sboStart = rlRunArmedBy == "sbo"      -- (lua488) armed at the pre-hook from SBO's request (rlSboStart)
    -- (lua344) the stage the game really loaded decides the difficulty
    if runMap then
        local U = worldName:upper()
        local md = (U == "E04" and 1) or (U:find("^E05") and 2) or (U:find("^MATRIX_XI") and 3) or (U == "B07" and 4) or (U == "C05" and 5) or (U:find("^NK_") and 5) or nil
        if not md and sboStart then runMap = false end   -- (lua488) SBO's start is a run only on a stage world
        if md and md ~= rlDifficulty then
            log(string.format("STAGE MISMATCH: armed as difficulty %s but the game loaded %s (difficulty %d's stage) -> the run plays as difficulty %d", tostring(rlDifficulty), worldName, md, md))
            rlDifficulty = md
            if md ~= 5 then rlFinalChallenge = false; rlFinalAtStart = nil; if hz then hz.MIN, hz.MAX = 2, 5 end end
        end
    end
    -- (lua488) SBO's start on a world outside the stage table (the title, a co-op save outside the stage worlds): not a
    -- run, no difficulty kept. The title keeps rlDifficulty otherwise, which would open its next Boss Challenge list as
    -- SP's. Story worlds share stage names (the Xion camp's co-op save is E04, D1's stage): this check does not stop a
    -- request armed on a load into such a world. SBO writes its request after its reload, right before its start.
    if sboStart and not runMap then
        log("SBO mode: map " .. worldName .. " is no stage world -> not a run")
        rlDifficulty, rlFinalChallenge = nil, false
    end
    -- (lua337) the stage the game really loaded decides Omega (Omega = BC_RL_D6 on Scarlet's NIKKE stage, map NK_*)
    if runMap and rlDifficulty == 5 then
        local omegaMap = worldName:upper():find("^NK_") ~= nil
        if rlFinalChallenge and not omegaMap then
            rlFinalChallenge = false; rlFinalAtStart = nil
            if hz then hz.MIN, hz.MAX = 2, 5 end
            log("OMEGA MISMATCH: armed as Omega but the game loaded " .. worldName .. " (not Omega's stage) -> plain difficulty 5 run")
        elseif omegaMap and not rlFinalChallenge then
            rlFinalChallenge = true
            if hz then hz.MIN, hz.MAX = 4, 6 end
            log("OMEGA PROTOCOL run (the game loaded Omega's stage " .. worldName .. ")")
        end
        rlOmegaMapChecked = omegaMap
    else rlOmegaMapChecked = nil end
    -- (lua451, laptop grind 11-12 07:25: run 2 of a session had no ARENA LOAD-IN at all - Eve stood on the ramp 44 m out for 25 s,
    -- no GET READY, wave 1 never counted): rlRunOver from the last run stayed true until startDeathWatch (8 s after the map load),
    -- and the load-in's first tick stopped on it. A confirmed run map starts a new run, as the first run of a session does.
    -- (lua487) polish: rlRunLastWave goes too. Until startDeathWatch (8 s later) it held the last run's wave, so a same-world
    -- pawn change in that window failed the new run with the old wave in rlRecord and in the SBO result.
    if runMap then rlRunOver = false; rlProbePrevAt = nil; rlRunLastWave = nil end   -- (lua451) and no WAVEGAP measured from the last run's last wave
    if rlApplyArena then pcall(rlApplyArena, runMap and rlDifficulty or nil, "map load") end   -- (lua281)
    if runMap and rlSpawnCalibrate then pcall(rlSpawnCalibrate, rlLoadCount or 0) end            -- (lua281b)
    if runMap and rlArenaLoadIn and not (RL_FLAGS and RL_FLAGS.noloadin) then pcall(rlArenaLoadIn, rlLoadCount or 0) end   -- (lua284)
    -- (lua70) a run re-armed by "Retry" must come back to the same map the run was on (not a story save loaded
    -- from the title a few seconds after quitting a run)
    if runMap and rlRunArmedBy == "retry" and worldName ~= rlLastRunMap then
        log("retry window: map " .. worldName .. " is not the run map (" .. tostring(rlLastRunMap) .. ") -> not a run")
        runMap = false
    end
    rlRunArmedBy = nil
    rlRunActive = runMap                    -- (lua70) the one place a run is confirmed (pre-hook set it provisionally)
    if runMap then rlSboRun = sboStart; rlSboRunLoad = rlLoadCount end  -- (lua488 P2) a run SBO's start armed: true until the next story map (fix 2: the map load it came with)
    -- (lua143, user 10-17 02:15) camp jukebox: every Survival Protocol track unlocked on the reward sheet is also a camp
    -- turntable track. Each one is gated (like the game's own extra LPs) by a hidden LP item, SP_LP_<id>; on any
    -- story map the script hands over the LPs of every unlocked track (MaxAmount 1, so repeats change nothing)
    if not runMap and not isLobby and menu and menu.unlockedTracks then
        ExecuteWithDelay(9000, function() ExecuteInGameThread(function() safe("camp LPs", function()
            pcall(menu.load)
            local list, n = menu.unlockedTracks(), 0
            for _, id in ipairs(list) do if runZoneEvent(13, "RL_ItemA_LP_" .. id) then n = n + 1 end end
            log(string.format("camp jukebox: %d of %d unlocked tracks handed over as turntable LPs (%s)", n, #list, worldName))
        end) end) end)
    end
    if runMap then
        rlLastRunMap = worldName
        -- (lua141) the pre-hook may not have armed this run (screen already closed): decide Omega here as well
        if not rlFinalChallenge and rlDifficulty == 5 and rlOmegaMapChecked ~= false and os.clock() - (rlFinalAtStart or -100) < 40
           and menu and menu.allCollected and menu.allCollected() then
            rlFinalChallenge = true
            if hz then hz.MIN, hz.MAX = 4, 6 end
            log("OMEGA PROTOCOL run (decided at map load)")
        end
        if ann and ann.startHelper then safe("voice helper", ann.startHelper) end
    end
    -- (lua486) SBO mode: every map load ends the last run, so an armed run with no result yet was quit (the title or
    -- the co-op save SBO reloads). A run map arms the run SBO asked for, once the tier the game loaded is known.
    if rlSbo then rlSboResult("quit", sboWave, sboSub) end
    if runMap and RL_SBO and not AUTOTEST and RL_SBO.installed() then
        safe("SBO mode arm", function()
            local req, why = RL_SBO.request()
            local word                          -- (lua488) set for a refusal SBO waits for
            if req then rlSbo, why, word = RL_SBO.arm(req, RL_SBO.last_result_run(), function(t) return menu and menu.unlocked and menu.unlocked(t, true) end, rlFinalChallenge and 6 or rlDifficulty) end
            if rlSbo then log(string.format("SBO mode: armed %s tier %d role %s", rlSbo.run, rlSbo.tier, rlSbo.role))
            else log("SBO mode: not armed (" .. tostring(why) .. ")") end
            if word and sboStart then rlSboRefuse(req, word) end   -- (lua488) SBO's start: tell SBO (why=stage)
        end)
        rlSboNoCount = not rlSbo   -- (lua486) a refused request or the Retry hop: this run counts nothing (rlRecord)
    end
    -- (lua488) SBO mode stale guard: the request's run is seen at every ClientRestart. SBO writes a new run on the co-op
    -- save after any reload, right before its start, so only the next map load arms it (rlSboStart). A request left by a
    -- crash is seen at the title's ClientRestart and never arms a later load. A request left by a failed start is armed
    -- by the next load's pre-hook before this block sees it: SBO removes the request after a refused start.
    if RL_SBO and not AUTOTEST and rlSboInstalled() then safe("SBO mode seen", function()
        local req = RL_SBO.request()
        if req then rlSboSeenRun = req.run end
    end) end
    if not isLobby and not runMap and rlDifficulty then
        log("not a Survival Protocol run (map " .. worldName .. ") -> difficulty cleared")
        rlDifficulty = nil
    end
    rlRunArmed = false
    -- Retry on the results / death screen goes arena -> LOBBY -> arena within a few seconds: keep the run armed
    -- (lua488 P2) not on LOBBY in passing after an SBO run (SBO's reload): SP's menu never opens in SBO mode
    if isLobby and rlWasRunMap and not rlSboRun then rlRetryArmUntil = os.clock() + 8 else rlRetryArmUntil = -1 end
    if isLobby and rlWasRunMap and not rlSboRun then rlBackFromRun = os.clock() end   -- (lua111) the list that opens next is ours
    if isLobby then RL_TITLE_TRACE_AT = os.clock() end                 -- (lua237) 120 s of TITLETRACE on the title map
    -- (lua237, Vera P1.5: "Just Warming Up" still set on the title after a pause-quit) the run difficulty is kept only
    -- for the Retry hop (arena -> LOBBY -> arena within 8 s); still on the title map 12 s later -> cleared
    if isLobby and rlWasRunMap and rlDifficulty then
        local lc = rlLoadCount
        ExecuteWithDelay(12000, function() ExecuteInGameThread(function()
            if rlLoadCount == lc and rlDifficulty and not rlBcSetupAddr then
                rlDifficulty = nil; log("back on the title map -> run difficulty cleared")
            end
        end) end)
    end
    if runMap then
        if rlBgmMute then rlBgmMute(true) end
        rlMusicEvent("start") -- Start at arena load, not after the first enemy batch.
    elseif rlBgmMute then rlBgmMute(false) end
    rlWasRunMap = runMap
    log("ClientRestart on map " .. worldName .. (runMap and " (Survival Protocol run)" or ""))
    if RL_FLAGS and RL_FLAGS.dekprobe and not rlDekProbed then   -- (lua455) read-only look at DekCNS's ModActor
        ExecuteWithDelay(15000, function() ExecuteInGameThread(function() safe("dekprobe", function()
            if rlDekProbed then return end
            local all = FindAllOf("ModActor_C") or {}
            local n = 0
            for _, a in ipairs(all) do
                local full = try(function() return a:GetFullName() end) or "?"
                n = n + 1
                log("DEKPROBE actor: " .. full)
                if full:find("DekCNS") or full:find("CNS") then
                    rlDekProbed = true
                    local cls = a:GetClass()
                    local fns, props = {}, {}
                    pcall(function() cls:ForEachFunction(function(f) fns[#fns + 1] = f:GetFName():ToString() end) end)
                    pcall(function() cls:ForEachProperty(function(p) props[#props + 1] = p:GetFName():ToString() end) end)
                    log("DEKPROBE class " .. (try(function() return cls:GetFullName() end) or "?") .. " | " .. #fns .. " functions: " .. table.concat(fns, ", "))
                    log("DEKPROBE properties (" .. #props .. "): " .. table.concat(props, ", "))
                end
            end
            log("DEKPROBE: " .. n .. " ModActor_C found")
        end) end) end)
    end
    -- (lua271, active test 10-22 16:31 "returned to the SP menu, it showed the Boss Rush list with Mann icons for a few
    -- seconds"): the list comes back ~7 s after this, the returned-list check found it only then. Back from a run: the
    -- curtain goes up right away (timed, 9 s - it drops by itself if no list comes); the check raises it again as before.
    if isLobby and rlBackFromRun and os.clock() - rlBackFromRun < 30 and not (RL_FLAGS and RL_FLAGS.bchook) then
        local lc = rlLoadCount
        ExecuteWithDelay(200, function() ExecuteInGameThread(function()
            if rlLoadCount ~= lc then return end
            if menu and menu.curtain then safe("menu curtain (back from run)", function() menu.curtain(true, 9000) end) end
        end) end)
    end
    if not runMap then pcall(rlRetryDump, "title map loaded") end
    -- (lua488 P2) SBO mode: SBO's reload goes from the arena through LOBBY to the co-op save, so the title's census below
    -- does not run after an SBO run. The first story map after it runs the same check. A world named like the run map
    -- that is not the loaded map's own world is the old arena (the Xion camp's co-op save is E04, D1's stage):
    -- rlArenaLeaked, SBO's next start is refused (rlSboStart).
    -- (lua488 P2 fix 1, fix 2) a ClientRestart with no map load since the run map is no new map: the SBO run goes on.
    -- The default ClientRestart hook passes no why on every possess (a revive in the arena too). The pawn watch passes "respawn".
    if rlSboRun and not runMap and not isLobby and rlLoadCount ~= rlSboRunLoad then
        rlSboRun = false
        local lc, arena = rlLoadCount, rlLastRunMap
        ExecuteWithDelay(2500, function() ExecuteInGameThread(function() safe("world census (SBO)", function()
            if rlLoadCount ~= lc then return end
            rlWorldCensus("co-op save after an SBO run")
            local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
            if not (RL_FLAGS and RL_FLAGS.nogc) and valid(ksl) then
                pcall(function() ksl:CollectGarbage() end); log("WORLDCENSUS: full garbage collection requested")
                rlWCache = {}; rlGcHoldUntil = os.clock() + 2.0   -- (lua371) cached widgets may be freed by this GC
            end
            ExecuteWithDelay(3000, function() ExecuteInGameThread(function() safe("world census (SBO) 2", function()
                if rlLoadCount ~= lc then return end
                local n = (worldName == arena) and -1 or 0
                for _, w in ipairs(rlWorldCensus("co-op save after GC") or {}) do if w:match("([^%./]+)$") == arena then n = n + 1 end end
                if n > 0 then
                    rlArenaLeaked = true
                    log("SAFETY NET: the old arena (" .. tostring(arena) .. ") is still in memory after SBO's reload - SBO's next start is refused until a restart")
                    if ann and ann.splash then ann.splash("RESTART REQUIRED", "Known beta issue: please restart the game to play another Survival Protocol run", { 1.0, 0.35, 0.25 }, 6.0) end
                end
            end) end) end)
        end) end) end)
    end
    -- (lua204) back on the title map after a run: census, ask for a full garbage collection, census again
    if isLobby and rlLastRunMap and not rlSboRun then   -- (lua488 P2) not on LOBBY in passing after an SBO run
        local lc = rlLoadCount
        ExecuteWithDelay(2500, function() ExecuteInGameThread(function() safe("world census", function()
            if rlLoadCount ~= lc then return end
            rlWorldCensus("title after a run")
            if not (RL_FLAGS and RL_FLAGS.nogc) then
                local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
                if valid(ksl) then
                    pcall(function() ksl:CollectGarbage() end); log("WORLDCENSUS: full garbage collection requested")
                    rlWCache = {}; rlGcHoldUntil = os.clock() + 2.0   -- (lua371) cached widgets may be freed by this GC: look them up again, 2 s later
                end
                ExecuteWithDelay(3000, function() ExecuteInGameThread(function() safe("world census 2", function()
                    if rlLoadCount ~= lc then return end
                    local ws = rlWorldCensus("title after GC")
                    -- (lua309, laptop grind 08:15) any non-Lobby world left after the GC is a leaked arena (D2-D5 / Omega paths have no "/Level_P/")
                    for _, n in ipairs(ws or {}) do if not n:find("/Lobby/", 1, true) and not n:find("/Temp/", 1, true) then rlArenaLeaked = true end end
                    if rlArenaLeaked then log("SAFETY NET: the old arena is still in memory - a new run would crash; the entry now asks for a restart") end
                    local leaked = false
                    for _, n in ipairs(ws or {}) do if n:find("E04", 1, true) then leaked = true end end
                    if leaked and RL_FLAGS and RL_FLAGS.refscan then safe("refscan", function() rlRefScan("after run") end) end
                    -- (lua325, Schizo 16:13 "let's fix it" - the second-run crash): every leaked arena world gets a LEAKSCAN once per map:
                    -- (a) what of it survived the GC (object count by class, and which carry the RootSet / Standalone flags),
                    -- (b) REFSCAN: which objects OUTSIDE it still point INTO it (object / array / struct properties). Runs in chunks on the title.
                    if rlArenaLeaked and not (RL_FLAGS and RL_FLAGS.noleakscan) and rlLeakScanLoad ~= rlLoadCount then
                        rlLeakScanLoad = rlLoadCount
                        for _, wn in ipairs(ws or {}) do
                            if not wn:find("/Lobby/", 1, true) and not wn:find("/Temp/", 1, true) then
                                local token = wn:match("^(.-)%.") or wn
                                safe("leakscan", function()
                                    local byClass, total, rooted, standalone, names = {}, 0, 0, 0, {}
                                    pcall(function() ForEachUObject(function(o)
                                        local n = try(function() return o:GetFullName() end) or ""
                                        if n:find(token, 1, true) then
                                            total = total + 1
                                            local cn = n:match("^(%S+)") or "?"
                                            byClass[cn] = (byClass[cn] or 0) + 1
                                            local r = try(function() return o:HasAnyInternalFlags(0x40000000) end)       -- EInternalObjectFlags::RootSet (4.26)
                                            local st = try(function() return o:HasAnyFlags(0x2) end)                       -- RF_Standalone
                                            if r then rooted = rooted + 1; if #names < 12 then names[#names + 1] = "ROOT " .. n:sub(1, 160) end end
                                            if st then standalone = standalone + 1; if #names < 12 then names[#names + 1] = "STANDALONE " .. n:sub(1, 160) end end
                                            -- (lua327) name every survivor that is not the world's own skeleton (which effect / actor / component is it?)
                                            if not ({ Package = 1, World = 1, Level = 1, WorldSettings = 1, MapBuildDataRegistry = 1, LightMapTexture2D = 1, ShadowMapTexture2D = 1, Model = 1 })[cn] and #names < 24 then
                                                local extra = ""
                                                if cn == "NiagaraComponent" then
                                                    extra = " | asset " .. tostring(try(function() return o:GetAsset():GetFullName() end) or try(function() return o.Asset:GetFullName() end) or "?")
                                                        .. " | active " .. tostring(try(function() return o:IsActive() end)) .. " | autodestroy " .. tostring(try(function() return o.bAutoDestroy end))
                                                end
                                                names[#names + 1] = "SURVIVOR " .. n:sub(1, 200) .. extra
                                            end
                                        end
                                    end) end)
                                    local parts = {}
                                    for k, v in pairs(byClass) do parts[#parts + 1] = { k, v } end
                                    table.sort(parts, function(x, y) return x[2] > y[2] end)
                                    local top = {}
                                    for i2 = 1, math.min(30, #parts) do top[#top + 1] = parts[i2][1] .. "=" .. parts[i2][2] end
                                    log(string.format("LEAKSCAN %s: %d objects of the old arena survived the GC | rooted %d, standalone %d | by class: %s", token, total, rooted, standalone, table.concat(top, ", ")))
                                    for _, x in ipairs(names) do log("LEAKSCAN flag: " .. x) end
                                end)
                                safe("leakscan refs", function() rlRefScan("leak " .. token, token) end)
                                break
                            end
                        end
                    end
                end) end) end)
            end
        end) end) end)
    end
    if runMap and rlPauseWatch then safe("pause watch", rlPauseWatch)        -- (lua70) only during a run
    else pauseGen = pauseGen + 1 end
    -- the first enemy (and any test-build boss) is built while the map loads, before Eve is near: watch the
    -- spawn point until it has been counted as wave 1
    -- (v18.8) the game crashed ~5 s after a Retry load while other mods (DekCNS) were still initialising and our
    -- watch loops were already touching freshly built bodies: start the run loops 8 s after the map is up instead
    rlLoopStartGen = (rlLoopStartGen or 0) + 1
    rlBossStarted = {}; rlClearGen = (rlClearGen or 0) + 1; rlCoopPBAt = {}   -- (lua487) the host's PB stamps of an earlier run never count in this one
    rlDown, rlDownAsk = nil, nil   -- (online) nobody is down in a new run
    rlJoined = nil   -- (online) the first wave this player plays in the new run (nil = present from the start, joined=1)
    if runMap then safe("choose bosses", rlChooseBosses) end
    if runMap then
        local myGen = rlLoopStartGen
        ExecuteWithDelay(8000, function() ExecuteInGameThread(function()
            if myGen ~= rlLoopStartGen or not rlWasRunMap then return end
            safe("run loops start", function()
                startBossWatch(180, true)
                startDeathWatch()
                if autotestStart then autotestStart() end
                if rlRetireWatch then rlRetireWatch(myGen) end
                if hz and hz.prewarm then hz.ARENA = ARENA; hz.prewarm() end   -- (lua125) tint / boss mood / effect lookups up front
                if rlTierAbilitiesStart then rlTierAbilitiesStart() end           -- (lua129)
                rlSeedEveGravBase(getPawn())                                       -- (lua487) G13 fix 1: before any hazard or modifier
                if rlFallGuard then rlFallGuard(myGen) end                         -- (lua237)
                if rlEdgeGuard then rlEdgeGuard(myGen) end                         -- (lua281) Difficulty 2 arena edge
                if rlEBStart then rlEBStart(myGen) end                             -- (lua283) enemy behaviour tracking
                log("run loops started (8 s after map load)")
                if rlArena and rlArena.key == "nk" and not rlSpawnProbeDone then   -- (lua429) SPAWNPOINT PROBE, once per game session
                    rlSpawnProbeDone = true
                    ExecuteWithDelay(12000, function() ExecuteInGameThread(function() safe("spawnpoint probe", function()
                        local C = (rlArena and rlArena.centre) or { X = 100, Y = -100, Z = 220 }
                        local rows, n, total = {}, 0, 0
                        for _, a in ipairs(FindAllOf("Actor") or {}) do
                            total = total + 1
                            local nm = try(function() return a:GetFName():ToString() end) or ""
                            local cn = className(a) or ""
                            local l1, c1 = nm:lower(), cn:lower()
                            if l1:find("spawn") or c1:find("spawn") or l1:find("zone") or c1:find("zone") or nm:find("^NK_") then
                                local l = try(function() return a:K2_GetActorLocation() end)
                                local d = l and math.sqrt((l.X - C.X) ^ 2 + (l.Y - C.Y) ^ 2) / 100 or -1
                                rows[#rows + 1] = { d = d, s = string.format("%s [%s] X=%.0f Y=%.0f Z=%.0f %.1f m", nm, cn, l and l.X or 0, l and l.Y or 0, l and l.Z or 0, d) }
                            end
                        end
                        table.sort(rows, function(a, b) return a.d < b.d end)
                        log(string.format("SPAWNPOINT PROBE: %d of %d actors match (nearest the Omega centre first)", #rows, total))
                        for i = 1, math.min(#rows, 150) do log("SPAWNPOINT " .. rows[i].s) end
                    end) end) end)
                end
            end)
        end) end)
    else
        deathGen = deathGen + 1
    end
    log("map loaded; run difficulty: " .. (rlDifficulty and DIFFICULTIES[rlDifficulty].name or "none (plain boss challenge / title)"))
    -- (lua280c, Difficulty 2 recon 10-23) debugflag "arenaprobe": in a PLAIN boss challenge (no Survival run, not the title) log
    -- the arena read-only - Eve's position every second + the floor box every 10 s, and once (10 s in) every character's class and
    -- position (the stage boss = its spawn point) and the post-process volume / light counts. Nothing is spawned or changed.
    if not rlDifficulty and not isLobby and RL_FLAGS and RL_FLAGS.arenaprobe and rlArenaProbe then rlArenaProbe(rlLoadCount or 0) end
    -- (v18.9) the title wait scans widgets (FindAllOf WB_Lobby_C) every 2 s: only on the title map, and never across
    -- a map load (Retry goes arena -> LOBBY -> arena within ~2 s; a scan during that load crashed the game twice)
    if isLobby then startTitleWait() elseif rlCancelTitleWait then rlCancelTitleWait() end
end
function rlArenaProbe(lc)
    log("ARENAPROBE on (read-only): walk the whole floor and the edges; summary every 10 s")
    local box, n, t0 = nil, 0, os.clock()
    local function tick()
        if (rlLoadCount or 0) ~= lc or rlDifficulty then log("ARENAPROBE off (map change / run)"); return end
        ExecuteInGameThread(function() pcall(function()
            if rlGamePausedNow then return end
            local p = getPawn(); if not (p and p:IsValid()) then return end
            local l = p:K2_GetActorLocation(); n = n + 1
            if not box then box = { x0 = l.X, x1 = l.X, y0 = l.Y, y1 = l.Y, z0 = l.Z, z1 = l.Z } end
            box.x0, box.x1 = math.min(box.x0, l.X), math.max(box.x1, l.X); box.y0, box.y1 = math.min(box.y0, l.Y), math.max(box.y1, l.Y)
            box.z0, box.z1 = math.min(box.z0, l.Z), math.max(box.z1, l.Z)
            log(string.format("ARENAPROBE eve X=%.0f Y=%.0f Z=%.0f", l.X, l.Y, l.Z))
            if n % 10 == 0 then
                log(string.format("ARENAPROBE box X %.0f..%.0f Y %.0f..%.0f Z %.0f..%.0f | centre X=%.0f Y=%.0f | size %.0f x %.0f m, height range %.1f m",
                    box.x0, box.x1, box.y0, box.y1, box.z0, box.z1, (box.x0 + box.x1) / 2, (box.y0 + box.y1) / 2, (box.x1 - box.x0) / 100, (box.y1 - box.y0) / 100, (box.z1 - box.z0) / 100))
            end
            if n == 10 or n == 60 then
                local parts = {}
                for _, c in ipairs(FindAllOf("SBCharacter") or {}) do pcall(function()
                    if c ~= p then local cl = c:K2_GetActorLocation()
                        parts[#parts + 1] = string.format("%s X=%.0f Y=%.0f Z=%.0f hidden=%s", c:GetClass():GetFName():ToString(), cl.X, cl.Y, cl.Z, tostring(c.bHidden)) end
                end) end
                log("ARENAPROBE characters (" .. #parts .. "): " .. table.concat(parts, " | "):sub(1, 3000))
                local cnt = {}
                for _, k in ipairs({ "PostProcessVolume", "PointLightComponent", "SpotLightComponent", "RectLightComponent", "DirectionalLightComponent", "SkyLightComponent", "ExponentialHeightFogComponent" }) do
                    local ok, list = pcall(FindAllOf, k); cnt[#cnt + 1] = k .. " " .. tostring(ok and list and #list or 0)
                end
                log("ARENAPROBE counts: " .. table.concat(cnt, ", "))
            end
        end) end)
        if os.clock() - t0 < 900 then ExecuteWithDelay(1000, tick) else log("ARENAPROBE off (15 min)") end
    end
    ExecuteWithDelay(8000, tick)
end
-- (lua257, bisect 10-19 18:39-19:17) the polled version crashed 3 of 3 launches (stress51: one crash right after the
-- polled setup ran 3.7 s into the arena load); with the hook back (debugflag crhook) lua256 won 5 of 5 with no crash
-- (stress52). The hook is the default again; debugflag "crpoll" selects the poll.
if not (RL_FLAGS and RL_FLAGS.crpoll) then
    -- (lua304, laptop grind 05:50) the hook body runs one game-thread tick later, outside the ProcessEvent hook dispatch:
    -- UE4SS.dll+0xc6a5a0 (null read, stack +0x53c517 <- +0x5364e5 <- +0x7e0a89 ProcessEvent hook) hit right after this
    -- callback returned on the title load (stress72 launch 2, stress71 launch 15). Only the controller is read inside the hook.
    if RL_FLAGS and RL_FLAGS.crinline then
        RegisterHook("/Script/Engine.PlayerController:ClientRestart", function(self, NewPawn) rlOnClientRestart(self, NewPawn) end)
        log("ClientRestart: hooked, inline (debugflag crinline)")
    else
        RegisterHook("/Script/Engine.PlayerController:ClientRestart", function(self, NewPawn)
            local pc = nil
            pcall(function() pc = self:get() end)
            rlCrumb("ClientRestart hook (deferred)")
            ExecuteInGameThread(function()
                if not (pc and pc:IsValid()) then log("ClientRestart (deferred): controller gone - skipped"); return end
                safe("ClientRestart (deferred)", function() rlOnClientRestart({ get = function() return pc end }, nil) end)
            end)
        end)
        log("ClientRestart: hooked, body deferred one game-thread tick (lua304)")
    end
else
    function rlRestartPoll(why)
        local oldWorld = nil
        if why ~= "mod start" then pcall(function() local pc = rlGetPC(); if pc and pc:IsValid() then oldWorld = pc:GetWorld():GetAddress() end end) end
        rlRestartGen = (rlRestartGen or 0) + 1
        local gen, t0 = rlRestartGen, os.clock()
        local function tick()
            if gen ~= rlRestartGen or rlQuitting then return end
            local fired = false
            safe("restart poll", function()
                rlDropPC()
                local pc = rlGetPC()
                if not (pc and pc:IsValid()) then return end
                local pawn = try(function() return pc.Pawn end)
                if not (pawn and valid(pawn) and pawn:IsValid()) then return end
                local wa = try(function() return pc:GetWorld():GetAddress() end)
                if not wa or wa == oldWorld then return end
                local wn = try(function() return pc:GetWorld():GetFName():ToString() end)
                if not wn then return end
                rlLastRestartPawn, rlLastRestartWorld = pawn:GetAddress(), wa
                fired = true
                rlCrumb("ClientRestart (polled) " .. wn)
                rlOnClientRestart({ get = function() return pc end }, nil)
            end)
            if not fired and os.clock() - t0 < 120 then ExecuteWithDelay(200, tick) end
        end
        ExecuteWithDelay(why == "mod start" and 50 or 200, tick)
    end
    rlRestartPoll("mod start")
    -- respawn in the same world (a new pawn possessed without a map load): checked once a second
    local function pawnWatch()
        if rlQuitting then return end
        safe("pawn watch", function()
            if rlLoadInProgress or not rlLastRestartWorld then return end
            local pc = rlGetPC(); if not (pc and pc:IsValid()) then return end
            local pawn = try(function() return pc.Pawn end)
            if not (pawn and valid(pawn) and pawn:IsValid()) then return end
            local pa = pawn:GetAddress()
            local wa = try(function() return pc:GetWorld():GetAddress() end)
            if pa ~= rlLastRestartPawn and wa == rlLastRestartWorld then
                rlLastRestartPawn = pa
                rlCrumb("ClientRestart (polled respawn)")
                rlOnClientRestart({ get = function() return pc end }, nil, "respawn")   -- (lua487) G13 fix 2
            end
        end)
        ExecuteWithDelay(1000, pawnWatch)
    end
    ExecuteWithDelay(3000, pawnWatch)
    log("ClientRestart: polled (lua256, no hook)")
end

-------------------------------------------------------------------------------
-- hotkeys
-------------------------------------------------------------------------------
local function bind(key, label, fn)
    RegisterKeyBind(key, { ModifierKey.CONTROL }, function() ExecuteInGameThread(function() safe(label, fn) end) end)
end
-- (lua144, user 10-17 02:32) CLEAN FOOTAGE MODE for recording title-video clips: [Ctrl+H] hides every on-screen UI
-- widget (the game's HUD, boss bars, markers, prompts and our own splash / counter / modifier panel), re-checked twice
-- a second so new widgets vanish too; [Ctrl+H] again puts everything back exactly as it was
rlClean = rlClean or { on = false, saved = {}, gen = 0 }
local function cleanPass()
    local n = 0
    for _, wdg in ipairs(FindAllOf("UserWidget") or {}) do
        if valid(wdg) then
            local a = wdg:GetAddress()
            if rlClean.saved[a] == nil then
                local o = try(function() return wdg:GetRenderOpacity() end)
                rlClean.saved[a] = { w = wdg, o = (type(o) == "number") and o or 1.0 }
            end
            pcall(function() wdg:SetRenderOpacity(0.0) end); n = n + 1
        end
    end
    return n
end
local function cleanLoop(gen)
    if gen ~= rlClean.gen or not rlClean.on then return end
    ExecuteInGameThread(function()
        if gen ~= rlClean.gen or not rlClean.on then return end
        if getPawn() and os.clock() - (rlCleanLoadAt or -100) > 6 then safe("clean footage", cleanPass) end
        ExecuteWithDelay(500, function() cleanLoop(gen) end)
    end)
end
bind(Key.H, "clean footage", function()
    rlClean.on = not rlClean.on; rlClean.gen = rlClean.gen + 1
    if rlClean.on then
        rlClean.saved = {}
        if ann and not rlClean.annSaved then                  -- our splashes / banners would fade in for a moment: mute them
            rlClean.annSaved = {}
            for _, k in ipairs({ "splash", "counter", "banner", "modsPanel" }) do
                if type(ann[k]) == "function" then rlClean.annSaved[k] = ann[k]; ann[k] = function() end end
            end
        end
        local n = cleanPass()
        log("CLEAN FOOTAGE MODE on: " .. n .. " UI widgets hidden ([Ctrl+H] again to bring them back)")
        cleanLoop(rlClean.gen)
    else
        local n = 0
        for _, s in pairs(rlClean.saved) do if valid(s.w) then pcall(function() s.w:SetRenderOpacity(s.o) end); n = n + 1 end end
        rlClean.saved = {}
        if ann and rlClean.annSaved then for k, f in pairs(rlClean.annSaved) do ann[k] = f end; rlClean.annSaved = nil end
        log("CLEAN FOOTAGE MODE off: " .. n .. " UI widgets restored")
    end
end)
-- (lua145) [Ctrl+J] camp jukebox check: steps the turntable through every track the game currently allows and logs them
bind(Key.J, "turntable check", function()
    local lib = StaticFindObject("/Script/SB.Default__SBBlueprintLibrary")
    local lpd = FindFirstOf("SBLocalPlayerData")
    local function cur() return tostring(try(function() return lpd.TurntableSoundAlias:ToString() end)) .. " #" .. tostring(try(function() return lib:GetTurntableMusicIndex() end)) end
    log("TURNTABLE start: " .. cur())
    local seen, list = {}, {}
    for i = 1, 60 do
        pcall(function() lib:TurntableNextMusic(false) end)
        local c = cur(); list[#list + 1] = c
        local a = c:match("^(%S+)"); if seen[a] then break end; seen[a] = true
    end
    log("TURNTABLE tracks (" .. #list .. "): " .. table.concat(list, ", "))
end)
bind(Key.F8, "Census", function()
    local pawn = getPawn(); if not pawn then return end
    local here = pawn:K2_GetActorLocation()
    for _, c in ipairs(FindAllOf("Pawn") or {}) do
        if valid(c) then
            local d = dist3d(c:K2_GetActorLocation(), here)
            if d <= 60 or className(c):find("Gorilla") or className(c):find("Behemoth") or className(c):find("_B_") then
                local chain, k = {}, try(function() return c:GetClass():GetSuperStruct() end)
                for _ = 1, 4 do if not k or not valid(k) then break end; chain[#chain + 1] = k:GetFName():ToString(); k = try(function() return k:GetSuperStruct() end) end
                log(string.format("  %5.1fm  %s < %s | state=%s%s", d, className(c), table.concat(chain, " < "),
                    tostring(try(function() return c.CharacterObjectState end)), (try(function() return isMob(c) end)) and " MOB" or ""))
            end
        end
    end
    log(string.format("POSITION X=%.0f Y=%.0f Z=%.0f  arena dist %.0fm", here.X, here.Y, here.Z, dist3d(here, ARENA)))
end)
-- after a hot reload inside the arena, log a census once (dev aid; harmless otherwise)
ExecuteWithDelay(3000, function()
    ExecuteInGameThread(function()
        safe("auto census", function()
            if not rlRunActive then return end      -- (lua70) never in story play
            local pawn = getPawn(); if not pawn then return end
            if dist3d(pawn:K2_GetActorLocation(), ARENA) > ARENA_RADIUS_M then return end
            log("auto census after reload:")
            for _, c in ipairs(FindAllOf("Pawn") or {}) do
                if valid(c) and dist3d(c:K2_GetActorLocation(), pawn:K2_GetActorLocation()) <= 60 then
                    local chain, k = {}, try(function() return c:GetClass():GetSuperStruct() end)
                    for _ = 1, 4 do if not k or not valid(k) then break end; chain[#chain + 1] = k:GetFName():ToString(); k = try(function() return k:GetSuperStruct() end) end
                    log("  " .. className(c) .. " < " .. table.concat(chain, " < "))
                end
            end
        end)
    end)
end)
bind(Key.F5, "Refill test", function()
    if not rlRunActive then return end          -- (lua70) cheat key: only inside a run
    log("Ctrl+F5 pressed: refill test")
    refillSupplies("Ctrl+F5 test", true)
    if ann then ann.splash("RESTOCK TEST", "potions, grenades, ammo, health", { 0.3, 1.0, 0.5 }, 1.6) end
end)
bind(Key.F9, "Stats", function() log(string.format("wave %d | alive %d | AI controllers seen %d", wave, aliveCount, aiSeen)) end)

-------------------------------------------------------------------------------
-- title menu (work in progress): Ctrl+F3 lists the lobby menu buttons
-------------------------------------------------------------------------------
local function textOf(w)
    local t = try(function() return w:GetText_0():ToString() end)
    if t then return t end
    return "?"
end

local function dumpWidgetProps(obj, label)
    local cls = obj:GetClass()
    local rows = {}
    cls:ForEachProperty(function(p)
        local pn = p:GetFName():ToString()
        local v = try(function() return obj[pn] end)
        if type(v) == "userdata" and valid(v) and try(function() return v:GetClass() end) then
            local vc = className(v)
            if vc:find("^WB_") or vc:find("Button") or vc:find("Text") or vc:find("Box") or vc:find("Panel") then
                local vis = try(function() return v:GetVisibility() end)
                local line = string.format("  %s.%s = %s vis=%s", label, pn, vc, tostring(vis))
                if vc:find("Menu_Slot") then line = line .. " text=\"" .. textOf(v) .. "\"" end
                rows[#rows + 1] = line
            end
        end
    end)
    log(string.format("%s (%s): %d child widgets", label, className(obj), #rows))
    for _, r in ipairs(rows) do log(r) end
end

local function walkTree(w, depth, out)
    if depth > 8 or not valid(w) then return end
    local cn = className(w)
    local nm = w:GetFName():ToString()
    local vis = try(function() return w:GetVisibility() end)
    local extra = ""
    if cn:find("Menu_Slot") then extra = " text=\"" .. textOf(w) .. "\"" end
    if cn == "TextBlock" then extra = " text=\"" .. (try(function() return w:GetText():ToString() end) or "?") .. "\"" end
    out[#out + 1] = string.format("%s%s [%s] vis=%s%s", string.rep("  ", depth), nm, cn, tostring(vis), extra)
    -- user widget: descend into its own tree
    local root = try(function() return w.WidgetTree.RootWidget end)
    if root and valid(root) and depth < 3 then walkTree(root, depth + 1, out) end
    -- panel: descend into children
    local n = (isPanel(w) and try(function() return w:GetChildrenCount() end) or nil)
    if n and n > 0 then
        for i = 0, n - 1 do
            local ch = try(function() return w:GetChildAt(i) end)
            if ch then walkTree(ch, depth + 1, out) end
        end
    end
end

rlWalkTree = walkTree
rlWCache = {}
local function liveLobby()
    -- (lua237, Nexus 2952 menu-idle crash: UE4SS.dll+0x22c63a null read ~1-2 s after lua190's 30 s cache expiry fired a
    -- FindAllOf rescan + GetFullName on stale / template copies) a valid cached copy is kept until a map load (which
    -- clears rlWCache) or until it stops being valid. Once the title entry is set up on this map, the mod never
    -- rescans; before that, at most one scan every 2 s. GetFullName is protected and Default__ / template copies skipped.
    local c = rlWCache.lobby
    if c then
        if valid(c) then return c end
        rlWCache.lobby = nil
        log("liveLobby: cached title widget no longer valid")
    end
    if rlTitleReadyLoad == (rlLoadCount or 0) then return nil end
    if os.clock() - (rlWCache.lobbyAt or -100) < 2 then return nil end
    rlWCache.lobbyAt = os.clock()
    local fallback = nil
    for _, l in ipairs(FindAllOf("WB_Lobby_C") or {}) do
        local fn = valid(l) and try(function() return l:GetFullName() end) or nil
        if fn and fn:find("GameEngine", 1, true) and not fn:find("Default__", 1, true) then
            if try(function() return l:IsInViewport() end) == true then rlWCache.lobby = l; return l end
            fallback = fallback or l
        end
    end
    rlWCache.lobby = fallback
    return fallback
end


-- (lua203, LunnarTears' crash report 10-17: UE4SS 2952 crashed 35 s after launch inside UE4SS.dll+0x910750 while
-- unwinding the Lua error "Tried calling a member function but the UObject instance is nullptr" from GetChildrenCount
-- here; same address as our own 2952 test crash) only panel widgets have children: never call GetChildrenCount on a
-- widget that is not a PanelWidget, so the walk raises no Lua errors at all.
local function findChild(w, name, depth)
    depth = depth or 0
    if depth > 8 or not valid(w) then return nil end
    if w:GetFName():ToString() == name then return w end
    local root = try(function() return w.WidgetTree.RootWidget end)
    if root and valid(root) and depth < 3 then
        local r = findChild(root, name, depth + 1); if r then return r end
    end
    local n = (isPanel(w) and try(function() return w:GetChildrenCount() end) or nil)
    if n and n > 0 then
        for i = 0, n - 1 do
            local ch = try(function() return w:GetChildAt(i) end)
            if ch then local r = findChild(ch, name, depth + 1); if r then return r end end
        end
    end
    return nil
end

roguelikeRequested = false   -- set when the title-menu Roguelike entry was used
local LOBBY_BP = "/Game/Art/UI/Widget/Lobby/WB_Lobby.WB_Lobby_C:"


local function toList(arr)
    local out = {}
    if type(arr) == "table" then for _, v in ipairs(arr) do out[#out + 1] = v end; return out end
    try(function() arr:ForEach(function(_, e) out[#out + 1] = e:get() end) end)
    return out
end

local function liveWidget(cls)
    -- prefer the copy that is actually on screen (screens can be re-created; old copies linger hidden)
    -- (lua111) cached per class: an on-screen copy is reused, a full scan happens at most every 2.5 s
    local c = rlWCache[cls]
    if c and valid(c) and try(function() return c:IsInViewport() end) == true then return c end
    if os.clock() - (rlWCache[cls .. "@"] or -100) < 2.5 then return (c and valid(c)) and c or nil end
    rlWCache[cls .. "@"] = os.clock()
    local fallback = nil
    for _, w in ipairs(FindAllOf(cls) or {}) do
        if valid(w) and w:GetFullName():find("GameEngine") then
            if try(function() return w:IsInViewport() end) == true then rlWCache[cls] = w; return w end
            fallback = w
        end
    end
    rlWCache[cls] = fallback
    return fallback
end

rlBcLive = function() return liveWidget("WB_BossChallenge_Set_C") end   -- (lua190)

local function itemLabel(item)
    -- list items wrap the stage data; try the likely field names, log the rest once
    for _, f in ipairs({ "BossNameText", "BossName", "Name" }) do
        local v = try(function() return item[f]:ToString() end)
        if v then return v end
    end
    local d = try(function() return item.Data end) or try(function() return item.ListData end)
    if d then
        local v = try(function() return d.BossNameText:ToString() end)
        if v then return v end
    end
    return nil
end

local bcHooked = false
local rlItems = {}          -- list item object address -> difficulty index

local function difficultyOfEntry(e)
    -- read an entry's visible labels and match a difficulty name (nil = a normal boss)
    local out = {}
    walkTree(e, 0, out)
    for _, line in ipairs(out) do
        for d, D in ipairs(DIFFICULTIES) do
            if line:find('text="' .. D.name, 1, true) then return d end
        end
    end
    return nil
end

local bcList = nil          -- the live boss challenge list (set by setupDifficultyList)
local entryItem = {}        -- entry widget address -> the list item it currently shows
local STOCK_COUNT = 21      -- the 21 stock bosses; our five difficulty stages follow them in the data
local FIRST_RL_INDEX = 21   -- where our stages sit in the list RIGHT NOW (0 once the list is filtered for our menu)
rlMenuMode = nil            -- (v21) "survival" = list opened from our title entry (stock bosses removed),
                            --       "boss" = the game's own Boss Challenge (our five stages removed)

-- (lua190, playtest 10-17 18:33: a fast d-pad press started the locked Nightmare Descent row in the beta) move the
-- game's list off a locked row at once; returns the difficulty it moved to
function rlSnapToUnlocked(d)
    if not (d and menu and menu.unlocked) or menu.unlocked(d) then return d end
    if not (bcList and valid(bcList)) then return nil end
    local want = d - 1
    while want > 1 and not menu.unlocked(want) do want = want - 1 end
    if want < 1 then want = 1 end
    local i = FIRST_RL_INDEX + want - 1
    local item = try(function() return bcList:GetItemAt(i) end)
    pcall(function() bcList:SetSelectedIndex(i); bcList:NavigateToIndex(i) end)
    local bc = rlBcLive and rlBcLive()
    if bc and item then pcall(function() bc:RestoreFocusToListView(bcList, item) end) end
    log(string.format("difficulty %d is locked -> list moved back to difficulty %d", d, want))
    rlDifficulty = want; rlMenuSel = want
    return want
end
local difficultyOfIndex
function difficultyOfIndexG(idx) return difficultyOfIndex and difficultyOfIndex(idx) end
difficultyOfIndex = function(idx)
    if idx and idx >= FIRST_RL_INDEX and idx < FIRST_RL_INDEX + #DIFFICULTIES then return idx - FIRST_RL_INDEX + 1 end
    if idx and RL_OMEGA_ITEM and idx == FIRST_RL_INDEX + #DIFFICULTIES then return 5 end   -- (lua299) Omega's own entry = difficulty 5 rules + row 6
    return nil
end
-- (lua299) Omega's list entry (BC_RL_D6, right after D5): selecting it IS row 6; any other entry is not
function rlSyncFinalSel(idx)
    if not RL_OMEGA_ITEM or idx == nil then return end
    rlFinalSel = (idx == FIRST_RL_INDEX + #DIFFICULTIES)
end

-- custom difficulty icons: PNGs in Mods\RoguelikeMode\Icons, loaded at runtime (no cooking needed)
local ICON_FILES = { "sp_icon_1_green.png", "sp_icon_2_blue.png", "sp_icon_3_red.png", "sp_icon_4_purple.png", "sp_icon_5_gold.png" }
local iconImageName = nil            -- which Image inside the list entry shows the boss icon (found once)
local function collectImages(w, out, depth)
    depth = depth or 0
    if depth > 8 or not valid(w) then return end
    if className(w) == "Image" then out[#out + 1] = w end
    local root = try(function() return w.WidgetTree.RootWidget end)
    if root and valid(root) and depth < 3 then collectImages(root, out, depth + 1) end
    local n = (isPanel(w) and try(function() return w:GetChildrenCount() end) or nil)
    if n and n > 0 then for i = 0, n - 1 do collectImages(try(function() return w:GetChildAt(i) end), out, depth + 1) end end
end
local function setDifficultyIcon_impl(entry, d, imgs)
    if not iconImageName then
        local names = {}
        for _, im in ipairs(imgs) do names[#names + 1] = im:GetFName():ToString() end
        log("list entry images: " .. table.concat(names, ", "))
        for _, im in ipairs(imgs) do
            local nm = im:GetFName():ToString()
            if nm:find("Icon") or nm:find("Thumb") or nm:find("Tumb") or nm:find("Boss") then iconImageName = nm; break end
        end
        log("difficulty icon goes into: " .. tostring(iconImageName))
        if not iconImageName then iconImageName = "?" end
    end
    if iconImageName == "?" then return end
    local tex = iconTexture(entry, d)
    if not tex then return end
    -- (v18) the entry has two layouts (BossTumbnail and BossTumbnail_ar) and a CLEAR stamp on top for stages
    -- with a record; our stages get our icon in both and no stamp
    local set = { icons = {}, stamps = {} }
    for _, im in ipairs(imgs) do
        local nm = im:GetFName():ToString()
        if nm == iconImageName or nm == iconImageName .. "_ar" then
            set.icons[#set.icons + 1] = im
            im:SetBrushFromTexture(tex, false)
        elseif nm == "ClearStamp" or nm == "ClearStamp_ar" then
            set.stamps[#set.stamps + 1] = im
            im:SetRenderOpacity(0.0)
        end
    end
    rlIconImg[entry:GetAddress()] = set
end

-- each PNG is imported ONCE and reused (importing every pass made the menu chug)
rlIconTex = rlIconTex or {}
function iconTexture(ctx, d)
    local t = rlIconTex[d]
    if t and valid(t) then return t end
    local dir = ann and ann.dir and ann.dir():gsub("Announcer$", "Icons")
    if not dir then return nil end
    local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    t = krl:ImportFileAsTexture2D(ctx, dir .. "\\" .. ICON_FILES[d])
    if not valid(t) then log("icon load failed: " .. ICON_FILES[d]); return nil end
    rlIconTex[d] = t
    log("icon loaded: " .. ICON_FILES[d])
    return t
end

function setDifficultyIcon(entry, d)
    local imgs = {}
    collectImages(entry, imgs)
    setDifficultyIcon_impl(entry, d, imgs)
end

-- The list entries are recycled while scrolling and the game re-applies Mann's picture, so (only while the list
-- is open) check the visible entries and put our icon back. Cheap: compares the brush's texture with our cached
-- one and only touches the brush when it differs.
rlIconImg = {}
-- (v17.7) cheap entry -> difficulty: the entry's TextBlocks are found once and cached; each pass only reads
-- their text (walkTree on every entry twice a second was what made the selection screen chug)
rlEntryTexts = rlEntryTexts or {}
local function collectTexts(w, out, depth)
    depth = depth or 0
    if depth > 8 or not valid(w) then return end
    if className(w) == "TextBlock" then out[#out + 1] = w end
    local root = try(function() return w.WidgetTree.RootWidget end)
    if root and valid(root) and depth < 3 then collectTexts(root, out, depth + 1) end
    local n = (isPanel(w) and try(function() return w:GetChildrenCount() end) or nil)
    if n and n > 0 then for i = 0, n - 1 do collectTexts(try(function() return w:GetChildAt(i) end), out, depth + 1) end end
end
local DIFF_BY_NAME = {}
for d, D in ipairs(DIFFICULTIES) do DIFF_BY_NAME[D.name] = d end
local function fastDifficultyOfEntry(e)
    -- (v18.2) cheapest: entry -> its list item -> index in the list (2 calls); text matching is the fallback
    if bcList and valid(bcList) then
        local lib = rlEntryLib
        if not lib then lib = StaticFindObject("/Script/UMG.Default__UserObjectListEntryLibrary"); rlEntryLib = lib end
        local item = valid(lib) and try(function() return lib:GetListItemObject(e) end)
        if item and valid(item) then
            local idx = try(function() return bcList:GetIndexForItem(item) end)
            if idx then return difficultyOfIndex(idx) end
        end
    end
    local a = e:GetAddress()
    local tbs = rlEntryTexts[a]
    if not tbs or (tbs[1] and not valid(tbs[1])) then tbs = {}; collectTexts(e, tbs); rlEntryTexts[a] = tbs end
    for _, tb in ipairs(tbs) do
        local d = DIFF_BY_NAME[try(function() return tb:GetText():ToString() end) or ""]
        if d then return d end
    end
    return nil
end

-- (v17.5) entries come from the list itself: FindAllOf scans every object in the game and, run twice a
-- second, it was what made the menu chug
function iconPass(list)
    -- (lua256, Fable diagnosis: no UFunction that RETURNS a TArray) GetDisplayedEntryWidgets is off; the entry widgets come
    -- from the one-scan cache below. debugflag "entrywidgets" brings the call back.
    local entries = (RL_FLAGS and RL_FLAGS.entrywidgets) and list and try(function() return list:GetDisplayedEntryWidgets() end) or nil
    local widgets = {}
    local function unwrap(e)
        if type(e) == "userdata" or type(e) == "table" then
            local u = try(function() return e:get() end)
            if u ~= nil then return u end
        end
        return e
    end
    if type(entries) == "table" then
        for _, e in ipairs(entries) do widgets[#widgets + 1] = unwrap(e) end
    elseif entries then
        pcall(function() entries:ForEach(function(_, e) widgets[#widgets + 1] = unwrap(e) end) end)
    end
    -- fallback: the entry widgets are pooled and live as long as the list, so one object scan per list
    -- opening is enough (cached; rescanned at most every 5 s while the cache is empty or stale)
    local listOk = false
    for _, t in ipairs(widgets) do if valid(t) and className(t) == "WB_BossChallenge_Tab_C" then listOk = true; break end end
    if not listOk then
        local cacheOk = rlTabCache and #rlTabCache > 0
        if cacheOk then for _, t in ipairs(rlTabCache) do if not valid(t) then cacheOk = false; break end end end
        if not cacheOk and os.clock() - (rlTabScanAt or -100) > 5 then
            rlTabScanAt = os.clock()
            rlTabCache = {}
            for _, t in ipairs(FindAllOf("WB_BossChallenge_Tab_C") or {}) do
                if valid(t) and t:GetFullName():find("GameEngine") then rlTabCache[#rlTabCache + 1] = t end
            end
            log(string.format("icon pass: list gave %d entry widgets (%s); scanned once -> %d", #widgets, type(entries), #rlTabCache))
        end
        widgets = rlTabCache or {}
    end
    if #widgets == 0 then return end
    if not rlIconDiagDone then
        rlIconDiagDone = true
        local nv, nd = 0, 0
        for _, t in ipairs(widgets) do if valid(t) then nv = nv + 1; if fastDifficultyOfEntry(t) then nd = nd + 1 end end end
        log(string.format("icon pass: %d entry widgets (%s), %d valid, %d are difficulties", #widgets, type(entries), nv, nd))
    end
    for _, t in ipairs(widgets) do
        if valid(t) then
            local d = fastDifficultyOfEntry(t)
            local prev = rlIconImg[t:GetAddress()]
            if not d and prev then                      -- entry recycled for a normal boss: give its stamp back
                -- (lua274, overnight: 2 crashes after a win, both on this line, EXCEPTION_ACCESS_VIOLATION 0x40 inside UE4SS):
                -- the stamps were saved from the menu BEFORE the run; the map load destroyed them and the entry's address was
                -- re-used by a new widget. Only live stamps are touched now (and the cache is emptied at every map load).
                for _, st in ipairs(prev.stamps or {}) do
                    if valid(st) and try(function() return st:IsValid() end) == true then safe("stamp back", function() st:SetRenderOpacity(1.0) end) end
                end
                rlIconImg[t:GetAddress()] = nil
            end
            if d then
                local set = rlIconImg[t:GetAddress()]
                local tex = rlIconTex[d]
                if set and set.icons and set.icons[1] and valid(set.icons[1]) and tex and valid(tex) then
                    local ta = tex:GetAddress()
                    for _, im in ipairs(set.icons) do
                        local cur = try(function() return im.Brush.ResourceObject:GetAddress() end)
                        if cur ~= ta then im:SetBrushFromTexture(tex, false) end
                    end
                    for _, st in ipairs(set.stamps) do       -- (lua274) live stamps only
                        if valid(st) and try(function() return st:IsValid() end) == true
                           and (try(function() return st:GetRenderOpacity() end) or 0) > 0 then st:SetRenderOpacity(0.0) end
                    end
                else
                    local imgs = {}
                    collectImages(t, imgs)
                    setDifficultyIcon_impl(t, d, imgs)
                end
            end
        end
    end
end

local function hookBossChallenge(bc, list)
    if bcHooked then return end
    -- any instance (even a template copy) carries the entry class we need to hook
    local first = FindFirstOf("WB_BossChallenge_Tab_C")
    if not valid(first) then log("boss challenge hook: no WB_BossChallenge_Tab_C yet"); return end
    local path = first:GetClass():GetFullName():gsub("^%S+%s+", "")
    local ok, err = pcall(function()
        -- remember which data item each entry widget shows
        -- (lua99) PRE hooks + a 50 ms deferral instead of POST hooks (BP post callbacks = UE4SS frame-copy crash, lua97)
        -- (lua245) OnListItemObjectSet is NOT hooked any more: it fires for every entry on every list refill, the prime
        -- suspect for the 2952 frame-copy crash when the Boss Challenge screen opens. The icon pass (every 2 s and on
        -- every selection change) sets the icons anyway.
        local okH, errH = true, nil
        if false then hookOnce(path .. ":OnListItemObjectSet", function(self, obj)   -- (lua70) hookOnce
            local e0, item0 = try(function() return self:get() end), try(function() return obj:get() end)
            ExecuteWithDelay(50, function() ExecuteInGameThread(function()
                if not (valid(e0) and valid(item0)) then return end
                safe("entry item", function() entryItem[e0:GetAddress()] = item0 end)
                safe("entry icon", function()
                    local d = bcList and valid(bcList) and difficultyOfIndex(try(function() return bcList:GetIndexForItem(item0) end))
                    if d then setDifficultyIcon(e0, d) end
                end)
            end) end)
        end) end
        if not okH then error(errH) end
        -- whichever entry gets focus is what Start launches; try every focus-ish event the entry has
        local function onFocus(e, how)
            safe("difficulty focus", function()
                local d = nil
                local item = entryItem[e:GetAddress()]
                if item and bcList and valid(bcList) then d = difficultyOfIndex(try(function() return bcList:GetIndexForItem(item) end)) end
                if not d then d = difficultyOfEntry(e) end          -- fallback: visible label
                if d and not rlPopupOpen and menu and menu.unlocked and not menu.unlocked(d) then d = rlSnapToUnlocked(d) end   -- (lua190)
                if d ~= rlDifficulty then
                    rlDifficulty = d
                    if d then rlLastPicked = d end
                    log("focused (" .. how .. "): " .. (d and ("difficulty " .. d .. " " .. DIFFICULTIES[d].name) or "a normal boss"))
                end
            end)
        end
        local function later(e0, how)
            ExecuteWithDelay(50, function() ExecuteInGameThread(function() if valid(e0) then onFocus(e0, how) end end) end)
        end
        -- (lua242) the list-entry hooks (EventWidgetFocusActive / Set Focus / BP_OnItemSelectionChanged) are gone: they fire
        -- on every list refill and are the prime suspect for the UE4SS 2952 frame-copy crash right after the Boss
        -- Challenge screen opens. The selection watch (every 150 ms) now does their job (rlPollFocus).
        rlOnFocusDifficulty = function(d, how)
            if d and not rlPopupOpen and menu and menu.unlocked and not menu.unlocked(d) then d = rlSnapToUnlocked(d) end
            if d ~= rlDifficulty then
                rlDifficulty = d
                if d then rlLastPicked = d end
                log("focused (" .. how .. "): " .. (d and ("difficulty " .. d .. " " .. DIFFICULTIES[d].name) or "a normal boss"))
            end
        end
    end)
    -- the list's selected item follows navigation: read it when the start popup opens / the screen fades out
    local bcPath = bc:GetClass():GetFullName():gsub("^%S+%s+", "")
    local function readSelection(how)
        safe("read selection", function()
            if not (bcList and valid(bcList)) then return end
            local sel = bcList:BP_GetSelectedItem()
            local idx = sel and bcList:GetIndexForItem(sel)
            local d = difficultyOfIndex(idx)
            rlSyncFinalSel(idx)                                  -- (lua299)
            rlDifficulty = d
            if d then rlLastPicked = d end
            -- (lua141) Omega is decided here, when start is pressed: the overnight test's Omega run was armed after the
            -- list screen had already closed, the old check (only while the screen was open) missed it, and the run
            -- played as plain Nightmare Descent
            if d == 5 and rlFinalSel and menu and menu.allCollected and menu.allCollected() then rlFinalAtStart = os.clock()
            elseif d and (d ~= 5 or os.clock() - (rlFinalAtStart or -100) > 30) then rlFinalAtStart = nil; rlFinalChallenge = false end
            log(string.format("start (%s): list index %s -> %s", how, tostring(idx),
                d and ("Roguelike difficulty " .. d .. " " .. DIFFICULTIES[d].name) or "plain boss challenge"))
        end)
    end
    rlReadSelection = readSelection   -- (lua256) polled instead: the popup watch calls it when the start popup opens
    -- (lua256, Fable diagnosis 10-19: the hook-copy crash = UE4SS copying the params of a HOOKED function called from
    -- the Blueprint VM; it hit at Boss Challenge open / Hard tap, exactly when these screen events fire) the six
    -- Boss Challenge screen hooks are off. Everything they did is now polled (popup watch, auto start, pad Y,
    -- returned-list check). debugflag "bchook" brings them back.
    if RL_FLAGS and RL_FLAGS.bchook then
    for _, fn in ipairs({ "PopupOpen_Sound", "FinishPopupOpen_Event", "FadeOut_Sound", "FinishFadeOut_Event", "FinishBatteStart_Event" }) do
        -- (lua99) PRE hook only (post callbacks on BP functions are the UE4SS frame-copy crash, see lua97)
        hookOnce(bcPath .. ":" .. fn, function(self)
            if fn == "FinishBatteStart_Event" then rlBattleStartAt = os.clock() end     -- (lua70) start confirmed
            ExecuteWithDelay(50, function() ExecuteInGameThread(function() safe("read selection", function() readSelection(fn) end) end) end)
        end)
    end
    pcall(function()
        hookOnce(bcPath .. ":EventNotification", function(self, ev)
            local e = try(function() return ev:get():ToString() end) or "?"
            if e ~= rlLastBcEvent then rlLastBcEvent = e; log("boss challenge screen event: " .. e) end
            if e == "BattleStart" then rlBattleStartAt = os.clock() end     -- (lua70) the player confirmed a start
            -- (lua208, playtest 03:05 "Triangle made the Boss Rush menu visible underneath"): the game's info / rewards
            -- screen opened under our menu (Triangle). While our menu is up it is closed again straight away
            -- (lua212, hands-on 10-18 07:31 "pause track broke the menu"): Square / X (our music play / stop) also reaches
            -- the game's screen underneath and opens its rewards screen ("Reward_in"); the popup watch then took that for
            -- the start popup and started a run. While our menu is up the rewards screen is closed again straight away
            -- (lua213) Square / X (our music play / stop) also opens the game's rewards screen under our menu: never
            -- auto start for it, and close it again (the popup watch does the closing, see rlCloseRewards)
            if e == "Reward_in" then
                log("rewards screen opened (menu up " .. tostring(menu and menu.visible and menu.visible()) .. ", mode " .. tostring(rlMenuMode) .. ")")
                rlRewardAt = os.clock()
            end
            if e == "infoOpen" and menu and menu.visible and menu.visible() and rlMenuMode == "survival" then
                local me = self
                ExecuteWithDelay(60, function() ExecuteInGameThread(function() safe("close info", function()
                    local bcw = try(function() return me:get() end)
                    if bcw and valid(bcw) then local okS = pcall(function() bcw:EventNotification("infoClose") end)
                        if not okS then pcall(function() bcw:EventNotification(FName("infoClose")) end) end
                        log("hidden info screen closed (Triangle)") end
                end) end) end)
            end
            -- (lua112, user 10-14: the Boss Challenge splash showed when a run starts / after a run) keep the screen
            -- covered: from the start confirm until the map changes, and from the moment the list comes back after a run
            local back = rlBackFromRun and os.clock() - rlBackFromRun < 90
            if menu and menu.curtain and ((e == "BattleStart" and rlMenuMode == "survival") or ((e == "RefreshProperties" or e == "FadeIn") and back)) then
                ExecuteWithDelay(1, function() ExecuteInGameThread(function()
                    safe("menu curtain", function() menu.curtain(true, e == "BattleStart" and 15000 or 6000, e == "BattleStart") end)
                    if e ~= "BattleStart" and menu.topCurtain then safe("top curtain", function() menu.topCurtain(true, 600000) end) end   -- (lua118) back from a run
                    if e ~= "BattleStart" then safe("returned list", function() if rlCheckReturnedList then rlCheckReturnedList() end end) end
                end) end)
            end
            -- (v27) back to the title without a run: make sure our menu goes too (the watcher had stopped once and
            -- left the menu over the title screen)
            if e == "FadeOut" and menu then
                local loads = rlLoadCount or 0
                ExecuteWithDelay(1500, function() ExecuteInGameThread(function()
                    if (rlLoadCount or 0) == loads and not rlPopupOpen and menu.visible and menu.visible() then
                        safe("menu hide (fade out)", function() menu.hide(); if menu.curtain then menu.curtain(false) end end)
                        log("menu hidden: boss challenge screen faded out")
                    end
                end) end)
            end
            if e == "PopupOpen" and rlMenuMode == "survival" then
                local bcw = self:get()
                ExecuteInGameThread(function() safe("auto start (event)", function()
                    rlAutoStart(bcw, findChild(bcw, "Overlay_popup"))
                end) end)
            end
        end)
    end)
    end   -- (lua256) bchook
    -- (v21 diagnostic) the functions of the boss challenge screen + its preset slots, to find a way to skip the
    -- start popup (this mode always uses EVE Preset - Maximum)
    if not rlFnDumped and RL_FLAGS and RL_FLAGS.diag then   -- (lua256) diag only
        rlFnDumped = true
        safe("function dump", function()
            local seen = {}
            local function dumpClass(c, label)
                if not c or not valid(c) or seen[label] then return end
                seen[label] = true
                local names = {}
                pcall(function() c:ForEachFunction(function(f) names[#names + 1] = f:GetFName():ToString() end) end)
                for i = 1, #names, 12 do log("FUNCS " .. label .. ": " .. table.concat(names, ", ", i, math.min(#names, i + 11))) end
            end
            dumpClass(bc:GetClass(), "Set")
            local slot = FindFirstOf("WB_BossChallenge_EquipSlot_C")
            if slot and valid(slot) then dumpClass(slot:GetClass(), "EquipSlot") end
        end)
    end
    log("boss challenge hooks (" .. path .. "): " .. (ok and "ok" or tostring(err)))
    bcHooked = ok
end

local rlFilterList
local function labelDifficulties(list)
    local n = list:GetNumItems()
    if n >= STOCK_COUNT + #DIFFICULTIES then FIRST_RL_INDEX = STOCK_COUNT end   -- full (unfiltered) list
    if n >= STOCK_COUNT + #DIFFICULTIES + 1 then RL_OMEGA_ITEM = true end       -- (lua299) data with Omega's own entry
    local count = 0
    for i = FIRST_RL_INDEX, math.min(n, FIRST_RL_INDEX + #DIFFICULTIES) - 1 do
        local item = list:GetItemAt(i)
        local d = difficultyOfIndex(i)
        if item and d then
            local D = DIFFICULTIES[d]
            safe("label", function()
                -- (lua243) only write (and later regenerate the entries) when the text is not ours yet
                if try(function() return item.BossNameText:ToString() end) ~= D.name then item.BossNameText = FText(D.name); rlLabelChanged = true end
                local sub = MODE_NAME .. " - " .. D.sub
                if try(function() return item.AreaNameText:ToString() end) ~= sub then item.AreaNameText = FText(sub); rlLabelChanged = true end
            end)
            count = count + 1
        end
    end
    if rlFilterList then safe("filter list", function() rlFilterList(list) end) end
    -- (lua243, 2952 crash right after a second RegenerateAllEntries 50 ms after the first) the entry widgets are only
    -- rebuilt when a label really changed, and never twice within 1 s; the entry caches are dropped when they are
    if rlLabelChanged and os.clock() - (rlRegenAt or -100) > 1.0 then
        rlLabelChanged = false; rlRegenAt = os.clock()
        safe("refresh", function() list:RegenerateAllEntries() end)
        for k in pairs(entryItem) do entryItem[k] = nil end
        rlTabCache = nil
    end
    return n, count
end

-- (v21) our own menu: the boss challenge list opened from the Survival Protocol title entry shows ONLY our five
-- difficulties; the game's own Boss Challenge shows only the stock bosses.
rlFilterList = function(list)
    local n = list:GetNumItems()
    if n < STOCK_COUNT + #DIFFICULTIES then return end            -- already filtered
    local mode = rlMenuMode or "boss"
    if mode == "survival" then
        -- (v21) removing the stock rows breaks the game's start (it starts the stage by its own cached index:
        -- a filtered list launched Scarlet). Our menu is drawn OVER the full list instead (spmenu.lua).
        if not rlBcDumped and rlWalkTree then
            rlBcDumped = true
            local bc = liveWidget("WB_BossChallenge_Set_C")
            if bc then local out = {}; rlWalkTree(bc, 0, out); for i, l in ipairs(out) do if i <= 160 then log("BCTREE " .. l) end end end
        end
        return
    end
    local from, to = 0, STOCK_COUNT - 1
    if mode == "boss" then from, to = STOCK_COUNT, STOCK_COUNT + #DIFFICULTIES - 1 + (RL_OMEGA_ITEM and 1 or 0) end   -- (lua299) + Omega's entry
    local items = {}
    for i = from, to do local it = list:GetItemAt(i); if it then items[#items + 1] = it end end
    local removed = 0
    for _, it in ipairs(items) do if pcall(function() list:RemoveItem(it) end) then removed = removed + 1 end end
    local left = list:GetNumItems()
    log(string.format("list filter (%s): removed %d of %d, %d items left", mode, removed, #items, left))
end

-- (v21.1) our menu lets the game's animated backdrop show through: hide the screen's own list, details, title,
-- tabs, key hints and boss picture while it is OUR menu, and put them back for the game's Boss Challenge
local BC_HIDE = { "Overlay_List", "text_title", "titleLogo", "WB_CommonManual_Tabs", "WB_Common_Indicator",
                  "BossTumbnail_111111", "BossTumbnail_Shadow_1", "BG_Tumbnail_Moreshadow", "Overlay_TotalTime" }
function rlSkinBc(bc, on)
    if not (bc and valid(bc)) then return end
    if rlSkinFor ~= bc:GetAddress() then
        rlSkinFor, rlSkinW = bc:GetAddress(), {}
        for _, nm in ipairs(BC_HIDE) do local x = findChild(bc, nm); if x then rlSkinW[#rlSkinW + 1] = x end end
        log("menu skin: " .. #rlSkinW .. " of " .. #BC_HIDE .. " screen parts found")
    end
    local want = on and 0.0 or 1.0
    for _, x in ipairs(rlSkinW) do
        if valid(x) and try(function() return x:GetRenderOpacity() end) ~= want then
            safe("skin", function() x:SetRenderOpacity(want) end)
        end
    end
end
-- (lua213) close the game's rewards screen that Square / X opened under our menu (hands-on 10-18 07:31 / 07:35)
-- (lua481) the CO-OP menu owns A / Cross while it is up (and just after), and WAIT FOR A PLAYER holds the start
function rlCoopBlocksStart()
    if rlCoopPop ~= nil or rlCoopGateOn == true then return true end
    return rlCoopPopClosedAt ~= nil and os.clock() - rlCoopPopClosedAt < 1.0
end
function rlCancelStartPopup(bc, why)
    local closed = {}
    pcall(function() bc:GetClass():ForEachFunction(function(f)
        local n = f:GetFName():ToString()
        if n:find("Popup_Button_Negative") and (n:find("Pressed") or n:find("Released")) then
            local ok = pcall(function() bc[n](bc) end); closed[#closed + 1] = n:match("(On%w+)__") .. (ok and "" or "(x)")
        end
    end) end)
    log("START BLOCKED (" .. tostring(why) .. "): start popup cancelled: " .. (#closed > 0 and table.concat(closed, ",") or "no cancel button found"))
    pcall(function() local it = bcList:BP_GetSelectedItem(); bc:RestoreFocusToListView(bcList, it) end)
    return #closed > 0
end
function rlCloseRewards(bcw)
    if not (bcw and valid(bcw)) then return end
    local okS = pcall(function() bcw:EventNotification("Reward_out") end)
    if not okS then pcall(function() bcw:EventNotification(FName("Reward_out")) end) end
    log("rewards screen: Reward_out sent")
    ExecuteWithDelay(250, function() ExecuteInGameThread(function() safe("close rewards 2", function()
        if not valid(bcw) then return end
        local rw = findChild(bcw, "WB_BossRewardFull")
        local v = rw and valid(rw) and try(function() return rw:GetVisibility() end)
        if v ~= nil and v ~= 1 and v ~= 2 then
            pcall(function() rw:SetVisibility(1) end)
            pcall(function() local it = bcList:BP_GetSelectedItem(); bcw:RestoreFocusToListView(bcList, it) end)
            log("rewards screen collapsed (vis was " .. tostring(v) .. ") and list focus restored")
        else
            -- (lua294, Schizo 02:59 "unable to start a run" after Square opened the screen): a clean close left the list
            -- without focus, so A / Cross did nothing - give the focus back in this case too
            pcall(function() local it = bcList:BP_GetSelectedItem(); bcw:RestoreFocusToListView(bcList, it) end)
            log("rewards screen closed by Reward_out, list focus restored")
        end
    end) end) end)
end
-- (v21) this mode always plays with EVE Preset - Maximum: when the start popup opens, pick Maximum and confirm it
-- ourselves; the popup itself is made invisible meanwhile (our menu stays over it). Called straight from the screen's
-- "PopupOpen" event and, as a fallback, from the menu watch. If no run has started 2.5 s later, the popup is handed
-- back to the player.
function rlAutoStart(bc, pop)
    rlCrumb("rlAutoStart")
    if not (valid(bc) and pop and valid(pop)) then return end
    if os.clock() < (rlAutoStartUntil or 0) then return end            -- already running for this popup
    -- (lua222, passive test 10-18 13:55: the auto-test opened the menu without the title entry, and the run started
    -- with the old arena still in memory = crash) the safety net also guards the start popup itself
    if rlArenaLeaked and not (RL_FLAGS and RL_FLAGS.nosafety and not AUTOLOOP) then   -- (lua307, laptop grind 06:45) the grind keeps the safety net
        local closed = {}
        pcall(function() bc:GetClass():ForEachFunction(function(f)
            local n = f:GetFName():ToString()
            if n:find("Popup_Button_Negative") and (n:find("Pressed") or n:find("Released")) then
                local ok = pcall(function() bc[n](bc) end); closed[#closed + 1] = n:match("(On%w+)__") .. (ok and "" or "(x)")
            end
        end) end)
        log("SAFETY NET: run start refused at the start popup (old arena still in memory); popup cancel: " .. (#closed > 0 and table.concat(closed, ",") or "none"))
        if ann then safe("restart splash", function() ann.splash("RESTART REQUIRED", "Known beta issue: please restart the game to play another Survival Protocol run", { 1.0, 0.35, 0.25 }, 6.0) end) end
        rlAutoStartUntil = os.clock() + 3.0
        return
    end
    -- (lua190) never start a locked difficulty: move the list back and close the popup (or hand it to the player)
    do
        local selD = nil
        pcall(function() local it = bcList:BP_GetSelectedItem(); selD = difficultyOfIndexG(bcList:GetIndexForItem(it)) end)
        if selD and menu and menu.unlocked and not menu.unlocked(selD) then
            rlSnapToUnlocked(selD)
            local closed = {}
            pcall(function() bc:GetClass():ForEachFunction(function(f)
                local n = f:GetFName():ToString()
                if n:find("Popup_Button_Negative") and (n:find("Pressed") or n:find("Released")) then
                    local ok = pcall(function() bc[n](bc) end); closed[#closed + 1] = n:match("(On%w+)__") .. (ok and "" or "(x)")
                end
            end) end)
            log("auto start blocked: difficulty " .. selD .. " is locked; popup cancel: " .. (#closed > 0 and table.concat(closed, ",") or "no cancel button found"))
            if #closed == 0 then pcall(function() pop:SetRenderOpacity(1.0) end); rlPopupGiveBack = true end
            rlLockedStartAt = os.clock()
            return
        end
    end
            rlAutoStartUntil = os.clock() + 3.1
            rlBattleStartAt = os.clock()        -- (lua70) a Survival Protocol start is under way (used to arm the run)
            local loads0 = rlLoadCount or 0
            safe("hide popup", function() pop:SetRenderOpacity(0.0) end)     -- never seen, even for a frame
            if menu and menu.topCurtain then menu.inStart = true; safe("top curtain", function() menu.topCurtain(true, 15000) end) end   -- (lua114) the popup's own animation showed it
            ExecuteWithDelay((RL_FLAGS and RL_FLAGS.bchook) and 3200 or 6000, function() ExecuteInGameThread(function()
                -- (lua256) without the hook, "started" = a map load began within 6 s
                local started = (RL_FLAGS and RL_FLAGS.bchook) and rlLastBcEvent == "BattleStart" or rlLoadInProgress
                if valid(pop) and (rlLoadCount or 0) == loads0 and not started then   -- (lua116) started: keep covered
                    rlPopupGiveBack = true
                    if menu and menu.topCurtain then menu.inStart = false; safe("top curtain", function() menu.topCurtain(false) end) end
                    safe("show popup", function() pop:SetRenderOpacity(1.0) end)
                    log("auto start: no run started -> start popup handed to the player")
                end
            end) end)
            local function step(n)
                ExecuteInGameThread(function() safe("auto start", function()
                    if not (valid(bc) and (rlLoadCount or 0) == loads0) then return end
                    if n == 1 then
                        local slot = findChild(bc, "WB_BossBattle_EquipSlot_1")
                        local ok1 = slot and pcall(function() slot:SetFocus() end)
                        local ok2 = pcall(function() bc:BndEvt__WB_BossChallenge_Set_WB_BossBattle_EquipSlot_1_K2Node_ComponentBoundEvent_5_OnFocus__DelegateSignature() end)
                        log("auto start: Maximum preset focus " .. tostring(ok1) .. " / handler " .. tostring(ok2))
                    else
                        local desc = findChild(bc, "Text_PopupDescription")
                        local t = desc and try(function() return desc:GetText():ToString() end) or ""
                        if not t:find("Maximum") then log("auto start: preset is not Maximum (" .. t:sub(1, 40) .. ") -> popup left to the player"); rlAutoStartUntil = 0; return end
                        -- (lua114, user: Eve was not at Maximum) focus the Maximum slot again right before confirming
                        local slot = findChild(bc, "WB_BossBattle_EquipSlot_1")
                        if slot then pcall(function() slot:SetFocus() end) end
                        pcall(function() bc:BndEvt__WB_BossChallenge_Set_WB_BossBattle_EquipSlot_1_K2Node_ComponentBoundEvent_5_OnFocus__DelegateSignature() end)
                        log("auto start: preset text before confirm: " .. t:sub(1, 60))
                        local okP = pcall(function() bc:BndEvt__WB_Common_Popup_Button_Positive_K2Node_ComponentBoundEvent_6_OnButtonPressedEvent__DelegateSignature() end)
                        local okR = pcall(function() bc:BndEvt__WB_Common_Popup_Button_Positive_K2Node_ComponentBoundEvent_7_OnButtonReleasedEvent__DelegateSignature() end)
                        log("auto start: confirm pressed " .. tostring(okP) .. " / released " .. tostring(okR))
                        -- (lua256) no screen-event hook any more: the confirm itself starts the battle (the hook always saw
                        -- "BattleStart" right after it), so the start is recorded here, with the curtain the hook used to raise
                        if (okP or okR) and not (RL_FLAGS and RL_FLAGS.bchook) then
                            rlBattleStartAt = os.clock()
                            if rlReadSelection then pcall(rlReadSelection, "confirm (polled)") end
                            if menu and menu.curtain and rlMenuMode == "survival" then safe("menu curtain", function() menu.curtain(true, 15000, true) end) end
                        end
                        -- the popup's Confirm reaches the screen as EventNotification("BattleStart") (seen in the
                        -- log when the player confirms by hand); send that ourselves
                        rlLastBcEvent = nil
                        local okN, errN = pcall(function() bc:EventNotification("BattleStart") end)
                        if okN and not (RL_FLAGS and RL_FLAGS.bchook) then rlLastBcEvent = "BattleStart" end   -- (lua256) no hook to report it
                        log("auto start: EventNotification(BattleStart) as string " .. (okN and "sent" or tostring(errN)))
                        ExecuteWithDelay(400, function() ExecuteInGameThread(function()
                            if rlLastBcEvent ~= "BattleStart" and valid(bc) and (rlLoadCount or 0) == loads0 then
                                local ok2, e2 = pcall(function() bc:EventNotification(FName("BattleStart")) end)
                                log("auto start: EventNotification(BattleStart) as FName " .. (ok2 and "sent" or tostring(e2)))
                            end
                        end) end)
                    end
                end) end)
            end
            ExecuteWithDelay(60, function() step(1) end)
            ExecuteWithDelay(900, function() step(2) end)     -- (lua98) was 350 ms: the run sometimes started with
                                                               -- "Settings from the Last Played Save Slot" (10-14 test)
end
local function setupDifficultyList(noFocus)
    rlCrumb("setupDifficultyList")
    local bc = liveWidget("WB_BossChallenge_Set_C")
    if not bc then log("difficulty list: boss challenge screen not found"); return end
    -- (lua243) the open path and the lobby poll both set the list up; a second set-up of the same screen within 3 s is skipped
    if rlBcSetupAddr == bc:GetAddress() and os.clock() - (rlDiffSetupAt or -100) < 3 then return end
    rlDiffSetupAt = os.clock()
    rlBcSetupAddr = bc:GetAddress()
    -- (lua70) the voice/music helper is started only once the player is in OUR menu (menu sounds, [M] jukebox)
    if rlMenuMode == "survival" and ann and ann.startHelper then safe("voice helper", ann.startHelper) end
    local list = findChild(bc, "SBListViewWidget_108")
    if not list then log("difficulty list: list not found"); return end
    bcList = list
    hookBossChallenge(bc, list)
    local n, count = labelDifficulties(list)
    log(string.format("difficulty list: %d items, %d difficulty stages labelled", n, count))
    if n == 0 then rlBcSetupAddr = nil; return end
    -- the game may refill the list a moment later; label again
    for _, ms in ipairs({ 1500, 4500 }) do
        ExecuteWithDelay(ms, function()
            ExecuteInGameThread(function() safe("relabel", function() if valid(list) then labelDifficulties(list) end end) end)
        end)
    end
    -- watch the list selection while this screen is open (it follows navigation); stops when the screen closes.
    -- 2 reads per second, only on this menu screen - never during gameplay.
    -- the detail panel and the start popup read the boss name from the stock table ("Mann / Xion"):
    -- overwrite those labels while a difficulty is selected. Widgets are looked up once per screen.
    local detail = nil
    local function labelDetail(d)
        if not detail then
            detail = {}
            local found = {}
            for _, nm in ipairs({ "Text_Boss", "Text_area", "Text_PopupBossName", "Text_PopupAreaName", "Text_NoRecord" }) do
                local w = try(function() local v = bc[nm]; if valid(v) then return v end end) or findChild(bc, nm)
                if w then detail[nm] = w; found[#found + 1] = nm end
            end
            log("detail labels found: " .. (#found > 0 and table.concat(found, ", ") or "none"))
        end
        local D = DIFFICULTIES[d]
        local want = {
            Text_Boss = D.name, Text_PopupBossName = D.name,
            Text_area = MODE_NAME, Text_PopupAreaName = MODE_NAME .. " - " .. D.sub,
            Text_NoRecord = "Survive " .. WAVES_TO_WIN .. " waves. " .. D.sub .. ".",
        }
        for nm, w in pairs(detail) do
            if valid(w) and try(function() return w:GetText():ToString() end) ~= want[nm] then
                safe("detail label", function() w:SetText(FText(want[nm])) end)
            end
        end
    end
    local watchGen = (rlWatchGen or 0) + 1; rlWatchGen = watchGen
    rlWatchFrozen = false
    local function watch()
        if rlWatchGen ~= watchGen then return end
        ExecuteInGameThread(function()
            if rlWatchGen ~= watchGen then return end      -- frozen while this tick was queued (map load)
            local alive = false
            local tw0 = os.clock()
            safe("selection watch", function()
                if not (valid(bc) and valid(list)) then return end
                if try(function() return bc:IsInViewport() end) ~= true then return end
                alive = true
                -- switching Story/Normal/Hard refills the list with fresh items: relabel when ours are gone
                local first = list:GetItemAt(FIRST_RL_INDEX)
                if (list:GetNumItems() >= STOCK_COUNT + #DIFFICULTIES and rlMenuMode == "boss")
                   or (first and rlMenuMode == "survival" and try(function() return first.BossNameText:ToString() end) ~= DIFFICULTIES[1].name) then
                    local n, c = labelDifficulties(list)
                    if c > 0 then log("list refilled (tab switch?) -> relabelled " .. c .. " difficulties") end
                end
                local sel = list:BP_GetSelectedItem()
                local idx = sel and list:GetIndexForItem(sel)
                local d = difficultyOfIndex(idx)
                if d and RL_OMEGA_ITEM and rlMenuMode == "survival" and not rlPopupOpen then
                    rlSyncFinalSel(idx)
                    -- (lua299) Omega locked: the game's list may not rest on its entry
                    if rlFinalSel and not (menu and menu.unlocked and menu.unlocked(6)) then
                        local i = FIRST_RL_INDEX + 4
                        local item = list:GetItemAt(i)
                        list:SetSelectedIndex(i); list:NavigateToIndex(i)
                        safe("refocus", function() bc:RestoreFocusToListView(list, item) end)
                        rlFinalSel = false; idx = i
                    end
                end
                if d then labelDetail(d) end
                if idx and idx >= 0 and rlOnFocusDifficulty and not rlPopupOpen then rlOnFocusDifficulty(d, "selection watch") end   -- (lua242)
                -- (v21) our menu: keep the game's selection on an UNLOCKED difficulty row and draw the menu over it
                if rlMenuMode ~= "survival" and rlSkinFor == bc:GetAddress() then
                    rlSkinBc(bc, false)
                    local pw1 = rlPopW and rlPopFor == bc:GetAddress() and rlPopW[1]
                    if pw1 and valid(pw1) and try(function() return pw1:GetRenderOpacity() end) ~= 1 then safe("popup back", function() pw1:SetRenderOpacity(1.0) end) end
                end
                if rlMenuMode == "survival" and menu then
                    safe("menu skin", function() rlSkinBc(bc, true) end)
                    -- (v23.1) lower the curtain once the screen's intro animation is over (it re-shows its logo/pattern)
                    -- (lua124, user: the menu's animated background was missing) the top cover also lifts once the
                    -- screen's intro animation is over, so the game's backdrop shows again behind the menu
                    if menu.topUp and not menu.inStart and menu.visible() and os.clock() - (menu.shownAt or 0) > 1.5
                       and try(function() return bc:IsAnyAnimationPlaying() end) ~= true then
                        safe("top curtain down", function() menu.topCurtain(false) end)
                    end
                    if menu.curtainUp and menu.visible() and os.clock() - (menu.shownAt or 0) > 1.1
                       and try(function() return bc:IsAnyAnimationPlaying() end) ~= true then
                        safe("curtain down", function() menu.curtain(false) end)
                    end
                    -- the game's start popup / rewards screen live inside this screen, under our menu: while one
                    -- of them is showing, step aside (Hidden = 2, Collapsed = 1)
                    if rlPopW == nil or rlPopFor ~= bc:GetAddress() then
                        rlPopFor = bc:GetAddress()
                        rlPopW = { findChild(bc, "Overlay_popup"), findChild(bc, "WB_BossRewardFull") }
                        log("menu: popup widgets " .. tostring(rlPopW[1] ~= nil) .. " / " .. tostring(rlPopW[2] ~= nil))
                    end
                    local wasOpen = rlPopupOpen
                    rlPopupOpen = false
                    for k = 1, 2 do
                        local pw = rlPopW[k]
                        local v = pw and valid(pw) and try(function() return pw:GetVisibility() end)
                        if v ~= nil and v ~= 1 and v ~= 2 then rlPopupOpen = true end
                    end
                    if rlPopupOpen ~= wasOpen then log("menu: game popup " .. (rlPopupOpen and "open" or "closed -> menu back")) end
                    if not rlPopupOpen then rlPopupGiveBack = false end
                    -- keep the start popup invisible in our mode (it draws above our menu for a frame when it opens)
                    local pw1 = rlPopW[1]
                    if pw1 and valid(pw1) and not rlPopupGiveBack and try(function() return pw1:GetRenderOpacity() end) ~= 0 then
                        safe("popup invisible", function() pw1:SetRenderOpacity(0.0) end)
                    end
                    -- (v21) this mode always plays with EVE Preset - Maximum: when the start popup opens, pick
                    -- Maximum and confirm it ourselves, keeping our menu over it. If that hasn't started the run
                    -- within 2.5 s, step aside and let the player use the popup.
                    -- (lua212) only the START popup (Overlay_popup) - never the rewards screen (Square / X on the pad)
                    if rlPopupOpen and not wasOpen then
                        local p1 = rlPopW[1]; local v1 = p1 and valid(p1) and try(function() return p1:GetVisibility() end)
                        local startPopup = v1 ~= nil and v1 ~= 1 and v1 ~= 2
                        if startPopup and rlCoopBlocksStart and rlCoopBlocksStart() then   -- (lua481)
                            local why = rlCoopGateOn and "waiting for a co-op player" or "co-op menu"
                            rlCancelStartPopup(bc, why)
                            pcall(function() p1:SetRenderOpacity(0.0) end)      -- (lua482) never shown
                            rlAutoStartUntil = os.clock() + 2.0                 -- (lua483) the SP menu stays up while it closes
                            -- (lua482) still up 300 ms later -> a real Esc from the helper closes it (an Esc with no popup would leave the screen)
                            ExecuteWithDelay(300, function() ExecuteInGameThread(function() safe("blocked popup esc", function()
                                local pw = rlPopW and rlPopW[1]
                                local vv = pw and valid(pw) and try(function() return pw:GetVisibility() end)
                                if not (vv ~= nil and vv ~= 1 and vv ~= 2) then log("START BLOCKED: popup closed by the cancel"); return end
                                if ann and ann.dir then
                                    RL_KEYSEQ = (RL_KEYSEQ or 0) + 1
                                    local f = io.open(ann.dir() .. "\\key_request.txt", "w")
                                    if f then f:write(string.format("%d ESC %d\n", RL_KEYSEQ, os.time())); f:close() end
                                    rlBlockedEscAt = os.clock()   -- (lua484) coopmenu v12 ignores this Esc
                                    log("START BLOCKED: popup still up -> asked the helper for an Esc tap")
                                end
                            end) end) end)
                            if rlCoopGateOn and ann and ann.splash then safe("gate splash", function() ann.splash("WAITING FOR A PLAYER", "The run starts once a player joins. To start alone: CO-OP menu > WAIT FOR A PLAYER: OFF", { 0.35, 0.9, 1.0 }, 5.0) end) end
                            startPopup = "blocked"
                        end
                        if startPopup == true and not (RL_FLAGS and RL_FLAGS.bchook) and rlReadSelection then
                            pcall(rlReadSelection, "popup open (polled)")   -- (lua256) was the PopupOpen_Sound hook
                        end
                        if startPopup == "blocked" then
                            -- (lua481) nothing more: the popup was cancelled above
                        elseif startPopup and not (rlRewardAt and os.clock() - rlRewardAt < 3.0) then
                            safe("auto start", function() rlAutoStart(bc, rlPopW[1]) end)
                        else
                            log("menu: popup is not the start popup (rewards screen) -> no auto start, closing it")
                            local bcw = bc
                            ExecuteWithDelay(30, function() ExecuteInGameThread(function() safe("close rewards", function() rlCloseRewards(bcw) end) end) end)
                        end
                    end
                    -- (v27) W / Up on OMEGA PROTOCOL: our row 6 steps back to 5, but the game's own list moved 5 -> 4 on
                    -- the same key press - put it back on 5
                    if d == 4 and rlMenuSel == 5 and rlFinalUpAt and os.clock() - rlFinalUpAt < 1.0 then
                        rlFinalUpAt = nil
                        local i = FIRST_RL_INDEX + 4
                        local item = list:GetItemAt(i)
                        list:SetSelectedIndex(i); list:NavigateToIndex(i)
                        safe("refocus", function() bc:RestoreFocusToListView(list, item) end)
                        d, idx = 5, i
                    end
                    local okD = d and menu.unlocked(d)
                    if not okD and not rlPopupOpen then
                        local want = (rlMenuSel and menu.unlocked(rlMenuSel)) and rlMenuSel or 1
                        if d and not menu.unlocked(d) then want = d - 1; while want > 1 and not menu.unlocked(want) do want = want - 1 end end
                        local i = FIRST_RL_INDEX + want - 1
                        local item = list:GetItemAt(i)
                        list:SetSelectedIndex(i); list:NavigateToIndex(i)
                        safe("refocus", function() bc:RestoreFocusToListView(list, item) end)
                        d, idx = want, i
                    end
                    rlMenuSel = d
                    if d ~= 5 then rlFinalSel = false end
                    if rlPopupOpen and os.clock() > (rlAutoStartUntil or 0) then safe("menu hide", function() menu.hide() end)
                    elseif not rlPopupOpen then local dd = (rlFinalSel and d == 5) and 6 or d; safe("menu update", function() menu.update(dd, DIFFICULTIES, TIERS, rlBossInfo) end) end
                end
                if not d and rlWantFocusUntil and os.clock() < rlWantFocusUntil then
                    local i = FIRST_RL_INDEX + (rlLastPicked or 1) - 1
                    if rlAutoOmega and RL_OMEGA_ITEM then i = FIRST_RL_INDEX + #DIFFICULTIES end   -- (lua303)
                    local item = list:GetItemAt(i)
                    list:SetSelectedIndex(i); list:NavigateToIndex(i)
                    safe("refocus", function() bc:RestoreFocusToListView(list, item) end)
                    log("selection was moved off our difficulties -> focused it again")
                end
                iconTick = (iconTick or 0) + 1
                local t0 = os.clock()
                -- (v18.1) full icon pass every 2 s, or right away when the selection moved (the game redraws then)
                if idx ~= rlLastSelIdx or iconTick % 4 == 1 then safe("icon pass", function() iconPass(list) end) end
                if idx ~= rlLastSelIdx then log(string.format("list selection: index %s -> %s%s", tostring(rlLastSelIdx), tostring(idx), rlFinalSel and " (Omega row)" or "")) end   -- (lua337)
                rlLastSelIdx = idx
                rlIconCost = (rlIconCost or 0) + (os.clock() - t0); rlIconN = (rlIconN or 0) + 1
                if rlIconN % 40 == 0 then log(string.format("icon pass cost: %.1f ms average", rlIconCost / rlIconN * 1000)) end
                if d ~= rlDifficulty then
                    rlDifficulty = d
                    if d then rlLastPicked = d end
                    log("selected: " .. (d and ("difficulty " .. d .. " " .. DIFFICULTIES[d].name) or ("normal boss (index " .. tostring(idx) .. ")")))
                end
            end)
            rlWatchCost = (rlWatchCost or 0) + (os.clock() - tw0); rlWatchN = (rlWatchN or 0) + 1
            if rlWatchN % 40 == 0 then log(string.format("selection watch cost: %.1f ms average per tick", rlWatchCost / rlWatchN * 1000)) end
            if not alive then
                local loads = rlLoadCount or 0
                local opens = rlOpenSeq or 0                -- (lua294, Schizo 02:59 black screen): reopened 2 s later, this reset
                ExecuteWithDelay(4000, function()       -- (v21) closed back to the title (no run started): forget the mode
                    -- fired mid-open and the list was filtered as the game's Boss Challenge (our 5 difficulties removed)
                    if (rlLoadCount or 0) == loads and not rlBcSetupAddr and (rlOpenSeq or 0) == opens then rlDifficulty = nil; rlMenuMode = nil end
                end)
            end
            if not alive and menu then menu.hide() end
            if alive then ExecuteWithDelay(rlMenuMode == "survival" and 150 or 500, watch) else rlBcSetupAddr = nil; rlListClosedAt = os.clock(); log("difficulty watch stopped (screen closed); run difficulty: " .. (rlDifficulty and DIFFICULTIES[rlDifficulty].name or "none")) end
        end)
    end
    ExecuteWithDelay(600, watch)
    rlWatchResume = function()          -- used by the keyboard fallback when a start popup is cancelled
        watchGen = (rlWatchGen or 0) + 1; rlWatchGen = watchGen; rlWatchFrozen = false
        ExecuteWithDelay(100, watch)
    end
    if noFocus then return end
    rlWantFocusUntil = os.clock() + 5        -- the game may move the selection back to the top after we set it
    -- focus the last difficulty played
    local i = FIRST_RL_INDEX + (rlLastPicked or 1) - 1
    if rlAutoOmega and RL_OMEGA_ITEM then i = FIRST_RL_INDEX + #DIFFICULTIES end   -- (lua303) autoloop: Omega's own entry
    local item = list:GetItemAt(i)
    list:SetSelectedIndex(i)
    list:NavigateToIndex(i)
    ExecuteWithDelay(250, function()
        ExecuteInGameThread(function() safe("focus difficulty", function() bc:RestoreFocusToListView(list, item) end) end)
    end)
end

-- Stop the selection watcher before the game changes maps: a tick that touches the boss challenge screen
-- while the old map is being torn down crashes the game (seen 21:33 after Start). Two guards:
--  1) UE4SS LoadMap pre-hook (if this UE4SS build has it) stops the watcher the instant travel begins;
--  2) Start/confirm keys (Space/Enter) read the selection once and freeze the watcher; it resumes if the
--     popup is cancelled (Esc / Backspace) and the list is still on screen.
local function freezeWatcher(why)
    if rlWatchGen then rlWatchGen = rlWatchGen + 1 end
    rlWatchFrozen = true
    log("difficulty watch frozen (" .. why .. "); run difficulty: " .. (rlDifficulty and DIFFICULTIES[rlDifficulty].name or "none"))
end
function rlLoadHeartbeat(n)
    if n > 120 then return end
    ExecuteWithDelay(250, function() ExecuteInGameThread(function()
        if not rlLoadInProgress then return end
        print(string.format("%s [RoguelikeMode] LOADTRACE hb %d (%.1f s)\n", os.date("%H:%M:%S"), n, os.clock() - (rlLoadTrace or os.clock())))
        rlLoadHeartbeat(n + 1)
    end) end)
end
pcall(function() RegisterLoadMapPostHook(function()
    print(string.format("%s [RoguelikeMode] LOADTRACE LoadMap post-hook (%.1f s)\n", os.date("%H:%M:%S"), os.clock() - (rlLoadTrace or os.clock())))
end) end)
local okPre = pcall(function()
    RegisterLoadMapPreHook(function(engine, wctx, url, pending, err)
        if rlRestartPoll then pcall(rlRestartPoll, "map load") end   -- (lua256) only with debugflag crpoll (lua257)
        rlLoadTrace = os.clock()                 -- (lua125) trace every script block for 25 s
        -- (lua230) which map is this load going to? (the Retry path travels LOBBY -> E04 without OpenLevel)
        pcall(function()
            local u = url and url:get()
            local m = u and (try(function() return u.Map:ToString() end) or try(function() return tostring(u.Map) end))
            print(string.format("%s [RoguelikeMode] LOADTRACE target map: %s\n", os.date("%H:%M:%S"), tostring(m)))
        end)
        print(string.format("%s [RoguelikeMode] LOADTRACE map load begins (load #%d)\n", os.date("%H:%M:%S"), (rlLoadCount or 0) + 1))
        -- (lua311) debugflag "freeleft": leaving a run map, destroy the dead / hidden enemy bodies of that map first
        if RL_FLAGS and RL_FLAGS.freeleft and rlWasRunMap then
            local n, m = 0, 0
            pcall(function()
                for _, c in ipairs(FindAllOf("SBCharacter") or {}) do
                    local fn = try(function() return c:GetFullName() end) or ""
                    if not fn:find("CH_P_EVE", 1, true) and not fn:find("Lobby", 1, true) and not fn:find("LOBBY", 1, true) then
                        m = m + 1
                        local hid = try(function() return c.bCharacterHiddenInGame end) == true
                        if hid or rlIsDeadNow(c) then
                            if pcall(function() c:K2_DestroyActor() end) then n = n + 1 end
                        end
                    end
                end
            end)
            print(string.format("%s [RoguelikeMode] LOADTRACE freeleft: %d of %d enemy bodies destroyed before leaving the run map\n", os.date("%H:%M:%S"), n, m))
        end
        -- (lua204) which worlds are still in memory right before this load
        pcall(rlWorldCensus, "before load #" .. tostring((rlLoadCount or 0) + 1))
        -- (lua202) quiesce + zone-event dose of the map being left + load heartbeat
        rlLoadInProgress = true
        rlBaseMove = {}                          -- (lua206) base movement speeds belong to this map's bodies
        pcall(rlQuiesce, "map load")
        pcall(function()
            local parts = {}
            for k, v in pairs(rlZeCount) do parts[#parts + 1] = k .. "=" .. v end
            print(string.format("%s [RoguelikeMode] LOADTRACE zone events this map: %s | last %.1f s ago | suppressed %d\n",
                os.date("%H:%M:%S"), table.concat(parts, " "), rlZeLastAt and (os.clock() - rlZeLastAt) or -1, rlZeSuppressed))
            rlZeCount, rlZeSuppressed = {}, 0
        end)
        pcall(rlLoadHeartbeat, 1)
        -- (lua199, second-run crash hunt round 6) debugflag "resetbodies": every feature on its own (hazards / tiers / gates
        -- / aggro) leads to the 2nd-arena-load crash, all four off almost never does. What they share: they change the
        -- game's (pooled) enemy bodies. Before leaving the arena, put every enemy body back to plain game state.
        if RL_FLAGS and RL_FLAGS.resetbodies and rlWasRunMap then
            local n = 0
            pcall(function()
                for _, c in ipairs(FindAllOf("SBCharacter") or {}) do
                    local isEve = try(function() return c:GetFullName():find("CH_P_EVE") ~= nil end)
                    if not isEve then
                        n = n + 1
                        pcall(function() if c.CustomTimeDilation ~= 1.0 then c.CustomTimeDilation = 1.0 end end)
                        pcall(function() local sc = c:GetActorScale3D(); if math.abs(sc.X - 1) > 0.01 or math.abs(sc.Z - 1) > 0.01 then c:SetActorScale3D({ X = 1.0, Y = 1.0, Z = 1.0 }) end end)
                        pcall(function() local ctl = c.Controller; if ctl then ctl:K2_ClearFocus(); ctl:StopMovement() end end)
                    end
                end
            end)
            print(string.format("%s [RoguelikeMode] LOADTRACE resetbodies: %d enemy bodies put back to normal\n", os.date("%H:%M:%S"), n))
        end
        -- (lua198, second-run crash hunt) debugflag "cleanwidgets": take every widget the mod put on the screen off it
        -- before the engine tears the old world down (menu, curtains, HUD, hazard banners were only dropped from Lua)
        if RL_FLAGS and RL_FLAGS.cleanwidgets and RL_VW then
            local n = 0
            for _, w in ipairs(RL_VW) do if valid(w) and pcall(function() w:RemoveFromParent() end) then n = n + 1 end end
            RL_VW = {}
            print(string.format("%s [RoguelikeMode] LOADTRACE cleanwidgets: %d widgets removed\n", os.date("%H:%M:%S"), n))
        end
        if ann then ann.forget() end            -- the HUD widget dies with the old map
        if menu then menu.forget() end; rlPopupOpen = false
        if hz and hz.killAllFx then pcall(hz.killAllFx, "map load") end   -- (lua327) the mod's effects die BEFORE the old world is torn down
        if rlCoopPuppet then   -- (lua465) the co-op puppet goes too
            local pp = rlCoopPuppet; rlCoopPuppet = nil; rlCoopPuppetAnim = nil
            for _, p in ipairs(pp) do pcall(function() if valid(p.a) then p.a:K2_DestroyActor() end end) end
            log("COOPPROBE: puppet removed (map load pre-hook)")
        end
        if hz then hz.forget() end
        if ann and ann.musicStop then pcall(function() ann.musicStop(800) end) end
        if rlNativePhaseReset then rlNativePhaseReset() end
        if RL_TACHY and RL_TACHY.reset then pcall(RL_TACHY.reset, "map load") end
        rlLoadCount = (rlLoadCount or 0) + 1
        if rlForceLiveRefresh then rlForceLiveRefresh() end   -- (lua291) the in-run live list belongs to the old map
        rlDeathExitAt = nil; rlDeathExitDone = nil            -- (lua189)
        rlEntryButton = nil; rlEntryHover = false
        rlWCache = {}                              -- (lua111) widgets die with the map
        rlAdopted = {}                             -- (lua256) adopted bodies belong to the old map
        rlCarry, rlSyncSeen, rlSyncWave = {}, 0, nil   -- (lua271) wave-sync state belongs to the old map too
        rlLimboSince, rlLimboSwept, rlLimboAggroAt, rlLimboWoken, rlLimboRecovered = {}, 0, {}, 0, 0   -- (lua277 / 277c)
        rlLimboSeenAt = {}                             -- (lua277i)
        rlLimboWakeN, rlLimboBrought = {}, {}          -- (lua280 R4) wake / bring counts per body belong to the old map's addresses
        rlLimboDiagN, rlLimboExitN, rlSpreadTP, rlLimboLogged = 0, 0, {}, {}  -- (lua277d / e)
        rlStuckProbed, rlKillTests, rlKillOk, rlRelTests, rlRelOk, rlCompProbed = false, 0, 0, 0, 0, false   -- (lua277g / h / i)
        rlIconImg = {}; rlTabCache = nil               -- (lua274) menu widgets of the old map are gone: forget them (post-win crash)
        if rlForgetActors then pcall(rlForgetActors) end   -- (lua256) no actor reference survives a map load
        rlNameOf = {}                              -- (lua240) addresses get reused by the next map's objects
        if rlSfoForgetMap then pcall(rlSfoForgetMap) end   -- (lua246) cached lookups of the old map's objects
        rlCurtainPrepped = false
        -- (v18.3) a run only starts when this map load was started from the boss challenge list with one of
        -- our difficulties selected (not "Continue" on the title screen, not leaving the arena)
        -- (lua70) and ONLY when the player came through our Survival Protocol entry (rlMenuMode == "survival"); the
        -- "list just closed" path additionally needs a start that was really confirmed in the last 15 s
        local survival = rlMenuMode == "survival" and rlDifficulty ~= nil
        local viaList = survival and rlBcSetupAddr ~= nil and not rlWatchFrozen
        local viaRetry = survival and os.clock() < (rlRetryArmUntil or -1)              -- "Retry" on the results screen
        -- (v18.9) the list screen may report "closed" a moment before the arena load starts (seen on Don't Blink)
        local viaClosed = survival and os.clock() - (rlListClosedAt or -100) < 3 and os.clock() - (rlBattleStartAt or -100) < 15
        rlRunArmed = (viaList or viaRetry or viaClosed) and true or false
        -- (lua488) SBO mode: a Boss Challenge SBO started from the co-op save is armed from SBO's request (rlSboStart).
        -- No standalone lock or "collect everything" gate below: the request's tier and SBO mode's lock rule decided.
        -- (lua488) through pcall: an error must not skip freezeWatcher and rlStopRunLoops below (v18.1).
        local okSbo, sboRun = true, false
        if not rlRunArmed then okSbo, sboRun = pcall(rlSboStart) end
        if not okSbo then log("SBO mode: start check failed (" .. tostring(sboRun) .. ")") sboRun = false end
        rlRunArmed = rlRunArmed or sboRun
        if rlRunArmed and rlBgmMute then rlBgmMute(true) end
        if rlRunArmed and rlApplyArena then pcall(rlApplyArena, rlDifficulty, "arm") end   -- (lua281)
        if rlRunArmed then rlRunArmedAt = os.clock() end                                    -- (lua282) run time for the bests
        if rlRunArmed and not sboRun and menu and menu.unlocked and rlDifficulty and not menu.unlocked(rlDifficulty) then   -- (lua190) (lua488 not for SBO's start)
            log("LOCKED difficulty " .. rlDifficulty .. " was started: not a Survival Protocol run (plays as the plain boss challenge)")
            rlRunArmed = false
        end
        rlRunArmedBy = (sboRun and "sbo") or (viaList and "list") or (viaClosed and "closed") or (viaRetry and "retry") or nil   -- (lua488) "sbo"
        rlRunActive = rlRunArmed                -- (lua70) provisional (enemies of the run map are built during the load);
                                                -- ClientRestart confirms or clears it
        rlRetryArmUntil = -1; rlBattleStartAt = nil          -- (lua70) one-shot: never re-used by a later load
        if rlRunArmed then                                    -- (v26b) OMEGA PROTOCOL = difficulty 5 + our row 6 selected
            if not sboRun then                                -- (lua488) SBO's start: rlSboStart set it from the request's tier
                rlFinalChallenge = (rlDifficulty == 5 and ((rlFinalSel and rlBcSetupAddr ~= nil) or os.clock() - (rlFinalAtStart or -100) < 30
                    or (rlRunArmedBy == "retry" and rlFinalChallenge))
                    and menu and menu.allCollected and menu.allCollected()) or false
            end
            if hz then hz.MIN, hz.MAX = rlFinalChallenge and 4 or 2, rlFinalChallenge and 6 or 5 end
            log("run armed: difficulty " .. tostring(rlDifficulty) .. (rlFinalChallenge and " (OMEGA PROTOCOL)" or ""))
        end
        rlBcSetupAddr = nil; if not rlWatchFrozen then freezeWatcher("map load") end
        -- (v18.1) stop every per-second loop that touches widgets/actors before the old map is torn down
        if rlStopRunLoops then rlStopRunLoops() end
        if rlCancelTitleWait then rlCancelTitleWait() end
        rlCleanLoadAt = os.clock()                            -- (lua144) clean footage mode: no widget scans during a load
        print(string.format("%s [RoguelikeMode] LOADTRACE pre-hook done\n", os.date("%H:%M:%S")))
    end)
end)
log("LoadMap pre-hook: " .. (okPre and "ok" or "not available in this UE4SS"))
if not okPre then
    local function onStartKey()
        if rlBcSetupAddr == nil or rlWatchFrozen then return end
        ExecuteInGameThread(function()
            safe("start key", function()
                if bcList and valid(bcList) then
                    local sel = bcList:BP_GetSelectedItem()
                    local d = difficultyOfIndex(sel and bcList:GetIndexForItem(sel))
                    rlSyncFinalSel(sel and bcList:GetIndexForItem(sel))   -- (lua299)
                    rlDifficulty = d; if d then rlLastPicked = d end
                    -- (v26) FINAL CHALLENGE = difficulty 5's arena with harder rules (row 6 in our menu)
                    rlFinalChallenge = (d == 5 and rlFinalSel and menu and menu.allCollected and menu.allCollected()) or false
                    if hz then hz.MIN, hz.MAX = rlFinalChallenge and 4 or 2, rlFinalChallenge and 6 or 5 end
                    if rlFinalChallenge then log("FINAL CHALLENGE run") end
                end
            end)
            freezeWatcher("start pressed")
        end)
    end
    local function onCancelKey()
        if rlBcSetupAddr == nil or not rlWatchFrozen then return end
        ExecuteWithDelay(400, function()
            if rlBcSetupAddr ~= nil and rlWatchFrozen and rlWatchResume then
                ExecuteInGameThread(function() safe("resume watch", rlWatchResume) end)
            end
        end)
    end
    -- (v26) row 6 FINAL CHALLENGE lives only in our menu: S / Down on difficulty 5 moves onto it, W / Up back
    RegisterKeyBind(Key.SPACE, onStartKey); RegisterKeyBind(Key.RETURN, onStartKey)
    RegisterKeyBind(Key.ESCAPE, onCancelKey); RegisterKeyBind(Key.BACKSPACE, onCancelKey)
end

-- (lua189, Nexus report 10-17: "ESC wouldn't leave the death screen, had to restart the game") ESC on the
-- Survival death screen leaves the challenge the same way the Exit button does (FinishExistBossChallenge)
-- (lua237, Vera P3: a player still couldn't leave the death screen) one exit path for ESC, the 25 s auto-exit and the
-- retry: FinishExistBossChallenge on the death widget (looked up fresh if the cached one is gone); if no map load
-- has started 8 s later, it is tried again (up to 3 times).
function rlDeathLeave(why, n)
    n = n or 1
    if rlQuitting or not rlDeathExitAt then return end
    -- (lua488 P2) an SBO run: SP's leave calls no FinishExistBossChallenge (it leads to the title). It writes the quit
    -- result when the run has none yet (a death wrote fail) and waits for SBO's reload.
    if rlSboRun then
        if rlDeathExitDone then return end
        rlDeathExitDone = true
        rlSboResult("quit", (wave > 0 and wave) or rlRunLastWave or 0, rlRefilled)
        log("SBO mode: leave (" .. tostring(why) .. ") - waiting for SBO to bring EVE back")
        return
    end
    rlDeathExitDone = true
    local lc = rlLoadCount
    ExecuteInGameThread(function() safe("death exit", function()
        if rlLoadCount ~= lc then return end
        local d = rlGetDeadW and rlGetDeadW()
        if not d and rlFindDeathScreen then d = rlFindDeathScreen() end
        if d and valid(d) then
            log(string.format("death screen: leaving the challenge (%s, try %d)", why, n))
            d:FinishExistBossChallenge()
        else
            log(string.format("death screen: no death widget found (%s, try %d)", why, n))
        end
    end) end)
    if n < 3 then
        ExecuteWithDelay(8000, function()
            if rlLoadCount == lc and rlDeathExitAt and not rlLoadInProgress then rlDeathLeave(why .. " retry", n + 1) end
        end)
    elseif n == 3 then   -- (lua487) G13 fix 3: rlDeathExitDone locked ESC from the first try. Three tries with no map load free it.
        ExecuteWithDelay(8000, function()
            if rlLoadCount == lc and rlDeathExitAt then
                rlDeathExitDone = false
                rlDeathAutoExit()   -- (lua487) final check: a pad has no ESC. Arm the 25 s auto-exit again (same rlDeathExitAt, a map load stops it).
                log("death screen: 3 tries, no map load - ESC and the auto-exit work again")
            end
        end)
    end
end
RegisterKeyBind(Key.ESCAPE, function()
    if rlQuitting or not rlDeathExitAt or rlDeathExitDone or os.clock() - rlDeathExitAt < 1.5 then return end
    rlDeathLeave("ESC")
end)

-- (v26b) menu keys registered always (they were only registered on UE4SS builds without the LoadMap pre-hook)
local function finalNav(down)
    if not (menu and menu.visible and menu.visible()) or rlWatchFrozen then return end
    if RL_OMEGA_ITEM then return end      -- (lua299) the game's list has Omega's entry: the selection watch follows it (pad too)
    if not down and rlFinalSel then rlFinalUpAt = os.clock() end    -- (v27) the game's list also moves up on this key
    ExecuteInGameThread(function() safe("final nav", function()
        if down and rlMenuSel == 5 and not rlFinalSel then rlFinalSel = true
        elseif not down and rlFinalSel then rlFinalSel = false; rlFinalUpAt = os.clock() end
        menu.update((rlFinalSel and rlMenuSel == 5) and 6 or rlMenuSel, DIFFICULTIES, TIERS, rlBossInfo)
    end) end)
end
RegisterKeyBind(Key.S, function() finalNav(true) end); RegisterKeyBind(Key.DOWN_ARROW, function() finalNav(true) end)
RegisterKeyBind(Key.W, function() finalNav(false) end); RegisterKeyBind(Key.UP_ARROW, function() finalNav(false) end)
-- (v27) [F7] in the Survival Protocol menu: font gallery (typography test)
-- (hotkey audit 11-15) now Shift+F7: plain F7 is StellarCoop's follow key
RegisterKeyBind(Key.F7, { ModifierKey.SHIFT }, function() ExecuteInGameThread(function() safe("font gallery", function()
    if menu and menu.visible and menu.visible() and menu.toggleGallery then menu.toggleGallery() end
end) end) end)
-- (v26) [M] in the Survival Protocol menu: listen to this difficulty's unlocked tracks (full versions)
-- (v32, user 10-17 02:12) music player in the menu: [A] / [D] pick the previous / next unlocked track (full version)
-- and play it, [M] plays the selected track or stops it (back to the menu theme)
local function rlMenuPlay(id)
    if id then ann.music("full\\" .. id, true, 800); log("MUSIC player -> " .. id)
    elseif menu and menu.musicSilent then if ann.musicStop then ann.musicStop(600) end; log("MUSIC player -> stopped")   -- (lua295) stop = silence
    else ann.music("full\\d2_a", true, 800); log("MUSIC player -> menu theme") end
end
RegisterKeyBind(Key.M, function() ExecuteInGameThread(function() safe("menu listen", function()
    if not (menu and menu.visible and menu.visible() and ann and menu.musicToggle) then return end
    rlMenuPlay(menu.musicToggle())
end) end) end)
for _, kd in ipairs({ { Key.A, -1 }, { Key.D, 1 } }) do
    RegisterKeyBind(kd[1], function() ExecuteInGameThread(function() safe("menu music pick", function()
        if not (menu and menu.visible and menu.visible() and ann and menu.musicStep) or rlRunActive then return end
        local id = menu.musicStep(kd[2])
        if id then rlMenuPlay(id) end
    end) end) end)
end

-- (lua206, playtest 10-18 03:08 "somehow I ended up on Story difficulty ... it's still navigating the invisible menu
-- beneath ours" + 03:22 "difficulty should be forced to Hard"): the Boss Challenge screen under our menu has its own
-- Story / Normal / Hard tabs (WB_CommonManual_Tabs_C with TabButton_StoryMode / _NormalMode / _HardMode), switched by
-- L1 / R1. While our menu is up the script keeps that tab on HARD. First launch also dumps the tab widgets' functions
-- and properties (TABS lines) so the exact switch can be hard-coded if the generic one below doesn't take.
local tabDumped = false
local function modeTabs()
    for _, t in ipairs(FindAllOf("WB_CommonManual_Tabs_C") or {}) do
        if valid(t) and findChild(t, "TabButton_HardMode") then return t end
    end
end
local function propsOf(o, pat)
    local out = {}
    local cl = try(function() return o:GetClass() end)
    local depth = 0
    while cl and valid(cl) and depth < 6 do
        pcall(function() cl:ForEachProperty(function(pr)
            local n = pr:GetFName():ToString()
            if not pat or n:lower():find(pat) then
                local v = try(function() return o[n] end)
                if type(v) == "number" or type(v) == "boolean" then out[#out + 1] = n .. "=" .. tostring(v) end
            end
        end) end)
        cl = try(function() local sc = cl:GetSuperStruct(); if valid(sc) then return sc end end); depth = depth + 1
    end
    return out
end
local function funcsOf(o)
    local out = {}
    pcall(function() o:GetClass():ForEachFunction(function(f) out[#out + 1] = f:GetFName():ToString() end) end)
    return out
end
local function tabSelected(btn)
    -- (lua208) the selected tab is the one with bFocused (TABS dump 10-18 03:47: normal bFocused=true, others false)
    return try(function() return btn.bFocused end) == true
end
function rlForceHardTab()
    local t = modeTabs(); if not t then return end
    local btns = { story = findChild(t, "TabButton_StoryMode"), normal = findChild(t, "TabButton_NormalMode"), hard = findChild(t, "TabButton_HardMode") }
    if not tabDumped then
        tabDumped = true
        log("TABS funcs: " .. table.concat(funcsOf(t), ", "))
        log("TABS props: " .. table.concat(propsOf(t), ", "))
        if btns.hard then
            log("TABS button funcs: " .. table.concat(funcsOf(btns.hard), ", "))
            for k, bt in pairs(btns) do if bt then log("TABS button " .. k .. " props: " .. table.concat(propsOf(bt), ", ")) end end
        end
    end
    if not btns.hard then return end
    local cur = (btns.hard and tabSelected(btns.hard)) and "hard" or (btns.normal and tabSelected(btns.normal)) and "normal"
        or (btns.story and tabSelected(btns.story)) and "story" or "?"
    if cur ~= rlTabLast then log("Boss Challenge mode tab: " .. cur); rlTabLast = cur end
    if cur == "hard" then
        if rlHardTry and not rlHardVal then rlHardVal = rlHardTry.v; log("Boss Challenge mode: Hard = SelectedDifficultyMode " .. tostring(rlHardVal)) end
        return
    end
    if cur == "?" then return end
    -- (lua209) the right-arrow handlers did nothing (03:47 / 06:34 logs). The screen keeps the mode in
    -- WB_BossChallenge_Set_C.SelectedDifficultyMode (0 while the Normal tab is focused). Set it and let the screen
    -- refresh; which number is Hard is learned from the tab that gets focused (tried 1 first, then 2).
    local bc = FindFirstOf("WB_BossChallenge_Set_C")
    if not (bc and valid(bc)) then return end
    local mode = try(function() return bc.SelectedDifficultyMode end)
    if rlHardTry and rlHardTry.v and cur == "story" and not rlHardVal then rlHardTry.v = rlHardTry.v + 1 end   -- overshot: Story
    rlHardTry = rlHardTry or { v = 1, n = 0 }
    if rlHardTry.n >= 6 then return end
    rlHardTry.n = rlHardTry.n + 1
    local v = rlHardVal or rlHardTry.v
    pcall(function() bc.SelectedDifficultyMode = v end)
    local okR = pcall(function() bc:RefreshStageProperties() end)
    local okE = pcall(function() bc:EventNotification("RefreshStageProperties") end)
    log(string.format("Boss Challenge mode: %s (SelectedDifficultyMode %s) -> set %d (refresh %s / %s)", cur, tostring(mode), v, tostring(okR), tostring(okE)))
    if not rlBcPropsDumped then
        rlBcPropsDumped = true
        local bc = FindFirstOf("WB_BossChallenge_Set_C")
        if bc and valid(bc) then
            local all = propsOf(bc)
            for i = 1, #all, 25 do log("BCPROPS " .. table.concat(all, ", ", i, math.min(#all, i + 24))) end
        end
    end
end
-- (lua216, active test 10-18 13:19 "the game doesn't default to Hard, that has to be implemented"): debugflag "tabtrace"
-- hooks every function of the Boss Challenge screen, its Story/Normal/Hard tab bar and a tab button, and logs each call
-- (TABTRACE). Press R1 / L1 on the menu once or twice: the log shows what the game calls to switch to Hard, which is
-- what the mod will call itself.
local TT_SKIP = { "Tick", "Paint", "Hover", "Unhover", "Construct", "Destruct", "OnMouse", "Sound", "Anim", "GetDesired", "NativeOn" }
local ttHooked, ttLast, ttTab = {}, {}, nil
-- (lua217, user 13:39 "switch to passive testing and get the game working on Hard as default"): debugflag "hardprobe".
-- 40 s after the menu is up (the test script presses keys first), list the tab bar's and tab buttons' functions, then
-- try candidate calls one at a time (2 s apart) and read the tab state + SelectedDifficultyMode after each.
RL_HP = nil
function rlHpState()
    local t = modeTabs(); local sel = "?"
    if t then for _, k in ipairs({ "StoryMode", "NormalMode", "HardMode" }) do
        local b = findChild(t, "TabButton_" .. k); if b and tabSelected(b) then sel = k end
    end end
    local bc = FindFirstOf("WB_BossChallenge_Set_C")
    return sel .. " / mode " .. tostring(bc and valid(bc) and try(function() return bc.SelectedDifficultyMode end))
end
function rlHardProbe()
    local now = os.clock()
    if not RL_HP then RL_HP = { t0 = now, step = 0, next = now + 40 }; log("HARDPROBE armed, starts in 40 s: " .. rlHpState()); return end
    if now < RL_HP.next or RL_HP.done then return end
    local t = modeTabs(); local bc = FindFirstOf("WB_BossChallenge_Set_C")
    if not (t and bc and valid(bc)) then return end
    if RL_HP.step == 0 then
        log("HARDPROBE tabs funcs: " .. table.concat(funcsOf(t), ", "))
        for _, k in ipairs({ "StoryMode", "NormalMode", "HardMode" }) do
            local b = findChild(t, "TabButton_" .. k)
            if b then log("HARDPROBE " .. k .. " button funcs: " .. table.concat(funcsOf(b), ", ")) end
        end
        local f = {}
        for _, n in ipairs(funcsOf(bc)) do if n:find("Tab") or n:find("Mode") or n:find("Diffic") or n:find("Shoulder") or n:find("Page") then f[#f + 1] = n end end
        log("HARDPROBE screen funcs (tab/mode): " .. table.concat(f, ", "))
        log("HARDPROBE tabs props: " .. table.concat(propsOf(t), ", "):sub(1, 1500))
        RL_HP.cands = {}
        local hb = findChild(t, "TabButton_HardMode")
        if hb then for _, n in ipairs(funcsOf(hb)) do
            if not n:find("Hover") and not n:find("Ubergraph") and not n:find("Construct") and not n:find("Destruct") and not n:find("Tick") then
                RL_HP.cands[#RL_HP.cands + 1] = { o = hb, n = n, tag = "hardbtn" }
            end
        end end
        for _, n in ipairs(funcsOf(t)) do
            if not n:find("Hover") and not n:find("Ubergraph") and not n:find("Construct") and not n:find("Destruct") and not n:find("Tick") then
                RL_HP.cands[#RL_HP.cands + 1] = { o = t, n = n, tag = "tabs", arg = 2 }
                RL_HP.cands[#RL_HP.cands + 1] = { o = t, n = n, tag = "tabs" }
            end
        end
        log("HARDPROBE " .. #RL_HP.cands .. " candidate calls")
        RL_HP.step, RL_HP.next = 1, now + 2
        return
    end
    local c = RL_HP.cands[RL_HP.step]
    if not c then RL_HP.done = true; log("HARDPROBE finished, no call switched to Hard. State: " .. rlHpState()); return end
    local before = rlHpState()
    local ok, err = pcall(function() if c.arg ~= nil then c.o[c.n](c.o, c.arg) else c.o[c.n](c.o) end end)
    local tag = string.format("%s:%s(%s)", c.tag, c.n, c.arg ~= nil and tostring(c.arg) or "")
    log("HARDPROBE call " .. RL_HP.step .. " " .. tag .. " -> " .. (ok and "ok" or ("error " .. tostring(err):sub(1, 80))))
    ExecuteWithDelay(700, function() ExecuteInGameThread(function() safe("hard probe read", function()
        local after = rlHpState()
        log("HARDPROBE after " .. tag .. ": " .. before .. " -> " .. after)
        if after:find("^HardMode") and not RL_HP.done then RL_HP.done = true; log("HARDPROBE SUCCESS via " .. tag .. " (" .. after .. ")") end
    end) end) end)
    RL_HP.step, RL_HP.next = RL_HP.step + 1, now + 2
end

-- (lua219, passive probe 10-18 13:41) HOW THE GAME SWITCHES TO HARD: the keyboard E / Q keys (R1 / L1 on a pad) run
-- old tab DefocusTabButton -> new tab FocusTabButton -> tabs RefreshFocus -> tabs EventNotification, and the screen's
-- SelectedDifficultyMode becomes 2 = HARD (1 = Story, 0 = Normal: lua209 set 1, i.e. Story, which is why it never
-- "stuck"). Survival Protocol now does the same while its menu is up: Hard tab focused + SelectedDifficultyMode 2 +
-- the screen refreshed. Checked every 0.5 s, so a stray L1/R1 is put back too. debugflag "nohard" turns it off.
function rlForceHard()
    -- (lua227, probes 3-5 at 14:05-14:16) the game only changes the mode - and reloads the list with the Hard entries -
    -- from REAL input: focusing the Hard tab + the tab bar's "Refresh" (lua225), the arrow handlers (lua226) and setting
    -- SelectedDifficultyMode (lua219) all left a Normal run. So the mod asks the audio helper for one tap of the game's
    -- own "next tab" key (E; it is only sent while the game window is in front), exactly what a player pressing R1 does.
    -- 0 = Normal -> E -> 2 = Hard; 1 = Story -> E -> Normal -> E -> Hard. debugflag "nohard" turns it off.
    if RL_FLAGS and RL_FLAGS.nohard then return end
    if rlMenuMode ~= "survival" or rlPopupOpen then return end
    local bc = FindFirstOf("WB_BossChallenge_Set_C")
    if not (bc and valid(bc)) then return end
    local addr = try(function() return bc:GetAddress() end)
    if addr ~= rlHardFor then rlHardFor, rlHardTries, rlHardOk, rlHardAt = addr, 0, false, os.clock() end   -- a new screen: start over
    local mode = try(function() return bc.SelectedDifficultyMode end)
    if mode == 2 then
        if not rlHardOk then rlHardOk = true; log("HARD: Boss Challenge mode is Hard (SelectedDifficultyMode 2)") end
        return
    end
    rlHardOk = false
    if os.clock() - (rlHardAt or 0) < ((rlHardTries == 0) and 1.0 or 1.5) then return end   -- (lua261) first tap 1.0 s (0.3 s tapped during the screen intro)   -- (lua252) first tap after 0.3 s (was 1.5 s: audible delay, user 10-19 17:27); retries still wait 1.5 s for the last tap to land
    if rlHardTries >= 6 then
        if not rlHardGaveUp then rlHardGaveUp = true; log("HARD: gave up after 6 key taps (mode " .. tostring(mode) .. ") - is the game window in front?") end
        return
    end
    rlHardTries = rlHardTries + 1; rlHardAt = os.clock()
    rlCrumb("Hard tap request " .. rlHardTries)
    local okW = false
    if ann and ann.dir then
        RL_KEYSEQ = (RL_KEYSEQ or 0) + 1
        local f = io.open(ann.dir() .. "\\key_request.txt", "w")
        if f then f:write(string.format("%d E %d\n", RL_KEYSEQ, os.time())); f:close(); okW = true end
    end
    log(string.format("HARD: mode %s -> asked the helper for a next-tab key tap (%d/6, %s)", tostring(mode), rlHardTries, okW and "request written" or "NO helper"))
end

-- (lua221) debugflag "propdiff": every second while the menu is up, snapshot the number / bool properties of the
-- Boss Challenge screen, its mode tab bar and the three tab buttons, and log what changed (PROPDIFF). Used to see
-- what a real E / R1 press changes besides SelectedDifficultyMode (the run still said "Normal Mode" with mode 2).
local pdLast = nil
function rlPropDiff()
    local snap = {}
    local bc = FindFirstOf("WB_BossChallenge_Set_C"); local t = modeTabs()
    local function add(tag, o) if o and valid(o) then for _, kv in ipairs(propsOf(o)) do local k, v = kv:match("^(.-)=(.*)$"); if k then snap[tag .. "." .. k] = v end end end end
    add("screen", bc); add("tabs", t)
    if t then for _, k in ipairs({ "StoryMode", "NormalMode", "HardMode" }) do add(k, findChild(t, "TabButton_" .. k)) end end
    for _, cn in ipairs({ "SBGameInstance", "SBPlayerController" }) do add(cn, FindFirstOf(cn)) end
    if pdLast then
        local ch = {}
        for k, v in pairs(snap) do if pdLast[k] ~= v and not k:find("Time") and not k:find("Remain") then ch[#ch + 1] = k .. ": " .. tostring(pdLast[k]) .. " -> " .. v end end
        if #ch > 0 then table.sort(ch); log("PROPDIFF " .. table.concat(ch, " | "):sub(1, 2500)) end
    else
        local n = 0; for _ in pairs(snap) do n = n + 1 end
        log("PROPDIFF first snapshot: " .. n .. " values")
    end
    pdLast = snap
end

-- (lua223) debugflag "evtrace": log every EventNotification the mode tab bar and the Boss Challenge screen receive,
-- with its argument (a native E / R1 press refills the list with the Hard entries; we need the event that does it)
RL_EVHOOKED = {}
function rlEvTrace()
    local function hk(o, tag)
        if not (o and valid(o)) then return end
        local cp = try(function() return o:GetClass():GetFullName():gsub("^%S+%s+", "") end)
        if not cp or RL_EVHOOKED[cp] then return end
        RL_EVHOOKED[cp] = true
        local ok = pcall(function() RegisterHook(cp .. ":EventNotification", function(self, ev)
            local e = try(function() return ev:get():ToString() end) or try(function() return tostring(ev:get()) end) or "?"
            log("EVTRACE " .. tag .. " EventNotification(" .. tostring(e) .. ")")
        end) end)
        log("EVTRACE hooked " .. tag .. " " .. tostring(ok))
    end
    hk(modeTabs(), "tabs")
    hk(FindFirstOf("WB_BossChallenge_Set_C"), "screen")
end

-- (lua226) debugflag "rightprobe": with "nohard", 30 s after the menu opens, call the tab bar's right-arrow button
-- handlers (what a mouse click on the > arrow does) and log the mode after each. Refresh alone re-sent the CURRENT
-- tab (mode stayed 0), so the tab bar keeps its own index that only its input / arrow handlers move.
function rlRightProbe()
    local now = os.clock()
    if not RL_RP then RL_RP = { next = now + 30, step = 0 }; return end
    if now < RL_RP.next or RL_RP.done then return end
    local t = modeTabs(); local bc = FindFirstOf("WB_BossChallenge_Set_C")
    if not (t and bc and valid(bc)) then return end
    if not RL_RP.list then
        RL_RP.list = {}
        for _, n in ipairs(funcsOf(t)) do if n:find("Button_Right") and (n:find("Pressed") or n:find("Released")) then RL_RP.list[#RL_RP.list + 1] = n end end
        table.sort(RL_RP.list, function(x, y) return x:find("Pressed") ~= nil and y:find("Pressed") == nil end)
        log("RIGHTPROBE handlers: " .. table.concat(RL_RP.list, ", "))
    end
    RL_RP.step = RL_RP.step + 1
    local before = try(function() return bc.SelectedDifficultyMode end)
    local tag
    if RL_RP.step <= #RL_RP.list then
        tag = RL_RP.list[RL_RP.step]
        local ok, err = pcall(function() t[tag](t) end)
        tag = tag:match("(On%w+)__") .. (ok and "" or (" ERR " .. tostring(err):sub(1, 60)))
    elseif RL_RP.step == #RL_RP.list + 1 then
        tag = "pressed+released"
        for _, n in ipairs(RL_RP.list) do pcall(function() t[n](t) end) end
    else RL_RP.done = true; log("RIGHTPROBE finished: mode " .. tostring(before)); return end
    ExecuteWithDelay(800, function() ExecuteInGameThread(function()
        local after = try(function() return bc.SelectedDifficultyMode end)
        log(string.format("RIGHTPROBE step %d %s: mode %s -> %s", RL_RP.step, tag, tostring(before), tostring(after)))
    end) end)
    RL_RP.next = now + 3
end

-- (lua228) debugflag "resulttrace": on the results screen, log its widget tree, hook every function of the results
-- widget and of any visible key-guide / button-guide widget, and hook GameplayStatics:OpenLevel - to see what starts
-- a Retry (the Retry button was hidden + disabled and its press handler never fired, yet Retry happened, 13:36:58).
function rlResultTrace(w)
    if RL_RT_DONE then return end
    RL_RT_DONE = true
    local lines = {}
    local function walk(x, d)
        if d > 7 or not valid(x) or #lines > 120 then return end
        local nm = try(function() return x:GetFName():ToString() end) or "?"
        local cl = try(function() return x:GetClass():GetFName():ToString() end) or "?"
        local v = try(function() return x:GetVisibility() end)
        lines[#lines + 1] = string.rep(".", d) .. nm .. "<" .. cl .. ">v" .. tostring(v)
        local root = try(function() return x.WidgetTree.RootWidget end)
        if root and valid(root) and d < 4 then walk(root, d + 1) end
        local n = (isPanel(x) and try(function() return x:GetChildrenCount() end) or nil)
        if n and n > 0 then for i = 0, n - 1 do local ch = try(function() return x:GetChildAt(i) end); if ch then walk(ch, d + 1) end end end
    end
    walk(w, 0)
    log("RTRACE tree: " .. table.concat(lines, " | "):sub(1, 3800))
    local hooked = {}
    local function hookAll(o, tag)
        local cp = try(function() return o:GetClass():GetFullName():gsub("^%S+%s+", "") end)
        if not cp or hooked[cp] then return end
        hooked[cp] = true
        local n = 0
        pcall(function() o:GetClass():ForEachFunction(function(f)
            local fn = f:GetFName():ToString()
            if fn:find("Tick") or fn:find("Paint") or fn:find("Sound") then return end
            if pcall(function() RegisterHook(cp .. ":" .. fn, function() log("RTRACE " .. tag .. " " .. fn) end) end) then n = n + 1 end
        end) end)
        log("RTRACE hooked " .. n .. " on " .. tag .. " " .. cp)
    end
    pcall(function()
        local cp = w:GetClass():GetFullName():gsub("^%S+%s+", "")
        RegisterHook(cp .. ":EventNotification", function(self, ev)
            log("RTRACE results EventNotification(" .. tostring(try(function() return ev:get():ToString() end)) .. ")")
        end)
    end)
    hookAll(w, "results")
    local guides = {}
    for _, x in ipairs(FindAllOf("UserWidget") or {}) do
        local cl = try(function() return x:GetClass():GetFName():ToString() end) or ""
        if (cl:find("Guide") or cl:find("KeyHelp") or cl:find("Key_") or cl:find("InputKey") or cl:find("Btn") or cl:find("Button"))
           and try(function() return x:IsVisible() end) == true then
            guides[#guides + 1] = cl
            if #guides <= 12 then hookAll(x, "guide:" .. cl) end
        end
    end
    log("RTRACE visible guide/button widgets: " .. table.concat(guides, ", "):sub(1, 1500))
    for _, fp in ipairs({ "/Script/Engine.GameplayStatics:OpenLevel", "/Script/Engine.GameplayStatics:OpenLevelBySoftObjectPtr" }) do
        local ok = pcall(function() RegisterHook(fp, function(ctx, lvl)
            local l = try(function() return lvl:get():ToString() end) or "?"
            log("RTRACE OpenLevel " .. l .. "  <" .. debug.traceback("", 2):gsub("\n", " / "):sub(1, 400) .. ">")
        end) end)
        log("RTRACE hook " .. fp .. " " .. tostring(ok))
    end
end

-- (lua232) debugflag "phaseprobe": on Hard every body's EventSpawnId is 0 (BATCHIDS 14:58 / 15:06), so the wave count
-- is guessed from spawn batches and runs ahead of the game near the end. Look for the game's own phase number: the
-- spawn-info struct's fields on a fresh body, and every actor whose class looks like a zone-event / phase / spawn
-- manager with its number properties.
function rlPhaseProbe(body, w)
    local out = {}
    pcall(function()
        body:GetClass():ForEachProperty(function(p)
            if p:GetFName():ToString() == "BroadcastSpawnInfo" then
                local st = p:GetStruct()
                st:ForEachProperty(function(sp)
                    local n = sp:GetFName():ToString()
                    local v = try(function() return body.BroadcastSpawnInfo[n] end)
                    if type(v) == "userdata" then v = try(function() return v:ToString() end) or "<ud>" end
                    out[#out + 1] = n .. "=" .. tostring(v)
                end)
            end
        end)
    end)
    log(string.format("PHASEPROBE wave %d %s spawn info: %s", w, className(body), table.concat(out, ", "):sub(1, 1200)))
    if RL_PP_SCANNED then return end
    RL_PP_SCANNED = true
    local seenCls, lines = {}, {}
    for _, a in ipairs(FindAllOf("Actor") or {}) do
        local cl = try(function() return a:GetClass():GetFName():ToString() end) or ""
        if not seenCls[cl] and (cl:find("Zone") or cl:find("Phase") or cl:find("Challenge") or cl:find("Spawn") or cl:find("Wave") or cl:find("GameMode") or cl:find("GameState")) then
            seenCls[cl] = true
            local props = {}
            local c2, depth = try(function() return a:GetClass() end), 0
            while c2 and depth < 4 do
                pcall(function() c2:ForEachProperty(function(pr)
                    local n = pr:GetFName():ToString(); local l = n:lower()
                    if l:find("phase") or l:find("wave") or l:find("step") or l:find("index") or l:find("count") or l:find("cur") or l:find("spawn") then
                        local v = try(function() return a[n] end)
                        if type(v) == "number" or type(v) == "boolean" then props[#props + 1] = n .. "=" .. tostring(v) end
                    end
                end) end)
                c2 = try(function() local sc = c2:GetSuperStruct(); if sc and sc:IsValid() then return sc end end); depth = depth + 1
            end
            lines[#lines + 1] = cl .. "{" .. table.concat(props, ","):sub(1, 300) .. "}"
        end
    end
    log("PHASEPROBE actors: " .. table.concat(lines, " | "):sub(1, 3500))
end

function rlTabTrace()
    local function hookAll(o, tag)
        if not (o and valid(o)) then return 0 end
        local cp = try(function() return o:GetClass():GetFullName():gsub("^%S+%s+", "") end)
        if not cp or ttHooked[cp] then return 0 end
        ttHooked[cp] = true
        local n = 0
        pcall(function() o:GetClass():ForEachFunction(function(f)
            local fn = f:GetFName():ToString()
            for _, k in ipairs(TT_SKIP) do if fn:find(k) then return end end
            local ok = pcall(function() RegisterHook(cp .. ":" .. fn, function()
                local now = os.clock()
                if (ttLast[tag .. fn] or -1) + 0.25 > now then return end
                ttLast[tag .. fn] = now
                log("TABTRACE " .. tag .. " " .. fn)
            end) end)
            if ok then n = n + 1 end
        end) end)
        log("TABTRACE hooked " .. n .. " functions on " .. tag .. " (" .. cp .. ")")
        return n
    end
    hookAll(FindFirstOf("WB_BossChallenge_Set_C"), "screen")
    local t = modeTabs()
    if t then
        hookAll(t, "tabs")
        local hb = findChild(t, "TabButton_HardMode"); hookAll(hb, "tabbtn")
        local sel = "?"
        for _, k in ipairs({ "StoryMode", "NormalMode", "HardMode" }) do
            local b = findChild(t, "TabButton_" .. k); if b and tabSelected(b) then sel = k end
        end
        local bc = FindFirstOf("WB_BossChallenge_Set_C")
        local m = bc and valid(bc) and try(function() return bc.SelectedDifficultyMode end)
        local st = sel .. " / SelectedDifficultyMode " .. tostring(m)
        if st ~= ttTab then ttTab = st; log("TABTRACE tab now: " .. st) end
    end
end

-- (lua195, playtest 10-17 18:32 / 18:43 "no gamepad controls for music or play/stop"): the voice helper reads the pad
-- (UE4SS key binds only see the keyboard) and writes "<n> LB|RB|Y" to Announcer\pad.txt. While our menu is on screen
-- it is read every 120 ms: LB / RB = previous / next track (as A / D), Y / Triangle = play / stop (as M).
RL_HELPER_WARN = "AUDIO HELPER NOT RUNNING  //  NO MUSIC OR VOICE  //  SEE README"
do
    local padSeq = nil
    local posN = 0
    local padPend, padPrevN, padPrevN0 = nil, nil, false   -- (lua293) L2 + R2 chord
    RL_PAD_CHORD_S = 0.30
    local function padTick()
        local shown = menu and menu.visible and menu.visible() and ann and ann.dir and not rlRunActive and not rlQuitting
        if shown and menu.setProgress then
            posN = posN + 1
            if posN % 8 == 0 and RL_FLAGS and RL_FLAGS.forcehard then safe("force hard tab", rlForceHardTab) end   -- (lua211) off: not working yet
            if posN % 2 == 0 and RL_FLAGS and RL_FLAGS.tabtrace then safe("tab trace", rlTabTrace) end   -- (lua216)
            if RL_FLAGS and RL_FLAGS.hardprobe then safe("hard probe", rlHardProbe) end                     -- (lua217)
            if posN % 4 == 0 or (not rlHardOk and (rlHardTries or 0) == 0) then safe("force hard", rlForceHard) end   -- (lua219) every ~0.5 s; (lua252) every tick until the first tap
            if posN % 8 == 0 and RL_FLAGS and RL_FLAGS.propdiff then safe("prop diff", rlPropDiff) end         -- (lua221)
            if posN % 8 == 0 and RL_FLAGS and RL_FLAGS.evtrace then safe("ev trace", rlEvTrace) end            -- (lua223)
            if RL_FLAGS and RL_FLAGS.rightprobe then safe("right probe", rlRightProbe) end                   -- (lua226)
            if posN % 2 == 0 then safe("music progress", function()
                -- (lua237, Vera P5) the helper (music, voice, Hard tab, results exit, pad) writes musicpos.txt ~4x a second
                -- while a track plays. Menu up with music asked for and the file unchanged for 12 s = the helper is not
                -- running (blocked or quarantined): say so on the menu once, instead of silently missing all of that
                if not RL_UE4SS_BUILDS[RL_UE4SS_SHA] and not rlUeWarned and menu.warn then   -- (lua330) unknown UE4SS: say so on the menu; (lua486) RL_UE4SS_BUILDS, SBO UE4SS too
                    rlUeWarned = true; menu.warn("UNKNOWN UE4SS BUILD  //  USE NEXUS MOD 2952 (SB UE4SS 1.3)  //  SEE README")
                end
                rlHelperSeen = rlHelperSeen or { at = os.clock() }
                local f = io.open(ann.dir() .. "\\musicpos.txt", "r")
                local l = ""
                if f then l = f:read("*l") or ""; f:close() end
                if l ~= rlHelperSeen.last then rlHelperSeen.last = l; if rlHelperSeen.n then rlHelperSeen.ok = true end; rlHelperSeen.n = (rlHelperSeen.n or 0) + 1 end
                -- (lua395, Schizo 11-01 03:21: banner up while the music played) the helper can start after the 12 s check
                -- (PowerShell + its pad code compile): once musicpos.txt moves, the warning goes away again
                if rlHelperSeen.ok and rlHelperSeen.warned and not rlHelperSeen.cleared and menu.warnText == RL_HELPER_WARN then
                    rlHelperSeen.cleared = true
                    log("HELPER: Announcer helper is up after all (musicpos.txt moving) - warning cleared")
                    menu.warn(nil)
                end
                if not rlHelperSeen.ok and not rlHelperSeen.warned and ann.track and os.clock() - rlHelperSeen.at > 12 then
                    rlHelperSeen.warned = true
                    log("HELPER: Announcer helper is not running (musicpos.txt unchanged for 12 s with the menu music on) - no music / voice / Hard auto-select / results auto-exit")
                    if menu.warn then menu.warn(RL_HELPER_WARN) end
                end
                if not f then return end
                local p, d = l:match("^%s*([%d%.]+)%s+([%d%.]+)")
                if p then menu.setProgress(tonumber(p), tonumber(d)) end
            end) end
        end
        -- (lua214, user 10-18 07:37 "shelve the gamepad buttons for 1.1"): pad music controls off in 0.1.1; the pad
        -- buttons also reach the game's screen under our menu (L1/R1 tabs, Square rewards). debugflag "pad" turns them on
        -- (lua292, user 10-25 02:47 "change the tracks for the SP menu jukebox using the gamepad"): on by default again. The
        -- helper (v6+) maps L2 / R2 -> "LB" / "RB" and Square (X on Xbox) -> "Y", away from the screen's L1/R1 tabs;
        -- debugflag "nopad" turns it off
        if shown and not (RL_FLAGS and RL_FLAGS.nopad) then
            safe("pad music", function()
                local f = io.open(ann.dir() .. "\\pad.txt", "r")
                if not f then if padSeq == nil then padSeq = "none" end; return end   -- (lua212) no press yet: the FIRST press counts
                local l = f:read("*l") or ""; f:close()
                local n, btn = l:match("^(%d+)%s+(%a+)")
                if not n then if padSeq == nil then padSeq = "none" end; return end
                if padSeq == nil then padSeq = n; padPrevN = n; padPrevN0 = true; return end   -- a press from before the menu opened
                if n == padSeq then return end
                padSeq = n
                if btn == "Y" and not (RL_FLAGS and RL_FLAGS.bchook) and rlMenuMode == "survival" then
                    -- (lua256) the game's info screen opens under our menu on Y / Triangle: close it (was the infoOpen hook)
                    for _, ms in ipairs({ 80, 450 }) do
                        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("close info", function()
                            local bcw = liveWidget and liveWidget("WB_BossChallenge_Set_C")
                            if bcw and bcw:IsValid() and menu.visible and menu.visible() then
                                if not pcall(function() bcw:EventNotification("infoClose") end) then pcall(function() bcw:EventNotification(FName("infoClose")) end) end
                            end
                        end) end) end)
                    end
                end
                -- (lua293, Schizo 02:57 "pressing square caused the Boss Rush menu to briefly appear"): Square belongs to the
                -- game's screen, so it does nothing here (the info close above still shuts that screen). Play / stop =
                -- L2 + R2 together: a step waits RL_PAD_CHORD_S for the other trigger; both inside it (or two presses
                -- read in one tick) = play / stop, else the step runs
                local jump = (tonumber(n) or 0) - (tonumber(padPrevN) or 0)
                padPrevN = n
                if (btn == "LB" or btn == "RB") and menu.musicStep then
                    local now = os.clock()
                    if (jump >= 2 and padPrevN0) or (padPend and padPend.btn ~= btn and now - padPend.t < RL_PAD_CHORD_S) then
                        padPend = nil
                        if menu.musicToggle then rlMenuPlay(menu.musicToggle()) end
                    else
                        if padPend then local d = padPend.btn == "LB" and -1 or 1; padPend = nil; local id = menu.musicStep(d); if id then rlMenuPlay(id) end end
                        padPend = { btn = btn, t = now }
                    end
                end
                padPrevN0 = true
            end)
            if padPend and os.clock() - padPend.t >= RL_PAD_CHORD_S then safe("pad step", function()
                local d = padPend.btn == "LB" and -1 or 1; padPend = nil
                local id = menu.musicStep(d); if id then rlMenuPlay(id) end
            end) end
        else padSeq = nil; padPend = nil; padPrevN, padPrevN0 = nil, false end
        if not rlQuitting then ExecuteWithDelay(shown and 120 or 500, function() ExecuteInGameThread(padTick) end) end
    end
    ExecuteWithDelay(5000, function() ExecuteInGameThread(padTick) end)
end

local ENTRY_SLOT, OLD_SLOT = "WB_Lobby_Menu_Btn_ShortCut", "WB_Lobby_Menu_Btn_TestMap"
local SLOT_BP = "/Game/Art/UI/Widget/Lobby/WB_Lobby_Menu_Slot.WB_Lobby_Menu_Slot_C"
local LOBBY_CLASS = "/Game/Art/UI/Widget/Lobby/WB_Lobby.WB_Lobby_C"
local lobbyHooked = false
local setupTitleEntry

-- (lua486) SBO mode: rlSboInstalled() is true while SBO is installed. RL_SBO.installed() reads files, so it is read once
-- per map load (rlLoadCount). The title setup (setupTitleEntry) reads it there with no log line. rlSboTitleOff() is the
-- same outside the unattended test loop, with one log line per map. The locals sit in a block: main.lua is at Lua's
-- limit of 200 locals.
do
    local load, on, logged
    function rlSboInstalled()
        if not RL_SBO then return false end
        if load ~= (rlLoadCount or 0) then load, on = rlLoadCount or 0, RL_SBO.installed() end
        return on
    end
    function rlSboTitleOff()
        if AUTOTEST or not rlSboInstalled() then return false end
        if logged ~= load then logged = load; log("SBO mode: title entry off (SBO installed)") end
        return true
    end
end
local lastOpen = -10
function openRoguelike(how)
    if rlSboTitleOff() then return end   -- (lua486) with SBO installed SP's title entry opens nothing, whichever slot has the focus
    rlCrumb("openRoguelike " .. tostring(how))
    if os.clock() - lastOpen < 2.0 then return end      -- one press, one open
    lastOpen = os.clock()
    -- (lua211, 0.1.1 safety net) KNOWN BUG: after a run the game can keep the old arena in memory, and loading it again
    -- crashes. Until that is fixed, a second run in the same game session is refused with a clear message.
    if rlArenaLeaked and not (RL_FLAGS and RL_FLAGS.nosafety and not AUTOLOOP) then   -- (lua307, laptop grind 06:45) the grind keeps the safety net
        log("SAFETY NET: Survival Protocol entry refused (old arena still in memory)")
        if ann and ann.splash then safe("restart notice", function()
            ann.splash("RESTART REQUIRED", "Known beta issue: please restart the game to play another Survival Protocol run", { 1.0, 0.35, 0.25 }, 6.0)
        end) end
        return
    end
    roguelikeRequested = true
    rlMenuMode = "survival"
    rlOpenSeq = (rlOpenSeq or 0) + 1                 -- (lua294) a pending "forget the mode" from the last close is void
    log("Roguelike entry pressed (" .. how .. ") -> opening Boss Challenge")
    if menu and menu.curtain then safe("menu curtain", function() menu.curtain(true, 8000) end) end   -- (v23.1) hide the BC screen's first frames; (lua261) held up to 8 s
    if menu and menu.topCurtain then safe("top curtain", function() menu.topCurtain(true, 600000) end) end   -- (lua118) stays while our menu is up
    local lobby = liveLobby()
    if lobby then
        if ann and ann.startHelper then safe("voice helper", ann.startHelper) end   -- (lua70) started on demand only
        ExecuteWithDelay(10, function()
            ExecuteInGameThread(function() safe("open boss challenge", function()
                -- (lua70) the title widget may have been rebuilt / freed in the meantime
                if valid(lobby) then lobby:BossChallengeButtonAcceptAction() else log("open boss challenge: title widget gone") end
            end) end)
        end)
        -- the first time per session the list can take a few seconds to build: retry until its entries exist
        local tries = 0
        local function setup()
            tries = tries + 1
            ExecuteInGameThread(function()
                safe("difficulty list", setupDifficultyList)
                if not bcHooked and tries < 8 then ExecuteWithDelay(1000, setup) end
            end)
        end
        -- (lua261, 10-19 20:56 hands-on crash + stress56 14/18): touching the Boss Challenge screen while the game is still
        -- building it / playing its intro is what crashes UE4SS 2952 (lua259 looked for it every 33 ms and crashed almost
        -- every launch). Our list setup now waits 3 s (was 1.5 s); the curtain hides the screen until our menu is up.
        ExecuteWithDelay(3000, setup)
    end
end

-- Mouse clicks never reach the slot's PressAccept (the button's click goes straight to a native delegate that our
-- unused slot has nothing bound to), and UE4SS key binds don't see mouse buttons.
-- (lua70) The BP hover hooks and the 20 ms press poller they started are gone (title crash). Mouse clicks are now
-- caught by watchEntryMouse() further down: title map only, hover read every 250 ms, press read every 33 ms only
-- while the cursor is on our entry, paused while the menu is being re-applied. Set TITLE_MOUSE_WATCH = false to
-- turn mouse support off entirely (keyboard / pad still work through PressAccept).
rlEntryButton = nil       -- cached by setupTitleEntry, dropped before every map load
local TITLE_MOUSE_WATCH = true

-- (lua70) the game rebuilds the menu now and then (e.g. when you come back from a run) and fires several refresh
-- events in a row: re-apply our entry once, 200 ms after the first event of a burst, never across a map load
local reapplyPending = false
local function reapply()
    if reapplyPending then return end
    reapplyPending = true
    local loads = rlLoadCount or 0
    ExecuteWithDelay(200, function()
        ExecuteInGameThread(function()
            reapplyPending = false
            if (rlLoadCount or 0) ~= loads then return end
            safe("title entry", setupTitleEntry)
        end)
    end)
end

local function hookLobby()
    if lobbyHooked then return true end
    if not valid(StaticFindObject(SLOT_BP)) or not valid(StaticFindObject(LOBBY_CLASS)) then return false end
    -- (lua70) every hook through hookOnce: a partial failure can no longer register the others a second time.
    -- RefreshMenuItem (WB_Lobby_Menu_Set) and the two slot hover hooks are no longer registered.
    -- The C++ menu navigation tells the focused button "PressAccept". Our entry is the unused ShortCut
    -- slot (no game action bound to it), so we supply the action: open Boss Challenge.
    -- (lua248, user 10-19: "try polling first") the slot EventNotification hook is OFF by default: it fires on every
    -- title-menu event and UE4SS 2952's hook frame copy crashes at random on such hooks (VCRUNTIME140 memcpy from
    -- UE4SS.dll+0x279ed3). Keyboard / pad / mouse on our entry are now caught by watchEntryMouse (polling).
    -- debugflag "slothook" brings the old hook back.
    local ok1, e1 = true, nil
    -- (lua268, release active test 10-20 03:28 "considerable delay before the X button works on the title screen"): the
    -- polled pad read (IsInputKeyDown) misses taps while the title menu owns the input. On Nexus #148 (the only
    -- supported UE4SS, the Build 6 family where this hook ran through 0.1.1) the hook is ON again; the poll stays as a
    -- fallback (openRoguelike ignores a second trigger within 2 s). Off on 2952, or with debugflag "noslothook".
    local wantSlotHook = (RL_FLAGS and RL_FLAGS.slothook) or not (RL_FLAGS and RL_FLAGS.noslothook)   -- (lua382) 1.3 too: pad X needs it
    if wantSlotHook then
        ok1, e1 = hookOnce(SLOT_BP .. ":EventNotification", function(self, inEvent)
            local ev = try(function() return inEvent:get():ToString() end)
            if ev ~= "PressAccept" then return end
            local slot = self:get()
            if slot:GetFName():ToString() ~= ENTRY_SLOT then return end
            openRoguelike("keyboard/pad")
        end)
    end
    -- (lua97) the WB_Lobby RefreshMenuInternal / EventNotification POST hooks are gone: UE4SS 3.0.1 copies the BP
    -- frame for post callbacks and that memcpy read past the end of the frame (title-screen crashes 17:32 / 17:37,
    -- EXCEPTION_ACCESS_VIOLATION inside UE4SS on the GameThread). The menu re-apply is now driven by titlePoll().
    -- (lua114) the Boss Challenge screen poll scanned for the screen every 1.5 s on the title (title-menu lag): the
    -- game's own entry calls this function, so the poll only looks for a few seconds after it
    -- (lua247) BossChallengeButtonAcceptAction is NOT hooked any more: the mod calls that function itself to open Boss
    -- Challenge, and calling a hooked BP function crashed UE4SS 2952 in its hook frame copy (VCRUNTIME140 memcpy from
    -- UE4SS.dll+0x279ed3) right at "open boss challenge" (2 of 15 launches, stress43). The lobby poll finds the game's
    -- own Boss Challenge screen by itself now (a light look every 4.5 s on the title map).
    local ok = ok1
    log("lobby hooks: " .. (ok and "ok" or tostring(e1)))
    lobbyHooked = ok
    return ok
end

-- after a boss challenge run the game drops you straight back on the boss challenge list (not the title menu);
-- label it there too. Only once per screen instance, so we never yank the player's cursor around.
local function checkReturnedList()
    if rlCheckBusy then return end
    -- (lua115) the Survival Protocol entry was just pressed: that path sets up OUR menu. lua114 let this timer run
    -- first (9 s after the title appeared) and it set the list up as the plain Boss Challenge (our rows removed).
    if os.clock() - lastOpen < 10 then return end
    local bc = liveWidget("WB_BossChallenge_Set_C")
    if not bc or try(function() return bc:IsInViewport() end) ~= true then return end
    if rlBcSetupAddr == bc:GetAddress() then return end
    log("boss challenge list is open after a map load -> labelling difficulties")
    local back = rlBackFromRun and os.clock() - rlBackFromRun < 90
    if back and menu and not (RL_FLAGS and RL_FLAGS.bchook) then          -- (lua256) was the FadeIn screen-event hook
        if menu.curtain then safe("menu curtain", function() menu.curtain(true, 6000) end) end
        if menu.topCurtain then safe("top curtain", function() menu.topCurtain(true, 600000) end) end
    end
    if back and not rlDifficulty then rlDifficulty = rlLastPicked end
    rlMenuMode = (rlDifficulty or back) and "survival" or "boss"
    setupDifficultyList(rlDifficulty == nil)   -- re-focus the difficulty only if we came back from a roguelike run
end

setupTitleEntry = function()
    local lobby = liveLobby(); if not lobby then return false end
    local set = try(function() local s = lobby.WB_Lobby_Menu_Set; if valid(s) then return s end end)
    if not set then return false end
    -- (lua173 perf, playtest 10-17: 204 title-screen stutters of 75-130 ms each) the widget-tree walks are cached per
    -- menu set; only a rebuilt menu (new set object, or a cached child gone) walks the tree again
    local TC = rlWCache.title
    if not (TC and TC.set == set and valid(TC.slot) and (not TC.old or valid(TC.old))) then
        TC = { set = set, slot = findChild(set, ENTRY_SLOT), old = findChild(set, OLD_SLOT), tb = {} }
        if TC.slot then for _, tb in ipairs({ "TextBlock_Menu", "TextBlock_Menu_ar" }) do TC.tb[#TC.tb + 1] = findChild(TC.slot, tb) end end
        rlWCache.title = TC
    end
    local slot = TC.slot
    if not slot then rlWCache.title = nil; log("title entry: " .. ENTRY_SLOT .. " not found"); return false end
    hookLobby()
    -- (lua70) idempotent: only write what differs. Re-writing visibility / text on every refresh made the menu
    -- refresh again (and our hooks re-apply again) while the game was rebuilding it.
    local changed = false
    local old = TC.old
    if old and try(function() return old:GetVisibility() end) ~= 1 then old:SetVisibility(1); changed = true end   -- keep the dev Test Map button hidden
    -- (lua486) with SBO installed SP's title entry stays hidden (1) with no button to press: runs start from SBO's
    -- cabinet or Online menu. The rest of the title setup (the Boss Challenge list filter) still runs.
    local sboOn = rlSboInstalled()   -- (lua486) read once per map load, shared with rlSboTitleOff
    if try(function() return slot:GetVisibility() end) ~= (sboOn and 1 or 4) then slot:SetVisibility(sboOn and 1 or 4); changed = true end
    rlEntryButton = not sboOn and (try(function() local b = slot.Button_Action; if valid(b) then return b end end) or slot) or nil
    for _, t in ipairs(TC.tb) do
        if t and valid(t) and try(function() return t:GetText():ToString() end) ~= MODE_NAME then
            safe("set text", function() t:SetText(FText(MODE_NAME)) end); changed = true
        end
    end
    if changed then log("title entry: '" .. MODE_NAME .. "' " .. (sboOn and "hidden (SBO installed)" or "shown")); rlTitleChangedAt = os.clock() end   -- (lua486) hidden with SBO
    if rlTitleReadyLoad ~= (rlLoadCount or 0) then rlTitleReadyLoad = rlLoadCount or 0; log("title entry ready (no more title scans on this map)")
        if not rlAiProbed7 and not (RL_FLAGS and RL_FLAGS.noprobe7) then rlAiProbed7 = true; ExecuteWithDelay(3000, function() ExecuteInGameThread(function() if RL_FLAGS and RL_FLAGS.diag then pcall(rlAiProbe7) end end) end) end
    end
    if menu and menu.curtainPrep and not rlCurtainPrepped then rlCurtainPrepped = true; safe("curtain prep", menu.curtainPrep) end
    return true
end

rlCheckReturnedList = checkReturnedList
-- wait for the title screen without polling the game: retry a cheap lookup every 2 s until it exists,
-- then re-apply a few more times (the game rebuilds its menu shortly after showing it)
local titleTries, titleGen = 0, 0
RL_TITLE_SHOWN_AT = 0
-- (lua70) mouse support for our title entry without BP hover hooks: one loop per title-map visit (stops when the
-- map changes), reads only our cached button, sleeps while the menu is being re-applied or Boss Challenge is open
local function watchEntryMouse(gen)
    if not TITLE_MOUSE_WATCH then return end
    -- (lua248) one poll for every way into our title entry (no hooks):
    --  * mouse: hovered, pressed, then released while still hovered (as before)
    --  * pad / keyboard: our entry has the focus (any of the focus signals below) and either its button reports a
    --    press, or ENTER / SPACE was pressed (key bind sets rlTitleKeyAt)
    -- Each focus signal is logged once when it first turns true, so a hands-on test shows which one the game uses.
    local wasPressed, wasFocus = false, false
    rlTitleSig = rlTitleSig or {}
    local function tick()
        if gen ~= titleGen then return end
        ExecuteInGameThread(function()
            if gen ~= titleGen then return end
            local b, hovered, pressed, focus = rlEntryButton, false, false, false
            local slot = rlWCache and rlWCache.title and rlWCache.title.slot
            if b and not reapplyPending and not rlBcSetupAddr and not rlPopupOpen and valid(b) then
                pcall(function()
                    hovered = b:IsHovered() == true
                    pressed = b:IsPressed() == true
                end)
                local sig = {
                    btnKbd = try(function() return b:HasKeyboardFocus() end) == true,
                    btnUser = try(function() return b:HasAnyUserFocus() end) == true,
                    slotUser = slot and valid(slot) and try(function() return slot:HasAnyUserFocus() end) == true or false,
                    slotDesc = slot and valid(slot) and try(function() return slot:HasFocusedDescendants() end) == true or false,
                }
                for k, v in pairs(sig) do
                    if v then focus = true; if not rlTitleSig[k] then rlTitleSig[k] = true; log("title entry: focus signal '" .. k .. "' seen") end end
                end
            end
            if pressed and not wasPressed then log(string.format("title entry: button pressed (hovered %s, focus %s)", tostring(hovered), tostring(focus))) end
            if wasPressed and not pressed and (hovered or focus) then openRoguelike(hovered and "mouse" or "pad (button press)") end
            if focus and rlTitleKeyAt and os.clock() - rlTitleKeyAt < 0.5 then rlTitleKeyAt = nil; openRoguelike("keyboard (focus)") end
            -- (lua256, Fable diagnosis) pad A / Cross: UE4SS key binds and IsPressed never see the pad, so ask the player
            -- controller (a plain query, no hook). Fires on the press edge, only while our entry has the focus.
            if focus and not (RL_FLAGS and RL_FLAGS.nopadpoll) then
                local down = false
                pcall(function()
                    local pc = rlGetPC()
                    if pc and pc:IsValid() then
                        RL_PAD_A_KEY = RL_PAD_A_KEY or { KeyName = FName("Gamepad_FaceButton_Bottom") }
                        down = pc:IsInputKeyDown(RL_PAD_A_KEY) == true
                    end
                end)
                if down and not rlPadAWas then
                    if not rlPadPollLogged then rlPadPollLogged = true; log("title entry: pad A / Cross seen (IsInputKeyDown)") end
                    openRoguelike("pad A / Cross (polled)")
                end
                rlPadAWas = down
            else rlPadAWas = false end
            if focus ~= wasFocus then wasFocus = focus end
            rlTitleFocus = focus
            wasPressed = pressed
            ExecuteWithDelay((hovered or focus) and 33 or 400, tick)   -- (lua237) idle 400 ms
        end)
    end
    ExecuteWithDelay(250, tick)
end
-- (lua248) ENTER / SPACE on the title: remembered for the entry poll above (it only acts while our entry has focus)
pcall(function()
    local function titleKey() if not rlBcSetupAddr and not (menu and menu.visible and menu.visible()) then rlTitleKeyAt = os.clock() end end
    RegisterKeyBind(Key.RETURN, titleKey); RegisterKeyBind(Key.SPACE, titleKey)
end)
local function waitForTitle(gen)
    if gen ~= titleGen then return end                     -- superseded by a newer map load
    titleTries = titleTries + 1
    ExecuteInGameThread(function()
        local done = false
        safe("title wait", function()
            if rlGcHoldUntil and os.clock() < rlGcHoldUntil then return end   -- (lua371) right after the post-run GC: next try
            if liveLobby() then done = setupTitleEntry() end
        end)
        if done then
            RL_TITLE_SHOWN_AT = os.clock()
            -- (v21) watch for the boss challenge screen opening (mouse clicks on the game's own entry call no
            -- function we can hook): one cheap lookup every 1.5 s, only on the title map
            local function lobbyPoll()
                if gen ~= titleGen then return end
                -- (lua237) outside the 8 s after a Boss Challenge / Survival Protocol press: no game-thread work at all
                rlLobbyPollN = (rlLobbyPollN or 0) + 1
                if os.clock() - lastOpen < 3.0 then ExecuteWithDelay(500, lobbyPoll); return end   -- (lua261) hands off the screen for 3 s after our open
                if rlBcSetupAddr or (os.clock() - lastOpen > 8 and rlLobbyPollN % 3 ~= 0) then
                    ExecuteWithDelay(1500, lobbyPoll); return
                end
                ExecuteInGameThread(function()
                    if gen ~= titleGen then return end
                    safe("lobby poll", function()
                        if rlBcSetupAddr then return end                       -- already set up
                        -- (lua247) no press hook any more: outside our own open, a light look for the game's Boss Challenge screen
                        local bc = liveWidget("WB_BossChallenge_Set_C")
                        if not bc or try(function() return bc:IsInViewport() end) ~= true then return end
                        local ours = os.clock() - lastOpen < 6 or rlDifficulty ~= nil or (rlBackFromRun and os.clock() - rlBackFromRun < 90)
                        rlMenuMode = ours and "survival" or "boss"
                        log("boss challenge screen open -> " .. rlMenuMode .. " menu")
                        setupDifficultyList(not (ours and os.clock() - lastOpen < 6) and rlDifficulty == nil)
                    end)
                    ExecuteWithDelay(1500, lobbyPoll)
                end)
            end
            ExecuteWithDelay(500, lobbyPoll)
            watchEntryMouse(gen)                    -- (lua70) replaces the hover hooks + 20 ms poller
            -- (lua97) replaces the lobby refresh hooks: idempotent re-apply once a second, title map only
            local function titlePoll()
                if gen ~= titleGen then return end
                ExecuteInGameThread(function()
                    if gen ~= titleGen then return end
                    if not rlBcSetupAddr and not rlPopupOpen then reapply() end
                    -- (lua237) once a second for 15 s after the title appears or the entry last changed, then every 5 s
                    local calm = os.clock() - math.max(RL_TITLE_SHOWN_AT, rlTitleChangedAt or 0) > 15
                    ExecuteWithDelay(calm and 5000 or 1000, titlePoll)
                end)
            end
            ExecuteWithDelay(1000, titlePoll)
            for _, ms in ipairs({ 1500, 4000, 9000 }) do
                ExecuteWithDelay(ms, function()
                    if gen == titleGen then ExecuteInGameThread(function()
                        reapply()                   -- (lua70) debounced, shared with the refresh hooks
                        safe("returned list", checkReturnedList)
                    end) end
                end)
            end
        elseif titleTries < 45 then
            ExecuteWithDelay(2000, function() waitForTitle(gen) end)
        elseif titleTries < 165 then
            -- (lua251) the first launch after a crash recompiles shaders for minutes before the title shows: the
            -- 90 s wait gave up and Survival Protocol never appeared. Keep looking every 5 s for 10 more minutes.
            if titleTries == 45 then log("title not up after 90 s (shader compile?) - still waiting, every 5 s") end
            ExecuteWithDelay(5000, function() waitForTitle(gen) end)
        else
            log("title wait gave up after ~11 min - Ctrl+F2 tries again")
        end
    end)
end
function rlCancelTitleWait() titleGen = titleGen + 1 end
startTitleWait = function()
    titleGen = titleGen + 1; titleTries = 0
    local gen = titleGen
    -- (lua147) the game crashed twice ~2 s after reaching the title, right as the first title scan ran (game start
    -- after a hard close): the first scan now waits 6 s for the title screen to settle
    ExecuteWithDelay(6000, function() waitForTitle(gen) end)
end
startTitleWait()

bind(Key.F2, "Title entry", function() if rlRunActive then return end; log("Ctrl+F2: title entry wait restarted"); startTitleWait() end)   -- (lua251) full setup, not just the entry
bind(Key.F4, "Start boss now", function()             -- fallback if a boss wave doesn't start by itself
    if not rlRunActive then return end          -- (lua70) cheat key: only inside a run
    local slot = (wave >= BOSSES[2].wave - 1) and 2 or 1
    rlBossStarted[slot] = nil
    rlStartBossPhase(slot, "Ctrl+F4")
end)
-- dev test without keys: drop Announcer\test_splash.txt and restart mods -> plays a demo sequence once
if ann and ann.dir then
    local tf = ann.dir() .. "\\test_splash.txt"
    local f = io.open(tf, "r")
    if f then
        f:close(); os.remove(tf)
        log("announcer: demo sequence")
        local steps = {
            { 2000, function() ann.say("@intro"); ann.splash("GET READY TO FIGHT!", "Don't Blink", { 1.0, 0.78, 0.15 }, 2.5) end },
            { 5500, function() ann.say("wave_07"); ann.splash("WAVE 7", "Up to RED", TIERS[3].color, 2.2); ann.counter("WAVE 7 / 30", TIERS[3].color) end },
            { 9000, function() ann.say("final_boss"); ann.splash("FINAL BOSS", "GOLD BOSS", TIERS[5].color, 2.2); ann.counter("WAVE 30 / 30", TIERS[5].color) end },
            { 14000, function() ann.hide() end },
        }
        for _, st in ipairs(steps) do
            ExecuteWithDelay(st[1], function() ExecuteInGameThread(function() safe("demo", st[2]) end) end)
        end
    end
end
bind(Key.F6, "Announcer test", function()
    if not rlRunActive then return end          -- (lua70) test key: only inside a run
    if not ann then log("announcer not loaded"); return end
    ann.say("wave_07")
    ann.splash("WAVE 7", "Up to RED", TIERS[3].color, 2.2)
    ann.counter("WAVE 7 / 30", TIERS[3].color)
end)


bind(Key.F1, "Viewport dump", function()
    -- which UI screens are on screen right now? (on demand only; never during a map load)
    local n = 0
    for _, w in ipairs(FindAllOf("UserWidget") or {}) do
        local cnm = valid(w) and className(w) or ""
        if valid(w) and (try(function() return w:IsInViewport() end) == true or cnm:find("Test") or cnm:find("Debug") or cnm:find("Dev")) then
            n = n + 1
            local fns = {}
            try(function() w:GetClass():ForEachFunction(function(f) fns[#fns + 1] = f:GetFName():ToString() end) end)
            log(string.format("VIEWPORT %s | %s | funcs: %s", className(w), w:GetFullName(), table.concat(fns, ", "):sub(1, 1500)))
        end
    end
    log("viewport widgets: " .. n)
end)


bind(Key.F7, "BC status", function()
    local bc = liveWidget("WB_BossChallenge_Set_C")
    if not bc then log("BC status: no screen"); return end
    local list = findChild(bc, "SBListViewWidget_108")
    local sel = try(function() return list:BP_GetSelectedItem() end)
    log("BC status: selected index " .. tostring(sel and try(function() return list:GetIndexForItem(sel) end)))
    for _, t in ipairs(FindAllOf("WB_BossChallenge_Tab_C") or {}) do
        if valid(t) and t:GetFullName():find("GameEngine") then
            local fa = try(function() return t:HasFocusActive() end)
            local fs = try(function() return t:IsFocusSBUserWidget() end)
            local hk = try(function() return t:HasKeyboardFocus() end)
            local hu = try(function() return t:HasAnyUserFocus() end)
            local d = difficultyOfEntry(t)
            local btn = try(function() return t:FoundFirstFocusWidget() end)
            local bf = btn and try(function() return btn:HasKeyboardFocus() end)
            log(string.format("  entry %s d=%s focusActive=%s isFocusSB=%s kb=%s user=%s btnKb=%s",
                t:GetFName():ToString(), tostring(d), tostring(fa), tostring(fs), tostring(hk), tostring(hu), tostring(bf)))
        end
    end
end)

bind(Key.F3, "Lobby dump", function()
    local lobby = liveLobby()
    if not lobby then log("no live WB_Lobby_C"); return end
    local set = lobby.WB_Lobby_Menu_Set
    if not valid(set) then log("live lobby has no WB_Lobby_Menu_Set"); return end
    log("live lobby: " .. lobby:GetFullName())
    local out = {}
    walkTree(set, 0, out)
    log(string.format("MenuSet tree: %d widgets", #out))
    for _, l in ipairs(out) do log("  " .. l) end
end)

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- (lua167) WAVE WATCHDOG for players (user 10-17 08:03: the run stopped after wave 3 - every enemy dead, the next wave
-- never came). The auto-test has had its own stall recovery since lua148; players had nothing. If a regular wave has
-- had nothing alive in it (summoned floor tentacles don't count) for 25 s, start the next phase ourselves, up to 3x.
-- Boss waves and the waves right before them are left to the boss logic / boss watchdog.
-------------------------------------------------------------------------------
RL_WAVE_STALL_S = 40      -- (lua280 B1-e) players: was 25; one kick only, after the blocker census below (every test-3/4 kick re-sent a wave)
RL_SUBBATCH_S = 12        -- (lua280 B1-c) a batch of only re-used bodies within this of the last count is the rest of that wave (shortest real gap seen: 15 s)
RL_SKIP_S = 30            -- (lua280 B1-e) empty arena at counter 8 / 18 before WAVE SKIP (2x the shortest real wave spacing)
RL_GATE_STILL_S = 10      -- (lua324, Schizo 16:10 'It should take 10 seconds MAX to trigger the boss wave': was 40 / 60) (lua313) a body that stood still this long no longer holds the boss gate (and is retired)
-- (lua324) a counted body that has been more than 15 m from Eve for 10 s is not fighting her: it no longer holds the boss
rlGateFarSince = rlGateFarSince or {}
function rlGateFar(c)
    local a = try(function() return c:GetAddress() end)
    local p = getPawn and getPawn(); local e = p and try(function() return p:K2_GetActorLocation() end)
    local l = try(function() return c:K2_GetActorLocation() end)
    if not (a and e and l) then return false end
    if dist3d(e, l) <= 15 then rlGateFarSince[a] = nil; return false end
    rlGateFarSince[a] = rlGateFarSince[a] or os.clock()
    return os.clock() - rlGateFarSince[a] >= 10
end
RL_GATE_CAP_S = 120       -- (lua323, Schizo 16:10 'took way too long') players: no counted body holds the boss longer than this after the wave was counted
RL_STILL_WAKE_S, RL_STILL_BRING_S, RL_STILL_FAR_M = 8, 12, 12   -- (lua388) was 20, 30
RL_STRAY_M, RL_STRAY_EVERY_S, RL_STRAY_MAX = 20, 8, 5          -- (lua388) STRAY WATCH
RL_AIR_CM, RL_AIR_MAX = 350, 3                                  -- (lua388) AIR WATCH   -- (lua313) STILL WATCH timings / distance
RL_GATE_LIMBO_S = 5       -- (lua324: was 8) (lua315, Schizo 17:37 'long wait between 9 and 10, needs to be way shorter': was 30; Matrix 11 wave 9 = three IS 1 bodies, 30 s each) (lua280 B3-a) a limbo body holds the boss gate at most this long after the counted bodies went down
RL_GAP_BRING_S = 6       -- (lua316, laptop grind 18:45) players: a never-engaged unaware body is brought this long after the wave went down
RL_GAP_LOG_S = 20        -- (lua316, laptop grind 18:45) WAVEGAP line for gaps at least this long
RL_GAP_TAGS = { "LIMBO SWEEP", "LIMBO BRING", "STALL wave", "STALL recovery: wave", "STALL kick", "STALL resync", "WAVE SKIP", "WAVE WATCHDOG", "BOSS GATE", "WAVE SYNC", "STILL WATCH", "AUTOTEST GIVE-UP", "held batch", "batch:" }
rlGapEv = {}
function rlGapTap(s0)
    for _, tg in ipairs(RL_GAP_TAGS) do
        if s0:sub(1, #tg) == tg then rlGapEv[tg] = (rlGapEv[tg] or 0) + 1; return end
    end
end
-- (lua316c, laptop grind 19:50) FAST KICK (autotest only). Under the autotest some phases never advance by themselves (its kills don't satisfy them:
-- stress74 D1 waves 3/4/6/8/13/15 every run; the game's own phase timer sends the others 4-18 s after the count). Learned per
-- difficulty + wave: a kick that brought the next wave within 12 s marks the phase "kill" (kept in kill_phases.txt across launches),
-- a wave that came without any kick marks it "timer" (never fast-kicked).
rlKillPhase, rlTimerPhase = rlKillPhase or {}, rlTimerPhase or {}
function rlPhaseKey(w) return tostring(rlDifficulty or 0) .. ":" .. tostring(w) end
function rlLoadKillPhases()
    if rlKillPhasesLoaded or not RL_MOD_DIR then return end
    rlKillPhasesLoaded = true
    local f = io.open(RL_MOD_DIR .. "\\kill_phases.txt", "r"); if not f then return end
    local n = 0
    for ln in f:lines() do local k = ln:match("^(%d+:%d+)"); if k then rlKillPhase[k] = true; n = n + 1 end end
    f:close(); log(string.format("FAST KICK: %d learned phases loaded (kill_phases.txt)", n))
end
function rlNoteKick(w, via) rlKickWave, rlKickAt, rlKickVia = w, os.clock(), via end
function rlLearnPhase(prevW)     -- called when wave prevW + 1 is counted
    if not AUTOTEST or not rlDifficulty or not prevW or prevW < 1 then return "?" end
    local k = rlPhaseKey(prevW)
    if rlKickWave == prevW and rlKickAt and os.clock() - rlKickAt < 12 then
        if not rlKillPhase[k] and not rlTimerPhase[k] then
            rlKillPhase[k] = true
            pcall(function() local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\kill_phases.txt", "a"); if f then f:write(k .. "\n"); f:close() end end)
            log("FAST KICK: phase after wave " .. prevW .. " (difficulty " .. tostring(rlDifficulty) .. ") learned: it needs a kick under the autotest")
        end
        return rlKickVia or "kick"
    end
    if rlKickWave ~= prevW then rlTimerPhase[k] = true; if rlKillPhase[k] then rlKillPhase[k] = nil; log("FAST KICK: phase after wave " .. prevW .. " came by itself -> unlearned") end end
    return "natural"
end
-- (lua317, laptop grind 3 06:50) MERGE PHASES: per difficulty + wave, how often the fast kick ended in a FAST RESYNC (merge_phases.txt, one "d:w" line per resync)
rlMergeCount = rlMergeCount or {}
function rlLoadMergePhases()
    if rlMergePhasesLoaded or not RL_MOD_DIR then return end
    rlMergePhasesLoaded = true
    local f = io.open(RL_MOD_DIR .. "\\merge_phases.txt", "r"); if not f then return end
    for ln in f:lines() do local k = ln:match("^(%d+:%d+)"); if k then rlMergeCount[k] = (rlMergeCount[k] or 0) + 1 end end
    f:close()
end
function rlNoteMerge(w)
    local k = rlPhaseKey(w); rlMergeCount[k] = (rlMergeCount[k] or 0) + 1
    pcall(function() local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\merge_phases.txt", "a"); if f then f:write(k .. "\n"); f:close() end end)
end
-- the resync itself (counter w -> w+1, phase w+1 kicked, its arrivals counted as a new wave); shared by FAST RESYNC and the direct merge resync
function rlFastResync(w, why)
    if RL_NATIVE_PHASES and not rlATOld() then return false end
    if wave ~= w or not rlRunActive or rlRunOver or rlVictory then return false end
    do
        local la, ia = rlNotIdle(rlAliveWaveBodies())
        local lb, ib = rlNotIdle(rlLiveMobsInArena())
        if #la > 0 or #lb > 0 then log(string.format("FAST RESYNC for wave %d SKIPPED: live enemies in the arena (%s)", w, rlNamesOf(#la > 0 and la or lb))); return false end
        if ia + ib > 0 then   -- (lua363) idle / unaware bodies don't hold the wave: they are removed with the resync
            local rn = {}
            for _, L in ipairs({ rlAliveWaveBodies(), rlLiveMobsInArena() }) do
                for _, c in ipairs(L) do if valid(c) and rlHid(c) ~= true and not (bossDef and bossDef(c)) then rn[#rn + 1] = className(c); pcall(rlRemoveAlive, c, "resync") end end
            end
            log(string.format("FAST RESYNC for wave %d: %d idle bodies removed first (%s)", w, #rn, table.concat(rn, ", ")))
        end
    end
    local nw = w + 1
    if nw >= WAVES_TO_WIN then return false end
    for _, B in ipairs(BOSSES) do if nw == B.wave then log(string.format("FAST RESYNC for wave %d SKIPPED: wave %d is a boss wave", w, nw)); return false end end
    if rlForceLiveRefresh then rlForceLiveRefresh() end
    if not rlSkipToWave(nw, why) then return false end
    local bossish = false
    for _, B in ipairs(BOSSES) do if nw == B.wave - 1 then bossish = true end end
    if bossish then log(string.format("FAST RESYNC: counter %d -> %d (boss gate takes over)", w, nw)); return true end
    local ph2 = rlPh(string.format("RL_Phase_%03d", nw))
    local ok2 = rlRunZoneEvent(rlPhaseType or 22, ph2)
    rlNoteKick(nw, "fast resync")
    rlWaveCountedAt = os.clock() - (RL_SUBBATCH_S or 12) - 1      -- (lua316b) its arrivals are a new wave
    log(string.format("FAST RESYNC: counter %d -> %d, next phase %s started (%s)", w, nw, ph2, tostring(ok2)))
    for _, ms in ipairs({ 2000, 4000, 6000 }) do
        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() if wave == nw and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end end) end)
    end
    return true
end
fkEmptyW, fkEmptyAt = -1, nil
-- (lua334) a boss wave's next wave comes from the boss phase's own chain
function rlIsBossWave(w) for _, B in ipairs(BOSSES) do if w == B.wave then return true end end return false end
function rlFastKick()
    if RL_NATIVE_PHASES and not rlATOld() then return end
    ExecuteInGameThread(function() safe("fast kick", function()
        -- (lua329, active test 10-26 17:18 Omega "hanging after wave 2": players only had the 40 s stall kick) players get the fast kick too
        if not (rlRunActive and not rlRunOver and rlDifficulty and not rlVictory) then fkEmptyW = -1; return end
        if rlLoopsHold and rlLoopsHold() then return end
        if (rlWaveLoad or -1) ~= (rlLoadCount or 0) or (rlLoadTrace and os.clock() - rlLoadTrace < 30) then return end
        rlLoadKillPhases(); rlLoadMergePhases()
        local w = wave
        if w < 1 or w >= WAVES_TO_WIN then return end
        local recentKick = rlKickWave == w and os.clock() - (rlKickAt or 0) < (RL_REKICK_S or 8)   -- (lua379) was 30 s   -- (lua338) re-kick after 30 s; (lua377) checked after the leftover clear
        for _, B in ipairs(BOSSES) do if w == B.wave - 1 then return end end      -- the boss gate owns the wave before a boss
        if fkEmptyW ~= w then fkEmptyW, fkEmptyAt = w, nil end
        local fkAlive, fkIdle1 = rlNotIdle(rlAliveWaveBodies())
        local fkLive, fkIdle2 = rlNotIdle(rlLiveMobsInArena())
        -- (lua367) the wave is down but bodies from outside it still stand around: they never hold the next wave for long
        if #fkAlive == 0 and #fkLive > 0 and not (RL_FLAGS and RL_FLAGS.noleftover) then
            local others = {}
            for _, c in ipairs(fkLive) do
                local ca = try(function() return c:GetAddress() end)
                if ca and not (rlWaveSet and rlWaveSet[ca]) and not (bossBodies and bossBodies[ca]) and c ~= rlBossActor then others[#others + 1] = c end
            end
            if #others == #fkLive then
                if rlLeftW ~= w then rlLeftW, rlLeftAt = w, os.clock() end
                if os.clock() - rlLeftAt >= (RL_LEFTOVER_S or 0.5) then
                    local nm, fxn = {}, 0
                    for _, c in ipairs(others) do
                        nm[#nm + 1] = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")
                        if fxn < 4 and hz and hz.warpFx then local l = try(function() return c:K2_GetActorLocation() end); if l and select(2, pcall(hz.warpFx, l)) == true then fxn = fxn + 1 end end
                        pcall(rlRemoveAlive, c, "leftover")
                    end
                    log(string.format("LEFTOVER CLEAR wave %d: wave down, %d enemies from outside it still up 3 s later -> removed (%s)", w, #others, table.concat(nm, ", ")))
                    rlLeftW = nil   -- (lua377) may clear again later in this wave
                    fkLive = {}
                end
            else rlLeftW = nil end
        else
            if rlLeftW == w and #fkAlive > 0 then rlLeftW = nil end
        end
        if recentKick then return end
        -- (lua381) EARLY KICK: one body left (of the wave), wave 12 s+ old -> treat the arena as empty so the next wave lands as it falls
        local wAge = os.clock() - (rlWaveCountedAt or os.clock())
        local early = AUTOTEST and not (RL_FLAGS and RL_FLAGS.noearlykick) and #fkAlive <= 1 and #fkLive <= 1 and (#fkAlive + #fkLive) > 0
            and wAge >= (RL_EARLY_KICK_S or 8) and not rlIsBossWave(w)
        -- (lua390) two left of the wave, wave 20 s+ old
        if AUTOTEST and not early and not (RL_FLAGS and RL_FLAGS.noearlykick) and #fkAlive <= 2 and #fkLive == 0 and #fkAlive > 0 and wAge >= RL_EARLY2_S and not rlIsBossWave(w) then early = true end
        if early and #fkLive == 1 and #fkAlive == 0 then early = false end   -- the one left is not of this wave: the leftover clear handles it
        if not early and (#fkAlive > 0 or #fkLive > 0) or os.clock() - (rlLastBatchAt or -100) < 3 then fkEmptyAt = nil; return end
        if early and not rlEarlyLogged then rlEarlyLogged = w; log(string.format("EARLY KICK armed wave %d: 1 body left %.0f s after the count", w, os.clock() - (rlWaveCountedAt or os.clock()))) end
        if rlEarlyLogged and rlEarlyLogged ~= w then rlEarlyLogged = nil end
        fkEmptyAt = fkEmptyAt or os.clock()
        rlFkIdle = math.max(fkIdle1, fkIdle2)
        local k = rlPhaseKey(w)
        if (RL_FLAGS and RL_FLAGS.autokick) and os.clock() - fkEmptyAt < (rlKillPhase[k] and 1 or 2) then return end   -- (lua383) players: the 0.5 s rule below only   -- (lua316d, laptop grind 20:05) learned: 1 s
        local since = os.clock() - (rlWaveCountedAt or os.clock())
        -- (lua329) players: the arena empty 6 s and 10 s+ since the count -> the next phase is started (no learned / timer bookkeeping)
        -- (lua333) the autotest uses the players' rules too (debugflag "autokick" = the old learned autotest rules)
        local playerRules = not (RL_FLAGS and RL_FLAGS.autokick)      -- (lua376) one fast rule for everyone (debugflag autokick = old autotest rules)
        if playerRules and (os.clock() - fkEmptyAt < (RL_PLAYER_KICK_EMPTY_S or 0.5) or since < (RL_KICK_MIN_SINCE_S or 4)) then return end
        if playerRules then goto kick end
        if rlTimerPhase[k] and (since < 20 or os.clock() - fkEmptyAt < 4) then return end   -- (lua319, laptop grind 3 08:35) came by itself before: give the game's timer until 20 s after the count (was: never kicked)
        if not rlKillPhase[k] and since < 20 then return end       -- unknown phase: only after the longest natural timer (18 s)
        if (rlMergeCount[k] or 0) >= 2 and not rlIsBossWave(w) then   -- (lua317, laptop grind 3 06:50) known merge phase: resync at once, no kick + 8 s wait; (lua334) never on a boss wave
            if (rlMergeTryW ~= w) or os.clock() - (rlMergeTryAt or 0) > 5 then
                log(string.format("FAST KICK: wave %d empty, phase after it merged in %d earlier runs -> direct resync", w, rlMergeCount[k]))
            end
            rlMergeTryW, rlMergeTryAt = w, os.clock()
            if rlFastResync(w, "merge phase: the game's wave " .. (w + 1) .. " always comes merged into wave " .. w .. " under the autotest") then rlNoteKick(w, "merge resync") end   -- (lua363) a refused try is retried next second
            return
        end
        ::kick::
        -- (lua379) this wave was kicked before and still nothing new was counted: the phase only re-sends the merged wave -> skip ahead
        if rlKickWave == w and not rlIsBossWave(w) and not (RL_FLAGS and RL_FLAGS.norekickresync) then
            if rlFastResync(w, "second kick: phase " .. string.format("%03d", w) .. " was re-run and brought no new wave") then
                rlNoteMerge(w); log(string.format("FAST KICK: wave %d already kicked %.0f s ago with no new wave -> resync", w, os.clock() - (rlKickAt or 0)))
                return
            end
        end
        if rlForceLiveRefresh then rlForceLiveRefresh() end
        local ph = rlPh(string.format("RL_Phase_%03d", w))
        local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
        rlNoteKick(w, "fast kick")
        log(string.format("FAST KICK: wave %d empty %.0f s (%.0f s after its count, phase %s) -> %s started (%s)%s", w, os.clock() - fkEmptyAt, since, rlKillPhase[k] and "learned" or "unknown", ph, tostring(ok),
            (rlFkIdle or 0) > 0 and string.format(" | %d idle unaware bodies not waited for", rlFkIdle) or ""))
        for _, ms in ipairs({ 2000, 4000, 6000 }) do
            ExecuteWithDelay(ms, function() ExecuteInGameThread(function() if wave == w and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end end) end)
        end
        -- (lua316d, laptop grind 20:05) FAST RESYNC: nothing arrived 8 s after the kick (a kick that works brings its wave in 2-6 s) = the game had already
        -- sent that wave, merged into wave w -> count it as skipped and kick the phase after it (same as the stall resync, ~50 s sooner)
        local kickAt = os.clock()
        ExecuteWithDelay(8000, function() ExecuteInGameThread(function() safe("fast resync", function()
            if wave ~= w or not rlRunActive or rlRunOver or rlVictory then return end
            if (rlLastBatchAt or -100) > kickAt then return end
            if rlFastResync(w, "fast resync: the kick of phase " .. string.format("%03d", w) .. " brought nothing in 8 s, the game's wave " .. (w + 1) .. " came merged into wave " .. w) then
                rlNoteMerge(w)      -- (lua317, laptop grind 3 06:50)
            end
        end) end) end)
    end) end)
    ExecuteWithDelay(1000, rlFastKick)
end
ExecuteWithDelay(9000, rlFastKick)
-- (lua338) HOLD WATCH: a normal wave with no new wave for 75 s+ says what holds it; after 90 s, bodies that never went into battle are retired
rlHwWave, rlHwLogAt, rlHwRel = -1, -100, -1
function rlHoldWatch()
    ExecuteInGameThread(function() safe("hold watch", function()
        if not (rlRunActive and not rlRunOver and rlDifficulty and not rlVictory) then rlHwWave = -1; return end
        if rlLoopsHold and rlLoopsHold() then return end
        if (rlWaveLoad or -1) ~= (rlLoadCount or 0) or (rlLoadTrace and os.clock() - rlLoadTrace < 30) then return end
        local w = wave
        if w < 1 or w >= WAVES_TO_WIN then return end
        for _, B in ipairs(BOSSES) do if w == B.wave or w == B.wave - 1 then return end end   -- boss waves: the boss gate / victory watch own them
        if rlHwWave ~= w then rlHwWave, rlHwLogAt, rlHwRel = w, -100, -1 end
        local since = os.clock() - (rlWaveCountedAt or os.clock())
        if since < (RL_HOLD_LOOK_S or 30) then return end   -- (lua382) was 75 s
        local holders = {}
        for _, c in ipairs(rlAliveWaveBodies() or {}) do holders[#holders + 1] = c end
        for _, c in ipairs(rlLiveMobsInArena() or {}) do holders[#holders + 1] = c end
        local pawn = rlGetPawnG and rlGetPawnG()
        local here = pawn and valid(pawn) and try(function() return pawn:K2_GetActorLocation() end)
        local parts, idle = {}, {}
        for _, c in ipairs(holders) do
            if valid(c) then
                local bat = try(function() return c:IsBattle() end)
                local l = try(function() return c:K2_GetActorLocation() end)
                parts[#parts + 1] = string.format("%s is=%s os=%s bat=%s %s", (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")),
                    tostring(try(function() return c.InteractionState end)), tostring(try(function() return c.CharacterObjectState end)), tostring(bat),
                    (l and here) and string.format("%.0fm", dist3d(l, here)) or "?")
                -- (lua382) a holder that has not been drawn on screen for 8 s+ (an invisible body) counts like an idle one
                local ca = try(function() return c:GetAddress() end)
                rlHwRend = rlHwRend or {}
                if ca then
                    if not rlHwRend[ca] then rlHwRend[ca] = os.clock() end          -- first look: the 8 s start now
                    if try(function() return c:WasRecentlyRendered(1.0) end) == true then rlHwRend[ca] = os.clock() end
                end
                local unseen = ca and rlHwRend[ca] and os.clock() - rlHwRend[ca] >= 8
                if bat ~= true or unseen then idle[#idle + 1] = c end
            end
        end
        if os.clock() - rlHwLogAt >= 30 then
            rlHwLogAt = os.clock()
            log(string.format("HOLD WATCH wave %d: no new wave for %.0f s; %d holding the arena: %s | last kick wave %s %.0f s ago", w, since, #parts,
                (#parts > 0 and table.concat(parts, " | ") or "none"):sub(1, 900), tostring(rlKickWave), os.clock() - (rlKickAt or -1e6)))
        end
        if AUTOTEST and since >= (RL_HOLD_RELEASE_S or 45) and #idle > 0 and #idle == #holders and rlHwRel ~= w then   -- (lua382) was 90 s
            rlHwRel = w
            for _, c in ipairs(idle) do pcall(rlRemoveAlive, c, "hold release") end
            fkEmptyW, fkEmptyAt = -1, nil
            log(string.format("HOLD RELEASE wave %d: %d enemies out of battle / not drawn for %.0f s removed -> the fast kick may start the next phase", w, #idle, since))
        end
    end) end)
    ExecuteWithDelay(5000, rlHoldWatch)
end
ExecuteWithDelay(12000, rlHoldWatch)
-- (lua353) ZOMBIE WATCH
RL_ZOMBIE_S = RL_ZOMBIE_S or 6
rlZombieIdle, rlZombieN, rlZombieGen = {}, 0, -1
function rlZombieWatch()
    ExecuteInGameThread(function() safe("zombie watch", function()
        if rlZombieGen ~= rlLoopStartGen then rlZombieIdle, rlZombieGen = {}, rlLoopStartGen end
        if RL_FLAGS and RL_FLAGS.nozombie then return end
        if not (rlRunActive and not rlRunOver and rlDifficulty and not rlVictory) then return end
        if rlLoopsHold and rlLoopsHold() then return end
        if (rlWaveLoad or -1) ~= (rlLoadCount or 0) or (rlLoadTrace and os.clock() - rlLoadTrace < 20) then return end
        local now = os.clock()
        local seen = {}
        local zl, zin = {}, {}
        for _, L in ipairs({ rlLiveMobsInArena() or {}, (rlAliveWaveBodies and rlAliveWaveBodies()) or {} }) do
            for _, c in ipairs(L) do
                local a0 = try(function() return c:GetAddress() end)
                if a0 and not zin[a0] and not (bossDef and bossDef(c)) then zin[a0] = true; zl[#zl + 1] = c end
            end
        end
        for _, c in ipairs(zl) do
            local a = try(function() return c:GetAddress() end)
            if a and rlLimboIdle(c) then
                seen[a] = true
                rlZombieIdle[a] = rlZombieIdle[a] or now
                if now - rlZombieIdle[a] >= RL_ZOMBIE_S then
                    local cn = className(c) or "?"
                    local is = try(function() return c.InteractionState end)
                    local bat = try(function() return c:IsBattle() end)
                    -- (lua354) phase out inside the warp shimmer, retired 0.3 s later (inside the effect)
                    rlZombieIdle[a] = now + 1e6
                    local l = try(function() return c:K2_GetActorLocation() end)
                    local fx = l and hz and hz.warpFx and select(2, pcall(hz.warpFx, l)) == true
                    local g = rlLoopStartGen
                    ExecuteWithDelay(fx and 300 or 1, function() ExecuteInGameThread(function()
                        if g ~= rlLoopStartGen or not valid(c) then return end
                        pcall(rlRemoveAlive, c, "zombie")
                    end) end)
                    -- (lua372) a fresh enemy takes its place 1.5 s later
                    ExecuteWithDelay(1500, function() ExecuteInGameThread(function()
                        if g ~= rlLoopStartGen then return end
                        safe("zombie swap", function() rlZombieSwap(cn) end)
                    end) end)
                    rlZombieN = rlZombieN + 1
                    log(string.format("ZOMBIE w%d %s idle %.0f s (is=%s bat=%s, %d activation tries) -> removed | run: %d removed", wave or -1, cn,
                        now - (rlLimboSince and rlLimboSince[a] or rlForcedAt[a] or now) , tostring(is), tostring(bat), (rlForcedN and rlForcedN[a]) or 0, rlZombieN))
                end
            end
        end
        for a in pairs(rlZombieIdle) do if not seen[a] then rlZombieIdle[a] = nil end end
    end) end)
    ExecuteWithDelay(1000, rlZombieWatch)
end
ExecuteWithDelay(13000, rlZombieWatch)
local wdWave, wdT0, wdTries = -1, 0, 0
wdStragAt = nil
local function rlWaveWatch()
    ExecuteInGameThread(function() safe("wave watchdog", function()
        if not (rlRunActive and not rlRunOver and rlDifficulty) then wdWave = -1; return end   -- (lua237) auto-test runs it too (stragglers only)
        if rlLoopsHold and rlLoopsHold() then return end          -- (lua279) paused / just unpaused
        -- (lua280 B4-b) a pause ended since the last pass: the empty-arena clock starts over (while held this loop never reached its
        -- "paused time doesn't count" reset, so a 2-min pause could fire a kick / skip right after unpausing)
        if (rlWdPauseSeq or 0) ~= (rlPauseSeq or 0) then rlWdPauseSeq = rlPauseSeq or 0; wdT0 = os.clock(); wdStragAt = nil end
        -- (lua168, playtest crash 10-17 14:58, UE4SS.dll access violation right after "LOADTRACE wave watchdog"):
        -- while the NEXT run's map loads, the old run's wave number (12) and body list are still there, so the
        -- watchdog walked bodies the map load had already freed. Only act on a wave counted in the current map,
        -- and never in the first 30 s of a map load.
        if (rlWaveLoad or -1) ~= (rlLoadCount or 0) or (rlLoadTrace and os.clock() - rlLoadTrace < 30) then wdWave = -1; return end
        -- (lua263, hands-on 10-19 21:32: crash in UE4SS (+0x71b7df, a freed object read from Lua) 3 s after the final boss
        -- died, while this watchdog walked the enemy list): nothing here runs in the final-boss wave or after the victory
        -- (lua265, overnight 10-19 23:13: UE4SS +0x71b7df crash = a deleted object read from Lua, during a long wave-18 stall
        -- full of summoned floor tentacles). Tentacles (CH_M_NA_14) are destroyed, never re-used: the moment one is down
        -- or hidden it leaves the enemy list (its class name is read from the address cache, not from the body)
        local pruned = 0
        for a, c in pairs(rlRegistry or {}) do
            if rlClsCache and rlClsCache[a] and rlClsCache[a]:find("^CH_M_NA_14_") then
                if not valid(c) or rlHid(c) == true or rlBodyDead(c) then rlRegistry[a] = nil; pruned = pruned + 1 end
            end
        end
        if pruned > 0 then rlTentPruned = (rlTentPruned or 0) + pruned end
        if rlVictory or rlRunOver then return end      -- (lua278 P5) wave 20 runs the stuck mover too; rlVictory is the lua263 post-win guard
        -- (lua237, Vera P3 "random invisible enemies that can still be targeted and killed") safety net: a living
        -- enemy in the arena that the actor is hidden on, although neither the game's pool nor our retire list hides
        -- it (e.g. a spread reveal that never ran), is shown again after two checks in a row (3-6 s)
        rlInvisSeen = rlInvisSeen or {}
        rlInvisTries = rlInvisTries or {}
        local function invisWhy(c)    -- (lua382) the mesh can be hidden while the actor flag says shown
            if try(function() return c.bHidden end) == true then return "actor hidden" end
            local m = try(function() local x = c.Mesh; if x and x:IsValid() then return x end end)
            if m then
                if try(function() return m.bHiddenInGame end) == true then return "mesh hidden" end
                if try(function() return m:IsVisible() end) == false then return "mesh not visible" end
            end
            return nil
        end
        for a, c in pairs(rlRegistry or {}) do
            local why = valid(c) and not (rlRetired and rlRetired[a]) and not (bossBodies and bossBodies[a]) and invisWhy(c) or nil
            local young = rlConstructedAt and rlConstructedAt[a] and os.clock() - rlConstructedAt[a] < 6   -- spawn shows reveal by themselves
            if why and not young
               and not bossDef(c)
               and try(function() return c.bCharacterHiddenInGame end) ~= true and not rlIsDeadNow(c)
               and try(function() return c.CharacterObjectState end) ~= 3
               and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                rlInvisSeen[a] = (rlInvisSeen[a] or 0) + 1
                if rlInvisSeen[a] >= 2 then
                    rlInvisSeen[a] = nil
                    rlInvisTries[a] = (rlInvisTries[a] or 0) + 1
                    if rlInvisTries[a] > 3 then
                        rlInvisTries[a] = nil
                        -- (lua487) G11 fix 3's log: rlRemoveAlive gives false for a living enemy in a player run. Say so instead of "removed".
                        local cn = className(c)
                        -- (lua487) polish: pcall's status is kept. A raised error is logged in the same line, never as '-> removed'.
                        local okp, removed = pcall(rlRemoveAlive, c, "invisible")
                        if not okp then log("INVISIBLE FIX: " .. cn .. " still invisible (" .. why .. ") after 3 tries -> remove failed: " .. tostring(removed))
                        elseif removed ~= false then log("INVISIBLE FIX: " .. cn .. " still invisible (" .. why .. ") after 3 tries -> removed")
                        else log("INVISIBLE FIX: " .. cn .. " still invisible (" .. why .. ") after 3 tries - kept showing (a living enemy is never removed in a player run)") end
                    else
                        pcall(function() c:SetActorHiddenInGame(false) end)
                        pcall(function() local m = c.Mesh; m:SetHiddenInGame(false, true); m:SetVisibility(true, true) end)
                        log("INVISIBLE FIX: a living enemy was invisible (" .. className(c) .. ", " .. why .. ") - shown again (try " .. rlInvisTries[a] .. ")")
                    end
                end
            else rlInvisSeen[a] = nil end
        end
        local w = bossWaveNow()
        -- (lua277, Schizo 10-23 01:48 "the crawling enemy types are not defeated and they can build up over time"; overnight
        -- logs: the autotest pulled NA_29 crawlers / squids (Var1, Var2) and NA_41 Revenants 147 times, the kill effect
        -- never took them, and 14 had to be retired). They sit in a limbo state: InteractionState 1 (executable) with
        -- their AI controller still on and often in battle. rlBodyDead calls that "dead", so their wave clears, nothing
        -- adopts, pulls or sweeps them again, and they pile up across waves. LIMBO SWEEP: a visible enemy that stays in
        -- that state for 20 s in a row (a normal stagger / takedown window is a few seconds), outside the 5 s after a
        -- wave arrives, is removed (the mod's retire: hidden, no collision - the same as the autotest's unkillable
        -- retire, 14x tonight with no stall). Players and autotest alike, every wave incl. boss waves; bosses never.
        -- (lua313) STILL WATCH: a fighting-state (IS 0) wave enemy that has stood in one spot is woken, then brought to Eve
        if w >= 1 and not rlATOld() then safe("still watch", function()
            local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
            if not e then return end
            rlStillWoke, rlStillBrought = rlStillWoke or {}, rlStillBrought or {}
            local now = os.clock()
            for a, c in pairs(rlRegistry or {}) do
                local cn = valid(c) and className(c) or ""
                if cn ~= "" and rlHid(c) ~= true and not (bossBodies and bossBodies[a]) and rlBossActor ~= c and not cn:find("^CH_M_NA_14_")
                   and isEnemyClass(cn) and try(function() return c.InteractionState end) == 0 and not rlIsDeadNow(c) and not bossDef(c)
                   and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                    local still = rlStillFor(c)
                    local l = try(function() return c:K2_GetActorLocation() end)
                    local d = l and dist3d(l, e) or 0
                    if still >= RL_STILL_WAKE_S and d > RL_STILL_FAR_M and now - (rlStillWoke[a] or -100) >= 8 then
                        if not rlStillWoke[a] then log(string.format("STILL WATCH (wave %d): %s stood %.0f s, %.0f m from Eve -> woken", w, cn, still, d)) end
                        rlStillWoke[a] = now
                        if rlAggro then rlAggro(c) end
                    end
                    local bn = rlStillBrought[a] or 0
                    if still >= RL_STILL_BRING_S and d > 4 and bn < 3 and now - (rlStillBroughtAt and rlStillBroughtAt[a] or -100) >= 20 then
                        rlStillBroughtAt = rlStillBroughtAt or {}; rlStillBroughtAt[a] = now
                        local dd = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                        local to = { X = e.X + (l.X - e.X) / dd * 300, Y = e.Y + (l.Y - e.Y) / dd * 300, Z = e.Z + 50 }
                        local moved = rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "still bring")
                        if rlAggro then rlAggro(c) end
                        if moved then      -- (lua487) G10 fix 2: a bring counts and logs only when rlWarpToEve moved the body
                            rlStillBrought[a] = bn + 1
                            log(string.format("STILL WATCH (wave %d): %s stood %.0f s, %.0f m from Eve -> moved next to her (%d)", w, cn, still, d, bn + 1))
                        end
                    end
                end
            end
        end) end
        -- (lua388) STRAY WATCH + AIR WATCH (active test 10-31 15:19-15:21 Omega)
        if w >= 1 and not rlATOld() then safe("stray watch", function()
            local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
            if not e then return end
            rlStrayD, rlStrayN, rlStrayAt, rlStrayBn = rlStrayD or {}, rlStrayN or {}, rlStrayAt or {}, rlStrayBn or {}
            rlAirZ, rlAirN, rlAirBn = rlAirZ or {}, rlAirN or {}, rlAirBn or {}
            local now = os.clock()
            local floorZ = math.max(e.Z, (ARENA and ARENA.Z) or e.Z)
            for a, c in pairs(rlRegistry or {}) do
                local cn = valid(c) and className(c) or ""
                if cn ~= "" and rlHid(c) ~= true and not (bossBodies and bossBodies[a]) and rlBossActor ~= c and not cn:find("^CH_M_NA_14_")
                   and not cn:find("Drone") and isEnemyClass(cn) and not rlIsDeadNow(c) and not bossDef(c)
                   and not (rlRetired and rlRetired[a]) then
                    local is = try(function() return c.InteractionState end)
                    local l = try(function() return c:K2_GetActorLocation() end)
                    local downed = rlIsDowned and rlIsDowned(c)
                    if l and (is == 0 or is == 1) and not downed then
                        local d = dist3d(l, e)
                        -- STRAY: far out and not coming closer
                        if not (RL_FLAGS and RL_FLAGS.nostray) and d > RL_STRAY_M then
                            local pd = rlStrayD[a]
                            if pd and d > pd - 2 then rlStrayN[a] = (rlStrayN[a] or 0) + 1 else rlStrayN[a] = 0 end
                            rlStrayD[a] = d
                            local bn = rlStrayBn[a] or 0
                            if rlStrayN[a] >= 2 and bn < RL_STRAY_MAX and now - (rlStrayAt[a] or -100) >= RL_STRAY_EVERY_S then
                                rlStrayAt[a] = now; rlStrayN[a] = 0; rlStrayD[a] = nil
                                local dd = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                local to = { X = e.X + (l.X - e.X) / dd * 400, Y = e.Y + (l.Y - e.Y) / dd * 400, Z = e.Z + 50 }
                                local moved = rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "stray bring")
                                if rlAggro then rlAggro(c) end
                                if moved then      -- (lua487) G10 fix 2: a bring counts and logs only when rlWarpToEve moved the body
                                    rlStrayBn[a] = bn + 1
                                    log(string.format("STRAY WATCH (wave %d): %s %.0f m from Eve, not coming closer (is=%s) -> moved next to her (%d)", w, cn, d, tostring(is), bn + 1))
                                end
                            end
                        else rlStrayD[a] = nil; rlStrayN[a] = 0 end
                        -- AIR: hanging above the floor without falling
                        if not (RL_FLAGS and RL_FLAGS.noair) then
                            local mm = try(function() return c.CharacterMovement.MovementMode end)
                            if l.Z - floorZ > RL_AIR_CM and mm ~= 5 and mm ~= 4 then
                                local pz = rlAirZ[a]
                                if pz and math.abs(l.Z - pz) < 40 then rlAirN[a] = (rlAirN[a] or 0) + 1 else rlAirN[a] = 0 end
                                rlAirZ[a] = l.Z
                                local bn = rlAirBn[a] or 0
                                if rlAirN[a] >= 2 and bn < RL_AIR_MAX then
                                    rlAirN[a] = 0; rlAirZ[a] = nil
                                    -- put down on the far side of Eve from the spot it hung at (the spot is blocked)
                                    local dd = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                    local to = { X = e.X - (l.X - e.X) / dd * 400, Y = e.Y - (l.Y - e.Y) / dd * 400, Z = e.Z + 50 }
                                    local moved = rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "air bring")
                                    if rlAggro then rlAggro(c) end
                                    if moved then      -- (lua487) G10 fix 2: a bring counts and logs only when rlWarpToEve moved the body
                                        rlAirBn[a] = bn + 1
                                        log(string.format("AIR WATCH (wave %d): %s hung %.1f m above the floor (mode %s) -> put down next to Eve (%d)", w, cn, (l.Z - floorZ) / 100, tostring(mm), bn + 1))
                                    end
                                end
                            else rlAirZ[a] = nil; rlAirN[a] = 0 end
                        end
                    end
                end
            end
        end) end
        if w >= 1 then safe("limbo sweep", function()
            rlLimboSince = rlLimboSince or {}
            local now, n, names = os.clock(), 0, {}
            local recent = now - (rlLastWaveAt or -100) < 5
            for a, c in pairs(rlRegistry or {}) do
                local cn = valid(c) and className(c) or ""
                local limbo = cn ~= "" and rlHid(c) ~= true and not (bossBodies and bossBodies[a]) and rlBossActor ~= c
                    and not cn:find("^CH_M_NA_14_") and isEnemyClass(cn)
                    and not (rlTachyEngaged and rlTachyEngaged(c))   -- (lua402) fighting Tachy is not limbo
                    and (function() local st = try(function() return c.InteractionState end); return type(st) == "number" and st ~= 0 end)()
                    and not rlIsDeadNow(c) and not bossDef(c)
                    and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M
                if limbo then
                    -- (lua277e) the lua277d data: autotest-killed corpses keep InteractionState 1 AND their controller for up
                    -- to 18 s (median 15 s) until the game hides them, so a fresh limbo body is usually a corpse. The DIAG line
                    -- is written once a body is still there after 18 s (= really stuck), with the time it entered
                    rlLimboLogged = rlLimboLogged or {}
                    if rlLimboSince[a] and now - rlLimboSince[a] >= 18 and not rlLimboLogged[a] then
                        rlLimboLogged[a] = true
                        -- (lua277g) STUCKPROBE, once per run: which death / down / execute functions and properties does this
                        -- class have? (names only, nothing is called)
                        if not rlStuckProbed then
                            rlStuckProbed = true
                            pcall(function()
                                local names, cl, depth = {}, c:GetClass(), 0
                                while cl and depth < 8 and try(function() return cl:IsValid() end) do
                                    local cnm = cl:GetFName():ToString()
                                    local function hit(n) return n:find("Dead") or n:find("Die") or n:find("Death") or n:find("Groggy") or n:find("Down")
                                        or n:find("Execut") or n:find("Kill") or n:find("HP") or n:find("Health") or n:find("Stun") or n:find("Interaction") end
                                    pcall(function() cl:ForEachFunction(function(f) local n = f:GetFName():ToString(); if hit(n) then names[#names + 1] = cnm .. "." .. n end end) end)
                                    pcall(function() cl:ForEachProperty(function(pr) local n = pr:GetFName():ToString(); if hit(n) then names[#names + 1] = cnm .. ".p:" .. n end end) end)
                                    cl = try(function() return cl:GetSuperStruct() end); depth = depth + 1
                                end
                                log("STUCKPROBE " .. cn .. ": " .. table.concat(names, ", "):sub(1, 3000))
                            end)
                        end
                        -- (lua278) COMPPROBE / COMPPROBE2 removed: they found 6 components and no script-reachable death / HP
                        -- path (stress70 launches 6 + 8); they also caused 4 harmless TRYERRs per run.
                        -- (lua277d, Schizo 02:04 "the goal is to ensure that all spawned monsters are active"): where does the
                        -- unaware / executable state come from? One line per body entering it: class, seconds since it was
                        -- counted and since the arrival teleport, battle state, distance to Eve, wave, adopted / carried
                        local pk = rlPickedAt and rlPickedAt[a]; local tp = rlSpreadTP and rlSpreadTP[a]
                        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
                        local l = try(function() return c:K2_GetActorLocation() end)
                        rlLimboDiagN = (rlLimboDiagN or 0) + 1
                        if rlLimboDiagN <= 60 then
                            -- (lua278 P8 / Grok H3-4) how did this body arrive, and is an interaction move pending on it?
                            local path = (tp and "gate teleport") or ((rlUnretiredAt and rlUnretiredAt[a]) and "recycled")
                                or ((rlAdopted and rlAdopted[a]) and "adopted") or ((rlWaveSet and rlWaveSet[a]) and "counted, game-placed") or "uncounted, game-placed"
                            log(string.format("LIMBO DIAG arrival %s: path=%s moveToTarget=%s interactMove=%s run=%s nogates=%s", cn, path,
                                tostring(try(function() return c.bInteractionMoveToTargetLoc end)), tostring(try(function() return c.bEnableInteractionMove end)),
                                tostring(try(function() return c:IsRunningInteraction() end)), tostring(RL_BENCH and RL_BENCH.nogates or false)))
                            log(string.format("LIMBO DIAG stuck 18 s: %s w%d | is=%s bat=%s os=%s | entered limbo %s s after it was counted, %s s after its arrival teleport | dEve %s m | wave=%s adopt=%s carry=%s",
                                cn, w, tostring(try(function() return c.InteractionState end)), tostring(try(function() return c:IsBattle() end)),
                                tostring(try(function() return c.CharacterObjectState end)),
                                pk and string.format("%.1f", rlLimboSince[a] - pk) or "-", tp and string.format("%.1f", rlLimboSince[a] - tp) or "-",
                                (e and l) and string.format("%.0f", dist3d(e, l)) or "?",
                                tostring(rlWaveSet and rlWaveSet[a] ~= nil), tostring(rlAdopted and rlAdopted[a] ~= nil), tostring(rlCarry and rlCarry[a] ~= nil)))
                        end
                    end
                    -- (lua280 G4) a body that was never counted entering limbo for the first time = something arrived (test 4 13:51:56
                    -- NA_17: game-placed, IS 1, never through a batch); the counter-8 / 18 decision reads this stamp
                    if not rlLimboSince[a] and not (rlPickedAt and rlPickedAt[a]) then
                        rlLastBatchAt = now
                        -- (lua290) a body built in the counted wave's own batch (02:12:15 NA_18, constructed 02:12:07, never on the spawn
                        -- point) or a split child (in rlWaveSet) is not an arrival for the counter-8 / 18 decision
                        local ca = rlConstructedAt and rlConstructedAt[a]
                        if not (rlWaveSet and rlWaveSet[a]) and not (ca and ca <= (rlWaveCountedAt or 0) + 2) then rlLastArrivalAt = now end
                    end
                    rlLimboSince[a] = rlLimboSince[a] or now
                    rlLimboSeenAt = rlLimboSeenAt or {}; rlLimboSeenAt[a] = now   -- (lua277i) downed recently: never adopted / counted as a new wave
                    -- (lua277c, Schizo 02:02 "we don't want any sneaking takedowns, enemies must always be active and
                    -- immediately tracking Eve"): an enemy in this state (unaware / executable) is woken and sent at Eve
                    -- after 2 s, again every 3 s; if it still hasn't left the state after 12 s it is removed
                    rlLimboAggroAt = rlLimboAggroAt or {}; rlLimboWakeN = rlLimboWakeN or {}
                    -- (lua280 B2-a / C5, active test 3: 5 wake-ups in a 23-sweep run) the lua277e "unaware only" test (IsBattle ~= true)
                    -- skipped almost every limbo body: ambush types (NA_17 / 18 / 40_Type_B), crawlers and Revenants all report IsBattle
                    -- true while they sit (crumbs 13:51:38 NA_18: stimuli only, no battle-state / move crumb). Now every limbo body is
                    -- woken (focus + SimpleMoveToActor through the rlAggro queue, one per 120 ms, held while paused) from 5 s on, every
                    -- 4 s, 6 times, then every 15 s (the bring below takes over) - except within 4 m of Eve, where a staggered enemy's
                    -- finisher window is hers. Bosses never reach this block.
                    local wn = rlLimboWakeN[a] or 0
                    local lw = try(function() return c:K2_GetActorLocation() end)
                    local pw = getPawn(); local ew = pw and try(function() return pw:K2_GetActorLocation() end)
                    local dEveW = (lw and ew) and dist3d(lw, ew) or 99
                    -- (lua280 G6) the 4 m grace lasts only 8 s (a staggered enemy's finisher window); a crawler / ambush type that sits
                    -- next to Eve longer than that is woken too (no sneak takedowns)
                    -- (lua326, active test 10-26 16:19 "downed enemies are sucked toward Eve almost immediately"): the wake (focus + move to Eve)
                    -- also hit DOWNED bodies from 5 s on, which made them slide toward her; a downed body gets no wake inside its downed window
                    local downedNow = rlIsDowned(c, dEveW) and (not AUTOTEST or now - rlLimboSince[a] < (RL_DOWNED_BRING_S or 45))   -- (lua385) players: while downed
                    if not downedNow and now - rlLimboSince[a] >= ((wn == 0 and not rlIsDowned(c, dEveW)) and 2 or 5) and (dEveW > 4 or now - rlLimboSince[a] >= 8 or not rlIsDowned(c, dEveW)) and now - (rlLimboAggroAt[a] or -100) >= (wn < 6 and 4 or 15) then
                        rlLimboAggroAt[a] = now; rlLimboWakeN[a] = wn + 1
                        pcall(function() c:SetActorHiddenInGame(false) end)
                        -- (lua339) the 1st and 4th wake also restart the AI's behaviour tree (it starts over and re-reads its perception)
                        if (wn == 0 or wn == 3) and (RL_FLAGS and RL_FLAGS.brain) then rlLimboBrain(c, a, cn, w, wn) end
                        local diag = RL_FLAGS and RL_FLAGS.diag      -- (lua355) probes only with debugflag diag
                        if diag and not rlAiProbed2 then rlAiProbed2 = true; pcall(rlAiProbe2, c) end
                        if diag and not rlAiProbed3 then rlAiProbed3 = true; pcall(rlAiProbe3, c) end
                        if diag and not rlAiProbed5 then rlAiProbed5 = true; pcall(rlAiProbe5, c, "stuck") end
                        if diag and rlP3Getters and #rlP3Getters > 0 and (rlStealthCmpN or 0) < 15 then
                            rlStealthCmpN = (rlStealthCmpN or 0) + 1
                            local fz = nil
                            for _, o in ipairs(rlLiveMobsInArena() or {}) do if try(function() return o.InteractionState end) == 0 and try(function() return o:IsBattle() end) == true then fz = o; break end end
                            log(string.format("STEALTHCMP w%d stuck %s: %s || fighting %s: %s", w, cn, rlStealthStr(c), fz and className(fz) or "none", fz and rlStealthStr(fz) or "-"))
                        end
                        if diag and wn == 0 then pcall(rlStanceCompare, w) end
                        if (wn == 0 or wn == 2 or wn == 4) and not rlIsDowned(c, dEveW) then pcall(rlActivate, c, a, cn, w) end
                        if rlAggro then rlCrumb("limbo wake " .. cn); rlAggro(c) end
                        rlLimboWoken = (rlLimboWoken or 0) + 1
                        if wn == 0 and lw then log(string.format("LIMBO POSITION w%d %s X=%.0f Y=%.0f Z=%.0f move=%s", w, cn, lw.X, lw.Y, lw.Z, tostring(try(function() return c.CharacterMovement.MovementMode end)))) end
                        if wn == 0 then log(string.format("LIMBO WAKE (wave %d): %s is=%s bat=%s %.0f m from Eve -> focus + move (every 4 s, 6x, then every 15 s)%s", w, cn, tostring(try(function() return c.InteractionState end)), tostring(try(function() return c:IsBattle() end)), dEveW, diag and (" | " .. rlStanceStr(c)) or "")) end
                    end
                    -- (lua279, active test 3: 23 sweeps in one player run; 13:08:43 -> 13:10:11 the game sent no wave for 88 s after
                    -- 3 sweeps, 13:18 an invisible squid-type enemy in the centre) a swept body is hidden but still ALIVE with its AI
                    -- on: the game keeps waiting for it and it can still act unseen. Schizo 10:23: downed crawlers die when attacked.
                    -- So in player runs a body stuck 20 s is brought next to Eve (3 m, again at 35 s and 50 s) for her to finish;
                    -- hiding is only a last resort at 90 s. The autotest (it never attacks) keeps the 20 s sweep.
                    -- (lua279d, active test 4 13:48 "invisible enemy for me to execute on wave 2": the 90 s hide fired right after a
                    -- 2-min pause on two living wave-2 bodies) players: a living body is NEVER hidden; it is brought to Eve every 15 s
                    -- (lua280 B2-b) the first bring comes at 15 s when the body is more than 8 m from Eve (a far unaware arrival), 20 s otherwise
                    -- (lua289) downed / executable bodies stay where they fell for RL_DOWNED_BRING_S (45 s) before the first bring
                    -- (was 15 s far / 20 s near), then every 20 s
                    local firstBring = RL_DOWNED_BRING_S or 45
                    if not rlIsDowned(c, dEveW) then firstBring = (dEveW and dEveW > 8) and 15 or 20 end   -- (lua296) never-engaged arrival
                    -- (lua326, Schizo 16:21 "No enemies stuck at spawn! They must activate and track or teleport to Eve"): a never-engaged
                    -- unaware body standing on the centre / spawn point is brought next to Eve after 5 s (was 15 s), and again every 20 s
                    local lsp = lw or try(function() return c:K2_GetActorLocation() end)
                    local atSpawn = lsp and (dist3d(lsp, ARENA) < 8 or dist3d(lsp, SPAWN) < 6)
                    if atSpawn and not rlIsDowned(c, dEveW) and dEveW > 6 then firstBring = 5 end
                    local still = rlStillFor(c)
                    -- (lua316, laptop grind 18:45) the wave is down and this never-engaged unaware body is what's left: bring it after RL_GAP_BRING_S
                    local early = not AUTOTEST and rlWaveDownWave == w and rlWaveDownAt ~= nil and now - rlWaveDownAt >= RL_GAP_BRING_S
                        and now - rlLimboSince[a] >= 5 and still >= 4 and not rlIsDowned(c, dEveW) and #rlAliveWaveBodies() == 0
                    -- (lua313) a moving body is never pulled; (lua321, active test 10-26 15:55 D2 "hanging after wave 2, 3 isn't triggering":
                    -- wave 2's last Swarmer wandered 34 m out in IS 1, never stood still 8 s, so it was never brought and the game waited for it)
                    -- the stillness rule only covers bodies within 15 m (fighting / closing in); an unaware body farther out is brought anyway
                    local bring = not AUTOTEST and not recent and (early or (now - rlLimboSince[a] >= firstBring and (still >= 8 or dEveW > 15 or atSpawn)))
                    if bring and not RL_NATIVE_PHASES then
                        rlLimboBrought = rlLimboBrought or {}
                        local bn = rlLimboBrought[a] or 0
                        if (early and bn == 0) or now - rlLimboSince[a] >= firstBring + 20 * bn then
                            local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
                            local l = try(function() return c:K2_GetActorLocation() end)
                            if e and l and dist3d(e, l) > 4 and bn < 12 then
                                local d = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                local to = { X = e.X + (l.X - e.X) / d * 300, Y = e.Y + (l.Y - e.Y) / d * 300, Z = e.Z + 50 }
                                pcall(function() c:SetActorHiddenInGame(false) end)
                                rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "limbo bring")
                                if rlAggro then rlAggro(c) end
                                if bn < 3 then log(string.format("LIMBO BRING (wave %d): %s stuck %.0f s (is=%s bat=%s) %.0f m from Eve -> moved next to her (%d)",
                                    w, cn, now - rlLimboSince[a], tostring(try(function() return c.InteractionState end)), tostring(try(function() return c:IsBattle() end)), dist3d(e, l), bn + 1)) end
                            end
                            rlLimboBrought[a] = bn + 1
                        end
                    end
                    -- (lua289) the sweep is the auto-test's only (players' downed bodies wait for the 45 s bring and are never hidden)
                    if AUTOTEST and not recent and not bring and now - rlLimboSince[a] >= 20 then   -- (lua277e) 20 s again: 12 s also took corpses (52-55 per run)
                        if rlLimboBrought then rlLimboBrought[a] = nil end
                        rlCrumb("limbo sweep " .. cn)
                        rlRetireBody(c); rlLimboSince[a] = nil; n = n + 1
                        names[#names + 1] = (cn:gsub("_Blueprint_C$", ""):gsub("_BP_C$", ""))
                        rlLimboSwept = (rlLimboSwept or 0) + 1
                    end
                else
                    if rlLimboSince[a] and now - rlLimboSince[a] >= 2 then rlLimboRecovered = (rlLimboRecovered or 0) + 1 end
                    if rlBrainAt and rlBrainAt[a] then pcall(rlLimboBrainResult, c, a, cn, now) end
                    if rlLimboSince[a] and rlLimboLogged and rlLimboLogged[a] and (rlLimboExitN or 0) < 60 then
                        rlLimboExitN = (rlLimboExitN or 0) + 1
                        log(string.format("LIMBO DIAG exit: %s after %.1f s (%s) | is=%s bat=%s", cn ~= "" and cn or "?", now - rlLimboSince[a],
                            (cn == "" or rlHid(c) == true) and "gone / hidden" or (rlIsDeadNow(c) and "died" or "active again"),
                            tostring(cn ~= "" and try(function() return c.InteractionState end)), tostring(cn ~= "" and try(function() return c:IsBattle() end))))
                    end
                    rlLimboSince[a] = nil; if rlLimboAggroAt then rlLimboAggroAt[a] = nil end; if rlLimboLogged then rlLimboLogged[a] = nil end
                    if rlLimboBrought then rlLimboBrought[a] = nil end
                    if rlLimboWakeN then rlLimboWakeN[a] = nil end   -- (lua280 B2-a) wake count per limbo spell
                end
            end
            if n > 0 then log(string.format("LIMBO SWEEP (wave %d): %d enemies stayed unaware / unkillable (InteractionState 1, AI still on) for " .. (AUTOTEST and "20" or "90") .. " s despite wake-ups -> removed (%s) | this run: %d removed, %d wake-ups, %d woke up",
                w, n, table.concat(names, ", "), rlLimboSwept, rlLimboWoken or 0, rlLimboRecovered or 0)) end
        end) end
        if w ~= wdWave then wdWave, wdT0, wdTries, wdStragAt = w, os.clock(), 0, nil; return end
        if rlWaveDownWave ~= w then rlWaveDownWave, rlWaveDownAt = w, nil end   -- (lua316, laptop grind 18:45) when this wave's counted bodies were all down
        if w >= 1 and not rlWaveDownAt and #rlAliveWaveBodies() == 0 then rlWaveDownAt = os.clock() end
        if w < 1 then return end      -- (lua278 P5) was w >= WAVES_TO_WIN too (boss waves now get the stuck mover; adoption / strag stay off there)
        -- (lua237, Hard 10-18 16:48 "stuck after wave 18, then another wave of enemies and still no 19"; players stuck at
        -- 8 / 9 / 18): the game re-used bodies for the next wave and they ran off the spawn point before any batch
        -- looked, so they were never counted - and the watchdog then started yet another phase on top of them.
        -- Living, visible enemies that were not counted since the current wave began, while the current wave itself
        -- is down, are counted as the next wave (5 s grace). The phase restart below never fires while they stand.
        local isBossWave = false
        for _, B in ipairs(BOSSES) do if w == B.wave then isBossWave = true end end
        -- (lua254, active test 10-19 17:37-17:38 "spawning errors and oddities after wave 18"): the game brought 3
        -- re-used bodies into wave 18 without any spawn event; they stood uncounted, never sent at Eve, for ~1.5 min
        -- until wave 18 was down. Now any uncounted living enemy is sent at Eve (and shown) as soon as the watchdog
        -- sees it, while the current wave is still up; counting still waits for the wave to be down (below).
        if not isBossWave then
            rlCrumb("watchdog pass w" .. w)
            -- (lua256) a dead adopted body drops its stamp, so a later re-use of the same body is adopted again
            rlAdopted = rlAdopted or {}
            for a, rec in pairs(rlAdopted) do if not valid(rec.c) or rlBodyDead(rec.c) then rlAdopted[a] = nil end end
            rlStragSent = rlStragSent or {}
            if rlStragSentWave ~= w then rlStragSent, rlStragSentWave, rlStragSeen = {}, w, {} end
            rlStragSeen = rlStragSeen or {}
            local since, n, names, seenNow = (rlLastWaveAt or 0) - 1, 0, {}, {}
            for a, c in pairs(rlRegistry or {}) do
                -- (lua255, passive test 17:53: dead bodies of earlier waves were "sent at Eve") only living enemies
                -- (InteractionState 0 and a controller), seen on two checks in a row (3 s)
                if not rlStragSent[a] and not rlAdopted[a] and not (rlCarry and rlCarry[a]) and valid(c) and rlHid(c) ~= true and not rlBodyDead(c) and not (rlWaveSet and rlWaveSet[a]) and not (rlLimboSeenAt and rlLimboSeenAt[a] and os.clock() - rlLimboSeenAt[a] < 30)
                   and (function()
                        local ctl = try(function() return c.Controller end)
                        if ctl and valid(ctl) then return true end
                        -- (lua263, hands-on 21:33 "enemies stuck at spawn that don't track Eve"): a living, visible body
                        -- without an AI controller never moves; it gets its default controller back here
                        if try(function() return c.InteractionState end) ~= 0 then return false end
                        local ok = pcall(function() c:SpawnDefaultController() end)
                        local ctl2 = try(function() return c.Controller end)
                        if not rlNoCtlLogged or os.clock() - rlNoCtlLogged > 10 then rlNoCtlLogged = os.clock(); log("WAVE WATCHDOG: " .. className(c) .. " had no AI controller -> default controller " .. ((ok and ctl2 and valid(ctl2)) and "given" or "FAILED")) end
                        return ctl2 and valid(ctl2)
                   end)()
                   and (function() seenNow[a] = true; return rlStragSeen[a] end)()
                   and not (rlPickedAt and rlPickedAt[a] and rlPickedAt[a] > since) and not (rlBossActor == c) and not bossDef(c)
                   and rlIsMobBody and rlIsMobBody(c) and not className(c):find("^CH_M_NA_14_")
                   and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                    -- (lua256, Fable diagnosis: "adopt" re-used bodies) stamped with the wave it was adopted in (never
                    -- adopted twice), shown, sent at Eve, and handed to the auto-test's pull / retire like a counted body.
                    -- Counting stays as before (counted as the next wave 2 s after the current wave is down): counting
                    -- them into the CURRENT wave would end it later than the game's own phase and shift the boss waves.
                    rlStragSent[a] = true; n = n + 1
                    rlAdopted = rlAdopted or {}; rlAdopted[a] = { w = w, c = c }
                    names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", ""))
                    rlCrumb("watchdog adopt " .. className(c))
                    pcall(function() c:SetActorHiddenInGame(false) end)
                    if rlAggro then rlAggro(c) end
                end
            end
            rlStragSeen = seenNow
            if n > 0 then log(string.format("WAVE WATCHDOG: %d uncounted enemies up during wave %d (%s) -> adopted (sent at Eve)", n, w, table.concat(names, ", "))) end
            -- (lua271, active test 10-22 16:25-16:28: from wave 16 the game re-used bodies for its next phases without spawn
            -- events; adopted groups were counted only once the current wave was down, so the count fell behind the game:
            -- wave 17 banner 80 s late, 17/18 and 19/20 back to back, boss 2 early, an extra wave during the final boss).
            -- WAVE SYNC: a group of 2+ living adopted enemies of this wave, seen on 2 passes in a row, 30 s or more after
            -- the last counted wave, IS the game's next wave: counted now, even while the current wave still stands. The
            -- current wave's survivors are remembered (rlCarry) so they are never adopted / counted again. Never right
            -- before a boss wave (9, 19): there the boss start waits for every enemy instead.
            local bossNext = false
            for _, B in ipairs(BOSSES) do if w + 1 == B.wave then bossNext = true end end
            rlCarry = rlCarry or {}
            for a, c in pairs(rlCarry) do if not valid(c) or rlIsDeadNow(c) or rlHid(c) == true then rlCarry[a] = nil end end
            if not bossNext then
                local grp, gaddr = {}, {}
                for a, rec in pairs(rlAdopted) do
                    if rec.w == w and valid(rec.c) and rlHid(rec.c) ~= true and not rlIsDeadNow(rec.c) and try(function() return rec.c.InteractionState end) == 0 and not (rlLimboSeenAt and rlLimboSeenAt[a] and os.clock() - rlLimboSeenAt[a] < 30)
                       and rlRecountable(a) then grp[#grp + 1] = rec.c; gaddr[#gaddr + 1] = a end   -- (lua277i) no downed leftovers in WAVE SYNC; (lua280 B1-d) survivors of the last wave are never a new wave
                end
                if #grp >= 2 and os.clock() - (rlWaveCountedAt or 0) >= 3 then
                    rlSyncSeen = (rlSyncWave == w) and (rlSyncSeen or 0) + 1 or 1; rlSyncWave = w
                    if rlSyncSeen >= 2 then
                        rlSyncSeen = 0
                        local gn = {}
                        for _, c in ipairs(grp) do gn[#gn + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) end
                        log(string.format("WAVE SYNC: %d adopted enemies up %.0f s after wave %d was counted (%s) -> counted as wave %d now",
                            #grp, os.clock() - (rlLastWaveAt or 0), w, table.concat(gn, ", "), w + 1))
                        for a in pairs(rlWaveSet or {}) do local rc = rlRegistry and rlRegistry[a]; if rc then rlCarry[a] = rc end end
                        for _, a in ipairs(gaddr) do rlAdopted[a] = nil end
                        rlForceBatch(grp)
                    end
                else rlSyncSeen = 0 end
            end
        end
        -- (lua278 P5) the stuck mover now runs in boss waves too (it was inside the not-boss-wave block)
            -- (lua263, hands-on 21:33 "enemies getting stuck at spawn that don't track Eve"): a living enemy of this wave
            -- (counted or adopted) that hasn't moved 1.5 m in two checks (~6 s) while more than 10 m from Eve is moved
            -- to 7 m from her (with the blink effect) and sent at her again; at most twice per body per wave
            safe("stuck enemies", function()
                if RL_NATIVE_PHASES and not rlATOld() then return end
                local pawn = rlGetPawnG and rlGetPawnG(); if not (pawn and pawn:IsValid()) then return end
                local e = pawn:K2_GetActorLocation()
                rlStuck = (rlStuckWave == w) and rlStuck or {}; rlStuckWave = w
                local list = {}
                for _, c in ipairs(rlAliveWaveBodies() or {}) do list[#list + 1] = c end
                for _, rec in pairs(rlAdopted or {}) do list[#list + 1] = rec.c end
                for _, c in ipairs(list) do
                    if valid(c) and c:IsValid() and not rlBodyDead(c) and rlHid(c) ~= true and not bossDef(c) and not className(c):find("^CH_M_NA_14_") then
                        local a = c:GetAddress()
                        local l = try(function() return c:K2_GetActorLocation() end)
                        if l then
                            local st = rlStuck[a] or { n = 0, moves = 0 }
                            -- (enemies already fighting - e.g. shooting from range - are left alone)
                            -- (lua271, active test 10-22 "enemies not tracking Eve, particularly when they spawn in the centre"): an
                            -- enemy idling on the centre / the game's spawn point counts as stuck even if it reports battle state
                            local idleSpot = dist3d(l, ARENA) < 8 or dist3d(l, SPAWN) < 6
                            -- (lua279, active test 3 13:09 "one enemy didn't immediately track Eve at wave 8": NA_09 in battle state, standing
                            -- 15 m away for 17 s) an enemy in battle that stands still more than 15 m from Eve counts too (3 checks, ~9 s)
                            local batS = try(function() return c:IsBattle() end)
                            if st.l and dist3d(l, st.l) < 1.5 and dist3d(l, e) > 10 and (idleSpot or batS ~= true or dist3d(l, e) > 15) then st.n = st.n + 1 else st.n = 0 end
                            st.l = l
                            local need = idleSpot and 1 or (batS == true and 3 or 2)
                            if st.n >= need then   -- (lua277i) centre / spawn-point idlers after one still check (~3 s; active test 2: 30 s late)   -- (lua271) 3 moves per body per wave (was 2)
                                st.n, st.moves = 0, st.moves + 1
                                local d = math.max(1, math.sqrt((l.X - e.X) ^ 2 + (l.Y - e.Y) ^ 2))
                                local to = { X = e.X + (l.X - e.X) / d * 700, Y = e.Y + (l.Y - e.Y) / d * 700, Z = e.Z + 50 }
                                rlWarpToEve(c, to, math.deg(math.atan(e.Y - to.Y, e.X - to.X)), "stuck enemy")
                                if rlAggro then rlAggro(c) end
                                log(string.format("STUCK: %s stood still %.0f m from Eve%s -> moved next to her (%d/3)", className(c), dist3d(l, e), idleSpot and " on the centre / spawn point" or "", st.moves))
                            end
                            rlStuck[a] = st
                        end
                    end
                end
            end)
        -- (lua320, active test 10-26 15:50-15:53 D3 + 10-25 17:36 D3: "after the sub-boss was defeated a wave of new enemies spawned in
        -- but wave 11 didn't trigger until after these were defeated"): the sub-boss reports InteractionState 1 nearly the whole fight,
        -- so its death is never seen; the game's wave 11 came on RE-USED bodies (no spawn event), and boss waves skip the uncounted
        -- count below -> the counter stayed on 10 and the game's wave 12 was counted as "11". The game only sends its next phase
        -- once the boss is dead, so: in the SUB-boss wave, 2+ uncounted living enemies (same filter as below), seen on two passes,
        -- 20 s+ after the boss wave was counted, ARE the next wave -> counted now (players and autotest; never the final boss wave).
        if isBossWave and w < WAVES_TO_WIN and rlForceBatch and os.clock() - (rlLastWaveAt or os.clock()) >= 20 then
            local strag, since = {}, (rlLastWaveAt or 0) - 1
            for a, c in pairs(rlRegistry or {}) do
                if valid(c) and rlHid(c) ~= true and not rlIsDeadNow(c) and not (rlWaveSet and rlWaveSet[a]) and not (rlCarry and rlCarry[a])
                   and rlRecountable(a) and not (rlBossActor == c) and not bossDef(c) and not (bossBodies and bossBodies[a])
                   and (function()
                       local is = try(function() return c.InteractionState end)
                       if is == 0 then return valid(try(function() return c.Controller end)) == true end
                       local s = rlLimboSince and rlLimboSince[a]
                       return type(is) == "number" and s ~= nil and os.clock() - s < 15
                   end)()
                   and not (rlPickedAt and rlPickedAt[a] and rlPickedAt[a] > since)
                   and rlIsMobBody and rlIsMobBody(c) and not className(c):find("^CH_M_NA_14_")
                   and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                    strag[#strag + 1] = c
                end
            end
            if #strag >= 2 then
                rlBossNextSeen = (rlBossNextSeen or 0) + 1
                if rlBossNextSeen >= 2 then
                    rlBossNextSeen = 0
                    local names = {}
                    for _, c in ipairs(strag) do names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) end
                    log(string.format("WAVE WATCHDOG: boss wave %d - %d uncounted enemies up %.0f s after the boss came (%s) = the game's next wave, the boss is down -> counted as the next wave", w, #strag, os.clock() - (rlLastWaveAt or os.clock()), table.concat(names, ", ")))
                    rlForceBatch(strag)
                    return
                end
            else rlBossNextSeen = 0 end
        end
        if not isBossWave and #rlAliveWaveBodies() == 0 and rlForceBatch then
            local strag, since = {}, (rlLastWaveAt or 0) - 1
            for a, c in pairs(rlRegistry or {}) do
                if valid(c) and rlHid(c) ~= true and not rlIsDeadNow(c) and not (rlWaveSet and rlWaveSet[a]) and not (rlCarry and rlCarry[a])
                   and rlRecountable(a)   -- (lua280 B1-d) a survivor of the last wave standing around is not the next wave
                   and (function()   -- (lua277i) no downed leftovers; (lua279d, active test 4 13:52-13:54 "second / third round, no wave change":
                       -- the restarted phase sent the wave-8 ambush types again, arriving UNAWARE = InteractionState 1, so they were never
                       -- counted) players: a body that went unaware less than 15 s ago (a fresh arrival) counts; long-stuck / downed ones don't
                       local is = try(function() return c.InteractionState end)
                       if is == 0 then return not (rlLimboSeenAt and rlLimboSeenAt[a] and os.clock() - rlLimboSeenAt[a] < 30) end
                       local since = rlLimboSince and rlLimboSince[a]
                       -- (lua316, laptop grind 18:45) the autotest too, for a RE-USED body (counted in an earlier wave, pooled since - rlRecountable
                       -- above) that went unaware 5 s+ after this wave was counted and was never adopted (stress74 launch 3 18:30:10: wave 14 came
                       -- as 3 re-used bodies in IS 1, never counted -> 3 kicks + resync = 110 s gap). The autotest's own kills leave never-counted
                       -- game-placed bodies in IS 1 for ~20 s (corpses) - those have no pick stamp and stay excluded.
                       if AUTOTEST and not (since ~= nil and since > (rlWaveCountedAt or 0) + 5 and not (rlAdopted and rlAdopted[a]) and rlPickedAt and rlPickedAt[a]) then return false end
                       return type(is) == "number" and since ~= nil and os.clock() - since < 15
                   end)()
                   and not (rlPickedAt and rlPickedAt[a] and rlPickedAt[a] > since) and not (rlBossActor == c)
                   and rlIsMobBody and rlIsMobBody(c) and not className(c):find("^CH_M_NA_14_")
                   and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                    strag[#strag + 1] = c
                end
            end
            if #strag > 0 then
                wdStragAt = wdStragAt or os.clock(); wdT0 = os.clock()
                if os.clock() - wdStragAt >= 2 then        -- (lua254) 2 s grace (was 5 s)
                    local names = {}
                    for _, c in ipairs(strag) do names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) end
                    log(string.format("WAVE WATCHDOG: wave %d is down but %d uncounted enemies are up (%s) -> counted as the next wave", w, #strag, table.concat(names, ", ")))
                    wdStragAt = nil
                    rlForceBatch(strag)
                end
                return
            end
            wdStragAt = nil
        end
        if AUTOTEST or RL_NATIVE_PHASES then return end -- native phase events own player progression
        for _, B in ipairs(BOSSES) do if w == B.wave - 1 or w == B.wave then return end end
        -- (lua188, playtest 18:04 / 17:19: stuck after wave 18 - "eventually enemies spawned in but it never rolled into
        -- wave 19"): the game re-used wave 18's own (dead) bodies for wave 19 without any new-character or new-controller
        -- event, so no batch ever ran and they were never counted. Any visible living body whose spawn row belongs to a
        -- LATER wave now arms the batch (cheap: the known bodies only, every 3 s).
        local later = 0
        for _, c in pairs(rlRegistry or {}) do
            if valid(c) and rlHid(c) ~= true and not rlIsDeadNow(c) then
                local sw = rlSpawnWaveOf and rlSpawnWaveOf(c)
                if sw and sw > w then later = later + 1 end
            end
        end
        if later > 0 and rlArmBatch then
            wdLaterLogs = (wdLaterLogs or 0) + 1
            if wdLaterLogs <= 5 then log(string.format("WAVE WATCHDOG: %d enemies of a later wave are up but wave %d was never counted -> batch armed", later, w + 1)) end
            pcall(rlArmBatch)
        end
        if #rlAliveWaveBodies() > 0 or rlGamePausedNow then wdT0 = os.clock(); return end   -- (lua172) paused time doesn't count
        -- (lua280 B1-e / R4) the empty-arena clock also restarts while anything the game may still be waiting for is up: a live
        -- uncounted enemy, a limbo body (IS 1 + controller), a retired body that is alive and NOT in the game's pool (hidden alive =
        -- the 2-min gaps of test 3: shown again, STALL unhide), or any batch in the last 5 s
        local blockers = 0
        for a, c in pairs(rlRegistry or {}) do
            local cnB = valid(c) and className(c) or ""
            if cnB ~= "" and not (bossBodies and bossBodies[a]) and isEnemyClass(cnB) and not cnB:find("^CH_M_NA_14_")
               and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M then
                if rlRetired and rlRetired[a] and try(function() return c.bCharacterHiddenInGame end) ~= true
                   and try(function() return c.InteractionState end) == 0 and valid(try(function() return c.Controller end)) then
                    -- (lua280 G1) a retired body that is alive (IS 0 + AI controller) and NOT in the game's pool is a blocker but is
                    -- NOT un-retired here (no un-hide / teleport from inside this census): the retire watch shows it again after two
                    -- of its own checks (2-4 s, rlRetAliveSeen). In a player run only corpses / tentacles are retired (rlSweepTentacles),
                    -- so this is lua169's "corpse handed to a new wave before it reports alive". Logged once per body.
                    blockers = blockers + 1
                    rlStallBlockLogged = rlStallBlockLogged or {}
                    if not rlStallBlockLogged[a] then rlStallBlockLogged[a] = true; log("STALL blocker: a retired body is alive and not in the game's pool (" .. cnB .. ") - left to the retire watch") end
                elseif rlHid(c) ~= true and not rlIsDeadNow(c) then blockers = blockers + 1 end
            end
        end
        if blockers > 0 or os.clock() - (rlLastBatchAt or -100) < 5 then wdT0 = os.clock(); return end
        -- (lua280 B1-e / C2) counter 8 / 18: the game is at its Next=None phase waiting for the mod = the counter is one behind.
        -- WAVE SKIP (banner + counter + boss gate), never a kick (test 4 13:52:41 / 13:53:59 re-sent the ambush wave twice).
        local skipTo = nil
        for _, B in ipairs(BOSSES) do if w == B.wave - 2 then skipTo = B.wave - 1 end end
        if skipTo then
            -- (lua280 G4) the logs can't separate "counter right at 8, the game's chain is slow" (test 3: wave 9 came by itself 88 s
            -- after hidden living bodies) from "counter one behind" (test 4). Two steps, keyed on what the mod saw since the count:
            -- nothing arrived at all (no constructed / counted batch, no never-picked body appearing) -> ONE kick of RL_Phase_w; a
            -- re-sent wave is counted as wave w+1 by the normal batch (one banner, one repeat round at worst, boss after). Arrivals
            -- were seen, or the kick already went out and the arena is empty again 30 s later -> WAVE SKIP. Never a second kick.
            if os.clock() - wdT0 > (RL_SKIP_S or 30) and rlSkipToWave then
                wdT0 = os.clock()
                local arrivals = (rlLastArrivalAt or -1) > (rlWaveCountedAt or 0) + 1   -- (lua290) game arrivals only (was rlLastBatchAt)
                if not arrivals and wdTries < 1 then
                    wdTries = wdTries + 1
                    local ph = rlPh(string.format("RL_Phase_%03d", w))
                    local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
                    log(string.format("WAVE WATCHDOG: arena empty for %d s at counter %d and nothing arrived since wave %d was counted -> phase %s once (%s); a re-sent wave is counted as wave %d, else WAVE SKIP in %d s", RL_SKIP_S or 30, w, w, ph, tostring(ok), skipTo, RL_SKIP_S or 30))
                    for _, ms in ipairs({ 3000, 6000 }) do   -- a kick re-uses pooled bodies (no spawn event): look for them
                        ExecuteWithDelay(ms, function() ExecuteInGameThread(function()
                            if wave == w and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end
                        end) end)
                    end
                else
                    rlSkipToWave(skipTo, string.format("arena empty for %d s at counter %d (%s): the game is waiting at its boss-prelude phase", RL_SKIP_S or 30, w, arrivals and "arrivals were seen after the count" or "the one kick sent nothing"))
                end
            end
            return
        end
        if os.clock() - wdT0 > RL_WAVE_STALL_S and wdTries < 1 then   -- (lua280) players: ONE kick (was 3)
            wdTries = wdTries + 1; wdT0 = os.clock()
            local ph = rlPh(string.format("RL_Phase_%03d", w))
            local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
            log(string.format("WAVE WATCHDOG: wave %d has been empty for %d s with nothing hidden-alive or in limbo -> next phase %s started (%s) (%d/1)", w, RL_WAVE_STALL_S, ph, tostring(ok), wdTries))
            local left = {}
            for ad, c in pairs(rlRegistry or {}) do
                if valid(c) and try(function() return c.InteractionState end) == 0 and rlHid(c) ~= true then
                    left[#left + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", ""))
                end
            end
            log("WAVE WATCHDOG: still standing in the arena: " .. (#left > 0 and table.concat(left, ", ") or "nothing"))
        end
    end) end)
    ExecuteWithDelay(3000, rlWaveWatch)
end
ExecuteWithDelay(8000, rlWaveWatch)
-- AUTO-TEST (v17.8): only when Mods\RoguelikeMode\autotest.txt exists. Plays a run by itself:
-- kills every wave (data row RL_AE_KillMobs), tests the restock at wave 4, kills Eve once at wave 12 (to test
-- death + Revive), then carries on to wave 20. Everything it does is logged with "AUTOTEST".
-------------------------------------------------------------------------------
local function autotestOn()
    local dir = ann and ann.dir and ann.dir():gsub("\\Announcer$", "")
    if not dir then return false end
    local f = io.open(dir .. "\\autotest.txt", "r")
    if f then
        local txt = f:read("*l") or ""; f:close()      -- (v20.1) only the first line: the help text below it says "full" too
        local fp = io.open(dir .. "\\autotest_plus.txt", "r")   -- (lua468) extra keywords, not part of the harness's checked autotest.txt
        if fp then local plus = fp:read("*l") or ""; fp:close(); if plus ~= "" then txt = txt .. " " .. plus; log("AUTOTEST: + autotest_plus.txt '" .. plus .. "'") end end
        if txt:find("bosscycle") then AT_BOSSCYCLE = true; log("AUTOTEST: BOSS CYCLE - every boss of D1-D5 and Omega in turn (lua468)") end
        if txt:lower():find("^%s*off") then return false end      -- "off" in the file = auto-test disabled
        if txt:find("full") then atDeathDoneGlobal = true; log("AUTOTEST: full-run mode (no death test)") end
        if txt:find("slowboss") then AT_SLOWBOSS = true; log("AUTOTEST: bosses are left alive for 12 s") end
        -- (lua161) teleporting Eve / pulling enemies preceded all three autotest crashes on 10-17 (players never do it)
        AT_TELEPORT = txt:find("noteleport") == nil;   -- (lua165) back on by default: the crash was the pool flag (lua163), and without pulls the auto-test can't finish waves with Revenants
        log("AUTOTEST: teleports " .. (AT_TELEPORT and "ON" or "OFF"))
        if txt:find("count") then AUTOTEST_COUNTS = true; log("AUTOTEST: wins COUNT towards unlocks (unlock stress test)") end   -- (lua132)
        if txt:find("omega") then AT_OMEGA = true; log("AUTOTEST: OMEGA ONLY (lua427)") end
        local tierN = tonumber(txt:match("tier(%d)"))   -- (lua453) a fixed difficulty for the loop
        if tierN and tierN >= 1 and tierN <= 5 then AT_TIER = tierN; log("AUTOTEST: difficulty " .. tierN .. " only (lua453)") end
        if txt:find("phase") and not txt:find("nophase") then AT_PHASE = true; RL_GIVEUP_S = 300; log("AUTOTEST: BOSS PHASE TEST - bosses are worn down with 10 % pulses (lua431)") end
        if txt:find("loop") then AUTOLOOP = true; log("AUTOTEST: loop mode - the title screen opens Survival Protocol on the next unfinished difficulty") end
        if txt:find("bosses") then rlBossTest = true; atDeathDoneGlobal = true; log("AUTOTEST: BOSS TEST mode (one boss per wave, observe -> 10% HP steps -> kill)") end
        return true
    end
    return false
end
AUTOTEST = false
function rlATOld() return AUTOTEST and not RL_NATIVE_PHASES end   -- (lua427) the old autotest machinery only without native phases
ExecuteWithDelay(2500, function() AUTOTEST = autotestOn(); if AUTOTEST then log("AUTOTEST is ON (autotest.txt found)") end end)
local atGen = 0
function rlStopAutotest() atGen = atGen + 1 end
local atRefillDone = false
local atDeathDone = false
-- (v19.1) boss test: every visible enemy near the arena is watched for 25 s (positions logged), then hit with
-- 10% HP steps (to walk it through its phase thresholds), then killed. Eve is healed throughout.
local function bossTestStart()
    atGen = atGen + 1
    local gen, cycle, step = atGen, 0, 0
    local state, stateAt = "wait", os.clock()
    local lastPos, done, current = {}, {}, {}
    -- any enemy-class body in the chamber that isn't hidden (bosses report state 3 while fighting, so no state check)
    local function visibleEnemies(onlyNew)
        local out = {}
        for a, c in pairs(registry) do
            if valid(c) and (not onlyNew or not done[a]) then
                local n = className(c)
                if n:find("^CH_M_") and not n:find("NA_901") and rlHid(c) ~= true then
                    local loc = c:K2_GetActorLocation()
                    if dist3d(loc, ARENA) < ARENA_RADIUS_M then out[#out + 1] = { c = c, a = a, loc = loc, n = n } end
                end
            end
        end
        return out
    end
    local function tick()
        if gen ~= atGen then return end
        ExecuteInGameThread(function()
            if gen ~= atGen then return end
            safe("boss test", function()
                rlRunZoneEvent(2, "SE_10_E_ActorEff_011")            -- keep Eve alive
                local fresh = visibleEnemies(true)
                local el = os.clock() - stateAt
                if state ~= "wait" and state ~= "observe" and #fresh > 0 then   -- next wave is here = last one died
                    log(string.format("BOSSTEST #%d: DONE (next wave spawned) after state %s %.0fs, step %d", cycle, state, el, step))
                    state = "wait"
                end
                if state == "wait" then
                    if #fresh > 0 then
                        cycle = cycle + 1; state, stateAt, step = "observe", os.clock(), 0
                        current = {}
                        local names = {}
                        for _, v in ipairs(fresh) do names[#names + 1] = v.n; done[v.a] = true; current[v.a] = v.c end
                        log(string.format("BOSSTEST #%d (wave %d) appeared: %s", cycle, bossWaveNow(), table.concat(names, ", ")))
                    end
                elseif state == "observe" then
                    for _, v in ipairs(fresh) do done[v.a] = true; current[v.a] = v.c end   -- (summons / late spawns join)
                    if math.floor(el) == 1 or math.floor(el) == 13 then      -- put Eve 8 m from the boss so it engages
                        safe("bosstest teleport", function()
                            for _, c in pairs(current) do
                                if valid(c) then
                                    local b = c:K2_GetActorLocation()
                                    local dx, dy = ARENA.X - b.X, ARENA.Y - b.Y
                                    local len = math.max(1, math.sqrt(dx * dx + dy * dy))
                                    local dest = { X = b.X + dx / len * 800, Y = b.Y + dy / len * 800, Z = b.Z + 50 }
                                    local pawn = getPawn()
                                    if pawn then pawn:K2_TeleportTo(dest, { Pitch = 0.0, Yaw = math.deg(math.atan(-dy, -dx)), Roll = 0.0 }) end
                                    log(string.format("BOSSTEST #%d: Eve placed 8 m from %s", cycle, className(c)))
                                    break
                                end
                            end
                        end)
                    end
                    if math.floor(el) % 5 == 0 then
                        local parts = {}
                        for a, c in pairs(current) do
                            if valid(c) then
                                local loc = c:K2_GetActorLocation()
                                local moved = lastPos[a] and dist3d(loc, lastPos[a]) or -1
                                lastPos[a] = loc
                                local pawn = getPawn()
                                parts[#parts + 1] = string.format("%s hid=%s d_spawn=%.1fm d_eve=%.1fm z=%.0f moved=%.1fm st=%s", className(c),
                                    tostring(rlHid(c)), dist3d(loc, SPAWN),
                                    pawn and dist3d(loc, pawn:K2_GetActorLocation()) or -1, loc.Z, moved,
                                    tostring(try(function() return c.CharacterObjectState end)))
                            end
                        end
                        log(string.format("BOSSTEST #%d t=%.0fs: %s", cycle, el, table.concat(parts, " | ")))
                    end
                    if el >= 25 then state, stateAt = "damage", os.clock() end
                elseif state == "damage" then
                    if el >= step * 3 then
                        step = step + 1
                        rlRunZoneEvent(2, "RL_AE_Dmg10")
                        log(string.format("BOSSTEST #%d damage step %d (10%%)", cycle, step))
                    end
                    if step >= 12 and el >= 36 then state, stateAt = "kill", os.clock() end
                elseif state == "kill" then
                    if math.floor(el) % 4 == 0 then rlRunZoneEvent(2, "RL_AE_KillMobs"); log(string.format("BOSSTEST #%d kill", cycle)) end
                    if el > 60 then log(string.format("BOSSTEST #%d: STUCK - no next wave 60 s after kill", cycle)); state, stateAt = "kill", os.clock() end
                end
            end)
            ExecuteWithDelay(1000, tick)
        end)
    end
    log("AUTOTEST: boss test loop started")
    ExecuteWithDelay(3000, tick)
end

function autotestStart()
    if not AUTOTEST then return end
    if rlBossTest then return bossTestStart() end
    atGen = atGen + 1
    local gen = atGen
    log("AUTOTEST: run started, kill loop begins in 15 s")
    -- (lua150) full-run tests: Eve stood still and died to D5 / Omega bosses (waves 16-20), so the boss and victory
    -- paths went untested; in full mode she is healed to full twice a second
    if atDeathDoneGlobal then
        local function keepAlive()
            if gen ~= atGen or not rlRunActive or rlRunOver then return end
            ExecuteInGameThread(function() pcall(function() rlRunZoneEvent(2, "SE_10_E_ActorEff_011") end) end)
            ExecuteWithDelay(500, keepAlive)
        end
        ExecuteWithDelay(15000, keepAlive)
    end
    local atStartT = os.clock(); atStuck0Logged = nil
    local function tick()
        if gen ~= atGen then return end
        ExecuteInGameThread(function()
            if gen ~= atGen then return end
            safe("autotest", function()
                local w = bossWaveNow()
                if runOver or rlVictory then return end      -- (v18.9) nothing to kill on the results screen
                -- (lua276, overnight: the 23:21 and 23:55 freezes both had this tick as the last Lua block, 2-6 s after a big
                -- wave arrived - kill pulses / Eve teleports / pulls while the game was still placing, revealing and waking
                -- the new bodies). Hands off for 3 s after a wave is counted.
                if os.clock() - (rlLastWaveAt or -100) < 3 then
                    rlCrumb("autotest wait (wave just arrived)")
                    return
                end
                rlCrumb("autotest tick w" .. tostring(w))
                -- (lua310, laptop grind 09:20) a run with no counted wave for 6 min is lost: ask the harness for a fresh game
                -- (stress73 relaunches on the phrase below; every 0x71b7df crash today came 8-12 min into a stuck wave)
                if AUTOLOOP and w >= 1 and rlRunActive and not rlRunOver and not atGiveUpLoad and os.clock() - (rlWaveCountedAt or os.clock()) > (RL_GIVEUP_S or 150) then   -- (lua378) was 360 s
                    atGiveUpLoad = rlLoadCount or 0
                    log(string.format("AUTOTEST GIVE-UP: no wave counted for %d s at wave %d -> asking the harness for a fresh game (stress73 relaunches on: old arena is still in memory)", math.floor(os.clock() - (rlWaveCountedAt or os.clock())), w))
                    pcall(function()
                        local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\restart_request.txt", "w")
                        if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. " autotest give-up at wave " .. tostring(w) .. "\n"); f:close() end
                    end)
                end
                if atDeathDoneGlobal then atDeathDone = true end
                -- (lua133) loop test: wave 1 never counted (Eve waited at the door, the first enemy stood idle in the
                -- middle): after 25 s with no wave, take Eve into the arena / to the nearest enemy and start killing
                local stuck0 = (w < 1) and AUTOLOOP and (os.clock() - atStartT > 25)
                if stuck0 and not atStuck0Logged then atStuck0Logged = true; log("AUTOTEST: no wave counted 25 s after the run started -> Eve into the arena, kill pulses on") end
                if w >= 1 or stuck0 then
                    if w >= 4 and not atRefillDone then
                        atRefillDone = true
                        log("AUTOTEST: restock test at wave " .. w)
                        refillSupplies("AUTOTEST", true)
                    end
                    if w >= 8 and not atDeathDone then
                        if not atDeathLogged then atDeathLogged = true; log("AUTOTEST: wave " .. w .. " - no more kills, letting the enemies win (death test)") end
                        return
                    end
                    -- (v20.1) KillMobs works around Eve; an idle Eve gets shoved out of the chamber by the
                    -- crowd, so put her back 8 m in front of the spawn point when she drifts
                    safe("autotest recentre", function()
                        -- (v21) KillMobs only reaches enemies near Eve: every 3rd tick put her 4 m from the nearest
                        -- live enemy in the chamber (wanderers otherwise stall the wave); else keep her near the spawn
                        local pawn = getPawn(); if not pawn then return end
                        if w <= 1 and not stuck0 then return end                -- (the intro sequence plays around wave 1: hands off)
                        if AT_PHASE and rlBossActor and valid(rlBossActor) and not rlIsDeadNow(rlBossActor) then return end   -- (lua440) Eve stays put during a boss fight
                        atTick = (atTick or 0) + 1
                        local here, best, bd = pawn:K2_GetActorLocation(), nil, 1e9
                        if atTick % 3 == 0 then
                            for _, c in pairs(registry) do
                                if valid(c) and rlHid(c) ~= true
                                   and not className(c):find("^CH_M_NA_14_") then
                                    local l = c:K2_GetActorLocation()
                                    local da = dist3d(l, ARENA)
                                    if da < ARENA_RADIUS_M and math.abs(l.Z - here.Z) < 300 then   -- (lua111) never an enemy under the floor
                                        local d = dist3d(l, here)
                                        if d > 12 and d < bd then best, bd = l, d end
                                    end
                                end
                            end
                        end
                        local target = best
                        if not target and dist3d(here, SPAWN) > 15 then target = SPAWN end
                        if target and (AT_TELEPORT or not best) then   -- (lua162) the walk-in to the spawn point stays; jumps to far enemies need "teleport"
                            local dx, dy = ARENA.X - target.X, ARENA.Y - target.Y
                            local len = math.max(1, math.sqrt(dx * dx + dy * dy))
                            local off = best and 400 or 800
                            rlCrumb(string.format("autotest Eve teleport to %.0f %.0f %.0f from %.0f %.0f %.0f (%s)", target.X, target.Y, target.Z, here.X, here.Y, here.Z, best and "far enemy" or "spawn"))   -- (lua276) (lua316d, laptop grind 20:05) target
                            pawn:K2_TeleportTo({ X = target.X + dx / len * off, Y = target.Y + dy / len * off, Z = math.max(target.Z, here.Z) + 50 },
                                { Pitch = 0.0, Yaw = math.deg(math.atan(-dy, -dx)), Roll = 0.0 })
                            log(string.format("AUTOTEST: Eve moved %s", best and string.format("next to a far enemy (%.0f m away)", bd) or "back to the spawn point"))
                        end
                    end)
                    -- (v23.2) a wave still alive after 30 s (an enemy stuck up on a ledge / out of reach - wave 19 stalled
                    -- this way twice): bring the stragglers to Eve instead
                    if atWaveSeen ~= w then atWaveSeen, atWaveT0 = w, os.clock() end
                    -- (lua316, laptop grind 18:45) the census clock runs from the wave COUNT (was the first autotest tick, ~4 s later) and needs the arena empty 3 s
                    if #rlAliveWaveBodies() > 0 or #rlLiveMobsInArena() > 0 then atEmptyAt = nil elseif atEmptyWave ~= w or not atEmptyAt then atEmptyAt = os.clock() end
                    atEmptyWave = w
                    -- (v26b) "slowboss" in autotest.txt: leave a boss alive for 12 s so its entrance can be watched
                    if AT_SLOWBOSS and rlBoss and os.clock() - (atWaveT0 or 0) < 12 then return end
                    -- (lua114) wave 18 stalled for 2 min with nothing alive in it: list every visible body once
                    if os.clock() - math.min(atWaveT0 or 0, rlWaveCountedAt or atWaveT0 or 0) > 20 and atEmptyAt and os.clock() - atEmptyAt >= 3 and #rlAliveWaveBodies() == 0 and #rlLiveMobsInArena() == 0 and atCensusWave ~= w then   -- (lua316, laptop grind 18:45)   -- (lua149) 20 s; (lua278 P4) uncounted live enemies hold it too
                        atCensusWave = w
                        rlStallWaveNow = w   -- (lua308) live list every 3 s while this wave is stalled
                        safe("stall census", function()
                            local pawn = getPawn(); local here = pawn and pawn:K2_GetActorLocation()
                            local parts = {}
                            for a, c in pairs(registry) do
                                if valid(c) then
                                    local h = rlHid(c)
                                    local st = try(function() return c.CharacterObjectState end)
                                    local l = try(function() return c:K2_GetActorLocation() end)
                                    if h ~= true or bossDef(c) then
                                        parts[#parts + 1] = string.format("%s h=%s s=%s d=%s boss=%s", className(c):gsub("_Blueprint_C$", ""), tostring(h), tostring(st),
                                            (l and here) and string.format("%.0fm", dist3d(l, here)) or "?", tostring(bossBodies[a] ~= nil))
                                    end
                                end
                            end
                            log("STALL wave " .. w .. " after 20 s, nothing alive in the wave; bodies: " .. table.concat(parts, " | "):sub(1, 1500))
                            -- (lua269, laptop overnight 10-22: 7 of 13 launches stalled on a lone NA_17 / NA_09 / NA_18 / NA_40 at
                            -- wave 7-8; the census above listed NO bodies, then the pull moved the enemy 4 times and lost it again)
                            -- full state of every enemy body in the arena, hidden ones included, now and every 10 s while stalled
                            if rlStallDiag then pcall(rlStallDiag, w, "census") end
                            local wd = w
                            for k = 1, 8 do
                                ExecuteWithDelay(k * 10000, function() ExecuteInGameThread(function()
                                    if wave ~= wd or not rlRunActive or rlRunOver then return end
                                    if rlStallDiag then pcall(rlStallDiag, wd, "+" .. (k * 10) .. "s") end
                                end) end)
                            end
                            -- (lua137) wave 8 stalled twice with only summoned floor tentacles (CH_M_NA_14) still alive
                            -- next to Eve: when they come as part of a wave the game waits for them, and the auto-test's
                            -- kill effect doesn't affect them (a player cuts them down). Remove them for the test.
                            local n = 0
                            for a, c in pairs(registry) do
                                if valid(c) and className(c):find("^CH_M_NA_14_") and rlHid(c) ~= true
                                   and try(function() return c.InteractionState end) == 0 then
                                    local l = try(function() return c:K2_GetActorLocation() end)
                                    if l and dist3d(l, ARENA) < ARENA_RADIUS_M then
                                        n = n + 1
                                        pcall(rlRetireBody, c)      -- (lua164) was K2_DestroyActor: a destroyed body with a live game reference is the 10-17 crash
                                    end
                                end
                            end
                            log(string.format("STALL recovery: %d live floor tentacles removed", n))
                            -- (lua378) live bodies outside the counted wave still in the arena hold the game's phase: force kill them
                            local nk = 0
                            for a, c in pairs(registry) do
                                if valid(c) and rlHid(c) ~= true and not bossBodies[a] and c ~= rlBossActor and not rlIsDeadNow(c)
                                   and isEnemyClass(className(c) or "") and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) < ARENA_RADIUS_M then
                                    nk = nk + 1; pcall(rlForceKill, c, "stall")
                                end
                            end
                            if nk > 0 then log(string.format("STALL recovery: %d live bodies force-killed", nk)) end
                            if RL_NATIVE_PHASES then log(string.format("STALL wave %d: native phases - the autotest starts no phase (lua427)", w)); return end
                            -- (lua148) wave 8 stalled again with the tentacles gone: if the next wave still hasn't come
                            -- 15 s later, start its phase ourselves (data: wave w = phase RL_Phase_(w-1))
                            local w0 = w
                            -- (lua363) a known merge phase: resync at once instead of 2 kicks of a phase the game already played (~35 s)
                            if (rlMergeCount[rlPhaseKey(w0)] or 0) >= 1 and not rlIsBossWave(w0) then
                                if rlFastResync(w0, "stall on a known merge phase: the game's wave " .. (w0 + 1) .. " came merged into wave " .. w0) then
                                    rlNoteMerge(w0); log(string.format("STALL wave %d: known merge phase -> resynced at once", w0)); return
                                end
                            end
                            -- (lua270) up to 3 kicks, 6 s / 31 s / 56 s after the census (one kick was not always enough)
                            -- (lua316, laptop grind 18:45) first kick after 1 s (was 6 s); 2 kicks 13 s apart (was 3 kicks 25 s apart) and the
                            -- resync 12 s after the 2nd (was 25 s): stress74 launches 3 + 4, a kick that brings nothing means the game's next wave
                            -- already came merged (3 kicks + resync = 107 / 113 s gaps; a kick that works brings the wave within ~3 s)
                            for kk = 1, 2 do
                                ExecuteWithDelay(1000 + (kk - 1) * 13000, function() ExecuteInGameThread(function() safe("stall phase kick", function()
                                    if wave ~= w0 or not rlRunActive or rlRunOver then return end
                                    local liveK = rlLiveMobsInArena()      -- (lua278 P4) re-checked at kick time, not only at the census
                                    if #liveK > 0 then
                                        log(string.format("STALL kick %d/2 for wave %d SKIPPED: %d live enemies in the arena (%s)", kk, w0, #liveK, rlNamesOf(liveK)))
                                        return
                                    end
                                    if rlForceLiveRefresh then rlForceLiveRefresh() end   -- (lua306, laptop grind 06:20) a kick re-uses / frees pooled bodies
                                    local ph = rlPh(string.format("RL_Phase_%03d", w0))
                                    local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
                                    if rlNoteKick then rlNoteKick(w0, "stall kick") end   -- (lua316c, laptop grind 19:50)
                                    log("STALL recovery: wave " .. w0 .. " still not over -> next phase " .. ph .. " started (" .. tostring(ok) .. ") (" .. kk .. "/2)")
                                    -- (lua308, laptop grind 07:20) 3 kicks re-ran a phase the game already played: the counter is one behind -> resync
                                    if kk == 2 and AUTOTEST then   -- (lua316) after the 2nd kick, 12 s
                                        ExecuteWithDelay(12000, function() ExecuteInGameThread(function() safe("stall resync", function()
                                            if wave ~= w0 or not rlRunActive or rlRunOver then return end
                                            if #rlLiveMobsInArena() > 0 then log(string.format("STALL resync for wave %d SKIPPED: live enemies in the arena", w0)); return end
                                            local nw = w0 + 1
                                            if nw > WAVES_TO_WIN then return end
                                            for _, B in ipairs(BOSSES) do if nw == B.wave then log(string.format("STALL resync for wave %d SKIPPED: wave %d is a boss wave (counted when the boss arrives)", w0, nw)); return end end   -- (lua310)
                                            local bossish = false
                                            for _, B in ipairs(BOSSES) do if nw == B.wave or nw == B.wave - 1 then bossish = true end end
                                            if rlForceLiveRefresh then rlForceLiveRefresh() end
                                            if not rlSkipToWave(nw, "stall resync: 2 kicks re-ran phase " .. string.format("%03d", w0) .. ", the game's next wave came merged into wave " .. w0) then return end
                                            if not bossish then
                                                local ph2 = rlPh(string.format("RL_Phase_%03d", nw))
                                                local ok2 = rlRunZoneEvent(rlPhaseType or 22, ph2)
                                                log(string.format("STALL resync: counter %d -> %d, next phase %s started (%s)", w0, nw, ph2, tostring(ok2)))
                                                -- (lua316, laptop grind 19:30) the skipped wave has no bodies and this phase IS wave nw + 1: its arrivals must be counted
                                                -- as a new wave, not folded into the empty wave nw by the RL_SUBBATCH_S rule (stress74b launch 1, D2: after the
                                                -- resync 10 -> 11 the phase-011 arrivals became "the rest of wave 11", wave 11 then stalled again -> 121 s gap)
                                                rlWaveCountedAt = os.clock() - (RL_SUBBATCH_S or 12) - 1
                                                for _, ms in ipairs({ 3000, 6000 }) do
                                                    ExecuteWithDelay(ms, function() ExecuteInGameThread(function()
                                                        if wave == nw and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end
                                                    end) end)
                                                end
                                            else
                                                log(string.format("STALL resync: counter %d -> %d (boss gate takes over)", w0, nw))
                                            end
                                        end) end) end)
                                    end
                                    -- (lua270) the kick re-uses pooled bodies (no spawn event): look for them 3 s and 6 s later
                                    for _, ms in ipairs({ 3000, 6000 }) do
                                        ExecuteWithDelay(ms, function() ExecuteInGameThread(function()
                                            if wave == w0 and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end
                                        end) end)
                                    end
                                end) end) end)
                            end
                        end)
                    end
                    -- (lua256) adopted (uncounted) bodies are pulled after 8 s, not 30
                    local hasAdopted = false
                    for _, rec in pairs(rlAdopted or {}) do if valid(rec.c) and not rlBodyDead(rec.c) and rlHid(rec.c) ~= true then hasAdopted = true; break end end
                    local atPreBoss = false
                    for _, B in ipairs(BOSSES) do if w == B.wave - 1 then atPreBoss = true end end
                    if AT_TELEPORT and (os.clock() - math.min(atWaveT0 or 0, rlWaveCountedAt or atWaveT0 or 0) > (atPreBoss and 5 or 15) or (hasAdopted and os.clock() - (atWaveT0 or 0) > 8)) then   -- (lua316d, laptop grind 20:05) 20 s from the count (was 30 s from the first tick) (lua316e, laptop grind 20:18) 15 s
                        safe("autotest pull", function()
                            rlCrumb("autotest pull")   -- (lua276)
                            local pawn = getPawn(); if not pawn then return end
                            local here = pawn:K2_GetActorLocation()
                            local pullList = rlAliveWaveBodies()
                            -- (lua256) adopted bodies too (the 30 s wave-19 stall: an uncounted NA_41 nobody pulled)
                            for a, rec in pairs(rlAdopted or {}) do
                                local c = rec.c
                                if valid(c) and c:IsValid() and not rlBodyDead(c) and rlHid(c) ~= true then pullList[#pullList + 1] = c else rlAdopted[a] = nil end
                            end
                            -- (lua349) uncounted live enemies too (crawlers holding the boss gate)
                            do
                                local inL = {}
                                for _, c in ipairs(pullList) do local ad0 = try(function() return c:GetAddress() end); if ad0 then inL[ad0] = true end end
                                for _, c in ipairs(rlLiveMobsInArena() or {}) do
                                    local ad0 = try(function() return c:GetAddress() end)
                                    if ad0 and not inL[ad0] then inL[ad0] = true; pullList[#pullList + 1] = c end
                                end
                            end
                            if AT_PHASE then   -- (lua435) the phase test leaves boss bodies where they are
                                local keep = {}
                                for _, c in ipairs(pullList) do
                                    local ad0 = try(function() return c:GetAddress() end)
                                    if not (ad0 and bossBodies[ad0]) and c ~= rlBossActor and not bossDef(c, w) then keep[#keep + 1] = c end
                                end
                                pullList = keep
                            end
                            for i, c in ipairs(pullList) do
                                -- (v27) the auto-test's kill effect can't kill some bodies (a Revenant NA_41 stalled wave
                                -- 19 twice): after 6 pulls, retire it so the test can go on (players kill it themselves)
                                local ad = c:GetAddress()
                                atPulls = atPulls or {}; atPulls[ad] = (atPulls[ad] or 0) + 1
                                if atPulls[ad] > 2 then   -- (lua316e, laptop grind 20:18) 2 rounds (lua316d: 3) (lua316d, laptop grind 20:05) was 6 (a body next to Eve that 3 kill ticks didn't take won't die)
                                    -- (lua234) the old inline retire threw "UFunction expected 2 parameters" every time (10-18 runs):
                                    -- use the mod's own retire, which the victory sweep uses
                                    if not (rlForceKill and rlForceKill(c, "autotest unkillable")) then safe("autotest retire", function() rlRetireBody(c) end) end   -- (lua378) killed if possible, else retired
                                    log("AUTOTEST: unkillable " .. className(c) .. " -> force kill / retire")
                                end
                                local a = i * 1.3
                                rlMoveActor(c, { X = here.X + math.cos(a) * 300, Y = here.Y + math.sin(a) * 300, Z = here.Z + 60 }, 0.0, "autotest pull")
                                log("AUTOTEST: pulled stuck " .. className(c) .. " next to Eve (pull " .. atPulls[ad] .. ") " .. rlBodyState(c))   -- (lua269) state per pull
                            end
                        end)
                    end
                    if AT_PHASE and rlBossPhaseTick and rlBossPhaseTick(w) then return end   -- (lua431) boss phase test owns boss waves
                    log("AUTOTEST: kill wave " .. w)
                    rlCrumb("autotest kill pulse")   -- (lua276)
                    rlRunZoneEvent(2, "RL_AE_KillMobs")
                    -- (lua128, user: the kill doesn't affect some enemies) one pulse takes 100% of max HP, but shields /
                    -- damage reduction (robots, NA_41) soak it: 4 more pulses 0.25 s apart
                    for k = 1, 4 do
                        ExecuteWithDelay(k * 250, function() ExecuteInGameThread(function() safe("autotest kill pulse", function()
                            if rlRunActive and not rlRunOver and bossWaveNow() == w then rlRunZoneEvent(2, "RL_AE_KillMobs"); if atDeathDone then rlRunZoneEvent(2, "SE_10_E_ActorEff_011") end end   -- (lua478) not into the next wave
                        end) end) end)
                    end
                    if atDeathDone then rlRunZoneEvent(2, "SE_10_E_ActorEff_011") end   -- keep Eve alive for the full run
                end
            end)
            ExecuteWithDelay(2500, tick)   -- (lua374) was 5 s: waves come every ~10 s, the bodies must be down before the next one
        end)
    end
    ExecuteWithDelay(15000, tick)
end

log("v22.0 wave manager loaded (main lua280, arena-only). Ctrl+F8 census, Ctrl+F9 stats")

-- (lua83) diagnostics: Ctrl+F10 logs how the Ears accessory component is attached (for fitting accessories)
pcall(function()
    RegisterKeyBind(Key.F10, {ModifierKey.CONTROL}, function()
        ExecuteInGameThread(function()
            local ok, err = pcall(function()
                local ch = FindFirstOf("CH_P_EVE_01_Blueprint_C")
                if not ch or not ch:IsValid() then print("[RL-ACC] no Eve") return end
                local function v3(v) return string.format("(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z) end
                local function r3(r) return string.format("(P %.1f Y %.1f R %.1f)", r.Pitch, r.Yaw, r.Roll) end
                print("[RL-ACC] actor " .. v3(ch:K2_GetActorLocation()) .. " rot " .. r3(ch:K2_GetActorRotation()))
                for _, nm in ipairs({"Body", "Head", "Ears", "Hair", "Mesh"}) do
                    local okc, c = pcall(function() return ch[nm] end)
                    if okc and c and c:IsValid() then
                        local par = c:GetAttachParent()
                        local pn = (par and par:IsValid()) and par:GetFName():ToString() or "none"
                        local sock = c:GetAttachSocketName():ToString()
                        local mp = "?"
                        pcall(function() local m = c.MasterPoseComponent; mp = (m and m:IsValid()) and m:GetFName():ToString() or "none" end)
                        print(string.format("[RL-ACC] %s: parent %s socket %s masterpose %s loc %s rot %s relloc %s relrot %s", nm, pn, sock, mp,
                            v3(c:K2_GetComponentLocation()), r3(c:K2_GetComponentRotation()), v3(c.RelativeLocation), r3(c.RelativeRotation)))
                    end
                end
                local okb, body = pcall(function() return ch.Mesh end)
                if okb and body and body:IsValid() then
                    local hn = FName("Bip001-Head")
                    print("[RL-ACC] head bone " .. v3(body:GetSocketLocation(hn)) .. " rot " .. r3(body:GetSocketRotation(hn)))
                    pcall(function()
                        local t = body:GetSocketTransform(hn, 2)
                        print(string.format("[RL-ACC] head bone component-space T %s Q (%.4f %.4f %.4f %.4f)", v3(t.Translation), t.Rotation.X, t.Rotation.Y, t.Rotation.Z, t.Rotation.W))
                    end)
                    pcall(function() print("[RL-ACC] body comp " .. v3(body:K2_GetComponentLocation()) .. " rot " .. r3(body:K2_GetComponentRotation())) end)
                end
                local oke, ears = pcall(function() return ch.Ears end)
                if oke and ears and ears:IsValid() then
                    local hn = FName("Bip001-Head")
                    pcall(function() print("[RL-ACC] ears own head bone " .. v3(ears:GetSocketLocation(hn)) .. " rot " .. r3(ears:GetSocketRotation(hn))) end)
                end
            end)
            if not ok then print("[RL-ACC] error " .. tostring(err)) end
        end)
    end)
end)


-------------------------------------------------------------------------------
-- (lua132) UNLOCK STRESS TEST: autotest.txt "full count loop". Wins count towards unlocks; on the title screen the
-- script opens Survival Protocol by itself with the lowest difficulty whose row is not complete selected. (The start
-- popup is opened with Enter by the tester; the auto start then confirms it.)
-------------------------------------------------------------------------------
AUTOTEST_COUNTS = AUTOTEST_COUNTS or false
AUTOLOOP = AUTOLOOP or false
-- (lua468) BOSS CYCLE: { d, slot-1 key, slot-2 key } per run, D1..D5 then 6 (Omega)
function rlBossCycleList()
    if rlBossCycle then return rlBossCycle end
    local byKey = {}; for _, b in ipairs((GEN and GEN.BOSSPOOL) or {}) do byKey[b.key] = b end
    local list = {}
    for d = 1, 6 do
        local W = RL_BOSS_POOLS[d]
        if W then
            local k1, k2 = {}, {}
            for k in pairs(W[1] or {}) do if byKey[k] then k1[#k1 + 1] = k end end
            for k in pairs(W[2] or {}) do if byKey[k] then k2[#k2 + 1] = k end end
            table.sort(k1); table.sort(k2)
            local n = math.max(#k1, #k2)
            for i = 1, n do
                local a, b = k1[(i - 1) % math.max(#k1, 1) + 1], k2[(i - 1) % math.max(#k2, 1) + 1]
                if a and b and RL_BOSS_FAMILY and (RL_BOSS_FAMILY[a] or a) == (RL_BOSS_FAMILY[b] or b) then b = k2[i % #k2 + 1] end   -- never the same family twice
                list[#list + 1] = { d = d, a = a, b = b }
            end
        end
    end
    rlBossCycle = list
    log(string.format("BOSSCYCLE: %d runs planned (D1-D5 + Omega, every pool boss at least once)", #list))
    return list
end
function rlBossCycleIndex(set)
    local p = RL_MOD_DIR and (RL_MOD_DIR .. "\\bosscycle_state.txt")
    if set then local f = p and io.open(p, "w"); if f then f:write(tostring(set) .. "\n"); f:close() end; return set end
    local f = p and io.open(p, "r"); local n = f and tonumber(f:read("*l") or "") or 1; if f then f:close() end
    return n or 1
end
function rlBossCycleEntry()
    local L = rlBossCycleList(); if #L == 0 then return nil end
    local i = rlBossCycleIndex()
    if i > #L then log("BOSSCYCLE: all " .. #L .. " runs done - starting over"); i = 1; rlBossCycleIndex(1) end
    return L[i], i, #L
end
function rlAutoTarget()
    rlAutoOmega = false
    if AT_BOSSCYCLE then   -- (lua468) the cycle decides the difficulty
        local e = rlBossCycleEntry()
        if e then rlAutoOmega = (e.d == 6); return math.min(e.d, 5) end
    end
    if AT_OMEGA then rlAutoOmega = true; return 5 end   -- (lua427) Omega grind
    if AT_TIER then return AT_TIER end                    -- (lua453) fixed difficulty
    if not menu then return 1 end
    pcall(menu.load)
    for d = 1, 5 do
        if menu.unlocked(d) then
            local done = menu.musicCount(d) >= (menu.MUSIC[d] or 0) and menu.outfitCount(d) >= menu.nOut(d) and menu.accCount(d) >= menu.nAcc(d)
            if not done then return d end
        end
    end
    -- (lua303, laptop unlock grind) tiers 1-5 complete: Omega (row 6, its own list entry) until the Jukebox (every reward) is open
    if menu.unlocked(6) then rlAutoOmega = true end
    return 5
end
-- (lua303) the grind is over when every reward is collected: one marker file for the harness, no more runs
function rlAutoAllDone()
    if AT_OMEGA or AT_TIER then return false end   -- (lua428 / lua453) these grinds run until the harness is stopped
    if not (menu and menu.jukeboxUnlocked) then return false end
    local ok, all = pcall(menu.jukeboxUnlocked)
    if not (ok and all) then return false end
    if not rlAutoDoneWritten then
        rlAutoDoneWritten = true
        local P = menu.P or {}
        local t = {} for k, v in pairs(P) do if not k:find("^seen") and v ~= 0 then t[#t + 1] = k .. "=" .. tostring(v) end end table.sort(t)
        log("AUTOLOOP: ALL UNLOCKS COLLECTED - test finished | progress " .. table.concat(t, " "))
        pcall(function()
            local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\autotest_done.txt", "w")
            if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. " all unlocks collected\n" .. table.concat(t, " ") .. "\n"); f:close() end
        end)
    end
    return true
end
local rlAutoLoopOpenAt = -100
local function rlAutoLoopTick()
    if AUTOLOOP and not rlRunActive and not rlBcSetupAddr and not rlPopupOpen and os.clock() - rlAutoLoopOpenAt > 25 then
        ExecuteInGameThread(function()
            safe("autoloop", function()
                local lobby = liveLobby()
                if lobby and valid(lobby) and try(function() return lobby:IsInViewport() end) == true then
                    rlAutoLoopOpenAt = os.clock()
                    -- (lua307, laptop grind 06:45) old arena still loaded after the run: a new run would crash; ask for a fresh game once, start nothing
                    if rlArenaLeaked then
                        if not rlAutoRestartAsked then
                            rlAutoRestartAsked = true
                            log("AUTOLOOP: old arena still in memory after the run -> no new run in this game session; restart_request.txt written (the harness relaunches the game)")
                            pcall(function()
                                local f = RL_MOD_DIR and io.open(RL_MOD_DIR .. "\\restart_request.txt", "w")
                                if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. " old arena still in memory after a run\n"); f:close() end
                            end)
                        end
                        return
                    end
                    if AUTOTEST_COUNTS and rlAutoAllDone() then return end          -- (lua303) every reward collected: stop
                    rlLastPicked = rlAutoTarget()
                    local P = (menu and menu.P) or {}
                    log(string.format("AUTOLOOP: title screen -> Survival Protocol, difficulty %d%s | progress %s", rlLastPicked, rlAutoOmega and " (OMEGA)" or "",
                        (function() local t = {} for k, v in pairs(P) do if not k:find("^seen") and v ~= 0 then t[#t + 1] = k .. "=" .. tostring(v) end end table.sort(t) return table.concat(t, " ") end)()))
                    openRoguelike("autoloop")
                end
            end)
        end)
    end
    ExecuteWithDelay(6000, rlAutoLoopTick)
end
ExecuteWithDelay(15000, rlAutoLoopTick)

-- (lua283) enemy behaviour tracking: count the mod's own aggro orders and moves per body (wrapped once per Lua load)
if rlAggroNow and not RL_EB_WRAPPED then
    RL_EB_WRAPPED = true
    RL_EB_ORIG_AGGRO, RL_EB_ORIG_MOVE = rlAggroNow, rlMoveActor
    rlAggroNow = function(m, ...) pcall(rlEBNoteAggro, m); return RL_EB_ORIG_AGGRO(m, ...) end
    rlMoveActor = function(a, loc, yaw, tag, ...) pcall(rlEBNoteMove, a, tag); return RL_EB_ORIG_MOVE(a, loc, yaw, tag, ...) end
end

-- (coopnet1, 11-12, desktop Claude, Schizo 04:59 "working co-op available through the downloading of Survival Protocol
-- only") SURVIVAL PROTOCOL CO-OP lives in coopmenu.lua, on SP's own networking (spnet.lua + spnet.dll): host a public or
-- friends-only game (H), find open games in every region (G), invite Steam friends, join. No other mod is needed.
-- This hook only hands coopmenu the main.lua locals it uses. (Was lua392-396's StellarCoop bridge.)
rlCoopInit = function()
    local src = try(function() return debug.getinfo(1, "S").source end) or ""
    local dir = src:match("^@(.*[/\\])[^/\\]+$")
    if not dir then log("COOP: script folder unknown, co-op off"); return end
    local ok, CM = pcall(dofile, dir .. "coopmenu.lua")
    if not (ok and type(CM) == "table") then log("COOP: coopmenu.lua not loaded: " .. tostring(CM)); return end
    CM.init({ dir = dir, log = log, safe = safe, try = try, valid = valid,
        menu = function() return menu end, bcList = function() return bcList end, ann = function() return ann end,
        wave = function() return wave end, GEN = function() return GEN end, BOSSES = function() return BOSSES end,
        DIFFICULTIES = function() return DIFFICULTIES end, FIRST_RL_INDEX = function() return FIRST_RL_INDEX end })
end
rlCoopInitOk, rlCoopInitErr = pcall(rlCoopInit)
if not rlCoopInitOk then log("COOP: init failed: " .. tostring(rlCoopInitErr)) end

-- (lua397, Schizo 11-01 06:26 'Optional cpu controlled co-op partner. Let's make it Tachy' - REAL AI only, she can be downed,
-- toggle on the SP menu) TACHY PARTNER: the game's own ally Tachy brain (N_TachyNPC_AI: detect an enemy carrying
-- Check_AttackTachyNPC, run in, light / strong combos + slash chain) on our row RL_N_TachyAlly (data 1101u: N_TachyNPC without
-- Immortal_Infinite and Off_HUD), spawned from {prefix}TACHY_E_CharS_001 when wave 1 starts. Every 2 s RL_TA_Tag puts
-- Check_AttackTachyNPC on every RL_Mob. She is CH_NPC_ (never counted as an enemy). Leash: > 25 m from Eve -> next to Eve.
-- (lua397 test 1, 08:38 'It worked!': she fought from wave 1, stayed 3-12 m from Eve, waves ran normally.)
-- (lua398, Schizo 09:46 'ok go ahead and build it') DOWNED: when she falls she stays down; she gets back up after
-- RL_TACHY_REVIVE_S alone, or RL_TACHY_REVIVE_NEAR_S with Eve standing within RL_TACHY_REVIVE_M of her (the old body is
-- retired inside a shimmer and a fresh Tachy stands up on the spot). T on the SP menu turns her on / off (tachy.txt).
RL_TACHY_REVIVE_S, RL_TACHY_REVIVE_NEAR_S, RL_TACHY_REVIVE_M = 25, 6, 4.0
RL_TACHY_DOWN_STILL_S, RL_TACHY_DOWN_NEAR_M = 5, 5
RL_TACHY_DOWN_HOLD_S = 4
RL_TACHY_KD_BANNER_S = 3      -- (lua408) a knockdown shorter than this gets no banner (19:13 'down and back almost back to back')
RL_TACHY = { on = false, row = nil, spawned = false, body = nil, seenAt = 0, tagAt = 0, logAt = 0, leashN = 0, tries = 0,
    gone = {}, downAt = nil, downLoc = nil, revN = 0, downN = 0, prog = 0, lastT = 0, isAt = nil }
-- (online) one Tachy per match, the host's: a guest following a host spawns none and never writes tachy.txt
function rlTachyWanted(on, role, linked)
    return on == true and not (role == "guest" and linked == true)
end
function rlTachyGuest()
    local linked = rlCoop and rlCoop.linked and rlCoop.linked() and true or false
    local guest = (rlSbo ~= nil and rlSbo.role == "guest") or (rlCoop ~= nil and rlCoop.role ~= nil and rlCoop.role() == "guest")   -- an spnet guest too
    return guest and linked
end
function rlTachySetOn(on)
    if rlTachyGuest() then return end
    RL_TACHY.on = on and true or false
    local f = io.open(RL_MOD_DIR .. "\\tachy.txt", "w")
    if f then f:write(on and "on\n" or "off\n"); f:close() end
    log("TACHY: partner " .. (on and "ON" or "OFF") .. " (menu)")
end
function rlTachyEngage(c, target, now)
    if not (valid(c) and valid(target)) then return false end
    RL_TACHY.engageAt = now
    local battle = pcall(function() c:Event_ChangeBattleState(true) end)
    local ctl = try(function() return c.Controller end)
    local focus = ctl and valid(ctl) and pcall(function() ctl:K2_SetFocus(target) end)
    local stimulus = pcall(function()
        local loc = target:K2_GetActorLocation()
        local here = c:K2_GetActorLocation()
        local world = c:GetWorld()
        StaticFindObject("/Script/AIModule.Default__AISense_Damage"):ReportDamageEvent(world, c, target, 0.01, loc, here)
    end)
    local inBattle = try(function() return c:IsBattle() end)
    log(string.format("TACHY: engage commands %s battleCall=%s focusCall=%s stimulusCall=%s | inBattle=%s", className(target), tostring(battle), tostring(focus), tostring(stimulus), tostring(inBattle)))
    return battle and focus
end
function rlTachyRecoveryEvent(event, address, generation, load, now)
    local T = RL_TACHY
    if not (T and T.on and T.spawned and rlRunActive and not rlRunOver and not rlVictory) then return end
    if generation ~= rlLoopStartGen or load ~= rlLoadCount or address ~= T.bodyAddr then return end
    if event == "SP_TachyDown" and not T.nativeDown then
        T.nativeDown, T.downAt, T.kdAt = true, now, now
        T.downRemaining, T.downClock, T.downShown = 20, rlTachyRecoveryClock(now), 20
        T.downN = (T.downN or 0) + 1
        log("TACHY: native zero-health down; 20-second recovery started")
        if T.say then T.say("TACHY IS DOWN", "Returns in 20s", true) end
    elseif event == "SP_TachyUp" and T.nativeDown then
        T.nativeDown, T.downAt, T.kdAt = false, nil, nil
        T.recoverUntil = now + 3
        T.revN = (T.revN or 0) + 1
        log("TACHY: native get-up started; full health restored")
        if T.say then T.say("TACHY IS BACK!", "Health restored") end
        if rlTachyRiseFx then safe("tachy rise fx", rlTachyRiseFx) end
    end
end
-- (lua421) one dispatcher for every NotifyShowEvent hook, so later code can wrap RL_TACHY.recoveryCallback
function rlShowDispatch(context, eventTag, custom)
    local cb = RL_TACHY and RL_TACHY.recoveryCallback
    if cb then return cb(context, eventTag, custom) end
end
function rlTachyInit()
    local T = RL_TACHY
    T.recoveryCallback = function(context, eventTag, custom)
        local event = try(function() return eventTag:get():ToString() end)
        if event == "SP_WavePhase" and rlNativePhaseCallback then return rlNativePhaseCallback(context, eventTag, custom) end
        if event == "SP_MobAlive" or event == "SP_MobDead" then
            local address = try(function() return context:get():GetAddress() end)
            local generation, load = rlLoopStartGen, rlLoadCount
            ExecuteInGameThread(function() rlMobLifeEvent(event, address, generation, load) end)
            return
        end
        if event ~= "SP_TachyDown" and event ~= "SP_TachyUp" then return end
        local a = try(function() return context:get():GetAddress() end)
        local generation, load = rlLoopStartGen, rlLoadCount
        ExecuteInGameThread(function() rlTachyRecoveryEvent(event, a, generation, load, os.clock()) end)
    end
    local ok, err = hookOnce("/Script/SB.SBCharacter:NotifyShowEvent", rlShowDispatch)
    log("TACHY: recovery animation-event hook " .. (ok and "ready" or tostring(err)))
    local f = io.open(RL_MOD_DIR .. "\\tachy.txt", "r")
    if f then local l = (f:read("*l") or ""):lower(); f:close(); T.on = l:find("on") ~= nil end
    log("TACHY: partner " .. (T.on and "ON" or "off") .. " (tachy.txt)")
    local function eve() local p = rlGetPawnG and rlGetPawnG(); return p and try(function() return p:K2_GetActorLocation() end) end
    local function addr(c) return try(function() return c:GetAddress() end) end
    -- (lua399, Schizo 09:58 'it immediately said she was down and she disappeared' / 'she was attacking but she was invisible'):
    -- a living Tachy stands at InteractionState 1 (enemies stand at 0), so "IS != 0 for 3 s" called her down 3 s in and her
    -- live body was hidden. Down now = the enemies' proven dead test only: InteractionState != 0 AND no AI controller.
    -- (lua403, Schizo 10:37 'tachy gets downed way too easy. doesn't get back up. and slides around the ground in a downed
    -- state'): a fallen Tachy keeps InteractionState 1 and her controller (log 09:36:54-09:37:24), so the enemies' dead test
    -- never fires, and the idle walk dragged the body across the floor. Down now also = she has not moved 1 m for
    -- RL_TACHY_DOWN_STILL_S while an enemy stands within RL_TACHY_DOWN_NEAR_M of her (a standing Tachy next to an enemy fights).
    local function enemyNear(l, m)
        for _, x in ipairs(rlAliveWaveBodies and rlAliveWaveBodies() or {}) do
            local xl = try(function() return x:K2_GetActorLocation() end)
            if xl and (xl.X - l.X) ^ 2 + (xl.Y - l.Y) ^ 2 <= (m * 100) ^ 2 then return x end
        end
        local b = rlBossActor
        if b and valid(b) and not rlIsDeadNow(b) then
            local xl = try(function() return b:K2_GetActorLocation() end)
            if xl and (xl.X - l.X) ^ 2 + (xl.Y - l.Y) ^ 2 <= (m * 100) ^ 2 then return b end
        end
        return nil
    end
    T.enemyNear = enemyNear
    -- (lua404, Schizo 12:35 'at the beginning it said Tachy is down when she got hit and then she disappeared even though she wasn't
    -- down'): lua403's "still 5 s next to an enemy" fired on a living Tachy standing by a limbo enemy her brain ignores (11:34:16,
    -- IS 1 os 3 bat true controller true). Stillness is gone. Down = the dead test, or her movement switched off by the game
    -- (CharacterMovement mode 0 = MOVE_None) or her capsule's collision off while we have not hidden her - what a fallen
    -- character gets. Her state is logged every 5 s (TACHYSTATE) so the real fall's signature is in the log either way.
    local function stateOf(c)
        local mm = try(function() return c.CharacterMovement.MovementMode end)
        local col = try(function() return c.CapsuleComponent:GetCollisionEnabled() end)
        local v = try(function() local x = c:GetVelocity(); return math.sqrt(x.X * x.X + x.Y * x.Y) end)
        local ph = try(function() return c.Mesh:IsSimulatingPhysics(FName("None")) end)   -- (lua429) UE4SS 1.3 wants the bone name
        return mm, col, v, ph
    end
    T.stateOf = stateOf
    -- (lua406, Schizo 18:48 'it said Tachy was down but she didn't go down'): those signals also flip for a moment during her
    -- own moves / hit reactions; a fall keeps them. Down = one of them held without a break for RL_TACHY_DOWN_HOLD_S.
    local function isDown(c)
        local why = nil
        if rlIsDeadNow(c) then why = "dead" else
            local mm, col = stateOf(c)
            if mm == 0 then why = "movement off" end   -- (lua407) collision is ours too (retire / un-retire): not a signal
        end
        if not why then T.sigAt = nil; return false end
        T.sigAt = T.sigAt or os.clock()
        if os.clock() - T.sigAt < RL_TACHY_DOWN_HOLD_S then
            if not T.sigLogged then T.sigLogged = true; log("TACHY: " .. why .. " (waiting " .. RL_TACHY_DOWN_HOLD_S .. " s to see if it holds)") end
            return false
        end
        T.downWhy = why .. string.format(" for %.0f s", os.clock() - T.sigAt); T.sigAt = nil; T.sigLogged = nil
        return true
    end
    local function findBody()
        if T.body and valid(T.body) then return T.body end
        T.body = nil
        for _, c in ipairs(FindAllOf("CH_NPC_TachyNPC_Blueprint_C") or {}) do
            local a = addr(c)
            if valid(c) and not (a and T.gone[a]) and rlHid(c) ~= true then T.body = c; return c end
        end
        return nil
    end
    local function place(c, loc, why)
        if hz and hz.warpFx then pcall(hz.warpFx, loc) end
        rlMoveActor(c, loc, nil, "tachy " .. why)
    end
    local function nearEve()
        local e = eve(); if not e then return nil end
        local ang = math.random() * 6.283
        return { X = e.X + math.cos(ang) * 300, Y = e.Y + math.sin(ang) * 300, Z = e.Z + 30 }
    end
    local function say(big, small, persistent)
        if ann and ann.tachyNotice then safe("tachy notice", function() ann.tachyNotice(big, small, persistent) end) end
    end
    T.say = say
    local function reset(why)
        if T.nativeDown then say("", "") end
        if T.spawned then log(string.format("TACHY: %s (downs %d, revives %d, leash warps %d)", why, T.downN, T.revN, T.leashN)) end
        T.spawned, T.body, T.seenAt, T.leashN, T.tries, T.row = false, nil, 0, 0, 0, nil
        T.engageAt, T.bossSeen, T.bossAt, T.nudgeAt, T.tagAt = nil, nil, nil, nil, 0
        T.nativeDown, T.recoverUntil, T.bodyAddr = false, nil, nil
        T.gone, T.downAt, T.downLoc, T.downN, T.revN, T.prog, T.isAt, T.wantLoc, T.trail, T.nudgeN, T.stillPos, T.kdAt, T.kdShown = {}, nil, nil, 0, 0, 0, nil, nil, nil, 0, nil, nil, nil
    end
    T.reset = reset
    local function spawn(why)
        T.tries = T.tries + 1; T.spawnAt = os.clock()
        local ok = rlRunZoneEvent(0, T.row)
        log("TACHY: spawn " .. T.row .. " (" .. why .. ") -> " .. tostring(ok))
    end
    local function tick()
        ExecuteInGameThread(function() safe("tachy", function()
            if menu and menu.tachyHint and menu.visible and menu.visible() then pcall(menu.tachyHint, T.on, rlTachyGuest()) end
            local run = rlRunActive == true and not rlRunOver and not rlVictory
            if not run or not rlTachyWanted(T.on, rlTachyGuest() and "guest" or nil, rlTachyGuest()) then if T.spawned then reset(run and "switched off" or "run over") end; return end
            local now = os.clock(); local dt = math.min(2, now - (T.lastT or now)); T.lastT = now
            if not T.spawned then
                if (wave or 0) < 1 or not rlArena then return end
                T.row = ((rlArena and rlArena.prefix) or "RL_") .. "TACHY_E_CharS_001"
                T.spawned = true; T.tries = 0
                spawn("wave 1")
                return
            end
            -- (lua408, Schizo 19:13 'tachy is down and tachy is back almost back to back ... then she went down during the boss,
            -- wasn't getting up, and was sliding around the ground'): a Tachy the game kills can't be brought back (no signal tells a
            -- fallen body from a standing one: 18:12-18:13 IS 1 os 3 bat true move 1 col 3, only speed 0; the row never spawns a
            -- second Tachy). Data 1101x keeps her Immortal_Infinite like the story Tachy, so she is never killed. What stays is
            -- the game's own KNOCKDOWN: her movement goes off while she is on the ground (18:11:46-18:11:56) and comes back when
            -- she gets up - the banners follow that, and nothing is hidden, moved or respawned.
            local c = findBody()
            if not c then
                if T.tries < 3 and now - (T.spawnAt or now) > 6 then spawn("retry " .. T.tries) end
                return
            end
            if T.seenAt == 0 then
                T.seenAt = now
                T.bodyAddr = addr(c)
                local cp = try(function() return c:GetClass():GetFullName():gsub("^%S+%s+", "") end)
                if cp and valid(StaticFindObject(cp .. ":NotifyShowEvent")) then
                    local ok, err = hookOnce(cp .. ":NotifyShowEvent", rlShowDispatch)
                    log("TACHY: character recovery hook " .. (ok and "ready" or tostring(err)))
                end
                log("TACHY: body " .. className(c) .. " found, moved next to Eve")
                local L = nearEve(); if L then place(c, L, "arrive") end
            end
            -- Native recovery effects own the timer and animation. Never walk, warp or retag a downed ally.
            if T.nativeDown then rlTachyCountdown(now) end
            if T.nativeDown or now < (T.recoverUntil or 0) or (stateOf(c)) == 0 then return end
            local hold = rlTachyBossHold and rlTachyBossHold()
            -- Focus and walking alone leave her out of battle until she is struck.
            if try(function() return c:IsBattle() end) ~= true and now - (T.engageAt or -100) >= 2 then
                local target, nearest = nil, 9000
                local cl = try(function() return c:K2_GetActorLocation() end)
                local function acquire(m)
                    if not cl or not (m and valid(m)) or rlHid(m) == true or rlIsDeadNow(m) then return end
                    local ml = try(function() return m:K2_GetActorLocation() end)
                    if ml then
                        local d = math.sqrt((ml.X-cl.X)^2 + (ml.Y-cl.Y)^2)
                        if d < nearest then target, nearest = m, d end
                    end
                end
                for _, m in ipairs(rlAliveWaveBodies and rlAliveWaveBodies() or {}) do acquire(m) end
                if not hold then acquire(rlBossActor) end
                if target then rlTachyEngage(c, target, now) end
            end
            if now - T.tagAt >= 2 and not hold then
                T.tagAt = now
                rlRunZoneEvent(2, "RL_TA_Tag")
                rlRunZoneEvent(2, "RL_TA_Detect")
            end
            local e = eve(); local l = try(function() return c:K2_GetActorLocation() end)
            -- (lua400, Schizo 10:04 'start of wave 4 tachy is just standing there': wave 4's enemies sat in the unaware / limbo
            -- state her brain doesn't pick) IDLE NUDGE: she moved < 1 m in 4 s while a wave enemy stands within 30 m ->
            -- focus + walk her to the nearest one, so her brain sees it close up (at most every 4 s)
            if l then
                T.trail = T.trail or {}
                T.trail[#T.trail + 1] = { t = now, X = l.X, Y = l.Y }
                while #T.trail > 0 and now - T.trail[1].t > 4.5 do table.remove(T.trail, 1) end
                local o = T.trail[1]
                local still = o and now - o.t >= 2.5 and math.sqrt((l.X - o.X) ^ 2 + (l.Y - o.Y) ^ 2) < 100
                if still and now - (T.nudgeAt or 0) >= 3 and not enemyNear(l, RL_TACHY_DOWN_NEAR_M) then
                    -- (lua401, Schizo 10:07 'she should be waking up and actively seeking targets on her own') the whole arena
                    -- (90 m), bosses too, 3 s still is enough
                    local best, bd = nil, 9000
                    local function consider(m)
                        if not (m and valid(m)) or rlHid(m) == true or rlIsDeadNow(m) then return end
                        local ml = try(function() return m:K2_GetActorLocation() end)
                        if ml then local dd = math.sqrt((ml.X - l.X) ^ 2 + (ml.Y - l.Y) ^ 2); if dd < bd then best, bd = m, dd end end
                    end
                    for _, m in ipairs(rlAliveWaveBodies and rlAliveWaveBodies() or {}) do consider(m) end
                    if rlBossActor and not hold then consider(rlBossActor) end
                    if best then
                        T.nudgeAt = now; T.nudgeN = (T.nudgeN or 0) + 1
                        local ctl = try(function() return c.Controller end)
                        if ctl and valid(ctl) then
                            pcall(function() ctl:K2_SetFocus(best) end)
                            pcall(function() StaticFindObject("/Script/AIModule.Default__AIBlueprintHelperLibrary"):SimpleMoveToActor(ctl, best) end)
                        end
                        if T.nudgeN <= 5 or T.nudgeN % 10 == 0 then
                            log(string.format("TACHY: idle -> sent at %s %.0f m away (IS %s) #%d", className(best), bd / 100,
                                tostring(try(function() return best.InteractionState end)), T.nudgeN))
                        end
                    end
                end
            end
            local d = (e and l) and math.sqrt((e.X - l.X) ^ 2 + (e.Y - l.Y) ^ 2 + (e.Z - l.Z) ^ 2) / 100 or -1
            if d > 25 then T.leashN = T.leashN + 1; log(string.format("TACHY: %.0f m from Eve -> leash warp #%d", d, T.leashN)); local L = nearEve(); if L then place(c, L, "leash") end end
            if now - (T.stAt or 0) >= 5 then
                T.stAt = now
                local mm, col, v, ph = stateOf(c)
                log(string.format("TACHYSTATE w%d IS %s os %s bat %s ctl %s | move %s col %s v %s phys %s", wave or 0, tostring(try(function() return c.InteractionState end)),
                    tostring(try(function() return c.CharacterObjectState end)), tostring(try(function() return c:IsBattle() end)),
                    tostring(try(function() local k = c.Controller; return k and valid(k) end)), tostring(mm), tostring(col), v and string.format("%.0f", v) or "?", tostring(ph)))
            end
            if now - T.logAt >= 15 then
                T.logAt = now
                log(string.format("TACHY: wave %d, %.1f m from Eve, IS %s os %s bat %s controller %s", wave or 0, d, tostring(try(function() return c.InteractionState end)),
                    tostring(try(function() return c.CharacterObjectState end)), tostring(try(function() return c:IsBattle() end)),
                    tostring(try(function() local k = c.Controller; return k and valid(k) end))))
            end
        end) end)
        ExecuteWithDelay(500, tick)
    end
    ExecuteWithDelay(4000, tick)
    -- T on our menu (not during a run): partner on / off
    RegisterKeyBind(Key.T, function()
        ExecuteInGameThread(function() safe("tachy key", function()
            if not (menu and menu.visible and menu.visible()) then return end
            if rlRunActive and not rlRunOver then return end
            if rlTachyGuest() then return end   -- the host's toggle decides
            rlTachySetOn(not T.on)
            if menu.tachyHint then pcall(menu.tachyHint, T.on, false) end
            rlCoopFlash = { text = T.on and "TACHY PARTNER  //  ON  -  SHE JOINS YOUR NEXT RUN" or "TACHY PARTNER  //  OFF", till = os.clock() + 4 }
            if not rlCoopInitOk and menu.coopTag then pcall(menu.coopTag, rlCoopFlash.text) end
        end) end)
    end)
end
-- (lua402, Schizo 10:13 'so just fix the problems' after test 3: Abaddon fought Tachy, never Eve -> no boss bar, and the mod's
-- stuck rules counted him beaten and hid him) ENGAGED WITH TACHY: an enemy in battle within RL_TACHY_ENGAGE_M of a standing
-- Tachy is fighting, not stuck: the stillness clock, the limbo rules, the limbo-idle boss gate, BOSS DEFEATED-IDLE and the
-- "send it at Eve" pushes leave it alone.
RL_TACHY_ENGAGE_M = 8
function rlTachyEngaged(c)
    local T = RL_TACHY
    if not (T and T.on and T.spawned and not T.kdAt) then return false end
    local tb = T.body
    if not (tb and valid(tb) and c and valid(c)) or c == tb then return false end
    local l1 = try(function() return c:K2_GetActorLocation() end); local l2 = try(function() return tb:K2_GetActorLocation() end)
    if not (l1 and l2) then return false end
    if (l1.X - l2.X) ^ 2 + (l1.Y - l2.Y) ^ 2 > (RL_TACHY_ENGAGE_M * 100) ^ 2 then return false end
    -- (lua405, Schizo 18:45 'the waves aren't triggering correctly and taking way too long': limbo bodies (IS 1) stand "in battle"
    -- and Tachy is walked up to them, so lua402 shielded exactly the bodies the limbo rules must clear - HOLD WATCH 65 s on
    -- wave 2) only an ACTIVE enemy (InteractionState 0) counts as fighting her; a boss also at IS 1 (bosses fight at IS 1)
    local isb = c == rlBossActor or (bossBodies and bossBodies[try(function() return c:GetAddress() end) or 0])
    if not isb and try(function() return c.InteractionState end) ~= 0 then return false end
    return try(function() return c:IsBattle() end) == true
end
rlTachyWrap = function()
    local origStill, origLimboIdle, origBossIdle, origAggro = rlStillFor, rlLimboIdle, rlBossDefeatedIdle, rlAggro
    rlStillFor = function(c, ...)
        if rlTachyEngaged(c) then
            local a = try(function() return c:GetAddress() end); local l = try(function() return c:K2_GetActorLocation() end)
            if a and l and rlStillPos then rlStillPos[a] = { X = l.X, Y = l.Y, Z = l.Z, t = os.clock() } end
            return 0
        end
        return origStill(c, ...)
    end
    rlLimboIdle = function(c, ...) if rlTachyEngaged(c) then return false end; return origLimboIdle(c, ...) end
    rlBossDefeatedIdle = function(c, e, ...)
        if valid(c) and rlTachyEngaged(c) then return false end
        return origBossIdle(c, e, ...)
    end
    rlAggro = function(m, ...)
        -- a boss still goes for Eve (the boss bar needs that); a regular enemy fighting Tachy is left to her
        if m and valid(m) and m ~= rlBossActor and rlTachyEngaged(m) then return end
        return origAggro(m, ...)
    end
end
rlTachyWrap()
-- (lua402) BOSS FIRST CONTACT: the game's boss bar comes when the boss takes Eve on. Until the boss has been in battle within
-- 12 m of Eve (rlBiFought) or 12 s have passed since it appeared, Tachy's enemy mark is not put on anything (the boss arrives
-- unmarked, so her brain leaves it alone) and her idle walks skip the boss.
function rlTachyBossHold()
    local b = rlBossActor
    if not (b and valid(b)) or rlIsDeadNow(b) or rlHid(b) == true then RL_TACHY.bossSeen = nil; return false end
    local a = try(function() return b:GetAddress() end)
    if RL_TACHY.bossSeen ~= a then RL_TACHY.bossSeen = a; RL_TACHY.bossAt = os.clock(); log("TACHY: boss arrived - she holds off it until it has gone for Eve") end
    if a and rlBiFought and rlBiFought[a] then return false end
    return os.clock() - (RL_TACHY.bossAt or 0) < 12
end
rlTachyInitOk, rlTachyInitErr = pcall(rlTachyInit)
if not rlTachyInitOk then log("TACHY: init failed: " .. tostring(rlTachyInitErr)) end

-- Native phase notices replace arrival-age and corpse-idle guesses.
RL_NATIVE_PHASES = true
RL_NATIVE_COUNT_LATE_MS = 8000   -- (lua487) Settled 13: NATIVE WAVE COUNT's third try, ms after the start notice (late unaware arrivals)
RL_NATIVE_CLEARED, RL_NATIVE_TARGET, RL_NATIVE_PLAYER = {}, nil, nil
function rlNativePhaseReset()
    RL_MOB_LIFE = {}
    RL_NATIVE_CLEARED, RL_NATIVE_TARGET, RL_NATIVE_PLAYER = {}, nil, nil
end
function rlNativeBatchTarget(current, target, bossArrival)
    if not bossArrival and type(target) == "number" and target > current then return target end
    -- (lua424, Schizo 11:38 'there should never be a surge 2 - if a new wave spawns a new wave starts every time'): the
    -- phase notices ride an actor effect put on Eve; at 11:09:40 neither c08 nor s09 came (Eve stood at the arena's north
    -- edge) and the game's wave 9 joined wave 8. A batch that comes 15 s+ after the last count while the counted wave is
    -- down (at most 1 of it still up) IS the next wave: it is counted, and the missed notices are filled in.
    if not bossArrival and current >= 1 and current < WAVES_TO_WIN - 1 and not rlIsBossWave(current) and not rlIsBossWave(current + 1)
       and os.clock() - (rlWaveCountedAt or os.clock()) >= 15 then
        local up = rlAliveWaveBodies and #rlAliveWaveBodies() or 0
        if up <= 1 then
            RL_NATIVE_CLEARED[current] = true
            RL_NATIVE_TARGET = current + 1
            log(string.format("NATIVE PHASE FILL: a new batch %.0f s after wave %d with %d of it up -> wave %d (notice missed)",
                os.clock() - (rlWaveCountedAt or 0), current, up, current + 1))
            return current + 1
        end
    end
    return nil
end
-- (lua487) G07 fix 1: NATIVE WAVE COUNT's filter. A never-engaged unaware arrival (IS 1, not downed) counts. A downed one does not.
-- Death is rlIsDeadNow: rlBodyDead treats every InteractionState other than 0 as dead.
function rlNativeCountable(c)
    if not valid(c) then return false end
    local a = try(function() return c:GetAddress() end)
    local is = try(function() return c.InteractionState end)
    return not (rlWaveSet and rlWaveSet[a]) and not (rlCarry and rlCarry[a]) and rlHid(c) ~= true and not rlIsDeadNow(c)
        and rlIsMobBody and rlIsMobBody(c) and not className(c):find("^CH_M_NA_14_")
        and (is == 0 or (is == 1 and not rlIsDowned(c)))
        and (try(function() return dist3d(c:K2_GetActorLocation(), ARENA) end) or 1e9) <= ARENA_RADIUS_M
end
function rlNativePhaseEvent(signal, address, load, generation)
    if not rlRunActive or rlRunOver or rlVictory or load ~= rlLoadCount or generation ~= rlLoopStartGen then return end
    if RL_NATIVE_PLAYER and address ~= RL_NATIVE_PLAYER then return end
    local kind, number = signal:match("^([sc])(%d%d)$")
    local w = tonumber(number)
    if not w or w < 2 or w > 20 or w == 10 then return end
    -- (lua491) a raid: every wave phase notice but PB2's own clear (c20) means the starter enemy died and the stage's waves
    -- started (RL<n>_ZE_StartWaves runs RL<n>_Phase_001, whose start event sends s02). The raid ends as a loss.
    if rlRaidLive() and not (kind == "c" and w == 20) then rlRaidWaves(signal); return end
    -- (online) a held guest: a start notice means her starter died and her stage's waves started. She joins at once at the
    -- host's next normal wave (coop.lua v7 joinNow). No native count, no clear while held.
    if rlJoinHeld and rlJoinHeld() then
        if kind == "s" and not rlCoop.joinNow then log("JOIN: starter died in hold (notice " .. signal .. ")"); rlCoop.joinNow = true end
        return
    end
    if kind == "s" then
        if RL_NATIVE_TARGET and w <= RL_NATIVE_TARGET then   -- (lua487) G07 fix 6's log: a repeat start notice is logged
            log(string.format("NATIVE PHASE START wave %d again - ignored (target %d)", w, RL_NATIVE_TARGET))
            return
        end
        RL_NATIVE_TARGET = w
        log("NATIVE PHASE START wave " .. w)
        local bwAt = rlBossWaveAt and rlBossWaveAt[w - 1]
        if rlIsBossWave(w - 1) and bwAt and os.clock() - bwAt < 20 then   -- (lua477) the game skipped the boss phase: let the boss fight on
            log(string.format("BOSS SKIPPED BY GAME: phase %d started %.0f s after boss wave %d was counted - the boss is left to fight on (no LEFT OVER pooling)", w, os.clock() - bwAt, w - 1))
        elseif rlIsBossWave(w - 1) then   -- (lua473/474) BOSS LEFT OVER: still fighting 30 s after the game moved on -> pooled the game's way
            ExecuteWithDelay(30000, function() ExecuteInGameThread(function() safe("boss left over", function()
                if not (load == rlLoadCount and generation == rlLoopStartGen and rlRunActive and not rlRunOver and not rlVictory) then return end
                if wave >= WAVES_TO_WIN or rlIsBossWave(wave + 1) then return end   -- never while the next boss is due
                local p = getPawn(); local e = valid(p) and try(function() return p:K2_GetActorLocation() end); if not e then return end
                local names = {}
                for a, c in pairs(rlRegistry or {}) do
                    if bossBodies and bossBodies[a] and valid(c) and rlHid(c) ~= true and not rlIsDeadNow(c) and try(function() return c:IsBattle() end) == true then
                        local l = try(function() return c:K2_GetActorLocation() end)
                        if l and dist3d(l, e) < 60 then
                            names[#names + 1] = (className(c) or "?"):gsub("_Blueprint_C$", "")
                            rlMoveActor(c, { X = 0, Y = 0, Z = 0 }, 0.0, "boss frozen")
                            pcall(function() c:SetActorHiddenInGame(true) end)
                            pcall(function() c:SetActorEnableCollision(false) end)
                            pcall(function() c.CapsuleComponent:SetCollisionEnabled(0) end)
                        end
                    end
                end
                if #names > 0 then
                    rlShimmerAt = rlShimmerAt
                    log(string.format("BOSS LEFT OVER wave %d: the game moved on from boss wave %d 30 s ago but %s still fights -> pooled (hidden, no collision, moved out)", w, w - 1, table.concat(names, ", ")))
                end
            end) end) end)
        end
        -- (lua454) a game wave of re-used bodies only: no spawn event, no batch -> counted from the uncounted bodies after 2.5 s
        if not (rlIsBossWave(w) or rlIsBossWave(w - 1)) and not (RL_FLAGS and RL_FLAGS.nonativecount) then
            for _, delay in ipairs({ 2500, 4500, RL_NATIVE_COUNT_LATE_MS }) do   -- (lua487) G07 fix 1: a third try at 8.0 s for late unaware arrivals; polish: named constant
                ExecuteWithDelay(delay, function() ExecuteInGameThread(function() safe("native wave count", function()
                    if not (load == rlLoadCount and generation == rlLoopStartGen and RL_NATIVE_TARGET == w and rlRunActive and not rlRunOver) then return end
                    if wave ~= w - 1 then return end
                    local list, names = {}, {}
                    for _, c in pairs(rlRegistry or {}) do
                        if rlNativeCountable(c) then   -- (lua487) G07 fix 1: the filter also counts never-engaged IS 1 arrivals
                            list[#list + 1] = c; names[#names + 1] = (className(c):gsub("_Blueprint_C$", ""):gsub("_BP_C$", ""))
                        end
                    end
                    if #list == 0 then return end
                    log(string.format("NATIVE WAVE COUNT: the game's wave %d has no batch %.1f s after it started -> %d uncounted bodies counted as wave %d (%s)",
                        w, delay / 1000, #list, w, table.concat(names, ", ")))
                    for _, c in ipairs(list) do if rlAdopted then rlAdopted[c:GetAddress()] = nil end end
                    rlForceBatch(list)
                end) end) end)
            end
        end
        for _, delay in ipairs({ 100, 700, 1500, 3000, 5000 }) do
            ExecuteWithDelay(delay, function() ExecuteInGameThread(function()
                if load == rlLoadCount and generation == rlLoopStartGen and RL_NATIVE_TARGET == w and rlRunActive and not rlRunOver then
                    if rlArmBatch then rlArmBatch() end
                end
            end) end)
        end
    elseif kind == "c" then
        if not RL_NATIVE_CLEARED[w] then RL_NATIVE_CLEARED[w] = true; log("NATIVE PHASE CLEAR wave " .. w) end
        -- (lua487) G07 fix 1: a gate wave cleared while the counter is one behind (a wave of re-used bodies went uncounted).
        -- The skip moves the counter on and starts no wave phase. Through rlWatchWaveClear it arms the boss gate.
        for _, B in ipairs(BOSSES) do
            if w == B.wave - 1 and wave == w - 1 then
                rlSkipToWave(w, string.format("native clear of gate wave %d with the counter at %d", w, wave), true)
            end
        end
    end
end
function rlNativeBindPawn(pawn)
    if not (pawn and valid(pawn)) then return end
    RL_NATIVE_PLAYER = try(function() return pawn:GetAddress() end)
    local path = try(function() return pawn:GetClass():GetFullName():gsub("^%S+%s+", "") .. ":NotifyShowEvent" end)
    if path and valid(StaticFindObject(path)) then hookOnce(path, rlNativePhaseCallback) end
end
function rlNativeBossGate(slot)
    rlClearGen = (rlClearGen or 0) + 1
    local generation, load, watch = rlLoopStartGen, rlLoadCount, rlClearGen
    local w = BOSSES[slot].wave - 1
    local function tick()
        if generation ~= rlLoopStartGen or load ~= rlLoadCount or watch ~= rlClearGen or not rlRunActive or rlRunOver then return end
        if wave ~= w then return end
        if RL_NATIVE_CLEARED[w] then
            if hz and hz.bossMood then safe("native boss mood", function() hz.bossMood(true) end) end
            ExecuteWithDelay(400, function() ExecuteInGameThread(function()
                if generation == rlLoopStartGen and load == rlLoadCount and wave == w and not rlRunOver then rlStartBossPhase(slot, "native phase cleared") end
            end) end)
        else ExecuteWithDelay(200, tick) end
    end
    tick()
end
rlNativePhaseCallback = function(context, eventTag, custom)
    local event = try(function() return eventTag:get():ToString() end)
    if event ~= "SP_WavePhase" then return end
    local signal = try(function() return custom:get():ToString() end)
    if not signal then return end
    local address = try(function() return context:get():GetAddress() end)
    local load, generation = rlLoadCount, rlLoopStartGen
    ExecuteInGameThread(function() rlNativePhaseEvent(signal, address, load, generation) end)
end
rlNativeHookOK, rlNativeHookErr = hookOnce("/Script/SB.SBCharacter:NotifyShowEvent", rlNativePhaseCallback)
log("NATIVE PHASE notice hook: " .. (rlNativeHookOK and "ready" or tostring(rlNativeHookErr)))
function rlD2SafePoint(loc, radius)
    if not (loc and rlArena and rlArena.key == "e05") then return loc end
    local centre = rlArena.centre
    local dx, dy = loc.X - centre.X, loc.Y - centre.Y
    local d = math.sqrt(dx * dx + dy * dy)
    if d <= radius then return loc end
    return { X = centre.X + dx / d * radius, Y = centre.Y + dy / d * radius, Z = loc.Z }
end
function rlD2PlaceArrival(c)
    if not (rlArena and rlArena.key == "e05" and valid(c)) or c == rlBossActor or bossDef(c) or rlHid(c) == true or rlIsDeadNow(c) then return end
    if try(function() return c:IsBattle() end) == true or rlIsDowned(c) then return end
    local l = try(function() return c:K2_GetActorLocation() end)
    if not l then return end
    local d = math.sqrt((l.X - rlArena.centre.X)^2 + (l.Y - rlArena.centre.Y)^2)
    if d > 2600 and d < 7000 then
        local to = rlD2SafePoint(l, 1900)
        local ok = rlMoveActor(c, to, nil, "D2 walkable arrival")
        log(string.format("D2 ARRIVAL %s X=%.0f Y=%.0f -> X=%.0f Y=%.0f moved=%s", className(c), l.X, l.Y, to.X, to.Y, tostring(ok)))
    end
end

function rlNativeArenaArrival(c)
    if not RL_NATIVE_PHASES or not valid(c) or rlHid(c) == true or rlIsDeadNow(c) then return false end
    if not isEnemyClass(className(c)) then return false end
    if try(function() return c:ActorHasTag(FName("RL_Mob")) end) ~= true then return false end
    local l = try(function() return c:K2_GetActorLocation() end)
    return l ~= nil and dist3d(l, ARENA) <= ARENA_RADIUS_M
end

-- Rescue only active wave enemies. A stationary body may be finishing a death animation.
function rlNeedsRescue(still, attacking)
    return still >= 1.5 and not attacking
end
function rlRescueTick()
    if not rlRunActive or rlRunOver or rlVictory or rlLoadInProgress or rlQuiesced
       or (rlWaveLoad or -1) ~= (rlLoadCount or 0) or wave < 1 then RL_RESCUE=nil;return end
    local now=try(function() return StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetTimeSeconds(getPawn()) end) or os.clock()
    if rlLoopsHold and rlLoopsHold() then return end
    local pawn=getPawn();if not valid(pawn) then return end
    local e=pawn:K2_GetActorLocation()
    if not RL_RESCUE or RL_RESCUE.load~=rlLoadCount then RL_RESCUE={load=rlLoadCount,bodies={}};rlUpSeen={} end   -- (lua479) rlUpSeen per load
    for a,c in pairs(registry) do
        if valid(c) and isEnemyClass(className(c) or "") and not bossDef(c) and rlHid(c)~=true then
            local l=try(function() return c:K2_GetActorLocation() end)
            if l and (l.X-ARENA.X)^2+(l.Y-ARENA.Y)^2<=(ARENA_RADIUS_M*100)^2 then
                rlMobHook(c)
                local st=RL_RESCUE.bodies[a] or {since=now,X=l.X,Y=l.Y,Z=l.Z,stillAt=now}
                local life=RL_MOB_LIFE and RL_MOB_LIFE[a]
                if life and st.life~=life then st={since=now,life=life,X=l.X,Y=l.Y,Z=l.Z,stillAt=now} end
                if rlIsDeadNow(c) then
                    st.dead=st.dead or now
                    if now-st.dead>=3 then rlRetireBody(c);log("CORPSE CLEANUP " .. className(c)) end
                else
                    local attacking=try(function() return c:IsRunningSkill() end)==true
                    local interacting=try(function() return c:IsRunningInteraction() end)==true
                    local d=dist3d(l,e)
                    local ally=RL_TACHY and not RL_TACHY.nativeDown and RL_TACHY.body
                    local al=ally and valid(ally) and try(function() return ally:K2_GetActorLocation() end)   -- (lua451) ally can be false
                    local targetD=al and math.min(d,dist3d(l,al)) or d
                    local moved=(l.X-st.X)^2+(l.Y-st.Y)^2+(l.Z-st.Z)^2>75^2
                    if moved then st.X,st.Y,st.Z,st.stillAt=l.X,l.Y,l.Z,now end
                    if attacking or interacting then st.lastAttack=now;st.since=now;st.bestD=targetD end
                    -- Distance alone never proves combat. Reset only for attacks or measurable approach.
                    st.bestD=st.bestD or targetD
                    if targetD<st.bestD-0.75 then st.bestD=targetD;st.since=now end
                    local pooled=try(function() return c.bCharacterHiddenInGame end)==true
                    local objectState=try(function() return c.CharacterObjectState end)
                    local interaction=try(function() return c.InteractionState end)
                    -- (lua479) seen standing: IS 0, shown, not just forced to 0 by rlActivate (5 s)
                    if interaction==0 and not pooled and not (rlForcedAt and rlForcedAt[a] and os.clock()-rlForcedAt[a]<5) then
                        rlUpSeen=rlUpSeen or {}
                        if not rlUpSeen[a] then rlUpSeen[a]=true end
                    end
                    local down=rlIsDowned(c)
                    local active=not pooled and objectState~=0
                        and (rlWaveSet and rlWaveSet[a] or (life and not life.dead))
                        and not (RL_NATIVE_CLEARED and RL_NATIVE_CLEARED[wave])
                        and (interaction==0 or (interaction==1 and not down))
                    local idle=now-st.since
                    local quiet=not attacking and not interacting and not down
                    if active and quiet and idle>=4 and (targetD>8 or try(function() return c:IsBattle() end)~=true)
                       and now-(st.wakeAt or -100)>=5 then
                        if idle>=8 and targetD>8 then pcall(function() c:Event_ChangeBattleState(false) end) end
                        rlAggro(c);st.wakeAt=now;log("WANDER WAKE " .. className(c))
                    end
                    if st.wave~=wave then st.wave=wave;st.rescues=0 end
                    local threshold=st.lastAttack and 15 or 8
                    if active and quiet and targetD>8 and idle>=threshold
                       and (not st.lastAttack or now-st.stillAt>=8 or idle>=25)
                       and (st.rescues or 0)<2 and now>=(st.retryAt or 0)
                       and now>=(RL_RESCUE.nextWarp or 0) then
                        local angle=((a%360)+(st.rescues or 0)*137)*math.pi/180
                        local to=rlD2SafePoint({X=e.X+math.cos(angle)*450,Y=e.Y+math.sin(angle)*450,Z=e.Z},1900)
                        local rescued=rlWarpToEve(c,to,math.deg(math.atan(e.Y-to.Y,e.X-to.X)),"verified inactive rescue")
                        st.retryAt=now+15
                        if rescued then st.rescues=(st.rescues or 0)+1;st.since=now;st.bestD=nil;RL_RESCUE.nextWarp=now+3 end
                        rlAggro(c)
                        log(string.format("INACTIVE RESCUE w%d %s idle=%.1f still=%.1f IS=%s moved=%s",wave,className(c),idle,now-st.stillAt,tostring(interaction),tostring(rescued)))
                    end
                    if not pooled and objectState~=0 and (active or down) and idle>=15 and now-(st.diagAt or -100)>=15 then
                        st.diagAt=now
                        log(string.format("RESCUE STATE w%d %s distance=%.1f IS=%s down=%s attack=%s interaction=%s rescues=%d",wave,className(c),targetD,tostring(interaction),tostring(down),tostring(attacking),tostring(interacting),st.rescues or 0))
                    end
                end
                RL_RESCUE.bodies[a]=st
            end
        end
    end
end
function rlRescuePump()
    ExecuteInGameThread(function() safe("inactive rescue",rlRescueTick) end)
    ExecuteWithDelay(500,rlRescuePump)
end
ExecuteWithDelay(500,rlRescuePump)

-- Native life events distinguish a zero-health corpse from an executable, living enemy.
RL_MOB_LIFE = {}
function rlMobLifeEvent(event, address, generation, load)
    if not address or generation ~= rlLoopStartGen or load ~= rlLoadCount
       or not rlRunActive or rlRunOver or rlVictory then return end
    local dead = event == "SP_MobDead"
    RL_MOB_LIFE[address] = {dead=dead,at=os.clock()}
    if dead then
        rlDeadSeenAt = rlDeadSeenAt or {}; rlDeadSeenAt[address] = os.clock()
    else
        local rec=rlEB and rlEB.recs[address]
        if rec then rec.aware=nil end -- A recycled enemy has not fought in its new life.
        if RL_RESCUE then RL_RESCUE.bodies[address]=nil end
        if rlUpSeen then rlUpSeen[address]=nil end   -- (lua479) new life: not seen standing yet
    end
    log("MOB LIFE " .. tostring(address) .. (dead and " zero HP" or " spawned"))
end
function rlMobHook(c)
    if not (valid(c) and RL_TACHY and RL_TACHY.recoveryCallback) then return end
    RL_MOB_HOOKS = RL_MOB_HOOKS or {}
    local cp = try(function() return c:GetClass():GetFullName():gsub("^%S+%s+", "") end)
    if not cp or RL_MOB_HOOKS[cp] then return end
    RL_MOB_HOOKS[cp]=true
    if valid(StaticFindObject(cp .. ":NotifyShowEvent")) then
        local ok,err=hookOnce(cp .. ":NotifyShowEvent",rlShowDispatch)
        log("MOB LIFE class hook " .. cp .. " " .. tostring(ok or err))
    end
end
function rlEnemyMoveBlocked(c, tag)
    if not isEnemyClass(className(c) or "") then return false end
    if bossDef(c) and not AUTOTEST and tag ~= "mob size lift" and tag ~= "tier lift"
       and tag ~= "boss phase return" and tag ~= "boss frozen" and tag ~= "boss hp hold" then return true end   -- (lua448) phase fixes may move a boss
    return rlIsDeadNow(c) or (not AUTOTEST and rlIsDowned(c))
end
function rlTachyRecoveryClock(fallback)
    local time = try(function()
        return StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetTimeSeconds(RL_TACHY.body)
    end)
    return type(time)=="number" and time or fallback
end
function rlTachyCountdown(now)
    local T=RL_TACHY
    if not T.nativeDown then return end
    local clock=rlTachyRecoveryClock(now)
    local dt=math.max(0,clock-(T.downClock or clock))
    T.downClock=clock
    if rlLoopsHold and rlLoopsHold() then return end
    T.downRemaining=math.max(0,(T.downRemaining or 20)-dt)
    local seconds=math.ceil(T.downRemaining)
    if seconds ~= T.downShown then
        T.downShown=seconds
        if T.say then T.say("TACHY IS DOWN",seconds>0 and ("Returns in " .. seconds .. "s") or "Getting up...",true) end
    end
end

if ann then
    ann.onMusicOwnership=function(on,fadeMs)
        if on then rlBgmMute(true)
        else
            RL_BGM_OWNED=false
            RL_BGM_RELEASE_AT=os.clock()+(fadeMs or 1500)/1000+0.15
        end
    end
end

function rlAudioPresetKey(kind)
    ExecuteInGameThread(function() safe("audio preset",function()
        if not (RL_AUDIO and menu and menu.visible and menu.visible()) or rlRunActive or menu.popupOn then return end
        local ok,err=RL_AUDIO.cycle(kind)
        if ok then
            if menu.audioRefresh then menu.audioRefresh() end
            log("SP AUDIO " .. kind .. " " .. RL_AUDIO.label(kind))
        else log("SP AUDIO " .. tostring(err)) end
    end) end)
end
RegisterKeyBind(Key.V,function() rlAudioPresetKey("music") end)
RegisterKeyBind(Key.B,function() rlAudioPresetKey("sounds") end)

-- =====================================================================================================================
-- (lua421) ROUND-1 TEST KIT (Schizo's active tests 2026-11-11). Nothing here changes a run unless a test file / flag says so.
--  * Mods\RoguelikeMode\testboss.txt: one line per run, "<wave-10 boss> <wave-20 boss>" (keys as in generated.lua:
--    RoyalGuards, Scarlet, Raven, Elder, Karakuri ...; "-" = normal pick). Run n of a game session uses line n. Only a boss
--    from that difficulty's pool for that slot is accepted.
--  * debugflag bosstrace: during boss waves a BOSSTRACE line per boss body when its state changes (and every 5 s), every
--    show event a boss body sends, every zone event the mod fires and every mod move of a boss body.
-- =====================================================================================================================
RL_TEST = { forced = {}, last = {}, lastAt = {}, show = {} }
function rlTestReadBosses()
    -- one line per run: "<wave-10 boss> <wave-20 boss>" ("-" = normal pick); run n of this game session uses line n (wraps)
    RL_TEST.forced = {}
    if AT_BOSSCYCLE then   -- (lua468)
        local e, i, n = rlBossCycleEntry()
        local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
        if e and e.d == d then
            RL_TEST.forced[1], RL_TEST.forced[2] = e.a, e.b
            rlBossCycleIndex(i + 1)
            log(string.format("BOSSCYCLE run %d/%d: D%d - wave 10 %s, wave 20 %s", i, n, d, tostring(e.a), tostring(e.b)))
        elseif e then log(string.format("BOSSCYCLE: run is D%d but entry %d wants D%d - normal picks, entry kept", d, i, e.d)) end
        return
    end
    local f = io.open(RL_MOD_DIR .. "\\testboss.txt", "r")
    if not f then return end
    local lines = {}
    for l in f:lines() do
        local a, b = l:match("^%s*([%w_%-]+)%s+([%w_%-]+)")
        if a and not l:match("^%s*#") then lines[#lines + 1] = { a, b } end
    end
    f:close()
    if #lines == 0 then return end
    RL_TEST.runN = (RL_TEST.runN or 0) + 1
    local pick = lines[(RL_TEST.runN - 1) % #lines + 1]
    for slot = 1, 2 do if pick[slot] ~= "-" then RL_TEST.forced[slot] = pick[slot] end end
    log(string.format("TESTBOSS: run %d of this session uses line %d (%s / %s)", RL_TEST.runN, (RL_TEST.runN - 1) % #lines + 1, pick[1], pick[2]))
end
rlTestChooseOrig = rlTestChooseOrig or rlChooseBosses
rlChooseBosses = function(...)
    rlTestChooseOrig(...)
    safe("testboss", function()
        rlTestReadBosses()
        if not next(RL_TEST.forced) then return end
        local pool = GEN and GEN.BOSSPOOL or {}
        local byKey = {}; for _, b in ipairs(pool) do byKey[b.key:lower()] = b end
        local d = rlFinalChallenge and 6 or (rlDifficulty or 1)
        local W = RL_BOSS_POOLS[d] or RL_BOSS_POOLS[1]
        for slot, key in pairs(RL_TEST.forced) do
            local b = byKey[key:lower()]
            if not b then log("TESTBOSS: unknown boss key '" .. key .. "'")
            elseif not (W[slot] and W[slot][b.key]) then log(string.format("TESTBOSS: %s is not in the D%d slot %d pool - ignored", b.key, d, slot))
            else
                rlBossPick = rlBossPick or {}
                rlBossPick[slot] = b
                BOSSES[slot].match = rlBossMatch(b)
                BOSSES[slot].name = b.label
                log(string.format("TESTBOSS: slot %d (wave %d) forced to %s (%s)", slot, BOSSES[slot].wave, b.label, b.key))
            end
        end
    end)
end
function rlTestOn() return RL_FLAGS and RL_FLAGS.bosstrace and rlRunActive and not rlRunOver and rlIsBossWave(wave) end
function rlTestShort(c) return ((className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")) end
function rlTestBossBodies()
    local out, seen = {}, {}
    local function add(c)
        local a = c and valid(c) and try(function() return c:GetAddress() end)
        if a and not seen[a] then seen[a] = true; out[#out + 1] = c end
    end
    if rlBossActor then add(rlBossActor) end
    for a, c in pairs(registry) do
        if valid(c) and (bossBodies[a] or bossDef(c, wave)) then add(c) end
    end
    return out
end
-- the boss's own show events (phase changes, cutscene waits, finisher prompts ...)
do
    local prev = RL_TACHY and RL_TACHY.recoveryCallback
    if prev then
        RL_TACHY.recoveryCallback = function(context, eventTag, custom)
            if RL_FLAGS and RL_FLAGS.bosstrace and rlRunActive and rlIsBossWave(wave) then
                pcall(function()
                    local ev = eventTag:get():ToString()
                    if ev == "SP_WavePhase" or ev == "SP_MobAlive" or ev == "SP_MobDead" then return end
                    local c = context:get()
                    local a = c:GetAddress()
                    if not (a and ((bossBodies and bossBodies[a]) or c == rlBossActor or bossDef(c, wave))) then return end
                    local cu = try(function() return custom:get():ToString() end)
                    local k = tostring(a) .. ev .. tostring(cu)
                    if RL_TEST.show[k] and os.clock() - RL_TEST.show[k] < 1 then return end
                    RL_TEST.show[k] = os.clock()
                    log(string.format("BOSSTRACE show w%d %s: %s %s", wave, rlTestShort(c), ev, cu and cu ~= "None" and cu or ""))
                end)
            end
            return prev(context, eventTag, custom)
        end
    end
end
-- zone events and mod moves while a boss wave runs
rlTestZoneOrig = rlTestZoneOrig or rlRunZoneEvent
rlRunZoneEvent = function(t, alias, ...)
    if rlTestOn() then log(string.format("BOSSTRACE zone event w%d type %s %s", wave, tostring(t), tostring(alias))) end
    return rlTestZoneOrig(t, alias, ...)
end
rlTestMoveOrig = rlTestMoveOrig or rlMoveActor
rlMoveActor = function(c, loc, yaw, tag, ...)
    if rlTestOn() then
        pcall(function()
            local a = c:GetAddress()
            if a and ((bossBodies and bossBodies[a]) or c == rlBossActor or bossDef(c, wave)) then
                log(string.format("BOSSTRACE mod move w%d %s (%s)", wave, rlTestShort(c), tostring(tag)))
            end
        end)
    end
    return rlTestMoveOrig(c, loc, yaw, tag, ...)
end
function rlTestBossTrace()
    ExecuteInGameThread(function() safe("boss trace", function()
        if not rlTestOn() then return end
        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
        for _, c in ipairs(rlTestBossBodies()) do
            if rlMobHook then pcall(rlMobHook, c) end                    -- class show-event hook, as for regular enemies
            local a = try(function() return c:GetAddress() end)
            local l = try(function() return c:K2_GetActorLocation() end)
            local v = try(function() local x = c:GetVelocity(); return math.sqrt(x.X * x.X + x.Y * x.Y) end)
            local st = string.format("is=%s os=%s bat=%s ctrl=%s mm=%s hid=%s col=%s dmg=%s td=%s dead=%s",
                tostring(try(function() return c.InteractionState end)), tostring(try(function() return c.CharacterObjectState end)),
                tostring(try(function() return c:IsBattle() end)), tostring(try(function() local x = c:GetController(); return x ~= nil and valid(x) end)),
                tostring(try(function() return c.CharacterMovement.MovementMode end)), tostring(rlHid(c)),
                tostring(try(function() return c.CapsuleComponent:GetCollisionEnabled() end)), tostring(try(function() return c.bCanBeDamaged end)),
                string.format("%.2f", try(function() return c.CustomTimeDilation end) or -1), tostring(rlIsDeadNow(c)))
            local moving = (v or 0) > 30 and "moving" or "still"
            local key = st .. moving
            if a and (RL_TEST.last[a] ~= key or os.clock() - (RL_TEST.lastAt[a] or 0) >= 5) then
                RL_TEST.last[a], RL_TEST.lastAt[a] = key, os.clock()
                log(string.format("BOSSTRACE w%d %s %s v=%.0f still=%.0fs d=%.0fm %s", wave, rlTestShort(c), st, v or -1,
                    rlStillFor(c) or -1, (l and e) and dist3d(l, e) or -1, (l and string.format("X=%.0f Y=%.0f Z=%.0f", l.X, l.Y, l.Z)) or ""))
            end
        end
    end) end)
    ExecuteWithDelay(1000, rlTestBossTrace)
end
ExecuteWithDelay(15000, rlTestBossTrace)
log("TEST KIT lua421: testboss.txt " .. (io.open(RL_MOD_DIR .. "\\testboss.txt", "r") and "present" or "absent") ..
    ", boss trace " .. ((RL_FLAGS and RL_FLAGS.bosstrace) and "ON" or "off"))

-- =====================================================================================================================
-- (lua422) ROUND-1 FIXES (Schizo's active test 2026-11-11 10:44-10:53, Omega)
-- =====================================================================================================================
-- STALL GUARD. Wave 4 held for 3+ minutes: a CH_M_NA_07 that had fought went back to InteractionState 1 far from the fight
-- (the arena's north edge, ~25 m out) and never came back. IS 1 + "has fought" reads as downed, so every rescue left it
-- alone - but the game's own notice (SP_MobDead) never came, so it was alive. With native phases nothing else moved the
-- run on. Now, on a normal wave whose native phase has not cleared:
--  * an enemy at IS 1 for 15 s that the game has not reported at zero health, more than 5 m from Eve, is warped next to
--    her and pushed at her (twice, 12 s apart); still IS 1 after 45 s -> retired;
--  * if no living enemy is left in the arena for 10 s (the game waits on a body nobody can see), the wave counts as cleared:
--    the next phase starts (waves 9 / 19 hand over to the boss gate).
RL_STALL = { w = -1 }
RL_STALL_RETIRE_S = 20   -- (lua423, Schizo 11:03 'a downed enemy was immediately dragged toward Eve on the ground - I want this gone'): the guard
-- never moves or pushes an IS 1 body any more (a downed body can't be told from an unaware one, and the push drags it along the
-- floor). Arrivals are woken by TRACK / LIMBO as before; an alive body still at IS 1 after 20 s vanishes in a shimmer instead.
RL_STALL_EMPTY_S, RL_STALL_BRING_S = 4, 7      -- (lua423, Schizo 11:02 'wave 4 took too long to trigger': 12 s dead time with 10 / 15)
-- (lua487) G07 fixes 2-3: accepted holder's fight check, last-body pointer and kill, far distance, empty-arena re-check
RL_STRAG_FOUGHT_S, RL_STRAG_POINTER_S, RL_STRAG_KILL_S, RL_STRAG_FAR_M, RL_STALL_RETRY_S = 10, 15, 60, 12, 15
RL_STALL_UNTAGGED_LOG_S = 15   -- (lua487) Settled 13: the 'untagged bodies hold the wave' line at most once per 15 s
function rlStallAlive(c)
    if not valid(c) or rlHid(c) == true or rlIsDeadNow(c) then return false end
    -- (lua426, Schizo 15:11 'it looks like it's warping around invisible enemies') the game parks its pooled bodies, hidden,
    -- at the Omega stage spawn point (X -103 Y 5067, under the floor): those are not enemies. The stall guard, the Omega
    -- zone pull-in and the last-straggler teleport counted them and warped them about (empty shimmers, waves "held").
    if try(function() return c.bCharacterHiddenInGame end) == true then return false end
    if try(function() return c.bHidden end) == true then return false end
    local a = try(function() return c:GetAddress() end)
    local life = a and RL_MOB_LIFE and RL_MOB_LIFE[a]
    if life and life.dead then return false end
    return true
end
function rlStallBodies(anyTag)
    -- (lua487) G07 fix 3: anyTag drops the RL_Mob test (squid summons hold a wave untagged, cause 6) and leaves out the tentacles
    local out, seen = {}, {}
    local function add(c)
        local a = try(function() return c:GetAddress() end)
        if a and not seen[a] then seen[a] = true; out[#out + 1] = c end
    end
    for _, c in ipairs(rlWaveBodies or {}) do if rlStallAlive(c) then add(c) end end
    for a, c in pairs(registry) do
        if rlStallAlive(c) and not bossBodies[a] and c ~= rlBossActor and not bossDef(c) and isEnemyClass(className(c) or "")
           and not (rlRetired and rlRetired[a])
           and (anyTag and not (className(c) or ""):find("^CH_M_NA_14_") or not anyTag and try(function() return c:ActorHasTag(FName("RL_Mob")) end) == true) then
            local l = try(function() return c:K2_GetActorLocation() end)
            if l and dist3d(l, ARENA) <= ARENA_RADIUS_M then add(c) end
        end
    end
    return out
end
function rlStallTick()
    ExecuteInGameThread(function() safe("stall guard", function()
        local S = RL_STALL
        if not (RL_NATIVE_PHASES and rlRunActive and not rlRunOver and not rlVictory) or rlATOld() then S.w = -1; return end
        if rlLoopsHold and rlLoopsHold() then return end
        local w = wave or 0
        if w < 1 or rlIsBossWave(w) or (RL_NATIVE_CLEARED and RL_NATIVE_CLEARED[w]) or w >= WAVES_TO_WIN then S.w = -1; return end
        if rlStarterKept and rlStarterKept() then S.w = -1; return end   -- (lua491) a raid, (online) a joined run: its last straggler is the starter enemy, never brought or killed
        if rlJoinHeld and rlJoinHeld() then S.w = -1; return end   -- (online) a held guest: her starter is never brought or killed
        local now = os.clock()
        if S.w ~= w or S.load ~= rlLoadCount then
            -- (lua487) retryAt replaces done; the straggler records and the last-body clock start again each wave
            S.w, S.load, S.since, S.emptySince, S.isSince, S.brought, S.broughtAt, S.retryAt = w, rlLoadCount, now, nil, {}, {}, {}, nil
            S.strag, S.last, S.untaggedAt = {}, nil, nil
        end
        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
        if not e then return end
        local alive = rlStallBodies()
        S.untagged = false
        if #alive == 0 then   -- (lua487) G07 fix 3: no tagged body left, so look for untagged ones (squid summons, cause 6)
            local un = rlStallBodies(true)
            if #un > 0 then
                S.untagged, alive = true, un
                if now - (S.untaggedAt or -100) >= RL_STALL_UNTAGGED_LOG_S then   -- (lua487) polish: named constant
                    S.untaggedAt = now
                    local nm = {}
                    for _, c in ipairs(un) do nm[#nm + 1] = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "") end
                    log(string.format("STALL GUARD wave %d: no tagged enemy, %d untagged bodies hold the wave (%s)", w, #un, table.concat(nm, ", ")))
                end
            end
        end
        if #alive ~= 1 then S.last = nil end   -- (lua487) the last-body clock stops when a second body appears or the last one dies
        if #alive == 0 then
            S.emptySince = S.emptySince or now
            if now - S.emptySince >= RL_STALL_EMPTY_S and now - S.since >= 8 and now >= (S.retryAt or 0) then
                S.retryAt = now + RL_STALL_RETRY_S   -- (lua487) G07 fix 3: checked again every 15 s (was once per wave)
                local gate = (w == BOSSES[1].wave - 1) or (w == BOSSES[2].wave - 1)
                if gate or RL_STALL_KICK then RL_NATIVE_CLEARED[w] = true end
                log(string.format("STALL GUARD wave %d: no living enemy in the arena for %.0f s but the game still waits -> %s", w,
                    now - S.emptySince, gate and "the boss gate takes over" or (RL_STALL_KICK and "next phase started" or "logged only (no kick)")))
                if not gate and RL_STALL_KICK then   -- (lua426b, Schizo 15:13 'a ridiculous amount of enemies suddenly spawned in'): off.
                    -- Starting the next phase while the game's own phase still waited on a body meant that phase later ran twice
                    -- (its own completion starts the same next phase): double waves. The real cause (spawns at the far stage
                    -- point) is fixed in the data; the guard now only logs here.
                    local ph = rlPh(string.format("RL_Phase_%03d", w))
                    local ok = rlRunZoneEvent(rlPhaseType or 22, ph)
                    if rlNoteKick then rlNoteKick(w, "stall guard") end
                    log(string.format("STALL GUARD wave %d: %s started (%s)", w, ph, tostring(ok)))
                    for _, ms in ipairs({ 2000, 4000, 6000 }) do
                        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() if wave == w and rlRunActive and not rlRunOver and rlArmBatch then pcall(rlArmBatch) end end) end)
                    end
                end
            end
            return
        end
        S.emptySince = nil
        -- (lua425, Schizo 14:51 / 14:53 'wave 4 took too long ... an enemy stuck at the same spawn point', 'same problem end of
        -- wave 5 - the stuck at spawn thing has to be fixed') LAST STRAGGLERS: when at most 2 living enemies hold the wave, one
        -- that is 12 m+ from Eve and has stood still 4 s (awake and idle, or unaware but never in a fight) is teleported 3.5 m
        -- from her inside the warp shimmer - a teleport, never a push along the floor; awake ones are then sent at her. Three
        -- teleports that don't stick (blocked / under the floor) -> retired, so the wave ends.
        -- (lua487) G07 fix 2: the teleport goes through rlWarpToEve, so an engaged (battle, skill) or downed holder is never
        -- moved (lua416, lua385). At most 3 accepted warps per body. The retire after them is gone: it gave a shimmer, a refused
        -- retire and a false 'retired' line every 5 s. The last-body clock below covers every body left far out.
        if #alive <= 2 then
            S.strag = S.strag or {}
            for _, c in ipairs(alive) do
                local a = try(function() return c:GetAddress() end)
                local l = try(function() return c:K2_GetActorLocation() end)
                local d = l and dist3d(l, e) or 0
                local still = rlStillFor and rlStillFor(c) or 0
                local is = try(function() return c.InteractionState end)
                local downed = rlIsDowned and rlIsDowned(c, d)
                local st = a and S.strag[a] or { n = 0, at = -100 }
                if a and l and d > 12 and still >= 4 and not downed and now - st.at >= 5 and st.n < 3 then
                    local was = st.at
                    st.at = now; S.strag[a] = st
                    local cn = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")
                    local ang = math.random() * 6.283
                    local to = { X = e.X + math.cos(ang) * 350, Y = e.Y + math.sin(ang) * 350, Z = e.Z + 60 }
                    local yaw = math.deg(math.atan(e.Y - to.Y, e.X - to.X))
                    local ok, why = rlWarpToEve(c, to, yaw, "last straggler")
                    if ok then
                        st.n, st.arrivedAt, st.fought, st.why = st.n + 1, now, false, nil
                        if is == 0 and rlAggro then pcall(rlAggro, c) end
                        log(string.format("LAST STRAGGLER wave %d: %s %.0f m out, still %.0f s, is=%s (X=%.0f Y=%.0f Z=%.0f) -> teleported to Eve (try %d)",
                            w, cn, d, still, tostring(is), l.X, l.Y, l.Z, st.n))
                    elseif why == "busy" then
                        st.at = was      -- a busy shimmer slot: try again on the next tick
                    else
                        st.why = why     -- refused: never moved
                    end
                end
            end
        end
        -- (lua487) G07 fix 2: an accepted holder that has not run a skill since it arrived has not fought
        for _, c in ipairs(alive) do
            local st = S.strag[try(function() return c:GetAddress() end) or 0]
            if st and st.arrivedAt and not st.fought and try(function() return c:IsRunningSkill() end) == true then st.fought = true end
        end
        if #alive == 1 then
            local c = alive[1]
            local a = try(function() return c:GetAddress() end)
            local l = try(function() return c:K2_GetActorLocation() end)
            if a and l then
                local st = S.strag[a] or { n = 0, at = -100 }; S.strag[a] = st
                local cn = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")
                local kill = RL_FLAGS and RL_FLAGS.stragglerkill
                -- the last body never fought 10 s after its warp: KillMobs (as BOSS FROZEN), or a force kill when untagged
                -- (lua487) polish: both clocks here count from the last unpause (Settled 4). Paused time is no fight time.
                if st.arrivedAt and not st.fought and not st.fired and not st.killed and now - math.max(st.arrivedAt, rlUnpausedAt or st.arrivedAt) >= RL_STRAG_FOUGHT_S then
                    st.fired = true
                    local head = string.format("LAST STRAGGLER wave %d: %s never fought %.0f s after arriving, ", w, cn, RL_STRAG_FOUGHT_S)
                    if not S.untagged then
                        log(head .. "last body -> RL_AE_KillMobs")
                        for k = 0, 2 do
                            ExecuteWithDelay(300 + k * 350, function() ExecuteInGameThread(function()
                                if wave == w and rlRunActive and not rlRunOver then pcall(rlRunZoneEvent, 2, "RL_AE_KillMobs") end
                            end) end)
                        end
                    else   -- KillMobs reaches RL_Mob bodies only (G07 cause 6)
                        log(head .. "untagged (KillMobs cannot reach it) " .. (kill and "-> force kill" or "- force kill off (debugflag stragglerkill)"))
                        if kill then rlForceKill(c, "last straggler", true) end
                    end
                end
                -- the last-body clock: a pointer every 15 s and an in-place kill after 60 s. It never moves the body.
                local d = dist3d(l, e)
                if d > RL_STRAG_FAR_M then
                    if not (S.last and S.last.a == a) then S.last = { a = a, since = now, ptr = -100 } end
                    if now - S.last.ptr >= RL_STRAG_POINTER_S then
                        S.last.ptr = now
                        if ann and ann.splash then pcall(ann.splash, "1 ENEMY LEFT", string.format("%.0f m away", d), { 1, 1, 1 }, 2.0) end
                    end
                    -- (lua487) polish: a skill at any check of this clock makes it a ranged fighter. It is kept (one line), never killed.
                    if try(function() return c:IsRunningSkill() end) == true then S.last.skill = true end
                    local held = now - math.max(S.last.since, rlUnpausedAt or S.last.since)   -- (lua487) polish: from the last unpause
                    if not st.killed and held >= RL_STRAG_KILL_S and S.last.skill then
                        if not st.kept then
                            st.kept = true
                            log(string.format("LAST STRAGGLER wave %d: %s held the wave %.0f s as the last body (%.0f m out, ran a skill) -> kept (a ranged fighter is no straggler)", w, cn, held, d))
                        end
                    elseif not st.killed and held >= RL_STRAG_KILL_S then
                        st.killed = true
                        local still = rlStillFor and rlStillFor(c) or 0
                        local why = st.why or (rlIsDowned and rlIsDowned(c, d) and "downed") or (st.n >= 3 and "3 warps") or (still < 4 and "moving") or "not moved"
                        log(string.format("LAST STRAGGLER wave %d: %s held the wave %.0f s as the last body (%s) %s", w, cn, held, why,
                            kill and "-> force kill" or "- force kill off (debugflag stragglerkill)"))
                        if kill then rlForceKill(c, "last straggler", true) end
                    end
                else
                    S.last = nil
                end
            end
        end
        for _, c in ipairs(alive) do
            local a = try(function() return c:GetAddress() end)
            local is = try(function() return c.InteractionState end)
            if a and is == 1 then
                S.isSince[a] = S.isSince[a] or now
                local dur = now - S.isSince[a]
                local l = try(function() return c:K2_GetActorLocation() end)
                local d = l and dist3d(l, e) or 0
                local cn = (className(c) or "?"):gsub("_Blueprint_C$", ""):gsub("_BP_C$", "")
                local downed = rlIsDowned and rlIsDowned(c, d)
                if dur >= RL_STALL_RETIRE_S then
                    S.isSince[a] = nil
                    local okc, r = pcall(rlRetireBody, c)   -- (lua487) refused for a living body in a player run: say so
                    local retired = okc and r ~= false
                    if retired and l and hz and hz.warpFx then pcall(hz.warpFx, l) end
                    log(string.format("STALL GUARD wave %d: %s alive but %s %.0f s (%.0f m from Eve) -> %s", w, cn, downed and "down" or "unaware", dur, d,
                        retired and "retired" or "retire refused (alive), kept"))
                elseif false and dur >= RL_STALL_BRING_S and d > 5 and (S.brought[a] or 0) < 2 and now - (S.broughtAt[a] or -100) >= 10 then
                    S.brought[a] = (S.brought[a] or 0) + 1; S.broughtAt[a] = now
                    local ang = math.random() * 6.283
                    local to = { X = e.X + math.cos(ang) * 350, Y = e.Y + math.sin(ang) * 350, Z = e.Z + 40 }
                    local yaw = math.deg(math.atan(e.Y - to.Y, e.X - to.X))
                    local ok = pcall(function() c:K2_TeleportTo(to, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) end)
                    if hz and hz.warpFx then pcall(hz.warpFx, to, l) end
                    if rlAggro then pcall(rlAggro, c) end
                    log(string.format("STALL GUARD wave %d: %s alive but unaware %.0f s, %.0f m from Eve -> warped next to her (%d, %s)", w, cn, dur, d, S.brought[a], tostring(ok)))
                end
            elseif a then
                S.isSince[a] = nil
            end
        end
    end) end)
    ExecuteWithDelay(1000, rlStallTick)
end
ExecuteWithDelay(14000, rlStallTick)
if RL_GAP_TAGS then RL_GAP_TAGS[#RL_GAP_TAGS + 1] = "STALL GUARD" end

-- INTRO REPLAY GUARD. On the Omega arena Eve walked onto Scarlet's entrance trigger chasing that enemy (10:51:48): the
-- entrance sequence replayed (sped up), threw Eve to its own start mark and took the camera. Eve is put back 4 m inside
-- the spot she was on, facing the arena centre, and the camera goes back to her.
function rlIntroReplayGuard(name)
    local pawn = getPawn(); if not (pawn and valid(pawn)) then return end
    local at = try(function() return pawn:K2_GetActorLocation() end); if not at then return end
    local dx, dy = ARENA.X - at.X, ARENA.Y - at.Y
    local dd = math.max(1, math.sqrt(dx * dx + dy * dy))
    local back = { X = at.X + dx / dd * 400, Y = at.Y + dy / dd * 400, Z = at.Z + 20 }
    local yaw = math.deg(math.atan(dy, dx))
    local lc = rlLoadCount
    log(string.format("INTRO REPLAY GUARD: %s started at X=%.0f Y=%.0f - Eve goes back there once it ends", tostring(name), at.X, at.Y))
    for _, ms in ipairs({ 450, 1100, 2000 }) do
        ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("intro replay guard", function()
            if rlLoadCount ~= lc or not rlRunActive or rlRunOver then return end
            local p = getPawn(); if not (p and valid(p)) then return end
            local now = try(function() return p:K2_GetActorLocation() end)
            local moved = now and dist3d(now, at) or 0
            if moved > 3 then
                pcall(function() p:K2_TeleportTo(back, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) end)
                log(string.format("INTRO REPLAY GUARD +%d ms: Eve was moved %.0f m by the sequence -> put back", ms, moved))
            end
            local pc = rlGetPC and rlGetPC()
            if pc and valid(pc) then pcall(function() pc:SetViewTargetWithBlend(p, 0.25, 0, 0.0, false) end) end
        end) end) end)
    end
end

-- TACHY RISE. The native get-up snaps her upright (no get-up animation plays for the ally copy). She rises inside a column
-- of light: a ground flash, a pillar of shimmers up to 7 m and the warp shimmer around her body, with the warp sound.
function rlTachyRiseFx()
    local c = RL_TACHY and RL_TACHY.body
    if not (c and valid(c)) then return end
    local l = try(function() return c:K2_GetActorLocation() end); if not l then return end
    -- warpFx plays only when the shimmer is loaded and a slot is free (hazards caps them); the pillar rides on that check
    local okW, played = false, false
    if hz and hz.warpFx then okW, played = pcall(hz.warpFx, l) end
    local comps = {}
    if okW and played and hz.fxAt and hz.BLINK_FX then
        for k = 0, 3 do
            local ok, comp = pcall(hz.fxAt, hz.BLINK_FX, { X = l.X, Y = l.Y, Z = l.Z + 300 + k * 130 }, 2.0 - k * 0.35)
            if ok and comp then comps[#comps + 1] = comp end
        end
        -- the shimmer loops: switch the pillar off after 1.8 s (as hazards' own blinkHold does)
        ExecuteWithDelay(1800, function() ExecuteInGameThread(function()
            for _, comp in ipairs(comps) do pcall(function() if valid(comp) then comp:Deactivate() end end) end
        end) end)
    end
    if hz and hz.shakeCam then pcall(hz.shakeCam, 0.12) end
    log(string.format("TACHY: rise fx (warp shimmer %s, light pillar %d)", tostring(played), #comps))
end

-- (lua423, Schizo 11:04 'enemies are getting stuck in that same spawn zone') OMEGA ENTRANCE ZONE. On Scarlet's stage the game
-- spawns at the stage entrance (~51 m north of the fight) and the path in passes her entrance trigger; arrivals the gate
-- spread misses (re-used pooled bodies) stand out there. Any living, non-boss enemy that is not down and stands more than
-- 20 m from the arena centre for 2 s is moved (warp shimmer, never dragged) to a spot 9 m from the centre on Eve's side.
RL_NKZONE = { far = {} }
function rlNkZoneTick()
    ExecuteInGameThread(function() safe("omega zone", function()
        local Z = RL_NKZONE
        if not (rlArena and rlArena.key == "nk" and rlRunActive and not rlRunOver and not rlVictory) or rlATOld() then Z.far = {}; return end
        if rlLoopsHold and rlLoopsHold() then return end
        local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
        if not e then return end
        local now, seen = os.clock(), {}
        for a, c in pairs(registry) do
            if valid(c) and not bossBodies[a] and c ~= rlBossActor and not bossDef(c) and rlStallAlive(c)
               and not (rlRetired and rlRetired[a]) and isEnemyClass(className(c) or "") and not (rlIsDowned and rlIsDowned(c)) then
                local l = try(function() return c:K2_GetActorLocation() end)
                local dc = l and math.sqrt((l.X - ARENA.X) ^ 2 + (l.Y - ARENA.Y) ^ 2) / 100 or 0
                if l and dc > 20 and dc < 200 then
                    seen[a] = true
                    Z.far[a] = Z.far[a] or now
                    if now - Z.far[a] >= 1 then     -- (lua423e, Schizo 11:11 'entrance explosions triggering but displaying no enemies': arrivals left at the stage entrance come in within ~1 s, inside the warp shimmer)
                        Z.far[a] = now + 6                       -- at most every ~8 s per body
                        local bx, by = e.X - ARENA.X, e.Y - ARENA.Y
                        local bl = math.max(1, math.sqrt(bx * bx + by * by))
                        local ang = math.atan(by / bl, bx / bl) + (math.random() - 0.5) * 1.4
                        local to = { X = ARENA.X + math.cos(ang) * 900, Y = ARENA.Y + math.sin(ang) * 900, Z = ((rlArena and rlArena.floorZ) or ARENA.Z) + 120 }
                        local yaw = math.deg(math.atan(e.Y - to.Y, e.X - to.X))
                        Z.tries = Z.tries or {}
                        Z.tries[a] = (Z.tries[a] or 0) + 1
                        local cn = (className(c) or "?"):gsub("_Blueprint_C$", "")
                        if Z.tries[a] > 3 then
                            -- (lua423b) 11:07 two CH_M_NA_41 under the stage entrance (z -380, 51 m out) were "moved next to Eve"
                            -- 3x by STILL WATCH and never arrived: three failed moves -> retired, so the wave can end
                            local okc, r = pcall(rlRetireBody, c); Z.tries[a] = nil   -- (lua487) refused for a living body in a player run
                            local retired = okc and r ~= false
                            if retired and hz and hz.warpFx then pcall(hz.warpFx, l) end
                            log(string.format("OMEGA ZONE: %s still %.0f m out after 3 moves -> %s", cn, dc, retired and "retired" or "retire refused (alive), kept"))
                        else
                            local ok = pcall(function() c:K2_TeleportTo(to, { Pitch = 0.0, Yaw = yaw, Roll = 0.0 }) end)
                            local l2 = try(function() return c:K2_GetActorLocation() end)
                            local moved = l2 and ((l2.X - to.X) ^ 2 + (l2.Y - to.Y) ^ 2) < 300 * 300
                            if not moved then        -- a refused teleport (blocked / under the floor): a plain no-sweep set
                                pcall(function() c:K2_SetActorLocation(to, false, {}, true) end)
                                l2 = try(function() return c:K2_GetActorLocation() end)
                                moved = l2 and ((l2.X - to.X) ^ 2 + (l2.Y - to.Y) ^ 2) < 300 * 300
                            end
                            if hz and hz.warpFx then pcall(hz.warpFx, to, l) end
                            if try(function() return c.InteractionState end) == 0 and rlAggro then pcall(rlAggro, c) end
                            log(string.format("OMEGA ZONE: %s stood %.0f m from the centre (X=%.0f Y=%.0f Z=%.0f) -> moved in (%s, arrived %s, try %d)",
                                cn, dc, l.X, l.Y, l.Z, tostring(ok), tostring(moved), Z.tries[a]))
                        end
                    end
                end
            end
        end
        for a in pairs(Z.far) do if not seen[a] then Z.far[a] = nil; if Z.tries then Z.tries[a] = nil end end end
    end) end)
    ExecuteWithDelay(1000, rlNkZoneTick)
end
ExecuteWithDelay(16000, rlNkZoneTick)
log("lua422: stall guard, intro replay guard, Tachy rise fx ready")

-- (lua431) AUTOTEST BOSS PHASE TEST: wear the boss down with 10 % pulses instead of the instant kill.
-- Returns true while it owns the wave (the autotest's kill pulse is skipped), false to let the kill pulse run.
RL_BP = { actor = nil, t0 = 0, last = 0, steps = 0, stuck = {}, done = {} }
function rlBossPhaseTick(w)
    local b = rlBossActor
    if not (b and valid(b)) or rlIsDeadNow(b) or rlHid(b) == true then
        if rlBPShield then rlBPShield = false; pcall(function() local p0 = getPawn(); if valid(p0) then p0.bCanBeDamaged = true end end) end   -- (lua434)
        return false
    end
    local ad = try(function() return b:GetAddress() end) or 0
    if RL_BP.stuck[ad] then return false end
    if RL_BP.actor ~= ad then
        RL_BP.actor, RL_BP.t0, RL_BP.last, RL_BP.steps = ad, os.clock(), 0, 0
        log(string.format("BOSSPHASE w%d %s: phase test starts (10 %% pulses every 3 s)", w, className(b)))
    end
    local now = os.clock()
    local el = now - RL_BP.t0
    if el > 150 then
        RL_BP.stuck[ad] = true
        if rlBPShield then rlBPShield = false; pcall(function() local p0 = getPawn(); if valid(p0) then p0.bCanBeDamaged = true end end) end   -- (lua434)
        log(string.format("BOSSPHASE STUCK w%d %s: still up %.0f s after %d pulses (%s) -> kill pulse takes over", w, className(b), el, RL_BP.steps, rlBodyState(b)))
        return false
    end
    pcall(function() local p0 = getPawn(); if valid(p0) then p0.bCanBeDamaged = false end end)   -- (lua434) the idle autotest Eve must survive the fight
    rlBPShield = true
    if now - RL_BP.last < 3 then return true end
    RL_BP.last = now
    local pawn = getPawn(); local here = pawn and try(function() return pawn:K2_GetActorLocation() end)
    local l = try(function() return b:K2_GetActorLocation() end)
    local d = (here and l) and dist3d(l, here) or -1
    -- (lua435) no pull: RL_AE_Dmg10 reaches every RL_Mob; a pull mid phase change may be what breaks it
    if pawn and l and d > 15 and d < 60 and now - (RL_BP.eveAt or -100) > 20 then   -- (lua442) ENGAGE: Eve walks up to the boss
        RL_BP.eveAt = now
        local dx, dy = here.X - l.X, here.Y - l.Y
        local len = math.max(1, math.sqrt(dx * dx + dy * dy))
        pcall(function() pawn:K2_TeleportTo({ X = l.X + dx / len * 400, Y = l.Y + dy / len * 400, Z = l.Z + 60 }, { Pitch = 0.0, Yaw = math.deg(math.atan(-dy, -dx)), Roll = 0.0 }) end)
        log(string.format("BOSSPHASE engage: Eve moved 4 m from %s (was %.0f m)", className(b), d))
    end
    rlRunZoneEvent(2, "RL_AE_Dmg10")
    RL_BP.steps = RL_BP.steps + 1
    log(string.format("BOSSPHASE w%d %s step %d t=%.0fs d=%.0fm %s", w, className(b), RL_BP.steps, el, d, rlBodyState(b)))
    if rlBossHpProbe then pcall(rlBossHpProbe, w, RL_BP.steps) end   -- (lua443)
    return true
end

-- (lua432) BOSS FROZEN under native phases: the boss bodies of the wave all fought and now stand still next to Eve -> kill them the
-- game's way (RL_AE_KillMobs around Eve, after pulling them in), so the native phase clear comes. Royal Guards after 4 s, others 12 s.
RL_BOSS_FROZEN_S, RL_BOSS_FROZEN_RG_S, RL_BOSS_FROZEN_TRIES = 12, 4, 3
rlBossFrozenTry, rlBossFrozenAt = {}, {}
RL_BOSS_ROYAL_NUDGE_S = 30   -- (lua487) a Rael that never fought is nudged again at most once per 30 s
function rlBossFrozenNative(w, bodies0, e)
    local bodies = {}   -- (lua448) only this wave's boss bodies
    for _, c in ipairs(bodies0) do if bossDef(c, w) then bodies[#bodies + 1] = c end end
    if #bodies == 0 or not e then return end
    local need = RL_BOSS_FROZEN_S
    for _, c in ipairs(bodies) do
        if (className(c) or ""):find("^CH_NPC_Rael_") then need = RL_BOSS_FROZEN_RG_S end
    end
    if need == RL_BOSS_FROZEN_RG_S then   -- (lua487) a Rael that never fought is nudged again, never killed: a pair that never engaged is not beaten
        local idle, now = false, os.clock()
        for _, c in ipairs(bodies) do
            local a = try(function() return c:GetAddress() end)
            if a and not rlBiFought[a] and not rlBiEverSkill[a] then
                idle = true
                if now - (rlBiNudgeAt[a] or -100) >= RL_BOSS_ROYAL_NUDGE_S then
                    rlBiNudgeAt[a] = now
                    pcall(rlBossNudge, c)
                    log(string.format("BOSS ROYAL NO-ENGAGE wave %d: %s never fought %.0f s after arrival -> nudged", w, (className(c) or "?"):gsub("_Blueprint_C$", ""), now - (rlBiWaveAt[w] or now)))
                end
            end
        end
        if idle then return end
    end
    for _, c in ipairs(bodies) do
        local a = try(function() return c:GetAddress() end)
        if a and not rlBiFought[a] and not (need == RL_BOSS_FROZEN_RG_S and rlBiEverSkill[a]) then return end   -- (lua487) was lua441's 40 s pass: a Rael counts once it used a skill
        if need == RL_BOSS_FROZEN_RG_S and try(function() return c:IsBattle() end) == true then return end   -- (lua434) Royal Guards: only once out of battle
        local l = try(function() return c:K2_GetActorLocation() end)
        local d = (l and e) and dist3d(l, e) or 1e9
        if rlStillFor(c) < need or (need ~= RL_BOSS_FROZEN_RG_S and d > RL_BOSS_IDLE_NEAR_M) then return end   -- (lua439) Royal Guards: any distance
        if need ~= RL_BOSS_FROZEN_RG_S and l and a then   -- (lua437) same spot for the whole time
            rlBfPos = rlBfPos or {}
            local p = rlBfPos[a]
            if not p or math.abs(p.l.X - l.X) + math.abs(p.l.Y - l.Y) > 150 then rlBfPos[a] = { l = { X = l.X, Y = l.Y }, t = os.clock() }; return end
            if os.clock() - p.t < need then return end
        end
    end
    local key = tostring(rlLoopStartGen) .. ":" .. tostring(w)
    if (rlBossFrozenTry[key] or 0) >= RL_BOSS_FROZEN_TRIES then return end
    if os.clock() - (rlBossFrozenAt[key] or -100) < 6 then return end
    rlBossFrozenPh = rlBossFrozenPh or {}
    if not rlBossFrozenPh[key] then   -- (lua446) first the boss's own phase-2 trigger, then (25 s later) the kill
        local nm1 = (className(bodies[1]) or "?"):gsub("_Blueprint_C$", "")
        local alias
        for k, a in pairs(RL_HPHOLD_ALIAS or {}) do if nm1:find(k, 1, true) then alias = a end end
        if alias then
            rlBossFrozenPh[key] = true
            rlBossFrozenAt[key] = os.clock() + 19   -- next try (the kill) no sooner than 25 s
            log(string.format("BOSS FROZEN wave %d: %s still %.0fs -> phase trigger %s first (kill in 25 s if it stays frozen)", w, nm1, rlStillFor(bodies[1]), alias))
            pcall(rlRunZoneEvent, 2, alias)
            return
        end
    end
    rlBossFrozenTry[key] = (rlBossFrozenTry[key] or 0) + 1
    rlBossFrozenAt[key] = os.clock()
    if need == RL_BOSS_FROZEN_RG_S then   -- (lua487) the Royal Guard rule's own log name
        local s, raels = math.huge, {}
        for _, c in ipairs(bodies) do
            s = math.min(s, rlStillFor(c))
            local cn = className(c) or ""
            if cn:find("^CH_NPC_Rael_") then raels[#raels + 1] = cn:gsub("_Blueprint_C$", "") end
        end
        -- (lua487) polish: 'both Raels' only when two are alive, else the one Rael by name
        local who = (#raels == 2 and "both Raels") or (#raels == 1 and raels[1]) or (#raels .. " Raels")
        log(string.format("BOSS ROYAL FROZEN wave %d: %s out of battle and still %.0f s", w, who, s))
    end
    local nm = {}
    for i, c in ipairs(bodies) do
        nm[#nm + 1] = string.format("%s still %.0fs", (className(c) or "?"):gsub("_Blueprint_C$", ""), rlStillFor(c))
        local l = try(function() return c:K2_GetActorLocation() end)
        if l and dist3d(l, e) > 4 then
            local ang = i * 2.1
            rlMoveActor(c, { X = e.X + math.cos(ang) * 250, Y = e.Y + math.sin(ang) * 250, Z = e.Z + 60 }, 0.0, "boss frozen")
        end
    end
    log(string.format("BOSS FROZEN wave %d (try %d/%d): %s -> pulled next to Eve, RL_AE_KillMobs", w, rlBossFrozenTry[key], RL_BOSS_FROZEN_TRIES, table.concat(nm, ", ")))
    for k = 0, 2 do
        ExecuteWithDelay(300 + k * 350, function() ExecuteInGameThread(function()
            if wave == w and rlRunActive and not rlRunOver then pcall(rlRunZoneEvent, 2, "RL_AE_KillMobs") end
        end) end)
    end
end
-- (lua432) BOSS ENTRANCE SHIELD: Eve takes no damage for a few seconds while a boss makes its entrance
RL_ENTRANCE_SHIELD_S = 6
function rlBossEntranceShield(b)
    local p = getPawn()
    if not valid(p) then return end
    rlShieldGen = (rlShieldGen or 0) + 1
    local g = rlShieldGen
    pcall(function() p.bCanBeDamaged = false end)
    log(string.format("BOSS ENTRANCE SHIELD: Eve can't be hurt for %d s (%s)", RL_ENTRANCE_SHIELD_S, (className(b) or "?"):gsub("_Blueprint_C$", "")))
    ExecuteWithDelay(RL_ENTRANCE_SHIELD_S * 1000, function() ExecuteInGameThread(function()
        if g ~= rlShieldGen then return end
        if rlBPShield then return end   -- (lua437) the phase test keeps Eve unhurtable
        pcall(function() local p1 = getPawn(); if valid(p1) then p1.bCanBeDamaged = true end end)
        log("BOSS ENTRANCE SHIELD: off")
    end) end)
end

-- (lua433) VOICE HELPER AT BOOT: any focus blip from the helper's console happens during the splash, not in the SP menu
if ann and ann.startHelper and not (RL_FLAGS and RL_FLAGS.helperondemand) then
    ExecuteWithDelay(4000, function() ExecuteInGameThread(function() safe("voice helper (boot)", function()
        ann.startHelper()
        log("announcer: voice helper started at boot (lua433)")
    end) end) end)
end

-- (lua438) BOSS PHASE RETURN: bring a phase-changing boss back once its sequence is over (it starts falling far outside the arena)
rlBprN = {}
function rlBossPhaseReturn(c, a)
    local mm = try(function() return c.CharacterMovement.MovementMode end)
    local l = try(function() return c:K2_GetActorLocation() end)
    if not l then return false end
    local dc = math.sqrt((l.X - ARENA.X) ^ 2 + (l.Y - ARENA.Y) ^ 2) / 100
    if dc <= ARENA_RADIUS_M or mm ~= 3 then return false end
    local key = tostring(rlLoopStartGen) .. ":" .. tostring(a)
    rlBprN[key] = (rlBprN[key] or 0) + 1
    if rlBprN[key] > 4 then return false end
    local pawn = getPawn(); local e = pawn and try(function() return pawn:K2_GetActorLocation() end)
    local fz = (rlArena and rlArena.floorZ) or ARENA.Z
    if os.clock() - (rlBprAt or -100) < 2 then return true end   -- (lua448) give a teleport time to land
    rlBprAt = os.clock()
    local tries = { e and { X = e.X + 600, Y = e.Y, Z = e.Z + 150 }, { X = ARENA.X, Y = ARENA.Y, Z = fz + 300 }, SPAWN and { X = SPAWN.X, Y = SPAWN.Y, Z = SPAWN.Z + 300 } }
    local okm, to = false, nil
    for _, d in ipairs(tries) do
        if d then to = d; okm = rlMoveActor(c, d, 0.0, "boss phase return"); if okm then break end end
    end
    if not okm then log("BOSS PHASE RETURN: every teleport was refused") end
    log(string.format("BOSS PHASE RETURN %s: phase change over (falling %.0f m out at X=%.0f Y=%.0f Z=%.0f) -> brought next to Eve (try %d)",
        (className(c) or "?"):gsub("_Blueprint_C$", ""), dc, l.X, l.Y, l.Z, rlBprN[key]))
    return true
end

-- (lua443) BOSSHP: the HUD's boss bars are the only HP readout; log every visible progress bar whose path names a boss / HP / gauge / shield
-- (lua487) it also returns what rlBossHpBar returns (the first visible EnemyInfo HP bar, even with no Percent) from the same pass
function rlBossHpProbe(w, step)
    local out, n, got, v = {}, 0, false, nil
    for _, pb in ipairs(FindAllOf("ProgressBar") or {}) do
        local full = try(function() return pb:GetFullName() end) or ""
        local lf = full:lower()
        local hp = lf:find("progressbar_hp") and not lf:find("playerinfo")   -- (lua444) HP bars only, not Eve's
        local boss = not got and full:find("EnemyInfo", 1, true) and full:find("ProgressBar_HP$")   -- (lua487) rlBossHpBar's bar
        if hp or boss then
            local vis = try(function() return pb:IsVisible() end)
            local pct = try(function() return pb.Percent end)
            if boss and vis ~= false then got, v = true, pct end
            if hp and vis ~= false and pct then
                n = n + 1
                if n <= 12 then
                    local short = full:gsub("^ProgressBar ", ""):gsub("^/[^:]*:", ""):gsub("WidgetTree%.", "")
                    out[#out + 1] = string.format("%s=%.3f", short:sub(-70), pct)
                end
            end
        end
    end
    log(string.format("BOSSHP w%d step %s: %d bar(s) %s", w, tostring(step), n, table.concat(out, " | ")))   -- (lua487) step "hold" from the HP hold scan
    return v
end

-- (lua445) BOSS HP HOLD: the HUD boss bar is the only HP readout; a bar that stops moving while the boss is alive = an immortal hold
-- waiting for a phase-change trigger that never comes in our arena (Raven 60 %). Try the boss's phase effect, then the game's kill.
RL_HPHOLD_PHASE_S, RL_HPHOLD_KILL_S = 30, 75
RL_HPHOLD_ALIAS = { NA_53 = "RL_AE_RavenPhase2", NA_961 = "RL_AE_ScarletPhase2" }   -- (lua449) no Elder: her own change works with BOSS PHASE RETURN
rlHph = {}
function rlBossHpBar()
    for _, pb in ipairs(FindAllOf("ProgressBar") or {}) do
        local full = try(function() return pb:GetFullName() end) or ""
        if full:find("EnemyInfo", 1, true) and full:find("ProgressBar_HP$") and try(function() return pb:IsVisible() end) ~= false then   -- (lua447)
            return try(function() return pb.Percent end)
        end
    end
    return nil
end
function rlBossHpHoldTick(w, bodies0, e)
    local bodies = {}   -- (lua448) only this wave's boss bodies
    for _, c in ipairs(bodies0) do if bossDef(c, w) then bodies[#bodies + 1] = c end end
    if rlBossActor and valid(rlBossActor) and bossDef(rlBossActor, w) then   -- the wave's own boss first
        for i, c in ipairs(bodies) do if c == rlBossActor then table.remove(bodies, i); break end end
        table.insert(bodies, 1, rlBossActor)
    end
    if #bodies == 0 then return end
    if os.clock() - (rlHphScanAt or -100) < 3 then return end   -- (lua447) scan at most every 3 s
    rlHphScanAt = os.clock()
    local rg = false   -- (lua487) a Royal Guard wave writes the BOSSHP line from this scan's one ProgressBar pass
    for _, c in ipairs(bodies) do if (className(c) or ""):find("^CH_NPC_Rael_") then rg = true end end
    local v
    if rg then   -- (lua487) polish: through pcall. A probe error logs one line. The scan goes on with rlBossHpBar's value.
        local okP, pv = pcall(rlBossHpProbe, w, "hold")
        if okP then v = pv else log(string.format("BOSSHP w%d step hold: probe error %s -> rlBossHpBar", w, tostring(pv))); v = rlBossHpBar() end
    else v = rlBossHpBar() end
    local key = tostring(rlLoopStartGen) .. ":" .. tostring(w)
    if not v then   -- (lua469) no HUD boss bar: a boss with a known trigger gets it after 75 s of fight
        local nb = rlHphNoBar or {}; rlHphNoBar = nb
        local nm0 = (className(bodies[1]) or "?"):gsub("_Blueprint_C$", "")
        local alias0
        for k, a in pairs(RL_HPHOLD_ALIAS) do if nm0:find(k, 1, true) then alias0 = a end end
        if alias0 then
            nb[key] = nb[key] or { t = os.clock() }
            if not nb[key].fired and os.clock() - nb[key].t >= 75 and not (rlHph[key] and rlHph[key].phase) then
                nb[key].fired = true
                log(string.format("BOSS HP HOLD wave %d: %s - no boss bar for 75 s -> phase trigger %s", w, nm0, alias0))
                pcall(rlRunZoneEvent, 2, alias0)
            end
        end
        return
    end
    local h = rlHph[key]
    local now = os.clock()
    rlHphLow = rlHphLow or {}   -- (lua470) BOSS LOW HOLD: <= 6 % for 20 s (lua471; was 45), heal blips up to 20 % do not restart the clock
    if v > 0.20 then rlHphLow[key] = nil elseif v <= 0.06 and not rlHphLow[key] then rlHphLow[key] = now end
    if rlHphLow[key] and v >= 0.015 and now - rlHphLow[key] >= (AUTOTEST and 8 or 20) and h and (h.kills or 0) < 3 and now - (h.killAt or -100) > 8 then
        log(string.format("BOSS LOW HOLD wave %d: bar %.3f, at 6 %% or less for %.0f s", w, v, now - rlHphLow[key]))
        h.v = v; h.t = now - (RL_HPHOLD_KILL_S or 75) - 1; h.phase = true   -- hand over to BOSS HP STUCK below
    end
    -- (lua480) BOSS SLIVER HOLD: under 1.5 % for 45 s -> the kill below (the game gets 45 s to finish it itself)
    rlHphTiny = rlHphTiny or {}
    if v >= 0.015 then rlHphTiny[key] = nil elseif not rlHphTiny[key] then rlHphTiny[key] = now end
    if rlHphTiny[key] and now - rlHphTiny[key] >= (RL_HPHOLD_SLIVER_S or 45) and h and (h.kills or 0) < 3 and now - (h.killAt or -100) > 8 then
        log(string.format("BOSS SLIVER HOLD wave %d: bar %.3f under 1.5 %% for %.0f s", w, v, now - rlHphTiny[key]))
        h.v = v; h.t = now - (RL_HPHOLD_KILL_S or 75) - 1; h.phase = true; h.sliver = true
    end
    if not h or math.abs(h.v - v) > 0.004 then rlHph[key] = { v = v, t = now, phase = h and h.phase, kills = h and h.kills or 0, killAt = h and h.killAt }; return end
    if v < 0.015 and not h.sliver then return end
    local held = now - h.t
    local nm = (className(bodies[1]) or "?"):gsub("_Blueprint_C$", "")
    if held >= RL_HPHOLD_PHASE_S and not h.phase then
        h.phase = true
        local alias
        for k, a in pairs(RL_HPHOLD_ALIAS) do if nm:find(k, 1, true) then alias = a end end
        log(string.format("BOSS HP HOLD wave %d: %s bar %.3f unchanged %.0f s -> %s", w, nm, v, held, alias and ("phase trigger " .. alias) or "no phase trigger known"))
        if alias then pcall(rlRunZoneEvent, 2, alias) end
    elseif held >= RL_HPHOLD_KILL_S and (h.kills or 0) < 3 and now - (h.killAt or -100) > 8 then
        h.kills = (h.kills or 0) + 1; h.killAt = now
        for i, c in ipairs(bodies) do
            local l = try(function() return c:K2_GetActorLocation() end)
            if l and dist3d(l, e) > 4 then rlMoveActor(c, { X = e.X + math.cos(i * 2.1) * 250, Y = e.Y + math.sin(i * 2.1) * 250, Z = e.Z + 60 }, 0.0, "boss hp hold") end
        end
        log(string.format("BOSS HP STUCK wave %d (try %d/3): %s bar %.3f unchanged %.0f s -> pulled next to Eve, RL_AE_KillMobs", w, h.kills, nm, v, held))
        for k = 0, 2 do
            ExecuteWithDelay(300 + k * 350, function() ExecuteInGameThread(function()
                if wave == w and rlRunActive and not rlRunOver then pcall(rlRunZoneEvent, 2, "RL_AE_KillMobs") end
            end) end)
        end
    end
end
