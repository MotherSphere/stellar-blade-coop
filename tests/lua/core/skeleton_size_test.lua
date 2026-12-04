-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- core/skeleton_size.lua over a fake BoneTree: claims by module name. The first claim writes AnimationScaled (2) on the
-- table's slots, a later claim writes nothing, a release keeps the bytes while another claim is held and the last
-- release puts the old bytes back. A refused claim holds nothing. A release with no claim writes nothing while every
-- byte is back. With nothing held, a release puts back a 2 left by an earlier Lua load. Every require shares the state.
-- The refusal lines and the kept bytes are tested through characters/size.lua in tests/lua/characters/size_test.lua.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local fake=dofile('tests/lua/core/skeleton_fake.lua')
StaticFindObject=function() return nil end
local Skel=require('core.skeleton_size')
local TABLE=fake().table
Skel.BONES=TABLE
assert(require('core.skeleton_size')==Skel,'one module table')
local BIP=2 -- Bip001's slot (1-based)
local function mode(tree,i) return tree[i].TranslationRetargetingMode end
local function same(a,b) for i=1,math.max(#a,#b) do if a[i]~=b[i] then return false end end return true end

-- Two claims over one skeleton: the bytes stay until the last release.
local f=fake()
local tree,body,before=f.skeleton.BoneTree,f.body,f.modes()
assert(Skel.claim('characters',body))            -- writes 2 on the scaled slots
assert(mode(tree,BIP)==2)
assert(Skel.on()==f.skeleton)
local writes=f.writes
assert(Skel.claim('online.mmo',body))            -- second claim: no write, still 2
assert(mode(tree,BIP)==2 and f.writes==writes)
assert(same(Skel.claims(),{'characters','online.mmo'}))
local ok,line=Skel.release('characters')
assert(ok and line=='real size kept on for online.mmo',line)
assert(mode(tree,BIP)==2 and f.writes==writes)  -- a claim is held
assert(same(Skel.claims(),{'online.mmo'}))
ok,line=Skel.release('online.mmo')
assert(ok and line=='real size off',line)
assert(mode(tree,BIP)==0 and same(f.modes(),before))  -- last claim gone: old bytes back
assert(Skel.on()==nil and #Skel.claims()==0)
StaticFindObject=function(path) return path==Skel.SKELETON and f.skeleton or nil end
writes=f.writes
ok,line=Skel.release('online.mmo')               -- release with no claim: true, no write
assert(ok and line=='real size was not on' and f.writes==writes,line)

-- A refused claim (wrong slot count) holds nothing, writes nothing.
Skel.BONES={count=14,modes=TABLE.modes,scaled=TABLE.scaled}
writes=f.writes
ok,line=Skel.claim('online.mmo',body)
assert(not ok and line=="EVE's skeleton has 13 bones, 14 expected",line)
assert(#Skel.claims()==0 and Skel.on()==nil and f.writes==writes)
Skel.BONES=TABLE
-- A body with no skeleton: refused.
ok,line=Skel.claim('online.mmo',{})
assert(not ok and line=='the body has no skeleton' and #Skel.claims()==0,line)

-- A release by a module without a claim while another holds one: no write, the bytes stay.
assert(Skel.claim('characters',body))
writes=f.writes
ok,line=Skel.release('online.mmo')
assert(ok and line=='real size was not on' and f.writes==writes and mode(tree,BIP)==2,line)
assert(Skel.release('characters') and same(f.modes(),before))

-- A claim after an earlier Lua load left the bytes on: kept as Animation, restored to it.
f.bones[BIP].mode=2
assert(Skel.claim('online.mmo',body))
assert(mode(tree,BIP)==2)
assert(Skel.release('online.mmo'))
assert(same(f.modes(),before),'the 2 back to Animation')
-- Nothing held: a release puts back a 2 left by an earlier Lua load.
f.bones[BIP].mode,f.bones[11].mode=2,2
ok,line=Skel.release('characters')
assert(ok and line=='real size off (left on by an earlier Lua load)',line)
assert(same(f.modes(),before))

-- EVE's skeleton loaded again (a new object): the claims move to it, the old one gets its bytes back.
local f2=fake()
assert(Skel.claim('characters',body) and Skel.claim('online.mmo',body))
ok,line=Skel.claim('online.mmo',f2.body)
assert(ok and line=='real size on 4 bones',line)
assert(same(f.modes(),before) and Skel.on()==f2.skeleton)
assert(same(Skel.claims(),{'characters','online.mmo'}))
assert(Skel.release('characters') and Skel.release('online.mmo') and same(f2.modes(),before))
-- The new object refused: nothing on, no claim held.
f2.bones[5].mode=0
assert(Skel.claim('characters',body) and Skel.claim('online.mmo',body))
ok,line=Skel.claim('online.mmo',f2.body)
assert(not ok and line=='bone 4 has byte 0, 1 expected',line)
assert(same(f.modes(),before) and Skel.on()==nil and #Skel.claims()==0)

-- The skeleton unloaded before the last release: nothing to write.
assert(Skel.claim('characters',body))
f.skeleton.alive=false
ok,line=Skel.release('characters')
assert(ok and line=='real size off with its skeleton unloaded',line)
assert(Skel.on()==nil and #Skel.claims()==0)
print('core_skeleton_size_test ok')
