-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop gm: the staff tools' words (online/staff/staff.lua), the whole rest of the line as main/input.lua gives it.
-- coop staff (or coop staff status): the native part's gm= line. online/staff/wiring.lua builds it with new(o) at each
-- Lua load and main/loader.lua merges it into the command table. o: staff (online/staff/staff.lua's), status().
local Commands={}
local USE='Use: coop staff [status]'
function Commands.new(o)
    local self={}
    function self.gm(text) return o.staff.command(text) end
    function self.staff(sub,extra)
        if extra~=nil or (sub~=nil and sub~='status') then return false,USE end
        local line=('\n'..(o.status() or '')):match('\n(gm=[^\r\n]*)')
        return true,line or 'online.staff: no status from the native part yet'
    end
    return self
end
return Commands
