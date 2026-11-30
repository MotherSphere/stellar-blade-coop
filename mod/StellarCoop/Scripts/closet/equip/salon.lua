-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Hair Salon page: our hair rows (closet/equip/rows.lua, kind 'hair') as extra tiles after
-- SB's styles in the salon's grid, display only. SB's Hair slot (WB_Equip_LookButton7) opens this page, not a list.
-- Each tick while the salon is up it appends copies of SB's tile object with an inert Index past SB's own. It adds
-- them again once after SB rebuilds the grid. No SB salon function (Apply, purchase, dye) is ever called here.
-- The grid is found again at each tick, never kept across a master change. Our tiles are kept by full name; a tile,
-- view or grid that SB freed is never read (U.valid then the full name).
--
-- o: {rows=fn(owned) -> Rows.list(model,'hair',...) result, icon=fn(row) -> IconAssetPath string|nil (nil keeps the
--     icon copied from SB's tile), find=fn -> grid|nil (default Salon.find: SALON_UP), hiding=fn -> bool (the closet's
--     options page hides the grid: the salon stays up on the live view while it does), log}
-- log: one line per fill (its count), once a Lua load when there is no hair row or a tile is not made.
-- owned: the set of ItemAlias names of SB's own tiles read this tick.
-- Salon.new(o) -> {tick, shown, hovered, selected, worn_alias, mark, master, grid, forget, stop}: see each function.
--
-- Facts:
--   SALON: grid WB_HairSalonGridList_C (in WB_HairSalon_Master_C), child TileView_ItemList (a UMG TileView), tiles
--     BP_HairSalonItemData_Tile_C with ItemName, IconAssetPath, Purchased, ItemAlias, Equiped (SB's spelling), Index,
--     RedDotState, bAddedByFriendShipLevelUp, bNeedPlayAddGoods, bIsEnableSelect [V P4 log P16] [R closet/ui/view.lua:73-81].
--   SALON_INDEX: SB's Index 0..21; a copy with Index = highest SB Index + 1000 was accepted and got an entry [V P4 log].
--   SALON_UP: a visible WB_HairSalonGridList_C with a TileView_ItemList AND the hint bar WB_Common_Indicator_C's
--     IndicatorType HairSalon or HairSalon_Back [V P4 log].
--   SALON_HOVER: the pad moves the selection (BP_GetSelectedItem, GetIndexForItem); compare indices [V P4 log].
--   The copy tile drew empty when its icon texture was collected [V P4 log P16]: closet/equip/icons.lua keeps them.
--   DETAIL: the salon's detail panel keeps SB's last style name on our tiles (game check of e25f8d7). Its TextBlock's
--     name is not known, so it is found once a salon view: the TextBlock under this WB_HairSalon_Master_C (its full
--     name holds the master's) whose text is the name of the SB tile the cursor was on last. One FindAllOf walk (25 to
--     80 ms), one line. On our tile it gets the tile's text (closet/equip/detail.lua); on an SB tile SB's text goes
--     back unless SB wrote its own first.
local U=require('core.unreal')
local Detail=require('closet.equip.detail')
local Salon={}

Salon.PROPS={'ItemName','IconAssetPath','Purchased','ItemAlias','Equiped','Index','RedDotState',
    'bAddedByFriendShipLevelUp','bNeedPlayAddGoods','bIsEnableSelect'} -- [V P4 log P16]
Salon.BASE=1000 -- SALON_INDEX: our tiles' Index is at least this (SB's are 0..21) [V P4 log].
Salon.GRID='WB_HairSalonGridList_C' -- [V P4 log P16]
Salon.INDICATOR='WB_Common_Indicator_C' -- The hint bar; its IndicatorType read in the probe [V P4 log SALON_UP].
Salon.UP={HairSalon=true,HairSalon_Back=true} -- [V P4 log SALON_UP]
local ENTRY_LIB='/Script/UMG.Default__UserObjectListEntryLibrary' -- GetListItemObject [V P4 log HOVER]

local function full(x) return U.text(x:GetFullName()) end
local function ours(t) return (tonumber(t.Index) or -1)>=Salon.BASE end

-- The visible salon grid while the hint bar says the salon is up, else nil and why. Two FindAllOf walks; the hint bar
-- is read only while a grid shows.
function Salon.find()
    local found,seen=nil,0
    U.each(FindAllOf(Salon.GRID) or {},function(_,g)
        g=U.valid(g)
        if g then seen=seen+1 end
        if not found and g and g:IsVisible() and U.valid(g.TileView_ItemList) then found=g end
    end)
    if not found then return nil,seen..' '..Salon.GRID..' found, none visible with a TileView_ItemList' end
    local up,read=false,{}
    U.each(FindAllOf(Salon.INDICATOR) or {},function(_,w)
        w=U.valid(w)
        if w and w:IsVisible() then
            local ok,t=pcall(U.text,w.IndicatorType)
            t=ok and t or '?'
            read[#read+1]=t
            if Salon.UP[t] then up=true end
        end
    end)
    if not up then
        return nil,'a salon grid shows but the hint bar reads '..(#read>0 and table.concat(read,',') or 'nothing')
    end
    return found
end

-- A copy of src (an SB tile, or nil: nothing copied) of class cls in view tv with an inert index; nil with no class.
function Salon.make_tile(cls,tv,src,index)
    cls=U.valid(cls)
    if not cls then return nil end
    local t=U.valid(StaticConstructObject(cls,tv))
    if not t then return nil end
    if src then
        for _,k in ipairs(Salon.PROPS) do
            local v=src[k]
            if v~=nil then pcall(function() t[k]=v end) end
        end
    end
    t.Index=index
    t.ItemAlias=FName('None')
    t.Equiped=false
    t.Purchased=true
    -- No red dot and no add-goods play: SB's worn tile 0 reads RedDotState 2, bAddedByFriendShipLevelUp and
    -- bNeedPlayAddGoods false [V P4 log P16 item 0 props].
    t.RedDotState=2
    pcall(function() t.bAddedByFriendShipLevelUp=false; t.bNeedPlayAddGoods=false end)
    return t
end

function Salon.new(o)
    local log=o.log
    local find=o.find or Salon.find
    local icon=o.icon or function() return nil end
    local cls=nil -- SB's tile class, kept for the session.
    local vname=nil -- The view's full name at the last tick.
    local kept,filled={},false
    local up,said=false,false
    local told={} -- Lines said once a Lua load: why no tile went in.
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local last_hover,last_sel,by_mouse=nil,nil,false
    local detail=Detail.new()
    local sb_name=nil -- The ItemName of the SB tile the cursor was on last.
    local title=nil -- {w, full}: the detail panel's TextBlock that showed sb_name.
    local looked=false -- The walk for it ran in this view.

    local grid=nil -- {w, full}: the grid the last find gave.
    local function view()
        local g=U.valid(find())
        grid=g and {w=g,full=full(g)} or nil
        return g and U.valid(g.TileView_ItemList)
    end
    local function split(tv)
        local sb,mine={},{}
        local i=0
        U.each(tv:GetListItems(),function(_,x)
            i=i+1
            x=U.valid(x)
            if x then if ours(x) then mine[#mine+1]={o=x,i=i} else sb[#sb+1]={o=x,i=i} end end
        end)
        return sb,mine
    end
    local function live_view(tv)
        tv=U.valid(tv)
        if tv and full(tv)==vname then return tv end
    end
    local current=nil -- The view read at the last tick.
    local function intact(sb,mine)
        if not filled or #mine~=#kept then return false end
        local last_sb=sb[#sb] and sb[#sb].i or 0
        for k,m in ipairs(mine) do
            if m.i<last_sb or full(m.o)~=kept[k].full then return false end
        end
        return true
    end
    local function fill(tv,sb,mine)
        for _,m in ipairs(mine) do tv:RemoveItem(m.o) end
        kept,filled={},false
        local src=sb[1] and sb[1].o
        cls=src and U.valid(src:GetClass()) or U.valid(cls)
        if not cls then
            if not said then said=true; log('salon: no tile class yet') end
            return
        end
        local owned,top={},-1
        for _,s in ipairs(sb) do
            local a=U.text(s.o.ItemAlias); if a then owned[a]=true end -- nil: not read.
            top=math.max(top,tonumber(s.o.Index) or -1)
        end
        local base=math.max(top+1000,Salon.BASE)
        local rows=o.rows(owned) or {}
        if #rows==0 then once('salon: no hair row to add') end
        for _,row in ipairs(rows) do
            local t=Salon.make_tile(cls,tv,src,base+#kept)
            if t then
                t.ItemName=FText(row.text or '')
                t.IconAssetPath=icon(row) or t.IconAssetPath
                tv:AddItem(t)
                kept[#kept+1]={o=t,full=full(t),row=row}
            else once('salon: a tile was not made') end
        end
        filled=true
        log('salon: '..#kept.." tiles added after SB's "..#sb)
    end

    -- The TextBlock under tv's salon master that shows text, or nil (one FindAllOf walk, one line).
    local function find_title(tv,text)
        local master=full(tv):match('(WB_HairSalon_Master_C_%d+)')
        local got=nil
        if master then
            U.each(FindAllOf and FindAllOf('TextBlock') or {},function(_,w)
                w=U.valid(w)
                if not got and w and full(w):find(master,1,true) and U.text(w:GetText())==text then
                    got={w=w,full=full(w)}
                end
            end)
        end
        log('salon: the detail name '..(got and 'found' or 'not found under '..tostring(master)))
        return got
    end
    local self={}
    -- Salon up: our tiles added when missing, our tile's text in the detail panel. Salon down: forget.
    function self.tick()
        -- While the closet's page hides the grid, find sees no visible grid: the live view stays.
        local tv=up and o.hiding and o.hiding() and live_view(current) or view()
        if not tv then self.forget(); return end
        up,current=true,tv
        if full(tv)~=vname then kept,filled,vname,title,looked=({}),false,full(tv),nil,false; detail.forget() end
        local sb,mine=split(tv)
        if not intact(sb,mine) then fill(tv,sb,mine) end
        local row,item=self.hovered()
        if not row then
            detail.give_back()
            if item then sb_name=U.text(item.ItemName) end
            return
        end
        if not (title and U.valid(title.w) and full(title.w)==title.full) then
            title=nil
            if sb_name and not looked then looked=true; title=find_title(tv,sb_name) end
        end
        if title then detail.put({title.w},{row.text or ''}) end
    end
    function self.shown() return up end
    -- The WB_HairSalon_Master_C that holds the live grid (the first outer of its view with that class), or nil: the
    -- closet's pages show in it while SB has no pause menu [V P4 log 15:09:49.974: no master while the salon shows].
    function self.master()
        local x=up and live_view(current)
        for _=1,8 do
            local ok,up_=pcall(function() return x:GetOuter() end)
            x=ok and U.valid(up_) or nil
            if not x then return nil end
            if full(x):find('^WB_HairSalon_Master_C ') then return x end
        end
        return nil
    end
    -- The live grid WB_HairSalonGridList_C while the salon is up, or nil (the closet's page hides it).
    function self.grid()
        local g=up and grid and U.valid(grid.w)
        if g and full(g)==grid.full then return g end
    end
    -- Our tile's row under the cursor, or nil and SB's tile there: the mouse's hovered entry while it moved last, else
    -- the selection (HOVER: the mouse moves only the hovered entry, as on SB's lists).
    function self.hovered()
        local tv=up and live_view(current)
        if not tv then return nil end
        local h
        local found,lib=pcall(U.find,ENTRY_LIB) -- U.find keeps it while it lives.
        lib=found and lib or nil
        U.each(tv:GetDisplayedEntryWidgets(),function(_,e)
            e=U.valid(e)
            if lib and e and e:IsHovered() then
                local it=U.valid(lib:GetListItemObject(e))
                if it then h=tv:GetIndexForItem(it) end
            end
        end)
        local sel=U.valid(tv:BP_GetSelectedItem())
        local s=sel and tv:GetIndexForItem(sel) or -1
        if h~=last_hover then last_hover=h; if h then by_mouse=true end end
        if s~=last_sel then last_sel=s; by_mouse=false end
        local at=(by_mouse and h) or s
        local sb=split(tv)
        local k=at>=#sb and kept[at-#sb+1]
        if k then return k.row end
        for _,x in ipairs(sb) do if x.i==at+1 then return nil,x.o end end
        return nil
    end
    -- Our tile's row under the selection, or nil on SB's tiles.
    function self.selected()
        local tv=up and live_view(current)
        if not tv then return nil end
        local sel=U.valid(tv:BP_GetSelectedItem())
        local at=sel and tv:GetIndexForItem(sel) or -1
        local sb=split(tv)
        local k=at>=#sb and kept[at-#sb+1]
        return k and k.row or nil
    end
    function self.worn_alias()
        local tv=up and live_view(current)
        if not tv then return nil end
        for _,s in ipairs((split(tv))) do
            if s.o.Equiped==true then return U.text(s.o.ItemAlias) end
        end
    end
    -- prop set to fn(row)==true on each of our tiles that still lives in the live view (the page's worn mark).
    function self.mark(prop,fn)
        if not (up and live_view(current)) then return end
        for _,k in ipairs(kept) do
            local t=U.valid(k.o)
            if t and full(t)==k.full then t[prop]=fn(k.row)==true end
        end
    end
    -- Every kept object dropped, no engine call; the tile class stays.
    function self.forget()
        kept,filled,vname,current,up,grid=({}),false,nil,nil,false,nil
        last_hover,last_sel,by_mouse=nil,nil,false
        title,looked,sb_name=nil,false,nil
        detail.forget()
    end
    -- Our tiles out of the live view, SB's detail text back, then forget.
    function self.stop()
        local tv=up and live_view(current)
        if tv then
            detail.give_back()
            for _,k in ipairs(kept) do
                local t=U.valid(k.o)
                if t and full(t)==k.full then tv:RemoveItem(t) end
            end
        end
        self.forget()
    end
    return self
end

return Salon
