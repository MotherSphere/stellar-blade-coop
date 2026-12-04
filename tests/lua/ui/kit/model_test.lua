-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The co-op menu's model: the main page's rows by session state (the join code and the player let in who is not a
-- Steam friend included), the co-op line's (a camp phone booth's page: the same session rows, Co-op menu and
-- Hang up), a cursor that skips section headers and wraps, Leave and Remove only on a second Select of
-- that same row within 3 s, the Options tree (every co-op setting as a toggle, a choice, a range or a key),
-- its values read as the mod reads coop-settings.txt, each change as the one line to rewrite, key rebinds checked
-- against the other keys, Enter for a key's default and Reset all keys.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local M=require('ui.kit.model')
local SF=require('core.settings_file')
local K=require('core.keybind')
local Link=require('core.link')

local function ids(menu,ctx)
    local out={}
    for _,row in ipairs(menu.rows(ctx)) do out[#out+1]=row.head and 'head:'..row.head or (row.id or row.key) end
    return table.concat(out,' ')
end
local NONE,HOST,GUEST={mode='none'},{mode='host',chat=true},{mode='guest',chat=true}

-- The main page by session state (ctx.mode as link.mode() says; ctx.chat: a friend linked, or the loopback; ctx.code:
-- our join code while we host with one; ctx.stranger: a player we let in who is not our Steam friend).
local menu=M.new()
assert(ids(menu,{})=='head:settings options head:help guide report close',
    'Before Steam: no session rows, nor their header')
assert(ids(menu,NONE)=='head:session host find join_code head:settings options head:help guide report close')
assert(ids(menu,{mode='none',chat=true})
    =='head:session host find join_code chat head:settings options head:help guide report close',
    'The loopback chats with no session')
assert(ids(menu,{mode='host',code='0CS-CBMH'})
    =='head:session leave invite copy head:settings options head:help guide report close','Hosting with a code')
assert(ids(menu,{mode='host',chat=true,code='0CS-CBMH',stranger={id='9',name='S'}})
    =='head:session leave invite copy remove chat head:settings options head:help guide report close',
    'A player let in who is not a Steam friend: removable')
assert(ids(menu,HOST)=='head:session leave invite chat head:settings options head:help guide report close')
assert(ids(menu,{mode='host'})=='head:session leave invite head:settings options head:help guide report close',
    'Hosting with no friend linked yet: no chat')
assert(ids(menu,GUEST)=='head:session leave chat head:settings options head:help guide report close')
-- MODES: one row a module page (ctx.modes, Survival Protocol's while SP's SBO mode is installed), in every session
-- state (the page holds the session rows), before Options. Select opens the page; Back comes back to its row. A
-- TEST TOOLS page beside it keeps its own row.
local sp_menu=M.new()
local SPP={title=function() return 'SP' end,rows=function() return {{id='t1',label='T',value=''}} end}
local TOOL={title=function() return 'Tool' end,rows=function() return {{id='x1',label='X',value=''}} end}
local SP={mode='none',modes={SPP},pages={TOOL}}
assert(ids(sp_menu,SP)=='head:session host find join_code head:modes page head:settings options head:tools page '
    ..'head:help guide report close',ids(sp_menu,SP))
assert(ids(sp_menu,{mode='host',modes={SPP}}):find('head:modes page ',1,true),'The row stays in a session')
assert(not ids(sp_menu,NONE):find('modes',1,true),'No row without the page')
assert(not ids(sp_menu,{mode='none',modes={}}):find('modes',1,true),'No row without SP')
assert(sp_menu.select(SP,0)=='host')
sp_menu.move(SP,1); sp_menu.move(SP,1); sp_menu.move(SP,1)
assert(sp_menu.current(SP).page==SPP and sp_menu.select(SP,0)=='page' and sp_menu.page()=='module'
    and sp_menu.module()==SPP and sp_menu.current(SP).id=='t1')
assert(sp_menu.select(SP,0)=='run','Its rows run as a TEST TOOLS page\'s')
assert(sp_menu.back()==nil and sp_menu.page()=='main' and sp_menu.module()==nil and sp_menu.current(SP).page==SPP,
    'Back: on its row')
sp_menu.move(SP,1); sp_menu.move(SP,1)
assert(sp_menu.current(SP).page==TOOL and sp_menu.select(SP,0)=='page' and sp_menu.module()==TOOL)
assert(sp_menu.back()==nil and sp_menu.current(SP).page==TOOL,'Back: on the tool\'s row, not the mode\'s')

-- The cursor: the first row that is not a header, then down and up over headers, wrapping both ways.
assert(menu.current(NONE).id=='host')
local seen={}
for _=1,7 do menu.move(NONE,1); seen[#seen+1]=menu.current(NONE).id end
assert(table.concat(seen,' ')=='find join_code options guide report close host',table.concat(seen,' '))
menu.move(NONE,-1)
assert(menu.current(NONE).id=='close')
menu.move(NONE,1) -- host
-- The session changes under the cursor: the row in its place takes it.
assert(menu.current(NONE).id=='host' and menu.current(HOST).id=='leave')
assert(menu.current(NONE).id=='host','And back')
assert(menu.current({}).id=='options','A header in its place: the next row')

-- Select: each row's action; Leave asks first and counts a second Select within 3 s.
menu=M.new()
assert(menu.select(NONE,0)=='host')
-- The pause menu's Online page asks for a second Select on Host a session too (its model's confirm set); the co-op
-- menu's model, made with none, hosts at once (above and below).
do
    local page=M.new(nil,{host=true})
    assert(page.select(NONE,0)=='confirm_host' and page.select(NONE,1)=='host','Host: asked, then hosted')
    assert(page.select(NONE,10)=='confirm_host' and page.select(NONE,14)=='confirm_host','Past 3 s: asked again')
    page.move(NONE,1); page.move(NONE,-1)
    assert(page.select(NONE,15)=='confirm_host','A move between two Selects: asked again')
    assert(page.select(NONE,16)=='host')
    assert(M.new().select(NONE,20)=='host','The co-op menu\'s model hosts at once')
end
menu.move(NONE,1)
assert(menu.select(NONE,0)=='find')
menu.move(NONE,1)
assert(menu.select(NONE,0)=='join_code')
menu=M.new()
assert(menu.select(HOST,10)=='confirm_leave' and menu.select(HOST,12.9)=='leave')
assert(menu.select(HOST,20)=='confirm_leave' and menu.select(HOST,23.5)=='confirm_leave','Too late: asked again')
assert(menu.select(HOST,24)=='leave')
assert(menu.select(HOST,30)=='confirm_leave')
menu.move(HOST,1)
menu.move(HOST,-1)
assert(menu.select(HOST,31)=='confirm_leave','Moving away forgets the first Select')
menu.move(HOST,1)
assert(menu.select(HOST,0)=='invite')
menu.move(HOST,1)
assert(menu.select(HOST,0)=='chat')
menu.move(HOST,1)
menu.move(HOST,1)
assert(menu.select(HOST,0)=='guide','The guide: ui/kit/menu.lua opens it')
menu.move(HOST,1)
assert(menu.select(HOST,0)=='report')
menu.move(HOST,1)
assert(menu.select(HOST,0)=='close')
-- Back closes the main page.
assert(menu.back()=='close')
-- A first Select on Leave does not outlive the menu: closed by Esc, or by menu_key (close()), it asks again.
menu=M.new()
assert(menu.select(HOST,40)=='confirm_leave' and menu.back()=='close' and menu.select(HOST,41)=='confirm_leave')
menu.close()
assert(menu.select(HOST,42)=='confirm_leave','close()')
-- A first Select on Leave, then the session ends: the second Select runs nothing (never Host, now in its place).
menu=M.new()
assert(menu.select(GUEST,44)=='confirm_leave' and menu.select(NONE,45)==nil and menu.select(NONE,46)=='host')
-- A first Select on Leave whose 3 s ran out before the session ended: the next Select runs the row in its place.
menu=M.new()
assert(menu.select(GUEST,47)=='confirm_leave' and menu.select(NONE,50.5)=='host')
-- Copy and Remove (while we host: a code, a player let in who is not a Steam friend). Remove asks first, like Leave;
-- a first Select counts for its own row only, so one on Remove never lets a Select on Leave leave at once.
local CODE={mode='host',chat=true,code='0CS-CBMH',stranger={id='9',name='S'}}
menu=M.new()
menu.move(CODE,1); menu.move(CODE,1)
assert(menu.current(CODE).id=='copy' and menu.select(CODE,50)=='copy')
menu.move(CODE,1)
assert(menu.select(CODE,51)=='confirm_remove' and menu.select(CODE,52)=='remove')
assert(menu.select(CODE,53)=='confirm_remove')
local LEFT={mode='host',chat=true,code='0CS-CBMH'}
assert(menu.current(LEFT).id=='chat','She left: the row in its place')
assert(menu.select(LEFT,53.5)==nil,'The second Select meant for Remove runs no other row')
assert(menu.select(LEFT,54)=='chat')
menu.move(CODE,-1)
assert(menu.select(CODE,60)=='confirm_remove')
menu.move(CODE,-1)
assert(menu.select(CODE,60.5)=='copy')
menu.move(CODE,-1); menu.move(CODE,-1)
assert(menu.select(CODE,61)=='confirm_leave','Not after a first Select on Remove')
menu.move(CODE,1); menu.move(CODE,1); menu.move(CODE,1)
assert(menu.select(CODE,61.5)=='confirm_remove','Moving forgets it')
-- The mouse on a row (point, one of rows()): the cursor on it, true when it moved there; a header or a row not shown,
-- nothing. A first Select on Leave or Remove stays while the mouse points at that same row only.
menu=M.new()
-- head:session leave invite copy remove chat head:settings options head:help guide report close
local rows=menu.rows(CODE)
assert(menu.point(CODE,rows[4])==true and menu.current(CODE).id=='copy','The row under the mouse')
assert(menu.point(CODE,rows[4])==false,'Already there')
assert(menu.point(CODE,rows[1])==false and menu.current(CODE).id=='copy','A header: nothing')
assert(menu.point(CODE,M.MAIN[2])==false and menu.current(CODE).id=='copy','Host, not shown while we host: nothing')
assert(menu.select(CODE,70)=='copy')
menu.point(CODE,rows[5])
assert(menu.select(CODE,71)=='confirm_remove')
menu.point(CODE,rows[5])
assert(menu.select(CODE,72)=='remove','The same row: the first Select kept')
assert(menu.select(CODE,73)=='confirm_remove')
menu.point(CODE,rows[2]); menu.point(CODE,rows[5])
assert(menu.select(CODE,74)=='confirm_remove','Another row in between: forgotten')
menu.point(CODE,rows[2])
assert(menu.select(CODE,75)=='confirm_leave' and menu.point(CODE,rows[3]) and menu.point(CODE,rows[2])
    and menu.select(CODE,76)=='confirm_leave','Leave too')

-- The Options tree: every row a header, Reset all keys or a setting with a unique name the file can hold and a default
-- it takes.
local names={}
for _,row in ipairs(M.OPTIONS) do
    if not row.head and row.id~='reset_keys' then
        assert(row.key:find('^[%w_]+$') and not names[row.key],row.key)
        names[row.key]=true
        local d=row.default
        if row.bind then assert(K.parse(row.key,d) and K.parse(row.key,d).name==d,row.key)
        elseif row.values then
            local found=false
            for _,v in ipairs(row.values) do found=found or v==d end
            assert(found,row.key)
        else -- A whole number of steps (the scales' 0.05 to within a rounding).
            local steps=tonumber(d)/row.step
            assert(row.min<=tonumber(d) and tonumber(d)<=row.max and math.abs(steps-math.floor(steps+0.5))<1e-9,row.key)
        end
        -- Every row is one the mod reads (link.parse_settings): a setting comes with its feature.
        assert(Link.parse_settings('')[row.key]~=nil,row.key..': shown, so the mod must read it')
    end
end
-- The mod's defaults.
local s=Link.parse_settings('')
local values=M.read('')
assert(values.status_key==s.status_key.name and values.leave_key==s.leave_key.name and values.send_rate=='60'
    and values.name_tag=='on' and values.cloth=='on' and values.dyes=='on' and values.effects=='on'
    and values.drone=='on' and values.sounds=='on' and values.faces=='on'
    and values.shared_enemies=='on' and values.menu_key=='F5' and values.host_key=='none'
    and values.photo_freeze_max=='600' and values.ui_scale=='100' and values.ui_sounds=='on'
    and values.ui_language=='game' and values.chat=='on' and values.enemy_hp_scale=='1.35'
    and values.enemy_balance_scale=='1.15' and values.kill_credit=='together' and values.same_place=='on'
    and values.aggro=='game' and values.same_spawns=='on' and values.enemy_extra=='0' and values.bosses=='on'
    and values.boss_hp_scale=='2.0' and values.shared_quests=='on' and values.revive=='on'
    and values.follow_host=='ask' and values.follow_key=='F7' and values.collide=='on' and values.race_key=='F9'
    and values.photo_name_tag=='on' and values.status_overlay=='compact' and values.bike=='on'
    and values.bike_key=='F3' and values.hit_reactions=='on' and values.stagger_resist=='on' and values.gun_mode=='on'
    and values.gun_key=='F4' and values.spectate=='on' and values.boss_finish=='first' and values.bike_pose=='rig')

-- Values as the mod reads the file: the last line it takes, any case; a refused value leaves the default.
values=M.read('send_rate=25\nsend_rate=99\nNAME_TAG=Off\nphoto_sync=NOTICE\nstatus_key=shift+f7\nui_scale=7\n'
    ..'menu_key=F7\nhost_key=F5\nphoto_freeze_max=0\n')
assert(values.send_rate=='25' and values.name_tag=='off' and values.photo_sync=='notice' and values.menu_key=='F7'
    and values.status_key=='Shift+F7' and values.ui_scale=='100' and values.host_key=='F5'
    and values.photo_freeze_max=='0')
assert(M.read(Link.DEFAULT).menu_key=='F5' and M.read(Link.DEFAULT).host_key=='none'
    and M.read(Link.DEFAULT).send_rate=='60')
-- The migration (D-UI2): a file with no menu_key line, as every file before the menu, gives the menu host_key's key and
-- turns host_key off: Host is the menu's first row. The user's Shift+F5 file opens the menu on Shift+F5.
local OLD='host_key=F5\nstatus_key=F6\nleave_key=F8\n'
values=M.read(OLD)
assert(values.menu_key=='F5' and values.host_key=='none' and values.status_key=='F6')
values=M.read('host_key=Shift+F5\nstatus_key=Shift+F6\nleave_key=Shift+F8\n')
assert(values.menu_key=='Shift+F5' and values.host_key=='none' and values.leave_key=='Shift+F8')
assert(M.read('host_key=F10\n').menu_key=='F5','A refused host_key: the default menu key')
-- Each change rewrites its own line only; the first menu_key written into such a file also writes host_key=none, so the
-- old key never hosts again by itself.
local file=assert(M.write(OLD,'status_key','F7'))
assert(file=='host_key=F5\nstatus_key=F7\nleave_key=F8\n' and M.read(file).menu_key=='F5')
file=assert(M.write(OLD,'menu_key','F7'))
assert(file=='host_key=none\nstatus_key=F6\nleave_key=F8\nmenu_key=F7\n',file)
s=Link.parse_settings(file)
assert(s.menu_key.name=='F7' and s.host_key.name=='none' and M.read(file).host_key=='none')
assert(M.write('menu_key=F5\nhost_key=F9\n','menu_key','F7')=='menu_key=F7\nhost_key=F9\n','A menu_key line: as set')
local pad='#'..string.rep('x',16382)..'\n'
assert(M.write(pad..OLD,'menu_key','F7')==pad..'host_key=none\nstatus_key=F6\nleave_key=F8\nmenu_key=F7\n',
    'A file past 16 KiB: the same')

-- The Options page: opened from the main page, back to it on its row.
menu=M.new()
menu.move(NONE,1)
menu.move(NONE,1)
menu.move(NONE,1)
assert(menu.select(NONE,0)=='options' and menu.page()=='options')
assert(menu.current(NONE).key=='menu_key' and menu.rows(NONE)[1].head=='controls')
assert(menu.back()==nil and menu.page()=='main' and menu.current(NONE).id=='options')
menu.select(NONE,0)
-- Every setting shows, under its header.
assert(ids(menu,NONE)=='head:controls menu_key status_key leave_key follow_key race_key bike bike_key bike_pose '
    ..'gun_mode gun_key emote_key emote_pad closet_key '
    ..'pause_tab reset_keys '
    ..'head:photo '
    ..'photo_sync '
    ..'photo_freeze_max photo_ghost '
    ..'photo_name_tag photo_pause head:partner name_tag partner_bar partner_arrow partner_card card_details head:ghost cloth dyes '
    ..'effects drone sounds faces collide send_rate head:session who_can_join max_players revive spectate '
    ..'cutscene_wait follow_host shared_world '
    ..'shared_story hide_popups '
    ..'head:modes scoreattack fishing race_match photohunt '
    ..'head:saves '
    ..'auto_coop_save '
    ..'shared_quests '
    ..'head:combat '
    ..'shared_enemies '
    ..'same_place hit_reactions stagger_resist '
    ..'aggro same_spawns enemy_extra bosses boss_finish enemy_hp_scale enemy_balance_scale enemy_damage_scale '
    ..'boss_hp_scale kill_credit '
    ..'head:display '
    ..'status_overlay ui_scale ui_sounds ui_language daynight weather daynight_dark head:chat chat',
    ids(menu,NONE))
-- The ones the mod takes at its next load only: the name tag is part of the ghost's build; gun mode reads gun_mode and
-- gun_key when it starts (fight/gunmode/mode.lua). The shared enemies apply at once (main.lua asks coop fight on or off).
local AT_LOAD={name_tag=true,gun_mode=true,gun_key=true}
for _,row in ipairs(M.OPTIONS) do
    assert((row.reload==true)==(AT_LOAD[row.key]==true),tostring(row.key))
end
-- Each change is the one value to write: toggles flip, choices wrap, ranges stop at their ends.
values=M.read('')
local function on(key)
    menu=M.new()
    menu.select({},0) -- options, the first row with no session
    while menu.current(NONE).key~=key do menu.move(NONE,1) end
end
local action,key,text=menu.change(NONE,values,1)
assert(action==nil,'A key row changes by rebind only')
action,key=menu.select(NONE,0,values)
assert(action=='rebind' and key=='menu_key')
on('name_tag')
assert(select(3,menu.change(NONE,values,1))=='off' and select(3,menu.change(NONE,values,-1))=='off')
action,key,text=menu.select(NONE,0,values)
assert(action=='set' and key=='name_tag' and text=='off','Select flips a toggle too')
on('photo_sync')
assert(select(3,menu.change(NONE,values,1))=='notice' and select(3,menu.change(NONE,values,-1))=='off')
-- The photo pause: full (the default) or scenery, either way; in effect at once (from the next photo mode).
on('photo_pause')
assert(values.photo_pause=='full' and select(3,menu.change(NONE,values,1))=='scenery'
    and select(3,menu.change(NONE,values,-1))=='scenery')
-- The co-op saves at the title: ask (the default), always or off, wrapping; in effect at once.
on('auto_coop_save')
assert(values.auto_coop_save=='ask' and select(3,menu.change(NONE,values,1))=='always'
    and select(3,menu.change(NONE,values,-1))=='off' and not menu.current(NONE).reload)
assert(M.read('auto_coop_save=OFF\n').auto_coop_save=='off' and M.read('auto_coop_save=x\n').auto_coop_save=='ask')
-- Shared quests: on by default, a toggle in effect at once (main.lua asks coop quests on or off).
on('shared_quests')
assert(values.shared_quests=='on' and select(3,menu.change(NONE,values,1))=='off' and not menu.current(NONE).reload)
assert(M.read('shared_quests=OFF\n').shared_quests=='off' and M.read('shared_quests=x\n').shared_quests=='on')
-- Revive by the friend: on by default, a toggle in effect at once (online/group/group.lua reads it at each tick).
on('revive')
assert(values.revive=='on' and select(3,menu.change(NONE,values,1))=='off' and not menu.current(NONE).reload)
assert(M.read('revive=OFF\n').revive=='off' and M.read('revive=x\n').revive=='on')
-- Spectate (yours): on by default, a toggle in effect at once.
on('spectate')
assert(values.spectate=='on' and select(3,menu.change(NONE,values,1))=='off' and not menu.current(NONE).reload)
assert(M.read('spectate=OFF\n').spectate=='off' and M.read('spectate=x\n').spectate=='on')
-- The wait during the host's cutscene: on by default, a toggle in effect at once.
on('cutscene_wait')
assert(values.cutscene_wait=='on' and select(3,menu.change(NONE,values,1))=='off' and not menu.current(NONE).reload)
-- Follow the host: ask by default, always or off, wrapping, in effect at once; its key F7, rebound as the others.
on('follow_host')
assert(values.follow_host=='ask' and select(3,menu.change(NONE,values,1))=='always'
    and select(3,menu.change(NONE,values,-1))=='off' and not menu.current(NONE).reload)
assert(M.read('follow_host=OFF\n').follow_host=='off' and M.read('follow_host=x\n').follow_host=='ask')
on('follow_key')
assert(select(1,menu.select(NONE,0,values))=='rebind')
-- Who can join: public (the default), friends, invitation or closed (shown as Private), wrapping, at the next host;
-- 0.11's code and private read as invitation. Friends join without asking (friends_ask, off by default) shows under
-- public and invitation only, by the values in ctx.
on('who_can_join')
assert(values.who_can_join=='public' and select(3,menu.change(NONE,values,1))=='friends'
    and select(3,menu.change(NONE,values,-1))=='closed' and not menu.current(NONE).reload)
assert(M.read('who_can_join=code\n').who_can_join=='invitation'
    and M.read('who_can_join=private\n').who_can_join=='invitation'
    and M.read('who_can_join=x\n').who_can_join=='public')
local function asks(who)
    local rows=ids(M.new('options'),{mode='none',values={who_can_join=who}})
    return rows:find(' who_can_join friends_ask max_players revive ',1,true)~=nil
end
assert(asks('public') and asks('invitation') and not asks('friends') and not asks('closed') and not asks(nil))
assert(values.friends_ask=='off' and M.read('friends_ask=ON\n').friends_ask=='on')
local PUBLIC={mode='none',values={who_can_join='public',friends_ask='off'}}
menu=M.new('options')
while menu.current(PUBLIC).key~='friends_ask' do menu.move(PUBLIC,1) end
action,key,text=menu.select(PUBLIC,0,PUBLIC.values)
assert(action=='set' and key=='friends_ask' and text=='on' and not menu.current(PUBLIC).reload)
-- Players: 2 to 4 (max_players, 4 by default), held at its ends, at the next host.
on('max_players')
assert(values.max_players=='4' and select(3,menu.change(NONE,values,-1))=='3'
    and menu.change(NONE,values,1)==nil and not menu.current(NONE).reload)
assert(M.read('max_players=2\n').max_players=='2' and M.read('max_players=5\n').max_players=='4')
-- Mute rows: one per other player of an online session past the handshake, under Chat at the end of Options, the same
-- row each call; Select says to mute or unmute her. None outside a session nor for one still connecting.
local MEMBERS={{id='21',linked=true,muted=false,name='Kaanta'},{id='22',linked=true,muted=true,name='Lucas'},
    {id='23',linked=false,muted=false,name='Wait'}}
local CROWD={mode='host',members=MEMBERS,values={}}
menu=M.new('options')
assert(ids(menu,CROWD):find(' head:chat chat mute mute$')~=nil and ids(menu,{mode='none',members=MEMBERS,values={}})
    :find(' head:chat chat$')~=nil)
local muting=menu.rows(CROWD)
assert(muting[#muting-1].member=='21' and muting[#muting].member=='22' and menu.rows(CROWD)[#muting]==muting[#muting])
while menu.current(CROWD).member~='22' do menu.move(CROWD,1) end
action,key,text=menu.select(CROWD,0,{})
assert(action=='mute' and key=='22' and text==true and menu.change(CROWD,{},1)==nil)
menu.move(CROWD,-1)
action,key,text=menu.select(CROWD,0,{})
assert(action=='mute' and key=='21' and text==false)
-- The solid partner: on by default, a toggle in effect at once (main.lua gives it to the ghost each 250 ms).
on('collide')
assert(values.collide=='on' and select(3,menu.change(NONE,values,1))=='off' and not menu.current(NONE).reload)
assert(M.read('collide=OFF\n').collide=='off' and M.read('collide=x\n').collide=='on')
-- The status strip above the partner card: off, compact (the default) or detailed, wrapping; in effect at once (the
-- HUD reads it at each slow).
on('status_overlay')
assert(values.status_overlay=='compact' and select(3,menu.change(NONE,values,1))=='detailed'
    and select(3,menu.change(NONE,values,-1))=='off' and not menu.current(NONE).reload)
assert(select(3,menu.change(NONE,{status_overlay='off'},1))=='compact')
assert(M.read('status_overlay=Detailed\n').status_overlay=='detailed'
    and M.read('status_overlay=x\n').status_overlay=='compact')
on('send_rate')
assert(menu.change(NONE,values,1)==nil and select(3,menu.change(NONE,values,-1))=='55','60 by default, the top')
-- 5 a step: an older file's 20 is 8 presses from 60. A value set in the file between steps moves by 5 too.
assert(select(3,menu.change(NONE,{send_rate='20'},1))=='25' and select(3,menu.change(NONE,{send_rate='20'},-1))=='15')
assert(select(3,menu.change(NONE,{send_rate='23'},1))=='28' and select(3,menu.change(NONE,{send_rate='58'},1))=='60'
    and select(3,menu.change(NONE,{send_rate='12'},-1))=='10')
assert(menu.change(NONE,{send_rate='60'},1)==nil and menu.change(NONE,{send_rate='10'},-1)==nil,'No change at an end')
on('photo_freeze_max')
assert(select(3,menu.change(NONE,values,-1))=='540' and select(3,menu.change(NONE,values,1))=='660')
-- The longest photo pause: the file's range (0 for no limit, or 30 to 3600 s) in minutes; below a minute, no limit.
assert(select(3,menu.change(NONE,{photo_freeze_max='60'},-1))=='0' and menu.change(NONE,{photo_freeze_max='0'},-1)==nil)
local function pause(v,dir) return select(3,menu.change(NONE,{photo_freeze_max=v},dir)) end
assert(pause('0',1)=='60' and pause('3600',1)==nil and pause('45',-1)=='0' and pause('45',1)=='105')
for _,v in ipairs({'0','60','105','3600'}) do
    assert(Link.parse_settings('photo_freeze_max='..v).photo_freeze_max==tonumber(v),'Each one the mod takes')
end
on('ui_language')
assert(select(3,menu.change(NONE,values,1))=='english')
-- The host's scaling: 1.0 to 4.0 in steps of 0.05, as the file holds it (no float residue: 1.35 then 1.4); kill credit
-- together or fought.
on('enemy_hp_scale')
assert(select(3,menu.change(NONE,values,1))=='1.4' and select(3,menu.change(NONE,values,-1))=='1.3')
assert(menu.change(NONE,{enemy_hp_scale='4'},1)==nil and menu.change(NONE,{enemy_hp_scale='1'},-1)==nil)
assert(select(3,menu.change(NONE,{enemy_hp_scale='1.05'},-1))=='1' and
    select(3,menu.change(NONE,{enemy_hp_scale='3.95'},1))=='4')
file=assert(SF.set(Link.DEFAULT,'enemy_hp_scale',select(3,menu.change(NONE,values,1))))
assert(M.read(file).enemy_hp_scale=='1.4' and Link.parse_settings(file).enemy_hp_scale==1.4)
on('enemy_balance_scale')
assert(select(3,menu.change(NONE,values,-1))=='1.1')
-- damage_setting_default_and_range (the menu's): enemy_damage_scale from 1.10 in 0.05 steps, held at 1.0 and 2.0.
on('enemy_damage_scale')
assert(select(3,menu.change(NONE,values,1))=='1.15' and select(3,menu.change(NONE,values,-1))=='1.05')
assert(menu.change(NONE,{enemy_damage_scale='2'},1)==nil and menu.change(NONE,{enemy_damage_scale='1'},-1)==nil)
assert(select(3,menu.change(NONE,{enemy_damage_scale='1.95'},1))=='2')
-- The host's boss_hp_scale the same way, from its 2.0.
on('boss_hp_scale')
assert(select(3,menu.change(NONE,values,1))=='2.05' and select(3,menu.change(NONE,values,-1))=='1.95')
file=assert(SF.set(Link.DEFAULT,'boss_hp_scale',select(3,menu.change(NONE,values,1))))
assert(M.read(file).boss_hp_scale=='2.05' and Link.parse_settings(file).boss_hp_scale==2.05)
on('bosses')
assert(select(3,menu.change(NONE,values,1))=='off')
-- The boss finisher (the host's): first (the default) or host, wrapping, shown as First press and The host only.
on('boss_finish')
local finish=menu.current(NONE)
assert(values.boss_finish=='first' and finish.default=='first' and table.concat(finish.values,' ')=='first host'
    and select(3,menu.change(NONE,values,1))=='host' and select(3,menu.change(NONE,values,-1))=='host')
assert(M.read('boss_finish=HOST\n').boss_finish=='host' and M.read('boss_finish=last\n').boss_finish=='first')
local EN=require('ui.text').en
assert(M.shown(EN,finish,'host')=='The host only' and M.shown(EN,finish,'first')=='First press')
on('kill_credit')
assert(select(3,menu.change(NONE,values,1))=='fought' and select(3,menu.change(NONE,values,-1))=='fought')
on('ui_scale')
assert(select(3,menu.change(NONE,values,1))=='105')
-- Through the file: the line is rewritten, read back, and the mod reads the same.
action,key,text=menu.change(NONE,values,-1)
local file=assert(SF.set(Link.DEFAULT,key,text))
assert(M.read(file).ui_scale=='95')
on('cloth')
action,key,text=menu.change(NONE,M.read(Link.DEFAULT),1)
file=assert(SF.set(Link.DEFAULT,key,text))
assert(M.read(file).cloth=='off' and Link.parse_settings(file).cloth==false,'On by default: the first change is off')
-- The main page has no values to change.
menu=M.new()
assert(menu.change(NONE,values,1)==nil)

-- The co-op line (a camp phone booth): the main page's own session rows (the same tables) in the line's order, then
-- Co-op menu and Hang up; Leave still asks for a second Select; Co-op menu turns to the main page; Hang up and Back
-- close.
assert(M.new().page()=='main' and M.new('line').page()=='line' and M.LINE[1].head=='line')
for _,row in ipairs(M.LINE) do
    if row.id and row.id~='menu' and row.id~='hangup' then
        local mine=false
        for _,r in ipairs(M.MAIN) do mine=mine or r==row end
        assert(mine,row.id..': not the main page\'s own row')
    end
end
local line=M.new('line')
assert(ids(line,NONE)=='head:line host find join_code menu hangup',ids(line,NONE))
assert(ids(line,{mode='host'})=='head:line invite leave menu hangup','Hosting alone')
assert(ids(line,CODE)=='head:line invite copy remove leave menu hangup','A code and a player let in; no chat row')
assert(ids(line,GUEST)=='head:line leave menu hangup')
assert(ids(line,{})=='head:line menu hangup','Before Steam: the line\'s own rows only')
assert(line.current(NONE).id=='host' and line.select(NONE,0)=='host')
line=M.new('line')
assert(line.current(GUEST).id=='leave' and line.select(GUEST,70)=='confirm_leave' and line.select(GUEST,71)=='leave')
assert(line.select(GUEST,72)=='confirm_leave' and line.back()=='close' and line.select(GUEST,73)=='confirm_leave',
    'Back closes the line and forgets the first Select')
line.move(GUEST,1)
assert(line.current(GUEST).id=='menu' and line.select(GUEST,74)=='main' and line.page()=='main')
assert(ids(line,NONE)==ids(M.new(),NONE) and line.current(NONE).id=='host','The main page, as the menu key opens it')
assert(line.back()=='close','Back closes the main page reached from the line')
line=M.new('line')
line.move(GUEST,-1)
assert(line.current(GUEST).id=='hangup' and line.select(GUEST,80)=='close' and line.page()=='line')
line.move(NONE,-1)
assert(line.current(NONE).id=='menu' and line.change(NONE,values,1)==nil,'No values to change on the line')

-- Rebind: the pressed key, checked against every other key setting (host_key too, though not on the page).
values=M.read('')
assert(select(3,M.rebind(values,'status_key',K.text('F5','SHIFT')))=='Shift+F5')
local why,other
action,why,other=M.rebind(values,'status_key','F5')
assert(action==nil and why=='clash' and other=='menu_key')
action,why=M.rebind(values,'status_key',K.text('F10'))
assert(action==nil and why=='F10 opens the console')
action,why,other=M.rebind(M.read('menu_key=F5\nhost_key=F7\n'),'menu_key','F7')
assert(action==nil and why=='clash' and other=='host_key')
action,why,other=M.rebind(values,'status_key','F7') -- The follow key's F7.
assert(action==nil and why=='clash' and other=='follow_key')
assert(M.read('host_key=F7\n').follow_key=='none','An older file keeps its F7 for its own action')
-- The race key (Controls): F9 by default, rebound and checked like the others; none in a file whose keys held F9.
action,why,other=M.rebind(values,'leave_key','F9')
assert(action==nil and why=='clash' and other=='race_key')
action,key,text=M.rebind(values,'race_key',K.text('F11','ALT'))
assert(action=='set' and key=='race_key' and text=='Alt+F11')
assert(M.read('status_key=F9\n').race_key=='none' and M.read('race_key=Shift+F9\n').race_key=='Shift+F9')
-- The bike key (Controls): F3 by default, rebound and checked like the others; none in a file whose keys held F3. The
-- bike's row: on or off.
action,why,other=M.rebind(values,'leave_key','F3')
assert(action==nil and why=='clash' and other=='bike_key')
action,key,text=M.rebind(values,'bike_key',K.text('F2','CONTROL'))
assert(action=='set' and key=='bike_key' and text=='Ctrl+F2')
assert(M.read('status_key=F3\n').bike_key=='none' and M.read('bike_key=none\n').bike_key=='none')
assert(M.read('bike=OFF\n').bike=='off' and M.read('bike=maybe\n').bike=='on')
-- Its pose row (a test of the two ways): rig or hold, rig for any other word.
assert(M.read('bike_pose=hold\n').bike_pose=='hold' and M.read('bike_pose=puppet\n').bike_pose=='rig')
-- Gun mode's key (Controls): F4 by default, rebound and checked like the others, both ways; none in a file whose keys
-- held F4. Gun mode's row: on or off.
action,why,other=M.rebind(values,'bike_key','F4')
assert(action==nil and why=='clash' and other=='gun_key')
action,why,other=M.rebind(values,'gun_key','F3')
assert(action==nil and why=='clash' and other=='bike_key')
action,why=M.rebind(values,'gun_key','G')
assert(action==nil and why=='use F1 to F12, with at most one of Shift+, Ctrl+, Alt+',why)
action,key,text=M.rebind(values,'gun_key',K.text('F11','SHIFT'))
assert(action=='set' and key=='gun_key' and text=='Shift+F11')
assert(select(3,M.rebind(values,'gun_key','Enter'))=='F4')
assert(M.read('leave_key=F4\n').gun_key=='none' and M.read('gun_key=none\n').gun_key=='none')
assert(M.read('gun_mode=OFF\n').gun_mode=='off' and M.read('gun_mode=maybe\n').gun_mode=='on')
assert(M.reset_keys('gun_key=F11\n'):find('^gun_key=F4\n'),'Reset all keys puts F4 back')
-- Enter (no key setting takes it) puts back the key's default, checked as any key: refused while another holds it.
values=M.read('menu_key=F11\nstatus_key=Shift+F6\nhost_key=F12\n')
action,key,text=M.rebind(values,'status_key','Enter')
assert(action=='set' and key=='status_key' and text=='F6')
assert(select(3,M.rebind(values,'host_key','Enter'))=='none' and select(3,M.rebind(values,'menu_key','Enter'))=='F5')
action,why,other=M.rebind(M.read('menu_key=F11\nstatus_key=F5\n'),'menu_key','Enter')
assert(action==nil and why=='clash' and other=='status_key')
-- Reset all keys: a second Select within 3 s, then every key line at its default (host_key too), the rest kept.
menu=M.new()
menu.select({},0)
while menu.current(NONE).id~='reset_keys' do menu.move(NONE,1) end
assert(menu.change(NONE,values,1)==nil,'No value to change')
assert(menu.select(NONE,90,values)=='confirm_reset_keys' and menu.select(NONE,91,values)=='reset_keys')
assert(menu.select(NONE,92,values)=='confirm_reset_keys' and menu.select(NONE,96,values)=='confirm_reset_keys',
    'A second Select after 3 s asks again')
file=assert(M.reset_keys('# keys\nmenu_key=F11\nstatus_key=F5\nhost_key=F12\nsend_rate=30\n'))
assert(file=='# keys\nmenu_key=F5\nstatus_key=F6\nhost_key=none\nsend_rate=30\nleave_key=F8\nfollow_key=F7\n'
    ..'race_key=F9\nbike_key=F3\ngun_key=F4\nemote_key=F2\ncloset_key=F1\n',file)
s=Link.parse_settings(file)
assert(s.menu_key.name=='F5' and s.host_key.name=='none' and s.status_key.name=='F6' and s.race_key.name=='F9'
    and s.gun_key.name=='F4' and s.emote_key.name=='F2' and s.closet_key.name=='F1' and s.send_rate==30)
assert(M.reset_keys('')=='host_key=none\nmenu_key=F5\nstatus_key=F6\nleave_key=F8\nfollow_key=F7\nrace_key=F9\n'
    ..'bike_key=F3\ngun_key=F4\nemote_key=F2\ncloset_key=F1\n')
-- The closet key: a key row, checked against the others.
values=M.read('')
assert(values.closet_key=='F1' and select(3,M.rebind(values,'menu_key','F1'))=='closet_key','F1 is the closet\'s')
assert(M.rebind(values,'closet_key','none')=='set' and select(2,M.rebind(values,'closet_key','F5'))=='clash')
-- The emote wheel's settings: its key a key row (checked against the others), its pad a choice.
values=M.read('')
assert(values.emote_key=='F2' and values.emote_pad=='dpad_left' and M.read('emote_pad=off\n').emote_pad=='off')
local clash,other=select(2,M.rebind(values,'menu_key','F2'))
assert(clash=='clash' and other=='emote_key','F2 is the emote wheel\'s')
assert(M.rebind(values,'emote_key','none')=='set' and select(3,M.rebind(values,'emote_key','Shift+F2'))=='Shift+F2')

-- TEST TOOLS: one row a module page (ctx.pages), between Options and Help, none without a page; Select opens it, its
-- rows from its module, headings skipped and the cursor wrapping; a row's Select and step give 'run' and the row (with
-- the direction), a row without step nothing; Back comes back to the main page on its row.
local function module_page(title,rows) return {title=function() return title end,rows=function() return rows end} end
local X={id='x',label='X',value='Off',select=function() end,step=function() end}
local A=module_page('Alpha',{{head=true,label='H'},X,{id='y',label='Y',value=''}})
local B=module_page('Beta',{{id='z',label='Z',value=''}})
local tools={mode='none',pages={A,B}}
menu=M.new()
assert(ids(menu,tools)=='head:session host find join_code head:settings options head:tools page page head:help guide '
    ..'report close',ids(menu,tools))
assert(not ids(menu,{mode='none',pages={}}):find('tools',1,true),'No page, no heading')
while menu.current(tools).page~=B do menu.move(tools,1) end
assert(menu.select(tools,0,values)=='page' and menu.page()=='module' and menu.module()==B and menu.current(tools).id=='z')
assert(menu.back()==nil and menu.page()=='main' and menu.module()==nil and menu.current(tools).page==B,'On its row')
menu.move(tools,-1)
assert(menu.current(tools).page==A and menu.select(tools,0,values)=='page' and menu.current(tools)==X,'Heading skipped')
menu.move(tools,1)
assert(menu.current(tools).id=='y')
assert(menu.change(tools,values,1)==nil,'No step: nothing')
menu.move(tools,1)
assert(menu.current(tools)==X,'Wraps past the heading')
local action,row,dir=menu.change(tools,values,-1)
assert(action=='run' and row==X and dir==-1)
action,row=menu.select(tools,1,values)
assert(action=='run' and row==X)
assert(menu.back()==nil and menu.current(tools).page==A)
assert(menu.back()=='close')

-- docs/players/interface.md's Settings tab paragraph names the Controls rows in the model's order: the bike's key, its
-- riding pose, gun mode's key, the Online tab, then Reset all keys.
local f=assert(io.open('docs/players/interface.md','rb'))
local doc=f:read('a'):gsub('\r\n','\n'):match('### Settings tab\n(.-)\n### ') -- LF ends: a Windows checkout may have CRLF.
f:close()
local bike,tab=doc:find('off, its key',1,true),doc:find(require('ui.text').en.row.pause_tab,1,true)
local pose=doc:find('its riding pose test',1,true)
local gun=doc:find('[gun mode](../fight/gunmode.md) on or off and its key',1,true)
local reset=doc:find('then Reset all keys)',1,true)
assert(bike and pose and gun and tab and reset and bike<pose and pose<gun and gun<tab and tab<reset,
    'docs/players/interface.md: the Settings tab Controls rows out of order')

print('ui_model_test ok')
