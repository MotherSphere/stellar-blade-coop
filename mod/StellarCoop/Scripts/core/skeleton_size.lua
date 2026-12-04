-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The one owner of EVE's skeleton retargeting bytes. Modules claim the real size by name (characters for a worn roster
-- row with resize=true, online.mmo for a drawn body with it). While any claim is held the body bones of EVE's skeleton
-- have TranslationRetargetingMode AnimationScaled (2), so her clips scale each bone's move to the worn mesh's bone
-- lengths. The first claim writes the bytes, the last release writes the old ones back. Every require shares the state.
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
-- core/eve_bones.lua, written by tools/characters/bonetree.py from the skeleton of build 26123051.
-- A claim is refused unless the live skeleton has that file's slot count and its non-Animation bytes where the file
-- has them (Skeleton at 193-200, AnimationRelative at 312, 0-based), with every slot to set at Animation. Every old
-- byte is kept; the last release writes them back.
local U=require('core.unreal')
local valid,text=U.valid,U.text
local Skel={}
Skel.SKELETON='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton'
Skel.ANIMATION,Skel.SKELETAL,Skel.SCALED,Skel.RELATIVE=0,1,2,3
Skel.BONES=require('core.eve_bones')
-- While on: the skeleton, {[i]=byte} of every byte written and the claims {[who]=true}.
local skeleton,old,held=nil,nil,{}
local function path_of(o) return text(o:GetFullName()):match('^%S+ (.+)$') end
local function tree_of(sk)
    local tree=U.value_of(sk.BoneTree)
    return tree,tree:GetArrayNum()
end
-- On UE4SS 3.0.1 a read past the end grows the array: only 1..n is read.
local function mode(tree,i) return U.value_of(tree[i].TranslationRetargetingMode) end
-- The BoneTree slots (1-based) to set, or nil, why.
local function pick(tree,n)
    local b=Skel.BONES
    if n~=b.count then return nil,"EVE's skeleton has "..n..' bones, '..b.count..' expected' end
    local function at(i,want)
        local m=mode(tree,i)
        if m~=want and not (want==Skel.ANIMATION and m==Skel.SCALED) then
            return 'bone '..(i-1)..' has byte '..tostring(m)..', '..want..' expected'
        end
    end
    for want,slots in pairs(b.modes) do
        for _,i in ipairs(slots) do local why=at(i,want) if why then return nil,why end end
    end
    local picked={}
    for _,run in ipairs(b.scaled) do
        for i=run[1],run[2] do
            local why=at(i,Skel.ANIMATION)
            if why then return nil,why end
            picked[#picked+1]=i
        end
    end
    return picked
end
-- Writes bytes {[i]=byte} into sk's BoneTree; every write is tried. Returns ok, the first error.
local function write(sk,bytes)
    local tree,first=U.value_of(sk.BoneTree),nil
    for i,b in pairs(bytes) do
        local ok,e=pcall(function() tree[i].TranslationRetargetingMode=b end)
        if not ok and not first then first=e end
    end
    return first==nil,first
end
-- Puts the kept bytes back; the claims stay as they are. Returns ok, line.
local function off()
    local sk,bytes=valid(skeleton),old
    skeleton,old=nil,nil
    if not sk then return true,'real size off with its skeleton unloaded' end
    local done,e=write(sk,bytes)
    return done,done and 'real size off' or 'real size not taken off: '..tostring(e)
end
-- With nothing held: every 2 on EVE's skeleton back to Animation (left by an earlier Lua load). Reads every slot.
local function sweep()
    local sk=valid(StaticFindObject(Skel.SKELETON))
    if not sk then return true,'real size was not on' end
    local ok,left=pcall(function()
        local tree,n=tree_of(sk)
        local t={}
        for i=1,n do if mode(tree,i)==Skel.SCALED then t[i]=Skel.ANIMATION end end
        return t
    end)
    if not ok then return false,'bones not read: '..tostring(left) end
    if next(left)==nil then return true,'real size was not on' end
    local done,e=write(sk,left)
    return done,done and 'real size off (left on by an earlier Lua load)' or 'real size not taken off: '..tostring(e)
end

-- The claims held, sorted.
function Skel.claims()
    local t={}
    for who in pairs(held) do t[#t+1]=who end
    table.sort(t)
    return t
end
-- The skeleton the size is on, or nil.
function Skel.on() return skeleton end
-- who claims the real size; body is a mesh on EVE's skeleton (its Skeleton is read). A refused claim holds nothing.
-- Returns ok, line.
function Skel.claim(who,body)
    local sk=body and valid(body.Skeleton)
    if not sk then return false,'the body has no skeleton' end
    local path=path_of(sk)
    if path~=Skel.SKELETON then return false,'the body is not on EVE\'s skeleton ('..tostring(path)..')' end
    if skeleton and valid(skeleton)==sk then held[who]=true; return true,'real size already on' end
    if skeleton then off() end -- EVE's skeleton loaded again: the old object gets its bytes back, the claims move.
    local ok,picked,why=pcall(function() local tree,n=tree_of(sk); return pick(tree,n) end)
    if not ok then held={}; return false,'bones not read: '..tostring(picked) end
    if not picked then held={}; return false,why end
    local keep,set={},{}
    for _,i in ipairs(picked) do keep[i]=Skel.ANIMATION; set[i]=Skel.SCALED end -- Scaled is never shipped: see top.
    local done,e=write(sk,set)
    if not done then
        write(sk,keep)
        held={}
        return false,'AnimationScaled not written: '..tostring(e)
    end
    skeleton,old=sk,keep
    held[who]=true
    return true,'real size on '..#picked..' bones'
end
-- who drops its claim. The last claim puts the old bytes back. With no claim held by anyone, a 2 left by an earlier Lua
-- load is put back (every slot is read: callers do it once per load). Returns ok, line.
function Skel.release(who)
    if not held[who] then
        if skeleton then return true,'real size was not on' end
        return sweep()
    end
    held[who]=nil
    if next(held) then return true,'real size kept on for '..table.concat(Skel.claims(),', ') end
    return off()
end
return Skel
