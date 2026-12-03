-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's copy of eve/wear.lua's SBHair swap (November 2026), cut to the closet's hair and ponytail: its own from then on.
-- Stellar Closet's head part (closet/dress.lua's o.head): the Head tab's Hair and Ponytail fits (closet/fits.lua) worn
-- on EVE's own head components, display only. Her equipment, saves and the Hair Salon are never read or written.
--   SBHair: a hair fit's mesh, its AnimBP class (a stock row's AnimAssetPath, a pack's AnimationBP), its physics asset
--     (a cut hair's PhysicsAsset; else the mesh's own, as the game sets it), its variant's materials (each slot the
--     game overrode gets the new mesh's own when the variant names none) and a stock row's rotation. A pack hair's
--     transform stays as the component has it.
--   SBPonytail: one ponytail at a time. A stock hair brings its own (SB.Ponytail_Short when the game's ponytail is the
--     short mesh, else SB.Ponytail_Long) in the hair's variant (salon colour) when the hair has colour controls
--     (Fits.follows; under a cut hair its own variant); a picked ponytail wins; a pack hair, a
--     stock hair with HidePonytail and SB.Ponytail_None hide it. Its cloth collision is the hair's (or ponytail's)
--     PonyPhysics, else the body's, set when it resolves.
--   SBPonytailShort: hidden while the closet holds the ponytail (no stock row puts a mesh there).
--   Mesh_Face: a Face fit's mesh and materials (every slot of the new mesh painted, as SBHair). Its pose setup is left
--     as it is (see below). A face mesh on another skeleton than the body mesh's is worn and said once per wear
--     (closet.head.face_rig).
--   Eyes: a colour-only part on Mesh_Face (no call here): parts() lists it with the slots its controls paint (4 and 7
--     on EVE's own face), the options layer paints them. Only while the face worn is EVE's own (eyes_locked); else
--     left unworn (unworn()) and logged once per wear.
--   SBAccSlot1: an EarringL fit's mesh, AnimBP class (a stock row's AnimAssetPath) and physics asset by SBHair's rule.
--     A pack earring that names no AnimBP takes the AnimAssetPath of SB's own earring row whose folder holds its mesh's
--     skeleton (SrPoolStrange's Bayonetta earrings on ACC_EAR_01M_Skeleton take ACC_EAR_01M_AnimBP, probe 8 on 3 Dec
--     2026). With none, its pieces flashed around her face and chest for a frame (Schizo's game check, 3 Dec 2026).
--     An EarringL fit with no mesh (closet/head/stock.lua's EARRING_NONE, a preset's empty earring slot) hides it by
--     SetVisibility: SB's own earring stays on it unseen until the piece goes (give_back shows it again).
--   Glasses, Headwear, Mask: one component each that the closet makes (closet/head/made.lua): on the head socket, or
--     master-posed to her body for a piece on the body mesh's skeleton. A new piece in the slot makes a new one and
--     destroys the last (never two of one slot, no material of the last). It has no game original: taking it off,
--     coop closet off, coop off and a new EVE destroy it. The line names its mesh, so the next Lua load (restore)
--     sweeps a leftover by the closet's component tag and that mesh before the dress wears the kept look again.
--     A Glasses fit with no mesh (closet/head/stock.lua's FACE_NONE, a preset's empty face accessory slot) makes none:
--     it hides SB's own face accessory, each skinned component of hers that wears a stock Glasses fit's mesh and is
--     neither one of her named components nor tagged as the closet's, at the wear and again each second (SB makes a
--     new one at each equip). Another choice, give_back, coop closet off and coop off show them again.
--     shortcut: a Lua reload while one is hidden leaves it hidden until SB equips again or the kept look hides it
--     again; write them in line() if that shows in game.
-- Giving a component back puts the game's own mesh, AnimBP class and materials back: none clears the class and the
-- closet's material overrides.
-- Before the first change the game's own pieces are read (line(), which the dress writes as field 6 of
-- coop-closet.txt before each wear), so give_back, coop off and the next Lua load (restore) put them back.
-- Once a second (tick), unless the game is paused or shows one of its screens: a worn component the game changed (the
-- salon, photo mode, a map load: a new EVE's components) for 2 s takes the game's new look as the one to give back and
-- gets the closet's piece again. FIGHT: something outside that undoes every re-wear makes the closet leave it until the
-- next wear. A closet change never counts.
--
-- The game's parts (SB-Win64-Shipping.exe, build 26123051, read 27 Nov 2026):
--   USkinnedMeshComponent.SetSkeletalMesh(NewMesh, bReinitPose): native entry 0x14665f1e0 (name 0x14665be90), exec
--     0x14492a420 calls vtable +0x910 (mesh, bReinitPose). The equip step FUN_1424c12e0 calls +0x910 with (mesh, 1).
--   USkinnedMeshComponent.SetPhysicsAsset(NewPhysicsAsset, bForceReInit): entry 0x14665f1a0 (name 0x14665bee0), exec
--     0x14492aea0 calls vtable +0x908. FUN_1424c12e0 sets it to the new mesh's own physics asset (mesh +0x178), else
--     "{0}/{1}_PhysicsAsset.{2}_PhysicsAsset'" (0x145c6eda0; {0} the mesh path before its last '/', FUN_142903b70;
--     {1} {2} its name, FUN_142910780) when it loads (FUN_14213a310), else none. The closet does the same.
--   USkeletalMeshComponent.SetAnimClass(NewClass): entry 0x146659ae0 (name 0x1466542d8), exec 0x144920a70 calls
--     vtable +0xa08. FUN_1424c12e0 sets a row's AnimAssetPath class through FUN_14411af10.
--   USceneComponent.K2_SetRelativeRotation(NewRotation, bSweep, SweepHitResult, bTeleport): entry 0x14664bb90 (name
--     0x1466487c0), exec 0x14490f950.
--   SB's earring and face accessory (read 30 Nov 2026): the studio copy FUN_141cab890 clears mesh slot 9
--     (ESBSkelMeshSlot Accessory1) when EVE has no ESBEquipType 10 (earring) and slot 10 (Accessory2) when she has no
--     type 11 (face accessory), through FUN_14c891900. The per-slot apply FUN_1424c12e0 makes a slot's component when
--     its record (owner +0x2e0, stride 0x2f0) has none (+0x28) with FUN_14213a400 (an object made with the slot owner
--     as its outer), writes the slot byte at component +0x1340 (no reflected name: Lua cannot read it) and never
--     writes bVisible or bHiddenInGame. So a closet SetVisibility(false) survives SB's equip on a kept component
--     (SBAccSlot1); a made one (the face accessory) is new at each equip and is hidden again by the watchdog.
--   USceneComponent.SetVisibility(bNewVisibility, bPropagateToChildren): entry 0x14664bca0 (name 0x1461b8380), exec
--     0x14490b360 -> FUN_14410dfb0. How the game hides the ponytail: FUN_14203bb10 stores bHidePonyTail (character
--     +0x2f88, property params 0x145d7a840; IsHidePonyTail exec 0x1426853f0 reads it) and calls FUN_14410dfb0(slot 3's
--     component, visible, 1): SetVisibility(visible, false) on SBPonytail. The equip step FUN_141caddf0 then skips the
--     ponytail row while that flag is set. The closet calls SetVisibility itself and leaves the flag alone.
--   The ponytail length: FUN_141caddf0 reads game option 0x58 ('X') for a row of type 6 (Ponytail) and loads the row
--     "%s_Short" when it is 1; that row is type 6 too, so both lengths go on slot 3 (SBPonytail). FUN_1424c12e0 marks
--     the short one by the mesh name "CH_P_EVE_Hair_PonyTail_Short" (0x145c6ebe8, manager +0x5f4). Type 7
--     (PonytailShort, slot 4 by FUN_141a2d790) is in no row of SB/Content/Local/Data/EquipmentTable.uasset: nothing
--     drives SBPonytailShort. The closet tells the length by that mesh name on the game's own SBPonytail.
--   The ponytail collision: after a mesh change on slot 0, 2 or 3 FUN_1424c12e0 builds
--     "{0}/{1}_PonytailPhysicsAsset.{2}_PonytailPhysicsAsset" (0x145c6edf0; {0} the body mesh's path before its last
--     '/', FUN_1429039f0; {1} {2} its name, FUN_142910570) and gives it to FUN_14411e0f0(SBPonytail, asset), which
--     writes USkeletalMeshComponent.OverrideClothPhysicsAsset (+0xdd8, property params 0x1466556b8) and recreates the
--     cloth when it has one (else marks +0xde0 for later). The closet writes that property, before SetSkeletalMesh,
--     as online/partner/puppet.lua does (the cloth made by a new mesh takes it).
--   FUN_1424c12e0's AnimBP class (FUN_14411af10) and physics asset steps run for any slot: SBAccSlot1 takes both.
--   A face swap and its morph targets (read 27 Nov 2026): USBSkeletalMeshComponent's SetSkeletalMesh 0x14411a4f0
--     (vtable +0x910) returns first when the mesh is the one at +0x568, else calls the base 0x144128b60, which empties
--     two arrays at +0x728 and +0x738 (names unread) while registered, then empties the map at +0xec8: the one
--     SetMorphTarget (USkeletalMeshComponent native entry 0x146659b90, exec 0x14491f120 -> FUN_14411b400) writes, by
--     morph name. So a morph weight set by name before the swap does not survive it; who sets Mesh_Face's again is
--     unread.
--   How Mesh_Face follows the body: unread. FUN_1424b7a90 and FUN_1420c0ba0 master-pose (FUN_144129240) and attach
--     only the slot record components (actor +0x2e0 records, made by FUN_14213a400), as FUN_1424c12e0 does; probe 8
--     read no MasterPoseComponent and no AnimClass on Mesh_Face. The closet changes neither.
local UE=require('UEHelpers')
local U=require('core.unreal')
local Doro=require('core.actors')
local Dress=require('closet.dress')
local Fits=require('closet.fits')
local Slots=require('closet.slots')
local Made=require('closet.head.made')
local valid,value_of,each,text,find=U.valid,U.value_of,U.each,U.text,U.find
local Head={}
-- An outside fight, copy of closet/dress.lua's Dress.FIGHT: this many re-wears within this many seconds.
Head.FIGHT={mixes=5,within=15}
local CLASS,PHYSICS='/Script/Engine.AnimBlueprintGeneratedClass','/Script/Engine.PhysicsAsset'
local MATERIAL,MID='/Script/Engine.MaterialInterface','/Script/Engine.MaterialInstanceDynamic'
local SKINNED='/Script/Engine.SkeletalMeshComponent'
local HAIR,PONY,SHORT='SBHair','SBPonytail','SBPonytailShort' -- Mesh slots Hair1, Ponytail, PonytailShort.
local FACE,ACC1='Mesh_Face','SBAccSlot1' -- Probe 8: EVE's face, and the earrings' component (socket Bip001-Head).
-- Slots worn on a component the closet makes (closet/head/made.lua): its part is named after the slot.
Head.MADE={Glasses=true,Headwear=true,Mask=true}
local NAMES={HAIR,PONY,SHORT,FACE,ACC1,'Glasses','Headwear','Mask'}
local KNOWN={[HAIR]=true,[PONY]=true,[SHORT]=true,[FACE]=true,[ACC1]=true}
-- The component each head slot wears on. Eyes paints Mesh_Face (no mesh of its own).
local COMPONENT={Hair=HAIR,Ponytail=PONY,Face=FACE,Eyes=FACE,EarringL=ACC1,Glasses='Glasses',Headwear='Headwear',
    Mask='Mask'}
-- The components that take an AnimBP class and the game's physics asset rule (FUN_1424c12e0 does both on any slot).
local RIGGED={[HAIR]=true,[ACC1]=true}
local Stock=require('closet.head.stock')
local LONG_ID,SHORT_ID='SB.Ponytail_Long','SB.Ponytail_Short'
local SHORT_MESH='CH_P_EVE_Hair_PonyTail_Short'

local function name_of(path) return (path or ''):match('[^./]+$') or '' end
local path_of=Made.path_of
local function mesh_of(c) local m=valid(c.SkeletalMesh); return m and path_of(m) or nil end
local function visible(c) return c:IsVisible()==true end
local function her() return U.her(valid(UE.GetPlayer())) end
local function rotation_of(c)
    local r=value_of(c.RelativeRotation)
    return r and {Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} or nil
end
local function same_rotation(a,b)
    return a and b and a.Pitch==b.Pitch and a.Yaw==b.Yaw and a.Roll==b.Roll or a==b
end
-- EVE's head components by name (eve/wear.lua's component, for NAMES). names: {[known name]=component name} for an
-- actor whose components are named otherwise (the studio's, Head.new's o.names); none: EVE's own names.
local function components(eve,names)
    local known={}
    for n in pairs(KNOWN) do known[names and names[n] or n]=n end
    local out={}
    each(eve:K2_GetComponentsByClass(find(SKINNED)),function(_,c)
        c=valid(c)
        local n=c and known[text(c:GetFName())]
        if n and not out[n] then out[n]=c end
    end)
    return out
end
-- An asset of a class by path (closet/dress.lua's resolve: a mod pack's asset too), or nil.
local function resolve(path,class)
    local o=path and path~='' and Dress.resolve(path)
    return o and o:IsA(find(class)) and o or nil
end
-- An AnimBP class: in memory, else its Blueprint's package loaded (eve/wear.lua's class_of), else through the asset
-- registry (closet/dress.lua's resolve: a mod pack's package). path: the class (..._C, the stock rows' AnimAssetPath)
-- or the Blueprint's asset path, as packs name their AnimationBP (the BG3 hair packs: "<pack>_AnimBP.<pack>_AnimBP";
-- cutting two characters off that, as this did, named nothing: "is missing on this PC" in game, 27 Nov 2026).
local function class_of(path)
    local cls=path:match('_C$') and path or path..'_C'
    local bp=cls:sub(1,-3)
    -- Round 21: a Blueprint in Dress.GONE (Dress.resolve's load found nothing) is never looked up or loaded again; three
    -- lookups of a class not in memory each walked and loaded before. Review of round 21: a class not in after its
    -- async wait (Dress.LATE, closet/equip/studio.lua's warm) is found once it is in (Dress.resolve), never loaded.
    if Dress.GONE[bp] then return nil end
    if Dress.LATE[cls] then return resolve(cls,CLASS) end
    local c=resolve(cls,CLASS)
    if c then return c end
    pcall(LoadAsset,bp)
    c=resolve(cls,CLASS)
    if c then return c end
    pcall(Dress.resolve,bp)
    return resolve(cls,CLASS)
end
-- A run-time material (a dynamic instance) as the asset it was made from, up to 4 levels (eve/wear.lua's base_of).
local function base_of(m)
    for _=1,4 do
        local parent=m:IsA(find(MID)) and valid(m.Parent)
        if not parent then return m end
        m=parent
    end
    return m
end
-- A hair mesh's physics asset by the game's name when the mesh has none (FUN_1424c12e0's format, see the header).
local function named_physics(path)
    local dir,name=(path or ''):match('^(.*)/([^/]+)%.[^/]*$')
    return dir and dir..'/'..name..'_PhysicsAsset.'..name..'_PhysicsAsset' or nil
end
-- The ponytail collision the game names from the body mesh (see the header), or nil. body: the body component.
local function body_collision(body)
    body=valid(body)
    local package=(body and mesh_of(body) or ''):match('^(.-)%.') or ''
    local dir,name=package:match('^(.*)/([^/]+)$')
    return dir and dir..'/'..name..'_PonytailPhysicsAsset.'..name..'_PonytailPhysicsAsset' or nil
end

-- The game's own look of component n: {mesh=, anim=, physics= (SBHair, SBAccSlot1), rotation= (SBHair), visible=,
-- cloth= (the ponytails), materials={{slot=, object=, path=, base=}}} (Mesh_Face: its mesh and materials). was: the
-- piece the closet wore there, when the game set something since: what still holds the closet's put keeps the game's
-- one read before (eve/wear.lua's rule).
local function read(c,n,was)
    local before=was and was.own
    local own={materials={},mesh=n~=SHORT and mesh_of(c) or nil}
    if n==PONY or n==SHORT or n==ACC1 then
        own.visible=visible(c)
        if before and was.visible==own.visible then own.visible=before.visible end
    end
    if n==SHORT then return own end
    if RIGGED[n] then
        local anim,physics=valid(c.AnimClass),valid(c.PhysicsAssetOverride)
        own.anim,own.physics=anim and path_of(anim) or '',physics and path_of(physics) or ''
        if before and own.anim==was.anim then own.anim=before.anim end
        if before and own.physics==was.physics then own.physics=before.physics end
        if n==HAIR then
            own.rotation=rotation_of(c)
            if before and was.rotation and same_rotation(own.rotation,was.rotation) then
                own.rotation=before.rotation
            end
        end
    elseif n==PONY then
        local cloth=valid(c.OverrideClothPhysicsAsset)
        own.cloth=cloth and path_of(cloth) or ''
        if before and was.cloth and own.cloth==was.cloth then own.cloth=before.cloth end
    end
    each(c.OverrideMaterials,function(index,m)
        m=valid(m)
        local path=m and path_of(m)
        if m and not (before and was.put[path]) then
            own.materials[#own.materials+1]={slot=index-1,object=m,path=path,base=path_of(base_of(m))}
        elseif m then
            for _,b in ipairs(before.materials) do if b.slot==index-1 then own.materials[#own.materials+1]=b end end
        end
    end)
    return own
end

-- The game's own look back on component n. Returns what could not be put back, as words; raises when its mesh does
-- not load or a call fails. SetPhysicsAsset(nil) clears the override (UE4SS passes nil as a null object).
local function give_back(c,n,own)
    local missed={}
    if n==SHORT then c:SetVisibility(own.visible==true,false); return missed end
    if n==PONY then
        local cloth=own.cloth~='' and resolve(own.cloth,PHYSICS) or nil
        local now=valid(c.OverrideClothPhysicsAsset)
        if (now and path_of(now) or '')~=own.cloth then c.OverrideClothPhysicsAsset=cloth end
    end
    local mesh=own.mesh and assert(Dress.usable(own.mesh),name_of(own.mesh)..' cannot be loaded')
    -- None: the component had no mesh (SBAccSlot1 with no earring). The same mesh again changes nothing: both
    -- SetSkeletalMesh bodies (0x14411a4f0, base 0x144128b60) return first when it is the one at +0x568.
    c:SetSkeletalMesh(mesh,true)
    if RIGGED[n] then
        -- None: the class cleared (SetAnimClass's body 0x14411af10 writes a null class to AnimClass +0x888).
        local anim=own.anim~='' and class_of(own.anim)
        if anim or own.anim=='' then c:SetAnimClass(anim or nil) else missed[#missed+1]=name_of(own.anim) end
        local physics=own.physics~='' and resolve(own.physics,PHYSICS) or nil
        if own.physics~='' and not physics then missed[#missed+1]=name_of(own.physics) end
        c:SetPhysicsAsset(physics,false)
    end
    -- A slot the closet painted that the game had not overridden: the mesh's own material again, else no override
    -- (SetMaterial exec 0x1448f4c20 -> vtable +0x590, 0x1440df060: a null material is written to OverrideMaterials
    -- +0x538 as it is).
    local had,mine={},{}
    for _,m in ipairs(own.materials) do had[m.slot]=true end
    if mesh then each(mesh.Materials,function(index,s) mine[index-1]=valid(value_of(s).MaterialInterface) end) end
    local painted={}
    each(c.OverrideMaterials,function(index,m)
        if valid(m) and not had[index-1] then painted[#painted+1]=index-1 end
    end)
    for _,slot in ipairs(painted) do c:SetMaterial(slot,mine[slot]) end
    for _,m in ipairs(own.materials) do
        local material=m.object and Doro.same(m.object,m.path) or resolve(m.base,MATERIAL)
        if material then c:SetMaterial(m.slot,material) else missed[#missed+1]='slot '..m.slot..' '..m.base end
    end
    if n==HAIR and own.rotation and not same_rotation(rotation_of(c),own.rotation) then
        c:K2_SetRelativeRotation(own.rotation,false,{},false)
    end
    if n==PONY then c:SetVisibility(own.visible==true,false) end
    if n==ACC1 and own.visible~=nil and visible(c)~=own.visible then c:SetVisibility(own.visible,false) end
    return missed
end

-- field 6 of coop-closet.txt (line): EVE's path, then per component '|<name>;<mark>;<mesh>;<anim>;<physics>;
-- <slot>=<base>,...;<visible 1|0>;<cloth>;<pitch>,<yaw>,<roll>', '' for none: the game's own pieces with a mark, '+'
-- when the closet wears a piece there, '-' when it hides it, '' when it leaves it. The dress writes it before each
-- wear and again after a head wear that went on, so the marks are the worn ones.
-- shortcut: a crash between the first write and the second leaves that wear's components unmarked (left at the next
-- load); write the marks before the calls if that shows in game.
local function encode(n,state,own)
    local mats={}
    for _,m in ipairs(own.materials) do mats[#mats+1]=m.slot..'='..m.base end
    local r=own.rotation
    return table.concat({n,state,own.mesh or '',own.anim or '',own.physics or '',table.concat(mats,','),
        own.visible==nil and '' or own.visible and '1' or '0',own.cloth or '',
        r and r.Pitch..','..r.Yaw..','..r.Roll or ''},';')
end
local function decode(entry)
    local f={}
    for x in (entry..';'):gmatch('([^;]*);') do f[#f+1]=x end
    local own={mesh=f[3]~='' and f[3] or nil,anim=f[4] or '',physics=f[5] or '',materials={},cloth=f[8] or ''}
    for slot,base in (f[6] or ''):gmatch('(%d+)=([^,]+)') do
        own.materials[#own.materials+1]={slot=tonumber(slot),base=base}
    end
    if f[7]~='' then own.visible=f[7]=='1' end
    local p,y,r=(f[9] or ''):match('^([^,]+),([^,]+),([^,]+)$')
    if p then own.rotation={Pitch=tonumber(p),Yaw=tonumber(y),Roll=tonumber(r)} end
    return f[1],f[2] or '',own
end

-- The material slots a colour-only part paints, from its controls (MaterialIndices, else MaterialIndex):
-- {[index]=slot id}.
-- A hair fit's parts turned off (closet/head/parts.lua): the options layer's toggles of it (on: {[fit]={[slot]=
-- shown}}, closet/options.lua's toggles()), else its pack's defaults. Sorted slot indices.
local function parts_off(f,id,on)
    local out={}
    for i,shown in pairs(on[id] or f.Toggles or {}) do if shown==false then out[#out+1]=i end end
    table.sort(out)
    return out
end
-- Every material section of c shown, then each slot of off hidden (closet/dress.lua's show_only, every LOD). Read in
-- Ghidra (build 26123051, 1 Dec 2026): ShowAllMaterialSections native entry 0x14665f230 (name 0x14665bb60), exec
-- 0x144927630; ShowMaterialSection entry 0x14665f240 (name 0x14665bad8), exec 0x144927700.
local function cut(c,count,off)
    local show={}
    for i=0,count-1 do show[i]=true end
    for _,i in ipairs(off) do show[i]=nil end
    Dress.show_only(c,count,show)
end
local function slots_of(f,slot)
    local out={}
    for _,list in pairs(type(f.Controls)=='table' and f.Controls or {}) do
        for _,c in ipairs(type(list)=='table' and list or {}) do
            for _,i in ipairs(type(c)=='table' and (c.MaterialIndices or {c.MaterialIndex}) or {}) do
                if math.type(i)=='integer' and i>=0 then out[i]=slot end
            end
        end
    end
    return out
end
-- Whether a face mesh is EVE's own (closet/head/stock.lua's FACE_MESH): her eyes' slots are only there.
local function own_face(path) return path~=nil and name_of(path)==name_of(Stock.FACE_MESH) end
-- Whether a mesh's skeleton is the body mesh's (body: the body component): true, false, or nil when either does not
-- read.
local function body_skeleton(body,mesh)
    local ok,theirs,ours=pcall(function()
        body=valid(valid(body).SkeletalMesh)
        return path_of(valid(mesh.Skeleton)),path_of(valid(body.Skeleton))
    end)
    if not (ok and theirs and ours) then return nil end
    return theirs==ours
end
-- Whether a mesh's skeleton is another than the body mesh's (both read; an unread one says no).
local function foreign(body,mesh) return body_skeleton(body,mesh)==false end

-- o: log (the [CL] lines), fits (closet/fits.lua: get), paused (no re-wear while true), clock (seconds), tell (main/
-- base.lua's M.tell: an on-screen text built from ui/text), her (the actor dressed, default EVE), body(actor) (its
-- body component, default actor.Mesh), names ({[known name]=component name}, default EVE's own). The Equipment page's
-- studio (BP_Studio_GameMenu_C) names them {SBHair='Mesh_Frindge',SBPonytail='Mesh_Ponytail',Mesh_Face=
-- 'Mesh_Face_Jali',SBAccSlot1='Mesh_Acc1'} and has no SBPonytailShort [V P3 log:104-125]. preload(paths, what) (or nil):
-- closet/wiring.lua's async route (closet/dress.lua's o.preload), its step or nil. frame (or nil): a number that
-- changes once a frame (closet/wiring.lua's, as closet/dress.lua's o.frame): self.held.
function Head.new(o)
    local log=o.log
    local her=o.her or her
    local body_of=o.body or function(eve) return eve.Mesh end
    local names=o.names
    local all=components
    local function components(eve) return all(eve,names) end
    local no_short_said=false
    local tell=o.tell or function() end
    local fits=o.fits or require('closet.fits')
    local paused=o.paused or function() return false end
    local clock=o.clock or os.clock
    local self={}
    -- By component name: {c=, c_path=, own=<read()'s>, worn=<the piece on it: {fit=, slot=, mesh=, hidden=, anim=,
    -- physics=, cloth=, rotation=, visible=, put=, count=, key=}>}. eve_path: the EVE they are on.
    local parts,eve_path={},nil
    local list={} -- The choices worn.
    -- The worn suit's row says bUseHidePonytail (the Bayonetta suits, probe 9): the game hides her ponytail under
    -- it.
    local hide_pony=false
    local due,wrong,fights,stopped,applied=0,0,{},false,0
    -- Perf round 15: waiting: the step of the re-wear's preload (o.preload) going on; preloaded: that preload ended.
    local waiting,preloaded=nil,false
    local held_at=nil -- Perf round 18: the frame (o.frame) of the watchdog's last re-wear (self.held).
    local said={} -- Variant materials that did not load, said once.
    -- Hair parts: o.toggles (closet/options.lua's toggles()), o.read_parts(fit) (closet/head/parts.lua's read), and
    -- own_cut {c=, path=, sig=}: SB's own hair's parts this hid (parts_tick: EVE's head only).
    local toggles=o.toggles or function() return {} end
    local read_parts=o.read_parts
    local own_cut=nil
    local unworn={} -- 'fit:slot' -> slot: the choices of list the last wear left off (plan's skipped).
    local foreign_faces={} -- fit -> true: faces found on another skeleton (the menu's note).
    -- SB's face accessories hidden while a Glasses fit with no mesh is worn (hide_face): path -> component.
    local face_hidden,hide_face={},false
    -- Each face accessory of SB's on eve that shows, hidden (see the header). Returns how many.
    local function hide_faces(eve)
        local meshes,named={},{}
        for _,id in ipairs(fits.heads and fits.heads('Glasses') or {}) do
            local f=fits.get(id)
            if f and f.Origin=='original' and (f.Mesh or '')~='' then meshes[f.Mesh]=true end
        end
        for n in pairs(KNOWN) do named[names and names[n] or n]=true end
        local count=0
        each(eve:K2_GetComponentsByClass(find(SKINNED)),function(_,c)
            c=valid(c)
            if not c or named[text(c:GetFName())] or not meshes[mesh_of(c) or ''] or not visible(c) then return end
            if select(2,pcall(c.ComponentHasTag,c,FName(Made.TAG)))==true then return end -- The closet's own.
            c:SetVisibility(false,false)
            face_hidden[path_of(c)]=c
            count=count+1
        end)
        return count
    end
    local function show_faces()
        for path,c in pairs(face_hidden) do
            local cc=Doro.same(c,path)
            if cc then pcall(function() cc:SetVisibility(true,false) end) end
        end
        face_hidden={}
    end

    -- SB's face mesh on this EVE as first read (path), or nil. Game log b15: the studio's Mesh_Face_Jali read with no
    -- mesh gave none back on Face: None ('Mesh_Face shown back', then 'face no mesh'): a black face.
    local face_own=nil
    local reread_said=false
    -- The game's own look of each head component the closet does not wear (all again on a new EVE). keep: names left
    -- as read (the watchdog's re-wear).
    local function capture(eve,keep)
        local path=path_of(eve)
        if path~=eve_path then
            for n in pairs(Head.MADE) do if parts[n] then pcall(Made.destroy,parts[n].c) end end -- The old EVE's.
            parts,eve_path,face_own={},path,nil
        end
        for n,c in pairs(components(eve)) do
            local p=parts[n]
            if not p then parts[n]={c=c,c_path=path_of(c),own=read(c,n)}
            elseif not p.worn and not p.made and not (keep and keep[n]) then
                -- Game check of 68a56f21 (Schizo, 3 Dec 2026: a ponytail stayed after it was turned off): a wear took a
                -- closet hair off with other pieces kept on, the file's line read SB's look back at once (EVE_HR_01,
                -- the ponytail shown), then SB's salon put Poppin' Twin Tails on (SBHair EVE_HR_Nikke_06, SBPonytail
                -- hidden). The next closet hair gave back that earlier read: SB's ponytail showed over SB's hair. A
                -- component the closet does not wear is read again at each capture. keep: the watchdog's re-wear
                -- (dress_up's force), whose components still show the closet's pieces (tick read them with read's was).
                if not reread_said then
                    reread_said=true
                    log("head: SB's own look of a component the closet does not wear is read again before each wear")
                end
                p.c,p.c_path,p.own=c,path_of(c),read(c,n)
            end
        end
        -- SB's face kept from the first read that has one (no closet face on it then), for a Face: None.
        local f=parts[FACE]
        if f and not f.worn and f.own.mesh then face_own=face_own or f.own.mesh end
    end

    -- What each component should wear for list: {[name]={fit=, slot=, mesh=, anim=, physics=, rotation=, materials=,
    -- cloth=, hide=, eyes={fit=, slots=} (Mesh_Face), colour_only= (Mesh_Face for Eyes alone: no call)}}, or nil and
    -- why; then the choices left unworn: {{fit=, slot=, why=}} (never a false success: the rest is worn).
    local function plan(eve)
        local got,skipped={},{}
        local function skip(choice,why) skipped[#skipped+1]={fit=choice.fit,slot=choice.slot,why=why} end
        for _,choice in ipairs(list) do
            local fit=fits.get(choice.fit)
            if not fit then return nil,choice.fit..' is not installed' end
            if not COMPONENT[choice.slot] then skip(choice,'no head component wears '..choice.slot)
            else got[choice.slot]=got[choice.slot] or {id=choice.fit,f=fit,choice=choice} end
        end
        local hair,pony,face,eyes,ear=got.Hair,got.Ponytail,got.Face,got.Eyes,got.EarringL
        local out={}
        local stock_hair=hair and hair.f.Origin=='original'
        if hair then
            if read_parts then pcall(read_parts,hair.id); hair.f=fits.get(hair.id) or hair.f end
            out[HAIR]={fit=hair.id,slot='Hair',mesh=hair.f.Mesh,anim=hair.f.AnimationBP,physics=hair.f.PhysicsAsset,
                rotation=hair.f.Rotation,materials=hair.f.Materials or {},off=parts_off(hair.f,hair.id,toggles())}
        end
        if not pony and stock_hair and not hair.f.HidePonytail and hair.f.Ponytail then
            local game=parts[PONY] and parts[PONY].own.mesh or ''
            local id=game:find(SHORT_MESH,1,true) and SHORT_ID or LONG_ID
            local f=fits.get(id)
            if f then pony={id=id,f=f} end
        end
        local collision=(pony and pony.f.PonyPhysics) or (hair and hair.f.PonyPhysics)
        if pony and pony.f.Mesh~='' then
            local materials=pony.f.Materials or {}
            if hair and Fits.follows(hair.f,pony.f) then -- The hair's salon colour.
                local v=pony.f.Variants and pony.f.Variants[hair.f.Variant or 1]
                materials=v and v.Materials or materials
            end
            out[PONY]={fit=pony.id,slot='Ponytail',mesh=pony.f.Mesh,materials=materials,
                cloth=collision or body_collision(body_of(eve))}
        elseif pony or hair then
            if pony or hair.f.HidePonytail or not stock_hair then out[PONY]={hide=true,cloth=collision} end
        end
        -- Under a suit that hides the ponytail only a ponytail picked on purpose shows.
        if hide_pony and not got.Ponytail then out[PONY]={hide=true,cloth=collision} end
        if out[PONY] then out[SHORT]={hide=true} end
        -- No mesh: nothing in the slot (stock.lua's EARRING_NONE hides SBAccSlot1, FACE_NONE SB's face accessory).
        if ear and (ear.f.Mesh or '')=='' then out[ACC1]={fit=ear.id,slot='EarringL',hide=true}; ear=nil end
        local no_face=got.Glasses~=nil and (got.Glasses.f.Mesh or '')==''
        if no_face then got.Glasses=nil end
        local own={face and {face,'Face',FACE} or false,ear and {ear,'EarringL',ACC1} or false}
        for _,n in ipairs({'Glasses','Headwear','Mask'}) do own[#own+1]=got[n] and {got[n],n,n} or false end
        for _,x in ipairs(own) do
            if x then
                local f=x[1].f
                if (f.Mesh or '')=='' then return nil,x[1].id..' has no mesh' end
                out[x[3]]={fit=x[1].id,slot=x[2],mesh=f.Mesh,anim=f.AnimationBP,physics=f.PhysicsAsset,
                    materials=f.Materials or {}}
            end
        end
        if eyes then -- Her eyes' slots exist only on her own face mesh (closet/head/stock.lua's EYES).
            local worn=face and face.f.Mesh or parts[FACE] and parts[FACE].own.mesh
            if not own_face(worn) then
                skip(eyes.choice,'her eyes show only on her own face')
            else
                local e={fit=eyes.id,slots=slots_of(eyes.f,'Eyes')}
                if out[FACE] then out[FACE].eyes=e
                else out[FACE]={fit=eyes.id,slot='Eyes',mesh=worn,eyes=e,colour_only=true} end
            end
        end
        return out,nil,skipped,no_face
    end

    -- The AnimAssetPath of SB's own earring row (a stock EarringL fit) in the folder of mesh's skeleton, and that fit's
    -- id; nil when none.
    local function stock_anim(mesh)
        local ok,dir=pcall(function() return path_of(valid(mesh.Skeleton)):match('^(.*)/[^/]+$') end)
        if not (ok and dir) then return nil end
        for _,id in ipairs(fits.heads and fits.heads('EarringL') or {}) do
            local f=fits.get(id)
            local anim=f and f.Origin=='original' and f.AnimationBP or ''
            if anim~='' and anim:match('^(.*)/[^/]+$')==dir then return anim,id end
        end
    end

    -- A target's assets, loaded before anything changes: {mesh=, anim=, physics=, cloth=, materials={[slot]=obj}},
    -- or nil and why. The cloth and a variant's material that do not load are left out.
    local function assets_of(t)
        local a={materials={}}
        if t.colour_only then return a end
        if t.mesh and t.mesh~='' then
            local why
            a.mesh,why=Dress.usable(t.mesh)
            if not a.mesh then return nil,why end
        end
        -- An empty path is none (Bayonetta's hair names "AnimationBP": "": in game, 27 Nov 2026).
        if t.anim and t.anim~='' then
            a.anim=class_of(t.anim)
            if not a.anim then return nil,name_of(t.anim)..' is missing on this PC' end
        elseif t.slot=='EarringL' and a.mesh then
            local anim,row=stock_anim(a.mesh)
            a.anim=anim and class_of(anim)
            if a.anim and not said['anim '..t.fit] then
                said['anim '..t.fit]=true
                log('head: '..t.fit..' names no AnimBP: '..row.."'s on its skeleton")
            end
        end
        if t.physics and t.physics~='' then
            a.physics=resolve(t.physics,PHYSICS)
            if not a.physics then return nil,name_of(t.physics)..' is missing on this PC' end
        elseif RIGGED[COMPONENT[t.slot]] and a.mesh and not valid(a.mesh.PhysicsAsset) then
            a.physics=resolve(named_physics(t.mesh),PHYSICS) -- The game's second try; none when it does not load.
        end
        a.cloth=t.cloth and resolve(t.cloth,PHYSICS)
        for i,p in ipairs(t.materials or {}) do
            local m=p~='' and resolve(p,MATERIAL)
            if m then a.materials[i-1]=m
            elseif p~='' and not said[p] then said[p]=true; log('head: '..p..' does not load: left out') end
        end
        return a
    end

    -- Each slot of the new mesh, each the game overrode and each the variant names: the variant's material, else the
    -- new mesh's own. Every mesh slot, as a slot an earlier hair or its colour painted kept that material on the next
    -- mesh (Klukai's tech band on the BG3 hairs, Schizo's video of 27 Nov 2026).
    local function paint(c,a,own,mesh)
        local mine,slots,order={},{},{}
        each(mesh.Materials,function(index,s)
            mine[index-1]=valid(value_of(s).MaterialInterface)
            slots[index-1]=true
        end)
        for _,m in ipairs(own.materials) do slots[m.slot]=true end
        for slot in pairs(a.materials) do slots[slot]=true end
        for slot in pairs(slots) do order[#order+1]=slot end
        table.sort(order)
        local put={}
        for _,slot in ipairs(order) do
            local m=a.materials[slot] or mine[slot]
            if m then c:SetMaterial(slot,m); put[path_of(m)]=true end
        end
        return put
    end

    -- Target t on component n (its part p) of EVE, assets a; only its materials when the piece already shows. Raises
    -- on a failing call. A made part gets a new component for a new piece, the last one destroyed.
    local function put_on(eve,n,p,t,a,only_paint)
        local w,was={fit=t.fit,slot=t.slot,mesh=t.mesh,hidden=t.hide or nil,put={},eyes=t.eyes,
            colour_only=t.colour_only},p.worn
        p.worn=w -- Set first: a call that fails gives back what went on.
        if p.made and not only_paint then
            Made.destroy(p.c)
            p.c=nil
            local untagged
            p.c,untagged=Made.put(eve,a.mesh,body_skeleton(body_of(eve),a.mesh)==true,body_of(eve))
            p.c_path=path_of(p.c)
            if untagged then log('head: '..n..' is untagged ('..untagged..'): a Lua reload leaves it') end
        end
        local c=p.c
        if t.colour_only then return end -- The options layer paints its controls on parts()'s Eyes part.
        if t.hide then
            if a.cloth then c.OverrideClothPhysicsAsset=a.cloth; w.cloth=path_of(a.cloth) end
            c:SetVisibility(false,false)
            w.visible=false
            if n==ACC1 then w.mesh=mesh_of(c) end -- SB's earring under it: a change of SB's is read again (holds).
            return
        end
        local mesh=a.mesh or valid(c.SkeletalMesh)
        if not only_paint then
            if n==PONY and a.cloth then c.OverrideClothPhysicsAsset=a.cloth; w.cloth=path_of(a.cloth) end
            if not p.made then c:SetSkeletalMesh(a.mesh,true) end -- Made.put set it.
            if a.anim then c:SetAnimClass(a.anim); w.anim=path_of(a.anim)
            elseif RIGGED[n] then
                -- A piece with no AnimBP never keeps the last piece's (built for another skeleton). SetAnimClass with
                -- no class writes 0 to +0x888 (0x14411af10, Ghidra, build 26123051), as give_back's clear does.
                c:SetAnimClass(nil); w.anim=''
            end
            if RIGGED[n] then
                -- The game's rule (FUN_1424c12e0): a cut hair's own asset, else the mesh's own, else its named one.
                local want=t.physics and a.physics or valid(a.mesh.PhysicsAsset) or a.physics
                local now=valid(c.PhysicsAssetOverride)
                if (now and path_of(now))~=(want and path_of(want)) then c:SetPhysicsAsset(want,false) end
                w.physics=want and path_of(want) or ''
            end
        else
            w.anim,w.physics,w.cloth,w.rotation=was.anim,was.physics,was.cloth,was.rotation
        end
        w.put=paint(c,a,p.own,mesh)
        if not only_paint and n==HAIR and t.rotation then
            c:K2_SetRelativeRotation(t.rotation,false,{},false)
            w.rotation=t.rotation
        elseif not only_paint and n==HAIR and was and was.rotation and p.own.rotation then
            c:K2_SetRelativeRotation(p.own.rotation,false,{},false) -- A stock row's rotation off a hair with none.
        end
        if n==PONY then c:SetVisibility(true,false); w.visible=true end
        if n==ACC1 then -- Shown again after a piece with no mesh hid it.
            if not visible(c) then c:SetVisibility(true,false) end
            w.visible=true
        end
        local count=0
        each(mesh.Materials,function(index) count=math.max(count,index) end)
        w.count=count
        -- Its parts turned off hidden; shown again for none off after a hair (or SB's own) with some.
        local off=t.off or {}
        if n==HAIR and (#off>0 or was and was.off or own_cut) then
            cut(c,count,off)
            own_cut=nil
        end
        w.off=#off>0 and off or nil
    end

    -- Whether component n still shows what the closet put there.
    local function holds(n,p)
        local c=Doro.same(p.c,p.c_path)
        if not (c and p.worn) then return false end
        if p.worn.hidden then return not visible(c) and (n~=ACC1 or mesh_of(c)==p.worn.mesh) end
        return mesh_of(c)==p.worn.mesh and (n~=PONY or visible(c))
    end
    local function key(t)
        local m={}
        for i,x in ipairs(t.materials or {}) do m[i]=x end
        return table.concat({t.fit or '',tostring(t.hide),t.mesh or '',table.concat(m,','),t.eyes and t.eyes.fit or '',
            table.concat(t.off or {},',')},'\n')
    end

    -- Game check of 216ba002 (Schizo, 3 Dec 2026: SB's default ponytail stayed over SB's Poppin' Twin Tails). With a
    -- closet hair on, SB's salon put its own hair on SBHair (EVE_HR_Nikke_06, a hair with no ponytail). Taking the
    -- closet hair off then gave the ponytail back as read under SB's earlier hair (CH_P_EVE_Hair_PonyTail_2 shown): the
    -- game had left SBPonytail as the closet hid it. game_hair: the mesh SB put on SBHair under the closet's hair, set by
    -- take_off(SBHair) for the take-offs after it in NAMES order. Its stock hair fit says whether SB hides the ponytail.
    local game_hair=nil
    local function hides_pony(mesh)
        for _,id in ipairs(fits.heads and fits.heads('Hair') or {}) do
            local f=fits.get(id)
            if f and f.Origin=='original' and f.Mesh==mesh then return f.HidePonytail==true or not f.Ponytail end
        end
        return false
    end
    -- The game's own look back on component n when it still shows the closet's piece. Returns the words.
    local function take_off(n,p)
        if not p.worn then return nil end
        if p.made then -- No game original: destroyed.
            Made.destroy(p.c)
            p.worn,p.c=nil,nil
            return n..' removed'
        end
        -- Every part shown before SB's own mesh comes back, and on a mesh the game set meanwhile (its hidden
        -- sections can stay on the component after a mesh swap).
        local c=p.worn.off and Doro.same(p.c,p.c_path)
        if c then pcall(cut,c,0,{}) end
        if not holds(n,p) then
            if n==HAIR then
                local cc=Doro.same(p.c,p.c_path)
                game_hair=cc and mesh_of(cc) or nil
            end
            return n..': nothing to give back (the game set its own meanwhile, or EVE is gone)'
        end
        if (n==PONY or n==SHORT) and game_hair and hides_pony(game_hair) then
            p.worn=nil -- Left hidden, as SB's new hair has it.
            return n.." left hidden: SB's new hair "..name_of(game_hair)..' has no ponytail'
        end
        if n==FACE and not p.own.mesh then -- Never an empty face: SB's as first read, else her stock face.
            p.own.mesh=face_own or Stock.FACE_MESH
            log('head: Mesh_Face was read with no mesh: '..name_of(p.own.mesh)..' given back')
        end
        local missed=give_back(p.c,n,p.own)
        p.worn=nil
        return n..' '..(p.own.mesh and name_of(p.own.mesh) or 'shown')..' back'
            ..(#missed>0 and ' ('..table.concat(missed,', ')..' not found)' or '')
    end

    -- Whether each target is on with its key (put_on's) and no other piece is worn: dress_up has nothing to change.
    -- A target with no component (the studio's SBPonytailShort) changes nothing either.
    local function unchanged(targets)
        for _,n in ipairs(NAMES) do
            local p,t=parts[n],targets[n]
            local w=p and p.worn
            if t and p then
                if not (w and w.fit==t.fit and w.hidden==(t.hide or nil) and (w.colour_only or not t.colour_only)
                    and w.key==key(t) and holds(n,p)) then return false end
            elseif t and n~=SHORT or not t and w then
                return false
            end
        end
        return true
    end
    -- list on EVE: force names the components put on again even when they hold the same piece (rewear, the
    -- watchdog); say: a face put on that is not on the body's skeleton is said on screen (a wear, once).
    -- Returns true and whether anything changed, or nil and why (nothing changed then).
    local function dress_up(eve,force,say)
        -- Perf round 18 (run35: the restore's head-pieces frame 17 ms): a wear over Dress.SLOW names its phases.
        local t0=Dress.now()
        game_hair=nil
        capture(eve,force)
        local t1=Dress.now()
        local targets,why,skipped,no_face=plan(eve)
        if not targets then return nil,why end
        local t2,t3=Dress.now(),nil
        local changed,lines,rig=false,{},nil
        -- Perf round 18 (run35: the restore's body frame 'head 14-15' right after its head-pieces frame wore the same
        -- list): with each target on with its key and nothing to take off, no asset is found and nothing called.
        if force or not unchanged(targets) then
            local assets={}
            for n,t in pairs(targets) do
                if not parts[n] and Head.MADE[n] then parts[n]={made=true,own={materials={}}} end
                if not parts[n] then
                    if n~=SHORT then return nil,'EVE has no '..n end
                    if not no_short_said then
                        no_short_said=true
                        log('head: the target has no '..n..': it is left as it is')
                    end
                    targets[n]=nil
                else
                    assets[n],why=assets_of(t)
                    if not assets[n] then return nil,why end
                end
            end
            t3=Dress.now()
            local ok,e=pcall(function()
                for _,n in ipairs(NAMES) do
                    local p,t=parts[n],targets[n]
                    if t and t.colour_only and p.worn and not p.worn.colour_only then
                        lines[#lines+1]=take_off(n,p) -- Her own face mesh back under her eyes.
                        changed=true
                    end
                    if t then
                        t.key=key(t)
                        local same_piece=p.worn and p.worn.fit==t.fit and p.worn.hidden==(t.hide or nil) and holds(n,p)
                        if not same_piece or p.worn.key~=t.key or (force and force[n] and not t.hide) then
                            local only_paint=same_piece and not t.hide and p.worn.mesh==t.mesh
                            put_on(eve,n,p,t,assets[n],only_paint)
                            p.worn.key=t.key
                            changed=true
                            local m=assets[n].mesh
                            if say and n==FACE and not only_paint and m and foreign(body_of(eve),m) then rig=t.fit end
                            lines[#lines+1]=n..' '
                                ..(t.hide and 'hidden' or t.fit..(only_paint and ' (materials)' or ''))
                                ..(t.off and #t.off>0 and ' (parts '..table.concat(t.off,',')..' hidden)' or '')
                        end
                    elseif p and p.worn then
                        lines[#lines+1]=take_off(n,p)
                        parts[n]=nil -- Read again before the next change.
                        changed=true
                    end
                end
            end)
            if not ok then
                local back={}
                for _,n in ipairs(NAMES) do
                    local p=parts[n]
                    if p and p.worn then
                        local done,w=pcall(take_off,n,p)
                        back[#back+1]=done and w or n..' not given back: '..tostring(w)
                    end
                end
                log('head: wear failed: '..tostring(e)..(back[1] and '; '..table.concat(back,'; ') or ''))
                return nil,'EVE could not wear the head pieces: '..tostring(e)
            end
        end
        local t4=Dress.now()
        if t4-t0>Dress.SLOW then
            log(('head: wear took %.1f ms: capture %.1f, plan %.1f, assets %.1f, put %.1f'):format((t4-t0)*1000,
                (t1-t0)*1000,(t2-t1)*1000,((t3 or t2)-t2)*1000,(t4-(t3 or t2))*1000))
        end
        if changed then log('head: '..table.concat(lines,', ')) end
        hide_face=no_face==true
        if hide_face then
            local n=hide_faces(eve)
            if n>0 then log("head: SB's face accessory hidden ("..n..')')
            elseif say then log("head: SB's face accessory: none shown on her to hide") end
        elseif next(face_hidden) then
            show_faces()
            log("head: SB's face accessory shown again")
        end
        unworn={}
        for _,s in ipairs(skipped) do
            unworn[s.fit..':'..s.slot]=s.slot
            if say then log('head: not worn: '..s.fit..' ('..s.slot..'): '..s.why) end
        end
        if rig then
            foreign_faces[rig]=true
            log('head: '..rig..'\'s face mesh is not on EVE\'s skeleton: it may not move')
            tell(function(t) return t.closet.head.face_rig end)
        end
        return true,changed
    end

    function self.line()
        local eve=her()
        local any=false
        for _,p in pairs(parts) do any=any or p.worn~=nil end
        if not any then parts,eve_path={},nil end -- Nothing worn: her head as it is now.
        if eve then pcall(capture,eve) end
        if not eve_path then return '' end
        local f={eve_path}
        for _,n in ipairs(NAMES) do
            local p=parts[n]
            if p and p.made then -- Its piece's mesh: what restore sweeps.
                if p.worn then f[#f+1]=encode(n,'+',{mesh=p.worn.mesh,materials={}}) end
            elseif p then
                f[#f+1]=encode(n,p.worn and (p.worn.hidden and '-' or '+') or '',p.own)
            end
        end
        return table.concat(f,'|')
    end

    -- list: {{fit=, slot=}}; {} gives her own head back. The same list again changes nothing. opts: {hide_ponytail=
    -- true} under a suit whose row hides the ponytail (closet/dress.lua's body fit).
    function self.wear(choices,opts)
        local before,hid=list,hide_pony
        local function words(l)
            local w={}
            for _,c in ipairs(l) do w[#w+1]=c.fit..':'..c.slot end
            return table.concat(w,' ')
        end
        list=choices or {}
        hide_pony=opts~=nil and opts.hide_ponytail==true
        -- A new list starts the fight count again; the dress's mix again with the same list does not. Review of round
        -- 16: it drops the re-wear's preload too (an old step polled, or an ended one that skips the next ask).
        if words(list)~=words(before) or hide_pony~=hid then
            stopped,fights,wrong,waiting,preloaded=false,{},0,nil,false
        end
        if #list==0 and not hide_pony then return self.give_back() end
        local eve=her()
        if not eve then list,hide_pony=before,hid; return nil,'no EVE in the world' end
        local ok,changed=dress_up(eve,nil,true)
        if not ok then list,hide_pony=before,hid; return nil,changed end
        if changed then applied=applied+1 end
        return true
    end
    -- Round 21 (run37a 19:18:42.22: 'plan 7.0' in the restore's head frame): what a wear of choices reads before it plans
    -- (the hair's parts, closet/head/parts.lua), read now so a wear at a later frame plans with it in memory.
    function self.prepare(choices)
        for _,c in ipairs(choices or {}) do
            if c.slot=='Hair' and read_parts then pcall(read_parts,c.fit) end
        end
    end

    -- The component(s) wearing fit (a stock ponytail following that hair among them) put on again: its materials only
    -- while its mesh shows.
    function self.rewear(fit)
        local eve=her()
        if not eve then return nil,'no EVE in the world' end
        local force={}
        for _,choice in ipairs(list) do
            if choice.fit==fit and COMPONENT[choice.slot] then
                force[COMPONENT[choice.slot]]=true
                if choice.slot=='Hair' then force[PONY]=true end
            end
        end
        if not next(force) then return nil,fit..' is not worn' end
        local ok,why=dress_up(eve,force)
        if not ok then return nil,why end
        applied=applied+1
        return true
    end

    function self.give_back()
        game_hair=nil
        if next(face_hidden) then show_faces(); log("head: SB's face accessory shown again") end
        hide_face=false
        local lines,failed={},nil
        for _,n in ipairs(NAMES) do
            local p=parts[n]
            if p and p.worn then
                local ok,w=pcall(take_off,n,p)
                lines[#lines+1]=ok and w or n..' not given back: '..tostring(w)
                if not ok then failed=lines[#lines] end
            end
        end
        parts,eve_path,list,unworn=({}),nil,{},{} -- Read again before the next change; nothing to rewear.
        if not lines[1] then return true end
        applied=applied+1
        log('head: off: '..table.concat(lines,'; '))
        if failed then return nil,failed end
        return true
    end

    -- The meshes and materials of every head fit known now (the dress reads the packs before its restore):
    -- {[path]=true} each, and how many fits.
    local function known_assets()
        local meshes,materials,count={},{},0
        for _,slot in ipairs(Slots.in_menu('head')) do
            for _,id in ipairs(fits.heads and fits.heads(slot) or {}) do
                local fit=fits.get(id)
                if fit then
                    count=count+1
                    for _,v in ipairs(fit.Variants or {{Mesh=fit.Mesh,Materials=fit.Materials}}) do
                        if v.Mesh and v.Mesh~='' then meshes[v.Mesh]=true end
                        for _,m in ipairs(v.Materials or {}) do if m~='' then materials[m]=true end end
                    end
                end
            end
        end
        return meshes,materials,count
    end
    -- Whether c wears a head fit's material on a slot where the game's own look (own) had another.
    local function painted(c,own,materials)
        local before,found={},false
        for _,m in ipairs(own.materials) do before[m.slot]=m.base end
        each(c.OverrideMaterials,function(index,m)
            m=valid(m)
            local base=m and path_of(base_of(m))
            found=found or (base~=nil and materials[base]==true and before[index-1]~=base)
        end)
        return found
    end

    -- An earlier Lua load's leftovers (field 6 of its file): only a component marked worn ('+') or hidden ('-') is
    -- looked at. A '+' one is the closet's while it wears a head fit's mesh other than its own or a head fit's material
    -- on its own mesh; a '-' one while it is still hidden. That one gets the game's own look back; any other is left.
    function self.restore(field)
        if not field or field=='' then return end
        local f={}
        for x in (field..'|'):gmatch('([^|]*)|') do f[#f+1]=x end
        -- Perf round 15 (run34 12:44:08: 57 ms before this line after a save load): the EVE the line names is looked
        -- for as the EVE of now by her path. A StaticFindObject of the kept path walked the whole object array: after a
        -- load that EVE is gone (a path not in memory).
        local now=her()
        local eve=now and path_of(now)==f[1] and now or nil
        local lines={}
        if now and not eve then lines[1]='the EVE of the line is gone (a load), no walk for her (perf round 15)' end
        -- The made pieces first: their sweep needs only the mesh the line names.
        for i=2,#f do
            local n,state,own=decode(f[i])
            if Head.MADE[n] and state=='+' then
                local gone=own.mesh and eve and Made.sweep(eve,{[own.mesh]=true}) or 0
                lines[#lines+1]=gone>0 and n..' removed' or n..': nothing to give back'
            end
        end
        local meshes,materials,count=known_assets()
        if count==0 then
            log('head: restore from coop-closet.txt: no head fit is known (the catalogue is not read): the head is '
                ..'left as it is'..(lines[1] and ' ('..table.concat(lines,'; ')..')' or ''))
            return
        end
        local cs=eve and components(eve) or {}
        for i=2,#f do
            local n,state,own=decode(f[i])
            local c=cs[n]
            local ours=false
            if Head.MADE[n] then -- Swept above.
            elseif c and state=='-' then ours=visible(c)~=own.visible
            elseif c and state=='+' then
                local now=mesh_of(c)
                -- Mesh_Face on her own mesh: her eyes' colours (dynamic instances of no head fit's material) go too.
                ours=(now~=own.mesh and meshes[now]==true) or (now==own.mesh and (n==FACE or painted(c,own,materials)))
            end
            if ours then
                local ok,missed=pcall(give_back,c,n,own)
                lines[#lines+1]=ok and n..' back'..(#missed>0 and ' ('..table.concat(missed,', ')..' not found)' or '')
                    or n..' not given back: '..tostring(missed)
            elseif state~='' and not Head.MADE[n] then
                lines[#lines+1]=n..': nothing to give back'
            end
        end
        if lines[1] then log('head: restore from coop-closet.txt: '..table.concat(lines,'; ')) end
    end

    -- {{c=, fit=, mesh=, slots={[index]=<Slot id>}, head=true}} for each shown piece; the Eyes part after its face's,
    -- on Mesh_Face with its own slots.
    function self.parts()
        local out={}
        for _,n in ipairs(NAMES) do
            local p=parts[n]
            local w=p and p.worn
            if w and not w.hidden then
                local c=Doro.same(p.c,p.c_path)
                if not w.colour_only then
                    local slots={}
                    for i=0,(w.count or 0)-1 do if not (w.eyes and w.eyes.slots[i]) then slots[i]=w.slot end end
                    out[#out+1]={c=c,fit=w.fit,mesh=w.mesh,slots=slots,head=true}
                end
                if w.eyes then out[#out+1]={c=c,fit=w.eyes.fit,mesh=w.mesh,slots=w.eyes.slots,head=true} end
            end
        end
        return out
    end

    -- Whether the Eyes row is locked (no tile wears): the face worn (face, a Face fit's id; else the closet's Face
    -- piece, else her Mesh_Face's mesh now) is not EVE's own.
    function self.eyes_locked(face)
        local mesh
        if face then
            local f=fits.get(face)
            mesh=f and f.Mesh
        else
            local w=parts[FACE] and parts[FACE].worn
            mesh=w and not w.colour_only and w.mesh
            local eve=not mesh and her()
            local c=eve and components(eve)[FACE]
            if c then mesh=mesh_of(c) end
        end
        return not own_face(mesh or nil)
    end

    -- Once a second while a piece is worn (see the header).
    local function check(now)
        local eve=her()
        if not eve then return end -- A load: the pieces wait for her.
        if hide_face then -- SB makes a new face accessory at each equip.
            local n=hide_faces(eve)
            if n>0 then log("head: SB's face accessory hidden again ("..n..')') end
        end
        local new_eve=path_of(eve)~=eve_path
        local changed,which={},{}
        for _,n in ipairs(NAMES) do
            local p=parts[n]
            if p and p.worn and (new_eve or not holds(n,p)) then changed[n]=true; which[#which+1]=n end
        end
        if not next(changed) then wrong,preloaded=0,false; return end
        wrong=wrong+1
        if wrong<2 then return end
        -- Perf round 15 (run34 12:44:10.6: about 90 ms of this re-wear before its first line after a save load, the
        -- pieces' meshes no longer in memory): their meshes asked async first (o.preload); the re-wear goes on at the
        -- frame after they are in. No route: at once, as before.
        if o.preload and not preloaded then
            local paths={}
            for _,choice in ipairs(list) do
                local f=changed[COMPONENT[choice.slot]] and fits.get(choice.fit)
                if f and (f.Mesh or '')~='' then paths[#paths+1]=f.Mesh end
            end
            local asked,step=pcall(o.preload,paths,'closet head again')
            if asked and type(step)=='function' then
                waiting=step
                log("head: the pieces' meshes asked async first, worn again at a frame after they are in (perf round 15)")
                return
            end
        end
        preloaded=false
        wrong=0
        fights[#fights+1]=now
        while now-fights[1]>Head.FIGHT.within do table.remove(fights,1) end
        local first=parts[which[1]] -- The first changed piece names the log.
        local c=not new_eve and first and Doro.same(first.c,first.c_path)
        local what=c and mesh_of(c) or 'a new EVE'
        if #fights>=Head.FIGHT.mixes then
            stopped,fights=true,{}
            log('something outside keeps changing her '..table.concat(which,', ')..' ('..tostring(what)..'): the '
                ..'closet leaves it until the next wear')
            return
        end
        if not new_eve then -- A new EVE: capture reads her own components afresh, the old ones are never called.
            for n in pairs(changed) do
                local p=parts[n]
                local cc=Doro.same(p.c,p.c_path)
                if p.made then Made.destroy(cc); parts[n]=nil -- Made again by dress_up.
                elseif cc then p.worn.own=p.own; p.own=read(cc,n,p.worn); p.worn=nil
                else parts[n]=nil end -- Its component is gone: capture reads the new one afresh.
            end
        end
        local ok,why=dress_up(eve,changed)
        if ok then
            applied=applied+1
            -- Review of round 16 (78010ada's re-wear: head 6, options 4 and colour 6 in one frame): the paint layers
            -- wait for the frame after it (self.held).
            held_at=o.frame and o.frame()
            log('the game changed her head ('..tostring(what)..'): the closet\'s pieces again'
                ..(held_at and '. The paint layers at the next frame (perf round 18)' or ''))
        else
            log('head: not worn again: '..tostring(why))
        end
    end
    -- SB's own hair (no closet hair on SBHair): the parts turned off of the stock hair fit wearing its mesh hidden
    -- as on a closet hair, again when the game showed one again; every part shown again once none is off.
    local function own_parts()
        if parts[HAIR] and parts[HAIR].worn then return end -- put_on keeps a closet hair's.
        local on=toggles()
        if not own_cut and next(on)==nil then return end -- No toggle kept, nothing hidden: no engine read.
        local eve=her()
        local c=eve and components(eve)[HAIR]
        local m=c and mesh_of(c)
        local off={}
        if m then
            for _,id in ipairs(fits.heads and fits.heads('Hair') or {}) do
                local f=fits.get(id)
                if f and f.Origin=='original' and f.Mesh==m then
                    if read_parts then pcall(read_parts,id); f=fits.get(id) or f end
                    off=parts_off(f,id,on)
                    if #off>0 then break end
                end
            end
        end
        if #off==0 then
            if own_cut then
                local cc=Doro.same(own_cut.c,own_cut.path)
                if cc then cut(cc,0,{}) end
                own_cut=nil
                log("head: SB's own hair shows all its parts again")
            end
            return
        end
        local sig=path_of(c)..'|'..m..'|'..table.concat(off,',')
        local held=own_cut~=nil and own_cut.sig==sig
        -- IsMaterialSectionShown(slot, LOD 0): native entry 0x14665f110 (name 0x14665bf58), exec 0x144927490.
        for _,i in ipairs(held and off or {}) do
            if select(2,pcall(c.IsMaterialSectionShown,c,i,0))==true then held=false end
        end
        if held then return end
        local count=0
        each(valid(c.SkeletalMesh).Materials,function(index) count=math.max(count,index) end)
        cut(c,count,off)
        if not (own_cut and own_cut.sig==sig) then
            log("head: SB's own hair "..name_of(m)..': parts '..table.concat(off,',')..' hidden')
        end
        own_cut={c=c,path=path_of(c),sig=sig}
    end
    -- Once a second while the game is not paused, with or without a closet look (closet/wiring.lua's tick): SB's own
    -- hair's parts (own_parts). A raise is said once.
    local parts_due=0
    function self.parts_tick()
        local now=clock()
        if now<parts_due then return end
        parts_due=now+1
        if paused() then return end
        local ran,e=pcall(own_parts)
        if not ran and not said['own parts'] then said['own parts']=true; log('head: hair parts failed: '..tostring(e)) end
    end
    function self.tick()
        if stopped or #list==0 then waiting=nil; return end
        if waiting then -- Polled each frame; the check at the next frame once it ended.
            local fine,ended=pcall(waiting)
            if fine and not ended then return end
            waiting,preloaded,due=nil,true,0
            return
        end
        local now=clock()
        if now<due then return end
        due=now+1
        if paused() then return end
        local ok,why=pcall(check,now)
        if not ok then log('head: the watchdog failed: '..tostring(why)) end
    end
    function self.stop()
        self.give_back()
        local c=own_cut and Doro.same(own_cut.c,own_cut.path)
        if c then pcall(cut,c,0,{}) end
        own_cut=nil
        list,stopped,hide_pony={},false,false
    end
    function self.applied() return applied end
    -- Perf round 18: true in the frame (o.frame) the watchdog wore the pieces again, as closet/dress.lua's held:
    -- closet/wiring.lua paints the options, colour and shape layers at a later frame. Always false with no o.frame.
    function self.held() return held_at~=nil and held_at==o.frame() end
    -- Her ponytail as she shows it now, as the stock fit that shows the same (closet/presets.lua's snapshot):
    -- SB.Ponytail_None while SBPonytail is hidden (bHidePonyTail, a suit's row, the closet's hide) or has no mesh,
    -- SB.Ponytail_Short while it wears the short mesh (the game marks it by that name, see the header), else
    -- SB.Ponytail_Long. nil and why with no EVE or no SBPonytail.
    function self.ponytail()
        local eve=her()
        if not eve then return nil,'no EVE in the world' end
        local c=components(eve)[PONY]
        if not c then return nil,'EVE has no '..PONY end
        local m=mesh_of(c)
        if not visible(c) or not m then return Stock.PONYTAIL_NONE end -- No mesh (the game can clear it): none shows.
        return m:find(SHORT_MESH,1,true) and SHORT_ID or LONG_ID
    end
    function self.worn()
        local out,any={},false
        for _,p in pairs(parts) do any=any or p.worn~=nil end
        if not any then return out end
        for _,choice in ipairs(list) do
            if not unworn[choice.fit..':'..choice.slot] then out[choice.fit]=choice.slot end
        end
        return out
    end
    -- {[fit]=true} for each face a wear found on another skeleton than EVE's: the mesh is read at the wear, so the menu
    -- knows no face before it was worn once.
    function self.foreign_faces()
        local out={}
        for fit in pairs(foreign_faces) do out[fit]=true end
        return out
    end
    -- {[fit]=slot} for each choice of the list worn that is not on her (a made slot, Eyes on another face).
    function self.unworn()
        local out={}
        for k,slot in pairs(unworn) do out[k:sub(1,-#slot-2)]=slot end
        return out
    end
    return self
end

return Head
