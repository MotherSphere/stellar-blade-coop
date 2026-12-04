-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The day/night cycle's map table and rules (world/daynight/rule.lua): the rows, the order of the rules, the native
-- status line, the command's hour, the sky dressing for an elevation, SkyCreator's time and the third-party plugin's
-- path; Xion's night twins from E04_ENV_VOL's volumes (e04_volumes.lua).
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rule=require('world.daynight.rule')

-- 1. The table: every row of the design, the fixed ones, an unknown map.
local W='/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p'
assert(Rule.row(W).cycle=='on' and Rule.row(W).hz==8 and Rule.row(W).heading==0 and Rule.row(W).sky=='real')
assert(Rule.row('/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p').hz==2)
local E04='/game/art/bg/worldmap/level_p/e04'
assert(Rule.row(E04).heading==205 and Rule.row(E04).sky=='painted')
local T=Rule.row('/game/sbo_lobby/lobby_terrace')
assert(T.cycle=='on' and T.hz==8 and T.heading==65 and T.sky=='engine' and T.terrace==true and T.engine.sun=='Sun')
assert(T.engine.sky=='SkyLight')
-- SBO Xion follows the clock like Xion: its pak streams SB's E04_SkySphere_01, so the same painted domes.
local SX=Rule.row('/game/sbo_world/xion_p')
assert(SX.cycle=='on' and SX.hz==8 and SX.heading==205 and SX.sky=='painted' and SX.stars=='night_dome')
assert(SX.day_dome==Rule.row(E04).day_dome and SX.night_dome==Rule.row(E04).night_dome and SX.flag==nil)
assert(Rule.row('/game/dlc_2/art/bg/worldmap_nk/nk_p').cycle=='fixed')
assert(Rule.row('/game/sbo_lobby/lobby_hotel').heading==308 and Rule.row('/game/sbo_lobby/lobby_hotel').sky=='engine')
assert(Rule.row('/game/somewhere/else')==nil and Rule.row(nil)==nil)
for map,row in pairs(Rule.MAPS) do -- Keys as U.map_of gives them; each open row complete for its kind of sky.
    assert(map==map:lower(),map)
    if row.cycle=='on' then
        assert(row.hz>=0 and row.hz<=30 and row.heading>=0 and row.heading<=359,map)
        assert((row.sky=='real')==(row.domes~=nil and #row.domes>0),map)
        assert((row.sky=='engine')==(row.engine~=nil),map)
    else
        assert(row.cycle=='fixed',map)
    end
end
assert(#Rule.row('/game/art/bg/worldmap/level_p/b07').domes==4,'Spire 4: four domes')
local X=Rule.row('/game/art/bg/worldmap/level_p/e04')
assert(X.day_dome and X.night_dome and X.flag and X.stars=='night_dome')
assert(Rule.row('/game/art/bg/worldmap_dlc_01/level_p/mxiii_p').engine.ppv=='Z0_PPV_Desert')
assert(Rule.row('/game/sbo_lobby/lobby_foyer').engine.ppv==nil)
-- The weather regions (the shared core/regions.lua) mark the same maps engine as this table's sky='engine' rows.
local Regions=require('core.regions')
for map,row in pairs(Rule.MAPS) do
    if row.sky=='engine' then assert(Regions.of(map) and Regions.of(map).engine,map) end
end
for map,region in pairs(Regions.MAPS) do
    assert(region.engine==(Rule.row(map)~=nil and Rule.row(map).sky=='engine'),map)
end
-- 2. The rules, in their order.
local s={setting=true,map=W}
assert(Rule.decide(s)=='sky cycle 8 0' and select(2,Rule.decide(s))=='clock')
assert(select(2,Rule.decide({setting=false,map=W}))=='daynight=off' and Rule.decide({setting=false,map=W})=='sky off')
assert(Rule.decide({setting=true,test='off',map=W})=='sky off' and Rule.decide({setting=true})=='sky off')
assert(select(2,Rule.decide({setting=true,test='off',map=W}))=='coop daynight off')
assert(select(2,Rule.decide({setting=true}))=='no map')
assert(Rule.decide({setting=true,map='/game/art/bg/worldmap/level_p/c05'})=='sky off')
assert(select(2,Rule.decide({setting=true,map='/game/somewhere/else'}))=='fixed map')
assert(Rule.decide({setting=true,map=W,lobby=true})=='sky off')
assert(Rule.decide({setting=true,map=W,story_night=true})=='sky off')
assert(select(2,Rule.decide({setting=true,map=W,lobby=true,story_night=true}))=='SBO lobby')
-- SB's screens, talks and cutscenes change nothing: the cycle's light holds through them.
assert(Rule.decide({setting=true,map=W,screen=true,cutscene=true})=='sky cycle 8 0')
assert(select(2,Rule.decide({setting=true,map=W,screen=true,cutscene=true}))=='clock')
assert(select(2,Rule.decide({setting=true,map=W,story_night=true,photo=true}))=='Xion story night',
    "Xion's story night beats photo mode")
assert(Rule.decide({setting=true,map=W,photo=true,cutscene=true})=='sky hold','Photo mode holds through a cutscene')
assert(Rule.decide({setting=true,map=W,photo=true,night=true})=='sky hold','Photo mode holds whatever the hour')
assert(select(2,Rule.decide({setting=true,map=W,photo=true}))=='photo mode')
assert(Rule.decide({setting=true,map=W,frozen=true,cutscene=true})=='sky hold',
    'Our held pause holds through a cutscene')
assert(select(2,Rule.decide({setting=true,map=W,frozen=true}))=="another player's pause")
assert(Rule.decide({setting=true,map=W,pinned=810,night=true})=='sky hour 810 8 0','A test pin beats Night Operation')
assert(select(2,Rule.decide({setting=true,map=W,pinned=810}))=='pinned')
assert(Rule.decide({setting=true,map=W,night=true})=='sky hour 0 8 0')
assert(select(2,Rule.decide({setting=true,map=W,night=true}))=='Night Operation')
assert(Rule.decide({setting=true,map='/game/art/bg/worldmap/level_p/e04'})=='sky cycle 8 205')
-- A private match's pinned hour: under photo mode and another player's pause, over Night Operation; a test pin wins.
assert(Rule.decide({setting=true,map=W,match_hour=570})=='sky hour 570 8 0')
assert(select(2,Rule.decide({setting=true,map=W,match_hour=570}))=='match hour')
assert(Rule.decide({setting=true,map=W,match_hour=570,night=true})=='sky hour 570 8 0')
assert(Rule.decide({setting=true,map=W,match_hour=570,photo=true})=='sky hold')
assert(Rule.decide({setting=true,map=W,match_hour=570,frozen=true})=='sky hold')
assert(Rule.decide({setting=true,map=W,match_hour=570,pinned=60})=='sky hour 60 8 0')
assert(Rule.decide({setting=false,solo=false,map=W,match_hour=0})=='sky hour 0 8 0','A match is never solo')
-- The client's zone type (the native sky line's zt): Boss Challenge (5) and the training room (2) keep SB's light;
-- SBO's halls (engine rows on type-5 zones) keep the cycle; no zone read changes nothing.
assert(Rule.decide({setting=true,map=W,zt=5})=='sky off' and select(2,Rule.decide({setting=true,map=W,zt=5}))==
    'Boss Challenge')
assert(Rule.decide({setting=true,solo=false,map=W,zt=5})=='sky off','In an online session too')
assert(Rule.decide({setting=true,map='/game/sbo_lobby/lobby_hotel',zt=5})=='sky cycle 8 308','A hall stays on')
-- SBO Xion's Zone_SBO_Xion is a type-5 zone too (world/maps/sboxion/data.lua's ZoneTable row): it keeps the cycle.
assert(Rule.decide({setting=true,map='/game/sbo_world/xion_p',zt=5})=='sky cycle 8 205','SBO Xion stays on')
assert(Rule.decide({setting=true,map=W,zt=2})=='sky off' and select(2,Rule.decide({setting=true,map=W,zt=2}))==
    'training room')
assert(Rule.decide({setting=true,map=W,zt=nil})=='sky cycle 8 0' and Rule.decide({setting=true,map=W,zt=1})==
    'sky cycle 8 0')
-- daynight=off and coop daynight off count in solo only (nil: no link, solo): online sessions, matches and the realm
-- keep the cycle.
assert(Rule.decide({setting=false,solo=false,map=W})=='sky cycle 8 0')
assert(select(2,Rule.decide({setting=false,solo=false,map=W}))=='clock')
assert(Rule.decide({setting=false,solo=true,map=W})=='sky off')
assert(Rule.decide({setting=true,test='off',solo=false,map=W})=='sky cycle 8 0')
assert(Rule.decide({setting=true,test='off',solo=true,map=W})=='sky off')
assert(Rule.decide({setting=false,solo=false,map=W,photo=true})=='sky hold')
assert(select(2,Rule.decide({setting=false,solo=false}))=='no map')
-- Solo (a copy of world/weather/rule.lua's cases): no linked member, no match, no realm.
assert(Rule.solo({mode='none',members={}}))
assert(not Rule.solo({mode='host',members={{id='1',linked=true}}}))
assert(not Rule.solo({mode='guest',members={{id='1',linked=true},{id='2',linked=false}}}))
assert(Rule.solo({mode='host',members={{id='1',linked=false}}}),'Hosting with nobody linked')
assert(not Rule.solo({mode='none',members={},match={state='searching'}}),'A match')
assert(not Rule.solo({mode='none',members={},realm=true}),'The realm')
assert(Rule.solo({}),'Nothing known: no link')
-- 3. The status line; an older DLL (Review Focus 2).
local n=Rule.native('engine=on\nsky=cycle h=0.0000 el=-30.0 le=30.000 ly=0.000 k=0.150 moon=1 amb=0.200 eve=0.500 '
    ..'ev=-1.00 tint=0.70,0.80,1.00 n=114 lit=20 seen=0\nslot=none\n')
assert(n.state=='cycle' and n.el==-30 and n.le==30 and n.k==0.15 and n.moon==true and n.seen==false and n.lit==20)
assert(n.tint[1]==0.7 and n.tint[3]==1 and n.h==0 and n.n==114 and n.ev==-1 and n.amb==0.2)
assert(n.zt==nil,'A line with no zone type')
assert(Rule.native('sky=off h=12.0000 el=65.0 n=0 lit=0 seen=0 zt=5').zt==5)
assert(Rule.native('sky=off h=12.0000 el=65.0 n=0 lit=0 seen=0 zt=-').zt==nil,'- before any read')
assert(Rule.native('engine=on\nslot=none\n')==nil and Rule.native(nil)==nil)
n=Rule.native('sky=cycle h=13.4200 el=62.5 le=62.490 ly=215.975 k=1.000 moon=0 amb=1.000 eve=1.000 ev=0.00 '
    ..'tint=1.00,1.00,1.00 n=114 lit=20 seen=1')
assert(n.h==13.42 and n.le==62.49 and n.ly==215.975,'The decimals the Sun and SkyCreators turn with')
assert(Rule.native('sky=refused h=12.00 el=65.0 le=65.0 ly=0.0 k=1.000 moon=0 amb=1.000 eve=1.000 ev=0.00 '
    ..'tint=1.00,1.00,1.00 n=0 lit=0 seen=0').state=='refused','The first line, with no line end')
-- 4. The command's hour (Review Focus 3).
assert(Rule.minute('13.5')==810 and Rule.minute('0')==0 and Rule.minute('23.99')==1439)
for _,bad in ipairs({'24','-1','abc','','13,5','1e9','0x10',' 5','inf','nan'}) do
    local m,why=Rule.minute(bad)
    assert(m==nil and why=='hour: a number from 0 to under 24',bad)
end
assert(select(2,Rule.minute(nil))=='hour: a number from 0 to under 24')
-- 5. Dressing, the star fade, SkyCreator's time, minutes to the night.
local d=Rule.dress(Rule.row(W),20)
assert(#d.hide==1 and d.stars==false and Rule.dress(Rule.row(W),-8).stars==true)
local x=Rule.row('/game/art/bg/worldmap/level_p/e04')
assert(Rule.dress(x,-5).night_dome==true and Rule.dress(x,-3).night_dome==false and #Rule.dress(x,-5).hide==0)
assert(Rule.dress(Rule.row('/game/art/bg/worldmap/level_p/f02'),-20).stars==false,'SkyCreator draws its own stars')
assert(Rule.star_fade(-4)==0 and Rule.star_fade(-6)==0.5 and Rule.star_fade(-9)==1 and Rule.star_fade(10)==0)
assert(Rule.creator_time(4,5,21)==5 and Rule.creator_time(12,5,21)==13 and Rule.creator_time(20,5,21)==21)
assert(Rule.creator_time(0,5,21)==1)
assert(Rule.until_night(12)==20 and Rule.until_night(21)==0 and Rule.until_night(19.6)==1)
assert(Rule.until_night(2)==0)
-- The Terrace's Sun: by day 7.5 lux times the sun's factor at 5000 K; from -4 degrees down its cooked moon (its own
-- intensity and temperature), faded in to -12 degrees.
local v,k,day=Rule.terrace_sun(65,1,1.4)
assert(v==7.5 and k==5000 and day==true)
v,k,day=Rule.terrace_sun(-3,0,1.4); assert(v==0 and k==5000 and day==true)
v,k,day=Rule.terrace_sun(-4,0.0,1.4); assert(v==0 and k==nil and day==false)
v=Rule.terrace_sun(-8,0.075,1.4); assert(math.abs(v-0.7)<1e-9)
v=Rule.terrace_sun(-30,0.15,1.4); assert(v==1.4)
assert(Rule.TERRACE.cube=='/Game/Art/BG/Common/HDRI/01_HDR_12288x6144.01_HDR_12288x6144')
-- 6. The third-party plugin's file, three folders up from the mod's.
assert(Rule.cps('C:\\SB\\Binaries\\Win64\\ue4ss\\Mods\\StellarCoop\\')==
    'C:\\SB\\Binaries\\Win64\\ue4ss\\Mods\\StellarCoop\\..\\..\\..\\CPS\\Plugins\\activate_day_night_cycle.cps')
assert(Rule.cps('C:\\Mods\\StellarCoop')==
    'C:\\Mods\\StellarCoop\\..\\..\\..\\CPS\\Plugins\\activate_day_night_cycle.cps')
-- Xion's night twins (DESIGN-A 6.6): each night volume pointing at a night preset with its same-named day volume, in
-- the dump's order. Left out: the three night volumes with no same-named day volume (Area_02_Sub_ENV_01's day is
-- named with ****, Area_02_Sub_ENV_03's with _3, Area_05_Global_ENV_01's with **) and Area_05_Global_ENV_04_NIGHT,
-- whose preset is the day one (weather/ghidra/env.md #61). Both Xion rows search them.
local E04_VOLUMES=dofile('tests/lua/world/daynight/e04_volumes.lua')
assert(#E04_VOLUMES==65)
local function pairs_of(list)
    local t={}
    for i,p in ipairs(list) do t[i]=p.day..' '..p.night end
    return table.concat(t,'\n')
end
assert(pairs_of(Rule.twins(E04_VOLUMES))==table.concat({
    'E04_Area_01_Global_ENV_01 E04_Area_01_Global_ENV_01_Night',
    'E04_Area_01_Global_ENV_03 E04_Area_01_Global_ENV_03_NIGHT',
    'E04_Area_02_Global_ENV_01 E04_Area_02_Global_ENV_01_NIGHT',
    'E04_Area_02_Sub_ENV_04 E04_Area_02_Sub_ENV_04_NIGHT',
    'E04_Area_02_Sub_ENV_05 E04_Area_02_Sub_ENV_05_NIGHT',
    'E04_Area_02_Sub_ENV_06 E04_Area_02_Sub_ENV_06_NIGHT',
    'E04_Area_02_Sub_ENV_07 E04_Area_02_Sub_ENV_07_NIGHT',
    'E04_Area_02_Sub_ENV_08 E04_Area_02_Sub_ENV_08_NIGHT',
    'E04_Area_04_Global_ENV_01 E04_Area_04_Global_ENV_01_NIGHT',
    'E04_Area_05_Entrance_ENV E04_Area_05_Entrance_ENV_NIGHT',
    'E04_Area_05_Global_ENV_02 E04_Area_05_Global_ENV_02_NIGHT',
    'E04_Area_05_Global_ENV_03 E04_Area_05_Global_ENV_03_NIGHT'},'\n'),pairs_of(Rule.twins(E04_VOLUMES)))
assert(Rule.row(E04).twins and Rule.row('/game/sbo_world/xion_p').twins and not Rule.row(W).twins)
-- At most 16 pairs; a night volume with no preset name is left out.
local many={}
for i=1,20 do
    many[#many+1]={name='V'..i,data='Day'}
    many[#many+1]={name='V'..i..'_NIGHT',data='V_NIGHT_ENV'}
end
many[#many+1]={name='V1_Night'}
assert(#Rule.twins(many)==16 and Rule.twins(many)[16].night=='V16_NIGHT')
assert(#Rule.twins({})==0)
print('rule_test ok')
