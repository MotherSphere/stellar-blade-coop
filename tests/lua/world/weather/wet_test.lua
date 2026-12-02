-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/rain/wet.lua over fake UE calls: SB's rain volume on EVE and her rain loop from rain 0.2, gone under
-- cover or under 0.1; the body splash in its place when EVE's flag stays false for 2 s, logged once; the rain rings
-- value following the rain and falling back over 5 real minutes; a new world; off().
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Wet=require('world.weather.rain.wet')
local made,stopped,rings,logs={},{},{},{}
local eve,world={at=1},1 -- A component lives as long as its world.
local flag=false
local original=0.25 -- What the collection held before our first write.
local assets={}
for _,p in ipairs(Wet.PATHS) do assets[p]={path=p} end
local function new(kind,x) local c={kind=kind,x=x,alive=true,world=world}; made[#made+1]=c; return c end
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    eve=function() return eve and {at=eve.at} end,address=function(e) return e.at end,
    volume=function(cls,e) return new('volume',cls) end,flag=function() return flag end,
    loop=function(cue) return new('loop',cue) end,splash=function(fx,e) return new('splash',fx) end,
    valid=function(c) return c.alive and c.world==world end,
    destroy=function(c) c.alive=false; stopped[#stopped+1]=c end,
    rings=function(v) rings[#rings+1]=v end,rings_was=function() return original end}
local W=Wet.new(o)
local function alive(kind) local n=0; for _,c in ipairs(made) do if c.kind==kind and o.valid(c) then n=n+1 end end; return n end
local function near(a,b) return math.abs(a-b)<1e-6 end
-- Light rain under 0.2: nothing on EVE, the rings follow it.
W.pass({amount=0.15}); assert(#made==0 and near(rings[1],0.15))
-- From 0.2: SB's rain volume on EVE and her rain loop, once.
W.pass({amount=0.2}); W.pass({amount=0.5})
assert(alive('volume')==1 and alive('loop')==1 and #made==2 and made[1].x.path==Wet.VOLUME)
assert(made[2].x.path==Wet.LOOP)
-- Between 0.1 and 0.2 they stay; under 0.1 they go.
W.pass({amount=0.15}); assert(alive('volume')==1 and alive('loop')==1)
W.pass({amount=0.05}); assert(alive('volume')==0 and alive('loop')==0)
-- Covered: they go too.
flag=true
W.pass({amount=0.5}); assert(alive('volume')==1 and alive('loop')==1)
W.pass({amount=0.5,covered=true}); assert(alive('volume')==0 and alive('loop')==0)
W.pass({amount=0.5,stopped=true}); assert(alive('volume')==0,'A stopped state draws nothing')
-- The flag stays false for 2 s (8 passes): the volume goes, the body splash comes, one log line; for good after.
flag=false
W.pass({amount=0.5})
for _=1,Wet.WAIT-1 do W.pass({amount=0.5}) end
assert(alive('volume')==1 and alive('splash')==0)
W.pass({amount=0.5}); assert(alive('volume')==0 and alive('splash')==1 and alive('loop')==1)
W.pass({amount=0.05}); assert(alive('splash')==0)
W.pass({amount=0.5}); assert(alive('splash')==1 and alive('volume')==0,'No new volume once it failed')
local said=0
for _,l in ipairs(logs) do if l:find('body splash',1,true) then said=said+1 end end
assert(said==1)
-- A new world (another EVE): the old ones died with it; they come again in the new one, the rings written again.
local n=#rings
eve,world={at=2},2; W.pass({amount=0.5}); assert(alive('splash')==1 and alive('loop')==1 and #rings==n+1)
-- No EVE: nothing on her.
eve=nil; W.pass({amount=0.5}); assert(alive('splash')==0 and alive('loop')==0); eve={at=2}
-- The rings: written on a change of 0.01 or more; after rain they fall to 0 over 5 real minutes (1200 passes).
W.pass({amount=1}); assert(rings[#rings]==1)
n=#rings
W.pass({amount=1}); W.pass({amount=0.995}); W.pass({amount=1}); assert(#rings==n,'No write under 0.01')
for _=1,1199 do W.pass({amount=0}) end; assert(rings[#rings]>0)
W.pass({amount=0}); assert(rings[#rings]==0)
-- off(): everything goes, the rings back to what the collection held.
W.pass({amount=0.5}); assert(alive('splash')==1)
W.off(); assert(alive('splash')==0 and alive('loop')==0 and rings[#rings]==original)
n=#rings; W.off(); assert(#rings==n,'Once')
-- Never raining (a stopped state counts as no rain): the collection is never touched.
local untouched=Wet.new(setmetatable({rings=function() error('written') end},{__index=o}))
untouched.pass({amount=0}); untouched.pass({amount=0.3,stopped=true}); untouched.off()
print('world.weather wet_test ok')
