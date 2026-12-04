-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The session chat's model (UI-DESIGN 4.2, 5.2): the feed's lines, the lines waiting for the native part, and when
-- they go. Lua tables only: a reload starts a new model, and nothing here writes a file, a log or the console. Chat
-- text must never reach event(), notice(), status, a log, a report, the console or the settings; counts may.
-- A line is {who='you'|'partner'|'system', name=the partner's (partner only), text, at=the caller's clock in seconds,
-- time='HH:MM', unsent=true once the native part could not send it}.
local Chat={}
local MAX,WAIT,GAP=200,4,0.5 -- Bytes a line, lines waiting to leave, seconds between two (two a second).
local PASTE=4096 -- Bytes of a typed line cleaned at most: a pasted megabyte would hold the game thread 100 ms.
local Line=require('core.line')
local Quick=require('online.session.chat.quick')
Chat.clean,Chat.wrap,Chat.columns=Line.clean,Line.wrap,Line.columns
-- lines: how many the feed keeps (50 unless said); on: false or 'off' for chat=off (nothing sent, nothing received
-- shown; notices still are). Both as numbers and booleans or as ui_model.read's text.
function Chat.new(lines,on)
    lines,on=tonumber(lines) or 50,on~=false and on~='off'
    local self,feed,outbox,session,last,taken={},{},{},false,nil,nil
    local function add(line)
        line.time=os.date('%H:%M')
        feed[#feed+1]=line
        if #feed>lines then table.remove(feed,1) end
        return line
    end
    function self.clear() feed,outbox,taken={},{},nil end
    -- Each check of the link: true while a session holds (a friend linked, a rejoin pending, the loopback, a lobby
    -- member linked, or EVE in the SBO lobby: main.lua);
    -- its end clears everything, notices too: call it before adding the notice that says the session ended.
    function self.session(active)
        if session and not active then self.clear() end
        session=active
    end
    function self.active() return session==true end
    -- Chat turned on or off while the mod runs (the menu's Options): as new's on.
    function self.enable(v) on=v~=false and v~='off' end
    -- A line typed: shown at once and queued, or false and why: 'empty' (the box closes), 'no_session', 'off',
    -- 'too_fast' (four already wait).
    function self.send(text,now)
        text=Chat.clean(#text>PASTE and text:sub(1,PASTE) or text)
        if text=='' then return false,'empty' end
        if not session then return false,'no_session' end
        if not on then return false,'off' end
        if #outbox>=WAIT then return false,'too_fast' end
        local line=add({who='you',text=text,at=now})
        outbox[#outbox+1]=line
        return true,line
    end
    -- The next line for the native part, at most one per half second, or nil.
    function self.take(now)
        if not outbox[1] or (last and now-last<GAP) then return nil end
        last,taken=now,table.remove(outbox,1)
        return taken.text
    end
    -- The native part could not send the line taken last.
    function self.fail() if taken then taken.unsent=true end end
    -- The partner's line, cleaned, or nil when there is no session, chat is off or nothing is left of it.
    function self.receive(name,text,now)
        text=Chat.clean(text)
        if not session or not on or text=='' then return nil end
        -- text stays raw (the marker too): the view shows it in the reader's language at each draw.
        return add({who='partner',name=Chat.clean(name),text=text,quick=Quick.decode(text),plain=Quick.plain(text),at=now})
    end
    -- A notice, cleaned as a line (a Steam name may hold anything), or nil when nothing is left of it.
    function self.system(text,now)
        text=Chat.clean(text)
        if text=='' then return nil end
        return add({who='system',text=text,at=now})
    end
    -- The feed, oldest first. Read only.
    function self.lines() return feed end
    return self
end
-- The feed and the chat box (UI-DESIGN 3.2, 4.2, 4.4) on the Uplink kit (ui/kit/kit.lua). The feed sits under the
-- partner card and holds chat lines and notices, newest at the bottom: while the box is closed, the last 6 rows of the
-- lines under 8 s old; while open, the last 12 on the panel's glass, the box under them. Her lines are teal (the
-- partner colour), ours white, notices grey, a line not sent red; lines wrap at a space, 70 columns a row. Enter
-- (main.lua's bind) opens the box in a world during a session (or coop loopback, or in the SBO lobby) with chat on,
-- never while the game is paused or shows the mouse cursor; outside a session it says so, once per 10 s. While open the
-- game ignores its keys and the box has the keyboard (kit.input with the chat's field, focused again 50 ms later):
-- Slate types the characters, so any layout, accents and dead keys work. Enter sends the line (shown at once; an empty
-- one closes the box; one too fast stays in it), Esc cancels; the game's input comes back 150 ms after a close, so that
-- key never reaches the game.
-- The box closes and empties by itself when the session ends (the history goes with it), chat turns off (her lines
-- hide too), the game pauses or shows the mouse cursor (UI-DESIGN 7.4: a game screen keeps its keys; the friend's
-- photo pause too), our HUD hides or the kit turns off. While the co-op menu covers the feed, the menu shows the newest
-- notice (notice()). No engine call here, and nothing to log with: the text goes to the model and the screen only.
-- The pad (spec 6.9, 6.10): open_pad opens the box (the function wheel's Chat: open_pad('keys'); open_pad() with no
-- start: the strip, no menu row calls it and the keyboard's Replies key shows the strip too); while the box is open the
-- pad's words go to pad(). The strip is a 3x3 grid of the 8 quick replies and Keyboard: the D-pad picks (left and right
-- wrap over the 9), A sends the reply as its id (Quick.encode) and keeps the box open, A on Keyboard or Down on the
-- last row opens the keyboard, B closes. The keyboard (online/session/chat/keys.lua): A types the focused key in the
-- same box the physical keyboard types in, B deletes one character and closes on an empty line, Y types a space, LB is
-- shift, RB the accents page; its Send key sends as Enter does, its Replies key goes back to the strip. A click acts on
-- the chip or key under the mouse. The box opened by Enter shows no pad layer until a pad word, Tab (replies()) or a
-- click, which show the strip with the mouse cursor; Tab again or Esc (main/keys.lua) hide it, the typing kept.
local T=require('ui.text')
local Keys=require('online.session.chat.keys')
local ChatPad=require('online.session.ui.chat_pad')
local ROWS,SHOWN,FADE,WIDE,HIGH=12,6,8,70,44 -- Rows open, rows closed, seconds shown closed, columns a row, units.
local BACK,REFOCUS,QUIET=0.15,0.05,10 -- Seconds: the game's input back; the box focused again; "needs a session" again.
local COUNT=160 -- Bytes typed from which the box shows how many, of the MAX a line keeps (red past it: cut).
local wrap=Line.wrap
-- o: {kit=ui.kit.kit's, model=Chat.new's, settings= (main.lua's: chat, ui_language; the menu changes them in place),
-- theme=ui.THEME, covered=function() -> true while the menu is open over the feed, texture= ChatPad.new's (tests)}.
function Chat.view(o)
    local kit,model,settings,theme=o.kit,o.model,o.settings,o.theme
    local self,open,now,back_at,refocus_at,said,covered,heard={},false,0,nil,nil,nil,false,nil
    local words=T.en.chat
    -- Under the feed: the glass and the box, shown while open, with its byte counter at its right; the box takes the
    -- mouse (a click focuses it).
    kit.add('chat',{x=96,y=330,w=1300,h=660,hit=true},function(b)
        b.panel(0,0,1300,660)
        return {box=b.field(24,572,1132,56,words.hint),count=b.text(1172,580,'','num',theme.grey)}
    end)
    kit.add('feed',{x=96,y=330,w=1300,h=40+ROWS*HIGH,shown=true},function(b)
        local rows={}
        for i=1,ROWS do rows[i]=b.text(24,32+(i-1)*HIGH,'','body') end
        return {rows=rows}
    end)
    local pad_view=ChatPad.new{kit=kit,theme=theme,texture=o.texture}
    local mode,chip,keyboard=nil,1,Keys.new() -- mode: nil (no pad layer), 'strip' or 'keys'.
    local pointing=false -- The mouse cursor shown with the box (open's mouse).
    local function pick() words=T.pick(kit.language(),settings.ui_language).chat end
    -- The line follows pick(): a language change shows at the next open, as words.you does.
    local function render(line)
        local who=line.who=='you' and words.you
            or line.who=='partner' and (line.name~='' and line.name or words.partner)
        line.rows=wrap('['..line.time..'] '..(who and words.said:format(who) or '')..Quick.show(line.text,words.quick)
            ..(line.unsent and words.not_sent or ''))
        line.drawn,line.drawn_unsent=words,line.unsent
    end
    local function colour(line)
        return line.unsent and theme.error or line.who=='partner' and theme.teal or line.who=='you' and theme.text
            or theme.grey
    end
    -- The feed as it is now: engine calls only for a row that changed (the kit's text views).
    local function draw()
        local v=kit.view('feed')
        if not v then return end
        -- Hidden under our menu and while the game is paused or shows one of its screens (SB's pause menu, our Online
        -- and Shop tabs on it): lines under 8 s old show again after.
        local over=o.covered~=nil and o.covered()==true or kit.paused()
        if over~=covered then covered=over; kit.show('feed',not over) end
        local lines=model.lines()
        local newest=lines[#lines]
        if newest~=heard then
            heard=newest
            -- Not for a line that waited out its 8 s unseen (a map load, our photo mode).
            if newest and newest.who=='partner' and now-newest.at<FADE then kit.sound('chat') end
        end
        local k,stop,chatting=ROWS,ROWS-(open and ROWS or SHOWN),settings.chat~=false
        for i=#lines,1,-1 do
            local line=lines[i]
            if k==stop or not (open or now-line.at<FADE) then break end
            if chatting or line.who=='system' then
                if line.drawn~=words or line.drawn_unsent~=line.unsent then render(line) end
                for j=#line.rows,1,-1 do
                    if k==stop then break end
                    local row=v.rows[k]
                    row.set(line.rows[j])
                    row.color(colour(line))
                    row.show(true)
                    k=k-1
                end
            end
        end
        for j=1,k do v.rows[j].show(false) end
    end
    local function label(key,page)
        if utf8.len(key)==1 then return key end
        if key=='accents' then return page=='accents' and words.keys.letters or words.keys.accents end
        return words.keys[key]
    end
    local function pad_draw()
        if not mode then return end
        local chips={table.unpack(words.quick,1,8)}
        chips[9]=words.keys.keyboard
        local row,col,page=keyboard.at()
        local keys,buttons={},{}
        for r,list in ipairs(keyboard.rows()) do
            keys[r],buttons[r]={},{}
            for c,key in ipairs(list) do
                keys[r][c]=label(key,page)
                buttons[r][c]=ChatPad.BUTTON[key] and key or nil -- Its pad button's glyph beside it (ui/chat_pad.lua).
            end
        end
        pad_view.draw({mode=mode,chips=chips,chip=chip,keys=keys,buttons=buttons,row=row,col=col})
    end
    function self.is_open() return open end
    -- The newest notice under 8 s old, or nil: the menu shows it while it covers the feed (UI-DESIGN 4.4).
    function self.notice()
        local lines=model.lines()
        for i=#lines,1,-1 do
            if now-lines[i].at>=FADE then return nil end
            if lines[i].who=='system' then return lines[i].text end
        end
    end
    -- Whether the box can open now (the menu's Chat row): a session (the SBO lobby is one), chat on, our root up.
    function self.can() return model.active() and settings.chat~=false and kit.ready() end
    -- Enter, the box closed: true once open; false, and why (then the same in English) once per 10 s outside a session,
    -- with chat off or the kit off, else quietly (no root yet, the game paused or on a screen of its own: Enter is the
    -- game's then). mouse: the mouse cursor shown too (open_pad: the chips take clicks); the box keeps the keyboard.
    function self.open(mouse)
        local off=kit.off()
        if open or (not off and (not kit.ready() or kit.paused())) then return false end
        if off or not self.can() then
            if said and now-said<QUIET then return false end
            said=now
            pick()
            local why=not model.active() and 'no_session' or settings.chat==false and 'off' or 'ui_off'
            return false,words[why],T.en.chat[why]
        end
        pick()
        kit.show('chat',true,os.clock())
        kit.input(true,'chat',mouse==true)
        local v=kit.view('chat')
        if not v then return false end -- The kit turned off as it took the input: given back.
        open,back_at,refocus_at,pointing=true,nil,os.clock()+REFOCUS,mouse==true
        v.box.set('')
        v.count.set('')
        v.box.hint(words.hint)
        draw()
        return true
    end
    -- The function wheel's Chat: open_pad('keys'); open_pad() with no start: the strip (no menu row calls it; the
    -- keyboard's Replies key shows the strip too). open() with the mouse cursor shown; its answer.
    function self.open_pad(start)
        local ok,why,en=self.open(true)
        if ok then mode,chip=(start=='keys' and 'keys' or 'strip'),1; pad_draw() end
        return ok,why,en
    end
    -- The strip shown on the box opened by Enter (Tab or a click): the input taken again with the mouse cursor, for
    -- the chips, as open_pad's; the box keeps the keyboard.
    local function strip_on()
        if not pointing then kit.input(false,'chat'); kit.input(true,'chat',true); pointing=true end
        mode,chip,refocus_at='strip',1,os.clock()+REFOCUS
        pad_draw()
    end
    -- Whether the strip shows: Enter sends its chip, the arrows walk it, Esc hides it (main/keys.lua).
    function self.strip() return open and mode=='strip' end
    -- Tab, the box open: the strip shown, or hidden again (back to typing); on the pad's keyboard, the strip.
    function self.replies()
        if not open then return end
        if mode~='strip' then return strip_on() end
        mode,refocus_at=nil,os.clock()+REFOCUS
        pad_view.hide()
    end
    -- The box closed (Esc, an empty line, the session's end...): the draft goes, the game's input 150 ms later.
    function self.close()
        if not open then return end
        open,refocus_at,back_at=false,nil,os.clock()+BACK
        mode=nil
        pad_view.hide()
        local v=kit.view('chat')
        if v then v.box.set('') end
        kit.show('chat',false,os.clock())
        draw()
    end
    self.cancel=self.close
    -- Enter, the box open: its line sent; quick: a quick reply's line instead (the draft stays).
    function self.send(quick)
        if not open then return end
        local v=kit.view('chat')
        if not v then return self.close() end
        local ok,why=model.send(quick or v.box.text(),now)
        if ok then
            if not quick then v.box.set(''); v.count.set('') end
        elseif why~='too_fast' then return self.close() end
        refocus_at=os.clock()+REFOCUS
        draw()
    end
    -- A pad word while the box is open: up, down, left, right, select, back, tab_left (LB), tab_right (RB), refresh (Y)
    -- or click (the left mouse button).
    function self.pad(word)
        if not open then return end
        if not mode then -- Opened by Enter: the first word shows the strip, B cancels, a click shows it with the cursor.
            if word=='back' then return self.cancel() end
            if word=='click' then return strip_on() end
            mode='strip'
            return pad_draw()
        end
        if word=='click' then
            local what,a,b=pad_view.hovered()
            if not what then return end
            if what=='chip' then chip=a else keyboard.go(a,b) end
            word='select'
        end
        local v=kit.view('chat')
        if not v then return self.close() end
        local function edit(f,ch) v.box.set(f(v.box.text(),ch)) end
        if mode=='strip' then
            if word=='left' or word=='right' then chip=(chip-1+(word=='right' and 1 or -1))%9+1
            elseif word=='up' then chip=chip>3 and chip-3 or chip
            elseif word=='down' and chip<7 then chip=chip+3
            elseif word=='select' and chip<9 then self.send(Quick.encode(chip))
            elseif word=='select' or word=='down' then mode='keys'
            elseif word=='back' then return self.close() end
        elseif word=='up' or word=='down' or word=='left' or word=='right' then keyboard.move(word)
        elseif word=='tab_left' then keyboard.shift()
        elseif word=='tab_right' then keyboard.page()
        elseif word=='refresh' then edit(Keys.type,' ')
        elseif word=='back' then
            if v.box.text()=='' then return self.close() end
            edit(Keys.delete)
        elseif word=='select' then
            local what,ch=keyboard.press()
            if what=='type' then edit(Keys.type,ch)
            elseif what=='delete' then edit(Keys.delete)
            elseif what=='send' then self.send()
            elseif what=='quick' then mode='strip' end
        end
        pad_draw()
    end
    -- A notice into the feed: false when the feed cannot show it (no root, the kit off): the caller's line above EVE
    -- then shows it.
    function self.say(text)
        if not kit.ready() then return false end
        model.system(text,now)
        draw()
        return true
    end
    -- Each 250 ms with the chat's clock: chat on or off, the box closed when it can no longer be open (paused included:
    -- one engine read, while open only), the game's input asked back while still due, the feed drawn.
    function self.slow(t)
        now=t
        model.enable(settings.chat)
        if open and (not self.can() or kit.paused()) then self.close() end
        if not (open or back_at) then kit.input(false,'chat') end
        if kit.ready() then draw() end
        local v=open and kit.view('chat')
        if v then -- The counter: one read of the box a 250 ms while open, a count only.
            local n=#v.box.text()
            v.count.set(n>=COUNT and string.format('%d/%d',n,MAX) or '')
            v.count.color(n>MAX and theme.error or theme.grey)
        end
    end
    -- Each frame: the game's input back, the box focused again, once due.
    function self.tick(t)
        if back_at and t>=back_at then
            back_at=nil
            kit.input(false,'chat')
        end
        if refocus_at and t>=refocus_at then
            refocus_at=nil
            local v=open and kit.view('chat')
            if v then v.box.focus() end
        end
    end
    -- coop off: closed (kit.stop gives the game its input back).
    function self.stop()
        open,back_at,refocus_at,mode=false,nil,nil,nil
        pad_view.hide()
    end
    return self
end
-- The chat entry (M.chat_wheel): run by the function wheel's Chat (main/functions.lua) and by LB + D-pad Left
-- (main/input.lua). box: function() -> Chat.view's or nil. run(device): the device that asked, 'key' (the wheel opened
-- by the closet key) or 'pad'. A key opens the box for typing, as Enter does, without the pad keyboard. A pad (or no
-- device) opens it on its pad keyboard. SB's own device byte is not read here: it lags up to 1 s behind the pad.
-- A refusal without words (the box quiet: again within 10 s, the root not up) gives shown false, so nothing is said.
function Chat.entry(box)
    return {title=function(w) return w.row.chat end,run=function(device)
        local b=box()
        if not b then return false,'chat: no chat box' end
        local ok,why,en
        if device=='key' then ok,why,en=b.open() else ok,why,en=b.open_pad('keys') end
        if ok then return true,'chat: opened' end
        if why==nil then return false,'chat: not opened',false end
        return false,'chat: '..tostring(en),why
    end}
end
return Chat
