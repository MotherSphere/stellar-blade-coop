-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's spmenu.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header,
-- M.TITLE_FONT (Stellar Blade's area-banner face FRAHV_1_Font, as the announcer's headlines) and M.syncOutfits, which writes each version as OutfitDatas (mesh + materials from online/modes/sp/outfits/variants.lua)
-- for the rebuilt SurvivalProtocolOutfits_P that keeps one mesh per group of versions.
-- spmenu v75 (lua493, 12-03, night run) = v74 + the M.RAID_BOSSES comment says that sbo.arm plays kind=raid (lua491) and that the raid fights the tier's drawn final boss. No code change.
-- spmenu v74 (lua492, 12-03, night run) = v73 + a comment: RUNTRACE lines no longer follow the beta flag (main.lua lua492). No code change.
-- spmenu v73 (lua490, 12-03, desktop Claude) = v72 + sbo-catalogue.txt has a raid=<t>|<open 0/1>|<CharacterTable id>|0|0|<hp rate add>|<attack rate add>|<name> line, after the wboss= lines, for each tier in M.RAID_BOSSES (open = the tier cleared once, SBO mode or standalone). M.RAID_BOSSES is empty: no raid= line yet.
-- spmenu v72 (lua489, 12-03, desktop Claude) = v71 + sbo-catalogue.txt has SBO's world tier lines after the tier= lines: world=1, then wtier=<t>|<hp rate add>|<attack rate add>|-|<name> and wboss=<t>|... for tiers 1-3 (M.WORLD_TIERS, M.WORLD_BOSSES; names from init's tiers). Written only with SBO installed, as the rest of the catalogue.
-- spmenu v71 (lua488, 12-03, desktop Claude) = v70 + sbo-catalogue.txt says sbo=1 (SP's SBO-mode version) and one line per tier, tier=<t>|<open 0/1 by SBO mode's rule>|BC_RL_D<t>|<name> (names from main.lua's DIFFICULTIES through init's tiers, Omega = M.FINAL).
-- spmenu v70 (lua486, 12-02, desktop Claude) = v69 + SBO mode: rewards are an owned set (earned by the standalone counts or bought in SBO's shop) that the counts, menu, DekCNS list and tracks read; record(d, what, wave, sbo) puts SBO runs in sbo_* counts; a tier opens with either clear; the reward catalogue for SBO's shop is written to sbo-catalogue.txt.
-- spmenu v69 (11-13 01:50, desktop Claude, Schizo 01:31 'What about L3?') = v68 + the Tachy hint shows L3 (coopmenu v8 toggles Tachy on L3).
-- spmenu v68 (11-13 01:35, desktop Claude) = v67 + M.grabFocus(pc): the CO-OP menu puts the focus on our widget while it is up (coopmenu v7).
-- spmenu v67 (11-13 01:10, desktop Claude, Schizo active test 00:55 'there needs to be an onscreen icon showing which gamepad button brings up the co-op menu' / 'the text needs slight reformatting so the runs stays inside the box') = v66 + a CO-OP key hint (C | R3) before the Tachy hint in the bottom row + the popup's right-hand column starts 70 px further left (room for ~29 characters) and longer tags are cut.
-- spmenu v66: compact saved audio preset card above the music player.
--[[
  spmenu v65 (11-01, desktop Claude) = v64 + a T / TACHY PARTNER ON|OFF hint at the end of the key row (M.tachyHint, main lua398).
  spmenu v64 (11-01, desktop Claude, Schizo 04:03 'a popup so you can just select a player to invite to game') = v63 +
  M.invitePopup(list, hint): numbered friend list over the right side (keys 1-9 in main.lua).
  spmenu v63 (11-01, desktop Claude, Schizo 03:21 'getting this error' with music playing) = v62 + M.warn(nil) clears a
  warning and puts the co-op line / arena tag back.
  spmenu v62 (10-31, desktop Claude, Survival Protocol co-op Phase 1) = v61 + M.coopTag(t): while Stellar Blade Online is
  running, the header line shows the co-op keys / link state (cyan) instead of the arena tag; a warning still wins.
  spmenu v61 (10-31, laptop Claude, grind14 run 1: v60's stages still took 27-39 ms each (icon PNG imports, ~30 ms a row), the first
  stage 87 ms and the last 162 ms) = v60 + (1) the icon files the last build imported are remembered in menu_icons.txt and imported
  first, one by one, in their own stages (each held by a hidden image in the menu so a garbage collection can't free it mid-build);
  (2) the first stage only creates the widget, the header is its own stage; (3) the first full redraw runs on the frame after the
  last stage, with the menu kept invisible until it is drawn.
  spmenu v60 (10-31, laptop Claude, Schizo 10-30 22:58 "make the menu snappier and eliminate the freeze") = v58 + the menu
  build runs as stages over several frames (~12 ms of work per frame) instead of 170-270 ms in one frame; icon files
  that fail to import are remembered and not tried again; a map load drops a half-built menu (M.forget). Switch back:
  no_staged_menu.txt in the RoguelikeMode folder (M.STAGED = false).
]]
--[[
  spmenu v58 (10-26 17:35, desktop Claude, 0.1.4-beta release) = v57 with every tier open by default (OPEN_MAX 6): D1 open, D2-D5 unlock by clearing the tier before, Omega when every reward is collected. open_tiers.txt can still lower it for tests.
]]
--[[
  spmenu v57 (10-26 15:50, desktop Claude, active test crash 15:39) = v56 + the texture caches (tex, bgTex / bgAge / bgQueue) are emptied at every map load (M.forget) and when the loading screen is built: the loading screen reused 'menu_shade_bottom.png' from the cache, imported with the menu widget the map load had just freed -> UE4SS.dll+0x71b7df at the arena load-in.
]]
--[[
  spmenu v56 (10-25 10:30, laptop Claude, laptop unlock grind) = v55 + the icon texture cache (tex) and the background layer cache (bgTex / bgAge / bgQueue) are emptied at every menu build. They held textures imported with the PREVIOUS menu widget as outer and referenced only from Lua; the mod's full GC after every run frees them, and the next build's valid() read a freed texture: stress73 launch 11, 10:06:25, UE4SS.dll+0x71b7df (stack +0xc6d515 / +0x13bc4 / +0x4af68b / +0x1206808 / +0x4adbbf / +0xc62de4) in setupDifficultyList right after "menu: signature icon outfit_sig on row 5", 5 s after "WORLDCENSUS: full garbage collection requested". Cost: icons / background layers are imported again on each open (as on the first open).
  spmenu v55 (10-25 04:00) = v54 + test switch open_tiers.txt "6 all": every reward counts as collected (read only; progress.txt untouched).
  spmenu v54 (10-25 03:30) = v53 without the "(IN CNS AFTER A GAME RESTART)" tail on mid-run outfit unlock banners.
  spmenu v53 (10-25 03:15) = v52 + test unlock: open_tiers.txt "4 unlock" makes the open tiers selectable without clears (progress untouched) + music stop = silence.
  spmenu v52 (10-25 03:15) = v51 + pad play / stop shown as L2 + R2 together (Square opened the game's Boss Rush screen).
  spmenu v51 (10-25 03:05) = v50 + gamepad glyphs in the music box: L2 / R2 change the track, Square (X on Xbox) plays / stops.
  spmenu v47 (10-24 07:45) = v46b + M.loading (per-tier NOW LOADING screen for the arena load-in).
  spmenu v46b (10-24) = v46 with a tighter background texture cache (at most 3 tiers). spmenu v46 (10-24, desktop Claude, 0.1.3 full build) = v45_d2 + per-difficulty parallax backgrounds (art v02) + per-tier arena tag.
  Survival Protocol menu (v25): our own full-screen menu drawn OVER the game's Boss Challenge screen.

  The game's list still does the real work underneath (it is the only thing that can start a run), but it is
  covered: main.lua keeps the game's selection on one of our five rows and calls M.update() with it. This file
  only draws: title, the five difficulties (locked ones dimmed), a row of reward icons per difficulty (2 music
  tracks + 5 outfits, black until unlocked), a detail panel and key hints.

  Progress (unlocks) lives in Mods\RoguelikeMode\progress.txt, one "key=value" per line:
    clears_<d>  = final-boss wins on difficulty d       -> outfits unlocked = min(5, clears)
    subwins_<d> = sub-boss (wave 10) kills on d          -> music tracks unlocked = min(M.MUSIC[d], subwins)
    best_<d>    = best wave reached on d
  Difficulty d (> 1) can be picked once difficulty d-1 has been cleared at least once.
]]

local M = {}
local log, try, valid, safe
local env = {}                               -- (v26) from main: log, sfx, ...
local DIR                                  -- Mods\RoguelikeMode
local FONT_PATHS = { "/Game/Art/Font/Mideum.Mideum", "/Game/Art/Font/Rajdhani-BoldM_Font.Rajdhani-BoldM_Font",   -- (v36, user 10-17 04:21) all body text in the row-subtitle font
    "/Game/Art/Font/AGENCYB.AGENCYB" }   -- (v27) Rajdhani = the title menu font
local fontObj
local K = 1.0                              -- layout scale (set by measure() when the menu is built)

-- (user 10-12 17:14 / 17:24) each wave-10 (sub-boss) win unlocks ONE music track, each wave-20 (final boss) win ONE
-- outfit variant.
-- (user 10-13 03:57, v25) 18 tracks: 2 stage tracks x 5 difficulties + 2 sub-boss + 2 final-boss + 2 mission-success
-- + 2 mission-fail, spread 4/4/3/4/3, plus two TITLE VIDEOS: one on difficulty 3 (unlocks once everything else on
-- difficulty 3 is unlocked) and the "?" mystery on difficulty 5 (video + jukebox, unlocks once EVERYTHING is
-- unlocked). = 9 unlockables on every difficulty (5 outfits + 4 others). Track order per difficulty: see M.TRACKS.
M.MUSIC = { 4, 4, 3, 4, 4, 1 }          -- (v27) D5 gets Nightmare Overdrive; row 6 (Omega) holds Final Boss Overdrive
M.TRACKS = {
    { "d1_a", "d1_b", "win_a", "fail_a" },
    { "d2_a", "d2_b", "win_b", "fail_b" },
    { "d3_a", "d3_b", "sub_a" },
    { "d4_a", "d4_b", "sub_b", "final_a" },
    { "d5_a", "d5_b", "final_b", "d5_c" },
    { "omega_a" },                            -- (v27) unlocks with the OMEGA PROTOCOL clear (alongside the ???)
}
-- (v30, user 10-14 03:35) per outfit: 4 COLOURWAYS (Default, 2 colourways, the signature finish), one per SUB-BOSS
-- win, and the ACCESSORY version of each colourway (same order), one per FINAL-BOSS win - which also unlocks the row's
-- next music track. Omega: its 5th final-boss win adds Omega Prime. DekCNS versions: v1-v4 colourways, v5-v8 (v9)
-- accessory versions.
M.COLOURS_PER_ROW = 4
M.ACC_ROW = { 4, 4, 4, 4, 4, 5 }
M.OUTFITS_PER_DIFF = 4                     -- (old name, still read by some code: colourways per row)
M.OUTFIT_BUILT = 9                         -- versions that exist in the outfit pak
local function nOut(d) return M.COLOURS_PER_ROW end
local function nAcc(d) return M.ACC_ROW[d] or 4 end
M.nOut, M.nAcc = nOut, nAcc
M.VIDEO_DIFF = 3
M.MYSTERY_DIFF = 6                           -- (v29) the Omega row: 5 Valkyrie versions, its track, title video 2, and the JUKEBOX
                                             -- (the very last reward: unlocks once every other reward is collected)
M.OMEGA_COL = { 1.0, 0.30, 0.62 }           -- (v29) Omega icons: crimson-magenta (the Omega arena light) instead of a tier colour
M.MUSIC_PER_DIFF = 4
-- (v26) titles for the listen-in-menu player and the unlock fanfare
M.TITLES = { d1_a = "Sector One Combat", d1_b = "Vector Surge", d2_a = "Arena Protocol", d2_b = "Grid Sector Apocalypse",
    d3_a = "Choked Blade Arena", d3_b = "Steel and Circuit", d4_a = "Grid Sector Carnage", d4_b = "Titan Arena Shutdown",
    d5_a = "Industrial Nightmare Arena", d5_b = "Abyssal Arena", fail_a = "System Failure", fail_b = "Signal Terminated",
    final_a = "Apex Sentinel", final_b = "Apex of the Machine Deity", sub_a = "Cryogenic Arena Fight",
    sub_b = "Subzero Matrix Combat", win_a = "Mission Accomplished", win_b = "Mission Accomplished II",
    d5_c = "Nightmare Overdrive", omega_a = "Final Boss Overdrive" }
-- (v29) version names = the DekCNS version names (v1..v5); the menu shows "<outfit>: <version>"
M.OUTFIT_BASE = { "Obsidian Catsuit", "Vanguard Suit", "Misa Harness", "Lily Sport Set", "Royal Gown", "Starlight Valkyrie" }   -- (user 10-14 02:38) Misa and Lily swapped
M.OUTFIT_VERSIONS = {        -- DekCNS order: colourways 1-4, then their accessory versions
    { "Default", "Midnight Sapphire", "Rose Quartz", "Black Gold", "Default + Cat Ears", "Midnight Sapphire + Cat Ears", "Rose Quartz + Cat Ears", "Black Gold + Cat Ears" },
    { "Default", "Crimson Ops", "Arctic Cobalt", "Neon Runner", "Default + Respirator", "Crimson Ops + Respirator", "Arctic Cobalt + Respirator", "Neon Runner + Respirator" },
    { "Default", "Bordeaux", "Pearl", "Black Widow", "Default + Beret", "Bordeaux + Beret", "Pearl + Beret", "Black Widow + Beret" },
    { "Default", "Sakura", "Sunburst", "Black Lily", "Default + Shades", "Sakura + Shades", "Sunburst + Shades", "Black Lily + Shades" },
    { "Default", "Sapphire Court", "White Queen", "Infernal Gold", "Default + Horns", "Sapphire Court + Horns", "White Queen + Horns", "Infernal Gold + Horns" },
    { "Default", "Crimson Star", "Black Ice", "Seraph", "Default + Circlet", "Crimson Star + Circlet", "Black Ice + Circlet", "Seraph + Circlet", "Omega Prime + Circlet" },
}
M.OUTFIT_NAMES = {}          -- [d][version] = "Outfit: version" (menu / fanfare)
for d, base in ipairs(M.OUTFIT_BASE) do
    M.OUTFIT_NAMES[d] = {}
    for k, v in ipairs(M.OUTFIT_VERSIONS[d]) do M.OUTFIT_NAMES[d][k] = k == 1 and base or (base .. ": " .. v) end
end

-------------------------------------------------------------------------------
-- progress file
-------------------------------------------------------------------------------
M.P = {}
-- (lua486) rewards bought in SBO's shop: main.lua sets M.bought (sbo.lua's reader); M.load reads it into boughtSet
M.bought = function() return {} end
local boughtSet = {}
-- (v38, user 10-17 05:10) BETA build: Mods\RoguelikeMode\beta.txt (first line "beta") = only Difficulty 1 is playable;
-- rows 2-6 are shown as "full release" teasers, and only Difficulty 1 rewards exist
M.BETA = false
M.BETA_MAX = 2          -- (lua281 menu, 10-23 Schizo 16:40) the beta opens Difficulty 2 (Great Desert arena) too: rows above this are teasers
-- (v46, Schizo 10-24) the release ships the WHOLE mod and gates the top four tiers (D3, D4, D5, Omega) here, beta.txt or not.
-- Dev / test override: Mods\RoguelikeMode\open_tiers.txt with a number on its first line (e.g. 6 = everything selectable).
M.OPEN_MAX = 6          -- (v58, Schizo 10-26 17:26 "entire mode is technically playable") 0.1.4 opens every tier; each still unlocks by play
local function readOpenMax()
    M.OPEN_MAX = 6
    local f = DIR and io.open(DIR .. "\\open_tiers.txt", "r")
    M.TEST_UNLOCK = false; M.TEST_ALL = false
    if f then
        local l = f:read("*l") or ""; f:close()
        local n = tonumber(l:match("%d+")); if n and n >= 1 and n <= 6 then M.OPEN_MAX = n end
        -- (v53, Schizo 10-25 03:10 "unlock it for me please, we are testing"): "4 unlock" = the open tiers are selectable
        -- without the previous tier's clear; progress.txt is not touched (no fake clears, no reward unlocks)
        M.TEST_UNLOCK = l:lower():find("unlock") ~= nil
        -- (v55, Schizo 10-25 03:53 "open up everything as if all rewards are fully unlocked"): "6 all" = every reward counts as
        -- collected (tiers, Omega, outfits in CNS, tracks, videos, Jukebox) for reading only; progress.txt keeps the real
        -- numbers, no fanfares, no "seen" marks. Remove the word to go back.
        M.TEST_ALL = l:lower():find("all") ~= nil
        if M.TEST_ALL then M.TEST_UNLOCK = true end
    end
end
local function readBeta()
    local f = DIR and io.open(DIR .. "\\beta.txt", "r")
    if not f then M.BETA = false; return end
    local l = f:read("*l") or ""; f:close()
    M.BETA = l:lower():find("^%s*beta") ~= nil
    RL_BETA_TRACE = M.BETA                 -- (v39) beta flag for main.lua; (v74, lua492) RUNTRACE lines need debugflag 'trace' now, beta or not
end
function M.load()
    readBeta(); readOpenMax()
    M.P = {}
    local okB, b = pcall(M.bought); boughtSet = okB and type(b) == "table" and b or {}   -- (lua486) SBO's bought list, read with the progress
    -- (lua486) an unreadable list counts as empty. Log it: the next DekCNS sync drops the bought versions (log is nil before M.init)
    if not okB and log then log("menu: bought list unreadable: " .. tostring(b))
    elseif okB and type(b) ~= "table" and log then log("menu: bought list is not a list: " .. type(b)) end
    local f = DIR and io.open(DIR .. "\\progress.txt", "r")
    if not f then return M.P end
    for line in f:lines() do
        local k, v = line:match("^%s*([%w_]+)%s*=%s*(%-?%d+)")
        if k then M.P[k] = tonumber(v) end
    end
    f:close()
    return M.P
end
function M.save()
    if not DIR then return end
    local keys = {}
    for k in pairs(M.P) do keys[#keys + 1] = k end
    table.sort(keys)
    local f = io.open(DIR .. "\\progress.txt", "w")
    if not f then log("menu: progress.txt not writable"); return end
    f:write("# Survival Protocol progress (edit with care). clears_N = wins on difficulty N, subwins_N = wave-10 boss kills, best_N = best wave\n")
    for _, k in ipairs(keys) do f:write(k .. "=" .. tostring(M.P[k]) .. "\n") end
    f:close()
end
local function raw(k) return M.P[k] or 0 end
local function get(k)
    if M.TEST_ALL and (k:find("^clears_") or k:find("^subwins_") or k == "final_clears") then return 99 end   -- (v55) test: all
    return M.P[k] or 0
end
-- (lua486) a tier opens with a standalone or an SBO clear of the tier before. Omega: "collect everything" standalone,
-- D5 cleared in SBO mode (sbo = true), like the other tiers
function M.unlocked(d, sbo)
    if d > M.OPEN_MAX then return false end
    if d == 6 and not sbo then return M.allCollected() end
    return d == 1 or M.TEST_UNLOCK or get("clears_" .. (d - 1)) + get("sbo_clears_" .. (d - 1)) > 0
end
local function finals(d) return get(d == 6 and "final_clears" or ("clears_" .. d)) end
-- (lua486) owned = earned by the standalone counts or bought. Ids d<tier>_c<k> colourway, d<tier>_a<k> accessory
-- version, d<tier>_t<k> track k of M.TRACKS[tier]. The earned ones go to the lowest versions not bought.
local function ownTier(d, set)
    local function give(n, kind, max, ok)
        for k = 1, max do
            local id = "d" .. d .. "_" .. kind .. k
            if boughtSet[id] then set[id] = true
            elseif n > 0 and (not ok or ok(k)) then set[id] = true; n = n - 1 end
        end
    end
    give(math.min(nOut(d), get("subwins_" .. d)), "c", nOut(d))                    -- (v30) colourways: sub-boss wins
    local oc = 0
    for k = 1, nOut(d) do if set["d" .. d .. "_c" .. k] then oc = oc + 1 end end
    local a = math.min(nAcc(d), finals(d))                                         -- (v30) accessory versions: final-boss wins
    if a <= nOut(d) then a = math.min(a, oc) elseif oc < nOut(d) then a = oc end
    give(a, "a", nAcc(d), function(k) return k <= nOut(d) or oc >= nOut(d) end)    -- Omega Prime needs all 4 colourways
    give(math.min(M.MUSIC[d] or 0, finals(d)), "t", #(M.TRACKS[d] or {}))         -- (v30) final-boss wins
    return set
end
local PREFIX = { colour = "c", accessory = "a", track = "t" }
function M.owned()
    local set = {}
    for id in pairs(boughtSet) do set[id] = true end
    for d = 1, 6 do ownTier(d, set) end
    return set
end
function M.ownedList(d, kind)        -- (lua486) owned version / track indexes of tier d, ascending
    local set, l = ownTier(d, {}), {}
    local max = kind == "colour" and nOut(d) or kind == "accessory" and nAcc(d) or #(M.TRACKS[d] or {})
    for k = 1, max do if set["d" .. d .. "_" .. PREFIX[kind] .. k] then l[#l + 1] = k end end
    return l
end
function M.isOwned(id) return M.owned()[id] == true end
function M.musicCount(d) return #M.ownedList(d, "track") end                      -- (lua486) owned counts
function M.outfitCount(d) return #M.ownedList(d, "colour") end
function M.accCount(d) return #M.ownedList(d, "accessory") end
-- (lua486) the first n owned versions of a kind as a set of indexes: the menu lights these, the fanfare reveals the rest
local function firstOwned(d, kind, n)
    local s = {}
    for i, k in ipairs(M.ownedList(d, kind)) do if i <= n then s[k] = true end end
    return s
end
local function rowDone(d) return M.musicCount(d) >= (M.MUSIC[d] or 0) and M.outfitCount(d) >= nOut(d) and M.accCount(d) >= nAcc(d) end
function M.videoUnlocked() return rowDone(M.VIDEO_DIFF) end       -- title video 1: everything on difficulty 3 unlocked
function M.video2Unlocked() return rowDone(6) end                 -- (v29) title video 2: everything on the Omega row unlocked
function M.unlockedTracks()        -- every unlocked track role (for the campfire / jukebox player); the Jukebox = all of them
    local t, own, all = {}, M.owned(), M.jukeboxUnlocked()                           -- (lua486) the owned tracks
    for d = 1, 6 do for k, role in ipairs(M.TRACKS[d]) do if all or own["d" .. d .. "_t" .. k] then t[#t + 1] = role end end end
    return t
end
-- (v26) FINAL CHALLENGE: opens only when every other reward is collected; clearing it gives the ??? reward
-- (v29) collectProgress() = difficulties 1-5 + title video 1 (opens the Omega Protocol); full = also the Omega row
-- + title video 2 (when that is complete the JUKEBOX unlocks: the final reward)
function M.collectProgress(full)
    local got, total = 0, 0
    for d = 1, full and 6 or 5 do
        got = got + M.musicCount(d) + M.outfitCount(d) + M.accCount(d); total = total + (M.MUSIC[d] or 0) + nOut(d) + nAcc(d)
    end
    got = got + (M.videoUnlocked() and 1 or 0); total = total + 1
    if full then got = got + (M.video2Unlocked() and 1 or 0); total = total + 1 end
    return got, total
end
function M.allCollected() local g, t = M.collectProgress(); return g >= t end
function M.jukeboxUnlocked() local g, t = M.collectProgress(true); return g >= t end
M.mysteryUnlocked = M.jukeboxUnlocked
M.FINAL = { name = "Omega Protocol", sub = "Revenants, faster foes, more hazards", cap = 6 }
local function withFinal(D)
    if #D >= 6 then return D end
    local X = {}
    for i = 1, #D do X[i] = D[i] end
    X[6] = M.FINAL
    return X
end
-- returns a short list of what this event newly unlocked (for the splash / log)
-- (lua486) sbo = nil (standalone) or {guest, open} (a run SBO started): its wins go to the sbo_* counts, which open the
-- next tier but earn no reward. A guest's clear counts only on a tier that was open for them at the start.
function M.record(d, what, wave, sbo)
    M.load()
    local before = { own = ownTier(d, {}), nextOpen = d < 5 and M.unlocked(d + 1), mystery = M.jukeboxUnlocked(), video = M.videoUnlocked(), video2 = M.video2Unlocked(), all = M.allCollected() }
    local pre = sbo and "sbo_" or ""                                                   -- (lua486) SBO mode: its own counts
    local clear = what == "clear" and not (sbo and sbo.guest and not sbo.open)
    if what == "subboss" then M.P[pre .. "subwins_" .. d] = raw(pre .. "subwins_" .. d) + 1 end              -- (v55) real counts, never the test 99
    if clear and d == 6 then M.P[pre .. "final_clears"] = raw(pre .. "final_clears") + 1
    elseif clear then M.P[pre .. "clears_" .. d] = raw(pre .. "clears_" .. d) + 1 end
    if wave and wave > raw("best_" .. d) then M.P["best_" .. d] = wave end
    M.save()
    if what == "clear" or what == "subboss" then pcall(M.syncOutfits) end
    -- (lua486) newly owned = owned now, not before; one line per kind as before, naming the highest new version
    local new, own = {}, ownTier(d, {})
    local function gained(kind, max)
        local last
        for k = 1, max do local id = "d" .. d .. "_" .. kind .. k; if own[id] and not before.own[id] then last = k end end
        return last
    end
    local t, c, a = gained("t", #(M.TRACKS[d] or {})), gained("c", nOut(d)), gained("a", nAcc(d))
    if t then new[#new + 1] = "TRACK UNLOCKED: " .. string.upper(M.TITLES[M.TRACKS[d][t]] or "") end
    local later = ""     -- (v54, Schizo 10-25 03:24: the "(IN CNS AFTER A GAME RESTART)" tail was on screen too briefly to read - removed)
    if c then new[#new + 1] = "OUTFIT UNLOCKED: " .. string.upper((M.OUTFIT_NAMES[d] or {})[c] or "") .. later end
    if a then new[#new + 1] = "OUTFIT UNLOCKED: " .. string.upper((M.OUTFIT_NAMES[d] or {})[nOut(d) + a] or "") .. later end
    if d < 5 and not before.nextOpen and M.unlocked(d + 1) then new[#new + 1] = "NEXT DIFFICULTY UNLOCKED" end
    if not before.video and M.videoUnlocked() then new[#new + 1] = "TITLE VIDEO UNLOCKED" end
    if not before.video2 and M.video2Unlocked() then new[#new + 1] = "TITLE VIDEO 2 UNLOCKED" end
    if not before.mystery and M.jukeboxUnlocked() then new[#new + 1] = "JUKEBOX UNLOCKED - EVERY TRACK" end
    if not before.all and M.allCollected() then new[#new + 1] = "OMEGA PROTOCOL UNLOCKED" end
    return new
end

-- (lua486) the reward catalogue SBO's shop reads: version=1, cleared=<tier>:<clears> (standalone + SBO), then
-- item=<id>|<tier>|<kind>|<owned 0/1>|<needs, or - for none>|<name> for every colour, accessory and track
-- (lua488) after version=1: sbo=1 (SP's SBO-mode version), then tier=<t>|<open 0/1>|<stage row>|<name> per tier. Open by
-- SBO mode's rule (Omega = D5 cleared), the rule SP arms SBO's start with. The stage rows BC_RL_D1..6 are SP's own
-- Boss Challenge rows (its data pak); main.lua passes the tier names (env.tiers = DIFFICULTIES, Omega = M.FINAL).
-- (lua489) SBO's world tiers (tiers 1-3 only; 4-6 stay SP's): world=1, then wtier= (a raised world enemy) and wboss= (a
-- raised story boss) per tier: <t>|<MaxHP rate add>|<attack rate add>|<EffectTable ids or ->|<name>. 0.5 = +50 %.
-- SP's D1-D3 enemies get no stat or effect raise in SP today (speed and size only), so these rates are SP's own picks
-- for the world and the effect field is "-". Bosses get less: their HP already carries the fight.
M.WORLD_TIERS = { { hp = 0.5, atk = 0.2 }, { hp = 1.0, atk = 0.35 }, { hp = 1.5, atk = 0.5 } }
M.WORLD_BOSSES = { { hp = 0.25, atk = 0.1 }, { hp = 0.5, atk = 0.2 }, { hp = 0.75, atk = 0.3 } }
-- (lua490) SBO's raid bosses: raid=<t>|<open 0/1>|<CharacterTable id>|<spawn id>|<spawn index>|<hp rate add>|<attack rate
-- add>|<name> per tier in M.RAID_BOSSES ({char, hp, atk, name}). Open once the tier was cleared (SBO mode or standalone).
-- Spawn key 0 0: SP spawns nothing from this line. A raid (lua491) fights the final boss rlChooseBosses drew for the
-- tier, so the line only feeds SBO's catalogue. Empty: no tier's boss body has a CharacterTable id read from the game's
-- data yet, and SBO hides a tier with no raid= line. Schizo picks one body per tier.
-- (v75) sbo.arm plays kind=raid since lua491 (sbo v4). The lua490 rule 'keep it empty while sbo.arm refuses kind=raid'
-- no longer holds it empty (catalogue_test checks the rule).
M.RAID_BOSSES = {}
function M.catalogueText()
    local own, out = M.owned(), { "version=1", "sbo=1" }
    local D = withFinal(env.tiers or {})
    for d = 1, 6 do out[#out + 1] = table.concat({ "tier=" .. d, M.unlocked(d, true) and 1 or 0, "BC_RL_D" .. d, D[d] and D[d].name or ("Tier " .. d) }, "|") end
    out[#out + 1] = "world=1"
    for _, w in ipairs({ { "wtier", M.WORLD_TIERS }, { "wboss", M.WORLD_BOSSES } }) do
        for d, s in ipairs(w[2]) do out[#out + 1] = table.concat({ w[1] .. "=" .. d, string.format("%g", s.hp), string.format("%g", s.atk), "-", D[d] and D[d].name or ("Tier " .. d) }, "|") end
    end
    local function clears(d) return d == 6 and raw("final_clears") + raw("sbo_final_clears") or raw("clears_" .. d) + raw("sbo_clears_" .. d) end
    for d = 1, 6 do
        local r = M.RAID_BOSSES[d]
        if r then out[#out + 1] = table.concat({ "raid=" .. d, clears(d) > 0 and 1 or 0, r.char, 0, 0, string.format("%g", r.hp), string.format("%g", r.atk), r.name }, "|") end
    end
    for d = 1, 6 do out[#out + 1] = "cleared=" .. d .. ":" .. clears(d) end
    local function item(id, d, kind, needs, name) out[#out + 1] = table.concat({ "item=" .. id, d, kind, own[id] and 1 or 0, needs, name }, "|") end
    for d = 1, 6 do
        for k = 1, nOut(d) do item("d" .. d .. "_c" .. k, d, "colour", "-", M.OUTFIT_NAMES[d][k]) end
        for k = 1, nAcc(d) do
            local prime = k > nOut(d)        -- Omega Prime + Circlet needs the 4 Omega colours
            item("d" .. d .. "_a" .. k, d, prime and "prime" or "accessory", prime and "d6_c1,d6_c2,d6_c3,d6_c4" or "-", M.OUTFIT_NAMES[d][nOut(d) + k])
        end
        for k, role in ipairs(M.TRACKS[d]) do item("d" .. d .. "_t" .. k, d, "track", "-", M.TITLES[role]) end
    end
    return table.concat(out, "\n") .. "\n"
end
M.sbo = nil        -- (lua486) main.lua sets sbo.lua here
function M.writeCatalogue()
    local ok, err = pcall(function() if M.sbo and M.sbo.installed() then M.sbo.write("sbo-catalogue.txt", M.catalogueText()) end end)
    if not ok and log then log("menu: catalogue not written: " .. tostring(err)) end
end

-------------------------------------------------------------------------------
-- widget helpers
-------------------------------------------------------------------------------
local function cls(path) local c = StaticFindObject(path); if not valid(c) then error("class not found: " .. path) end; return c end
local function findFont()
    if fontObj and valid(fontObj) then return fontObj end
    local paths = {}
    for _, p in ipairs(FONT_PATHS) do paths[#paths + 1] = p end   -- (v37) built-in list first: font.txt (Rajdhani) no longer overrides it
    local fh = io.open(DIR .. "\\font.txt", "r")
    if fh then for l in fh:lines() do l = l:gsub("%s+$", ""); if l ~= "" then paths[#paths + 1] = l end end; fh:close() end
    for _, p in ipairs(paths) do
        local f = StaticFindObject(p)
        if not valid(f) then f = try(function() return LoadAsset(p) end) end
        if valid(f) then fontObj = f; return f end
    end
    return nil
end
local fontObjs = {}
local function fontByPath(p)
    if fontObjs[p] and valid(fontObjs[p]) then return fontObjs[p] end
    local f = StaticFindObject(p)
    if not valid(f) then f = try(function() return LoadAsset(p) end) end
    if valid(f) then fontObjs[p] = f; return f end
end
-- (v27 typography pass) opts: spacing = letter spacing (1/1000 em), font = font object path, shadow = false to skip,
-- shadowOff = drop shadow offset in px (default 2)
local function setFont(tb, size, outline, opts)
    opts = opts or {}
    local f = opts.font and fontByPath(opts.font) or findFont()
    local font = tb.Font
    if f then safe("menu font", function() font.FontObject = f end) end
    safe("menu font size", function() font.Size = math.floor(size * K + 0.5) end)
    safe("menu font spacing", function() font.LetterSpacing = opts.spacing or 30 end)
    safe("menu font outline", function()
        font.OutlineSettings.OutlineSize = outline or 0
        font.OutlineSettings.OutlineColor = { R = 0.0, G = 0.0, B = 0.0, A = 1.0 }
    end)
    if opts.shadow ~= false then
        local o = (opts.shadowOff or 2) * K
        safe("menu text shadow", function()
            tb.ShadowOffset = { X = o, Y = o }
            tb.ShadowColorAndOpacity = { R = 0.0, G = 0.0, B = 0.0, A = opts.shadowA or 0.85 }
        end)
    end
end
local function setColor(tb, c, a)
    tb:SetColorAndOpacity({ SpecifiedColor = { R = c[1], G = c[2], B = c[3], A = a or 1.0 }, ColorUseRule = 0 })
end
local function setImg(im, c, a) im:SetColorAndOpacity({ R = c[1], G = c[2], B = c[3], A = a or 1.0 }) end

-- the layout is written for a 1920 x 1080 screen; K (declared at the top) scales it to the real viewport
local function measure(ctx)
    K = 1.0
    local lib = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local ok, err = pcall(function()
        local size = lib:GetViewportSize(ctx)
        local scale = lib:GetViewportScale(ctx)
        if size and size.X and size.X > 0 and scale and scale > 0 then K = (size.X / scale) / 1920.0 end
        log(string.format("menu: viewport %.0f x %.0f, scale %.2f -> layout factor %.2f", size.X, size.Y, scale, K))
    end)
    if not ok then log("menu: viewport size unknown (" .. tostring(err) .. "), layout factor 1") end
    if K < 0.5 or K > 4 then K = 1.0 end
end
local function place(slot, x, y, w, h)
    slot:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 0.0, Y = 0.0 } })
    slot:SetAlignment({ X = 0.0, Y = 0.0 })
    slot:SetPosition({ X = x * K, Y = y * K })
    if w then slot:SetAutoSize(false); slot:SetSize({ X = w * K, Y = h * K }) else slot:SetAutoSize(true) end
end
local function text(tree, canvas, name, x, y, size, outline, opts)
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    place(canvas:AddChildToCanvas(tb), x, y)
    setFont(tb, size, outline, opts)
    tb:SetText(FText(""))
    return tb
end
local function image(tree, canvas, name, x, y, w, h)
    local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName(name))
    place(canvas:AddChildToCanvas(im), x, y, w, h)
    return im
end

-- reward icon textures (PNG files in Mods\RoguelikeMode\Icons, imported once)
local tex = {}
local texMiss = {}       -- (v60) files that failed to import: missing files stay missing, so they are not tried again on every build
local function iconTex(ctx, file)
    if tex[file] and valid(tex[file]) then if M.used then M.used[file] = true end; return tex[file] end
    if texMiss[file] then return nil end
    local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    local t = try(function() return krl:ImportFileAsTexture2D(ctx, DIR .. "\\Icons\\" .. file) end)
    if t and valid(t) then tex[file] = t; if M.used then M.used[file] = true end; return t end
    texMiss[file] = true
    log("menu: icon not loaded: " .. file)
    return nil
end

-------------------------------------------------------------------------------
-- build  (v21.1 look: the game's own animated boss-challenge backdrop shows through on the right; a dark shade on
-- the left carries the menu; the selected row slides out with a glowing band in its tier colour)
-------------------------------------------------------------------------------
local ui = nil
local ROW_Y0, ROW_H = 268, 112
local ICON_X, ICON_S, ICON_GAP = 690, 38, 44
local PANEL_X, PANEL_Y, PANEL_W, PANEL_H = 1230, 668, 620, 300

local function fill(tree, canvas, name)
    local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName(name))
    local s = canvas:AddChildToCanvas(im)
    local ok = pcall(function()
        s:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } })
        s:SetOffsets({ Left = 0.0, Top = 0.0, Right = 0.0, Bottom = 0.0 })
    end)
    if not ok then place(s, -200, -200, 6000, 4000) end
    return im
end
local function brush(w, im, file)
    local t = iconTex(w, file)
    if t then safe("brush " .. file, function() im:SetBrushFromTexture(t, false) end) end
    return t ~= nil
end

-- (v27) swap an icon between its lit artwork and its blacked-out silhouette
local function iconLit(ic, lit)
    if ic.lit == lit then return end
    ic.lit = lit
    if lit or not ic.sil then brush(ic.w, ic.im, ic.file) else brush(ic.w, ic.im, ic.sil) end
end
M.MYSTERY_NAME = "? ? ? ? ? ? ?"
local GREY = { 0.50, 0.52, 0.58 }
-- (v27) row state: "open", "next" (the first locked row: says what unlocks it) or "mystery" (everything below it)
local function rowState(d, n)
    if d > M.OPEN_MAX then return "teaser" end
    if M.unlocked(d) then return "open" end
    for k = 1, d - 1 do if not M.unlocked(k) then return "mystery" end end
    return "next"
end
M.rowState = rowState
local function lockLine(d, D)
    if d == 6 then return string.format("COLLECT EVERY OTHER REWARD TO UNLOCK  (%d / %d)", M.collectProgress()) end
    return "BEAT " .. D[d - 1].name:upper() .. " ONCE TO UNLOCK"
end

M.GALLERY = {
    "/Game/Art/Font/Rajdhani-BoldM_Font.Rajdhani-BoldM_Font", "/Game/Art/Font/Bold.Bold", "/Game/Art/Font/Bold_Lobby_kr.Bold_Lobby_kr",
    "/Game/Art/Font/SubArea.SubArea", "/Game/Art/Font/Mideum.Mideum", "/Game/Art/Font/Nikke_Font.Nikke_Font",
    "/Game/Art/Font/English/FRAHV_1_Font.FRAHV_1_Font", "/Game/Art/Font/AGENCYB.AGENCYB", "/Game/Art/Font/AGENCYR.AGENCYR",
    "/Game/Art/Font/ScriptF.ScriptF", "/Game/Art/Font/Copyright.Copyright", "/Game/Art/Font/English/FZSHANGYTJW_Font.FZSHANGYTJW_Font",
}
M.galleryOn = false
-- (v27 typography) the STELLAR BLADE logo face for the title, a light face for secondary lines, Rajdhani for the rest
M.TITLE_SIZE = 50
M.TITLE_FONT = "/Game/Art/Font/English/FRAHV_1_Font.FRAHV_1_Font"   -- (SBO) SB's area-banner face, as the splash headlines
M.LIGHT_FONT = "/Game/Art/Font/Mideum.Mideum"
function M.toggleGallery()
    M.galleryOn = not M.galleryOn
    if ui and ui.gallery then for _, t in ipairs(ui.gallery) do pcall(function() t:SetRenderOpacity(M.galleryOn and 1 or 0) end) end end
    if ui and ui.panel then for _, x in ipairs({ ui.panel, ui.panelTop, ui.dName }) do pcall(function() x:SetRenderOpacity(M.galleryOn and 0 or 1) end) end end
    if ui and ui.dLines then for _, x in ipairs(ui.dLines) do pcall(function() x:SetRenderOpacity(M.galleryOn and 0 or 1) end) end end
end

-- (v43, user 20:34 "I would rather have buttons and symbols for all the control information"): control hints as key /
-- button glyphs (Icons\kb_*.png, pad_*.png, ps_*.png, 128 px tall) followed by a short label
-- (v45, user 10-18 02:23 "the buttons look kind of cheesy ... make them look more stylish, in terms of layout and
-- cohesive design with the rest of the menu"): HUD-style frames (Icons\hud_*.png, white, tinted here): thin outlines,
-- the selected row's corner brackets, cut corners, one colour. The key / button letters are menu-font text on top, not
-- baked into the images. Each control: keyboard keys | pad buttons, then the label.
local GLYPH_W = { hud_key_w15 = 1.5, hud_key_w24 = 2.4, hud_bumper = 1.5, hud_trigger = 1.25 }
local function ctext(tree, canvas, name, x, y, w, h, size)
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    place(canvas:AddChildToCanvas(tb), x, y + (h - size * 1.45) / 2, w, size * 1.6)
    setFont(tb, size, 0, { spacing = 20, shadow = false })
    pcall(function() tb:SetJustification(1) end)
    pcall(function() tb.Justification = 1 end)
    return tb
end
local function glyphRow(w, tree, canvas, name, x, y, h, size, groups, color)
    local made = {}
    local frameC, letterC = color or { 0.70, 0.73, 0.80 }, { 0.93, 0.95, 0.97 }
    local gap = math.floor(h * 0.12 + 0.5)
    local function glyph(gi, ii, file, letter)
        local iw = math.floor(h * (GLYPH_W[file] or 1.0) + 0.5)
        local im = image(tree, canvas, string.format("%s_%d_%d", name, gi, ii), x, y, iw, h)
        if brush(w, im, file .. ".png") then setImg(im, frameC, 0.95) else setImg(im, { 0, 0, 0 }, 0.0) end
        made[#made + 1] = im
        if letter then
            local ls = (#letter > 1) and math.floor(size * 0.66 + 0.5) or math.floor(size * 0.86 + 0.5)
            local t = ctext(tree, canvas, string.format("%s_%d_%d_l", name, gi, ii), x, y, iw, h, ls)
            t:SetText(FText(letter)); setColor(t, letterC)
            made[#made + 1] = t
        end
        x = x + iw + gap
    end
    for gi, g in ipairs(groups) do
        local ii = 0
        for _, k in ipairs(g.kb or {}) do ii = ii + 1; glyph(gi, ii, k[1], k[2]) end
        if g.pad and #g.pad > 0 then
            x = x + math.floor(h * 0.12)
            local dv = image(tree, canvas, string.format("%s_%d_div", name, gi), x, y + math.floor(h * 0.22), 1, math.floor(h * 0.56 + 0.5))
            setImg(dv, frameC, 0.45); made[#made + 1] = dv
            x = x + math.floor(h * 0.12) + gap
            for _, k in ipairs(g.pad) do ii = ii + 1; glyph(gi, ii, k[1], k[2]) end
        end
        local t = text(tree, canvas, string.format("%s_%d_t", name, gi), x + math.floor(h * 0.18), y + math.floor((h - size * 1.35) / 2), size, 0, { spacing = 40 })
        t:SetText(FText(g.label)); setColor(t, frameC)
        made[#made + 1] = t
        x = x + math.floor(h * 0.18) + math.floor(#g.label * size * 0.72 + 0.5) + math.floor(h * 1.25)
    end
    return made
end
M.HINT_GROUPS = {
    { kb = { { "hud_key", "W" }, { "hud_key", "S" } },   pad = { { "hud_dpad" } },                                    label = "SELECT" },
    { kb = { { "hud_key_w24", "SPACE" } },              pad = { { "hud_ring", "A" }, { "hud_ps_cross" } },          label = "START" },
    { kb = { { "hud_key_w15", "ESC" } },                pad = { { "hud_ring", "B" }, { "hud_ps_circle" } },         label = "BACK" },
    { kb = { { "hud_key", "C" } },                      pad = { { "hud_ring", "R3" } },                              label = "CO-OP" },   -- (v67) opens the CO-OP menu
    { kb = { { "hud_key", "T" } },                      pad = { { "hud_ring", "L3" } },                              label = "TACHY PARTNER  OFF" },   -- (v65) stays LAST (M.tachyHint); (v69) + L3
}
-- (v46, user 02:55 "there doesn't need to be two sets of music control buttons"): the music controls live in the music
-- box only; the bottom row keeps select / start / back
-- (v47, playtest 10-18 03:05): L1/R1 switch the game's hidden Story/Normal/Hard tab and Triangle opens its rewards,
-- so the pad music controls moved to the triggers (L2 / R2 = LT / RT) and Square (X on Xbox)
M.MUSIC_KEY_GROUPS = {
    -- (v48, user 10-18 07:37 "shelve the gamepad buttons for 1.1"): keyboard only for the music controls in 0.1.1
    -- (v51, user 10-25 02:47 "change the tracks for the SP menu jukebox using the gamepad"): pad glyphs back -
    -- L2 / R2 (LT / RT) change the track, Square (X on Xbox) plays / stops; read by the voice helper (pad.txt)
    { kb = { { "hud_key", "A" }, { "hud_key", "D" } },   pad = { { "hud_trigger", "L2" }, { "hud_trigger", "R2" } },      label = "TRACK" },     -- (v52) shorter: the row has to fit the 620 px box
    -- (v52, Schizo 02:57: Square opened the game's Boss Rush screen) play / stop on the pad = L2 + R2 together
    { kb = { { "hud_key", "M" } },                      pad = { { "hud_trigger", "L2" }, { "hud_trigger", "R2" } },      label = "BOTH PLAY/STOP" },
}

-------------------------------------------------------------------------------
-- (v46, 0.1.3 art, Schizo 10-24) per-difficulty backgrounds: 5 parallax layers per tier (L0 sky .. L4 fx), PNGs in
-- Mods\RoguelikeMode\Backgrounds\<tier>\ (art v02, 2048x1152), imported at runtime like the icons. Only the shown tier and
-- the one being faded in are kept (at most 3 tiers of textures); one layer is imported per animation frame so a tier change
-- never loads five 2048 images in one frame. Locked / teaser rows show a darkened sky + far layer only. A 0.4 s crossfade
-- between tiers. menu_motion.txt with "off" on its first line = no drift (reduced motion).
-------------------------------------------------------------------------------
M.BG_TIERS = { "d1", "d2", "d3", "d4", "d5", "omega" }
M.BG_LAYERS = { { "L0_sky", 0.03 }, { "L1_far", 0.08 }, { "L2_mid", 0.18 }, { "L3_near", 0.40 }, { "L4_fx", 0.70 } }
-- (v50, Schizo 10-25 01:43 "the parallax effect needs to be much stronger, it's hardly noticeable"): amplitude 24 -> 90 (the
-- near layer now travels ~125 px instead of ~6), every layer is oversized by its own travel (no edge can show), a faster drift
-- and the row change glides the layers over instead of jumping
M.BG_VER, M.BG_AMP, M.BG_FADE = "v02", 90, 0.4
M.ARENA_TAG = { "ARENA E-04", "ARENA E-05", "ARENA M-11", "ARENA S-04", "ARENA N-05", "ARENA OMEGA" }
local bgTex, bgAge, bgQueue = {}, {}, {}
local function bgFile(t, i) return string.format("%s\\Backgrounds\\%s\\sp_bg_%s_%s_2048x1152_%s.png", DIR, t, t, M.BG_LAYERS[i][1], M.BG_VER) end
local function bgMotion()
    if M.bgMotionOn ~= nil then return M.bgMotionOn end
    M.bgMotionOn = true
    local f = DIR and io.open(DIR .. "\\menu_motion.txt", "r")
    if f then local l = f:read("*l") or ""; f:close(); if l:lower():find("^%s*off") then M.bgMotionOn = false end end
    return M.bgMotionOn
end
local function bgNeed(tier, locked) local n = {}; for i = 1, (locked and 2 or 5) do n[#n + 1] = i end; return n end
local function bgReady(tier, locked)
    local T = bgTex[tier]; if not T then return false end
    for _, i in ipairs(bgNeed(tier, locked)) do if T[i] == nil then return false end end
    return true
end
local function bgLoadOne(ctx)                 -- import the next queued layer (one per call); false = missing file (kept as false)
    local job = table.remove(bgQueue, 1); if not job then return end
    local T = bgTex[job.t]; if not T then T = {}; bgTex[job.t] = T end
    if T[job.i] ~= nil and (T[job.i] == false or valid(T[job.i])) then return end
    local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    local t0 = os.clock()
    local tx = try(function() return krl:ImportFileAsTexture2D(ctx, bgFile(job.t, job.i)) end)
    if tx and valid(tx) then T[job.i] = tx else T[job.i] = false; log("menu: background layer missing: " .. job.t .. " " .. M.BG_LAYERS[job.i][1]) end
    local ms = (os.clock() - t0) * 1000
    M.bgMsMax = math.max(M.bgMsMax or 0, ms); M.bgN = (M.bgN or 0) + 1
    if ms > 60 or M.bgN <= 1 then log(string.format("menu: background %s %s imported in %.0f ms", job.t, M.BG_LAYERS[job.i][1], ms)) end
end
local function bgRequest(tier, locked)
    bgAge[tier] = os.clock()
    for _, i in ipairs(bgNeed(tier, locked)) do
        local T = bgTex[tier]
        local have = T and T[i] ~= nil and (T[i] == false or valid(T[i]))
        local queued = false
        for _, j in ipairs(bgQueue) do if j.t == tier and j.i == i then queued = true end end
        if not have and not queued then bgQueue[#bgQueue + 1] = { t = tier, i = i } end
    end
    -- keep at most 3 tiers of textures: drop the oldest that is not on screen
    for _ = 1, 6 do
        local n, oldest = 0, nil
        for t in pairs(bgTex) do
            n = n + 1
            local busy = t == tier or (ui and ui.bg and (ui.bg.cur == t or ui.bg.next == t))
            if not busy and (not oldest or (bgAge[t] or 0) < (bgAge[oldest] or 0)) then oldest = t end
        end
        if n <= 3 or not oldest then break end
        bgTex[oldest] = nil
    end
end
local function bgBuild(tree, canvas)
    local B = { sets = {}, on = { {}, {} }, cur = nil, next = nil, fadeAt = nil, active = 1 }
    for s = 1, 2 do
        local set = {}
        for i = 1, #M.BG_LAYERS do
            -- (v50) oversized by this layer's own travel (r x amp x 2.2 + 20 px each side) so the drift never shows an edge
            local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName("SP_Bg" .. s .. "_" .. i))
            local m = math.ceil(M.BG_LAYERS[i][2] * M.BG_AMP * 2.2) + 20
            local mh = math.ceil(m * 1080 / 1920)
            place(canvas:AddChildToCanvas(im), -m, -mh, 1920 + 2 * m, 1080 + 2 * mh)
            im:SetRenderOpacity(0)
            set[i] = im
        end
        B.sets[s] = set
    end
    return B
end
-- tier shown for row d (locked rows: darkened sky + far layer)
local function bgWant(d, state)
    local B = ui and ui.bg; if not B then return end
    local tier = M.BG_TIERS[d] or "d1"
    local locked = state ~= "open"
    local key = tier .. (locked and ":L" or "")
    if B.curKey == key or B.nextKey == key then return end
    B.next, B.nextKey, B.nextLocked, B.fadeAt = tier, key, locked, nil
    bgRequest(tier, locked)
end
local function bgFrame(t)
    local B = ui and ui.bg; if not B then return end
    if #bgQueue > 0 then bgLoadOne(ui.w) end
    if B.next and not B.fadeAt and bgReady(B.next, B.nextLocked) then
        local set = B.sets[3 - B.active]
        local T = bgTex[B.next]
        for i, im in ipairs(set) do
            local tx = T[i]
            if tx and valid(tx) and i <= (B.nextLocked and 2 or 5) then
                safe("bg brush", function() im:SetBrushFromTexture(tx, false) end)
                local k = B.nextLocked and 0.28 or 1.0
                setImg(im, { k, k, k * 1.05 }, 1.0); B.on[3 - B.active][i] = true
            else B.on[3 - B.active][i] = false end
        end
        B.fadeAt = t
    end
    local f = 1
    if B.fadeAt then
        f = math.min(1, (t - B.fadeAt) / M.BG_FADE)
        local inc, out = B.sets[3 - B.active], B.sets[B.active]
        for i = 1, #M.BG_LAYERS do
            pcall(function() inc[i]:SetRenderOpacity(B.on[3 - B.active][i] and f or 0) end)
            pcall(function() out[i]:SetRenderOpacity(B.on[B.active][i] and (1 - f) or 0) end)
        end
        if f >= 1 then
            B.active = 3 - B.active; B.cur, B.curKey = B.next, B.nextKey; B.next, B.nextKey, B.fadeAt = nil, nil, nil
        end
    end
    -- parallax: slow drift + the selected row pushes the deep layers a little
    local mv = bgMotion() and 1 or 0
    local selT = ((M.bgSel or 1) - 3.5) / 2.5
    B.selOff = (B.selOff or selT) + (selT - (B.selOff or selT)) * 0.08        -- (v50) glide to the new row
    local selOff = B.selOff
    for s = 1, 2 do
        for i, im in ipairs(B.sets[s]) do
            local r = M.BG_LAYERS[i][2]
            local x = -r * M.BG_AMP * (mv * 0.6 * math.sin(t * 0.32 + i) + 0.8 * selOff)
            local y = r * M.BG_AMP * 0.25 * mv * math.sin(t * 0.26 + 2 * i)
            if i == 5 then x = x - mv * r * M.BG_AMP * 0.6 * math.sin(t * 0.07) end      -- the fx layer drifts on its own
            pcall(function() im:SetRenderTranslation({ X = x * K, Y = y * K }) end)
        end
    end
end

local function buildStages(D, TIERS)        -- (v60) the menu build split into stages, run over several frames
    D = withFinal(D)
    local S, st = {}, {}
    st[#st + 1] = function()
    -- (v56, laptop grind 10:30) textures cached from an earlier menu may have been garbage-collected with it: start clean
    tex = {}
    bgTex, bgAge, bgQueue = {}, {}, {}
    local gi = FindFirstOf("GameInstance")
    if not valid(gi) then error("no GameInstance") end
    local stamp = tostring(os.time()) .. tostring(math.random(1000, 9999))
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("SP_Menu_" .. stamp))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("SP_MenuTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("SP_MenuCanvas"))
    tree.RootWidget = canvas
    measure(gi)
        S.w, S.tree, S.canvas, S.gi = w, tree, canvas, gi
        M.used = {}
    end
    -- (v61) icon imports first, one file per stage (the list the previous build used)
    for _, f in ipairs(M.prewarm or {}) do
        st[#st + 1] = function()
            local tx = iconTex(S.w, f)
            if tx then
                local im = StaticConstructObject(cls("/Script/UMG.Image"), S.tree, FName("SP_Hold_" .. f:gsub("[^%w]", "_")))
                place(S.canvas:AddChildToCanvas(im), -50, -50, 1, 1)
                im:SetBrushFromTexture(tx, false); im:SetVisibility(1)
            end
        end
    end
    st[#st + 1] = function()
    local w, tree, canvas, gi = S.w, S.tree, S.canvas, S.gi
    -- (v27) font probe: list every font the game has loaded (to find the main-menu typeface)
    if not M.fontsLogged then
        M.fontsLogged = true
        for _, cn in ipairs({ "Font", "FontFace" }) do
            local all = FindAllOf(cn)
            if all then for _, f in ipairs(all) do safe("font probe", function() log("FONTPROBE " .. cn .. " " .. f:GetFullName()) end) end end
        end
    end
    local u = { w = w, rows = {}, tree = tree, canvas = canvas }   -- (v64) tree / canvas kept for the invite popup
    -- (v49, user 10-18 14:20 "the SP menu is still translucent or influenced by the menu below": Hard mode tints the
    -- game's backdrop red, and it showed through on the right) our own opaque backdrop, back-most: nothing of the Boss
    -- Challenge screen underneath shows any more
    u.base = fill(tree, canvas, "SP_Base")
    setImg(u.base, { 0.012, 0.016, 0.028 }, 1.0)
    u.bg = bgBuild(tree, canvas)                     -- (v46) tier backgrounds between the base and the shades
    -- shades over the game's backdrop (left column + bottom edge); flat fallback if the textures are missing
    u.shade = fill(tree, canvas, "SP_ShadeLeft")
    if not brush(w, u.shade, "menu_shade_left.png") then setImg(u.shade, { 0.015, 0.02, 0.035 }, 0.82) end
    u.shadeB = fill(tree, canvas, "SP_ShadeBottom")
    if not brush(w, u.shadeB, "menu_shade_bottom.png") then setImg(u.shadeB, { 0, 0, 0 }, 0.0) end
    -- header
    u.tag = text(tree, canvas, "SP_Tag", 96, 60, 20, 0, { spacing = 300, font = M.LIGHT_FONT })
    u.tag:SetText(FText(M.warnText or (M.BETA and "EVE  //  COMBAT SIMULATION  //  ARENA E-04  //  BETA" or "EVE  //  COMBAT SIMULATION  //  ARENA E-04")))
    -- (v27) 3D title: an extruded stack of copies (deepest first, darkest), a tier-coloured rim, then the face
    u.titleDepth = {}
    local DEPTH = 8
    for i = DEPTH, 1, -1 do
        local t = text(tree, canvas, "SP_TitleD" .. i, 90 + i * 1.0, 96 + i * 1.3, M.TITLE_SIZE, 0, { font = M.TITLE_FONT, spacing = 0, shadow = i == DEPTH, shadowOff = 6, shadowA = 0.7 })
        t:SetText(FText("SURVIVAL PROTOCOL"))
        u.titleDepth[#u.titleDepth + 1] = { tb = t, k = i / DEPTH }
    end
    u.titleRim = text(tree, canvas, "SP_TitleRim", 90, 96, M.TITLE_SIZE, 3, { font = M.TITLE_FONT, spacing = 0, shadow = false })
    u.titleRim:SetText(FText("SURVIVAL PROTOCOL"))
    u.title = text(tree, canvas, "SP_Title", 90, 96, M.TITLE_SIZE, 0, { font = M.TITLE_FONT, spacing = 0, shadow = false })
    u.title:SetText(FText("SURVIVAL PROTOCOL"))
    u.rule = image(tree, canvas, "SP_Rule", 96, 200, 620, 3)
    brush(w, u.rule, "menu_band.png")
    u.subtitle = text(tree, canvas, "SP_Subtitle", 96, 212, 22, 0, { spacing = 220, font = M.LIGHT_FONT })
    u.subtitle:SetText(FText("20 waves.   One life.   No mercy."))
    setColor(u.subtitle, { 0.66, 0.69, 0.76 })
        S.w, S.tree, S.canvas, S.u = w, tree, canvas, u
    end
    for d = 1, #D do
        st[#st + 1] = function()
            local w, tree, canvas, u = S.w, S.tree, S.canvas, S.u
        local y = ROW_Y0 + (d - 1) * ROW_H
        local r = { y = y, off = 0 }
        r.band = image(tree, canvas, "SP_RowBand" .. d, 70, y, 1080, ROW_H - 14)
        brush(w, r.band, "menu_band.png")
        r.line = image(tree, canvas, "SP_RowLine" .. d, 70, y + ROW_H - 8, 1080, 1)
        setImg(r.line, { 1, 1, 1 }, 0.07)
        r.edge = image(tree, canvas, "SP_RowEdge" .. d, 70, y, 5, ROW_H - 14)
        r.num = text(tree, canvas, "SP_RowNum" .. d, 92, y + 16, 20, 0, { spacing = 120 })
        r.num:SetText(FText(string.format("%02d", d)))
        r.name = text(tree, canvas, "SP_RowName" .. d, 140, y + 14, 25, 1, { font = M.TITLE_FONT, spacing = 0, shadowOff = 3 })     -- (v27) Rajdhani runs wider than Agency
        r.name:SetText(FText(D[d].name:upper()))
        r.sub = text(tree, canvas, "SP_RowSub" .. d, 142, y + 58, 17, 0, { spacing = 110, font = M.LIGHT_FONT })
        r.icons = {}
        -- icon slots (user 17:48): the 5 outfit variants first, a gap, then the music tracks, and the "?" mystery
        -- reward last on the far right. Columns line up across all rows.
        local slots = {}
        -- (v30) top line: the 4 colourways (the 4th = the signature finish: gold double frame + star), then music;
        -- second line, right under each colourway: its accessory version (Omega: + Omega Prime)
        -- (v32, user 10-17 02:12) top line = the 4 standard colourways, all alike; second line = the 4 SPECIAL
        -- (accessory) versions, all drawn with the special artwork (double frame + star) in the row's colour
        for k = 1, nOut(d) do slots[#slots + 1] = { kind = "outfit", col = k - 1, gap = 0 } end
        for k = 1, nAcc(d) do
            slots[#slots + 1] = { kind = "acc", col = k - 1, gap = k > nOut(d) and 1 or 0, line = 2,
                sig = k > nOut(d) and "omega" or "special" }
        end
        for k = 1, M.MUSIC[d] or 0 do slots[#slots + 1] = { kind = "music", col = nOut(d) + k - 1, gap = 1 } end
        if d == M.VIDEO_DIFF then slots[#slots + 1] = { kind = "video", col = nOut(d) + (M.MUSIC[d] or 0), gap = 1 } end
        if d == M.MYSTERY_DIFF then
            slots[#slots + 1] = { kind = "video2", col = nOut(d) + (M.MUSIC[d] or 0), gap = 1 }
            slots[#slots + 1] = { kind = "mystery", col = nOut(d) + (M.MUSIC[d] or 0) + 1, gap = 2 }    -- the Jukebox
        end
        for k, sl in ipairs(slots) do
            local x = ICON_X + sl.col * ICON_GAP + sl.gap * 18
            local sz = sl.kind == "mystery" and ICON_S + 8 or (sl.sig and ICON_S + 4 or ICON_S)
            -- (v31, user 10-14 03:53: the accessory line touched the selection frame) both lines sit higher and the
            -- accessory line is smaller: top line y+18, accessory line y+62 (ends ~y+94 of a 112 row)
            local iy = sl.line == 2 and y + 56 or y + 12   -- (v34, user 10-17 03:26) both lines centred in the row band
            if sl.line == 2 then sz = sz - 8 end
            local im = image(tree, canvas, "SP_Icon" .. d .. "_" .. k, x - (sz - ICON_S) / 2, iy - (sz - ICON_S) / 2, sz, sz)
            local track = sl.kind == "music" and M.TRACKS[d] and M.TRACKS[d][sl.col - nOut(d) + 1] or nil
            -- (v27) every icon has a lit file and a blacked-out silhouette file (<name>_sil.png); locked = silhouette
            local rname = sl.kind == "mystery" and "jukebox" or (sl.sig == "omega" and "outfit_sig_omega" or (sl.sig and "outfit_sig"
                or (((sl.kind == "outfit" or sl.kind == "acc") and d == 6) and "outfit_omega" or (sl.kind == "acc" and "outfit_acc" or sl.kind))))
            if sl.kind == "acc" and not iconTex(w, "reward_" .. rname .. ".png") then rname = d == 6 and "outfit_omega" or "outfit" end
            if not iconTex(w, "reward_" .. rname .. ".png") then rname = sl.kind == "video2" and "video" or sl.kind end
            if sl.sig then log("menu: signature icon " .. rname .. " on row " .. d) end
            local file = (track and iconTex(w, "track_" .. track .. ".png")) and ("track_" .. track .. ".png") or ("reward_" .. rname .. ".png")
            local sil = file:gsub("%.png$", "_sil.png")
            if not iconTex(w, sil) then sil = nil end
            brush(w, im, sil or file)
            r.icons[k] = { im = im, kind = sl.kind, sig = sl.sig, track = track, x = x, y = iy, file = file, sil = sil, lit = false, w = w }
        end
        u.rows[d] = r
        end
    end
    st[#st + 1] = function()
        local w, tree, canvas, u = S.w, S.tree, S.canvas, S.u
    -- (v26) animated selection frame: shadowed border lines, breathing corner brackets and a light sweep. Built once
    -- at row 1 and moved to the selected row with render translations (eased in animate()).
    do
        local x0, y0, fw, fh = 64, ROW_Y0 - 6, 1092, ROW_H - 2
        local F = { pieces = {}, x0 = x0, y0 = y0, w = fw, h = fh, ty = 0 }
        local function piece(name, x, y, w_, h_, kind, sx, sy)
            local im = image(tree, canvas, "SP_Frame_" .. name, x, y, w_, h_)
            F.pieces[#F.pieces + 1] = { im = im, kind = kind, sx = sx or 0, sy = sy or 0 }
            return im
        end
        for _, sh in ipairs({ true, false }) do               -- shadow copies first (drawn underneath)
            local o, k = sh and 5 or 0, sh and "shadow" or "line"
            piece((sh and "S" or "") .. "Top", x0 + o, y0 + o, fw, 2, k)
            piece((sh and "S" or "") .. "Bot", x0 + o, y0 + fh + o, fw, 2, k)
            piece((sh and "S" or "") .. "Lft", x0 + o, y0 + o, 2, fh, k)
            piece((sh and "S" or "") .. "Rgt", x0 + fw + o, y0 + o, 2, fh + 2, k)
        end
        local cl, ct = 34, 4                                  -- corner brackets (breathe outwards)
        for i, c in ipairs({ { x0 - 6, y0 - 6, -1, -1 }, { x0 + fw - cl + 8, y0 - 6, 1, -1 }, { x0 - 6, y0 + fh + 4 - ct + 2, -1, 1 }, { x0 + fw - cl + 8, y0 + fh + 4 - ct + 2, 1, 1 } }) do
            piece("CH" .. i, c[1], c[2], cl, ct, "corner", c[3], c[4])
            local vx = c[3] < 0 and c[1] or (c[1] + cl - ct)
            local vy = c[4] < 0 and c[2] or (c[2] - cl + ct)
            piece("CV" .. i, vx, vy, ct, cl, "corner", c[3], c[4])
        end
        F.glintTop = piece("GlintT", x0, y0 - 1, 180, 4, "glint")
        F.glintBot = piece("GlintB", x0, y0 + fh - 1, 180, 4, "glint")
        for _, pc in ipairs(F.pieces) do
            if pc.kind == "shadow" then setImg(pc.im, { 0, 0, 0 }, 0.55) else setImg(pc.im, { 1, 1, 1 }, 0.0) end
        end
        u.frame = F
        -- detail panel border (shadowed, slow pulse)
        local P = { pieces = {} }
        for _, sh in ipairs({ true, false }) do
            local o = sh and 6 or 0
            for _, g in ipairs({ { 0, 0, PANEL_W, 2 }, { 0, PANEL_H, PANEL_W, 2 }, { 0, 0, 2, PANEL_H }, { PANEL_W, 0, 2, PANEL_H + 2 } }) do
                local im = image(tree, canvas, "SP_PB" .. #P.pieces, PANEL_X + g[1] + o, PANEL_Y + g[2] + o, g[3], g[4])
                setImg(im, { 0, 0, 0 }, sh and 0.5 or 0.0)
                P.pieces[#P.pieces + 1] = { im = im, shadow = sh }
            end
        end
        P.glint = image(tree, canvas, "SP_PBGlint", PANEL_X, PANEL_Y - 1, 120, 4)
        setImg(P.glint, { 1, 1, 1 }, 0.0)
        u.pframe = P
    end
    end
    st[#st + 1] = function()
        local w, tree, canvas, u = S.w, S.tree, S.canvas, S.u
    -- detail panel (bottom right, over the backdrop)
    u.panel = image(tree, canvas, "SP_Panel", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
    setImg(u.panel, { 0.0, 0.0, 0.0 }, 0.55)
    u.panelTop = image(tree, canvas, "SP_PanelTop", PANEL_X, PANEL_Y, PANEL_W, 3)
    u.dName = text(tree, canvas, "SP_DName", PANEL_X + 28, PANEL_Y + 24, 30, 1, { font = M.TITLE_FONT, spacing = 0, shadowOff = 3 })
    u.dLines = {}
    for i = 1, 6 do
        u.dLines[i] = text(tree, canvas, "SP_DLine" .. i, PANEL_X + 30, PANEL_Y + 84 + (i - 1) * 34, 18, 0)
        setColor(u.dLines[i], { 0.80, 0.83, 0.90 })
    end
    -- (v32, user 10-17 02:12) music player: pick any unlocked track (full versions) with [A] / [D], [M] plays / stops;
    -- the box always shows the selected track and what is playing now
    -- Compact audio card fills the gap between unlock notices and the music player.
    u.audioBox=image(tree,canvas,"SP_AudioBox",PANEL_X,350,PANEL_W,108)
    setImg(u.audioBox,{0,0,0},0.55)
    u.audioHead=text(tree,canvas,"SP_AudioHead",PANEL_X+28,360,18,0,{spacing=160})
    u.audioHead:SetText(FText("AUDIO"))
    u.audioSaved=text(tree,canvas,"SP_AudioSaved",PANEL_X+260,362,13,0)
    u.audioSaved:SetText(FText("SAVED AUTOMATICALLY"))
    u.audioMusic=text(tree,canvas,"SP_AudioMusic",PANEL_X+28,390,18,0)
    u.audioSounds=text(tree,canvas,"SP_AudioSounds",PANEL_X+28,420,18,0)
    local MX, MY, MW, MH = PANEL_X, 470, PANEL_W, 186
    u.mBox = image(tree, canvas, "SP_MBox", MX, MY, MW, MH)
    setImg(u.mBox, { 0.0, 0.0, 0.0 }, 0.55)
    u.mTop = image(tree, canvas, "SP_MTop", MX, MY, MW, 3)
    u.mHead = text(tree, canvas, "SP_MHead", MX + 28, MY + 16, 18, 0, { spacing = 260 })
    u.mHead:SetText(FText("MUSIC"))
    u.mKeys = text(tree, canvas, "SP_MKeys", MX + 190, MY + 18, 14, 0, { spacing = 40 })   -- (v43) kept empty: glyphs below
    u.mKeys:SetText(FText(""))
    u.mGlyphs = glyphRow(w, tree, canvas, "SP_MG", MX + 140, MY + 13, 24, 13, M.MUSIC_KEY_GROUPS, { 0.70, 0.73, 0.80 })
    u.mTitle = text(tree, canvas, "SP_MTitle", MX + 28, MY + 48, 22, 1, { font = M.TITLE_FONT, spacing = 0, shadowOff = 2 })
    u.mCount = text(tree, canvas, "SP_MCount", MX + 30, MY + 92, 15, 0)
    u.mNow = text(tree, canvas, "SP_MNow", MX + 30, MY + 124, 16, 0)
    -- (v46, user 02:55 "add some kind of track playing progress bar"): thin bar + time, fed by the voice helper's
    -- Announcer\musicpos.txt ("<pos> <dur>") through M.setProgress (main.lua polls it while the menu is up)
    u.mBarX, u.mBarW = MX + 30, MW - 190
    u.mBarBg = image(tree, canvas, "SP_MBarBg", u.mBarX, MY + 163, u.mBarW, 3)
    setImg(u.mBarBg, { 1, 1, 1 }, 0.12)
    u.mBarFill = image(tree, canvas, "SP_MBarFill", u.mBarX, MY + 163, 1, 3)
    setImg(u.mBarFill, { 0.3, 0.9, 0.45 }, 0.0)
    u.mBarDot = image(tree, canvas, "SP_MBarDot", u.mBarX, MY + 160, 3, 9)
    setImg(u.mBarDot, { 1, 1, 1 }, 0.0)
    u.mTime = text(tree, canvas, "SP_MTime", MX + MW - 148, MY + 154, 13, 0, { spacing = 60 })
    u.mTime:SetText(FText(""))
    u.hint = text(tree, canvas, "SP_Hint", 96, 1006, 16, 0, { spacing = 40 })    -- (v40) smaller: the pad buttons made the line ~50 % longer
    -- (v40, playtest 15:51 "gamepad controls displayed in the menu"): pad buttons next to the keys. Select / start /
    -- back work on a pad through the game's own list; (v42) the music picker reads LB/RB/Y through the voice helper.
    u.hint:SetText(FText(""))                                                       -- (v43) glyph row instead of text
    -- (v45) thin fade line over the control row, in the selected tier's colour (like the line under the title)
    u.hintLine = image(tree, canvas, "SP_HLine", 72, 984, 1300, 3)
    if brush(w, u.hintLine, "hud_line_fade.png") then setImg(u.hintLine, { 0.3, 0.9, 0.45 }, 0.8) else setImg(u.hintLine, { 0, 0, 0 }, 0.0) end
    u.hintGlyphs = glyphRow(w, tree, canvas, "SP_HG", 96, 998, 32, 16, M.HINT_GROUPS, { 0.70, 0.73, 0.80 })
    -- (v26) unlock fanfare banner (top right, over the backdrop)
    -- (v27) on a dark plate with a gold edge, clear of the title, so it reads over anything
    u.newPlate = image(tree, canvas, "SP_NewPlate", 1150, 210, 720, 128)
    setImg(u.newPlate, { 0.01, 0.012, 0.02 }, 0.86)
    u.newEdge = image(tree, canvas, "SP_NewEdge", 1150, 210, 6, 128)
    setImg(u.newEdge, { 1.0, 0.85, 0.25 }, 1.0)
    u.newEdgeB = image(tree, canvas, "SP_NewEdgeB", 1150, 336, 720, 2)
    setImg(u.newEdgeB, { 1.0, 0.85, 0.25 }, 0.8)
    u.newBig = text(tree, canvas, "SP_NewBig", 1178, 232, 26, 3, { font = M.TITLE_FONT, spacing = 0 })
    u.newSmall = text(tree, canvas, "SP_NewSmall", 1180, 288, 19, 2)
    for _, x in ipairs({ u.newPlate, u.newEdge, u.newEdgeB, u.newBig, u.newSmall }) do x:SetRenderOpacity(0) end
    setColor(u.hint, { 0.58, 0.61, 0.68 })
    -- (v27) font gallery (F7): each candidate font the game ships, for picking the menu typography
    u.gallery = {}
    for i, fp in ipairs(M.GALLERY) do
        local t = text(tree, canvas, "SP_Gal" .. i, 1230, 226 + (i - 1) * 34, 26, 1, { font = fp, spacing = 40 })
        t:SetText(FText(string.format("%d  SURVIVAL PROTOCOL 0123  //  %s", i, fp:match("([^/%.]+)$") or fp)))
        t:SetRenderOpacity(M.galleryOn and 1 or 0)
        u.gallery[i] = t
    end
    w:SetVisibility(3)                      -- (v27) HitTestInvisible incl. children: mouse clicks pass through
    w:AddToViewport(900)
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    log("menu: Survival Protocol menu built")
        S.done = u
    end
    return st, S
end
local function build(D, TIERS)                 -- all stages in one go (old behaviour, kept for the no_staged_menu.txt switch)
    local st, S = buildStages(D, TIERS)
    for _, f in ipairs(st) do f() end
    return S.done
end

-------------------------------------------------------------------------------
-- animation: the selected row eases out to the right and its band/edge breathe (30 fps while the menu is shown)
-------------------------------------------------------------------------------
local shown, lastSel, lastFull = false, nil, -100
local animGen, curSel, curColor = 0, 1, { 1, 1, 1 }
local function animate()
    animGen = animGen + 1
    local gen = animGen
    local function frame()
        if gen ~= animGen or not shown then return end
        ExecuteInGameThread(function()
            if gen ~= animGen or not shown or not ui then return end
            local ok = pcall(function()
                local t = os.clock()
                local okBg, eBg = pcall(bgFrame, t)                      -- (v46)
                if not okBg and not M.bgErrLogged then M.bgErrLogged = true; log("menu: background frame error: " .. tostring(eBg)) end
                for d, r in ipairs(ui.rows) do
                    local target = (d == curSel) and 46 or 0          -- (v40, playtest: "too subtle") was 26
                    r.off = r.off + (target - r.off) * 0.25
                    if math.abs(target - r.off) < 0.3 then r.off = target end
                    local o = { X = r.off * K, Y = 0 }
                    r.name:SetRenderTranslation(o); r.sub:SetRenderTranslation(o); r.num:SetRenderTranslation(o)
                    if d == curSel then
                        local pulse = 0.5 + 0.5 * math.sin(t * 3.2)
                        -- (v40) a bright flash when the row is first selected, then a stronger breathing band
                        if r.selAt == nil then r.selAt = t end
                        local fl = math.max(0, 1 - (t - r.selAt) / 0.45)
                        setImg(r.band, curColor, math.min(1, 0.32 + 0.18 * pulse + 0.55 * fl))
                        setImg(r.edge, curColor, 0.85 + 0.15 * pulse)
                    else r.selAt = nil
                    end
                end
                -- (v26) selection frame follows the selected row; lines pulse, corners breathe, a glint sweeps
                local F = ui.frame
                if F then
                    local ty = (curSel - 1) * ROW_H
                    F.ty = F.ty + (ty - F.ty) * 0.28; if math.abs(ty - F.ty) < 0.3 then F.ty = ty end
                    local pulse = 0.5 + 0.5 * math.sin(t * 3.2)
                    local br = 3 + 3 * math.sin(t * 2.4)
                    local ph = (t % 2.4) / 2.4
                    for _, pc in ipairs(F.pieces) do
                        if pc.kind == "line" then
                            setImg(pc.im, curColor, 0.55 + 0.35 * pulse); pc.im:SetRenderTranslation({ X = 0, Y = F.ty * K })
                        elseif pc.kind == "shadow" then pc.im:SetRenderTranslation({ X = 0, Y = F.ty * K })
                        elseif pc.kind == "corner" then
                            setImg(pc.im, { 1, 1, 1 }, 0.85 + 0.15 * pulse)
                            pc.im:SetRenderTranslation({ X = pc.sx * br * K, Y = (F.ty + pc.sy * br) * K })
                        end
                    end
                    local gx = ph * (F.w - 180)
                    local ga = math.sin(ph * math.pi)
                    F.glintTop:SetRenderTranslation({ X = gx * K, Y = F.ty * K }); setImg(F.glintTop, { 1, 1, 1 }, 0.9 * ga)
                    F.glintBot:SetRenderTranslation({ X = (F.w - 180 - gx) * K, Y = F.ty * K }); setImg(F.glintBot, curColor, 0.9 * ga)
                end
                local P = ui.pframe
                if P then
                    local pp = 0.5 + 0.5 * math.sin(t * 1.6)
                    for _, pc in ipairs(P.pieces) do if not pc.shadow then setImg(pc.im, curColor, 0.35 + 0.30 * pp) end end
                    local ph2 = (t % 3.6) / 3.6
                    P.glint:SetRenderTranslation({ X = ph2 * (PANEL_W - 120) * K, Y = 0 }); setImg(P.glint, { 1, 1, 1 }, 0.8 * math.sin(ph2 * math.pi))
                end
            end)
            if ok then ExecuteWithDelay(33, frame) end
        end)
    end
    frame()
end

-------------------------------------------------------------------------------
-- public API
-------------------------------------------------------------------------------
function M.audioRefresh()
    if not (ui and env.audio) then return end
    local function line(key,label,kind)
        return "[" .. key .. "]  " .. label .. "   < " .. env.audio.label(kind) .. " >"
    end
    if ui.audioMusic then ui.audioMusic:SetText(FText(line("V","Music","music"))) end
    if ui.audioSounds then ui.audioSounds:SetText(FText(line("B","SP sounds","sounds"))) end
end
function M.update(sel, D, TIERS, bossInfo)
    D = withFinal(D)
    -- cheap when nothing changed: a full redraw only on a new selection, on show, or every 2 s
    if shown and ui and sel == lastSel and os.clock() - lastFull < 2 and valid(ui.w) then return end
    lastSel, lastFull = sel, os.clock()
    if not ui or not valid(ui.w) or not valid(ui.title) then
        ui = nil
        if M.STAGED == false then
            local ok, u = pcall(build, D, TIERS)
            if not ok then log("menu: build failed: " .. tostring(u)); return end
            ui = u
        else
            -- (v60, Schizo 10-30 22:58 "make the menu snappier and eliminate the freeze"): the build (170-270 ms in one
            -- frame) runs as stages, ~12 ms of work per frame; the next frame carries on by itself
            if not M.bld then
                local okS, st, S = pcall(buildStages, D, TIERS)
                if not okS then log("menu: build failed: " .. tostring(st)); return end
                M.bldGen = (M.bldGen or 0) + 1
                M.bld = { st = st, S = S, i = 0, gen = M.bldGen, t0 = os.clock(), work = 0 }
            end
            local b = M.bld
            local t0 = os.clock()
            while b.i < #b.st do
                b.i = b.i + 1
                local okR, err = pcall(b.st[b.i])
                if not okR then log("menu: build failed at stage " .. b.i .. ": " .. tostring(err)); M.bld = nil; return end
                if os.clock() - t0 > 0.012 then break end
            end
            b.work = b.work + (os.clock() - t0)
            if b.i < #b.st then
                lastFull = -100
                local gen, a1, a2, a3, a4 = b.gen, sel, D, TIERS, bossInfo
                ExecuteWithDelay(1, function() ExecuteInGameThread(function()
                    if M.bld and M.bld.gen == gen and not ui then safe("menu build step", function() M.update(a1, a2, a3, a4) end) end
                end) end)
                return
            end
            M.bld = nil
            ui = b.S.done
            log(string.format("menu: built in %d stages, %d ms of work over %d ms", #b.st, math.floor(b.work * 1000 + 0.5), math.floor((os.clock() - b.t0) * 1000 + 0.5)))
            M.load()
            pcall(M.savePrewarm)
            -- (v61) the first full redraw on the next frame; the menu stays invisible until it is drawn
            pcall(function() ui.w:SetRenderOpacity(0) end)
            lastFull = -100
            local u0, a1, a2, a3, a4 = ui, sel, D, TIERS, bossInfo
            ExecuteWithDelay(1, function() ExecuteInGameThread(function()
                if ui ~= u0 or not valid(u0.w) then return end
                safe("menu first draw", function() lastFull = -100; M.update(a1, a2, a3, a4) end)
                pcall(function() u0.w:SetRenderOpacity(1) end)
            end) end)
            return
        end
        M.load()
    end
    safe("menu update", function()
        local selState = rowState(sel)
        local c = selState == "open" and TIERS[D[sel].cap].color or GREY
        curSel, curColor = sel, c
        M.bgSel = sel; pcall(bgWant, sel, selState)                  -- (v46) the selected tier's background
        if not M.warnText and M.coopText then pcall(function() ui.tag:SetText(FText(M.coopText)) end)       -- (v62) co-op line
        elseif not M.warnText and M.ARENA_TAG[sel] then pcall(function() ui.tag:SetText(FText("EVE  //  COMBAT SIMULATION  //  " .. M.ARENA_TAG[sel] .. (M.BETA and "  //  BETA" or ""))) end) end
        if M.warnText then setColor(ui.tag, { 1.0, 0.32, 0.25 }, 1.0)
        elseif M.coopText then setColor(ui.tag, { 0.35, 0.9, 1.0 }, 1.0)
        else setColor(ui.tag, c, 0.9) end   -- (v50)
        setColor(ui.title, { 1, 1, 1 })
        setColor(ui.titleRim, c, 0.9)
        for _, L in ipairs(ui.titleDepth or {}) do                -- extrusion: tier colour fading to near black
            local f = 0.55 * (1 - L.k) + 0.06
            setColor(L.tb, { c[1] * f, c[2] * f, c[3] * f }, 1.0)
        end
        setImg(ui.rule, c, 0.9)
        setImg(ui.panelTop, c, 1.0)
        for d, r in ipairs(ui.rows) do
            local state = rowState(d)
            local open = state == "open"
            local tc = open and TIERS[D[d].cap].color or GREY
            local isSel = d == sel
            if not isSel then setImg(r.band, tc, 0.0); setImg(r.edge, tc, open and 0.35 or 0.10) end
            setColor(r.num, open and tc or { 0.35, 0.35, 0.38 }, isSel and 1.0 or 0.6)
            setColor(r.name, open and (isSel and { 1, 1, 1 } or tc) or { 0.36, 0.36, 0.40 }, open and (isSel and 1.0 or 0.82) or 0.8)
            local teaser = state == "teaser"
            r.name:SetText(FText((open or teaser) and D[d].name:upper() or M.MYSTERY_NAME))
            r.num:SetText(FText(state == "mystery" and "??" or string.format("%02d", d)))
            r.sub:SetText(FText(open and D[d].sub:upper() or teaser and "COMING IN A FUTURE UPDATE" or (state == "next" and lockLine(d, D) or "")))
            setColor(r.sub, open and (isSel and tc or { 0.62, 0.65, 0.72 }) or teaser and { 0.85, 0.70, 0.35 } or { 0.78, 0.36, 0.34 })
            -- (lua486) the shown owned versions by index (a bought one need not be the lowest)
            local mus, fit, acc = firstOwned(d, "track", M.shownCount(d, "mus")), firstOwned(d, "colour", M.shownCount(d, "fit")), firstOwned(d, "accessory", M.shownCount(d, "acc"))
            local na = 0
            local nm, nf = 0, 0
            for _, ic in ipairs(r.icons) do
                local im, got = ic.im, false
                if ic.kind == "music" then nm = nm + 1; got = mus[nm] == true
                elseif ic.kind == "outfit" then nf = nf + 1; got = fit[nf] == true
                elseif ic.kind == "acc" then na = na + 1; got = acc[na] == true
                elseif ic.kind == "video" then got = M.shownCount(0, "video") > 0
                elseif ic.kind == "video2" then got = M.shownCount(0, "video2") > 0
                else got = M.shownCount(0, "mystery") > 0 end
                if ic.revealing then got = nil end              -- the fanfare animates this one
                if state == "teaser" then got = false end
                ic.col = (ic.sig == "gold") and { 1.0, 0.85, 0.25 } or (d == 6 and ic.kind ~= "mystery") and M.OMEGA_COL or ((ic.kind == "outfit" or ic.kind == "acc") and TIERS[D[d].cap].color or ((ic.kind == "mystery" or ic.kind == "video") and { 1.0, 0.85, 0.25 } or { 1, 1, 1 }))
                if state == "mystery" then setImg(im, { 1, 1, 1 }, 0.0)                  -- rows below the next lock: nothing shown
                elseif got then iconLit(ic, true); setImg(im, ic.col, 1.0)
                elseif got == false then iconLit(ic, false); setImg(im, ic.sil and { 1, 1, 1 } or { 0.16, 0.17, 0.20 }, open and 0.95 or 0.6) end
            end
        end
        -- (v32) music player box
        safe("music box", function()
            setImg(ui.mTop, c, 1.0); setColor(ui.mHead, c); setColor(ui.mKeys, { 0.58, 0.61, 0.68 })
            ui.barCol = c
            if ui.hintLine then pcall(setImg, ui.hintLine, c, 0.8) end
            local list = M.unlockedTracks()
            if #list == 0 then
                ui.mTitle:SetText(FText("No tracks unlocked yet")); setColor(ui.mTitle, GREY); ui.mCount:SetText(FText(""))
            else
                if M.musicIdx < 1 or M.musicIdx > #list then M.musicIdx = 1 end
                local id = list[M.musicIdx]
                ui.mTitle:SetText(FText((M.TITLES[id] or id):upper()))
                ui.mCount:SetText(FText(string.format("TRACK  %d / %d", M.musicIdx, #list))); setColor(ui.mCount, { 0.58, 0.61, 0.68 })
                setColor(ui.mTitle, (M.playingId == id) and c or { 1, 1, 1 })
            end
            ui.mNow:SetText(FText("NOW PLAYING:   " .. (M.playingId and (M.TITLES[M.playingId] or M.playingId) or (M.musicSilent and "-   (stopped)" or "Arena Protocol   (menu theme)"))))
            setColor(ui.mNow, M.playingId and { 1.0, 0.85, 0.25 } or { 0.80, 0.83, 0.90 })
        end)
        M.audioRefresh()
        -- detail panel
        local P = M.P
        ui.dName:SetText(FText((selState == "open" or selState == "teaser") and D[sel].name:upper() or M.MYSTERY_NAME)); setColor(ui.dName, c)
        local best = (P["best_" .. sel] or 0) > 0 and ("wave " .. P["best_" .. sel] .. " / 20") or "-"
        local lines
        if selState == "teaser" then
            lines = { "Coming in the full release.", "", "This beta includes Difficulty 1 only.", "Your feedback shapes the rest:",
                "see the mod page to send it." }
        elseif selState == "mystery" then
            lines = { "Classified.", "", "Unlock the difficulties above to learn more." }
        elseif selState == "next" then
            lines = { "Locked.", "", (sel == 6 and "Collect every other reward to unlock." or ("Beat " .. D[sel - 1].name .. " once to unlock.")),
                sel == 6 and string.format("Rewards collected:   %d / %d", M.collectProgress()) or "" }
        elseif sel == 6 then
            local g, t = M.collectProgress()
            lines = {
                "Revenants: a 6th tier that blinks behind you",
                "All enemies 20% faster, 4-6 hazards",
                "Sub-boss: any tier      Final boss: Revenant",
                "Clears:   " .. (P["final_clears"] or 0) .. "      Music:   " .. M.musicCount(6) .. " / " .. M.MUSIC[6] .. "      Outfits:   " .. (M.outfitCount(6) + M.accCount(6)) .. " / " .. (nOut(6) + nAcc(6)),
                "Video 2:   " .. (M.video2Unlocked() and "OPEN" or "locked") .. "      Jukebox:   " .. (M.jukeboxUnlocked() and "OPEN" or "locked"),
                M.jukeboxUnlocked() and "(every track is in the music player)" or string.format("Jukebox (final reward):   %d / %d rewards", M.collectProgress(true)),
            }
        else lines = {
            "Enemies up to:   " .. TIERS[D[sel].cap].plural,
            "Wave 10:   " .. (bossInfo and bossInfo[sel] and bossInfo[sel][1] or "?"),
            "Wave 20:   " .. (bossInfo and bossInfo[sel] and bossInfo[sel][2] or "?"),
            "Best:   " .. best .. "        Clears:   " .. (P["clears_" .. sel] or 0),
            "Music:   " .. M.musicCount(sel) .. " / " .. (M.MUSIC[sel] or 0) .. "        Outfits:   " .. (M.outfitCount(sel) + M.accCount(sel)) .. " / " .. (nOut(sel) + nAcc(sel))
                .. (sel == M.VIDEO_DIFF and ("        Video:   " .. (M.videoUnlocked() and "OPEN" or "locked")) or "")
                ,
            M.unlocked(sel) and "" or ("Locked: clear " .. D[sel - 1].name .. " first."),
        } end
        for i, tb in ipairs(ui.dLines) do tb:SetText(FText(lines[i] or "")) end
        if not shown then
            ui.w:SetVisibility(3); shown = true; M.shownAt = os.clock(); animate()
            if env.menuMusic then pcall(env.menuMusic, true) end
            -- (v34) the cover now sits under our menu and stays for as long as the menu is up
            ExecuteWithDelay(1400, function() ExecuteInGameThread(function() safe("unlock fanfare", M.fanfare) end) end)
        end
    end)
end
-------------------------------------------------------------------------------
-- (v23.1) curtain: the Boss Challenge screen opens (and animates in) a few frames before our skin hides it, so a
-- full-screen dark curtain (under our menu) goes up the moment Survival Protocol is pressed; main.lua lowers it once
-- the screen's intro animation (red pattern + BOSS CHALLENGE logo) has finished
-------------------------------------------------------------------------------
local cur = nil
local curGen = 0
local function curtainWidget()
    if cur and valid(cur.w) then return cur end
    local gi = FindFirstOf("GameInstance")
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("SP_Curtain_" .. os.time() .. math.random(100, 999)))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("SP_CurtainTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("SP_CurtainCanvas"))
    tree.RootWidget = canvas
    local im = fill(tree, canvas, "SP_CurtainImg")
    setImg(im, { 0.012, 0.016, 0.03 }, 1.0)
    w:SetVisibility(4)
    w:AddToViewport(850)                    -- under our menu (900), over the game's screen
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    cur = { w = w, im = im }
    return cur
end
local function curtainFade(delayMs)
    curGen = curGen + 1; local gen = curGen
    ExecuteWithDelay(delayMs or 0, function()
        local i = 0
        local function step()
            ExecuteInGameThread(function()
                if gen ~= curGen or not (cur and valid(cur.w)) then return end
                i = i + 1
                cur.w:SetRenderOpacity(math.max(0, 1 - i / 8))
                if i < 8 then ExecuteWithDelay(30, step) else cur.w:SetVisibility(1) end
            end)
        end
        step()
    end)
end
M.curtainUp = false
-- (v33) TOP curtain: over everything (the game's popup / start animation sit above the normal curtain). Up from the
-- Survival Protocol press until our menu has been on screen for 0.3 s, and from the start popup until the map changes.
local top = nil
local topGen = 0
local function topWidget()
    if top and valid(top.w) then return top end
    local gi = FindFirstOf("GameInstance")
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("SP_TopCurtain_" .. os.time() .. math.random(100, 999)))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("SP_TopCurtainTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("SP_TopCurtainCanvas"))
    tree.RootWidget = canvas
    local im = fill(tree, canvas, "SP_TopCurtainImg")
    setImg(im, { 0.012, 0.016, 0.03 }, 1.0)
    w:SetVisibility(1)
    w:AddToViewport(880)        -- (v34) above the game's whole Boss Challenge screen (its splash replays), under our menu (900)
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    top = { w = w }
    return top
end
function M.topCurtain(on, ms)
    topGen = topGen + 1; local gen = topGen
    if on then
        local ok, err = pcall(function() local t = topWidget(); t.w:SetRenderOpacity(1.0); t.w:SetVisibility(4) end)
        if not ok then log("menu: top curtain failed: " .. tostring(err)); return end
        M.topUp = true
        ExecuteWithDelay(ms or 4000, function() ExecuteInGameThread(function() if gen == topGen then M.topCurtain(false) end end) end)
    elseif top and valid(top.w) and M.topUp then
        M.topUp = false
        local i = 0
        local function step()
            ExecuteInGameThread(function()
                if gen ~= topGen or not (top and valid(top.w)) then return end
                i = i + 1; top.w:SetRenderOpacity(math.max(0, 1 - i / 6))
                if i < 6 then ExecuteWithDelay(30, step) else top.w:SetVisibility(1) end
            end)
        end
        step()
    end
end
-- (v32) build the curtain (hidden) while the title screen is up, so raising it costs no frame when the entry is pressed
function M.curtainPrep()
    if cur and valid(cur.w) then return end
    local ok, err = pcall(function() local c = curtainWidget(); c.w:SetVisibility(1); local t = topWidget(); t.w:SetVisibility(1) end)
    if not ok then log("menu: curtain prep failed: " .. tostring(err)) end
end
function M.curtain(on, holdMs, hold)
    -- (v31) holdMs: auto-lower after this long (default 5 s); hold: ignore curtain(false) until then (run start)
    if on then
        M.curtainHoldUntil = hold and (os.clock() + (holdMs or 5000) / 1000) or nil
        local ok, err = pcall(function()
            local c = curtainWidget()
            curGen = curGen + 1
            c.w:SetRenderOpacity(1.0); c.w:SetVisibility(4)
        end)
        if not ok then log("menu: curtain failed: " .. tostring(err)); return end
        M.curtainUp = true
        local gen = curGen
        ExecuteWithDelay(holdMs or 5000, function() ExecuteInGameThread(function()    -- never leave it up by mistake
            if gen == curGen and M.curtainUp then M.curtainUp = false; curtainFade(0) end
        end) end)
    elseif M.curtainHoldUntil and os.clock() < M.curtainHoldUntil then return
    elseif M.curtainUp then
        M.curtainUp = false
        curtainFade(120)
    end
end

-------------------------------------------------------------------------------
-- (v26) unlock fanfare: rewards earned since the menu was last seen stay dark until the next visit, then each icon
-- is revealed in turn (burst + fill from silhouette to colour) with a fanfare and a banner naming them
-------------------------------------------------------------------------------
local function realCount(d, what)
    if what == "mus" then return M.musicCount(d) elseif what == "fit" then return M.outfitCount(d) elseif what == "acc" then return M.accCount(d)
    elseif what == "video" then return M.videoUnlocked() and 1 or 0
    elseif what == "video2" then return M.video2Unlocked() and 1 or 0 else return M.jukeboxUnlocked() and 1 or 0 end
end
local function seenKey(d, what)
    if what == "mystery" then return "seen_jukebox" end
    return (what == "video" or what == "video2") and ("seen_" .. what) or ("seen_" .. what .. "_" .. d)
end
function M.shownCount(d, what)
    local v = M.P[seenKey(d, what)]
    local real = realCount(d, what)
    if M.TEST_ALL then return real end                -- (v55) test: everything shown, nothing marked seen
    if v == nil then return real end                 -- no fanfare data yet for this slot: show as is
    return math.min(v, real)
end
local function iconFor(d, kind, n)
    local r = ui and ui.rows and ui.rows[d]; if not r then return nil end
    local c = 0
    for _, ic in ipairs(r.icons) do if ic.kind == kind then c = c + 1; if c == n then return ic end end end
end
function M.fanfare()
    if not (shown and ui) then return end
    if M.TEST_ALL then return end                     -- (v55) test: no fanfare, no seen marks written to progress.txt
    local items = {}
    for d = 1, 6 do
        for _, what in ipairs({ "fit", "acc", "mus" }) do
            local real = realCount(d, what)
            local seen = M.P[seenKey(d, what)] or 0
            local own = M.ownedList(d, what == "fit" and "colour" or (what == "acc" and "accessory" or "track"))   -- (lua486)
            for n = seen + 1, real do
                local kind = what == "fit" and "outfit" or (what == "acc" and "acc" or "music")
                local k = own[n]                                -- (lua486) the n-th owned version, not version n
                local vi = what == "acc" and nOut(d) + k or k
                local label = what ~= "mus" and ((M.OUTFIT_NAMES[d] or {})[vi] or ("version " .. vi))
                    or ("Track: " .. (M.TITLES[(M.TRACKS[d] or {})[k] or ""] or "?"))
                items[#items + 1] = { ic = iconFor(d, kind, k), label = label }
            end
            M.P[seenKey(d, what)] = real
        end
    end
    for _, what in ipairs({ "video", "video2", "mystery" }) do
        local real = realCount(0, what)
        if real > (M.P[seenKey(0, what)] or 0) then
            items[#items + 1] = { ic = iconFor(what == "video" and M.VIDEO_DIFF or M.MYSTERY_DIFF, what, 1),
                label = what == "video" and "Title video" or (what == "video2" and "Title video 2" or "JUKEBOX - every track, anywhere") }
        end
        M.P[seenKey(0, what)] = real
    end
    if M.allCollected() and (M.P["seen_final"] or 0) == 0 then
        M.P["seen_final"] = 1
        items[#items + 1] = { ic = nil, label = "OMEGA PROTOCOL unlocked" }
    end
    M.save()
    if #items == 0 then return end
    log("menu: fanfare for " .. #items .. " new rewards")
    if env.sfx then env.sfx("unlock_fanfare_" .. math.random(1, 3)) end
    local names = {}
    for i, it in ipairs(items) do if i <= 2 then names[#names + 1] = it.label end end
    if #items > 2 then names[#names + 1] = "+" .. (#items - 2) .. " more" end
    ui.newBig:SetText(FText(#items == 1 and "NEW REWARD UNLOCKED" or (#items .. " NEW REWARDS UNLOCKED")))
    ui.newSmall:SetText(FText(table.concat(names, "   //   ")))
    setColor(ui.newBig, { 1.0, 0.85, 0.25 }); setColor(ui.newSmall, { 1, 1, 1 })
    for _, it in ipairs(items) do if it.ic then it.ic.revealing = true; iconLit(it.ic, false); setImg(it.ic.im, it.ic.sil and { 1, 1, 1 } or { 0.16, 0.17, 0.20 }, 0.95) end end
    local t0, gen = os.clock(), animGen
    -- (v30, user 10-14 03:42) one icon at a time: each reveal finishes before the next starts, and the banner's
    -- second line names the reward being revealed ("2 / 5  -  Outfit: ...")
    local STAGGER = #items <= 12 and 2.5 or math.max(1.2, 28.0 / #items)     -- (v32) slow enough to read each name
    local DUR, HOLD = math.min(0.9, STAGGER - 0.1), 3.0
    local shownIdx = 0
    local total = STAGGER * #items + DUR + HOLD
    local function frame()
        if gen ~= animGen or not shown or not ui then return end
        ExecuteInGameThread(function()
            if gen ~= animGen or not shown or not ui then return end
            local ok = pcall(function()
                local e = os.clock() - t0
                -- banner: slam in, hold, fade
                local a = math.min(1, e / 0.25); if e > total - 0.8 then a = math.max(0, (total - e) / 0.8) end
                local bs = e < 0.25 and (1.8 - 0.8 * e / 0.25) or (1 + 0.03 * math.sin(e * 6))
                ui.newBig:SetRenderScale({ X = bs, Y = bs }); ui.newBig:SetRenderOpacity(a)
                ui.newPlate:SetRenderOpacity(a); ui.newEdge:SetRenderOpacity(a); ui.newEdgeB:SetRenderOpacity(a)
                ui.newSmall:SetRenderOpacity(e > 0.3 and a or 0)
                for i, it in ipairs(items) do
                    local ic = it.ic
                    local le0 = e - (i - 1) * STAGGER
                    if le0 >= 0 and i > shownIdx then
                        shownIdx = i
                        ui.newSmall:SetText(FText((#items > 1 and (i .. "/" .. #items .. "   ") or "") .. it.label))   -- (v32) shorter: it ran off screen
                    end
                    if ic and valid(ic.im) then
                        local le = e - (i - 1) * STAGGER
                        if le >= 0 then
                            iconLit(ic, true)
                            local f = math.min(1, le / DUR)
                            -- fill: silhouette -> white flash -> the icon's own colour
                            local dark, col = { 0.16, 0.17, 0.20 }, ic.col or { 1, 1, 1 }
                            local c
                            if f < 0.35 then local g = f / 0.35; c = { dark[1] + (1 - dark[1]) * g, dark[2] + (1 - dark[2]) * g, dark[3] + (1 - dark[3]) * g }
                            else local g = (f - 0.35) / 0.65; c = { 1 + (col[1] - 1) * g, 1 + (col[2] - 1) * g, 1 + (col[3] - 1) * g } end
                            setImg(ic.im, c, 1.0)
                            local sc = (f < 0.25) and (1 + 0.8 * f / 0.25) or (le < DUR) and (1.8 - 0.8 * (f - 0.25) / 0.75)
                                or (1 + 0.12 * math.max(0, math.sin((le - DUR) * 7)) * math.max(0, 1 - (le - DUR) / 2.5))
                            ic.im:SetRenderScale({ X = sc, Y = sc })
                            if le >= DUR + 2.5 then ic.revealing = nil; ic.im:SetRenderScale({ X = 1, Y = 1 }) end
                        end
                    end
                end
            end)
            if ok and os.clock() - t0 < total then ExecuteWithDelay(33, frame)
            else
                pcall(function() for _, x in ipairs({ ui.newPlate, ui.newEdge, ui.newEdgeB, ui.newBig, ui.newSmall }) do x:SetRenderOpacity(0) end end)
                for _, it in ipairs(items) do if it.ic then it.ic.revealing = nil; pcall(function() it.ic.im:SetRenderScale({ X = 1, Y = 1 }) end) end end
                lastFull = -100
            end
        end)
    end
    frame()
end

-- (v26) [M] in the menu: play the selected difficulty's unlocked tracks (full versions), next press = next track,
-- after the last one the music stops. Returns the track id to play, or nil to stop.
local listenD, listenK = nil, 0
function M.listenNext()
    local d = curSel
    local list = {}
    if M.jukeboxUnlocked() then list = M.unlockedTracks()                -- (v29) the Jukebox: every track, from any row
    else local own = M.ownedList(d, "track"); for i = 1, M.shownCount(d, "mus") do list[i] = M.TRACKS[d][own[i]] end end   -- (lua486) owned tracks
    local n = #list
    local lk = M.jukeboxUnlocked() and "jukebox" or d
    if listenD ~= lk then listenD, listenK = lk, 0 end
    listenK = listenK + 1
    if n == 0 or listenK > n then listenK = 0; M.nowPlaying = n == 0 and "no tracks unlocked here yet" or nil; lastFull = -100; return nil end
    local id = list[listenK]
    M.nowPlaying = (M.jukeboxUnlocked() and "JUKEBOX  -  " or "") .. (M.TITLES[id] or id) .. "   (" .. listenK .. " / " .. n .. ")"
    lastFull = -100
    return id
end
function M.listenStop() listenD, listenK, M.nowPlaying = nil, 0, nil; M.playingId = nil; lastFull = -100 end
-- (v32) music player: M.musicIdx = the selected track in M.unlockedTracks() (every row's unlocked tracks, or all of
-- them once the Jukebox is open); M.playingId = what is playing (nil = the menu theme)
M.musicIdx, M.playingId = M.musicIdx or 1, nil
function M.musicStep(delta)              -- [A] / [D]: select the previous / next unlocked track and play it
    local list = M.unlockedTracks()
    if #list == 0 then return nil end
    M.musicIdx = ((M.musicIdx - 1 + delta) % #list) + 1
    M.playingId = list[M.musicIdx]; M.musicSilent = false
    lastFull = -100
    return M.playingId
end
function M.musicToggle()                 -- [M]: play the selected track, or stop
    -- (v53, Schizo 03:11 "L2/R2 together do not pause the track"): stop is SILENCE now (was: back to the menu theme,
    -- which sounded like nothing happened); playing again starts the selected track over (the helper has no pause)
    local list = M.unlockedTracks()
    if M.playingId or #list == 0 then M.playingId = nil; M.musicSilent = true; lastFull = -100; return nil end
    if M.musicIdx < 1 or M.musicIdx > #list then M.musicIdx = 1 end
    M.playingId = list[M.musicIdx]; M.musicSilent = false
    lastFull = -100
    return M.playingId
end

-- (v50, lua237) a warning in place of the header tag line (e.g. the audio / controller helper is not running)
function M.warn(t)
    M.warnText = t
    if ui and ui.tag and valid(ui.tag) then
        if t == nil then
            -- (v63) warning cleared: back to the co-op line or the selected arena's tag
            local tag = M.coopText or (curSel and M.ARENA_TAG[curSel] and ("EVE  //  COMBAT SIMULATION  //  " .. M.ARENA_TAG[curSel] .. (M.BETA and "  //  BETA" or "")))
                or (M.BETA and "EVE  //  COMBAT SIMULATION  //  ARENA E-04  //  BETA" or "EVE  //  COMBAT SIMULATION  //  ARENA E-04")
            pcall(function() ui.tag:SetText(FText(tag)); setColor(ui.tag, M.coopText and { 0.35, 0.9, 1.0 } or (curColor or { 1, 1, 1 }), 0.9) end)
            return
        end
        pcall(function() ui.tag:SetText(FText(t)); setColor(ui.tag, { 1.0, 0.32, 0.25 }, 1.0) end)
    end
end
-- (v64, Schizo 11-01 04:03 'a popup so you can just select a player to invite') the co-op invite popup over the right
-- side: M.invitePopup(list, hint) shows it, list = { { name =, tag = (e.g. "IN STELLAR BLADE"), lit = true/false }, ... }
-- (9 at most, numbered 1-9), hint = the key line at its foot; M.invitePopup(nil) hides it. Built on first use into the
-- menu's own canvas (keyboard only: the menu lets mouse clicks through to the game's screen).
local POP_X, POP_Y, POP_W, POP_H, POP_ROWS = 1230, 196, 620, 452, 9
function M.invitePopup(list, hint, title)
    if not (ui and ui.w and valid(ui.w)) then return false end
    local P = ui.pop
    if list == nil then
        if P and valid(P.box) then safe("invite popup hide", function() for _, x in ipairs(P.all) do x:SetRenderOpacity(0) end end) end
        M.popupOn = false
        return true
    end
    if not (P and valid(P.box)) then
        if not (ui.tree and ui.canvas and valid(ui.canvas)) then return false end
        local ok, err = pcall(function()
            local tree, canvas = ui.tree, ui.canvas
            P = { all = {}, rows = {} }
            local function keep(x) P.all[#P.all + 1] = x; return x end
            P.box = keep(image(tree, canvas, "SP_PopBox", POP_X, POP_Y, POP_W, POP_H)); setImg(P.box, { 0.008, 0.012, 0.022 }, 0.96)
            P.top = keep(image(tree, canvas, "SP_PopTop", POP_X, POP_Y, POP_W, 3)); setImg(P.top, { 0.35, 0.9, 1.0 }, 1.0)
            P.head = keep(text(tree, canvas, "SP_PopHead", POP_X + 28, POP_Y + 18, 18, 0, { spacing = 260 }))
            setColor(P.head, { 0.35, 0.9, 1.0 })
            for i = 1, POP_ROWS do
                local y = POP_Y + 62 + (i - 1) * 38
                local r = {}
                r.num = keep(text(tree, canvas, "SP_PopNum" .. i, POP_X + 28, y, 20, 0, { spacing = 0 }))
                r.name = keep(text(tree, canvas, "SP_PopName" .. i, POP_X + 66, y, 20, 1, { font = M.TITLE_FONT, spacing = 0, shadowOff = 2 }))
                r.tag = keep(text(tree, canvas, "SP_PopTag" .. i, POP_X + 330, y + 3, 14, 0, { spacing = 80 }))   -- (v67) was +400
                P.rows[i] = r
            end
            P.hint = keep(text(tree, canvas, "SP_PopHint", POP_X + 28, POP_Y + POP_H - 42, 15, 0, { spacing = 80 }))
            setColor(P.hint, { 0.70, 0.73, 0.80 })
            ui.pop = P
        end)
        if not ok then log("menu: invite popup not built: " .. tostring(err)); return false end
    end
    safe("invite popup", function()
        P.head:SetText(FText(title or "INVITE A FRIEND"))
        for i = 1, POP_ROWS do
            local r, f = P.rows[i], list[i]
            r.num:SetText(FText(f and tostring(i) or "")); r.name:SetText(FText(f and tostring(f.name):upper() or ""))
            local tg = f and tostring(f.tag or "") or ""
            if #tg > 29 then tg = tg:sub(1, 27) .. ".." end          -- (v67) stays inside the box
            r.tag:SetText(FText(tg))
            local c = (f and f.lit) and { 0.35, 0.9, 1.0 } or { 0.80, 0.83, 0.90 }
            setColor(r.num, c); setColor(r.name, { 1, 1, 1 }, f and f.lit and 1.0 or 0.85); setColor(r.tag, (f and f.lit) and c or GREY)
        end
        if #list == 0 then P.rows[1].name:SetText(FText("NO STEAM FRIEND ONLINE")); setColor(P.rows[1].name, GREY) end
        P.hint:SetText(FText(hint or ""))
        for _, x in ipairs(P.all) do x:SetRenderOpacity(1) end
    end)
    M.popupOn = true
    return true
end
-- (v65, Schizo 11-01 'optional cpu controlled co-op partner ... toggle on the SP menu') the T hint's label shows the Tachy
-- partner's state; main.lua calls this while the menu is up (the label is the hint row's last text)
-- (online) a guest following a host sees the label TACHY PARTNER  SET BY HOST
function M.tachyHint(on, guest)
    if not (ui and ui.hintGlyphs) then return end
    local t = ui.hintGlyphs[#ui.hintGlyphs]
    if not (t and valid(t)) then return end
    local shown = guest and "host" or on
    if M.tachyShown == shown and M.tachyW == t then return end
    M.tachyShown, M.tachyW = shown, t
    pcall(function()
        t:SetText(FText(guest and "TACHY PARTNER  SET BY HOST" or on and "TACHY PARTNER  ON" or "TACHY PARTNER  OFF"))
        setColor(t, (on or guest) and { 0.35, 0.9, 1.0 } or { 0.70, 0.73, 0.80 })
    end)
end
-- (v62) the co-op line (main.lua's bridge); nil = the arena tag again (shown on the next update)
function M.coopTag(t)
    M.coopText = t
    if M.warnText or not (ui and ui.tag and valid(ui.tag)) then return end
    if t then pcall(function() ui.tag:SetText(FText(t)); setColor(ui.tag, { 0.35, 0.9, 1.0 }, 1.0) end) end
end
function M.hide()
    if M.popupOn then pcall(M.invitePopup, nil) end   -- (v64)
    if shown and env.menuMusic then pcall(env.menuMusic, false) end
    if M.topUp and not M.inStart and not M.popupAside then M.topCurtain(false) end   -- (v34) leaving the menu (not a run start)
    shown = false
    if ui and valid(ui.w) then safe("menu hide", function() ui.w:SetVisibility(1) end) end
end
function M.visible() return shown end
-- (v68, Schizo 01:20 / 01:27: A on the CO-OP menu reached the game's list underneath and opened its start popup) the CO-OP
-- menu takes the pad / keyboard focus onto our own widget while it is up, so the game's list can't hear A / Cross
function M.grabFocus(pc)
    if not (ui and ui.w and valid(ui.w)) then return false end
    pcall(function() ui.w.bIsFocusable = true end)
    local ok1 = pc and pcall(function() ui.w:SetUserFocus(pc) end)
    local ok2 = pcall(function() ui.w:SetKeyboardFocus() end)
    local has = try and try(function() return ui.w:HasAnyUserFocus() end)
    return (ok1 or ok2) and true or false, has
end
-- (v46) music progress bar: pos / dur in seconds (dur 0 = nothing playing)
local function mmss(t) t = math.max(0, math.floor(t + 0.5)); return string.format("%d:%02d", t // 60, t % 60) end
function M.setProgress(pos, dur)
    if not (ui and ui.mBarFill and valid(ui.mBarFill)) then return end
    pcall(function()
        local slot, dslot = ui.mBarFill.Slot, ui.mBarDot.Slot
        if not dur or dur <= 0 then
            setImg(ui.mBarFill, { 1, 1, 1 }, 0.0); setImg(ui.mBarDot, { 1, 1, 1 }, 0.0); ui.mTime:SetText(FText(""))
            return
        end
        local f = math.max(0, math.min(1, pos / dur))
        local w = math.max(1, math.floor(ui.mBarW * f + 0.5))
        slot:SetSize({ X = w * K, Y = 3 * K })
        dslot:SetPosition({ X = (ui.mBarX + w - 1) * K, Y = dslot:GetPosition().Y })
        setImg(ui.mBarFill, ui.barCol or { 0.3, 0.9, 0.45 }, 0.95)
        setImg(ui.mBarDot, { 1, 1, 1 }, 0.95)
        ui.mTime:SetText(FText(mmss(pos) .. " / " .. mmss(dur)))
        setColor(ui.mTime, { 0.70, 0.73, 0.80 })
    end)
end

-------------------------------------------------------------------------------
-- (v47, Schizo 10-24 06:55) LOADING SCREEN for the arena load-in: the tier's background (sky, far and mid layers, darkened), a
-- tier-coloured NOW LOADING title, the difficulty and arena name and a thin progress bar. Built fresh after each map load
-- (viewport widgets don't survive a load), above everything (z 950). main.lua raises it at the map load and lowers it once
-- Eve stands on the arena floor; a 20 s safety timer lowers it in any case.
-------------------------------------------------------------------------------
local ld, ldGen = nil, 0
function M.loading(on, info)
    ldGen = ldGen + 1; local gen = ldGen
    if on then
        -- (v57, active test 10-26 15:39 crash UE4SS+0x71b7df at the arena load-in, last crumb "loading bg" inside ClientRestart): the
        -- loading screen's shade went through the icon cache, which still held "menu_shade_bottom.png" imported with the menu widget
        -- (built 7 s earlier) as its outer; the map load freed it with the menu, and valid() read the freed texture. Start clean.
        tex = {}
        if ld and valid(ld.w) then pcall(function() ld.w:RemoveFromParent() end) end
        ld = nil
        local gi = FindFirstOf("GameInstance")
        measure(gi)
        local stamp = tostring(os.time()) .. tostring(math.random(1000, 9999))
        local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("SP_Loading_" .. stamp))
        local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("SP_LoadingTree"))
        w.WidgetTree = tree
        local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("SP_LoadingCanvas"))
        tree.RootWidget = canvas
        local base = fill(tree, canvas, "SP_LdBase"); setImg(base, { 0.012, 0.016, 0.028 }, 1.0)
        local tier = M.BG_TIERS[info and info.d or 1] or "d1"
        local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
        local t0 = os.clock()
        for i = 1, 3 do
            local tx = try(function() return krl:ImportFileAsTexture2D(w, bgFile(tier, i)) end)
            if tx and valid(tx) then
                local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName("SP_LdBg" .. i))
                place(canvas:AddChildToCanvas(im), -38, -22, 1997, 1124)
                safe("loading bg", function() im:SetBrushFromTexture(tx, false) end)
                setImg(im, { 0.62, 0.62, 0.66 }, 1.0)      -- (v48) brighter: Schizo saw 'just a black screen'
            end
        end
        local shade = fill(tree, canvas, "SP_LdShade")
        if not brush(w, shade, "menu_shade_bottom.png") then setImg(shade, { 0, 0, 0 }, 0.25) end
        local col = (info and info.color) or { 1.0, 0.78, 0.15 }
        local title = text(tree, canvas, "SP_LdTitle", 96, 820, 64, 2, { font = M.TITLE_FONT, spacing = 120 })
        title:SetText(FText("NOW LOADING")); setColor(title, col, 1.0)
        local sub = text(tree, canvas, "SP_LdSub", 100, 910, 24, 1, { font = M.LIGHT_FONT, spacing = 300 })
        sub:SetText(FText(string.format("SURVIVAL PROTOCOL  //  %s  //  %s", tostring(info and info.name or ""):upper(), tostring(info and info.arena or ""):upper())))
        setColor(sub, { 0.80, 0.82, 0.88 }, 1.0)
        local barBg = image(tree, canvas, "SP_LdBarBg", 100, 966, 760, 4); setImg(barBg, { 0.25, 0.27, 0.32 }, 0.9)
        local bar = image(tree, canvas, "SP_LdBar", 100, 966, 760, 4); setImg(bar, col, 1.0)
        pcall(function() bar:SetRenderTransformPivot({ X = 0.0, Y = 0.5 }) end)
        pcall(function() bar:SetRenderScale({ X = 0.02, Y = 1.0 }) end)
        w:SetVisibility(4)
        w:AddToViewport(950)
        RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w
        ld = { w = w, bar = bar, p = 0.02, closing = false }
        log(string.format("menu: loading screen up (%s, background %.0f ms)", tier, (os.clock() - t0) * 1000))
        local function frame()
            if gen ~= ldGen or not (ld and valid(ld.w)) then return end
            ExecuteInGameThread(function()
                if gen ~= ldGen or not (ld and valid(ld.w)) then return end
                ld.p = ld.p + (0.92 - ld.p) * 0.025
                pcall(function() ld.bar:SetRenderScale({ X = ld.p, Y = 1.0 }) end)
                ExecuteWithDelay(33, frame)
            end)
        end
        frame()
        ExecuteWithDelay(28000, function() ExecuteInGameThread(function() if gen == ldGen and ld then M.loading(false) end end) end)   -- (v48) main.lua's load-in times out at 24 s
    elseif ld and valid(ld.w) then
        local L = ld; ld = nil
        local i = 0
        local function step()
            ExecuteInGameThread(function()
                if not valid(L.w) then return end
                i = i + 1
                pcall(function() L.bar:SetRenderScale({ X = math.min(1, 0.92 + i * 0.03), Y = 1.0 }) end)
                if i > 3 then L.w:SetRenderOpacity(math.max(0, 1 - (i - 3) / 9)) end
                if i < 12 then ExecuteWithDelay(33, step) else pcall(function() L.w:RemoveFromParent() end) end
            end)
        end
        step()
    end
end

-------------------------------------------------------------------------------
-- (v28) outfit rewards in DekCNS: only unlocked outfits / versions are listed in our .dekcns.json
-- (SB\Content\Paks\~mods\SurvivalProtocolOutfits). Rewritten when the mod loads (before DekCNS reads its configs)
-- and after every win. Mods\RoguelikeMode\outfits_all.txt present = everything listed (testing).
-------------------------------------------------------------------------------
local PONY = "/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Body_PonytailPhysicsAsset.CH_P_EVE_01_Body_PonytailPhysicsAsset"
M.OUTFIT_DEFS = {
    { key = "d1_elebrith", name = "SP 1: Obsidian Catsuit", desc = "Survival Protocol original design - glossy latex catsuit", v2 = "With Cat Ears" },
    { key = "d2_scifi", name = "SP 2: Vanguard Suit", desc = "Survival Protocol original design - tactical bodysuit with armour plates", v2 = "With Respirator" },
    { key = "d4_misa", name = "SP 3: Misa Harness", desc = "Survival Protocol original design - fishnet body stocking with strap harness", v2 = "With Beret" },
    { key = "d3_lily", name = "SP 4: Lily Sport Set", desc = "Survival Protocol original design - sports bra and leggings with lily damask", v2 = "With Shades" },
    { key = "d5_royal", name = "SP 5: Royal Gown", desc = "Survival Protocol original design - corset gown with opera gloves", v2 = "With Horns" },
    { key = "d6_valkyrie", name = "SP 6: Starlight Valkyrie", desc = "Survival Protocol original design - Omega Protocol reward", v2 = "With Valkyrie Circlet" },
}
local function jstr(x) return '"' .. tostring(x):gsub('\\', '\\\\'):gsub('"', '\\"') .. '"' end
function M.outfitDir()
    if not DIR then return nil end
    -- (v41) newer UE4SS (Nexus 2952) reports the script path with forward slashes: normalise before matching
    local d = DIR:gsub("/", "\\")
    local root = d:gsub("\\Binaries\\Win64\\ue4ss\\Mods\\RoguelikeMode$", "")
    if root == d then return nil end
    return root .. "\\Content\\Paks\\~mods\\SurvivalProtocolOutfits"
end
function M.syncOutfits()
    M.writeCatalogue()                                    -- (lua486) init and record end here: SBO sees the new owned set
    local dir = M.outfitDir(); if not dir then log("outfits: game folder not found"); return end
    local all = false
    local t = io.open(DIR .. "\\outfits_all.txt", "r")      -- (v30c) first line must be "all" ("off" = normal unlocks)
    if t then local l = t:read("*l") or ""; t:close(); all = l:lower():find("^%s*all") ~= nil end
    local entries, names = {}, {}
    local own = M.owned()                                 -- (lua486) the owned versions: earned or bought
    for d, o in ipairs(M.OUTFIT_DEFS) do
        if d > M.OPEN_MAX then break end                  -- (v46) only the open tiers' rewards are listed
        local idx = {}                -- (v30) unlocked colourways (v1-v4), then unlocked accessory versions (v5+)
        for k = 1, nOut(d) do if all or own["d" .. d .. "_c" .. k] then idx[#idx + 1] = k end end
        for k = 1, nAcc(d) do if all or own["d" .. d .. "_a" .. k] then idx[#idx + 1] = nOut(d) + k end end
        local n = #idx
        if n > 0 then
            local vn, vp = {}, {}
            -- SBO: the rebuilt pak shares one mesh between versions; each version is that mesh plus its own materials.
            local V = require("online.modes.sp.outfits.variants")
            for i, k in ipairs(idx) do
                vn[i] = jstr(M.OUTFIT_VERSIONS[d][k] or ("Version " .. k))
                local mats = {}
                for j, m in ipairs(V.materials(o.key, k) or {}) do mats[j] = jstr(m) end
                vp[i] = '{"Mesh": ' .. jstr(V.mesh(o.key, k) or "") .. ', "Materials": [' .. table.concat(mats, ", ") ..
                    '], "PonyPhysics": ' .. jstr(PONY) .. '}'
            end
            entries[#entries + 1] = table.concat({
                ' {',
                '  "UniqueFitID": ' .. jstr("SurvivalProtocol_" .. o.key) .. ',',
                '  "Requirement": "None",',
                '  "CharacterID": "Eve",',
                '  "DisplayName": ' .. jstr(o.name) .. ',',
                '  "Description": ' .. jstr(o.desc) .. ',',
                '  "FitMeshType": "Body",',
                '  "OutfitTypes": [],',
                '  "OutfitImage": "/Game/Art/UI/Texture/Item/NanoSuit/NanoSuit_Icon_BS_20.NanoSuit_Icon_BS_20",',
                '  "OutfitNames": [' .. table.concat(vn, ", ") .. '],',
                '  "OutfitDatas": [' .. table.concat(vp, ", ") .. '],',
                '  "PonyPhysics": ' .. jstr(PONY),
                ' }' }, "\n")
            names[#names + 1] = o.key .. "x" .. n
        end
    end
    local path = dir .. "\\survival_protocol_outfits.dekcns.json"
    if #entries == 0 then
        os.remove(path)
        log("outfits: none unlocked yet - DekCNS list removed")
        return
    end
    local body = "[\n" .. table.concat(entries, ",\n") .. "\n]\n"
    -- (v48, Schizo 10-24 "Vanguard suit only shows one entry in the CNS menu even though I've unlocked several"): DekCNS reads
    -- each .dekcns.json ONCE per game session (its outfit cache, UseOutfitCache - its own setting, not ours to change), so a
    -- list rewritten after a win only shows after a game restart. The first list of the session is remembered; a later,
    -- different list marks the rewards "stale" and the unlock splash says so.
    if M.outfitBody0 == nil then M.outfitBody0 = body elseif body ~= M.outfitBody0 then M.outfitsStale = true end
    local f = io.open(path, "w")
    if not f then log("outfits: cannot write " .. path); return end
    f:write(body); f:close()
    if M.outfitsStale then log("outfits: list changed this session - DekCNS shows the new outfits after a game restart") end
    log("outfits: DekCNS list written (" .. (all and "ALL - outfits_all.txt" or "unlocked") .. "): " .. table.concat(names, ", "))
end
-- the widget dies with the map: drop it BEFORE the map unloads
function M.forget() tex = {}; bgTex, bgAge, bgQueue = {}, {}, {}; M.bld = nil   -- (v57) cached textures die with the map's widgets
    shown = false; ui = nil; animGen = animGen + 1; cur = nil; curGen = curGen + 1; M.curtainUp = false; top = nil; topGen = topGen + 1; M.topUp = false; M.inStart = false end
function M.savePrewarm()      -- (v61) remember which icon files this build imported (sorted, written only when changed)
    if not M.used then return end
    local l = {}; for f in pairs(M.used) do l[#l + 1] = f end; table.sort(l)
    local s = table.concat(l, "\n")
    if s == M.prewarmSaved or #l == 0 then return end
    local f = io.open(DIR .. "\\menu_icons.txt", "w"); if not f then return end
    f:write(s, "\n"); f:close(); M.prewarmSaved = s; M.prewarm = l
    log("menu: " .. #l .. " icon files recorded in menu_icons.txt (imported first next time)")
end
function M.init(e)
    env = e
    log, try, valid, safe = env.log, env.try, env.valid, env.safe
    DIR = env.dir
    pcall(function()          -- (v61) icon files to import first (written by the last build)
        local f = io.open(DIR .. "\\menu_icons.txt", "r")
        if f then M.prewarm = {}; for l0 in f:lines() do local l = l0:gsub("%s+$", ""); if l:match("^[%w_%-%.]+%.png$") then M.prewarm[#M.prewarm + 1] = l end end; f:close() end
    end)
    pcall(function() local f = io.open(DIR .. "\\no_staged_menu.txt", "r"); if f then f:close(); M.STAGED = false; log("menu: no_staged_menu.txt -> one-frame build") end end)
    M.load()
    -- (v49, Schizo 10-24 "a nexus zip that starts with progress reset") the 0.1.3 release carries reset_progress_013.txt:
    -- on its first start the old progress and run history are moved aside (progress_before_013.txt, sp_state_before_013.*)
    -- and the player starts fresh. Done once: the new progress records progress_reset_013=1, the marker file is removed.
    pcall(function()
        local mk = DIR and (DIR .. "\\reset_progress_013.txt")
        local f = mk and io.open(mk, "r")
        if not f then return end
        f:close()
        if (M.P["progress_reset_013"] or 0) == 0 then
            local moved = {}
            local function mv(a, b)
                local h = io.open(DIR .. "\\" .. a, "r"); if not h then return end; h:close()
                os.remove(DIR .. "\\" .. b)
                if os.rename(DIR .. "\\" .. a, DIR .. "\\" .. b) then moved[#moved + 1] = a .. " -> " .. b end
            end
            mv("progress.txt", "progress_before_013.txt")
            mv("sp_state.lua", "sp_state_before_013.lua")
            mv("sp_state.bak", "sp_state_before_013.bak")
            M.P = { progress_reset_013 = 1 }
            M.save()
            log("menu: 0.1.3 progress reset (fresh start)" .. (#moved > 0 and (": " .. table.concat(moved, ", ")) or ": nothing to move"))
        end
        os.remove(mk)
    end)
    log("menu: progress " .. (next(M.P) and "loaded" or "empty (fresh start)"))
    local ok, err = pcall(M.syncOutfits); if not ok then log("outfits: sync failed: " .. tostring(err)) end
end
return M
