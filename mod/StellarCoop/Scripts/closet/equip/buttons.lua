-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: our Exterior buttons Presets (always), then Head, Torso, Arms, Hips, Legs
-- and Body (each only with pieces) under SB's Exterior section, in SB's style. Each tick on the live pause menu it adds
-- a copy of SB's own WB_Equip_LookButton_C per id between SB's last Exterior row (Earring, Hair) and its Comrades title
-- in WB_Equip_MainTab's VerticalBox_0: the Comrades title and rows are taken out and added again after ours
-- (UPanelWidget has no insert Lua can call), each with its slot's padding, alignments and size; our rows and buttons
-- take the slot values of SB's LookButton3 row and button. SB's own buttons keep their rows.
-- Compact tiles (Schizo: the Comrades row with Adam was cut off at the bottom): four of ours to a row at half SB's tile
-- width. Each copy sits directly in our row (no box of ours around it) and its own SizeBox_0 takes w = (W - p) / 2 by
-- h = w * H / W, where W and H are the overrides of SB's LookButton3's SizeBox_0 and p its slot's Left + Right padding:
-- a row of four is as wide as SB's row of two, so SB's column keeps its width. SB's SizeBox_0 without both overrides:
-- no size is guessed, our copies stay SB's size two to a row as before, logged once.
-- No SizeBox > ScaleBox of ours around a copy (7e5e472c): in the game checks of b2183eca and c5d4a015 the arrows could
-- not move from Earring or Hair into a wrapped tile and the mouse hover read nothing on it. The copies placed directly
-- in our rows (fix 4 and fix 5 checks) took both. The size goes on the copy's own SizeBox_0 after the copy is in the
-- row (its Construct has run then), so Slate's navigation and hover meet the same tree as on SB's own tiles.
-- Moves (game check of fc15cdc1: Down on Earring stayed on Earring; SB's grid moves are Slate navigation, SB's own
-- slot table and nav map know only its 13 tiles [V Ghidra 26123051, grid-nav notes]): explicit rules on our tiles,
-- on Earring and Hair (Down into our first row) and on SB's first Comrades row (Up into our last row), by
-- Buttons.links. One rule set serves the D-pad, the left stick and the arrows. stop gives SB's rules back.
-- The rows and buttons go again when the menu is rebuilt or the ids change. A freed row or button is never read
-- (U.valid then the full name). closet/equip/page.lua opens an id's page from the focused or hovered button.
-- SB keeps WB_Equip_MainTab across the pause menu's tabs: forget keeps the rows and their buttons; the next tick checks
-- them again (live, same master) and makes them only when they went.
--
-- Facts:
--   WB_Equip_LookButton_C: the class of SB's WB_Equip_LookButton1, made by WidgetBlueprintLibrary's Create(pc, class,
--     pc) in a HorizontalBox added to WB_Equip_Set > WB_Equip_MainTab > Overlay_MainTab > VerticalBox_0 (inside
--     WB_Equip_MainTab's own WidgetTree: found by property, else a walk of that tree, as the probe
--     found it): it draws in SB's style, the pad
--     and the arrows reach it from SB's buttons both ways, SetUserFocus answers nil, IsHovered reads the mouse, SB's
--     Confirm on it opens SB's Nano Suit list (held by the native hold).
--   VerticalBox_0's children: HB_Exospine_Title, HorizontalBox_0, HB_Gear_Title, HorizontalBox_1, HorizontalBox_2,
--     HB_Look_Title, HorizontalBox_3 (LookButton1, 2), HorizontalBox_4 (LookButton3, 7), HB_Patrner_Title (Comrades),
--     HorizontalBox_6 (LookButton4, 5), HorizontalBox_7 (LookButton6).
--   Its glyph: SB sets each button's icon on one Image of the button's tree. Its name is read in game, not guessed:
--     the Image name that LookButton1 and LookButton3 both have with another brush resource (the worn suit's icon and
--     the earring's). Our button's Image of that name takes our texture (SetBrushFromTexture). No such single name:
--     no glyph, the Image names and resources logged once.
--   USizeBox SetWidthOverride, SetHeightOverride, its bOverride_WidthOverride, bOverride_HeightOverride, WidthOverride,
--     HeightOverride [V Ghidra 26123051: names at 0x1461f3250, 0x1461f32e0, 0x1461f35c0, 0x1461f35a0, 0x1461f3648,
--     0x1461f3638]. SB's SizeBox_0 inside each WB_Equip_LookButton_C (measured in game:
--     .../WB_Equip_LookButton1/SizeBox_0/Overlay_37). Its overrides read 140x140, padding 0 [V game logs 2026-11-30].
--   Why the wrap lost navigation and hover is not proven.
--
-- o: {master=fn -> the pause menu|nil, shown=fn -> ids ('presets' and region ids), glyph=fn(id) -> IconAssetPath (closet/equip/icons.lua's
--     path), controller=fn -> the player controller (default: core/unreal.lua's, else FindFirstOf('PlayerController'),
--     else the pause menu's GetOwningPlayer), clock=fn (default os.clock), log}
-- Buttons.new(o) -> {tick(), focused() -> region|nil, focus_seen(prev) -> region|nil, hovered() -> region|nil, under(x, y) -> region|nil, line,
--     sb_hovered() -> bool, sb_tile(hover) -> SB's tile name|nil, info() -> string,
--     focus(region), forget(), stop()}
local U=require('core.unreal')
local Widget=require('closet.equip.widget')
local Rows=require('closet.equip.rows')
local Buttons={}
Buttons.UNLOCK=1 -- s between two unlocks of SB's tiles while ours stay (SB may lock one again).
-- Measured in game (buttons 199 ms in the first show's pass): a build runs one step a tick (the finds, our rows,
-- the icon name, SB's tiles unlocked, then the tiles, the moves, the Comrades moves). false: every step
-- in one tick (tests that check the result, not the spread). The page ticks a running build each frame (building()).
Buttons.SPREAD=true
-- s between two full-name checks of one of our kept widgets inside closet passes.
-- (buttons 0.3 KB, f_focus 3.4 KB a pass idle, a full name a string): 1 s, was 0.25.
Buttons.NAMED=1
local EMPTY={} -- Never written: an empty list to walk with no table made.
Buttons.FIRST=2 -- Steps of a spread build's first tick: the finds and our rows.

Buttons.REGIONS={'head','torso','arms','hips','legs','body'}
Buttons.PRESETS='presets' -- The Presets button: always shown, first (a fixed place under Earring).
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
local HBOX='/Script/UMG.HorizontalBox'
-- GetLocalSize(Geometry), LocalToViewport(WorldContext, Geometry, Local, out Pixel, out Viewport): UMG engine API.
local SLATE='/Script/UMG.Default__SlateBlueprintLibrary'
-- GetViewportWidgetGeometry(WorldContext): the geometry whose local units GetMousePositionOnViewport gives [V Ghidra
-- 26123051: native pairs 0x14620d6f0 (exec 0x143d86540) and 0x14620d6a0 (exec 0x143d861a0); both call
-- 0x143d2a380 for the viewport widget's geometry, at 0x143d8660d and 0x143d862b5, the mouse through its inverse].
local LAYOUT='/Script/UMG.Default__WidgetLayoutLibrary'
local BUTTON='/Script/UMG.Button' -- The inner button of a WB_Equip_LookButton_C: Slate's hover lives on it.
local TITLE='HB_Patrner_Title' -- SB's Comrades title in VerticalBox_0, in SB's spelling.
-- SB's seven tiles under WB_Equip_MainTab: LookButton1 and 2, 3 and 7 the Exterior rows, 4 and 5, 6 the Comrades rows.
local LOOK={
    'WB_Equip_LookButton1','WB_Equip_LookButton2','WB_Equip_LookButton3','WB_Equip_LookButton4',
    'WB_Equip_LookButton5','WB_Equip_LookButton6','WB_Equip_LookButton7',
}
-- Measured in game (a build's first tick 13-17 ms): the names a build looks up under the main tab. The first one
-- that is no property of the tab is read with all of them in one walk of the tab's own tree (VerticalBox_0, its rows,
-- SB's tiles; the tiles' own trees not entered). find's walk for a name enters every SB tile's tree on its way: the
-- unlock made seven of them a build, our rows and SB's moves walked for the Comrades title again.
local WANT={VerticalBox_0=true,[TITLE]=true}
for _,name in ipairs(LOOK) do WANT[name]=true end
local COLLECTED=' collected' -- The key in found once the walk ran (no widget name starts with a space).
local PER_ROW=2 -- Buttons in one of SB's Exterior rows (measured in game: HorizontalBox_3, HorizontalBox_4).
local SMALL_ROW=4 -- Our half-width tiles in one row: as wide as SB's row of two.
-- Our tiles' cells on screen in the kit pointer's units (GetMousePositionOnViewport, the units of EquipPage.AT), for a
-- click hit test with no geometry read (P11: GetCachedGeometry reads 0 while paused). x, y: the top left of our first
-- row's first cell; w: one row's width (SB's two cells of 148, [P4 log mouse]: SB's tiles at x 166, 314 and y 1170,
-- 1318); a cell is w / tiles to a row, square, without gaps. y from a screenshot of our compact tiles, fitted on those
-- P4 points: our first row's centre about 174 below Hair's.
-- shortcut: placed from the P4 mouse points and one screenshot, tune them at the game check from the 'grid click by
-- place' line.
-- Fractions of the viewport in the pointer's units (its viewport widget's local size), so another resolution or DPI
-- scale keeps the cell: x of its width, y and w of its height. Buttons.VIEW is this PC's (game check of 4d8249fe: the
-- Nano Suit tile at screen fraction 0.0412, 0.542 read 160,1170 and Presets at 0.033, 0.686 read 128,1482), the
-- base of the numbers and the size taken when the viewport reads nothing.
-- shortcut: y and w follow the height as UMG's DPI scale does; check a 21:9 screen at its first game check.
Buttons.VIEW={w=3881,h=2160}
Buttons.AT={x=92/3881,y=1455/2160,w=296/2160}
-- EHorizontalAlignment::HAlign_Left [V Ghidra 26123051: enumerator table 0x145fe1450: HAlign_Fill (name 0x145fd8bf8)
-- 0, HAlign_Left (name 0x145fd8be8) 1]. Our rows sit left in the column as SB's rows do: a row of two small tiles
-- drew centred (game check of b2183eca).
local HALIGN_LEFT=1
-- EUINavigation [V Ghidra 26123051: enumerator table 0x145fe1900: Left 0, Right 1, Up 2, Down 3].
Buttons.DIR={Left=0,Right=1,Up=2,Down=3}
-- EUINavigationRule [V Ghidra 26123051: enumerator table 0x145fe1b90: Escape 0, Explicit 1, Wrap 2, Stop 3, Custom 4,
-- CustomBoundary 5].
local ESCAPE,EXPLICIT=0,1
-- UWidget.SetNavigationRuleExplicit(Direction, Widget) [V Ghidra 26123051: name 0x1461fffb0, exec FUN_143d735f0: sets
-- the rule Explicit with that widget and an empty custom delegate (FUN_143d04450 into the UWidgetNavigation at
-- widget+0xc8), then rebuilds the Slate widget's navigation at once (FUN_143d06080, only while widget+0xc8 is set)].
-- UWidget.SetNavigationRuleBase(Direction, Rule) [V Ghidra 26123051: name 0x146200008, exec FUN_143d737b0: refuses
-- Explicit 1, Custom 4 and CustomBoundary 5]. So a rule given back is Escape, Wrap or Stop. Any other one comes back
-- as Escape (logged once).

local function full(x) return U.text(x:GetFullName()) end
local child=Widget.child -- A named widget: the BP variable.
local function children_count(w) return tonumber(w:GetChildrenCount()) end
local WALK_CAP=2000 -- Widgets read at most by one walk.
-- Measured in game (5 Dec 2026, each pause: 'build of 6 tiles in 48 steps, 620.0 ms', steps of 35 to 48 ms, the
-- slowest a tile's glyph): each walk of a tile's tree (its Images, its inner Buttons, its SizeBox_0) costs tens of ms,
-- about 30 walks a build. A tile of a class walked once is read by place: a walk keeps, by the class's address, the
-- place of each widget it found (child indices from the widget, -1 into a user widget's own tree) with its name. A
-- later widget of that class is read at those places, each name checked; a place that reads another name walks again.
-- shortcut: a widget SB adds at run time to one tile only is not found by place; walk each time if a game check
-- shows one.
Buttons.shapes={} -- By class address, then by what was looked for: {{path, name}, ...}.
Buttons.walks=0 -- Tree walks of this Lua load (the build's line says its own).
local function name_of(v)
    local ok,n=pcall(function() return U.text(v:GetFName()) end)
    return ok and n or nil
end
-- see(v, path) on each widget under w (not w): w's own tree, then w's children; panels into their children, user
-- widgets into their own tree when nested. path is the walk's own list (copy it to keep it); a true from see ends it.
local function walk(w,nested,see)
    Buttons.walks=Buttons.walks+1
    local path,seen,stop={},0,false
    local function go(v,top)
        v=U.valid(v)
        if stop or not v or seen>=WALK_CAP then return end
        seen=seen+1
        if not top and see(v,path) then stop=true; return end
        local sub=nil
        if top or nested then pcall(function() sub=U.valid(v.WidgetTree) end) end
        if sub then path[#path+1]=-1; go(sub.RootWidget); path[#path]=nil end
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do
            if stop then return end
            path[#path+1]=i; go(v:GetChildAt(i)); path[#path]=nil
        end
    end
    go(w,true)
end
-- The widget at path under w; root: w's own tree's root widget, read once by the caller for all its paths.
local function at_path(w,path,root)
    local v=w
    for k,i in ipairs(path) do
        local ok,x=true,root
        if not (k==1 and i<0) then
            ok,x=pcall(function()
                if i<0 then return U.valid(v.WidgetTree).RootWidget end
                return v:GetChildAt(i)
            end)
        end
        v=ok and U.valid(x) or nil
        if not v then return nil end
    end
    return v
end
local function class_of(w)
    local ok,at=pcall(function() return U.address(w:GetClass()) end)
    return ok and at or nil
end
-- The widgets kept for w's class under key, read at their places; nil (and the class) when none are kept or a place
-- reads another name.
local function placed(w,key)
    local c=w and class_of(w)
    local list=c and Buttons.shapes[c] and Buttons.shapes[c][key]
    if not list then return nil,c end
    local out={}
    local ok,root=pcall(function() return U.valid(U.valid(w.WidgetTree).RootWidget) end)
    root=ok and root or nil
    for i,e in ipairs(list) do
        local v=at_path(w,e.path,root)
        if not (v and name_of(v)==e.name) then return nil,c end
        out[i]=v
    end
    return out,c
end
local function keep(c,key,list)
    local s=Buttons.shapes
    if c and #list>0 then s[c]=s[c] or {}; s[c][key]=list end
end
local function place(v,path) return {path=table.move(path,1,#path,1,{}),name=name_of(v)} end
-- child(w, name), else a walk of w's WidgetTree (user widgets into their own tree, panels into their children) for a
-- widget of that name (by place for a class walked before).
local function find(w,name)
    local x=child(w,name)
    if x or not w then return x end
    local got,c=placed(w,'='..name)
    if got then return got[1] end
    local s=Buttons.shapes
    if c and s[c] and s[c]['-'..name] then return nil end -- None in this class's tree at its last walk.
    local hit=nil
    walk(w,true,function(v,path)
        if name_of(v)==name then hit=v; keep(c,'='..name,{place(v,path)}); return true end
    end)
    if c and not hit then s[c]=s[c] or {}; s[c]['-'..name]=true end
    return hit
end
-- The Image widgets of w's own tree by name (closet/equip/widget.lua's Widget.images, by place for a class walked
-- before).
local function images(w)
    local got,c=placed(w,'images')
    local out={}
    if got then
        for _,v in ipairs(got) do out[name_of(v)]=v end
        return out
    end
    if not w then return out end
    local cls,at=U.find('/Script/UMG.Image'),{}
    walk(w,false,function(v,path)
        if v:IsA(cls) then
            local n=name_of(v)
            out[n]=v
            at[n]=place(v,path)
        end
    end)
    local list={}
    for _,e in pairs(at) do list[#list+1]=e end
    keep(c,'images',list)
    return out
end
-- The UMG Buttons of w's tree and of the user widgets inside it (the game check of fc15cdc1: the mouse lit our tile
-- while hovered() read none on the copy and its own Buttons), read once at its creation (by place for a class walked
-- before).
local function inner_buttons(w)
    local got,c=placed(w,'buttons')
    if got then return got end
    local out,list={},{}
    local cls=U.find(BUTTON)
    pcall(walk,w,true,function(v,path)
        if cls and v:IsA(cls) then out[#out+1]=v; list[#list+1]=place(v,path) end
    end)
    keep(c,'buttons',list)
    return out
end
-- An Image's brush resource by full name ('none' when it reads none).
local function resource(img)
    local ok,r=pcall(function() return U.text(U.valid(img.Brush.ResourceObject):GetFullName()) end)
    return ok and r or 'none'
end
-- A widget's panel slot as plain values {pad, h, v, size}, or nil.
local function slot_of(w)
    local ok,v=pcall(function()
        local sl=U.valid(w.Slot)
        local p,z=U.value_of(sl.Padding),U.value_of(sl.Size)
        return {pad={Left=p.Left,Top=p.Top,Right=p.Right,Bottom=p.Bottom},h=sl.HorizontalAlignment,
            v=sl.VerticalAlignment,size=z and {Value=z.Value,SizeRule=z.SizeRule} or nil}
    end)
    return ok and v or nil
end
-- slot_of's values on a panel slot (each setter on its own: a slot class without one keeps its default).
local function put_slot(sl,v)
    sl=U.valid(sl)
    if not (sl and v) then return end
    pcall(function() sl:SetPadding(v.pad) end)
    pcall(function() sl:SetHorizontalAlignment(v.h) end)
    pcall(function() sl:SetVerticalAlignment(v.v) end)
    if v.size then pcall(function() sl:SetSize(v.size) end) end
end
-- The player controller: core/unreal.lua's, else FindFirstOf, else the pause menu's owning player.
local function default_controller(m)
    local ok,pc=pcall(U.controller)
    pc=ok and U.valid(pc) or nil
    if not pc and FindFirstOf then pc=U.valid(FindFirstOf('PlayerController')) end
    if not pc and m then
        local got,p=pcall(function() return m:GetOwningPlayer() end)
        pc=got and U.valid(p) or nil
    end
    return pc
end
local MISS_EVERY=1 -- s between two looks for a missing piece (each may walk).
-- Our tile's size {w, h, W, H, p} from SB's LookButton3's SizeBox_0 (box: its overrides W and H) and slot (its
-- padding p); nil and why when an override is off or reads no positive number.
function Buttons.tile(box,slot)
    local ok,v=pcall(function()
        if not (box.bOverride_WidthOverride and box.bOverride_HeightOverride) then return nil end
        return {W=tonumber(box.WidthOverride),H=tonumber(box.HeightOverride)}
    end)
    if not (ok and v and v.W and v.H and v.W>0 and v.H>0) then
        return nil,"SB's SizeBox_0 in WB_Equip_LookButton3 has no width and height override"
    end
    local pad=slot and slot.pad or {}
    local p=(tonumber(pad.Left) or 0)+(tonumber(pad.Right) or 0)
    local w=(v.W-p)/2
    if w<=0 then return nil,'padding '..p..' leaves no width in '..v.W end
    return {w=w,h=w*v.H/v.W,W=v.W,H=v.H,p=p}
end

-- The slots a region's page lists (slots: closet/slots.lua). Head has no hair (SB's Hair Salon holds hairs and
-- ponytails) and no earring (SB's Earring list holds it).
function Buttons.slots(id,slots)
    local out={}
    local skip={}
    if id=='head' then
        for _,k in ipairs({'hair','earring'}) do for _,s in ipairs(Rows.SLOTS[k] or {}) do skip[s]=true end end
    end
    for _,s in ipairs(slots.in_menu(id)) do if not skip[s] then out[#out+1]=s end end
    return out
end
-- The ids with a button: Presets first (always: the home of presets), then the regions in REGIONS order whose slots
-- have a tile past 'none' (model: closet/ui/model.lua's tiles); Body always while shape.rows() is not empty.
function Buttons.shown(model,slots,shape)
    local out={Buttons.PRESETS}
    for _,id in ipairs(Buttons.REGIONS) do
        local has=id=='body' and #(shape.rows() or {})>0
        for _,s in ipairs(Buttons.slots(id,slots)) do has=has or #model.tiles(s)>1 end
        if has then out[#out+1]=id end
    end
    return out
end

-- The explicit moves between SB's Exterior row (top: Earring, Hair), our n tiles per to a row and SB's first Comrades
-- row (low: LookButton4, 5): {from={kind, i}, dir, to={kind, i}} with kind 'top', 'ours' or 'low' and i from 1.
-- A column of SB's row of PER_ROW spans per/PER_ROW of ours: Down from SB's column c lands on our first tile under it,
-- Up from our tile on the SB tile over it. Our rows step Up, Down, Left and Right one tile (the column clamped on a
-- short row). Our last row goes Down to SB's Comrades tile under it, which comes back Up to it. A row's ends have no
-- Left or Right of ours. The same rules serve the pad's D-pad and left stick and the keyboard's arrows: all three are
-- Slate navigation (SB's Equipment logic FUN_141db2c60 reads none of them [V Ghidra 26123051, grid-nav notes]).
function Buttons.links(n,per,ntop,nlow)
    local out={}
    if n<1 then return out end
    local function add(a,i,dir,b,j) out[#out+1]={from={a,i},dir=dir,to={b,j}} end
    local rows=math.ceil(n/per)
    local function len(r) return math.min(per,n-(r-1)*per) end
    local function at(r,c) return (r-1)*per+math.min(c,len(r)) end
    local function sb(c,count) return math.min(math.floor((c-1)*PER_ROW/per)+1,count) end
    local function ours(c) return math.floor((c-1)*per/PER_ROW)+1 end
    for c=1,ntop do add('top',c,'Down','ours',at(1,ours(c))) end
    for c=1,nlow do add('low',c,'Up','ours',at(rows,ours(c))) end
    for i=1,n do
        local r,c=math.ceil(i/per),(i-1)%per+1
        if r>1 then add('ours',i,'Up','ours',at(r-1,c)) elseif ntop>0 then add('ours',i,'Up','top',sb(c,ntop)) end
        if r<rows then add('ours',i,'Down','ours',at(r+1,c)) elseif nlow>0 then add('ours',i,'Down','low',sb(c,nlow)) end
        if c>1 then add('ours',i,'Left','ours',i-1) end
        if c<len(r) then add('ours',i,'Right','ours',i+1) end
    end
    return out
end

function Buttons.new(o)
    local log=o.log or function() end
    local clock=o.clock or os.clock
    local m_named={} -- The master's address, full name and its time (self.tick).
    -- Measured in game (buttons 0.3 KB a pass idle): WB_Equip_MainTab kept by the master's address (at) for a
    -- Buttons.NAMED s (t).
    local m_tab={}
    local menu=nil -- The pause menu at the last tick (the controller's last fallback).
    local function controller() if o.controller then return o.controller() end return default_controller(menu) end
    local miss_at=-math.huge -- No look for a missing piece before this clock.
    local mname=nil -- The pause menu's full name at the last tick.
    local cause='other regions' -- Why the next build runs, for its line.
    local rows={} -- {w, full}: our HorizontalBoxes.
    local kept={} -- {id, w, full}: our buttons in order.
    -- SB's tile with the keys' focus at the last look ({w, name, inside}, false: none, nil: not looked) and SB's tile
    -- under the mouse at the last hover read (focus_seen, focused, sb_tile). A new menu and stop() drop both.
    local sbf,sb_hov=nil,nil
    local per_row=PER_ROW -- Our tiles to a row at the last build.
    local icon=false -- The icon Image's name read from SB's buttons (false: not read in this menu yet, nil: none).
    local sb_rules={} -- {w, full, dir, rule (nil: not read)} by full name and direction: SB's rules before ours.
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    -- Measured in game (buttons 19-21 ms a pass in): the widgets found by name under the main tab and SB's tiles'
    -- inner Buttons, kept for the pause menu (each find walks up to WALK_CAP widgets); the unlock runs at most once
    -- a Buttons.UNLOCK s while our tiles stay, the Comrades moves only when VerticalBox_0's child count changed.
    local found,unlock_at,nav_n={},-math.huge,nil
    -- One walk of w's own tree (w's WidgetTree when it has one, then panels' children; no other user widget's tree)
    -- keeps the first widget of each WANT name in found. One line a Lua load says what a walk of the tab found.
    local function collect(w)
        found[COLLECTED]=true
        local seen,hits,tab=0,{},false
        local function go(v,top)
            v=U.valid(v)
            if not v or seen>=WALK_CAP then return end
            seen=seen+1
            local ok,n=pcall(function() return U.text(v:GetFName()) end)
            if ok and not top and WANT[n] and found[n]==nil then found[n]=v; hits[#hits+1]=n end
            if top then
                local tree=U.valid(v.WidgetTree)
                tab=tree~=nil
                if tree then go(tree.RootWidget) end
            end
            local count=0
            pcall(function() count=tonumber(v:GetChildrenCount()) or 0 end)
            for i=0,count-1 do go(v:GetChildAt(i)) end
        end
        go(w,true)
        if tab and not told.collect then
            told.collect=true
            log(('equip buttons: one walk of %s (%d widgets) found %s'):format(
                tostring(U.text(w:GetFName())),seen,#hits>0 and table.concat(hits,', ') or 'none'))
        end
    end
    local function find_kept(w,name)
        local x=found[name]
        if x and U.valid(x) then return x end
        x=child(w,name)
        if not x and w and WANT[name] and not found[COLLECTED] then
            collect(w)
            x=U.valid(found[name])
        end
        x=x or (w and find(w,name))
        found[name]=x
        return x
    end
    -- A kept widget still ours: valid under its full name. Read once a closet pass (o.pass: its number,
    -- nil outside one); focused() and hovered() ask each button each frame.
    -- Measured in game (about 8 full names a frame idle on the grid): inside a pass the address and IsValid say it,
    -- the full name is compared at most once a Buttons.NAMED s (another object at a freed one's address shows then).
    local pass=o.pass or function() return nil end
    local function live(k)
        if k==nil then return false end
        local p=pass()
        if p~=nil and k.live_at==p then return k.live end
        local w=U.valid(k.w)
        if w==nil then k.live=false
        else
            local now=clock()
            local ok,at=pcall(U.address,w)
            if not ok then at=nil end
            if not (k.live and at~=nil and at==k.at and now<k.named_at+Buttons.NAMED) then
                k.live,k.at,k.named_at=full(w)==k.full,at,now
            end
        end
        k.live_at=p
        return k.live
    end
    -- The icon Image's name: the one LookButton1 and LookButton3 hold with different brush resources.
    local function icon_name(main)
        if icon~=false then return icon end
        local a,b=images(find_kept(main,'WB_Equip_LookButton1')),images(find_kept(main,'WB_Equip_LookButton3'))
        local hits,seen={},{}
        for name,img in pairs(a) do
            seen[#seen+1]=name..'='..resource(img)
            if b[name] and resource(img)~=resource(b[name]) then hits[#hits+1]=name end
        end
        icon=#hits==1 and hits[1] or nil
        if not icon then
            table.sort(seen)
            once("equip buttons: no icon Image told apart in SB's buttons: "
                ..(#seen>0 and table.concat(seen,', ') or 'no Image'))
        end
        return icon
    end
    -- path, tex: o.glyph's answer (closet/equip/icons.lua gives the texture too; else it is found by path).
    local function glyph(btn,path,tex,name)
        if not (path and name) then return end
        local ok,e=pcall(function()
            tex=U.valid(tex) or assert(U.valid(StaticFindObject(path:match("^%w+'(.*)'$") or path)),'no texture '..path)
            local img=assert(images(btn)[name],'no Image '..name..' in the button')
            img:SetBrushFromTexture(tex,false)
        end)
        if not ok then once('equip buttons: no glyph: '..tostring(e)) end
    end
    local function remove_all()
        for _,k in ipairs(kept) do if live(k) then k.w:RemoveFromParent() end end
        for _,r in ipairs(rows) do if live(r) then r.w:RemoveFromParent() end end
        kept,rows={},{}
    end
    -- Measured in game (SB's Comrades tiles showed dim slot icons): the textures of the Images of SB's tiles in the
    -- rows add_rows takes out and puts back, read before it ({img, tile, name, tex, was}); kept_images puts a changed
    -- one's texture back and adds the change to back for the build's line. The engine may build a widget again when
    -- it is added back; whether that resets a tile's icon is not read yet: the line tells at the next game check.
    local function tile_images(tail)
        local out={}
        for _,t in ipairs(tail) do
            local n=0
            pcall(function() n=tonumber(t.w:GetChildrenCount()) or 0 end)
            for i=0,n-1 do
                local tile=U.valid(t.w:GetChildAt(i))
                for name,img in pairs(tile and images(tile) or EMPTY) do
                    local ok,tex=pcall(function() return U.valid(img.Brush.ResourceObject) end)
                    if ok and tex then
                        out[#out+1]={img=img,tile=U.text(tile:GetFName()),name=name,tex=tex,was=resource(img)}
                    end
                end
            end
        end
        return out
    end
    local function kept_images(list,back)
        for _,e in ipairs(list or EMPTY) do
            local now=U.valid(e.img) and resource(e.img)
            if now and now~=e.was then
                pcall(function() e.img:SetBrushFromTexture(e.tex,false) end)
                back[#back+1]=('%s %s %s -> %s'):format(e.tile,e.name,now,e.was)
            end
        end
    end
    -- New rows for n buttons, per to a row, between SB's Exterior rows and its Comrades title (without the title: after SB's rows);
    -- their boxes in order, and tile_images of the rows taken out.
    local function add_rows(main,vb,lb3,n,per)
        local tail,snap={},{}
        local title=find_kept(vb,TITLE)
        local at=title and tonumber(vb:GetChildIndex(title)) or -1
        if at>=0 then
            for i=at,(tonumber(vb:GetChildrenCount()) or 0)-1 do
                local c=U.valid(vb:GetChildAt(i))
                if c then tail[#tail+1]={w=c,slot=slot_of(c)} end
            end
            snap=tile_images(tail)
            for _,t in ipairs(tail) do vb:RemoveChild(t.w) end
        else once("equip buttons: no "..TITLE..": our rows after SB's") end
        local ref=slot_of(U.valid(lb3:GetParent()))
        local out={}
        for _=1,math.ceil(n/per) do
            local hb=U.valid(StaticConstructObject(U.find(HBOX),U.valid(main.WidgetTree) or main))
            if not hb then once('equip buttons: no HorizontalBox made'); break end
            local sl=vb:AddChild(hb)
            put_slot(sl,ref)
            pcall(function() U.valid(sl):SetHorizontalAlignment(HALIGN_LEFT) end)
            rows[#rows+1]={w=hb,full=full(hb)}
            out[#out+1]=hb
        end
        for _,t in ipairs(tail) do put_slot(vb:AddChild(t.w),t.slot) end
        return out,snap
    end

    -- The widgets of one of SB's tile rows in order ({} when it is not found).
    local function sb_row(row)
        local out={}
        row=U.valid(row)
        local count=0
        pcall(function() count=tonumber(row:GetChildrenCount()) or 0 end)
        for i=0,count-1 do out[#out+1]=U.valid(row:GetChildAt(i)) end
        return out
    end
    -- A tile's widget and its inner Buttons: the rule goes on each (Slate asks the focused leaf first, then its
    -- parents). The move lands on the tile's first inner Button (the focusable one), else on the tile.
    -- A tile's inner Buttons: ours from kept (read at its creation), SB's by name once a build (unlock reads them).
    local function inner_of(w)
        for _,k in ipairs(kept) do if k.w==w then return k.inner end end
        local key='inner '..U.text(w:GetFName())
        local x=found[key]
        if not x then x=inner_buttons(w); found[key]=x end
        return x
    end
    local function holders(w) local out={w} for _,b in ipairs(inner_of(w)) do out[#out+1]=b end return out end
    -- SB's rule in direction dir on h before ours: kept once per widget and direction. One that is not Escape (or
    -- not read) goes into said for the log.
    local function keep_sb(h,dir,said)
        local name=full(h) -- One full name for the key and the record.
        local key=name..' '..dir
        if sb_rules[key] then return end
        local ok,rule=pcall(function()
            local nav=U.valid(h.Navigation)
            if not nav then return ESCAPE end -- No UWidgetNavigation: Slate's own (Escape) rules.
            return tonumber(nav[dir].Rule)
        end)
        sb_rules[key]={w=h,full=name,dir=dir,rule=ok and rule or nil}
        if not (ok and rule==ESCAPE) then
            said[#said+1]=('%s %s %s'):format(U.text(h:GetFName()),dir,ok and tostring(rule) or 'not read')
        end
    end
    -- The explicit moves of Buttons.links on our tiles, SB's Earring and Hair row (the row of LookButton3) and SB's
    -- first row after the Comrades title.
    -- Measured in game (the first build's moves step took 21 ms): part 'top' and 'low' set the moves from SB's
    -- tiles above and below ours (their own rules read and kept first: a step each), part 'ours' the
    -- moves from our tiles, each its own build step; nil all.
    -- Measured in game (our moves 41 ms in one step): only, the moves from our tile only alone; rows, SB's rows
    -- around ours ({top, low}) read once a build and kept for its steps.
    local function around(vb,lb3)
        local title=find_kept(vb,TITLE)
        local at=title and tonumber(vb:GetChildIndex(title)) or -1
        return {top=sb_row(lb3:GetParent()),low=at>=0 and sb_row(vb:GetChildAt(at+1)) or {}}
    end
    -- acc: a list SB's rules before ours go into (the build says them in one line at its end), else
    -- they are said here.
    local function navigate(vb,lb3,per,part,only,rows,acc)
        rows=rows or around(vb,lb3)
        local top,low=rows.top,rows.low
        local ours={}
        for i,k in ipairs(kept) do ours[i]=k.w end
        local list={top=top,low=low,ours=ours}
        local bad,said=0,acc or {}
        for _,l in ipairs(Buttons.links(#ours,per,#top,#low)) do
            local a,b=list[l.from[1]][l.from[2]],list[l.to[1]][l.to[2]]
            if a and b and (part==nil or part==l.from[1]) and (not only or l.from[2]==only) then
                local into=inner_of(b)[1] or b
                for _,h in ipairs(holders(a)) do
                    if l.from[1]~='ours' then keep_sb(h,l.dir,said) end
                    local ok=pcall(function() h:SetNavigationRuleExplicit(Buttons.DIR[l.dir],into) end)
                    if not ok then bad=bad+1 end
                end
            end
        end
        if not acc and #said>0 then
            log('equip buttons: SB rules before ours (not Escape): '..table.concat(said,', '))
        end
        if bad>0 then once('equip buttons: '..bad..' SetNavigationRuleExplicit calls failed') end
        if part~='ours' and (#top==0 or #low==0) then
            once("equip buttons: SB's tiles around ours: "..#top..' above, '..#low..' below')
        end
    end
    -- SB's rules back on its live tiles (Escape, Wrap and Stop as they were, any other as Escape).
    local function give_back()
        for _,r in pairs(sb_rules) do
            if U.valid(r.w) and full(r.w)==r.full then
                local rule=r.rule
                if rule==nil or rule==EXPLICIT or rule>3 then
                    once(('equip buttons: SB rule %s %s %s given back as Escape'):format(U.text(r.w:GetFName()),
                        r.dir,tostring(rule)))
                    rule=ESCAPE
                end
                pcall(function() r.w:SetNavigationRuleBase(Buttons.DIR[r.dir],rule) end)
            end
        end
        sb_rules={}
    end


    -- SB's Comrades tiles (LookButton4 and 5 on HorizontalBox_6, LookButton6 on HorizontalBox_7).
    -- FUN_141dd0f00 writes bLocked on a LookButton through FUN_141dafb90 when
    -- that slot's unlock check fails [V Ghidra 26123051]. A locked tile is not a valid Slate nav
    -- target: FUN_143d036b0 returns false unless flags at the Slate widget +0x1c0 & 0x19 are set,
    -- so Right from Drone (LookButton4) stays on Drone when Lily (LookButton5) is locked (game
    -- check of 53f7a686). Clear bLocked and enable the widget and its inner Buttons each tick
    -- (SB may lock them again). Explicit Left/Right on a Comrades row and Up/Down between its
    -- rows, so a move does not depend on SB's nav map.
    local function unlock_one(w,said)
        w=U.valid(w)
        if not w then return end
        local name=U.text(w:GetFName())
        pcall(function()
            if w.bLocked==true then w.bLocked=false; said[#said+1]=name..' bLocked' end
        end)
        pcall(function() if w.SetIsLocked then w:SetIsLocked(false) end end)
        pcall(function()
            if w.GetIsEnabled and w:GetIsEnabled()==false then
                w:SetIsEnabled(true); said[#said+1]=name..' enabled'
            end
        end)
    end
    local function unlock(w,said,name)
        unlock_one(w,said)
        local inner=found['inner '..name]
        if not inner then inner=inner_buttons(w); found['inner '..name]=inner end
        for _,b in ipairs(inner) do unlock_one(b,said) end
    end
    -- One of SB's tiles (a build unlocks one a step: the first read of a tile's inner Buttons walks its tree).
    local function unlock_name(main,name)
        local w=find_kept(main,name)
        if not w then return end
        local said={}
        unlock(w,said,name)
        if #said>0 then once('equip buttons: unlocked '..table.concat(said,', ')) end
    end
    local function unlock_look(main)
        if not main then return end
        unlock_at=clock()+Buttons.UNLOCK
        for _,name in ipairs(LOOK) do unlock_name(main,name) end
    end
    local function set_link(a,dir,b,said)
        if not (a and b) then return end
        local into=inner_of(b)[1] or b
        for _,h in ipairs(holders(a)) do
            keep_sb(h,dir,said)
            pcall(function() h:SetNavigationRuleExplicit(Buttons.DIR[dir],into) end)
        end
    end
    -- The Comrades moves as a list of {tile, dir, to}: Left and Right on a row, Up and Down between rows.
    local function comrades_links(vb)
        pcall(function() nav_n=tonumber(vb:GetChildrenCount()) end)
        local title=find_kept(vb,TITLE)
        local at=title and tonumber(vb:GetChildIndex(title)) or -1
        if at<0 then return {} end
        local rows,n={},0
        pcall(function() n=tonumber(vb:GetChildrenCount()) or 0 end)
        for i=at+1,n-1 do
            local row=sb_row(vb:GetChildAt(i))
            if #row>0 then rows[#rows+1]=row end
        end
        local out={}
        for r,row in ipairs(rows) do
            for c,w in ipairs(row) do
                if c>1 then out[#out+1]={w,'Left',row[c-1]} end
                if c<#row then out[#out+1]={w,'Right',row[c+1]} end
                if r>1 then out[#out+1]={w,'Up',rows[r-1][math.min(c,#rows[r-1])]} end
                if r<#rows then out[#out+1]={w,'Down',rows[r+1][math.min(c,#rows[r+1])]} end
            end
        end
        return out
    end
    local function said_rules(said)
        if #said>0 then log('equip buttons: SB rules before ours (not Escape): '..table.concat(said,', ')) end
    end
    local function comrades_nav(vb)
        local said={}
        for _,l in ipairs(comrades_links(vb)) do set_link(l[1],l[2],l[3],said) end
        said_rules(said)
    end

    local self={}
    -- The running build, or nil: {ids, step, plan, main, vb, lb, lb3, pc, bslot, size, per, boxes, name, ...}.
    local build=nil
    -- The copy's own SizeBox_0 sized to the tile (one line when it has none or a setter fails).
    local function shrink(btn,size)
        local ok,e=pcall(function()
            local sb=assert(find(btn,'SizeBox_0'),'no SizeBox_0 in the copy')
            sb:SetWidthOverride(size.w)
            sb:SetHeightOverride(size.h)
        end)
        if not ok then once('equip buttons: no small tile: '..tostring(e)) end
    end
    -- Measured in game ('build of 6 tiles in 33 steps, 93.0 ms, first tick 17.0 ms, slowest step tile 1 glyph
    -- 13.0 ms'; the second launch: SB's moves above 11.0 ms): the build is a plan of steps {fn(b, k), what, k}, one a
    -- tick. The first tick holds the finds and our rows. SB's seven tiles are unlocked one a step after the icon
    -- name (the first read of a tile's inner Buttons walks its tree). A tile takes three steps: Create, its glyph's
    -- texture (a PNG import the first time a Lua load), then the glyph and its inner Buttons. SB's moves go one SB tile
    -- a step. A step may add steps: SB's rows around ours add the moves, the Comrades rows one step a Comrades move.
    local function add(b,fn,what,k) b.plan[#b.plan+1]={fn=fn,what=what,k=k} end
    local function finds(b)
        local main=b.main
        b.vb,b.lb,b.lb3=find_kept(main,'VerticalBox_0'),find_kept(main,'WB_Equip_LookButton1'),
            find_kept(main,'WB_Equip_LookButton3')
        b.pc=controller()
        local missing={}
        if not main then missing[#missing+1]='WB_Equip_MainTab' end
        if not b.vb then missing[#missing+1]='VerticalBox_0' end
        if not b.lb then missing[#missing+1]='WB_Equip_LookButton1' end
        if not b.lb3 then missing[#missing+1]='WB_Equip_LookButton3' end
        if not b.pc then missing[#missing+1]='the player controller' end
        if #missing>0 then
            miss_at=clock()+MISS_EVERY
            once('equip buttons: no '..table.concat(missing,', '))
            build=nil
            return
        end
        b.bslot=slot_of(b.lb3)
        local size,why=Buttons.tile(find(b.lb3,'SizeBox_0'),b.bslot)
        if size then
            once(('equip buttons: SB tile %gx%g, padding %g: ours %gx%g, %d to a row'):format(size.W,size.H,
                size.p,size.w,size.h,SMALL_ROW))
        else once('equip buttons: '..tostring(why)..": ours at SB's size, "..PER_ROW..' to a row') end
        b.size,b.per=size,size and SMALL_ROW or PER_ROW
        per_row=b.per
    end
    local function our_rows(b)
        b.boxes,b.snap=add_rows(b.main,b.vb,b.lb3,#b.ids,b.per)
        b.back={}
        kept_images(b.snap,b.back)
    end
    local function icon_step(b)
        -- SB's Comrades images read again a step later (a widget built again at its next draw).
        kept_images(b.snap,b.back)
        if #b.snap>0 then log(("equip buttons: SB's Comrades images through our rows: %d kept, %d put back%s"):format(
            #b.snap-#b.back,#b.back,
            #b.back>0 and ' ('..table.concat(b.back,'; ')..')' or '')) end
        b.name=icon_name(b.main) or false
    end
    local function unlock_step(b,k)
        unlock_name(b.main,LOOK[k])
        if k==#LOOK then unlock_at=clock()+Buttons.UNLOCK end
    end
    -- One tile in three steps, in id order (under() maps kept's index to its cell). Measured in game (a tile step
    -- 11-14 ms): Create, AddChild and its size in one step.
    local function tile_step(b,t)
        local hb=b.boxes[math.ceil(t/b.per)]
        local btn=hb and U.valid(U.find(WIDGETS):Create(b.pc,b.lb:GetClass(),b.pc))
        b.made=btn
        if btn then
            put_slot(hb:AddChild(btn),b.bslot)
            if b.size then shrink(btn,b.size) end
        else once('equip buttons: Create gave no button') end
    end
    -- The glyph's texture alone (no icon Image told apart: none asked).
    local function texture_step(b,t)
        b.path,b.tex=nil,nil
        if b.made and b.name and o.glyph then b.path,b.tex=o.glyph(b.ids[t]) end
    end
    local function glyph_step(b,t)
        local btn=b.made
        b.made=nil
        if btn then
            glyph(btn,b.path,b.tex,b.name or nil)
            kept[#kept+1]={id=b.ids[t],w=btn,full=full(btn),inner=inner_buttons(btn)}
        end
        b.path,b.tex=nil,nil
    end
    -- SB's moves from the row above ours, then from the row below.: one SB tile a step.
    local function above(b,c) navigate(b.vb,b.lb3,b.per,'top',c,b.rows,b.said) end
    local function below(b,c) navigate(b.vb,b.lb3,b.per,'low',c,b.rows,b.said) end
    local function ours_step(b,j) navigate(b.vb,b.lb3,b.per,'ours',j,b.rows) end -- One tile's moves a step.
    -- Measured in game (the Comrades moves step took 135 ms after the Hair Salon, each SetNavigationRuleExplicit
    -- rebuilds the widget's Slate navigation): one Comrades move a step. Measured in game (the first Comrades step
    -- 80 ms): the Comrades rows are read in a step of their own.
    local function comrades_move(b,i)
        local l=b.links[i]
        set_link(l[1],l[2],l[3],b.said)
    end
    local function comrades_step(b)
        b.links=comrades_links(b.vb)
        for i=1,#b.links do add(b,comrades_move,'Comrades move %d',i) end
    end
    local function around_step(b)
        b.rows,b.said=around(b.vb,b.lb3),{}
        for c=1,#b.rows.top do add(b,above,"SB's moves above %d",c) end
        for c=1,#b.rows.low do add(b,below,"SB's moves below %d",c) end
        for j=1,#b.ids do add(b,ours_step,'our moves %d',j) end
        add(b,comrades_step,'Comrades rows')
    end
    local function plan(b)
        b.plan={}
        add(b,finds,'finds') add(b,our_rows,'rows') add(b,icon_step,'icon name')
        for k=1,#LOOK do add(b,unlock_step,'unlock %d',k) end
        for t=1,#b.ids do
            add(b,tile_step,'tile %d',t) add(b,texture_step,'tile %d glyph read',t) add(b,glyph_step,'tile %d glyph',t)
        end
        add(b,around_step,"SB's rows around ours")
    end
    -- One step of the build; build is nil once it ended (done or a piece missing).
    local function step_once()
        local b=build
        b.step=b.step+1
        local s=b.plan[b.step]
        b.what,b.k=s.what,s.k
        s.fn(b,s.k)
        if build==b and b.step>=#b.plan then
            said_rules(b.said or EMPTY)
            build,b.done=nil,true
        end
    end
    -- Review of c0d66a87 (each step's cost not measured): a step timed; at the build's end one line names its slowest
    -- step (the plan's name for it) and its ms.
    local function step()
        local b=build
        local t0=clock()
        step_once()
        local spent=clock()-t0
        if spent>=(b.slow or -1) then b.slow,b.slow_what,b.slow_k=spent,b.what,b.k end
        b.spent=(b.spent or 0)+spent
        -- Running, stopped by a missing piece (its own line) or in one tick (the pass's buttons lap is its time).
        if not (b.done and Buttons.SPREAD) then return end
        -- Review of 0dacf10f: the first tick (the finds and our rows) is the first show's frame 1.
        -- Why it ran (a new pause menu, our rows gone, other regions) and its tree walks (read by place: none).
        log(('equip buttons: build of %d tiles in %d steps, %.1f ms, first tick %.1f ms, slowest step %s %.1f ms;'
            ..' for %s, %d tree walks'):format(#b.ids,b.step,b.spent*1000,(b.first or 0)*1000,
            b.slow_what:format(b.slow_k or 0),b.slow*1000,b.cause,Buttons.walks-b.walks))
    end
    local function same_ids(a,b)
        if #a~=#b then return false end
        for i=1,#a do if a[i]~=b[i] then return false end end
        return true
    end
    -- A build is running: the page ticks it each frame, not only at its list reads.
    function self.building() return build~=nil end
    -- The buttons for o.shown() on the live pause menu, made again when the menu or the regions changed.
    -- still (closet/equip/page.lua: no input for its SENSE s, the pointer and the wheel still): Measured in game (
    -- buttons 0.3 KB a pass idle on the top screen) SB's tiles are not unlocked again. SB's lock check FUN_141dd0d00
    -- (FUN_141dd0f00 on its 14 tiles) runs in its list open FUN_141dc0110, in FUN_141db5590, in its logic's vtable
    -- entry FUN_141db38a0 and at the end of an unlock presentation FUN_141dbd430 [V Ghidra 26123051]; the page counts
    -- the reads as it comes up as input.
    function self.tick(still)
        local m=o.master and U.valid(o.master())
        if not m then return end
        menu=m
        -- Measured in game (buttons 0.3 KB a pass idle): the master by address each read, by full name at most
        -- once a Buttons.NAMED s.
        local got,at=pcall(U.address,m)
        local now=clock()
        at=got and at or nil
        if not (at~=nil and at==m_named.at and now<m_named.t+Buttons.NAMED) then m_named.at,m_named.full,m_named.t=at,full(m),now end
        if m_named.full~=mname then
            mname,rows,kept,icon,sb_rules,found,nav_n,build=m_named.full,{},{},false,{},{},nil,nil
            cause='a new pause menu'
            sbf,sb_hov=nil,nil
            m_tab.at=nil
        end
        for _,r in ipairs(rows) do if not live(r) then rows,kept,build,cause={},{},nil,'our rows gone'; break end end
        local ids=o.shown() or EMPTY
        if build and same_ids(build.ids,ids) then
            repeat step() until not build or Buttons.SPREAD
            return
        end
        build=nil
        local same=#ids==#kept
        for i,id in ipairs(ids) do same=same and kept[i].id==id and live(kept[i]) end
        local main=m_tab.at~=nil and m_tab.at==at and now<m_tab.t+Buttons.NAMED and U.valid(m_tab.w) or nil
        if not main then
            main=child(child(m,'WB_Equip_Set'),'WB_Equip_MainTab')
            m_tab.at,m_tab.w,m_tab.t=at,main,now
        end
        if same then
            if clock()>=unlock_at then
                if not still then unlock_look(main)
                elseif not told.still then
                    told.still=true
                    log("equip buttons: SB's tiles not unlocked again on still reads")
                end
            end
            local vb=main and find_kept(main,'VerticalBox_0')
            local n=nil
            if vb then
                local ok,c=pcall(children_count,vb)
                n=ok and c or nil
            end
            if vb and n~=nav_n then comrades_nav(vb) end
            return
        end
        found,nav_n={},nil -- A build: SB's tiles found again.
        remove_all()
        if #ids==0 then unlock_look(main); give_back() end -- No tile of ours: SB's tiles move as before.
        if #ids==0 or clock()<miss_at then return end
        build={ids=ids,step=0,main=main,cause=cause,walks=Buttons.walks}
        cause='other regions'
        plan(build)
        -- Measured in game (the Comrades tiles showed SB's dim slot icons once add_rows ran frames after the page's
        -- first read, c0d66a87 and de54309a): the finds and our rows (SB's Comrades rows taken out and put back) run in
        -- the build's first tick, as before the spread; the other steps follow one a frame (the unlock too).
        local b=build
        repeat step() until not build or (Buttons.SPREAD and build.step>=Buttons.FIRST)
        b.first=b.spent
    end
    -- The region of our button with the pad's or keys' focus, or nil.
    -- Measured in game (f_focus 0.9 KB a pass idle, 12 focus calls a read with SB's tile focused): our rows are
    -- asked first (HasFocusedDescendants, as focus_seen); the tiles only when one row holds the focus.
    local function row_focused()
        if #rows==0 then return true end -- No row of ours kept: the tiles are asked as before.
        for _,r in ipairs(rows) do
            if live(r) and r.w:HasFocusedDescendants() then return true end
        end
        return false
    end
    -- Measured in game (f_focus 0.5 KB a pass idle on the top screen with SB's tile focused, one engine call a row
    -- of ours a frame): focus_seen asks SB's tile that held the keys' focus at its last look first (sbf: {w, inside}),
    -- one engine call a frame while it keeps it. false: none of SB's tiles held it; looked for again after the page's
    -- next full read (focused).
    local SB_TILES,SB_INNER={},{}
    for i=1,7 do SB_TILES[i]='WB_Equip_LookButton'..i; SB_INNER[i]='inner '..SB_TILES[i] end
    -- A tile that held the keys' focus at its last look keeps it (k.inside: which call found it; see below).
    local function keeps(k)
        if k.inside then
            if k.w:HasFocusedDescendants() then return true end
            if k.w:HasKeyboardFocus() then k.inside=false; return true end
        else
            if k.w:HasKeyboardFocus() then return true end
            if k.w:HasFocusedDescendants() then
                k.inside=true
                if k.id and not told.inside then
                    told.inside=true
                    log('equip buttons: a focus inside our tile asked first while it stays')
                end
                return true
            end
        end
        return false
    end
    -- SB's tile that holds the keys' focus into sbf (false: none), on the tiles found under the main tab (find_kept),
    -- no walk.
    local function sb_find()
        sbf=false
        for _,name in ipairs(SB_TILES) do
            local w=U.valid(found[name])
            local k=w and {w=w,name=name}
            if k and keeps(k) then sbf=k; break end
        end
    end
    -- Review of eef0b5f0 (a pad move from SB's suit tile to its face tile on read frames kept sb_tile() at the suit
    -- tile for EquipPage.SENSE): SB's tile in sbf is asked whether it keeps the focus (one engine call while it does);
    -- one that lost it is dropped and SB's tiles are looked at once for the new one.
    function self.focused()
        if sbf==false then sbf=nil end
        local moved=sbf and not (U.valid(sbf.w) and keeps(sbf))
        if moved then sbf=nil end
        if not row_focused() then
            if moved then sb_find() end
            return nil
        end
        for _,k in ipairs(kept) do
            if live(k) and (k.w:HasKeyboardFocus() or k.w:HasFocusedDescendants()) then return k.id end
        end
    end
    -- Review of 807ecca5 (a stick move or a key tap shorter than a frame moves the focus with no input the page sees):
    -- the page's frames between its reads ask this, not focused(). Our focused button, or nil, with one read a row of
    -- ours (HasFocusedDescendants) while the focus is on SB's tiles, and one read of prev while prev keeps it.
    -- Measured in game (f_focus 0.5 KB a pass idle on the top screen with our Presets tile focused): prev's tile
    -- is asked first; while it keeps the focus no row is read (one or two engine calls a frame, not three or four).
    -- Prev's tile asks first the call that found its focus last (k.inside: a
    -- widget inside the tile held it), so a kept focus is one engine call a frame.
    function self.focus_seen(prev)
        if #rows==0 then return nil end
        if prev~=nil then
            for _,k in ipairs(kept) do
                if k.id==prev then
                    if live(k) and keeps(k) then
                        -- Review of f8cdcb06: a flag, not once() (its line made by '..' each call: 123 bytes a frame).
                        if not told.first then
                            told.first=true
                            log('equip buttons: our focused tile asked first, no row read while it keeps the focus')
                        end
                        return prev
                    end
                    break
                end
            end
        end
        if sbf and not (U.valid(sbf.w) and keeps(sbf)) then sbf=nil end
        if sbf then
            if not told.sb_first then
                told.sb_first=true
                log("equip buttons: SB's focused tile asked first, no row read while it keeps the focus")
            end
            return nil
        end
        if row_focused() then
            for _,k in ipairs(kept) do
                if k.id~=prev and live(k) and (k.w:HasKeyboardFocus() or k.w:HasFocusedDescendants()) then return k.id end
            end
        end
        if sbf==nil then sb_find() end
    end
    -- The region of our button under the mouse, or nil: the user widget's IsHovered, else its inner UMG Button's (the
    -- game check of 1f93a90: a click on our button read no hover on the user widget). info() logs each read at a click
    -- that finds none.
    local function inner_hovered(b) return U.valid(b) and b:IsHovered() end
    function self.hovered()
        for _,k in ipairs(kept) do
            if live(k) then
                if k.w:IsHovered() then return k.id end
                for _,b in ipairs(k.inner or EMPTY) do
                    local ok,h=pcall(inner_hovered,b)
                    if ok and h then return k.id end
                end
            end
        end
    end
    -- SB's own tile (a name of SB_TILES) under the mouse, else the one with the keys' focus, or nil: the page names the
    -- closet's worn fit there (closet/equip/sb_tile.lua). hover: read the mouse on SB's tiles now, as hovered() does on
    -- ours (the tile's IsHovered, else its inner UMG Buttons'), on the widgets found under the main tab (no walk); else
    -- the last read's answer stands. The focus is the tile focus_seen saw keep it (sbf), no engine call. No table or
    -- string is made.
    local function sb_hover_read()
        for i=1,#SB_TILES do
            local w=U.valid(found[SB_TILES[i]])
            if w then
                local ok,h=pcall(inner_hovered,w)
                if ok and h then return SB_TILES[i] end
                for _,b in ipairs(found[SB_INNER[i]] or EMPTY) do
                    ok,h=pcall(inner_hovered,b)
                    if ok and h then return SB_TILES[i] end
                end
            end
        end
        return nil
    end
    function self.sb_tile(hover)
        if hover then sb_hov=sb_hover_read() end
        return sb_hov or sbf and sbf.name or nil
    end
    -- S5 (game check of 2779a9bc: a click on the still pointer on Presets read 'presets copy 0/1, button 0'): the
    -- region of our tile whose on-screen rectangle holds x, y, and the line for the log. x, y are in
    -- GetMousePositionOnViewport's units; the rectangle is the copy's cached geometry's corners (0, 0) and its local
    -- size through SlateBlueprintLibrary's LocalToViewport, whose ViewportPosition is in the same units (DPI and
    -- viewport scale applied by the engine). A tile whose rectangle reads nothing (P11 read the geometry 0 while
    -- paused) takes its cell by layout instead: its place in our rows on Buttons.AT.
    -- The viewport's size in the pointer's units, said when it changes; Buttons.VIEW when it reads nothing.
    local view_said=nil
    local function view(pc)
        local ok,w,h=pcall(function()
            local s=U.value_of(U.find(SLATE):GetLocalSize(U.value_of(U.find(LAYOUT):GetViewportWidgetGeometry(pc))))
            return tonumber(s.X),tonumber(s.Y)
        end)
        local good=ok and w and h and w>0 and h>0
        local line=good and ('%.0fx%.0f'):format(w,h) or ('not read (%s): %.0fx%.0f taken'):format(
            ok and 'empty' or tostring(w),Buttons.VIEW.w,Buttons.VIEW.h)
        if line~=view_said then view_said=line; log('equip buttons: viewport '..line..' in pointer units') end
        if good then return w,h end
        return Buttons.VIEW.w,Buttons.VIEW.h
    end
    local function rect(w,pc)
        local lib=U.find(SLATE)
        local geo=U.value_of(w:GetCachedGeometry())
        local size=U.value_of(lib:GetLocalSize(geo))
        local a,b={},{}
        lib:LocalToViewport(pc,geo,{X=0,Y=0},{},a)
        lib:LocalToViewport(pc,geo,{X=size.X,Y=size.Y},{},b)
        local x,y,x2,y2=tonumber(a.X),tonumber(a.Y),tonumber(b.X),tonumber(b.Y)
        if not (x and y and x2 and y2) then error('no viewport position',0) end
        if not (x2>x and y2>y) then error(('empty (%.0f,%.0f %.0f,%.0f)'):format(x,y,x2,y2),0) end
        return x,y,x2,y2
    end
    function self.under(x,y)
        local pc=controller()
        local out,hit,vw,vh={},nil,nil,nil
        for n,k in ipairs(kept) do
            if live(k) then
                local ok,x1,y1,x2,y2=pcall(rect,k.w,pc)
                local how=''
                if not ok then
                    how=' by layout (no rect: '..tostring(x1)..')'
                    if not vw then vw,vh=view(pc) end
                    local i,A=n-1,Buttons.AT
                    local c=A.w*vh/per_row
                    x1,y1=A.x*vw+(i%per_row)*c,A.y*vh+math.floor(i/per_row)*c
                    x2,y2=x1+c,y1+c
                end
                local inside=x>=x1 and x<x2 and y>=y1 and y<y2
                if inside and not hit then hit=k.id end
                out[#out+1]=('%s %.0f,%.0f %.0f,%.0f %s%s'):format(k.id,x1,y1,x2,y2,inside and 'in' or 'out',how)
            end
        end
        return hit,('pointer %.0f,%.0f; %s: %s'):format(x,y,#out>0 and table.concat(out,'; ') or 'no buttons',
            hit or 'none')
    end
    -- S5: whether a widget of SB's grid (VerticalBox_0's rows that are not ours, their tiles and the tiles' trees) reads
    -- the mouse's hover: a click there is SB's (closet/equip/page.lua holds SB only on a click that reads none).
    function self.sb_hovered()
        local m=menu and U.valid(menu)
        local vb=m and find(child(child(m,'WB_Equip_Set'),'WB_Equip_MainTab'),'VerticalBox_0')
        if not vb then return false end
        local ours={}
        for _,r in ipairs(rows) do if live(r) then ours[r.full]=true end end
        local seen,hit=0,false
        local function go(v)
            v=U.valid(v)
            if hit or not v or seen>=WALK_CAP then return end
            seen=seen+1
            local ok,h=pcall(function() return v:IsHovered() end)
            if ok and h==true then hit=true; return end
            local tree=nil
            pcall(function() tree=U.valid(v.WidgetTree) end)
            if tree then go(tree.RootWidget) end
            local n=0
            pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
            for i=0,n-1 do go(v:GetChildAt(i)) end
        end
        local n=0
        pcall(function() n=tonumber(vb:GetChildrenCount()) or 0 end)
        for i=0,n-1 do
            local r=U.valid(vb:GetChildAt(i))
            if r and not ours[full(r)] then go(r) end
        end
        return hit
    end
    -- Each kept button's reads for the log: '<id> copy h/f, button h' (1 yes, 0 no, ? the read failed), or
    -- 'no buttons'.
    function self.info()
        local function bit(w,f)
            local ok,v=pcall(function() return U.valid(w) and f(w) end)
            return not ok and '?' or v and '1' or '0'
        end
        local function any(list,f)
            local out='0'
            for _,b in ipairs(list or {}) do
                local v=bit(b,f)
                if v=='1' then return '1' end
                if v=='?' then out='?' end
            end
            return out
        end
        local hov=function(w) return w:IsHovered() end
        local out={}
        for _,k in ipairs(kept) do
            if live(k) then
                out[#out+1]=('%s copy %s/%s, button %s'):format(k.id,bit(k.w,hov),
                    bit(k.w,function(w) return w:HasKeyboardFocus() or w:HasFocusedDescendants() end),
                    any(k.inner,hov))
            end
        end
        return #out>0 and table.concat(out,'; ') or 'no buttons'
    end
    function self.focus(id)
        local pc=controller()
        for _,k in ipairs(kept) do if k.id==id and live(k) and pc then k.w:SetUserFocus(pc) end end
    end
    -- A tab change or the menu closing: nothing dropped (SB keeps WB_Equip_MainTab across tabs). The next tick reads
    -- the rows and buttons again (U.valid, full name, same master) before any use.
    function self.forget() end
    -- coop off: our buttons and their rows out of SB's grid while they live (SB's Comrades rows stay after its
    -- Exterior rows), then forget.
    function self.stop()
        give_back()
        remove_all()
        mname,rows,kept,menu,icon,build=nil,{},{},nil,false,nil
        sbf,sb_hov=nil,nil
    end
    return self
end

return Buttons
