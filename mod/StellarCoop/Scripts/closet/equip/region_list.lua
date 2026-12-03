-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: a region's page (Head, Torso, Arms, Hips, Legs, Body) in SB's suit-list
-- style. open makes our own instance of SB's list widget and puts its ListView_Inven in SB's list in place of SB's
-- ListView (INTO; without SB's ListView: the whole copy in the pause menu's root canvas at AT) and fills it with
-- copies of SB's row object (closet/equip/list.lua's make_row, DataIndex -1): a header row per
-- slot, then that slot's tiles (closet/equip/page_model.lua's region_rows). Display only: SB's equip logic is bound to
-- its own list, so a click or a Confirm on ours reaches no SB equip; the native hold keeps SB's Confirm and Cancel
-- while it shows. Hiding SB's list is closet/equip/page.lua's job. The row under the cursor goes into SB's detail
-- panel (its name, then its pack or the region's name) through List.detail. A freed widget is never read (U.valid then
-- the full name).
--
-- Facts:
--   WB_Equip_InvenList_C (the class of SB's live WB_Equip_Inven) made by WidgetBlueprintLibrary's Create(pc, class,
--     pc): it draws in SB's list style, its ListView_Inven takes the pad's and the arrows' moves after SetUserFocus
--     (which answers nil), a click or double-click on its row 0 changed no worn suit, Confirm and Cancel reach SB's
--     equip logic (held by the native hold) [V P4 log P15, REGION_LIST pick]. CLICK_PATH: a click reaches SB's equip
--     only from the ListView bound to the Inven logic, SB's own [V Ghidra task 6: FUN_141dc89d0, FUN_141dc0f20].
--   BOX: no readable geometry while paused [V P4 log P11]: it goes in the pause menu's root canvas at fixed numbers.
--   HOVER: the mouse moves only the hovered entry (IsHovered, UserObjectListEntryLibrary.GetListItemObject); not seen
--     on this list in the probe (P15 ourHover 0x): the selection then counts alone.
--
-- o: {master=fn -> the pause menu|nil, class=fn -> the class of SB's live WB_Equip_Inven, make_row=List.make_row,
--     row_class=fn -> SB's row class (list.row_class), icon=fn(row) -> IconAssetPath|nil, controller=fn (default
--     core/unreal.lua's), title=fn(region) -> the page's name (TITLE; none: SB's texts are left as they are),
--     message=fn(region, rows) -> Text_Message or nil (nil: blank, as before), room=fn -> bool (the closet pass so far
--     leaves room for an icon read; none: always), log}
--   EMPTY PAGE: a page with no row (the Favorites sort with no favourite, game check of 8ed5d184: SB's Exospine
--     detail showed) puts our panel in SB's detail: the page's name and o.message's line.
--   REFILL: under the Custom sort (opened right after SB's own sort, SB's list on screen) the game showed SB's Nano
--     Suit rows and its label Default with our list on top and SB's own list Hidden, the arrows moving nothing (game
--     check of bb5bb6aa): SB's refill after its sort reaches our copy of SB's list class too (shortcut: read from the
--     symptoms, not in Ghidra; the open line and the lines below say what the game does). A count of our ListView's
--     rows (items of SB's row class, o.row_class) that is not ours means rows not ours: ours are put in again (the
--     count of such refills logged once at close). Our list without the focus takes it again.
--   EMPTY: SBListViewWidget (the class of ListView_Inven) pads its list with empty slots: with bFillEmptySlot (+0x8a4,
--     its reflected bool) set, FUN_142530c30 appends objects of USBListViewEmptyItem (not SB's row class) to the
--     ListView's items (+0x810, count +0x818) to fill its height [V Ghidra: FUN_142530bd0 tests +0x8a4, setter at
--     0x142741640 writes +0x8a4; MinEmptySlotAmount +0x8a0]. They are SB's empty row frames (the game showed 7 under
--     the Presets page's 2 rows): not rows, so they never count as rows not ours.
--
--   INTO: the Custom sort stands in for SB's own Nano Suit list (game check of 70c7d235: our whole copy of SB's list
--     drawn in the root canvas at AT showed a second list over SB's place, its own header 'Gear' and sort label, sat
--     higher than SB's list and needed SB's tab strip and hint bar hidden). open(..., into) with SB's ListView_Inven
--     puts only our ListView_Inven in that ListView's parent panel (WB_Equip_Inven > ... > Overlay_2 [V P3 log:363]),
--     with SB's ListView's slot alignment and padding: it draws at SB's list's place under SB's own header and sort
--     label. Our copy of SB's list widget is never drawn. Hiding SB's ListView is closet/equip/page.lua's job.
--
--   TITLE: a region page (Presets, Head, Torso, ...) stands in for SB's list the same way (game check of b2183eca: our
--     floating copy drew top-left with its own header 'Gear' and sort label 'By Stats'). Over a region (not the Custom
--     sort) open also writes SB's list texts and gives them back at close. The TextBlocks of WB_Equip_Inven's tree
--     outside ListView_Inven, by name [V game log after 9db1edbe: Text_ListName='Exospine', Text_Sort='Default',
--     Text_Sort_ar='Default', Text_ListName_ar='Exospine', Text_Message='No exospines available to Equip.']: the
--     headers Text_ListName and Text_ListName_ar the page's name (o.title(region)); the sort labels Text_Sort and
--     Text_Sort_ar (open's label: the page's sort, Default or Favorites) and SB's empty-list line Text_Message blank,
--     or o.message(region) when that returns a string (coming soon pages). A row's fav draws SB's favourite mark. Every text of that tree is logged once (name='text').
--     SB's refill writes them back (game log after 470769e0: 'Exospine', 'Default'): each tick writes ours again on
--     each one whose text differs from ours; close gives back SB's text from the open.
--
-- RegionList.new(o) -> {open(region, rows, menu, into, at, label), close(), shown() -> bool, selected() -> row|nil,
--     under(x, y) -> the row under the pointer at x, y now|nil, pick(row) -> true when that row became the selection,
--     mark(slot, fit), reicon(fit) -> rows changed, tick(), filling() -> bool, fill_step(), icon_step() -> bool,
--     info() -> text (our list's visibility, canvas slot, focus), forget(), stop()}
local U=require('core.unreal')
local List=require('closet.equip.list')
local Detail=require('closet.equip.detail')
local Debug=require('closet.debug')
local RegionList={}

-- In the pause menu's root canvas units (3840 by 2160): left of the studio EVE, where SB's list draws, from below the
-- pause menu's tab strip to above the key hints: y 452 to 1900, the rows window of SB's pause menu pages
-- [R ui/kit/online_page.lua Page.AT, from SB's Settings layout]. At y 300 the list ran up over the tab strip in game.
-- The list clips to its box (SetClipping 1, ClipToBounds), so a long list scrolls inside it. At w 1640 SB's detail
-- title drew over the list's right edge (game check of 1f93a90): 1240 ends left of it.
-- shortcut: SB's Nano Suit list box has no readable geometry while paused [V P4 log P11], tune at the game check.
RegionList.AT={x=100,y=452,w=1240,h=1448}
-- Rows put in at an open and at each fill_step (perf round 6); false: all at the open. Perf round 6 (run20: region 22
-- ms for 40 rows, about 0.5 ms a row): 12.
RegionList.CHUNK=12
-- Perf round 9 (run23: region 11-22 ms a fill step, about 0.5 ms a row in game): a step also ends once its rows took
-- BUDGET s (at least one row a step), as closet/equip/list.lua's fill.
RegionList.BUDGET=0.004
-- Perf round 20 (run36b: a preview picture's import is about 12 ms and cannot be split): s of a tick, from its start,
-- in which icon reads after the first go on (ahead below); the frames between two ticks read one each (icon_step).
RegionList.ICONS=0.002
local CLIP_TO_BOUNDS=1 -- EWidgetClipping.
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
local ENTRY_LIB='/Script/UMG.Default__UserObjectListEntryLibrary' -- GetListItemObject [V P4 log HOVER]
local SHOWN=4 -- ESlateVisibility SelfHitTestInvisible.
local HIDDEN=2 -- ESlateVisibility Hidden.
local REFOCUS=5 -- Focus retakes an open at most: a focus read that never answers true must not refocus each frame.
-- Ticks after an open with a row (AT) that put that row back when the selection moves off it: back to Default from
-- Favorites the cursor came on row 1 (game checks of 8ed5d184 and 0e3cff2c, B5b; the mover is not read: logged).
local AT_HOLD=3
local TEXT='/Script/UMG.TextBlock' -- UMG's text widget class.
local IMAGE='/Script/UMG.Image' -- UMG's image widget class: SB's sort key icon (B10).
-- SB's list texts in WB_Equip_Inven (TITLE): true the page's name, false blank.
RegionList.TEXTS={Text_ListName=true,Text_ListName_ar=true,Text_Sort=false,Text_Sort_ar=false,Text_Message=false}
RegionList.SORTS={Text_Sort=true,Text_Sort_ar=true} -- SB's sort labels: their box is SB's sort mark (B10).
local WALK_CAP=500 -- Widgets read at most by one walk of SB's list's tree.
-- Perf round 9 (run23: region 11-22 ms a read, 15.6 KB a pass on the Custom list): a widget checked live once is
-- known by its address; its full name is read again at most once a RegionList.NAMED s. Perf round 18 (run35: region
-- 0.1 KB a pass idle on the Custom list; over engine-like fakes most of it the full names of our list and ListView
-- each tick checks): 1 s, as closet/equip/list.lua's List.NAMED (was 0.25).
RegionList.NAMED=1
-- s a selected entry's name, once seen or written, rests before its entry is walked again (SB redrawing it).
RegionList.RENAME=0.5
-- Perf round 13 (run32: region 6.0 KB a pass idle on the Earrings Custom page, about 60 KB a read: three reads of the
-- drawn entries and the detail panel written each read): s after our entries were made again (B34: SB drew a row's
-- name blank 1 to 3 s after a regen) in which a still tick still reads them.
RegionList.SETTLE=5
-- Perf round 17 (run34: region 13-21 ms passes as the Custom sort opened, one preview picture import of 10-13 ms on top
-- of the open's reads): the first icon read of a tick waits for a pass with room (o.room), RegionList.ROOM_WAIT ticks
-- in a row at most, so a busy page still gets its icons.
RegionList.ROOM_WAIT=30
-- B42: s after a change of the selected row in which its picture is made white again at each tick.
RegionList.LIT_FOR=1
-- B40 round 3 (review of round 18: a click on a region row still did nothing, no entry of ours reads hovered): our
-- ListView in SB's list (INTO) draws its rows where SB's list draws its own. Their place in the pointer's units
-- (GetMousePositionOnViewport, closet/equip/page.lua pace.pointer; screen fractions of 3881 by 2160, as
-- closet/equip/buttons.lua Buttons.VIEW): x, w the rows' left edge and width, y the first row's top, pitch a row's
-- step, gap the space under a row that is no row, full the rows wholly drawn with the list at its top. Measured on
-- SB's Nano Suit list (Bridge inbox_for_vera SBO_equipment_probe_02.jpg, 512 by 288: rows from x 61 to 165, the first
-- at y 61, 23 px apart, 8 whole rows) and on our Presets rows in SB's list frame (scratchpad presets_page.jpg, 874 by
-- 491: x 106 to 279, y 104, 39 px apart). Run35d's two clicks on Lily's list (SB's list, pointer 818,1229 then
-- 818,1413) wore two rows that fall in neighbouring rows by these numbers.
-- shortcut: read from two screenshots and one game log, not from geometry (FGeometry reaches Lua empty); tune them at
-- the game check from the 'a click at' line.
-- B40 at the list's end (review of de823340): bottom the view's bottom edge, its least and most as measured. The view
-- holds (bottom - y) / pitch rows (between 8.30 and 8.65). The least: the last row's end with the top row cut after a
-- key move (scratchpad custom_ghost.jpg, 1456 by 819: y 714 to 718). The most: the cut of the ninth row with the list
-- at its top (SBO_equipment_probe_02.jpg, 510 by 286: y 257.5; presets_page.jpg, 874 by 491: y 441.5).
-- shortcut: measured on screenshots; narrow the span at the game check from the 'a click at' line at the list's end.
RegionList.ROWS={x=471,y=457,w=768,pitch=172,gap=10,full=8,bottom={1884,1945}}

local function full(x) return U.text(x:GetFullName()) end
local function address_of(x) local ok,a=pcall(U.address,x); return ok and a or nil end
-- A kept row's object while it lives at its address, else nil.
local function row_of(k)
    local x=U.valid(k.o)
    if x and k.at~=nil and address_of(x)==k.at then return x end
end
local function has_focus(lv) return lv:HasKeyboardFocus() or lv:HasFocusedDescendants() end
local function child(w,name)
    if not w then return nil end
    local x=U.valid(w[name])
    if x then return x end
    local ok,y=pcall(function() return w.GetWidgetFromName and w:GetWidgetFromName(FName(name)) end)
    return ok and U.valid(y) or nil
end

function RegionList.new(o)
    local log=o.log or function() end
    local placeholder=o.placeholder or function() return nil end -- A row's glyph until ahead reads its icon.
    local ahead -- Below: the lazy icons of the rows from one on.
    local top -- Below: the index of the first row our ListView draws.
    local controller=o.controller or U.controller
    local cur=nil -- {w, full, rows, kept={{o, full, row}}, lv, lfull}: the page shown.
    local detail=Detail.new()
    local hid=nil -- {d, full, vis}: SB's detail panel we showed and its own visibility.
    local last_hover,last_sel,by_mouse=nil,nil,false
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local clock=o.clock or os.clock
    local seen=setmetatable({},{__mode='k'}) -- [w] = {at, name, till}: w read live by its full name at address at.
    local function live(w,name)
        if U.valid(w)==nil then return false end
        local at,now,k=address_of(w),clock(),seen[w]
        if k and at~=nil and k.at==at and k.name==name and now<k.till then return true end
        if full(w)~=name then return false end
        if k then k.at,k.name,k.till=at,name,now+RegionList.NAMED
        else seen[w]={at=at,name=name,till=now+RegionList.NAMED} end
        return true
    end
    -- The entries made again: a name written on a selected entry is looked at again (name_selected).
    -- Read in Ghidra (build 26123051): RegenerateAllEntries (exec 0x143d4cab0) jumps to FUN_143caffe0. It moves the
    -- list's drawn entries (array +0x140, count +0x148) to its free pool (+0x150) and sets the count to 0 before it
    -- calls +0x208's vtable slot +0x250. GetDisplayedEntryWidgets (exec 0x143d4cad0) copies the array +0x140. So the
    -- walk after a regen finds no old entry: it returns before done() until the new entries are drawn.
    local function regen(lv)
        if cur then cur.gen,cur.regen_at,cur.de=(cur.gen or 0)+1,clock(),nil end
        pcall(function() lv:RegenerateAllEntries() end)
    end
    -- Perf round 19 (review of round 18: name_selected's walk, light's and unstar's each ran with their own budget in
    -- one tick): the entry walks of a tick share one RegionList.BUDGET from the tick's start (wb.t0). One walk a tick
    -- at least; the next waits once the time since the tick began and the last walk's reach the budget.
    local wb={t0=-math.huge,n=0,last=0}
    local function room()
        if wb.n==0 or clock()-wb.t0+wb.last<RegionList.BUDGET then return true end
        once("region list: a tick's entry walks (name, our picture, stars) share one RegionList.BUDGET, the rest next "..
            'tick (perf round 19)')
        return false
    end
    local function walked(t1) wb.n,wb.last=wb.n+1,clock()-t1 end
    -- Perf round 13: the drawn entries read once a tick (top, the selected entry's name and the hover share them); a
    -- read outside a tick reads them now.
    local shown_buf=nil
    local function keep_shown(_,e) e=U.valid(e); if e then shown_buf[#shown_buf+1]=e end end
    local function displayed(lv)
        if cur and cur.de then return cur.de end
        shown_buf={}
        U.each(lv:GetDisplayedEntryWidgets(),keep_shown)
        local out=shown_buf
        shown_buf=nil
        if cur and cur.in_tick then cur.de=out end
        return out
    end
    local function alive() return cur~=nil and live(cur.w,cur.full) end
    -- Perf round 13: kept by the menu's address for a List.QUIET s (two field reads a tick before).
    local function panel()
        local m=cur and cur.m and U.valid(cur.m) or o.master and U.valid(o.master())
        if not m then return nil end
        local at,now,k=address_of(m),clock(),cur and cur.pk
        if k and at~=nil and k.at==at and now<k.till and U.valid(k.d) then return k.d end
        local d=child(child(m,'WB_Equip_Set'),'WB_DetailSelect')
        if cur then cur.pk={at=at,d=d,till=now+List.QUIET} end
        return d
    end
    -- SB's list texts written by TITLE back, on the ones that still live.
    local texts={} -- {w, full, was, ours}
    local marks={} -- {w, full, vis}: SB's sort mark boxes Hidden on a page with no sort (B10).
    -- Ours again on each written text SB wrote back (TITLE); a sort mark SB showed again Hidden again.
    local function texts_keep()
        for _,t in ipairs(texts) do
            if live(t.w,t.full) and (U.text(t.w:GetText()) or '')~=t.ours then t.w:SetText(FText(t.ours)) end
        end
        for _,m in ipairs(marks) do
            if live(m.w,m.full) and m.w:IsVisible() then m.w:SetVisibility(HIDDEN) end
        end
    end
    local function texts_back()
        for _,t in ipairs(texts) do
            pcall(function() if live(t.w,t.full) then t.w:SetText(t.was) end end)
        end
        texts={}
        for _,m in ipairs(marks) do
            pcall(function() if live(m.w,m.full) and m.w:GetVisibility()==HIDDEN then m.w:SetVisibility(m.vis) end end)
        end
        marks={}
    end
    -- true when box is an ancestor of w (16 levels at most).
    local function holds(box,w)
        local bname=full(box)
        for _=1,16 do
            w=U.valid(w and w.GetParent and w:GetParent())
            if not w then return false end
            if full(w)==bname then return true end
        end
        return false
    end
    -- B10 (game check of 30fbada4): the Presets page (no sort) showed SB's sort key and arrow beside its blank sort
    -- label. The box holding Text_Sort or Text_Sort_ar is Hidden when it holds no other text of SB's list (list: the
    -- titled walk's) and not SB's ListView. No name of SB's key icon is used: the tree is read.
    local function sort_marks(inven,region,list)
        local lv=child(inven,'ListView_Inven')
        for _,t in ipairs(list) do
            local box=RegionList.SORTS[t.name] and U.valid(t.w.GetParent and t.w:GetParent())
            if box then
                local clear=not (lv and holds(box,lv))
                for _,x in ipairs(list) do
                    if clear and not RegionList.SORTS[x.name] and holds(box,x.w) then clear=false end
                end
                local bname=U.text(box:GetFName())
                if not clear then
                    once(("region list: %s: SB's sort mark kept: %s holds more of SB's list"):format(tostring(region),bname))
                elseif box:IsVisible() then
                    marks[#marks+1]={w=box,full=full(box),vis=box:GetVisibility()}
                    box:SetVisibility(HIDDEN)
                    -- Round 2: the box's children named, and whether SB's key icon (an Image) is inside it. None
                    -- inside: an Image right beside the box (its parent's child just before or after it) is the key
                    -- icon, Hidden too; a background drawn under the whole header is not beside the box.
                    local img=U.find(IMAGE)
                    local function is_img(w) local ok,y=pcall(function() return img and w:IsA(img) end) return ok and y end
                    local names,inside={},false
                    local function walk(w,depth)
                        local n=0
                        pcall(function() n=tonumber(w:GetChildrenCount()) or 0 end)
                        for i=0,math.min(n,WALK_CAP)-1 do
                            local c=U.valid(w:GetChildAt(i))
                            if c then
                                if depth==0 then names[#names+1]=U.text(c:GetFName()) or '?' end
                                if is_img(c) then inside=true end
                                if depth<3 then walk(c,depth+1) end
                            end
                        end
                    end
                    walk(box,0)
                    local beside={}
                    local up=not inside and U.valid(box.GetParent and box:GetParent())
                    if up then
                        local at=-1
                        pcall(function() at=tonumber(up:GetChildIndex(box)) or -1 end)
                        for _,i in ipairs(at>=0 and {at-1,at+1} or {}) do
                            local c=i>=0 and U.valid(up:GetChildAt(i))
                            if c and is_img(c) and c:IsVisible() then
                                marks[#marks+1]={w=c,full=full(c),vis=c:GetVisibility()}
                                c:SetVisibility(HIDDEN)
                                beside[#beside+1]=U.text(c:GetFName()) or '?'
                            end
                        end
                    end
                    once(("region list: %s: SB's sort mark hidden (%s, no sort here; it holds %s; key icon Image "..
                        "inside: %s%s)"):format(tostring(region),bname,#names>0 and table.concat(names,', ') or 'nothing',
                        inside and 'yes' or 'no',#beside>0 and '; hidden beside it: '..table.concat(beside,', ') or ''))
                end
            end
        end
    end
    -- TITLE: the TextBlocks of SB's WB_Equip_Inven in menu m in tree order (ListView_Inven not entered; a user widget
    -- inside through its own tree); the ones named in TEXTS written.
    local function titled(m,region,label)
        local inven=child(child(m,'WB_Equip_Set'),'WB_Equip_Inven')
        if not (inven and o.title) then return end
        local cls=U.find(TEXT)
        local list,seen={},0
        local function go(v)
            v=U.valid(v)
            if not v or seen>=WALK_CAP then return end
            seen=seen+1
            local name=U.text(v:GetFName())
            if name=='ListView_Inven' then return end
            if v:IsA(cls) then list[#list+1]={w=v,name=name,text=U.text(v:GetText()) or ''}; return end
            local n=0
            pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
            for i=0,n-1 do go(v:GetChildAt(i)) end
            local tree=nil
            pcall(function() tree=U.valid(U.valid(v.WidgetTree).RootWidget) end)
            if tree then go(tree) end
        end
        go(U.valid(inven.WidgetTree) and inven.WidgetTree.RootWidget)
        local function put(t,text)
            texts[#texts+1]={w=t.w,full=full(t.w),was=t.w:GetText(),ours=text}
            t.w:SetText(FText(text))
        end
        local said,wrote={},{}
        for _,t in ipairs(list) do
            said[#said+1]=t.name.."='"..t.text.."'"
            local named=RegionList.TEXTS[t.name]
            if t.name=='Text_Message' then
                local msg=o.message and o.message(region,cur and cur.rows or {}) or nil
                put(t,type(msg)=='string' and msg or ''); wrote[#wrote+1]=t.name
            elseif named~=nil then put(t,named and o.title(region) or label or ''); wrote[#wrote+1]=t.name end
        end
        once("region list: SB's list texts: "..(#said>0 and table.concat(said,', ') or 'none')..'; written '..
            (#wrote>0 and table.concat(wrote,', ') or 'none'))
        if label==nil then sort_marks(inven,region,list) end
    end
    local function give_back()
        detail.give_back()
        if hid and live(hid.d,hid.full) and hid.d:GetVisibility()==SHOWN then hid.d:SetVisibility(hid.vis) end
        hid=nil
    end
    -- Rows cur.next to upto of cur.rows put in lv (cls: SB's row class); cur.first, the first row that is no header,
    -- and cur.picked (the row with id cur.at) noted when put in.
    -- Perf round 17 (run34: 'sort 9.0' in the pass that opened the Custom sort): the open's rows count the open's own
    -- reads (its list made and mounted) against their budget (cur.t0, used once).
    local function add_rows(lv,cls,upto)
        local t0=cur.t0 or clock()
        cur.t0=nil
        for i=cur.next,upto do
            local row=cur.rows[i]
            local x=o.make_row(cls,lv,nil)
            if not x then
                once('region list: '..tostring(cur.region)..': row '..tostring(row.id)..' left out: no row made')
            end
            -- A row whose icon or AddItem raises is left out (logged once), the next rows still filled.
            local fine,e=true,nil
            if x then fine,e=pcall(function()
                x.ItemName=FText(row.text or '')
                x.ItemAlias=FName('None')
                x.IconAssetPath=placeholder(row) or x.IconAssetPath -- Its icon at its turn (ahead).
                x.Equiped=row.worn==true
                -- SB's suit rows: Rarity 3, counts 0 [V P3 log:596-611]. A new object has Rarity 0: the selected
                -- row drew its stars only, no name (game check of c01782e7).
                x.Rarity=3
                x.ShowCount=false
                x.Count,x.EnhanceLevel,x.StoreCount,x.ChargeCount=0,0,0,0
                x.OverrideHide=false
                x.bFavorites=row.fav==true -- SB's favourite mark (a region piece marked by G or R3).
                x.SlotType=1 -- NanoSuit's: the row draws as SB's suit rows [V research slot table].
                x.RedDotState=2 -- No red dot [V P3 log:556-595, 606].
                lv:AddItem(x)
            end) end
            if not fine then once('region list: '..tostring(cur.region)..': row '..tostring(row.id)..' left out: '..
                tostring(e)) end
            if x and fine then
                -- Perf round 6: a row is known by its address (one full name a row was garbage and time); the list
                -- holds it while it lives.
                cur.kept[#cur.kept+1]={o=x,at=address_of(x),row=row}
                if not cur.first and not row.header then cur.first=x end
                if cur.at and row.id==cur.at then cur.picked={o=x,full=full(x)}; cur.picked_at=#cur.kept end
            end
            if i<upto and RegionList.BUDGET and clock()-t0>=RegionList.BUDGET then cur.next=i+1; return end
        end
        cur.next=upto+1
    end
    -- Our rows in our ListView once it exists, the row with id cur.at (else the first tile) selected and scrolled into
    -- view (UListView's BP_ScrollItemIntoView, an engine UFunction [V Ghidra string 0x1461e7050]), the keys' and pad's
    -- focus on it.
    local function fill()
        local lv=child(cur.w,'ListView_Inven')
        if not lv then return end
        local cls=o.row_class()
        if not cls then once('region list: no row class yet (open an SB list first)'); return end
        cur.lv,cur.lfull=lv,full(lv)
        cur.next,cur.first,cur.picked,cur.picked_at=1,nil,nil,nil
        -- Perf round 6 (run19: the Custom sort's open of 238 rows took 31 ms, one row made and added at a time): the
        -- open puts in RegionList.CHUNK rows; fill_step the rest, a chunk a frame. false: every row at the open.
        -- The open's row (at) further down (cur.late): no row selected until a fill_step puts it in (review of
        -- 45e465d3: putting every row down to it in at the open was about 0.5 ms a row, over 16 ms past 30 rows).
        local upto=#cur.rows
        cur.late=nil
        if RegionList.CHUNK then upto=math.min(upto,RegionList.CHUNK) end
        add_rows(lv,cls,upto)
        -- The open's row not put in by this step (past the chunk or the budget): a later fill_step selects it.
        if cur.at and not cur.picked then
            for i=cur.next,#cur.rows do if cur.rows[i].id==cur.at then cur.late=true; break end end
        end
        cur.fol,cur.off=nil,nil -- B40 after a scroll: a new fill starts at the list's top (follow).
        local picked=cur.picked and cur.picked.o
        local first=cur.first
        -- The Presets page's rows at each fill (game check of b2183eca: only Save current look showed), for the log.
        if cur.region=='presets' then log('region list: presets: '..#cur.rows..' rows, '..#cur.kept..' in the list') end
        first=picked or not cur.late and first or nil -- No other row hovered while the open's row is not in.
        -- Perf round 5 (run19: a sort step's open 64 ms, its icons about 15 ms): the open draws the glyphs only; the
        -- icons around the first drawn row are read at the next tick (its first draw: cur.top nil).
        cur.top=nil
        if first then lv:BP_SetSelectedItem(first) end
        if picked then pcall(function() lv:BP_ScrollItemIntoView(picked) end) end
        local pc=controller()
        if pc then lv:SetUserFocus(pc) end
    end
    local function list_live() return alive() and cur.lv and live(cur.lv,cur.lfull) and cur.lv or nil end
    local function focused(lv)
        local ok,yes=pcall(has_focus,lv) -- Perf round 13: no closure made a tick.
        return ok and yes==true
    end
    -- The rows in our ListView: its items of SB's row class (SB's empty slots are not, EMPTY); all items without the
    -- class.
    local function rows_in(lv)
        local cls=o.row_class()
        if not cls then return tonumber(lv:GetNumItems()) end
        local n=0
        U.each(lv:GetListItems(),function(_,x) x=U.valid(x); if x and x:IsA(cls) then n=n+1 end end)
        return n
    end
    -- REFILL: rows not ours in our ListView out, ours in again (fill selects the first tile and focuses the list);
    -- our list without the focus takes it again.
    -- Perf round 9 (run23: every read walked all 238 rows of the Custom list, IsA on each): the walk runs only when
    -- the list's item count changed since the last walk that found our rows whole.
    -- shortcut: SB swapping one row for another at the same count is not seen; SB's refills change the count.
    local function keep(lv)
        local total=tonumber(lv:GetNumItems())
        local n=#cur.kept
        if total==nil or total~=cur.items_n then n=rows_in(lv) end
        cur.items_n=n==#cur.kept and total or nil
        if n and n~=#cur.kept then
            cur.refills=cur.refills+1
            once(('region list: %d rows not ours in our list (%d of ours): ours put in again'):format(n-#cur.kept,
                #cur.kept))
            lv:ClearListItems()
            cur.kept,cur.lv={},nil
            fill()
            return
        end
        if focused(lv) or cur.refocus>=REFOCUS then return end
        local pc=controller()
        if not pc then return end
        cur.refocus=cur.refocus+1
        lv:SetUserFocus(pc)
        once('region list: our list took the focus again')
    end

    local self={}
    -- Our ListView in into's parent panel in place of SB's ListView into (INTO), or nil (one line) when it does not go.
    local function mount(w,into)
        local lv=child(w,'ListView_Inven')
        local up=lv and U.valid(into:GetParent())
        if not up then
            log("region list: no ListView or no parent of SB's list: our list in the menu's canvas")
            return nil
        end
        lv:RemoveFromParent()
        local slot=U.valid(up:AddChild(lv))
        local from=U.valid(into.Slot)
        if slot and from then -- SB's ListView's place in its panel (an Overlay's or a box's slot).
            pcall(function() slot:SetHorizontalAlignment(from.HorizontalAlignment) end)
            pcall(function() slot:SetVerticalAlignment(from.VerticalAlignment) end)
            pcall(function() slot:SetPadding(from.Padding) end)
        end
        return lv
    end
    -- region's page with rows: our list in the pause menu's root canvas at AT, filled now or at a later tick. menu: the
    -- pause menu to use (default o.master's). into: SB's ListView_Inven our ListView stands in for (INTO), or nil. at:
    -- the id of the row to select (a page closed over this list goes back to the row that opened it), or nil.
    function self.open(region,rows,menu,into,at,label)
        local t_open=clock()
        self.close()
        local m=menu and U.valid(menu) or o.master and U.valid(o.master())
        local root=m and U.valid(m.WidgetTree) and U.valid(m.WidgetTree.RootWidget)
        local cls=o.class and U.valid(o.class())
        local pc=controller()
        if not (root and cls and pc) then log('region list: no pause menu, list class or controller'); return false end
        local w=U.valid(U.find(WIDGETS):Create(pc,cls,pc))
        if not w then log('region list: Create gave no list'); return false end
        into=into and U.valid(into)
        local moved=into and mount(w,into)
        local slot=nil
        if not moved then
            slot=U.valid(root:AddChildToCanvas(w))
            if slot then
                slot:SetPosition({X=RegionList.AT.x,Y=RegionList.AT.y})
                slot:SetSize({X=RegionList.AT.w,Y=RegionList.AT.h})
            end
            pcall(function() w:SetClipping(CLIP_TO_BOUNDS) end)
        end
        -- coop closet debug: one line a Lua load, the lists of SB's list class drawn now, ours included (a walk).
        if Debug.on and not told.lists then
            told.lists=true
            local mine,theirs=0,{}
            local ours=full(w)
            U.each(FindAllOf and FindAllOf('WB_Equip_InvenList_C') or {},function(_,x)
                x=U.valid(x)
                -- Our copy drawn (in the canvas) or our ListView in SB's list (INTO): ours.
                if x and x:IsVisible() and (slot or full(x)~=ours) then
                    if full(x)==ours then mine=mine+1 else theirs[#theirs+1]=full(x) end
                end
            end)
            if moved then mine=mine+1 end
            log('region list: WB_Equip_InvenList_C visible at open: ours '..mine..", SB's "..#theirs..
                ' ('..table.concat(theirs,'; ')..')')
        end
        cur={w=w,full=full(w),region=region,rows=rows or {},kept={},refocus=0,refills=0,slot=slot,m=m,at=at,
            hold=AT_HOLD,moved=moved and {w=moved,full=full(moved)},dk={next=-math.huge,hot=-math.huge}}
        if moved and region~='custom' then
            local fine,e=pcall(titled,m,region,label)
            if not fine then once("region list: SB's list texts not written: "..tostring(e)) end
        end
        if #cur.rows==0 then
            local msg=o.message and o.message(region,cur.rows) or nil
            cur.empty={text=o.title and o.title(region) or label or '',line=type(msg)=='string' and msg or ''}
        end
        -- false: the hover not read since the open (the first entries drawn under a pointer at rest are no mouse move).
        last_hover,last_sel,by_mouse=false,nil,false
        cur.t0=t_open
        fill()
        if cur and cur.next and cur.next<=#cur.rows then
            once("region list: the open's rows count its own reads (perf round 17)")
        end
        return true
    end
    function self.shown() return cur~=nil end
    -- Perf round 6: true while the open's rows are still being put in (fill_step, a chunk a frame).
    function self.filling() return cur~=nil and cur.lv~=nil and cur.next~=nil and cur.next<=#cur.rows end
    -- true when it put rows in.
    function self.fill_step()
        if not self.filling() then return false end
        local lv=list_live()
        local cls=lv and o.row_class()
        if not cls then return false end
        local had_first=cur.first
        add_rows(lv,cls,math.min(#cur.rows,cur.next+(RegionList.CHUNK or #cur.rows)-1))
        if cur.late then
            -- The open's row in: selected and scrolled to as the open does, its AT_HOLD from now, drawn at a later tick.
            -- Every row in with no open row (its row left out): the first tile, as an open without one.
            local p=cur.picked and cur.picked.o
            if p or not self.filling() then
                cur.late,cur.hold,cur.top=nil,AT_HOLD,nil
                p=p or cur.first
                if p then
                    pcall(function() lv:BP_SetSelectedItem(p) end)
                    pcall(function() lv:BP_ScrollItemIntoView(p) end)
                end
            end
        -- No row but headers in the open's chunk: the first other row selected once put in.
        elseif not had_first and cur.first then pcall(function() lv:BP_SetSelectedItem(cur.first) end) end
        return true
    end
    -- Our row under the cursor: the mouse's hovered entry while it moved last, else the selection; nil off a row.
    function self.selected()
        if cur then cur.seen_ok=false end
        local lv=list_live()
        if not lv then return nil end
        local h=nil
        local found,lib=pcall(U.find,ENTRY_LIB)
        lib=found and lib or nil
        local shown=displayed(lv)
        local drawn=#shown>0
        for _,e in ipairs(shown) do
            if lib and e:IsHovered() then
                local it=U.valid(lib:GetListItemObject(e))
                if it then h=lv:GetIndexForItem(it) end
            end
        end
        local sel=U.valid(lv:BP_GetSelectedItem())
        local s=sel and lv:GetIndexForItem(sel) or -1
        if last_hover==false then
            if drawn then
                last_hover=h
                local k=h and cur.kept[h+1]
                if k then
                    once('region list: the pointer rests on row '..tostring(k.row.id)..' at an open: no mouse move')
                end
            end
        elseif h~=last_hover then last_hover=h; if h then by_mouse=true end end
        if s~=last_sel then last_sel=s; by_mouse=false end
        local at=(by_mouse and h) or s
        local k=at and at>=0 and cur.kept[at+1]
        cur.seen_ok,cur.seen_row=true,k and k.row or nil
        return cur.seen_row
    end
    -- B40 (run34: with SB's window behind another one a click on the VIP Guard row wore Mai, the selected row; the
    -- pointer had jumped onto the row with no move the list saw): a click's row is the one whose drawn entry the
    -- pointer hovers now (IsHovered read at the click: UWidget's exec 0x1437d49b0 answers the widget's virtual +0x280
    -- [V Ghidra 26123051, native pair 0x146202fe0]), nil over none. The selection never stands in for it.
    -- B40 round 2 (run35: a click on the VIP Guard row of the Custom list, the pointer on it, read no row): x, y the
    -- pointer at the click (closet/equip/page.lua's pace.pointer, GetMousePositionOnViewport's units). The row is not
    -- found from the drawn entries' geometry: UWidget.GetCachedGeometry (exec 0x143d73210, pair 0x146202e80) answers
    -- an FGeometry, a struct with no reflected property [V Ghidra 26123051: its FStructParams 0x146ddfa80,
    -- NumProperties 0 at +0x38, PropertyArray null at +0x30, size 0x38], so it reaches Lua empty: every 'grid click by
    -- place' of runs 12 to 35 read 'empty (0,0 0,0)' (closet/equip/buttons.lua), the viewport's geometry too, while
    -- GetMousePositionOnViewport reads that geometry natively. A click that finds no hovered entry logs, once a Lua load
    -- (each click with coop closet debug on), what reads hovered from our ListView up to the pause menu (IsHovered,
    -- visibility, GetIsEnabled: exec 0x143d757b0, pair 0x146202ec0), for the next game check.
    -- B40 round 3 (review of round 18): with no entry hovered, the row under x, y by layout (RegionList.ROWS) in our
    -- ListView in SB's list (INTO). The space between rows and a pointer off the rows (below ROWS.bottom's least) read
    -- none.
    -- B40 after a scroll (run37 19:21:07 and 19:21:25: the Custom list scrolled by the keys, AiK : Ocean Maid its first
    -- drawn row; two clicks on AiK Ocean String acted on nothing, as the layout read only a list at its top): the drawn
    -- rows start at the list's scroll offset when it is known (cur.off, follow below), else no row. Each click by layout
    -- logs the row of the list it found with coop closet debug on, once a Lua load otherwise.
    -- B40 at the list's end (review of de823340): the offset may be a part of a row known only within a span (follow).
    -- The row under the pointer is read from each end of the span: two rows or the space between rows read none.
    local function index_of(lv)
        local sel=U.valid(lv:BP_GetSelectedItem())
        return sel and tonumber(lv:GetIndexForItem(sel)) or -1
    end
    local function rows_text(v) return v==math.floor(v) and ('%d'):format(v) or ('%.2f'):format(v) end
    local function by_layout(lv,x,y)
        local R=RegionList.ROWS
        if not cur.moved then return nil,"not in SB's list: no layout" end
        if type(x)~='number' or type(y)~='number' then return nil,'no pointer' end
        if x<R.x or x>=R.x+R.w or y<R.y or y>=R.bottom[1] then return nil,'off the rows' end
        local t,f,off=top(lv),cur.fol,cur.off
        local s=index_of(lv)
        if not (off and t==off and f and s==f.s) then
            return nil,('the scroll offset not known (first drawn row %s, offset set %s%s): no layout'):format(
                tostring(t),tostring(f and f.x),f and s~=f.s and ', the selection moved since' or '')
        end
        local d=(y-R.y)/R.pitch
        local a,b=f.lo+d,f.hi+d
        local i=math.floor(a)
        local span=f.lo==f.hi and rows_text(f.lo) or rows_text(f.lo)..' to '..rows_text(f.hi)
        if math.floor(b)~=i or (b-i)*R.pitch>=R.pitch-R.gap then
            return nil,('between rows %d and %d under the offset %s'):format(i,i+1,span)
        end
        local k=cur.kept[i+1]
        if not k then return nil,('row %d: none of ours'):format(i) end
        return k.row,('row %d of the list (%s) under the offset %s, by layout'):format(i,tostring(k.row.id),span)
    end
    -- B40 after a scroll: UListViewBase has no read of its scroll offset in this build [V Ghidra 26123051:
    -- GetScrollOffset (pair 0x1461f0390, exec 0x143d59dd0) is one of the 0x12 pairs at 0x1461f0380 that FUN_143d5ad10
    -- registers for 'ScrollBox' (0x143d5afd2); UListViewBase's 0xb pairs at 0x1461eede0 (FUN_143d4cd50, 0x143d4d012)
    -- and UListView's 0x17 pairs at 0x1461e8710 (FUN_143d4bd20, 0x143d4bfe2) hold none]. The drawn entries give the
    -- first drawn row only, not the part of it scrolled away. So our ListView in SB's list (INTO) scrolls in whole rows
    -- we set: at each change of its selection or of its first drawn row (t) the offset is set to keep the selected row
    -- among the RegionList.ROWS.full whole rows from it, moved only as far as that needs.
    -- UListViewBase's SetScrollOffset (pair 0x1461eee70, exec 0x143d4c940) writes max(x, 0) as the desired offset of the
    -- list's table view (+0x208's +0x420, at 0x143d4ca0c) and asks a layout refresh (FUN_142e28210). The view's tick
    -- (FUN_142e24f90) puts the target (FUN_142e274a0: the desired offset unless a fixed line offset is set, +0x408) in
    -- the offset (+0x418, at 0x142e2513b) at once while its scroll animation (+0x410, tested at 0x142e250e8) is off; the
    -- panel's first line moves by the offset's fraction (its +0x348, at 0x142e251fb): the offset counts rows. A fixed
    -- line offset of SB's asset moves where our offset lands (fixed_of below).
    -- SetScrollAnimationEnabled (pair 0x1461eee50, exec 0x143d4c660) writes +0x410: off at the first set of a fill.
    -- B40 at the list's end (review of de823340: with the last row selected no click acted on the bottom 8 rows): past
    -- the last item the view's tick sets the offset its regeneration answers (SetScrollOffset FUN_142e27730 at
    -- 0x142e2519d). SListView<UObject*>'s ReGenerateItems (vtable 0x1461d2978 +0x290: 0x143ccf870) back-fills: the
    -- item index plus the part of it hidden (0x143ccfb02), i.e. n - h for n items in a view of h rows (0x143ccfb2a).
    -- With n at most h the offset is 0 (0x142e25191). lands below answers the offset drawn for an offset set. h is
    -- known within RegionList.ROWS.bottom, so the offset is known within a span (lo, hi): the same row at both ends or
    -- none.
    -- The offset is known (cur.off) at a later tick that finds the first drawn row the span gives (e) and the selection
    -- unchanged. A span over two first drawn rows leaves it unknown. Answers the first drawn row of an offset set when
    -- it moves it, then whether it set one. One line a Lua load.
    -- shortcut: a scroll by a part of a row that moves neither the selection nor the first drawn row is not seen (none
    -- of our input does: the run37 click line read our ListView v3, HitTestInvisible, so the wheel does not reach it);
    -- check the click line if a game check shows a wrong row.
    -- B40 after a scroll (review of de823340: whether the offset counts whole rows in SB's list): UListViewBase's
    -- RebuildWidget (FUN_143cb0190, at 0x143cb06d8) gives the view its scroll animation (+0x410) from
    -- bEnableScrollAnimation (+0x114) and its fixed line offset (+0x400, set at +0x408: FUN_142e27790, 0x142e27796)
    -- from FixedLineScrollOffset (+0x118) while bEnableFixedLineOffset (+0x115) [V Ghidra 26123051: params
    -- 0x1461ef2e0, 0x1461ef318 and 0x1461ef350 of UListViewBase's 8 properties, ClassParams 0x1461ef060]. Our
    -- ListView, SB's ListView_Inven, takes them from SB's asset. With the fixed line set the view's target is
    -- max(0, floor(desired) - fixed) (FUN_142e274a0, 0x142e27523): our whole offset x lands at x - fixed. Read once a
    -- fill: the fixed line, else nil. The three are logged once a Lua load.
    local function fixed_of(lv)
        local function read(k) local ok,v=pcall(function() return lv[k] end); if ok then return v end end
        local on,at,anim=read('bEnableFixedLineOffset'),read('FixedLineScrollOffset'),read('bEnableScrollAnimation')
        if not told.fixed then
            told.fixed=true
            log(('region list: our ListView reads bEnableFixedLineOffset %s, FixedLineScrollOffset %s, '..
                'bEnableScrollAnimation %s (B40 after a scroll)'):format(tostring(on),tostring(at),tostring(anim)))
        end
        return on==true and tonumber(at) or nil
    end
    local function target(d,fixed)
        if fixed then return math.max(0,math.floor(d)-fixed) end
        return math.max(0,d)
    end
    local function lands(x,n,h,fixed)
        if n<=h then return 0 end
        local e=target(x,fixed)
        if e+h>n then e=target(n-h,fixed) end
        return e
    end
    local function follow(lv,t)
        if not (cur.moved and t) then return nil,false end
        local s=index_of(lv)
        local f=cur.fol
        if s<0 then cur.off=nil; return nil,false end
        if f and f.s==s and (f.t==t or f.e==t) then
            f.t=t
            if t==f.e then cur.off=f.e end
            return nil,false
        end
        local R=RegionList.ROWS
        local base,full=f and f.x or 0,R.full
        local x=s<base and s or s>base+full-1 and s-full+1 or base
        if not f then
            cur.fixed=fixed_of(lv)
            pcall(function() lv:SetScrollAnimationEnabled(false) end)
            once(('region list: our list scrolls in whole rows set to keep the selection in its %d whole rows; a click '..
                'by layout reads the rows from that offset (B40 after a scroll)'):format(full))
        end
        lv:SetScrollOffset(x)
        local n,fixed=tonumber(lv:GetNumItems()) or #cur.kept,cur.fixed
        local lo,hi=lands(x,n,(R.bottom[2]-R.y)/R.pitch,fixed),lands(x,n,(R.bottom[1]-R.y)/R.pitch,fixed)
        local e=math.floor(lo)==math.floor(hi) and math.floor(lo) or nil
        cur.fol,cur.off={s=s,t=t,x=x,lo=lo,hi=hi,e=e},nil
        if lo~=target(x,fixed) and not told.lands then
            told.lands=true
            log(('region list: our offset %d lands at the list\'s end (%d rows): %s to %s; a click by layout reads '..
                'the rows from both (B40 at the end)'):format(x,n,rows_text(lo),rows_text(hi)))
        end
        local first=e or x
        return first~=t and first or nil,true
    end
    local function hovered_of(w) return w:IsHovered() end
    local function enabled_of(w) return w:GetIsEnabled() end
    local function visibility_of(w) return w:GetVisibility() end
    local function flag(f,w)
        local ok,y=pcall(f,w)
        return ok and (y==true and '1' or '0') or '?'
    end
    local function hover_chain(lv)
        local out,w={},lv
        while w and #out<24 do -- 24 widgets at most, as info's chain.
            local okv,v=pcall(visibility_of,w)
            out[#out+1]=('%s h%s v%s e%s'):format(U.text(w:GetFName()) or '?',flag(hovered_of,w),okv and tostring(v)
                or '?',flag(enabled_of,w))
            local up=nil
            pcall(function() up=U.valid(w:GetParent()) end)
            if not up then pcall(function()
                local t=U.valid(w:GetOuter())
                if t and U.text(t:GetFName()):find('^WidgetTree') then up=U.valid(t:GetOuter()) end
            end) end
            w=up
        end
        return table.concat(out,' < ')
    end
    function self.under(x,y)
        local lv=list_live()
        local found,lib=pcall(U.find,ENTRY_LIB)
        if not (lv and found and lib) then return nil end
        local shown=displayed(lv)
        for _,e in ipairs(shown) do
            if e:IsHovered() then
                local it=U.valid(lib:GetListItemObject(e))
                local i=it and tonumber(lv:GetIndexForItem(it))
                local k=i and i>=0 and cur.kept[i+1]
                if k then return k.row end
            end
        end
        local row,how=by_layout(lv,x,y)
        if row then
            if Debug.on or not told.layout then
                told.layout=true
                log(('region list: a click at %s,%s: %s (B40 after a scroll)'):format(tostring(x),tostring(y),how))
            end
            return row
        end
        if Debug.on or not told.under then
            told.under=true
            log(('region list: no drawn entry reads hovered at the click (pointer %s,%s; %d drawn; %s): %s (B40)')
                :format(tostring(x),tostring(y),#shown,how,hover_chain(lv)))
        end
        return nil
    end
    -- B40 round 4 (run36b 18:18:17: a click on the VIP Guard row wore it while SB's selection and the studio preview
    -- stayed on A_TK_1_Street Style): a click's row (under's answer) becomes the selection, as on SB's own lists, so
    -- the preview, the detail panel and the bar follow it. UListViewBase's BP_SetSelectedItem [V Ghidra 26123051:
    -- native pair 0x1461e87c0 (name 0x1461e7010), exec 0x143d4ae00 hands its one object to FUN_143cced90 with the
    -- list's widget at +0x820]. The open's hold (AT_HOLD) ends: the user chose the row. true when it selected the row.
    -- One line a Lua load.
    function self.pick(row)
        local lv=row and list_live()
        if not lv then return false end
        for _,k in ipairs(cur.kept) do
            if k.row==row then
                local x=row_of(k)
                if not x then return false end
                lv:BP_SetSelectedItem(x)
                cur.hold,cur.seen_ok=0,false
                once('region list: a click selects its row: the preview, the detail panel and the bar follow it (B40 '..
                    'round 4)')
                return true
            end
        end
        return false
    end
    -- Perf round 9 (run23: the page's hint line read the list 2 to 4 times a frame, f_line 12.2 KB a pass): the row
    -- selected() answered last since the last tick (each tick reads it again), else a read now.
    function self.seen()
        if cur and cur.seen_ok then return cur.seen_row end
        return self.selected()
    end
    -- S5 (game check of 30fbada4: our list 'visible yes' in Overlay_2, nothing drawn): UMG's IsVisible reads the
    -- widget's own visibility only, so each ancestor up to the pause menu with its visibility (v) and render opacity
    -- (o). A user widget's root steps to the user widget through its WidgetTree (GetOuter twice).
    local CHAIN_CAP=24
    local function chain(w)
        local out={}
        while w and #out<CHAIN_CAP do
            local up=nil
            pcall(function() up=U.valid(w:GetParent()) end)
            if not up then pcall(function()
                local t=U.valid(w:GetOuter())
                if t and U.text(t:GetFName()):find('^WidgetTree') then up=U.valid(t:GetOuter()) end
            end) end
            w=up
            if w then
                local vis,op='?','?'
                pcall(function() vis=tostring(w:GetVisibility()) end)
                pcall(function() op=('%.2f'):format(w:GetRenderOpacity()) end)
                out[#out+1]=('%s v%s o%s'):format(U.text(w:GetFName()) or '?',vis,op)
            end
        end
        return table.concat(out,' < ')
    end
    -- Our list at the open: its visibility, its canvas slot's position, size and ZOrder (or the panel of SB's list it
    -- stands in, then its ancestors: chain), its ListView's focus.
    function self.info()
        if not alive() then return 'our list gone' end
        if cur.moved then
            local lv=list_live()
            local up=U.valid(cur.moved.w) and U.valid(cur.moved.w:GetParent())
            return ("visible %s, in SB's list's %s, focus %s; up: %s"):format(lv and lv:IsVisible() and 'yes' or 'no',
                up and U.text(up:GetFName()) or '?',lv and focused(lv) and 'yes' or 'no',
                lv and chain(lv) or 'none')
        end
        local function xy(v) return v and ('%s,%s'):format(tostring(v.X),tostring(v.Y)) or '?' end
        local function get(f) local ok,v=pcall(f); return ok and v or nil end
        local sl=U.valid(cur.slot)
        local lv=list_live()
        return ('visible %s, pos %s size %s z %s, focus %s'):format(get(function() return cur.w:IsVisible() end)
            and 'yes' or 'no',xy(sl and get(function() return sl:GetPosition() end)),
            xy(sl and get(function() return sl:GetSize() end)),tostring(sl and get(function() return sl:GetZOrder() end)),
            lv and focused(lv) and 'yes' or 'no')
    end
    -- After a wear: slot's rows marked Equiped for fit (nil: its None row), on our live rows only.
    -- B38 (run34: after Mai was worn on the Custom list SB's E marker stayed on the VIP Guard row): SB's entry draws
    -- Equiped when it is made, so a mark that changed a row makes the drawn entries again. One line a Lua load.
    function self.mark(slot,fit)
        local lv=list_live()
        if not lv then return end
        local moved=false
        for _,k in ipairs(cur.kept) do
            local r=k.row
            if r.slot==slot and not r.header then
                local was=r.worn==true
                r.worn=(fit==nil and r.none==true or fit~=nil and r.fit==fit) or nil
                local x=row_of(k)
                if x then x.Equiped=r.worn==true end
                moved=moved or was~=(r.worn==true)
            end
        end
        if not moved then return end
        regen(lv)
        once('region list: a wear moved the worn row: entries made again (B38)')
    end
    -- B15: our rows' icons read again (o.icon) once framing made or dropped a pack image (closet/wiring.lua), so a
    -- shown page takes its framed squares and glyphs without a new open; fit: that fit's rows only (nil: every row).
    -- The entries made again (RegenerateAllEntries) when an icon changed. The count of rows changed.
    -- B39 (Make preview, tex: the new picture's texture): each drawn entry of the changed rows takes it on the Images
    -- that drew the old icon (List.rebrush, closet/equip/list.lua); the entries are made again only when a drawn entry
    -- had none. One line a call with tex.
    -- Review of 526fbea2: a row is known by its address (row_of: a row with none is not read). The drawn entries and
    -- their items are read under pcall, as list.reicon does: a raise leaves the page's answer whole.
    local function item_of(lib,e) return U.valid(lib:GetListItemObject(e)) end
    local function selected_of(lv) return U.valid(lv:BP_GetSelectedItem()) end
    function self.reicon(fit,tex)
        local lv=list_live()
        if not lv then return 0 end
        local n,olds=0,{}
        for _,k in ipairs(cur.kept) do
            local x=k.iconed and row_of(k) -- A row not at its turn yet reads its icon then.
            if x and k.row.fit and (fit==nil or k.row.fit==fit) then
                local p=o.icon(k.row)
                local ok,was=pcall(function() return U.text(x.IconAssetPath) end)
                if p and not (ok and was==p) then
                    x.IconAssetPath=p; n=n+1
                    olds[k.at]=ok and was or false
                end
            end
        end
        if n==0 then return 0 end
        if not tex then regen(lv); return n end
        local drawn,brushed,bare=0,0,0
        local found,lib=pcall(U.find,ENTRY_LIB)
        local got,shown=false,nil
        if found and lib then got,shown=pcall(displayed,lv) end
        local oks,sel=pcall(selected_of,lv)
        local sat=oks and sel and address_of(sel) or nil
        local lit=nil -- B42 after a picture: the selected entry and its Images given the new picture.
        for _,e in ipairs(got and shown or {}) do
            local ok,it=pcall(item_of,lib,e)
            local at=ok and it and address_of(it) or nil
            local old=nil
            if at~=nil then old=olds[at] end
            if old~=nil then
                local imgs=at==sat and {} or nil
                local m=old and List.rebrush(e,old,tex,imgs) or 0
                drawn,brushed=drawn+1,brushed+m
                if m==0 then bare=bare+1 end
                if imgs and #imgs>0 then lit={e=e,imgs=imgs} end
            end
        end
        if bare>0 then regen(lv)
        elseif lit then
            -- B42 after a picture (run36b 18:18:42: Take picture on the selected A_TK row, a glyph until then, drew
            -- its new picture dark until the selection moved): the selected entry's Images that took the picture draw
            -- white now, then at the next ticks for RegionList.LIT_FOR s (light), as after a change of the selection.
            local lk=cur.lk or {gen=-1,till=-math.huge}
            cur.lk=lk
            lk.imgs,lk.at,lk.gen,lk.e=lit.imgs,sat,cur.gen,address_of(lit.e)
            lk.till=clock()+RegionList.LIT_FOR -- light runs again at each tick until then.
            pcall(List.lit,lit.e,nil,lk,log)
            cur.calm=false
            once('region list: the selected entry given a new picture draws it white at once (B42 after a picture)')
        end
        log(('region list: %s icon read again on %d row(s): %d drawn entry(ies), %d Image(s) given the new picture, %d '
            ..'with none (B39)%s'):format(tostring(fit),n,drawn,brushed,bare,bare>0 and ': entries made again' or ''))
        return n
    end
    -- Lazy icons (perf round, feature 3): rows from (0-based) from to 2 * AHEAD on read their icon (o.icon) once;
    -- true when one of the first AHEAD (drawn now) got one, then true when any row read its icon, then true when one
    -- of the first AHEAD is still to read. Perf round 8 (run22: region 59 ms, 24 icon reads and a redraw in one tick):
    -- the reads stop at a budget after one row and go on at the next tick.
    -- Perf round 20 (run36b 18:17:57: four region passes of 16 to 18 ms as the Custom list opened; in each the icon
    -- reads ran 3 to 4 ms, then one more read imported a preview picture's full.png for about 12 ms): the reads after
    -- the first go on only while the tick is under RegionList.ICONS s from its start (wb.t0). one: a single read (the
    -- frames between two ticks, icon_step).
    local AHEAD=12
    function ahead(from,one)
        local late,read=false,false
        for i=from+1,math.min(#cur.kept,from+2*AHEAD) do
            local k=cur.kept[i]
            if not k.iconed and read and (one or clock()-wb.t0>=RegionList.ICONS) then
                return late,read,i<=from+AHEAD
            end
            if not k.iconed and not read and o.room and not o.room() and (cur.room_waits or 0)<RegionList.ROOM_WAIT then
                cur.room_waits=(cur.room_waits or 0)+1
                once('region list: icon reads wait for a pass with room (perf round 17)')
                return late,read,i<=from+AHEAD
            end
            if not k.iconed then
                cur.room_waits=0
                k.iconed,read=true,true
                local x=U.valid(k.o)
                -- An icon that raises leaves the row its glyph, logged once; the next rows still read theirs.
                local fine,p=pcall(function() return x and o.icon(k.row) end)
                if not fine then
                    once('region list: '..tostring(cur.region)..': row '..tostring(k.row.id)..' keeps its glyph: '..
                        tostring(p))
                elseif p then x.IconAssetPath=p; late=late or i<=from+AHEAD end
            end
        end
        return late,read,false
    end
    -- Perf round 20: the next lazy icon of the rows the last tick drew (ahead with one read), for the frames between
    -- two ticks (closet/equip/page.lua); the next tick makes the entries again once the drawn rows have theirs. No
    -- engine call while rows are put in, before the first draw or with every row of the window read. true when it
    -- read one.
    function self.icon_step()
        if not (cur and cur.top and not cur.late and not self.filling()) then return false end
        local due=false
        for i=cur.top+1,math.min(#cur.kept,cur.top+2*AHEAD) do
            if not cur.kept[i].iconed then due=true; break end
        end
        if not (due and list_live()) then return false end
        local fine,late,read,left=pcall(ahead,cur.top,true)
        if not fine then error(late,0) end
        if late then cur.regen=true end
        if read then
            cur.vis_left,cur.calm=left,false
            once(('region list: a tick reads icons for %.0f ms, the frames between ticks one each (perf round 20)')
                :format(RegionList.ICONS*1000))
        end
        return read
    end
    -- The index of the first row our ListView draws, or nil.
    function top(lv)
        local t=nil
        local found,lib=pcall(U.find,ENTRY_LIB)
        if not found or not lib then return nil end
        for _,e in ipairs(displayed(lv)) do
            local it=U.valid(lib:GetListItemObject(e))
            local i=it and lv:GetIndexForItem(it)
            if i and i>=0 and (not t or i<t) then t=i end
        end
        return t
    end
    -- S1 (sweep of c972e17c): the selected row of our list drew SB's stars and no name. SB's entry widget shows its
    -- selected style in a TextBlock our row object does not fill (which one is not read: its TextBlocks are logged
    -- once). On the selected row's displayed entry, while no shown TextBlock has the row's name, the one shown blank
    -- TextBlock takes it (two or more: none, the count logged once); the next selection gives that text back.
    -- Shown: the block and each parent up to the entry's root visible (UMG's IsVisible reads the widget's own
    -- visibility only), and on a WidgetSwitcher only its active page.
    -- shortcut: one-shown-blank picks the block, not its name; name it from the dump at the next game check.
    -- Perf round 17 (run34: the collector ran in region passes as the Custom sort opened): the walk's reads go through
    -- named functions under pcall, no closure a widget.
    local function shown_of(v) return v:IsVisible() end
    local function count_of(v) return tonumber(v:GetChildrenCount()) or 0 end
    local function active_of(v) return tonumber(v:GetActiveWidgetIndex()) end
    local function texts_of(e)
        local cls=U.find(TEXT)
        local out,seen={},0
        local function go(v,up)
            v=U.valid(v)
            if not v or seen>=WALK_CAP then return end
            seen=seen+1
            local ok,vis=pcall(shown_of,v)
            up=up and ok and vis==true
            if v:IsA(cls) then out[#out+1]={w=v,shown=up}; return end
            local okn,n=pcall(count_of,v)
            local oka,active=pcall(active_of,v) -- A WidgetSwitcher's shown page.
            active=oka and active or nil
            for i=0,(okn and n or 0)-1 do go(v:GetChildAt(i),up and (active==nil or active==i)) end
        end
        pcall(function() go(U.valid(e.WidgetTree).RootWidget,true) end)
        return out
    end
    local function named_back()
        for _,t in ipairs(cur and cur.named or {}) do
            pcall(function() if live(t.w,t.full) then t.w:SetText(t.was) end end)
        end
        if cur then cur.named=nil end
    end
    local function name_selected(lv)
        local sel=U.valid(lv:BP_GetSelectedItem())
        local i=sel and lv:GetIndexForItem(sel) or -1
        local k=i>=0 and cur.kept[i+1]
        local key=k or nil
        if key~=cur.named_key then named_back(); cur.named_key=key end
        local text=k and k.row.text
        if not (text and text~='') then return end
        -- Perf round 9 (run23: a walk of up to WALK_CAP widgets each read): once the selected row's name shows or was
        -- written, nothing is walked again until the selection, the first drawn row or the drawn entries change, or
        -- RENAME s went by.
        if cur.named_ok==k and cur.named_top==cur.top and cur.named_gen==cur.gen and clock()<cur.named_till then
            return
        end
        local found,lib=pcall(U.find,ENTRY_LIB)
        if not (found and lib) then return end
        local entry=nil
        for _,e in ipairs(displayed(lv)) do
            if U.valid(lib:GetListItemObject(e))==sel then entry=e end
        end
        if not entry then return end
        local blank,said={},{}
        local function done()
            cur.named_ok,cur.named_top,cur.named_gen,cur.named_till=k,cur.top,cur.gen,clock()+RegionList.RENAME
        end
        local t1=clock()
        local texts=texts_of(entry)
        walked(t1)
        -- Perf round 19: a walk that names nothing rests as one that did (RENAME s or a change), not each tick: with
        -- no blank TextBlock or several the walk ran at each tick (up to WALK_CAP widgets).
        local gen=cur.named_gen
        done()
        for _,b in ipairs(texts) do
            local t=b.w
            local s=U.text(t:GetText()) or ''
            said[#said+1]=("%s='%s' %s"):format(U.text(t:GetFName()) or '?',s,b.shown and 'shown' or 'hidden')
            if b.shown then
                if s==text then return end -- The name shows.
                if s=='' then blank[#blank+1]=t end
            end
        end
        once("region list: selected entry's texts: "..(#said>0 and table.concat(said,', ') or 'none'))
        if #blank>1 then
            once(('region list: the selected entry not named: %d shown blank TextBlocks'):format(#blank))
            return
        end
        local t=blank[1]
        if not t then return end
        cur.named={{w=t,full=full(t),was=t:GetText()}}
        t:SetText(FText(text))
        if gen~=cur.gen then
            once('region list: the selected entry named again after its entries were made again (B34)')
        end
    end
    -- B42 (closet/equip/list.lua List.lit): the selected entry of ours whose row's icon is a picture draws it white, at
    -- each change of the selected row, its entry or the drawn entries (cur.gen), then at each tick for
    -- RegionList.LIT_FOR s (SB's selected style may come over a few frames). The entry left behind keeps SB's style
    -- (List.lit). With coop closet debug on the first selected entry's tree is dumped once a Lua load (List.dump).
    local function icon_of(x) return U.text(x.IconAssetPath) end
    local function light(lv)
        local lk=cur.lk
        if not lk then lk={gen=-1,till=-math.huge}; cur.lk=lk end
        local now=clock()
        local sel=U.valid(lv:BP_GetSelectedItem())
        local at=sel and address_of(sel)
        if lk.at==at and lk.gen==cur.gen and now>=lk.till and not lk.due then return end
        lk.due=nil
        local entry=nil
        local found,lib=pcall(U.find,ENTRY_LIB)
        if at~=nil and found and lib then
            for _,e in ipairs(displayed(lv)) do
                local ok,it=pcall(item_of,lib,e)
                if ok and it and address_of(it)==at then entry=e end
            end
        end
        local eat=entry and address_of(entry)
        if lk.at~=at or lk.gen~=cur.gen or lk.e~=eat then
            if lk.imgs and #lk.imgs>0 then
                once("region list: the entry our picture left keeps SB's style, no colour given back (B42, review of "..
                    'round 18)')
            end
            lk.imgs,lk.at,lk.gen,lk.e,lk.till=nil,at,cur.gen,eat,now+RegionList.LIT_FOR
        end
        if not entry then return end
        if Debug.on and not RegionList.dumped then RegionList.dumped=true; List.dump(entry,'region list',log) end
        local i=tonumber(lv:GetIndexForItem(sel)) or -1
        local k=i>=0 and cur.kept[i+1]
        local ok,icon=pcall(icon_of,sel)
        if not (k and ok and List.picture(icon,placeholder(k.row),k.row,log)) then return end
        -- Perf round 19: the entry's first walk shares the tick's budget (room); one that waits is due at the next
        -- tick (true: no rest).
        local walk=not lk.imgs and not List.known(entry,log)
        if walk and not room() then lk.due=true; return true end
        local t1=clock()
        List.lit(entry,icon,lk,log)
        if walk then walked(t1) end
    end
    -- Stars (closet/equip/list.lua List.stars): each drawn entry of our list hides SB's grade stars once a set of drawn
    -- entries (cur.gen); one line a Lua load says how many star Images an entry had. true while entries are left.
    local function unstar(lv)
        cur.starred=cur.starred or {}
        local gen=cur.gen or 0 -- No regen yet: 0.
        for _,e in ipairs(displayed(lv)) do
            local at=address_of(e)
            if at~=nil and cur.starred[at]~=gen then
                -- An entry's first walk is about 2 to 4 ms: the next entry waits for the next tick once the tick's walks
                -- reach RegionList.BUDGET (room, perf round 19).
                if not room() then return true end
                local t1=clock()
                cur.starred[at]=gen
                local _,found=List.stars(e,true,nil,log)
                walked(t1)
                once(found>0 and ("region list: SB's grade stars hidden on our entries (%d Image(s) an entry)"):format(
                    found) or "region list: no grade_<n> Image in our entry: SB's stars stay (coop closet debug on "..
                    'dumps it)')
            end
        end
        return false
    end
    -- Rows put in once our ListView exists; the row under the cursor in SB's detail panel. After a scroll the entry
    -- widgets SB's list reuses drew the old row's text over the new one (game check of 1f93a90): a scroll makes them
    -- again (RegenerateAllEntries), once a scroll.
    -- shortcut: the reuse is not read in game (no probe of SB's entry Blueprint), remake on scroll until it is.
    -- Perf round 13 (run32: region 6.0 KB a pass idle): the row in SB's detail panel is written at each tick for
    -- List.QUIET s after the row or the panel changed (SB's refill writes over it then, as closet/equip/list.lua's
    -- rest), then checked once a List.QUIET s: written again only when the panel no longer shows it (List.holds).
    local function panel_write(row)
        local d=row and panel()
        if not d then return end
        local now,at=clock(),address_of(d)
        local dk=cur.dk
        if at~=dk.at or row~=dk.row then dk.at,dk.row,dk.hot=at,row,now+List.QUIET end
        local write=now<dk.hot
        if not write and now>=dk.next then
            dk.next=now+List.QUIET
            write=not List.holds(d,row,log)
            if not told.holds then
                told.holds=true
                log("region list: the row's detail checked once a List.QUIET s, written when SB wrote over it "..
                    '(perf round 13)')
            end
        end
        if not write then return end
        local n=List.detail(d,detail,row,function(vis) hid=hid or {d=d,full=full(d),vis=vis} end,
            cur.region=='presets' and 'presets' or 'region',log)
        -- B5: SB's empty-slot message was over our texts (List.empty_off).
        if n>0 then once(("region list: %s: SB's empty-slot detail switched to our row's texts (%d widgets)"):format(
            tostring(cur.region),n)) end
    end
    -- Perf round 13 (run32: region 6.0 KB a pass idle on the Earrings Custom page): still (the page: no input for its
    -- SENSE s, the pointer and the mouse wheel still) ticks after a calm one (every drawn row's icon read, no fill, no
    -- regen in the last RegionList.SETTLE s, the open's row in) keep the last read's first drawn row, hover and row:
    -- no drawn entry is read. SB's list texts are written again once a List.QUIET s there. Said once a Lua load.
    local function tick(still)
        if cur and not alive() then
            local c=cur
            cur=nil; detail.forget(); hid=nil; texts_back()
            -- Our ListView in SB's list (INTO) out of it when it still lives: no list of ours left over SB's.
            if c.moved and live(c.moved.w,c.moved.full) then pcall(function() c.moved.w:RemoveFromParent() end) end
            return
        end
        if not cur then return end
        cur.seen_ok=false -- The row read again at the end of this tick (selected).
        -- Perf round 6 (run20: region 22 ms, the rows, the first draw's icons and RegenerateAllEntries in one pass): a
        -- tick puts rows in or draws (icons read, entries made again), never both.
        local busy=false
        if not cur.lv then fill(); busy=true end
        local lv=list_live()
        local now=clock()
        -- Perf round 14 (run33: region 0.6 KB a pass idle on the Nano Suit Custom page: our list's count and focus
        -- read at each tick): a still tick checks them once a List.QUIET s (SB's refill and a focus taken follow input).
        if lv and (still~=true or now>=(cur.keep_at or -math.huge)) then
            cur.keep_at=now+List.QUIET
            keep(lv); lv=list_live()
        elseif lv and not told.keep then
            told.keep=true
            log("region list: our list's count and focus checked once a List.QUIET s on still ticks (perf round 14)")
        end
        local rest=still==true and lv~=nil and not busy and cur.calm==true and cur.hold<=0
            and now>=(cur.regen_at or -math.huge)+RegionList.SETTLE
        if rest and not told.rest then
            told.rest=true
            log('region list: still ticks read no drawn entry (perf round 13)')
        end
        if not rest or now>=(cur.texts_at or -math.huge) then
            cur.texts_at=now+List.QUIET
            pcall(texts_keep)
        end
        cur.calm=false
        if rest then
            cur.seen_ok,cur.calm=true,true
            return panel_write(cur.seen_row or #cur.kept==0 and cur.empty or nil)
        end
        if lv and cur.hold>0 then -- AT_HOLD: the open's row put back once the selection left it.
            cur.hold=cur.hold-1
            local p=cur.picked
            local sel=U.valid(lv:BP_GetSelectedItem())
            local s=sel and lv:GetIndexForItem(sel) or -1
            local k=s>=0 and cur.kept[s+1]
            if p and live(p.o,p.full) and not (k and k.row.id==cur.at) then
                lv:BP_SetSelectedItem(p.o)
                last_sel=nil
                log(('region list: the selection left row %s for %s after the open: put back'):format(tostring(cur.at),
                    k and tostring(k.row.id) or 'none'))
            end
        end
        -- The open's row not in yet: a chunk a tick and no draw of rows about to scroll away.
        if lv and not busy and cur.late then self.fill_step()
        elseif lv and not busy then
            local t=top(lv)
            -- B40 after a scroll: an offset of ours that moves the first drawn row is a scroll (the entries made again
            -- in this tick when they can be); a tick that set one is not calm (the next reads it back).
            local ok,moved,set=pcall(follow,lv,t)
            if not ok then once('region list: our scroll offset not set: '..tostring(moved)); moved,set=nil,false end
            if moved then cur.regen=true end
            -- Lazy icons: the rows from the first drawn one to two pages on, at the first draw, at each scroll and
            -- for rows a fill_step put in there. Perf round 8 (run22: region 59 ms): icons read or the entries made
            -- again in a tick, never both. A draw waits for the drawn rows' icons, the rows two pages on after it.
            if cur.regen and not cur.vis_left then
                cur.regen,busy=false,true
                regen(lv)
            elseif t then
                local fine,late,read,left=pcall(ahead,t)
                if not fine then error(late,0) end
                cur.vis_left=left
                if cur.top and t~=cur.top or late then cur.regen=true end
                busy=read
                if not read and cur.regen then
                    cur.regen,busy=false,true
                    regen(lv)
                end
            end
            cur.top=moved or t or cur.top
            if not busy then self.fill_step() end
            cur.calm=t~=nil and not busy and not cur.regen and not cur.vis_left and not self.filling() and not set
        end
        if lv then
            local fine,e=pcall(name_selected,lv)
            if not fine then once('region list: the selected entry not named: '..tostring(e)) end
            fine,e=pcall(light,lv)
            if not fine then once('region list: our picture not lit on the selected entry: '..tostring(e)) end
            if fine and e then cur.calm=false end -- Its walk waits for the next tick.
            -- A tick that put rows in, read icons or made the entries again hides no stars; entries left keep the
            -- next ticks reading (no rest).
            if not busy then
                fine,e=pcall(unstar,lv)
                if not fine then once("region list: SB's stars not hidden: "..tostring(e)) end
                if fine and e then cur.calm=false end
            end
        end
        local row=self.selected()
        if last_hover==false then cur.calm=false end -- No entry drawn yet: the next tick reads them.
        panel_write(row or #cur.kept==0 and cur.empty or nil)
    end
    function self.tick(still)
        wb.t0,wb.n,wb.last=clock(),0,0 -- Perf round 19: the tick's entry walks share one budget from here.
        if cur then cur.in_tick,cur.de=true,nil end
        local fine,e=pcall(tick,still)
        if cur then cur.in_tick,cur.de=false,nil end
        if not fine then error(e,0) end
    end
    -- Our list out of the pause menu, SB's detail texts back.
    function self.close()
        if not cur then return end
        local c=cur
        cur=nil
        if c.refills>0 then
            log(('region list: %s: our rows put in again %d times while it showed'):format(tostring(c.region),
                c.refills))
        end
        pcall(give_back)
        texts_back()
        if c.moved and live(c.moved.w,c.moved.full) then c.moved.w:RemoveFromParent() end
        if live(c.w,c.full) then c.w:RemoveFromParent() end
    end
    -- Every kept widget dropped; our list out of the menu while it still lives (U.valid then the full name, so a freed
    -- menu is not touched). The page forgets on a tab change with the menu kept: a list left there drew under the
    -- next open's list, two rows' texts stacked after a scroll (game check of 8f8ef9a7).
    function self.forget()
        local c=cur
        cur,hid=nil,nil
        detail.forget()
        texts_back()
        if c and c.moved and live(c.moved.w,c.moved.full) then pcall(function() c.moved.w:RemoveFromParent() end) end
        if c and live(c.w,c.full) then pcall(function() c.w:RemoveFromParent() end) end
    end
    function self.stop() self.close(); self.forget() end
    return self
end

return RegionList
