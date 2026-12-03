-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copies tests/lua/ui/kit/pause_tab_test.lua's free (a freed widget reads invalid, any other read counts in touched).
-- Fakes of SB's Equipment page for closet/equip/list.lua and salon.lua: a ListView (ListView_Inven) or TileView
-- (TileView_ItemList) with GetListItems, GetNumItems, AddItem, RemoveItem, BP_GetSelectedItem, GetIndexForItem and
-- GetDisplayedEntryWidgets; data objects with settable props; the master's tree WB_Equip_Set > WB_Equip_Inven >
-- ListView_Inven, WB_DetailSelect and WB_Equip_MainTab > WB_Equip_LookButton1..7; a Hair Salon grid. Every engine call
-- that changes something is logged in F.calls. Widgets made by WidgetBlueprintLibrary's Create or a panel class's
-- StaticConstructObject (F.panel: AddChild, AddChildToCanvas, RemoveFromParent, SetUserFocus, HasKeyboardFocus,
-- IsHovered, a WidgetTree whose root holds an Image), the detail panel's Text_ItemName and Text_Desc (F.text).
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
    local at = n -- Each object its own address (a read of the counter gave every object the latest one).
    o.GetAddress = function() return at end
    o.GetFullName = o.GetFullName or function() return full end
    o.GetFName = o.GetFName or function() return name or 'Object' end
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
    o.IsA = function(_, k) return k == c end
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
    if cls.make then return cls.make(outer) end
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
    function lv:RegenerateAllEntries() call('RegenerateAllEntries') end
    function lv:BP_ScrollItemIntoView(x) call('BP_ScrollItemIntoView'); self.scrolled = x end
    function lv:NavigateToIndex(i) call('NavigateToIndex'); self.navigated = i end
    function lv:ScrollIndexIntoView(i) call('ScrollIndexIntoView'); self.scroll_index = i end
    function lv:SetSelectedIndex(i) call('SetSelectedIndex'); self.sel = self.items[i + 1] end
    function lv:BP_NavigateToItem(x) call('BP_NavigateToItem'); self.navigated_item = x end
    function lv:ClearListItems() call('ClearListItems'); self.items, self.sel = {}, nil end
    -- lv.offset: the scroll offset in rows (a part of a row too), lv.first its whole part. SetScrollOffset (logged as
    -- 'SetScrollOffset <x>') sets both at once, as the engine's next tick. lv.rows: the rows the view holds (nil: no
    -- end). An offset that leaves room under the last item back-fills to items - lv.rows, 0 when all items fit. With
    -- lv.bEnableFixedLineOffset an offset lands at its whole part less lv.FixedLineScrollOffset (at least 0).
    function lv:SetScrollOffset(x)
        call('SetScrollOffset ' .. x)
        local n, h, fixed = #self.items, self.rows, self.bEnableFixedLineOffset and self.FixedLineScrollOffset
        local function target(d) return fixed and math.max(0, math.floor(d) - fixed) or math.max(0, d) end
        self.offset = target(x)
        if h and n <= h then self.offset = 0 elseif h and self.offset + h > n then self.offset = target(n - h) end
        self.first = math.floor(self.offset)
    end
    function lv:SetScrollAnimationEnabled(b) call('SetScrollAnimationEnabled ' .. tostring(b)) end
    -- lv.first: the 0-based index of the first entry drawn (a scroll), lv.shown: how many are drawn (nil: all).
    -- One entry widget an item, kept across calls (UMG keeps its drawn entries until it draws them again).
    function lv:GetDisplayedEntryWidgets()
        local out = {}
        self.entry_of = self.entry_of or {}
        for i, x in ipairs(self.items) do
            if i - 1 < (self.first or 0) or (self.shown and i - 1 >= (self.first or 0) + self.shown) then goto skip end
            local e = self.entry_of[x]
            if not e then
                local list = self
                e = F.obj('Entry', {item = x, IsHovered = function(w) return list.hovered == w.at end})
                self.entry_of[x] = e
            end
            e.at = i - 1
            out[#out + 1] = e
            ::skip::
        end
        return out
    end
    -- A widget too: a visibility (SetVisibility logged as 'SetVisibility ListView_Inven <v>'), its parent panel
    -- (lv.parent), RemoveFromParent (logged), IsA (no class).
    lv.vis = 0
    function lv:GetVisibility() return self.vis end
    function lv:SetVisibility(v) call('SetVisibility ListView_Inven ' .. v); self.vis = v end
    function lv:IsVisible() return self.vis ~= 1 and self.vis ~= 2 end
    function lv:GetParent() return self.parent end
    function lv:IsA() return false end
    function lv:RemoveFromParent()
        call('RemoveFromParent ListView_Inven')
        local up = rawget(self, 'parent')
        for i, x in ipairs(up and up.children or {}) do if x == self then table.remove(up.children, i) break end end
        self.parent = nil
    end
    function lv.select(i) lv.sel = i and lv.items[i + 1] or nil end
    function lv.hover(i) lv.hovered = i end
    return lv
end
-- UserObjectListEntryLibrary's default object: GetListItemObject(entry).
local LIB = F.obj('UserObjectListEntryLibrary', {GetListItemObject = function(_, e) return e.item end})
-- SB's blank list entry class (closet/equip/list.lua List.EMPTY); F.blank() one such entry.
F.EMPTY = F.obj('SBListViewEmptyItem')
-- Review of round 13: it has an SB row's name fields, so a check that took a blank for a row fails on the loop it
-- makes, not on a nil read.
function F.blank() return F.item({ItemName = '', ItemAlias = 'None', SlotType = 0, DataIndex = 0}, F.EMPTY) end
local found_paths = {['/Script/UMG.Default__UserObjectListEntryLibrary'] = LIB, ['/Script/SB.SBListViewEmptyItem'] = F.EMPTY}
F.paths = found_paths
StaticFindObject = function(path) return found_paths[path] end

-- UWidget's navigation setters on w: SetNavigationRuleExplicit(dir, target) into w.nav[dir], SetNavigationRuleBase(dir,
-- rule) into w.base[dir], each logged as '<name> <setter>'.
function F.navigable(w)
    w.nav, w.base = {}, {}
    function w:SetNavigationRuleExplicit(d, t) call(self:GetFName() .. ' explicit'); self.nav[d] = t end
    function w:SetNavigationRuleBase(d, r) call(self:GetFName() .. ' base'); self.base[d] = r end
    return w
end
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
    -- WB_Equip_Inven's tree [V P3 log:363, names cut short]: Overlay_1 > the header 'Nano Suit', the sort label
    -- 'Default' (the fakes' names) and Overlay_2 > ListView_Inven; put in with no call logged.
    p.header, p.label = F.text('Text_ListName', 'Nano Suit'), F.text('Text_SortLabel', 'Default')
    p.overlay, p.list_root = F.panel('Overlay_2'), F.panel('Overlay_1')
    p.list_root.children = {p.header, p.label, p.overlay}
    p.overlay.children = {p.lv}
    p.header.parent, p.label.parent, p.overlay.parent, p.lv.parent = p.list_root, p.list_root, p.list_root, p.overlay
    p.lv.Slot = F.obj('Slot', {HorizontalAlignment = 3, VerticalAlignment = 3,
        Padding = {Left = 0, Top = 8, Right = 0, Bottom = 0}})
    p.inven.WidgetTree = F.obj('WidgetTree', {RootWidget = p.list_root})
    p.detail = F.widget('WB_DetailSelect', 0)
    p.title, p.desc = F.text('Text_ItemName', 'SB name'), F.text('Text_Desc', 'SB desc')
    p.detail.Text_ItemName, p.detail.Text_Desc = p.title, p.desc
    p.main = F.obj('WB_Equip_MainTab')
    -- Focus inside the tab: one of its LookButtons (or a copy there) is focused.
    p.main.HasFocusedDescendants = function(self)
        for k, b in pairs(self) do
            if type(k) == 'string' and k:find('^WB_Equip_LookButton') and type(b) == 'table' and not getmetatable(b)
                and b.HasKeyboardFocus
                and (b:HasKeyboardFocus() or b:HasFocusedDescendants()) then return true end
        end
        return false
    end
    p.buttons = {}
    local vb = F.panel('VerticalBox_0')
    p.main.VerticalBox_0 = vb
    for i = 1, 7 do
        local b = F.obj('WB_Equip_LookButton' .. i)
        b.GetClass = function() return F.BUTTON_CLASS end
        b.SetUserFocus = function() call('SetUserFocus WB_Equip_LookButton' .. i) end
        b.HasKeyboardFocus = function() return p.focused == i end
        b.HasFocusedDescendants = function() return false end
        b.GetParent = function(self) return self.parent end
        F.navigable(b)
        p.main['WB_Equip_LookButton' .. i] = b
        p.buttons[i] = b
    end
    -- SB's icons: LookButton1 the worn suit's, LookButton3 the earring's, on the same icon Image.
    F.button_tree(p.buttons[1], F.obj('Texture2D_Suit'))
    F.button_tree(p.buttons[3], F.obj('Texture2D_Earring'))
    -- VerticalBox_0's Exterior and Comrades children [V P3 log], added with no call logged.
    local function row(name, a, b)
        local hb = F.panel(name)
        for _, x in ipairs({a, b}) do if x then hb.children[#hb.children + 1] = x; x.parent = hb end end
        return hb
    end
    p.comrades = F.panel('HB_Patrner_Title')
    p.sb_rows = {F.panel('HB_Look_Title'), row('HorizontalBox_3', p.buttons[1], p.buttons[2]),
        row('HorizontalBox_4', p.buttons[3], p.buttons[7]), p.comrades,
        row('HorizontalBox_6', p.buttons[4], p.buttons[5]),
        row('HorizontalBox_7', p.buttons[6])}
    for _, x in ipairs(p.sb_rows) do vb.children[#vb.children + 1] = x; x.parent = vb end
    p.focused = o.focused
    p.set = F.obj('WB_Equip_Set', {WB_Equip_Inven = not o.no_inven and p.inven or nil, WB_DetailSelect = p.detail,
        WB_Equip_MainTab = p.main})
    p.inven.GetClass = function() return F.LIST_CLASS end
    p.root = F.panel('CanvasPanel_0')
    p.master = F.obj('WB_GameMenu_Master', {WB_Equip_Set = p.set,
        WidgetTree = F.obj('WidgetTree', {RootWidget = p.root})})
    return p
end
-- A TextBlock named name showing text (GetText, SetText logged as 'SetText <name>'; IsA /Script/UMG.TextBlock).
F.TEXT = F.obj('TextBlock')
found_paths['/Script/UMG.TextBlock'] = F.TEXT
function F.text(name, text)
    local t = F.obj(name, {t = text})
    function t:GetText() return self.t end
    function t:SetText(x) call('SetText ' .. name); self.t = x end
    function t:IsA(c) return c == F.TEXT end
    return t
end
F.IMAGE = F.obj('Image')
local function name_of(w) return w:GetFName() end
found_paths['/Script/UMG.Image'] = F.IMAGE
-- A panel widget named name: its children (AddChild, AddChildToCanvas answer a slot), RemoveFromParent, SetUserFocus,
-- focus (HasKeyboardFocus) and hover (IsHovered) flags, a WidgetTree whose root panel holds an Image (img).
function F.panel(name)
    local w = F.navigable(F.widget(name, 0))
    w.children = {}
    local function slot()
        local sl = F.obj('Slot', {Padding = {Left = 0, Top = 0, Right = 0, Bottom = 0}, HorizontalAlignment = 0,
            VerticalAlignment = 0, Size = {Value = 1, SizeRule = 0}})
        for _, k in ipairs({'SetPosition', 'SetSize', 'SetAutoSize', 'SetZOrder', 'SetPadding',
                'SetHorizontalAlignment', 'SetVerticalAlignment'}) do
            sl[k] = function(_, v) sl[k .. '_v'] = v end
        end
        function sl:GetPosition() return self.SetPosition_v end
        function sl:GetSize() return self.SetSize_v end
        function sl:GetZOrder() return self.SetZOrder_v or 0 end
        return sl
    end
    function w:AddChild(c) call('AddChild ' .. name); self.children[#self.children + 1] = c; c.parent = self
        local sl = slot(); c.Slot = sl; return sl end
    function w:GetChildIndex(c) for i, x in ipairs(self.children) do if x == c then return i - 1 end end return -1 end
    function w:RemoveChild(c)
        call('RemoveChild ' .. name)
        for i, x in ipairs(self.children) do if x == c then table.remove(self.children, i); return true end end
        return false
    end
    function w:GetParent() return self.parent end
    function w:AddChildToCanvas(c) call('AddChildToCanvas ' .. name); self.children[#self.children + 1] = c
        c.parent = self; local sl = slot(); c.slot = sl; return sl end
    function w:GetChildrenCount() return #self.children end
    function w:GetChildAt(i) return self.children[i + 1] end
    function w:RemoveFromParent()
        call('RemoveFromParent ' .. name)
        local up = rawget(self, 'parent')
        for i, x in ipairs(up and up.children or {}) do if x == self then table.remove(up.children, i) break end end
    end
    function w:SetUserFocus() call('SetUserFocus ' .. name) end
    function w:SetClipping(v) self.clip = v end
    function w:HasKeyboardFocus() return self.focus == true end
    -- As Slate's focus path: a child with the focus or with a focused descendant (the plain fakes: no garbage of the
    -- fakes' own in a heap test).
    function w:HasFocusedDescendants()
        local cs = rawget(self, 'children')
        for i = 1, cs and #cs or 0 do
            local c = F.real(cs[i])
            if type(c) == 'table' and (rawget(c, 'focus') == true
                or (rawget(c, 'HasFocusedDescendants') and c.HasFocusedDescendants(c))) then return true end
        end
        return false
    end
    function w:IsHovered() return self.hover == true end
    function w:IsA(c) return c == F.IMAGE and name:find('^Image') ~= nil end
    return w
end
-- A widget class whose Create or StaticConstructObject makes F.panel(name) (then more(w) when given).
function F.class(name, more)
    return F.obj(name, {make = function()
        local w = F.panel(name)
        if more then more(w) end
        return w
    end})
end
-- WidgetBlueprintLibrary's default object: Create(pc, class, owner) -> class.make().
F.made = {}
found_paths['/Script/UMG.Default__WidgetBlueprintLibrary'] = F.obj('WidgetBlueprintLibrary', {
    Create = function(_, pc, cls) call('Create'); local w = cls.make(); F.made[#F.made + 1] = w; return w end})
found_paths['/Script/UMG.HorizontalBox'] = F.class('HorizontalBox')
-- A WB_Equip_LookButton_C tree: an Overlay holding a background Image (Image_BG, resource bg) and an icon Image
-- (Image_Icon, resource icon); b.img is the icon. The names are the fakes' own.
function F.button_tree(b, icon, bg)
    local root = F.panel('Overlay')
    b.bg, b.img = F.panel('Image_BG'), F.panel('Image_Icon')
    b.bg.Brush, b.img.Brush = {ResourceObject = bg or F.BG}, {ResourceObject = icon}
    for _, i in ipairs({b.bg, b.img}) do
        function i:SetBrushFromTexture(t) call('SetBrushFromTexture ' .. name_of(self)); self.tex = t end
    end
    root:AddChild(b.bg)
    root:AddChild(b.img)
    -- Its inner UMG Button (b.btn, IsA /Script/UMG.Button), put in with no call logged.
    b.btn = F.panel('Button_Inner')
    function b.btn:IsA(c) return c == F.UMG_BUTTON end
    root.children[#root.children + 1] = b.btn
    b.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
end
F.BG, F.TRIANGLE = F.obj('Texture2D_BG'), F.obj('Texture2D_Triangle')
F.UMG_BUTTON = F.obj('Button')
found_paths['/Script/UMG.Button'] = F.UMG_BUTTON
-- SB's WB_Equip_LookButton_C: SB's default triangle on its icon Image (b.img).
F.BUTTON_CLASS = F.class('WB_Equip_LookButton_C', function(b) F.button_tree(b, F.TRIANGLE) end)
-- SB's WB_Equip_InvenList_C: a panel with its own ListView_Inven (SetUserFocus logged; it gives the list the focus,
-- lv.focus, read by HasKeyboardFocus).
F.LIST_CLASS = F.class('WB_Equip_InvenList_C', function(w)
    w.ListView_Inven = F.view({})
    function w.ListView_Inven:SetUserFocus() call('SetUserFocus ListView_Inven'); self.focus = true end
    function w.ListView_Inven:HasKeyboardFocus() return self.focus == true end
    function w.ListView_Inven:HasFocusedDescendants() return false end
end)

-- Perf round 5 (run19: equip/frame 16 KB of garbage a pass while a plain-table fake made none): o seen as UE4SS
-- gives it. Each property read that is an object answers a new proxy (UE4SS pushes a new userdata), each engine method
-- read a new function, GetFullName a new string longer than 40 bytes (Lua does not intern it). UE4SS's own methods
-- (type, IsValid, GetAddress, GetFName, GetClass, IsA, GetOuter) are kept functions, as UE4SS's metatable holds them.
-- Arguments and self reach the plain fake unwrapped. F.real(p) is the plain fake behind proxy p.
local REAL, OWN = {}, {type = true, IsValid = true, GetAddress = true, GetFName = true, GetClass = true, IsA = true,
    GetOuter = true}
local ENGINE, kept_fns = {}, setmetatable({}, {__mode = 'k'})
function F.real(x) return type(x) == 'table' and rawget(x, REAL) or x end
local real = F.real
local function wrap(v)
    if type(v) == 'table' and rawget(v, REAL) == nil and rawget(v, 'IsValid') ~= nil then
        return setmetatable({[REAL] = v}, ENGINE)
    end
    return v
end
F.engine = wrap
ENGINE.__index = function(p, k)
    local o = rawget(p, REAL)
    local v = o[k]
    if type(v) ~= 'function' then return wrap(v) end
    if k == 'GetFullName' then
        return function() return 'Engine ' .. o:GetFullName() .. ' /Engine/Transient.GameEngine_2147482610' end
    end
    local by = OWN[k] and kept_fns[o]
    if by and by[k] then return by[k] end
    local fn = function(_, a, b, c, d) local x, y, z = v(o, real(a), real(b), real(c), real(d)) return wrap(x), wrap(y), z end
    if OWN[k] then
        by = by or {}
        kept_fns[o], by[k] = by, fn
    end
    return fn
end
ENGINE.__newindex = function(p, k, v) rawget(p, REAL)[k] = real(v) end
ENGINE.__eq = function(a, b) return real(a) == real(b) end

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
