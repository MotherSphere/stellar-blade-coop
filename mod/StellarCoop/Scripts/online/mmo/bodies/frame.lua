-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The realm bodies' frame work (DESIGN 10.7), from main/frame.lua's loop through online.mmo's export realm_frame: each
-- name tag turned to her camera. The tags exist only on full bodies under 30 m from her camera that are drawn:
-- online/mmo/bodies/bodies.lua's 250 ms pass adds and removes them by Frame.near, so this loop turns a handful.
-- o: tagged() -> the tag components; camera() -> her camera's place {X,Y,Z} or nil; gunshot() (S8b's shot read).
local U=require('core.unreal')
local Frame={}
Frame.NEAR=3000 -- cm: names over heads only under 30 m (her decision 7).
-- a under 30 m from cam (both {X,Y,Z}).
function Frame.near(a,cam)
    if not (a and cam) then return false end
    return (a.X-cam.X)^2+(a.Y-cam.Y)^2+(a.Z-cam.Z)^2<Frame.NEAR*Frame.NEAR
end
function Frame.new(o)
    local self={}
    function self.tick()
        local tags=o.tagged()
        if #tags==0 then return end
        local cam=o.camera()
        if not cam then return end
        for _,t in ipairs(tags) do -- A TextRender's text reads from its +X side.
            local at=U.value_of(t:K2_GetComponentLocation())
            t:K2_SetWorldRotation({Pitch=0,Yaw=math.deg(math.atan(cam.Y-at.Y,cam.X-at.X)),Roll=0},false,{},true)
        end
    end
    return self
end
return Frame
