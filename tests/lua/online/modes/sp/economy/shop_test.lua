-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/shop.lua: what the reward shop sells and why a purchase is refused.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Shop=require('online.modes.sp.economy.shop')

local function it(id,tier,kind,name,owned,needs) return {id=id,tier=tier,kind=kind,name=name,owned=owned or false,needs=needs or {}} end
local cat={cleared={[1]=3,[6]=1},items={
    it('omega_prime',6,'prime','Omega Prime',false,{'om1','om2','om3','om4'}),
    it('om1',6,'colour','Omega Red'), it('om2',6,'colour','Omega Blue'),
    it('om3',6,'colour','Omega Gold'), it('om4',6,'colour','Omega Black'),
    it('trk2',2,'track','Night Drive'),
    it('acc1',1,'accessory','Visor',true),
    it('col1',1,'colour','Dusk'),
}}
local bought={om1=true,om2=true,om3=true}
local offers=Shop.offers(cat,bought)
assert(#offers==8,'8 offers')
local by={}
for i,o in ipairs(offers) do assert(o.n==i,'numbered '..i); by[o.id]=o end
assert(offers[1].tier==1 and offers[2].tier==1 and offers[3].tier==2,'sorted by tier')
assert(offers[1].id=='acc1' and offers[2].id=='col1','catalogue order inside a tier')
assert(offers[4].id=='omega_prime' and offers[8].id=='om4','tier 6 keeps catalogue order')
assert(by.acc1.owned==true and by.col1.owned==false)
assert(by.om1.owned==true and by.om4.owned==false,'bought id is owned')
assert(by.col1.price==15 and by.trk2.price==22 and by.omega_prime.price==150)
assert(by.trk2.locked==true and by.col1.locked==false and by.omega_prime.locked==false)
local ok,why=Shop.check(by.trk2,999)
assert(ok==nil and why=='clear tier 2 first',why)
assert(#by.omega_prime.missing==1 and by.omega_prime.missing[1]=='om4')
ok,why=Shop.check(by.omega_prime,999)
assert(ok==nil and why=='needs Omega Black first',why)
ok,why=Shop.check(by.col1,14)
assert(ok==nil and why=='needs 15 Beta Seeds; you have 14',why)
assert(Shop.check(by.col1,15)==true)
ok,why=Shop.check(by.acc1,999)
assert(ok==nil and why=='already owned',why)
ok,why=Shop.check(by.om1,999)
assert(ok==nil and why=='already owned','bought is owned')
ok,why=Shop.check({id='x',tier=1,kind='hat',owned=false,locked=false,missing={}},999)
assert(ok==nil and why=='not for sale',why)
-- two missing ids are named in catalogue order, joined by ', '
local two=Shop.offers(cat,{om1=true,om2=true})
local p
for _,o in ipairs(two) do if o.id=='omega_prime' then p=o end end
ok,why=Shop.check(p,999)
assert(why=='needs Omega Gold, Omega Black first',why)
print('shop_test ok')
