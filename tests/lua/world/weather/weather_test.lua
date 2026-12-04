-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/weather.lua over a fake engine: the want asked on change only, the map read once per EVE, the state
-- from the setting, solo and day/night's reason, the sky bits, coop off.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Weather=require('world.weather.weather')
local asked,logs,told={},{},{}
local settings={weather=true}
local solo,why=true,'clock'
local eve=nil
local reads=0
local o={log=function(l) logs[#logs+1]=l end,ask=function(line) asked[#asked+1]=line; return true end,
    status=function() return 'wx=on r=xion k=rain a=0.500 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n' end,
    settings=settings,her=function() return eve end,address=function(e) return e.at end,
    map_of=function(e) reads=reads+1; return e.map end,solo=function() return solo end,why=function() return why end,
    tell=function(build) told[#told+1]=build({weather={lock='LOCK'}}) end}
local W=Weather.new(o)
-- No EVE: none, region 127.
W.slow(false); assert(#asked==1 and asked[1]=='weather want none 127 0')
assert(W.sky_bits()==false and select(2,W.sky_bits())==127)
W.slow(false); assert(#asked==1,'Asked on change only')
eve={at=0x100,map='/game/sbo_world/xion_p'}
W.slow(false); W.slow(false)
assert(#asked==2 and asked[2]=='weather want on 4 0' and reads==1,'The map read once per EVE')
assert(W.sky_bits()==true and select(2,W.sky_bits())==4)
why='photo mode'; W.slow(false); assert(asked[#asked]=='weather want held 4 0' and W.sky_bits()==true)
why='pinned'; W.slow(false); assert(asked[#asked]=='weather want still 4 0' and W.sky_bits()==false)
why='clock'; settings.weather=false; W.slow(false); assert(asked[#asked]=='weather want off 4 0')
solo=false; W.slow(false); assert(asked[#asked]=='weather want on 4 0','The setting counts in solo only')
why='training room'; W.slow(false); assert(asked[#asked]=='weather want down 4 0')
why='clock'; solo=true; settings.weather=true
eve={at=0x200,map='/game/art/bg/worldmap/level_p/c05'}; W.slow(false)
assert(asked[#asked]=='weather want none 127 0' and reads==2,'A fixed map has no region')
assert(W.now().k=='rain' and W.now().state=='on','now() reads the wx= line')
-- Solo ends: weather clear once, so a test spell never outlives solo; the lock with the setting off: one log line and
-- one notice when it starts, one log line when it ends.
local function count(t,x) local n=0; for _,v in ipairs(t) do if v==x then n=n+1 end end; return n end
local function locks()
    local n=0
    for _,l in ipairs(logs) do if l:find('stays on outside solo',1,true) then n=n+1 end end
    return n
end
assert(count(asked,'weather clear')==1 and #told==1 and locks()==1,'The earlier online pass with weather=off')
eve={at=0x210,map='/game/art/bg/worldmap/level_p/e04'}; W.slow(false)
asked,told={},{}
solo=false; W.slow(false); W.slow(false)
assert(count(asked,'weather clear')==1 and #told==0,'Solo ends: one clear, no notice with the setting on')
settings.weather=false; W.slow(false); W.slow(false)
assert(#told==1 and told[1]=='LOCK' and count(asked,'weather want off 4 0')==0,'Still on outside solo')
assert(locks()==2,'One log line when the lock starts')
solo=true; W.slow(false); assert(asked[#asked]=='weather want off 4 0' and #told==1)
solo=false; W.slow(false); assert(#told==2 and count(asked,'weather clear')==2,'Each start of the lock')
settings.weather=true; solo=true; W.slow(false)
-- coop off: none asked once, then nothing.
eve={at=0x300,map='/game/art/bg/worldmap/level_p/e04'}; W.slow(false); assert(asked[#asked]=='weather want on 4 0')
local before=#asked
W.slow(true); W.slow(true)
assert(#asked==before+1 and asked[#asked]=='weather want none 127 0' and W.sky_bits()==false)
-- The drawn parts: a pass each slow(false) with the wx= line's rain amount, stopped while the state draws nothing,
-- photo from day/night's reason; off() once at coop off.
local passes,offs={},0
local part={pass=function(s) passes[#passes+1]=s end,off=function() offs=offs+1 end}
local P=Weather.new(setmetatable({parts={part}},{__index=o}))
why='clock'; solo=true; settings.weather=true; eve={at=0x400,map='/game/sbo_world/xion_p'}
P.slow(false); assert(#passes==1 and passes[1].amount==0.5 and not passes[1].stopped and not passes[1].photo)
assert(passes[1].engine==false and passes[1].world==0x400,'Xion is no engine map; the world key is the address of EVE')
assert(passes[1].map=='/game/sbo_world/xion_p' and passes[1].forecast==nil,
    'Her map for the Xion notice; no wxf= line, no forecast')
do
    local got={}
    local F=Weather.new(setmetatable({status=function() return o.status()..'wxf=now=5;xion:rain:10:20\n' end,now=function() return 15 end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    F.slow(false)
    assert(got[1].forecast[1].r=='xion' and got[1].forecast[1].from==10,'The wxf= spells go to the parts')
    assert(got[1].forecast.now==5,'With the shared clock of the line, not the PC\'s')
end
why='photo mode'; P.slow(false); assert(passes[2].photo and not passes[2].stopped,'Held still draws')
why='training room'; P.slow(false); assert(passes[3].stopped)
P.slow(true); P.slow(true); assert(offs==1 and #passes==3)
-- A storm is heavy rain with its bolt; on a dry map (Spire 4) it brings no rain. held: photo mode or a pause.
do
    local line='wx=on r=xion k=storm a=0.900 w=0.630 m=0.000 au=0 bolt=12,40,700 src=pc cal=1\n'
    local got={}
    local Q=Weather.new(setmetatable({status=function() return line end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    why='clock'; eve={at=0x410,map='/game/sbo_world/xion_p'}; Q.slow(false)
    assert(got[1].amount==0.9 and got[1].bolt.n==12 and got[1].bolt.age==40 and got[1].bolt.m==700)
    assert(not got[1].held)
    eve={at=0x420,map='/game/art/bg/worldmap/level_p/b07'}; Q.slow(false)
    assert(got[2].amount==0 and got[2].bolt.n==12,'Spire 4: the bolts without rain')
    why='photo mode'; Q.slow(false); assert(got[3].held and got[3].photo)
    why="another player's pause"; Q.slow(false); assert(got[4].held and not got[4].photo)
    why='clock'
end
-- Snow: its amount goes to the parts as snow, the rain amount stays 0; on Spire 4 the snow falls too.
do
    local line='wx=on r=spire4 k=snow a=0.600 w=0.240 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    local got={}
    local Q=Weather.new(setmetatable({status=function() return line end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    why='clock'; eve={at=0x430,map='/game/art/bg/worldmap/level_p/b07'}; Q.slow(false)
    assert(got[1].snow==0.6 and got[1].amount==0 and got[1].wind==0.24)
    assert(got[1].clouds==0.6,'Snow thickens the clouds')
    line='wx=on r=xion k=rain a=0.500 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    eve={at=0x440,map='/game/sbo_world/xion_p'}; Q.slow(false)
    assert(got[2].snow==0 and got[2].amount==0.5 and got[2].clouds==0.5)
    line='wx=on r=xion k=wind a=0.800 w=0.800 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    eve={at=0x450,map='/game/sbo_world/xion_p'}; Q.slow(false)
    assert(got[3].clouds==0 and got[3].wind==0.8,'Wind alone brings no clouds')
end
-- Sand: its amount and the region's name go to the parts; SB's story sandstorm (sb_sand) stands it down: want down,
-- the parts stopped, no weather light. Its end brings ours back.
do
    local line='wx=on r=desert k=sand a=0.800 w=1.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    local got,sb={},false
    local ask={}
    local Q=Weather.new(setmetatable({status=function() return line end,sb_sand=function() return sb end,
        ask=function(l) ask[#ask+1]=l; return true end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    why='clock'; solo=true; settings.weather=true
    eve={at=0x460,map='/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'}; Q.slow(false)
    assert(got[1].sand==0.8 and got[1].region=='desert' and got[1].clouds==0.8 and not got[1].stopped)
    assert(ask[#ask]=='weather want on 1 0' and Q.sky_bits()==true)
    sb=true; Q.slow(false)
    assert(ask[#ask]=='weather want down 1 0' and got[2].stopped and Q.sky_bits()==false)
    sb=false; Q.slow(false)
    assert(ask[#ask]=='weather want on 1 0' and not got[3].stopped)
    line='wx=on r=desert k=toxic a=1.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    sb=true; Q.slow(false)
    assert(ask[#ask]=='weather want on 1 1' and got[4].sand==0,'SB\'s sandstorm stands only a sandstorm down')
    assert(got[4].toxic==1 and got[4].clouds==0 and got[1].toxic==0,'The toxic amount goes to the parts')
end
-- coop weather bench, solo only: each kind set for 2 game hours, 60 s of ramp, then weather bench starts the measured
-- window; 60 s later one log line with the wxt= numbers and the next kind; weather clear and a done line after toxic.
-- Refused with no region; stopped when solo ends.
do
    local t,bl,ba=1000,{},{}
    local wxt='wxt=p50=16667 p95=17012 p99=33340 n=3598\n'
    local B=Weather.new(setmetatable({now=function() return t end,log=function(l) bl[#bl+1]=l end,
        ask=function(line) ba[#ba+1]=line; return true end,status=function() return o.status()..wxt end},{__index=o}))
    why='clock'; solo=true; settings.weather=true; eve=nil; B.slow(false)
    local ok,text=B.command('bench'); assert(not ok and text:find('no weather region',1,true),text)
    eve={at=0x500,map='/game/sbo_world/xion_p'}; B.slow(false)
    ok,text=B.command('bench'); assert(ok and ba[#ba]=='weather set clear 2',text)
    t=t+59; B.slow(false); assert(ba[#ba]=='weather set clear 2')
    t=t+1; B.slow(false); assert(ba[#ba]=='weather bench')
    t=t+60; B.slow(false)
    assert(bl[#bl]=='weather bench: clear frame p50 16667 us p95 17012 us p99 33340 us, 3598 frames',bl[#bl])
    assert(ba[#ba]=='weather set rain 2')
    for _,k in ipairs({'rain','storm','snow','sand'}) do t=t+60; B.slow(false); t=t+60; B.slow(false) end
    assert(ba[#ba]=='weather set toxic 2')
    t=t+60; B.slow(false); t=t+60; B.slow(false)
    assert(bl[#bl]=='weather bench: done' and ba[#ba]=='weather clear')
    local n=#ba
    t=t+600; B.slow(false); assert(#ba==n,'Nothing more')
    ok=B.command('bench'); assert(ok)
    solo=false; B.slow(false)
    assert(bl[#bl]=='weather bench: stopped (solo ended)')
    n=#ba; t=t+600; B.slow(false); assert(#ba==n)
    solo=true
end
-- The toxic storm: while one can hurt her, the want carries exposed 1 (no roof yet: the roof rule waits for Task 3.3)
-- and goes every second pass, so the native part sees a fresh exposure while the link's one-a-pass queue still drains;
-- the parts get hurts. None in Xion (no toxic weight): the want goes on change only, exposed 0. coop off: exposed 0.
do
    local line='wx=on r=desert k=toxic a=1.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1 tox=0\n'
    local ask,got,tells={},{},0
    local Q=Weather.new(setmetatable({status=function() return line end,
        ask=function(l) ask[#ask+1]=l; return true end,tell=function() tells=tells+1 end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    why='clock'; solo=true; settings.weather=true
    eve={at=0x600,map='/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'}
    Q.slow(false); Q.slow(false); Q.slow(false); Q.slow(false); Q.slow(false)
    assert(#ask==3 and ask[1]=='weather want on 1 1' and ask[3]=='weather want on 1 1','Every second pass during toxic')
    assert(got[5].hurts==true)
    why='photo mode'; Q.slow(false); assert(ask[#ask]=='weather want held 1 1' and got[6].hurts)
    why='pinned'; Q.slow(false); Q.slow(false)
    assert(#ask==5 and ask[5]=='weather want still 1 0' and not got[8].hurts,'still: no damage, on change only')
    why='clock'
    line='wx=on r=xion k=rain a=0.500 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1 tox=0\n'
    eve={at=0x610,map='/game/sbo_world/xion_p'}; Q.slow(false); Q.slow(false)
    assert(#ask==6 and ask[6]=='weather want on 4 0' and not got[10].hurts,'Xion: exposed 0, on change only')
    line='wx=on r=desert k=toxic a=1.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1 tox=0\n'
    eve={at=0x620,map='/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'}; Q.slow(false)
    assert(ask[#ask]=='weather want on 1 1')
    Q.slow(true); assert(ask[#ask]=='weather want none 127 0','coop off: exposed 0')
end
-- The aurora: the wx= line's au goes to the parts; coop weather aurora, solo only, on a weather map, forces it until
-- the same word again, coop weather clear or the end of solo; never saved.
do
    local line='wx=on r=xion k=clear a=0.000 w=0.000 m=0.000 au=1 bolt=0,0,0 src=pc cal=1\n'
    local got,ask={},{}
    local Q=Weather.new(setmetatable({status=function() return line end,
        ask=function(l) ask[#ask+1]=l; return true end,
        parts={{pass=function(s) got[#got+1]=s end,off=function() end}}},{__index=o}))
    why='clock'; solo=true; settings.weather=true
    eve={at=0x700,map='/game/sbo_world/xion_p'}; Q.slow(false)
    assert(got[1].aurora==true,'au=1: the aurora')
    assert(Q.status():find('aurora yes',1,true))
    line=line:gsub('au=1','au=0'); Q.slow(false); assert(got[2].aurora==false)
    local ok,text=Q.command('aurora'); assert(ok and text:find('aurora',1,true),text)
    Q.slow(false); assert(got[3].aurora==true,'Forced')
    assert(Q.status():find('aurora yes (test)',1,true),Q.status())
    ok=Q.command('aurora'); Q.slow(false); assert(ok and got[4].aurora==false,'The same word again ends it')
    Q.command('aurora'); Q.command('clear'); Q.slow(false); assert(got[5].aurora==false,'clear ends it')
    Q.command('aurora'); solo=false; Q.slow(false); assert(got[6].aurora==false,'The end of solo ends it')
    ok,text=Q.command('aurora'); assert(not ok and text:find('online session',1,true),text)
    solo=true; Q.slow(false); assert(got[7].aurora==false,'Not back with solo')
    eve={at=0x710,map='/game/art/bg/worldmap/level_p/c05'}; Q.slow(false)
    ok,text=Q.command('aurora'); assert(not ok and text:find('no aurora on this map',1,true),text)
    -- Only where the calendar gives one: not on NIKKE (no aurora column), not on a hall (engine).
    eve={at=0x720,map='/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_p'}; Q.slow(false)
    ok,text=Q.command('aurora'); assert(not ok and text:find('no aurora on this map',1,true),text)
    eve={at=0x730,map='/game/sbo_lobby/lobby_hotel'}; Q.slow(false)
    ok,text=Q.command('aurora'); assert(not ok and text:find('no aurora on this map',1,true),text)
    -- A test started on the Wasteland does not follow EVE to NIKKE; it is back on the Wasteland.
    eve={at=0x740,map='/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p'}; Q.slow(false)
    ok=Q.command('aurora'); Q.slow(false); assert(ok and got[#got].aurora==true,'Wasteland: forced')
    eve={at=0x750,map='/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_p'}; Q.slow(false)
    assert(got[#got].aurora==false and Q.status():find('aurora no',1,true),'NIKKE: none')
    eve={at=0x760,map='/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p'}; Q.slow(false)
    assert(got[#got].aurora==true,'Back on the Wasteland')
    Q.command('aurora')
    for _,l in ipairs(ask) do assert(not l:find('aurora',1,true),'Lua only: nothing asked of the native part') end
end
print('weather weather_test ok')
