-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- An XInput pad (the native part's coop_pad) and the mouse in the co-op UI, through main.lua on fixture.lua's fake kit;
-- the focus watchdog; coop ui reset and coop ui off; the Lua frame time, logged once a minute with the UI up; and the
-- gap lines.
dofile('tests/lua/main/fixture.lua')
-- An XInput pad (the native part reads it; pad_test tests its events): each frame up to 8 events, routed as the keys
-- route theirs. With nothing open in a world, View held opens the co-op menu as menu_key does, its refusals said the
-- same way; the menu takes the six navigation words and View held closes it; the co-op saves' question takes up, down,
-- select and back; LB, RB and Y are taken and do nothing, as nothing here has tabs or a Refresh; the Online tab's
-- event (12) goes to the pause tab only. The host's question
-- takes the D-pad, A and B from 1 s after it shows (a left or right click too), never View held. Nothing while the menu
-- waits for a key (B still stops the wait, A puts back its default), at the title with nothing open, or after coop off;
-- the chat box and the code box take only B, which closes them. An older DLL: one log line, no pad. The Online tab's
-- close goes to the native part's coop_pause_close; an older DLL without it: no close can work.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',false,false
    load_main(true)
    assert(not logged('Native pad unavailable'),'The export found')
    pad(7); assert(#pd.q==0 and not kit_shown.menu and not logged('pad: menu'),'No world: nothing')
    in_world,kit_ready,kit_paused=true,true,true; quarter()
    pad(7)
    assert(logged('pad: menu') and last()=='[StellarCoop] STOP: the co-op menu does not open while the game is paused '
        ..'or shows a menu\n' and fed()=='The co-op menu does not open while the game is paused or shows a menu.',last())
    kit_paused=false
    pad(7); assert(kit_shown.menu and kit_input and focus()=='Host a session' and kit_sounds[#kit_sounds]=='open')
    pad(2); assert(focus()=='Find a session' and kit_sounds[#kit_sounds]=='move')
    pad(1); assert(focus()=='Host a session')
    pad(7); assert(not kit_shown.menu,'View held again closes it')
    pad(7); pad(6); assert(not kit_shown.menu and kit_sounds[#kit_sounds-1]=='back','B on the main page closes it')
    -- LB, RB and Y (8, 9 and 11 values back: tab_left, tab_right and refresh) are taken like the others; the co-op
    -- menu has no tabs and no Refresh, so they change nothing there. The down after them in the same frame still
    -- moves.
    pad(7); assert(kit_shown.menu and focus()=='Host a session')
    local sounds=#kit_sounds
    pad(8,9,11,2)
    assert(#pd.q==0 and focus()=='Find a session' and #kit_sounds==sounds+1 and not logged('pad: error'),
        'LB, RB and Y taken, nothing done')
    pad(7); assert(not kit_shown.menu)
    -- 12 (pause_tab, the Online tab's RB from the native part) goes to the pause tab only, never to a screen's nav.
    pad(7); assert(kit_shown.menu and focus()=='Host a session')
    pad(12)
    assert(kit_shown.menu and focus()=='Host a session' and #pt.events==1
        and not table.concat(printed,'|'):find('pad: error',1,true),
        'The Online tab event changes nothing in the open co-op menu')
    -- 13 (wheel, D-pad Left held 0.3 s) never reaches a screen's nav either.
    local moved=#kit_sounds
    pad(13)
    assert(kit_shown.menu and focus()=='Host a session' and #kit_sounds==moved and not logged('pad: error'),
        'The wheel event changes nothing in the open co-op menu')
    pad(7)
    -- The tab's close: the native part's coop_pause_close, its answer read from how many of three arguments come back.
    pc.answer=1; assert(pt.o.close()==true and pc.calls==1,'1: SB closed it')
    pc.answer=2
    local ok,why,lasting=pt.o.close()
    assert(not ok and why=='the game has no pause menu open' and not lasting,'2: none open, for now')
    pc.answer=3; ok,why,lasting=pt.o.close()
    assert(not ok and why:find('refused the close',1,true) and lasting,'3: off for good')
    pc.answer=1
    -- At most 8 a frame: the rest the next frame, where a 0 ends the taking.
    pad(7); assert(kit_shown.menu)
    local calls=pd.calls
    for _=1,10 do pd.q[#pd.q+1]=2 end
    loops[1].f(); assert(pd.calls==calls+8 and #pd.q==2,pd.calls-calls)
    loops[1].f(); assert(pd.calls==calls+11 and #pd.q==0,pd.calls-calls)
    -- A selects; left and right change a value row; a key row waiting for a key takes no pad event but B and A.
    to('Options'); pad(5)
    assert(focus()=='Open this menu')
    pad(5); assert(select(2,focus())=='Press a key')
    pad(2,1,3,4,7); assert(kit_shown.menu and focus()=='Open this menu' and select(2,focus())=='Press a key',
        'Waiting: the pad does nothing')
    pad(6); assert(select(2,focus())=='F5' and kit_shown.menu,'B: not waiting')
    pad(5,5); assert(select(2,focus())=='F5' and kit_shown.menu and settings_text:find('menu_key=F5',1,true),
        'A: the default')
    to('Photo sync'); assert(select(2,focus())=='Both')
    pad(4); assert(select(2,focus())=='Notice only' and settings_text:find('photo_sync=notice',1,true))
    pad(3); assert(select(2,focus())=='Both')
    pad(6); assert(focus()=='Options' and kit_shown.menu,'B: back to the main page')
    pad(6); assert(not kit_shown.menu)
    -- The code box (Join with a code): typing, the pad takes only B, which closes it as Esc does.
    key('F5'); to('Join with a code'); key('RETURN'); assert(kit_shown.code and not kit_shown.menu)
    pad(5,2,7); assert(kit_shown.code and not kit_shown.menu,'The code box: A, down and View held do nothing')
    pad(6); assert(not kit_shown.code and not kit_shown.menu,'B closes it')
    -- The chat's box, in a session: the same.
    link_mode,chat_active='host',true
    key('RETURN'); clock=clock+0.25; loops[1].f(); assert(kit_shown.chat) -- Quarters: the frame time test below.
    pad(5,7); assert(kit_shown.chat and not kit_shown.menu,'The chat box: A and View held do nothing')
    pad(6); assert(not kit_shown.chat and not kit_shown.menu,'B closes it')
    -- The host's question: for 1 s after it shows every pad event does nothing (its buttons are the game's in a fight);
    -- then the D-pad moves, A answers with the focused button and B declines. View held never does anything there.
    link_pending={id='76561198000000008',name='Two'}
    quarter(); assert(kit_shown.ask)
    local n=#asked
    pad(5,6,1,2,7); assert(kit_shown.ask and #asked==n and not kit_shown.menu,'The host\'s question: 1 s with nothing')
    clock=clock+1
    pad(7); assert(kit_shown.ask and #asked==n and not kit_shown.menu,'View held: nothing')
    pad(5); assert(not kit_shown.ask and asked[#asked]=='deny 76561198000000008','A on Decline, focused: denied')
    link_pending={id='76561198000000009',name='Three'}
    quarter(); clock=clock+1
    pad(1,5); assert(not kit_shown.ask and asked[#asked]=='allow 76561198000000009','Up, then A: let in')
    -- The Online tab's event under the question: the pause tab's only; the focus stays on Decline.
    link_pending={id='76561198000000020',name='Eight'}
    quarter(); clock=clock+1
    pad(12); assert(kit_shown.ask and #pt.events==2,'The question stays')
    pad(5); assert(not kit_shown.ask and asked[#asked]=='deny 76561198000000020','A on Decline, still focused: denied')
    link_pending={id='76561198000000010',name='Four'}
    quarter(); clock=clock+1
    pad(6); assert(not kit_shown.ask and asked[#asked]=='deny 76561198000000010','B: denied')
    -- The mouse on it: a left click on its Accept row lets the player in, a right click declines.
    link_pending={id='76561198000000011',name='Five'}
    quarter(); clock=clock+1
    kit_views.ask.rows[1].hover=true; key('LEFT_MOUSE_BUTTON'); kit_views.ask.rows[1].hover=nil
    assert(not kit_shown.ask and asked[#asked]=='allow 76561198000000011','A click on Accept: let in')
    link_pending={id='76561198000000012',name='Six'}
    quarter(); clock=clock+1
    key('RIGHT_MOUSE_BUTTON'); assert(not kit_shown.ask and asked[#asked]=='deny 76561198000000012','Right click: denied')
    link_pending={id='76561198000000013',name='Seven'}
    quarter(); assert(kit_shown.ask)
    coop('ui','reset'); assert(not kit_shown.ask and asked[#asked]=='deny 76561198000000013')
    link_mode,chat_active,link_pending='none',false,nil
    -- coop off: no event taken.
    coop('off'); calls=pd.calls
    pad(7); assert(pd.calls==calls and not kit_shown.menu,'Off: the pad is not read')
    pd.q={}
    -- The co-op saves' question at the title: up, down, select and back; View held, left and right do nothing.
    in_world,at_title=false,true
    saves_info={saves='main',convert='idle',slot='none',steamid='76561198000000001'}
    load_main(true)
    local saves_view=kit_views.saves
    kit_ready=true; quarter(); quarter()
    assert(kit_shown.saves and saves_view.rows[1].st=='focus')
    pad(7,3,4,8,9); assert(kit_shown.saves and saves_view.rows[1].st=='focus' and not kit_shown.menu
        and not logged('pad: menu'))
    pad(2); assert(saves_view.rows[2].st=='focus')
    local before=#asked
    pad(5); assert(kit_shown.saves and #asked==before,'A within 1 s of the question showing: nothing')
    clock=clock+1
    pad(1); pad(5); clock=clock+0.25; loops[1].f()
    assert(asked[#asked]=='saves coop' and kit_holder=='saves','A chose')
    pad(6); assert(asked[#asked]=='saves main' and not kit_shown.saves,'B: withdrawn, closed')
    pad(7); assert(not kit_shown.menu and not logged('pad: menu'),'The title, nothing open: View held does nothing')
    saves_info,at_title,kit_ready={},false,false
    -- An older DLL without coop_pad: one log line, the rest as before.
    pd.missing=true
    load_main(true)
    local lines=0
    for _,line in ipairs(printed) do if line:find('Native pad unavailable',1,true) then lines=lines+1 end end
    assert(lines==1 and logged('Native pad unavailable (no controller in the co-op menu): not exported'),
        table.concat(printed,'|'))
    -- One without coop_pause_close: the Online tab's close can never work.
    pc.missing=true
    load_main(true)
    local ok,why,lasting=pt.o.close()
    assert(not ok and why=='the native part has no coop_pause_close (not exported)' and lasting and pc.calls==0)
    pc.missing=false
    in_world,kit_ready=true,true; quarter()
    loops[1].f(); key('F5'); assert(kit_shown.menu and pd.calls==0,'The keys still work')
    pd.missing,in_world,kit_ready=false,false,false
end)()

-- The mouse in the co-op menu (ui/kit/menu.lua for real; the fake kit's rows say whether the mouse is over them). Each
-- 100 ms the row the mouse moved onto takes the focus (the move sound, drawn); the row under it as the menu opens, or a
-- mouse resting while the keys move, never takes it; a header or an empty slot, nothing. A left click selects the row
-- under the mouse as Enter does (Leave still asks twice), on a header or no row nothing; a right click goes back,
-- closing it on the main page. Closed, both buttons are the game's: nothing queued (the left one is the saves'
-- question's, or the pause menu's Online tab's while a pause menu holds it).
;(function()
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    -- Clock steps in binary fractions: the frame time test below needs sums it can take back exactly.
    local rows=menu_view.rows -- Drawn: SESSION, Host, Find a session, Join with a code, SETTINGS, Options, HELP,
    local function hover(i) -- report, Close. The mouse over slot i (nil: none), then a frame.
        for j,r in ipairs(rows) do r.hover=j==i or nil end
        loops[1].f()
    end
    local queued_at=executes
    press('LEFT_MOUSE_BUTTON'); press('RIGHT_MOUSE_BUTTON'); assert(executes==queued_at,'Closed: not queued')
    -- A pause menu holding the Online tab arms it: a left click then goes to the tab on the game thread.
    pt.armed=true
    key('LEFT_MOUSE_BUTTON'); assert(#pt.clicks==1 and not kit_shown.menu,'The Online tab takes the click')
    pt.armed=false
    rows[3].hover=true
    key('F5'); hover(3); assert(focus()=='Host a session','Under the mouse as it opens: not taken')
    local sounds=#kit_sounds
    clock=clock+0.125; hover(4)
    assert(focus()=='Join with a code' and #kit_sounds==sounds+1 and kit_sounds[#kit_sounds]=='move','Moved onto')
    key('DOWN_ARROW'); assert(focus()=='Options')
    for _=1,3 do clock=clock+0.125; hover(4) end
    assert(focus()=='Options','A resting mouse leaves the keys alone')
    clock=clock+0.125; hover(2); assert(focus()=='Host a session')
    clock=clock+0.0625; hover(3); assert(focus()=='Host a session','Every 100 ms only')
    clock=clock+0.0625; hover(3); assert(focus()=='Find a session')
    sounds=#kit_sounds
    for _,i in ipairs({5,15,false}) do clock=clock+0.125; hover(i or nil) end
    assert(focus()=='Find a session' and #kit_sounds==sounds,'A header, an empty slot, no row: nothing')
    -- Clicks: on a header or no row nothing; on a row, that row selected (Options opens its page), wherever the keys
    -- left the focus.
    hover(5); key('LEFT_MOUSE_BUTTON'); hover(nil); key('LEFT_MOUSE_BUTTON')
    assert(kit_shown.menu and focus()=='Find a session' and #kit_sounds==sounds,'A click on no row: nothing')
    local clicks=#kit_calls
    hover(6); key('LEFT_MOUSE_BUTTON')
    assert(focus()=='Open this menu' and kit_sounds[#kit_sounds]=='select','A click selects the row under the mouse')
    assert(kit_said('click nil')>clicks,'The kit puts our focus back')
    -- A key row waiting for a key: the mouse moves nothing, and the row it moved onto meanwhile is not taken after; a
    -- right click stops the wait.
    key('RETURN'); assert(select(2,focus())=='Press a key')
    clock=clock+0.125; hover(3); clock=clock+0.125; hover(4)
    assert(focus()=='Open this menu' and select(2,focus())=='Press a key','Waiting: the mouse moves nothing')
    key('RIGHT_MOUSE_BUTTON'); clock=clock+0.125; hover(4)
    assert(focus()=='Open this menu' and select(2,focus())~='Press a key','Right click: not waiting, nothing taken')
    -- The mouse onto the last slot scrolls the page down by one, onto the first up by one. The keys take the page one
    -- row down first: the last slot then holds a row, not the PARTNER header.
    for _=1,20 do key('DOWN_ARROW') end
    assert(focus()=='Name tag' and rows[1].l=='Bring out or put away the rifle',focus()..' / '..tostring(rows[1].l))
    local last=rows[15].l
    clock=clock+0.125; hover(15)
    assert(focus()==last and rows[14].l==last and rows[15].l~=last,'The last slot: one row down')
    clock=clock+0.125; hover(1)
    assert(focus()=='Emote wheel key' and rows[1].l=='Bring out or put away the rifle' and rows[2].st=='focus',
        'The first slot: one row up')
    key('RIGHT_MOUSE_BUTTON'); assert(kit_shown.menu and focus()=='Options','Right click: back to the main page')
    key('RIGHT_MOUSE_BUTTON'); assert(not kit_shown.menu and kit_sounds[#kit_sounds-1]=='back','And it closes')
    -- Hosting: Leave on two clicks within 3 s, as with Enter.
    link_mode='host'
    key('F5'); hover(2)
    local n=#asked
    key('LEFT_MOUSE_BUTTON'); assert(#asked==n and menu_view.note.s=='Select again within 3 s to leave.')
    clock=clock+1; key('LEFT_MOUSE_BUTTON'); assert(asked[#asked]=='leave','The second click leaves')
    for i,r in ipairs(rows) do if r.l=='Close' then hover(i) end end
    key('LEFT_MOUSE_BUTTON'); assert(not kit_shown.menu,'Close')
    link_mode,in_world,kit_ready='none',false,false
end)()

-- Spectate (fight/enemies/spectate.lua) while our EVE is down in a shared boss fight: the pad's left and right that
-- nothing else took switch the member it watches; the co-op menu open takes them first. The left and right arrows the
-- same way, never A, Q or D, nor while the code box or the chat box is open; nothing while it does not watch.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    pad(3,4); assert(#sp.switches==0,'Not watching: nothing')
    key('LEFT_ARROW'); assert(#sp.switches==0)
    sp.watching=true
    pad(3); assert(table.concat(sp.switches,'|')=='left','left: '..table.concat(sp.switches,'|'))
    pad(4); assert(table.concat(sp.switches,'|')=='left|right')
    pad(1,2); assert(#sp.switches==2,'up and down: nothing')
    key('F5'); assert(kit_shown.menu and focus()=='Host a session')
    pad(3,4); assert(#sp.switches==2 and kit_shown.menu,'The menu takes them')
    key('LEFT_ARROW'); assert(#sp.switches==2 and kit_shown.menu,'The menu takes the arrow')
    key('F5'); assert(not kit_shown.menu)
    key('LEFT_ARROW'); key('RIGHT_ARROW')
    assert(table.concat(sp.switches,'|')=='left|right|left|right',table.concat(sp.switches,'|'))
    key('A'); key('Q'); key('D'); key('UP_ARROW'); key('DOWN_ARROW')
    assert(#sp.switches==4,'A, Q, D and the up and down arrows: no switch')
    -- A box that takes typing keeps the arrows for its cursor: the code box (Join with a code), then the chat box.
    key('F5'); to('Join with a code'); key('RETURN'); assert(kit_shown.code and not kit_shown.menu)
    key('LEFT_ARROW'); key('RIGHT_ARROW')
    assert(#sp.switches==4 and kit_shown.code,'The code box keeps the arrows: '..table.concat(sp.switches,'|'))
    pad(6); assert(not kit_shown.code)
    link_mode,chat_active='host',true
    key('RETURN'); clock=clock+0.25; loops[1].f(); assert(kit_shown.chat)
    key('LEFT_ARROW'); key('RIGHT_ARROW')
    assert(#sp.switches==4 and kit_shown.chat,'The chat box keeps the arrows: '..table.concat(sp.switches,'|'))
    pad(6); assert(not kit_shown.chat)
    key('RIGHT_ARROW')
    assert(table.concat(sp.switches,'|')=='left|right|left|right|right','The box closed: the arrow switches')
    link_mode,chat_active='none',false
    -- The camera's frame each frame, right after the ghost's place (main/frame.lua).
    local frames=sp.frames
    loops[1].f()
    assert(sp.frames==frames+1 and sp.placed==frames,
        'One frame call after the place: '..sp.frames..' '..tostring(sp.placed))
    sp.watching=false
    in_world,kit_ready=false,false
end)()

-- The focus watchdog (the kit's lost(); ui_kit_test tests when it fires): the 250 ms loop then runs what coop ui reset
-- runs, before the menu's slow (the menu closed, an open host's question denied, the game's input given back now), and
-- logs who lost the focus; no notice on screen.
;(function()
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    key('F5'); assert(kit_shown.menu and kit_input)
    local calls,feed,lines=#kit_calls,#chat_calls,#said
    quarter(); assert(kit_shown.menu and not kit_said('reset nil'),'Not fired: nothing')
    kit_lost='menu'; quarter()
    assert(not kit_shown.menu and kit_said('reset nil')>kit_said('slow true') and kit_said('slow true')>calls,
        'Closed after the kit\'s slow, the input given back now')
    assert(logged('focus watchdog: menu lost the focus for 1 s: co-op UI closed, the game has its input back'),
        'Logged')
    for i=feed+1,#chat_calls do assert(not chat_calls[i]:find('focus',1,true),'Nothing in the feed') end
    for i=lines+1,#said do assert(not said[i]:find('focus',1,true),'Nothing on the line above EVE') end
    link_mode='host'
    link_pending={id='76561198000000004',name='Six'}
    quarter(); assert(kit_shown.ask and kit_holder=='ask')
    -- Under the host's question, in the second after it shows, either mouse button only has the kit put our focus back.
    local asks,clicks=#asked,0
    calls=#kit_calls
    key('LEFT_MOUSE_BUTTON'); key('RIGHT_MOUSE_BUTTON')
    for i=calls+1,#kit_calls do if kit_calls[i]=='click nil' then clicks=clicks+1 end end
    assert(clicks==2 and kit_shown.ask and #asked==asks,'Our focus back, nothing answered')
    kit_lost='ask'; quarter()
    assert(asked[#asked]=='deny 76561198000000004' and not kit_shown.ask
        and logged('focus watchdog: ask lost the focus for 1 s: co-op UI closed, the game has its input back'))
    link_mode,link_pending,in_world,kit_ready='none',nil,false,false
end)()

-- coop ui reset (UI-DESIGN 7.5): the menu (or the chat's box) closed and the game's input given back at once, whoever
-- holds it; coop ui off (7.6): the kit stopped, the menu and the box with it.
settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
load_main(true)
kit_ready=true; quarter()
-- Once a minute with the UI up: the Lua frame time of the ghost's place, the Doro look and the UI's ticks, over the
-- minute's frames; then the longest frame and 250 ms pass with their counts over 16 ms and over 50 ms, and the longest
-- call of mxiii, lion, scene, booth and kit.slow. Here one frame's lion tick takes 20 ms and one pass's kit.slow 62.5
-- ms; the next minute starts from nothing.
local start=clock
loops[1].f(); clock=clock+30; li.cost=0.02; loops[1].f(); li.cost=nil
kit_slow_cost=0.0625; quarter(); kit_slow_cost=nil
assert(not logged('Lua frame time'),'Not before a minute')
clock=start+60; loops[1].f()
assert(last()=='[StellarCoop] Lua frame time, last 60 s: ghost 0.000 ms, doro 0.000 ms, race 0.000 ms, UI 0.000 ms a '
    ..'frame (3 frames); longest frame 20.0 ms (1 over 16 ms, 0 over 50 ms): mxiii 0.0 ms, lion 20.0 ms, scene 0.0 ms; '
    ..'longest 250 ms pass 62.5 ms (1 over 16 ms, 1 over 50 ms): booth 0.0 ms, kit.slow 62.5 ms; slowest calls: kit '
    ..'62.5 ms, lion 20.0 ms\n',last()) -- The guarded calls of 16 ms or more, by their names: what a slow pass spent.
clock=start+120; loops[1].f()
assert(last()=='[StellarCoop] Lua frame time, last 60 s: ghost 0.000 ms, doro 0.000 ms, race 0.000 ms, UI 0.000 ms a '
    ..'frame (1 frames); longest frame 0.0 ms (0 over 16 ms, 0 over 50 ms): mxiii 0.0 ms, lion 0.0 ms, scene 0.0 ms; '
    ..'longest 250 ms pass 0.0 ms (0 over 16 ms, 0 over 50 ms): booth 0.0 ms, kit.slow 0.0 ms\n',last())
start=clock
local lines=#printed
kit_ready=false; clock=start+120; loops[1].f(); kit_ready=true
assert(not table.concat(printed,'|',lines+1):find('Lua frame time',1,true),'Not while the UI is down (a map loads, '
    ..'warming)')
-- A frame that starts over 100 ms after the last one logs a gap line, the Lua twin of the native part's
-- (coop-link.log): the 250 ms pass that ran in between, with its kit.slow and booth calls, or none. A pass before the
-- last frame is not in the gap. At most 200 lines a minute from the first, then one line says so; the next minute logs
-- again.
lines=#printed
clock=clock+60; loops[1].f() -- A minute after the lines above: this one starts a minute of its own.
assert(printed[lines+1]=='[StellarCoop] gap 60000 ms before this frame; no pass in it\n',printed[lines+1])
clock=clock+0.1; loops[1].f()
assert(not last():find('gap',1,true),'100 ms is no gap')
kit_slow_cost=0.125; quarter(); kit_slow_cost=nil
loops[1].f()
assert(last()=='[StellarCoop] gap 375 ms before this frame; 250 ms pass in it: 125 ms (kit.slow 125, booth 0)\n',last())
clock=clock+0.25; loops[1].f()
assert(last()=='[StellarCoop] gap 250 ms before this frame; no pass in it\n',last())
quarter(); loops[1].f(); clock=clock+0.5; loops[1].f()
assert(last()=='[StellarCoop] gap 500 ms before this frame; no pass in it\n',last())
lines=#printed
for _=1,200 do clock=clock+0.2; loops[1].f() end -- 40 s of a load at 5 frames a second.
local gaps={}
for i=lines+1,#printed do if printed[i]:find('gap',1,true) then gaps[#gaps+1]=printed[i] end end
assert(#gaps==196 and gaps[196]=='[StellarCoop] gap lines: 200 this minute, no more until it ends\n',#gaps..' '..
    tostring(gaps[196]))
lines=#printed
clock=clock+60; loops[1].f()
assert(printed[lines+1]=='[StellarCoop] gap 60000 ms before this frame; no pass in it\n',printed[lines+1])
key('F5'); assert(kit_shown.menu and kit_input)
coop('ui','reset')
assert(not kit_shown.menu and kit_calls[#kit_calls]=='reset nil' and last()=='[StellarCoop] OK: co-op UI reset: menu '
    ..'and chat closed, the game has its input back\n',last())
key('F5'); assert(kit_shown.menu)
coop('ui','off')
assert(kit_calls[#kit_calls]=='stop nil' and last():find('OK: co-op UI off until the mod reloads',1,true),last())
in_world=false

-- The emote wheel (eve/ui/wheel.lua on ui/kit/wheel.lua): emote_key (F2) opens it in a world with nothing open; while
-- it is open the F-keys, Enter and the navigation keys do nothing but Q, A and E (its pages), Esc (cancel) and the
-- mouse buttons (a left click plays, a right click is the next page); the release of F2 plays the slot pointed at
-- through coop emote. D-pad Left held (the native part's 13) opens it with emote_pad=dpad_left; LB, RB, A and B are
-- its own then; the rest is dropped. EVE busy: not opened, said. emote_key=none and emote_pad=off turn each off;
-- after coop off, F2 is refused as a command is. An older DLL without the reads: refused, said once a press.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    local function frame() loops[1].f() end
    local function em_logged(text) return table.concat(printed,'|'):find('[StellarCoop][EM] '..text..'\n',1,true)~=nil end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    wh.fkey=2
    key('F2')
    assert(logged('key F2: emote') and kit_shown.wheel and kit_holder=='wheel' and wh.centred==1
        and kit_sounds[#kit_sounds]=='wheel_open' and em_logged('wheel: open on Greeting (F2)'))
    key('F5'); key('RETURN'); key('S')
    assert(not kit_shown.menu and not logged('key F5: menu'),'Its keys only')
    key('E'); assert(kit_sounds[#kit_sounds]=='change' and kit_views.wheel.page.s=='Cut','E: the next page')
    key('Q'); assert(kit_views.wheel.page.s=='Greeting','Q: the previous one')
    key('RIGHT_MOUSE_BUTTON'); assert(kit_views.wheel.page.s=='Cut','A right click: the next page')
    key('A'); assert(kit_views.wheel.page.s=='Greeting','A: the previous one too')
    wh.stick=19 -- 92.5 degrees: slot 2 of a 3-slot ring, the left wave.
    frame()
    assert(kit_sounds[#kit_sounds]=='wheel_move' and kit_views.wheel.name.s=='Wave (left)')
    wh.stick,wh.fkey=0,0
    frame()
    assert(not kit_shown.wheel and em.cmds[#em.cmds][1]=='wave' and logged('OK: em wave')
        and em_logged('wheel: emote wave (release)'))
    clock=clock+0.2; frame()
    assert(kit_input==false,'The game\'s input back 150 ms after')
    -- Esc cancels; a left click plays the slot pointed at.
    wh.fkey=2
    key('F2'); key('ESCAPE')
    assert(not kit_shown.wheel and em_logged('wheel: closed (cancelled)'))
    clock=clock+0.2; frame()
    local cmds=#em.cmds
    key('F2'); wh.stick=1; frame(); key('LEFT_MOUSE_BUTTON')
    assert(not kit_shown.wheel and #em.cmds==cmds+1 and em.cmds[#em.cmds][1]=='salute','A left click plays')
    wh.stick=0; clock=clock+0.2; frame()
    -- The pad: D-pad Left held opens it; LB and RB its pages; B cancels; the stick and A play; menu is dropped.
    wh.held=1
    pad(13)
    assert(kit_shown.wheel and logged('pad: wheel') and em_logged('wheel: open on Greeting (pad)'))
    pad(9); assert(kit_views.wheel.page.s=='Cut','RB')
    pad(7,1); assert(kit_shown.wheel and not kit_shown.menu,'View held and up: dropped')
    pad(6); assert(not kit_shown.wheel,'B')
    clock=clock+0.2; frame()
    pad(13); wh.stick=1; frame(); pad(5)
    assert(not kit_shown.wheel and em.cmds[#em.cmds][1]=='kaligrab','A plays, on the page last used')
    wh.stick=0; clock=clock+0.2; frame()
    pad(13); wh.held=0; frame()
    assert(not kit_shown.wheel and em_logged('wheel: closed (released with nothing pointed at)'))
    clock=clock+0.2; frame()
    -- EVE busy: not opened, said.
    em.busy='EVE is in combat'
    key('F2')
    assert(not kit_shown.wheel and em_logged('wheel: not opened: EVE is in combat')
        and fed()=='No emote now: EVE is busy.')
    em.busy=nil
    -- D-pad Left held in one of the game's own screens: no wheel, no notice in the feed, one log line.
    do
        local before=fed()
        kit_paused=true
        pad(13)
        assert(not kit_shown.wheel and fed()==before
            and logged('pad: wheel ignored: the game is paused or shows one of its screens'),'The game\'s own menu')
        kit_paused=false
    end
    -- emote_pad=off and emote_key=none.
    settings_text='emote_pad=off\nemote_key=none\n'
    load_main(true)
    kit_ready=true; quarter()
    pad(13); key('F2')
    assert(not kit_shown.wheel and logged('pad: wheel ignored: emote_pad is off') and not logged('key F2: emote'))
    -- An older DLL without the reads: one log line, the wheel refused with its notice.
    settings_text=''
    wh.missing=true
    load_main(true)
    kit_ready=true; quarter()
    assert(logged('Native emote wheel reads unavailable (no emote wheel): coop_stick: not exported'))
    key('F2')
    assert(not kit_shown.wheel and em_logged('wheel: not opened: the native part has no coop_stick, coop_held or '
        ..'coop_fkey') and fed()=='The emote wheel needs the native part of this version.')
    wh.missing=false
    -- A wheel that does not build (ui/kit/wheel.lua raises): off until the mod reloads, one log line. The load goes
    -- on, F2 gets the wheel's refusal and the co-op menu opens on its key.
    local real=package.loaded['ui.kit.wheel']
    package.loaded['ui.kit.wheel']={new=function() error('no wheel today') end}
    local loaded,why=pcall(load_main,true)
    package.loaded['ui.kit.wheel']=real
    assert(loaded,'The load goes on without the wheel: '..tostring(why))
    kit_ready=true; quarter()
    assert(table.concat(printed,'|'):find('[StellarCoop] wheel: off until the mod reloads: ',1,true)
        and table.concat(printed,'|'):find('no wheel today',1,true) and logged('Loaded version v9-test. '..USAGE))
    key('F2')
    assert(not kit_shown.wheel and em_logged('wheel: not opened: the wheel did not build')
        and fed()=='The emote wheel is off (the UI stopped): use coop emote.')
    key('F5'); assert(kit_shown.menu,'The co-op menu opens without the wheel')
    -- coop off: F2 refused as a command is.
    load_main(true)
    kit_ready=true; quarter()
    coop('off')
    key('F2')
    assert(last()=='[StellarCoop] STOP: '..'coop off is active until the game restarts\n' and not kit_shown.wheel)
end)()

-- The pause menu's Online page: while it shows (ui/kit/pause_tab.lua's page_shown), the pad's words, the navigation
-- keys, Enter and Esc go to the tab's nav and to no screen of ours (E and F do nothing); pause_tab still goes to its
-- event. While it does not show, nothing changes. main/input.lua builds the page behind its own guard: the tab gets it
-- with the native entry and tab read, its ctx gives online_model.lua's fields, its pointer the kit's; a page that does
-- not build logs one line, the tab gets none and the keys work on.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    assert(type(pt.o.page)=='table' and pt.o.page.shown()==false and pt.o.enter and pt.o.tab,'The page, built')
    key('F5'); assert(kit_shown.menu)
    pt.page=true
    pad(1,5,6,3,4,2)
    assert(table.concat(pt.navs,' ')=='up select back left right down' and kit_shown.menu and focus()=='Host a session',
        table.concat(pt.navs,' '))
    pad(12); assert(#pt.events==1 and #pt.navs==6,'RB on Settings: the tab\'s event, never nav')
    pt.navs={}
    key('ESCAPE'); key('RETURN'); key('DOWN_ARROW'); key('S'); key('SPACE'); key('E'); key('F')
    assert(table.concat(pt.navs,' ')=='back select down down select' and kit_shown.menu
        and focus()=='Host a session',table.concat(pt.navs,' '))
    pt.page,pt.navs=false,{}
    key('DOWN_ARROW'); assert(focus()=='Find a session' and #pt.navs==0,'Not shown: the menu has its keys')
    key('ESCAPE'); assert(not kit_shown.menu and #pt.navs==0)
    -- Its ctx: the link's state, the settings' values, read at each call. No module pages: the Test tools stay in the
    -- co-op menu (F5).
    local captured
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) captured=o; return real.new(o) end}
    link_mode,link_code,link_stranger='host','0CS-CBMH',{id='9',name='S'}
    settings_text='who_can_join=friends\n'
    load_main(true)
    local ctx=captured.ctx()
    assert(ctx.mode=='host' and ctx.code=='0CS-CBMH' and ctx.stranger.name=='S' and ctx.values.who_can_join=='friends'
        and ctx.pages==nil and type(ctx.members)=='table' and ctx.words==captured.words(),'The page\'s ctx')
    assert(captured.theme==require('ui.kit.kit').THEME and captured.guide_words().row=='Guide')
    -- Find a session: the Sessions screen itself (online/session/wiring.lua's), read at each call.
    local n=#ss.calls
    assert(captured.sessions().enter()==true and ss.calls[n+1]=='enter' and captured.sessions().texts().tab=='Public',
        'The page\'s Sessions screen')
    -- Join with a code: the code box itself (online/session/wiring.lua's), its characters and its join.
    assert(captured.code().chars()==require('online.session.join').CHARS,'The code box\'s characters')
    link_mode='none'
    assert(captured.code().join('0cs-cbmh')==true and asked[#asked]=='join 0CS-CBMH',tostring(asked[#asked]))
    link_mode='host'
    wh.mouse={700,450}
    local x,y=captured.pointer()
    assert(x==700 and y==450,'The page\'s mouse: the kit\'s pointer')
    -- A page that does not build: one line, no page for the tab, the keys work on.
    package.loaded['ui.kit.online_page']={new=function() error('no page today') end}
    link_mode,link_code,link_stranger,settings_text='none',nil,nil,''
    load_main(true)
    package.loaded['ui.kit.online_page']=real
    assert(table.concat(printed,'|'):find('[StellarCoop][PT] online page: off until the mod reloads: ',1,true)
        and table.concat(printed,'|'):find('no page today',1,true) and pt.o.page==nil and pt.o.enter)
    kit_ready=true; quarter()
    key('F5'); assert(kit_shown.menu,'The co-op menu opens without the page')
    key('ESCAPE'); in_world,kit_ready=false,false
end)()

-- The Online page's rows run through the co-op menu's own act and bind (ui/kit/menu.lua), which read the words and
-- the file again at each call: a value written as the menu writes it; a confirm in the player's words while the co-op
-- menu never opened; a key refused with the clash note as the file holds it now, the file unchanged; a free key taken
-- (the first menu_key written turns host_key off); pause_tab=off in effect at once; Host a session and Invite run.
;(function()
    local page_o
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) page_o=o; return real.new(o) end}
    settings_text,status_text,link_mode,in_world,photo_mode='menu_key=F5\n',plain,'none',true,false
    load_main(true)
    package.loaded['ui.kit.online_page']=real
    local ok,note=page_o.act('set','who_can_join','friends',page_o.ctx())
    assert(ok==true and note==nil and settings_text:find('\nwho_can_join=friends\n',1,true),settings_text)
    assert(logged('menu: who_can_join=friends saved in coop-settings.txt'),'Logged as the menu logs it')
    kit_language='fr-FR'
    local fr=require('ui.text').pick('fr-FR','game').confirm_leave
    assert(fr~=require('ui.text').en.confirm_leave and select(2,page_o.act('confirm_leave'))==fr,
        'The player\'s words, the menu closed')
    fr=require('ui.text').pick('fr-FR','game').confirm_host
    assert(fr~=require('ui.text').en.confirm_host and select(2,page_o.act('confirm_host'))==fr,
        'Host a session asks first in the player\'s words')
    -- The next act starts with no note: the confirm question never rides on a later press.
    ok,note=page_o.act('set','who_can_join','public',page_o.ctx())
    assert(ok==true and note==nil,'No note left from the confirm: '..tostring(note))
    kit_language=nil
    settings_text='status_key=Shift+F9\n'
    local taken,written
    taken,written,note=page_o.bind('menu_key','Shift+F9')
    assert(taken==false and written==nil and note=='Show the status already uses this key.'
        and settings_text=='status_key=Shift+F9\n',tostring(note))
    taken,written,note=page_o.bind('menu_key','Shift+F7')
    assert(taken==true and written==true and note==nil and settings_text:find('menu_key=Shift+F7\n',1,true)
        and settings_text:find('host_key=none\n',1,true),settings_text)
    assert(pt.o.enabled(),'The Online tab is on')
    assert(page_o.act('set','pause_tab','off',page_o.ctx())==true and settings_text:find('pause_tab=off\n',1,true)
        and not pt.o.enabled(),'pause_tab=off in effect at once')
    -- Host a session from the page: the Create a session screen's request (its Start through
    -- online/session/wiring.lua), with Who can join's value in effect, no screen opened. Invite runs in place.
    -- The kit is up here, so a host asked without Who can join's word would open the Create a session screen.
    kit_ready=true; quarter()
    ok,note=page_o.act('host',nil,nil,page_o.ctx())
    assert(ok==true and note==nil and asked[#asked]=='host public 4' and not cr.open,tostring(asked[#asked]))
    local n=#asked
    cr.o.act({host='public'})
    assert(#asked==n+1 and asked[#asked]=='host public 4','Create a session\'s Start asks the same line')
    assert(page_o.act('invite')==true and asked[#asked]=='invite','Invite in place')
    in_world,kit_ready=false,false
end)()

-- A row of the Online page that needs the game world, once the pause tab closed the pause menu (its away): the co-op
-- menu's own run. Find a session opens the Sessions screen, Host a session runs coop host as the menu's row does (the
-- Create a session screen), Write a bug report asks report and puts the co-op menu's words for it on the notice line.
;(function()
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    pt.o.away('find'); assert(ss.calls[#ss.calls]=='open' and ss.open,'The Sessions screen')
    ss.o.kit.input(false); ss.open=false
    pt.o.away('host'); assert(cr.calls[#cr.calls]=='open' and cr.open,'coop host: the Create a session screen')
    cr.o.kit.input(false); cr.open=false
    pt.o.away('report')
    assert(asked[#asked]=='report' and fed()=='The bug report goes to coop-report.txt in the mod folder.',fed())
    -- A block row's function (its press's third value): called, nothing asked of the co-op menu; one that raises
    -- gives one log line.
    local n,ran=#asked,0
    pt.o.away(function() ran=ran+1 end)
    assert(ran==1 and #asked==n,'The function runs')
    pt.o.away(function() error('no stage') end)
    local line=table.concat(printed,'|'):match('%[StellarCoop%]%[PT%] online page: a block row failed after the close: '
        ..'[^|]*')
    assert(line and line:find('no stage',1,true),table.concat(printed,'|'))
    in_world,kit_ready=false,false
end)()

-- The Online page's SBO category: the blocks of name_block, staff_block, then character_block, each called with the
-- player's words; one that answers nil, or an off module's stub, gives no block.
;(function()
    local Loader=require('main.loader')
    local M,page_o
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) page_o=o; return real.new(o) end}
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run,package.loaded['ui.kit.online_page']=run,real
    local w={}
    M.name_block=function(words) assert(words==w); return {id='sboname'} end
    M.staff_block=function() return nil end
    M.character_block=function(words) assert(words==w); return {id='character'} end
    local list=page_o.blocks(w)
    assert(#list==2 and list[1].id=='sboname' and list[2].id=='character',tostring(list[2] and list[2].id))
    M.character_block=Loader.STUB
    assert(#page_o.blocks(w)==1,'The stub: no block')
    in_world=false
end)()

-- The pause tab's open with a module page (its 'open_menu' answer; the Online page has no Test tools row since stage 3,
-- F5 keeps them): the co-op menu opens on that page; with none, on its main page as before.
;(function()
    local menu_o
    local real=package.loaded['ui.kit.menu']
    package.loaded['ui.kit.menu']={new=function(o) menu_o=o; return real.new(o) end}
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    package.loaded['ui.kit.menu']=real
    kit_ready=true; quarter()
    pt.o.open(menu_o.pages()[1]); assert(kit_shown.menu and menu_view.title.s=="EVE's cut moves",menu_view.title.s)
    key('ESCAPE'); key('ESCAPE'); pt.o.open(); assert(menu_view.title.s=='CO-OP' and focus()=='Host a session')
    key('ESCAPE'); in_world,kit_ready=false,false
end)()

-- In the Xion lift's cabin (world/xionlift/lift.lua's near): menu_key presses the lift; a refused press opens the
-- co-op menu as elsewhere; the pause tab's way to the co-op menu never presses it.
;(function()
    local presses,answer=0,{false,'coop lift: the lift has no bottom end yet'}
    local real=package.loaded['world.xionlift.lift']
    local function none() end
    package.loaded['world.xionlift.lift']={new=function() return {near=function() return true end,
        press=function() presses=presses+1; return table.unpack(answer) end,hint=none,tick=none,frame=none,stop=none}
    end}
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    package.loaded['world.xionlift.lift']=real
    kit_ready=true; quarter()
    pt.o.open(); assert(presses==0 and kit_shown.menu,'The pause tab opens the co-op menu in the cabin')
    key('ESCAPE')
    key('F5'); assert(presses==1 and kit_shown.menu,'A refused press: the co-op menu opens')
    key('ESCAPE')
    answer={true,'coop lift: the ride down to SBO Xion starts'}
    key('F5'); assert(presses==2 and not kit_shown.menu,'menu_key rides')
    in_world,kit_ready=false,false
end)()

-- An F-key while a key row of the pause menu's Online page waits for a key: the pause tab's capture takes it and no
-- action of ours runs; with no wait the key runs as before.
;(function()
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    pt.page,pt.capturing=true,true
    key('F7')
    assert(table.concat(pt.captures,' ')=='F7' and not logged('key F7: follow'),'Taken by the key row')
    pt.capturing=false
    key('F7')
    assert(table.concat(pt.captures,' ')=='F7 F7' and logged('key F7: follow'),'No wait: F7 runs as before')
    pt.page,in_world,kit_ready=false,false,false
end)()

-- The closet menu (closet/ui/menu.lua) is one of the screens main/base.lua's open_screen hands the keys to: Enter, Space,
-- the arrows, WASD and E, Q (A on AZERTY) and F reach its nav; Esc goes back; coop ui reset closes it. Off, its loader stub
-- answers nothing: no screen, no key.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    local function spy()
        local c={words={},closes=0,up=true}
        c.is_open=function() return c.up end
        c.nav=function(word) c.words[#c.words+1]=word end
        c.close=function(how,why) c.closes,c.how,c.why=c.closes+1,how,why; c.up=false end
        return c
    end
    local c=spy()
    M.closet_menu=c
    -- open_screen_routes_the_closet_menu
    assert(M.open_screen()==c,'open_screen gives the closet menu while it is open')
    c.up=false
    assert(M.open_screen()==nil,'closed: no screen')
    c.up=true
    -- e_q_f_reach_the_closet_menu
    for _,k in ipairs({'E','Q','F','SPACE','UP_ARROW','W','RIGHT_ARROW'}) do key(k) end
    assert(table.concat(c.words,' ')=='tab_right tab_left refresh select up up right',table.concat(c.words,' '))
    c.words={}; key('ESCAPE')
    assert(c.words[1]=='back','Esc is back')
    -- the_camera_keys_reach_the_closet_menu (closet/ui/camera.lua through the menu's nav), only while it is open
    c.words={}
    for _,k in ipairs({'J','L','I','K','U','O','C','BACKSPACE'}) do key(k) end
    assert(table.concat(c.words,' ')=='cam_left cam_right cam_up cam_down cam_in cam_out cam_mode cam_reset',
        table.concat(c.words,' '))
    -- the_light_keys_reach_the_closet_menu: V the next preset, Shift+U and Shift+O the intensity; a plain U or O that
    -- UE4SS may also call for the same press (within 0.2 s) is dropped, a later one zooms.
    c.words={}
    key('V'); key('U','SHIFT'); key('O','SHIFT')
    assert(table.concat(c.words,' ')=='light_next light_down light_up',table.concat(c.words,' '))
    c.words={}
    key('U','SHIFT'); key('U')
    assert(table.concat(c.words,' ')=='light_down','the plain U of a Shift+U: dropped')
    clock=clock+0.3; key('U')
    assert(table.concat(c.words,' ')=='light_down cam_in','a later U zooms')
    c.words={}
    key('P')
    assert(c.words[1]=='picture','P: the preview picture') c.words={}
    c.up=false
    for _,k in ipairs({'J','L','I','K','U','O','C','BACKSPACE','V','P'}) do key(k) end
    key('U','SHIFT'); key('O','SHIFT')
    assert(#c.words==0,'closed: the camera keys do nothing')
    c.up=true
    -- ui_reset_closes_the_closet_menu
    c.up=true; M.ui_reset()
    assert(c.closes==1 and not c.up,'coop ui reset closes the closet menu')
    -- an_off_closet_gets_no_keys (the loader stub)
    M.closet_menu=Loader.STUB
    assert(M.open_screen()==nil,'the stub is no screen')
    for _,k in ipairs({'E','Q','F','SPACE','ESCAPE','J','C','BACKSPACE'}) do key(k) end
    M.ui_reset()
    assert(not logged('error'),'the stub takes no key and raises nothing')
    -- coop_ui_off_closes_the_closet_menu: as coop ui reset does (its preview turned down), before the kit stops.
    M.closet_menu=c
    c.up=true
    coop('ui','off')
    assert(c.closes==2 and not c.up and c.how=='revert' and c.why=='coop ui off','coop ui off closes the closet menu')
end)()

-- The character creator (characters/ui/creator_view.lua) is one of the screens open_screen hands the keys to, as the
-- closet menu: E, Q and F reach its nav as tab_right, tab_left and refresh, Enter and Space select, Esc goes back. On
-- its Identity tab with the sign-in its text box takes the letters: only the arrows, Enter and Esc reach it. coop ui
-- reset and coop ui off close it. Off, its loader stub answers nothing.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    local c={words={},closes=0,up=true}
    c.is_open=function() return c.up end
    c.typing=function() return c.typing_now end
    c.nav=function(word) c.words[#c.words+1]=word end
    c.close=function() c.closes=c.closes+1; c.up=false end
    M.character_creator=c
    assert(M.open_screen()==c,'open_screen gives the character creator while it is open')
    for _,k in ipairs({'E','Q','F','SPACE','UP_ARROW','D','RETURN'}) do key(k) end
    key('ESCAPE')
    assert(table.concat(c.words,' ')=='tab_right tab_left refresh select up right select back',table.concat(c.words,' '))
    c.words,c.typing_now={},true
    for _,k in ipairs({'E','Q','F','SPACE','W','A','LEFT_ARROW','DOWN_ARROW','RETURN','ESCAPE'}) do key(k) end
    assert(table.concat(c.words,' ')=='left down select back',table.concat(c.words,' '))
    c.typing_now=false
    for _,k in ipairs({'J','P','V'}) do key(k) end
    assert(table.concat(c.words,' ')=='left down select back','no closet camera key')
    M.ui_reset()
    assert(c.closes==1 and not c.up and M.open_screen()==nil,'coop ui reset closes it')
    c.up=true
    coop('ui','off')
    assert(c.closes==2 and not c.up,'coop ui off closes it')
    M.character_creator=Loader.STUB
    assert(M.open_screen()==nil,'the stub is no screen')
    M.ui_reset()
    assert(not logged('error'),'the stub raises nothing')
end)()

-- The pad's closet event (D-pad Left tapped, the native part's 14) opens the closet menu as closet_key does, under the
-- bike's refusals (our HUD hidden, one of our screens open, the game paused or on one of its screens) and not while
-- spectate watches: all logged only. A refused open (combat) is logged, not reported: D-pad Left is tapped in play.
-- Open, the tap does nothing (its left moved in the menu; B closes it). The loader stub of an off closet module takes
-- it and raises nothing.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    local up,toggles,answer=false,0,{true,'closet menu: open'}
    M.closet_menu={is_open=function() return up end,nav=function() end,close=function() up=false end,
        tick=function() end,stop=function() end,
        toggle=function() toggles=toggles+1; if answer[1] then up=not up end; return table.unpack(answer) end}
    -- the_closet_pad_event_toggles_the_menu
    assert(M.PAD[14]=='closet')
    pad(14)
    assert(toggles==1 and up and logged('pad: closet'),'closed: it opens')
    pad(14)
    assert(toggles==1 and up,'open: the tap does nothing, the menu stays open')
    up=false
    kit_paused=true
    pad(14)
    assert(toggles==1 and logged('pad: closet ignored: the game is paused or shows one of its screens'))
    kit_paused=false
    M.spectate={watching=function() return true end,switch=function() end}
    pad(14)
    assert(toggles==1 and logged('pad: closet ignored: spectate is watching'),'spectating: left switches the member')
    M.spectate=nil
    toggles=2
    key('F5'); assert(kit_shown.menu)
    pad(14)
    assert(toggles==2 and logged('pad: closet ignored: one of our screens is open'),'the co-op menu open')
    key('F5'); assert(not kit_shown.menu)
    M.hud_shown=false
    pad(14)
    assert(toggles==2 and logged('pad: closet ignored: our HUD is not shown'))
    M.hud_shown=true
    answer={false,'Stellar Closet does not open in combat.'}
    pad(14)
    assert(toggles==3 and not up and not logged('STOP: Stellar Closet does not open in combat.')
        and logged('pad: closet refused: Stellar Closet does not open in combat.'),'a refusal: logged only')
    -- On the open closet menu View held (the pad's menu event, 7) is its Preview picture: the menu stays open.
    local words={}
    up=true; M.closet_menu.nav=function(w) words[#words+1]=w end
    pad(7)
    assert(up and words[1]=='picture','View held on the closet menu: its picture, no close')
    M.closet_menu.nav=function() end
    -- The host's question over the open menu: the chord does nothing.
    up,answer=true,{true,'closet menu: closed'}
    link_mode,link_pending='host',{id='76561198000000030',name='Nine'}
    quarter(); assert(kit_shown.ask)
    pad(14)
    assert(toggles==3 and up and kit_shown.ask,'under the host\'s question: nothing')
    coop('ui','reset'); link_mode,link_pending='none',nil
    M.closet_menu=Loader.STUB
    pad(14)
    assert(not logged('pad: error'),'the stub takes it and raises nothing')
end)()

-- The pad's closet tap is the native part's only while Lua asks closet on (main/pass.lua): at the load's first 250 ms
-- pass with the closet module on, closet off once it is off (it failed at load or at a build step), each change asked
-- once, nothing after coop off. Without the ask the native part makes no closet event for a tap of D-pad Left
-- (ui/pad.h).
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    assert(#closet_asks==0,'nothing asked before the first pass')
    quarter()
    assert(closet_asks[1]=='closet on' and #closet_asks==1,'the load asks closet on')
    quarter()
    assert(#closet_asks==1,'asked once')
    M.off_modules.closet='boom'
    quarter(); quarter()
    assert(closet_asks[2]=='closet off' and #closet_asks==2,'an off closet module: closet off, once')
    M.off_modules.closet=nil
    quarter()
    assert(closet_asks[3]=='closet on' and #closet_asks==3,'on again')
    coop('off')
    M.off_modules.closet='boom'
    quarter()
    assert(#closet_asks==3,'nothing asked after coop off')
end)()

-- The controllers the mod reads, said the same way in INSTALL.md and docs/players/interface.md (any controller the game
-- reads, XInput only as the fallback); no comment still says only an XInput pad can answer the saves' question or the
-- guide.
local function text(path) local f=assert(io.open(path)); local t=f:read('a'); f:close(); return t end
for _,doc in ipairs({'INSTALL.md','docs/players/interface.md'}) do
    assert(text(doc):find('any controller the game reads',1,true),doc..' still says only XInput controllers work')
end
for _,lua in ipairs({'online/saves/saves.lua','ui/kit/guide.lua'}) do
    assert(not text('mod/StellarCoop/Scripts/'..lua):find('not XInput',1,true),lua..': a stale XInput note')
end
io.stdout:write('input_test ok\n')
