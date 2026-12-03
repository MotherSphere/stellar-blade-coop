-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/rules.lua: Beta Seeds earned by a run and the price of each reward.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local R=require('online.modes.sp.economy.rules')

local function run(tier,waves,sub,fin,ended) return R.earned({tier=tier,waves=waves,subboss=sub,final=fin,ended=ended}) end
local full={40,67,75,102,130,180}
for t=1,6 do assert(run(t,20,true,true,'clear')==full[t],'full '..t..' '..run(t,20,true,true,'clear')) end
assert(run(3,12,true,false,'fail')==34,'t3 fail')
assert(run(2,9,false,false,'fail')==18,'t2 fail')
assert(run(4,20,true,true,'quit')==0,'quit')
-- a raid run pays 0 here: world.raids pays the raid itself
assert(R.earned({tier=4,waves=0,subboss=false,final=true,ended='clear',kind='raid'})==0,'raid')
assert(R.price('colour',1)==15 and R.price('accessory',2)==37 and R.price('track',4)==37)
assert(R.price('colour',6)==60 and R.price('prime',6)==150 and R.price('prime',1)==150)
assert(R.price('hat',1)==nil and R.price('colour',7)==nil and R.price('colour',0)==nil)
print('rules_test ok')
