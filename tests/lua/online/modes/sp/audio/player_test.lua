-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/audio/player.lua with a fake engine: the asset paths of the helper's words, one voice at a time,
-- effects that overlap, a looping run track from intro to loop wave (the switch late by a frame starts the loop that
-- far in), the crossfade and stop with the faded components destroyed, volume, and a missing pak logged once.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Player=require('online.modes.sp.audio.player')
local LOOPS=require('online.modes.sp.audio.loops')

-- Paths.
local R='/Game/Sound/SBO/SurvivalProtocol/'
assert(Player.voice_path('pool\\wave_03')==R..'Voice/pool_wave_03.pool_wave_03')
assert(Player.voice_path('wave_07')==R..'Voice/voice_wave_07.voice_wave_07')
assert(Player.voice_path('..\\x')==nil and Player.sfx_path('a b')==nil)
assert(Player.sfx_path('tier_warn')==R..'Sfx/tier_warn.tier_warn')
local p=Player.music_paths('full\\d2_a',true)
assert(p.path=='/Game/Sound/World/BGM/SurvivalProtocol/SP_d2_a.SP_d2_a','the jukebox plays SP\'s music pak')
p=Player.music_paths('d1_a',true)
assert(p.intro==R..'Music/d1_a_intro.d1_a_intro' and p.loop==R..'Music/d1_a_loop.d1_a_loop' and p.start==2.35)
assert(Player.music_paths('win_a',false).path==R..'Music/win_a.win_a')
assert(LOOPS.TAIL>Player.SWITCH,'the intro holds more of the loop than the switch fades over')
for id,l in pairs(LOOPS.tracks) do assert(l.start>0 and l.length>0,id) end

local function fake(missing)
    local f={now=0,queue={},made={},logs={},assets={}}
    local e={}
    function e.asset(path) f.assets[#f.assets+1]=path; if missing and path:find(missing,1,true) then return nil end; return {path=path} end
    local function comp(w,kind,vol,fade,start)
        local c={wave=w.path,kind=kind,vol=vol,fade=fade,start=start,alive=true}
        f.made[#f.made+1]=c
        return c
    end
    function e.oneshot(w,vol) return comp(w,'oneshot',vol) end
    function e.spawn(w,vol,fade,start) return comp(w,'track',vol,fade,start) end
    function e.fade_out(c,fade) c.out=fade end
    function e.volume(c,v) c.vol=v end
    function e.stop(c) c.stopped=true end
    function e.destroy(c) c.alive=false; c.destroyed=true end
    function e.alive(c) return c.alive end
    function e.later(ms,fn) f.queue[#f.queue+1]={at=f.now+ms/1000,fn=fn} end
    function e.clock() return f.now end
    f.player=Player.new(e,function(m) f.logs[#f.logs+1]=m end)
    -- Runs the timers due by t, in time order.
    function f.run(t)
        while true do
            table.sort(f.queue,function(a,b) return a.at<b.at end)
            local q=f.queue[1]
            if not q or q.at>t then break end
            table.remove(f.queue,1)
            f.now=math.max(f.now,q.at)
            q.fn()
        end
        f.now=t
    end
    return f
end

-- Voice: one at a time. Effects overlap.
local f=fake()
assert(f.player.say('pool\\wave_03',0.45))
local v1=f.made[1]
assert(v1.kind=='oneshot' and v1.vol==0.45 and v1.wave==R..'Voice/pool_wave_03.pool_wave_03')
f.player.sfx('tier_warn',0.2); f.player.say('pool\\boss_01',0.45)
assert(v1.stopped,'a new line cuts the one playing')
assert(not f.made[2].stopped and f.made[2].kind=='oneshot','an effect is not cut by the voice')

-- A looping run track: intro, then the loop wave at the loop start, one frame late, started that far in. The loop
-- wave is loaded only at the switch.
f=fake()
assert(f.player.music('d1_a',true,2500,0.3))
for _,a in ipairs(f.assets) do assert(not a:find('_loop',1,true),'the loop wave waits for the switch') end
local intro=f.made[1]
assert(intro.kind=='track' and intro.wave:find('d1_a_intro') and intro.fade==2.5 and intro.start==0 and intro.vol==0.3)
f.run(2.349); assert(#f.made==1,'nothing before the loop start')
f.queue[1].at=2.366 -- The game thread runs the timer a frame late.
f.run(2.4)
local body=f.made[2]
assert(body and body.wave:find('d1_a_loop') and math.abs(body.start-0.016)<1e-9,'the loop starts as far in as the switch was late')
assert(body.fade==Player.SWITCH and intro.out==Player.SWITCH,'the intro fades out under the loop')
f.run(3); assert(intro.destroyed and body.alive)
-- Volume follows on the current track.
f.player.volume(0.12); assert(body.vol==0.12)
-- A new track crossfades: the old one fades over the new one's fade, then is destroyed.
f.player.music('win_a',false,800,0.3)
local win=f.made[3]
assert(body.out==0.8 and win.wave:find('Music/win_a.win_a',1,true) and win.fade==0.8)
f.run(3+0.8+0.2); assert(body.destroyed and win.alive)
f.player.stop(600); assert(win.out==0.6); f.run(5); assert(win.destroyed)

-- A track changed before its intro ends: the switch does nothing.
f=fake()
f.player.music('d2_a',true,1000,0.3); f.player.music('full\\d1_b',true,800,0.3)
f.run(10)
assert(#f.made==2 and f.made[2].wave:find('SP_d1_b',1,true),'no loop wave for a track that was replaced')

-- Early timer (a clock that runs slow): the switch waits until the loop start.
f=fake()
f.player.music('sub_b',true,1200,0.3)
f.queue[1].at=10 -- Fires 14.8 s early (start 24.82 s).
f.run(10); assert(#f.made==1 and #f.queue==1,'an early switch waits')
f.run(30); assert(#f.made==2 and f.made[2].start>=0)

-- The pak missing: silent, false, logged once per path; the jukebox still plays (other pak).
f=fake(R)
assert(f.player.say('pool\\wave_03')==false and f.player.say('pool\\wave_03')==false)
assert(f.player.music('d1_a',true,1000,0.3)==false and f.player.sfx('tier_warn')==false)
local n=0
for _,m in ipairs(f.logs) do if m:find('pool_wave_03',1,true) then n=n+1 end end
assert(n==1,'logged once: '..n)
assert(f.player.music('full\\d1_a',true,800,0.3)==true)
assert(f.player.music('../x',true,800,0.3)==false)

-- Prefetch loads a voice line ahead.
f=fake()
assert(f.player.prefetch('pool/wave_04') and f.assets[1]==R..'Voice/pool_wave_04.pool_wave_04' and #f.made==0)

-- An engine call that raises is logged; the player goes on.
f=fake()
local P2=Player.new({asset=function(p) return {path=p} end,oneshot=function() error('boom') end,alive=function() return false end,
    later=function() end,clock=function() return 0 end},function(m) f.logs[#f.logs+1]=m end)
assert(P2.say('wave_07')==false and f.logs[1]:find('boom'))
print('online/modes/sp/audio/player_test ok')
