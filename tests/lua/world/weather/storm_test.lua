-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/storm/storm.lua over fake UE calls: one strike per new bolt counter at its distance in a direction
-- hashed from the counter, thunder once after the delay of game/worldclock.h's thunder_ms with the cue of its
-- distance, nothing twice, nothing after a Lua reload past the delay, no strike in a held sky, off().
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Storm=require('world.weather.storm.storm')
-- thunder_ms: worldclock_test's three cases.
assert(Storm.thunder_ms(300)==1000 and Storm.thunder_ms(3000)==5000 and Storm.thunder_ms(1029)==3000)
local strikes,played,destroyed,logs={},{},{},{}
local cam={X=100,Y=200,Z=300}
local assets={}
for _,p in ipairs(Storm.PATHS) do assets[p]={path=p} end
local o={log=function(l) logs[#logs+1]=l end,asset=function(p) return assets[p] end,
    camera=function() return cam end,
    spawn=function(fx,at) local c={fx=fx,at=at,alive=true}; strikes[#strikes+1]=c; return c end,
    play=function(cue) played[#played+1]=cue.path end,
    valid=function(c) return c.alive end,
    destroy=function(c) c.alive=false; destroyed[#destroyed+1]=c end}
local S=Storm.new(o)
local function near(a,b) return math.abs(a-b)<1e-6 end
-- No bolt: nothing.
S.pass({}); S.pass({bolt={n=0,age=0,m=0}}); assert(#strikes==0 and #played==0)
-- A new bolt 1029 m away: one strike there, in the direction hashed from its counter; thunder at 3000 ms, Mid.
S.pass({bolt={n=7,age=100,m=1029}})
assert(#strikes==1 and #played==0)
local deg=Storm.heading(7)
assert(deg>=0 and deg<360 and Storm.heading(7)==deg and Storm.heading(8)~=deg)
local r=math.rad(deg)
assert(near(strikes[1].at.X,100+102900*math.cos(r)) and near(strikes[1].at.Y,200+102900*math.sin(r)))
assert(strikes[1].at.Z==300 and strikes[1].fx.path==Storm.STRIKES[2]) -- Odd counters take _2.
S.pass({bolt={n=7,age=2999,m=1029}}); assert(#played==0 and #strikes==1)
S.pass({bolt={n=7,age=3000,m=1029}}); assert(#played==1 and played[1]==Storm.MID)
S.pass({bolt={n=7,age=3250,m=1029}}); assert(#played==1 and #strikes==1,'The same counter never plays twice')
-- Close under 800 m, Far from 1800 m.
S.pass({bolt={n=8,age=0,m=799}}); S.pass({bolt={n=8,age=2400,m=799}})
assert(played[2]==Storm.CLOSE and strikes[2].fx.path==Storm.STRIKES[1])
S.pass({bolt={n=9,age=0,m=1800}}); S.pass({bolt={n=9,age=5300,m=1800}}); assert(played[3]==Storm.FAR)
-- A strike lasts Storm.LIFE passes, then goes.
for _=1,Storm.LIFE do S.pass({bolt={n=9,age=5300,m=1800}}) end
assert(not strikes[1].alive and not strikes[2].alive and not strikes[3].alive)
-- A Lua reload with the age past the delay: nothing plays, no strike.
local S2=Storm.new(o)
local n=#strikes
S2.pass({bolt={n=9,age=6000,m=1800}}); S2.pass({bolt={n=9,age=6250,m=1800}})
assert(#played==3 and #strikes==n)
-- A held sky (photo mode): no strike; the thunder still follows.
S.pass({bolt={n=10,age=50,m=300},held=true}); assert(#strikes==n)
S.pass({bolt={n=10,age=1000,m=300},held=true}); assert(#played==4 and played[4]==Storm.CLOSE)
-- A stopped state: nothing.
S.pass({bolt={n=11,age=50,m=300},stopped=true}); S.pass({bolt={n=11,age=1000,m=300},stopped=true})
assert(#strikes==n and #played==4)
-- A stop inside a thunder's delay (a training room): no late thunder when the weather draws again.
S.pass({bolt={n=13,age=50,m=1029}}); assert(#strikes==n+1)
S.pass({bolt={n=13,age=1000,m=1029},stopped=true})
S.pass({bolt={n=13,age=20000,m=1029}}); assert(#played==4,'No thunder after a stop')
for _=1,Storm.LIFE do S.pass({}) end
n=#strikes
-- Not kept: one log line, no call.
assets[Storm.STRIKES[1]]=nil
S.pass({bolt={n=12,age=50,m=300}}); S.pass({bolt={n=14,age=50,m=300}})
assert(#strikes==n)
local said=0
for _,l in ipairs(logs) do if l:find('not kept',1,true) then said=said+1 end end
assert(said==1)
-- off() removes the strikes still there.
assets[Storm.STRIKES[1]]=assets[Storm.STRIKES[2]]
S.pass({bolt={n=16,age=50,m=300}}); assert(#strikes==n+1 and strikes[n+1].alive)
S.off(); assert(not strikes[n+1].alive)
S.pass({bolt={n=16,age=1000,m=300}}); assert(#strikes==n+1,'Off forgets nothing it played')
print('world.weather storm_test ok')
