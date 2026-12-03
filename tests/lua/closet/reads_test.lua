-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's native input reads (closet/reads.lua): reads shaped as main/boot.lua's (1024 and 390 arguments
-- through select), each frame on a fresh Lua thread as UE4SS's frame callback runs. The mod holds no coroutine
-- (tests/lua/online/partner/puppet_test.lua), so the reads run on that thread: an idle frame inside REST s of a read at
-- rest makes no native call and its stack does not grow (perf round 6: 11.3 KB a pass in run20). The reads that do not
-- consume are kept for the pass, the others never.
local run=dofile('tests/lua/closet/run.lua')
local Reads=require('closet.reads')

local zeros={}
for i=1,1024 do zeros[i]=0 end
local function sink(...) return select('#',...) end
-- main/boot.lua's shapes: the bits are how many arguments come back.
local function boot(calls)
    local B={}
    local function count(k) calls[k]=(calls[k] or 0)+1 end
    function B.pad_bits() count('pad_bits'); return sink(table.unpack(zeros,1,16))-16 end
    function B.held_keys() count('held_keys'); return sink(table.unpack(zeros,1,1024))-1024+4 end
    function B.nav_held() count('nav_held'); return sink(table.unpack(zeros,1,16))-16 end
    function B.pad_levels()
        count('pad_levels')
        local got={32,32,0,0,32,32}
        for _=1,6 do got[1]=sink(table.unpack(zeros,1,390))-358 end
        return (got[1]-32)/32,(got[2]-32)/32,got[3]/64,got[4]/64,(got[5]-32)/32,(got[6]-32)/32
    end
    function B.mouse_wheel() count('mouse_wheel'); return sink(table.unpack(zeros,1,130))-130 end
    B.wheel_reads={held=function() count('dpad_held'); return sink(0,0,0,0)-4 end}
    return B
end

-- One idle frame's reads, as the page and the camera make them: each read twice.
local function frame(r)
    for _=1,2 do
        r.pad_bits(); r.dpad_held(); r.held_keys(); r.nav_held(); r.pad_levels(); r.mouse_wheel()
    end
end
-- KB the frame's own reads allocate on a fresh thread (the collector stopped; a collector cycle shrinks the kept
-- coroutine's stack, so the first frame after one grows it again).
local function fresh_kb(f)
    collectgarbage('stop')
    local kb
    coroutine.wrap(function()
        local before=collectgarbage('count')
        f()
        kb=collectgarbage('count')-before
    end)()
    collectgarbage('restart')
    return kb
end

local tests={
    -- The mod may hold no coroutine (puppet_test): an idle frame inside REST s of a read at rest calls no native read,
    -- so its fresh thread does not grow; the first frame after REST s reads (and grows) again.
    an_idle_frame_inside_rest_s_does_not_grow=function()
        local calls,n,now,said={},1,0,{}
        local B=boot(calls)
        B.held_keys=function() calls.held_keys=(calls.held_keys or 0)+1; return sink(table.unpack(zeros,1,1024))-1024 end
        local r=Reads.new({M=B,pass=function() return n end,clock=function() return now end,
            log=function(m) said[#said+1]=m end})
        local first=fresh_kb(function() frame(r) end)
        ok(first>4,('the first frame reads on its own thread: %.2f KB'):format(first))
        local worst=0
        for p=2,3 do
            n=p; now=now+0.009
            worst=math.max(worst,fresh_kb(function() frame(r) end))
        end
        -- The pad bits, the menu keys and the D-pad (16, 16 and 4 arguments) read at each pass since the L3 fix: on
        -- this test's fresh thread they grow its small stack about 1 KB. The held keys (1024) and the levels (390
        -- six times) are not read inside REST s.
        ok(worst<2,('an idle frame inside REST s allocated %.2f KB'):format(worst))
        eq(calls.pad_levels,1,'pad levels at rest: kept inside REST s')
        eq(calls.held_keys,1,'held keys at rest: kept inside REST s')
        eq(calls.pad_bits,3,'pad bits: read at each pass (a tap shorter than REST s is seen)')
        eq(said[1],"closet reads: held keys at rest kept 0.10 s, read on the frame's thread (no coroutine in the"
            ..' mod)')
        n=4; now=now+Reads.REST; frame(r)
        eq(calls.held_keys,2,'read again after REST s')
    end,
    -- Run of 68a56f21: an L3 click opened no Camera/Lighting. The pad bits at rest were kept REST s, so a press and
    -- its release inside that time fell between two reads. The pad bits, the menu keys and the D-pad read each pass.
    a_pad_button_tap_shorter_than_rest_is_seen=function()
        local n,now,bits={},0,0
        n=1
        local calls={}
        local B=boot(calls)
        B.pad_bits=function() calls.pad_bits=(calls.pad_bits or 0)+1; return bits end
        B.nav_held=function() calls.nav_held=(calls.nav_held or 0)+1; return bits end
        B.wheel_reads={held=function() calls.dpad_held=(calls.dpad_held or 0)+1; return bits end}
        local r=Reads.new({M=B,pass=function() return n end,clock=function() return now end})
        eq(r.pad_bits(),0) eq(r.nav_held(),0) eq(r.dpad_held(),0)
        n=2; now=now+0.016; bits=2 -- L3 down for this pass only.
        eq(r.pad_bits(),2,'the L3 tap is seen') eq(r.nav_held(),2,'a menu key tap is seen')
        eq(r.dpad_held(),2,'a D-pad tap is seen')
        n=3; now=now+0.016; bits=0
        eq(r.pad_bits(),0,'its release is seen')
    end,
    a_held_key_reads_each_pass=function()
        local calls,n,now={},1,0
        local r=Reads.new({M=boot(calls),pass=function() return n end,clock=function() return now end})
        eq(r.held_keys(),4,'a held key')
        for p=2,4 do n=p; now=now+0.009; r.held_keys() end
        eq(calls.held_keys,4,'off rest: each pass reads')
    end,
    reads_that_do_not_consume_are_kept_for_the_pass=function()
        local calls,n={},1
        local r=Reads.new({M=boot(calls),pass=function() return n end})
        frame(r)
        eq(calls.pad_bits,1,'pad bits once a pass')
        eq(calls.held_keys,1,'held keys once a pass')
        eq(calls.nav_held,1,'menu keys once a pass')
        eq(calls.dpad_held,1,'D-pad once a pass')
        eq(calls.pad_levels,1,'levels once a pass')
        eq(calls.mouse_wheel,1,'the wheel at rest: one read inside REST s')
        n=2; frame(r)
        eq(calls.held_keys,2,'read again in the next pass')
    end,
    -- The wheel and the arrow presses consume: a read that found nothing waits REST s (the native part counts what
    -- comes meanwhile); a read that found some reads again at the next call; nil (not in front) is never kept. The
    -- left clicks read at each call (page.lua's B40 front check).
    consuming_reads_wait_rest_s_after_nothing=function()
        local now,wheel,u,d,front=0,0,0,0,true
        local calls={wheel=0,presses=0,clicks=0}
        local B={mouse_wheel=function() calls.wheel=calls.wheel+1; return wheel end,
            nav_presses=function() calls.presses=calls.presses+1; if front then return u,d end end,
            left_clicks=function() calls.clicks=calls.clicks+1; return 0 end}
        local r=Reads.new({M=B,pass=function() return nil end,clock=function() return now end})
        eq(r.mouse_wheel(),0) eq(r.mouse_wheel(),0,'kept: nothing')
        eq(calls.wheel,1,'the wheel at rest: one read inside REST s')
        now=now+Reads.REST; wheel=2
        eq(r.mouse_wheel(),2,'the notches counted meanwhile come at the next read')
        eq(r.mouse_wheel(),2) eq(calls.wheel,3,'notches: each call reads')
        local a,b=r.nav_presses(); eq(a,0) eq(b,0)
        a,b=r.nav_presses(); eq(a,0) eq(b,0)
        eq(calls.presses,1,'no presses: one read inside REST s')
        now=now+Reads.REST; u,d=1,0
        a,b=r.nav_presses(); eq(a,1) eq(b,0)
        front=false
        eq(r.nav_presses(),nil,'not in front: nil') eq(r.nav_presses(),nil)
        eq(calls.presses,4,'nil is never kept')
        r.left_clicks(); r.left_clicks()
        eq(calls.clicks,2,'the left clicks: each call reads')
    end,
    outside_a_pass_each_call_reads=function()
        local calls={}
        local r=Reads.new({M=boot(calls),pass=function() return nil end})
        r.held_keys(); r.held_keys(); r.pad_levels(); r.pad_levels()
        eq(calls.held_keys,2,'no pass: no keep')
        eq(calls.pad_levels,2,'no pass: no keep')
    end,
    values_and_missing_reads=function()
        local r=Reads.new({M=boot({}),pass=function() return 1 end})
        eq(r.held_keys(),4,'the read value comes back')
        local x,y,lt,rt,lx,ly=r.pad_levels()
        eq(x,0,'six levels come back')
        eq(y,0,'second level'); eq(lt,0,'trigger'); eq(rt,0,'trigger'); eq(lx,0,'left x'); eq(ly,0,'left y')
        local none=Reads.new({M={},pass=function() return 1 end})
        eq(none.held_keys(),nil,'no native read: nil')
        eq(none.pad_levels(),nil,'no native levels: nil')
        eq(none.nav_presses(),nil,'no arrow presses: nil')
    end,
    -- Perf round 11 (run31: f_reads 0.4 KB a pass idle): levels all at rest stay kept REST s across passes (boot's
    -- read makes a table each time); a level off rest reads each pass.
    levels_at_rest_are_kept_rest_s_across_passes=function()
        local calls,n,now,said={},1,0,{}
        local B=boot(calls)
        local r=Reads.new({M=B,pass=function() return n end,clock=function() return now end,
            log=function(m) said[#said+1]=m end})
        r.pad_levels()
        for p=2,4 do n=p; now=now+0.009; r.pad_levels() end
        eq(calls.pad_levels,1,'at rest: kept inside REST s')
        eq(said[1],'closet reads: pad levels at rest kept 0.10 s (perf round 11)')
        n=5; now=now+Reads.REST; r.pad_levels()
        eq(calls.pad_levels,2,'read again after REST s')
        local lv=B.pad_levels
        B.pad_levels=function() local a=lv(); return a,0.5,0,0,0,0 end
        n=6; now=now+Reads.REST; r.pad_levels()
        n=7; now=now+0.009; local _,y=r.pad_levels()
        eq(calls.pad_levels,4,'off rest: each pass reads') eq(y,0.5)
    end,
    -- Perf round 13 (run32: f_reads 0.3 KB a pass idle): a stick or trigger that drifts a level or two off rest (each
    -- level under Reads.DRIFT, below every reader's dead zone) is kept REST s as at rest; the values read come back.
    levels_that_drift_near_rest_are_kept_rest_s=function()
        local calls,n,now,said={},1,0,{}
        local B=boot(calls)
        local lv=B.pad_levels
        B.pad_levels=function() lv(); return 1/32,-2/32,1/64,0,0,1/32 end
        local r=Reads.new({M=B,pass=function() return n end,clock=function() return now end,
            log=function(m) said[#said+1]=m end})
        local x,y=r.pad_levels()
        for p=2,4 do n=p; now=now+0.009; r.pad_levels() end
        eq(calls.pad_levels,1,'a drift: kept inside REST s') eq(x,1/32) eq(y,-2/32)
        eq(said[#said],('closet reads: pad levels within %.2f of rest kept %.2f s (perf round 13)'):format(Reads.DRIFT,
            Reads.REST))
        B.pad_levels=function() lv(); return Reads.DRIFT+0.05,0,0,0,0,0 end
        n=5; now=now+Reads.REST; r.pad_levels()
        n=6; now=now+0.009; r.pad_levels()
        eq(calls.pad_levels,3,'past the drift: each pass reads')
    end,
    a_read_that_raises_gives_its_error_and_the_next_call_works=function()
        local bad=true
        local B={held_keys=function() if bad then error('dll gone') end return 7 end}
        local r=Reads.new({M=B,pass=function() return nil end})
        local good,why=pcall(r.held_keys)
        ok(not good and tostring(why):find('dll gone'),'the error reaches the caller')
        bad=false
        eq(r.held_keys(),7,'the next call reads again')
    end,
}
run('reads_test',tests)
