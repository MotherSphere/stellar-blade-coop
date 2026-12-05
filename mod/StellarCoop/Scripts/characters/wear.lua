-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's wear: a characters/roster.lua row on EVE's own components. Her body component (Mesh, CharacterMesh0)
-- gets the row's body and Mesh_Face its face (a row without face leaves EVE's own there; hide_face hides Mesh_Face in
-- game, for a character whose head is part of her body). The body gets the row's physics asset when it has one and the row's
-- own materials on their slots. They come off with the character, also from a body the game put on since. Her hair
-- components SBHair, SBPonytail and SBPonytailShort are hidden in game under hide_hair. A row with hair wears it on
-- SBHair (mesh, AnimBP class, physics asset, RelativeRotation, RelativeLocation) without SBHair's material overrides,
-- shown. Her body's AnimBP stays, so she keeps EVE's moves. Mesh_Face, SBHair, SBPonytail and SBPonytailShort are
-- object properties of CH_P_EVE_01_Blueprint_C (its pak data, build 26123051). Display only: nothing of the game's
-- state is written.
-- Before the first change, EVE's look (body and face paths, the body's physics asset override, its material
-- overrides, the hidden state of each hair component and of Mesh_Face, SBHair's mesh, AnimBP class, physics asset override,
-- RelativeRotation, RelativeLocation and material overrides) is kept with the id in coop-character.txt (link.store),
-- so coop character off, coop off and a Lua reload give it back. The file's id goes on again at the first tick with EVE
-- in the world.
-- The tick (250 ms, main/pass.lua):
-- a new EVE (a map load, a respawn) gets the character again. A cutscene (the status line's theater= field other than
-- none or fault) gives EVE's look back; the character returns after it. A body the game puts on sends her aside, logged
-- once: EVE's own body back (the end of Tachy Mode) brings her back, any other body (a suit from SB's menu, coop wear,
-- a closet mix) keeps her aside until coop character <id> is typed again. The character's own body handed back (coop
-- wear off, the closet's mix off) brings her back too. The game's body keeps the physics asset the game gave it.
-- A row with resize=true keeps her own size through characters/size.lua, applied before anything changes (a refusal
-- leaves EVE untouched); it is taken off by coop character off, coop off and a row without resize in her place.
-- FIGHT, copy of closet/head/wear.lua's Head.FIGHT: five re-puts within 15 s stop it until the next coop character.
local UE=require('UEHelpers')
local U=require('core.unreal')
local Roster=require('characters.roster')
local Size=require('characters.size')
local valid,text,each=U.valid,U.text,U.each
local Wear={}
Wear.HAIRS={'SBHair','SBPonytail','SBPonytailShort'}
local HAIR='SBHair' -- The component a row's hair goes on.
Wear.FIGHT={puts=5,within=15}
-- A new EVE (a load, a respawn) is dressed by the game in steps after she appears (seen on 2026-12-03: two suits
-- within 2 s of the load). The character waits until her body path has not changed for SETTLE seconds. A body
-- the game puts on within GRACE seconds after that re-put counts as EVE's own look (the character goes on again).
Wear.SETTLE,Wear.GRACE=3,8

local function path_of(o) return text(o:GetFullName()):match('^%S+ (.+)$') end
local function name_of(path) return tostring(path):match('[^.]+$') end
local function mesh_path(c) local m=valid(c.SkeletalMesh); return m and path_of(m) or nil end
-- An asset by its game path: in memory, else LoadAsset (the cooked registry), else the asset registry helpers'
-- GetAsset (an asset of SBO's own pak zSBO_Characters_P, which the cooked registry does not list: LoadAsset alone
-- refused SBO_Kaya_Body in game on 2026-12-03). Copy of closet/dress.lua's resolve. nil when '' or not on this PC.
local function load(path)
    if path==nil or path=='' then return nil end
    local a=valid(StaticFindObject(path))
    if a then return a end
    local ok,loaded=pcall(LoadAsset,path)
    a=ok and valid(loaded) or valid(StaticFindObject(path))
    if a then return a end
    local got
    ok,got=pcall(function()
        local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        return helpers:GetAsset({ObjectPath=FName(path)})
    end)
    return ok and valid(got) or nil
end
-- An AnimBP class by its path (..._C): in memory, else its Blueprint's package loaded, then the class looked up again
-- (closet/head/wear.lua's class_of). A cooked game has no Blueprint object, so loading it gives nothing back while its
-- package, the class with it, is loaded: the class is looked up whatever the load answered ("EVE_HR_Nier_03_AnimBP_C
-- is missing on this PC" in game on 2026-12-04 when this waited for an answer). nil when it is not on this PC.
local function class_of(path)
    if path==nil or path=='' then return nil end
    local c=valid(StaticFindObject(path))
    if c then return c end
    load(path:sub(1,-3))
    return valid(StaticFindObject(path)) or load(path)
end
-- EVE's components ({body=, face=, hairs={<name>=<component>}}), or nil with no EVE in the world.
local function parts()
    local eve=U.her(valid(UE.GetPlayer()))
    local body,face=eve and valid(eve.Mesh),eve and valid(eve.Mesh_Face)
    if not (body and face) then return nil end
    local hairs={}
    for _,n in ipairs(Wear.HAIRS) do hairs[n]=valid(eve[n]) end
    return {body=body,face=face,hairs=hairs}
end
-- EVE's look on p: {body=, face=, physics=<path or ''>, hidden={<hair name>=bool}, hair=<read_hair of SBHair>}.
-- The body's material overrides as the game set them for EVE's suit: some suits (the TypeB variants) are overrides on
-- the component. SetSkeletalMesh keeps them, so they would land on the character's slots by number (seen in game on
-- 2026-12-03: Tachy's body wore CH_P_EVE_46_TypeB's materials). overrides gives the 0-based slots that hold one now.
local function overrides(c)
    local out={}
    pcall(function() each(c.OverrideMaterials,function(index,m) if valid(m) then out[#out+1]=index-1 end end) end)
    return out
end
-- The overrides as data, read at once: {slot=, path=} for an asset, {slot=, dyn={parent=, scalars={{name,v}},
-- vectors={{name,{R,G,B,A}}}, textures={{name,path}}}} for a dynamic instance (made at run time, no path). Never the
-- objects: once taken off the body nothing holds a dynamic instance and the collector frees it. A later read of it
-- crashed the game in FName's text read (FUN_14293ea60, build 26123051, seen 2026-12-03 22:23). A nested dynamic
-- parent goes back to its first asset parent with the top instance's values.
local function snapshot(c)
    local out={}
    pcall(function()
        local mid=StaticFindObject('/Script/Engine.MaterialInstanceDynamic')
        each(c.OverrideMaterials,function(index,m)
            m=valid(m)
            if not m then return end
            local rec={slot=index-1}
            if mid and m:IsA(mid) then
                local base=valid(m.Parent)
                while base and base:IsA(mid) do base=valid(base.Parent) end
                local d={parent=base and path_of(base) or nil,scalars={},vectors={},textures={}}
                each(m.ScalarParameterValues,function(_,v)
                    d.scalars[#d.scalars+1]={text(U.value_of(v.ParameterInfo).Name),v.ParameterValue}
                end)
                each(m.VectorParameterValues,function(_,v)
                    local c4=U.value_of(v.ParameterValue)
                    d.vectors[#d.vectors+1]={text(U.value_of(v.ParameterInfo).Name),{R=c4.R,G=c4.G,B=c4.B,A=c4.A}}
                end)
                each(m.TextureParameterValues,function(_,v)
                    local t=valid(v.ParameterValue)
                    d.textures[#d.textures+1]={text(U.value_of(v.ParameterInfo).Name),t and path_of(t) or nil}
                end)
                rec.dyn=d
            else rec.path=path_of(m) end
            out[#out+1]=rec
        end)
    end)
    return out
end
-- One kept override for the log, so a look kept with mix can be written down as a fixed outfit.
local function said(rec)
    if not rec.dyn then return tostring(rec.path) end
    local values={}
    for _,x in ipairs(rec.dyn.scalars) do values[#values+1]=x[1]..'='..tostring(x[2]) end
    for _,x in ipairs(rec.dyn.vectors) do
        values[#values+1]=string.format('%s=(%.4g,%.4g,%.4g,%.4g)',x[1],x[2].R,x[2].G,x[2].B,x[2].A)
    end
    for _,x in ipairs(rec.dyn.textures) do values[#values+1]=x[1]..'='..tostring(x[2]) end
    return 'dynamic of '..tostring(rec.dyn.parent)..' {'..table.concat(values,'; ')..'}'
end
-- The kept overrides put back on the body: an asset by its path, a dynamic instance made again from its parent
-- (CreateDynamicMaterialInstance with FName('None'), then its values; the calls closet/colour.lua reads in Ghidra).
local function put_back(c,mats)
    for _,rec in ipairs(mats or {}) do
        if rec.dyn then
            local parent=load(rec.dyn.parent)
            local mid=parent and valid(c:CreateDynamicMaterialInstance(rec.slot,parent,FName('None')))
            if mid then
                for _,x in ipairs(rec.dyn.scalars) do mid:SetScalarParameterValue(FName(x[1]),x[2]) end
                for _,x in ipairs(rec.dyn.vectors) do mid:SetVectorParameterValue(FName(x[1]),x[2]) end
                for _,x in ipairs(rec.dyn.textures) do
                    local t=load(x[2])
                    if t then mid:SetTextureParameterValue(FName(x[1]),t) end
                end
            end
        else
            local m=load(rec.path)
            if m then c:SetMaterial(rec.slot,m) end
        end
    end
end
-- SBHair's look: {mesh=, anim=, physics= (paths, '' for none), rotation={Pitch=, Yaw=, Roll=}, location={X=, Y=, Z=},
-- mats= (snapshot of its material overrides)}.
local function read_hair(c)
    local anim,physics=valid(c.AnimClass),valid(c.PhysicsAssetOverride)
    local r,l=U.value_of(c.RelativeRotation),U.value_of(c.RelativeLocation)
    return {mesh=mesh_path(c) or '',anim=anim and path_of(anim) or '',physics=physics and path_of(physics) or '',
        rotation=r and {Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} or nil,location=l and {X=l.X,Y=l.Y,Z=l.Z} or nil,
        mats=snapshot(c)}
end
local function is_roster_hair(path)
    for _,id in ipairs(Roster.list) do
        local h=Roster.get(id).hair
        if h and h.mesh==path then return true end
    end
    return false
end
-- SBHair's kept look h back, only while it wears a roster row's hair: a hair the game put on since stays. Raises when
-- a call fails or a kept asset does not load. SetPhysicsAsset(nil) clears the override, SetAnimClass(nil) the class.
local function hair_back(c,h)
    if not (c and h and is_roster_hair(mesh_path(c))) then return end
    c:SetSkeletalMesh(h.mesh~='' and assert(load(h.mesh),name_of(h.mesh)..' cannot be loaded') or nil,true)
    c:SetAnimClass(h.anim~='' and assert(class_of(h.anim),name_of(h.anim)..' cannot be loaded') or nil)
    c:SetPhysicsAsset(load(h.physics),true)
    if h.rotation then c:K2_SetRelativeRotation(h.rotation,false,{},false) end
    -- USceneComponent.K2_SetRelativeLocation (name 0x146648868, build 26123051), as closet/ui/lights.lua calls it.
    if h.location then c:K2_SetRelativeLocation(h.location,false,{},false) end
    for _,slot in ipairs(overrides(c)) do c:SetMaterial(slot,nil) end
    put_back(c,h.mats) -- EVE's hair materials as the game had made them.
end
-- The same loads, reads and material writes for SB's menu stage (characters/stage.lua).
Wear.load,Wear.class_of,Wear.read_hair,Wear.snapshot,Wear.put_back=load,class_of,read_hair,snapshot,put_back
-- The roster rows' own materials (a row's materials field) taken off the body's slots that still hold them: a
-- material the game put on a slot since stays. Returns the slots cleared ({[slot]=true}).
local function roster_mats_off(c)
    local own,hits={},{}
    for _,id in ipairs(Roster.list) do
        for _,m in ipairs(Roster.get(id).materials or {}) do own[m.slot..'='..m.path]=true end
    end
    if not next(own) then return hits end
    pcall(function() each(c.OverrideMaterials,function(index,m)
        m=valid(m)
        if m and own[(index-1)..'='..path_of(m)] then hits[index-1]=true end
    end) end)
    for slot in pairs(hits) do c:SetMaterial(slot,nil) end
    return hits
end
-- The kept overrides on the slots in slots.
local function on_slots(mats,slots)
    local out={}
    for _,rec in ipairs(mats or {}) do if slots[rec.slot] then out[#out+1]=rec end end
    return out
end
local function read(p)
    local physics=valid(p.body.PhysicsAssetOverride)
    local k={body=mesh_path(p.body),face=mesh_path(p.face),physics=physics and path_of(physics) or '',hidden={},
        mats=snapshot(p.body),face_hidden=p.face.bHiddenInGame==true}
    for n,c in pairs(p.hairs) do k.hidden[n]=c.bHiddenInGame==true end
    if p.hairs[HAIR] then k.hair=read_hair(p.hairs[HAIR]) end
    return k
end
-- The kept look on p; with_body false leaves the body the game put on with the physics asset it set for it
-- (ASBCharacter::SetMeshInfo, 0x1420c0ba0, sets one through vtable +0x908, the SetPhysicsAsset that the exec thunk
-- 0x14492aea0 calls). Raises when a call fails.
local function give_back(p,k,with_body)
    if with_body~=false then
        p.body:SetSkeletalMesh(assert(load(k.body),name_of(k.body)..' cannot be loaded'),true)
        p.body:SetPhysicsAsset(load(k.physics),true) -- nil clears the override: the body's own physics asset.
    end
    -- A row's own materials off the body, the game's body included: SetSkeletalMesh keeps overrides.
    local cleared=roster_mats_off(p.body)
    if with_body~=false then
        -- The suit's overrides again, unless they never left (mix keeps them on, k.mixed). Under mix a row's own
        -- materials took the slots they share: those slots get the suit's overrides back.
        pcall(put_back,p.body,k.mixed and on_slots(k.mats,cleared) or k.mats)
    end
    p.face:SetSkeletalMesh(assert(load(k.face),name_of(k.face)..' cannot be loaded'),true)
    p.face:SetHiddenInGame(k.face_hidden==true,false)
    hair_back(p.hairs[HAIR],k.hair)
    for n,c in pairs(p.hairs) do c:SetHiddenInGame(k.hidden[n]==true,false) end
end

-- The kept overrides as one field: records joined by '|'. An asset is <slot>=<path>. A dynamic instance is
-- <slot>~<parent>, then ~s:<name>:<value>, ~v:<name>:<R>,<G>,<B>,<A> and ~t:<name>:<path> per value.
local function num(x) return string.format('%.9g',x) end
function Wear.mats_text(mats)
    local out={}
    for _,rec in ipairs(mats or {}) do
        if rec.dyn then
            local f={rec.slot..'~'..(rec.dyn.parent or '')}
            for _,x in ipairs(rec.dyn.scalars) do f[#f+1]='s:'..x[1]..':'..num(x[2]) end
            for _,x in ipairs(rec.dyn.vectors) do
                local c=x[2]
                f[#f+1]='v:'..x[1]..':'..num(c.R)..','..num(c.G)..','..num(c.B)..','..num(c.A)
            end
            for _,x in ipairs(rec.dyn.textures) do f[#f+1]='t:'..x[1]..':'..(x[2] or '') end
            out[#out+1]=table.concat(f,'~')
        else out[#out+1]=rec.slot..'='..tostring(rec.path) end
    end
    return table.concat(out,'|')
end
-- mats_text read back; a record it cannot read is left out.
function Wear.mats_of(field)
    local out={}
    for r in (field or ''):gmatch('[^|]+') do
        local slot,p=r:match('^(%d+)=(.+)$')
        if slot then out[#out+1]={slot=tonumber(slot),path=p}
        else
            local parts={}
            for x in (r..'~'):gmatch('([^~]*)~') do parts[#parts+1]=x end
            slot=tonumber(parts[1] or '')
            if slot then
                local d={parent=parts[2]~='' and parts[2] or nil,scalars={},vectors={},textures={}}
                for i=3,#parts do
                    local kind,name,v=parts[i]:match('^(%a):([^:]*):(.*)$')
                    if kind=='s' then d.scalars[#d.scalars+1]={name,tonumber(v)}
                    elseif kind=='v' then
                        local R,G,B,A=v:match('^([^,]+),([^,]+),([^,]+),([^,]+)$')
                        if R then
                            d.vectors[#d.vectors+1]={name,{R=tonumber(R),G=tonumber(G),B=tonumber(B),A=tonumber(A)}}
                        end
                    elseif kind=='t' then d.textures[#d.textures+1]={name,v~='' and v or nil} end
                end
                out[#out+1]={slot=slot,dyn=d}
            end
        end
    end
    return out
end

-- o: log (the [CH] lines), store (coop-character.txt through link.store), status (the link's status line),
-- closet_worn (Stellar Closet has a look on EVE), wear_worn (a coop wear suit is on her body), clock (seconds), size
-- (characters/size.lua's object, made here when nil).
-- coop-character.txt: the id, EVE's body path, face path, physics asset path ('' for none) and one 0 or 1 per hair
-- component in Wear.HAIRS order (1: hidden), 'mix' or '', then SBHair's kept mesh, AnimBP class, physics asset,
-- rotation (Pitch,Yaw,Roll) and location (X,Y,Z), all '' for a row without hair, then the body's kept material
-- overrides (mats_text), then 1 when Mesh_Face was hidden, then SBHair's kept material overrides (mats_text, '' for a
-- row without hair), tab-separated.
function Wear.new(o)
    local log=o.log
    local store=o.store or {save=function() return true end,load=function() end,clear=function() end}
    local clock=o.clock or os.clock
    local status=o.status or function() end
    local closet_worn=o.closet_worn or function() end
    local wear_worn=o.wear_worn or function() end
    local size=o.size or Size.new()
    local self={}
    local choice -- The roster id chosen, nil for none.
    local kept -- EVE's look while a character is chosen.
    local at -- The address of the body component that wears the character; nil while she is not on.
    local aside,foreign -- Why she is not on: 'cutscene', 'game' (foreign: the body it put) or 'outside'.
    local fights,stopped,restored={},false,false
    local seen,seen_at,grace=nil,0,0 -- The body path a new EVE shows, since when; the end of the grace after a re-put.
    local mixed=false -- coop character <name> mix: EVE's suit overrides stay on the character's body.
    local function line(id,k)
        local bits={}
        for i,n in ipairs(Wear.HAIRS) do bits[i]=k.hidden[n] and '1' or '0' end
        local f={id,k.body or '',k.face or '',k.physics,table.concat(bits),mixed and 'mix' or '','','','','',''}
        local h=Roster.get(id).hair and k.hair
        if h then
            local r,l=h.rotation,h.location
            f[7],f[8],f[9]=h.mesh,h.anim,h.physics
            f[10]=r and (r.Pitch..','..r.Yaw..','..r.Roll) or ''
            f[11]=l and (l.X..','..l.Y..','..l.Z) or ''
        end
        f[12]=Wear.mats_text(k.mats)
        f[13]=k.face_hidden and '1' or ''
        f[14]=h and Wear.mats_text(h.mats) or ''
        return table.concat(f,'\t')
    end
    -- The file's id and kept look, once a Lua load.
    local function restore()
        if restored then return end
        restored=true
        local f={}
        for x in ((store.load() or '')..'\t'):gmatch('([^\t]*)\t') do f[#f+1]=x end
        if (f[1] or '')=='' then return end
        if not Roster.get(f[1]) then
            store.clear()
            log('coop-character.txt: unknown character '..f[1]..', dropped')
            return
        end
        choice,kept=f[1],{body=f[2],face=f[3],physics=f[4] or '',hidden={}}
        for i,n in ipairs(Wear.HAIRS) do kept.hidden[n]=(f[5] or ''):sub(i,i)=='1' end
        mixed=f[6]=='mix'
        kept.mixed,kept.mats,kept.face_hidden=mixed,Wear.mats_of(f[12]),f[13]=='1'
        if (f[7] or '')~='' then
            local pitch,yaw,roll=(f[10] or ''):match('^([^,]+),([^,]+),([^,]+)$')
            local x,y,z=(f[11] or ''):match('^([^,]+),([^,]+),([^,]+)$')
            kept.hair={mesh=f[7],anim=f[8] or '',physics=f[9] or '',rotation=pitch
                and {Pitch=tonumber(pitch),Yaw=tonumber(yaw),Roll=tonumber(roll)} or nil,
                location=x and {X=tonumber(x),Y=tonumber(y),Z=tonumber(z)} or nil,mats=Wear.mats_of(f[14])}
        end
        log('coop-character.txt: '..choice..' goes on again once EVE is in the world')
    end
    local function theater()
        local f=(status() or ''):match('theater=(%S+)')
        return f and f~='none' and f~='fault' and f or nil
    end
    local function is_roster_body(path)
        for _,id in ipairs(Roster.list) do if Roster.get(id).body==path then return true end end
        return false
    end
    -- row on p. EVE's look is read first, unless the character is on these components already or their body still
    -- shows a character from an earlier Lua load (the file's kept look then). Every asset is loaded and the file
    -- written before anything changes. A failing call gives EVE's look back. Returns ok, why.
    local function wear(p,row)
        local h=row.hair or {}
        local a={body=load(row.body),face=load(row.face),physics=load(row.physics),hair=load(h.mesh),
            anim=class_of(h.anim),hair_physics=load(h.physics),mats={}}
        local need={{row.body,a.body},{row.face,a.face},{row.physics,a.physics},{h.mesh,a.hair},{h.anim,a.anim},
            {h.physics,a.hair_physics}}
        for i,m in ipairs(row.materials or {}) do
            a.mats[i]=load(m.path)
            need[#need+1]={m.path,a.mats[i]}
        end
        for _,x in ipairs(need) do
            if x[1] and not x[2] then return false,name_of(x[1])..' is missing on this PC' end
        end
        if row.hair and not p.hairs[HAIR] then return false,'EVE has no '..HAIR..' for '..row.name.."'s hair" end
        local was,sized,said=size.on()
        if row.resize then sized,said=size.apply(valid(a.body.Skeleton))
        else sized,said=size.restore() end
        if not sized then return false,row.name..': '..said end
        if row.resize then log(row.id..': '..said) end
        local addr=U.address(p.body)
        local k=kept
        if at~=addr and not (kept and is_roster_body(mesh_path(p.body))) then
            k=read(p)
            -- SBHair still wears a row's hair (the game put a body on, then a Lua reload): EVE's is the file's.
            if k.hair and is_roster_hair(k.hair.mesh) then k.hair=kept and kept.hair end
        end
        -- A file of a row without hair (a Lua reload under Tachy, then Kaya): SBHair still shows EVE's own.
        if not k.hair and p.hairs[HAIR] and not is_roster_hair(mesh_path(p.hairs[HAIR])) then
            k.hair=read_hair(p.hairs[HAIR])
        end
        local saved,why=store.save(line(row.id,k))
        if saved==false then
            -- The size as it was before this call: on for a resized character still worn, off for EVE.
            if was and not size.on() then
                local back,line=size.apply(was)
                if not back then log(row.id..': real size not put back: '..line) end
            elseif not was and size.on() then size.restore() end
            return false,'coop-character.txt not written ('..tostring(why)..')'
        end
        k.mixed=mixed -- Whether the suit's overrides stay on the body: give_back puts them again only when they left.
        local ok,e=pcall(function()
            p.body:SetSkeletalMesh(a.body,true)
            -- Her own materials, unless mix: the suit's overrides off (k.mats, given back by give_back).
            if not mixed then for _,slot in ipairs(overrides(p.body)) do p.body:SetMaterial(slot,nil) end
            else put_back(p.body,on_slots(k.mats,roster_mats_off(p.body))) end -- Another row's own materials off.
            -- The row's own materials on its slots, over the mesh's (and under mix over the suit's).
            for i,m in ipairs(row.materials or {}) do p.body:SetMaterial(m.slot,a.mats[i]) end
            -- No face of her own: EVE's kept face (another row's may be on), hidden under hide_face.
            p.face:SetSkeletalMesh(a.face or assert(load(k.face),name_of(k.face)..' cannot be loaded'),true)
            p.face:SetHiddenInGame(row.hide_face==true or k.face_hidden==true,false)
            p.body:SetPhysicsAsset(a.physics or load(k.physics),true)
            local c=p.hairs[HAIR]
            if row.hair then
                c:SetSkeletalMesh(a.hair,true)
                -- The row's hair in its own materials. The game dresses SBHair as each part (ASBCharacter::SetMeshInfo
                -- 0x1420c0ba0: OverrideMaterials at +0x538 emptied at 0x1420c12ec, the mesh set through vtable +0x910
                -- at 0x1420c1309, then vtable +0x5a0 for each slot of the mesh at 0x1420c1818; in vtable 0x145c7cfa0,
                -- the menu stage's, that slot is FUN_1440e9210: a dynamic instance of the slot's material). Seen in game
                -- on 2026-12-05: SetSkeletalMesh keeps the overrides, so the row's hair showed EVE's hair material on
                -- its own layout (EVE's colour, strands missing). Build 26123051.
                for _,slot in ipairs(overrides(c)) do c:SetMaterial(slot,nil) end
                c:SetAnimClass(a.anim)
                c:SetPhysicsAsset(a.hair_physics,true) -- nil: none, as the row's hair has.
                c:K2_SetRelativeRotation(row.hair.rotation,false,{},false)
                c:K2_SetRelativeLocation(row.hair.location,false,{},false)
            else hair_back(c,k.hair) end -- Another row's hair (Kaya, then Tachy): EVE's own back.
            for n,c in pairs(p.hairs) do
                local hide=row.hide_hair or k.hidden[n]==true
                if n==HAIR and row.hair then hide=false end
                c:SetHiddenInGame(hide,false)
            end
        end)
        if not ok then
            local back,missed=pcall(give_back,p,k)
            local _,unsized=size.restore()
            choice,kept,at,aside=nil,nil,nil,nil
            if back then store.clear() end -- Else the next Lua load tries again.
            log(string.format('%s failed: %s; %s; %s',row.id,tostring(e),back and "EVE's own look back"
                or "EVE's own look not given back: "..tostring(missed),unsized))
            return false,'EVE could not play as '..row.name..': '..tostring(e)
        end
        choice,kept,at,aside,foreign=row.id,k,addr,nil,nil
        return true
    end
    -- mix true: EVE's suit materials stay on the character's body (coop character <name> mix).
    function self.put(id,mix)
        restore()
        local row=Roster.get(id)
        if not row then return false,'no character '..tostring(id) end
        if closet_worn() then
            return false,'Stellar Closet has a look on EVE: coop closet off gives her own look back first'
        end
        if wear_worn() then return false,"a coop wear suit is on: coop wear off suit gives the game's back first" end
        if theater() then return false,'a cutscene plays: coop character works again after it' end
        local p=parts()
        if not p then return false,'no EVE in the world' end
        local was_mixed=mixed
        mixed=mix==true
        local ok,why=wear(p,row)
        if not ok then mixed=was_mixed; log('put '..id..' refused: '..why); return false,why end
        stopped,fights=false,{}
        for _,rec in ipairs(kept.mats or {}) do
            log(string.format('%s: suit material slot %d: %s',id,rec.slot,said(rec)))
        end
        log(string.format('put %s%s: %s, %s (was %s, %d suit material override(s) %s)',id,mixed and ' mix' or '',
            name_of(row.body),row.face and name_of(row.face) or 'no face',name_of(kept.body),#(kept.mats or {}),mixed and 'kept' or 'taken off'))
        return true,'EVE plays as '..row.name..(mixed and ' in her suit\'s materials' or '')
            ..'. coop character off gives her own look back.'
    end
    -- EVE's kept look back when her body still shows the character; the file goes once it is.
    function self.off()
        restore()
        if not choice then return true,'No character is worn.' end
        local row=Roster.get(choice)
        local p=parts()
        local said,ok,why='nothing to give back',true,nil
        if p and kept and mesh_path(p.body)==row.body then
            ok,why=pcall(give_back,p,kept)
            said=ok and "EVE's own look back" or 'not given back: '..tostring(why)
        end
        local sized,unsized=size.restore()
        log('off '..choice..': '..said..'; '..unsized)
        if not ok then return false,row.name..' is off: EVE\'s own look not given back: '..tostring(why) end
        store.clear()
        choice,kept,at,aside,foreign,stopped,mixed=nil,nil,nil,nil,nil,false,false
        if not sized then return false,row.name.." is off: EVE's own look is back; "..unsized end
        return true,row.name.." is off: EVE's own look is back."
    end
    function self.tick()
        restore()
        if not choice or stopped then return end
        local p=parts()
        if not p then return end -- A load or the title: she waits for EVE.
        local row=Roster.get(choice)
        local addr,body=U.address(p.body),mesh_path(p.body)
        local scene=theater()
        if scene then
            if body==row.body then give_back(p,kept)
            elseif at==addr then give_back(p,kept,false) end -- The game put a body on in the same tick: hers stays.
            at=nil
            if aside~='cutscene' then aside='cutscene'; log('aside for a cutscene ('..scene..')') end
            return
        end
        local why
        if at==addr then
            if body==row.body then return end
            at=nil
            give_back(p,kept,false) -- The game put a body on: hers stays.
            if body~=kept.body and clock()<grace then
                why='the game dressed EVE after the load' -- Her own look now: the re-put below reads it.
            elseif body~=kept.body then
                foreign=body
                if closet_worn() or wear_worn() then
                    aside='outside'
                    log('aside until coop character '..choice..': EVE wears '..name_of(body))
                else
                    aside='game'
                    log('aside: the game put '..name_of(body)..' on EVE; '..choice
                        .." comes back when EVE's own body does")
                end
                return
            else why="EVE's own body is back" end
        elseif (aside=='game' or aside=='outside') and body==row.body then
            -- The character's body handed back (coop wear off, a closet mix off): face and hair go on again.
            if closet_worn() or wear_worn() then return end
            why=row.name.."'s body is back"
        elseif aside=='game' then
            if body==foreign then return end
            if body~=kept.body then
                aside='outside'
                log('aside until coop character '..choice..': EVE wears '..name_of(body))
                return
            end
            why="EVE's own body is back"
        elseif aside=='outside' then return
        elseif aside=='cutscene' then why='the cutscene ended'
        else
            why=at and 'a new EVE' or 'coop-character.txt'
            -- Wait for the game to finish dressing the new EVE: her body path unchanged for SETTLE seconds.
            local t=clock()
            if body~=seen then seen,seen_at=body,t end
            if t-seen_at<Wear.SETTLE then return end
        end
        local now=clock()
        fights[#fights+1]=now
        while now-fights[1]>Wear.FIGHT.within do table.remove(fights,1) end
        if #fights>=Wear.FIGHT.puts then
            stopped,at,fights=true,nil,{}
            log('something outside keeps changing her body: '..choice..' stops until coop character '..choice)
            return
        end
        if closet_worn() or wear_worn() then
            aside,at='outside',nil
            log('aside until coop character '..choice..': EVE wears '..tostring(name_of(body)))
            return
        end
        local ok,e=wear(p,row)
        if ok and (why=='a new EVE' or why=='coop-character.txt') then grace=clock()+Wear.GRACE end
        if ok then log(choice..' on again ('..why..')')
        elseif choice then aside,at='outside',nil; log(choice..' not on again ('..why..'): '..tostring(e)) end
    end
    -- coop off: off under a guard.
    function self.stop()
        local ok,e=pcall(self.off)
        if not ok then log('stop: '..tostring(e)) end
    end
    function self.status()
        restore()
        if not choice then return true,'coop character: none. coop character list names the characters.' end
        local state=at and 'worn' or stopped and 'stopped: something outside kept changing her body'
            or aside=='cutscene' and 'aside for a cutscene'
            or aside=='game' and 'aside while the game shows '..name_of(foreign)
            or aside=='outside' and 'aside until coop character '..choice or 'waiting for EVE in the world'
        return true,'coop character: '..choice..(mixed and ' mix' or '')..', '..state
    end
    -- coop character probe: what the game does with the worn body now, for the log. How many BoneTree slots of the body's
    -- skeleton hold AnimationScaled (2), and the bone lengths the animation gives (world distances between joints from
    -- GetSocketLocation: thigh = Thigh to Calf, calf = Calf to Foot, upper arm = UpperArm to Forearm) with the
    -- pelvis height over Root. The lengths are the worn mesh's when the real size works, EVE's when it does not.
    -- Then the class of the body's PostProcessAnimInstance, its bDisablePostProcessBlueprint and the class of SBHair's
    -- AnimScriptInstance (reflected properties of USkeletalMeshComponent, UE 4.26 SkeletalMeshComponent.h): 'none'
    -- for no instance, '?' when the read fails.
    function self.probe()
        local p=parts()
        if not p then return false,'no EVE in the world' end
        local mesh=valid(p.body.SkeletalMesh)
        local sk=mesh and valid(mesh.Skeleton)
        local scaled,slots='?','?'
        if sk then
            pcall(function()
                local tree=U.value_of(sk.BoneTree)
                local n,k=tree:GetArrayNum(),0
                for i=1,n do if U.value_of(tree[i].TranslationRetargetingMode)==2 then k=k+1 end end
                scaled,slots=k,n
            end)
        end
        local function at(bone)
            local ok,v=pcall(function() return U.value_of(p.body:GetSocketLocation(FName(bone))) end)
            return ok and v and {v.X,v.Y,v.Z} or nil
        end
        local function far(a,b)
            local x,y=at(a),at(b)
            if not (x and y) then return '?' end
            return string.format('%.1f',math.sqrt((x[1]-y[1])^2+(x[2]-y[2])^2+(x[3]-y[3])^2))
        end
        local root,pelvis=at('Root'),at('Bip001-Pelvis')
        local function class_name(o)
            local ok,v=pcall(function() local x=valid(o); return x and name_of(path_of(x:GetClass())) or 'none' end)
            return ok and v or '?'
        end
        local ok_pp,pp_off=pcall(function() return tostring(U.value_of(p.body.bDisablePostProcessBlueprint)) end)
        local line=string.format('probe %s: %s of %s slots AnimationScaled; thigh L %s R %s, calf L %s R %s,'
            ..' upper arm L %s cm; pelvis %s cm over Root; post-process %s (disabled %s), hair AnimBP %s',
            mesh and name_of(path_of(mesh)) or '?',scaled,slots,
            far('Bip001-L-Thigh','Bip001-L-Calf'),far('Bip001-R-Thigh','Bip001-R-Calf'),
            far('Bip001-L-Calf','Bip001-L-Foot'),far('Bip001-R-Calf','Bip001-R-Foot'),
            far('Bip001-L-UpperArm','Bip001-L-Forearm'),
            root and pelvis and string.format('%.1f',pelvis[3]-root[3]) or '?',
            class_name(p.body.PostProcessAnimInstance),ok_pp and pp_off or '?',
            class_name(p.hairs[HAIR] and p.hairs[HAIR].AnimScriptInstance))
        log(line)
        return true,'coop character: '..line
    end
    -- The id worn on EVE now, or nil.
    function self.worn() return at and choice or nil end
    return self
end
return Wear
