-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Warp to Xion's function wheel entry: without the zSBO_Xion pak it asks nothing and says so, with it it asks coop xion.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local E,T=require('world.maps.sboxion.ui.wheel'),require('ui.text')
local asked,ver=nil,nil
local e=E.new({run=function(n) asked=n; return true,'asked' end,gate=function() return ver,'no pak found' end,
    words=function() return T.en end})
local ok,m,shown=e.run()
assert(ok==false and asked==nil and m:find('zSBO_Xion') and shown==T.en.xion.no_pak,'No pak: nothing asked, why said')
ver=3; assert(e.run()==true and asked=='xion' and e.title(T.en)==T.en.xion.wheel)
-- The module lists its export, which the loader sets to the stub (a blank slot) when the module is off.
local listed=false
for _,x in ipairs(require('world.maps.sboxion.wiring').exports) do listed=listed or x=='sboxion_wheel' end
local STUB=require('main.loader').STUB
assert(listed and STUB.title(T.en)==nil and STUB.run()==nil,'Listed in its wiring; the stub is a blank slot')
print('sboxion_wheel_test ok')
