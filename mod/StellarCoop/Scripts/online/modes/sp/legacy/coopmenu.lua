-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's coopmenu.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header.
-- coopmenu v22 (SP multiplayer wave 2) = v21 + env.revived (main's rlRevived) for coop v13's revive count.
-- coopmenu v21 (SP multiplayer wave 2) = v20 + env.won (rlVictory) for coop v12's host state win.
-- coopmenu v20 (SP multiplayer final review F1) = v19 + env.hostEnded passes coop v9's won on to rlHostEnded.
-- coopmenu v19 (SP multiplayer stage 1) = v18 + death rules: env.allDown (main's rlAllDown) and env.hostEnded (rlHostEnded) for coop v8.
-- coopmenu v18 (SP multiplayer stage 1) = v17 + drop-in: env.joinAtWave (main's rlJoinAtWave) and env.held (sbo-wave.txt hold) for coop v7.
-- coopmenu v17 (lua488 task P3, 12-03, desktop Claude) = v16 + SBO mode (SBO installed, no autotest.txt): SP's co-op goes over SBO's link (sbonet.lua) and spnet.dll is never loaded (rlCoopSbo = true). The env keeps SP's menu out of the start (inMenu false). canPlay is true: SBO's guest rule, SP's arm sets open. The notices that send the guest to SP's menu (keys menu, row, locked; coop v5 passes the key) are not shown.
-- coopmenu v16 (12-02, desktop Claude, P1 fixes of SP_FIXUP_TRIAGE Step 1) = v15 + runPhase stamps rlCoopPBAt[slot] = os.clock() when the host's alias holds _PB1_ (slot 1) or _PB2_ (slot 2), for main lua487's boss watchdog of a following guest.
-- coopmenu v15 (11-13 02:35, desktop Claude, Schizo 02:28 full co-op) = v14 + follower mode ON by default for a linked guest (the host's phase events drive her waves; debugflag nocoopfollow turns it off; coopfollow still forces it).
-- coopmenu v14 (11-13 02:05, desktop Claude, Schizo 01:58 'Same problem as before') = v13 + the PAD table fixed: v10's comment swallowed the 'up' entry, so the pad poll errored on 'up' every tick while a popup was up and never reached select (A / Cross did nothing since v10; the D-pad still moved through the helper).
-- coopmenu v13 (11-13 02:00, desktop Claude, Schizo 01:52 'Pressing x on search seems to do nothing' / 'Same with host') = v12 without the v7 focus grab: with the focus on the SP menu widget the pad's A / Cross no longer reached IsInputKeyDown (the popup never saw a select) while the game's screen still got it. The game's start popup is handled by main lua481-484 (cancelled, hidden, Esc, Esc ignored here).
-- coopmenu v12 (11-13 01:55, desktop Claude; log 01:42:38: the Esc the helper taps to close a blocked game popup also reached this menu as BACK, so FIND GAMES fell back to the hub) = v11 + an Esc within 1.5 s of that tap (main lua484 sets rlBlockedEscAt) is ignored here (and does not switch the hints to keyboard).
-- coopmenu v11 (11-13 01:55, desktop Claude, Schizo 01:44 'search for game briefly showed a search bit then immediately exited. Exiting should be manual even if no games were found') = v10 + a popup is no longer closed when the SP menu blinks away for a moment (the game's start popup being closed): it waits up to 3 s for the menu and redraws; only a run start or a menu gone for 3 s closes it.
-- coopmenu v10 (11-13 01:50, desktop Claude, Schizo 01:43 'R3 to start alone just pops up the coop menu again') = v9 + while you host and WAIT FOR A PLAYER holds the list, R3 starts alone right away (wait off); View / Create still opens the CO-OP menu. Keyboard: the header says [C] MENU > START ALONE.
-- coopmenu v9 (11-13 01:45, desktop Claude, Schizo 01:36 'the view/create message runs off the screen' / 01:38 'How do you just start the run once you initiate hosting? It's not clear') = v8 + shorter CO-OP header lines (pad: [R3] like the key row; names cut at 16; never past 78 characters) + START ALONE at the top of the host's CO-OP menu while waiting; the header says how ([R3] START ALONE / PRESS A TO START).
-- coopmenu v8 (11-13 01:50, desktop Claude, Schizo 01:31 'What about L3?') = v7 + L3 toggles the Tachy partner on the SP menu (no popup open); spmenu v69 shows the L3 glyph.
-- coopmenu v7 (11-13 01:35, desktop Claude, Schizo 01:27 'selecting search eliminates the entire menu and shows the ... boss rush warning text') = v6 + while a popup is up the pad / keyboard focus sits on the SP menu widget (spmenu v68 grabFocus), so A / Cross never reaches the game's list.
-- coopmenu v6 (11-13 01:25, desktop Claude, Schizo 01:20 FIND GAMES launched a run) = v5 + rlCoopPopClosedAt (popup closed) and rlCoopGateOn (WAIT FOR A PLAYER holding) for main lua481, which cancels the game's start popup while the CO-OP menu owns A / Cross.
-- coopmenu v5 (11-13 01:30, desktop Claude, Schizo 01:09 'When you select host for a coop game there should be the option to sit and wait for someone to join before the match starts. Then, on the finding side, it should display if the game is already in progress or not') = v4 + WAIT FOR A PLAYER (host menu, default ON): while you host and nobody has joined, the difficulty list is locked and the header says so; turn it OFF to start alone + FIND GAMES shows WAITING FOR A PLAYER / IN PROGRESS / FULL, and a game in progress can't be joined (it opens again when the host is back on the menu).
-- coopmenu v4 (11-13 01:20, desktop Claude, Schizo 01:05 'It says d pad moves on the coop menu but the dpad doesn't work. Left stick does however') = v3 + D-pad up / down also read from the audio helper's Announcer\dpad.txt (helper v13: XInput + PlayStation HID); the game's UI takes D-pad presses before IsInputKeyDown sees them. A press seen both ways moves once.
-- coopmenu v3 (11-13 01:10, desktop Claude, Schizo 00:55 popup text past the box edge) = v2 + shorter FIND GAMES tags ('BLADE DANCER // MENU // 1/2', Omega named) for the popup column (spmenu v67).
--[[
  coopmenu v2 (11-12, desktop Claude, Schizo 05:29 "make all navigation possible using the controller only as well as the
  keyboard"): one CO-OP menu (hub) for everything - host public / friends only, find games, join a friend, invite, leave,
  Tachy on / off - driven the same way by pad and keyboard:
    pad (polled from the engine: IsInputKeyDown works for any pad the game supports; UE4SS key binds see only keys)
      View / Create (or R3) opens / closes it; D-pad or left stick up / down move (hold to repeat); A / Cross selects;
      B / Circle goes back (sub-popup -> CO-OP menu -> closed)
    keyboard: C opens / closes; W / S or Up / Down move; Enter selects; Esc / Backspace back; 1-9 pick a row
    shortcuts (keyboard): H host, G find games, J join, N / B cycle games, K next friend, L leave
  While a popup is up the game's Boss Challenge screen under the SP menu is LOCKED (its list and screen widgets disabled,
  plus a blocking input component on top), so Cross / A can't start a run, Circle / B can't leave the menu and the D-pad
  doesn't move the list; it unlocks once the buttons are released. debugflag nocooppad: pad polling off.
  coopmenu v1 (11-12): co-op on spnet.dll - H host (public / friends), G find games (scanning browser), invites, join.

  Moved out of main.lua (lua392-396's rlCoopInit) so other main.lua rounds don't touch it; main.lua's hook passes the
  few locals it needs (L below). Linked: the host picks a difficulty and presses Start; the guest's menu follows
  (coop.lua's host / guest lines). debugflag nocoop: co-op off.   debugflag coopecho: spnet's loopback partner.
]]
local M = {}
-- (v17) coop.lua's notices that send a guest to SP's menu (keys r<run>menu, r<run>row, r<run>locked): not shown in SBO mode
local SBO_QUIET = { menu = true, row = true, locked = true }
-- (v17) SBO mode: SBO installed (main's rlSboInstalled) outside the unattended test loop. main.lua sets AUTOTEST 2.5 s after
-- load, after this init. So autotest.txt is read here by main's rule: a first line "off" turns the loop off.
local function sboMode(modDir)
    if not (RL_SBO and rlSboInstalled and rlSboInstalled()) then return false end
    local f = io.open(modDir .. "\\autotest.txt", "r")
    if not f then return true end
    local first = f:read("*l") or ""
    f:close()
    return first:lower():find("^%s*off") ~= nil
end
M.VERSION = 2
M.RESCAN_S = 20
M.LOBBY_DATA_S = 2

-- L: { log, safe, try, valid, menu(), bcList(), ann(), wave(), GEN(), BOSSES(), DIFFICULTIES(), FIRST_RL_INDEX(), dir }
function M.init(L)
    local log, safe, try, valid = L.log, L.safe, L.try, L.valid
    if RL_FLAGS and RL_FLAGS.nocoop then log("COOP: off (debugflag nocoop)"); return end
    local ok, C = pcall(dofile, L.dir .. "coop.lua")
    if not (ok and type(C) == "table") then log("COOP: coop.lua not loaded: " .. tostring(C)); return end
    local okn, N = pcall(dofile, L.dir .. "spnet.lua")
    if not (okn and type(N) == "table") then log("COOP: spnet.lua not loaded: " .. tostring(N)); return end
    local modDir = RL_MOD_DIR or L.dir:gsub("[/\\]Scripts[/\\]?$", "")
    -- (v17) SBO mode: SP's co-op goes over SBO's link (sbonet.lua). spnet.dll is never loaded: SBO owns Steam.
    local sbo = sboMode(modDir)
    local net
    if sbo then
        local oks, SN = pcall(dofile, L.dir .. "sbonet.lua")
        if not (oks and type(SN) == "table") then log("COOP: sbonet.lua not loaded: " .. tostring(SN)); return end
        net = SN.new({ dir = modDir, sbo_dir = RL_SBO.sbo_dir(), log = log })
    else
        net = N.new({ dir = modDir, log = log })
    end
    rlCoopSbo = sbo
    rlCoopC = C
    rlCoop = C.new({ net = net, log = log })
    log(string.format("COOP: coopmenu v%d, bridge v%s, %s %s", M.VERSION, C.VERSION, sbo and "sbonet" or "spnet", net.available() and "loaded" or ("unavailable: " .. tostring(net.why))))
    if RL_FLAGS and RL_FLAGS.coopecho then rlCoop.request("loopback on") end
    local function menu() return L.menu() end
    local function menuUp() local m = menu(); return m and m.visible and m.visible() end
    local function inRun() return (rlRunActive or rlRunArmed) and true or false end
    local function wave() return L.wave() or 0 end

    -- the host's two bosses on the guest: kept, and applied whenever bosses are (re)chosen before the sub-boss
    function rlCoopApplyBosses(why)
        local keys, GEN, BOSSES = rlCoopBossKeys, L.GEN(), L.BOSSES()
        if not (keys and rlBossPick and GEN and GEN.BOSSPOOL) then return false end
        if wave() >= (BOSSES[1].wave or 10) - 1 then return false end
        local byKey = {}
        for _, b in ipairs(GEN.BOSSPOOL) do byKey[tostring(b.key):lower()] = b end
        local changed = {}
        for slot = 1, 2 do
            local b = byKey[keys[slot]]
            if b and rlBossPick[slot] ~= b then
                rlBossPick[slot] = b; BOSSES[slot].match = rlBossMatch(b); BOSSES[slot].name = b.label
                changed[#changed + 1] = string.format("wave %d = %s", BOSSES[slot].wave, b.label)
            end
        end
        if #changed > 0 then log("COOP bosses from the host (" .. tostring(why) .. "): " .. table.concat(changed, ", ")) end
        return true
    end
    local function selectRow(d, omega)
        rlLastPicked = d
        rlAutoOmega = omega and true or nil
        local list = L.bcList()
        if not (list and valid(list)) then return end
        local i = L.FIRST_RL_INDEX() + d - 1
        if omega and RL_OMEGA_ITEM then i = L.FIRST_RL_INDEX() + #L.DIFFICULTIES() end
        local item = try(function() return list:GetItemAt(i) end)
        pcall(function() list:SetSelectedIndex(i); list:NavigateToIndex(i) end)
        local bc = rlBcLive and rlBcLive()
        if bc and item then pcall(function() bc:RestoreFocusToListView(list, item) end) end
        if rlSyncFinalSel then pcall(rlSyncFinalSel, i) end
        log(string.format("COOP: menu moved onto the host's difficulty %d%s", d, omega and " (Omega)" or ""))
    end
    local env = {
        inMenu = function() return not sbo and menuUp() and not inRun() end,   -- (v17) SBO mode: SBO starts the run, never SP's menu
        inRun = inRun,
        arena = function() return rlRunActive and rlCoopArenaLc ~= nil and rlCoopArenaLc == rlLoadCount end,
        runDiff = function() return rlDifficulty end,
        omega = function() return rlFinalChallenge and true or false end,
        bossKeys = function()
            if not (rlBossPick and rlBossPick[1] and rlBossPick[2]) then return nil end
            return rlBossPick[1].key, rlBossPick[2].key
        end,
        wave = wave,
        over = function() return (rlRunOver or rlVictory) and true or false end,
        won = function() return rlVictory == true end,   -- (v21) the host's line says win (coop v12)
        selectRow = selectRow,
        setBosses = function(k1, k2) rlCoopBossKeys = { k1, k2 }; pcall(rlCoopApplyBosses, "host line"); return true end,
        canPlay = function(d, omega)
            if sbo then return true end   -- (v17) SBO mode: SBO's guest rule (SP's arm sets open, sbo.lua S.arm)
            local m = menu()
            if not (m and m.unlocked) then return true end
            return m.unlocked(omega and 6 or d) and true or false
        end,
        followOn = function() return (RL_FLAGS and RL_FLAGS.coopfollow) or not (RL_FLAGS and RL_FLAGS.nocoopfollow) end,   -- (v15) on by default
        joinAtWave = function(w) return rlJoinAtWave(w) end,   -- (v18) drop-in: main moves the counter and names the phase to start
        held = function() if rlWaveFile then rlWaveFile("hold") end end,   -- (v18) sbo-wave.txt says hold while she waits
        revived = function(k) if rlRevived then rlRevived(k) end end,   -- (v22) SBO's group revived us (coop v13)
        allDown = function() if rlAllDown then rlAllDown() end end,         -- (v19) SBO's fail=alldown fails the host's run
        hostEnded = function(won) if rlHostEnded then rlHostEnded(won) end end,   -- (v19) the host's end ends hers (ended=host); (v20) won: the host cleared wave 20
        runPhase = function(t, alias)
            rlCoopApplying = true
            local okp, r = pcall(rlRunZoneEvent, t, alias)
            rlCoopApplying = false
            -- (v16) the host's boss event: main's boss watchdog counts its 60 s notice from this stamp
            local pb = tostring(alias):match("_PB([12])_")
            if pb then rlCoopPBAt = rlCoopPBAt or {}; rlCoopPBAt[tonumber(pb)] = os.clock() end
            if rlArmBatch then for _, ms in ipairs({ 2000, 4000, 6000 }) do
                ExecuteWithDelay(ms, function() ExecuteInGameThread(function() if rlRunActive and not rlRunOver then pcall(rlArmBatch) end end) end)
            end end
            return okp and r
        end,
        notice = function(big, small, key)
            -- (v17) SBO mode: SBO starts the guest's run. A notice that sends her to SP's menu is not shown.
            if sbo and SBO_QUIET[tostring(key):match("^r%d+(%a+)$") or ""] then log("COOP notice not shown (SBO mode)"); return end
            -- on the menu the message goes on the menu's header line for 5 s (a splash would be hidden under the menu)
            if menuUp() then
                rlCoopFlash = { text = "CO-OP  //  " .. tostring(small or big):upper(), till = os.clock() + 5 }
                return
            end
            local ann = L.ann()
            if ann and ann.splash then safe("coop notice", function() ann.splash(big, small or "", { 0.35, 0.9, 1.0 }, 4.0) end) end
        end,
    }

    -- ---------- popups (spmenu's invitePopup: up to 9 numbered rows, lit = highlighted) ----------
    -- rlCoopPop = { kind = "hub" | "host" | "invite" | "games", rows = all rows, sel = highlighted, first = window start,
    --               parent = the popup B / Esc goes back to }. A row = { name, tag, act = fn | nil }.
    local DIFF_TAG = { "WARMING UP", "BRING IT ON", "BLADE DANCER", "DON'T BLINK", "NIGHTMARE", "OMEGA" }   -- (v3) + Omega
    local function gameTag(g)   -- (v5) waiting / in progress / full first (Schizo 01:09)
        local d = g.diff and (DIFF_TAG[g.diff] or ("LEVEL " .. g.diff)) or nil
        if g.state == "run" then return "IN PROGRESS" .. (d and (" - " .. d) or "") end
        if (g.members or 1) >= (g.max or 2) then return "FULL" end
        return "WAITING FOR A PLAYER"
    end
    local lockGame          -- defined below (the game's screen ignores input while a popup is up)
    local popOpen           -- forward
    local function popClose(why)
        if rlCoopPop then log("COOP: popup closed (" .. tostring(why or "-") .. ")"); rlCoopPopClosedAt = os.clock() end   -- (v6)
        rlCoopPop = nil
        local m = menu()
        if m and m.invitePopup then pcall(m.invitePopup, nil) end
        lockGame(false)
    end
    rlCoopPopClose = popClose
    local function request(word, okText)
        local okr, err = rlCoop.request(word)
        if okr and okText then env.notice("CO-OP", okText) elseif not okr then env.notice("CO-OP", tostring(err)) end
        return okr
    end
    local function joinRow(lobby, name)
        return function() popClose("join"); request("join " .. lobby, "Joining " .. tostring(name) .. "...") end
    end
    -- the rows of each popup, from the bridge's status right now
    local function rowsFor(P, s)
        if P.kind == "hub" then
            local rows = {}
            if not s.online then
                rows[#rows + 1] = { name = "CO-OP UNAVAILABLE", tag = tostring(net.why or "spnet.dll missing"):upper():sub(1, 40) }
            elseif s.steam ~= "ready" then
                rows[#rows + 1] = { name = "WAITING FOR STEAM...", tag = "" }
            elseif s.linked then
                rows[#rows + 1] = { name = "LEAVE CO-OP", tag = "LINKED WITH " .. tostring(rlCoop.friend()):upper(), act = function() popClose("leave"); request("leave", "Leaving the session") end }
            elseif s.role == "creating" or s.role == "joining" then
                rows[#rows + 1] = { name = "CANCEL", tag = s.role == "creating" and "CREATING YOUR GAME..." or "JOINING...", act = function() popClose("cancel"); request("leave") end }
            elseif s.mode == "host" then
                if rlCoopWait ~= false then   -- (v9) the obvious way to start without a partner
                    rows[#rows + 1] = { name = "START ALONE", tag = "STOP WAITING, PICK A RUN", act = function()
                        rlCoopWait = false; popClose("start alone")
                        rlCoopFlash = { text = "CO-OP  //  NOT WAITING  //  PICK A DIFFICULTY, PRESS A TO START", till = os.clock() + 8 }
                        log("COOP: START ALONE -> wait for a player OFF")
                    end }
                end
                rows[#rows + 1] = { name = "WAIT FOR A PLAYER: " .. (rlCoopWait ~= false and "ON" or "OFF"),   -- (v5)
                    tag = rlCoopWait ~= false and "RUN STARTS ONCE THEY JOIN" or "YOU CAN START ALONE", act = function()
                        rlCoopWait = (rlCoopWait == false); P.sig = nil
                        log("COOP: wait for a player " .. (rlCoopWait and "ON" or "OFF"))
                    end }
                rows[#rows + 1] = { name = "INVITE A FRIEND", tag = "STEAM FRIENDS ONLINE", act = function() popOpen("invite", P) end }
                rows[#rows + 1] = { name = "STOP HOSTING", tag = s.lobbyMode == "public" and "PUBLIC GAME" or "FRIENDS-ONLY GAME", act = function() popClose("leave"); request("leave", "Stopped hosting") end }
            elseif s.mode == "guest" then
                rows[#rows + 1] = { name = "LEAVE", tag = "CONNECTING TO THE HOST...", act = function() popClose("leave"); request("leave") end }
            else
                rows[#rows + 1] = { name = "HOST A PUBLIC GAME", tag = "ANYONE CAN FIND IT", act = function() popClose("host"); request("host public") end }
                rows[#rows + 1] = { name = "HOST A FRIENDS-ONLY GAME", tag = "STEAM FRIENDS CAN JOIN", act = function() popClose("host"); request("host friends") end }
                rows[#rows + 1] = { name = "FIND GAMES", tag = "SEARCH EVERY REGION", act = function() popOpen("games", P) end }
                for i, f in ipairs(rlCoop.hosting()) do
                    if i > 3 then break end
                    rows[#rows + 1] = { name = "JOIN " .. tostring(f.name):upper(), tag = "STEAM FRIEND HOSTING", act = joinRow(f.lobby, f.name) }
                end
            end
            if rlTachySetOn and RL_TACHY then
                rows[#rows + 1] = { name = "TACHY PARTNER: " .. (RL_TACHY.on and "ON" or "OFF"), tag = "CPU PARTNER FOR YOUR RUNS", act = function()
                    rlTachySetOn(not RL_TACHY.on)
                    local m = menu(); if m and m.tachyHint then pcall(m.tachyHint, RL_TACHY.on) end
                    P.sig = nil
                end }
            end
            rows[#rows + 1] = { name = "CLOSE", tag = "", act = function() popClose("close") end }
            return rows, "CO-OP"
        elseif P.kind == "host" then
            return { { name = "PUBLIC GAME", tag = "ANYONE CAN FIND IT", act = function() popClose("host"); request("host public") end },
                     { name = "FRIENDS ONLY", tag = "STEAM FRIENDS CAN JOIN", act = function() popClose("host"); request("host friends") end } },
                "HOST A CO-OP GAME"
        elseif P.kind == "invite" then
            local rows = {}
            for _, f in ipairs(rlCoop.inviteList(30) or {}) do
                local id, name = f.id, f.name
                rows[#rows + 1] = { name = name, tag = f.tag, act = function()
                    popClose("invite")
                    request("invite " .. id, "Invite sent to " .. tostring(name) .. " - they accept it in Steam, or find you with G")
                end }
            end
            if #rows == 0 then rows[1] = { name = "NO STEAM FRIEND ONLINE", tag = "" } end
            return rows, "INVITE A FRIEND  //  " .. (s.lobbyMode == "public" and "PUBLIC GAME" or "FRIENDS-ONLY GAME")
        else   -- games
            if s.search ~= "scanning" and os.clock() - (P.scanAt or 0) > M.RESCAN_S then P.scanAt = os.clock(); rlCoop.request("find") end
            local rows = {}
            for _, g in ipairs(s.games or {}) do
                local open = g.state ~= "run" and (g.members or 1) < (g.max or 2)
                local busy = g.state == "run" and "That game is already in progress - it opens again when the host is back on the menu" or "That game is full"
                rows[#rows + 1] = { name = g.host, tag = gameTag(g), lit = open, game = true,
                    act = open and joinRow(g.lobby, g.host) or function() env.notice("CO-OP", busy) end }   -- (v5)
            end
            local dots = string.rep(".", 1 + math.floor(os.clock() * 2) % 3)
            local title
            if s.search == "scanning" and #rows == 0 then title = "FIND GAMES  //  SCANNING ALL REGIONS" .. dots
            elseif s.search == "scanning" then title = string.format("FIND GAMES  //  %d FOUND  //  REFRESHING%s", #rows, dots)
            elseif s.search == "failed" then title = "FIND GAMES  //  SEARCH FAILED - TRYING AGAIN SOON"
            else title = string.format("FIND GAMES  //  %d OPEN GAME%s", #rows, #rows == 1 and "" or "S") end
            if #rows == 0 then rows[1] = s.search == "scanning" and { name = "SEARCHING" .. dots, tag = "" } or { name = "NO OPEN GAMES RIGHT NOW", tag = "HOST ONE FROM THE CO-OP MENU" } end
            return rows, title
        end
    end
    -- the footer: what the player's last device does here
    local function hintFor(P)
        if rlCoopDevice == "pad" then
            return P.parent and "[D-PAD] MOVE      [A / CROSS] SELECT      [B / CIRCLE] BACK" or "[D-PAD] MOVE      [A / CROSS] SELECT      [B / CIRCLE] CLOSE"
        end
        local quick = P.kind == "games" and "[1-9] JOIN" or "[1-9] PICK"
        return "[W] [S] MOVE      [ENTER] SELECT      [ESC] " .. (P.parent and "BACK" or "CLOSE") .. "      " .. quick
    end
    local function refreshPop(s)
        local P = rlCoopPop
        if not P then return end
        if inRun() then popClose("run start"); return end
        if not menuUp() then   -- (v11) a blink of the SP menu no longer closes the popup
            P.goneAt = P.goneAt or os.clock()
            if os.clock() - P.goneAt > 3.0 then popClose("menu gone") end
            P.sig = nil      -- redraw when the menu is back
            return
        end
        P.goneAt = nil
        if P.kind == "invite" and s.mode ~= "host" then popClose("not hosting"); return end
        local rows, title = rowsFor(P, s)
        P.rows = rows
        P.sel = ((P.sel or 1) - 1) % #rows + 1
        P.first = math.max(1, math.min(P.first or 1, P.sel))
        if P.sel > P.first + 8 then P.first = P.sel - 8 end
        local shown = {}
        for i = P.first, math.min(#rows, P.first + 8) do
            local r = rows[i]
            shown[#shown + 1] = { name = r.name, tag = (i == P.sel and r.act) and (">  " .. tostring(r.tag)) or r.tag, lit = i == P.sel and r.act ~= nil }
        end
        local hint = hintFor(P)
        local sig = { title, hint }
        for _, r in ipairs(shown) do sig[#sig + 1] = tostring(r.name) .. "|" .. tostring(r.tag) .. "|" .. tostring(r.lit) end
        sig = table.concat(sig, ",")
        P.list = shown
        if sig ~= P.sig then
            P.sig = sig
            local m = menu()
            if not (m and m.invitePopup and m.invitePopup(shown, hint, title)) then popClose("popup not built") end
        end
    end
    popOpen = function(kind, parent)
        rlCoopPop = { kind = kind, sel = 1, first = 1, scanAt = os.clock(), parent = parent and parent.kind or nil }
        if kind == "games" then rlCoop.request("find") end
        lockGame(true)
        refreshPop(rlCoop.status)
        if rlCoopPop then log("COOP: " .. kind .. " popup open") end
    end
    local function popMove(d)
        local P = rlCoopPop
        if not P or not P.rows then return end
        local n = #P.rows
        for _ = 1, n do   -- skip rows with no action (labels)
            P.sel = ((P.sel or 1) - 1 + d) % n + 1
            if P.rows[P.sel].act then break end
        end
        P.sig = nil
        refreshPop(rlCoop.status)
    end
    local function popSelect(i)
        local P = rlCoopPop
        if not P or not P.rows then return end
        local r = P.rows[i or P.sel]
        if r and r.act then r.act() end
        if rlCoopPop == P then P.sig = nil; refreshPop(rlCoop.status) end
    end
    local function popBack()
        local P = rlCoopPop
        if not P then return end
        if P.parent then
            local parent = P.parent
            rlCoopPop = nil
            popOpen(parent)
        else popClose("back") end
    end

    -- ---------- the game's screen ignores input while a popup is up ----------
    -- Two locks: the Boss Challenge list and screen widgets are disabled (no D-pad moves, no Accept), and the HUD's input
    -- component goes on top of the controller's input stack, blocking (no Back / tabs / rewards buttons). The engine still
    -- records key states, so the pad poll below keeps working. The lock comes off only once every navigation button is up
    -- again, so the Circle / Esc that closed the popup can't also take the game's screen back a step.
    local lock = { on = false, off = false, upAt = nil }
    local RELEASE_KEYS = { "Gamepad_FaceButton_Bottom", "Gamepad_FaceButton_Right", "Gamepad_Special_Left", "Gamepad_RightThumbstick",
        "Gamepad_DPad_Up", "Gamepad_DPad_Down", "Escape", "Enter", "BackSpace", "SpaceBar" }
    local keyCache = {}
    local function keyDown(pc, name)
        local k = keyCache[name]
        if not k then k = { KeyName = FName(name) }; keyCache[name] = k end
        local ok, r = pcall(function() return pc:IsInputKeyDown(k) end)
        return ok and r == true
    end
    local function applyLock(on)
        local list = L.bcList()
        local bcw = rlBcLive and rlBcLive()
        if list and valid(list) then pcall(function() list:SetIsEnabled(not on) end) end
        if bcw and valid(bcw) then pcall(function() bcw:SetIsEnabled(not on) end) end
        local pc = rlGetPC and rlGetPC()
        local hud = pc and valid(pc) and try(function() return pc.MyHUD end)
        local blocked = false
        if hud and valid(hud) then
            if on then
                pcall(function() hud.InputPriority = 100000 end)
                pcall(function() hud:EnableInput(pc) end)
                blocked = pcall(function() hud.InputComponent.bBlockInput = true end)
            end
        end
        local focus = "-"
        -- (v13) no focus grab any more (v7-v12): it hid A / Cross from the pad poll
        if hud and valid(hud) then
            if on then
            else
                pcall(function() hud:DisableInput(pc) end)
            end
        end
        if not on and list and valid(list) and bcw and valid(bcw) then   -- the list gets its focus back
            pcall(function() local it = list:BP_GetSelectedItem(); if it then bcw:RestoreFocusToListView(list, it) end end)
        end
        log(string.format("COOP: game screen %s (list %s, screen %s, input block %s, menu focus %s)", on and "LOCKED" or "unlocked",
            tostring(list ~= nil), tostring(bcw ~= nil), on and tostring(blocked) or "off", focus))
    end
    lockGame = function(on)
        if on then
            lock.off, lock.upAt = false, nil
            if not lock.on then lock.on = true; applyLock(true) end
        elseif lock.on then
            lock.off = true   -- released by padPoll once the buttons are up
        end
    end
    local function lockRelease(pc)
        if not (lock.on and lock.off) then return end
        local anyDown = false
        if pc then for _, k in ipairs(RELEASE_KEYS) do if keyDown(pc, k) then anyDown = true; break end end end
        if anyDown then lock.upAt = nil; return end
        lock.upAt = lock.upAt or os.clock()
        if os.clock() - lock.upAt >= 0.15 or not pc then
            lock.on, lock.off, lock.upAt = false, false, nil
            applyLock(false)
        end
    end

    -- ---------- the pad, polled from the engine (any controller the game supports; UE4SS key binds see only the keyboard) ----------
    -- View / Create (or R3) opens the CO-OP menu; in a popup: D-pad or left stick up / down move (held: repeats), A / Cross
    -- selects, B / Circle goes back, View / Create closes.
    -- (v10) R3 split off: START ALONE while waiting. (v14) the comment no longer eats the 'up' entry
    local PAD = { open = { "Gamepad_Special_Left" }, r3 = { "Gamepad_RightThumbstick" }, up = { "Gamepad_DPad_Up", "Gamepad_LeftStick_Up" },
        down = { "Gamepad_DPad_Down", "Gamepad_LeftStick_Down" }, select = { "Gamepad_FaceButton_Bottom" }, back = { "Gamepad_FaceButton_Right" },
        tachy = { "Gamepad_LeftThumbstick" } }   -- (v8) L3 toggles the Tachy partner on the SP menu
    local was, heldAt, repAt = {}, {}, {}
    local padLogged = false
    local dpadSeq, lastMoveAt, dpadLogged = nil, -10, false   -- (v4) helper D-pad (Announcer\dpad.txt)
    local function dpadRead()
        local dir = RL_MOD_DIR and (RL_MOD_DIR .. "\\Announcer\\dpad.txt")
        local f = dir and io.open(dir, "r")
        if not f then if dpadSeq == nil then dpadSeq = "none" end; return nil end
        local l = f:read("*l") or ""; f:close()
        local n, d = l:match("^(%d+)%s+(%a)")
        if not n then if dpadSeq == nil then dpadSeq = "none" end; return nil end
        if dpadSeq == nil then dpadSeq = n; return nil end      -- a press from before the popup opened
        if n == dpadSeq then return nil end
        dpadSeq = n
        return (d == "U") and -1 or 1
    end
    local function padPoll()
        if not menuUp() or inRun() or (RL_FLAGS and RL_FLAGS.nocooppad) then
            for k in pairs(was) do was[k] = nil end
            lockRelease(nil)
            return
        end
        local pc = rlGetPC and rlGetPC()
        if not (pc and valid(pc)) then return end
        local now = os.clock()
        local function edge(action)
            local down = false
            for _, k in ipairs(PAD[action]) do if keyDown(pc, k) then down = true; break end end
            local fired = down and not was[action]
            if down and was[action] and (action == "up" or action == "down") then   -- held: repeat
                if now - (heldAt[action] or now) > 0.40 and now - (repAt[action] or 0) > 0.12 then repAt[action] = now; fired = true end
            elseif fired then heldAt[action] = now end
            was[action] = down
            return fired
        end
        local P = rlCoopPop
        if P then   -- (v4) the helper's D-pad
            local mv = dpadRead()
            if mv and now - lastMoveAt > 0.2 then
                lastMoveAt = now; rlCoopDevice = "pad"
                if not dpadLogged then dpadLogged = true; log("COOP: D-pad seen through the audio helper") end
                popMove(mv); lockRelease(pc); return
            end
        else dpadSeq = nil end
        local actions = P and { "open", "r3", "up", "down", "select", "back" } or { "open", "r3", "tachy" }
        for _, a in ipairs(actions) do
            if edge(a) then
                rlCoopDevice = "pad"
                if not padLogged then padLogged = true; log("COOP: pad seen (" .. a .. ")") end
                if a == "tachy" then   -- (v8) L3: Tachy partner on / off (same as T)
                    if rlTachySetOn and RL_TACHY then
                        rlTachySetOn(not RL_TACHY.on)
                        local m = menu(); if m and m.tachyHint then pcall(m.tachyHint, RL_TACHY.on) end
                        log("COOP: L3 -> Tachy partner " .. (RL_TACHY.on and "ON" or "OFF"))
                    end
                elseif a == "r3" and not rlCoopPop and rlCoopGateOn == true then   -- (v10) R3 while waiting = START ALONE
                    rlCoopWait = false
                    rlCoopFlash = { text = "CO-OP  //  NOT WAITING  //  PICK A DIFFICULTY, PRESS A TO START", till = os.clock() + 8 }
                    log("COOP: R3 -> START ALONE (wait for a player OFF)")
                elseif a == "open" or a == "r3" then
                    if rlCoopPop then popClose("pad") else popOpen("hub") end
                elseif a == "up" then if now - lastMoveAt > 0.2 or was.up then lastMoveAt = now; popMove(-1) end
                elseif a == "down" then if now - lastMoveAt > 0.2 or was.down then lastMoveAt = now; popMove(1) end
                elseif a == "select" then popSelect()
                elseif a == "back" then popBack() end
                break
            end
        end
        lockRelease(pc)
    end
    local function padLoop()
        ExecuteInGameThread(function() safe("coop pad", padPoll) end)
        ExecuteWithDelay(menuUp() and 40 or 400, padLoop)
    end
    ExecuteWithDelay(3000, padLoop)

    -- ---------- the menu's header line ----------
    local lastTag = nil
    local gateOn = false        -- (v5) WAIT FOR A PLAYER is holding the difficulty list
    local function gateSet(on)
        local list = L.bcList()
        local bcw = rlBcLive and rlBcLive()
        if on then
            if list and valid(list) and try(function() return list:GetIsEnabled() end) ~= false then pcall(function() list:SetIsEnabled(false) end) end
            if bcw and valid(bcw) and try(function() return bcw:GetIsEnabled() end) ~= false then pcall(function() bcw:SetIsEnabled(false) end) end
        else
            if list and valid(list) then pcall(function() list:SetIsEnabled(true) end) end
            if bcw and valid(bcw) then pcall(function() bcw:SetIsEnabled(true) end) end
            if list and valid(list) and bcw and valid(bcw) then
                pcall(function() local it = list:BP_GetSelectedItem(); if it then bcw:RestoreFocusToListView(list, it) end end)
            end
        end
    end
    local lastData = {}
    local dataAt = -100
    local function menuTag()
        local s = rlCoop.status
        refreshPop(s)
        if lock.on and not rlCoopPop then lockGame(false) end   -- safety: never leave the screen locked without a popup
        -- the browser shows what the host is doing: keep the lobby's sp_diff / sp_state current
        if s.mode == "host" and os.clock() - dataAt > M.LOBBY_DATA_S then
            dataAt = os.clock()
            local d = inRun() and rlDifficulty or rlLastPicked
            local want = { sp_diff = d and tostring(d) or "-", sp_state = inRun() and "run" or "menu" }
            for k, v in pairs(want) do if lastData[k] ~= v then lastData[k] = v; rlCoop.lobbyData(k, v) end end
        elseif s.mode ~= "host" then lastData = {} end
        if not menuUp() then return end
        -- (v5) WAIT FOR A PLAYER: hosting, nobody joined yet, toggle on -> the difficulty list can't start a run
        local wantGate = s.online and s.mode == "host" and not s.linked and rlCoopWait ~= false and not inRun()
        if wantGate then
            if not gateOn then gateOn = true; rlCoopGateOn = true; log("COOP: waiting for a player - difficulty list locked") end
            if not lock.on then gateSet(true) end
        elseif gateOn then
            gateOn = false; rlCoopGateOn = false; log("COOP: difficulty list unlocked (" .. (s.linked and "player joined" or "no longer waiting") .. ")")
            if s.linked then rlCoopFlash = { text = "CO-OP  //  " .. tostring(rlCoop.friend()):upper():sub(1, 16) .. " JOINED  //  PICK A DIFFICULTY", till = os.clock() + 6 } end
            if not lock.on then gateSet(false) end
        end
        if s.noticeN and s.noticeN ~= rlCoopNoticeN then
            if rlCoopNoticeN ~= nil and s.noticeText and s.noticeText ~= "" then rlCoopFlash = { text = "CO-OP  //  " .. s.noticeText:upper(), till = os.clock() + 6 } end
            rlCoopNoticeN = s.noticeN
        end
        local pad = rlCoopDevice == "pad"
        local openKey = pad and "[R3] CO-OP MENU" or "[C] CO-OP MENU"   -- (v9) was [VIEW / CREATE]
        local function nm16(x) x = tostring(x or ""):upper(); return #x > 16 and (x:sub(1, 15) .. ".") or x end
        local t
        if rlCoopFlash and os.clock() < rlCoopFlash.till then t = rlCoopFlash.text
        elseif not s.online then t = nil
        elseif s.steam ~= "ready" then t = "CO-OP  //  WAITING FOR STEAM..."
        elseif rlCoopPop then t = "CO-OP  //  " .. (pad and "[D-PAD] MOVE  //  [A / CROSS] SELECT  //  [B / CIRCLE] BACK" or "[W] [S] MOVE  //  [ENTER] SELECT  //  [ESC] BACK")
        elseif s.linked then
            t = string.format("CO-OP  //  WITH %s  //  %s  //  %s", nm16(rlCoop.friend()),
                s.mode == "host" and "YOU START THE RUN" or "HOST STARTS THE RUN", openKey)   -- (v9) shorter
        elseif s.role == "creating" then t = "CO-OP  //  CREATING YOUR GAME..."
        elseif s.role == "joining" then t = "CO-OP  //  JOINING...  //  " .. openKey
        elseif s.mode == "host" then
            t = string.format("CO-OP  //  %s GAME  //  %s  //  %s", s.lobbyMode == "public" and "PUBLIC" or "FRIENDS-ONLY",
                gateOn and "WAITING FOR A PLAYER" or "PRESS A TO START",
                gateOn and (pad and "[R3] START ALONE" or "[C] MENU > START ALONE") or openKey)   -- (v9, v10)
        elseif s.mode == "guest" then t = "CO-OP  //  CONNECTING TO THE HOST...  //  " .. openKey
        else
            local target = rlCoop.joinTarget()
            t = "CO-OP  //  " .. openKey .. (pad and "" or "  //  [H] HOST  //  [G] FIND GAMES")
                .. (target and ("  //  " .. target.name:upper() .. " IS HOSTING") or "")
        end
        if t and #t > 78 then t = t:sub(1, 76) .. ".." end   -- (v9) never past the screen edge
        if t ~= lastTag then
            lastTag = t
            local m = menu()
            m.coopText = t
            if m.coopTag then pcall(m.coopTag, t) end
        end
    end
    -- ---------- phase events: the host reports them; a follower guest starts none of her own ----------
    local baseZE = rlRunZoneEvent
    rlRunZoneEvent = function(t, alias, ...)
        local a = tostring(alias or "")
        local phase = a:find("_Phase_%d") ~= nil or a:find("_PB[12]_") ~= nil
        if phase and rlCoop and rlCoop.follower and not rlCoopApplying then
            log("COOP follower: own phase event " .. a .. " not started (the host's line drives the waves)")
            return false
        end
        local r = baseZE(t, alias, ...)
        if r and phase and rlCoop and rlCoop.role() == "host" and rlCoop.linked() then rlCoop.mark(t, a) end
        return r
    end
    local function tick()
        ExecuteInGameThread(function()
            safe("coop", function()
                C.step(rlCoop, env)
                if rlCoopBossKeys and not (rlCoop.role() == "guest" and rlCoop.linked()) then rlCoopBossKeys = nil end
            end)
            safe("coop menu", menuTag)
        end)
        ExecuteWithDelay(C.TICK_MS, tick)
    end
    ExecuteWithDelay(3000, tick)

    -- ---------- keys (the same menu as the pad; letter shortcuts on top) ----------
    --   C  the CO-OP menu (everything below is also in it)
    --   in a popup: W / S or Up / Down move, Enter selects, Esc / Backspace back, 1-9 pick that row
    --   shortcuts: H host (popup public / friends; hosting: invite), G find games, J join (highlighted game, or the friend
    --   hosting), N / B cycle, K next friend, L leave
    local function ready(s)
        if not s.online then env.notice("CO-OP", "Co-op is unavailable: " .. tostring(net.why or "spnet.dll missing")); return false end
        if s.steam ~= "ready" then env.notice("CO-OP", "Steam is not ready yet"); return false end
        return true
    end
    local function onKey(word)
        if not menuUp() or inRun() then return end
        if word == "back" and rlBlockedEscAt and os.clock() - rlBlockedEscAt < 1.5 then   -- (v12) the helper's Esc, not the player's
            log("COOP: Esc from the blocked-popup close ignored"); return
        end
        rlCoopDevice = "kb"
        local s = rlCoop.poll()
        local P = rlCoopPop
        if word == "hub" then
            if P then popClose("key") else popOpen("hub") end
        elseif word == "up" or word == "down" then
            if P then popMove(word == "up" and -1 or 1) end
        elseif word == "select" then
            if P then popSelect() end
        elseif word == "back" then
            if P then popBack() end
        elseif word == "host" then
            if P then popClose("key"); return end
            if not ready(s) then return end
            if s.mode == "guest" then env.notice("CO-OP", "You are in someone's game - press L to leave it first"); return end
            if s.role == "creating" then return end
            popOpen(s.mode == "host" and "invite" or "host")
        elseif word == "find" then
            if P and P.kind == "games" then popClose("key"); return end
            if not ready(s) then return end
            if s.linked then env.notice("CO-OP", "You are linked with " .. rlCoop.friend() .. " - press L to leave first"); return end
            if P then popClose("key") end
            popOpen("games")
        elseif word == "next" or word == "prev" then
            if P and P.kind == "games" then popMove(word == "next" and 1 or -1)
            elseif word == "next" then rlCoop.pick = (rlCoop.pick or 1) + 1 end
        elseif word == "join" then
            if P and P.kind == "games" then popSelect(); return end
            if not ready(s) then return end
            if s.mode ~= "none" then env.notice("CO-OP", "Already in a session - press L to leave it first"); return end
            local target = rlCoop.joinTarget()
            if not target then
                env.notice("CO-OP", #(s.ingame or {}) > 0 and (s.ingame[1].name .. " is in Stellar Blade but not hosting - or press G to find a game")
                    or "No Steam friend is hosting - press G to find a game")
                return
            end
            joinRow(target.lobby, target.name)()
        elseif word == "leave" then
            if P then popClose("key") end
            if s.mode == "none" and s.role ~= "joining" then return end
            request("leave", "Leaving the session")
        end
    end
    local function pick(i)
        local P = rlCoopPop
        if not P or not menuUp() or inRun() then return end
        rlCoopDevice = "kb"
        popSelect((P.first or 1) + i - 1)
    end
    local function bind(k, fn) if Key[k] then RegisterKeyBind(Key[k], function() ExecuteInGameThread(function() safe("coop key " .. k, fn) end) end) end end
    bind("C", function() onKey("hub") end)
    bind("H", function() onKey("host") end)
    bind("G", function() onKey("find") end)
    bind("J", function() onKey("join") end)
    bind("L", function() onKey("leave") end)
    bind("K", function() onKey("next") end)
    bind("N", function() onKey("next") end)
    bind("B", function() onKey("prev") end)
    bind("W", function() onKey("up") end)
    bind("S", function() onKey("down") end)
    bind("UP_ARROW", function() onKey("up") end)
    bind("DOWN_ARROW", function() onKey("down") end)
    bind("RETURN", function() onKey("select") end)
    bind("ESCAPE", function() onKey("back") end)
    bind("BACKSPACE", function() onKey("back") end)
    for i, k in ipairs({ "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE" }) do
        bind(k, function() pick(i) end)
        bind("NUM_" .. k, function() pick(i) end)
    end
    M.env, M.onKey, M.pick, M.menuTag, M.padPoll, M.lock = env, onKey, pick, menuTag, padPoll, lock   -- (tests)
end

return M
