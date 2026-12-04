-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/scaling/wiring.lua through main.lua (fixture.lua): the module is on, its exports are set, coop scaling is a
-- word and a tick runs.
dofile('tests/lua/main/fixture.lua')
local Loader=require('main.loader')
local M
local run=Loader.run
Loader.run=function(state,list) M=state; return run(state,list) end
load_main(true)
assert(not M.off_modules['fight.scaling'],'fight.scaling is off')
assert(M.scaling~=Loader.STUB)
for _,k in ipairs({'tick','line','n'}) do
    assert(type(rawget(M.scaling,k))=='function','scaling.'..k..' is not a function')
end
assert(type(M.scaling_on)=='function' and M.scaling_on()==false,'scaling_on export missing or on at start')
assert(type(M.commands.scaling)=='function','coop scaling is not a word')
M.scaling.tick()
io.stdout:write('fight.scaling wiring_test ok\n')
