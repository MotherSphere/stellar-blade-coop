-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's wiring (world/weather/): the state for the native part's weather and the region and weather flag
-- day/night's sky ask carries. Day/night's reason is read late through M (its export's reason()).
return {
uses={'world.daynight','online.mmo'},
exports={'weather'},
new=function(M)
local U=require('core.unreal')
local Rule=require('world.weather.rule')
local daynight=require('main.loader').get(M,'world.daynight','daynight')
-- The SBO shared world's joined flag (online/mmo/mmo.lua's state()): the realm counts as not solo.
local realm=require('main.loader').get(M,'online.mmo','realm')
M.weather=require('world.weather.weather').new({log=M.log,ask=function(line) return M.ask(line)() end,
    status=function() return M.link and M.link.status() end,settings=M.settings,
    her=function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end,address=U.address,map_of=U.map_of,
    solo=function()
        local L=M.link
        local r=realm()
        return Rule.solo({mode=L and L.mode(),members=L and L.members() or {},match=L and L.match(),
            realm=r~=nil and r.state~=nil and r.state().joined})
    end,
    why=function()
        local d=daynight()
        return d and d.reason and d.reason() or nil
    end,
    tell=M.tell})
return require('world.weather.commands').new({weather=M.weather})
end,
}
