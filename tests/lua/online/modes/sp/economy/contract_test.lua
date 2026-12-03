-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/contract.lua: the key=value files SP and SBO exchange for the economy.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local C=require('online.modes.sp.economy.contract')

-- result
local full='version=1\nrun=r_1-a\nsteamid=76561198000000001\nslot=2\ntier=4\nwaves=12\nsubboss=1\nfinal=0\nended=clear\nrole=host\nopen=1\nextra=ignored\n'
local r=assert(C.result(full))
assert(r.run=='r_1-a' and r.steamid=='76561198000000001' and r.slot==2 and r.tier==4 and r.waves==12)
assert(r.subboss==true and r.final==false and r.open==true and r.ended=='clear' and r.role=='host')
local function bad(text,what)
    local v,why=C.result(text)
    assert(v==nil and type(why)=='string' and why~='',what)
end
local function with(key,value) return (full:gsub(key..'=[^\n]*',value and (key..'='..value) or '')) end
bad(with('version','2'),'version 2')
bad(with('run',nil),'no run')
bad(with('tier','7'),'tier 7')
bad(with('waves','21'),'waves 21')
bad(with('waves','x'),'waves x')
bad(with('ended','won'),'ended won')
bad('','empty')
bad(nil,'nil')
bad('run=a\nversion=1\n','version not first')

-- catalogue
local cat='version=1\ncleared=1:3\ncleared=4:1\nitem=c1|1|colour|0|-|Colour 1\nitem=a2|2|accessory|0|a,b,c,d|Accessory 1\nitem=t3|3|track|1|-|Track 1\nitem=p4|4|prime|0|c1|Name | with bar\nitem=bad|9|colour|0|-|Nope\n'
local k=assert(C.catalogue(cat))
assert(k.cleared[1]==3 and k.cleared[4]==1 and k.cleared[2]==nil)
assert(#k.items==4 and k.skipped==1,#k.items)
assert(k.items[1].id=='c1' and k.items[1].tier==1 and k.items[1].kind=='colour' and k.items[1].owned==false and #k.items[1].needs==0 and k.items[1].name=='Colour 1')
assert(#k.items[2].needs==4 and k.items[2].needs[4]=='d')
assert(k.items[3].owned==true)
assert(k.items[4].name=='Name | with bar' and k.items[4].needs[1]=='c1')
assert(C.catalogue('version=2\n')==nil and C.catalogue(nil)==nil)
-- no sbo line: an SP without its SBO mode, no tiers
assert(k.sbo==nil and #k.tiers==0)
-- sbo=<n> and the tier lines: sorted by tier; a bad line or a second line of a tier is skipped
local long=('x'):rep(40)
local tiers='version=1\nsbo=1\ntier=2|0|Stage_B2|Second tier\ntier=1|1|stage_a1|First | tier\n'
    ..'tier=6|1|'..long..'|Long\ntier=3|1|bad-word|Bad\ntier=3|1|S 3|Space\ntier=3|1|S\195\169|Accent\n'
    ..'tier=7|1|S7|Seven\ntier=0|1|S0|Zero\n'
    ..'tier=4|2|S4|Four\ntier=5|1|S5|\ntier=5|1|'..long..'x|Too long\ntier=5|1||No stage\ntier=5|1|S5\n'
    ..'tier=1|0|again|Again\n'
local t=assert(C.catalogue(tiers))
assert(t.sbo==1 and #t.tiers==3 and t.skipped==11,t.skipped)
local t1,t2=t.tiers[1],t.tiers[2]
assert(t1.tier==1 and t1.open==true and t1.stage=='stage_a1' and t1.name=='First | tier')
assert(t2.tier==2 and t2.open==false and t2.stage=='Stage_B2' and t2.name=='Second tier')
assert(t.tiers[3].tier==6 and t.tiers[3].stage==long)
assert(assert(C.catalogue('version=1\nsbo=2\n')).sbo==2)
local v,vw=C.catalogue('version=1\nsbo=x\n')
assert(v==nil and vw=='bad sbo line',vw)

-- bought
assert(C.bought_text(C.bought('b\n#c\n\na\n'))=='a\nb\n')
assert(next(C.bought(nil))==nil)

-- ledger
local led='pay run1 12 30 pending\nbuy c1 15 42 done\n'
local l=C.ledger(led)
assert(#l==2 and l[1].kind=='pay' and l[1].key=='run1' and l[1].amount==12 and l[1].before==30 and l[1].state=='pending')
assert(C.ledger_text(l)==led)
assert(#C.ledger(nil)==0)
-- lines that cannot be parsed are counted
local l2,skipped=C.ledger('pay r1 1 2 done\npay r2 5 6 pen\nnot a line\n')
assert(#l2==1 and skipped==2,skipped)
assert(select(2,C.ledger(led))==0 and select(2,C.ledger(nil))==0)

-- request_text
local q=C.request_text({run='r1',steamid='7656',slot=1,tier=3,role='guest'})
assert(q:sub(1,10)=='version=1\n')
local kv={}
for a,b in q:gmatch('([^\n=]+)=([^\n]*)') do kv[a]=b end
assert(kv.run=='r1' and kv.steamid=='7656' and kv.slot=='1' and kv.tier=='3' and kv.role=='guest')

-- request: request_text's file read back; a bad or missing field gives nil and why
local rq=assert(C.request(q))
assert(rq.run=='r1' and rq.steamid=='7656' and rq.slot==1 and rq.tier==3 and rq.role=='guest')
for _,b in ipairs({{'run','a b'},{'steamid','x'},{'slot','5'},{'tier','0'},{'role','boss'},{'version','2'}}) do
    local v2,why=C.request((q:gsub(b[1]..'=[^\n]*',b[1]..'='..b[2])))
    assert(v2==nil and type(why)=='string' and why~='',b[1])
end
assert(C.request((q:gsub('tier=[^\n]*\n','')))==nil and C.request(nil)==nil and C.request('')==nil)
print('contract_test ok')
