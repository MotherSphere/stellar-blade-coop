-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Holds world.xionlift's copies of world/maps/sboxion/engine.lua's Engine.put and Engine.black: sboxion owns its own;
-- a fix here does not reach them.
-- The Xion lift's game calls (world/xionlift/lift.lua's engine), on the game thread: the game clock, EVE's place and
-- capsule, SB's zone triggers, the cabin's three pieces spawned, moved, checked, removed and swept, the gate moved,
-- SB's lift sounds, SB's black, her move input held and given back, the put on the top cabin and SB's word for the
-- prompt.
local U=require('core.unreal')
local N=require('core.player')
local Actors=require('core.actors')
local D=require('world.xionlift.data')
local Engine={}
local find,valid,value_of=U.find,U.valid,U.value_of
local STATICS='/Script/Engine.Default__GameplayStatics'
local SOLID='/Script/Engine.StaticMeshComponent'
local MOVABLE=2 -- EComponentMobility::Movable (enumerators 0x146549d60 on build 26123051).
local function eve() return assert(N.her(),'no EVE in the world') end
local function path_of(o) return U.text(o:GetFullName()):match('^%S+ (.+)$') or '' end
local function rot(yaw) return {Pitch=0,Yaw=yaw,Roll=0} end
local function vec(at) return {X=at.X,Y=at.Y,Z=at.Z} end
-- The game's clock (UGameplayStatics::GetTimeSeconds: stops while the game is paused, photo mode included), or nil
-- with no EVE.
function Engine.time()
    local e=N.her()
    return e and find(STATICS):GetTimeSeconds(e) or nil
end
-- EVE: {at, yaw, half (her capsule's scaled half height), walking (MovementMode Walking 1 or NavWalking 2)}, or nil.
function Engine.eve()
    local e=N.her()
    if not e then return nil end
    local at,turn=value_of(e:K2_GetActorLocation()),value_of(e:K2_GetActorRotation())
    local move=valid(e.CharacterMovement)
    local mode=move and move.MovementMode
    return {at={X=at.X,Y=at.Y,Z=at.Z},yaw=turn.Yaw,half=value_of(e.CapsuleComponent:GetScaledCapsuleHalfHeight()),
        walking=mode==1 or mode==2}
end
-- Every ASBZoneTriggerActor of EVE's world: {alias, at, yaw, ext}. TriggerAlias and BoxExtent are reflected
-- properties of the class (data.lua).
function Engine.triggers()
    local list={}
    for _,a in ipairs((U.actors_of(find(D.TRIGGER_CLASS),D.TRIGGER_NAME,eve()))) do
        local ok,t=pcall(function()
            local at,turn,ext=value_of(a:K2_GetActorLocation()),value_of(a:K2_GetActorRotation()),value_of(a.BoxExtent)
            return {alias=U.text(a.TriggerAlias),at={X=at.X,Y=at.Y,Z=at.Z},yaw=turn.Yaw,ext={X=ext.X,Y=ext.Y,Z=ext.Z}}
        end)
        if ok then list[#list+1]=t end
    end
    return list
end
-- A Blueprint class of data.lua (BODY, DOOR) in memory, else loaded; raises when neither.
local function class_of(package)
    local name=package:match('[^/]+$')
    local asset=package..'.'..name
    local c=valid(StaticFindObject(asset..'_C'))
    if not c then
        local loaded,why=pcall(LoadAsset,asset)
        c=valid(StaticFindObject(asset..'_C'))
        if not c then error(asset..'_C does not load'..(loaded and '' or ': '..tostring(why)),0) end
    end
    return c
end
local function movable(a)
    U.each(a:K2_GetComponentsByClass(find('/Script/Engine.SceneComponent')),function(_,c)
        c=valid(c)
        if c then c:SetMobility(MOVABLE) end
    end)
end
-- The door's front gate: its StaticMeshComponent showing data.lua's GATE_MESH.
local function gate_of(a)
    local gate
    U.each(a:K2_GetComponentsByClass(find(SOLID)),function(_,c)
        c=valid(c)
        local m=c and valid(c.StaticMesh)
        if m and path_of(m)==D.GATE_MESH then gate=c end
    end)
    return gate or error('the door has no gate '..D.GATE_MESH,0)
end
-- One piece of the cabin ('body', 'door' or 'cable') at a place, turned to yaw: {actor, path[, gate, base]}. The two
-- Blueprints spawned deferred, AlwaysSpawn (1), as the lobby's hall chairs; each component set Movable so the ride
-- moves it. The cable: a plain actor with one StaticMeshComponent, Movable, collision off, at its scale. Raises, with
-- nothing left, when it fails.
function Engine.spawn(name,at,yaw)
    local e=eve()
    local gs=find(STATICS)
    local a
    local ok,h=pcall(function()
        if name=='cable' then
            local mesh=assert(Actors.resolve(D.CABLE,'/Script/Engine.StaticMesh'),D.CABLE..' is missing on this PC')
            a=assert(valid(e:GetWorld():SpawnActor(find('/Script/Engine.Actor'),vec(at),rot(yaw))),'no actor')
            local identity=find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform({X=0,Y=0,Z=0},rot(0),
                {X=1,Y=1,Z=1})
            local c=assert(valid(a:AddComponentByClass(find(SOLID),false,identity,false)),'the cable could not be added')
            c:SetMobility(MOVABLE)
            c:SetStaticMesh(mesh)
            c:SetCollisionEnabled(0)
            c:SetRelativeScale3D(D.CABLE_SCALE)
            c:K2_SetWorldLocationAndRotation(vec(at),rot(yaw),false,{},true)
            return {actor=a,path=path_of(a)}
        end
        local class=class_of(name=='body' and D.BODY or D.DOOR)
        local t=find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform(vec(at),rot(yaw),{X=1,Y=1,Z=1})
        a=assert(valid(gs:BeginDeferredActorSpawnFromClass(e,class,t,1,nil)),'no actor')
        a=assert(valid(gs:FinishSpawningActor(a,t)),'FinishSpawningActor gave nothing')
        movable(a)
        local h={actor=a,path=path_of(a)}
        if name=='door' then
            h.gate=gate_of(a)
            local b=value_of(h.gate.RelativeLocation)
            h.base={X=b.X,Y=b.Y,Z=b.Z}
        end
        return h
    end)
    if not ok then
        if a then pcall(function() a:K2_DestroyActor() end) end
        error(h,0)
    end
    return h
end
-- A piece moved (teleported: no sweep) to a place and turned to yaw.
function Engine.place(h,at,yaw)
    local a=Actors.same(h.actor,h.path)
    if a then a:K2_SetActorLocationAndRotation(vec(at),rot(yaw),false,{},true) end
end
-- The door's gate dz below its place in the Blueprint (0: up, open).
function Engine.gate(h,dz)
    if not Actors.same(h.actor,h.path) then return end
    h.gate:K2_SetRelativeLocation({X=h.base.X,Y=h.base.Y,Z=h.base.Z+dz},false,{},true)
end
function Engine.alive(h) return Actors.same(h.actor,h.path)~=nil end
function Engine.remove(h) Actors.remove(h) end
function Engine.path(h) return h.path end
-- A piece an earlier Lua load left, by its actor's path: destroyed, with true, only while it is still one of the two
-- Blueprints or the cable's actor.
function Engine.sweep(path)
    local a=valid(StaticFindObject(path))
    if not a then return false end
    for _,package in ipairs({D.BODY,D.DOOR}) do
        local name=package:match('[^/]+$')
        local c=valid(StaticFindObject(package..'.'..name..'_C'))
        if c and a:IsA(c) then a:K2_DestroyActor(); return true end
    end
    return Actors.sweep(path,D.CABLE)==true
end
-- One of SB's lift sounds, 2D (the waves are stereo, with no attenuation).
function Engine.sound(path)
    local s=assert(Actors.resolve(path,'/Script/Engine.SoundBase'),path..' is missing on this PC')
    find(STATICS):PlaySound2D(eve(),s,1.0,1.0,0.0,nil,nil,false)
end
-- SB's black: world/maps/sboxion/engine.lua's Engine.black, copied. USBBlueprintLibrary::LoadingScreenFadeAuto
-- (exec 0x1426641e0 on build 26123051): the widget fades in over fade s, stands hold s and fades out over out s, with
-- the tag None. With fade 0 it is full inside the call. true when SB made the black, false when it made none, nil
-- when its GUID did not read.
function Engine.black(hold,fade,out)
    local id=find('/Script/SB.Default__SBBlueprintLibrary'):LoadingScreenFadeAuto(hold,fade,fade>0 and 0 or 1,1,out,1,
        0,0)
    local read,up=pcall(function()
        local g=value_of(id)
        return (g.A|g.B|g.C|g.D)~=0
    end)
    if read then return up end
end
-- Her move input held (on) or given back. AController::SetIgnoreMoveInput counts: each hold is given back once, on the
-- controller that took it, while it is still that object (a map change makes a new one). A hold returns that
-- controller's path, for Engine.unhold after a Lua reload.
local held={}
function Engine.hold(on)
    if on then
        local pc=assert(N.controller(),'no player controller')
        pc:SetIgnoreMoveInput(true)
        held[#held+1]={pc=pc,path=path_of(pc)}
        return held[#held].path
    end
    for k=#held,1,-1 do
        local pc=Actors.same(held[k].pc,held[k].path)
        held[k]=nil
        if pc then pc:SetIgnoreMoveInput(false) end
    end
end
-- A hold an earlier Lua load left, by its controller's path: given back once while her controller is still that one.
function Engine.unhold(path)
    local pc=N.controller()
    if not (pc and path_of(pc)==path) then return false end
    pc:SetIgnoreMoveInput(false)
    return true
end
-- EVE put at a place facing yaw; false when the game refused: world/maps/sboxion/engine.lua's Engine.put, copied.
-- K2_TeleportTo's exec 0x1446b65a0 leaves the engine's test of the spot on, so the call can refuse. Then
-- StopMovementImmediately, so no speed goes on at the new place.
function Engine.put(at,yaw)
    local e=eve()
    if e:K2_TeleportTo(vec(at),rot(yaw))==false then return false end
    local move=valid(e.CharacterMovement)
    if move then move:StopMovementImmediately() end
    return true
end
-- SB's own word of its rooftop lift's prompt (Eidos 7's InteractionGraph DED02_RooftopLift), for coop lift status.
function Engine.word() return U.game_text('UI_Interaction_T_Operate') end
return Engine
