-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Words for SB's raw item name keys on screen. SB's own rows read wrapped keys such as <Item_BS_Bayonetta_01_Name>
-- and <Item_FaceAccessory_Bayonetta_001_Name> (game checks of 1 Dec 2026: the Nano Suit list, the face accessory
-- list). A key gets its string table entry, else its words (closet/head/stock.lua's plain_name). Display only: SB's
-- row data, its list entries and its detail texts, never its tables or the save.
--
-- o: {log, text=fn(key) -> string|nil (default closet/head/stock.lua's env text)}
-- B13 (sweep of a6b17da6): a description reads a wrapped key too (<Item_FaceAccessory_Bayonetta_002_Content>). A text
-- that is a whole wrapped key gets its string table entry, else an empty line: key words are no description.
-- Names.new(o) -> {words(t) -> words|nil (nil: t is no key), item(x) -> bool (x.ItemName set to its words),
--     block(w) -> bool (a TextBlock's text set to its words), tree(w) -> how many blocks of w's widget tree took words,
--     desc(t) -> text|nil (nil: t is no wrapped key and holds no wrapped Item_ key; a name key its words; a text that
--     holds Item_ keys with each one read), desc_block(w), desc_tree(w): as block and tree with desc}
-- log: 'closet names: <key> -> <words>' once a key a Lua load.
local U=require('core.unreal')
local Stock=require('closet.head.stock')
local Names={}
Names.MAX=200 -- Widgets read in one tree walk at most.
-- Perf round 17 (run34: the collector ran in l_names and l_detail at list opens, 39-79 ms passes; a walk made about
-- 0.5 KB a widget, four closures each): a walk's engine reads go through these functions under pcall, no closure a
-- widget.
local function text_of(w) return U.text(w:GetText()) end
local function set_text(w,t) w:SetText(FText(t)) end
local function root_of(v)
    local t=U.valid(v.WidgetTree)
    return t and U.valid(t.RootWidget)
end
local function count_of(v) return tonumber(v:GetChildrenCount()) or 0 end
local function child_at(v,i) return v:GetChildAt(i) end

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
    -- A wrapped key's description: its string table entry, else an empty line.
    local function entry(key)
        if named[key]==nil then
            local ok,s=pcall(text,key)
            named[key]=ok and type(s)=='string' and not s:match('^%s*<[%w_]+>%s*$') and s or ''
            log('closet names: '..key..' -> '..(named[key]=='' and '(an empty line)' or named[key]))
        end
        return named[key]
    end
    local said_inside=false
    function self.desc(t)
        if type(t)~='string' then return nil end
        if Stock.loc_key(t) then return self.words(t) end
        local key=t:match('^<([%w_]+)>$')
        if key then return entry(key) end
        -- B13 regression (run34): SB's description is FText::Format of its DescFullFormat entry [V Ghidra 26123051:
        -- FUN_142633cc0], so its key sits inside a longer text. Only Item_ keys: SB's rich text tags stay.
        if not t:find('<Item_',1,true) then return nil end
        local out,n=t:gsub('<(Item_[%w_]+)>',function(k) return Stock.loc_key(k) and self.words(k) or entry(k) end)
        if n==0 then return nil end
        if not said_inside then
            said_inside=true
            log(("closet names: a description key inside SB's text '%s': the key read, the rest kept (B13)"):format(t))
        end
        return out
    end
    -- A list item (SB's row or tile object) whose ItemName reads a raw key.
    function self.item(x)
        local w=x and self.words(U.text(x.ItemName))
        if not w then return false end
        x.ItemName=FText(w)
        return true
    end
    -- A TextBlock or RichTextBlock that reads a raw key (as: self.words, or self.desc for a description).
    local function block(w,as)
        w=U.valid(w)
        if not w then return false end
        local ok,t=pcall(text_of,w)
        local words=ok and as(t)
        if not words then return false end
        return (pcall(set_text,w,words))
    end
    function self.block(w) return block(w,self.words) end
    function self.desc_block(w) return block(w,self.desc) end
    -- Every text block in w's widget tree (a list entry, a detail panel): a raw key gets its words.
    local function tree(w,one)
        local n,seen=0,0
        if not Names.walk_said then
            Names.walk_said=true
            log('closet names: tree walks read through named functions, no closure a widget (perf round 17)')
        end
        local function go(v)
            v=U.valid(v)
            if not v or seen>=Names.MAX then return end
            seen=seen+1
            if one(v) then n=n+1 end
            local ok,r=pcall(root_of,v)
            if ok and r then go(r) end
            local okc,c=pcall(count_of,v)
            for i=0,(okc and c or 0)-1 do
                local okx,x=pcall(child_at,v,i)
                if okx then go(x) end
            end
        end
        go(w)
        return n
    end
    function self.tree(w) return tree(w,self.block) end
    function self.desc_tree(w) return tree(w,self.desc_block) end
    return self
end

return Names
