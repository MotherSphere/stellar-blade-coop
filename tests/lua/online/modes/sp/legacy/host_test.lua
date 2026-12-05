-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/legacy/host.lua with the real legacy main.lua and fake UE4SS functions, in a temporary Mods folder:
-- _G keeps its keys and UE4SS functions; SP's folder is RoguelikeMode; SP's files come from legacy/ and never from
-- RoguelikeMode\Scripts; SP's timer runs from frame() and not while off; every callback handed to UE4SS through the
-- env stops at off; mods.txt with RoguelikeMode : 1, enabled.txt or no RoguelikeMode folder loads nothing; spnet.lua
-- is a stand-in that is never available, so SP's co-op runs on sbonet.lua with SBO installed.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local say=print
local SEP=package.config:sub(1,1)
local io_open,lua_loadfile=io.open,loadfile
local NAMES={'announcer','coop','coopmenu','generated','hazards','main','sbo','sbonet','spaudio','spmenu','spnet'}

local function mkdir(path)
    os.execute(SEP=='\\' and ('mkdir "'..path..'"') or ("mkdir -p '"..path.."'"))
end
local function write(path,text)
    local f=assert(io_open(path,'wb'))
    f:write(text)
    f:close()
end
-- A Mods folder with mods.txt and RoguelikeMode\Scripts holding a decoy of each SP file that raises when it runs.
-- Gives StellarCoop's folder (o.folder) and SP's.
local function mods(line,has_sp)
    local root=os.tmpname()
    os.remove(root)
    local sp=root..SEP..'RoguelikeMode'
    if has_sp~=false then
        mkdir(sp..SEP..'Scripts')
        for _,name in ipairs(NAMES) do
            write(sp..SEP..'Scripts'..SEP..name..'.lua',"error('read from RoguelikeMode\\\\Scripts')")
        end
    else
        mkdir(root)
    end
    write(root..SEP..'mods.txt','Keybinds : 1\n'..line..'\nBPModLoaderMod : 1\n')
    return root..SEP..'StellarCoop',sp
end

-- Every path io.open and loadfile are asked for.
local opened={}
io.open=function(path,...) opened[#opened+1]=tostring(path) return io_open(path,...) end
loadfile=function(path,...) opened[#opened+1]=tostring(path) return lua_loadfile(path,...) end

-- Fake UE4SS: each registration kept with its callback.
local hooks,news,binds,maps,raw={},{},{},{},{}
local printed={}
RegisterHook=function(path,pre,post) hooks[#hooks+1]={path,pre,post} return 1,2 end
NotifyOnNewObject=function(class,f) news[#news+1]={class,f} end
RegisterKeyBind=function(key,a,b) binds[#binds+1]={key,b or a} end
RegisterLoadMapPreHook=function(f) maps[#maps+1]=f end
RegisterLoadMapPostHook=function(f) maps[#maps+1]=f end
ExecuteWithDelay=function(_,f) raw[#raw+1]=f end
ExecuteInGameThread=function(f) raw[#raw+1]=f end
StaticFindObject=function() return nil end
FindFirstOf=function() return nil end
FindAllOf=function() return nil end
StaticConstructObject=function() return nil end
LoadAsset=function() return nil end
FName=function(s) return s end
FText=function(s) return s end
Key=setmetatable({},{__index=function(_,k) return k end})
ModifierKey=setmetatable({},{__index=function(_,k) return k end})
print=function(...) printed[#printed+1]=table.concat({...},' ') end

-- SP's load calls math.randomseed: SBO's random numbers must not be reseeded.
local randomseed,reseeded=math.randomseed,0
math.randomseed=function() reseeded=reseeded+1 end

local Host=require('online.modes.sp.legacy.host')
local off=false
local function start(folder)
    local logs={}
    local legacy=Host.start({folder=folder,off=function() return off end,log=function(m) logs[#logs+1]=m end})
    return legacy,logs
end
local function from_sp_scripts(sp)
    for _,p in ipairs(opened) do
        if p:sub(1,#sp+8)==sp..'\\Scripts' or p:sub(1,#sp+8)==sp..'/Scripts' then return p end
    end
    return nil
end

-- a. _G as before: the same keys, the same UE4SS functions.
local before={}
for k,v in pairs(_G) do before[k]=v end
local folder,sp=mods('RoguelikeMode : 0')
local legacy,logs=start(folder)
for k,v in pairs(_G) do assert(before[k]==v,'_G.'..tostring(k)..' is new or changed') end
for k in pairs(before) do assert(rawget(_G,k)~=nil,'_G.'..tostring(k)..' is gone') end
for _,name in ipairs({'RegisterHook','NotifyOnNewObject','RegisterKeyBind','ExecuteWithDelay','ExecuteInGameThread',
    'print','StaticFindObject'}) do
    assert(_G[name]==before[name],name..' replaced in _G')
    assert(rawget(legacy.env,name)~=nil and legacy.env[name]~=_G[name],name..' not SP\'s own in its env')
end

-- b. The whole legacy main.lua ran; SP's folder is RoguelikeMode; its siblings came from legacy/.
assert(legacy.loaded==true and legacy.why==nil,tostring(legacy.why))
local env=legacy.env
assert(env.RL_MOD_DIR==sp,'RL_MOD_DIR '..tostring(env.RL_MOD_DIR)..' is not '..sp)
assert(env._G==env,'env._G is not env')
assert(env.rlBossHpHoldTick~=nil,'main.lua stopped before its end')
assert(type(env.RL_SBO)=='table' and type(env.RL_AUDIO)=='table','sbo.lua or spaudio.lua not loaded')
assert(type(env.modIcon)=='function','announcer.lua not loaded in the env')
assert(env.RL_TIMER_MODE:find('every frame',1,true),env.RL_TIMER_MODE)
assert(not from_sp_scripts(sp),'read from RoguelikeMode\\Scripts: '..tostring(from_sp_scripts(sp)))
for _,line in ipairs(printed) do assert(not line:find('read from RoguelikeMode',1,true),line) end
assert(reseeded==0,'SP reseeded SBO\'s random numbers')
assert(#raw==0,'SP handed '..#raw..' callbacks to UE4SS\'s own timers')
assert(#logs==1 and logs[1]:find('loaded',1,true),table.concat(logs,' | '))

-- c. A timer SP queues runs at the next frame(), not while off.
local ran=0
env.ExecuteWithDelay(0,function() ran=ran+1 end)
off=true
legacy.frame()
assert(ran==0,'the timer ran while off')
off=false
legacy.frame()
assert(ran==1,'the timer ran '..ran..' times')
legacy.frame()
assert(ran==1,'the timer ran again')

-- d. While off, no callback handed to UE4SS through the env reaches SP: neither SP's own (its queue stays as it is)
-- nor one of ours; once on, ours do (a key's through SP's queue at the next frame).
local n=#env.RL_TQ
off=true
for _,h in ipairs(hooks) do h[2]() if h[3] then h[3]() end end
for _,o in ipairs(news) do o[2]({}) end
for _,b in ipairs(binds) do b[2]() end
for _,f in ipairs(maps) do f() end
assert(#env.RL_TQ==n,'SP queued '..(#env.RL_TQ-n)..' callbacks while off')
local reached={}
local function spy(name) return function() reached[name]=(reached[name] or 0)+1 end end
local first=#hooks+1
env.RegisterHook('/Script/Engine.Actor:Test',spy('pre'),spy('post'))
local new=#news+1
env.NotifyOnNewObject('/Script/Engine.Actor',spy('new'))
local bind=#binds+1
env.RegisterKeyBind(Key.F12,spy('key'))
env.RegisterKeyBind(Key.F11,{ModifierKey.CONTROL},spy('key with modifiers'))
local map=#maps+1
env.RegisterLoadMapPreHook(spy('map pre'))
env.RegisterLoadMapPostHook(spy('map post'))
local function fire()
    hooks[first][2]()
    hooks[first][3]()
    news[new][2]({})
    binds[bind][2]()
    binds[bind+1][2]()
    maps[map]()
    maps[map+1]()
    legacy.frame()
end
fire()
assert(next(reached)==nil,'reached while off: '..tostring(next(reached)))
off=false
fire()
for _,name in ipairs({'pre','post','new','key','key with modifiers','map pre','map post'}) do
    assert(reached[name]==1,name..' reached '..tostring(reached[name])..' times once on')
end

-- e. The installed SP on, or no SP folder: nothing loads, one line, frame() does nothing.
for _,case in ipairs({{'RoguelikeMode : 1','RoguelikeMode : 0'},{'RoguelikeMode:1','RoguelikeMode : 0'},
    {'RoguelikeMode : 0','RoguelikeMode : 0',true},{'RoguelikeMode : 0','RoguelikeMode',nil,false}}) do
    local f,s=mods(case[1],case[4])
    if case[3] then write(s..SEP..'enabled.txt','') end
    local counts={#hooks,#news,#binds,#maps}
    local l,said=start(f)
    assert(l.loaded==false and l.why,'loaded with '..case[1])
    assert(#said==1 and said[1]:find(case[2],1,true),case[1]..': '..table.concat(said,' | '))
    l.frame()
    assert(#hooks==counts[1] and #news==counts[2] and #binds==counts[3] and #maps==counts[4],
        'registered with '..case[1])
end

-- f. spnet.lua is not shipped: SP's dofile and require of it give a stand-in whose net is never available, so
-- coopmenu.lua goes on and sets SP's co-op up; nothing came from RoguelikeMode\Scripts.
for _,N in ipairs({env.dofile(sp..'\\Scripts\\spnet.lua'),env.require('spnet')}) do
    local net=N.new({dir=sp,log=function() end})
    assert(net.available()==false and tostring(net.why):find('spnet.lua is not shipped in SBO',1,true),tostring(net.why))
    assert(#net.take()==0 and net.tick().loaded==false,'the stand-in net has a state')
    net.cmd('host public')
end
assert(env.rlCoop~=nil and env.rlCoopSbo==false,'SP\'s co-op not set up without SBO')
assert(not from_sp_scripts(sp),'read from RoguelikeMode\\Scripts: '..tostring(from_sp_scripts(sp)))

-- g. With SBO installed (StellarCoop.dll and StellarCoop : 1), SP's co-op runs on sbonet.lua over SBO's link.
local sbo_folder=mods('RoguelikeMode : 0\nStellarCoop : 1')
mkdir(sbo_folder)
write(sbo_folder..SEP..'StellarCoop.dll','')
local sbo_legacy=start(sbo_folder)
assert(sbo_legacy.loaded==true,tostring(sbo_legacy.why))
assert(sbo_legacy.env.rlCoopSbo==true and sbo_legacy.env.rlCoop~=nil,'SP\'s co-op is not on sbonet.lua with SBO')

-- h. On Windows os.rename(dir,dir) fails with code 13 while a file in SP's folder is open (SP's announcer helper
-- plays its music from there across a Lua reload): the folder is there and SP loads.
local busy_folder,busy_sp=mods('RoguelikeMode : 0')
local rename=os.rename
os.rename=function(a,b)
    if a==busy_sp then return nil,busy_sp..': Permission denied',13 end
    return rename(a,b)
end
local busy=start(busy_folder)
os.rename=rename
assert(busy.loaded==true,'not loaded with a file open in SP\'s folder: '..tostring(busy.why))

-- i. mods.txt saved with a UTF-8 BOM and RoguelikeMode : 1 on its first line: nothing loads.
local bom_folder=mods('')
write(bom_folder:gsub('StellarCoop$','mods.txt'),'\239\187\191RoguelikeMode : 1\r\nKeybinds : 1\r\n')
local bom,bom_said=start(bom_folder)
assert(bom.loaded==false and #bom_said==1 and bom_said[1]:find('RoguelikeMode : 0',1,true),
    'loaded with a BOM before RoguelikeMode : 1: '..table.concat(bom_said,' | '))

-- j. SP's loops run in the order they were added, as in UE4SS; one that returns true stops.
local order={}
env.LoopInGameThreadAfterFrames(1,function() order[#order+1]='a' return true end)
env.LoopInGameThreadAfterFrames(1,function() order[#order+1]='b' end)
legacy.frame()
legacy.frame()
assert(table.concat(order,' ')=='a b b','loops ran as '..table.concat(order,' '))

-- k. SP's UE4SS 1.3 thread gate stays as UE4SS gives it: on "Stellar Blade UE4SS 1.3" a new object made off the game
-- thread does not reach SP, as with SP alone. SBO UE4SS v4 queues such constructions and runs them later on the game
-- thread, where IsInGameThread says true: they reach SP.
local game_thread=false
IsInGameThread=function() return game_thread end
local alone=start((mods('RoguelikeMode : 0')))
assert(alone.loaded==true,tostring(alone.why))
local got=0
alone.env.NotifyOnNewObject('/Script/Engine.Actor',function() got=got+1 end)
news[#news][2]({})
assert(got==0,'an off-thread new object reached SP on UE4SS 1.3')
game_thread=true
news[#news][2]({})
IsInGameThread=nil
assert(got==1,'a new object on the game thread reached SP '..got..' times')

-- l. SP's zone events pass RL_ZONE.allowed before the one guarded call (matchmaking_scan_test): kind 2 on 88 of the
-- effect rows SP's scripts name and the game's heal row, 13 on SP's refill and LP rows, 32 on an arena's finish row, 22
-- on SP's 318 RL phase rows, 0 on SP's 150 split and Tachy spawn rows. Kind 0 or 22 on any other name (the arena
-- starter rows too), the matchmaking kinds and any other RL row never fire.
-- A refused row logs one line, once.
local fired={}
local lib={IsValid=function() return true end,GetAddress=function() return nil end,
    CreateSBZoneEvent=function(_,kind,name) fired[#fired+1]=kind..' '..tostring(name) end}
env.RL_SFO_ORIG=function(path) if path=='/Script/SB.Default__SBBlueprintLibrary' then return lib end end
env.rlQuiesced,env.rlLoadInProgress=false,false
local want={{2,'SE_10_E_ActorEff_011'},{2,'RL_HZ_E_Hurt05'},{2,'RL_MX_P_002'},{2,'RL_MX_M_082'},{2,'RL_AE_KillMobs'},
    {2,'RL_TA_Tag'},{13,'RL_ItemA_Refill_001'},{13,'RL_ZE_Refill_012'},{13,'RL_ItemA_LP_omega_a'},
    {32,'NK_Boss_Scarlet_ZoneE_011'},{22,'RL_Phase_001'},{22,'RL2_PB1_Gigas'},{22,'RL6_Phase_018'},{22,'RL4_Phase_010'},
    {22,'RL3_PB2_RoyalGuards'},{22,'RL5_PB1_DoubleTrouble'},{0,'RL_SPLIT_01_E_CharS_001'},{0,'RL3_TACHY_E_CharS_001'},
    {0,'RL6_SPLIT_12_E_CharS_002'},{0,'RL2_SPLIT_07_E_CharS_001'},{0,'RL_TACHY_E_CharS_001'}}
local phases,spawns=0,0
for _ in pairs(env.RL_ZONE.ROWS[22]) do phases=phases+1 end
assert(phases==318,'kind 22 rows: '..phases)
for _ in pairs(env.RL_ZONE.ROWS[0]) do spawns=spawns+1 end
assert(spawns==150,'kind 0 rows: '..spawns)
for _,e in ipairs(want) do assert(env.rlRunZoneEvent(e[1],e[2])==true,e[1]..' '..e[2]..' not sent') end
local said=#printed
for _,e in ipairs({{22,'RL_Phase_009'},{22,'RL_Phase_009'},{22,'RL_Phase_000'},{22,'RL4_Phase_019'},{22,'RL6_Phase_020'},
    {22,'RL7_Phase_001'},{22,'RL_PB3_Gigas'},{22,'RL_PB1_Foo'},{22,'RL_ZE_StartWaves'},{22,'MultiplayTest_ZoneE_059'},
    {22,nil},{15,'MultiplayTest_ZoneE_059'},{16,'RL_Phase_001'},
    {19,'RL_Phase_001'},{2,'MultiplayTest_ZoneE_059'},{32,'RL_Phase_001'},{13,'SE_10_E_ActorEff_011'},{0,'RLX_Foo'},
    {0,nil},{0,'Xion_Boss_Mann_E_CharS_001'},{0,'NK_Boss_Scarlet_E_CharS_001'},{0,'RL_SPLIT_13_E_CharS_001'},
    {0,'RL_SPLIT_01_E_CharS_003'},{0,'RL7_SPLIT_01_E_CharS_001'},{0,'RL_TACHY_E_CharS_002'},{0,'RL_ZE_StartWaves'},
    {0,'RL_Phase_001'},{0,'Test_Dialogue_01_E_CharS_022'},{2,'RL_MX_P_001'},{2,'RL_MX_P_999'},
    {2,'RL_AE_RavenPhase2'},{2,'RL_ZE_StartWaves'},{13,'RL_ItemA_LP_x'},{13,'RL_ItemA_Refill_013'},{2,'RL_ItemA_Refill_001'}}) do
    assert(env.rlRunZoneEvent(e[1],e[2])==false,e[1]..' '..tostring(e[2])..' was not refused')
end
assert(#fired==#want,'fired: '..table.concat(fired,', '))
for i,e in ipairs(want) do assert(fired[i]==e[1]..' '..e[2],'fired '..tostring(fired[i])) end
local function logged(what)
    local n=0
    for i=said+1,#printed do if printed[i]:find(what,1,true) then n=n+1 end end
    return n
end
assert(logged('zone event kind 22 (RL_Phase_009)')==1,'RL_Phase_009 refusal logged '..logged('zone event kind 22 (RL_Phase_009)')..' times')
assert(logged('zone event kind 22 (RL_Phase_000)')==1,'each refused row logs once')
assert(logged('zone event kind 22 ')==10,'kind 22 refusals logged '..logged('zone event kind 22 ')..' times')
assert(logged("not one of SP's 150 split and Tachy spawn rows")==11,'kind 0 refusal text')
assert(logged('zone event kind 0 (Xion_Boss_Mann_E_CharS_001)')==1,'a starter row is refused')

io.open,loadfile,math.randomseed=io_open,lua_loadfile,randomseed
say('online.modes.sp.legacy.host_test ok')
