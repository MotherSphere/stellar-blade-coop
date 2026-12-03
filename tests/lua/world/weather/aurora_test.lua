-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/aurora/aurora.lua over fake UE calls: one tagged component of SB's aurora mesh on day/night's sky host,
-- made at the first aurora night, faded with the star fade (Intensity and Opacity of its own instance), placed ahead of
-- EVE and moved after her, hidden by day, on an engine map, a stopped state and a night with no aurora; a Lua reload
-- finds the tagged component; a new host looks again; off() removes it.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Aurora=require('world.weather.aurora.aurora')
local logs,made,places,sets,destroyed={},0,{},{},{}
local fade,host,eve=0,nil,{X=0,Y=0,Z=0}
local MESH,MI={name='mesh'},{name='mi'}
local function new_host(at) return {at=at,components={},alive=true} end
local function component(h)
    return {host=h,alive=true,tags={Aurora.TAG},visible=true}
end
local o={log=function(l) logs[#logs+1]=l end,
    asset=function(p) return ({[Aurora.MESH]=MESH,[Aurora.MI]=MI})[p] end,
    host=function() return host end,
    fade=function() return fade end,
    address=function(a) return a.at end,
    where=function() return eve end,
    find=function(h)
        for _,c in ipairs(h.components) do if c.alive then return c end end
    end,
    make=function(h,mesh)
        assert(mesh==MESH)
        made=made+1
        local c=component(h)
        h.components[#h.components+1]=c
        return c
    end,
    place=function(c,at,rot,scale) places[#places+1]={c=c,at=at,rot=rot,scale=scale} end,
    set=function(c,mi,values) assert(mi==MI); sets[#sets+1]={c=c,v=values} end,
    show=function(c,on) c.visible=on end,
    valid=function(c) return c.alive and c.host.alive end,
    destroy=function(c) c.alive=false; destroyed[#destroyed+1]=c end}
local function s(t)
    local x={aurora=true,engine=false,stopped=false,world=1}
    for k,v in pairs(t or {}) do x[k]=v end
    return x
end
assert(Aurora.PATHS[1]==Aurora.MESH and Aurora.PATHS[2]==Aurora.MI)
local A=Aurora.new(o)
-- No host (a map without day/night): nothing made.
fade=1; A.pass(s()); assert(made==0)
-- A host by day: the aurora night has no fade yet, nothing made.
host=new_host(0x10); fade=0; A.pass(s()); A.pass(s()); assert(made==0)
-- Night (fade 0.5): one component, placed ahead of EVE, faded to half of its material's own values, shown.
fade=0.5; A.pass(s()); A.pass(s())
local c=host.components[1]
assert(made==1 and c.visible==true and #places==1 and #sets==1)
local p=places[1]
assert(p.at.X==Aurora.OFFSET.X and p.at.Y==Aurora.OFFSET.Y and p.at.Z==Aurora.OFFSET.Z)
assert(p.rot==Aurora.ROT and p.scale==Aurora.SCALE)
assert(sets[1].v.Intensity==Aurora.INTENSITY*0.5 and sets[1].v.Opacity==0.5,'Its own values times the fade')
-- The fade written on change only.
fade=0.75; A.pass(s()); A.pass(s()); assert(#sets==2 and sets[2].v.Intensity==Aurora.INTENSITY*0.75)
-- EVE walks: under Aurora.MOVE it stays; past it, it follows her.
eve={X=Aurora.MOVE-1,Y=0,Z=0}; A.pass(s()); assert(#places==1)
eve={X=Aurora.MOVE,Y=0,Z=500}; A.pass(s())
assert(#places==2 and places[2].at.X==Aurora.MOVE+Aurora.OFFSET.X and places[2].at.Z==500+Aurora.OFFSET.Z)
-- Dawn: hidden, not destroyed; dusk shows it again without a new one.
fade=0; A.pass(s()); assert(c.visible==false and c.alive)
fade=1; A.pass(s()); assert(c.visible==true and made==1)
-- A night with no aurora, a stopped state, an engine map: hidden.
A.pass(s({aurora=false})); assert(c.visible==false)
A.pass(s()); assert(c.visible==true)
A.pass(s({stopped=true})); assert(c.visible==false)
A.pass(s({engine=true})); assert(c.visible==false)
-- An engine map with no component yet makes none.
do
    local h2,f2=host,fade
    host=new_host(0x20); A.pass(s({engine=true})); assert(made==1 and #host.components==0)
    host,fade=h2,f2
    A.pass(s()); assert(c.visible==true and made==1,'Back on the first host: its component found by its tag')
end
-- A Lua reload: a new part finds the tagged component, hides it by day, makes no second one.
local B=Aurora.new(o)
fade=0; B.pass(s()); assert(made==1 and c.visible==false)
fade=1; B.pass(s()); assert(made==1 and c.visible==true and #sets>=3,'The found one gets its own fade')
-- The host dies with its sublevel: a new host gets its own component.
host.alive=false
local h3=new_host(0x30); host=h3; B.pass(s()); assert(made==2 and h3.components[1].visible==true)
-- off(): the component removed, then nothing more.
B.off(); assert(destroyed[#destroyed]==h3.components[1] and not h3.components[1].alive)
local n=#destroyed; B.off(); assert(#destroyed==n)
-- A make that fails: logged once, no retry in that host.
do
    local make=o.make
    o.make=function() error('no component added') end
    host=new_host(0x40)
    local C=Aurora.new(o)
    C.pass(s()); C.pass(s())
    local count=0
    for _,l in ipairs(logs) do if l:find('no aurora on this host',1,true) then count=count+1 end end
    assert(count==1,'Logged once')
    o.make=make
end
-- No mesh in the keep: nothing made, no error.
do
    local asset=o.asset
    o.asset=function() return nil end
    host=new_host(0x50)
    local C=Aurora.new(o)
    local before=made
    C.pass(s()); assert(made==before)
    o.asset=asset
end
print('weather aurora_test ok')
