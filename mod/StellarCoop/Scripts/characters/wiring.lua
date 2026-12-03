-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/): coop character, which hands its words to M.characters, the wear of a
-- characters/roster.lua row on EVE (characters/wear.lua), logging [CH] lines. It is built with the Steam link only:
-- its choice lives in coop-character.txt and it reads the status line's theater= field. main/pass.lua runs its tick;
-- coop off stops it. It reads the closet's worn() and coop wear's worn() (module eve) at each call: while either is on,
-- no character goes on. An off module's stub reads nil: it holds nothing.
return {
uses={'closet','eve'},
exports={'characters'},
new=function(M)
if M.link then
    M.characters=require('characters.wear').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
        store=M.link.store('coop-character.txt'),status=function() return M.link.status() end,
        closet_worn=function() return M.closet.worn() end,wear_worn=function() return M.wear.worn() end})
end
return require('characters.commands').new({wear=M.characters})
end,
}
