-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO shared world's wiring (online/mmo/): its 250 ms tick (main/pass.lua) and coop realm. The export realm is
-- online/mmo/mmo.lua's object: realm.state().joined is what world.weather and world.daynight read as not solo.
-- name_block: the Online page's SBO name block, coop name: her SBO name.
return {
uses={},
exports={'realm','name_block'},
new=function(M)
local U=require('core.unreal')
M.realm=require('online.mmo.mmo').new({
    ask=function(line)
        if not M.link then return false,'the shared world needs the native part' end
        return M.ask(line)()
    end,
    status=function() return M.link and M.link.status() end,
    her=function() -- EVE, or nil while no pawn stands (a loading screen, the tests' fixture).
        local ok,eve=pcall(function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end)
        return ok and eve or nil
    end,
    map_of=U.map_of,
    place=function(eve)
        local at,rot=U.value_of(eve:K2_GetActorLocation()),U.value_of(eve:K2_GetActorRotation())
        return at.X,at.Y,at.Z,rot.Yaw
    end,
    tell=M.tell,log=M.log})
-- The Online page's SBO name block (main/input.lua lists it).
function M.name_block(w) return M.realm.name_block(w) end
return require('online.mmo.commands').new({realm=M.realm})
end,
}
