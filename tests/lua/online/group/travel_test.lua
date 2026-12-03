-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/group/travel.lua over fakes of the game, core/link.lua and online/partner/puppet.lua. The camp table: 120
-- travel camps, each on one of the 12 story worlds, no autosave volume, no camp of a developer test world and none that
-- leads to several worlds (together only: such a camp is never sent by the host's game nor accepted by the guest's).
-- The host's answer: its cache of the map's spawn points named after a camp of its world, built once a map and never
-- during a load, the 8 nearest its EVE first, or none with why (title, loading, nocamp, busy). The host's row in the
-- session list: its rules word on each change, its map and nearest camp at once on each map and once a minute at most,
-- from the same cache (read again a minute later when it found none). The guest's choice: the first camp of the answer
-- in her table under the host's world that her save has activated and that this game knows as a name (FNAME_Find, never
-- a new name; UE's trailing number split off), the next one after SB's refusal, 3 calls at most,
-- then the notices. Her activated camps come from the status line activated=<n>:<alias>,... (the native read):
-- without it, with activated=none:<why> or a list cut short, no offer, and every camp travel refused. With follow=true,
-- as main.lua passes it, the follow runs; without it the same refusals with a read: the follow is off. The offer: once
-- per host map change or once the host stands more than 150 m away on her map (follow_host=ask), the travel by itself
-- 5 s later with follow_key to cancel (always), nothing with off or with follow_key=none; no new offer for the place
-- the travel brought her to, and his next move offered again after it. On his map the press asks his game for his
-- spot (spot?), then SB's position warp next to him: refused within 5 m or with no distance to him (his ghost hidden).
-- A camp travel to his map asks his spot by itself 10 s after SB took it (the second hop); a camp travel whose host
-- came to her map meanwhile asks his spot in place of the camp. Every member's game answers each spot? once with its
-- last ground point in whole numbers, or none and why. go(id), the return's warp to a member. The guards, each refusing
-- on its own (silent, busy or failed), again right before the call; the solo areas on either side; the stuck warp; and
-- coop travel probe: solo, on a co-op save only, any of the 120 camps, only one the read lists, and for coop mxiii its
-- guards alone (ready: also the native warp, the 10 s after a travel SB took and the travel's fault) and a camp in no
-- table, without the activation read; coop travel spot, its spot warp's solo test; camps() for coop mxiii leave: the
-- read's travel camps in its order and the camp EVE respawns at, or why there is no read.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local W -- The world of one case.
local function uobject(t)
    t.type=function() return 'UObject' end
    t.IsValid=t.IsValid or function() return true end
    return t
end
EFindName={FNAME_Find=1}
FName=function(text,find)
    assert(find==EFindName.FNAME_Find,'never a new name')
    W.fnames[#W.fnames+1]=text
    local index=W.names[text] or 0
    return uobject({GetComparisonIndex=function() return index end,
        ToString=function() return index==0 and 'None' or text end})
end
FindAllOf=function(class)
    assert(class=='SBSpawnPoint',class)
    W.finds=W.finds+1
    local list={}
    for _,s in ipairs(W.spawns) do
        list[#list+1]=uobject({SpawnPointName=s[1],K2_GetActorLocation=function() return {X=s[2],Y=s[3],Z=s[4]} end})
    end
    return list
end
package.loaded['core.where']={me=function() return W.me end,world=function() return W.me~=nil,W.title==true end}
-- EVE while W.me is set: her movement mode (W.move, 1 Walking unless set), her place (W.eve_at, else W.me.at), her yaw
-- and her address (W.pawn). K2_TeleportTo keeps its place in W.k2 (W.k2_error raises, W.k2_refused answers false);
-- StopMovementImmediately counts in W.stopped.
package.loaded['core.player']={her=function()
    if not W.me then return nil end
    return uobject({GetAddress=function() return W.pawn or 1 end,
        CharacterMovement=uobject({MovementMode=W.move or 1,
            StopMovementImmediately=function() W.stopped=(W.stopped or 0)+1 end}),
        K2_TeleportTo=function(_,at,rot)
            if W.k2_error then error(W.k2_error) end
            W.k2={at=at,rot=rot}
            return not W.k2_refused
        end,
        K2_GetActorLocation=function() return W.eve_at or W.me.at end,
        K2_GetActorRotation=function() return {Yaw=W.yaw or 0} end})
end}
local Travel=require('online.group.travel')
local XION=Travel.WORLDS.Xion
local DEDA=Travel.WORLDS.DrownedEidosDistrict
local ENGINE='engine=on reason=pinned build 26123051 remote=3 1 peer'
local FIGHT='fight=on mode=on role=guest pairs=1 kills=0 bosses=off boss=0 battle=0 epoch=1/1/0'
local clock=0
local EVERY={} -- The native read with every travel camp activated.
for _,row in ipairs(Travel.CAMPS) do EVERY[#EVERY+1]=row[1] end
EVERY=#EVERY..':'..table.concat(EVERY,',')
local function world(change)
    W={mode='guest',linked=true,slot='slot=coop index=1 marker=1 saves=coop',travel='idle',calls=0,
        warp='idle',life={state=1,hp=1600},fight=FIGHT,me={at={X=0,Y=0,Z=0},map=DEDA},her_map=XION,ghost=nil,
        settings={follow_host='ask',follow_key={key='F7',name='F7'}},names={},fnames={},spawns={},finds=0,
        requests={},said={},logs={},paused=false,night=false,cutscene=false,camps=EVERY,follow=true,wheres={},
        rules={},mate={life=1,hp=1600,max_hp=1600,zone=1}}
    if change then change(W) end
    clock=0
    -- host(), member() and others() as core/link.lua gives them: W.host names the session's host ({id=}) and
    -- W.members the member lines; without W.members, the slot-0 member alone, linked as W.linked says.
    local function members() return W.members or {{id='2',slot=0,linked=W.linked}} end
    local link={mode=function() return W.mode end,friend=function() return 'Kaanta',W.linked,false end,
        host=function() return W.host end,members=members,
        member=function(id) for _,m in ipairs(members()) do if m.id==id then return m end end end,
        others=function()
            local n=0
            for _,m in ipairs(members()) do if m.linked then n=n+1 end end
            return n
        end,
        status=function()
            local engine=W.engine or ENGINE..' warp='..W.warp..' me=4242 travel='..W.travel..' travel_calls='..W.calls
            local camps=W.camps and 'activated='..W.camps..(W.rested and ' rested='..W.rested or '')..'\n' or ''
            return 'mod=v proto=12 steam=ready\nlink='..W.mode..' lobby=7\n'..W.slot..'\n'..engine..'\n'..camps
                ..'camps=9 Xion Xion_Camp_10:1\n' -- The link's own camps line (the host's answer): never the read.
        end,
        camps=function() return W.asked,W.answer end,spots=function() return W.spot_asked,W.spot end,
        -- The slot-0 member's vitals, a member's by her SteamID, our zone type (1 public unless set) and area.
        mate=function() return W.mate end,vitals=function(id) return W.vits and W.vits[id] end,
        zone=function() return W.zonetype or 1,W.area end,
        request=function(line) W.requests[#W.requests+1]=line; return true,'asked the native part: '..line end,
        life=function() return W.life end,fight=function() return W.fight end,match=function() return W.match end,
        -- The session list's where and rules (core/link.lua's, which ask only a change): each call kept.
        where=function(zone,camp)
            W.wheres[#W.wheres+1]=zone..(camp and ' '..camp or '')
            return W.refuse_where,W.refuse_where==false and 'not a word' or nil
        end,
        rules=function(word) W.rules[#W.rules+1]=word; return true end}
    local puppet={her_map=function() return W.her_map end,
        anchor=function() if W.ghost then return {X=W.ghost.X,Y=W.ghost.Y,Z=W.ghost.Z+220},W.ghost end end}
    -- Ghost slot k's puppet (W.ghosts[k]: {map=, feet=}), as main.lua's ghost(k) gives it.
    local function ghost(k)
        local g=W.ghosts and W.ghosts[k]
        if not g then return nil end
        return {her_map=function() return g.map end,anchor=function() return {X=g.feet.X,Y=g.feet.Y,Z=g.feet.Z+220},g.feet end}
    end
    return Travel.new({link=link,puppet=puppet,settings=W.settings,ghost=ghost,
        tell=function(build) W.said[#W.said+1]=build(T.en) end,
        name=function() return 'Kaanta' end,log=function(m) W.logs[#W.logs+1]=m end,
        paused=function() return W.paused end,night=function() return W.night end,
        cutscene=function() return W.cutscene end,follow=W.follow,
        back=function() if W.back then return W.back() end end,xion=function() return W.xion end})
end
local function run(t,seconds) -- Ticks of 250 ms, as main.lua's loop gives them.
    for _=1,math.floor(seconds/0.25+0.5) do
        clock=clock+0.25
        t.tick(clock)
    end
end
local function logged(text)
    for _,line in ipairs(W.logs) do if line:find(text,1,true) then return line end end
end
local function last(list) return list[#list] end
-- The id of the last camps? asked.
local function asked_id() return tonumber(last(W.requests):match('^camps%? (%d+)$')) end
-- The id of the last spot? asked.
local function spot_id() return tonumber((last(W.requests) or ''):match('^spot%? (%d+) ')) end
local W_ = T.en.travel
local OFFER=W_.offer:format('Kaanta','e04','F7')
local GOING,NONE,BUSY,FAILED=W_.going:format('Kaanta'),W_.none:format('Kaanta'),W_.busy,W_.failed

-- The table: 120 rows, each alias once (24 bytes at most, the session list's sbo_camp cap, link/protocol.h's
-- kMaxCamp), a travel camp type, one of the 12 story worlds (each with its map, as core/unreal.lua's map_of names it). No autosave volume, no developer test world, none that leads to several worlds or
-- to none.
local types,worlds,seen={},{},{}
for _,row in ipairs(Travel.CAMPS) do
    local alias,kind,w=row[1],row[2],row[3]
    assert(#row==3 and not seen[alias] and alias:match('^[%w_]+$') and #alias<=24,alias)
    seen[alias]=true
    types[kind]=(types[kind] or 0)+1
    assert(Travel.WORLDS[w],alias..': '..tostring(w))
    worlds[w]=true
    assert(not alias:find('_SV') and not alias:find('SysTest') and not alias:find('CombatTest'),alias)
end
assert(#Travel.CAMPS==120 and types.FullCamp==44 and types.SimplyCamp==52 and types.PhoneBooth==17
    and types.Tetrapod==7 and not types.SaveVolume)
local nworlds=0
for w,map in pairs(Travel.WORLDS) do
    nworlds=nworlds+1
    assert(worlds[w] and map==map:lower() and map:match('^/game/[%w_/]+$') and not map:find('test',1,true),w)
end
assert(nworlds==12)
for _,gone in ipairs({'SE02_Camp_02','WLB10_Camp_05','SysTest_Camp_00','SysTest_Camp_01','SysTest_Nikke_Camp_00',
    'CombatTestMapMk2_Camp_01','SE01_Camp_01','SE08_Camp_02','ATL_Camp_01_05_SV'}) do assert(not seen[gone],gone) end
assert(seen.Xion_Camp_10 and seen.Xion_Camp_10_01 and seen.DED10_Camp_07 and seen.SE01_Camp_00)
-- UE's number: a trailing _<digits> without a leading zero is split off (number + 1); '_01' is not.
assert(Travel.number('Xion_Camp_10')==11 and Travel.number('Xion_Camp_10_01')==0 and Travel.number('A_0')==1
    and Travel.number('ABC')==0 and Travel.number('A_99999999999')==0)

-- The host: camps?=<id> answered once with its world and the 8 travel camps of its world nearest its EVE, in whole
-- metres, nearest first. Spawn points that are no travel camp of its world (another world's camp, an autosave volume,
-- a developer test world's camp, a plain spawn point) are never sent. The cache is built once a map: a second
-- camps? reads no spawn point, a new map builds it again.
local t=world(function(w)
    w.mode='host'
    w.me={at={X=0,Y=0,Z=0},map=XION}
    w.spawns={{'Xion_Camp_10',1000,0,0},{'Xion_Camp_10_01',300,400,0},{'DED10_Camp_07',50,0,0},
        {'ATL_Camp_01_05_SV',60,0,0},{'SysTest_Camp_01',70,0,0},{'PlayerStart_01',80,0,0}}
    for i=1,9 do w.spawns[#w.spawns+1]={'Xion_'..i,0,0,0} end -- Names the table does not hold.
end)
local xion={} -- Every Xion camp of the table, 20 m apart from 100 m on.
for _,row in ipairs(Travel.CAMPS) do if row[3]=='Xion' then xion[#xion+1]=row[1] end end
assert(#xion==8)
for i,alias in ipairs(xion) do
    if alias~='Xion_Camp_10' and alias~='Xion_Camp_10_01' then W.spawns[#W.spawns+1]={alias,10000+i*2000,0,0} end
end
run(t,0.25)
-- Hosting: the session list's row at once (its map's last part and the nearest camp, from the read the answer then
-- uses; the rules word); nothing else asked of the native part.
assert(#W.requests==0 and W.finds==1 and #W.wheres==1 and W.wheres[1]=='e04 Xion_Camp_10_01' and W.rules[1]=='100',
    tostring(W.wheres[1]))
W.asked=41
run(t,0.25)
local answer=last(W.requests)
assert(#W.requests==1 and W.finds==1 and answer:find('^camps 41 Xion Xion_Camp_10_01:5 Xion_Camp_10:10 '),answer)
local n=0
for alias,m in answer:gmatch(' ([%w_]+):(%d+)') do
    n=n+1
    local found=false
    for _,x in ipairs(xion) do found=found or x==alias end
    assert(found and tonumber(m)<=65535,alias)
end
assert(n==8 and not answer:find('DED10') and not answer:find('_SV') and not answer:find('SysTest'),answer)
run(t,1)
assert(#W.requests==1,'Each id once')
W.asked=42
run(t,0.25)
assert(#W.requests==2 and W.finds==1 and last(W.requests):find('^camps 42 Xion '),'The cache holds for the map')
W.me={at={X=0,Y=0,Z=0},map=DEDA}
W.spawns={{'DED10_Camp_07',200000000,0,0}}
W.asked=43
run(t,0.25)
assert(W.finds==2 and last(W.requests)=='camps 43 DrownedEidosDistrict DED10_Camp_07:65535',last(W.requests))
-- More than 2 players: the host answers while any guest is linked, the pair or not.
t=world(function(w)
    w.mode,w.linked='host',false
    w.members={{id='2',slot=0,linked=false},{id='3',slot=1,linked=true}}
    w.me={at={X=0,Y=0,Z=0},map=XION}
    w.spawns={{'Xion_Camp_10',1000,0,0}}
end)
W.asked=50
run(t,0.25)
assert(last(W.requests)=='camps 50 Xion Xion_Camp_10:10',tostring(last(W.requests)))
W.members[2].linked=false
W.asked=51
run(t,0.25)
assert(last(W.requests)=='camps 50 Xion Xion_Camp_10:10','No guest linked: no answer')
-- None and why: no EVE (a load, and no spawn point read then), the title, a map no travel camp is on, its own warp in
-- flight, a map with none of its camps loaded.
for _,case in ipairs({{function(w) w.me=nil end,'loading'},{function(w) w.me=nil; w.title=true end,'title'},
    {function(w) w.me.map='/game/gamedesign/test/level/systest/systest_p' end,'nocamp'},
    {function(w) w.warp='busy' end,'busy'},{function(w) w.spawns={{'PlayerStart_01',0,0,0}} end,'nocamp'}}) do
    t=world(function(w) w.mode='host'; w.me={at={X=0,Y=0,Z=0},map=XION} end)
    case[1](W)
    W.asked=7
    run(t,0.25)
    assert(last(W.requests)=='camps 7 none '..case[2],tostring(last(W.requests)))
    assert(case[2]=='busy' or case[2]=='nocamp' and W.me and W.me.map==XION or W.finds==0)
end

-- The host's row in the session list (outside a match lobby, linked or not): the rules word at each change of a
-- setting; the place at once on each map, the camp again once a minute at most; a map outside the table with no camp
-- and no spawn point read; nothing in a load. A read that found no camp is read again a minute later. A refusal is
-- logged once.
local Link=require('core.link')
t=world(function(w)
    w.mode,w.linked='host',false
    w.settings=Link.parse_settings('')
    w.me={at={X=0,Y=0,Z=0},map=XION}
    w.spawns={{'Xion_Camp_10',1000,0,0},{'Xion_Camp_20',90000,0,0}}
end)
run(t,0.25)
assert(W.wheres[1]=='e04 Xion_Camp_10' and #W.wheres==1 and last(W.rules)=='ebwsqr200' and W.finds==1)
W.settings.revive=false
run(t,0.25)
assert(last(W.rules)=='ebwsq200' and #W.wheres==1,'A setting changed: the new word')
W.me.at={X=89000,Y=0,Z=0}
run(t,59)
assert(#W.wheres==1,'Within a minute: the same place')
run(t,1)
assert(#W.wheres==2 and W.wheres[2]=='e04 Xion_Camp_20' and W.finds==1,'A minute later, from the same read')
W.me={at={X=0,Y=0,Z=0},map=DEDA}
W.spawns={{'DED10_Camp_07',500,0,0}}
run(t,0.25)
assert(W.wheres[3]=='f02 DED10_Camp_07' and W.finds==2,'Another map: at once')
W.me=nil
run(t,61)
assert(#W.wheres==3,'A load: nothing')
W.me={at={X=0,Y=0,Z=0},map='/game/gamedesign/test/level/systest/systest_p'}
run(t,0.25)
assert(W.wheres[4]=='systest_p' and W.finds==2,'No camp of the table there: no read')
W.me={at={X=0,Y=0,Z=0},map=XION}
W.spawns={}
run(t,0.25)
assert(W.wheres[5]=='e04' and W.finds==3,'No camp loaded yet')
W.spawns={{'Xion_Camp_10',1000,0,0}}
run(t,59.75)
assert(#W.wheres==5 and W.finds==3)
run(t,0.25)
assert(W.wheres[6]=='e04 Xion_Camp_10' and W.finds==4,'Read again a minute later')
W.refuse_where=false
W.me={at={X=0,Y=0,Z=0},map=DEDA}
run(t,0.25)
W.me={at={X=0,Y=0,Z=0},map=XION}
run(t,0.25)
local refusals=0
for _,line in ipairs(W.logs) do if line=='where not asked: not a word' then refusals=refusals+1 end end
assert(#W.wheres==8 and refusals==1,'A refusal logged once')
local n_rules,n_wheres=#W.rules,#W.wheres
for _,case in ipairs({function(w) w.mode='guest' end,function(w) w.match={state='open'} end,
    function(w) w.mode='none' end}) do
    case(W)
    W.me={at={X=0,Y=0,Z=0},map=DEDA}
    run(t,61)
    assert(#W.rules==n_rules and #W.wheres==n_wheres,'A guest, a match lobby, no lobby: no row')
    W.mode,W.match='host',nil
end

-- The guest of more than 2 players reads the host by her member line: linked or not, her map from her own ghost slot
-- (slot 0 is main.lua's puppet); a slot with no ghost yet offers nothing.
t=world(function(w)
    w.host,w.her_map={id='1'},DEDA -- Slot 0 holds another member, on our map.
    w.members={{id='9',slot=0,linked=true},{id='1',slot=2,linked=true}}
    w.ghosts={[2]={map=XION,feet={X=0,Y=0,Z=0}}}
end)
run(t,1)
assert(#W.said==1 and W.said[1]==OFFER,table.concat(W.said,'|'))
t=world(function(w)
    w.host,w.members={id='1'},{{id='1',slot=2,linked=false}}
    w.ghosts={[2]={map=XION,feet={X=0,Y=0,Z=0}}}
end)
run(t,1)
assert(#W.said==0 and select(2,t.press())=='not a guest in a session','The host not linked')
t=world(function(w) w.host,w.members={id='1'},{{id='1',slot=2,linked=true}} end)
run(t,1)
assert(#W.said==0,'No ghost in her slot yet')
-- The follow cases here cover the guest's reaction to a host already on another map (the network half, the host's warp
-- reaching her, is not testable in one process).
-- The guest: the host on another map, an offer once (follow_host=ask), follow_key asks the host's camps. Of the
-- answer, a name not in her table, a camp of another world and one this game does not know (FNAME_Find gives None)
-- are skipped; the first that passes is asked of the native part with its FName (Xion_Camp_10: Xion_Camp and 11).
-- An accepted call: the going notice, and no other offer for the place it brings her to.
t=world(function(w) w.names={Xion_Camp_10=4096,SE01_Camp_00=77} end)
run(t,1)
assert(#W.said==1 and W.said[1]==OFFER and #W.requests==0,table.concat(W.said,'|'))
run(t,5)
assert(#W.said==1,'Once a host map')
W.me=nil -- A load of hers: no new offer after it.
run(t,1)
W.me={at={X=0,Y=0,Z=0},map=DEDA}
run(t,1)
assert(#W.said==1,'Once a host map, her loads aside')
assert(t.press())
local id=asked_id()
assert(id and #W.requests==1)
W.answer=(id+1)..' Xion Xion_Camp_10:1' -- Another id: never taken.
run(t,1)
assert(#W.requests==1)
W.answer=id..' Xion X1:5 SE01_Camp_00:8 Xion_Camp_20:9 Xion_Camp_10:30 Xion_Camp_10_01:40'
run(t,0.25)
assert(last(W.requests)=='travel Xion_Camp_10 4096 11',last(W.requests))
assert(logged('X1 is no travel camp of Xion') and logged('SE01_Camp_00 is no travel camp of Xion')
    and logged('Xion_Camp_20 is not a name in this game yet'))
for _,name in ipairs(W.fnames) do assert(name~='X1' and name~='SE01_Camp_00','Only her own table reaches FName') end
run(t,1)
assert(#W.said==1,'Waiting for the native part')
W.travel,W.calls='pending',1
run(t,0.25)
assert(last(W.said)==GOING and #W.said==2,last(W.said))
W.me={at={X=0,Y=0,Z=0},map=XION} -- She arrives 300 m from him: no new offer.
W.ghost={X=30000,Y=0,Z=0}
W.travel='arrived'
run(t,2)
assert(#W.said==2,last(W.said))
W.ghost={X=500,Y=0,Z=0} -- She walks to him, he walks away again: a new offer.
run(t,0.5)
W.ghost={X=20000,Y=0,Z=0}
run(t,0.5)
assert(#W.said==3 and last(W.said)==OFFER,last(W.said))
-- Within 10 s of the accepted call: busy.
assert(not t.press() and last(W.said)==BUSY)

-- SB refuses (a return of 0): the next camp at once, 3 calls at most, then none.
t=world(function(w) w.names={Xion_Camp_10=1,Xion_Camp_10_01=2,Xion_Camp_20=3,Xion_Camp_10_02=4} end)
assert(t.press())
id=asked_id()
W.answer=id..' Xion Xion_Camp_10:1 Xion_Camp_10_01:2 Xion_Camp_20:3 Xion_Camp_10_02:4'
run(t,0.25)
assert(last(W.requests)=='travel Xion_Camp_10 1 11')
W.travel,W.calls='refused:game',1
run(t,0.25)
assert(last(W.requests)=='travel Xion_Camp_10_01 2 0')
W.calls=2
run(t,0.25)
assert(last(W.requests)=='travel Xion_Camp_20 3 21')
W.calls=3
run(t,0.25)
assert(#W.requests==4 and last(W.said)==NONE,last(W.said))
-- None of the answer passes: none at once. The host has none: none for nocamp, busy while its game is busy or loading,
-- failed for the title.
t=world()
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(#W.requests==1 and last(W.said)==NONE)
for _,case in ipairs({{'nocamp',NONE},{'busy',BUSY},{'loading',BUSY},{'title',FAILED}}) do
    t=world()
    assert(t.press())
    W.answer=asked_id()..' none '..case[1]
    run(t,0.25)
    assert(last(W.said)==case[2] and #W.requests==1,case[1])
end
-- A camp her save has not activated is never asked of the native part: SB's fast travel does not check it, and a
-- travel that activated it would count toward the camp achievements. The read lists whole names only (Xion_Camp_10 is
-- not Xion_Camp_10_01). None activated: none. A read gone between the press and the answer: none either.
t=world(function(w)
    w.names={Xion_Camp_10=1,Xion_Camp_10_01=2}
    w.camps='2:DED10_Camp_07,Xion_Camp_10_01'
end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1 Xion_Camp_10_01:2'
run(t,0.25)
assert(last(W.requests)=='travel Xion_Camp_10_01 2 0' and logged('Xion_Camp_10 is not activated in this save'))
for _,name in ipairs(W.fnames) do assert(name~='Xion_Camp_10','An unactivated camp never reaches FName') end
t=world(function(w) w.names={Xion_Camp_10=1}; w.camps='0:' end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(#W.requests==1 and last(W.said)==NONE)
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.camps='none:flow'
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(#W.requests==1 and last(W.said)==NONE
    and logged('Xion_Camp_10: no read of the camps this save has activated (flow)'))
-- No read of her activated camps (none yet, none while not in game, or a list cut short): no offer with ask or always,
-- and F7 or coop travel host is refused with the failed notice before anything is asked.
for _,case in ipairs({{nil,'no read yet'},{'none:phase','phase'},{'3:Xion_Camp_10,DED10_Camp_07','unread'}}) do
    for _,mode in ipairs({'ask','always'}) do
        t=world(function(w) w.settings.follow_host=mode; w.camps=case[1]; w.names={Xion_Camp_10=1} end)
        run(t,10)
        assert(#W.said==0 and #W.requests==0,mode)
        local ok,why=t.press()
        assert(not ok and why=='no read of the camps this save has activated ('..case[2]..')' and #W.requests==0
            and last(W.said)==FAILED,mode..': '..tostring(why))
    end
end
-- The follow off (no follow; main.lua passes follow=true): with a read, still no offer, and every travel refused.
for _,mode in ipairs({'ask','always'}) do
    t=world(function(w) w.settings.follow_host=mode; w.follow=nil; w.names={Xion_Camp_10=1} end)
    run(t,10)
    assert(#W.said==0 and #W.requests==0,mode)
    local ok,why=t.press()
    assert(not ok and why=='the follow is off (no o.follow)' and #W.requests==0
        and last(W.said)==FAILED,mode..': '..tostring(why))
end
-- One camps? each 2.5 s (the host's game takes one each 2 s; the margin is for the network): a press sooner is
-- refused in the log only.
t=world()
assert(t.press())
W.answer=asked_id()..' none nocamp'
run(t,2.25)
local ok2,why2=t.press()
assert(not ok2 and why2:find('each 2.5 s',1,true) and #W.requests==1 and last(W.said)==NONE)
run(t,0.25)
assert(t.press() and #W.requests==2)
-- An answer from a test world, or a camp of another world, is never asked of the native part.
t=world(function(w) w.names={SysTest_Camp_01=9,DED10_Camp_07=8} end)
assert(t.press())
W.answer=asked_id()..' SysTest_P SysTest_Camp_01:1 DED10_Camp_07:2'
run(t,0.25)
assert(#W.requests==1 and last(W.said)==NONE)
-- The session ends while the host's answer is awaited: the travel is dropped, with no notice.
t=world()
assert(t.press())
W.linked=false
run(t,11)
assert(#W.said==0 and logged('dropped, the session ended'))
-- No answer in 10 s, or no word from the native part in 5 s: failed.
t=world()
assert(t.press())
run(t,9.75)
assert(#W.said==1 and W.said[1]==OFFER)
run(t,0.25)
assert(last(W.said)==FAILED)
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,5.25)
assert(last(W.said)==FAILED and #W.requests==2)
-- The native part's own refusals: busy for the wait, the count, a warp or respawn in flight and the client not in game;
-- failed for the rest.
for _,case in ipairs({{'refused:warp',BUSY},{'refused:calls',BUSY},{'refused:flow',BUSY},{'refused:player',FAILED},
    {'refused:tables',FAILED}}) do
    t=world(function(w) w.names={Xion_Camp_10=1} end)
    assert(t.press())
    W.answer=asked_id()..' Xion Xion_Camp_10:1'
    run(t,0.25)
    W.travel,W.calls=case[1],1
    run(t,0.25)
    assert(last(W.said)==case[2] and #W.requests==2,case[1])
end
-- A warp that never starts (refused:stuck): failed, and no travel on this map until she is on another.
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
W.travel,W.calls='pending',1
run(t,0.25)
W.travel='refused:stuck'
run(t,0.25)
assert(last(W.said)==FAILED)
run(t,10)
local said=#W.said
assert(not t.press() and #W.said==said+1 and last(W.said)==FAILED and #W.requests==2)
W.me={at={X=0,Y=0,Z=0},map='/game/art/bg/worldmap/level_p/f01'}
assert(t.press() and #W.requests==3)
-- The stuck warp ends the travel's quiet too: on another map of hers, his next map change is offered.
t=world(function(w) w.names={Xion_Camp_10=1} end)
run(t,0.25)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
W.travel,W.calls='pending',1
run(t,0.25)
W.travel='refused:stuck'
run(t,0.25)
assert(#W.said==3 and last(W.said)==FAILED,last(W.said))
W.me={at={X=0,Y=0,Z=0},map='/game/art/bg/worldmap/level_p/f01'}
run(t,0.5)
W.her_map=Travel.WORLDS.SpaceElevator
run(t,3)
assert(#W.said==4 and last(W.said)==W_.offer:format('Kaanta','b07','F7'),last(W.said))
-- On his map the press asks his spot: the place it brings her to (2 m from him) is taken as seen. His next map change
-- is still offered.
t=world(function(w) w.her_map=DEDA; w.ghost={X=40000,Y=0,Z=0} end)
run(t,0.25)
assert(#W.said==1 and W.said[1]==W_.offer:format('Kaanta','f02','F7'),W.said[1])
assert(t.press())
W.spot=spot_id()..' 40000 0 0 0'
run(t,0.25)
assert(last(W.requests)=='travel spot 40000 0 0 0',last(W.requests))
W.travel,W.calls='pending',1
run(t,0.25)
assert(last(W.said)==GOING)
W.travel,W.ghost='arrived',{X=200,Y=0,Z=0}
run(t,1)
assert(#W.said==2,last(W.said))
W.her_map,W.ghost=XION,nil
run(t,2)
assert(#W.said==3 and last(W.said)==OFFER,last(W.said))
-- A warp block gone before the first read (refused:cleared follows an accepted call only): going, then the 10 s wait.
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
W.travel,W.calls='refused:cleared',1
run(t,0.25)
assert(last(W.said)==GOING and logged('already gone'),last(W.said))
run(t,3)
assert(not t.press() and last(W.said)==BUSY)
-- The guards again right before the call, as the answer can come seconds after the press: a menu opened meanwhile, no
-- call and busy. The host now on her map 50 m away: no camp call, his spot asked instead; within 5 m, no call and the
-- log only.
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.paused=true
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(#W.requests==1 and last(W.said)==BUSY and logged('refused at the call'),last(W.said))
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.her_map,W.ghost=DEDA,{X=5000,Y=0,Z=0}
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(not table.concat(W.requests,'|'):find('travel Xion_Camp_10',1,true)
    and last(W.requests):find('^spot%? %d+ 2$') and logged('the host is on this map now'),last(W.requests))
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.her_map,W.ghost=DEDA,{X=400,Y=0,Z=0}
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(#W.requests==1 and #W.said==0 and logged('refused at the call: the host is within 5 m')
    and not logged('travel off for this run'))

-- The guards, each refusing on its own. Silent (the log only): not a linked guest, follow_host=off, not a co-op save,
-- no travel in the native part, the host's map unknown, his place on hers unknown (no ghost shown) or the host within
-- 5 m on hers. Busy: our EVE down, a warp or respawn in flight, the game paused (or photo mode, or a menu), Night
-- Operation, a cutscene, a boss or an enemy in battle near us (while the shared fight runs). Failed: the native part's
-- travel stopped by a fault.
local cases={
    {function(w) w.mode='host' end,'not a guest',nil},
    {function(w) w.linked=false end,'not a guest',nil},
    {function(w) w.settings.follow_host='off' end,'follow_host=off',nil},
    {function(w) w.slot='slot=main index=1 marker=1 saves=main' end,'co-op save',nil},
    {function(w) w.engine=ENGINE end,'no travel in the native part',nil},
    {function(w) w.her_map=nil end,"host's map",nil},
    {function(w) w.her_map=DEDA; w.ghost={X=400,Y=0,Z=0} end,'within 5 m',nil},
    {function(w) w.her_map=DEDA end,'place on this map is unknown',nil}, -- No ghost on her map: no distance.
    {function(w) w.life={state=3,hp=0} end,'our EVE is down',BUSY},
    {function(w) w.life=nil end,'our EVE is down',BUSY},
    {function(w) w.warp='busy' end,'warp',BUSY},
    {function(w) w.paused=true end,'paused',BUSY},
    {function(w) w.night=true end,'Night Operation',BUSY},
    {function(w) w.cutscene=true end,'cutscene',BUSY},
    {function(w) w.fight=FIGHT:gsub('boss=0','boss=1') end,'boss',BUSY},
    {function(w) w.fight=FIGHT:gsub('battle=0','battle=2') end,'battle',BUSY},
    {function(w) w.travel='refused:fault' end,'stopped by a fault',FAILED},
}
for _,case in ipairs(cases) do
    t=world(case[1])
    local ok,why=t.press()
    assert(not ok and why:find(case[2],1,true) and #W.requests==0,case[2]..': '..tostring(why))
    if case[3] then assert(last(W.said)==case[3],case[2]) else assert(#W.said==0 or W.said[1]~=BUSY,case[2]) end
end
-- The shared fight off: no boss= field, no battle guard. The host 151 m away on her map: allowed, as a spot ask.
t=world(function(w) w.fight=nil end)
assert(t.press())
t=world(function(w) w.her_map=DEDA; w.ghost={X=15100,Y=0,Z=0} end)
assert(t.press() and last(W.requests):find('^spot%? %d+ 2$'))

-- The far offer ends only once the host is back within 100 m: none again while he walks between 100 and 150 m.
t=world(function(w) w.her_map=DEDA; w.ghost={X=20000,Y=0,Z=0} end)
run(t,0.25)
assert(#W.said==1 and W.said[1]==W_.offer:format('Kaanta','f02','F7'),W.said[1])
W.ghost={X=12000,Y=0,Z=0}
run(t,0.5)
W.ghost={X=16000,Y=0,Z=0}
run(t,0.5)
assert(#W.said==1)
W.ghost={X=9000,Y=0,Z=0}
run(t,0.5)
W.ghost={X=16000,Y=0,Z=0}
run(t,0.5)
assert(#W.said==2)

-- follow_host=always: the auto notice, the travel 5 s later; follow_key in between cancels it. off: no offer, no
-- travel.
local AUTO=W_.auto:format('Kaanta','F7')
t=world(function(w) w.settings.follow_host='always' end)
run(t,0.25)
assert(W.said[1]==AUTO and #W.requests==0)
run(t,4.75)
assert(#W.requests==0)
run(t,0.25)
assert(asked_id(),'Asked 5 s after the host settled')
t=world(function(w) w.settings.follow_host='always' end)
run(t,2)
assert(t.press() and #W.requests==0 and logged('cancelled'))
run(t,10)
assert(#W.requests==0 and #W.said==1)
t=world(function(w) w.settings.follow_host='always'; w.cutscene=true end)
run(t,5.25)
assert(#W.requests==0 and last(W.said)==BUSY,'A guard at the time: busy, no retry')
run(t,10)
assert(#W.said==2)
t=world(function(w) w.settings.follow_host='off' end)
run(t,10)
assert(#W.said==0 and #W.requests==0)
-- always switched to ask, or follow_key to none, during the 5 s: nothing starts.
local switches={function() W.settings.follow_host='ask' end,function() W.settings.follow_key={name='none'} end}
for _,switch in ipairs(switches) do
    t=world(function(w) w.settings.follow_host='always' end)
    run(t,2)
    switch()
    run(t,5)
    assert(#W.said==1 and #W.requests==0)
end
-- follow_key=none: no notice names a key, always starts nothing; coop travel host still asks.
for _,mode in ipairs({'ask','always'}) do
    t=world(function(w) w.settings.follow_host=mode; w.settings.follow_key={name='none'} end)
    run(t,6)
    assert(#W.said==0 and #W.requests==0 and logged('(follow_key=none)'),mode)
    assert(t.press() and asked_id())
end
-- The offer waits for the silent guards (a co-op save), and comes again when the host's map changes.
t=world(function(w) w.slot='slot=unknown index=? marker=? saves=?' end)
run(t,2)
assert(#W.said==0)
W.slot='slot=coop index=1 marker=1 saves=coop'
run(t,0.25)
assert(#W.said==1 and W.said[1]==OFFER)
W.her_map='/game/art/bg/worldmap/level_p/b07'
run(t,0.25)
assert(#W.said==2 and W.said[2]==W_.offer:format('Kaanta','b07','F7'))

-- coop travel probe: solo only, on a co-op save only (slot 04 of her own saves is refused: StellarCoopSlot.txt makes it
-- one), one of the 120 camps that her save has activated, as the follow takes them, and a name this game knows; it
-- skips the host's answer and the follow's off: the camp is asked of the native part as it is. Its result is logged.
-- Without a read of the activated camps every camp is refused: a travel that activated one would count toward the camp
-- achievements.
t=world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}; w.camps=nil end)
local ok,why=t.probe('DED10_Camp_07')
assert(not ok and why=='no read of the camps this save has activated (no read yet)' and #W.requests==0,tostring(why))
t=world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}; w.camps='none:fault' end)
ok,why=t.probe('DED10_Camp_07')
assert(not ok and why=='no read of the camps this save has activated (fault)' and #W.requests==0,tostring(why))
t=world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}
    w.camps='2:DED10_Camp_07_01,Xion_Camp_10' end)
ok,why=t.probe('DED10_Camp_07')
assert(not ok and why=='DED10_Camp_07 is not activated in this save' and #W.requests==0,tostring(why))
assert(#W.fnames==0,'An unactivated camp never reaches FName')
t=world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}; w.follow=nil
    w.camps='2:Xion_Camp_10,DED10_Camp_07' end)
ok,why=t.probe('DED10_Camp_07')
assert(ok and last(W.requests)=='travel DED10_Camp_07 55 0',why)
W.travel,W.calls='pending',1
run(t,0.25)
assert(logged('travel accepted: DED10_Camp_07') and #W.said==0,'The probe logs, no notice')
for _,case in ipairs({{function(w) w.mode='guest' end,'solo only'},{function(w) w.mode='host' end,'solo only'},
    {function(w) w.mode=nil end,'not ready'},
    {function(w) w.slot='slot=main index=1 marker=4 saves=main' end,'co-op save only'},
    {function(w) w.slot='slot=main index=4 marker=1 saves=main' end,'co-op save only'},
    {function(w) w.names={} end,'not a name'}}) do
    t=world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}; case[1](w) end)
    ok,why=t.probe('DED10_Camp_07')
    assert(not ok and why:find(case[2],1,true) and #W.requests==0,case[2]..': '..tostring(why))
end
for _,alias in ipairs({'SysTest_Camp_01','ATL_Camp_01_05_SV','SE02_Camp_02','x'}) do
    t=world(function(w) w.mode='none'; w.linked=false; w.names={[alias]=9} end)
    ok,why=t.probe(alias)
    assert(not ok and why:find('120 travel camps',1,true) and #W.requests==0,alias)
end
-- coop mxiii's use (world/maps/matrix13/level/travel.lua): ready says whether a probe would pass its guards now, asking
-- nothing; probe with any takes a camp in no table (the name must still be one this game knows), under the same guards
-- but the activation read: no AchievementTable row names its env-spawn row.
t=world(function(w) w.mode='none'; w.linked=false; w.names={DLC02_10_Camp_01=77}; w.camps=nil end)
ok,why=t.ready()
assert(ok==true and why==nil and #W.requests==0 and #W.fnames==0,tostring(why))
ok,why=t.probe('DLC02_10_Camp_01')
assert(not ok and why:find('120 travel camps',1,true) and #W.requests==0,'Not without any')
ok,why=t.probe('DLC02_10_Camp_01',true)
assert(ok and last(W.requests)=='travel DLC02_10_Camp_01 77 0',why)
ok,why=t.ready()
assert(ok==false and why=='a travel is under way','One at a time')
-- Once SB took it: the native warp, then the 10 s the native part waits after an accepted call.
W.travel,W.calls='warping',1
run(t,0.25)
assert(logged('travel accepted: DLC02_10_Camp_01'))
ok,why=t.ready(); assert(ok==false and why=='a travel is under way','The native warp: '..tostring(why))
W.travel='arrived'
ok,why=t.ready(); assert(ok==false and why=='the last travel was under 10 s ago',tostring(why))
run(t,10)
ok,why=t.ready(); assert(ok==true,tostring(why))
for _,case in ipairs({{function(w) w.mode='guest' end,'solo only'},{function(w) w.mode=nil end,'not ready'},
    {function(w) w.slot='slot=main index=1 marker=4 saves=main' end,'co-op save only'},
    {function(w) w.engine='engine=off reason=coop_off' end,'no travel in the native part'},
    {function(w) w.travel='refused:fault' end,'stopped by a fault'}}) do
    t=world(function(w) w.mode='none'; w.linked=false; w.names={DLC02_10_Camp_01=77}; case[1](w) end)
    ok,why=t.ready()
    assert(ok==false and why:find(case[2],1,true) and #W.requests==0,case[2]..': '..tostring(why))
    ok,why=t.probe('DLC02_10_Camp_01',true)
    assert(not ok and why:find(case[2],1,true) and #W.requests==0,case[2]..': '..tostring(why))
end
t=world(function(w) w.mode='none'; w.linked=false end)
ok,why=t.probe('DLC02_10_Camp_01',true)
assert(not ok and why:find('not a name in this game yet',1,true) and #W.requests==0,why)
-- camps(), for coop mxiii leave: the read's travel camps in its order (no autosave volume, no camp in no table), and
-- the camp EVE respawns at as the read names it; without a read, nil and why. It asks nothing.
t=world(function(w)
    w.camps='4:Xion_Camp_10_01,ME01_Camp_02_SV,DED10_Camp_07,DLC02_10_Camp_01'
    w.rested='DLC02_10_Camp_01'
end)
local camps,rested=t.camps()
assert(#camps==2 and camps[1]=='Xion_Camp_10_01' and camps[2]=='DED10_Camp_07' and rested=='DLC02_10_Camp_01')
W.rested=nil
camps,rested=t.camps()
assert(#camps==2 and rested==nil)
W.camps='0:'
camps=t.camps()
assert(#camps==0)
for _,case in ipairs({{'none:flow','flow'},{false,'no read yet'},{'2:DED10_Camp_07','unread'}}) do
    W.camps=case[1] or nil
    camps,why=t.camps()
    assert(camps==nil and why==case[2],tostring(why))
end
assert(#W.requests==0 and #W.fnames==0)
-- rested(), the function wheel's Warp to last camp: solo or the host, a co-op save, the camp EVE respawns at when the
-- read lists it among the table's camps, through probe; else a word: guest, coop, none, busy.
local function camp_world(change)
    return world(function(w) w.mode='none'; w.linked=false; w.names={DED10_Camp_07=55}
        w.camps='2:Xion_Camp_10,DED10_Camp_07'; w.rested='DED10_Camp_07'; if change then change(w) end end)
end
for _,mode in ipairs({'none','host'}) do
    t=camp_world(function(w) w.mode=mode; w.linked=mode=='host' end)
    ok,why=t.rested()
    assert(ok==true and why=='going' and last(W.requests)=='travel DED10_Camp_07 55 0',mode..': '..tostring(why))
end
for _,case in ipairs({{function(w) w.mode='guest' end,'guest'},{function(w) w.mode=nil end,'busy'},
    {function(w) w.slot='slot=main index=1 marker=4 saves=main' end,'coop'},
    {function(w) w.rested=nil end,'none'},
    {function(w) w.camps='2:Xion_Camp_10,DLC02_10_Camp_01'; w.rested='DLC02_10_Camp_01' end,'none'},
    {function(w) w.rested='WLA10_Camp_01' end,'none'},
    {function(w) w.camps=nil end,'busy'},{function(w) w.names={} end,'busy'}}) do
    t=camp_world(case[1])
    ok,why=t.rested()
    assert(ok==false and why==case[2] and #W.requests==0,case[2]..': '..tostring(why))
end
-- The group follows the host's warp through the follow as it is: his EVE arrives on the camp's map (DED10_Camp_07 is
-- a Drowned Eidos District camp), the guest on Xion's. always travels by itself 5 s later, ask offers it, off does
-- nothing.
assert(Travel.WORLDS.DrownedEidosDistrict==DEDA)
local function follower(mode)
    return world(function(w) w.settings.follow_host=mode; w.me={at={X=0,Y=0,Z=0},map=XION}; w.her_map=DEDA end)
end
t=follower('always')
run(t,5.25)
assert(W.said[1]==W_.auto:format('Kaanta','F7') and asked_id(),'always: the guest travels after the host')
t=follower('ask')
run(t,1)
assert(#W.said==1 and W.said[1]==W_.offer:format('Kaanta','f02','F7') and #W.requests==0,tostring(W.said[1]))
t=follower('off')
run(t,10)
assert(#W.said==0 and #W.requests==0,'off: no follow')
-- Travel.entry: the title from the words; run gives ok, the English, the notice in the player's words; busy for
-- anything unknown.
local WT={travel={camp='C',camp_going='G',camp_guest='H',camp_none='N',busy='B'}}
local e=Travel.entry(function() return nil end,function() return WT end)
assert(e.title(WT)=='C' and select(3,e.run())=='B' and e.run()==false,'no Steam link: busy')
e=Travel.entry(function() return {rested=function() return true,'going' end} end,function() return WT end)
assert(e.run()==true and select(3,e.run())=='G' and select(2,e.run())=='last camp: going')
e=Travel.entry(function() return {rested=function() return false,'guest' end} end,function() return WT end)
assert(e.run()==false and select(3,e.run())=='H')
e=Travel.entry(function() return {rested=function() return false,'none' end} end,function() return WT end)
assert(select(3,e.run())=='N')
e=Travel.entry(function() return {rested=function() return false,'odd text' end} end,function() return WT end)
assert(select(3,e.run())=='B')
-- The English words exist for every key run can give.
for _,key in ipairs({'camp','camp_going','camp_guest','camp_coop','camp_none'}) do
    assert(type(W_[key])=='string',key)
end
-- camp_near, for the bike's paid fetch (vehicles/bike/ride.lua): on Xion's map, an activated Xion camp's spawn point
-- within 10 m; the spawn points walked once a map; nothing asked of the host or the native part.
local c=world(function(w)
    w.camps='2:Xion_Camp_10,Xion_Camp_20'; w.me={map=XION,at={X=0,Y=0,Z=0}}
    w.spawns={{'Xion_Camp_10',900,0,0},{'Xion_Camp_00',100,0,0}}
end)
assert(c.camp_near('Xion',10)=='Xion_Camp_10' and W.finds==1,'Xion_Camp_00 is not activated')
W.me.at={X=-200,Y=0,Z=0}; assert(c.camp_near('Xion',10)==nil and W.finds==1)
W.me={map=DEDA,at={X=0,Y=0,Z=0}}; assert(c.camp_near('Xion',10)==nil)
W.camps=nil; W.me={map=XION,at={X=0,Y=0,Z=0}}; assert(c.camp_near('Xion',10)==nil,'No read: no camp')
W.me=nil; assert(c.camp_near('Xion',10)==nil,'No EVE: no camp')
assert(#W.requests==0)
-- Same map, 20 m: follow_key asks the host's spot, then the native warp to it; the going notice.
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press())
local sid=tonumber(last(W.requests):match('^spot%? (%d+) 2$'))
assert(sid,last(W.requests))
W.spot=sid..' 2000 0 0 90'
run(t,0.25)
assert(last(W.requests)=='travel spot 2000 0 0 90',last(W.requests))
W.travel,W.calls='pending',1
run(t,0.25)
assert(last(W.said)==GOING,last(W.said))
-- Within 5 m, or no distance (his ghost hidden): refused, one log line, no request, no notice. 6 m: asked.
for _,case in ipairs({{{X=400,Y=0,Z=0},'the host is within 5 m'},{nil,"the host's place on this map is unknown"}}) do
    t=world(function(w) w.her_map=DEDA; w.ghost=case[1] end)
    ok,why=t.press()
    assert(not ok and why==case[2] and #W.requests==0 and #W.said==0 and logged('travel refused: '..case[2]),why)
end
t=world(function(w) w.her_map=DEDA; w.ghost={X=600,Y=0,Z=0} end)
assert(t.press() and last(W.requests):find('^spot%? %d+ 2$'),'6 m: asked')
-- The host's answers: air gives its notice; title failed; loading, busy, solo and boss busy. No answer in 10 s: busy.
-- The native part's refused:solo: busy.
for reason,notice in pairs({air=W_.air:format('Kaanta'),title=FAILED,loading=BUSY,busy=BUSY,solo=BUSY,boss=BUSY}) do
    t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
    assert(t.press())
    W.spot=spot_id()..' none '..reason
    run(t,0.25)
    assert(last(W.said)==notice and not last(W.requests):find('^travel'),reason)
end
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press()); run(t,9.75); assert(#W.said==0); run(t,0.25)
assert(last(W.said)==BUSY and logged('no answer from the host in 10 s'))
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press()); W.spot=spot_id()..' 2000 0 0 90'; run(t,0.25)
W.travel,W.calls='refused:solo',1; run(t,0.25)
assert(last(W.said)==BUSY,last(W.said))
-- The host left her map between the press and his answer: no warp to a place of another map, busy.
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press()); W.her_map=XION; W.spot=spot_id()..' 2000 0 0 90'; run(t,0.25)
assert(not last(W.requests):find('^travel') and last(W.said)==BUSY and logged('the host left this map'),last(W.requests))
-- The guards again at his answer: the game paused meanwhile, no warp and busy. SB's refusal of the spot warp
-- (refused:game) is failed, never a next camp.
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press()); W.paused=true; W.spot=spot_id()..' 2000 0 0 90'; run(t,0.25)
assert(not last(W.requests):find('^travel') and last(W.said)==BUSY
    and logged('refused at the call: the game is paused'),last(W.requests))
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0} end)
assert(t.press()); W.spot=spot_id()..' 2000 0 0 90'; run(t,0.25)
W.travel,W.calls='refused:game',1; run(t,0.25)
assert(last(W.said)==FAILED and not logged('travel off for this run'),last(W.said))
-- whole numbers (Review Focus 2): our ground point at -1234.6, 0.4, 7.5, yaw -179.6, asked as spot?=3. A point that
-- is not finite is no point (air), never a Lua error.
t=world(function(w) w.mode='host'; w.eve_at={X=-1234.6,Y=0.4,Z=7.5}; w.yaw=-179.6; w.spot_asked=3 end)
run(t,0.25)
assert(last(W.requests)=='spot 3 -1235 0 8 -180',last(W.requests))
run(t,1); assert(#W.requests==1,'Each number once')
t=world(function(w) w.mode='host'; w.eve_at={X=0/0,Y=0,Z=0}; w.spot_asked=4 end)
run(t,0.25)
assert(last(W.requests)=='spot 4 none air' and not logged('travel off for this run'))
-- Past 10,000,000 cm or a yaw past 360: no point either.
for _,change in ipairs({function(w) w.eve_at={X=10000001,Y=0,Z=0} end,function(w) w.yaw=361 end}) do
    t=world(function(w) w.mode='host'; w.spot_asked=4; change(w) end)
    run(t,0.25)
    assert(last(W.requests)=='spot 4 none air',last(W.requests))
end
-- The answer's reasons, first that holds: title, loading, a cutscene (busy), solo, boss, busy, air.
local function answer(change)
    t=world(function(w) w.mode='host'; w.spot_asked=4; change(w) end)
    run(t,0.25)
    return last(W.requests)
end
assert(answer(function(w) w.title=true end)=='spot 4 none title')
assert(answer(function(w) w.me=nil end)=='spot 4 none loading')
assert(answer(function(w) w.cutscene=true; w.zonetype=5 end)=='spot 4 none busy')
assert(answer(function(w) w.zonetype=5 end)=='spot 4 none solo')
assert(answer(function(w) w.fight=FIGHT:gsub('boss=0','boss=1') end)=='spot 4 none boss')
assert(answer(function(w) w.warp='busy' end)=='spot 4 none busy')
assert(answer(function(w) w.move=3 end)=='spot 4 none air')
-- A guest answers too (the host's go()).
assert(answer(function(w) w.mode='guest' end)=='spot 4 0 0 0 0')
-- FRESH: a ground point 9.5 s old still goes; 10.5 s old is air. A map change drops the point.
t=world(function(w) w.mode='host' end); run(t,0.25)
W.move=3; run(t,9.25); W.spot_asked=6; run(t,0.25)
assert(last(W.requests)=='spot 6 0 0 0 0',last(W.requests))
run(t,0.75); W.spot_asked=7; run(t,0.25)
assert(last(W.requests)=='spot 7 none air',last(W.requests))
t=world(function(w) w.mode='host' end); run(t,0.25)
W.me={at={X=0,Y=0,Z=0},map=XION}; W.move=3; run(t,1); W.spot_asked=8; run(t,0.25)
assert(last(W.requests)=='spot 8 none air','The point of the map before is gone')
t=world(function(w) w.mode='host' end); run(t,0.25)
W.pawn=2; W.move=3; run(t,0.25); W.spot_asked=9; run(t,0.25)
assert(last(W.requests)=='spot 9 none air','The point of the EVE before is gone')
-- Another map: the camp travel, then one spot? by itself 10 s after the accepted call, no second notice. EVE missing
-- at the due time (a load): the hop waits and goes once she is back.
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
W.travel,W.calls='pending',1
run(t,0.25)
W.travel='warping'; run(t,0.5) -- Still on her map while the warp runs: the hop waits for the arrival.
said=#W.said
W.me={at={X=0,Y=0,Z=0},map=XION}; W.ghost={X=3000,Y=0,Z=0}; W.travel='arrived'
run(t,9); assert(not last(W.requests):find('^spot%?'),'Not before 10 s')
W.me=nil; run(t,1); assert(not last(W.requests):find('^spot%?'),'No EVE: it waits')
W.me={at={X=0,Y=0,Z=0},map=XION}; run(t,1)
assert(last(W.requests):find('^spot%? %d+ 2$') and #W.said==said,last(W.requests))
-- The hop's answer goes to the warp with no notice.
W.spot=spot_id()..' 3000 0 0 0'; run(t,0.25)
assert(last(W.requests)=='travel spot 3000 0 0 0' and #W.said==said,last(W.requests))
-- The hop's none answer, or no answer in 10 s: the log only, no notice and no second ask.
for _,spot in ipairs({'none air',false}) do
    t=world(function(w) w.names={Xion_Camp_10=1} end)
    assert(t.press())
    W.answer=asked_id()..' Xion Xion_Camp_10:1'
    run(t,0.25)
    W.travel,W.calls='pending',1
    run(t,0.25)
    said=#W.said
    W.me={at={X=0,Y=0,Z=0},map=XION}; W.ghost={X=3000,Y=0,Z=0}; W.travel='arrived'
    run(t,10.5)
    local asks=#W.requests
    assert(last(W.requests):find('^spot%? %d+ 2$'),last(W.requests))
    if spot then W.spot=spot_id()..' '..spot end
    run(t,15)
    assert(#W.requests==asks and #W.said==said and logged(spot or 'no answer from the host in 10 s'),last(W.requests))
end
-- The hop refused for 30 s after the arrival (the host within 5 m): one log line, nothing asked.
t=world(function(w) w.names={Xion_Camp_10=1} end)
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
W.travel,W.calls='pending',1
run(t,0.25)
said=#W.said
W.me={at={X=0,Y=0,Z=0},map=XION}; W.ghost={X=300,Y=0,Z=0}; W.travel='arrived'
run(t,29.75); assert(not logged('no second hop'))
run(t,0.25); run(t,5)
local hops=0
for _,line in ipairs(W.logs) do if line:find('travel: no second hop: the host is within 5 m',1,true) then hops=hops+1 end end
assert(hops==1 and #W.requests==2 and #W.said==said,'One line, nothing asked')
-- always on his map, 200 m: the spot after 5 s, no camps?. 140 m on his map: follow_key asks a spot.
t=world(function(w) w.her_map=DEDA; w.ghost={X=20000,Y=0,Z=0}; w.settings.follow_host='always' end)
run(t,5.25)
assert(last(W.requests):find('^spot%? %d+ 2$') and not table.concat(W.requests,'|'):find('camps%?'))
t=world(function(w) w.her_map=DEDA; w.ghost={X=14000,Y=0,Z=0} end)
assert(t.press() and last(W.requests):find('^spot%? %d+ 2$'))
-- Solo areas: the host's vitals type 5, or ours 2: refused with the busy notice, nothing asked.
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0}; w.mate.zone=5 end)
assert(not t.press() and #W.requests==0 and last(W.said)==BUSY and logged('the host is in a solo area'))
t=world(function(w) w.her_map=DEDA; w.ghost={X=2000,Y=0,Z=0}; w.zonetype=2 end)
assert(not t.press() and #W.requests==0 and logged('we are in a solo area'))
-- go(id): the host's return to member 3 (slot 1, 10 m away), no camps read needed; the answer, then the warp.
local function going(change)
    return world(function(w) w.mode='host'; w.camps=nil
        w.members={{id='2',slot=0,linked=true},{id='3',slot=1,linked=true}}
        w.vits={['3']={life=1,hp=900,max_hp=1600,zone=1}}; w.ghosts={[1]={map=DEDA,feet={X=1000,Y=0,Z=0}}}
        if change then change(w) end end)
end
t=going()
assert(t.go('3')==true and last(W.requests):find('^spot%? %d+ 3$'),last(W.requests))
W.spot=spot_id()..' 1000 0 0 0'
run(t,0.25)
assert(last(W.requests)=='travel spot 1000 0 0 0',last(W.requests))
W.travel,W.calls='pending',1; run(t,0.25)
assert(#W.said==0 and logged('travel accepted: spot'),'No notice on success')
-- go()'s refusals, none answers and silence: the log only. Not linked, another map, down, solo; a none answer; no
-- answer in 10 s.
for _,case in ipairs({{function(w) w.members[2].linked=false end,'not a linked member of a session'},
    {function(w) w.ghosts[1].map=XION end,'they are on another map'},
    {function(w) w.vits['3'].life=3; w.vits['3'].hp=0 end,'they are down'},
    {function(w) w.vits=nil end,'they are down'},
    {function(w) w.vits['3'].zone=6 end,'they are in a solo area'}}) do
    t=going(case[1])
    ok,why=t.go('3')
    assert(ok==false and why==case[2] and #W.requests==0 and #W.said==0,tostring(why))
end
t=going(); assert(t.go('3')); W.spot=spot_id()..' none air'; run(t,0.25)
assert(#W.said==0 and #W.requests==1 and logged('none air'))
t=going(); assert(t.go('3')); run(t,10)
assert(#W.said==0 and #W.requests==1 and logged('no answer from member 3 in 10 s'))
-- go()'s guards again at her answer: she went down meanwhile, no warp, the log only.
t=going(); assert(t.go('3')); W.vits['3'].life,W.vits['3'].hp=3,0; W.spot=spot_id()..' 1000 0 0 0'; run(t,0.25)
assert(#W.said==0 and #W.requests==1 and logged('refused at the call: they are down'),last(W.requests))
-- press() takes o.back's answer first, true or false.
t=world(function(w) w.back=function() return true,'going back' end end)
local ok3,text=t.press(); assert(ok3==true and text=='going back' and #W.requests==0)
t=world(function(w) w.back=function() return false,'the game is not standalone' end end)
ok3,text=t.press(); assert(ok3==false and text=='the game is not standalone' and #W.requests==0)
-- coop travel spot: solo, co-op save; a world of Travel.WORLDS through FNAME_Find.
for _,case in ipairs({{{'100','-200','300'},'travel spot 100 -200 300 0'},
    {{'Xion','1','2','3'},'travel spot 1 2 3 0 Xion 77 0'}}) do
    t=world(function(w) w.mode='none'; w.names={Xion=77} end)
    assert(t.spot(table.unpack(case[1]))==true and last(W.requests)==case[2],last(W.requests))
end
t=world(function(w) w.mode='none' end); assert(select(2,t.spot('Nowhere','1','2','3')):find('not a world'))
t=world(function(w) w.mode='none' end); assert(select(2,t.spot('Xion','1','2','3')):find('not a name'))
t=world(function(w) w.mode='none' end); assert(select(2,t.spot('1.5','2','3')):find('whole'))
t=world(function(w) w.mode='none' end); assert(select(2,t.spot('1','2','10000001')):find('whole'))
t=world(); assert(select(2,t.spot('1','2','3')):find('solo only'))
assert(#W.requests==0)
-- A Lua error turns the follow off for the run, with one line.
t=world(function(w) w.names={Xion_Camp_10=1} end)
FName=nil
assert(t.press())
W.answer=asked_id()..' Xion Xion_Camp_10:1'
run(t,0.25)
assert(logged('travel off for this run') and #W.requests==1)
assert(not t.press())
-- The FName number lives in core/line.lua, the worlds' maps in core/worlds.lua: these names are theirs.
assert(Travel.number==require('core.line').number and Travel.WORLDS==require('core.worlds'))
-- SBO Xion (world/maps/sboxion through o.xion): the host there, us elsewhere: the press asks his spot (no camps?, no
-- activated read needed), then sboxion's enter('host', his point), with the going notice; no travel spot request.
local XMAP='/game/sbo_world/xion_p'
local function sboxion(w)
    w.xion={ready=function() return w.xion_why end,
        enter=function(name,at) w.entered={name=name,at=at}; return true,'asked' end,
        leave=function() w.left=(w.left or 0)+1; return true,'leave asked' end}
end
t=world(function(w) sboxion(w); w.her_map=XMAP; w.mate.zone=5; w.camps=nil end)
assert(t.press(),last(W.logs))
assert(last(W.requests):find('^spot%? %d+ 2$') and not table.concat(W.requests,'|'):find('camps%?'),last(W.requests))
W.spot=spot_id()..' 10 20 30 40'
run(t,0.25)
assert(W.entered and W.entered.name=='host' and W.entered.at.X==10 and W.entered.at.Y==20 and W.entered.at.Z==30
    and W.entered.at.Yaw==40,last(W.logs))
assert(last(W.said)==GOING and not table.concat(W.requests,'|'):find('travel spot'),last(W.said))
run(t,3)
assert(not t.press() and logged('the last travel was under 10 s ago'),'No second ask at once')
-- always: the way in starts by itself 5 s after the notice.
t=world(function(w) sboxion(w); w.her_map=XMAP; w.mate.zone=5; w.settings.follow_host='always' end)
run(t,5.25)
assert(last(W.requests):find('^spot%? %d+ 2$'),tostring(last(W.requests)))
-- SBO Xion not ready on this PC (no pak, rows refused): the noxion notice, nothing asked.
t=world(function(w) sboxion(w); w.xion_why='no pak'; w.her_map=XMAP; w.mate.zone=5 end)
ok,why=t.press()
assert(not ok and why=='no pak' and #W.requests==0 and last(W.said)==W_.noxion:format('Kaanta'),last(W.said))
-- sboxion off (no export): the host's type 5 is a solo area, as before.
t=world(function(w) w.her_map=XMAP; w.mate.zone=5 end)
assert(not t.press() and #W.requests==0 and last(W.said)==BUSY and logged('the host is in a solo area'))
-- The host's type 5 on another map than SBO Xion's: still a solo area.
t=world(function(w) sboxion(w); w.her_map=XION; w.mate.zone=5 end)
assert(not t.press() and #W.requests==0 and logged('the host is in a solo area'))
-- Us in SBO Xion, the host elsewhere: the way out is sboxion's leave (the reload of the co-op save), no camps?. Once
-- our map is another, the offer for his map shows again.
t=world(function(w) sboxion(w); w.her_map=DEDA; w.me={at={X=0,Y=0,Z=0},map=XMAP}; w.zonetype=5
    w.area='Zone_SBO_Xion'; w.camps=nil end)
run(t,0.25)
local DOFFER=W_.offer:format('Kaanta',DEDA:match('([^/]+)$'),'F7')
assert(last(W.said)==DOFFER,tostring(last(W.said)))
assert(t.press() and W.left==1 and #W.requests==0 and last(W.said)==GOING,last(W.logs))
W.me=nil; run(t,1) -- The reload.
W.me,W.zonetype,W.area={at={X=0,Y=0,Z=0},map=XION},1,'Zone_Xion_10'
W.camps=EVERY -- The native read of the activated camps, on her save's map.
local before=#W.said
run(t,0.25)
assert(#W.said==before+1 and last(W.said)==DOFFER,'The offer again: '..tostring(last(W.said)))
-- Both in SBO Xion, 200 m apart: no offer. A press moves nothing (no teleport inside SBO Xion).
t=world(function(w) sboxion(w); w.her_map=XMAP; w.me={at={X=0,Y=0,Z=0},map=XMAP}; w.ghost={X=20000,Y=0,Z=0}
    w.zonetype=5; w.area='Zone_SBO_Xion'; w.mate.zone=5 end)
run(t,6)
assert(#W.said==0 and #W.requests==0,tostring(last(W.said)))
assert(not t.press() and #W.requests==0 and logged('travel refused: SBO Xion has no travel inside it'))
-- Every member's answer in SBO Xion: its ground point. In another type-5 zone: none solo.
assert(answer(function(w) w.zonetype=5; w.area='Zone_SBO_Xion' end)=='spot 4 0 0 0 0')
assert(answer(function(w) w.zonetype=5; w.area='Zone_BossChallenge_X' end)=='spot 4 none solo')
-- G7's place (online/staff's teleport): with no link, no co-op save and no camp read. Outside a solo area SB's spot
-- warp (travel spot, quiet: no notice), its result in the log; then 10 s before the next.
local function solo_world(change)
    return world(function(w)
        w.mode,w.linked,w.slot,w.camps='none',false,'slot=story index=1',nil
        if change then change(w) end
    end)
end
t=solo_world()
ok,why=t.place(100,-200,300,90)
assert(ok and why=='spot' and last(W.requests)=='travel spot 100 -200 300 90' and #W.said==0 and not W.k2,tostring(why))
local kind
ok,why,kind=t.place(1,2,3,0)
assert(not ok and why=='a travel is under way' and kind=='busy' and #W.requests==1)
W.travel,W.calls='pending',1
run(t,0.25)
assert(#W.said==0 and logged('travel spot: SB took the travel'),last(W.logs))
ok,why=t.place(1,2,3,0)
assert(not ok and why=='the last travel was under 10 s ago' and #W.requests==1)
-- Its warp never starts (refused:stuck): the log only, then no place on this map until she is on another.
W.travel='refused:stuck'
run(t,10)
ok,why,kind=t.place(1,2,3,0)
assert(not ok and why=='the last warp never started on this map' and kind==nil and #W.said==0 and #W.requests==1,
    tostring(why))
W.me={at={X=0,Y=0,Z=0},map='/game/art/bg/worldmap/level_p/f01'}
run(t,0.25)
W.travel='idle'
assert(t.place(1,2,3,0)==true and #W.requests==2)
-- Inside a solo area (SBO Xion, a Boss Challenge zone): K2_TeleportTo then StopMovementImmediately, no request.
for _,area in ipairs({'Zone_SBO_Xion','Zone_BossChallenge_X'}) do
    t=solo_world(function(w) w.zonetype,w.area=5,area end)
    ok,why=t.place(10,20,-30,359)
    assert(ok and why=='teleport' and #W.requests==0 and W.k2.at.X==10 and W.k2.at.Y==20 and W.k2.at.Z==-30 and
        W.k2.rot.Yaw==359 and W.stopped==1,tostring(why))
end
ok,why=t.place(1,2,3,0)
assert(not ok and why=='the last travel was under 10 s ago')
-- The engine refuses the place; a K2 error answers false and the follow stays on.
t=solo_world(function(w) w.zonetype,w.k2_refused=5,true end)
ok,why,kind=t.place(1,2,3,0)
assert(not ok and why:find('engine refused') and kind==nil and not W.stopped)
t=solo_world(function(w) w.zonetype,w.k2_error=5,'boom' end)
ok,why=t.place(1,2,3,0)
assert(not ok and why=='boom' and not logged('travel off for this run'))
W.k2_error=nil
assert(t.place(1,2,3,0)==true and W.stopped==1)
-- Each guard refuses with no request and no move.
for _,case in ipairs({
    {function(w) w.engine='engine=on reason=pinned' end,'no travel in the native part'},
    {function(w) w.travel='refused:fault' end,'stopped by a fault'},
    {function(w) w.me=nil end,'no EVE','busy'},
    {function(w) w.life={state=3,hp=0} end,'our EVE is down','busy'},
    {function(w) w.warp='warping' end,'a warp or respawn','busy'},
    {function(w) w.paused=true end,'paused','busy'},
    {function(w) w.night=true end,'Night Operation','busy'},
    {function(w) w.cutscene=true end,'a cutscene','busy'},
    {function(w) w.fight=FIGHT:gsub('boss=0','boss=3') end,'a boss fight','busy'},
    {function(w) w.fight=FIGHT:gsub('battle=0','battle=1') end,'an enemy in battle','busy'}}) do
    for _,zone in ipairs({1,5}) do
        t=solo_world(function(w) w.zonetype=zone; case[1](w) end)
        ok,why,kind=t.place(1,2,3,0)
        assert(not ok and why:find(case[2],1,true) and kind==case[3] and #W.requests==0 and not W.k2,
            case[2]..': '..tostring(why)..' '..tostring(kind))
    end
end
t=solo_world()
for _,bad in ipairs({{1.5,0,0,0},{0,0,10000001,0},{0,0,0,360},{0,0,0,-1},{nil,0,0,0},{'1',0,0,0}}) do
    ok,why=t.place(bad[1],bad[2],bad[3],bad[4])
    assert(not ok and #W.requests==0,tostring(why))
end
print('travel_test ok')
