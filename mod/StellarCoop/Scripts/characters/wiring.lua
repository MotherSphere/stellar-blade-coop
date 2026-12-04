-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/): coop character, which hands its words to M.characters, the wear of a
-- characters/roster.lua row on EVE (characters/wear.lua), logging [CH] lines. It is built with the Steam link only:
-- its choice lives in coop-character.txt and it reads the status line's theater= field. main/pass.lua runs its tick;
-- coop off stops it. It reads the closet's worn() and coop wear's worn() (module eve) at each call: while either is on,
-- the wear puts no character on. coop character goes through characters/front.lua: a notice on screen for each
-- answer (ui/text's characters words), and a Stellar Closet look set aside first through the closet's exports
-- (choices, off, wear; characters/aside.lua, kept in coop-character-closet.txt) and worn again at coop character off.
-- An off module's stub reads nil: it holds nothing. The stage's DLL calls (coop character stage on|off) go through
-- M.characters too: its tick runs wear's tick, then the stage's (the leave asked again, the menu show); its stop gives
-- EVE's look back on the stage and leaves it, then runs wear's stop.
return {
uses={'closet','eve'},
exports={'characters'},
new=function(M)
if M.link then
    M.characters=require('characters.wear').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
        store=M.link.store('coop-character.txt'),status=function() return M.link.status() end,
        closet_worn=function() return M.closet.worn() end,wear_worn=function() return M.wear.worn() end})
end
-- coop character stage: a row on SB's menu stage (characters/stage.lua). Its post-hook on the stage's
-- NotifyBP_SetupTarget is registered the first time the stage is found and stays while the module is off.
local stage=require('characters.stage').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
    hook=function(path,cb)
        RegisterHook(path,function()
            if M.off_modules['characters'] then return end
            cb()
        end)
    end,
    native=M.link and M.folder and function(name) return package.loadlib(M.folder..'\\StellarCoop.dll',name) end})
if M.characters then
    local tick,stop=M.characters.tick,M.characters.stop
    function M.characters.tick()
        tick()
        stage.tick()
    end
    function M.characters.stop()
        local ok,e=pcall(stage.close)
        if not ok then M.print('[StellarCoop][CH] stage stop: '..tostring(e)..'\n') end
        stop()
    end
end
local commands=require('characters.commands').new({wear=M.characters,stage=stage})
local aside=M.link and require('characters.aside').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
    store=M.link.store('coop-character-closet.txt'),closet=function() return M.closet end})
return require('characters.front').new({commands=commands,wear=M.characters,aside=aside,
    tell=function(key,arg) M.tell(function(w) return string.format(w.characters[key],arg) end) end})
end,
}
