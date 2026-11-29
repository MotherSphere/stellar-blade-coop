-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copies tests/lua/ui/kit/pause_tab_test.lua's free (a freed widget reads invalid, any other read counts in touched).
-- Fakes of SB's Equipment page for closet/equip/list.lua and salon.lua: a ListView (ListView_Inven) or TileView
-- (TileView_ItemList) with GetListItems, GetNumItems, AddItem, RemoveItem, BP_GetSelectedItem, GetIndexForItem and
-- GetDisplayedEntryWidgets; data objects with settable props; the master's tree WB_Equip_Set > WB_Equip_Inven >
-- ListView_Inven, WB_DetailSelect and WB_Equip_MainTab > WB_Equip_LookButton1..7; a Hair Salon grid. Every engine call
-- that changes something is logged in F.calls.
local F = {}
F.touched, F.calls = 0, {}
local n = 0
function F.reset() F.touched, F.calls = 0, {} end
local function call(what) F.calls[#F.calls + 1] = what end
F.call = call

-- A live object named name (its full name 'Class <name>_<n>').
function F.obj(name, fields)
    local o = fields or {}
    n = n + 1
    local full = 'Class ' .. (name or 'Object') .. '_' .. n
    o.type = function() return 'UObject' end
    o.IsValid = function() return true end
    o.GetAddress = function() return n end
    o.GetFullName = o.GetFullName or function() return full end
    return o
end
-- SB freed this object: it reads invalid. Any other read counts in F.touched.
function F.free(o)
    local kept = {}
    for k, v in pairs(o) do kept[k] = v end
    for k in pairs(kept) do o[k] = nil end
    setmetatable(o, {__index = function(_, k)
        if k == 'type' or k == 'GetAddress' then return kept[k] end
        if k == 'IsValid' then return function() return false end end
        F.touched = F.touched + 1
        return kept[k]
    end})
end
-- An object every read of which counts in F.touched (it must never be read).
function F.untouchable()
    return setmetatable({}, {__index = function() F.touched = F.touched + 1 end})
end

F.CLASS = F.obj('BP_EquipInvenData_C')
F.TILE_CLASS = F.obj('BP_HairSalonItemData_Tile_C')
function F.item(props, cls)
    local o = F.obj('Item', props or {})
    local c = cls or F.CLASS
    o.GetClass = function() return c end
    return o
end
-- An SB row of the Nano Suit list: alias, DataIndex i, the 15 props.
function F.row(i, alias, slot)
    return F.item({ItemName = 'Name ' .. i, Rarity = 3, Equiped = false, ShowCount = false, Count = 0,
        IconAssetPath = "Texture2D'/Game/I" .. i .. ".I" .. i .. "'", SlotType = slot or 1, DataIndex = i,
        EnhanceLevel = 0, RedDotState = 2, ItemAlias = alias or ('BS_' .. i), StoreCount = 0, ChargeCount = 0,
        OverrideHide = false, bFavorites = false})
end
function F.tile(i, alias)
    return F.item({ItemName = 'Hair ' .. i, IconAssetPath = "Texture2D'/Game/H" .. i .. ".H" .. i .. "'",
        Purchased = true, ItemAlias = alias or ('HR_' .. i), Equiped = false, Index = i, RedDotState = 0},
        F.TILE_CLASS)
end

-- StaticConstructObject(cls, outer): a new item of that class, logged.
StaticConstructObject = function(cls, outer)
    call('construct')
    return F.item({}, cls)
end
FName = function(s) return s end
FText = function(s) return s end

-- A ListView or TileView over items (0-based engine indices). lv.items is its list; lv.select(i) selects index i;
-- lv.hover(i) puts the mouse on the entry of index i (nil: none).
function F.view(items)
    local lv = F.obj('ListView_Inven')
    lv.items, lv.sel, lv.hovered = items or {}, nil, nil
    function lv:GetListItems() local out = {} for i, x in ipairs(self.items) do out[i] = x end return out end
    function lv:GetNumItems() return #self.items end
    function lv:AddItem(x) call('AddItem'); self.items[#self.items + 1] = x end
    function lv:RemoveItem(x)
        call('RemoveItem')
        for i, y in ipairs(self.items) do if y == x then table.remove(self.items, i) return end end
    end
    function lv:BP_GetSelectedItem() return self.sel end
    function lv:BP_SetSelectedItem(x) call('BP_SetSelectedItem'); self.sel = x end
    function lv:GetIndexForItem(x)
        for i, y in ipairs(self.items) do if y == x then return i - 1 end end
        return -1
    end
    function lv:GetDisplayedEntryWidgets()
        local out = {}
        for i, x in ipairs(self.items) do
            out[#out + 1] = F.obj('Entry', {item = x, IsHovered = function() return self.hovered == i - 1 end})
        end
        return out
    end
    function lv.select(i) lv.sel = i and lv.items[i + 1] or nil end
    function lv.hover(i) lv.hovered = i end
    return lv
end
-- UserObjectListEntryLibrary's default object: GetListItemObject(entry).
local LIB = F.obj('UserObjectListEntryLibrary', {GetListItemObject = function(_, e) return e.item end})
local found_paths = {['/Script/UMG.Default__UserObjectListEntryLibrary'] = LIB}
StaticFindObject = function(path) return found_paths[path] end

-- A widget with a visibility (ESlateVisibility: 0 Visible, 1 Collapsed, 2 Hidden, 4 SelfHitTestInvisible).
function F.widget(name, vis)
    local w = F.obj(name)
    w.vis = vis or 0
    function w:GetVisibility() return self.vis end
    function w:SetVisibility(v) call('SetVisibility ' .. name .. ' ' .. v); self.vis = v end
    function w:IsVisible() return self.vis ~= 1 and self.vis ~= 2 end
    return w
end

-- The pause menu master with the Equipment page's tree. o: {items, list=true (Inven shown), focused=n (the focused
-- LookButton), no_inven=true}. Returns {master, set, inven, lv, detail, main, buttons}.
function F.page(o)
    o = o or {}
    local p = {}
    p.lv = F.view(o.items or {})
    p.inven = F.widget('WB_Equip_Inven', o.list == false and 1 or 4)
    p.inven.ListView_Inven = p.lv
    p.detail = F.widget('WB_DetailSelect', 0)
    p.main = F.obj('WB_Equip_MainTab')
    p.buttons = {}
    for i = 1, 7 do
        local b = F.obj('WB_Equip_LookButton' .. i)
        b.HasKeyboardFocus = function() return p.focused == i end
        b.HasFocusedDescendants = function() return false end
        p.main['WB_Equip_LookButton' .. i] = b
        p.buttons[i] = b
    end
    p.focused = o.focused
    p.set = F.obj('WB_Equip_Set', {WB_Equip_Inven = not o.no_inven and p.inven or nil, WB_DetailSelect = p.detail,
        WB_Equip_MainTab = p.main})
    p.master = F.obj('WB_GameMenu_Master', {WB_Equip_Set = p.set})
    return p
end
function F.rows(n, prefix)
    local out = {}
    for i = 1, n do out[i] = {id = (prefix or 'custom:c') .. i, text = 'Ours ' .. i} end
    return out
end
function F.count(what)
    local c = 0
    for _, x in ipairs(F.calls) do if x == what then c = c + 1 end end
    return c
end
return F
