-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet's hair parts (Schizo 1 Dec 2026: the headphones of SB's Poppin Twin Tails, the hat of k7_ScarletHair):
-- the material slot names of a hair fit's mesh, read once a mesh into closet/fits.lua's Fits.SLOT_NAMES. A hair with
-- no part toggles of its own then gets one toggle per slot (Fits.pack's hair_parts), so its Colour and options page
-- lists them under Parts, closet/options.lua keeps them and closet/head/wear.lua hides the ones turned off.
--
-- Parts.read(fit_id, o) -> true (the fit has its parts: read now, read before or the pack's own), or false and why.
--   o: {log, load=fn(mesh path) -> USkeletalMesh or nil, why (default closet/dress.lua's Dress.usable)}.
--   One line a mesh read: '<mesh>: n slot(s): 0=<name> 1=<name> ...' (the slot names seen in game).
--
-- The game's part (SB-Win64-Shipping.exe, build 26123051, read 1 Dec 2026):
--   FSkeletalMaterial.MaterialSlotName: an FName at +0x8, property params 0x146650eb8 (name 0x145a753e0
--     'MaterialSlotName'); USkeletalMesh.Materials is the TArray of FSkeletalMaterial (closet/ui/probe.lua reads it
--     the same way).
local U=require('core.unreal')
local Fits=require('closet.fits')
local Parts={}

function Parts.read(fit_id,o)
    o=o or {}
    local f=Fits.get(fit_id)
    if not (f and f.Slot=='Hair') then return false,tostring(fit_id)..' is not a hair' end
    if #((f.Controls or {}).MaterialToggles or {})>0 then return true end -- Its pack's own, or read before.
    local path=f.Mesh or ''
    if path=='' then return false,fit_id..' has no mesh' end
    if not Fits.SLOT_NAMES[path] then
        local mesh,why=(o.load or require('closet.dress').usable)(path)
        if not mesh then return false,tostring(why) end
        local names,words={},{}
        U.each(mesh.Materials,function(i,s)
            names[i-1]=U.text(U.value_of(s).MaterialSlotName) or ''
            words[#words+1]=(i-1)..'='..names[i-1]
        end)
        if names[0]==nil then return false,path..' has no material slot' end
        Fits.SLOT_NAMES[path]=names
        if o.log then o.log('hair parts: '..path..': '..#words..' slot(s): '..table.concat(words,' ')) end
    end
    Fits.choose(fit_id,f.Variant or 1) -- Its fit made again with the parts.
    return #((Fits.get(fit_id).Controls or {}).MaterialToggles or {})>0
end

return Parts
