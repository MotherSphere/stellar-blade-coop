-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/maps/matrix13/level/travel.lua with fake UE4SS objects and a fake follow. Its rows match
-- native/src/world/maps/matrix13/mxiii_rows.h's recipes and patches batch by batch (names, templates, IDs, each patched
-- field's kind and value, no field more). The dev rows first: the camp, then 7 env-spawn rows that all name it, the
-- kit's 6 each bound by its own name to a placed object, then zone 30's camp and its one row in Zone_DLC02_30, then
-- zone 40's two shipped trigger rows patched in place to start enabled. The Paks folder comes from the mod folder; the
-- test pak counts only when its .utoc in ~mods or LogicMods names WorldMap_DLC_01, Level_P and MXIII_P.umap, with its
-- .pak and .ucas beside it; it is v5 when its .utoc also names MXIII_Camps_A.umap and its .ucas DLC02_00_Camp_00, v4
-- with that name alone, v3 when its .ucas names DLC02_30_Camp_01, v2 when it names DLC02_10_EnvS, else v1. coop mxiii:
-- usage; busy; without the follow, with a follow guard failing, without the test pak or with one before v5 it asks
-- nothing (the pak looked for once a command, by its file, never by StaticFindObject) or with another batch not in
-- (mxspawn, mxenv, mxupper, mxmiddle, mxlower, lion, gardener: those go
-- in at the title only) it asks nothing; with all of them it asks the mxiii rows with the 20 addresses, waits for the
-- mxiii line, reads the 15 rows back, then asks the follow's probe for DLC02_00_Camp_00 (a camp in no table) and names
-- the way out; a native refusal, a row that reads back wrong or a probe the follow refuses ends it with no travel; rows
-- already in are read back with no ask; coop off ends the wait, and no travel follows. coop mxiii leave: the follow's
-- probe for the camp EVE respawned at when coop mxiii asked its travel, else the one she respawns at, else the first
-- travel camp the read lists as activated. coop mxiii 30: on v1 to v4 nothing asked; on v5 the same rows, then the
-- probe for DLC02_30_Camp_01; leave from there still takes the camp of before coop mxiii. The title's batch: the same
-- rows with no EVE, only at the title on the co-op save files with the test pak (before v5 too, said once a Lua load),
-- once a game run, asked again after a shut gate (at most 4 times a visit of the title) or a coop off during the
-- wait, never after another refusal; its end
-- says whether the title closed during the wait. The optional mxrecords batch: only with recordtext=ready. The optional
-- mxnames batch: asked last, only with camptext=ready, and
-- no travel waits for it; the optional mxlily batch: asked once the gardener's line has its answer, holding no batch
-- back, with no travel waiting for it.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local clock=0
os.clock=function() return clock end
local function fname(t) return {type=function() return 'FName' end,ToString=function() return t end} end
FName=fname
local next_address=0x60000
local function object(fields)
    next_address=next_address+0x100
    local at=next_address
    local o=fields or {}
    o.type=function() return 'UObject' end
    o.IsValid=o.IsValid or function(self) return not self.destroyed end
    o.GetAddress=function() return at end
    return o
end
local invalid=object({destroyed=true})
local function is(...)
    local set={...}
    return function(_,c)
        for _,p in ipairs(set) do if c.path==p then return true end end
        return false
    end
end
local classes={}
local function class(path)
    classes[path]=classes[path] or object({path=path})
    return classes[path]
end
local player,pc
package.loaded.UEHelpers={GetPlayer=function() return player end,GetPlayerController=function() return pc end}
local M=require('world.maps.matrix13.level.travel')
local Enemy=require('core.enemy')

-- The rows against world/maps/matrix13/mxiii_rows.h, batch by batch (both written by tools/mxiii_rows.py from one data
-- file): names, templates, IDs, each patched field's kind and value, no field more. Then the dev rows first, in their
-- order.
local TABLES={character='CharacterTable',camp='ZoneCampTable',env='ZoneEnvSpawnTable',trigger='ZoneTriggerTable',
    spawn='EventSpawnTable',eitem='EventItemTable',zevent='ZoneEventTable',transition='WorldTransitionTable',
    envc='EventEnvControlTable',warp='EventZoneWarpTable',effvol='EffectVolumeTable',condition='ConditionTable',
    cgroup='ConditionGroupTable',album='AlbumTable',achievement='AchievementTable',puzzle='PuzzleStringArrayTable'}
local KINDS={name='n',string='s',names='N',strings='S'}
local function check_batch(src,cname,rows)
    local patches={}
    for at,kind,value,text,field in assert(src:match('constexpr Patch '..cname..'Patches%[%] = {\n(.-)\n};'))
        :gmatch('{(0x%x+), Kind::(%w+), ([%d%.%-]+)f?,%s*([^}]-)},%s*// ([%w_]+)') do
        patches[#patches+1]={at=tonumber(at),kind=kind,f=tonumber(value),text=text:match('^"(.*)"$'),field=field}
    end
    local n=0
    for t,name,donor,id,first,count in assert(src:match('constexpr Row '..cname..'Recipe%[%] = {\n(.-)\n};'))
        :gmatch('{Table::(%a+), "([%w_]+)", "([%w_]+)", (%d+)u?, (%d+), (%d+)}') do
        n=n+1
        local r=assert(rows[n],'Lua lacks '..name)
        assert(r.table==TABLES[t] and r.name==name and r.id==tonumber(id),name)
        assert(#r.checks==tonumber(count),name..': '..#r.checks..' checks, '..count..' patches')
        for p=tonumber(first)+1,tonumber(first)+tonumber(count) do
            local pt,found=patches[p],nil
            for _,c in ipairs(r.checks) do if c[1]==pt.field then found=c end end
            assert(found,name..' lacks '..pt.field)
            if pt.kind=='u8' then assert((found[2]=='e' or found[2]=='b') and found[3]==pt.f,name..' '..pt.field)
            elseif pt.kind=='f32' or pt.kind=='i32' then
                assert(found[2]==(pt.kind=='f32' and 'f' or 'i') and math.abs(found[3]-pt.f)<1e-4,name..' '..pt.field)
            else assert(KINDS[pt.kind]==found[2] and found[3]==pt.text,name..' '..pt.field) end
        end
    end
    assert(n==#rows and n>0,cname..': '..n..' rows')
    return n,#patches
end
do
    local f=assert(io.open('native/src/world/maps/matrix13/mxiii_rows.h'))
    local src=f:read('a')
    f:close()
    assert(check_batch(src,'kMxiii',M.ROWS)==75)
    local words={}
    for _,b in ipairs(M.BATCHES) do
        words[#words+1]=b.word
        if b.word:find('^mx') then check_batch(src,'kM'..b.word:sub(2),b.rows) end
    end
    assert(table.concat(words,' ')=='mxspawn mxenv mxupper mxmiddle mxlower lion gardener mxlily mxnames mxrecords',
        'The title order after mxiii')
    -- The Lion's and the Gardener's batches: the rows of world/maps/matrix13/level/boss_rows.lua (its copy of
    -- fight/bosses/lion_rows.lua's) in order, built here as fight/bosses/lion.lua and gardener.lua build theirs (Matrix
    -- XIII's copy of those two lines, November 2026).
    local R,shared=require('world.maps.matrix13.level.boss_rows'),0
    local OWN={lion=R.ROWS,gardener=R.GARDENER}
    for _,b in ipairs(M.BATCHES) do
        local own=OWN[b.word]
        if own then
            assert(#b.rows==#own and #b.rows>0,b.word..': not the rows of world/maps/matrix13/level/boss_rows.lua')
            for i,r in ipairs(own) do
                local row=b.rows[i]
                assert(row.table==r[1] and row.name==r[2] and row.id==r[3] and row.checks==r[4],b.word..' '..r[2])
            end
            shared=shared+1
        end
    end
    assert(shared==2)
    -- The dev rows: the camp, 7 env rows that name it (base 900 and kit 901 to 906, bound by their own name to the
    -- objects the pak places, so with no blueprint or spawn point of their own), zone 30's rest stop and its row, zone
    -- 40's two triggers.
    assert(M.ROWS[1].name==M.CAMP and M.ROWS[1].table=='ZoneCampTable')
    local function check(r,field) for _,c in ipairs(r.checks) do if c[1]==field then return c[3] end end end
    for i=2,8 do
        local r=M.ROWS[i]
        assert(r.table=='ZoneEnvSpawnTable' and check(r,'TargetCamp')==M.CAMP and check(r,'EnvActorName')==r.name,
            r.name)
        assert(check(r,'SpawnPointName')==nil and check(r,'EnvBPPath')==nil,r.name)
    end
    -- The other full camps' kits still spawn: DLC02_20_Camp_01's vending machine at the point of its own name.
    local machine
    for _,r in ipairs(M.ROWS) do if r.name=='DLC02_20_EnvS_049' then machine=r end end
    assert(check(machine,'SpawnPointName')==machine.name
        and check(machine,'EnvBPPath')=='/Game/GameDesign/Level/ZoneEnv/Env_VendingMachine.Env_VendingMachine_C')
    assert(check(M.ROWS[8],'LinkEnvSpawnList')=='DLC02_10_EnvS_901|DLC02_10_EnvS_902|DLC02_10_EnvS_900|'
        ..'DLC02_10_EnvS_903|DLC02_10_EnvS_904|DLC02_10_EnvS_905')
    assert(M.ROWS[9].name==M.CAMP30 and check(M.ROWS[9],'CampType')==2
        and check(M.ROWS[9],'CoinSpawnPointName')=='DLC02_30_E_ItemS_001')
    assert(M.ROWS[10].name=='DLC02_30_EnvS_900' and check(M.ROWS[10],'ZoneList')=='Zone_DLC02_30'
        and check(M.ROWS[10],'TargetCamp')==M.CAMP30)
    for i=11,12 do
        assert(M.ROWS[i].table=='ZoneTriggerTable' and check(M.ROWS[i],'InitActivate')==1
            and M.ROWS[i].checks[1][4]==true,M.ROWS[i].name)
    end
end
-- What the read-back log says of the mxiii batch: its rows, fields and fields that differ from the template.
local FIELDS,CHANGED=0,0
for _,r in ipairs(M.ROWS) do
    FIELDS=FIELDS+#r.checks
    for _,c in ipairs(r.checks) do CHANGED=CHANGED+(c[4] and 1 or 0) end
end
local READ_BACK=string.format('rows read back through FindRow: 75/75 authored rows, %d fields as written (%d differ '
    ..'from the template row)',FIELDS,CHANGED)

-- The Paks folder from the mod folder, under UE4SS's ue4ss folder or not; none outside SB\Binaries\Win64.
assert(M.paks_of('C:\\G\\SB\\Binaries\\Win64\\ue4ss\\Mods\\StellarCoop')=='C:\\G\\SB\\Content\\Paks')
assert(M.paks_of('D:/Steam/SB/Binaries/Win64/Mods/StellarCoop')=='D:/Steam/SB\\Content\\Paks')
assert(M.paks_of('mod/StellarCoop')==nil and M.paks_of(nil)==nil)
-- The test pak: its .utoc in ~mods, else LogicMods, naming the map's folders and the map in its directory index, with
-- its .pak and .ucas beside it.
local PAKS='C:\\G\\SB\\Content\\Paks'
local MODS,LOGIC=PAKS..'\\~mods\\zMXIII_P.utoc',PAKS..'\\LogicMods\\zMXIII_P.utoc'
local UTOC='-==--==--==--==-\0\0../../../\0SB\0Content\0WorldMap_DLC_01\0Level_P\0MXIII_P.umap\0SubLevel\0'
-- v1's .ucas: MXIII_10_LD's name map with the enemies' and the camp's points; v2's adds the kit's FName base.
local UCAS1=('\0'):rep(16)..'\20DLC02_10_E_CharS_001\16DLC02_10_Camp_01\12SBSpawnPoint'
-- The kit's name starts at byte 100280, as in the v2 build, so a short read of the .ucas finds no v2.
local UCAS2=UCAS1..('\0'):rep(100278-#UCAS1)..'\13DLC02_10_EnvS\20DLC02_10_E_ItemS_001'
-- v3's adds the zone 30 camp's point, whole (FName keeps _01 as text).
local UCAS3=UCAS2..'\16DLC02_30_Camp_01'
-- v4's adds the Tetrapod camp's point, whole too.
local UCAS4=UCAS3..'\16DLC02_00_Camp_00'
-- v5's .utoc adds the zone 10 camps' level to the directory index; its .ucas is v4's.
local UTOC5=UTOC..'MXIII_Camps_A.umap\0'
local files,reads={},{}
local function read(path,limit,offset) -- files.read: at most limit bytes, from offset.
    reads[#reads+1]=path
    assert(limit and limit>=1,'A bounded read')
    offset=offset or 0
    return files[path] and files[path]:sub(offset+1,offset+limit)
end
local function put(utoc,text,ucas) -- The three files of the container (v1's .ucas unless given), or its .utoc alone.
    files[utoc]=text or UTOC
    if not text then files[utoc:sub(1,-6)..'.pak'],files[utoc:sub(1,-6)..'.ucas']='',ucas or UCAS1 end
end
local function put5(utoc) put(utoc,nil,UCAS4); files[utoc]=UTOC5 end -- The v5 container.
local where,why=M.find_map(PAKS,read)
assert(where==nil and why=='no '..MODS..' or '..LOGIC and #reads==2,why)
files[LOGIC]=UTOC
where,why=M.find_map(PAKS,read)
assert(where==nil and why=='no '..PAKS..'\\LogicMods\\zMXIII_P.pak beside '..LOGIC,'A .utoc without its .pak: '..why)
files[PAKS..'\\LogicMods\\zMXIII_P.pak']=''
where,why=M.find_map(PAKS,read)
assert(where==nil and why=='no '..PAKS..'\\LogicMods\\zMXIII_P.ucas beside '..LOGIC,'Nor without its .ucas: '..why)
put(LOGIC)
local version
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==1,'v1: no kit point in its .ucas')
put(LOGIC,nil,UCAS2)
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==2,'v2: the kit points named in its .ucas')
put(LOGIC,nil,UCAS3)
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==3,'v3: the zone 30 camp point named in its .ucas')
put(LOGIC,nil,UCAS4)
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==4,'v4: the Tetrapod camp point named in its .ucas')
put5(LOGIC)
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==5,"v5: the zone 10 camps' level named in its .utoc")
files[PAKS..'\\LogicMods\\zMXIII_P.ucas']=UCAS3
where,version=M.find_map(PAKS,read)
assert(where==LOGIC and version==3,'That level with no Tetrapod camp point: no v5 ('..tostring(version)..')')
put(LOGIC)
put(MODS,'-==--==--==--==-\0Matrix_XI.umap\0')
where,why=M.find_map(PAKS,read)
assert(where==nil and why==MODS..' does not hold WorldMap_DLC_01','~mods first: a container of that name without the map')
put(MODS,'-==--==--==--==-\0SB\0Content\0WorldMap\0Dungeon_P\0MXIII_P.umap\0')
where,why=M.find_map(PAKS,read)
assert(where==nil and why==MODS..' does not hold WorldMap_DLC_01','The map under another folder: '..why)
put(MODS,'-==--==--==--==-\0SB\0Content\0WorldMap_DLC_01\0Level\0MXIII_P.umap\0')
where,why=M.find_map(PAKS,read)
assert(where==nil and why==MODS..' does not hold Level_P','The map under another level folder: '..why)
put(MODS)
assert(M.find_map(PAKS,read)==MODS)
where,why=M.find_map(nil,read)
assert(where==nil and why:find('game folder is unknown',1,true))
-- A full map's container: its .utoc's header (UE 4.26, 144 bytes), 2 chunks and 3 compression blocks giving the
-- .ucas's size; the .ucas read window after window (here 1000 bytes each) until both names are seen, a name across two
-- windows found, nothing read past the blocks' end.
do
    local function utoc(blocks)
        local t='-==--==--==--==-'..string.pack('<BBI2I4I4I4I4I4I4I4I4',2,0,0,144,2,#blocks,12,0,32,65536,0)
        t=t..('\0'):rep(144-#t)..('\0'):rep(2*22)
        for _,b in ipairs(blocks) do t=t..string.pack('<I5I3I3B',b[1],b[2],b[2],0) end
        return t..'SB\0Content\0WorldMap_DLC_01\0Level_P\0MXIII_P.umap\0'
    end
    assert(M.ucas_size(utoc({{0,1000},{1000,1000},{2000,1200}}))==3200)
    assert(M.ucas_size(UTOC)==nil and M.ucas_size('-==--==--==--==-')==nil,'Not a header: no size')
    local window=M.WINDOW
    M.WINDOW=1000
    local big=('\0'):rep(980)..'\13DLC02_10_EnvS'..('\0'):rep(1500)..'\16DLC02_30_Camp_01'..('\0'):rep(4000)
    files={}
    files[MODS]=utoc({{0,1000},{1000,1000},{2000,1200}})
    files[MODS:sub(1,-6)..'.pak'],files[MODS:sub(1,-6)..'.ucas']='',big
    reads={}
    where,version=M.find_map(PAKS,read)
    assert(where==MODS and version==3,'v3 from the third window: '..tostring(version))
    assert(#reads==6,'The .utoc, the .pak, every window of the .ucas, no Tetrapod name in it: '..#reads)
    files[MODS]=utoc({{0,1000},{1000,500}}) -- The blocks end before the zone 30 name: never read.
    reads={}
    where,version=M.find_map(PAKS,read)
    assert(where==MODS and version==2 and #reads==4,'v2, two windows: '..tostring(version)..' '..#reads)
    M.WINDOW=window
end

-- The world: EVE, the 32 tables with Matrix XIII's rows as the native part writes them, the follow.
local world=object({GetFullName=function() return 'World /Game/Art/BG/WorldMap/Dungeon_P/Matrix_XI.Matrix_XI' end})
local eve=object({IsA=is('/Script/SB.SBCharacter')})
eve.GetWorld=function() return world end
player=eve
local tables,looked={},{}
local function fresh(t)
    local rows={}
    local all={table.unpack(M.ROWS)}
    for _,batch in ipairs(M.BATCHES) do
        if batch.word:find('^mx') then for _,r in ipairs(batch.rows) do all[#all+1]=r end end
    end
    for _,r in ipairs(all) do
        if r.table==t then
            local x=rows[r.name] or {ID=r.id} -- mxnames patches the mxiii batch's camps.
            for _,c in ipairs(r.checks) do
                local v=c[3]
                if c[2]=='n' then v=fname(v)
                elseif c[2]=='N' or c[2]=='S' then
                    v={}
                    for item in (c[3]..'|'):gmatch('([^|]*)|') do v[#v+1]=c[2]=='N' and fname(item) or item end
                end
                x[c[1]]=v
            end
            rows[r.name]=x
        end
    end
    return rows
end
for _,t in ipairs(Enemy.TABLES) do
    tables[t]=object({rows=fresh(t),IsA=is('/Script/Engine.DataTable'),
        FindRow=function(self,name) return self.rows[name] end,
        AddRow=function() error('never AddRow on an SB table') end})
end
-- Two tables this batch never writes, not loaded: they must not stop it (the title's batch keeps a save parked in the
-- area loading with its camp rows).
tables.LevelTargetFilter,tables.TheaterSelectDataTable=nil,nil
local gameplay=object({GetWorldDeltaSeconds=function() return 0.02 end})
StaticFindObject=function(path)
    looked[#looked+1]=path
    if path=='/Script/Engine.Default__GameplayStatics' then return gameplay end
    if path:find('^/Script/') then return class(path) end
    local t=path:match('^/Game/Local/Data/(%a+)%.%a+$')
    return t and tables[t] or invalid
end
FindAllOf=function() return {} end
local lines,asked,probes={},{},{}
local status_text
local follow={ready=true}
local travel={
    ready=function() return follow.ready==true,follow.why end,
    camps=function() return follow.list,follow.rested end, -- No list: rested says why.
    probe=function(alias,any)
        probes[#probes+1]={alias,any}
        if follow.probe then return false,follow.probe end
        return true,'travel '..alias..' asked: the result follows in this log and in coop-link.log'
    end}
local have_travel=true
local function new(paks)
    return M.new({log=function(m) lines[#lines+1]=m end,
        ask=function(line) asked[#asked+1]=line; return true,'asked the native part: '..line end,
        status=function() return status_text end,travel=function() return have_travel and travel or nil end,
        paks=paks,read=read})
end
local function last() return lines[#lines] end
local function logged(text) for _,l in ipairs(lines) do if l:find(text,1,true) then return l end end end
-- The other batches' lines, every one in (coop mxiii travels only then); others: those mxiii_status writes. No mxnames
-- line: every travel below goes without it, the optional batch it waits for never.
local OTHERS=''
for _,b in ipairs(M.BATCHES) do
    if not b.optional then OTHERS=OTHERS..string.format('%s=rows added=%d/%d asks=1 spawns=? char=0/0 skills=0/0 stance=0/0\n',b.word,
        #b.rows,#b.rows) end
end
local others=OTHERS
local function mxiii_status(t) status_text='mod=v\nslot=coop index=4 marker=4\n'..others..'mxiii='..t..'\nlast=x\n' end
local ROWS_IN='rows added=75/75 asks=%d spawns=? char=0/0 skills=0/0 stance=0/0'
-- Only the six tables its rows go into, in kLionTables' order.
local REQUEST=string.format('mxiii rows ZoneCampTable=0x%x ZoneEnvSpawnTable=0x%x ZoneTriggerTable=0x%x '
    ..'EventSpawnTable=0x%x EventItemTable=0x%x WorldTransitionTable=0x%x',tables.ZoneCampTable:GetAddress(),
    tables.ZoneEnvSpawnTable:GetAddress(),tables.ZoneTriggerTable:GetAddress(),tables.EventSpawnTable:GetAddress(),
    tables.EventItemTable:GetAddress(),tables.WorldTransitionTable:GetAddress())

local mx=new(PAKS)
mxiii_status('off')
-- Usage, the follow missing or refusing, the test pak missing: nothing asked, no table looked up.
local ok
ok,why=mx.command('now'); assert(ok==false and why=='Use: coop mxiii [30|leave|boss|warp [n|name]]',why)
ok,why=mx.command('31'); assert(ok==false and why=='Use: coop mxiii [30|leave|boss|warp [n|name]]',why)
have_travel=false
ok,why=mx.command(); assert(ok==false and why=='coop mxiii needs the Steam link',why)
have_travel=true
follow.ready,follow.why=false,'coop travel probe is solo only: leave the session first (coop leave)'
reads={}
ok,why=mx.command()
assert(ok==false and why=='coop mxiii: coop travel probe is solo only: leave the session first (coop leave): nothing '
    ..'was asked' and #reads==0,why)
assert(last()=='refused: coop travel probe is solo only: leave the session first (coop leave)',last())
follow.ready,follow.why=true,nil
files={}
ok,why=mx.command()
assert(ok==false and why=='coop mxiii needs the zMXIII_P test pak in Paks\\~mods or Paks\\LogicMods (no '..MODS..' or '
    ..LOGIC..'): nothing was asked',why)
ok,why=new(nil).command()
assert(ok==false and why:find('game folder is unknown',1,true),why)
assert(#asked==0 and #looked==0 and #probes==0,'Nothing asked, nothing looked up')

-- Another batch not in (the title's chain cut short by a save loaded early, or no line from an older native part):
-- the batch named, nothing asked and no travel.
put5(LOGIC)
others=(OTHERS:gsub('mxspawn=rows[^\n]*','mxspawn=waiting added=0/51 asks=1 spawns=? why=busy ticks=3'))
mxiii_status('off')
ok,why=mx.command()
assert(ok==false and why=='coop mxiii: the Matrix XIII Naytiba rows are not in (waiting): return to the title with the '
    ..'co-op save files, then run coop mxiii again' and #asked==0 and #probes==0,tostring(why))
assert(last()=='refused: mxspawn rows not in',last())
others=(OTHERS:gsub('gardener=[^\n]*\n',''))
mxiii_status('off')
put(LOGIC,nil,UCAS4)
ok,why=mx.command('30')
assert(ok==false and why:find('^coop mxiii 30 needs the v5 zMXIII_P test pak'),'The pak checks first: '..tostring(why))
put5(LOGIC)
ok,why=mx.command('30')
assert(ok==false and why=='coop mxiii 30: the Gardener rows are not in (no line): return to the title with the co-op '
    ..'save files, then run coop mxiii 30 again' and #asked==0 and #probes==0,tostring(why))
others=OTHERS
mxiii_status('off')
-- With everything there (a v5 pak): the checks line with its version, its 3 tables, one ask, then the wait.
put5(LOGIC)
reads={}
clock=100
ok,why=mx.command()
assert(ok and why=='Matrix XIII rows asked of the native part: the read-back follows once they are in ([MX] lines).'
    and #asked==1 and asked[1]==REQUEST,tostring(why))
assert(#reads==4 and logged('checks: solo on a co-op save, the native travel idle, '..LOGIC..' holds '
    ..'WorldMap_DLC_01/Level_P/MXIII_P.umap beside its .pak and .ucas; test pak v5 (MXIII_Camps_A.umap in its .utoc: '
    ..'v4, and the zone 10 camp kits are placed objects of MXIII_Camps_A)'))
assert(logged('tables: 6/6 found: '..REQUEST:sub(12)),'R1 with every address')
for _,p in ipairs(looked) do assert(not p:find('MXIII',1,true),'No StaticFindObject of the map: '..p) end
ok,why=mx.command(); assert(ok==false and why=='coop mxiii is busy (the wait for the Matrix XIII rows): try again in a '
    ..'few seconds',why)
mxiii_status('waiting added=0/2 asks=0 spawns=? why=busy ticks=3')
clock=100.25; assert(mx.tick()==nil and #probes==0)
local before=#reads
mxiii_status(ROWS_IN:format(1))
clock=100.5
ok,why=mx.tick()
assert(ok and why=='coop mxiii: the rows are in and the travel to DLC02_00_Camp_00 is asked ([TR] lines follow); way '
    ..'out: coop mxiii leave',
    tostring(why))
assert(#probes==1 and probes[1][1]=='DLC02_00_Camp_00' and probes[1][2]==true and #reads==before,
    'The probe for the Tetrapod camp, beside Lily, the pak not looked for again')
assert(logged(READ_BACK))
assert(lines[#lines-1]=='travel to DLC02_00_Camp_00 asked: travel DLC02_00_Camp_00 asked: the result follows in this '
    ..'log and in coop-link.log',lines[#lines-1])
assert(last():find('^if %[TR%] says SB refused DLC02_00_Camp_00: SB lists the camps when its world starts'),last())
-- On a v4 pak (no MXIII_Camps_A: the zone 10 camps would have no kit) coop mxiii and coop mxiii 30 refuse after the
-- checks, nothing asked and nothing probed; on v5 coop mxiii 30 goes to its own camp.
put(LOGIC,nil,UCAS4)
local probed,asks=#probes,#asked
for _,extra in ipairs({false,'30'}) do
    local command=extra and 'coop mxiii 30' or 'coop mxiii'
    ok,why=mx.command(extra or nil)
    assert(ok==false and why==command..' needs the v5 zMXIII_P test pak: '..LOGIC..' is v4, with no MXIII_Camps_A.umap '
        ..'for the zone 10 camps\' objects: nothing was asked' and #probes==probed and #asked==asks,tostring(why))
    assert(last()=='refused: test pak v4 has no MXIII_Camps_A.umap',last())
end
assert(logged('v4 (DLC02_00_Camp_00 point in its .ucas: coop mxiii arrives beside Lily at the Tetrapod'))
put5(LOGIC)
ok,why=mx.command('30')
assert(ok and probes[#probes][1]=='DLC02_30_Camp_01',tostring(why))
probes[#probes]=nil

-- Rows already in: read back and the travel asked at once, no new ask; a probe the follow refuses says so.
follow.probe='a travel is under way'
ok,why=mx.command()
assert(ok==false and why=='coop mxiii: the rows are in, but no travel: a travel is under way' and #asked==1
    and #probes==2,tostring(why))
assert(logged("rows already in (75/75; SB's lookups by ID: char 0/0, skills 0/0, stance 0/0): not added again"))
follow.probe=nil
-- An ID read back signed (UE4SS's view of a uint32 above 2^31) still matches; a TargetCamp that differs stops it.
local env=tables.ZoneEnvSpawnTable.rows.DLC02_10_EnvS_900
env.ID=2800032900-4294967296
ok,why=mx.command(); assert(ok and #probes==3,tostring(why))
env.ID=2800032900
env.TargetCamp=fname('SE02_Camp_02')
ok,why=mx.command()
assert(ok==false and why=='A Matrix XIII row reads back wrong (DLC02_10_EnvS_900 TargetCamp reads "se02_camp_02", not '
    ..'"DLC02_10_Camp_01"): no travel.' and #probes==3,tostring(why))
env.TargetCamp=fname('DLC02_10_Camp_01')
-- A kit row whose blueprint path (an FString) or link list (FNames) differs stops it too.
local spawned=tables.ZoneEnvSpawnTable.rows.DLC02_20_EnvS_049
local path=spawned.EnvBPPath
spawned.EnvBPPath='/Game/GameDesign/Level/ZoneEnv/Env_VendingMachine_Simple.Env_VendingMachine_Simple_C'
ok,why=mx.command()
assert(ok==false and why:find('(DLC02_20_EnvS_049 EnvBPPath reads "/Game/GameDesign/Level/ZoneEnv/Env_VendingMachine_'
    ..'Simple.',1,true) and #probes==3,tostring(why))
spawned.EnvBPPath=path
local vending=tables.ZoneEnvSpawnTable.rows.DLC02_10_EnvS_906
local links=vending.LinkEnvSpawnList
vending.LinkEnvSpawnList={fname('DLC02_10_EnvS_420')}
ok,why=mx.command()
assert(ok==false and why:find('(DLC02_10_EnvS_906 LinkEnvSpawnList reads "dlc02_10_envs_420", not "DLC02_10_EnvS_901|',
    1,true) and #probes==3,tostring(why))
vending.LinkEnvSpawnList=links
-- A shipped trigger row that reads as shipped (the patch did not land) stops it: zone 40's still disabled.
local t40=tables.ZoneTriggerTable.rows.DLC02_40_ZTrigger_001
t40.InitActivate=2
ok,why=mx.command()
assert(ok==false and why=='A Matrix XIII row reads back wrong (DLC02_40_ZTrigger_001 InitActivate reads "2", not "1"): '
    ..'no travel.' and #probes==3,tostring(why))
t40.InitActivate=1
-- A v1 pak: the checks line says so, then the refusal; back on v5 the rows and the travel are the same.
put(LOGIC)
ok,why=mx.command(); assert(ok==false and why:find('^coop mxiii needs the v5 zMXIII_P test pak: ') and #probes==3,why)
assert(logged('; test pak v1 (no DLC02_10_EnvS point in its .ucas: the camp has no objects; arrival at the start of '
    ..'the area, 40368 35663 -846)'))
put5(LOGIC)
ok,why=mx.command(); assert(ok and #probes==4,tostring(why))

-- A native refusal after the ask: no travel. coop off during the wait: no travel later either.
mx=new(PAKS)
mxiii_status('off')
clock=200
assert(mx.command() and #asked==2)
mxiii_status('refused added=1/75 asks=1 spawns=? why=size table=ZoneEnvSpawnTable row=DLC02_10_EnvS_900 detail=0x500')
clock=200.25
ok,why=mx.tick()
assert(ok==false and why:find('^The native part refused the Matrix XIII rows %(why=size, table=ZoneEnvSpawnTable, '
    ..'row=DLC02_10_EnvS_900%)') and #probes==4,tostring(why))
mxiii_status('off')
clock=300
assert(mx.command() and #asked==3)
mx.stop()
assert(last()=='coop off: the wait for the Matrix XIII rows ended',last())
mxiii_status(ROWS_IN:format(1))
clock=301
assert(mx.tick()==nil and #probes==4,'No travel after coop off')

-- coop mxiii leave: the follow's probe (no any: its activation read) for the camp EVE respawns at when the read lists
-- it among its travel camps, else for the read's first one (her respawn camp Matrix XIII's own, after the arrival or a
-- rest there, which is in no travel table); no Steam link, no read, no activated travel camp or a probe the follow
-- refuses: no travel. No rows asked and no table looked up.
local asks,lookups=#asked,#looked
have_travel=false
ok,why=mx.command('leave'); assert(ok==false and why=='coop mxiii leave needs the Steam link',why)
have_travel=true
follow.list,follow.rested=nil,'flow'
ok,why=mx.command('leave')
assert(ok==false and why=='coop mxiii leave: no read of the camps this save has activated (flow)',why)
follow.list,follow.rested={},nil
ok,why=mx.command('leave')
assert(ok==false and why=='coop mxiii leave: this save has activated none of the 120 travel camps',why)
assert(#probes==4,'Nothing probed')
follow.list,follow.rested={'Xion_Camp_10_01','DED10_Camp_07'},'DED10_Camp_07'
ok,why=mx.command('leave')
assert(ok and why=='coop mxiii leave: the travel to DED10_Camp_07 is asked ([TR] lines follow)' and #probes==5
    and probes[5][1]=='DED10_Camp_07' and probes[5][2]==nil,tostring(why))
assert(last()=='leave: travel to DED10_Camp_07, the camp EVE respawns at, asked: travel DED10_Camp_07 asked: the '
    ..'result follows in this log and in coop-link.log',last())
for _,rested in ipairs({'DLC02_10_Camp_01',false}) do
    follow.rested=rested or nil
    ok,why=mx.command('leave')
    assert(ok and #probes==6+(rested and 0 or 1) and probes[#probes][1]=='Xion_Camp_10_01',tostring(why))
    assert(last():find('^leave: travel to Xion_Camp_10_01 asked: '),last())
end
follow.probe='a travel is under way'
ok,why=mx.command('leave')
assert(ok==false and why=='coop mxiii leave: a travel is under way' and #probes==8,tostring(why))
assert(last()=='leave: travel to Xion_Camp_10_01 refused: a travel is under way',last())
follow.probe=nil
assert(#asked==asks and #looked==lookups,'No rows, no lookup')
-- The arrival makes DLC02_00_Camp_00 her respawn camp, so coop mxiii keeps the travel camp she respawns at when it asks
-- its travel, and leave takes that one first while the read lists it, then the one she respawns at, then the read's
-- first. A coop mxiii with no read or in Matrix XIII (her respawn camp in no travel table) keeps the one it has.
follow.list,follow.rested={'Xion_Camp_10_01','DED10_Camp_07','ME01_Camp_03'},'DED10_Camp_07'
ok,why=mx.command(); assert(ok and #probes==9 and probes[9][1]=='DLC02_00_Camp_00',tostring(why))
for _,read in ipairs({false,true,'flow'}) do
    if read=='flow' then follow.list,follow.rested=nil,'flow' end
    if read then ok,why=mx.command(); assert(ok and probes[#probes][1]=='DLC02_00_Camp_00',tostring(why)) end
    follow.list,follow.rested={'Xion_Camp_10_01','DED10_Camp_07','ME01_Camp_03'},'DLC02_00_Camp_00'
    ok,why=mx.command('leave')
    assert(ok and why=='coop mxiii leave: the travel to DED10_Camp_07 is asked ([TR] lines follow)',tostring(why))
    assert(last()=='leave: travel to DED10_Camp_07, the camp EVE respawned at before coop mxiii, asked: travel '
        ..'DED10_Camp_07 asked: the result follows in this log and in coop-link.log',last())
end
assert(#probes==14,#probes)
follow.rested='ME01_Camp_03'
ok,why=mx.command('leave'); assert(ok and probes[15][1]=='DED10_Camp_07',tostring(why))
follow.list={'Xion_Camp_10_01','ME01_Camp_03'}
ok,why=mx.command('leave'); assert(ok and probes[16][1]=='ME01_Camp_03',tostring(why))
assert(last():find('^leave: travel to ME01_Camp_03, the camp EVE respawns at, asked: '),last())
follow.rested='DLC02_00_Camp_00'
ok,why=mx.command('leave'); assert(ok and probes[17][1]=='Xion_Camp_10_01' and #probes==17,tostring(why))
follow.list,follow.rested=nil,nil

-- coop mxiii 30: usage as coop mxiii's, then on a pak before v5 refused after the checks, nothing asked and nothing
-- probed; on v5 the same rows (in already: read back, no ask) and the probe for the zone 30 camp, any camp; plain coop
-- mxiii on v5 goes to the Tetrapod camp.
local n,asks=#probes,#asked
have_travel=false
ok,why=mx.command('30'); assert(ok==false and why=='coop mxiii 30 needs the Steam link',why)
have_travel=true
for v,ucas in ipairs({UCAS1,UCAS2,UCAS3,UCAS4}) do
    put(LOGIC,nil,ucas)
    ok,why=mx.command('30')
    assert(ok==false and why=='coop mxiii 30 needs the v5 zMXIII_P test pak: '..LOGIC..' is v'..v..', with no '
        ..'MXIII_Camps_A.umap for the zone 10 camps\' objects: nothing was asked' and #probes==n and #asked==asks,
        tostring(why))
    assert(last()=='refused: test pak v'..v..' has no MXIII_Camps_A.umap',last())
end
put5(LOGIC)
ok,why=mx.command('30')
assert(ok and why=='coop mxiii 30: the rows are in and the travel to DLC02_30_Camp_01 is asked ([TR] lines follow); '
    ..'way out: coop mxiii leave' and #probes==n+1 and probes[n+1][1]=='DLC02_30_Camp_01' and probes[n+1][2]==true
    and #asked==asks,tostring(why))
assert(logged('; test pak v3 (DLC02_30_Camp_01 point in its .ucas: v2 and a zone 30 camp with no kit; coop mxiii 30 '
    ..'arrives at 26392 -23650 4414)'))
assert(last()=='if [TR] says SB refused DLC02_30_Camp_01: SB lists the camps when its world starts, maybe before '
    ..'these rows; load the save or travel to a camp, then run coop mxiii 30 again (the rows stay in)',last())
follow.probe='a travel is under way'
ok,why=mx.command('30')
assert(ok==false and why=='coop mxiii 30: the rows are in, but no travel: a travel is under way',tostring(why))
follow.probe=nil
ok,why=mx.command(); assert(ok and probes[#probes][1]=='DLC02_00_Camp_00',tostring(why))
-- From outside: coop mxiii 30 keeps the travel camp she respawns at. From the Tetrapod camp (in no travel table), it
-- keeps the one coop mxiii kept, and leave from the zone 30 camp goes back to it.
follow.list,follow.rested={'Xion_Camp_10_01','DED10_Camp_07','ME01_Camp_03'},'ME01_Camp_03'
ok,why=mx.command('30'); assert(ok and probes[#probes][1]=='DLC02_30_Camp_01',tostring(why))
follow.rested='DLC02_30_Camp_01'
ok,why=mx.command('leave'); assert(ok and probes[#probes][1]=='ME01_Camp_03',tostring(why))
assert(last():find('^leave: travel to ME01_Camp_03, the camp EVE respawned at before coop mxiii, asked: '),last())
follow.rested='DED10_Camp_07'
ok,why=mx.command(); assert(ok and probes[#probes][1]=='DLC02_00_Camp_00',tostring(why))
follow.rested='DLC02_00_Camp_00'
ok,why=mx.command('30'); assert(ok and probes[#probes][1]=='DLC02_30_Camp_01',tostring(why))
follow.rested='DLC02_30_Camp_01'
ok,why=mx.command('leave')
assert(ok and why=='coop mxiii leave: the travel to DED10_Camp_07 is asked ([TR] lines follow)',tostring(why))
assert(#asked==asks,'Every rows check read back, none asked')
follow.list,follow.rested=nil,nil

-- The title's batch (main.lua each 250 ms: the title shown with no save loaded, and saves=coop): with no EVE, only
-- with both, the test pak looked for once a Lua load and nothing said without one; the same ask as coop mxiii's, its
-- read-back, no travel and nothing returned for main.lua to report; once in, never again, and coop mxiii then only
-- reads them back and travels.
player=nil
others='' -- No other batch's line: the chain after the mxiii rows stays out of these lines.
local base,probed=#asked,#probes
-- The asks since base, each the mxiii rows request.
local function title_asks()
    local n=0
    for k=base+1,#asked do
        if asked[k]:find('^mxiii rows') then
            assert(asked[k]==REQUEST,asked[k])
            n=n+1
        end
    end
    return n
end
files={}
mx=new(PAKS)
mxiii_status('off')
clock=1000
reads={}
mx.title(true,true)
local said=#lines
put5(LOGIC)
mx.title(true,true); mx.title(true,true)
assert(#reads==2 and #lines==said and title_asks()==0,
    'No test pak: nothing asked, nothing said, the pak looked for once')
mx=new(PAKS)
said,reads=#lines,{}
mx.title(false,true); mx.title(true,false); mx.title(nil,nil)
assert(title_asks()==0 and #reads==0 and #lines==said,'Off the title, or on your own saves: nothing')
mx.title(true,true)
assert(title_asks()==1 and #reads==4,'The rows asked, the pak read once')
assert(lines[said+1]=='title: the co-op save files and test pak v5: the rows asked before any save loads (try 1 of 4)',
    lines[said+1])
assert(logged('rows asked of the native part (mxiii=off)'))
mx.title(true,true); mx.title(true,true)
ok,why=mx.command()
assert(title_asks()==1 and ok==false and why=='coop mxiii is busy (the wait for the Matrix XIII rows): try again in a '
    ..'few seconds','One ask: the wait holds the rows flow')
-- A save loaded during the wait (the title pawn an SBCharacter on the Lobby map, then EVE on another, and main.lua's
-- next call off the title): rows only, no map to keep, so the wait goes on, and its end says the title closed first.
mxiii_status('waiting added=0/75 asks=0 spawns=? why=net ticks=40')
clock=1000.25
assert(mx.tick()==nil)
player=eve
mx.title(false,true)
clock=1000.5
assert(mx.tick()==nil and not logged('map changed'),'No map check')
mxiii_status(ROWS_IN:format(1))
clock=1000.75
ok,why=mx.tick()
assert(ok==nil and why==nil and last()=='title: the rows are in, after the title closed: a save may have loaded '
    ..'before them' and #probes==probed,'Read back, no travel, nothing for main.lua to report: '..tostring(why))
assert(lines[#lines-1]==READ_BACK,lines[#lines-1])
said=#lines
mx.title(false,true); mx.title(true,true)
assert(title_asks()==1 and #lines==said,'Once a game run')
others=OTHERS
mxiii_status(ROWS_IN:format(1))
ok,why=mx.command()
assert(ok and title_asks()==1 and probes[#probes][1]=='DLC02_00_Camp_00',
    'coop mxiii then only travels: '..tostring(why))
others=''
mxiii_status(ROWS_IN:format(1))
-- Rows already in at the first call (a Lua reload, or a coop mxiii before a return to the title): said, not asked.
player=nil
mx=new(PAKS)
mx.title(true,true)
assert(title_asks()==1 and last()=='title: the rows are in already (mxiii=rows added=75/75 asks=1 spawns=? char=0/0 '
    ..'skills=0/0 stance=0/0)',last())
-- No native part, or the rows' fault this run: nothing asked.
mx=new(PAKS)
status_text='mod=v\n'
mx.title(true,true)
mxiii_status('fault added=0/75 asks=1 spawns=? where=SB.exe+0x10')
mx.title(true,true)
assert(title_asks()==1,'No line, or a fault: nothing asked')
-- A gate that stayed shut: asked again RETRY s after the answer, at most 4 times a visit of the title, again at the
-- next visit; a refusal of another kind ends it for the Lua load.
local function shut(k)
    mxiii_status(string.format('refused added=0/75 asks=%d spawns=? why=%s table=- row=-%s',k,
        k%2==1 and 'net' or 'busy',k%2==1 and ' detail=4' or ''))
    clock=clock+0.25
    assert(mx.tick()==nil)
end
mxiii_status('off')
clock=2000
mx.title(true,true)
local asks=2
assert(title_asks()==asks)
shut(1)
assert(last()=='title: The native part refused the Matrix XIII rows (why=net, table=-, row=-): coop-link.log says '
    ..'why; asking again skips the rows already in. (asked again in 10 s if the title still shows)',last())
clock=clock+9.5; mx.title(true,true); assert(title_asks()==asks,'Not before 10 s')
local mark=#lines
clock=clock+0.5; mx.title(true,true); asks=asks+1
assert(title_asks()==asks and lines[mark+1]:find('(try 2 of 4)',1,true),lines[mark+1])
for k=2,4 do
    shut(k)
    clock=clock+10
    mx.title(true,true)
    if k<4 then asks=asks+1 end
    assert(title_asks()==asks,k)
end
assert(lines[#lines]:find('(no more tries this visit of the title: coop mxiii adds them)',1,true),last())
mx.title(false,true)
mark=#lines
mx.title(true,true); asks=asks+1
assert(title_asks()==asks and lines[mark+1]:find('(try 1 of 4)',1,true),'The next visit asks again')
mxiii_status('refused added=1/75 asks=5 spawns=? why=id table=ZoneEnvSpawnTable row=DLC02_10_EnvS_900')
clock=clock+0.25
assert(mx.tick()==nil and last()=='title: The native part refused the Matrix XIII rows (why=id, '
    ..'table=ZoneEnvSpawnTable, row=DLC02_10_EnvS_900): coop-link.log says why; asking again skips the rows already '
    ..'in.',last())
clock=clock+20
mx.title(false,true); mx.title(true,true)
assert(title_asks()==asks,'Another refusal: no more asks this Lua load')
-- Tables not all loaded: nothing asked, tried again later.
mx=new(PAKS)
mxiii_status('off')
local zones=tables.ZoneCampTable
tables.ZoneCampTable=nil
mx.title(true,true)
assert(title_asks()==asks and last()=='title: The game has no ZoneCampTable loaded: nothing was asked. (asked again in '
    ..'10 s if the title still shows)',last())
tables.ZoneCampTable=zones
clock=clock+10
mx.title(true,true); asks=asks+1
assert(title_asks()==asks,'Asked once the tables are there')
-- coop off during the wait ends it with no end said: the next call at the title asks again, and an answer while the
-- title still shows says the rows beat any save.
mx.stop()
assert(last()=='coop off: the wait for the Matrix XIII rows ended',last())
mark=#lines
mx.title(true,true); asks=asks+1
assert(title_asks()==asks and lines[mark+1]=='title: the co-op save files and test pak v5: the rows asked before any '
    ..'save loads (try 3 of 4)',lines[mark+1])
mxiii_status(ROWS_IN:format(asks))
clock=clock+0.25
assert(mx.tick()==nil and last()=='title: the rows are in, before any save loads',last())
mx.title(false,true); mx.title(true,true)
assert(title_asks()==asks,'In: never asked again')
-- A pak before v5: the rows asked all the same (a co-op save may name them), and one line, once a Lua load however
-- many tries, says the two zone 10 camps will have no kit and coop mxiii refuses the pak.
put(LOGIC,nil,UCAS4)
mx=new(PAKS)
mxiii_status('off')
mark=#lines
mx.title(true,true); asks=asks+1
shut(1)
clock=clock+10
mx.title(true,true); asks=asks+1
local old=0
for k=mark+1,#lines do old=old+(lines[k]:find('^title: test pak v4 has no ') and 1 or 0) end
assert(title_asks()==asks and old==1 and lines[mark+1]=='title: test pak v4 has no MXIII_Camps_A.umap: the rows go in, '
    ..'but the two zone 10 camps will have no kit, and coop mxiii refuses this pak'
    and lines[mark+2]=='title: the co-op save files and test pak v4: the rows asked before any save loads (try 1 of 4)',
    lines[mark+1])
mx.stop()
put5(LOGIC)
player=eve

-- The other batches at the title, after the mxiii rows: each asked once the batch before it has an answer (rows, or a
-- refusal, which never holds the next one back), each with only its own tables; a batch with no line (an older native
-- part) is never asked, and the chain goes no further.
player=nil
mx=new(PAKS)
local function lines_of(t) status_text='mod=v\nslot=coop index=4 marker=4\nmxiii='..ROWS_IN:format(1)..'\n'..t end
lines_of('mxspawn=off\nmxenv=off\n')
local n0=#asked
clock=5000
mx.title(true,true)
assert(#asked==n0+1 and asked[#asked]:find('^mxspawn rows CharacterTable=0x%x+ ZoneTriggerTable=0x%x+ '
    ..'EventSpawnTable=0x%x+ ZoneEventTable=0x%x+$'),asked[#asked])
mx.title(true,true)
assert(#asked==n0+1,'mxenv waits for an answer on mxspawn')
lines_of('mxspawn=refused added=3/51 asks=1 spawns=? why=id table=EventSpawnTable row=DLC02_10_E_CharS_901\n'
    ..'mxenv=off\n')
clock=clock+0.25
assert(mx.tick()==nil)
assert(logged('mxspawn title: The native part refused the Matrix XIII Naytiba rows (why=id'),'Its refusal said')
mx.title(true,true)
assert(#asked==n0+2 and asked[#asked]:find('^mxenv rows ZoneEnvSpawnTable=0x%x+ EventItemTable=0x%x+ '
    ..'EffectVolumeTable=0x%x+$'),
    asked[#asked])
lines_of('mxspawn=refused added=3/51 asks=1 spawns=? why=id table=EventSpawnTable row=DLC02_10_E_CharS_901\n'
    ..'mxenv=rows added=172/172 asks=1 spawns=? char=0/0 skills=0/0 stance=0/0\n')
clock=clock+0.25
assert(mx.tick()==nil and logged('mxenv rows read back through FindRow: 172/172 authored rows'))
mx.title(true,true)
assert(#asked==n0+2,'No mxupper line: nothing asked, and nothing after it')
-- The camp names: after the gardener's answer and only with camptext=ready. wait, fault or no line ask nothing, and a
-- later ready still asks (the title batch's own ready would have closed it for good). The keys go into ZoneCampTable
-- alone.
mx=new(PAKS)
local function names_status(line)
    status_text='mod=v\nslot=coop index=4 marker=4\nmxiii='..ROWS_IN:format(1)..'\n'..OTHERS..'mxnames=off\n'..line
end
local n1=#asked
for _,line in ipairs({'','camptext=wait\n','camptext=fault\n'}) do
    names_status(line)
    mx.title(true,true)
    assert(#asked==n1,'No names with: '..line)
end
names_status('camptext=ready\n')
mx.title(true,true)
assert(#asked==n1+1 and asked[#asked]:find('^mxnames rows ZoneCampTable=0x%x+$'),asked[#asked])
-- The records: only with recordtext=ready; waiting loads their string table once, and no line asks nothing.
do
    mx=new(PAKS)
    local n2,loads=#asked,0
    local Doro=require('core.actors')
    local real=Doro.resolve
    Doro.resolve=function(path)
        assert(path=='/Game/Local/Localize/StringTable_Records.StringTable_Records',path)
        loads=loads+1
    end
    M.records_loaded=nil
    for _,line in ipairs({'mxrecords=off\n','mxrecords=off\nrecordtext=wait\n','mxrecords=off\nrecordtext=wait\n','mxrecords=off\nrecordtext=fault\n','mxrecords=off\nrecordtext=ready\ncamptext=wait\n'}) do
        status_text='mod=v\nslot=coop index=4 marker=4\nmxiii='..ROWS_IN:format(1)..'\n'..OTHERS..line
        mx.title(true,true)
    end
    Doro.resolve=real
    for i=n2+1,#asked do assert(not asked[i]:find('^mxrecords'),asked[i]) end
    assert(loads==1,'One load of the table')
    status_text='mod=v\nslot=coop index=4 marker=4\nmxiii='..ROWS_IN:format(1)..'\n'..OTHERS..'mxrecords=off\nrecordtext=ready\ncamptext=ready\n'
    mx.title(true,true)
    assert(asked[#asked]:find('^mxrecords rows ZoneEnvSpawnTable=0x%x+ AlbumTable=0x%x+ AchievementTable=0x%x+ PuzzleStringArrayTable=0x%x+$'),asked[#asked])
end
-- Lily's menu: asked on the gardener's answer, with no camptext; while its ask runs the names wait, and a refusal
-- leaves them free.
mx=new(PAKS)
n1=#asked
names_status('mxlily=off\ncamptext=ready\n')
mx.title(true,true)
assert(#asked==n1+1 and asked[#asked]:find('^mxlily rows ConditionTable=0x%x+ ConditionGroupTable=0x%x+$'),asked[#asked])
mx.title(true,true)
assert(#asked==n1+1,'One ask at a time')
names_status('mxlily=refused added=0/6 asks=1 spawns=? why=id table=ConditionTable row=x\ncamptext=ready\n')
clock=clock+0.25
assert(mx.tick()==nil and logged('mxlily title: The native part refused'),'Its refusal said')
mx.title(true,true)
assert(#asked==n1+2 and asked[#asked]:find('^mxnames rows '),asked[#asked])
player=eve

-- coop mxiii warp: the list of the 72 arrival points in the log; a point by number or name, under the follow's guards
-- and in world 2800 only; EVE teleported there with the point's yaw; a refused teleport said.
do
    assert(#M.WARP==72 and M.warp_point(1)==M.WARP[1] and M.warp_point('72')==M.WARP[72]
        and M.warp_point(M.WARP[5].name:lower())==M.WARP[5] and M.warp_point('99')==nil and M.warp_point('x')==nil)
    for i,w in ipairs(M.WARP) do
        assert(w.n==i and w.name:find('^DLC02_%d0_WarpPoint_9%d%d$') and #w.at==3 and type(w.yaw)=='number',w.name)
    end
    local teleports,refuse,inside={},false,true
    local body=object({K2_TeleportTo=function(_,at,rot)
        teleports[#teleports+1]={at=at,rot=rot}
        return not refuse
    end})
    local w=M.new({log=function(m) lines[#lines+1]=m end,ask=function() error('no ask') end,
        status=function() return status_text end,travel=function() return have_travel and travel or nil end,
        paks=PAKS,read=read,here=function() return inside and body or nil end})
    local mark=#lines
    ok,why=w.command('warp')
    assert(ok and why:find('^coop mxiii warp: 72 points listed') and #lines==mark+72
        and lines[mark+1]==string.format('warp 1 %s (%s)',M.WARP[1].name,M.WARP[1].mover),tostring(why))
    ok,why=w.command('warp','300'); assert(ok==false and why:find('no point 300',1,true),why)
    follow.ready,follow.why=false,'coop travel probe is solo only: leave the session first (coop leave)'
    ok,why=w.command('warp','3'); assert(ok==false and why:find('solo only',1,true) and #teleports==0,why)
    follow.ready,follow.why=true,nil
    inside=false
    ok,why=w.command('warp','3'); assert(ok==false and why=='coop mxiii warp works in Matrix XIII only',why)
    inside=true
    local p=M.WARP[3]
    ok,why=w.command('warp','3')
    assert(ok and #teleports==1 and teleports[1].at.X==p.at[1] and teleports[1].at.Z==p.at[3]
        and teleports[1].rot.Yaw==p.yaw and why=='coop mxiii warp: EVE is at '..p.name..' ('..p.mover..')',why)
    assert(last():find('^warp 3 '..p.name),last())
    refuse=true
    ok,why=w.command('warp',p.name)
    assert(ok==false and why:find('refused the teleport',1,true) and last():find('the game refused the teleport$'),why)
end

-- One spawn a frame over the two lists: the boxes and barrels tick only on a frame the ladders spawned nothing.
do
    local real_move,real_boxes=package.loaded['world.maps.matrix13.level.move'],
        package.loaded['world.maps.matrix13.level.breakables']
    local spawning,boxes=true,0
    package.loaded['world.maps.matrix13.level.move']={MAP=real_move.MAP,new=function() return {
        tick=function() return spawning end} end}
    package.loaded['world.maps.matrix13.level.breakables']={new=function() return {
        tick=function() boxes=boxes+1 end} end}
    local w=new(PAKS)
    package.loaded['world.maps.matrix13.level.move'],package.loaded['world.maps.matrix13.level.breakables']=real_move,
        real_boxes
    w.tick(); w.tick()
    assert(boxes==0,'a ladder spawned in each frame: no box tick')
    spawning=nil
    w.tick()
    assert(boxes==1,'no ladder this frame: the boxes tick')
end

-- The source: no StaticFindObject or LoadAsset of its own, and no row or save call.
do
    local f=assert(io.open('mod/StellarCoop/Scripts/world/maps/matrix13/level/travel.lua'))
    local src=f:read('a'):gsub('%-%-[^\n]*','')
    f:close()
    for _,word in ipairs({'StaticFindObject','LoadAsset','AddRow','RemoveRow','Save','FindAllOf'}) do
        assert(not src:find(word,1,true),word)
    end
end
-- The Paks folder lives in core/pak_gate.lua: this name is its function.
assert(M.paks_of==require('core.pak_gate').paks_of)

-- SB's black over world 2800's setup, with fake parts: up once at the first tick in a new world 2800 younger than FRESH
-- s; nothing ticked while it fades in; HELD_BUDGET under it; the walks primed once; the lift once both lists are done
-- in that world; held() true in between; SB's own end after LIFETIME s; no black for a world met late or when it cannot
-- be shown (Review Focus 15); EVE's world read at most every LOOK s (Review Focus 18).
do
    local function thing(at) return {type=function() return 'UObject' end,IsValid=function() return true end,
        GetAddress=function() return at end} end
    local w2=thing(0x9000)
    local eve2=thing(0x9800)
    eve2.GetWorld=function() return w2 end
    local blacks,budgets,primes,done_in,wt,raise_black,heres={},{},{},{},3,nil,0
    local function part(name)
        return {tick=function(b)
                if name=='move' or name=='breakables' then budgets[#budgets+1]=name..' '..tostring(b) end
            end,
            done=function(w) return w==done_in[name] end,prime=function() primes[#primes+1]=name end}
    end
    local mb=M.new({log=function(m) lines[#lines+1]=m end,
        ask=function(line) asked[#asked+1]=line; return true,'asked the native part: '..line end,
        status=function() return status_text end,travel=function() return nil end,paks=PAKS,read=read,
        here=function() heres=heres+1; return eve2 end,world_time=function() return wt end,
        black=function() if raise_black then error(raise_black,0) end blacks[#blacks+1]=clock end,
        parts={move=part('move'),breakables=part('breakables'),boss=part('boss'),fans=part('fans'),
            drone=part('drone')}})
    clock=900; mb.tick()
    assert(#blacks==1 and mb.held() and #budgets==0 and logged("arrival: SB's black up for world 2800's setup"))
    local looks=heres
    clock=900.1; mb.tick()
    assert(heres==looks and #budgets==0,"EVE's world not read again within LOOK s; nothing runs in the fade-in")
    clock=900+M.FADE; mb.tick()
    assert(primes[1]=='boss' and primes[2]=='fans' and budgets[1]=='move '..M.HELD_BUDGET
        and budgets[2]=='breakables '..M.HELD_BUDGET,table.concat(budgets,'|'))
    clock=clock+0.1; mb.tick()
    assert(#primes==2 and mb.held(),'Primed once; up while the lists spawn')
    local n_asked=#asked
    for _,one in ipairs({'move','breakables'}) do -- One list done in this world: the black stays up.
        done_in={[one]=0x9000}
        clock=clock+0.1; mb.tick()
        assert(mb.held() and #asked==n_asked,'Only '..one..' done: no lift')
    end
    done_in={move=0x9000,breakables=0x9000}
    clock=clock+0.1; mb.tick()
    assert(not mb.held() and asked[#asked]=='loading lift' and logged("arrival: SB's black lifted after"))
    clock=clock+0.1; mb.tick()
    assert(#blacks==1 and budgets[#budgets]=='breakables nil','After the lift: the budget in play')
    -- A world met late (a Lua reload in world 2800): no black, the budget in play.
    w2,wt=thing(0x9100),120
    clock=clock+1; mb.tick()
    assert(#blacks==1 and not mb.held() and budgets[#budgets]=='breakables nil')
    -- SB's own end after LIFETIME s with the setup not done.
    w2,wt=thing(0x9200),2
    clock=clock+1; mb.tick()
    assert(#blacks==2 and mb.held())
    clock=clock+M.LIFETIME; mb.tick()
    assert(not mb.held() and logged("arrival: SB's black ended by itself after 10 s; the setup goes on in play"))
    -- A black that cannot be shown: one line, the setup in play.
    w2,raise_black=thing(0x9300),'no SB library'
    clock=clock+1; mb.tick()
    assert(not mb.held() and logged("arrival: SB's black not shown (no SB library): the setup goes on in play")
        and budgets[#budgets]=='breakables nil')
end
print('world/maps/matrix13/level/travel_test: ok')
