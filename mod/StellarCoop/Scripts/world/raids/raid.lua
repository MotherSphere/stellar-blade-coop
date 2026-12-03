-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/raid.lua: the raid flow, one state table ticked every 250 ms. go(tier) checks in order and writes
-- nothing on a refusal. Open world: leave SBO Xion (sp_raid.leave_xion), travel to the spot, 5 s on its map, spend 10
-- seeds, raid spawn to the native part, watch its raid line, pay a kill by EVE. Arena: spend, SP's raid trip, pay its
-- result. The ledger keys are clock.lua's. The pending file (coop-raid-<steamid>-<index>.txt) holds the money step
-- under way: kill <tier> <kill id>, trip <tier> <unix> [<run id>] or back <tier> <unix>. It is written before the
-- spend, the pay or the refund and removed after, so a Lua reload finishes the step with the same key and pays once.
-- It is written through a .tmp and a rename, as the ledger is. A refund is paid only for a warp the ledger spent.
local Clock=require('world.raids.clock')
local Rules=require('world.raids.rules')
local Spots=require('world.raids.spots')
local WORLDS=require('core.worlds')
local Raid={}
Raid.ARRIVE=60  -- Seconds from the travel ask to EVE on the spot's map.
Raid.SETTLE=5   -- Seconds on the spot's map before the spend and the spawn.
Raid.ANSWER=10  -- Seconds for the native part's answer to raid spawn.
Raid.RESULT=10  -- Seconds after an arena trip ended for SP's result.

-- The native raid line (raid=<state> why= tier= guid= hp= killer= by= world=) as fields, or nil.
local function parse(status)
    local line=('\n'..(status or '')):match('\n(raid=[^\r\n]*)')
    if not line then return nil end
    local s={line=line,state=line:match('^raid=(%a+)')}
    for k,v in line:gmatch(' (%a+)=(%S+)') do s[k]=v end
    return s
end

-- o: sp (online.modes.sp's sp_raid), travel(world, x, y, z) (online.group's travel.spot: ok and why), me() EVE's
-- {map, at} or nil (core/where.lua), status() the native status text, ask(line) a native request (ok and why), off()
-- true after coop off, slot() ok or false and why off a co-op save, mode() none, host, guest or nil, blocked() why
-- while a cutscene or photo mode runs or nil, path() the pending file's path or nil, files (core/link.lua's), tell(id,
-- ...) a notice (near; paid amount total; back amount total), log(m), clock() in seconds, unix() the unix time, spots
-- (tests only; default Spots.LIST).
function Raid.new(o)
    local self={}
    local t={phase='idle'} -- phase: idle, leave, arrive, spawn, up, pay, trip, back. Then tier, unix, run, kill, why.
    local resumed=false -- The pending file was read once this Lua load.
    local said=nil -- The last retry's why, logged once.

    local function finish(why)
        o.log(why and 'raid over: '..why or 'raid over')
        t={phase='idle',why=why}
    end
    local function note(text)
        if text~=said then said=text; o.log(text) end
    end
    -- The pending file: text written whole (true once on disk), or nil removes it and its .tmp.
    local function pending(text)
        local p=o.path()
        if not p then return false end
        if text then
            if not o.files.write(p..'.tmp',text) then return false end
            o.files.remove(p) -- rename never replaces on Windows.
            return o.files.rename(p..'.tmp',p)==true
        end
        o.files.remove(p)
        o.files.remove(p..'.tmp')
        return true
    end
    local function refund(why)
        t.why=why
        if not pending('back '..t.tier..' '..t.unix) then note('raid: pending file not written: the refund waits') end
        t.phase='back'
    end

    -- coop raid go <tier> and the page's second Select: true and what happens, or false and why.
    function self.go(tier)
        if o.off() then return false,'coop is off until the game restarts' end
        local ok,why=o.slot()
        if not ok then return false,why end
        local mode=o.mode()
        if mode==nil then return false,'the Steam link is not ready yet: try again in a moment' end
        if mode~='none' then return false,'raids are single play: leave the online session first (coop leave)' end
        local list,lw=o.sp.list()
        if not list then return false,lw end
        local r=nil
        for _,e in ipairs(list) do if e.tier==tier then r=e end end
        if not r then return false,'Survival Protocol has no raid boss of tier '..tostring(tier) end
        if not r.open then return false,'tier '..tier..' is locked in Survival Protocol' end
        local spot=Spots.of(tier,o.spots)
        if not spot then return false,'tier '..tier..' has no raid spot' end
        local lines,kw=o.sp.keys('raid')
        if not lines then return false,kw end
        local now=o.unix()
        local back=Clock.back_in(lines,tier,now,o.log)
        if back>0 then return false,string.format('this boss is back in %d:%02d',back//60,back%60) end
        local points,pw=o.sp.points()
        if not points then return false,pw end
        if points<Rules.PRICE then return false,points..' Beta Seeds: a raid costs '..Rules.PRICE end
        local busy=o.sp.busy()
        if busy then return false,busy end
        if t.phase~='idle' then return false,'a raid is under way' end
        if not resumed then return false,'the raid state is not read yet: try again in a moment' end
        local blocked=o.blocked()
        if blocked then return false,blocked end
        if Spots.how(spot)=='world' then
            local left,why=o.sp.leave_xion()
            if not left then return false,why end
            t={phase='leave',tier=tier,unix=now,spot=spot,boss=r}
            return true,'EVE leaves SBO Xion for the raid'
        end
        -- Arena: the trip in the pending file, then the spend, then arena(). A reload between the write and the spend
        -- finds no warp in the ledger and gives nothing back.
        if not pending('trip '..tier..' '..now) then return false,'the raid file cannot be written: nothing spent' end
        local spent,sw=o.sp.spend(Clock.warp_key(tier,now),Rules.PRICE)
        if not spent or sw then -- sw: the key was spent already, by a raid started in this same second.
            pending(nil)
            return false,spent and 'a raid started a moment ago: try again in a moment' or sw
        end
        t={phase='trip',tier=tier,unix=now}
        local run,rw=o.sp.arena(tier)
        if not run then
            refund(rw)
            self.tick()
            return false,rw
        end
        t.run=run
        pending('trip '..tier..' '..now..' '..run)
        return true,rw
    end

    -- coop raid leave and the page's Leave the raid: true and what happens, or false and why. No refund.
    function self.leave()
        local p=t.phase
        if p=='idle' then return false,'no raid is under way' end
        if p=='trip' then return false,'the raid is an arena run: coop sp back leaves it' end
        if p=='pay' or p=='back' then return false,'seeds are being paid: wait a moment' end
        if p=='spawn' or p=='up' then o.ask('raid drop') end
        finish('left')
        return true,'the raid is over'
    end

    function self.state() return {phase=t.phase,tier=t.tier,why=t.why} end
    -- coop raid status: the flow's state and the native raid line.
    function self.status()
        local s=parse(o.status())
        return 'raid: '..t.phase..(t.tier and ' tier '..t.tier or '')..(t.why and ' ('..t.why..')' or '')..'\n'
            ..(s and s.line or 'coop-status.txt has no raid line')
    end

    local steps={}
    function steps.leave()
        local left,why=o.sp.left()
        if why then return finish(why) end
        if not left then return end
        local at=t.spot.at
        local ok,tw=o.travel(t.spot.world,at[1],at[2],at[3])
        if not ok then return finish(tw) end
        t.phase,t.due='arrive',o.clock()+Raid.ARRIVE
    end
    function steps.arrive()
        local me,now=o.me(),o.clock()
        if me and me.map==WORLDS[t.spot.world] then
            t.landed=t.landed or now
            if now-t.landed<Raid.SETTLE then return end
            local spent,sw=o.sp.spend(Clock.warp_key(t.tier,t.unix),Rules.PRICE)
            if not spent then return finish(sw) end
            if sw then return finish('a raid started a moment ago: try again in a moment') end
            local s,b,at=parse(o.status()),t.boss,t.spot.at
            t.before=s and s.line
            local ok,aw=o.ask(table.concat({'raid spawn',t.tier,b.char,b.spawn,b.index,at[1],at[2],at[3],
                t.spot.yaw or 0,b.hp,b.atk},' '))
            if not ok then return refund(aw) end
            t.phase,t.due='spawn',now+Raid.ANSWER
        elseif not t.landed and now>=t.due then
            finish('warp')
        end
    end
    function steps.spawn()
        local s=parse(o.status())
        if s and s.line~=t.before then
            if s.state=='up' then
                t.phase='up'
                o.tell('near')
                return
            end
            if s.state=='refused' or s.state=='fault' or s.state=='off' then
                return refund(s.state=='refused' and s.why or s.state)
            end
        end
        if o.clock()>=t.due then
            o.ask('raid drop')
            refund('noanswer')
        end
    end
    function steps.up()
        local s=parse(o.status())
        if not s or s.state=='up' or s.state=='asked' then return end
        if s.state=='killed' then
            if s.killer~='1' then return finish('nokill') end
            t.kill=tostring(o.unix())
            pending('kill '..t.tier..' '..t.kill)
            t.phase='pay'
            return steps.pay()
        end
        finish(s.state=='gone' and s.why or s.state)
    end
    function steps.pay()
        local key=Clock.kill_key(t.tier,t.kill)
        local lines,kw=o.sp.keys('raid')
        if not lines then return note('raid: kill not paid yet: '..tostring(kw)) end
        local amount=Clock.reward(lines,t.tier,Clock.time_of(key),key)
        local total,why=o.sp.pay(key,amount)
        if not total then return note('raid: kill not paid yet: '..tostring(why)) end
        pending(nil)
        if why==nil then o.tell('paid',amount,total) end
        o.log('raid: '..key..' paid '..amount)
        finish(nil)
    end
    function steps.trip()
        local r=t.run and o.sp.result(t.run)
        if r then
            if not r.final then
                pending(nil)
                return finish('lost')
            end
            t.kill,t.phase=t.run,'pay'
            -- The kill goes to the pending file first: the pay no longer needs SP's result, which a new run replaces.
            pending('kill '..t.tier..' '..t.kill)
            return steps.pay()
        end
        if not t.run then return refund('norun') end
        local over=o.sp.left() or not o.sp.busy()
        if not over then t.over=nil; return end
        t.over=t.over or o.clock()
        if o.clock()-t.over>=Raid.RESULT then
            o.log('raid: no result for '..t.run..', '..Rules.PRICE..' seeds back')
            refund('noresult')
        end
    end
    function steps.back()
        local lines,kw=o.sp.keys('raid')
        if not lines then return note('raid: refund not paid yet: '..tostring(kw)) end
        local spent=Clock.spent(lines,t.tier,t.unix)
        if spent=='pending' then return note('raid: refund waits: the warp is being settled') end
        if not spent then -- Nothing was spent (a reload before the spend): nothing to give back.
            pending(nil)
            return finish(t.why)
        end
        local total,why=o.sp.pay(Clock.back_key(t.tier,t.unix),Rules.PRICE)
        if not total then return note('raid: refund not paid yet: '..tostring(why)) end
        pending(nil)
        if why==nil then o.tell('back',Rules.PRICE,total) end
        finish(t.why)
    end

    -- The pending file of an earlier Lua load: its step goes on with the same key. A bad one is logged and removed.
    local function resume()
        local p=o.path()
        if not p then return false end
        local text=o.files.read(p) or o.files.read(p..'.tmp') -- The .tmp: a rename that failed after the remove.
        if not text then return true end
        local kind,tier,a,b=text:match('^(%a+) (%d) (%S+) ?(%S*)%s*$')
        tier=Rules.tier(math.tointeger(tonumber(tier)))
        local unix=math.tointeger(tonumber(a))
        if tier and kind=='kill' and Clock.time_of('#'..a) then
            t={phase='pay',tier=tier,kill=a}
        elseif tier and kind=='trip' and unix then
            t={phase='trip',tier=tier,unix=unix,run=b~='' and b or nil}
        elseif tier and kind=='back' and unix and b=='' then
            t={phase='back',tier=tier,unix=unix}
        else
            o.log('raid: bad pending file removed: '..text)
            pending(nil)
            return true
        end
        o.log('raid: pending step taken up: '..text)
        return true
    end

    function self.tick()
        if not resumed then
            resumed=resume()
            if not resumed then return end
        end
        local step=steps[t.phase]
        if step then step() end
    end
    return self
end
return Raid
