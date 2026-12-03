-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's manifest (world/weather/wiring.lua): what it reads late, what it exports, its words; built with
-- world/weather/weather.lua stubbed (weather_test tests it), day/night's reason read late through M.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local got
package.loaded['world.weather.weather']={new=function(o) got=o; return {slow=function() end} end}
local aur -- The aurora part's o: its host and fade read late from day/night's export.
package.loaded['world.weather.aurora.aurora']={PATHS={},new=function(x) aur=x; return {pass=function() end,
    off=function() end} end}
package.loaded['core.unreal']={her=function(x) return x end,valid=function(x) return x end,address=function() end,
    map_of=function() end}
package.loaded['UEHelpers']={GetPlayer=function() return nil end}
local wiring=require('world.weather.wiring')
assert(#wiring.uses==2 and wiring.uses[1]=='world.daynight' and wiring.uses[2]=='online.mmo')
assert(#wiring.exports==1 and wiring.exports[1]=='weather')
local reason='clock'
local M={log=function() end,print=function() end,settings={weather=true},off_modules={},
    ask=function() return function() return true end end,
    daynight={reason=function() return reason end,stars=function() return 0.5 end,sky_host=function() return 'dome' end},
    link={status=function() return '' end,mode=function() return 'host' end,members=function() return {} end,
        match=function() return nil end}}
local words=wiring.new(M)
assert(M.weather and type(words.weather)=='function','The export and the coop weather word')
assert(got.why()=='clock' and got.solo()==true)
assert(#got.parts==10 and got.parts[1].pass and got.parts[2].off and got.parts[3].pass and got.parts[4].off and
    got.parts[5].pass and got.parts[5].off and got.parts[6].pass and got.parts[6].off and got.parts[7].pass and
    got.parts[7].off and got.parts[7].sb and got.parts[8].pass and got.parts[8].off and got.parts[9].pass and
    got.parts[9].off and got.parts[10].pass and got.parts[10].off,
    'The rain, engine fog, storm, wet, wind, cloud, sand, toxic look, toxic notice and aurora parts')
assert(got.sb_sand()==false,'SB\'s story sandstorm read from the sand part')
assert(aur.fade()==0.5 and aur.host()=='dome','The aurora reads the star fade and the host from day/night')
M.off_modules['world.daynight']=true
assert(got.why()==nil,'Day/night off: no reason')
assert(aur.fade()==0 and aur.host()==nil,'Day/night off: no aurora')
M.link.members=function() return {{id='1',linked=true}} end
assert(got.solo()==false)
-- The SBO shared world (online/mmo): joined is not solo; online.mmo off reads as not joined.
M.link.members=function() return {} end
M.realm={state=function() return {joined=true} end}
assert(got.solo()==false)
M.realm.state=function() return {joined=false} end
assert(got.solo()==true)
M.realm.state=function() return {joined=true} end
M.off_modules['online.mmo']=true
assert(got.solo()==true)
print('weather wiring_test ok')
