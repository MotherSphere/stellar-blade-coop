-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/rules.lua: what a raid costs and pays. A warp costs 10 Beta Seeds. A kill pays 25 x tier on the first
-- kill of that tier on a day, else 5 x tier. The boss is down for 3600 s of real time after a kill. Pure.
local Rules={PRICE=10,RESPAWN=3600,FIRST=25,LATER=5}

-- The tier as a whole number 1 to 6, else nil.
function Rules.tier(t)
    local n=math.type(t) and math.tointeger(t)
    if n and n>=1 and n<=6 then return n end
end

-- The seeds a kill of that tier pays (first: no kill of that tier yet that day), or nil for a bad tier.
function Rules.reward(tier,first)
    local n=Rules.tier(tier)
    if not n then return nil end
    return n*(first and Rules.FIRST or Rules.LATER)
end

return Rules
