-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Xion lift's wiring (world/xionlift/): with the Steam link only, the lift (world/xionlift/lift.lua) with its
-- record per account and co-op save (coop-lift-<steamid>-<saves><index>.txt), its actors' paths kept in
-- coop-lift-actors.txt for the next Lua load's sweep, its notices in the menu's words, SBO Xion read late through
-- M.sboxion (its can_enter, enter_at and leave), the keep asked for every SB asset it shows or plays; coop lift.
-- main/pass.lua ticks it each 250 ms and asks its hint, main/frame.lua runs its ride each frame, main/keys.lua and
-- main/input.lua give it menu_key's press in its cabin, main/commands.lua stops it at coop off.
return {
uses={'world.maps.sboxion'},
exports={'lift'},
new=function(M)
local print=M.print
if M.link then require('core.keep').want(require('world.xionlift.data').KEEP) end
M.lift=M.link and require('world.xionlift.lift').new({
    log=function(m) print('[StellarCoop][LF] '..tostring(m)..'\n') end,
    status=function() return M.link.status() or '' end,me=require('core.where').me,slot=M.coop_slot,
    mode=function() return M.link.mode() end,photo=function() return M.photo_state() end,
    busy=function() return M.riding() and 'EVE is on the bike' or nil end,
    read=function(name) return M.link.read_file(name) end,
    write=function(name,text) return M.link.write_file(name,text) end,
    store=M.link.store('coop-lift-actors.txt'),
    sboxion=function() return M.sboxion end,
    say=function(key,extra)
        M.tell(function(w) return extra and string.format(w.lift[key],extra) or w.lift[key] end)
    end,
    engine=require('world.xionlift.engine')})
return require('world.xionlift.commands').new({lift=M.lift})
end,
}
