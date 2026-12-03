-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's real size (characters/size.lua) over a fake BoneTree: apply sets AnimationScaled (2) on Bip001 and
-- the bones under it whose byte is Animation, minus Hair, Skirt, Cape and Tail names. The rest keep their byte. restore
-- puts every byte back. A skeleton other than EVE's is refused, a body whose bone order is not the skeleton's too
-- (a Skeleton byte off a Breast name, an AnimationRelative byte off Bip001-Prop1), both with no byte changed. A 2 left
-- by an earlier Lua load is kept as Animation; the first restore of a Lua load with nothing kept takes such bytes off.
-- A failed write puts back what was written. A new skeleton object gets the size after the old one has its bytes back.
-- Wear's use is in wear_test.lua.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local fake=dofile('tests/lua/characters/skeleton_fake.lua')
StaticFindObject=function() return nil end
local Size=require('characters.size')
assert(Size.SKELETON=='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton')

local function same(a,b) for i=1,math.max(#a,#b) do if a[i]~=b[i] then return false end end return true end
-- apply: 2 on the picked bones, every other byte as it was.
local f=fake()
local before=f.modes()
local s=Size.new()
local ok,line=s.apply(f.skeleton,f.body)
assert(ok and line=='real size on 4 bones',line)
for i,b in ipairs(f.bones) do
    if f.picked[i-1] then assert(b.mode==2,b.name..' scaled')
    else assert(b.mode==before[i],b.name..' as it was') end
end
-- Again on the same skeleton: nothing more to do.
ok,line=s.apply(f.skeleton,f.body)
assert(ok and line=='real size already on',line)
-- restore: every byte back.
ok,line=s.restore()
assert(ok and line=='real size off',line)
assert(same(f.modes(),before),'Every byte back')
ok,line=s.restore()
assert(ok and line=='real size was not on',line)

-- A skeleton other than EVE's: refused, nothing written.
f=fake('/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton')
before=f.modes()
ok,line=Size.new().apply(f.skeleton,f.body)
assert(not ok and line=="the body is not on EVE's skeleton "
    ..'(/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton)',line)
assert(same(f.modes(),before))
ok,line=Size.new().apply(nil,f.body)
assert(not ok and line=='the body has no skeleton',line)

-- A body whose bone order is not the skeleton's: refused, nothing written.
f=fake()
before=f.modes()
f.order={}
for i,b in ipairs(f.bones) do f.order[i]=b.name end
f.order[5],f.order[7]=f.order[7],f.order[5]
ok,line=Size.new().apply(f.skeleton,f.body)
assert(not ok and line=="the body's bone order is not the skeleton's (HBN_Hair01 at 4)",line)
assert(same(f.modes(),before))
-- AnimationRelative on a bone other than Bip001-Prop1: refused.
for i,b in ipairs(f.bones) do f.order[i]=b.name end
f.order[9],f.order[10]=f.order[10],f.order[9]
ok,line=Size.new().apply(f.skeleton,f.body)
assert(not ok and line=="the body's bone order is not the skeleton's (Link_Camera at 8)",line)
assert(same(f.modes(),before))
f.order=nil
-- A body too short to name a check bone: refused.
f.count=6
ok,line=Size.new().apply(f.skeleton,f.body)
assert(not ok and line=='bone 8 has no name on the body',line)
assert(same(f.modes(),before))

-- A 2 left on by an earlier Lua load: picked again, kept as Animation, restored to it.
f=fake()
before=f.modes()
f.bones[3].mode=2
s=Size.new()
ok,line=s.apply(f.skeleton,f.body)
assert(ok and line=='real size on 4 bones',line)
s.restore()
assert(same(f.modes(),before),'The 2 back to Animation')
-- The first restore of a Lua load with nothing kept: every 2 on EVE's skeleton back to Animation, once.
f.bones[3].mode,f.bones[11].mode=2,2
StaticFindObject=function(path) return path==Size.SKELETON and f.skeleton or nil end
s=Size.new()
ok,line=s.restore()
assert(ok and line=='real size off (left on by an earlier Lua load)',line)
assert(same(f.modes(),before))
f.bones[3].mode=2
ok,line=s.restore()
assert(ok and line=='real size was not on',line)
f.bones[3].mode=0
StaticFindObject=function() return nil end

-- A write that fails: what was written goes back, refused.
f=fake()
before=f.modes()
f.fail_at=11
ok,line=Size.new().apply(f.skeleton,f.body)
assert(not ok and line=='AnimationScaled not written: write failed',line)
f.fail_at=nil
assert(same(f.modes(),before),'Nothing left at 2')

-- A new skeleton object of the same path (EVE's skeleton loaded again): the old one gets its bytes back first.
local f1,f2=fake(),fake()
local before1=f1.modes()
s=Size.new()
assert(s.apply(f1.skeleton,f1.body) and s.on()==f1.skeleton)
ok,line=s.apply(f2.skeleton,f2.body)
assert(ok and line=='real size on 4 bones',line)
assert(same(f1.modes(),before1),'The first skeleton back')
assert(s.on()==f2.skeleton)
s.restore()
assert(s.on()==nil)
-- The skeleton gone before restore: nothing to write.
f=fake()
s=Size.new()
s.apply(f.skeleton,f.body)
f.skeleton.alive=false
ok,line=s.restore()
assert(ok and line=='real size off with its skeleton unloaded',line)
print('characters_size_test ok')
