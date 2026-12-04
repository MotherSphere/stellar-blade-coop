-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/bodies/bodies.lua with build.lua, load.lua and outfit.lua on a fake UE: a look to its roster row, an
-- unknown look and a mesh with no Skeleton as EVE's base suit (one line a look), the keeper holding each clip, the
-- reload sweep, the display file's lines, the real-size claim, a slot reused by another player, a new EVE, no
-- collision, the core clips at the first slot, rb_need, a name change with no rebuild, a session end, her Mesh's
-- offset, realm view and realm display.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local U=require('core.unreal')
local calls={}
local addr=0x10000
local memory={}
local function describe(v)
    if type(v)=='table' then
        if v.name then return v.name end
        local keys={}
        for k in pairs(v) do keys[#keys+1]=k end
        table.sort(keys)
        local out={}
        for _,k in ipairs(keys) do out[#out+1]=k..'='..describe(v[k]) end
        return '{'..table.concat(out,',')..'}'
    end
    return tostring(v)
end
local BASE={}
local function new(name,fields)
    addr=addr+0x100
    local o={name=name,addr=addr,alive=true}
    for k,v in pairs(fields or {}) do o[k]=v end
    return setmetatable(o,{__index=function(t,k)
        if BASE[k] then return BASE[k] end
        return function(self,...)
            local a={...}
            for i=1,select('#',...) do a[i]=describe(a[i]) end
            calls[#calls+1]=t.name..' '..k..' '..table.concat(a,' ')
        end
    end})
end
BASE.IsValid=function(self) return self.alive end
BASE.type=function() return 'UObject' end
BASE.GetFullName=function(self) return 'Object '..(self.path or self.name) end
BASE.GetAddress=function(self) return self.addr end
local n_actor,n_comp=0,0
BASE.AddComponentByClass=function(self,cls)
    n_comp=n_comp+1
    local c=new('C'..n_comp)
    c.class=cls.name
    if cls.name=='/Script/Engine.SceneComponent' and not rawget(self,'root') then rawset(self,'root',c) end
    calls[#calls+1]=self.name..' AddComponentByClass '..cls.name..' '..c.name
    return c
end
BASE.SetAnimationMode=function(self,m)
    rawset(self,'anim',rawget(self,'anim') or new(self.name..'_anim'))
    calls[#calls+1]=self.name..' SetAnimationMode '..m
end
BASE.GetAnimInstance=function(self) return rawget(self,'anim') end
BASE.SetSkeletalMesh=function(self,m) self.SkeletalMesh=m; calls[#calls+1]=self.name..' SetSkeletalMesh '..m.name end
BASE.K2_DestroyActor=function(self) self.alive=false; calls[#calls+1]=self.name..' K2_DestroyActor' end
BASE.ActorHasTag=function(self,tag)
    for _,t in ipairs(rawget(self,'Tags') or {}) do if t==tag then return true end end
    return false
end
local CLASSES={}
local function class(p)
    CLASSES[p]=CLASSES[p] or new(p)
    return CLASSES[p]
end
local world=new('World')
world.SpawnActor=function(_,cls,at)
    n_actor=n_actor+1
    local a=new('Actor_'..n_actor)
    a.path='/Game/Map.Map:PersistentLevel.Actor_'..n_actor
    memory[a.path]=a
    calls[#calls+1]='World SpawnActor '..cls.name..' '..describe(at)..' '..a.name
    return a
end
local function her(name)
    return new(name,{GetWorld=function() return world end,K2_GetActorLocation=function() return {X=100,Y=200,Z=300} end,
        Mesh=new(name..'_Mesh',{RelativeLocation={X=0,Y=0,Z=-90},RelativeRotation={Pitch=0,Yaw=-90,Roll=0}})})
end
local eve=her('EVE')
-- Assets: meshes carry a Skeleton.
local SKEL=new('Skel')
local function mesh(p) memory[p]=new(p:match('[^.]+$'),{Skeleton=SKEL}); return memory[p] end
local function asset(p) memory[p]=new(p:match('[^.]+$')); return memory[p] end
StaticFindObject=function(p) return memory[p] end
LoadAsset=function() end
FName=function(s) return s end
local Paths=require('online.mmo.bodies.paths')
local Looks=require('online.mmo.bodies.looks')
local Bodies=require('online.mmo.bodies.bodies')
asset(Bodies.LOCO)
mesh(Paths.FACE)
mesh(Paths.BASE_BODY)
for _,look in ipairs({3}) do
    local r=Looks[look]
    mesh(r.body); mesh(r.face); mesh(r.hair); asset(r.hair_anim)
end
memory[Looks[2].body]=new('RavenNoSkel') -- A mesh with a null Skeleton.
local clips={}
for _,c in ipairs(require('online.mmo.bodies.clips')) do clips[c.name]=c; clips[c.id]=c end
for _,n in ipairs(Bodies.CORE) do asset(clips[n].path..'.'..n) end
asset(clips[1583].path..'.'..clips[1583].name) -- Proto_Run, for rb_need.

local files,asks,logs,skel={},{},{},{}
local status='realm_bodies slots=0 rb_need=-'
local view=0
local Build=require('online.mmo.bodies.build')
local function fresh()
    return Bodies.new({read=function(n) return files[n] end,write=function(n,t) files[n]=t; return true end,
        ask=function(l) asks[#asks+1]=l; return true end,her=function() return eve end,
        address=U.address,valid=U.valid,status=function() return status end,
        skel={claim=function(who,body) skel[#skel+1]='claim '..who..' '..body.name; return true,'real size on' end,
            release=function(who) skel[#skel+1]='release '..who; return true,'real size off' end},
        log=function(l) logs[#logs+1]=l end,view=function() return view end,
        outfit=require('online.mmo.bodies.outfit').new({rows=function() return {} end}),
        load=require('online.mmo.bodies.load'),
        build=Build.new({find=class,valid=U.valid,value=function(v) return v end,identity=function() return {} end})})
end
local ZERO='01'..string.rep('00',23)
local function bodies_file(lines) return 'gen 1\n'..table.concat(lines,'\n')..'\n' end
local function b(slot,who,look,name) return ('b %d f %d %d %s %s'):format(slot,who,look,ZERO,name or '-') end
local function called(pattern)
    for _,c in ipairs(calls) do if c:find(pattern,1,true) then return c end end
end
local function count(list,pattern)
    local n=0
    for _,c in ipairs(list) do if c:find(pattern,1,true) then n=n+1 end end
    return n
end
local function passes(B,n) for _=1,n or 30 do B.pass() end end
local function actor_of(slot)
    local text=files['coop-realm-display.txt'] or ''
    local a=text:match('body '..slot..' %d+ (0x%x+)')
    return a and tonumber(a)
end

-- reload sweep: a tagged actor of an earlier load is destroyed at the first pass, an untagged one at a listed path
-- is left, the file emptied.
local old=new('OldBody',{Tags={'SBORealmBody'}})
local other=new('NotOurs')
memory['/Game/Map.Map:PersistentLevel.Old']=old
memory['/Game/Map.Map:PersistentLevel.Other']=other
files['coop-realm-actors.txt']='/Game/Map.Map:PersistentLevel.Old\n/Game/Map.Map:PersistentLevel.Other\n'
local B=fresh()
status=''
B.pass()
assert(not old.alive and other.alive and files['coop-realm-actors.txt']=='')
-- No realm_bodies line (no realm): nothing asked, no file.
assert(files['coop-realm-display.txt']==nil and #asks==0)
-- Nothing drawn: no display file, no realm display; realm view sent once.
status='realm_bodies slots=0 rb_need=-'
B.pass()
assert(files['coop-realm-display.txt']==nil and count(asks,'realm display')==0)
assert(asks[1]=='realm view 0' and #asks==1)
view=1
B.pass()
assert(asks[2]=='realm view 1' and #asks==2)
B.pass()
assert(#asks==2)
-- A bodies file while the native part says no slot (an earlier game run's file): nothing built.
files['coop-realm-bodies.txt']=bodies_file({b(191,1,3)})
passes(B,5)
assert(not called('SpawnActor'))

-- look to row (Kaya, look 3), no collision, mesh offset from her Mesh, real size claims, core set preloaded at join,
-- keeper holds assets, display file contents.
status='realm_bodies slots=1 rb_need=-'
passes(B)
local kaya=Looks[3]
assert(called('SetSkeletalMesh '..kaya.body:match('[^.]+$')),'Kaya body')
assert(called('SetSkeletalMesh '..kaya.face:match('[^.]+$')) and called('SetMasterPoseComponent'))
assert(called('SetSkeletalMesh '..kaya.hair:match('[^.]+$')) and called('SetAnimClass '..kaya.hair_anim:match('[^.]+$')))
assert(called('K2_SetRelativeRotation {Pitch=-90,Roll=-90,Yaw=0}'),'hair rotation')
assert(called('K2_AttachToComponent C2 Bip001-Head'),'hair at the head socket')
assert(called('Actor_1 SetActorEnableCollision false') and called('C2 SetCollisionProfileName NoCollision'),
    'no collision')
assert(called('C2 K2_SetRelativeLocation {X=0,Y=0,Z=-90}') and called('C2 K2_SetRelativeRotation {Pitch=0,Roll=0,Yaw=-90}'),
    'mesh offset from her Mesh')
assert(called('C2 PlayAnimation IdleRun_BS_Peaceful true') and called('C1 SetHiddenInGame true true'))
assert(skel[1]=='claim online.mmo SBO_Kaya_Body','real size claims: '..tostring(skel[1]))
for _,n in ipairs(Bodies.CORE) do assert(called('SetAnimation '..n),'core clip kept: '..n) end
local display=files['coop-realm-display.txt']
assert(display:find('\nbody 191 1 0x%x+ 0x%x+ 0x%x+ f\n'),display)
assert(display:find('\nclip 0 0x%x+\n') and display:find('\nclip '..clips['Proto_Jump_Start'].id..' 0x%x+\n'))
local gen=tonumber(display:match('^gen (%d+)'))
assert(asks[#asks]=='realm display '..gen)
assert(files['coop-realm-actors.txt']:find('Actor_1\n',1,true) and files['coop-realm-actors.txt']:find('Actor_2\n',1,true),
    'the body and the keeper are listed for the sweep')
-- display file contents: two bodies, exact lines.
do
    local Display=require('online.mmo.bodies.display')
    assert(Display.text(4,{{slot=3,who=2,actor=0x10,mesh=0x20,anim=0x30,tier='f'},
        {slot=191,who=1,actor=0x1a,mesh=0x2b,anim=0x3c,tier='s'}},{[0]=0x99,[1583]=0xab})==
        'gen 4\nbody 3 2 0x10 0x20 0x30 f\nbody 191 1 0x1a 0x2b 0x3c s\nclip 0 0x99\nclip 1583 0xab\n')
end
-- rb_need loads the id: a clip line follows.
status='realm_bodies slots=1 rb_need=1583'
passes(B,2)
assert(called('SetAnimation Proto_Run') and files['coop-realm-display.txt']:find('\nclip 1583 0x%x+\n'))
-- A file caught mid-rename (missing): the bodies stay.
do
    local kept=files['coop-realm-bodies.txt']
    files['coop-realm-bodies.txt']=nil
    passes(B,2)
    assert(files['coop-realm-display.txt']:find('\nbody 191 1 '),'a missing file freed the body')
    files['coop-realm-bodies.txt']=kept
end
-- name change no rebuild.
local first=actor_of(191)
files['coop-realm-bodies.txt']=bodies_file({b(191,1,3,'416e61')})
passes(B,3)
assert(actor_of(191)==first and count(calls,'Actor_1 K2_DestroyActor')==0)
-- slot reuse rebuilds: the same slot with another who frees the body, then builds a new one.
files['coop-realm-bodies.txt']=bodies_file({b(191,2,3)})
passes(B)
assert(called('Actor_1 K2_DestroyActor') and actor_of(191)~=first)
assert(files['coop-realm-display.txt']:find('\nbody 191 2 '))
-- unknown look builds EVE base: two slots with look 99, one log line.
files['coop-realm-bodies.txt']=bodies_file({b(191,2,3),b(4,5,99),b(5,6,99)})
status='realm_bodies slots=3 rb_need=-'
passes(B)
assert(count(logs,'look 99 is not in looks.lua')==1)
assert(count(calls,'SetSkeletalMesh '..Paths.BASE_BODY:match('[^.]+$'))>=2)
assert(files['coop-realm-display.txt']:find('\nbody 4 5 ') and files['coop-realm-display.txt']:find('\nbody 5 6 '))
-- null skeleton guard: Raven's body has no Skeleton: never set on a component, EVE's base suit instead.
files['coop-realm-bodies.txt']=bodies_file({b(191,2,3),b(7,8,2)})
passes(B)
assert(not called('SetSkeletalMesh RavenNoSkel') and count(logs,'look 2: ')==1)
assert(files['coop-realm-display.txt']:find('\nbody 7 8 '))
-- session end clears all: the native part says no slot; the real size is released.
status=''
passes(B,2)
assert(not files['coop-realm-display.txt']:find('\nbody '))
assert(skel[#skel]=='release online.mmo')
-- new EVE frees all (cache cleared): a body, then another EVE object: every body and the keeper gone, the clips
-- loaded again.
status='realm_bodies slots=1 rb_need=-'
files['coop-realm-bodies.txt']=bodies_file({b(9,9,0)})
passes(B)
assert(files['coop-realm-display.txt']:find('\nbody 9 9 '))
local keeper_before=count(calls,'SetAnimation Proto_Jump_Start')
local destroyed=count(calls,'K2_DestroyActor')
eve=her('EVE2')
passes(B)
assert(count(calls,'K2_DestroyActor')>=destroyed+2,'the body and the keeper destroyed')
assert(count(calls,'SetAnimation Proto_Jump_Start')==keeper_before+1,'the clips kept again')
print('online/mmo/bodies bodies_test ok')
