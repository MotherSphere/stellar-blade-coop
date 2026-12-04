-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/air/engine_fog.lua over a fake fog component: on an engine map rain thickens the map's height fog by
-- (1 + 1.5 a), written on change only; a = 0 and off() put the original back; a map that is no engine map does
-- nothing; the component is looked up once a world.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Fog=require('world.weather.air.engine_fog')
local comp={density=0.02,alive=true}
local finds,writes=0,{}
local F=Fog.new({find=function() finds=finds+1; return comp end,valid=function(c) return c and c.alive end,
    get=function(c) return c.density end,set=function(c,v) c.density=v; writes[#writes+1]=v end})
local function near(a,b) return math.abs(a-b)<1e-6 end
-- Not an engine map: nothing looked up, nothing written.
F.pass({amount=1,engine=false,world=1}); assert(finds==0 and #writes==0)
-- Engine map, rain at 1: density x2.5 once.
F.pass({amount=1,engine=true,world=2}); assert(near(comp.density,0.05) and #writes==1 and finds==1)
F.pass({amount=1,engine=true,world=2}); assert(#writes==1 and finds==1,'Once')
F.pass({amount=0.5,engine=true,world=2}); assert(near(comp.density,0.02*1.75) and #writes==2)
-- a = 0: the original back.
F.pass({amount=0,engine=true,world=2}); assert(comp.density==0.02 and #writes==3)
F.pass({amount=1,stopped=true,engine=true,world=2}); assert(#writes==3,'Stopped is a = 0')
-- off() restores.
F.pass({amount=1,engine=true,world=2}); assert(near(comp.density,0.05))
F.off(); assert(comp.density==0.02)
F.off(); assert(#writes==5,'Once')
-- EVE respawns in the same world (a new address, the same component): the original back first, so the thicker fog
-- is never read as the original.
F.pass({amount=1,engine=true,world=6}); assert(near(comp.density,0.05))
F.pass({amount=1,engine=true,world=7}); assert(near(comp.density,0.05),'Not thickened twice')
F.off(); assert(comp.density==0.02)
-- A new world looks the component up again, once; a map with no fog component looks once and writes nothing.
local before=finds
comp={density=0.01,alive=true}
F.pass({amount=1,engine=true,world=3}); F.pass({amount=1,engine=true,world=3})
assert(finds==before+1 and near(comp.density,0.025))
local none=comp
none.alive=false -- It died with its world.
comp=nil
F.pass({amount=1,engine=true,world=4}); F.pass({amount=1,engine=true,world=4}); assert(finds==before+2)
-- Leaving for a map that is no engine map: the old world's component is gone, nothing written to it.
comp=none; comp.alive=false
F.pass({amount=1,engine=false,world=5}); assert(near(none.density,0.025))
print('world.weather engine_fog_test ok')
