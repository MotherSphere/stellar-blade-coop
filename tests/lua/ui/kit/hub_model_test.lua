-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local HubModel=require('ui.kit.hub_model')
local seen
local function tab(id,title) return {id=id,title=function(w) seen=w; return title end} end
local tabs={tab('online','Online'),tab('closet',nil),tab('shop',''),tab('settings','Settings'),tab('help','Help')}
local m,w=HubModel.new(),{}
local list=m.list(tabs,w)
assert(seen==w,'title gets the words')
assert(#list==3 and list[1].id=='online' and list[2].tab==tabs[4] and list[3].label=='Help','nil and empty titles hide')
assert(m.pick(list,'settings')==2 and m.pick(list,'closet')==nil and m.pick(list,nil)==nil)
assert(m.step(list,3,1)==1 and m.step(list,1,-1)==3 and m.step(list,2,1)==3,'wraps')
assert(m.last==nil)
