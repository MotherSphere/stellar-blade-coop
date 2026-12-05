-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's wear (characters/wear.lua) over fake UE4SS objects: an EVE with Mesh, Mesh_Face, SBHair, SBPonytail
-- and SBPonytailShort. put loads the row's meshes. It refuses with a line, EVE untouched, when one is missing, a closet
-- mix or a coop wear suit is on, or no EVE is in the world; it keeps her look and the hidden state of her hair
-- components, puts the meshes and the physics asset on, hides the hair and saves the id. off gives back exactly what
-- was kept and clears the file. The tick: a new EVE gets the character again once; a cutscene gives EVE's look back and
-- the character returns after it; a body the game puts on sends her aside once, logged; EVE's own body back (the end of
-- Tachy Mode) brings her back; any other body keeps her aside until the next coop character; five re-puts in 15 s stop
-- it. The character's body handed back by coop wear or the closet brings her back. The game's body keeps its physics
-- asset. A failing call in put gives EVE's look back. stop (coop off) is off under a guard. An id in the file is put on again at the first tick in the world, with the
-- file's kept look when the body still shows the character (a Lua reload). A row with resize=true puts the real size
-- on before anything changes and takes it off at off, stop and a row without resize in its place. A put refused at the
-- save leaves the size as it was. Then the wiring.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={GetPlayer=function() return nil end}
local Roster=require('characters.roster')
local TACHY,RAVEN=Roster.get('tachy'),Roster.get('raven')
local OWN='/Game/Art/Character/PC/CH_P_EVE_08/CH_P_EVE_08.CH_P_EVE_08'
local FACE='/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3'
local MODE='/Game/Art/Character/PC/CH_P_EVE_10/CH_P_EVE_10.CH_P_EVE_10'
-- Tachy Mode suit's PhysicsAsset: the one the game sets with the suit in these tests.
local MODE_PHYSICS='/Game/Art/Character/PC/CH_P_EVE_10/CH_P_EVE_10_Physics.CH_P_EVE_10_Physics'
local SUIT='/Game/Art/Character/PC/CH_P_EVE_03/CH_P_EVE_03_Body.CH_P_EVE_03_Body'
-- A real EVE body PhysicsAsset path, used as a made-up override EVE has before the character goes on.
local OWN_PHYSICS='/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Body_Physics_ETC.CH_P_EVE_01_Body_Physics_ETC'
local HAIRS={'SBHair','SBPonytail','SBPonytailShort'}
local MID_CLASS={} -- The fake /Script/Engine.MaterialInstanceDynamic class.

local function obj(path)
    local o={path=path,alive=true}
    o.type=function() return 'UObject' end
    function o:IsA(class) return class~=nil and self.class==class end
    function o:IsValid() return self.alive end
    function o:GetFullName() return 'Class '..self.path end
    return o
end
local addresses=0
local function component(name)
    local c=obj('/Game/Maps/World.World:PersistentLevel.EVE.'..name)
    addresses=addresses+1
    c.addr,c.sets,c.bHiddenInGame=addresses,0,false
    function c:GetAddress() return self.addr end
    function c:SetSkeletalMesh(m,reset) assert(reset==true); self.SkeletalMesh=m; self.sets=self.sets+1 end
    function c:SetPhysicsAsset(p,reinit) assert(reinit==true); self.PhysicsAssetOverride=p end
    function c:SetHiddenInGame(h,children) assert(children==false); self.bHiddenInGame=h end
    function c:SetAnimClass(cls) self.AnimClass=cls end
    function c:K2_SetRelativeRotation(r,sweep,hit,teleport)
        assert(sweep==false and teleport==false); self.RelativeRotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
    end
    function c:K2_SetRelativeLocation(l,sweep,hit,teleport)
        assert(sweep==false and teleport==false); self.RelativeLocation={X=l.X,Y=l.Y,Z=l.Z}
    end
    c.OverrideMaterials={}
    -- UE grows the TArray with empty slots up to i (UE 4.26 MeshComponent.cpp:48-52): never holes.
    function c:SetMaterial(i,m)
        for j=#self.OverrideMaterials+1,i do self.OverrideMaterials[j]=false end
        self.OverrideMaterials[i+1]=m or false
    end
    function c:CreateDynamicMaterialInstance(i,parent,name)
        local mid=obj(parent.path..'_MID'); mid.class=MID_CLASS; mid.Parent=parent; mid.made={}
        mid.ScalarParameterValues,mid.VectorParameterValues,mid.TextureParameterValues={},{},{}
        function mid:SetVectorParameterValue(n,v)
            self.made[n]=v
            self.VectorParameterValues[#self.VectorParameterValues+1]={ParameterInfo={Name=n},ParameterValue=v}
        end
        function mid:SetScalarParameterValue(n,v)
            self.made[n]=v
            self.ScalarParameterValues[#self.ScalarParameterValues+1]={ParameterInfo={Name=n},ParameterValue=v}
        end
        self.OverrideMaterials[i+1]=mid
        return mid
    end
    return c
end
local real_timing=false
local function world()
    local w={assets={},log={},file=nil,now=100,status='theater=none',closet=false,wear=false}
    for _,p in ipairs({OWN,FACE,MODE,MODE_PHYSICS,SUIT,OWN_PHYSICS,TACHY.body,TACHY.face,RAVEN.body,RAVEN.face,RAVEN.physics}) do
        w.assets[p]=obj(p)
    end
    function w.eve_new(short_hidden)
        local eve=obj('/Game/Maps/World.World:PersistentLevel.EVE_'..(addresses+1))
        eve.is_eve=true
        eve.Mesh,eve.Mesh_Face=component('CharacterMesh0'),component('Mesh_Face')
        for _,n in ipairs(HAIRS) do eve[n]=component(n) end
        eve.Mesh.SkeletalMesh,eve.Mesh_Face.SkeletalMesh=w.assets[OWN],w.assets[FACE]
        eve.SBPonytailShort.bHiddenInGame=short_hidden~=false -- EVE wears the long ponytail: the short one is hidden.
        w.eve=eve
        return eve
    end
    w.eve_new()
    package.loaded.UEHelpers={GetPlayer=function() return w.eve end}
    -- Only what is loaded is in memory: LoadAsset brings a path in, as the pak is installed or not.
    w.memory={}
    StaticFindObject=function(path) return w.memory[path] end
    w.loads=0
    -- A Blueprint's package loaded brings its generated class (<path>_C) in too.
    LoadAsset=function(path)
        w.loads=w.loads+1; w.memory[path]=w.assets[path]; w.memory[path..'_C']=w.assets[path..'_C']
        return w.assets[path]
    end
    package.loaded['core.unreal']=nil
    local U=require('core.unreal')
    U.her=function(pawn) return pawn and pawn.is_eve and pawn or nil end
    package.loaded['characters.wear']=nil
    w.Wear=require('characters.wear')
    -- The tests below this flag's flip check the load's settle and grace; the others want an instant re-put.
    if not real_timing then w.Wear.SETTLE,w.Wear.GRACE=0,0 end
    w.store={save=function(line) w.file=line; return true end,load=function() return w.file end,
        clear=function() w.file=nil end}
    w.new=function()
        return w.Wear.new({log=function(m) w.log[#w.log+1]=m end,store=w.store,clock=function() return w.now end,
            status=function() return w.status end,closet_worn=function() return w.closet end,
            wear_worn=function() return w.wear end})
    end
    w.c=w.new()
    return w
end
local function count(w,needle)
    local n=0
    for _,line in ipairs(w.log) do if line:find(needle,1,true) then n=n+1 end end
    return n
end
local function path(c) return c.SkeletalMesh and c.SkeletalMesh.path end
local function own_look(w,eve,short_hidden)
    eve=eve or w.eve
    assert(path(eve.Mesh)==OWN and path(eve.Mesh_Face)==FACE,'EVE wears her own body and face')
    assert(eve.SBHair.bHiddenInGame==false and eve.SBPonytail.bHiddenInGame==false,'Her hair shows')
    assert(eve.SBPonytailShort.bHiddenInGame==(short_hidden~=false),'The short ponytail as it was')
end
local function wears(w,row,eve)
    eve=eve or w.eve
    assert(path(eve.Mesh)==row.body and path(eve.Mesh_Face)==row.face,'EVE wears '..row.id)
    for _,n in ipairs(HAIRS) do
        assert(eve[n].bHiddenInGame==(n~='SBHair' or not row.hair),n..(row.hair and n=='SBHair' and ' shown' or ' hidden'))
    end
end
local function tick(w,s) w.now=w.now+(s or 0.25); w.c.tick() end

-- put: Tachy on, EVE's look kept, the id and the kept look saved.
local w=world()
local ok,line=w.c.put('tachy')
assert(ok and line=="EVE plays as Tachy. coop character off gives her own look back.",line)
wears(w,TACHY)
assert(w.eve.Mesh.PhysicsAssetOverride==nil,'Tachy has no physics asset of her own: none set')
-- Fields 7 to 11 (SBHair) empty for a row without hair, field 12 (material overrides) empty for none, field 13 empty
-- while Mesh_Face shows, field 14 (SBHair's material overrides) empty for a row without hair.
assert(w.file=='tachy\t'..OWN..'\t'..FACE..'\t\t001\t'..('\t'):rep(8),tostring(w.file))
assert(w.c.worn()=='tachy')
ok,line=w.c.status()
assert(ok and line=='coop character: tachy, worn',line)
-- off gives back exactly what was kept: body, face, the hair shown, the short ponytail still hidden; the file goes.
ok,line=w.c.off()
assert(ok and line=="Tachy is off: EVE's own look is back.",line)
own_look(w)
assert(w.file==nil and w.c.worn()==nil)
ok,line=w.c.off()
assert(ok and line=='No character is worn.',line)
ok,line=w.c.status()
assert(ok and line=='coop character: none. coop character list names the characters.',line)

-- Raven: her physics asset on the body; a physics asset EVE had is kept and given back; a hidden SBHair stays hidden.
w=world()
w.eve.Mesh.PhysicsAssetOverride=w.assets[OWN_PHYSICS]
w.memory[OWN_PHYSICS]=w.assets[OWN_PHYSICS]
w.eve.SBHair.bHiddenInGame=true
ok,line=w.c.put('raven')
assert(ok,line)
wears(w,RAVEN)
assert(w.eve.Mesh.PhysicsAssetOverride==w.assets[RAVEN.physics],'Raven physics asset set')
-- Tachy in her place: the look kept from before Raven, EVE's physics asset back on the body.
ok,line=w.c.put('tachy')
assert(ok,line)
wears(w,TACHY)
assert(w.eve.Mesh.PhysicsAssetOverride==w.assets[OWN_PHYSICS],"EVE's physics asset back under Tachy")
assert(w.file=='tachy\t'..OWN..'\t'..FACE..'\t'..OWN_PHYSICS..'\t101\t'..('\t'):rep(8),tostring(w.file))
w.c.off()
assert(path(w.eve.Mesh)==OWN and path(w.eve.Mesh_Face)==FACE and w.eve.SBHair.bHiddenInGame==true
    and w.eve.SBPonytail.bHiddenInGame==false and w.eve.SBPonytailShort.bHiddenInGame==true,'Exactly as kept')
assert(w.eve.Mesh.PhysicsAssetOverride==w.assets[OWN_PHYSICS],"EVE's physics asset back")
-- Raven off when EVE had none: the override cleared.
w=world()
w.c.put('raven')
w.c.off()
assert(w.eve.Mesh.PhysicsAssetOverride==nil,'No physics override left')
own_look(w)

-- Refusals: EVE untouched, nothing saved (Review focus 4).
for _,case in ipairs({
    {RAVEN.physics,'CH_M_NA_53_Physics is missing on this PC'},
    {TACHY.face,'CH_NPC_TachyNPC_Face_Jali2 is missing on this PC'},
    {TACHY.body,'CH_NPC_TachyNPC_Body is missing on this PC'}}) do
    w=world()
    w.assets[case[1]]=nil
    local id=case[1]==RAVEN.physics and 'raven' or 'tachy'
    ok,line=w.c.put(id)
    assert(not ok and line==case[2],line)
    own_look(w)
    assert(w.file==nil and w.c.worn()==nil and w.eve.Mesh.sets==0 and w.eve.Mesh_Face.sets==0)
end
w=world()
w.closet=true
ok,line=w.c.put('tachy')
assert(not ok and line=='Stellar Closet has a look on EVE: coop closet off gives her own look back first',line)
w.closet,w.wear=false,true
ok,line=w.c.put('tachy')
assert(not ok and line=="a coop wear suit is on: coop wear off suit gives the game's back first",line)
w.wear,w.status=false,'theater=DED04_Sequence'
ok,line=w.c.put('tachy')
assert(not ok and line=='a cutscene plays: coop character works again after it',line)
w.status='theater=fault'
w.eve=nil
ok,line=w.c.put('tachy')
assert(not ok and line=='no EVE in the world',line)
w.eve_new()
own_look(w)
assert(w.file==nil and w.eve.Mesh.sets==0)
-- A file that cannot be written: nothing changes.
w.store.save=function() return false,'disk full' end
ok,line=w.c.put('tachy')
assert(not ok and line=='coop-character.txt not written (disk full)',line)
own_look(w)

-- Review focus 1: a map load builds a new EVE. The tick waits while none is in the world, then puts Tachy on the new
-- one once; later ticks change nothing.
w=world()
w.c.put('tachy')
local old=w.eve
w.eve=nil
tick(w)
w.eve_new()
tick(w)
wears(w,TACHY)
assert(w.eve.Mesh.sets==1 and w.eve.Mesh_Face.sets==1,'Put on the new EVE once')
for _=1,8 do tick(w) end
assert(w.eve.Mesh.sets==1,'No fight loop')
assert(count(w,'tachy on again (a new EVE)')==1)
assert(old.Mesh.sets==1,'The old EVE is never called again')
w.c.off()
own_look(w)

-- Review focus 2: a cutscene gives EVE's look back, logged once; Tachy returns after it.
w=world()
w.c.put('tachy')
w.status='theater=DED04_Sequence'
tick(w); tick(w)
own_look(w)
assert(count(w,'aside for a cutscene (DED04_Sequence)')==1 and w.c.worn()==nil)
ok,line=w.c.status()
assert(line=='coop character: tachy, aside for a cutscene',line)
w.status='theater=none'
tick(w)
wears(w,TACHY)
assert(count(w,'tachy on again (the cutscene ended)')==1)
-- Tachy Mode: the game puts its suit on with its physics asset; Tachy steps aside (face and hair given back, the suit
-- and its physics asset left), logged once.
w.eve.Mesh.SkeletalMesh,w.eve.Mesh.PhysicsAssetOverride=w.assets[MODE],w.assets[MODE_PHYSICS]
tick(w); tick(w)
assert(path(w.eve.Mesh)==MODE and path(w.eve.Mesh_Face)==FACE and w.eve.SBHair.bHiddenInGame==false,'Aside')
assert(w.eve.Mesh.PhysicsAssetOverride==w.assets[MODE_PHYSICS],"The game's physics asset stays")
assert(count(w,'aside: the game put CH_P_EVE_10 on EVE')==1)
ok,line=w.c.status()
assert(line=='coop character: tachy, aside while the game shows CH_P_EVE_10',line)
-- Tachy Mode ends: EVE's own body back, Tachy back on.
w.eve.Mesh.SkeletalMesh=w.assets[OWN]
tick(w)
wears(w,TACHY)
assert(count(w,"tachy on again (EVE's own body is back)")==1)
-- The game puts EVE's own body back by itself (its wardrobe closed): Tachy on again at once.
w.eve.Mesh.SkeletalMesh=w.assets[OWN]
tick(w)
wears(w,TACHY)
-- A suit from SB's menu after Tachy Mode: aside for good, until coop character is typed again.
w.eve.Mesh.SkeletalMesh=w.assets[MODE]
tick(w)
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
tick(w)
assert(count(w,'aside until coop character tachy: EVE wears CH_P_EVE_03_Body')==1)
w.eve.Mesh.SkeletalMesh=w.assets[OWN]
for _=1,4 do tick(w) end
own_look(w)
ok,line=w.c.status()
assert(line=='coop character: tachy, aside until coop character tachy',line)
ok=w.c.put('tachy')
assert(ok)
wears(w,TACHY)
-- coop wear puts a suit on her body: aside for good at once.
w.wear=true
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
tick(w)
assert(count(w,'aside until coop character tachy: EVE wears CH_P_EVE_03_Body')==2)
assert(path(w.eve.Mesh_Face)==FACE)
w.wear=false
-- A new EVE while aside for good: nothing put on.
w.eve_new()
tick(w)
own_look(w)
-- off while aside: nothing to give back, the file goes.
ok,line=w.c.off()
assert(ok and line=="Tachy is off: EVE's own look is back.",line)
assert(w.file==nil)

-- The fight: something sets EVE's own body each time. Five re-puts within 15 s, then it stops, logged once.
w=world()
w.c.put('tachy')
for _=1,7 do w.eve.Mesh.SkeletalMesh=w.assets[OWN]; tick(w,1) end
assert(count(w,"tachy on again (EVE's own body is back)")==4,'Four re-puts')
assert(count(w,'something outside keeps changing her body: tachy stops until coop character tachy')==1)
own_look(w)
ok,line=w.c.status()
assert(line=='coop character: tachy, stopped: something outside kept changing her body',line)
-- Spread over time it is no fight.
w=world()
w.c.put('tachy')
for _=1,7 do w.eve.Mesh.SkeletalMesh=w.assets[OWN]; tick(w,4) end
wears(w,TACHY)
assert(count(w,'something outside')==0)

-- Review focus 3: stop (coop off) gives EVE back exactly; one that raises is caught and logged.
w=world()
w.c.put('raven')
w.c.stop()
own_look(w)
assert(w.eve.Mesh.PhysicsAssetOverride==nil and w.file==nil)
w.c.put('raven')
w.eve.Mesh_Face.SetSkeletalMesh=function() error('boom',0) end
w.c.stop()
assert(count(w,'not given back: boom')==1)

-- stop when off itself raises (no world to read): caught, logged, nothing raised.
w=world()
w.c.put('tachy')
package.loaded.UEHelpers.GetPlayer=function() error('no world',0) end
w.c.stop()
assert(count(w,'stop: no world')==1)

-- A call that fails in put: EVE's own look back, nothing worn, the file cleared, logged.
w=world()
local set_face=w.eve.Mesh_Face.SetSkeletalMesh
w.eve.Mesh_Face.SetSkeletalMesh=function(c,m,r)
    if m.path==TACHY.face then error('boom',0) end
    set_face(c,m,r)
end
ok,line=w.c.put('tachy')
assert(not ok and line=='EVE could not play as Tachy: boom',line)
own_look(w)
assert(w.file==nil and w.c.worn()==nil)
assert(count(w,"tachy failed: boom; EVE's own look back")==1)

-- hide_hair false: EVE's hair components keep their hidden state under the character.
w=world()
TACHY.hide_hair=false
w.c.put('tachy')
TACHY.hide_hair=true
assert(path(w.eve.Mesh)==TACHY.body and w.eve.SBHair.bHiddenInGame==false and w.eve.SBPonytailShort.bHiddenInGame==true)

-- A cutscene starts in the tick the game puts a body on (with its physics asset): face and hair given back, the
-- game's physics asset left. Tachy goes on after it; off gives EVE's own look back.
w=world()
w.c.put('tachy')
w.status='theater=DED04_Sequence'
w.eve.Mesh.SkeletalMesh,w.eve.Mesh.PhysicsAssetOverride=w.assets[OWN],w.assets[OWN_PHYSICS]
tick(w)
own_look(w)
assert(w.eve.Mesh.PhysicsAssetOverride==w.assets[OWN_PHYSICS],"The game's physics asset stays")
w.status='theater=none'
tick(w)
wears(w,TACHY)
w.c.off()
own_look(w)

-- The character's body handed back by coop wear off: Tachy on again (face and hair), not EVE's face on Tachy's body.
w=world()
w.c.put('tachy')
w.wear=true
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
tick(w)
w.eve.Mesh.SkeletalMesh=w.assets[TACHY.body] -- coop wear still on: she stays aside, nothing more logged.
tick(w); tick(w)
assert(path(w.eve.Mesh_Face)==FACE and w.c.worn()==nil and count(w,'EVE wears CH_NPC_TachyNPC_Body')==0)
w.wear=false -- coop wear off.
tick(w)
wears(w,TACHY)
assert(count(w,"tachy on again (Tachy's body is back)")==1)
w.c.off()
own_look(w)

-- A new EVE while a closet mix is on: nothing put, aside logged.
w=world()
w.c.put('tachy')
w.closet=true
w.eve_new()
tick(w); tick(w)
own_look(w)
assert(w.eve.Mesh.sets==0 and count(w,'aside until coop character tachy: EVE wears CH_P_EVE_08')==1)
-- A new EVE when Tachy's face cannot be loaded any more: aside, logged once.
w=world()
w.c.put('tachy')
w.memory[TACHY.face],w.assets[TACHY.face]=nil,nil
w.eve_new()
tick(w); tick(w); tick(w)
own_look(w)
assert(count(w,'tachy not on again (a new EVE): CH_NPC_TachyNPC_Face_Jali2 is missing on this PC')==1)
ok,line=w.c.status()
assert(line=='coop character: tachy, aside until coop character tachy',line)

-- The file: an id saved by an earlier Lua load goes on again at the first tick in the world.
w=world()
w.file='raven\t'..OWN..'\t'..FACE..'\t\t001'
w.eve=nil
tick(w)
w.eve_new()
tick(w)
wears(w,RAVEN)
assert(count(w,'coop-character.txt: raven goes on again once EVE is in the world')==1)
-- A Lua reload with Raven still on EVE: the look kept in the file is what off gives back.
local file=w.file
local eve=w.eve
w.c=w.new()
w.file=file
tick(w)
wears(w,RAVEN,eve)
w.c.off()
own_look(w)
-- off before any tick, Raven still on from the earlier load: given back too.
w.c.put('raven')
file=w.file
w.c=w.new()
ok,line=w.c.off()
assert(ok and line=="Raven is off: EVE's own look is back.",line)
own_look(w)
-- An unknown id in the file is dropped.
w=world()
w.file='nobody\tx\ty\t\t000'
tick(w)
assert(w.file==nil and count(w,'coop-character.txt: unknown character nobody, dropped')==1)
own_look(w)

-- Real size (characters/size.lua) for Kaya, the roster's row with resize=true. Her body is on EVE's skeleton; the slots
-- come from the skeleton fake's own table, not from the body.
local fake=dofile('tests/lua/core/skeleton_fake.lua')
local KAYA=Roster.get('kaya')
assert(KAYA and KAYA.resize and KAYA.hide_hair,'Kaya keeps her size and hides EVE\'s hair')
local roster_get=Roster.get
-- EVE's own hair as the game wears it on SBHair: real EVE_HR_01 paths of build 26123051's pak index; the physics
-- asset is a made-up override, to see it kept and given back.
local OWN_HAIR='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01'
local OWN_HAIR_ANIM='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01_AnimBP.EVE_HR_01_AnimBP_C'
local OWN_HAIR_PHYSICS=OWN_PHYSICS
local OWN_HAIR_MAT='/Game/Art/Character/PC/00_HR/EVE_HR_01/MI_EVE_HR_01.MI_EVE_HR_01' -- Made up.
-- How many override materials c holds (an emptied slot holds none).
local function held(c)
    local n=0
    for _,m in pairs(c.OverrideMaterials) do if m then n=n+1 end end
    return n
end
-- SB's dressing (ASBCharacter::SetMeshInfo) puts EVE's hair on hair and a dynamic instance of the slot's material on
-- each slot: one here, with a made-up value.
local function dress_hair(w,hair)
    hair.SkeletalMesh,hair.AnimClass,hair.PhysicsAssetOverride=w.assets[OWN_HAIR],w.assets[OWN_HAIR_ANIM],
        w.assets[OWN_HAIR_PHYSICS]
    hair.RelativeRotation={Pitch=90,Yaw=180,Roll=90}
    hair.RelativeLocation={X=0,Y=-6,Z=0} -- EveHair_Old_Base's RelativePosition: Kaya's hair clears it.
    hair.OverrideMaterials={}
    hair:CreateDynamicMaterialInstance(0,w.assets[OWN_HAIR_MAT]):SetVectorParameterValue('Tint',{R=0.3,G=0.2,B=0.1,A=1})
end
local function own_hair(w)
    local hair=w.eve.SBHair
    local mid=hair.OverrideMaterials[1]
    return path(hair)==OWN_HAIR and hair.AnimClass==w.assets[OWN_HAIR_ANIM]
        and held(hair)==1 and mid.Parent==w.assets[OWN_HAIR_MAT] and mid.made.Tint.R==0.3
        and hair.PhysicsAssetOverride==w.assets[OWN_HAIR_PHYSICS] and hair.RelativeRotation.Pitch==90
        and hair.RelativeRotation.Yaw==180 and hair.RelativeRotation.Roll==90 and hair.bHiddenInGame==false
        and hair.RelativeLocation.X==0 and hair.RelativeLocation.Y==-6 and hair.RelativeLocation.Z==0
end
local function kaya_hair(w)
    local hair=w.eve.SBHair
    return path(hair)==KAYA.hair.mesh and hair.AnimClass==w.assets[KAYA.hair.anim]
        and hair.PhysicsAssetOverride==nil and hair.RelativeRotation.Pitch==-90 and hair.RelativeRotation.Yaw==0
        and hair.RelativeRotation.Roll==-90 and hair.bHiddenInGame==false
        and hair.RelativeLocation.X==0 and hair.RelativeLocation.Y==0 and hair.RelativeLocation.Z==0
        and held(hair)==0 -- EVE's hair material off: Kaya's hair shows its own.
        and w.eve.SBPonytail.bHiddenInGame==true and w.eve.SBPonytailShort.bHiddenInGame==true
end
-- A second resized row on the same skeleton, made up: Kaya is the only one in the roster yet.
local LILY={id='lily',name='Lily',body='/Game/Art/Character/SBO/Lily/Lily_Body.Lily_Body',face=TACHY.face,
    resize=true,hide_hair=true}
Roster.get=function(id) if id=='lily' then return LILY end return roster_get(id) end
Roster.list[#Roster.list+1]='lily'
local function sized_world(path)
    local w=world()
    w.f=fake(path)
    require('characters.size').BONES=w.f.table
    -- EVE's worn body: fewer bones than the skeleton, in another order (CH_P_EVE_08 has 182 of 3765).
    w.f.order={'Root','Bip001','Link_Camera','Bip001-Pelvis'}
    w.before=w.f.modes()
    w.assets[KAYA.body]=obj(KAYA.body)
    w.assets[KAYA.body].Skeleton=w.f.skeleton
    w.assets[KAYA.face]=obj(KAYA.face)
    w.assets[LILY.body]=obj(LILY.body)
    w.assets[LILY.body].Skeleton=w.f.skeleton
    for k,v in pairs(w.f.body) do w.eve.Mesh[k]=v end
    -- Kaya's hair and the NieR hair AnimBP (its Blueprint and generated class); EVE's own hair on SBHair.
    w.assets[KAYA.hair.mesh]=obj(KAYA.hair.mesh)
    -- A cooked game has no Blueprint object: loading it answers nil, its package brings the class into memory.
    w.assets[KAYA.hair.anim]=obj(KAYA.hair.anim)
    local plain_load=LoadAsset
    LoadAsset=function(path)
        if path==KAYA.hair.anim:sub(1,-3) then w.memory[KAYA.hair.anim]=w.assets[KAYA.hair.anim]; return nil end
        return plain_load(path)
    end
    for _,x in ipairs({OWN_HAIR,OWN_HAIR_ANIM,OWN_HAIR_PHYSICS,OWN_HAIR_MAT}) do
        w.assets[x]=obj(x); w.memory[x]=w.assets[x]
    end
    w.memory['/Script/Engine.MaterialInstanceDynamic']=MID_CLASS
    dress_hair(w,w.eve.SBHair)
    return w
end
local function scaled(w)
    for i,b in ipairs(w.f.bones) do if w.f.picked[i-1] and b.mode~=2 then return false end end
    return true
end
local function unscaled(w)
    for i,b in ipairs(w.f.bones) do if b.mode~=w.before[i] then return false end end
    return true
end
-- put: the size on before the meshes, logged; off takes it off.
w=sized_world()
ok,line=w.c.put('kaya')
assert(ok,line)
wears(w,KAYA)
assert(scaled(w) and count(w,'kaya: real size on 4 bones')==1)
-- A new EVE (a map load): Kaya on again, the size still on.
w.eve_new()
for k,v in pairs(w.f.body) do w.eve.Mesh[k]=v end
tick(w)
wears(w,KAYA)
assert(scaled(w) and count(w,'kaya: real size already on')==1)
ok,line=w.c.off()
assert(ok and line=="Kaya is off: EVE's own look is back.",line)
own_look(w)
assert(unscaled(w) and count(w,"off kaya: EVE's own look back; real size off")==1)
-- stop (coop off) takes it off.
w=sized_world()
w.c.put('kaya')
w.c.stop()
own_look(w)
assert(unscaled(w),'coop off gives the bytes back')
-- A row without resize in her place takes it off.
w=sized_world()
w.c.put('kaya')
ok,line=w.c.put('tachy')
assert(ok,line)
wears(w,TACHY)
assert(unscaled(w),'Tachy wears EVE\'s bone lengths')
w.c.off()
own_look(w)
-- A body not on EVE's skeleton: refused, EVE and the bytes untouched, nothing saved.
w=sized_world('/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton')
ok,line=w.c.put('kaya')
assert(not ok and line=="Kaya: the body is not on EVE's skeleton "
    ..'(/Game/Art/Character/NPC/CH_NPC_Kaya/CH_NPC_Kaya_Skeleton.CH_NPC_Kaya_Skeleton)',line)
own_look(w)
assert(unscaled(w) and w.file==nil and w.eve.Mesh.sets==0)
-- A file that cannot be written: the size put on by this call comes off.
w=sized_world()
w.store.save=function() return false,'disk full' end
ok,line=w.c.put('kaya')
assert(not ok and line=='coop-character.txt not written (disk full)',line)
assert(unscaled(w))
-- The file not written while a resized character is worn: she stays worn with her size, for a resized row
-- (the size already on) and for a row without resize (the size taken off before the save goes back on).
for _,id in ipairs({'lily','tachy'}) do
    w=sized_world()
    assert(w.c.put('kaya'))
    w.store.save=function() return false,'disk full' end
    ok,line=w.c.put(id)
    assert(not ok and line=='coop-character.txt not written (disk full)',line)
    wears(w,KAYA)
    assert(scaled(w),'Kaya keeps her size after a refused '..id)
    assert(w.c.worn()=='kaya')
end
-- A call that fails in put: the size comes off with EVE's look.
w=sized_world()
w.eve.Mesh_Face.SetSkeletalMesh=function() error('boom',0) end
ok,line=w.c.put('kaya')
assert(not ok and line=='EVE could not play as Kaya: boom',line)
assert(unscaled(w) and count(w,'kaya failed: boom; EVE\'s own look not given back: boom; real size off')==1)
Roster.get=roster_get
Roster.list[#Roster.list]=nil

-- Kaya's own hair (the roster's hair field) on SBHair: her mesh, the NieR hair AnimBP class, no physics asset, the
-- row's rotation, shown while the ponytails stay hidden. EVE's own SBHair (mesh, class, physics asset, rotation, hidden
-- state) is kept, saved in the file and given back by off, coop off, a cutscene, a foreign body and a failed put.
w=sized_world()
ok,line=w.c.put('kaya')
assert(ok,line)
assert(kaya_hair(w),'Kaya wears her hair on SBHair')
local tail='\t001\t\t'..OWN_HAIR..'\t'..OWN_HAIR_ANIM..'\t'..OWN_HAIR_PHYSICS..'\t90,180,90\t0,-6,0\t\t\t0~'
    ..OWN_HAIR_MAT..'~v:Tint:0.3,0.2,0.1,1'
assert(w.file:sub(-#tail)==tail,'The file keeps EVE\'s hair: '..tostring(w.file))
w.c.off()
own_look(w)
assert(own_hair(w),"off gives EVE's hair back exactly")
-- coop off.
w=sized_world()
w.c.put('kaya')
w.c.stop()
assert(own_hair(w),"coop off gives EVE's hair back")
-- A cutscene: EVE's hair back; Kaya's hair again after it.
w=sized_world()
w.c.put('kaya')
w.status='theater=DED04_Sequence'
tick(w)
assert(own_hair(w),"A cutscene gives EVE's hair back")
w.status='theater=none'
tick(w)
assert(kaya_hair(w),'Kaya\'s hair again after the cutscene')
-- A foreign body (a suit from SB's menu): EVE's hair back with her face, the suit left.
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
tick(w)
assert(path(w.eve.Mesh)==SUIT and own_hair(w),"A foreign body: EVE's hair back")
-- A failed put: EVE's hair back exactly, the ponytails shown again.
w=sized_world()
w.eve.SBHair.SetAnimClass=function(c,cls)
    if cls==w.assets[KAYA.hair.anim] then error('boom',0) end
    c.AnimClass=cls
end
ok,line=w.c.put('kaya')
assert(not ok and line=='EVE could not play as Kaya: boom',line)
own_look(w)
assert(own_hair(w) and w.file==nil,"A failed put gives EVE's hair back")
-- A hair the game put on SBHair while Kaya is on (the salon): off leaves it.
w=sized_world()
w.c.put('kaya')
local SALON=obj('/Game/Art/Character/PC/00_HR/EVE_HR_05/EVE_HR_05.EVE_HR_05')
w.eve.SBHair.SkeletalMesh=SALON
w.c.off()
assert(w.eve.SBHair.SkeletalMesh==SALON,"off leaves a hair the game put on since")
-- Kaya on, the game puts a suit on, a Lua reload before a tick, Kaya again: SBHair still wears Kaya's hair, so EVE's
-- hair comes from the file. off gives EVE's hair back, never Kaya's.
w=sized_world()
w.c.put('kaya')
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
w.c=w.new()
assert(w.c.put('kaya'))
w.c.off()
assert(own_hair(w),"EVE's hair back after a reload under a game body: "..tostring(path(w.eve.SBHair)))
-- Tachy in Kaya's place: EVE's hair back on SBHair under Tachy's hide_hair; off shows it again.
w=sized_world()
w.c.put('kaya')
ok,line=w.c.put('tachy')
assert(ok,line)
wears(w,TACHY)
assert(path(w.eve.SBHair)==OWN_HAIR and w.eve.SBHair.AnimClass==w.assets[OWN_HAIR_ANIM]
    and w.eve.SBHair.RelativeRotation.Pitch==90,"Tachy: EVE's hair on SBHair, hidden")
w.c.off()
assert(own_hair(w))
-- A Lua reload with Kaya on: the file's kept hair is what off gives back.
w=sized_world()
w.c.put('kaya')
w.c=w.new()
ok,line=w.c.off()
assert(ok and own_hair(w),"After a Lua reload off gives EVE's hair back: "..line)
-- A new EVE (a map load) dressed by the game with her hair material: Kaya's hair on again without it; off gives
-- EVE's back.
w=sized_world()
w.c.put('kaya')
w.eve_new()
for k,v in pairs(w.f.body) do w.eve.Mesh[k]=v end
dress_hair(w,w.eve.SBHair)
tick(w)
assert(kaya_hair(w),"A new EVE: Kaya's hair without EVE's hair material")
w.c.off()
assert(own_hair(w),"A new EVE: off gives EVE's hair material back")
-- A Lua reload under Tachy (no hair in the file), then Kaya: EVE's hair read from SBHair, off gives it back.
w=sized_world()
w.c.put('tachy')
w.c=w.new()
assert(w.c.put('kaya'))
assert(kaya_hair(w))
w.c.off()
assert(own_hair(w),"EVE's hair back after Tachy's file")
-- The hair missing on this PC: refused, SBHair untouched.
w=sized_world()
w.assets[KAYA.hair.mesh]=nil
ok,line=w.c.put('kaya')
assert(not ok and line=='SBO_Kaya_Hair is missing on this PC',line)
assert(own_hair(w) and w.eve.SBHair.sets==0 and w.file==nil)
-- The NieR hair AnimBP missing: refused the same way.
w=sized_world()
w.assets[KAYA.hair.anim]=nil
ok,line=w.c.put('kaya')
assert(not ok and line=='EVE_HR_Nier_03_AnimBP_C is missing on this PC',line)
assert(own_hair(w) and w.file==nil)
-- EVE's SBHair hidden before: shown under Kaya, hidden again after off.
w=sized_world()
w.eve.SBHair.bHiddenInGame=true
w.c.put('kaya')
assert(w.eve.SBHair.bHiddenInGame==false)
w.c.off()
assert(w.eve.SBHair.bHiddenInGame==true and path(w.eve.SBHair)==OWN_HAIR)

-- The wiring: M.characters with the link, none without; the late reads of the closet and coop wear.
local made
package.loaded['characters.wear']={new=function(o) made=o
    return {put=function(id) return true,'put '..id end,worn=function() end} end}
package.loaded['characters.wiring']=nil
local mix='mix'
local M={print=function() end,closet={worn=function() return mix end},wear={worn=function() return 'suit' end},
    link={store=function(name) return 'store '..name end,status=function() return 'theater=none' end},
    tell=function() end}
local cmd=require('characters.wiring').new(M)
assert(made.store=='store coop-character.txt' and made.status()=='theater=none')
assert(made.closet_worn()=='mix' and made.wear_worn()=='suit')
mix=nil -- No closet look from here: the front sets none aside (characters/front_test tests that).
ok,line=cmd.character('tachy')
assert(ok and line=='put tachy',line)
made=nil
local bare={print=function() end,tell=function() end}
cmd=require('characters.wiring').new(bare)
assert(made==nil and bare.characters==nil)
ok,line=cmd.character('tachy')
assert(not ok and line=='coop character needs the Steam link and the native part',line)

-- A load as seen in game on 2026-12-03: the new EVE shows a body, the game dresses her twice within 2 s. Tachy waits
-- until the body path has held SETTLE seconds, then goes on once; a suit the game puts on within GRACE after that
-- re-put is EVE's own look (Tachy goes on again, off gives that suit back); one after GRACE sends her aside.
real_timing=true
local SUIT_A,SUIT_B='/Game/Art/Character/PC/CH_P_EVE_46/CH_P_EVE_46_TypeB.CH_P_EVE_46_TypeB',
    '/Game/Art/Character/PC/CH_P_EVE_20/CH_P_EVE_20_TypeB.CH_P_EVE_20_TypeB'
w=world()
w.assets[SUIT_A],w.assets[SUIT_B]=obj(SUIT_A),obj(SUIT_B)
w.c.put('tachy')
w.eve=nil
tick(w)
w.eve_new()
tick(w)
assert(w.eve.Mesh.sets==0,'A new EVE: no put before her body settles')
w.eve.Mesh.SkeletalMesh=w.assets[SUIT_A]
tick(w,1)
w.eve.Mesh.SkeletalMesh=w.assets[SUIT_B]
tick(w,1.3)
tick(w,2)
assert(w.eve.Mesh.sets==0,'Still dressing: SUIT_B held under SETTLE seconds')
tick(w,1.1)
wears(w,TACHY)
assert(count(w,'tachy on again (a new EVE)')==1)
w.eve.Mesh.SkeletalMesh=w.assets[SUIT_A] -- The game puts her equipped suit on just after.
tick(w,1)
wears(w,TACHY)
assert(count(w,'tachy on again (the game dressed EVE after the load)')==1,'Within GRACE: on again')
ok,line=w.c.off()
assert(ok and w.eve.Mesh.SkeletalMesh==w.assets[SUIT_A],'off gives back the suit the game put on last')
w=world()
w.assets[SUIT_A]=obj(SUIT_A)
w.c.put('tachy')
w.eve=nil
tick(w)
w.eve_new()
tick(w)
tick(w,3.1)
wears(w,TACHY)
tick(w,9) -- Past GRACE.
w.eve.Mesh.SkeletalMesh=w.assets[SUIT_A]
tick(w)
assert(w.eve.Mesh.SkeletalMesh==w.assets[SUIT_A] and count(w,'aside: the game put CH_P_EVE_46_TypeB on EVE')==1,
    'After GRACE a suit the game puts on sends her aside')

-- An asset of SBO's own pak: LoadAsset finds nothing (the cooked registry does not list it), the asset registry
-- helpers' GetAsset loads it by object path.
real_timing=false
w=world()
local MOD=TACHY.body
local plain=LoadAsset
LoadAsset=function(path) if path==MOD then error('not in the registry') end; return plain(path) end
local helper_calls=0
local find=StaticFindObject
StaticFindObject=function(path)
    if path=='/Script/AssetRegistry.Default__AssetRegistryHelpers' then
        return {GetAsset=function(_,data) helper_calls=helper_calls+1; return w.assets[data.ObjectPath] end}
    end
    return find(path)
end
FName=FName or function(x) return x end
ok,line=w.c.put('tachy')
assert(ok and helper_calls==1,'A mod pak asset loads through GetAsset: '..tostring(line))
wears(w,TACHY)

-- A suit whose materials are overrides on the body (the TypeB variants): plain Tachy wears her own materials (the
-- overrides off), off gives the suit's back; coop character tachy mix keeps them on her body and in the file.
w=world()
local TYPEB=obj('/Game/Art/Character/PC/CH_P_EVE_46/Materials/MI_TypeB.MI_TypeB')
w.assets[TYPEB.path]=TYPEB -- An asset: off loads it again by its path.
w.eve.Mesh.OverrideMaterials={false,false,TYPEB} -- Slot 2; a TArray holds empty slots, never holes.
ok,line=w.c.put('tachy')
assert(ok and not w.eve.Mesh.OverrideMaterials[3],'Plain: the suit override is off Tachy')
assert(count(w,'1 suit material override(s) taken off')==1)
assert(count(w,'tachy: suit material slot 2: /Game/Art/Character/PC/CH_P_EVE_46/Materials/MI_TypeB.MI_TypeB')==1,
    'Each override is logged with its path')
ok,line=w.c.off()
assert(ok and w.eve.Mesh.OverrideMaterials[3]==TYPEB,'off gives the suit override back')
ok,line=w.c.put('tachy')
w.c=w.new() -- A Lua reload: the override comes back from the file.
ok,line=w.c.off()
assert(ok and w.eve.Mesh.OverrideMaterials[3]==TYPEB,'After a reload off gives the suit override back')
ok,line=w.c.put('tachy',true)
assert(ok and line=="EVE plays as Tachy in her suit's materials. coop character off gives her own look back.",line)
assert(w.eve.Mesh.OverrideMaterials[3]==TYPEB and w.file:find('\tmix\t',1,true),'mix: the override stays, saved')
ok,line=w.c.status()
assert(line=='coop character: tachy mix, worn',line)
w.c=w.new() -- A Lua reload: the mix comes back from the file.
ok,line=w.c.status()
assert(line:find('^coop character: tachy mix'),line)
ok,line=w.c.off()
assert(ok and w.eve.Mesh.OverrideMaterials[3]==TYPEB and w.file==nil)

-- A dynamic instance on the suit (made at run time): read as data at the put, then the collector frees it once Tachy
-- is on. off makes it again from its parent with its values, never touching the freed object.
w=world()
local PARENT_PATH='/Game/Art/Character/PC/CH_P_EVE_46/Materials/MI_Suit.MI_Suit'
w.assets[PARENT_PATH]=obj(PARENT_PATH)
local made=obj('/Engine/Transient.MaterialInstanceDynamic_7')
made.class,made.Parent=MID_CLASS,w.assets[PARENT_PATH]
made.ScalarParameterValues={}
made.VectorParameterValues={{ParameterInfo={Name='Tint'},ParameterValue={R=0.5,G=0.1,B=0.1,A=1}}}
made.TextureParameterValues={}
local plain_find=StaticFindObject
StaticFindObject=function(path)
    if path=='/Script/Engine.MaterialInstanceDynamic' then return MID_CLASS end
    return plain_find(path)
end
w.eve.Mesh.OverrideMaterials={false,made}
ok,line=w.c.put('tachy')
assert(ok and not w.eve.Mesh.OverrideMaterials[2],'Plain: the dynamic override is off')
assert(count(w,'tachy: suit material slot 1: dynamic of '..PARENT_PATH..' {Tint=(0.5,0.1,0.1,1)}')==1)
made.alive=false -- Freed: any later read of it would crash the game.
made.IsA=function() error('read of a freed object') end
ok,line=w.c.off()
local again=w.eve.Mesh.OverrideMaterials[2]
assert(ok and again and again~=made and again.Parent==w.assets[PARENT_PATH] and again.made.Tint.R==0.5,
    'off makes the instance again from its parent with its value')
-- The same after a Lua reload: the file holds the instance's parent and values.
ok,line=w.c.put('tachy')
w.c=w.new()
ok,line=w.c.off()
local thrice=w.eve.Mesh.OverrideMaterials[2]
assert(ok and thrice and thrice~=again and thrice.Parent==w.assets[PARENT_PATH] and thrice.made.Tint.R==0.5
    and thrice.made.Tint.A==1,'After a reload off makes the instance again from the file')
-- mix: the dynamic override never leaves the body, so off leaves it as it is.
made=obj('/Engine/Transient.MaterialInstanceDynamic_8')
made.class,made.Parent=MID_CLASS,w.assets[PARENT_PATH]
made.ScalarParameterValues,made.VectorParameterValues,made.TextureParameterValues={},{},{}
w.eve.Mesh.OverrideMaterials={false,made}
ok,line=w.c.put('tachy',true)
assert(ok and w.eve.Mesh.OverrideMaterials[2]==made)
ok,line=w.c.off()
assert(ok and w.eve.Mesh.OverrideMaterials[2]==made,'mix: off leaves the instance the body kept')
-- Scarlet: a row with its own material (materials) on body slot 1. It goes on after the body and its overrides off,
-- comes off again with her, also from a body the game puts on, while a material the game put on that slot since stays.
local SCARLET=Roster.get('scarlet')
local SKIN=SCARLET.materials[1].path
local function scarlet_world()
    local w=world()
    for _,x in ipairs({SCARLET.body,SCARLET.face,SKIN,SCARLET.hair.mesh,SCARLET.hair.anim}) do w.assets[x]=obj(x) end
    w.assets[TYPEB.path]=TYPEB
    return w
end
local function skin(w) return w.eve.Mesh.OverrideMaterials[2]==w.assets[SKIN] end
w=scarlet_world()
ok,line=w.c.put('scarlet')
assert(ok,line)
wears(w,SCARLET)
assert(skin(w),'Her skin on slot 1')
assert(path(w.eve.SBHair)==SCARLET.hair.mesh and w.eve.SBHair.AnimClass==w.assets[SCARLET.hair.anim],'Her hair')
ok,line=w.c.off()
assert(ok and not w.eve.Mesh.OverrideMaterials[2],'off takes her skin off EVE\'s body: '..tostring(line))
own_look(w)
-- A suit override on slot 2: off Scarlet, back at off; slot 1 left empty.
w.eve.Mesh.OverrideMaterials={false,false,TYPEB}
w.c.put('scarlet')
assert(skin(w) and not w.eve.Mesh.OverrideMaterials[3])
w.c.off()
assert(not w.eve.Mesh.OverrideMaterials[2] and w.eve.Mesh.OverrideMaterials[3]==TYPEB,'The suit override back')
-- mix with a suit override on slot 1: her skin over it, the suit's back at off, also after a Lua reload.
w.eve.Mesh.OverrideMaterials={false,TYPEB}
ok=w.c.put('scarlet',true)
assert(ok and skin(w),'mix: her skin over the suit override')
w.c.off()
assert(w.eve.Mesh.OverrideMaterials[2]==TYPEB,'mix: off gives the suit override on slot 1 back')
w.c.put('scarlet',true)
w.c=w.new()
w.c.off()
assert(w.eve.Mesh.OverrideMaterials[2]==TYPEB,'mix: the same after a reload')
-- Tachy in her place under mix: Scarlet's skin off Tachy's body, the suit's back on slot 1.
w.c.put('scarlet',true)
w.c.put('tachy',true)
wears(w,TACHY)
assert(w.eve.Mesh.OverrideMaterials[2]==TYPEB,'Tachy mix after Scarlet: the suit override, not her skin')
w.c.off()
-- The game puts a suit on: her skin off the game's body; a material the game put on slot 1 stays.
w=scarlet_world()
w.c.put('scarlet')
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
tick(w)
assert(path(w.eve.Mesh)==SUIT and not w.eve.Mesh.OverrideMaterials[2],'Her skin off the game\'s body')
w=scarlet_world()
w.c.put('scarlet')
w.eve.Mesh.SkeletalMesh=w.assets[SUIT]
w.eve.Mesh.OverrideMaterials[2]=TYPEB
tick(w)
assert(w.eve.Mesh.OverrideMaterials[2]==TYPEB,'A material the game put on slot 1 stays')
-- A cutscene: EVE's body back without her skin; her skin again after it.
w=scarlet_world()
w.c.put('scarlet')
w.status='theater=seq'
tick(w)
assert(path(w.eve.Mesh)==OWN and not w.eve.Mesh.OverrideMaterials[2],'Cutscene: EVE without her skin')
w.status='theater=none'
tick(w)
assert(path(w.eve.Mesh)==SCARLET.body and skin(w),'Her skin again after the cutscene')
-- Her skin missing on this PC: refused, EVE untouched.
w=scarlet_world()
w.assets[SKIN]=nil
ok,line=w.c.put('scarlet')
assert(not ok and line=='MI_CH_M_NA_961_Skin is missing on this PC' and w.eve.Mesh.sets==0 and w.file==nil,line)
own_look(w)
-- Hazel: a row without face and with hide_face. Mesh_Face keeps EVE's face, hidden in game, as her hair components;
-- off, coop off, a cutscene and a failed put show it again. A face another row put on goes back to EVE's under Hazel.
-- EVE's Mesh_Face hidden before stays hidden after, also through the file of a Lua reload.
local HAZEL=Roster.get('hazel')
local function hazel_world()
    local hw=sized_world()
    hw.assets[HAZEL.body]=obj(HAZEL.body)
    hw.assets[HAZEL.body].Skeleton=hw.f.skeleton
    return hw
end
local function hazel_on(hw)
    local e=hw.eve
    return path(e.Mesh)==HAZEL.body and path(e.Mesh_Face)==FACE and e.Mesh_Face.bHiddenInGame==true
        and e.SBHair.bHiddenInGame==true and e.SBPonytail.bHiddenInGame==true
end
w=hazel_world()
ok,line=w.c.put('hazel')
assert(ok and line=="EVE plays as Hazel. coop character off gives her own look back.",line)
assert(hazel_on(w),'Hazel: her body, EVE\'s face hidden, the hair hidden')
assert(w.file:sub(1,6)=='hazel\t' and w.file:sub(-1)=='\t','The file: Mesh_Face was shown: '..tostring(w.file))
assert(count(w,'put hazel: SBO_Hazel_Body, no face (was CH_P_EVE_08')==1,w.log[#w.log])
w.c.off()
own_look(w)
assert(w.eve.Mesh_Face.bHiddenInGame==false,'off shows Mesh_Face again')
-- coop off.
w=hazel_world()
w.c.put('hazel')
w.c.stop()
assert(w.eve.Mesh_Face.bHiddenInGame==false and path(w.eve.Mesh_Face)==FACE,'coop off shows Mesh_Face again')
-- A cutscene: EVE's face shown; hidden again with Hazel after it.
w=hazel_world()
w.c.put('hazel')
w.status='theater=DED04_Sequence'
tick(w)
assert(path(w.eve.Mesh)==OWN and w.eve.Mesh_Face.bHiddenInGame==false,'A cutscene shows EVE\'s face')
w.status='theater=none'
tick(w)
assert(hazel_on(w),'Hazel again after the cutscene')
-- Kaya, then Hazel: EVE's face back on Mesh_Face, hidden; Tachy in Hazel's place shows her own face.
w=hazel_world()
w.c.put('kaya')
assert(path(w.eve.Mesh_Face)==KAYA.face)
ok,line=w.c.put('hazel')
assert(ok and hazel_on(w),'Kaya\'s face off under Hazel: '..tostring(path(w.eve.Mesh_Face)))
ok,line=w.c.put('tachy')
assert(ok and path(w.eve.Mesh_Face)==TACHY.face and w.eve.Mesh_Face.bHiddenInGame==false,'Tachy shows her face')
w.c.off()
own_look(w)
assert(w.eve.Mesh_Face.bHiddenInGame==false)
-- A failed put: Mesh_Face shown again.
w=hazel_world()
w.eve.Mesh_Face.SetHiddenInGame=function(c,h) if h then error('boom',0) end c.bHiddenInGame=h end
ok,line=w.c.put('hazel')
assert(not ok and line=='EVE could not play as Hazel: boom',line)
own_look(w)
assert(w.eve.Mesh_Face.bHiddenInGame==false and w.file==nil)
-- EVE's Mesh_Face hidden before: hidden under Hazel and Tachy, the file says so, off after a Lua reload keeps it hidden.
w=hazel_world()
w.eve.Mesh_Face.bHiddenInGame=true
w.c.put('hazel')
assert(w.file:sub(-3)=='\t1\t','The file keeps the hidden Mesh_Face: '..tostring(w.file))
w.c.put('tachy')
assert(w.eve.Mesh_Face.bHiddenInGame==true,'Tachy keeps a Mesh_Face EVE had hidden')
w.c=w.new()
ok,line=w.c.off()
assert(ok and w.eve.Mesh_Face.bHiddenInGame==true and path(w.eve.Mesh_Face)==FACE,line)
-- mats_text and mats_of: one asset and one dynamic instance back as they were.
local Wear=w.Wear
local mats={{slot=2,path='/Game/A/MI_X.MI_X'},{slot=0,dyn={parent='/Game/A/MI_P.MI_P',scalars={{'Rough',0.25}},
    vectors={{'Tint',{R=0.5,G=0.1,B=0.1,A=1}}},textures={{'Base','/Game/A/T_B.T_B'},{'Mask',nil}}}}}
local back=Wear.mats_of(Wear.mats_text(mats))
assert(#back==2 and back[1].slot==2 and back[1].path=='/Game/A/MI_X.MI_X' and back[2].slot==0
    and back[2].dyn.parent=='/Game/A/MI_P.MI_P' and back[2].dyn.scalars[1][2]==0.25
    and back[2].dyn.vectors[1][2].G==tonumber(string.format('%.9g',0.1))
    and back[2].dyn.textures[1][2]=='/Game/A/T_B.T_B'
    and back[2].dyn.textures[2][1]=='Mask' and back[2].dyn.textures[2][2]==nil,Wear.mats_text(mats))
assert(#Wear.mats_of('')==0 and #Wear.mats_of(nil)==0 and #Wear.mats_of('x|y=z')==0)
StaticFindObject=plain_find

-- coop character probe: the AnimationScaled slots of the worn body's skeleton and the bone lengths the game gives.
real_timing=false
w=sized_world()
ok,line=w.c.put('kaya')
assert(ok,line)
local spots={Root={0,0,0},['Bip001-Pelvis']={0,0,85.4},['Bip001-L-Thigh']={8,0,85},['Bip001-L-Calf']={8,0,45},
    ['Bip001-L-Foot']={8,0,8},['Bip001-R-Thigh']={-8,0,85},['Bip001-R-Calf']={-8,0,45},['Bip001-R-Foot']={-8,0,8},
    ['Bip001-L-UpperArm']={20,0,130},['Bip001-L-Forearm']={20,0,105}}
function w.eve.Mesh:GetSocketLocation(name) local v=spots[name]; return v and {X=v[1],Y=v[2],Z=v[3]} end
ok,line=w.c.probe()
assert(ok and line:find('4 of 13 slots AnimationScaled',1,true) and line:find('thigh L 40.0 R 40.0, calf L 37.0 R 37.0',1,true)
    and line:find('upper arm L 25.0 cm; pelvis 85.4 cm over Root',1,true),line)
assert(count(w,'probe SBO_Kaya_Body: 4 of 13 slots')==1,'The probe line goes to the log')
-- No post-process instance, the flag unset, SBHair without an instance.
assert(line:find('post-process none (disabled nil), hair AnimBP none',1,true),line)
-- The classes of the body's post-process instance and of SBHair's anim instance, the flag the body holds.
local function instance(class_path)
    local i=obj('/Game/Maps/World.World:PersistentLevel.EVE.Mesh.Inst')
    function i:GetClass() return obj(class_path) end
    return i
end
w.eve.Mesh.PostProcessAnimInstance=instance('/Game/Art/Character/PC/CH_P_EVE_50/CH_P_EVE_50_AnimBP.CH_P_EVE_50_AnimBP_C')
w.eve.Mesh.bDisablePostProcessBlueprint=false
w.eve.SBHair.AnimScriptInstance=instance('/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C')
ok,line=w.c.probe()
assert(ok and line:find('post-process CH_P_EVE_50_AnimBP_C (disabled false), hair AnimBP EVE_HR_Nier_03_AnimBP_C',1,true),line)
-- A read that fails gives '?'.
w.eve.Mesh.PostProcessAnimInstance=obj('/Game/Maps/World.World:PersistentLevel.EVE.Mesh.Gone')
function w.eve.Mesh.PostProcessAnimInstance:GetClass() error('gone') end
ok,line=w.c.probe()
assert(ok and line:find('post-process ? (disabled false)',1,true),line)
w.eve=nil
ok,line=w.c.probe()
assert(not ok and line=='no EVE in the world',line)
print('characters_wear_test ok')
