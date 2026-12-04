-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A realm body in the world (DESIGN 10.2): a plain /Script/Engine.Actor at her place, tagged SBORealmBody, collision
-- off, its root a SceneComponent the native part places (the capsule centre the wire carries). Under it the body mesh
-- with her own Mesh's relative place (the offset from her capsule centre to her feet), collision profile NoCollision,
-- shadows and URO (bEnableUpdateRateOptimizations, the engine's thresholds) on, the realm AnimBP (DESIGN 10.3: its
-- class set on the AnimBlueprint mode, EvePonytail on for an EVE body) or, without it, the single-node mode with the
-- locomotion blend space, VisibilityBasedAnimTickOption OnlyTickPoseWhenRendered (3:
-- EVisibilityBasedAnimTickOption's enumerator table 0x14665ff00, Ghidra, build 26123051), its physics asset and
-- materials. The face on the body with SetMasterPoseComponent(body); each piece (hair, ponytail, accessories) at its
-- socket with its relative place and its AnimBP, or with the body's pose when it has no socket; a ponytail's cloth
-- collision set before its mesh. Everything hidden in game until the native part's first placement shows it. The clip
-- keeper: one hidden, never ticking actor whose keeper components each hold a clip through SetAnimation (the Doro way,
-- core/actors.lua), so the engine never unloads a clip a body may play. o: find(path) -> a class; identity() -> an
-- identity transform; valid(object) -> it or nil; value(v) -> v unwrapped.
local Build={}
Build.TAG='SBORealmBody'
Build.ANIM_BLUEPRINT,Build.SINGLE_NODE,Build.ONLY_WHEN_RENDERED,Build.KEEP_RELATIVE=0,1,3,0
-- The realm AnimBP's variables the native part writes: number ones, then bools (offset and byte mask).
Build.NUMBERS={speed='Speed',direction='Direction',mode='Mode',jump_kind='JumpKind'}
Build.BOOLS={sprint='Sprint',battle='Battle',lock_on='LockOn',rifle='Rifle'}
local ACTOR,SCENE,SKINNED='/Script/Engine.Actor','/Script/Engine.SceneComponent','/Script/Engine.SkeletalMeshComponent'
function Build.new(o)
    local self={}
    local keeper -- {actor=, name=}
    local function path_of(a) return a:GetFullName():match('^%S+ (.+)$') end
    local function add(actor,class) return assert(o.valid(actor:AddComponentByClass(o.find(class),false,o.identity(),
        false)),'a component could not be added') end
    local function spawn_at(eve)
        local at=o.value(eve:K2_GetActorLocation())
        local actor=o.valid(eve:GetWorld():SpawnActor(o.find(ACTOR),{X=at.X,Y=at.Y,Z=at.Z},{Pitch=0,Yaw=0,Roll=0}))
        assert(actor,'the body actor could not be spawned')
        actor:SetActorEnableCollision(false)
        actor.Tags={FName(Build.TAG)}
        return actor
    end
    local function on(parent,c,socket)
        c:K2_AttachToComponent(parent,FName(socket or 'None'),Build.KEEP_RELATIVE,Build.KEEP_RELATIVE,
            Build.KEEP_RELATIVE,false)
    end
    -- spec: {body=, physics=, materials={{slot=, object=}}, face=, pieces={{mesh=, anim=, socket=, loc=, rot=,
    -- materials={{index=, object=}}, cloth=}}, loco=, anim_class= (the realm AnimBP's class or nil), pony=true on an EVE
    -- body}. Returns {actor=, name=, path=, root=, body=, anim=, abp=} (abp: it runs anim_class; false with why= when
    -- the class gave no anim instance and the body went single-node); raises with nothing left behind.
    function self.spawn(spec,eve)
        local actor=spawn_at(eve)
        local ok,got=pcall(function()
            local root=add(actor,SCENE)
            local body=add(actor,SKINNED)
            body:SetCollisionProfileName(FName('NoCollision'))
            body:SetCollisionEnabled(0)
            local her=o.valid(eve.Mesh)
            if her then -- Her capsule centre to her mesh, as the wire's place is her capsule centre.
                local l,r=o.value(her.RelativeLocation),o.value(her.RelativeRotation)
                body:K2_SetRelativeLocation({X=l.X,Y=l.Y,Z=l.Z},false,{},false)
                body:K2_SetRelativeRotation({Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},false,{},false)
            end
            body.VisibilityBasedAnimTickOption=Build.ONLY_WHEN_RENDERED
            body:SetSkeletalMesh(spec.body,true)
            if spec.physics then body:SetPhysicsAsset(spec.physics,false) end
            for _,m in ipairs(spec.materials or {}) do body:SetMaterial(m.slot,m.object) end
            body:SetCastShadow(true)
            body.bEnableUpdateRateOptimizations=true
            local anim,abp,why
            if spec.anim_class then
                body:SetAnimationMode(Build.ANIM_BLUEPRINT)
                body:SetAnimClass(spec.anim_class)
                anim=o.valid(body:GetAnimInstance())
                local ok,is=pcall(function() return anim and anim:IsA(spec.anim_class) end)
                if not (ok and is) then anim=nil end -- The native part writes the class's offsets: only its instance.
                if anim then
                    abp=true
                    if spec.pony then anim.EvePonytail=true end
                else
                    why='the realm AnimBP gave no anim instance'
                end
            end
            if not anim then
                body:SetAnimationMode(Build.SINGLE_NODE)
                if spec.loco then body:PlayAnimation(spec.loco,true) end
                anim=assert(o.valid(body:GetAnimInstance()),'the body has no anim instance')
            end
            if spec.face then
                local face=add(actor,SKINNED)
                on(body,face)
                face:SetCollisionEnabled(0)
                face:SetSkeletalMesh(spec.face,true)
                face:SetMasterPoseComponent(body,false)
            end
            for _,p in ipairs(spec.pieces or {}) do
                local c=add(actor,SKINNED)
                on(body,c,p.socket)
                c:SetCollisionEnabled(0)
                if p.cloth then c.OverrideClothPhysicsAsset=p.cloth end
                c:SetSkeletalMesh(p.mesh,true)
                if p.socket then
                    if p.rot then c:K2_SetRelativeRotation(p.rot,false,{},false) end
                    if p.loc then c:K2_SetRelativeLocation(p.loc,false,{},false) end
                    if p.anim then c:SetAnimClass(p.anim) end
                else
                    c:SetMasterPoseComponent(body,false)
                end
                for _,m in ipairs(p.materials or {}) do c:SetMaterial(m.index,m.object) end
            end
            root:SetHiddenInGame(true,true) -- Until the native part's first placement.
            return {actor=actor,name=actor:GetFullName(),path=path_of(actor),root=root,body=body,anim=anim,
                abp=abp==true,why=why}
        end)
        if not ok then
            pcall(function() actor:K2_DestroyActor() end)
            error(got,0)
        end
        return got
    end
    -- The realm AnimBP class's layout for the display file's vars line (Display.text's realm.vars), read through UE4SS
    -- reflection up the class's supers; nil and why when a variable is missing. A bool's mask is its byte mask
    -- (GetByteMask); a Blueprint bool is a whole byte, mask 1, when this UE4SS has no GetByteMask.
    function self.layout(class)
        local found={}
        local c=o.valid(class)
        while c do
            c:ForEachProperty(function(p)
                local name=p:GetFName():ToString()
                if not found[name] then
                    local mask=1
                    pcall(function() mask=tonumber(o.value(p:GetByteMask())) or 1 end)
                    found[name]={tonumber(o.value(p:GetOffset_Internal())),mask}
                end
            end)
            c=o.valid(c:GetSuperStruct())
        end
        local vars={}
        for key,name in pairs(Build.NUMBERS) do
            if not found[name] then return nil,'the realm AnimBP has no '..name end
            vars[key]=found[name][1]
        end
        for key,name in pairs(Build.BOOLS) do
            if not found[name] then return nil,'the realm AnimBP has no '..name end
            vars[key]=found[name]
        end
        return vars
    end
    -- A body of spawn()'s gone, only while its actor is still the one spawned: never a call on another object.
    function self.free(h)
        local a=h and o.valid(h.actor)
        if a and a:GetFullName()==h.name then a:K2_DestroyActor() end
    end
    -- An actor an earlier Lua load spawned (its path in coop-realm-actors.txt) is destroyed only while it carries the
    -- tag: then true.
    function self.sweep(path)
        local a=path and o.valid(StaticFindObject(path))
        if a and a:ActorHasTag(FName(Build.TAG)) then
            a:K2_DestroyActor()
            return true
        end
    end
    -- A clip held for the session: a keeper component of mesh on the keeper actor. Returns the keeper's path when
    -- the keeper actor was made now.
    function self.keep(clip,mesh,eve)
        local made
        if not (keeper and o.valid(keeper.actor) and keeper.actor:GetFullName()==keeper.name) then
            local actor=spawn_at(eve)
            actor:SetActorHiddenInGame(true)
            keeper={actor=actor,name=actor:GetFullName()}
            made=path_of(actor)
        end
        local k=add(keeper.actor,SKINNED)
        k:SetVisibility(false,false)
        k:SetComponentTickEnabled(false)
        k.VisibilityBasedAnimTickOption=Build.ONLY_WHEN_RENDERED
        k:SetCollisionEnabled(0)
        k:SetSkeletalMesh(mesh,true)
        k:SetAnimationMode(Build.SINGLE_NODE)
        k:SetAnimation(clip)
        return made
    end
    function self.keeper_path() return keeper and o.valid(keeper.actor) and path_of(keeper.actor) or nil end
    function self.drop_keeper()
        self.free(keeper)
        keeper=nil
    end
    return self
end
return Build
