-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: one line of key hints above SB's own hint bar (the studio camera's keys,
-- the Custom or Stock sort, Colour & options). Each hint is SB's WB_Common_IndicatorBtnDefault (ui/kit/parts.lua's
-- hint part: its label, its glyph by SB's resource action, not clickable unless it has an id) made by
-- WidgetBlueprintLibrary's Create in the pause menu's root canvas at fixed numbers: no geometry reads while paused
-- [V P4 log P11]. The line is made again when the hints or the pause menu change; a freed widget is never read (U.valid then the full name). Never a notice.
--
-- o: {master=fn -> the pause menu|nil, controller=fn (default core/unreal.lua's), log, and for tests key_texture=fn(key)
--     -> Texture2D|nil, sb_hints=fn -> SB's WB_Common_IndicatorBtnDefault_C widgets}
-- Hints.new(o) -> {show(list), shown() -> list|nil, hovered() -> id|nil, stop()}: list {{label, icon, icon2, id=,
-- key=, text=}, ...} right to left from Hints.RIGHT (nil or empty: no line). icon 'None' draws the label alone (the
-- keyboard's words). A hint with an id is clickable: hovered() gives the id of the one under the mouse (its
-- IsHovered), for the page's click.
-- A keyboard hint with key (a texture name, 'C') puts SB's square key icon KeyIcon_KeyBoard_<key> (Hints.key_path) on
-- the Image that SB's own hints draw their key icons on (read from SB's live hints, never guessed, one line): only an
-- Image whose boxes are all drawn counts (icon_ps in SizeBox_1, dump of 8ed5d184). With the icon the label stands
-- alone. No icon or no such Image: the key's text (text, else key) before the label, so a hint is never blank. One dump a Lua
-- load names each widget of our first key hint and of SB's 'View Stats' hint (else SB's first hint with a key icon):
-- name, class, visibility, brush resource, text.
-- shortcut: IsHovered on SB's indicator made clickable is not seen in game yet, check it at the game check.
-- Hints.layout(list) -> {x, y} of each: right to left from RIGHT on the row at Y; a hint that would pass LEFT starts
-- the next row up (ROW higher) from RIGHT again. Hints.width(hint) -> its width by its glyphs and label columns, so a long label never
-- runs under its neighbour.
local U=require('core.unreal')
local Parts=require('ui.kit.parts')
local Hints={}

-- In the pause menu's root canvas units (3840 by 2160, 1920 px at scale 0.5): the line right-aligned one row above
-- SB's hint bar (y 1990 in the lobby's and the SBO menu's hint rows [R ui/kit/hub_view.lua HINT_Y,
-- online/session/ui/create.lua HINT_Y]), more rows ROW higher each, between LEFT (the studio half) and RIGHT.
-- shortcut: SB's own bar is not measured while paused, tune Y at the game check.
Hints.LEFT,Hints.RIGHT,Hints.Y,Hints.ROW=1920,3640,1880,90
-- A hint's width: PAD for its frame, GLYPH a glyph, COLUMN a column of its label (a CJK character two), GAP between
-- two. The old 78 a glyph and 17 a column [R tests/lua/ui/text_test.lua] ran 'Leave' past the right edge of 3840 and
-- overlapped the words (game check of 6b1fa8d): about twice that each. shortcut: estimated, no geometry while paused.
Hints.PAD,Hints.GLYPH,Hints.COLUMN,Hints.GAP=24,96,32,48
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
-- SB's keyboard key icons [R ui/kit/kit.lua KEY; game logs: KeyIcon_KeyBoard_F8, _Enter, _G].
Hints.KEY='/Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_'
Hints.SB_HINT='WB_Common_IndicatorBtnDefault_C' -- SB's own hints, the class of Parts.CLASS.hint.
local IMAGE='/Script/UMG.Image'
function Hints.key_path(k) return Hints.KEY..k..'.KeyIcon_KeyBoard_'..k end

local function full(x) return U.text(x:GetFullName()) end
local function columns(text)
    local n=0
    for _,c in utf8.codes(text) do n=n+((c>=0x1100 and c<=0xFFE6) and 2 or 1) end
    return n
end
-- A key hint is a glyph wide, or its key's text wide when no icon comes.
function Hints.width(h)
    local glyphs=(h[2]~='None' and 1 or 0)+(h[3] and 1 or 0)
    local key=h.key and math.max(Hints.GLYPH,columns((h.text or h.key)..'  ')*Hints.COLUMN) or 0
    return Hints.PAD+glyphs*Hints.GLYPH+key+columns(h[1])*Hints.COLUMN
end
-- Copied from closet/equip/buttons.lua's images: the Images of w's tree by name. A Collapsed (1) or Hidden (2) widget
-- and its children are left out: SB's icon_ps_3 holds a key texture in its collapsed SizeBox_3 (dump of 8ed5d184).
local function images(w)
    local out={}
    local function go(v)
        v=U.valid(v)
        if not v then return end
        local ok,vis=pcall(function() return tonumber(v:GetVisibility()) end)
        if ok and (vis==1 or vis==2) then return end
        if v:IsA(U.find(IMAGE)) then out[U.text(v:GetFName())]=v end
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i)) end
    end
    local tree=U.valid(w and w.WidgetTree)
    if tree then go(tree.RootWidget) end
    return out
end
local function resource(img)
    local ok,r=pcall(function() return U.text(U.valid(img.Brush.ResourceObject):GetFullName()) end)
    return ok and r or 'none'
end
-- Each widget of w's tree as one line each (name, class, visibility, shown, brush resource, text), at most 60.
function Hints.tree_lines(w)
    local out={}
    local function go(v,depth)
        v=U.valid(v)
        if not v or #out>=60 then return end
        local bits={U.text(v:GetFName()) or '?'}
        pcall(function() local c=v:GetClass() bits[#bits+1]='class '..tostring(U.text(c:GetFName())) end)
        pcall(function() bits[#bits+1]='vis '..tostring(v:GetVisibility()) end)
        pcall(function() bits[#bits+1]=v:IsVisible() and 'shown' or 'hidden' end)
        local ok,r=pcall(function() return U.valid(v.Brush.ResourceObject) end)
        if ok and r then bits[#bits+1]='resource '..resource(v) end
        pcall(function() local t=U.text(v:GetText()) if t and t~='' then bits[#bits+1]='text '..t end end)
        out[#out+1]=string.rep('.',depth)..table.concat(bits,' ')
        pcall(function()
            local tree=U.valid(v.WidgetTree)
            if tree then go(tree.RootWidget,depth+1) end
        end)
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i),depth+1) end
    end
    go(w,0)
    return out
end
function Hints.layout(list)
    local out,right,y=({}),Hints.RIGHT,Hints.Y
    for i,h in ipairs(list) do
        local w=Hints.width(h)
        if right-w<Hints.LEFT and right<Hints.RIGHT then right,y=Hints.RIGHT,y-Hints.ROW end
        out[i]={x=math.max(Hints.LEFT,right-w),y=y}
        right=right-w-Hints.GAP
    end
    return out
end

function Hints.new(o)
    local log=o.log or function() end
    local controller=o.controller or U.controller
    local kept={} -- {w, full}: the hints drawn.
    local sig,mname=nil,nil -- The list and the pause menu they were drawn for.
    local said=false
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local key_texture=o.key_texture or function(k)
        local p=Hints.key_path(k)
        local t=U.valid(StaticFindObject(p))
        if not t and type(LoadAsset)=='function' then pcall(LoadAsset,p); t=U.valid(StaticFindObject(p)) end
        return t
    end
    local sb_hints=o.sb_hints or function() return FindAllOf and FindAllOf(Hints.SB_HINT) or {} end
    local key_img=nil -- The Image name SB's hints draw key icons on (nil: not read yet).
    local function key_image()
        if key_img then return key_img end
        local count,seen={},{}
        U.each(sb_hints() or {},function(_,w)
            w=U.valid(w)
            if not w then return end
            for name,img in pairs(images(w)) do
                local r=resource(img)
                if r:find('KeyIcon_KeyBoard_',1,true) then count[name]=(count[name] or 0)+1 end
                if #seen<12 then seen[#seen+1]=name..'='..r end
            end
        end)
        local n=0
        for name,c in pairs(count) do if c>n then key_img,n=name,c end end
        if key_img then log("equip hints: key icons on SB's Image "..key_img)
        else once("equip hints: no key icon Image in SB's hints: "..(#seen>0 and table.concat(seen,', ') or 'none')) end
        return key_img
    end
    -- One dump a Lua load: our first key hint and SB's 'View Stats' hint (else SB's first with a key icon).
    local dumped=false
    local function dump(ours)
        if dumped then return end
        dumped=true
        for _,l in ipairs(Hints.tree_lines(ours)) do log('equip hints: ours '..l) end
        local pick,any=nil,nil
        U.each(sb_hints() or {},function(_,w)
            w=U.valid(w)
            if not w or pick then return end
            for _,k in ipairs(kept) do if k.w==w then return end end
            local lines=Hints.tree_lines(w)
            local all=table.concat(lines,';')
            if all:find('View Stats',1,true) then pick=lines
            elseif not any and all:find('KeyIcon_KeyBoard_',1,true) then any=lines end
        end)
        pick=pick or any
        if not pick then log("equip hints: no SB hint with 'View Stats' or a key icon to dump") return end
        for _,l in ipairs(pick) do log("equip hints: SB's "..l) end
    end
    local function texture(k)
        local t=key_texture(k)
        if not t then once('equip hints: no key icon '..Hints.key_path(k)..': its text kept') end
        return t
    end
    local function drop()
        for _,k in ipairs(kept) do
            pcall(function() if U.valid(k.w) and full(k.w)==k.full then k.w:RemoveFromParent() end end)
        end
        kept,sig,mname={},nil,nil
    end
    local function live()
        for _,k in ipairs(kept) do if not (U.valid(k.w) and full(k.w)==k.full) then return false end end
        return true
    end
    local self={}
    local now=nil
    function self.show(list)
        list=list and #list>0 and list or nil
        local s=nil
        if list then
            local parts={}
            for _,h in ipairs(list) do
                parts[#parts+1]=h[1]..'|'..h[2]..'|'..(h[3] or '')..'|'..(h.id or '')..'|'..(h.key or '')
            end
            s=table.concat(parts,';')
        end
        local m=o.master and U.valid(o.master())
        local menu=m and full(m)
        if s==sig and menu==mname and live() then return end
        drop()
        now=list
        if not (list and m) then return end
        local ok,why=pcall(function()
            local root=assert(U.valid(U.valid(m.WidgetTree).RootWidget),'the pause menu has no root widget')
            local pc=assert(controller(),'no player controller')
            local cls=assert(U.valid(StaticFindObject(Parts.CLASS.hint)),'no '..Parts.CLASS.hint)
            local at=Hints.layout(list)
            for i,h in ipairs(list) do
                local tex=h.key and texture(h.key)
                local name=tex and key_image()
                -- No icon to draw the key with: its text before the label, so a hint is never blank.
                local spoken=h.key and not name and ((h.text or h.key)..'  '..h[1])
                local spec=Parts.hint(at[i].x,at[i].y,spoken or h[1],h[2],h[3])
                local w=assert(U.valid(U.find(WIDGETS):Create(pc,cls,pc)),'Create gave no hint')
                kept[#kept+1]={w=w,full=full(w)}
                local slot=assert(U.valid(root:AddChildToCanvas(w)),'the root took no hint')
                slot:SetPosition({X=spec.x,Y=spec.y})
                slot:SetAutoSize(true)
                spec.fill(w)
                if name then
                    local img=images(w)[name]
                    if img then
                        img:SetBrushFromTexture(tex,false)
                        pcall(function() img:SetVisibility(4) end) -- SelfHitTestInvisible: shown.
                    else
                        once('equip hints: no Image '..name..' in our hint: the key as text')
                        pcall(function() w:SetText(FText((h.text or h.key)..'  '..h[1])) end)
                    end
                end
                if h.key then dump(w) end
                if h.id then w:SetButtonClickable(true) end
            end
        end)
        if ok then sig,mname=s,menu return end
        drop()
        if not said then said=true; log('equip hints: '..tostring(why)) end
    end
    function self.shown() return now end
    function self.hovered()
        for i,k in ipairs(kept) do
            local id=now and now[i] and now[i].id
            if id then
                local ok,on=pcall(function() return U.valid(k.w) and full(k.w)==k.full and k.w:IsHovered() end)
                if ok and on then return id end
            end
        end
        return nil
    end
    function self.stop() drop(); now=nil end
    return self
end

return Hints
