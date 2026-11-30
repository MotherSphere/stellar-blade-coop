-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop xionlift (world/xionlift/commands.lua): alone and with status it answers the status line; another word is
-- refused with the use line.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Cmd=require('world.xionlift.commands').new({})
local ok,line=Cmd.xionlift()
assert(ok and line=='world.xionlift: nothing built yet',line)
ok,line=Cmd.xionlift('status')
assert(ok and line=='world.xionlift: nothing built yet',line)
ok,line=Cmd.xionlift('nope')
assert(not ok and line=='Use: coop xionlift [status]',line)
print('xionlift_test ok')
