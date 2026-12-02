-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/weather.lua over a fake engine: the want asked on change only, the map read once per EVE, the state
-- from the setting, solo and day/night's reason, the sky bits, coop off.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Weather=require('world.weather.weather')
local asked,logs={},{}
local settings={weather=true}
local solo,why=true,'clock'
local eve=nil
local reads=0
local o={log=function(l) logs[#logs+1]=l end,ask=function(line) asked[#asked+1]=line; return true end,
    status=function() return 'wx=on r=xion k=rain a=0.500 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n' end,
    settings=settings,her=function() return eve end,address=function(e) return e.at end,
    map_of=function(e) reads=reads+1; return e.map end,solo=function() return solo end,why=function() return why end,
    tell=function() end}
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
-- coop off: none asked once, then nothing.
eve={at=0x300,map='/game/art/bg/worldmap/level_p/e04'}; W.slow(false); assert(asked[#asked]=='weather want on 4 0')
local before=#asked
W.slow(true); W.slow(true)
assert(#asked==before+1 and asked[#asked]=='weather want none 127 0' and W.sky_bits()==false)
print('weather weather_test ok')
