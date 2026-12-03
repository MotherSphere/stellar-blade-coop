-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's own entry points of StellarCoop.dll (native/src/closet), bound once by closet/wiring.lua's new and set
-- on M as the closet's exports. main/boot.lua keeps the ones other modules read (the emote wheel's reads, the mouse
-- wheel). M.folder unknown or the DLL not loaded: each export below stays as the comments say for an older DLL.
return function(M)
local log=M.log
local dll=M.folder and M.folder..'\\StellarCoop.dll'
local loaded,why=false,'mod folder unknown'
if dll and package and package.loadlib then loaded,why=package.loadlib(dll,'*') end
-- The pad reads: M.pad_bits() X, L3, R3 and Back held as bits, 1 X, 2 L3, 4 R3, 8 Back (coop_padbits, 16 arguments:
-- 1 + the bits, 1 not in front; an older DLL never gives 8). M.pad_levels() the right stick's x and y (-1 to 1, up and
-- right positive), the left and right triggers (0 to 1) and the left stick's x and y (-1 to 1), from six coop_levels
-- calls of 390 arguments (1 + 65 * which + a level of 0 to 64, which 0 to 5 in that order; at rest not in front). An
-- older DLL without them: said once, both nil.
-- The closet camera's held keys: M.held_keys() the keys and mouse buttons held as bits, 1 right mouse, 2 middle mouse,
-- 4 Shift, 8 I, 16 J, 32 K, 64 L, 128 U, 256 O, 512 left mouse (coop_keys, 1024 arguments: 1 + the bits, 1 not in
-- front; an older DLL never gives 512). UE4SS's binds see a key's press only. An older DLL without it: said once, nil.
-- M.nav_held() the menu keys held now as bits, 1 up (Up arrow, W, Z), 2 down (Down arrow, S), 4 left (Left arrow, A,
-- Q), 8 right (Right arrow, D), 0 none (coop_nav, 16 arguments: 1 + the bits, 1 not in front; an older DLL never gives
-- 4 or 8). An older DLL without it: said once, nil. M.nav_presses() the Up and Down arrow presses since the last call,
-- as up and down (0 to 16 each, the rest at the next call), counted from the game window's key messages: UE4SS's binds
-- miss a press shorter than their poll (coop_navpress, 290 arguments: 2 + up + 17 * down; 1 not in front or no
-- subclass of the game window, then nil). An older DLL without it: said once, nil. M.nav_presses_drop() forgets every
-- press counted so far, a closet page opening (coop_navdrop, 1 argument; it drops the left clicks too); an older DLL
-- without it: said once, nil.
-- M.left_clicks() the left mouse button presses since the last call (0 to 16, the rest at the next call), counted from
-- the game window's messages: UE4SS's left mouse bind ran no click on the closet's pages in a game check
-- (coop_clicks, 18 arguments: 2 + the presses; 1 not in front or no subclass of the game window, then nil). An older
-- DLL without it: said once, nil.
M.pad_bits,M.pad_levels,M.held_keys,M.nav_held=nil,nil,nil,nil
M.nav_presses,M.nav_presses_drop,M.left_clicks=nil,nil,nil
if loaded then
    local zeros={}
    for i=1,1024 do zeros[i]=0 end
    local fns,missing={},{}
    for _,name in ipairs({'coop_padbits','coop_levels','coop_keys','coop_nav','coop_navpress','coop_navdrop',
        'coop_clicks'}) do
        local f,fn_why=package.loadlib(dll,name)
        if type(f)=='function' then fns[name]=f else missing[name]=name..': '..tostring(fn_why) end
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
-- The closet's hold on SB's Equipment and Hair Salon input (closet/equip/page.lua, native/src/closet/equip_hold.h), run
-- by the native part on the game thread: one export a level, n 0 (coop_equip_hold_off: SB gets every action), 1
-- (_all: none but the pause key), 2 (_camera: none of the triggers and Cancel) or 3 (_pick: none of Confirm and the
-- triggers). How many of two arguments come back is the answer: 'set', or 'off' (not the pinned game build, coop off, a
-- slot that would not swap, or after its fault). Another mod's hook in a slot stays: ours calls it. An older DLL
-- without the export: nil and why.
local HOLDS={[0]='coop_equip_hold_off','coop_equip_hold_all','coop_equip_hold_camera','coop_equip_hold_pick'}
local native_hold,hold_why={},{}
if loaded then
    for n,name in pairs(HOLDS) do native_hold[n],hold_why[n]=package.loadlib(dll,name) end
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
-- The closet's top hold (closet/equip/page.lua's Custom and Stock sort, native/src/closet/equip_hold.h keeps_top):
-- while on, SB's UI_FaceButton_Top (its sort) is kept from SB and its presses counted. M.pause_top(on) answers as
-- M.pause_hold (coop_equip_top_on or _off, 2 arguments). M.top_presses() the kept presses since the last call (0 to 16,
-- the rest at the next call; coop_equip_top_read, 18 arguments: 2 + presses, 1 off then nil). An older DLL without
-- them: nil and why.
local TOPS={[true]='coop_equip_top_on',[false]='coop_equip_top_off',read='coop_equip_top_read'}
local native_top,top_why={},{}
if loaded then
    for k,name in pairs(TOPS) do native_top[k],top_why[k]=package.loadlib(dll,name) end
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
        native_sticks[k],sticks_why[k]=package.loadlib(dll,name)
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
-- The SBO menu's Closet row (closet/wiring.lua's closet_open, native/src/closet/pause_open.h), run by the native part
-- on the game thread: SB's pause menu asked for on its Equipment page. How many of four arguments come back is the
-- answer: 'opened' (SB took the request, or one already waits: the menu opens at its next UI tick unless SB's own check
-- there refuses), 'shown' (the menu was open: now on Equipment), 'locked' (nothing changed: SB's tab lock, not playing,
-- a cutscene or photo mode) or 'off' (not the pinned game build, coop off, or after its fault). An older DLL without
-- the export: nil and why.
local OPEN={'opened','shown','locked','off'}
local native_open,open_why=nil,why
if loaded then native_open,open_why=package.loadlib(dll,'coop_pause_open_equip') end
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
if loaded then native_sb,sb_why=package.loadlib(dll,'coop_closet_sb') end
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
end
