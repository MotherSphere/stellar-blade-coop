-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/rain/rain.lua over fake UE calls: the system and the screen drops spawned once on the camera manager's
-- root, the rate written on change only, the 1 s fade under cover and from off to on, photo mode, off() and a new
-- world.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rain=require('world.weather.rain.rain')
local spawned,destroyed,sets,shown,logs={},{},{},{},{}
local root,world={id=1},1 -- A component lives as long as the world it was spawned in.
local assets={[Rain.SYSTEM]={name='system'},[Rain.DROPS]={name='drops'}}
local function last(name) for i=#sets,1,-1 do if sets[i].name==name then return sets[i].value end end end
local function count(name) local n=0; for _,s in ipairs(sets) do if s.name==name then n=n+1 end end; return n end
-- UE4SS hands a new wrapper at each read: root() gives a fresh table each pass, told by its id.
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    root=function() return root and {id=root.id} end,address=function(r) return r.id end,
    spawn=function(asset,parent)
        local c={asset=asset,parent=parent,world=world,alive=true}; spawned[#spawned+1]=c; return c
    end,
    valid=function(c) return c and c.alive and c.world==world end,
    set=function(c,name,value) sets[#sets+1]={c=c,name=name,value=value} end,
    show=function(c,on) shown[#shown+1]={c=c,on=on} end,
    destroy=function(c) c.alive=false; destroyed[#destroyed+1]=c end}
local R=Rain.new(o)
local function near(a,b) return math.abs(a-b)<1e-6 end
-- Nothing to draw: nothing spawned.
R.pass({amount=0}); assert(#spawned==0)
-- Rain at 0.6, exposed: one system and the drops on the root, the rate RATE * 0.6, the user values once.
R.pass({amount=0.6})
assert(#spawned==2 and spawned[1].asset.name=='system' and spawned[2].asset.name=='drops')
assert(spawned[1].parent.id==root.id and spawned[2].parent.id==root.id)
assert(near(last('Rain Spawn Rate'),Rain.RATE*0.6) and near(last('Rain Distant Spawn Rate'),Rain.DISTANT*0.6))
assert(near(last('Rain Splash Spawn Rate'),Rain.SPLASH*0.6) and last('Snow Spawn Rate')==0)
assert(last('Spawn Radius')==1000 and last('Precipitation Spawn Radius')==600)
assert(last('Precipitation Max View Distance')==4000 and last('Rain Gravity Min')==-1000)
assert(last('Rain Gravity Max')==-1200 and last('Rain Lifetime Min')==0.3 and last('Rain Lifetime Max')==0.6)
assert(last('Rain Size Min')==0.2 and last('Rain Size Max')==0.4 and last('Rain Length Min')==10)
assert(last('Rain Length Max')==20 and last('Wind Direction')==60 and last('Wind Speed')==4)
-- A change under 0.02 writes nothing; one of 0.02 writes.
local n=count('Rain Spawn Rate')
R.pass({amount=0.61}); assert(count('Rain Spawn Rate')==n)
R.pass({amount=0.62}); assert(count('Rain Spawn Rate')==n+1 and near(last('Rain Spawn Rate'),Rain.RATE*0.62))
R.pass({amount=0.6}); assert(near(last('Rain Spawn Rate'),Rain.RATE*0.6))
-- Covered: the rate fades to 0 over 1 s (4 passes), the drops hide; exposed again, it fades back.
R.pass({amount=0.6,covered=true}); assert(near(last('Rain Spawn Rate'),Rain.RATE*0.45))
R.pass({amount=0.6,covered=true}); R.pass({amount=0.6,covered=true})
R.pass({amount=0.6,covered=true}); assert(last('Rain Spawn Rate')==0)
assert(shown[#shown].c==spawned[2] and shown[#shown].on==false)
R.pass({amount=0.6}); assert(near(last('Rain Spawn Rate'),Rain.RATE*0.15) and shown[#shown].on==true)
for _=1,3 do R.pass({amount=0.6}) end; assert(near(last('Rain Spawn Rate'),Rain.RATE*0.6))
assert(#spawned==2,'Nothing spawned again')
-- off to on fades: once the state stops drawing the rate goes to 0 over 1 s; the first pass after it draws again
-- starts from 0 and reaches the amount on the fourth.
for _=1,4 do R.pass({amount=0.6,stopped=true}) end; assert(last('Rain Spawn Rate')==0)
R.pass({amount=0.6}); assert(near(last('Rain Spawn Rate'),Rain.RATE*0.15))
for _=1,3 do R.pass({amount=0.6}) end; assert(near(last('Rain Spawn Rate'),Rain.RATE*0.6))
-- Photo mode hides the screen drops and keeps the falling rain.
local writes=count('Rain Spawn Rate')
R.pass({amount=0.6,photo=true}); assert(shown[#shown].c==spawned[2] and shown[#shown].on==false)
assert(count('Rain Spawn Rate')==writes,'The falling rain stays')
R.pass({amount=0.6}); assert(shown[#shown].on==true)
-- off restores every part: off() destroys the system and the drops.
R.off(); assert(#destroyed==2 and not spawned[1].alive and not spawned[2].alive)
R.off(); assert(#destroyed==2,'Once')
-- A new world (another root): the old components died with it; the next pass spawns them again at the current
-- amount, no fade.
R.pass({amount=0.6}); assert(#spawned==4 and near(last('Rain Spawn Rate'),Rain.RATE*0.6))
root,world={id=2},2
R.pass({amount=0.6}); assert(#spawned==6 and spawned[5].parent.id==root.id and near(last('Rain Spawn Rate'),Rain.RATE*0.6))
-- No camera manager root for a pass in the same world: the live ones are destroyed, not left raining unowned; the
-- root back, they come again once.
local gone=#destroyed
local keep=root
root=nil; R.pass({amount=0.6}); assert(#spawned==6 and #destroyed==gone+2)
root=keep; R.pass({amount=0.6}); R.pass({amount=0.6}); assert(#spawned==8 and #destroyed==gone+2)
-- The system not kept: one log line, the drops still come.
root,world={id=3},3; assets[Rain.SYSTEM]=nil
R.pass({amount=0.6}); R.pass({amount=0.6})
assert(#spawned==9 and spawned[9].asset.name=='drops')
local said=0
for _,l in ipairs(logs) do if l:find('not kept',1,true) then said=said+1 end end
assert(said==1,'One line')
-- off() with the drops alone (no system kept): the drops go too.
R.off(); assert(not spawned[9].alive,'The drops destroyed')
-- Falling snow: the same system's snow values once at the spawn, snow at 0.6 sets the snow rates and zero rain rates,
-- no screen drops. A kind change (one kind a spell) fades the old rate out over 1 s while the new one comes.
root,world={id=4},4; assets[Rain.SYSTEM]={name='system'}
assert(Rain.SNOW==2000 and Rain.SNOW_DISTANT==1000)
R.pass({amount=0,snow=0.6})
local sys=spawned[#spawned-1]
assert(sys.asset.name=='system' and spawned[#spawned].asset.name=='drops')
assert(last('Snow Gravity Min')==-100 and last('Snow Gravity Max')==-200 and last('Snow Turbulence')==100)
assert(last('Snow Size Min')==1 and last('Snow Size Max')==2)
assert(near(last('Snow Spawn Rate'),Rain.SNOW*0.6) and near(last('Snow Distant Spawn Rate'),Rain.SNOW_DISTANT*0.6))
assert(last('Rain Spawn Rate')==0 and last('Rain Distant Spawn Rate')==0 and last('Rain Splash Spawn Rate')==0)
assert(shown[#shown].c==spawned[#spawned] and shown[#shown].on==false,'No screen drops in snow')
-- Snow to rain: the snow rate goes 0.45, 0.3, 0.15, 0 of the full rate over 4 passes; the rain comes at once.
R.pass({amount=0.5,snow=0})
assert(near(last('Snow Spawn Rate'),Rain.SNOW*0.45) and near(last('Rain Spawn Rate'),Rain.RATE*0.5))
assert(shown[#shown].on==true)
R.pass({amount=0.5}); assert(near(last('Snow Spawn Rate'),Rain.SNOW*0.3))
R.pass({amount=0.5}); R.pass({amount=0.5}); assert(last('Snow Spawn Rate')==0 and last('Snow Distant Spawn Rate')==0)
local snows=count('Snow Spawn Rate')
R.pass({amount=0.5}); assert(count('Snow Spawn Rate')==snows,'Faded once')
-- Rain to snow the same way.
R.pass({amount=0,snow=0.8})
assert(near(last('Rain Spawn Rate'),Rain.RATE*0.375) and near(last('Snow Spawn Rate'),Rain.SNOW*0.8))
for _=1,3 do R.pass({amount=0,snow=0.8}) end; assert(last('Rain Spawn Rate')==0)
-- Covered, the snow fades as the rain does.
R.pass({amount=0,snow=0.8,covered=true}); assert(near(last('Snow Spawn Rate'),Rain.SNOW*0.6))
R.off(); assert(not sys.alive)
-- Wind on the falling rain and snow: Wind Speed 4 + 8w, written on a change of 0.05 or more.
root,world={id=5},5
R.pass({amount=0.5,wind=0.5}); assert(near(last('Wind Speed'),8))
local ws=count('Wind Speed')
R.pass({amount=0.5,wind=0.54}); assert(count('Wind Speed')==ws)
R.pass({amount=0.5,wind=1}); assert(count('Wind Speed')==ws+1 and near(last('Wind Speed'),12))
R.pass({amount=0.5}); assert(near(last('Wind Speed'),4))
R.off()
print('world.weather rain_test ok')
