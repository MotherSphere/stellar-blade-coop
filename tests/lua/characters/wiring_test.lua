-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/wiring.lua) with the Steam link: M.characters.tick runs wear's tick, then the
-- stage's; M.characters.stop gives EVE's look back on the menu stage, then leaves it, then runs wear's stop; the stage's
-- DLL calls go through package.loadlib on the mod folder's StellarCoop.dll; a new Lua load whose first tick finds the
-- stage still entered leaves it. The character creator's export, uses, guards and its place in the tick and the stop.
-- Each part of the tick runs in its own M.guarded: an error in the stage's still runs the creator's. A refused open
-- from the Online page says its ui/text notice. A busy stage is asked again at each tick for Stage.WAIT s first.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
package.loaded.UEHelpers={GetPlayer=function() return nil end}
local order={}
local Wear=require('characters.wear')
local wear_new=Wear.new
Wear.new=function(o)
    local w=wear_new(o)
    w.tick=function() order[#order+1]='wear tick' end
    w.stop=function() order[#order+1]='wear stop' end
    return w
end
local Stage=require('characters.stage')
local stage_new=Stage.new
Stage.new=function(o)
    local st=stage_new(o)
    local off=st.off
    st.off=function() order[#order+1]='restore'; return off() end
    return st
end
local answer={state=1,leave=6}
local dlls,raise,errors={},nil,{}
package.loadlib=function(dll,name)
    dlls[#dlls+1]=dll
    local which=name:match('^coop_stage_(%a+)$')
    if not which then return nil,'not exported' end
    return function(...)
        assert(select('#',...)==8,name..': 8 arguments')
        order[#order+1]=which
        if raise==which then error(name..' raised') end
        return table.unpack({...},1,answer[which])
    end
end
local function store() return {save=function() return true end,load=function() end,clear=function() end} end
local function wired()
    order={}
    -- main/frame.lua's M.guarded: the error's name in errors, nothing given back.
    local M={off_modules={},folder='C:\\SB\\Mods\\StellarCoop',print=function() end,tell=function() end,
        guarded=function(name,f,...)
            local ok,a,b=pcall(f,...)
            if ok then return a,b end
            errors[#errors+1]=name
        end,
        link={store=store,status=function() end,mode=function() return 'none' end},closet={worn=function() end},wear={worn=function() end}}
    require('characters.wiring').new(M)
    return M
end
-- A new Lua load with the stage entered (state on) and no creator open: the first tick leaves it, after wear's tick.
local M=wired()
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state,leave',table.concat(order,','))
assert(dlls[1]=='C:\\SB\\Mods\\StellarCoop\\StellarCoop.dll',tostring(dlls[1]))
order={}
M.characters.tick()
assert(table.concat(order,',')=='wear tick','Left: wear tick only')
-- coop off: EVE's look back on the stage, the leave, then wear's stop.
M=wired()
M.characters.stop()
assert(table.concat(order,',')=='restore,leave,wear stop',table.concat(order,','))
-- A leave answered wait at coop off: wear's stop still runs (the DLL's coop_tick finishes the leave).
answer.leave=7
M=wired()
M.characters.stop()
assert(table.concat(order,',')=='restore,leave,wear stop',table.concat(order,','))
-- Idle at the first tick: no leave.
answer.state=8
M=wired()
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state',table.concat(order,','))
-- The character creator: exported as character_creator, built at main/ui.lua's step creator (with the Steam link).
-- characters' uses names each module its late reads reach. The guards read M and are fed to the model: the first that
-- fails refuses the open with its why; a lobby without arrival_held holds nothing. The wrapped tick runs the creator's
-- tick after the stage's; the wrapped stop runs the creator's stop first.
local W=require('characters.wiring')
assert(table.concat(W.uses,',')=='closet,eve,fight.gunmode,online.modes.race,online.mmo,online.lobby',
    table.concat(W.uses,','))
assert(table.concat(W.exports,',')=='characters,character_creator,character_look,character_block',
    table.concat(W.exports,','))
local U,Player=require('core.unreal'),require('core.player')
local her,engaged_of,player_of=U.her,Player.engaged,package.loaded.UEHelpers.GetPlayer
local eve={battle=false,seq=false}
eve.IsBattle=function() return eve.battle end
eve.IsAttachedToLevelSequenceWithoutPlayable=function() return eve.seq end
local present,near=true,false
U.her=function(p) return p end
Player.engaged=function(e,cm) assert(e==eve and cm==3000); return near end
package.loaded.UEHelpers.GetPlayer=function() return present and eve or nil end
answer.state,answer.enter=8,1
M=wired()
local status,match,photo,paused,screen,holder='',nil,'0',false,nil,nil
local held,busy=false,{}
local kit={add=function() end,view=function() end,off=function() return false end,ready=function() return true end,
    show=function() end,sound=function() end,input=function(on,who) holder=on and who or nil end,
    holding=function(who) return holder~=nil and (who==nil or holder==who) end,paused=function() return paused end}
M.kit,M.hud_shown,M.photo_state=kit,true,function() return photo end
M.link.status=function() return status end
M.link.match=function() return match end
M.link.me=function() return 'Nine' end
M.open_screen=function() return screen end
M.sbo={in_lobby=function() return false end}
M.realm={name_state=function() end,state=function() return {joined=false} end,look=function() return true end}
M.words=function() return require('ui.text').en end
M.riding=function() return busy.bike end
M.doro={active=function() return busy.doro end}
M.gun={out=function() return busy.rifle end}
M.emote={active=function() return busy.emote end}
M.wear={worn=function() return busy.wear end}
local stored=nil
M.link.store=function() return {save=function() return true end,load=function() return stored end,
    clear=function() end} end
W.build.creator(M,{})
local C=M.character_creator
local Mc=M -- The build's M, for the Online page row below.
local function refused(why)
    local ok,line=C.open(2)
    assert(ok==false and line==why and not C.is_open(),tostring(line))
end
M.hud_shown=false; refused('the character creator opens in the game world only'); M.hud_shown=true
present=false; refused('EVE is not in the world yet'); present=true
status='theater=intro'; refused('a cutscene plays'); status='theater=none'
eve.seq=true; refused('a cutscene plays'); eve.seq=false
photo='1'; refused('the photo mode is on'); photo='0'
paused=true; refused('the game is paused or shows one of its screens'); paused=false
eve.battle=true; refused('EVE is in a fight'); eve.battle=false
near=true; refused('EVE is in a fight'); near=false
busy.rifle=true; refused('the rifle is out: put it away first'); busy.rifle=nil
busy.bike=true; refused('EVE rides the bike: bike_key gets her off'); busy.bike=nil
match={}; refused('a match is on'); match=nil
screen={}; refused('another screen of ours is open'); screen=nil -- No arrival_held yet (M9 adds it): not held.
M.sbo.arrival_held=function() return held end
held=true; refused('the lobby arrival is on'); held=false
M.off_modules['online.lobby']=true; held=true
screen={}; refused('another screen of ours is open'); screen=nil
holder='menu'; refused('another panel of ours has the game\'s input'); holder=nil
-- Every guard passes (the lobby off holds nothing): open on the Character tab, the screen's group holding the input.
local ok,line=C.open(2)
assert(ok and C.is_open() and holder=='character_creator',tostring(line))
M.off_modules['online.lobby']=nil; held=false
M.character_creator={tick=function() order[#order+1]='creator tick' end,
    stop=function() order[#order+1]='creator stop' end}
order={}
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state,creator tick',table.concat(order,','))
-- The stage's tick raises (its first tick's state call, in a new Lua load): the creator's tick still runs.
local creator=M.character_creator
raise,errors='state',{}
M=wired()
M.character_creator=creator
M.characters.tick()
assert(table.concat(order,',')=='wear tick,state,creator tick' and table.concat(errors,',')=='characters stage',
    table.concat(order,',')..' / '..table.concat(errors,','))
raise=nil
order={}
M.characters.stop()
assert(table.concat(order,',')=='creator stop,restore,leave,wear stop',table.concat(order,','))
-- The look hand-over: character_look() is the worn row's look (0 for EVE); the tick gives it to the realm at its first
-- tick (the native part may hold an earlier Lua load's look), then at each change only, again after a refused ask;
-- none while online.mmo is off.
answer.state=8
M=wired()
M.link.status=function() return '' end
local worn,looks,ask_ok=nil,{},true
M.characters.worn=function() return worn end
M.realm={state=function() return {joined=false} end,look=function(n) looks[#looks+1]=n; return ask_ok end}
assert(M.character_look()==0)
worn='kaya'
assert(M.character_look()==3)
worn=nil
M.characters.tick(); M.characters.tick()
assert(table.concat(looks,',')=='0','EVE: 0 once, at the first tick')
worn='lily_yorha'
ask_ok=false
M.characters.tick()
ask_ok=true
M.characters.tick(); M.characters.tick()
assert(table.concat(looks,',')=='0,17,17',table.concat(looks,','))
worn=nil
M.off_modules['online.mmo']=true
M.characters.tick()
M.off_modules['online.mmo']=nil
M.characters.tick(); M.characters.tick()
assert(table.concat(looks,',')=='0,17,17,0',table.concat(looks,','))
M.character_creator=C
C.stop()
assert(not C.is_open() and holder==nil,'coop off: closed, the input given back')
-- The Online page's row (character_block, main/input.lua lists it): the stored pick's name, EVE when none is stored.
-- Its press answers ok and a function, run once SB's menu closed: the creator on its Character tab. A refused open
-- says its why on screen.
local en=require('ui.text').en
local t=en.characters.creator
local b=Mc.character_block(en)
assert(b.id=='character' and b.label==t.head and #b.rows==1 and b.rows[1].text==t.character
    and b.rows[1].shown=='EVE' and b.rows[1].desc==t.change and t.change~=nil,tostring(b.rows[1].shown))
stored='eve'; assert(Mc.character_block(en).rows[1].shown=='EVE')
stored='kaya'; assert(Mc.character_block(en).rows[1].shown=='Kaya')
stored='lily_yorha'
local row=Mc.character_block(en).rows[1]
assert(row.shown=='Lily (YoRHa No.9 Type S)',row.shown)
local tabs,told={},{}
Mc.character_creator={open=function(tab,at) tabs[#tabs+1]=tab; return C.open(tab,at) end}
Mc.tell=function(build) told[#told+1]=build(en) end
local pressed,note,run=row.press(1)
assert(pressed==true and note==nil and type(run)=='function' and #tabs==0,'Nothing opens before the close')
run()
assert(tabs[1]==2 and C.is_open() and holder=='character_creator' and #told==0,tostring(told[1]))
C.stop()
Mc.hud_shown=false
run()
assert(not C.is_open() and told[1]==t.later,tostring(told[1]))
Mc.hud_shown=true
answer.enter=4 -- No menu stage in this map (Ending_P).
run()
assert(not C.is_open() and told[2]==t.no_stage,tostring(told[2]))
-- The menu stage busy (SB's own leave after its menu closed): no notice, asked again at each characters tick for
-- Stage.WAIT s; open once the DLL answers on. Still busy after Stage.WAIT s: the busy notice, no more asks.
Mc.character_creator.tick=function() end
local clock,real_clock=100,os.clock
os.clock=function() return clock end
answer.enter=3
run()
assert(not C.is_open() and #told==2,'Busy: no notice yet: '..tostring(told[3]))
clock=100.25
Mc.characters.tick()
assert(not C.is_open() and #told==2 and #tabs==5,'Asked again at the tick: '..#tabs)
answer.enter=1
clock=100.5
Mc.characters.tick()
assert(C.is_open() and #told==2 and #tabs==6,'Open at the next ask')
Mc.characters.tick()
assert(#tabs==6,'Open: no more asks')
C.stop()
answer.enter=3
run()
clock=100.5+Stage.WAIT-0.01
Mc.characters.tick()
assert(not C.is_open() and #told==2 and #tabs==8)
clock=100.5+Stage.WAIT
Mc.characters.tick()
assert(not C.is_open() and told[3]==t.busy and #tabs==9,tostring(told[3]))
Mc.characters.tick()
assert(#tabs==9,'Said busy: no more asks')
-- coop off while a busy stage is asked again: the ask goes with it, so nothing opens by itself after coop on. A press
-- after that asks again for the whole Stage.WAIT.
answer.enter=3
run()
assert(#tabs==10 and #told==3)
Mc.characters.stop()
answer.enter=1
clock=clock+0.25
Mc.characters.tick()
assert(not C.is_open() and #tabs==10,'coop off: the ask dropped: '..#tabs)
answer.enter=3
run()
clock=clock+Stage.WAIT-0.01
Mc.characters.tick()
assert(not C.is_open() and #told==3 and #tabs==12,'A new press waits Stage.WAIT anew: '..tostring(told[4]))
clock=clock+0.01
Mc.characters.tick()
assert(told[4]==t.busy and #tabs==13,tostring(told[4]))
os.clock=real_clock
answer.enter=1
U.her,Player.engaged,package.loaded.UEHelpers.GetPlayer=her,engaged_of,player_of
print('characters_wiring_test ok')
