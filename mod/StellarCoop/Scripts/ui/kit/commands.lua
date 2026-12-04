-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop guide: the first-launch guide (ui/kit/guide.lua) opened on its first page, on the title screen or in the game
-- world, as the Guide row of the SBO menu's Help tab opens it. coop keys reset [<name>|all]: one key back to its
-- default (menu, closet, host, status, leave, follow, race, bike or emote, or the setting's own name, menu_key and the
-- like), or every key with all or no name, as the key rows of the SBO menu's Settings tab and its Reset all keys row do
-- (ui/kit/menu.lua's reset). closet_key opens the function wheel. menu_key opens the SBO menu on its Online tab.
-- main/commands.lua builds them with new(M) at each Lua load and merges them into the command table. M: main.lua's
-- state, whose guide (ui/kit/guide.lua's) and menu main/ui.lua sets once the UI is built, with the Steam link only;
-- read at each call.
local Kit={}
local USE='Use: coop keys reset [menu|closet|host|status|leave|follow|race|bike|emote|all] (closet: the function '
    ..'wheel key, menu: the SBO menu\'s Online tab key)'
local NAMES={menu=true,closet=true,host=true,status=true,leave=true,follow=true,race=true,bike=true,emote=true,
    all=true}
function Kit.new(o)
    local self={}
    function self.guide(extra)
        if extra~=nil then return false,'Use: coop guide' end
        if not o.guide then return false,'the guide needs the co-op UI, which needs the Steam link' end
        return o.guide.open()
    end
    function self.keys(sub,name,extra)
        name=(name or 'all'):lower():gsub('_key$','')
        if sub~='reset' or extra~=nil or not NAMES[name] then return false,USE end
        if not o.menu then return false,'coop keys needs the co-op UI, which needs the Steam link' end
        return o.menu.reset(name~='all' and name..'_key' or nil)
    end
    return self
end
return Kit
