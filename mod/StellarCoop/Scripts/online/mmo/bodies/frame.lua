-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The realm bodies' frame work (DESIGN 10.7), from main/frame.lua's loop through online.mmo's export realm_frame: each
-- name tag turned to her camera. The tags exist only on full bodies under 30 m from her camera that are drawn:
-- online/mmo/bodies/bodies.lua's 250 ms pass adds and removes them by Frame.near, so this loop turns a handful. Her gun
-- mode's shots (DESIGN 6.4): fight.gunmode's gunshot export read once a frame; a count that changed (a lower one too:
-- a new Lua load of gun mode starts again at 0) keeps the clip's id and the frame's clock until online/mmo/mmo.lua's
-- next realm at takes it, so the replay waits as long as the shot did.
-- o: tagged() -> the tag components; camera() -> her camera's place {X,Y,Z} or nil; gunshot() -> count, clip name (or
-- nothing while gun mode is off); clock() -> seconds (os.clock by default).
local U=require('core.unreal')
local Frame={}
Frame.NEAR=3000 -- cm: names over heads only under 30 m (her decision 7).
-- a under 30 m from cam (both {X,Y,Z}).
function Frame.near(a,cam)
    if not (a and cam) then return false end
    return (a.X-cam.X)^2+(a.Y-cam.Y)^2+(a.Z-cam.Z)^2<Frame.NEAR*Frame.NEAR
end
local ids -- Clip name to id (online/mmo/bodies/clips.lua), made at the first shot.
local function clip_id(name)
    if not ids then
        ids={}
        for _,c in ipairs(require('online.mmo.bodies.clips')) do ids[c.name]=c.id end
    end
    return ids[name]
end
function Frame.new(o)
    local self={}
    local clock=o.clock or os.clock
    local count,shot,seen -- The count last read; the newest shot's clip id and its clock, until taken.
    -- The newest shot's clip id and the clock it was seen at, once; nil when none waits.
    function self.take_shot()
        local id,at=shot,seen
        shot,seen=nil,nil
        return id,at
    end
    function self.tick()
        local n,name
        if o.gunshot then n,name=o.gunshot() end
        if math.type(n)=='integer' then
            if count~=nil and n~=count then
                local id=type(name)=='string' and clip_id(name)
                if id then shot,seen=id,clock() end
            end
            count=n
        end
        local tags=o.tagged()
        if #tags==0 then return end
        local cam=o.camera()
        if not cam then return end
        for _,t in ipairs(tags) do -- A TextRender's text reads from its +X side.
            local at=U.value_of(t:K2_GetComponentLocation())
            t:K2_SetWorldRotation({Pitch=0,Yaw=U.yaw_to(at,cam),Roll=0},false,{},true)
        end
    end
    return self
end
return Frame
