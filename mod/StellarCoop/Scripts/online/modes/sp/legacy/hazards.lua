-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's hazards.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header and the edit marked (SBO port): H.shot logs a line in place of the HighResShot console command.
-- hazards v64 (12-02, desktop Claude, SP_FIXUP_TRIAGE G08 fix 2 and G17 fix 2) = v63 + H.warpBusy() (true while the shimmer slot is busy; main lua487's rlWarpToEve then refuses the warp) and H.WARP_SND_GAP: sfx_warp at most once per 3.0 s (was 0.5 s).
-- hazards v63 (11-13 01:05, desktop Claude, Schizo 00:43 'Volatile foes didn't seem to work'): VOLATILE FOES also blasts when an enemy goes DOWN (main lua479 env.down) - Brutes (NA_11) never register as dead (they keep their AI controller and lie at the down state), so on wave 4 only 1 of 5 enemies blew up. One blast per enemy per wave.
-- hazards v62: invalidate boss camera callbacks on map change.
-- hazards v61: stable boss camera position and EMP Pulse removed from random hazards.
-- hazards v60: visible Great Desert boss dim independent of exposure.
-- hazards v59 (2026-11-04): expire explosion components and cancel strikes from an ended hazard.
-- hazards v58 (2026-11-04): boss-safe stasis; fallback post-process volume; stronger D2 boss darkness.
-- hazards v57 (2026-11-04): frame-locked boss-relative entrance framing, lower angle and closer shot.
-- hazards v56 (10-31 15:35, desktop Claude, Schizo 15:30 'the effect when enemies teleport needs to be flashier and have an
-- accompanying sound effect to really sell that that's what's happening') = v55 + H.warpFx: three stacked shimmers at 2x size + a
-- wide ground shimmer, a shimmer where the enemy left (when main.lua passes it), a small smoke burst on a bring, and the warp sound
-- (Announcer\sfx_warp.wav, one per 0.5 s). Same freeze-safe effects as before (no lightning, no new explosion types).
-- Also SENSOR JAM (Schizo 15:31 'needs to be more intense'): two static layers redrawn every 90 ms, top 0.85-1.0, white-out bursts.
-- hazards v55 (10-31, desktop Claude, Schizo active test 14:49 'the hazard UI element blocks the boss bar a hair - move it down very slightly') = v54 + BANNER_Y 360 -> 400.
-- hazards v54 (10-31, laptop Claude, grind15 polish: a hazard's start hitched 52-75 ms in play - the banner widget and its plate image (Icons\\hzb_<slug>.png) were built / imported in the same frame as the banner slide-in and the hazard start) = v53 + the banner and the picked hazard's plate are prepared 1.2 s after the pick (2 s before the start), in their own frame; the plate goes straight onto the (hidden) banner so the widget holds it.
-- hazards v53 (10-31, laptop Claude, grind15 polish: the wave-1 arrival boom hitched 108-110 ms every map - the camera-shake class search (FindAllOf over 3 shake classes) ran inside the boom and found nothing until Eve had been hit) = v52 + the shake class that works is remembered (shake_class.txt, its object path) and found / loaded during the arena load-in prewarm, behind the loading screen; the in-wave search runs only while nothing is remembered yet (the very first session, at most twice).
-- hazards v52 (10-26 17:10, desktop Claude) = v51 + every Niagara effect the mod spawns is tracked (H.liveFx) and H.killAllFx(why) destroys the ones still alive (main.lua calls it before each map change): LEAKSCAN found 2 NiagaraComponents keeping the old arena world alive.
-- hazards v51 (10-25 17:40, desktop Claude, Schizo 17:37 'arena didn't appear to darken, fix this') = v50 + the boss mood makes the level's post-process volumes apply everywhere while it is on (bUnbound, blend weight 1, priority raised, enabled; all restored after): Matrix 11 has no camera component the script can reach (Eve's pawn and the view target: 0), so the darkening only lands on the volume, which did not cover the fight. One BOSS MOOD PPV line per volume says what it was.
-- hazards v50 (10-25 17:00, desktop Claude) = v49 + boss-mood camera fallback: when Eve's pawn has no camera component, use the view target's (Matrix 11 boss didn't darken: 0 cameras, PPV only); an empty camera list is looked up again at the next boss mood.
--[[
  hazards v49 (10-25 05:00, desktop Claude) = v48 + the prewarm camera scan reads only Eve's camera components (crash in prewarm 2, third run of a session).
  Survival Protocol wave hazards (v23; hazards file v24, 10-17 playtest fixes).
  hazards v45b (10-23 16:45, desktop Claude) = v45 + explosion burst cap 4 -> 6 per 0.5 s (centre spawn burst + every gate burst fit in one arrival).
  hazards v45 (10-23, Fable + Grok round 2) = v44c + the hazard tick holds while paused AND for 1.5 s after (H.unpausedAt; it walks the wave's bodies through env.alive) + the logged file version says v45.
  hazards v44c (10-23 14:05) = v44b + wave-start screen mask OFF; gate smoke bursts (H.gatePuff: explosion + shimmer per gate) + one spawn boom per wave (H.waveBoom), Schizo 13:47.
  hazards v47 (10-24, desktop Claude) = v46 + boss entrance camera at one fixed spot with engine look-at tracking (no push-in,
  rotation-only fallback) + fire hazards only with a real looping fire in memory (no impact-spark "fire").
  hazards v46 (10-23 17:20, desktop Claude, Difficulty 2) = v45b + the sun / sky lights (DirectionalLight / SkyLight) always join the
  boss mood and LIGHTS OUT dimming (no distance filter: the desert arena has no post-process volumes, its light is the sun).
  hazards v44b (10-23 13:55) = v44 + H.bossPuff (boss arrivals only: explosions + lightning + shimmer + spawn boom).
  hazards v44 (10-23 13:45, desktop Claude, active test 3) = v43 + arena / boss-camera colour grade off (H.ARENA_TINT, Schizo 13:12: one arena per difficulty instead; enemy tier colours stay) + boss mood ends the LIGHTS OUT darkness first (boss 1 never darkened) + BOSS PUFF for boss arrivals only (H.bossPuff: explosions + lightning + shimmer + spawn boom, Schizo 13:39) + WAVE-START WARP MASK (H.warpMask: ~2.1 s flickering full-screen static + colour fringe 5 + grain 1 on the player camera, Schizo 13:29 option 2).
  hazards v43 (10-23 10:30) = v42 without the lightning effect in the arrival bursts (only the game's spawn shimmer) - the lightning was the last effect before every recent arrival freeze.
  hazards v42 (10-23 08:30, action plan lua278 / Grok F-G) = v41 + arena tint 0.80 (was 0.50) + boss cam tint at the arena strength + TINT PPV log + puffAt returns whether it spawned + H.clearMiss().
  hazards v41 (10-23 06:40) = v40 without the gate explosion (froze laptop launch 2 at once); boss cam = arena kept.
  hazards v40 (10-23 06:30, active test 2) = v39 + small explosion back in the GATE arrival bursts (scale <= 2.5, no ring; big centre burst stays off) + boss camera without its own exposure / vignette (identical to the arena).
  hazards v39 (10-23 laptop overnight) = v38 + the wave-arrival burst never falls back to the missile/slug/grenade explosions (2 freezes ended on its first missile explosion).
  hazards v38 (10-22 laptop) = v37 + explosion-effect burst cap (scale <= 3.0, max 4 per 0.5 s) against the wave-start Niagara hang.

  Rules (user spec):
    - 2 to 5 hazards per run, on completely random waves (2..20, boss waves included), never the same hazard twice
    - a hazard lasts only for the wave it appears in (it ends when that wave is cleared, or when the next wave starts)
    - while one is running, a banner sits at the top of the screen: the universal hazard-stripe frame with the
      hazard's round icon, name and a one-line description (Icons\hazard_banner.png, Icons\hz_<slug>.png)
  Damage / stun / slow use the data rows from build v1.8 (RL_HZ_*). HPPercentRateDamage takes a share of CURRENT HP,
  so hazards wear Eve down but never kill her on their own.

  Test file Mods\RoguelikeMode\hazardtest.txt (first line):
    off                 normal random hazards
    all                 a hazard on every wave from 2, going through the list in order
    <slug>              that hazard on every wave from 2 (e.g. ring_of_fire)
  Test keys (Ctrl+): Home = start the next hazard in the list now, PageUp = stop the running hazard,
                     PageDown = random hazard now, End = hi-res screenshot (portraits)
  Everything is logged with "HAZARD".
]]
local H = {}
local log, try, valid, safe
local env = {}

-- (v27 perf) the player controller comes from main.lua's cache (FindFirstOf scans every object); the world is
-- cached while its pawn stays valid
local function getPC()
    local pc = rlGetPC and rlGetPC() or FindFirstOf("SBPlayerController")
    if valid(pc) then return pc end
end
local function getPawn()
    local pc = getPC()
    if not pc then return nil end
    local p = pc.Pawn
    if valid(p) then return p end
end
local worldPawn, worldObj = nil, nil
local function world()
    local p = getPawn()
    if not p then return nil end
    local pa = try(function() return p:GetAddress() end)
    if pa and pa == worldPawn and worldObj and valid(worldObj) then return worldObj end
    worldPawn, worldObj = pa, try(function() return p:GetWorld() end)
    return worldObj
end
local GS = function() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end
local KSL = function() return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
local function cls(p) local c = StaticFindObject(p); if not valid(c) then error("class not found: " .. p) end; return c end
-- (hazards v36, Fable second-opinion fix order 10-19) breadcrumbs before the risky engine calls (main's rlCrumb -> crumbs.txt),
-- no K2_SetActorLocation (its FHitResult out parameter was filled from an empty Lua table): TeleportTo instead
local function crumb(t) if rlCrumb then pcall(rlCrumb, "hz " .. t) end end
local function later(ms, fn) ExecuteWithDelay(ms, function() ExecuteInGameThread(function() safe("hazard timer", fn) end) end) end
local function ze(row) if rlRunZoneEvent then return rlRunZoneEvent(2, row) end end
local function dist(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end      -- cm, flat
local function eveLoc() local p = getPawn(); return p and p:K2_GetActorLocation() end
local function className(o) return try(function() return o:GetClass():GetFName():ToString() end) or "?" end

-------------------------------------------------------------------------------
-- textures (cached per map)
-------------------------------------------------------------------------------
local tex = {}
local function texture(ctx, file)
    local t = tex[file]
    if t and valid(t) then return t end
    local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    t = try(function() return krl:ImportFileAsTexture2D(ctx, H.dir .. "\\Icons\\" .. file) end)
    if t and valid(t) then tex[file] = t; return t end
    log("HAZARD texture missing: " .. file)
end

-------------------------------------------------------------------------------
-- full-screen overlays (one widget, one image per kind) under our HUD (450), over the game
-------------------------------------------------------------------------------
local ov = nil            -- { w=, canvas=, tree=, img = { kind = Image } }
local function overlayRoot()
    if ov and valid(ov.w) then return ov end
    local gi = FindFirstOf("GameInstance")
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("RL_HzOv_" .. os.time() .. math.random(100, 999)))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("RL_HzOvTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("RL_HzOvCanvas"))
    tree.RootWidget = canvas
    w:SetVisibility(4)                            -- hit-test invisible
    w:AddToViewport(400)
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    ov = { w = w, tree = tree, canvas = canvas, img = {} }
    return ov
end
local function overlay(kind, file, opacity)
    local o = overlayRoot()
    local im = o.img[kind]
    if not (im and valid(im)) then
        im = StaticConstructObject(cls("/Script/UMG.Image"), o.tree, FName("RL_HzOv_" .. kind))
        local sl = o.canvas:AddChildToCanvas(im)
        sl:SetAnchors({ Minimum = { X = 0.0, Y = 0.0 }, Maximum = { X = 1.0, Y = 1.0 } })
        sl:SetOffsets({ Left = 0.0, Top = 0.0, Right = 0.0, Bottom = 0.0 })
        o.img[kind] = im
    end
    if file then
        local t = texture(o.w, file)
        if t then im:SetBrushFromTexture(t, false) else im:SetColorAndOpacity({ R = 0, G = 0, B = 0, A = 0.6 }) end
    end
    im:SetRenderOpacity(opacity or 0)
    return im
end
local fadeTok = {}            -- (v24.1) a newer fade on the same image cancels the older one (fog came back after stop)
local function fade(im, from, to, ms, done)
    local steps = math.max(1, math.floor(ms / 50)); local i = 0
    local key = try(function() return im:GetAddress() end) or 0
    fadeTok[key] = (fadeTok[key] or 0) + 1
    local tok = fadeTok[key]
    local function step()
        i = i + 1
        if fadeTok[key] ~= tok then return end
        if not (im and valid(im)) then return end
        im:SetRenderOpacity(from + (to - from) * math.min(1, i / steps))
        if i < steps then later(50, step) elseif done then done() end
    end
    step()
end
local function flash(file, peak)            -- one soft full-screen flash (not a strobe)
    local im = overlay("flash", file or "hazard_flash.png", 0)
    fade(im, 0, peak or 0.35, 100, function() fade(im, peak or 0.35, 0, 450) end)
end
local function clearOverlays()
    if ov and valid(ov.w) then for _, im in pairs(ov.img) do if valid(im) then im:SetRenderOpacity(0) end end end
end

-------------------------------------------------------------------------------
-- darkness (the chamber's light is mostly baked: a dark vignette carries it, dynamic lights are dimmed too)
-------------------------------------------------------------------------------
local LIGHT_CLASSES = { "PointLightComponent", "SpotLightComponent", "RectLightComponent", "DirectionalLightComponent", "SkyLightComponent" }
local saved = nil
function H.dark(on, factor)
    factor = factor or 0.06
    if on and not saved then
        saved = { lights = {}, pp = {} }
        -- (v27 perf) only the lights around the arena (was every light in the level)
        for _, l in ipairs(H.nearLights and H.nearLights(LIGHT_CLASSES) or {}) do
            do
                if valid(l) then
                    local i = try(function() return l.Intensity end)
                    if i and i > 0 then
                        saved.lights[#saved.lights + 1] = { c = l, i = i }
                        safe("dim", function() l:SetIntensity(i * factor) end)
                    end
                end
            end
        end
        for _, v in ipairs(FindAllOf("PostProcessVolume") or {}) do
            if valid(v) then
                local s = try(function() return v.Settings end)
                if s then
                    saved.pp[#saved.pp + 1] = { v = v, o = try(function() return s.bOverride_AutoExposureBias end), b = try(function() return s.AutoExposureBias end) }
                    safe("exposure", function() s.bOverride_AutoExposureBias = true; s.AutoExposureBias = -2.5 end)
                end
            end
        end
        log(string.format("HAZARD darkness ON: %d lights dimmed, %d post-process volumes", #saved.lights, #saved.pp))
        fade(overlay("dark", "hazard_dark.png", 0), 0, 1, 1000)
    elseif not on and saved then
        for _, e in ipairs(saved.lights) do if valid(e.c) then safe("undim", function() e.c:SetIntensity(e.i) end) end end
        for _, e in ipairs(saved.pp) do
            if valid(e.v) then safe("exposure back", function() local s = e.v.Settings; s.bOverride_AutoExposureBias = e.o or false; s.AutoExposureBias = e.b or 0 end) end
        end
        log("HAZARD darkness OFF")
        local im = ov and ov.img.dark
        if im and valid(im) then fade(im, im:GetRenderOpacity(), 0, 600) end
        saved = nil
    end
end
function H.isDark() return saved ~= nil end

-------------------------------------------------------------------------------
-- (v25) arena colour per difficulty: matches the menu colour of that difficulty.
-- Post-process SceneColorTint on every volume + the player cameras (works on baked light too),
-- and the dynamic lights get the colour more strongly. Fades in over ~2 s, all originals restored.
-------------------------------------------------------------------------------
H.TINT_COLORS = {                     -- D1 green, D2 blue, D3 red, D4 purple, D5 gold (menu tier colours)
    { 0.10, 1.00, 0.15 }, { 0.10, 0.35, 1.00 }, { 1.00, 0.05, 0.05 }, { 0.70, 0.05, 1.00 }, { 1.00, 0.70, 0.05 },
    { 1.00, 0.38, 0.00 } }                -- 6 = OMEGA PROTOCOL: orange (user 10-13 06:40)
H.TINT_PP, H.TINT_LIGHT = 0.50, 0.60  -- strength: 0 = none, 1 = pure colour
H.TINT_PP = 0.80                      -- (v42, active test 2 C14 / Grok G: the arena tint was barely visible, only the boss cam showed it)

-- (v26b) only the lights around the arena (the level holds ~1900): within 60 m of Eve
-- (v27 perf) the arena's lights are found once per map (FindAllOf on light classes walks ~1900 lights) and reused
local nearCache = {}
local function nearLights(classes)
    local key = table.concat(classes, ",")
    local c = nearCache[key]
    if c and c.map == (worldObj and try(function() return worldObj:GetAddress() end)) and os.clock() - c.t < 600 then
        local live = {}
        for _, l in ipairs(c.list) do if valid(l) then live[#live + 1] = l end end
        return live
    end
    local p = getPawn(); local e = H.ARENA or (p and p:K2_GetActorLocation())   -- (hz115) arena centre: prewarmed before Eve gets there
    local out = {}
    for _, cn in ipairs(classes) do
        for _, l in ipairs(FindAllOf(cn) or {}) do
            if valid(l) and not l:GetFullName():find("Default__") then
                local ok = true
                -- (v46, Difficulty 2 outdoor arena) the sun / sky light sit far from the arena: never distance-filtered
                if e and cn ~= "DirectionalLightComponent" and cn ~= "SkyLightComponent" then
                    local loc = try(function() return l:K2_GetComponentLocation() end)
                    if loc then ok = ((loc.X - e.X) ^ 2 + (loc.Y - e.Y) ^ 2 + (loc.Z - e.Z) ^ 2) < 6000 * 6000 end
                end
                if ok then out[#out + 1] = l end
            end
        end
    end
    world()
    nearCache[key] = { list = out, t = os.clock(), map = worldObj and try(function() return worldObj:GetAddress() end) }
    return out
end
H.nearLights = nearLights
local tinted = nil
local function mix(c, k) return { 1 + (c[1] - 1) * k, 1 + (c[2] - 1) * k, 1 + (c[3] - 1) * k } end
local function setTint(s, c)          -- s = a PostProcessSettings struct
    s.bOverride_SceneColorTint = true
    local ok = pcall(function() s.SceneColorTint = { R = c[1], G = c[2], B = c[3], A = 1.0 } end)
    if not ok then local t = s.SceneColorTint; t.R = c[1]; t.G = c[2]; t.B = c[3]; t.A = 1.0 end
end
-- (hz115) each FindAllOf here walks every object in the game (~50-120 ms frame): the arena tint at wave 1 cost 373 ms and
-- the boss mood 454 ms (the stutter as a boss appears). Both lists are now found ONCE per map (H.prewarm, while Eve walks
-- in) and reused. Cameras: only those owned by Eve / the player camera manager / persistent camera actors are kept
-- (cutscene cameras are destroyed later and a freed one must never be touched).
local ppCache = nil
local function mapKey() world(); return worldObj and try(function() return worldObj:GetAddress() end) end
local function ppScan(part)
    local key = mapKey()
    if not ppCache or ppCache.map ~= key then ppCache = { map = key } end
    if (part == nil or part == "ppv") and not ppCache.ppv then
        local l = {}
        for _, v in ipairs(FindAllOf("PostProcessVolume") or {}) do
            if valid(v) and not v:GetFullName():find("Default__") then l[#l + 1] = v end
        end
        ppCache.ppv = l
    end
    if (part == nil or part == "cam") and not ppCache.cam then
        -- (v49, crash 10-25 04:37:26 in "prewarm 2" on the third run of a session, UE4SS +0x4e0a4a): the old scan walked EVERY
        -- CameraComponent in memory (incl. the ones of maps being unloaded) and read names / owners of each. Now only Eve's own
        -- camera components are read, straight from her pawn; nothing else is touched.
        local l = {}
        local p = getPawn()
        if p and valid(p) then
            pcall(function()
                RL_CAMCOMP_CLS = RL_CAMCOMP_CLS or StaticFindObject("/Script/Engine.CameraComponent")
                if not RL_CAMCOMP_CLS then return end
                local arr = p:K2_GetComponentsByClass(RL_CAMCOMP_CLS)
                arr:ForEach(function(_, e) local c = e:get(); if c and c:IsValid() then l[#l + 1] = c end end)
            end)
        end
        -- (v50, active test 10-25 16:55 "the screen didn't darken for the boss" on Matrix 11): v49 found 0 of Eve's cameras (the
        -- boss mood then only had the level volume, which doesn't show the exposure change). Fallback, still without a global
        -- scan: the player controller's view target (the actor the game is rendering from) and its camera components.
        if #l == 0 then
            pcall(function()
                local pc = (getPC and getPC()) or (p and valid(p) and p.Controller)
                local vt = pc and valid(pc) and pc:GetViewTarget()
                if vt and valid(vt) and RL_CAMCOMP_CLS then
                    local arr = vt:K2_GetComponentsByClass(RL_CAMCOMP_CLS)
                    arr:ForEach(function(_, e) local c = e:get(); if c and c:IsValid() then l[#l + 1] = c end end)
                end
            end)
            if #l > 0 then log("PREWARM cameras: " .. #l .. " from the view target (v50 fallback)") end
        end
        ppCache.cam = l
        log("PREWARM cameras: " .. #l .. " of Eve's own (v49: no global camera scan)")
        if #l == 0 then ppCache.cam = nil end       -- (v50) look again at the next boss mood (the view target may be set by then)
    end
end
local function ppTargets()
    ppScan()
    local out = {}
    for _, v in ipairs(ppCache.ppv or {}) do
        if valid(v) then out[#out + 1] = { o = v, s = try(function() return v.Settings end) } end
    end
    for _, c in ipairs(ppCache.cam or {}) do
        if valid(c) then out[#out + 1] = { o = c, s = try(function() return c.PostProcessSettings end), cam = true } end
    end
    return out
end
-- (v44, Schizo 10-23 13:12 "remove all green tint fx, we will be doing different arenas for each difficulty instead"):
-- the arena / boss-camera colour grade is off. Enemy tier colours (main.lua applyTier) are not touched by this.
H.ARENA_TINT = false
function H.tint(d)
    if not H.ARENA_TINT then
        if not H.tintOffLogged then H.tintOffLogged = true; log("ARENA TINT off (v44): no arena / boss-camera colour grade") end
        return
    end
    local col = H.TINT_COLORS[d or 0]
    if not col then return end
    if tinted then H.untint(true) end
    tinted = { pp = {}, lights = {}, d = d }
    if H.ppRescan then pcall(H.ppRescan) end          -- (hz116) wave 1: the arena's volumes are loaded by now
    for _, t in ipairs(ppTargets()) do
        if t.s then
            -- (v42, Grok G) which post-process volumes carry the arena tint, and could another one out-prioritise them? once each
            if not t.cam then pcall(function()
                local nm = t.o:GetFName():ToString(); H.ppvLogged = H.ppvLogged or {}
                if not H.ppvLogged[nm] then H.ppvLogged[nm] = true
                    log(string.format("TINT PPV %s prio=%s unbound=%s blend=%s enabled=%s", nm, tostring(try(function() return t.o.Priority end)),
                        tostring(try(function() return t.o.bUnbound end)), tostring(try(function() return t.o.BlendWeight end)), tostring(try(function() return t.o.bEnabled end)))) end
            end) end
            local e = { o = t.o, cam = t.cam, ov = try(function() return t.s.bOverride_SceneColorTint end) }
            local c = try(function() return t.s.SceneColorTint end)
            e.c = c and { try(function() return c.R end) or 1, try(function() return c.G end) or 1, try(function() return c.B end) or 1 } or { 1, 1, 1 }
            if t.cam then e.w = try(function() return t.o.PostProcessBlendWeight end) end
            tinted.pp[#tinted.pp + 1] = e
        end
    end
    for _, l in ipairs(nearLights({ "PointLightComponent", "SpotLightComponent", "RectLightComponent", "DirectionalLightComponent" })) do
        local lc = try(function() return l.LightColor end)
        if lc then tinted.lights[#tinted.lights + 1] = { c = l, col = { (try(function() return lc.R end) or 255) / 255, (try(function() return lc.G end) or 255) / 255, (try(function() return lc.B end) or 255) / 255 } } end
    end
    local gen = {}; tinted.gen = gen
    local steps = 20
    local function step(i)
        if not tinted or tinted.gen ~= gen then return end
        local k = i / steps
        local pc, lcol = mix(col, H.TINT_PP * k), mix(col, H.TINT_LIGHT * k)
        for _, e in ipairs(tinted.pp) do
            if valid(e.o) then safe("tint pp", function()
                local s = e.cam and e.o.PostProcessSettings or e.o.Settings
                setTint(s, { e.c[1] * pc[1], e.c[2] * pc[2], e.c[3] * pc[3] })
                if e.cam and (e.w or 0) < 1 then e.o.PostProcessBlendWeight = 1.0 end
            end) end
        end
        for _, e in ipairs(tinted.lights) do
            if valid(e.c) then safe("tint light", function()
                e.c:SetLightColor({ R = e.col[1] * lcol[1], G = e.col[2] * lcol[2], B = e.col[3] * lcol[3], A = 1.0 }, true) end) end
        end
        if i < steps then later(100, function() step(i + 1) end) end
    end
    step(1)
    log(string.format("ARENA TINT D%d: %d post-process targets, %d lights", d, #tinted.pp, #tinted.lights))
end
-- (v25) boss fights: the arena gets darker (post-process exposure down ~0.9 stop, dynamic lights to 65%), eased in/out
H.BOSS_EXPOSURE, H.BOSS_LIGHTS = -1.3, 0.5       -- (v35, user 10-19 12:41 "the darkened arena is a little too dark"): was -1.8 / 0.35 (v19), -0.9 / 0.65 before
H.BOSS_VIGNETTE = 0.8        -- (v35) was 0.9
H.BOSS_CAM_LIFT = 0.4        -- (v35) the boss camera sits this much brighter than the darkened arena
local mood = nil
function H.bossMood(on)
    crumb("boss mood " .. tostring(on))
    -- (v44, active test 3 13:11 "arena didn't darken for boss entry at all"): the LIGHTS OUT hazard was still on when the boss
    -- mood started; the mood steps skip while it owns the lights, then its end ("wave cleared", same tick) put them back to full.
    -- The boss mood now ends the hazard darkness first and darkens from the real light levels.
    if on and not mood and saved then log("BOSS MOOD: ending the LIGHTS OUT darkness first"); H.dark(false) end
    if on and not mood then
        mood = { pp = {}, lights = {}, gen = {} }
        local d2 = rlArena and rlArena.key == "e05"
        if d2 then safe("boss screen dim", function()
            local im = overlay("bossDim", nil, 0)
            im:SetColorAndOpacity({ R = 0, G = 0, B = 0, A = 1 })
            mood.screenDim = im
            fade(im, 0, 0.25, 400)
        end) end
        mood.exposure, mood.lightFactor = d2 and -1.8 or H.BOSS_EXPOSURE, d2 and 0.45 or H.BOSS_LIGHTS
        local targets = ppTargets()
        if #targets == 0 then
            local volume = H.makeBossVolume()
            if volume then mood.owned = volume; targets = { { o = volume, s = volume.Settings, cam = false } } end
        end
        for _, t in ipairs(targets) do
            if t.s and not t.cam then        -- (v51) a level volume: make it apply everywhere while the mood is on
                local v = t.o
                local e = { ub = try(function() return v.bUnbound end), bw = try(function() return v.BlendWeight end),
                            pr = try(function() return v.Priority end), en = try(function() return v.bEnabled end) }
                log(string.format("BOSS MOOD PPV %s: unbound=%s blend=%s prio=%s enabled=%s -> unbound, blend 1, prio %.0f", tostring(try(function() return v:GetFName():ToString() end)),
                    tostring(e.ub), tostring(e.bw), tostring(e.pr), tostring(e.en), math.max(tonumber(e.pr) or 0, 0) + 1000))
                safe("boss mood ppv", function()
                    v.bUnbound = true; v.BlendWeight = 1.0; v.bEnabled = true
                    v.Priority = math.max(tonumber(e.pr) or 0, 0) + 1000
                end)
                H.moodPPV = H.moodPPV or {}; H.moodPPV[#H.moodPPV + 1] = { o = v, e = e }
            end
            if t.s then mood.pp[#mood.pp + 1] = { o = t.o, cam = t.cam,
                ov = try(function() return t.s.bOverride_AutoExposureBias end), b = try(function() return t.s.AutoExposureBias end) or 0,
                vo = try(function() return t.s.bOverride_VignetteIntensity end), v = try(function() return t.s.VignetteIntensity end) or 0.4,
                sdo = try(function() return t.s.bOverride_AutoExposureSpeedDown end), sd = try(function() return t.s.AutoExposureSpeedDown end),
                w = t.cam and try(function() return t.o.PostProcessBlendWeight end) or nil } end
        end
        for _, l in ipairs(nearLights(LIGHT_CLASSES)) do
            local i = try(function() return l.Intensity end)
            if i and i > 0 then mood.lights[#mood.lights + 1] = { c = l, i = i } end
        end
        local gen = mood.gen
        local steps = 5                -- (v19) ~0.4 s: "should happen immediately"
        local function step(k)
            if not mood or mood.gen ~= gen or saved then return end      -- (lights-out hazard owns the lights meanwhile)
            local f = k / steps
            for _, e in ipairs(mood.pp) do
                if valid(e.o) then safe("boss mood pp", function()
                    local s = e.cam and e.o.PostProcessSettings or e.o.Settings
                    s.bOverride_AutoExposureBias = true; s.AutoExposureBias = e.b + mood.exposure * f
                    s.bOverride_VignetteIntensity = true; s.VignetteIntensity = e.v + (H.BOSS_VIGNETTE - e.v) * f
                    -- (v29, playtest 03:11 "fading to dark takes too long"): the eye adaptation was the slow part
                    s.bOverride_AutoExposureSpeedDown = true; s.AutoExposureSpeedDown = 8.0
                    if e.cam and (e.w or 0) < 1 then e.o.PostProcessBlendWeight = 1.0 end
                end) end
            end
            for _, e in ipairs(mood.lights) do
                if valid(e.c) then safe("boss mood light", function() e.c:SetIntensity(e.i * (1 + (mood.lightFactor - 1) * f)) end) end
            end
            if k < steps then later(80, function() step(k + 1) end) end
        end
        step(1)
        log(string.format("BOSS MOOD on: %d post-process targets, %d lights", #mood.pp, #mood.lights))
    elseif not on and mood then
        local m = mood; mood = nil
        if m.screenDim and valid(m.screenDim) then
            safe("boss screen dim off", function()
                fade(m.screenDim, m.screenDim:GetRenderOpacity(), 0, 400)
            end)
        end
        for _, e in ipairs(m.pp) do
            if valid(e.o) then safe("boss mood pp off", function()
                local s = e.cam and e.o.PostProcessSettings or e.o.Settings
                s.AutoExposureBias = e.b; s.bOverride_AutoExposureBias = e.ov or false
                s.VignetteIntensity = e.v or 0.4; s.bOverride_VignetteIntensity = e.vo or false
                if e.sd then s.AutoExposureSpeedDown = e.sd end; s.bOverride_AutoExposureSpeedDown = e.sdo or false
                if e.cam and e.w then e.o.PostProcessBlendWeight = e.w end
            end) end
        end
        if not saved then
            for _, e in ipairs(m.lights) do if valid(e.c) then safe("boss mood light off", function() e.c:SetIntensity(e.i) end) end end
        end
        for _, p in ipairs(H.moodPPV or {}) do            -- (v51) the volumes back to how the level had them
            if valid(p.o) then safe("boss mood ppv off", function()
                if p.e.ub ~= nil then p.o.bUnbound = p.e.ub end
                if p.e.bw ~= nil then p.o.BlendWeight = p.e.bw end
                if p.e.pr ~= nil then p.o.Priority = p.e.pr end
                if p.e.en ~= nil then p.o.bEnabled = p.e.en end
            end) end
        end
        H.moodPPV = nil
        if m.owned and valid(m.owned) then pcall(function() m.owned:K2_DestroyActor() end) end
        log("BOSS MOOD off")
    end
end
function H.untint(quiet)
    if not tinted then return end
    local t = tinted; tinted = nil
    for _, e in ipairs(t.pp) do
        if valid(e.o) then safe("untint pp", function()
            local s = e.cam and e.o.PostProcessSettings or e.o.Settings
            setTint(s, e.c); s.bOverride_SceneColorTint = e.ov or false
            if e.cam and e.w then e.o.PostProcessBlendWeight = e.w end
        end) end
    end
    for _, e in ipairs(t.lights) do
        if valid(e.c) then safe("untint light", function() e.c:SetLightColor({ R = e.col[1], G = e.col[2], B = e.col[3], A = 1.0 }, true) end) end
    end
    if not quiet then log("ARENA TINT off") end
end

-------------------------------------------------------------------------------
-- spawning helpers
-------------------------------------------------------------------------------
-- (v4, 10-17) assets the arena itself loads (barrels, their explosion, the train-room spawn effect, the barrel camera
-- shake) are only LOOKED UP, never force-loaded: a forced load of the barrel explosion while the arena was still
-- streaming it in crashed the game's async loader twice (prewarm 5; dump SB-Win64-Shipping.exe+0x29b6a27).
local fxGen = 0          -- (v27) bumped when the map goes: never touch an old map's effect
local RESIDENT_ONLY = {}
local residentLogged = {}
-- (v6, playtest 10-17) a lookup of an object that is NOT loaded costs ~35 ms (Ion Storm: 3 misses per strike = 100 ms
-- hitches every 2.5 s, wave 11 fell to 84 fps). Misses are remembered for 8 s; H.ensureFx() clears them once it loads.
local missAt = {}
local function findObj(path)
    local m = missAt[path]
    -- (v12/v14 perf) a miss is remembered (30 s; 120 s for arena assets that are never force-loaded): the spawn puff
    -- still cost ~110 ms at 20 wave starts in the 15:36 session
    if m and os.clock() - m < (RESIDENT_ONLY[path] and 120 or 30) then return nil end
    local c = StaticFindObject(path)
    if valid(c) then missAt[path] = nil; return c end
    missAt[path] = os.clock()
    return nil
end
function H.clearMiss() for k in pairs(missAt) do missAt[k] = nil end end   -- (v42, Grok F) called at wave 1: stale misses from the lobby
local function loadAny(path)           -- "/Game/A/B/Name.Name[_C]"
    local c = findObj(path)
    if valid(c) then return c end
    if RESIDENT_ONLY[path] or not H.PRELOAD then      -- (v11) nothing is force-loaded during a run any more
        if not residentLogged[path] then residentLogged[path] = true; log("HAZARD asset not resident (not force-loaded): " .. path) end
        return nil
    end
    local pkg = path:match("^(.-)%.")
    local asset = path:gsub("_C$", "")
    for _, p in ipairs({ path, asset, pkg }) do
        pcall(function() return LoadAsset(p) end)
        c = StaticFindObject(path)
        if valid(c) then return c end
    end
    return nil
end
local function spawnActor(c, loc, yaw)
    local gs, w = GS(), world()
    if not (gs and w) then return nil end
    local q = { X = 0.0, Y = 0.0, Z = math.sin(math.rad(yaw or 0) / 2), W = math.cos(math.rad(yaw or 0) / 2) }
    local xf = { Rotation = q, Translation = loc, Scale3D = { X = 1.0, Y = 1.0, Z = 1.0 } }
    local a = nil
    local ok, err = pcall(function()
        a = gs:BeginDeferredActorSpawnFromClass(w, c, xf, 1, nil)
        if a and valid(a) then gs:FinishSpawningActor(a, xf) end
    end)
    if not ok then log("HAZARD spawn failed: " .. tostring(err)) end
    return a
end
local function ring(center, radiusCm, n, phase)
    local pts = {}
    for i = 1, n do
        local a = (phase or 0) + (i - 1) * 2 * math.pi / n
        pts[i] = { X = center.X + math.cos(a) * radiusCm, Y = center.Y + math.sin(a) * radiusCm, Z = center.Z }
    end
    return pts
end
local function randomPoint(center, rMin, rMax)
    local a, r = math.random() * 6.283, rMin + math.random() * (rMax - rMin)
    return { X = center.X + math.cos(a) * r, Y = center.Y + math.sin(a) * r, Z = center.Z }
end
local function arenaCenter()
    local c = env.arena
    local e = eveLoc()
    if c and e then return { X = c.X, Y = c.Y, Z = e.Z } end
    return e
end
-- (v38, laptop overnight 10-22: 2 of 13 launches froze at a wave start, both right inside the arrival burst - "spread big
-- puff" followed by up to 7 NS_A_Missile_Explosion_01 spawns within 0.25 s at scale ~8.6; the 0.1.2 notes list it as
-- "possible Niagara hang at a wave start"). Explosion-type effects are capped: scale at most 3.0, and at most 4 of them
-- in any 0.5 s window (the rest of the burst is skipped and counted).
local BOOM_CAP_SCALE, BOOM_CAP_N, BOOM_CAP_WIN = 3.0, 6, 0.5   -- (v45b) 4 -> 6: centre + up to 4 gates + 1 spare in one arrival (main PC never froze on these; laptop: benchflags noarrivalfx)
local boomTimes, boomSkipped = {}, 0
local function isBoom(path)
    local p = tostring(path)
    return p:find("Missile_Explosion", 1, true) or p:find("ExplosiveSlug_Exp", 1, true) or p:find("FlashGrenade_Explosion", 1, true)
        or p:find("BarrelExplosion", 1, true)
end
local function niagara(path, loc, scale)
    -- (v31, second-load crash hunt) debugflag nofx: no Niagara effect is spawned by the mod at all
    if RL_FLAGS and RL_FLAGS.nofx then return nil end
    local s = scale or 1.0
    if isBoom(path) then
        local now = os.clock()
        local keep = {}
        for _, t in ipairs(boomTimes) do if now - t < BOOM_CAP_WIN then keep[#keep + 1] = t end end
        boomTimes = keep
        if #boomTimes >= BOOM_CAP_N then
            boomSkipped = boomSkipped + 1
            crumb("niagara skipped (burst cap) #" .. boomSkipped)
            if boomSkipped <= 3 or boomSkipped % 50 == 0 then log("HAZARD explosion burst capped: " .. boomSkipped .. " skipped so far") end
            return nil
        end
        boomTimes[#boomTimes + 1] = now
        if s > BOOM_CAP_SCALE then s = BOOM_CAP_SCALE end
    end
    local fx = loadAny(path)
    if not valid(fx) then return nil end            -- (v11) loadAny already logged it once
    local nfl = StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary")
    crumb("niagara " .. tostring(path):match("[^/%.]+$"))
    local ok, comp = pcall(function()
        return nfl:SpawnSystemAtLocation(world(), fx, loc, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }, { X = s, Y = s, Z = s }, true, true, 0, true)
    end)
    if ok and comp then
        -- (v52) every effect the mod spawns is remembered, so it can be destroyed before the map changes (H.killAllFx)
        H.liveFx = H.liveFx or {}
        H.liveFx[#H.liveFx + 1] = comp
        if #H.liveFx > 400 then          -- keep the list short: drop entries that already finished
            local keep = {}
            for _, c2 in ipairs(H.liveFx) do if valid(c2) then keep[#keep + 1] = c2 end end
            H.liveFx = keep
        end
        return comp
    end
    log("HAZARD niagara failed: " .. tostring(comp))
end
-- (v23.1) effects spawned with auto-destroy may already be gone (DestroyComponent then errors on a null object):
-- switch off quietly, whichever call works
local function killComp(c)
    if not (c and valid(c)) then return end
    if pcall(function() c:Deactivate() end) then pcall(function() c:SetVisibility(false, true) end) end
    pcall(function() c:K2_DestroyComponent(c) end)
end

-- (v52, Schizo 10-26 16:13 "let's fix it" - the second-run crash) LEAKSCAN after a Matrix 11 run: the leaked arena world held only its
-- own skeleton plus 2 NiagaraComponents, and nothing outside pointed into it. Effects spawned at a location (outer = the world, auto-
-- destroy only when they FINISH) that never finish (looping shimmers / fires) outlive the map and keep the world alive. Before every
-- map change main.lua calls this: each effect the mod spawned that still exists is deactivated and destroyed.
function H.killAllFx(why)
    local n, total = 0, 0
    for _, c in ipairs(H.liveFx or {}) do
        total = total + 1
        if c and valid(c) then n = n + 1; killComp(c) end
    end
    H.liveFx = {}
    log(string.format("FX CLEANUP (%s): %d of %d mod effects still alive -> destroyed", tostring(why), n, total))
    return n
end

-- barrels
H.BARREL = "/Game/Art/FX/Destructible/BP/PropType/Barrel/BP_Barrel_01.BP_Barrel_01_C"
RESIDENT_ONLY[H.BARREL] = true
H.spawned = {}
function H.barrels(n, center, rMin, rMax)
    local c = loadAny(H.BARREL)
    if not c then if not H.barrelMissLogged then H.barrelMissLogged = true; log("HAZARD barrel class not found (yet)") end; return 0 end
    center = center or eveLoc(); if not center then return 0 end
    local made = 0
    for i = 1, n do
        local pt = randomPoint(center, rMin or 300, rMax or 1300); pt.Z = pt.Z + 150
        local a = spawnActor(c, pt, math.random(0, 359))
        if a and valid(a) then made = made + 1; H.spawned[#H.spawned + 1] = a end
    end
    log(string.format("HAZARD barrels: %d of %d", made, n))
    return made
end
local function clearBarrels()
    for _, a in ipairs(H.spawned) do if valid(a) then safe("barrel off", function() a:K2_DestroyActor() end) end end
    H.spawned = {}
end

-- fire patches (the Juggernaut's fire-area effect); damage is the script's: Eve inside FIRE_R gets hurt
H.FIRE_FX = "/Game/Art/FX/Enviroment/Interactive/FlameObj/NS_C_Juggernaut_PhaseState_FireArea_01.NS_C_Juggernaut_PhaseState_FireArea_01"
H.FIRE_R = 260
RESIDENT_ONLY[H.FIRE_FX] = true      -- (v11) never force-loaded either (it was loaded mid-run before: same crash risk)
H.fires = {}
-- (v15, playtest 16:42 "Volatile Foes didn't work"): the v13 listing showed which fire / explosion / lightning effects
-- are ALWAYS in memory during a run (Eve's own skill + gun effects, the common hit effects). Each look now takes the
-- first effect of its list that is loaded - nothing is ever force-loaded.
H.FIRE_LIST = { H.FIRE_FX,
    "/Game/Art/FX/Enviroment/OrbitElev/TurretArea/NS_A_Fire_1.NS_A_Fire_1",
    "/Game/Art/FX/Enviroment/Interactive/Item/ImpactExo/NS_A_ImpactExo_Fire.NS_A_ImpactExo_Fire" }
H.BOOM_LIST = {          -- (the barrel explosion H.BOOM_FX, defined below, is tried first in explode())
    "/Game/Art/FX/Char/Common/Hit/NS_A_Missile_Explosion_01.NS_A_Missile_Explosion_01",
    "/Game/Art/FX/Char/Common/Hit/NS_A_Missile_Explosion_02.NS_A_Missile_Explosion_02",
    "/Game/Art/FX/Char/PC/Skill/Gun/NS_B_ExplosiveSlug_Exp.NS_B_ExplosiveSlug_Exp",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/FlashGrenade/NS_D_FlashGrenade_Explosion.NS_D_FlashGrenade_Explosion" }
H.BOLT_LIST = {
    "/Game/Art/FX/Char/Monster/Tachy/NS_A_BlinkLightningGround.NS_A_BlinkLightningGround",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Lightning/NE_A_LightingGround.NE_A_LightingGround",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Lightning/NS_A_LightningForce_radial.NS_A_LightningForce_radial" }
for _, l in ipairs({ H.FIRE_LIST, H.BOOM_LIST, H.BOLT_LIST }) do for _, p in ipairs(l) do RESIDENT_ONLY[p] = true end end
local picked = {}
local function pickFx(list, name)
    for _, p in ipairs(list) do
        if valid(findObj(p)) then
            if picked[name] ~= p then picked[name] = p; log("HAZARD " .. name .. " effect: " .. p:match("[^/]+$")) end
            return p
        end
    end
    return nil
end
H.fxPick = pickFx
-- a patch whose effect is a short burst (not a looping fire) is re-lit every 1.5 s by refreshFire()
local function firePatch(pt)
    local p = H.realFire() or pickFx(H.FIRE_LIST, "fire")      -- (v47) a looping fire first
    local comp = p and niagara(p, pt, 1.6) or niagara(H.BLINK_FX, { X = pt.X, Y = pt.Y, Z = pt.Z + 10 }, 1.5)
    if comp then H.fires[#H.fires + 1] = { comp = comp, at = pt, path = p, lit = os.clock() } end
    return comp
end
local FIRE_LOOPS = { [H.FIRE_FX] = true, ["/Game/Art/FX/Enviroment/OrbitElev/TurretArea/NS_A_Fire_1.NS_A_Fire_1"] = true }
function H.refreshFire()
    local now = os.clock()
    for _, f in ipairs(H.fires) do
        if f.path and not FIRE_LOOPS[f.path] and now - f.lit > 1.5 then
            killComp(f.comp); f.comp = niagara(f.path, f.at, 1.6); f.lit = now
        end
    end
end
local function clearFire() for _, f in ipairs(H.fires) do killComp(f.comp) end; H.fires = {} end
-- (v47, Schizo 10-24 07:08 "burning floor spawns electrical sparks"): the only fire in memory in the desert arena was the
-- incendiary IMPACT burst (NS_A_ImpactExo_Fire), which reads as sparks. Fire hazards now need a real looping fire in memory;
-- otherwise another hazard is rolled. (Loading one behind the loading screen was considered: loading assets while the map
-- streams crashed the async loader in v4 / v11, so nothing is force-loaded.)
function H.realFire()
    for p in pairs(FIRE_LOOPS) do if valid(findObj(p)) then return p end end
    return nil
end
local function inFire()
    local e = eveLoc(); if not e then return false end
    for _, f in ipairs(H.fires) do if dist(e, f.at) < H.FIRE_R then return true end end
    return false
end

-- explosions: the barrel's own explosion effect + a camera kick; Eve inside BOOM_R takes a hit
H.BOOM_FX = "/Game/Art/FX/Destructible/BP/PropType/Barrel/NS_A_BarrelExplosion.NS_A_BarrelExplosion"
RESIDENT_ONLY[H.BOOM_FX] = true
H.BOOM_R = 380
local SHAKES = {
    "/Game/Art/FX/Destructible/BP/PropType/Barrel/CS_Env_BarrelExp_01.CS_Env_BarrelExp_01_C",
    "/Game/Art/FX/CameraShake/CS_Env_BarrelExp_01.CS_Env_BarrelExp_01_C",
}
for _, p in ipairs(SHAKES) do RESIDENT_ONLY[p] = true end
local shakeCls = nil
local shakeScanAt = -100
-- (v27, user 20:29 "the screen shake at wave start still doesn't work"): no shake class is in memory early in a run and
-- the control-rotation nudge is smoothed away by the game camera. Shake the camera COMPONENT itself: quick decaying
-- offsets of its relative location / roll, put back exactly afterwards. Runs on every shake, with or without a class.
local camCls, camComp, camPawn = nil, nil, nil
local function camJolt(scale)
    -- (v33, 0.1.1) OFF by default: three wave-start freezes / crashes on 10-18 happened while it was running; debugflag
    -- "jolt" turns it back on. The wave-start shake uses the game's own camera shake when that is loaded.
    if not (RL_FLAGS and RL_FLAGS.jolt) then return false end
    local p = getPawn(); if not p then return false end
    local pa = try(function() return p:GetAddress() end)
    if not (camComp and valid(camComp) and camPawn == pa) then
        camCls = camCls or StaticFindObject("/Script/Engine.CameraComponent")
        camComp = valid(camCls) and try(function() local c = p:GetComponentByClass(camCls); if valid(c) then return c end end) or nil
        camPawn = pa
        if not H.camLogged then H.camLogged = true; log("HAZARD camera jolt: " .. (camComp and ("camera component " .. camComp:GetFName():ToString()) or "no camera component on Eve")) end
    end
    local cam = camComp; if not cam then return false end
    if H.joltBusy then return true end
    local b = try(function() local r = cam.RelativeLocation; return { X = r.X, Y = r.Y, Z = r.Z } end)
    local br = try(function() local r = cam.RelativeRotation; return { Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll } end)
    if not (b and br) then return false end
    H.joltBusy = true
    local amp, n, i = 9.0 * (scale or 1.0), 12, 0          -- cm / degrees at the start, decaying to 0 over ~0.45 s
    local function step()
        i = i + 1
        local d = amp * (1 - (i - 1) / n)
        local done = i > n or not valid(cam)
        pcall(function()
            if done then
                cam:K2_SetRelativeLocation(b, false, {}, true); cam:K2_SetRelativeRotation(br, false, {}, true)
            else
                cam:K2_SetRelativeLocation({ X = b.X, Y = b.Y + (math.random() * 2 - 1) * d, Z = b.Z + (math.random() * 2 - 1) * d }, false, {}, true)
                cam:K2_SetRelativeRotation({ Pitch = br.Pitch + (math.random() * 2 - 1) * d * 0.15, Yaw = br.Yaw, Roll = br.Roll + (math.random() * 2 - 1) * d * 0.25 }, false, {}, true)
            end
        end)
        if done then H.joltBusy = false else later(38, step) end
    end
    step()
    return true
end
H.camJolt = camJolt
-- (v53) remember / find the camera-shake class outside of gameplay
function H.shakeRemember(cls)
    local full = try(function() return cls:GetFullName() end) or ""
    local path = full:match("^%S+%s+(.+)$") or full
    if path == "" or path == H.shakePath then return end
    H.shakePath = path
    pcall(function() local f = io.open(H.dir .. "\\shake_class.txt", "w"); if f then f:write(path, "\n"); f:close() end end)
    log("HAZARD camera shake remembered: " .. path)
end
function H.shakeFind()
    if shakeCls and valid(shakeCls) then return end
    if not H.shakePath then
        pcall(function() local f = io.open(H.dir .. "\\shake_class.txt", "r"); if f then local l = f:read("*l"); f:close(); if l and l:match("^/Game/") then H.shakePath = l end end end)
    end
    if not H.shakePath then return end
    local c = findObj(H.shakePath)
    if not valid(c) then
        local pkg = H.shakePath:match("^(.-)%.")
        for _, p in ipairs({ H.shakePath, H.shakePath:gsub("_C$", ""), pkg }) do
            pcall(function() return LoadAsset(p) end)
            c = findObj(H.shakePath)
            if valid(c) then break end
        end
    end
    if valid(c) then shakeCls = c; log("HAZARD camera shake ready before the run: " .. H.shakePath)
    else log("HAZARD camera shake: remembered class not loadable: " .. H.shakePath) end
end
local function shake(scale)
    pcall(camJolt, scale)
    if not (shakeCls and valid(shakeCls)) then        -- (v4) looked up again until the arena has it loaded
        shakeCls = false
        for _, p in ipairs(SHAKES) do local c = loadAny(p); if valid(c) then shakeCls = c; log("HAZARD camera shake: " .. p); break end end
        -- (v25, playtest 19:43 "still no screen shake at the wave start explosion"): the barrel shake is never in memory
        -- and the hand jolt is smoothed away by the game camera. Use ANY camera-shake class the game already has
        -- loaded (Eve's own hit / skill shakes): their default objects are found once per minute at most.
        -- (v53) a remembered class is only looked up (cheap); the full search runs in the prewarm (H.shakeFind) or, with
        -- nothing remembered yet, at most twice per session here
        if not shakeCls and H.shakePath then local c = findObj(H.shakePath); if valid(c) then shakeCls = c end end
        if not shakeCls and not H.shakePath and os.clock() - shakeScanAt > 60 and (H.shakeScans or 0) < 2 then
            shakeScanAt = os.clock(); H.shakeScans = (H.shakeScans or 0) + 1
            local names, best, bestScore = {}, nil, -1
            for _, cn in ipairs({ "MatineeCameraShake", "CameraShakeBase", "LegacyCameraShake" }) do
                for _, o in ipairs(FindAllOf(cn) or {}) do
                    local cls = try(function() return o:GetClass() end)
                    local n = cls and valid(cls) and (try(function() return cls:GetFName():ToString() end) or "") or ""
                    if n ~= "" and not names[n] then
                        names[n] = cls
                        local l = n:lower(); local sc = 0
                        if l:find("explo") or l:find("boom") or l:find("blast") then sc = 3 elseif l:find("hit") or l:find("impact") or l:find("land") then sc = 2 elseif l:find("shake") or l:find("cs_") then sc = 1 end
                        if sc > bestScore then best, bestScore = cls, sc end
                    end
                end
            end
            local list = {}; for n in pairs(names) do list[#list + 1] = n end
            log("HAZARD camera shake classes in memory: " .. (#list > 0 and table.concat(list, ", "):sub(1, 600) or "none"))
            if best then shakeCls = best; log("HAZARD camera shake: using " .. (try(function() return best:GetFName():ToString() end) or "?")); pcall(H.shakeRemember, best) end
        end
    end
    local pc = getPC()
    -- (v21, playtest 17:51 "make it with a screen shake"): the barrel camera shake is never loaded, so the camera is
    -- jolted by hand: a few quick pitch/yaw nudges of the player's view that cancel out (net zero), decaying over ~0.4 s
    if pc and not shakeCls then
        local amp = 4.0 * (scale or 1.0)            -- (v25) was 1.6: too small to see through the camera smoothing
        local offs, n = {}, 10
        for i = 1, n do
            local d = amp * (1 - (i - 1) / n)
            offs[i] = { P = (math.random() * 2 - 1) * d, Y = (math.random() * 2 - 1) * d }
        end
        local accP, accY, i = 0, 0, 0
        local function step()
            i = i + 1
            local o = offs[i]
            local dp, dy
            if o then dp, dy = o.P - accP, o.Y - accY; accP, accY = o.P, o.Y else dp, dy = -accP, -accY end
            pcall(function()
                local r = pc:GetControlRotation()
                pc:SetControlRotation({ Pitch = r.Pitch + dp, Yaw = r.Yaw + dy, Roll = r.Roll })
            end)
            if o then later(35, step) end
        end
        step()
        return
    end
    if not (shakeCls and pc) then return end
    -- (v26) v25's three player-controller calls all failed in SB: try the world shake (GameplayStatics) first, and
    -- if nothing works fall back to the hand jolt instead of no shake at all
    local k = (scale or 1.0) * 2.0
    local errs = {}
    local function try1(name, f) local ok, e = pcall(f); if not ok then errs[#errs + 1] = name .. ": " .. tostring(e):sub(1, 80) end; return ok end
    local e = eveLoc and eveLoc()
    local ok = e and try1("PlayWorldCameraShake", function() GS():PlayWorldCameraShake(pc, shakeCls, e, 0.0, 6000.0 * k, 1.0, false) end)
    ok = ok or try1("ClientStartCameraShake", function() pc:ClientStartCameraShake(shakeCls, k, 0, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }) end)
    ok = ok or try1("PCM:StartCameraShake", function() pc.PlayerCameraManager:StartCameraShake(shakeCls, k, 0, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }) end)
    shakeLogged = (shakeLogged or 0) + 1
    if shakeLogged <= 3 then log(string.format("HAZARD camera shake played x%.1f: %s", k, ok and "ok" or ("FAILED - " .. table.concat(errs, " | ")))) end
    if not ok then
        H.shakeBroken = (H.shakeBroken or 0) + 1
        if H.shakeBroken >= 3 then shakeCls = false; H.shakeScans = 99 end     -- stop trying the class: hand jolt from now on
        local keep = shakeCls; shakeCls = nil; shake(scale); shakeCls = keep
    end
end
local function explode(loc, hurtRow)
    -- (v15) the first loaded explosion of H.BOOM_LIST (the missile / explosive-slug blasts are always in memory)
    local bp = (valid(findObj(H.BOOM_FX)) and H.BOOM_FX) or pickFx(H.BOOM_LIST, "explosion")
    if bp then
        local blast=niagara(bp, loc, bp == H.BOOM_FX and 1.0 or 1.8)
        H.blastFx=H.blastFx or {};H.blastFx[#H.blastFx+1]=blast
        local map=fxGen
        later(1800, function() if map == fxGen then killComp(blast) end end)
    else
        local f = niagara(H.FIRE_FX, loc, 1.5); if f then local g = fxGen; later(900, function() if g == fxGen then killComp(f) end end) end
        local b = valid(findObj(H.BLINK_FX)) and niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 40 }, 2.2)
        if b then local g = fxGen; later(1200, function() if g == fxGen then killComp(b) end end) end
    end
    if env.sfx then env.sfx("sfx_spawn") end
    shake(0.8)
    local e = eveLoc()
    local hit = e and dist(e, loc) < H.BOOM_R
    if hit then ze(hurtRow or "RL_HZ_E_Hurt10") end
    return hit
end
-- a telegraphed strike: a fire marker where it will land, the blast a moment later
local function strike(loc, delayMs)
    local owner=H.active
    local mp = pickFx(H.BOLT_LIST, "strike marker") or pickFx(H.FIRE_LIST, "fire")
    local marker = (mp and niagara(mp, loc, 1.2)) or niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 10 }, 1.0)
    later(delayMs or 1600, function()
        killComp(marker)
        if H.active == owner then explode(loc) end
    end)
end
-- (v6, playtest 10-17) explosions, camera shake, barrels and the fire patch are loaded ONCE the arena has settled
-- (wave 1 running for 15 s, or any later wave) - never while the map is streaming in, which crashed the async loader
-- (v4). One asset per 400 ms. Before this, a fresh session had no explosion at all: Ion Storm "did nothing".
-- (v7, playtest 15:08 "Powder Kegs didn't do anything": the barrel was 5th in line and the hazard started first)
-- barrel + explosion first; each asset is tried ONCE per map (the camera shake never loads: retrying it every 30 s
-- cost two 105 ms hitches per wave)
H.FX_PRELOAD = { H.BOOM_FX, H.BARREL, H.FIRE_FX, SHAKES[1], SHAKES[2] }
local fxLoadGen, fxLoadAt = -1, -100
local fxTried, fxTriedGen = {}, -1
H.PRELOAD = false   -- (v11) OFF: playtest crash 15:14:49 (SB-Win64-Shipping.exe+0x29b6a27, the async loader) right after
                    -- this preload ran on wave 11 (after the sub-boss). Same crash as prewarm 5 (v4). No asset is ever
                    -- force-loaded during a run again: hazards use what the arena already has loaded.
function H.ensureFx(why)
    if not H.PRELOAD then return end
    if fxLoadGen == fxGen and os.clock() - fxLoadAt < 30 then return end
    fxLoadGen, fxLoadAt = fxGen, os.clock()
    if fxTriedGen ~= fxGen then fxTried, fxTriedGen = {}, fxGen end
    local todo = {}
    for _, p in ipairs(H.FX_PRELOAD) do
        if not fxTried[p] and not valid(StaticFindObject(p)) then todo[#todo + 1] = p end
    end
    if #todo == 0 then return end
    local g, i = fxGen, 0
    local function nxt()
        i = i + 1
        local p = todo[i]
        if not p or g ~= fxGen or (env.inRun and not env.inRun()) then return end
        local pkg = p:match("^(.-)%.")
        for _, q in ipairs({ (p:gsub("_C$", "")), pkg }) do
            pcall(function() LoadAsset(q) end)
            if valid(StaticFindObject(p)) then break end
        end
        missAt[p] = nil
        local got = valid(StaticFindObject(p))
        if not got then fxTried[p] = true end      -- (v8) only a FAILED load is not retried this map; the game can unload
                                                   -- a loaded one again (wave 4 reloaded the barrel + fire), so those are
        log(string.format("HAZARD preload (%s): %s %s", why or "?", p:match("[^/]+$"), got and "loaded" or "NOT loaded (not retried this map)"))
        later(400, nxt)
    end
    nxt()
end

-------------------------------------------------------------------------------
-- (v23.1) wave spawn puff: a burst of smoke + sparks on the spawn point the moment a wave's enemies appear (hides the
-- pop-in), with a deep boom (Announcer\sfx_spawn.wav via the helper; lua111: synthesized boom replaces the firecracker)
-------------------------------------------------------------------------------
H.BLINK_FX = "/Game/Art/FX/Char/Monster/Common/TrainRoom/NS_A_TrainRoomSpawn.NS_A_TrainRoomSpawn"
RESIDENT_ONLY[H.BLINK_FX] = true
H.PUFF_FX = {     -- (user 19:30: "looks awesome" - keep exactly this)
    { path = H.BOOM_FX, scale = 1.4 },
}
-- other effects loaded in the arena that could join it later: NS_A_TrainRoomSpawn (Char/Monster/Common/TrainRoom),
-- NS_A_EnvSpark_01 (Enviroment/Matrix_XI), NS_A_HyperDriveSmoke (Enviroment/Xion/Cinematic/HyperDriveOperation)
local puffAt, fxListed = -100, false       -- (v13) one listing per session again (looking for a fire effect the arena keeps loaded)        -- (lua111) the one-time effect listing scanned every Niagara system in the first wave-start frame
local function listFx()          -- one-time: which smoke / spark / spawn effects are loaded (to pick better ones)
    fxListed = true
    local names = {}
    for _, o in ipairs(FindAllOf("NiagaraSystem") or {}) do
        local n = try(function() return o:GetFullName() end) or ""
        if n:find("[Ff]ire") or n:find("[Ff]lame") or n:find("[Bb]urn") or n:find("[Ee]xplo") or n:find("[Ll]ightning") or n:find("[Ee]lec") or n:find("[Ss]park") or n:find("[Bb]last") then
            names[#names + 1] = n:gsub("^NiagaraSystem ", "")
        end
        if #names >= 120 then break end
    end
    log("HAZARD loaded smoke/spark/spawn effects: " .. table.concat(names, " | "))
end
-- (v26) Revenant blink: a small burst where it vanishes / reappears (no cooldown, no sound spam)
-- (v6) fxGen is declared with the spawning helpers (explode uses it)
-- (v48) the shimmer is capped: the lua282 wave-19 freeze ended on a blink effect (every retired body got one, several
-- at once). At most BLINK_MAX shimmers alive and one per BLINK_GAP s; a skipped one is only a crumb.
H.BLINK_MAX, H.BLINK_GAP = 3, 0.30
local blinkLive, blinkAt, blinkSkip = 0, -100, 0
-- (v64) G08 fix 2: main.lua's rlWarpToEve refuses a warp while the slot is busy. Whether the effect is loaded is not part of it.
function H.warpBusy() return os.clock() - blinkAt < H.BLINK_GAP or blinkLive >= H.BLINK_MAX end
local function blinkSlot(why)
    if H.warpBusy() then
        blinkSkip = blinkSkip + 1; crumb("shimmer skipped (" .. why .. ") #" .. blinkSkip); return false
    end
    if not valid(findObj(H.BLINK_FX)) then return false end          -- never force-loaded mid-run
    blinkAt = os.clock(); return true
end
local function blinkHold(comps, ms)
    blinkLive = blinkLive + 1
    local g = fxGen
    later(ms, function()
        blinkLive = math.max(0, blinkLive - 1)
        if g == fxGen then for _, c in ipairs(comps) do killComp(c) end end
    end)
end
function H.blinkFx(loc)
    -- (v27) a Naytiba warp-in shimmer, not the barrel explosion (explosions belong to the spawn point only)
    -- (v27 perf) this effect loops: switch it off after 1.4 s (47 of them were still running by wave 17)
    if not blinkSlot("blink") then return end
    local comp = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 20 }, 0.8)
    if comp then blinkHold({ comp }, 1400) end
end
-- (v48, Schizo 10-24 "if an enemy needs to be teleported to Eve, make sure it arrives with a strong shimmering style
-- teleportation visual effect"): the arrival shimmer for an enemy warped next to Eve - two stacked, larger warp-in
-- shimmers (feet and chest height) held 1.6 s. Returns true when it played (main.lua then waits for it before the reveal).
local warpSndAt = -100
H.WARP_SND_GAP = 3.0          -- (v64) G17 fix 2: sfx_warp at most once per 3 s across all warps (was 0.5 s)
function H.warpFx(loc, from)
    if not blinkSlot("warp") then return false end
    local comps = {}
    -- (v56) bigger and brighter: ground ring, feet, chest, head height
    comps[#comps + 1] = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z - 30 }, 3.2)
    comps[#comps + 1] = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 10 }, 2.6)
    comps[#comps + 1] = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 120 }, 2.2)
    comps[#comps + 1] = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 220 }, 1.6)
    if #comps == 0 then return false end
    -- (v56) where it vanished from (a bring passes the old spot), so the jump reads as a teleport
    if from and ((from.X - loc.X) ^ 2 + (from.Y - loc.Y) ^ 2) > 400 * 400 then
        comps[#comps + 1] = niagara(H.BLINK_FX, { X = from.X, Y = from.Y, Z = from.Z + 10 }, 2.4)
        comps[#comps + 1] = niagara(H.BLINK_FX, { X = from.X, Y = from.Y, Z = from.Z + 120 }, 1.8)
        -- a small smoke burst at the arrival, the same effect the gate bursts use every wave
        local boom = valid(findObj(H.BOOM_FX)) and H.BOOM_FX or pickFx(H.BOOM_LIST, "explosion")
        if boom then niagara(boom, { X = loc.X, Y = loc.Y, Z = loc.Z + 60 }, 1.6) end
    end
    blinkHold(comps, 1800)
    if env.sfx and os.clock() - warpSndAt >= H.WARP_SND_GAP then warpSndAt = os.clock(); env.sfx("sfx_warp") end   -- (v64)
    return true
end
function H.puff(loc)
    if os.clock() - puffAt < 3 then return end
    puffAt = os.clock()
    if not fxListed then safe("fx list", listFx) end
    for _, p in ipairs(H.PUFF_FX) do
        -- (v5) the barrel explosion is only there once the arena has loaded it (v4: never force-loaded); until then
        -- the spawn effect the arena keeps loaded stands in, so a wave never arrives without its burst
        local path = p.path
        if not valid(findObj(path)) and valid(findObj(H.BLINK_FX)) then path = H.BLINK_FX end
        niagara(path, { X = loc.X, Y = loc.Y, Z = loc.Z + (p.dz or 60) }, p.scale)
    end
    if env.sfx then env.sfx("sfx_spawn") end
    shake(H.SPAWN_SHAKE or 0.35)                  -- (v26) a light jolt as the wave bursts in
end

-- (v17, playtest 17:13 "entry explosion smoke and electricity aren't showing"): the arrival burst at a spawn gate uses
-- the always-loaded explosion + ground lightning (the barrel explosion it used is never loaded any more)
-- (v18, user 17:26: "a big puff of smoke/electricity in the center and smaller ones at every other spawn point")
-- k scales the whole burst: main.lua calls it big (k 1.8, with the boom) on the real spawn point, small (k 0.8) per gate
function H.puffAt(loc, withSound, k)
    -- (v21, user 17:51 "all the puffs seem the same size ... should be much bigger, like 3 times") the effects ignore
    -- most of their component scale, so size comes from x3 scale AND from extra bursts around the point
    k = (k or 1.0) * 3.0
    local spawned = false     -- (v42, Grok F) returned: did any effect actually spawn?
    -- (v39, laptop overnight 10-23: two mid-run freezes ended on the FIRST missile explosion of this burst - one of
    -- them after v38's cap and lua272's 150 ms delay; the engine also reported a render-thread timeout on this GPU)
    -- the arrival burst no longer falls back to the missile / slug / grenade explosions: only the barrel explosion,
    -- when the arena has it loaded. The lightning, warp-in shimmer and spawn effect below still mark the arrival.
    -- (Hazards that ARE explosions - powder kegs, volatile foes, orbital strike - keep theirs.)
    local ring = (k >= 4.0) and 5 or 2
    local barrel = valid(findObj(H.BOOM_FX)) and H.BOOM_FX or nil
    -- (v40, active test 2 10-23 "the enemy entry explosion effects never trigger"): the small GATE bursts (withSound
    -- false, k 2.4) get an explosion back - the missile explosion when the barrel isn't loaded - but small: one centre
    -- blast at scale <= 2.5, no ring. All 4 laptop freezes were in the BIG centre burst (scale ~6.5-8.6, up to 7 at once),
    -- which stays off (lua277f); the v38 cap (scale <= 3, max 4 per 0.5 s) still applies on top.
    -- (v41) REVERTED: laptop stress70 launch 2 froze on the first gate missile explosion (scale <= 2.5) at wave 12 - the
    -- missile explosion effect itself hangs this GPU at any size (3rd freeze on it). Gate bursts are lightning + blink again.
    -- if not barrel and not withSound then barrel = pickFx(H.BOOM_LIST, "explosion"); ring = 0 end
    if barrel then
        for r = 1, ring do
            local a = r * 2 * math.pi / ring
            local p = { X = loc.X + math.cos(a) * 60 * k, Y = loc.Y + math.sin(a) * 60 * k, Z = loc.Z }
            later(r * 60, function() niagara(barrel, { X = p.X, Y = p.Y, Z = p.Z + 60 }, 1.6 * k) end)
        end
        if niagara(barrel, { X = loc.X, Y = loc.Y, Z = loc.Z + 60 }, withSound and 1.4 * k or math.min(1.4 * k, 2.5)) then spawned = true end
    end
    -- (v43, laptop 10-23: every recent arrival freeze ended on this lightning effect - launches 31 / 43 overnight, 08:50,
    -- 09:54 at 61 C with the GPU going idle right after = a game / driver hang on the effect, not heat; the game's own
    -- spawn shimmer below (~40 per run) was never the last effect before a freeze). Arrival bursts no longer use it.
    local lp = nil   -- was pickFx(H.BOLT_LIST, "strike marker")
    if lp then local c = niagara(lp, loc, 1.3 * k); if c then spawned = true; local g = fxGen; later(1500, function() if g == fxGen then killComp(c) end end) end end
    local b = valid(findObj(H.BLINK_FX)) and niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 20 }, 1.2 * k)
    if b then spawned = true; local g = fxGen; later(1400, function() if g == fxGen then killComp(b) end end) end
    if withSound and env.sfx then env.sfx("sfx_spawn") end
    if withSound then shake(1.0) end                -- (v21) a real jolt for the big centre burst
    return spawned
end

-- (v44, Schizo 10-23 13:39 "the boss needs some kind of effect to mask its spawn-in as well - bring the sound effect and
-- large puff of smoke for only the boss"): the old big arrival burst, for boss arrivals only - explosions (the arena's
-- missile explosion: fire + smoke) at the boss's spot and on a ring around it, the ground lightning, the warp-in
-- shimmer and the spawn boom (Announcer\sfx_spawn.wav). Regular waves keep the screen mask. The v38 explosion cap
-- (scale <= 3, 4 per 0.5 s) still applies, so the burst is centre + 3 ring blasts.
function H.bossPuff(loc)
    if not loc then return false end
    crumb("boss puff")
    local got = {}
    local boom = valid(findObj(H.BOOM_FX)) and H.BOOM_FX or pickFx(H.BOOM_LIST, "explosion")
    if boom then
        if niagara(boom, { X = loc.X, Y = loc.Y, Z = loc.Z + 60 }, 3.0) then got[#got + 1] = "explosion" end
        for r = 1, 3 do
            local a = r * 2 * math.pi / 3
            local p = { X = loc.X + math.cos(a) * 300, Y = loc.Y + math.sin(a) * 300, Z = loc.Z + 60 }
            later(r * 90, function() niagara(boom, p, 3.0) end)
        end
    end
    local bolt = pickFx(H.BOLT_LIST, "strike marker")
    if bolt then local c = niagara(bolt, loc, 4.0); if c then got[#got + 1] = "lightning"; local g = fxGen; later(1500, function() if g == fxGen then killComp(c) end end) end end
    local b = valid(findObj(H.BLINK_FX)) and niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 20 }, 4.0)
    if b then got[#got + 1] = "shimmer"; local g = fxGen; later(1600, function() if g == fxGen then killComp(b) end end) end
    if env.sfx then env.sfx("sfx_spawn"); got[#got + 1] = "boom" end
    log("BOSS PUFF: " .. (#got > 0 and table.concat(got, " + ") or "nothing spawned"))
    return #got > 0
end

-- (v44c, Schizo 13:47 "the puffs of smoke and boom worked better") regular waves: a smoke burst at every gate an enemy
-- arrives through - the arena's explosion (fire + smoke) + the warp shimmer, the enemy appears inside it. The boom is
-- played once per wave by main.lua (H.waveBoom). The v38 explosion cap (scale <= 3, 4 per 0.5 s) still applies.
function H.gatePuff(loc)
    if not loc then return false end
    crumb("gate smoke")
    local n = 0
    local boom = valid(findObj(H.BOOM_FX)) and H.BOOM_FX or pickFx(H.BOOM_LIST, "explosion")
    if boom and niagara(boom, { X = loc.X, Y = loc.Y, Z = loc.Z + 60 }, 3.0) then n = n + 1 end
    local b = valid(findObj(H.BLINK_FX)) and niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 20 }, 2.4)
    if b then n = n + 1; local g = fxGen; later(1400, function() if g == fxGen then killComp(b) end end) end
    return n > 0
end
function H.waveBoom()
    if env.sfx then env.sfx("sfx_spawn") end
    shake(H.SPAWN_SHAKE or 0.35)
end

-------------------------------------------------------------------------------
-- enemies of the current wave (from main.lua), with per-hazard speed / size changes that can be undone
-------------------------------------------------------------------------------
local function alive()
    local out = {}
    if env.alive then for _, c in ipairs(env.alive() or {}) do if valid(c) then out[#out + 1] = c end end end
    return out
end
local mobMul = {}           -- address -> { c=, speed=, scale= } what the hazard multiplied in
local function mobSpeed(c, mul)
    local a = c:GetAddress(); local m = mobMul[a] or { c = c, speed = 1.0 }; mobMul[a] = m
    if math.abs((m.want or m.speed) - mul) < 0.001 then return end
    -- (v3) capped: tier x modifiers x hazard never past RL_MOB_DIL_MAX (x2.1)
    safe("hz mob speed", function()
        local base = c.CustomTimeDilation / m.speed
        local eff = mul
        if mul > 1.0 then eff = math.max(1.0, math.min(mul, (RL_MOB_DIL_MAX or 2.1) / math.max(0.05, base))) end
        c.CustomTimeDilation = base * eff
        m.speed = eff
    end)
    m.want = mul
end
local function mobScale(c, k)
    local a = c:GetAddress(); local m = mobMul[a] or { c = c, speed = 1.0 }; mobMul[a] = m
    if m.scale then
        -- (v10, playtest 15:12 "Giants didn't seem to make the enemies bigger") if something put the size back, set it again
        if m.target then safe("hz mob size keep", function()
            local s = c:GetActorScale3D()
            if math.abs(s.X - m.target) > 0.05 then
                c:SetActorScale3D({ X = m.target, Y = m.target, Z = m.target })
                m.fixes = (m.fixes or 0) + 1
                if m.fixes <= 2 then log(string.format("HAZARD size: %s was reset to %.2f -> %.2f again", className(c), s.X, m.target)) end
            end
        end) end
        return
    end
    safe("hz mob size", function()
        local s = c:GetActorScale3D()
        m.scale = { X = s.X, Y = s.Y, Z = s.Z }
        if k > 1.0 then k = math.min(k, (RL_MOB_SIZE_MAX or 2.0) / math.max(0.1, s.X)) end   -- (v3) size cap
        if math.abs(k - 1.0) < 0.001 then return end
        local hh = c.CapsuleComponent:GetScaledCapsuleHalfHeight()
        c:SetActorScale3D({ X = s.X * k, Y = s.Y * k, Z = s.Z * k })
        m.target = s.X * k
        local l = c:K2_GetActorLocation()
        if rlMoveActor then rlMoveActor(c, { X = l.X, Y = l.Y, Z = l.Z + hh * (k - 1.0) + 5.0 }, nil, "hazard size lift") end
        log(string.format("HAZARD size: %s %.2f -> %.2f", className(c), s.X, m.target))
    end)
end
local function undoMobs()
    for _, m in pairs(mobMul) do
        if valid(m.c) then
            if m.speed ~= 1.0 then safe("hz mob speed back", function() m.c.CustomTimeDilation = m.c.CustomTimeDilation / m.speed end) end
            if m.scale then safe("hz mob size back", function() m.c:SetActorScale3D(m.scale) end) end
        end
    end
    mobMul = {}
end
-- Eve
local eveMul, eveGrav = 1.0, nil
local function eveSpeed(mul)
    local p = getPawn(); if not p then return end
    safe("hz eve speed", function() p.CustomTimeDilation = p.CustomTimeDilation / eveMul * mul end)
    eveMul = mul
end
local function eveGravity(k)
    local p = getPawn(); if not p then return end
    safe("hz gravity", function()
        local cm = p.CharacterMovement
        if k then
            if not eveGrav then eveGrav = cm.GravityScale end
            -- (v3) never below x0.30 of Eve's real gravity, whatever modifiers are stacked under it
            cm.GravityScale = math.max(eveGrav * k, (rlEveGravBase or eveGrav) * 0.50)    -- (v24) floor x0.50 (was 0.30)
        elseif eveGrav then cm.GravityScale = eveGrav; eveGrav = nil end
    end)
end
local globalDil = 1.0
local function timeScale(v)
    local gs, w = GS(), world()
    if gs and w then safe("time dilation", function() gs:SetGlobalTimeDilation(w, v) end); globalDil = v end
end
local function undoEve()
    if eveMul ~= 1.0 then eveSpeed(1.0) end
    eveGravity(nil)
    if globalDil ~= 1.0 then timeScale(1.0) end
end

-------------------------------------------------------------------------------
-- banner
-------------------------------------------------------------------------------
-- (v20, playtest 17:40 "the hazard banner is now too low, it blocks vision - needs a different place"): the banner is a
-- smaller card on the RIGHT side, under the enemy roster: the whole banner widget is scaled by BANNER_SCALE around the
-- screen's top-right corner, shifted right by BANNER_SHIFT_X; BANNER_Y is in unscaled units (930 x 0.6 = ~26 % down)
-- (v22, user 17:55 "keep it that size and place it underneath the boss bar"): 60 % size, top centre, just under the
-- boss bar: scaled around the top-CENTRE of the screen, no sideways shift, 360 x 0.6 = ~216 of 2160 (10 %) down
H.BANNER_SCALE, H.BANNER_SHIFT_X, H.BANNER_PIVOT_X = 0.6, 0, 0.5
H.BANNER_Y = 400           -- (v6) 4K slate units from the top; the banner is 1280 x 150. Was 70: it covered the
                           -- boss health bar (playtest 10-17). 300..450 sits between the boss bar and the wave splash
local ban = nil
local function addText(tree, canvas, name, x, y, size, role)
    -- (v23.1) centred on x (the banner's text zone), not left-aligned
    local tb = StaticConstructObject(cls("/Script/UMG.TextBlock"), tree, FName(name))
    local sl = canvas:AddChildToCanvas(tb)
    sl:SetAnchors({ Minimum = { X = 0.5, Y = 0.0 }, Maximum = { X = 0.5, Y = 0.0 } })
    sl:SetAlignment({ X = 0.5, Y = 0.0 }); sl:SetAutoSize(true)
    sl:SetPosition({ X = x, Y = y })
    tb:SetJustification(1)
    if env.setFont then env.setFont(tb, size, 4, { 0.0, 0.0, 0.0, 1.0 }, role) end
    safe("hz text shadow", function() tb:SetShadowOffset({ X = 3.0, Y = 3.0 }); tb:SetShadowColorAndOpacity({ R = 0.0, G = 0.0, B = 0.0, A = 1.0 }) end)
    tb:SetText(FText(""))
    return tb, sl
end
local function buildBanner()
    if ban and valid(ban.w) then return ban end
    local gi = FindFirstOf("GameInstance")
    local w = StaticConstructObject(cls("/Script/UMG.UserWidget"), gi, FName("RL_HzBan_" .. os.time() .. math.random(100, 999)))
    local tree = StaticConstructObject(cls("/Script/UMG.WidgetTree"), w, FName("RL_HzBanTree"))
    w.WidgetTree = tree
    local canvas = StaticConstructObject(cls("/Script/UMG.CanvasPanel"), tree, FName("RL_HzBanCanvas"))
    tree.RootWidget = canvas
    local function img(name, x, y, sw, sh, file)
        local im = StaticConstructObject(cls("/Script/UMG.Image"), tree, FName(name))
        local sl = canvas:AddChildToCanvas(im)
        sl:SetAnchors({ Minimum = { X = 0.5, Y = 0.0 }, Maximum = { X = 0.5, Y = 0.0 } })
        sl:SetAlignment({ X = 0.0, Y = 0.0 }); sl:SetAutoSize(false)
        sl:SetSize({ X = sw, Y = sh }); sl:SetPosition({ X = x, Y = y })
        if file then local t = texture(w, file); if t then im:SetBrushFromTexture(t, false) end end
        return im, sl
    end
    local b = { w = w, parts = {} }
    local X0 = -640 + (H.BANNER_SHIFT_X or 0)
    -- (v23.1) each hazard has its own illustrated plate (Icons\hzb_<slug>.png: art + stripe border + icon baked in);
    -- the text is centred in the zone between the icon and the warning sign (x 170..1180 of 1280)
    b.frame, b.frameSl = img("RL_HzFrame", X0, 0, 1280, 150, "hazard_banner.png")
    b.name, b.nameSl = addText(tree, canvas, "RL_HzName", X0 + 675, 18, 42, "title")
    b.desc, b.descSl = addText(tree, canvas, "RL_HzDesc", X0 + 675, 84, 32)
    b.parts = { { b.frameSl, 0 }, { b.nameSl, 12 }, { b.descSl, 84 } }
    w:SetVisibility(4)
    w:AddToViewport(455)
    RL_VW = RL_VW or {}; RL_VW[#RL_VW + 1] = w     -- (10-17 22:30) tracked so the map-load pre-hook can take it off the screen
    w:SetRenderOpacity(0)
    safe("hz banner scale", function()
        local k = H.BANNER_SCALE or 1.0
        if k ~= 1.0 then w:SetRenderTransformPivot({ X = H.BANNER_PIVOT_X or 1.0, Y = 0.0 }); w:SetRenderScale({ X = k, Y = k }) end
    end)
    ban = b
    return b
end
local function bannerY(y)
    if not ban then return end
    for _, p in ipairs(ban.parts) do
        local sl, dy = p[1], p[2]
        local x = sl:GetPosition().X
        sl:SetPosition({ X = x, Y = y + dy })
    end
end
local function setColor(tb, c) tb:SetColorAndOpacity({ SpecifiedColor = { R = c[1], G = c[2], B = c[3], A = 1.0 }, ColorUseRule = 0 }) end
local GOLD, GREEN, GREY = { 1.0, 0.77, 0.16 }, { 0.36, 0.95, 0.52 }, { 0.92, 0.92, 0.9 }
local banGen = 0
local function showBanner(def)
    local b = buildBanner()
    banGen = banGen + 1; local gen = banGen
    local t = texture(b.w, "hzb_" .. def.slug .. ".png") or texture(b.w, "hazard_banner.png")
    if t then b.frame:SetBrushFromTexture(t, false) end
    b.name:SetText(FText(def.name)); setColor(b.name, def.boon and GREEN or GOLD)
    b.desc:SetText(FText(def.desc)); setColor(b.desc, GREY)
    b.w:SetVisibility(4)
    -- slide down from above the screen edge and fade in; then two soft pulses of the frame
    local i, N = 0, 8
    local function step()
        if gen ~= banGen or not valid(b.w) then return end
        i = i + 1
        local k = math.min(1, i / N); local e = 1 - (1 - k) ^ 3
        bannerY(-180 + (H.BANNER_Y + 180) * e)
        b.w:SetRenderOpacity(e)
        if i < N then later(40, step) else
            local j = 0
            local function pulse()
                if gen ~= banGen or not valid(b.frame) then return end
                j = j + 1
                b.frame:SetRenderOpacity((j % 2 == 1) and 0.55 or 1.0)
                if j < 4 then later(180, pulse) end
            end
            pulse()
        end
    end
    step()
end
function H.bannerText(s) if ban and valid(ban.desc) then ban.desc:SetText(FText(s)) end end
local function hideBanner()
    if not (ban and valid(ban.w)) then return end
    banGen = banGen + 1; local gen = banGen
    local o, i = ban.w:GetRenderOpacity(), 0
    local function step()
        if gen ~= banGen or not valid(ban.w) then return end
        i = i + 1
        ban.w:SetRenderOpacity(o * (1 - i / 10))
        if i < 10 then later(50, step) else ban.w:SetVisibility(1) end
    end
    step()
end

-------------------------------------------------------------------------------
-- the 25 hazards
--   start(st)   once, when the hazard begins (st = per-hazard state table)
--   tick(st)    every 0.5 s while it runs (st.t = seconds since start, st.n0 = enemies at the start)
--   stop(st)    when it ends (generic cleanup runs as well)
--   noBoss      not drawn on boss waves (needs several enemies / would do nothing)
-------------------------------------------------------------------------------
local function every(st, key, sec) -- true once per `sec` seconds
    st[key] = st[key] or 0
    if st.t - st[key] >= sec then st[key] = st.t; return true end
    return false
end
-- (v26) boss entrance camera: a temporary CameraActor between Eve and the boss, looking at the boss; the view
-- blends over, holds ~2.4 s, then blends back to Eve's own camera. Input stays live (the player is never stuck).
H.BOSS_CAM = true
-- (v35c, user 10-19 17:31 "boss camera should drift over to the boss, not immediately snap there"): a 1.8 s eased
-- glide from Eve's camera to the boss shot (was 0.55 s), the shot held a little longer to make room, and a 1.2 s glide back
H.BOSS_CAM_BLEND, H.BOSS_CAM_BACK, H.BOSS_CAM_S = 0.6, 0.6, 2.5   -- (v37, user 10-19 21:29 "stays on the boss too long"): 5.0 -> 3.8 s
H.BOSS_CAM_TRACK = true        -- (v48) true = the v47 per-frame rotation
local camGen = 0
function H.bossCam(boss)
    if not H.BOSS_CAM or not (boss and valid(boss)) then return end
    local pc, pawn = getPC(), getPawn()
    if not (pc and pawn) then return end
    local camCls = StaticFindObject("/Script/Engine.CameraActor")
    local kml = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
    if not (valid(camCls) and valid(kml)) then log("BOSS CAM: classes missing"); return end
    local b = boss:K2_GetActorLocation(); local e = pawn:K2_GetActorLocation()
    local dx, dy = e.X - b.X, e.Y - b.Y; local len = math.max(1, math.sqrt(dx * dx + dy * dy))
    -- (lua111, user 10-14: "boss was out of frame") pulled back, scaled to the boss's size, wider lens
    local hh = 120
    pcall(function() hh = boss.CapsuleComponent:GetScaledCapsuleHalfHeight() end)
    hh = math.max(80, math.min(hh, 600))
    -- (v35, user 10-19 12:40 "the camera could be pulled in a little closer to the boss, really sell the entrance"):
    -- about 30 % closer (hh x 4.2 instead of x 5, no "60 % of Eve's distance" term), tighter lens (70), lower angle,
    -- and a slow push-in during the shot (see track below)
    local dist = math.max(500, hh * 3.8)   -- (v37, user 21:29 "zoomed out a hair"): x4.2 -> x4.7
    -- from the boss toward Eve, a bit to the side, raised: a low heroic angle on the boss
    local sx, sy = -dy / len, dx / len
    local cam = { X = b.X + dx / len * dist + sx * 180, Y = b.Y + dy / len * dist + sy * 180, Z = b.Z - hh * 0.15 }
    local look = { X = b.X, Y = b.Y, Z = b.Z + hh * 0.6 }
    -- (v48, test 10-24: the look-at tracking can't be set from Lua - SoftObjectProperty - and the per-frame rotation fallback
    -- stutters, its timer is not frame-locked) STATIC FRAMING: one spot, one aim, no updates during the shot. The aim is a
    -- little toward Eve (where the boss is heading) and the lens a bit wider, so the arrival stays in frame.
    if not H.BOSS_CAM_TRACK then look = { X = b.X + dx / len * dist * 0.18, Y = b.Y + dy / len * dist * 0.18, Z = b.Z + hh * 0.75 } end
    H.camLookZ = hh * 0.6
    local rot = kml:FindLookAtRotation(cam, look)
    -- (v26b) one camera actor per map, spawned at Eve (always a free spot) and then moved: spawning straight at the
    -- shot position sometimes failed (blocked spot)
    -- (v47, Schizo 10-24 07:03 "the boss entrance cam is choppy - snap to a fixed location and only rotate to track the boss"):
    -- the camera sits at ONE spot for the whole shot (no push-in) and turns with the boss. Preferred: a CineCameraActor with the
    -- engine's own look-at tracking (smooth at the frame rate). Fallback: the old camera actor, rotated (not moved) every frame.
    local cine = nil
    if H.BOSS_CAM_CINE == true then           -- (v48) off: the look-at is not settable (v47 log)
        local cineCls = StaticFindObject("/Script/CinematicCamera.CineCameraActor")
        if valid(cineCls) then
            cine = H.cineActor
            if not (cine and valid(cine)) then cine = spawnActor(cineCls, e, 0); H.cineActor = cine end
            local okT, errT = false, "no actor"
            if cine and valid(cine) then
                okT, errT = pcall(function()
                    local L = cine.LookatTrackingSettings
                    L.bEnableLookAtTracking = true
                    L.ActorToTrack = boss
                    L.RelativeOffset = { X = 0.0, Y = 0.0, Z = hh * 0.7 }
                    L.LookAtTrackingInterpSpeed = 6.0
                    L.bAllowRoll = false
                end)
            end
            if not okT then log("BOSS CAM: cine look-at not available (" .. tostring(errT) .. ") - rotating camera fallback"); cine = nil end
        end
    end
    local a = cine or H.camActor
    if not (a and valid(a)) then
        a = spawnActor(camCls, e, 0)
        if not (a and valid(a)) then log("BOSS CAM: spawn failed"); return end
        H.camActor = a
    end
    crumb("boss cam move")
    safe("boss cam move", function() a:K2_TeleportTo(cam, { Pitch = rot.Pitch, Yaw = rot.Yaw, Roll = 0.0 }) end)
    safe("boss cam fov", function() local cc = a.CameraComponent; if cc then cc:SetFieldOfView(78); cc.bConstrainAspectRatio = false end end)
    if cine then safe("boss cam lens", function()     -- (v47) cine lens = the old 70 deg view, no depth-of-field blur
        local cc = a.CameraComponent
        pcall(function() cc.CurrentFocalLength = 17.0 end)
        pcall(function() cc.FocusSettings.FocusMethod = 3 end)      -- ECameraFocusMethod::Disable
        pcall(function() cc.bConstrainAspectRatio = false end)
    end) end
    -- (v34, live test 10-18 16:40 "when the boss cam focuses on the boss the lighting returns to normal, then goes dark
    -- again; it should be darker the whole time"): the boss darkness and the arena tint lived only on Eve's camera.
    -- The boss camera now carries the same exposure, vignette and tint (and adapts instantly, so no brighten-up).
    safe("boss cam mood", function()
        local cc = a.CameraComponent; if not cc then return end
        local s2 = cc.PostProcessSettings
        cc.PostProcessBlendWeight = 1.0
        -- (v35, user 10-19 12:40 "the boss camera is now too dark, darker than the arena"): the arena's own
        -- post-process volume already carries the boss darkness, and the camera's override REPLACED its base exposure
        -- with an absolute -1.8. The camera now uses the arena's darkened value (its base + the boss darkness) plus a
        -- small lift so the boss reads clearly, and a lighter vignette.
        if mood then
            local base = 0
            for _, e in ipairs(mood.pp or {}) do if not e.cam then base = e.b or 0; break end end
            -- (v40, active test 2 10-23 "the boss entrance camera is darker than the boss arena - they must have identical
            -- lighting and tint"): the camera no longer overrides the exposure at all, so it shows exactly what Eve's view
            -- shows (the arena's own darkened post-process); the vignette override is off too. Tint stays (below).
            s2.bOverride_AutoExposureBias = false
            s2.bOverride_VignetteIntensity = false
            log(string.format("BOSS CAM exposure = arena (no override; arena base %.2f)", base))
        end
        s2.bOverride_AutoExposureSpeedDown = true; s2.AutoExposureSpeedDown = 20.0
        s2.bOverride_AutoExposureSpeedUp = true; s2.AutoExposureSpeedUp = 20.0
        -- (v42, Grok G / active test 2 C15) the same tint strength as the arena (was the pure colour = twice as strong)
        if tinted and tinted.d and H.TINT_COLORS[tinted.d] then
            setTint(s2, mix(H.TINT_COLORS[tinted.d], H.TINT_PP)); s2.bOverride_SceneColorTint = true
        end
        log("BOSS CAM mood: arena exposure, tint " .. (tinted and tinted.d and ("D" .. tostring(tinted.d) .. " x" .. H.TINT_PP) or "none"))
    end)
    camGen = camGen + 1; local gen = camGen
    crumb("boss cam in")
    safe("boss cam in", function() pc:SetViewTargetWithBlend(a, H.BOSS_CAM_BLEND or 1.8, 3, 2.0, false) end)     -- 3 = EaseInOut
    -- keep the boss framed while it moves in
    local t0, lc = os.clock(), rlLoadCount or 0
    local camStart = { X = cam.X, Y = cam.Y, Z = cam.Z }
    -- (v47) no push-in any more: the cine camera turns by itself; the fallback camera only ROTATES (same spot), every frame
    local function track()
        if gen ~= camGen or (rlLoadCount or 0) ~= lc or os.clock() - t0 > (H.BOSS_CAM_S or 4.0) + (H.BOSS_CAM_BACK or 1.2) then
            if rlBossCameraFrame == track then rlBossCameraFrame = nil end
            return
        end
        if valid(a) and valid(boss) then safe("boss cam track", function()
            local bl = boss:K2_GetActorLocation()
            local follow = camStart
            local r = kml:FindLookAtRotation(follow, { X = bl.X, Y = bl.Y, Z = bl.Z + (H.camLookZ or 120) })
            a:K2_TeleportTo(follow, { Pitch = r.Pitch, Yaw = r.Yaw, Roll = 0.0 })
        end) end
        if not RL_ONELOOP and os.clock() - t0 < (H.BOSS_CAM_S or 4.0) then later(16, track) end
    end
    if not cine and H.BOSS_CAM_TRACK then
        if RL_ONELOOP then rlBossCameraFrame = track else track() end
    end
    log("BOSS CAM mode: " .. (cine and "fixed spot + engine look-at tracking" or (H.BOSS_CAM_TRACK and "fixed spot, rotation only" or "static framing (fixed spot and aim)")))
    later(math.floor((H.BOSS_CAM_S or 4.0) * 1000 + 100), function()
        if gen ~= camGen or (rlLoadCount or 0) ~= lc or not rlRunActive or rlRunOver then return end
        local p2 = getPawn()
        safe("boss cam out", function() if p2 then pc:SetViewTargetWithBlend(p2, H.BOSS_CAM_BACK or 1.2, 3, 2.0, false) end end)
        if cine and valid(cine) then later(math.floor((H.BOSS_CAM_BACK or 1.2) * 1000 + 200), function()     -- (v47) stop following the boss
            if valid(cine) then pcall(function() cine.LookatTrackingSettings.bEnableLookAtTracking = false end) end
        end) end
        -- (the camera actor is kept for the next boss)
    end)
    log("BOSS CAM on " .. tostring(boss:GetFName():ToString()))
end
-- (v25) boss entrance: a short strobe in the boss's colour (alternating with white) + a heavy camera shake.
-- Kept under 3 flashes a second and ~1.4 s long (photosensitivity); H.BOSS_STROBE = false turns the strobe off.
H.BOSS_STROBE = true
function H.bossImpact(color)
    local c = color or { 1, 1, 1 }
    shake(2.0)
    later(450, function() shake(1.2) end)
    if not H.BOSS_STROBE then return end
    local im = overlay("strobe", nil, 0)
    local seq = { { c, 0.55 }, { { 1, 1, 1 }, 0.40 }, { c, 0.50 }, { c, 0.30 } }
    for i, f in ipairs(seq) do
        later((i - 1) * 350, function()
            if not (im and valid(im)) then return end
            im:SetColorAndOpacity({ R = f[1][1], G = f[1][2], B = f[1][3], A = 1.0 })
            fade(im, f[2], 0, 220)
        end)
    end
    log("BOSS IMPACT strobe + shake")
end
H.JAM_TOP_MIN, H.JAM_BURST, H.JAM_STEP_MS = 0.85, 0.12, 90   -- (v56) Sensor Jam strength
H.LIST = {
    { slug = "lights_out", name = "LIGHTS OUT", desc = "The chamber goes dark",
      start = function() H.dark(true) end, stop = function() H.dark(false) end },
    { slug = "fog_bank", name = "FOG BANK", desc = "Thick fog - visibility reduced",
      start = function() fade(overlay("fog", "hazard_fog.png", 0), 0, 0.95, 1500) end },
    { slug = "sensor_jam", name = "SENSOR JAM", desc = "Visual interference",
      -- (v56, Schizo 15:31 "sensor jam visual effect needs to be more intense, it's too easy to see when it's occurring"):
      -- was one static layer at 0.55-0.95 changing every 0.5 s. Now two static layers (different frames) redrawn every
      -- 90 ms, the top one at 0.85-1.0, with a full white-out burst ~12% of the time.
      start = function(st)
          st.f, st.off = 0, false
          local function step()
              if st.off then return end
              st.f = st.f % 3 + 1
              local a = overlay("static", "hazard_static" .. st.f .. ".png", H.JAM_TOP_MIN + (1.0 - H.JAM_TOP_MIN) * math.random())
              local b = overlay("static2", "hazard_static" .. (st.f % 3 + 1) .. ".png", 0.5 + 0.4 * math.random())
              if math.random() < H.JAM_BURST then a:SetRenderOpacity(1.0); b:SetRenderOpacity(1.0) end
              later(H.JAM_STEP_MS, step)
          end
          step()
      end,
      stop = function(st) st.off = true end },
    { slug = "radiation", name = "RADIATION LEAK", desc = "Constant damage over time",
      -- (v29, playtest 10-18 03:11 "Radiation Leak isn't working"): 5 % HP every 6 s was lost under kill heals and
      -- the overlay was faint. Now 5 % every 2.5 s (~2 % HP a second) and every dose pulses the screen green.
      start = function(st) fade(overlay("rad", "hazard_rad.png", 0), 0, 0.9, 600); st.pulse = 0 end,
      tick = function(st)
          local im = ov and ov.img.rad
          if every(st, "hurt", 2.5) then ze("RL_HZ_E_Hurt05"); st.pulse = 1.0 end
          st.pulse = math.max(0, (st.pulse or 0) - 0.25)
          if im and valid(im) then im:SetRenderOpacity(math.min(1.0, 0.7 + 0.15 * math.sin(st.t * 3.0) + 0.3 * st.pulse)) end
      end },
    { slug = "burning_floor", name = "BURNING FLOOR", desc = "Fire spreads across the floor", needsFire = true,
      -- (v13, playtest 15:39 "didn't do anything that I can tell"): patches were scattered around the arena centre, not
      -- where the fight is. Now 6 patches around EVE (1-6 m), re-laid every 7 s where she is
      tick = function(st)
          if every(st, "move", 7) or (#H.fires == 0 and every(st, "retry", 2)) then
              clearFire()
              local e = eveLoc(); if e then for i = 1, 6 do firePatch(randomPoint(e, 100, 600)) end end
          end
          if inFire() and every(st, "burn", 1) then ze("RL_HZ_E_Hurt05") end
      end },
    -- (v6, playtest 10-17: "off to one side ... not a real hazard") the ring is drawn around EVE where the hazard
    -- starts and closes in from 15 m to 7 m over ~25 s; outside the ring (or in the flames) she burns
    { slug = "ring_of_fire", name = "RING OF FIRE", desc = "A ring of fire closes in - stay inside it", needsFire = true,
      start = function(st) st.c = eveLoc() end,
      tick = function(st)
          if not st.c then st.c = eveLoc(); if not st.c then return end end
          local r = math.max(700, 1500 - st.t * 32)
          if every(st, "renew", 4) or (#H.fires == 0 and every(st, "retry", 2)) then
              clearFire()
              local n = math.max(10, math.floor(2 * math.pi * r / 450))
              for _, pt in ipairs(ring(st.c, r, n, st.t * 0.07)) do firePatch(pt) end
          end
          local e = eveLoc()
          if e and (dist(e, st.c) > r + 120 or inFire()) and every(st, "burn", 1) then ze("RL_HZ_E_Hurt05") end
      end },
    { slug = "powder_kegs", name = "POWDER KEGS", desc = "Explosive barrels everywhere", needs = H.BARREL,
      -- (v7) around EVE (not the arena centre), retried every second until the barrel class is there, then 2 more
      -- near her every 8 s (up to 16 standing)
      start = function(st) H.ensureFx("powder kegs"); st.made = 0 end,
      tick = function(st)
          if st.made == 0 then
              if every(st, "try", 1) then st.made = H.barrels(8, eveLoc(), 250, 1200) end
          elseif every(st, "more", 8) and #H.spawned < 16 then H.barrels(2, eveLoc(), 350, 800) end
      end },
    { slug = "orbital_strike", name = "ORBITAL STRIKE", desc = "Strikes target your position - keep moving",
      tick = function(st) if every(st, "fire", 6) then local e = eveLoc(); if e then strike(e, 1700) end end end },
    { slug = "ion_storm", name = "ION STORM", desc = "Lightning strikes all over the arena",
      tick = function(st)
          -- (v6) one strike close to Eve every 2.5 s (keep moving), a second one anywhere every 5 s
          if every(st, "fire", 2.5) then
              local e = eveLoc()
              if e then
                  strike(randomPoint(e, 0, 450), 1500)
                  st.odd = not st.odd
                  if st.odd then strike(randomPoint(e, 600, 1400), 1500) end
              end
          end
      end },
    { slug = "volatile_foes", name = "VOLATILE FOES", desc = "Enemies explode when they die",
      start = function(st) st.track = {}; st.blown = {} end,
      tick = function(st)
          local now = {}
          local function blast(a, loc, why)
              if st.blown[a] then return end
              st.blown[a] = true
              st.n = (st.n or 0) + 1
              if st.n <= 6 then log("HAZARD volatile: an enemy " .. why .. " -> blast #" .. st.n) end
              later(700, function() explode(loc) end)
          end
          for _, c in ipairs(alive()) do
              local a = c:GetAddress(); now[a] = true
              local loc = c:K2_GetActorLocation(); st.track[a] = loc
              -- (v63) down counts as dead here: Brutes never leave the alive list when killed
              if env.down and env.down(c) then blast(a, loc, "went down") end
          end
          for a, loc in pairs(st.track) do
              if not now[a] then
                  st.track[a] = nil
                  blast(a, loc, "died")
                  st.blown[a] = nil      -- a recycled body may come back later in the wave
              end
          end
      end },
    { slug = "time_bomb", name = "TIME BOMB", desc = "Clear the wave in 60 s", noBoss = true,
      start = function(st) st.left = 60 end,
      tick = function(st)
          if st.boom then return end
          local left = math.max(0, 60 - math.floor(st.t))
          if left ~= st.left then st.left = left; H.bannerText(string.format("Clear the wave in %d s", left)) end
          if left <= 10 and left > 0 and every(st, "warn", 1) then flash("hazard_red.png", 0.25) end
          if left == 0 then
              st.boom = true
              local e = eveLoc(); if e then explode(e, "RL_HZ_E_Hurt20") end
              ze("RL_HZ_E_Hurt20"); ze("RL_HZ_E_Stun")
              H.bannerText("DETONATED")
              log("HAZARD time bomb went off")
          end
      end },
    { slug = "earthquake", name = "EARTHQUAKE", desc = "Tremors knock you off balance",
      -- (v23, playtest 17:57 "Earthquake doesn't seem to do anything"): the shake never played (asset not loaded, fixed
      -- in v21) and a tremor came only every 11 s. Now: first tremor after 3 s, then every 7 s - three hard jolts, bursts
      -- cracking the floor around Eve, the slow, and a small hit
      tick = function(st)
          if (st.t >= 3 and not st.first) or every(st, "quake", 7) then
              st.first = true; st.quake = st.t
              shake(2.5); later(250, function() shake(2.0) end); later(500, function() shake(1.5) end)
              ze("RL_HZ_E_Slow"); ze("RL_HZ_E_Hurt05"); flash("hazard_flash.png", 0.12)
              local e = eveLoc()
              local bp = e and ((valid(findObj(H.BOOM_FX)) and H.BOOM_FX) or pickFx(H.BOOM_LIST, "explosion"))
              if bp then for i = 1, 3 do local p = randomPoint(e, 250, 700); later(i * 120, function() niagara(bp, p, 1.4) end) end end
          end
      end },
    { slug = "frenzy", name = "FRENZY", desc = "Enemies move 30% faster",
      tick = function() for _, c in ipairs(alive()) do mobSpeed(c, 1.3) end end },
    { slug = "giants", name = "GIANTS", desc = "Enemies grow huge", noBoss = true,
      tick = function() for _, c in ipairs(alive()) do mobScale(c, 1.8) end end },     -- (v10) was 1.45: not noticeable
    { slug = "tiny_terrors", name = "TINY TERRORS", desc = "Small, fast and hard to hit", noBoss = true,
      tick = function() for _, c in ipairs(alive()) do mobScale(c, 0.6); mobSpeed(c, 1.3) end end },
    { slug = "elite_escort", name = "ELITE ESCORT", desc = "Every enemy ranks up", noBoss = true,
      start = function(st) st.done = {} end,
      tick = function(st)
          for _, c in ipairs(alive()) do
              local a = c:GetAddress()
              if not st.done[a] then st.done[a] = true; if env.tierUp then safe("tier up", function() env.tierUp(c) end) end end
          end
      end },
    { slug = "desperation", name = "DESPERATION", desc = "The last enemies standing get faster", noBoss = true,
      tick = function(st)
          local list = alive()
          local k = 1.0 + 0.8 * (1 - #list / math.max(1, st.n0))
          for _, c in ipairs(list) do mobSpeed(c, k) end
      end },
    -- (v16, playtest 16:53: at x2.2 you basically can't jump) x1.6: jumps about half as high, falls faster
    { slug = "heavy_gravity", name = "HEAVY GRAVITY", desc = "Half-height jumps, fast falls",
      start = function() eveGravity(1.6) end },
    { slug = "low_gravity", name = "LOW GRAVITY", desc = "Floaty jumps",
      start = function() eveGravity(0.6) end },          -- (v24) was 0.4: too floaty
    { slug = "time_warp", name = "TIME WARP", desc = "Time speeds up and slows down",
      tick = function(st) if every(st, "warp", 4) then timeScale(globalDil < 1.0 and 1.3 or 0.7) end end },
    { slug = "combat_stims", name = "COMBAT STIMS", desc = "You move 20% faster, but it hurts",
      start = function() eveSpeed(1.2) end,
      tick = function(st) if every(st, "hurt", 10) then ze("RL_HZ_E_Hurt05") end end },
    { slug = "stasis_field", name = "STASIS FIELD", desc = "Enemies freeze every 10 s", boon = true, noBoss = true,
      tick = function(st)
          local w = rlWaveNow or 0
          if w == 10 or w == 20 or (w == 9 and rlBossStarted and rlBossStarted[1]) or (w == 19 and rlBossStarted and rlBossStarted[2]) then return end
          if every(st, "stun", 10) then ze("RL_HZ_M_Stun"); flash("hazard_flash.png", 0.15) end
      end },
    { slug = "second_wind", name = "SECOND WIND", desc = "Full heal when half the wave is down", boon = true, noBoss = true,
      tick = function(st)
          if not st.healed and st.n0 >= 2 and #alive() <= math.floor(st.n0 / 2) then
              st.healed = true
              if env.heal then env.heal() end
              flash("hazard_flash.png", 0.2); H.bannerText("HEALED")
              log("HAZARD second wind: healed")
          end
      end },
    -- (v48, Schizo 10-24 "bullet time needs an edge of screen distortion type visual effect to sell that a slowdown is
    -- occurring"): an edge warp overlay (radial streaks + soft ripple bands, clear centre) that ripples in (scale 1.14 -> 1),
    -- breathes while the hazard runs (scale / opacity pulse each tick) and fades with the hazard (H.stop fades overlays)
    { slug = "bullet_time", name = "BULLET TIME", desc = "Enemies move 25% slower", boon = true,
      start = function(st)
          local im = overlay("bullettime", "hazard_bullettime_edge.png", 0)
          if not im then return end
          st.btIm = im
          pcall(function() im:SetRenderTransformPivot({ X = 0.5, Y = 0.5 }) end)
          local i, n = 0, 8
          local function rip()
              if not (H.active and H.active.st == st and valid(im)) then return end
              i = i + 1
              local k = i / n
              pcall(function() im:SetRenderScale({ X = 1.14 - 0.14 * k, Y = 1.14 - 0.14 * k }) end)
              im:SetRenderOpacity(0.85 * k)
              if i < n then later(50, rip) end
          end
          rip()
          flash("hazard_flash.png", 0.12)
      end,
      tick = function(st)
          for _, c in ipairs(alive()) do mobSpeed(c, 0.75) end
          local im = st.btIm
          if im and valid(im) and st.t > 0.6 then
              st.btPh = not st.btPh
              local sc = st.btPh and 1.025 or 1.0
              pcall(function() im:SetRenderScale({ X = sc, Y = sc }) end)
              fade(im, im:GetRenderOpacity(), st.btPh and 0.72 or 0.86, 450)
          end
      end,
      stop = function(st)
          local im = st and st.btIm
          if im and valid(im) then later(600, function() if valid(im) then pcall(function() im:SetRenderScale({ X = 1.0, Y = 1.0 }) end) end end) end
      end },
}
H.BY = {}
for i, d in ipairs(H.LIST) do d.index = i; H.BY[d.slug] = d end

-------------------------------------------------------------------------------
-- running a hazard
-------------------------------------------------------------------------------
H.active = nil              -- { def=, st=, wave=, gen= }
local runGen = 0
function H.stop(why)
    local a = H.active
    if not a then return end
    H.active = nil
    runGen = runGen + 1
    if a.def.stop then safe("hazard stop " .. a.def.slug, function() a.def.stop(a.st) end) end
    for _,blast in ipairs(H.blastFx or {}) do killComp(blast) end
    H.blastFx={}
    clearFire(); clearBarrels(); undoMobs(); undoEve()
    if saved then H.dark(false) end
    if ov and valid(ov.w) then
        for k, im in pairs(ov.img) do if valid(im) and k ~= "dark" and k ~= "bossDim" then fade(im, im:GetRenderOpacity(), 0, 500) end end
    end
    hideBanner()
    log(string.format("HAZARD %s ended (%s)", a.def.name, why or "?"))
end
function H.start(def, w)
    if H.active then H.stop("replaced") end
    runGen = runGen + 1
    local gen = runGen
    local st = { t = 0, n0 = math.max(1, #alive()) }
    H.active = { def = def, st = st, wave = w, gen = gen }
    log(string.format("HAZARD %s on wave %s (%d enemies)", def.name, tostring(w), st.n0))
    showBanner(def)
    if def.start then safe("hazard start " .. def.slug, function() def.start(st) end) end
    local t0, emptyTicks = os.clock(), 0
    local function tick()
        if gen ~= runGen or not H.active then return end
        -- (v13, user 15:39 "going into the pause menu might break things"): hazards kept ticking while the game was
        -- paused (stuns, burns, strikes, Time Warp's time scale, Time Bomb's clock). Paused time is skipped now.
        if H.paused or (H.unpausedAt and os.clock() - H.unpausedAt < 1.5) then t0 = t0 + 0.5; later(500, tick); return end   -- (v45) + the 1.5 s tail after a pause (main.lua rlLoopsHold)
        st.t = os.clock() - t0
        if def.tick then safe("hazard tick " .. def.slug, function() def.tick(st) end) end
        if #H.fires > 0 then safe("fire refresh", H.refreshFire) end        -- (v15) burst fire effects re-lit
        -- the hazard ends with its wave: no enemy of the wave left for a second (checked after a short grace time)
        if st.t > 4 and env.alive then
            if #alive() == 0 then emptyTicks = emptyTicks + 1 else emptyTicks = 0 end
            if emptyTicks >= 2 then H.stop("wave cleared"); return end
        end
        later(500, tick)
    end
    later(500, tick)
end

-------------------------------------------------------------------------------
-- the run plan
-------------------------------------------------------------------------------
H.FIRST_WAVE, H.LAST_WAVE = 2, 20
H.MIN, H.MAX = 2, 5
H.plan, H.used = {}, {}
H.testMode, H.testIdx = "off", 0
local function readTestMode()
    local m = "off"
    safe("hazardtest", function()
        local f = io.open(H.dir .. "\\hazardtest.txt", "r")
        if f then m = (f:read("*l") or "off"):gsub("%s+", ""):lower(); f:close() end
    end)
    if m ~= "all" and m ~= "off" and not H.BY[m] then log("HAZARD test mode '" .. m .. "' unknown, using off"); m = "off" end
    return m
end
function H.newRun()
    H.stop("new run")
    H.plan, H.used = {}, {}
    H.testMode = readTestMode()
    H.testIdx = 0
    if H.testMode ~= "off" then log("HAZARD test mode: " .. H.testMode); return end
    local waves = {}
    for w = H.FIRST_WAVE, H.LAST_WAVE do waves[#waves + 1] = w end
    for i = #waves, 2, -1 do local j = math.random(i); waves[i], waves[j] = waves[j], waves[i] end
    local n = math.random(H.MIN, H.MAX)
    local list = {}
    for i = 1, n do H.plan[waves[i]] = true; list[#list + 1] = waves[i] end
    table.sort(list)
    log("HAZARD plan for this run: waves " .. table.concat(list, ", "))
end
local function pick(isBoss)
    if H.testMode == "all" then
        H.testIdx = H.testIdx % #H.LIST + 1
        return H.LIST[H.testIdx]
    elseif H.testMode ~= "off" then return H.BY[H.testMode] end
    local pool = {}
    for _, d in ipairs(H.LIST) do
        -- (v11) a hazard that needs an asset the arena hasn't loaded is skipped (nothing is force-loaded any more)
        if not H.used[d.slug] and not (isBoss and d.noBoss) and not (d.needs and not valid(findObj(d.needs)))
           and not (d.needsFire and not H.realFire()) then pool[#pool + 1] = d end
    end
    if #pool == 0 then return nil end
    local d = pool[math.random(#pool)]
    H.used[d.slug] = true
    return d
end
-- called by main.lua every time a wave is counted (after its splash has been queued)
function H.onWave(w, isBoss)
    if w == 1 then
        H.newRun()
        local g = fxGen
        later(15000, function() if g == fxGen and env.inRun and env.inRun() then H.ensureFx("wave 1 + 15 s") end end)
        return
    end
    later(1500, function() if env.inRun and env.inRun() then H.ensureFx("wave " .. tostring(w)) end end)
    if H.active then H.stop("next wave") end
    local due = (H.testMode ~= "off" and w >= H.FIRST_WAVE) or H.plan[w]
    if not due then return end
    local d = pick(isBoss)
    if not d then return end
    local delay = isBoss and 6500 or 3200          -- after the wave / boss splash
    -- (v54) banner + this hazard's plate made ready in a frame of their own, well before the start
    later(1200, function()
        if H.cancelled or not env.inRun or not env.inRun() then return end
        safe("hazard prep", function()
            local b = buildBanner()
            local tx = texture(b.w, "hzb_" .. d.slug .. ".png")
            if tx and valid(b.frame) then b.frame:SetBrushFromTexture(tx, false) end
        end)
    end)
    later(delay, function()
        if H.cancelled or not env.inRun or not env.inRun() then return end
        H.start(d, w)
        if env.announce then env.announce(d) end
    end)
end

-------------------------------------------------------------------------------
-- portraits: freeze-frame hi-res screenshot (Saved\Screenshots\WindowsNoEditor\HighresScreenshotNNNNN.png)
-------------------------------------------------------------------------------
function H.shot(mult)
    -- (SBO port) SBO allows no console command from here (matchmaking_scan_test); Ctrl+I, a test key, is the only caller.
    log("HAZARD hi-res screenshot not available in SBO (Ctrl+I test key)")
end

-- (v23.2) pause / equipment menu: banner and overlays step aside while the game is paused
H.paused = false
function H.setPaused(p)
    if p == H.paused then return end
    H.paused = p
    if not p then H.unpausedAt = os.clock() end   -- (v45) the hazard tick holds 1.5 s after a pause, like main.lua's body loops
    if ban and valid(ban.w) then
        if p then ban.w:SetVisibility(1) elseif H.active then ban.w:SetVisibility(4) end
    end
    if ov and valid(ov.w) then ov.w:SetVisibility(p and 1 or 4) end
end

-- map change: every reference above dies with the old map
-- (hz117) tier abilities (main.lua): effects at a spot, a warning shimmer that switches itself off, a camera jolt
function H.fxAt(path, loc, scale) return niagara(path or H.BOOM_FX, loc, scale) end
function H.warnFx(loc, scale, ms)
    local comp = niagara(H.BLINK_FX, { X = loc.X, Y = loc.Y, Z = loc.Z + 10 }, scale or 2.0)
    if comp then local g = fxGen; later(ms or 1300, function() if g == fxGen then killComp(comp) end end) end
end
function H.shakeCam(k) shake(k or 0.3) end
-- (hz116) the arena's post-process volumes stream in with the arena: at the prewarm (Eve still in the corridor) none
-- were found (10-14 07:03: tint / boss mood had 1 target). Rescanned once behind the intro blackout.
function H.ppRescan()
    if ppCache and ppCache.ppv and #ppCache.ppv > 0 then return end
    if ppCache then ppCache.ppv = nil end
    ppScan("ppv")
    log("PREWARM post-process volumes (intro): " .. tostring(ppCache and ppCache.ppv and #ppCache.ppv))
end
-- (hz115) one expensive lookup per step, 400 ms apart, from the moment the run loops start (Eve still walking to the arena)
function H.prewarm()
    local g = runGen
    H.prewarmWait = 0
    local steps = {
        function() ppScan("ppv") end,
        function() ppScan("cam") end,
        function() H.shakeFind() end,                                    -- (v53) behind the loading screen
        function() nearLights({ "PointLightComponent", "SpotLightComponent", "RectLightComponent", "DirectionalLightComponent" }) end,
        function() nearLights(LIGHT_CLASSES) end,
        function() loadAny(H.BOOM_FX) end,
        function() loadAny(H.BLINK_FX) end,
    }
    local i = 0
    local function nxt()
        if g ~= runGen then return end
        i = i + 1
        if not steps[i] then log("PREWARM done: " .. tostring(ppCache and ppCache.ppv and #ppCache.ppv) .. " volumes, " .. tostring(ppCache and ppCache.cam and #ppCache.cam) .. " cameras"); return end
        -- (v2, 10-17) the game crashed inside prewarm 5 (an effect asset load) while the run map was still streaming in:
        -- the two asset loads now wait until wave 1 has been counted (map fully up), at most 60 s
        if i >= 6 and not ((rlWaveNow or 0) >= 1) and (H.prewarmWait or 0) < 60 then   -- (v53) 6: the shake step went in at 3
            H.prewarmWait = (H.prewarmWait or 0) + 1; i = i - 1
            ExecuteWithDelay(1000, function() ExecuteInGameThread(nxt) end); return
        end
        safe("prewarm " .. i, steps[i])
        ExecuteWithDelay(400, function() ExecuteInGameThread(nxt) end)
    end
    nxt()
end
-------------------------------------------------------------------------------
-- (v44, Schizo 10-23 13:29 "let's try #2 with a distortion effect strong enough and long enough to mask the spawn-ins")
-- WAVE-START DISTORTION: a screen-space mask over the whole arrival (hide -> gate teleport -> reveal at 0.5 s and 1.5 s):
-- flickering full-screen static (the Sensor Jam frames, own overlay slot) + strong colour fringing and film grain on the
-- player camera. Nothing is spawned in the world (no Niagara: every laptop arrival freeze was a world effect).
-- A wave arriving while a mask runs extends it. Restored on end, on pause, and on map change.
-------------------------------------------------------------------------------
H.WARP_MASK = false          -- (v44c, Schizo 13:47 "the wave start visual is not enough, we need a new angle - the puffs of smoke and boom worked better"): off; gate smoke bursts instead (H.gatePuff)
H.WARP_MS = 2100             -- ramp 0.12 s, hold, fade over the last 0.45 s
H.WARP_PEAK = 0.82           -- static opacity at full strength (+ up to 0.15 random flicker)
H.WARP_FRINGE, H.WARP_GRAIN = 5.0, 1.0
local warp = nil
local function warpRestore()
    local w = warp; warp = nil
    if not w then return end
    for _, e in ipairs(w.orig) do
        if valid(e.o) then safe("warp pp back", function()
            local s = e.o.PostProcessSettings
            s.SceneFringeIntensity = e.f or 0; s.bOverride_SceneFringeIntensity = e.fo or false
            s.GrainIntensity = e.gi or 0; s.bOverride_GrainIntensity = e.go or false
            s.GrainJitter = e.gj or 0; s.bOverride_GrainJitter = e.gjo or false
            if e.w then e.o.PostProcessBlendWeight = e.w end
        end) end
    end
    pcall(function() local im = ov and ov.img and ov.img.warp; if im and valid(im) then im:SetRenderOpacity(0) end end)
end
function H.warpStop() warpRestore() end
function H.warpMask(ms)
    if not H.WARP_MASK then return end
    ms = ms or H.WARP_MS
    local now = os.clock()
    if warp then warp.untilT = math.max(warp.untilT, now + ms / 1000); H.warpN = (H.warpN or 0) + 1; return end
    warp = { orig = {}, untilT = now + ms / 1000, t0 = now, f = 0 }
    H.warpN = (H.warpN or 0) + 1
    crumb("warp mask")
    for _, t in ipairs(ppTargets()) do
        if t.cam and t.s then
            local e = { o = t.o,
                fo = try(function() return t.s.bOverride_SceneFringeIntensity end), f = try(function() return t.s.SceneFringeIntensity end),
                go = try(function() return t.s.bOverride_GrainIntensity end), gi = try(function() return t.s.GrainIntensity end),
                gjo = try(function() return t.s.bOverride_GrainJitter end), gj = try(function() return t.s.GrainJitter end),
                w = try(function() return t.o.PostProcessBlendWeight end) }
            warp.orig[#warp.orig + 1] = e
            safe("warp pp", function()
                local s = t.o.PostProcessSettings
                s.bOverride_SceneFringeIntensity = true; s.SceneFringeIntensity = H.WARP_FRINGE
                s.bOverride_GrainIntensity = true; s.GrainIntensity = H.WARP_GRAIN
                s.bOverride_GrainJitter = true; s.GrainJitter = 1.0
                if (e.w or 1) < 1 then t.o.PostProcessBlendWeight = 1.0 end
            end)
        end
    end
    local w0 = warp
    local function step()
        local w = warp
        if not w or w ~= w0 then return end   -- a map change (H.forget) drops it
        if H.paused then warpRestore(); return end                     -- pause menu: the mask ends, the menu stays clean
        local t = os.clock(); local left, el = w.untilT - t, t - w.t0
        if left <= 0 then warpRestore(); return end
        w.f = w.f % 3 + 1
        local k = (el < 0.12) and (el / 0.12) or ((left < 0.45) and (left / 0.45) or 1)
        local okI = pcall(function() overlay("warp", "hazard_static" .. w.f .. ".png", k * (H.WARP_PEAK + 0.15 * math.random())) end)
        if not okI then warpRestore(); return end
        later(60, step)
    end
    step()
    if (H.warpLogged or 0) < 3 then H.warpLogged = (H.warpLogged or 0) + 1
        log(string.format("WARP MASK: %.1f s, static %.2f, fringe %.1f, grain %.1f, %d camera(s)", ms / 1000, H.WARP_PEAK, H.WARP_FRINGE, H.WARP_GRAIN, #warp.orig)) end
end

function H.forget()
    camGen = camGen + 1; rlBossCameraFrame = nil
    runGen = runGen + 1; banGen = banGen + 1
    H.active = nil; saved = nil; tinted = nil; mood = nil; warp = nil; H.camActor = nil; H.fires = {}; H.spawned = {}; ov = nil; ban = nil; tex = {}
    worldPawn, worldObj = nil, nil; nearCache = {}; ppCache = nil      -- (v27) never touch the old map's world / lights again
    H.moodPPV = nil                                                    -- (v51) the volumes belong to the old map
    fxGen = fxGen + 1
    mobMul = {}; eveMul = 1.0; eveGrav = nil; globalDil = 1.0; H.paused = false
end
function H.init(e)
    env = e
    log, try, valid, safe = e.log, e.try, e.valid, e.safe
    H.dir = e.dir
    local function key(k, label, fn)
        -- (lua70) test keys only work inside a Survival Protocol run (rlRunActive, main.lua); dead in story play
        RegisterKeyBind(k, { ModifierKey.CONTROL }, function()
            if not rlRunActive then return end
            ExecuteInGameThread(function() safe(label, fn) end)
        end)
    end
    key(Key.K, "hazard next", function()
        H.testIdx = H.testIdx % #H.LIST + 1
        H.start(H.LIST[H.testIdx], "test")
    end)
    key(Key.L, "hazard stop", function() H.stop("test key") end)
    key(Key.O, "hazard random", function() H.start(H.LIST[math.random(#H.LIST)], "test") end)
    key(Key.I, "portrait shot", function() H.shot(2) end)
    log(string.format("hazards v23 (file v63): %d hazards; Ctrl+K next / Ctrl+L stop / Ctrl+O random / Ctrl+I screenshot (hotkey audit 11-15: was Ctrl+Home / PgUp / PgDn / End)", #H.LIST))
end
function H.makeBossVolume()
    local p = getPawn()
    local cl = StaticFindObject("/Script/Engine.PostProcessVolume")
    if not (p and valid(cl)) then return nil end
    local v = spawnActor(cl, p:K2_GetActorLocation(), 0)
    if not (v and valid(v)) then return nil end
    v.bUnbound, v.bEnabled, v.BlendWeight, v.Priority = true, true, 1.0, 1000.0
    log("BOSS MOOD: created arena-wide post-process volume")
    return v
end
return H
