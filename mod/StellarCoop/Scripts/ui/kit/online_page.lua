-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The pause menu's Online page. SB's pause menu (WB_GameMenu_Master) maps its tabs 1 to 8 to its own pages in code, so
-- this page is SBO's own widget: a CanvasPanel added last to the master's root (its WidgetTree's RootWidget,
-- CanvasPanel_0), full screen as SB's pages are, collapsed until ui/kit/pause_tab.lua shows it on tab 9. It lays out
-- ui/kit/online_model.lua's categories for the state now where SB's Settings page has its parts (WB_Setting_Set's
-- layout): the left list, the section headers, the rows with their values and the description pane. Each kind is made
-- from SB's own Settings class (ui/kit/parts.lua's paths) with WidgetBlueprintLibrary:Create, as kit.part does. A class
-- that cannot be made or filled is drawn with UMG TextBlocks and Borders in the kit's THEME instead, one log line per
-- class at its first build saying which way it went. The mouse: the kit's pointer (ui/kit/kit.lua's, in the viewport's
-- layout units, the page's own) over the boxes the page placed its list items and rows in (Page.under). Every HOVER s
-- the item the mouse moved onto takes the focus look, as on the Sessions screen; a resting mouse never moves the
-- cursor. A left click selects the item under the mouse. Every REFRESH s it reads the state again: an online session
-- that began or ended changes the list and the rows at once, the cursor kept on its row. Inside the page: up and down
-- in the list, right or select into the rows, up and down there over the headers, back to the list; back in the list
-- closes the pause menu. In the rows, as on SB's Settings page: left and right change the focused row's value, select
-- gives a list row its next value or runs an action row, a click on a row's value part goes down on its left half and
-- up on its right half (a slider with a jump_step, the closet's: the click sets the value under it, the left button
-- held drags it, a held left or right repeats faster and faster), a click elsewhere on a row is select. Each press runs through the co-op menu's own model and
-- code (o.act: ui/kit/menu.lua's act), so both menus change a value and run a row the same way. A press the co-op
-- menu's rules refuse (a row not shown now, a range at its end, a write refused) plays SB's refusal sound and changes
-- nothing; the pane says why when there is a why. Select on a key row waits for the next key as the co-op menu does:
-- the row reads Press a key, the pane says which keys; an F-key (main/keys.lua through ui/kit/pause_tab.lua's capture)
-- is checked against the other keys by the co-op menu's own bind, Enter puts back its default, Esc or B stops the wait,
-- the mouse and the other words do nothing meanwhile. Host a session asks first (a second Select within 3 s, as Leave),
-- then hosts in place with the Create a session screen's request; Write a bug report runs in place too.
-- Guide, Find a session, Join with a code and Invite a friend (ui/kit/friend_picker.lua: the online Steam friends,
-- select invites one) open a sub-page: its rows show in place of the category's (the left list stays), back returns
-- to its row, a click on a list item shows that category. Every way out of a sub-page runs its close (leave_sub).
-- On Chat, which still needs the game's text box, it answers 'away':
-- ui/kit/pause_tab.lua closes the pause menu, then runs the row as the co-op menu does. The Test tools and the
-- developer pages stay in the co-op menu (F5), the menu for admins and debugging: the page has no row that opens it.
-- Lobby menu answers 'away'. Version is an info row.
-- The modules' blocks (o.blocks, main/input.lua: SBO's account, the staff tools) show in a category of their own, SBO,
-- before Help: each block a section, its rows option or rolling rows with their own words and press (Page.blocks).
-- A row's press may answer a function as its third value: it runs once the pause menu closed, as a row of AWAY.
-- The weather forecast (o.forecast, main/input.lua: world/weather's block) shows as a section of Display after Sky, a
-- row a region with its coming spells (Page.with_forecast); select on it does nothing but SB's refusal sound.
-- Every engine call runs in pcall on the game thread. An engine error that is not a part's own turns the page off until
-- the mod reloads with one line; the Online tab then opens the co-op menu as before. A look a part refuses is logged
-- once a kind. Only UI: no save, no SetInputMode, no Slate focus taken. main/input.lua builds it behind its own guard.
-- tests/lua/ui/kit/online_page_test.lua covers it over fakes.
local U=require('core.unreal')
local Keep=require('core.keep')
local Parts=require('ui.kit.parts')
local Model=require('ui.kit.model')
local Online=require('ui.kit.online_model')
local Join=require('core.line')
local Picker=require('ui.kit.friend_picker')
-- Slots in the rows window, the most lines it holds (11 rows of 130 in 1448; a longer category scrolls); seconds
-- between mouse looks: none, SB's own menus answer the mouse at once and a look each 0.1 s read as lag in the game;
-- seconds between two reads of the state while the page shows (an online session that began or ended).
local Page={ROWS=11,HOVER=0,REFRESH=0.25}
-- SB's Settings page in 3840 by 2160 units, read in the class exports of 26123051. WB_Setting_Set: HB_SettingRoot from
-- y 384 down to 2160 holds a 200 spacer, the left list (WB_Setting_Tab), a 120 spacer, the rows column, a 120 spacer,
-- the description pane (its slot's top padding 68). WB_Setting_Tab: the deco image (54 high), a 14 spacer, then the
-- list items (WB_Setting_TabButton: Image_Normal 100 high, SizeBox_1 356 wide in a padding of 30 each side) with a 20
-- spacer between them. The rows column, as WB_Display_Detail and WB_Graphic_Detail (the pages with section headers)
-- place it: their overlay slot's top padding 8 and bottom 200 in WB_Setting_Set, the scroll box in a padding of 60
-- (top, right, bottom); in it a header (WB_Setting_Category's SizeBox_21: 1640 by 100), a header after rows with a top
-- padding of 100 (its ScrollBoxSlot), a row (the slot classes' SizeBox_0: 1640 by 130). The rows window ends at y 1900
-- (2160 less 200 and 60), above the key hints. The slot classes' SizeBox_0 also holds a render translation of 60 on x:
-- SB draws each row 60 right of its place (shift).
Page.AT={list={x=200,y=452,pitch=120,w=416,h=100},
    rows={x=736,y=452,w=1640,h=130,head=100,band=100,bottom=1900,shift=60},
    detail={x=2556,y=452,w=780,h=1344}}
-- The value part of WB_Setting_Rolling_Slot and of WB_Setting_Slider_Slot, from the row's left edge: HorizontalBox_1
-- holds SizeBox_3 (580 wide, the title), then SizeBox_1 (960 wide after a left padding of 30, the value). Read in
-- their class exports. SB's own click button of the rolling row (Button_Action_ForClick) spans the whole row.
Page.AT.value={x=610,w=960}
Page.KINDS={'tab','header','option','rolling','slider','detail'}
-- The master's page widgets of tabs 1 to 8 (WB_Tap_Set's TabDataArray order, the tab numbers of the GameMenu logic's
-- init 0x141d90210), for the log line that says what SB's deactivate left shown.
Page.SB_PAGES={'WB_Equip_Set','WB_QuestJournal','WB_Map_Set','WB_Bag_Set','WB_NewSkill_Master','WB_Album_Set',
    'WB_Manual_Set','WB_GameMenu_Setting'}
-- The rows that still close the pause menu first: Chat needs the game's text box (typing and pasting a join code stay
-- in the co-op menu's code box for the same reason).
local AWAY={chat=true}
local COLLAPSED,HIT_TEST_INVISIBLE,SELF_HIT_TEST_INVISIBLE=1,3,4 -- ESlateVisibility.
local SHOWN={[0]='Visible','Collapsed','Hidden','HitTestInvisible','SelfHitTestInvisible'}
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary'
local BOLD='/Game/Art/Font/Bold.Bold' -- The kit's item font (ui/kit/kit.lua's GAME_FONT), for the kit's drawing.

-- A row's part: a range is a slider, a choice, a toggle or a mute row a rolling row, any other an option row (the
-- action rows, the key rows, Copy my code). A sub-page's row names its own.
function Page.kind(row)
    if row.kind then return row.kind end
    if row.key and row.min then return 'slider' end
    if row.member or row.key and row.values then return 'rolling' end
    return 'option'
end
-- A row's words, as ui/kit/menu.lua's draw makes them (w: ui/text's, gw: ui/text/guide's, ctx: online_model's). A
-- sub-page's row carries its own.
function Page.label(w,gw,row,ctx)
    if row.text then return row.text end
    if row.member then return w.lobby.set.mute:format(Join.name(row.name) or '') end
    if row.id=='guide' then return gw.row end
    if row.id=='lobby_menu' then return w.hub.lobby_menu end
    if row.id=='version' then return w.lobby.set.version end
    local label=w.row[row.id or row.key] or ''
    if row.id=='remove' then label=label:format(Join.name(ctx.stranger and ctx.stranger.name) or w.ask.someone) end
    return label
end
-- A row's value in w's words, as the co-op menu shows it, or nil (an action row: SB's own word stays). A sub-page's
-- row and a block's row: its own ('' keeps SB's word off).
function Page.value(w,row,ctx)
    if row.sub or row.block then return row.shown end
    if row.shown~=nil then return row.shown end -- A row of another model that carries its value (shop_model's lock).
    if row.id=='copy' then return ctx.code end
    if row.id=='version' then return ctx.version end
    if row.member then return w.value[row.muted and 'on' or 'off'] end
    local v=row.key and ctx.values and ctx.values[row.key]
    if v==nil or row.bind then return v end
    return Model.shown(w,row,v)
end
-- A range's place between its ends, 0 to 1.
local function percent(row,ctx)
    local n=tonumber(ctx.values and ctx.values[row.key]) or tonumber(row.default) or row.min
    return math.max(0,math.min(1,(n-row.min)/(row.max-row.min)))
end
-- A category's lines: its sections' headers ({head=id, label= a sub-page's own words or nil}) and rows ({row=row}) in
-- order.
local function lines(cat)
    local out={}
    for _,sec in ipairs(cat.sections) do
        out[#out+1]={head=sec.id,label=sec.label}
        for _,row in ipairs(sec.rows) do out[#out+1]={row=row} end
    end
    return out
end
local function first(list) for i,line in ipairs(list) do if not line.head then return i end end end
Page.lines,Page.first=lines,first -- The SBO menu's Settings tab (ui/kit/hub_settings.lua) places its cursor with them.
-- The modules' blocks as the SBO category's sections: list is o.blocks's answer, {{id=, label=, rows={{id=, text=,
-- shown=, desc=, kind= ('option' or 'rolling'), press=function(dir) -> ok, note}}}}; cache keeps each row's table by
-- block and row id, so the cursor follows a row from one draw to the next. A block with no row is left out.
function Page.blocks(list,cache)
    local sections={}
    for _,b in ipairs(list or {}) do
        local rows={}
        for _,r in ipairs(b.rows or {}) do
            local key=b.id..' '..r.id
            local row=cache[key] or {block=true,id=key}
            cache[key]=row
            row.kind,row.text,row.shown,row.desc,row.press=r.kind or 'option',r.text,r.shown or '',r.desc,r.press
            rows[#rows+1]=row
        end
        if #rows>0 then sections[#sections+1]={id=b.id,label=b.label,rows=rows} end
    end
    return sections
end
-- The categories with the SBO category of the blocks before Help (the last), when a block shows.
function Page.with_blocks(cats,sections)
    if #sections==0 then return cats end
    local at=#cats+1
    if cats[#cats] and cats[#cats].id=='help' then at=#cats end
    table.insert(cats,at,{id=Online.BLOCKS,sections=sections})
    return cats
end
-- The categories with the forecast's sections (Page.blocks's) in Display after Sky, when Display shows.
function Page.with_forecast(cats,sections)
    for _,cat in ipairs(cats) do
        if cat.id=='display' then
            local at=#cat.sections+1
            for i,sec in ipairs(cat.sections) do if sec.id=='sky' then at=i+1 end end
            for j,sec in ipairs(sections) do table.insert(cat.sections,at+j-1,sec) end
        end
    end
    return cats
end
-- The cursor (at: the layout its window scrolls in; nil is Page.AT): in the left list (list) or in the rows, its
-- category, its line in that category and the first line shown (top).
function Page.cursor() return {list=true,cat=1,row=2,top=0} end
-- The lines of list shown from line top+1 down the rows window, as SB's Settings rows: each line's index i, its y and
-- its height h. A header is head high with a band above it unless it is the first line shown, a row h high; the lines
-- that end inside the window.
function Page.place(list,top,at)
    local A,out=(at or Page.AT).rows,{}
    local y=A.y
    for i=top+1,#list do
        local h=list[i].head and A.head or A.h
        if list[i].head and i>top+1 then y=y+A.band end
        if y+h>A.bottom or #out==Page.ROWS then break end
        out[#out+1]={i=i,y=y,h=h}
        y=y+h
    end
    return out
end
-- Keeps the cursor's line in view with one line around it (a header above the first row shows), the window filled down
-- to the category's last line.
local function scroll(cur,list)
    local function last(top) return top+#Page.place(list,top,cur.at) end
    local top=cur.top
    while top>0 and last(top-1)>=#list do top=top-1 end
    if cur.row<=top+1 then top=math.max(0,cur.row-2)
    else while top<cur.row-1 and last(top)<math.min(#list,cur.row+1) do top=top+1 end end
    cur.top=top
end
-- A navigation word ('up', 'down', 'left', 'right', 'select', 'back') over cats (online_model's categories now): the
-- cursor moves (up and down wrap; in the rows they skip the headers); right or select goes into the rows, on the
-- first one; back goes from the rows to the list. 'close' for back in the list, else nil. In the rows, left, right
-- and select are presses on the row (Page.press): the page's nav runs them, this does nothing with them.
function Page.move(cur,cats,word)
    if #cats==0 then return word=='back' and 'close' or nil end
    cur.cat=math.max(1,math.min(cur.cat,#cats))
    local list=lines(cats[cur.cat])
    if cur.list then
        if word=='up' or word=='down' then
            cur.cat=(cur.cat-1+(word=='up' and -1 or 1))%#cats+1
            cur.row,cur.top=first(lines(cats[cur.cat])),0
        elseif word=='right' or word=='select' then cur.list,cur.row,cur.top=false,first(list),0
        elseif word=='back' then return 'close' end
        return nil
    end
    if not list[cur.row] or list[cur.row].head then cur.row=first(list) end -- The rows changed meanwhile.
    if word=='up' or word=='down' then
        repeat cur.row=(cur.row-1+(word=='up' and -1 or 1))%#list+1 until not list[cur.row].head
        scroll(cur,list)
    elseif word=='back' then cur.list=true end
    return nil
end
-- The mouse wheel's notches n (up positive) over cats: the cursor walks the rows one row a notch (from the list, onto
-- the first row first), stopping at the first and the last row; the window follows it (scroll), so the mouse reaches
-- the rows below the window. true when the cursor moved.
function Page.wheel(cur,cats,n)
    if #cats==0 or n==0 then return false end
    cur.cat=math.max(1,math.min(cur.cat,#cats))
    local list=lines(cats[cur.cat])
    if not first(list) then return false end
    local was=not cur.list and cur.row
    local steps=math.abs(n)
    if cur.list or not list[cur.row] or list[cur.row].head then -- The first notch lands on the first row.
        cur.list,cur.row,steps=false,first(list),steps-1
    end
    local dir=n>0 and -1 or 1
    for _=1,steps do
        local i=cur.row+dir
        while list[i] and list[i].head do i=i+dir end
        if not list[i] then break end
        cur.row=i
    end
    scroll(cur,list)
    return cur.row~=was
end
-- What a press (word: 'select', 'left' or 'right') asks of a row: 'change' and -1 or 1 for left or right on a setting
-- row with values or a range; 'select' for select on any other row and for left or right on a mute row (drawn as a
-- two-value row: the arrows mute or unmute); 'sub' and -1 or 1 for select on a sub-page's row and for left or right on
-- its rolling rows; else nil (left or right on an action or key row).
function Page.press(row,word)
    if word~='select' and word~='left' and word~='right' then return nil end
    if row.sub or row.block then -- A sub-page's or a block's row: its own press (left and right on a rolling one only).
        if word=='select' or row.kind=='rolling' then return 'sub',word=='left' and -1 or 1 end
        return nil
    end
    if row.member or word=='select' then return 'select' end
    if row.key and not row.bind then return 'change',word=='left' and -1 or 1 end
end
-- The co-op menu's answer to a press on row (Page.press's how and dir) at now: online_model's owner of the row points
-- at it, then changes or selects it. action, key, text (model.lua's), or nil: no owner, the row not shown now (the
-- session ended, the code went), a range at its end, a confirm whose row went. The SBO menu's Settings tab shares it.
function Page.ask(model,ctx,row,how,dir,now)
    local m=model.owner(row)
    if not m then return nil end
    m.point(ctx,row)
    if m.current(ctx)~=row then return nil end
    if how=='change' then return m.change(ctx,ctx.values,dir) end
    return m.select(ctx,now,ctx.values)
end
-- What a word does while a key row waits for its key: 'stop' (back), 'Enter' (select: the default), else nil.
function Page.wait(word) return word=='back' and 'stop' or word=='select' and 'Enter' or nil end
-- The cursor on row (by identity) in category id, after the categories changed (a row shown or hidden, the session's
-- categories gone); a row gone (or none) puts it on its category's first row.
function Page.keep(cur,cats,id,row)
    if #cats==0 then return end
    for i,cat in ipairs(cats) do if cat.id==id then cur.cat=i end end
    cur.cat=math.min(cur.cat,#cats)
    local list=lines(cats[cur.cat])
    cur.row=first(list)
    for i,line in ipairs(list) do if row~=nil and line.row==row then cur.row=i end end
    scroll(cur,list)
end
-- The press a left click at x (the page's units) makes on row: left or right on the two halves of a rolling or slider
-- row's value part (Page.AT.value, where SB draws it), select elsewhere on the row.
function Page.word_at(row,x,at)
    at=at or Page.AT
    local V=at.value or Page.AT.value
    local from,w=at.rows.x+at.rows.shift+V.x,V.w
    if Page.kind(row)=='option' or x<from or x>=from+w then return 'select' end
    return x<from+w/2 and 'left' or 'right'
end
-- The steps (row.jump_step each, in the units of row.min, row.max and row.default: a row whose owner takes many
-- steps in one change) from a slider row's value to the value under x on its value part (Page.AT.value), rounded;
-- nil for a row with no jump_step (the co-op menu's ranges: the halves step) or an x off the value part (clamp:
-- an x off it counts as its nearest end, a drag's). shortcut: the whole value part counts as the track (SB's bar in it
-- is not measured), tune it at a game check.
function Page.jump(row,x,at,clamp)
    local step=tonumber(row.jump_step)
    if Page.kind(row)~='slider' or not step or step<=0 or not row.min or not row.max then return nil end
    at=at or Page.AT
    local V=at.value or Page.AT.value
    local from=at.rows.x+at.rows.shift+V.x
    if not clamp and (x<from or x>=from+V.w) then return nil end
    local f=math.max(0,math.min(1,(x-from)/V.w))
    local n=(row.min+f*(row.max-row.min)-(tonumber(row.default) or row.min))/step
    return n>=0 and math.floor(n+0.5) or -math.floor(-n+0.5)
end
-- A left or right held on a slider row repeats: none for wait s (its press made one step), then slow steps a second
-- rising to fast over ramp s. Page.repeats(held): the steps made after held s.
Page.REPEAT={wait=0.4,slow=6,fast=40,ramp=2}
function Page.repeats(held)
    local R=Page.REPEAT
    local u=held-R.wait
    if u<=0 then return 0 end
    local a=(R.fast-R.slow)/R.ramp
    if u<=R.ramp then return math.floor(R.slow*u+a*u*u/2) end
    return math.floor(R.slow*R.ramp+a*R.ramp*R.ramp/2+R.fast*(u-R.ramp))
end
-- What is under x, y (the kit's pointer, in the page's units) in the boxes SB draws the page's parts in: 'list' and the
-- category, or 'row' and the slot of a row (a header's slot is no row), or nil.
function Page.under(cats,cur,x,y,at)
    at=at or Page.AT
    local L,R=at.list,at.rows
    for i=1,L and #cats or 0 do
        local top=L.y+(i-1)*L.pitch
        if x>=L.x and x<L.x+L.w and y>=top and y<top+L.h then return 'list',i end
    end
    local list=cats[cur.cat] and lines(cats[cur.cat]) or {}
    local from=R.x+R.shift
    for i,p in ipairs(Page.place(list,cur.top,at)) do
        if not list[p.i].head and x>=from and x<from+R.w and y>=p.y and y<p.y+p.h then return 'row',i end
    end
end
-- The categories as one: a header per category (its label) over its rows, for a layout with no list (at.list nil).
-- Categories with no row are left out; a flat set stays as it is.
function Page.flat(cats,w)
    if #cats==1 and cats[1].flat then return cats end
    local secs={}
    for _,cat in ipairs(cats) do
        local rows={}
        for _,sec in ipairs(cat.sections) do for _,row in ipairs(sec.rows) do rows[#rows+1]=row end end
        if #rows>0 then secs[#secs+1]={id=cat.id,label=cat.label or w.online_page.cat[cat.id] or cat.id,rows=rows} end
    end
    return {{id='flat',flat=true,sections=secs}}
end
-- What to draw: list {kind='tab', label=, look=} per category; rows, one per slot ({kind='header', head=true,
-- label=, y=}, {kind=, label=, value=, percent= (a slider's), row=, look=, y=} or false; y: Page.place's); detail
-- {title=, desc=}. look:
-- 'focus' (the cursor), 'select' (the category the rows show while the cursor is in them, and the list item under
-- the mouse, cur.over) or 'normal'. The pane's description is the last press's note
-- (cur.note: a confirm's question, a refusal's why, the reload note) while the cursor is in the rows, else the
-- row's own (a sub-page's row.desc). A header shows its section's label when it has one (a sub-page's).
function Page.specs(cats,cur,w,gw,ctx,at)
    at=at or Page.AT
    if not at.list then cats=Page.flat(cats,w) end
    local out={list={},rows={},detail={title='',desc=''}}
    if #cats==0 then
        for i=1,Page.ROWS do out.rows[i]=false end
        return out
    end
    cur.cat=math.max(1,math.min(cur.cat,#cats))
    for i,cat in ipairs(at.list and cats or {}) do
        out.list[i]={kind='tab',label=cat.label or w.online_page.cat[cat.id] or cat.id,
            -- As SB's Settings list: the white box is the cursor's alone; an item under the mouse only turns white.
            look=i==cur.cat and (cur.list and 'focus' or 'select') or i==cur.over and 'select' or 'normal'}
    end
    local list=lines(cats[cur.cat])
    local placed=Page.place(list,cur.top,at)
    for i=1,Page.ROWS do
        local p=placed[i]
        local line=p and list[p.i]
        if not line then out.rows[i]=false
        elseif line.head then
            out.rows[i]={kind='header',head=true,label=line.label or w.online_page.sec[line.head] or line.head,y=p.y}
        else
            local row=line.row
            local s={kind=Page.kind(row),row=row,label=Page.label(w,gw,row,ctx),value=Page.value(w,row,ctx),
                look=(not cur.list and p.i==cur.row) and 'focus' or 'normal',y=p.y}
            if row.bind and row.key==cur.capturing then s.value=w.press end -- Waiting for a key, as in the co-op menu.
            if s.kind=='slider' then s.percent=percent(row,ctx) end
            out.rows[i]=s
        end
    end
    -- The F5 menu's rows have no description today: the pane shows the name alone, its media part collapsed (draw).
    local line=not cur.list and list[cur.row]
    out.detail.title=line and line.row and Page.label(w,gw,line.row,ctx) or out.list[cur.cat] and out.list[cur.cat].label or ''
    out.detail.desc=not cur.list and (cur.note or line and line.row and line.row.desc) or ''
    return out
end

-- A class by its asset's path, as ui/kit/pause_tab.lua's class_of: the keep's when it serves it, else in memory, else
-- loaded.
local function class_of(asset)
    if Keep.serves(asset..'_C') then return assert(Keep.get(asset..'_C'),asset..' is not in memory') end
    local class=U.valid(StaticFindObject(asset..'_C'))
    if class then return class end
    pcall(LoadAsset,asset)
    return assert(U.valid(StaticFindObject(asset..'_C')),asset..' is not in this game build')
end
-- Each kind's fill of SB's part: before it enters the canvas (the Blueprint's own text properties, which its
-- PreConstruct may copy) and after (its TextBlocks and calls), from the class exports of 26123051.
local function text_of(w,name) return assert(U.valid(w[name]),'no '..name) end
local FILL={
    tab={before=function(w,s) w.TabName=FText(s.label) end,
        after=function(w,s) text_of(w,'Text_side_name'):SetText(FText(s.label)) end},
    header={before=function(w,s) w.Category_Name=FText(s.label) end},
    -- No value: Text_ItemValue keeps SB's own word (UI_Accept).
    option={before=function(w,s)
        w.Text_TitleValue=FText(s.label)
        if s.value then w.Text_ItemValue=FText(s.value) end
    end,after=function(w,s)
        -- s.info: a row that only shows a value hides SB's popup icon ('icon', texture Common/icon_Out in
        -- WB_Setting_Button_Slot's tree); ESlateVisibility Hidden (2) keeps the row's layout.
        if s.info then for _,n in ipairs({'icon','icon_ar'}) do if U.valid(w[n]) then w[n]:SetVisibility(2) end end end
    end},
    rolling={before=function(w,s)
        w.Text_TitleValue=FText(s.label)
        w.Text_ItemValue=FText(s.value or '')
    end,after=function(w,s)
        text_of(w,'Text_Title'):SetText(FText(s.label))
        text_of(w,'Text_Btn_name'):SetText(FText(s.value or ''))
    end},
    slider={before=function(w,s)
        w.TextTitleValue=FText(s.label)
        w.CurrentPercent=s.percent
        w.ItemTextRange={Min=s.row.min,Max=s.row.max}
    end,after=function(w,s)
        w:UpdatePercentOffset(s.percent)
        text_of(w,'Text_VolumeValue'):SetText(FText(s.value or ''))
    end},
    detail={before=function() end,after=function(w,s)
        text_of(w,'Text_ItemName'):SetText(FText(s.title))
        text_of(w,'Text_Desc'):SetText(FText(s.desc))
    end},
}
Page.FILL=FILL -- ui/kit/rows.lua makes the same parts with the same fills.
-- o: {log=function(line) ([PT] lines), words=function() ui/text's words now, guide_words=function() ui/text/guide's,
-- ctx=function() online_model's ctx (mode, chat, code, stranger, values, members), theme=ui/kit/kit.lua's
-- THEME, pointer=function() the mouse in the viewport's layout units (ui/kit/kit.lua's pointer): x, y, or nil,
-- act=function(action, key, text, ctx) the co-op menu's run of what its model answered (ui/kit/menu.lua's act): ok,
-- note, bind=function(key, name) the co-op menu's take of a key pressed for a key row (ui/kit/menu.lua's bind):
-- taken, written, note, sessions=function() the Sessions screen (online/session/ui/sessions.lua: its enter, texts and
-- ask) or nil while the online sessions are off, code=function() the code box (online/session/join.lua's Join.box:
-- its chars and join) or nil while they are off, link=function() core/link.lua's link or nil (the friend picker's),
-- model= the arrangement drawn (online_model's by default; ui/kit/shop_model.lua's for the Shop page), away_rows= a set
-- of more answers that close the pause menu first (shop_model's AWAY), mouse_wheel=function() main/boot.lua's
-- M.mouse_wheel: the wheel's notches since the last call, up positive, or nil, forecast=function() the weather's block
-- maker (function(words) -> a Page.blocks block or nil) or nil while the weather is off}.
function Page.new(o)
    local log,theme=o.log,o.theme
    local AT=o.at or Page.AT
    local wanted={}
    for _,kind in ipairs(Page.KINDS) do wanted[#wanted+1]=Parts.CLASS[kind] end
    Keep.want(wanted)
    local model=o.model or Online.new()
    local LIST=o.model and o.model.LIST or #Online.CATEGORIES -- The most categories a state shows.
    local away_rows=o.away_rows or {}
    local self={}
    local off=nil -- Why the page is off for the Lua load, or nil.
    local master,tree,canvas=nil,nil,nil
    -- A cursor at the start: in the layout it scrolls in, in the rows when there is no list to be in.
    local function start()
        local c=Page.cursor()
        c.at,c.list=AT,AT.list~=nil
        return c
    end
    local shown,cur,ctx,cats=false,start(),{},{}
    local slots={list={},rows={}}
    -- The item under the mouse at the last look ('list1', 'row3'; nil: none; false: no look yet); when to look again.
    local hover,hover_at=false,0
    local hover_x,hover_y=nil,nil -- The pointer at the last look: only a moved pointer looks again.
    local refresh_at=0 -- When the state is read again (tick); 0 at each show.
    -- The slider row a left press began on ({row, id}; false: a press on anything else; nil: up); the direction held
    -- ({word, since, done}) and whether none was held since the show (hold).
    local dragging,holding,released=nil,nil,false
    -- The kit's sounds by name. 'wheel_move' is ui_move, the wave SB's Settings list item holds in its Movesound
    -- animation: a list item reached by the mouse or the keys. 'tab' is the FocusChangedSound of SB's Settings list
    -- and rows: a row reached, and a click that shows another category.
    local sound=o.sound or function() end
    local broken,said,refused={},{},{} -- Kinds drawn by the kit; class lines said; look refusals said.
    local built_at,made=nil,{sb=0,kit=0} -- The clock of a build whose first draw is not logged yet; parts it made.
    local function short(kind) return Parts.CLASS[kind]:match('[^.]+$') end
    local function new_widget(class)
        local w=U.valid(StaticConstructObject(U.find('/Script/UMG.'..class),tree))
        return assert(w,'no '..class..' made')
    end
    local function put(w,x,y,width,height)
        local slot=assert(U.valid(canvas:AddChildToCanvas(w)),'the page canvas took no '..tostring(w))
        slot:SetPosition({X=x,Y=y})
        if width then slot:SetSize({X=width,Y=height}) else slot:SetAutoSize(true) end
    end
    -- The kit's drawing of a kind, in place of SB's part: a clear back, a Beta bar and the words.
    local function text(str,color,size,x,y)
        local t=new_widget('TextBlock')
        t:SetVisibility(HIT_TEST_INVISIBLE)
        pcall(function() -- The kit's font when the keep holds it; the size either way, or the default font.
            local font=U.value_of(t.Font)
            if Keep.serves(BOLD) then font.FontObject=Keep.get(BOLD) end
            font.Size=size
        end)
        t:SetText(FText(str or ''))
        t:SetColorAndOpacity({SpecifiedColor=color,ColorUseRule=0})
        put(t,x,y)
        return t
    end
    local function border(color,x,y,width,height)
        local b=new_widget('Border')
        b:SetVisibility(HIT_TEST_INVISIBLE)
        b:SetBrushColor(color)
        put(b,x,y,width,height)
        return b
    end
    local function drawn(kind,s,x,y)
        local rec={kind=kind,kit=true,look='normal',widgets={}}
        local function keep(w) rec.widgets[#rec.widgets+1]=w; return w end
        if kind=='detail' then
            rec.title=keep(text(s.title,theme.text,40,x,y))
            rec.desc=keep(text(s.desc,theme.grey,34,x,y+90))
            return rec
        end
        if kind=='header' then
            keep(text(s.label,theme.grey,34,x+36,y+30))
            return rec
        end
        local at=kind=='tab' and AT.list or AT.rows
        if kind~='tab' then x=x+at.shift end -- Where SB draws its row, so the mouse boxes hold.
        rec.back=keep(border(theme.clear,x,y,at.w,at.h-10))
        rec.bar=keep(border(theme.beta,x,y,6,at.h-10))
        rec.bar:SetVisibility(COLLAPSED)
        keep(text(s.label,theme.text,kind=='tab' and 34 or 40,x+36,y+24))
        if kind~='tab' then keep(text(s.value or '',theme.text,40,x+at.w-600,y+24)) end
        return rec
    end
    -- A part of kind at x, y from spec s: SB's, or the kit's drawing once SB's class failed. An error in the kit's
    -- drawing is the page's (the caller's pcall).
    local function make(kind,s,x,y)
        if not broken[kind] then
            local w
            local ok,why=pcall(function()
                local pc=assert(U.controller(),'no player controller')
                w=assert(U.valid(U.find(WIDGETS):Create(pc,class_of(Parts.ASSET[kind]),pc)),'Create gave no widget')
                w:SetVisibility(HIT_TEST_INVISIBLE)
                FILL[kind].before(w,s)
                put(w,x,y)
                if FILL[kind].after then FILL[kind].after(w,s) end
            end)
            if ok then
                if not said[kind] then said[kind]=true; log('online page: '..short(kind)..' built from SB\'s class') end
                made.sb=made.sb+1
                return {kind=kind,o=w,look='normal',widgets={w}} -- Construct played Normal.
            end
            if w then pcall(function() w:RemoveFromParent() end) end
            broken[kind],said[kind]=true,true
            log('online page: '..short(kind)..' not built ('..U.why(why)..'); the kit\'s drawing in its place')
        end
        made.kit=made.kit+1
        return drawn(kind,s,x,y)
    end
    local function drop(rec)
        for _,w in ipairs(rec.widgets) do pcall(function() if U.valid(w) then w:RemoveFromParent() end end) end
    end
    -- A call on SB's part; a refusal logged once a what (its kind's look, the pane's words).
    local function call(what,f)
        local ok,why=pcall(f)
        if not ok and not refused[what] then
            refused[what]=true
            log('online page: '..what..' refused: '..U.why(why))
        end
    end
    -- A part's look, on change only. SB's tab: PlayFocusAnim, or StopFocusAnim then Select or SetNormal; SB's rows:
    -- EventNotification StateFocus or StateNormal; the kit's: the focus tint and the Beta bar.
    local function look(rec,want)
        if rec.look==want then return end
        rec.look=want
        local w=rec.o
        call(rec.kind..' look',function()
            if rec.kit then
                if rec.back then rec.back:SetBrushColor(want=='focus' and theme.focus or theme.clear) end
                if rec.bar then rec.bar:SetVisibility(want=='normal' and COLLAPSED or HIT_TEST_INVISIBLE) end
            elseif rec.kind=='tab' then
                if want=='focus' then w:PlayFocusAnim()
                else
                    w:StopFocusAnim()
                    if want=='select' then w:Select() else w:SetNormal() end
                end
            elseif rec.kind~='header' then w:EventNotification(want=='focus' and 'StateFocus' or 'StateNormal') end
        end)
    end
    -- Slot i of set as spec s at x, y: made again when its kind, words, value or place changed.
    local function sync(set,i,s,x,y)
        local sig=s and table.concat({s.kind,s.label or '',tostring(s.value),tostring(s.percent),x,y},'|')
        local have=set[i]
        if have and have.sig~=sig then drop(have); set[i],have=nil,nil end
        if s and not have then
            have=make(s.kind,s,x,y)
            have.sig,set[i]=sig,have
        end
        if have then look(have,s.look or 'normal') end
    end
    -- A press the co-op menu's rules refuse: SB's refusal sound, nothing changed, the why in the pane (or none).
    local function refuse(n) sound('refuse'); cur.note=n end
    -- The sub-pages: a row of the page (Guide, Find a session, Join with a code) shows its own rows in place of its
    -- category's while the cursor is in them (cur.sub: {id=, row= the row that opened it, rows= its rows by id}); back
    -- returns to that row. A sub-page's row is made once (sub_row) and keeps its table at each draw, so keep, where and
    -- moved follow it as they follow the model's rows. Each sub-page: open (nil, or a function: true when it can show),
    -- sections (sub, w, gw, the row that opened it: its sections now, nil when it cannot show any more), press (sub,
    -- row, dir, now: act's answer).
    local function sub_row(sub,id,fields)
        local row=sub.rows[id] or {sub=sub.id,id=id}
        sub.rows[id]=row
        for k,v in pairs(fields) do row[k]=v end
        return row
    end
    local subs={}
    -- The guide's pages (ui/text/guide.lua's): one row a page with its title, its body in the pane. The pane's
    -- description wraps: WB_Setting_SlotDetail's Text_Desc is a RichTextBlock with AutoWrapText true in
    -- SettingDetail_ScrollBox (its scroll bar collapsed), SizeBox_Contents 780 by 1344 (the class export of 26123051).
    -- Its header and 9 rows fit the rows window. Select on a page runs nothing: SB's refusal sound, as on Version.
    subs.guide={sections=function(sub,w,gw,opener)
        local rows={}
        for i,p in ipairs(gw.pages) do rows[i]=sub_row(sub,'p'..i,{kind='option',text=p.title,shown='',desc=p.body}) end
        return {{id='guide',label=Page.label(w,gw,opener,ctx),rows=rows}}
    end,press=function() refuse(); return nil end}
    -- Find a session through the Sessions screen's own tab, searches and joins (o.sessions): Search (left or right:
    -- the other tab and its search), Refresh (the screen's word: SB's Cancel while our search runs), then a header
    -- naming the tab (or the status while no row shows) over one row a session with its value, its details in the pane.
    -- The status and our version in the pane on Search and Refresh. A join asked answers 'close': the pause menu closes
    -- and the join goes on over the game, as the screen closes after its join. The rows follow the list each REFRESH s.
    local function sessions() return o.sessions and o.sessions() end
    subs.find={open=function()
        local s=sessions()
        return s~=nil and s.enter()==true
    end,sections=function(sub,w,gw,opener)
        local s=sessions()
        if not s then return nil end
        local t=s.texts()
        local about=(t.status~='' and t.status..'\n' or '')..t.footer
        local rows={}
        for i,r in ipairs(t.rows) do
            rows[i]=sub_row(sub,'lobby '..r.lobby,{kind='option',text=r.name,shown=r.value,desc=r.details,i=i})
        end
        return {{id='find',label=Page.label(w,gw,opener,ctx),rows={
                sub_row(sub,'tab',{kind='rolling',text=w.lobby.row.search,shown=t.tab,desc=about}),
                sub_row(sub,'refresh',{kind='option',text=t.refresh,desc=about})}},
            {id='list',label=(#rows>0 or t.status=='') and t.tab or t.status,rows=rows}}
    end,press=function(_,row)
        local s=sessions()
        if not s then refuse(); return nil end
        if row.id=='tab' then
            s.ask('tab')
            sound('change')
        elseif row.id=='refresh' then
            if s.ask('refresh') then sound('confirm') else refuse() end -- The pane keeps the status: the seconds left.
        elseif s.ask('join',row.i) then
            sound('confirm')
            return 'close'
        else refuse() end
        return nil
    end}
    -- Join with a code through the code box's own check and join (o.code): seven places, left and right through the
    -- characters a code is made of (from no character: right gives the first one, left the last), then Join with the
    -- code they make (Link.join_code's shape, _ for a place not picked). The box's check refuses with its words in the
    -- pane. A join asked answers 'close': the pause menu closes and the join goes on over the game, as the box closes
    -- after its join. The places start empty at each open.
    local function code_box() return o.code and o.code() end
    subs.join_code={open=function()
        local c=code_box()
        return c~=nil and type(c.chars())=='string'
    end,sections=function(sub,w,gw,opener)
        local c=code_box()
        if not c then return nil end
        local chars=c.chars()
        sub.code=sub.code or {}
        local shown,rows={},{}
        for n=1,7 do
            local k=sub.code[n]
            shown[n]=k and chars:sub(k,k) or '_'
            rows[n]=sub_row(sub,'c'..n,{kind='rolling',text=tostring(n),shown=shown[n],desc=w.join.bad,n=n})
        end
        local text=table.concat(shown,'',1,3)..'-'..table.concat(shown,'',4,7)
        rows[8]=sub_row(sub,'join',{kind='option',text=w.join.join,shown=text,code=text})
        return {{id='join_code',label=Page.label(w,gw,opener,ctx),rows=rows}}
    end,press=function(sub,row,dir)
        local c=code_box()
        if not c then refuse(); return nil end
        if row.n then
            local k,count=sub.code[row.n],#c.chars()
            sub.code[row.n]=k and (k-1+dir)%count+1 or (dir>0 and 1 or count)
            sound('change')
            return nil
        end
        local ok,why=c.join(row.code)
        if ok then
            sound('confirm')
            return 'close'
        end
        refuse(why)
        return nil
    end}
    -- Invite a friend through the friend picker (ui/kit/friend_picker.lua): a header, then one row a friend with her
    -- state, or one row for a note (reading, none online) or for Steam's overlay (no link, no answer). Select on a
    -- friend invites her, the note in the pane; on the overlay row it runs the co-op menu's invite (Steam's overlay) in
    -- place, as the row did before the picker. close: friends stop (leave_sub, on every way out).
    local picking=nil -- The open picker, or nil.
    subs.invite={open=function()
        if picking then picking.close() end
        picking=Picker.new{link=o.link or function() end,words=o.words}
        picking.open(os.clock())
        return true
    end,sections=function(sub,w)
        if not picking then return nil end
        local rows={}
        for i,item in ipairs(picking.items(os.clock())) do
            rows[i]=sub_row(sub,item.id..(item.pal and item.pal.id or ''),
                {kind='option',text=item.text,shown=item.value or '',desc=item.text,item=item})
        end
        return {{id='invite',label=w.picker.title,rows=rows}}
    end,press=function(_,row)
        if not picking then refuse(); return nil end
        local ok,note,how=picking.press(row.item)
        if how=='overlay' then
            ctx=o.ctx()
            local done,n=o.act('invite',nil,nil,ctx)
            cur.note=n
            sound(done and 'confirm' or 'refuse')
        elseif ok then
            cur.note=note
            sound('confirm')
        else refuse() end
        return nil
    end,close=function()
        if picking then picking.close() end
        picking=nil
    end}
    -- The sub-page sub (the cursor's by default) left: its close, when it has one.
    local function leave_sub(sub)
        sub=sub or cur.sub
        if sub and subs[sub.id].close then subs[sub.id].close() end
    end
    -- online_model's categories for the ctx now, the sub-page in its opener's category (the cursor's). No sub-page any
    -- more when no category lists its opener (an online session began) or it cannot show: keep then puts the cursor on
    -- the category's first row.
    local block_rows={}
    local function categories()
        local list=model.categories(ctx)
        if not AT.list then return Page.flat(list,o.words()) end -- No sub-pages with no list: one folded set.
        list=Page.with_blocks(list,Page.blocks(o.blocks and o.blocks(o.words()),block_rows))
        local forecast=o.forecast and o.forecast()
        if forecast then list=Page.with_forecast(list,Page.blocks({forecast(o.words())},block_rows)) end
        local sub=cur.sub
        if not sub then return list end
        cur.sub=nil
        local function find()
            for i,cat in ipairs(list) do
                for _,sec in ipairs(cat.sections) do
                    for _,row in ipairs(sec.rows) do
                        if row==sub.row then
                            local sections=subs[sub.id].sections(sub,o.words(),o.guide_words(),row)
                            if sections then cur.sub,cur.cat,list[i]=sub,i,{id=cat.id,sections=sections} end
                            return
                        end
                    end
                end
            end
        end
        find()
        if not cur.sub then leave_sub(sub) end -- Dropped: an online session began or ended.
        return list
    end
    local function draw()
        local w,gw=o.words(),o.guide_words()
        cats=categories()
        local s=Page.specs(cats,cur,w,gw,ctx,AT)
        local A=AT
        if A.list then
            for i=1,LIST do sync(slots.list,i,s.list[i],A.list.x,A.list.y+(i-1)*A.list.pitch) end
        end
        for i=1,Page.ROWS do sync(slots.rows,i,s.rows[i],A.rows.x,s.rows[i] and s.rows[i].y) end
        local d=slots.detail
        if not A.detail then -- No pane in this layout.
        elseif not d then
            d=make('detail',s.detail,A.detail.x,A.detail.y)
            d.title_now,d.desc_now,slots.detail=s.detail.title,s.detail.desc,d
            -- No item of the page has media (the F5 menu has none). SB's pane keeps its media part above the title:
            -- WB_Setting_SlotDetail's Thumbnail (an Image, 780 by 468, in OL_Thumbnail, the first slot of
            -- VerticalBox_235). Collapsed, the title moves up.
            if not d.kit then
                call('detail media',function()
                    assert(U.valid(d.o.Thumbnail),'no Thumbnail'):SetVisibility(COLLAPSED)
                end)
            end
        elseif d.title_now~=s.detail.title or d.desc_now~=s.detail.desc then
            d.title_now,d.desc_now=s.detail.title,s.detail.desc
            if d.kit then
                d.title:SetText(FText(s.detail.title))
                d.desc:SetText(FText(s.detail.desc))
            else call('detail words',function() FILL.detail.after(d.o,s.detail) end) end
        end
        if built_at then
            log(string.format('online page: built in %.0f ms: %d SB parts, %d drawn by the kit',
                (os.clock()-built_at)*1000,made.sb,made.kit))
            built_at=nil
        end
    end
    local function fail(why)
        off=U.why(why)
        shown=false
        pcall(leave_sub)
        pcall(function() if U.valid(canvas) then canvas:SetVisibility(COLLAPSED) end end)
        log('online page: off until the mod reloads: '..off..'; the Online tab opens the co-op menu as before')
    end
    -- The page in this pause menu (m, its WB_GameMenu_Master): its canvas, once a master. true, or false and why (the
    -- page is then off).
    function self.build(m)
        if off then return false,off end
        if canvas and master and U.valid(canvas) and U.valid(m) and U.address(m)==U.address(master) then return true end
        self.forget()
        local started=os.clock()
        local ok,why=pcall(function()
            tree=assert(U.valid(m.WidgetTree),'the pause menu has no WidgetTree')
            local root=assert(U.valid(tree.RootWidget),'its WidgetTree has no root widget')
            canvas=new_widget('CanvasPanel')
            canvas:SetVisibility(COLLAPSED)
            local slot=assert(U.valid(root:AddChildToCanvas(canvas)),'the root widget took no canvas')
            slot:SetAnchors({Minimum={X=0,Y=0},Maximum={X=1,Y=1}})
            slot:SetOffsets({Left=0,Top=0,Right=0,Bottom=0})
            master=m
        end)
        if not ok then
            fail(why)
            return false,off
        end
        built_at,made=started,{sb=0,kit=0}
        return true
    end
    -- Shown (its parts drawn for the state now, the cursor on the first category, no confirm pending) or collapsed.
    function self.show(on)
        leave_sub() -- Shown again or collapsed: the cursor starts over.
        cur.sub=nil
        if off or not canvas then shown=false; return end
        local ok,why=pcall(function()
            if on then
                ctx,cur,hover,refresh_at=o.ctx(),start(),false,0
                dragging,holding,released=nil,nil,false
                if o.mouse_wheel then o.mouse_wheel() end -- Turns made while the page was hidden are dropped.
                model.forget()
                draw()
                canvas:SetVisibility(SELF_HIT_TEST_INVISIBLE)
            elseif U.valid(canvas) then canvas:SetVisibility(COLLAPSED) end
        end)
        shown=on and ok
        if not ok then fail(why) end
    end
    -- No engine call: the key thread reads it.
    function self.shown() return shown end
    -- Where the cursor is: in the list or the rows, its category and its row (the row itself: a write that shows or
    -- hides another row moves its line, not the cursor).
    local function where()
        local cat=cats[cur.cat]
        local line=cat and not cur.list and lines(cat)[cur.row]
        return tostring(cur.list)..' '..(cat and cat.id or '')..' '..tostring(line and line.row or cur.row)
    end
    -- The cursor left its row: no confirm pending, no note in the pane, as the co-op menu's move.
    local function moved(was)
        if where()==was then return false end
        model.forget()
        cur.note=nil
        return true
    end
    -- A press (Page.press's words) on row at now, through the co-op menu's model for that row (online_model's owner:
    -- the same change, select, show rules and confirm window as the co-op menu) and its code (o.act). The ctx is read
    -- again before and after. 'away' and the row's id for a row of AWAY (it still needs the game world), 'away' and a
    -- function for a block row whose press answers one (characters' Character row opens the creator), 'close' once
    -- the Online tab was written off (the pause menu closes as Back closes it), else nil. A row that opens a sub-page
    -- opens it (press then puts the cursor on its first row); a sub-page's row runs its sub-page's press.
    local function act(row,word,now,times)
        local how,dir=Page.press(row,word)
        if not how then return nil end
        if times and how=='change' then dir=dir*times end -- A slider's jump, drag or held repeat: many steps at once.
        if how=='sub' and row.block then -- A block's row: its module's press, its note in the pane.
            local ok,n,run=false,nil,nil
            if row.press then ok,n,run=row.press(dir) end
            cur.note=n
            sound(ok and 'confirm' or 'refuse')
            -- A press that answers a function: it runs once SB closed the pause menu (it needs the game's keys).
            if ok and type(run)=='function' then return 'away',run end
            return nil
        end
        if how=='sub' then
            if not cur.sub then refuse(); return nil end
            return subs[row.sub].press(cur.sub,row,dir,now)
        end
        -- The page's own rows (online_model's): no model.lua owner.
        if row.id=='lobby_menu' then sound('confirm'); return 'away','lobby_menu' end
        if row.id=='version' then refuse(); return nil end
        ctx=o.ctx()
        local action,key,text=Page.ask(model,ctx,row,how,dir,now)
        if not action then refuse(); return nil end -- Not shown now, a range at its end, a confirm whose row went.
        if action=='rebind' then -- The row waits for the next key: capture, or Enter for its default.
            cur.capturing,cur.note=key,o.words().capture
            sound('confirm')
            return nil
        end
        if subs[action] then
            if subs[action].open and not subs[action].open() then
                log('online page: '..action..' not shown: the online session module is off')
                refuse()
                return nil
            end
            cur.sub={id=action,row=row,rows={}}
            return nil
        end
        -- A row that still needs the game world runs once SB closed the pause menu (ui/kit/pause_tab.lua). Host a
        -- session and Write a bug report run here (the user's decision of stage 3). Invite a friend is a sub-page.
        if AWAY[action] or away_rows[action] then sound('confirm'); return 'away',action end
        -- shop_model's 'locked' (off a co-op save) goes to o.act too, which answers false and the lock word.
        local ok,n=o.act(action,key,text,ctx)
        cur.note=n
        sound(not ok and 'refuse' or (action=='set' or action=='mute') and 'change' or 'confirm')
        ctx=o.ctx()
        if ok and action=='set' and key=='pause_tab' and text=='off' then return 'close' end
    end
    -- The cursor on row again in category id after a press: the categories may have changed (a row shown or hidden,
    -- the session's categories gone); a row gone (or none) puts it on its category's first row.
    local function keep(id,row)
        cats=categories()
        Page.keep(cur,cats,id,row)
    end
    -- The state read again (tick, every Page.REFRESH s): an online session that began or ended (Host a session from
    -- the page), a player who came or went. The list and the rows drawn for it, the cursor kept on its row (in the list
    -- too: the row the rows show from). A row gone takes the cursor to its category's first row, which forgets a first
    -- Select and the note; a row that stays keeps both. No sound, no log line.
    local function refresh()
        local cat=cats[cur.cat]
        local line=cat and lines(cat)[cur.row]
        local was=where()
        ctx=o.ctx()
        if cat then keep(cat.id,line and line.row) end
        moved(was)
        draw()
    end
    -- The row under the cursor pressed with word at now; act's answer.
    local function press(word,now,times)
        local id,row=cats[cur.cat].id,lines(cats[cur.cat])[cur.row].row
        local a,b=act(row,word,now,times)
        keep(id,row)
        return a,b
    end
    -- A key pressed (keybind.text's: 'Shift+F7', 'Enter') for the key row that waits: through the co-op menu's bind,
    -- which checks it against the other keys. Taken: the wait ends. Refused: the wait goes on, the why in the pane.
    local function take(name)
        local taken,ok,n=o.bind(cur.capturing,name)
        cur.note=n
        if taken then cur.capturing=nil end
        sound(taken and ok and 'change' or 'refuse')
        ctx=o.ctx()
    end
    -- A navigation word while shown, at now: in the rows, left, right and select press the cursor's row; other words
    -- move the cursor (Page.move); back in a sub-page's rows returns to the row that opened it. While a key row waits:
    -- back stops the wait, select puts back its default, the other words do nothing. The page drawn again; the answer:
    -- 'close', 'away' and a row's id, or nil.
    function self.nav(word,now)
        if off or not shown then return nil end
        local ok,a,b=pcall(function()
            if cur.capturing then
                local how=Page.wait(word)
                if how=='stop' then
                    cur.capturing,cur.note=nil,nil
                    sound('back')
                elseif how then take(how) end -- Space or the pad's A, as Enter: the default.
                draw()
                return nil
            end
            local was=where()
            cur.over=nil -- The keys take the cursor back from the mouse's list item.
            local line=not cur.list and cats[cur.cat] and lines(cats[cur.cat])[cur.row]
            local a,b
            if line and line.row and (word=='select' or word=='left' or word=='right') then a,b=press(word,now)
            elseif word=='back' and cur.sub and not cur.list then -- Out of the sub-page, on the row that opened it.
                local opener=cur.sub.row
                leave_sub()
                cur.sub=nil
                keep(cats[cur.cat].id,opener)
            elseif word=='back' and not AT.list then a='close' -- The rows are the page.
            else a=Page.move(cur,cats,word) end
            if moved(was) then sound(cur.list and 'wheel_move' or 'tab') end
            draw()
            return a,b
        end)
        if not ok then fail(a); return nil end
        return a,b
    end
    -- The cursor on what is under the mouse (Page.under's kind and slot): a category in the list (a sub-page shown
    -- goes: the category's own rows), or a row; true when there is one.
    local function point(kind,i)
        local was=where()
        if kind=='list' then
            if i~=cur.cat or not cur.list then
                leave_sub()
                cur.sub,cur.list,cur.cat,cur.row,cur.top=nil,true,i,first(lines(cats[i])),0
            end
        elseif kind=='row' then cur.list,cur.row=false,cur.top+i
        else return false end
        moved(was)
        draw()
        return true
    end
    -- What is under the mouse: Page.under's kind and slot, then the mouse's x.
    local function under()
        local x,y=o.pointer()
        if x then
            local kind,i=Page.under(cats,cur,x,y,AT)
            return kind,i,x
        end
    end
    -- A key pressed while shown (main/keys.lua's F-keys): true when a key row waited for it, taken or refused.
    function self.capture(name)
        if off or not shown or not cur.capturing then return false end
        local ok,why=pcall(function()
            take(name)
            draw()
        end)
        if not ok then fail(why) end
        return true
    end
    -- A left click while shown, at now: the list item or row under the mouse selected; on a row, the press its place
    -- makes (Page.word_at) and act's answer. Nothing while a key row waits.
    function self.click(now)
        if off or not shown or cur.capturing then return nil end
        local ok,a,b=pcall(function()
            local kind,i,x=under()
            local shown_cat=cur.cat
            if not point(kind,i) then return nil end
            if kind~='row' then
                if cur.cat~=shown_cat then sound('tab') end
                return nil
            end
            local was,sub=where(),cur.sub
            local row=lines(cats[cur.cat])[cur.row].row
            local n=Page.jump(row,x,AT) -- A slider with a step: the click's place is its value.
            local a,b
            if n then
                if n~=0 then a,b=press(n>0 and 'right' or 'left',now,math.abs(n)) end
            else a,b=press(Page.word_at(row,x,AT),now) end
            moved(was) -- A row gone: the cursor on another one.
            if cur.sub~=sub then sound('tab') end -- A sub-page opened: the cursor on its first row, as the keys sound.
            draw()
            return a,b
        end)
        if not ok then fail(a); return nil end
        return a,b
    end
    -- Each frame while shown, the left mouse button held (down): the slider row a press began on (Page.jump) follows
    -- the mouse's x, its nearest end off the value part. Up, or a press on anything else: nothing.
    function self.drag(down,now)
        if off or not shown or cur.capturing or not down then dragging=nil; return end
        local ok,why=pcall(function()
            local x,y=o.pointer()
            if not x then return end
            if dragging==nil then
                local kind,i=Page.under(cats,cur,x,y,AT)
                local line=kind=='row' and cats[cur.cat] and lines(cats[cur.cat])[cur.top+i]
                dragging=line and line.row and Page.jump(line.row,x,AT) and {row=line.row,id=cats[cur.cat].id} or false
                return
            end
            if not dragging then return end
            local n=Page.jump(dragging.row,x,AT,true)
            if not n or n==0 then return end
            act(dragging.row,n>0 and 'right' or 'left',now,math.abs(n))
            keep(dragging.id,dragging.row)
            draw()
        end)
        if not ok then fail(why) end
    end
    -- Each frame while shown, the direction held now ('left', 'right' or nil: the keys, the D-pad or the left stick):
    -- on a slider row under the cursor it repeats (Page.repeats). A direction already held when the page showed waits
    -- for its release (the press that opened the page).
    function self.hold(word,now)
        if off or not shown or cur.capturing or (word~='left' and word~='right') then
            holding=nil
            if not word then released=true end
            return
        end
        if not released then return end
        if not holding or holding.word~=word then holding={word=word,since=now,done=0}; return end
        local n=Page.repeats(now-holding.since)-holding.done
        if n<=0 then return end
        holding.done=holding.done+n
        local ok,why=pcall(function()
            local line=not cur.list and cats[cur.cat] and lines(cats[cur.cat])[cur.row]
            if not (line and line.row and Page.kind(line.row)=='slider') then return end
            press(word,now,n)
            draw()
        end)
        if not ok then fail(why) end
    end
    -- Each frame while shown: every REFRESH s, the state read again (refresh). Every HOVER s, the item the mouse moved
    -- onto (another one than at the last look). A row takes the cursor and its focus look. A list item is lit only, as
    -- in SB's Settings: a click shows its rows. Both play SB's move sound. A resting mouse never moves anything, even
    -- while the keys move the cursor under it.
    function self.tick(now)
        if off or not shown then return end
        if now>=refresh_at then
            refresh_at=now+Page.REFRESH
            local ok,why=pcall(refresh)
            if not ok then return fail(why) end
        end
        -- The mouse wheel: read each frame (turns made while a key row waits are dropped), the cursor walks the rows.
        local turns=o.mouse_wheel and o.mouse_wheel() or 0
        if turns~=0 and not cur.capturing then
            local ok,why=pcall(function()
                local was=where()
                cur.over=nil
                Page.wheel(cur,cats,turns)
                if moved(was) then sound('tab') end
                draw()
            end)
            if not ok then return fail(why) end
        end
        if now<hover_at or cur.capturing then return end
        hover_at=now+Page.HOVER
        local ok,why=pcall(function()
            -- A resting pointer looks at nothing: the keys change the rows under it (a category, a scroll), so the
            -- item under it changes without the mouse moving (game run of 4 Dec 2026: up in the list put the cursor
            -- in the rows under the parked mouse).
            local x,y=o.pointer()
            if hover~=false and x==hover_x and y==hover_y then return end
            hover_x,hover_y=x,y
            local kind,i=under()
            local key=kind and kind..i
            local moved=hover~=false and key~=hover
            hover=key
            if not moved then return end
            local over=kind=='list' and i or nil
            if kind=='row' then
                cur.over=nil
                point(kind,i)
            elseif over~=cur.over then
                cur.over=over
                draw()
            end
            if key then sound(kind=='list' and 'wheel_move' or 'tab') end
        end)
        if not ok then fail(why) end
    end
    -- SB's eight page widgets' visibilities by name ('WB_Equip_Set=Hidden ...'): what SB's deactivate left.
    function self.visibility()
        local out={}
        for _,name in ipairs(Page.SB_PAGES) do
            local ok,v=pcall(function()
                local w=U.valid(master[name])
                if not w then return 'none' end
                local n=w:GetVisibility()
                return SHOWN[n] or tostring(n)
            end)
            out[#out+1]=name..'='..(ok and v or 'unread')
        end
        return table.concat(out,' ')
    end
    -- The master went (a map change, the menu destroyed): every reference dropped, no engine call.
    function self.forget()
        leave_sub()
        cur.sub=nil
        master,tree,canvas,shown=nil,nil,nil,false
        slots={list={},rows={}}
    end
    function self.off() return off~=nil end
    return self
end
return Page
