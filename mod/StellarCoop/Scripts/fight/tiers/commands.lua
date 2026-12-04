-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/commands.lua: coop tiers [status|on|off|pay|force <1-3|boss>]. status: the flow's line. on and off: the
-- setting of this co-op save. pay: the open kills now. force: the next eligible spawn gets that tier (a test word).
-- o: tiers (fight/tiers/tiers.lua's).
local Commands={}
local USE='Use: coop tiers [status|on|off|pay|force <1-3|boss>]'
function Commands.new(o)
    local self={}
    function self.tiers(sub,extra,more)
        if more~=nil then return false,USE end
        if sub=='force' then
            if extra==nil then return false,USE end
            return o.tiers.force(extra)
        end
        if extra~=nil then return false,USE end
        if sub==nil or sub=='status' then return true,o.tiers.line() end
        if sub=='on' or sub=='off' then
            local ok,why=o.tiers.set(sub=='on')
            if not ok then return false,why end
            return true,'world tiers: '..sub..' for this save'
        end
        if sub=='pay' then
            local paid,why=o.tiers.pay()
            if not paid then return false,why end
            return true,'world tiers: '..paid..' Beta Seeds paid'..(why and ' ('..tostring(why)..')' or '')
        end
        return false,USE
    end
    return self
end
return Commands
