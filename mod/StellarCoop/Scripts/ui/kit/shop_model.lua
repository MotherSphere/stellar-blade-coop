-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The pause menu's Shop page arrangement (tab 10), no engine call: one Shop category with one row a shop of
-- main/ui.lua's M.shops (the team shop, Night Operation's shop; an off module's left out). ui/kit/online_page.lua draws
-- it as it draws the Online page. Select on a row answers 'shop_team' or 'shop_night': the page answers 'away' (AWAY),
-- ui/kit/pause_tab.lua closes the pause menu, then main/input.lua opens that shop once the game runs. Off a co-op save
-- each row shows the lock word and select answers 'locked', which the page's o.act refuses with that word.
-- tests/lua/ui/kit/shop_model_test.lua covers it.
local M={}
M.AWAY={shop_team=true,shop_night=true}
-- o: {words=function() ui/text's words, shops=function() main/ui.lua's M.shops list ({{id=, open=}, ...}),
-- coop_slot=function(what) main/base.lua's coop_slot: ok, why}.
function M.new(o)
    local self={LIST=1}
    -- One row table a shop id, kept: the page keeps its cursor on a row by identity.
    local rows,mine={},{}
    function self.categories()
        local w,list=o.words(),o.shops()
        if #list==0 then return {} end
        local locked=not (o.coop_slot('shop'))
        local out={}
        for i,shop in ipairs(list) do
            local row=rows[shop.id] or {id=shop.id}
            rows[shop.id],mine[row]=row,true
            row.text=w.hub.shop[shop.id]
            row.shown=locked and w.hub.shop.locked or nil
            out[i]=row
        end
        return {{id='shop',label=w.hub.tabs.shop,sections={{id='shops',label=w.hub.tabs.shop,rows=out}}}}
    end
    -- The owner the page's Page.ask runs a row through (as online_model's owner): point, current, select, close; nil
    -- for a row that is not one of ours.
    function self.owner(row)
        if not mine[row] then return nil end
        local pointed=nil
        return {point=function(_,r) pointed=r end,current=function() return pointed end,change=nil,
            select=function()
                if not (o.coop_slot('shop')) then return 'locked' end
                return 'shop_'..pointed.id
            end,close=function() end}
    end
    function self.forget() end -- No confirm to forget: a shop opens at the first select.
    return self
end
return M
