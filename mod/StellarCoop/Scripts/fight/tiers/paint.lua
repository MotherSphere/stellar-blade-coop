-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copies Survival Protocol's tier tint (SurvivalProtocol ue4ss_RoguelikeMode/Scripts/main.lua lua491: TIERS colours,
-- BASE_TINT/GLOW_*, BASE_TINT_BOOST, hasBaseTint and applyTier's tint block). Schizo allowed the copy; it falls under
-- the SBO License.
-- fight/tiers/paint.lua: the colours of world tiers' raised enemies, ticked every 250 ms by tiers.lua on the game
-- thread (main/pass.lua's loop). The native part finds each kept actor's ASBCharacter on the game thread and lists its
-- address in the status line's tc= (native/src/fight/tiers/tiers_game.inc). This file matches those addresses against
-- the SBCharacter actors of EVE's world (core/unreal.lua's actors_of, one scan a second at most) and colours them as SP
-- does: tier n gets SP's TIERS[n] colour, a boss its tier's. A class with a body tint gets the tint x 1.8 and the glow
-- colour; any other class the glow colour at glow power 4. SB makes each slot a MaterialInstanceDynamic on the first
-- call. The slot materials are saved before the first paint: off, faulted or stop() (coop off) set them back at once,
-- an actor that left the list gets them back 8 s later (its death dissolve done; SB pools bodies). Held and a status
-- with no tiers state (a refused read) make no call. UE4SS gives a new object for each property read, so a mesh is
-- known by its address.
-- The game's parts, read in Ghidra (SB-Win64-Shipping.exe, build 26123051):
--   ACharacter.Mesh: property params 0x14651b540 (name 0x145bd1ca0 "Mesh", an object property at +0x328, class
--     SkeletalMeshComponent through 0x140edc3b0 -> 0x144923a70), in ACharacter's property list 0x14651b920.
--   UMeshComponent.SetVectorParameterValueOnMaterials(FName, FVector): native entry 0x1465e6cd0, exec 0x144888f10,
--     body 0x1440df990: a slot that is not a MaterialInstanceDynamic gets one (vtable +0x5a0), then the value.
--   UMeshComponent.SetScalarParameterValueOnMaterials(FName, float): native entry 0x1465e6cc0, exec 0x144889080, body
--     0x1440df740, the same walk.
--   UPrimitiveComponent.GetNumMaterials: native entry 0x14662af80. GetMaterial(int32): native entry 0x14662af60.
--     SetMaterial(int32, Material): native entry 0x14662b380.
-- The parameter names and the classes with a body tint are SP's, from the game's material data.
local Paint={
    COLOURS={{0.10,1.00,0.15},{0.10,0.35,1.00},{1.00,0.05,0.05}}, -- tiers 1-3 (SP's green, blue, red); bosses alike
    PER_PASS=4,       -- paints a pass; also slot-0 checks a pass
    SCAN=1,           -- seconds between two actor scans
    RESTORE_AFTER=8,  -- seconds after an actor left the list
    SLOW_MS=8,        -- a pass slower than this is logged, once a minute at most
}
local BASE_TINT,GLOW_COLOR,GLOW_PARAM,GLOW_POWER='Base Color Tint','EmissiveColor','EmissivePower',4.0
local BASE_TINT_BOOST=1.8
local HAS_BASE_TINT={
    CH_M_NA_03_BP_C=true,CH_M_NA_03_Var01_BP_C=true,CH_M_NA_03_Var02_BP_C=true,CH_M_NA_07_02_Blueprint_C=true,
    CH_M_NA_09_Blueprint_C=true,CH_M_NA_29_Blueprint_C=true,CH_M_NA_29_Var1_Blueprint_C=true,
    CH_M_NA_43_Blueprint_C=true}

-- o: {U=core.unreal, ctx() a world context (EVE's pawn) or nil, clock() seconds, log(m)}.
function Paint.new(o)
    local U=o.U
    local self={}
    local records={} -- by address: {actor, mesh, mesh_at, saved (slot materials from 0), count, tier, mid, left_at}
    local found={}   -- by address: actors of the last scan still to paint
    local failed={}  -- by address: an engine call raised; no retry until it leaves the list
    local said={}    -- classes whose error was logged
    local shown={}   -- classes whose first colour was logged
    local next_scan,cursor,slow_at,miss_at=-math.huge,0,-math.huge,-math.huge

    local function class_of(actor)
        local ok,name=pcall(function() return actor:GetClass():GetFName():ToString() end)
        return ok and name or '?'
    end
    local function forget(address)
        records[address],found[address]=nil,nil
    end
    local function restore(address,r)
        -- The mesh too: streaming may have dropped it (a call on a freed component is not caught by pcall).
        if U.valid(r.actor) and U.valid(r.mesh) then
            for i=0,r.count-1 do pcall(function() r.mesh:SetMaterial(i,r.saved[i]) end) end
        end
        forget(address)
    end
    local function restore_all()
        for address,r in pairs(records) do restore(address,r) end
        found,failed={},{}
    end
    -- SP's tint block on one actor; the slot materials saved first when there is no record yet.
    local function paint(address,actor,mark)
        local colour=Paint.COLOURS[mark.tier]
        if not colour then return end
        local ok,e=pcall(function()
            local mesh=assert(U.valid(actor.Mesh),'no mesh')
            local mesh_at=U.address(mesh)
            local r=records[address]
            -- Another mesh (streaming made it again): its own materials are the ones to give back.
            if r and r.mesh_at~=mesh_at then r=nil end
            if not r then
                local saved,count={},mesh:GetNumMaterials()
                for i=0,count-1 do saved[i]=U.valid(mesh:GetMaterial(i)) end
                r={actor=actor,saved=saved,count=count,mesh_at=mesh_at}
                records[address]=r
            end
            r.mesh,r.tier=mesh,mark.tier
            local col={X=colour[1],Y=colour[2],Z=colour[3]}
            if HAS_BASE_TINT[class_of(actor)] then
                local b=BASE_TINT_BOOST
                mesh:SetVectorParameterValueOnMaterials(FName(BASE_TINT),{X=col.X*b,Y=col.Y*b,Z=col.Z*b})
                mesh:SetVectorParameterValueOnMaterials(FName(GLOW_COLOR),col)
            else
                mesh:SetVectorParameterValueOnMaterials(FName(GLOW_COLOR),col)
                mesh:SetScalarParameterValueOnMaterials(FName(GLOW_PARAM),GLOW_POWER)
            end
            local m=U.valid(mesh:GetMaterial(0))
            r.mid=m and U.address(m)
        end)
        found[address]=nil
        if ok then
            local class=class_of(actor)
            if not shown[class] then
                shown[class]=true
                o.log('world tiers: '..class..' coloured (tier '..mark.tier..')')
            end
            return
        end
        failed[address]=true
        local class=class_of(actor)
        if not said[class] then
            said[class]=true
            o.log('world tiers: '..class..' not coloured: '..tostring(e))
        end
    end
    -- The slot-0 check of one record: an actor gone is forgotten with no call; another mesh, or a slot 0 that is not
    -- our instance (SB set its own material), is painted again.
    local function check(address,mark)
        local r=records[address]
        if not U.valid(r.actor) then return forget(address) end
        if failed[address] or not mark then return end
        local ok,again=pcall(function()
            local mesh=U.valid(r.actor.Mesh)
            local m=mesh and U.valid(mesh:GetMaterial(0))
            return not mesh or U.address(mesh)~=r.mesh_at or (m and U.address(m))~=r.mid
        end)
        if ok and again then paint(address,r.actor,mark) end
    end

    local function pass(state,list)
        if state=='off' or state=='faulted' then return restore_all() end
        if state~='on' then return end -- held, or no tiers state this pass
        local now=o.clock()
        local listed={}
        for _,m in ipairs(list) do listed[m.addr]=m end
        for address in pairs(failed) do if not listed[address] then failed[address]=nil end end
        for address,r in pairs(records) do
            if listed[address] then r.left_at=nil
            elseif not r.left_at then r.left_at=now
            elseif now-r.left_at>=Paint.RESTORE_AFTER then restore(address,r) end
        end
        -- Wanted: listed, not failed, with no record or a record of another tier.
        local painted,missing=0,false
        for address,m in pairs(listed) do
            local r=records[address]
            if not failed[address] and (not r or r.tier~=m.tier) and painted<Paint.PER_PASS then
                local actor=r and U.valid(r.actor) or U.valid(found[address])
                if actor then
                    paint(address,actor,m)
                    painted=painted+1
                else
                    missing=true
                end
            end
        end
        if missing and painted<Paint.PER_PASS and now>=next_scan then
            next_scan=now+Paint.SCAN
            local ctx=o.ctx()
            local ok,actors=pcall(U.actors_of,U.find('/Script/SB.SBCharacter'),'SBCharacter',ctx)
            found={}
            local seen,matched=0,0
            for _,actor in ipairs(ok and ctx and actors or {}) do
                seen=seen+1
                local address=U.address(actor)
                local m=listed[address]
                if m and not failed[address] and not records[address] then
                    matched=matched+1
                    if painted<Paint.PER_PASS then
                        paint(address,actor,m)
                        painted=painted+1
                    else
                        found[address]=actor
                    end
                end
            end
            if matched==0 and now-miss_at>=60 then
                miss_at=now
                o.log(string.format('paint: a scan of %d SBCharacters matched none of the %d listed (%s)',seen,#list,
                    ok and (ctx and 'scanned' or 'no world') or tostring(actors)))
            end
        end
        -- Round robin over the records, PER_PASS a pass.
        local keys={}
        for address in pairs(records) do keys[#keys+1]=address end
        table.sort(keys)
        for k=1,math.min(Paint.PER_PASS,#keys) do
            local address=keys[(cursor+k-1)%#keys+1]
            if records[address] then check(address,listed[address]) end
        end
        cursor=#keys>0 and (cursor+Paint.PER_PASS)%#keys or 0
    end

    -- state: the native status word (on, held, off, faulted or nil); list: {{tier, boss, addr}} from tc=.
    function self.tick(state,list)
        local started=os.clock()
        pass(state,list or {})
        local ms=(os.clock()-started)*1000
        if ms>Paint.SLOW_MS and o.clock()-slow_at>=60 then
            slow_at=o.clock()
            o.log(string.format('paint: slow pass %.1f ms (%d actors listed)',ms,#(list or {})))
        end
    end
    -- coop off: every look back.
    function self.stop() restore_all() end
    return self
end

return Paint
