-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/run/run.lua: coop sp start <tier> and coop sp back over a fake native part, a fake economy and a
-- fake clock. Refusals ask and write nothing. SP's request is written right before sprun start, after the way out of
-- SBO Xion. It goes after a refusal, a result or the game leaving the run. The economy ticks only with no trip on. A
-- Lua load mid-run takes the trip up from the sprun line and the request on disk.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={} -- core/enemy.lua's parse needs no game; its file requires UE4SS's helpers.
local Run=require('online.modes.sp.run.run')

local SLOT='mod=x steamid=7656\nslot=coop index=2\n'
local XION={map='/game/sbo_world/xion_p',at={X=0,Y=0,Z=0}}
-- coop-status.txt with an sprun line: the fields of t over a line asked nothing yet.
local function st(t)
    local kv={verb='start',asks=0,why='none',tier='-',saved='0',start='-',arrived='0',back='-',returned='0',left='0'}
    for k,v in pairs(t) do kv[k]=v end
    return SLOT..string.format('sprun=%s asks=%d why=%s tier=%s saved=%s start=%s arrived=%s back=%s returned=%s '
        ..'left=%s ended=none newest=2 slot=2 held=0\n',kv.verb,kv.asks,kv.why,kv.tier,kv.saved,kv.start,kv.arrived,
        kv.back,kv.returned,kv.left)
end
-- The fake runtime and economy. f.events: what was asked of the native part and what the request file went through,
-- in order. f.request: the request on disk. f.result: sbo-result.txt's run and ended. f.stuck: removals that fail.
local function fake()
    local f={status=SLOT..'sprun=off\n',events={},party={},logs={},now=0,ticks=0,n=0,slot=true,mode='none',off=false}
    f.tiers={{tier=1,open=true,stage='Stage_a',name='One'},{tier=2,open=true,stage='Stage_b',name='Two'},
        {tier=3,open=false,stage='Stage_c',name='Three'}}
    local function event(e) f.events[#f.events+1]=e end
    f.economy={
        tiers=function()
            if f.notiers then return nil,f.notiers end
            return f.tiers
        end,
        check=function()
            if f.refuse then return false,f.refuse end
            return true
        end,
        run_id=function()
            if f.noid then return nil,f.noid end
            f.n=f.n+1
            return 'run'..f.n
        end,
        request=function(tier,role,kind,run)
            if f.refuse then return false,f.refuse end
            f.request={run=run,tier=tier,role=role,kind=kind}
            event('request '..tier..' '..role..(kind and ' '..kind or ''))
            return true,run
        end,
        unrequest=function()
            if f.stuck and f.stuck>0 then
                f.stuck=f.stuck-1
                return false,'coop-sp-request.txt not removed: denied'
            end
            if f.request then event('unrequest') end
            f.request=nil
            return true
        end,
        requested=function() return f.request end,
        ended=function(run) return f.result and f.result.run==run and f.result.ended or nil end,
        tick=function() f.ticks=f.ticks+1 end,
    }
    f.run=Run.new({status=function() return f.status end,
        ask=function(line)
            if f.noask then return false,'no link' end
            if line:find('^sprun party ') then f.party[#f.party+1]=line return true end -- f.party, out of f.events
            event('ask '..line)
            return true
        end,
        slot=function(what)
            if f.slot then return true end
            return false,what..' runs only on a co-op save'
        end,
        mode=function() return f.mode end,off=function() return f.off end,me=function() return f.me end,
        economy=f.economy,log=function(m) f.logs[#f.logs+1]=m end,clock=function() return f.now end})
    return f
end
local function events(f,...)
    local want={...}
    assert(#f.events==#want,table.concat(f.events,', '))
    for i,e in ipairs(want) do assert(f.events[i]==e,table.concat(f.events,', ')) end
end
local function phase(f) return f.run.state().phase end
local f,ok,why

-- refusals: nothing asked of the native part, nothing written
f=fake()
f.run.tick()
local function refused(pattern,...)
    ok,why=f.run.start(...)
    assert(ok==false and type(why)=='string' and why:find(pattern,1,true),tostring(why))
    events(f)
    assert(phase(f)=='idle')
end
for _,bad in ipairs({0,7,1.5,'x'}) do refused('whole number from 1 to 6',bad) end
refused('whole number from 1 to 6',nil)
f.off=true refused('coop is off',1) f.off=false
f.slot=false refused('runs only on a co-op save',1) f.slot=true
f.mode=nil refused('Steam link is not ready',1)
f.mode='host' refused('solo only',1)
f.mode='none' refused('host of an online session',1,'host')
refused('guest of an online session',1,'guest')
refused('the role is solo, host or guest',1,'boss')
f.notiers='this Survival Protocol has no SBO mode: update it' refused('no SBO mode',1) f.notiers=nil
refused('no tier 4',4)
refused('tier 3 (Three) is locked',3)
f.status=SLOT refused('no sprun line',1)
f.status=SLOT..'sprun=fault asks=3 where=run_game x\n' refused('stopped by a fault',1)
f.status=SLOT..'sprun=off\n'
f.refuse='an SBO lobby session is still open: quit to the title to restore the co-op save'
refused('SBO lobby session',1)
f.me=XION refused('SBO lobby session',1) f.me=nil -- before EVE leaves SBO Xion
f.refuse=nil
f.status=st({asks=4,start='1'}) refused('under way',1) -- the native part has a run this Lua load lost
f.status=st({asks=4,verb='back',start='1',back='1'}) refused('under way',1)
f.status=SLOT..'sprun=off\n'
-- a guest skips the lock: SP decides at its start
f.mode='guest'
ok,why=f.run.start(3,'guest')
assert(ok,why)
events(f,'request 3 guest','ask sprun start 3 Stage_c')

-- a start from the co-op world: the request, then sprun start; the economy waits while the trip is on
f=fake()
f.run.tick()
assert(f.ticks==1)
ok,why=f.run.start(2)
assert(ok and why:find('tier 2',1,true),why)
events(f,'request 2 solo','ask sprun start 2 Stage_b')
assert(phase(f)=='start' and f.run.state().run=='run1' and f.run.state().tier==2)
ok,why=f.run.start(1)
assert(not ok and why:find('under way',1,true),why)
ok,why=f.run.back()
assert(not ok and why:find('wait',1,true),why)
f.now=30 f.run.tick() -- SB's save is still written: no answer yet
assert(phase(f)=='start' and f.ticks==1)
f.status=st({asks=1,tier='2',saved='1',start='1'})
f.run.tick()
assert(phase(f)=='run' and f.ticks==1)
f.result={run='old',ended='clear'} f.run.tick() -- another run's result
f.now=40 f.run.tick()
events(f,'request 2 solo','ask sprun start 2 Stage_b')
f.status=st({asks=1,tier='2',saved='1',start='1',arrived='1'})
f.result={run='run1',ended='clear'}
f.run.tick() -- SP's result: the request goes, the way back 3 s later
events(f,'request 2 solo','ask sprun start 2 Stage_b','unrequest')
f.now=42.9 f.run.tick()
assert(#f.events==3 and phase(f)=='run')
f.now=43 f.run.tick()
events(f,'request 2 solo','ask sprun start 2 Stage_b','unrequest','ask sprun back')
assert(phase(f)=='back' and f.ticks==1)
-- refused while the death screen or the result screen runs: asked again 2 s later, until it is taken
f.status=st({asks=2,verb='back',why='exiting',start='1',arrived='1'})
f.run.tick()
f.now=44.9 f.run.tick()
assert(#f.events==4)
f.now=45 f.run.tick()
events(f,'request 2 solo','ask sprun start 2 Stage_b','unrequest','ask sprun back','ask sprun back')
f.status=st({asks=3,verb='back',why='none',start='1',arrived='1',back='1'})
f.run.tick()
f.now=100 f.run.tick()
assert(phase(f)=='back' and f.ticks==1)
f.status=st({asks=3,verb='back',why='none',start='1',arrived='1',back='1',returned='1'})
f.run.tick() -- EVE is back on the co-op save: the economy pays now
assert(phase(f)=='idle' and f.run.state().why==nil and f.ticks==2,f.ticks)
assert(#f.events==5)

-- the native part refuses the start: the request goes, its removal tried again until it is done
f=fake()
f.run.tick()
assert(f.run.start(1))
f.stuck=2
f.status=st({asks=1,why='newest'})
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('newest',1,true) and f.request~=nil)
f.run.tick() assert(f.request~=nil)
f.run.tick() assert(f.request==nil)
events(f,'request 1 solo','ask sprun start 1 Stage_a','unrequest')
-- no answer within Run.SAVE seconds: the request goes
f=fake()
f.run.tick()
assert(f.run.start(1))
f.now=Run.SAVE f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('no answer',1,true) and f.request==nil)
-- the ask itself fails: the request goes
f=fake()
f.run.tick()
f.noask=true
ok,why=f.run.start(1)
assert(not ok and why:find('no link',1,true) and phase(f)=='idle',why)
f.run.tick()
events(f,'request 1 solo','unrequest')

-- the game leaves the run on its own: the request goes, no way back is asked
f=fake()
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,start='1'})
f.run.tick()
f.status=st({asks=1,start='1',left='1'})
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('left the run',1,true))
events(f,'request 1 solo','ask sprun start 1 Stage_a','unrequest')
-- the native part faults mid-run
f=fake()
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,start='1'})
f.run.tick()
f.status=SLOT..'sprun=fault asks=1 where=run_game x\n'
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('fault',1,true))

-- coop sp back during the run, before SP's result: asked at once, the request goes
f=fake()
f.run.tick()
ok,why=f.run.back()
assert(not ok and why:find('no Survival Protocol run',1,true),why)
assert(f.run.start(1))
f.status=st({asks=1,start='1',arrived='1'})
f.run.tick()
ok,why=f.run.back()
assert(ok,why)
f.run.tick()
events(f,'request 1 solo','ask sprun start 1 Stage_a','ask sprun back','unrequest')
ok,why=f.run.back()
assert(ok and why:find('on the way back',1,true),why)
assert(#f.events==4)
-- a refusal that will not pass: the trip ends, nothing asked again
f.status=st({asks=2,verb='back',why='stuck',start='1',back='0'})
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('quit to the title without saving',1,true))
f.now=10 f.run.tick()
assert(#f.events==4)
-- SB's reload never ends: given up after Run.RETURN seconds and not taken up again by the tick
f=fake()
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,start='1'})
f.run.tick()
assert(f.run.back())
f.status=st({asks=2,verb='back',start='1',back='1'})
f.run.tick()
f.now=Run.RETURN-1 f.run.tick()
assert(phase(f)=='back')
f.now=Run.RETURN f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('did not end',1,true))
f.run.tick()
assert(phase(f)=='idle')
assert(f.run.back()) -- coop sp back takes it up again
assert(phase(f)=='back')
-- the reload ends on the title
f.status=st({asks=2,verb='back',start='1',back='1',left='1'})
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('load the co-op save',1,true))

-- from SBO Xion: the way out first, then the request and sprun start once EVE is back on the co-op save
f=fake()
f.me=XION
f.run.tick()
ok,why=f.run.start(1)
assert(ok and why:find('SBO Xion',1,true),why)
events(f,'ask sprun back')
assert(phase(f)=='xion' and f.request==nil)
f.status=st({asks=1,verb='back',back='1'})
f.run.tick()
f.now=20 f.run.tick()
events(f,'ask sprun back')
f.status=st({asks=1,verb='back',back='1',returned='1'})
f.me=nil
f.run.tick()
-- Back on the co-op save: the start waits Run.SETTLE s for SB's arrival (a start on the arrival's frame crashed SB).
events(f,'ask sprun back')
f.now=20+Run.SETTLE-0.25 f.run.tick()
events(f,'ask sprun back')
f.now=20+Run.SETTLE f.run.tick()
events(f,'ask sprun back','request 1 solo','ask sprun start 1 Stage_a')
assert(phase(f)=='start')
-- the way out refused: nothing written
f=fake()
f.me=XION
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,verb='back',why='photo'})
f.run.tick()
assert(phase(f)=='idle' and f.run.state().why:find('photo',1,true))
events(f,'ask sprun back')
-- the way out ends on the title: nothing written
f=fake()
f.me=XION
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,verb='back',back='1'})
f.run.tick()
f.status=st({asks=1,verb='back',back='1',left='1'})
f.run.tick()
assert(phase(f)=='idle')
events(f,'ask sprun back')

-- a Lua load mid-run: the run taken up from the sprun line, its id from the request on disk, which stays
f=fake()
f.status=st({asks=5,tier='2',start='1',arrived='1'})
f.request={run='runX',tier=2,role='solo'}
f.run.tick()
assert(phase(f)=='run' and f.run.state().run=='runX' and f.run.state().tier==2 and f.request~=nil and f.ticks==0)
f.result={run='runX',ended='fail'}
f.run.tick()
f.now=3 f.run.tick()
events(f,'unrequest','ask sprun back')
-- a raid trip taken up keeps its kind: once it ends, left() is true for world.raids
f=fake()
f.status=st({asks=5,tier='2',start='1',arrived='1'})
f.request={run='runR',tier=2,role='solo',kind='raid'}
f.run.tick()
assert(phase(f)=='run' and not f.run.left())
f.status=st({asks=5,tier='2',start='1',arrived='1',left='1'})
f.run.tick()
assert(phase(f)=='idle' and f.run.left())
-- a run taken up with no request on disk (gone after SP's result or a lost start): back after 3 s
f=fake()
f.status=st({asks=5,start='1'})
f.run.tick()
assert(phase(f)=='run')
f.now=3 f.run.tick()
events(f,'ask sprun back')
-- a way back taken up: watched to its end; a request left on disk goes
f=fake()
f.status=st({asks=6,verb='back',start='1',back='1'})
f.request={run='runY',tier=1,role='solo'}
f.run.tick()
assert(phase(f)=='back' and f.request==nil)
f.status=st({asks=6,verb='back',start='1',back='1',returned='1'})
f.run.tick()
assert(phase(f)=='idle' and f.ticks==1)
-- no trip on: a request left by a crash goes at the first tick, so it never arms a later map load
f=fake()
f.request={run='runZ',tier=1,role='solo'}
f.run.tick()
assert(phase(f)=='idle' and f.request==nil and f.ticks==1)
events(f,'unrequest')
-- trips that ended: a finished way back, a game that left, a stuck reload, a start refused
for _,s in ipairs({st({asks=3,verb='back',start='1',back='1',returned='1'}),st({asks=3,start='1',left='1'}),
    st({asks=3,verb='back',why='stuck',start='1',back='0'}),st({asks=3,why='newest'})}) do
    f=fake()
    f.status=s
    f.run.tick()
    assert(phase(f)=='idle',s)
end

-- kind raid: start returns the run id, passed with kind to the request; the same id from SBO Xion, written later
f=fake()
f.run.tick()
local id
ok,why,id=f.run.start(2,'solo','raid')
assert(ok and id=='run1' and f.request.run=='run1' and f.request.kind=='raid',tostring(id))
events(f,'request 2 solo raid','ask sprun start 2 Stage_b')
f=fake()
f.me=XION
f.run.tick()
ok,why,id=f.run.start(1,'solo','raid')
assert(ok and id=='run1' and f.request==nil and f.run.state().run=='run1',tostring(id))
f.status=st({asks=1,verb='back',back='1',returned='1'})
f.me=nil
f.run.tick() -- the answer to sprun back
f.run.tick() -- back on the co-op save: the start waits Run.SETTLE s
assert(f.request==nil)
f.now=Run.SETTLE f.run.tick()
events(f,'ask sprun back','request 1 solo raid','ask sprun start 1 Stage_a')
assert(f.request.run=='run1' and f.run.state().run=='run1')
-- a start with no kind returns its run id too; a bad kind or no run id refuses, nothing asked
f=fake()
f.run.tick()
ok,why,id=f.run.start(1)
assert(ok and id=='run1' and f.request.kind==nil)
f=fake()
f.run.tick()
refused('the kind is raid or none',1,'solo','boss')
f.noid='Beta Seeds are paid and spent on a co-op save only'
refused('co-op save only',1,'solo','raid')
-- leave (world.raids' way out of SBO Xion): sprun back, no request, no start; left() true only Run.SETTLE s after
-- returned=1. Outside SBO Xion nothing is asked and left() is true at once.
f=fake()
f.me=XION
f.run.tick()
ok,why=f.run.leave()
assert(ok and why:find('leaves SBO Xion',1,true) and phase(f)=='xion' and not f.run.left(),why)
ok,why=f.run.start(1)
assert(not ok and why:find('under way',1,true),why)
f.status=st({asks=1,verb='back',back='1',returned='1'})
f.me=nil
f.run.tick() f.run.tick()
assert(not f.run.left() and phase(f)=='xion')
f.now=Run.SETTLE f.run.tick()
assert(f.run.left() and phase(f)=='idle' and f.request==nil)
events(f,'ask sprun back')
f=fake()
f.run.tick()
ok,why=f.run.leave()
assert(ok and why:find('not in SBO Xion',1,true) and f.run.left() and phase(f)=='idle',why)
events(f)
-- leave refused: nothing asked, left() false
f=fake()
f.me=XION
f.off=true
ok,why=f.run.leave()
assert(not ok and why:find('coop is off',1,true) and not f.run.left(),why)
f.off=false f.slot=false
ok,why=f.run.leave()
assert(not ok and why:find('co-op save',1,true),why)
f.slot=true f.status=SLOT
ok,why=f.run.leave()
assert(not ok and why:find('no sprun line',1,true),why)
events(f)
-- a refused sprun back ends the leave with left() false and the why in state()
f=fake()
f.me=XION
f.run.tick()
assert(f.run.leave())
f.status=st({asks=1,verb='back',why='verb'})
f.run.tick()
assert(phase(f)=='idle' and not f.run.left() and f.run.state().why:find('refused',1,true),f.run.state().why)
local out,ow=f.run.left()
assert(out==false and ow:find('refused (verb)',1,true),tostring(ow))
-- no answer to the leave's ask: left() false and that why; a new leave clears it
f=fake()
f.me=XION
f.run.tick()
assert(f.run.leave())
f.now=Run.ANSWER f.run.tick()
out,ow=f.run.left()
assert(out==false and ow:find('no answer',1,true),tostring(ow))
f.now=0 assert(f.run.leave())
out,ow=f.run.left()
assert(out==false and ow==nil)
-- an arena trip after a leave that completed: left() false until that trip ends, then true (its end, whatever it is)
f=fake()
f.run.tick()
assert(f.run.leave() and f.run.left())
assert(f.run.start(1,'solo','raid'))
assert(not f.run.left() and phase(f)=='start')
f.status=st({asks=1,tier='1',saved='1',start='1'})
f.run.tick()
assert(phase(f)=='run' and not f.run.left())
f.status=st({asks=1,tier='1',saved='1',start='1',left='1'})
f.run.tick()
assert(phase(f)=='idle' and f.run.left())
-- a trip that is not a raid never sets left()
f=fake()
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,why='newest'})
f.run.tick()
assert(phase(f)=='idle' and not f.run.left())
-- run_sends_party_on_and_off: sprun party <FNV-1a 32 of the run id> once the phase is run (the native part's solo
-- area exemption between players of one run), sprun party off once it is idle again or after coop off. A guest's party
-- is the host's run id from his start line. An ask that failed goes again at the next tick.
assert(Run.party_id('')==0x811c9dc5 and Run.party_id('a')==0xe40c292c and Run.party_id('foobar')==0xbf9cf968)
f=fake()
f.run.tick()
assert(#f.party==0 and f.run.party()==0)
assert(f.run.start(2))
f.run.tick()
assert(#f.party==0 and f.run.party()==0) -- the start waits for its answer
f.status=st({asks=1,tier='2',saved='1',start='1'})
f.run.tick()
local h=Run.party_id('run1')
assert(f.run.party()==h and #f.party==1 and f.party[1]=='sprun party '..h,table.concat(f.party,', '))
f.run.tick()
assert(#f.party==1)
f.status=st({asks=1,start='1',left='1'})
f.run.tick()
assert(f.run.party()==0 and #f.party==2 and f.party[2]=='sprun party off')
f.run.tick()
assert(#f.party==2)
f=fake()
f.mode='guest'
f.run.tick()
assert(f.run.start(1,'guest',nil,'host-run-7'))
f.status=st({asks=1,start='1'})
f.run.tick()
assert(f.party[1]=='sprun party '..Run.party_id('host-run-7') and f.run.state().run=='run1')
f.off=true
f.run.tick()
assert(f.run.party()==0 and f.party[2]=='sprun party off')
f=fake()
f.run.tick()
assert(f.run.start(1))
f.status=st({asks=1,start='1'})
f.noask=true
f.run.tick()
assert(#f.party==0)
f.noask=false
f.run.tick()
assert(#f.party==1 and f.party[1]=='sprun party '..Run.party_id('run1'))
print('sp_run_test ok')
