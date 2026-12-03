-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/wiring.lua through main.lua (fixture.lua): the sp_world export fight.tiers reads has installed,
-- lines, tiers, pay and busy as functions.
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
io.stdout:write('online.modes.sp wiring_test ok\n')
