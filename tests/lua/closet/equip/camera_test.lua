-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The studio camera and lights (closet/equip/camera.lua) over a fake BP_Studio_GameMenu_C: its TargetSplineProgress
-- and TargetCameraRotationYaw, two Spline_Root components (the PAN carrier) and the four RectLights of the probe log.
-- The keys' words zoom, turn and raise; Shift + I/J/K/L held pan and raise the carrier, followed by a 0.002 nudge; L3
-- toggles the camera mode on its press; the stick and the wheel move only in the mode; R3 is never read here; the light
-- presets cycle, the factor steps and both go to the file; forget puts SB's lights back.
local run = dofile('tests/lua/closet/run.lua')
local Cam = require('closet.equip.camera')

local SCENE, RECT, CINE = {name = 'SceneComponent'}, {name = 'RectLightComponent'}, {name = 'CineCameraComponent'}
for _, c in ipairs({SCENE, RECT, CINE}) do
    c.type = function() return 'UObject' end
    c.IsValid = function() return true end
end
StaticFindObject = function(path)
    if path == Cam.SCENE then return SCENE end
    if path == Cam.RECT then return RECT end
    if path == Cam.CINE then return CINE end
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
    function c:SetLightColor(v, srgb)
        self.srgb = srgb
        self.LightColor = {R = math.floor(v.R * 255 + 0.5), G = math.floor(v.G * 255 + 0.5),
            B = math.floor(v.B * 255 + 0.5), A = 255}
    end
    return c
end
-- The studio as the probe log read it [V P3 log:92-109].
local function studio()
    local a = obj('BP_Studio_GameMenu_2', {TargetSplineProgress = 0, TargetCameraRotationYaw = 0})
    a.roots = {root('Spline_Root', 559), root('Ch_Light_Root', 559)}
    a.lights = {light('CH_Hair_RectLight', 15, {255, 255, 255}), light('Hair_RectLight_Right', 10, {255, 255, 255}),
        light('Hair_Rim_RectLight_Left', 5, {255, 222, 199}), light('Hair_Rim_RectLight_Right', 5, {255, 222, 199}),
        light('Other_RectLight', 3, {1, 2, 3})}
    function a:GetComponentsByTag(cls, tag)
        assert(cls == SCENE and tag == 'Spline_Root', 'the Spline_Root scene components')
        return self.roots
    end
    -- The CineCamera at (1, 2, 3) facing +X, FieldOfView 29.86 [V P3 log:90-91].
    a.camera = obj('CineCamera', {FieldOfView = 29.86, Filmback = {SensorWidth = 24, SensorHeight = 13.5}})
    function a.camera:K2_GetComponentLocation() return {X = 1, Y = 2, Z = 3} end
    function a.camera:GetForwardVector() return {X = 1, Y = 0, Z = 0} end
    function a:K2_GetComponentsByClass(cls)
        if cls == CINE then return {self.camera} end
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

return run('camera', {
    keys_move_zoom_and_yaw = function()
        local cam, s = make()
        eq(cam.word('cam_left'), true) near(yaw(s), -10)
        cam.word('cam_right') cam.word('cam_right') near(yaw(s), 10)
        cam.word('cam_in') near(zoom(s), 0.1)
        for _ = 1, 15 do cam.word('cam_in') end
        near(zoom(s), 1, 'clamped at 1')
        for _ = 1, 15 do cam.word('cam_out') end
        near(zoom(s), 0, 'clamped at 0')
        cam.word('cam_up') near(height(s), 10, 'I raises the carrier')
        cam.word('cam_down') cam.word('cam_down') near(height(s), -10)
        eq(cam.word('nonsense'), false)
    end,
    shift_ijkl_pans_the_carrier = function()
        local cam, s = make()
        s.keys = 4 + 8 -- Shift + I
        cam.tick(0.1)
        near(height(s), 10, 'Shift+I held one tick')
        near(s.actor.roots[2].RelativeLocation.Z - 559, 10, 'every Spline_Root component')
        near(zoom(s), 0.002, 'the nudge')
        s.keys = 0
        cam.tick(0.1)
        near(zoom(s), 0, 'and back')
        s.keys = 4 + 64 -- Shift + L
        cam.tick(0.1)
        near(pan(s), 10, 'Shift+L pans')
        s.keys = 0; cam.tick(0.1)
        -- A word with Shift held (UE4SS may call the plain bind too) moves nothing.
        s.keys = 4
        cam.word('cam_up') near(height(s), 10)
        -- NUDGE no: TargetSplineProgress stays.
        local was = Cam.NUDGE
        Cam.NUDGE = false
        local cam2, s2 = make()
        s2.keys = 4 + 8
        cam2.tick(0.1)
        near(height(s2), 10) near(zoom(s2), 0, 'no nudge')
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
        near(zoom(s), 0.1) near(yaw(s), -10) near(height(s), 10)
        eq(cam.mode(), true)
    end,
    stick_pans_in_camera_mode_only = function()
        local cam, s = make()
        s.levels = {0, 0, 0, 0, 1, 0} -- The left stick (main/boot.lua's 5th and 6th levels).
        for _ = 1, 10 do cam.tick(0.1) end
        near(pan(s), 0, 'mode off')
        cam.toggle()
        for _ = 1, 10 do cam.tick(0.1) end
        ok(pan(s) > 0, 'mode on pans')
        near(pan(s), math.min(Cam.SLIDE * 1, Cam.PAN), 'SLIDE cm/s at full stick')
        s.levels = {0, 0, 0, 0, 0, 1}
        cam.tick(0.1)
        near(height(s), Cam.SLIDE * 0.1, 'up raises')
    end,
    -- The right stick is SB's own Rotate and Zoom: it never moves our carrier.
    the_right_stick_moves_nothing_of_ours = function()
        local cam, s = make()
        cam.toggle()
        s.levels = {1, 1, 0, 0, 0, 0}
        for _ = 1, 5 do cam.tick(0.1) end
        near(pan(s), 0) near(height(s), 0) near(yaw(s), 0) near(zoom(s), 0)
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
        local got = {}
        for _ = 1, 5 do cam.word('light_next'); got[#got + 1] = cam.light() end
        same(got, {'studio', 'warm', 'cool', 'rim', 'game'})
        cam.word('light_prev') eq(cam.light(), 'rim')
        local _, f = cam.light() eq(f, 1)
        cam.word('light_up') _, f = cam.light() eq(f, 1.25)
        for _ = 1, 10 do cam.word('light_up') end
        _, f = cam.light() eq(f, 2)
        for _ = 1, 20 do cam.word('light_down') end
        _, f = cam.light() eq(f, 0.25)
        -- Rim: the rim lights 3x, the others 0.5x, times the factor.
        near(s.actor.lights[3].Intensity, 5 * 3 * 0.25) near(s.actor.lights[1].Intensity, 15 * 0.5 * 0.25)
        eq(s.actor.lights[5].Intensity, 3, 'another light untouched')
    end,
    the_presets_set_the_four_lights = function()
        local cam, s = make()
        cam.word('light_next') -- studio
        near(s.actor.lights[1].Intensity, 22.5) near(s.actor.lights[3].Intensity, 7.5)
        same(s.actor.lights[3].LightColor, {R = 255, G = 255, B = 255, A = 255}, 'white')
        cam.word('light_next') -- warm
        near(s.actor.lights[1].Intensity, 15)
        same(s.actor.lights[2].LightColor, {R = 255, G = 214, B = 170, A = 255})
        eq(s.actor.lights[2].srgb, false, 'the bytes as given')
        cam.word('light_next') -- cool
        same(s.actor.lights[4].LightColor, {R = 190, G = 215, B = 255, A = 255})
    end,
    the_file_keeps_preset_and_factor = function()
        local cam, s = make()
        cam.word('light_next') cam.word('light_next')
        cam.word('light_up')
        eq(s.saved, 'warm\t1.25')
        -- A new camera reads it back at its first tick.
        local cam2, s2 = make()
        s2.file = 'warm\t1.25'
        cam2.tick(0.1)
        local p, f = cam2.light() eq(p, 'warm') eq(f, 1.25)
        same(s2.actor.lights[2].LightColor, {R = 255, G = 214, B = 170, A = 255}, 'applied to the studio')
        local cam3, s3 = make()
        s3.file = 'disco\tlots'
        cam3.tick(0.1)
        p, f = cam3.light() eq(p, 'game') eq(f, 1)
    end,
    forget_puts_the_lights_back = function()
        local cam, s = make()
        cam.word('light_next') cam.word('light_next') cam.word('light_up')
        cam.word('cam_in') cam.word('cam_up')
        cam.forget()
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
        cam.word('light_next') cam.word('cam_up') cam.toggle()
        near(zoom(s), 0.502, 'nudged')
        cam.stop()
        near(height(s), 0) near(s.actor.lights[1].Intensity, 15) eq(cam.mode(), false)
        near(zoom(s), 0.5, 'the pre-nudge value written back')
        eq(cam.light(), 'studio', 'kept for the next open')
        cam.tick(0.1)
        near(s.actor.lights[1].Intensity, 22.5, 'put on again at the next tick')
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
        cam.word('light_next') cam.word('cam_left') cam.tick(0.1)
        eq(cam.light(), 'studio') eq(#s.logs, 0)
        eq(cam.shot(), nil)
        s.actor = studio()
        cam.tick(0.1)
        near(s.actor.lights[1].Intensity, 22.5, 'the preset on the studio that came')
    end,
})
