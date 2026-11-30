-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The line function copied from ui/kit/menu.lua; the row rules are ui/kit/model.lua's main page.
-- The SBO menu's Online tab (the TAB CONTRACT of ui/kit/hub.lua): the main page's session rows (ui/kit/model.lua's
-- MAIN: host, leave, invite, copy, remove, find, join_code) then the SBO lobby menu while it is shown, and under a
-- CHAT header the chat row. The focus starts on the first row that is not a header; up and down skip
-- the headers and wrap. Invite a friend opens the friend picker (ui/kit/friend_picker.lua) in the tab: a header,
-- then up to SHOWN friends at once; up and down wrap, select and a click invite the friend, back returns to the
-- session rows. Its overlay row (no link, no answer) closes the menu, then runs Steam's overlay through actions.away.
-- Last, under the closet's header (head.closet), the closet's row (has.closet, as has.lobby serves the lobby module): it runs
-- o.closet, which closes the menu and opens the pause menu on its Equipment page; its detail line is its description.
-- The picker's close (friends stop) runs on every way out: back, the tab dropped, the menu closed by a row, the
-- online session ended.
-- Any other row of Model.AWAY closes the menu, then runs through actions.away; Lobby menu closes it,
-- then opens its own screen; any other row runs in place through actions.act (Leave and Remove ask for
-- a second Select within 3 s, as model.lua's confirm). The status line holds the co-op line's state while a camp phone
-- booth is near; the detail line holds the row's note, else the chat's newest notice, else the link's summary and ping.
-- Each HOVER s, a slot the mouse moved onto takes the focus; a resting mouse never does. The mouse wheel walks the
-- picker's friends one a notch, no wrap, the window following, so the mouse reaches the friends past SHOWN (the session
-- rows fit the 11 slots and need none).
-- o: {rows=ui/kit/rows.lua's, link=, words=function() -> ui/text words, ctx=function() -> the context model.lua's
-- rows take ({mode, chat, code, stranger, values}), actions=main's {act, away}, chat= with notice() or nil,
-- booth=function() -> the booth near or nil, lobby_menu={shown=function() -> bool,
-- open=function()} or nil, closet_shown=function() -> true while the closet module is on, closet=function() the
-- Closet row's open, close=function() the menu's close, sound=function(name) the kit's or nil, log=,
-- mouse_wheel=function() main/boot.lua's M.mouse_wheel (notches since the last call, up positive) or nil}.
-- Sounds as the old F5 panel's: move (the focus moved), select, back.
local Model=require('ui.kit.model')
local Join=require('core.line')
local Picker=require('ui.kit.friend_picker')
local HubOnline={HOVER=0.1}
local LOBBY={id='lobby_menu'}
local CLOSET={id='closet'}
local SESSION={'host','leave','invite','copy','remove','find','join_code'}

local function main_row(id) for _,row in ipairs(Model.MAIN) do if row.id==id then return row end end end

-- The rows for ctx, with has={lobby=bool, closet=bool}: a header only with a row under it.
function HubOnline.list(ctx,has)
    local out={}
    local function section(head,rows)
        if #rows==0 then return end
        out[#out+1]={head=head}
        for _,r in ipairs(rows) do out[#out+1]=r end
    end
    local session={}
    for _,id in ipairs(SESSION) do
        local row=main_row(id)
        if row.show(ctx) then session[#session+1]=row end
    end
    if has.lobby then session[#session+1]=LOBBY end
    section('session',session)
    local chat={}
    if ctx.chat then chat[1]=main_row('chat') end
    section('chat',chat)
    section('closet',has.closet and {CLOSET} or {})
    return out
end

-- The co-op line's state: free (no session), open (hosting, no friend linked or her connection lost), linked (her
-- name, else the status line's word for her; on the host with slot 0 free, the first member past the handshake;
-- plus the count of the other members past it), else nil (before Steam, connecting, a guest's connection lost).
function HubOnline.line(link,words,mode)
    local name,linked,lost=link.friend()
    if mode=='none' then return words.line.free end
    if not linked then
        for _,m in ipairs(link.members()) do
            if m.linked then name,linked,lost=m.name,true,m.lost; break end
        end
    end
    if linked and not lost and (mode=='host' or mode=='guest') then
        local who=Join.name(name) or words.summary.friend
        if link.others()>1 then who=who..' +'..(link.others()-1) end
        return words.line.linked:format(who)
    end
    if mode=='host' then return words.line.open end
end

function HubOnline.new(o)
    local tab={id='online'}
    local function sound(name) if o.sound then o.sound(name) end end
    local model,focus,note=Model.new(),1,nil
    local hover,acc,active=false,0,false -- hover: the slot under the mouse at the last look (false: none looked at yet).
    local picking=nil -- The friend picker while it shows, or nil.
    local shown=nil -- The picker's rows and first row less 1 at the last draw: a click presses the friend drawn there.
    local function shut() if picking then picking.close(); picking=nil end end
    local function close() shut(); o.close() end -- Every way the tab closes the menu.
    -- The picker while it may show: Invite a friend shows while we host only (the session ended: closed).
    local function live()
        if picking and o.ctx().mode~='host' then shut() end
        return picking
    end
    -- The context and list now, the focus kept inside the list and off a header (moved to the next row down).
    local function now()
        local ctx=o.ctx()
        local list=HubOnline.list(ctx,{lobby=o.lobby_menu~=nil and o.lobby_menu.shown(),
            closet=o.closet_shown~=nil and o.closet_shown()==true})
        focus=math.max(1,math.min(focus,#list))
        while list[focus] and list[focus].head do focus=focus%#list+1 end
        return ctx,list
    end
    local function label(words,ctx,row)
        if row.id=='lobby_menu' then return words.hub.lobby_menu end
        if row==CLOSET then return words.hub.tabs.closet end
        local text=words.row[row.id]
        if row.id=='remove' then text=text:format(Join.name(ctx.stranger.name) or words.ask.someone) end
        return text
    end
    function tab.title(words) return words.hub.tabs.online end
    function tab.enter()
        shut()
        if o.mouse_wheel then o.mouse_wheel() end -- Turns made before the tab showed are dropped.
        model,note,hover,acc,focus=Model.new(),nil,false,0,1
        now()
    end
    function tab.leave(done) model.close(); done(true) end
    -- The picker's rows now and the first one shown less 1.
    local function picked()
        local items=picking.items(os.clock())
        return items,picking.window(Picker.SHOWN)
    end
    function tab.draw()
        active=true
        local words=o.words()
        if live() then
            local items,top=picked()
            shown={items=items,top=top}
            local specs={{kind='header',label=words.picker.title}}
            for i=top+1,math.min(#items,top+Picker.SHOWN) do
                specs[#specs+1]={kind='option',label=items[i].text,value=items[i].value or ''}
            end
            o.rows.draw(specs,picking.focus()-top+1,note or '','')
            return
        end
        local ctx,list=now()
        local specs={}
        for i,row in ipairs(list) do
            specs[i]=row.head and {kind='header',label=words.head[row.head]}
                or {kind='option',label=label(words,ctx,row),value=row.id=='copy' and ctx.code or ''}
        end
        local ping=o.link.ping and o.link.ping()
        local detail=note or list[focus]==CLOSET and words.hub.closet_desc or o.chat and o.chat.notice() or o.link.summary(words)..(ping and ' · '..ping..' ms' or '')
        o.rows.draw(specs,focus,detail,o.booth() and HubOnline.line(o.link,words,ctx.mode) or '')
    end
    function tab.drop() shut(); active=false; o.rows.drop() end
    function tab.hints() return nil end
    local function choose()
        local ctx,list=now()
        local row=list[focus]
        if not row then return end
        note=nil
        if row==LOBBY then close(); o.lobby_menu.open(); return end
        if row==CLOSET then shut(); o.closet(); return end
        model.point(ctx,row)
        local action,key,text=model.select(ctx,os.clock(),ctx.values)
        if type(action)~='string' then return end
        if action=='invite' then
            picking=Picker.new{link=function() return o.link end,words=o.words}
            picking.open(os.clock())
            return
        end
        if Model.AWAY[action] then
            close()
            o.actions.away(action)
        else
            note=select(2,o.actions.act(action,key,text,ctx))
        end
    end
    -- The picker's row under the focus pressed (item: the row clicked): a friend invited (her note), the overlay row
    -- through actions.away; a note row (reading, none online) refused with SB's refusal sound, as the pause page does.
    local function pick(item)
        local ok,text,how=picking.press(item or picked()[picking.focus()])
        sound(ok and 'select' or 'refuse')
        if how=='overlay' then
            close()
            o.actions.away('invite')
        else note=text end
    end
    -- A word while the picker shows; back closes it, the tab stays.
    local function pick_nav(word)
        if word=='back' then shut(); note=nil; sound('back'); return end
        if word=='up' or word=='down' then
            picked()
            picking.move(word=='up' and -1 or 1)
            note=nil
            sound('move')
        elseif word=='select' then pick()
        elseif word=='click' then
            local slot=o.rows.hovered()
            local item=slot and slot>1 and shown and shown.items[shown.top+slot-1]
            if item then
                picked()
                picking.focus(item)
                pick(item)
            end
        end
    end
    local function move(dir)
        local _,list=now()
        if #list==0 then return end -- No row (Steam not answered yet, no chat): nothing to move to.
        repeat focus=(focus-1+dir)%#list+1 until not list[focus].head
        note=nil
        sound('move')
    end
    function tab.nav(word)
        if live() then return pick_nav(word) end
        if word=='back' then sound('back'); return 'close' end
        if word=='up' then move(-1)
        elseif word=='down' then move(1)
        elseif word=='select' then sound('select'); choose()
        elseif word=='click' then
            local slot=o.rows.hovered()
            local _,list=now()
            if slot and list[slot] and not list[slot].head then focus=slot; sound('select'); choose() end
        end
    end
    function tab.tick(dt)
        if not active then return end
        local turns=o.mouse_wheel and o.mouse_wheel() or 0 -- Read each frame: turns off the picker are dropped.
        if turns~=0 and live() then
            local items=picked()
            local was=picking.focus()
            if picking.focus(math.max(1,math.min(#items,was-turns)))~=was then
                note=nil
                sound('move')
                tab.draw()
            end
        end
        acc=acc+dt
        if acc<HubOnline.HOVER then return end
        acc=0
        local slot=o.rows.hovered()
        local moved=hover~=false and slot~=hover
        hover=slot
        if live() then
            local items,top=picked()
            if moved and slot and slot>1 and items[top+slot-1] then
                picking.focus(top+slot-1)
                note=nil
                sound('move')
                tab.draw()
            end
            return
        end
        local _,list=now()
        if moved and slot and list[slot] and not list[slot].head then
            focus,note=slot,nil
            sound('move')
            tab.draw()
        end
    end
    return tab
end
return HubOnline
