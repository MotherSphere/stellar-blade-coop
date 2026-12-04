-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.mmo's copy of the ponytail physics piece of closet/head/wear.lua (named_physics and body_collision, December
-- 2026), taken from a body mesh's path in place of EVE: its own from then on. SB's equip step FUN_1424c12e0 (Ghidra,
-- build 26123051, closet/head/wear.lua's header) names a mesh's physics asset "{0}/{1}_PhysicsAsset.{2}_PhysicsAsset"
-- when the mesh has none. It names the ponytail's cloth collision
-- "{0}/{1}_PonytailPhysicsAsset.{2}_PonytailPhysicsAsset" from the body mesh ({0} the path before its last '/', {1} {2}
-- the name). The ponytail component takes the collision in OverrideClothPhysicsAsset before its SetSkeletalMesh.
local Pony={}
-- A mesh's physics asset by the game's name, or nil.
function Pony.physics(path)
    local dir,name=(path or ''):match('^(.*)/([^/]+)%.[^/]*$')
    return dir and dir..'/'..name..'_PhysicsAsset.'..name..'_PhysicsAsset' or nil
end
-- The ponytail collision the game names from the body mesh, or nil.
function Pony.collision(body)
    local package=(body or ''):match('^(.-)%.') or ''
    local dir,name=package:match('^(.*)/([^/]+)$')
    return dir and dir..'/'..name..'_PonytailPhysicsAsset.'..name..'_PonytailPhysicsAsset' or nil
end
return Pony
