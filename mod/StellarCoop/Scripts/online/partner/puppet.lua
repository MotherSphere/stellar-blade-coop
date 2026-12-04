-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The ghost: a render-only EVE drawn from a component table (native/src/game/table.h) the native part received, hers
-- back through the loopback or a replayed recording, or a friend's over Steam. A plain actor with one
-- PoseableMeshComponent per part and no collision: not a Pawn, so lock-on, AI and saves never see it, and nothing of it
-- is written to a save, an inventory or an unlock. Each part loads the mesh the table names (LoadAsset only brings a
-- cooked asset into memory: display only, nothing is worn) with its own default materials, so the ghost wears her
-- outfit. A path outside the game's own folders (Capture.base_path) is a mod's: it is looked up or loaded only when
-- your own CNS packs declare that exact path or a mod you both have in one version holds it (core/link.lua's
-- mod_assets(); such a path in the game's folders is a mod's too), and one LoadAsset cannot find (an asset
-- outside the cooked registry) is loaded through AssetRegistryHelpers:GetAsset. A mesh this PC lacks (a DLC it does not
-- own, a mod it lacks or does not declare), one the path rule refused ('-'), or one with other bones than hers falls
-- back to the base suit (body and hair), whose bones the native part drives by name (a remap); another leader with
-- other bones is drawn on that mesh with the same remap (a head replacer this PC lacks still shows a head), and a part
-- with no fallback is left out, with its followers. A part of a mod's outfit (its mod line) that is not drawn on its
-- own mesh is named on screen once a generation. Parts hang as the table says (parent part, socket, placement) and
-- followers follow their leader (SetMasterPoseComponent). With look.cloth (on unless
-- coop-settings.txt says cloth=off, or coop look), a follower whose mesh has clothing assets (her ponytail) is a
-- SkeletalMeshComponent whose cloth swings on its leader's bones, as hers does in solo: the bones only anchor the
-- strands. Else it is a rigid Poseable like the rest, which draws her ponytail as one block. Its collision is the one
-- the table's cloth line names, else the one named from her body. With look.dyes, and always on a mod's mesh, a part
-- drawn on its own mesh takes the materials the table overrides (her hair colour), each one this PC has (the same rules
-- as meshes, and a MaterialInterface); else, and on a fallback mesh, its mesh's own. The table's values for such a slot
-- go on a dynamic instance made there at the build's end: colours then and again when they change, a texture one per
-- MIN_TEXTURE seconds by the same rules as meshes. An instance or a setter that fails puts the plain material back for
-- that ghost; a value gone from a later table puts it back too, and what is left goes on a new instance. By the same
-- rule, such a part hides the material slots the table's hide line names (CNS's toggles and hidden slots: LOD 0, as
-- CNS), set again only when they change; a call that fails shows every slot, said once. With look.faces, her face and
-- shape keys: each part drawn whose table part has morphs gets a morphs line in the display file, naming the morph of
-- the same name on this PC's mesh for each of hers (none: -1). The native part writes her weights into that
-- Poseable's own morph arrays at each pose. Never on the cloth follower, a SkeletalMeshComponent whose
-- UpdateSlaveComponent resets them each tick, nor on a mesh past MAX_MORPHS. With look.effects, her attack and skill
-- effects: the native part writes her six effect slots into boxes beside the mailbox. place() starts the
-- Niagara system each names (an index into Capture.EFFECTS, or past it one her table's fx lines name by path, loaded
-- by fetch()'s rules in a build step or one a tick after it, never in place()) on the part it hangs on, moves it with
-- the slot and stops it when the slot changes, at most 8 starts a second. With look.drone, her drone: a free part of
-- her table hangs on part 0. The native part writes its place and light into a box beside the mailbox at each pose.
-- place() moves it there and shows it while the box and the table say so, with a SpotLight on its lens (no shadows).
-- With the look off, the free part and the parts on it are not drawn.
-- The CNS part (a mod's meshes and materials, the value and hide lines) runs under its own guard: a Lua error there
-- turns it off until coop cns reset or the next Lua load, and the ghost is built again without it (the base suit where
-- a part has one), with one log line, instead of failing. Each engine call with an asset your CNS packs declare goes
-- through the crash sentinel (online/partner/sentinel.lua), and an asset it set aside after a crash is drawn as
-- missing.
-- The build resolves one mesh a frame (a step a tick, never a coroutine), then names what it built for the native part
-- (coop-display.txt), which writes the leaders' bones each frame and the main mesh's world transform into the mailbox,
-- a scene component nothing moves; place() puts the root there after the native tick. A failed build is tried again
-- 2 s later, up to 3 tries in all, then said on screen. The ghost stays hidden until the first pose and after a second
-- without one, and is only built when she is on your map (a friend on another map is said on screen).
-- Above it, its name tag: whose ghost it is (her Steam name, or loopback, replay; Puppet.tag_text keeps it readable),
-- turned to the camera at each pose.
-- The same table again with a part hung elsewhere (a blade drawn) or shown or hidden is applied in place; a new
-- generation (her outfit) is a new ghost. The ghost's path is kept in a file, so the next Lua load (a hot reload)
-- finds and destroys one left standing; after a level change it comes back once EVE has been in the world 2 s.
-- collide=on adds one capsule that blocks your EVE alone (Puppet.solid); no other part of the ghost has collision.
-- In Doro mode (self.doro, coop race look) every part is hidden and a Doro (online/modes/race/doro.lua) hangs on the
-- main mesh, her feet, animated from the speed of her feet between poses; the ghost's own hiding covers it too.
local UE=require('UEHelpers')
local U=require('core.unreal')
local Where=require('core.where')
local T=require('ui.text')
local clean=require('core.line').clean
local valid,value_of,each,text,find,address,hex,word=U.valid,U.value_of,U.each,U.text,U.find,U.address,U.hex,U.word
local Puppet={}
-- SBO Xion's map (world/maps/sboxion/data.lua's D.MAP, as core/unreal.lua's map_of gives it): its zone row has type 5
-- (Boss Challenge) for SB's arrival rules only, so a ghost there is in no solo area.
local SBO_XION='/game/sbo_world/xion_p'
-- cm: in loopback the ghost is yours, so it walks 2 m to your right. The side is taken each time it shows and kept
-- while it shows: taken at each pose, a turn would swing the ghost around her and throw its cloth sideways.
local RIGHT=200
local TAG_SIZE,TAG_HEIGHT=18,200 -- cm: the name tag's letters, and its height above the main mesh (her feet).
local ABOVE=TAG_HEIGHT+20 -- cm: the UI marker's anchor above her feet, over the tag's place.
-- cm in one pose: a longer step of the root is a teleport (a fast travel, a respawn). 60 m/s at 30 FPS, above any of
-- her moves.
local TELEPORT=200
local KEEP_RELATIVE=0 -- EAttachmentRule::KeepRelative
local BASE_BODY='/Game/Art/Character/PC/CH_P_EVE_08/CH_P_EVE_08.CH_P_EVE_08'
local BASE_HAIR='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01'
local function fallback(part) return part.i==0 and BASE_BODY or part.name=='SBHair' and BASE_HAIR or nil end
local Doro=require('core.actors')
local Pick=require('online.partner.doro_pick')
local Capture=require('online.partner.capture')
local Assets=require('online.partner.assets')
-- The assets her sounds name (online/partner/assets.lua): one loader for every ghost slot, made by the first ghost
-- built with sounds or effects on.
local assets
local EFFECTS=Capture.EFFECTS -- What the wire's effect indexes name, for both players.
local MAX_EFFECT_ASSETS=64 -- The native part's kMaxEffectAssets: past EFFECTS, the indexes the table's fx lines name.
local NIAGARA_SYSTEM='/Script/Niagara.NiagaraSystem'
local MAX_STARTS=8 -- Effects started on one ghost in a second, at most: a peer's slots cannot flood the game.
local MAX_MORPHS=256 -- The native part's kMaxPartMorphs: morphs on one part, hers or this PC's mesh's.
-- What a peer's value lines may cost here. FNames are never freed, so a Lua load makes at most MAX_VALUE_NAMES; at most
-- MAX_TEXTURES wait, one loaded each MIN_TEXTURE seconds.
local MAX_VALUE_NAMES,MAX_TEXTURES,MIN_TEXTURE=1024,64,0.25
local TEXTURE='/Script/Engine.Texture'
local PHYSICS_ASSET='/Script/Engine.PhysicsAsset'
-- The solid partner (collide=on, on by default): one capsule on the ghost that only your EVE's movement meets. cm and
-- s, for Puppet.solid: inside her by more than SLACK, out again past LEAVE; feet STEP apart in height; contact within
-- TOUCH, STUCK of it with no gap of GAP, then free until PART apart.
local SLACK,LEAVE,STEP,TOUCH,STUCK,GAP,PART=1,20,60,5,2,0.5,50
local WALKS={[1]=true,[2]=true,[3]=true} -- EMovementMode: Walking, NavWalking, Falling.
local CHANGES={'solid','a','b','c','d','e','g'} -- The order status() counts the capsule's changes in.
-- Whether the solid partner's capsule blocks your EVE now: true, or false and the first rule that opens it.
-- i: on (collide=on), shown (the ghost shown, your EVE found), h and v (cm across and up or down between the centres
-- of her capsule and the ghost's, which sit as high above their feet), r and hh (the two radii and the two half
-- heights added), mode (your EVE's MovementMode), down (the friend's vitals missing or down; false for a replay or
-- the loopback, which have none) and now (s). k keeps the rules' state from one frame to the next.
-- a: on and shown. b: not inside her (h at least r - 1 cm, or v at least hh); once inside, open until h is past r + 20
-- cm, so the ghost walks through her (an overlap of 1 cm or less stays solid: her movement pushes her out). c: their
-- feet less than 60 cm apart in height (her on its head, a ladder, an elevator that moved in one world only). d: your
-- EVE walking or falling (swimming, climbing, a zipline pass). e: not 2 s of contact (h under r + 5 cm) with no gap of
-- 0.5 s, so a ghost stepping back for a pose cannot hold it; once tripped, open until 50 cm apart (a partner standing
-- in a doorway). g: the friend's vitals there and not down, so a downed friend is never a wall and can be reached for a
-- revive. No rule tells a dodge from a run yet: each contact's line (place()) logs what could.
function Puppet.solid(k,i)
    if not (i.on and i.shown) then
        k.inside,k.since,k.stuck=nil,nil,nil
        return false,'a'
    end
    if i.h<i.r-SLACK and i.v<i.hh then k.inside=true elseif i.h>i.r+LEAVE then k.inside=nil end
    if k.stuck and i.h>=i.r+PART then k.stuck=nil end
    local touch=i.h<i.r+TOUCH
    if k.since and not touch then k.gap=k.gap or i.now end
    if k.gap and i.now-k.gap>=GAP then k.since,k.gap=nil,nil end
    if touch then
        k.since,k.gap=k.since or i.now,nil
        if i.now-k.since>=STUCK then k.stuck=true end
    end
    if k.inside then return false,'b' end
    if i.v>=STEP then return false,'c' end
    if not WALKS[i.mode] then return false,'d' end
    if k.stuck then return false,'e' end
    if i.down then return false,'g' end
    return true
end
-- The partner card's rule (online/partner/hud.lua): down in life state 3 to 5, or at 0 HP of a maximum above 0.
local function down(m) return m.life>=3 and m.life<=5 or m.hp==0 and m.max_hp>0 end
-- Her ponytail's AdditiveMasterBoneArray in her Blueprint: body bones its 22-bone mesh lacks and its cloth's collision
-- bodies hang on. SB's UpdateMasterBoneMap maps each to the leader's bone of that name.
local COLLISION_BONES={'Bip001-R-Thigh','Bip001-L-Thigh','Bip001-L-UpperArm','Bip001-L-Forearm','Bip001-R-UpperArm',
    'Bip001-R-Forearm','Bip001-Neck','Bip001-L-Calf','Bip001-R-Calf','Bip001-L-Foot','Bip001-R-Foot','Bip001-Head',
    'Bip001-Pelvis','Bip001-Spine','Bip001-Spine1','Bip001-Spine2','Ab-L-Thigh-Tw0','Ab-R-Thigh-Tw0'}
-- Her outfit's ponytail collision, named from her body mesh's path as ASBCharacter::SetOverrideClothPhysicsAsset
-- names it: <dir>/<mesh>_PonytailPhysicsAsset.<mesh>_PonytailPhysicsAsset. nil for a path that is not dir/name.object.
function Puppet.collision_path(path)
    local dir,name=tostring(path):match('^(/.+)/([^/.]+)%.[^/.]+$')
    return dir and string.format('%s/%s_PonytailPhysicsAsset.%s_PonytailPhysicsAsset',dir,name,name) or nil
end
-- One value line, after its 'value ', onto its part's material: true, or nil for a line format_table never writes (the
-- native part has already applied table.h's rules).
local function value_line(part,line)
    local index,slot,kind,name,rest=line:match('^(%d+) (%d+) ([vst]) (%S+) (%S.*)$')
    if tonumber(index)~=part.i then return nil end
    local material
    for _,m in ipairs(part.materials) do
        if m.slot==tonumber(slot) then material=m end
    end
    if not material then return nil end
    local value={kind=kind,name=name:gsub('~',' '),text=rest,x={}}
    if kind~='t' then
        for word_of in rest:gmatch('%S+') do
            local x=tonumber(word_of)
            if not x then return nil end
            value.x[#value.x+1]=x
        end
        if #value.x~=(kind=='v' and 4 or 1) then return nil end
    end
    material.values=material.values or {}
    material.values[#material.values+1]=value
    return true
end
-- coop-remote.txt as the native part writes it (format_table), read strictly: nil on anything else. fx: its fx lines,
-- index to path. Parts are listed
-- in order, each with i (its index), lead and parent (indexes, nil for '-'), socket and path (nil for '-'), shown,
-- bones, name, place (its 10 numbers as written; free instead for a free part, her drone), materials ({slot=, path=,
-- values=}, slots rising), hidden (the hide line's slots, rising), cloth (its cloth's collision asset) and label (the
-- outfit a mod's mesh comes from), each nil without its line, a leader's names and morphs (its morph targets' names,
-- nil without).
-- values: a material's value lines, each {kind=, name=, text= (the rest of its line), x= (its numbers)}.
local function parse_remote(file)
    if type(file)~='string' then return nil end
    local lines,at={},1
    for line in file:gmatch('([^\n]*)\n') do lines[#lines+1]=line end
    local function take(pattern)
        local found={(lines[at] or ''):match(pattern)}
        if found[1]~=nil then at=at+1 end
        return table.unpack(found)
    end
    if not take('^SBT %d+$') then return nil end
    local generation=take('^generation (%d+)$') -- tonumber() of no value at all raises: take it first.
    local t={generation=tonumber(generation),map=take('^map (%S+)$'),parts={}}
    if not (t.generation and t.map) then return nil end
    while lines[at] and not lines[at]:find('^fx ') do
        local i,lead,parent,socket,shown,bones,name,path=take('^part (%d+) (%S+) (%S+) (%S+) ([01]) (%d+) (%S+) (%S+)$')
        local part={i=#t.parts,lead=tonumber(lead),parent=tonumber(parent),socket=socket~='-' and socket or nil,
            shown=shown=='1',bones=tonumber(bones),name=name,path=path~='-' and path or nil}
        if tonumber(i)~=part.i then return nil end
        if part.i>0 and parent=='-' then -- A free part (her drone): a leader placed by its box at each pose.
            local index=take('^free (%d+)$')
            if lead~='-' or tonumber(index)~=part.i then return nil end
            part.free=true
        elseif part.i>0 then
            local index,place=take('^place (%d+) (%S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+)$')
            if tonumber(index)~=part.i then return nil end
            part.place=place
        end
        part.materials={}
        while true do
            local index,slot,path=take('^material (%d+) (%d+) (%S+)$')
            if not index then break end
            local last=part.materials[#part.materials]
            slot=tonumber(slot)
            if tonumber(index)~=part.i or slot>63 or last and slot<=last.slot or #part.materials==16 then return nil end
            part.materials[#part.materials+1]={slot=slot,path=path}
        end
        while true do
            local line=take('^value (.*)$')
            if not line then break end
            if not value_line(part,line) then return nil end
        end
        part.hidden={}
        local index,slots=take('^hide (%d+) (%d[%d ]*)$')
        if index then
            if tonumber(index)~=part.i then return nil end
            for slot in slots:gmatch('%d+') do part.hidden[#part.hidden+1]=tonumber(slot) end
        end
        index,part.cloth=take('^cloth (%d+) (%S+)$')
        if index and tonumber(index)~=part.i then return nil end
        index,part.label=take('^mod (%d+) (%S+)$')
        if index and tonumber(index)~=part.i then return nil end
        if lead=='-' then
            local index,names=take('^names (%d+) (.+)$')
            if tonumber(index)~=part.i then return nil end
            part.names={}
            for name_of in names:gmatch('%S+') do part.names[#part.names+1]=name_of end
            if #part.names~=part.bones then return nil end
        end
        local morph_index,morphs=take('^morphs (%d+) (%S.*)$')
        if morph_index then
            if tonumber(morph_index)~=part.i then return nil end
            part.morphs={}
            for name_of in morphs:gmatch('%S+') do part.morphs[#part.morphs+1]=name_of end
        end
        t.parts[#t.parts+1]=part
    end
    t.fx={} -- The systems named by path: index to path.
    local last=#EFFECTS
    while lines[at] do
        local k,path=take('^fx (%d+) (%S+)$')
        k=tonumber(k)
        if not k or k<=last or k>MAX_EFFECT_ASSETS then return nil end
        t.fx[k],last=path,k
    end
    return #t.parts>0 and t or nil
end
-- What must stay for a table to be applied to a ghost built from another under the same generation: her poses' layout,
-- her morphs among it.
local function layout(t)
    local key={}
    for _,part in ipairs(t.parts) do
        key[#key+1]=tostring(part.lead)..':'..part.bones..':'..(part.path or '-')..(part.free and ':free' or '')
            ..':'..(part.morphs and #part.morphs or 0)
    end
    return table.concat(key,' ')
end
local function transform(place)
    local v={}
    for number in place:gmatch('%S+') do v[#v+1]=tonumber(number) end
    return {Rotation={X=v[1],Y=v[2],Z=v[3],W=v[4]},Translation={X=v[5],Y=v[6],Z=v[7]},Scale3D={X=v[8],Y=v[9],Z=v[10]}}
end
-- The name tag's text. The tag sets no font, so the engine's default (RobotoDistanceField) draws it, Latin-1 only: a
-- character past U+00FF shows as '?'. Of the names given (her Steam name, then the partner card's word for her in the
-- player's language, then in English), the first that loses at most half its characters, or none for the words after
-- her name; each cleaned as the card cleans her name. nil when none does.
-- At coop off: every slot's coop-loaded file removed (online/partner/assets.lua's off()).
function Puppet.assets_off() if assets then assets.off() end end
function Puppet.tag_text(...)
    for i=1,select('#',...) do
        local lost,count=0,0
        local shown=clean(select(i,...) or ''):gsub(utf8.charpattern,function(c)
            count=count+1
            if utf8.codepoint(c)<=0xFF then return c end
            lost=lost+1
            return '?'
        end)
        if count>0 and (lost==0 or i==1 and lost*2<=count) then return shown end
    end
end
-- link (nil without the native part): remote_table() -> coop-remote.txt's text, display(text|nil) publishes or
-- withdraws the display file, store() keeps the ghost's object path across Lua loads (save, load, clear), friend() her
-- Steam name, mod_assets() the assets our CNS packs declare and those of the mods both players have (path to
-- outfit or container). capture gives yaw_delta(), the loopback's
-- offset. say(text,en) puts a line on screen (en: the same in English); name_tag: the tag. look: what else the ghost
-- shows ({cloth=,dyes=,effects=,drone=,faces=true|false}, read at each build; nil: nothing more). The ghost bench's
-- tiers (online/partner/bench.lua) add four keys, each nil for today's ghost: lod, the LOD forced on every part
-- (SetForcedLOD's argument: 2 is LOD 1, past the mesh's LOD count its lowest); shadow=false, no part casts a shadow;
-- basesuit=true, as coop basesuit; bare=true, a part with no fallback is left out. words: the words for
-- the screen now (ui/text.lua's T.en or T.fr; English when nil). sentinel: online/partner/sentinel.lua's (none: nothing
-- marked or set aside). solo: true while her vitals' zone type is a solo area (core/link.lua's Link.solo): her ghost
-- stays hidden, as a Boss Challenge can sit on a story map, apart from SBO Xion's (nil: never). slot: the ghost slot
-- whose files link gives (0 unless said).
function Puppet.new(link,capture,say,name_tag,look,words,sentinel,solo,slot)
    look,slot=look or {},slot or 0
    sentinel=sentinel or require('online.partner.sentinel').new(nil)
    words=words or function() return T.en end
    local files=link or {remote_table=function() end,display=function() return false,'no native part' end,
        mod_assets=function() return {} end}
    local store=link and link.store() or {save=function() end,load=function() end,clear=function() end}
    local self,wanted,basesuit={},false,false
    local remote,seen_count,source=nil,nil,nil -- The remote table, the status count it was read at, where it came from.
    local unread -- The count whose file could not be read: read again at each call, said once.
    local ghost -- The ghost, built or being built (then ghost.steps holds the steps left).
    local back_since,hidden_pair,her_at=nil,nil,nil
    local failed,tries=nil,0 -- After a failure: when her table may be built again (os.clock; math.huge: not by itself).
    local said_pair -- The map pair last said on screen: a new table on it (an outfit, a new EVE) says nothing.
    local solo_said -- Her stay in a solo area is said: until she leaves it.
    local function alone() return solo and solo() and not (remote and remote.map==SBO_XION) end
    local mods_said -- The generation whose parts from mods not shown were said on screen.
    -- Meshes and materials by class and path, for one EVE; false: none this Lua load (a missing DLC stays missing).
    local cache={}
    local value_names,value_name_count={},0 -- The FNames made for value lines, by name.
    local value_note -- Why a value was ignored, until said (then false): once per Lua load.
    local cns_off -- Why the CNS part is off (a Lua error in it): until coop cns reset or the next Lua load.
    local doro_on,doro_log,doro_emote=false,nil,nil -- Doro mode, where its [DR] lines go, the race's emote.
    local doro_top=nil -- While a race drives: its top speed (cm/s), for her Doro's dash, play rate and tilt.
    -- Whose ghost: a friend's Steam name, else where her table comes from ('loopback', 'replay').
    local function whose() return source=='peer' and files.friend() or tostring(source) end
    -- The last ghost kept on screen while the next one builds (a new table: her drone, a weapon drawn, an outfit): its
    -- actor stands still where it was, as the native part no longer drives a ghost of another generation (glue/tick's
    -- rebuild). Destroyed once the new ghost is drawn, or with it by clear().
    local held
    local function drop_held()
        if held and valid(held) then held:K2_DestroyActor() end
        held=nil
    end
    local function clear(why)
        drop_held()
        local g=ghost
        ghost=nil
        if not g then return nil end
        if assets then assets.unwatch(slot) end
        files.display(nil)
        store.clear()
        if valid(g.actor) then g.actor:K2_DestroyActor() end
        return string.format('Ghost %d removed (%s).',g.generation,why)
    end
    -- A ghost an earlier Lua load left standing (hot reload): found by its path, checked to be ours, destroyed. Done on
    -- the game thread (the first tick or toggle), never while the Lua state loads on UE4SS's own thread.
    local swept,swept_done=nil,false
    local function sweep()
        if swept_done then return end
        swept_done=true
        local path=store.load()
        store.clear()
        if not path then return nil end
        local actor=valid(StaticFindObject(path))
        local root=actor and valid(actor:K2_GetRootComponent())
        if not (actor and root and root:IsA(find('/Script/Engine.PoseableMeshComponent'))) then return nil end
        actor:K2_DestroyActor()
        swept='Removed a ghost left by an earlier Lua load.'
    end
    -- An asset of a class (a SkeletalMesh unless said) by its object path: in memory already (StaticFindObject), else
    -- loaded (LoadAsset, synchronous on this thread); nil when neither gives one of that class. A cached one nothing
    -- referenced may have been collected since, and its address reused: it is used again only while it is still that.
    -- mod: a mod's asset mod_assets() names (fetch()). LoadAsset finds an asset through the cooked asset registry,
    -- which a mod's added assets are not in, so one it misses is loaded by AssetRegistryHelpers:GetAsset (an asset
    -- data with only its path: FAssetData::GetAsset loads it by that path), as UE4SS's BPModLoaderMod loads mod actors;
    -- a game folder path too: SBO's own pak zSBO_Characters_P is not in the cooked registry either (LoadAsset refused
    -- SBO_Kaya_Body in game on 2026-12-03), the GetAsset fallback of characters/wear.lua's load;
    -- how each was found or that it was not goes into counts.mods for the build line, as does any mesh with no
    -- Skeleton. Never one the sentinel set aside (a shared mod can hold a game path: the base suit, a listed effect).
    -- peek: only a cached one still itself, else nil and 'not loaded' (start(), never a load in place()).
    local function resolve(path,counts,class,mod,peek)
        if sentinel.aside(path) then return nil end
        class=class or '/Script/Engine.SkeletalMesh'
        -- A peer naming a mesh as a material spoils neither; a path missed as the game's is looked up again as a mod's.
        local key=class..' '..path..(mod and ' mod' or '')
        if cache[key]==false then return nil end
        local asset=valid(cache[key] or nil)
        if asset and asset:IsA(find(class)) and asset:GetFullName():match('^%S+ (.+)$')==path then return asset end
        if peek then return nil,'not loaded' end
        local started,by,no_skeleton=os.clock(),'in memory',nil
        sentinel.call(path,function() -- A declared mod asset: the lookup, the load and the checks under the marker.
            asset=valid(StaticFindObject(path))
            if not asset then
                by='by LoadAsset'
                local ok,loaded=pcall(LoadAsset,path)
                asset=ok and valid(loaded) or nil
            end
            if not asset then
                by='by GetAsset'
                local ok,loaded=pcall(function()
                    return find('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path)})
                end)
                asset=ok and valid(loaded) or nil
            end
            if asset and not asset:IsA(find(class)) then asset=nil end
            -- A Poseable's SetSkeletalMesh reads the mesh's Skeleton unchecked: null is an access violation no pcall
            -- catches (a CNS mesh did it on 2026-10-31, the same crash in two minidumps).
            no_skeleton=asset and class=='/Script/Engine.SkeletalMesh' and not valid(asset.Skeleton)
            if no_skeleton then asset=nil end
        end)
        cache[key]=asset or false
        counts.loaded,counts.ms=counts.loaded+1,counts.ms+(os.clock()-started)*1000
        -- A game path with no skeleton is named too: a pak mod replaced it (the base suit, a hair) and broke it.
        if mod or no_skeleton then
            counts.mods[#counts.mods+1]=path..' '..(asset and by or no_skeleton and 'has no skeleton' or 'missing')
        end
        return asset
    end
    -- A mod's asset: outside the game's own folders (its FX folders included), or one your CNS packs declare or a mod
    -- you both have holds (core/link.lua's mod_assets()).
    local function modded(path)
        return path~=nil and (not (Capture.base_path(path) or Capture.fx_path(path)) or files.mod_assets()[path]~=nil)
    end
    -- What the sentinel's marker names for a call with two assets: the first when mod_assets() names it.
    local function sentinel_name(first,second) return files.mod_assets()[first] and first or second end
    -- The CNS part's own guard. cns_run(f,...): f's results; a Lua error in it turns the CNS part off and raises CNS_TRIP
    -- instead, which the build, a re-dress and the texture step answer with cns_tripped(): the ghost removed, to be
    -- built again at the next tick without the CNS part, and one line for the log. Never a failed try (retry()). With
    -- the CNS part off already, f runs as any step: an error then (a fallback's) fails the ghost as before, never a
    -- rebuild at every tick.
    local CNS_TRIP={}
    local function cns_run(f,...)
        if cns_off then return f(...) end
        local r=table.pack(pcall(f,...))
        if r[1] then return table.unpack(r,2,r.n) end
        if r[2]~=CNS_TRIP then cns_off=tostring(r[2]) end
        error(CNS_TRIP,0)
    end
    -- cns_run(f,...) when mod is true, else f(...): an error there fails the build as before.
    local function cns_if(mod,f,...)
        if mod then return cns_run(f,...) end
        return f(...)
    end
    local function cns_tripped()
        clear('CNS part off')
        return false,'CNS part of the ghost off until coop cns reset or the next Lua load ('..tostring(cns_off)..'): '
            ..'the ghost is built again without mod meshes, mod materials, material values or hidden slots.'
    end
    -- An asset a peer named (a part's mesh, one of its materials, its cloth's collision, the one named from her body,
    -- a system an fx line names): a mod's when your own CNS packs declare that exact path or a mod you both have in one
    -- version holds it (mod_assets(): loaded as a mod's, under the crash sentinel); else the game's own (its character
    -- folders, and its FX folders for a NiagaraSystem) resolved as any; anything else never looked up or loaded (nil,
    -- and why). Neither a set-aside asset nor, with the CNS part off, a mod's.
    local function fetch(path,counts,class,peek)
        if sentinel.aside(path) then return nil,'set aside after a crash (coop cns reset)' end
        if cns_off and modded(path) then return nil,'not loaded with the CNS part off' end
        if files.mod_assets()[path] then return resolve(path,counts,class,true,peek) end
        if Capture.base_path(path) or class==NIAGARA_SYSTEM and Capture.fx_path(path) then
            return resolve(path,counts,class,nil,peek)
        end
        return nil,'not declared by your CNS packs or a mod you both have'
    end
    local function note_value(why) if value_note==nil then value_note=why end end
    -- The note waiting to be said, as a tick's or table's false, message; nothing without one.
    local function said_value()
        local note=value_note
        if note then value_note=false; return false,note end
    end
    -- A value's FName, made at most MAX_VALUE_NAMES times a Lua load; nil past that.
    local function value_name(name)
        if not value_names[name] and value_name_count<MAX_VALUE_NAMES then
            value_names[name],value_name_count=FName(name),value_name_count+1
        end
        if not value_names[name] then note_value('Material values ignored: over '..MAX_VALUE_NAMES..' names.') end
        return value_names[name]
    end
    -- A dyed slot back on its plain material: its instance, what was set on it and its waiting textures gone.
    local function plain(g,s)
        s.mid,s.done=nil,{}
        for k=#g.textures,1,-1 do
            if g.textures[k].s==s then table.remove(g.textures,k) end
        end
        pcall(sentinel.call,sentinel_name(s.path,s.mesh),function() s.target:SetMaterial(s.slot,s.material) end)
    end
    -- The values not set yet on a dyed slot (s, from dye()): its dynamic instance made first, once. Colours at once, a
    -- texture later in g.textures. Any failure puts the plain material back: what is drawn without values.
    local function tint(g,s,values)
        local made,why=pcall(sentinel.call,sentinel_name(s.path,s.mesh),function() -- One marker for all of them.
            s.mid=s.mid or valid(s.target:CreateDynamicMaterialInstance(s.slot,s.material,FName('None')))
            assert(s.mid,'no dynamic instance')
            for _,v in ipairs(values) do
                local at=v.kind..' '..v.name
                local full=v.kind=='t' and #g.textures>=MAX_TEXTURES
                if full and s.done[at]~=v.text then -- Left unmarked: texture_step tries it again.
                    g.textures_over=true
                    note_value('Material textures waiting: over '..MAX_TEXTURES..' at once.')
                end
                local name=not full and s.done[at]~=v.text and value_name(v.name)
                if name then
                    s.done[at]=v.text
                    if v.kind=='v' then
                        s.mid:SetVectorParameterValue(name,{R=v.x[1],G=v.x[2],B=v.x[3],A=v.x[4]})
                    elseif v.kind=='s' then
                        s.mid:SetScalarParameterValue(name,v.x[1])
                    else
                        g.textures[#g.textures+1]={s=s,name=name,path=v.text}
                    end
                end
            end
        end)
        if made then return end
        note_value('Material values not set ('..tostring(why)..').')
        plain(g,s)
        s.failed=true
    end
    -- A part's new values on the slots dyed so far, every slot's own material only. A value no longer in the table cannot
    -- be taken off an instance: the slot goes back to plain, and what is left goes on a new one.
    local function tint_part(g,part)
        if cns_off then return end
        for _,m in ipairs(part.materials) do
            local s=g.tints[part.i..':'..m.slot]
            if s and not s.failed and s.path==m.path then
                local values,kept=m.values or {},{}
                for _,v in ipairs(values) do kept[v.kind..' '..v.name]=true end
                for at in pairs(s.done) do
                    if not kept[at] then plain(g,s); break end
                end
                if values[1] then tint(g,s,values) end
            end
        end
    end
    -- One waiting texture, loaded and set in the same frame. A missing one is no error: the slot keeps the parent's. A
    -- failure puts the plain material back. Once none waits, those the queue had no room for are tried again.
    local function texture_step(g)
        local now=os.clock()
        if g.textures[1] and now>=(g.texture_at or 0) then
            g.texture_at=now+MIN_TEXTURE
            local w=table.remove(g.textures,1)
            local ok,why=pcall(function()
                local asset=fetch(w.path,{loaded=0,ms=0,mods={}},TEXTURE)
                if asset and valid(w.s.mid) then -- The marker names the texture when it is a mod's, else the material.
                    sentinel.call(sentinel_name(w.path,w.s.path),function()
                        w.s.mid:SetTextureParameterValue(w.name,asset)
                    end)
                end
            end)
            if not ok then
                note_value('Material texture not set ('..tostring(why)..').')
                plain(g,w.s)
                w.s.failed=true
            end
        end
        if g.textures_over and not g.textures[1] then
            g.textures_over=nil
            for _,part in ipairs(remote.parts) do
                if g.parts[part.i] then tint_part(g,part) end
            end
        end
        return said_value()
    end
    -- A part's hidden slots (see the top), set again only when they changed, on a part drawn on its own mesh under the
    -- dyes rule (built.own). A failure shows every slot, said once.
    local function shape(g,part)
        local built=g.parts[part.i]
        if cns_off or not (built and built.own) then return end
        local hide=table.concat(part.hidden,' ')
        if built.hide~=hide then
            built.hide=hide
            local ok,why=pcall(sentinel.call,part.path,function()
                built.target:ShowAllMaterialSections(0)
                local n=built.target:GetNumMaterials()
                for _,slot in ipairs(part.hidden) do
                    if slot<n then built.target:ShowMaterialSection(slot,0,false,0) end -- As CNS: section 0, LOD 0.
                end
            end)
            if not ok then
                note_value('Hidden slots not set ('..tostring(why)..').')
                pcall(sentinel.call,part.path,function() built.target:ShowAllMaterialSections(0) end)
            end
        end
    end
    -- A free part (her drone) shows while the table and its box say so, never in Doro mode; its light while it shows
    -- with a light step above 0.
    local function show_free(g,part)
        local f=g.free[part.i]
        local on=part.shown and not doro_on and f~=nil and f.on==true
        g.parts[part.i].target:SetVisibility(on,false)
        if f and f.light then f.light:SetVisibility(on and f.step>0,false) end
    end
    -- Hangs a built part as the table says: its parent part (part 0 when that one was left out), socket and place;
    -- then shown or hidden (hidden in Doro mode). A free part hangs on part 0, where place() moves it.
    local function hang(g,part)
        local built=g.parts[part.i]
        if part.free then
            built.target:K2_AttachToComponent(g.parts[0].target,FName('None'),KEEP_RELATIVE,KEEP_RELATIVE,
                KEEP_RELATIVE,false)
            return show_free(g,part)
        end
        if part.i>0 then
            local parent=g.parts[part.parent] or g.parts[0]
            built.target:K2_AttachToComponent(parent.target,FName(part.socket or 'None'),KEEP_RELATIVE,KEEP_RELATIVE,
                KEEP_RELATIVE,false)
            built.target:K2_SetRelativeTransform(transform(part.place),false,{},true)
        end
        built.target:SetVisibility(part.shown and not doro_on,false)
    end
    -- Doro mode on a built ghost: its Doro on part 0 (added or removed), each part shown as the table says unless in
    -- Doro mode. SetVisibility leaves the children alone: the Doro and the name tag stay drawn.
    local function doro_dress(g)
        if doro_on and not g.doro then
            g.doro,g.doro_state,g.doro_from=Doro.attach(g.actor,g.parts[0].target),{},nil
        elseif not doro_on and g.doro then
            local d=g.doro
            g.doro=nil
            Doro.detach(d,g.actor) -- Its keepers too: the ghost's actor stays.
        end
        for _,part in ipairs(remote.parts) do
            local built=g.parts[part.i]
            if built and part.free then
                show_free(g,part)
            elseif built then
                built.target:SetVisibility(part.shown and not doro_on,false)
            end
        end
    end
    -- The build's first frame: spawns the hidden actor and lists the steps, one per part (and per listed effect), each
    -- resolving at most one mesh or material. tick() runs one step a frame, and g.finish() in the frame of the last
    -- one: the name tag, the mailbox (and the effect boxes), the hanging and the display file; it returns the build's
    -- line for the log. Never a coroutine: UE4SS refuses any call from a lua_State it did not create
    -- (process_lua_function, lua_instances), and a coroutine is one.
    local function build_ghost(eve)
        local t=remote
        local started=os.clock()
        local poseable=find('/Script/Engine.PoseableMeshComponent')
        local identity=find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform({X=0,Y=0,Z=0},
            {Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
        local actor=valid(eve:GetWorld():SpawnActor(find('/Script/Engine.Actor'),value_of(eve:K2_GetActorLocation()),
            {Pitch=0,Yaw=0,Roll=0}))
        assert(actor,'the ghost actor could not be spawned')
        local g={actor=actor,generation=t.generation,eve=address(eve),parts={},count=0,leaders=0,base=0,left_out=0,
            hidden=true,stamp=1,stamp_at=0,cloth={},dyed=0,fx_stamp=1,fx_starts={},steps={},missed={},tints={},textures={},
            fx_tried={},free={}}
        ghost=g
        actor:SetActorHiddenInGame(true) -- Until the first pose: never her reference pose at the spawn spot.
        actor:SetActorEnableCollision(false,false)
        store.save(actor:GetFullName():match('^%S+ (.+)$'))
        local counts,notes={loaded=0,ms=0,mods={}},{}
        -- A step for the next frame (k: the k-th next), before the steps listed earlier.
        local function soon(f,k) table.insert(g.steps,k or 1,f) end
        local function clothed(mesh) -- A read that fails counts as no clothing assets.
            local ok,n=pcall(function() local n=0; each(mesh.MeshClothingAssets,function() n=n+1 end); return n end)
            return ok and n>0
        end
        -- Her outfit's collision on her ponytail's cloth, set up before its leader and its mesh as SB does: the body
        -- bones its collision bodies hang on, mapped from the leader when it is set, then the outfit's asset (the
        -- table's cloth line, a CNS outfit's PonyPhysics among them, else the one named from her body), which the
        -- cloth takes when SetSkeletalMesh creates it (RecreateClothingActors). A failure keeps the clothing asset's
        -- own collision, said in the build line.
        local function collide(target,part)
            local ok,why=pcall(function()
                for k,name in ipairs(COLLISION_BONES) do target.AdditiveMasterBoneArray[k]=FName(name) end
                local asset,refused,used -- Each cached by its own step.
                if part.cloth then asset,refused=fetch(part.cloth,counts,PHYSICS_ASSET); used=part.cloth end
                if not asset and g.collision then asset=fetch(g.collision,counts,PHYSICS_ASSET); used=g.collision end
                if not asset then
                    error(tostring(part.cloth or g.collision or 'her body mesh\'s collision name')..' '
                        ..(refused or 'missing'),0)
                end
                target.OverrideClothPhysicsAsset=asset
                return used
            end)
            if not ok then
                notes[#notes+1]=string.format('%s: outfit collision not used (%s)',part.name,tostring(why))
            end
            return ok and why or nil -- The path of the asset set, for the crash sentinel.
        end
        -- Your EVE's render flags, as on every EVE part in her Blueprint: lighting channels 0 and 1 (SB's character
        -- lights use 1) and custom depth with stencil 10 (ESBCustomDepthStencilValue::PC). Each its own pcall: one
        -- refused leaves the others set, and is said once a build.
        local function light(target)
            -- The bench's mid and far ghosts: no shadow (UPrimitiveComponent::SetCastShadow, exec 0x1448f0b20).
            if look.shadow==false then
                local ok,why=pcall(function() target:SetCastShadow(false) end)
                if not (ok or g.shadowed) then
                    g.shadowed=true
                    notes[#notes+1]='shadow not turned off ('..tostring(why)..')'
                end
            end
            for _,set in ipairs({function() target:SetLightingChannels(true,true,false) end,
                function() target:SetRenderCustomDepth(true) end,
                function() target:SetCustomDepthStencilValue(10) end}) do
                local ok,why=pcall(set)
                if not (ok or g.unlit) then
                    g.unlit=true
                    notes[#notes+1]='solo render flags not set ('..tostring(why)..')'
                end
            end
            return target
        end
        -- path: the mesh's, for the crash sentinel.
        local function add(mesh,part,path)
            -- A follower with cloth is a SkeletalMeshComponent: NvCloth reads its master's component-space bones
            -- with no class check, so its cloth swings on the Poseable leader's (SetMasterPoseComponent, set before
            -- its mesh so the cloth is created on the leader's bones, as SB sets up its slots).
            -- Never BindClothToMasterPoseComponent: that binds to the leader's own cloth, and a Poseable has none.
            if look.cloth and part.lead and clothed(mesh) then
                local target
                local made,why=pcall(function()
                    target=valid(actor:AddComponentByClass(find('/Script/Engine.SkeletalMeshComponent'),false,identity,
                        false))
                    assert(target,'a cloth part could not be added')
                    target:SetCollisionEnabled(0)
                    -- OnlyTickPoseWhenRendered: the engine's cloth tick skips the solve while the ghost is hidden, off
                    -- screen or behind a wall (up to 1 s after its last render), and resets the cloth to its bones
                    -- when it is drawn again. SB sets the same on her own ponytail during its Show sequences.
                    target.VisibilityBasedAnimTickOption=3
                    target.bLocalSpaceSimulation=true -- As hers: the cloth's inertia comes from its frame's moves.
                    local physics=part.name:find('Ponytail',1,true) and collide(target,part)
                    target:SetMasterPoseComponent(g.parts[part.lead].target,false)
                    -- The cloth is built from the collision set: marked with it when the mesh is not a mod's.
                    sentinel.call(physics and sentinel_name(path,physics) or path,function()
                        target:SetSkeletalMesh(mesh,true)
                    end)
                end)
                if made then g.cloth[#g.cloth+1]=target; return light(target) end
                if target then pcall(function() target:K2_DestroyComponent(actor) end) end
                notes[#notes+1]=string.format('%s: cloth not used (%s), drawn as a plain part',part.name,tostring(why))
            end
            local target=valid(actor:AddComponentByClass(poseable,false,identity,false)) -- The first is the root.
            assert(target,'a ghost part could not be added')
            target:SetCollisionEnabled(0)
            sentinel.call(path,function() target:SetSkeletalMesh(mesh,true) end) -- Its own materials, unless dyed below.
            return light(target)
        end
        -- One of the table's materials on a part drawn on its own mesh (a fallback's slots are another mesh's): a step
        -- each, resolved and set in the same frame, as a mesh is.
        local function dye(target,part,m)
            local material,why=fetch(m.path,counts,'/Script/Engine.MaterialInterface')
            if material and m.slot<target:GetNumMaterials() then
                sentinel.call(sentinel_name(m.path,part.path),function() target:SetMaterial(m.slot,material) end)
                g.dyed=g.dyed+1
                g.tints[part.i..':'..m.slot]={target=target,slot=m.slot,material=material,path=m.path,mesh=part.path,
                    done={}}
            else
                notes[#notes+1]=string.format('%s: slot %d material %s %s, default kept',part.name,m.slot,m.path,
                    why or 'missing')
            end
        end
        -- A part drawn (based: on its fallback's mesh, remap: a leader's bones by name).
        local function keep(part,target,mesh,based,remap)
            if part.i==0 and look.cloth then -- Her outfit's ponytail collision, from her body as drawn: its own step.
                g.collision=Puppet.collision_path(mesh:GetFullName():match('^%S+ (.+)$'))
                if g.collision then soon(function() fetch(g.collision,counts,PHYSICS_ASSET) end) end
            end
            local lead=part.lead and g.parts[part.lead]
            if lead then
                target:SetMasterPoseComponent(lead.target,false)
                target.bUseBoundsFromMasterPoseComponent=true -- No culling pops apart from its leader.
                if look.lod then target:SetForcedLOD(look.lod) end
            else
                -- LOD 0 always: no pops as the ghost walks away. A bench tier's look.lod instead: the exec
                -- (0x14492ac00) takes an argument past the mesh's LOD count as that count, its lowest LOD.
                target:SetForcedLOD(look.lod or 1)
                g.leaders=g.leaders+1
            end
            g.base=g.base+(based and 1 or 0)
            g.parts[part.i]={target=target,mesh=mesh,remap=remap,hide=''} -- Nothing hidden yet.
            g.count=g.count+1
        end
        -- A part of a mod's outfit not drawn on its own mesh: its outfit, for the notice (unless basesuit asked).
        local function missed(part)
            if part.label and not (basesuit or look.basesuit) and not g.missed[part.label] then
                g.missed[part.label]=true
                g.missed[#g.missed+1]=part.label
            end
        end
        local function left_out(part)
            assert(part.i>0,'her body could not be drawn, not even on the base suit')
            g.left_out=g.left_out+1
            missed(part)
        end
        -- A part on its fallback's mesh, for a leader with its remap; left out when that one is missing too. mesh: the
        -- fallback's, resolved in this frame already (a leader's own mesh, with other bones: not counted on the base
        -- suit).
        local function on_base(part,base,why,mesh)
            mesh=mesh or resolve(base,counts)
            if not mesh then return left_out(part) end
            local based=base~=part.path
            if based then missed(part) end
            local target=add(mesh,part,base)
            if part.lead then
                notes[#notes+1]=string.format('%s: %s %s, drawn as %s',part.name,part.path or '-',why,base)
                return keep(part,target,mesh,based)
            end
            -- Each of the fallback's bones takes her bone of the same name, else keeps its reference pose.
            local of,remap,follow={},{},0
            for k,name in ipairs(part.names) do of[name]=of[name] or k-1 end
            for j=0,target:GetNumBones()-1 do
                local k=of[word(text(target:GetBoneName(j)))]
                remap[#remap+1]=k or -1
                follow=follow+(k and 1 or 0)
            end
            notes[#notes+1]=string.format('%s: %s %s, drawn as %s (%d of %d bones follow)',part.name,part.path or '-',why,
                base,follow,#remap)
            keep(part,target,mesh,based,remap)
        end
        -- One part's step: the table's mesh, then its dyes a step each; else its fallback's (a step of its own when the
        -- table's was resolved in this one); left out with neither (its mesh's reason said), or when its leader was.
        local function dress(part)
            if part.lead and not g.parts[part.lead] then return left_out(part) end
            local base,why=fallback(part),'missing'
            if look.bare and not base then return left_out(part) end
            if (basesuit or look.basesuit) and base then
                why='replaced (basesuit)'
            elseif part.path then
                -- Resolved and added in the same frame, so a freshly loaded mesh nothing holds yet cannot be collected
                -- in between.
                local mesh,refused=fetch(part.path,counts)
                why=refused or why
                if mesh then
                    -- A mod's mesh takes hers with dyes off too: CNS puts an outfit's materials on at run time.
                    local own=look.dyes or not Capture.base_path(part.path)
                    local target=add(mesh,part,part.path)
                    if part.lead or target:GetNumBones()==part.bones then
                        if own then
                            for k,m in ipairs(part.materials) do
                                soon(function() cns_if(modded(m.path) or modded(part.path),dye,target,part,m) end,k)
                            end
                        end
                        keep(part,target,mesh)
                        g.parts[part.i].own=own
                        return
                    end
                    why=string.format('has %d bones, not %d',target:GetNumBones(),part.bones)
                    target:K2_DestroyComponent(actor) -- Never re-point it: a mesh of the same count would keep stale bones.
                    -- No fallback (a head, an accessory): drawn on this mesh after all, its bones by name.
                    if not base then return on_base(part,part.path,why,mesh) end
                end
                if base then return soon(function() on_base(part,base,why) end) end
            end
            if base then return on_base(part,base,why) end
            if part.path then notes[#notes+1]=string.format('%s: %s %s, left out',part.name,part.path,why) end
            left_out(part)
        end
        -- With the drone look off, her drone is not drawn: its free part and the parts that follow or hang on it.
        local off={}
        for _,part in ipairs(t.parts) do
            off[part.i]=part.free and not look.drone or part.lead~=nil and off[part.lead] or
                part.parent~=nil and off[part.parent] or nil
        end
        for _,part in ipairs(t.parts) do
            if not off[part.i] then
                -- The collision her cloth line names, in a step of its own before its part's.
                if look.cloth and part.cloth then
                    g.steps[#g.steps+1]=function() fetch(part.cloth,counts,PHYSICS_ASSET) end
                end
                g.steps[#g.steps+1]=function() cns_if(modded(part.path),dress,part) end -- A mod's mesh: the CNS guard.
            end
        end
        -- Doro mode: its mesh and each clip its keepers hold found or loaded in a step of its own, never with another
        -- one (while the look is on, its own Doro's keepers hold them already).
        if doro_on then
            for key,path in pairs(Doro.ASSETS) do
                g.steps[#g.steps+1]=function()
                    Doro.resolve(path,key=='mesh' and '/Script/Engine.SkeletalMesh' or nil)
                end
            end
        end
        -- Her effects: the listed systems, a step each. One failing ends the build there, without effects. Then those
        -- her fx lines name, a step each by fetch()'s rules: one missing or refused only draws nothing on its index.
        local fx_loaded,fx_why,fx_named=0,nil,0
        if look.effects then
            for _,path in ipairs(EFFECTS) do
                g.steps[#g.steps+1]=function() -- Only effect steps are left: a failure drops them all.
                    local ok,system=pcall(resolve,path,counts,NIAGARA_SYSTEM)
                    if ok then fx_loaded=fx_loaded+(system and 1 or 0) else fx_why,g.steps=system,{} end
                end
            end
            for k=#EFFECTS+1,MAX_EFFECT_ASSETS do
                local path=t.fx[k]
                if path then
                    g.steps[#g.steps+1]=function()
                        g.fx_tried[k]=true
                        local ok,system=pcall(fetch,path,counts,NIAGARA_SYSTEM)
                        fx_named=fx_named+(ok and system and 1 or 0)
                    end
                end
            end
        end
        function g.finish()
            -- The name tag, on the main mesh, so it moves, hides and goes with the ghost. A tag that fails is only left
            -- out.
            local tag_off=''
            if name_tag then
                local tag
                local made,why=pcall(function()
                    tag=U.label(actor,TAG_SIZE)
                    tag:K2_AttachToComponent(g.parts[0].target,FName('None'),KEEP_RELATIVE,KEEP_RELATIVE,KEEP_RELATIVE,
                        false)
                    tag:K2_SetRelativeLocation({X=0,Y=0,Z=TAG_HEIGHT},false,{},true)
                    tag:K2_SetText(FText(Puppet.tag_text(whose(),words().partner.partner,T.en.partner.partner)))
                end)
                if made then
                    g.tag=tag
                else
                    -- Else it reads the engine's 'Text'.
                    if tag then pcall(function() tag:K2_DestroyComponent(actor) end) end
                    tag_off='; name tag off: '..tostring(why)
                end
            end
            -- The mailbox: unattached, never moved; only the native part writes its relative fields.
            g.mailbox=valid(actor:AddComponentByClass(find('/Script/Engine.SceneComponent'),true,identity,false))
            assert(g.mailbox,'the mailbox could not be added')
            -- Her effects: the listed systems (resolved in the steps), the library that starts them, and six slot
            -- boxes beside the mailbox that only the native part writes. Anything failing leaves the ghost without
            -- effects only.
            local effects
            if look.effects then
                local made,why=pcall(function()
                    if fx_why then error(fx_why,0) end
                    g.fx_lib=find('/Script/Niagara.Default__NiagaraFunctionLibrary')
                    local slots,scene={},find('/Script/Engine.SceneComponent')
                    for n=1,6 do -- The native kEffectSlots.
                        local box=valid(actor:AddComponentByClass(scene,true,identity,false))
                        assert(box,'an effect box could not be added')
                        slots[n]={box=box}
                    end
                    g.slots,effects=slots,string.format('effects loaded %d of %d',fx_loaded,#EFFECTS)
                    if next(t.fx) then
                        local n=0
                        for _ in pairs(t.fx) do n=n+1 end
                        effects=effects..string.format(', %d of %d named by path',fx_named,n)
                    end
                end)
                if not made then effects='effects off ('..tostring(why)..')' end
            end
            -- Her drone: a box beside the mailbox for each free part drawn, which only the native part writes. Its
            -- SpotLight hangs on the FX_Lens socket, as her drone's Blueprint hangs it (CH_Drone_BP, read in the paks).
            -- A box that fails leaves the drone hidden (never placed). A light that fails leaves it unlit.
            -- shortcut: the light shows on every ghost while kMaxRemote is 7 (the spec caps it at the 8 nearest);
            -- rank by distance when zones hold more ghosts.
            for _,part in ipairs(t.parts) do
                local built=part.free and g.parts[part.i]
                if built then
                    local f={step=0}
                    local made,why=pcall(function()
                        local scene,spot=find('/Script/Engine.SceneComponent'),find('/Script/Engine.SpotLightComponent')
                        f.box=valid(actor:AddComponentByClass(scene,true,identity,false))
                        assert(f.box,'its box could not be added')
                        g.free[part.i]=f
                        f.light=valid(actor:AddComponentByClass(spot,false,identity,false))
                        assert(f.light,'its light could not be added')
                        f.light:K2_AttachToComponent(built.target,FName('FX_Lens'),KEEP_RELATIVE,KEEP_RELATIVE,
                            KEEP_RELATIVE,false)
                        f.light:SetMobility(2) -- Movable: the setters below change nothing on a static light.
                        f.light:SetCastShadows(false)
                        f.light:SetOuterConeAngle(40)
                        f.light:SetVisibility(false,false)
                    end)
                    if not made then
                        if f.light then pcall(function() f.light:K2_DestroyComponent(actor) end) end
                        f.light=nil
                        notes[#notes+1]=string.format('%s: drone %s (%s)',part.name,f.box and 'unlit' or 'not placed',
                            tostring(why))
                    end
                end
            end
            -- Doro mode: a Doro that cannot be made leaves the ghost drawn as her, said in the build line.
            if doro_on then
                local made,why=pcall(function() g.doro,g.doro_state=Doro.attach(actor,g.parts[0].target),{} end)
                if not made then
                    doro_on=false
                    notes[#notes+1]='Doro mode off ('..tostring(why)..')'
                end
            end
            -- The table now, at the last step: a part hung elsewhere meanwhile comes in the same one.
            for _,part in ipairs(remote.parts) do
                if g.parts[part.i] then
                    hang(g,part)
                    cns_run(function() tint_part(g,part); shape(g,part) end) -- The table now, as for the hanging.
                end
            end
            local lines={'display '..t.generation,'mailbox '..hex(g.mailbox)..' '..hex(g.mailbox:GetClass())}
            if g.slots then
                local boxes={}
                for n,slot in ipairs(g.slots) do boxes[n]=hex(slot.box) end
                lines[#lines+1]='effects '..table.concat(boxes,' ')
            end
            for _,part in ipairs(t.parts) do
                local f=g.free[part.i]
                if f then lines[#lines+1]=string.format('free %d %s',part.i,hex(f.box)) end
            end
            for _,part in ipairs(t.parts) do
                local built=g.parts[part.i]
                if built and not part.lead then
                    lines[#lines+1]=string.format('drive %d %s %s %s %d',part.i,hex(built.target),
                        hex(built.target:GetClass()),hex(built.mesh),built.target:GetNumBones())
                    if built.remap then lines[#lines+1]='remap '..part.i..' '..table.concat(built.remap,' ') end
                end
            end
            -- Her face and shape keys: per part drawn with morphs (never the cloth follower), each of hers named by
            -- its index on the mesh drawn, the first of a name only. A mesh that cannot say gets none.
            local cloth_of,faced={},0
            for _,c in ipairs(g.cloth) do cloth_of[c]=true end
            for _,part in ipairs(look.faces and t.parts or {}) do
                local built=g.parts[part.i]
                if built and part.morphs and not cloth_of[built.target] then
                    local read,index=pcall(function()
                        local of,n={},0
                        each(built.mesh.MorphTargets,function(_,m)
                            n=n+1
                            m=valid(m)
                            local name=m and word(text(m:GetFName()))
                            if name and of[name]==nil then of[name]=n-1 end
                        end)
                        return {of=of,n=n}
                    end)
                    if not read then
                        notes[#notes+1]=string.format('%s: morphs not drawn (%s)',part.name,tostring(index))
                    elseif index.n>MAX_MORPHS then
                        notes[#notes+1]=string.format('%s: morphs not drawn (%d on this mesh, over %d)',part.name,
                            index.n,MAX_MORPHS)
                    else
                        local map,used={},{}
                        for k,name in ipairs(part.morphs) do
                            local j=index.of[name]
                            map[k]=j and not used[j] and j or -1
                            if j then used[j]=true end
                        end
                        lines[#lines+1]=string.format('morphs %d %s %s %s',part.i,hex(built.target),hex(built.mesh),
                            table.concat(map,' '))
                        faced=faced+1
                    end
                end
            end
            local published,why=files.display(table.concat(lines,'\n')..'\n')
            g.built=true
            drop_held()
            -- Her sounds (and her effects' events): what her game names, loaded for the native part to play.
            if files.names and (look.sounds or look.effects) then
                assets=assets or Assets.new(sentinel,function(path) return files.mod_assets()[path]~=nil end)
                assets.watch(slot,files,{sound=look.sounds==true,niagara=look.effects==true,
                    cascade=look.effects==true})
            end
            if #counts.mods>0 then notes[#notes+1]='mod assets: '..table.concat(counts.mods,', ') end
            if g.missed[1] then
                notes[#notes+1]='mod parts not shown: '..table.concat(g.missed,', ')
                if mods_said~=t.generation then -- Once a generation, rebuilds included.
                    mods_said=t.generation
                    local list={n=#g.missed,names=g.missed}
                    say(T.mods(words().ghost.mods,whose(),list),T.mods(T.en.ghost.mods,whose(),list))
                end
            end
            local line=string.format('Ghost %d built: %d parts (%d leaders), %d loaded in %.0f ms, %d on the base '
                ..'suit, %d left out%s%s',
                t.generation,g.count,g.leaders,counts.loaded,counts.ms,g.base,g.left_out,
                published and '' or '; display not published: '..tostring(why),tag_off)
            local looks={}
            if look.cloth then looks[#looks+1]=string.format('cloth parts %d',#g.cloth) end
            if look.dyes then looks[#looks+1]=string.format('dyed slots %d',g.dyed) end
            if look.effects then looks[#looks+1]=effects end
            if look.drone then
                local n=0
                for _ in pairs(g.free) do n=n+1 end
                looks[#looks+1]=string.format('drone parts %d',n)
            end
            if look.faces then looks[#looks+1]=string.format('faces parts %d',faced) end
            if #looks>0 then line=line..'; look: '..table.concat(looks,', ') end
            if #notes>0 then line=line..'; '..table.concat(notes,'; ') end
            if value_note then line,value_note=line..' '..value_note,false end
            return line..string.format(' (%.0f ms in all).',(os.clock()-started)*1000)
        end
    end
    -- A failed build or ghost: her table is built again 2 s later, 3 tries in all, then not by itself (said on screen).
    -- A new table, a new EVE, coop puppet on or a rebuild tries again.
    local function retry()
        tries=tries+1
        failed=tries<3 and os.clock()+2 or math.huge
        if tries==3 then say(words().ghost.failed,T.en.ghost.failed) end
    end
    -- One frame of the build, on the game thread: build_ghost(eve) first, then a step, and finish() after the last.
    local function step(eve)
        local ok,line=pcall(function()
            if eve then return build_ghost(eve) end
            table.remove(ghost.steps,1)()
            if not ghost.steps[1] then ghost.steps=nil; return ghost.finish() end
        end)
        if ok then return line and true,line end
        if line==CNS_TRIP then return cns_tripped() end
        clear('build failed')
        retry()
        return false,'Ghost not built: '..tostring(line)
    end
    -- The same generation again: the parts hung elsewhere, shown or hidden are applied to the ghost in place.
    local function redress(old)
        local before={}
        for _,part in ipairs(old.parts) do before[part.i]=part end
        for _,part in ipairs(remote.parts) do
            local was=before[part.i]
            if ghost.parts[part.i] and (part.parent~=was.parent or part.socket~=was.socket or part.place~=was.place or
                part.shown~=was.shown) then
                hang(ghost,part)
            end
            if ghost.parts[part.i] then cns_run(function() tint_part(ghost,part); shape(ghost,part) end) end
        end
    end
    -- From main.lua every 250 ms, after link.changes(): the remote table the native part holds (generation, count of
    -- tables it wrote, source), all nil when it has none.
    function self.remote(generation,count,from)
        source=from
        if not generation then
            seen_count,unread=nil,nil
            if not remote then return end
            remote,hidden_pair,said_pair=nil,nil,nil
            local message=clear('her table is gone')
            return message and true,message
        end
        if count==seen_count then return end
        local t=parse_remote(files.remote_table())
        if not t then
            if count==unread then return end
            unread=count
            return false,'The remote table could not be read.'
        end
        seen_count=count
        if remote and t.generation==remote.generation and layout(t)==layout(remote) then
            local old=remote
            remote=t
            if not (ghost and ghost.built) then return end -- A build in progress hangs its parts from the new one.
            local ok,why=pcall(redress,old)
            if why==CNS_TRIP then return cns_tripped() end
            if not ok then retry(); return false,clear('stopped: '..tostring(why)) end
            return said_value()
        end
        remote,failed,tries,hidden_pair=t,nil,0,nil
        local g=ghost
        if g and g.built and valid(g.actor) and not g.hidden then -- On screen: kept until the new one is drawn.
            drop_held()
            held,ghost=g.actor,nil
            if assets then assets.unwatch(slot) end
            return true,string.format('Ghost %d kept on screen until %d is built (a new table).',g.generation,
                t.generation)
        end
        local message=clear('a new table')
        return message and true,message
    end
    -- During our own photo mode (main.lua, every 250 ms): ghost_off hides the ghost (photo_ghost=off), tag_off its name
    -- tag (photo_name_tag=off), until it ends; place() applies them.
    local veil_ghost,veil_tag,marked=false,false,false
    function self.photo(ghost_off,tag_off) veil_ghost,veil_tag=ghost_off,tag_off end
    -- The UI marker carries her name (main.lua, every 250 ms: partner_bar on and the UI's root up): the tag hides, and
    -- is the fallback again once it goes (UI-DESIGN D-UI5). place() applies it.
    function self.marker(on) marked=on==true end
    -- collide=on (main.lua, every 250 ms): the solid partner's capsule, built the first time the ghost shows with it on
    -- and closed while it is off. eve_now: your EVE, as tick() found her this frame.
    local collide,eve_now=false,nil
    function self.collide(on) collide=on==true end
    -- Where the UI marker goes: 2.2 m over her feet, and her feet, both as placed at her last pose; nil while the ghost
    -- is hidden or not built.
    function self.anchor()
        local g=ghost
        if wanted and g and g.built and not g.hidden and g.feet then
            return {X=g.feet.X,Y=g.feet.Y,Z=g.feet.Z+ABOVE},g.feet
        end
    end
    -- Her map's package path, from her table; nil without one.
    function self.her_map() return remote and remote.map end
    -- Doro mode on or off (coop race look), kept across rebuilds and new tables; log takes its [DR] lines. Returns
    -- false, why when the Doro could not be made: the ghost is then drawn as her.
    function self.doro(on,log)
        on=on==true
        doro_log=log or doro_log
        if on==doro_on then return end
        doro_on=on
        local g=ghost
        if not (g and g.built) then return end
        local ok,why=pcall(doro_dress,g)
        if ok then return end
        doro_on=false
        pcall(doro_dress,g)
        return false,'Doro mode off on the ghost: '..tostring(why)
    end
    -- The race's results on her Doro: 'win' or 'lose' while she stands (Pick.pick), nil for none.
    function self.emote(e) doro_emote=e end
    -- While a race drives: its top speed, so her Doro dashes, plays and leans by it as yours does; nil after.
    function self.drive(top) doro_top=top end
    function self.active() return wanted end
    -- The main mesh while the ghost shows (the bench counts it drawn and asks it whether it was rendered); nil while it
    -- is hidden or not built.
    function self.body()
        local g=ghost
        if wanted and g and g.built and not g.hidden then return g.parts[0].target end
    end
    function self.toggle()
        sweep()
        if wanted then
            wanted=false
            -- tick() stops looking for a new EVE while off: the assets found go too.
            for k,v in pairs(cache) do if v then cache[k]=nil end end
            return true,clear('coop puppet') or 'Ghost off.'
        end
        wanted,failed,tries=true,nil,0 -- A table whose build failed is tried again.
        return true,(swept and swept..' ' or '')..'Ghost on: her capture goes to the native part, and a ghost is drawn '
            ..'once a table comes back (a linked friend\'s; coop loopback 0 0 0 shows yours, coop replay a recording); '
            ..'coop puppet again ends it.'
    end
    -- The ghost removed to be built again at once (a failed table too): what it is drawn with changed.
    function self.rebuild(why)
        failed,tries=nil,0
        return clear(why)
    end
    -- Every part on the base suit where it has one (body and hair), or each on its own mesh again: rebuilt at once.
    function self.basesuit()
        basesuit=not basesuit
        self.rebuild('basesuit')
        return true,basesuit and 'Base suit on: the body and hair are drawn on the base suit, driven by bone name.'
            or 'Base suit off: each part on its own mesh again.'
    end
    -- coop cns: the CNS part on or off (and why), and the assets the crash sentinel set aside. reset: the list emptied
    -- and the CNS part on again, the ghost built again at once.
    function self.cns(arg,extra)
        if extra~=nil or arg~=nil and arg~='reset' then return false,'Use: coop cns [reset]' end
        if arg=='reset' then
            local n=sentinel.reset()
            cns_off=nil
            self.rebuild('coop cns reset')
            return true,string.format('CNS reset: %d set-aside asset%s cleared, the CNS part is on; the ghost is built '
                ..'again.',n,n==1 and '' or 's')
        end
        local names={}
        for _,a in ipairs(sentinel.list()) do names[#names+1]=a.path..' ('..a.outfit..')' end
        return true,'CNS part '..(cns_off and 'off ('..cns_off..')' or 'on')..'; set aside after a crash: '
            ..(names[1] and table.concat(names,', ') or 'none')..' (coop cns reset clears both).'
    end
    -- Ghost parts in the world that are not this Lua load's ghost (one the game restored would show here).
    local function strays()
        local count,ours=0,ghost and valid(ghost.actor) and address(ghost.actor)
        each(FindAllOf and FindAllOf('PoseableMeshComponent') or {},function(_,component)
            local owner=valid(component) and valid(component:GetOwner())
            if owner and address(owner)~=ours then count=count+1 end
        end)
        return count
    end
    function self.status()
        local stray=strays()
        local tail=stray>0 and string.format(' stray_parts=%d',stray) or ''
        if not wanted then return 'ghost=off'..tail end
        if ghost and ghost.built then
            -- collide=: off or on, then the capsule closed or solid and its changes counted by what made them.
            local s,solid=ghost.capsule,' collide='..(collide and 'on' or 'off')
            if s==false then
                solid=' collide=failed'
            elseif s then
                local changes={}
                for _,key in ipairs(CHANGES) do
                    if s.changes[key] then changes[#changes+1]=key..':'..s.changes[key] end
                end
                solid=string.format('%s solid=%d changes=%s',solid,s.on and 1 or 0,
                    #changes>0 and table.concat(changes,',') or 'none')
            end
            return string.format('ghost=on parts=%d leaders=%d basesuit=%d left_out=%d table=%d source=%s%s',
                ghost.count,ghost.leaders,basesuit and 1 or 0,ghost.left_out,ghost.generation,tostring(source),
                solid)..tail
        end
        return (hidden_pair and 'ghost=hidden map' or 'ghost=waiting')..tail
    end
    -- One field that fails says why in place ('?(...)'), without the error's file and line (in the game a path that
    -- alone fills the 60 characters): the rest of the line still prints.
    local function try(f)
        local ok,v=pcall(f)
        return ok and v or '?('..tostring(v):gsub('^.-:%d+: ',''):sub(1,60)..')'
    end
    -- The solid partner's capsule on the ghost (collide=on): your EVE's capsule's size, as high above the ghost's feet
    -- as hers is above her own, hung on its main mesh and upright whatever the mesh's tilt. Of her capsule's object
    -- type and blocking that type alone (WorldDynamic, which her capsule blocks, if hers does not block its own type),
    -- so monsters, NPCs, the camera and every trace pass through it; no overlap events; never a step. Closed (no
    -- collision) until place() finds it may block, and the ghost's only collision: its parts have none, its tag and
    -- any effect started on it get none. A failure while it is set up removes it. Returns the line for the log: her
    -- capsule as read, the camera boom's probe channel, and the ghost's other parts with collision on (0 expected).
    local function solid_body(g,eve)
        local cap=eve.CapsuleComponent
        local channel=cap:GetCollisionObjectType()
        local response=cap:GetCollisionResponseToChannel(channel)
        local ours=response==2 and channel or 1 -- ECR_Block; else ECC_WorldDynamic.
        local up=-value_of(eve.Mesh.RelativeLocation).Z
        local radius,half=cap:GetUnscaledCapsuleRadius(),cap:GetUnscaledCapsuleHalfHeight()
        local c=valid(g.actor:AddComponentByClass(find('/Script/Engine.CapsuleComponent'),false,
            find('/Script/Engine.Default__KismetMathLibrary'):MakeTransform({X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},
            {X=1,Y=1,Z=1}),false)) -- On the root, its main mesh.
        assert(c,'the capsule could not be added')
        c:SetCollisionEnabled(0) -- First: whatever fails next, it never blocks.
        local made,why=pcall(function()
            c:K2_SetRelativeLocation({X=0,Y=0,Z=up},false,{},true)
            c:SetAbsolute(false,true,false)
            c:SetCapsuleSize(radius,half,false)
            c:SetGenerateOverlapEvents(false)
            c:SetCollisionObjectType(ours)
            c:SetCollisionResponseToAllChannels(0) -- ECR_Ignore
            c:SetCollisionResponseToChannel(channel,2)
            c.CanCharacterStepUpOn=0 -- ECB_No
            if g.tag then g.tag:SetCollisionEnabled(0) end
            g.actor:SetActorEnableCollision(true,false)
        end)
        if not made then
            pcall(function() c:K2_DestroyComponent(g.actor) end)
            error(why,0)
        end
        g.capsule={c=c,up=up,r=2*radius,hh=2*half,k={},on=false,changes={}}
        local probe=try(function()
            return valid(eve:GetComponentByClass(find('/Script/Engine.SpringArmComponent'))).ProbeChannel
        end)
        local others=try(function()
            local n=0
            each(g.actor:K2_GetComponentsByClass(find('/Script/Engine.PrimitiveComponent')),function(_,p)
                p=valid(p)
                if p and address(p)~=address(c) and p:K2_IsCollisionEnabled() then n=n+1 end
            end)
            return n
        end)
        return string.format('Solid partner built: her capsule type %s response %s, radius %g, half height %g, %g cm '
            ..'above her feet; ours type %s; camera probe channel %s; other parts with collision %s.',tostring(channel),
            tostring(response),radius,half,up,tostring(ours),tostring(probe),tostring(others))
    end
    -- One frame of the solid partner, after the ghost was placed: its capsule built the first time it shows with
    -- collide on, then Puppet.solid on where both stand now, and the capsule closed or made solid on a change only.
    -- The start of a contact (within 5 cm, again once more than 20 cm apart) gives one line: her speed across,
    -- GetMaxSpeed(), her MovementMode and her move's root motion data, to tell a dodge from a run.
    local function solidity(g)
        local eve=valid(eve_now)
        local line
        if not g.capsule then
            if g.hidden or not eve then return nil end
            line=solid_body(g,eve)
        end
        local s=g.capsule
        local i,touch={on=collide,shown=not g.hidden and eve~=nil,now=os.clock()},false
        if i.on and i.shown then
            local at,f=value_of(eve:K2_GetActorLocation()),g.feet
            i.h,i.v,i.r,i.hh=math.sqrt((at.X-f.X)^2+(at.Y-f.Y)^2),math.abs(at.Z-f.Z-s.up),s.r,s.hh
            i.mode=eve.CharacterMovement.MovementMode
            local m=source=='peer' and files.mate and files.mate()
            i.down=source=='peer' and (not m or down(m))
            if i.h<s.r+TOUCH then
                touch,s.touching=not s.touching,true
            elseif i.h>s.r+LEAVE then
                s.touching=nil
            end
        else
            s.touching=nil
        end
        local on,rule=Puppet.solid(s.k,i)
        if on~=s.on then
            s.c:SetCollisionEnabled(on and 1 or 0) -- QueryOnly: her movement's sweeps are queries.
            s.on=on
            local key=on and 'solid' or rule
            s.changes[key]=(s.changes[key] or 0)+1
        end
        if touch then
            local read,contact=pcall(function()
                local cmc=eve.CharacterMovement
                local v,data=value_of(cmc.Velocity),valid(cmc.RootMotionData.pRootMotionData)
                return string.format('Solid partner contact: speed=%.0f max=%.0f mode=%s root_motion=%s solid=%d',
                    math.sqrt(v.X^2+v.Y^2),cmc:GetMaxSpeed(),tostring(i.mode),data and text(data:GetFName()) or 'none',
                    on and 1 or 0)
            end)
            contact=read and contact or 'Solid partner contact: not read ('..tostring(contact)..')'
            line=line and line..' '..contact or contact
        end
        return line
    end
    -- The first system her fx lines name that this ghost has not tried, looked up or loaded by fetch()'s rules (a step
    -- of the build, or one a tick after it: never in start()). Returns why the first one missing or refused on this
    -- ghost was, once; a miss draws nothing on that index.
    local function load_named(g)
        for k=#EFFECTS+1,MAX_EFFECT_ASSETS do
            local path=remote and remote.fx[k]
            if path and not g.fx_tried[k] then
                g.fx_tried[k]=true
                local system,why=fetch(path,{loaded=0,ms=0,mods={}},NIAGARA_SYSTEM)
                if system or g.fx_load_said then return end
                g.fx_load_said=true
                return string.format('%s (%s)',path,why or 'missing')
            end
        end
    end
    -- A slot's effect started on its part, or why not (nil when started, or not yet loaded).
    local function start(g,slot,asset,part,at,rotation)
        local now=os.clock()
        while g.fx_starts[1] and now-g.fx_starts[1]>=1 do table.remove(g.fx_starts,1) end
        local built=g.parts[part]
        local path=EFFECTS[asset] or remote and remote.fx[asset]
        if not path then return string.format('asset %g is not in the list',asset) end
        if not built then return string.format('part %g is not drawn',part) end
        if not EFFECTS[asset] and not g.fx_tried[asset] then return end -- Named since: loaded by a tick, never here.
        if #g.fx_starts>=MAX_STARTS then return 'over '..MAX_STARTS..' a second' end
        -- Cached, checked to be still itself. A named one collected since its load (nothing of this game holds it) is
        -- loaded again by load_named at the next tick, never here.
        local system,why
        if EFFECTS[asset] then
            system=resolve(path,{loaded=0,ms=0},NIAGARA_SYSTEM)
        else
            system,why=fetch(path,{loaded=0,ms=0,mods={}},NIAGARA_SYSTEM,true)
            if why=='not loaded' then g.fx_tried[asset]=nil; return end
        end
        if not system then return string.format('spawn failed: asset %g is missing',asset) end
        g.fx_starts[#g.fx_starts+1]=now
        slot.fx=valid(sentinel.call(path,function() -- A mod's system: its spawn under the marker too.
            return g.fx_lib:SpawnSystemAttached(system,built.target,FName('None'),at,rotation,
                0 --[[KeepRelativeOffset]],true,true,0 --[[no pooling]],true)
        end))
        if not slot.fx then return 'spawn failed: nothing spawned' end
        if g.capsule then slot.fx:SetCollisionEnabled(0) end -- The capsule stays the ghost's only collision.
    end
    -- Each slot as the native part wrote its box (scale: asset + 1, part + 1, serial + 1; location and rotation
    -- relative to the part): a new key stops the slot's instance and starts the new one; the same key moves the one
    -- playing, so an effect hung on a socket (a kick trail) follows. Returns why the first refused one was.
    local function show_effects(g)
        local refused
        for _,slot in ipairs(g.slots) do
            local s=value_of(slot.box.RelativeScale3D)
            local asset,part=s.X-1,s.Y-1
            local key=string.format('%g:%g:%g',asset,part,s.Z-1)
            local l,r=value_of(slot.box.RelativeLocation),value_of(slot.box.RelativeRotation)
            local at,rotation={X=l.X,Y=l.Y,Z=l.Z},{Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
            local playing=valid(slot.fx)
            if key==slot.key then
                if playing then playing:K2_SetRelativeLocationAndRotation(at,rotation,false,{},true) end
            else
                slot.key,slot.fx=key,nil
                if playing then playing:Deactivate() end
                if asset~=0 then local why=start(g,slot,asset,part,at,rotation); refused=refused or why end
            end
        end
        return refused
    end
    -- Her drone at each pose, as the native part wrote each free part's box: location and rotation relative to part 0,
    -- scale (shown + 1, light step + 1, 1). Its light takes step x 4 as its intensity.
    local function place_free(g)
        for i,f in pairs(g.free) do
            local s=value_of(f.box.RelativeScale3D)
            local on,step=s.X>1.5,math.floor(s.Y+0.5)-1
            if on then
                local l,r=value_of(f.box.RelativeLocation),value_of(f.box.RelativeRotation)
                g.parts[i].target:K2_SetRelativeLocationAndRotation({X=l.X,Y=l.Y,Z=l.Z},
                    {Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},false,{},true)
            end
            if f.light and step~=f.step then f.light:SetIntensity(step*4) end
            if on~=f.on or step~=f.step then
                f.on,f.step=on,step
                show_free(g,remote.parts[i+1])
            end
        end
    end
    -- Doro mode, at each pose: her speed and vertical speed from her feet over at least 50 ms (os.clock may step by
    -- whole ms), the same mapping as your own Doro's but with no sprint or falling flag; a teleport starts it again
    -- from standing. While a race drives, its lean and landing pitch from her yaw and feet, as a turn of the Doro on
    -- her main mesh. Her speed is logged once a second.
    local function feed(g,jump)
        local now,f,from=os.clock(),g.feet,g.doro_from
        local drive=doro_top and {top=doro_top,yaw=g.yaw or 0}
        local c,speed
        if jump or not from then
            g.doro_state,g.doro_from={},{X=f.X,Y=f.Y,Z=f.Z,at=now}
            c=Pick.pick(g.doro_state,{speed=0,vz=0,emote=doro_emote,now=now,drive=drive})
        else
            local dt=now-from.at
            if dt<0.05 then return end
            speed=math.sqrt((f.X-from.X)^2+(f.Y-from.Y)^2)/dt
            g.doro_from={X=f.X,Y=f.Y,Z=f.Z,at=now}
            c=Pick.pick(g.doro_state,{speed=speed,vz=(f.Z-from.Z)/dt,emote=doro_emote,now=now,drive=drive})
        end
        Doro.apply(g.doro,c)
        if c.tilt or g.doro_tilted then
            g.doro.mesh:K2_SetRelativeRotation(Pick.tilted({Pitch=0,Yaw=0,Roll=0},c.tilt),false,{},false)
            g.doro_tilted=c.tilt~=nil
        end
        if speed and doro_log and now>=(g.doro_said or 0) then
            g.doro_said=now+1
            doro_log(string.format('ghost doro speed=%.0f',speed))
        end
    end
    -- After the native tick of the same frame: a new stamp in the mailbox is a pose just written, so the root takes its
    -- transform (2 m to the side in loopback) and the ghost shows; a second without one hides it (a stalled stream, or
    -- the native part refusing to draw), so it never stands frozen. The name tag turns to the camera at each new pose.
    -- Each time it shows, its cloth starts again from the pose it shows in, never stretched from where it was. While it
    -- shows, the root moves without the teleport flag: the flag reaches a cloth part through the attachment and clears
    -- its inertia, so the strands would hang and never trail. Hidden, or a step over TELEPORT, it teleports. A new
    -- effects stamp in the mailbox is a slot box just written: only then are the boxes read. Our photo mode's veils
    -- (self.photo) keep the ghost or its tag out of the shot, as her stay in a solo area keeps the ghost out.
    function self.place()
        local g=ghost
        if not (wanted and g and g.built) then return end
        local said={} -- What stopped on this ghost (its cloth, its tag turning, its effects): each is said once.
        local ok,why=pcall(function()
            local box=g.mailbox
            local s=value_of(box.RelativeScale3D)
            local stamp=s.Z
            local veiled=veil_tag or marked
            if g.tag and (g.tag_veiled==true)~=veiled then
                g.tag:SetVisibility(not veiled,false)
                g.tag_veiled=veiled
            end
            local unseen=veil_ghost or alone()
            if unseen and not g.hidden then
                g.actor:SetActorHiddenInGame(true)
                g.hidden=true
            end
            if stamp>1 and stamp~=g.stamp then
                g.stamp,g.stamp_at=stamp,os.clock()
                local at,rotation=value_of(box.RelativeLocation),value_of(box.RelativeRotation)
                g.seen={x=at.X,y=at.Y,z=at.Z,yaw=rotation.Yaw,at=os.clock()} -- For coop where: hers, before any offset.
                local x,y=at.X,at.Y
                if source=='loopback' then -- Her right: Unreal is left-handed.
                    if g.hidden or not g.side then g.side=math.rad(rotation.Yaw+capture.yaw_delta()) end
                    x,y=x-math.sin(g.side)*RIGHT,y+math.cos(g.side)*RIGHT
                end
                -- ponytail: one distance threshold, add a rotation threshold if a snap turn throws the tail.
                local f=g.feet
                local jump=g.hidden or not f or (x-f.X)^2+(y-f.Y)^2+(at.Z-f.Z)^2>TELEPORT^2
                g.parts[0].target:K2_SetWorldLocationAndRotation({X=x,Y=y,Z=at.Z},
                    {Pitch=rotation.Pitch,Yaw=rotation.Yaw,Roll=rotation.Roll},false,{},jump)
                g.feet,g.yaw={X=x,Y=y,Z=at.Z},rotation.Yaw
                if g.doro then -- Its own pcall: a failure ends Doro mode (the ghost drawn as her), never the ghost.
                    local fed,doro_why=pcall(feed,g,jump)
                    if not fed then
                        doro_on=false
                        pcall(doro_dress,g)
                        said[#said+1]='Doro mode off on the ghost: '..tostring(doro_why)
                    end
                end
                if g.hidden and not unseen then
                    g.actor:SetActorHiddenInGame(false)
                    g.hidden=false
                    local reset,reset_why=pcall(function()
                        for _,part in ipairs(g.cloth) do part:ForceClothNextUpdateTeleportAndReset() end
                    end)
                    if not reset then -- Its cloth still simulates (only a rebuild removes it): said as it is.
                        g.cloth={}
                        said[#said+1]='Cloth reset failed: '..tostring(reset_why)..'; this ghost\'s cloth still '
                            ..'simulates but is never reset again (coop look cloth off removes it)'
                    end
                end
                if next(g.free) then -- Its own pcall: a failure hides her drone on this ghost, never stops the ghost.
                    local placed,free_why=pcall(place_free,g)
                    if not placed then
                        for i,f in pairs(g.free) do
                            pcall(function() g.parts[i].target:SetVisibility(false,false) end)
                            if f.light then pcall(function() f.light:SetVisibility(false,false) end) end
                        end
                        g.free={}
                        said[#said+1]='Drone off on this ghost: '..tostring(free_why)
                    end
                end
                if g.tag and not g.tag_fixed then -- Its own pcall: a failure stops the turning only, for this ghost.
                    local turned,tag_why=pcall(function()
                        local camera=value_of(UE.GetPlayerController().PlayerCameraManager:GetCameraLocation())
                        g.tag:K2_SetWorldRotation({Pitch=0,Yaw=U.yaw_to({X=x,Y=y},camera),Roll=0},false,{},true)
                    end)
                    if not turned then
                        g.tag_fixed=true -- g.tag kept: the veils and the capsule still reach it.
                        said[#said+1]='Name tag no longer turned to the camera: '..tostring(tag_why)
                    end
                end
            elseif not g.hidden and os.clock()-g.stamp_at>=1 then
                g.actor:SetActorHiddenInGame(true)
                g.hidden=true
            end
            if g.slots and s.X~=g.fx_stamp then
                g.fx_stamp=s.X
                local shown,fx_why=pcall(show_effects,g) -- Its own pcall: a failure stops effects, never the ghost.
                if not shown then
                    for _,slot in ipairs(g.slots) do -- None left looping.
                        pcall(function() local fx=valid(slot.fx); if fx then fx:Deactivate() end end)
                    end
                    g.slots=nil
                    said[#said+1]='Effects off on this ghost: '..tostring(fx_why)
                elseif fx_why and not g.fx_said then
                    g.fx_said=true
                    said[#said+1]='Effect not shown: '..fx_why
                end
            end
        end)
        if not ok then retry(); return false,clear('stopped: '..tostring(why)) end
        -- The solid partner, in its own pcall: a failure leaves this ghost without it (closed), never stops the ghost.
        local line
        if g.capsule~=false and (collide or g.capsule) then
            local ran,result=pcall(solidity,g)
            if ran then
                line=result
            else
                if g.capsule then pcall(function() g.capsule.c:SetCollisionEnabled(0) end) end
                g.capsule=false
                said[#said+1]='Solid partner off on this ghost: '..tostring(result)
            end
        end
        if #said>0 then return false,table.concat(said,' ') end
        if line then return true,line end
    end
    local her=U.her
    self.world,self.me=Where.world,Where.me
    local CAMPS={'Env_VendingMachine_C','Env_VendingMachine_Simple_C','Env_Camp_TeleportMachine_C',
        'Env_Camp_TeleportMachine_Tetrapod_C'} -- Leaf classes: exact whether FindAllOf returns subclasses or not.
    local function xyz(v) return string.format('%.1f,%.1f,%.1f',v.X,v.Y,v.Z) end
    local metres=U.metres
    -- The nearest valid object of these classes to at: '<id>:<class>@x,y,z <unit>=<metres>', or 'none'.
    local function nearest(classes,at,id,unit)
        local best,line=nil,'none'
        for _,class in ipairs(classes) do
            each(FindAllOf(class) or {},function(_,a)
                a=valid(a)
                if not a then return end
                local p=value_of(a:K2_GetActorLocation())
                local d=metres(p,at)
                if not best or d<best then best,line=d,string.format('%s:%s@%s %s=%.1f',id(a),class,xyz(p),unit,d) end
            end)
        end
        return line
    end
    -- coop where: one line to compare between the two PCs (camps and spawn points are placed in the levels, so their
    -- ids and positions match on both; a map can stream every camp out, Spire IV does, while its spawn points stay
    -- loaded). FindAllOf walks every object: on demand only, never per tick. Needs neither a link nor a ghost.
    function self.where()
        local eve=her(valid(UE.GetPlayer()))
        if not eve then return false,'no EVE in the world' end
        local at,map=value_of(eve:K2_GetActorLocation()),U.map_of(eve)
        -- The mailbox holds her main mesh's transform, not her actor's: yaw= is the mesh's too, comparable with ghost_yaw=
        -- (her actor's differs by capture's yaw_delta).
        local body=valid(eve.Mesh)
        local mesh=value_of(body:K2_GetComponentLocation())
        local camp=try(function() return nearest(CAMPS,at,function(a) return text(a.EnvActorName) end,'camp_m') end)
        local spawn=try(function()
            return nearest({'SBSpawnPoint'},at,function(a) return text(a.SpawnPointName) end,'spawn_m')
        end)
        local origin=try(function()
            local o=value_of(find('/Script/Engine.Default__GameplayStatics'):GetWorldOriginLocation(eve))
            return string.format('%d,%d,%d',o.X,o.Y,o.Z)
        end)
        local flags=try(function()
            local ws=eve:GetWorld():K2_GetWorldSettings()
            return 'composition='..tostring(ws.bEnableWorldComposition)
                ..' rebasing='..tostring(ws.bEnableWorldOriginRebasing)
        end)
        local s=ghost and ghost.seen
        local other=s and string.format('%s@%.1f,%.1f,%.1f ghost_yaw=%.1f ghost_m=%.2f ghost_age=%.1f',tostring(source),
            s.x,s.y,s.z,s.yaw,metres({X=s.x,Y=s.y,Z=s.z},mesh),os.clock()-s.at)
            or remote and (remote.map==map and 'waiting' or 'elsewhere:'..remote.map) or 'none'
        return true,string.format('where map=%s eve=%s yaw=%.1f mesh=%s camp=%s spawn=%s origin=%s %s ghost=%s',map,
            xyz(at),value_of(body:K2_GetComponentRotation()).Yaw,xyz(mesh),camp,spawn,origin,flags,other)
    end
    -- coop near [metres]: the zone objects the game holds within that range of EVE (8 m by default), nearest first,
    -- at most 30, each '<row>:<class>@x,y,z m=<metres> state=<tag> hidden=<bool> collide=<bool>' (<row> the
    -- ZoneEnvSpawnTable row, or for a breakable its ZoneEventActorTableAlias). A test tool for the Matrix XIII map
    -- checks: what spawned and where, against what the cooked map holds. FindAllOf walks every object: on demand only.
    local NEAR={'Env_MatrixXIII_DoorSwitch_01_C','Env_CardControl_Switch_Wireless_C','Env_CardControl_Switch2_C',
        'BP_Env_LiftController_C','BP_Env_SupplyBox01_C','BP_Env_Empty_Arrow_C','SBZoneEnvActor','Env_Camp_Base_C',
        'Env_Camp_Chair_C','Env_Camp_SkillMachine_C','Env_Camp_Storage_C','Env_Camp_Turntable_C',
        'BP_Destruction_Box_01_C','BP_Destruction_Box_02_C','BP_Barrel_01_Child_C'}
    function self.near(range,extra)
        local m=range==nil and 8 or tonumber(range)
        if extra~=nil or not m or m<=0 or m>100 then return false,'Use: coop near [1-100 metres]' end
        local eve=her(valid(UE.GetPlayer()))
        if not eve then return false,'no EVE in the world' end
        local at=value_of(eve:K2_GetActorLocation())
        local seen,found={},{}
        for _,list in ipairs({NEAR,CAMPS}) do
            for _,class in ipairs(list) do
                each(FindAllOf(class) or {},function(_,a)
                    a=valid(a)
                    local key=a and address(a)
                    if not a or seen[key] then return end -- SBZoneEnvActor may also return the classes above.
                    seen[key]=true
                    local p=value_of(a:K2_GetActorLocation())
                    local d=metres(p,at)
                    if d>m then return end
                    local row=try(function()
                        local r=text(a.EnvSpawnAlias)
                        return r~='None' and r~='' and r or text(a.ZoneEventActorTableAlias)
                    end)
                    local state=try(function() return text(a.StateTagName) end)
                    local hidden=try(function() return tostring(a.bHidden) end)
                    local collide=try(function() return tostring(a:GetActorEnableCollision()) end)
                    found[#found+1]={d=d,line=string.format('%s:%s@%s m=%.1f state=%s hidden=%s collide=%s',row,class,
                        xyz(p),d,state,hidden,collide)}
                end)
            end
        end
        table.sort(found,function(x,y) return x.d<y.d end)
        local lines={}
        for i=1,math.min(#found,30) do lines[i]=found[i].line end
        return true,string.format('near %g m of %s: %d (%s)',m,xyz(at),#found,
            #lines>0 and table.concat(lines,' | ') or 'none')
    end
    -- Once per game-thread tick: nothing while the ghost is off. A level change removes the ghost; it is built again
    -- (or for a new table) once EVE has been in the world 2 s and she is on the table's map.
    local function tick_ghost()
        sweep()
        if not wanted then return end
        local eve=her(valid(UE.GetPlayer()))
        eve_now=eve
        local at=eve and address(eve) or nil
        if at~=her_at then -- A new EVE (travel, a load) or none: the ghost goes, a failed table is tried again.
            her_at,back_since,failed,tries=at,nil,nil,0
            if ghost then clear('level changed') end
            -- The old world's assets may be freed: never read again, not even by IsValid. Misses stay (a missing DLC).
            for k,v in pairs(cache) do if v then cache[k]=nil end end
        elseif ghost and not valid(ghost.actor) then
            clear('level changed')
            back_since=nil
        end
        if not alone() then solo_said=nil
        elseif not solo_said then -- place() hides her ghost: said once a stay.
            solo_said=true
            return true,'Ghost hidden: she is in a solo area.'
        end
        if ghost and ghost.steps then return step() end
        if ghost and ghost.slots then -- A system an fx line named since the build: one a tick.
            local named,why=pcall(load_named,ghost)
            if not named or why then return false,'Effect named by path not loaded: '..tostring(why) end
        end
        if ghost then
            local ok,a,b=pcall(cns_run,texture_step,ghost) -- All of it CNS: values.
            if ok then return a,b end
            if a==CNS_TRIP then return cns_tripped() end
            error(a,0)
        end
        if not remote then return end
        if not eve then back_since=nil; return end
        back_since=back_since or os.clock()
        if os.clock()-back_since<2 or os.clock()<(failed or 0) then return end
        -- Read each time, never kept by EVE's address: after travel her new EVE can stand where the freed one was.
        local map=U.map_of(eve)
        if remote.map~=map then
            local pair=remote.map..' '..map
            if pair==hidden_pair then return end
            hidden_pair=pair
            -- A friend away is said on screen too, by the maps' last segments ('b07').
            if source=='peer' and pair~=said_pair then
                said_pair=pair
                local hers,ours=remote.map:match('[^/]*$'),map:match('[^/]*$')
                local function away(w) return w.ghost.away:format(whose(),hers,ours) end
                say(away(words()),away(T.en))
            end
            return true,string.format('Ghost hidden: she is on %s, you are on %s.',remote.map,map)
        end
        hidden_pair,said_pair=nil,nil
        return step(eve)
    end
    -- Each frame: the assets loader's turn (every ghost calls it, its clock paces it), then the ghost's. A failed load
    -- is said when the ghost has nothing to say.
    function self.tick()
        local note=assets and assets.tick()
        local ok,message=tick_ghost()
        if message==nil and note then return true,note end
        return ok,message
    end
    return self
end
return Puppet
