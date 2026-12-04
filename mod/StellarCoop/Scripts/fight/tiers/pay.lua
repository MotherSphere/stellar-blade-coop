-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/pay.lua: world tiers' per-save file. It holds the setting, the journal of kills, the first-kill set and
-- the hourly cap on respawn kills. Each kill pays once: it is written here before anything else. Each batch gets a
-- ledger key wt-<n> written here before the ledger call. Pure: no game call.
local Pay={CAP=50,HOUR=3600}

-- File lines: version=1, on=0|1, took=<run id>|<seq>, next=<batch number>, first=<id>.<index> per key,
-- cap=<unix time>|<amount> per capped payout of the last hour, kill=<seq>|<tier>|<boss>|<key>|<amount>|<batch or ->
-- per open event.
local function int(v,lo,hi)
    local n=math.tointeger(tonumber(v))
    if n and n>=lo and (not hi or n<=hi) then return n end
end
local function key_ok(k) return k and k:match('^%d+%.%d+$') and k end

local function blank() return {on=false,run=0,seq=0,next=1,first={},firsts={},caps={},kills={}} end

-- The state of text, or nil and why when a line does not parse (a rewrite would drop it).
local function parse(text)
    local s=blank()
    if text==nil or text=='' then return s end
    local version
    for line in text:gmatch('[^\r\n]+') do
        local k,v=line:match('^(%w+)=(.*)$')
        local ok
        if k=='version' then version=v ok=v=='1'
        elseif k=='on' then ok=v=='0' or v=='1' s.on=v=='1'
        elseif k=='took' then
            local r,q=v:match('^(%d+)|(%d+)$')
            s.run,s.seq=int(r,0),int(q,0)
            ok=s.run and s.seq
        elseif k=='next' then s.next=int(v,1) ok=s.next
        elseif k=='first' then
            ok=key_ok(v)
            if ok and not s.first[v] then s.first[v]=true s.firsts[#s.firsts+1]=v end
        elseif k=='cap' then
            local t,a=v:match('^(%d+)|(%d+)$')
            t,a=int(t,0),int(a,1,Pay.CAP)
            ok=t and a
            if ok then s.caps[#s.caps+1]={t=t,amount=a} end
        elseif k=='kill' then
            local q,tier,boss,key,a,b=v:match('^(%d+)|(%d)|([01])|([^|]+)|(%d+)|([^|]+)$')
            local e={seq=int(q,1),tier=int(tier,1,3),boss=boss=='1',key=key_ok(key),amount=int(a,0),
                batch=b~='-' and int(b,1) or nil}
            ok=e.seq and e.tier and e.key and e.amount and (b=='-' or e.batch)
            if ok then s.kills[#s.kills+1]=e end
        end
        if not ok then return nil,'line "'..line..'" cannot be read' end
    end
    if version~='1' then return nil,'version is not 1' end
    return s
end

local function text_of(s)
    local out={'version=1','on='..(s.on and 1 or 0),'took='..s.run..'|'..s.seq,'next='..s.next}
    for _,k in ipairs(s.firsts) do out[#out+1]='first='..k end
    for _,c in ipairs(s.caps) do out[#out+1]='cap='..c.t..'|'..c.amount end
    for _,e in ipairs(s.kills) do
        out[#out+1]=string.format('kill=%d|%d|%d|%s|%d|%s',e.seq,e.tier,e.boss and 1 or 0,e.key,e.amount,
            e.batch or '-')
    end
    out[#out+1]=''
    return table.concat(out,'\n')
end

-- io: read() -> text | nil; write(text) -> bool (core/link.lua's files: temp file and rename); now() -> unix time.
function Pay.new(io)
    local self={}
    local cache -- The state as the file holds it; nil after a failed write, so the next call reads the file again.
    local function load()
        if not cache then
            local s,why=parse(io.read())
            if not s then return nil,'the world tiers file needs a look: '..why end
            cache=s
        end
        return cache
    end
    local function save(s)
        if io.write(text_of(s)) then cache=s return true end
        cache=nil
        return false,'the world tiers file was not written'
    end
    -- A copy to change: the cached state stays as the file holds it until the write works.
    local function edit()
        local s,why=load()
        if not s then return nil,why end
        return parse(text_of(s))
    end
    -- Cap lines of the last hour only. A line from the future (the clock went back) is moved to now: it counts for one
    -- hour of the current clock and stays in the file. New line tables, so the cached state is not changed.
    local function prune(s,now)
        local keep={}
        for _,c in ipairs(s.caps) do
            local t=math.min(c.t,now)
            if now-t<Pay.HOUR then keep[#keep+1]={t=t,amount=c.amount} end
        end
        s.caps=keep
    end
    local function used(s)
        local n=0
        for _,c in ipairs(s.caps) do n=n+c.amount end
        return n
    end

    -- The setting of this save: true or false (false when the file cannot be read).
    function self.on() local s=load() return s~=nil and s.on end
    function self.set(on)
        local s,why=edit()
        if not s then return false,why end
        s.on=on and true or false
        return save(s)
    end
    -- Respawn seeds paid in the last hour (0 to CAP).
    function self.used()
        local s=load()
        if not s then return 0 end
        local c={caps=s.caps}
        prune(c,io.now())
        return used(c)
    end
    -- Seeds of the open events, not yet paid.
    function self.open()
        local s=load()
        local n=0
        for _,e in ipairs(s and s.kills or {}) do n=n+e.amount end
        return n
    end

    -- The last {run, seq} taken: run id and seq, or nil when the file cannot be read.
    function self.took()
        local s=load()
        if s then return s.run,s.seq end
    end
    -- Marks the events of DLL run run up to seq as taken without taking them (they belong to another save). Never
    -- moves back within the same run. True, or false and why.
    function self.skip(run,seq)
        run,seq=int(run,0),int(seq,0)
        if not (run and seq) then return false,'the DLL run id or seq is not a whole number' end
        local s,why=edit()
        if not s then return false,why end
        if s.run==run and s.seq>=seq then return true end
        s.run,s.seq=run,seq
        return save(s)
    end

    -- Takes the DLL's kill events {seq, tier 1-3, boss 0|1, id, index} of DLL run run, oldest first (the status ring's
    -- order): those after the last {run, seq} taken, in one file write with their amounts. Returns the events taken
    -- (each with its amount) and the count of bad events skipped, or nil and why when the file cannot be read or
    -- written (nothing taken then).
    function self.take(run,events)
        run=int(run,0)
        if not run then return nil,'the DLL run id is not a whole number' end
        if type(events)~='table' then return nil,'the events are not a list' end
        local s,why=load()
        if not s then return nil,why end
        -- Nothing after the last {run, seq} taken (each pass after a kill sees the same ring): no copy of the state.
        local from,new=s.run==run and s.seq or 0,false
        for _,ev in ipairs(events) do
            local q=int(ev.seq,1)
            if not q or q>from then new=true break end
        end
        if not new then return {},0 end
        s,why=edit()
        if not s then return nil,why end
        local now=io.now()
        prune(s,now)
        local got,skipped,seq=0,0,s.run==run and s.seq or 0
        local taken={}
        for _,ev in ipairs(events) do
            local q,tier,id,index=int(ev.seq,1),int(ev.tier,1,3),int(ev.id,0),int(ev.index,0)
            local boss=ev.boss==1 or ev.boss==true
            if not (q and tier and id and index and (boss or ev.boss==0 or ev.boss==false)) then
                skipped=skipped+1
            elseif q>seq then
                seq=q
                local key=id..'.'..index
                local full=boss and 10*tier or tier
                local amount=full
                if s.first[key] then
                    amount=math.max(0,math.min(full,Pay.CAP-used(s)))
                    if amount>0 then s.caps[#s.caps+1]={t=now,amount=amount} end
                else
                    s.first[key]=true
                    s.firsts[#s.firsts+1]=key
                end
                local e={seq=q,tier=tier,boss=boss,key=key,amount=amount}
                s.kills[#s.kills+1]=e
                taken[#taken+1]=e
                got=got+1
            end
        end
        s.run,s.seq=run,seq
        if got>0 then
            local ok,w=save(s)
            if not ok then return nil,w end
        end
        return taken,skipped
    end

    -- Pays the open events through pay(key, amount) (sp_world.pay): the unnumbered ones become batch next=<n> in one
    -- write before any ledger call; a batch of 0 seeds is done without a call. Then each numbered batch, oldest first,
    -- goes to the ledger; its events leave the file once the ledger paid it or says it already paid it. Returns the
    -- seeds paid now, the ledger's last total and why it stopped (the ledger's refusal), or nil, nil and why when the
    -- file cannot be read or written.
    function self.batch(pay)
        local s,why=edit()
        if not s then return nil,nil,why end
        local open,sum={},0
        for _,e in ipairs(s.kills) do if not e.batch then open[#open+1]=e sum=sum+e.amount end end
        if #open>0 then
            if sum==0 then
                local keep={}
                for _,e in ipairs(s.kills) do if e.batch then keep[#keep+1]=e end end
                s.kills=keep
            else
                for _,e in ipairs(open) do e.batch=s.next end
                s.next=s.next+1
            end
            local ok,w=save(s)
            if not ok then return nil,nil,w end
        end
        local paid,total=0,nil
        while true do
            s,why=edit()
            if not s then return nil,nil,why end
            local n,amount
            for _,e in ipairs(s.kills) do
                if not n or e.batch<n then n=e.batch end
            end
            if not n then return paid,total end
            amount=0
            for _,e in ipairs(s.kills) do if e.batch==n then amount=amount+e.amount end end
            local t,w=pay('wt-'..n,amount)
            if not t and w~='already paid' then return paid,total,w end
            if t then paid,total=paid+amount,t end
            local keep={}
            for _,e in ipairs(s.kills) do if e.batch~=n then keep[#keep+1]=e end end
            s.kills=keep
            local ok
            ok,w=save(s)
            if not ok then return nil,nil,w end
        end
    end
    return self
end

return Pay
