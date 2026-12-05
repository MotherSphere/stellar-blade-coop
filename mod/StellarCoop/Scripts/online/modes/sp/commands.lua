-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop sp: status, host, join, leave, invite, start <tier>, back, players <1-4|off>, seeds, shop, buy <n|id>, pay,
-- clerk [status|here|go], menu [protocol|rewards|jukebox|online|settings].
-- online/modes/sp/wiring.lua builds it with new(o) at each Lua load.
-- o: sp (online/modes/sp/coop.lua's: start picks solo or host), economy (online/modes/sp/economy/economy.lua's), run
-- (online/modes/sp/run/run.lua's), clerk (online/modes/sp/xion/clerk.lua's: status and here, the in-game checks), menu
-- (online/modes/sp/ui/menu.lua's: open(tab) opens SP's menu on that tab, else on the last one).
local Commands={}
local USE='Use: coop sp [status|host [public|friends|invitation|closed]|join|leave|invite|start <tier>|back|players <1-4|off>|seeds|shop|'
    ..'buy <n|id>|pay|clerk [status|here|go]|menu [protocol|rewards|jukebox|online|settings]]'
local WHO={public=true,friends=true,invitation=true,closed=true}
local TABS={protocol=true,rewards=true,jukebox=true,online=true,settings=true} -- online/modes/sp/ui/menu.lua's tabs.
function Commands.new(o)
    local self={}
    function self.sp(sub,extra,more)
        if more~=nil then return false,USE end
        if sub==nil or sub=='status' then
            if extra~=nil then return false,USE end
            o.sp.poll()
            return true,o.sp.status_line()
        end
        if sub=='host' then
            if extra~=nil and not WHO[extra] then return false,USE end
            local who=extra or 'friends'
            local word=who=='friends' and 'host' or 'host '..who
            local ok,line=o.sp.request(word)
            if not ok then return false,line end
            return true,'Survival Protocol: the online session opens ('..tostring(line)..')'
        end
        if sub=='join' or sub=='leave' or sub=='invite' then
            if extra~=nil then return false,USE end
            local ok,why=o.sp.request(sub)
            if not ok then return false,why end
            return true,'Survival Protocol: '..sub
        end
        if sub=='start' then
            local n=math.tointeger(tonumber(extra))
            if not n then return false,USE end
            return o.sp.start(n)
        end
        if sub=='back' then
            if extra~=nil then return false,USE end
            return o.run.back()
        end
        if sub=='players' then
            if extra=='off' then o.sp.set_fake(nil) return true,'Survival Protocol: fake player count off' end
            local n=math.tointeger(tonumber(extra))
            if not n or n<1 or n>4 then return false,USE end
            o.sp.set_fake(n)
            return true,'Survival Protocol: n='..n..' (fake) while no one is linked'
        end
        if sub=='seeds' or sub=='shop' or sub=='pay' then
            if extra~=nil then return false,USE end
            return o.economy[sub]()
        end
        if sub=='clerk' and (extra==nil or extra=='status') then return o.clerk.status() end
        if sub=='clerk' and extra=='here' then return o.clerk.here() end
        if sub=='clerk' and extra=='go' then return o.clerk.go() end
        if sub=='menu' then
            if extra~=nil and not TABS[extra] then return false,USE end
            local ok,why=o.menu.open(extra)
            if not ok then return false,why end
            return true,'Survival Protocol: the menu opens'..(extra and ' on '..extra or '')
        end
        if sub=='buy' then
            local n=math.tointeger(tonumber(extra))
            if n and n>=1 then return o.economy.buy(n) end
            -- An id is a word with an underscore, as SP's catalogue writes them (d1_c2).
            if extra and extra:find('_') and not extra:find('[^%w_-]') then return o.economy.buy(extra) end
            return false,USE
        end
        return false,USE
    end
    return self
end
return Commands
