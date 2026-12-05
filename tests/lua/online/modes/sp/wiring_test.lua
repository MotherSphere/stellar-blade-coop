-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/wiring.lua through main.lua (fixture.lua): the sp_world export fight.tiers reads has installed,
-- lines, tiers, pay and busy as functions; the sp_raid export world.raids reads has its ten functions. Its arena
-- refuses a bad tier with nil and why. The sp_menu export is SP's own menu: open_screen and coop ui reset reach it, the
-- page's first row opens it, a menu error never stops the frame export.
dofile('tests/lua/main/fixture.lua')
local Loader=require('main.loader')
local M -- main.lua's state table, as main.lua hands it to the loader.
local run=Loader.run
Loader.run=function(state,list) M=state; return run(state,list) end
load_main(true)
local w=M.sp_world
assert(w~=Loader.STUB,'sp_world is the stub: online.modes.sp is off')
for _,k in ipairs({'installed','lines','tiers','pay','busy'}) do
    assert(type(rawget(w,k))=='function','sp_world.'..k..' is not a function')
end
local r=M.sp_raid
assert(r~=Loader.STUB,'sp_raid is the stub: online.modes.sp is off')
for _,k in ipairs({'list','points','keys','pay','spend','busy','leave_xion','left','arena','result'}) do
    assert(type(rawget(r,k))=='function','sp_raid.'..k..' is not a function')
end
local id,why=r.arena(9)
assert(id==nil and why=='the tier is a whole number from 1 to 6',tostring(why))
-- wiring_exports_sp_party
local p=M.sp_party
assert(p~=Loader.STUB,'sp_party is the stub: online.modes.sp is off')
for _,k in ipairs({'n','in_run','wave','party','all_down'}) do
    assert(type(rawget(p,k))=='function','sp_party.'..k..' is not a function')
end
assert(p.n()==1 and p.in_run()==false and p.wave()==nil and p.party()==0)
-- wiring_exports_sp_menu: SP's own menu is the export, not the stub; main/base.lua's open_screen hands it the keys
-- while it is open (nothing else open), not while closed; coop ui reset closes it.
local m=M.sp_menu
assert(m~=Loader.STUB,'sp_menu is the stub: online.modes.sp is off')
for _,k in ipairs({'open','close','stop','is_open','nav','tick'}) do
    assert(type(rawget(m,k))=='function','sp_menu.'..k..' is not a function')
end
assert(m.is_open()==false and M.open_screen()~=m)
local is_open,close,closed=m.is_open,m.close,0
m.is_open=function() return true end
assert(M.open_screen()==m,'open_screen does not route to the open SP menu')
m.close=function() closed=closed+1 end
M.ui_reset()
assert(closed==1,'coop ui reset did not close the SP menu')
m.is_open,m.close=is_open,close
-- A closed menu opened out of the game world refuses with why and the player's words.
local ok,why,shown=m.open('rewards')
assert(ok==false and type(why)=='string' and type(shown)=='string',tostring(why))
assert(M.sp_frame()==nil) -- The frame export runs SP's loops and the menu's tick without raising.
-- wiring_page_opens_sp_menu: the page's first row closes the SBO menu; SP's menu opens on PROTOCOL at the next frame
-- once the SBO menu is closed. A menu tick that raises never stops the frame export.
local open,tick=m.open,m.tick
local tabs={}
m.open=function(tab) tabs[#tabs+1]=tab; return true end
local row=M.sp_page.rows(require('ui.text').en)[1]
assert(row.id=='sp_menu',tostring(row.id))
assert(row.select()==true and #tabs==0)
M.sp_frame()
assert(tabs[1]=='protocol' and #tabs==1,table.concat(tabs,','))
M.sp_frame()
assert(#tabs==1,'the page open ran twice')
m.tick=function() error('menu tick boom') end
assert(pcall(M.sp_frame),'a menu error stopped the frame export')
m.open,m.tick=open,tick
-- wiring_off_stops_sp_menu: main/frame.lua skips M.sp_frame after coop off; M.sp.tick (each 250 ms, after coop off
-- too) stops SP's menu then. A later open refuses with coop off's why.
M.off=true
pcall(M.sp.tick)
local ok,why=m.open('rewards')
assert(m.is_open()==false and ok==false and why=='coop off is active until the game restarts',tostring(why))
io.stdout:write('online.modes.sp wiring_test ok\n')
