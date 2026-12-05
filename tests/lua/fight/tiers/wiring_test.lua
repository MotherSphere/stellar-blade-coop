-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/wiring.lua through main.lua (fixture.lua): the module is on, its exports are set, coop tiers is a word.
-- Without SP the page has no title and a tick writes no file.
dofile('tests/lua/main/fixture.lua')
local Loader=require('main.loader')
local M
local run=Loader.run
Loader.run=function(state,list) M=state; return run(state,list) end
load_main(true)
assert(not M.off_modules['fight.tiers'],'fight.tiers is off')
assert(M.tiers~=Loader.STUB and M.tiers_page~=Loader.STUB)
for _,k in ipairs({'tick','installed','state','line','set','pay','force'}) do
    assert(type(rawget(M.tiers,k))=='function','tiers.'..k..' is not a function')
end
assert(type(M.commands.tiers)=='function','coop tiers is not a word')
assert(M.tiers.installed()==false and M.tiers_page.title({tiers={title='World tiers'}})==nil)
M.tiers.tick()
io.stdout:write('fight.tiers wiring_test ok\n')
