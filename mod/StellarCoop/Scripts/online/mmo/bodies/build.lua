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
-- core/actors.lua), so the engine never unloads a clip a body may play. The simple tier (DESIGN 10.4) on the same
-- actor: the body single-node on the locomotion blend space, every mesh without shadow at its last LOD, the hair
-- AnimBPs cleared, earrings and face accessories out of sight, the body's post-process AnimBP off
-- (USkeletalMeshComponent.SetDisablePostProcessBlueprint: native table entry 0x146659b50, exec 0x1449222b0, which
-- writes bDisablePostProcessBlueprint +0xbf2 bit 0; Ghidra, build 26123051). The name tag (DESIGN 10.7): a text line
-- on the body mesh 200 cm over her feet, as the partner's (online/partner/puppet.lua). Gear (DESIGN 10.2): by the gear
-- bits of coop-realm-bodies.txt (online/mmo/bodies/feed.h), EVE's sword or gun mode's rifle at the hand socket on the
-- full tier, the bike under her on both tiers; each made once on the body, shown and hidden after, never ticking (its
-- reference pose: no wheel motion). The body bench's switches (DESIGN 13, coop realm benchset) on the full tier: post
-- off sets the post-process AnimBP off as on the simple tier, hair off clears the hair AnimBPs, springs off sets the
-- Alpha of each SB spring bone node of the realm AnimBP (a struct property AnimGraphNode_SpringBone* of its class,
-- UE4SS reflection) to 0, springs on back to the Alpha read first. o: find(path) -> a class;
-- identity() -> an identity transform; valid(object) -> it or nil; value(v) -> v unwrapped; label(actor, size) -> a
-- text component (core/unreal.lua's U.label).
local Build={}
Build.TAG='SBORealmBody'
Build.ANIM_BLUEPRINT,Build.SINGLE_NODE,Build.ONLY_WHEN_RENDERED,Build.KEEP_RELATIVE=0,1,3,0
-- SetForcedLOD's exec 0x14492ac00 (native table entry 0x14665f160; Ghidra, build 26123051) stores 0 for 0 or less, else
-- the value capped at the mesh's LOD count, into ForcedLodModel +0x778; n draws LOD n-1, so 99 draws the last LOD.
Build.LOWEST_LOD=99
Build.TAG_SIZE,Build.TAG_HEIGHT=18,200 -- cm: the tag's letters and its height over her feet (the partner's).
-- The realm AnimBP's variables the native part writes: number ones, then bools (offset and byte mask).
Build.NUMBERS={speed='Speed',direction='Direction',mode='Mode',jump_kind='JumpKind'}
Build.BOOLS={sprint='Sprint',battle='Battle',lock_on='LockOn',rifle='Rifle'}
-- The gear bits (feed.h's kGearSword, kGearRifle, kGearBike) and where each piece goes.
Build.SWORD,Build.RIFLE,Build.BIKE=1,2,4
-- online.mmo's copy of vehicles/bike/ride.lua's SEAT and SEAT_PITCH (December 2026): the bike relative to her main
-- mesh, cm and degrees (SD20's attach tracks).
Build.BIKE_SEAT,Build.BIKE_PITCH={X=1.53,Y=0.52,Z=2.95},0.69
local GEAR={{key='sword',bit=Build.SWORD,hand=true},{key='rifle',bit=Build.RIFLE,hand=true},
    {key='bike',bit=Build.BIKE}}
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
    -- The body's animation: the realm AnimBP's class (EvePonytail on an EVE body) or, without it or when it gives no
    -- instance of the class, single-node on the locomotion blend space. Returns the instance, abp and why.
    local function animate(body,anim_class,pony,loco)
        local anim,why
        if anim_class then
            body:SetAnimationMode(Build.ANIM_BLUEPRINT)
            body:SetAnimClass(anim_class)
            anim=o.valid(body:GetAnimInstance())
            local ok,is=pcall(function() return anim and anim:IsA(anim_class) end)
            if not (ok and is) then anim=nil end -- The native part writes the class's offsets: only its instance.
            if anim then
                if pony then anim.EvePonytail=true end
                return anim,true
            end
            why='the realm AnimBP gave no anim instance'
        end
        body:SetAnimationMode(Build.SINGLE_NODE)
        if loco then body:PlayAnimation(loco,true) end
        return assert(o.valid(body:GetAnimInstance()),'the body has no anim instance'),false,why
    end
    -- spec: {body=, physics=, materials={{slot=, object=}}, face=, pieces={{mesh=, anim=, socket=, loc=, rot=,
    -- materials={{index=, object=}}, cloth=, acc=true on an earring or face accessory}}, loco=, anim_class= (the realm
    -- AnimBP's class or nil), pony=true on an EVE body}. Returns {actor=, name=, path=, root=, body=, anim=, abp=,
    -- tier='f', meshes=} (abp: it runs anim_class; false with why= when the class gave no anim instance and the body
    -- went single-node; meshes: {c=, anim=, acc=} each, the body first); raises with nothing left behind.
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
            local anim,abp,why=animate(body,spec.anim_class,spec.pony,spec.loco)
            local meshes={{c=body}}
            if spec.face then
                local face=add(actor,SKINNED)
                on(body,face)
                face:SetCollisionEnabled(0)
                face:SetSkeletalMesh(spec.face,true)
                face:SetMasterPoseComponent(body,false)
                meshes[#meshes+1]={c=face}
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
                meshes[#meshes+1]={c=c,anim=p.socket and p.anim,acc=p.acc}
            end
            root:SetHiddenInGame(true,true) -- Until the native part's first placement.
            return {actor=actor,name=actor:GetFullName(),path=path_of(actor),root=root,body=body,anim=anim,
                abp=abp,why=why,tier='f',meshes=meshes,loco=spec.loco,anim_class=spec.anim_class,pony=spec.pony}
        end)
        if not ok then
            pcall(function() actor:K2_DestroyActor() end)
            error(got,0)
        end
        return got
    end
    -- The realm AnimBP's spring bone nodes on h.anim on or off; h.springs keeps each node's first Alpha. Returns how
    -- many nodes it found.
    local function springs(h,on)
        local names={}
        h.anim_class:ForEachProperty(function(p)
            local name=p:GetFName():ToString()
            if name:find('^AnimGraphNode_SpringBone') then names[#names+1]=name end
        end)
        h.springs=h.springs or {}
        for _,name in ipairs(names) do
            local node=h.anim[name]
            if h.springs[name]==nil then h.springs[name]=node.Alpha end
            node.Alpha=on and h.springs[name] or 0
        end
        return #names
    end
    -- A body of spawn()'s on tier 'f' (full) or 's' (simple), on the same actor; h.anim and h.abp follow. bench: the
    -- bench's switches {post=, hair=, springs=}, false for off (nil: all on). Raises on a failed call (h.tier then
    -- stays the last one set).
    function self.tier(h,tier,bench)
        if h.tier==tier then return end
        bench=bench or {}
        local simple=tier=='s'
        for _,m in ipairs(h.meshes) do
            m.c:SetCastShadow(not simple)
            m.c:SetForcedLOD(simple and Build.LOWEST_LOD or 0)
            if m.anim then m.c:SetAnimClass(not simple and bench.hair~=false and m.anim or nil) end
            if m.acc then m.c:SetVisibility(not simple,false) end -- Not the hidden flag: the native part's.
        end
        -- A UE4SS that cannot call it leaves the post-process on (DESIGN 10.4): post_why says why.
        local ok,why=pcall(function() h.body:SetDisablePostProcessBlueprint(simple or bench.post==false) end)
        h.post_why=not ok and tostring(why) or nil
        h.anim,h.abp=animate(h.body,not simple and h.anim_class or nil,h.pony,h.loco)
        h.springs_why=nil
        if h.abp and (bench.springs==false or h.springs) then -- Back on only where the bench set them off.
            local done,n=pcall(springs,h,bench.springs~=false)
            h.springs_why=not done and tostring(n) or n==0 and 'the realm AnimBP has no spring bone node' or nil
        end
        h.tier=tier
    end
    -- The gear of h for the bits (Build.SWORD, RIFLE, BIKE): meshes {sword=, rifle=, bike=} (nil: not loaded, never
    -- drawn); hand the hand socket's name. The sword and the rifle only on the full tier (DESIGN 10.4: no weapon on the
    -- simple one). Raises on a failed call; a piece made stays on h.gear.
    function self.gear(h,bits,meshes,hand)
        h.gear=h.gear or {}
        for _,g in ipairs(GEAR) do
            local want=(bits or 0)&g.bit~=0 and (h.tier=='f' or not g.hand) and meshes[g.key]~=nil
            local p=h.gear[g.key]
            if want and not p then
                local c=add(h.actor,SKINNED)
                on(h.body,c,g.hand and hand or nil)
                c:SetCollisionEnabled(0)
                c:SetComponentTickEnabled(false)
                c.VisibilityBasedAnimTickOption=Build.ONLY_WHEN_RENDERED
                c:SetSkeletalMesh(meshes[g.key],true)
                if not g.hand then
                    c:K2_SetRelativeLocationAndRotation(Build.BIKE_SEAT,{Pitch=Build.BIKE_PITCH,Yaw=0,Roll=0},false,{},
                        false)
                end
                p={c=c,on=false}
                h.gear[g.key]=p
            end
            if p and p.on~=want then
                p.c:SetVisibility(want,false) -- Not the hidden flag: the native part's.
                p.on=want
            end
            if p and want and not g.hand and p.shadow~=(h.tier=='f') then
                p.c:SetCastShadow(h.tier=='f')
                p.shadow=h.tier=='f'
            end
        end
    end
    -- The root's place while it is drawn (the native part shows and hides it), else nil.
    function self.seen(h)
        if h.root.bHiddenInGame then return nil end
        return o.value(h.root:K2_GetComponentLocation())
    end
    -- The name tag of h with text (made once), or none (nil text).
    function self.tag(h,text)
        if not text then
            local t=h.tag
            h.tag,h.tag_text=nil,nil
            if t then pcall(function() t:K2_DestroyComponent(h.actor) end) end
            return
        end
        if not h.tag then
            local t=o.label(h.actor,Build.TAG_SIZE)
            local ok,why=pcall(function()
                on(h.body,t)
                t:K2_SetRelativeLocation({X=0,Y=0,Z=Build.TAG_HEIGHT},false,{},true)
            end)
            if not ok then
                pcall(function() t:K2_DestroyComponent(h.actor) end)
                error(why,0)
            end
            h.tag=t
        end
        if h.tag_text~=text then
            h.tag:K2_SetText(FText(text))
            h.tag_text=text
        end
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
