-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.mmo's copy of characters/wear.lua's load and class_of (December 2026), with online/partner/puppet.lua's null
-- Skeleton guard: its own from then on. An asset by its game path: in memory, else LoadAsset (the cooked registry),
-- else the asset registry helpers' GetAsset (an asset of SBO's own pak zSBO_Characters_P, which the cooked registry
-- does not list). nil when '' or not on this PC. An AnimBP class by its path (..._C): in memory, else its Blueprint's
-- package loaded, then the class looked up again. mesh(path): a SkeletalMesh, refused (nil) when its Skeleton is null:
-- SetSkeletalMesh reads it unchecked, an access violation no pcall catches (a CNS mesh did it on 2026-10-31).
local U=require('core.unreal')
local valid=U.valid
local Load={}
function Load.asset(path)
    if path==nil or path=='' then return nil end
    local a=valid(StaticFindObject(path))
    if a then return a end
    local ok,loaded=pcall(LoadAsset,path)
    a=ok and valid(loaded) or valid(StaticFindObject(path))
    if a then return a end
    local got
    ok,got=pcall(function()
        local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        return helpers:GetAsset({ObjectPath=FName(path)})
    end)
    return ok and valid(got) or nil
end
function Load.class_of(path)
    if path==nil or path=='' then return nil end
    local c=valid(StaticFindObject(path))
    if c then return c end
    Load.asset(path:sub(1,-3))
    return valid(StaticFindObject(path)) or Load.asset(path)
end
function Load.mesh(path)
    local m=Load.asset(path)
    if m and not valid(m.Skeleton) then return nil end
    return m
end
return Load
