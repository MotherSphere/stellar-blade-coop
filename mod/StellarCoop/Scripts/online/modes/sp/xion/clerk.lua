-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.modes.sp's copy of online/modes/nightop/recruiter.lua's spawn and despawn and of
-- online/modes/nightop/roxanne.lua's choices, for the SP clerk in SBO Xion.
-- The SP clerk: a Xion guard (N_XionGuardA, the recruiter's model) beside plate_stall_keeper_2 at SBO Xion's vending
-- kiosk. Talking to him offers Survival Protocol (SP's page on its tier rows), Raid bosses (world.raids' page on its
-- raid rows) and the Beta Seeds shop (SP's page on its shop rows), above End Conversation. The kiosk's machines stay
-- scenery; the F5 and View spots of xion/spots.lua stay as they are.
-- At each SBO Xion load with SP installed, in memory for the game run and never saved:
-- 1. Three TheaterSelectDataTable test rows no graph lists (ROWS) get our labels in the menu's language and the exec
--    Success4 (End Conversation of his graph), each checked, written and read back through core/row_edit.lua.
-- 2. spclerk on: the native part (online/modes/sp/xion/clerk.h) points his list's entry in SB's select cache at those
--    three and Barry's End Conversation. Only once the spclerk line reads on does he come, so Barry's own rows (his
--    shop and SubQuest017's templates) never show on him.
-- 3. The unused test spawn row Test_Dialogue_01_E_CharS_022 becomes a ZoneEvent spawn (SpawnType 1 first and alone,
--    then the model, SaveType 0, no path, zone Zone_SBO_Xion, the recruiter's point TeleportPoint_Xion_MultiPlay of
--    E04_LD_Respawn, the graph Xion00_NPC_Barry_Test), its despawn filter LV_TempTestMap_LevelTargetFilter_001 is
--    pointed at it, then CreateSBZoneEvent(0, row). He is looked for every LOOK_EVERY s until LOOK_UNTIL s near the
--    point or the kiosk, then moved to KIOSK.
-- A pick is read from the select widgets (core/picks.lua): a line of ours opens its page AFTER s later, once the game
-- is not paused. Leaving SBO Xion takes him with the map and asks spclerk off. coop off fires CreateSBZoneEvent(5,
-- filter) while EVE is in SBO Xion; the native part takes no off after coop off, so his list keeps our four names
-- until the game restarts (only his test graph shows that list). The rows keep our labels.
local U=require('core.unreal')
local UE=require('UEHelpers')
local Row=require('core.row_edit')
local Clerk={}
Clerk.MAP='/game/sbo_world/xion_p' -- SBO Xion's map, as xion/spots.lua's Spots.MAP.
local SPAWN_TABLE='/Game/Local/Data/EventSpawnTable.EventSpawnTable'
local FILTER_TABLE='/Game/Local/Data/LevelTargetFilter.LevelTargetFilter'
local CHOICES='/Game/Local/Data/TheaterSelectDataTable.TheaterSelectDataTable'
-- Rows and names read in build 26123051's own paks (EventSpawnTable, LevelTargetFilter, TheaterSelectDataTable,
-- InteractionGraph Xion00_NPC_Barry_Test, exported from the installed game's base containers on 3 December 2026). No
-- other SBO module edits these rows.
Clerk.SPAWN,Clerk.SPAWN_ID='Test_Dialogue_01_E_CharS_022',75024022
local SHIPPED_MODEL,MODEL='N_ScavengerMaleA','N_XionGuardA'
Clerk.FILTER,Clerk.FILTER_ID='LV_TempTestMap_LevelTargetFilter_001',6604001
local FILTER_SHIPPED='LV_TempTestMap_E_CharS_001'
local POINT,ZONE='TeleportPoint_Xion_MultiPlay','Zone_SBO_Xion'
local GRAPH='/Game/GameDesign/Level/ToolData/InteractionGraph/Xion/Xion01/Xion00_NPC_Barry_Test.Xion00_NPC_Barry_Test'
local GUARD='CH_NPC_XionGuard_Blueprint_C' -- The class SB gives N_XionGuardA (recruiter.lua's GUARD).
Clerk.EXEC='Success4' -- His graph's End Conversation exec (Talk_End_Root).
-- The three rows, in the native part's order (clerk.h's kOurs, then Barry's TS_Xion_Barry_Choice_TEST_4): ID, list,
-- the shipped exec (NextTaskTagName None, priority 1, no condition), the page they open.
Clerk.ROWS={
    {row='Test_TS_SYS01_Spotter_Choice_1',id=180,list='Test_TS_SYS01_Spotter_Choice',exec='Success',kind='sp'},
    {row='Test_TS_SYS01_Spotter_Choice_2',id=181,list='Test_TS_SYS01_Spotter_Choice',exec='Success2',kind='raid'},
    {row='Test_TS_Emil_Choice_2',id=185,list='Test_TS_Emil_Choice',exec='Success2',kind='shop'},
}
-- Each choice's label in the menu's words (ui/text/): the SP spots' and the raid kiosk's own words.
Clerk.LABEL={sp=function(w) return w.spmenu.cabinet end,raid=function(w) return w.raids.title end,
    shop=function(w) return w.spmenu.vending end}
-- Where he stands: between plate_stall_keeper_2 (-584.6, 6624.0) and the vending spot where EVE stood (-385, 6648,
-- -962), at EVE's height there, facing as the keeper does. shortcut: a place from those two reads, not read with him;
-- coop sp clerk here moves him to EVE and logs the place to put here.
Clerk.KIOSK={X=-484.6,Y=6624.0,Z=-962.0,yaw=159}
Clerk.GO_OFF=150 -- cm: coop sp clerk go puts EVE this far from KIOSK on X
-- s: between looks for him after the spawn, then the last one; after a pick, before the page opens (his goodbye
-- first); how long a pick waits for the game to stop pausing; how long the swap may take to read on; between two
-- spclerk on asks while it reads otherwise (before and after he comes).
Clerk.LOOK_EVERY,Clerk.LOOK_UNTIL,Clerk.AFTER,Clerk.WAIT,Clerk.ARM_UNTIL,Clerk.ASK_EVERY=3,30,3,30,10,2
local NEAR=1.5 -- metres: "at the point" or "at the kiosk".
-- The only zone events this module may fire: his spawn row (0) and its despawn filter (5).
function Clerk.allowed(kind,name) return (kind==0 and name==Clerk.SPAWN) or (kind==5 and name==Clerk.FILTER) end
local find_name,index_of,one,get,edit=Row.find_name,Row.index_of,Row.one,Row.get,Row.edit
local why=U.why

-- The game side, on the game thread (FindAllOf only on a look, never each tick). log(text) writes a line.
function Clerk.game(log)
    local G={}
    local function class_of(object) return U.text(object:GetFullName()):match('^%S+') end
    local function location(actor) local v=U.value_of(actor:K2_GetActorLocation()); return {X=v.X,Y=v.Y,Z=v.Z} end
    local function her()
        local eve=U.valid(UE.GetPlayer())
        return eve and eve:IsA(U.find('/Script/SB.SBCharacter')) and eve or nil
    end
    local function zone_event(kind,name)
        assert(Clerk.allowed(kind,name),'zone event refused')
        U.find('/Script/SB.Default__SBBlueprintLibrary'):CreateSBZoneEvent(kind,find_name(name))
    end
    local function point()
        local found=nil
        U.each(FindAllOf('SBSpawnPoint') or {},function(_,p)
            p=U.valid(p)
            if p and not found and U.text(p.SpawnPointName)==POINT then found=p end
        end)
        return found
    end
    G.eve=her
    function G.valid(c) return U.valid(c)~=nil end
    -- The SBO Xion load EVE stands in (her address and her world's), or nil without her. shortcut: as recruiter.lua's
    -- xion_load, a reload that gives both the same addresses counts as the same load.
    function G.load()
        local eve=her()
        return eve and U.address(eve)..':'..U.address(eve:GetWorld()) or nil
    end
    -- The three rows ours, labels[kind] each. Gives the STOP line or nil.
    function G.rows(labels)
        for _,r in ipairs(Clerk.ROWS) do
            local label=labels[r.kind]
            local known={{'ID','n',one(r.id)},{'SelectDataName','name',one(index_of(find_name(r.list)))},
                {'InteractionGraphExec','name',one(index_of(find_name(r.exec)),index_of(find_name(Clerk.EXEC)))},
                {'NextTaskTagName','name',one(0)}}
            local stop=edit(CHOICES,r.row,known,{{'InteractionGraphExec','name',FName(Clerk.EXEC),
                index_of(find_name(Clerk.EXEC))},{'DisplayText','text',FText(label),label}},nil,'SP clerk')
            if stop then return stop end
        end
    end
    -- His characters: GUARD's class, not EVE, not in before (addresses), within NEAR of the point or of KIOSK.
    function G.find(before)
        local p=point()
        local spots={{X=Clerk.KIOSK.X,Y=Clerk.KIOSK.Y,Z=Clerk.KIOSK.Z},p and location(p)}
        local eve=her()
        local mine,found=eve and U.address(eve),nil
        U.each(FindAllOf('SBCharacter') or {},function(_,c)
            c=U.valid(c)
            if not c or found or class_of(c)~=GUARD then return end
            local a=U.address(c)
            if a==mine or before[a] then return end
            local at=location(c)
            for _,s in ipairs(spots) do if U.metres(at,s)<=NEAR then found=c end end
        end)
        return found
    end
    -- The addresses of every SBCharacter now (before a spawn).
    function G.before()
        local list={}
        U.each(FindAllOf('SBCharacter') or {},function(_,c) c=U.valid(c); if c then list[U.address(c)]=true end end)
        return list
    end
    -- Him moved to at ({X,Y,Z,yaw}). Gives where he stands then, as text.
    function G.place(c,at)
        c:K2_SetActorLocationAndRotation({X=at.X,Y=at.Y,Z=at.Z},{Pitch=0,Yaw=at.yaw,Roll=0},false,{},false)
        local v=location(c)
        return string.format('%.1f,%.1f,%.1f',v.X,v.Y,v.Z)
    end
    -- EVE moved to at ({X,Y,Z,yaw}), a test tool. Gives true, or nil without her.
    function G.go(at)
        local eve=her()
        if not eve then return nil end
        eve:K2_SetActorLocationAndRotation({X=at.X,Y=at.Y,Z=at.Z},{Pitch=0,Yaw=at.yaw,Roll=0},false,{},false)
        return true
    end
    -- EVE's place and yaw ({X,Y,Z,yaw}), or nil.
    function G.here()
        local eve=her()
        if not eve then return nil end
        local v,r=location(eve),U.value_of(eve:K2_GetActorRotation())
        return {X=v.X,Y=v.Y,Z=v.Z,yaw=r.Yaw}
    end
    -- The spawn: names, rows read back, then CreateSBZoneEvent(0). Gives nil, or the STOP line.
    function G.spawn()
        for _,text in ipairs({Clerk.SPAWN,MODEL,POINT,ZONE,Clerk.FILTER}) do
            if index_of(find_name(text))==0 then return text..' is not a name in this game run: nothing was changed' end
        end
        local s,z,named,model=find_name(Clerk.SPAWN),find_name(ZONE),find_name(POINT),find_name(MODEL)
        local same={{'ID','n',one(Clerk.SPAWN_ID)}}
        local known={same[1],{'CharacterAlias','list',one(tostring(index_of(find_name(SHIPPED_MODEL))),
            tostring(index_of(model)))}}
        for _,k in ipairs({'CheckAchievements','EventOnSpawning','EventOnDead','EventOnBattle','EventFirstTimeOnBattle',
            'ShopDataList'}) do known[#known+1]={k,'list',one('')} end
        -- SpawnType first, alone (recruiter.lua's order): a lost write stops while the row names its test level.
        local stop=edit(SPAWN_TABLE,Clerk.SPAWN,known,{{'SpawnType','n',1}},same,'SP clerk')
        if stop then return stop end
        -- The model: one FName in the row's CharacterAlias TArray (SBZoneEventSpawnTableProperty +0x20), as SB's
        -- spawn makes one zone record per entry. Written as an element, read back through a fresh FindRow.
        local dt=U.find(SPAWN_TABLE)
        local wrote,e=pcall(function() dt:FindRow(Clerk.SPAWN).CharacterAlias[1]=FName(MODEL) end)
        local back=get(dt:FindRow(Clerk.SPAWN),'CharacterAlias','list')
        if not wrote or back~=tostring(index_of(model)) then
            return string.format('%s CharacterAlias reads #%s after the write (%s): no SP clerk',Clerk.SPAWN,
                tostring(back),wrote and 'no error' or why(e))
        end
        known[2]={'CharacterAlias','list',one(tostring(index_of(model)))}
        known[#known+1]={'SpawnType','n',one(1)}
        -- SaveType 0 (None, +0x44): no zone record carries him into a save (recruiter.lua's).
        stop=edit(SPAWN_TABLE,Clerk.SPAWN,known,{{'SaveType','n',0},{'GoPathAfterSpawn','n',false},
            {'Zone','name',z,index_of(z)},{'SpawnPointName','name',named,index_of(named)},
            {'Interaction','text',GRAPH}},same,'SP clerk')
        if stop then return stop end
        log(string.format('clerk: spawn row %s #%d %s -> ZoneEvent spawn at %s, zone %s, save None, no path, graph '
            ..'Xion00_NPC_Barry_Test; read back',Clerk.SPAWN,Clerk.SPAWN_ID,MODEL,POINT,ZONE))
        local aliases=one(index_of(s))
        local vanilla=index_of(find_name(FILTER_SHIPPED))
        if vanilla~=0 then aliases[vanilla]=true end
        stop=edit(FILTER_TABLE,Clerk.FILTER,{{'ID','n',one(Clerk.FILTER_ID)},{'TargetType','n',one(2)},
            {'EventSpawnAlias','name',aliases}},{{'EventSpawnAlias','name',s,index_of(s)}},nil,'SP clerk')
        if stop then return stop end
        log(string.format('clerk: despawn filter %s #%d -> %s; read back',Clerk.FILTER,Clerk.FILTER_ID,Clerk.SPAWN))
        zone_event(0,Clerk.SPAWN)
    end
    -- The despawn, in SBO Xion with EVE once his filter names his row (stateless: works after a Lua reload).
    function G.despawn()
        local eve=her()
        if not eve or U.map_of(eve)~=Clerk.MAP then return false end
        local row=U.find(FILTER_TABLE):FindRow(Clerk.FILTER)
        local s=index_of(find_name(Clerk.SPAWN))
        if s==0 or row==nil or get(row,'EventSpawnAlias','name')~=s then return false end
        zone_event(5,Clerk.FILTER)
        return true
    end
    return G
end

-- o: game (Clerk.game's, or a fake), watcher (core/picks.lua's watcher), log(text), status() (coop-status.txt's
-- text), ask(line) (a native request: ok, said), me() (core/where.lua's), installed() (economy.installed: a file read,
-- asked once a load), words() (the menu's words), open(kind) (the page of 'sp', 'raid' or 'shop'), paused(), off()
-- (true after coop off), clock().
function Clerk.new(o)
    local g,log=o.game,o.log
    local st={step='away'} -- This load's: step, key, labels (text -> kind), times, the pick due.
    local said_line,asked_at,on_asked=nil,-math.huge,false
    local function line_of() return ('\n'..(o.status() or '')):match('\nspclerk=([^\r\n]*)') end
    local function ask(word)
        local ran,ok,said=pcall(o.ask,'spclerk '..word)
        log('clerk: spclerk '..word..': '..(ran and tostring(said) or why(ok)))
        on_asked=word=='on'
        asked_at=o.clock()
    end
    local function stop(text)
        st.step,st.why='stopped',text
        log('clerk: STOP: '..text)
    end
    -- One step of this load, by st.step.
    local function step(now,line)
        if st.step=='arm' then
            st.step='stopped' -- Unless the steps below go on.
            local ok,installed=pcall(o.installed)
            if not (ok and installed==true) then st.why='Survival Protocol is not installed'; return end
            local w=o.words()
            local labels,by={},{}
            for kind,label in pairs(Clerk.LABEL) do labels[kind]=label(w); by[labels[kind]]=kind end
            local ran,e=pcall(g.rows,labels)
            if not ran or e then return stop((ran and e) or why(e)) end
            st.by=by
            log('clerk: 3 rows read back as ours: '..labels.sp..' | '..labels.raid..' | '..labels.shop)
            ask('on')
            st.step,st.until_at='swap',now+Clerk.ARM_UNTIL
            return
        end
        if st.step=='swap' then
            if (line or ''):find('^on ') then
                local ran,found=pcall(g.find,{})
                if ran and found then -- He stands there already (a Lua reload in SBO Xion).
                    st.clerk,st.step=found,'ready'
                    return log('clerk: already here at '..g.place(found,Clerk.KIOSK))
                end
                local before=g.before()
                local fine,e=pcall(g.spawn)
                if not fine or e then return stop((fine and e) or why(e)) end
                log('clerk: CreateSBZoneEvent(0, '..Clerk.SPAWN..') called; looked for every '..Clerk.LOOK_EVERY
                    ..' s until +'..Clerk.LOOK_UNTIL..' s')
                st.step,st.before,st.since,st.look_at='look',before,now,now+Clerk.LOOK_EVERY
            elseif now>=st.until_at then
                stop('his list did not read on within '..Clerk.ARM_UNTIL..' s (spclerk='..tostring(line)
                    ..'): no clerk, so his graph\'s own rows never show')
            elseif now-asked_at>=Clerk.ASK_EVERY then -- Refused while SBO Xion loads (gate shut, cache unread).
                ask('on')
            end
            return
        end
        if st.step=='look' and now>=st.look_at then
            local found=g.find(st.before)
            if found then
                st.clerk,st.step=found,'ready'
                return log(string.format('clerk: +%d s: SP clerk at the kiosk: %s',math.floor(now-st.since+0.5),
                    g.place(found,Clerk.KIOSK)))
            end
            if now-st.since>=Clerk.LOOK_UNTIL then
                return stop('+'..Clerk.LOOK_UNTIL..' s: no new '..GUARD..' near '..POINT..' or the kiosk')
            end
            st.look_at=now+Clerk.LOOK_EVERY
            return
        end
        if st.step=='ready' then
            if not (line or ''):find('^on ') then -- The game rebuilt its cache: asked again, no pick taken meanwhile.
                if now-asked_at>=Clerk.ASK_EVERY then ask('on') end
                return
            end
            local eve=g.eve()
            if eve then
                o.watcher.watch(eve,now,function(text)
                    local kind=st.by[text]
                    if kind then
                        st.due={kind=kind,at=now+Clerk.AFTER}
                        log('clerk: '..kind..' picked: its page opens in '..Clerk.AFTER..' s')
                    end
                end)
            end
            local due=st.due
            if due and now>=due.at+Clerk.WAIT then
                st.due=nil
                log('clerk: STOP: '..due.kind..': the game stayed paused')
            elseif due and now>=due.at and not o.paused() then
                st.due=nil
                local ran,e=pcall(o.open,due.kind)
                log('clerk: '..due.kind..' page: '..(ran and 'opened' or 'STOP: '..why(e)))
            end
        end
    end
    local self={}
    -- Every 250 ms on the game thread (online/modes/sp/wiring.lua, after SP's relay), after coop off too.
    function self.tick()
        local now=o.clock()
        local line=line_of()
        if line~=said_line then
            said_line=line
            if line then log('clerk: spclerk='..line) end
        end
        if st.step=='off' then return end
        if o.off() then
            local ran,gone=pcall(g.despawn)
            log('clerk: coop off: '..(ran and (gone and 'CreateSBZoneEvent(5, '..Clerk.FILTER..') called'
                or 'nothing to despawn') or 'STOP: '..why(gone)))
            st={step='off'}
            o.watcher.reset()
            return
        end
        local m=o.me()
        if not (m and m.map==Clerk.MAP) then
            if st.step~='away' then -- He went with the map.
                st={step='away'}
                o.watcher.reset()
            end
            if on_asked then ask('off') end
            return
        end
        local key=g.load()
        if key~=st.key then
            st={step='arm',key=key}
            o.watcher.reset()
        end
        local ran,e=pcall(step,now,line)
        if not ran then stop(why(e)) end
    end
    -- coop sp clerk status: his step and the native line.
    function self.status()
        return true,string.format('SP clerk: %s%s; spclerk=%s',st.step,st.why and ' ('..st.why..')' or '',
            tostring(line_of()))
    end
    -- coop sp clerk here: him moved to where EVE stands, the place logged (for KIOSK).
    function self.here()
        if not (st.clerk and g.valid(st.clerk)) then return false,'no SP clerk stands in SBO Xion now' end
        local at=g.here()
        if not at then return false,'no EVE in the world' end
        local text=g.place(st.clerk,at)
        log(string.format('clerk: here: KIOSK={X=%.1f,Y=%.1f,Z=%.1f,yaw=%.0f}',at.X,at.Y,at.Z,at.yaw))
        return true,'SP clerk moved to '..text
    end
    -- coop sp clerk go: EVE moved to the kiosk, GO_OFF in front of his place (a test tool, SBO Xion only).
    function self.go()
        local m=o.me()
        if not (m and m.map==Clerk.MAP) then return false,'EVE is not in SBO Xion' end
        local k=Clerk.KIOSK
        if not g.go({X=k.X+Clerk.GO_OFF,Y=k.Y,Z=k.Z,yaw=k.yaw+180}) then return false,'no EVE in the world' end
        log('clerk: go: EVE moved to the kiosk')
        return true,'EVE moved to the kiosk of the SP clerk'
    end
    return self
end
return Clerk
