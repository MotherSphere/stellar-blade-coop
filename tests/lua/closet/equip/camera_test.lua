-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The studio camera and lights (closet/equip/camera.lua) over a fake BP_Studio_GameMenu_C: its TargetSplineProgress
-- and TargetCameraRotationYaw, two Spline_Root components (the PAN carrier) and the four RectLights of the probe log.
-- The keys' words zoom, turn and raise; Shift + I/J/K/L held pan and raise the carrier, followed by a 0.002 nudge; L3
-- toggles the camera mode on its press; the stick and the wheel move only in the mode; R3 is never read here; the light
-- presets cycle, the factor steps and both go to the file; forget puts SB's lights back. In the camera mode the right
-- stick turns and zooms, LT held + the right stick pans and raises, Square held + the right stick moves the light,
-- Square + LT/RT step the factor; LT and RT alone zoom nothing; the left stick moves nothing. A preset adds our point
-- lights around EVE; they go on stop and with the studio.
local run = dofile('tests/lua/closet/run.lua')
local Cam = require('closet.equip.camera')

local SCENE, RECT, CINE = {name = 'SceneComponent'}, {name = 'RectLightComponent'}, {name = 'CineCameraComponent'}
local POINT, MATH, SPOT = {name = 'PointLightComponent'}, {name = 'KismetMathLibrary'}, {name = 'SpotLightComponent'}
local SPLINE = {name = 'SplineComponent'}
function MATH:MakeTransform(l, r, sc) return {l = l, r = r, s = sc} end
for _, c in ipairs({SCENE, RECT, CINE, POINT, MATH, SPOT, SPLINE}) do
    c.type = function() return 'UObject' end
    c.IsValid = function() return true end
end
StaticFindObject = function(path)
    if path == Cam.SCENE then return SCENE end
    if path == Cam.RECT then return RECT end
    if path == Cam.CINE then return CINE end
    if path == Cam.POINT then return POINT end
    if path == Cam.MATH then return MATH end
    if path == Cam.SPOT then return SPOT end
    if path == Cam.SPLINE_CLASS then return SPLINE end
end
FName = function(s) return s end

local function obj(name, fields)
    local o = fields or {}
    o.type = function() return 'UObject' end
    o.IsValid = function() return true end
    o.GetFullName = function() return 'Class ' .. name end
    o.GetFName = function() return name end
    return o
end
local function root(name, z)
    local c = obj(name, {RelativeLocation = {X = -31, Y = 15.5, Z = z}})
    function c:K2_SetRelativeLocation(v) self.RelativeLocation = {X = v.X, Y = v.Y, Z = v.Z} end
    return c
end
local function light(name, i, col)
    local c = obj(name, {Intensity = i, LightColor = {R = col[1], G = col[2], B = col[3], A = 255}})
    function c:SetIntensity(v) self.Intensity = v end
    function c:K2_AttachToComponent(parent, socket, l, r, sc, weld)
        self.parent, self.rules = parent, {l, r, sc, weld}
    end
    function c:SetLightColor(v, srgb)
        self.srgb = srgb
        self.LightColor = {R = math.floor(v.R * 255 + 0.5), G = math.floor(v.G * 255 + 0.5),
            B = math.floor(v.B * 255 + 0.5), A = 255}
    end
    return c
end
-- The studio as the probe log read it.
local function studio()
    local a = obj('BP_Studio_GameMenu_2', {TargetSplineProgress = 0, TargetCameraRotationYaw = 0})
    a.roots = {root('Spline_Root', 559), root('Ch_Light_Root', 559)}
    a.lights = {light('CH_Hair_RectLight', 15, {255, 255, 255}), light('Hair_RectLight_Right', 10, {255, 255, 255}),
        light('Hair_Rim_RectLight_Left', 5, {255, 222, 199}), light('Hair_Rim_RectLight_Right', 5, {255, 222, 199}),
        light('Other_RectLight', 3, {1, 2, 3})}
    -- Two of SB's body spot lights and a background one.
    a.spots = {light('Ch_Fill_SpotLight', 400, {203, 222, 255}), light('Ch_Main_SpotLight', 30, {255, 255, 255}),
        light('BG_Light', 300, {184, 202, 255})}
    a.splines = {} -- Spline_Eve components (none unless a check adds one).
    function a:GetComponentsByTag(cls, tag)
        if cls == SPLINE then assert(tag == Cam.SPLINE, 'Spline_Eve'); return self.splines end
        assert(cls == SCENE and tag == 'Spline_Root', 'the Spline_Root scene components')
        return self.roots
    end
    -- The CineCamera at (1, 2, 3) facing +X, FieldOfView 29.86 (closet/thumbs.lua's shot).
    a.camera = obj('CineCamera', {FieldOfView = 29.86, Filmback = {SensorWidth = 24, SensorHeight = 13.5}})
    function a.camera:K2_GetComponentLocation() return {X = 1, Y = 2, Z = 3} end
    function a.camera:GetForwardVector() return {X = 1, Y = 0, Z = 0} end
    function a.camera:K2_GetComponentRotation() return {Pitch = -3, Yaw = 0, Roll = 0.5} end
    -- Our point lights in a.added, each call in .calls; our light pivots (SceneComponents) in a.pivots.
    a.added, a.destroyed, a.pivots = {}, 0, {}
    function a:AddComponentByClass(cls, manual, t, deferred)
        assert(manual == false and deferred == true, 'deferred')
        if cls == SCENE then
            local pv = obj('SceneComponent', {RelativeLocation = {X = 0, Y = 0, Z = 0},
                RelativeRotation = {Pitch = 0, Yaw = 0, Roll = 0}})
            function pv:K2_SetRelativeLocation(v) self.RelativeLocation = {X = v.X, Y = v.Y, Z = v.Z} end
            function pv:K2_SetRelativeRotation(v) self.RelativeRotation = {Pitch = v.Pitch, Yaw = v.Yaw, Roll = v.Roll} end
            function pv:K2_DestroyComponent(owner) assert(owner == a); self.gone = true end
            self.pivots[#self.pivots + 1] = pv
            return pv
        end
        assert(cls == POINT, 'a point light')
        local c = obj('PointLight', {calls = {}})
        for _, k in ipairs({'SetMobility', 'SetIntensityUnits', 'SetIntensity', 'SetSourceRadius', 'SetCastShadows',
                'SetAttenuationRadius'}) do
            c[k] = function(self, v) self.calls[#self.calls + 1] = k; self[k .. '_v'] = v end
        end
        function c:SetLightColor(v) self.colour = v end
        function c:K2_SetRelativeLocation(v) self.at = v end
        function c:K2_AttachToComponent(parent, socket, l, r, sc) self.parent, self.rules = parent, {l, r, sc} end
        function c:K2_DestroyComponent(owner) assert(owner == a); a.destroyed = a.destroyed + 1; self.gone = true end
        self.added[#self.added + 1] = c
        return c
    end
    function a:FinishAddComponent(c)
        c.finished = true
        if c.calls then c.calls[#c.calls + 1] = 'FinishAddComponent' end
    end
    function a:K2_GetComponentsByClass(cls)
        if cls == CINE then return {self.camera} end
        if cls == SPOT then return self.spots end
        assert(cls == RECT, 'the rect lights')
        return self.lights
    end
    return a
end

local function make()
    local s = {bits = 0, levels = {0, 0, 0, 0, 0, 0}, keys = nil, wheel = 0, logs = {}, saved = nil, at = {0, 0}}
    s.actor = studio()
    s.cam = Cam.new({studio = function() return s.actor end, log = function(m) s.logs[#s.logs + 1] = m end,
        store = {save = function(line) s.saved = line; return true end, load = function() return s.file end,
            clear = function() s.saved = 'cleared' end},
        pad_bits = function() return s.bits end, pad_levels = function() return table.unpack(s.levels) end,
        held_keys = function() return s.keys end,
        mouse_wheel = function() local n = s.wheel; s.wheel = 0; return n end,
        pointer = function() return s.at[1], s.at[2] end})
    return s.cam, s
end
local function zoom(s) return s.actor.TargetSplineProgress end
local function yaw(s) return s.actor.TargetCameraRotationYaw end
local function pan(s) return s.actor.roots[1].RelativeLocation.Y - 15.5 end
local function height(s) return s.actor.roots[1].RelativeLocation.Z - 559 end
local function near(a, b, why) ok(math.abs(a - b) < 1e-6, (why or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b)) end
-- The pad's mapping in the camera mode, logged at the first mode on (Schizo 3 Dec 2026: 'LT + right stick pans').
local MAP = 'camera: the pad in the camera mode (Schizo 3 Dec 2026): the right stick turns (X) and zooms (Y); ' ..
    'LT held + the right stick pans (X) and raises (Y); Square held + the right stick moves the light; ' ..
    'Square held + LT or RT steps the brightness'

return run('camera', {
    -- Body() names the studio's Mesh_Body (MeshBody) for Make preview's guide; nil with no studio or no body.
    body_is_the_studios_mesh_body = function()
        local cam, s = make()
        eq(cam.body(), nil, 'no MeshBody')
        local m = obj('Mesh_Body')
        s.actor.MeshBody = m
        eq(cam.body(), m)
        s.actor = nil
        eq(cam.body(), nil, 'no studio')
    end,
    keys_move_zoom_and_yaw = function()
        local cam, s = make()
        eq(cam.word('cam_left'), true) near(yaw(s), -10)
        cam.word('cam_right') cam.word('cam_right') near(yaw(s), 10)
        cam.word('cam_in') near(zoom(s), 0.1)
        for _ = 1, 15 do cam.word('cam_in') end
        near(zoom(s), 1, 'clamped at 1')
        for _ = 1, 15 do cam.word('cam_out') end
        near(zoom(s), 0, 'clamped at 0')
        cam.word('cam_up') near(height(s), Cam.MOVE, 'I raises the carrier')
        cam.word('cam_down') cam.word('cam_down') near(height(s), -Cam.MOVE)
        eq(cam.word('nonsense'), false)
    end,
    shift_ijkl_pans_the_carrier = function()
        local cam, s = make()
        s.keys = 4 + 8 -- Shift + I
        cam.tick(0.1)
        near(height(s), Cam.SLIDE * 0.1, 'Shift+I held one tick')
        near(s.actor.roots[2].RelativeLocation.Z - 559, Cam.SLIDE * 0.1, 'every Spline_Root component')
        near(zoom(s), 0.002, 'the nudge')
        s.keys = 0
        cam.tick(0.1)
        near(zoom(s), 0, 'and back')
        s.keys = 4 + 64 -- Shift + L
        cam.tick(0.1)
        near(pan(s), Cam.SLIDE * 0.1, 'Shift+L pans')
        s.keys = 0; cam.tick(0.1)
        -- A word with Shift held (UE4SS may call the plain bind too) moves nothing.
        s.keys = 4
        cam.word('cam_up') near(height(s), Cam.SLIDE * 0.1)
        -- NUDGE no: TargetSplineProgress stays.
        local was = Cam.NUDGE
        Cam.NUDGE = false
        local cam2, s2 = make()
        s2.keys = 4 + 8
        cam2.tick(0.1)
        near(height(s2), Cam.SLIDE * 0.1) near(zoom(s2), 0, 'no nudge')
        Cam.NUDGE = was
    end,
    l3_toggles_on_press_only = function()
        local cam, s = make()
        local got = {}
        for _, b in ipairs({2, 2, 0, 2}) do s.bits = b; cam.tick(0.1); got[#got + 1] = cam.mode() end
        same(got, {true, true, true, false})
    end,
    r3_is_not_read_here = function()
        local cam, s = make()
        cam.toggle()
        cam.word('cam_in') cam.word('cam_left') cam.word('cam_up')
        s.bits = 0; cam.tick(0.1)
        s.bits = 4; cam.tick(0.1)
        near(zoom(s), 0.1) near(yaw(s), -10) near(height(s), Cam.MOVE)
        eq(cam.mode(), true)
    end,
    -- Schizo 3 Dec 2026 ('LT + right stick pans'): in the camera mode the right stick alone turns (X, TURN degrees a
    -- second: the yaw of J/L and the right drag) and zooms (Y, up in, ZRATE a second from the live value); LT held +
    -- the right stick pans (X) and raises (Y) at SLIDE cm/s and turns or zooms nothing. Outside the mode (not a region
    -- page) the right stick moves nothing of ours (SB's own right stick turn and zoom paused natively by the page).
    the_right_stick_turns_and_zooms_lt_held_pans = function()
        local cam, s = make()
        s.levels = {1, 1, 0, 0, 0, 0} -- The right stick (closet/native.lua's 1st and 2nd levels).
        for _ = 1, 10 do cam.tick(0.1) end
        near(pan(s), 0, 'mode off') near(height(s), 0) near(yaw(s), 0) near(zoom(s), 0)
        cam.toggle()
        s.levels = {1, 0, 0, 0, 0, 0}
        cam.tick(0.1) near(yaw(s), Cam.TURN * 0.1, 'X turns') near(zoom(s), 0) near(pan(s), 0, 'no pan')
        s.levels = {-1, 0, 0, 0, 0, 0}
        cam.tick(0.1) near(yaw(s), 0, 'X left turns back, as J')
        s.actor.TargetSplineProgress = 0.5
        s.levels = {0, 1, 0, 0, 0, 0}
        cam.tick(0.1) near(zoom(s), 0.5 + Cam.ZRATE * 0.1, 'Y up zooms in from the live value')
        near(height(s), 0, 'no raise') near(yaw(s), 0)
        s.levels = {0, -1, 0, 0, 0, 0}
        cam.tick(0.1) cam.tick(0.1) near(zoom(s), 0.5 - Cam.ZRATE * 0.1, 'Y down zooms out')
        local y, z = yaw(s), zoom(s)
        s.levels = {1, 0, 1, 0, 0, 0} -- LT held.
        for _ = 1, 10 do cam.tick(0.1) end
        near(pan(s), Cam.SLIDE * 1, 'LT + X pans SLIDE cm/s at full stick')
        near(yaw(s), y, 'LT + X turns nothing') near(zoom(s), z, 'LT + the stick zooms nothing')
        s.levels = {0, 1, 1, 0, 0, 0}
        cam.tick(0.1)
        near(height(s), Cam.SLIDE * 0.1, 'LT + Y up raises')
        s.levels = {0, 0, 1, 0, 0, 0}
        for _ = 1, 3 do cam.tick(0.1) end -- The pan's nudge (NUDGE_BY for NUDGE_T) put back.
        near(zoom(s), z, 'LT + Y zooms nothing') near(yaw(s), y)
        s.levels = {1, 1, 0, 0, 0, 0}
        cam.tick(0.1)
        near(pan(s), Cam.SLIDE * 1, 'LT let go: no pan') near(yaw(s), y + Cam.TURN * 0.1, 'it turns again')
    end,
    -- LT and RT alone no longer zoom in the camera mode (the right stick's Y zooms; LT is the pan modifier).
    triggers_alone_zoom_nothing_in_camera_mode = function()
        local cam, s = make()
        cam.toggle()
        s.actor.TargetSplineProgress = 0.5
        s.levels = {0, 0, 0, 1, 0, 0}
        for _ = 1, 5 do cam.tick(0.1) end
        near(zoom(s), 0.5, 'RT alone') near(yaw(s), 0) near(pan(s), 0) near(height(s), 0)
        s.levels = {0, 0, 1, 0, 0, 0}
        for _ = 1, 5 do cam.tick(0.1) end
        near(zoom(s), 0.5, 'LT alone') near(yaw(s), 0) near(pan(s), 0) near(height(s), 0)
        s.levels = {0, 0, 1, 1, 0, 0}
        for _ = 1, 5 do cam.tick(0.1) end
        near(zoom(s), 0.5, 'both') near(pan(s), 0)
        local _, f = cam.light() eq(f, 1, 'no factor step without Square')
    end,
    -- The left stick walks SB's list (the closet's hold cannot stop that): never read here, alone, with LT
    -- held or with Square held.
    the_left_stick_moves_nothing_of_ours = function()
        local cam, s = make()
        cam.toggle()
        for _, l in ipairs({{0, 0, 0, 0, 1, 1}, {0, 0, 1, 0, -1, 1}, {0, 0, 0, 0, 1, -1}}) do
            s.levels = l
            for _ = 1, 5 do cam.tick(0.1) end
        end
        s.bits = 1
        s.levels = {0, 0, 0, 0, 1, 1}
        for _ = 1, 5 do cam.tick(0.1) end
        near(pan(s), 0) near(height(s), 0) near(yaw(s), 0) near(zoom(s), 0)
        local _, _, spin, lift = cam.light()
        near(spin, 0, 'the light stays') near(lift, 0)
    end,
    -- DEAD of each stick axis and trigger: a stick inside it moves nothing (alone, with LT held, with Square held); an
    -- LT pulled from rest only into it is not held (the stick turns: held past PRESS, let go under RELEASE as the
    -- factor's press); past it the rest is rescaled to 0..1.
    the_dead_zone_holds_for_each = function()
        local cam, s = make()
        cam.toggle()
        local d = Cam.DEAD
        for _, l in ipairs({{d, d, 0, 0, 0, 0}, {-d, -d, 0, 0, 0, 0}, {d, d, 1, 0, 0, 0}, {d, -d, 1, 0, 0, 0}}) do
            s.levels = l
            for _ = 1, 5 do cam.tick(0.1) end
        end
        s.bits = 1
        for _ = 1, 5 do cam.tick(0.1) end
        s.bits = 0
        near(pan(s), 0) near(height(s), 0) near(yaw(s), 0) near(zoom(s), 0)
        local _, _, spin, lift = cam.light()
        near(spin, 0, 'Square + a stick in DEAD: the light stays') near(lift, 0)
        s.levels = {0, 0, 0, 0, 0, 0}; cam.tick(0.1) -- LT let go.
        s.levels = {1, 0, d, 0, 0, 0}
        cam.tick(0.1) near(yaw(s), Cam.TURN * 0.1, 'LT in DEAD is not held: the stick turns') near(pan(s), 0)
        s.levels = {0, 0, 0, 0, 0, 0}; cam.tick(0.1)
        local x = d + (1 - d) / 2
        s.levels = {x, 0, 0, 0, 0, 0}
        cam.tick(0.1) near(yaw(s), Cam.TURN * 0.1 * 1.5, 'past DEAD: rescaled (half way: half the rate)')
        s.levels = {0, 0, 0, 0, 0, 0}; cam.tick(0.1)
        s.levels = {x, -x, 1, 0, 0, 0}
        cam.tick(0.1) near(pan(s), Cam.SLIDE * 0.05, 'LT + half way pans half') near(height(s), -Cam.SLIDE * 0.05)
    end,
    -- Square wins over LT: Square held + LT held + the right stick moves the light (LT's press with Square steps the
    -- factor down once); no pan, no turn, no zoom.
    square_with_lt_held_moves_the_light = function()
        local cam, s = make()
        cam.toggle()
        s.bits, s.levels = 1, {1, 1, 1, 0, 0, 0}
        cam.tick(0.1)
        local _, f, spin, lift = cam.light()
        near(spin, Cam.SPIN_RATE * 0.1, 'X turns the light') near(lift, Cam.LIFT_RATE * 0.1, 'Y raises it')
        eq(f, 0.5, "LT's press with Square: one step down")
        near(pan(s), 0, 'no pan') near(height(s), 0) near(yaw(s), 0, 'no turn') near(zoom(s), 0, 'no zoom')
        cam.tick(0.1)
        _, f, spin = cam.light()
        near(spin, Cam.SPIN_RATE * 0.2, 'held: on') eq(f, 0.5, 'one step for one press') near(pan(s), 0)
    end,
    -- The first mode on logs the pad's mapping, once (one camera a Lua load).
    the_mapping_is_logged_once = function()
        local cam, s = make()
        cam.tick(0.1)
        same(s.logs, {}, 'not before the mode')
        cam.toggle()
        same(s.logs, {MAP}, 'at the first mode on')
        cam.toggle() cam.toggle()
        same(s.logs, {MAP}, 'once')
    end,
    -- The game check of 6b1fa8d: 1.5 s of Shift+J pushed EVE to the screen's edge. A tenth of the frame a second now,
    -- the offset within PAN either way.
    pan_is_slow_and_clamped = function()
        ok(Cam.SLIDE <= 25, 'SLIDE ' .. Cam.SLIDE) ok(Cam.PAN <= 50, 'PAN ' .. Cam.PAN)
        local cam, s = make()
        s.keys = 4 + 16 -- Shift + J
        for _ = 1, 15 do cam.tick(0.1) end
        near(pan(s), -Cam.SLIDE * 1.5, '1.5 s of Shift+J')
        for _ = 1, 100 do cam.tick(0.1) end
        near(pan(s), -Cam.PAN, 'clamped')
        cam.toggle()
        s.keys, s.levels = 0, {0, 1, 1, 0, 0, 0} -- LT held + the right stick up.
        for _ = 1, 100 do cam.tick(0.1) end
        near(height(s), Cam.PAN, 'the height too')
    end,
    -- With Square (pad X, bit 1) held the press of LT or RT steps the factor (they zoom nothing: the right stick's Y
    -- zooms).
    square_and_a_trigger_step_the_light = function()
        local cam, s = make()
        s.levels = {0, 0, 0, 1, 0, 0}
        cam.tick(0.1) near(zoom(s), 0, "mode off: SB's page keys")
        cam.toggle()
        s.actor.TargetSplineProgress = 0.5
        s.levels = {0, 0, 0, 0, 0, 0}; cam.tick(0.1)
        local _, f = cam.light() eq(f, 1, 'no factor step without Square')
        local z = zoom(s)
        s.bits, s.levels = 1, {0, 0, 0, 0, 0, 0}; cam.tick(0.1)
        s.levels = {0, 0, 0, 1, 0, 0}; cam.tick(0.1) cam.tick(0.1)
        _, f = cam.light() eq(f, 2, 'Square + RT: one step a press')
        s.levels = {0, 0, 1, 0, 0, 0}; cam.tick(0.1)
        _, f = cam.light() eq(f, 1, 'Square + LT')
        near(zoom(s), z, 'no zoom while Square is held')
    end,
    -- A trigger held across many frames (144 fps) steps once; Square's first hold in a mode session logs once.
    square_steps_once_a_press_at_any_frame_rate = function()
        local cam, s = make()
        cam.toggle()
        s.bits = 1
        for _ = 1, 30 do cam.tick(1 / 144) end
        same(s.logs, {MAP, 'camera: Square held'}, 'logged once')
        s.levels = {0, 0, 0, 1, 0, 0}
        for _ = 1, 144 do cam.tick(1 / 144) end
        local _, f = cam.light() eq(f, 2, 'one step for one held press')
        s.levels = {0, 0, 0, 0, 0, 0}; cam.tick(1 / 144)
        s.levels = {0, 0, 0, 1, 0, 0}; cam.tick(1 / 144)
        _, f = cam.light() eq(f, 4, 'the next press steps again')
        same(s.logs, {MAP, 'camera: Square held', 'camera: brightness 2', 'camera: brightness 4'})
        cam.toggle() cam.toggle() cam.tick(1 / 144)
        eq(s.logs[#s.logs], 'camera: Square held', 'logged again in the next session')
    end,
    -- A slow trigger pull that wavers between the dead zone and 0.3 steps once: pressed above 0.3, let go below 0.15.
    a_wavering_trigger_steps_once = function()
        local cam, s = make()
        cam.toggle()
        s.bits = 1
        for _, v in ipairs({0.1, 0.25, 0.31, 0.22, 0.35, 0.18, 0.5, 0.2, 0.9}) do
            s.levels = {0, 0, 0, v, 0, 0}; cam.tick(1 / 144)
        end
        local _, f = cam.light() eq(f, 2, 'one step for one slow press')
        s.levels = {0, 0, 0, 0.1, 0, 0}; cam.tick(1 / 144)
        s.levels = {0, 0, 0, 0.31, 0, 0}; cam.tick(1 / 144)
        _, f = cam.light() eq(f, 4, 'let go below 0.15, then pressed again')
    end,
    -- The factor scales SB's body spot lights too (they light her body), near dark to strongly lit in 8 steps.
    brightness_scales_sbs_body_lights = function()
        local cam, s = make()
        local sp = s.actor.spots
        cam.toggle()
        eq(cam.light(), 'game', 'game: hair lights not dimmed')
        for _ = 1, 10 do cam.word('light_down') end
        local _, f = cam.light() eq(f, Cam.LEVELS[1])
        ok(f <= 0.05, 'near dark')
        near(sp[1].Intensity, 400 * f) near(sp[2].Intensity, 30 * f)
        eq(sp[3].Intensity, 300, 'the background light untouched')
        near(s.actor.lights[1].Intensity, 15 * f, "game: SB's hair lights along")
        for _ = 1, 8 do cam.word('light_up') end
        _, f = cam.light() eq(f, Cam.LEVELS[#Cam.LEVELS], '8 steps from near dark to the top')
        ok(f >= 4, 'strongly lit') near(sp[1].Intensity, 400 * f)
        eq(s.logs[1], MAP, 'the mode on') eq(s.logs[2], 'camera: brightness 0.5')
        eq(#s.logs, 14, 'one line a change, none at the ends')
        cam.stop()
        near(sp[1].Intensity, 400, "stop: SB's values back") near(sp[2].Intensity, 30)
    end,
    -- The reset goes back to the carrier's base read when the camera mode starts (SB may move the carrier before it)
    -- and re-poses by the nudge, with or without an offset of ours.
    reset_restores_the_base_of_the_mode_start = function()
        local cam, s = make()
        cam.tick(0.1) -- The studio read: base Y 15.5.
        s.actor.roots[1].RelativeLocation = {X = -31, Y = 40, Z = 600} -- SB moved its carrier.
        cam.toggle()
        s.levels = {1, 0, 1, 0, 0, 0} -- LT held + the right stick.
        for _ = 1, 5 do cam.tick(0.1) end
        near(s.actor.roots[1].RelativeLocation.Y, 40 + Cam.SLIDE * 0.5, 'panned from the live base')
        s.levels = {0, 0, 0, 0, 0, 0}
        cam.tick(0.1)
        s.actor.TargetSplineProgress = 0
        cam.reset()
        same(s.actor.roots[1].RelativeLocation, {X = -31, Y = 40, Z = 600}, 'back on the base')
        near(zoom(s), Cam.NUDGE_BY, 're-posed by the nudge')
        cam.tick(0.1) near(zoom(s), 0)
        cam.reset() near(zoom(s), Cam.NUDGE_BY, 'a reset with no offset nudges too')
    end,
    -- A reset from a key runs in the same frame as the page's tick: the carrier stays on its base and the nudge stays on
    -- for NUDGE_T, so SB's studio re-poses the camera after the reset.
    pan_reset_tick_leaves_the_carrier_on_its_base = function()
        local cam, s = make()
        cam.toggle()
        s.levels = {1, 0.5, 1, 0, 0, 0} -- LT held + the right stick.
        for _ = 1, 5 do cam.tick(0.016) end
        ok(pan(s) > 0 and height(s) > 0, 'panned')
        s.levels = {0, 0, 0, 0, 0, 0}
        for _ = 1, 10 do cam.tick(0.016) end
        near(zoom(s), 0, 'the pan nudge put back')
        cam.reset()
        cam.tick(0.016)
        near(pan(s), 0, 'pan back') near(height(s), 0, 'height back')
        near(zoom(s), Cam.NUDGE_BY, 'still nudged after the frame tick')
        for _ = 1, 3 do cam.tick(0.016) end
        near(pan(s), 0) near(zoom(s), Cam.NUDGE_BY, 'nudged for NUDGE_T')
        for _ = 1, 5 do cam.tick(0.016) end
        near(zoom(s), 0, 'then put back') near(pan(s), 0) near(height(s), 0)
    end,
    -- SB's studio tick re-poses the camera only while |TargetSplineProgress - LastSplineProgress| > 0.001 and sets Last
    -- to Target under a 0.01 gap [V Ghidra FUN_1424c3960]. A held stick ticked each frame re-poses on each frame and
    -- pans SLIDE cm a second at full, at any frame rate.
    held_stick_re_poses_on_each_frame = function()
        for _, fps in ipairs({60, 144}) do
            local cam, s = make()
            cam.toggle()
            s.levels = {1, 0, 1, 0, 0, 0} -- LT held + the right stick.
            local last, posed, frames = 0, 0, 0
            for _ = 1, fps do
                cam.tick(1 / fps)
                local t = zoom(s)
                if math.abs(t - last) > 0.001 then last = t; posed = posed + 1 end
                frames = frames + 1
            end
            eq(posed, frames, fps .. ' fps: a re-pose on each frame')
            ok(math.abs(pan(s) - Cam.SLIDE) < 1e-6, fps .. ' fps: ' .. pan(s) .. ' cm in 1 s')
        end
    end,
    -- Each preset other than game is its own set of our lights: distinct places, colours or strengths, in the old
    -- closet's tested range.
    the_presets_are_distinct = function()
        local seen = {}
        for _, p in ipairs({'studio', 'warm', 'cool', 'rim'}) do
            local defs = Cam.ADDED[p]
            ok(#defs >= 2, p .. ': two lights or more')
            local sig = {}
            for _, d in ipairs(defs) do
                ok(d[3] >= 8 and d[3] <= 40, p .. ': candelas in 8..40')
                sig[#sig + 1] = d[1] .. table.concat(d[2], ',') .. d[3]
            end
            sig = table.concat(sig, ';')
            ok(not seen[sig], p .. ': distinct') seen[sig] = true
        end
        eq(#Cam.ADDED.game, 0, "game: SB's own")
    end,
    -- The old closet's presets (closet/ui/lights.lua): point lights of our own on the studio around EVE, SB's hair
    -- lights scaled along; a preset change makes them again, a step sets their intensity, stop takes them off.
    our_lights_light_the_whole_body = function()
        local cam, s = make()
        s.file = 'studio\t1'
        cam.tick(0.1) -- studio: a key, a fill and a rim.
        local a = s.actor
        eq(#a.added, 3, 'three lights')
        local key = a.added[1]
        same(key.calls, {'SetMobility', 'SetIntensityUnits', 'SetIntensity', 'SetSourceRadius', 'SetCastShadows',
            'FinishAddComponent', 'SetAttenuationRadius'}, 'Movable before the setters, the radius once registered')
        eq(key.SetMobility_v, 2) eq(key.SetIntensityUnits_v, 1) eq(key.SetIntensity_v, 40) eq(key.finished, true)
        -- On the light pivot in SB's frame at yaw 0 (the camera on -X): the key 120 cm toward the camera, 100 cm left,
        -- 40 cm up; the fill right; the rim behind her.
        eq(key.parent, a.pivots[1], 'on our pivot') same(key.rules, {0, 0, 0}, 'KeepRelative')
        same(key.at, {X = -120, Y = -100, Z = 40})
        near(a.added[2].at.Y, 130, 'the fill right')
        near(a.added[3].at.X, 90, 'the rim behind her')
        cam.toggle()
        cam.word('light_up') eq(key.SetIntensity_v, 80, 'the factor on ours')
        near(a.lights[1].Intensity, 15 * Cam.DIM * 2, "SB's hair lights dimmed along")
        cam.word('light_next') -- warm: made again.
        eq(a.destroyed, 3) eq(#a.added, 5)
        same(a.added[4].colour, {R = 1, G = 0.72, B = 0.45, A = 1})
        cam.word('light_next') cam.word('light_next') -- cool, then rim: two back lights past her.
        near(a.added[#a.added - 2].at.X, 90, 'a rim past her')
        near(a.added[#a.added - 1].at.Y, 80, 'the other rim right')
        cam.word('light_next') -- game: none.
        eq(a.destroyed, 10) for _, c in ipairs(a.added) do eq(c.gone, true) end
        cam.word('light_next')
        local n = #a.added
        cam.stop()
        eq(a.destroyed, 13, 'stop takes ours off') eq(#a.added, n)
        cam.tick(0.1)
        eq(#a.added, n + 3, 'on again at the next tick')
        -- A new studio (a map change): ours on the old one are dropped with no call.
        local was = a.destroyed
        s.actor = studio()
        s.actor.GetFullName = function() return 'BP_Studio_GameMenu_C /Game/Other.Level:BP_Studio_GameMenu_3' end
        cam.tick(0.1)
        eq(a.destroyed, was, 'no call on the old studio') eq(#s.actor.added, 3)
        same(s.logs, {MAP, 'camera: brightness 2'})
    end,
    -- Measured in game (about 3.8 KB of garbage a closet pass idle on the grid): an idle tick on the same studio
    -- reads no full name and allocates next to nothing (no function made a tick).
    an_idle_tick_allocates_next_to_nothing = function()
        local cam, s = make()
        cam.tick(0.016)
        local names = 0
        local full = s.actor.GetFullName
        s.actor.GetFullName = function(...) names = names + 1; return full(...) end
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 1000 do cam.tick(0.016) end
        local kb = collectgarbage('count') - before
        collectgarbage('restart')
        eq(names, 0, 'no full name read on the same studio')
        ok(kb < 20, ('1000 idle ticks allocated %.2f KB'):format(kb))
    end,
    -- Measured in game (f_cam 0.5-0.6 KB a pass idle on a region page): top may be a function, asked only for a
    -- left press or a wheel notch; its answer decides as a boolean top does.
    a_top_function_is_asked_only_for_a_left_press_or_the_wheel = function()
        local cam, s = make()
        local asks, answer = 0, true
        local function top() asks = asks + 1; return answer end
        for _ = 1, 10 do cam.tick(0.016, top) end
        eq(asks, 0, 'idle: not asked')
        s.wheel = 1; cam.tick(0.016, top)
        eq(asks, 1, 'a wheel notch asks it') near(zoom(s), Cam.ZOOM, 'top: the wheel zooms')
        answer = false
        s.wheel = 1; cam.tick(0.016, top)
        eq(asks, 2) near(zoom(s), Cam.ZOOM, 'not top: no zoom')
        s.keys = 512; s.at = {100, 100}; cam.tick(0.016, top)
        eq(asks, 3, 'the left button held asks it')
        s.at = {300, 100}; cam.tick(0.016, top)
        eq(pan(s), 0, 'not top: no drag')
        answer = true
        s.keys = 0; cam.tick(0.016, top)
        s.keys = 512; s.at = {100, 100}; cam.tick(0.016, top)
        s.at = {100 + Cam.DRAG + 50, 100}; cam.tick(0.016, top)
        ok(pan(s) ~= 0, 'top: a left drag pans')
    end,
    -- SB moved the studio itself (its Rotate and Zoom, its list): our steps go from the live values.
    steps_go_from_the_live_values = function()
        local cam, s = make()
        s.actor.TargetCameraRotationYaw = 90
        cam.word('cam_left') near(yaw(s), 80, 'J from 90')
        s.actor.TargetSplineProgress = 0.5
        cam.word('cam_in') near(zoom(s), 0.6, 'U from 0.5')
        s.actor.TargetSplineProgress = 0.95
        cam.word('cam_in') near(zoom(s), 1, 'clamped')
        cam.toggle()
        s.actor.TargetSplineProgress = 0.3
        s.wheel = -1; cam.tick(0.1) near(zoom(s), 0.2, 'the wheel too')
        -- A carrier move nudges from the live value and puts that value back.
        s.actor.TargetSplineProgress = 0.4
        s.keys = 4 + 8; cam.tick(0.1)
        near(zoom(s), 0.402, 'the nudge from the live value')
        s.keys = 0; cam.tick(0.1)
        near(zoom(s), 0.4, 'the saved value back')
        -- A zoom step while nudged goes from the saved value.
        s.keys = 4 + 8; cam.tick(0.1)
        s.keys = 0
        cam.word('cam_out') cam.tick(0.1)
        near(zoom(s), 0.3, 'from the saved 0.4')
        cam.reset() cam.tick(0.1)
        near(yaw(s), 0) near(zoom(s), 0, 'reset writes 0 and 0')
    end,
    lights_cycle_and_step = function()
        local cam, s = make()
        cam.toggle()
        local got = {}
        for _ = 1, 5 do cam.word('light_next'); got[#got + 1] = cam.light() end
        same(got, {'studio', 'warm', 'cool', 'rim', 'game'})
        cam.word('light_prev') cam.word('light_prev') eq(cam.light(), 'cool')
        cam.word('light_next') eq(cam.light(), 'rim')
        local _, f = cam.light() eq(f, 1)
        cam.word('light_up') _, f = cam.light() eq(f, 2)
        for _ = 1, 10 do cam.word('light_up') end
        _, f = cam.light() eq(f, 8)
        for _ = 1, 20 do cam.word('light_down') end
        _, f = cam.light() eq(f, 0.03)
        -- Rim: SB's rim lights kept, the others dimmed, times the factor.
        near(s.actor.lights[3].Intensity, 5 * 0.03) near(s.actor.lights[1].Intensity, 15 * Cam.DIM * 0.03)
        eq(s.actor.lights[5].Intensity, 3, 'another light untouched')
    end,
    the_presets_set_the_four_lights = function()
        local cam, s = make()
        s.file = 'studio\t1'
        cam.tick(0.1) -- studio: SB's hair lights dimmed so ours light her.
        near(s.actor.lights[1].Intensity, 15 * Cam.DIM) near(s.actor.lights[3].Intensity, 5 * Cam.DIM)
        ok(Cam.DIM <= 0.5, 'dimmed to half or less')
        same(s.actor.lights[3].LightColor, {R = 255, G = 255, B = 255, A = 255}, 'white')
        cam.toggle()
        cam.word('light_next') -- warm
        near(s.actor.lights[1].Intensity, 15 * Cam.DIM)
        same(s.actor.lights[2].LightColor, {R = 255, G = 200, B = 150, A = 255})
        eq(s.actor.lights[2].srgb, false, 'the bytes as given')
        cam.word('light_next') -- cool
        same(s.actor.lights[4].LightColor, {R = 170, G = 205, B = 255, A = 255})
    end,
    the_file_keeps_preset_and_factor = function()
        local cam, s = make()
        cam.toggle()
        cam.word('light_next') cam.word('light_next')
        cam.word('light_up')
        eq(s.saved, 'warm\t2\t0\t0', 'preset, factor, spin, lift')
        -- A new camera reads it back at its first tick.
        local cam2, s2 = make()
        s2.file = 'warm\t2.2'
        cam2.tick(0.1)
        local p, f = cam2.light() eq(p, 'warm') eq(f, 2, 'snapped to the nearest level')
        same(s2.actor.lights[2].LightColor, {R = 255, G = 200, B = 150, A = 255}, 'applied to the studio')
        local cam3, s3 = make()
        s3.file = 'disco\tlots'
        cam3.tick(0.1)
        p, f = cam3.light() eq(p, 'game', "SB's own") eq(f, 1)
    end,
    forget_puts_the_lights_back = function()
        local cam, s = make()
        cam.toggle()
        cam.word('light_next') cam.word('light_next') cam.word('light_up')
        cam.word('cam_in') cam.word('cam_up')
        cam.forget()
        for _, c in ipairs(s.actor.added) do eq(c.gone, true, 'ours off') end
        same(s.actor.lights[3].LightColor, {R = 255, G = 222, B = 199, A = 255})
        near(s.actor.lights[1].Intensity, 15) near(s.actor.lights[3].Intensity, 5)
        local p, f = cam.light() eq(p, 'game') eq(f, 1)
        eq(s.saved, 'cleared', 'the file cleared')
        cam.tick(0.1) -- The nudge back.
        near(zoom(s), 0) near(height(s), 0)
    end,
    stop_puts_the_studio_back_and_keeps_the_preset = function()
        local cam, s = make()
        s.actor.TargetSplineProgress = 0.5
        cam.toggle() cam.word('light_next') cam.word('cam_up')
        near(zoom(s), 0.502, 'nudged')
        cam.stop()
        near(height(s), 0) near(s.actor.lights[1].Intensity, 15) eq(cam.mode(), false)
        near(zoom(s), 0.5, 'the pre-nudge value written back')
        eq(cam.light(), 'studio', 'kept for the next open')
        cam.tick(0.1)
        near(s.actor.lights[1].Intensity, 15 * Cam.DIM, 'put on again at the next tick')
    end,
    the_wheel_zooms_in_camera_mode = function()
        local cam, s = make()
        s.wheel = 1; cam.tick(0.1)
        near(zoom(s), 0, 'mode off: the wheel is SB\'s list\'s')
        cam.toggle()
        s.wheel = 1; cam.tick(0.1)
        near(zoom(s), 0.1, '+1 notch')
        s.wheel = -2; cam.tick(0.1)
        near(zoom(s), 0)
    end,
    drags_orbit_and_pan = function()
        local cam, s = make()
        s.keys, s.at = 1, {100, 100}
        cam.tick(0.1)
        s.at = {140, 100}; cam.tick(0.1)
        near(yaw(s), 40 * Cam.MOUSE, 'a right drag orbits')
        s.keys = 0; cam.tick(0.1)
        s.keys, s.at = 2, {0, 0}; cam.tick(0.1)
        s.at = {-20, 10}; cam.tick(0.1)
        near(pan(s), 20 * Cam.MPAN) near(height(s), 10 * Cam.MPAN, 'a middle drag pans')
    end,
    reset_zeroes_zoom_yaw_and_pan = function()
        for _, how in ipairs({'reset', 'word'}) do
            local cam, s = make()
            cam.word('cam_in') cam.word('cam_left') cam.word('cam_up')
            s.keys = 4 + 64; cam.tick(0.1); s.keys = 0
            if how == 'reset' then cam.reset() else eq(cam.word('cam_reset'), true) end
            cam.tick(0.1) -- The nudge back.
            near(zoom(s), 0, how) near(yaw(s), 0, how) near(pan(s), 0, how) near(height(s), 0, how)
        end
    end,
    -- Task 10: the preview picture's camera is the studio's CineCamera: its place, a look point along its front and
    -- the tangent of its vertical half-angle: FieldOfView is horizontal, so tan(FOV/2) * SensorHeight / SensorWidth
    -- (6.75 / 45 = 0.150 with the P3 log's 24 x 13.5 filmback). A filmback that does not read: 13.5 / 24.
    shot_is_the_studio_camera = function()
        local cam, s = make()
        local shot = cam.shot()
        same(shot.at, {X = 1, Y = 2, Z = 3}, 'at the CineCamera')
        near(shot.look.X, 1 + Cam.LOOK, 'along its front') near(shot.look.Y, 2) near(shot.look.Z, 3)
        ok(math.abs(shot.tanv - 0.150) < 1e-3, 'tanv ' .. tostring(shot.tanv))
        near(shot.fov, 29.86, 'its FieldOfView (closet/thumbs.lua make logs it)')
        -- Its own rotation and the component, for Make preview's full view and look.
        same(shot.rot, {Pitch = -3, Yaw = 0, Roll = 0.5}, 'its rotation') eq(shot.cam, s.actor.camera, 'the camera')
        s.actor.camera.Filmback = {SensorWidth = 13.5 * 1.5, SensorHeight = 13.5} -- A 3:2 screen.
        ok(math.abs(cam.shot().tanv - math.tan(math.rad(29.86 / 2)) / 1.5) < 1e-6, 'the filmback read')
        s.actor.camera.Filmback = nil
        local t = cam.shot().tanv
        ok(math.abs(t - math.tan(math.rad(29.86 / 2)) * 13.5 / 24) < 1e-6, 'fallback 13.5 / 24: ' .. tostring(t))
        eq(#s.logs, 0, 'the fallback logs nothing')
    end,
    no_studio_keeps_the_state = function()
        local cam, s = make()
        s.actor = nil
        cam.toggle()
        cam.word('light_next') cam.word('cam_left') cam.tick(0.1)
        eq(cam.light(), 'studio') same(s.logs, {MAP}, 'the mapping alone: no engine error')
        eq(cam.shot(), nil)
        s.actor = studio()
        cam.tick(0.1)
        near(s.actor.lights[1].Intensity, 15 * Cam.DIM, 'the preset on the studio that came')
    end,
    -- Schizo 1 Dec 2026: before any set SB's own lights. Once the lighting is set in Camera/Lighting it stays exactly
    -- the same on every page, list, salon and SB's own view, across a menu reopen (stop) and a game restart (the
    -- file), until a reset inside Camera/Lighting. No page, list or row changes it (the old owner rule lit her
    -- brighter on a CNS tile in the Salon). keep() is the page's call where the camera does not tick.
    the_lighting_stays_until_reset_in_camera_mode = function()
        local cam, s = make()
        local a = s.actor
        cam.tick(0.1)
        eq(cam.light(), 'game', "SB's own before any set") eq(#a.added, 0)
        eq(a.lights[1].Intensity, 15) eq(a.spots[1].Intensity, 400)
        cam.toggle()
        cam.word('light_next') cam.word('light_up') cam.word('light_right')
        cam.toggle()
        local function lit()
            near(a.lights[1].Intensity, 15 * Cam.DIM * 2, 'studio x2 on the hair lights')
            near(a.spots[1].Intensity, 400 * 2, 'and the body lights')
            eq(a.pivots[#a.pivots].RelativeRotation.Yaw, Cam.SPIN, 'the light where it was put')
        end
        lit()
        local n = #a.added
        for _ = 1, 5 do cam.tick(0.1) end
        for _ = 1, 5 do cam.keep() end
        lit() eq(#a.added, n, 'nothing built again') eq(a.destroyed, 0)
        -- A menu reopen: SB's lights back while closed, the same lighting again at the next tick or keep.
        cam.stop()
        eq(a.lights[1].Intensity, 15, "closed: SB's values back")
        cam.keep()
        lit() eq(#a.added, n + 3)
        -- A game restart: the file.
        eq(s.saved, 'studio\t2\t' .. Cam.SPIN .. '\t0')
        local cam2, s2 = make()
        s2.file = s.saved
        cam2.keep()
        near(s2.actor.lights[1].Intensity, 15 * Cam.DIM * 2) eq(s2.actor.pivots[1].RelativeRotation.Yaw, Cam.SPIN)
        -- Outside the camera mode: no light word, no Square step and no reset of the lighting.
        for _, w in ipairs({'light_next', 'light_prev', 'light_up', 'light_down', 'light_left', 'light_raise'}) do
            eq(cam.word(w), true, w)
        end
        s.bits, s.levels = 1, {0, 0, 0, 1, 0, 0}; cam.tick(0.1); s.bits, s.levels = 0, {0, 0, 0, 0, 0, 0}
        eq(cam.word('cam_reset'), true) cam.tick(0.1)
        lit()
        local p, f, sp, li = cam.light() eq(p, 'studio') eq(f, 2) eq(sp, Cam.SPIN) eq(li, 0)
        -- A reset inside Camera/Lighting: SB's own lights at SB's place, ours off, the file written.
        cam.toggle()
        cam.reset()
        p, f, sp, li = cam.light() eq(p, 'game') eq(f, 1) eq(sp, 0) eq(li, 0)
        eq(a.lights[1].Intensity, 15) eq(a.spots[1].Intensity, 400)
        eq(a.pivots[#a.pivots].RelativeRotation.Yaw, 0)
        for _, c in ipairs(a.added) do eq(c.gone, true, 'ours off') end
        eq(s.saved, 'game\t1\t0\t0')
        eq(s.logs[#s.logs], "camera: lighting reset to SB's own")
    end,
    -- Schizo 1 Dec 2026: the light moves around her inside the camera mode only. Pad: Square held + the right stick
    -- (X around her, Y up). Mouse: Shift + right drag. Keys: Left and Right arrows (light_left, light_right), Page Up
    -- and Page Down (light_raise, light_lower). The pivot turns and rises; the file keeps spin and lift.
    the_light_moves_around_her_in_camera_mode = function()
        local cam, s = make()
        s.file = 'studio\t1'
        local a = s.actor
        cam.tick(0.1)
        local pv = a.pivots[1]
        -- Outside the camera mode: the words do nothing, Shift + right drag turns the view.
        eq(cam.word('light_right'), true) eq(pv.RelativeRotation.Yaw, 0, 'mode off: no move')
        s.keys, s.at = 1 + 4, {0, 0}; cam.tick(0.1)
        s.at = {40, 0}; cam.tick(0.1)
        near(yaw(s), 40 * Cam.MOUSE, 'mode off: the view turns') eq(pv.RelativeRotation.Yaw, 0)
        s.keys = 0; cam.tick(0.1)
        cam.toggle()
        -- Keys.
        cam.word('light_right') near(pv.RelativeRotation.Yaw, Cam.SPIN, 'Right arrow')
        cam.word('light_left') cam.word('light_left') near(pv.RelativeRotation.Yaw, -Cam.SPIN, 'Left arrow')
        cam.word('light_raise') near(pv.RelativeLocation.Z, 559 + Cam.RAISE, 'Page Up')
        cam.word('light_lower') near(pv.RelativeLocation.Z, 559, 'Page Down')
        eq(s.saved, 'studio\t1\t' .. -Cam.SPIN .. '\t0', 'each key press saved')
        -- Pad: Square + the right stick; the stick no longer pans then.
        s.bits, s.levels = 1, {1, 1, 0, 0, 0, 0}
        cam.tick(0.1)
        near(pv.RelativeRotation.Yaw, -Cam.SPIN + Cam.SPIN_RATE * 0.1, 'stick X turns the light')
        near(pv.RelativeLocation.Z, 559 + Cam.LIFT_RATE * 0.1, 'stick Y raises it')
        near(pan(s), 0, 'no pan with Square held') near(height(s), 0)
        eq(s.saved, 'studio\t1\t' .. -Cam.SPIN .. '\t0', 'not saved while held')
        s.bits, s.levels = 0, {0, 0, 0, 0, 0, 0}; cam.tick(0.1)
        local spin = -Cam.SPIN + Cam.SPIN_RATE * 0.1
        eq(s.saved, string.format('studio\t1\t%g\t%g', spin, Cam.LIFT_RATE * 0.1), 'saved once let go')
        -- Mouse: Shift + right drag (up raises); the view does not turn.
        local y0 = yaw(s)
        s.keys, s.at = 1 + 4, {0, 0}; cam.tick(0.1)
        s.at = {10, -20}; cam.tick(0.1)
        near(pv.RelativeRotation.Yaw, spin + 10 * Cam.MSPIN, 'drag X')
        near(pv.RelativeLocation.Z, 559 + Cam.LIFT_RATE * 0.1 + 20 * Cam.MLIFT, 'drag up raises')
        near(yaw(s), y0, 'the view stays')
        s.keys = 0; cam.tick(0.1)
        -- Our lights ride the pivot: no rebuild.
        eq(#a.added, 3)
        -- The height stays within LIFT; the spin wraps in -180..180.
        for _ = 1, 50 do cam.word('light_raise') end
        near(pv.RelativeLocation.Z, 559 + Cam.LIFT, 'clamped')
        for _ = 1, 30 do cam.word('light_right') end
        local _, _, sp, li = cam.light()
        ok(sp >= -180 and sp <= 180, 'wrapped: ' .. sp) eq(li, Cam.LIFT)
        -- A new camera reads them back and puts the pivot there.
        local cam2, s2 = make()
        s2.file = 'warm\t1\t30\t-20'
        cam2.tick(0.1)
        same(s2.actor.pivots[1].RelativeRotation, {Pitch = 0, Yaw = 30, Roll = 0})
        near(s2.actor.pivots[1].RelativeLocation.Z, 559 - 20)
        local cam3, s3 = make()
        s3.file = 'warm\t1\tlots\t9999'
        cam3.tick(0.1)
        local _, _, sp3, li3 = cam3.light() eq(sp3, 0) eq(li3, Cam.LIFT, 'clamped from the file')
    end,
    -- Schizo's video of 1 Dec 2026: a right drag on the top Equipment screen moved the light. SB's yaw turns every
    -- Spline_Root component [V Ghidra FUN_1424c41c0] and the camera goes along the turned spline [V Ghidra
    -- FUN_1424c5380], so SB's body lights under Ch_Light_Root orbited with it. They hang on a pivot of ours now (a
    -- SceneComponent at Ch_Light_Root's base, not tagged), keeping their relative place (KeepRelative 0); stop puts
    -- them back on Ch_Light_Root and takes the pivot off.
    sbs_body_lights_hang_on_our_pivot = function()
        local cam, s = make()
        local a = s.actor
        cam.tick(0.1)
        eq(#a.pivots, 1, 'one pivot')
        local pv = a.pivots[1]
        same(pv.RelativeLocation, {X = -31, Y = 15.5, Z = 559}, "at Ch_Light_Root's base")
        same(pv.RelativeRotation, {Pitch = 0, Yaw = 0, Roll = 0}, "SB's place at yaw 0")
        eq(a.spots[1].parent, pv, 'Ch_Fill_SpotLight') eq(a.spots[2].parent, pv, 'Ch_Main_SpotLight')
        same(a.spots[1].rules, {0, 0, 0, false}, 'KeepRelative')
        eq(a.spots[3].parent, nil, 'BG_Light stays')
        -- SB's yaw (a right drag) moves no light of ours: none is attached to a Spline_Root component.
        s.keys, s.at = 1, {100, 100}; cam.tick(0.1)
        s.at = {200, 100}; cam.tick(0.1)
        near(yaw(s), 100 * Cam.MOUSE, 'the view turns')
        eq(#a.pivots, 1, 'no second pivot') same(pv.RelativeRotation, {Pitch = 0, Yaw = 0, Roll = 0}, 'the light stays')
        for _, c in ipairs(a.added) do eq(c.parent, pv) end
        cam.stop()
        eq(a.spots[1].parent, a.roots[2], 'back on Ch_Light_Root') same(a.spots[1].rules, {0, 0, 0, false})
        eq(pv.gone, true, 'the pivot off')
        cam.tick(0.1) eq(#a.pivots, 2, 'made again at the next tick') eq(a.spots[1].parent, a.pivots[2])
    end,
    -- No Ch_Light_Root (or an engine error): no pivot, ours on the actor's root at the same place from its base.
    no_light_root_no_pivot = function()
        local cam, s = make()
        local a = s.actor
        a.roots = {a.roots[1]}
        s.file = 'studio\t1'
        cam.tick(0.1)
        eq(#a.pivots, 0) eq(a.spots[1].parent, nil)
        eq(#a.added, 3, 'ours still on')
        same(a.added[1].at, {X = -120, Y = -100, Z = 40}, 'no base: from 0')
    end,
    -- Schizo 1 Dec 2026: on the top Equipment screen (outside the camera mode) a right drag turns, the wheel zooms and
    -- a left drag pans, only past DRAG layout units so a click still clicks. On a list the left button and the wheel
    -- are SB's.
    top_screen_left_drag_pans_and_wheel_zooms = function()
        local cam, s = make()
        s.keys, s.at = 512, {100, 100}
        cam.tick(0.1, true)
        s.at = {103, 102}; cam.tick(0.1, true)
        near(pan(s), 0, 'within DRAG: a click') near(height(s), 0)
        s.at = {100 + Cam.DRAG, 102}; cam.tick(0.1, true)
        near(pan(s), -(Cam.DRAG - 3) * Cam.MPAN, 'past DRAG: it pans')
        s.at = {100 + Cam.DRAG + 10, 112}; cam.tick(0.1, true)
        near(pan(s), -(Cam.DRAG + 7) * Cam.MPAN) near(height(s), 10 * Cam.MPAN, 'and raises')
        s.keys = 0; cam.tick(0.1, true)
        -- A new press starts from 0 again.
        local was = pan(s)
        s.keys, s.at = 512, {0, 0}; cam.tick(0.1, true)
        s.at = {2, 0}; cam.tick(0.1, true) near(pan(s), was, 'a new click')
        -- On a list (top false): the left button moves nothing.
        local cam2, s2 = make()
        s2.keys, s2.at = 512, {0, 0}; cam2.tick(0.1, false)
        s2.at = {50, 50}; cam2.tick(0.1, false)
        near(pan(s2), 0, "a list: SB's click") near(height(s2), 0)
        -- The wheel: zooms on the top screen, SB's scroll on a list.
        s2.keys = 0
        s2.wheel = 1; cam2.tick(0.1, false) near(zoom(s2), 0, "a list: SB's scroll")
        s2.wheel = 1; cam2.tick(0.1, true) near(zoom(s2), Cam.ZOOM, 'the top screen: zoom in')
        s2.wheel = -1; cam2.tick(0.1, true) near(zoom(s2), 0, 'and out')
    end,
    -- The Head page (Schizo 1 Dec 2026): its open zooms in to Cam.HEAD, its close puts the zoom from before back.
    head_framing_zooms_in_and_back = function()
        local cam, s = make()
        s.actor.TargetSplineProgress = 0.3
        cam.frame(true) near(zoom(s), Cam.HEAD, 'zoomed in on her head')
        cam.frame(true) near(zoom(s), Cam.HEAD, 'a second frame keeps the first zoom to go back to')
        cam.frame(false) near(zoom(s), 0.3, 'the zoom from before')
        cam.frame(false) near(zoom(s), 0.3, 'nothing framed: nothing moves')
        ok(#s.logs > 0 and s.logs[1]:find('head framing', 1, true), 'logged: ' .. tostring(s.logs[1]))
    end,
    -- Measured in game (a game log: 'progress 1.000 last 0.000; spline None', the camera never moved): SB's studio tick
    -- re-poses along the spline named by LastSplineComponentTag and finds none for None [V Ghidra FUN_1424c5380,
    -- FUN_1424c51d0]. While the framing is not reached the tag is Spline_Eve; one line says when LastSplineProgress
    -- reaches it. The tag stays named after (game check of 31ad7ca8: SB writes a tag only when it finds its spline,
    -- never None back). A view change of SB's (sort, second open) is re-posed.
    -- Game check of 5e6f7a7f (Schizo: wheel up zooms in): a wheel notch on the top screen set TargetSplineProgress
    -- but SB did not re-pose with the tag None. The step names the spline and it stays named.
    top_screen_wheel_names_the_spline_and_keeps_it = function()
        local cam, s = make()
        local a = s.actor
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0.5, 0.5, 'None'
        s.wheel = 1; cam.tick(0.016, true)
        near(zoom(s), 0.5 + Cam.ZOOM, 'wheel up: closer')
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'the spline named so SB re-poses')
        a.LastSplineProgress = 0.5 + Cam.ZOOM; cam.tick(0.016, true)
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'reached: still named')
    end,
    -- Game check of 9c3b2088: the first notch jumped from SB's top view (not on Spline_Eve) to a farther spline point.
    -- The step starts from the Spline_Eve point nearest the CineCamera: key / (points - 1), written to
    -- LastSplineProgress, so SB's damping starts where the camera is.
    top_screen_wheel_starts_from_sb_view = function()
        local cam, s = make()
        local a = s.actor
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0, 0, 'None'
        local sp = obj('Spline_Eve', {asked = nil})
        function sp:GetNumberOfSplinePoints() return 5 end
        function sp:IsClosedLoop() return false end
        function sp:FindInputKeyClosestToWorldLocation(v) self.asked = v; return 1.6 end
        a.splines = {sp}
        s.wheel = 1; cam.tick(0.016, true)
        eq(sp.asked.X, 1, 'asked at the camera') eq(sp.asked.Z, 3)
        near(a.LastSplineProgress, 0.4, 'SB starts from its view: key 1.6 of 4')
        near(zoom(s), 0.4 + Cam.ZOOM, 'one notch closer than the view')
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'named')
        ok(s.logs[#s.logs]:find("camera: Spline_Eve named from SB's view at progress 0.400", 1, true), s.logs[#s.logs])
        -- On the way (the tag named): the next notch goes from the target.
        s.wheel = 1; cam.tick(0.016, true)
        near(zoom(s), 0.4 + 2 * Cam.ZOOM, 'from the target') near(a.LastSplineProgress, 0.4, 'not read again')
        -- A closed loop spans all points.
        function sp:IsClosedLoop() return true end
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0, 0, 'None'
        s.wheel = -1; cam.tick(0.016, true)
        near(a.LastSplineProgress, 1.6 / 5, 'closed: key / points') near(zoom(s), 1.6 / 5 - Cam.ZOOM)
    end,
    -- Top_view() frames her whole body from SB's view (the nearest Spline_Eve point), naming the spline (it stays
    -- named); one line says it. A view already at TOP starts a nudge off it. The Head page's framing
    -- wins. The wheel then zooms from there (up in).
    top_view_frames_her_whole_body = function()
        local cam, s = make()
        local a = s.actor
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 1, 0, 'None'
        local sp = obj('Spline_Eve')
        function sp:GetNumberOfSplinePoints() return 5 end
        function sp:IsClosedLoop() return false end
        function sp:FindInputKeyClosestToWorldLocation() return 3.2 end
        a.splines = {sp}
        cam.top_view()
        near(zoom(s), Cam.TOP, 'the whole body') near(a.LastSplineProgress, 0.8, 'from the view: key 3.2 of 4')
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'named so SB re-poses')
        ok(s.logs[#s.logs]:find('camera: top view on our Presets tile: progress 0.800 to 0.000', 1, true),
            s.logs[#s.logs])
        a.LastSplineProgress = Cam.TOP; cam.tick(0.016, true)
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'reached: still named')
        cam.tick(0.016, true) near(zoom(s), Cam.TOP, 'held: no second write')
        -- The wheel up zooms in from there.
        function sp:FindInputKeyClosestToWorldLocation() return 0 end
        s.wheel = 1; cam.tick(0.016, true) near(zoom(s), Cam.TOP + Cam.ZOOM, 'wheel up: in')
        -- A view at TOP already: a nudge off it, so SB re-poses.
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0, 0, 'None'
        cam.top_view()
        near(a.LastSplineProgress, Cam.TOP + Cam.NUDGE_BY, 'nudged') eq(a.LastSplineComponentTag, Cam.SPLINE)
        -- The Head page frames: top_view() moves nothing.
        local cam2, s2 = make()
        s2.actor.TargetSplineProgress = 0.3
        cam2.frame(true) cam2.top_view() near(zoom(s2), Cam.HEAD, 'the head framing kept')
    end,
    -- Game check of c4964a5b: after a click on our Presets tile SB moved its CineCamera to the slot's close-up with the
    -- studio still, after our top view was reached. While the top view holds, a camera that moved and then stays still
    -- goes back on Spline_Eve at TOP once (LastSplineProgress NUDGE_BY off it, so SB's tick re-poses). One line a Lua
    -- load. top_view(false) (focus on another tile) releases the hold: SB's camera is kept.
    top_view_goes_back_after_sb_moves_the_camera = function()
        local cam, s = make()
        local a = s.actor
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0.7, 0.7, 'None'
        local sp = obj('Spline_Eve')
        function sp:GetNumberOfSplinePoints() return 5 end
        function sp:IsClosedLoop() return false end
        function sp:FindInputKeyClosestToWorldLocation() return 2.8 end
        a.splines = {sp}
        a.camera.RelativeLocation = {X = -294, Y = 24, Z = 581}
        a.camera.RelativeRotation = {Pitch = 0, Yaw = 0, Roll = 0}
        cam.top_view()
        a.LastSplineProgress = Cam.TOP cam.tick(0.016, true) -- Reached.
        cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, Cam.TOP, 'still: nothing')
        a.camera.RelativeLocation = {X = -150, Y = 24, Z = 600} -- SB's mover, the studio still.
        cam.tick(0.016, true) near(a.LastSplineProgress, Cam.TOP, 'moving: wait')
        cam.tick(0.016, true) near(a.LastSplineProgress, Cam.TOP + Cam.NUDGE_BY, 're-posed at TOP once settled')
        near(zoom(s), Cam.TOP, 'the target kept')
        local function lines()
            local n = 0
            for _, l in ipairs(s.logs) do if l:find('SB moved its camera off our top view', 1, true) then n = n + 1 end end
            return n
        end
        eq(lines(), 1, 'one line')
        -- SB's tick re-poses on the spline.
        cam.tick(0.016, true)
        a.LastSplineProgress = Cam.TOP a.camera.RelativeLocation = {X = -294, Y = 24, Z = 581}
        cam.tick(0.016, true) cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, Cam.TOP, 'no second re-pose')
        -- SB moves it again: back again, no second line.
        a.camera.RelativeRotation = {Pitch = 0, Yaw = 10, Roll = 0}
        cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, Cam.TOP + Cam.NUDGE_BY, 'a turn too') eq(lines(), 1, 'one line a Lua load')
        a.LastSplineProgress = Cam.TOP a.camera.RelativeRotation = {Pitch = 0, Yaw = 0, Roll = 0}
        cam.tick(0.016, true) cam.tick(0.016, true)
        -- A lens change (FieldOfView) at the same place: back too.
        a.camera.FieldOfView = 15
        cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, Cam.TOP + Cam.NUDGE_BY, 'a lens change too')
        a.LastSplineProgress = Cam.TOP a.camera.FieldOfView = 29.86
        cam.tick(0.016, true) cam.tick(0.016, true)
        -- Released: SB's camera kept.
        cam.top_view(false)
        a.camera.RelativeLocation = {X = -150, Y = 24, Z = 600}
        cam.tick(0.016, true) cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, Cam.TOP, "released: SB's camera kept")
        -- The Head page's framing ends the hold.
        cam.top_view() a.LastSplineProgress = Cam.TOP cam.tick(0.016, true)
        cam.frame(true) cam.frame(false) a.LastSplineProgress = a.TargetSplineProgress
        cam.tick(0.016, true) cam.tick(0.016, true)
        a.camera.RelativeLocation = {X = -294, Y = 24, Z = 581}
        cam.tick(0.016, true) cam.tick(0.016, true)
        near(a.LastSplineProgress, a.TargetSplineProgress, 'framed: no hold')
    end,
    head_framing_names_the_spline_until_reached = function()
        local cam, s = make()
        local a = s.actor
        a.LastSplineProgress, a.LastSplineComponentTag = 0, 'None'
        local function reached()
            local n = 0
            for _, l in ipairs(s.logs) do if l:find('camera: head framing reached', 1, true) then n = n + 1 end end
            return n
        end
        cam.frame(true) cam.tick(0.016, false, true)
        eq(a.LastSplineComponentTag, Cam.SPLINE, 'the spline named') eq(reached(), 0)
        a.LastSplineProgress = 0.3 cam.tick(0.016, false, true) eq(reached(), 0, 'on the way')
        a.LastSplineProgress = Cam.HEAD cam.tick(0.016, false, true) eq(reached(), 1, 'reached')
        ok(s.logs[#s.logs]:find(('last %.3f'):format(Cam.HEAD), 1, true), s.logs[#s.logs])
        cam.tick(0.016, false, true) eq(reached(), 1, 'said once')
        -- SB's view change (a sort round trip): Target and Last to 0, the tag None again.
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0, 0, 'None'
        cam.tick(0.016, false, true)
        near(zoom(s), Cam.HEAD, 'the framing put back') eq(a.LastSplineComponentTag, Cam.SPLINE, 'named again')
        a.LastSplineProgress = Cam.HEAD cam.tick(0.016, false, true) eq(reached(), 2, 'reached again')
        -- Leaving the page: back to the zoom from before; the tag stays named.
        cam.frame(false) cam.tick(0.016, false, true)
        near(zoom(s), 0) eq(a.LastSplineComponentTag, Cam.SPLINE, 'kept until back')
        a.LastSplineProgress = 0 cam.tick(0.016, false, true)
        eq(reached(), 3, 'back reached') eq(a.LastSplineComponentTag, Cam.SPLINE, 'still named')
        -- The second open frames again.
        cam.frame(true) cam.tick(0.016, false, true)
        near(zoom(s), Cam.HEAD) eq(a.LastSplineComponentTag, Cam.SPLINE, 'second open named')
    end,
    -- A framing SB does not follow logs one line with the values after REACH_N applies.
    head_framing_not_reached_says_once = function()
        local cam, s = make()
        s.actor.LastSplineProgress, s.actor.LastSplineComponentTag = 0, 'None'
        cam.frame(true)
        for _ = 1, Cam.REACH_N + 5 do cam.tick(0.016, false, true) end
        local n = 0
        for _, l in ipairs(s.logs) do if l:find('camera: head framing not reached', 1, true) then n = n + 1 end end
        eq(n, 1)
    end,
    -- Game check of 8ed5d184: on the Head page the 'Face: None' row made the framing jump (cropped at the forehead).
    -- While the Head page frames her, a zoom or yaw that no input of ours made is put back on the next tick (one line
    -- names the values SB wrote); our own turns and zooms move the held framing.
    head_framing_stays_put = function()
        local cam, s = make()
        s.actor.TargetSplineProgress = 0.3
        cam.frame(true)
        cam.tick(0.016, false, true)
        s.actor.TargetSplineProgress, s.actor.TargetCameraRotationYaw = 0.6, 12
        cam.tick(0.016, false, true)
        near(zoom(s), Cam.HEAD, 'the zoom put back') near(yaw(s), 0, 'the yaw put back')
        local said = 0
        for _, l in ipairs(s.logs) do if l:find('camera: the head framing moved without us', 1, true) then said = said + 1 end end
        eq(said, 1, 'said once')
        cam.word('cam_left') cam.tick(0.016, false, true)
        near(yaw(s), -Cam.YAW, 'our own turn moves it')
        cam.tick(0.016, false, true) near(yaw(s), -Cam.YAW, 'and stays')
        cam.frame(false) near(zoom(s), 0.3, 'the zoom from before')
        s.actor.TargetSplineProgress = 0.5
        cam.tick(0.016, false, true) near(zoom(s), 0.5, 'no framing: nothing held')
    end,
    -- Game check of 0e3cff2c: the 'Face: None' row moved the framing with no zoom or yaw change. While framed, a
    -- carrier (Spline_Root) moved by no pan of ours is put back where the last tick left it, with a nudge so SB
    -- re-poses (one line); our own pan still moves it.
    head_framing_holds_the_carrier = function()
        local cam, s = make()
        cam.frame(true)
        cam.tick(0.016, false, true)
        s.actor.roots[1].RelativeLocation = {X = -31, Y = 15.5, Z = 600}
        cam.tick(0.016, false, true)
        same(s.actor.roots[1].RelativeLocation, {X = -31, Y = 15.5, Z = 559}, 'put back')
        ok(math.abs(zoom(s) - Cam.HEAD) > 0, 'nudged so SB re-poses')
        local function said()
            local n = 0
            for _, l in ipairs(s.logs) do if l:find('carrier Spline_Root moved without us', 1, true) then n = n + 1 end end
            return n
        end
        eq(said(), 1)
        s.actor.roots[1].RelativeLocation = {X = -31, Y = 15.5, Z = 610}
        cam.tick(0.016, false, true) near(height(s), 0, 'again') eq(said(), 1, 'said once')
        s.keys = 4 + 8 cam.tick(0.1, false, true) s.keys = nil
        near(height(s), Cam.SLIDE * 0.1, 'our own raise moves it')
        cam.tick(0.016, false, true) near(height(s), Cam.SLIDE * 0.1, 'and stays')
        cam.frame(false)
        s.actor.roots[1].RelativeLocation = {X = -31, Y = 15.5, Z = 700}
        cam.tick(0.016, false, true) near(height(s), 141, 'no framing: nothing held')
    end,
    -- Probe(tag) logs the studio's camera, progress, yaw, spline tag, carrier and face mesh now and PROBE_T s
    -- later.
    the_head_row_probe_logs_the_studio_now_and_later = function()
        local cam, s = make()
        local SKIN = {name = 'SkeletalMeshComponent', type = function() return 'UObject' end,
            IsValid = function() return true end}
        local find = StaticFindObject
        StaticFindObject = function(path) if path == '/Script/Engine.SkeletalMeshComponent' then return SKIN end
            return find(path) end
        local a = s.actor
        a.LastSplineProgress, a.LastCameraRotationYaw, a.LastSplineComponentTag = 0.5, 3, 'Spline_Eve'
        -- The studio's face component is Mesh_Face_Jali (closet/equip/studio.lua NAMES; a game log path
        -- BP_Studio_GameMenu_2.Mesh_Face_Jali), not EVE's Mesh_Face.
        local face = obj('Mesh_Face_Jali', {SkeletalMesh = obj('/Game/F/AiK_Face.AiK_Face'),
            RelativeLocation = {X = 0, Y = 1.5, Z = -2}})
        function face:IsVisible() return false end
        function face:K2_GetComponentLocation() return {X = 10, Y = 20, Z = 165.4} end
        local by = a.K2_GetComponentsByClass
        function a:K2_GetComponentsByClass(cls) if cls == SKIN then return {obj('Mesh_Body'), face} end
            return by(self, cls) end
        cam.probe('none:Face')
        StaticFindObject = find
        local l = s.logs[#s.logs]
        ok(l:find('camera: probe none:Face: camera 1.0 2.0 3.0 looking 1.000 0.000 0.000', 1, true), l)
        ok(l:find('progress 0.000 last 0.500; yaw 0.000 last 3.000; spline Spline_Eve', 1, true), l)
        ok(l:find('carrier Spline_Root -31.0 15.5 559.0, Ch_Light_Root -31.0 15.5 559.0', 1, true), l)
        ok(l:find('face Class /Game/F/AiK_Face.AiK_Face visible false rel 0.0 1.5 -2.0 world 10.0 20.0 165.4', 1, true),
            l)
        local n = #s.logs
        cam.tick(0.1, false, true) eq(#s.logs, n, 'not yet')
        for _ = 1, 10 do cam.tick(0.1, false, true) end
        ok(s.logs[n + 1] and s.logs[n + 1]:find('camera: probe none:Face +1 s:', 1, true), tostring(s.logs[n + 1]))
        eq(#s.logs, n + 1, 'once')
    end,
    -- Game check of 31ad7ca8 (29): the first camera mode after the menu opened (the tag None)
    -- logged a 'zoom from SB's view' and a 'head framing reached' line each frame of the right stick; each frame read
    -- the view again and put the tag back, so the zoom never added up and the turn never re-posed. One owner: the first
    -- input names Spline_Eve from SB's view (one line a Lua load), the stick's zoom adds up from the target, no line a
    -- frame.
    the_first_stick_entry_names_the_spline_once = function()
        local cam, s = make()
        local a = s.actor
        a.TargetSplineProgress, a.LastSplineProgress, a.LastSplineComponentTag = 0, 0, 'None'
        local sp = obj('Spline_Eve', {asks = 0})
        function sp:GetNumberOfSplinePoints() return 5 end
        function sp:IsClosedLoop() return false end
        function sp:FindInputKeyClosestToWorldLocation() self.asks = self.asks + 1; return 3.2 end
        a.splines = {sp}
        cam.toggle()
        local n0 = #s.logs
        s.levels = {0.5, 0.3, 0, 0, 0, 0} -- Mostly a turn, a little zoom (under 0.001 a frame).
        for _ = 1, 10 do cam.tick(0.008) end
        eq(sp.asks, 1, 'the view read once') eq(a.LastSplineComponentTag, Cam.SPLINE, 'named')
        near(a.LastSplineProgress, 0.8, 'SB starts from its view')
        local dz = (0.3 - Cam.DEAD) / (1 - Cam.DEAD) * Cam.ZRATE * 0.008
        ok(dz < 0.001, 'a frame zooms under 0.001: ' .. dz)
        near(zoom(s), 0.8 + 10 * dz, 'the zoom adds up')
        near(yaw(s), 10 * (0.5 - Cam.DEAD) / (1 - Cam.DEAD) * Cam.TURN * 0.008, 'the turn adds up')
        eq(#s.logs, n0 + 1, 'one line: ' .. table.concat(s.logs, ' | ', n0 + 1))
        ok(s.logs[n0 + 1]:find("camera: Spline_Eve named from SB's view at progress 0.800", 1, true), s.logs[n0 + 1])
        -- A turn alone on the tag None names it too (SB re-poses the camera only through a named spline).
        local cam2, s2 = make()
        s2.actor.LastSplineComponentTag, s2.actor.splines = 'None', {sp}
        cam2.word('cam_right') eq(s2.actor.LastSplineComponentTag, Cam.SPLINE, 'a turn names it')
    end,
    -- Game check of 31ad7ca8: the yaw set in the camera mode jumped between menus. SB's camera set of a list open or
    -- close writes 0 to TargetCameraRotationYaw and LastCameraRotationYaw at once [V Ghidra FUN_1424c3ee0]: the kept
    -- yaw goes back at once (Last SNAP off it: SB turns there with no damping), one line a Lua load. A yaw SB's own
    -- right stick turned is kept; a reset forgets it.
    the_kept_yaw_holds_over_sb_camera_sets = function()
        local cam, s = make()
        local a = s.actor
        a.LastCameraRotationYaw = 0
        cam.toggle()
        for _ = 1, 3 do cam.word('cam_right') end
        cam.toggle()
        near(yaw(s), 3 * Cam.YAW, 'turned')
        a.LastCameraRotationYaw = 3 * Cam.YAW
        cam.tick(0.016) near(yaw(s), 3 * Cam.YAW, 'nothing to do')
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 0, 0 -- SB's list open.
        cam.tick(0.016)
        near(yaw(s), 3 * Cam.YAW, 'the kept yaw back') near(a.LastCameraRotationYaw, 3 * Cam.YAW + Cam.SNAP, 'at once')
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 0, 0 cam.keep()
        near(yaw(s), 3 * Cam.YAW, 'on a closet page too')
        local n = 0
        for _, l in ipairs(s.logs) do if l:find('the kept yaw 30.0 back at once', 1, true) then n = n + 1 end end
        eq(n, 1, 'one line')
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 12, 5 -- SB's own right stick on its list.
        cam.tick(0.016) near(yaw(s), 12, 'kept as turned')
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 0, 0
        cam.tick(0.016) near(yaw(s), 12, 'that yaw back')
        cam.reset()
        a.LastCameraRotationYaw = 0 cam.tick(0.016) near(yaw(s), 0, 'a reset forgets it')
    end,
    -- Review of 4d837e12: SB's camera set while the Head page framing is held put the kept yaw back. The framing hold
    -- then added its own yaw on top (twice the kept yaw). It stays the kept yaw.
    the_kept_yaw_holds_once_under_the_head_framing = function()
        local cam, s = make()
        local a = s.actor
        a.LastCameraRotationYaw = 0
        cam.toggle()
        for _ = 1, 3 do cam.word('cam_right') end
        cam.toggle()
        a.LastCameraRotationYaw = 3 * Cam.YAW
        cam.frame(true) cam.tick(0.016, false, true)
        a.LastSplineProgress = Cam.HEAD cam.tick(0.016, false, true)
        near(yaw(s), 3 * Cam.YAW, 'framed at the kept yaw')
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 0, 0 -- SB's camera set while framed.
        cam.tick(0.016, false, true)
        near(yaw(s), 3 * Cam.YAW, 'the kept yaw back once')
        near(a.LastCameraRotationYaw, 3 * Cam.YAW + Cam.SNAP, 'at once')
        a.LastCameraRotationYaw = yaw(s) cam.tick(0.016, false, true)
        near(yaw(s), 3 * Cam.YAW, 'steady after')
    end,
    -- Game check of 42fd72e1: at SB's list close the view went back to yaw 0 with the kept yaw written. SB moves the
    -- CineCamera itself there while its yaw, progress and Spline_Roots stay (Cam.GLIDE's note). The camera goes back
    -- on the spline at the kept yaw: LastCameraRotationYaw SNAP off it, so SB's tick re-poses. One line a Lua load.
    sb_camera_glide_goes_back_to_the_kept_yaw = function()
        local cam, s = make()
        local a = s.actor
        a.LastCameraRotationYaw, a.TargetSplineProgress, a.LastSplineProgress = 0, 0.5, 0.5
        a.camera.RelativeRotation = {Pitch = 0, Yaw = 20, Roll = 0}
        cam.toggle()
        for _ = 1, 3 do cam.word('cam_right') end
        cam.toggle()
        a.LastCameraRotationYaw = yaw(s) -- SB's tick turned there.
        cam.tick(0.016) cam.tick(0.016)
        near(a.LastCameraRotationYaw, 3 * Cam.YAW, 'a still camera: nothing written')
        a.camera.RelativeRotation = {Pitch = 0, Yaw = 15, Roll = 0} -- SB's glide.
        cam.tick(0.016)
        near(a.LastCameraRotationYaw, 3 * Cam.YAW + Cam.SNAP, 're-posed at the kept yaw')
        near(yaw(s), 3 * Cam.YAW, 'the yaw as kept')
        a.LastCameraRotationYaw = yaw(s) a.camera.RelativeRotation = {Pitch = 0, Yaw = 20, Roll = 0} -- SB re-posed.
        cam.tick(0.016) a.LastCameraRotationYaw = yaw(s) cam.tick(0.016)
        near(a.LastCameraRotationYaw, 3 * Cam.YAW, 'still again: nothing written')
        local n = 0
        for _, l in ipairs(s.logs) do if l:find('SB moved its camera with the studio still', 1, true) then n = n + 1 end end
        eq(n, 1, 'one line')
        -- SB's own damped turn moves the camera: not a glide.
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw = 50, 40
        a.camera.RelativeRotation = {Pitch = 0, Yaw = 25, Roll = 0}
        cam.tick(0.016) near(a.LastCameraRotationYaw, 40, "SB's turn left alone")
        -- A zoom damping (progress Target and Last apart): not a glide either.
        a.LastCameraRotationYaw = 50 cam.tick(0.016)
        a.LastSplineProgress = 0.4 a.camera.RelativeRotation = {Pitch = 0, Yaw = 30, Roll = 0}
        cam.tick(0.016) near(a.LastCameraRotationYaw, 50, "SB's zoom left alone")
        -- No kept yaw: SB's glide ends at SB's own pose.
        cam.reset()
        a.TargetCameraRotationYaw, a.LastCameraRotationYaw, a.LastSplineProgress = 0, 0, 0
        a.TargetSplineProgress = 0
        cam.tick(0.016) a.camera.RelativeRotation = {Pitch = 0, Yaw = 0, Roll = 0}
        cam.tick(0.016) near(a.LastCameraRotationYaw, 0, 'no kept yaw: nothing written')
    end,
    -- A region page (tick's view): the pad turns and zooms outside the camera mode, as SB's own right stick on a list
    -- (SB's sticks paused there by the page). Elsewhere the right stick turns nothing outside the mode.
    a_region_page_turns_and_zooms_by_the_pad = function()
        local cam, s = make()
        s.levels = {1, 0, 0, 0, 0, 0}
        cam.tick(0.1, false) near(yaw(s), 0, 'outside a region page: nothing')
        cam.tick(0.1, false, true) near(yaw(s), Cam.TURN * 0.1, 'the right stick turns')
        s.levels = {0, 0, 0, 1, 0, 0}
        cam.tick(0.1, false, true) near(zoom(s), Cam.ZRATE * 0.1, 'RT zooms in')
        s.levels = {0, 1, 0, 0, 0, 0}
        local y = yaw(s)
        cam.tick(0.1, false, true) near(yaw(s), y, 'the right stick up does not turn')
    end,
})
