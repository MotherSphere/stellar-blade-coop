-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop realm spike [speed|off]: the first check of the realm AnimBP (tools/realm/). One plain actor 3 m to EVE's right,
-- collision off, wears her body mesh and runs SBO_Realm_AnimBP from SBO's pak zSBO_Realm_P. Its graph plays SB's
-- IdleRun_BS_Peaceful2D with the AnimBP's Speed variable (cm/s; that blend space's Speed axis runs from 0 to 800) into
-- the DefaultSlot montage slot. speed: 0 when not given. A second spike frees the first body; off frees it alone.
-- Realm bodies replace this file. o: class() -> the AnimBP class or nil; her() -> EVE or nil; find(path) -> a class
-- in memory; valid(object) -> it or nil; value(v) -> v unwrapped; identity() -> an identity transform.
local Spike={}
Spike.CLASS='/Game/Mods/SBORealm/SBO_Realm_AnimBP.SBO_Realm_AnimBP_C'
Spike.MISSING='SBO_Realm_AnimBP not loaded'
Spike.USE='Use: coop realm spike [0 to 800|off]'
Spike.AWAY=300 -- cm to her right.
Spike.MAX=800 -- The top of IdleRun_BS_Peaceful2D's Speed axis (its pak data, build 26123051).
function Spike.new(o)
    local self={}
    local body -- {actor=, name=}: the body spawned last.
    local function free()
        local a=body and o.valid(body.actor)
        if a and a:GetFullName()==body.name then a:K2_DestroyActor() end -- Never another object at a freed address.
        body=nil
    end
    function self.run(arg)
        local speed=0
        if arg~=nil and arg~='off' then
            speed=tonumber(arg)
            if not speed or speed<0 or speed>Spike.MAX then return false,Spike.USE end
        end
        free()
        if arg=='off' then return true,'realm spike: no body' end
        local cls=o.class()
        if not cls then return false,Spike.MISSING end
        local eve=o.her()
        if not eve then return false,'realm spike: no EVE in the world' end
        local skin=o.valid(eve.Mesh)
        local mesh=skin and o.valid(skin.SkeletalMesh)
        if not mesh then return false,'realm spike: EVE has no body mesh' end
        -- Her body component's place and turn: her feet with the mesh's own yaw.
        local at,turn,right=o.value(skin:K2_GetComponentLocation()),o.value(skin:K2_GetComponentRotation()),
            o.value(eve:GetActorRightVector())
        local spot={X=at.X+right.X*Spike.AWAY,Y=at.Y+right.Y*Spike.AWAY,Z=at.Z}
        turn={Pitch=turn.Pitch,Yaw=turn.Yaw,Roll=turn.Roll}
        local actor=o.valid(eve:GetWorld():SpawnActor(o.find('/Script/Engine.Actor'),spot,turn))
        if not actor then return false,'realm spike: the body could not be spawned' end
        local ok,why=pcall(function()
            actor:SetActorEnableCollision(false)
            local c=assert(o.valid(actor:AddComponentByClass(o.find('/Script/Engine.SkeletalMeshComponent'),false,
                o.identity(),false)),'no mesh component')
            c:SetCollisionEnabled(0)
            c:SetSkeletalMesh(mesh,true)
            c:K2_SetWorldLocationAndRotation(spot,turn,false,{},true) -- The root was added at the origin.
            c:SetAnimClass(cls)
            assert(o.valid(c:GetAnimInstance()),'no anim instance').Speed=speed
        end)
        if not ok then
            actor:K2_DestroyActor()
            return false,'realm spike: '..tostring(why)
        end
        body={actor=actor,name=actor:GetFullName()}
        return true,string.format('realm spike: body at %.0f %.0f %.0f, Speed %g',spot.X,spot.Y,spot.Z,speed)
    end
    return self
end
return Spike
