-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A fake UE4SS skeleton and body for the tests of core/skeleton_size.lua and characters/size.lua: a small copy of
-- EVE's bone layout (Root, Bip001, two breast helpers with mode Skeleton, physics-named bones, Bip001-Prop1 with mode
-- AnimationRelative, a bone beside Bip001). BoneTree raises on a read or write outside 1..n (UE4SS 3.0.1 grows the
-- array on such a read). Returns fake(path) -> {skeleton=, body=, bones={{name,parent,mode}}, table=, modes(), writes=}
-- with skeleton.BoneTree, body Skeleton, GetNumBones, GetBoneName(i) and GetParentBone(name). table is this layout's
-- core/eve_bones.lua for BONES. writes counts the bytes written.
local EVE='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton'
local BONES={ -- name, parent (0-based, -1 for none), mode byte
    {'Root',-1,0},{'Bip001',0,0},{'Bip001-Pelvis',1,0},{'Bip001-Spine',2,0},
    {'Dm-L-Breast',3,1},{'Ab-R-Breast',3,1},{'HBN_Hair01',3,0},{'Ab-Skirt-F',2,0},
    {'Bip001-Prop1',1,3},{'Link_Camera',0,0},{'Bip001-L-Calf',2,0},{'Dm-Cape',10,0},{'Ab-Tail',10,0}}
-- The bones (0-based) the plan's rule picks out of BONES.
local PICKED={[1]=true,[2]=true,[3]=true,[10]=true}
-- The same as core/eve_bones.lua would list it (1-based slots).
local TABLE={count=13,modes={[1]={5,6},[3]={9}},scaled={{2,4},{11,11}}}
FName=FName or function(s) return s end
return function(path)
    local f={bones={},picked=PICKED,EVE=EVE,table=TABLE,writes=0}
    for i,b in ipairs(BONES) do f.bones[i]={name=b[1],parent=b[2],mode=b[3]} end
    local n=#f.bones
    local tree=setmetatable({},{__index=function(_,i)
        assert(type(i)=='number' and i>=1 and i<=n,'BoneTree read outside 1..'..n..': '..tostring(i))
        return f.bones[i].node
    end})
    function tree:GetArrayNum() return n end
    for i,b in ipairs(f.bones) do
        b.node=setmetatable({},{__index=function(_,k) assert(k=='TranslationRetargetingMode'); return b.mode end,
            __newindex=function(_,k,v)
                assert(k=='TranslationRetargetingMode')
                if f.fail_at==i then error('write failed',0) end
                b.mode=v
                f.writes=f.writes+1
            end})
    end
    f.skeleton={BoneTree=tree,alive=true}
    function f.skeleton.type() return 'UObject' end
    function f.skeleton:IsValid() return self.alive end
    function f.skeleton:GetFullName() return 'Skeleton '..(path or EVE) end
    -- The body's bone names: the skeleton's order unless f.order lists other names.
    f.body={Skeleton=f.skeleton}
    local function names()
        if f.order then return f.order end
        local t={}
        for i,b in ipairs(f.bones) do t[i]=b.name end
        return t
    end
    function f.body:GetNumBones() return f.count or #names() end
    function f.body:GetBoneName(i) return names()[i+1] or 'None' end
    function f.body:GetParentBone(name)
        for _,b in ipairs(f.bones) do
            if b.name==name then return b.parent>=0 and f.bones[b.parent+1].name or 'None' end
        end
        return 'None'
    end
    function f.modes() local t={} for i,b in ipairs(f.bones) do t[i]=b.mode end return t end
    return f
end
