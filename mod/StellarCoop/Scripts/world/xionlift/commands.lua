-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop lift (a test tool, needing the Steam link and SBO Xion's zSBO_Xion test pak): coop lift place puts the end of
-- the map EVE is in (Xion: the top, SBO Xion: the bottom) where she stands, facing where she looks; coop lift remove
-- takes that end away; coop lift ride presses the lift as menu_key does in its cabin; coop lift status, or the word
-- alone, prints its status line (world/xionlift/lift.lua, o.lift; nil without the Steam link).
-- world/xionlift/wiring.lua builds it with new(o) at each Lua load and main/loader.lua merges it into the command
-- table.
local Commands={}
local USE='Use: coop lift [place|remove|ride|status]'
function Commands.new(o)
    local self={}
    function self.lift(sub,extra)
        if extra~=nil or sub~=nil and sub~='place' and sub~='remove' and sub~='ride' and sub~='status' then
            return false,USE
        end
        if not o.lift then return false,'coop lift needs the Steam link and the native part' end
        if sub=='place' then return o.lift.place() end
        if sub=='remove' then return o.lift.remove() end
        if sub=='ride' then return o.lift.press() end
        return o.lift.status()
    end
    return self
end
return Commands
