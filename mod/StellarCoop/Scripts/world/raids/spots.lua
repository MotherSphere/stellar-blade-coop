-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/spots.lua: where each tier's raid boss stands and where the kiosk is. One spot per tier: tiers 1 to 3 in
-- the Wasteland (WasteLandA), 4 to 6 in the Great Desert (WasteLandB). at={x,y,z} in cm and yaw in degrees are read in
-- game with coop raid spot; nil until then. A spot with no coordinates is fought in SP's arena. how='world' is set
-- only after the spot passed the open-world spawn test in game.
local Spots={}
-- SBO Xion's map. Copy of world.maps.sboxion's D.MAP (world/maps/sboxion/data.lua).
Spots.XION='/game/sbo_world/xion_p'
-- The kiosk in SBO Xion, beside SP's cabinet and vending spots. at: read in game with coop xion status; nil until
-- then, which shows no hint.
Spots.KIOSK={map=Spots.XION,at=nil,radius=150}
-- world: the world FName online.group's travel.spot takes. Its value: the map's word in the raids word table.
Spots.WORLDS={WasteLandA='wasteland',WasteLandB='desert'}
Spots.LIST={
    {tier=1,world='WasteLandA',at=nil,yaw=nil,how='arena'},
    {tier=2,world='WasteLandA',at=nil,yaw=nil,how='arena'},
    {tier=3,world='WasteLandA',at=nil,yaw=nil,how='arena'},
    {tier=4,world='WasteLandB',at=nil,yaw=nil,how='arena'},
    {tier=5,world='WasteLandB',at=nil,yaw=nil,how='arena'},
    {tier=6,world='WasteLandB',at=nil,yaw=nil,how='arena'},
}
-- The spot of that tier in list (default Spots.LIST), or nil.
function Spots.of(tier,list)
    for _,s in ipairs(list or Spots.LIST) do if s.tier==tier then return s end end
end
-- How a spot is fought: world (coordinates and how='world'), else arena; nil without a spot.
function Spots.how(s)
    if not s then return nil end
    return s.at and s.how=='world' and 'world' or 'arena'
end
return Spots
