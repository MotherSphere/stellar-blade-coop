-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/bodies/frame.lua: the 30 m rule of the name tags (bodies.lua adds and removes them by it) and the frame
-- work that turns each tag to the camera; nothing read while no body has a tag. Her gun mode's shots: fight.gunmode's
-- gunshot read once a frame; a moved count gives one clip id with the clock it was seen at, taken once.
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

-- The gunshot read. clips.lua's ids of the two gun clips.
local SHOOT,RELOAD
for _,c in ipairs(require('online.mmo.bodies.clips')) do
    if c.name=='P_Eve_GunNikke_Shoot' then SHOOT=c.id elseif c.name=='P_Eve_GunNikke_Reload' then RELOAD=c.id end
end
assert(SHOOT and RELOAD)
local n,clip,now=0,nil,10
local G=Frame.new({tagged=function() return {} end,camera=function() return nil end,
    gunshot=function() return n,clip end,clock=function() return now end})
-- unchanged gives none: the first read is the start, the same count after it nothing.
n,clip=3,'P_Eve_GunNikke_Shoot'
G.tick(); G.tick()
assert(G.take_shot()==nil,'unchanged gives none')
-- moved counter gives one clip id with its wait: the id and the clock of the frame it moved, taken once.
n=4; now=10.5
G.tick()
now=10.6
G.tick()
local id,seen=G.take_shot()
assert(id==SHOOT and seen==10.5,'moved counter gives one clip id with its wait: '..tostring(id)..' '..tostring(seen))
assert(G.take_shot()==nil,'taken once')
-- Two changes before a take: the newest.
n,clip,now=5,'P_Eve_GunNikke_Reload',11
G.tick()
n,clip,now=6,'P_Eve_GunNikke_Shoot',11.2
G.tick()
id,seen=G.take_shot()
assert(id==SHOOT and seen==11.2)
-- lower count is a change: a reset to 0 after 5 gives one record.
n,clip,now=0,'P_Eve_GunNikke_Reload',12
G.tick()
id,seen=G.take_shot()
assert(id==RELOAD and seen==12,'lower count is a change')
-- A name not in the clip table, or gun mode off (nothing read): no record.
n,clip=1,'Not_A_Clip'
G.tick()
assert(G.take_shot()==nil)
n,clip=nil,nil
G.tick()
assert(G.take_shot()==nil)
print('online/mmo/bodies frame_test ok')
