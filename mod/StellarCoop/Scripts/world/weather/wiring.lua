-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's wiring (world/weather/): the state for the native part's weather and the region and weather flag
-- day/night's sky ask carries. Day/night's reason is read late through M (its export's reason()). The rain part's
-- assets go through the keep; its engine calls (UNiagaraFunctionLibrary.SpawnSystemAttached as fight/gunmode does,
-- UNiagaraComponent.SetVariableFloat, USceneComponent.SetVisibility, UActorComponent.K2_DestroyComponent) and the
-- engine maps' fog (UExponentialHeightFogComponent.SetFogDensity, its FogDensity read by reflection) are called by
-- name, each in a pcall. So are the storm part's (APlayerCameraManager.GetCameraLocation,
-- UNiagaraFunctionLibrary.SpawnSystemAtLocation, UGameplayStatics.SpawnSound2D as story/scenes/lines.lua does) and
-- the wet part's (UWorld.SpawnActor and AActor.K2_AttachToActor for SB's rain volume, EVE's IsInsideRainVol read by
-- reflection, SpawnSystemAttached on her Mesh, UKismetMaterialLibrary.Set/GetScalarParameterValue on the kept
-- GlobalMaterialParameterCollection) and the wind part's (SetScalarParameterValue on the kept MPC_WindParam and
-- MPC_MW_Wind, SpawnSound2D for the howl) and the cloud part's (each SkyCreator found through the class hash as
-- day/night finds them, its WeatherSettings.VolumetricCloudSettings read by reflection, SetVolumetricCloudSettings)
-- and the sand part's (SpawnSystemAttached on the camera manager's root as the rain part does, SetVariableFloat,
-- SpawnSound2D, SB's story sandstorm volume found once per world by StaticFindObject, its bActiveVolume read by
-- reflection) and the toxic look's (SpawnSound2D, SetScalarParameterValue on the kept MPC_ScreenNoiseParam). The toxic
-- part only tells: its notice goes through M.tell, its damage is the native part's. The aurora's host and fade are
-- day/night's (its export's sky_host() and stars(), read late); its engine calls are the star layer's
-- (AActor.AddComponentByClass, K2_GetComponentsByClass, ComponentHasTag, UStaticMeshComponent.SetStaticMesh,
-- UPrimitiveComponent.CreateDynamicMaterialInstance, UMaterialInstanceDynamic.SetScalarParameterValue) plus
-- USceneComponent.SetAbsolute (natives table entry 0x14664BC50, exec 0x14490AB00), K2_SetWorldLocationAndRotation
-- (0x14664BBC0, exec 0x14490A790) and SetWorldScale3D (0x14664BCB0, exec 0x14490E000), read on build 26123051. A
-- dome's sphere: USceneComponent.K2_GetComponentLocation (entry 0x14664BB30, exec 0x14490CF80) on its root with that
-- root's RelativeScale3D (property params 0x146649188, offset +0x154): the root has no parent. The forecast export
-- (main/input.lua hands it to the Online page) and coop weather forecast list her region and the members' regions:
-- a member's map is her ghost's (online/partner's puppet for slot 0, M.ghost_of for the others), read as
-- world/maps/sboxion/wiring.lua reads it; partner off reads as no member's map. The Xion notices are a part of the pass
-- (world/weather/ui/notice.lua).
return {
uses={'world.daynight','online.mmo','online.partner'},
exports={'weather','forecast'},
new=function(M)
local U=require('core.unreal')
local Rule=require('world.weather.rule')
local Keep=require('core.keep')
local Rain=require('world.weather.rain.rain')
local Storm=require('world.weather.storm.storm')
local Wet=require('world.weather.rain.wet')
local Wind=require('world.weather.air.wind')
local Clouds=require('world.weather.air.clouds')
local Sand=require('world.weather.air.sand')
local Look=require('world.weather.air.toxic_look')
local Aurora=require('world.weather.aurora.aurora')
Keep.want({Rain.SYSTEM,Rain.DROPS})
Keep.want(Storm.PATHS)
Keep.want(Wet.PATHS)
Keep.want(Wind.PATHS)
Keep.want(Sand.PATHS)
Keep.want(Look.PATHS)
Keep.want(Aurora.PATHS)
local names={} -- FNames made once.
local function name(text) names[text]=names[text] or FName(text); return names[text] end
local function try(f,...) local ok,v=pcall(f,...); return ok and v or nil end
local rain=Rain.new({log=M.log,
    asset=function(p) return Keep.serves(p) and try(Keep.get,p) or nil end,
    root=function() return try(function()
        local pc=U.controller()
        local m=pc and U.valid(pc.PlayerCameraManager)
        return m and U.valid(m.RootComponent)
    end) end,
    address=function(r) return try(U.address,r) end,
    spawn=function(fx,root) return try(function()
        return U.valid(U.find('/Script/Niagara.Default__NiagaraFunctionLibrary'):SpawnSystemAttached(fx,root,
            name('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},2,false,true,0,false)) -- SnapToTarget, kept, active.
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    set=function(c,text,v) pcall(function() c:SetVariableFloat(name(text),v) end) end,
    show=function(c,on) pcall(function() c:SetVisibility(on,false) end) end,
    destroy=function(c) pcall(function() c:K2_DestroyComponent(c) end) end})
local fog=require('world.weather.air.engine_fog').new({
    find=function() return try(function()
        local eve=U.valid(require('UEHelpers').GetPlayer())
        local a=(U.actors_of(U.find('/Script/Engine.ExponentialHeightFog'),'ExponentialHeightFog',eve))[1]
        return a and U.valid(a.Component)
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    get=function(c) return try(function() return c.FogDensity end) end,
    set=function(c,v) pcall(function() c:SetFogDensity(v) end) end})
local function eve() return U.valid(require('UEHelpers').GetPlayer()) end
local storm=Storm.new({log=M.log,
    asset=function(p) return Keep.serves(p) and try(Keep.get,p) or nil end,
    camera=function() return try(function()
        local pc=U.controller()
        local m=pc and U.valid(pc.PlayerCameraManager)
        local v=m and m:GetCameraLocation()
        return v and {X=v.X,Y=v.Y,Z=v.Z}
    end) end,
    spawn=function(fx,at) return try(function()
        return U.valid(U.find('/Script/Niagara.Default__NiagaraFunctionLibrary'):SpawnSystemAtLocation(eve(),fx,at,
            {Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1},true,true,0,false)) -- Auto destroy, active, no pool, no pre-cull.
    end) end,
    play=function(cue) pcall(function()
        U.find('/Script/Engine.Default__GameplayStatics'):SpawnSound2D(eve(),cue,1,1,0,nil,false,true)
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    destroy=function(c) pcall(function() c:K2_DestroyComponent(c) end) end})
local function kept(p) return Keep.serves(p) and try(Keep.get,p) or nil end
local KML='/Script/Engine.Default__KismetMaterialLibrary'
local wet=Wet.new({log=M.log,asset=kept,
    eve=function() return try(function() return U.her(eve()) end) end,
    address=function(e) return try(U.address,e) end,
    volume=function(cls,e) return try(function()
        local a=U.valid(e:GetWorld():SpawnActor(cls,e:K2_GetActorLocation(),{Pitch=0,Yaw=0,Roll=0}))
        if a then a:K2_AttachToActor(e,name('None'),2,2,2,false) end -- SnapToTarget: it follows her.
        return a
    end) end,
    flag=function(e) return try(function() return e.IsInsideRainVol end) end,
    loop=function(cue) return try(function()
        return U.valid(U.find('/Script/Engine.Default__GameplayStatics'):SpawnSound2D(eve(),cue,1,1,0,nil,false,true))
    end) end,
    splash=function(fx,e) return try(function()
        return U.valid(U.find('/Script/Niagara.Default__NiagaraFunctionLibrary'):SpawnSystemAttached(fx,e.Mesh,
            name('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},2,false,true,0,false))
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    destroy=function(x) pcall(function()
        if x:IsA(U.find('/Script/Engine.Actor')) then x:K2_DestroyActor(); return end
        if x:IsA(U.find('/Script/Engine.AudioComponent')) then x:Stop() end
        x:K2_DestroyComponent(x)
    end) end,
    rings=function(v) pcall(function()
        local c=kept(Wet.MPC)
        if c then U.find(KML):SetScalarParameterValue(eve(),c,name('WaterSurfaceRainOffset'),v) end
    end) end,
    rings_was=function() return try(function()
        local c=kept(Wet.MPC)
        return c and U.find(KML):GetScalarParameterValue(eve(),c,name('WaterSurfaceRainOffset'))
    end) end})
local wind=Wind.new({log=M.log,asset=kept,
    set=function(c,text,v) pcall(function() U.find(KML):SetScalarParameterValue(eve(),c,name(text),v) end) end,
    play=function(cue) return try(function()
        return U.valid(U.find('/Script/Engine.Default__GameplayStatics'):SpawnSound2D(eve(),cue,1,1,0,nil,false,true))
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    destroy=function(c) pcall(function() c:Stop(); c:K2_DestroyComponent(c) end) end})
local COLOURS={Albedo=true,AlbedoBottom=true,NightEmissive=true}
local clouds=Clouds.new({log=M.log,
    list=function() return try(function()
        local e=eve()
        return e and (U.actors_of(U.find('/Script/SkyCreatorPlugin.SkyCreator'),'SkyCreator',e)) or {}
    end) or {} end,
    address=function(a) return try(U.address,a) end,
    read=function(a) return try(function()
        local v=a.WeatherSettings.VolumetricCloudSettings
        local t={}
        for _,f in ipairs(Clouds.FIELDS) do
            local x=v[f]
            t[f]=COLOURS[f] and {R=x.R,G=x.G,B=x.B,A=x.A} or x
        end
        return t
    end) end,
    call=function(a,block) pcall(function() a:SetVolumetricCloudSettings(block) end) end,
    valid=function(a) return try(U.valid,a)~=nil end})
local sand=Sand.new({log=M.log,asset=kept,
    root=function() return try(function()
        local pc=U.controller()
        local m=pc and U.valid(pc.PlayerCameraManager)
        return m and U.valid(m.RootComponent)
    end) end,
    address=function(r) return try(U.address,r) end,
    spawn=function(fx,root) return try(function()
        return U.valid(U.find('/Script/Niagara.Default__NiagaraFunctionLibrary'):SpawnSystemAttached(fx,root,
            name('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},2,false,true,0,false)) -- SnapToTarget, kept, active.
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    set=function(c,text,v) pcall(function() c:SetVariableFloat(name(text),v) end) end,
    play=function(cue) return try(function()
        return U.valid(U.find('/Script/Engine.Default__GameplayStatics'):SpawnSound2D(eve(),cue,1,1,0,nil,false,true))
    end) end,
    destroy=function(c) pcall(function()
        if c:IsA(U.find('/Script/Engine.AudioComponent')) then c:Stop() end
        c:K2_DestroyComponent(c)
    end) end,
    find=function(path) return try(function() return U.valid(StaticFindObject(path)) end) end,
    active=function(v) return assert(U.valid(v),'it is gone').bActiveVolume==true end})
local look=Look.new({log=M.log,asset=kept,
    set=function(c,text,v) pcall(function() U.find(KML):SetScalarParameterValue(eve(),c,name(text),v) end) end,
    play=function(cue) return try(function()
        return U.valid(U.find('/Script/Engine.Default__GameplayStatics'):SpawnSound2D(eve(),cue,1,1,0,nil,false,true))
    end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    destroy=function(c) pcall(function() c:Stop(); c:K2_DestroyComponent(c) end) end})
local toxic=require('world.weather.toxic.toxic').new({log=M.log,tell=M.tell})
local Notice=require('world.weather.ui.notice')
local Forecast=require('world.weather.ui.forecast')
local Regions=require('core.regions')
local puppet=require('main.loader').view(M,'puppet')
-- The region names of the members past the handshake, by their ghost's map.
local function members()
    local out={}
    for _,m in ipairs(M.link and M.link.members() or {}) do
        local ghost=m.linked and (m.slot==0 and puppet or M.ghost_of(m.slot))
        local r=ghost and Regions.of(ghost.her_map())
        if r then out[#out+1]=r.name end
    end
    return out
end
local daynight=require('main.loader').get(M,'world.daynight','daynight')
local MESH_COMPONENT='/Script/Engine.StaticMeshComponent'
local mid_of,mid=nil,nil -- The aurora component's address and its dynamic material instance.
local aurora=Aurora.new({log=M.log,asset=kept,
    host=function()
        local d=daynight()
        if d and d.sky_host then return d.sky_host() end
    end,
    fade=function()
        local d=daynight()
        return d and d.stars and d.stars() or 0
    end,
    address=function(a) return try(U.address,a) end,
    -- SB's dome mesh /Game/Art/BG/Actor/Sky/001_A_SM (001_A_SM1 in E04) has a bounds radius of 4096 (pak 2026-12-03).
    room=function(dome) return try(function()
        local v,s=U.value_of(dome:K2_GetComponentLocation()),dome.RelativeScale3D
        return {X=v.X,Y=v.Y,R=4096*math.min(math.abs(s.X),math.abs(s.Y),math.abs(s.Z))}
    end) end,
    where=function() return try(function()
        local v=U.value_of(eve():K2_GetActorLocation())
        return {X=v.X,Y=v.Y,Z=v.Z}
    end) end,
    find=function(h) return try(function()
        local found=nil
        U.each(h:K2_GetComponentsByClass(U.find(MESH_COMPONENT)),function(_,c)
            c=U.valid(c)
            if not found and c and c:ComponentHasTag(name(Aurora.TAG))==true then found=c end
        end)
        return found
    end) end,
    make=function(h,mesh)
        local identity=U.find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform({X=0,Y=0,Z=0},
            {Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
        local c=assert(U.valid(h:AddComponentByClass(U.find(MESH_COMPONENT),false,identity,false)),
            'no component added')
        local ok,e=pcall(function()
            c:SetStaticMesh(mesh)
            c:SetCollisionEnabled(0)
            c:SetCastShadow(false)
            c:SetAbsolute(true,true,true) -- World location, rotation and scale: the dome's scale is not its.
            -- A new component's ComponentTags is empty: UE4SS lands a write at 1 there (the star layer's way).
            c.ComponentTags[1]=name(Aurora.TAG)
            assert(c:ComponentHasTag(name(Aurora.TAG))==true,'untagged')
        end)
        if not ok then
            pcall(function() c:K2_DestroyComponent(c) end)
            error(e,0)
        end
        return c
    end,
    place=function(c,at,rot,scale) pcall(function()
        c:K2_SetWorldLocationAndRotation(at,rot,false,{},true) -- No sweep, teleport.
        c:SetWorldScale3D(scale)
    end) end,
    set=function(c,mi,values) pcall(function()
        local at=U.address(c)
        if at~=mid_of or not U.valid(mid) then
            mid=assert(U.valid(c:CreateDynamicMaterialInstance(0,mi,name('None'))),'no dynamic material instance')
            mid_of=at
        end
        for k,v in pairs(values) do mid:SetScalarParameterValue(name(k),v) end
    end) end,
    show=function(c,on) pcall(function() c:SetVisibility(on,false) end) end,
    valid=function(c) return try(U.valid,c)~=nil end,
    destroy=function(c) pcall(function() c:K2_DestroyComponent(c) end) end})
-- The SBO shared world's joined flag (online/mmo/mmo.lua's state()): the realm counts as not solo.
local realm=require('main.loader').get(M,'online.mmo','realm')
M.weather=require('world.weather.weather').new({log=M.log,ask=function(line) return M.ask(line)() end,
    status=function() return M.link and M.link.status() end,settings=M.settings,
    her=function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end,address=U.address,map_of=U.map_of,
    solo=function()
        local L=M.link
        local r=realm()
        return Rule.solo({mode=L and L.mode(),members=L and L.members() or {},match=L and L.match(),
            realm=r~=nil and r.state~=nil and r.state().joined})
    end,
    why=function()
        local d=daynight()
        return d and d.reason and d.reason() or nil
    end,
    sb_sand=sand.sb,tell=M.tell,members=members,
    parts={rain,fog,storm,wet,wind,clouds,sand,look,toxic,aurora,Notice.new({log=M.log,tell=M.tell})}})
-- The Online page's forecast section in words w (ui/kit/online_page.lua's o.forecast): nil without the wxf= line.
function M.forecast(w)
    return Forecast.block(w,Rule.forecast(M.link and M.link.status()),M.weather.regions(),os.time())
end
return require('world.weather.commands').new({weather=M.weather})
end,
}
