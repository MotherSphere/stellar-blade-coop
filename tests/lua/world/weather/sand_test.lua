-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/air/sand.lua over fake UE calls: dust and sand wind on the camera root with their spawn rates scaled
-- by the amount, the sandstorm sound, SB's story sandstorm volume read every 2 s in the Great Desert, off() removes
-- both systems and the sound.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Sand=require('world.weather.air.sand')
local sets,spawned,played,logs,finds,reads={},{},{},{},0,0
local world=1
local assets={[Sand.DUST]={name='dust'},[Sand.WIND]={name='wind'},[Sand.SOUND]={name='sound'}}
local root={at=0x100}
local active=true
local volume={name='Base_FogArea'}
local function last(c,name)
    for i=#sets,1,-1 do if sets[i].c==c and sets[i].name==name then return sets[i].value end end
end
local function near(a,b) return a and math.abs(a-b)<1e-6 end
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    root=function() return root end,address=function(r) return r.at end,
    spawn=function(fx,r) local c={fx=fx,root=r,alive=true,world=world}; spawned[#spawned+1]=c; return c end,
    play=function(cue) local c={cue=cue,alive=true,world=world}; played[#played+1]=c; return c end,
    valid=function(c) return c and c.alive and c.world==world end,
    set=function(c,name,v) sets[#sets+1]={c=c,name=name,value=v} end,
    destroy=function(c) c.alive=false end,
    find=function(path) finds=finds+1; return path==Sand.VOLUMES[1] and volume or nil end,
    active=function(v) reads=reads+1; assert(v==volume); return active end}
local S=Sand.new(o)
local function pass(t) t.world=t.world or 1; S.pass(t) end
-- No sand: nothing spawned, nothing played; outside the Great Desert no volume is looked up.
pass({sand=0,region='matrix13'}); assert(#spawned==0 and #played==0 and finds==0 and S.sb()==false)
-- Sand 0.5 in Matrix XIII: the dust (SpawnRate 6 * a) and the sand wind (Particles_SpawnRate 40 * a, Mesh_SpawnRate
-- 2 * a) on the camera root, the sandstorm sound once.
pass({sand=0.5,region='matrix13'})
assert(#spawned==2 and spawned[1].fx.name=='dust' and spawned[2].fx.name=='wind' and spawned[1].root==root)
assert(near(last(spawned[1],'SpawnRate'),3) and near(last(spawned[2],'Particles_SpawnRate'),20))
assert(near(last(spawned[2],'Mesh_SpawnRate'),1) and #played==1 and played[1].cue.name=='sound')
-- A change under 0.02 writes nothing; 0.02 writes once; the sound plays again only when its component is gone.
local n=#sets
pass({sand=0.51,region='matrix13'}); assert(#sets==n and #spawned==2 and #played==1)
pass({sand=0.52,region='matrix13'}); assert(#sets==n+3 and near(last(spawned[1],'SpawnRate'),3.12))
played[1].alive=false
pass({sand=0.52,region='matrix13'}); assert(#played==2)
-- Stopped (the state draws nothing, SB's sandstorm stood ours down): both systems and the sound go.
pass({sand=0.52,region='matrix13',stopped=true})
assert(not spawned[1].alive and not spawned[2].alive and not played[2].alive)
-- Covered: the same, back outside they come again.
pass({sand=0.8,region='matrix13'}); assert(#spawned==4 and #played==3)
pass({sand=0.8,region='matrix13',covered=true}); assert(not spawned[3].alive and not played[3].alive)
pass({sand=0.8,region='matrix13'}); assert(#spawned==6 and spawned[5].alive)
-- Another camera root: the old systems go, new ones hang on the new root.
root={at=0x200}
pass({sand=0.8,region='matrix13'}); assert(not spawned[5].alive and #spawned==8 and spawned[7].root==root)
-- The Great Desert: SB's story sandstorm volume, looked up once per world, read at once and then every 8 passes (2 s).
world=2
pass({sand=0.8,region='desert',world=2}); assert(finds==1 and reads==1 and S.sb()==true)
for _=1,7 do pass({sand=0.8,region='desert',world=2}) end
assert(finds==1 and reads==1)
active=false
pass({sand=0.8,region='desert',world=2}); assert(reads==2 and S.sb()==false)
-- A volume whose read fails: one log line, read as off in this world.
o.active=function() error('gone') end
for _=1,8 do pass({sand=0.8,region='desert',world=2}) end
assert(S.sb()==false)
local said=0
for _,l in ipairs(logs) do if l:find('unreadable',1,true) then said=said+1 end end
assert(said==1)
-- A Great Desert world without the volume: one log line, never looked up again in that world.
world=3; finds=0
o.find=function() finds=finds+1 end
for _=1,9 do pass({sand=0.8,region='desert',world=3}) end
assert(finds==1 and S.sb()==false)
said=0
for _,l in ipairs(logs) do if l:find('no SB sandstorm volume',1,true) then said=said+1 end end
assert(said==1)
-- off() removes both systems and the sound, once.
pass({sand=0.8,region='matrix13',world=3}); local d,w,s=spawned[#spawned-1],spawned[#spawned],played[#played]
assert(d.alive and w.alive and s.alive)
S.off(); assert(not d.alive and not w.alive and not s.alive)
-- An asset not kept: one log line, the others still drawn.
local S2=Sand.new(o); assets[Sand.WIND]=nil
S2.pass({sand=0.5,world=3}); S2.pass({sand=0.6,world=3})
said=0
for _,l in ipairs(logs) do if l:find(Sand.WIND,1,true) then said=said+1 end end
assert(said==1 and spawned[#spawned].fx.name=='dust' and spawned[#spawned].alive)
print('world.weather sand_test ok')
