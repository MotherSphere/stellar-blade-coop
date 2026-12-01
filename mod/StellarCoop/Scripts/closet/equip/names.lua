-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Words for SB's raw item name keys on screen. SB's own rows read wrapped keys such as <Item_BS_Bayonetta_01_Name>
-- and <Item_FaceAccessory_Bayonetta_001_Name> (game checks of 1 Dec 2026: the Nano Suit list, the face accessory
-- list). A key gets its string table entry, else its words (closet/head/stock.lua's plain_name). Display only: SB's
-- row data, its list entries and its detail texts, never its tables or the save.
--
-- o: {log, text=fn(key) -> string|nil (default closet/head/stock.lua's env text)}
-- Names.new(o) -> {words(t) -> words|nil (nil: t is no key), item(x) -> bool (x.ItemName set to its words),
--     block(w) -> bool (a TextBlock's text set to its words), tree(w) -> how many blocks of w's widget tree took words}
-- log: 'closet names: <key> -> <words>' once a key a Lua load.
local U=require('core.unreal')
local Stock=require('closet.head.stock')
local Names={}
Names.MAX=200 -- Widgets read in one tree walk at most.

function Names.new(o)
    local log=o.log or function() end
    local text=o.text or function(key) return Stock.env(log).text(key) end
    local named={}
    local self={}
    function self.words(t)
        local key=Stock.loc_key(t)
        if not key then return nil end
        if not named[key] then
            named[key]=Stock.plain_name(key,text)
            log('closet names: '..key..' -> '..named[key])
        end
        return named[key]
    end
    -- A list item (SB's row or tile object) whose ItemName reads a raw key.
    function self.item(x)
        local w=x and self.words(U.text(x.ItemName))
        if not w then return false end
        x.ItemName=FText(w)
        return true
    end
    -- A TextBlock or RichTextBlock that reads a raw key.
    function self.block(w)
        w=U.valid(w)
        if not w then return false end
        local ok,t=pcall(function() return U.text(w:GetText()) end)
        local words=ok and self.words(t)
        if not words then return false end
        return (pcall(function() w:SetText(FText(words)) end))
    end
    -- Every text block in w's widget tree (a list entry, a detail panel): a raw key gets its words.
    function self.tree(w)
        local n,seen=0,0
        local function go(v)
            v=U.valid(v)
            if not v or seen>=Names.MAX then return end
            seen=seen+1
            if self.block(v) then n=n+1 end
            pcall(function()
                local tree=U.valid(v.WidgetTree)
                if tree and U.valid(tree.RootWidget) then go(tree.RootWidget) end
            end)
            local c=0
            pcall(function() c=tonumber(v:GetChildrenCount()) or 0 end)
            for i=0,c-1 do
                local ok,x=pcall(function() return v:GetChildAt(i) end)
                if ok then go(x) end
            end
        end
        go(w)
        return n
    end
    return self
end

return Names
