-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/shop_model.lua over fakes: one Shop category with a row a shop, the lock word off a co-op save, the same row
-- tables at each call, select through owner, no category with no shop, no owner for a row of another model.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local Shop=require('ui.kit.shop_model')
local W=T.en

local list={{id='team'},{id='night'}}
local slot_ok,slots=true,{}
local model=Shop.new{words=function() return W end,shops=function() return list end,
    coop_slot=function(what) slots[#slots+1]=what; return slot_ok,'why' end}
assert(model.LIST==1 and Shop.AWAY.shop_team and Shop.AWAY.shop_night,'One category; both shops away')
local cats=model.categories({})
assert(#cats==1 and cats[1].id=='shop' and cats[1].label=='Shop' and #cats[1].sections==1
    and cats[1].sections[1].label=='Shop','One Shop category')
local rows=cats[1].sections[1].rows
assert(#rows==2 and rows[1].text=='Team shop' and rows[2].text=='Night Operation shop' and rows[1].shown==nil
    and rows[2].shown==nil,'A row a shop, no value on a co-op save')
assert(rows[1].id=='team' and rows[2].id=='night' and rows[1].page==nil,'Ids: the shop ids, no page field')
assert(slots[1]=='shop','The co-op save check asked for the shop')
local again=model.categories({})[1].sections[1].rows
assert(again[1]==rows[1] and again[2]==rows[2],'The same row tables at each call')
-- Select through owner: point, then select gives the shop's away step.
local m=model.owner(rows[1])
assert(m and m.change==nil,'An owner with no change')
m.point({},rows[1])
assert(m.current({})==rows[1] and m.select({},0,nil)=='shop_team','Select: shop_team')
m=model.owner(rows[2]); m.point({},rows[2]); assert(m.select({},0,nil)=='shop_night')
m.close(); model.forget()
-- Off a co-op save: the lock word as the value; select only says it.
slot_ok=false
rows=model.categories({})[1].sections[1].rows
assert(rows[1].shown=='Co-op save only' and rows[2].shown=='Co-op save only','The lock word')
m=model.owner(rows[1]); m.point({},rows[1]); assert(m.select({},0,nil)=='locked','Locked')
slot_ok=true
assert(model.categories({})[1].sections[1].rows[1].shown==nil,'Back on a co-op save: no value')
-- No shop (both shop modules off): no category.
list={}
assert(#model.categories({})==0,'No shop: no category')
-- A row of another model: no owner.
assert(model.owner({id='team'})==nil and model.owner({id='host'})==nil,'A foreign row: no owner')
print('shop_model_test ok')
