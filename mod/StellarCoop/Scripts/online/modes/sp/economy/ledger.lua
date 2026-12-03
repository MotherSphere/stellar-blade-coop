-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/ledger.lua: pays a run and sells a reward exactly once, crash or not. Each wallet change
-- has a ledger line (pay <run id>, buy <item id> or spend <key>, the amount, the wallet count before, the state). The line is
-- written pending before the change and done after it. settle() decides a pending line by the wallet alone.
local Contract=require('online.modes.sp.economy.contract')
-- UNWRITTEN: pay's and buy's third value when a file or the wallet was not written (the seeds export's change gives
-- the same).
-- WORLD_KEEP: done world tier lines (pay wt-<n>, one each 30 s of fight.tiers' kills) kept by a rewrite, the newest
-- ones. fight.tiers asks a wt-<n> key again only at its next batch, so older ones are never read again.
local Ledger={UNWRITTEN='unwritten',WORLD_KEEP=100}

-- io: points() -> n | nil,why; change(delta) -> total | nil,why[,'unwritten']; read(name) -> text | nil;
-- write(name,text) -> bool; log(m); ledger_name and bought_name: the two file names. change is never pcalled: a raise
-- leaves the line pending.
function Ledger.new(io)
    local self={}
    -- The lines, or nil and why when a line does not parse: a rewrite would drop it, so nothing is written then.
    local function load()
        local list,skipped=Contract.ledger(io.read(io.ledger_name))
        if skipped>0 then
            return nil,string.format('%s needs a look: %d of its lines cannot be read',io.ledger_name,skipped)
        end
        return list
    end
    -- The list written whole, all but the newest WORLD_KEEP done world tier lines: the file stays small to parse.
    local function save(list)
        local world=0
        for _,e in ipairs(list) do
            if e.kind=='pay' and e.state=='done' and e.key:match('^wt%-%d+$') then world=world+1 end
        end
        if world>Ledger.WORLD_KEEP then
            local keep,cut={},world-Ledger.WORLD_KEEP
            for _,e in ipairs(list) do
                if cut>0 and e.kind=='pay' and e.state=='done' and e.key:match('^wt%-%d+$') then cut=cut-1
                else keep[#keep+1]=e end
            end
            list=keep
        end
        return io.write(io.ledger_name,Contract.ledger_text(list))
    end
    local function own(id)
        local set=Contract.bought(io.read(io.bought_name))
        set[id]=true
        return io.write(io.bought_name,Contract.bought_text(set))
    end
    local function text(e) return string.format('ledger: %s %s %d, before %d',e.kind,e.key,e.amount,e.before) end

    -- A pending line's new state by the wallet count now, or nil when it cannot be decided yet.
    local function decide(e,now)
        if now==e.before+(e.kind=='pay' and e.amount or -e.amount) then
            if e.kind=='buy' and not own(e.key) then return nil end
            return 'done'
        elseif now==e.before then
            if e.kind~='pay' then return 'dropped' end
            if not io.change(e.amount) then return nil end
            return 'done'
        end
        return 'unclear'
    end

    -- Settles every pending line, oldest first; stops at the first one that cannot be decided yet. Returns the count,
    -- or 0 and why when a line does not parse. The third value lists the pay lines it made done: {key, amount}.
    function self.settle()
        local list,why=load()
        if not list then return 0,why end
        local n,paid=0,{}
        for _,e in ipairs(list) do
            if e.state=='pending' then
                local now=io.points()
                local state=now and decide(e,now)
                if not state then break end
                e.state=state
                if not save(list) then break end
                io.log(string.format('%s, wallet was %d: %s',text(e),now,state=='unclear' and 'unclear, nothing changed' or state))
                n=n+1
                if e.kind=='pay' and state=='done' then paid[#paid+1]={key=e.key,amount=e.amount} end
            end
        end
        return n,nil,paid
    end

    local function step(kind,key,amount)
        local list,why=load()
        if not list then return nil,why end
        -- Only a dropped line frees its key. An unclear one may have changed the wallet: a second line could pay twice.
        for _,e in ipairs(list) do
            if e.kind==kind and e.key==key and e.state~='dropped' then
                return nil,kind=='pay' and 'already paid' or 'already bought'
            end
        end
        -- settle() reads a pending line by the wallet alone: a second change while one is pending makes it unclear.
        self.settle()
        list,why=load()
        if not list then return nil,why end
        for _,e in ipairs(list) do
            if e.state=='pending' then
                return nil,'a payout or purchase is still being settled: try again in a moment'
            end
        end
        local before
        before,why=io.points()
        if not before then return nil,why end
        -- A payout of 0 (a quit, a run with no wave) changes no wallet: its line is done at once.
        local e={kind=kind,key=key,amount=amount,before=before,state=kind=='pay' and amount==0 and 'done' or 'pending'}
        list[#list+1]=e
        if not save(list) then return nil,'ledger not written',Ledger.UNWRITTEN end
        if e.state=='done' then io.log(text(e)..': done, nothing to change') return before end
        local total,cw,cm=io.change(kind=='pay' and amount or -amount)
        if not total then
            -- Nothing spent while the wallet still holds before: the line goes. Otherwise settle() decides it.
            if io.points()==before then list[#list]=nil save(list) end
            return nil,cw,cm
        end
        if kind=='buy' and not own(key) then return nil,'bought list not written',Ledger.UNWRITTEN end
        e.state='done'
        if not save(list) then return nil,'ledger not written',Ledger.UNWRITTEN end
        io.log(string.format('%s: done = %d',text(e),total))
        return total
    end
    -- A run's payout: the new total, or nil and why, then Ledger.UNWRITTEN when a file or the wallet was not written.
    function self.pay(run,amount) return step('pay',run,amount) end
    -- A reward bought for price, written into the bought list: the new total, or nil and why (and UNWRITTEN, as
    -- pay).
    function self.buy(id,price) return step('buy',id,price) end
    -- Seeds spent on key with nothing bought: settled as a buy, with no bought list. Same returns as buy.
    function self.spend(key,amount) return step('spend',key,amount) end
    return self
end

return Ledger
