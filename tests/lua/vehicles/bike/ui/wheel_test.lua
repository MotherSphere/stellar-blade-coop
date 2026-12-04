-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The bike's function wheel entry: its title and the run it asks, over a fake run.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local E,T=require('vehicles.bike.ui.wheel'),require('ui.text')
local asked; local e=E.new({run=function(n) asked=n; return false,'EVE is busy' end})
local ok,m=e.run(); assert(e.title(T.en)=='Bike' and asked=='bike' and ok==false and m=='EVE is busy' and e.shown==nil)
-- The module lists its export, which the loader sets to the stub (a blank slot) when the module is off.
local listed=false
for _,x in ipairs(require('vehicles.bike.wiring').exports) do listed=listed or x=='bike_wheel' end
local STUB=require('main.loader').STUB
assert(listed and STUB.title(T.en)==nil and STUB.run()==nil,'Listed in its wiring; the stub is a blank slot')
print('bike_wheel_test ok')
