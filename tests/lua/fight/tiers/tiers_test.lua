-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/tiers.lua: on, off and held by the rules of the design's 5.5, the tiers set group, the kill intake by
-- run id and seq, the 30 s batches and the notices. Fake status lines, a fake sp_world and in-memory files; neutral
-- numbers and names only.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Tiers=require('fight.tiers.tiers')

local LINES={
    tiers={{tier=1,hp=0.5,atk=0.25,effects={},name='T one'},{tier=2,hp=1,atk=0.5,effects={7},name='T two'},
        {tier=3,hp=2,atk=1,effects={7,8,9},name='T three'}},
    bosses={{tier=1,hp=0.5,atk=0.5,effects={},name='B one'},{tier=2,hp=1,atk=1,effects={5},name='B two'}},
}
local SLOT='slot=coop index=2\nmod=x steamid=42\n'

-- A world with: s.status (the status text), s.mode, s.off, s.open (SP's highest open tier), s.busy (sp_world's why),
-- s.run (another module's run why), s.lines (false: none; a table: these lines), s.tiers_list (SP's tier lines),
-- s.fail (a path whose read fails with code 5); asks in s.asks; notices in s.told; files in s.files.
local function world(status)
    local s={status=status or SLOT..'tiers=off why=none run=5 seen=0 raised=0 kept=0 full=0 tk=-\n',mode='none',
        off=false,open=2,asks={},told={},files={},t=100,now=1000000,paid={},total=0,painted={},stops=0}
    s.world={
        installed=function() return s.installed~=false end,
        lines=function() if s.lines==false then return nil,'no world lines' end return s.lines or LINES end,
        tiers=function()
            if s.tiers_list then return s.tiers_list end
            local out={}
            for t=1,3 do out[t]={tier=t,open=t<=s.open,stage=1,name='S'..t} end
            return out
        end,
        busy=function() return s.busy end,
        pay=function(key,amount)
            if s.busy then return nil,s.busy end
            if s.paid[key] then return nil,'already paid' end
            s.paid[key]=amount
            s.total=s.total+amount
            return s.total
        end,
    }
    s.tiers=Tiers.new({
        status=function() return s.status end,
        ask=function(line)
            if s.refuse then return false,s.refuse end
            s.asks[#s.asks+1]=line
            return true
        end,
        world=s.world,
        runs={function() return s.run end},
        mode=function() return s.mode end,
        off=function() return s.off end,
        files={
            read=function(p)
                if p==s.fail then return nil,'denied',5 end
                if s.files[p]==nil then return nil,'none',2 end
                return s.files[p]
            end,
            write=function(p,text) s.files[p]=text return true end,
            remove=function(p) s.files[p]=nil return true end,
            rename=function(a,b) s.files[b]=s.files[a] s.files[a]=nil return true end,
        },
        folder='F',
        tell=function(build)
            s.told[#s.told+1]=build({tiers={paid='+%d seeds, %d in all (%s)',cap='cap reached'}})
        end,
        log=function() end,
        clock=function() return s.t end,
        now=function() return s.now end,
        paint={tick=function(state,list) s.painted[#s.painted+1]={state=state,list=list} end,
            stop=function() s.stops=s.stops+1 end},
    })
    return s
end
-- The lines go one a pass: a tick here is 8 passes, enough for a whole group.
local function tick(s) for _=1,8 do s.tiers.tick() end end
local FILE='F\\coop-tiers-42-2.txt'
local function asks(s) local a=s.asks s.asks={} return table.concat(a,'\n') end
local GROUP=table.concat({'tiers off','tiers set 1 0.5 0.25 0 0 0','tiers set 2 1 0.5 7 0 0','tiers set 3 2 1 7 8 9',
    'tiers set 4 0.5 0.5 0 0 0','tiers set 5 1 1 5 0 0','tiers on'},'\n')

-- without SP: tiers off once, no journal file written
local s=world()
s.installed=false
tick(s)
assert(asks(s)=='tiers off' and next(s.files)==nil)
-- default on: a save with no file sends the full group once; set(false) writes on=0 and sends tiers off once
s=world()
tick(s)
assert(asks(s)==GROUP)
tick(s)
assert(asks(s)=='')
assert(s.tiers.state().want=='on' and s.tiers.state().save==true and s.tiers.state().open==0)
assert(s.tiers.set(false))
assert(s.files[FILE]:find('\non=0\n') and s.tiers.state().save==false)
tick(s)
assert(asks(s)=='tiers off')
tick(s)
assert(asks(s)=='')
assert(s.tiers.state().want=='off')

-- the setting on: the full group, boss lines only up to SP's highest open tier, then tiers on; once
assert(s.tiers.set(true))
assert(s.files[FILE]:find('\non=1\n') and s.tiers.state().save==true)
tick(s)
assert(asks(s)==GROUP,s.asks)
tick(s)
assert(asks(s)=='')

-- SP opens tier 3 but has no wboss line 3: the same group, nothing sent
s.open=3
tick(s)
assert(asks(s)=='')
-- the lines change (only tier 1 open): the group again without boss line 5
s.open=1
tick(s)
local a=asks(s)
assert(a:find('tiers set 4 0.5',1,true) and not a:find('tiers set 5',1,true) and a:match('^tiers off\n.*tiers on$'))

-- no open tier: no boss line
s.open=0
tick(s)
a=asks(s)
assert(a:find('tiers set 3',1,true) and not a:find('tiers set 4',1,true))
s.open=2
tick(s)
assert(asks(s)==GROUP)

-- a DLL restart (a new run id): the group again
s.status=SLOT..'tiers=on why=none run=6 seen=0 raised=0 kept=0 full=0 tk=-\n'
tick(s)
assert(asks(s)==GROUP)

-- each rule of 5.5 turns it off; it comes back on with the group
local function off_by(set,unset,why)
    set()
    tick(s)
    assert(asks(s)=='tiers off','not off by '..why)
    assert(s.tiers.state().want=='off' and s.tiers.state().why==why,tostring(s.tiers.state().why)..' vs '..why)
    unset()
    tick(s)
    assert(asks(s)==GROUP,'not back after '..why)
end
off_by(function() s.installed=false end,function() s.installed=nil end,'Survival Protocol is not installed')
off_by(function() s.lines=false end,function() s.lines=nil end,'no world lines')
off_by(function() s.mode='host' end,function() s.mode='none' end,'an online session is on')
off_by(function() s.mode=nil end,function() s.mode='none' end,'an online session is on')
off_by(function() s.busy='trip' end,function() s.busy=nil end,'trip')
off_by(function() s.run='a run' end,function() s.run=nil end,'a run')
off_by(function() assert(s.tiers.set(false)) end,function() assert(s.tiers.set(true)) end,'off on this save')
local status=s.status
off_by(function() s.status='slot=main index=0\nmod=x steamid=42\n'..status:match('tiers=[^\n]*\n') end,
    function() s.status=status end,'not a co-op save')

-- coop off: nothing more is sent, the setting is refused
s.off=true
tick(s)
assert(asks(s)=='')
local ok,why=s.tiers.set(false)
assert(not ok and why:find('coop off'),why)
s.off=false

-- the setting is refused off a co-op save and without SP's world lines; the file stays as it was
s.status='slot=main index=0\nmod=x steamid=42\n'..status:match('tiers=[^\n]*\n')
ok,why=s.tiers.set(false)
assert(not ok and why:find('co%-op save'),why)
s.status=status
s.lines=false
ok,why=s.tiers.set(false)
assert(not ok and why=='no world lines',why)
s.lines=nil
assert(s.files[FILE]:find('\non=1\n'))

-- a faulted or missing native line: nothing is sent
-- (run 7 would send the group again if a faulted line counted)
s.status=SLOT..'tiers=faulted why=fault run=7 seen=0 raised=0 kept=0 full=0 tk=-\n'
tick(s)
assert(asks(s)=='' and s.tiers.state().native=='faulted')
s.status=SLOT
tick(s)
assert(asks(s)=='' and s.tiers.state().native==nil)

-- held: the DLL's word and why are reported, the setting stays on
s.status=SLOT..'tiers=held why=zone run=6 seen=3 raised=1 kept=1 full=0 tk=-\n'
tick(s)
assert(s.tiers.state().native=='held' and s.tiers.state().held=='zone' and s.tiers.state().want=='on')
assert(s.tiers.line():match('^tiers: held zone save on, seen 3 raised 1 kills 0, respawn seeds 0/50 this hour$'),
    s.tiers.line())

-- tw=: the way to the nearest raised enemies, nearest first, as the native part orders them
s.status=SLOT..'tiers=on why=none run=6 seen=3 raised=2 kept=2 full=0 tk=- tw=1.0.12.0.3;3.1.40.-5.12\n'
tick(s)
assert(s.tiers.line():match("; nearest raised: tier 1 12 m at 3 o'clock; boss tier 3 40 m at 12 o'clock, 5 m down$"),
    s.tiers.line())
s.status=SLOT..'tiers=on why=none run=6 seen=3 raised=2 kept=2 full=0 tk=- tw=2.0.7.4.9\n'
tick(s)
assert(s.tiers.line():match("; nearest raised: tier 2 7 m at 9 o'clock, 4 m up$"),s.tiers.line())
s.status=SLOT..'tiers=on why=none run=6 seen=3 raised=2 kept=2 full=0 tk=- tw=-\n'
tick(s)
assert(not s.tiers.line():find('nearest',1,true),s.tiers.line())

-- a refused ask is sent again at the next tick
s=world()
assert(s.tiers.set(true))
s.refuse='no link'
tick(s)
assert(asks(s)=='')
s.refuse=nil
tick(s)
assert(asks(s)==GROUP)
-- one line a pass, the group in order; a refusal mid-group logged once, then the same line again
local keep_s=s
s=world()
local logs={}
s.tiers=Tiers.new({status=function() return s.status end,
    ask=function(line) if s.refuse then return false,s.refuse end s.asks[#s.asks+1]=line return true end,
    world=s.world,runs={},mode=function() return s.mode end,off=function() return false end,
    files={read=function() return 'version=1\non=1\ntook=5|0\nnext=1\n' end,write=function() return true end,
        remove=function() return true end,rename=function() return true end},
    folder='F',tell=function() end,log=function(m) logs[#logs+1]=m end,clock=function() return s.t end,
    now=function() return s.now end})
local want={}
for l in GROUP:gmatch('[^\n]+') do want[#want+1]=l end
s.tiers.tick() s.tiers.tick()
assert(asks(s)==want[1]..'\n'..want[2])
s.refuse='no link'
s.tiers.tick() s.tiers.tick()
assert(asks(s)=='' and #logs==1 and logs[1]:find(want[3],1,true),#logs)
s.refuse=nil
for _=3,#want do s.tiers.tick() end
assert(asks(s)==table.concat(want,'\n',3))
s.tiers.tick()
assert(asks(s)=='')
s=keep_s

-- kill intake by run id and seq: each event taken once, also over a Lua reload
local function line(run,tk) return SLOT..'tiers=on why=none run='..run..' seen=9 raised=3 kept=1 full=0 tk='..tk..'\n' end
s.status=line(6,'1.2.0.11.0;2.1.1.12.0')
tick(s)
assert(s.files[FILE]:find('kill=1|2|0|11.0|2|-',1,true) and s.files[FILE]:find('kill=2|1|1|12.0|10|-',1,true))
assert(s.tiers.line():find('kills 2,',1,true),s.tiers.line())
assert(s.tiers.state().open==12,s.tiers.state().open)
tick(s)
local again=world(line(6,'1.2.0.11.0;2.1.1.12.0;3.3.0.13.0'))
again.files=s.files
tick(again)
local n=0
for _ in again.files[FILE]:gmatch('\nkill=') do n=n+1 end
assert(n==3,again.files[FILE])
-- a new run id starts from seq 1 again
again.status=line(7,'1.1.0.14.0')
tick(again)
assert(again.files[FILE]:find('kill=1|1|0|14.0|1|-',1,true))
-- events are taken while the setting is off and during coop off (raised actors' kills still pay)
assert(again.tiers.set(false))
again.status=line(7,'1.1.0.14.0;2.1.0.15.0')
again.off=true
tick(again)
assert(again.files[FILE]:find('kill=2|1|0|15.0|1|-',1,true))
-- a bad event is skipped, the good ones taken
again.off=false
again.status=line(7,'2.1.0.15.0;x.1.0.16.0;3.9.0.17.0;4.2.0.18.0')
tick(again)
assert(again.files[FILE]:find('kill=4|2|0|18.0|2|-',1,true) and not again.files[FILE]:find('17.0',1,true))

-- the batch: every 30 s, not during coop off, one notice with the highest tier's SP name
s=world()
assert(s.tiers.set(true))
tick(s)
s.status=line(6,'1.2.0.11.0;2.3.0.12.0')
tick(s)
assert(next(s.paid)==nil)
s.off=true
s.t=s.t+31
tick(s)
assert(next(s.paid)==nil)
s.off=false
tick(s)
assert(s.paid['wt-1']==5 and s.total==5)
assert(s.told[1]=='+5 seeds, 5 in all (T three)',s.told[1])
assert(not s.files[FILE]:find('\nkill='))
s.status=line(6,'1.2.0.11.0;2.3.0.12.0;3.1.1.13.0')
tick(s)
s.t=s.t+10
tick(s)
assert(next(s.paid,'wt-1')==nil) -- 10 s: not yet
-- pay() pays now
local paid=s.tiers.pay()
assert(paid==10 and s.paid['wt-2']==10 and s.told[2]=='+10 seeds, 15 in all (B one)',s.told[2])
-- a busy sp_world: nothing paid, the events stay
s.status=line(6,'4.1.0.14.0')
tick(s)
s.busy='trip'
s.t=s.t+31
tick(s)
assert(s.paid['wt-3']==nil and s.files[FILE]:find('\nkill=4|',1,true))
s.busy=nil
s.t=s.t+31
tick(s)
assert(s.paid['wt-3']==1)

-- the cap notice: once when a respawn kill finds the hour's cap used up
s=world()
tick(s)
s.status=line(6,'1.3.1.11.0;2.3.1.11.0;3.3.1.11.0')
tick(s) -- 30 first, 30 respawn, 20 respawn (cap 50)
s.status=line(6,'4.3.1.11.0;5.3.1.11.0')
tick(s) -- 0, 0
local caps=0
for _,t in ipairs(s.told) do if t=='cap reached' then caps=caps+1 end end
assert(caps==1,#s.told)
assert(s.tiers.line():find('respawn seeds 50/50',1,true),s.tiers.line())

-- a 0-seed event is never the notice's name: after a Lua reload with 80 seeds open, a capped boss kill (0 seeds)
local first=world()
tick(first)
first.status=line(6,'1.3.1.11.0;2.3.1.11.0;3.3.1.11.0')
tick(first)
s=world(line(6,'1.3.1.11.0;2.3.1.11.0;3.3.1.11.0;4.3.1.11.0'))
s.files=first.files
tick(s)
assert(s.files[FILE]:find('kill=4|3|1|11.0|0|-',1,true),s.files[FILE])
s.t=s.t+31
tick(s)
assert(s.told[#s.told]=='+80 seeds, 80 in all ()',s.told[#s.told])

-- no batch while nothing is open: events after 30 s idle pay at the next tick
s=world()
tick(s)
s.t=s.t+31
tick(s)
s.status=line(6,'1.1.0.11.0')
tick(s)
assert(s.paid['wt-1']==1)

-- coop off: pay() is refused, nothing paid
s=world()
tick(s)
s.status=line(6,'1.1.0.11.0')
tick(s)
s.off=true
local paid2,why2=s.tiers.pay()
assert(paid2==nil and why2:find('coop off') and next(s.paid)==nil,why2)

-- with no file, its .tmp is read
s=world()
s.files[FILE..'.tmp']='version=1\non=1\ntook=5|0\nnext=1\n'
tick(s)
assert(asks(s)==GROUP,s.asks)
-- any other read error raises: the file is never written over
s=world()
s.fail=FILE
local okr,e=pcall(s.tiers.tick)
assert(not okr and tostring(e):find('not read',1,true),tostring(e))
assert(s.files[FILE]==nil)

-- boss lines stop at SP's highest open tier of 1-3: tier 4 open, tier 3 closed gives boss lines 1 and 2
s=world()
s.lines={tiers=LINES.tiers,bosses={LINES.bosses[1],LINES.bosses[2],LINES.bosses[2],LINES.bosses[2]}}
s.tiers_list={{tier=1,open=true},{tier=2,open=true},{tier=3,open=false},{tier=4,open=true}}
assert(s.tiers.set(true))
tick(s)
assert(asks(s)==GROUP,s.asks)

-- a small rate is sent in plain digits
s=world()
s.lines={tiers={{hp=0.00001,atk=1.5,effects={}},LINES.tiers[2],LINES.tiers[3]},bosses={}}
s.open=0
assert(s.tiers.set(true))
tick(s)
assert(asks(s):find('\ntiers set 1 0.00001 1.5 0 0 0\n',1,true))

-- a save change with the same native ring: the events of the save before are not taken again
s=world()
tick(s)
s.status=line(6,'1.2.0.11.0;2.1.1.12.0')
tick(s)
s.t=s.t+31
tick(s)
assert(s.paid['wt-1']==12)
local SLOT3='slot=coop index=3\nmod=x steamid=42\n'
local FILE3='F\\coop-tiers-42-3.txt'
local function on3(tk) return SLOT3..line(6,tk):match('tiers=[^\n]*\n') end
s.status=on3('1.2.0.11.0;2.1.1.12.0')
tick(s)
assert(s.files[FILE3]:find('\ntook=6|2\n',1,true) and not s.files[FILE3]:find('\nkill='),s.files[FILE3])
-- its own kills are taken; back on the first save, they are not taken there
s.status=on3('1.2.0.11.0;2.1.1.12.0;3.1.0.13.0')
tick(s)
assert(s.files[FILE3]:find('kill=3|1|0|13.0|1|-',1,true))
s.status=line(6,'1.2.0.11.0;2.1.1.12.0;3.1.0.13.0')
tick(s)
assert(not s.files[FILE]:find('\nkill=') and s.files[FILE]:find('\ntook=6|3\n',1,true),s.files[FILE])
-- a Lua reload on a save whose file holds another run: the ring's events are not taken
local fresh=world(line(6,'1.2.0.11.0'))
tick(fresh)
assert(fresh.files[FILE]:find('\ntook=6|1\n',1,true) and not fresh.files[FILE]:find('\nkill='),fresh.files[FILE])

-- force: 1-3 and boss
asks(s)
assert(s.tiers.force('2') and asks(s)=='tiers force 2')
assert(s.tiers.force('boss') and asks(s)=='tiers force 4')
assert(not s.tiers.force('4') and not s.tiers.force('x') and asks(s)=='')

-- tc=: the colour list goes to paint each tick with the native state; none without a line; coop off stops paint
s=world(SLOT..'tiers=on why=none run=6 seen=3 raised=2 kept=2 full=0 tk=- tw=- tc=1.0.1a2b3c;3.1.7ff6aa00\n')
s.tiers.tick()
local got=s.painted[1]
assert(#s.painted==1 and got.state=='on' and #got.list==2)
assert(got.list[1].tier==1 and got.list[1].boss==false and got.list[1].addr==0x1a2b3c)
assert(got.list[2].tier==3 and got.list[2].boss==true and got.list[2].addr==0x7ff6aa00)
s.status=SLOT..'tiers=held why=zone run=6 seen=3 raised=2 kept=2 full=0 tk=- tw=- tc=-\n'
s.tiers.tick()
assert(s.painted[2].state=='held' and #s.painted[2].list==0)
s.status=SLOT
s.tiers.tick()
assert(s.painted[3].state==nil and #s.painted[3].list==0 and s.stops==0)
s.off=true
s.tiers.tick()
assert(#s.painted==3 and s.stops==1)

print('ok')
