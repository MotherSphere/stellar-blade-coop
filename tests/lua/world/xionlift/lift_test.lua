-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Xion lift's logic (world/xionlift/lift.lua) over a fake engine. Covered: the pieces' places from the root, the
-- door offset turned by yaw; place refused off a co-op save, off the two maps, as a guest, in a cutscene, in photo
-- mode, off the ground and near a zone trigger; place in E04 writes the top end, in SBO Xion the bottom end; remove;
-- nothing spawns with no end, one piece a pass within NEAR, removal past FAR and during a cutscene; a failed spawn
-- logs once and waits for FAR; the press out of reach, with no bottom end, with SBO Xion refusing before the gate
-- moves; the ride down's steps on the game clock (gate, cabin, sounds, black, enter_at with the bottom end), the
-- arrival in SBO Xion with the gate rising and the input given back; a refusal of enter_at sends the cabin back up;
-- the ride up calls leave and the E04 arrival puts EVE on the top cabin under SB's black, its gate rising even when
-- the put is refused, after a slot line that lags the reload; no reload after the ride up sends the cabin back down;
-- a map change mid-ride that is not the lift's stops the ride; coop off mid-ride; the sweep of an earlier load's
-- actors and the give-back of its holds.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local D=require('world.xionlift.data')
local L=require('world.xionlift.lift')
local S=require('world.xionlift.spot')
local function near(a,b,d) return math.abs(a-b)<=(d or 0.01) end

-- where: the door offset turned by the yaw, the cable over the root, the floor top FLOOR under it.
local w=L.where({X=0,Y=0,Z=0,yaw=0},0)
assert(near(w.door.at.X,95.955) and near(w.door.at.Y,3.246) and near(w.door.at.Z,83.32))
w=L.where({X=100,Y=200,Z=300,yaw=90},-10)
assert(near(w.door.at.X,100-3.246) and near(w.door.at.Y,200+95.955) and near(w.door.at.Z,300+83.32-10),'yaw 90')
assert(near(w.cable.yaw,90+91.74) and near(w.cable.at.Z,300+558.0-10))
-- The cable's offset is in the body's frame (Xion's cage at yaw 40, the body's cage at -88.26): turned with the root.
assert(near(w.cable.at.X,100+6.02) and near(w.cable.at.Y,200+1.16),'The cable turns with the cabin')
local root=L.root({at={X=1,Y=2,Z=100},yaw=30,half=90})
assert(root.Z==100-90+158.8 and root.yaw==30,'The floor top lies at her feet')
assert(L.at(D.GATE_DROP,2.73)==-224.2 and L.at(D.GATE_DROP,-1)==0 and L.at(D.CAB_DOWN,9)==-213.8)
assert(near(L.at(D.GATE_DROP,1.315),(-6.2-128.7)/2),'Linear between keys')

-- The fake world.
local clock,game=100,0
os.clock=function() return clock end
local MOD='mod=v1 steamid=76561198000000001\nslot=coop index=4 marker=ab saves=coop\n'
local status_text,theater,warp
local function status() return MOD..'engine x warp='..warp..' zonetype=0 area=x theater='..theater..' sounds=on\n' end
local me,eve
local files,store_text={},nil
local logs,said,calls,made,sounds,blacks,holds,puts,triggers
local x_calls,x_ok,x_can
local next_id=0
-- The world EVE is in: a new one at each map change, which destroys the actors of the old one.
local world,last_map=0,nil
local function world_of()
    if me.map~=last_map then world,last_map=world+1,me.map end
    return world
end
local engine
engine={
    time=function() return eve and game or nil end,
    eve=function() return eve end,
    triggers=function() return triggers end,
    spawn=function(name,at,yaw)
        if engine.fail then error('no '..name,0) end
        next_id=next_id+1
        local h={name=name,at=at,yaw=yaw,id=next_id,alive=true,path='/Game/'..name..next_id,world=world_of()}
        made[#made+1]=h
        return h
    end,
    place=function(h,at,yaw) h.at,h.yaw=at,yaw end,
    gate=function(h,dz) h.gate=dz end,
    alive=function(h) return h.alive and h.world==world_of() end, -- A map change destroys the old world's.
    remove=function(h) h.alive=false; h.removed=true end,
    path=function(h) return h.path end,
    sweep=function(path) calls[#calls+1]='sweep '..path; return true end,
    sound=function(path) sounds[#sounds+1]=path end,
    black=function(hold,fade,out) blacks[#blacks+1]={hold,fade,out}; return true end,
    hold=function(on) holds[#holds+1]=on; if on then return '/Game/pc' end end,
    unhold=function(path) calls[#calls+1]='unhold '..path; return true end,
    put=function(at,yaw) puts[#puts+1]={at=at,yaw=yaw}; return engine.refuse_put~=true end,
}
local slot_ok,mode,photo
local function fresh()
    logs,said,calls,made,sounds,blacks,holds,puts,triggers={},{},{},{},{},{},{},{},{}
    x_calls={}
    theater,warp,slot_ok,mode,photo='none','idle',true,'none','0'
    x_ok,x_can=true,true
    engine.fail,engine.refuse_put=nil,nil
end
local sboxion={
    can_enter=function() x_calls[#x_calls+1]='can'; if x_can then return true end return false,'no pak' end,
    enter_at=function(at,label)
        x_calls[#x_calls+1]=string.format('enter %.0f %.0f %.0f %.0f %s',at.X,at.Y,at.Z,at.Yaw,label)
        if x_ok then return true,'warp asked' end
        return false,'rows refused'
    end,
    leave=function() x_calls[#x_calls+1]='leave'; return true,'reload asked' end,
}
local function new()
    return L.new({log=function(m) logs[#logs+1]=m end,status=status,me=function() if me then world_of() end return me end,
        slot=function(what) if slot_ok then return true end return false,what..' runs only on a co-op save' end,
        mode=function() return mode end,photo=function() return photo end,busy=function() end,
        read=function(name) return files[name] end,
        write=function(name,text) files[name]=text; return true end,
        store={save=function(t) store_text=t end,load=function() return store_text end,
            clear=function() store_text=nil end},
        sboxion=function() return sboxion end,say=function(k,extra) said[#said+1]=k..(extra and ' '..extra or '') end,
        engine=engine})
end
local function logged(text) for _,l in ipairs(logs) do if l:find(text,1,true) then return l end end end
local function alive() local n=0; for _,h in ipairs(made) do if h.alive and h.world==world_of() then n=n+1 end end; return n end
-- Frames of 1/60 s on the game clock, with a 250 ms pass every 15 frames.
local function run(lift,seconds)
    for k=1,math.floor(seconds*60+0.5) do
        game=game+1/60
        if k%15==0 then clock=clock+0.25; lift.tick() end
        lift.frame()
    end
end
local TOP_AT={X=3500,Y=2000,Z=-900}
local BOTTOM_AT={X=-8300,Y=7200,Z=225}
local function in_e04() me={at={X=TOP_AT.X,Y=TOP_AT.Y,Z=TOP_AT.Z},map=D.TOP_MAP} end
local function eve_at(at,yaw) eve={at={X=at.X,Y=at.Y,Z=at.Z},yaw=yaw,half=90,walking=true} end

-- place: refusals, then the top end in E04 and the bottom end in SBO Xion.
fresh()
in_e04()
eve_at(TOP_AT,-140)
local lift=new()
lift.tick()
assert(#made==0,'Nothing spawns with no end placed')
slot_ok=false
local ok,why=lift.place()
assert(not ok and why=='coop lift place runs only on a co-op save' and said[1]=='solo',why)
slot_ok=true
mode='guest'
ok,why=lift.place()
assert(not ok and why:find('only the host',1,true) and said[2]=='guest',why)
mode='host'
me={at={X=0,Y=0,Z=0},map='/game/art/bg/worldmap/level_p/e05_greatdesert_p'}
ok,why=lift.place()
assert(not ok and why=='coop lift place: EVE is not in Xion or SBO Xion',why)
in_e04()
theater='MV_Xion04_OutsideLift_GoingDown_Enter'
ok,why=lift.place()
assert(not ok and why:find('a cutscene plays',1,true),why)
theater='none'
photo='1'
ok,why=lift.place()
assert(not ok and why=='coop lift place: photo mode is on',why)
photo='0'
eve.walking=false
ok,why=lift.place()
assert(not ok and why=='coop lift place: EVE is not on the ground',why)
eve.walking=true
-- SB's own lift trigger Xion_12_ZTrigger_001 (E04_Area04_A_LD_Visible): the cabin 150 cm from its box is refused.
triggers={{alias='Xion_12_ZTrigger_001',at={X=3062.4,Y=2866.1,Z=-902.9},yaw=-139.64,ext={X=275,Y=150,Z=306.25}}}
eve_at({X=3062.4,Y=2866.1+150+150,Z=-900},0)
ok,why=lift.place()
assert(not ok and why=='coop lift place: too close to SB\'s zone trigger Xion_12_ZTrigger_001' and said[#said]=='trigger',
    why)
eve_at(TOP_AT,-140)
ok,why=lift.place()
assert(ok and why=='coop lift place: the top end is placed here',why)
local KEY='coop-lift-76561198000000001-coop4.txt'
local ends=S.read(files[KEY])
assert(ends.top and ends.top.map==D.TOP_MAP and ends.top.at.X==TOP_AT.X and ends.top.yaw==-140 and not ends.bottom)

-- spawn: one piece a pass within NEAR, the paths kept, removal past FAR, during a cutscene, again after.
lift.tick()
assert(#made==1 and made[1].name=='body' and store_text=='/Game/body1','One piece a pass: '..#made)
lift.tick(); lift.tick(); lift.tick()
assert(#made==3 and alive()==3 and store_text=='/Game/body1 /Game/door2 /Game/cable3',tostring(store_text))
local r=L.root(ends.top)
assert(made[1].at.Z==r.Z and made[2].yaw==-140 and made[3].yaw==-140+D.CABLE_YAW)
theater='SomeTalk'
lift.tick()
assert(alive()==0 and store_text==nil,'No cabin while a cutscene plays')
theater='none'
for _=1,3 do lift.tick() end
assert(alive()==3,'Back after the cutscene')
me.at={X=TOP_AT.X+D.FAR+10,Y=TOP_AT.Y,Z=TOP_AT.Z}
lift.tick()
assert(alive()==0,'Removed past FAR')
me.at={X=TOP_AT.X+D.NEAR+10,Y=TOP_AT.Y,Z=TOP_AT.Z}
lift.tick()
assert(alive()==0,'Between NEAR and FAR nothing spawns')
-- A failed spawn logs once and waits for FAR.
in_e04()
engine.fail=true
lift.tick(); lift.tick()
assert(alive()==0 and #logs==2 and logged('lift: spawn of the body failed: no body'),#logs)
engine.fail=nil
lift.tick()
assert(alive()==0,'No retry before FAR')
me.at={X=TOP_AT.X+D.FAR+10,Y=TOP_AT.Y,Z=TOP_AT.Z}
lift.tick()
in_e04()
for _=1,3 do lift.tick() end
assert(alive()==3,'Again after FAR then NEAR')

-- press: out of reach, then no bottom end.
me.at={X=TOP_AT.X+300,Y=TOP_AT.Y,Z=TOP_AT.Z}
ok,why=lift.press()
assert(not ok and why=='coop lift: EVE is not in the lift\'s cabin',why)
assert(lift.hint()==nil)
in_e04()
assert(lift.hint().word=='lift_operate','The hint in reach')
ok,why=lift.press()
assert(not ok and why=='coop lift: the lift has no bottom end yet' and said[#said]=='no_bottom',why)

-- The bottom end, placed in SBO Xion (its cabin made there), then back in E04.
me={at={X=BOTTOM_AT.X,Y=BOTTOM_AT.Y,Z=BOTTOM_AT.Z},map=D.BOTTOM_MAP}
eve_at(BOTTOM_AT,45)
lift.tick()
ok,why=lift.place()
assert(ok and why=='coop lift place: the bottom end is placed here',why)
ends=S.read(files[KEY])
assert(ends.top and ends.bottom and ends.bottom.yaw==45)
in_e04()
eve_at(TOP_AT,-140)
for _=1,4 do lift.tick() end
assert(alive()==3)
-- SBO Xion refusing its checks: nothing moves.
x_can=false
ok,why=lift.press()
assert(not ok and why=='coop lift: no pak' and #holds==0,why)
x_can=true

-- The ride down.
local before=#made
ok,why=lift.press()
assert(ok and holds[1]==true and x_calls[#x_calls]=='can',why)
local door=made[#made-1]
assert(door.name=='door')
run(lift,2.8)
assert(near(door.gate,-224.2) and #sounds==2,'The gate is down at 2.73 s: '..tostring(door.gate))
run(lift,3.4) -- 6.2 s
assert(near(made[#made-2].at.Z,L.root(ends.top).Z-213.8) and #sounds==4,'The cabin is down at 6.07 s')
assert(logged('lift: ride 4.5 s: floor top Z'),'Her feet and the floor are logged while it moves')
run(lift,2) -- 8.2 s
assert(#blacks==1 and blacks[1][1]==4 and near(blacks[1][2],1),'SB\'s black at 8.067 s')
run(lift,1) -- 9.2 s
assert(x_calls[#x_calls]=='enter -8300 7200 225 45 lift','enter_at with the bottom end: '..x_calls[#x_calls])
assert(#made==before,'No spawn during the ride')
-- The map change into SBO Xion: the bottom cabin at once, the gate down, then rising, then her input back.
me={at={X=BOTTOM_AT.X,Y=BOTTOM_AT.Y,Z=BOTTOM_AT.Z},map=D.BOTTOM_MAP}
eve_at(BOTTOM_AT,45)
clock=clock+0.25
lift.tick()
assert(#made==before+3 and made[#made-1].gate==-224.2 and holds[2]==true,'The bottom cabin, gate down')
assert(logged('lift: arrived in SBO Xion at (-8300, 7200, 225)'))
run(lift,2.5)
assert(made[#made-1].gate==-224.2,'The gate waits ARRIVE_WAIT')
run(lift,3)
assert(made[#made-1].gate==0 and holds[3]==false and lift.hint().word=='lift_operate','The gate up, her input back')

-- The ride up: leave at 10.667 s, then the E04 arrival under SB's black, EVE put on the top cabin.
ok,why=lift.press()
assert(ok and why=='coop lift: the ride up to Xion starts',why)
run(lift,10.8)
assert(x_calls[#x_calls]=='leave' and #blacks==2 and near(blacks[2][2],1.5),x_calls[#x_calls])
me={at={X=0,Y=0,Z=0},map=D.TOP_MAP} -- SB's reload puts her where the save does.
eve_at({X=0,Y=0,Z=0},0)
clock=clock+0.25
lift.tick()
assert(#blacks==3 and blacks[3][1]==D.TOP_BLACK and blacks[3][2]==0,'SB\'s black, full at once')
assert(#puts==1 and puts[1].at.X==TOP_AT.X and puts[1].yaw==-140,'EVE put on the top cabin')
assert(alive()==3 and made[#made-1].gate==-224.2)
in_e04()
run(lift,6)
assert(made[#made-1].gate==0 and holds[#holds]==false and lift.hint(),'The gate up at the top')

-- A refusal of enter_at: the cabin back up and her input back, the reason said.
x_ok=false
ok=lift.press()
run(lift,9.2)
assert(said[#said]=='failed' and logged('lift: SBO Xion refused: rows refused'),said[#said])
run(lift,5)
assert(made[#made-2].at.Z==L.root(ends.top).Z and made[#made-1].gate==0 and holds[#holds]==false,'Back up')
x_ok=true
-- No map change after the warp was asked: the same way back.
ok=lift.press()
run(lift,9.2)
clock=clock+D.WARP_WAIT+1
lift.tick()
assert(said[#said]=='failed' and logged('lift: SBO Xion refused: no map change in 20 s'),said[#said])
run(lift,5)
assert(holds[#holds]==false and lift.hint(),'Back up after the wait')

-- A refused put at the top: her input stays hers, one line, the gate rises.
x_ok=true
me={at={X=BOTTOM_AT.X,Y=BOTTOM_AT.Y,Z=BOTTOM_AT.Z},map=D.BOTTOM_MAP}
eve_at(BOTTOM_AT,45)
lift.tick()
run(lift,1)
for _=1,3 do lift.tick() end
ok,why=lift.press()
assert(ok,why)
run(lift,10.8)
engine.refuse_put=true
in_e04()
local held=#holds
clock=clock+0.25
lift.tick()
assert(logged('the game refused the put at the top cabin') and #holds==held,'No hold after a refused put')
engine.refuse_put=nil
run(lift,6) -- The top gate rises.

-- remove, then coop off mid-ride and the sweep at the next load.
ok,why=lift.remove()
assert(ok and S.read(files[KEY]).top==nil and alive()==0,why)
eve_at(TOP_AT,-140)
ok,why=lift.place()
for _=1,4 do lift.tick() end
ok,why=lift.press()
assert(ok and holds[#holds]==true,why)
run(lift,1)
lift.stop()
assert(holds[#holds]==false and alive()==0 and store_text==nil,'coop off: input back, no actor, store cleared')
-- A move that raises mid-ride ends the ride with her input back and one line.
for _=1,4 do lift.tick() end
ok,why=lift.press()
assert(ok,why)
local place_was=engine.place
engine.place=function() error('moved nothing',0) end
run(lift,5)
engine.place=place_was
assert(logged('lift: the ride stopped at down: moved nothing') and holds[#holds]==false and lift.hint(),
    'A raising step ends the ride')
lift.stop()
store_text='/Game/body90 /Game/door91'
lift=new()
assert(calls[#calls-1]=='sweep /Game/body90' and calls[#calls]=='sweep /Game/door91' and store_text==nil)
-- Off a co-op save, no cabin.
slot_ok=false
in_e04()
lift.tick()
assert(alive()==0,'No cabin off a co-op save')

-- A lift with both ends placed, its cabin whole round EVE at the bottom end in SBO Xion.
local function at_bottom()
    me={at={X=BOTTOM_AT.X,Y=BOTTOM_AT.Y,Z=BOTTOM_AT.Z},map=D.BOTTOM_MAP}
    eve_at(BOTTOM_AT,45)
end
local function both_ends()
    fresh(); in_e04(); eve_at(TOP_AT,-140)
    local l=new()
    l.tick(); assert(l.place())
    at_bottom()
    l.tick(); assert(l.place())
    for _=1,4 do l.tick() end
    assert(alive()==3)
    return l
end
local function cab_at_root(which)
    local p=S.read(files[KEY])[which]
    return near(made[#made-2].at.Z,L.root(p).Z) and made[#made-1].gate==0
end

-- The ride up with no reload in RELOAD_WAIT s (the way out asked, then refused or lost): the cabin back down, the gate
-- up, her input back and the reason said.
lift=both_ends()
assert(lift.press())
run(lift,10.8)
assert(x_calls[#x_calls]=='leave')
clock=clock+D.RELOAD_WAIT+1
lift.tick()
run(lift,5)
assert(cab_at_root('bottom') and holds[#holds]==false and said[#said]=='failed' and lift.hint(),
    'Back after no reload: '..tostring(made[#made-1].gate))
-- A map change mid-ride that is not the lift's (SB's fast travel, a death, a warp): the ride stops there with her input
-- back, no warp to SBO Xion follows and the new world's clock (it starts near 0) does not hold the lift.
local DESERT='/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'
lift=both_ends()
in_e04(); eve_at(TOP_AT,-140)
for _=1,4 do lift.tick() end
assert(lift.press())
run(lift,3)
local calls_before=#x_calls
me={at={X=0,Y=0,Z=0},map=DESERT}
run(lift,8)
assert(#x_calls==calls_before and holds[#holds]==false and logged('during the ride'),'No warp after a map change')
in_e04()
for _=1,4 do lift.tick() end
game=5000
assert(lift.press())
run(lift,3)
me={at={X=0,Y=0,Z=0},map=DESERT}
game=1
run(lift,2)
in_e04()
run(lift,2)
ok,why=lift.press()
assert(alive()==3 and ok,'The lift runs again: '..tostring(why))
-- A refused put at the top arrival: the top cabin's gate still rises, so she can walk in.
lift=both_ends()
assert(lift.press())
run(lift,10.8)
engine.refuse_put=true
me={at={X=0,Y=0,Z=0},map=D.TOP_MAP}
clock=clock+0.25
lift.tick()
engine.refuse_put=nil
assert(logged('the game refused the put at the top cabin') and made[#made-1].gate==-224.2 and said[#said]=='arrival',
    'Nothing went back: '..said[#said])
in_e04()
run(lift,8)
assert(made[#made-1].gate==0 and alive()==3 and lift.hint(),'The top gate up: '..made[#made-1].gate)
-- A Lua reload mid-ride: the next load gives back, at its first pass, the hold the earlier load left on her controller.
lift=both_ends()
assert(lift.press())
run(lift,3)
assert(store_text:find('hold=/Game/pc',1,true),tostring(store_text))
lift=new()
assert(calls[#calls]~='unhold /Game/pc','Not at the load: on the game thread at the first pass')
local function unholds() local n=0; for _,c in ipairs(calls) do if c=='unhold /Game/pc' then n=n+1 end end; return n end
lift.tick(); lift.tick()
assert(unholds()==1,'The earlier hold given back once: '..unholds())
-- The slot line lagging SB's reload by a pass (slot=none, no record key): the top arrival waits for it under the black.
local COOP=MOD
lift=both_ends()
assert(lift.press())
run(lift,10.8)
local before_puts=#puts
MOD=COOP:gsub('slot=coop','slot=none')
me={at={X=0,Y=0,Z=0},map=D.TOP_MAP}
clock=clock+0.25
lift.tick()
MOD=COOP
clock=clock+0.25
lift.tick()
assert(#puts==before_puts+1 and puts[#puts].at.X==TOP_AT.X and blacks[#blacks][1]==D.TOP_BLACK and blacks[#blacks][2]==0,
    'The top arrival after the lag: '..#puts..' '..before_puts..' '..table.concat(blacks[#blacks],','))
-- A slot line that never reads: the arrival given up after TOP_BLACK s, said once.
lift=both_ends()
assert(lift.press())
run(lift,10.8)
before_puts=#puts
MOD=COOP:gsub('slot=coop','slot=none')
me={at={X=0,Y=0,Z=0},map=D.TOP_MAP}
for _=1,20 do clock=clock+0.25; lift.tick() end
MOD=COOP
assert(#puts==before_puts and logged('no top cabin at the arrival') and said[#said]=='arrival','Given up')
print('xionlift_lift_test ok')
