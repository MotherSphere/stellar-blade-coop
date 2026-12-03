-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's wear: a characters/roster.lua row on EVE's own components. Her body component (Mesh, CharacterMesh0)
-- gets the row's body and Mesh_Face its face. The body gets the row's physics asset when it has one. Her hair
-- components SBHair, SBPonytail and SBPonytailShort are hidden in game (the row's hair is in its body). Her AnimBP
-- stays, so she keeps EVE's moves. Mesh_Face, SBHair, SBPonytail and SBPonytailShort are object properties of
-- CH_P_EVE_01_Blueprint_C (its pak data, build 26123051). Display only: nothing of the game's state is written. Before
-- the first change, EVE's look (body and face paths, the body's physics asset override, the hidden state of each hair
-- component) is kept with the id in coop-character.txt (link.store), so coop character off, coop off and a Lua reload
-- give it back. The file's id goes on again at the first tick with EVE in the world. The tick (250 ms, main/pass.lua):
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
-- EVE's components ({body=, face=, hairs={<name>=<component>}}), or nil with no EVE in the world.
local function parts()
    local eve=U.her(valid(UE.GetPlayer()))
    local body,face=eve and valid(eve.Mesh),eve and valid(eve.Mesh_Face)
    if not (body and face) then return nil end
    local hairs={}
    for _,n in ipairs(Wear.HAIRS) do hairs[n]=valid(eve[n]) end
    return {body=body,face=face,hairs=hairs}
end
-- EVE's look on p: {body=, face=, physics=<path or ''>, hidden={<hair name>=bool}}.
-- The body's material overrides as the game set them for EVE's suit ({slot=<0-based>, mat=}): some suits (the TypeB
-- variants) are overrides on the component. SetSkeletalMesh keeps them, so they would land on the character's slots by
-- number (seen in game on 2026-12-03: Tachy's body wore CH_P_EVE_46_TypeB's materials). Objects, never written to the
-- file: a dynamic instance has no path.
local function overrides(c)
    local out={}
    pcall(function()
        each(c.OverrideMaterials,function(index,m) m=valid(m); if m then out[#out+1]={slot=index-1,mat=m} end end)
    end)
    return out
end
-- One override for the log: its path, and for a dynamic instance (made at run time) its parents' paths and the values
-- set on it (UMaterialInstance's reflected ScalarParameterValues, VectorParameterValues, TextureParameterValues), so a
-- look kept with mix can be written down as a fixed outfit.
local function said(m)
    local out=path_of(m) or '?'
    pcall(function()
        local mid=StaticFindObject('/Script/Engine.MaterialInstanceDynamic')
        if not (mid and m:IsA(mid)) then return end
        local parents,p={},valid(m.Parent)
        while p and #parents<4 do parents[#parents+1]=path_of(p); p=p:IsA(mid) and valid(p.Parent) or nil end
        local values={}
        each(m.ScalarParameterValues,function(_,v)
            values[#values+1]=text(U.value_of(v.ParameterInfo).Name)..'='..tostring(v.ParameterValue) end)
        each(m.VectorParameterValues,function(_,v)
            local c=U.value_of(v.ParameterValue)
            local name=text(U.value_of(v.ParameterInfo).Name)
            values[#values+1]=string.format('%s=(%.4g,%.4g,%.4g,%.4g)',name,c.R,c.G,c.B,c.A)
        end)
        each(m.TextureParameterValues,function(_,v)
            local t=valid(v.ParameterValue)
            values[#values+1]=text(U.value_of(v.ParameterInfo).Name)..'='..(t and path_of(t) or 'none') end)
        out=out..' dynamic of '..table.concat(parents,' < ')..' {'..table.concat(values,'; ')..'}'
    end)
    return out
end
local function read(p)
    local physics=valid(p.body.PhysicsAssetOverride)
    local k={body=mesh_path(p.body),face=mesh_path(p.face),physics=physics and path_of(physics) or '',hidden={},
        mats=overrides(p.body)}
    for n,c in pairs(p.hairs) do k.hidden[n]=c.bHiddenInGame==true end
    return k
end
-- The kept look on p; with_body false leaves the body the game put on with the physics asset it set for it
-- (ASBCharacter::SetMeshInfo, 0x1420c0ba0, sets one through vtable +0x908, the SetPhysicsAsset that the exec thunk
-- 0x14492aea0 calls). Raises when a call fails.
local function give_back(p,k,with_body)
    if with_body~=false then
        p.body:SetSkeletalMesh(assert(load(k.body),name_of(k.body)..' cannot be loaded'),true)
        p.body:SetPhysicsAsset(load(k.physics),true) -- nil clears the override: the body's own physics asset.
        for _,o in ipairs(k.mats or {}) do if valid(o.mat) then p.body:SetMaterial(o.slot,o.mat) end end
    end
    p.face:SetSkeletalMesh(assert(load(k.face),name_of(k.face)..' cannot be loaded'),true)
    for n,c in pairs(p.hairs) do c:SetHiddenInGame(k.hidden[n]==true,false) end
end

-- o: log (the [CH] lines), store (coop-character.txt through link.store), status (the link's status line),
-- closet_worn (Stellar Closet has a look on EVE), wear_worn (a coop wear suit is on her body), clock (seconds), size
-- (characters/size.lua's object, made here when nil).
-- coop-character.txt: the id, EVE's body path, face path, physics asset path ('' for none) and one 0 or 1 per hair
-- component in Wear.HAIRS order (1: hidden), tab-separated.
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
        return table.concat({id,k.body or '',k.face or '',k.physics,table.concat(bits),mixed and 'mix' or ''},'\t')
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
        local a={body=load(row.body),face=load(row.face),physics=load(row.physics)}
        for _,key in ipairs({'body','face','physics'}) do
            if row[key] and not a[key] then return false,name_of(row[key])..' is missing on this PC' end
        end
        local was,sized,said=size.on()
        if row.resize then sized,said=size.apply(valid(a.body.Skeleton))
        else sized,said=size.restore() end
        if not sized then return false,row.name..': '..said end
        if row.resize then log(row.id..': '..said) end
        local addr=U.address(p.body)
        local k=kept
        if at~=addr and not (kept and is_roster_body(mesh_path(p.body))) then k=read(p) end
        local saved,why=store.save(line(row.id,k))
        if saved==false then
            -- The size as it was before this call: on for a resized character still worn, off for EVE.
            if was and not size.on() then
                local back,line=size.apply(was)
                if not back then log(row.id..': real size not put back: '..line) end
            elseif not was and size.on() then size.restore() end
            return false,'coop-character.txt not written ('..tostring(why)..')'
        end
        local ok,e=pcall(function()
            p.body:SetSkeletalMesh(a.body,true)
            -- Her own materials, unless mix: the suit's overrides off (k.mats, given back by give_back).
            if not mixed then for _,o in ipairs(overrides(p.body)) do p.body:SetMaterial(o.slot,nil) end end
            p.face:SetSkeletalMesh(a.face,true)
            p.body:SetPhysicsAsset(a.physics or load(k.physics),true)
            for n,c in pairs(p.hairs) do c:SetHiddenInGame(row.hide_hair or k.hidden[n]==true,false) end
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
        for _,o in ipairs(kept.mats or {}) do
            log(string.format('%s: suit material slot %d: %s',id,o.slot,said(o.mat)))
        end
        log(string.format('put %s%s: %s, %s (was %s, %d suit material override(s) %s)',id,mixed and ' mix' or '',
            name_of(row.body),name_of(row.face),name_of(kept.body),#(kept.mats or {}),mixed and 'kept' or 'taken off'))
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
    -- The id worn on EVE now, or nil.
    function self.worn() return at and choice or nil end
    return self
end
return Wear
