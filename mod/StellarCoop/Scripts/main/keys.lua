-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The key binds, with the Steam link only: the F-keys, Enter, the navigation keys, the closet camera's and lights'
-- keys, Esc and the mouse buttons.
return function(M)
local print,log=M.print,M.log
-- The keys (N5, D-UI2), only with the Steam link. Every F-key but F10, alone or with Shift, Ctrl or Alt, is bound once
-- (UE4SS cannot take a bind back), so a key changed in the menu works at once and the menu can take any of them; at
-- each press the settings say which action holds it: the menu, Host (host_key, none unless set), the status line,
-- Leave, the follow (follow_key, coop travel host), a race checkpoint (race_key, while a track is recorded; nothing
-- otherwise), the bike (bike_key: EVE on it or off it), the function wheel (closet_key: held, the wheel; with the SBO
-- menu open, its close) or the SBO menu (menu_key: open on its Online tab, or close). The host's question takes the
-- navigation keys, Enter and Esc first while it is open, then the SBO lobby's screens while one is open (menu_key
-- closes B or C to the room; in the lobby world, menu_key opens B in place of the SBO menu; E and the left tab key are
-- C's tabs), then the Sessions screen while it is open (menu_key closes it; E and the left tab key are its tabs, F its
-- Refresh). Enter goes to the menu's key capture, then selects; the navigation keys go to the menu while it is open
-- only (UI-DESIGN 4.1: up arrow, W or Z; down arrow or S; left arrow, A or Q; right arrow or D; Enter or Space; Esc),
-- and to the co-op saves' question while it is open. With none of them open, the left and right arrows switch the
-- member spectate watches while our EVE is down in a shared boss fight (fight/enemies/spectate.lua). The code box takes
-- Enter (join) and Esc (cancel). With all closed, Enter opens the chat's box, then sends, and Esc cancels; in the box
-- Tab shows or hides its quick strip, where the arrows pick, Enter sends the chip and Esc hides it; while the
-- question or a box is open our F-keys do nothing. The mouse buttons are the join popups' first while one is open (a
-- left click answers with the button under the mouse, a right click declines or closes), then the lobby's screens' and
-- the menu's (a left click selects the row under the mouse, a right click goes back), then the left one the co-op
-- saves' question's (the choice under the mouse); closed, they are the game's. A left click over the pause menu's
-- Online tab enters its Online page (ui/kit/pause_tab.lua). While that page shows, the navigation keys, Enter and Esc
-- go to it before anything else (E and F do nothing there). An F-key goes to its key row while one waits for a key. A
-- key callback runs on UE4SS's key thread: it only hands the press to the game thread, where the console's checks (coop
-- off included) apply. A modified F-key is bound before the plain one, so if UE4SS also calls the plain bind for a
-- Shift+F5, the plain press that follows at once is the same press, dropped. The status key gives a one-line summary,
-- in the log in English and on screen in the menu's words; coop status keeps the full status. An XInput pad, which no
-- bind can take, comes through the native part (main/input.lua's pad_event, each frame): D-pad Right held 1 s opens the
-- function wheel (its Chat opens the chat keyboard), the D-pad or the left stick, A and B navigate the join
-- popups, the menu and the co-op saves' question, B closes the chat's box and the code box. emote_key opens the emote
-- wheel (eve/ui/wheel.lua) while it is held. While the wheel is open it takes Q and A (the previous page), E (the
-- next), Esc (cancel), a left click (play) and a right click (the next page) first. Every other key of ours does
-- nothing then (the F-keys, Enter, the navigation keys). While the pause menu's Equipment page shows
-- (closet/equip/page.lua, M.closet_equip.shown, read off the game thread), the arrows, Space, Enter, G, Esc and the
-- mouse buttons go to it before anything else, on the game thread: the arrows as up, down, left and right (the Right
-- arrow is the Colour key; in the camera mode Left and Right move the light), Space and Enter as select, G as fav, Esc
-- as back, a left or right click to its click. W, A, S, D, Z and Q never go to it (they may be SB's keys there). The
-- studio camera's keys (J, L, I, K, U, O, C, Backspace, V, Shift+U, Shift+O, P, Page Up and Page Down) go to it only
-- while it shows. An off closet's stub answers nil.
if M.settings then
    local K=require('core.keybind')
    local ACTIONS={'menu','host','status','leave','follow','race','bike','emote','closet'}
    if type(IsKeyBindRegistered)=='function' then
        for _,action in ipairs(ACTIONS) do
            local key=M.settings[action..'_key']
            local taken
            if key.mod then taken=IsKeyBindRegistered(Key[key.key],{ModifierKey[key.mod]})
            elseif key.key then taken=IsKeyBindRegistered(Key[key.key]) end
            if taken then log('keys: '..key.name..' is also bound by a mod loaded earlier; both run') end
        end
    end
    local modified_at={} -- F-key to when it was last pressed with a modifier (os.clock).
    local function pressed(name)
        local base=name:match('^%a+%+(F%d+)$')
        if base then modified_at[base]=os.clock()
        elseif modified_at[name] and os.clock()-modified_at[name]<0.2 then return end
        -- Typing, the host's question or the emote wheel open: our keys do nothing. A key row waiting for a key, in the
        -- co-op menu or on the pause menu's Online page, takes it.
        if M.wheel.is_open() or M.box.is_open() or M.code_box.is_open() or M.approval.is_open() or M.menu.capture(name)
            or M.pause_tab.capture(name,os.clock()) then return end
        for _,action in ipairs(ACTIONS) do
            if M.settings[action..'_key'].name==name then
                log('key '..name..': '..action)
                if action=='status' then
                    M.report(true,M.link.summary())
                    M.tell(M.link.summary)
                elseif action=='follow' then M.run('travel','host')
                elseif action=='race' then -- A checkpoint while a track is recorded; nothing otherwise.
                    if not M.off then
                        local ok,why=M.race.key()
                        if why then M.report(ok,why) end
                    end
                elseif action=='host' then M.run('host',M.settings.who_can_join) -- host_key: at once, never the screen.
                elseif action=='bike' then M.bike_press('bike_key')
                elseif action=='emote' then -- Its F-key's number: the wheel plays at that key's release.
                    if M.off then M.report(false,M.OFF)
                    else M.emote_wheel.press('key',tonumber(M.settings.emote_key.key:match('%d+'))) end
                elseif action=='closet' then -- The function wheel, or the SBO menu's close.
                    if M.off then M.report(false,M.OFF)
                    elseif M.menu.is_open() then M.menu.close()
                    else M.functions.press('key',tonumber(M.settings.closet_key.key:match('%d+'))) end
                elseif action~='menu' then M.run(action)
                elseif M.off then M.report(false,M.OFF)
                elseif M.lobby.is_open() then
                    if M.lobby.is_open()~='popup' then M.lobby_room() end
                elseif M.open_screen() then M.open_screen().close()
                elseif M.sbo.in_lobby() and not M.menu.is_open() then M.lobby_key()
                elseif M.lift_press() then -- The Xion lift rides (main/input.lua).
                elseif M.spot_press() then -- A module's page at its spot (main/input.lua).
                else
                    local ok,why,shown,en=M.menu.toggle('online')
                    if why then M.report(ok,why); M.say(shown or why,en) end
                end
                return
            end
        end
    end
    local function bind(key,modifier,f)
        if modifier then RegisterKeyBind(Key[key],{ModifierKey[modifier]},f) else RegisterKeyBind(Key[key],f) end
    end
    for n=1,12 do
        for _,modifier in ipairs(n~=10 and {'SHIFT','CONTROL','ALT',false} or {}) do
            local name=K.text('F'..n,modifier or nil)
            bind('F'..n,modifier,function() ExecuteInGameThread(function() pressed(name) end) end)
        end
    end
    -- Alt+Enter (the fullscreen toggle) first: if UE4SS also calls the plain bind for it, that press is dropped.
    local alt_enter_at=-math.huge
    bind('RETURN','ALT',function() ExecuteInGameThread(function() alt_enter_at=os.clock() end) end)
    bind('RETURN',nil,function()
        ExecuteInGameThread(function()
            if os.clock()-alt_enter_at<0.2 or M.wheel.is_open() then return end
            if M.closet_equip.shown() then M.closet_equip.key('select') -- The Equipment page.
            elseif M.pause_tab.page_shown() then M.pause_tab.nav('select',os.clock())
            elseif M.approval.is_open() then M.approval.nav('select')
            elseif M.lobby.is_open() then M.lobby.nav('select')
            elseif M.open_screen() then M.open_screen().nav('select')
            elseif M.saves_ui.is_open() then M.saves_ui.nav('select')
            elseif M.code_box.is_open() then M.code_box.send()
            elseif M.box.strip() then M.box.pad('select') -- The chat's quick strip: its chip.
            elseif M.box.is_open() then M.box.send()
            -- Paused or on a game screen at the press, or SB's interaction on EVE in a hall (an SB chair's Get up
            -- choice): that Enter was the game's (Resume, a choice), never the chat's.
            elseif not M.off and M.hud_shown and not M.kit.paused() and not (M.sbo and M.sbo.busy()) then
                M.chat_asked=os.clock()
            end
        end)
    end)
    -- The lobby's screens take them all, and on C (L4-menus-b-c 3.6) E is the right tab and Q the left one, or A on an
    -- AZERTY keyboard, where Q is left; the other of A and Q stays left. The Sessions screen takes them the same way,
    -- with F for Refresh (the key Stellar Blade binds to the UI_FaceButton_Top action its Refresh hint shows). The Create
    -- a session screen takes the navigation keys only. E and F do nothing anywhere else. The character creator takes
    -- them as the SBO menu does (F is No on its question); on its Identity tab the text box has the keys: only the
    -- arrows reach it. Survival Protocol's menu takes E and Q as its tabs too (F does nothing there).
    local function lobby_key(key,word)
        local screen=M.lobby.is_open() and M.lobby or M.open_screen()
        local typing=screen and screen==M.character_creator and not M.lobby.is_open() and screen.typing()
        if typing and not key:find('_ARROW$') then return end
        if M.lobby.is_open()=='settings' or screen==M.sessions or screen==M.menu
            or screen==M.character_creator or screen==M.sp_menu then
            if key=='E' then word='tab_right' elseif key==(M.kit.azerty() and 'A' or 'Q') then word='tab_left' end
        end
        if key=='F' then
            word=(screen==M.sessions or screen==M.menu or screen==M.character_creator) and 'refresh' or nil
        end
        if word and screen then screen.nav(word) end -- Closed on the game thread meanwhile: nothing.
    end
    -- The navigation keys the Equipment page takes, each with its word there. Its favourite is G, SB's own Favorite key
    -- (its hint reads 'G Favorite'); F is SB's sort key on the Nano Suit list and stays SB's there. In the Hair Salon
    -- F is Colour & options (the same UI_FaceButton_Top action as Y / refresh on a pad), so Right can move the grid.
    local EQUIP={UP_ARROW='up',DOWN_ARROW='down',LEFT_ARROW='left',RIGHT_ARROW='right',SPACE='select',G='fav'}
    for _,nav in ipairs({{'UP_ARROW','up'},{'W','up'},{'Z','up'},{'DOWN_ARROW','down'},{'S','down'},
            {'LEFT_ARROW','left'},{'A','left'},{'Q','left'},{'RIGHT_ARROW','right'},{'D','right'},
            {'SPACE','select'},{'E'},{'F'},{'G'}}) do
        local equip=EQUIP[nav[1]]
        bind(nav[1],nil,function()
            -- F is SB's Nano Suit sort. In the Hair Salon it is Colour & options, on a region page with a sort its
            -- Default and Favorites sort (page.key 'refresh').
            if nav[1]=='F' and M.closet_equip.shown() and (M.closet_equip.in_salon and M.closet_equip.in_salon()
                or M.closet_equip.sorting and M.closet_equip.sorting()) then
                ExecuteInGameThread(function() M.closet_equip.key('refresh') end)
                return
            end
            if equip and M.closet_equip.shown() then -- The Equipment page: its words only.
                -- In the Hair Salon the arrows move SB's grid: the bind still runs (UE4SS cannot drop it), so the
                -- page walks the TileView itself (page.key left/right/up/down).
                ExecuteInGameThread(function() M.closet_equip.key(equip) end)
            elseif M.pause_tab.page_shown() then -- The pause menu's Online page: its words only.
                if nav[2] then ExecuteInGameThread(function() M.pause_tab.nav(nav[2],os.clock()) end) end
            elseif M.wheel.is_open() then -- Its pages only.
                local word=nav[1]=='E' and 'tab_right' or (nav[1]=='Q' or nav[1]=='A') and 'tab_left' or nil
                if word then ExecuteInGameThread(function() M.wheel.nav(word) end) end
            -- The host's question opens on its own: the arrows only, never W, S or Space (walking, jumping, the menu).
            elseif M.approval.is_open() then
                if nav[1]:find('_ARROW$') then ExecuteInGameThread(function() M.approval.nav(nav[2]) end) end
            elseif M.lobby.is_open() or M.open_screen() then
                ExecuteInGameThread(function() lobby_key(nav[1],nav[2]) end)
            elseif not nav[2] then return
            elseif M.saves_ui.is_open() then ExecuteInGameThread(function() M.saves_ui.nav(nav[2]) end)
            -- The chat's quick strip shown: the arrows walk it (W, A, S, D, Z, Q and Space still type).
            elseif nav[1]:find('_ARROW$') and M.box.strip() then
                ExecuteInGameThread(function() M.box.pad(nav[2]) end)
            -- The arrows alone (never A, Q or D) switch the member spectate watches, while no box takes typing.
            elseif (nav[1]=='LEFT_ARROW' or nav[1]=='RIGHT_ARROW') and not M.box.is_open()
                and not M.code_box.is_open() and M.spectate and M.spectate.watching() then
                ExecuteInGameThread(function() M.spectate.switch(nav[2]) end)
            end
        end)
    end
    -- The studio camera's keys (closet/equip/camera.lua), only while the pause menu's Equipment page shows
    -- (closet/equip/page.lua's key takes the word): J and L turn, U and O zoom, I and K raise, C the camera mode,
    -- Backspace resets; its lights: V the next preset, Shift+U and Shift+O the intensity down and up, Page Up and Page
    -- Down the light higher and lower (the camera mode only); P the hovered custom outfit's preview picture; N Save
    -- preset (the top Equipment screen only). Nothing anywhere else.
    -- Shift+U and Shift+O are bound before the plain U and O: a plain press within 0.2 s after one of them, if UE4SS
    -- also calls the plain bind for it, is the same press, dropped (as an F-key's).
    local shifted={} -- U or O to when it was last pressed with Shift (os.clock).
    for _,cam in ipairs({{'U','light_down','SHIFT'},{'O','light_up','SHIFT'},{'J','cam_left'},{'L','cam_right'},
            {'I','cam_up'},{'K','cam_down'},{'U','cam_in'},{'O','cam_out'},{'C','cam_mode'},{'BACKSPACE','cam_reset'},
            {'V','light_next'},{'P','picture'},{'PAGE_UP','light_raise'},{'PAGE_DOWN','light_lower'},
            {'N','preset_save'}}) do
        bind(cam[1],cam[3],function()
            if not M.closet_equip.shown() then return end
            ExecuteInGameThread(function()
                if cam[3] then shifted[cam[1]]=os.clock()
                elseif shifted[cam[1]] and os.clock()-shifted[cam[1]]<0.2 then return end
                -- Still shown on the game thread.
                if M.closet_equip.shown() then M.closet_equip.key(cam[2]) end
            end)
        end)
    end
    bind('ESCAPE',nil,function()
        if M.closet_equip.shown() then ExecuteInGameThread(function() M.closet_equip.key('back') end)
        elseif M.pause_tab.page_shown() then ExecuteInGameThread(function() M.pause_tab.nav('back',os.clock()) end)
        elseif M.wheel.is_open() then ExecuteInGameThread(function() M.wheel.nav('back') end)
        elseif M.approval.is_open() then ExecuteInGameThread(function() M.approval.nav('back') end)
        elseif M.lobby.is_open() then ExecuteInGameThread(function() M.lobby.nav('back') end)
        elseif M.open_screen() then ExecuteInGameThread(function()
            local screen=M.open_screen() -- Still open on the game thread.
            if screen then screen.nav('back') end
        end)
        elseif M.saves_ui.is_open() then ExecuteInGameThread(function() M.saves_ui.nav('back') end)
        elseif M.code_box.is_open() then ExecuteInGameThread(M.code_box.cancel)
        elseif M.box.strip() then ExecuteInGameThread(M.box.replies) -- The quick strip hidden, back to typing.
        elseif M.box.is_open() then ExecuteInGameThread(M.box.cancel) end
    end)
    -- Tab in the open chat box (online/session/chat.lua's replies): its quick strip shown, or hidden again. Nothing
    -- under one of our screens or anywhere else (Tab is the game's then).
    bind('TAB',nil,function()
        if M.box.is_open() and not (M.pause_tab.page_shown() or M.wheel.is_open() or M.approval.is_open()
                or M.lobby.is_open() or M.open_screen() or M.saves_ui.is_open() or M.code_box.is_open()) then
            ExecuteInGameThread(M.box.replies)
        end
    end)
    -- A left click answers a join popup with the button under the mouse while one is open, else it is the lobby's
    -- while one of its screens is open, else it selects the co-op menu's row under the mouse, or answers the co-op
    -- saves' question with the choice under it; a right click declines or closes a join popup, goes back in the
    -- lobby's screens or the menu (the kit's input leaves Slate the mouse; UE4SS calls the binds whatever has it).
    -- While our UI holds the game's input, either button first has the kit put our focus back (a click on none of our
    -- widgets gives it to the game's viewport). No gamepad button can be bound: the pad comes through the native part.
    bind('LEFT_MOUSE_BUTTON',nil,function()
        if M.pause_tab.armed() then ExecuteInGameThread(function() M.pause_tab.click(os.clock()) end) end
        if M.closet_equip.shown() then ExecuteInGameThread(function() M.closet_equip.click('left') end); return end
        if not (M.kit.holding() or M.menu.is_open() or M.saves_ui.is_open()) then return end
        ExecuteInGameThread(function()
            M.kit.click()
            if M.wheel.is_open() then M.wheel.nav('select')
            elseif M.approval.is_open() then M.approval.nav('click')
            elseif M.lobby.is_open() then M.lobby.nav('click')
            elseif M.open_screen() then M.open_screen().nav('click')
            elseif M.box.is_open() then M.box.pad('click')
            elseif M.saves_ui.is_open() then M.saves_ui.nav('click') end
        end)
    end)
    bind('RIGHT_MOUSE_BUTTON',nil,function()
        if M.closet_equip.shown() then ExecuteInGameThread(function() M.closet_equip.click('right') end); return end
        if M.kit.holding() or M.menu.is_open() then
            ExecuteInGameThread(function()
                M.kit.click()
                if M.wheel.is_open() then M.wheel.nav('tab_right')
                elseif M.approval.is_open() then M.approval.nav('back')
                elseif M.lobby.is_open() then M.lobby.nav('back')
                elseif M.open_screen() then M.open_screen().nav('back') end
            end)
        end
    end)
end
end
