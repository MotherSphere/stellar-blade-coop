-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/air/clouds.lua over fake UE calls: each SkyCreator's cloud block saved once a world, LowCloudCoverage
-- thickened in rain, storm, snow and sand, a call on a change of 0.05 or more and once a second at most, the saved
-- block back for clear weather, stopped and off().
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Clouds=require('world.weather.air.clouds')
local calls,reads,lists,logs={},0,0,{}
local world=1
local function creator(at,low)
    local b={}
    for _,f in ipairs(Clouds.FIELDS) do b[f]=0.5 end
    b.LowCloudCoverage,b.Albedo=low,{R=1,G=0.9,B=0.8,A=1}
    return {at=at,block=b,world=world}
end
local actors={creator(1,0.2)}
local o={log=function(l) logs[#logs+1]=l end,
    list=function() lists=lists+1; return actors end,
    address=function(a) return a.at end,
    read=function(a)
        reads=reads+1
        local t={}
        for k,v in pairs(a.block) do t[k]=v end
        return t
    end,
    call=function(a,block) calls[#calls+1]={a=a,block=block}; a.block=block end,
    valid=function(a) return a.world==world end}
local C=Clouds.new(o)
local function near(a,b) return math.abs(a-b)<1e-6 end
local function low() return calls[#calls].block.LowCloudCoverage end
assert(#Clouds.FIELDS==26 and Clouds.FIELDS[1]=='LowCloudCoverage' and Clouds.FIELDS[9]=='HighCloudCoverage')
-- Clear weather: the creators are listed and saved once, nothing called.
C.pass({clouds=0,world=1}); C.pass({clouds=0,world=1})
assert(lists==1 and reads==1 and #calls==0)
-- Rain at 1: 0.2 + 0.8 * 0.7 = 0.76, the other fields kept.
C.pass({clouds=1,world=1})
assert(#calls==1 and near(low(),0.76) and calls[1].block.HighCloudCoverage==0.5 and calls[1].block.Albedo.G==0.9)
-- Within a second no other call; after it, a change of 0.05 or more calls.
C.pass({clouds=0.5,world=1}); C.pass({clouds=0.5,world=1}); C.pass({clouds=0.5,world=1})
assert(#calls==1,'Once a second at most')
C.pass({clouds=0.5,world=1}); assert(#calls==2 and near(low(),0.2+0.8*0.35))
for _=1,4 do C.pass({clouds=0.52,world=1}) end; assert(#calls==2,'Under 0.05: no call')
assert(reads==1,'Saved once a world')
-- Clear again: the saved block goes back.
for _=1,4 do C.pass({clouds=0,world=1}) end
assert(#calls==3 and near(low(),0.2))
for _=1,8 do C.pass({clouds=0,world=1}) end; assert(#calls==3)
-- Stopped (the state draws nothing): the saved block too.
for _=1,4 do C.pass({clouds=1,world=1}) end; assert(#calls==4 and near(low(),0.76))
for _=1,4 do C.pass({clouds=1,world=1,stopped=true}) end; assert(#calls==5 and near(low(),0.2))
-- off() puts the saved block back at once, then nothing.
for _=1,4 do C.pass({clouds=1,world=1}) end; assert(#calls==6)
C.off(); assert(#calls==7 and near(low(),0.2))
C.off(); assert(#calls==7)
-- EVE's address changes in the same world (a death): listed again, the creator kept with its saved block, not read
-- again in its thick state.
for _=1,4 do C.pass({clouds=1,world=1}) end; assert(#calls==8 and near(low(),0.76))
local l,r=lists,reads
C.pass({clouds=1,world='respawn'}); assert(lists==l+1 and reads==r)
for _=1,4 do C.pass({clouds=0,world='respawn'}) end; assert(#calls==9 and near(low(),0.2))
C.off()
lists,reads=1,1
-- A new world: listed and saved again; a creator that died with its world is never called.
world=2; actors={creator(5,0.6)}
C.pass({clouds=1,world=2}); assert(lists==2 and reads==2 and #calls==10 and near(low(),0.6+0.4*0.7))
local old=actors[1]
world=3; actors={}
C.pass({clouds=1,world=3}); C.off(); assert(#calls==10 and old.block.LowCloudCoverage~=0.6,'The old one is gone')
-- A map with no SkyCreator: nothing called; after off() it is listed once again, not at each pass.
for _=1,8 do C.pass({clouds=1,world=3}) end; assert(#calls==10 and lists==4)
print('world.weather clouds_test ok')
