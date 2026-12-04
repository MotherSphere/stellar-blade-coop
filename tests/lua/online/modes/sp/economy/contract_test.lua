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
-- joined: optional (1 when missing), 1 to 20; ended also left and host
assert(r.joined==1 and assert(C.result(full..'joined=5\n')).joined==5)
bad(full..'joined=0\n','joined 0')
bad(full..'joined=21\n','joined 21')
bad(full..'joined=x\n','joined x')
assert(assert(C.result(with('ended','left'))).ended=='left' and assert(C.result(with('ended','host'))).ended=='host')
bad('','empty')
bad(nil,'nil')
bad('run=a\nversion=1\n','version not first')
-- kind: none, or raid (a raid run, paid by world.raids); any other word refuses the file
assert(r.kind==nil)
assert(assert(C.result(full..'kind=raid\n')).kind=='raid')
bad(full..'kind=boss\n','kind boss')
bad(full..'kind=\n','kind empty')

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

-- world lines: world=1 and the three wtier lines; no world line or a missing wtier line leaves world nil
assert(k.world==nil and t.world==nil)
local wl='version=1\nworld=1\nwtier=1|0.5|0|-|Name A\nwtier=2|1.25|.5|7,8|Name | B\nwtier=3|10|10|1,22,333|Name C\n'
local w=assert(C.catalogue(wl)).world
assert(w and w.tiers[1].hp==0.5 and w.tiers[1].atk==0 and #w.tiers[1].effects==0 and w.tiers[1].name=='Name A')
assert(w.tiers[2].hp==1.25 and w.tiers[2].atk==0.5 and w.tiers[2].effects[2]==8 and w.tiers[2].name=='Name | B')
assert(w.tiers[3].hp==10 and #w.tiers[3].effects==3 and w.tiers[3].effects[3]==333)
assert(next(w.bosses)==nil)
assert(assert(C.catalogue((wl:gsub('world=1\n','')))).world==nil)
assert(assert(C.catalogue((wl:gsub('world=1','world=0')))).world==nil)
local no3=assert(C.catalogue((wl:gsub('wtier=3[^\n]*\n',''))))
assert(no3.world==nil and no3.skipped==0)
-- a line out of range is refused and counted; a bad wtier line turns the feature off
for _,b in ipairs({'wtier=4|1|1|-|Four','wtier=0|1|1|-|Zero','wtier=3|10.5|1|-|Over','wtier=3|1|-1|-|Minus',
    'wtier=3|x|1|-|Word','wtier=3|1|1|-|','wtier=3|1|1||Empty','wtier=3|1|1|1,2,3,4|Four ids','wtier=3|1|1|0|Zero id',
    'wtier=3|1|1|1,,2|Gap','wtier=3|1|1|a|Letter','wtier=3|inf|1|-|Inf','wtier=3|0x1|1|-|Hex','wtier=3|1|1|-'}) do
    local c=assert(C.catalogue((wl:gsub('wtier=3[^\n]*',b))))
    assert(c.world==nil and c.skipped==1,b)
end
-- a second line of a tier is skipped; the first stays
local dup=assert(C.catalogue(wl..'wtier=1|2|2|-|Again\n'))
assert(dup.skipped==1 and dup.world.tiers[1].hp==0.5)
-- wboss lines: by tier, each optional, same rules
local wb=assert(C.catalogue(wl..'wboss=2|3|1.5|9|Boss B\nwboss=1|1|1|-|Boss A\nwboss=5|1|1|-|Five\nwboss=2|1|1|-|Again\n'))
assert(wb.skipped==2 and wb.world.bosses[2].hp==3 and wb.world.bosses[2].effects[1]==9 and wb.world.bosses[2].name=='Boss B')
assert(wb.world.bosses[1].name=='Boss A' and wb.world.bosses[3]==nil)
-- raid lines: <tier>|<open>|<char id>|<spawn id>|<spawn index>|<hp rate>|<atk rate>|<name>, sorted by tier; a bad
-- line or a second line of a tier is skipped; none gives an empty list
assert(#k.raids==0 and #assert(C.catalogue(wl)).raids==0)
local rl='version=1\nraid=4|0|123|0|0|50|0.5|Name | D\nraid=2|1|7|45|3|1.5|.25|Name B\n'
local ra=assert(C.catalogue(rl..'raid=2|0|8|0|0|1|1|Again\n'))
assert(#ra.raids==2 and ra.skipped==1,ra.skipped)
local r2,r4=ra.raids[1],ra.raids[2]
assert(r2.tier==2 and r2.open==true and r2.char==7 and r2.spawn==45 and r2.index==3 and r2.hp==1.5 and r2.atk==0.25
    and r2.name=='Name B')
assert(r4.tier==4 and r4.open==false and r4.char==123 and r4.spawn==0 and r4.index==0 and r4.hp==50
    and r4.name=='Name | D')
for _,b in ipairs({'raid=0|1|1|0|0|1|1|Zero','raid=7|1|1|0|0|1|1|Seven','raid=1|2|1|0|0|1|1|Open 2',
    'raid=1|1|0|0|0|1|1|Char 0','raid=1|1|x|0|0|1|1|Char x','raid=1|1|1|-1|0|1|1|Minus','raid=1|1|1|0|1.5|1|1|Half',
    'raid=1|1|1|0|0|50.5|1|Over','raid=1|1|1|0|0|1|-1|Minus atk','raid=1|1|1|0|0|inf|1|Inf','raid=1|1|1|0|0|1|1|',
    'raid=1|1|1|0|0|1|1','raid=1|1|2147483648|0|0|1|1|Big'}) do
    local c=assert(C.catalogue('version=1\n'..b..'\n'))
    assert(#c.raids==0 and c.skipped==1,b)
end
-- unknown keys stay ignored
assert(assert(C.catalogue(wl..'wfuture=1|2\n')).skipped==0)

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
-- a spend line (a buy with no bought list) parses and writes back; an unknown kind does not
local sp='spend w1 10 42 pending\n'
local l3,sk3=C.ledger(sp..'take w2 10 42 done\n')
assert(#l3==1 and sk3==1 and l3[1].kind=='spend' and l3[1].amount==10 and C.ledger_text(l3)==sp)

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
assert(rq.kind==nil and not q:find('kind=',1,true))
-- kind=raid: written and read back; any other kind refuses
local qr=C.request_text({run='r1',steamid='7656',slot=1,tier=3,role='solo',kind='raid'})
assert(qr:find('\nkind=raid\n',1,true) and assert(C.request(qr)).kind=='raid')
assert(C.request(q..'kind=boss\n')==nil)
assert(C.request((q:gsub('tier=[^\n]*\n','')))==nil and C.request(nil)==nil and C.request('')==nil)
print('contract_test ok')
