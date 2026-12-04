-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character <name> puts that character of characters/roster.lua on EVE; coop character off gives EVE back;
-- coop character <name> mix keeps EVE's suit materials on her body; coop character list names the roster; coop
-- character alone, or status, prints the status line; coop character probe logs the real size check. o.wear is
-- M.characters (nil without the Steam link). characters/wiring.lua builds it with new(o) at each Lua load and
-- main/loader.lua merges it into the command table.
local Roster=require('characters.roster')
local Commands={}
local USE='Use: coop character [<name> [mix]|off|list]'
function Commands.new(o)
    local self={}
    function self.character(sub,extra)
        local mix=extra=='mix' and Roster.get(sub)~=nil
        if extra~=nil and not mix or sub~=nil and sub~='off' and sub~='list' and sub~='status'
            and sub~='probe' and not Roster.get(sub) then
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
        if sub=='probe' then return o.wear.probe() end
        return o.wear.put(sub,mix)
    end
    -- coop character stage <name>|eve|on|off: a roster row on SB's menu stage, or EVE back there (o.stage,
    -- characters/stage.lua). on enters the stage from the native part; off gives EVE back there, then leaves it. The
    -- rows need no Steam link.
    local character=self.character
    function self.character(sub,extra)
        if sub~='stage' then return character(sub,extra) end
        if extra==nil then return false,'Use: coop character stage <name>|eve|on|off' end
        if extra=='on' then return o.stage.enter() end
        if extra=='off' then return o.stage.close() end
        return o.stage.show(extra)
    end
    -- coop character pick: the character creator (o.creator(): M.character_creator, nil without the Steam link) on
    -- its Character tab, on the pick in coop-creator.txt.
    local before_pick=self.character
    function self.character(sub,extra)
        if sub~='pick' then return before_pick(sub,extra) end
        if extra~=nil then return false,'Use: coop character pick' end
        local creator=o.creator and o.creator()
        local ok,why
        if creator then ok,why=creator.open(2) end
        if ok==nil then return false,'coop character pick needs the Steam link and the co-op UI' end
        return ok,why
    end
    return self
end
return Commands
