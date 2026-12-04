-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/daynight/lamps.lua over fake streaming levels: nothing written by day while SB's look is the day side; the
-- night side written once at dusk and the day side at dawn; SB's own write put back within 2 s; the day side given back
-- at an off (a level SB changed meanwhile left to it); nothing written during Xion's story night or while its power
-- is off in the story; a level that raises left alone; the rows of rule.lua; SBO Xion's levels, which start shown with
-- no SB sequence to hide them, put on the day side while the sky is not ours.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rule=require('world.daynight.rule')
local Lamps=require('world.daynight.lamps')

local printed={}
local function count_logged(pattern)
    local n=0
    for _,m in ipairs(printed) do if m:find(pattern,1,true) then n=n+1 end end
    return n
end
-- A streaming level: bShouldBeVisible read through reflection, SetShouldBeVisible counted.
local function new_level(shown)
    local l={shown=shown,writes=0}
    return setmetatable(l,{__index=function(self,k)
        if k=='type' then return function() return 'UObject' end end
        if k=='IsValid' then return function() return not rawget(self,'gone') end end
        if k=='bShouldBeVisible' then
            if rawget(self,'raises') then error('read failed') end
            return rawget(self,'shown')
        end
        if k=='SetShouldBeVisible' then
            return function(me,v) me.shown,me.writes=v,me.writes+1 end
        end
    end})
end

local row=Rule.MAPS['/game/art/bg/worldmap/level_p/e04']
local night1,night2=row.lamps.night[1],row.lamps.night[2]
local day1,day2=row.lamps.day[1],row.lamps.day[2]
-- SB's phase 3 by day (EnvObj_Xion01_Light_Phase3): night levels hidden, day levels shown, the power-off level hidden.
local levels
local function phase3()
    levels={[night1]=new_level(false),[night2]=new_level(false),[day1]=new_level(true),[day2]=new_level(true),
        [row.lamps.power]=new_level(false)}
end
local function writes()
    local n=0
    for _,l in pairs(levels) do n=n+l.writes end
    return n
end
local o={log=function(m) printed[#printed+1]=m end,level=function(package) return levels[package] end}
local function night_side()
    return levels[night1].shown==true and levels[night2].shown==true and levels[day1].shown==false
        and levels[day2].shown==false
end
local function day_side()
    return levels[night1].shown==false and levels[night2].shown==false and levels[day1].shown==true
        and levels[day2].shown==true
end

-- 1. The rows: vanilla Xion's two night levels, its two day light levels and the story's power-off level; SBO Xion's
--    two night levels only (its pak streams them, Task 10.3).
assert(#row.lamps.night==2 and #row.lamps.day==2 and row.lamps.power:find('E04_Area02_Light_OFF_VER$'))
assert(night1:find('E04_Area02_Light_Night$') and night2:find('E04_Area04_Light_Night$'))
assert(day1:find('E04_Area02_Light_A_01$') and day2:find('E04_Area04_Light_A_01$'))
local sbo=Rule.MAPS['/game/sbo_world/xion_p'].lamps
assert(#sbo.night==2 and sbo.day==nil and sbo.power==nil and sbo.alone==true)

-- 2. By day on SB's day side: the levels found, one line; nothing written.
phase3()
local L=Lamps.new(o,row.lamps)
assert(count_logged('daynight: lamp levels: 4 of 4 found, the power level found')==1,printed[#printed])
L.pass(true,false,false); for _=1,20 do L.pass(true,false,false) end
assert(writes()==0 and day_side())

-- 3. Dusk: the night side written at once, one line; the next passes write nothing.
L.pass(true,true,false)
assert(night_side() and writes()==4 and count_logged('daynight: lamps lit, 4 levels written')==1)
for _=1,20 do L.pass(true,true,false) end
assert(writes()==4)

-- 4. SB plays its day sequence while it is our night (a load): put back within 8 passes (2 s), one line.
levels[night1].shown,levels[day1].shown=false,true
for _=1,8 do L.pass(true,true,false) end
assert(night_side() and writes()==6 and count_logged('daynight: lamps lit, 2 levels written')==1)

-- 5. Dawn: the day side written at once.
L.pass(true,false,false)
assert(day_side() and writes()==10 and count_logged('daynight: lamps out, 4 levels written')==1)

-- 6. An off at night (coop off, sky off): the day side given back; a level SB changed meanwhile is left to it.
L.pass(true,true,false); assert(night_side() and writes()==14)
levels[night2].shown=false -- SB's own write.
L.pass(false,false,false)
assert(levels[night1].shown==false and levels[day1].shown==true and levels[day2].shown==true and writes()==17)
assert(count_logged('daynight: lamps given back to SB, 3 levels written')==1)
for _=1,20 do L.pass(false,false,false) end; assert(writes()==17)
-- A Lua reload at night: the new load finds the night side, takes it as its own and gives the day side back at an off.
phase3(); levels[night1].shown,levels[night2].shown,levels[day1].shown,levels[day2].shown=true,true,false,false
local R=Lamps.new(o,row.lamps); R.pass(true,true,false); assert(writes()==0)
R.pass(false,false,false); assert(day_side() and writes()==4)

-- 7. Xion's story night (held): nothing written, the levels SB's; the next live night writes again.
phase3(); L=Lamps.new(o,row.lamps)
L.pass(true,true,false); assert(writes()==4)
levels[night1].shown,levels[day1].shown=true,false -- As SB's night sequence leaves them.
L.pass(false,false,true); for _=1,20 do L.pass(false,false,true) end
assert(writes()==4 and count_logged('daynight: lamps left to SB (story night)')==1)
levels[night2].shown,levels[day2].shown=false,true -- SB's day sequence at the end of it.
L.pass(true,true,false); assert(night_side() and writes()==6)

-- 8. Xion's power is off in the story (SB's Phase1 or Phase2 shows E04_Area02_Light_OFF_VER): nothing written at night,
--    one line; the power back, the lamps light at the next look.
phase3(); levels[row.lamps.power].shown=true
L=Lamps.new(o,row.lamps)
for _=1,20 do L.pass(true,true,false) end
assert(writes()==0 and count_logged("daynight: lamps left to SB (Xion's power is off in the story)")==1)
levels[row.lamps.power].shown=false
for _=1,8 do L.pass(true,true,false) end
assert(night_side() and writes()==4)
-- The power level missing on a row that names it: never lit.
phase3(); levels[row.lamps.power]=nil
L=Lamps.new(o,row.lamps)
assert(count_logged('daynight: lamp levels: 4 of 4 found, the power level missing')==1)
L.pass(true,true,false); assert(writes()==0)

-- 9. A level that raises on its read: logged once, left alone in this world; the others written.
phase3(); levels[night2].raises=true
L=Lamps.new(o,row.lamps)
L.pass(true,true,false); for _=1,20 do L.pass(true,true,false) end
assert(levels[night1].shown==true and levels[day1].shown==false and levels[day2].shown==false and writes()==3)
assert(count_logged('E04_Area04_Light_Night is unreadable')==1)

-- 10. SBO Xion's row: no power level, its night levels lit at night, hidden at an off.
levels={[sbo.night[1]]=new_level(true),[sbo.night[2]]=new_level(true)}
L=Lamps.new(o,sbo)
assert(count_logged('daynight: lamp levels: 2 of 2 found')>=1)
L.pass(true,false,false); assert(levels[sbo.night[1]].shown==false and writes()==2)
L.pass(true,true,false); assert(levels[sbo.night[1]].shown==true and writes()==4)
L.pass(false,false,false); assert(levels[sbo.night[1]].shown==false and levels[sbo.night[2]].shown==false)
-- None streamed (SBO Xion's pak before Task 10.3): nothing to do.
levels={}
L=Lamps.new(o,sbo); L.pass(true,true,false); L.pass(false,false,false)
assert(count_logged('daynight: lamp levels: 0 of 2 found')==1)

-- 11. SBO Xion: its always-loaded lamp levels start shown and no SB sequence plays there. With the sky never ours
--     (daynight=off in solo) the day side is written in the first pass, one line, then nothing; the sky ours at night
--     lights them; not ours again, the day side.
levels={[sbo.night[1]]=new_level(true),[sbo.night[2]]=new_level(true)}
local out=count_logged('daynight: lamps out, 2 levels written')
L=Lamps.new(o,sbo)
L.pass(false,false,false)
assert(levels[sbo.night[1]].shown==false and levels[sbo.night[2]].shown==false and writes()==2)
assert(count_logged('daynight: lamps out, 2 levels written')==out+1)
for _=1,20 do L.pass(false,false,false) end; assert(writes()==2)
L.pass(true,true,false); assert(levels[sbo.night[1]].shown==true and levels[sbo.night[2]].shown==true and writes()==4)
L.pass(false,false,false); assert(levels[sbo.night[1]].shown==false and levels[sbo.night[2]].shown==false and writes()==6)
print('lamps_test ok')
