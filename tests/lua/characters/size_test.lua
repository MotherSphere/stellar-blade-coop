-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's real size (characters/size.lua) over a fake BoneTree: apply sets AnimationScaled (2) on Bip001 and
-- the bones under it whose byte is Animation, minus Hair, Skirt, Cape and Tail names (the slots of Size.BONES). The rest
-- keep their byte. restore puts every byte back. The worn body's bone order plays no part. A skeleton other than EVE's
-- is refused. So is one whose slot count or non-Animation bytes differ from the table, with no byte changed. A 2 left
-- by an earlier Lua load is kept as Animation; the first restore of a Lua load with nothing kept takes such bytes off.
-- A failed write puts back what was written. A new skeleton object gets the size after the old one has its bytes back.
-- Wear's use is in wear_test.lua.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local fake=dofile('tests/lua/characters/skeleton_fake.lua')
StaticFindObject=function() return nil end
local Size=require('characters.size')
local TABLE=fake().table
Size.BONES=TABLE
assert(Size.SKELETON=='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.CH_P_EVE_01_Skeleton')

local function same(a,b) for i=1,math.max(#a,#b) do if a[i]~=b[i] then return false end end return true end
-- apply: 2 on the picked bones, every other byte as it was.
local f=fake()
local before=f.modes()
local s=Size.new()
local ok,line=s.apply(f.skeleton)
assert(ok and line=='real size on 4 bones',line)
for i,b in ipairs(f.bones) do
    if f.picked[i-1] then assert(b.mode==2,b.name..' scaled')
    else assert(b.mode==before[i],b.name..' as it was') end
end
-- Again on the same skeleton: nothing more to do.
ok,line=s.apply(f.skeleton)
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
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=="the body is not on EVE's skeleton "
    ..'(/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton)',line)
assert(same(f.modes(),before))
ok,line=Size.new().apply(nil)
assert(not ok and line=='the body has no skeleton',line)

-- The worn body's bone order does not matter: EVE's body has fewer bones than the skeleton, in another order.
f=fake()
before=f.modes()
f.order={'Root','Bip001','Link_Camera','Bip001-Pelvis'}
s=Size.new()
ok,line=s.apply(f.skeleton)
assert(ok and line=='real size on 4 bones',line)
s.restore()
assert(same(f.modes(),before))
-- A skeleton with another slot count: refused, nothing written.
Size.BONES={count=14,modes=TABLE.modes,scaled=TABLE.scaled}
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=="EVE's skeleton has 13 bones, 14 expected",line)
assert(same(f.modes(),before))
Size.BONES=TABLE
-- A Skeleton or AnimationRelative byte not where the table has it: refused, nothing written.
f.bones[5].mode=0
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=='bone 4 has byte 0, 1 expected',line)
f.bones[5].mode=1
f.bones[9].mode=0
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=='bone 8 has byte 0, 3 expected',line)
f.bones[9].mode=3
-- A slot to set that is not Animation: refused, nothing written.
f.bones[3].mode=1
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=='bone 2 has byte 1, 0 expected',line)
f.bones[3].mode=0
assert(same(f.modes(),before))

-- The shipped table (tools/characters/bonetree.py on CH_P_EVE_01_Skeleton of build 26123051): 3765 slots, the 8 breast
-- bytes at 194-201 and Bip001-Prop1 at 313 (1-based), sorted runs that leave out Root and those 9 slots.
local EVE=dofile('mod/StellarCoop/Scripts/characters/eve_bones.lua')
assert(EVE.count==3765)
assert(same(EVE.modes[1],{194,195,196,197,198,199,200,201}) and same(EVE.modes[3],{313}) and EVE.modes[0]==nil)
local last,n,set=1,0,{}
for _,run in ipairs(EVE.scaled) do
    assert(run[1]>last and run[2]>=run[1] and run[2]<=EVE.count,'runs sorted, in range, after Root')
    for i=run[1],run[2] do set[i]=true; n=n+1 end
    last=run[2]
end
for _,slots in pairs(EVE.modes) do for _,i in ipairs(slots) do assert(not set[i],'slot '..i..' left as it is') end end
assert(n==2944,n)

-- A 2 left on by an earlier Lua load: picked again, kept as Animation, restored to it.
f=fake()
before=f.modes()
f.bones[3].mode=2
s=Size.new()
ok,line=s.apply(f.skeleton)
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
ok,line=Size.new().apply(f.skeleton)
assert(not ok and line=='AnimationScaled not written: write failed',line)
f.fail_at=nil
assert(same(f.modes(),before),'Nothing left at 2')

-- A new skeleton object of the same path (EVE's skeleton loaded again): the old one gets its bytes back first.
local f1,f2=fake(),fake()
local before1=f1.modes()
s=Size.new()
assert(s.apply(f1.skeleton) and s.on()==f1.skeleton)
ok,line=s.apply(f2.skeleton)
assert(ok and line=='real size on 4 bones',line)
assert(same(f1.modes(),before1),'The first skeleton back')
assert(s.on()==f2.skeleton)
s.restore()
assert(s.on()==nil)
-- The skeleton gone before restore: nothing to write.
f=fake()
s=Size.new()
s.apply(f.skeleton)
f.skeleton.alive=false
ok,line=s.restore()
assert(ok and line=='real size off with its skeleton unloaded',line)
print('characters_size_test ok')
