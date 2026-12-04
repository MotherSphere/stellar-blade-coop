-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop scaling: alone or with status, Enemy scaling's line (scaling=<on|off> n=<n> ...). fight/scaling/wiring.lua builds
-- it with new(o) at each Lua load and main/loader.lua merges it into the command table. o: scaling
-- (fight/scaling/scaling.lua's).
local Commands={}
local USE='Use: coop scaling [status]'
function Commands.new(o)
    local self={}
    function self.scaling(sub,extra)
        if extra~=nil or (sub~=nil and sub~='status') then return false,USE end
        return true,o.scaling.line()
    end
    return self
end
return Commands
