-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/tiers.lua: world tiers' flow, ticked every 250 ms. It decides on or off and sends the native part
-- (native/src/fight/tiers/tiers.h) its lines, one a pass: on a change, `tiers off` (which drops the native part's
-- lines), one `tiers set <n> <hp> <atk> <e1> <e2> <e3>` per SP world line (1-3 the tier enemies, 4-6 the boss lines up
-- to SP's highest open tier), then `tiers on`. Off: `tiers off`. The native part holds new rolls by itself (net mode, zone,
-- theater, photo mode, map load) and says so in its status line: held. It takes the kill events of that line into
-- this save's journal (pay.lua) by run id and seq. It pays the open ones every 30 s (or at pay()) through sp_world.
-- The native ring outlives a save change: a journal opened on a save change in this Lua run (or one whose last run is
-- not the native part's) first marks the ring's events as taken, so a kill of the save before is not taken twice.
-- SP's names stay here: the native part gets numbers only.
local Pay=require('fight.tiers.pay')
local Tiers={BATCH=30} -- Seconds between two batches.

-- The status line's tiers field: {state, why, run, seen, raised, kept, full, events, ways, paint}, or nil with none.
-- ways: the nearest raised enemies from tw=, nearest first, {tier, boss, metres, up, hour} (hour 12 ahead of EVE, 3
-- right). paint: the kept actors' characters from tc=, {tier, boss, addr} (paint.lua colours them).
local function parse(status)
    local line=('\n'..(status or '')):match('\ntiers=([^\r\n]*)')
    if not line then return nil end
    local s={state=line:match('^(%a+)'),events={}}
    for k,v in line:gmatch(' (%a+)=(%S+)') do s[k]=v end
    for q,t,b,id,i in (s.tk or ''):gmatch('([^.;]*)%.([^.;]*)%.([^.;]*)%.([^.;]*)%.([^.;]*)') do
        s.events[#s.events+1]={seq=tonumber(q),tier=tonumber(t),boss=tonumber(b),id=tonumber(id),index=tonumber(i)}
    end
    s.kills=tonumber((s.tk or ''):match('(%d+)%.[^;]*$')) or 0
    s.ways={}
    for t,b,m,u,h in (s.tw or ''):gmatch('(%d+)%.(%d+)%.(%d+)%.(%-?%d+)%.(%d+)') do
        s.ways[#s.ways+1]={tier=tonumber(t),boss=b=='1',metres=tonumber(m),up=tonumber(u),hour=tonumber(h)}
    end
    s.paint={}
    for t,b,h in (s.tc or ''):gmatch('(%d+)%.(%d)%.(%x+)') do
        s.paint[#s.paint+1]={tier=tonumber(t),boss=b=='1',addr=math.tointeger(tonumber(h,16))}
    end
    return s
end

-- A rate in plain digits (no exponent), trailing zeros cut. shortcut: below 0.000001 it reads 0, fine for SP's rates.
local function num(x)
    return (string.format('%.6f',x):gsub('0+$',''):gsub('%.$',''))
end
local function set_line(n,l)
    local e=l.effects
    return string.format('tiers set %d %s %s %d %d %d',n,num(l.hp),num(l.atk),e[1] or 0,e[2] or 0,e[3] or 0)
end

-- o: status() the native part's status text; ask(line) true, or false and why; world (online.modes.sp's sp_world:
-- installed(), lines(), tiers(), busy(), pay(key, amount)); runs, a list of functions giving why another mode's run is
-- on (nil when none); mode() the link mode (none, host, guest, nil before the Steam link); off() true after coop off;
-- files (core/link.lua's read, write, remove, rename); folder (the mod's); tell(build) a notice from the text table
-- (its tiers words); log(m); clock() in seconds; now() unix time; paint (optional: paint.lua's tick(state, list) and
-- stop()).
function Tiers.new(o)
    local self={}
    local pay,pay_name -- This save's journal, made again when the save changes.
    local sent -- {text, run}: the last group the native part took.
    local want={on=false,why='not ticked yet'}
    local native -- The last status field read.
    local last_batch=o.clock()
    local best -- The taken event worth most since the last notice: its SP name goes into the notice.
    local capped=false

    -- This save's SteamID and co-op index, as online.modes.sp reads them; nil and why off a co-op save.
    local function ids()
        local raw='\n'..(o.status() or '')
        local index=raw:match('\nslot=coop index=(%d+)')
        if not index then return nil,'not a co-op save' end
        local id=raw:match('\nmod=[^\r\n]* steamid=([1-9]%d*)')
        if not id then return nil,'the Steam link is not ready yet' end
        return id,index
    end
    local function path(name) return o.folder..'\\'..name end
    -- The journal of this save, or nil and why.
    local function journal()
        local id,index=ids()
        if not id then return nil,index end
        local name='coop-tiers-'..id..'-'..index..'.txt'
        if name~=pay_name then
            local p=path(name)
            local new=Pay.new({
                -- With no file, its .tmp: a write removed the file and then failed to rename. Any other open error
                -- raises, so the journal is never written over a file it could not read.
                read=function()
                    local text,e,code=o.files.read(p)
                    if text==nil and code==2 then text,e,code=o.files.read(p..'.tmp') end
                    if text==nil and code~=2 then error(name..' not read: '..tostring(e)) end
                    return text
                end,
                write=function(text)
                    if not o.files.write(p..'.tmp',text) then return false end
                    o.files.remove(p) -- rename never replaces on Windows.
                    return o.files.rename(p..'.tmp',p)==true
                end,
                now=o.now,
            })
            local s=parse(o.status())
            local run=s and math.tointeger(tonumber(s.run))
            if run and (pay_name or new.took()~=run) then
                local top=0
                for _,e in ipairs(s.events) do if e.seq and e.seq>top then top=e.seq end end
                local ok,why=new.skip(run,top)
                if not ok then return nil,why end
            end
            pay_name,pay=name,new
        end
        return pay
    end
    -- SP's lines, or nil and why.
    local function lines()
        local ok,why=o.world.installed()
        if not ok then return nil,why or 'Survival Protocol is not installed' end
        return o.world.lines()
    end
    -- The rules of on (design 5.5): true, or false and why.
    local function decide()
        local w,why=lines()
        if not w then return false,why end
        local p
        p,why=journal()
        if not p then return false,why end
        if not p.on() then return false,'off on this save' end
        if o.mode()~='none' then return false,'an online session is on' end
        why=o.world.busy()
        if why then return false,why end
        for _,run in ipairs(o.runs) do
            why=run()
            if why then return false,why end
        end
        return true,nil,w
    end
    -- The group of lines for SP's world lines w.
    local function group(w)
        local open=0
        for _,t in ipairs(o.world.tiers() or {}) do if t.open and t.tier<=3 and t.tier>open then open=t.tier end end
        local out={'tiers off'}
        for n=1,3 do out[#out+1]=set_line(n,w.tiers[n]) end
        for t=1,open do if w.bosses[t] then out[#out+1]=set_line(t+3,w.bosses[t]) end end
        out[#out+1]='tiers on'
        return table.concat(out,'\n')
    end
    -- One line a pass: the native part takes one request a pass and core/link.lua's queue keeps 8, so a burst would
    -- push out other modules' requests. A new group starts over from its first line (tiers off).
    local outbox -- {text, run, lines, at}: the group being sent, at its next line.
    local said -- The last refused ask's why, logged once.
    local function send(text,run)
        if sent and sent.text==text and sent.run==run then outbox=nil return end
        sent=nil
        if not (outbox and outbox.text==text and outbox.run==run) then
            local lines={}
            for l in text:gmatch('[^\n]+') do lines[#lines+1]=l end
            outbox={text=text,run=run,lines=lines,at=1}
        end
        local l=outbox.lines[outbox.at]
        local ok,why=o.ask(l)
        if not ok then
            why='world tiers: not asked: '..l..': '..tostring(why)
            if why~=said then said=why o.log(why) end
            return
        end
        said=nil
        outbox.at=outbox.at+1
        if outbox.at>#outbox.lines then sent,outbox={text=text,run=run},nil end
    end
    -- The SP name of a taken event.
    local function name_of(e)
        local w=lines()
        local l=w and (e.boss and w.bosses or w.tiers)[e.tier]
        return l and l.name or ('tier '..e.tier)
    end
    -- Takes the status field's new kill events into the journal.
    local function take(p,s)
        if not s.run or #s.events==0 then return end
        local got,why=p.take(s.run,s.events)
        if not got then return o.log('world tiers: kills not taken: '..tostring(why)) end
        if why and why>0 then o.log('world tiers: '..why..' bad kill events skipped') end
        for _,e in ipairs(got) do if e.amount>0 and (not best or e.amount>best.amount) then best=e end end
        local full=p.used()>=Pay.CAP
        if full and not capped and #got>0 then o.tell(function(t) return t.tiers.cap end) end
        capped=full
    end
    local function batch(p)
        last_batch=o.clock()
        local paid,total,why=p.batch(o.world.pay)
        if why then o.log('world tiers: not paid: '..tostring(why)) end
        if paid and paid>0 then
            local name=best and name_of(best) or ''
            o.tell(function(t) return t.tiers.paid:format(paid,total,name) end)
            best=nil
        end
        return paid,why
    end

    function self.tick()
        native=parse(o.status())
        if o.paint then
            if o.off() then o.paint.stop() else o.paint.tick(native and native.state,native and native.paint or {}) end
        end
        -- Without SP no journal is opened or written: the native part gets tiers off and nothing more.
        local p=o.world.installed()==true and journal()
        if p and native then take(p,native) end
        if o.off() then return end
        local on,why,w=decide()
        want={on=on,why=why}
        if native and native.state~='faulted' then send(on and group(w) or 'tiers off',native.run) end
        if p and p.open()>0 and o.clock()-last_batch>=Tiers.BATCH then batch(p) end
    end
    -- coop tiers on|off: the setting of this co-op save. True, or false and why.
    function self.set(on)
        if o.off() then return false,'world tiers: refused after coop off, until the game restarts' end
        local p,why=journal()
        if not p then return false,'world tiers run on a co-op save only' end
        local w
        w,why=lines()
        if not w then return false,why end
        return p.set(on)
    end
    -- coop tiers pay: the open events now. The seeds paid, or nil and why.
    function self.pay()
        if o.off() then return nil,'world tiers: refused after coop off, until the game restarts' end
        local p,why=journal()
        if not p then return nil,why end
        return batch(p)
    end
    -- coop tiers force <1-3|boss>: the next eligible spawn gets it. True, or false and why.
    function self.force(word)
        local n=({['1']=1,['2']=2,['3']=3,boss=4})[word]
        if not n then return false,'world tiers force takes 1, 2, 3 or boss' end
        return o.ask('tiers force '..n)
    end
    -- {want: on|off, why: why off, native: the status word or nil, held: the native part's why while held, save: this
    -- save's setting, open: the seeds of the kills not paid yet}.
    function self.state()
        local p=journal()
        return {want=want.on and 'on' or 'off',why=want.why,native=native and native.state,
            held=native and native.state=='held' and native.why or nil,save=p and p.on() or false,
            open=p and p.open() or 0}
    end
    -- coop tiers' line, then the way to the nearest raised enemies: "tier 1 40 m at 12 o'clock, 5 m up".
    function self.line()
        local n=native or {}
        local p=journal()
        local word=n.state or 'off'
        if word=='held' then word=word..' '..tostring(n.why) end
        local text=string.format('tiers: %s save %s, seen %s raised %s kills %d, respawn seeds %d/%d this hour',word,
            p and p.on() and 'on' or 'off',n.seen or 0,n.raised or 0,n.kills or 0,p and p.used() or 0,Pay.CAP)
        for i,w in ipairs(n.ways or {}) do
            local up=w.up>0 and ', '..w.up..' m up' or w.up<0 and ', '..-w.up..' m down' or ''
            text=text..(i==1 and '; nearest raised: ' or '; ')..(w.boss and 'boss ' or '')..'tier '..w.tier..' '..
                w.metres..' m at '..w.hour.." o'clock"..up
        end
        return text
    end
    return self
end

return Tiers
