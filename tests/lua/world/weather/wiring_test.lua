-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's manifest (world/weather/wiring.lua): what it reads late, what it exports, its words; built with
-- world/weather/weather.lua stubbed (weather_test tests it), day/night's reason read late through M; the members'
-- regions from their ghosts' maps (online/partner's exports); the forecast export's block from the wxf= line.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local got
package.loaded['world.weather.weather']={new=function(o) got=o
    return {slow=function() end,regions=function() return {'xion'} end} end}
local aur -- The aurora part's o: its host and fade read late from day/night's export.
local AURORA_PATH='/Game/Art/BG/Actor/Nature/Aurora/001_A_SM.001_A_SM'
package.loaded['world.weather.aurora.aurora']={PATHS={AURORA_PATH},new=function(x) aur=x; return {pass=function() end,
    off=function() end} end}
package.loaded['core.unreal']={her=function(x) return x end,valid=function(x) return x end,address=function() end,
    map_of=function() end,value_of=function(v) return v end}
package.loaded['UEHelpers']={GetPlayer=function() return nil end}
local wanted={} -- The keep's paths the wiring asks for.
local Keep=require('core.keep')
local want=Keep.want
Keep.want=function(paths) for _,p in ipairs(paths) do wanted[p]=true end; return want(paths) end
local wiring=require('world.weather.wiring')
assert(#wiring.uses==3 and wiring.uses[1]=='world.daynight' and wiring.uses[2]=='online.mmo' and
    wiring.uses[3]=='online.partner')
assert(#wiring.exports==2 and wiring.exports[1]=='weather' and wiring.exports[2]=='forecast')
local reason='clock'
local M={log=function() end,print=function() end,settings={weather=true},off_modules={},
    ask=function() return function() return true end end,
    daynight={reason=function() return reason end,stars=function() return 0.5 end,sky_host=function() return 'dome' end},
    link={status=function() return '' end,mode=function() return 'host' end,members=function() return {} end,
        match=function() return nil end}}
local words=wiring.new(M)
assert(M.weather and type(words.weather)=='function','The export and the coop weather word')
assert(got.why()=='clock' and got.solo()==true)
assert(#got.parts==11 and got.parts[11].pass and got.parts[11].off and got.parts[1].pass and got.parts[2].off and got.parts[3].pass and got.parts[4].off and
    got.parts[5].pass and got.parts[5].off and got.parts[6].pass and got.parts[6].off and got.parts[7].pass and
    got.parts[7].off and got.parts[7].sb and got.parts[8].pass and got.parts[8].off and got.parts[9].pass and
    got.parts[9].off and got.parts[10].pass and got.parts[10].off,
    'The rain, engine fog, storm, wet, wind, cloud, sand, toxic look, toxic notice, aurora and Xion notice parts')
-- The members' regions: a member past the handshake with a ghost on a weather map; slot 0's ghost is the puppet.
-- Partner off (its exports the loader's stub) reads as no map.
M.puppet={her_map=function() return '/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p' end}
local maps={[1]='/game/art/bg/worldmap/level_p/f02',[2]='/game/art/bg/worldmap/level_p/c05'}
M.ghost_of=function(k) return maps[k] and {her_map=function() return maps[k] end} end
M.link.members=function() return {{slot=0,linked=true},{slot=1,linked=true},{slot=2,linked=true},
    {slot=3,linked=false}} end
local names=got.members()
assert(#names==2 and names[1]=='desert' and names[2]=='eidos7',table.concat(names,' '))
local Loader=require('main.loader')
M.puppet,M.ghost_of=Loader.STUB,Loader.STUB
assert(#got.members()==0,'Partner off: no member\'s map')
M.link.members=function() return {} end
-- The forecast export: the block for the weather's regions from the wxf= line; none without it.
-- The line's shared clock says the rain is still to come, whatever os.time says.
M.link.status=function() return 'wxf=now=1763380000;xion:rain:1763380920:1763381370\n' end
local b=M.forecast(require('ui.text').en)
assert(b and b.id=='forecast' and #b.rows==1 and b.rows[1].text=='Xion' and b.rows[1].shown=='Rain '
    ..os.date('%H:%M',1763380920)..' to '..os.date('%H:%M',1763381370),b.rows[1].shown)
M.link.status=function() return '' end
assert(M.forecast(require('ui.text').en)==nil)
assert(got.sb_sand()==false,'SB\'s story sandstorm read from the sand part')
assert(aur.fade()==0.5 and aur.host()=='dome','The aurora reads the star fade and the host from day/night')
assert(wanted[AURORA_PATH],'The keep holds the aurora\'s mesh')
-- Every path the weather wants passes the keep's rule: SB's rain and snow system under /SkyCreatorPlugin/ too, so
-- the falling rain is not refused at boot.
local Rain=require('world.weather.rain.rain')
assert(wanted[Rain.SYSTEM] and Keep.path_ok(Rain.SYSTEM),Rain.SYSTEM)
for p in pairs(wanted) do assert(Keep.path_ok(p),p) end
M.daynight.sky_host=function() return 'dome','root' end
assert(select(2,aur.host())=='root','The dome\'s root comes with the host')
-- A dome's sphere: its root's place and its smallest scale (B07's X is negative) times the mesh's 4096.
local root={RelativeScale3D={X=-24000,Y=24000,Z=12000},K2_GetComponentLocation=function() return {X=1,Y=2,Z=3} end}
local room=aur.room(root)
assert(room.X==1 and room.Y==2 and room.R==4096*12000,'The dome\'s sphere')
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
