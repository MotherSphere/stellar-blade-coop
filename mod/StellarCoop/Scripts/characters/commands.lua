-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character <name> puts that character of characters/roster.lua on EVE; coop character off gives EVE back;
-- coop character <name> mix keeps EVE's suit materials on her body; coop character list names the roster; coop
-- character alone, or status, prints the status line. o.wear is
-- M.characters (nil without the Steam link). characters/wiring.lua builds it with new(o) at each Lua load and
-- main/loader.lua merges it into the command table.
local Roster=require('characters.roster')
local Commands={}
local USE='Use: coop character [<name> [mix]|off|list]'
function Commands.new(o)
    local self={}
    function self.character(sub,extra)
        local mix=extra=='mix' and Roster.get(sub)~=nil
        if extra~=nil and not mix or sub~=nil and sub~='off' and sub~='list' and sub~='status' and not Roster.get(sub) then
            return false,USE
        end
        if sub=='list' then
            local names={}
            for i,id in ipairs(Roster.list) do names[i]=id..' ('..Roster.get(id).name..')' end
            return true,'coop character: '..table.concat(names,', ')
        end
        if not o.wear then return false,'coop character needs the Steam link and the native part' end
        if sub=='off' then return o.wear.off() end
        if sub==nil or sub=='status' then return o.wear.status() end
        return o.wear.put(sub,mix)
    end
    -- coop character stage <name>|eve|off: a roster row on SB's menu stage, or EVE back there (o.stage,
    -- characters/stage.lua). It needs no Steam link.
    local character=self.character
    function self.character(sub,extra)
        if sub~='stage' then return character(sub,extra) end
        if extra==nil then return false,'Use: coop character stage <name>|eve|off' end
        if extra=='off' then return o.stage.off() end
        return o.stage.show(extra)
    end
    return self
end
return Commands
