-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's announcer.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header
-- and its fonts: Stellar Blade's own HUD faces (Bold for text, the area banner's FRAHV_1_Font for headlines).
-- announcer v13: Tachy DOWN / BACK notices slam in at the centre (scale punch, hard strobe, shake, sound sting), red / green-gold.
-- announcer v12: separate saved SP music and added-sound volume presets.
-- announcer v11: quieter SP music and brief partner-notice flash/shake.
-- announcer v10: larger hazard-area partner notices that slide into a side countdown.
-- announcer v9: persistent recovery countdown in small left-side notice.
-- announcer v8: small left-side Tachy notices below modifiers.
-- announcer v7: compact partner notices above the combat view.
--[[
  announcer v6 (10-31, laptop Claude; Schizo 10-30 23:20 passing on a player's Nexus suggestion: "the status modifier widgets are
  positioned too low, which obstructs Eve's view ... place it up there", "make sure they don't get in the way of the boss bar"):
  the run-modifier panel moves from the middle-left (y 640) to a compact card in the top-left corner (y 36), kept left of
  x ~1000 of 3840 so it never reaches the boss bar (top centre); smaller type (name 26, lines 22), a smaller icon (84) and a
  faint dark plate behind each modifier so it reads over bright floors. The old place: mods_midleft.txt in the RoguelikeMode folder.

  RoguelikeMode announcer: on-screen splash text + wave counter + announcer voice.

  Visuals: a plain UMG widget built at runtime (canvas + two text blocks), added to the viewport while a
  Roguelike run is in the arena. The splash punches in big, shakes, then fades; the counter stays top-centre.

  Voice: the engine can only play sound assets that were cooked into the game, so the voice lines are plain
  .wav files in  Mods\RoguelikeMode\Announcer\voice\  played by a small hidden helper (announcer.ps1) that the
  mod starts once. The mod tells it what to play by writing Announcer\request.txt. Replace any .wav with your
  own recording (same file name) and it is used next time; delete one and the helper re-creates a robot version.
]]

local A = {}
local log, try, valid, safe

-------------------------------------------------------------------------------
-- paths + voice helper
-------------------------------------------------------------------------------
local function modDir()
    local src = try(function() return debug.getinfo(1, "S").source end) or ""
    local dir = src:match("^@(.*)[/\\]Scripts[/\\][^/\\]+$")
    if dir and dir ~= "" then return dir end
    return "ue4ss\\Mods\\RoguelikeMode"          -- fallback: relative to the game's Win64 folder
end

local ANN_DIR, REQ_FILE
local reqSeq = 0
local helperStarted = false

local function startHelper()
    if helperStarted or not ANN_DIR then return end
    helperStarted = true
    local vbs = ANN_DIR .. "\\launch.vbs"
    local f = io.open(vbs, "r")
    if not f then log("announcer: launch.vbs missing, voice disabled"); return end
    f:close()
    -- 'start /B' returns at once; wscript runs the helper in its own hidden window (never touches the game's console)
    -- (announcer v2, playtest 10-17: os.execute held the game frame for 5.2 s while cmd.exe started) io.popen returns
    -- as soon as the process exists; the pipe is kept (never read or closed) so nothing ever waits on it
    local ok, err = pcall(function()
        if A.QUIT_GUARD and rlQuitting then return end
        A._helperPipe = io.popen('start "" /B wscript.exe //B //Nologo "' .. vbs .. '"')
    end)
    log("announcer: voice helper " .. (ok and "started" or ("failed: " .. tostring(err))))
end

-- (v19) ElevenLabs line pools: Announcer\pool\<pool>_NN.wav. A.say("@wave") plays a random line from the pool,
-- never one of the last few played from that pool. Plain clip names still play Announcer\<clip>.wav.
A.POOLS = { intro = 20, wave = 40, boss = 20, fail = 20, victory = 20 }
local recent = {}
local function pickFromPool(pool)
    local n = A.POOLS[pool]; if not n then return nil end
    local hist = recent[pool] or {}; recent[pool] = hist
    local avoid = {}
    for _, i in ipairs(hist) do avoid[i] = true end
    local i
    for _ = 1, 20 do i = math.random(1, n); if not avoid[i] then break end end
    hist[#hist + 1] = i
    while #hist > math.min(6, math.floor(n / 2)) do table.remove(hist, 1) end
    return string.format("pool\\%s_%02d", pool, i)
end

function A.say(clip)
    if not REQ_FILE then return end
    if clip:sub(1, 1) == "@" then clip = pickFromPool(clip:sub(2)) or clip:sub(2) end
    reqSeq = reqSeq + 1
    safe("announcer request", function()
        local f = io.open(REQ_FILE, "w")
        if f then f:write(string.format("%d %s %d %.3f\n", reqSeq, clip, os.time(), A.audio and A.audio.soundGain("voice") or 0.45)); f:close() end
    end)
end

-- (v23.1) sound effects go through their own request file so they can overlap the voice
local sfxSeq = 0
function A.sfx(clip)
    if not ANN_DIR then return end
    sfxSeq = sfxSeq + 1
    safe("sfx request", function()
        local f = io.open(ANN_DIR .. "\\sfx_request.txt", "w")
        if f then f:write(string.format("%d %s %d %.3f\n", sfxSeq, clip, os.time(), A.audio and A.audio.soundGain("fx") or 0.20)); f:close() end
    end)
end

-- (v24) music through the helper (Music\<track>.mp3, crossfaded). The helper loops by position; as a fallback the
-- script also restarts a looping track every TRACK_LEN seconds.
local musSeq, musGen = 0, 0
A.TRACK_LEN = 179
A.HELPER_LOOPS = true   -- (v25) the helper loops tracks itself (Music\\loops.txt, seamless); no script restarts
A.TRACK_LENS = {d1_a = 173, d1_b = 175, d2_a = 158, d2_b = 166, d3_a = 160, d3_b = 170, d4_a = 176, d4_b = 176, d5_a = 176, d5_b = 169, fail_a = 176, fail_b = 179, final_a = 168, final_b = 174, sub_a = 157, sub_b = 96, win_a = 141, win_b = 165, d5_c = 180, omega_a = 180 }   -- (v25) in-game cuts have shorter lead-ups, so each loops at its own length
A.MUSIC_GAIN = 0.30 -- SP music only: 40 percent below the previous 0.50 base.
A.track = nil
local function musWrite(line)
    if not ANN_DIR then return end
    musSeq = musSeq + 1
    safe("music request", function()
        local f = io.open(ANN_DIR .. "\\music_request.txt", "w")
        if f then f:write(string.format("%d %s\n", musSeq, line)); f:close() end
    end)
end
function A.music(track, loop, fadeMs)
    if A.onMusicOwnership then A.onMusicOwnership(true,fadeMs) end
    musGen = musGen + 1
    local gen = musGen
    A.track = track
    -- (v2) 5th field = music volume: the configured SP music gain times the game's own Music slider (A.volFn, set by main.lua)
    local v = 1
    if A.volFn then local ok, r = pcall(A.volFn); if ok and type(r) == "number" then v = r end end
    musWrite(string.format("play %s %d %d %.3f", track, loop and 1 or 0, fadeMs or 1500, (A.audio and A.audio.musicGain() or A.MUSIC_GAIN) * v))
    if loop and not A.HELPER_LOOPS then
        local function again()
            if gen ~= musGen then return end
            musWrite(string.format("play %s 1 300", track))
            ExecuteWithDelay((A.TRACK_LENS[track] or A.TRACK_LEN) * 1000, again)
        end
        ExecuteWithDelay((A.TRACK_LENS[track] or A.TRACK_LEN) * 1000, again)
    end
end
-- (announcer v5, lua237: music follows the Music slider while it plays, not only when a track starts) the helper's
-- "vol" request sets the playing track's volume directly: same SP gain as A.music
function A.musicVolume(v)
    if not A.track or type(v) ~= "number" then return end
    musWrite(string.format("vol %.3f", (A.audio and A.audio.musicGain() or A.MUSIC_GAIN) * math.max(0, math.min(1, v))))
end
function A.musicStop(fadeMs)
    if A.onMusicOwnership then A.onMusicOwnership(false,fadeMs) end
    musGen = musGen + 1
    if A.track then musWrite(string.format("stop %d", fadeMs or 1500)) end
    A.track = nil
end

-------------------------------------------------------------------------------
-- widget
-------------------------------------------------------------------------------
local hud = nil            -- { w=, canvas=, big=, small=, counter= }
local fontObj = nil
-- (v27 typography) same faces as the menu: Rajdhani (the title-menu font) for text, the STELLAR BLADE logo face
-- for headline words, Mideum (light) for secondary lines
-- (SBO) Stellar Blade's HUD faces: Bold (its HUD and system notices) for text, FRAHV_1_Font (the area-name banner,
-- WB_MainHUD_Area) for headline words, Mideum for secondary lines. Each role takes the first path that loads.
local FONT_PATHS = { "/Game/Art/Font/Bold.Bold", "/Game/Art/Font/AGENCYB.AGENCYB", "/Game/Art/Font/Rajdhani-BoldM_Font.Rajdhani-BoldM_Font" }
local ROLE_FONTS = { title = { "/Game/Art/Font/English/FRAHV_1_Font.FRAHV_1_Font", "/Game/Art/Font/English/FZSHANGYTJW_Font.FZSHANGYTJW_Font" },
    light = { "/Game/Art/Font/Mideum.Mideum" } }
local roleObjs = {}
local function roleFont(role)
    for _, p in ipairs(ROLE_FONTS[role] or {}) do
        if roleObjs[p] and valid(roleObjs[p]) then return roleObjs[p] end
        local f = StaticFindObject(p)
        if not valid(f) then f = try(function() return LoadAsset(p) end) end
        if valid(f) then roleObjs[p] = f; return f end
    end
end

local function findFont()
    if fontObj and valid(fontObj) then return fontObj end
    for _, p in ipairs(FONT_PATHS) do
        local f = StaticFindObject(p)
        if not valid(f) then f = try(function() return LoadAsset(p) end) end
        if valid(f) then fontObj = f; log("announcer: font " .. p); return f end
    end
    log("announcer: game fonts not found, using the default font")
    return nil
end

local function cls(path) local c = StaticFindObject(path); if not valid(c) then error("class not found: " .. path) end; return c end

local function setFont(tb, size, outline, outlineColor, role)
    -- write straight into the text block's font struct (passing a whole struct table fails on its null
    -- FontMaterial); the widget isn't on screen yet, so the values are picked up when it is built
    local f = (role and roleFont(role)) or findFont()
    local font = tb.Font
    if f then safe("font object", function() font.FontObject = f end) end
    safe("font size", function() font.Size = size end)
    safe("font spacing", function() font.LetterSpacing = role == "title" and 0 or (role == "light" and 160 or 40) end)
    safe("font outline", function()
        font.OutlineSettings.OutlineSize = outline
        local oc = outlineColor or { 0.0, 0.0, 0.0, 1.0 }
        font.OutlineSettings.OutlineColor = { R = oc[1], G = oc[2], B = oc[3], A = oc[4] }
    end)
    safe("font shadow", function()
        tb:SetShadowOffset({ X = 4.0, Y = 4.0 })
        tb:SetShadowColorAndOpacity({ R = 0.0, G = 0.0, B = 0.0, A = 0.85 })
    end)
end

local function setColor(tb, c, a)
    tb:SetColorAndOpacity({ SpecifiedColor = { R = c[1], G = c[2], B = c[3], A = a or 1.0 }, ColorUseRule = 0 })
end

A.setFont = setFont      -- (v23) shared with hazards.lua

local function addText(tree, canvas, name, ay, size, outline, outlineColor, role)
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    local slot = canvas:AddChildToCanvas(tb)
    slot:SetAnchors({ Minimum = { X = 0.5, Y = ay }, Maximum = { X = 0.5, Y = ay } })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(true)
    slot:SetPosition({ X = 0.0, Y = 0.0 })
    tb:SetJustification(1)                         -- centre
    setFont(tb, size, outline, outlineColor, role)
    tb:SetText(FText(""))
    tb:SetRenderOpacity(0.0)
    return tb
end

-- top-left text (run modifier list)
local function addTextTL(tree, canvas, name, x, y, size, outline, role)
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    local slot = canvas:AddChildToCanvas(tb)
    slot:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 0.0, Y = 0.0 } })
    slot:SetAlignment({ X = 0.0, Y = 0.0 })
    slot:SetAutoSize(true)
    slot:SetPosition({ X = x, Y = y })
    tb:SetJustification(0)                         -- left
    setFont(tb, size, outline, nil, role)
    tb:SetText(FText(""))
    tb:SetRenderOpacity(0.0)
    return tb
end

-- top-right text (enemy roster), right-aligned against the screen edge
local function addTextTR(tree, canvas, name, x, y, size, outline, role)
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    local slot = canvas:AddChildToCanvas(tb)
    slot:SetAnchors({ Minimum = { X = 1.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 0.0 } })
    slot:SetAlignment({ X = 1.0, Y = 0.0 })
    slot:SetAutoSize(true)
    slot:SetPosition({ X = -x, Y = y })
    tb:SetJustification(2)                         -- right
    setFont(tb, size, outline, nil, role)
    tb:SetText(FText(""))
    tb:SetRenderOpacity(0.0)
    return tb
end

local function addBand(tree, canvas, name, ay, w, h)
    local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName(name))
    local slot = canvas:AddChildToCanvas(im)
    slot:SetAnchors({ Minimum = { X = 0.5, Y = ay }, Maximum = { X = 0.5, Y = ay } })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(false)
    slot:SetSize({ X = w, Y = h })
    slot:SetPosition({ X = 0.0, Y = 0.0 })
    im:SetColorAndOpacity({ R = 1.0, G = 1.0, B = 1.0, A = 1.0 })
    im:SetRenderOpacity(0.0)
    return im
end

local function buildHud()
    local gi = FindFirstOf("GameInstance")
    if not valid(gi) then error("no GameInstance") end
    local stamp = tostring(os.time()) .. tostring(math.random(1000, 9999))
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("RL_Hud_" .. stamp))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("RL_HudTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("RL_Canvas"))
    tree.RootWidget = canvas
    local h = { w = w, canvas = canvas }
    -- (v20.1) full-screen black veil, the back-most layer: covers the game's own death screen on PROTOCOL FAILED
    local okVeil, errVeil = pcall(function()
        local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName("RL_Veil"))
        local vs = canvas:AddChildToCanvas(im)
        im:SetColorAndOpacity({ R = 0.0, G = 0.0, B = 0.0, A = 1.0 })
        im:SetRenderOpacity(0.0)
        h.veil = im
        if not pcall(function()
            vs:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } })
            vs:SetOffsets({ Left = 0.0, Top = 0.0, Right = 0.0, Bottom = 0.0 })
        end) then                                   -- fallback: a centred block bigger than any screen
            vs:SetAnchors({ Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } })
            vs:SetAlignment({ X = 0.5, Y = 0.5 }); vs:SetAutoSize(false); vs:SetSize({ X = 8000, Y = 5000 })
        end
    end)
    if not okVeil then log("announcer: veil not built: " .. tostring(errVeil)) end
    -- back to front: colour band, thin edge lines, glow copy, drop shadow copy, the text itself
    h.band      = addBand(tree, canvas, "RL_Band", 0.36, 2100, 175)
    h.lineTop   = addBand(tree, canvas, "RL_LineTop", 0.36 - 0.083, 2100, 4)
    h.lineBot   = addBand(tree, canvas, "RL_LineBot", 0.36 + 0.083, 2100, 4)
    -- (v27) headline in the STELLAR BLADE logo face (wide: 96 fits "FINAL BOSS APPEARS!" on screen)
    h.bigGlow   = addText(tree, canvas, "RL_BigGlow", 0.36, 96, 16, { 1.0, 1.0, 1.0, 0.55 }, "title")   -- soft halo
    h.bigShadow = addText(tree, canvas, "RL_BigShadow", 0.36, 96, 6, nil, "title")
    h.big       = addText(tree, canvas, "RL_Big", 0.36, 96, 6, nil, "title")
    h.smallShadow = addText(tree, canvas, "RL_SmallShadow", 0.36 + 0.115, 44, 3)
    h.small     = addText(tree, canvas, "RL_Small", 0.36 + 0.115, 44, 3)
    -- (v22.1) moved to the bottom centre, between Eve's HP bars (bottom-left) and the skill wheel (bottom-right);
    -- at the top it covered the game's item-pickup notices, and the top centre is kept for the hazard banner
    h.counter = addText(tree, canvas, "RL_Counter", 0.955, 30, 3, nil, "title")
    h.tachyTitle = addText(tree, canvas, "RL_TachyTitle", 0.36, 34, 2, nil, "title")
    h.tachyDetail = addText(tree, canvas, "RL_TachyDetail", 0.39, 24, 2)
    for _, text in ipairs({ h.tachyTitle, h.tachyDetail }) do
        text.Slot:SetAnchors({ Minimum = { X = 0, Y = text == h.tachyTitle and 0.36 or 0.39 },
            Maximum = { X = 0, Y = text == h.tachyTitle and 0.36 or 0.39 } })
        text.Slot:SetAlignment({ X = 0, Y = 0.5 })
        text.Slot:SetPosition({ X = 24, Y = 0 })
        text:SetJustification(0)
    end
    h.hint = addText(tree, canvas, "RL_Hint", 0.86, 36, 2)            -- key hint under the fail screen
    -- run modifiers, top-left: name (gold), upside (green), downside (red) for up to 2 modifiers
    -- (v21.1) moved down to the middle-left (the game shows objectives / notices in the top corners) and each
    -- modifier gets a round icon (Icons\mod_<name>.png) left of its text
    h.mods = {}
    local top = not A.MODS_MIDLEFT
    for i = 1, 2 do
        local y0 = top and (36 + (i - 1) * 124) or (640 + (i - 1) * 170)
        local plate = nil
        if top then
            plate = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName("RL_ModPlate" .. i))
            local ps = canvas:AddChildToCanvas(plate)
            ps:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 0.0, Y = 0.0 } })
            ps:SetAlignment({ X = 0.0, Y = 0.0 }); ps:SetAutoSize(false)
            ps:SetSize({ X = 960, Y = 112 }); ps:SetPosition({ X = 24, Y = y0 - 6 })
            plate:SetColorAndOpacity({ R = 0.0, G = 0.0, B = 0.0, A = 0.38 })
            plate:SetRenderOpacity(0.0)
        end
        local icon = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName("RL_ModIcon" .. i))
        local sl = canvas:AddChildToCanvas(icon)
        sl:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 0.0, Y = 0.0 } })
        sl:SetAlignment({ X = 0.0, Y = 0.0 }); sl:SetAutoSize(false)
        if top then sl:SetSize({ X = 84, Y = 84 }); sl:SetPosition({ X = 40, Y = y0 + 8 })
        else sl:SetSize({ X = 118, Y = 118 }); sl:SetPosition({ X = 48, Y = y0 + 4 }) end
        icon:SetRenderOpacity(0.0)
        if top then
            h.mods[i] = {
                icon = icon, plate = plate,
                name = addTextTL(tree, canvas, "RL_ModName" .. i, 140, y0, 26, 3, "title"),
                up   = addTextTL(tree, canvas, "RL_ModUp" .. i, 140, y0 + 38, 22, 2),
                down = addTextTL(tree, canvas, "RL_ModDown" .. i, 140, y0 + 70, 22, 2),
            }
        else
            h.mods[i] = {
                icon = icon,
                name = addTextTL(tree, canvas, "RL_ModName" .. i, 184, y0 + 4, 32, 3, "title"),
                up   = addTextTL(tree, canvas, "RL_ModUp" .. i, 184, y0 + 50, 30, 2),
                down = addTextTL(tree, canvas, "RL_ModDown" .. i, 184, y0 + 88, 30, 2),
            }
        end
    end
    -- enemy roster, top-right: header + one name/traits pair per tier seen this run
    h.rosterHead = addTextTR(tree, canvas, "RL_RosterHead", 48, 330, 24, 2, "light")
    h.roster = {}
    for i = 1, 6 do                                -- (v27) 6 rows: the Omega tier (Revenants) too
        local y0 = 370 + (i - 1) * 78
        h.roster[i] = {
            name   = addTextTR(tree, canvas, "RL_RosterName" .. i, 48, y0 + 2, 28, 3, "title"),
            traits = addTextTR(tree, canvas, "RL_RosterTraits" .. i, 48, y0 + 40, 24, 2),
        }
    end
    w:SetVisibility(4)                             -- SelfHitTestInvisible: never eats mouse/keys
    w:AddToViewport(450)
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    log("announcer: HUD widget created")
    return h
end

local function getHud()
    if hud and valid(hud.w) and valid(hud.big) then return hud end
    hud = nil
    local ok, h = pcall(buildHud)
    if ok then hud = h else log("announcer: HUD build failed: " .. tostring(h)) end
    return hud
end

-------------------------------------------------------------------------------
-- animation (runs only for ~2.5 s per splash, ~30 fps)
-------------------------------------------------------------------------------
local animGen = 0
local FRAME_MS = 33

local splashColor = { 1.0, 1.0, 1.0 }
local LAYERS = { "band", "lineTop", "lineBot", "bigGlow", "bigShadow", "big", "smallShadow", "small" }

local function setImgColor(im, c, a) im:SetColorAndOpacity({ R = c[1], G = c[2], B = c[3], A = a }) end

local function animateSplash(dur, hold, frantic)
    animGen = animGen + 1
    local gen = animGen
    local t0 = os.clock()                          -- (wall-clock seconds on Windows)
    local flashed = false
    local function frame()
        if gen ~= animGen then return end
        ExecuteInGameThread(function()
            if gen ~= animGen or not hud then return end
            local ok = pcall(function()
                if not (valid(hud.big) and valid(hud.small)) then error("gone") end
                local e = math.min(os.clock() - t0, dur)
                local c = splashColor
                -- slam: scale 2.8 -> 0.85 over 0.2 s, settle to 1.0
                local s
                if e < 0.20 then s = 2.8 - 1.95 * (e / 0.20)
                elseif e < 0.32 then s = 0.85 + 0.15 * ((e - 0.20) / 0.12)
                else s = 1.0 + 0.02 * math.sin(e * 9) end           -- slow "breathing" while held
                local amp = (e < 0.9) and (30 * (1 - e / 0.9) + 3) or 2
                if frantic then amp = math.max(amp, 12 + 6 * math.random()) end   -- (v25) boss: keeps shaking
                local dx, dy = (math.random() * 2 - 1) * amp, (math.random() * 2 - 1) * amp
                local rot = (e < 0.6) and ((math.random() * 2 - 1) * 5 * (1 - e / 0.6)) or 0
                local a = 1.0
                if e > dur - 0.45 and not hold then a = math.max(0, (dur - e) / 0.45) end
                -- white impact flash for the first 0.12 s, then the tier colour
                if e < 0.12 then setColor(hud.big, { 1.0, 1.0, 1.0 })
                elseif frantic then setColor(hud.big, (math.floor(e * 8) % 2 == 0) and c or { 1.0, 1.0, 1.0 })   -- flicker
                elseif not flashed then flashed = true; setColor(hud.big, c) end
                for _, tb in ipairs({ hud.big, hud.bigShadow, hud.bigGlow }) do
                    tb:SetRenderTransformAngle(rot)
                end
                hud.big:SetRenderScale({ X = s, Y = s })
                hud.big:SetRenderTranslation({ X = dx, Y = dy })
                hud.big:SetRenderOpacity(a)
                -- drop shadow: same text, black, offset down-right
                hud.bigShadow:SetRenderScale({ X = s, Y = s })
                hud.bigShadow:SetRenderTranslation({ X = dx + 9, Y = dy + 12 })
                hud.bigShadow:SetRenderOpacity(0.8 * a)
                -- glow: a bigger, flickering copy in the tier colour behind
                local gs = s * (1.10 + 0.04 * math.sin(e * 23))
                hud.bigGlow:SetRenderScale({ X = gs, Y = gs })
                hud.bigGlow:SetRenderTranslation({ X = dx, Y = dy })
                hud.bigGlow:SetRenderOpacity((0.30 + 0.12 * math.random()) * a)
                -- band: sweeps open from the centre, flashes white on impact
                local open = math.min(1, e / 0.18)
                hud.band:SetRenderScale({ X = open, Y = 1.0 + (e < 0.15 and (0.15 - e) * 3 or 0) })
                setImgColor(hud.band, e < 0.10 and { 1, 1, 1 } or c, (e < 0.10 and 0.55 or 0.22) * a)
                hud.band:SetRenderOpacity(1)
                for _, ln in ipairs({ hud.lineTop, hud.lineBot }) do
                    ln:SetRenderScale({ X = math.min(1, e / 0.3), Y = 1 })
                    setImgColor(ln, c, 0.9 * a)
                    ln:SetRenderOpacity(1)
                end
                hud.small:SetRenderTranslation({ X = dx * 0.4, Y = dy * 0.4 })
                hud.small:SetRenderOpacity(e > 0.25 and a or 0)
                hud.smallShadow:SetRenderTranslation({ X = dx * 0.4 + 4, Y = dy * 0.4 + 5 })
                hud.smallShadow:SetRenderOpacity(e > 0.25 and 0.8 * a or 0)
            end)
            if not ok then return end
            if os.clock() - t0 < dur then ExecuteWithDelay(FRAME_MS, frame)
            elseif hold then return                                   -- (v20.1) leave the last frame on screen
            else safe("splash end", function()
                for _, k in ipairs(LAYERS) do if hud[k] then hud[k]:SetRenderOpacity(0) end end
            end) end
        end)
    end
    frame()
end

-- bump the counter when it changes
local function pulseCounter()
    local gen = (A._cgen or 0) + 1; A._cgen = gen
    local steps, i = 12, 0
    local function f()
        if A._cgen ~= gen then return end
        ExecuteInGameThread(function()
            if not hud then return end
            i = i + 1
            local ok = pcall(function()
                local s = 1.0 + 0.5 * (1 - i / steps)
                hud.counter:SetRenderScale({ X = s, Y = s })
            end)
            if ok and i < steps then ExecuteWithDelay(FRAME_MS, f) end
        end)
    end
    f()
end

-------------------------------------------------------------------------------
-- public API
-------------------------------------------------------------------------------
local WHITE = { 1.0, 1.0, 1.0 }

function A.tachyNotice(title, detail, persistent)
    local h=getHud();if not h then return end
    -- Countdown updates only replace text; they never replay or restart the entrance.
    if persistent and h.tachyPersistent and h.tachyCurrentTitle==title then
        h.tachyDetail:SetText(FText(detail));return
    end
    h.tachyNoticeGeneration=(h.tachyNoticeGeneration or 0)+1
    local generation=h.tachyNoticeGeneration
    h.tachyCurrentTitle,h.tachyPersistent=title,persistent
    h.tachyTitle:SetText(FText(title));h.tachyDetail:SetText(FText(detail))
    setColor(h.tachyTitle,title:find("DOWN") and {1,0.18,0.12} or {0.25,1,0.55})
    local function live()
        return hud==h and valid(h.w) and h.tachyNoticeGeneration==generation
    end
    local function position(t)
        local eased=1-(1-t)^3
        for _,item in ipairs({{h.tachyTitle,0.36,0},{h.tachyDetail,0.395,44}}) do
            local text,y,offset=item[1],item[2],item[3]
            local x=0.5*(1-eased)
            local ay=y*eased
            text.Slot:SetAnchors({Minimum={X=x,Y=ay},Maximum={X=x,Y=ay}})
            text.Slot:SetAlignment({X=0.5*(1-eased),Y=0.5})
            -- Current hazard card ends at (400+150)*0.6 = 330 slate units.
            text.Slot:SetPosition({X=24*eased,Y=(370+offset)*(1-eased)})
            text:SetJustification(t<0.5 and 1 or 0)
        end
    end
    position(0)
    h.tachyTitle:SetRenderOpacity(title=="" and 0 or 1)
    h.tachyDetail:SetRenderOpacity(title=="" and 0 or 1)
    if title=="" then return end
    -- (v13, Schizo 11-11 'needs to be flashier and more attention grabbing'): the notice slams in at the centre - 2.6x
    -- scale punching down to 1.5x with an overshoot, a hard white / colour strobe, a strong decaying shake and a sound
    -- sting - holds there, then shrinks back to 1x on its way to the side (down) or fades (back). DOWN is red, BACK green-gold.
    local down = title:find("DOWN") ~= nil
    local base = down and {1,0.18,0.12} or {0.25,1,0.55}
    local alt = down and {1,1,1} or {1,0.85,0.25}
    h.tachyBase = base
    local function scale(sc)
        pcall(function() h.tachyTitle:SetRenderScale({X=sc,Y=sc}) end)
        pcall(function() h.tachyDetail:SetRenderScale({X=math.max(1,sc*0.8),Y=math.max(1,sc*0.8)}) end)
    end
    h.tachyScale = scale
    if A.sfx then A.sfx(down and "tier_warn" or "unlock_fanfare_" .. math.random(1,3)) end
    do
        local frame=0
        local N=28
        local function accent()
            if not live() then return end
            frame=frame+1
            local t=frame/N
            -- scale: 2.6 -> 1.5 with a small overshoot around frame 10
            local sc=1.5+1.1*math.max(0,1-t*2.2)^2 - (frame>=8 and frame<=14 and 0.12*math.sin((frame-8)/6*math.pi) or 0)
            scale(sc)
            local intensity=math.max(0,1-t)
            local x=(frame%2==0 and 1 or -1)*18*intensity
            local y=((frame%3)-1)*8*intensity
            h.tachyTitle.Slot:SetPosition({X=x,Y=370+y})
            h.tachyDetail.Slot:SetPosition({X=x*0.5,Y=414+y*0.5})
            local bright=frame%4<2
            setColor(h.tachyTitle,bright and alt or base)
            h.tachyTitle:SetRenderOpacity(bright and 1 or 0.85)
            if frame<N then ExecuteWithDelay(25,function() ExecuteInGameThread(accent) end)
            else position(0);scale(1.5);setColor(h.tachyTitle,base);h.tachyTitle:SetRenderOpacity(1) end
        end
        accent()
    end
    if persistent then
        ExecuteWithDelay(2600,function() ExecuteInGameThread(function()
            if not live() then return end
            local frame=0
            local function slide()
                if not live() then return end
                frame=frame+1;position(math.min(1,frame/24));if h.tachyScale then h.tachyScale(1.5-0.5*math.min(1,frame/24)) end
                if frame<24 then ExecuteWithDelay(25,function() ExecuteInGameThread(slide) end) end
            end
            slide()
        end) end)
    else
        ExecuteWithDelay(3000,function() ExecuteInGameThread(function()
            if not live() then return end
            local frame=0
            local function fade()
                if not live() then return end
                frame=frame+1
                h.tachyTitle:SetRenderOpacity(math.max(0,1-frame/12))
                h.tachyDetail:SetRenderOpacity(math.max(0,1-frame/12))
                if frame<12 then ExecuteWithDelay(25,function() ExecuteInGameThread(fade) end) end
            end
            fade()
        end) end)
    end
end

function A.splash(big, small, color, dur, hold, frantic)
    local h = getHud(); if not h then return end
    safe("splash", function()
        splashColor = color or WHITE
        for _, tb in ipairs({ h.big, h.bigShadow, h.bigGlow }) do tb:SetText(FText(big)) end
        for _, tb in ipairs({ h.small, h.smallShadow }) do tb:SetText(FText(small or "")) end
        setColor(h.big, WHITE)
        setColor(h.bigShadow, { 0.0, 0.0, 0.0 })
        setColor(h.bigGlow, splashColor)
        setColor(h.small, WHITE)
        setColor(h.smallShadow, { 0.0, 0.0, 0.0 })
    end)
    animateSplash(dur or 2.4, hold, frantic)
end

-- (v4, user 10-18 13:19 "the arena entry splash looks bizarre, shaky and unfinished - needs to be sleeker and exciting")
-- A.intro: a cinematic stinger with no random shake. A dark strip opens from the centre line, two gold rules draw outwards,
-- the headline glides in from the left and locks with one glow flash, the subtitle rises in under it, a light sweep
-- crosses the strip; on the way out the headline glides on to the right and the strip closes.
local function ease(x) x = math.max(0, math.min(1, x)); return 1 - (1 - x) ^ 3 end          -- ease-out cubic
local function easeIn(x) x = math.max(0, math.min(1, x)); return x * x * x end
local function animateIntro(dur)
    animGen = animGen + 1
    local gen, t0 = animGen, os.clock()
    local function frame()
        if gen ~= animGen then return end
        ExecuteInGameThread(function()
            if gen ~= animGen or not hud then return end
            local ok = pcall(function()
                if not (valid(hud.big) and valid(hud.small)) then error("gone") end
                local e = math.min(os.clock() - t0, dur)
                local c = splashColor
                local out = easeIn((e - (dur - 0.45)) / 0.45)                 -- 0 until the last 0.45 s, then 0 -> 1
                -- strip: opens vertically 0 -> 1 over 0.3 s, closes on the way out
                local open = ease(e / 0.30) * (1 - out)
                hud.band:SetRenderScale({ X = 1.0, Y = math.max(0.001, open) })
                setImgColor(hud.band, { 0.02, 0.02, 0.03 }, 0.62)
                hud.band:SetRenderOpacity(open > 0.001 and 1 or 0)
                -- gold rules: draw out from the centre (0.1 -> 0.55 s), slide with the strip edges
                local draw = ease((e - 0.10) / 0.45) * (1 - out)
                for i, ln in ipairs({ hud.lineTop, hud.lineBot }) do
                    ln:SetRenderScale({ X = math.max(0.001, draw), Y = 1 })
                    ln:SetRenderTranslation({ X = 0, Y = (i == 1 and 1 or -1) * 80 * (1 - open) })
                    setImgColor(ln, c, 0.95)
                    ln:SetRenderOpacity(draw > 0.001 and 1 or 0)
                end
                -- headline: glides in from the left (0.15 -> 0.65 s), settles, glides out to the right
                local inn = ease((e - 0.15) / 0.50)
                local x = -90 * (1 - inn) + 70 * out
                local s = 1.06 - 0.06 * inn
                local a = inn * (1 - out)
                setColor(hud.big, WHITE)
                for _, tb in ipairs({ hud.big, hud.bigShadow, hud.bigGlow }) do tb:SetRenderTransformAngle(0) end
                hud.big:SetRenderScale({ X = s, Y = s })
                hud.big:SetRenderTranslation({ X = x, Y = 0 })
                hud.big:SetRenderOpacity(a)
                hud.bigShadow:SetRenderScale({ X = s, Y = s })
                hud.bigShadow:SetRenderTranslation({ X = x + 4, Y = 6 })
                hud.bigShadow:SetRenderOpacity(0.55 * a)
                -- glow: one flash as the headline locks (peak at 0.65 s), then a slow, low breathing
                local lock = e - 0.65
                local g = (lock < 0) and 0.25 * inn or (0.18 + 0.5 * math.exp(-lock * 5) + 0.04 * math.sin(e * 3.0))
                setColor(hud.bigGlow, c)
                hud.bigGlow:SetRenderScale({ X = s * 1.04, Y = s * 1.04 })
                hud.bigGlow:SetRenderTranslation({ X = x, Y = 0 })
                hud.bigGlow:SetRenderOpacity(g * (1 - out))
                -- subtitle: rises 18 px into place (0.45 -> 0.9 s), in the accent colour
                local sub = ease((e - 0.45) / 0.45)
                local sy = 18 * (1 - sub)
                setColor(hud.small, c)
                hud.small:SetRenderTranslation({ X = 40 * out, Y = sy })
                hud.small:SetRenderOpacity(sub * (1 - out))
                hud.smallShadow:SetRenderTranslation({ X = 40 * out + 3, Y = sy + 4 })
                hud.smallShadow:SetRenderOpacity(0.6 * sub * (1 - out))
            end)
            if not ok then return end
            if os.clock() - t0 < dur then ExecuteWithDelay(16, frame)
            else safe("intro end", function()
                for _, k in ipairs(LAYERS) do if hud[k] then hud[k]:SetRenderOpacity(0) end end
                hud.band:SetRenderScale({ X = 1, Y = 1 })
                for _, ln in ipairs({ hud.lineTop, hud.lineBot }) do ln:SetRenderTranslation({ X = 0, Y = 0 }) end
                for _, tb in ipairs({ hud.big, hud.bigGlow, hud.small }) do tb:SetRenderTranslation({ X = 0, Y = 0 }) end
            end) end
        end)
    end
    frame()
end

function A.intro(big, small, color, dur)
    local h = getHud(); if not h then return end
    safe("intro", function()
        splashColor = color or WHITE
        for _, tb in ipairs({ h.big, h.bigShadow, h.bigGlow }) do tb:SetText(FText(big)) end
        for _, tb in ipairs({ h.small, h.smallShadow }) do tb:SetText(FText(small or "")) end
        setColor(h.bigShadow, { 0.0, 0.0, 0.0 })
        setColor(h.smallShadow, { 0.0, 0.0, 0.0 })
    end)
    animateIntro(dur or 3.0)
end

-- (v20.1) PROTOCOL FAILED as a full screen: black veil over the game's YOU DIED art, the splash held on screen, and
-- a key hint. on=false clears it. (The widgets die with the map, so Exit / Retry also clear it.)
function A.failScreen(on, big, small, color, hint)
    local h = getHud(); if not h then return end
    safe("fail screen", function()
        if not on then
            if h.veil then h.veil:SetRenderOpacity(0) end; h.hint:SetRenderOpacity(0)
            return
        end
        if h.veil then h.veil:SetRenderOpacity(1.0) end
        h.hint:SetText(FText(hint or "")); setColor(h.hint, { 0.85, 0.85, 0.85 }); h.hint:SetRenderOpacity(1.0)
    end)
    if on then A.splash(big, small, color, 3.5, true) end
end

function A.counter(text, color)
    local h = getHud(); if not h then return end
    safe("counter", function()
        h.counter:SetText(FText(text))
        setColor(h.counter, color or WHITE)
        h.counter:SetRenderOpacity(text == "" and 0 or 1)
    end)
    if text ~= "" then pulseCounter() end
end

function A.hide()
    if hud then
        hud.tachyNoticeGeneration=(hud.tachyNoticeGeneration or 0)+1
        hud.tachyPersistent=false;hud.tachyCurrentTitle=nil
    end
    animGen = animGen + 1; A._cgen = (A._cgen or 0) + 1
    if hud then safe("hud hide", function()
        if valid(hud.w) then
            for _, k in ipairs(LAYERS) do if hud[k] then hud[k]:SetRenderOpacity(0) end end
            hud.counter:SetRenderOpacity(0)
            hud.tachyTitle:SetRenderOpacity(0)
            hud.tachyDetail:SetRenderOpacity(0)
            if hud.veil then hud.veil:SetRenderOpacity(0) end
            if hud.hint then hud.hint:SetRenderOpacity(0) end
            for _, m in ipairs(hud.mods or {}) do m.name:SetRenderOpacity(0); m.up:SetRenderOpacity(0); m.down:SetRenderOpacity(0); if m.icon then m.icon:SetRenderOpacity(0) end end
            if hud.rosterHead then hud.rosterHead:SetRenderOpacity(0) end
            for _, r in ipairs(hud.roster or {}) do r.name:SetRenderOpacity(0); r.traits:SetRenderOpacity(0) end
        end
    end) end
end

-- list = { { name=, up=, down= }, ... } (empty list clears)
-- modifier icons: PNGs in Mods\RoguelikeMode\Icons\mod_<slug>.png, imported once each
local modTex = {}
function modIcon(ctx, slug)
    local t = modTex[slug]
    if t and valid(t) then return t end
    local dir = ANN_DIR and ANN_DIR:gsub("Announcer$", "Icons")
    if not dir then return nil end
    local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    t = try(function() return krl:ImportFileAsTexture2D(ctx, dir .. "\\mod_" .. slug .. ".png") end)
    if t and valid(t) then modTex[slug] = t; return t end
    log("announcer: no icon for modifier " .. slug)
    return nil
end
function A.setMods(list)
    -- clearing never builds the HUD (it may be called while a map is changing)
    local h
    if #list == 0 then h = (hud and valid(hud.w)) and hud or nil else h = getHud() end
    if not h or not h.mods then return end
    safe("mods panel", function()
        for i, m in ipairs(h.mods) do
            local d = list[i]
            if d then
                if m.icon then
                    local slug = d.name:lower():gsub("[^a-z0-9]+", "_"):gsub("^_+", ""):gsub("_+$", "")
                    local t = modIcon(h.w, slug)
                    if t then safe("mod icon", function() m.icon:SetBrushFromTexture(t, false) end) end
                    m.icon:SetRenderOpacity(t and 1 or 0)
                end
                m.name:SetText(FText("MODIFIER: " .. d.name:upper())); setColor(m.name, { 1.0, 0.78, 0.2 })
                m.up:SetText(FText("+ " .. d.up)); setColor(m.up, { 0.45, 1.0, 0.45 })
                m.down:SetText(FText("- " .. d.down)); setColor(m.down, { 1.0, 0.42, 0.38 })
                m.name:SetRenderOpacity(1); m.up:SetRenderOpacity(1); m.down:SetRenderOpacity(1)
                if m.plate then m.plate:SetRenderOpacity(1) end
            else
                m.name:SetRenderOpacity(0); m.up:SetRenderOpacity(0); m.down:SetRenderOpacity(0)
                if m.plate then m.plate:SetRenderOpacity(0) end
                if m.icon then m.icon:SetRenderOpacity(0) end
            end
        end
    end)
end

-- list = { { title=, traits=, color=, new=bool }, ... } in tier order (empty list clears)
function A.setRoster(list)
    local h
    if #list == 0 then h = (hud and valid(hud.w)) and hud or nil else h = getHud() end
    if not h or not h.roster then return end
    local pulse
    safe("roster panel", function()
        h.rosterHead:SetText(FText("ENEMIES SIGHTED")); setColor(h.rosterHead, { 0.85, 0.85, 0.85 })
        h.rosterHead:SetRenderOpacity(#list > 0 and 0.9 or 0)
        for i, r in ipairs(h.roster) do
            local d = list[i]
            if d then
                r.name:SetText(FText(d.title:upper())); setColor(r.name, d.color)
                r.traits:SetText(FText(d.traits or "")); setColor(r.traits, { 0.92, 0.92, 0.92 })
                r.name:SetRenderOpacity(1); r.traits:SetRenderOpacity(1)
                r.name:SetRenderScale({ X = 1.0, Y = 1.0 })
                if d.new then pulse = r.name end
            else
                r.name:SetRenderOpacity(0); r.traits:SetRenderOpacity(0)
            end
        end
    end)
    if pulse then                                  -- newest entry: scale bump + flicker for ~1.2 s
        local gen = (A._rgen or 0) + 1; A._rgen = gen
        local i, steps = 0, 36
        local function f()
            if A._rgen ~= gen then return end
            ExecuteInGameThread(function()
                if not hud then return end
                i = i + 1
                local ok = pcall(function()
                    local k = 1 - i / steps
                    local s = 1.0 + 0.6 * k
                    pulse:SetRenderScale({ X = s, Y = s })
                    pulse:SetRenderOpacity((i % 4 < 2 or k < 0.4) and 1 or 0.45)
                end)
                if ok and i < steps then ExecuteWithDelay(FRAME_MS, f)
                elseif ok then pcall(function() pulse:SetRenderScale({ X = 1.0, Y = 1.0 }); pulse:SetRenderOpacity(1) end) end
            end)
        end
        f()
    end
end

-- the old map's widgets die with it: forget them BEFORE the map unloads (touching them after = crash)
-- (v23.2) pause / equipment menu: the whole HUD steps aside (Collapsed) while the game is paused
A.paused = false
function A.setPaused(p)
    if p == A.paused then return end
    A.paused = p
    if hud and valid(hud.w) then safe("hud pause", function() hud.w:SetVisibility(p and 1 or 4) end) end
end

function A.forget()
    animGen = animGen + 1; A._cgen = (A._cgen or 0) + 1; A._rgen = (A._rgen or 0) + 1; A.paused = false
    if hud then pcall(function() if hud.veil and valid(hud.veil) then hud.veil:SetRenderOpacity(0) end; if hud.hint then hud.hint:SetRenderOpacity(0) end end) end
    hud = nil
end

function A.dir() return ANN_DIR end

function A.init(env)
    log, try, valid, safe = env.log, env.try, env.valid, env.safe
    ANN_DIR = modDir() .. "\\Announcer"
    REQ_FILE = ANN_DIR .. "\\request.txt"
    log("announcer: folder " .. ANN_DIR)
    pcall(function() local f = io.open(modDir() .. "\\mods_midleft.txt", "r"); if f then f:close(); A.MODS_MIDLEFT = true; log("announcer: mods_midleft.txt -> modifier panel at the middle-left") end end)
    -- (lua70) the external voice/music helper is no longer launched at load (story play must not start it);
    -- main.lua calls A.startHelper() when the Survival Protocol entry is used or a run map loads
end
A.QUIT_GUARD = true
A.startHelper = startHelper

return A
