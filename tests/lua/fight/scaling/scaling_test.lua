-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/scaling/scaling.lua over a fake party, pair and ask: the formula against the design's table (6.6), the line it
-- sends, n changed only at a wave start in an SP run, at each change in the open world, scaling off at one player, a
-- refused ask tried again, nothing after coop off.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Scaling=require('fight.scaling.scaling')

local function near(a,b) return math.abs(a-b)<1e-9 end

-- scale_formula: 1 + (setting - 1) x (n - 1), the design's table for n = 1 to 4.
local TABLE={
    {1.00,1.00,1.00,1.0},
    {1.35,1.15,1.10,2.0},
    {1.70,1.30,1.20,3.0},
    {2.05,1.45,1.30,4.0},
}
for n=1,4 do
    local row=TABLE[n]
    assert(near(Scaling.scale(1.35,n),row[1]),'hp n='..n)
    assert(near(Scaling.scale(1.15,n),row[2]),'balance n='..n)
    assert(near(Scaling.scale(1.10,n),row[3]),'damage n='..n)
    assert(near(Scaling.scale(2.0,n),row[4]),'boss n='..n)
end

-- A fake world: f.n players, f.run in an SP run, f.seq SP's wave seq (nil: no wave file), f.pair the open world's
-- linked pair, f.party false: online.modes.sp off (its view answers nil).
local function world(settings)
    local f={n=1,run=false,seq=nil,pair=false,party=true,asked={},refuse=nil,off=false}
    local party={n=function() return f.n end,in_run=function() return f.run end,
        wave=function() return f.seq and {run='r1',wave=f.seq,seq=f.seq,state='run',down=false} or nil end}
    f.s=Scaling.new({
        settings=settings or {enemy_hp_scale=1.35,enemy_balance_scale=1.15,enemy_damage_scale=1.10,boss_hp_scale=2.0},
        party=function() if f.party then return party end end,
        pair=function() return f.pair end,
        ask=function(line)
            if f.refuse then return false,f.refuse end
            f.asked[#f.asked+1]=line
            return true
        end,
        off=function() return f.off end,
        status=function() return f.status end,
        log=function() end,
    })
    return f
end
local function last(f) return f.asked[#f.asked] end

-- The line at n = 3: the four scales of the table's row 3.
do
    local f=world()
    f.n=3
    f.s.tick()
    assert(last(f)=='scaling set 3 1.7 1.3 1.2 3',tostring(last(f)))
end

-- enemy_damage_scale missing (before fight.enemies adds it): 1.10.
do
    local f=world({enemy_hp_scale=1.35,enemy_balance_scale=1.15,boss_hp_scale=2.0})
    f.n=2
    f.s.tick()
    assert(last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
end

-- off_at_one_player: at 1 the native part stays off (it starts off: no ask); 2 asks a set; back to 1 asks off. No
-- change: no ask.
do
    local f=world()
    assert(f.s.on()==false,'on before a tick')
    f.s.tick()
    assert(#f.asked==0,tostring(last(f)))
    assert(f.s.on()==false,'on at 1 player')
    f.n=2
    f.s.tick()
    assert(#f.asked==1 and last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
    assert(f.s.on()==true,'not on after scaling set')
    f.s.tick()
    assert(#f.asked==1,'asked again with no change')
    f.n=1
    f.s.tick()
    assert(#f.asked==2 and last(f)=='scaling off',tostring(last(f)))
    assert(f.s.on()==false,'on after scaling off')
end

-- A Lua load while the native part is still on from the load before: at 1 player it asks off once.
do
    local f=world()
    f.status='scaling=on n=2 seen=1 raised=1 why=none'
    f.s.tick()
    assert(#f.asked==1 and last(f)=='scaling off',tostring(last(f)))
    f.s.tick()
    assert(#f.asked==1)
end

-- The open world without online.modes.sp: n is 2 while the pair is linked, else 1.
do
    local f=world()
    f.party=false
    f.s.tick()
    assert(#f.asked==0 and f.s.n()==1)
    f.pair=true
    f.s.tick()
    assert(last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
    assert(f.s.n()==2)
end

-- n_applies_from_next_wave: in an SP run, the n at the run's start holds until SP's wave seq rises.
do
    local f=world()
    f.run,f.seq=true,1
    f.s.tick()
    assert(#f.asked==0 and f.s.n()==1)
    f.n=2 -- A joiner: wave 1 goes on at 1.
    f.s.tick()
    assert(#f.asked==0 and f.s.n()==1,'n moved inside a wave')
    f.seq=2 -- The next wave starts.
    f.s.tick()
    assert(#f.asked==1 and last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
    f.n=1 -- A leaver: the raise holds to the end of wave 2.
    f.s.tick()
    assert(#f.asked==1 and f.s.n()==2)
    f.seq=nil -- The wave file is gone for a moment: no change.
    f.s.tick()
    assert(#f.asked==1 and f.s.n()==2)
    f.seq=3
    f.s.tick()
    assert(#f.asked==2 and last(f)=='scaling off')
    -- The run ends: the open world's n at once.
    f.n,f.run,f.seq=2,false,nil
    f.s.tick()
    assert(#f.asked==3 and last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
end

-- A run that starts with 2 players scales its first wave.
do
    local f=world()
    f.n,f.run,f.seq=2,true,1
    f.s.tick()
    assert(last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
end

-- A refused ask is asked again at the next tick.
do
    local f=world()
    f.n=2
    f.refuse='the native tick is unavailable'
    f.s.tick()
    assert(#f.asked==0)
    f.refuse=nil
    f.s.tick()
    assert(#f.asked==1 and last(f)=='scaling set 2 1.35 1.15 1.1 2')
end

-- After coop off: no ask.
do
    local f=world()
    f.n,f.off=2,true
    f.s.tick()
    assert(#f.asked==0)
end

-- guest_uses_host_values: a guest's line ignores her own settings. It takes the host's four values from mode word
-- scale (the newest good line), the defaults until one comes. The host sends his own on that word while the pair is
-- linked: at once, at a change and again every 5 s.
do
    local f=world()
    local sent,inbox,mode,t={},{},'guest',0
    f.s=Scaling.new({settings={enemy_hp_scale=2.0,enemy_balance_scale=2.0,enemy_damage_scale=2.0,boss_hp_scale=4.0},
        party=function() return nil end,pair=function() return f.pair end,
        ask=function(line) f.asked[#f.asked+1]=line return true end,
        off=function() return false end,status=function() return nil end,log=function() end,
        mode=function() return mode end,
        send=function(text) sent[#sent+1]=text return true end,
        take=function() local l=inbox; inbox={} return l end,
        clock=function() return t end})
    f.pair=true
    f.s.tick()
    assert(last(f)=='scaling set 2 1.35 1.15 1.1 2',tostring(last(f)))
    assert(#sent==0,'A guest sends no values')
    inbox={{from='1',text='1.5 1.2 1.3 3'},{from='1',text='9 1 1 1'},{from='1',text='x'}}
    f.s.tick()
    assert(last(f)=='scaling set 2 1.5 1.2 1.3 3',tostring(last(f)))
    -- guest_uses_host_n: a fifth number is the host's n. The guest uses it while linked. A bad n drops the whole line.
    -- A 4-number line (an older host) keeps her own n.
    inbox={{from='1',text='1.5 1.2 1.3 3 3'},{from='1',text='1.5 1.2 1.3 3 5'},{from='1',text='1.5 1.2 1.3 3 2.5'}}
    f.s.tick()
    assert(last(f)=='scaling set 3 2 1.4 1.6 5',tostring(last(f)))
    f.pair=false; f.s.tick(); assert(last(f)=='scaling off','Her own n once no one is linked')
    f.pair=true
    inbox={{from='1',text='1.5 1.2 1.3 3'}}
    f.s.tick()
    assert(last(f)=='scaling set 2 1.5 1.2 1.3 3',tostring(last(f)))
    -- The host: his own values and his n, sent while the pair is linked.
    mode='host'
    f.s.tick()
    assert(last(f)=='scaling set 2 2 2 2 4' and sent[1]=='2 2 2 4 2' and #sent==1,tostring(sent[1]))
    t=4.9; f.s.tick(); assert(#sent==1,'Not again before 5 s')
    t=5; f.s.tick(); assert(#sent==2,'Again after 5 s')
    f.pair=false; t=20; f.s.tick(); assert(#sent==2,'Not while no one is linked')
end

-- The status line: the native part's scaling= line, else what Lua wants.
do
    local f=world()
    f.n=2
    f.s.tick()
    f.status='fight=off\nscaling=on n=2 seen=4 raised=3 why=none\nraid=off'
    local line=f.s.line()
    assert(line:find('scaling=on n=2',1,true) and line:find('raised=3',1,true),line)
    f.status=nil
    line=f.s.line()
    assert(line:find('scaling set 2',1,true),line)
end

print('scaling_test ok')
