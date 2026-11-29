-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Gun mode's entry in the function wheel (main/functions.lua gathers it through M.gunmode_wheel): the tap of D-pad
-- Right's toggle, run as coop gun. o: {run=function(name) -> ok, message (main/commands.lua's M.run)}.
local Wheel={}
function Wheel.new(o)
    return {title=function(w) return w.row.gun_mode end,run=function() return o.run('gun') end}
end
return Wheel
