-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A comrade in the world (Lily, Adam, the Drone: closet/equip/comrades.lua's kinds): its closet choice
-- (coop-closet-<kind>.txt, closet/equip/studio.lua's comrade_worn) and its own palette (coop-closet-<kind>-colour.txt)
-- on the world comrade's body, display only. It is an SBCharacter, never the player, whose MeshInfoList body wears
-- one of its costumes: for Lily the one SB gives her (SBBlueprintLibrary.GetEquipLilyMeshAssetPath); for Adam and the
-- Drone (the exe has no such call for them) any costume SB was seen putting on its body component on the Equipment
-- page's studio (learn, from closet/equip/studio.lua; kept in coop-closet-<kind>-world.txt so a new session finds
-- it before the page opens). Its own closet/dress.lua dresses that body (no added parts, no head, no file). SB
-- dresses it again on an equip and on each spawn: a body that wears another costume than ours drops our state with no
-- engine call and is dressed again with SB's new costume as its own. A map change frees it: it is found again. The
-- search is never periodic (each walk lists every SBCharacter: a hitch; the comrades of one pass share one list,
-- ComradeWorld.characters): a map load (a new player), a new choice or palette, a costume learnt, or SB's equip of
-- its costume (seek, from closet/equip/page.lua) starts at most TRIES walks, the first at once, then backing off from
-- FIND s (it may spawn after the map). Then no walk until the next such event. The first walk's cost is logged once.
-- Nothing is walked while it has no choice and its palette is empty, nor while Adam or the Drone has no costume
-- learnt. Each walk with no comrade logs every candidate once a map (its CharacterDataId and body mesh) for the next
-- research pass. Logged as '<kind>: ...'.
-- Facts (Ghidra, SB-Win64-Shipping.exe build 26123051, 1 Dec 2026; world-facts.md):
--   SBBlueprintLibrary (/Script/SB, FUN_14266d070) native entry 0x145d68840 {name 0x145d619b8
--     "GetEquipLilyMeshAssetPath", exec 0x14265cc00}: no parameter, returns FUN_142331650's FString: the worn
--     ESBEquipType 15 (Lily) row's mesh path (row+0x30), else config Lily_EquipmentCostumeDefault (LilyCostume_001).
--     No string 'GetEquipAdam' or 'GetEquipDrone' in the exe (search_strings, 2 Dec 2026): Adam's and the Drone's
--     costumes are read live off the studio instead.
--   SB dresses Lily through ASBCharacter::SetMeshInfo (FUN_1420c0ba0, log string 0x145c6ec10): her slot records are
--     character+0x1fa8, the reflected MeshInfoList (property params 0x145d7be90, offset 0x1fa8), stride 0x2f0, each
--     FSBMeshInfo.MeshComponent at +0x28 [pass2]. BroadcastSpawnInfo (params 0x145d7ad68, +0x335c) holds
--     CharacterDataId (UInt32 +0x4), logged only: Lily's live id is a config value the exe does not hold.
local U=require('core.unreal')
local Dress=require('closet.dress')
local Tints=require('closet.tints')
local Stock=require('closet.head.stock')
local Comrades=require('closet.equip.comrades')
local ComradeWorld={FIND=2,TRIES=4} -- s: the first wait between two walks; the walks after one event.
ComradeWorld.LIB='/Script/SB.Default__SBBlueprintLibrary' -- GetEquipLilyMeshAssetPath's class default object.
ComradeWorld.CLASS='/Script/SB.SBCharacter'
ComradeWorld.CANDIDATES=16 -- Candidates logged at most per map.
-- Perf round 9 (run23: lily world 0.3 KB a pass idle): s between two reads of its name, body mesh and parts while its
-- choice, look, palette and options stay the same. SB dressing it again is seen within it.
-- Perf round 11 (run31: lily, adam and drone world 0.3 KB a pass each, in gameplay and in the menu): 1 s, not 0.1 s.
-- SB's equip of its costume (seek) reads at the next tick.
ComradeWorld.READ=1
-- Perf round 10 (run30: 0.3 KB a pass each): s its full name is trusted while its address stays the same.
ComradeWorld.NAMED=1
-- shortcut: costumes learnt at most per comrade (Adam has a handful); later ones are not kept. Raise it if one is missed.
ComradeWorld.COSTUMES=16
-- Perf round 18 (run35d 16:29:36: 'lily world 72.0, adam world 25.0, drone world 6.0' in one 105 ms pass): s of
-- candidates read in a pass. A walk reads at least one, then more while under it; the rest at the next passes.
ComradeWorld.BUDGET=0.002
-- Perf round 19 (run36a 18:16:56.79: 'restore 6.0, lily world 16.0' in a 22 ms pass, the wear and its paint in one
-- tick): the wear waits for a pass with room (o.room: closet/wiring.lua's, ROOM_WAIT passes at most), its paint comes at
-- the next pass.
ComradeWorld.ROOM_WAIT=30

-- A path's package ('/Game/X/Y.Y' and "SkeletalMesh'/Game/X/Y.Y'" -> '/Game/X/Y'), nil for none.
local function package_of(p)
    p=Stock.plain(p)
    return p and (p:gsub('%.[^./]*$','')) or nil
end
local function lily_path()
    local ok,p=pcall(function() return U.text(U.find(ComradeWorld.LIB):GetEquipLilyMeshAssetPath()) end)
    if ok then return p end
    return nil,U.why(p)
end
local function default_player()
    local ok,eve=pcall(function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end)
    return ok and eve or nil
end

-- Every SBCharacter, walked once a pass (pass: fn -> the closet pass number, nil outside a pass: walked each call),
-- so the comrades that search in the same pass share one walk.
function ComradeWorld.characters(pass)
    local at,list=nil,nil
    return function(eve)
        local n=pass and pass()
        if n==nil or n~=at then
            list=(U.actors_of(U.find(ComradeWorld.CLASS),'SBCharacter',eve))
            at=n
        end
        return list
    end
end
-- Perf round 18: one comrade's search a pass. turn(kind) is true for the first kind that asks in a pass (pass as
-- characters') and for that kind again in it. Another kind waits for a later pass. Outside a pass: always true.
function ComradeWorld.turns(pass)
    local at,who=nil,nil
    return function(kind)
        local n=pass and pass()
        if n==nil then return true end
        if n~=at then at,who=n,kind end
        return who==kind
    end
end
-- The candidates of a map are listed once for every comrade (each one's walk meets the same SBCharacters): the
-- player's address they were listed for.
ComradeWorld.listed=nil

-- o: {kind ('lily' default), log, fits, packs, toggles, options (closet/options.lua's: painter), colour (its own
-- closet/colour.lua: painter, words), worn=fn -> its closet fit or nil, store (Adam's and
-- the Drone's learnt costumes, one line), characters (default: a walk each call), clock, and for tests player and path
-- (fn -> its costume's mesh path or nil and why; default for Lily: GetEquipLilyMeshAssetPath, none for the others:
-- the costumes learnt)}.
function ComradeWorld.new(o)
    local log=o.log
    local kind=o.kind or 'lily'
    local name=Comrades[kind].name
    local clock=o.clock or os.clock
    local player=o.player or default_player
    local path=o.path or (kind=='lily' and lily_path) or nil
    local colour=o.colour
    local characters=o.characters or ComradeWorld.characters()
    local tints=Tints.new({log=log,fits=o.fits,label=kind..' world stock'})
    local paint_options,answers=o.options.painter()
    local paint=colour.painter(answers)
    local actor,named,comp=nil,nil,nil -- The world comrade, its full name and its body component.
    local find_at,check_at,wait=-math.huge,-math.huge,ComradeWorld.FIND
    local seek=nil -- The player's address, choice and palette the walks back off for.
    local tries=0 -- Walks left for this seek.
    local timed=false -- The cost of a walk was logged.
    local on=nil -- The fit its dress wears now (nil: SB's own look).
    -- Perf round 14 (run33: 'lily world 117 ms' at the first world pass after a load, its wear's loads 106 ms): the
    -- fit's meshes asked async first (o.preload, closet/wiring.lua's restore route); pre: {fit, step}, step true once
    -- it ended or no route ran.
    local pre,pre_said=nil,false
    local painted=nil -- {key, mesh}: what its painter last covered.
    local said=nil -- The last 'no world comrade' why.
    local dress
    -- Rank 6 of the hide-option map: the toggles of the worn fit (closet/options.lua's toggles()[fit], copied) at its
    -- wear or last reshow. A change shows its sections again on the mesh worn, with no wear.
    local shown_toggles=nil
    local function toggles_of(fit)
        local map=o.toggles and o.toggles()
        return map and map[fit]
    end
    local read_at=-math.huge -- Until then a tick with nothing changed (held) reads nothing.
    local rested=false -- Its first rest was logged.
    local room_waits,split_said=0,false -- Perf round 19: passes its wear waited for room; its line said.
    local held={} -- The look, palette, options and catalogue the last complete paint covered.
    local learnt,learnt_set={},{} -- Adam's and the Drone's costume packages seen on the studio, in order.
    local function add(p)
        p=package_of(p)
        if not p or learnt_set[p] or #learnt>=ComradeWorld.COSTUMES then return nil end
        learnt_set[p]=true
        learnt[#learnt+1]=p
        return p
    end
    if not path and o.store and o.store.load then for p in (o.store.load() or ''):gmatch('%S+') do add(p) end end
    local function wanted()
        return (colour.wanted or colour.words)()
    end
    local function rev() return o.options.revision and o.options.revision() end
    local function changes() return o.options.changes and o.options.changes() end
    local function quiet(want)
        return actor~=nil and want==on and held.applied==dress.applied() and held.words==wanted()
            and held.rev==rev() and held.changes==changes() and held.packs==o.fits.PACKS
    end
    local at,named_until=nil,-math.huge -- The comrade's address and until when its name holds by that address alone.
    local function live()
        local a=U.valid(actor)
        if not a then return nil end
        local now=clock()
        if not (now<named_until and Tints.address(a)==at) then
            if U.text(a:GetFullName())~=named then return nil end
            at,named_until=Tints.address(a),now+ComradeWorld.NAMED
        end
        if U.valid(comp) then return a end
    end
    local function unpaint()
        if not painted then return end
        local c=U.valid(comp)
        paint({},not (c and Tints.mesh_of(c)==painted.mesh))
        painted=nil
    end
    local function new_dress()
        dress=Dress.new({log=log,her=live,body=function() return U.valid(comp) end,watch=false,parts=false,
            character=Comrades[kind].id,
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
    -- The non-player SBCharacters a walk met (its first CANDIDATES), each with its id and body mesh, once a map for
    -- every comrade (ComradeWorld.listed: the player's address).
    local function list(me,met)
        if ComradeWorld.listed==(me or 'none') then return end
        ComradeWorld.listed=me or 'none'
        for _,a in ipairs(met) do
            local id
            pcall(function() id=U.value_of(a.BroadcastSpawnInfo).CharacterDataId end)
            local c=body_of(a)
            log(('%s: world candidate %s id %s body %s'):format(kind,Tints.full_name(a),tostring(id),
                tostring(c and Tints.mesh_of(c))))
        end
    end
    -- The costume packages it may wear: Lily's from SB, else the learnt ones. nil and why for none.
    local function costumes()
        if not path then
            if learnt[1] then return learnt end
            return nil,'no '..name..' costume seen on the studio yet'
        end
        local p,why=path()
        local want=package_of(p)
        if want then return {want} end
        return nil,'no '..name..' costume path: '..tostring(why)
    end
    -- The world comrade and its body: a non-player SBCharacter with a MeshInfoList component on one of its costumes.
    -- Perf round 18 (run35d: 'lily world 72.0' in one pass): the walk in steps, ComradeWorld.BUDGET s of candidates a
    -- pass (at least one), over the list its first step took. false while it goes on; else the comrade and its body,
    -- or nil and why; then the s its steps took. A new player (a map change) starts it again.
    local walk=nil -- {chars, i, set, wants, why, me, t}: the walk going on.
    local hit,set_of=nil,nil -- The MeshInfoList scan's answer and wanted packages (one closure for every candidate).
    local function scan(_,e)
        e=U.value_of(e)
        local x=e and U.valid(e.MeshComponent)
        if x and not hit and set_of[package_of(Tints.mesh_of(x))] then hit=x end
    end
    local function hits(a) U.each(a.MeshInfoList,scan) end
    local function find(eve)
        local me=eve and Tints.address(eve)
        if walk and walk.me~=me then walk=nil end
        if not walk then
            local wants,why=costumes()
            if not wants and not path then return nil,why,0 end -- Nothing learnt: no walk.
            local set=nil
            if wants then set={}; for _,p in ipairs(wants) do set[p]=true end end
            -- met: the candidates kept for list, only while this map's are not listed yet.
            walk={chars=characters(eve) or {},i=1,set=set,wants=wants,why=why,me=me,t=0,
                met=ComradeWorld.listed~=(me or 'none') and {} or nil}
        end
        local w,t0,n=walk,os.clock(),0
        while true do
            local a=w.chars[w.i]
            if a==nil or not (w.set or w.met) then break end -- No costume to seek and the candidates listed.
            if n>0 and os.clock()-t0>=ComradeWorld.BUDGET then w.t=w.t+os.clock()-t0; return false end
            w.i=w.i+1
            a=U.valid(a)
            if a and Tints.address(a)~=me then
                n=n+1
                if w.met and #w.met<ComradeWorld.CANDIDATES then w.met[#w.met+1]=a end
                if w.set then
                    hit,set_of=nil,w.set
                    pcall(hits,a)
                    local c=hit
                    hit,set_of=nil,nil
                    if c then walk=nil; return a,c,w.t+os.clock()-t0 end
                end
            end
        end
        walk=nil
        if w.met then list(me,w.met) end
        return nil,w.wants and ('no SBCharacter wears '..table.concat(w.wants,' or ')) or w.why,w.t+os.clock()-t0
    end
    local self={}
    -- Each frame: its choice on its body (or SB's own look), then its palette.
    function self.tick()
        local want=o.worn()
        local now=clock()
        if now<read_at and quiet(want) then return end
        read_at=-math.huge
        local a=live()
        if not a then
            if actor then -- Gone with the map.
                actor,named,comp,painted,seek=nil,nil,nil,nil,nil
                new_dress()
                -- Perf round 14 (review of 63d0962f): the next map's comrade asks her outfit async again (a map
                -- change can unload it). One line a Lua load.
                if pre then
                    pre=nil
                    if not pre_said then
                        pre_said=true
                        log(kind..": the world comrade's preload dropped with her (perf round 14)")
                    end
                end
            end
            local words=wanted() or '' -- The kept words: no rebuild each frame while no comrade is found.
            if not want and words=='' then return end
            -- Perf round 18 (run35a: 'lily: a world walk took 17.0 ms' on the title): no walk outside a world.
            if o.world and not o.world() then walk=nil; return end
            if not walk then
                if now<check_at then return end
                check_at=now+ComradeWorld.FIND
                local eve=player()
                local key=(eve and Tints.address(eve) or 'none')..'|'..tostring(want)..'|'..words
                if key~=seek then seek,wait,find_at,tries=key,ComradeWorld.FIND,now,ComradeWorld.TRIES end -- Walk now.
                if now<find_at or tries<=0 then return end
            end
            -- Perf round 18: one comrade's walk a pass (ComradeWorld.turns); another one waits for a later pass.
            if o.turn and not o.turn(kind) then return end
            if not walk then
                tries=tries-1
                find_at=now+wait
                wait=wait*2
            end
            local c,took
            a,c,took=find(player())
            if a==false then return end -- The walk goes on at the next pass.
            if not timed and (a or path or learnt[1]) then
                timed=true
                log(('%s: a world walk took %.1f ms of candidates, in steps of %.1f ms a pass (perf round 18)')
                    :format(kind,(took or 0)*1000,ComradeWorld.BUDGET*1000))
            end
            if not a then
                if c~=said then said=c; log(kind..': no world '..name..': '..tostring(c)) end
                return
            end
            actor,named,comp,said=a,U.text(a:GetFullName()),c,nil
            named_until=-math.huge
            log(kind..': world '..name..' '..named..', body '..Tints.full_name(comp))
        end
        local m=Tints.mesh_of(comp)
        if want~=on then
            if not want then
                local plan=dress.plan()
                if plan and plan.body and m==plan.body.mesh then dress.off() else new_dress() end
                on=nil
                log(kind..": world SB's own "..name..' back')
            else
                if not m then return end -- No costume on it yet.
                if o.packs and o.packs(true)==false then return end -- The catalogue's read at boot goes on.
                if o.preload and not (pre and pre.fit==want and pre.step==true) then
                    if not (pre and pre.fit==want) then
                        local f=o.fits and o.fits.get(want)
                        local fm=f and f.Mesh
                        -- Review of 63d0962f: the skeleton Dress.SKELETONS puts on her mesh too, as the restore's.
                        local fine,step=pcall(o.preload,{fm,fm and Dress.SKELETONS[fm]})
                        pre={fit=want,step=fine and step or true}
                        if type(pre.step)=='function' then
                            log(kind..': world '..want..' asked async before it is worn (perf round 14)')
                        end
                    end
                    if type(pre.step)=='function' then
                        local fine,ended=pcall(pre.step)
                        if fine and not ended then return end
                        pre.step=true
                        return -- Worn at the next pass: the preload's last step and the wear in a pass each.
                    end
                end
                if o.room and not o.room() and room_waits<ComradeWorld.ROOM_WAIT then
                    room_waits=room_waits+1
                    return
                end
                room_waits=0
                local ok,why=dress.wear({{fit=want}})
                if not ok then
                    find_at=clock()+ComradeWorld.FIND
                    if said~=want then said=want; log(kind..': world '..want..' not shown: '..tostring(why)) end
                    return
                end
                on,said,shown_toggles=want,nil,Dress.copy_toggles(toggles_of(want))
                log(kind..': world '..want..' on '..Tints.full_name(comp))
                if not split_said then
                    split_said=true
                    log(kind..': world wear in a pass with room, its paint at the next pass (perf round 19)')
                end
                return
            end
        elseif on then
            local plan=dress.plan()
            -- SB dressed it again: ours dropped with no engine call, worn again over SB's new costume next tick.
            if m and plan and plan.body and m~=plan.body.mesh then new_dress(); return end
            local now=toggles_of(on)
            if not Dress.same_toggles(now,shown_toggles) and dress.reshow() then shown_toggles=Dress.copy_toggles(now) end
        end
        local parts,key,b1,b2
        if on then
            parts=dress.parts()
            if not parts then return end
            key='look '..tostring(dress.applied())
            local again=not painted or painted.key~=key
            _,b1=paint_options(parts,again)
            _,b2=paint(tints.tinted(parts,false,dress.applied(),kind),again)
        else
            parts=tints.stock_parts(comp,kind)
            key='stock '..Tints.parts_key(parts)
            _,b2=paint(parts,not painted or painted.key~=key)
        end
        painted=painted or {}
        painted.key,painted.mesh=key,Tints.mesh_of(comp)
        -- A paint cut by its budget (or waiting) goes on at the next tick; a complete one rests READ s.
        if b1 or b2 then return end
        held.applied,held.words,held.rev,held.changes,held.packs=dress.applied(),wanted(),rev(),changes(),o.fits.PACKS
        read_at=now+ComradeWorld.READ
        if not rested then
            rested=true
            log(('%s: world look rests %.1f s between reads (perf round 11)'):format(kind,ComradeWorld.READ))
        end
    end
    -- SB equipped one of its costumes (closet/equip/page.lua): the walks start again at the next tick.
    function self.seek() seek,read_at=nil,-math.huge end
    -- SB's own costume seen on its studio body (closet/equip/studio.lua; Adam and the Drone only): a new one is kept in
    -- its file and the walks start again.
    function self.learn(mesh)
        if path then return end
        local p=add(mesh)
        if not p then return end
        if o.store and o.store.save then
            local saved,why=o.store.save(table.concat(learnt,' '))
            if saved==false then log(kind..': world costumes not written: '..tostring(why)) end
        end
        log(kind..': costume '..p..' seen on the studio, sought in the world')
        seek=nil
    end
    -- coop off: its palette and SB's own look back while it lives, then nothing kept.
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

return ComradeWorld
