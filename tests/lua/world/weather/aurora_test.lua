-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/aurora/aurora.lua over fake UE calls: one tagged component of SB's aurora mesh on day/night's sky host,
-- made at the first aurora night, faded with the star fade and a 60 s ramp (Intensity and Opacity of its own
-- instance), placed on +X of EVE and moved after her, shrunk inside a small dome's sphere, hidden by day, on an engine
-- map, a stopped state and a night with no aurora; a Lua reload finds the tagged component; a new host destroys the
-- old one and looks again; off() removes it.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Aurora=require('world.weather.aurora.aurora')
local RAMP=Aurora.RAMP
Aurora.RAMP=1 -- One pass from none to full, except in the ramp's own case, which puts RAMP back.
local logs,made,places,sets,destroyed,wheres={},0,{},{},{},0
local fade,host,dome,eve=0,nil,nil,{X=0,Y=0,Z=0}
local MESH,MI={name='mesh'},{name='mi'}
local function new_host(at) return {at=at,components={},alive=true} end
local function component(h)
    return {host=h,alive=true,tags={Aurora.TAG},visible=true}
end
local o={log=function(l) logs[#logs+1]=l end,
    asset=function(p) return ({[Aurora.MESH]=MESH,[Aurora.MI]=MI})[p] end,
    host=function() return host,dome and dome.root end,
    fade=function() return fade end,
    address=function(a) return a.at end,
    room=function(root) return dome and root==dome.root and dome.room or nil end,
    where=function() wheres=wheres+1; return eve end,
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
-- No host (a map without day/night): nothing made, EVE not read.
fade=1; A.pass(s()); assert(made==0 and wheres==0)
-- A host by day: the aurora night has no fade yet, nothing made, EVE not read.
host=new_host(0x10); fade=0; A.pass(s()); A.pass(s()); assert(made==0 and wheres==0)
-- No aurora, an engine map, a stopped state: EVE not read either.
fade=1; A.pass(s({aurora=false})); A.pass(s({engine=true})); A.pass(s({stopped=true})); assert(made==0 and wheres==0)
-- Night (fade 0.5): one component, placed on +X of EVE at SB's size, faded to half of its material's own values, shown.
fade=0.5; A.pass(s()); A.pass(s())
local c=host.components[1]
assert(made==1 and c.visible==true and #places==1 and #sets==1)
local p=places[1]
assert(p.at.X==Aurora.OFFSET.X and p.at.Y==Aurora.OFFSET.Y and p.at.Z==Aurora.OFFSET.Z)
assert(p.rot==Aurora.ROT and p.scale.X==Aurora.SCALE.X and p.scale.Y==Aurora.SCALE.Y and p.scale.Z==Aurora.SCALE.Z)
assert(sets[1].v.Intensity==Aurora.INTENSITY*0.5 and sets[1].v.Opacity==0.5,'Its own values times the fade')
-- The fade written on change only.
fade=0.75; A.pass(s()); A.pass(s()); assert(#sets==2 and sets[2].v.Intensity==Aurora.INTENSITY*0.75)
-- EVE walks: under Aurora.MOVE it stays; past it on X or on Y, it follows her; one place per move.
eve={X=Aurora.MOVE-1,Y=0,Z=0}; A.pass(s()); assert(#places==1)
eve={X=Aurora.MOVE,Y=0,Z=500}; A.pass(s())
assert(#places==2 and places[2].at.X==Aurora.MOVE+Aurora.OFFSET.X and places[2].at.Z==500+Aurora.OFFSET.Z)
A.pass(s()); assert(#places==2,'No place again where she stands')
eve={X=Aurora.MOVE,Y=Aurora.MOVE-1,Z=500}; A.pass(s()); assert(#places==2)
eve={X=Aurora.MOVE,Y=Aurora.MOVE,Z=500}; A.pass(s())
assert(#places==3 and places[3].at.Y==Aurora.MOVE+Aurora.OFFSET.Y,'Past MOVE on Y: it follows her')
A.pass(s()); assert(#places==3)
-- Dawn: hidden, not destroyed; dusk shows it again without a new one.
fade=0; A.pass(s()); assert(c.visible==false and c.alive)
fade=1; A.pass(s()); assert(c.visible==true and made==1)
-- A night with no aurora, a stopped state, an engine map: hidden.
A.pass(s({aurora=false})); assert(c.visible==false)
A.pass(s()); assert(c.visible==true)
A.pass(s({stopped=true})); assert(c.visible==false)
A.pass(s({engine=true})); assert(c.visible==false)
A.pass(s()); assert(c.visible==true)
-- A new host (a dome's sublevel came): the old host's component destroyed, none made on an engine map.
do
    local h1=host
    host=new_host(0x20); A.pass(s({engine=true}))
    assert(not c.alive and destroyed[#destroyed]==c and made==1 and #host.components==0,'The old one destroyed')
    host=h1
    A.pass(s()); assert(made==2 and h1.components[2].visible==true,'Back on the first host: a new one')
    c=h1.components[2]
end
-- A new world on the same host address: looked for again (none found, the old one destroyed), a new one made.
A.pass(s({world=2})); assert(made==3 and not c.alive and host.components[3].visible==true)
c=host.components[3]
-- The component dies while the host address stays: a new one made.
c.alive=false; A.pass(s({world=2})); assert(made==4 and host.components[4].visible==true)
c=host.components[4]
-- A Lua reload: a new part finds the tagged component, hides it by day, makes no second one.
local B=Aurora.new(o)
fade=0; B.pass(s({world=2})); assert(made==4 and c.visible==false)
fade=1; B.pass(s({world=2})); assert(made==4 and c.visible==true,'The found one shown')
assert(sets[#sets].c==c and sets[#sets].v.Opacity==1,'The found one gets its own fade')
-- The host dies with its sublevel: a new host gets its own component.
host.alive=false
local h3=new_host(0x30); host=h3; B.pass(s({world=2})); assert(made==5 and h3.components[1].visible==true)
-- off(): the component removed, then nothing more.
B.off(); assert(destroyed[#destroyed]==h3.components[1] and not h3.components[1].alive)
local n=#destroyed; B.off(); assert(#destroyed==n)
-- A dome whose sphere is small (the Wasteland's 14.3 km): the curtain shrinks with EVE's distance from its centre,
-- never below SMALLEST; a big dome keeps SB's size.
do
    assert(Aurora.fit(nil,{X=0,Y=0})==1)
    assert(Aurora.fit({X=0,Y=0,R=102400000},{X=5000000,Y=0})==1,'Matrix 11: 1024 km')
    local R=1433600
    assert(Aurora.fit({X=0,Y=0,R=R},{X=0,Y=0})==1,'At the centre: SB\'s size fits')
    local k=Aurora.fit({X=0,Y=0,R=R},{X=300000,Y=400000})
    assert(math.abs(k-(R-500000-Aurora.MARGIN)/Aurora.REACH)<1e-9 and k<0.75,'5 km off centre')
    assert(Aurora.fit({X=0,Y=0,R=R},{X=1400000,Y=0})==Aurora.SMALLEST,'At its edge: the smallest')
    -- Placed shrunk: the offset and the scale times k, the room read once a host.
    host=new_host(0x60); dome={root={name='root'},room={X=0,Y=0,R=R}}; eve={X=300000,Y=400000,Z=1000}
    local D=Aurora.new(o)
    D.pass(s()); k=Aurora.fit(dome.room,eve)
    local q=places[#places]
    assert(q.at.X==eve.X+Aurora.OFFSET.X*k and q.at.Z==eve.Z+Aurora.OFFSET.Z*k and q.scale.Y==Aurora.SCALE.Y*k)
    D.off(); dome=nil; eve={X=0,Y=0,Z=0}
end
-- The ramp: 60 s of 250 ms passes from none to full once the aurora runs, as long back once it stops.
do
    Aurora.RAMP=RAMP
    host=new_host(0x70); fade=1
    local R=Aurora.new(o)
    R.pass(s()); local cc=host.components[1]
    local v=sets[#sets].v.Opacity
    assert(math.abs(v-RAMP)<1e-9 and cc.visible==true,'One step in')
    for _=2,240 do R.pass(s()) end
    assert(math.abs(sets[#sets].v.Opacity-1)<1e-9,'Full after 60 s')
    R.pass(s({aurora=false})); assert(cc.visible==true and sets[#sets].v.Opacity<1,'Fading out, still shown')
    for _=2,240 do R.pass(s({aurora=false})) end
    assert(cc.visible==false,'Gone after 60 s')
    R.off(); Aurora.RAMP=1
end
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
