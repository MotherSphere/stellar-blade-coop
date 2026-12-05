-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop nightop (online/modes/nightop/run.lua) over strict fakes of the game: an object raises on a member it does not
-- declare and every method call is recorded; a freed body raises and records a violation on any touch, and so does a
-- body read while the game is paused (the IsValid crash and the pause rule). Covered: each start refusal with no spawn;
-- the census line and its wave bodies; the run byte; the spawn choke point; a whole run from countdown to success
-- (spawn arguments, one spawn a tick, the finds, aggro, the heals, the kill lines, the score and its time bonus, the
-- result and idle); the live-list guard (a freed body, a pause, a reused body, a killed body never read again); the
-- death signals (not standing, hidden, killed after down); a missing body; the default controller; the stuck rule and
-- its two moves; noaggro and nomove; time up; every abort (stop, coop off, map change, EVE gone, 80 m, slot, link,
-- death screen) with no body read in that tick; a Lua error in a tick. Also: the probe rule's row and a Steam link not
-- ready refuse; a signed key read in the census; aggro after a new controller; a body near EVE far from the start is
-- not moved; a refused teleport; a load (slot=none) and a new world on the same map; a death screen first found
-- playing; an error in the result's 10 s. Challenges (coop challenge): Target Practice to a success and its best kept
-- in coop-records.txt, a Skull Squad wave that waits for the clear, the list, the stops and refusals, ends that write
-- nothing. The HUD on a fake kit: the card and the result panel at the top centre; the countdown, the wave, the
-- next wave's countdown, the time left and the score in the game's language; hidden while paused; the result panel
-- with the game's own heading when it can be read (none with ui_language=english), shown for 10 s of ticks it can be
-- seen, after a respawn or a load too; notices at the start, each wave, each clear and the end with the kit off; a HUD
-- error turns it to notices. The card while the cap holds a wave past its time; the game's text only once its table is
-- loaded and its id a name; a success's panel and its single notice; a result the panel still holds goes to the notices
-- when the kit turns off or the HUD fails, and a new run drops it. Two players, each game in its own fake world with
-- the night line relayed between them: the ask, her answer and both countdowns; the same keys on the same spots; one
-- score from kills in either world; a wave that waits for both; a lost line repaired by the next; each end on both
-- screens with its words (a death on either side, a stop, a travel, a lost link, a game that stops ticking); each of
-- her refusals in order, a run byte she found taken skipped, no answer in 5 s; the line on change and once a second;
-- a status not read for a tick ends nothing; her stop during her ask ends his countdown; a success with the same time
-- and score on both, her clock moved by her round trip, and each clear and heal on both. Shared waves: his line names
-- the keys he tracks and has not done; she leaves the aggro and stuck moves of those to the pilot only while her fight
-- line is on as the guest and the pilot draws a copy, one line a key, and keeps them for a key he lacks; a key he
-- kills or writes off goes back to her stuck rule, so a copy stuck in both worlds still closes the wave; a death in
-- both worlds at once scores once, a key killed in her world alone scores once however many lines carry it, a copy
-- alive in her world keeps the wave open, and no other field of her line moves the score. Points: coop nightop shop and
-- buy reach the shop (a buy refused during a run, sold in the result's 10 s); a solo success and a time up credit the
-- final score to the wallet of this SteamID and slot, capped, an abort or a death none, a success with every monster
-- missing its kills only (no time bonus); for two players, each game credits its own wallet after a success with a
-- notice, none after her death, and none for her run when no line of his countdown reached her; a credit refused or
-- raising is a notice, and his end line still goes. The panel's fifth row,
-- Best. A challenge's HUD: its name as the card's title, the record line after a success that wrote its best, its stop
-- line, Night Operation's own best, and with the kit off its notices with its name, then the record line after the end
-- notice. The Shooting Range's board beside the card: made once, its score set on a change, hidden while paused, after
-- the result, with the kit off, at coop off and after a HUD error, and never for another challenge.
-- Levels: the start's words; a hard run solo, each extra monster spawned, found, sent at EVE and scored like the
-- others, its result, state and points at 150 %; for two players, the host's level on his line, in her run, on both
-- sides' spots and wallets, in her notice of his start and in her card's title (not in his). The Shooting Range for two: the host's ask, his line's range word, her run's waves and
-- notices, the same dummies on the same spots, one score, no points, no best written and each panel's Best row read
-- from its own PC's records; a host ask that names a solo
-- challenge (targets, swarm) refused, with no join.
-- The co-op down and revive, with each side's life read and revive=on: a death is a down on both lines and both cards
-- (the cut mode's words, the game's when its table reads, its English with ui_language=english), with each side's
-- notice; the friend's interact key held next to the ghost fills the revive in 3 s (key alone, near alone, too high, a
-- release: none), and her game asks once; up again goes on, with his revived notice; the self revive and its count by
-- level, refused for a body 4 m below where EVE last walked, with no revived notice for the partner; both down for 6 s,
-- 30 s down, and up with no revive asked end the run as a death, but both down while her friend call or his own call is
-- under way does not; a call keeps the down open for its result; a call with no
-- up in 5 s did not take (no other call, and a later up is a death); a wave's heal skips a downed EVE; a stop while
-- down is no getting up; with revive=off a death ends the run at once; no revive in a solo run.
-- Bodies are found by place, each reading key 0 and state 1 (executable) as in the game, in lists from the class hash:
-- a spawn that makes no body, a field enemy and EVE on a spot before the wave, a body 4 m and one 6 m off its spot, a
-- corpse the game's pool brings back for a later wave. A kill reads 3 with no controller, as the game's deaths do.
-- Each spot is settled on a fake navmesh before its spawn call: a wall 9 m out, a wall 4 m out, no NavigationSystemV1
-- and a navmesh call that raises.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local W=require('online.modes.nightop.waves')
local T=1760000000
os.time=function() return T end
os.clock=function() return 0 end
local gt=500.0 -- Game time.
local paused=false
local calls,violations={},{}
local function record(what,...) calls[#calls+1]={what=what,args=table.pack(...)} end
local function count(what)
    local n=0
    for _,c in ipairs(calls) do if c.what==what then n=n+1 end end
    return n
end
local function violate(text)
    violations[#violations+1]=text
    error(text,2)
end
local function strict(name,methods,fields)
    return setmetatable({},{__index=function(_,key)
        local m=methods[key]
        if m then return function(self,...) record(name..':'..key,...); return m(self,...) end end
        if fields and fields[key]~=nil then return fields[key] end
        error(name..' has no '..tostring(key),2)
    end,__newindex=function(_,key) violate('wrote '..tostring(key)..' on '..name) end})
end
local next_address,next_index=0x10000,100
local function uobject(tag,full,methods,fields)
    next_address=next_address+0x100
    local address=next_address
    methods.type=function() return 'UObject' end
    methods.IsValid=methods.IsValid or function() return true end
    methods.GetAddress=function() return address end
    methods.GetFullName=function() return full end
    return strict(tag,methods,fields)
end
local invalid=uobject('Invalid','',{IsValid=function() return false end})
EFindName={FNAME_Find=0,FNAME_Add=1}
local known,last_index={None=0},0
FName=function(text,find)
    if known[text]==nil then
        if find==EFindName.FNAME_Find then text='None' else last_index=last_index+7; known[text]=last_index end
    end
    local index=known[text]
    return strict('FName',{type=function() return 'FName' end,GetComparisonIndex=function() return index end,
        ToString=function() return text end})
end
FName('SE_10_E_ActorEff_011')

local function class(path) return uobject('Class',path,{}) end
local SBCharacter,SBPC=class('/Script/SB.SBCharacter'),class('/Script/SB.SBNetworkPlayerController')
local PCClass=class('/Script/Engine.PlayerController')
local map='/Game/Art/BG/WorldMap/Level_P/F02.F02'
local world=strict('World',{GetFullName=function() return 'World '..map end})
local eve_at,eve_yaw={X=0,Y=0,Z=1000},30
-- Her mesh's place is her feet (the revive's reach reads it): 90 cm below the actor.
local eve_mesh=uobject('Mesh','SkeletalMeshComponent /Game/Map.Map:PersistentLevel.BP_PC_EVE_C_0.Mesh',{
    K2_GetComponentLocation=function() return {X=eve_at.X,Y=eve_at.Y,Z=eve_at.Z-90} end})
local eve=uobject('EVE','BP_PC_EVE_C /Game/Map.Map:PersistentLevel.BP_PC_EVE_C_0',{
    IsA=function(_,c) return c==SBCharacter end,K2_GetActorLocation=function() return eve_at end,
    K2_GetActorRotation=function() return {Pitch=0,Yaw=eve_yaw,Roll=0} end,GetWorld=function() return world end},
    {BroadcastSpawnInfo={EventSpawnId=0,ActorGuid=0x51},InteractionState=0,bCharacterHiddenInGame=false,
        Mesh=eve_mesh,CharacterMovement=uobject('Move',
            'SBCharacterMovementComponent /Game/Map.Map:PersistentLevel.BP_PC_EVE_C_0.CharMoveComp',{},
            -- Her MovementMode: 1, walking, unless her place says another (3: falling).
            setmetatable({},{__index=function(_,k) if k=='MovementMode' then return eve_at.mode or 1 end end}))})
local bodies={} -- What the game holds, in the class hash's order after EVE.
-- spawn_ok: the spawn call makes a body (false: it fails with no word, as a refused request would); pool: corpses the
-- next spawns reuse, at the same address, as SB's character pool does.
local spawn_ai,spawn_ok,signed,teleport_ok,pool=true,true,false,true,{}
local spawn_st=1 -- The InteractionState a new body reads (0: the other standing state, as a field enemy's).
local function ai()
    return uobject('AI','AIController /Game/Map.Map:PersistentLevel.AI_C_1',{K2_SetFocus=function() end})
end
local function monster(id,at,key,with_ai)
    next_address,next_index=next_address+0x100,next_index+1
    local m={id=id,at={X=at.X,Y=at.Y,Z=at.Z},key=key,st=0,ctl=with_ai and ai() or nil,hidden=false,battle=false,
        index=next_index,address=next_address,reads=0}
    local methods={
        type=function() return 'UObject' end,IsValid=function() return true end,
        GetAddress=function() return m.address end,
        GetFullName=function() return 'M_C /Game/Map.Map:PersistentLevel.M_C_'..m.index end,
        GetFName=function() return {GetComparisonIndex=function() return m.index end} end,
        K2_GetActorLocation=function() return m.at end,
        K2_TeleportTo=function(_,to) if teleport_ok then m.at={X=to.X,Y=to.Y,Z=to.Z} end; return teleport_ok end,
        SpawnDefaultController=function() m.ctl=ai() end,
        IsBattle=function() return m.battle end,
        Event_ChangeBattleState=function(_,on) m.battle=on end,
    }
    m.obj=setmetatable({},{__index=function(_,k)
        if m.freed then violate('touched a freed body ('..k..')') end
        if paused then violate('read a body while paused ('..k..')') end
        -- Beyond the live list's walk (the address, and IsValid on each actor it lists).
        if k~='type' and k~='GetAddress' and k~='IsValid' then m.reads=m.reads+1 end
        local f=methods[k]
        if f then return function(self,...) record('M:'..k,m,...); return f(self,...) end end
        if k=='InteractionState' then return m.st end
        if k=='Controller' then return m.ctl or invalid end
        if k=='bCharacterHiddenInGame' then return m.hidden end
        if k=='BroadcastSpawnInfo' then -- signed: the int32 read of a key with its top bit set.
            local key=m.spawned and 0 or m.key -- The spawn's key never reaches a body in a standalone game.
            return {EventSpawnId=signed and key>=0x80000000 and key-0x100000000 or key}
        end
        error('a monster has no '..tostring(k),2)
    end,__newindex=function(_,k) violate('wrote '..tostring(k)..' on a monster') end})
    bodies[#bodies+1]=m
    return m
end
local function free(m) -- The game releases it: out of FindAllOf, and any touch is a crash.
    for i,b in ipairs(bodies) do if b==m then table.remove(bodies,i); break end end
    m.freed=true
end
local keys_down={} -- The keys held now, by name (the revive's interact key).
local pc=uobject('PC','SBNetworkPlayerController /Game/Map.Map:PersistentLevel.SBNetworkPlayerController_0',{
    IsA=function(_,c) return c==SBPC or c==PCClass end,
    IsInputKeyDown=function(_,key) return keys_down[key.KeyName:ToString()]==true end,
    ServerRequest_CreateActor=function(_,id,at,_,_,_,_,key)
        if not spawn_ok then return end
        local m=table.remove(pool,1)
        if m then -- A corpse back from the pool: the same object and address, alive at the new spot.
            m.id,m.at,m.key,m.st,m.hidden,m.battle=id,{X=at.X,Y=at.Y,Z=at.Z},key,0,false,false
            m.ctl=spawn_ai and ai() or nil
        else m=monster(id,at,key,spawn_ai) end
        -- A body of this spawn (cheat on, key 0) reads 1, executable, from its first second until its death reads 3:
        -- the Lion's and the Antlion's follow lines, 2026-10-23.
        m.spawned,m.st=true,spawn_st
    end,
    ServerRequest_ItemBucketItemAdd=function() end})
local player,controller=eve,pc
package.loaded.UEHelpers={GetPlayer=function() return player end,GetPlayerController=function() return controller end}
local clock_fails=nil
local dying=false
local dead_w=uobject('Dead','WB_MainHUD_Dead_C /Engine/Transient.GameEngine_1:WB_MainHUD_Master_C_1.WB_MainHUD_Dead',
    {IsAnyAnimationPlaying=function() return dying end})
local huds={uobject('HUD','WB_MainHUD_Master_C /Game/UI/WB_MainHUD_Master.Default__WB_MainHUD_Master_C',{},
    {WB_MainHUD_Dead=invalid}),uobject('HUD','WB_MainHUD_Master_C /Engine/Transient.GameEngine_1:WB_MainHUD_Master_C_1',
    {},{WB_MainHUD_Dead=dead_w})}
local rule_row=false -- The probe rule's row in MultiPlayRuleTable.
local by_path={['/Script/SB.SBCharacter']=SBCharacter,['/Script/SB.SBNetworkPlayerController']=SBPC,
    ['/Game/Local/Data/MultiPlayRuleTable.MultiPlayRuleTable']=uobject('Table','DataTable',{FindRow=function(_,name)
        assert(name=='CoopProbeRule')
        return rule_row and {} or nil
    end}),
    ['/Script/SB.Default__SBBlueprintLibrary']=uobject('BPL','SBBlueprintLibrary',{CreateSBZoneEvent=function() end}),
    ['/Script/Engine.Default__GameplayStatics']=uobject('GS','GameplayStatics',{GetTimeSeconds=function(_,context)
        assert(context==eve,'the clock reads EVE\'s world')
        if clock_fails then error(clock_fails) end
        return gt
    end,GetAllActorsOfClass=function(_,context,cls,out) -- The class hash, which UE4SS fills into out.
        assert(context==eve,'the characters of EVE\'s world')
        if cls==PCClass then out[1]=pc; return end
        assert(cls==SBCharacter,'GetAllActorsOfClass '..tostring(cls))
        out[1]=eve
        for _,m in ipairs(bodies) do out[#out+1]=m.obj end
    end}),
    ['/Script/Engine.PlayerController']=PCClass,
    -- The engine keeps action keys in the input settings' ActionMappings.
    -- Interaction_Key's mappings as the game ships them, and one other action's; of(action,key) makes one.
    ['/Script/Engine.Default__InputSettings']=uobject('InputSettings','InputSettings',{},{ActionMappings=(function()
        local function of(action,key) return {ActionName=FName(action),Key={KeyName=FName(key)}} end
        return {of=of,of('Interaction_Key','F'),of('Interaction_Key','Gamepad_RightTrigger'),of('Jump','E')}
    end)()}),
    ['/Script/AIModule.Default__AISense_Damage']=uobject('Damage','AISense_Damage',{ReportDamageEvent=function() end}),
    ['/Script/AIModule.Default__AISense_Hearing']=uobject('Hearing','AISense_Hearing',
        {ReportNoiseEvent=function() end}),
    ['/Script/AIModule.Default__AIBlueprintHelperLibrary']=uobject('AIHelper','AIBlueprintHelperLibrary',
        {SimpleMoveToActor=function() end})}
-- NavigationSystemV1's static calls on a flat navmesh at Z 910 (EVE's feet at the start), so each spot settles where
-- W.spot puts it. ground.walls: {at=, d=} each, a walk towards a point within 1 m of at stops d m from where it began;
-- ground.raises: every call raises with it; ground.gone: the object is not valid (not in this game build);
-- ground.offmesh: no projection finds the navmesh (out left unfilled); ground.nofloor: none within 1 m of that point.
local ground={path='/Script/NavigationSystem.Default__NavigationSystemV1',walls={}}
ground.nav=uobject('Nav','NavigationSystemV1',{IsValid=function() return not ground.gone end,
    K2_ProjectPointToNavigation=function(_,context,p,out,data,filter,extent)
        assert(context==eve and data==nil and filter==nil and (extent.Z==500 or extent.Z==1500),
            'A projection in EVE\'s world')
        if ground.raises then error(ground.raises) end
        local no=ground.nofloor
        if ground.offmesh or no and math.sqrt((p.X-no.X)^2+(p.Y-no.Y)^2)<100 then return false end
        out.X,out.Y,out.Z=p.X,p.Y,910
        return true
    end,
    NavigationRaycast=function(_,context,a,b,out,filter,querier)
        assert(context==eve and filter==nil and querier==nil,'A navmesh walk in EVE\'s world')
        if ground.raises then error(ground.raises) end
        local d,hit=math.sqrt((b.X-a.X)^2+(b.Y-a.Y)^2),nil
        for _,w in ipairs(ground.walls) do
            if math.sqrt((b.X-w.at.X)^2+(b.Y-w.at.Y)^2)<100 and d>w.d*100 then
                hit={X=a.X+(b.X-a.X)*w.d*100/d,Y=a.Y+(b.Y-a.Y)*w.d*100/d,Z=a.Z}
            end
        end
        local at=hit or b
        out.X,out.Y,out.Z=at.X,at.Y,at.Z
        return hit~=nil
    end})
by_path[ground.path]=ground.nav
StaticFindObject=function(path) return assert(by_path[path],'unexpected StaticFindObject '..path) end
FindAllOf=function(name) -- The death screen's walk, and the class hash's proof (core/unreal.lua's actors_of).
    record('FindAllOf',name)
    if name=='WB_MainHUD_Master_C' then return huds end
    assert(name=='PlayerController','FindAllOf '..name)
    return {pc}
end
-- The lists of the characters so far (the class hash, asked for SBCharacter).
local function lists()
    local n=0
    for _,c in ipairs(calls) do if c.what=='GS:GetAllActorsOfClass' and c.args[2]==SBCharacter then n=n+1 end end
    return n
end
local link_line,engine,slot_line='link=none lobby=0','engine=on remote=0 0 none','slot=coop index=4 marker=4'
local unread=false -- The status file not read: status() gives nil.
local steam_id='76561198000000009'
local shop_line=nil -- The native part's nightshop line, when it has one.
local function status()
    if unread then return nil end
    return 'mod=v proto=9 steam=ready steamid='..steam_id..'\n'..link_line..'\n'..engine..'\n'..slot_line
        ..'\nlast=#1 ready\n'..(shop_line and shop_line..'\n' or '')
end
-- What link.store wrote, by file name: the shop's wallets. faults: a wallet's save that raises ('raise') or fails (the
-- reason it gives).
local files,faults={},{}
local function store(name)
    return {save=function(text)
            if faults[name]=='raise' then error('wallet on fire') end
            if faults[name] then return false,faults[name] end
            files[name]=text..'\n'
            return true
        end,
        load=function() local t=files[name]; return t and t:match('^[^\r\n]+') end}
end
local WALLET='coop-night-76561198000000009-4.txt'

local lines={}
local Run=require('online.modes.nightop.run')
local run=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
    store=store})
local function tick(n) for _=1,n or 1 do gt=gt+0.25; run.tick() end end
local function logged(text) for _,l in ipairs(lines) do if l==text then return true end end end
local function last() return lines[#lines] end
local function since(i) return table.concat(lines,'\n',i+1) end
local ok,message

-- 1. Refusals: one reason each, nothing spawned, no run; junk words reach nothing.
local USE='Use: coop nightop [start [easy|normal|hard|nightmare] [noaggro|nomove] | stop | revive | shop | buy [<n> '
    ..'[count]]]'
for _,args in ipairs({{'start','x'},{'start','noaggro','x'},{'go'},{'stop','x'},{'START'},{nil,'x'},{'shop','x'},
        {'SHOP'},{'start','HARD'},{'start','hard','x'},{'start','noaggro','hard'},{'start','hard','nomove','x'},
        {'start','hard','hard'},{'stop','hard'}}) do
    ok,message=run.command(table.unpack(args,1,4))
    assert(not ok and message==USE,tostring(message))
end
assert(#calls==0,'Junk words call nothing')
-- While coop nightop shop runs SB's shop screen (here still waiting for its rows), no run starts; coop off ends it.
do
    shop_line='nightshop=off'
    local asks={}
    local other=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
        store=store,rows=function() return true,'asked',true end,
        ask=function(line) asks[#asks+1]=line; return true end})
    ok,message=other.command('shop')
    assert(ok and message:find("^Night Operation shop: 0 points as Beta Seeds; SB's shop screen opens once its rows"),
        message)
    ok,message=other.command('start')
    assert(not ok and message=="the Night Operation shop's screen is open: close it first",message)
    -- The seeds export says so to other modules (online.modes.sp), before any change.
    assert(other.seeds().busy()=='the Night Operation shop screen is open',tostring(other.seeds().busy()))
    other.stop('coop off')
    assert(other.seeds().busy()==nil,'The screen closed: not busy')
    assert(last()=='shop: coop off: the screen closed',last())
    assert(#asks==1 and asks[1]=='nightshop watch','Only the reads asked: no open, nothing to close')
    shop_line=nil
    for k in pairs(lines) do lines[k]=nil end
end
-- The shop's words reach it: the list (buy alone), a buy (its own words checked there), no grant call; shop opens its
-- screen, which needs the native part's nightshop line.
ok,message=run.command('buy')
assert(ok and message:find('^Night Operation shop, 0 points: 1 HP_Potion 15, '),message)
ok,message=run.command('shop')
assert(not ok and message:find('^coop%-status%.txt has no nightshop line'),message)
ok,message=run.command('buy','1','x')
assert(not ok and message=='Use: coop nightop buy <item 1-7> [count 1-10]',message)
ok,message=run.command('buy','1','2','3')
assert(not ok and message=='Use: coop nightop buy <item 1-7> [count 1-10]',message)
ok,message=run.command('buy','4')
assert(not ok and message=='ConcussionGrenade x1 needs 8 points; you have 0',message)
assert(count('PC:ServerRequest_ItemBucketItemAdd')==0)
calls={}
local function refused(text)
    local before=#calls
    ok,message=run.command('start')
    assert(not ok and message==text,tostring(message))
    for i=before+1,#calls do assert(calls[i].what~='PC:ServerRequest_CreateActor','No spawn') end
    assert(#lines==0,'Nothing logged')
end
link_line='link=host lobby=7' -- Hosting, no partner past the handshake yet.
refused('no partner linked yet: a co-op run starts once they are')
link_line='link=host lobby=7\nfriend=0 0 Kaanta'
refused('no partner linked yet: a co-op run starts once they are')
link_line='link=guest lobby=7\nfriend=1 0 Kaanta'
refused('the host starts a co-op run')
link_line='link=host lobby=7\nfriend=1 0 Kaanta\nmember=2 0 1 0 0 40 Kaanta\nmember=3 1 1 0 0 50 Lucas'
refused('Night Operation runs with 2 players at most; this session has 3')
link_line='steam=waiting'
refused('the Steam link is not ready yet: try again in a moment')
link_line='link=none lobby=0'
engine='engine=on remote=0 0 none nightop=rule'
refused('a coop no probe rule is set in this game run: restart the game first')
engine='engine=on remote=0 0 none'
rule_row=true -- The token gone (the poller capped), the row still there.
refused('a coop no probe rule is set in this game run: restart the game first')
rule_row=false
player=nil; refused('no EVE in the world'); player=eve
controller=nil; refused('no SB player controller'); controller=pc
map='/Game/Art/BG/WorldMap/Level_P/E04.E04'
refused('not in Xion: its people and quests stay out of a fight')
map='/Game/Art/BG/WorldMap/Level_P/F02.F02'
-- The census: living means a valid controller and InteractionState 0; within 40 m refuses, naming the count and the
-- nearest; the dead, the executable and the far do not.
local near=monster(50110,{X=3000,Y=0,Z=1000},0,true)
refused('census: 1 living within 40 m (nearest 30.0 m); 0 wave bodies: go where no one is within 40 m')
near.st=1
local far=monster(50110,{X=0,Y=5000,Z=1000},0,true)
ok,message=run.command()
assert(ok and message=='census: 0 living within 40 m (nearest 50.0 m); 0 wave bodies',message)
near.ctl=nil; near.st=0
ok,message=run.command()
assert(ok and message=='census: 0 living within 40 m (nearest 50.0 m); 0 wave bodies','No controller: not living')
bodies={}
-- Wave bodies of earlier runs, living or not, with their run bytes; every byte taken refuses.
for byte=1,255 do monster(50110,{X=9000,Y=0,Z=0},W.key(byte,1,0),false).st=1 end
ok,message=run.command('start')
assert(not ok and message:find('^census: 0 living within 40 m %(nearest none%); 255 wave bodies: 0xD8010100 run 1, '
    ..'0xD8020100 run 2,.*, 0xD8080100 run 8, %.%.%.: every run byte is taken, load another map first$'),message)
local byte0=W.run_byte({},T)
bodies={}
monster(50110,{X=9000,Y=0,Z=0},W.key(byte0,2,3),false).st=1
ok,message=run.command()
assert(ok and message==string.format('census: 0 living within 40 m (nearest none); 1 wave bodies: 0xD8%02X0203 run %d',
    byte0,byte0),message)
signed=true -- An int32 read of the key (top bit set) is the same key.
assert(select(2,run.command())==message)
signed=false
assert(count('PC:ServerRequest_CreateActor')==0 and #lines==0)
ok,message=run.command('stop'); assert(not ok and message=='no Night Operation run to stop')
assert(not run.stop('coop off'))
assert(not run.running(),'No run: a Doro race may arm')
assert(run.seeds().busy()==nil,'No run, no shop screen: the seeds export is not busy')

-- 2. The spawn choke point: pool rows and wave keys only, never a signed form; the ten arguments.
for _,bad in ipairs({{50160,W.key(1,1,0)},{15011001,W.key(1,1,0)},{50110,0xE0000104},{50110,0},{50110,0xD42B5F51},
        {50110,W.key(1,1,0)-0x100000000},{50110,W.key(1,1,0)+0.0},{'50110',W.key(1,1,0)}}) do
    assert(not pcall(Run.spawn,pc,bad[1],{X=0,Y=0,Z=0},0,bad[2]),tostring(bad[1])..' '..tostring(bad[2]))
end
assert(count('PC:ServerRequest_CreateActor')==0)
local before=#calls
Run.spawn(pc,50173,{X=1,Y=2,Z=3},45,W.key(9,2,6))
local spawn=calls[#calls]
assert(#calls==before+1 and spawn.what=='PC:ServerRequest_CreateActor' and spawn.args.n==10)
local a=spawn.args
assert(a[1]==50173 and a[2].X==1 and a[3].Yaw==45 and a[3].Pitch==0 and a[4]==false and a[5]==true and a[6]==0)
assert(a[7]==0xD8090206 and a[8]==6 and a[9]:ToString()=='None' and a[10]==false)
bodies={}

-- 3. A whole run. The run byte skips the one a body carries; the start line; nothing until the countdown is over.
monster(50110,{X=9000,Y=0,Z=0},W.key(byte0,1,0),false).st=1
calls={}
local g0=gt
ok,message=run.command('start')
local byte=byte0+1
assert(ok and message==string.format('Night Operation starts in 5 s (run 0x%02X)',byte),message)
assert(lines[1]==string.format('start: run 0x%02X seed 0x%08X at 0,0,1000 yaw 30 map '
    ..'/game/art/bg/worldmap/level_p/f02 level normal; census: 0 living within 40 m (nearest none); 1 wave bodies: '
    ..'0xD8%02X0100 run '
    ..'%d',byte,W.seed(T,byte),byte0,byte0),lines[1])
ok,message=run.command('start')
assert(not ok and message=='a run is on: coop nightop stop ends it')
ok,message=run.command('buy','1')
assert(not ok and message=='a Night Operation run is on: buy once it ends',message)
assert(run.running(),'A run on: a Doro race waits')
assert(run.seeds().busy()=='a Night Operation run is on',tostring(run.seeds().busy()))
local s=W.new{run=byte,seed=W.seed(T,byte),now=g0} -- The same draws, for the spots.
tick(19)
assert(count('PC:ServerRequest_CreateActor')==0 and #lines==1,'Countdown: nothing')
ok,message=run.command()
assert(ok and message:find(string.format('^run 0x%02X: countdown, wave 0/5, run time %%-0 s, score 0, kills 0; census',
    byte)),message)
tick() -- Run time 0: wave 1.
assert(last()=='wave 1/5 at run time 0.0 s: 4 monsters',last())
-- One spawn call a tick, each at its gate spot facing the start point, with its key and slot.
for slot=0,3 do
    tick()
    local key=W.key(byte,1,slot)
    local at,yaw=W.spot({X=0,Y=0,Z=1000},30,s.order[1],slot)
    local c=calls[#calls]
    assert(c.what=='PC:ServerRequest_CreateActor' and c.args[1]==50110 and c.args[7]==key and c.args[8]==slot)
    assert(c.args[2].X==at.X and c.args[2].Y==at.Y and c.args[2].Z==1100 and c.args[3].Yaw==yaw)
    assert(last()==string.format('spawn 0x%08X M_Antlion at %.0f,%.0f,1100 yaw %.0f',key,at.X,at.Y,yaw),last())
end
assert(count('PC:ServerRequest_CreateActor')==4)
-- Found 1 s after the last call, by place (each body reads key 0, as in the game); no list on the way there.
local finds=lists()
tick(3); assert(lists()==finds,'No list before the find')
tick(); assert(last()=='wave 1 find +1 s: tracked 4/4' and lists()==finds+1,last())
local wave1={}
for i=2,5 do wave1[#wave1+1]=bodies[i] end
-- Aggro 0.6 s after: the two stimuli, then battle state, focus and move for a body not in battle.
tick(3)
assert(count('Damage:ReportDamageEvent')==4 and count('Hearing:ReportNoiseEvent')==4,'Aggro on each')
assert(count('M:Event_ChangeBattleState')==4 and count('AI:K2_SetFocus')==4 and count('AIHelper:SimpleMoveToActor')==4)
assert(logged(string.format('aggro 0x%08X: damage ok, noise ok, battle ok, focus ok, move ok',W.key(byte,1,0))))
local d=nil
for _,c in ipairs(calls) do if c.what=='Damage:ReportDamageEvent' then d=c end end
assert(d.args[1]==eve and d.args[3]==eve and d.args[4]==0.01 and d.args[2]~=eve)
-- The live list once a second while bodies are tracked; the +2.5 s find.
finds=lists()
tick(6)
assert(last()=='wave 1 find +2.5 s: tracked 4/4' or logged('wave 1 find +2.5 s: tracked 4/4'))
assert(lists()-finds>=2 and lists()-finds<=3,lists()-finds)
-- The second aggro only for a body still not in battle: none here.
tick(16)
assert(count('Damage:ReportDamageEvent')==4,'In battle: no second aggro')
-- 2 with a controller and hidden are down, not killed; down then killed scores once.
wave1[1].st=2
tick()
assert(last()==string.format('down 0x%08X M_Antlion',W.key(byte,1,0)),last())
wave1[2].hidden=true
tick()
assert(last()==string.format('down 0x%08X M_Antlion',W.key(byte,1,1)),last())
wave1[1].ctl=nil
tick()
assert(last()==string.format('kill 0x%08X M_Antlion +10 = 10',W.key(byte,1,0)),last())
-- A killed body is never read again.
local reads=wave1[1].reads
wave1[3].st,wave1[3].ctl,wave1[4].st,wave1[4].ctl=2,nil,3,nil
tick(8)
assert(wave1[1].reads==reads,'Killed: never read again')
assert(logged(string.format('kill 0x%08X M_Antlion +10 = 20',W.key(byte,1,2))))
assert(logged(string.format('kill 0x%08X M_Antlion +10 = 30',W.key(byte,1,3))))
-- The hidden one stays tracked; the wave is clear (down counts); killed later, it scores.
wave1[2].st,wave1[2].ctl=3,nil
tick()
assert(last()==string.format('kill 0x%08X M_Antlion +10 = 40',W.key(byte,1,1)),last())
-- Wave 2 comes 10 s after the clear; play waves 2 to 5 to the end, killing each wave once found.
local function find_line(k,ids) return string.format('wave %d find +2.5 s: tracked %d/%d',k,#ids,#ids) end
local function play(k)
    local ids=W.SCHEDULE[k].ids
    for _=1,400 do
        if logged(find_line(k,ids)) then break end
        tick()
    end
    assert(logged(find_line(k,ids)),'wave '..k..' found')
    for _,m in ipairs(bodies) do
        local r,w=W.decode(m.key)
        if r==byte and w==k then m.st,m.ctl=3,nil end
    end
    tick()
end
for k=2,5 do play(k) end
assert(count('BPL:CreateSBZoneEvent')==2 and logged('heal after wave 2: asked') and logged('heal after wave 4: asked'))
local rt=gt-(g0+5)
local bonus=math.floor(480-rt)
local result=string.format('result: success waves=5/5 kills=20 score=%d time=%d:%02d find_ms=0.0/0.0 challenge=night '
    ..'best=none',580+bonus,
    math.floor(rt)//60,math.floor(rt)%60)
assert(lines[#lines-1]==result,lines[#lines-1]..' / '..result)
-- A success credits its final score: one point a 25, 42 at most.
local paid=math.min((580+bonus)//25,42)
assert(last()==string.format('credit +%d = %d (score %d, %s)',paid,paid,580+bonus,WALLET),last())
assert(files[WALLET]==paid..'\n')
ok,message=run.command('buy')
assert(ok and message:find(string.format('^Night Operation shop, %d points:',paid)),message)
-- The result's 10 s: the run is over, so the shop sells.
ok,message=run.command('buy','3')
assert(ok and message==string.format('bought 1 PulseGrenade for 6 points; %d left',paid-6),message)
assert(count('PC:ServerRequest_ItemBucketItemAdd')==1)
paid=paid-6
assert(#violations==0,violations[1])
-- No body read after the end; 10 s later the run is idle and the bare command gives the census alone.
local after=#calls
tick(39)
for i=after+1,#calls do -- No body, no spawn, no FindAllOf: EVE and the clock only.
    local what=calls[i].what
    assert(not what:find('^M:') and not what:find('^PC:') and what~='GS:GetAllActorsOfClass',what)
end
ok,message=run.command()
assert(ok and message:find('^census:'),message)
for _,c in ipairs(calls) do
    assert(not c.what:find('Destroy') and not c.what:find('Hidden') and not c.what:find('Collision'),c.what)
end

-- A fresh run with wave 1 found: the start point is EVE's, the bodies around her are new.
local t0
local function begin(flag)
    bodies,calls,lines,paused,dying=({}),{},{},false,false
    ok,message=run.command('start',flag)
    assert(ok,message)
    byte,t0=tonumber(message:match('run 0x(%x+)'),16),gt+5
    tick(34)
    assert(last()=='wave 1 find +2.5 s: tracked 4/4' or logged('wave 1 find +2.5 s: tracked 4/4'),since(0))
    local list={}
    for _,m in ipairs(bodies) do list[#list+1]=m end
    return list
end
local function result_line()
    for i=#lines,1,-1 do if lines[i]:find('^result: ') then return lines[i] end end
end

-- 4. The guard. A body the game freed leaves at the next refresh with no touch (one freed between two refreshes can
-- still be read once: the window the refresh interval sets); under a pause nothing is read, the first read after it
-- follows a refresh; another object at an address leaves tracking.
local list=begin()
tick(3) -- The find refreshed the list; the next refresh is due in one tick.
free(list[1])
tick()
assert(logged(string.format('lost 0x%08X M_Antlion (not in the live list)',W.key(byte,1,0))),since(0))
paused=true
local n=#calls
for _=1,12 do run.tick() end -- The game's pause stops its clock too.
for i=n+1,#calls do assert(calls[i].what~='GS:GetAllActorsOfClass','No read paused') end
free(list[2])
paused=false
tick()
assert(logged(string.format('lost 0x%08X M_Antlion (not in the live list)',W.key(byte,1,1))),since(0))
list[3].index,list[4].index=999,998
tick()
local clear=gt-t0
assert(logged(string.format('lost 0x%08X M_Antlion (another object at its address)',W.key(byte,1,2))))
assert(logged(string.format('lost 0x%08X M_Antlion (another object at its address)',W.key(byte,1,3))))
reads=list[3].reads+list[4].reads
tick(8)
assert(list[3].reads+list[4].reads==reads,'Tombstoned: never read again')
assert(#violations==0,violations[1])
-- Four lost bodies clear the wave without a kill: wave 2 comes 10 s later.
tick(32)
assert(logged(string.format('wave 2/5 at run time %.1f s: 3 monsters',clear+10)),since(0))
run.stop('stop')
assert(result_line():find('^result: aborted %(stop%) waves=1/5 kills=0 score=0 '),result_line())
assert(not run.running(),'Its result alone: a Doro race may arm')
assert(run.seeds().busy()==nil,'Its result alone: the seeds export is not busy')

-- 5. A body found with no controller gets its default one 0.5 s after, before the aggro: the new one gets the focus and
-- the move. Missing bodies count for the wave.
spawn_ai=false
list=begin()
assert(logged(string.format('controller 0x%08X: SpawnDefaultController gave one',W.key(byte,1,0))),since(0))
assert(count('M:SpawnDefaultController')==4)
assert(count('AI:K2_SetFocus')==4 and count('AIHelper:SimpleMoveToActor')==4,'The new controller is aggroed')
assert(logged(string.format('aggro 0x%08X: damage ok, noise ok, battle ok, focus ok, move ok',W.key(byte,1,0))))
spawn_ai=true
run.stop('stop')

-- 5b. Bodies found by place: each reads key 0, as in the game. A spawn that makes no body is missing, with no new body
-- near; a living character on a spot before the wave is never taken, the wave's own body on that spot is, and EVE
-- never is, even come from 70 m away once the wave began; a
-- body 4 m off its spot is found, one 6 m off is missing with that distance; a corpse that the game's pool brings back
-- at the same address for a later wave is that wave's body, and its kill scores for it; so is a living field enemy
-- 100 m away that the pool takes for a spawn. Wave 2's bodies read InteractionState 0, the other standing state: found.
spawn_ok=false
bodies,lines={},{}
ok,message=run.command('start')
byte=tonumber(message:match('run 0x(%x+)'),16)
tick(34)
assert(logged(string.format('missing 0x%08X M_Antlion (no new body)',W.key(byte,1,3)))
    and logged('wave 1 find +2.5 s: tracked 0/4'),since(0))
spawn_ok=true
tick(40)
assert(since(0):find('wave 2/5 at run time 13.5 s: 3 monsters',1,true),since(0))
run.stop('stop')
bodies,calls,lines={},{},{}
ok,message=run.command('start')
byte=tonumber(message:match('run 0x(%x+)'),16)
local sw=W.new{run=byte,seed=W.seed(T,byte),now=gt}
local spot0=W.spot({X=0,Y=0,Z=1000},30,sw.order[1],0)
local spot3=W.spot({X=0,Y=0,Z=1000},30,sw.order[1],3)
tick(4)
local zone=monster(50110,spot0,0,true) -- A field enemy walks onto slot 0's spot in the countdown.
eve_at={X=-4*spot3.X,Y=-4*spot3.Y,Z=1000} -- EVE 56 m out, 70 m from slot 3's spot, as wave 1 begins.
tick(17) -- Wave 1 at run time 0, its first spawn call.
eve_at={X=spot3.X,Y=spot3.Y,Z=1000} -- Then on slot 3's spot.
tick(3) -- Its other three calls.
assert(#bodies==5 and bodies[2].at.X==spot0.X and bodies[2].at.Y==spot0.Y,'Its own body on the same spot')
bodies[3].at.X=bodies[3].at.X+600 -- Slot 1's body pushed 6 m off, slot 2's 4 m.
bodies[4].at.Y=bodies[4].at.Y+400
tick(4)
assert(last()=='wave 1 find +1 s: tracked 3/4',since(0))
tick(6)
assert(logged(string.format('missing 0x%08X M_Antlion (nearest new body 6.0 m)',W.key(byte,1,1))),since(0))
assert(last()=='wave 1 find +2.5 s: tracked 3/4',since(0))
local battle={}
for _,c in ipairs(calls) do if c.what=='M:Event_ChangeBattleState' then battle[c.args[1]]=true end end
assert(battle[bodies[2]] and battle[bodies[4]] and battle[bodies[5]] and not battle[zone] and not battle[bodies[3]],
    'The three found are aggroed, the field enemy and the one 6 m off are not')
eve_at={X=0,Y=0,Z=1000}
run.stop('stop')
list=begin()
for _,m in ipairs(list) do m.st,m.ctl=3,nil end
tick()
assert(logged(string.format('kill 0x%08X M_Antlion +10 = 40',W.key(byte,1,3))),since(0))
local afar=monster(50110,{X=0,Y=-10000,Z=1000},0,true)
pool={list[1],list[2],afar} -- Wave 2's three calls bring two corpses back, and take the field enemy.
spawn_st=0
for _=1,100 do tick(); if logged('wave 2 find +1 s: tracked 3/3') then break end end
spawn_st=1
assert(logged('wave 2 find +1 s: tracked 3/3') and #pool==0 and #bodies==5,since(0))
assert(list[1].key==W.key(byte,2,0) and list[1].st==0,'The same object, alive for wave 2')
tick(3)
assert(afar.key==W.key(byte,2,2) and logged(string.format('aggro 0x%08X: damage ok, noise ok, battle ok, focus ok, '
    ..'move ok',W.key(byte,2,2))),'The field enemy taken back is wave 2\'s: '..since(0))
list[1].st,list[1].ctl=3,nil
tick()
assert(last()==string.format('kill 0x%08X M_SkullSwordAlone +40 = 80',W.key(byte,2,0)),last())
assert(#violations==0,violations[1])
run.stop('stop')

-- 5c. The ground: each spot settled on the navmesh (W.settle) before its spawn call. A wall 9 m out on slot 0's gate
-- brings its call back to 7.5 m on the same bearing, where its body is found (by where the call stood it: W.spot's spot
-- is 6.5 m off); a wall 4 m out, or no floor at its gate, moves slot 0 to the next gate that holds, 2.5 m beside that
-- slot's point (both bodies found), and the note names the first gate's reason; two moved slots get two points. When
-- no gate holds, the call stands at the farthest point a dropped gate leaves (2 m out or more), and a later slot does
-- not take it again; with every gate blocked 3 m out, on W.spot's spot. With no NavigationSystemV1, a navmesh call
-- that raises, or a start off the navmesh, the calls stand on W.spot's spots, the run's first spawn line says why
-- once, and every body is found.
do
    local function wave1(setup)
        bodies,calls,lines={},{},{}
        ok,message=run.command('start')
        assert(ok,message)
        byte=tonumber(message:match('run 0x(%x+)'),16)
        local order=W.new{run=byte,seed=W.seed(T,byte),now=gt}.order[1]
        local spots={}
        for slot=0,11 do spots[slot]=W.spot({X=0,Y=0,Z=1000},30,order,slot) end
        setup(spots)
        tick(28)
        local args={}
        for _,c in ipairs(calls) do if c.what=='PC:ServerRequest_CreateActor' then args[#args+1]=c.args end end
        assert(#args==4 and logged('wave 1 find +1 s: tracked 4/4'),since(0))
        return spots,args,order
    end
    local function spawned(slot,at,yaw,note)
        return logged(string.format('spawn 0x%08X M_Antlion at %.0f,%.0f,1100 yaw %.0f%s',W.key(byte,1,slot),at.X,at.Y,
            yaw,note))
    end
    local spots,args,order=wave1(function(sp) ground.walls={{at=sp[0],d=9}} end)
    local at,d=args[1][2],math.sqrt(spots[0].X^2+spots[0].Y^2)
    assert(math.abs(at.X-spots[0].X*750/d)<1e-6 and math.abs(at.Y-spots[0].Y*750/d)<1e-6 and at.Z==1100,'7.5 m out')
    local _,yaw=W.spot({X=0,Y=0,Z=1000},30,order,0)
    assert(math.abs(args[1][3].Yaw-yaw)<1e-6,'Facing the start')
    assert(spawned(0,at,yaw,' (ground: moved 6.5 m)'),since(0))
    for slot=1,3 do assert(spawned(slot,spots[slot],args[slot+1][3].Yaw,''),since(0)) end
    run.stop('stop')
    -- No floor at slot 0's gate and a wall beside slot 1's: the note names the first gate's reason.
    for _,case in ipairs({{why='blocked',to=5,setup=function(sp) ground.walls={{at=sp[0],d=4}} end},
            {why='no floor',to=6,setup=function(sp) ground.nofloor,ground.walls=sp[0],{{at=sp[5],d=4}} end}}) do
        spots,args,order=wave1(case.setup)
        at=args[1][2]
        assert(at.X==spots[case.to].X and at.Y==spots[case.to].Y and at.Z==1100,'2.5 m beside another slot\'s point')
        assert(args[2][2].X==spots[1].X and args[2][2].Y==spots[1].Y,'Slot 1 on its own gate')
        assert(spawned(0,at,args[1][3].Yaw,string.format(' (ground: gate %d %s, gate %d)',order[1],case.why,
            order[case.to-3])),since(0))
        local tall=false -- With no floor, looked for in the taller box too.
        for _,c in ipairs(calls) do tall=tall or c.what=='Nav:K2_ProjectPointToNavigation' and c.args[6].Z==1500 end
        assert(tall==(case.why=='no floor'),'The taller box only where the usual one finds no floor')
        run.stop('stop')
        ground.walls,ground.nofloor={},nil
    end
    -- Slots 0 and 3 blocked, and slot 3's first other point (beside slot 0's gate): slot 0 takes the point beside slot
    -- 1's, so slot 3 goes to the next spread point there.
    spots,args,order=wave1(function(sp) ground.walls={{at=sp[0],d=4},{at=sp[3],d=4},{at=sp[4],d=4}} end)
    assert(args[1][2].X==spots[5].X and args[1][2].Y==spots[5].Y and args[4][2].X==spots[9].X
        and args[4][2].Y==spots[9].Y,'Two moved slots, two points')
    assert(spawned(3,spots[9],args[4][3].Yaw,string.format(' (ground: gate %d blocked, gate %d)',order[4],order[2])),
        since(0))
    run.stop('stop')
    -- Every point of slot 0 blocked: the farthest a dropped gate leaves, 3.5 m out beside slot 2's gate.
    spots,args,order=wave1(function(sp)
        for i=0,11 do ground.walls[i+1]={at=sp[i],d=i<4 and 4 or i==6 and 5 or 3} end
    end)
    at,d=args[1][2],math.sqrt(spots[6].X^2+spots[6].Y^2)
    assert(math.abs(at.X-spots[6].X*350/d)<1e-6 and math.abs(at.Y-spots[6].Y*350/d)<1e-6,'3.5 m out')
    assert(spawned(0,at,args[1][3].Yaw,string.format(' (ground: gate %d blocked, no other gate holds: 3.5 m out)',
        order[1])),since(0))
    at,d=args[2][2],math.sqrt(spots[1].X^2+spots[1].Y^2) -- Slot 1 does not take that point again: its own, 2.5 m out.
    assert(math.abs(at.X-spots[1].X*250/d)<1e-6 and math.abs(at.Y-spots[1].Y*250/d)<1e-6,'Slot 1 2.5 m out')
    run.stop('stop')
    ground.walls={}
    -- Walls 4 m out at the gates and 3 m out beside them: each slot 1.5 m short of its own gate's wall.
    spots,args,order=wave1(function(sp) for i=0,7 do ground.walls[i+1]={at=sp[i],d=i<4 and 4 or 3} end end)
    for slot=0,3 do
        at,d=args[slot+1][2],math.sqrt(spots[slot].X^2+spots[slot].Y^2)
        assert(math.abs(at.X-spots[slot].X*250/d)<1e-6 and math.abs(at.Y-spots[slot].Y*250/d)<1e-6,'2.5 m out')
        assert(spawned(slot,at,args[slot+1][3].Yaw,string.format(' (ground: gate %d blocked, no other gate holds: 2.5 '
            ..'m out)',order[slot+1])),since(0))
    end
    run.stop('stop')
    ground.walls={}
    spots,args,order=wave1(function(sp) for i=0,7 do ground.walls[i+1]={at=sp[i],d=3} end end)
    for slot=0,3 do
        at=args[slot+1][2]
        assert(at.X==spots[slot].X and at.Y==spots[slot].Y,'Every gate blocked 3 m out: W.spot\'s spot')
        assert(spawned(slot,at,args[slot+1][3].Yaw,string.format(' (ground: gate %d blocked, no other gate holds: raw '
            ..'spot)',order[slot+1])),since(0))
    end
    run.stop('stop')
    ground.walls={}
    for _,fault in ipairs({{gone=true,why=ground.path..' is unavailable in this game build.'},
            {raises='nav on fire',why='nav on fire',asked=1},{offmesh=true,why='no navmesh under the start',asked=1}}) do
        ground.gone,ground.raises,ground.offmesh=fault.gone,fault.raises,fault.offmesh
        spots,args=wave1(function() end)
        for slot=0,3 do
            at=args[slot+1][2]
            assert(at.X==spots[slot].X and at.Y==spots[slot].Y and at.Z==1100,'W.spot\'s spot')
            assert(spawned(slot,at,args[slot+1][3].Yaw,slot==0 and ' (ground: unchecked: '..fault.why..')' or ''),
                since(0))
        end
        assert(count('Nav:K2_ProjectPointToNavigation')==(fault.asked or 0),'Asked once at most')
        run.stop('stop')
    end
    ground.gone,ground.raises,ground.offmesh=nil,nil,nil
    assert(#violations==0,violations[1])
end

-- 6. The stuck rule: 40 m from the start or 10 m below it, moved 7 m from EVE at most twice, 3 s apart, then written
-- off; a living body near the start is left alone. nomove makes no move, noaggro no aggro.
list=begin()
list[1].at={X=6000,Y=0,Z=1000}
list[2].at={X=100,Y=0,Z=-100}
local moved={}
for _=1,40 do
    tick()
    for _,c in ipairs(calls) do
        if c.what=='M:K2_TeleportTo' and not c.seen then c.seen=true; moved[#moved+1]={m=c.args[1],at=gt} end
    end
    list[1].at={X=6000,Y=0,Z=1000}
end
local ones={}
for _,mv in ipairs(moved) do if mv.m==list[1] then ones[#ones+1]=mv.at end end
assert(#ones==2 and ones[2]-ones[1]>=3,#ones)
assert(logged(string.format('written off 0x%08X M_Antlion at 6000,0,1000 after 2 moves',W.key(byte,1,0))),since(0))
local twos=0
for _,mv in ipairs(moved) do if mv.m==list[2] then twos=twos+1 end end
assert(twos==1 and math.abs(math.sqrt(list[2].at.X^2+list[2].at.Y^2)-700)<1 and list[2].at.Z==1050,'7 m from EVE')
assert(#moved==3)
run.stop('stop')
-- EVE fights 30 m out and 15 m down: bodies near her are left alone, below the start or 50 m from it; one far from
-- both is moved, and a teleport the game refuses still counts as a move.
list=begin()
eve_at={X=3000,Y=0,Z=-500}
list[1].at,list[2].at,list[3].at={X=5000,Y=0,Z=-500},{X=0,Y=6000,Z=1000},{X=3300,Y=0,Z=-500}
teleport_ok,n=false,#calls
tick(40)
teleport_ok,eve_at=true,{X=0,Y=0,Z=1000}
local tries={}
for i=n+1,#calls do
    if calls[i].what=='M:K2_TeleportTo' then tries[calls[i].args[1]]=(tries[calls[i].args[1]] or 0)+1 end
end
assert(tries[list[2]]==2 and not tries[list[1]] and not tries[list[3]],since(0))
assert(since(0):find(string.format('\nmove refused 0x%08X M_Antlion from 0,6000,1000 %%(60%%.0 m from the start%%) to '
    ..'[-%%d,]+ %%(2/2%%)\n',W.key(byte,1,1))),since(0))
assert(logged(string.format('written off 0x%08X M_Antlion at 0,6000,1000 after 2 moves',W.key(byte,1,1))),since(0))
run.stop('stop')
list=begin('nomove')
list[1].at={X=6000,Y=0,Z=1000}
tick(40)
assert(count('M:K2_TeleportTo')==0,'nomove')
run.stop('stop')
list=begin('noaggro')
tick(40)
assert(count('Damage:ReportDamageEvent')==0 and count('M:Event_ChangeBattleState')==0,'noaggro')
run.stop('stop')
-- A level word before the switch (coop nightop start hard noaggro) keeps both.
bodies,calls,lines={},{},{}
ok,message=run.command('start','hard','noaggro')
assert(ok,message)
assert(lines[1]:find(' noaggro level hard; census: ',1,true),lines[1])
for _=1,100 do tick(); if logged('wave 1 find +1 s: tracked 6/6') then break end end
assert(logged('wave 1 find +1 s: tracked 6/6'),since(0))
tick(40)
assert(count('Damage:ReportDamageEvent')==0 and count('M:Event_ChangeBattleState')==0,'hard noaggro')
run.stop('stop')

-- 7. Aborts. Each drops every handle without a read in its tick.
local function no_read_in(f)
    local r0=0
    for _,m in ipairs(bodies) do r0=r0+m.reads end
    f()
    local r1=0
    for _,m in ipairs(bodies) do r1=r1+m.reads end
    assert(r1==r0,'No body read')
end
begin()
no_read_in(function() map='/Game/Art/BG/WorldMap/Level_P/F03.F03'; tick() end)
assert(result_line():find('^result: aborted %(map change%) waves=0/5 kills=0 score=0 time=0:0'),result_line())
map='/Game/Art/BG/WorldMap/Level_P/F02.F02'
begin()
player=nil
no_read_in(function() tick(7) end)
assert(not result_line(),'EVE gone 1.75 s: not yet')
no_read_in(function() tick() end)
assert(result_line():find('^result: aborted %(map change%)'),result_line())
player=eve
-- A load: EVE gone and the slot line at none (no loaded save) a tick later; the gone rule still decides. slot=none
-- with EVE there (the line a tick late) ends nothing.
begin()
slot_line='slot=none index=4 marker=4'
tick(4)
assert(not result_line(),'slot=none with EVE: nothing')
player=nil
no_read_in(function() tick(7) end)
assert(not result_line(),'A load 1.75 s: not yet')
no_read_in(function() tick() end)
assert(result_line():find('^result: aborted %(map change%)'),result_line())
player,slot_line=eve,'slot=coop index=4 marker=4'
-- The save loaded again on the same map: a new world, its clock back near 0, with EVE there.
begin()
no_read_in(function() gt=20; tick() end)
assert(result_line():find('^result: aborted %(map change%)'),result_line())
begin()
eve_at={X=8001,Y=0,Z=1000}
tick(39)
assert(not result_line(),'80 m for 9.75 s: not yet')
eve_at={X=0,Y=0,Z=1000}
tick()
eve_at={X=8001,Y=0,Z=1000}
tick(39)
assert(not result_line(),'Back within 80 m: counted again')
tick()
assert(result_line():find('^result: aborted %(left%)'),result_line())
eve_at={X=0,Y=0,Z=1000}
begin()
slot_line='slot=main index=0 marker=4'
no_read_in(function() tick() end)
assert(result_line():find('^result: aborted %(slot%)'),result_line())
slot_line='slot=coop index=4 marker=4'
begin()
link_line='link=host lobby=7'
no_read_in(function() tick() end)
assert(result_line():find('^result: aborted %(link%)'),result_line())
link_line='link=none lobby=0'
begin()
assert(run.stop('coop off') and result_line():find('^result: aborted %(coop off%)'))
begin()
ok,message=run.command('stop')
assert(ok and message=='Night Operation stopped' and result_line():find('^result: aborted %(stop%)'))
-- EVE's death: the death screen's animation starts; read once a second, the run fails with no body read.
begin()
dying=true
local function reads_now() local t=0; for _,m in ipairs(bodies) do t=t+m.reads end; return t end
for _=1,4 do -- The tick that sees it reads no body.
    local r0=reads_now()
    tick()
    if result_line() then assert(reads_now()==r0,'No body read'); break end
end
assert(result_line():find('^result: failed waves=0/5 '),result_line())
dying=false
-- The helper is core/unreal.lua's (online/group/group.lua reads the same screen): the live HUD's copy, never the class
-- default's.
assert(require('core.unreal').death_screen()==dead_w)
-- The death screen not found at the start, then found with its animation already playing: a death too.
local all_huds=huds
huds={}
begin()
huds,dying=all_huds,true
tick(8)
assert(result_line() and result_line():find('^result: failed waves=0/5 '),since(0))
dying=false
-- A Lua error in a tick: one STOP line, the run aborted (error), nothing after.
begin()
clock_fails='boom'
tick()
assert(lines[#lines-1]=='STOP: boom' and result_line():find('^result: aborted %(error%)'),since(0))
clock_fails=nil
n,before=#calls,#lines
tick(4)
for i=n+1,#calls do
    assert(not calls[i].what:find('^M:') and not calls[i].what:find('^PC:') and calls[i].what~='GS:GetAllActorsOfClass',
        'No retry')
end
assert(#lines==before)
-- An error in the result's 10 s: one STOP line, then the run is gone.
begin()
run.stop('stop')
clock_fails='boom'
n=#lines
tick(4)
clock_fails=nil
assert(#lines==n+1 and lines[#lines]=='STOP: boom',since(n))
ok,message=run.command()
assert(not run.stop('stop') and ok and message:find('^census:'),'Idle: '..message)
assert(files[WALLET]==paid..'\n','No point for an abort or a death')

-- 8. Time up: nothing killed, so wave 3 never fits under the cap; the monsters stay, nothing spawns after the end.
bodies,calls,lines={},{},{}
ok,message=run.command('start')
for _=1,2000 do
    tick()
    if result_line() then break end
    for _,m in ipairs(bodies) do m.at={X=m.at.X,Y=m.at.Y,Z=m.at.Z} end
end
assert(result_line()=='result: time waves=0/5 kills=0 score=0 time=8:00 find_ms=0.0/0.0 challenge=night best=none',
    result_line())
assert(last()==string.format('credit +0 = %d (score 0, %s)',paid,WALLET),'A time up credits its score: '..last())
local spawned=count('PC:ServerRequest_CreateActor')
assert(spawned==7,'Waves 1 and 2 up, wave 3 never fits under 8: '..spawned)
tick(8)
assert(count('PC:ServerRequest_CreateActor')==spawned and #bodies==7)
assert(#violations==0,violations[1])
-- A success whose waves cleared with no fight: every spawn failed (no body came), so every monster is missing. Its
-- time bonus pays no points.
bodies,calls,lines={},{},{}
spawn_ok=false
ok,message=run.command('start')
for _=1,2000 do
    tick()
    if result_line() then break end
end
spawn_ok=true
local bonus_only=tonumber(result_line():match('^result: success waves=5/5 kills=0 score=(%d+) '))
assert(bonus_only and bonus_only>=25,result_line())
assert(logged('points: no time bonus (a monster never came)'),since(0))
assert(last()==string.format('credit +0 = %d (score 0, %s)',paid,WALLET),last())
-- Wave 1 missing, waves 2 to 5 fought: its kills still pay, only the time bonus goes.
bodies,calls,lines={},{},{}
spawn_ok=false
ok,message=run.command('start')
byte=tonumber(message:match('run 0x(%x+)'),16)
for _=1,400 do tick(); if logged('wave 1 find +2.5 s: tracked 0/4') then break end end
spawn_ok=true
for k=2,5 do play(k) end
assert(logged('points: no time bonus (a monster never came)'),since(0))
assert(last()==string.format('credit +21 = %d (score 540, %s)',paid+21,WALLET),last())
paid=paid+21
-- Every monster fallen and written off: no kill, no time bonus.
bodies,calls,lines={},{},{}
ok,message=run.command('start')
for _=1,4000 do
    for _,m in ipairs(bodies) do m.at={X=m.at.X,Y=m.at.Y,Z=-500} end
    tick()
    if result_line() then break end
end
assert(result_line():find('^result: success waves=5/5 kills=0 '),result_line())
assert(logged('points: no time bonus (no kill)'),since(0))
assert(last()==string.format('credit +0 = %d (score 0, %s)',paid,WALLET),last())
-- 8b. A hard run (coop nightop start hard): wave 1 is six Antlions, the two extra ones 2.5 m from the gates of slots 0
-- and 1 through the same spawn call; each one found by place and sent at EVE like the others; the extra Swords of wave
-- 2 score as Swords; the state, the start and the result lines name the level, and its points come at 150 %.
do
    bodies,calls,lines={},{},{}
    ok,message=run.command('start','hard')
    assert(ok,message)
    byte=tonumber(message:match('run 0x(%x+)'),16)
    assert(ok and message==string.format('Night Operation (hard) starts in 5 s (run 0x%02X)',byte),message)
    assert(lines[1]:find(' level hard; census: ',1,true),lines[1])
    local hard=W.LEVEL.hard
    local sh=W.new{run=byte,seed=W.seed(T,byte),now=gt,def=hard}
    for _=1,100 do tick(); if logged('wave 1 find +1 s: tracked 6/6') then break end end
    assert(logged('wave 1/5 at run time 0.0 s: 6 monsters') and logged('wave 1 find +1 s: tracked 6/6'),since(0))
    for slot=4,5 do
        local key=W.key(byte,1,slot)
        local at,yaw=W.spot({X=0,Y=0,Z=1000},30,sh.order[1],slot)
        local gate=W.spot({X=0,Y=0,Z=1000},30,sh.order[1],slot-4)
        assert(math.abs(math.sqrt((at.X-gate.X)^2+(at.Y-gate.Y)^2)-250)<1e-6,'2.5 m from its gate')
        assert(logged(string.format('spawn 0x%08X M_Antlion at %.0f,%.0f,1100 yaw %.0f',key,at.X,at.Y,yaw)),since(0))
    end
    tick(3)
    for slot=0,5 do
        local key=W.key(byte,1,slot)
        assert(logged(string.format('aggro 0x%08X: damage ok, noise ok, battle ok, focus ok, move ok',key)),slot)
    end
    assert(count('Damage:ReportDamageEvent')==6 and count('AIHelper:SimpleMoveToActor')==6)
    ok,message=run.command()
    assert(ok and message:find(string.format('^run 0x%02X level hard: wave, wave 1/5, run time ',byte)),message)
    for k=1,5 do
        local n=#hard.waves[k].ids
        local found=string.format('wave %d find +2.5 s: tracked %d/%d',k,n,n)
        for _=1,400 do
            if logged(found) then break end
            tick()
        end
        assert(logged(found),since(0))
        for _,m in ipairs(bodies) do
            local r,w=W.decode(m.key)
            if r==byte and w==k then m.st,m.ctl=3,nil end
        end
        tick()
    end
    assert(since(0):find(string.format('\nkill 0x%08X M_SkullSwordAlone %%+40 = ',W.key(byte,2,4))),since(0))
    local hard_score=tonumber(result_line():match('^result: success waves=5/5 kills=30 score=(%d+) time=%d+:%d%d '
        ..'find_ms=%S+ challenge=night_hard best=none$'))
    assert(hard_score and hard_score>940,result_line())
    local hard_points=math.min(hard_score,W.most(hard))*150//2500
    assert(last()==string.format('credit +%d = %d (score %d, hard 150%%, %s)',hard_points,paid+hard_points,hard_score,
        WALLET),last())
    paid=paid+hard_points
    assert(#violations==0,violations[1])
end

-- 10. Challenges (coop challenge) on the same fakes, with coop-records.txt in memory. The refusals (junk words, an
-- unknown name, a Steam link, a run on); the list with and without a run; Target Practice to a success with no aggro
-- and no default controller, its dummies on its spots, a fallen one written off where it lies, the best written once;
-- a worse run keeps it; a wall on a spot moves its dummy to the next spot no dummy of the wave uses; failed, time up
-- and aborted runs write nothing; a read or a write that fails is logged; so is a file too long; a success with a
-- missing dummy, with no kill or with a test switch keeps no best; a Skull Squad wave waits for the clear; coop
-- challenge stop and coop nightop stop end any run.
do
    local C=require('online.modes.nightop.challenges')
    local targets=C.find('targets')
    local file,writes,write_ok,read_fails='# my notes\nbest_skulls=300 200\n',0,true,nil
    local ch=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
        records={read=function() if read_fails then error(read_fails) end; return file end,write=function(text)
            writes=writes+1
            if write_ok then file=text end
            return write_ok
        end}})
    local function tk(k) for _=1,k or 1 do gt=gt+0.25; ch.tick() end end
    local function start(word,name) -- The log from the start on.
        lines={}
        ok,message=ch.challenge(word)
        local run=tonumber(message:match('%(run 0x(%x+)%)$') or '',16)
        assert(ok and message==string.format('%s starts in 5 s (run 0x%02X)',name,run),message)
        return run,gt+5
    end
    -- Wave k of the run found (its +1 s find), then every body of it killed in one tick.
    local function round(run,k,n)
        local line=string.format('wave %d find +1 s: tracked %d/%d',k,n,n)
        for _=1,400 do
            if logged(line) then break end
            tk()
        end
        assert(logged(line),since(0))
        for _,m in ipairs(bodies) do
            local r,w=W.decode(m.key)
            if r==run and w==k then m.st,m.ctl=3,nil end
        end
        tk()
    end
    local function win(run) for k=1,3 do round(run,k,#targets.waves[k].ids) end end
    bodies,calls,lines,spawn_ai={},{},{},false -- The dummies come with no controller.
    -- Refusals: no game call, no line, no record read for a word that is not a challenge.
    for _,word in ipairs({'night','0','6','x','TARGETS','start','swarm2','hard'}) do
        ok,message=ch.challenge(word)
        assert(not ok and message=='unknown challenge: coop challenge lists them',word..': '..tostring(message))
    end
    for _,args in ipairs({{'targets','x'},{'stop','x'},{nil,'x'}}) do
        ok,message=ch.challenge(args[1],args[2])
        assert(not ok and message=='Use: coop challenge [<name>|stop]',tostring(message))
    end
    ok,message=ch.challenge('stop')
    assert(not ok and message=='no run to stop',message)
    link_line='link=host lobby=7'
    ok,message=ch.challenge('targets')
    assert(not ok and message=='Target Practice is solo for now: leave the Steam session first (coop leave)',message)
    ok,message=ch.challenge('range') -- Not solo: the host starts it for both once the partner is linked.
    assert(not ok and message=='no partner linked yet: a co-op run starts once they are',message)
    link_line='link=none lobby=0'
    assert(#calls==0 and #lines==0 and writes==0,'Refusals call nothing')
    -- The list: the five with their bests (none but the stored Skull Squad one), then Night Operation.
    local LIST='1 swarm Antlion Swarm: 3 waves, 3:00, no best yet\n2 skulls Skull Squad: 3 waves, 6:00, best 300 in '
        ..'3:20\n3 gauntlet Gauntlet: 8 waves, 12:00, no best yet\n4 targets Target Practice: 3 waves, 1:30, %s\n'
        ..'5 range Shooting Range: 3 waves, 2:00, no best yet\n'
        ..'night_easy: Night Operation easy (coop nightop start easy), no best yet\n'
        ..'night: Night Operation (coop nightop start), no best yet\n'
        ..'night_hard: Night Operation hard (coop nightop start hard), no best yet\n'
        ..'night_nightmare: Night Operation nightmare (coop nightop start nightmare), no best yet'
    ok,message=ch.challenge()
    assert(ok and message==LIST:format('no best yet'),message)
    -- Target Practice, by its number. The start line names it; the list adds the run's state.
    local run,t0=start('4','Target Practice')
    assert(lines[1]:find(string.format('^start: run 0x%02X seed 0x%08X at 0,0,1000 yaw 30 map '
        ..'/game/art/bg/worldmap/level_p/f02 challenge targets; census: ',run,W.seed(T,run))),lines[1])
    ok,message=ch.challenge()
    assert(ok and message:sub(1,#LIST:format('no best yet'))==LIST:format('no best yet'),message)
    assert(message:find(string.format('\nrun 0x%02X challenge targets: countdown, wave 0/3, run time %%-?%%d+ s, '
        ..'score 0, kills 0$',run)),message)
    ok,message=ch.challenge('targets')
    assert(not ok and message=='a run is on: coop challenge stop ends it',message)
    ok,message=ch.command('start')
    assert(not ok and message=='a run is on: coop nightop stop ends it',message)
    -- Wave 1: each dummy on its own spot, 1 m up, facing the start point; the order is the run's seeded one.
    local s=W.new{run=run,seed=W.seed(T,run),now=t0-5,def=targets}
    tk(20)
    assert(last()=='wave 1/3 at run time 0.0 s: 4 monsters',last())
    for slot=0,3 do
        tk()
        local c=calls[#calls]
        local at,yaw=W.spot({X=0,Y=0,Z=1000},30,s.order[1],slot,targets)
        assert(c.what=='PC:ServerRequest_CreateActor' and c.args[1]==targets.waves[1].ids[slot+1]
            and c.args[7]==W.key(run,1,slot),c.what)
        assert(c.args[2].X==at.X and c.args[2].Y==at.Y and c.args[2].Z==1100 and c.args[3].Yaw==yaw)
        local d=math.sqrt(at.X^2+at.Y^2)/100
        assert(d>=12-1e-9 and d<=32+1e-9,d)
    end
    tk(4)
    assert(last()=='wave 1 find +1 s: tracked 4/4',last())
    -- One falls 15 m below the start: written off at its first check, never moved; the others are shot.
    local fallen=bodies[4]
    fallen.at={X=fallen.at.X,Y=fallen.at.Y,Z=-500}
    tk(10)
    assert(logged(string.format('written off 0x%08X M_DummyB at %.0f,%.0f,-500 after 0 moves',W.key(run,1,3),
        fallen.at.X,fallen.at.Y)),since(0))
    for i=1,3 do bodies[i].st=3 end
    tk()
    assert(logged(string.format('kill 0x%08X M_DummyB +40 = 120',W.key(run,1,2))),since(0))
    file=file..'# added during the run\n' -- The file is read again before the write: this line stays.
    round(run,2,6)
    round(run,3,8)
    local rt=gt-t0
    local score=680+math.floor((90-rt)*10)
    local first=string.format('%d/%d',score,math.floor(rt))
    assert(last()==string.format('result: success waves=3/3 kills=17 score=%d time=0:%02d find_ms=0.0/0.0 '
        ..'challenge=targets best=%s new',score,math.floor(rt),first),last())
    assert(count('Damage:ReportDamageEvent')==0 and count('Hearing:ReportNoiseEvent')==0
        and count('M:Event_ChangeBattleState')==0 and count('M:SpawnDefaultController')==0,'No aggro, no controller')
    assert(count('M:K2_TeleportTo')==0 and count('PC:ServerRequest_CreateActor')==18,'No move')
    -- Written once, every other line kept.
    assert(writes==1 and file:find('# my notes\nbest_skulls=300 200\n# added during the run\n',1,true)==1,file)
    assert(select(1,C.best(file,'targets'))==score and select(2,C.best(file,'targets'))==math.floor(rt),file)
    ok,message=ch.challenge()
    assert(ok and message==LIST:format(string.format('best %d in 0:%02d',score,math.floor(rt))),message)
    -- A slower run scores less: the file stays. The dummies left from the first run (no controller, or dead) do not
    -- block the start.
    local kept=file
    run,t0=start('targets','Target Practice')
    tk(120)
    win(run)
    assert(last():find(string.format('^result: success waves=3/3 kills=18 score=%%d+ .* challenge=targets best=%s '
        ..'kept$',first)),last())
    assert(writes==1 and file==kept)
    -- Failed, time up and aborted runs read the best and write nothing.
    run=start('targets','Target Practice')
    tk(24)
    dying=true
    tk(8)
    dying=false
    assert(last():find('^result: failed waves=0/3 kills=0 score=0 .* challenge=targets best='..first..' kept$'),last())
    run=start('targets','Target Practice')
    for _=1,400 do
        tk()
        if last():find('^result: ') then break end
    end
    assert(last()=='result: time waves=0/3 kills=0 score=0 time=1:30 find_ms=0.0/0.0 challenge=targets best='..first
        ..' kept',last())
    run=start('targets','Target Practice')
    tk(30)
    ok,message=ch.challenge('stop')
    assert(ok and message=='Target Practice stopped' and last():find('^result: aborted %(stop%) waves=0/3 '),last())
    run=start('targets','Target Practice')
    tk(30)
    assert(ch.stop('coop off') and last():find('^result: aborted %(coop off%) .* best='..first..' kept$'),last())
    assert(writes==1 and file==kept,'Only a better success writes')
    -- A wall 4 m out on wave 1's first spot: its dummy goes to the next spot in order that no dummy of the wave uses.
    do
        run,t0=start('targets','Target Practice')
        local order=W.new{run=run,seed=W.seed(T,run),now=t0-5,def=targets}.order[1]
        local spot=W.spot({X=0,Y=0,Z=1000},30,order,0,targets)
        ground.walls={{at=spot,d=4}}
        tk(24)
        ground.walls={}
        local at,yaw=W.spot({X=0,Y=0,Z=1000},30,order,4,targets)
        assert(logged(string.format('spawn 0x%08X %s at %.0f,%.0f,1100 yaw %.0f (ground: spot %d blocked, spot %d)',
            W.key(run,1,0),W.POOL[targets.waves[1].ids[1]].alias,at.X,at.Y,yaw,order[1],order[5])),since(0))
        ok,message=ch.challenge('stop')
        assert(ok and writes==1 and file==kept,message)
    end
    -- A write that fails: logged, no best; a read that fails: logged, nothing written.
    file,write_ok=nil,false
    run=start('targets','Target Practice')
    win(run)
    assert(writes==2 and file==nil and logged('record: cannot write coop-records.txt (the write failed)'),since(0))
    assert(last():find('^result: success .* challenge=targets best=none$'),last())
    write_ok,read_fails=true,'boom'
    run=start('targets','Target Practice')
    assert(logged('record: cannot read coop-records.txt (boom)'),since(0))
    win(run)
    assert(writes==2 and file==nil and last():find(' best=none$'),last())
    read_fails=nil
    -- Read at the start but not at the end: the start's best is not shown as kept, nothing is written.
    file=kept
    run=start('targets','Target Practice')
    read_fails='boom'
    win(run)
    read_fails=nil
    assert(writes==2 and file==kept and last():find(' best=none$'),last())
    -- Successes that keep no best: every dummy missing (no body with its key: the spawn failed), then every dummy
    -- fallen and written off, so nothing is killed.
    file=kept
    spawn_ok=false
    run=start('targets','Target Practice')
    for _=1,400 do
        tk()
        if last():find('^result: ') then break end
    end
    spawn_ok=true
    assert(last():find('^result: success waves=3/3 kills=0 .* challenge=targets best='..first..' kept$'),last())
    assert(logged('record: not kept (a monster never came)') and writes==2,since(0))
    run=start('targets','Target Practice')
    for _=1,400 do
        for _,m in ipairs(bodies) do m.at={X=m.at.X,Y=m.at.Y,Z=-500} end
        tk()
        if last():find('^result: ') then break end
    end
    assert(last():find('^result: success waves=3/3 kills=0 .* challenge=targets best='..first..' kept$'),last())
    assert(logged('record: not kept (no kill)') and since(0):find(' after 0 moves',1,true) and writes==2,since(0))
    -- Skull Squad: wave 2 has no run time, so it waits for wave 1 to be down, then comes 5 s after.
    spawn_ai,bodies,file=true,{},kept
    run,t0=start('skulls','Skull Squad')
    tk(20)
    assert(last()=='wave 1/3 at run time 0.0 s: 3 monsters',last())
    tk(240)
    assert(not since(0):find('wave 2/3',1,true) and count('Damage:ReportDamageEvent')>0,since(0))
    for _,m in ipairs(bodies) do m.st,m.ctl=3,nil end
    tk()
    local clear=gt-t0
    tk(19)
    assert(not since(0):find('wave 2/3',1,true),since(0))
    tk()
    assert(logged(string.format('wave 2/3 at run time %.1f s: 3 monsters',clear+5)),since(0))
    -- coop nightop stop ends a challenge; coop challenge stop ends Night Operation.
    ok,message=ch.command('stop')
    assert(ok and message=='Skull Squad stopped' and last():find('^result: aborted %(stop%) waves=1/3 .* '
        ..'challenge=skulls best=300/200 kept$'),last())
    bodies={}
    ok,message=ch.command('start')
    assert(ok,message)
    ok,message=ch.challenge('targets')
    assert(not ok and message=='a run is on: coop challenge stop ends it',message)
    ok,message=ch.challenge('stop')
    assert(ok and message=='Night Operation stopped' and last():find(' challenge=night best=none$'),last())
    -- Night Operation's test switches keep no best, even after a success.
    bodies,lines={},{}
    ok,message=ch.command('start','noaggro')
    run=tonumber(message:match('%(run 0x(%x+)%)$'),16)
    for k=1,#W.SCHEDULE do round(run,k,#W.SCHEDULE[k].ids) end
    -- Its points come after the result line (this run has no wallet store).
    assert(result_line():find('^result: success waves=5/5 .* challenge=night best=none$'),result_line())
    assert(logged('record: not kept (a test switch was on)'),since(0))
    assert(writes==2,'Nothing more written')
    assert(#violations==0,violations[1])
end

-- 9. The HUD (online/modes/nightop/run.lua's hud) on a fake kit: groups, words in the game's language (fr-FR), hidden
-- under a pause.
local Tx=require('ui.text')
local STRINGS='/Game/Local/Localize/StringTable_UI.StringTable_UI'
local game_words={UI_Night_OperationSuccess='Réussite (jeu)',UI_Night_OperationFail='Échec (jeu)',
    UI_Night_OperationFail_Des='Tous morts (jeu)'}
by_path[STRINGS]=invalid -- Not loaded yet.
by_path['/Script/Engine.Default__KismetStringTableLibrary']=uobject('STL','KismetStringTableLibrary',
    {IsRegisteredTableEntry=function(_,id,key) return id:ToString()==STRINGS and game_words[key]~=nil end})
by_path['/Script/Engine.Default__KismetTextLibrary']=uobject('KTL','KismetTextLibrary',{
    TextFromStringTable=function(_,id,key)
        assert(id:ToString()==STRINGS)
        return {ToString=function() return game_words[key] end}
    end})
local kit={groups={},shown={},is_off=false,away=false,up=true,lang='fr-FR'}
function kit.add(name,place,build)
    local g={place=place,texts={}}
    local b={}
    function b.panel(...) g.panel={...} end
    function b.text(x,y,str,style,color,align)
        local e={text=str,c=color,x=x,y=y,style=style,align=align}
        function e.set(t) if kit.raise then error(kit.raise,0) end; e.text=t end
        function e.color(c) e.c=c end
        g.texts[#g.texts+1]=e
        return e
    end
    g.view=build(b)
    kit.groups[name]=g
end
function kit.view(name) return not kit.is_off and kit.up and kit.groups[name] and kit.groups[name].view or nil end
function kit.show(name,on) kit.shows=(kit.shows or 0)+1; kit.shown[name]=on==true end
function kit.off() return kit.is_off end
function kit.paused() return kit.away end
function kit.language() return kit.lang end
local told={} -- main.lua's tell: the notice in English (T.en), as the line above EVE also gets it.
local settings={ui_language='game'}
lines={}
local night=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
    tell=function(build) told[#told+1]=build(Tx.en) end})
night.hud({kit=kit,theme={text='text',grey='grey',teal='teal',warn='warn'},settings=settings})
for _,name in ipairs({'night','night_result'}) do
    local p=kit.groups[name].place
    assert(p.x+p.w/2==1920 and p.y==96 and p.pivot.X==0.5 and p.pivot.Y==0 and not p.shown and not p.hit,name)
end
local card,res=kit.groups.night.view,kit.groups.night_result.view
night.tick()
assert(not kit.shown.night and not kit.shown.night_result,'No run: hidden')
bodies,calls={},{}
local function begin2()
    ok,message=night.command('start')
    assert(ok,message)
    t0=gt+5
end
begin2()
tick=function(k) for _=1,k or 1 do gt=gt+0.25; night.tick() end end -- From here on, this run's ticks.
tick()
assert(kit.shown.night and not kit.shown.night_result and card.title.text=='OPÉRATION NOCTURNE','The card')
assert(card.line.text=='DÉBUT DANS 5',card.line.text)
tick(19)
assert(card.line.text=='VAGUE 1/5  8:00  SCORE 0',card.line.text)
tick(4)
assert(card.line.text=='VAGUE 1/5  7:59  SCORE 0',card.line.text)
kit.away=true; tick(); assert(not kit.shown.night,'Paused: hidden')
kit.away=false; tick(); assert(kit.shown.night)
for _=1,40 do tick() end
for _,m in ipairs(bodies) do m.st,m.ctl=3,nil end
tick()
local rt2=gt-t0
assert(card.line.text==string.format('VAGUE SUIVANTE DANS 10  %d:%02d  SCORE 40',math.ceil(480-rt2)//60,
    math.ceil(480-rt2)%60),card.line.text)
tick(4)
assert(card.line.text:find('^VAGUE SUIVANTE DANS 9  '),card.line.text)
assert(#told==0,'The kit is up: no notice')
-- The end: the result panel in the card's place, ui_text's heading while the game's table is not loaded.
ok,message=night.command('stop')
tick()
assert(not kit.shown.night and kit.shown.night_result,'The result panel')
assert(res.head.text=="Échec de l'opération" and res.sub.text=='Arrêtée avec coop nightop stop.',res.head.text)
local function row(i) return res.rows[i].label.text..'='..res.rows[i].value.text end
assert(row(1)=='Vagues terminées=1/5' and row(2)=='Ennemis vaincus=4' and row(3)=='Score=40',row(1)..row(2)..row(3))
local t=math.floor(rt2+1) -- Stopped 4 ticks after the clear.
assert(row(4)==string.format('Temps=%d:%02d',t//60,t%60),row(4))
-- Shown for 40 ticks it can be seen (paused ones, or with the root down, do not count), past the run's own 10 s.
kit.away=true; tick(20); assert(not kit.shown.night_result)
kit.away=false; kit.up=false; tick(20); kit.up=true
tick(38); assert(kit.shown.night_result,'38 + 1 seen')
tick(); assert(kit.shown.night_result,'40 seen')
tick(); assert(not kit.shown.night_result,'Then hidden')
-- Loaded but its id not a name, then a name but not loaded: still ui_text's words, nothing asked.
local loaded=uobject('StringTable','StringTable /Game/Local/Localize/StringTable_UI.StringTable_UI',{})
local function a_name() FName(STRINGS); by_path[STRINGS]=invalid end
for _,step in ipairs({function() by_path[STRINGS]=loaded end,a_name}) do
    step()
    bodies={}
    begin2()
    night.stop('stop')
    tick()
    assert(res.head.text=="Échec de l'opération" and count('STL:IsRegisteredTableEntry')==0,res.head.text)
end
-- The game's own words once its table is loaded and its id a name: a death's heading and line.
by_path[STRINGS]=loaded
bodies={}
begin2()
tick(8)
dying=true
tick(8)
dying=false
assert(kit.shown.night_result and res.head.text=='Échec (jeu)' and res.sub.text=='Tous morts (jeu)',res.head.text)
assert(res.head.c=='warn','A failure in the warning colour')
-- A success: the game's heading in teal, no line under it.
bodies,lines={},{}
begin2()
byte=tonumber(message:match('run 0x(%x+)'),16)
for k=1,5 do play(k) end
assert(kit.shown.night_result and res.head.text=='Réussite (jeu)' and res.sub.text=='' and res.head.c=='teal',
    res.head.text)
assert(#told==1 and told[1]==Tx.en.night.unpaid,'The kit is up: only the points notice (no wallet store here)')
told={}
-- ui_language=english: English words, no game text read.
settings.ui_language='english'
local stl=count('STL:IsRegisteredTableEntry')
bodies={}
begin2()
tick(4)
assert(card.title.text=='NIGHT OPERATION' and card.line.text=='STARTS IN 4',card.line.text)
night.stop('map change')
tick()
assert(res.head.text=='Operation Failed' and res.sub.text=='Ended by a map change or a load.',res.sub.text)
assert(count('STL:IsRegisteredTableEntry')==stl,'No game text read')
settings.ui_language='game'
assert(res.head.c=='warn','A failure in the warning colour, after a success')
-- Run.card alone: a breather's countdown, then the wave again while the cap holds the next one past its time.
local held={phase='breather',t0=0,wave=2,next_at=90,score=40,def=W.NIGHT}
assert(select(2,Run.card(held,85,Tx.en))=='NEXT WAVE IN 5  6:35  SCORE 40',select(2,Run.card(held,85,Tx.en)))
assert(select(2,Run.card(held,95,Tx.en))=='WAVE 2/5  6:25  SCORE 40',select(2,Run.card(held,95,Tx.en)))
-- Another level: Night Operation's title, its own time limit (hard: 7:30).
assert(table.concat({Run.card({phase='wave',t0=0,wave=1,score=0,def=W.LEVEL.hard},10,Tx.en)},'|')
    =='NIGHT OPERATION|WAVE 1/5  7:20  SCORE 0')
-- The ask: the host waits for her; her card counts down from her answer.
assert(select(2,Run.card({phase='ask',role='host',t0=10,def=W.NIGHT},7,Tx.en))=='WAITING FOR PARTNER')
assert(select(2,Run.card({phase='ask',role='guest',t0=10,def=W.NIGHT},7,Tx.en))=='STARTS IN 3')
-- Her card's title names the host's level, in her words; his own does not (he picked it).
assert(Run.card({phase='ask',role='guest',t0=10,def=W.NIGHT},7,Tx.en)=='NIGHT OPERATION (Normal)')
assert(table.concat({Run.card({phase='wave',role='guest',t0=0,wave=1,score=0,def=W.LEVEL.hard},10,Tx.fr)},'|')
    =='OPÉRATION NOCTURNE (difficile)|VAGUE 1/5  7:20  SCORE 0')
assert(Run.card({phase='wave',role='host',t0=0,wave=1,score=0,def=W.LEVEL.hard},10,Tx.en)=='NIGHT OPERATION')
-- A down: the revive's title in the card's place, with the time left, or the revive's percent once above 0; the line
-- stays the run's.
assert(table.concat({Run.card({phase='wave',t0=0,wave=1,score=0,def=W.NIGHT},10,Tx.en,
    {title='Spectating',left=24,pct=0})},'|')=='Spectating  0:24|WAVE 1/5  7:50  SCORE 0')
assert(Run.card({phase='wave',t0=0,wave=1,score=0,def=W.NIGHT},10,Tx.en,{title='Resuscitate [F]',left=9,pct=58})
    =='Resuscitate [F]  58 %')
-- Run.result alone: a success's heading from the game and no line under it, time up, each abort reason's line (coop
-- off as a stop), the rows.
local function ended(outcome,reason)
    return {outcome=outcome,reason=reason,clears=5,kills=20,score=1059,time=400.5,def=W.NIGHT}
end
local function game(key) return key=='UI_Night_OperationSuccess' and 'Won (game)' or nil end
local head,line,rows=Run.result(ended('success'),Tx.en,game)
assert(head=='Won (game)' and line=='' and rows[1][1]=='Waves cleared' and rows[1][2]=='5/5' and rows[2][2]=='20')
assert(rows[3][1]=='Score' and rows[3][2]=='1059' and rows[4][1]=='Time' and rows[4][2]=='6:40')
head,line=Run.result(ended('time'),Tx.en,game)
assert(head=='Operation Failed' and line=='Time is up.')
-- Both EVEs down: the game's own all-dead line when it reads, else ui/text.lua's.
local both=ended('failed','both')
both.role='guest'
assert(select(2,Run.result(both,Tx.en,game))=='All players have died.')
assert(select(2,Run.result(both,Tx.en,function(key) return key=='UI_Night_OperationFail_Des' and 'Dead (game)' end))
    =='Dead (game)')
for reason,word in pairs({stop='stop',['coop off']='stop',['map change']='map',left='left',slot='slot',link='link',
        error='error'}) do
    assert(select(2,Run.result(ended('aborted',reason),Tx.en,game))==Tx.en.night.why[word],reason)
end
-- The fifth row, Best: '-' with none kept, else its score and time. The record line only after a success that wrote
-- it; a challenge's stop (coop off too) in the challenge's words, its other ends in Night Operation's.
assert(rows[5][1]=='Best' and rows[5][2]=='-' and #rows==5,tostring(rows[5][2]))
do -- Its locals in a block: the main chunk is at Lua's 200 locals.
    local kept,new={score=1250,s=37},{score=1059,s=400,new=true}
    head,line,rows=Run.result(ended('success'),Tx.en,game,new)
    assert(line=='New personal best.' and rows[5][2]=='1059  6:40',line)
    head,line,rows=Run.result(ended('success'),Tx.en,game,kept)
    assert(line=='' and rows[5][2]=='1250  0:37',rows[5][2])
    for _,outcome in ipairs({'failed','time'}) do
        assert(select(2,Run.result(ended(outcome),Tx.en,game,new))~=Tx.en.challenge.record,outcome)
    end
    local function ended_challenge(reason)
        local s=ended('aborted',reason)
        s.def=require('online.modes.nightop.challenges').find('swarm')
        return s
    end
    for reason,line in pairs({stop=Tx.en.challenge.stopped,['coop off']=Tx.en.challenge.stopped,
            ['map change']=Tx.en.night.why.map,link=Tx.en.night.why.link}) do
        assert(select(2,Run.result(ended_challenge(reason),Tx.en,game,kept))==line,reason)
    end
end
-- The card's title: the challenge's name as ui_text writes it, Night Operation's own.
assert(Run.card({phase='countdown',t0=10,def=require('online.modes.nightop.challenges').find('targets')},6,Tx.fr)
    =='Entraînement au tir')
assert(Run.card({phase='countdown',t0=10,def=W.NIGHT},6,Tx.en)=='NIGHT OPERATION')
-- A result the panel has not shown yet (the root down for a load) goes to the notices once the kit turns off.
bodies,told={},{}
begin2()
tick(4)
kit.up=false
night.stop('map change')
tick()
assert(#told==0 and not kit.shown.night_result,'The panel waits for the root')
kit.is_off=true
tick(2)
assert(told[1]=='Operation Failed: 0/5 waves cleared, 0 kills, score 0, time 0:00.' and #told==2,tostring(told[1]))
assert(told[2]=='Ended by a map change or a load.',tostring(told[2]))
-- A new run drops a result the panel still holds.
kit.is_off=false
bodies,told={},{}
begin2()
tick(4)
night.stop('map change')
tick()
begin2()
kit.is_off=true
tick()
assert(#told==0,tostring(told[1]))
night.stop('stop')
kit.up=true
-- With the kit off: notices at the start, each wave and each clear, and the end, in the menu's words.
bodies,told,kit.shows={},{},0
begin2()
assert(told[1]=='Night Operation starts in 5 s.',told[1])
tick(40)
assert(told[2]=='Night Operation: wave 1/5.',tostring(told[2]))
for _,m in ipairs(bodies) do m.st,m.ctl=3,nil end
tick()
assert(told[3]=='Night Operation: wave 1 cleared.',tostring(told[3]))
night.command('stop')
assert(told[4]:find('^Operation Failed: 1/5 waves cleared, 4 kills, score 40, time %d:%d%d%.$'),told[4])
assert(told[5]=='Stopped with coop nightop stop.' and #told==5,tostring(told[5]))
-- A success: its result alone, with no line after it; then the points notice (no wallet store here: unpaid).
bodies,lines,told={},{},{}
begin2()
byte=tonumber(message:match('run 0x(%x+)'),16)
for k=1,5 do play(k) end
assert(told[#told-2]=='Night Operation: wave 5 cleared.',tostring(told[#told-2]))
assert(told[#told-1]:find('^Operation Successful: 5/5 waves cleared, 20 kills, score %d+, time %d:%d%d%.$'),
    told[#told-1])
assert(told[#told]==Tx.en.night.unpaid,told[#told])
tick(2)
assert(told[#told]==Tx.en.night.unpaid and told[#told-1]:find('^Operation Successful'),'One end notice')
assert(kit.shows==0,'Nothing drawn with the kit off')
kit.is_off=false
-- A HUD error: one STOP line, both groups hidden, then notices; the run goes on.
bodies,told={},{}
begin2()
kit.raise='boom'
tick()
kit.raise=nil
assert(lines[#lines]=='STOP: HUD: boom',lines[#lines])
assert(not kit.shown.night and not kit.shown.night_result,'Both hidden')
tick(20)
assert(told[1]=='Night Operation: wave 1/5.',tostring(told[1]))
night.stop('stop')
-- A HUD error while the panel still holds a result (the root down for a load): the result goes to the notices.
local night2=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
    tell=function(build) told[#told+1]=build(Tx.en) end})
kit.groups,kit.shown={},{}
night2.hud({kit=kit,theme={text='text',grey='grey',teal='teal',warn='warn'},settings=settings})
res=kit.groups.night_result.view
bodies,told={},{}
ok,message=night2.command('start')
assert(ok,message)
for _=1,4 do gt=gt+0.25; night2.tick() end
kit.up=false
night2.stop('map change')
gt=gt+0.25; night2.tick()
assert(#told==0,'The panel waits for the root')
kit.up,kit.raise=true,'boom'
gt=gt+0.25; night2.tick()
kit.raise=nil
assert(lines[#lines]=='STOP: HUD: boom' and not kit.shown.night_result,lines[#lines])
assert(told[1]=='Operation Failed: 0/5 waves cleared, 0 kills, score 0, time 0:00.' and #told==2,tostring(told[1]))
assert(told[2]=='Ended by a map change or a load.',tostring(told[2]))
assert(#violations==0,violations[1])

-- 10. Two players: the host's run and the guest's, each in its own fake world (its bodies, EVE, game time, map, slot
-- and status), their night lines relayed as the native part does (the newest wins, none while the session is gone, a
-- line can be lost).
local Hs,Gs
local function side(name,mate_name,x,t)
    local w={bodies={},gt=t,eve_at={X=x,Y=0,Z=1000},map='/Game/Art/BG/WorldMap/Level_P/F02.F02',
        link=name=='host' and 'link=host lobby=7' or 'link=guest lobby=7',friend='friend=1 0 '..mate_name,
        slot='slot=coop index=4 marker=4',dying=false,lines={},told={},told_fr={},sent={},ticks={},drop=0,revives={},
        steamid=name=='host' and '76561198000000001' or '76561198000000002',settings={revive=true}}
    w.wallet='coop-night-'..w.steamid..'-4.txt'
    w.run=Run.new({log=function(text) w.lines[#w.lines+1]=text end,status=status,paused=function() return w.paused end,
        store=store,records={read=function() return w.records or '' end,
            write=function() w.writes=(w.writes or 0)+1 return true end},
        settings=w.settings,tell=function(build) -- main.lua's: the screen's words (French here), and English for the line above EVE.
            w.told_fr[#w.told_fr+1]=build(Tx.fr)
            w.told[#w.told+1]=build(Tx.en)
        end,friend=function() return mate_name end,
        revive=function(by) -- online/group/group.lua's night_revive: its answer, and what was asked.
            w.revives[#w.revives+1]=by
            if w.revive_no then return false,w.revive_no end
            return true
        end,
        ghost=function() return w.ghost end,
        rows=function() return true,'asked',true end,ask=function() return true,'asked' end,
        send=function(line)
            w.sent[#w.sent+1]=line
            if w.link:find('none') then return true end -- The native part sends nothing outside a session.
            if w.drop>0 then w.drop=w.drop-1 else w.other.night=line end
            return true
        end})
    return w
end
local function enter(w)
    bodies,gt,eve_at,map,slot_line,dying,paused,steam_id=w.bodies,w.gt,w.eve_at,w.map,w.slot,w.dying,w.paused,w.steamid
    link_line=w.link..'\n'..w.friend..'\npeer=9 name=x hello=1 accepted=1 compatible=1 lost=0 invalid=0 rtt_ms='
        ..(w.rtt or 40)..' session=3 session_ping=20'
        ..(w.night and not w.link:find('none') and '\nnight='..w.night or '')..(w.fight and '\n'..w.fight or '')
        ..(w.life and '\nlife='..w.life or '')..(w.members or '')
    keys_down={[w.keyname or 'F']=w.key}
end
local function leave(w) w.bodies,w.gt,w.eve_at,w.map,w.dying=bodies,gt,eve_at,map,dying end
local function on(w,f)
    enter(w)
    local a,b=f()
    leave(w)
    link_line,slot_line,map,eve_at,dying,paused,steam_id='link=none lobby=0','slot=coop index=4 marker=4',
        '/Game/Art/BG/WorldMap/Level_P/F02.F02',{X=0,Y=0,Z=1000},false,false,'76561198000000009'
    keys_down={}
    return a,b
end
local function pair()
    Hs,Gs=side('host','Kaanta',0,1000.0),side('guest','Me',1000,5000.0) -- Her world's clock is its own.
    Hs.other,Gs.other=Gs,Hs
end
-- One tick of each game, the host's first; only=one of them for a game that does not tick.
local function round(n,only)
    for _=1,n or 1 do
        for _,w in ipairs({Hs,Gs}) do
            if not only or only==w then
                local before=#w.sent
                on(w,function() gt=gt+0.25; w.run.tick() end)
                assert(#w.sent-before<=1,'One line a tick at most')
            end
        end
    end
end
-- A side's run as coop nightop says it: phase, wave, run time (s), score, kills; nil when idle.
local function state(w)
    local _,text=on(w,function() return w.run.command() end)
    local phase,wave,rt,score,kills=text:match('^run 0x%x+: (%a+), wave (%d)/5, run time (%-?%d+) s, score (%d+), '
        ..'kills (%d+)[;,]')
    if not phase then return nil end
    local down,revives=text:match(', down (%d+) s, (%d+) self revives left;')
    return {phase=phase,wave=tonumber(wave),rt=tonumber(rt),score=tonumber(score),kills=tonumber(kills),
        down=tonumber(down),revives=tonumber(revives)}
end
local function host_start(level)
    local ok2,text=on(Hs,function() return Hs.run.command('start',level) end)
    assert(ok2,text)
    return tonumber(text:match('run 0x(%x+)'),16),text
end
local function has(list,text) for _,l in ipairs(list) do if l==text then return true end end end
local function find(list,pattern) for _,l in ipairs(list) do if l:find(pattern) then return l end end end
local function kill_all(w,wave)
    for _,m in ipairs(w.bodies) do
        local _,k=W.decode(m.key)
        if k==wave then m.st,m.ctl=3,nil end
    end
end

-- Start: the host asks, the guest (10 m away, on her own clock) is ready at once, both count down 5 s from her answer,
-- and the same keys stand on the same spots in both worlds. The run time on both cards stays within 1 s.
pair()
local run,text=host_start()
local byte1=run
assert(text==string.format('Night Operation: waiting for Kaanta to join (run 0x%02X)',run),text)
local ok2
ok2,text=on(Gs,function() return Gs.run.command('start') end)
assert(not ok2 and text=='the host starts a co-op run')
round()
local seed=W.seed(T,run)
assert(Hs.sent[1]==string.format('h 1 %d %d ask 0 -5000 0 0 0 0 0 0 1000 30 /game/art/bg/worldmap/level_p/f02 - '
    ..'normal 0 0',run,seed),Hs.sent[1])
assert(Gs.sent[1]==string.format('g 1 %d ready 0 0 0 - 0 0',run),Gs.sent[1])
assert(has(Gs.lines,'night in: '..Hs.sent[1]) and has(Hs.lines,'night out: '..Hs.sent[1]))
assert(find(Gs.lines,string.format('^join: run 0x%02X seed 0x%08X at 0,0,1000 yaw 30 map '
    ..'/game/art/bg/worldmap/level_p/f02 level normal; census: ',run,seed)),Gs.lines[2])
assert(state(Hs).phase=='ask' and state(Gs).phase=='ask')
round()
assert(Hs.sent[2]:find(string.format('^h 2 %d %d count 0 %%-5000 ',run,seed)),Hs.sent[2])
assert(has(Hs.lines,string.format('Kaanta is ready: run 0x%02X starts in 5 s',run)))
assert(Hs.told[1]=='Night Operation starts in 5 s.'
    and Gs.told[1]=='Me started Night Operation (Normal). It begins in 5 s.',tostring(Gs.told[1]))
assert(state(Gs).phase=='countdown' and math.abs(state(Gs).rt-state(Hs).rt)<=1)
round(26)
assert(#Hs.bodies==4 and #Gs.bodies==4,#Gs.bodies)
for i=1,4 do
    local a,b=Hs.bodies[i],Gs.bodies[i]
    assert(a.key==b.key and a.at.X==b.at.X and a.at.Y==b.at.Y and a.at.Z==b.at.Z and a.id==b.id,'The same spot')
end
local h,g=state(Hs),state(Gs)
assert(h.phase=='wave' and g.phase=='wave' and h.wave==1 and g.wave==1 and math.abs(h.rt-g.rt)<=1)
-- Kills in her world score for both cards; the wave waits for his world; once both are clear, the breather on both.
round(12)
kill_all(Gs,1)
round(3)
h,g=state(Hs),state(Gs)
assert(h.score==40 and h.kills==4 and h.phase=='wave' and g.score==40 and g.kills==4 and g.phase=='wave',h.phase)
kill_all(Hs,1)
round(3)
h,g=state(Hs),state(Gs)
assert(h.score==40 and h.kills==4 and h.phase=='breather' and g.phase=='breather' and g.score==40,g.phase)
-- A line lost on the way: the next one, within a second, says the same.
Hs.drop=1
local was=#Hs.sent
round(6)
assert(#Hs.sent>=was+2 and Gs.night~=Hs.sent[was+1] and state(Gs).phase=='breather')
-- Wave 2 on both, ten seconds after the clear; the lines out stay at one a second while nothing changes.
round(40)
h,g=state(Hs),state(Gs)
assert(h.wave==2 and g.wave==2 and #Gs.bodies==7 and math.abs(h.rt-g.rt)<=1,g.wave)
was=#Hs.sent
round(8)
assert(#Hs.sent-was>=2 and #Hs.sent-was<=3,#Hs.sent-was)
-- Her death ends both runs, each with its own words.
Gs.dying=true
round(5)
assert(find(Gs.lines,'^result: failed %(guest%) waves=1/5 kills=4 score=40 '),Gs.lines[#Gs.lines])
assert(find(Hs.lines,'^result: failed %(guest%) waves=1/5 kills=4 score=40 '),Hs.lines[#Hs.lines])
assert(Gs.told[#Gs.told]=='Your EVE died.' and Hs.told[#Hs.told]=="Your partner's EVE died.",Hs.told[#Hs.told])
assert(Gs.sent[#Gs.sent]:find(string.format('^g %%d+ %d dead ',run)),Gs.sent[#Gs.sent])
-- The lines go on through the 10 s result, then stop.
round(41)
was=#Hs.sent+#Gs.sent
round(8)
assert(#Hs.sent+#Gs.sent==was and not state(Hs) and not state(Gs))

-- His death: failed (host), each side's words.
local function running()
    pair()
    local byte=host_start()
    round(30)
    assert(state(Hs).phase=='wave' and state(Gs).phase=='wave')
    return byte
end
running()
Hs.dying=true
round(5)
assert(Hs.told[#Hs.told]=='Your EVE died.' and Gs.told[#Gs.told]=="Your partner's EVE died.",Gs.told[#Gs.told])
-- A host stop: his words, hers say her partner left.
running()
on(Hs,function() return Hs.run.command('stop') end)
round(2)
assert(Hs.told[#Hs.told]=='Stopped with coop nightop stop.' and Gs.told[#Gs.told]=='Your partner left the run.')
assert(find(Gs.lines,'^result: aborted %(mate%) '),Gs.lines[#Gs.lines])
-- Her travel: her map change, his line says she left.
running()
Gs.map='/Game/Art/BG/WorldMap/Level_P/F03.F03'
round(2)
assert(Gs.told[#Gs.told]=='Ended by a map change or a load.' and Hs.told[#Hs.told]=='Your partner left the run.')
assert(find(Hs.lines,'^result: aborted %(mate%) '),Hs.lines[#Hs.lines])
-- He leaves the session: her link at none ends hers at once; his ends once her line has been still for 5 s.
running()
Gs.link='link=none lobby=0'
round(1)
assert(Gs.told[#Gs.told]=='The link to your partner was lost.' and find(Gs.lines,'^result: aborted %(lost%) '))
round(16) -- Her last line came 0 to 3 ticks before the link went (one a second at least).
assert(not find(Hs.lines,'^result: '),'Her line still under 5 s: not yet')
round(5)
assert(find(Hs.lines,'^result: aborted %(lost%) ') and Hs.told[#Hs.told]=='The link to your partner was lost.')
-- Her game stops ticking (a load): his run ends as lost 5 s later; a host whose link reads none ends at once.
running()
round(16,Hs)
assert(not find(Hs.lines,'^result: '))
round(5,Hs)
assert(find(Hs.lines,'^result: aborted %(lost%) '))
running()
Hs.link='link=none lobby=0'
round(1)
assert(find(Hs.lines,'^result: aborted %(lost%) '),Hs.lines[#Hs.lines])
-- His game stops ticking (a hitch, no load): hers ends as lost 5 s later, and her abort line ends his as lost too.
running()
round(21,Gs)
assert(Gs.told[#Gs.told]=='The link to your partner was lost.' and find(Gs.lines,'^result: aborted %(lost%) '))
round(1)
assert(find(Hs.lines,'^result: aborted %(lost%) ') and Hs.told[#Hs.told]=='The link to your partner was lost.',
    Hs.lines[#Hs.lines])
-- A third player passes the handshake mid-run: the native part sends no night line past 2 players, so each run ends at
-- once with the reason said (not as a lost link).
do
running()
Hs.members='\nmember=2 0 1 0 0 40 Kaanta\nmember=3 1 1 0 0 40 Lucas'
Gs.members='\nmember=1 0 1 0 0 40 Me\nmember=3 1 1 0 0 40 Lucas'
round(1)
local PAIR='Night Operation does not run in a session of more than 2 players.'
assert(find(Hs.lines,'^result: aborted %(crowd%) ') and find(Gs.lines,'^result: aborted %(crowd%) '),
    Hs.lines[#Hs.lines])
assert(Hs.told[#Hs.told]==PAIR and Gs.told[#Gs.told]==PAIR,Gs.told[#Gs.told])
Hs.members,Gs.members=nil,nil
-- The pair's link with the third player is not made yet (linked 0): the host's count (players=, from its let line)
-- ends her run at once too, with the same words, never as lost.
running()
Hs.members='\nmember=2 0 1 0 0 40 Kaanta\nmember=3 1 1 0 0 40 Lucas\nplayers=3'
Gs.members='\nmember=1 0 1 0 0 40 Me\nmember=3 1 0 0 0 -1 Lucas\nplayers=3'
Hs.drop=1000
round(1)
assert(find(Gs.lines,'^result: aborted %(crowd%) ') and Gs.told[#Gs.told]==PAIR,Gs.lines[#Gs.lines])
Hs.members,Gs.members,Hs.drop=nil,nil,0
end

-- 10b. The down and the revive, with each side's life read (life=, our vitals in a session). Her death is a down: the
-- run goes on, both lines carry her time left, each side gets the cut mode's notice in its English, and coop nightop
-- says it. His interact key held next to her ghost fills his revive in 3 s (a release starts it over, and so does a
-- step away or the key alone); full, it rides his line and her game asks for the friend's revive once; up again, the
-- run goes on and he reads that she is back.
do
local ALIVE,DEAD='1 1600','3 0'
local function lives()
    running()
    Hs.life,Gs.life=ALIVE,ALIVE
    round(1)
end
local function fall(w) w.dying,w.life=true,DEAD end
local function rise(w) w.dying,w.life=false,ALIVE end
-- A kit of its own on a side (fr-FR): the card's title, and the settings it reads.
local function hud_of(w)
    local k={groups={},shown={},settings={ui_language='game'}}
    function k.add(name,_,build)
        local b={}
        function b.panel() end
        function b.text(_,_,str)
            local e={text=str}
            function e.set(t) e.text=t end
            function e.color() end
            return e
        end
        k.groups[name]=build(b)
    end
    function k.view(name) return k.groups[name] end
    function k.show(name,on) k.shown[name]=on==true end
    function k.off() return false end
    function k.paused() return false end
    function k.language() return 'fr-FR' end
    w.run.hud({kit=k,theme={text='text',grey='grey',teal='teal',warn='warn'},settings=k.settings})
    return k
end
game_words.UI_Night_Watching='Spectateur (jeu)' -- The game's own words for these two, its table loaded.
game_words.UI_Night_Message_RequestRevive_Receive='{Name} demande (jeu)'
lives()
local Hk,Gk=hud_of(Hs),hud_of(Gs)
fall(Gs)
round(5)
assert(Gk.groups.night.title.text:find('^Spectateur %(jeu%)  0:[23]%d$'),Gk.groups.night.title.text)
assert(Hk.groups.night.title.text:find('^Resuscitate %[F%]  0:[23]%d$'),Hk.groups.night.title.text)
assert(Hk.groups.night.line.text:find('^VAGUE 1/5 '),'The line stays the run\'s')
assert(not find(Gs.lines,'^result: ') and not find(Hs.lines,'^result: '),'A down ends nothing')
assert(find(Gs.lines,'^down %(life 3%): 30 s for a revive, 2 self revives left$'),Gs.lines[#Gs.lines])
assert(has(Gs.told,'Asked Me for a resuscitation.') and has(Hs.told,'Kaanta has requested resuscitation.'))
assert(has(Hs.told_fr,'Kaanta demande (jeu)') and has(Gs.told_fr,'Asked Me for a resuscitation.'),
    'The screen\'s notice in the game\'s words when it has them, the English one in English')
assert(has(Hs.lines,'Kaanta is down') and state(Gs).down>=28 and state(Gs).revives==2 and state(Hs).phase=='wave')
assert(Gs.sent[#Gs.sent]:find(string.format(' run %%d+ %%x+ %%x+ %%- 2[89] 0$')),Gs.sent[#Gs.sent])
-- The key alone, and near alone: nothing.
Hs.key=true
round(4)
assert(Hs.sent[#Hs.sent]:find(' 0 0$') and #Gs.revives==0,'Far from her ghost')
Hs.key,Hs.ghost=false,{X=Hs.eve_at.X+150,Y=Hs.eve_at.Y,Z=Hs.eve_at.Z-90}
round(4)
assert(Hs.sent[#Hs.sent]:find(' 0 0$') and #Gs.revives==0,'No key')
-- The interact action mapped to E in the input settings: E counts, F no longer does.
do
    local interact=StaticFindObject('/Script/Engine.Default__InputSettings').ActionMappings
    interact[1]=interact.of('Interaction_Key','E')
    Hs.key=true
    round(4)
    assert(Hs.sent[#Hs.sent]:find(' 0 0$') and #Gs.revives==0,'F is no interact key now')
    Hs.keyname='E'
    round(2)
    assert(Hs.sent[#Hs.sent]:find(' 0 [1-9]%d*$'),'The rebound key counts: '..Hs.sent[#Hs.sent])
    Hs.key,Hs.keyname,interact[1]=false,nil,interact.of('Interaction_Key','F')
    round(1)
    assert(Hs.sent[#Hs.sent]:find(' 0 0$'),'A release starts over')
    -- SB can empty these mappings (FUN_1423cf890): with no interact key named there, F counts again.
    local kept={interact[1],interact[2],interact[3]}
    interact[1],interact[2],interact[3]=nil,nil,nil
    Hs.key=true
    round(2)
    assert(Hs.sent[#Hs.sent]:find(' 0 [1-9]%d*$'),'No mapping: F counts: '..Hs.sent[#Hs.sent])
    Hs.key=false
    round(1)
    interact[1],interact[2],interact[3]=kept[1],kept[2],kept[3]
end
-- Half a hold, a release: it starts over.
Hs.key=true
round(6)
assert(Hs.sent[#Hs.sent]:find(' 0 50$'),Hs.sent[#Hs.sent])
assert(Hk.groups.night.title.text=='Resuscitate [F]  50 %' and Gk.groups.night.title.text=='Spectateur (jeu)  50 %')
Hs.key=false
round(1)
assert(has(Hs.lines,'revive of Kaanta stopped at 50 %') and Hs.sent[#Hs.sent]:find(' 0 0$') and #Gs.revives==0)
Gk.settings.ui_language='english'
round(1)
assert(Gk.groups.night.title.text:find('^Spectating  0:2%d$'),'ui_language=english: the game\'s English')
-- Up or down 1.2 m: too far.
Hs.key,Hs.ghost.Z=true,Hs.eve_at.Z-90+120
round(4)
assert(Hs.sent[#Hs.sent]:find(' 0 0$'),'Too high')
Hs.ghost.Z=Hs.eve_at.Z-90+50
round(12)
assert(has(Hs.lines,'revive of Kaanta: held for 3 s') and Hs.sent[#Hs.sent]:find(' 0 100$'),Hs.sent[#Hs.sent])
round(2)
assert(#Gs.revives==1 and Gs.revives[1]=='friend' and find(Gs.lines,'^revive asked %(friend%) after '),'Asked once')
Hs.key=false -- Full stays full while she is down.
round(4)
assert(#Gs.revives==1 and Hs.sent[#Hs.sent]:find(' 0 100$'))
rise(Gs)
round(3)
assert(has(Gs.lines,'up: revived (friend)') and has(Hs.lines,'Kaanta is up again'),Gs.lines[#Gs.lines])
assert(Hs.told[#Hs.told]=='Kaanta has joined the game.' and not state(Gs).down and state(Gs).phase=='wave')
assert(Hs.told[#Hs.told-1]=='You revived Kaanta.','His hold was full: his revived notice')
assert(Hs.sent[#Hs.sent]:find(' 0 0$') and Gs.sent[#Gs.sent]:find(' 0 0$'),'Both lines: nobody down')
assert(Hk.groups.night.title.text=='OPÉRATION NOCTURNE' and Gk.groups.night.title.text=='NIGHT OPERATION (Normal)')
assert(not find(Gs.lines,'^result: ') and not find(Hs.lines,'^result: '))
-- His own revive (coop nightop revive): the level's count a run, one call a down; refused while he is up, and once
-- none is left. His game's refusal is logged once and spends none.
assert(select(2,on(Hs,function() return Hs.run.command('revive') end))=='your EVE is not down')
fall(Hs)
round(5)
assert(has(Gs.told,'Me has requested resuscitation.') and state(Hs).down)
-- His body 4 m down, falling (no floor under it): refused, nothing spent. On a floor 3 m across, it may go.
Hs.eve_at.mode,Hs.eve_at.Z=3,Hs.eve_at.Z-400
round(2)
local okr,said=on(Hs,function() return Hs.run.command('revive') end)
assert(not okr and said=='no revive: your EVE lies 0.0 m across and 4.0 m up or down from where she last walked '
    ..'(at most 2 m and 1 m)' and state(Hs).revives==2 and #Hs.revives==0,said)
assert(has(Hs.lines,'revive not asked (self): '..said:sub(12)))
Hs.eve_at.mode,Hs.eve_at.Z,Hs.eve_at.X=nil,Hs.eve_at.Z+400,Hs.eve_at.X+300
round(1)
Hs.revive_no='a respawn or a warp is under way'
okr,said=on(Hs,function() return Hs.run.command('revive') end)
assert(not okr and said=='no revive: a respawn or a warp is under way' and state(Hs).revives==2,said)
assert(has(Hs.lines,'revive not asked (self): a respawn or a warp is under way'))
Hs.revive_no=nil
okr,said=on(Hs,function() return Hs.run.command('revive') end)
assert(okr and said=='revive asked: 1 self revives left in this run',said)
okr,said=on(Hs,function() return Hs.run.command('revive') end)
assert(not okr and said=='a revive is under way: its result follows in this log',said)
rise(Hs)
round(3)
assert(has(Hs.lines,'up: revived (self)') and Gs.told[#Gs.told]=='Me has joined the game.')
assert(not has(Gs.told,'You revived Me.'),'His own revive is not hers')
fall(Hs)
round(5)
assert(on(Hs,function() return Hs.run.command('revive') end))
rise(Hs)
round(3)
fall(Hs)
round(5)
assert(select(2,on(Hs,function() return Hs.run.command('revive') end))=='no self revive left in this run')
assert(not find(Hs.lines,'^result: '))
-- Both down: his run ends as failed (both) once both downs held 6 s (her line does not show a call of hers, which has
-- 5 s to bring her up, then a line to say so), and hers by his line, each panel with the game's own all-dead line.
fall(Gs)
round(5)
assert(not find(Hs.lines,'^result: '),'Not yet: a call of hers may still land')
round(24)
assert(find(Hs.lines,'^result: failed %(both%) ') and find(Gs.lines,'^result: failed %(both%) '),Hs.lines[#Hs.lines])
assert(Hk.groups.night_result.sub.text=='Tous morts (jeu)' and Gk.groups.night_result.sub.text=='All players have died.',
    Gk.groups.night_result.sub.text) -- Hers with ui_language=english.
assert(Hs.sent[#Hs.sent]:find(' failed:both normal 0 0$'),Hs.sent[#Hs.sent])
-- His full hold made her friend call, then he goes down: no both while it lands. She is up and the run goes on.
lives()
fall(Gs)
round(5)
Hs.key,Hs.ghost=true,{X=Hs.eve_at.X+150,Y=Hs.eve_at.Y,Z=Hs.eve_at.Z-90}
round(14)
assert(#Gs.revives==1 and Gs.revives[1]=='friend' and state(Gs).down,'Her call is under way')
Hs.key=false
fall(Hs)
round(8)
assert(state(Hs).down and not find(Hs.lines,'^result: '),Hs.lines[#Hs.lines])
rise(Gs)
round(3)
assert(has(Gs.lines,'up: revived (friend)') and has(Hs.lines,'Kaanta is up again') and state(Hs).down)
assert(not find(Hs.lines,'^result: ') and not find(Gs.lines,'^result: '))
-- Both down 4 s, then his own call: no both while it lands, past the 6 s. He is up and the run goes on.
lives()
fall(Hs)
round(5)
fall(Gs)
round(16)
assert(on(Hs,function() return Hs.run.command('revive') end))
round(12)
assert(state(Gs).down and not find(Hs.lines,'^result: '),Hs.lines[#Hs.lines])
rise(Hs)
round(3)
assert(has(Hs.lines,'up: revived (self)') and state(Gs).down and not find(Hs.lines,'^result: '))
-- 30 s down with no revive: the run ends as her death did before.
lives()
fall(Gs)
round(119)
assert(not find(Gs.lines,'^result: '),'Not yet')
round(4)
assert(find(Gs.lines,'^down 30 s with no revive: the run ends as a death$') and find(Gs.lines,'^result: failed %(guest%) '))
round(2)
assert(find(Hs.lines,'^result: failed %(guest%) ') and Hs.told[#Hs.told]=="Your partner's EVE died.")
-- A call keeps the down open up to 5 s past the 30 s, for its result.
lives()
fall(Gs)
round(117)
on(Gs,function() return Gs.run.command('revive') end)
round(10)
assert(not find(Gs.lines,'^result: '),'The call is still awaited')
rise(Gs)
round(2)
assert(has(Gs.lines,'up: revived (self)') and not find(Gs.lines,'^result: '))
-- Up with no revive asked (the death screen's respawn at a camp): the run ends as the death it was.
lives()
fall(Gs)
round(5)
rise(Gs)
round(3)
assert(has(Gs.lines,'up with no revive asked (a respawn at a camp): the run ends as a death'))
assert(find(Gs.lines,'^result: failed %(guest%) ') and find(Hs.lines,'^result: failed %(guest%) '))
-- A call with no up within 5 s did not take: no other call in this down (her own revive refused, his full hold asks
-- nothing), and her getting up later is the camp respawn, a death, with no revived notice for him.
lives()
fall(Gs)
round(5)
assert(on(Gs,function() return Gs.run.command('revive') end))
round(20)
assert(has(Gs.lines,'revive (self) did not take: not up 5 s after the call'),Gs.lines[#Gs.lines])
okr,said=on(Gs,function() return Gs.run.command('revive') end)
assert(not okr and said=='this down had its revive call, which did not take' and state(Gs).revives==1,said)
Hs.key,Hs.ghost=true,{X=Hs.eve_at.X+150,Y=Hs.eve_at.Y,Z=Hs.eve_at.Z-90}
round(14)
assert(Hs.sent[#Hs.sent]:find(' 0 100$') and #Gs.revives==1,'No other call')
rise(Gs)
round(3)
assert(has(Gs.lines,'up after a revive that did not take (a respawn at a camp): the run ends as a death'))
assert(find(Gs.lines,'^result: failed %(guest%) ') and find(Hs.lines,'^result: failed %(guest%) '))
assert(not has(Hs.lines,'Kaanta is up again') and not has(Hs.told,'You revived Kaanta.'))
-- Wave 2's heal skips her downed EVE; his still goes.
lives()
for k=1,2 do
    local found_k,n=string.format('^wave %d find %%+2%%.5 s',k),0
    while not (find(Hs.lines,found_k) and find(Gs.lines,found_k)) do
        round()
        n=n+1
        assert(n<400,'Wave '..k..' on both')
    end
    if k==2 then
        fall(Gs)
        round(5)
    end
    local heals=count('BPL:CreateSBZoneEvent')
    kill_all(Hs,k)
    kill_all(Gs,k)
    round(3)
    if k==2 then
        assert(has(Gs.lines,'heal after wave 2: skipped (our EVE is down)')
            and has(Hs.lines,'heal after wave 2: asked'),Gs.lines[#Gs.lines])
        assert(count('BPL:CreateSBZoneEvent')==heals+1,'His heal only')
    end
end
-- Her stop while she is down: he reads that she left the run, not that she is up again.
lives()
fall(Gs)
round(5)
assert(on(Gs,function() return Gs.run.command('stop') end))
round(2)
assert(find(Hs.lines,'^result: aborted %(mate%) ') and Hs.told[#Hs.told]=='Your partner left the run.')
assert(not has(Hs.lines,'Kaanta is up again') and not has(Hs.told,'Kaanta has joined the game.'))
-- revive=off on her side (the default): her death ends both runs at once, as with no revive.
lives()
Gs.settings.revive=false
fall(Gs)
round(5)
assert(not find(Gs.lines,'^down ') and find(Gs.lines,'^result: failed %(guest%) ')
    and find(Hs.lines,'^result: failed %(guest%) '),Gs.lines[#Gs.lines])
-- No self revive at nightmare, and none in a solo run (its death ends it, as before).
pair()
host_start('nightmare')
round(30)
assert(has(Gs.told,'Me started Night Operation (Nightmare). It begins in 5 s.'),'Her notice names his level')
Hs.life,Gs.life=ALIVE,ALIVE
round(1)
fall(Gs)
round(5)
assert(select(2,on(Gs,function() return Gs.run.command('revive') end))=='no self revive left in this run')
assert(select(2,on(Gs,function() return Gs.run.command('revive','x') end))==USE)
bodies={}
local solo=Run.new({log=function() end,status=status,paused=function() return false end,store=store})
ok,message=solo.command('start')
assert(ok,message)
assert(select(2,solo.command('revive'))=='a solo run has no revive: a death ends it')
solo.command('stop')
assert(select(2,solo.command('revive'))=='no Night Operation run')
assert(#violations==0,violations[1])
end

-- Her checks, in order, each refusal word said to him as a notice; his run is dropped with no result.
local function refused_with(text_want,setup)
    pair()
    setup()
    host_start()
    round(3)
    assert(Hs.told[#Hs.told]==text_want,tostring(Hs.told[#Hs.told]))
    assert(not state(Hs) and not find(Hs.lines,'^result: '),'Dropped, no result')
end
refused_with('Kaanta cannot join the run: not on a co-op save.',function()
    Gs.slot='slot=main index=0 marker=0'
    Gs.map='/Game/Art/BG/WorldMap/Level_P/F03.F03' -- The slot is checked first.
end)
refused_with('Kaanta cannot join the run: on another map.',function()
    Gs.map='/Game/Art/BG/WorldMap/Level_P/F03.F03'
    Gs.eve_at={X=7000,Y=0,Z=1000}
end)
refused_with('Kaanta cannot join the run: more than 50 m from you.',function() Gs.eve_at={X=5001,Y=0,Z=1000} end)
refused_with('Kaanta cannot join the run: enemies or people within 40 m.',function()
    on(Gs,function() monster(50110,{X=3000,Y=0,Z=1000},0,true) end)
end)
refused_with('Kaanta cannot join the run: already in a run.',function() -- Paused: busy, and no body read.
    Gs.paused=true
    on(Gs,function() monster(50110,{X=3000,Y=0,Z=1000},0,true) end)
end)
assert(#violations==0,violations[1])
refused_with('Kaanta cannot join the run: already in a run.',function() -- Her shop's screen runs: its seeds are out.
    shop_line='nightshop=off'
    on(Gs,function() assert(Gs.run.command('shop')) end)
end)
shop_line=nil
refused_with('Kaanta cannot join the run: monsters of an earlier run are still there.',function()
    on(Gs,function() monster(50110,{X=9000,Y=0,Z=0},W.key(byte1,1,0),false).st=1 end)
end)
assert(find(Gs.lines,string.format('^ask for run 0x%02X refused: taken; census: ',byte1)))
-- A byte she found taken: his next run skips it for the rest of this Lua load.
local again=host_start()
assert(again~=byte1,'The taken byte skipped')
round(2)
assert(state(Hs).phase=='countdown')
-- Busy: her run of the last ask is still on (his end never reached her), and he asks again.
running()
kill_all(Hs,1) -- Nobody living near him: he may start again.
Hs.drop=1000
T=T+1 -- A second later, so another run byte: his first run's bodies read key 0, and the census cannot skip it.
on(Hs,function() Hs.run.command('stop'); assert(Hs.run.command('start')) end)
T,Hs.drop=T-1,0
round(2)
assert(Hs.told[#Hs.told]=='Kaanta cannot join the run: already in a run.',tostring(Hs.told[#Hs.told]))
round(20)
assert(find(Gs.lines,'^result: aborted %(lost%) '),'Her old run: lost')
-- No answer for 5 s: dropped, said as no answer; the ask went once a second.
pair()
host_start()
round(19,Hs)
assert(state(Hs) and state(Hs).phase=='ask')
round(1,Hs)
assert(Hs.told[#Hs.told]=='Kaanta cannot join the run: no answer.' and not state(Hs) and #Hs.sent==5,#Hs.sent)
-- Her ask is dropped too when his countdown never comes.
pair()
host_start()
round(1)
Hs.drop=1000
round(20)
assert(not state(Gs) and find(Gs.lines,'dropped: no countdown from the host'),Gs.lines[#Gs.lines])
-- A line that fails the codec is logged as refused and changes nothing.
pair()
host_start()
round(1)
Gs.night='h 1 1 dance'
round(1,Gs)
assert(has(Gs.lines,'night in: h 1 1 dance (refused)'))
-- So is a host ask that names a solo challenge in place of the level: only a challenge marked coop goes on the line.
for _,word in ipairs({'targets','swarm'}) do
    pair()
    host_start()
    round(1,Hs)
    local ask=Hs.sent[1]:gsub(' normal 0 0$',' '..word..' 0 0')
    assert(ask:find(' '..word..' 0 0$'),ask)
    Gs.night=ask
    round(2,Gs)
    assert(has(Gs.lines,'night in: '..ask..' (refused)') and not find(Gs.lines,'^join:') and #Gs.sent==0,Gs.lines[1])
end
-- A status not read for a tick ends nothing: not his ask, not hers, not a run on either side.
pair()
host_start()
unread=true
round(1,Hs)
unread=false
round(1)
unread=true
round(1,Gs)
unread=false
round(2)
assert(state(Hs) and state(Gs) and state(Hs).phase=='countdown' and state(Gs).phase=='countdown',Gs.lines[#Gs.lines])
round(28)
unread=true
round(1)
unread=false
round(3)
assert(state(Hs).phase=='wave' and state(Gs).phase=='wave' and not find(Hs.lines,'^result: ')
    and not find(Gs.lines,'^result: '),'Still on')
-- Her stop while she waits for his countdown (his lines lost on the way): her line says abort, so his run ends at once
-- as her leaving, before any spawn; hers ends with her own words.
pair()
run=host_start()
round(1)
Hs.drop=1000
round(1)
assert(state(Hs).phase=='countdown' and state(Gs).phase=='ask')
assert(on(Gs,function() return Gs.run.command('stop') end))
round(2)
assert(find(Gs.lines,'^result: aborted %(stop%) waves=0/5 '),Gs.lines[#Gs.lines])
assert(Gs.told[#Gs.told]=='Stopped with coop nightop stop.',tostring(Gs.told[#Gs.told]))
assert(Gs.sent[#Gs.sent]:find(string.format('^g %%d+ %d abort 0 0 0 stop 0 0$',run)),Gs.sent[#Gs.sent])
assert(find(Hs.lines,'^result: aborted %(mate%) waves=0/5 '),Hs.lines[#Hs.lines])
assert(Hs.told[#Hs.told]=='Your partner left the run.' and #Hs.bodies==0,tostring(Hs.told[#Hs.told]))
-- A success on both screens: one score and one time, though her round trip (2 s) moves her clock on; each wave's
-- clear and heal on both sides, the last wave's clear too. Each game credits its own wallet with the same points and
-- says so; no run before this one (deaths, stops, travels, lost links, refusals) credited any.
assert(not files['coop-night-76561198000000001-4.txt'] and not files['coop-night-76561198000000002-4.txt'],
    'Nothing for an end that is not a success or a time up')
local function both_succeed(level)
    pair()
    Gs.rtt=2000
    host_start(level)
    for k=1,5 do
        local found_k,n=string.format('^wave %d find %%+2%%.5 s',k),0
        while not (find(Hs.lines,found_k) and find(Gs.lines,found_k)) do
            round()
            n=n+1
            assert(n<400,'Wave '..k..' on both')
        end
        kill_all(Hs,k)
        kill_all(Gs,k)
        round(3)
    end
    round(2)
end
both_succeed()
local hr,gr=find(Hs.lines,'^result: '),find(Gs.lines,'^result: ')
assert(hr and hr:find('^result: success waves=5/5 kills=20 score=%d+ time='),hr)
assert(gr and gr:match('^(.- time=%S+)')==hr:match('^(.- time=%S+)'),gr)
local score=tonumber(hr:match(' score=(%d+) '))
local points=math.min(score//25,42)
assert(points>0)
for _,w in ipairs({Hs,Gs}) do
    for k=1,5 do assert(has(w.told,string.format('Night Operation: wave %d cleared.',k)),k) end
    assert(find(w.lines,'^heal after wave 2: ') and find(w.lines,'^heal after wave 4: '),'Both heals')
    assert(files[w.wallet]==points..'\n',w.wallet)
    assert(has(w.lines,string.format('credit +%d = %d (score %d, %s)',points,points,score,w.wallet)))
    assert(w.told[#w.told]==string.format('Night Operation: +%d points, %d in all.',points,points),w.told[#w.told])
    -- The bests are solo runs: a co-op success writes none, on either side.
    assert(has(w.lines,'record: not kept (a co-op run)') and w.writes==nil,w.lines[#w.lines])
end
assert(#violations==0,violations[1])
-- A credit that fails is a notice, and his end line still goes: his wallet's save raises, hers is not written.
faults[Hs.wallet],faults[Gs.wallet]='raise','disk full'
both_succeed()
faults[Hs.wallet],faults[Gs.wallet]=nil,nil
assert(find(Hs.lines,'^result: success ') and find(Gs.lines,'^result: success '))
assert(has(Hs.lines,'STOP: points: wallet on fire') and Hs.sent[#Hs.sent]:find('^h %d+ %d+ %d+ end '),Hs.sent[#Hs.sent])
assert(has(Gs.lines,'no points: points not written: disk full'),Gs.lines[#Gs.lines])
for _,w in ipairs({Hs,Gs}) do
    assert(w.told[#w.told]=='Night Operation: the points could not be saved. UE4SS.log says why.',w.told[#w.told])
    assert(files[w.wallet]==points..'\n','Its wallet unchanged')
end
assert(#violations==0,violations[1])
-- Her run hears no line of his countdown (all lost on the way), then his first wave and his success: it follows them
-- to the end, and earns nothing. His ask line, changed field by field, stands for his later lines.
pair()
host_start()
round(1)
Hs.drop=1000
round(1)
assert(state(Hs).phase=='countdown' and state(Gs).phase=='ask')
local his=W.decode_host(Hs.sent[1])
his.n,his.phase,his.wave,his.rt=50,'wave',1,1000
Gs.night=W.encode_host(his)
round(1,Gs)
assert(state(Gs).phase=='wave',Gs.lines[#Gs.lines])
his.n,his.phase,his.rt,his.score,his.outcome=51,'end',2000,500,'success'
Gs.night=W.encode_host(his)
round(1,Gs)
assert(find(Gs.lines,'^result: success '),Gs.lines[#Gs.lines])
assert(Gs.lines[#Gs.lines]=='no points: this run did not go through its countdown',Gs.lines[#Gs.lines])
assert(files[Gs.wallet]==points..'\n','Her wallet unchanged')
-- The host's level: his line carries hard, her run takes it, both worlds spawn the six Antlions of its wave 1 on the
-- same spots, one score and one time end both runs, and each game credits its own wallet at hard's 150 %.
do
    both_succeed('hard')
    assert(Hs.sent[1]:find(' hard 0 0$') and find(Gs.lines,' level hard; census: '),Hs.sent[1])
    local spots={}
    for _,m in ipairs(Hs.bodies) do if select(2,W.decode(m.key))==1 then spots[m.key]=m.at.X..','..m.at.Y end end
    local n=0
    for _,m in ipairs(Gs.bodies) do
        if select(2,W.decode(m.key))==1 then
            n=n+1
            assert(spots[m.key]==m.at.X..','..m.at.Y,'The same key on the same spot')
        end
    end
    assert(n==6,n)
    hr,gr=find(Hs.lines,'^result: '),find(Gs.lines,'^result: ')
    assert(hr:find('^result: success waves=5/5 kills=30 score=%d+ .* challenge=night_hard ') and gr
        and gr:match('^(.- time=%S+)')==hr:match('^(.- time=%S+)'),hr)
    local hard_score=tonumber(hr:match(' score=(%d+) '))
    local got=math.min(hard_score,W.most(W.LEVEL.hard))*150//2500
    for _,w in ipairs({Hs,Gs}) do
        assert(files[w.wallet]==(points+got)..'\n',w.wallet)
        assert(w.told[#w.told]==string.format('Night Operation: +%d points, %d in all.',got,points+got),w.told[#w.told])
    end
    points=points+got
    assert(#violations==0,violations[1])
end
-- The Shooting Range for two: her coop challenge range refuses (the host starts it); his starts the ask and his line
-- carries range in place of a level; her join line names the challenge and her run takes its waves; each notice names
-- it; the same dummies on the same spots around his start point in both worlds, with no aggro; a kill in her world
-- scores once for both cards and the round waits for his copies too; a success ends both runs with one score and one
-- time, credits no points and keeps no best on either side; each result shows the best its own PC keeps.
do
    pair()
    Hs.records,Gs.records='best_range=1250 37\n','best_range=1100 45\n'
    spawn_ai,calls=false,{} -- The dummies come with no controller.
    local ok3,text3=on(Gs,function() return Gs.run.challenge('range') end)
    assert(not ok3 and text3=='the host starts a co-op run',text3)
    ok3,text3=on(Hs,function() return Hs.run.challenge('range') end)
    local byte=tonumber(text3:match('run 0x(%x+)'),16)
    assert(ok3 and text3==string.format('Shooting Range: waiting for Kaanta to join (run 0x%02X)',byte),text3)
    round(2)
    assert(Hs.sent[1]:find(' range 0 0$'),Hs.sent[1])
    assert(find(Gs.lines,string.format('^join: run 0x%02X seed 0x%08X at 0,0,1000 yaw 30 map %%S+ challenge range; '
        ..'census: ',byte,W.seed(T,byte))),Gs.lines[2])
    assert(Hs.told[#Hs.told]=='Shooting Range starts in 5 s.',Hs.told[#Hs.told])
    assert(Gs.told[#Gs.told]=='Shooting Range: Me started the challenge. It begins in 5 s.',Gs.told[#Gs.told])
    local function score(w)
        local _,t=on(w,function() return w.run.command() end)
        return tonumber(t:match(' challenge range: %a+, wave %d/3, run time %-?%d+ s, score (%d+),'))
    end
    local range=require('online.modes.nightop.challenges').find('range')
    for k=1,3 do
        local found_k,n=string.format('^wave %d find %%+1 s',k),0
        while not (find(Hs.lines,found_k) and find(Gs.lines,found_k)) do
            round()
            n=n+1
            assert(n<400,'Range round '..k..' on both')
        end
        local spots,m={},0
        for _,b in ipairs(Hs.bodies) do if select(2,W.decode(b.key))==k then spots[b.key]=b end end
        for _,b in ipairs(Gs.bodies) do
            if select(2,W.decode(b.key))==k then
                local a=spots[b.key]
                local d=math.sqrt(b.at.X^2+b.at.Y^2)/100
                assert(a and a.at.X==b.at.X and a.at.Y==b.at.Y and b.id==40010 and a.id==40010,'The same dummy spot')
                assert(math.abs(d-15)<1e-6 or math.abs(d-20)<1e-6,d)
                m=m+1
            end
        end
        assert(m==#range.waves[k].ids,m)
        kill_all(Gs,k)
        round(3)
        local want=40*({3,7,12})[k] -- 40 a dummy, each scored once.
        assert(score(Hs)==want and score(Gs)==want,score(Hs))
        assert(not find(Hs.lines,string.format('^wave %d/3 ',k+1)),'Round '..k..' waits for his copies')
        kill_all(Hs,k)
        round(3)
        assert(k==3 or score(Hs)==want,'His copies of her kills score nothing more') -- After round 3: the result.
    end
    round(2)
    local hr,gr=find(Hs.lines,'^result: '),find(Gs.lines,'^result: ')
    assert(hr and hr:find('^result: success waves=3/3 kills=12 score=%d+ .* challenge=range best=1250/37 kept$'),hr)
    assert(gr and gr:match('^(.- time=%S+)')==hr:match('^(.- time=%S+)') and gr:find(' best=1100/45 kept$'),gr)
    assert(tonumber(hr:match(' score=(%d+) '))>480,'12 dummies and the time left')
    for _,w in ipairs({Hs,Gs}) do
        assert(has(w.lines,'record: not kept (a co-op run)') and w.writes==nil,w.lines[#w.lines])
        assert(files[w.wallet]==points..'\n' and not find(w.lines,'^credit ') and not find(w.lines,'^no points'),
            w.wallet)
        assert(has(w.told,'Shooting Range: wave 3 cleared.'),w.told[#w.told])
    end
    assert(count('Damage:ReportDamageEvent')==0 and count('M:SpawnDefaultController')==0,'No aggro')
    spawn_ai=true
    assert(#violations==0,violations[1])
end

-- Shared waves. Her status as the shared fight writes it: its line on as the guest, the pilot's line on.
local FIGHT='fight=on mode=on role=guest pairs=4 claims=0 corrections=0 kills=0 floored=0 desync=0 unpaired=0 maxhp=0'
local PILOT='pilot=on piloted=4 owned=0 drawn=4'
local function body(w,key) for _,m in ipairs(w.bodies) do if m.key==key then return m end end end
local function kill(w,key) local m=body(w,key); m.st,m.ctl=3,nil end
local function lines_of(w,pattern)
    local n=0
    for _,l in ipairs(w.lines) do n=n+(l:find(pattern) and 1 or 0) end
    return n
end
-- Wave 1 found on both sides and both aggro rounds past, her fight and pilot lines as given. gone: the host's copy of
-- that slot is gone before his find (his spawn failed), so his line lacks its key. Once found, her copy of slot 3
-- goes 60 m from the start and 50 m from her EVE (the stuck rule's case).
local function shared(fight,pilot,gone)
    pair()
    Gs.fight=fight and pilot and fight..'\n'..pilot or fight or pilot
    local byte=host_start()
    local n=0
    while #Hs.bodies<4 or #Gs.bodies<4 do
        round()
        n=n+1
        assert(n<60,'Wave 1 on both')
    end
    if gone then table.remove(Hs.bodies,gone+1).freed=true end
    n=0
    while not (find(Hs.lines,'^wave 1 find %+1 s') and find(Gs.lines,'^wave 1 find %+1 s')) do
        round()
        n=n+1
        assert(n<10,'Found on both')
    end
    body(Gs,W.key(byte,1,3)).at={X=-6000,Y=0,Z=1000}
    round(40-n)
    assert(state(Hs).phase=='wave' and state(Gs).phase=='wave')
    return byte
end
local function skipped(w,key) return lines_of(w,'^aggro '..string.format('0x%08X',key)..': left to the pilot$') end
local function aggroed(w,key) return lines_of(w,'^aggro '..string.format('0x%08X',key)..': damage ') end
local function moved(w,key) return lines_of(w,'^moved '..string.format('0x%08X',key)..' ') end
-- On: his line names his four keys; she leaves each one's aggro and stuck moves to the pilot, one line a key though
-- both aggro timers and several stuck checks fired; he still pushes his own; her adopt rule stays.
run=shared(FIGHT,PILOT)
assert(Hs.sent[#Hs.sent]:find(string.format('^h %%d+ %d %d wave 1 %%d+ 0 0 0 f ',run,W.seed(T,run))),Hs.sent[#Hs.sent])
for slot=0,3 do
    local key=W.key(run,1,slot)
    assert(skipped(Gs,key)==1 and aggroed(Gs,key)==0 and aggroed(Hs,key)==1,slot)
end
assert(moved(Gs,W.key(run,1,3))==0 and not find(Gs.lines,'^written off '),'No stuck move on a piloted key')
-- The pilot off or drawing no copy (her world fights her copies itself), or her fight line not on as the guest: the
-- solo rules.
for _,case in ipairs({{FIGHT,'pilot=off why=host'},{FIGHT,'pilot=on piloted=0 owned=0 drawn=0'},{'fight=off',PILOT},
    {'fight=waiting mode=on why=starting',PILOT},{FIGHT,nil},{nil,PILOT}}) do
    run=shared(case[1],case[2])
    for slot=0,3 do
        local key=W.key(run,1,slot)
        assert(skipped(Gs,key)==0 and aggroed(Gs,key)==1,tostring(case[1])..' '..tostring(case[2]))
    end
    assert(moved(Gs,W.key(run,1,3))==1,'The stuck rule on her far copy')
end
-- A key his line lacks (his copy of slot 0 never found): hers keeps the solo rules, the others go to the pilot.
run=shared(FIGHT,PILOT,0)
assert(Hs.sent[#Hs.sent]:find(string.format('^h %%d+ %d %d wave 1 %%d+ 0 0 0 e ',run,W.seed(T,run))),Hs.sent[#Hs.sent])
assert(skipped(Gs,W.key(run,1,0))==0 and aggroed(Gs,W.key(run,1,0))==1)
for slot=1,3 do assert(skipped(Gs,W.key(run,1,slot))==1 and aggroed(Gs,W.key(run,1,slot))==0,slot) end
-- The pilot turns off mid-run: her stuck rule takes the far copy back at its next check.
run=shared(FIGHT,PILOT)
Gs.fight=FIGHT..'\npilot=stopped'
round(14)
assert(moved(Gs,W.key(run,1,3))==1,'Back to the stuck rule')
-- A copy stuck in both worlds where no move works (the pilot holds hers where his is): he writes his off, the key
-- leaves his line, and she writes hers off, so the wave clears on both sides.
run=shared(FIGHT,PILOT)
local stuck=W.key(run,1,2)
body(Hs,stuck).at,body(Gs,stuck).at={X=-6000,Y=0,Z=1000},{X=-6000,Y=0,Z=1000}
teleport_ok=false
for _,slot in ipairs({0,1,3}) do
    kill(Hs,W.key(run,1,slot))
    kill(Gs,W.key(run,1,slot))
end
local n=0
repeat
    round()
    n=n+1
    h,g=state(Hs),state(Gs)
until n==160 or h.phase=='breather' and g.phase=='breather'
teleport_ok=true
local off='^written off '..string.format('0x%08X',stuck)..' '
assert(find(Hs.lines,off) and find(Gs.lines,off) and h.phase=='breather' and g.phase=='breather',g.phase)

-- One score for both. A death in both worlds in one tick (the engine's kill of a paired copy she took part in)
-- scores once; a key killed in her world alone scores once, through every line that carries it, and not again when
-- his copy dies later; his kills with her copies alive (she took no part: the engine leaves them) keep the wave open
-- until she kills them.
run=shared(FIGHT,PILOT)
local p=W.points(W.SCHEDULE[1].ids[1])
kill(Hs,W.key(run,1,0))
kill(Gs,W.key(run,1,0))
round(3)
h,g=state(Hs),state(Gs)
assert(h.score==p and h.kills==1 and g.score==p and g.kills==1,h.score)
kill(Gs,W.key(run,1,1))
was=#Gs.sent
round(12)
local carried=0
for i=was+1,#Gs.sent do carried=carried+(W.decode_mate(Gs.sent[i]).killed[W.key(run,1,1)] and 1 or 0) end
h=state(Hs)
assert(h.score==2*p and h.kills==2 and carried>=3,carried)
kill(Hs,W.key(run,1,1))
round(3)
h=state(Hs)
assert(h.score==2*p and h.kills==2,h.score)
kill(Hs,W.key(run,1,2))
kill(Hs,W.key(run,1,3))
round(40)
h,g=state(Hs),state(Gs)
assert(h.score==4*p and h.kills==4 and h.phase=='wave' and g.phase=='wave','Her two copies keep the wave open')
assert(moved(Gs,W.key(run,1,3))==1,'His kill gives her far copy back to her stuck rule')
-- No field of her line but its keys counts: a line with a new number and her up count changed scores nothing.
local mate=W.decode_mate(Gs.sent[#Gs.sent])
assert(mate and mate.state=='run' and mate.up==2,Gs.sent[#Gs.sent])
mate.n,mate.up=(mate.n+100)%65536,40
Hs.night=W.encode_mate(mate)
round(1,Hs)
assert(state(Hs).score==4*p and state(Hs).kills==4)
kill(Gs,W.key(run,1,2))
kill(Gs,W.key(run,1,3))
round(3)
h,g=state(Hs),state(Gs)
assert(h.score==4*p and h.kills==4 and h.phase=='breather' and g.phase=='breather' and g.score==4*p,h.phase)
for _,l in ipairs(Gs.sent) do assert(W.decode_mate(l),l) end -- Her line: keys and counts, no score.
assert(#violations==0,violations[1])

-- 11. A challenge's HUD on the fake kit (fr-FR), with coop-records.txt in memory: the panel 506 units high with five
-- rows; the challenge's name as the card's title; after a success that wrote its best, the record line and the Best
-- row; a stopped challenge's line and the best it kept; Night Operation's own best. With the kit off: the notices with
-- the challenge's name, the end notice, then the stop line or the record line.
do
    local C=require('online.modes.nightop.challenges')
    local file='best_night=500 300\n'
    local ch=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
        tell=function(build) told[#told+1]=build(Tx.en) end,
        records={read=function() return file end,write=function(text) file=text; return true end}})
    kit.groups,kit.shown,kit.is_off,kit.up,kit.away,kit.raise={},{},false,true,false,nil
    ch.hud({kit=kit,theme={text='text',grey='grey',teal='teal',warn='warn'},settings=settings})
    local g=kit.groups.night_result
    card,res=kit.groups.night.view,g.view
    assert(g.place.h==506 and g.panel[4]==506 and #res.rows==5,'The panel: 506 units, five rows')
    for i=1,5 do assert(res.rows[i].label.y==200+(i-1)*56 and res.rows[i].value.y==200+(i-1)*56,i) end
    local function tk(k) for _=1,k or 1 do gt=gt+0.25; ch.tick() end end
    local function start(word)
        bodies,lines,told={},{},{}
        ok,message=ch.challenge(word)
        assert(ok,message)
        return tonumber(message:match('%(run 0x(%x+)%)$'),16)
    end
    -- Wave k of the run found, then every body of it killed in one tick.
    local function round(run,k,n)
        local found=string.format('wave %d find +1 s: tracked %d/%d',k,n,n)
        for _=1,400 do
            if logged(found) then break end
            tk()
        end
        assert(logged(found),since(0))
        for _,m in ipairs(bodies) do
            local r,w=W.decode(m.key)
            if r==run and w==k then m.st,m.ctl=3,nil end
        end
        tk()
    end
    local targets=C.find('targets')
    local function win(run) for k=1,3 do round(run,k,#targets.waves[k].ids) end end
    -- Target Practice to a success: its name on the card, then the record line and the Best row.
    local run=start('targets')
    tk()
    assert(kit.shown.night and card.title.text=='Entraînement au tir' and card.line.text=='DÉBUT DANS 5',
        card.title.text)
    tk(20)
    assert(card.title.text=='Entraînement au tir' and card.line.text=='VAGUE 1/3  1:30  SCORE 0',card.line.text)
    win(run)
    local score,secs=C.best(file,'targets')
    assert(score and kit.shown.night_result and res.head.c=='teal' and res.sub.text=='Nouveau record personnel.',
        res.sub.text)
    local best=string.format('Record=%d  0:%02d',score,secs)
    local function row(i) return res.rows[i].label.text..'='..res.rows[i].value.text end
    assert(row(5)==best and row(1)=='Vagues terminées=3/3',row(5))
    assert(#told==0,'The kit is up: no notice')
    -- Stopped: the challenge's stop line, the best it kept.
    start('targets')
    tk(8)
    ok,message=ch.challenge('stop')
    tk()
    assert(res.sub.text=='Arrêtée avec coop challenge stop.' and row(5)==best and res.head.c=='warn',res.sub.text)
    -- Night Operation's panel: its own stop line and its own best.
    bodies,lines={},{}
    ok,message=ch.command('start')
    assert(ok,message)
    tk(2)
    assert(card.title.text=='OPÉRATION NOCTURNE',card.title.text)
    ch.command('stop')
    tk()
    assert(res.sub.text=='Arrêtée avec coop nightop stop.' and row(5)=='Record=500  5:00',row(5))
    -- The kit off: Antlion Swarm's notices with its name; the end and the stop line.
    kit.is_off=true
    run=start('swarm')
    assert(told[1]=='Antlion Swarm starts in 5 s.',tostring(told[1]))
    tk(20)
    assert(told[2]=='Antlion Swarm: wave 1/3.',tostring(told[2]))
    round(run,1,4)
    assert(told[3]=='Antlion Swarm: wave 1 cleared.',tostring(told[3]))
    ch.challenge('stop')
    assert(told[4]:find('^Operation Failed: 1/3 waves cleared, 4 kills, score 40, time %d:%d%d%.$'),told[4])
    assert(told[5]=='Stopped with coop challenge stop.' and #told==5,tostring(told[5]))
    -- A success that writes a best: the end notice, then the record line.
    file=''
    run=start('targets')
    win(run)
    assert(told[#told-1]:find('^Operation Successful: 3/3 waves cleared, 18 kills, score %d+, time 0:%d%d%.$'),
        told[#told-1])
    assert(told[#told]=='New personal best.' and C.best(file,'targets'),told[#told])
    kit.is_off=false
    -- The panel holds a success that wrote a best, then the kit goes off, then the HUD fails: each time the notices
    -- get the end and the record line.
    for _,cut in ipairs({function() kit.is_off=true end,function() kit.raise='boom' end}) do
        file=''
        run=start('targets')
        win(run)
        assert(kit.shown.night_result and #told==0,'The panel holds the result')
        cut()
        tk()
        kit.is_off,kit.raise=false,nil
        assert(told[1]:find('^Operation Successful: ') and told[2]=='New personal best.' and #told==2,
            tostring(told[2]))
    end
    assert(lines[#lines]=='STOP: HUD: boom',lines[#lines])
    assert(#violations==0,violations[1])
end

-- 12. The Shooting Range's board (online/modes/nightop/board.lua) beside the card on the fake kit (fr-FR): the cut
-- shooting test's widget made once, for the player controller, at the first tick of the run, its Score text in the
-- card's words and set only on a change (each round's kills, then the final score with the time bonus on the result
-- panel); collapsed while the game is paused and once the result's 10 s are over; collapsed with the kit off; never
-- made for another challenge; collapsed at coop off, during a run or in its result, and after a HUD error. One local
-- table: the main chunk is near Lua's 200 locals.
do
    local B={class='/Game/Art/UI/Widget/Test/WB_ShootingTrainingTest.WB_ShootingTrainingTest_C',shown={},texts={},
        made=0,range=require('online.modes.nightop.challenges').find('range')}
    local score=uobject('Score','TextBlock /Engine/Transient.WB_1.Score',
        {SetText=function(_,t) B.texts[#B.texts+1]=t.text end})
    B.widget=uobject('Board','WB_ShootingTrainingTest_C /Engine/Transient.WB_ShootingTrainingTest_C_1',{
        SetVisibility=function(_,v) B.shown[#B.shown+1]=v end,SetRenderTransformPivot=function() end,
        SetRenderScale=function() end,AddToViewport=function() end,RemoveFromParent=function() end},{Score=score})
    by_path[B.class]=uobject('WBClass','WidgetBlueprintGeneratedClass '..B.class,{})
    by_path['/Script/UMG.Default__WidgetBlueprintLibrary']=uobject('WBL','WidgetBlueprintLibrary',{
        Create=function(_,context,class,owner)
            assert(context==pc and class==by_path[B.class] and owner==pc,'CreateWidget for the player controller')
            B.made=B.made+1
            return B.widget
        end})
    FText=function(t) return {text=t} end
    B.ch=Run.new({log=function(text) lines[#lines+1]=text end,status=status,paused=function() return paused end,
        tell=function(build) told[#told+1]=build(Tx.en) end,records={read=function() return '' end,
        write=function() return true end}})
    kit.groups,kit.shown,kit.is_off,kit.up,kit.away,kit.raise={},{},false,true,false,nil
    B.ch.hud({kit=kit,theme={text='text',grey='grey',teal='teal',warn='warn'},settings=settings})
    card,res=kit.groups.night.view,kit.groups.night_result.view
    function B.tk(k) for _=1,k or 1 do gt=gt+0.25; B.ch.tick() end end
    bodies,lines,told,calls,spawn_ai={},{},{},{},false
    ok,message=B.ch.challenge('range')
    assert(ok and message:find('^Shooting Range starts in 5 s '),message)
    B.run=tonumber(message:match('%(run 0x(%x+)%)$'),16)
    B.tk()
    assert(B.made==1 and B.texts[1]=='SCORE 0' and B.shown[#B.shown]==3 and card.title.text=='Stand de tir',
        tostring(B.texts[1]))
    assert(logged('board: WB_ShootingTrainingTest shows the score'),since(0))
    B.tk(10)
    assert(#B.texts==1 and B.made==1,'No call without a change')
    -- Paused: collapsed; back: shown, with no new text.
    kit.away=true
    B.tk()
    assert(B.shown[#B.shown]==1 and not kit.shown.night,'Collapsed while paused')
    kit.away=false
    B.tk()
    assert(B.shown[#B.shown]==3 and #B.texts==1,'Shown again')
    for k=1,3 do
        local n=#B.range.waves[k].ids
        local found=string.format('wave %d find +1 s: tracked %d/%d',k,n,n)
        for _=1,400 do
            if logged(found) then break end
            B.tk()
        end
        assert(logged(found),since(0))
        for _,m in ipairs(bodies) do
            local r,w=W.decode(m.key)
            if r==B.run and w==k then m.st,m.ctl=3,nil end
        end
        B.tk()
        if k<3 then assert(B.texts[#B.texts]==string.format('SCORE %d',40*({3,7})[k]),B.texts[#B.texts]) end
    end
    B.final=tonumber(last():match(' score=(%d+) '))
    assert(last():find('^result: success waves=3/3 kills=12 .* challenge=range ') and B.final>480,last())
    B.tk()
    assert(kit.shown.night_result and B.texts[#B.texts]=='SCORE '..B.final,B.texts[#B.texts])
    B.tk(45)
    assert(not kit.shown.night_result and B.shown[#B.shown]==1,'Collapsed after the result')
    -- The kit off during a run: collapsed. Another challenge: no new widget, no text.
    ok,message=B.ch.challenge('range')
    B.tk()
    assert(B.shown[#B.shown]==3,'Shown for the next run')
    kit.is_off=true
    B.tk()
    assert(B.shown[#B.shown]==1,'Collapsed with the kit off')
    kit.is_off=false
    B.ch.challenge('stop')
    B.tk(45)
    B.before=#B.texts+#B.shown
    ok,message=B.ch.challenge('targets')
    B.tk(30)
    assert(B.made==1 and #B.texts+#B.shown==B.before,'Target Practice has no board')
    B.ch.challenge('stop')
    B.tk(45)
    -- coop off during a run, then in its result's 10 s: collapsed at once, as no tick comes after coop off.
    ok,message=B.ch.challenge('range')
    B.tk()
    assert(B.shown[#B.shown]==3,'Shown for a run')
    assert(B.ch.stop('coop off') and B.shown[#B.shown]==1,'Collapsed at coop off')
    B.tk()
    assert(kit.shown.night_result and B.shown[#B.shown]==3,'Shown with the result')
    assert(not B.ch.stop('coop off') and B.shown[#B.shown]==1,'Collapsed at coop off in the result')
    B.tk(45)
    -- A HUD error during a run: collapsed with the card, after its STOP line.
    ok,message=B.ch.challenge('range')
    B.tk()
    assert(B.shown[#B.shown]==3,'Shown for a run')
    kit.raise='boom'
    B.tk()
    kit.raise=nil
    assert(last()=='STOP: HUD: boom' and B.shown[#B.shown]==1 and not kit.shown.night,'Collapsed after a HUD error')
    B.ch.challenge('stop')
    spawn_ai=true
    assert(#violations==0,violations[1])
end
print('nightop_run_test ok')
