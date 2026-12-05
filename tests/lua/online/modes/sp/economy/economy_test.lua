-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/economy.lua: a run's payout from sbo-result.txt, once, on its own save; the console words'
-- bodies; the run request.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Economy=require('online.modes.sp.economy.economy')
local T=require('ui.text').en

local R,L,B,Q='S\\sbo-result.txt','F\\coop-sp-ledger-7656-2.txt','F\\coop-sp-bought-7656.txt','F\\coop-sp-request.txt'
local P='F\\coop-sp-player.txt'
local CATALOGUE='version=1\ncleared=1:2\nitem=col1|1|colour|0|-|Colour 1\nitem=acc1|1|accessory|1|-|Accessory 1\n'
    ..'item=trk2|2|track|0|-|Track 1\n'

-- Files by full path, a wallet behind a fake seeds export, the notices told (in English) and the log.
-- f.refuse makes change refuse with that why and f.mark; f.fail makes every write fail; f.export=nil is Night
-- Operation off. f.writes counts the writes of each path. f.locked: paths that cannot be opened (errno 13).
-- f.norename makes every rename fail, f.noremove every remove. f.raise: a value every read raises. f.busy: Night Operation's why while its
-- shop screen is open or its run is on. f.lobby: an SBO lobby record not closed. f.trip: an SP trip is on.
local function fake()
    -- SP is installed: the catalogue with its SBO mode and one tier (the tick reads nothing without it).
    local f={files={['S\\sbo-catalogue.txt']=CATALOGUE..'sbo=1\ntier=1|1|Stage_one|One\n'},logs={},told={},
        writes={},now=0,wallet=50,status='mod=x steamid=7656\nslot=coop index=2\n'}
    f.export={points=function() return f.wallet end,busy=function() return f.busy end,
        change=function(d)
            if f.refuse then return nil,f.refuse,f.mark end
            f.wallet=f.wallet+d
            return f.wallet
        end}
    f.e=Economy.new({status=function() return f.status end,seeds=function() return f.export end,
        files={read=function(p)
                if f.raise then error(f.raise,0) end
                if f.locked and f.locked[p] then return nil,'locked',13 end
                if f.files[p]==nil then return nil,p..': No such file or directory',2 end
                return f.files[p]
            end,
            write=function(p,text)
                if f.fail then return false end
                f.files[p]=text
                f.writes[p]=(f.writes[p] or 0)+1
                return true
            end,
            remove=function(p)
                if f.noremove then return nil,'denied',13 end
                if f.files[p]==nil then return nil,p..': No such file or directory',2 end
                f.files[p]=nil
                return true
            end,
            rename=function(a,b)
                if f.norename then return nil,'denied' end
                f.files[b],f.files[a]=f.files[a],nil
                return true
            end},
        folder='F',sp_folder='S',lobby=function() return f.lobby end,trip=function() return f.trip end,
        tell=function(build) f.told[#f.told+1]=build(T) end,
        log=function(m) f.logs[#f.logs+1]=m end,clock=function() return f.now end})
    return f
end
local function result(t)
    local kv={version='1',run='r1',steamid='7656',slot='2',tier='1',waves='20',subboss='1',final='1',ended='clear',
        role='solo',open='1'}
    for k,v in pairs(t or {}) do kv[k]=v end
    local out={'version='..kv.version}
    for _,k in ipairs({'run','steamid','slot','tier','waves','subboss','final','ended','role','open'}) do
        out[#out+1]=k..'='..kv[k]
    end
    if kv.joined then out[#out+1]='joined='..kv.joined end
    if kv.kind then out[#out+1]='kind='..kv.kind end
    return table.concat(out,'\n')..'\n'
end
local f
local function logged(text)
    local n=0
    for _,m in ipairs(f.logs) do if m:find(text,1,true) then n=n+1 end end
    return n
end

-- this save's run pays 40 once across three ticks
f=fake()
assert(f.e.ids()=='7656' and select(2,f.e.ids())=='2')
f.files[R]=result()
f.e.tick() f.now=2 f.e.tick() f.now=4 f.e.tick()
assert(f.wallet==90,f.wallet)
assert(#f.told==1 and f.told[1]==T.spseeds.paid:format(40,90),f.told[1])
assert(f.files[L]=='pay r1 40 50 done\n',f.files[L])
-- at most every 2 s: a new run 1 s later waits for the next tick
f.files[R]=result({run='r2',tier='3',waves='5',final='0',ended='fail'})
f.now=5 f.e.tick()
assert(f.wallet==90)
f.now=6 f.e.tick()
assert(f.wallet==110 and f.told[2]==T.spseeds.paid:format(20,110),f.wallet)
-- a paid run with no pending line: while neither file changes the tick parses no ledger; a new line parses again
local Contract=require('online.modes.sp.economy.contract')
local parse,parsed=Contract.ledger,0
Contract.ledger=function(...) parsed=parsed+1 return parse(...) end
f.now=8 f.e.tick()
local first=parsed
f.now=10 f.e.tick() f.now=12 f.e.tick()
assert(first>0 and parsed==first and f.wallet==110,parsed)
f.files[L]=f.files[L]..'pay r0 5 110 pending\n'
f.now=14 f.e.tick()
assert(parsed>first and f.wallet==115,f.wallet)
Contract.ledger=parse

-- another SteamID's run or another co-op slot's is not paid here
for _,other in ipairs({{steamid='1111'},{slot='3'}}) do
    f=fake()
    f.files[R]=result(other)
    f.e.tick()
    assert(f.wallet==50 and #f.told==0 and f.files[L]==nil)
end
-- the other slot's run stays for its own save: loading co-op slot 3 pays it there
f.status='mod=x steamid=7656\nslot=coop index=3\n'
f.now=2 f.e.tick()
assert(f.wallet==90 and f.files['F\\coop-sp-ledger-7656-3.txt']=='pay r1 40 50 done\n',f.wallet)

-- a file of another version is not paid and is logged once; a later good file is read
f=fake()
f.files[R]=result({version='2'})
f.e.tick() f.now=2 f.e.tick() f.now=4 f.e.tick()
assert(f.wallet==50 and #f.told==0 and logged('sbo-result.txt')==1,#f.logs)
f.files[R]=result()
f.now=6 f.e.tick()
assert(f.wallet==90 and #f.told==1 and f.told[1]==T.spseeds.paid:format(40,90),f.wallet)

-- a refused change pays nothing, logged once; the next tick after change works pays it
f=fake()
f.files[R]=result()
f.refuse='screen is open'
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and #f.told==0 and logged('screen is open')==1)
f.refuse=nil
f.now=4 f.e.tick()
assert(f.wallet==90 and #f.told==1 and f.told[1]==T.spseeds.paid:format(40,90))

-- a ledger that cannot be written: nothing paid, unpaid told once; paid once it can
f=fake()
f.files[R]=result()
f.fail=true
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and #f.told==1 and f.told[1]==T.spseeds.unpaid)
f.fail=nil
f.now=4 f.e.tick()
assert(f.wallet==90 and #f.told==2 and f.told[2]==T.spseeds.paid:format(40,90))

-- pay: a tick now, whatever the clock
f=fake()
f.e.tick()
f.files[R]=result()
local ok,said=f.e.pay()
assert(ok and f.wallet==90 and said:find('40'),said)

-- seeds: the count, or Night Operation is off
f=fake()
ok,said=f.e.seeds()
assert(ok and said=='Survival Protocol: 50 Beta Seeds on this co-op save.',said)
f.export=nil
ok,said=f.e.seeds()
assert(not ok and said:find('Night Operation is off'),said)
f.files[R]=result()
f.e.tick()
assert(f.files[L]==nil and #f.told==0)

-- shop and buy: one offer a line; buy 1 takes 15 of 50 and owns it; owned or locked takes nothing
f=fake()
ok,said=f.e.shop()
assert(ok and said=='1 Colour 1 (tier 1) 15\n2 Accessory 1 (tier 1) 25 owned\n3 Track 1 (tier 2) 22 locked',said)
ok,said=f.e.buy(1)
assert(ok and f.wallet==35 and f.files[B]=='col1\n',said)
ok,said=f.e.buy(1)
assert(not ok and f.wallet==35 and said=='already owned',said)
ok,said=f.e.buy(2)
assert(not ok and f.wallet==35 and said=='already owned',said)
ok,said=f.e.buy(3)
assert(not ok and f.wallet==35 and said=='clear tier 2 first' and f.files[B]=='col1\n',said)
ok,said=f.e.buy(4)
assert(not ok and f.wallet==35,said)

-- shop: a reward with no price says not for sale; buy takes an id (a word with an underscore) and names the reward
f=fake()
f.files['S\\sbo-catalogue.txt']=CATALOGUE..'item=d1_c2|1|colour|0|-|Colour 2\nitem=d1_h1|1|hat|0|-|Hat 1\n'
ok,said=f.e.shop()
assert(ok and said:find('\n3 Colour 2 (tier 1) 15\n4 Hat 1 (tier 1) not for sale\n',1,true),said)
ok,said=f.e.buy('d1_h1')
assert(not ok and said=='not for sale' and f.wallet==50,said)
ok,said=f.e.buy('d9_x1')
assert(not ok and said:find('d9_x1',1,true) and f.wallet==50,said)
-- a pending line that cannot be settled yet: buy says to try again in a moment
f.files[L]='pay r0 40 50 pending\n'
f.refuse='screen is open'
ok,said=f.e.buy('d1_c2')
assert(not ok and said=='a payout or purchase is still being settled: try again in a moment' and f.wallet==50,said)
f.refuse=nil
ok,said=f.e.buy('d1_c2')
assert(ok and f.wallet==75 and f.files[B]=='d1_c2\n' and said:find('Colour 2 bought',1,true),said)

-- request: a run id of this save; a second one waits until SP's result of the first is paid
f=fake()
local run
ok,run=f.e.request(3,'solo')
assert(ok and run:find('^7656%-2%-'),run)
assert(f.files[Q]:find('\nrun='..run..'\n',1,true) and f.files[Q]:find('\ntier=3\n') and f.files[Q]:find('\nrole=solo\n'))
f.files[R]=result({run=run})
ok,said=f.e.request(3,'solo')
assert(ok==false and said=='the last run is not paid yet',said)
f.e.tick()
local again
ok,again=f.e.request(3,'solo')
assert(ok and again~=run,again)
-- another save of this SteamID with an unpaid run refuses until its own ledger has the run's line
f=fake()
f.files[R]=result({slot='3',run='rX'})
ok,said=f.e.request(3,'solo')
assert(ok==false and said=='another save has an unpaid Survival Protocol run' and f.files[Q]==nil,said)
f.files['F\\coop-sp-ledger-7656-3.txt']='pay rX 40 50 done\n'
ok,run=f.e.request(3,'solo')
assert(ok and f.files[Q]:find('\nrun='..run..'\n',1,true),run)
-- another SteamID's run does not hold this save back
f=fake()
f.files[R]=result({steamid='1111'})
assert(f.e.request(3,'solo'))
-- tier: a whole number from 1 to 6; role: solo, host or guest
f=fake()
for _,bad in ipairs({{0,'solo'},{7,'solo'},{2.5,'solo'},{'3','solo'},{nil,'solo'},{3,'boss'},{3,nil}}) do
    ok,said=f.e.request(bad[1],bad[2])
    assert(ok==false and type(said)=='string' and f.files[Q]==nil,tostring(said))
end
for _,role in ipairs({'solo','host','guest'}) do assert(f.e.request(6,role)) end
assert(f.e.request(1,'solo'))

-- not on a co-op save: nothing read, nothing paid
f=fake()
f.status='mod=x steamid=7656\n'
f.files[R]=result()
f.e.tick()
assert(f.wallet==50 and not f.e.ids() and f.files[P]==nil)

-- without SP installed (no catalogue): the tick writes nothing (coop-sp-player.txt included) and pays nothing
f=fake()
f.files['S\\sbo-catalogue.txt']=nil
f.files[R]=result()
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and f.files[P]==nil and next(f.writes)==nil and f.files[L]==nil)

-- coop-sp-player.txt: the SteamID for SP, written once a Lua load; a buy or a request rewrites it only when it changed
f=fake()
f.e.tick() f.now=2 f.e.tick() f.now=4 f.e.tick()
assert(f.files[P]=='7656' and f.writes[P..'.tmp']==1,f.files[P])
assert(f.e.buy(1) and f.e.request(3,'solo') and f.writes[P..'.tmp']==1)
f.status='mod=x steamid=8888\nslot=coop index=2\n'
f.e.buy(1)
assert(f.files[P]=='8888' and f.writes[P..'.tmp']==2,f.files[P])
f.status='mod=x steamid=9999\nslot=coop index=2\n'
assert(f.e.request(3,'solo') and f.files[P]=='9999' and f.writes[P..'.tmp']==3,f.files[P])
f.now=6 f.e.tick()
assert(f.writes[P..'.tmp']==3)

-- a file of ours that cannot be opened: the tick logs it once and tries again later; the words say why
f=fake()
f.files[R]=result()
f.locked={[L]=true,[B]=true}
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and #f.told==0 and logged('coop-sp-ledger-7656-2.txt not read: locked')==1,#f.logs)
for _,word in ipairs({'pay','shop','buy'}) do
    ok,said=f.e[word](1)
    assert(ok==false and said:find('not read: locked',1,true),word..': '..tostring(said))
end
assert(f.e.seeds())
ok,said=f.e.request(3,'solo')
assert(ok==false and said:find('not read: locked',1,true),said)
assert(f.wallet==50 and f.files[L]==nil and f.files[B]==nil and f.files[Q]==nil)
f.locked=nil
f.now=4 f.e.tick()
assert(f.wallet==90 and #f.told==1)
-- any other error still raises
f.export.points=function() error('a bug') end
ok,said=pcall(f.e.buy,1)
assert(not ok and tostring(said):find('a bug',1,true),said)

-- a rename that fails keeps the complete .tmp and never writes the file in place; the .tmp is read until a rename works
f=fake()
f.files[R]=result()
f.norename=true
f.e.tick()
assert(f.wallet==50 and f.files[L]==nil and f.files[L..'.tmp']=='pay r1 40 50 pending\n',f.files[L])
f.norename=nil
f.now=2 f.e.tick()
assert(f.wallet==90 and f.files[L]=='pay r1 40 50 done\n' and f.files[L..'.tmp']==nil,f.wallet)
f.now=4 f.e.tick()
assert(f.wallet==90)

-- a ledger line that cannot be read: nothing paid or sold, logged once, the words say the ledger needs a look
f=fake()
f.files[R]=result()
f.files[L]='pay r0 5 45 done\npay r9 4 pen\n'
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and #f.told==0 and logged('needs a look')==1 and f.files[L]=='pay r0 5 45 done\npay r9 4 pen\n')
ok,said=f.e.buy(1)
assert(ok==false and said:find('needs a look') and f.wallet==50 and f.files[B]==nil,said)
ok,said=f.e.pay()
assert(ok==false and said:find('needs a look'),said)

-- a payout of 0 (a quit, or a run that reached no wave): the done line, no wallet change, no notice
for _,r in ipairs({{ended='quit'},{waves='0',subboss='0',final='0',ended='fail'}}) do
    f=fake()
    f.export.change=function() error('change called') end
    f.files[R]=result(r)
    f.e.tick()
    assert(f.wallet==50 and #f.told==0 and f.files[L]=='pay r1 0 50 done\n',f.files[L])
    assert(f.e.request(3,'solo'))
end

-- the unpaid notice follows the 'unwritten' mark, not the why's words: told once a run
f=fake()
f.files[R]=result()
f.refuse,f.mark='the disk said no','unwritten'
f.e.tick() f.now=2 f.e.tick()
assert(f.wallet==50 and #f.told==1 and f.told[1]==T.spseeds.unpaid and logged('the disk said no')==1,#f.told)
f.refuse,f.mark='not written, but no mark',nil
f.now=4 f.e.tick()
assert(f.wallet==50 and #f.told==1)
f.refuse=nil
f.now=6 f.e.tick()
assert(f.wallet==90 and #f.told==2 and f.told[2]==T.spseeds.paid:format(40,90))
-- a payout of 0 whose ledger cannot be written: the unpaid notice is told once
f=fake()
f.files[R]=result({ended='quit'})
f.fail=true
f.e.tick() f.now=2 f.e.tick()
assert(#f.told==1 and f.told[1]==T.spseeds.unpaid,#f.told)

-- only a file error is caught: any other raise (a table or a string) goes on unchanged
f=fake()
local boom={'not a file error'}
f.raise=boom
local ok,err=pcall(f.e.shop)
assert(ok==false and err==boom,tostring(err))
f.raise='plain string'
ok,err=pcall(f.e.shop)
assert(ok==false and err=='plain string',tostring(err))
f.raise=nil
f.locked={[L]='x'}
f.files[R]=result()
ok,err=f.e.pay()
assert(ok==false and err:find('not read'),err)

-- a pending line that settle() finishes (credited in an earlier tick or Lua load): the paid notice once, with the total
for _,wallet in ipairs({90,50}) do
    f=fake()
    f.wallet=wallet
    f.files[R]=result()
    f.files[L]='pay r1 40 50 pending\n'
    f.e.tick() f.now=2 f.e.tick() f.now=4 f.e.tick()
    assert(f.wallet==90 and f.files[L]=='pay r1 40 50 done\n',f.wallet)
    assert(#f.told==1 and f.told[1]==T.spseeds.paid:format(40,90),#f.told)
end

-- installed: sbo-catalogue.txt with sbo=1 or more, read at most every 2 s; tiers: its tier lines
local C='S\\sbo-catalogue.txt'
local TIERS='sbo=1\ntier=1|1|Stage_one|One\ntier=2|0|Stage_two|Two\n'
local NO_SBO='this Survival Protocol has no SBO mode: update it'
f=fake()
f.files[C]=nil
local yes,why=f.e.installed()
assert(yes==false and why=='no reward list yet: start Survival Protocol once',why)
f.files[C]=CATALOGUE..TIERS
assert(f.e.installed()==false,'Read again only after 2 s')
f.now=2
assert(f.e.installed()==true)
local tiers=assert(f.e.tiers())
assert(#tiers==2 and tiers[1].tier==1 and tiers[1].open==true and tiers[1].stage=='Stage_one' and tiers[1].name=='One')
assert(tiers[2].open==false and tiers[2].stage=='Stage_two')
-- an SP without its SBO mode (no sbo line, or sbo=0), or a catalogue that cannot be read: not installed, no tiers
for _,text in ipairs({CATALOGUE,CATALOGUE..'sbo=0\ntier=1|1|Stage_one|One\n'}) do
    f=fake()
    f.files[C]=text
    yes,why=f.e.installed()
    assert(yes==false and why==NO_SBO,why)
    tiers,why=f.e.tiers()
    assert(tiers==nil and why==NO_SBO,why)
end
f=fake()
f.locked={[C]=true}
yes,why=f.e.installed()
assert(yes==false and why=='sbo-catalogue.txt not read: locked',why)
f=fake()
f.files[C]='version=2\nsbo=1\n'
tiers,why=f.e.tiers()
assert(tiers==nil and why=='sbo-catalogue.txt ignored: version is not 1',why)
-- no mod folder (main.lua found none): nothing read, no raise
yes,why=Economy.new({files={read=function() error('read called') end},clock=function() return 0 end}).installed()
assert(yes==false and why=='the mod cannot read its files',why)

-- list (the pages'): the tiers, the offers and the wallet, read at most every 2 s, at once again after a buy or a
-- request
f=fake()
f.files[C]=CATALOGUE..TIERS
local l
ok,l=f.e.list()
assert(ok and l.points==50 and l.why==nil and #l.tiers==2 and #l.offers==3 and l.offers[1].id=='col1')
assert(l.cleared[1]==2 and l.offers[1].owned==false)
f.wallet=60
assert(select(2,f.e.list())==l,'The same answer within 2 s')
f.now=2
ok,l=f.e.list()
assert(ok and l.points==60,l.points)
assert(f.e.buy(1))
ok,l=f.e.list()
assert(ok and l.points==45 and l.offers[1].owned==true,'Read again after a buy')
assert(f.e.request(1,'solo'))
f.wallet=70
ok,l=f.e.list()
assert(ok and l.points==70,'Read again after a request')
-- Night Operation off: the tiers and the offers, no wallet and why
f=fake()
f.files[C]=CATALOGUE..TIERS
f.export=nil
ok,l=f.e.list()
assert(ok and l.points==nil and l.why:find('Night Operation is off',1,true) and #l.offers==3 and #l.tiers==2)
-- not on a co-op save, no catalogue, or a bought list that cannot be opened: false and why
f=fake()
f.files[C]=CATALOGUE..TIERS
f.status='mod=x steamid=7656\n'
ok,l=f.e.list()
assert(ok==false and l=='Beta Seeds are paid and spent on a co-op save only',l)
f=fake()
f.files[C]=nil
ok,l=f.e.list()
assert(ok==false and l=='no reward list yet: start Survival Protocol once',l)
f=fake()
f.files[C]=CATALOGUE..TIERS
f.locked={[B]=true}
ok,l=f.e.list()
assert(ok==false and l=='coop-sp-bought-7656.txt not read: locked',l)

-- Night Operation busy (its shop screen open or its run on): nothing paid, bought or requested, nothing written
f=fake()
f.files[R]=result()
f.busy='a Night Operation run is on'
f.e.tick()
assert(f.wallet==50 and f.files[L]==nil and #f.told==0 and #f.logs==0,#f.logs)
ok,said=f.e.pay()
assert(ok==false and said=='Survival Protocol: a Night Operation run is on',said)
ok,said=f.e.buy(1)
assert(ok==false and said=='a Night Operation run is on' and f.files[B]==nil,said)
ok,said=f.e.request(1,'solo')
assert(ok==false and said=='a Night Operation run is on' and f.files[Q]==nil,said)
assert(f.wallet==50 and f.files[L]==nil)
f.busy=nil
f.now=2 f.e.tick()
assert(f.wallet==90 and f.files[L]=='pay r1 40 50 done\n',f.wallet)

-- an SBO lobby record not closed: no request, since the run's save would be undone at the title
f=fake()
f.lobby=true
ok,said=f.e.request(1,'solo')
assert(ok==false and said=='an SBO lobby session is still open: quit to the title to restore the co-op save'
    and f.files[Q]==nil,said)
f.lobby=false
assert(f.e.request(1,'solo'))

-- check: request's refusals without its write (coop sp start asks it before EVE leaves SBO Xion)
f=fake()
assert(f.e.check(1,'solo')==true and f.files[Q]==nil)
for _,bad in ipairs({{0,'solo'},{7,'solo'},{2.5,'solo'},{1,'boss'},{1,nil}}) do
    ok,said=f.e.check(bad[1],bad[2])
    assert(ok==false and type(said)=='string' and f.files[Q]==nil,tostring(said))
end
f.busy='a Night Operation run is on'
ok,said=f.e.check(1,'solo')
assert(ok==false and said=='a Night Operation run is on',said)
f.busy=nil
f.lobby=true
ok,said=f.e.check(1,'solo')
assert(ok==false and said:find('SBO lobby session',1,true),said)
f.lobby=false
f.status='mod=x steamid=7656\n'
ok,said=f.e.check(1,'solo')
assert(ok==false and said=='Beta Seeds are paid and spent on a co-op save only',said)
f.status='mod=x steamid=7656\nslot=coop index=2\n'
f.files[R]=result()
ok,said=f.e.check(1,'solo')
assert(ok==false and said=='the last run is not paid yet' and f.files[Q]==nil,said)
f.locked={[R]=true}
ok,said=f.e.check(1,'solo')
assert(ok==false and said:find('sbo-result.txt not read',1,true),said)

-- requested: the request on disk read back; ended(run): sbo-result.txt's ended word for that run only
f=fake()
assert(f.e.requested()==nil)
ok,run=f.e.request(4,'host')
local rq=f.e.requested()
assert(rq.run==run and rq.tier==4 and rq.role=='host' and rq.slot==2 and rq.steamid=='7656')
f.files[Q]='version=1\nrun=x\n'
assert(f.e.requested()==nil)
assert(f.e.ended('r1')==nil)
f.files[R]=result({ended='quit'})
assert(f.e.ended('r1')=='quit' and f.e.ended('r2')==nil)
f.files[R]='version=1\nrun=r1\n'
assert(f.e.ended('r1')==nil)

-- unrequest: coop-sp-request.txt and its .tmp removed; true once neither is there, false and why while one stays
f=fake()
assert(f.e.unrequest()==true)
f.files[Q]='x' f.files[Q..'.tmp']='y'
assert(f.e.unrequest()==true and f.files[Q]==nil and f.files[Q..'.tmp']==nil)
f.files[Q]='x'
f.noremove=true
ok,said=f.e.unrequest()
assert(ok==false and said=='coop-sp-request.txt not removed: denied' and f.files[Q]=='x',said)
f.noremove=nil
assert(f.e.unrequest()==true and f.files[Q]==nil)
-- world: SP's world tier lines from an SP with its SBO mode, read at most every 2 s; nil and why without them
local WORLD='world=1\nwtier=1|0.5|0|-|Name A\nwtier=2|1|0.5|7|Name B\nwtier=3|2|1|7,8|Name C\nwboss=1|3|1|-|Boss A\n'
f=fake()
f.files[C]=nil
local w
w,why=f.e.world()
assert(w==nil and why=='no reward list yet: start Survival Protocol once',why)
f.files[C]=CATALOGUE..TIERS
f.now=2
w,why=f.e.world()
assert(w==nil and why=='this Survival Protocol has no world tier lines',why)
f.files[C]=CATALOGUE..TIERS..WORLD
assert(f.e.world()==nil,'Read again only after 2 s')
f.now=4
w=assert(f.e.world())
assert(w.tiers[2].hp==1 and w.tiers[3].effects[2]==8 and w.bosses[1].name=='Boss A' and w.bosses[2]==nil)
f.files[C]=CATALOGUE..WORLD
f.now=6
w,why=f.e.world()
assert(w==nil and why==NO_SBO,why)

-- world_pay: one ledger pay line under key wt-<n>, paid once, no notice (fight.tiers tells its own)
f=fake()
assert(f.e.world_pay('wt-1',3)==53 and f.wallet==53 and #f.told==0)
assert(f.files[L]=='pay wt-1 3 50 done\n',f.files[L])
ok,said=f.e.world_pay('wt-1',3)
assert(not ok and said=='already paid' and f.wallet==53,said)
assert(f.e.world_pay('wt-2',0)==53 and f.files[L]=='pay wt-1 3 50 done\npay wt-2 0 53 done\n',f.files[L])
-- a run's key and a world key live side by side in the save's ledger
f.files[R]=result()
f.e.tick()
assert(f.wallet==93 and f.files[L]:find('pay r1 40 53 done\n',1,true),f.files[L])
-- a key that is not wt-<n>, or an amount that is not a whole number of 0 or more: refused, nothing written
f=fake()
for _,bad in ipairs({{'r1',1},{'wt-',1},{'wt-x',1},{'wt-1 2',1},{'wt-0',1},{'wt-1',-1},{'wt-1',2.5},{'wt-1','1'},
    {nil,1}}) do
    ok,said=f.e.world_pay(bad[1],bad[2])
    assert(not ok and type(said)=='string' and f.files[L]==nil and f.wallet==50,tostring(said))
end
-- refused while Night Operation is busy, while an SP trip is on and off a co-op save
f=fake()
f.busy='a Night Operation run is on'
ok,said=f.e.world_pay('wt-1',3)
assert(not ok and said=='a Night Operation run is on' and f.files[L]==nil,said)
f.busy=nil
f.trip=true
ok,said=f.e.world_pay('wt-1',3)
assert(not ok and said=='a Survival Protocol trip is on' and f.files[L]==nil,said)
f.trip=nil
f.status='mod=x steamid=7656\n'
ok,said=f.e.world_pay('wt-1',3)
assert(not ok and said=='Beta Seeds are paid and spent on a co-op save only',said)
f.status='mod=x steamid=7656\nslot=coop index=2\n'
-- a ledger that cannot be opened: false and why, the wallet unchanged
f.locked={[L]=true}
local _,unread
ok,said,unread=f.e.world_pay('wt-1',3)
assert(ok==false and said:find('not read',1,true) and unread==true and f.wallet==50,said)
f.locked=nil
-- busy(): Night Operation's why or the trip's, else nil
assert(f.e.busy()==nil)
f.trip=true
assert(f.e.busy()=='a Survival Protocol trip is on')
f.trip=nil f.busy='shop open'
assert(f.e.busy()=='shop open')
-- Night Operation off: no wallet, refused
f=fake()
f.export=nil
ok,said=f.e.world_pay('wt-1',3)
assert(not ok and said:find('Night Operation is off',1,true),said)

-- a raid result (kind=raid) pays 0 here: its ledger line is done, no notice; the next request is not held back
f=fake()
f.files[R]=result({kind='raid'})
f.e.tick()
assert(f.wallet==50 and #f.told==0 and f.files[L]=='pay r1 0 50 done\n',f.files[L])
assert(f.e.request(3,'solo','raid'))

-- run_id: a new run id of this save; request(tier, role, kind, run) writes kind=raid and that run id
f=fake()
local id1,id2=f.e.run_id(),f.e.run_id()
assert(id1:find('^7656%-2%-%d+%-%d+$') and id2~=id1,id1)
ok,run=f.e.request(2,'solo','raid',id1)
assert(ok and run==id1 and f.files[Q]:find('\nrun='..id1..'\n',1,true) and f.files[Q]:find('\nkind=raid\n',1,true))
assert(f.e.requested().kind=='raid')
ok,run=f.e.request(2,'solo')
assert(ok and run~=id1 and run~=id2 and not f.files[Q]:find('kind=',1,true))
f.files[Q]=nil
for _,bad in ipairs({'boss',1}) do
    ok,said=f.e.request(2,'solo',bad)
    assert(ok==false and said=='the kind is raid or none' and f.files[Q]==nil,tostring(said))
end
f.status='mod=x steamid=7656\n'
local none,nw=f.e.run_id()
assert(none==nil and nw=='Beta Seeds are paid and spent on a co-op save only',nw)

-- raids: SP's raid lines from an SP with its SBO mode, read at most every 2 s; an empty list without raid lines
f=fake()
f.files[C]=nil
local rs
rs,why=f.e.raids()
assert(rs==nil and why=='no reward list yet: start Survival Protocol once',why)
f.files[C]=CATALOGUE..TIERS
f.now=2
rs=assert(f.e.raids())
assert(#rs==0)
f.files[C]=CATALOGUE..TIERS..'raid=3|1|11|0|0|2|1|Name C\nraid=1|0|10|5|1|1|0|Name A\n'
assert(#f.e.raids()==0,'Read again only after 2 s')
f.now=4
rs=f.e.raids()
assert(#rs==2 and rs[1].tier==1 and rs[1].char==10 and rs[1].spawn==5 and rs[2].name=='Name C')
f.files[C]=CATALOGUE..'raid=1|0|10|5|1|1|0|Name A\n'
f.now=6
rs,why=f.e.raids()
assert(rs==nil and why==NO_SBO,why)
-- world.raids' view (sp_raid): points() this save's wallet; raid_pay and raid_spend through the one ledger, a key
-- already done counts as done (the wallet total and the ledger's why); refused while busy or off a co-op save
f=fake()
assert(f.e.points()==50)
assert(f.e.raid_spend('raidwarp2#100',10)==40 and f.wallet==40)
local n,nw=f.e.raid_spend('raidwarp2#100',10)
assert(n==40 and nw=='already bought' and f.wallet==40,tostring(nw))
assert(f.e.raid_pay('raidback2#100',10)==50 and f.wallet==50)
n,nw=f.e.raid_pay('raidback2#100',10)
assert(n==50 and nw=='already paid' and f.wallet==50,tostring(nw))
assert(f.e.raid_pay('raid2@2026-12-03#7656-2-1733-1',50)==100)
assert(f.files[L]=='spend raidwarp2#100 10 50 done\npay raidback2#100 10 40 done\n'
    ..'pay raid2@2026-12-03#7656-2-1733-1 50 50 done\n',f.files[L])
-- a retry while the key's line is pending counts as done only once settle() makes it done; a dropped line says try
-- again and the next retry spends anew
local keep=f.files[L]
f.files[L]='spend raidwarp3#1 10 110 pending\n'
n,nw=f.e.raid_spend('raidwarp3#1',10)
assert(n==100 and nw=='already bought' and f.files[L]=='spend raidwarp3#1 10 110 done\n',tostring(nw))
f.files[L]='spend raidwarp3#2 10 100 pending\n'
n,nw=f.e.raid_spend('raidwarp3#2',10)
assert(n==nil and nw:find('still being settled',1,true) and f.wallet==100,tostring(nw))
assert(f.files[L]=='spend raidwarp3#2 10 100 dropped\n',f.files[L])
assert(f.e.raid_spend('raidwarp3#2',10)==90 and f.wallet==90)
-- an unclear line counts as settled: the wallet total and the ledger's why, nothing paid again, logged once
f.files[L]='pay raid3@2026-12-03#5 25 10 unclear\n'
n,nw=f.e.raid_pay('raid3@2026-12-03#5',25)
assert(n==90 and nw=='already paid' and f.wallet==90 and f.files[L]=='pay raid3@2026-12-03#5 25 10 unclear\n',
    tostring(nw))
n,nw=f.e.raid_pay('raid3@2026-12-03#5',25)
assert(n==90 and nw=='already paid' and f.wallet==90 and logged('raid3@2026-12-03#5 is unclear')==1,tostring(nw))
f.files[L],f.wallet=keep,100
for _,bad in ipairs({{'wt-1',3},{'raid 1',3},{'raid1#1\n',3},{'raid1#1',-1},{'raid1#1',1.5},{nil,3},
    {'raid'..string.rep('1',80),3}}) do
    ok,said=f.e.raid_pay(bad[1],bad[2])
    assert(not ok and f.wallet==100,tostring(said))
end
ok,said=f.e.raid_spend('raidwarp1#1',0)
assert(not ok and said=='the amount is a whole number of 1 or more' and f.wallet==100,tostring(said))
f.trip=true
ok,said=f.e.raid_spend('raidwarp1#1',10)
assert(not ok and said=='a Survival Protocol trip is on' and f.wallet==100,said)
f.trip=nil
f.status='mod=x steamid=7656\n'
ok,said=f.e.raid_pay('raid1#1',5)
assert(not ok and said=='Beta Seeds are paid and spent on a co-op save only',said)
n,nw=f.e.points()
assert(n==nil and nw=='Beta Seeds are paid and spent on a co-op save only',nw)
f.status='mod=x steamid=7656\nslot=coop index=2\n'
f.export=nil
n,nw=f.e.points()
assert(n==nil and nw:find('Night Operation is off',1,true),nw)
-- ledger_keys(prefix): this save's ledger lines whose key starts with prefix, any state; a file error refuses
f=fake()
f.files[L]='pay raid1@2026-12-03#100 25 50 done\nspend raidwarp1#100 10 40 pending\npay raid12@x#1 1 1 done\n'
    ..'pay r1 40 50 done\n'
local ks=assert(f.e.ledger_keys('raid1@'))
assert(#ks==1 and ks[1].key=='raid1@2026-12-03#100' and ks[1].amount==25 and ks[1].state=='done'
    and ks[1].kind=='pay')
ks=f.e.ledger_keys('raid')
assert(#ks==3 and ks[2].key=='raidwarp1#100' and ks[2].state=='pending' and ks[2].kind=='spend')
assert(#f.e.ledger_keys('raid1%')==0,'A plain prefix, not a pattern')
f.locked={[L]=true}
ok,said=f.e.ledger_keys('raid')
assert(not ok and said:find('not read',1,true),tostring(said))
-- raid_result(run): sbo-result.txt's kind=raid result of that run ({tier, final, ended}), else nil
f=fake()
assert(f.e.raid_result('r1')==nil)
f.files[R]=result({kind='raid',tier='4',final='0',ended='fail'})
local rr=f.e.raid_result('r1')
assert(rr.tier==4 and rr.final==false and rr.ended=='fail')
assert(f.e.raid_result('r2')==nil)
f.files[R]=result()
assert(f.e.raid_result('r1')==nil,'Not a raid run')

-- left_and_host_pay_waves: a joiner's (8 waves x 2 + the sub-boss bonus 10) result pays from the join wave; left and host pay the waves cleared
f=fake()
f.files[R]=result({run='j1',tier='3',waves='12',subboss='1',final='0',ended='left',joined='5'})
f.e.tick()
assert(f.wallet==50+26 and f.files[L]=='pay j1 26 50 done\n',f.files[L])
f=fake()
f.files[R]=result({run='j2',tier='3',waves='12',subboss='1',final='0',ended='host'})
f.e.tick()
assert(f.wallet==50+34,f.wallet)
-- earned_once_per_run_id_after_relink: the same run id read again after a relink pays nothing more
f.files[R]=result({run='j2',tier='3',waves='12',subboss='1',final='0',ended='host',joined='1'})
f.now=10 f.e.tick() f.now=20 f.e.tick()
assert(f.wallet==50+34 and f.files[L]=='pay j2 34 50 done\n',f.files[L])
print('economy_test ok')
