-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Night Operation's shop export (online/modes/nightop/wiring.lua) through main.lua, over fixture.lua's fake run: off a co-op save, on one.
dofile('tests/lua/main/fixture.lua')
local Loader=require('main.loader')
local M
local run=Loader.run
Loader.run=function(s,l) M=s; return run(s,l) end
settings_text,status_text='',plain
load_main(true)
assert(type(M.nightop_shop)=='table' and type(M.nightop_shop.open)=='function')
local n=#nr.runs
local ok,why=M.nightop_shop.open()
assert(ok==false and why=='coop nightop runs only on a co-op save (INSTALL.md: Co-op saves); now no slot status',why)
assert(#nr.runs==n,'no run command off a co-op save')
status_text=COOP
ok,why=M.nightop_shop.open()
assert(ok==true and why=='nightop shop',why)           -- fixture's run.command answer
assert(#nr.runs==n+1 and nr.runs[n+1][1]=='shop' and nr.runs[n+1][2]==nil)
io.stdout:write('online.modes.nightop_wiring_test ok\n') -- The fixture's print keeps lines.
