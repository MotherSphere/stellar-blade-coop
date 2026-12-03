-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's studio EVE: the pause menu's studio actor (BP_Studio_GameMenu_C) dressed with the closet's
-- choices, display only. It holds its own closet/dress.lua and closet/head/wear.lua built on the studio: its body
-- MeshBody and its head components by their studio names. No file is kept, no watchdog runs (watch=false) and no
-- added mesh is made until the PARTS pick (parts). SB dresses the studio again when the list cursor moves (probe log
-- 2026-11-29: CH_P_EVE_09 back on Mesh_Body 2 s after a swap): each tick compares every component the plan set with its
-- planned mesh and puts the look on again on any difference. It then paints through its own options, colour and shape
-- painters (made once), never through the layers' ticks, which serve the real EVE.
-- The studio is kept with its full name and asked U.valid plus GetFullName before each use: SB may free it with the
-- level, and another object may sit at a freed one's address. A missing studio is said once until one is found.
-- Facts:
--   BP_Studio_GameMenu_C, one actor, StudioTag 'GameMenu' [V P3 log:4]; StudioTag is an FName at +0x3b0 [V pass2].
--   MeshBody (+0x358) is the default subobject Mesh_Body [V pass2]; its own mesh CH_P_EVE_29 [V P3 log:24].
--   The head components Mesh_Face_Jali, Mesh_Frindge (socket Bip001-Head), Mesh_Ponytail, Mesh_Acc1; no short
--   ponytail component [V P3 log:26-34, 104-125].
-- tests/lua/closet/equip/studio_test.lua covers it over fakes.
local U=require('core.unreal')
local Dress=require('closet.dress')
local Fits=require('closet.fits')
local Head=require('closet.head.wear')
local Made=require('closet.head.made')
local Tints=require('closet.tints')
local Comrades=require('closet.equip.comrades')
local Debug=require('closet.debug')
local Pace=require('closet.pace')
local Studio={FIND=1} -- s between two walks for the studio while none is found (FindAllOf walks every object).
-- Perf round: a tick whose quiet signature (Studio.quiet) is unchanged does nothing; a full tick still runs RECHECK s
-- after a change, then at spans that double (RECHECK_MAX) (SB may set a material on a component whose mesh stayed: no
-- signature sees that).
Studio.RECHECK=1
-- Perf round 13 (run32: studio 0.2 KB a pass idle on the top screen, 0.3-0.4 on an idle list): a RECHECK that found the
-- studio as it was doubles the span to the next one, up to RECHECK_MAX s; any change starts again at RECHECK. The
-- painters skip a paint whose key stayed (closet/colour.lua, options.lua, shape.lua) and the quiet values hold the
-- full tick's other inputs: a recheck of a still studio paints nothing new.
Studio.RECHECK_MAX=8
-- Perf round 3 (run17: studio 30-60 ms on a new look): a new look's painters run one a tick (options, then colour,
-- then shape), each later tick going on with the ones before; false: all three in one tick (tests of the result).
Studio.SPLIT=true
-- Perf round 5 (run19: studio 2.4 KB of garbage a pass idle): s between two full-name checks of the kept studio inside
-- closet passes (its address and IsValid each pass), as closet/equip/buttons.lua's Buttons.NAMED.
Studio.NAMED=0.25
-- Perf round 9: s between two reads of the watched meshes (SB's re-dress of Mesh_Body seen within it while a look of
-- ours shows; another component within one turn of FIELDS reads).
Studio.HOT=0.05
-- Perf round 6 (run20: studio 111 ms in the pass after the Hair Salon closed, the cause not in the log): a tick that
-- took Studio.SLOW s or more says its parts (the studio read, the values read, what it ran).
Studio.SLOW=0.016
-- Perf round 6 (run20: warm 69-70 ms, one synchronous LoadAsset of a whole package in a frame): the rested row's
-- assets are asked through SB's async UKismetSystemLibrary::LoadAsset (Ghidra 26123051: exec 0x14482ba40
-- SBO_Kismet_execLoadAsset; its action's base ctor 0x1442bfcb0 SBO_LoadAssetActionBase_Ctor calls RequestAsyncLoad
-- FUN_1445c5440 and keeps the handle at +0x108/+0x110, so the load starts inside the call), then polled each frame
-- until each path is in with no AsyncLoading or RF_NeedLoad flag (StaticFindObject passes internal flags 0, fact
-- 0x142b95a87: a bare find can give an object still loading). The action is added with the studio as its callback
-- target; a paused world skips ProcessLatentActions(nullptr) (SBO_World_Tick 0x1442d9fb8), so the action and its
-- handle may stay until the game runs again (the load itself was asked in the ctor). Not read: whether package streaming
-- runs while the game is paused. A call that raises (UE4SS cannot pass the delegate or the latent info), a load not in
-- after ASYNC_WAIT s or no flag table: the one-load-a-frame warm below. false: that warm only.
Studio.ASYNC=true
Studio.ASYNC_WAIT=1.0
-- Round 21 (run37c 19:21:55-57: two textures of AiK_CH48_8866 the game does not have, then 'warm 59.0', 'warm 54.0'
-- and options ticks of 112 and 110 ms, each a synchronous load on the game thread): a path asked async is never loaded
-- on the game thread after its ask. The engine's route, read in Ghidra on build 26123051 (2 Dec 2026):
--   SBO_Streamable_StreamInternal 0x1445c4fc0 asks SBO_LoadPackageAsync 0x1429c3970 for a path not in memory. The
--   loader (SBO_InitAsyncThread 0x1429c3690: the zen loader while the IoDispatcher 0x146f91dd0 is set) looks the
--   package up in its package store in SBO_Zen_LoadPackage 0x1429bfbd0: a package it does not have gets no request and
--   no package object; its callback is queued (+0xb8) and SBO_Zen_ProcessLoadedPackagesFromGameThread 0x1429bb900
--   runs it at the next game-thread loading pass with no package and result Failed. SBO_Streamable_AsyncLoadCallback
--   0x1445c3960 then finds nothing in memory, completes the handle (SBO_StreamableHandle_CompleteLoad 0x1445c2af0:
--   +0x10) and marks the path failed. SBO_LoadAssetAction_UpdateOperation 0x1442bff40 ends the action on that handle
--   and SBO_LoadAssetAction_OnLoaded 0x1442c0010 answers FSoftObjectPath::ResolveObject: a find of the path, the
--   same find Studio.object makes. So such a path's async load ends without its object at once.
-- The closet cannot see the action's end (no callback is bound; a paused world skips it). It reads the find: a path
-- in memory waits until it is loaded through (the loader ends a package it took). Review of round 21: that is no proof
-- the game lacks a path. SBO_Zen_LoadPackage only queues a package it has (a 0x40 request at +0x48, no package object
-- in that call), so one behind other loads (fast row browsing, the stock preload at a world entry, a slow disk) has no
-- object and no package either. Studio.late below: a path not in memory after ASYNC_WAIT s whose package is not in
-- memory either, or whose package is in with no object after SLOW_WAIT s, goes to Dress.LATE. A later find brings it
-- back (Dress.resolve, the route's find); nothing loads it on the game thread.
Studio.SLOW_WAIT=5.0
-- Whether p, asked async took s ago, is not in after its wait (find: a lookup with no load). Kept in Dress.LATE then.
-- A path already there and not in memory answers true at once: asked again, it is not waited for.
function Studio.late(p,took,find)
    local known=Dress.LATE[p]
    if not known and took<Studio.ASYNC_WAIT or find(p) then return false end
    if not known and took<Studio.SLOW_WAIT and find(p:match('^[^.]+')) then return false end
    Dress.late(p,took)
    return true
end
local KISMET='/Script/Engine.Default__KismetSystemLibrary'
-- One async load of path asked with the studio actor as world context and callback target (UFunction params
-- WorldContextObject, Asset, OnLoaded, LatentInfo). Raises when UE4SS cannot make the call.
function Studio.load_async(path,actor,uuid)
    local k=U.find(KISMET)
    local soft=k:Conv_SoftObjPathToSoftObjRef(k:MakeSoftObjectPath(path))
    k:LoadAsset(actor,soft,{},{Linkage=-1,UUID=uuid,ExecutionFunction=FName('None'),CallbackTarget=actor})
end
-- Whether obj is loaded through: no AsyncLoading internal flag, no RF_NeedLoad (UE4SS's EInternalObjectFlags and
-- EObjectFlags tables). nil when UE4SS has no such table.
function Studio.done_loading(obj)
    local i,f=rawget(_G,'EInternalObjectFlags'),rawget(_G,'EObjectFlags')
    if not (i and f and i.AsyncLoading and f.RF_NeedLoad) then return nil end
    return not obj:HasAnyInternalFlags(i.AsyncLoading) and not obj:HasAnyFlags(f.RF_NeedLoad)
end
Studio.CLASS='BP_Studio_GameMenu_C' -- [V P3 log:4]
Studio.TAG='GameMenu' -- StudioTag [V P3 log:4]
-- EVE's head component names -> the studio's (closet/head/wear.lua's o.names) [V P3 log:104-125].
Studio.NAMES={SBHair='Mesh_Frindge',SBPonytail='Mesh_Ponytail',Mesh_Face='Mesh_Face_Jali',SBAccSlot1='Mesh_Acc1'}
-- The comrades' bodies on the studio: SBSkeletalMeshComponent Blueprint components of BP_Studio_GameMenu by name
-- (closet/equip/comrades.lua: Lily_Mesh_Body [V P3 log:118-119; game log 30 Nov 2026 18:36:12: CH_NPC_Lily_02_TypeB,
-- 4 slots], Adam_Mesh_Body and Drone_Mesh_Body [game log 1 Dec 2026 03:00:14]). Each keeps its closet choice (its worn
-- fit id, or no file) and its own palette (a closet/colour.lua of its own) in its files.
Studio.LILY=Comrades.lily.body
Studio.FILE=Comrades.lily.file
Studio.COLOUR=Comrades.lily.colour

local function body_of(studio) return studio.MeshBody end -- [V pass2] MeshBody +0x358, Mesh_Body.
local mesh_of=Tints.mesh_of
-- The GameMenu studio, or nil. Perf round 5 (run19: studio 27-36 ms on the Equipment page's first show, a FindAllOf
-- walk of every object at each menu open): once a studio was found its class is kept, and later finds ask the engine's
-- class hash for that class's actors (core/unreal.lua U.actors_of: GetAllActorsOfClass, a walk until proven). None
-- found there: the walk as before.
local studio_class=nil
local function tagged(list)
    local found=nil
    U.each(list or {},function(_,a)
        a=U.valid(a)
        if not found and a and U.text(a.StudioTag)==Studio.TAG then found=a end
    end)
    return found
end
local function default_find()
    local cls=studio_class and U.valid(studio_class)
    local pc=cls and U.controller()
    local found=nil
    if pc then
        local ok,list=pcall(U.actors_of,cls,Studio.CLASS,pc)
        found=ok and tagged(list) or nil
    end
    found=found or tagged(FindAllOf(Studio.CLASS))
    if found then pcall(function() studio_class=U.valid(found:GetClass()) end) end
    return found
end

-- o: {log, fits, packs, toggles, options, colour, shape (closet/options.lua's, colour.lua's, shape.lua's: their
-- painter), colours={[kind]=a comrade's own closet/colour.lua} (EVE's palette never paints a comrade, a comrade's never
-- paints EVE or another comrade; lily_colour stands for colours.lily), read_parts (closet/head/parts.lua's read: a
-- hair's parts turned off hidden on the studio's hair too), stores={[kind]=its closet choice's store}
-- (lily_store stands for stores.lily), parts=bool (the PARTS pick, default false), find=fn -> actor|nil (default:
-- FindAllOf above), sb_mesh=fn(kind, mesh path) (SB's own costume seen on a comrade's body when its stock parts are
-- read again), clock}. A comrade with no colour given is left out.
function Studio.new(o)
    local log=o.log
    local find=o.find or default_find
    local clock=o.clock or os.clock
    local actor,named=nil,nil -- The studio found and its full name.
    local find_at=-math.huge -- No walk before this clock (the last one found none).
    local choices=nil -- What show put on, or nil: SB's own look.
    local said,again_said=false,false -- 'no studio' logged; a failed put-on-again logged.
    local painted=nil -- dress.applied() at the last paint.
    local stage=3 -- The painters the look shown has had their first paint from: 1 options, 2 colour, 3 shape.
    -- Perf round 7 (run21: 'tick took 1747.0 ms ... eve paint 1747.0' on TK_REKU251226A): a paint of the look runs as a
    -- job inside a closet/pace.lua span of Pace.BUDGET s a tick; a painter stopped at the budget goes on at the next
    -- tick. job: {on, n (the painters it runs: 1 options, 2 colour, 3 shape), at (the one under way), go (that one
    -- goes on), colour (the colour painter's parts once read)}. pend: the options painter waits for a finish texture's
    -- async load (painted again each tick until it is in).
    local job,pend={on=false},false
    local dumped_mats={} -- Mesh paths whose material parameter names were logged this Lua load.
    local scanned=false -- A one-shot walk of nearby preview meshes (note 22, 23, 28).
    local look_sig=nil -- Mesh_Body's and the comrades' bodies' meshes at the last component dump.
    local stock_painted=nil -- What EVE's stock paint last covered (parts_key).
    local sb_suit=nil -- The last mesh path SB put on Mesh_Body that is no fit's mesh (S4).
    local sb_said={} -- 'SB's own suit back' said once a mesh.
    -- The stock tint reader: stock_n[side] keeps the slots with a tint parameter in the last stock read ('eve' or a
    -- comrade's kind).
    local tints=Tints.new({log=log,fits=o.fits})
    local stock_n=tints.stock_n
    -- The studio's own painters: the colour and shape ones ask the options painter's answers (owns, holds, shaped).
    -- route: the options painter's finishes found with no load and asked async (filled once the warm's loaders are
    -- made, below).
    local route={}
    local paint_options,answers=o.options.painter(route)
    local paint_colour=o.colour.painter(answers)
    local paint_shape=o.shape.painter(answers)
    -- The kept studio while it lives under its full name, else nil. No walk. Perf round 4 (run18: about 3.8 KB of
    -- garbage a closet pass idle on the grid): read once a closet pass (o.pass: its number, nil outside one); the
    -- dress, the head and the camera ask it many times a frame.
    local pass=o.pass or function() return nil end
    local live_at,live_a=nil,nil
    local live_addr,named_at=nil,-math.huge -- The kept studio's address and the clock of its last full-name check.
    local function live()
        local p=pass()
        if p~=nil and p==live_at then return live_a end
        local a=U.valid(actor)
        if a then
            local ok,at=pcall(U.address,a)
            if not ok then at=nil end
            local now=clock()
            -- Perf round 5: inside passes the address says it; the full name at most once a Studio.NAMED s.
            if not (p~=nil and live_a and at~=nil and at==live_addr and now<named_at+Studio.NAMED) then
                if U.text(a:GetFullName())~=named then a=nil end
                live_addr,named_at=at,now
            end
        end
        live_a=a
        live_at=p
        return live_a
    end
    local dress,head
    -- Perf round 18 (run35d 16:30:14: 'dress: wear took 15.0 ms: loads 0.0, head 12.0, sweep 0.0, set 3.0' in the
    -- hover's pass of the menu open, 23 ms): with SPLIT a look shown on a studio dress with no plan (the menu open,
    -- SB's row before) goes on in the studio's ticks, none in the pass of its show (wait_pass, nil outside a pass):
    -- its head pieces in one tick, its body in the next, as closet/dress.lua's restore does. headed: the choices whose
    -- head pieces went on this dress. wear_at: no first wear before this clock (a failed one waits Studio.FIND s).
    local headed,wait_pass,wear_at=nil,nil,-math.huge
    -- Review of b7c0530e: the head pieces of a first look with no dress state given back (said once a Lua load).
    local loose_said=false
    local function loose_back()
        pcall(head.give_back)
        if not loose_said then
            loose_said=true
            log('studio: the head pieces of a first look with no body on given back (review of b7c0530e)')
        end
    end
    local function never() return false end
    -- A comrade on the studio (kind: closet/equip/comrades.lua's): its own dress (its pack outfit on its body component,
    -- the body only: no added parts, no head), its own options and colour painters (its parts never mix with EVE's or
    -- another comrade's; no shape: the body shapes are EVE's), its closet choice and its preview.
    local function comrade(kind,palette,store)
        local c={kind=kind,name=Comrades[kind].name,comp=Comrades[kind].body}
        c.store=type(store)=='table' and store or {save=function() end,load=function() end,clear=function() end}
        c.worn=(c.store.load() or ''):match('^%s*(%S+)') -- Its closet choice, kept in its file.
        c.options,c.answers=o.options.painter()
        c.colour=palette.painter(c.answers)
        c.body_of=function(a) return a[c.comp] end
        -- A new dress drops the old one's state with no engine call.
        function c.new()
            c.dress=Dress.new({log=log,her=live,body=c.body_of,watch=false,parts=false,fits=o.fits,packs=o.packs,
                character=Comrades[kind].id,
                toggles=o.toggles,clock=clock,paused=never,busy=function() return nil end})
        end
        -- Its state of an earlier studio dropped: hover (a fit, false for SB's row, nil off its list), on (the fit its
        -- dress wears, nil: SB's own), retry and failed (a failed wear: tried again after FIND s, said once a fit),
        -- painted (what its painters last covered), toggles (on's toggles at its wear or last reshow, rank 6).
        function c.reset()
            c.new()
            c.hover,c.on,c.retry,c.failed,c.painted,c.hidden,c.toggles=nil,nil,-math.huge,nil,nil,nil,nil
        end
        c.reset()
        return c
    end
    local comrades={} -- In Comrades.KINDS order.
    for _,k in ipairs(Comrades.KINDS) do
        local palette=(o.colours or {})[k] or (k=='lily' and o.lily_colour)
        if palette then comrades[#comrades+1]=comrade(k,palette,(o.stores or {})[k] or (k=='lily' and o.lily_store)) end
    end
    -- closet/options.lua's toggles()[fit], or nil. The map is kept until a value changes: no table made here.
    local function toggles_of(fit)
        local map=o.toggles and o.toggles()
        return map and map[fit]
    end
    local function comrade_of(kind) for _,c in ipairs(comrades) do if c.kind==kind then return c end end end
    -- The comrade whose list shows (a hover set), or nil.
    local function hovered() for _,c in ipairs(comrades) do if c.hover~=nil then return c end end end
    -- A fresh dress and head: no state of an earlier studio, no engine call.
    local function make()
        head=Head.new({log=log,fits=o.fits,her=live,body=body_of,names=Studio.NAMES,paused=never,clock=clock,
            toggles=o.toggles,read_parts=o.read_parts})
        dress=Dress.new({log=log,her=live,body=body_of,watch=false,parts=o.parts==true,head=head,fits=o.fits,
            packs=o.packs,toggles=o.toggles,clock=clock,paused=never,busy=function() return nil end})
        for _,c in ipairs(comrades) do c.reset() end
        painted,stock_painted,look_sig,job.on,pend=nil,nil,nil,false,false
        headed,wear_at=nil,-math.huge
    end
    make()
    -- The studio: the kept one, else a new one found (at most once a FIND s while none is found). A kept one that went
    -- takes its dress state with it.
    local function studio()
        local a=live()
        if a then return a end
        if named then actor,named=nil,nil; make() end
        local now=clock()
        if now<find_at then return nil end
        a=U.valid(find())
        if not a then find_at=now+Studio.FIND; return nil end
        actor,named,live_at=a,U.text(a:GetFullName()),nil
        return a
    end
    -- Whether a component the plan set wears another mesh than the planned one (SB dressed the studio again).
    local function differs(a)
        local plan=dress.plan()
        local body=plan.body and U.valid(body_of(a))
        if body and mesh_of(body)~=plan.body.mesh then return true end
        for _,p in ipairs(head.parts()) do
            local c=p.mesh and U.valid(p.c)
            if c and mesh_of(c)~=p.mesh then return true end
        end
        return false
    end
    local full_name,slot_count,params=Tints.full_name,Tints.slot_count,Tints.params
    -- One-shot names of vector, scalar and texture parameters on a mesh component's materials (with their parent
    -- chain's). 'Base Color Tint' was a guess that did not change a stock suit or Lily in game (7fa3a457).
    local function dump_materials(c, tag)
        c=U.valid(c)
        if not c then return end
        local path=mesh_of(c) or full_name(c)
        local key=(tag or '')..':'..tostring(path)
        if dumped_mats[key] then return end
        dumped_mats[key]=true
        local n=slot_count(c)
        if n<=0 then
            log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' 0 slot(s) on '..full_name(c))
            return
        end
        log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' '..n..' slot(s) on '..full_name(c))
        for i=0,n-1 do
            local mat
            pcall(function() mat=U.valid(c:GetMaterial(i)) end)
            if mat then
                local _,names,parents=params(mat)
                log('studio: material '..tag..' slot '..i..' '..(Made.path_of(mat) or full_name(mat))
                    ..(parents[1] and (' parent '..table.concat(parents,' < ')) or '')
                    ..(#names>0 and (' params '..table.concat(names, ', ')) or ' params (none read)'))
            end
        end
    end
    -- Every skeletal component of the studio actor (K2_GetComponentsByClass: the exe has no GetComponentsByClass
    -- name, lily-tint-facts 4; closet/equip/camera.lua calls it on the studio).
    local function components(a)
        local out={}
        pcall(function()
            U.each(a:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(_,c)
                c=U.valid(c)
                if c then out[#out+1]=c end
            end)
        end)
        return out
    end
    local function scan_actor(a, tag)
        a=U.valid(a)
        if not a then return end
        dump_materials(body_of(a), tag..'-MeshBody')
        pcall(function()
            for name, _ in pairs(Studio.NAMES) do
                local c=U.valid(a[name]) or U.valid(a[Studio.NAMES[name]])
                if c then dump_materials(c, tag..'-'..tostring(name)) end
            end
        end)
        for _,c in ipairs(components(a)) do dump_materials(c, tag) end
    end
    local tinted,stock_parts,parts_key=tints.tinted,tints.stock_parts,Tints.parts_key
    -- Perf round 5 (run19: each RECHECK built the stock parts, their key and strings again): a side's stock parts and
    -- key ('stock <parts_key>') kept while its body component and that component's mesh keep their addresses, as the
    -- world tint does (closet/tints.lua Tints.world).
    local stock_kept={}
    local function stock_of(body,side)
        body=U.valid(body)
        local mesh=body and U.valid(body.SkeletalMesh)
        local b,m=body and Tints.address(body),mesh and Tints.address(mesh)
        local k=stock_kept[side]
        if k and body and k.b==b and k.m==m then return k.parts,k.key end
        local parts=stock_parts(body,side)
        k={b=b,m=m,parts=parts,key='stock '..parts_key(parts)}
        stock_kept[side]=k
        -- B18: SB's own costume on a comrade's body, told to its world comrade (closet/comrade_world.lua's learn).
        if mesh and side~='eve' and o.sb_mesh then o.sb_mesh(side,mesh_of(body)) end
        return parts,k.key
    end
    -- Perf round 6 (run20: studio 111 ms after the Hair Salon closed, a new studio dressed in one tick): with SPLIT a
    -- tick makes at most one wear (EVE's first, then one comrade a tick) and paints nothing in the tick of EVE's wear.
    -- wore: a wear ran this tick; what: the tick's last step for the slow line (no string a quiet tick).
    local wore,what=false,nil
    -- A comrade's preview and closet choice on its body component. want: the hovered row's fit, SB's own (nil) for
    -- SB's row, else its worn choice. Logged as '<kind>: ...'.
    local function want_of(c)
        local want=c.hover
        if want==nil then want=c.worn elseif want==false then want=nil end
        return want
    end
    -- Perf round 10 (run25: studio 12.4 KB a pass and 0.4 ms idle): a wear that waits for SB to show the comrade (no
    -- body or no mesh on it) sets c.hidden. Off its list (no hover) that leaves the studio quiet: its mesh is watched
    -- (quiet), so the mesh SB gives it later starts a full tick that wears it.
    local function hide(c)
        if not c.hidden then c.hidden=true; log('studio: '..c.kind..' waits for a mesh on '..c.comp) end
    end
    local back_said=false -- Perf round 14: a comrade's own mesh asked async before its put-back, said once.
    local function comrade_tick(c,a)
        local body=U.valid(c.body_of(a))
        if not body then hide(c); return end
        local want=want_of(c)
        if want~=c.on then
            if not want then
                -- Our mesh still on it: its own given back. Else SB dressed it again (a new row's costume): ours
                -- is dropped with no engine call, so it never puts an older costume over SB's.
                local plan=c.dress.plan()
                local ours=plan and plan.body and mesh_of(body)==plan.body.mesh
                -- Perf round 14 (review of 9b653e71, run33 09:43:48: 'Asset loaded' 83 ms into the pass, then 'drone:
                -- SB's own Drone back'): the put-back loaded SB's own mesh synchronously. It is asked async first, as
                -- SB's suit on Mesh_Body (sb_body): ours stays on until it is in. Review of round 21: past ASYNC_WAIT it
                -- is asked again (route.ask), never loaded here. With no async route, the put-back loads it as before.
                local own=ours and c.dress.own()
                if own and own~='' and not route.find(own) and route.ask(own,true) then
                    if not back_said then
                        back_said=true
                        log("studio: a comrade's own mesh asked async before it is put back (perf round 14)")
                    end
                    return
                end
                -- Perf round 14 (run33 09:43:48: 'tick took 85.0 ms ... then eve paint 85.0' as the Drone's list
                -- closed, SB's own Drone put back in that tick): a comrade's look given back counts as its wear (SPLIT:
                -- EVE's paint waits for the next tick) and the slow line names it.
                wore,what=true,'comrade back '..c.kind
                if ours then c.dress.off() else c.new() end
                c.on=nil
                log(c.kind..": SB's own "..c.name..' back on '..c.comp)
            else
                if not mesh_of(body) then hide(c); return end -- Not shown: nothing put on until SB gives it a mesh.
                c.hidden=false
                if clock()<c.retry then return end
                if o.packs then o.packs() end
                wore,what=true,'comrade wear '..c.kind
                local ok,why=c.dress.wear({{fit=want}})
                if not ok then
                    c.retry=clock()+Studio.FIND
                    if c.failed~=want then c.failed=want; log(c.kind..': '..want..' not shown: '..tostring(why)) end
                    return
                end
                c.on,c.failed,c.toggles=want,nil,Dress.copy_toggles(toggles_of(want))
                log(c.kind..': preview '..want..' on '..c.comp)
            end
        elseif c.on then
            local plan=c.dress.plan()
            local m=mesh_of(body)
            local now=toggles_of(c.on)
            if m and plan and plan.body and m~=plan.body.mesh then -- SB dressed it again.
                if c.dress.again() then c.toggles=Dress.copy_toggles(now) end
            elseif not Dress.same_toggles(now,c.toggles) and c.dress.reshow() then
                -- Rank 6 of the hide-option map: a toggle change shows its sections again on the mesh it wears.
                c.toggles=Dress.copy_toggles(now)
            end
        end
        local parts,key
        if c.on then
            parts=c.dress.parts()
            if not parts then return end
            key='look '..tostring(c.dress.applied())
            local again=key~=c.painted
            c.painted=key
            c.options(parts,again)
            c.colour(tinted(parts,false,c.dress.applied(),c.kind),again)
        else
            parts,key=stock_of(body,c.kind)
            local again=key~=c.painted
            c.painted=key
            c.colour(parts,again)
        end
    end
    -- The meshes of Mesh_Body, each comrade's body and Comrades.SEEN's components: a change dumps every component once
    -- (which component SB dressed with a comrade's costume shows in the log).
    local function look_of(a)
        local out={tostring(mesh_of(U.valid(body_of(a)) or {}))}
        for _,c in ipairs(comrades) do out[#out+1]=tostring(mesh_of(U.valid(c.body_of(a)) or {})) end
        for _,n in ipairs(Comrades.SEEN) do
            local x
            pcall(function() x=U.valid(a[n]) end)
            out[#out+1]=tostring(x and mesh_of(x))
        end
        return table.concat(out,'|')
    end
    -- Whether path is the mesh of a fit of ours (a pack suit, a hand fit). Perf round 4 (run18: studio 19-22 ms once a
    -- second): the set of every fit's mesh, made again when the catalogue (Fits.PACKS) or its revision (Fits.REV: a
    -- variant pick changes a fit inside Fits.PACKS in place) changed; a catalogue with no revision is walked each time.
    local meshes,meshes_of,meshes_rev=nil,nil,nil
    local function fit_mesh(path)
        local fits=o.fits
        if not fits then return false end
        local rev=fits.REV
        if rev==nil or not meshes or meshes_of~=fits.PACKS or meshes_rev~=rev then
            meshes,meshes_of,meshes_rev={},fits.PACKS,rev
            for _,f in pairs(fits.all and fits.all() or fits.BY_ID or {}) do
                if f.Mesh then meshes[f.Mesh]=true end
            end
        end
        return meshes[path]==true
    end
    -- S4 (sweep of c972e17c): after a custom outfit came off (closet body none) Mesh_Body kept drawing it while SB's
    -- rows were hovered. A dress made again over a studio that still wore our mesh reads that mesh as SB's own, and SB
    -- dresses the studio again only on its own moves. SB's suit is kept as SB puts it (a mesh that is no fit's); with
    -- no body of ours a fit's mesh on Mesh_Body gives way to it, its overrides off. A is the studio, ours our plan's
    -- body (nil: none).
    local sb_wait=false -- SB's suit asked async: the full tick runs again until it is on.
    local function sb_body(a,ours)
        sb_wait=false
        local body=U.valid(body_of(a))
        local m=body and mesh_of(body)
        if not m then return end
        if not fit_mesh(m) then sb_suit=m; return end
        if ours or not sb_suit then return end
        -- Perf round 8 (run22: the full tick 92 and 142 ms on the new studio after the Hair Salon, one synchronous
        -- LoadAsset of SB's suit unloaded meanwhile): a suit not loaded through is asked async and our mesh stays on
        -- until it is in. Review of round 21: past ASYNC_WAIT it is asked again (route.ask), never loaded here. With no
        -- async route, the synchronous load below.
        if not route.find(sb_suit) and route.ask(sb_suit,true) then sb_wait=true; return end
        local mesh=Dress.usable(sb_suit)
        if not mesh then return end
        body:SetSkeletalMesh(mesh,true)
        Dress.clear(body)
        if not sb_said[sb_suit] then sb_said[sb_suit]=true; log("studio: SB's own suit back on Mesh_Body: "..sb_suit) end
    end
    -- What a tick reads, as one string with no GetFullName: the studio, each watched component's mesh object (Mesh_Body,
    -- the head components, each comrade's body, Comrades.SEEN), the look shown and each comrade's want, the dresses'
    -- generations, the catalogue and the layers' values (options changes, each palette's and the shape's words).
    -- Perf round 3 (per-frame garbage: about 25 strings and 20 closures a pass): the values go into a kept array, each
    -- object by its address, compared value by value with the one kept after the last quiet full tick.
    local function addr(x)
        if x==nil then return false end
        local ok,at=pcall(U.address,x)
        if ok then return at end
        return x
    end
    -- The studio's components by field, kept for the studio object they were read on (perf round 4: each read of a
    -- component field was a new UE4SS object a frame, nine a tick); its meshes are read each tick.
    local comps,comps_of={},nil
    local function mesh_read(a,field)
        if not rawequal(a,comps_of) then comps,comps_of={},a end
        local c=comps[field]
        if c==nil then c=a[field] or false; comps[field]=c end
        if c then return c.SkeletalMesh end
    end
    local function mesh_at(a,field)
        local ok,m=pcall(mesh_read,a,field)
        if not ok then return '?' end
        return addr(m)
    end
    local function words_of(layer) return layer and layer.wanted and layer.wanted() or '' end
    -- Perf round 5 (run19: studio 2.4 KB a pass idle, its nine SkeletalMesh reads a tick): the watched components'
    -- meshes (seen, by field) are read one a tick in turn, Mesh_Body each tick while a look of ours shows (choices),
    -- a comrade's body each tick while our outfit is on it (c.on) or previewed (c.hover), and all of them on the tick after a show, a comrade's preview or a new studio (seen_all). SB's own re-dress of
    -- a head or comrade component is seen within one turn (FIELDS ticks).
    local fields={'MeshBody'}
    for _,f in pairs(Studio.NAMES) do fields[#fields+1]=f end
    for _,f in ipairs(Comrades.SEEN) do fields[#fields+1]=f end
    for _,c in ipairs(comrades) do fields[#fields+1]=c.comp end
    local seen,seen_of,seen_all,turn={},nil,true,0
    -- Perf round 9 (run23: studio 0.6 KB a pass idle, two SkeletalMesh reads a frame): the meshes are read at most
    -- once a Studio.HOT s (fresh); the frames between compare the meshes read last.
    -- Perf round 18 (round 16 review: 'equip/studio' 0.1 KB a pass idle on every screen): that rest stays. A quiet tick
    -- builds no string or table. UE4SS makes a new object at each read of an object property (tests/lua/closet/equip/
    -- fakes.lua F.engine): Mesh_Body (a look of ours shown) and each comrade body that wears ours or is previewed, once
    -- a Studio.HOT s, one other watched component in turn, the studio's full name once a Studio.NAMED s and the
    -- RECHECK's reads once up to Studio.RECHECK_MAX s. With a look shown that is two reads a Studio.HOT s, under half a
    -- read a pass at about 110 passes a second. They are how a quiet studio sees SB's re-dress within Studio.HOT s, a
    -- freed studio and a material SB set: fewer reads would show SB's own look longer.
    local fresh,read_at=true,-math.huge
    local function mesh_seen(a,field,i,hot)
        if seen_all or fresh and (hot or i==turn) or seen[field]==nil then seen[field]=mesh_at(a,field) end
        return seen[field]
    end
    -- buf filled with what a tick reads (its count in buf.n); buf handed back. force: the meshes read now (the values
    -- kept after a full tick, which may have dressed them).
    local function quiet(a,buf,force)
        if not rawequal(a,seen_of) then seen_of,seen_all=a,true end
        local now=clock()
        fresh=force or now>=read_at
        if now>=read_at then read_at,turn=now+Studio.HOT,turn%#fields+1 end
        local n=9
        buf[1],buf[2],buf[3],buf[4]=addr(a),mesh_seen(a,'MeshBody',1,choices~=nil),choices or false,dress.applied() or false
        buf[5]=head.applied and head.applied() or false
        buf[6]=o.fits and o.fits.PACKS or false
        buf[7]=o.options.changes and o.options.changes() or false
        buf[8],buf[9]=words_of(o.colour),words_of(o.shape)
        for i=2,#fields-#comrades do n=n+1; buf[n]=mesh_seen(a,fields[i],i) end
        for k,c in ipairs(comrades) do
            buf[n+1],buf[n+2],buf[n+3],buf[n+4]=mesh_seen(a,c.comp,#fields-#comrades+k,c.on~=nil or c.hover and true),c.hover,
                c.worn,c.on
            buf[n+5]=c.dress.applied() or false
            buf[n+6]=words_of(o.colours and o.colours[c.kind] or (c.kind=='lily' and o.lily_colour))
            n=n+6
        end
        buf.n=n
        seen_all=false
        return buf
    end
    local function same(x,y)
        if x.n~=y.n then return false end
        for i=1,x.n do if x[i]~=y[i] then return false end end
        return true
    end
    local read_now,read_kept={n=-1},{n=-1} -- This tick's values and the ones of the last quiet full tick.
    local quiet_ok,recheck_at=false,-math.huge -- read_kept holds the values after a full tick that left nothing waiting.
    local recheck_gap,gap_said=Studio.RECHECK,false -- s from a recheck that changed nothing to the next one.
    local recheck_i=0 -- The RECHECK's last target: 1..#comrades a comrade, 0 none (EVE ends it).
    -- Perf round 5 (run19: studio 27-36 ms on the first show, every comrade's stock read in one tick): a full tick takes
    -- EVE, each comrade whose list shows or that wears or waits for a look of ours, and one other comrade in turn (its
    -- stock read); full_n counts those others ticked since the studio stopped being quiet, which needs each of them
    -- once.
    local full_i,full_n=0,0
    local t_found,t_read=0,0
    local later_said=false -- Perf round 18's line said.
    -- Rank 1 of the hide-option map (UE4SS-user39.log: each Equipment page option press re-wore the whole look, a
    -- 'closet: N pieces of' line a press; the body showed a frame without its options, colours and shape): the look
    -- show put on, {words (Dress.words), fits={[fit]=its table: a variant pick puts a new one in Fits.PACKS},
    -- toggles={[fit]=a copy of its toggles}}, or nil. The same words again put nothing on again: a toggle change
    -- shows the sections again on the meshes worn (dress.reshow, applied() kept), a variant pick puts the look on again
    -- (dress.again), a colour or number step changes nothing here (options.changes() is in the quiet values: the
    -- painters repaint).
    local worn_look=nil
    local function worn_of(c,words)
        local f=o.fits or Fits
        local out={words=words,fits={},toggles={}}
        for _,x in ipairs(c) do out.fits[x.fit],out.toggles[x.fit]=f.get(x.fit),Dress.copy_toggles(toggles_of(x.fit)) end
        return out
    end
    local same_said=false
    -- The look was (shown before) changed to now with the same words: put on again or shown again as needed.
    local function show_again(was,now)
        local heads={}
        for _,h in ipairs(dress.plan().head or {}) do heads[h.fit]=true end
        local again,shown,rewear=false,false,{}
        for fit,t in pairs(now.fits) do
            local changed=t~=was.fits[fit]
            local toggled=not Dress.same_toggles(now.toggles[fit],was.toggles[fit])
            if heads[fit] then
                if changed or toggled then rewear[#rewear+1]=fit end -- As closet/options.lua's show: head.rewear.
            else again,shown=again or changed,shown or toggled end
        end
        local ok,why=true,nil
        if again then ok,why=dress.again() elseif shown then ok,why=dress.reshow() end
        for _,fit in ipairs(ok and head.rewear and rewear or {}) do
            ok,why=head.rewear(fit)
            if not ok then break end
        end
        if not ok then return false,why end
        if not same_said then
            same_said=true
            log('studio: the same look shown again is not worn again: a toggle shows its sections again, a variant '
                ..'puts it on again (hide-option map rank 1)')
        end
        return true,'studio: the same look'
    end
    -- Game check of ca0b5a4d: 'coop closet option <fit> toggle 3 off' typed while the Equipment page showed hid the
    -- jacket on EVE in the world. The studio body kept it until the next page press, since only show() compared the
    -- look. A full tick (options.changes() is in the quiet values) now compares too. No table is made unless a fit's
    -- table or toggles moved.
    local moved_said=false
    local function look_moved()
        if not (worn_look and choices and dress.plan()) then return end
        local f=o.fits or Fits
        local moved=false
        for _,x in ipairs(choices) do
            moved=moved or f.get(x.fit)~=worn_look.fits[x.fit]
                or not Dress.same_toggles(toggles_of(x.fit),worn_look.toggles[x.fit])
        end
        if not moved then return end
        local now=worn_of(choices,worn_look.words)
        if not show_again(worn_look,now) then return end -- worn_look kept: the next full tick or show tries again.
        worn_look=now
        if not moved_said then
            moved_said=true
            log('studio: a toggle or variant set with no page press shows at the next tick (game check of ca0b5a4d)')
        end
    end
    local self={}
    -- The studio EVE dressed with choices (closet/dress.lua's list); nil gives SB's own look back and nothing is put on
    -- again. true and the line, or false and why ('no studio': none found). With SPLIT a first look (no plan) answers
    -- true at once: it goes on in the ticks (headed above), a failed wear tried again there.
    function self.show(c)
        if c==nil then
            worn_look=nil
            -- Review of b7c0530e: the head pieces of a first look whose body is not on yet have no dress state, so
            -- dress.off() gives nothing back. They come off here (closet/dress.lua's restore guards the same case).
            local loose=headed~=nil and not dress.plan()
            choices,headed=nil,nil
            if live() then
                if loose then loose_back() end
                dress.off()
            end
            return true,'studio: SB look'
        end
        if not studio() then
            if not said then said=true; log('studio: no studio ('..Studio.CLASS..' with StudioTag '..Studio.TAG..')') end
            return false,'no studio'
        end
        said=false
        pcall(sb_body,actor,true) -- SB's suit read before ours goes on.
        seen_all=true -- Perf round 5: every watched mesh read at the next tick.
        local words=Dress.words(c)
        local was,now=worn_look,worn_of(c,words)
        worn_look=nil -- Kept again once the look is on (or waits for the ticks).
        if was and was.words==words and choices and dress.plan() then
            local ok,why=show_again(was,now)
            if not ok then return false,why end -- worn_look stays nil: the next show wears it.
            choices,worn_look=c,now
            return true,why
        end
        if Studio.SPLIT and not dress.plan() then
            worn_look=now
            choices,wait_pass,wear_at=c,pass(),-math.huge
            if not later_said then
                later_said=true
                log("studio: a first look goes on in the studio's ticks: its head pieces, then its body"
                    .." (perf round 18)")
            end
            return true,'studio: the look goes on at the next ticks'
        end
        local ok,why=dress.wear(c)
        if not ok then return false,why end
        choices,worn_look=c,now
        return true,why
    end
    function self.showing() return choices end
    -- Perf round 4 (review of 2dbaa8da: a rested hover still loaded its pack's assets in the wear's frame, 50-109 ms
    -- in run17): fit's mesh, physics asset, AnimBP and materials found in memory, or one of them loaded (closet/dress.lua's
    -- resolve), a call. True once every one is in memory and this call loaded none. The page then wears it.
    -- Perf round 5 (run18: warm 175-192 ms, one frame): the materials first (each brings its textures), then the
    -- physics asset and the AnimBP, the mesh last: its load then finds its materials in memory, so no single load pulls
    -- the whole outfit. A path is looked up by its soft object path (core/unreal.lua U.object_at: a name-hash find,
    -- never a load or a walk) once that is proven, else by StaticFindObject; a missing one is loaded with no second
    -- find (Dress.resolve's cold).
    -- Each load here is one synchronous LoadAsset in its frame (review of 989101e8). Perf round 6: the async route
    -- (Studio.ASYNC above) goes first; this is its fallback. SB's async UKismetSystemLibrary::LoadAsset (Ghidra
    -- 26123051: name table 0x1465b5ca0, exec 0x14482ba40) takes an FOnAssetLoaded delegate and an FLatentActionInfo,
    -- whose Lua marshalling is not checked in game yet. StaticFindObject
    -- 0x142b957b0 passes internal flags 0 to 0x142b956b0 (0x142b95a87): no AsyncLoading exclusion there, so a find
    -- during the load could give SetSkeletalMesh a mesh still loading. The keep (core/keep.lua, game/keep.h) holds
    -- at most 128 paths for the whole game run: no room for preview assets without a change to that shared piece.
    local warm_fit,warm_paths,warm_i=nil,{},1
    local function ctx()
        local ok,pc=pcall(U.controller)
        return ok and pc or nil
    end
    local function in_memory(p)
        local ok,obj,proven=pcall(U.object_at,p,ctx())
        if ok and proven~=nil then return obj~=nil end
        return U.valid(StaticFindObject(p))~=nil
    end
    Studio.in_memory=in_memory
    -- The object at p, or nil (no load).
    local function object(p)
        local ok,obj,proven=pcall(U.object_at,p,ctx())
        if ok and proven~=nil then return obj end
        return U.valid(StaticFindObject(p))
    end
    Studio.object=object
    -- Whether p is in memory and loaded through; nil when that cannot be told.
    local function loaded(p)
        local obj=Studio.object(p)
        if not obj then return false end
        local ok,done=pcall(Studio.done_loading,obj)
        if not ok then return nil end
        return done
    end
    local async=nil -- The async warm going on: {t0, n}, or nil.
    -- Round 21: the key Dress.GONE keeps for p (an anim class: its Blueprint's asset, closet/head/wear.lua's class_of).
    local function gone_key(p) return p:match('_C$') and p:sub(1,-3) or p end
    -- Round 21: whether p, asked async took s ago, is not in after its wait (Studio.late above, kept in Dress.LATE by
    -- the path asked: an anim class by its '_C' path, as closet/head/wear.lua's class_of finds it). One line a Lua load.
    local late_said=false
    local function late(p,took)
        if not Studio.late(p,took,object) then return false end
        if not late_said then
            late_said=true
            log('studio: a path not in after its async wait goes to Dress.LATE: found once it is in, never loaded on '
                ..'the game thread (round 21)')
        end
        return true
    end
    local async_off=nil -- Why async loads do not go this Lua load (a call raised, no flag table), or nil.
    local uuid=0
    -- Each path of warm_paths not loaded through asked once; the count asked, or nil and why.
    local function ask(a)
        local n=0
        for _,p in ipairs(warm_paths) do
            local l=loaded(p)
            if l==nil then return nil,'no flag table to tell a loaded object' end
            if not l then
                uuid=uuid+1
                local ok,e=pcall(Studio.load_async,p,a,uuid)
                if not ok then return nil,'LoadAsset raised: '..tostring(e) end
                n=n+1
            end
        end
        return n
    end
    -- The options painter's route: a finish in memory and loaded through, else asked async once (with the studio as
    -- context) and waited for; no studio, async off or a raise: not waited for (loaded in the paint).
    -- Review of 1cd3c7b4: an ask is dropped once its path is found or its wait is out, so a later unload (a second
    -- Hair Salon trip of the same Lua load) is asked async again instead of loaded synchronously.
    -- Round 21: a finish waits while it is in memory and still loading; one not in after its wait (late above) answers
    -- false, 'late': the caller leaves it out with no load and keeps nothing (a later find brings it back).
    -- own: SB's own mesh put back (a comrade's own, SB's suit on Mesh_Body), a cooked asset the game has. Review of
    -- round 21 (run22: the tick 92 and 142 ms with one synchronous LoadAsset of SB's suit): it is waited for until the
    -- find answers, asked async again each ASYNC_WAIT s (a load freed before the find saw it), never loaded by the
    -- caller while this route works. Our mesh stays on meanwhile.
    local route_asked={}
    function route.find(p)
        if loaded(p)==false then return nil end
        local x=object(p)
        if x then route_asked[p]=nil end
        return x
    end
    local own_said=false
    function route.ask(p,own)
        local t=route_asked[p]
        if t then
            local took=clock()-t
            if own and took<Studio.ASYNC_WAIT or not own and not late(p,took) then return true end
            route_asked[p]=nil
            if not own then return false,'late' end
            if not own_said then
                own_said=true
                log(("studio: SB's own mesh not in after %.1f s: asked async again, no load on the game thread "
                    ..'(round 21)'):format(took))
            end
        end
        local a=not async_off and live()
        if not a then return false end
        uuid=uuid+1
        if not pcall(Studio.load_async,p,a,uuid) then return false end
        route_asked[p]=clock()
        return true
    end
    function self.warm(fit)
        if fit~=warm_fit then
            warm_fit,warm_paths,warm_i,async=fit,{},1,nil
            local f=(o.fits or Fits).get(fit)
            local added={}
            -- Round 21: a path in Dress.GONE is never asked again. One in Dress.LATE is (a slow one, or one freed since)
            -- with no wait for it (Studio.late).
            local function add(p)
                if type(p)=='string' and p~='' and not added[p] and not Dress.GONE[gone_key(p)] then
                    added[p]=true
                    warm_paths[#warm_paths+1]=p
                end
            end
            if f then
                -- Perf round 7 (run21: the async warm asked TK_REKU251226A's mesh alone, then its first paint loaded
                -- 28 finish textures in one tick, 1747 ms): the finish textures of the current values and the
                -- variant's Parameters textures come in with the rest.
                if o.options and o.options.assets then for _,p in ipairs(o.options.assets(fit)) do add(p) end end
                for _,x in ipairs(type(f.Parameters)=='table' and f.Parameters or {}) do
                    if type(x)=='table' and x.ParamType=='Texture' then add(x.Value) end
                end
                for _,m in ipairs(type(f.Materials)=='table' and f.Materials or {}) do add(m) end
                add(f.PhysicsAsset)
                add(f.PonyPhysics) -- A pack hair's collision (Fits.pack: the variant's), resolved by the head wear.
                -- Perf round 7 (run21: every BG3Hair warm waited ASYNC_WAIT s, then a 49 ms sync load): a cooked
                -- package keeps the AnimBP's generated class '<path>_C', never an object at the Blueprint's own path,
                -- so the poll never saw that one. The class path is asked and polled (closet/head/wear.lua's class_of
                -- resolves the same '_C').
                local anim=f.AnimationBP
                if type(anim)=='string' and anim~='' then add(anim:match('_C$') and anim or anim..'_C') end
                add(Dress.SKELETONS[f.Mesh]) -- B24: a pack mesh's skeleton put on by Dress.usable, in before the wear.
                add(f.Mesh)
            end
            local a=Studio.ASYNC and not async_off and #warm_paths>0 and live()
            if Studio.ASYNC and not async_off and #warm_paths>0 and not a then
                log('studio: warm fallback: no studio for an async load')
            elseif a then
                local n,why=ask(a)
                if n==nil then
                    async_off=why
                    log('studio: warm fallback: '..why..' (async loads off this Lua load)')
                elseif n>0 then
                    async={t0=clock(),n=n}
                    log(('studio: warm async: %d of %d paths asked for %s'):format(n,#warm_paths,tostring(fit)))
                end
            end
        end
        if async then
            -- Round 21: no load on the game thread after the asks. Each path waits until it is loaded through or is not
            -- in after its wait (late above); a path still loading waits on, never loaded here.
            local took,all=clock()-async.t0,true
            for _,p in ipairs(warm_paths) do
                if all and not Dress.GONE[gone_key(p)] and not loaded(p) and not late(p,took) then all=false end
            end
            if not all then return false end
            log(('studio: warm async done in %.0f ms (%d paths)'):format(took*1000,async.n))
            async,warm_i=nil,#warm_paths+1
            return true
        end
        while warm_i<=#warm_paths do
            local p=warm_paths[warm_i]
            warm_i=warm_i+1
            if not Studio.in_memory(p) then
                -- An AnimBP class: its Blueprint's package loaded, as class_of does (the class has no path of its own
                -- to load).
                if p:match('_C$') then pcall(LoadAsset,p:sub(1,-3)) else pcall(Dress.resolve,p,true) end
                return false
            end
        end
        return true
    end
    -- Whether warm(fit) ended with every asset of fit in memory.
    function self.warmed(fit) return fit==warm_fit and warm_i>#warm_paths end
    -- The studio actor (the kept one, else a walk at most once a FIND s), or nil: closet/equip/camera.lua's.
    function self.actor() return studio() end
    -- Each tick: the shown look's components dumped once per mesh when it changes, each comrade's look (its own dress
    -- and painters), then EVE's: put on (a new studio) or put on again (SB changed a component the plan set), painted by
    -- the studio's painters, from scratch after each new look (its materials and curves are new). With no look of
    -- ours: Global colours on SB's own studio look (a stock Nano Suit); the layers' ticks serve the real EVE.
    -- A walk for the studio only while the page shows a look of ours or a comrade's list (choices, a hover): a saved
    -- comrade choice alone never walks (FindAllOf walks every object; the tick runs each frame, menu open or not).
    local full_tick,eve_tick
    local split_said=false -- Perf round 14: the comrade tick's split said once.
    local function tick()
        local a=(choices or hovered()) and studio() or live()
        t_found=clock()
        if not a then quiet_ok=false; return end
        quiet(a,read_now)
        local now=clock()
        t_read=now
        if quiet_ok and same(read_now,read_kept) then
            if now<recheck_at then return end -- Nothing changed: no paint.
            -- Perf round 4 (run18: studio 19-22 ms once a second): the RECHECK of a quiet studio takes one target a
            -- tick (each comrade, then EVE), never all in one frame.
            recheck_i=recheck_i+1
            what='recheck'
            if recheck_i<=#comrades then comrade_tick(comrades[recheck_i],a); return end
            recheck_i=0
            if eve_tick(a) then
                recheck_gap=math.min(recheck_gap*2,Studio.RECHECK_MAX)
                recheck_at=now+recheck_gap
                if not gap_said then
                    gap_said=true
                    log(('studio: a recheck that found nothing changed waits twice as long, up to %d s (perf round 13)')
                        :format(Studio.RECHECK_MAX))
                end
                return
            end
        end
        what='full'
        recheck_gap=Studio.RECHECK
        if quiet_ok then full_n=0 end -- A change: each comrade gets its tick again.
        quiet_ok,recheck_i=false,0
        if full_tick(a) then
            for _,c in ipairs(comrades) do -- A comrade's wear waits (on its list: until SB shows it).
                if want_of(c)~=c.on and not (c.hidden and c.hover==nil) then return end
            end
            quiet(a,read_kept,true)
            quiet_ok,recheck_at=true,now+Studio.RECHECK
        end
    end
    function self.tick()
        local t0=clock()
        wore,what,t_found,t_read=false,nil,t0,t0
        tick()
        local took=clock()-t0
        if took<Studio.SLOW then return end
        log(('studio: tick took %.1f ms: studio %.1f, values %.1f, then %s %.1f'):format(took*1000,
            (t_found-t0)*1000,(math.max(t_read,t_found)-t_found)*1000,tostring(what or 'nothing'),
            (t0+took-math.max(t_read,t_found))*1000))
    end
    -- One full tick on studio a; true when it ended with nothing left to do (no wear waiting or failed).
    function full_tick(a)
        if Debug.on then -- coop closet debug: five GetFullName a frame and the dumps.
            local sig=look_of(a)
            if sig~=look_sig then look_sig=sig; scan_actor(a,'look') end
        end
        look_moved()
        -- EVE's wear on a tick of its own (SPLIT): the comrades wait for the next tick.
        -- A wear that failed (no plan) leaves the tick to the comrades, as before the split: EVE's tick is not run twice.
        local eve=nil
        if Studio.SPLIT and choices and not dress.plan() then
            eve=eve_tick(a)
            if dress.plan() or wore then return false end -- Worn, or its head pieces or its wait (perf round 18).
        end
        local stock=0
        for _,c in ipairs(comrades) do
            if c.on or c.hover~=nil or want_of(c)~=c.on then
                -- One comrade wear a tick (SPLIT): another waiting one wears at a later tick.
                if not (Studio.SPLIT and wore and want_of(c)~=c.on) then comrade_tick(c,a) end
            else stock=stock+1 end
        end
        for _=1,#comrades do -- The next comrade on SB's own look.
            full_i=full_i%#comrades+1
            local c=comrades[full_i]
            if not (c.on or c.hover~=nil or want_of(c)~=c.on) then comrade_tick(c,a); full_n=full_n+1; break end
        end
        -- Perf round 14: a comrade's wear or look given back in this tick (SPLIT): EVE's tick at the next one.
        if eve==nil and Studio.SPLIT and wore then
            if not split_said then
                split_said=true
                log("studio: a comrade's wear or its own look back has its tick, EVE's at the next (perf round 14)")
            end
            return false
        end
        if eve==nil then eve=eve_tick(a) end
        return eve and full_n>=stock
    end
    -- Perf round 7: the time an EVE tick spent in each step, said when the tick took Studio.SLOW s or more. lap(name)
    -- ends the step under way and starts name (nil: none).
    local STEPS={'body','wear','differs','again','parts','tinted','options','colour','shape'}
    local spent,step,step_at={},nil,0
    local function lap(name)
        local now=clock()
        if step then spent[step]=spent[step]+now-step_at end
        step,step_at=name,now
    end
    -- The job's painters from the one under way (job.at) to job.n, each first paint of the look its again one, within
    -- the span; true when the last one ended. colour_of() gives the colour painter's parts, nil when its tint read
    -- stopped at the budget.
    local function run_job(parts,colour_of)
        while job.at<=job.n do
            local k,more=job.at,nil
            if k==1 then
                lap('options')
                more=select(2,paint_options(parts,stage<1,job.go))
                pend=more=='wait'
            elseif k==2 then
                job.colour=job.colour or colour_of()
                if not job.colour then return false end
                lap('colour')
                more=select(2,paint_colour(job.colour,stage<2,job.go))
            else
                lap('shape')
                paint_shape(parts,stage<3)
            end
            if more=='budget' then job.go=true; return false end
            job.at,job.go=k+1,false
            if job.at<=job.n and Pace.over() then return false end
        end
        stage=math.max(stage,job.n)
        return true
    end
    -- EVE's part of a full tick: true when it ended with nothing left to do.
    local function eve_run(a)
        local plan=choices and dress.plan()
        lap('body')
        -- A look of ours not put on yet (no plan) is left to the wear below.
        local fine,e=pcall(sb_body,a,plan and plan.body or (choices~=nil and plan==nil))
        if not fine and not sb_said.err then sb_said.err=true; log("studio: SB's suit not read: "..tostring(e)) end
        if not choices then
            local parts,key=stock_of(body_of(a),'eve')
            local again=key~=stock_painted
            stock_painted,painted=key,nil
            lap('colour')
            paint_colour(parts,again)
            return true
        end
        stock_painted=nil
        if Debug.on and not scanned then scanned=true; pcall(scan_actor,a,'studio') end
        local ok,why=true,nil
        local first=not dress.plan()
        local ran_again=false
        -- wore only when the wear held: a failed one does not keep the comrades' wears waiting.
        if first then
            if clock()<wear_at then return false end
            if wait_pass~=nil and wait_pass==pass() then wore,what=true,'eve waits'; return false end
            if Studio.SPLIT and headed~=choices then -- Perf round 18: the head pieces first, in a tick of their own.
                headed=choices
                local f=o.fits or Fits
                -- 'auto': the studio dress's body rule (nothing sets another on it).
                local plan=Dress.plan(choices,f,'auto',o.toggles and o.toggles())
                if plan and #plan.head>0 then
                    lap('wear'); wore,what=true,'eve head'
                    local suit=plan.body and f.get(plan.body.fit)
                    pcall(head.wear,plan.head,{hide_ponytail=suit~=nil and suit.HidePonytail==true})
                    return false
                end
            end
            lap('wear'); what='eve wear'; ok,why=dress.wear(choices); wore=wore or ok
            if not ok then
                wear_at=clock()+Studio.FIND
                -- Review of b7c0530e: a failed wear leaves no state to give the head tick's pieces back from. They
                -- come off now. headed stays: the retry wears the head pieces and the body in one apply.
                if headed~=nil then loose_back() end
            end
        else
            lap('differs')
            if differs(a) then lap('again'); what='eve again'; ran_again=true; ok,why=dress.again() end
        end
        if not ok then
            if not again_said then again_said=true; log('studio: not dressed again: '..tostring(why)) end
            return false
        end
        again_said=false
        -- Its first paint at the next tick. Perf round 8 (run22: again 84 and options 4 ms in one tick): a dress made
        -- again too, and the slow line keeps naming the again.
        if (first or ran_again) and Studio.SPLIT then return false end
        what='eve paint'
        lap('parts')
        local parts=dress.parts()
        if not parts then return false end
        local gen=dress.applied()
        local key,base=tostring(gen),nil
        if not dress.plan().body then
            -- A look with no body (game log 30 Nov 2026 19:17): SB's suit on Mesh_Body is a stock look, tinted as one.
            -- dress.parts()'s first part is that body with no slot (its mesh at wear time): SB's suit of now instead.
            lap('tinted')
            base=stock_parts(body_of(a),'eve')
            key=key..' stock '..parts_key(base)
        end
        -- The colour painter's parts, read in its own step (perf round 7: the tint read of every slot ran in the
        -- options painter's tick before).
        local function colour_of()
            lap('tinted')
            if not base then return tinted(parts,false,gen,'eve') end
            local rest=tinted({table.unpack(parts,2)},false,gen,'eve')
            if not rest then return nil end
            for _,p in ipairs(rest) do base[#base+1]=p end
            return base
        end
        local again=key~=painted
        painted=key
        if again then stage,job.on,pend=0,false,false end
        -- SPLIT: one more painter a job until each had its first paint; then every painter, a value change painted
        -- within the budget too.
        if not job.on then
            job.on,job.n,job.at,job.go,job.colour=true,(stage>=3 or not Studio.SPLIT) and 3 or stage+1,1,false,nil
        end
        Pace.start(clock)
        local fine2,ended=pcall(run_job,parts,colour_of)
        Pace.stop()
        if not fine2 then job.on=false; error(ended,0) end
        if not ended then return false end
        job.on=false
        return stage>=3 and not pend -- Not quiet before the last painter had its first paint and every finish is in.
    end
    function eve_tick(a)
        for _,k in ipairs(STEPS) do spent[k]=0 end
        step=nil
        local t0=clock()
        local r=eve_run(a) and not sb_wait
        lap(nil)
        if clock()-t0>=Studio.SLOW then
            local out={}
            for _,k in ipairs(STEPS) do
                if spent[k]>0 then out[#out+1]=('%s %.1f'):format(k,spent[k]*1000) end
            end
            log('studio: eve steps (ms): '..table.concat(out,', '))
        end
        return r
    end
    -- A comrade's preview (kind: 'lily', 'adam', 'drone'): a fit (our row on its Clothes list), false (SB's row: SB's
    -- own), nil (off its list: its closet choice). Shown at the next tick, on its body only: a comrade's outfit is never
    -- dressed on EVE or on another comrade. An unknown kind: nothing.
    function self.comrade(kind,fit)
        local c=comrade_of(kind)
        if c then
            if c.hover~=fit then seen_all=true end -- Perf round 5: every watched mesh read at the next tick.
            c.hover=fit
        end
    end
    -- A comrade's closet choice (display only, kept in its own file): a fit worn, nil gives SB's own back.
    function self.comrade_wear(kind,fit)
        local c=comrade_of(kind)
        if not c then return false,'closet: no '..tostring(kind) end
        c.worn=fit
        local saved,why
        if fit then saved,why=c.store.save(fit) else saved,why=c.store.clear() end
        if saved==false then log(kind..': closet file not written: '..tostring(why)) end
        log(fit and (kind..': worn '..fit) or (kind..": worn none: SB's own "..c.name..' back'))
        return true,fit and ('closet: '..c.name..' wears '..fit) or ("closet: SB's own "..c.name)
    end
    function self.comrade_worn(kind) local c=comrade_of(kind); return c and c.worn end
    function self.lily(fit) return self.comrade('lily',fit) end
    function self.lily_wear(fit) return self.comrade_wear('lily',fit) end
    function self.lily_worn() return self.comrade_worn('lily') end
    -- How many slots of the stock look on the side shown (a comrade on its Clothes list, else EVE) have a tint
    -- parameter (nil: none read yet): closet/equip/page_model.lua's Global colours, else its no-tint line.
    function self.stock_tints()
        local c=hovered()
        return stock_n[c and c.kind or 'eve']
    end
    -- The studio and its dress state dropped, nothing shown; no engine call (SB's own look comes back with its next
    -- dress of the studio).
    -- Nearby preview meshes (the GameMenu studio, then any living skeletal mesh whose path or owner names Lily,
    -- a Comrade or a Partner). Called once from the Equipment page on Lily's Clothes (notes 22 and 23).
    function self.scan(tag)
        tag=tag or 'scan'
        local a=studio()
        if a then scan_actor(a, tag) end
        -- Always log every nearby preview mesh, even with no name hit (notes 23, 35): the Batch 6 log had
        -- no lily-hit line because the walk ran only on a region page, and name filters hid everything else.
        local seen,hits,cap=0,0,40
        pcall(function()
            U.each(FindAllOf('SkeletalMeshComponent') or {}, function(_, c)
                c=U.valid(c)
                if not c then return end
                seen=seen+1
                local n=(mesh_of(c) or '')..' '..full_name(c)
                local hit=n:find('Lily',1,true) or n:find('LILY',1,true) or n:find('Comrade',1,true)
                    or n:find('Partner',1,true) or n:find('OffDuty',1,true) or n:find('Off_Duty',1,true)
                if hit then
                    hits=hits+1
                    dump_materials(c, tag..'-hit')
                elseif seen<=cap then
                    log(tag..': mesh '..seen..' '..n)
                end
            end)
        end)
        log(tag..': scanned '..seen..' mesh(es), '..hits..' name-hit(s)'
            ..(seen>cap and (', first '..cap..' listed') or ''))
    end
    function self.forget()
        actor,named,choices,live_at,worn_look=nil,nil,nil,nil,nil
        full_n=0
        make()
    end
    -- coop off: SB's own look back on a studio that still lives, then forgotten.
    -- coop off: the stock tints given back (each colour painter's empty paint), then SB's own look back on a studio
    -- that still lives (EVE's and each comrade's), then forgotten.
    function self.stop()
        if live() then
            paint_colour({},false)
            for _,c in ipairs(comrades) do
                c.colour({},false)
                c.dress.stop()
            end
            dress.stop()
        end
        self.forget()
    end
    return self
end

return Studio
