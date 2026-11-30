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
-- width. Each copy sits in our ScaleBox (ScaleToFit) in our SizeBox of w = (W - p) / 2 by h = w * H / W, where W and H
-- are the overrides of SB's LookButton3's SizeBox_0 and p its slot's Left + Right padding: a row of four is as wide as
-- SB's row of two, so SB's column keeps its width. SB's SizeBox_0 without both overrides: no size is guessed, our
-- copies stay SB's size two to a row as before, logged once.
-- The rows and buttons go again when the menu is rebuilt or the ids change. A freed row or button is never read
-- (U.valid then the full name). closet/equip/page.lua opens an id's page from the focused or hovered button.
-- SB keeps WB_Equip_MainTab across the pause menu's tabs: forget keeps the rows and their buttons; the next tick checks
-- them again (live, same master) and makes them only when they went.
--
-- Facts:
--   WB_Equip_LookButton_C: the class of SB's WB_Equip_LookButton1, made by WidgetBlueprintLibrary's Create(pc, class,
--     pc) in a HorizontalBox added to WB_Equip_Set > WB_Equip_MainTab > Overlay_MainTab > VerticalBox_0 (inside
--     WB_Equip_MainTab's own WidgetTree: found by property, GetWidgetFromName, else a walk of that tree, as the probe
--     found it) [V P4 log P6]: it draws in SB's style, the pad
--     and the arrows reach it from SB's buttons both ways, SetUserFocus answers nil, IsHovered reads the mouse, SB's
--     Confirm on it opens SB's Nano Suit list (held by the native hold) [V P4 log P6, BUTTON pick].
--   VerticalBox_0's children: HB_Exospine_Title, HorizontalBox_0, HB_Gear_Title, HorizontalBox_1, HorizontalBox_2,
--     HB_Look_Title, HorizontalBox_3 (LookButton1, 2), HorizontalBox_4 (LookButton3, 7), HB_Patrner_Title (Comrades),
--     HorizontalBox_6 (LookButton4, 5), HorizontalBox_7 (LookButton6) [V P3 log tree of WB_Equip_MainTab].
--   Its glyph: SB sets each button's icon on one Image of the button's tree. Its name is read in game, not guessed:
--     the Image name that LookButton1 and LookButton3 both have with another brush resource (the worn suit's icon and
--     the earring's). Our button's Image of that name takes our texture (SetBrushFromTexture). No such single name:
--     no glyph, the Image names and resources logged once.
--   USizeBox SetWidthOverride, SetHeightOverride, its bOverride_WidthOverride, bOverride_HeightOverride, WidthOverride,
--     HeightOverride; UScaleBox SetStretch; EStretch::ScaleToFit = 2 [V Ghidra 26123051: names at 0x1461f3250,
--     0x1461f32e0, 0x1461f35c0, 0x1461f35a0, 0x1461f3648, 0x1461f3638, 0x1461f3850; EStretch enumerator table at
--     0x145ff76c0: None 0, Fill 1, ScaleToFit 2]. SB's SizeBox_0 inside each WB_Equip_LookButton_C [V P3 log:348
--     .../WB_Equip_LookButton1/SizeBox_0/Overlay_37]. Its override values were never logged: read in game, logged once.
--
-- o: {master=fn -> the pause menu|nil, shown=fn -> ids ('presets' and region ids), glyph=fn(id) -> IconAssetPath (closet/equip/icons.lua's
--     path), controller=fn -> the player controller (default: core/unreal.lua's, else FindFirstOf('PlayerController'),
--     else the pause menu's GetOwningPlayer), clock=fn (default os.clock), log}
-- Buttons.new(o) -> {tick(), focused() -> region|nil, hovered() -> region|nil, info() -> string, focus(region), forget(),
--     stop()}
local U=require('core.unreal')
local Rows=require('closet.equip.rows')
local Buttons={}

Buttons.REGIONS={'head','torso','arms','hips','legs','body'}
Buttons.PRESETS='presets' -- The Presets button: always shown, first (a fixed place under Earring).
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
local HBOX='/Script/UMG.HorizontalBox' -- [V P4 log P6]
local IMAGE='/Script/UMG.Image'
local BUTTON='/Script/UMG.Button' -- The inner button of a WB_Equip_LookButton_C: Slate's hover lives on it.
local TITLE='HB_Patrner_Title' -- SB's Comrades title in VerticalBox_0, in SB's spelling [V P3 log].
local PER_ROW=2 -- Buttons in one of SB's Exterior rows [V P3 log: HorizontalBox_3, HorizontalBox_4].
local SMALL_ROW=4 -- Our half-width tiles in one row: as wide as SB's row of two.
local SIZEBOX='/Script/UMG.SizeBox'
local SCALEBOX='/Script/UMG.ScaleBox'
local SCALE_TO_FIT=2 -- EStretch::ScaleToFit [V Ghidra 26123051: enumerator table 0x145ff76c0].
-- EHorizontalAlignment::HAlign_Left [V Ghidra 26123051: enumerator table 0x145fe1450: HAlign_Fill (name 0x145fd8bf8)
-- 0, HAlign_Left (name 0x145fd8be8) 1]. Our rows sit left in the column as SB's rows do: a row of two small tiles
-- drew centred (game check of b2183eca).
local HALIGN_LEFT=1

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
-- The Image widgets of w's own tree by name (user widgets inside it are not entered).
local function images(w)
    local out={}
    local function go(v)
        v=U.valid(v)
        if not v then return end
        if v:IsA(U.find(IMAGE)) then out[U.text(v:GetFName())]=v end
        -- Only a UPanelWidget has children: UE4SS answers the name on any other widget (an Image) with a
        -- TrivialObject that is not callable, so the count is read under pcall as find's walk reads it.
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i)) end
    end
    local tree=U.valid(w and w.WidgetTree)
    if tree then go(tree.RootWidget) end
    return out
end
-- The UMG Buttons of w's own tree (user widgets inside it are not entered), read once at its creation.
local function inner_buttons(w)
    local out={}
    local cls=U.find(BUTTON)
    local function go(v)
        v=U.valid(v)
        if not v then return end
        if cls and v:IsA(cls) then out[#out+1]=v end
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i)) end
    end
    local tree=U.valid(w and w.WidgetTree)
    if tree then pcall(go,tree.RootWidget) end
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

function Buttons.new(o)
    local log=o.log or function() end
    local clock=o.clock or os.clock
    local menu=nil -- The pause menu at the last tick (the controller's last fallback).
    local function controller() if o.controller then return o.controller() end return default_controller(menu) end
    local miss_at=-math.huge -- No look for a missing piece before this clock.
    local mname=nil -- The pause menu's full name at the last tick.
    local rows={} -- {w, full}: our HorizontalBoxes.
    local kept={} -- {id, w, full}: our buttons in order.
    local icon=false -- The icon Image's name read from SB's buttons (false: not read in this menu yet, nil: none).
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local function live(k) return k~=nil and U.valid(k.w)~=nil and full(k.w)==k.full end
    -- The icon Image's name: the one LookButton1 and LookButton3 hold with different brush resources.
    local function icon_name(main)
        if icon~=false then return icon end
        local a,b=images(find(main,'WB_Equip_LookButton1')),images(find(main,'WB_Equip_LookButton3'))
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
    local function glyph(btn,id,name)
        local path=o.glyph and o.glyph(id)
        if not (path and name) then return end
        local ok,e=pcall(function()
            local tex=assert(U.valid(StaticFindObject(path:match("^%w+'(.*)'$") or path)),'no texture '..path)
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
    -- New rows for n buttons, per to a row, between SB's Exterior rows and its Comrades title (without the title: after SB's rows);
    -- their boxes in order.
    local function add_rows(main,vb,lb3,n,per)
        local tail={}
        local title=find(vb,TITLE)
        local at=title and tonumber(vb:GetChildIndex(title)) or -1
        if at>=0 then
            for i=at,(tonumber(vb:GetChildrenCount()) or 0)-1 do
                local c=U.valid(vb:GetChildAt(i))
                if c then tail[#tail+1]={w=c,slot=slot_of(c)} end
            end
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
        return out
    end

    local self={}
    -- The buttons for o.shown() on the live pause menu, made again when the menu or the regions changed.
    function self.tick()
        local m=o.master and U.valid(o.master())
        if not m then return end
        menu=m
        if full(m)~=mname then mname,rows,kept,icon=full(m),{},{},false end
        for _,r in ipairs(rows) do if not live(r) then rows,kept={},{}; break end end
        local ids=o.shown() or {}
        local same=#ids==#kept
        for i,id in ipairs(ids) do same=same and kept[i].id==id and live(kept[i]) end
        if same then return end
        remove_all()
        if #ids==0 or clock()<miss_at then return end
        local main=child(child(m,'WB_Equip_Set'),'WB_Equip_MainTab')
        local vb,lb=find(main,'VerticalBox_0'),find(main,'WB_Equip_LookButton1')
        local lb3=find(main,'WB_Equip_LookButton3')
        local pc=controller()
        local missing={}
        if not main then missing[#missing+1]='WB_Equip_MainTab' end
        if not vb then missing[#missing+1]='VerticalBox_0' end
        if not lb then missing[#missing+1]='WB_Equip_LookButton1' end
        if not lb3 then missing[#missing+1]='WB_Equip_LookButton3' end
        if not pc then missing[#missing+1]='the player controller' end
        if #missing>0 then
            miss_at=clock()+MISS_EVERY
            once('equip buttons: no '..table.concat(missing,', '))
            return
        end
        local bslot=slot_of(lb3)
        local size,why=Buttons.tile(find(lb3,'SizeBox_0'),bslot)
        if size then
            once(('equip buttons: SB tile %gx%g, padding %g: ours %gx%g, %d to a row'):format(size.W,size.H,size.p,
                size.w,size.h,SMALL_ROW))
        else once('equip buttons: '..tostring(why)..": ours at SB's size, "..PER_ROW..' to a row') end
        local per=size and SMALL_ROW or PER_ROW
        local boxes=add_rows(main,vb,lb3,#ids,per)
        local name=icon_name(main)
        local tree=U.valid(main.WidgetTree) or main
        -- Our SizeBox > ScaleBox around a copy, sized to the tile; nil (one line) when one is not made.
        local function wrap(btn)
            local ok,e=pcall(function()
                local sb=assert(U.valid(StaticConstructObject(U.find(SIZEBOX),tree)),'no SizeBox made')
                local sc=assert(U.valid(StaticConstructObject(U.find(SCALEBOX),tree)),'no ScaleBox made')
                sb:SetWidthOverride(size.w)
                sb:SetHeightOverride(size.h)
                sc:SetStretch(SCALE_TO_FIT)
                sc:AddChild(btn)
                sb:AddChild(sc)
                return {sb,sc}
            end)
            if ok then return e end
            once('equip buttons: no small tile: '..tostring(e))
        end
        for i,id in ipairs(ids) do
            local hb=boxes[math.ceil(i/per)]
            local btn=hb and U.valid(U.find(WIDGETS):Create(pc,lb:GetClass(),pc))
            if btn then
                local boxes2=size and wrap(btn)
                put_slot(hb:AddChild(boxes2 and boxes2[1] or btn),bslot)
                glyph(btn,id,name)
                kept[#kept+1]={id=id,w=btn,full=full(btn),inner=inner_buttons(btn),wrap=boxes2}
            else once('equip buttons: Create gave no button') end
        end
    end
    -- The region of our button with the pad's or keys' focus, or nil.
    function self.focused()
        for _,k in ipairs(kept) do
            if live(k) and (k.w:HasKeyboardFocus() or k.w:HasFocusedDescendants()) then return k.id end
        end
    end
    -- The region of our button under the mouse, or nil: the user widget's IsHovered, else its inner UMG Button's (the
    -- game check of 1f93a90: a click on our button read no hover on the user widget), else our SizeBox's or ScaleBox's
    -- around a small tile (game check of b2183eca: a click on a small tile read no hover on the copy or its Button).
    -- Not proven: Slate marks hovered the widgets on the path to the one under the mouse, so the boxes read hovered
    -- only when the hit stops at them. info() logs each read at a click that finds none.
    function self.hovered()
        for _,k in ipairs(kept) do
            if live(k) then
                if k.w:IsHovered() then return k.id end
                for _,b in ipairs(k.wrap or {}) do
                    local ok,h=pcall(function() return U.valid(b) and b:IsHovered() end)
                    if ok and h then return k.id end
                end
                for _,b in ipairs(k.inner or {}) do
                    local ok,h=pcall(function() return U.valid(b) and b:IsHovered() end)
                    if ok and h then return k.id end
                end
            end
        end
    end
    -- Each kept button's reads for the log: '<id> copy h/f, button h, box h' (1 yes, 0 no, ? the read failed), or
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
                out[#out+1]=('%s copy %s/%s, button %s, box %s'):format(k.id,bit(k.w,hov),
                    bit(k.w,function(w) return w:HasKeyboardFocus() or w:HasFocusedDescendants() end),
                    any(k.inner,hov),any(k.wrap,hov))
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
        remove_all()
        mname,rows,kept,menu,icon=nil,{},{},nil,false
    end
    return self
end

return Buttons
