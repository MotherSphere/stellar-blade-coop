-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/raid.lua over a fake sp_raid, a fake travel, a fake native status line, a fake pending file and fake
-- clocks. Raid names, rates, spots and ledger lines are made up for this test only. Every refusal writes nothing. An
-- arrival timeout spends nothing. A native refusal after the spend refunds once. An arena trip with no result refunds
-- once. gone why=eve neither pays nor refunds. A kill pays once across a Lua reload.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Raid=require('world.raids.raid')
local WORLDS=require('core.worlds')

local T=1800000000 -- a made-up unix time
local DAY=os.date('%Y-%m-%d',T)
local SPOTS={{tier=1,world='WasteLandA',at={100,200,300},yaw=90,how='world'},{tier=2,world='WasteLandA',how='arena'}}
local PATH='coop-raid-made-up.txt'

local function fake(f)
    f=f or {}
    f.now,f.unix=f.now or 0,f.unix or T
    f.points=f.points or 100
    f.ledger=f.ledger or {}
    f.files=f.files or {}
    f.asked,f.told,f.logs,f.travels,f.writes={},{},{},{},0
    f.mode=f.mode or 'none'
    f.raids={{tier=1,open=true,char=7,spawn=0,index=0,hp=2,atk=1,name='Made-up one'},
        {tier=2,open=true,char=8,spawn=0,index=0,hp=3,atk=2,name='Made-up two'},
        {tier=3,open=false,char=9,spawn=0,index=0,hp=1,atk=1,name='Made-up three'}}
    local function done(key)
        for _,e in ipairs(f.ledger) do if e.key==key then return e end end
    end
    local function step(kind)
        return function(key,amount)
            if f.refuse_pay then return nil,f.refuse_pay end
            if done(key) then return f.points,'already paid' end
            f.ledger[#f.ledger+1]={kind=kind,key=key,amount=amount,state='done'}
            f.points=f.points+(kind=='pay' and amount or -amount)
            return f.points
        end
    end
    f.sp={
        list=function() if f.nosp then return nil,'no SP' end; return f.raids end,
        points=function() return f.points end,
        keys=function(prefix)
            assert(prefix=='raid')
            local out={}
            for _,e in ipairs(f.ledger) do out[#out+1]=e end
            return out
        end,
        pay=step('pay'),
        spend=step('spend'),
        busy=function() return f.busy end,
        leave_xion=function() f.leaving=true; return true,'leaving' end,
        left=function() return f.left==true,f.left_why end,
        arena=function(tier)
            if f.noarena then return nil,f.noarena end
            f.trip=tier; return 'r1-0-'..T..'-1','started'
        end,
        result=function(run) return f.result and f.result.run==run and f.result or nil end,
    }
    f.raid=Raid.new({
        sp=f.sp,
        travel=function(world,x,y,z) f.travels[#f.travels+1]={world,x,y,z}; return true,'asked' end,
        me=function() return f.me end,
        status=function() return f.line end,
        ask=function(line) f.asked[#f.asked+1]=line; return true end,
        off=function() return f.off end,
        slot=function() if f.noslot then return false,'not a co-op save' end; return true end,
        mode=function() return f.mode end,
        blocked=function() return f.blocked end,
        path=function() return PATH end,
        files={
            read=function(p) return f.files[p] end,
            write=function(p,text) if f.nowrite then return false end; f.writes=f.writes+1; f.files[p]=text; return true end,
            remove=function(p) f.files[p]=nil; return true end,
            rename=function(a,b)
                if f.norename then return nil,'denied' end
                f.files[b],f.files[a]=f.files[a],nil; return true
            end,
        },
        tell=function(id,...) f.told[#f.told+1]={id,...} end,
        log=function(m) f.logs[#f.logs+1]=m end,
        clock=function() return f.now end,
        unix=function() return f.unix end,
        spots=SPOTS,
    })
    return f
end
local function tick(f,n) for _=1,n or 1 do f.raid.tick(); f.now=f.now+0.25 end end
local function wait(f,s) local stop=f.now+s; while f.now<stop do tick(f) end end
local function count(f,prefix)
    local n=0
    for _,e in ipairs(f.ledger) do if e.key:sub(1,#prefix)==prefix then n=n+1 end end
    return n
end
local function nothing_written(f) return #f.ledger==0 and f.writes==0 and #f.asked==0 and not f.leaving end

-- Each refusal in order writes nothing: no ledger line, no pending file, no native word, no leave.
local cases={
    {{off=true},'off'},{{noslot=true},'co-op'},{{mode='host'},'online'},{{nosp=true},'no SP'},
    {{},'locked',3},{{},'no raid boss',5},
    {{ledger={{kind='pay',key='raid1@'..DAY..'#'..(T-600),amount=25,state='done'}}},'back in'},
    {{points=9},'10'},{{busy='a Survival Protocol trip is on'},'trip'},{{blocked='a cutscene runs'},'cutscene'},
}
for _,c in ipairs(cases) do
    local f=fake(c[1])
    tick(f)
    local before=#f.ledger
    local ok,why=f.raid.go(c[3] or 1)
    assert(ok==false and why:find(c[2],1,true),tostring(why))
    assert(#f.ledger==before and f.writes==0 and #f.asked==0 and not f.leaving,c[2])
    assert(f.raid.state().phase=='idle')
end
-- A raid already under way refuses a second.
do
    local f=fake(); tick(f)
    assert(f.raid.go(1)); assert(f.raid.state().phase=='leave')
    local ok,why=f.raid.go(1)
    assert(ok==false and why:find('under way'),why)
end

-- Open world: leave Xion, travel, 60 s without arrival ends with why=warp and spends nothing.
do
    local f=fake(); tick(f)
    assert(f.raid.go(1))
    assert(f.leaving and f.raid.state().phase=='leave')
    tick(f,4); assert(#f.travels==0,'No travel before left()')
    f.left=true; tick(f)
    assert(#f.travels==1 and f.travels[1][1]=='WasteLandA' and f.travels[1][2]==100 and f.travels[1][4]==300)
    wait(f,61)
    assert(f.raid.state().phase=='idle' and f.raid.state().why=='warp',tostring(f.raid.state().why))
    assert(#f.ledger==0 and f.writes==0 and #f.asked==0,'Nothing spent')
end
-- A failed leave out of Xion ends with its why. Nothing spent.
do
    local f=fake(); tick(f)
    assert(f.raid.go(1)); f.left_why='the native part refused'; tick(f)
    assert(f.raid.state().phase=='idle' and f.raid.state().why=='the native part refused' and #f.ledger==0)
end

-- Arrival, 5 s, the spend, the spawn word. Returns the fake on the spawn phase.
local function arrive()
    local f=fake(); tick(f)
    assert(f.raid.go(1)); f.left=true; tick(f)
    f.me={map=WORLDS.WasteLandA,at={X=0,Y=0,Z=0}}
    tick(f); wait(f,4)
    assert(#f.ledger==0,'No spend before 5 s on the map')
    wait(f,1.5)
    assert(count(f,'raidwarp1#'..T)==1 and f.points==90,'Spent 10 once')
    assert(f.asked[1]=='raid spawn 1 7 0 0 100 200 300 90 2 1',tostring(f.asked[1]))
    assert(f.raid.state().phase=='spawn')
    return f
end

-- A native refusal after the spend gives the 10 seeds back once, with the warp's unix.
do
    local f=arrive()
    f.line='raid=refused why=nospawn tier=1 guid=0 hp=0 killer=0 by=0 world=0'
    tick(f,8)
    assert(count(f,'raidback1#'..T)==1 and f.points==100,'Refunded once')
    assert(f.raid.state().phase=='idle' and f.raid.state().why=='nospawn')
    assert(f.files[PATH]==nil,'No pending file left')
end
-- An old refused line from an earlier raid is not this spawn's answer. No answer in 10 s: drop, refund once.
do
    local f=fake({line='raid=refused why=nospawn tier=2 guid=0 hp=0 killer=0 by=0 world=0'}); tick(f)
    assert(f.raid.go(1)); f.left=true; tick(f)
    f.me={map=WORLDS.WasteLandA,at={X=0,Y=0,Z=0}}; wait(f,5.5)
    assert(count(f,'raidwarp1#')==1)
    wait(f,5); assert(count(f,'raidback1#')==0,'The stale line is not an answer')
    wait(f,6)
    assert(f.asked[#f.asked]=='raid drop' and count(f,'raidback1#'..T)==1 and f.raid.state().why=='noanswer')
end
-- A spend refused after arrival ends the raid with its why. No spawn word.
do
    local f=fake(); tick(f)
    assert(f.raid.go(1)); f.left=true; tick(f)
    f.me={map=WORLDS.WasteLandA,at={X=0,Y=0,Z=0}}; f.refuse_pay='busy'
    wait(f,6)
    assert(f.raid.state().why=='busy' and #f.asked==0 and #f.ledger==0)
end

-- Up, then EVE dies: gone why=eve pays nothing and refunds nothing.
do
    local f=arrive()
    f.line='raid=up why=none tier=1 guid=55 hp=900 killer=0 by=0 world=3'; tick(f)
    assert(f.raid.state().phase=='up' and f.told[1][1]=='near')
    f.line='raid=gone why=eve tier=1 guid=55 hp=900 killer=0 by=0 world=3'; tick(f,4)
    assert(f.raid.state().phase=='idle' and f.raid.state().why=='eve')
    assert(#f.ledger==1 and f.points==90,'Only the warp line')
end
-- A kill by someone else (a fall) pays nothing.
do
    local f=arrive()
    f.line='raid=up why=none tier=1 guid=55 hp=900 killer=0 by=0 world=3'; tick(f)
    f.line='raid=killed why=none tier=1 guid=55 hp=0 killer=0 by=0 world=3'; tick(f,4)
    assert(f.raid.state().why=='nokill' and #f.ledger==1)
end
-- Leave the raid while up: raid drop, no refund.
do
    local f=arrive()
    f.line='raid=up why=none tier=1 guid=55 hp=900 killer=0 by=0 world=3'; tick(f)
    assert(f.raid.leave())
    assert(f.asked[#f.asked]=='raid drop' and f.raid.state().phase=='idle' and #f.ledger==1)
    assert(f.raid.leave()==false,'Nothing to leave')
end

-- EVE's kill: the pending file is written before the pay. The first kill of the day pays 25 x tier once. A Lua
-- reload with the pending file left pays nothing more.
do
    local f=arrive()
    f.line='raid=up why=none tier=1 guid=55 hp=900 killer=0 by=0 world=3'; tick(f)
    f.unix=T+120
    local pay=f.sp.pay
    local seen=nil
    f.sp.pay=function(key,amount) seen=f.files[PATH]; return pay(key,amount) end
    f.line='raid=killed why=none tier=1 guid=55 hp=0 killer=1 by=55 world=3'; tick(f,4)
    assert(seen=='kill 1 '..(T+120),tostring(seen))
    local key='raid1@'..os.date('%Y-%m-%d',T+120)..'#'..(T+120)
    assert(count(f,key)==1 and f.points==90+25,'25 x tier')
    assert(f.told[#f.told][1]=='paid' and f.told[#f.told][2]==25 and f.told[#f.told][3]==115)
    assert(f.files[PATH]==nil and f.raid.state().phase=='idle')
    -- A crash before the file's removal: a new Lua load finds the same kill and pays no second time.
    f.files[PATH]='kill 1 '..(T+120)
    local g=fake({ledger=f.ledger,points=f.points,files=f.files,unix=T+300})
    tick(g,4)
    assert(count(g,key)==1 and g.points==115 and g.files[PATH]==nil and #g.told==0,'Paid once across the reload')
    -- A second kill that day pays 5 x tier.
    g.files[PATH]='kill 1 '..(T+4000)
    local h=fake({ledger=g.ledger,points=g.points,files=g.files})
    tick(h,4)
    assert(h.points==120,'5 x tier after the first kill of the day: '..h.points)
end
-- A Lua reload during the kill's pay, before the ledger line: the new load pays it.
do
    local f=fake({files={[PATH]='kill 2 '..T}})
    tick(f,4)
    assert(count(f,'raid2@'..DAY..'#'..T)==1 and f.points==150 and f.files[PATH]==nil)
end

-- Arena: spend, pending trip, the run; a result with final=1 pays once by the run id's key.
do
    local f=fake(); tick(f)
    assert(f.raid.go(2))
    local run='r1-0-'..T..'-1'
    assert(count(f,'raidwarp2#'..T)==1 and f.trip==2 and f.files[PATH]=='trip 2 '..T..' '..run,tostring(f.files[PATH]))
    f.busy='a Survival Protocol trip is on'; tick(f,8)
    assert(f.raid.state().phase=='trip')
    f.result={run=run,tier=2,final=true,ended='won'}; f.left=true; f.busy=nil; tick(f,4)
    assert(count(f,'raid2@'..DAY..'#'..run)==1 and f.points==90+50 and f.files[PATH]==nil)
    assert(f.raid.state().phase=='idle')
end
-- A lost arena fight pays nothing and refunds nothing.
do
    local f=fake(); tick(f)
    assert(f.raid.go(2))
    f.result={run='r1-0-'..T..'-1',tier=2,final=false,ended='died'}; f.left=true; tick(f,4)
    assert(#f.ledger==1 and f.points==90 and f.raid.state().why=='lost' and f.files[PATH]==nil)
end
-- No result 10 s after the trip ended: 10 seeds back once, logged.
do
    local f=fake(); tick(f)
    assert(f.raid.go(2))
    f.left=true; wait(f,9)
    assert(count(f,'raidback2#')==0)
    wait(f,2)
    assert(count(f,'raidback2#'..T)==1 and f.points==100 and f.files[PATH]==nil)
    local said=false
    for _,m in ipairs(f.logs) do if m:find('no result for r1%-0%-'..T..'%-1, 10 seeds back') then said=true end end
    assert(said and f.raid.state().why=='noresult')
    wait(f,20); assert(count(f,'raidback2#')==1,'Once')
end
-- A refused trip start gives the seeds back at once.
do
    local f=fake({noarena='the Steam link is not ready'}); tick(f)
    local ok,why=f.raid.go(2)
    assert(ok==false and why=='the Steam link is not ready')
    assert(count(f,'raidwarp2#'..T)==1 and count(f,'raidback2#'..T)==1 and f.points==100 and f.files[PATH]==nil)
end
-- A Lua reload during the trip: the pending trip is watched again and its result paid once.
do
    local run='r1-0-'..T..'-1'
    local f=fake({files={[PATH]='trip 2 '..T..' '..run},busy='a Survival Protocol trip is on'})
    tick(f,4); assert(f.raid.state().phase=='trip' and f.raid.go(1)==false)
    f.result={run=run,tier=2,final=true,ended='won'}; f.busy=nil; tick(f,4)
    assert(count(f,'raid2@'..DAY..'#'..run)==1 and f.files[PATH]==nil)
end
-- A bad pending file is logged and removed. Nothing is paid.
do
    local f=fake({files={[PATH]='kill x'}})
    tick(f,2)
    assert(f.files[PATH]==nil and #f.ledger==0 and f.logs[1]:find('bad'),tostring(f.logs[1]))
end

-- Arena: the pending trip is on disk before the spend, written through a .tmp that does not stay.
do
    local f=fake(); tick(f)
    local spend,seen=f.sp.spend,nil
    f.sp.spend=function(key,amount) seen=f.files[PATH]; return spend(key,amount) end
    assert(f.raid.go(2))
    assert(seen=='trip 2 '..T and f.files[PATH..'.tmp']==nil,tostring(seen))
end
-- A pending file that cannot be written refuses the raid: nothing spent, no trip.
do
    local f=fake({norename=true}); tick(f)
    local ok,why=f.raid.go(2)
    assert(ok==false and why:find('cannot be written',1,true) and #f.ledger==0 and not f.trip,tostring(why))
    assert(f.raid.state().phase=='idle')
end
-- A Lua reload after the pending trip, before the spend: no warp in the ledger, nothing given back, the file goes.
do
    local f=fake({files={[PATH]='trip 2 '..T}})
    tick(f,4)
    assert(#f.ledger==0 and f.points==100 and f.files[PATH]==nil and f.raid.state().phase=='idle')
end
-- A refund waits while the warp's spend is still pending in the ledger.
do
    local f=fake({files={[PATH]='back 2 '..T},ledger={{kind='spend',key='raidwarp2#'..T,amount=10,state='pending'}}})
    tick(f,4)
    assert(count(f,'raidback2#')==0 and f.raid.state().phase=='back')
    f.ledger[1].state='done'; tick(f)
    assert(count(f,'raidback2#'..T)==1 and f.files[PATH]==nil)
end
-- The .tmp a failed rename left is taken up while the file is missing.
do
    local f=fake({files={[PATH..'.tmp']='kill 2 '..T}})
    tick(f,4)
    assert(count(f,'raid2@'..DAY..'#'..T)==1 and f.files[PATH..'.tmp']==nil)
end
-- An arena win whose pay waits: the kill is in the pending file, so a new SP run replacing the result changes nothing.
do
    local f=fake(); tick(f)
    assert(f.raid.go(2))
    local run='r1-0-'..T..'-1'
    f.refuse_pay='busy'
    f.result={run=run,tier=2,final=true,ended='won'}; f.left=true; tick(f,2)
    assert(f.files[PATH]=='kill 2 '..run and f.raid.state().phase=='pay',tostring(f.files[PATH]))
    f.result=nil; f.refuse_pay=nil; wait(f,12)
    assert(count(f,'raid2@'..DAY..'#'..run)==1 and count(f,'raidback2#')==0 and f.points==140)
end
-- A second start in the same second after a refused trip reuses no warp: refused, nothing spent again.
do
    local f=fake({noarena='the Steam link is not ready'}); tick(f)
    assert(f.raid.go(2)==false and f.points==100)
    f.noarena=nil
    local ok,why=f.raid.go(2)
    assert(ok==false and why:find('a moment ago',1,true) and f.points==100 and not f.trip and f.files[PATH]==nil,
        tostring(why))
end

print('raid_test: all passed')
