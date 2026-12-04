-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/ui/forecast.lua and coop weather forecast (world/weather/weather.lua): her region and the members'
-- regions, each once, two spells each in local time, a calm row for a region with none; the command prints the same
-- rows; nothing without the native part's wxf= line.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Forecast=require('world.weather.ui.forecast')
local Rule=require('world.weather.rule')
local Weather=require('world.weather.weather')
local T=require('ui.text')
local function hm(t) return os.date('%H:%M',t) end
local NOW=1763380000
local list=Rule.forecast('wxf=now=1763380000;xion:rain:1763380920:1763381370;xion:storm:1763383000:1763383500;'
    ..'xion:snow:1763384000:1763384100;desert:sand:1763379000:1763381000\n')

-- 1. The rows: each name once in its order, at most two spells each in time order, none for a region with none.
local rows=Forecast.rows(list,{'xion','desert','xion','eidos7'})
assert(#rows==3 and rows[1].r=='xion' and rows[2].r=='desert' and rows[3].r=='eidos7','Each region once, in order')
assert(#rows[1].spells==2 and rows[1].spells[1].k=='rain' and rows[1].spells[2].k=='storm','Two spells, no third')
assert(#rows[2].spells==1 and #rows[3].spells==0)

-- 2. The block in the menu's words: the region's name, its first spell as the value, both in the pane; a running
-- spell says until when; a region with no spell says calm.
local w=T.en
local b=Forecast.block(w,list,{'xion','desert','eidos7'})
assert(b.id=='forecast' and b.label==w.weather.forecast and #b.rows==3)
assert(b.rows[1].id=='xion' and b.rows[1].text=='Xion' and b.rows[1].shown=='Rain '..hm(1763380920)..' to '
    ..hm(1763381370),b.rows[1].shown)
assert(b.rows[1].desc=='Rain '..hm(1763380920)..' to '..hm(1763381370)..'\nStorm '..hm(1763383000)..' to '
    ..hm(1763383500),b.rows[1].desc)
assert(b.rows[2].text=='Great Desert' and b.rows[2].shown=='Sandstorm until '..hm(1763381000),b.rows[2].shown)
assert(b.rows[3].text=='Eidos 7' and b.rows[3].shown==w.weather.calm and b.rows[3].desc==w.weather.calm)
assert(Forecast.block(w,nil,{'xion'})==nil,'No wxf= line: no block')
assert(#Forecast.block(w,list,{}).rows==0,'No region: no row')
-- Every language names every region and kind the native part prints.
for _,lang in ipairs({'fr','ja','ar','th'}) do
    local x=T.pick(lang)
    local all=Forecast.block(x,Rule.forecast('wxf=now=0;halls:wind:1:2;nikke:toxic:1:2\n'),
        {'wasteland','desert','eidos7','eidos9','xion','matrix11','spire4','nikke','matrix13','halls'},0)
    for _,r in ipairs(all.rows) do assert(r.text~=r.id,lang..': '..r.id) end
end

-- 3. coop weather forecast: the same rows, her region first, then the members' regions; English words. The PC's
-- clock (o.now) runs 1000 s ahead of the line's shared clock: the rain is still to come.
local status='wx=on r=xion k=clear a=0 w=0 m=0 au=0 bolt=0,0,0 src=pc cal=1\n'
    ..'wxf=now=1763380000;xion:rain:1763380920:1763381370;desert:sand:1763379000:1763381000\n'
local eve=nil
local members={}
local W=Weather.new({log=function() end,ask=function() return true end,status=function() return status end,
    settings={weather=true},her=function() return eve end,address=function(e) return e.at end,
    map_of=function(e) return e.map end,solo=function() return true end,why=function() return 'clock' end,
    tell=function() end,members=function() return members end,now=function() return NOW+1000 end})
W.slow(false)
assert(W.forecast()=='weather: no weather region here or with the members','No EVE, no member: '..W.forecast())
eve={at=1,map='/game/sbo_world/xion_p'}; W.slow(false)
members={'desert','xion'}
assert(#W.regions()==3 and W.regions()[1]=='xion' and W.regions()[2]=='desert')
assert(W.forecast()=='weather: xion rain '..hm(1763380920)..' to '..hm(1763381370)..'; desert sand until '
    ..hm(1763381000),W.forecast())
members={'eidos7'}
assert(W.forecast()=='weather: xion rain '..hm(1763380920)..' to '..hm(1763381370)..'; eidos7 clear',W.forecast())
status='wx=on r=xion k=clear a=0 w=0 m=0 au=0 bolt=0,0,0 src=pc cal=1\n'
assert(W.forecast()=='weather: the native part gives no forecast line')
print('world.weather forecast_test ok')
