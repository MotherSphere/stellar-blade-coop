-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/air/wind.lua over fake UE calls: the foliage collections follow the wind on a change of 0.05 or more
-- (one write a pass, so 4 a second at most), the howl above 0.6, a new world writes again, off() puts SB's defaults
-- back.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Wind=require('world.weather.air.wind')
local sets,spawned,destroyed,logs={},{},{},{}
local world=1
local assets={[Wind.PARAM]={name='param'},[Wind.MW]={name='mw'},[Wind.HOWL]={name='howl'}}
local function last(name) for i=#sets,1,-1 do if sets[i].name==name then return sets[i].value,sets[i].c end end end
local function count() return #sets end
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    set=function(c,name,v) sets[#sets+1]={c=c,name=name,value=v} end,
    play=function(cue) local c={cue=cue,alive=true,world=world}; spawned[#spawned+1]=c; return c end,
    valid=function(c) return c and c.alive and c.world==world end,
    destroy=function(c) c.alive=false; destroyed[#destroyed+1]=c end}
local W=Wind.new(o)
local function near(a,b) return math.abs(a-b)<1e-6 end
-- No wind: nothing written, nothing played.
W.pass({wind=0,world=1}); assert(count()==0 and #spawned==0)
-- Wind 0.4: WindStrength 0.4 on MPC_WindParam, WindIntensity 1.4 on MPC_MW_Wind, no howl.
W.pass({wind=0.4,world=1})
local v,c=last('WindStrength'); assert(near(v,0.4) and c.name=='param')
v,c=last('WindIntensity'); assert(near(v,1.4) and c.name=='mw')
assert(#spawned==0)
-- A change under 0.05 writes nothing; one of 0.05 writes once.
local n=count()
W.pass({wind=0.44,world=1}); assert(count()==n)
W.pass({wind=0.45,world=1}); assert(count()==n+2 and near(last('WindStrength'),0.45))
-- Above 0.6 the howl plays once; it comes again when its component is gone; at 0.6 or under it stops.
W.pass({wind=0.7,world=1}); assert(#spawned==1 and spawned[1].cue.name=='howl')
W.pass({wind=0.7,world=1}); assert(#spawned==1)
spawned[1].alive=false
W.pass({wind=0.7,world=1}); assert(#spawned==2)
W.pass({wind=0.6,world=1}); assert(not spawned[2].alive and #spawned==2)
-- Stopped (the state draws nothing): back to the defaults, no howl.
W.pass({wind=0.9,world=1}); assert(#spawned==3)
W.pass({wind=0.9,world=1,stopped=true})
assert(last('WindStrength')==0 and last('WindIntensity')==1 and not spawned[3].alive)
-- A new world: its collections start at SB's defaults, so the wind is written again.
W.pass({wind=0.5,world=1}); n=count()
W.pass({wind=0.5,world=2}); assert(count()==n+2 and near(last('WindStrength'),0.5))
-- EVE respawns in the same world (her address changes, the world does not): the old howl stops, one plays.
W.pass({wind=0.8,world=2}); local before=spawned[#spawned]; assert(before.alive)
W.pass({wind=0.8,world='respawn'})
assert(not before.alive and spawned[#spawned]~=before and spawned[#spawned].alive,'One howl after a respawn')
-- off() writes SB's defaults (WindStrength 0, WindIntensity 1) once and stops the howl.
W.pass({wind=0.8,world=2}); assert(spawned[#spawned].alive)
W.off(); assert(last('WindStrength')==0 and last('WindIntensity')==1 and not spawned[#spawned].alive)
n=count(); W.off(); assert(count()==n,'Once')
-- A collection not kept: one log line, the other still written.
local W2=Wind.new(o); assets[Wind.MW]=nil
W2.pass({wind=0.5,world=3}); W2.pass({wind=0.9,world=3})
v,c=last('WindStrength'); assert(near(v,0.9) and c.name=='param')
local said=0
for _,l in ipairs(logs) do if l:find(Wind.MW,1,true) then said=said+1 end end
assert(said==1)
print('world.weather wind_test ok')
