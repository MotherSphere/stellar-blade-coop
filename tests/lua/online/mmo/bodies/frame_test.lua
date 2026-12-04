-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/bodies/frame.lua: the 30 m rule of the name tags (bodies.lua adds and removes them by it) and the frame
-- work that turns each tag to the camera; nothing read while no body has a tag.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Frame=require('online.mmo.bodies.frame')

-- tags only under 30 m: from her camera, in 3D.
local cam={X=100,Y=200,Z=300}
assert(Frame.near({X=100+2999,Y=200,Z=300},cam))
assert(not Frame.near({X=100+3000,Y=200,Z=300},cam))
assert(not Frame.near({X=100,Y=200+2000,Z=300+2300},cam)) -- 30.5 m with the height.
assert(not Frame.near(nil,cam) and not Frame.near({X=0,Y=0,Z=0},nil))

-- tag turns to camera: each tag's world yaw towards the camera (its text reads from +X), pitch and roll 0.
local turned={}
local function tag(name,x,y)
    return {name=name,K2_GetComponentLocation=function() return {X=x,Y=y,Z=0} end,
        K2_SetWorldRotation=function(_,r,sweep,hit,teleport)
            turned[#turned+1]={name=name,r=r,sweep=sweep,teleport=teleport}
        end}
end
local list,camera_reads={},0
local F=Frame.new({tagged=function() return list end,
    camera=function() camera_reads=camera_reads+1; return {X=0,Y=0,Z=0} end,
    gunshot=function() return nil end})
F.tick()
assert(#turned==0 and camera_reads==0,'no tag: the camera is not read')
list={tag('a',100,0),tag('b',0,-100)}
F.tick()
assert(#turned==2 and camera_reads==1)
assert(turned[1].name=='a' and math.abs(turned[1].r.Yaw-180)<1e-9 and turned[1].r.Pitch==0 and turned[1].r.Roll==0)
assert(turned[2].name=='b' and math.abs(turned[2].r.Yaw-90)<1e-9)
assert(turned[1].sweep==false and turned[1].teleport==true)
-- No camera (a loading screen): nothing turned.
F=Frame.new({tagged=function() return list end,camera=function() return nil end})
F.tick()
assert(#turned==2)
print('online/mmo/bodies frame_test ok')
