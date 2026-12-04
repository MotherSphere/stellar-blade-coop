-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/wiring.lua) with the Steam link: M.characters.tick runs wear's tick, then the
-- stage's; M.characters.stop gives EVE's look back on the menu stage, then leaves it, then runs wear's stop; the stage's
-- DLL calls go through package.loadlib on the mod folder's StellarCoop.dll; a new Lua load whose first tick finds the
-- stage still entered leaves it.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={GetPlayer=function() return nil end}
local order={}
local Wear=require('characters.wear')
local wear_new=Wear.new
Wear.new=function(o)
    local w=wear_new(o)
    w.tick=function() order[#order+1]='wear tick' end
    w.stop=function() order[#order+1]='wear stop' end
    return w
end
local Stage=require('characters.stage')
local stage_new=Stage.new
Stage.new=function(o)
    local st=stage_new(o)
    local off=st.off
    st.off=function() order[#order+1]='restore'; return off() end
    return st
end
local answer={state=1,leave=6}
local dlls={}
package.loadlib=function(dll,name)
    dlls[#dlls+1]=dll
    local which=name:match('^coop_stage_(%a+)$')
    if not which then return nil,'not exported' end
    return function(...)
        assert(select('#',...)==8,name..': 8 arguments')
        order[#order+1]=which
        return table.unpack({...},1,answer[which])
    end
end
local function store() return {save=function() return true end,load=function() end,clear=function() end} end
local function wired()
    order={}
    local M={off_modules={},folder='C:\\SB\\Mods\\StellarCoop',print=function() end,tell=function() end,
        link={store=store,status=function() end},closet={worn=function() end},wear={worn=function() end}}
    require('characters.wiring').new(M)
    return M
end
-- A new Lua load with the stage entered (state on) and no creator open: the first tick leaves it, after wear's tick.
local M=wired()
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state,leave',table.concat(order,','))
assert(dlls[1]=='C:\\SB\\Mods\\StellarCoop\\StellarCoop.dll',tostring(dlls[1]))
order={}
M.characters.tick()
assert(table.concat(order,',')=='wear tick','Left: wear tick only')
-- coop off: EVE's look back on the stage, the leave, then wear's stop.
M=wired()
M.characters.stop()
assert(table.concat(order,',')=='restore,leave,wear stop',table.concat(order,','))
-- A leave answered wait at coop off: wear's stop still runs (the DLL's coop_tick finishes the leave).
answer.leave=7
M=wired()
M.characters.stop()
assert(table.concat(order,',')=='restore,leave,wear stop',table.concat(order,','))
-- Idle at the first tick: no leave.
answer.state=8
M=wired()
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state',table.concat(order,','))
print('characters_wiring_test ok')
