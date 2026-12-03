-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/pay.lua: the per-save journal pays each kill once, first kills in full, respawn kills under the cap.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Pay=require('fight.tiers.pay')

-- An in-memory io: one file and a clock. f.fails: the next writes that fail.
local function fake(text)
    local f={file=text,t=1000000,fails=0,writes=0}
    f.io={
        read=function() return f.file end,
        write=function(s)
            if f.fails>0 then f.fails=f.fails-1 return false end
            f.file=s
            f.writes=f.writes+1
            return true
        end,
        now=function() return f.t end,
    }
    f.pay=Pay.new(f.io)
    return f
end
local function ev(seq,tier,boss,id,index) return {seq=seq,tier=tier,boss=boss,id=id,index=index} end
-- A ledger fake: pays a key once, as ledger.lua does.
local function ledger()
    local l={paid={},total=0,calls=0}
    l.pay=function(key,amount)
        l.calls=l.calls+1
        if l.refuse then return nil,l.refuse end
        if l.paid[key] then return nil,'already paid' end
        l.paid[key]=amount
        l.total=l.total+amount
        if l.crash then error('crash') end
        return l.total
    end
    return l
end
local function sum(list) local n=0 for _,e in ipairs(list) do n=n+e.amount end return n end

-- default off; a save with no file is off; the setting round trips
local f=fake(nil)
assert(f.pay.on()==false)
assert(f.pay.set(true))
assert(f.pay.on()==true and Pay.new(f.io).on()==true)
assert(f.file:match('^version=1\n') and f.file:find('\non=1\n'),f.file)
assert(f.pay.set(false) and Pay.new(f.io).on()==false)

-- first kills pay in full: tier n pays n, a boss 10 x tier
f=fake(nil)
local got=f.pay.take(7,{ev(1,2,0,11,0),ev(2,3,1,12,0)})
assert(#got==2 and got[1].amount==2 and got[2].amount==30)
assert(f.pay.open()==32)

-- exactly once over a reload: the same run and seq are not taken twice
local again=Pay.new(f.io)
got=again.take(7,{ev(1,2,0,11,0),ev(2,3,1,12,0)})
assert(#got==0 and again.open()==32)
got=again.take(7,{ev(2,3,1,12,0),ev(3,1,0,13,0)})
assert(#got==1 and got[1].seq==3 and again.open()==33)
-- a ring with nothing new (the 250 ms pass after a kill): nothing taken, the state not copied or parsed, no clock read
local nows=0
local clock=f.io.now
f.io.now=function() nows=nows+1 return clock() end
got,why=again.take(7,{ev(2,3,1,12,0),ev(3,1,0,13,0)})
assert(#got==0 and why==0 and nows==0 and again.open()==33,nows)
f.io.now=clock
-- a new DLL run numbers from 1 again: its events are taken
got=again.take(8,{ev(1,1,0,14,0)})
assert(#got==1 and again.open()==34)

-- the run id as text (a status-line parse) is the same run: nothing is taken twice over a reload
f=fake(nil)
assert(#f.pay.take('7',{ev(1,1,0,1,0),ev(2,1,0,2,0)})==2)
assert(f.file:find('\ntook=7|2\n'),f.file)
assert(#Pay.new(f.io).take('7',{ev(1,1,0,1,0),ev(2,1,0,2,0)})==0)
assert(#Pay.new(f.io).take(7,{ev(1,1,0,1,0),ev(2,1,0,2,0)})==0)
-- a run id that is not a whole number, or events that are not a list: nothing taken, the file unchanged
local before,writes=f.file,f.writes
for _,bad in ipairs({{nil},{1.5},{'x'},{-1},{7,nil},{7,'x'}}) do
    local r,w=f.pay.take(bad[1],bad[2])
    assert(r==nil and w,tostring(bad[1]))
end
assert(f.file==before and f.writes==writes)
assert(f.pay.batch(ledger().pay)==2) -- the file still reads

-- a bad event is skipped and counted
f=fake(nil)
local skipped
got,skipped=f.pay.take(1,{ev(1,4,0,1,0),ev(2,0,0,1,0),ev(3,1,2,1,0),{seq=4},ev(5,1,0,1,0)})
assert(#got==1 and skipped==4)

-- respawn kills share 50 per rolling hour; over the cap pays the rest, then 0
f=fake(nil)
assert(f.pay.take(1,{ev(1,3,0,5,1)})[1].amount==3) -- first kill: full, not capped
assert(f.pay.used()==0)
local amounts={}
for s=2,18 do amounts[#amounts+1]=f.pay.take(1,{ev(s,3,0,5,1)})[1].amount end
-- 16 x 3 = 48, then 2 of 3, then 0
for i=1,16 do assert(amounts[i]==3) end
assert(amounts[17]==2,amounts[17])
assert(f.pay.used()==50)
got=f.pay.take(1,{ev(19,3,1,5,1)}) -- a boss respawn kill: 0 at the cap
assert(got[1].amount==0)
assert(f.pay.used()==50)
-- the cap holds over a reload and rolls off after an hour
assert(Pay.new(f.io).used()==50)
f.t=f.t+3599
assert(f.pay.used()==50)
f.t=f.t+1
assert(f.pay.used()==0)
assert(f.pay.take(1,{ev(20,2,0,5,1)})[1].amount==2 and f.pay.used()==2)
-- the clock goes back: a cap line from the future counts as now and stays in the file
f.t=f.t-10
assert(f.pay.used()==2)
f.t=f.t+10
-- old cap lines leave the file
assert(select(2,f.file:gsub('\ncap=',''))==1,f.file)

-- a write while the clock is back keeps the cap: the next respawn kill still pays 0
f=fake(nil)
assert(f.pay.take(1,{ev(1,3,0,5,1)})[1].amount==3)
for s=2,18 do f.pay.take(1,{ev(s,3,0,5,1)}) end
assert(f.pay.used()==50)
f.t=f.t-1
assert(f.pay.take(1,{ev(19,1,0,6,1)})[1].amount==1) -- a first kill: forces a write
f.t=f.t+1
assert(f.pay.used()==50)
assert(Pay.new(f.io).used()==50)
assert(f.pay.take(1,{ev(20,3,1,5,1)})[1].amount==0)

-- the batch: one ledger line wt-<n> per batch, done events leave the file
f=fake(nil)
local l=ledger()
f.pay.take(1,{ev(1,1,0,1,0),ev(2,2,0,2,0)})
local paid,total=f.pay.batch(l.pay)
assert(paid==3 and total==3 and l.paid['wt-1']==3 and l.calls==1)
assert(f.pay.open()==0 and not f.file:find('kill='))
assert(f.file:find('\nnext=2\n'),f.file)
-- nothing open: no call
assert(f.pay.batch(l.pay)==0 and l.calls==1)
-- the next batch gets the next number, after a reload too
f.pay.take(1,{ev(3,1,0,3,0)})
assert(Pay.new(f.io).batch(l.pay)==1 and l.paid['wt-2']==1)

-- a batch of 0 makes no ledger call and is done
f=fake(nil)
l=ledger()
f.pay.take(1,{ev(1,1,0,1,0)})
f.pay.batch(l.pay)
for s=2,60 do f.pay.take(1,{ev(s,1,0,1,0)}) end -- 50 capped seeds, then 0s
f.pay.batch(l.pay)
assert(l.total==51)
f.pay.take(1,{ev(61,1,0,1,0)})
assert(f.pay.open()==0 and f.file:find('kill='))
local calls=l.calls
assert(f.pay.batch(l.pay)==0 and l.calls==calls and not f.file:find('kill='))
assert(f.file:find('\nnext=3\n'),f.file)

-- the ledger refuses (busy): the batch stays with its number and pays later under the same key
f=fake(nil)
l=ledger()
f.pay.take(1,{ev(1,2,0,1,0)})
l.refuse='a Survival Protocol trip is on'
local why
paid,total,why=f.pay.batch(l.pay)
assert(paid==0 and total==nil and why=='a Survival Protocol trip is on')
assert(f.file:find('kill=1|2|0|1.0|2|1\n'),f.file)
-- a kill taken meanwhile goes into the next batch, not into the numbered one
f.pay.take(1,{ev(2,3,0,2,0)})
l.refuse=nil
paid=f.pay.batch(l.pay)
assert(paid==5 and l.paid['wt-1']==2 and l.paid['wt-2']==3 and f.pay.open()==0)

-- a crash after the ledger paid, before the journal marked it: the retry gets 'already paid' and marks it done
f=fake(nil)
l=ledger()
f.pay.take(1,{ev(1,3,0,1,0)})
l.crash=true
assert(not pcall(f.pay.batch,l.pay))
l.crash=nil
local p2=Pay.new(f.io)
assert(p2.open()==3)
paid=p2.batch(l.pay)
assert(paid==0 and l.total==3 and p2.open()==0 and not f.file:find('kill='))

-- a failed write takes nothing and pays nothing: the file keeps its old state
f=fake(nil)
l=ledger()
f.fails=1
got,why=f.pay.take(1,{ev(1,1,0,1,0)})
assert(got==nil and why)
assert(f.pay.open()==0)
got=f.pay.take(1,{ev(1,1,0,1,0)}) -- not marked taken: taken now
assert(#got==1)
f.fails=1
paid,total,why=f.pay.batch(l.pay)
assert(paid==nil and why and l.calls==0) -- the batch number was not written: no ledger call
assert(f.pay.batch(l.pay)==1 and l.paid['wt-1']==1)

-- file round trip
f=fake(nil)
f.pay.set(true)
f.pay.take(4,{ev(9,2,1,7,3)})
f.pay.take(4,{ev(10,2,1,7,3)})
local text=f.file
assert(text==table.concat({'version=1','on=1','took=4|10','next=1','first=7.3','cap='..f.t..'|20',
    'kill=9|2|1|7.3|20|-','kill=10|2|1|7.3|20|-',''},'\n'),text)
local g=fake(text)
assert(g.pay.on()==true and g.pay.open()==40 and g.pay.used()==20)
assert(g.pay.set(true) and g.file==text)

-- a line that does not parse: nothing is written over it
for _,bad in ipairs({'version=1\nkill=x\n','version=2\non=1\n','version=1\nwhat=1\n'}) do
    f=fake(bad)
    local ok,w=f.pay.set(true)
    assert(not ok and w and f.file==bad and f.writes==0,bad)
    assert(f.pay.take(1,{ev(1,1,0,1,0)})==nil and f.file==bad)
    assert(f.pay.batch(ledger().pay)==nil and f.file==bad)
end

-- skip: events up to a seq marked taken without taking them; never back within a run; a bad run refused
f=fake(nil)
assert(f.pay.took()==0)
assert(f.pay.skip(6,4))
local run,seq=f.pay.took()
assert(run==6 and seq==4 and f.file:find('\ntook=6|4\n',1,true))
assert(#f.pay.take(6,{ev(4,1,0,1,0),ev(5,1,0,2,0)})==1)
writes=f.writes
assert(f.pay.skip(6,2) and f.writes==writes and f.file:find('\ntook=6|5\n',1,true))
assert(f.pay.skip(7,1) and f.file:find('\ntook=7|1\n',1,true) and f.pay.open()==1)
assert(not f.pay.skip('x',1) and not f.pay.skip(7,-1))

print('pay_test ok')
