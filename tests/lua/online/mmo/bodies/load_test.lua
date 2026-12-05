-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.mmo's copy of characters/wear.lua's load and class_of (online/mmo/bodies/load.lua), with its own tests: in
-- memory first, else LoadAsset, else the asset registry helpers' GetAsset (an SBO pak asset the cooked registry does
-- not list); a class by its Blueprint's package; a mesh with a null Skeleton refused.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local function obj(name,more)
    local o={name=name,IsValid=function() return true end,type=function() return 'UObject' end}
    for k,v in pairs(more or {}) do o[k]=v end
    return o
end
local memory,registry,calls={},{},{}
StaticFindObject=function(path)
    if path=='/Script/AssetRegistry.Default__AssetRegistryHelpers' then
        return obj('helpers',{GetAsset=function(_,data)
            calls[#calls+1]='GetAsset '..data.ObjectPath
            return registry[data.ObjectPath]
        end})
    end
    return memory[path]
end
LoadAsset=function(path)
    calls[#calls+1]='LoadAsset '..path
    if path=='/Game/Disk/Mesh.Mesh' then memory[path]=obj('Mesh',{Skeleton=obj('Skel')}) end
    if path=='/Game/Disk/Hair_AnimBP.Hair_AnimBP' then memory[path..'_C']=obj('Hair_AnimBP_C') end
    if path=='/Game/Sbo/Kaya.Kaya' then error('not in the registry') end
end
FName=function(s) return s end
local Load=require('online.mmo.bodies.load')
-- In memory: no load.
memory['/Game/Here.Here']=obj('Here')
assert(Load.asset('/Game/Here.Here').name=='Here' and #calls==0)
assert(Load.asset('')==nil and Load.asset(nil)==nil and #calls==0)
-- LoadAsset brings it in.
assert(Load.asset('/Game/Disk/Mesh.Mesh').name=='Mesh' and calls[1]=='LoadAsset /Game/Disk/Mesh.Mesh')
-- LoadAsset misses (an SBO pak asset): GetAsset.
registry['/Game/Sbo/Kaya.Kaya']=obj('Kaya')
assert(Load.asset('/Game/Sbo/Kaya.Kaya').name=='Kaya' and calls[#calls]=='GetAsset /Game/Sbo/Kaya.Kaya')
-- Nowhere: nil.
assert(Load.asset('/Game/Gone.Gone')==nil)
-- A class: its Blueprint's package loaded, then the class found.
assert(Load.class_of('/Game/Disk/Hair_AnimBP.Hair_AnimBP_C').name=='Hair_AnimBP_C')
-- null skeleton guard: a SkeletalMesh with no Skeleton is refused, one with it is given.
memory['/Game/NoSkel.NoSkel']=obj('NoSkel')
assert(Load.mesh('/Game/NoSkel.NoSkel')==nil)
assert(Load.mesh('/Game/Disk/Mesh.Mesh').name=='Mesh')
print('online/mmo/bodies load_test ok')
