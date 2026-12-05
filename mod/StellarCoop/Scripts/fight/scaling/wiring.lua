-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The wiring of Enemy scaling (fight/scaling/): every enemy raised by the player count, n from online.modes.sp's
-- sp_party export (SP runs, its fake count) or the online session's linked pair. main/pass.lua ticks M.scaling every
-- 250 ms; it asks nothing after coop off. coop scaling is commands.lua's. scaling_on: true while enemies are raised.
return {
uses={'online.modes.sp'},
exports={'scaling','scaling_on'},
new=function(M)
local print=M.print
local Scaling=require('fight.scaling.scaling')
M.scaling=Scaling.new({
    settings=M.settings,
    -- online.modes.sp's party view, nil while that module is off: then n comes from the pair alone.
    party=require('main.loader').get(M,'online.modes.sp','sp_party'),
    -- The pair is linked: a host or guest session with the friend linked (online/modes/sp/coop.lua's rule).
    pair=function()
        local link=M.link
        if not link then return false end
        local mode=link.mode()
        local _,linked=link.friend()
        return (mode=='host' or mode=='guest') and (linked==true or (link.loopback and link.loopback()==true))
    end,
    ask=function(line) return M.ask(line)() end,
    off=function() return M.off end,
    status=function() return M.link and M.link.status() end,
    log=function(m) print('[StellarCoop][SCALE] '..tostring(m)..'\n') end,
    -- The host's four settings and n to the guest on mode word scale.
    mode=function() return M.link and M.link.mode() end,
    send=function(text) return M.link~=nil and M.link.mode_line(Scaling.WORD,text)==true end,
    take=function() return M.link and M.link.take_mode(Scaling.WORD) or {} end,
    clock=os.clock,
})
M.scaling_on=function() return M.scaling.on() end
return require('fight.scaling.commands').new({scaling=M.scaling})
end,
}
