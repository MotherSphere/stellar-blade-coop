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
-- BoneTree index i is the skeleton's ReferenceSkeleton bone i, which UE4SS cannot read. The worn mesh's own bone order
-- is not the skeleton's (CH_P_EVE_08 differs from bone 26 on), so its names cannot stand in. The slots come from
-- characters/eve_bones.lua, written by tools/characters/bonetree.py from the skeleton of build 26123051.
-- apply refuses unless the live skeleton has that file's slot count and its non-Animation bytes where the file has
-- them (Skeleton at 193-200, AnimationRelative at 312, 0-based), with every slot to set at Animation. Every old byte is
-- kept; restore writes them back.
local U=require('core.unreal')
local valid,text=U.valid,U.text
local Size={}
Size.SKELETON='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton'
Size.ANIMATION,Size.SKELETAL,Size.SCALED,Size.RELATIVE=0,1,2,3
Size.BONES=require('characters.eve_bones')
local function path_of(o) return text(o:GetFullName()):match('^%S+ (.+)$') end
local function tree_of(skeleton)
    local tree=U.value_of(skeleton.BoneTree)
    return tree,tree:GetArrayNum()
end
-- On UE4SS 3.0.1 a read past the end grows the array: only 1..n is read.
local function mode(tree,i) return U.value_of(tree[i].TranslationRetargetingMode) end
-- The BoneTree slots (1-based) to set, or nil, why.
local function pick(tree,n)
    local b=Size.BONES
    if n~=b.count then return nil,"EVE's skeleton has "..n..' bones, '..b.count..' expected' end
    local function at(i,want)
        local m=mode(tree,i)
        if m~=want and not (want==Size.ANIMATION and m==Size.SCALED) then
            return 'bone '..(i-1)..' has byte '..tostring(m)..', '..want..' expected'
        end
    end
    for want,slots in pairs(b.modes) do
        for _,i in ipairs(slots) do local why=at(i,want) if why then return nil,why end end
    end
    local picked={}
    for _,run in ipairs(b.scaled) do
        for i=run[1],run[2] do
            local why=at(i,Size.ANIMATION)
            if why then return nil,why end
            picked[#picked+1]=i
        end
    end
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
    -- Sets AnimationScaled on the body bones of sk. Returns ok, line.
    function self.apply(sk)
        sk=valid(sk)
        if not sk then return false,'the body has no skeleton' end
        local path=path_of(sk)
        if path~=Size.SKELETON then return false,'the body is not on EVE\'s skeleton ('..tostring(path)..')' end
        if skeleton and valid(skeleton)==sk then return true,'real size already on' end
        if skeleton then self.restore() end
        local ok,picked,why=pcall(function() local tree,n=tree_of(sk); return pick(tree,n) end)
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
