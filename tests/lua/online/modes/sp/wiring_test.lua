-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/wiring.lua through main.lua (fixture.lua): the sp_world export fight.tiers reads has installed,
-- lines, tiers, pay and busy as functions; the sp_raid export world.raids reads has its ten functions. Its arena
-- refuses a bad tier with nil and why.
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
io.stdout:write('online.modes.sp wiring_test ok\n')
