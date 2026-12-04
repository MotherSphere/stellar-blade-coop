-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's own DLL entry points (closet/native.lua) over a fake package.loadlib: each export hands back as many of
-- its arguments as the native part would, after a check of how many it was given. An older DLL (missing export): one
-- log line or nil and why, nothing called.
local run=dofile('tests/lua/closet/run.lua')

-- f: the fake DLL's state. missing[name]: that export is not in the DLL. answer[name]: how many arguments come back
-- (a function of the call is asked each time). most[name]: how many arguments it must be given. calls: the names
-- called, in order.
local MOST={coop_padbits=16,coop_levels=390,coop_keys=1024,coop_nav=16,coop_navpress=290,coop_navdrop=1,
    coop_clicks=18,coop_equip_top_read=18,coop_pause_open_equip=4,coop_closet_sb=129}
local function dll()
    local f={missing={},answer={},calls={},said={}}
    package.loadlib=function(path,name)
        assert(path=='X\\StellarCoop.dll',tostring(path))
        if name=='*' then return true end
        if f.missing[name] then return nil,'not exported' end
        return function(...)
            local most=MOST[name] or 2
            assert(select('#',...)==most,name..': '..most..' arguments, the most it hands back')
            f.calls[#f.calls+1]=name
            local a=f.answer[name] or 1
            if type(a)=='function' then a=a() end
            return table.unpack({...},1,a)
        end
    end
    function f.load()
        local M={folder='X',log=function(m) f.said[#f.said+1]=m end}
        package.loaded['closet.native']=nil
        require('closet.native')(M)
        return M
    end
    function f.logged(line)
        for _,l in ipairs(f.said) do if l==line then return true end end
        return false
    end
    return f
end

run('native_test',{
    -- pause_hold: one export a level, 0 off, 1 all, 2 camera, 3 pick, each called with 2 arguments; 1 back is 'set',
    -- 2 'off', any other count nil and why. An older DLL without them: nil and why, nothing called.
    pause_hold_maps_the_answers=function()
        local f=dll()
        local M=f.load()
        ok(M.pause_hold(1)=='set' and M.pause_hold(0)=='set' and M.pause_hold(2)=='set' and M.pause_hold(3)=='set')
        eq(table.concat(f.calls,' '),
            'coop_equip_hold_all coop_equip_hold_off coop_equip_hold_camera coop_equip_hold_pick')
        f.answer.coop_equip_hold_all=2; eq(M.pause_hold(1),'off')
        f.answer.coop_equip_hold_all=0
        local word,why=M.pause_hold(1)
        eq(word,nil) eq(why,'coop_equip_hold_all answered 0')
        f=dll()
        f.missing.coop_equip_hold_all,f.missing.coop_equip_top_on,f.missing.coop_equip_top_read=true,true,true
        M=f.load()
        word,why=M.pause_hold(1)
        eq(word,nil) eq(why,'the native part has no coop_equip_hold_all (not exported)')
        word,why=M.pause_top(true)
        eq(word,nil) eq(why,'the native part has no coop_equip_top_on (not exported)')
        eq(M.top_presses(),nil) eq(#f.calls,0,'nothing called')
    end,
    -- The top hold (M.pause_top, M.top_presses): on and off as the levels; the presses are 2 less than the count back,
    -- 1 back (off) is nil.
    pause_top_counts_the_kept_presses=function()
        local f=dll()
        local M=f.load()
        ok(M.pause_top(true)=='set' and M.pause_top(false)=='set')
        f.answer.coop_equip_top_on=2; eq(M.pause_top(true),'off')
        f.answer.coop_equip_top_read=5; eq(M.top_presses(),3)
        f.answer.coop_equip_top_read=2; eq(M.top_presses(),0)
        f.answer.coop_equip_top_read=1; eq(M.top_presses(),nil)
        eq(table.concat(f.calls,' '),'coop_equip_top_on coop_equip_top_off coop_equip_top_on coop_equip_top_read'
            ..' coop_equip_top_read coop_equip_top_read')
    end,
    -- The stick hold (M.pause_sticks): on and off as the levels; an older DLL without it: nil and why.
    pause_sticks_maps_the_answers=function()
        local f=dll()
        local M=f.load()
        ok(M.pause_sticks(true)=='set' and M.pause_sticks(false)=='set')
        f.answer.coop_equip_sticks_on=2; eq(M.pause_sticks(true),'off')
        eq(table.concat(f.calls,' '),'coop_equip_sticks_on coop_equip_sticks_off coop_equip_sticks_on')
        f=dll()
        f.missing.coop_equip_sticks_on=true
        local word,why=f.load().pause_sticks(true)
        eq(word,nil) eq(why,'the native part has no coop_equip_sticks_on (not exported)')
    end,
    -- coop_pause_open_equip called with 4 arguments; 1 back is 'opened', 2 'shown', 3 'locked', 4 'off', any other
    -- count nil and why. An older DLL without it: nil and why, nothing called.
    pause_open_equip_maps_the_answers=function()
        local f=dll()
        local M=f.load()
        for n,word in ipairs({'opened','shown','locked','off'}) do
            f.answer.coop_pause_open_equip=n
            eq(M.pause_open_equip(),word,n)
        end
        eq(#f.calls,4)
        f.answer.coop_pause_open_equip=0
        local word,why=M.pause_open_equip()
        eq(word,nil) eq(why,'coop_pause_open_equip answered 0')
        f=dll()
        f.missing.coop_pause_open_equip=true
        word,why=f.load().pause_open_equip()
        eq(word,nil) eq(why,'the native part has no coop_pause_open_equip (not exported)')
        eq(#f.calls,0,'nothing called')
    end,
    -- coop_closet_sb called with 129 arguments until it answers 1; each answer before is 1 + a character. Off (0 back):
    -- nil and why. An older DLL without it: nil and why.
    closet_sb_reads_the_text=function()
        local f=dll()
        local text,at='5=BS_05:0 8=- 10=- 11=-',0
        f.answer.coop_closet_sb=function()
            at=at+1
            if at>#text then at=0; return 1 end
            return 1+text:byte(at)
        end
        local M=f.load()
        eq(M.closet_sb(),'5=BS_05:0 8=- 10=- 11=-')
        text='none'
        eq(M.closet_sb(),'none','a second read: a new text')
        f.answer.coop_closet_sb=0
        local got,why=M.closet_sb()
        eq(got,nil) ok(why:find('is off',1,true),tostring(why))
        f=dll()
        f.missing.coop_closet_sb=true
        got,why=f.load().closet_sb()
        eq(got,nil) eq(why,'the native part has no coop_closet_sb (not exported)')
    end,
    -- M.pad_bits() gives X, L3, R3 and Back held as bits (1, 2, 4, 8) from coop_padbits' 16 arguments, M.pad_levels()
    -- the right stick's x and y (-1 to 1), the triggers (0 to 1) and the left stick's x and y (-1 to 1) from six
    -- coop_levels calls of 390, each answer saying which level it is. An older DLL without them: one log line, both
    -- nil.
    pad_bits_and_levels=function()
        local f=dll()
        local bits,levels,n=0,{1+32,1+65+32,1+130,1+195,1+260+32,1+325+32},0
        f.answer.coop_padbits=function() return 1+bits end
        f.answer.coop_levels=function() n=n+1; return levels[(n-1)%6+1] end
        local M=f.load()
        eq(M.pad_bits(),0,'nothing held')
        bits=5; eq(M.pad_bits(),5,'X and R3')
        bits=13; eq(M.pad_bits(),13,'X, R3 and Back')
        local rx,ry,lt,rt,lx,ly=M.pad_levels()
        ok(rx==0 and ry==0 and lt==0 and rt==0 and lx==0 and ly==0 and n==6,'at rest, in six calls')
        -- Out of order: each answer says which level it is.
        levels,n={1+130+64,1+195+16,1+325+64,1+64,1+65,1+260},0
        rx,ry,lt,rt,lx,ly=M.pad_levels()
        ok(rx==1 and ry==-1 and lt==1 and rt==0.25 and lx==-1 and ly==1,table.concat({rx,ry,lt,rt,lx,ly},' '))
        f=dll()
        f.missing.coop_padbits=true
        M=f.load()
        ok(M.pad_bits==nil and M.pad_levels==nil and M.held_keys~=nil)
        ok(f.logged('Native pad bits and levels unavailable: coop_padbits: not exported'),table.concat(f.said,'|'))
    end,
    -- M.held_keys() gives the bits of coop_keys' 1024 arguments (1 right mouse, 2 middle mouse, 4 Shift, 8 I, 16 J,
    -- 32 K, 64 L, 128 U, 256 O, 512 left mouse). An older DLL without it: one log line, nil, the pad's reads still
    -- load.
    held_keys=function()
        local f=dll()
        local bits=0
        f.answer.coop_keys=function() return 1+bits end
        local M=f.load()
        eq(M.held_keys(),0,'nothing held')
        bits=1+4+64; eq(M.held_keys(),69,'right mouse, Shift and L')
        bits=1023; eq(M.held_keys(),1023,'all ten: the left mouse too')
        f=dll()
        f.missing.coop_keys=true
        M=f.load()
        ok(M.held_keys==nil and M.pad_bits~=nil)
        ok(f.logged('Native held keys unavailable: coop_keys: not exported'),table.concat(f.said,'|'))
    end,
    -- M.nav_held() gives the bits of coop_nav's 16 arguments (1 up, 2 down, 4 left, 8 right). An older DLL without
    -- it: one log line, nil.
    nav_held=function()
        local f=dll()
        local bits=0
        f.answer.coop_nav=function() return 1+bits end
        local M=f.load()
        eq(M.nav_held(),0,'nothing held')
        bits=2; eq(M.nav_held(),2,'down held')
        bits=3; eq(M.nav_held(),3,'both')
        bits=12; eq(M.nav_held(),12,'left and right held (a slider repeat)')
        f=dll()
        f.missing.coop_nav=true
        M=f.load()
        ok(M.nav_held==nil and M.held_keys~=nil)
        ok(f.logged('Native menu keys unavailable: coop_nav: not exported'),table.concat(f.said,'|'))
    end,
    -- M.nav_presses() gives up and down from coop_navpress's 290 arguments (2 + up + 17 * down), nil while it answers
    -- 1 (not in front, no subclass). M.nav_presses_drop(): coop_navdrop forgets every press counted so far. An older
    -- DLL without them: one log line each, nil.
    nav_presses=function()
        local f=dll()
        f.answer.coop_navpress=2
        local M=f.load()
        local u,d=M.nav_presses()
        ok(u==0 and d==0,'no press')
        f.answer.coop_navpress=2+3+17*16
        u,d=M.nav_presses()
        ok(u==3 and d==16,'3 up, 16 down: '..tostring(u)..' '..tostring(d))
        f.answer.coop_navpress=1
        eq(M.nav_presses(),nil,'not in front: nil')
        M.nav_presses_drop()
        eq(f.calls[#f.calls],'coop_navdrop','dropped once')
        f=dll()
        f.missing.coop_navpress,f.missing.coop_navdrop=true,true
        M=f.load()
        ok(M.nav_presses==nil and M.nav_presses_drop==nil and M.nav_held~=nil,'no count without the exports')
        ok(f.logged('Native arrow presses unavailable: coop_navpress: not exported'),table.concat(f.said,'|'))
        ok(f.logged('Native arrow presses unavailable: coop_navdrop: not exported'),table.concat(f.said,'|'))
    end,
    -- M.left_clicks() gives the presses from coop_clicks's 18 arguments (2 + the presses), nil while it answers 1 (not
    -- in front, no subclass). An older DLL without it: one log line, nil.
    left_clicks=function()
        local f=dll()
        f.answer.coop_clicks=2
        local M=f.load()
        eq(M.left_clicks(),0,'no press')
        f.answer.coop_clicks=2+16; eq(M.left_clicks(),16,'16 presses')
        f.answer.coop_clicks=1; eq(M.left_clicks(),nil,'not in front: nil')
        f=dll()
        f.missing.coop_clicks=true
        M=f.load()
        ok(M.left_clicks==nil and M.nav_presses~=nil,'no count without the export')
        ok(f.logged('Native left clicks unavailable: coop_clicks: not exported'),table.concat(f.said,'|'))
    end,
    -- No DLL (the mod folder unknown): every export stays nil or answers nil and why.
    no_dll_no_exports=function()
        local f=dll()
        local M={log=function(m) f.said[#f.said+1]=m end}
        package.loaded['closet.native']=nil
        require('closet.native')(M)
        ok(M.pad_bits==nil and M.held_keys==nil and M.left_clicks==nil)
        local word,why=M.pause_hold(1)
        eq(word,nil) ok(why:find('mod folder unknown',1,true),tostring(why))
        eq(#f.calls,0)
    end,
})
