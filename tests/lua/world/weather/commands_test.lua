-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop weather (world/weather/commands.lua over world/weather/weather.lua): status, forecast, set in solo only, clear,
-- the usage line for anything else.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Weather=require('world.weather.weather')
local Commands=require('world.weather.commands')
local asked,solo={},true
local status='wx=on r=xion k=clear a=0.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    ..'wxf=now=1763380000;xion:rain:1763380920:1763381370\n'
local w=Weather.new({log=function() end,ask=function(line) asked[#asked+1]=line; return true end,
    status=function() return status end,settings={weather=true},her=function() return nil end,
    address=function() return 0 end,map_of=function() return nil end,solo=function() return solo end,
    why=function() return 'clock' end,tell=function() end,members=function() return {'xion'} end})
local C=Commands.new({weather=w})
local USE='Use: coop weather [status | forecast | set <kind> [game hours] | clear | aurora | bench]'
local ok,text=C.weather('set','rain','3')
assert(ok and asked[#asked]=='weather set rain 3',tostring(text))
ok=C.weather('set','storm'); assert(ok and asked[#asked]=='weather set storm 4','4 game hours by default')
ok=C.weather('clear'); assert(ok and asked[#asked]=='weather clear')
local before=#asked
ok,text=C.weather('set','hail','3'); assert(not ok and text==USE and #asked==before)
ok,text=C.weather('set','rain','25'); assert(not ok and text==USE and #asked==before)
ok,text=C.weather('set','rain','2.5'); assert(not ok and text==USE and #asked==before)
solo=false
ok,text=C.weather('set','rain','3'); assert(not ok and text:find('online session',1,true) and #asked==before,text)
ok,text=C.weather('clear'); assert(not ok and text:find('online session',1,true) and #asked==before,text)
ok,text=C.weather('bench'); assert(not ok and text:find('online session',1,true) and #asked==before,text)
ok,text=C.weather('aurora'); assert(not ok and text:find('online session',1,true) and #asked==before,text)
ok,text=C.weather(); assert(ok and text:find('xion',1,true),text)
ok,text=C.weather('status'); assert(ok and text:find('clear',1,true),text)
ok,text=C.weather('forecast'); assert(ok and text:find('rain',1,true),text)
for _,bad in ipairs({{'sometimes'},{'status','x'},{'forecast','x'},{'set'},{'clear','x'},{'set','rain','3','x'},{'bench','x'},{'aurora','x'}}) do
    ok,text=C.weather(table.unpack(bad)); assert(not ok and text==USE,table.concat(bad,' '))
end
print('weather commands_test ok')
