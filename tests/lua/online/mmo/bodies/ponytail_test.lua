-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.mmo's copy of closet/head/wear.lua's ponytail physics names (online/mmo/bodies/ponytail.lua): a mesh's
-- physics asset and the ponytail's cloth collision, both by SB's own name rule from a path.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Pony=require('online.mmo.bodies.ponytail')
local p='/Game/Art/Character/PC/'
assert(Pony.collision(p..'CH_P_EVE_08/CH_P_EVE_08.CH_P_EVE_08')==
    p..'CH_P_EVE_08/CH_P_EVE_08_PonytailPhysicsAsset.CH_P_EVE_08_PonytailPhysicsAsset')
assert(Pony.physics(p..'00_HR/EVE_HR_07/CH_P_EVE_Hair07.CH_P_EVE_Hair07')==
    p..'00_HR/EVE_HR_07/CH_P_EVE_Hair07_PhysicsAsset.CH_P_EVE_Hair07_PhysicsAsset')
assert(Pony.collision('')==nil and Pony.collision(nil)==nil and Pony.physics('NoSlash')==nil)
print('online/mmo/bodies ponytail_test ok')
