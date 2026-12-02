-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's wiring (world/weather/): the state for the native part's weather and the region and weather flag
-- day/night's sky ask carries. Day/night's reason is read late through M (its export's reason()). The rain part's
-- assets go through the keep; its engine calls (UNiagaraFunctionLibrary.SpawnSystemAttached as fight/gunmode does,
-- UNiagaraComponent.SetVariableFloat, USceneComponent.SetVisibility, UActorComponent.K2_DestroyComponent) and the
-- engine maps' fog (UExponentialHeightFogComponent.SetFogDensity, its FogDensity read by reflection) are called by
-- name, each in a pcall. So are the storm part's (APlayerCameraManager.GetCameraLocation,
-- UNiagaraFunctionLibrary.SpawnSystemAtLocation, UGameplayStatics.SpawnSound2D as story/scenes/lines.lua does).
return {
uses={'world.daynight'},
exports={'weather'},
new=function(M)
local U=require('core.unreal')
local Rule=require('world.weather.rule')
local Keep=require('core.keep')
local Rain=require('world.weather.rain.rain')
local Storm=require('world.weather.storm.storm')
Keep.want({Rain.SYSTEM,Rain.DROPS})
Keep.want(Storm.PATHS)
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
local daynight=require('main.loader').get(M,'world.daynight','daynight')
M.weather=require('world.weather.weather').new({log=M.log,ask=function(line) return M.ask(line)() end,
    status=function() return M.link and M.link.status() end,settings=M.settings,
    her=function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end,address=U.address,map_of=U.map_of,
    solo=function()
        local L=M.link
        return Rule.solo({mode=L and L.mode(),members=L and L.members() or {},match=L and L.match()})
    end,
    why=function()
        local d=daynight()
        return d and d.reason and d.reason() or nil
    end,
    tell=M.tell,parts={rain,fog,storm}})
return require('world.weather.commands').new({weather=M.weather})
end,
}
