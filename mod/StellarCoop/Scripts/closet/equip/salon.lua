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
-- Salon.new(o) -> {tick, shown, hovered, selected, worn_alias, mark, aim, master, grid, chrome, forget, stop}: see each
-- function.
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
local Fits=require('closet.fits')
local Detail=require('closet.equip.detail')
local Names=require('closet.equip.names')
local Debug=require('closet.debug')
local List=require('closet.equip.list')
local Salon={}

Salon.PROPS={'ItemName','IconAssetPath','Purchased','ItemAlias','Equiped','Index','RedDotState',
    'bAddedByFriendShipLevelUp','bNeedPlayAddGoods','bIsEnableSelect'} -- [V P4 log P16]
Salon.BASE=1000 -- SALON_INDEX: our tiles' Index is at least this (SB's are 0..21) [V P4 log].
-- Tiles a fill adds a step (perf round 3, run17: the salon's open took 73 ms in one pass). The page steps a running
-- fill each frame (filling, step). math.huge: the whole fill in one step (tests of the result).
Salon.CHUNK=8
-- Review of 94dc11b5 (8 tiles at about 1.9 ms each is about 15 ms): a step also ends once its tiles took BUDGET s by
-- Salon.clock; at least one tile a step.
Salon.BUDGET=0.004
Salon.clock=os.clock
Salon.GRID='WB_HairSalonGridList_C' -- [V P4 log P16]
Salon.INDICATOR='WB_Common_Indicator_C' -- The hint bar; its IndicatorType read in the probe [V P4 log SALON_UP].
-- [V P4 log SALON_UP] HairSalon and HairSalon_Back, kept lower case: an FName's text is its name entry's first spelling
-- (closet/equip/page.lua's B37 casing [V Ghidra 26123051: FNamePool store FUN_14293d130 compares without case]).
Salon.UP={hairsalon=true,hairsalon_back=true}
local ENTRY_LIB='/Script/UMG.Default__UserObjectListEntryLibrary' -- GetListItemObject [V P4 log HOVER]

local function full(x) return U.text(x:GetFullName()) end
local function ours(t) return (tonumber(t.Index) or -1)>=Salon.BASE end
-- An object's address, else the value itself (the tests' fakes).
function Salon.id_of(x) local ok,a=pcall(U.address,x); return ok and a or x end
local HIDDEN,SHOWN=1,4 -- ESlateVisibility Collapsed, SelfHitTestInvisible.
Salon.COLOR_GROUP='OL_ColorSlot_Group' -- The swatch row under the description [V Ghidra FUN_141e2b3d0].
Salon.DETAIL='WB_HairSalon_SelectDetail' -- The name, desc and swatch panel [V P5 log 15:37:58].
-- Proven name and desc (game check of eb84151f: RichTextBlock_Item / RichTextBlock_Desc on SelectDetail, text
-- 'Planet Diving Tail'; Text_Name was not in the tree, so custom tiles kept SB's last style).
Salon.ITEM_TITLE,Salon.ITEM_DESC='RichTextBlock_Item','RichTextBlock_Desc'
Salon.TITLE,Salon.DESC='Text_Name','Text_Desc' -- Older guesses, used only if the proven blocks are missing.
Salon.ITEM_NAME='Text_ItemName'
Salon.COLS=5 -- Game check of aae42b6a: the Hair Salon grid is 5 columns (22 SB tiles: four full rows and two).
-- FUN_141e234f0 binds TileView_ItemList on WB_GridList [V Ghidra 30 Nov 2026]. Measuring displayed Y failed in game
-- (up and down moved by one tile).
Salon.HOLD='WB_Common_HoldButton' -- SPACE Apply all [V Ghidra FUN_141e2b3d0].
Salon.COUNT,Salon.NEED='Text_CountValue','Text_NeedValue' -- The swatch index (1/3) [V Ghidra FUN_141e2b3d0].
Salon.GRID_CHILD='WB_GridList' -- The grid widget name under the master [V Ghidra FUN_141e234f0].
Salon.THUMB='Image_Item_Thumb'
Salon.SAY_ENTRIES=15
-- Perf round 5 (run19: the salon open 85 ms, its frames 37 ms; each frame read 61 tiles, 8 outers with full names
-- and the view's full name): s between two full-name checks of the kept view and master inside the salon (their
-- addresses each read), as closet/equip/buttons.lua's Buttons.NAMED.
Salon.NAMED=0.25 -- Drawn entries the one-shot entry lines name: the first three rows of five.
-- Perf round 12 (salon passes 17-27 ms in the game check of 43ebf5e7): SB's tiles' ItemName read for a raw key on a new
-- set of SB's tiles (their count, first or last object), else once a Salon.NAMES s, not at each tick.
Salon.NAMES=0.5
-- Our pack icons sit inside SB's 256x256 tile frame by the transparent pad of their framed PNG (closet/thumbs.lua
-- INSET), never by a render scale: SetRenderScale on the tile's Image (0904b09c) left every custom tile blank (game
-- check of 8498f988).
Salon.ICON,Salon.ITEM='Image_Icon','Image_Item'
-- SB's salon header on WB_HairSalon_Master_C: 'Hair Salon', '// SHOP NAME', '// HAIR STYLES' (salon widget dump, game
-- log 1 Dec 2026). The closet's page hides them while it shows over the salon (closet/equip/page.lua).
-- WB_Shop_Signboard is the user widget that draws the 'Gwen' logo (its Image_Signboard holds
-- /Game/Art/UI/Texture/shop/sign/Sign_Gwen, vis 4, salon widget dump of the game check of 6baae99f). The Image walk
-- below does not enter user widgets, so the logo is named here.
Salon.CHROME={'Text_Header_Title','Text_Header_Title_1','Text_Header_Title_3','WB_Shop_Signboard'}
local IMAGE='/Script/UMG.Image'
local function child(w,name)
    if not w then return nil end
    local x=U.valid(w[name])
    if x then return x end
    local ok,y=pcall(function() return w.GetWidgetFromName and w:GetWidgetFromName(FName(name)) end)
    return ok and U.valid(y) or nil
end

-- A named descendant of w (GetWidgetFromName or a child property), or nil.
local function named(w,name)
    local x=child(w,name)
    if x then return x end
    local ok,tree=pcall(function() return U.valid(w.WidgetTree) end)
    tree=ok and tree or nil
    if tree then
        local y=child(tree,name)
        if y then return y end
    end
end

-- The Image on a salon entry used for the thumbnail [V Image_Item_Thumb 0x145c36248; Image_Icon 0x145c24ec8].
local function thumb(e)
    return named(e,Salon.THUMB) or named(e,Salon.ICON) or named(e,Salon.ITEM)
end

-- The visible salon grid while the hint bar says the salon is up, else nil and why. Two FindAllOf walks; the hint bar
-- is read only while a grid shows. The grid and bar found last are kept: while both live, the grid shows with its
-- TileView_ItemList and the bar shows HairSalon or HairSalon_Back, find answers the grid with no walk.
local kept=nil -- {g, g_full, bar, bar_full}
local function up_of(w)
    local ok,t=pcall(U.text,w.IndicatorType)
    return ok and t or '?'
end
local function still(k)
    local g,b=U.valid(k.g),U.valid(k.bar)
    return g and b and full(g)==k.g_full and full(b)==k.bar_full and g:IsVisible() and U.valid(g.TileView_ItemList)
        and b:IsVisible() and Salon.UP[up_of(b):lower()] and g or nil
end
function Salon.find()
    if kept then
        local ok,g=pcall(still,kept)
        if ok and g then return g end
        kept=nil
    end
    local found,seen=nil,0
    U.each(FindAllOf(Salon.GRID) or {},function(_,g)
        g=U.valid(g)
        if g then seen=seen+1 end
        if not found and g and g:IsVisible() and U.valid(g.TileView_ItemList) then found=g end
    end)
    if not found then return nil,seen..' '..Salon.GRID..' found, none visible with a TileView_ItemList' end
    local up,read=nil,{}
    U.each(FindAllOf(Salon.INDICATOR) or {},function(_,w)
        w=U.valid(w)
        if w and w:IsVisible() then
            local t=up_of(w)
            read[#read+1]=t
            if not up and Salon.UP[t:lower()] then up=w end
        end
    end)
    if not up then
        return nil,'a salon grid shows but the hint bar reads '..(#read>0 and table.concat(read,',') or 'nothing')
    end
    pcall(function() kept={g=found,g_full=full(found),bar=up,bar_full=full(up)} end)
    return found
end

-- SB tile src's PROPS that read as a Lua table (one read of each for a chunk of copies), or nil.
function Salon.props(src)
    if not src then return nil end
    local t={}
    for _,k in ipairs(Salon.PROPS) do
        local ok,v=pcall(function() return src[k] end)
        if ok then t[k]=v end
    end
    return t
end
-- A copy of src (an SB tile, its Salon.props table, or nil: nothing copied) of class cls in view tv with an inert
-- index; nil with no class.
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
    -- The running fill, or nil: {rows, i (the next row), src (SB's first tile), base (our first Index), marks
    -- ({prop=fn} the page set since)}.
    local pend=nil
    local up,said=false,false
    local told={} -- Lines said once a Lua load: why no tile went in.
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local last_hover,last_sel,by_mouse=nil,nil,false
    local detail=Detail.new()
    local names=Names.new({log=log,text=o.text}) -- SB's raw item name keys -> words (closet/equip/names.lua).
    local entries_sig=nil -- The drawn entries' addresses (a number) at the last words pass.
    local thumbs_key=nil -- The drawn entries', their items' and the selection's addresses at the last thumb fit.
    local sb_name=nil -- The ItemName of the SB tile the cursor was on last.
    local title=nil -- {w, full}: the detail panel's TextBlock for the style name.
    local desc=nil -- {w, full}: the detail panel's description TextBlock.
    local looked=false -- The walk for it ran in this view.
    local color_vis=nil -- OL_ColorSlot_Group visibility before we hid it.
    local stepped_at=nil -- The selected index at the last tick or our last step (note 27).
    local said_thumb=false -- One line of the SB frame size vs a pack brush (note 15).
    local said_cols=false -- One line of how many tiles share the first visible row's Y.
    local dumped={} -- Widget-tree dumps already said this Lua load (the salon, the colour page).
    local aimed,marked=false,false -- aim moved the cursor in this view; aim marked the tiles of this fill.
    local gone=nil -- The ItemAlias of SB's tile whose Equiped badge aim took off.
    -- lit: the ItemAlias of SB's tile aim marked Equiped for the worn stock hair (nil: none, or SB's own badge was on
    -- it); lit_fit: the hair fit it marked SB's tiles for in this fill.
    local lit,lit_fit=nil,nil
    local say_images -- (sb_img, our_img): the one-shot line of both tile Images, defined below.

    local grid=nil -- {w, full}: the grid the last find gave.
    local function view()
        local g=U.valid(find())
        grid=g and {w=g,full=full(g)} or nil
        return g and U.valid(g.TileView_ItemList)
    end
    -- Perf round 12 (salon passes 17-27 ms in the game check of 43ebf5e7): a read that finds the same tiles at the same
    -- places as the last one (by address: the view holds them) keeps its tables, no tile table made.
    local last={} -- {tv, xs (the addresses in order), sb, mine}
    local function split(tv)
        local xs={}
        U.each(tv:GetListItems(),function(_,x) xs[#xs+1]=U.valid(x) or false end)
        local tv_at=Salon.id_of(tv)
        if last.tv==tv_at and #last.xs==#xs then
            local same=true
            for i,x in ipairs(xs) do if (x and Salon.id_of(x) or false)~=last.xs[i] then same=false; break end end
            if same then
                if #xs>0 then once('salon: tiles unchanged since the last read: their tables kept (perf round 12)') end
                return last.sb,last.mine
            end
        end
        local sb,mine,ats={},{},{}
        for i,x in ipairs(xs) do
            ats[i]=x and Salon.id_of(x) or false
            if x then if ours(x) then mine[#mine+1]={o=x,i=i} else sb[#sb+1]={o=x,i=i} end end
        end
        last={tv=tv_at,xs=ats,sb=sb,mine=mine}
        return sb,mine
    end
    -- The view still the one read (vname): its address each call, its full name once a Salon.NAMED s (perf round 5).
    local v_at,v_named=nil,-math.huge
    local function address(x) local ok,a=pcall(U.address,x); return ok and a or nil end
    -- An object's address, else the value itself (the tests' fakes).
    local function id_of(x) return address(x) or x end
    local function live_view(tv)
        tv=U.valid(tv)
        if not tv then return nil end
        local at,now=address(tv),Salon.clock()
        if at~=nil and at==v_at and now<v_named+Salon.NAMED then return tv end
        if full(tv)==vname then v_at,v_named=at,now; return tv end
        v_at=nil
    end
    -- SB's tiles at the last tick's read (split): the selection and the hover index into them with no read of the
    -- 61 tiles a frame (perf round 5).
    local sb_seen={}
    local current=nil -- The view read at the last tick.
    local nk={till=-math.huge} -- Perf round 12: SB's tiles at the last names read {n, first, last (addresses), till}.
    local function intact(sb,mine)
        if not (filled or pend) or #mine~=#kept then return false end
        local last_sb=sb[#sb] and sb[#sb].i or 0
        for k,m in ipairs(mine) do
            -- Perf round 12: by address (the view holds our tiles: never freed), no full name a tile a tick.
            if m.i<last_sb or id_of(m.o)~=kept[k].at then return false end
        end
        return true
    end
    -- Up to Salon.CHUNK tiles (and Salon.BUDGET s) of the running fill into tv (SB's tile's props read once a step); one line at its end.
    local function step_fill(tv)
        local p=pend
        local src=p.src and U.valid(p.src)
        local props=src and Salon.props(src)
        local t0=Salon.clock()
        for k=1,Salon.CHUNK do
            if k>1 and Salon.clock()-t0>=Salon.BUDGET then break end
            local row=p.rows[p.i]
            if not row then break end
            p.i=p.i+1
            local t=Salon.make_tile(cls,tv,props,p.base+#kept)
            if t then
                t.ItemName=FText(row.text or '')
                t.IconAssetPath=icon(row) or t.IconAssetPath
                for prop,fn in pairs(p.marks) do t[prop]=fn(row)==true end
                tv:AddItem(t)
                kept[#kept+1]={o=t,full=full(t),at=id_of(t),row=row}
            else once('salon: a tile was not made') end
        end
        if p.i<=#p.rows then return end
        pend,filled=nil,true
        log('salon: '..#kept.." tiles added after SB's "..p.sb)
    end
    local function fill(tv,sb,mine)
        for _,m in ipairs(mine) do tv:RemoveItem(m.o) end
        kept,filled,pend={},false,nil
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
        marked,lit_fit=false,nil
        local rows=o.rows(owned) or {}
        if #rows==0 then once('salon: no hair row to add') end
        pend={rows=rows,i=1,src=src,base=math.max(top+1000,Salon.BASE),marks={},sb=#sb}
        step_fill(tv)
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
    -- TextBlocks under the salon master whose full names hold a key of names, not a tile, grid entry or
    -- Text_Name_material (the dye label) [V Ghidra FUN_141e2b3d0]. One FindAllOf walk. missing: names still sought.
    local function find_named_blocks(tv,master,missing)
        local tag=full(tv):match('(WB_HairSalon_Master_C_%d+)') or (master and full(master):match('(WB_HairSalon_Master_C_%d+)'))
        if not tag then return {} end
        local got={}
        local function take(cls)
            U.each(FindAllOf and FindAllOf(cls) or {},function(_,w)
                w=U.valid(w)
                if not w then return end
                local n=full(w)
                if not n:find(tag,1,true) then return end
                if n:find('TileView_ItemList',1,true) or n:find('GridList',1,true) then return end
                if n:find('Text_Name_material',1,true) then return end
                for name in pairs(missing) do
                    if not got[name] and (n:find('.'..name,1,true) or n:sub(-#name)==name) then
                        got[name]=w
                    end
                end
            end)
        end
        take('RichTextBlock')
        take('TextBlock')
        return got
    end
    -- One walk of WB_HairSalon_Master_C (name, class, visibility, its text). Once when the salon first shows,
    -- once when the colour page opens. The overlap targets were not the widgets a hide covered (game check of
    -- 7fa3a457: the grid stayed hidden; 'Poppin' Twin Tails' and the swatches still showed through).
    local function dump_tree(root, why)
        if not (root and Debug.on) or dumped[why] then return end -- coop closet debug
        dumped[why]=true
        local n=0
        local function one(w)
            w=U.valid(w)
            if not w or n>=240 then return end
            n=n+1
            local vis,shown,cls,txt
            pcall(function() vis=w:GetVisibility() end)
            pcall(function() shown=w:IsVisible() end)
            pcall(function()
                local c=w:GetClass()
                cls=c and (c.GetName and U.text(c:GetName()) or U.text(c:GetFName()))
            end)
            pcall(function() if w.GetText then txt=U.text(w:GetText()) end end)
            local res
            pcall(function() res=full(U.valid(w.Brush.ResourceObject)) end)
            log('salon: widget '..why..' '..full(w)..' class '..tostring(cls)
                ..' vis '..tostring(vis)..(shown and ' shown' or ' hidden')
                ..(txt and txt~='' and (' text '..txt) or '')..(res and (' resource '..res) or ''))
            -- The grid and SelectDetail trees filled the 240 cap in the game check of 8ed5d184: named, not walked.
            local nm=U.text(w:GetFName())
            if nm==Salon.DETAIL or nm==Salon.GRID_CHILD then return end
            pcall(function()
                local tree=w.WidgetTree
                if tree and U.valid(tree.RootWidget) then one(tree.RootWidget) end
            end)
            pcall(function()
                local c=w:GetChildrenCount()
                if type(c)=='number' then for i=0,c-1 do one(w:GetChildAt(i)) end end
            end)
        end
        one(root)
        log('salon: widget dump '..why..' '..n..' widget(s)')
    end
    -- One line a Lua load of SB's tile Image beside ours (game check of 8498f988: our tiles drew blank): the values
    -- that size an icon in SB's frame, read, never guessed.
    local said_images,said_swap,said_rebrush=false,false,false
    local function image_line(img)
        local bits={}
        local function add(k,f)
            local ok,v=pcall(f)
            bits[#bits+1]=k..' '..(ok and tostring(v) or '?')
        end
        add('name',function() return U.text(img:GetFName()) end)
        add('size',function() local z=img.Brush.ImageSize return z.X..'x'..z.Y end)
        add('drawas',function() return img.Brush.DrawAs end)
        add('resource',function() return full(U.valid(img.Brush.ResourceObject)) end)
        add('vis',function() return img:GetVisibility() end)
        add('shown',function() return img:IsVisible() end)
        add('opacity',function() return img:GetRenderOpacity() end)
        add('scale',function() local z=img.RenderTransform.Scale return z.X..'x'..z.Y end)
        add('tint',function() local c=img.Brush.TintColor.SpecifiedColor return c.R..','..c.G..','..c.B..','..c.A end)
        return table.concat(bits,', ')
    end
    function say_images(sb_img,our_img)
        if said_images then return end
        said_images=true
        log("salon: SB's tile image: "..image_line(sb_img))
        log('salon: our tile image: '..image_line(our_img))
    end
    -- One-shot diagnostic (game check of 6baae99f: a gap at row 2 column 1 of the salon grid): once a Lua load after
    -- the fill, one line per drawn entry (the first Salon.SAY_ENTRIES): its list index, the tile's alias, Index,
    -- Equiped, name and icon path, the entry's visibility and its icon Image. It names the tile drawn blank.
    local said_entries=false
    local function say_entries(tv)
        if said_entries or not filled then return end
        local found,lib=pcall(U.find,ENTRY_LIB)
        if not (found and lib) then return end
        local n=0
        U.each(tv:GetDisplayedEntryWidgets() or {},function(_,e)
            e=U.valid(e)
            if not e or n>=Salon.SAY_ENTRIES then return end
            n=n+1
            local bits={}
            local function add(k,f)
                local ok,v=pcall(f)
                bits[#bits+1]=k..' '..(ok and tostring(v) or '?')
            end
            local it=U.valid(lib:GetListItemObject(e))
            add('at',function() return tv:GetIndexForItem(it) end)
            add('ours',function() return ours(it) end)
            add('alias',function() return U.text(it.ItemAlias) end)
            add('index',function() return it.Index end)
            add('equiped',function() return it.Equiped end)
            add('name',function() return U.text(it.ItemName) end)
            add('icon path',function() return U.text(it.IconAssetPath) end)
            add('entry vis',function() return e:GetVisibility() end)
            add('opacity',function() return e:GetRenderOpacity() end)
            local img=thumb(e)
            bits[#bits+1]=img and image_line(img) or 'no icon Image'
            log('salon: entry '..n..': '..table.concat(bits,', '))
        end)
        if n>0 then said_entries=true end
    end
    local self={}
    -- Salon up: our tiles added when missing, our tile's text in the detail panel. Salon down: forget.
    -- Perf round 16 (run34: salon 0.1 KB a pass idle on the top screen): forget made six tables at each list read
    -- with no salon. It runs once a salon goes; forgot says it ran and no view came since.
    local forgot,said_forgot=false,false
    function self.tick()
        -- While the closet's page hides the grid, find sees no visible grid: the live view stays.
        local tv=up and o.hiding and o.hiding() and live_view(current) or view()
        if not tv then
            if not forgot then self.forget()
            elseif not said_forgot then
                said_forgot=true
                log('salon: its state forgotten once when it goes, no tables made at reads with none (perf round 16)')
            end
            return
        end
        forgot=false
        up,current=true,tv
        local master=self.master()
        if master then
            dump_tree(master,'salon')
            if o.hiding and o.hiding() then dump_tree(master,'colour') end
        end
        if full(tv)~=vname then kept,filled,vname,title,desc,looked,aimed,pend=({}),false,full(tv),nil,nil,false,false,nil; detail.forget() end
        local sb,mine=split(tv)
        sb_seen=sb
        if not intact(sb,mine) then fill(tv,sb,mine) elseif pend then step_fill(tv) end
        -- SB's tiles whose ItemName reads a raw key get its words (the drawn entries again); a drawn entry that kept
        -- a key gets them on its own text block, once a set of drawn entries.
        local renamed=false
        local now=Salon.clock()
        local first,last=sb[1] and id_of(sb[1].o),sb[#sb] and id_of(sb[#sb].o)
        if #sb~=nk.n or first~=nk.first or last~=nk.last or now>=nk.till then
            nk.n,nk.first,nk.last,nk.till=#sb,first,last,now+Salon.NAMES
            for _,x in ipairs(sb) do if names.item(x.o) then renamed=true end end
        elseif #sb>0 and not nk.said then -- One line once a read of SB's tiles rested.
            nk.said=true
            log("salon: SB's tile names read on a new set of tiles or once a Salon.NAMES s (perf round 12)")
        end
        if renamed then pcall(function() tv:RegenerateAllEntries() end) end
        -- Perf round 5: one read of the drawn entries a tick, each with its item, by address (no full name): the words
        -- pass when the entries changed, the thumb fit below when an entry, its item or the selection changed.
        local found_lib,lib=pcall(U.find,ENTRY_LIB)
        lib=found_lib and lib or nil
        local shown,e_sig,i_sig={},0,0
        pcall(function()
            U.each(tv:GetDisplayedEntryWidgets() or {},function(_,e)
                e=U.valid(e)
                if not e then return end
                local it=lib and U.valid(lib:GetListItemObject(e))
                shown[#shown+1]={e=e,it=it}
                local a,b=address(e) or 0,it and address(it) or 0
                e_sig=(e_sig*31+a)%4294967296
                i_sig=(i_sig*31+b)%4294967296
            end)
        end)
        local sel_now=U.valid(tv:BP_GetSelectedItem())
        local s_at=sel_now and address(sel_now) or 0
        if e_sig~=entries_sig or renamed then
            entries_sig=e_sig
            for _,x in ipairs(shown) do pcall(names.tree,x.e) end
        end
        -- Fit our tile icons to SB's framed thumbnail size. Pack images can be larger than the frame (game check
        -- of eb84151f: custom thumbs still overflowed). SetSize on the slot made entries wider and wrapped at four
        -- (7fa3a457). SetBrushFromTexture(..., false) keeps the texture from matching its own size; ImageSize is
        -- set to the SB frame. The slot size is left alone.
        local fit_key=(i_sig*31+e_sig+s_at)%4294967296
        if fit_key~=thumbs_key or renamed then thumbs_key=fit_key; pcall(function()
            if not lib then return end
            local src
            local ours_imgs={}
            for _,x in ipairs(shown) do
                local img=x.it and thumb(x.e)
                if img then
                    if ours(x.it) then ours_imgs[#ours_imgs+1]=img
                    elseif not src then src=img end
                end
            end
            if src and ours_imgs[1] then say_images(src,ours_imgs[1]) end
            if not src then return end
            local ok,sz=pcall(function() return src.Brush and src.Brush.ImageSize or src.ImageSize end)
            if not (ok and sz and sz.X) then
                ok,sz=pcall(function() return src:GetDesiredSize() end)
            end
            if not (ok and sz and sz.X and sz.X>0) then return end
            if not said_thumb then
                said_thumb=true
                local ours_sz
                pcall(function()
                    local b=ours_imgs[1] and ours_imgs[1].Brush
                    ours_sz=b and b.ImageSize
                end)
                log('salon: thumb frame '..tostring(sz.X)..'x'..tostring(sz.Y)
                    ..(ours_sz and (' pack brush '..tostring(ours_sz.X)..'x'..tostring(ours_sz.Y)) or '')
                    ..', '..#ours_imgs..' custom')
            end
            for _,img in ipairs(ours_imgs) do
                pcall(function()
                    local tex=img.Brush and U.valid(img.Brush.ResourceObject)
                    if tex and img.SetBrushFromTexture then img:SetBrushFromTexture(tex,false) end
                    if img.SetBrushSize then img:SetBrushSize(sz) end
                    if img.Brush and img.Brush.ImageSize then img.Brush.ImageSize=sz end
                end)
            end
        end) end
        pcall(say_entries,tv)
        local row,item=self.hovered()
        local sel=sel_now
        stepped_at=sel and tv:GetIndexForItem(sel) or stepped_at
        -- SB's colour preset row (OL_ColorSlot_Group: 1, four swatches, 3) is hidden on our custom tiles; given back on
        -- SB's. It is bound on the SelectDetail [V Ghidra FUN_141e2b3d0], a user widget whose tree the master's
        -- GetWidgetFromName does not reach (game check 1 Dec 2026: the row still showed on our tiles).
        local box=self.detail()
        local colors=(box and named(box,Salon.COLOR_GROUP)) or (master and child(master,Salon.COLOR_GROUP))
        if colors then
            if row then
                if color_vis==nil then color_vis=colors:GetVisibility() end
                if colors:GetVisibility()~=HIDDEN then colors:SetVisibility(HIDDEN) end
            elseif color_vis~=nil then
                colors:SetVisibility(color_vis)
            end
        end
        if not row then
            detail.give_back()
            if item then sb_name=U.text(item.ItemName) end
            -- SB's own tile: its detail title gets words for a raw key.
            names.block(box and named(box,Salon.ITEM_TITLE))
            return
        end
        -- Proven detail widgets on WB_HairSalon_SelectDetail: RichTextBlock_Item and RichTextBlock_Desc
        -- [V P5 log 15:37:58]. GetWidgetFromName on the master may miss a child UserWidget's tree, so the
        -- SelectDetail is asked first. Older Text_Name / Text_Desc / Text_ItemName guesses are last. Never match
        -- a block only by the last SB ItemName: that locked onto a tile label (game check of aae42b6a).
        local live_title=title and U.valid(title.w) and full(title.w)==title.full
        local live_desc=desc and U.valid(desc.w) and full(desc.w)==desc.full
        local panel=master and (named(master,Salon.DETAIL) or child(master,Salon.DETAIL))
        local function first_named(host,names)
            if not host then return nil end
            for _,n in ipairs(names) do
                local w=named(host,n)
                if w then return w end
            end
        end
        local name_w=first_named(panel,{Salon.ITEM_TITLE}) or first_named(master,{Salon.ITEM_TITLE,Salon.ITEM_NAME,Salon.TITLE})
        local desc_w=first_named(panel,{Salon.ITEM_DESC}) or first_named(master,{Salon.ITEM_DESC,Salon.DESC})
        if not looked and ((not name_w and not live_title) or (not desc_w and not live_desc)) then
            looked=true
            local miss={}
            if not name_w and not live_title then
                miss[Salon.ITEM_TITLE]=true; miss[Salon.ITEM_NAME]=true; miss[Salon.TITLE]=true
            end
            if not desc_w and not live_desc then miss[Salon.ITEM_DESC]=true; miss[Salon.DESC]=true end
            local found=find_named_blocks(tv,master,miss)
            name_w=name_w or found[Salon.ITEM_TITLE] or found[Salon.ITEM_NAME] or found[Salon.TITLE]
            desc_w=desc_w or found[Salon.ITEM_DESC] or found[Salon.DESC]
            if name_w then log('salon: the detail name found on '..full(name_w)) end
        end
        if name_w then
            title={w=name_w,full=full(name_w)}
        elseif not live_title then
            title=nil
        end
        if desc_w then
            desc={w=desc_w,full=full(desc_w)}
        elseif not live_desc then
            desc=nil
        end
        if desc then desc_w=desc.w end
        if title then
            local f=row.fit and require('closet.fits').get(row.fit)
            local line=row.line or (f and Fits.pack_line(f,row.fit)) or ''
            if desc_w then detail.put({title.w,desc_w},{row.text or '',line})
            else detail.put({title.w},{row.text or ''}) end
        end
    end
    -- Scroll the selected tile into view (note 31). BP_SetSelectedItem alone left the grid static after 8059b19a
    -- when the highlight moved past the three visible rows. A UE4SS UFunction is userdata (never a Lua function), so
    -- each call runs in a pcall: a missing name is a TrivialObject that raises when called. Scroll only:
    -- UListView.ScrollIndexIntoView(int32) [V Ghidra exec 0x143d4b0d0] and BP_ScrollItemIntoView(UObject*)
    -- [V exec 0x143d4a730] set the Slate list's item to scroll to. NavigateToIndex, SetSelectedIndex and
    -- BP_NavigateToItem navigate or select: never called here (a second step on one press).
    local said_scroll
    local function scroll_into_view(tv,index,item)
        if not tv or index==nil then return end
        local said
        local ok,err=pcall(function() tv:ScrollIndexIntoView(index) end)
        if ok then said='ScrollIndexIntoView ok'
        elseif item and pcall(function() tv:BP_ScrollItemIntoView(item) end) then said='BP_ScrollItemIntoView ok'
        else said='failed: '..tostring(err) end
        if said~=said_scroll then said_scroll=said; log('salon: scroll into view '..said) end
    end
    -- Move the grid selection by one tile (left/right) or one row (up/down). The Hair Salon's Colour & options key
    -- is no longer Right, so the arrows can walk the grid. The UE4SS bind does not always swallow the key: SB may
    -- already have moved the selection (game check of 7fa3a457: some Right presses advanced two tiles). When the
    -- index already differs from the last tick, this press is left to SB. No wrap. Returns true when the salon is
    -- up (the bind is ours).
    function self.step(word)
        local tv=up and live_view(current)
        if not tv then return false end
        local sel=U.valid(tv:BP_GetSelectedItem())
        local at=sel and tv:GetIndexForItem(sel) or -1
        if at<0 then return true end
        if stepped_at~=nil and at~=stepped_at then
            scroll_into_view(tv,at,sel)
            stepped_at=at
            return true
        end
        local items={}
        U.each(tv:GetListItems(),function(_,x) x=U.valid(x); if x then items[#items+1]=x end end)
        local n=#items
        local cols=Salon.COLS
        -- Visible tiles that share the first tile's Y can refine the column count; the fallback is COLS (5), never 1.
        local first_y,row_n=nil,0
        U.each(tv:GetDisplayedEntryWidgets() or {},function(_,e)
            e=U.valid(e)
            if not e then return end
            local y
            local ok,pos=pcall(function()
                local slot=e.Slot
                if slot and slot.GetPosition then return slot:GetPosition().Y end
                if e.GetRenderTransform then return e:GetRenderTransform().Translation.Y end
            end)
            if ok then y=pos end
            if y~=nil then
                if first_y==nil then first_y,row_n=y,1
                elseif y==first_y then row_n=row_n+1 end
            end
        end)
        if row_n>1 then cols=row_n end
        if not said_cols and row_n>0 then
            said_cols=true
            log('salon: a visible row has '..row_n..' tile(s), walk uses '..cols)
        end
        local nxt=at
        if word=='right' then nxt=at+1
        elseif word=='left' then nxt=at-1
        elseif word=='down' then nxt=at+cols
        elseif word=='up' then nxt=at-cols
        else return false end
        if nxt>=0 and nxt<n then
            tv:BP_SetSelectedItem(items[nxt+1])
            stepped_at=nxt
            scroll_into_view(tv,nxt,items[nxt+1])
        else stepped_at=at end
        return true
    end
    function self.shown() return up end
    -- A fill runs (closet/equip/page.lua steps it each frame); fill_step adds its next chunk to the live view.
    function self.filling() return pend~=nil end
    function self.fill_step()
        local tv=pend and up and live_view(current)
        if tv then step_fill(tv) end
    end
    -- A fit's icon framed after its tile went in (closet/equip/icons.lua's frame_next): the tile's IconAssetPath set
    -- to path (an entry made later reads it), the shown entry's thumb given tex. Returns how many tiles took it.
    -- B39: any other Image of the entry that still drew the tile's old icon takes tex too (List.rebrush).
    function self.reicon(fit,path,tex)
        local fulls,n={},0
        for _,k in ipairs(kept) do
            if k.row and k.row.fit==fit and U.valid(k.o) then
                local ok,was=pcall(function() return U.text(k.o.IconAssetPath) end)
                pcall(function() k.o.IconAssetPath=path end)
                fulls[k.full],n=ok and was or true,n+1
            end
        end
        local tv=n>0 and tex and live_view(current)
        if not tv then return n end
        pcall(function()
            local lib=U.find(ENTRY_LIB)
            U.each(tv:GetDisplayedEntryWidgets() or {},function(_,e)
                e=U.valid(e)
                local it=e and U.valid(lib:GetListItemObject(e))
                local old=it and fulls[full(it)]
                local img=old and thumb(e)
                if img then
                    img:SetBrushFromTexture(tex,false)
                    -- One line a Lua load (game check of 8ed5d184: blank tiles after the swap): the brush it drew.
                    if not said_swap then
                        said_swap=true
                        log('salon: tile brush after the framed icon of '..fit..': '..image_line(img))
                    end
                end
                if type(old)=='string' and List.rebrush(e,old,tex)>0 and not said_rebrush then
                    said_rebrush=true
                    log('salon: another Image of the tile of '..fit..' drew the old icon: given the new one (B39)')
                end
            end)
        end)
        return n
    end
    -- The WB_HairSalon_Master_C that holds the live grid (the first outer of its view with that class), or nil: the
    -- closet's pages show in it while SB has no pause menu [V P4 log 15:09:49.974: no master while the salon shows].
    -- Perf round 5: the master found is kept by its address for the view (Salon.NAMED: its full name checked again).
    local m_kept={}
    function self.master()
        local x=up and live_view(current)
        if not x then return nil end
        local k=m_kept
        local mw=k.view==vname and k.w and U.valid(k.w)
        if mw then
            local at,now=address(mw),Salon.clock()
            if at~=nil and at==k.at and now<k.named+Salon.NAMED then return mw end
            if full(mw)==k.full then k.at,k.named=at,now; return mw end
        end
        m_kept={}
        for _=1,8 do
            local ok,up_=pcall(function() return x:GetOuter() end)
            x=ok and U.valid(up_) or nil
            if not x then return nil end
            local f=full(x)
            if f:find('^WB_HairSalon_Master_C ') then
                m_kept={w=x,full=f,at=address(x),named=Salon.clock(),view=vname}
                return x
            end
        end
        return nil
    end
    -- The live grid WB_HairSalonGridList_C while the salon is up, or nil (the closet's page hides it).
    function self.grid()
        local g=up and grid and U.valid(grid.w)
        if g and full(g)==grid.full then return g end
    end
    -- The SelectDetail panel (name, desc, swatches) on the live master, or nil.
    function self.detail()
        local m=self.master()
        return m and (named(m,Salon.DETAIL) or child(m,Salon.DETAIL))
    end
    -- SB's salon header widgets (Salon.CHROME) on the live master that resolve.
    -- Then every drawn Image of the master's canvas outside the grid and SelectDetail (the 'Gwen' logo drew over the
    -- colour page in the game check of 8ed5d184; its name was past the dump's cap): a Collapsed (1) or Hidden (2)
    -- widget and its children are left out. Their names are said once a Lua load.
    local said_chrome=false
    function self.chrome()
        local m=self.master()
        local out={}
        for _,name in ipairs(m and Salon.CHROME or {}) do out[#out+1]=named(m,name) end
        local root=m and U.valid((function() local ok,t=pcall(function() return m.WidgetTree end) return ok and t end)())
        root=root and U.valid(root.RootWidget)
        local img=U.find(IMAGE)
        local names={}
        local function go(w,depth)
            w=U.valid(w)
            if not w or depth>12 then return end
            local n=U.text(w:GetFName())
            if n==Salon.DETAIL or n==Salon.GRID_CHILD then return end
            local ok,vis=pcall(function() return tonumber(w:GetVisibility()) end)
            if ok and (vis==1 or vis==2) then return end
            if w:IsA(img) then out[#out+1]=w; names[#names+1]=n end
            local c=0
            pcall(function() c=tonumber(w:GetChildrenCount()) or 0 end)
            for i=0,c-1 do go(w:GetChildAt(i),depth+1) end
        end
        if root then go(root,0) end
        if #names>0 and not said_chrome then
            said_chrome=true
            log('salon: chrome Images hidden under the colour page: '..table.concat(names,', '))
        end
        return out
    end
    -- Our tile's row under the cursor, or nil and SB's tile there, then its engine index (the page's hover rest): the
    -- mouse's hovered entry while it moved last, else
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
        local sb=sb_seen
        local k=at>=#sb and kept[at-#sb+1]
        if k then return k.row,nil,at end
        for _,x in ipairs(sb) do if x.i==at+1 then return nil,x.o,at end end
        return nil,nil,at
    end
    -- Our tile's row under the selection, or nil on SB's tiles.
    function self.selected()
        local tv=up and live_view(current)
        if not tv then return nil end
        local sel=U.valid(tv:BP_GetSelectedItem())
        local at=sel and tv:GetIndexForItem(sel) or -1
        local n=#sb_seen -- SB's tiles at the last tick (perf round 5: no read of every tile a frame).
        local k=at>=n and kept[at-n+1]
        return k and k.row or nil
    end
    -- The ItemAlias of SB's tile marked Equiped, or nil. aim's mark for a stock hair (lit) is no SB equip: skipped.
    function self.worn_alias()
        local tv=up and live_view(current)
        if not tv then return nil end
        for _,s in ipairs((split(tv))) do
            if s.o.Equiped==true then
                local a=U.text(s.o.ItemAlias)
                if a~=lit then return a end
            end
        end
    end
    -- fit is the stock hair of SB's tile alias a: its fit id without 'SB.', or its Alias (closet/equip/rows.lua leaves
    -- that hair out of our tiles while SB's grid holds it).
    local function stock(fit,a)
        return a~=nil and ((fit:gsub('^SB%.',''))==a or (Fits.get(fit) or {}).Alias==a)
    end
    -- Review of 6cf08ef0 (Apply on SB's own tile wore its stock fit and no tile showed E): with no tile of ours for the
    -- worn hair fit, SB's tile of its stock alias is marked Equiped (lit) and SB's other badge goes off as aim takes it
    -- (gone keeps its alias to give back). Once a fit a fill; the drawn entries made again on a change. Display only.
    local function light(tv,sb,fit)
        if lit_fit==fit then return end
        lit_fit=fit
        local hit=false
        for _,x in ipairs(sb) do hit=hit or stock(fit,U.text(x.o.ItemAlias)) end
        local was,changed=lit,false
        lit=nil
        for _,x in ipairs(sb) do
            local a=U.text(x.o.ItemAlias)
            if hit and stock(fit,a) then
                if x.o.Equiped~=true or a==was then lit=a end
                if x.o.Equiped~=true then x.o.Equiped=true; changed=true end
            elseif x.o.Equiped==true and (a==was or hit and (gone==nil or a==gone)) then
                if a~=was then gone=a end
                x.o.Equiped=false; changed=true
            end
        end
        if changed then
            once("salon: SB's tile of the worn stock hair marked worn, SB's other badge off (display only)")
            pcall(function() tv:RegenerateAllEntries() end)
        end
    end
    -- The closet hair worn (fit, nil: none) on the salon's tiles, once the tiles are in (Schizo, 1 Dec 2026: the salon
    -- opened on SB's hair): our tile of fit marked Equiped once a fill, SB's Equiped badge taken off once a fill (that
    -- alias again after a rebuild; another alias or a later badge in the same fill is SB's own equip and stays), the cursor on our tile and scrolled into view once a
    -- view. A stock hair with no tile of ours marks SB's tile of its alias instead (light). With no closet hair our
    -- mark on SB's tile goes off. SB's badge then comes back unless SB marks another tile. Only tile props change:
    -- display only. True when the cursor moved (the page then previews it).
    function self.aim(fit)
        local tv=up and filled and live_view(current)
        if not tv then return false end
        local sb=split(tv)
        if not fit then
            lit_fit=nil
            if lit then -- Our mark on SB's tile off before SB's badge comes back.
                for _,x in ipairs(sb) do if U.text(x.o.ItemAlias)==lit then x.o.Equiped=false end end
                lit=nil
                pcall(function() tv:RegenerateAllEntries() end)
            end
            if gone then
                local mark=nil
                for _,x in ipairs(sb) do
                    if x.o.Equiped==true then mark=nil break end
                    if U.text(x.o.ItemAlias)==gone then mark=x.o end
                end
                if mark then mark.Equiped=true end
                gone=nil
            end
            return false
        end
        local mine=nil
        for _,k in ipairs(kept) do
            local t=U.valid(k.o)
            if t and full(t)==k.full then
                if k.row and k.row.fit==fit then mine=mine or t end
                if not marked then t.Equiped=k.row~=nil and k.row.fit==fit end
            end
        end
        if not mine then light(tv,sb,fit); marked=true; return false end
        if lit then light(tv,sb,fit) end -- Our mark on SB's tile off: a closet tile is worn.
        lit_fit=nil
        -- SB's badge goes off once a fill: a later badge on that tile is SB's Apply, which the page's SB-equip rule
        -- must read (review of a0bc1184: re-applying that hair kept the closet hair on).
        if not marked then
            for _,x in ipairs(sb) do
                local a=U.text(x.o.ItemAlias)
                if x.o.Equiped==true and (gone==nil or a==gone) then gone=a; x.o.Equiped=false end
            end
        end
        marked=true
        if aimed then return false end
        aimed=true
        tv:BP_SetSelectedItem(mine)
        local i=tv:GetIndexForItem(mine)
        stepped_at=i
        scroll_into_view(tv,i,mine)
        log('salon: the worn '..tostring(fit)..' tile aimed at'..(gone and ", SB's "..gone..' badge off' or ''))
        return true
    end
    -- prop set to fn(row)==true on each of our tiles that still lives in the live view (the page's worn mark). B14
    -- (game check of 03602efe: the E badge stayed on the old hair after Apply until the salon opened again): with one
    -- of ours marked Equiped SB's badge goes off as aim takes it (gone keeps its alias to give back), and the drawn
    -- entries are made again when a value changed, for our hair and SB's alike.
    function self.mark(prop,fn)
        local tv=up and live_view(current)
        if not tv then return end
        if pend then pend.marks[prop]=fn end -- Tiles the running fill adds later take it too.
        local changed,any=false,false
        for _,k in ipairs(kept) do
            local t=U.valid(k.o)
            if t and full(t)==k.full then
                local v=fn(k.row)==true
                if t[prop]~=v then t[prop]=v; changed=true end
                any=any or v
            end
        end
        if prop=='Equiped' and any then
            for _,x in ipairs((split(tv))) do
                if x.o.Equiped==true then
                    local a=U.text(x.o.ItemAlias)
                    if a~=lit then gone=a end -- Our mark (lit) is no SB badge to give back.
                    x.o.Equiped=false; changed=true
                end
            end
            lit,lit_fit=nil,nil
        end
        if changed then pcall(function() tv:RegenerateAllEntries() end) end
    end
    -- Every kept object dropped, no engine call; the tile class stays.
    function self.forget()
        kept,filled,vname,current,up,grid,entries_sig,pend=({}),false,nil,nil,false,nil,nil,nil
        thumbs_key,sb_seen,m_kept,v_at=nil,{},{},nil
        last={}
        nk={till=-math.huge,said=nk.said}
        last_hover,last_sel,by_mouse=nil,nil,false
        title,desc,looked,sb_name,color_vis,stepped_at=nil,nil,false,nil,nil,nil
        aimed,marked,gone,lit,lit_fit=false,false,nil,nil,nil
        -- said_thumb and said_cols stay: one line a Lua load.
        detail.forget()
        forgot=true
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
