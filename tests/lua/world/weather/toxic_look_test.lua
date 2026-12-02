-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/air/toxic_look.lua over fake UE calls: the gas loop in a toxic storm, the poison step once when EVE
-- walks out from cover into it, the screen grain (NoiseMult = a, VignetteBlend = 0.5a) on a change of 0.05 or more
-- while she is exposed, off() puts the collection's defaults back and stops the loop.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Look=require('world.weather.air.toxic_look')
local sets,played,logs={},{},{}
local world=1
local assets={[Look.GAS]={name='gas'},[Look.STEP]={name='step'},[Look.NOISE]={name='noise'}}
local function last(name) for i=#sets,1,-1 do if sets[i].name==name then return sets[i].value,sets[i].c end end end
local function near(a,b) return a and math.abs(a-b)<1e-6 end
local function count(cue) local n=0; for _,c in ipairs(played) do if c.cue.name==cue then n=n+1 end end; return n end
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    set=function(c,name,v) sets[#sets+1]={c=c,name=name,value=v} end,
    play=function(cue) local c={cue=cue,alive=true,world=world}; played[#played+1]=c; return c end,
    valid=function(c) return c and c.alive and c.world==world end,
    destroy=function(c) c.alive=false end}
local L=Look.new(o)
-- No toxic storm: nothing written, nothing played.
L.pass({toxic=0,world=1}); assert(#sets==0 and #played==0)
-- A toxic storm at 0.6, EVE out in it: the gas loop, the grain at NoiseMult 0.6 and VignetteBlend 0.3. No step sound:
-- she did not walk out from cover.
L.pass({toxic=0.6,world=1})
local v,c=last('NoiseMult'); assert(near(v,0.6) and c.name=='noise' and near(last('VignetteBlend'),0.3))
assert(count('gas')==1 and count('step')==0)
-- A change under 0.05 writes nothing; one of 0.05 writes once; the loop plays again only when its component is gone.
local n=#sets
L.pass({toxic=0.64,world=1}); assert(#sets==n and count('gas')==1)
L.pass({toxic=0.65,world=1}); assert(#sets==n+2 and near(last('NoiseMult'),0.65))
played[1].alive=false
L.pass({toxic=0.65,world=1}); assert(count('gas')==2)
-- Under cover: the grain goes back to the defaults (NoiseMult 1, VignetteBlend 0), the gas still sounds outside.
L.pass({toxic=0.65,world=1,covered=true})
assert(last('NoiseMult')==1 and last('VignetteBlend')==0 and played[2].alive)
L.pass({toxic=0.65,world=1,covered=true}); assert(count('step')==0)
-- Out again: the poison step once, the grain back.
L.pass({toxic=0.65,world=1}); assert(count('step')==1 and near(last('NoiseMult'),0.65))
L.pass({toxic=0.65,world=1}); assert(count('step')==1)
-- Stopped (the state draws nothing): the defaults and no loop.
L.pass({toxic=0.65,world=1,stopped=true}); assert(last('NoiseMult')==1 and not played[2].alive)
-- A new world: its collection starts at the asset defaults, so the grain is written again.
L.pass({toxic=0.8,world=1}); n=#sets
world=2
L.pass({toxic=0.8,world=2}); assert(#sets==n+2 and near(last('NoiseMult'),0.8) and count('gas')==4)
-- off() writes the defaults once and stops the loop.
local gas=played[#played]; assert(gas.alive)
L.off(); assert(last('NoiseMult')==1 and last('VignetteBlend')==0 and not gas.alive)
n=#sets; L.off(); assert(#sets==n,'Once')
-- The collection not kept: one log line, the loop still plays.
local L2=Look.new(o); assets[Look.NOISE]=nil
L2.pass({toxic=0.5,world=2}); L2.pass({toxic=0.9,world=2})
local said=0
for _,l in ipairs(logs) do if l:find(Look.NOISE,1,true) then said=said+1 end end
assert(said==1 and played[#played].alive and played[#played].cue.name=='gas')
print('world.weather toxic_look_test ok')
