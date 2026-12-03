-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The wiring of world tiers (fight/tiers/): SP's world tier lines on the open world's enemies, their kills paid in Beta
-- Seeds through online.modes.sp's sp_world export. Without SP installed it opens no file and sends the native part
-- tiers off only.
-- main/pass.lua ticks M.tiers every 250 ms, also after coop off (the tick then takes the kills it saw and asks
-- nothing). The page (ui/page.lua, export tiers_page) is a module page under MODES while SP is installed. coop tiers
-- is commands.lua's.
return {
uses={'online.modes.sp','online.modes.race'},
exports={'tiers','tiers_page'},
new=function(M)
local print=M.print
local log=function(m) print('[StellarCoop][WT] '..tostring(m)..'\n') end
-- online.modes.sp's view, read at each call: its stub while that module is off answers nothing (not installed).
local world=require('main.loader').view(M,'sp_world')
M.tiers=require('fight.tiers.tiers').new({
    status=function() return M.link and M.link.status() end,
    ask=function(line) return M.ask(line)() end,
    world=world,
    -- Another mode's run turns the tiers off. Night Operation's run and SP's trip come through world.busy(); the
    -- online modes through the link mode.
    runs={function() if M.race.armed()==true then return 'a race is on' end end},
    mode=function() return M.link and M.link.mode() end,
    off=function() return M.off end,
    files=require('core.link').files,
    folder=M.folder,
    tell=M.tell,
    log=log,
    clock=os.clock,
    now=os.time,
})
M.tiers.installed=function() return world.installed()==true end
M.tiers_page=require('fight.tiers.ui.page').new({installed=M.tiers.installed,state=M.tiers.state,set=M.tiers.set,
    pay=M.tiers.pay})
return require('fight.tiers.commands').new({tiers=M.tiers})
end,
}
