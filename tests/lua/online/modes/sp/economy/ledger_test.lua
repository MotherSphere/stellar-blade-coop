-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/ledger.lua: a payout and a purchase each happen exactly once, crash or not.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Ledger=require('online.modes.sp.economy.ledger')
local C=require('online.modes.sp.economy.contract')

-- An in-memory io: files by name and a wallet. f.refuse makes change refuse with that why and f.mark (f.moved: after
-- it changed the wallet), f.raise makes it raise, f.fail_after_change makes the next write after a change fail once.
-- f.fails: the next writes that fail.
local function fake(wallet,ledger)
    local f={files={L=ledger},wallet=wallet,logs={},fails=0}
    f.io={ledger_name='L',bought_name='B',
        points=function() return f.wallet end,
        change=function(d)
            if f.moved then f.wallet=f.wallet+d end
            if f.refuse then return nil,f.refuse,f.mark end
            if f.raise then error('crash') end
            f.wallet=f.wallet+d
            if f.fail_after_change then f.fails=1 end
            return f.wallet
        end,
        read=function(name) return f.files[name] end,
        write=function(name,text)
            if f.fails>0 then f.fails=f.fails-1 return false end
            f.files[name]=text
            return true
        end,
        log=function(m) f.logs[#f.logs+1]=m end}
    f.ledger=Ledger.new(f.io)
    return f
end

-- pay once, then refuse
local f=fake(10)
assert(f.ledger.pay('r1',40)==50 and f.wallet==50)
assert(f.files.L=='pay r1 40 10 done\n',f.files.L)
local v,why=f.ledger.pay('r1',40)
assert(v==nil and why=='already paid' and f.wallet==50)

-- crash after the pending write, before change: settle credits
f=fake(10)
f.raise=true
assert(not pcall(f.ledger.pay,'r1',40))
assert(f.files.L=='pay r1 40 10 pending\n' and f.wallet==10)
v,why=f.ledger.pay('r1',40)
assert(v==nil and why=='already paid')
f.raise=nil
assert(f.ledger.settle()==1 and f.wallet==50)
assert(f.files.L=='pay r1 40 10 done\n',f.files.L)
assert(f.ledger.settle()==0 and f.wallet==50)

-- crash after change, before the done write: settle only marks it done
f=fake(10)
f.fail_after_change=true
v,why=f.ledger.pay('r1',40)
assert(v==nil and why=='ledger not written' and f.wallet==50)
assert(f.files.L=='pay r1 40 10 pending\n')
f.fail_after_change=nil
assert(f.ledger.settle()==1 and f.wallet==50)
assert(f.files.L=='pay r1 40 10 done\n')

-- a pending pay while change refuses stays pending
f=fake(10,'pay r1 40 10 pending\n')
f.refuse='screen is open'
assert(f.ledger.settle()==0 and f.files.L=='pay r1 40 10 pending\n' and f.wallet==10)

-- buy
f=fake(50)
assert(f.ledger.buy('x',15)==35 and f.wallet==35)
assert(C.bought(f.files.B).x and f.files.L=='buy x 15 50 done\n')
v,why=f.ledger.buy('x',15)
assert(v==nil and why=='already bought' and f.wallet==35)

-- a pending buy with the wallet at before was not charged: dropped, not bought
f=fake(50,'buy x 15 50 pending\n')
assert(f.ledger.settle()==1 and f.wallet==50)
assert(f.files.L=='buy x 15 50 dropped\n' and not C.bought(f.files.B).x)

-- a pending buy with the wallet at before-price was charged: bought, done
f=fake(35,'buy x 15 50 pending\n')
f.files.B='a\n'
assert(f.ledger.settle()==1 and f.wallet==35)
assert(f.files.L=='buy x 15 50 done\n' and f.files.B=='a\nx\n')

-- any other count: unclear, logged, nothing changed
f=fake(33,'pay r9 40 10 pending\nbuy y 15 10 pending\n')
assert(f.ledger.settle()==2 and f.wallet==33 and f.files.B==nil)
assert(f.files.L=='pay r9 40 10 unclear\nbuy y 15 10 unclear\n',f.files.L)
assert(#f.logs==2 and f.logs[1]:find('unclear'))

-- an unclear line keeps its key: a second pay, spend or buy of it is refused, so a retry never pays twice
f=fake(165,'pay k1 25 100 unclear\nspend k2 10 100 unclear\nbuy k3 5 100 unclear\n')
v,why=f.ledger.pay('k1',25)
assert(v==nil and why=='already paid' and f.wallet==165,why)
v,why=f.ledger.spend('k2',10)
assert(v==nil and why=='already bought' and f.wallet==165,why)
v,why=f.ledger.buy('k3',5)
assert(v==nil and why=='already bought' and f.wallet==165 and f.files.B==nil,why)
-- a pending pay that settle makes unclear (the wallet moved by something else) is not paid again
f=fake(165,'pay k1 25 100 pending\n')
v,why=f.ledger.pay('k1',25)
assert(v==nil and why=='already paid' and f.wallet==165,why)
assert(f.ledger.settle()==1 and f.files.L=='pay k1 25 100 unclear\n')
v,why=f.ledger.pay('k1',25)
assert(v==nil and why=='already paid' and f.wallet==165 and f.files.L=='pay k1 25 100 unclear\n',why)

-- change refuses: nil with its why, no pending line left
f=fake(10)
f.refuse='screen is open'
v,why=f.ledger.pay('r1',40)
assert(v==nil and why=='screen is open' and f.wallet==10)
assert(#C.ledger(f.files.L)==0)
v,why=f.ledger.buy('x',5)
assert(v==nil and why=='screen is open' and #C.ledger(f.files.L)==0 and f.files.B==nil)

-- change refuses after the wallet moved: the line stays pending for settle
f=fake(10)
f.refuse,f.moved='not written',true
v,why=f.ledger.pay('r1',40)
assert(v==nil and why=='not written' and f.files.L=='pay r1 40 10 pending\n')
f.refuse,f.moved=nil,nil
assert(f.ledger.settle()==1 and f.wallet==50 and f.files.L=='pay r1 40 10 done\n')

-- a new change waits while another line is pending: settle first, refuse while one stays pending
f=fake(10,'pay r1 40 10 pending\n')
f.refuse='screen is open'
v,why=f.ledger.buy('x',15)
assert(v==nil and why=='a payout or purchase is still being settled: try again in a moment' and f.wallet==10
    and f.files.B==nil,why)
assert(f.files.L=='pay r1 40 10 pending\n',f.files.L)
f.refuse=nil
assert(f.ledger.buy('x',15)==35 and f.wallet==35 and C.bought(f.files.B).x)
assert(f.files.L=='pay r1 40 10 done\nbuy x 15 50 done\n',f.files.L)

-- a line that cannot be read: settle, pay and buy change nothing and say the ledger needs a look
local BAD='pay r1 40 10 pending\npay r2 5 6 pen\n'
f=fake(10,BAD)
local n
n,why=f.ledger.settle()
assert(n==0 and why:find('needs a look') and f.wallet==10 and f.files.L==BAD,why)
v,why=f.ledger.pay('r3',40)
assert(v==nil and why:find('needs a look') and f.wallet==10,why)
v,why=f.ledger.buy('x',5)
assert(v==nil and why:find('needs a look') and f.wallet==10 and f.files.B==nil and f.files.L==BAD,why)
assert(#f.logs==0)

-- a payout of 0: the done line at once, change never called
f=fake(10)
f.raise=true
assert(f.ledger.pay('r1',0)==10 and f.wallet==10 and f.files.L=='pay r1 0 10 done\n',f.files.L)
v,why=f.ledger.pay('r1',0)
assert(v==nil and why=='already paid')

-- a file or a wallet not written is marked 'unwritten', whatever the why says; other refusals are not
local mark
f=fake(10)
f.fail_after_change=true
v,why,mark=f.ledger.pay('r1',40)
assert(v==nil and mark=='unwritten',why)
f=fake(10)
f.fails=1
v,why,mark=f.ledger.pay('r1',40)
assert(v==nil and mark=='unwritten' and f.wallet==10,why)
f=fake(10)
f.refuse,f.mark='the disk said no','unwritten'
v,why,mark=f.ledger.pay('r1',40)
assert(v==nil and why=='the disk said no' and mark=='unwritten',why)
f.refuse,f.mark='screen is open',nil
v,why,mark=f.ledger.pay('r1',40)
assert(v==nil and mark==nil,why)
-- spend: a buy with no bought list
f=fake(50)
assert(f.ledger.spend('w1',10)==40 and f.wallet==40 and f.files.B==nil)
assert(f.files.L=='spend w1 10 50 done\n',f.files.L)
v,why=f.ledger.spend('w1',10)
assert(v==nil and why=='already bought' and f.wallet==40)
-- the same key as a pay line is a separate line
assert(f.ledger.pay('w1',10)==50 and f.wallet==50)

-- spend refused by the wallet: no line left, nothing bought
f=fake(50)
f.refuse='screen is open'
v,why=f.ledger.spend('w1',10)
assert(v==nil and why=='screen is open' and f.wallet==50 and #C.ledger(f.files.L)==0 and f.files.B==nil)

-- a pending spend is settled as a buy with no bought list: charged is done, not charged is dropped
f=fake(40,'spend w1 10 50 pending\n')
assert(f.ledger.settle()==1 and f.wallet==40 and f.files.L=='spend w1 10 50 done\n' and f.files.B==nil)
f=fake(50,'spend w1 10 50 pending\n')
local _,_,paid=f.ledger.settle()
assert(f.wallet==50 and f.files.L=='spend w1 10 50 dropped\n' and f.files.B==nil and #paid==0,f.files.L)
f=fake(33,'spend w1 10 50 pending\n')
assert(f.ledger.settle()==1 and f.wallet==33 and f.files.L=='spend w1 10 50 unclear\n')

-- a crash after the pending spend write: settle with the wallet untouched drops it, never charges
f=fake(50)
f.raise=true
assert(not pcall(f.ledger.spend,'w1',10))
f.raise=nil
assert(f.ledger.settle()==1 and f.wallet==50 and f.files.L=='spend w1 10 50 dropped\n')

-- a rewrite keeps only the newest WORLD_KEEP done world tier lines; other lines all stay, a pending world line too
local text={'pay r1 40 0 done\n'}
for n=1,Ledger.WORLD_KEEP+5 do text[#text+1]='pay wt-'..n..' 1 0 done\n' end
text[#text+1]='pay wt-999 1 0 unclear\nbuy x 5 0 done\n'
f=fake(10,table.concat(text))
assert(f.ledger.pay('wt-'..(Ledger.WORLD_KEEP+6),1)==11)
local kept=C.ledger(f.files.L)
assert(#kept==1+Ledger.WORLD_KEEP+2,#kept)
assert(kept[1].key=='r1' and kept[2].key=='wt-7' and kept[#kept].key=='wt-'..(Ledger.WORLD_KEEP+6),kept[2].key)
assert(f.files.L:find('pay wt-999 1 0 unclear\nbuy x 5 0 done\n',1,true))
print('ledger_test ok')
