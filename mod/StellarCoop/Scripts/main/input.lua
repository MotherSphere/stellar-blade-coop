-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Input: the frame and pass timing, the gap line, her chat lines, the pad's events, the Online tab, the console.
return function(M)
local print,log=M.print,M.log
local T=require('ui.text')
-- The Lua frame time of the ghost's place and of the UI's ticks (UI-DESIGN 7.3, measured in T-UI1), summed and logged
-- once a minute with the UI up. os.clock steps by whole ms under the game's C runtime: over a minute's frames the sum
-- averages out. The Doro look's frame and the race's are timed beside them. A mean hides a frozen frame, so the line
-- also gives the longest frame and the longest 250 ms pass ({longest, count over 16 ms, count over 50 ms}), and the
-- longest call of mxiii, lion and scene (each frame) and of booth and kit.slow (each 250 ms).
function M.new_timed(since)
    return {ghost=0,doro=0,race=0,ui=0,frames=0,since=since,frame={0,0,0},pass={0,0,0},mxiii=0,lion=0,scene=0,booth=0,
        slow=0,calls={}}
end
-- The minute line's tail: the three guarded calls that took longest (16 ms or more, main/frame.lua's M.guarded), by
-- their names, longest first; '' when none did.
function M.slowest(calls)
    local list={}
    for name,spent in pairs(calls) do list[#list+1]={name,spent} end
    if not list[1] then return '' end
    table.sort(list,function(a,b) return a[2]>b[2] or a[2]==b[2] and a[1]<b[1] end)
    local out={}
    for k=1,math.min(3,#list) do out[k]=string.format('%s %.1f ms',list[k][1],list[k][2]*1000) end
    return '; slowest calls: '..table.concat(out,', ')
end
M.timed=M.new_timed(nil)
-- os.clock steps by whole ms in game (the booths' slow scan lines read 31.0, 44.0, 56.0 ms): over 16 ms reads 17 or
-- more, over 50 ms 51 or more.
function M.passed(p,spent)
    if spent>p[1] then p[1]=spent end
    if spent>0.0165 then p[2]=p[2]+1 end
    if spent>0.0505 then p[3]=p[3]+1 end
end
-- The gap line, the Lua twin of the native part's (glue/tick/worker.inc's log_gap, in coop-link.log; UE4SS stamps
-- both in UTC): a frame that starts over 100 ms after the last one names the 250 ms pass that ran in between, by its
-- length and its kit.slow and booth calls (took, set by peaked), or says none did. At most GAP_LINES from the first of
-- a minute, then one line says so: each frame of a long load is a gap.
local GAP_LINES=200 -- A save load, its warp and a hall's arrival logged 25 gaps in 64 s; 600 at most fit a minute.
M.took={slow=0,booth=0} -- Each peaked call's time, as last run.
local gap_lines,gap_since=0,-math.huge
function M.gap_line(began)
    local last=M.frame_began
    M.frame_began=began
    if not last or began-last<0.1005 then return end -- os.clock's whole ms, as passed reads them: 101 or more.
    if began-gap_since>=60 then gap_since,gap_lines=began,0 end
    gap_lines=gap_lines+1
    if gap_lines>GAP_LINES then
        if gap_lines==GAP_LINES+1 then log('gap lines: '..GAP_LINES..' this minute, no more until it ends') end
        return
    end
    local function ms(v) return string.format('%.0f',v*1000) end
    if M.pass_ended>last then
        log('gap '..ms(began-last)..' ms before this frame; 250 ms pass in it: '..ms(M.pass_took)..' ms (kit.slow '
            ..ms(M.pass_slow)..', booth '..ms(M.pass_booth)..')')
    else
        log('gap '..ms(began-last)..' ms before this frame; no pass in it')
    end
end
-- coop-chat.txt, taken and deleted at once: her chat lines to the chat (on the line above EVE while the feed cannot
-- show them: the UI off or failed, or still warming), her race lines to the race, her camp rests to the group module, a
-- line of ours that could not go to the chat's fail. Every 250 ms, and each frame while a race is armed.
function M.inbox()
    for _,line in ipairs(M.link.take_chat()) do
        if line.fail then M.chat.fail()
        elseif line.race then M.race.receive(line.race)
        elseif line.gift then
            local ok,e=true,nil
            if not M.off then ok,e=pcall(M.mailbox.receive,line.gift) end
            if not ok then log('gift: '..tostring(e)) end
        elseif line.rest then
            local ok,e=true,nil
            if not M.off then ok,e=pcall(M.group.rest,line.rest,line.from) end
            if not ok then log('rest: '..tostring(e)) end
        elseif line.text then
            local m=line.from and M.link.member(line.from)
            local got=M.chat.receive((m and m.name) or (M.link.friend()) or '',line.text,M.chat_clock)
            if got and not M.kit.ready() then
                local function said(w) return w.chat.said:format(got.name~='' and got.name or w.chat.partner) end
                local function body(w) return got.quick and w.chat.quick[got.quick] or got.plain or got.text end
                M.notice.say(said(M.words())..body(M.words()),said(T.en)..body(T.en))
            end
        end
    end
end
-- A pad event, routed as the keys route theirs (main/keys.lua). The host's question and the joiner's wait, while one
-- is open, take every word first (A is Jump and the D-pad uses items: for 1 s after it shows a press does nothing;
-- Decline has the focus, so a stray A declines; a held stick's or D-pad's repeats never move that focus).
-- menu (View held 1 s, the native part's event 7):
-- - nothing open, in a world with our HUD shown: in the lobby world near a seat SB's chairs left to menu_key, or while
--   EVE sits, it sits her down or stands her up (lobby_key, when seat_hint has a word); in the Xion lift's cabin it
--   rides the lift (M.lift_press); at a module's spot it opens that module's page on the SBO menu's Modes tab
--   (M.spot_press); elsewhere it does nothing;
-- - the SBO menu open, on any tab: it closes the menu; while the menu waits for a key it does nothing;
-- - the Sessions or Create a session screen open: it closes it; an open lobby screen (its question, C, B): it closes
--   B or C to the room;
-- - the chat box open: nothing.
-- While the chat box is open (no lobby screen over it) every other word goes to its pad layer (chat.lua's pad): the
-- strip and the on-screen keyboard. The code box takes only back, which closes it as Esc does: nothing is typed.
-- The open SBO menu, the Sessions screen and the Create a session screen take the six navigation words, LB and RB
-- (tab_left, tab_right) and Y (refresh); an open lobby screen takes the six, LB and RB on C's settings. While the menu
-- waits for a key only back acts: it stops the wait (menu.nav). The co-op saves' question takes up, down, select and
-- back. A pad alone is never stuck anywhere.
-- closet (D-pad Left tapped, the native part's event 14, after its left) opens nothing: SB binds CrossKey_Left to that
-- button and main/pass.lua asks closet off, so it should not come. One that still comes is logged only. With the chat
-- box open its left went to the box.
-- chat (D-pad Left pressed with LB already held, the native part's event 15, after its left) opens the chat box on its
-- pad keyboard through the chat module's export (M.chat_wheel.run('pad'), the function wheel's Chat), with our HUD
-- shown, none of our screens open, the game neither paused nor showing one of its own screens and no fight or cutscene
-- (M.chat_guard, main/ui.lua: a fight is an engaged enemy near, since LB's Guard puts EVE in battle stance). Otherwise
-- it logs why and does nothing. The box's refusal (outside a session, chat off) is said, as the function wheel's Chat says it. A quiet one
-- (again within 10 s) is logged only. SB still gets LB and D-pad Left.
-- function wheel (D-pad Right held 1 s, the native part's event bike) opens the function wheel (main/functions.lua),
-- in a world with our HUD shown, none of our screens open (the host's question, the Sessions screen and the Create a
-- session screen included) and the game neither paused nor showing one of its own screens, such as its inventory or
-- map; otherwise it logs why and does nothing. pause_tab (RB on the pause menu's last tab or LB on its first: the
-- native part's event 12) goes to the Online tab only (ui/kit/pause_tab.lua), never to one of our screens. left and
-- right (the D-pad or the left stick) that nothing above took switch the member spectate watches while our EVE is down
-- in a shared boss fight (fight/enemies/spectate.lua).
-- wheel (D-pad Left held 0.3 s, the native part's event 13) opens the emote wheel (eve/ui/wheel.lua) with
-- emote_pad=dpad_left, in a world with our HUD shown and none of our screens open; otherwise it logs why and does
-- nothing. While the wheel is open it takes LB and RB (its pages), A (play) and B (cancel); every other word is dropped.
-- While the pause menu's Online or Shop page shows (ui/kit/pause_tab.lua), every word but pause_tab goes to it first:
-- up, down, left, right, select and back act there, the others do nothing. Before it, while the pause menu's Equipment
-- page shows (closet/equip/page.lua, M.closet_equip.shown), each word but pause_tab goes to the page's pad: select on
-- our row wears it; left and right are swallowed there (the left stick makes them too); the words it does not take
-- (back with nothing of ours up among them, so SB's own Back runs) go on down this list. R3 and the D-pad Right press
-- are read by the page's tick, not here. An off closet's stub answers nil: nothing changes.
M.PAD={'up','down','left','right','select','back','menu','tab_left','tab_right','bike','refresh','pause_tab','wheel',
    'closet','chat'}
-- bike_key: EVE on the bike or off it, logged as a command is. A refusal also goes on screen, in
-- English as the bike gives it, since the press shows nothing else.
function M.bike_press(by)
    if M.off then return M.report(false,M.OFF) end
    local ran,ok,message=true,false,'the bike is off until the mod reloads' -- Bike off: its stub would say nil.
    if not M.off_modules['vehicles.bike'] then ran,ok,message=pcall(M.bike.toggle,by) end
    if not ran then ok,message=false,ok end
    M.report(ok,message)
    if not ok then M.say(tostring(message)) end
end
-- menu_key or View held in the Xion lift's cabin (world/xionlift) with the SBO menu shut: the lift's press, reported.
-- true when the ride starts; after a refusal menu_key opens the SBO menu as elsewhere (main/keys.lua).
function M.lift_press()
    if M.menu.is_open() or not (M.lift and M.lift.near()) then return false end
    local ok,why=M.lift.press()
    M.report(ok,why)
    return ok
end
-- The modules' spots, in this order: Survival Protocol's cabinet and vending kiosk (online/modes/sp/xion/spots.lua)
-- and the raid kiosk (world/raids/kiosk.lua). Each export has hint() ({say=function(words)} at the spot, else nil)
-- and press() (true when the press was its own). An export no module set is skipped.
M.SPOTS={'sp_spots','raid_kiosk'}
-- The SBO menu's hint of the first spot EVE stands at, or nil.
function M.spot_hint()
    for _,name in ipairs(M.SPOTS) do
        local h=M[name] and M.guarded(name,M[name].hint)
        if h then return h end
    end
end
-- menu_key or View held with the SBO menu shut: the first spot that takes the press opens its module's page on the
-- SBO menu's Modes tab. true when one took it.
function M.spot_press()
    if M.menu.is_open() then return false end
    for _,name in ipairs(M.SPOTS) do
        if M[name] and M.guarded(name,M[name].press)==true then return true end
    end
    return false
end
-- menu_key's path with nothing open in a world: B in the lobby world, the SBO menu on its Online tab elsewhere (its
-- Shop tab when p is 'shop'), its refusals said.
local function open_menu(p)
    if M.sbo.in_lobby() then return M.lobby_key() end
    local ok,why,shown,en=M.menu.open(p=='shop' and 'shop' or 'online') -- The pause menu's Shop tab: the menu's.
    if why then M.report(ok,why); M.say(shown or why,en) end
end
function M.pad_event(what)
    if what=='pause_tab' then return M.pause_tab.event(os.clock()) end
    if M.closet_equip.pad(what) then return end -- The Equipment page took it (nil from an off closet's stub).
    if M.pause_tab.page_shown() then return M.pause_tab.nav(what,os.clock()) end
    if M.wheel and M.wheel.is_open() then
        if what=='tab_left' or what=='tab_right' or what=='select' or what=='back' then M.wheel.nav(what) end
        return
    end
    if what=='wheel' then
        local why=not M.hud_shown and 'our HUD is not shown'
            or M.settings.emote_pad~='dpad_left' and 'emote_pad is off'
            or (M.approval.is_open() or M.lobby.is_open() or M.code_box.is_open() or M.box.is_open() or M.menu.is_open()
                or M.saves_ui.is_open() or M.open_screen()~=nil) and 'one of our screens is open'
            -- D-pad Left held in one of the game's own menus (a slider, the inventory) is the game's: logged only.
            or M.kit~=nil and M.kit.paused(true) and 'the game is paused or shows one of its screens'
        if why then log('pad: wheel ignored: '..why); return end
        log('pad: wheel')
        if M.off then return M.report(false,M.OFF) end
        return M.emote_wheel.press('pad')
    end
    if what=='bike' then
        local why=not M.hud_shown and 'our HUD is not shown'
            or (M.approval.is_open() or M.lobby.is_open() or M.code_box.is_open() or M.box.is_open() or M.menu.is_open()
                or M.saves_ui.is_open() or M.open_screen()~=nil) and 'one of our screens is open'
            or M.kit~=nil and M.kit.paused(true) and 'the game is paused or shows one of its screens'
            or not M.functions and 'the function wheel is not built'
        if why then log('pad: function wheel ignored: '..why); return end
        log('pad: function wheel')
        if M.off then return M.report(false,M.OFF) end
        return M.functions.press('pad')
    end
    if what=='chat' then
        local why=not M.hud_shown and 'our HUD is not shown'
            or (M.approval.is_open() or M.lobby.is_open() or M.code_box.is_open() or M.box.is_open() or M.menu.is_open()
                or M.saves_ui.is_open() or M.open_screen()~=nil) and 'one of our screens is open'
            or M.kit~=nil and M.kit.paused(true) and 'the game is paused or shows one of its screens'
            or M.chat_guard~=nil and M.chat_guard()
        if why then log('pad: chat ignored: '..why); return end
        log('pad: chat')
        if M.off then return M.report(false,M.OFF) end
        local ran,ok,message,shown=pcall(function() return M.chat_wheel.run('pad') end)
        if not ran then ok,message,shown=false,ok,nil end
        if message==nil then return log('pad: chat: the online sessions are off') end -- Their stub answers nothing.
        log(tostring(message))
        if shown then M.say(shown,message) elseif shown==nil and not ok then M.say(tostring(message),message) end
        return
    end
    if what=='closet' then return log('pad: D-pad Left tap ignored') end
    if M.approval.is_open() then return M.approval.nav(what) end
    local screen=M.open_screen()
    if screen and not M.lobby.is_open() then
        if what~='menu' then return screen.nav(what) end
        if screen==M.menu then
            if M.menu.capturing() then return end
            log('pad: menu')
            return M.menu.close()
        end
        log('pad: menu')
        return screen.close()
    end
    if M.box.is_open() and not M.lobby.is_open() then -- Before the tab words: LB, RB and Y are the keyboard's.
        if what~='menu' then M.box.pad(what) end
        return
    end
    if what=='tab_left' or what=='tab_right' or what=='refresh' then
        if what~='refresh' and M.lobby.is_open()=='settings' then M.lobby.nav(what) end
        return
    end
    if M.lobby.is_open() then
        if what~='menu' then return M.lobby.nav(what) end
        if M.lobby.is_open()~='popup' then
            log('pad: menu')
            M.lobby_room()
        end
        return
    end
    if M.code_box.is_open() then
        if what=='back' then M.code_box.cancel() end
        return
    end
    if M.saves_ui.is_open() then
        if what=='up' or what=='down' or what=='select' or what=='back' then M.saves_ui.nav(what) end
    elseif what=='menu' and M.hud_shown then
        log('pad: menu') -- Logged even when the hold does nothing here: the log shows it reached Lua.
        if M.seat_hint() then return M.lobby_key() end
        if not M.lift_press() then M.spot_press() end -- The Xion lift's ride, else a module's spot.
    elseif (what=='left' or what=='right') and M.spectate and M.spectate.watching() then
        M.spectate.switch(what)
    end
end
-- The pause menu's Online tab (ui/kit/pause_tab.lua), made after pad_event: it enters the Online page. Logging [PT]
-- lines. Its button, its page and its entry run on the game thread; RB comes as pad_event's pause_tab, a click through
-- main/keys.lua's LEFT_MOUSE_BUTTON bind, the page's keys through main/keys.lua's binds and pad_event.
local function pt_log(m) print('[StellarCoop][PT] '..tostring(m)..'\n') end
-- The Online page (ui/kit/online_page.lua), made behind its own guard: a page that does not load or build is off until
-- the mod reloads, with one line. The Online tab then opens the co-op menu as before; the kit, the co-op menu and the
-- keys go on. Its words are the co-op menu's. Its ctx (the fields online_model.lua reads) is read at each call: the
-- link's state, the chat box and the values of coop-settings.txt. Its mouse is the kit's pointer.
-- Its rows change a value, take a key, host, invite and write the bug report through the co-op menu's own act and bind
-- (ui/kit/menu.lua); a row that still needs the game world runs through the co-op menu's away once the pause tab closed
-- the pause menu. Find a session shows in its rows through the Sessions screen's own tab, searches and joins
-- (online/session/ui/sessions.lua), Join with a code through the code box's own check and join
-- (online/session/join.lua): each nil while the online sessions are off. Lobby menu and our version in its ctx. Invite
-- a friend lists the online Steam friends through the link.
-- The weather forecast's section comes from world/weather's forecast export, nil while the weather is off.
local page_built,page=pcall(function()
    return require('ui.kit.online_page').new({log=pt_log,words=M.words,
        sound=function(name) if M.kit then M.kit.sound(name) end end,
        guide_words=function()
            return require('ui.text.guide').pick(M.kit and M.kit.language(),M.settings and M.settings.ui_language)
        end,
        ctx=function()
            local c=M.online_ctx()
            c.words=c.words or M.words() -- online_ctx gives no words with no link; the page titles index them.
            -- No M.sbo without the native part.
            c.lobby,c.version=M.sbo~=nil and M.sbo.in_lobby()==true,M.VERSION
            return c
        end,
        theme=require('ui.kit.kit').THEME,pointer=function() if M.kit then return M.kit.pointer() end end,
        mouse_wheel=function() return M.mouse_wheel and M.mouse_wheel() end,
        act=function(...) return M.menu.act(...) end,bind=function(...) return M.menu.bind(...) end,
        -- The modules' blocks of the SBO category: each export a function(words) -> its block or nil.
        blocks=function(words)
            local list={}
            for _,name in ipairs({'name_block','staff_block','character_block'}) do
                local b=type(M[name])=='function' and M[name](words) or nil
                if type(b)=='table' then list[#list+1]=b end
            end
            return list
        end,
        sessions=require('main.loader').get(M,'online.session','sessions'),
        code=require('main.loader').get(M,'online.session','code_box'),
        forecast=require('main.loader').get(M,'world.weather','forecast'),
        link=function() return M.link end}) -- Invite a friend's picker (ui/kit/friend_picker.lua).
end)
if not page_built then
    pt_log('online page: off until the mod reloads: '..tostring(page))
    page=nil
end
-- The Shop page (tab 10): the same page over ui/kit/shop_model.lua, behind its own guard. A row a shop of M.shops (an
-- off module's left out: with both off it shows empty); select answers 'away' and the shop opens once the pause menu
-- closed (away below). Off a co-op save each row shows the lock word and its act refuses with it.
local shop_built,shop_page=pcall(function()
    local Shop=require('ui.kit.shop_model')
    return require('ui.kit.online_page').new({log=pt_log,words=M.words,
        sound=function(name) if M.kit then M.kit.sound(name) end end,
        guide_words=function()
            return require('ui.text.guide').pick(M.kit and M.kit.language(),M.settings and M.settings.ui_language)
        end,
        ctx=function() return {} end,
        theme=require('ui.kit.kit').THEME,pointer=function() if M.kit then return M.kit.pointer() end end,
        mouse_wheel=function() return M.mouse_wheel and M.mouse_wheel() end,
        model=Shop.new({words=M.words,shops=function() return M.shops and M.shops() or {} end,
            coop_slot=function(w) return M.coop_slot(w) end}),
        away_rows=Shop.AWAY,act=function() return false,M.words().hub.shop.locked end})
end)
if not shop_built then
    pt_log('shop page: off until the mod reloads: '..tostring(shop_page))
    shop_page=nil
end
M.pause_tab=require('ui.kit.pause_tab').new({log=pt_log,page=page,shop=shop_page,
    sound=function(name) if M.kit then M.kit.sound(name) end end,
    ready=function() return M.link~=nil and require('core.unreal').controller()~=nil end,
    enabled=function() return M.settings~=nil and M.settings.pause_tab==true end,
    word=function() return M.words().pause_tab.tab end,shop_word=function() return M.words().hub.tabs.shop end,
    paused=function() return M.kit~=nil and M.kit.paused(true) end,
    open=open_menu,
    -- The give-up notice: a shop step's own words, the SBO menu's for the others.
    notice=function(what)
        if type(what)=='string' and what:find('^shop_') then
            return M.say(M.words().pause_tab.shop_stuck,T.en.pause_tab.shop_stuck)
        end
        M.say(M.words().pause_tab.stuck,T.en.pause_tab.stuck)
    end,
    -- A row of the Online page that needs the game world, once SB closed the pause menu: the co-op menu's own run of
    -- it. The bug report's words go on the notice line, where the co-op menu shows them under its rows. A shop of the
    -- Shop page: its open from M.shops, as the F5 Shop tab opens it; a refusal said on screen.
    -- A block row's function (ui/kit/online_page.lua's act) is called here, in pcall: the pause tab's own log line
    -- names a string.
    away=function(action)
        if type(action)=='function' then
            local ok,why=pcall(action)
            if not ok then pt_log('online page: a block row failed after the close: '..tostring(why)) end
            return
        end
        if action=='lobby_menu' then -- As the F5 Online tab's Lobby menu row (main/ui.lua).
            local ok,why=M.lobby.open('menu')
            if ok then M.sbo.to_menu() else M.report(false,why) end
            return
        end
        local id=action:match('^shop_(%a+)$')
        if id then
            for _,shop in ipairs(M.shops and M.shops() or {}) do
                if shop.id==id then
                    local ok,why=shop.open()
                    if not ok and why then M.say(why) end
                    return
                end
            end
            return log('pause tab: shop '..id..' is off; nothing opened')
        end
        local ok,note=M.menu.away(action)
        if action=='report' and note then M.say(note,ok and T.en.report or note) end
    end,
    ask=function(line) return M.ask(line)() end,close=M.pause_close,enter=M.pause_enter,tab=M.pause_page,
    asked=M.pause_asked})
RegisterConsoleCommandHandler('coop',function(_,parameters)
    M.typed_at=os.clock()
    -- A seventh word too, so a command that takes six (coop leviathan show) refuses one more.
    local name,a,b,c,d,e,f=parameters[1],parameters[2],parameters[3],parameters[4],parameters[5],parameters[6],
        parameters[7]
    -- Its text, whatever the number of words: a mark, an SBO name (spaces between letters), a staff command's reason.
    if name=='mark' or name=='name' or name=='gm' then a=table.concat(parameters,' ',2) end
    ExecuteInGameThread(function() M.run(name,a,b,c,d,e,f) end)
    return true
end)
end
