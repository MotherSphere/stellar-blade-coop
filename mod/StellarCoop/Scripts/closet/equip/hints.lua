-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: one line of key hints above SB's own hint bar (the studio camera's keys,
-- the Custom or Stock sort, Colour & options). Each hint is SB's WB_Common_IndicatorBtnDefault (ui/kit/parts.lua's
-- hint part: its label, its glyph by SB's resource action, not clickable unless it has an id) made by
-- WidgetBlueprintLibrary's Create in the pause menu's root canvas at fixed numbers: no geometry reads while paused
-- [V P4 log P11]. The line is made again when the hints or the pause menu change; a freed widget is never read (U.valid then the full name). Never a notice.
--
-- o: {master=fn -> the pause menu|nil, controller=fn (default core/unreal.lua's), log}
-- Hints.new(o) -> {show(list), shown() -> list|nil, hovered() -> id|nil, stop()}: list {{label, icon, icon2, id=}, ...}
-- right to left from Hints.RIGHT (nil or empty: no line). icon 'None' draws the label alone (the keyboard's words). A
-- hint with an id is clickable: hovered() gives the id of the one under the mouse (its IsHovered), for the page's click.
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

local function full(x) return U.text(x:GetFullName()) end
local function columns(text)
    local n=0
    for _,c in utf8.codes(text) do n=n+((c>=0x1100 and c<=0xFFE6) and 2 or 1) end
    return n
end
function Hints.width(h)
    local glyphs=(h[2]~='None' and 1 or 0)+(h[3] and 1 or 0)
    return Hints.PAD+glyphs*Hints.GLYPH+columns(h[1])*Hints.COLUMN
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
            for _,h in ipairs(list) do parts[#parts+1]=h[1]..'|'..h[2]..'|'..(h[3] or '')..'|'..(h.id or '') end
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
                local spec=Parts.hint(at[i].x,at[i].y,h[1],h[2],h[3])
                local w=assert(U.valid(U.find(WIDGETS):Create(pc,cls,pc)),'Create gave no hint')
                kept[#kept+1]={w=w,full=full(w)}
                local slot=assert(U.valid(root:AddChildToCanvas(w)),'the root took no hint')
                slot:SetPosition({X=spec.x,Y=spec.y})
                slot:SetAutoSize(true)
                spec.fill(w)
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
