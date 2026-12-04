-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- EVE's capture with fake UE4SS objects that only read (any write to EVE or her components fails, and so does any Set*
-- call): the table's text, names made safe and the map lowercased, a part hung from no lower part placed from her main
-- mesh, the generation (a new mesh bumps it, a new socket keeps it, a placement that drifts never republishes), the 2 s
-- wait, the menu pawn, the native part's caps and pose size (the last leaders left out); with dyes on, her overridden
-- materials (a dynamic one as its parent); with effects on, the Niagara layout by reflection and the listed systems in
-- memory, looked up one a tick; the game's own folders against a mod's, a mod's mesh tagged with its outfit and sending
-- its materials with dyes off, her cloth's collision line, a dynamic material's value lines, and the hide lines
-- (hidden material slots); SBO's bike left out while she does not ride (leave_out); her body on the bike's rig read
-- through the rig (pose_source); her drone; with faces on, her morph target names within their caps, the pose size and
-- the table's room.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local clock=0
os.clock=function() return clock end
os.time=function() return 1000 end -- Generations start at 1000 * 100.
local function fname(text) return {type=function() return 'FName' end,ToString=function() return text end} end
local next_address=0x1000
-- A proxy that reads through to o and refuses every write and every Set* call; o itself stays reachable for the test as
-- raw[proxy]. reads counts each field read by name.
local raw,reads={},{}
local function read_only(o,what)
    local proxy=setmetatable({},{__index=function(_,key)
        if tostring(key):find('^Set') then error('the capture called '..key..' on '..what,2) end
        reads[key]=(reads[key] or 0)+1
        return o[key]
    end,__newindex=function(_,key) error('the capture wrote '..tostring(key)..' on '..what,2) end})
    raw[proxy]=o
    return proxy
end
local function object(name,fields)
    local o=fields or {}
    next_address=next_address+0x100
    local at=next_address
    o.type=function() return 'UObject' end
    o.IsValid=function() return true end
    o.GetFName=function() return fname(name) end
    o.GetAddress=function() return at end
    o.GetClass=function() return {GetAddress=function() return 0xc1 end,type=function() return 'UObject' end} end
    return o
end
local function mesh(path) return object(path,{GetFullName=function() return 'SkeletalMesh '..path end}) end
local function transform(x) return {Rotation={X=0,Y=0,Z=0,W=1},Translation={X=x,Y=0.1,Z=0},Scale3D={X=1,Y=1,Z=1}} end
local none={Get=function() return nil end}
-- A component of hers: names her bones b0, b1, ... unless given; place is the x of its relative translation.
local function part(name,path,o)
    local c=object(name,{SkeletalMesh=mesh(path),MasterPoseComponent=o.leader and {Get=function() return o.leader end} or none,
        bHiddenInGame=o.hidden_in_game or false})
    c.state={parent=o.parent,socket=o.socket or 'None',visible=o.visible~=false,x=o.x or 0,bones=o.bones or 0,names=o.names}
    function c:GetNumBones() return self.state.bones end
    function c:GetBoneName(b) return fname(self.state.names and self.state.names[b+1] or 'b'..b) end
    function c:GetAttachParent() return self.state.parent end
    function c:GetAttachSocketName() return fname(self.state.socket) end
    function c:IsVisible() return self.state.visible end
    function c:GetRelativeTransform() return transform(self.state.x) end
    function c:K2_GetComponentToWorld() return 'world of '..name end
    function c:K2_GetComponentRotation() return {Pitch=0,Yaw=10,Roll=0} end
    -- Its material slots (state.slots, none unless given) and those hidden at LOD 0.
    function c:GetNumMaterials() return self.state.slots or 0 end
    function c:IsMaterialSectionShown(slot,lod) assert(lod==0); return not (self.state.hidden or {})[slot] end
    return c
end
local BODY,FACE='/Game/Art/Character/PC/CH_P_EVE_52/CH_P_EVE_52_TypeB.CH_P_EVE_52_TypeB','/Game/Art/Character/PC/Face/Face.Face'
local HAIR,BLADE='/Game/DLC_2/Art/Character/PC/EVE_HR_Nikke_02/EVE_HR_Nikke_02.EVE_HR_Nikke_02','/Game/Art/Character/Weapon/Sword/S/S.S'
local function her(name,path,o) return read_only(part(name,path,o),'her '..name) end
local capsule=object('Capsule')
local body=her('CharacterMesh0',BODY,{parent=capsule,bones=3,names={'Root','Bip 001\tPelvis',string.rep('n',70)}})
local face=her('Mesh_Face',FACE,{leader=body,parent=body})
local hair=her('SBHair',HAIR,{parent=face,socket='Bip001-Head',bones=2,x=1.5}) -- Hung from a follower, after it.
local blade=her('Weapon 7',BLADE,{parent=body,socket='SC_SwordingPoint',bones=1,x=10.25,visible=false})
local stray=her('Stray','/Game/Art/Character/PC/S/S.S',{leader=part('Elsewhere',BODY,{}),parent=body}) -- No leader of hers.
local function world_named(full) return {GetFullName=function() return full end} end
local world=world_named('World /Game/Art/BG/WorldMap/Level_P/E04.E04')
local function eve_of(name,components)
    local e=object(name,{Mesh=body})
    function e:IsA(class) return class.path=='/Script/SB.SBCharacter' end
    function e:GetWorld() return world end
    function e:K2_GetActorRotation() return {Pitch=0,Yaw=100,Roll=0} end
    function e:K2_GetComponentsByClass(class)
        assert(class.path=='/Script/Engine.SkeletalMeshComponent')
        return components or {face,stray,blade,hair,body} -- Not in rank order.
    end
    return read_only(e,'EVE')
end
local eve=eve_of('EVE')
local player=eve
package.loaded.UEHelpers={GetPlayer=function() return player end}
local relative_calls=0
local fx_lookups,systems={},{} -- Niagara lookups (the class, the listed systems) in order; what each finds.
StaticFindObject=function(path)
    if path:find('Niagara',1,true) or path:find('^/Game/Art/FX/') then
        fx_lookups[#fx_lookups+1]=path
        if systems[path]~=nil or path:find('^/Game/') then return systems[path] end -- A system not in memory: nil.
    end
    local c=object(path,{path=path})
    if path=='/Script/Engine.Default__KismetMathLibrary' then
        c.MakeRelativeTransform=function(_,a,b)
            relative_calls=relative_calls+1
            if a=='world of DroneArm' then assert(b=='world of her drone',b); return transform(3) end -- Drone parts.
            assert(a=='world of SBHair' and b=='world of CharacterMesh0',a)
            return transform(7)
        end
    end
    return c
end

local published={}
local Capture=require('online.partner.capture')
local capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end)
local function tick(on) return capture.tick(on~=false) end
local function step(seconds) clock=clock+seconds; return tick() end

assert(tick(false)==nil and #published==0,'Off: nothing')
-- A menu pawn (the title screen) is never captured.
local pawn=object('MenuPawn')
function pawn:IsA() return false end
player=pawn
tick(); step(3); step(1)
assert(#published==0,'Nothing from the menu pawn')
player=eve
assert(tick()==nil and #published==0,'She must be in the world 2 s first')
local ok,message=step(2)
assert(ok and message:find('^Capture 100001: 4 parts, 6 bone names, map /game/art/bg/worldmap/level_p/e04, %d+%.%d ms$'),message)
-- Her main mesh first, then leaders, then followers, each in the engine's order; the stray follower (its leader is not
-- hers) is left out. Addresses read as 0xX here.
local t=published[1]:gsub('0x%x+','0xX')
local expected='generation 100001\n'..
    'map /game/art/bg/worldmap/level_p/e04\n'..
    'part 0 - - - 1 3 CharacterMesh0 '..BODY..'\n'..
    'names 0 Root Bip_001_Pelvis '..string.rep('n',64)..'\n'..
    'read 0 0xX 0xX 0xX\n'..
    'part 1 - 0 SC_SwordingPoint 0 1 Weapon_7 '..BLADE..'\n'..
    'place 1 0 0 0 1 10.25 0.1 0 1 1 1\n'..
    'names 1 b0\n'..
    'read 1 0xX 0xX 0xX\n'..
    'part 2 - 0 - 1 2 SBHair '..HAIR..'\n'..
    'place 2 0 0 0 1 7 0.1 0 1 1 1\n'..
    'names 2 b0 b1\n'..
    'read 2 0xX 0xX 0xX\n'..
    'part 3 0 0 - 1 0 Mesh_Face '..FACE..'\n'..
    'place 3 0 0 0 1 0 0.1 0 1 1 1\n'
assert(t==expected,t)
assert(published[1]:find('\nread 0 0x%x+ 0xc1 0x%x+\n'),'Object, class and mesh addresses')
-- The hair hangs from the face, a part after it: it goes on part 0 instead, placed from her main mesh's transform.
assert(relative_calls==1)
assert(math.abs(capture.yaw_delta()-90)<1e-9,'Her actor yaw 100 minus her mesh yaw 10')

-- Once a second, and only on a change.
assert(step(0.5)==nil and #published==1,'Not before the second is up')
body.state.x=3 -- Placement alone (part 0 moves with the animation): never republished.
hair.state.x=9
blade.state.x=11 -- Hung, so its place is read: still no change.
assert(step(0.5)==nil and #published==1,'Placement drift is not a change')
blade.state.socket='SC_Back' -- The blade sheathed: the same generation, hung elsewhere.
assert(step(1)==nil and #published==2,'Republished without a log line')
assert(published[2]:find('^generation 100001\n') and published[2]:find('\npart 1 %- 0 SC_Back 0 1 ',1),published[2])
blade.state.visible=true -- Shown: the same generation again.
step(1)
assert(#published==3 and published[3]:find('^generation 100001\n') and published[3]:find('\npart 1 %- 0 SC_Back 1 1 '))
assert(step(1)==nil and #published==3,'Nothing changed: nothing published')
raw[hair].SkeletalMesh=mesh('/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01') -- A new outfit.
ok,message=step(1)
assert(ok and message:find('^Capture 100002: ') and published[4]:find('^generation 100002\n'),tostring(message))
assert(message:find('; parts %+SBHair=EVE_HR_01 %-SBHair=%S+$'),'The part that changed is named: '..message)
assert(published[4]:find(' SBHair /Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01\n',1,true))

-- Another map: lowercased and made safe; a level change brings a new EVE, withdrawn at once, captured 2 s later.
world=world_named('World /Game/DLC_2/NK_P.NK_P:PersistentLevel')
player=eve_of('EVE2')
assert(tick()==nil and published[#published]=='withdrawn','The old addresses are withdrawn at once')
step(1)
assert(published[#published]=='withdrawn','Then 2 s of waiting')
ok,message=step(1)
assert(ok and message:find('^Capture 100003: .* map /game/dlc_2/nk_p,'),message)
assert(published[#published]:find('^generation 100003\nmap /game/dlc_2/nk_p\n'))
-- Off: withdrawn; on again: a new generation (the native part may have dropped the old one).
tick(false)
assert(published[#published]=='withdrawn')
tick(); step(2)
assert(published[#published]:find('^generation 100004\n'))

-- The native part's caps: at most 32 parts, the rest left out; a leader of 1 to 1024 bones, one of 0 or more left out
-- with its followers, and the last leaders while a pose would pass 16384 bytes (one of 1024 bones would: 219 bytes of
-- header, 6 effect slots, 4 event slots and world transform, 1 a part, 18 a bone); her main mesh outside them, no table
-- at all.
local X='/Game/Art/Character/X/'
local many={body}
for k=1,36 do many[#many+1]=her('Extra'..k,X..'X'..k..'.X'..k,{parent=body,bones=1}) end
player=eve_of('EVE3',many)
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 32 parts, ') and select(2,t:gsub('\npart ',''))==32,tostring(message))
assert(t:find(' Extra31 ',1,true) and not t:find(' Extra32 ',1,true),t)
local zero=her('Zero',X..'Zero.Zero',{parent=body})
local huge=her('Huge',X..'Huge.Huge',{parent=body,bones=1025})
local full=her('Full',X..'Full.Full',{parent=body,bones=894}) -- 897 bones with hers: 219 + 2 + 16146 bytes.
local on_zero=her('OnZero',X..'OnZero.OnZero',{leader=zero,parent=zero})
player=eve_of('EVE4',{body,zero,huge,full,on_zero})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 2 parts, 897 bone names, .* ms$'),tostring(message))
assert(t:find('\npart 1 - 0 - 1 894 Full ',1,true) and not t:find('Zero',1,true) and not t:find('Huge',1,true),t)
-- One bone more is over: the last leader goes with its follower, and the leader before it, if a pose is still over.
local tail=her('Tail',X..'Tail.Tail',{parent=body,bones=1})
local on_tail=her('OnTail',X..'OnTail.OnTail',{leader=tail,parent=tail})
local on_full=her('OnFull',X..'OnFull.OnFull',{leader=full,parent=full})
player=eve_of('EVE4b',{body,full,tail,on_full,on_tail})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 3 parts, 897 bone names, .*; 1 leaders left out, over the pose size$'),
    tostring(message))
assert(t:find('\npart 2 1 1 - 1 0 OnFull ',1,true) and not t:find('Tail',1,true),t)
full.state.bones=1024
player=eve_of('EVE4c',{body,tail,full,on_tail})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 3 parts, 4 bone names, .*; 1 leaders left out, over the pose size$'),
    tostring(message))
assert(t:find(' Tail ',1,true) and t:find(' OnTail ',1,true) and not t:find('Full',1,true),t)
body.state.bones=899 -- Her main mesh alone is over (219 + 1 + 16182 bytes): no table.
player=eve_of('EVE4d',{body,tail})
tick()
local count_before=#published
step(2); step(1)
assert(#published==count_before,'Her main mesh over the pose size: no table')
body.state.bones=3
body.state.bones=0
player=eve_of('EVE5',{body,blade})
tick()
local before=#published
step(2); step(1)
assert(#published==before,'Her main mesh without bones: no table')
-- Pose size: Capture.pose_bytes counts as the native pose_size() does, with 6 effect slots, 4 event slots and a free
-- part's block.
assert(Capture.POSE_BASE==29+6*15+4*19+24,'the native pose_size with the event slots')
assert(Capture.FREE_BYTES==25,'the native pose_size: free blocks')
assert(Capture.pose_bytes({{bones=2},{bones=3,free=true}})==336,'test_free_part\'s table: the same 336 bytes')
assert(Capture.pose_bytes({{bones=90},{bones=3,free=true}})==1920)
assert(Capture.pose_bytes({{bones=3},{bones=0,lead=0},{bones=2}})==219+1+54+1+1+36,'a follower: its status byte')
body.state.bones=3

-- Dyes off (every capture above): her overridden materials are never read, so no material lines and the key as before.
assert(not reads.OverrideMaterials and not published[#published]:find('\nmaterial '),'Dyes off: not read')
-- Dyes on: each part's overridden slots after its place, before its names; a null or invalid entry skipped; a dynamic
-- instance sent as its parent; and only a change of what they are made from is a new generation.
local MID='/Script/Engine.MaterialInstanceDynamic'
local function material(path) -- A material asset: its full name; read-only.
    return read_only(object(path,{GetFullName=function() return 'MaterialInstanceConstant '..path end,
        IsA=function() return false end}),path)
end
local function dynamic(parent,fields) -- Made at run time from parent: never loadable by a peer.
    fields=fields or {}
    fields.Parent=parent
    fields.IsA=function(_,class) return class.path==MID end
    fields.GetFullName=function() return 'MaterialInstanceDynamic /Engine/Transient.MID' end
    return read_only(object('MID',fields),'a MID')
end
local function slots(n,entries) -- A TArray of n slots, nil where entries has none, as UE4SS hands it over.
    return {ForEach=function(_,f) for k=1,n do f(k,{get=function() return entries[k] end}) end end}
end
local SKIN='/Game/Art/Character/PC/CH_P_EVE_52/MI_EVE_52_Skin.MI_EVE_52_Skin'
local TYPE_B='/Game/Art/Character/PC/00_HR/EVE_HR_01/MI_EVE_HR_01_TypeB.MI_EVE_HR_01_TypeB'
local TYPE_C='/Game/Art/Character/PC/00_HR/EVE_HR_01/MI_EVE_HR_01_TypeC.MI_EVE_HR_01_TypeC'
local skin,type_b=material(SKIN),material(TYPE_B)
local gone=object('Gone')
gone.IsValid=function() return false end
raw[body].OverrideMaterials=slots(3,{[2]=dynamic(skin),[3]=gone})
raw[hair].OverrideMaterials=slots(1,{type_b})
local looks={dyes=true}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks)
player=eve_of('EVE6',{body,hair})
tick()
ok,message=step(2)
assert(ok and message:find('^Capture 100001: 2 parts, .* ms; dyes: 2 slots %(1 dynamic%)$'),tostring(message))
t=published[1]
assert(t:find(' CharacterMesh0 '..BODY..'\nmaterial 0 1 '..SKIN..'\nnames 0 ',1,true),t)
assert(t:find('\nplace 1 [^\n]*\nmaterial 1 0 '..TYPE_B..'\nnames 1 '),t)
assert(select(2,t:gsub('\nmaterial ',''))==2,'Slot 0 empty, slot 2 invalid: skipped')
-- A new dynamic instance from the same asset (SB makes them again): the same key, nothing published.
raw[body].OverrideMaterials=slots(2,{nil,dynamic(skin)})
assert(step(1)==nil and #published==1,'The same parent: no new generation')
-- Another hair colour: a new generation.
raw[hair].OverrideMaterials=slots(1,{dynamic(dynamic(material(TYPE_C)))})
ok,message=step(1)
assert(ok and message:find('^Capture 100002: .*; dyes: 2 slots %(2 dynamic%)$') and #published==2,tostring(message))
assert(published[2]:find('\nmaterial 1 0 '..TYPE_C..'\n',1,true),published[2])
-- At most 16 slots, and none at 64 or above (the native part refuses the whole table past either).
raw[hair].OverrideMaterials=slots(70,setmetatable({},{__index=function() return type_b end}))
step(1)
t=published[#published]
assert(select(2,t:gsub('\nmaterial 1 ',''))==16 and t:find('\nmaterial 1 15 ',1,true),t)
raw[hair].OverrideMaterials=slots(70,setmetatable({},{__index=function(_,k) return k>=62 and type_b or nil end}))
step(1)
t=published[#published]
assert(select(2,t:gsub('\nmaterial 1 ',''))==3 and t:find('\nmaterial 1 61 ') and t:find('\nmaterial 1 63 '),t)
-- Materials that cannot be read: that part sends none, the capture goes on, and why is said once, a look later.
raw[hair].OverrideMaterials={ForEach=function() error('no such array') end}
ok,message=step(1)
t=published[#published]
assert(ok and message:find('^Capture %d+: ') and not t:find('\nmaterial 1 ') and t:find('\nmaterial 0 1 '),t)
ok,message=step(1)
assert(ok==false and message:find('^Capture: materials not read: .*no such array$'),tostring(message))
assert(step(1)==nil,'Said once')
-- Dyes off again (coop look dyes off): a new generation with no material lines, and the line without its tail.
looks.dyes=false
ok,message=step(1)
assert(ok and message:find(' ms$') and not published[#published]:find('\nmaterial '),tostring(message))

-- Effects off (every capture above): nothing of Niagara looked up, no effect line.
assert(#fx_lookups==0 and not published[#published]:find('\neffect'),'Effects off: nothing looked up or sent')
-- The list the wire's indexes name: the 19 Niagara systems, no Cascade trail.
local E=require('online.partner.capture').EFFECTS
assert(#E==19 and E[1]=='/Game/Art/FX/Char/PC/Skill/Attack/NS_A_ParTrail_SwordDefaultAtk_01.NS_A_ParTrail_SwordDefaultAtk_01'
    and E[19]=='/Game/Art/FX/Char/PC/Skill/Parry/NS_JustParry_02.NS_JustParry_02',E[1])
for _,path in ipairs(E) do assert(not path:find('AnimTrail',1,true),path) end
-- Effects on: the NiagaraComponent class and its Asset field's offset, found up its supers; then each listed system
-- looked up, one a tick, and only then the capture, with the effect lines after the last part.
local function property(name,offset)
    return {GetFName=function() return fname(name) end,GetOffset_Internal=function() return offset end}
end
local asset_offset=0x5d8
local super=object('FXSystemComponent',{GetSuperStruct=function() return nil end})
super.ForEachProperty=function(_,f) f(property('Asset',asset_offset)) end
local niagara=object('NiagaraComponent',{ForEachProperty=function(_,f) f(property('bAutoActivate',0x120)) end,
    GetSuperStruct=function() return super end})
systems['/Script/Niagara.NiagaraComponent']=niagara
local function system(path) return object(path,{GetFullName=function() return 'NiagaraSystem '..path end}) end
for _,k in ipairs({1,5,19}) do systems[E[k]]=system(E[k]) end -- In memory; the other 16 are not.
local function looked_up() -- The systems looked up since the last call.
    local list={}
    for _,path in ipairs(fx_lookups) do if path:find('^/Game/') then list[#list+1]=path end end
    fx_lookups={}
    return list
end
local function fx_step() -- A 250 ms tick: one system looked up at most.
    local ok_of,message_of=step(0.25)
    assert(#looked_up()<=1,'One system a tick at most')
    return ok_of,message_of
end
looks={effects=true}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks)
player=eve_of('EVE7',{body,hair})
assert(tick()==nil and fx_lookups[1]=='/Script/Niagara.NiagaraComponent' and fx_lookups[2]==E[1] and #fx_lookups==2,
    'The layout, then the first system')
looked_up()
for _=1,17 do assert(fx_step()==nil and #published==0,'Nothing published before all 19 are looked up') end
ok,message=fx_step()
assert(ok and message:find('^Capture 100001: 2 parts, .* ms; effects: 3 of 19 found$') and #published==1,tostring(message))
t=published[1]
local lines=string.format('effects 0x%x 0x5d8\neffect 1 0x%x\neffect 5 0x%x\neffect 19 0x%x\n',niagara.GetAddress(),
    systems[E[1]].GetAddress(),systems[E[5]].GetAddress(),systems[E[19]].GetAddress())
assert(t:sub(-#lines)==lines and t:find('\nread 1 0x%x+ 0x%x+ 0x%x+\neffects '),t)
assert(step(1)==nil and #published==1 and #looked_up()==0,'Looked up once: no new scan, nothing new')
-- Off: a new generation without them; on again: a new scan (only what was not found), then a new generation with them.
looks.effects=false
ok,message=step(1)
assert(ok and message:find('^Capture 100002: .* ms$') and not published[2]:find('\neffect'),tostring(message))
systems[E[19]].GetFullName=function() return 'Texture2D /Game/Other.Other' end -- Another object at its address.
systems[E[5]].IsValid=function() return false end -- Collected between off and on, within one EVE.
systems[E[5]]=system(E[5])
looks.effects=true
local scanned={}
for _=1,20 do
    ok,message=step(0.25)
    for _,path in ipairs(looked_up()) do scanned[#scanned+1]=path end
    if message then break end
    assert(#published==2,'The old one stays until the scan ends')
end
assert(ok and message:find('^Capture 100003: .*; effects: 3 of 19 found$') and #published==3,tostring(message))
lines=string.format('effects 0x%x 0x5d8\neffect 1 0x%x\neffect 5 0x%x\neffect 19 0x%x\n',niagara.GetAddress(),
    systems[E[1]].GetAddress(),systems[E[5]].GetAddress(),systems[E[19]].GetAddress())
assert(#scanned==18 and published[3]:sub(-#lines)==lines,
    'Each system found and still itself is not looked up again; a collected one is, and its new object published')
-- A new EVE (travel, a load): a new scan that looks every system up again and never reads one found before, not even
-- by IsValid (freed with the old world, or another object at its address, passes it).
for _,k in ipairs({1,5,19}) do systems[E[k]].IsValid=function() error('a system of the old world was read') end end
systems[E[1]],systems[E[5]],systems[E[19]]=system(E[1]),system(E[5]),nil
player=eve_of('EVE8',{body,hair})
scanned={}
for _=1,20 do
    ok,message=step(0.25)
    for _,path in ipairs(looked_up()) do scanned[#scanned+1]=path end
    if message then break end
end
assert(ok and message:find('^Capture 100004: .*; effects: 2 of 19 found$'),tostring(message))
assert(#scanned==19,'Every system looked up again')
assert(published[#published]:find(string.format('\neffect 1 0x%x\neffect 5 0x%x\n$',systems[E[1]].GetAddress(),
    systems[E[5]].GetAddress())),'The new ones')
-- Systems playing on her leaders that the list lacks: one of the game's FX folders, or a mod's asset both players have
-- (assets()), gets the next index as an fx line by path, published at the next look; never renumbered, at most 45 for
-- one EVE. The listed ones, other mods' systems, other folders and stopped ones get none; with mod_names=off, no mod's.
local function plain(p) return (p:gsub('%p','%%%0')) end
local RAVEN='/Game/Art/FX/Char/Monster/RavenHuman/NS_Raven_Aura.NS_Raven_Aura'
local SCARLET='/Game/DLC_2/Art/FX/Scarlet/NS_Scarlet_Cut.NS_Scarlet_Cut'
local QUEEN='/Game/Mods/Queen/NS_Q.NS_Q'
local function playing(path,active)
    return object('NiagaraComponent',{IsA=function(_,class) return class==niagara end,
        IsActive=function() return active~=false end,Asset=system(path)})
end
raw[body].AttachChildren={playing(E[1]),playing(RAVEN),playing('/Game/Other/Mod/NS_X.NS_X'),playing(QUEEN),
    playing('/Game/Art/FX/Char/NS_Off.NS_Off',false),playing('/Game/Art/Character/PC/X/NS_C.NS_C'),
    object('Arrow',{IsA=function() return false end})}
local shared={[QUEEN]='~mods/queen_p'}
local function named_capture(private)
    published={}
    local c=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks,
        function() return shared end,private)
    capture=c
    player=eve_of('EVE'..tostring(private),{body,hair})
    for _=1,40 do
        local ok_of,message_of=step(0.25)
        if message_of then return ok_of,message_of end
    end
end
ok,message=named_capture(false)
assert(ok and message:find('; effects: 2 of 19 found; 2 named by path$'),tostring(message))
t=published[#published]
assert(t:find('\nfx 20 '..plain(RAVEN)..'\nfx 21 '..plain(QUEEN)..'\neffects ') and
    t:find('\neffect 20 0x%x+\neffect 21 0x%x+\n$') and not t:find('NS_X') and not t:find('NS_Off') and
    not t:find('NS_C'),t)
local count=#published
assert(step(1)==nil and #published==count,'Nothing new: nothing published')
table.insert(raw[body].AttachChildren,1,playing(SCARLET))
ok,message=step(1)
assert(ok and message:find(': 3 effects named by path, the last '..plain(SCARLET)..'$'),tostring(message))
assert(published[#published]:find('\nfx 20 '..plain(RAVEN)..'\nfx 21 '..plain(QUEEN)..'\nfx 22 '..plain(SCARLET)..'\n'),
    'Never renumbered')
-- mod_names=off: the game's FX folders only.
named_capture(true)
t=published[#published]
assert(t:find('\nfx 20 '..plain(SCARLET)..'\nfx 21 '..plain(RAVEN)..'\neffects ') and not t:find('Queen'),t)
-- The cap: 45 named by path at most, 64 in all with the list.
for n=1,60 do raw[body].AttachChildren[#raw[body].AttachChildren+1]=playing('/Game/Art/FX/M/N'..n..'.N'..n) end
named_capture(false)
t=published[#published]
assert(t:find('\nfx 64 ') and not t:find('\nfx 65 '),t)
raw[body].AttachChildren=nil
looked_up()
-- The layout not found, or out of the native part's bounds: said once, and the capture goes on without effects.
super.ForEachProperty=function() end
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks)
ok,message=tick()
assert(ok==false and message=='Effects not captured: NiagaraComponent has no Asset property',tostring(message))
ok,message=step(2)
assert(ok and message:find(' ms$') and #published==1 and not published[1]:find('\neffect'),tostring(message))
assert(step(1)==nil and #looked_up()==0,'Said once, and nothing looked up')
super.ForEachProperty=function(_,f) f(property('Asset',0x1008)) end
capture=Capture.new(function() return true end,looks)
ok,message=tick()
assert(ok==false and message:find('^Effects not captured: the Asset offset 0x1008 is outside '),tostring(message))

-- The game's own folders (table.h's first family) against a mod's: only the first are sent untagged.
local B=Capture.base_path
for _,good in ipairs({BODY,HAIR,FACE,'/Game/DLC_12/Art/Character/PC/X/X.X','/Game/Art/Character/A/B/C/D.D'}) do
    assert(B(good),good)
end
for _,bad in ipairs({'/Game/Art/Character/X.X','/Game/Art/Character/PC/X-1/X.X','/Game/DLC_123/Art/Character/P/X.X',
    '/Game/Art/Character//PC/X.X','/Game/Art/Character/PC/X/X.Y','/Game/Art/Character/PC/X/X','/Game/OutfitMods/F/F.F',
    '/Game/Art/CharacterX/PC/X.X','/game/art/character/pc/x/x.x','/Game/Art/Character/PC/'..('x'):rep(240)..'/X.X',
    '/Game/Art/Character/PC/X/X.X:Sub',42}) do
    assert(not B(bad),tostring(bad))
end
-- The game's FX folders, by the same rule.
for _,good in ipairs({RAVEN,SCARLET,'/Game/Art/FX/A/B.B'}) do assert(Capture.fx_path(good),good) end
for _,bad in ipairs({QUEEN,BODY,'/Game/Art/FX/B.B','/Game/Art/FX//A/B.B','/Game/Art/FX/A/B.C','/Game/Art/FX/A-1/B.B',
    '/Game/DLC_123/Art/FX/A/B.B',42}) do
    assert(not Capture.fx_path(bad),tostring(bad))
end
-- A mod's tag: the UniqueFitID our CNS packs give its path, else its first two folders (or its one); none for the
-- game's own or a path outside /Game.
local SUIT,ATOOL='/Game/OutfitMods/FooSuit/Meshes/SK_Foo.SK_Foo','/Game/Mods/HD-ATOOL_P/data/cha/Eve/hair/P_2.P_2'
local cns={[SUIT]='Foo_Suit',['/Game/Mods/X/T.T']='-'}
assert(Capture.label(SUIT,cns)=='Foo_Suit' and Capture.label(SUIT,{})=='OutfitMods/FooSuit' and Capture.label(SUIT)==
    'OutfitMods/FooSuit')
assert(Capture.label(ATOOL,cns)=='Mods/HD-ATOOL_P' and Capture.label('/Game/Mods/X/T.T',cns)=='Mods/X')
assert(Capture.label('/Game/One/A.A')=='One' and Capture.label(BODY,cns)==nil and Capture.label('/Engine/X/X.X')==nil)
assert(Capture.label('/Game/'..('m'):rep(70)..'/n/A.A')==('m'):rep(64),'A word: 64 bytes at most')

-- Parts on mods' meshes, dyes off: tagged after their materials (sent all the same: CNS puts an outfit's materials on
-- at run time) and cloth; the game's own parts send none. Her ponytail's cloth collision goes on its own line, on any
-- part, and another asset there is a new generation.
local suit=her('Suit',SUIT,{parent=body,bones=2})
local tail_part=her('SBPonytail',ATOOL,{leader=suit,parent=suit})
local MOD_MAT='/Game/OutfitMods/FooSuit/MI_Foo.MI_Foo'
raw[suit].OverrideMaterials=slots(2,{nil,material(MOD_MAT)})
raw[body].OverrideMaterials=slots(1,{skin})
local PA='/Game/OutfitMods/FooSuit/PA_Tail.PA_Tail'
local function physics(path) return object(path,{GetFullName=function() return 'PhysicsAsset '..path end}) end
raw[tail_part].OverrideClothPhysicsAsset=physics(PA)
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,{},
    function() return cns end)
player=eve_of('EVE9',{body,suit,tail_part})
tick()
ok,message=step(2)
assert(ok and message:find('^Capture 100001: 3 parts, 5 bone names, .* ms$'),tostring(message))
t=published[1]
assert(t:find(' Suit '..SUIT..'\nplace 1 [^\n]*\nmaterial 1 1 '..plain(MOD_MAT)..'\nmod 1 Foo_Suit\nnames 1 '),t)
assert(t:find(' SBPonytail '..plain(ATOOL)..'\nplace 2 [^\n]*\ncloth 2 '..plain(PA)..'\nmod 2 Mods/HD%-ATOOL_P\n$'),t)
assert(not t:find('\nmaterial 0 ') and not t:find('\nmod 0 '),'The game\'s own part: no materials, no tag')
assert(step(1)==nil,'Nothing changed')
raw[tail_part].OverrideClothPhysicsAsset=physics('/Game/OutfitMods/FooSuit/PA_Other.PA_Other')
ok,message=step(1)
assert(ok and message:find('^Capture 100002: ') and published[2]:find('\ncloth 2 /Game/OutfitMods/FooSuit/PA_Other%.'),
    tostring(message))
-- A cloth asset with a path of 256 bytes would refuse the whole table: left out.
raw[tail_part].OverrideClothPhysicsAsset=physics('/Game/'..('p'):rep(246)..'/P.P')
step(1)
assert(not published[3]:find('\ncloth '),published[3])
-- mod_names=off: no path outside the game's own folders goes, nor a tag. Her suit and its ponytail go as '-' (the
-- friend draws fallbacks), its material and cloth asset are left out; the game's own parts go as before.
raw[tail_part].OverrideClothPhysicsAsset=physics(PA)
raw[body].OverrideMaterials=slots(1,{skin})
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,{dyes=true},
    function() return cns end,true)
player=eve_of('EVE10',{body,suit,tail_part})
tick()
ok,message=step(2)
t=published[1]
assert(ok and t:find(' CharacterMesh0 '..plain(BODY)..'\nmaterial 0 0 '..plain(SKIN)..'\nnames 0 '),t)
assert(t:find('\npart 1 %- 0 %- 1 2 Suit %-\nplace 1 [^\n]*\nnames 1 ') and t:find('\npart 2 1 1 %- 1 0 SBPonytail %-\n'),t)
assert(not t:find('OutfitMods',1,true) and not t:find('ATOOL',1,true) and not t:find('\nmod ') and not t:find('\ncloth '),
    t)

-- Values: a dynamic material's vectors, scalars and textures go after the part's materials, a space in a name as '~', a
-- number that is not finite or is past the bound left out, a name that is no word left out, a texture only when the
-- viewer's fetch rule can load it. The nearest instance wins, each name once.
local function vector(name,r,g,b,a) return {ParameterInfo={Name=fname(name)},ParameterValue={R=r,G=g,B=b,A=a}} end
local function scalar(name,x) return {ParameterInfo={Name=fname(name)},ParameterValue=x} end
local function texture(name,path)
    return {ParameterInfo={Name=fname(name)},ParameterValue=object(path,{GetFullName=function() return 'Texture2D '..path end})}
end
local T_MOD,T_BASE,T_OTHER='/Game/Mods/DekCNS_P/Textures/T_Iris.T_Iris','/Game/Art/Character/PC/T/T_A.T_A',
    '/Game/Mods/Other/T_B.T_B'
local inf,nan=math.huge,0/0
local inner=dynamic(skin,{ScalarParameterValues={scalar('Scatter',9),scalar('Deep',0.25)}})
local mid=dynamic(inner,{
    VectorParameterValues={vector('RootColor',1,0.5,0,1),vector('Bad',nan,0,0,1),vector('Big',1e6,0,0,1)},
    ScalarParameterValues={scalar('Iris UV Radius',0.5),scalar('Scatter',2),scalar('Inf',inf),scalar('caf\xc3\xa9',1),
        scalar(('n'):rep(65),1),scalar('Tiny',1e-40)},
    TextureParameterValues={texture('Iris',T_MOD),texture('Base',T_BASE),texture('Other',T_OTHER),
        texture('Run','/Engine/Transient.RT')},
})
raw[body].OverrideMaterials=slots(1,{mid})
published={}
cns[T_MOD]='-'
local looked={dyes=true}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=eve_of('EVE11',{body})
tick()
ok,message=step(2)
assert(ok and message:find('; dyes: 1 slots %(1 dynamic%); values: 7$'),tostring(message))
t=published[1]
assert(t:find('\nmaterial 0 0 '..plain(SKIN)..'\nvalue 0 0 v RootColor 1 0%.5 0 1\nvalue 0 0 s Iris~UV~Radius 0%.5\n'
    ..'value 0 0 s Scatter 2\nvalue 0 0 s Tiny 0\nvalue 0 0 t Iris '..plain(T_MOD)..'\nvalue 0 0 t Base '..plain(T_BASE)
    ..'\nvalue 0 0 s Deep 0%.25\nnames 0 '),t)
assert(not t:find('Inf',1,true) and not t:find('caf',1,true) and not t:find(' s nnnn',1,true) and not t:find(T_OTHER,1,true)
    and not t:find('Transient',1,true) and not t:find(' Bad ',1,true) and not t:find(' Big ',1,true),t)
-- A colour changed: published again under the same generation, a value in place; a flicker in the last digits is not.
raw[mid].VectorParameterValues[1]=vector('RootColor',1,0.5,0,1.0000001)
step(1)
assert(#published==1,'A flicker is no change')
raw[mid].VectorParameterValues[1]=vector('RootColor',0,0,1,1)
step(1)
assert(#published==1,'Values alone wait 5 s since the last table')
ok,message=step(3)
assert(message==nil and #published==2 and published[2]:find('^generation 100001\n')
    and published[2]:find('value 0 0 v RootColor 0 0 1 1\n',1,true),published[2])
step(6)
assert(#published==2,'The same values: nothing more')
-- A value moving at every look: one table each 5 s, the last value sent once it stops.
for k=1,10 do
    raw[mid].VectorParameterValues[1]=vector('RootColor',0,0,k/10,1)
    step(1)
end
assert(#published==4 and published[4]:find('value 0 0 v RootColor 0 0 0.6',1,true),published[4])
step(1)
assert(#published==5 and published[5]:find('value 0 0 v RootColor 0 0 1 1\n',1,true),published[5])
-- A part shown or hidden goes at once, with the value held so far.
raw[mid].VectorParameterValues[1]=vector('RootColor',0,1,0,1)
raw[body].bHiddenInGame=true
step(1)
assert(#published==6 and published[6]:find('value 0 0 v RootColor 0 1 0 1\n',1,true),published[6])
raw[body].bHiddenInGame=false
step(1)
assert(#published==7)
-- One part's values a look: a change on the other part waits for its turn.
local hair_mid=dynamic(type_b,{ScalarParameterValues={scalar('Hue',1)}})
raw[hair].OverrideMaterials=slots(1,{hair_mid})
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=eve_of('EVE12',{body,hair})
tick()
step(2)
assert(published[1]:find('\nvalue 1 0 s Hue 1\n',1,true),published[1])
reads.ScalarParameterValues=0
step(1)
assert(reads.ScalarParameterValues<=2,'One part a look, at most two levels of it')
raw[hair_mid].ScalarParameterValues={scalar('Hue',7)}
step(5)
assert(#published==1,'The body\'s turn: the hair\'s change not read yet')
step(1)
assert(#published==2 and published[2]:find('\nvalue 1 0 s Hue 7\n',1,true),published[2])
-- A new generation reads every part again and goes at once: no stale value from the turn before.
local hair_mesh=raw[hair].SkeletalMesh
raw[hair].SkeletalMesh=mesh('/Game/Art/Character/PC/00_HR/EVE_HR_02/EVE_HR_02.EVE_HR_02')
raw[hair_mid].ScalarParameterValues={scalar('Hue',8)}
step(1)
assert(#published==3 and published[3]:match('^generation (%d+)')~=published[2]:match('^generation (%d+)')
    and published[3]:find('\nvalue 1 0 s Hue 8\n',1,true),published[3])
raw[hair].SkeletalMesh=hair_mesh
-- A MID whose values cannot be read keeps its material line, said once, a look later.
raw[mid].VectorParameterValues={ForEach=function() error('no vector array') end}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=eve_of('EVE13',{body})
tick()
step(2)
assert(published[1]:find('\nmaterial 0 0 ') and not published[1]:find('\nvalue '),published[1])
ok,message=step(1)
assert(ok==false and message:find('^Capture: materials not read: .*no vector array$'),tostring(message))
raw[mid].VectorParameterValues={}
-- mod_names=off: a mod's texture stays home though declared, the game's own goes.
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end,true)
player=eve_of('EVE14',{body})
tick()
step(2)
assert(published[1]:find('value 0 0 t Base ',1,true) and not published[1]:find(T_MOD,1,true),published[1])
-- Dyes off on the game's own mesh: nothing read, so no value lines, as the materials.
reads.VectorParameterValues=nil
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,{dyes=false},
    function() return cns end)
player=eve_of('EVE15',{body})
tick()
step(2)
assert(not reads.VectorParameterValues and not published[1]:find('\nvalue '),published[1])
-- A table with no room: the geometry goes whole, the values stay home, said in the line.
local long_bones={}
for b=1,897 do long_bones[b]=('b'):rep(61)..b end -- 897: her main mesh's pose alone holds 898 at most
local big=her('Big',BODY,{parent=capsule,bones=897,names=long_bones})
raw[big].OverrideMaterials=slots(1,{mid})
local big_eve=eve_of('EVE16',{big})
raw[big_eve].Mesh=big
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=big_eve
tick()
ok,message=step(2)
assert(ok and message:find('; %d+ values left out, over the table size$') and not published[1]:find('\nvalue ')
    and published[1]:find('\nmaterial 0 0 ') and #published[1]>56000,tostring(message))
-- Hidden slots (CNS's toggles and hidden slots, read from the component): a hide line with the slots hidden at LOD 0,
-- any slot, after the values. A change waits as a value does; with dyes off on the game's own mesh nothing is read.
raw[body].state.slots,raw[body].state.hidden=4,{[1]=true,[3]=true}
raw[body].OverrideMaterials=slots(1,{skin})
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=eve_of('EVE17',{body})
tick()
ok,message=step(2)
assert(ok and message:find('; hidden slots: 2$'),tostring(message))
assert(published[1]:find('\nmaterial 0 0 '..plain(SKIN)..'\nhide 0 1 3\nnames 0 '),published[1])
raw[body].state.hidden[3]=nil
step(1)
assert(#published==1,'A shape change waits 5 s as a value does')
step(4)
assert(#published==2 and published[2]:find('^generation 100001\n')
    and published[2]:find('\nhide 0 1\nnames 0 ',1,true),published[2])
step(6)
assert(#published==2,'The same shapes: nothing more')
-- Every slot shown: no line.
raw[body].state.hidden={}
step(6)
assert(#published==3 and not published[3]:find('\nhide '),published[3])
-- Dyes off on the game's own mesh: not read, as the materials.
raw[body].state.hidden={[0]=true}
reads.IsMaterialSectionShown=nil
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,{dyes=false},
    function() return cns end)
player=eve_of('EVE18',{body})
tick()
step(2)
assert(not reads.IsMaterialSectionShown and not published[1]:find('\nhide '),published[1])
-- A mod's part sends them with dyes off too.
raw[suit].state.slots,raw[suit].state.hidden=2,{[0]=true}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,{dyes=false},
    function() return cns end)
player=eve_of('EVE19',{body,suit})
tick()
step(2)
assert(published[1]:find('\nhide 1 0\nmod 1 Foo_Suit\n',1,true) and not published[1]:find('\nhide 0 '),published[1])
-- A component that cannot say: the table goes without them, said once, a look later.
local shown_of=raw[body].IsMaterialSectionShown
raw[body].IsMaterialSectionShown=function() error('no section call') end
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looked,
    function() return cns end)
player=eve_of('EVE20',{body})
tick()
step(2)
assert(#published==1 and published[1]:find('\nmaterial 0 0 ') and not published[1]:find('\nhide '),published[1])
ok,message=step(1)
assert(ok==false and message:find('^Capture: materials not read: hidden slots: .*no section call$'),
    tostring(message))
raw[body].IsMaterialSectionShown=shown_of
raw[body].state.slots,raw[body].state.hidden=nil,nil

-- SBO's bike (vehicles/bike/ride.lua's part, hidden on EVE while bike=on): leave_out, asked once a look with her
-- address, names it while she does not ride, so an outfit of 32 parts keeps all of them. While she rides it is a part
-- as before, ranked with the leaders in the engine's order; the last follower goes over 32. Getting on or off is a new
-- generation. Another component on the same mesh stays a part.
local BIKE='/Game/Art/Character/ETC/Adam_vehicle_02/Adam_Vehicle_02.Adam_Vehicle_02'
local bike=her('Bike',BIKE,{parent=body,bones=37,visible=false})
local outfit={body,bike}
for k=1,30 do outfit[#outfit+1]=her('Piece'..k,X..'P'..k..'.P'..k,{parent=body,bones=1}) end
outfit[#outfit+1]=her('Ribbon',X..'Ribbon.Ribbon',{leader=body,parent=body})
local riding,leave_asked=false,{}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end)
capture.leave_out(function(at)
    leave_asked[#leave_asked+1]=at
    return not riding and bike:GetAddress() or nil
end)
player=eve_of('EVE21',outfit)
tick()
ok,message=step(2)
t=published[#published]
local first=tonumber(t:match('^generation (%d+)\n'))
assert(ok and message:find('^Capture %d+: 32 parts, ') and select(2,t:gsub('\npart ',''))==32,tostring(message))
assert(t:find(' Ribbon ',1,true) and not t:find(BIKE,1,true),t)
assert(#leave_asked==1 and leave_asked[1]==raw[player].GetAddress(),'Asked once a look, with her address')
assert(step(0.5)==nil and #leave_asked==1,'No look, no ask')
-- On the bike: a new generation with the bike as part 1, shown; the follower goes.
riding,raw[bike].state.visible=true,true
ok,message=step(0.5)
t=published[#published]
assert(ok and message:find('^Capture '..(first+1)..': 32 parts, ') and #leave_asked==2,tostring(message))
assert(t:find('\npart 1 - 0 - 1 37 Bike '..BIKE..'\n',1,true) and not t:find(' Ribbon ',1,true),t)
assert(step(1)==nil,'Riding on: nothing new')
-- Off the bike: a new generation without it, the follower back.
riding,raw[bike].state.visible=false,false
ok,message=step(1)
t=published[#published]
assert(ok and message:find('^Capture '..(first+2)..': 32 parts, '),tostring(message))
assert(t:find(' Ribbon ',1,true) and not t:find(BIKE,1,true),t)
-- Another mod's component on the same mesh is a part: only the one leave_out names is left out.
local copy=her('Bike2',BIKE,{parent=body,bones=37})
player=eve_of('EVE22',{body,copy,bike})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 2 parts, ') and t:find('\npart 1 - 0 - 1 37 Bike2 '..BIKE..'\n',1,true),t)
assert(not t:find(' Bike '..BIKE,1,true),t)

-- The bike's rig (vehicles/bike/rig.lua, bike_pose=rig): her main mesh and the parts that followed it copy the bones of
-- a component of another actor, which wears her main mesh's mesh. pose_source, asked once a look with her address,
-- names it while she rides. Her main mesh then has no leader and its read line names the rig's component. A part that
-- copies the rig follows her main mesh. A part with a leader of its own (her ponytail, its own anim instance) keeps it.
-- The table equals the one without the rig, except the main read line's object (a new generation). A nil pose source
-- (the bike off, the hold way) gives today's table.
local NAMES={'Root','Pelvis','Spine'}
local rig_body=her('CharacterMesh0',BODY,{parent=capsule,bones=3,names=NAMES})
local rig=read_only(part('RigMesh',BODY,{bones=3,names=NAMES}),'the rig')
raw[rig].SkeletalMesh=raw[rig_body].SkeletalMesh -- The same mesh object as hers.
local sleeve=her('Sleeve',X..'Sleeve.Sleeve',{leader=rig_body,parent=rig_body})
local boots=her('Boots',X..'Boots.Boots',{leader=rig_body,parent=rig_body,x=2})
local ponytail=her('Ponytail',HAIR,{parent=rig_body,socket='Bip001-Head',bones=2}) -- Not on the rig: no leader.
local source,source_asked=nil,{}
local function on_rig(on)
    local lead={Get=function() return on and rig or rig_body end}
    raw[rig_body].MasterPoseComponent=on and lead or none
    raw[sleeve].MasterPoseComponent,raw[boots].MasterPoseComponent=lead,lead
    source=on and rig or nil
end
local rig_looks={}
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,rig_looks)
capture.pose_source(function(at) source_asked[#source_asked+1]=at; return source end)
player=eve_of('EVE22b',{boots,ponytail,rig_body,sleeve})
raw[player].Mesh=rig_body
tick()
ok,message=step(2)
local alone=published[#published]
first=tonumber(alone:match('^generation (%d+)\n'))
assert(ok and message:find('^Capture %d+: 4 parts, 5 bone names, ') and #source_asked==1 and
    source_asked[1]==raw[player].GetAddress(),tostring(message))
local mesh_hex=string.format('0x%x',raw[rig_body].SkeletalMesh.GetAddress())
local function read_of(o) return string.format('\nread 0 0x%x 0xc1 %s\n',raw[o].GetAddress(),mesh_hex) end
assert(alone:find(plain('\npart 0 - - - 1 3 CharacterMesh0 '..BODY..'\nnames 0 Root Pelvis Spine'..read_of(rig_body)
    ..'part 1 - 0 Bip001-Head 1 2 Ponytail '..HAIR..'\n')) and alone:find(plain('\npart 2 0 0 - 1 0 Boots '..X
    ..'Boots.Boots\nplace 2 0 0 0 1 2 0.1 0 1 1 1\npart 3 0 0 - 1 0 Sleeve ')),alone)
on_rig(true)
ok,message=step(1)
local ridden=published[#published]
assert(ok and message:find('^Capture '..(first+1)..': 4 parts, 5 bone names, '),tostring(message))
assert(ridden==alone:gsub('^generation %d+','generation '..(first+1)):gsub(plain(read_of(rig_body)),read_of(rig)),
    ridden)
assert(step(1)==nil and #published==2,'Riding on: nothing new')
-- On another mesh (Ride.SPARE, her body on another skeleton): a new generation, the rig's mesh, bones, bone names and,
-- with faces on, morph names. The native part reads the rig's bone array, whose count must be the table's. It reads the
-- rig's morph weights too.
raw[rig].SkeletalMesh=mesh('/Game/Art/Character/PC/CH_P_EVE_InnerSuit/CH_P_EVE_InnerSuit.CH_P_EVE_InnerSuit')
raw[rig].SkeletalMesh.MorphTargets={object('Smile')}
raw[rig_body].SkeletalMesh.MorphTargets={object('Frown')}
raw[rig].state.bones,raw[rig].state.names=4,{'Root','Pelvis','Spine','Neck'}
rig_looks.faces=true
ok,message=step(1)
t=published[#published]
assert(ok and message:find('^Capture '..(first+2)..': 4 parts, 6 bone names, '),tostring(message))
assert(t:find(plain(string.format('\npart 0 - - - 1 4 CharacterMesh0 %s\nnames 0 Root Pelvis Spine Neck\n'
    ..'morphs 0 Smile\nread 0 0x%x 0xc1 0x%x\n',BODY,raw[rig].GetAddress(),raw[rig].SkeletalMesh.GetAddress()))),t)
raw[rig].SkeletalMesh,raw[rig].state.bones,raw[rig].state.names=raw[rig_body].SkeletalMesh,3,NAMES
raw[rig_body].SkeletalMesh.MorphTargets,rig_looks.faces=nil,nil
-- Off the bike: today's table again, under a new generation.
on_rig(false)
ok,message=step(1)
assert(ok and message:find('^Capture '..(first+3)..': 4 parts, ') and
    published[#published]==alone:gsub('^generation %d+','generation '..(first+3)),published[#published])
-- Her body still on a rig that pose_source does not name (after Ctrl+R, before the release): no table, as before.
on_rig(true)
source=nil
local count_rigged=#published
step(1); step(1)
assert(#published==count_rigged,'A leader outside her parts: no table')
-- A rig without a mesh is no pose source either.
source,raw[rig].SkeletalMesh=rig,nil
step(1)
assert(#published==count_rigged,'A rig without a mesh: no table')
raw[rig].SkeletalMesh=raw[rig_body].SkeletalMesh
step(1)
assert(#published==count_rigged+1 and published[#published]:find(plain(read_of(rig))),published[#published])

-- Her drone: drone() gives the address the native part found (coop-drone.txt). With looks.drone, the SBCharacter at
-- that address (here a walk for CH_Drone_BP_C: the class hash is not proven) adds its meshes after hers and the bike's.
-- Its main mesh is a free part: a free line in place of a place line, its SpotLight on a light line after its read
-- line. Hidden in game (the Doro look), it goes with shown 0 under the same generation. Off, no drone() address, an
-- address no drone has, or a pose over 16384 bytes with it (the drone's leader goes first): no free part.
local DRONE='/Game/Art/Character/NPC/CH_NPC_Drone/CH_NPC_Drone.CH_NPC_Drone'
local drones,drone_at={},nil
FindAllOf=function(name) return name=='CH_Drone_BP_C' and drones or {} end
local function drone_actor(at,bones)
    local mesh_of=her('CharacterMesh0',DRONE,{bones=bones,names={'Root','DM_Center','BN_BODY'}})
    local spot=object('SpotLight')
    local d=object('CH_Drone_BP_C',{Mesh=mesh_of})
    d.GetAddress=function() return at end
    d.GetFullName=function() return 'CH_Drone_BP_C /Game/Map.Map:PersistentLevel.CH_Drone_BP_C_1' end
    function d:K2_GetComponentsByClass(class)
        if class.path=='/Script/Engine.SpotLightComponent' then return {spot} end
        assert(class.path=='/Script/Engine.SkeletalMeshComponent')
        return {mesh_of}
    end
    drones={read_only(d,'her drone')}
    return mesh_of,spot
end
local drone_mesh,spot=drone_actor(0x50000000,3)
drone_at='0x50000000'
looks={drone=true}
riding=false
published={}
capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks,nil,false,
    function() return drone_at end)
capture.leave_out(function() return not riding and bike:GetAddress() or nil end)
player=eve_of('EVE23',{body,bike})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture 100001: 2 parts, 6 bone names, '),tostring(message))
assert(t:find(plain('\npart 1 - - - 1 3 CharacterMesh0 '..DRONE..'\nfree 1\nnames 1 Root DM_Center BN_BODY\n'
    ..string.format('read 1 0x%x 0xc1 0x%x\nlight 1 0x%x\n',drone_mesh:GetAddress(),
    raw[drone_mesh].SkeletalMesh.GetAddress(),spot.GetAddress()))..'$'),t)
assert(not t:find('\nplace 1 ',1,true),t)
-- On the bike: the bike is part 1 as before, the drone part 2.
riding,raw[bike].state.visible=true,true
ok,message=step(1)
t=published[#published]
assert(ok and message:find('^Capture 100002: 3 parts, ') and t:find('\npart 1 - 0 - 1 37 Bike ',1,true),
    tostring(message))
assert(t:find('\npart 2 - - - 1 3 CharacterMesh0 '..DRONE..'\nfree 2\n',1,true) and t:find('\nlight 2 0x'),t)
riding,raw[bike].state.visible=false,false
step(1)
-- Hidden in game: the same generation, shown 0.
raw[drone_mesh].bHiddenInGame=true
assert(step(1)==nil and published[#published]:find('^generation 100003\n') and
    published[#published]:find('\npart 1 - - - 0 3 CharacterMesh0 ',1,true),published[#published])
raw[drone_mesh].bHiddenInGame=false
step(1)
-- Another drone actor: a new generation.
drone_mesh=drone_actor(0x60000000,3)
drone_at='0x60000000'
ok,message=step(1)
assert(ok and message:find('^Capture 100004: 2 parts, ') and published[#published]:find('\nfree 1\n'),tostring(message))
looks.drone=false
ok,message=step(1)
assert(ok and message:find('^Capture 100005: 1 parts, ') and not published[#published]:find('\nfree '),
    tostring(message))
looks.drone=true
drone_at=nil
assert(step(1)==nil and not published[#published]:find('\nfree '),'No address: the same parts as off')
drone_at='0x70000000'
assert(step(1)==nil and not published[#published]:find('\nfree '),'An address no drone has')
-- Another SBCharacter at the drone's address (the native file a second old): not taken.
drone_at='0x60000000'
raw[drones[1]].GetFullName=function() return 'CH_Enemy_C /Game/Map.Map:PersistentLevel.CH_Enemy_C_1' end
assert(step(1)==nil and not published[#published]:find('\nfree '),'Not a drone')
raw[drones[1]].GetFullName=function() return 'CH_Drone_BP_C /Game/Map.Map:PersistentLevel.CH_Drone_BP_C_1' end
-- A drone whose components cannot be read: left out, her parts go on, said once.
local components_of=raw[drones[1]].K2_GetComponentsByClass
raw[drones[1]].K2_GetComponentsByClass=function() error('no components') end
ok,message=step(1)
assert(ok==false and message:find('^Capture: drone not read: .*no components$'),tostring(message))
assert(step(1)==nil and not published[#published]:find('\nfree '),'Said once, left out')
raw[drones[1]].K2_GetComponentsByClass=components_of
-- Her parts at 16367 bytes (219 + 1 + 54 + 1 + 18 x 894): the drone's 80 more pass 16384, so its leader goes first.
assert(Capture.pose_bytes({{bones=3},{bones=894}})==16367 and Capture.pose_bytes({{bones=3},{bones=894},
    {bones=3,free=true}})==16447)
full.state.bones=894
player=eve_of('EVE24',{body,full})
tick()
ok,message=step(2)
assert(ok and message:find('^Capture %d+: 2 parts, 897 bone names, .*; 1 leaders left out, over the pose size$'),
    tostring(message))
assert(not published[#published]:find('\nfree '),published[#published])
-- A drone mesh hung on no part (here on the drone's capsule) hangs from the free part: its parent is the drone's main
-- mesh and its place is relative to that mesh, never to hers.
local drone_main=drone_actor(0x80000000,3)
raw[drone_main].K2_GetComponentToWorld=function() return 'world of her drone' end
local ARM='/Game/Art/Character/NPC/CH_NPC_Drone/Arm.Arm'
local arm=her('DroneArm',ARM,{parent=object('DroneCapsule'),bones=2,x=4})
local drone_raw=raw[drones[1]]
local meshes_of=drone_raw.K2_GetComponentsByClass
function drone_raw:K2_GetComponentsByClass(class)
    if class.path=='/Script/Engine.SkeletalMeshComponent' then return {arm,drone_main} end
    return meshes_of(self,class)
end
drone_at='0x80000000'
player=eve_of('EVE25',{body})
tick()
ok,message=step(2)
t=published[#published]
assert(ok and message:find('^Capture %d+: 3 parts, '),tostring(message))
assert(t:find('\npart 1 - - - 1 3 CharacterMesh0 '..DRONE..'\nfree 1\n',1,true),t)
assert(t:find('\npart 2 - 1 - 1 2 DroneArm '..ARM..'\nplace 2 0 0 0 1 3 0.1 0 1 1 1\n',1,true),t)
-- Her face and shape keys (looks.faces): each part whose mesh has morph targets names them, in the mesh's order, on a
-- morphs line after its last line (before a leader's read line); a follower's morph_read line after it names its
-- component for the native read. Each morph is a byte of every pose (Capture.MORPH_BYTES). At most 256 on a part and
-- 512 in a table, the rest left out and named in the capture line. Over the pose size the morph lines go before any
-- leader does, the last part's first; past the table's room, after the values. Faces off or on again: a new
-- generation.
assert(Capture.MORPH_BYTES==1 and Capture.pose_bytes({{bones=2,morphs=3},{bones=3,free=true}})==339)
local FACE_MESH='/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3'
local function targets(n,stem)
    if type(n)=='table' then
        local list={}
        for k,name in ipairs(n) do list[k]=object(name) end
        return list
    end
    local list={}
    for k=1,n do list[k]=object((stem or 'Morph')..(k-1)) end
    return list
end
local function lines_of(text)
    local list={}
    for line in text:gmatch('([^\n]*)\n') do list[#list+1]=line end
    return list
end
local function line_of(lines,prefix)
    for _,line in ipairs(lines) do if line:sub(1,#prefix)==prefix then return line end end
end
local function has_prefix(lines,prefix) return line_of(lines,prefix)~=nil end
local function words(line)
    local list={}
    for w in (line or ''):gmatch('%S+') do list[#list+1]=w end
    return list
end
local function look_lines() return lines_of(published[#published]) end
looks={faces=true}
local faces_eve=0
-- Her face with n morph targets (or these names), a leader of two bones or a follower of her body, after her body and
-- before the parts given, captured on a new EVE. Returns the capture's ok and line, and her face.
local function face_with(n,follower,more)
    local f=her('Mesh_Face',FACE_MESH,follower and {leader=body,parent=body} or {parent=body,bones=2})
    raw[f].SkeletalMesh.MorphTargets=targets(n)
    local list={body,f}
    for _,c in ipairs(more or {}) do list[#list+1]=c end
    published={}
    capture=Capture.new(function(text) published[#published+1]=text or 'withdrawn'; return true end,looks)
    faces_eve=faces_eve+1
    player=eve_of('Faces'..faces_eve,list)
    tick()
    local ok_of,said_of=step(2)
    return ok_of,said_of,f
end
local said_of,face_of
ok,said_of,face_of=face_with(40)
local lines=look_lines()
assert(ok and said_of:find('^Capture 100001: 2 parts, .*; morphs: 40$'),tostring(said_of))
assert(#words(line_of(lines,'morphs 1 '))==42 and
    line_of(lines,'morphs 1 '):find('^morphs 1 Morph0 Morph1 .* Morph39$'),'morphs, the part, 40 names')
assert(published[1]:find('\nnames 1 b0 b1\nmorphs 1 Morph0 [^\n]*\nread 1 0x'),'After its names, before its read line')
assert(not has_prefix(lines,'morph_read ') and not has_prefix(lines,'morphs 0 '),
    'A leader: its read line; her body none')
assert(step(1)==nil,'Nothing new')
looks.faces=false
ok,said_of=step(1)
assert(ok and said_of:find('^Capture 100002: ') and not has_prefix(look_lines(),'morphs '),tostring(said_of))
looks.faces=true
ok,said_of=step(1)
assert(ok and said_of:find('^Capture 100003: ') and has_prefix(look_lines(),'morphs 1 '),tostring(said_of))
-- The same face as a follower: its morph_read line too, naming its component, after its morphs line.
ok,said_of,face_of=face_with(40,true)
lines=look_lines()
assert(ok and #words(line_of(lines,'morphs 1 '))==42,tostring(said_of))
assert(line_of(lines,'morph_read 1 0x')==string.format('morph_read 1 0x%x',face_of:GetAddress()))
assert(published[1]:find('\nplace 1 [^\n]*\nmorphs 1 [^\n]*\nmorph_read 1 0x%x+\n$'),published[1])
-- Caps: over 256 on a part, none of them; 512 in a table, the rest left out; both named in the line.
ok,said_of=face_with(257)
assert(ok and not has_prefix(look_lines(),'morphs ') and said_of:find('; morphs left out: Mesh_Face %(257 morphs%)$'),
    tostring(said_of))
local hair_of=her('SBHair',HAIR,{parent=body,bones=2})
raw[hair_of].SkeletalMesh.MorphTargets=targets(256,'H')
local tail_of=her('Tail',X..'Tail2.Tail2',{parent=body,bones=1})
raw[tail_of].SkeletalMesh.MorphTargets=targets(1,'T')
ok,said_of=face_with(256,false,{hair_of,tail_of})
lines=look_lines()
assert(ok and #words(line_of(lines,'morphs 1 '))==258 and #words(line_of(lines,'morphs 2 '))==258 and
    not has_prefix(lines,'morphs 3 '),tostring(said_of))
assert(said_of:find('; morphs: 512; morphs left out: Tail %(over 512 in the table%)$'),said_of)
-- Over the pose size: her face's 40 and a 892-bone part are 16408 bytes, 16368 without the morphs. The morph lines go
-- and every leader stays.
local heavy=her('Heavy',X..'Heavy.Heavy',{parent=body,bones=892})
assert(Capture.pose_bytes({{bones=3},{bones=2,morphs=40},{bones=892}})==16408)
ok,said_of=face_with(40,false,{heavy})
lines=look_lines()
assert(ok and not has_prefix(lines,'morphs ') and has_prefix(lines,'part 2 ') and
    said_of:find('; morphs of 1 parts left out, over the pose size',1,true),tostring(said_of))
-- With 30 on the heavy part too (890 bones): the last part's go first, her face's stay.
heavy.state.bones=890
raw[heavy].SkeletalMesh.MorphTargets=targets(30,'W')
ok,said_of=face_with(40,false,{heavy})
lines=look_lines()
assert(ok and has_prefix(lines,'morphs 1 ') and not has_prefix(lines,'morphs 2 ') and
    said_of:find('; morphs: 40; morphs of 1 parts left out, over the pose size',1,true),tostring(said_of))
-- Past the table's room the values keep it: the morph lines stay home. Under one generation they stay as its first
-- table had them, so her poses keep their size: past the room once, they stay home when the values go.
local roomy_values={}
for k=1,16 do roomy_values[k]=scalar('RoomValue'..k,k) end
local roomy=dynamic(skin,{ScalarParameterValues=roomy_values})
raw[body].OverrideMaterials=slots(1,{roomy})
local wordy_names={}
for b=1,640 do wordy_names[b]=('w'):rep(60)..b end
local wordy=her('Wordy',X..'Wordy.Wordy',{parent=body,bones=640,names=wordy_names})
looks={faces=true,dyes=true}
face_with(1,false,{wordy}) -- Measured: the table without its morph line, the value lines.
local text_of=published[#published]
local value_bytes=0
for line in text_of:gmatch('\nvalue [^\n]*') do value_bytes=value_bytes+#line end
assert(value_bytes>300,'the values fit')
local geometry=#text_of-value_bytes-#text_of:match('\nmorphs 1 [^\n]*')
local want=56000-geometry-value_bytes//2 -- A morph line with the values over the room, without them within it.
local long,count=nil,(want-11)//64
long={}
for k=1,count do long[k]=string.format('m%062d',k) end
long[#long+1]=('z'):rep(want-9-64*count-1)
assert(9+64*count+#long[#long]+1==want and #long<=256)
ok,said_of=face_with(long,false,{wordy})
lines=look_lines()
assert(ok and not has_prefix(lines,'morphs ') and has_prefix(lines,'value 0 0 s RoomValue16 ') and
    said_of:find('; morphs of 1 parts left out, over the table size',1,true),tostring(said_of))
raw[roomy].ScalarParameterValues={}
for _=1,8 do step(1) end -- One part's values a look, a table at most each 5 s.
lines=look_lines()
assert(#published==2 and published[2]:find('^generation 100001\n') and not has_prefix(lines,'value ') and
    not has_prefix(lines,'morphs '),'The same generation: still none')
looks.faces=false
step(1)
looks.faces=true
ok,said_of=step(1)
assert(ok and said_of:find('^Capture 100003: ') and #words(line_of(look_lines(),'morphs 1 '))==#long+2,
    tostring(said_of))
raw[body].OverrideMaterials=slots(1,{skin})
looks={}

print('capture_test ok')
