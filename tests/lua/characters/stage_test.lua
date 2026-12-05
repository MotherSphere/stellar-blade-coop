-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A roster row on SB's menu stage (characters/stage.lua) over a fake BP_Studio_GameMenu_C: each row puts its body,
-- face, hair and hidden parts on the stage EVE's components, a row's hair without the hair materials SB's dressing put
-- on EVE's fringe; EVE's entry and off give back exactly what the stage had;
-- an asset missing refuses with nothing changed; nothing reaches characters/size.lua; the rebuild hook registers once,
-- with one log line and no retry in the same map when it fails; the hook body does nothing with no row shown; after
-- SB rebuilt the stage EVE it keeps SB's new values and shows the row again, so off gives back the rebuilt look. The
-- menu show: Menu_Start, then Menu_Loop once Start is over, then never again on that stage while our entry stays (a row
-- swap neither); a new entry starts again with Menu_Start. The DLL's enter dresses an empty stage EVE (its
-- NotifyBP_SetupTarget keeps a row shown before it); EVE's entry gives the dressed look back and asks the dressing
-- again while entered. The DLL's answers: each mapped to its
-- line, missing to the notice, a leave answered wait asked again at each tick, close gives EVE back before the leave,
-- the show played each tick while our entry is on, a first tick with the stage still entered leaves it, a missing
-- export logged once. The stage is found again by its name, not by a walk, while it holds that address; a gone stage
-- is walked for anew; two stages in the player's world refuse; one in another world is passed over. The hook works on
-- its context's stage only. A leave answered off while entered calls o.stuck once. A row with resize=true holds its own
-- claim on core/skeleton_size.lua while it shows. Once Menu_Loop starts, a camera holds the view until the leave. Then
-- the wiring: coop character stage, the hook's M.off_modules check.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={GetPlayer=function() return nil end}
FName=function(x) return x end
-- characters/size.lua writes the shared skeleton: any read of it here fails the test.
local size_reads=0
package.loaded['characters.size']=setmetatable({},{__index=function(_,k) size_reads=size_reads+1; error('size.lua: '..k) end})
local Roster=require('characters.roster')
local MID_CLASS={}
local EVE_BODY='/Game/Art/Character/PC/CH_P_EVE_08/CH_P_EVE_08.CH_P_EVE_08'
local EVE_FACE='/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3'
local EVE_HAIR='/Game/Art/Character/PC/CH_P_EVE_Hair/CH_P_EVE_Hair_Seperate_001-1.CH_P_EVE_Hair_Seperate_001-1'
local EVE_HAIR_MAT='/Game/Art/Character/PC/CH_P_EVE_Hair/MI_CH_P_EVE_Hair_01.MI_CH_P_EVE_Hair_01'
local EVE_TAIL='/Game/Art/Character/PC/CH_P_EVE_Hair/CH_P_EVE_Hair_PonyTail_2.CH_P_EVE_Hair_PonyTail_2'
local EVE_PHYSICS='/Game/Art/Character/PC/CH_P_EVE_09/CH_P_EVE_09_Physics.CH_P_EVE_09_Physics'
local STUDIO_ANIM='/Game/Art/Character/PC/CH_P_EVE_01/Blueprints/CH_P_EVE_01_AnimBP_Studio.CH_P_EVE_01_AnimBP_Studio_C'
local SUIT_MAT='/Game/Art/Character/PC/CH_P_EVE_08/MI_CH_P_EVE_08_Suit.MI_CH_P_EVE_08_Suit'
local SKIN_MAT='/Game/Art/Character/PC/CH_P_EVE_08/MI_CH_P_EVE_08_Skin.MI_CH_P_EVE_08_Skin'
local SWORD='/Game/Art/Character/Weapon/Sword/CH_W_Sword_01/CH_W_Sword_01.CH_W_Sword_01'
local PARTS={'MeshBody','Mesh_Face_Jali','Mesh_Frindge','Mesh_Ponytail','Mesh_Acc1','Mesh_Acc2','Mesh_Weapon'}

local function obj(path)
    local o={path=path,alive=true}
    o.type=function() return 'UObject' end
    function o:IsA(class) return class~=nil and self.class==class end
    function o:IsValid() return self.alive end
    function o:GetFullName() return 'Class '..self.path end
    return o
end
local addresses=0
local function world()
    local w={log={},calls={},gone={},memory={},hooks={},still={},finds={},sim={},written={}}
    StaticFindObject=function(path) w.finds[path]=(w.finds[path] or 0)+1; return w.memory[path] end
    LoadAsset=function(path)
        if w.gone[path] then return nil end
        w.memory[path]=w.memory[path] or obj(path)
        if not w.gone[path..'_C'] then w.memory[path..'_C']=w.memory[path..'_C'] or obj(path..'_C') end
        return w.memory[path]
    end
    w.memory['/Script/Engine.MaterialInstanceDynamic']=MID_CLASS
    local function component(map,name)
        local c=obj(map..':PersistentLevel.BP_Studio_GameMenu_2.'..name)
        c.bHiddenInGame,c.OverrideMaterials=false,{}
        c.RelativeRotation,c.RelativeLocation={Pitch=0,Yaw=0,Roll=0},{X=0,Y=0,Z=0}
        local function did(what) w.calls[#w.calls+1]=name..':'..what end
        -- The stage BP's MeshBody simulates (BodyInstance bSimulatePhysics). w.written: whether the body simulated
        -- at each mesh or physics asset write on it.
        c.BodyInstance={bSimulatePhysics=name=='MeshBody'}
        function c:SetSimulatePhysics(on) w.sim[#w.sim+1]=name..':'..tostring(on); self.BodyInstance.bSimulatePhysics=on end
        local function wrote() if name=='MeshBody' then w.written[#w.written+1]=c.BodyInstance.bSimulatePhysics end end
        function c:SetSkeletalMesh(m,reset) assert(reset==true); did('mesh'); wrote(); self.SkeletalMesh=m end
        function c:SetPhysicsAsset(p,reinit) assert(reinit==true); did('physics'); wrote(); self.PhysicsAssetOverride=p end
        function c:SetHiddenInGame(h,children) assert(children==false); did('hidden'); self.bHiddenInGame=h end
        function c:SetAnimClass(cls) did('anim'); self.AnimClass=cls end
        function c:SetAllBodiesBelowSimulatePhysics(bone,on,me)
            w.still[#w.still+1]=name..':'..bone..':'..tostring(on)..':'..tostring(me)
        end
        function c:ResetAllBodiesSimulatePhysics() w.still[#w.still+1]=name..':reset' end
        function c:K2_SetRelativeRotation(r,sweep,hit,teleport)
            assert(sweep==false and teleport==false); did('rotation')
            self.RelativeRotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
        end
        function c:K2_SetRelativeLocation(l,sweep,hit,teleport)
            assert(sweep==false and teleport==false); did('location'); self.RelativeLocation={X=l.X,Y=l.Y,Z=l.Z}
        end
        -- UE grows the TArray with empty slots up to i (UE 4.26 MeshComponent.cpp:48-52): never holes.
        function c:SetMaterial(i,m)
            did('material')
            for j=#self.OverrideMaterials+1,i do self.OverrideMaterials[j]=false end
            self.OverrideMaterials[i+1]=m or false
        end
        function c:CreateDynamicMaterialInstance(i,parent)
            did('material')
            local mid=obj(parent.path..'_MID'); mid.class=MID_CLASS; mid.Parent=parent
            mid.ScalarParameterValues,mid.VectorParameterValues,mid.TextureParameterValues={},{},{}
            function mid:SetVectorParameterValue(n,v)
                self.VectorParameterValues[#self.VectorParameterValues+1]={ParameterInfo={Name=n},ParameterValue=v}
            end
            function mid:SetScalarParameterValue(n,v)
                self.ScalarParameterValues[#self.ScalarParameterValues+1]={ParameterInfo={Name=n},ParameterValue=v}
            end
            function mid:SetTextureParameterValue() end
            for j=#self.OverrideMaterials+1,i do self.OverrideMaterials[j]=false end
            self.OverrideMaterials[i+1]=mid
            return mid
        end
        return c
    end
    -- A stage as the pak has it: EVE in CH_P_EVE_08 with CH_P_EVE_09's physics asset, the studio AnimBP, her suit's
    -- overrides on slots 0 (an asset) and 2 (a dynamic instance), the fringe at 90/180/90 with a dynamic instance of
    -- her hair material on slot 0 (SB's dressing makes one for each slot), the sword; no accessory.
    function w.make(map)
        local s=obj(map..':PersistentLevel.BP_Studio_GameMenu_2')
        addresses=addresses+1
        s.addr=addresses
        function s:GetAddress() return self.addr end
        function s:GetWorld() return self.world end
        s.root,s.turn={X=-34765,Y=19951,Z=-492.2},0 -- E04's studio root (no rotation stored).
        function s:K2_GetActorLocation() return self.root end
        function s:K2_GetActorRotation() return {Pitch=0,Yaw=self.turn,Roll=0} end
        w.memory[s.path]=s -- StaticFindObject finds it by its name while it lives.
        for _,n in ipairs(PARTS) do s[n]=component(map,n) end
        s.MeshBody.SkeletalMesh,s.MeshBody.PhysicsAssetOverride=LoadAsset(EVE_BODY),LoadAsset(EVE_PHYSICS)
        LoadAsset(STUDIO_ANIM:sub(1,-3))
        s.MeshBody.AnimClass=w.memory[STUDIO_ANIM]
        s.MeshBody.RelativeLocation,s.MeshBody.RelativeRotation={X=0,Y=0,Z=400},{Pitch=0,Yaw=180,Roll=0}
        s.MeshBody.OverrideMaterials[1]=LoadAsset(SUIT_MAT)
        local mid=s.MeshBody:CreateDynamicMaterialInstance(2,LoadAsset(SKIN_MAT))
        mid:SetScalarParameterValue('Wet',0.25)
        mid:SetVectorParameterValue('Tint',{R=1,G=0.5,B=0.25,A=1})
        s.Mesh_Face_Jali.SkeletalMesh=LoadAsset(EVE_FACE)
        s.Mesh_Frindge.SkeletalMesh=LoadAsset(EVE_HAIR)
        s.Mesh_Frindge.RelativeRotation={Pitch=90,Yaw=180,Roll=90}
        s.Mesh_Frindge:CreateDynamicMaterialInstance(0,LoadAsset(EVE_HAIR_MAT))
        s.Mesh_Ponytail.SkeletalMesh=LoadAsset(EVE_TAIL)
        s.Mesh_Weapon.SkeletalMesh=LoadAsset(SWORD)
        w.calls={}
        return s
    end
    w.studio=w.make('/Game/Maps/A/A_P.A_P')
    w.walks=0
    FindAllOf=function(name)
        assert(name=='BP_Studio_GameMenu_C')
        w.walks=w.walks+1
        return w.studios or {w.studio}
    end
    package.loaded['core.unreal']=nil
    package.loaded['characters.wear']=nil
    package.loaded['characters.stage']=nil
    w.Stage=require('characters.stage')
    w.st=w.Stage.new({log=function(m) w.log[#w.log+1]=m end,hook=function(path,cb)
        w.hooks[#w.hooks+1]=path
        if w.hook_fails then error(w.hook_fails) end
        w.cb=cb
    end,native=function(name) if w.native then return w.native(name) end return nil,'no dll' end,
    stuck=function() w.stuck=(w.stuck or 0)+1 end})
    return w
end
-- What a component shows, read field by field (dynamic instances by parent and values).
local function look(c)
    local mats={}
    for i,m in ipairs(c.OverrideMaterials) do
        if m and m.class==MID_CLASS then
            local v={}
            for _,x in ipairs(m.ScalarParameterValues) do v[#v+1]=x.ParameterInfo.Name..'='..x.ParameterValue end
            for _,x in ipairs(m.VectorParameterValues) do
                local p=x.ParameterValue
                v[#v+1]=x.ParameterInfo.Name..'='..p.R..','..p.G..','..p.B..','..p.A
            end
            mats[#mats+1]=(i-1)..'~'..m.Parent.path..'{'..table.concat(v,';')..'}'
        elseif m then mats[#mats+1]=(i-1)..'='..m.path end
    end
    local r,l=c.RelativeRotation,c.RelativeLocation
    return table.concat({c.SkeletalMesh and c.SkeletalMesh.path or '',c.AnimClass and c.AnimClass.path or '',
        c.PhysicsAssetOverride and c.PhysicsAssetOverride.path or '',table.concat(mats,'|'),
        r.Pitch..','..r.Yaw..','..r.Roll,l.X..','..l.Y..','..l.Z,tostring(c.bHiddenInGame)},' ')
end
local function looks(s)
    local out={}
    for _,n in ipairs(PARTS) do out[n]=look(s[n]) end
    return out
end
local function same_looks(a,b)
    for _,n in ipairs(PARTS) do assert(a[n]==b[n],n..': '..b[n]..' instead of '..a[n]) end
end
local function path(c) return c.SkeletalMesh and c.SkeletalMesh.path or nil end
-- The override slots that hold a material (a cleared slot stays in the array, empty).
local function held(c)
    local n=0
    for _,m in ipairs(c.OverrideMaterials) do if m then n=n+1 end end
    return n
end
local function touched(w,name)
    for _,c in ipairs(w.calls) do if c:find(name..':',1,true)==1 then return true end end
    return false
end

-- Each row: its parts on the stage EVE, the studio AnimBP kept, accessories and sword untouched; then EVE back.
for _,id in ipairs(Roster.list) do
    local row=Roster.get(id)
    local w=world()
    local s=w.studio
    local before=looks(s)
    local ok,line=w.st.show(id)
    assert(ok and line==row.name..' is on the menu stage. coop character stage off gives EVE back.',id..': '..line)
    assert(path(s.MeshBody)==row.body,id..' body')
    assert(s.MeshBody.AnimClass.path==STUDIO_ANIM and not touched(w,'MeshBody:anim'),id..': the studio AnimBP stays')
    assert((s.MeshBody.PhysicsAssetOverride and s.MeshBody.PhysicsAssetOverride.path)==row.physics,
        id..": the row's physics asset, else none (the mesh's own)")
    local want={}
    for _,m in ipairs(row.materials or {}) do want[m.slot+1]=m.path end
    for i=1,math.max(#s.MeshBody.OverrideMaterials,#want) do
        local m=s.MeshBody.OverrideMaterials[i]
        assert((m and m.path or nil)==want[i],id..': body material slot '..(i-1))
    end
    assert(path(s.Mesh_Face_Jali)==(row.face or EVE_FACE),id..' face')
    assert(s.Mesh_Face_Jali.bHiddenInGame==(row.hide_face==true),id..' face hidden under hide_face')
    if row.hair then
        local h,f=row.hair,s.Mesh_Frindge
        assert(path(f)==h.mesh and f.AnimClass.path==h.anim and f.PhysicsAssetOverride==nil,id..' hair')
        assert(f.RelativeRotation.Pitch==h.rotation.Pitch and f.RelativeRotation.Yaw==h.rotation.Yaw
            and f.RelativeRotation.Roll==h.rotation.Roll and f.RelativeLocation.X==h.location.X
            and f.RelativeLocation.Y==h.location.Y and f.RelativeLocation.Z==h.location.Z,id..' hair rotation, location')
        assert(f.bHiddenInGame==false,id..' hair shown')
        assert(held(f)==0,id..": EVE's hair materials off the row's hair (its own materials show)")
    else
        assert(path(s.Mesh_Frindge)==EVE_HAIR and s.Mesh_Frindge.AnimClass==nil
            and s.Mesh_Frindge.RelativeRotation.Pitch==90,id..": EVE's fringe kept")
        assert(held(s.Mesh_Frindge)==1 and s.Mesh_Frindge.OverrideMaterials[1].Parent.path==EVE_HAIR_MAT,
            id..": EVE's fringe keeps her hair material")
        assert(s.Mesh_Frindge.bHiddenInGame==(row.hide_hair==true),id..' fringe hidden under hide_hair')
    end
    assert(path(s.Mesh_Ponytail)==EVE_TAIL and s.Mesh_Ponytail.bHiddenInGame==(row.hide_hair==true),id..' ponytail')
    for _,n in ipairs({'Mesh_Acc1','Mesh_Acc2','Mesh_Weapon'}) do
        assert(not touched(w,n),id..': '..n..' untouched')
    end
    assert(#w.hooks==1 and w.hooks[1]==w.Stage.HOOK,id..': the hook once')
    ok,line=w.st.off()
    assert(ok and line=='EVE is on the menu stage.',line)
    same_looks(before,looks(s))
end

-- One row, then another, then EVE's entry: exactly what the stage had, the dynamic instance made again.
local w=world()
local s=w.studio
local before=looks(s)
assert(w.st.show('lily'))
assert(w.st.show('tachy'))
assert(path(s.Mesh_Frindge)==EVE_HAIR and s.Mesh_Frindge.AnimClass==nil and s.Mesh_Frindge.bHiddenInGame==true
    and s.Mesh_Frindge.RelativeRotation.Pitch==90,"Lily's hair off under Tachy: EVE's fringe back, hidden")
local ok,line=w.st.show('eve')
assert(ok and line=='EVE is on the menu stage.',line)
same_looks(before,looks(s))
ok,line=w.st.off()
assert(ok and line=='EVE is on the menu stage.',line)
same_looks(before,looks(s))
assert(#w.hooks==1,'One hook a Lua load')

-- A value SB wrote since the swap stays at off: a face SB put on is not ours.
w=world()
s=w.studio
assert(w.st.show('raven'))
s.Mesh_Face_Jali.SkeletalMesh=LoadAsset('/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali4.CH_P_EVE_Face_Jali4')
assert(w.st.off())
assert(path(s.Mesh_Face_Jali):find('Jali4',1,true),'A face SB put on since stays')
assert(path(s.MeshBody)==EVE_BODY,"The body still showed the row's: EVE's back")

-- A missing asset: refused, the stage untouched, nothing kept.
w=world()
before=looks(w.studio)
w.gone[Roster.get('raven').physics]=true
ok,line=w.st.show('raven')
assert(not ok and line=='CH_M_NA_53_Physics is missing on this PC',line)
same_looks(before,looks(w.studio))
assert(#w.calls==0,'No call on the stage')
ok,line=w.st.off()
assert(ok and line=='EVE is on the menu stage.',line)
assert(#w.calls==0,'Nothing to give back')

-- No stage in this map (Ending_P, Epilogue_P), an unknown id.
w=world()
w.studios={}
ok,line=w.st.show('tachy')
assert(not ok and line=='no stage in this map',line)
assert(#w.hooks==0,'No hook without the class found')
ok,line=w.st.show('nobody')
assert(not ok and line=='no character nobody',line)

-- The hook body with no row shown: no call.
w=world()
w.st.rebuilt()
assert(#w.calls==0,'Nothing shown: the hook does nothing')
assert(w.st.show('kaya'))
assert(w.st.off())
w.calls={}
w.cb(w.studio)
assert(#w.calls==0,'Shown then off: the hook does nothing')

-- SB rebuilds the stage EVE while Lily shows (a new suit from the menu): its body, its overrides and a new fringe
-- mesh. Its mesh set leaves Lily's AnimBP on the fringe and the ponytail hidden. The hook keeps SB's values, shows
-- Lily again; off then gives back the rebuilt look with EVE's own fringe AnimBP (none) and ponytail shown.
w=world()
s=w.studio
assert(w.st.show('lily'))
local NEW_BODY='/Game/Art/Character/PC/CH_P_EVE_03/CH_P_EVE_03_Body.CH_P_EVE_03_Body'
local NEW_MAT='/Game/Art/Character/PC/CH_P_EVE_03/MI_CH_P_EVE_03.MI_CH_P_EVE_03'
local NEW_HAIR='/Game/Art/Character/PC/CH_P_EVE_Hair/CH_P_EVE_Hair_Seperate_002.CH_P_EVE_Hair_Seperate_002'
s.MeshBody.SkeletalMesh=LoadAsset(NEW_BODY)
s.MeshBody.OverrideMaterials={LoadAsset(NEW_MAT)}
s.MeshBody.PhysicsAssetOverride=LoadAsset(EVE_PHYSICS)
s.Mesh_Frindge.SkeletalMesh=LoadAsset(NEW_HAIR)
w.cb(w.make('/Game/Maps/B/B_P.B_P'))
assert(path(s.MeshBody)==NEW_BODY,"Another stage's rebuild: nothing on this one")
w.calls={}
w.cb(s)
assert(path(s.MeshBody)==Roster.get('lily').body and held(s.MeshBody)==0
    and s.MeshBody.PhysicsAssetOverride==nil,'Lily on again over the rebuild')
assert(path(s.Mesh_Frindge)==Roster.get('lily').hair.mesh,"Lily's hair on again")
assert(w.st.off())
assert(path(s.MeshBody)==NEW_BODY and s.MeshBody.OverrideMaterials[1].path==NEW_MAT
    and held(s.MeshBody)==1 and s.MeshBody.PhysicsAssetOverride.path==EVE_PHYSICS,'The rebuilt body back')
assert(path(s.Mesh_Frindge)==NEW_HAIR and s.Mesh_Frindge.AnimClass==nil
    and s.Mesh_Frindge.RelativeRotation.Pitch==90 and s.Mesh_Frindge.bHiddenInGame==false,
    "The rebuilt fringe with EVE's own AnimBP (none), rotation and shown state")
assert(s.Mesh_Ponytail.bHiddenInGame==false,'The ponytail shown again')

-- A new map: the old stage's values are dropped, never written on the new stage.
w=world()
assert(w.st.show('tachy'))
local second=w.make('/Game/Maps/B/B_P.B_P')
w.studio.alive=false -- The old map's stage went with its map.
w.studios={second}
before=looks(second)
assert(w.st.show('raven'))
assert(#w.hooks==1,'Hooked once: no new try on the new map')
assert(w.st.off())
same_looks(before,looks(second))

-- The hook fails: one log line, no retry on the same map's stage, a retry on another map's stage.
w=world()
w.hook_fails='no such function'
assert(w.st.show('tachy'))
assert(w.st.show('raven'))
assert(#w.hooks==1,'No retry in the same map')
local said=0
for _,l in ipairs(w.log) do if l:find('no rebuild hook',1,true) then said=said+1 end end
assert(said==1,'One log line')
w.studio.alive=false
w.studios={w.make('/Game/Maps/B/B_P.B_P')}
assert(w.st.show('kaya'))
assert(#w.hooks==2,'Another map: one more try')

assert(size_reads==0,'Nothing reached characters/size.lua')

-- The menu show: Menu_Start, then Menu_Loop once Start is over (IsPlayingShow false for both), then no call more.
-- s.playing is what the studio plays; s.played the PlayShow calls with their arguments.
local function shows(s)
    s.playing,s.played={},{}
    function s:IsPlayingShow(tag) return self.playing[tag]==true end
    function s:PlayShow(tag,param,same)
        self.played[#self.played+1]=tag..' blend='..tostring(param.bBlendCamera)..' same='..tostring(same)
        if self.refuse then return false end
        self.playing[tag]=true
        return true
    end
    return s
end
w=world()
s=shows(w.studio)
assert(w.st.pose())
assert(#s.played==1 and s.played[1]=='Menu_Start blend=false same=true',tostring(s.played[1]))
assert(w.st.pose())
assert(#s.played==1,'Menu_Start plays: no call')
s.playing={}
assert(w.st.pose())
assert(#s.played==2 and s.played[2]=='Menu_Loop blend=false same=true',tostring(s.played[2]))
assert(w.st.pose())
assert(#s.played==2,'Menu_Loop plays: no call')
-- One pass of Menu_Loop is over: the studio took it out of its playing map (IsPlayingShow false) while EVE's idle goes
-- on. A pose each second after that, and a row swap, play nothing: a new PlayShow would start the idle again.
s.playing={}
for _=1,5 do assert(w.st.pose()) end
assert(w.st.show('tachy') and w.st.pose())
assert(#s.played==2,'Menu_Loop started once: '..#s.played..' PlayShow calls')
-- A show already playing on the stage (SB's menu played it): no call at all, then none once it is over.
w=world()
s=shows(w.studio)
s.playing.Menu_Loop=true
assert(w.st.pose())
assert(#s.played==0,'Menu_Loop already plays: no call')
s.playing={}
assert(w.st.pose() and #s.played==0,'Menu_Loop seen: not started again')
-- PlayShow refused (no such show in the stage's data): one log line, no new try on that stage.
w=world()
s=shows(w.studio)
s.refuse=true
ok,line=w.st.pose()
assert(not ok and line=='the menu stage did not play Menu_Start',tostring(line))
assert(not w.st.pose())
assert(#s.played==1,'No new try on the same stage')
said=0
for _,l in ipairs(w.log) do if l:find('did not play',1,true) then said=said+1 end end
assert(said==1,'One log line')
-- A new stage (another map) starts again with Menu_Start; no stage, no call.
local other=shows(w.make('/Game/Maps/B/B_P.B_P'))
w.studio.alive=false
w.studios={other}
assert(w.st.pose())
assert(#other.played==1 and other.played[1]=='Menu_Start blend=false same=true','A new stage: Menu_Start')
other.alive=false
w.studios={}
ok,line=w.st.pose()
assert(not ok and line=='no stage in this map',tostring(line))

-- The DLL's answers. dll.answer[which] is the result count each export gives (characters/stage.h Answer: 1 on,
-- 2 entering, 3 busy, 4 missing, 5 off, 6 leaving, 7 wait, 8 idle); dll.calls lists the calls in order.
local function dll(w)
    local d={answer={enter=2,leave=6,state=8},calls={}}
    w.native=function(name)
        local which=name:match('^coop_stage_(%a+)$')
        if not which or d.missing then return nil,'not exported' end
        return function(...)
            assert(select('#',...)==8,name..': 8 arguments, the most it hands back')
            d.calls[#d.calls+1]=which
            return table.unpack({...},1,d.answer[which])
        end
    end
    return d
end
w=world()
local d=dll(w)
for n,want in pairs({[3]='the menu stage is busy: SB is entering or leaving it, try again',
    [4]='no menu stage in this map: it waits for the next map',
    [5]='the native part refused the menu stage (not the pinned game build, coop off, or after its fault)'}) do
    d.answer.enter=n
    ok,line=w.st.enter()
    assert(not ok and line==want,tostring(line))
end
assert(w.Stage.MISSING=='no menu stage in this map: it waits for the next map')
d.answer.enter=1
ok,line=w.st.enter()
assert(ok and line=='The menu stage is on. coop character stage off closes it.',line)
-- A leave answered wait: asked again at each tick until the DLL answers leaving.
d.answer.leave,d.answer.state=7,1
ok,line=w.st.leave()
assert(ok and line=='The menu stage closes once its view switch is done.',line)
d.calls={}
w.st.tick() -- The first tick: state on, a leave (wait) from the start check, then nothing more this tick.
assert(table.concat(d.calls,',')=='state,leave',table.concat(d.calls,','))
d.calls={}
w.st.tick()
assert(table.concat(d.calls,',')=='leave','wait: asked again')
d.answer.leave=6
w.st.tick()
d.calls={}
w.st.tick()
assert(#d.calls==0,'Left: no call while nothing is entered')
-- Our entry on: the show at each tick while the DLL answers on; nothing while entering; it stops once idle.
w=world()
d=dll(w)
s=shows(w.studio)
w.st.tick() -- The first tick: state idle, no leave.
assert(table.concat(d.calls,',')=='state','Idle at the first tick: no leave')
d.answer.enter=2
assert(w.st.enter())
d.answer.state=2
w.st.tick()
assert(#s.played==0,'Entering: no show yet')
d.answer.state=1
w.st.tick()
assert(#s.played==1 and s.played[1]=='Menu_Start blend=false same=true','On: Menu_Start')
d.answer.state=8
w.st.tick()
d.calls={}
w.st.tick()
assert(#d.calls==0 and #s.played==1,'Idle: our entry is over')
-- A new entry on the same stage: Menu_Start, then Menu_Loop once, again.
s.playing={}
assert(w.st.enter())
d.answer.state=1
w.st.tick()
s.playing={}
w.st.tick()
s.playing={}
w.st.tick(); w.st.tick()
assert(#s.played==3 and s.played[2]=='Menu_Start blend=false same=true'
    and s.played[3]=='Menu_Loop blend=false same=true','A new entry: '..table.concat(s.played,', '))
-- An ask of the entry while it is on: the show is not started again.
assert(w.st.enter())
s.playing={}
w.st.tick()
assert(#s.played==3,'The same entry asked again: no new show')
-- A Lua reload with the stage entered (entering too): the first tick leaves it.
w=world()
d=dll(w)
d.answer.state=2
w.st.tick()
assert(table.concat(d.calls,',')=='state,leave','Entering at the first tick: leave')
assert(w.log[#w.log]=='stage: left' and w.log[#w.log-1]=='stage: still entered from an earlier Lua load (entering): leaving it')
-- close: EVE's look back on the stage, then the leave.
w=world()
d=dll(w)
s=w.studio
local leave_saw
w.native=function(name)
    if name~='coop_stage_leave' then return nil,'not exported' end
    return function() leave_saw=path(s.MeshBody); return 1,2,3,4,5,6 end
end
assert(w.st.show('kaya'))
ok,line=w.st.close()
assert(ok and line=='EVE is on the menu stage. The menu stage closes.',line)
assert(leave_saw==EVE_BODY,'EVE back before the leave')
-- The DLL's enter on a stage whose EVE SB has not dressed (entered from the DLL, not through SB's menu: her body,
-- face, fringe and ponytail empty). Its dressing (FUN_141cab890, faked: her suit, face and hair, then SB's
-- NotifyBP_SetupTarget) runs inside coop_stage_enter. The creator shows its first row before the enter: the row stays
-- over the dressing, EVE's entry gives the dressed look back, never the empty one, and asks the dressing again.
w=world()
s=w.studio
for _,n in ipairs({'MeshBody','Mesh_Face_Jali','Mesh_Frindge','Mesh_Ponytail'}) do
    s[n].SkeletalMesh,s[n].PhysicsAssetOverride,s[n].OverrideMaterials=nil,nil,{}
end
local dressed=0
local function dress()
    dressed=dressed+1
    s.MeshBody.SkeletalMesh,s.MeshBody.PhysicsAssetOverride=LoadAsset(EVE_BODY),LoadAsset(EVE_PHYSICS)
    s.Mesh_Face_Jali.SkeletalMesh=LoadAsset(EVE_FACE)
    s.Mesh_Frindge.SkeletalMesh=LoadAsset(EVE_HAIR)
    s.Mesh_Frindge.OverrideMaterials={}
    s.Mesh_Frindge:CreateDynamicMaterialInstance(0,LoadAsset(EVE_HAIR_MAT))
    s.Mesh_Ponytail.SkeletalMesh=LoadAsset(EVE_TAIL)
    if w.cb then w.cb(s) end
end
local asked={}
w.native=function(name)
    local which=name:match('^coop_stage_(%a+)$')
    return function()
        asked[#asked+1]=which
        if which=='enter' then dress(); return 1,2 end
        if which=='dress' then dress(); return 1 end
        if which=='leave' then return 1,2,3,4,5,6 end
        return 1,2,3,4,5,6,7,8
    end
end
assert(w.st.show('lily'),'The creator shows its first row before the enter')
assert(path(s.MeshBody)==Roster.get('lily').body)
assert(w.st.enter() and dressed==1)
assert(path(s.MeshBody)==Roster.get('lily').body,'Lily stays over the dressing')
assert(held(s.Mesh_Frindge)==0,"The dressing's hair materials off Lily's hair")
assert(w.st.show('kaya'))
ok,line=w.st.show('eve')
assert(ok and line=='EVE is on the menu stage.',line)
assert(path(s.MeshBody)==EVE_BODY and path(s.Mesh_Frindge)==EVE_HAIR and path(s.Mesh_Ponytail)==EVE_TAIL
    and path(s.Mesh_Face_Jali)==EVE_FACE,'EVE dressed, not empty')
assert(s.Mesh_Frindge.OverrideMaterials[1].Parent.path==EVE_HAIR_MAT,"EVE's hair material back on her fringe")
assert(dressed==2 and asked[#asked]=='dress','EVE: the dressing asked again')
assert(w.st.show('tachy'))
ok,line=w.st.close()
assert(ok and path(s.MeshBody)==EVE_BODY and asked[#asked]=='leave','close: the dressed EVE back, then the leave')
-- Not entered: EVE's entry asks no dressing.
w=world()
asked={}
w.native=function(name) return function() asked[#asked+1]=name; return 1 end end
assert(w.st.show('eve') and #asked==0,'Not entered: no call')
-- A missing export: logged once, the call refused.
w=world()
d=dll(w)
d.missing=true
assert(not w.st.enter())
ok,line=w.st.enter()
assert(not ok and line=='the native part has no coop_stage_enter',line)
said=0
for _,l in ipairs(w.log) do if l:find('has no coop_stage_enter',1,true) then said=said+1 end end
assert(said==1,'One log line')

-- The lookup: one walk, then the stage by its name while it holds that address. Our entry's show at each tick walks no
-- more. A gone stage is walked for anew.
w=world()
s=shows(w.studio)
assert(w.st.show('kaya'))
assert(w.st.pose() and w.st.pose() and w.st.show('tachy'))
assert(w.walks==1,w.walks..' walks')
assert(w.st.off() and path(s.MeshBody)==EVE_BODY and w.walks==1,'off finds the stage by its name')
s.alive=false
local fresh=shows(w.make('/Game/Maps/B/B_P.B_P'))
w.studios={fresh}
assert(w.st.pose() and w.walks==2 and #fresh.played==1,'The stage gone: one new walk')
-- Off once the kept stage went: nothing is written on another.
assert(w.st.show('raven'))
fresh.alive=false
w.studios={shows(w.make('/Game/Maps/C/C_P.C_P'))}
w.calls={}
assert(w.st.off() and #w.calls==0,'The kept stage gone: nothing given back elsewhere')
-- Two stages in the player's world: refused, nothing written. A stage in another world is passed over.
w=world()
local here_world,old_world={},{}
local player={GetWorld=function() return here_world end}
local GetPlayer=package.loaded.UEHelpers.GetPlayer
package.loaded.UEHelpers.GetPlayer=function() return player end
function here_world:GetAddress() return 100 end
function old_world:GetAddress() return 200 end
local one,two=w.studio,w.make('/Game/Maps/A/A_P.A_P_2')
one.world,two.world=here_world,here_world
w.studios={one,two}
before=looks(one)
ok,line=w.st.show('kaya')
assert(not ok and line==w.Stage.TWO,tostring(line))
same_looks(before,looks(one))
ok,line=w.st.pose()
assert(not ok and line=='two menu stages in this map: it waits for one',tostring(line))
two.world=old_world -- The old map's stage, not collected yet.
assert(w.st.show('kaya') and path(one.MeshBody)==Roster.get('kaya').body and path(two.MeshBody)==EVE_BODY)
package.loaded.UEHelpers.GetPlayer=GetPlayer
-- A leave answered off while our entry is on (the DLL's fault latch): o.stuck once. Off while not entered: nothing.
w=world()
d=dll(w)
d.answer.enter,d.answer.leave=1,5
assert(w.st.enter())
assert(not w.st.leave() and w.stuck==1)
assert(not w.st.leave() and w.stuck==1,'Not entered any more: said once')
w=world()
d=dll(w)
d.answer.enter,d.answer.state=1,5
w.st.tick()
assert(w.st.enter())
w.st.tick()
assert(w.stuck==1,'The tick finds the stage off while entered')
w.st.tick()
assert(w.stuck==1,'Once')

-- Real size on the stage (core/skeleton_size.lua over tests/lua/core/skeleton_fake.lua): a row with resize=true holds
-- the claim characters.stage while it shows; a row without resize, EVE's entry, close and a stage gone with its map
-- drop it. The worn row's claim (characters) is another claimant: the bytes stay on while it holds one.
local Skel=require('core.skeleton_size')
local fake=dofile('tests/lua/core/skeleton_fake.lua')
local f=fake()
local bones_table=Skel.BONES
Skel.BONES=f.table
local unscaled=f.modes()
local function scaled()
    for i,b in ipairs(f.bones) do
        if f.picked[i-1] and b.mode~=2 then return false end
        if not f.picked[i-1] and b.mode~=unscaled[i] then return false end
    end
    return true
end
local function as_before()
    for i,b in ipairs(f.bones) do if b.mode~=unscaled[i] then return false end end
    return true
end
local function claims() return table.concat(Skel.claims(),',') end
w=world()
for _,id in ipairs({'roxanne','kaya','raven','tachy'}) do LoadAsset(Roster.get(id).body).Skeleton=f.skeleton end
assert(w.Stage.WHO=='characters.stage')
-- Raven worn (no resize: nothing claims), then the stage shows Raven, Roxanne, Tachy.
assert(w.st.show('raven') and claims()=='' and as_before(),'Raven: no claim')
assert(w.st.show('roxanne') and claims()=='characters.stage' and scaled(),'Roxanne at her size: '..claims())
assert(w.st.show('kaya') and claims()=='characters.stage' and scaled(),'Kaya: the claim held')
assert(w.st.show('tachy') and claims()=='' and as_before(),'Tachy: released')
assert(w.st.show('roxanne') and scaled())
assert(w.st.show('eve') and claims()=='' and as_before(),"EVE's entry: released")
assert(w.st.show('roxanne') and scaled())
w.st.close() -- No DLL here: the leave refuses after off.
assert(claims()=='' and as_before(),'Close: released')
-- Kaya worn (the wear's claim) while the stage shows Roxanne: the close keeps the bytes for the worn row.
assert(Skel.claim('characters',f.body))
assert(w.st.show('roxanne') and claims()=='characters,characters.stage' and scaled())
assert(w.st.show('tachy') and claims()=='characters' and scaled(),'Tachy on the stage: the worn claim stays')
assert(w.st.show('roxanne'))
w.st.close()
assert(claims()=='characters' and scaled(),'Close: the worn claim stays')
assert(Skel.release('characters') and claims()=='' and as_before())
-- The stage goes with its map while Roxanne shows: off drops the claim.
assert(w.st.show('roxanne') and scaled())
w.studio.alive=false
assert(w.st.off() and claims()=='' and as_before(),'The stage gone: released')
-- A body the claim refuses (not on EVE's skeleton): shown at EVE's scaling, the refusal logged, nothing held.
w=world()
local other=fake('/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton')
LoadAsset(Roster.get('roxanne').body).Skeleton=other.skeleton
assert(w.st.show('roxanne') and claims()=='' and as_before())
assert(w.log[#w.log-1]:find("roxanne: real size not on: the body is not on EVE's skeleton",1,true),w.log[#w.log-1])
-- Each swap logs its time and how many fields it wrote; the same row again writes none and looks no asset up.
assert(w.log[#w.log]:find('^stage: roxanne shown %(swap [%d.]+ ms, %d+ fields written; real size [%d.]+ ms%)$'),
    w.log[#w.log])
assert(not w.log[#w.log]:find(' 0 fields',1,true),w.log[#w.log])
w.finds={}
assert(w.st.show('roxanne'))
assert(w.log[#w.log]:find(" 0 fields written",1,true),w.log[#w.log])
assert(not w.finds[Roster.get('roxanne').body] and not w.finds[Roster.get('roxanne').face],'No asset looked up again')
Skel.BONES=bones_table

-- The view pin: once Menu_Loop starts, a camera (core/actors.lua's, faked) at Stage.VIEW from the studio actor
-- takes the view with blend 0, the same whatever the camera manager's view; Menu_Start leaves the view alone. leave gives the view back to the stage with blend 0
-- before the DLL's leave, then removes the camera. A tick that finds the stage left by SB removes the camera without a
-- view change when the view is not ours. A refused pin is logged once per entry.
local actors=package.loaded['core.actors']
local cams={}
package.loaded['core.actors']={
    spawn=function(world,at,rot,look)
        assert(look.camera==true)
        local a=obj('/Game/Maps/A/A_P.A_P:PersistentLevel.Actor_'..(#cams+1))
        local c={actor=a,path=a.path,at=at,rot=rot,world=world,mesh={}}
        function c.mesh:SetFieldOfView(v) c.fov=v end
        cams[#cams+1]=c
        return c
    end,
    remove=function(d) d.actor.alive=false; d.removed=true end,
    same=function(o,p) return o and o.alive and o.path==p and o or nil end}
local PC_CLASS=obj('/Script/Engine.PlayerController')
local function controller(w)
    w.memory['/Script/Engine.PlayerController']=PC_CLASS
    local pawn=obj('/Game/Maps/A/A_P.A_P:PersistentLevel.EVE')
    local m=obj('/Game/Maps/A/A_P.A_P:PersistentLevel.PlayerCameraManager')
    function m:GetCameraLocation() return {X=10,Y=20,Z=530} end
    function m:GetCameraRotation() return {Pitch=-2,Yaw=177,Roll=0} end
    function m:GetFOVAngle() return 37.5 end
    local pc=obj('/Game/Maps/A/A_P.A_P:PersistentLevel.PlayerController')
    pc.class,pc.PlayerCameraManager,pc.view,pc.views=PC_CLASS,m,w.studio,{}
    function pc:GetViewTarget() return self.view end
    function pc:K2_GetPawn() return pawn end
    function pc:SetViewTargetWithBlend(t,blend,fn,exp,lock)
        assert(blend==0 and fn==0 and exp==0 and lock==false)
        self.view=t
        self.views[#self.views+1]=t.path
    end
    package.loaded.UEHelpers.GetPlayerController=function() return pc end
    return pc
end
w=world()
s=shows(w.studio)
d=dll(w)
local pc=controller(w)
d.answer.enter,d.answer.state=1,1
w.st.tick()
assert(w.st.enter())
w.st.tick()
assert(#s.played==1 and #cams==1 and pc.view==cams[1].actor,'Menu_Start: the fixed view is held from the first pose')
s.playing={}
w.st.tick()
assert(#s.played==2 and #cams==1,'Menu_Loop played: still the one camera')
local cam=cams[1]
local function near(a,b) return math.abs(a-b)<0.01 end
-- Her chosen view of 2026-12-05 01:07 (-35069 19969 49, pitch -2, yaw -3, FOV 37.8) on E04's studio.
assert(near(cam.at.X,-35069) and near(cam.at.Y,19969) and near(cam.at.Z,48.8) and cam.rot.Pitch==-2
    and cam.rot.Yaw==-3 and cam.fov==37.8,cam.at.X..' '..cam.at.Y..' '..cam.at.Z)
assert(pc.view==cam.actor and #pc.views==1,'The view on our camera')
s.playing={}
w.st.tick(); w.st.tick()
assert(#cams==1 and pc.view==cam.actor and #s.played==2,'Held: no new camera, no new show')
d.calls={}
assert(w.st.close())
assert(pc.view==w.studio and pc.views[2]==w.studio.path and cam.removed,'Leave: the stage has the view back')
assert(d.calls[#d.calls]=='leave','The DLL leave after the view went back')
-- SB's own exit while pinned (the DLL answers leaving): the finalizer has the view; the camera only goes.
w=world()
s=shows(w.studio)
d=dll(w)
pc=controller(w)
cams={}
d.answer.enter,d.answer.state=1,1
s.playing.Menu_Loop=true
w.st.tick()
assert(w.st.enter())
w.st.tick()
assert(#cams==1 and pc.view==cams[1].actor,'Menu_Loop seen playing: pinned')
pc.view=pc:K2_GetPawn() -- SB's finalizer set its LastViewTarget.
d.answer.state=6
w.st.tick()
assert(cams[1].removed and pc.view.path:find('EVE',1,true) and #pc.views==1,'SB moved the view: not taken')
-- Two opens with other camera manager views (her 2026-12-05 pins) give the same camera; a studio turned 90 degrees
-- elsewhere turns the offset with it.
local first
for n,view in ipairs({{-35064,19978,90,-10.6,-10.9,29.9},{-35409,20017,33,-3.0,-10.8,29.9}}) do
    local m=pc.PlayerCameraManager
    function m:GetCameraLocation() return {X=view[1],Y=view[2],Z=view[3]} end
    function m:GetCameraRotation() return {Pitch=view[4],Yaw=view[5],Roll=0} end
    function m:GetFOVAngle() return view[6] end
    d.answer.state=1
    assert(w.st.enter())
    s.playing={Menu_Loop=true}
    w.st.tick()
    local c=cams[#cams]
    assert(#cams==n+1 and pc.view==c.actor,'Open '..n..': pinned')
    first=first or c
    assert(c.at.X==first.at.X and c.at.Y==first.at.Y and c.at.Z==first.at.Z and c.rot.Pitch==first.rot.Pitch
        and c.rot.Yaw==first.rot.Yaw and c.fov==first.fov,'Open '..n..': the same view')
    d.answer.leave=6
    assert(w.st.leave())
end
w.studio.root,w.studio.turn={X=1000,Y=0,Z=0},90
assert(w.st.enter()); w.st.tick()
cam=cams[#cams]
assert(near(cam.at.X,1000-18) and near(cam.at.Y,-304) and near(cam.at.Z,541) and cam.rot.Yaw==87,'Turned studio')
assert(w.st.leave())
-- A pin refused (no controller): logged once on that entry, the show goes on.
w=world()
s=shows(w.studio)
d=dll(w)
package.loaded.UEHelpers.GetPlayerController=function() return nil end
cams={}
d.answer.enter,d.answer.state=1,1
w.st.tick()
assert(w.st.enter())
w.st.tick(); s.playing={}; w.st.tick(); s.playing={}; w.st.tick()
said=0
for _,l in ipairs(w.log) do if l:find('view not pinned',1,true) then said=said+1 end end
assert(said==1 and #cams==0,'One refusal line')
package.loaded.UEHelpers.GetPlayerController=nil
package.loaded['core.actors']=actors

-- The wiring: coop character stage <id>|eve|off reaches the stage; the hook checks M.off_modules first.
w=world()
s=w.studio
local hooked={}
RegisterHook=function(p,cb) hooked[#hooked+1]={p,cb} end
local shown={}
local M={off_modules={},print=function() end,tell=function(build) shown[#shown+1]=build(require('ui.text').en) end}
local wired=require('characters.wiring').new(M)
ok,line=wired.character('stage','lily')
assert(ok and line=='Lily is on the menu stage. coop character stage off gives EVE back.',line)
assert(#hooked==1 and hooked[1][1]=='/Game/GameDesign/Level/Studio/BP_Studio_GameMenu.BP_Studio_GameMenu_C:NotifyBP_SetupTarget')
s.MeshBody.SkeletalMesh=LoadAsset(EVE_BODY)
M.off_modules.characters=true
hooked[1][2](s)
assert(path(s.MeshBody)==EVE_BODY,'characters off: the hook does nothing')
M.off_modules.characters=nil
hooked[1][2](s)
assert(path(s.MeshBody)==Roster.get('lily').body,'characters on: Lily shown again')
ok,line=wired.character('stage','nobody')
assert(not ok and line=='no character nobody',line)
ok,line=wired.character('stage')
assert(not ok and line=='Use: coop character stage <name>|eve|on|off',line)
ok,line=wired.character('stage','off')
assert(ok and line=='EVE is on the menu stage.',line)
assert(path(s.MeshBody)==EVE_BODY,'EVE back')
assert(wired.character('stage','tachy'))
ok,line=wired.character('stage','eve')
assert(ok and line=='EVE is on the menu stage.' and path(s.MeshBody)==EVE_BODY,line)
assert(size_reads==0,'Nothing reached characters/size.lua through the wiring')

-- A swap looks each asset it writes up once (StaticFindObject costs 4 ms a hit in game): the check and the writes share it.
w=world()
LoadAsset(Roster.get('tachy').body); LoadAsset(Roster.get('tachy').face)
w.finds={}
assert(w.st.show('tachy'))
assert(w.finds[Roster.get('tachy').body]==1 and w.finds[Roster.get('tachy').face]==1,'One lookup a path a swap: body '..tostring(w.finds[Roster.get('tachy').body]))
-- What stays as it is (EVE's fringe mesh) is neither looked up nor written.
assert(not w.finds[EVE_HAIR],'EVE_HAIR looked up '..tostring(w.finds[EVE_HAIR]))
-- Tachy's hair bodies (under Bip001-Head) go kinematic at each swap, right before and after each show start, then at
-- each tick for Stage.HOLD s after the last of them; off resets them.
local clock,now=os.clock,0
os.clock=function() return now end
assert(w.st.show('raven'))
w.still={}
assert(w.st.show('tachy'))
assert(#w.still==1 and w.still[1]=='MeshBody:Bip001-Head:false:true',tostring(w.still[1]))
s=shows(w.studio)
assert(w.st.pose())
assert(#w.still==3 and w.still[2]==w.still[1] and w.still[3]==w.still[1],'Stilled before and after Menu_Start')
now=1.9; w.st.tick()
assert(#w.still==4,'Stilled again at a tick inside the hold')
now=1.95; w.st.tick()
assert(#w.still==5,'A re-apply keeps the deadline')
now=2.1; w.st.tick(); now=3; w.st.tick()
assert(#w.still==5,'Nothing once the hold is over')
assert(w.st.off())
assert(w.still[#w.still]=='MeshBody:reset','Off gives each body its physics asset setting back')
now=3.5; assert(w.st.show('tachy')); assert(w.st.off()); local n=#w.still; w.st.tick()
assert(#w.still==n,'After off: no row, nothing stilled')
os.clock=clock
-- EVE's own look on the stage: a show start leaves her physics alone.
w=world()
s=shows(w.studio)
assert(w.st.pose() and #w.still==0,'No row shown: nothing stilled')

-- The warm-up: the rows' assets in the order given, all within Stage.WARM ticks, each once, a failed load passed
-- over; leave drops it.
w=world()
local loads={}
LoadAsset=(function(real) return function(path) loads[#loads+1]=path; return real(path) end end)(LoadAsset)
w.st.warm({'tachy','raven','tachy'})
local want={Roster.get('tachy').body,Roster.get('tachy').face,Roster.get('raven').body,Roster.get('raven').face,
    Roster.get('raven').physics}
w.gone[want[2]]=true
assert(w.Stage.WARM<#want,'The test needs more assets than ticks')
for _=1,w.Stage.WARM do w.st.tick() end
assert(#loads==#want,'All loaded within '..w.Stage.WARM..' ticks: '..#loads)
for n=1,#want do assert(loads[n]==want[n],n..': '..tostring(loads[n])) end
w.st.tick()
assert(#loads==#want,'Each asset once: '..#loads)
w.st.warm({'kaya'})
w.st.leave()
w.st.tick()
assert(#loads==#want,'Leave drops the warm-up')
-- The stage body stops simulating before a row's first mesh or physics asset write (a recreated simulated body renders
-- one frame far off) and simulates again at off; a failed swap and a stage that did not simulate are left right.
w=world()
assert(w.st.show('tachy') and w.st.show('raven') and w.st.show('kaya'))
assert(#w.written>0,'The swaps wrote the body')
for i,on in ipairs(w.written) do assert(on==false,'write '..i..' on a simulating body') end
assert(w.st.off())
assert(w.studio.MeshBody.BodyInstance.bSimulatePhysics==true,'Off: the body simulates again')
assert(w.sim[#w.sim]=='MeshBody:true' and w.still[#w.still]=='MeshBody:reset','Simulation back, then the reset')
w=world()
w.studio.MeshBody.BodyInstance.bSimulatePhysics=false
assert(w.st.show('tachy') and w.st.off())
assert(w.studio.MeshBody.BodyInstance.bSimulatePhysics==false,'A stage that did not simulate stays so')
w=world()
w.studio.Mesh_Face_Jali.SetSkeletalMesh=function() error('boom') end
assert(not w.st.show('tachy'))
assert(w.studio.MeshBody.BodyInstance.bSimulatePhysics==true,'A failed swap gives the simulation back')
w=world()
w.gone[Roster.get('raven').physics]=true
assert(not w.st.show('raven') and #w.sim==0,'A missing asset turns nothing off')
print('characters_stage_test ok')
