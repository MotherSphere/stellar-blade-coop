-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A characters/roster.lua row on the EVE of SB's menu stage (BP_Studio_GameMenu_C, the studio SB's Esc menu views),
-- on the stage's own components, fed the same row as characters/wear.lua's put. MeshBody gets the row's body, its own
-- materials on their slots (the suit's overrides off) and its physics asset or none (the mesh's own). Its studio
-- AnimBP stays: SB's shows play through it. Mesh_Face_Jali gets the row's face or EVE's, hidden under hide_face.
-- Mesh_Frindge (the slot of the pawn's SBHair) wears the row's hair (mesh, AnimBP class, physics asset, relative
-- rotation and location), shown. A row without hair leaves EVE's fringe, hidden under hide_hair, as Mesh_Ponytail.
-- Mesh_Acc1, Mesh_Acc2 and Mesh_Weapon stay as SB set them, as wear.lua leaves EVE's accessories and sword alone.
-- Hiding uses SetHiddenInGame, which SB's shows (SetVisibility on the EVE tag) do not undo.
-- A row's swap and each show start make the body's bodies below the head kinematic (Stage.HEAD); off resets them.
-- The creator's warm-up (warm) loads the rows' assets one a tick, so a swap finds them loaded.
-- Before the first row each component's mesh, AnimBP class, physics asset, materials, rotation, location and hidden
-- state are kept. EVE's entry and off write a kept value back on each field that still holds what the swap put: a
-- value SB wrote since stays. Nothing is kept on disk: a Lua reload leaves the row until SB rebuilds the stage EVE.
-- The stage body is on the skeleton the worn EVE shares (CH_P_EVE_01_Skeleton). A row with resize=true holds its own
-- claim on core/skeleton_size.lua (Stage.WHO) while it shows, so it shows at its own size whatever row the pawn wears.
-- A row without resize, EVE's entry, a failed swap, off and a new stage drop that claim. The worn row's claim
-- (characters/size.lua's) is another claimant: the bytes stay on while either holds one.
-- SB rebuilds the stage EVE from her equipment in FUN_141cab890 (build 26123051), which ends with the Blueprint event
-- NotifyBP_SetupTarget. Its post-hook (o.hook, registered by characters/wiring.lua) runs rebuilt: while a row shows,
-- each field that SB changed is kept anew, then the row goes on again.
-- The DLL enters and leaves the stage the way SB's menu does (native/src/characters/stage.h): coop_stage_enter,
-- coop_stage_leave, coop_stage_state and coop_stage_dress, each loaded once through o.native. on enters it, close
-- gives EVE's look back on it then leaves it. The DLL's enter hides SB's HUD (and so the SBO entries that are its
-- children: the chat's and gun mode's) and dresses the stage EVE from her equipment as SB's menu open does; its leave
-- shows the HUD again. The dressing fires NotifyBP_SetupTarget, so a row shown before the enter is kept over it and the
-- kept look becomes the dressed one. EVE's entry asks coop_stage_dress again while our entry is on. A leave answered
-- wait is asked again at each tick until the DLL answers otherwise. While our entry is on, each tick plays the menu
-- show (pose). Once Menu_Loop starts, the view is pinned on the framing of that moment (see pin). At its first tick,
-- with the DLL still holding the stage from an earlier Lua load, it leaves: no creator is open in a new Lua load. A leave answered off while our entry was on (the DLL's fault latch) calls o.stuck: SB's
-- own menu, opened and closed, leaves the stage.
-- The stage is kept as data, never as an object: the address and the full name of the last one found. Each call
-- finds it again by name (StaticFindObject, a hash find while it is in memory) and uses it only at that address. A
-- name that misses walks the objects (FindAllOf) for the stage in the player's world. Two there refuse: the DLL enters
-- the one SB's tag finds, which Lua cannot tell apart.
local U=require('core.unreal')
local Doro=require('core.actors')
local Skel=require('core.skeleton_size')
local Roster=require('characters.roster')
local Wear=require('characters.wear')
local valid,text=U.valid,U.text
local UE=require('UEHelpers')
local Stage={}
Stage.CLASS='BP_Studio_GameMenu_C'
-- FUN_141cab890 fires it on the studio its tag finds: the FName at 0x146f7e050 (read at 0x141cac3e9; FUN_1408ff0e0
-- makes it from "NotifyBP_SetupTarget"), then ProcessEvent (vtable +0x218, call at 0x141cac40b). Build 26123051.
Stage.HOOK='/Game/GameDesign/Level/Studio/BP_Studio_GameMenu.BP_Studio_GameMenu_C:NotifyBP_SetupTarget'
-- The stage EVE's components by property. MeshBody is SBStudioActor's (descriptor 0x145f00458: object property at
-- +0x358, build 26123051) and holds Mesh_Body; the other three are the Blueprint's (BP_Studio_GameMenu pak data).
local ORDER={'body','face','fringe','ponytail'}
Stage.PARTS={body='MeshBody',face='Mesh_Face_Jali',fringe='Mesh_Frindge',ponytail='Mesh_Ponytail'}
-- The calls, each a UFunction of build 26123051 (name, exec thunk, the vtable slot it calls):
-- SetSkeletalMesh (pair 0x14665f1e0, thunk 0x14492a420, +0x910), SetAnimClass (pair 0x146659ae0, thunk 0x144920a70,
-- +0xa08), SetPhysicsAsset (pair 0x14665f1a0, thunk 0x14492aea0, +0x908). SetAnimClass(nil) clears the class,
-- SetPhysicsAsset(nil) the override. The mesh goes first: the rest applies to it.
local FIELDS={'mesh','anim','physics','mats','rotation','location','hidden'}
-- The shows SB's equip page plays on this stage, in this order: the values of the tuning keys GameMenu_EquipStart
-- (key 0x145c28c98, value "Menu_Start" 0x145c46050) and GameMenu_EquipLoop (key 0x145c28c70, value "Menu_Loop"
-- 0x145d39908), set in FUN_1425d9510 and played in FUN_141dbdec0 and FUN_141db4c30. Build 26123051.
-- SBStudioActor's UFunctions (table 0x145f00f30; parameters in FFunctionParams 0x146dc7b90 and 0x146dc7e10):
-- IsPlayingShow(FName inShowTag) -> bool (thunk 0x1427be0c0, native FUN_1424c0d10: the tag in the playing map +0x650).
-- PlayShow(FName inShowTag, SBStudioSequenceParameter inLevelSeqParam {bool bBlendCamera}, bool bSamePlayThenStop)
-- -> bool (thunk 0x1427be2b0, native FUN_1424c0460: false when the stage's show data +0x648 has no such tag).
-- SB passes bBlendCamera false and bSamePlayThenStop true at both call sites: a show still in the playing map is
-- stopped (FUN_1424c0910) and played again from its start. The studio Tick (FUN_1424ba860, call at 0x1424ba8a4 to
-- FUN_1424c0dd0) takes a show out of the map once each of its players is done, so IsPlayingShow answers false after one
-- pass of Menu_Loop (about 1.55 s) while EVE's idle goes on. SB plays one show per equip page start (FUN_141dbdec0 from
-- the page's tick FUN_141db2960) and never plays Menu_Loop again while the page stays: so does pose.
-- The view during the shows is the studio itself: its view switch FUN_1424c3960 keeps the controller's view target
-- (vtable +0x700, GetViewTarget) in the studio's LastViewTarget +0x424, then calls the controller's SetViewTarget
-- (vtable +0xdc8) with the studio and the default transition (blend 0, cubic, exponent 2). The studio's camera is its
-- CineCamera component (BP_Studio_GameMenu pak data: FOV 37.497). Menu_Loop's camera part is the level sequence
-- UIStudio_Menu_Loop of ResourceTag Camera (UIStudioData_Seq_New); without a new PlayShow it runs its whole path.
-- So pin, when pose plays Menu_Loop (or first sees it play), spawns a camera actor (core/actors.lua) at the camera
-- manager's view of that frame with its FOV and makes it the view target with blend 0: the framing of the start of
-- Menu_Loop holds while EVE's idle goes on. unpin gives the view back to the studio with blend 0 while our camera holds
-- it, then removes the camera. leave unpins before the DLL's leave: SB's finalizer FUN_1424c6880 then calls
-- SetViewTarget (+0xdc8) on the studio's LastViewTarget, as after SB's own menu. Build 26123051.
Stage.SHOWS={'Menu_Start','Menu_Loop'}
-- The claimant of core/skeleton_size.lua for a row shown with resize=true.
Stage.WHO='characters.stage'
-- The DLL's answers (native/src/characters/stage.h Answer): how many of eight arguments it hands back.
Stage.ANSWERS={'on','entering','busy','missing','off','leaving','wait','idle'}
Stage.MISSING='no menu stage in this map: it waits for the next map'
Stage.BUSY='the menu stage is busy: SB is entering or leaving it, try again'
Stage.WAIT=3 -- s an open from the Online page asks a busy stage again (characters/wiring.lua).
Stage.NONE='no stage in this map'
Stage.TWO='two menu stages in this map: it waits for one'
local REFUSED='the native part refused the menu stage (not the pinned game build, coop off, or after its fault)'
local function name_of(path) return tostring(path):match('[^.]+$') end
local function need(x,path) return assert(x,name_of(path)..' cannot be loaded') end
-- While a swap runs: each path's object (false when not on this PC), so the check and the writes look each asset up
-- once. A StaticFindObject hit costs about 4 ms from UE4SS Lua (core/unreal.lua), a miss 25 to 35 ms. Never kept past
-- the swap: an object no component holds can go at the next garbage collection.
local memo
local function cached(key,find,path)
    if not memo then return find(path) end
    if memo[key]==nil then memo[key]=find(path) or false end
    return memo[key] or nil
end
local function asset(path) return cached(path,Wear.load,path) end
local function class(path) return cached('class '..path,Wear.class_of,path) end
local WRITE={
    mesh=function(c,v) c:SetSkeletalMesh(v~='' and need(asset(v),v) or nil,true) end,
    anim=function(c,v) c:SetAnimClass(v~='' and need(class(v),v) or nil) end,
    physics=function(c,v) c:SetPhysicsAsset(v~='' and need(asset(v),v) or nil,true) end,
    mats=function(c,v)
        for _,rec in ipairs(Wear.snapshot(c)) do c:SetMaterial(rec.slot,nil) end
        Wear.put_back(c,v)
    end,
    rotation=function(c,v) c:K2_SetRelativeRotation(v,false,{},false) end,
    location=function(c,v) c:K2_SetRelativeLocation(v,false,{},false) end,
    hidden=function(c,v) c:SetHiddenInGame(v,false) end,
}
local function write(c,rec) for _,f in ipairs(FIELDS) do if rec[f]~=nil then WRITE[f](c,rec[f]) end end end
local function same(a,b)
    if type(a)~='table' or type(b)~='table' then return a==b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
-- Each component's values as data (paths, never the objects): Wear's read of SBHair, the materials, hidden.
local function read_all(p)
    local out={}
    for k,c in pairs(p) do
        local v=Wear.read_hair(c)
        v.mats,v.hidden=Wear.snapshot(c),c.bHiddenInGame==true
        out[k]=v
    end
    return out
end
-- The stage's components, or nil and the property missing.
local function parts(studio)
    local p={}
    for k,name in pairs(Stage.PARTS) do
        p[k]=valid(studio[name])
        if not p[k] then return nil,name end
    end
    return p
end
-- What row puts on each component, over the kept values s. A row's hair gets no material overrides: SB's dressing
-- (FUN_1424c12e0, called at 0x141cae326) sets the hair mesh (vtable +0x910, call at 0x1424c1715), then gives each slot
-- a dynamic instance of the slot's material (vtable +0x5a0 at 0x1424c23b8, FUN_1440e9210). SetSkeletalMesh keeps them:
-- the row's hair would render with EVE's hair material on its own layout (white or grey, strands missing, 2026-12-05).
-- Build 26123051.
local function target(row,s)
    local h,f=row.hair,s.fringe
    local mats={}
    for i,m in ipairs(row.materials or {}) do mats[i]={slot=m.slot,path=m.path} end
    return {
        body={mesh=row.body,physics=row.physics or '',mats=mats},
        face={mesh=row.face or s.face.mesh,hidden=row.hide_face==true or s.face.hidden},
        fringe=h and {mesh=h.mesh,anim=h.anim or '',physics=h.physics or '',mats={},rotation=h.rotation,
            location=h.location,hidden=false}
            or {mesh=f.mesh,anim=f.anim,physics=f.physics,rotation=f.rotation,location=f.location,
                hidden=row.hide_hair==true or f.hidden},
        ponytail={hidden=row.hide_hair==true or s.ponytail.hidden},
    }
end
-- Every asset path of row, for the warm-up (anim classes as {class=path}).
local function paths(row)
    local out,h={},row.hair or {}
    for _,path in ipairs({row.body or '',row.face or '',row.physics or '',h.mesh or '',h.physics or ''}) do
        if path~='' then out[#out+1]=path end
    end
    if (h.anim or '')~='' then out[#out+1]={class=h.anim} end
    for _,m in ipairs(row.materials or {}) do out[#out+1]=m.path end
    return out
end
-- The bodies of a row's hair made part of its body mesh (Tachy's Ab_Hair_* chains in CH_NPC_TachyNPC_Body_Physics)
-- are PhysType_Default bodies under Bip001-Head. No node of CH_P_EVE_01_AnimBP_Studio names an Ab_Hair_* bone: its
-- one KawaiiPhysics node has root Ab-TL-HairB01, its SpringBone nodes other bones (pak data); no wind reaches them. The
-- stage's Mesh_Body simulates (BodyInstance bSimulatePhysics, bLocalSpaceSimulation and SB's bRegisterPausePhysicsScene
-- in BP_Studio_GameMenu pak data), so on the stage that hair is left to physics and drifts off the idle (2026-12-05).
-- The world's CharacterMesh0 simulates too and the hair falls as it should there: the stage's physics scene
-- differs (its gravity not read). On the stage the bodies below the head go kinematic: the hair follows the head's animation. Engine
-- UFunctions SetAllBodiesBelowSimulatePhysics (name 0x146654088) and ResetAllBodiesSimulatePhysics (0x146654580),
-- build 26123051; the reset gives each body its physics asset's setting back.
Stage.HEAD='Bip001-Head'
-- The first path of t that is not on this PC, or nil.
local function missing(t)
    for _,k in ipairs(ORDER) do
        local r=t[k]
        for _,path in ipairs({r.mesh or '',r.physics or ''}) do
            if path~='' and not asset(path) then return path end
        end
        if (r.anim or '')~='' and not class(r.anim) then return r.anim end
        for _,m in ipairs(r.mats or {}) do if not asset(m.path) then return m.path end end
    end
end

-- o: log (the [CH] lines), hook(path, callback) registers a post-hook on path and raises when it cannot, native(name)
-- loads a DLL export (package.loadlib's answers; nil without the native part).
function Stage.new(o)
    local log=o.log
    local self={}
    local at -- The address of the stage the kept values belong to.
    local kept,put,shown -- EVE's values before the first row, the values the last swap left, the id shown.
    local hooked,tried=false,nil
    -- The stage pose works on (its address), Menu_Start played on it, Menu_Loop played or seen on it, PlayShow refused.
    local posed,started,looped,refused
    local pin,unpinned -- Doro.spawn's camera while it holds the view; a pin refused on this entry (its why).
    local last,last_at -- The full name (class left out) and address of the stage the last walk found.
    -- The player's world's address, or nil (no player: no filter).
    local function here()
        local ok,a=pcall(function() return U.address(UE.GetPlayer():GetWorld()) end)
        return ok and a or nil
    end
    -- The last stage found, while that name still holds an object at that address.
    local function again()
        local s=last and valid(StaticFindObject(last))
        if s and U.address(s)==last_at then return s end
    end
    -- The stage, or nil and why.
    local function find()
        local s=again()
        if s then return s end
        local world,list=here(),{}
        U.each(FindAllOf and FindAllOf(Stage.CLASS) or {},function(_,a)
            a=valid(a)
            if a and (not world or U.address(a:GetWorld())==world) then list[#list+1]=a end
        end)
        if #list>1 then return nil,Stage.TWO end
        s=list[1]
        if not s then return nil,Stage.NONE end
        last,last_at=text(s:GetFullName()):match('^%S+ (.+)$'),U.address(s)
        return s
    end
    -- Once a Lua load. A failed try is logged once and not tried again on the same stage (its full name holds its
    -- map): a RegisterHook that misses walks every object, 25 to 35 ms (world/maps/matrix13/level/drone.lua).
    local function hook(s)
        if hooked then return end
        local map=text(s:GetFullName())
        if tried==map then return end
        tried=map
        local ok,e=pcall(o.hook,Stage.HOOK,self.rebuilt)
        hooked=ok
        if not ok then log('stage: no rebuild hook in this map: '..tostring(e)) end
    end
    -- The stage's claim on the real size dropped, when it holds one.
    local function unsize()
        for _,who in ipairs(Skel.claims()) do
            if who==Stage.WHO then
                local ok,line=Skel.release(Stage.WHO)
                if not ok then log('stage: '..line) end
                return
            end
        end
    end
    local function forget()
        at,kept,put,shown=nil,nil,nil,nil
        unsize()
    end
    -- The real size for row shown on p: claimed with resize=true, else dropped.
    local function size(row,p)
        if not row.resize then return unsize() end
        local ok,line=Skel.claim(Stage.WHO,valid(p.body.SkeletalMesh))
        log('stage '..row.id..': '..(ok and line or 'real size not on: '..line))
    end
    -- The hair bodies below the head kinematic on the body (see Stage.HEAD); a refusal is logged.
    local function still(body,id)
        local ok,why=pcall(function() body:SetAllBodiesBelowSimulatePhysics(FName(Stage.HEAD),false,true) end)
        if not ok then log('stage '..id..': hair physics not stilled: '..tostring(why)) end
    end
    local function swap_now(p,row)
        local t=target(row,kept)
        local lost=missing(t)
        if lost then return false,name_of(lost)..' is missing on this PC' end
        local ok,e=pcall(function() for _,k in ipairs(ORDER) do write(p[k],t[k]) end end)
        if not ok then
            local back,missed=pcall(function()
                for _,k in ipairs(ORDER) do
                    local rec={}
                    for f in pairs(t[k]) do rec[f]=kept[k][f] end
                    write(p[k],rec)
                end
            end)
            forget()
            log(string.format('stage %s failed: %s; %s',row.id,tostring(e),back and "EVE's own look back"
                or "EVE's own look not given back: "..tostring(missed)))
            return false,'the menu stage could not show '..row.name..': '..tostring(e)
        end
        put=read_all(p)
        still(p.body,row.id)
        return true
    end
    -- row on p over kept. Every asset is checked first and looked up once. A failing call writes kept back on what
    -- the swap writes.
    local function swap(p,row)
        memo={}
        local ok,a,b=pcall(swap_now,p,row)
        memo=nil
        if not ok then error(a,0) end
        return a,b
    end
    -- A kept value back on each field that the swap changed and that still holds what it put.
    local function give_back(p)
        local now=read_all(p)
        for _,k in ipairs(ORDER) do
            local rec={}
            for _,f in ipairs(FIELDS) do
                if not same(kept[k][f],put[k][f]) and same(now[k][f],put[k][f]) then rec[f]=kept[k][f] end
            end
            write(p[k],rec)
        end
    end
    local exports,said={},{}
    local queue -- The warm-up's paths left (see warm).
    local entered,retry,ticked=false,false,false -- Our entry is on, a leave waits, the first tick ran.
    -- The DLL's answer word, or nil and why. A missing export is logged once.
    local function ask(which)
        local name='coop_stage_'..which
        if exports[name]==nil then
            local f,why
            if o.native then f,why=o.native(name) end
            exports[name]=type(f)=='function' and f or false
            if not exports[name] and not said[name] then
                said[name]=true
                log('stage: the native part has no '..name..' ('..tostring(why)..')')
            end
        end
        if not exports[name] then return nil,'the native part has no '..name end
        local n=select('#',exports[name](0,0,0,0,0,0,0,0))
        if Stage.ANSWERS[n] then return Stage.ANSWERS[n] end
        return nil,name..' answered '..n
    end
    -- EVE's entry and off: her kept look back on the stage.
    function self.off()
        if not kept then return true,'EVE is on the menu stage.' end
        local s=again()
        local p=s and U.address(s)==at and parts(s)
        local ok,why=true,nil
        if p then
            ok,why=pcall(give_back,p)
            local reset,lost=pcall(function() p.body:ResetAllBodiesSimulatePhysics() end)
            if not reset then log('stage off: hair physics not reset: '..tostring(lost)) end
        end
        forget()
        if not p then
            log('stage off: the stage went with its map: nothing to give back')
        elseif not ok then
            log('stage off: '..tostring(why))
            return false,"EVE's own look not given back on the menu stage: "..tostring(why)
        else log("stage off: EVE's own look back") end
        return true,'EVE is on the menu stage.'
    end
    -- The row id on the stage EVE; 'eve' gives her own look back, then, while our entry is on, SB dresses her again.
    function self.show(id)
        if id=='eve' then
            local ok,line=self.off()
            if ok and entered then
                local a,why=ask('dress')
                if a~='on' and a~='entering' then log('stage eve: not dressed again: '..tostring(a or why)) end
            end
            return ok,line
        end
        local row=Roster.get(id)
        if not row then return false,'no character '..tostring(id) end
        local s,none=find()
        if not s then return false,none end
        hook(s)
        local p,lack=parts(s)
        if not p then return false,'the menu stage has no '..lack end
        local addr=U.address(s)
        if kept and at~=addr then
            forget()
            log('stage: a new stage; the kept look went with the old one')
        end
        local first=not kept
        if first then at,kept=addr,read_all(p) end
        local ok,why=swap(p,row)
        if not ok then
            if first then forget() end
            log('stage '..id..' refused: '..why)
            return false,why
        end
        shown=id
        log('stage: '..id..' shown')
        size(row,p)
        return true,row.name..' is on the menu stage. coop character stage off gives EVE back.'
    end
    -- The view held by our camera at the camera manager's view now (see Stage.SHOWS). A refusal is logged once per entry.
    local function pin_view(s)
        if pin or unpinned then return end
        local ok,why=pcall(function()
            local pc=assert(U.controller(),'no player controller')
            local m=assert(valid(pc.PlayerCameraManager),'no camera manager')
            local at,r=U.value_of(m:GetCameraLocation()),U.value_of(m:GetCameraRotation())
            local fov=U.value_of(m:GetFOVAngle())
            local d=Doro.spawn(s:GetWorld(),{X=at.X,Y=at.Y,Z=at.Z},{Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},{camera=true})
            pin=d
            d.mesh:SetFieldOfView(fov)
            pc:SetViewTargetWithBlend(d.actor,0,0,0,false)
            log(string.format('stage: view pinned at %.0f %.0f %.0f pitch %.1f yaw %.1f, FOV %.1f',at.X,at.Y,at.Z,r.Pitch,
                r.Yaw,fov))
        end)
        if ok then return end
        unpinned=tostring(why)
        log('stage: view not pinned: '..unpinned)
        if pin then pcall(Doro.remove,pin); pin=nil end
    end
    -- Our camera gone; the view back to the stage (the pawn without one) with blend 0 while our camera holds it.
    local function unpin()
        local d=pin
        if not d then return end
        pin=nil
        local ok,why=pcall(function()
            local pc=U.controller()
            local view=pc and valid(pc:GetViewTarget())
            if not (view and Doro.same(view,d.path)) then return end
            pc:SetViewTargetWithBlend(again() or pc:K2_GetPawn(),0,0,0,false)
        end)
        if not ok then log('stage: view not given back: '..tostring(why)) end
        pcall(Doro.remove,d)
    end
    -- After our entry, which runs no SB menu page: Menu_Start, then Menu_Loop once Start is over, then nothing more on
    -- that stage until the next entry: Menu_Loop goes on by itself, a new PlayShow would start it again. Called again
    -- while the stage is entered. A refused PlayShow is logged once and not tried again on that stage.
    function self.pose()
        local s,none=find()
        if not s then return false,none end
        local addr=U.address(s)
        if posed~=addr then
            unpin()
            posed,started,looped,refused,unpinned=addr,false,false,nil,nil
        end
        if refused then return false,refused end
        if looped then return true end
        for _,tag in ipairs(Stage.SHOWS) do
            if s:IsPlayingShow(FName(tag)) then
                looped=tag==Stage.SHOWS[2]
                if looped then pin_view(s) end
                return true
            end
        end
        local tag=Stage.SHOWS[started and 2 or 1]
        if not s:PlayShow(FName(tag),{bBlendCamera=false},true) then
            refused='the menu stage did not play '..tag
            log('stage: '..refused)
            return false,refused
        end
        started,looped=true,started
        log('stage: '..tag..' played')
        -- A show start may put the stage's physics back: the shown row's hair bodies stilled again.
        local body=shown and addr==at and valid(s.MeshBody)
        if body then still(body,shown) end
        if looped then pin_view(s) end
        return true
    end
    -- NotifyBP_SetupTarget's post-hook: SB has just rebuilt the stage EVE. A field that no longer holds what the swap
    -- put is SB's new value: it is kept in place of the old one, so a later off writes the rebuilt look back.
    -- studio: the hook's context (the stage SB rebuilt).
    function self.rebuilt(studio)
        if not shown then return end
        local s=valid(studio)
        local p=s and U.address(s)==at and parts(s)
        if not p then return end
        local now=read_all(p)
        for _,k in ipairs(ORDER) do
            for _,f in ipairs(FIELDS) do
                if not same(now[k][f],put[k][f]) then kept[k][f]=now[k][f] end
            end
        end
        local id=shown
        local ok,why=swap(p,Roster.get(id))
        if ok then log('stage: '..id..' shown again after SB rebuilt the stage')
        else
            forget()
            log('stage: '..id..' not shown again after SB rebuilt the stage: '..why)
        end
    end
    -- coop character stage on: SB's menu stage entered from the DLL. A new entry plays the menu show from its start.
    function self.enter()
        local a,why=ask('enter')
        if a=='on' or a=='entering' then
            if not entered then posed=nil end
            entered=true
            log('stage: entered ('..a..')')
            return true,'The menu stage is on. coop character stage off closes it.'
        end
        if a=='busy' then return false,Stage.BUSY end
        if a=='missing' then return false,Stage.MISSING end
        return false,a=='off' and REFUSED or why or ('coop_stage_enter answered '..tostring(a))
    end
    -- Our entry ended on the DLL's fault: the stage stays until SB's own menu leaves it.
    local function stuck()
        log('stage: the native part stopped while the stage was entered: open and close the game menu to leave it')
        if o.stuck then o.stuck() end
    end
    -- The creator's warm-up: the assets of the rows ids, in that order, looked up one a tick (Wear.load: LoadAsset
    -- for one not in memory), so a swap finds them loaded instead of loading them at once.
    -- shortcut: nothing holds them, the next garbage collection can unload one not shown; root them if swaps still load.
    function self.warm(ids)
        local seen={}
        queue={}
        for _,id in ipairs(ids) do
            local row=Roster.get(id)
            for _,x in ipairs(row and paths(row) or {}) do
                local key=type(x)=='table' and 'class '..x.class or x
                if not seen[key] then seen[key]=true; queue[#queue+1]=x end
            end
        end
    end
    -- The DLL's leave. wait: asked again at each tick.
    function self.leave()
        unpin()
        queue=nil
        local a,why=ask('leave')
        if a=='off' and entered then stuck() end
        retry=a=='wait'
        if a=='wait' then return true,'The menu stage closes once its view switch is done.' end
        entered=false
        if a=='leaving' then log('stage: left'); return true,'The menu stage closes.' end
        if a=='idle' then return true,'The menu stage is not on.' end
        return false,a=='off' and REFUSED or why or ('coop_stage_leave answered '..tostring(a))
    end
    -- coop character stage off and coop off: EVE's look back on the stage, then the leave.
    function self.close()
        local ok,line=self.off()
        if not o.native then return ok,line end
        local left,why=self.leave()
        if not ok then return false,line end
        return left,left and line..' '..why or why
    end
    -- The characters tick (characters/wiring.lua wraps wear's).
    function self.tick()
        if not ticked then
            ticked=true
            local a=ask('state')
            if a=='on' or a=='entering' then
                log('stage: still entered from an earlier Lua load ('..a..'): leaving it')
                self.leave()
                return
            end
        end
        if retry then self.leave() return end
        if queue then
            local x=table.remove(queue,1)
            if #queue==0 then queue=nil end
            -- A failed load is the swap's to report (missing); it never stops this tick or an enter.
            pcall(function() if type(x)=='table' then Wear.class_of(x.class) else Wear.load(x) end end)
        end
        if entered then
            local a=ask('state')
            if a=='on' then self.pose()
            elseif a~='entering' then
                if a=='off' then stuck() end
                unpin() -- SB's own exit or a map change: SB moved the view itself.
                entered=false
            end
        end
    end
    return self
end
return Stage
