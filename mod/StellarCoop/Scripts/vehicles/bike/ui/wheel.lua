-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The bike's entry in the function wheel (main/functions.lua gathers it through M.bike_wheel): the summon, run as
-- coop bike. o: {run=function(name) -> ok, message (main/commands.lua's M.run)}.
local Wheel={}
function Wheel.new(o)
    return {title=function(w) return w.row.bike end,run=function() return o.run('bike') end}
end
return Wheel
