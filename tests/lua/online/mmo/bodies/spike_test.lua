-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/bodies/spike.lua on a fake UE: no AnimBP class gives the refusal and spawns nothing; a loaded one spawns
-- one actor 3 m to her right with collision off, her body mesh, SetAnimClass once and Speed set; a second spike
-- frees the first body; off frees it alone; a bad speed is refused before anything changes; a body that fails to
-- build is destroyed.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Spike=require('online.mmo.bodies.spike')

local spawned,cls,eve={},nil,nil
local function actor_at(spot,turn)
    local a={spot=spot,turn=turn,collision=true,destroyed=false,anim_classes={},comps={}}
    a.name='Actor /Game/Map.Map:PersistentLevel.Actor_'..(#spawned+1)
    function a:GetFullName() return self.name end
    function a:SetActorEnableCollision(on) self.collision=on end
    function a:K2_DestroyActor() self.destroyed=true end
    function a:AddComponentByClass(class,manual,transform,deferred)
        assert(class=='/Script/Engine.SkeletalMeshComponent' and manual==false and transform=='identity' and
            deferred==false)
        local c={owner=self,collision=1,anim={}}
        function c:SetCollisionEnabled(n) self.collision=n end
        function c:SetSkeletalMesh(m,reset) assert(reset==true) self.mesh=m end
        function c:K2_SetWorldLocationAndRotation(at,rot) self.at,self.rot=at,rot end
        function c:SetAnimClass(k) table.insert(self.owner.anim_classes,k) end
        function c:GetAnimInstance() return self.owner.no_anim==nil and self.anim or nil end
        self.comps[#self.comps+1]=c
        return c
    end
    return a
end
local world={SpawnActor=function(_,class,spot,turn)
    assert(class=='/Script/Engine.Actor')
    local a=actor_at(spot,turn)
    spawned[#spawned+1]=a
    return a
end}
local body_mesh={}
local function make_eve()
    return {Mesh={SkeletalMesh=body_mesh,
            K2_GetComponentLocation=function() return {X=100,Y=200,Z=-95} end,
            K2_GetComponentRotation=function() return {Pitch=0,Yaw=-90,Roll=0} end},
        GetActorRightVector=function() return {X=0,Y=1,Z=0} end,
        GetWorld=function() return world end}
end
local s=Spike.new({class=function() return cls end,her=function() return eve end,find=function(p) return p end,
    valid=function(x) return x end,value=function(v) return v end,identity=function() return 'identity' end})

-- No class: the plan's refusal, nothing spawned.
eve=make_eve()
assert(select(2,s.run())==Spike.MISSING and #spawned==0)
assert(select(1,s.run())==false and #spawned==0)
-- A class: one actor, collision off, her body mesh 3 m to her right at her feet, the class set once, Speed set.
cls={}
local ok,text=s.run()
assert(ok and text=='realm spike: body at 100 500 -95, Speed 0',text)
local a=spawned[1]
assert(#spawned==1 and a.collision==false and #a.comps==1 and a.comps[1].collision==0)
assert(a.comps[1].mesh==body_mesh and a.comps[1].at.Y==500 and a.comps[1].rot.Yaw==-90)
assert(#a.anim_classes==1 and a.anim_classes[1]==cls and a.comps[1].anim.Speed==0)
-- A second spike frees the first body, then spawns its own with the given speed.
ok,text=s.run('300')
assert(ok and a.destroyed and #spawned==2 and not spawned[2].destroyed and spawned[2].comps[1].anim.Speed==300)
-- A bad speed is refused and the body stays.
for _,bad in ipairs({'-1','801','fast'}) do
    local refused,why=s.run(bad)
    assert(not refused and why==Spike.USE and not spawned[2].destroyed and #spawned==2)
end
-- off frees the body alone; a second off has nothing to free.
assert(s.run('off') and spawned[2].destroyed and #spawned==2)
assert(s.run('off') and #spawned==2)
-- Another object now at the freed body's address (another name): never destroyed.
assert(s.run())
spawned[3].name='Actor /Game/Map.Map:PersistentLevel.Other'
local other=spawned[3]
assert(s.run('off') and not other.destroyed)
-- No EVE, no body mesh: refused, nothing spawned.
eve=nil
assert(select(2,s.run())=='realm spike: no EVE in the world' and #spawned==3)
eve=make_eve()
eve.Mesh.SkeletalMesh=nil
assert(select(2,s.run())=='realm spike: EVE has no body mesh' and #spawned==3)
-- A body whose AnimBP gives no instance is destroyed with the reason.
eve=make_eve()
world.SpawnActor=function(_,_,spot,turn)
    local b=actor_at(spot,turn)
    b.no_anim=true
    spawned[#spawned+1]=b
    return b
end
ok,text=s.run()
assert(not ok and text:find('no anim instance',1,true) and spawned[4].destroyed)
print('online.mmo spike_test ok')
