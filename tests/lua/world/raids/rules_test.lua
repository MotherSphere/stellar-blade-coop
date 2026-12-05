-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/rules.lua: the price, the respawn time and the reward of a raid boss.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rules=require('world.raids.rules')

assert(Rules.PRICE==10 and Rules.RESPAWN==3600)
-- the first kill of the day pays 25 x tier, a later one 5 x tier
assert(Rules.reward(1,true)==25 and Rules.reward(1,false)==5)
assert(Rules.reward(4,true)==100 and Rules.reward(6,false)==30)
-- a tier outside 1 to 6 or not a whole number pays nothing
assert(Rules.reward(0,true)==nil and Rules.reward(7,true)==nil)
assert(Rules.reward(2.5,true)==nil and Rules.reward('3',true)==nil and Rules.reward(nil,false)==nil)
assert(Rules.tier(3)==3 and Rules.tier(3.0)==3 and Rules.tier(0)==nil and Rules.tier('x')==nil)

print('rules_test ok')
