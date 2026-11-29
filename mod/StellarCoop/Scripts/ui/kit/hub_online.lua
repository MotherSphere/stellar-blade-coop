-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The line function copied from ui/kit/menu.lua; the row rules are ui/kit/model.lua's main page.
-- The SBO menu's Online tab (the TAB CONTRACT of ui/kit/hub.lua): the main page's session rows (ui/kit/model.lua's
-- MAIN: host, leave, invite, copy, remove, find, join_code) then the SBO lobby menu while it is shown, and under a
-- CHAT header the chat row with Quick replies. The focus starts on the first row that is not a header; up and down skip
-- the headers and wrap. A row of Model.AWAY closes the menu, then runs through actions.away; Quick replies and Lobby
-- menu close it, then open their own screens; any other row runs in place through actions.act (Leave and Remove ask for
-- a second Select within 3 s, as model.lua's confirm). The status line holds the co-op line's state while a camp phone
-- booth is near; the detail line holds the row's note, else the chat's newest notice, else the link's summary and ping.
-- Each HOVER s, a slot the mouse moved onto takes the focus; a resting mouse never does.
-- o: {rows=ui/kit/rows.lua's, link=, words=function() -> ui/text words, ctx=function() -> the context model.lua's
-- rows take ({mode, chat, code, stranger, values}), actions=main's {act, away}, chat= with notice() or nil,
-- booth=function() -> the booth near or nil, quick=function() or nil, lobby_menu={shown=function() -> bool,
-- open=function()} or nil, close=function() the menu's close, sound=function(name) the kit's or nil, log=}.
-- Sounds as the old F5 panel's: move (the focus moved), select, back.
local Model=require('ui.kit.model')
local Join=require('core.line')
local HubOnline={HOVER=0.1}
local QUICK,LOBBY={id='quick'},{id='lobby_menu'}
local SESSION={'host','leave','invite','copy','remove','find','join_code'}

local function main_row(id) for _,row in ipairs(Model.MAIN) do if row.id==id then return row end end end

-- The rows for ctx, with has={quick=bool, lobby=bool}: a header only with a row under it.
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
    if ctx.chat then
        chat[1]=main_row('chat')
        if has.quick then chat[2]=QUICK end
    end
    section('chat',chat)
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
    -- The context and list now, the focus kept inside the list and off a header (moved to the next row down).
    local function now()
        local ctx=o.ctx()
        local list=HubOnline.list(ctx,{quick=o.quick~=nil,lobby=o.lobby_menu~=nil and o.lobby_menu.shown()})
        focus=math.max(1,math.min(focus,#list))
        while list[focus] and list[focus].head do focus=focus%#list+1 end
        return ctx,list
    end
    local function label(words,ctx,row)
        if row.id=='quick' then return words.hub.quick elseif row.id=='lobby_menu' then return words.hub.lobby_menu end
        local text=words.row[row.id]
        if row.id=='remove' then text=text:format(Join.name(ctx.stranger.name) or words.ask.someone) end
        return text
    end
    function tab.title(words) return words.hub.tabs.online end
    function tab.enter()
        model,note,hover,acc,focus=Model.new(),nil,false,0,1
        now()
    end
    function tab.leave(done) model.close(); done(true) end
    function tab.draw()
        active=true
        local words=o.words()
        local ctx,list=now()
        local specs={}
        for i,row in ipairs(list) do
            specs[i]=row.head and {kind='header',label=words.head[row.head]}
                or {kind='option',label=label(words,ctx,row),value=row.id=='copy' and ctx.code or ''}
        end
        local ping=o.link.ping and o.link.ping()
        local detail=note or o.chat and o.chat.notice() or o.link.summary(words)..(ping and ' · '..ping..' ms' or '')
        o.rows.draw(specs,focus,detail,o.booth() and HubOnline.line(o.link,words,ctx.mode) or '')
    end
    function tab.drop() active=false; o.rows.drop() end
    function tab.hints() return nil end
    local function choose()
        local ctx,list=now()
        local row=list[focus]
        if not row then return end
        note=nil
        if row==QUICK or row==LOBBY then
            o.close()
            if row==QUICK then o.quick() else o.lobby_menu.open() end
            return
        end
        model.point(ctx,row)
        local action,key,text=model.select(ctx,os.clock(),ctx.values)
        if type(action)~='string' then return end
        if Model.AWAY[action] then
            o.close()
            o.actions.away(action)
        else
            note=select(2,o.actions.act(action,key,text,ctx))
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
        acc=acc+dt
        if acc<HubOnline.HOVER then return end
        acc=0
        local slot=o.rows.hovered()
        local moved=hover~=false and slot~=hover
        hover=slot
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
