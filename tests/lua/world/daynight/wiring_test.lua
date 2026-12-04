-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The day/night cycle through main.lua (fixture.lua's fake world/daynight/daynight.lua; world/daynight/daynight_test
-- tests the module): what it is built with (the native asks and status, the setting, SB's state it reads, the plugin's
-- path, the star material from the keep), its 250 ms pass with coop off, coop daynight and its words.
dofile('tests/lua/main/fixture.lua')
local USE='[StellarCoop] STOP: Use: coop daynight [on | off | status | hour <h>]\n'
settings_text,status_text,in_world='',plain,true
load_main(true)
local o=dn.o
assert(o.settings.daynight==true and o.status()==status_text and o.store=='store coop-sky.txt')
assert(o.world({GetWorld=function() return {GetAddress=function() return 0x5000 end} end})==0x5000)
package.loaded.UEHelpers.GetPlayer=function() return nil end -- No EVE (the title): no streaming level asked.
assert(o.level('/Game/Art/BG/WorldMap/SubLevel/B07/B07_Skysphere_02')==nil)
package.loaded.UEHelpers.GetPlayer=nil
assert(o.ask('sky off') and asked[#asked]=='sky off')
assert(o.cps=='mod/StellarCoop\\..\\..\\..\\CPS\\Plugins\\activate_day_night_cycle.cps',o.cps)
-- SB's state it reads: photo mode, Night Operation, the lobby in Xion's training room only.
assert(o.cutscene==nil and o.screen==nil)
assert(o.photo()=='0' and o.night()==false and o.lobby()==false)
photo_mode,nr.running=true,true
assert(o.photo()=='1' and o.night()==true)
photo_mode,nr.running=false,nil
-- A private match's pinned minute (online.lobby's match_hour: the link line's hour=), nil without one.
assert(o.match_hour()==nil)
fake_link.hour=function() return 600 end
assert(o.match_hour()==600)
fake_link.hour=function() return nil end
sb.target={key='xion'}; assert(o.lobby()==true)
sb.target={key='hotel'}; assert(o.lobby()==false,'A hall lobby has its own row')
sb.target=nil
-- The keep (core/keep.lua): the star material wanted, stars_ready() false until the keep settled; then find() gives
-- the keep's object with no lookup and load() loads nothing.
do
    local Keep,Rule=require('core.keep'),require('world.daynight.rule')
    assert(Keep.wanted(Rule.STARS) and o.stars_ready()==false)
    assert(Keep.wanted(Rule.TERRACE.cube),"The Terrace's day cube is the keep's too")
    local star={type=function() return 'UObject' end,IsValid=function() return true end,
        GetFullName=function() return 'Material '..Rule.STARS end}
    local kf=dofile('tests/lua/core/keep_fake.lua')(function() return star,true end)
    Keep.want({Rule.STARS}) -- keep_fake starts the keep over.
    Keep.slow()
    kf.settle()
    assert(o.stars_ready() and o.find(Rule.STARS)==star and o.load(Rule.STARS)==nil)
    Keep.reset()
end
-- Each 250 ms pass, with coop off as it stands.
quarter(); assert(dn.slows[#dn.slows]==false)
-- coop daynight: alone or status, on, off, hour <h>; anything else is its usage line.
coop('daynight'); assert(last()=='[StellarCoop] OK: daynight: test\n',last())
coop('daynight','status'); assert(last()=='[StellarCoop] OK: daynight: test\n',last())
coop('daynight','hour','13.5')
assert(dn.words[1][1]=='hour' and dn.words[1][2]=='13.5' and last()=='[StellarCoop] OK: dn hour\n')
coop('daynight','off'); coop('daynight','on')
assert(dn.words[2][1]=='off' and dn.words[3][1]=='on' and #dn.words==3)
for _,bad in ipairs({{'hour'},{'on','x'},{'status','x'},{'sometimes'},{'hour','3','x'}}) do
    coop('daynight',table.unpack(bad))
    assert(last()==USE and #dn.words==3,last())
end
-- The SBO shared world (online/mmo): its joined flag in the status reads as not solo once its pass read it.
local was=status_text
assert(o.solo()==true)
status_text=was..'\nrealm=on joined=1 map=77c240fe r=77c240fe ch=1 n=0 rtt=0 mid=0 far=0 err=- note=0:- until=0\n'
quarter()
assert(o.solo()==false)
status_text=was
quarter()
assert(o.solo()==true)
-- coop off: the next passes give off.
coop('off'); quarter(); assert(dn.slows[#dn.slows]==true)
io.stdout:write('main daynight_test ok\n')
