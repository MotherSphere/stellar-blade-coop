-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Shop tab's list (main/ui.lua's M.shops): the team shop and Night Operation's shop, an off module's left out, an
-- open that throws answered as a refusal, and the tab's place in the SBO menu's strip.
dofile('tests/lua/main/fixture.lua')
local T=require('ui.text')
local Loader=require('main.loader')
local M
local run=Loader.run
Loader.run=function(s,l) M=s; return run(s,l) end
settings_text,status_text='',plain
load_main(true)
local l=M.shops()
assert(#l==2 and l[1].id=='team' and l[2].id=='night')
local ok,why=l[1].open()
assert(ok==false and why=='the team shop opens on a co-op save only (INSTALL.md: Co-op saves)',why)
ok,why=l[2].open()
assert(ok==false and why:find('coop nightop runs only on a co-op save',1,true)==1,why)
-- The slot check the tab calls with 'shop'.
ok,why=M.coop_slot('shop')
assert(ok==false and why:find('shop runs only on a co-op save',1,true)==1,why)
-- An open that throws is a refusal, logged once.
local real=M.teamshop
M.teamshop={open=function() error('boom') end}
local n=#printed
ok,why=M.shops()[1].open()
assert(ok==false and type(why)=='string' and why:find('boom'),why)
M.shops()[1].open()
local logged=0
for i=n+1,#printed do if tostring(printed[i]):find('boom',1,true) then logged=logged+1 end end
assert(logged==1,'logged once: '..logged)
M.teamshop=real
-- A nil export leaves its shop out.
M.nightop_shop=nil
assert(#M.shops()==1 and M.shops()[1].id=='team')
M.nightop_shop={open=function() return false,'x' end}
M.off_modules['online.modes.nightop']=true
l=M.shops(); assert(#l==1 and l[1].id=='team')
M.off_modules['world.teamshop']=true
assert(#M.shops()==0)
local shop; for _,t in ipairs(M.hub_tabs()) do if t.id=='shop' then shop=t end end
assert(shop and shop.title(M.words())==nil,'no shops: the tab is hidden')
M.off_modules['online.modes.nightop'],M.off_modules['world.teamshop']=nil,nil
assert(shop.title(T.en)==T.en.hub.tabs.shop)
-- The Modes tab after Shop: hidden here, no MODES page has a title without SP's SBO mode.
local order={}; for _,t in ipairs(M.hub_tabs()) do order[#order+1]=t.id end
assert(table.concat(order,' ')=='online shop modes settings help',table.concat(order,' '))
assert(M.hub_tabs()[3].title(T.en)==nil,'no SP: the Modes tab hidden')
-- The wiring: the open waits while the SBO menu holds the input, then a refusal goes to M.say.
local slot,say,holding=M.coop_slot,M.say,M.kit.holding
local held,said=true,nil
M.coop_slot=function() return true end
M.say=function(t) said=t end
M.kit.holding=function(who) return who=='sbo_menu' and held end
M.teamshop={open=function() return false,'nope' end}
shop.enter(); assert(shop.nav('select')=='close')
shop.tick(0); assert(said==nil)
held=false; shop.tick(0); assert(said=='nope',tostring(said))
M.coop_slot,M.say,M.kit.holding,M.teamshop=slot,say,holding,real
print('main.shops_test ok')
