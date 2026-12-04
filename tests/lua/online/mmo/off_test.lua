-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
dofile('tests/lua/main/isolation.lua')('online.mmo')
-- coop realm spike with online.mmo off spawns nothing: its body (online/mmo/bodies/spike.lua) never runs. The same
-- word with the module on reaches it, so the spy is the one the module loads.
local runs=0
local real_spike=require('online.mmo.bodies.spike')
package.loaded['online.mmo.bodies.spike']={CLASS=real_spike.CLASS,new=function()
    return {run=function() runs=runs+1 return true,'spawned' end}
end}
local real_wiring=require('online.mmo.wiring')
package.loaded['online.mmo.wiring']=nil
package.preload['online.mmo.wiring']=function() error('injected: online/mmo/wiring.lua does not load') end
load_main(true)
pcall(handler,nil,{'realm','spike'})
assert(runs==0,'online.mmo off: coop realm spike ran its body')
package.preload['online.mmo.wiring'],package.loaded['online.mmo.wiring']=nil,real_wiring
load_main(true)
coop('realm','spike')
assert(runs==1,'online.mmo on: coop realm spike did not reach online/mmo/bodies/spike.lua')
package.loaded['online.mmo.bodies.spike']=real_spike
print('online.mmo_off_test ok')
