-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Lily in the world: her closet choice (coop-closet-lily.txt, closet/equip/studio.lua's lily_worn) and her own palette
-- (coop-closet-lily-colour.txt) on the world Lily's body, display only. She is the SBCharacter, never the player, whose
-- MeshInfoList body wears the costume SB gives her (SBBlueprintLibrary.GetEquipLilyMeshAssetPath). Her own
-- closet/dress.lua dresses that body (no added parts, no head, no file). SB dresses her again on an equip and on each
-- spawn: a body that wears another costume than ours drops our state with no engine call and is dressed again with
-- SB's new costume as her own. A map change frees her: she is found again. The search is never periodic (each walk
-- lists every SBCharacter: a hitch): a map load (a new player), a new choice or palette, or SB's equip of her costume
-- (seek, from closet/equip/page.lua) starts at most TRIES walks, the first at once, then backing off from FIND s (she
-- may spawn after the map). Then no walk until the next such event. The first walk's cost is logged once. Nothing is
-- walked while she has no choice and her palette is empty. Each walk with no Lily logs every candidate once a map
-- (its CharacterDataId and body mesh) for the next research pass.
-- Facts (Ghidra, SB-Win64-Shipping.exe build 26123051, 1 Dec 2026; world-facts.md):
--   SBBlueprintLibrary (/Script/SB, FUN_14266d070) native entry 0x145d68840 {name 0x145d619b8
--     "GetEquipLilyMeshAssetPath", exec 0x14265cc00}: no parameter, returns FUN_142331650's FString: the worn
--     ESBEquipType 15 (Lily) row's mesh path (row+0x30), else config Lily_EquipmentCostumeDefault (LilyCostume_001).
--   SB dresses Lily through ASBCharacter::SetMeshInfo (FUN_1420c0ba0, log string 0x145c6ec10): her slot records are
--     character+0x1fa8, the reflected MeshInfoList (property params 0x145d7be90, offset 0x1fa8), stride 0x2f0, each
--     FSBMeshInfo.MeshComponent at +0x28 [pass2]. BroadcastSpawnInfo (params 0x145d7ad68, +0x335c) holds
--     CharacterDataId (UInt32 +0x4), logged only: Lily's live id is a config value the exe does not hold.
local U=require('core.unreal')
local Dress=require('closet.dress')
local Tints=require('closet.tints')
local Stock=require('closet.head.stock')
local LilyWorld={FIND=2,TRIES=4} -- s: the first wait between two walks; the walks after one event.
LilyWorld.LIB='/Script/SB.Default__SBBlueprintLibrary' -- GetEquipLilyMeshAssetPath's class default object.
LilyWorld.CLASS='/Script/SB.SBCharacter'
LilyWorld.CANDIDATES=16 -- Candidates logged at most per map.
-- Perf round 9 (run23: lily world 0.3 KB a pass idle): s between two reads of her name, body mesh and parts while her
-- choice, look, palette and options stay the same. SB dressing her again is seen within it.
LilyWorld.READ=0.1

-- A path's package ('/Game/X/Y.Y' and "SkeletalMesh'/Game/X/Y.Y'" -> '/Game/X/Y'), nil for none.
local function package_of(p)
    p=Stock.plain(p)
    return p and (p:gsub('%.[^./]*$','')) or nil
end
local function default_path()
    local ok,p=pcall(function() return U.text(U.find(LilyWorld.LIB):GetEquipLilyMeshAssetPath()) end)
    if ok then return p end
    return nil,U.why(p)
end
local function default_player()
    local ok,eve=pcall(function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end)
    return ok and eve or nil
end

-- o: {log, fits, packs, toggles, options (closet/options.lua's: painter), lily_colour (her closet/colour.lua: painter,
-- words), worn=fn -> her closet fit or nil, clock, and for tests player, lily_path, characters}.
function LilyWorld.new(o)
    local log=o.log
    local clock=o.clock or os.clock
    local player=o.player or default_player
    local lily_path=o.lily_path or default_path
    local characters=o.characters or function(eve)
        return (U.actors_of(U.find(LilyWorld.CLASS),'SBCharacter',eve))
    end
    local tints=Tints.new({log=log,fits=o.fits,label='lily world stock'})
    local paint_options,answers=o.options.painter()
    local paint=o.lily_colour.painter(answers)
    local actor,named,comp=nil,nil,nil -- The world Lily, her full name and her body component.
    local find_at,check_at,wait=-math.huge,-math.huge,LilyWorld.FIND
    local seek=nil -- The player's address, choice and palette the walks back off for.
    local tries=0 -- Walks left for this seek.
    local timed=false -- The cost of a walk was logged.
    local on=nil -- The fit her dress wears now (nil: SB's own Lily).
    local painted=nil -- {key, mesh}: what her painter last covered.
    local said,listed=nil,nil -- The last 'no world Lily' why; the player's address whose map's candidates were listed.
    local dress
    local read_at=-math.huge -- Until then a tick with nothing changed (held) reads nothing.
    local held={} -- The look, palette, options and catalogue the last complete paint covered.
    local function wanted()
        local c=o.lily_colour
        return (c.wanted or c.words)()
    end
    local function rev() return o.options.revision and o.options.revision() end
    local function changes() return o.options.changes and o.options.changes() end
    local function quiet(want)
        return actor~=nil and want==on and held.applied==dress.applied() and held.words==wanted()
            and held.rev==rev() and held.changes==changes() and held.packs==o.fits.PACKS
    end
    local function live()
        local a=U.valid(actor)
        if a and U.text(a:GetFullName())==named and U.valid(comp) then return a end
    end
    local function unpaint()
        if not painted then return end
        local c=U.valid(comp)
        paint({},not (c and Tints.mesh_of(c)==painted.mesh))
        painted=nil
    end
    local function new_dress()
        dress=Dress.new({log=log,her=live,body=function() return U.valid(comp) end,watch=false,parts=false,
            fits=o.fits,packs=o.packs,toggles=o.toggles,clock=clock,paused=function() return false end,
            busy=function() return nil end,unpaint=unpaint})
        on=nil
    end
    new_dress()
    local function body_of(a)
        local c
        pcall(function()
            U.each(a.MeshInfoList,function(_,e)
                e=U.value_of(e)
                local x=e and U.valid(e.MeshComponent)
                if x and not c then c=x end
            end)
        end)
        return c
    end
    -- Every non-player SBCharacter with its id and body mesh, once a map.
    local function list(eve,chars)
        local at=eve and Tints.address(eve) or 'none'
        if listed==at then return end
        listed=at
        for i,a in ipairs(chars) do
            if i>LilyWorld.CANDIDATES then break end
            local id
            pcall(function() id=U.value_of(a.BroadcastSpawnInfo).CharacterDataId end)
            local c=body_of(a)
            log(('lily: world candidate %s id %s body %s'):format(Tints.full_name(a),tostring(id),
                tostring(c and Tints.mesh_of(c))))
        end
    end
    -- The world Lily and her body: a non-player SBCharacter with a MeshInfoList component on SB's Lily costume.
    local function find(eve)
        local me=eve and Tints.address(eve)
        local chars={}
        for _,a in ipairs(characters(eve) or {}) do
            a=U.valid(a)
            if a and Tints.address(a)~=me then chars[#chars+1]=a end
        end
        local p,why=lily_path()
        local want=package_of(p)
        if want then
            for _,a in ipairs(chars) do
                local hit
                pcall(function()
                    U.each(a.MeshInfoList,function(_,e)
                        e=U.value_of(e)
                        local x=e and U.valid(e.MeshComponent)
                        if x and not hit and package_of(Tints.mesh_of(x))==want then hit=x end
                    end)
                end)
                if hit then return a,hit end
            end
        end
        list(eve,chars)
        return nil,want and ('no SBCharacter wears '..want) or ('no Lily costume path: '..tostring(why))
    end
    local self={}
    -- Each frame: her choice on her body (or SB's own Lily), then her palette.
    function self.tick()
        local want=o.worn()
        local now=clock()
        if now<read_at and quiet(want) then return end
        read_at=-math.huge
        local a=live()
        if not a then
            if actor then actor,named,comp,painted,seek=nil,nil,nil,nil,nil; new_dress() end -- Gone with the map.
            local words=o.lily_colour.words() or ''
            if not want and words=='' then return end
            if now<check_at then return end
            check_at=now+LilyWorld.FIND
            local eve=player()
            local key=(eve and Tints.address(eve) or 'none')..'|'..tostring(want)..'|'..words
            if key~=seek then seek,wait,find_at,tries=key,LilyWorld.FIND,now,LilyWorld.TRIES end -- Walk now.
            if now<find_at or tries<=0 then return end
            tries=tries-1
            find_at=now+wait
            wait=wait*2
            local c
            local t0=os.clock()
            a,c=find(eve)
            if not timed then
                timed=true
                log(('lily: a world walk took %.1f ms'):format((os.clock()-t0)*1000))
            end
            if not a then
                if c~=said then said=c; log('lily: no world Lily: '..tostring(c)) end
                return
            end
            actor,named,comp,said=a,U.text(a:GetFullName()),c,nil
            log('lily: world Lily '..named..', body '..Tints.full_name(comp))
        end
        local m=Tints.mesh_of(comp)
        if want~=on then
            if not want then
                local plan=dress.plan()
                if plan and plan.body and m==plan.body.mesh then dress.off() else new_dress() end
                on=nil
                log("lily: world SB's own Lily back")
            else
                if not m then return end -- No costume on her yet.
                if o.packs and o.packs(true)==false then return end -- The catalogue's read at boot goes on.
                local ok,why=dress.wear({{fit=want}})
                if not ok then
                    find_at=clock()+LilyWorld.FIND
                    if said~=want then said=want; log('lily: world '..want..' not shown: '..tostring(why)) end
                    return
                end
                on,said=want,nil
                log('lily: world '..want..' on '..Tints.full_name(comp))
            end
        elseif on then
            local plan=dress.plan()
            -- SB dressed her again: ours dropped with no engine call, worn again over SB's new costume next tick.
            if m and plan and plan.body and m~=plan.body.mesh then new_dress(); return end
        end
        local parts,key,b1,b2
        if on then
            parts=dress.parts()
            if not parts then return end
            key='look '..tostring(dress.applied())
            local again=not painted or painted.key~=key
            _,b1=paint_options(parts,again)
            _,b2=paint(tints.tinted(parts,false,dress.applied(),'lily'),again)
        else
            parts=tints.stock_parts(comp,'lily')
            key='stock '..Tints.parts_key(parts)
            _,b2=paint(parts,not painted or painted.key~=key)
        end
        painted=painted or {}
        painted.key,painted.mesh=key,Tints.mesh_of(comp)
        -- A paint cut by its budget (or waiting) goes on at the next tick; a complete one rests READ s.
        if b1 or b2 then return end
        held.applied,held.words,held.rev,held.changes,held.packs=dress.applied(),wanted(),rev(),changes(),o.fits.PACKS
        read_at=now+LilyWorld.READ
    end
    -- SB equipped a Lily costume (closet/equip/page.lua): the walks start again at the next tick.
    function self.seek() seek=nil end
    -- coop off: her palette and SB's own Lily back while she lives, then nothing kept.
    function self.stop()
        if live() then
            unpaint()
            dress.stop()
        end
        actor,named,comp,painted=nil,nil,nil,nil
        new_dress()
    end
    return self
end

return LilyWorld
