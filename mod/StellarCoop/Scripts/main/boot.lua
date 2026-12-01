-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The boot: the native part's DLL and its entry points, the Steam link, the settings and a new session token.
return function(M)
local print,log=M.print,M.log
local loaded,why=false,'mod folder unknown'
if M.folder and package and package.loadlib then loaded,why=package.loadlib(M.folder..'\\StellarCoop.dll','*') end
log(loaded and 'Native part loaded.' or 'Native part not loaded: '..tostring(why))
-- The native per-frame entry: a C function in Lua's shape that ignores its Lua state (the DLL links no Lua).
M.native_tick=nil
if loaded then
    local f,tick_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_tick')
    if type(f)=='function' then M.native_tick=f else log('Native tick unavailable: '..tostring(tick_why)) end
end
-- The XInput pad, read by the native part: UE4SS binds keyboard keys only, and while the menu or a question holds the
-- game's input the game ignores the pad. An older DLL without it: said once, no pad.
M.native_pad=nil
if loaded then
    local f,pad_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pad')
    if type(f)=='function' then M.native_pad=f
    else log('Native pad unavailable (no controller in the co-op menu): '..tostring(pad_why)) end
end
-- The DLL links no Lua: its event (0 for none) is how many of these fourteen arguments it hands back.
function M.pad() return select('#',M.native_pad(0,0,0,0,0,0,0,0,0,0,0,0,0,0)) end
-- The emote wheel's reads (ui/kit/wheel.lua), each how many of its arguments the native part hands back: coop_stick the
-- right stick's 5 degree sector (73 arguments: 0 at rest, 73 with the game's window not in front and XInput the pad
-- source; with the game's own controller events 73 after each change of focus until a fresh D-pad press, so a wheel
-- held across it closes), coop_held the wheels' D-pad button held (4: 1 D-pad Left alone, 3 D-pad Right alone, 4 both,
-- 2 not in front with XInput or after a change of focus until a fresh D-pad press; an older DLL never gives 4 and gives
-- 1 for both), coop_fkey the
-- lowest F-key held (13: 13 not in front). An older DLL without them: said once, the wheel refuses to open.
-- The closet's pad reads the same way: M.pad_bits() X, L3, R3 and Back held as bits, 1 X, 2 L3, 4 R3, 8 Back
-- (coop_padbits, 16 arguments: 1 + the bits, 1 not in front; an older DLL never gives 8); M.pad_levels() the right stick's x and y (-1 to 1, up and right positive),
-- the left and right triggers (0 to 1) and the left stick's x and y (-1 to 1), from six coop_levels calls of 390
-- arguments (1 + 65 * which + a level of 0 to 64, which 0 to 5 in that order; at rest not in front). An older DLL without them: said once, both nil.
-- The closet camera's held keys: M.held_keys() the keys and mouse buttons held as bits, 1 right mouse, 2 middle mouse,
-- 4 Shift, 8 I, 16 J, 32 K, 64 L, 128 U, 256 O, 512 left mouse (coop_keys, 1024 arguments: 1 + the bits, 1 not in
-- front; an older DLL never gives 512). UE4SS's binds
-- see a key's press only. An older DLL without it: said once, nil. M.mouse_wheel() the mouse wheel's notches since the
-- last call, up positive (coop_wheel, 130 arguments: 65 + the notches, -64 to 64; 65 not in front). An older DLL
-- without it: said once, nil. M.nav_held() the menu keys held now as bits, 1 up (Up arrow, W, Z), 2 down (Down
-- arrow, S), 4 left (Left arrow, A, Q), 8 right (Right arrow, D), 0 none (coop_nav, 16 arguments: 1 + the bits, 1 not
-- in front; an older DLL never gives 4 or 8). An older DLL without it:
-- said once, nil. M.nav_presses() the Up and Down arrow presses since the last call, as up and down (0 to 16 each, the
-- rest at the next call), counted from the game window's key messages: UE4SS's binds miss a press shorter than their
-- poll (coop_navpress, 290 arguments: 2 + up + 17 * down; 1 not in front or no subclass of the game window, then nil).
-- An older DLL without it: said once, nil. M.nav_presses_drop() forgets every press counted so far, a closet page
-- opening (coop_navdrop, 1 argument; it drops the left clicks too); an older DLL without it: said once, nil.
-- M.left_clicks() the left mouse button presses since the last call (0 to 16, the rest at the next call), counted from
-- the game window's messages: UE4SS's left mouse bind ran no click on the closet's pages in a game check
-- (coop_clicks, 18 arguments: 2 + the presses; 1 not in front or no subclass of the game window, then nil). An older
-- DLL without it: said once, nil.
M.wheel_reads,M.pad_bits,M.pad_levels,M.held_keys,M.mouse_wheel,M.nav_held=nil,nil,nil,nil,nil,nil
M.nav_presses,M.nav_presses_drop,M.left_clicks=nil,nil,nil
if loaded then
    local zeros={}
    for i=1,1024 do zeros[i]=0 end
    local fns,missing={},{}
    for _,name in ipairs({'coop_stick','coop_held','coop_fkey','coop_padbits','coop_levels','coop_keys',
        'coop_wheel','coop_nav','coop_navpress','coop_navdrop','coop_clicks'}) do
        local f,fn_why=package.loadlib(M.folder..'\\StellarCoop.dll',name)
        if type(f)=='function' then fns[name]=f else missing[name]=name..': '..tostring(fn_why) end
    end
    local wheel=missing.coop_stick or missing.coop_held or missing.coop_fkey
    if wheel then log('Native emote wheel reads unavailable (no emote wheel): '..wheel)
    else
        M.wheel_reads={stick=function() return select('#',fns.coop_stick(table.unpack(zeros,1,73))) end,
            held=function() return select('#',fns.coop_held(0,0,0,0)) end,
            fkey=function() return select('#',fns.coop_fkey(table.unpack(zeros,1,13))) end}
    end
    local closet=missing.coop_padbits or missing.coop_levels
    if closet then log('Native pad bits and levels unavailable: '..closet)
    else
        function M.pad_bits() return select('#',fns.coop_padbits(table.unpack(zeros,1,16)))-1 end
        function M.pad_levels()
            local got={32,32,0,0,32,32}
            for _=1,6 do
                local n=select('#',fns.coop_levels(table.unpack(zeros,1,390)))-1
                got[n//65+1]=n%65
            end
            return (got[1]-32)/32,(got[2]-32)/32,got[3]/64,got[4]/64,(got[5]-32)/32,(got[6]-32)/32
        end
    end
    if missing.coop_keys then log('Native held keys unavailable: '..missing.coop_keys)
    else function M.held_keys() return select('#',fns.coop_keys(table.unpack(zeros,1,1024)))-1 end end
    if missing.coop_wheel then log('Native mouse wheel unavailable: '..missing.coop_wheel)
    else function M.mouse_wheel() return select('#',fns.coop_wheel(table.unpack(zeros,1,130)))-65 end end
    if missing.coop_nav then log('Native menu keys unavailable: '..missing.coop_nav)
    else function M.nav_held() return select('#',fns.coop_nav(table.unpack(zeros,1,16)))-1 end end
    if missing.coop_navpress then log('Native arrow presses unavailable: '..missing.coop_navpress)
    else
        function M.nav_presses()
            local n=select('#',fns.coop_navpress(table.unpack(zeros,1,290)))-2
            if n>=0 then return n%17,n//17 end
        end
    end
    if missing.coop_navdrop then log('Native arrow presses unavailable: '..missing.coop_navdrop)
    else function M.nav_presses_drop() fns.coop_navdrop(0) end end
    if missing.coop_clicks then log('Native left clicks unavailable: '..missing.coop_clicks)
    else
        function M.left_clicks()
            local n=select('#',fns.coop_clicks(table.unpack(zeros,1,18)))-2
            if n>=0 then return n end
        end
    end
end
-- The pause menu's close for its Online tab (ui/kit/pause_tab.lua): SB's own close, run by the native part on the game
-- thread. Its answer is how many of three arguments it hands back: 1 closed, 2 SB has no pause menu open, 3 off. An
-- older DLL without it, or none: no close can work.
local native_pause_close,pause_close_why=nil,why
if loaded then native_pause_close,pause_close_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_close') end
function M.pause_close()
    if type(native_pause_close)~='function' then
        return false,'the native part has no coop_pause_close ('..tostring(pause_close_why)..')',true
    end
    local n=select('#',native_pause_close(0,0,0))
    if n==1 then return true end
    if n==2 then return false,'the game has no pause menu open' end
    return false,'the native part refused the close (not the pinned game build, or after its fault)',true
end
-- The pause menu's Online page (tab 9, ui/kit/online_page.lua) and Shop page (tab 10), run by the native part on the
-- game thread (ui/pause_tab.h). coop_pause_enter (tab 9) and coop_pause_enter_shop (tab 10) run the shown SB page's
-- deactivate and make SBO's page the open tab: how many of five arguments they hand back is the answer.
-- coop_pause_page reads the open menu's tab the same way out of thirteen, coop_pause_asked the tab the last RB or LB
-- asked for out of ten. An older DLL without one: nil and why. The Online tab then opens the co-op menu as before.
local ENTER,TAB={'entered','shown','none','locked','off'},{[11]='other',[12]='none',[13]='off'}
local native_enter,enter_why,native_page,page_why=nil,why,nil,why
local native_shop,shop_why,native_asked,asked_why=nil,why,nil,why
if loaded then
    native_enter,enter_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_enter')
    native_shop,shop_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_enter_shop')
    native_page,page_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_page')
    native_asked,asked_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_asked')
end
-- Enters tab (10: the Shop page, else the Online page): 'entered' (SB's page left, SBO's tab now open), 'shown' (it
-- was already), 'none' (SB has no pause menu open), 'locked' (SB's tab lock is on: nothing changed), 'off' (not the
-- pinned game build, coop off, or after its fault).
function M.pause_enter(tab)
    local f,name,f_why=native_enter,'coop_pause_enter',enter_why
    if tab==10 then f,name,f_why=native_shop,'coop_pause_enter_shop',shop_why end
    if type(f)~='function' then
        return nil,'the native part has no '..name..' ('..tostring(f_why)..')'
    end
    local n=select('#',f(0,0,0,0,0))
    if ENTER[n] then return ENTER[n] end
    return nil,name..' answered '..n
end
-- The tab the last RB or LB asked for: 9 (Online) or 10 (Shop), else nil (and why when the export is missing).
function M.pause_asked()
    if type(native_asked)~='function' then
        return nil,'the native part has no coop_pause_asked ('..tostring(asked_why)..')'
    end
    local n=select('#',native_asked(0,0,0,0,0,0,0,0,0,0))
    if n==9 or n==10 then return n end
    return nil
end
-- 1 to 10 (the open menu's tab; 9: the Online page, 10: the Shop page), 'other' (another number), 'none' (no pause
-- menu open) or 'off'.
function M.pause_page()
    if type(native_page)~='function' then
        return nil,'the native part has no coop_pause_page ('..tostring(page_why)..')'
    end
    local n=select('#',native_page(0,0,0,0,0,0,0,0,0,0,0,0,0))
    if n>=1 and n<=10 then return n end
    if TAB[n] then return TAB[n] end
    return nil,'coop_pause_page answered '..n
end
-- The closet's hold on SB's Equipment and Hair Salon input (closet/equip/page.lua, native/src/closet/equip_hold.h), run
-- by the native part on the game thread: one export a level, n 0 (coop_equip_hold_off: SB gets every action), 1
-- (_all: none but the pause key), 2 (_camera: none of the triggers and Cancel) or 3 (_pick: none of Confirm and the
-- triggers). How many of two arguments come back is the answer: 'set', or 'off' (not the pinned game build, coop off, a
-- slot another mod holds, or after its fault). An older DLL without the export: nil and why.
local HOLDS={[0]='coop_equip_hold_off','coop_equip_hold_all','coop_equip_hold_camera','coop_equip_hold_pick'}
local native_hold,hold_why={},{}
if loaded then
    for n,name in pairs(HOLDS) do native_hold[n],hold_why[n]=package.loadlib(M.folder..'\\StellarCoop.dll',name) end
end
function M.pause_hold(n)
    local f=native_hold[n]
    if type(f)~='function' then
        return nil,'the native part has no '..tostring(HOLDS[n])..' ('..tostring(hold_why[n] or why)..')'
    end
    local got=select('#',f(0,0))
    if got==1 then return 'set' end
    if got==2 then return 'off' end
    return nil,HOLDS[n]..' answered '..got
end
-- The closet's top hold (closet/equip/page.lua's Custom and Stock sort, native/src/closet/equip_hold.h keeps_top): while
-- on, SB's UI_FaceButton_Top (its sort) is kept from SB and its presses counted. M.pause_top(on) answers as
-- M.pause_hold (coop_equip_top_on or _off, 2 arguments). M.top_presses() the kept presses since the last call (0 to
-- 16, the rest at the next call; coop_equip_top_read, 18 arguments: 2 + presses, 1 off then nil). An older DLL
-- without them: nil and why.
local TOPS={[true]='coop_equip_top_on',[false]='coop_equip_top_off',read='coop_equip_top_read'}
local native_top,top_why={},{}
if loaded then
    for k,name in pairs(TOPS) do native_top[k],top_why[k]=package.loadlib(M.folder..'\\StellarCoop.dll',name) end
end
function M.pause_top(on)
    local k=on==true -- Its own local: t[on==true] inside a concatenation read nil under Lua 5.4.5 here.
    local name,f=TOPS[k],native_top[k]
    if type(f)~='function' then
        return nil,'the native part has no '..name..' ('..tostring(top_why[k] or why)..')'
    end
    local got=select('#',f(0,0))
    if got==1 then return 'set' end
    if got==2 then return 'off' end
    return nil,name..' answered '..got
end
function M.top_presses()
    local f=native_top.read
    if type(f)~='function' then return nil,'the native part has no coop_equip_top_read' end
    local got=select('#',f(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0))
    if got>=2 then return got-2 end
    return nil,'coop_equip_top_read answered '..got
end
-- The closet's stick hold (closet/equip/page.lua's camera mode, native/src/closet/equip_hold.h pauses_sticks): while
-- on, SB's right stick turns and zooms the studio no more (the closet camera pans with it). M.pause_sticks(on)
-- answers as M.pause_hold (coop_equip_sticks_on or _off, 2 arguments). An older DLL without them: nil and why.
local STICKS={[true]='coop_equip_sticks_on',[false]='coop_equip_sticks_off'}
local native_sticks,sticks_why={},{}
if loaded then
    for k,name in pairs(STICKS) do
        native_sticks[k],sticks_why[k]=package.loadlib(M.folder..'\\StellarCoop.dll',name)
    end
end
function M.pause_sticks(on)
    local k=on==true
    local name,f=STICKS[k],native_sticks[k]
    if type(f)~='function' then
        return nil,'the native part has no '..name..' ('..tostring(sticks_why[k] or why)..')'
    end
    local got=select('#',f(0,0))
    if got==1 then return 'set' end
    if got==2 then return 'off' end
    return nil,name..' answered '..got
end
-- The SBO menu's Closet row (closet/wiring.lua's closet_open, native/src/closet/pause_open.h), run by the native part on
-- the game thread: SB's pause menu asked for on its Equipment page. How many of four arguments come back is the
-- answer: 'opened' (SB took the request, or one already waits: the menu opens at its next UI tick unless SB's
-- own check there refuses), 'shown' (the menu was open: now on
-- Equipment), 'locked' (nothing changed: SB's tab lock, not playing, a cutscene or photo mode) or 'off' (not the pinned
-- game build, coop off, or after its fault). An older DLL without the export: nil and why.
local OPEN={'opened','shown','locked','off'}
local native_open,open_why=nil,why
if loaded then native_open,open_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_pause_open_equip') end
function M.pause_open_equip()
    if type(native_open)~='function' then
        return nil,'the native part has no coop_pause_open_equip ('..tostring(open_why)..')'
    end
    local n=select('#',native_open(0,0,0,0))
    if OPEN[n] then return OPEN[n] end
    return nil,'coop_pause_open_equip answered '..n
end
-- The closet's presets (closet/presets.lua): the game's equipped suit, hair, earring and face accessory of our EVE
-- (native/src/closet/sb_equip.h), read by the native part on the game thread, one character a call: how many of 129
-- arguments come back is 1 + the character, 1 at the text's end, 0 off (not the pinned game build, coop off, or after
-- its fault). The text ('5=BS_05:0 8=- 10=- 11=-', 'none' with no EVE), or nil and why (off, an older DLL).
local native_sb,sb_why=nil,why
if loaded then native_sb,sb_why=package.loadlib(M.folder..'\\StellarCoop.dll','coop_closet_sb') end
function M.closet_sb()
    if type(native_sb)~='function' then return nil,'the native part has no coop_closet_sb ('..tostring(sb_why)..')' end
    local zeros,out={},{}
    for i=1,129 do zeros[i]=0 end
    for _=1,600 do -- The native text holds 511 characters at most.
        local n=select('#',native_sb(table.unpack(zeros)))
        if n==0 then return nil,'coop_closet_sb is off (not the pinned game build, coop off, or after its fault)' end
        if n==1 then return table.concat(out) end
        out[#out+1]=string.char(n-1)
    end
    return nil,'coop_closet_sb gave no end'
end
M.link=loaded and require('core.link').new(M.folder) or nil
M.settings=nil
if M.link then
    local notes
    M.settings,notes=M.link.settings()
    for _,note in ipairs(notes) do log(note) end
    log(string.format('keys: menu=%s host=%s status=%s leave=%s race=%s, name tag %s, %d poses a second',
        M.settings.menu_key.name,M.settings.host_key.name,M.settings.status_key.name,M.settings.leave_key.name,
        M.settings.race_key.name,M.settings.name_tag and 'on' or 'off',M.settings.send_rate))
end
-- What the ghost shows: the settings', changed by coop look until the mod reloads (game start or Ctrl+R: the settings
-- again). The ghost holds this same table.
local LOOKS={'cloth','dyes','effects','drone','sounds','faces'}
M.look={}
for _,name in ipairs(LOOKS) do M.look[name]=M.settings~=nil and M.settings[name] end
function M.looks()
    local words={}
    for _,name in ipairs(LOOKS) do words[#words+1]=name..'='..(M.look[name] and 'on' or 'off') end
    return 'look: '..table.concat(words,' ')
end
if M.settings then
    log(M.looks())
    log('shared enemies: '..(M.settings.shared_enemies and 'on' or 'off')..' (experimental), fight_chars '
        ..(#M.settings.fight_chars>0 and table.concat(M.settings.fight_chars,' ') or 'auto')..', same place '
        ..(M.settings.same_place and 'on' or 'off')..' (experimental), same spawns '
        ..(M.settings.same_spawns and 'on' or 'off')..' (experimental), extra enemies '..M.settings.enemy_extra
        ..', bosses '..(M.settings.bosses and 'on' or 'off')..' (experimental), boss HP '
        ..math.floor(M.settings.boss_hp_scale*100+0.5)..' %, spawn filter '..(M.settings.spawn_filter and 'on' or 'off')
        ..' (experimental)')
    log(string.format('photo sync: %s, longest pause %s, ghost in your photos %s, its name tag %s',
        M.settings.photo_sync,M.settings.photo_freeze_max>0 and M.settings.photo_freeze_max..' s' or 'no limit',
        M.settings.photo_ghost and 'on' or 'off',M.settings.photo_name_tag and 'on' or 'off'))
    log('shared quests: '..(M.settings.shared_quests and 'on' or 'off')..' (experimental)'
        ..(M.settings.quest_deny~='' and ', quest_deny '..M.settings.quest_deny or ''))
    log('shared world: '..(M.settings.shared_world and 'on' or 'off')..' (experimental)')
    log('story together: '..(M.settings.shared_story and 'on' or 'off')..' (experimental)')
    log('bike: '..(M.settings.bike and 'on' or 'off')..', bike_key '..M.settings.bike_key.name)
end
-- A new token per Lua load: the native part then drops what an older load published (withdrawn here as well).
if M.link then
    M.link.components(nil)
    M.link.display(nil)
    M.link.session(string.format('%d-%d',os.time(),math.floor(os.clock()*1000000)))
end
end
