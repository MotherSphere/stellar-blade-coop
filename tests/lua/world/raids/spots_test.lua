-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/spots.lua: one spot per tier, tiers 1 to 3 in WasteLandA and 4 to 6 in WasteLandB, no coordinates
-- until read in game. A spot without coordinates is fought in SP's arena. Made-up coordinates in this test only.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Spots=require('world.raids.spots')

-- Shipped: 6 spots, no coordinates yet, so every one is an arena spot; the kiosk has no place yet (no hint).
assert(#Spots.LIST==6)
for t,s in ipairs(Spots.LIST) do
    assert(s.tier==t and s.world==(t<=3 and 'WasteLandA' or 'WasteLandB'),t)
    assert(Spots.WORLDS[s.world],'Each world has its word key')
    assert(s.at==nil and Spots.how(s)=='arena',t)
end
assert(Spots.KIOSK.map=='/game/sbo_world/xion_p' and Spots.KIOSK.at==nil and Spots.KIOSK.radius==150)

-- of: the tier's spot, from the shipped list or a given one
assert(Spots.of(4)==Spots.LIST[4] and Spots.of(7)==nil and Spots.of(nil)==nil)
local list={{tier=1,world='WasteLandA',at={100,200,300},yaw=90,how='world'},
    {tier=2,world='WasteLandA',at={100,200,300},yaw=0,how='arena'},
    {tier=3,world='WasteLandA',at=nil,how='world'}}
assert(Spots.of(2,list)==list[2])
-- how: world only with coordinates and how=world; arena else; nil without a spot
assert(Spots.how(list[1])=='world' and Spots.how(list[2])=='arena' and Spots.how(list[3])=='arena')
assert(Spots.how(nil)==nil)

print('spots_test ok')
