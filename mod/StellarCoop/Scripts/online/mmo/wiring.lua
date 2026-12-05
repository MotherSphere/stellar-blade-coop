-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO shared world's wiring (online/mmo/): its 250 ms tick (main/pass.lua) and coop realm. The export realm is
-- online/mmo/mmo.lua's object: realm.state().joined is what world.weather and world.daynight read as not solo.
-- name_block: the Online page's SBO name block, coop name: her SBO name. The realm sender's Lua side (realm outfit,
-- realm at's extra words, coop realm probe) is in online/mmo/mmo.lua. The realm bodies' pass (online/mmo/bodies/
-- bodies.lua) runs at the end of each realm tick: SB's tables for her outfit (ItemTable, EquipmentTable,
-- EquipmentMaterialTable) read once a session through UE4SS (ForEachRow, then FindRow, each field turned plain), her
-- view bits from photo mode and core/link.lua's Link.solo (bit 4, inside an interior, has no source yet: no module says
-- when EVE is inside an SBO Xion room). realm_frame: the bodies' frame work (online/mmo/bodies/frame.lua, the name
-- tags turned to her camera, her gun mode's shots read), run by main/frame.lua's loop. Read late from other modules:
-- fight.gunmode's gun (the rifle out: realm at's stance) and gunshot (her shots and reloads), vehicles.bike's bike (her
-- ride: realm at's state bit 3).
return {
uses={'fight.gunmode','vehicles.bike'},
exports={'realm','name_block','realm_frame'},
new=function(M)
local U=require('core.unreal')
local function her() -- EVE, or nil while no pawn stands (a loading screen, the tests' fixture).
    local ok,eve=pcall(function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end)
    return ok and eve or nil
end
local Link=require('core.link')
local Loader=require('main.loader')
local gun,gunshot,bike=Loader.get(M,'fight.gunmode','gun'),Loader.get(M,'fight.gunmode','gunshot'),
    Loader.get(M,'vehicles.bike','bike')
-- A row field as a plain value: a number, a boolean, a text (FName, FString, a path) or a {X,Y,Z}/{Pitch,Yaw,Roll}.
local function plain(v)
    v=U.value_of(v)
    if type(v)~='userdata' and type(v)~='table' then return v end
    local ok,s=pcall(function() return v:ToString() end)
    if ok and type(s)=='string' then return s end
    local done,t=pcall(function() return {X=v.X,Y=v.Y,Z=v.Z,Pitch=v.Pitch,Yaw=v.Yaw,Roll=v.Roll} end)
    return done and t or nil
end
local TABLES={ItemTable='/Game/Local/Data/ItemTable.ItemTable',
    EquipmentTable='/Game/Local/Data/EquipmentTable.EquipmentTable',
    EquipmentMaterialTable='/Game/Local/Data/EquipmentMaterialTable.EquipmentMaterialTable'}
-- A DataTable's rows by name, each field read when asked; raises when the table is not there.
local function table_rows(name)
    local dt,names,out=U.find(assert(TABLES[name],name)),{},{}
    dt:ForEachRow(function(key) names[#names+1]=U.text(key) end)
    for _,n in ipairs(names) do
        local row=U.value_of(dt:FindRow(n))
        if row then
            out[n]=setmetatable({},{__index=function(_,f)
                local ok,v=pcall(function() return plain(row[f]) end)
                return ok and v or nil
            end})
        end
    end
    return out
end
local function ask(line)
    if not M.link then return false,'the shared world needs the native part' end
    return M.ask(line)()
end
-- Her camera's place, or nil while no player controller stands (a loading screen, the tests' fixture).
local function camera()
    local ok,at=pcall(function()
        local v=U.value_of(require('UEHelpers').GetPlayerController().PlayerCameraManager:GetCameraLocation())
        return {X=v.X,Y=v.Y,Z=v.Z}
    end)
    return ok and at or nil
end
local work -- The bodies' frame work (online/mmo/bodies/frame.lua), made below.
local bodies=require('online.mmo.bodies.bodies').new({
    read=function(name) return M.link and M.link.read_file(name) end,
    write=function(name,text) return M.link~=nil and M.link.write_file(name,text) end,
    ask=ask,her=her,status=function() return M.link and M.link.status() end,
    address=U.address,valid=U.valid,log=M.log,skel=require('core.skeleton_size'),camera=camera,
    view=function()
        local bits=M.photo_state()~='0' and 1 or 0
        local ok,solo=pcall(function() return M.link and Link.solo((M.link.zone())) end)
        if ok and solo then bits=bits|2 end
        return bits
    end,
    outfit=require('online.mmo.bodies.outfit').new({rows=table_rows}),
    load=require('online.mmo.bodies.load'),
    build=require('online.mmo.bodies.build').new({find=U.find,valid=U.valid,value=U.value_of,label=U.label,
        identity=function() return U.find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform({X=0,Y=0,Z=0},
            {Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1}) end})})
M.realm=require('online.mmo.mmo').new({
    bodies=bodies.pass,bench=bodies.bench,
    ask=function(line)
        if not M.link then return false,'the shared world needs the native part' end
        return M.ask(line)()
    end,
    status=function() return M.link and M.link.status() end,
    her=her,
    map_of=U.map_of,
    place=function(eve)
        local at,rot=U.value_of(eve:K2_GetActorLocation()),U.value_of(eve:K2_GetActorRotation())
        return at.X,at.Y,at.Z,rot.Yaw
    end,
    -- The ItemTable's row names and Ids, read once a session (online/mmo/acts/items.lua): ForEachRow, then
    -- FindRow(string) for each row, closet/head/stock.lua's way; the row field Id. Raises when unread.
    item_rows=function()
        local dt,names,ids=U.find('/Game/Local/Data/ItemTable.ItemTable'),{},{}
        dt:ForEachRow(function(key) names[#names+1]=U.text(key) end)
        for _,n in ipairs(names) do
            local row=U.value_of(dt:FindRow(n))
            local id=row and math.tointeger(tonumber(U.value_of(row.Id)))
            if id then ids[n]=id end
        end
        return ids
    end,
    -- realm at's extra words: photo mode (bit 2), her bike ride (bit 3), the co-op menu open (bit 5) and the gun stance
    -- (the rifle out); the passage and interior bits wait for a source.
    at_state=function()
        local st=0
        if M.photo_state()~='0' then st=st|0x04 end
        local b=bike()
        if b and b.riding()==true then st=st|0x08 end
        if M.menu and M.menu.is_open() then st=st|0x20 end
        local g=gun()
        return st,g and g.out()==true and 1 or 0
    end,
    shot=function() return work.take_shot() end,
    tell=M.tell,log=M.log})
work=require('online.mmo.bodies.frame').new({tagged=bodies.tagged,camera=camera,
    gunshot=function() local f=gunshot(); if f then return f() end end})
M.realm_frame=work.tick
-- The Online page's SBO name block (main/input.lua lists it).
function M.name_block(w) return M.realm.name_block(w) end
return require('online.mmo.commands').new({realm=M.realm})
end,
}
