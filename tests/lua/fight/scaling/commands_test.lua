-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop scaling (fight/scaling/commands.lua) over a fake flow: alone and with status it answers the flow's line; another
-- word is refused with the use line.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Cmd=require('fight.scaling.commands').new({scaling={line=function() return 'scaling=on n=2' end}})
local ok,line=Cmd.scaling()
assert(ok and line=='scaling=on n=2',line)
ok,line=Cmd.scaling('status')
assert(ok and line=='scaling=on n=2',line)
ok,line=Cmd.scaling('nope')
assert(not ok and line=='Use: coop scaling [status]',line)
ok,line=Cmd.scaling('status','x')
assert(not ok and line=='Use: coop scaling [status]',line)
print('scaling commands_test ok')
