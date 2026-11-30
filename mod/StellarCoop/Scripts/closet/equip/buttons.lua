-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: our Exterior buttons Head, Torso, Arms, Hips, Legs and Body under SB's
-- seven, in SB's style. Each tick on the live pause menu it adds a copy of SB's own WB_Equip_LookButton_C per region
-- with pieces, in one HorizontalBox it adds to WB_Equip_MainTab's VerticalBox_0, as the probe did. The box and its
-- buttons go again when the menu is rebuilt or a region gains or loses its pieces. A freed box or button is never read
-- (U.valid then the full name). closet/equip/page.lua opens a region's page from the focused or hovered button.
-- SB keeps WB_Equip_MainTab across the pause menu's tabs: forget keeps the box and its buttons; the next tick checks
-- them again (live, same master) and makes them only when they went.
--
-- Facts:
--   WB_Equip_LookButton_C: the class of SB's WB_Equip_LookButton1, made by WidgetBlueprintLibrary's Create(pc, class,
--     pc) in a HorizontalBox added to WB_Equip_Set > WB_Equip_MainTab > Overlay_MainTab > VerticalBox_0 (inside
--     WB_Equip_MainTab's own WidgetTree: found by property, GetWidgetFromName, else a walk of that tree, as the probe
--     found it) [V P4 log P6]: it draws in SB's style, the pad
--     and the arrows reach it from SB's buttons both ways, SetUserFocus answers nil, IsHovered reads the mouse, SB's
--     Confirm on it opens SB's Nano Suit list (held by the native hold) [V P4 log P6, BUTTON pick].
--   Its glyph: the first Image in its WidgetTree takes our texture (SetBrushFromTexture). The Image's name is not
--     known: it is found by class. shortcut: SB may draw its own icon over it; check at the game step.
--
-- o: {master=fn -> the pause menu|nil, shown=fn -> region ids, glyph=fn(id) -> IconAssetPath (closet/equip/icons.lua's
--     path), controller=fn -> the player controller (default: core/unreal.lua's, else FindFirstOf('PlayerController'),
--     else the pause menu's GetOwningPlayer), clock=fn (default os.clock), log}
-- Buttons.new(o) -> {tick(), focused() -> region|nil, hovered() -> region|nil, focus(region), forget(), stop()}
local U=require('core.unreal')
local Rows=require('closet.equip.rows')
local Buttons={}

Buttons.REGIONS={'head','torso','arms','hips','legs','body'}
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
local HBOX='/Script/UMG.HorizontalBox' -- [V P4 log P6]
local IMAGE='/Script/UMG.Image'

local function full(x) return U.text(x:GetFullName()) end
-- A named widget: the BP variable, else UUserWidget.GetWidgetFromName by the same name.
local function child(w,name)
    if not w then return nil end
    local x=U.valid(w[name])
    if x then return x end
    local ok,y=pcall(function() return w.GetWidgetFromName and w:GetWidgetFromName(FName(name)) end)
    return ok and U.valid(y) or nil
end
local WALK_CAP=2000 -- Widgets read at most by one walk.
-- child(w, name), else a walk of w's WidgetTree (user widgets into their own tree, panels into their children) for a
-- widget of that name.
local function find(w,name)
    local x=child(w,name)
    if x or not w then return x end
    local seen,hit=0,nil
    local function go(v)
        v=U.valid(v)
        if hit or not v or seen>=WALK_CAP then return end
        seen=seen+1
        local ok,n=pcall(function() return U.text(v:GetFName()) end)
        if ok and n==name and v~=w then hit=v; return end
        local tree=U.valid(v.WidgetTree)
        if tree then go(tree.RootWidget) end
        local count=0
        pcall(function() count=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,count-1 do go(v:GetChildAt(i)) end
    end
    go(w)
    return hit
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
-- The regions with a button, in REGIONS order: one of its slots has a tile past 'none' (model: closet/ui/model.lua's
-- tiles); Body always while shape.rows() is not empty.
function Buttons.shown(model,slots,shape)
    local out={}
    for _,id in ipairs(Buttons.REGIONS) do
        local has=id=='body' and #(shape.rows() or {})>0
        for _,s in ipairs(Buttons.slots(id,slots)) do has=has or #model.tiles(s)>1 end
        if has then out[#out+1]=id end
    end
    return out
end

function Buttons.new(o)
    local log=o.log or function() end
    local clock=o.clock or os.clock
    local menu=nil -- The pause menu at the last tick (the controller's last fallback).
    local function controller() if o.controller then return o.controller() end return default_controller(menu) end
    local miss_at=-math.huge -- No look for a missing piece before this clock.
    local mname=nil -- The pause menu's full name at the last tick.
    local box=nil -- {w, full}: our HorizontalBox.
    local kept={} -- {id, w, full}: our buttons in order.
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local function live(k) return k~=nil and U.valid(k.w)~=nil and full(k.w)==k.full end
    local function glyph(btn,id)
        local path=o.glyph and o.glyph(id)
        if not path then return end
        local ok,e=pcall(function()
            local tex=assert(U.valid(StaticFindObject(path:match("^%w+'(.*)'$") or path)),'no texture '..path)
            local img
            local function walk(w)
                w=U.valid(w)
                if img or not w then return end
                if w:IsA(U.find(IMAGE)) then img=w; return end
                local n=w.GetChildrenCount and tonumber(w:GetChildrenCount()) or 0
                for i=0,n-1 do walk(w:GetChildAt(i)) end
            end
            walk(U.valid(btn.WidgetTree) and btn.WidgetTree.RootWidget)
            assert(img,'no Image in the button')
            img:SetBrushFromTexture(tex,false)
        end)
        if not ok then once('equip buttons: no glyph: '..tostring(e)) end
    end
    local function remove_all()
        for _,k in ipairs(kept) do if live(k) then k.w:RemoveFromParent() end end
        kept={}
    end

    local self={}
    -- The buttons for o.shown() on the live pause menu, made again when the menu or the regions changed.
    function self.tick()
        local m=o.master and U.valid(o.master())
        if not m then return end
        menu=m
        if full(m)~=mname then mname,box,kept=full(m),nil,{} end
        if box and not live(box) then box,kept=nil,{} end
        local ids=o.shown() or {}
        local same=#ids==#kept
        for i,id in ipairs(ids) do same=same and kept[i].id==id and live(kept[i]) end
        if same then return end
        remove_all()
        if #ids==0 or clock()<miss_at then return end
        local main=child(child(m,'WB_Equip_Set'),'WB_Equip_MainTab')
        local vb,lb=find(main,'VerticalBox_0'),find(main,'WB_Equip_LookButton1')
        local pc=controller()
        local missing={}
        if not main then missing[#missing+1]='WB_Equip_MainTab' end
        if not vb then missing[#missing+1]='VerticalBox_0' end
        if not lb then missing[#missing+1]='WB_Equip_LookButton1' end
        if not pc then missing[#missing+1]='the player controller' end
        if #missing>0 then
            miss_at=clock()+MISS_EVERY
            once('equip buttons: no '..table.concat(missing,', '))
            return
        end
        if not box then
            local hb=U.valid(StaticConstructObject(U.find(HBOX),U.valid(main.WidgetTree) or main))
            if not hb then once('equip buttons: no HorizontalBox made'); return end
            vb:AddChild(hb)
            box={w=hb,full=full(hb)}
        end
        for _,id in ipairs(ids) do
            local btn=U.valid(U.find(WIDGETS):Create(pc,lb:GetClass(),pc))
            if btn then
                box.w:AddChild(btn)
                glyph(btn,id)
                kept[#kept+1]={id=id,w=btn,full=full(btn)}
            else once('equip buttons: Create gave no button') end
        end
    end
    -- The region of our button with the pad's or keys' focus, or nil.
    function self.focused()
        for _,k in ipairs(kept) do
            if live(k) and (k.w:HasKeyboardFocus() or k.w:HasFocusedDescendants()) then return k.id end
        end
    end
    -- The region of our button under the mouse, or nil.
    function self.hovered()
        for _,k in ipairs(kept) do if live(k) and k.w:IsHovered() then return k.id end end
    end
    function self.focus(id)
        local pc=controller()
        for _,k in ipairs(kept) do if k.id==id and live(k) and pc then k.w:SetUserFocus(pc) end end
    end
    -- A tab change or the menu closing: nothing dropped (SB keeps WB_Equip_MainTab across tabs). The next tick reads
    -- the box and buttons again (U.valid, full name, same master) before any use.
    function self.forget() end
    -- coop off: our buttons and their box out of SB's grid while the box lives, then forget.
    function self.stop()
        if live(box) then
            remove_all()
            box.w:RemoveFromParent()
        end
        mname,box,kept,menu=nil,nil,{},nil
    end
    return self
end

return Buttons
