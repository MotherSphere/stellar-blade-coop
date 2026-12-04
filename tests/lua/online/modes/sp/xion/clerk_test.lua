-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/xion/clerk.lua over a fake game side, a fake status text, a fake pick watcher and a fake menu. Its
-- rows are never Night Operation's or Matrix XIII's and are the native part's (clerk.h's kOurs, in order); the labels
-- map back to their page; a pick of another text does nothing; no spawn before the spclerk line reads on; the look,
-- the move to the kiosk, the page after the goodbye; nothing without SP; spclerk off on leaving SBO Xion; the despawn
-- on coop off and nothing after; a STOP when the swap never reads on; an existing clerk adopted; a rebuilt cache asked
-- again with no pick taken; coop sp clerk status and here.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={}
local Clerk=require('online.modes.sp.xion.clerk')
local W=require('ui.text').en

-- The rows: three, none that another module edits (Night Operation's Roxanne and Lily rows, the recruiter's, Matrix
-- XIII's lists of its own), in clerk.h's order with Barry's End Conversation last.
local TAKEN={Temp_TS_Select_Test_1=true,Temp_TS_Select_Test_2=true,Temp_TS_Select_Test_3=true,TS_GoToTest_1=true,
    TS_GoToTest_2=true,Test_Dialogue_01_E_CharS_021=true,LV_TempTestMap_LevelTargetFilter_002=true,
    MultiplayTest_ZoneE_059=true,MultiplayTest_Condition_001=true,Test_Dialogue_01_E_CharS_015=true}
assert(#Clerk.ROWS==3)
for _,r in ipairs(Clerk.ROWS) do assert(not TAKEN[r.row] and not r.row:find('^TS_Xion_'),r.row) end
assert(not TAKEN[Clerk.SPAWN] and not TAKEN[Clerk.FILTER])
local header=assert(io.open('native/src/online/modes/sp/xion/clerk.h')):read('a')
local ours=header:match('kOurs%[%] = (%b{})')
local names={}
for n in ours:gmatch('"([^"]+)"') do names[#names+1]=n end
assert(#names==4 and names[4]=='TS_Xion_Barry_Choice_TEST_4','clerk.h kOurs: '..ours)
for i,r in ipairs(Clerk.ROWS) do assert(names[i]==r.row,'clerk.h kOurs order at '..i) end
assert(Clerk.allowed(0,Clerk.SPAWN) and Clerk.allowed(5,Clerk.FILTER))
assert(not Clerk.allowed(5,Clerk.SPAWN) and not Clerk.allowed(0,Clerk.FILTER) and not Clerk.allowed(0,'X'))
-- Each kind has its label. The three differ.
local seen={}
for _,r in ipairs(Clerk.ROWS) do
    local label=Clerk.LABEL[r.kind](W)
    assert(type(label)=='string' and label~='' and not seen[label],r.kind)
    seen[label]=true
end
assert(Clerk.LABEL.sp(W)==W.spmenu.cabinet and Clerk.LABEL.shop(W)==W.spmenu.vending and
    Clerk.LABEL.raid(W)==W.raids.title)

local MAP=Clerk.MAP
local f
local function fresh()
    f={now=100,map=MAP,installed=true,line='spclerk=unread asks=0 want=off why=none',off=false,paused=false,
        asks={},opened={},logs={},calls={},found=nil,load='eve1:world1',picks={},rows_stop=nil,spawn_stop=nil}
end
fresh()
local function call(name) f.calls[#f.calls+1]=name end
local function count(name)
    local n=0
    for _,c in ipairs(f.calls) do if c==name then n=n+1 end end
    return n
end
local game={
    load=function() return f.load end,
    rows=function(labels) call('rows'); f.labels=labels; return f.rows_stop end,
    before=function() call('before'); return {} end,
    spawn=function() call('spawn'); return f.spawn_stop end,
    find=function() call('find'); return f.found end,
    place=function(c,at) call('place'); f.placed={c=c,at=at}; return string.format('%.1f,%.1f,%.1f',at.X,at.Y,at.Z) end,
    here=function() return {X=1,Y=2,Z=3,yaw=90} end,
    go=function(at) call('go'); f.went=at; return true end,
    valid=function(c) return c~=nil end,
    eve=function() return 'eve' end,
    despawn=function() call('despawn'); return f.map==MAP end,
}
local watcher={
    watch=function(eve,_,pick)
        assert(eve=='eve')
        for _,text in ipairs(f.picks) do pick(text) end
        f.picks={}
    end,
    reset=function() call('reset') end,
}
local function new()
    return Clerk.new({game=game,watcher=watcher,log=function(m) f.logs[#f.logs+1]=m end,
        status=function() return 'mod=x\n'..f.line..'\nother=1' end,
        ask=function(line) f.asks[#f.asks+1]=line; return true,line..' asked' end,
        me=function() return f.map and {map=f.map,at={X=0,Y=0,Z=0}} or nil end,
        installed=function() call('installed'); return f.installed,not f.installed and 'not installed' or nil end,
        words=function() return W end,
        open=function(kind) f.opened[#f.opened+1]=kind end,
        paused=function() return f.paused end,
        off=function() return f.off end,
        clock=function() return f.now end})
end
local function logged(pattern)
    for _,m in ipairs(f.logs) do if m:find(pattern) then return true end end
    return false
end
local function tick(c,s) for _=1,(s or 1) do c.tick(); f.now=f.now+0.25 end end

-- The happy path: rows, on, the spawn only once the line reads on, the look, the kiosk, a pick, its page after AFTER.
do
    local c=new()
    tick(c)
    assert(count('rows')==1 and f.labels.sp==W.spmenu.cabinet and f.labels.raid==W.raids.title and
        f.labels.shop==W.spmenu.vending)
    assert(#f.asks==1 and f.asks[1]=='spclerk on' and count('spawn')==0)
    tick(c,8)
    assert(count('spawn')==0 and count('rows')==1 and count('installed')==1,'No spawn while the list does not read on')
    f.line='spclerk=on asks=1 want=on why=none'
    tick(c)
    assert(count('spawn')==1 and count('before')==1 and logged('CreateSBZoneEvent%(0'))
    tick(c,4)
    assert(count('place')==0,'Not looked for before LOOK_EVERY')
    tick(c,8)
    assert(count('place')==0 and count('find')>=2,'Looked for at +3 s: not there yet')
    f.found='clerk'
    tick(c,12)
    assert(count('place')==1 and f.placed.c=='clerk' and f.placed.at==Clerk.KIOSK and logged('at the kiosk'))
    -- Picks: another text does nothing; ours opens its page once AFTER passed and the game is not paused.
    f.picks={'End Conversation','Trade'}
    tick(c,20)
    assert(#f.opened==0,'A pick of another text does nothing')
    f.picks={W.raids.title}
    f.paused=true
    tick(c,4*Clerk.AFTER+4)
    assert(#f.opened==0,'Not while paused')
    f.paused=false
    tick(c)
    assert(#f.opened==1 and f.opened[1]=='raid')
    f.picks={W.spmenu.cabinet}
    tick(c,4*Clerk.AFTER+1)
    f.picks={W.spmenu.vending}
    tick(c,4*Clerk.AFTER+1)
    assert(f.opened[2]=='sp' and f.opened[3]=='shop' and #f.opened==3)
    -- coop sp clerk status and here.
    local ok,said=c.status()
    assert(ok and said:find('^SP clerk: ready; spclerk=on '),said)
    ok,said=c.here()
    assert(ok and said=='SP clerk moved to 1.0,2.0,3.0' and logged('KIOSK={X=1.0,Y=2.0,Z=3.0,yaw=90}'))
    -- coop sp clerk go: EVE to the kiosk, GO_OFF from his place.
    ok=c.go()
    assert(ok and f.went.X==Clerk.KIOSK.X+Clerk.GO_OFF and f.went.Y==Clerk.KIOSK.Y and logged('clerk: go:'))
    -- The game rebuilt its cache: the line reads off, on is asked again, no pick is taken meanwhile.
    f.line='spclerk=off asks=1 want=on why=none'
    f.picks={W.spmenu.cabinet}
    local before=#f.asks
    tick(c,12)
    assert(#f.asks>before and f.asks[#f.asks]=='spclerk on' and #f.opened==3)
    f.picks={}
    -- Leaving SBO Xion: spclerk off once; he went with the map.
    f.line='spclerk=on asks=2 want=on why=none'
    f.map='/game/art/bg/worldmap/level_p/e04'
    before=#f.asks
    tick(c,8)
    assert(#f.asks==before+1 and f.asks[#f.asks]=='spclerk off' and count('despawn')==0)
    -- Back in SBO Xion (a new load): armed again.
    f.map,f.load=MAP,'eve2:world2'
    local rows=count('rows')
    tick(c)
    assert(count('rows')==rows+1 and f.asks[#f.asks]=='spclerk on')
    -- coop off: the despawn, then nothing at all.
    f.off=true
    tick(c)
    assert(count('despawn')==1 and logged('CreateSBZoneEvent%(5'))
    local n,asks=#f.calls,#f.asks
    tick(c,40)
    assert(#f.calls==n and #f.asks==asks,'Nothing after coop off')
end

-- Without SP installed: nothing is changed or asked.
do
    fresh()
    f.installed=false
    local c=new()
    tick(c,40)
    assert(count('rows')==0 and count('spawn')==0 and #f.asks==0 and count('installed')==1)
    assert(select(2,c.status()):find('Survival Protocol is not installed',1,true))
end

-- Off SBO Xion: nothing read, nothing asked.
do
    fresh()
    f.map='/game/art/bg/worldmap/level_p/e04'
    local c=new()
    tick(c,40)
    assert(#f.calls==0 and #f.asks==0)
    local ok=c.here()
    assert(ok==false)
end

-- The list never reads on: a STOP after ARM_UNTIL, no spawn.
do
    fresh()
    f.line='spclerk=absent asks=1 want=on why=absent'
    local c=new()
    tick(c,4*Clerk.ARM_UNTIL+4)
    assert(count('spawn')==0 and logged('STOP: his list did not read on'))
    assert(select(2,c.status()):find('^SP clerk: stopped'))
end

-- The first on refused (the gate shut while SBO Xion loads): on asked again every ASK_EVERY, the spawn once it reads
-- on within ARM_UNTIL.
do
    fresh()
    local c=new()
    tick(c)
    f.line='spclerk=off asks=1 want=on why=busy'
    tick(c,4*Clerk.ASK_EVERY+1)
    assert(#f.asks==2 and f.asks[2]=='spclerk on' and count('spawn')==0,'A refused on is asked again')
    f.line='spclerk=on asks=2 want=on why=none'
    tick(c)
    assert(count('spawn')==1)
end

-- A row that is not the one we know: a STOP, no on asked, no spawn.
do
    fresh()
    f.rows_stop='Test_TS_Emil_Choice_2 is not the row we know at ID (9): no SP clerk'
    local c=new()
    tick(c,20)
    assert(#f.asks==0 and count('spawn')==0 and logged('STOP: Test_TS_Emil_Choice_2'))
end

-- A spawn row that stops: no look.
do
    fresh()
    f.line='spclerk=on asks=1 want=on why=none'
    f.spawn_stop='Test_Dialogue_01_E_CharS_022 CharacterAlias reads #0 after the write (no error): no SP clerk'
    local c=new()
    tick(c,20)
    assert(count('spawn')==1 and count('place')==0 and logged('STOP: Test_Dialogue_01_E_CharS_022 CharacterAlias'))
end

-- He stands at the kiosk already (a Lua reload in SBO Xion): adopted, no spawn.
do
    fresh()
    f.line='spclerk=on asks=1 want=on why=none'
    f.found='old'
    local c=new()
    tick(c,2)
    assert(count('spawn')==0 and count('place')==1 and f.placed.c=='old' and logged('already here'))
end

-- Never found: the STOP at LOOK_UNTIL.
do
    fresh()
    f.line='spclerk=on asks=1 want=on why=none'
    local c=new()
    tick(c,4*Clerk.LOOK_UNTIL+8)
    assert(count('place')==0 and logged('STOP: %+30 s: no new'))
end

-- coop sp clerk through online/modes/sp/commands.lua.
do
    local Commands=require('online.modes.sp.commands')
    local got={}
    local cmd=Commands.new({sp={},economy={},run={},clerk={status=function() got[#got+1]='status'; return true,'s' end,
        here=function() got[#got+1]='here'; return true,'h' end,go=function() got[#got+1]='go'; return true,'g' end}})
    assert(select(2,cmd.sp('clerk'))=='s' and select(2,cmd.sp('clerk','status'))=='s' and
        select(2,cmd.sp('clerk','here'))=='h')
    assert(select(2,cmd.sp('clerk','go'))=='g')
    assert(cmd.sp('clerk','fly')==false and cmd.sp('clerk','here','x')==false)
end
print('online_modes_sp_xion_clerk_test ok')
