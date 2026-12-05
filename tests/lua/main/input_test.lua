-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- An XInput pad (the native part's coop_pad) and the mouse in the co-op UI, through main.lua on fixture.lua's fake kit;
-- the focus watchdog; coop ui reset and coop ui off; the Lua frame time, logged once a minute with the UI up; and the
-- gap lines.
dofile('tests/lua/main/fixture.lua')
local CAT=require('ui.text').en.online_page.cat
-- An XInput pad (the native part reads it; pad_test tests its events): each frame up to 8 events, routed as the keys
-- route theirs. With nothing open in a world, View held does nothing (quietly nothing while the game is paused) and the
-- D-pad Left tap (14) opens nothing and says nothing; F5 opens the SBO menu; the menu takes the
-- six navigation words, LB and RB change its tab, B closes it, View held on its Online tab closes it and asks for
-- nothing else; the co-op saves' question takes up, down, select and back; Y is taken and does nothing, as nothing here
-- has a Refresh; the Online tab's event (12) goes to the pause tab only. The host's question takes the D-pad, A and B
-- from 1 s after it shows (a left or right click too), never View held. Nothing while the menu waits for a key (B still
-- stops the wait, A puts back its default), at the title with nothing open, or after coop off; the code box takes only
-- B, which closes it; the chat box takes the pad words for its pad layer, never View held. An older DLL: one log line,
-- no pad. The Online tab's close goes to the native part's coop_pause_close; an older DLL without it: no close can
-- work.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',false,false
    load_main(true)
    assert(not logged('Native pad unavailable'),'The export found')
    pad(7); assert(#pd.q==0 and not kit_shown.sbo_menu and not logged('pad: menu') and not kit_shown.chat,
        'No world: nothing')
    in_world,kit_ready,kit_paused=true,true,true; quarter()
    pad(7); assert(logged('pad: menu') and not kit_shown.sbo_menu and not kit_shown.chat,'Paused: nothing, quietly')
    kit_paused=false
    key('F5'); assert(kit_shown.sbo_menu and kit_input and focus()=='Host a session' and kit_sounds[#kit_sounds]=='open')
    pad(2); assert(focus()=='Find a session' and kit_sounds[#kit_sounds]=='move')
    pad(1); assert(focus()=='Host a session')
    pad(7); assert(not kit_shown.sbo_menu and not kit_shown.chat
        and not table.concat(chat_calls,'|'):find('Chat needs',1,true),'View held on the Online tab: the menu closes')
    local fed_n=#chat_calls
    pad(14); assert(#chat_calls==fed_n and not kit_shown.sbo_menu and not kit_shown.chat,
        'D-pad Left tapped: nothing opens, nothing said')
    key('F5'); pad(6)
    assert(not kit_shown.sbo_menu and kit_sounds[#kit_sounds]=='close' and kit_sounds[#kit_sounds-1]=='back',
        'B on the Online tab closes it')
    -- LB and RB (8 and 9: tab_left and tab_right) change the tab; Y (11, refresh) is taken and changes nothing there.
    -- The down after it in the same frame still moves.
    key('F5'); assert(kit_shown.sbo_menu and focus()=='Host a session')
    pad(9); assert(tabs()=='Online|Shop*|Settings|Help',tabs())
    pad(8); assert(tabs()=='Online*|Shop|Settings|Help',tabs())
    pad(11,2)
    assert(#pd.q==0 and focus()=='Find a session' and not logged('pad: error'),'Y taken, nothing done')
    pad(6); assert(not kit_shown.sbo_menu)
    -- 12 (pause_tab, the Online tab's RB from the native part) goes to the pause tab only, never to a screen's nav.
    key('F5'); assert(kit_shown.sbo_menu and focus()=='Host a session')
    pad(12)
    assert(kit_shown.sbo_menu and focus()=='Host a session' and #pt.events==1
        and not table.concat(printed,'|'):find('pad: error',1,true),
        'The Online tab event changes nothing in the open co-op menu')
    -- 13 (wheel, D-pad Left held 0.3 s) never reaches a screen's nav either.
    local moved=#kit_sounds
    pad(13)
    assert(kit_shown.sbo_menu and focus()=='Host a session' and #kit_sounds==moved and not logged('pad: error'),
        'The wheel event changes nothing in the open co-op menu')
    pad(6)
    -- The tab's close: the native part's coop_pause_close, its answer read from how many of three arguments come back.
    pc.answer=1; assert(pt.o.close()==true and pc.calls==1,'1: SB closed it')
    pc.answer=2
    local ok,why,lasting=pt.o.close()
    assert(not ok and why=='the game has no pause menu open' and not lasting,'2: none open, for now')
    pc.answer=3; ok,why,lasting=pt.o.close()
    assert(not ok and why:find('refused the close',1,true) and lasting,'3: off for good')
    pc.answer=1
    -- At most 8 a frame: the rest the next frame, where a 0 ends the taking.
    key('F5'); assert(kit_shown.sbo_menu)
    local calls=pd.calls
    for _=1,10 do pd.q[#pd.q+1]=2 end
    loops[1].f(); assert(pd.calls==calls+8 and #pd.q==2,pd.calls-calls)
    loops[1].f(); assert(pd.calls==calls+11 and #pd.q==0,pd.calls-calls)
    -- A selects; left and right change a value row; a key row waiting for a key takes no pad event but B and A.
    tab('Settings'); to(CAT.controls); pad(5)
    assert(focus()=='Online menu')
    pad(5); assert(select(2,focus())=='Press a key')
    pad(2,1,3,4,7); assert(kit_shown.sbo_menu and focus()=='Online menu' and select(2,focus())=='Press a key',
        'Waiting: the pad does nothing')
    pad(6); assert(select(2,focus())=='F5' and kit_shown.sbo_menu,'B: not waiting')
    pad(5,5); assert(select(2,focus())=='F5' and kit_shown.sbo_menu and settings_text:find('menu_key=F5',1,true),
        'A: the default')
    pad(6); assert(sections():find(CAT.controls..'||focus',1,true) and kit_shown.sbo_menu,'B: back to the section list')
    to(CAT.photo); pad(5); to('Photo sync'); assert(select(2,focus())=='Both')
    pad(4); assert(select(2,focus())=='Notice only' and settings_text:find('photo_sync=notice',1,true))
    pad(3); assert(select(2,focus())=='Both')
    pad(6); pad(6); assert(not kit_shown.sbo_menu,'B on the section list closes it')
    -- The code box (Join with a code): typing, the pad takes only B, which closes it as Esc does.
    key('F5'); tab('Online'); to('Join with a code'); key('RETURN'); assert(kit_shown.code and not kit_shown.sbo_menu)
    pad(5,2,7); assert(kit_shown.code and not kit_shown.sbo_menu,'The code box: A, down and View held do nothing')
    pad(6); assert(not kit_shown.code and not kit_shown.sbo_menu,'B closes it')
    -- The chat's box, in a session: the first pad word shows its quick strip, View held does nothing, B closes it.
    link_mode,chat_active='host',true
    key('RETURN'); clock=clock+0.25; loops[1].f(); assert(kit_shown.chat) -- Quarters: the frame time test below.
    pad(5,7); assert(kit_shown.chat and kit_shown.chat_quick and not kit_shown.sbo_menu,
        'The chat box: A shows the strip, View held does nothing')
    pad(6); assert(not kit_shown.chat and not kit_shown.sbo_menu,'B closes it')
    -- The keyboard on the box opened by Enter (main/keys.lua): Tab shows the quick strip, the arrows walk it (W, A, S,
    -- D and Space type: they walk nothing), Enter sends its chip and keeps the draft, Esc hides it (back to typing),
    -- Enter then sends the typed line; Tab twice shows and hides it, Esc closes the box.
    local function sent() return chat_calls[#chat_calls]:match('^send (.-) [%d.]+$') end
    key('RETURN'); clock=clock+0.25; loops[1].f(); assert(kit_shown.chat and not kit_shown.chat_quick)
    box_text='hello'
    key('TAB'); assert(kit_shown.chat_quick and kit_holder=='chat' and box_text=='hello','Tab: the strip')
    for _,k in ipairs({'W','A','S','D','SPACE'}) do key(k) end
    key('RIGHT_ARROW'); key('RETURN')
    assert(sent()=='\u{E000}2 Wait here' and box_text=='hello' and kit_shown.chat,
        'Right arrow, Enter: the second chip; W, A, S, D and Space walk nothing: '..tostring(sent()))
    key('ESCAPE'); assert(kit_shown.chat and not kit_shown.chat_quick,'Esc: back to typing')
    key('RETURN'); assert(sent()=='hello' and box_text=='' and kit_shown.chat,'Enter: the typed line')
    key('TAB'); assert(kit_shown.chat_quick); key('TAB'); assert(kit_shown.chat and not kit_shown.chat_quick,'Tab again')
    key('ESCAPE'); assert(not kit_shown.chat,'Esc on the box: closed')
    key('TAB'); assert(not kit_shown.chat and not kit_shown.chat_quick,'The box closed: Tab does nothing')
    -- The mouse on the box opened by Enter: a left click shows the strip, a click on a chip sends that chip.
    key('RETURN'); clock=clock+0.25; loops[1].f(); assert(kit_shown.chat and not kit_shown.chat_quick)
    key('LEFT_MOUSE_BUTTON'); assert(kit_shown.chat_quick,'A click: the strip')
    kit_views.chat_quick.chips[3].hover=true; key('LEFT_MOUSE_BUTTON'); kit_views.chat_quick.chips[3].hover=nil
    assert(sent()=='\u{E000}3 Ready' and kit_shown.chat,'A click on a chip sends it')
    pad(6); assert(not kit_shown.chat)
    -- The host's question: for 1 s after it shows every pad event does nothing (its buttons are the game's in a fight);
    -- then the D-pad moves, A answers with the focused button and B declines. View held never does anything there.
    link_pending={id='76561198000000008',name='Two'}
    quarter(); assert(kit_shown.ask)
    local n=#asked
    pad(5,6,1,2,7); assert(kit_shown.ask and #asked==n and not kit_shown.sbo_menu,'The host\'s question: 1 s with nothing')
    clock=clock+1
    pad(7); assert(kit_shown.ask and #asked==n and not kit_shown.sbo_menu,'View held: nothing')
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
    pad(7); assert(pd.calls==calls and not kit_shown.sbo_menu,'Off: the pad is not read')
    pd.q={}
    -- The co-op saves' question at the title: up, down, select and back; View held, left and right do nothing.
    in_world,at_title=false,true
    saves_info={saves='main',convert='idle',slot='none',steamid='76561198000000001'}
    load_main(true)
    local saves_view=kit_views.saves
    kit_ready=true; quarter(); quarter()
    assert(kit_shown.saves and saves_view.rows[1].st=='focus')
    pad(7,3,4,8,9); assert(kit_shown.saves and saves_view.rows[1].st=='focus' and not kit_shown.sbo_menu
        and not logged('pad: menu'))
    pad(2); assert(saves_view.rows[2].st=='focus')
    local before=#asked
    pad(5); assert(kit_shown.saves and #asked==before,'A within 1 s of the question showing: nothing')
    clock=clock+1
    pad(1); pad(5); clock=clock+0.25; loops[1].f()
    assert(asked[#asked]=='saves coop' and kit_holder=='saves','A chose')
    pad(6); assert(asked[#asked]=='saves main' and not kit_shown.saves,'B: withdrawn, closed')
    pad(7); assert(not kit_shown.sbo_menu and not logged('pad: menu') and not kit_shown.chat,
        'The title, nothing open: View held does nothing')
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
    loops[1].f(); key('F5'); assert(kit_shown.sbo_menu and pd.calls==0,'The keys still work')
    pd.missing,in_world,kit_ready=false,false,false
end)()

-- The mouse in the SBO menu (ui/kit/hub.lua and its tabs for real; the fake kit's rows say whether the mouse is over
-- them). Each 100 ms the row the mouse moved onto takes the focus; the row under it as the menu opens, or a mouse resting
-- while the keys move, never takes it; a header or an empty slot, nothing. A left click selects the row under the
-- mouse as Enter does (Leave still asks twice), on a header or no row nothing; a right click goes back, closing it on
-- the Online tab. Closed, both buttons are the game's: nothing queued (the left one is the saves' question's, or the
-- pause menu's Online tab's while a pause menu holds it).
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    -- Clock steps in binary fractions: the frame time test below needs sums it can take back exactly.
    local rows=menu_view.rows -- The Online tab draws SESSION, Host a session, Find a session, Join with a code.
    local function hover(i) -- The mouse over slot i of rows (nil: none), then a frame.
        for j,r in ipairs(rows) do r.hover=j==i or nil end
        loops[1].f()
    end
    local queued_at=executes
    press('LEFT_MOUSE_BUTTON'); press('RIGHT_MOUSE_BUTTON'); assert(executes==queued_at,'Closed: not queued')
    -- A pause menu holding the Online tab arms it: a left click then goes to the tab on the game thread.
    pt.armed=true
    key('LEFT_MOUSE_BUTTON'); assert(#pt.clicks==1 and not kit_shown.sbo_menu,'The Online tab takes the click')
    pt.armed=false
    rows[3].hover=true
    loops[1].f() -- A frame before: the menu's tabs look at the mouse every 100 ms from the frame before.
    key('F5'); clock=clock+0.125; hover(3); assert(focus()=='Host a session','Under the mouse as it opens: not taken')
    clock=clock+0.125; hover(4)
    assert(focus()=='Join with a code' and kit_sounds[#kit_sounds]=='move','Moved onto')
    key('DOWN_ARROW'); assert(focus()=='Closet','Down skips the closet header onto its row')
    key('DOWN_ARROW'); assert(focus()=='Host a session','Down from the last row wraps to the first')
    for _=1,3 do clock=clock+0.125; hover(4) end
    assert(focus()=='Host a session','A resting mouse leaves the keys alone')
    clock=clock+0.125; hover(3); assert(focus()=='Find a session')
    clock=clock+0.0625; hover(2); assert(focus()=='Find a session','Every 100 ms only')
    clock=clock+0.0625; hover(2); assert(focus()=='Host a session')
    for _,i in ipairs({1,9,false}) do clock=clock+0.125; hover(i or nil) end
    assert(focus()=='Host a session','A header, an empty slot, no row: nothing')
    hover(1); key('LEFT_MOUSE_BUTTON'); hover(nil); key('LEFT_MOUSE_BUTTON')
    assert(kit_shown.sbo_menu and focus()=='Host a session','A click on a header or no row: nothing')
    -- The Settings tab's key rows: a click selects the row under the mouse (a key row then waits for a key).
    tab('Settings'); to(CAT.controls); key('RETURN')
    rows=menu_view.side -- Keyboard and mouse, Online menu, Show the status, Leave the session, ...
    local clicks=#kit_calls
    hover(3); key('LEFT_MOUSE_BUTTON')
    assert(focus()=='Show the status' and select(2,focus())=='Press a key' and kit_sounds[#kit_sounds]=='select',
        'A click selects the row under the mouse')
    assert(kit_said('click nil')>clicks,'The kit puts our focus back')
    -- A key row waiting for a key: the mouse moves nothing, and the row it moved onto meanwhile is not taken after; a
    -- right click stops the wait.
    clock=clock+0.125; hover(2); clock=clock+0.125; hover(4)
    assert(focus()=='Show the status' and select(2,focus())=='Press a key','Waiting: the mouse moves nothing')
    key('RIGHT_MOUSE_BUTTON'); clock=clock+0.125; hover(4)
    assert(focus()=='Show the status' and select(2,focus())~='Press a key','Right click: not waiting, nothing taken')
    -- The keys scroll the window down (only they do); the mouse then takes the row drawn in a slot, the window kept.
    local first=rows[1].l
    for _=1,20 do if rows[1].l~=first then break end key('DOWN_ARROW') end
    assert(rows[1].l~=first,'The keys scrolled the window')
    local top,focused=rows[1].l,focus()
    clock=clock+0.125; hover(11)
    assert(focus()==focused and rows[1].l==top,'The last slot (11), past the rows drawn: nothing')
    clock=clock+0.125; hover(1)
    assert(focus()==top and rows[1].l==top,'The first slot: its row, the window kept')
    -- A right click goes back to the section list.
    key('RIGHT_MOUSE_BUTTON')
    assert(kit_shown.sbo_menu and sections():find(CAT.controls..'||focus',1,true),'Right click: back to the section list')
    -- Hosting: Leave on two clicks within 3 s, as with Enter.
    link_mode='host'
    tab('Online'); rows=menu_view.rows
    hover(2)
    local n=#asked
    key('LEFT_MOUSE_BUTTON'); assert(#asked==n and menu_view.note.s=='Select again within 3 s to leave.')
    clock=clock+1; key('LEFT_MOUSE_BUTTON'); assert(asked[#asked]=='leave','The second click leaves')
    -- B closes it on the Online tab; so does a right click.
    pad(6); assert(not kit_shown.sbo_menu,'B: closed')
    key('F5'); assert(kit_shown.sbo_menu)
    key('RIGHT_MOUSE_BUTTON'); assert(not kit_shown.sbo_menu,'Close')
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
    key('F5'); assert(kit_shown.sbo_menu and focus()=='Host a session')
    pad(3,4); assert(#sp.switches==2 and kit_shown.sbo_menu,'The menu takes them')
    key('LEFT_ARROW'); assert(#sp.switches==2 and kit_shown.sbo_menu,'The menu takes the arrow')
    key('F5'); assert(not kit_shown.sbo_menu)
    key('LEFT_ARROW'); key('RIGHT_ARROW')
    assert(table.concat(sp.switches,'|')=='left|right|left|right',table.concat(sp.switches,'|'))
    key('A'); key('Q'); key('D'); key('UP_ARROW'); key('DOWN_ARROW')
    assert(#sp.switches==4,'A, Q, D and the up and down arrows: no switch')
    -- A box that takes typing keeps the arrows for its cursor: the code box (Join with a code), then the chat box.
    key('F5'); to('Join with a code'); key('RETURN'); assert(kit_shown.code and not kit_shown.sbo_menu)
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
    key('F5'); assert(kit_shown.sbo_menu and kit_input)
    local calls,feed,lines=#kit_calls,#chat_calls,#said
    quarter(); assert(kit_shown.sbo_menu and not kit_said('reset nil'),'Not fired: nothing')
    kit_lost='menu'; quarter()
    assert(not kit_shown.sbo_menu and kit_said('reset nil')>kit_said('slow true') and kit_said('slow true')>calls,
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
key('F5'); assert(kit_shown.sbo_menu and kit_input)
coop('ui','reset')
assert(not kit_shown.sbo_menu and kit_calls[#kit_calls]=='reset nil' and last()=='[StellarCoop] OK: co-op UI reset: menu '
    ..'and chat closed, the game has its input back\n',last())
key('F5'); assert(kit_shown.sbo_menu)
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
    assert(not kit_shown.sbo_menu and not logged('key F5: menu'),'Its keys only')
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
    pad(7,1); assert(kit_shown.wheel and not kit_shown.sbo_menu,'View held and up: dropped')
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
    key('F5'); assert(kit_shown.sbo_menu,'The co-op menu opens without the wheel')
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
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    assert(type(pt.o.page)=='table' and pt.o.page.shown()==false and pt.o.enter and pt.o.tab,'The page, built')
    assert(pt.o.shop_word()=='Shop')
    assert(pt.o.asked~=nil and pt.o.asked==M.pause_asked,'The tab the last RB or LB asked for: the native read')
    assert(type(pt.o.shop)=='table' and pt.o.shop.shown()==false and type(pt.o.asked)=='function',
        'The Shop page, built')
    -- A shop of the Shop page, once the pause menu closed: opened from M.shops; a refusal said on screen.
    local real_shops,opened=M.shops,{}
    M.shops=function()
        return {{id='night',open=function() opened[#opened+1]='night'; return false,'nope' end},
            {id='team',open=function() opened[#opened+1]='team'; return true end}}
    end
    pt.o.away('shop_night'); assert(opened[1]=='night' and fed()=='nope','A refused shop: said')
    local lines=#chat_calls
    pt.o.away('shop_team'); assert(opened[2]=='team' and #chat_calls==lines,'An open shop: nothing said')
    M.shops=function() return {} end -- Both shop modules off.
    pt.o.away('shop_team')
    assert(logged('pause tab: shop team is off; nothing opened') and #opened==2 and #chat_calls==lines,'A shop off')
    M.shops=real_shops
    -- The give-up notice: the shop's own words after a shop step, the SBO menu's after the others.
    pt.o.notice('shop_team'); assert(fed()==require('ui.text').en.pause_tab.shop_stuck,fed())
    pt.o.notice('the co-op menu'); assert(fed()==require('ui.text').en.pause_tab.stuck,fed())
    -- The path before the page: the SBO menu on its Shop tab for tab 10, on its Online tab otherwise.
    local real_open,menus=M.menu.open,{}
    M.menu.open=function(id) menus[#menus+1]=id; return true end
    pt.o.open('shop'); pt.o.open()
    M.menu.open=real_open
    assert(table.concat(menus,' ')=='shop online',table.concat(menus,' '))
    key('F5'); assert(kit_shown.sbo_menu)
    -- Whichever page shows (pt.page: page_shown covers the Online and the Shop page), the pad's words and the keys
    -- reach the tab's nav.
    pt.page=true
    pad(1,5,6,3,4,2)
    assert(table.concat(pt.navs,' ')=='up select back left right down' and kit_shown.sbo_menu and focus()=='Host a session',
        table.concat(pt.navs,' '))
    pad(12); assert(#pt.events==1 and #pt.navs==6,'RB on Settings: the tab\'s event, never nav')
    pt.navs={}
    key('ESCAPE'); key('RETURN'); key('DOWN_ARROW'); key('S'); key('SPACE'); key('E'); key('F')
    assert(table.concat(pt.navs,' ')=='back select down down select' and kit_shown.sbo_menu
        and focus()=='Host a session',table.concat(pt.navs,' '))
    -- Pad audit: every navigation key and every pad word reaches the page's nav (the page's rows are walked with these
    -- words in online_page_test).
    pt.navs={}
    for _,k in ipairs({'UP_ARROW','W','Z','LEFT_ARROW','A','Q','RIGHT_ARROW','D'}) do key(k) end
    assert(table.concat(pt.navs,' ')=='up up up left left left right right',table.concat(pt.navs,' '))
    pt.navs={}
    for _,word in ipairs({'up','down','left','right','select','back'}) do M.pad_event(word) end
    assert(table.concat(pt.navs,' ')=='up down left right select back',table.concat(pt.navs,' '))
    pt.page,pt.navs=false,{}
    key('DOWN_ARROW'); assert(focus()=='Find a session' and #pt.navs==0,'Not shown: the menu has its keys')
    key('ESCAPE'); assert(not kit_shown.sbo_menu and #pt.navs==0)
    -- Its ctx: the link's state, the settings' values, read at each call, and the modules' Test tools pages.
    local captured,captured_shop,captured_hub
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o)
        if o.model then captured_shop=o else captured=o end
        return real.new(o)
    end}
    local real_hub=package.loaded['ui.kit.hub_online']
    package.loaded['ui.kit.hub_online']={new=function(o) captured_hub=o; return real_hub.new(o) end}
    link_mode,link_code,link_stranger='host','0CS-CBMH',{id='9',name='S'}
    settings_text='who_can_join=friends\n'
    Loader.run=function(state,list) M=state; return run(state,list) end
    load_main(true)
    Loader.run=run
    local ctx=captured.ctx()
    assert(ctx.mode=='host' and ctx.code=='0CS-CBMH' and ctx.stranger.name=='S' and ctx.values.who_can_join=='friends'
        and ctx.pages==nil and type(ctx.members)=='table' and ctx.words==captured.words(),'The page\'s ctx')
    assert(captured.theme==require('ui.kit.kit').THEME and captured.guide_words().row=='Guide')
    -- The mouse wheel: main/boot.lua's mouse_wheel, read at each call (nil without the native part's coop_wheel).
    local real_wheel=M.mouse_wheel
    M.mouse_wheel=function() return -2 end
    assert(captured.mouse_wheel()==-2,"The page's wheel: boot's")
    M.mouse_wheel=nil
    assert(captured.mouse_wheel()==nil,'No coop_wheel: nil')
    -- The Shop page and the F5 Online tab get the same wheel.
    M.mouse_wheel=function() return 3 end
    assert(captured_shop.mouse_wheel()==3,"The Shop page's wheel: boot's")
    assert(captured_hub.mouse_wheel()==3,"The F5 Online tab's wheel: boot's")
    M.mouse_wheel=nil
    assert(captured_shop.mouse_wheel()==nil and captured_hub.mouse_wheel()==nil,'No coop_wheel: nil')
    M.mouse_wheel=real_wheel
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
    package.loaded['ui.kit.hub_online']=real_hub
    assert(table.concat(printed,'|'):find('[StellarCoop][PT] online page: off until the mod reloads: ',1,true)
        and table.concat(printed,'|'):find('no page today',1,true) and pt.o.page==nil and pt.o.enter)
    kit_ready=true; quarter()
    key('F5'); assert(kit_shown.sbo_menu,'The co-op menu opens without the page')
    key('ESCAPE'); in_world,kit_ready=false,false
end)()

-- The Online page's rows run through the co-op menu's own act and bind (ui/kit/menu.lua), which read the words and
-- the file again at each call: a value written as the menu writes it; a confirm in the player's words while the co-op
-- menu never opened; a key refused with the clash note as the file holds it now, the file unchanged; a free key taken
-- (the first menu_key written turns host_key off); pause_tab=off in effect at once; Host a session and Invite run.
;(function()
    local page_o
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) if not o.model then page_o=o end; return real.new(o) end}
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

-- The Online page's Lobby menu (its away, as the F5 Online tab's row: the lobby's menu, else the why in the log) and
-- its ctx: in the SBO lobby, our version and the words, with or without a link; no Test tools pages (F5 keeps them).
;(function()
    local page_o
    local real_page=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) if not o.model then page_o=o end; return real_page.new(o) end}
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true); kit_ready=true; quarter()
    pt.o.away('lobby_menu')
    assert(lb.calls[#lb.calls]=='open menu' and lb.screen=='menu' and sb.to_menus==1,table.concat(lb.calls,'|'))
    lb.o.kit.input(false,'lobby'); lb.screen,lb.refuse=nil,'no room'
    pt.o.away('lobby_menu')
    assert(lb.calls[#lb.calls]=='open menu' and sb.to_menus==1 and logged('STOP: no room'),'Refused: the why')
    lb.refuse=nil
    local c=page_o.ctx()
    assert(c.lobby==false and type(c.version)=='string' and c.pages==nil and type(c.words)=='table',
        "The page's ctx")
    sb.here=true; assert(page_o.ctx().lobby==true,'In the SBO lobby')
    -- No link (no native part): online_ctx gives no words; the page's ctx still has them for the pages' titles.
    in_world,kit_ready=false,false
    load_main(false)
    assert(type(page_o.ctx().words)=='table' and page_o.ctx().words.online_page,'No link: the words')
    package.loaded['ui.kit.online_page']=real_page
end)()

-- The Online page's SBO category: the blocks of name_block, staff_block, then character_block, each called with the
-- player's words; one that answers nil, or an off module's stub, gives no block.
;(function()
    local Loader=require('main.loader')
    local M,page_o
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    local real=package.loaded['ui.kit.online_page']
    package.loaded['ui.kit.online_page']={new=function(o) if not o.model then page_o=o end; return real.new(o) end}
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

-- The pause tab's open (its 'open_menu' answer, a module page with it or not): the SBO menu opens on its Online tab,
-- whatever tab it showed last. The Test tools pages are on its Help tab.
;(function()
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    pt.o.open({title=function() return 'A page' end})
    assert(kit_shown.sbo_menu and strip_view.title.s=='SBO' and tabs()=='Online*|Shop|Settings|Help'
        and focus()=='Host a session',tabs())
    key('E'); key('ESCAPE'); assert(not kit_shown.sbo_menu,'Shop last')
    pt.o.open(); assert(strip_view.title.s=='SBO' and tabs()=='Online*|Shop|Settings|Help' and focus()=='Host a session')
    key('ESCAPE'); in_world,kit_ready=false,false
end)()

-- In the Xion lift's cabin (world/xionlift/lift.lua's near): menu_key presses the lift; a refused press opens the
-- SBO menu as elsewhere; the pause tab's way to the SBO menu never presses it.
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
    pt.o.open(); assert(presses==0 and kit_shown.sbo_menu,'The pause tab opens the SBO menu in the cabin')
    key('ESCAPE')
    key('F5'); assert(presses==1 and kit_shown.sbo_menu,'A refused press: the SBO menu opens')
    key('ESCAPE')
    answer={true,'coop lift: the ride down to SBO Xion starts'}
    key('F5'); assert(presses==2 and not kit_shown.sbo_menu,'menu_key rides')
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

-- The Equipment page's camera keys reach it only while it shows (closet/equip/page.lua's key), never the SBO menu.
-- coop ui reset and coop ui off forget its closet pages (M.closet_equip.forget). Off, its loader stub answers nothing:
-- no key, no error.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    -- the_camera_keys_reach_the_equipment_page (closet/equip/camera.lua through closet/equip/page.lua's key), only
    -- while the Equipment page shows (closet_equip.shown()), never the SBO menu.
    local real_menu=M.menu
    local hub={up=true,tab='online',words={},closes=0}
    M.menu={is_open=function() return hub.up end,tab=function() return hub.tab end,
        nav=function(w) hub.words[#hub.words+1]=w end,close=function() hub.closes=hub.closes+1 end,stop=function() end,
        capturing=function() return false end,capture=function() return false end}
    ce.shown,ce.keys=true,{}
    for _,k in ipairs({'J','L','I','K','U','O','C','BACKSPACE'}) do key(k) end
    assert(table.concat(ce.keys,' ')=='cam_left cam_right cam_up cam_down cam_in cam_out cam_mode cam_reset',
        table.concat(ce.keys,' '))
    assert(#hub.words==0,'the SBO menu gets no camera key')
    -- the_light_keys_reach_the_equipment_page: V the next preset, Shift+U and Shift+O the intensity; a plain U or O
    -- that UE4SS may also call for the same press (within 0.2 s) is dropped, a later one zooms.
    ce.keys={}
    key('V'); key('U','SHIFT'); key('O','SHIFT')
    assert(table.concat(ce.keys,' ')=='light_next light_down light_up',table.concat(ce.keys,' '))
    ce.keys={}
    key('U','SHIFT'); key('U')
    assert(table.concat(ce.keys,' ')=='light_down','the plain U of a Shift+U: dropped')
    clock=clock+0.3; key('U')
    assert(table.concat(ce.keys,' ')=='light_down cam_in','a later U zooms')
    ce.keys={}
    key('P')
    assert(table.concat(ce.keys,' ')=='picture','P: the preview picture') ce.keys={}
    -- Page Up and Page Down: the light higher and lower (closet/equip/camera.lua, the camera mode only).
    key('PAGE_UP'); key('PAGE_DOWN')
    assert(table.concat(ce.keys,' ')=='light_raise light_lower',table.concat(ce.keys,' ')) ce.keys={}
    -- N: Save preset (closet/equip/page.lua takes it on the top Equipment screen only).
    key('N')
    assert(table.concat(ce.keys,' ')=='preset_save',table.concat(ce.keys,' ')) ce.keys={}
    -- the_favourite_key_is_sbs_g: G (SB's own Favorite hint) marks a favourite; F is SB's sort key on the Nano Suit
    -- list and never reaches the closet.
    key('G'); key('F')
    assert(table.concat(ce.keys,' ')=='fav','G: the favourite, F: nothing: '..table.concat(ce.keys,' ')) ce.keys,hub.words={},{}
    -- On a region page with a sort (closet_equip.sorting()) F steps its Default and Favorites sort ('refresh').
    ce.sorting=true; clock=clock+0.3; key('F'); ce.sorting=false
    assert(table.concat(ce.keys,' ')=='refresh','F on a region page: its sort: '..table.concat(ce.keys,' ')) ce.keys={}
    -- The Equipment page not shown: the camera keys go nowhere.
    ce.shown=false
    local page_key,calls=M.closet_equip.key,0
    M.closet_equip.key=function(w) calls=calls+1; return page_key(w) end
    clock=clock+0.3
    for _,k in ipairs({'J','L','I','K','U','O','C','BACKSPACE','V','P','PAGE_UP','PAGE_DOWN','N'}) do key(k) end
    key('U','SHIFT'); key('O','SHIFT')
    assert(calls==0 and #hub.words==0,'not shown: the camera keys do nothing')
    M.closet_equip.key=page_key
    hub.up,hub.tab=false,nil
    M.menu=real_menu
    -- ui_reset_forgets_the_closet_pages
    ce.forgets=0; M.ui_reset()
    assert(ce.forgets==1,'coop ui reset forgets the closet pages')
    -- coop_ui_off_forgets_the_closet_pages: as coop ui reset does, before the kit stops.
    coop('ui','off')
    assert(ce.forgets==2,'coop ui off forgets the closet pages')
end)()

-- an_off_closet_gets_no_keys: the loader stub as M.closet_equip takes no key, and coop ui reset raises nothing.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    M.closet_equip=Loader.STUB
    for _,k in ipairs({'E','Q','F','SPACE','ESCAPE','J','C','BACKSPACE'}) do key(k) end
    M.ui_reset()
    assert(not logged('error'),'the stub takes no key and raises nothing')
end)()

-- The character creator (characters/ui/creator_view.lua) is one of the screens open_screen hands the keys to, as the
-- SBO menu: E, Q and F reach its nav as tab_right, tab_left and refresh, Enter and Space select, Esc goes back. On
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

-- Survival Protocol's menu (online/modes/sp/ui/menu.lua) is one of the screens open_screen hands the keys to: E and Q
-- reach its nav as tab_right and tab_left, so a keyboard changes its tab without the mouse. F does nothing there.
;(function()
    local Loader=require('main.loader')
    local M
    local run=Loader.run
    Loader.run=function(state,list) M=state; return run(state,list) end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    Loader.run=run
    kit_ready=true; quarter()
    local c={words={},up=true}
    c.is_open=function() return c.up end
    c.nav=function(word) c.words[#c.words+1]=word end
    c.close=function() c.up=false end
    M.sp_menu=c
    assert(M.open_screen()==c,'open_screen gives the SP menu while it is open')
    for _,k in ipairs({'E','Q','F','SPACE','DOWN_ARROW'}) do key(k) end
    assert(table.concat(c.words,' ')=='tab_right tab_left select down',table.concat(c.words,' '))
    M.sp_menu=Loader.STUB
end)()

-- the_closet_tap_does_nothing: the pad's closet event (D-pad Left tapped, the native part's 14) opens nothing in the
-- world (SB binds CrossKey_Left to it; main/pass.lua asks closet off, so the native part should not send it). One
-- that still comes is logged only: no chat, no closet, nothing on screen. With the chat box open it goes to the box as
-- its left.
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
    local box_open,opened,boxed=false,{},{}
    local real={open_pad=M.box.open_pad,open=M.box.open,box_open=M.box.is_open,pad=M.box.pad}
    M.box.open_pad=function(m) opened[#opened+1]=tostring(m); return true end
    M.box.open=function() opened[#opened+1]='open'; return true end
    M.box.is_open=function() return box_open end
    M.box.pad=function(word) boxed[#boxed+1]='pad '..word end
    assert(M.PAD[14]=='closet')
    local n=#chat_calls
    pad(14)
    assert(#opened==0 and logged('pad: D-pad Left tap ignored') and #chat_calls==n,'nothing open: nothing opens')
    box_open=true
    pad(3,14)
    assert(boxed[#boxed]=='pad left' and #opened==0,'the chat box open: its left, nothing opens')
    box_open=false
    M.box.open_pad,M.box.open,M.box.is_open,M.box.pad=real.open_pad,real.open,real.box_open,real.pad
end)()

-- pad_chat_opens_the_box: LB held, then D-pad Left (the native part's event 15) opens the chat box on its pad keyboard
-- through the chat module's export (the function wheel's Chat), with our HUD shown, none of our screens open, the game
-- neither paused nor on one of its screens and no fight or cutscene (M.chat_guard: an engaged enemy near). Otherwise
-- one log line and nothing opens. A refusal of the box (outside a session) is said. coop off: reported, nothing opens.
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
    local opened,said,answer={},{},{true}
    local real={open_pad=M.box.open_pad,is_open=M.box.is_open,say=M.say}
    M.box.open_pad=function(m) opened[#opened+1]=tostring(m); return table.unpack(answer,1,3) end
    M.say=function(text,en) said[#said+1]=tostring(text)..'|'..tostring(en) end
    assert(M.PAD[15]=='chat')
    pad(15)
    assert(#opened==1 and opened[1]=='keys' and logged('pad: chat') and logged('chat: opened'),'opened on its keyboard')
    -- The game paused or on its own screen: logged only.
    kit_paused=true
    pad(15)
    assert(#opened==1 and logged('pad: chat ignored: the game is paused or shows one of its screens'))
    kit_paused=false
    -- One of our screens open (the chat box itself).
    M.box.is_open=function() return true end
    pad(15)
    assert(#opened==1 and logged('pad: chat ignored: one of our screens is open'))
    M.box.is_open=real.is_open
    -- Our HUD hidden.
    M.hud_shown=false
    pad(15)
    assert(#opened==1 and logged('pad: chat ignored: our HUD is not shown'))
    M.hud_shown=true
    -- A fight: an engaged enemy near (read once a second). EVE's own IsBattle is no fight here: LB, the chat's own
    -- button, is SB's Guard and puts her in battle stance (game run of 4 Dec 2026: "pad: chat ignored: a fight" on
    -- every LB + D-pad Left at the camp).
    do
        local enemy=true
        local eve={IsA=function() return true end,IsBattle=function() return true end,
            IsAttachedToLevelSequenceWithoutPlayable=function() return false end}
        local Player=require('core.player')
        local engaged=Player.engaged
        Player.engaged=function(e) return e==eve and enemy end
        local find=StaticFindObject
        StaticFindObject=function(path)
            if path=='/Script/SB.SBCharacter' then return cv.class end
            return find(path)
        end
        package.loaded.UEHelpers.GetPlayer=function() return eve end
        clock=clock+1
        pad(15)
        assert(#opened==1 and logged('pad: chat ignored: a fight'),'no chat with an engaged enemy near')
        enemy=false
        clock=clock+1
        pad(15)
        assert(#opened==2,'EVE in battle stance from LB with no enemy: it opens')
        package.loaded.UEHelpers.GetPlayer,StaticFindObject,Player.engaged=nil,find,engaged
    end
    -- Outside a session the box refuses: its words said, as the function wheel's Chat says them.
    answer={false,'Chat needs a session.','no session'}
    pad(15)
    assert(#opened==3 and said[#said]=='Chat needs a session.|chat: no session','the refusal said: '..tostring(said[#said]))
    -- A quiet refusal (again within 10 s, the root not up): logged, nothing said.
    local n=#said
    answer={false}
    pad(15)
    assert(#opened==4 and #said==n and logged('chat: not opened'),'a quiet refusal: not said: '..tostring(said[#said]))
    answer={true}
    -- Event 15 is a pad's: the pad keyboard even while SB's device still reads a keyboard (it lags up to 1 s).
    link_uidev=1
    pad(15)
    assert(#opened==5 and opened[5]=='keys','SB still on the keyboard: the pad keyboard')
    link_uidev=nil
    -- The chat module off (its stub's run answers nothing): logged.
    local cw=M.chat_wheel
    M.chat_wheel={run=function() end}
    pad(15)
    assert(logged('pad: chat: the online sessions are off'))
    M.chat_wheel=cw
    -- coop off (the frame then takes no pad event: pad_event called as a late frame would).
    M.off=true
    M.pad_event('chat')
    assert(#opened==5 and last()=='[StellarCoop] STOP: '..M.OFF..'\n','coop off: '..tostring(last()))
    M.off=false
    M.box.open_pad,M.say=real.open_pad,real.say
end)()

-- View held 1 s (event 7) on the routes of spec 6.9: nothing open, nothing; in the lobby world near a seat (seat_hint
-- has a word) lobby_key, away from one nothing; the chat box open, the pad words go to its pad layer and View held is
-- dropped; the SBO menu open, on any tab, closes and nothing else opens; while the menu waits for a key, nothing.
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
    local calls,box_open,menu_open,tab,capturing={},false,false,'online',false
    local real={open_pad=M.box.open_pad,pad=M.box.pad,is_open=M.box.is_open,lobby_key=M.lobby_key,
        seat_hint=M.seat_hint,menu=M.menu,open_screen=M.open_screen}
    M.box.open_pad=function() calls[#calls+1]='open_pad'; return true end
    M.box.pad=function(word) calls[#calls+1]='pad '..word end
    M.box.is_open=function() return box_open end
    M.lobby_key=function() calls[#calls+1]='lobby_key' end
    M.seat_hint=function() return nil end
    local menu=setmetatable({is_open=function() return menu_open end,tab=function() return tab end,
        nav=function(w) calls[#calls+1]='nav '..w end,close=function() calls[#calls+1]='close'; menu_open=false end,
        capturing=function() return capturing end},{__index=real.menu})
    M.menu=menu
    M.open_screen=function() return menu_open and menu or nil end
    pad(7); assert(#calls==0,'nothing open: nothing')
    M.seat_hint=function() return {word='sit'} end; pad(7); assert(calls[#calls]=='lobby_key','lobby, near a seat')
    M.seat_hint=function() return nil end; calls={}; pad(7); assert(#calls==0,'lobby, away from a seat: nothing')
    box_open=true; calls={}; pad(1,5,8,9,11,6,7)
    assert(table.concat(calls,',')=='pad up,pad select,pad tab_left,pad tab_right,pad refresh,pad back','View held dropped')
    box_open,menu_open,tab=false,true,'closet'; calls={}; pad(7)
    assert(table.concat(calls,',')=='close','no Closet tab takes View held: the menu closes')
    menu_open,tab=true,'online'; calls={}; pad(7); assert(table.concat(calls,',')=='close')
    menu_open,capturing=true,true; calls={}; pad(7); assert(#calls==0,'waiting for a key: nothing')
    M.box.open_pad,M.box.pad,M.box.is_open=real.open_pad,real.pad,real.is_open
    M.lobby_key,M.seat_hint,M.menu,M.open_screen=real.lobby_key,real.seat_hint,real.menu,real.open_screen
end)()

-- The pause menu's Equipment page (closet/equip/page.lua, M.closet_equip): while it shows, the pad's words go to its
-- pad first (before the pause tab's nav), View held among them as menu; Enter, Space, the Right arrow, Esc and G go to its key as select, select,
-- right, back and fav; the left and right mouse buttons to its click. D (W, A, S, Z and Q alike) never reaches it.
-- While it does not show, the old routes run.
;(function()
    local function pad(...) for _,e in ipairs({...}) do pd.q[#pd.q+1]=e end; loops[1].f() end
    settings_text,status_text,link_mode,in_world,photo_mode='',plain,'none',true,false
    load_main(true)
    kit_ready=true; quarter()
    assert(ce.o and ce.o.list and ce.o.studio and ce.o.salon,'The page, built with the parts of the wiring')
    ce.shown,pt.page=true,true
    pad(5,6,4,7) -- 7: View held, the page's picture word menu (Task 10).
    assert(table.concat(ce.pads,' ')=='select back right menu' and #pt.navs==0,table.concat(ce.pads,' '))
    key('RETURN'); key('SPACE'); key('RIGHT_ARROW'); key('ESCAPE'); key('G')
    assert(table.concat(ce.keys,' ')=='select select right back fav' and #pt.navs==0,table.concat(ce.keys,' '))
    key('D')
    assert(#ce.keys==5 and table.concat(pt.navs,' ')=='right','D is not for the page')
    key('LEFT_MOUSE_BUTTON'); key('RIGHT_MOUSE_BUTTON')
    assert(table.concat(ce.clicks,' ')=='left right',table.concat(ce.clicks,' '))
    ce.shown,pt.navs=false,{}
    pad(5); key('RETURN'); key('ESCAPE')
    assert(#ce.pads==4 and #ce.keys==5 and table.concat(pt.navs,' ')=='select select back','Not shown: the old routes')
    pt.page=false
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
