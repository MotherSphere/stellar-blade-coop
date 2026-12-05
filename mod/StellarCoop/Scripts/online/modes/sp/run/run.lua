-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/run/run.lua: a Survival Protocol run started from the co-op save (coop sp start <tier>, coop sp
-- back). The native part (native/src/online/modes/sp/run.h) saves, starts SP's stage and reloads the co-op save after
-- the run. This file checks first, asks it and follows its sprun line in coop-status.txt and SP's sbo-result.txt.
-- The order: the checks; out of SBO Xion first (sprun back, until returned=1); SP's request (economy.request writes
-- coop-sp-request.txt) right before sprun start <tier> <stage>. SP marks a request seen at every map load, so one
-- written before a reload would be stale at the arena. Then SP's result for the run id, 3 s, sprun back (again while
-- refused) until returned=1. The request goes after a refusal, a result or the game leaving the run: a request left on
-- disk arms SP at the next map load. The economy pays only while no trip is on.
-- While the phase is run, the native part has our party id (sprun party <id>, sprun party off out of a run): its link
-- reads the arena as no solo area between players of the same run (link/core.h's solo_pair).
local Enemy=require('core.enemy')
local Run={}
Run.ANSWER=10  -- Seconds for the native part's answer to sprun back.
Run.SAVE=60    -- Seconds for its answer to sprun start, which comes after SB's save is written (30 s at most there).
Run.WAIT=3     -- Seconds from SP's result to sprun back.
Run.RETRY=2    -- Seconds between two sprun back the native part refused.
Run.RETURN=120 -- Seconds for SB's reload to bring EVE back to the co-op save.
-- Seconds from returned=1 out of SBO Xion to SP's request and sprun start. returned=1 comes on the frame SB's map
-- load ends. A start on that frame crashed SB in the stage's load on 3 December (a null object at +0x1371).
Run.SETTLE=5
-- SBO Xion's map, as world/maps/sboxion/data.lua's D.MAP names it (core/unreal.lua's map_of).
local XION='/game/sbo_world/xion_p'
local ROLE={solo='none',host='host',guest='guest'} -- The link mode each role needs.
local NO_LINE='coop-status.txt has no sprun line: the native part is off, or older than coop sp start'
local BUSY='coop sp start: a Survival Protocol run is under way: coop sp back ends it'
-- sprun back refusals that a later ask cannot change: the trip ends with them (run.h's Why words).
local FINAL={left=true,nostart=true,notrun=true,stuck=true,off=true,fault=true,build=true,verb=true,slot=true}
-- A run's party id for the native part: FNV-1a 32 of its run id (a string), 1 to 2^32-1 (0 means none, so 0 reads 1).
function Run.party_id(run)
    local h=0x811c9dc5
    for i=1,#run do h=((h~run:byte(i))*0x01000193)&0xffffffff end
    return h==0 and 1 or h
end

-- o: status() the native part's status text; ask(line) a request for it: true, or false and why; slot(command) true,
-- or false and why off a co-op save; mode() host, guest, none or nil (no Steam link yet); off() true after coop off;
-- me() EVE's {at, map} or nil (core/where.lua); economy (economy/economy.lua's); log(m); clock() in seconds.
function Run.new(o)
    local self={}
    local t={phase='idle'} -- The trip: phase (idle, xion, start, run, back), tier, role, kind, stage, run, why.
    local drop=true -- coop-sp-request.txt is to go: at the Lua load (one a crash left) and after each run.
    local ended_at=nil -- The sprun line's asks when a trip of this Lua load ended: not taken up again by the tick.
    local said_drop=nil -- The last removal's why, logged once.
    local out=false -- leave()'s way out of SBO Xion settled, or an arena trip over (left()).
    local out_why=nil -- The last leave()'s failure after its ask (left()'s second value).
    local party_sent=0 -- The party id the native part has from us (sprun party), 0 for off.

    local function line() return Enemy.parse(o.status(),'sprun') end
    -- The native part's trip: 'run' (SB's entry returned 1, no way back asked yet), 'back' (SB's reload under way)
    -- or nil.
    local function native(s)
        if not s or s.returned~='0' or s.left~='0' then return nil end
        if s.back=='1' then return 'back' end
        if s.start=='1' and s.back=='-' then return 'run' end
    end
    -- The trip ends: why for the page (nil after a way back that came home).
    local function finish(why)
        o.log(why and 'run over: '..why or 'run over: EVE is back on the co-op save')
        local s=line()
        ended_at=s and s.asks
        -- world.raids waits on left(): a failed leave says why, an arena trip that ended is over.
        if t.leave then out_why=why elseif t.kind=='raid' then out=true end
        t={phase='idle',why=why}
        drop=true
    end
    -- A request for the native part: true, or false and why. Its answer is the sprun line once its asks grew.
    local function ask(word,limit)
        local s=line()
        if not s then return false,NO_LINE end
        if s.state=='fault' then return false,'stopped by a fault this game run ('..tostring(s.where)..')' end
        local asked,why=o.ask(word)
        if not asked then return false,'not asked: '..tostring(why) end
        t.awaited={asks=s.asks,due=o.clock()+limit}
        o.log('asked of the native part: '..word)
        return true
    end
    -- The answer to the last request: the sprun line, false while it waits, or nil and why.
    local function answer(s)
        if s and s.state=='fault' then
            t.awaited=nil
            return nil,'the native part stopped by a fault ('..tostring(s.where)..')'
        end
        if s and s.asks>t.awaited.asks then
            t.awaited=nil
            o.log('the native part answers: '..s.line)
            return s
        end
        if o.clock()<t.awaited.due then return false end
        local limit=t.phase=='start' and Run.SAVE or Run.ANSWER
        t.awaited=nil
        return nil,'no answer of the native part in '..limit..' s (coop-link.log says why)'
    end
    -- SP's request, then sprun start. A refusal ends the trip.
    local function start_now()
        local ok,run=o.economy.request(t.tier,t.role,t.kind,t.run)
        if not ok then return finish('the run did not start: '..tostring(run)) end
        t.run,drop=run,false
        local asked,why=ask('sprun start '..t.tier..' '..t.stage,Run.SAVE)
        if not asked then return finish(why) end
        t.phase='start'
    end
    local function back_now()
        local asked,why=ask('sprun back',Run.ANSWER)
        if asked then t.phase,t.again,t.due='back',nil,nil end
        return asked,why
    end
    -- A trip the native part has that this Lua load does not know (a Lua reload, a start answered after its time):
    -- watched again. A run's id comes from the request on disk. Without one SP has no request to answer: EVE goes back.
    local function take_up(n,s)
        if n=='back' then
            t={phase='back',due=o.clock()+Run.RETURN}
            o.log('a way back is under way: watched again ('..s.line..')')
            return
        end
        local r=o.economy.requested()
        t={phase='run',tier=r and r.tier or tonumber(s.tier),role=r and r.role,run=r and r.run,kind=r and r.kind}
        if r then drop=false else t.seen=o.clock() end
        o.log('a run is on: watched again ('..(r and 'run '..r.run or 'no request on disk: EVE goes back')..')')
    end

    -- coop sp start <tier>, the page's start and the cabinet's start. role: solo (the default), host or guest (an online
    -- session's; a guest's tier is not checked here, SP decides). kind: nil, or raid (world.raids' arena trip). party:
    -- the run id players of the run share (a guest's: the host's, from his start line), our own run id when nil. True,
    -- what happens and the run id the request carries (taken now, written to SP's request later), or false and why.
    function self.start(tier,role,kind,party)
        role=role or 'solo'
        if math.type(tier)~='integer' or tier<1 or tier>6 then return false,'the tier is a whole number from 1 to 6' end
        if not ROLE[role] then return false,'the role is solo, host or guest' end
        if kind~=nil and kind~='raid' then return false,'the kind is raid or none' end
        local s=line()
        if t.phase~='idle' or native(s) then return false,BUSY end
        if o.off() then return false,'coop sp start: coop is off until the game restarts' end
        local ok,why=o.slot('coop sp start')
        if not ok then return false,why end
        local mode=o.mode()
        if mode==nil then return false,'coop sp start: the Steam link is not ready yet: try again in a moment' end
        if mode~=ROLE[role] then
            if role=='solo' then return false,'coop sp start is solo only: leave the session first (coop leave)' end
            return false,'coop sp start as '..role..': EVE is not the '..role..' of an online session'
        end
        local tiers,tw=o.economy.tiers()
        if not tiers then return false,tw end
        local entry=nil
        for _,e in ipairs(tiers) do if e.tier==tier then entry=e end end
        if not entry then return false,'this Survival Protocol has no tier '..tier end
        if not entry.open and role~='guest' then
            return false,'tier '..tier..' ('..entry.name..') is locked in Survival Protocol'
        end
        if not s then return false,NO_LINE end
        if s.state=='fault' then
            return false,'coop sp start: stopped by a fault this game run ('..tostring(s.where)..')'
        end
        -- Night Operation busy, an SBO lobby record open, an unpaid result: before EVE leaves SBO Xion for nothing.
        ok,why=o.economy.check(tier,role)
        if not ok then return false,why end
        local run,rw=o.economy.run_id()
        if not run then return false,rw end
        t={phase='idle',tier=tier,role=role,kind=kind,stage=entry.stage,run=run,party=party}
        out,out_why=false,nil -- A new trip: an earlier leave() or arena trip says nothing about it.
        local me=o.me()
        if me and me.map==XION then
            -- SB's save does nothing in SBO Xion: the reload brings EVE to the co-op save's place first.
            local asked,aw=ask('sprun back',Run.ANSWER)
            if not asked then
                t={phase='idle'}
                return false,aw
            end
            t.phase='xion'
            return true,'Survival Protocol: tier '..tier..': EVE leaves SBO Xion for the co-op save, then the run '
                ..'starts',run
        end
        start_now()
        if t.phase~='start' then return false,t.why end
        return true,'Survival Protocol: tier '..tier..': SB saves the co-op save, then EVE travels to the arena',run
    end
    -- world.raids' way out of SBO Xion (sp_raid's leave_xion): sprun back as start's, with no run after it. Outside
    -- SBO Xion nothing is asked and left() is true at once. True and what happens, or false and why.
    function self.leave()
        out,out_why=false,nil
        local s=line()
        if t.phase~='idle' or native(s) then return false,BUSY end
        if o.off() then return false,'coop is off until the game restarts' end
        local ok,why=o.slot('a raid')
        if not ok then return false,why end
        local me=o.me()
        if not (me and me.map==XION) then
            out=true
            return true,'EVE is not in SBO Xion: nothing to leave'
        end
        if not s then return false,NO_LINE end
        if s.state=='fault' then return false,'stopped by a fault this game run ('..tostring(s.where)..')' end
        t={phase='idle',leave=true}
        local asked,aw=ask('sprun back',Run.ANSWER)
        if not asked then
            t={phase='idle'}
            return false,aw
        end
        t.phase='xion'
        return true,'EVE leaves SBO Xion for the co-op save'
    end
    -- True once the last leave() brought EVE out of SBO Xion and Run.SETTLE s passed, or once the last arena trip
    -- (kind raid) ended, whatever its end. False while either goes on; false and why after a leave that failed after
    -- its ask (a refusal, no answer, the title).
    function self.left() return out,out_why end
    -- coop sp back and the page's "Leave the run": the way back now. True and what happens, or false and why.
    function self.back()
        if t.phase=='idle' then
            local s=line()
            local n=native(s)
            if not n then return false,'coop sp back: no Survival Protocol run is under way' end
            take_up(n,s)
        end
        if t.phase=='xion' or t.phase=='start' then
            return false,'coop sp back: the start is under way: wait for its answer'
        end
        if t.phase=='back' then return true,'Survival Protocol: EVE is on the way back' end
        drop=true -- SP keeps the run it armed. A request left on disk would arm the next map load.
        local asked,why=back_now()
        if not asked then return false,why end
        return true,'Survival Protocol: EVE leaves the run for the co-op save'
    end
    -- The trip for the page: {phase, tier, run, why} (why: the last trip's end or refusal, nil after a way home).
    function self.state() return {phase=t.phase,tier=t.tier,run=t.run,why=t.why} end
    -- Our party id (Run.party_id of the shared run id) while the phase is run and coop is on, else 0.
    function self.party()
        local id=t.party or t.run
        if t.phase~='run' or o.off() or not id then return 0 end
        return Run.party_id(id)
    end

    local steps={}
    function steps.xion(s)
        if t.awaited then
            local a,why=answer(s)
            if a==false then return end
            if not a then return finish('EVE did not leave SBO Xion: '..why) end
            if a.why~='none' then return finish('EVE did not leave SBO Xion: the native part refused ('..a.why..')') end
            t.due=o.clock()+Run.RETURN
            return
        end
        if s and s.returned=='1' then
            if not t.home then
                t.home=o.clock()
                o.log('EVE is back on the co-op save: the run starts in '..Run.SETTLE..' s')
            end
            if o.clock()-t.home<Run.SETTLE then return end
            if not t.leave then return start_now() end
            o.log('EVE is out of SBO Xion: the raid goes on')
            t,out={phase='idle'},true
            return
        end
        if s and s.left=='1' then
            return finish("SB's reload out of SBO Xion ended on the title: load the co-op save")
        end
        if o.clock()>=t.due then return finish("SB's reload out of SBO Xion did not end in "..Run.RETURN..' s') end
    end
    function steps.start(s)
        local a,why=answer(s)
        if a==false then return end
        if not a then return finish('the run did not start: '..why) end
        if a.why~='none' then return finish('the run did not start: the native part refused ('..a.why..')') end
        t.phase='run'
        o.log('run '..tostring(t.run)..": SB's entry returned 1: EVE travels to the arena")
    end
    function steps.run(s)
        if s and s.state=='fault' then
            return finish("the native part stopped by a fault ("..tostring(s.where).."): leave by the game's own menu")
        end
        if s and s.left=='1' then
            return finish('the game left the run on its own: load the co-op save if EVE is at the title')
        end
        if not t.seen then
            local ended=o.economy.ended(t.run)
            if not ended then return end
            t.seen,drop=o.clock(),true
            o.log('run '..t.run..': SP wrote its result ('..ended..'): the way back in '..Run.WAIT..' s')
        end
        if o.clock()-t.seen<Run.WAIT then return end
        local asked,why=back_now()
        if not asked then finish(why) end
    end
    function steps.back(s)
        if t.awaited then
            local a,why=answer(s)
            if a==false then return end
            if a and a.why=='none' then
                t.due=o.clock()+Run.RETURN
                return
            end
            if a and a.why=='stuck' then
                return finish('SB refused the reload after the run flags were written: quit to the title without '
                    ..'saving')
            end
            if a and FINAL[a.why] then return finish('the way back was refused ('..a.why..')') end
            if not a and s and s.state=='fault' then return finish(why) end
            if t.said~=(a and a.why or why) then
                t.said=a and a.why or why
                o.log('the way back waits: '..(a and 'refused ('..a.why..')' or why)..': asked again every '..Run.RETRY
                    ..' s')
            end
            t.again=o.clock()+Run.RETRY
            return
        end
        if t.again then
            if o.clock()<t.again then return end
            local asked,aw=back_now()
            if not asked then finish(aw) end
            return
        end
        if s and s.returned=='1' then return finish(nil) end
        if s and s.left=='1' then return finish("SB's reload ended on the title: load the co-op save") end
        if o.clock()>=t.due then return finish("SB's reload did not end in "..Run.RETURN..' s') end
    end

    -- The 250 ms tick (coop.lua's after): a trip taken up, the trip's step, the request's removal, then the economy's
    -- payout while no trip is on.
    function self.tick()
        local s=line()
        if t.phase=='idle' then
            local n=native(s)
            if n and s.asks~=ended_at then take_up(n,s) end
        end
        if t.phase~='idle' then steps[t.phase](s) end
        if drop then
            local gone,why=o.economy.unrequest()
            drop=not gone
            if drop and said_drop~=why then
                said_drop=why
                o.log(tostring(why)..': tried again at the next tick')
            end
        end
        if t.phase=='idle' then o.economy.tick() end
        -- The party id to the native part on each change; an ask that failed goes again at the next tick.
        local party=self.party()
        if party~=party_sent and o.ask('sprun party '..(party==0 and 'off' or party)) then party_sent=party end
    end
    return self
end

return Run
