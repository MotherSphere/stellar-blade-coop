-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's real size: while a roster row with resize=true is worn, the body bones of EVE's skeleton get
-- TranslationRetargetingMode AnimationScaled (2), so her clips scale each bone's move to the worn mesh's bone lengths.
-- The write goes through UE4SS reflection on USkeleton.BoneTree[i].TranslationRetargetingMode (BoneTree at +0x38,
-- FBoneNode 0x10 bytes, the mode byte at +0xC). The pose decode 0x143f9a0c0 reads that byte for every track at each
-- decode, so the change shows on the next decode with no refresh call (UE 4.26 source AnimCompressionTypes.cpp:731).
-- Enum values (EBoneTranslationRetargetingMode, table 0x1466602c0): 0 Animation, 1 Skeleton, 2 AnimationScaled,
-- 3 AnimationRelative, 4 OrientAndScale.
-- The bones: Bip001 and every bone under it whose byte is Animation, except names with Hair, Skirt, Cape or Tail.
-- Root, the 8 breast helper bones (Skeleton) and Bip001-Prop1 (AnimationRelative) stay. A cooked BoneTree holds no
-- bone names (FBoneNode's Name_DEPRECATED is zero: USkeleton builds it with AddZeroed, Skeleton.cpp:646 and :719).
-- BoneTree index i is the skeleton's ReferenceSkeleton bone i, which UE4SS cannot read. The names come from the
-- body component's GetBoneName(i) and GetParentBone(name), which read the worn mesh's own RefSkeleton. Its order equals
-- the skeleton's only when the mesh was built in that order (a merged mesh's new bones go at the end,
-- Skeleton.cpp:700-720).
-- So apply refuses unless every non-Animation byte of the skeleton sits on a name that fits it: Skeleton on a Breast
-- bone, AnimationRelative on Bip001-Prop1. Every old byte is kept; restore writes them back.
-- CH_P_EVE_01_Skeleton in the paks of build 26123051 has no AnimationScaled byte (3756 Animation, 8 Skeleton,
-- 1 AnimationRelative). A 2 found on it is ours from an earlier Lua load: apply keeps it as Animation, the first
-- restore of a Lua load with nothing kept puts every 2 back to Animation.
local U=require('core.unreal')
local valid,text=U.valid,U.text
local Size={}
Size.SKELETON='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton'
Size.ANIMATION,Size.SKELETAL,Size.SCALED,Size.RELATIVE=0,1,2,3
Size.PHYSICS={'Hair','Skirt','Cape','Tail'}
local function path_of(o) return text(o:GetFullName()):match('^%S+ (.+)$') end
local function tree_of(skeleton)
    local tree=U.value_of(skeleton.BoneTree)
    return tree,tree:GetArrayNum()
end
-- On UE4SS 3.0.1 a read past the end grows the array: only 1..n is read.
local function mode(tree,i) return U.value_of(tree[i].TranslationRetargetingMode) end
local function physics(name)
    for _,word in ipairs(Size.PHYSICS) do if name:find(word,1,true) then return true end end
    return false
end
-- The BoneTree indexes (1-based) to set, or nil, why.
local function pick(tree,n,body)
    local count=math.min(n,body:GetNumBones())
    local names,under,picked={},{},{}
    for i=1,count do names[i]=text(body:GetBoneName(i-1)) end
    for i=1,n do
        local m=mode(tree,i)
        if m==Size.SKELETAL or m==Size.RELATIVE then
            local name=names[i]
            if not name then return nil,'bone '..(i-1)..' has no name on the body' end
            if m==Size.SKELETAL and not name:find('Breast',1,true) or m==Size.RELATIVE and name~='Bip001-Prop1' then
                return nil,"the body's bone order is not the skeleton's ("..name..' at '..(i-1)..')'
            end
        end
    end
    for i=1,count do
        local name=names[i]
        under[name]=name=='Bip001' or i>1 and under[text(body:GetParentBone(FName(name)))]==true
        local m=mode(tree,i)
        if under[name] and (m==Size.ANIMATION or m==Size.SCALED) and not physics(name) then picked[#picked+1]=i end
    end
    if #picked==0 then return nil,'no Bip001 bone on the body' end
    return picked
end

function Size.new()
    local self={}
    local skeleton,old -- While applied: the skeleton and {[i]=byte} of every byte written.
    local swept=false -- The first restore of a Lua load with nothing kept has looked for bytes left at 2.
    -- Writes bytes {[i]=byte} into skeleton's BoneTree; every write is tried. Returns ok, the first error.
    local function write(sk,bytes)
        local tree,first=U.value_of(sk.BoneTree),nil
        for i,b in pairs(bytes) do
            local ok,e=pcall(function() tree[i].TranslationRetargetingMode=b end)
            if not ok and not first then first=e end
        end
        return first==nil,first
    end
    -- Sets AnimationScaled on the body bones of sk, reading the bone names on body. Returns ok, line.
    function self.apply(sk,body)
        sk=valid(sk)
        if not sk then return false,'the body has no skeleton' end
        local path=path_of(sk)
        if path~=Size.SKELETON then return false,'the body is not on EVE\'s skeleton ('..tostring(path)..')' end
        if skeleton and valid(skeleton)==sk then return true,'real size already on' end
        if skeleton then self.restore() end
        local ok,picked,why=pcall(function() local tree,n=tree_of(sk); return pick(tree,n,body) end)
        if not ok then return false,'bones not read: '..tostring(picked) end
        if not picked then return false,why end
        local tree=tree_of(sk)
        local keep,set={},{}
        for _,i in ipairs(picked) do keep[i]=Size.ANIMATION; set[i]=Size.SCALED end -- Scaled is never shipped: see top.
        local done,e=write(sk,set)
        if not done then
            write(sk,keep)
            return false,'AnimationScaled not written: '..tostring(e)
        end
        skeleton,old,swept=sk,keep,true
        return true,'real size on '..#picked..' bones'
    end
    -- Puts the kept bytes back. Returns ok, line.
    function self.restore()
        if not skeleton then
            if swept then return true,'real size was not on' end
            swept=true
            local sk=valid(StaticFindObject(Size.SKELETON))
            if not sk then return true,'real size was not on' end
            local ok,left=pcall(function()
                local tree,n=tree_of(sk)
                local t={}
                for i=1,n do if mode(tree,i)==Size.SCALED then t[i]=Size.ANIMATION end end
                return t
            end)
            if not ok then return false,'bones not read: '..tostring(left) end
            if next(left)==nil then return true,'real size was not on' end
            local done,e=write(sk,left)
            return done,done and 'real size off (left on by an earlier Lua load)'
                or 'real size not taken off: '..tostring(e)
        end
        local sk,bytes=valid(skeleton),old
        skeleton,old=nil,nil
        if not sk then return true,'real size off with its skeleton unloaded' end
        local done,e=write(sk,bytes)
        return done,done and 'real size off' or 'real size not taken off: '..tostring(e)
    end
    -- The skeleton the size is on, or nil.
    function self.on() return skeleton end
    return self
end
return Size
