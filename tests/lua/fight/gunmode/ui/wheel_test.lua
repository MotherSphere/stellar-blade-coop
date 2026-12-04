-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Gun mode's function wheel entry: its title and the run it asks, over a fake run. An off module's slot is blank.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local E,T=require('fight.gunmode.ui.wheel'),require('ui.text')
local asked; local e=E.new({run=function(n) asked=n; return true,'gun mode on' end})
assert(e.title(T.en)=='Gun mode' and select(2,e.run())=='gun mode on' and asked=='gun')
assert(e.shown==nil,'No shown')
-- The module lists its export, which the loader sets to the stub (a blank slot) when the module is off.
local listed=false
for _,x in ipairs(require('fight.gunmode.wiring').exports) do listed=listed or x=='gunmode_wheel' end
local STUB=require('main.loader').STUB
assert(listed and STUB.title(T.en)==nil and STUB.run()==nil,'Listed in its wiring; the stub is a blank slot')
print('gunmode_wheel_test ok')
