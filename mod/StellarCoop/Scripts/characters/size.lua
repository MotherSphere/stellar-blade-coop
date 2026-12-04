-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's real size: while a roster row with resize=true is worn, characters holds a claim on
-- core/skeleton_size.lua. That file sets TranslationRetargetingMode AnimationScaled (2) on the body bones of EVE's
-- skeleton. The bytes, the slots, the refusals and the kept old bytes are its own. apply claims, restore releases.
-- Another module's claim keeps the bytes on after restore.
local Skel=require('core.skeleton_size')
local Size={}
local WHO='characters'
local function mine()
    for _,who in ipairs(Skel.claims()) do if who==WHO then return true end end
    return false
end

function Size.new()
    local self={}
    local swept=false -- The first restore of this object with no claim has looked for bytes left at 2.
    -- Sets AnimationScaled on the body bones of sk. Returns ok, line.
    function self.apply(sk)
        local ok,line=Skel.claim(WHO,{Skeleton=sk})
        if ok then swept=true end
        return ok,line
    end
    -- Drops the claim; the last claim puts the kept bytes back. Returns ok, line.
    function self.restore()
        if not mine() and swept then return true,'real size was not on' end
        swept=true
        return Skel.release(WHO)
    end
    -- The skeleton the size is on while characters holds a claim, or nil.
    function self.on() return mine() and Skel.on() or nil end
    return self
end
-- SKELETON, BONES and the byte constants are core/skeleton_size.lua's: reads and writes go there.
return setmetatable(Size,{__index=Skel,__newindex=Skel})
