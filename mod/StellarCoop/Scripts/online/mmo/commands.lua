-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop realm: on joins the SBO shared world on this map (the local test build only), off leaves it, status (or
-- nothing) shows the native part's realm= line, with <steamid>|off lists a member bot in her join or stops, probe
-- on|off asks the sender's probe log (online/mmo/acts/), mirror <0-18>|off asks the mirror slot (online/mmo/bodies/
-- feed.h), bench <0-64> [full|simple|mix]|off and benchset <word> <value> run the body bench (online/mmo/bodies/
-- bench.h). coop name
-- asks her SBO name; coop name <pseudo> checks it, then sets it. online/mmo/wiring.lua builds it with new(o) at each Lua load and
-- main/loader.lua merges it into the command table. o: realm (online/mmo/mmo.lua's).
local Mmo=require('online.mmo.mmo')
local Commands={}
function Commands.new(o)
    local self={}
    -- coop name [pseudo]: main/input.lua gives the whole rest of the line, spaces kept.
    function self.name(text) return o.realm.name(text) end
    -- coop realm bench <n> <kind> and benchset <word> <value> take a third word (main/input.lua passes 7 words).
    function self.realm(sub,arg,extra)
        if extra~=nil and sub~='bench' and sub~='benchset' then return false,Mmo.USE end
        return o.realm.command(sub,arg,extra)
    end
    return self
end
return Commands
