-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/ui/menu.lua over a fake kit, a fake view, a fake economy, a fake run and fake SP scripts: the tabs
-- wrap; the focus moves between the left list and the rows; every tab's action runs with pad words alone; a locked
-- tier refuses with the reason; an accepted start closes; a buy and the leaves run on a second Select within 3 s; the
-- jukebox plays and stops (a close stops it); SETTINGS' left cycles twice; no SP scripts or raising ones fall back;
-- no catalogue shows the unavailable row; open refuses with the kit off, paused or another holder; the input comes
-- back 0.15 s after a close; a pause closes it; the mouse takes the focus only when it moves.
--
-- The words this menu needs under w.spmenu (added to every ui/text language file in Task 3; English here):
--   title='SURVIVAL PROTOCOL', subtitle='Combat simulation', tab_protocol='PROTOCOL', tab_rewards='REWARDS',
--   tab_jukebox='JUKEBOX', tab_online='ONLINE', tab_settings='SETTINGS', start='Start run', verb_start='Start',
--   verb_buy='Buy', record='Record', best='Best wave', clears='Clears', rewards='Rewards', colourways='Colourways',
--   accessories='Accessories', tracks='Tracks', sp_unavailable='Survival Protocol is unavailable',
--   needs_names='Needs %s', no_scripts="Survival Protocol's scripts are not loaded",
--   no_tracks='No track is unlocked yet', track='Track', play='Play', stop='Stop', now_playing='Now playing',
--   status='Status', not_hosting='Not hosting', hosting='Hosting', joined='Joined',
--   no_online='Online play is not available', online_why='The Steam link is not up yet.', music='Music volume',
--   sounds='SP sounds', quieter='Quieter', normal='Normal', louder='Louder', change='Change',
--   refused_off='The Survival Protocol menu needs the co-op UI, which is off (see UE4SS.log).',
--   refused_world='The Survival Protocol menu opens in the game world only.',
--   refused_paused='The Survival Protocol menu does not open while the game is paused or shows a menu.',
--   refused_photo='The Survival Protocol menu does not open in photo mode.',
--   refused_cutscene='The Survival Protocol menu does not open during a cutscene.',
--   refused_busy='The Survival Protocol menu does not open while another screen holds the input.'
-- Already there and used: spmenu.back, locked, locked_why, join, seeds, shop, price, owned, no_sale, confirm,
-- restart, no_tier; hint.move, hint.select, hint.back; row.host, row.invite, row.leave; confirm_leave.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Menu=require('online.modes.sp.ui.menu')
local NEW={title='SURVIVAL PROTOCOL',subtitle='Combat simulation',tab_protocol='PROTOCOL',tab_rewards='REWARDS',
    tab_jukebox='JUKEBOX',tab_online='ONLINE',tab_settings='SETTINGS',start='Start run',verb_start='Start',
    verb_buy='Buy',record='Record',best='Best wave',clears='Clears',rewards='Rewards',colourways='Colourways',
    accessories='Accessories',tracks='Tracks',sp_unavailable='Survival Protocol is unavailable',
    needs_names='Needs %s',no_scripts="Survival Protocol's scripts are not loaded",
    no_tracks='No track is unlocked yet',track='Track',play='Play',stop='Stop',now_playing='Now playing',
    status='Status',not_hosting='Not hosting',hosting='Hosting',joined='Joined',
    no_online='Online play is not available',online_why='The Steam link is not up yet.',music='Music volume',
    sounds='SP sounds',quieter='Quieter',normal='Normal',louder='Louder',change='Change',
    refused_off='The Survival Protocol menu needs the co-op UI, which is off (see UE4SS.log).',
    refused_world='The Survival Protocol menu opens in the game world only.',
    refused_paused='The Survival Protocol menu does not open while the game is paused or shows a menu.',
    refused_photo='The Survival Protocol menu does not open in photo mode.',
    refused_cutscene='The Survival Protocol menu does not open during a cutscene.',
    refused_busy='The Survival Protocol menu does not open while another screen holds the input.'}
local function copy(t)
    local out={}
    for k,v in pairs(t) do out[k]=type(v)=='table' and copy(v) or v end
    return out
end
local W=copy(require('ui.text').en)
for k,v in pairs(NEW) do assert(W.spmenu[k]==nil or W.spmenu[k]==v,k); W.spmenu[k]=v end
local S=W.spmenu

local function fake(opt)
    opt=opt or {}
    local f={now=0,runs={},sounds={},shown={},inputs={},logs={},phase='idle',mode='none',who='public',
        off=false,ready=true,paused=false,holder=nil,world=true,photo=false,cutscene=false,hover=nil,drops=0,
        music={},mutes={},cycles={},audio={music=2,sounds=2}}
    f.view_state={tiers={{tier=1,open=true,name='Just Warming Up'},{tier=2,open=false,name='Bring It On'}},
        cleared={[1]=1},points=40,
        offers={
            {n=1,id='d1_c1',tier=1,kind='colour',name='Obsidian Catsuit',price=15,owned=true,locked=false,missing={},
                missing_names={}},
            {n=2,id='d1_c2',tier=1,kind='colour',name='Obsidian Catsuit: Midnight Sapphire',price=15,owned=false,
                locked=false,missing={},missing_names={}},
            {n=3,id='d1_t1',tier=1,kind='track',name='Sector One Combat',price=20,owned=false,locked=false,missing={},
                missing_names={}},
            {n=4,id='d2_a1',tier=2,kind='accessory',name='Vanguard Suit + Respirator',price=30,owned=false,locked=true,
                missing={},missing_names={}}}}
    local kit={}
    function kit.off() return f.off end
    function kit.ready() return f.ready end
    function kit.paused() return f.paused end
    function kit.holding(who) return f.holder~=nil and (who==nil or f.holder==who) end
    function kit.show(name,on) f.shown[name]=on end
    function kit.input(on,who,mouse)
        f.inputs[#f.inputs+1]={on=on,who=who,mouse=mouse}
        if on then f.holder=who elseif f.holder==who then f.holder=nil end
    end
    function kit.sound(name) f.sounds[#f.sounds+1]=name end
    f.kit=kit
    local view={}
    function view.draw(s) f.s=s; f.draws=(f.draws or 0)+1 end
    function view.hovered() if f.hover then return f.hover[1],f.hover[2] end end
    function view.drop() f.drops=f.drops+1 end
    local spmenu={P={best_1=12,clears_1=2,sbo_clears_1=1},TRACKS={{'d1_a','d1_b','win_a','fail_a'}},
        TITLES={d1_a='Sector One Combat',d1_b='Vector Surge'}}
    function spmenu.ownedList(d,kind)
        if opt.raise then error('ownedList broke') end
        return kind=='colour' and {1} or {}
    end
    function spmenu.unlockedTracks() return {'d1_a','d1_b'} end
    if opt.earned then
        spmenu.MYSTERY_DIFF=2
        function spmenu.jukeboxUnlocked() if opt.earned=='raise' then error('jukebox broke') end; return f.jukebox==true end
    end
    local ann={}
    function ann.music(path,loop,fade) f.music[#f.music+1]=('play %s %s %d'):format(path,tostring(loop),fade) end
    function ann.musicStop(fade) f.music[#f.music+1]='stop '..fade end
    local LABELS={'Quieter','Normal','Louder'}
    f.env={require=function(name)
            if opt.raise then error('require broke') end
            return ({spmenu=spmenu,announcer=ann})[name]
        end,
        rlBgmMute=function(on) f.mutes[#f.mutes+1]=on end,
        RL_AUDIO={label=function(kind) return LABELS[f.audio[kind]] end,
            cycle=function(kind) f.cycles[#f.cycles+1]=kind; f.audio[kind]=f.audio[kind]%3+1; return true end}}
    f.menu=Menu.new({
        kit=function() return kit end,
        view=function(k) assert(k==kit); f.made=(f.made or 0)+1; if opt.noview then error('no view') end; return view end,
        words=function() return W end,
        list=function()
            if f.nolist then return false,f.nolist end
            return true,f.view_state
        end,
        state=function() return {phase=f.phase} end,
        mode=function() return f.mode end,
        who=function() return f.who end,
        run=function(...)
            f.runs[#f.runs+1]=table.concat({...},' ')
            if f.refuse then return false,f.refuse end
            return true,'ran'
        end,
        legacy=function()
            if opt.legacy_raise then error('env broke') end
            if opt.nolegacy then return nil end
            return f.env
        end,
        world=function() return f.world end,
        photo=function() return f.photo end,
        cutscene=function() return f.cutscene end,
        clock=function() return f.now end,
        log=function(m) f.logs[#f.logs+1]=m end,
    })
    f.menu.tick(f.now) -- The view is made at the first tick that has the kit.
    return f
end
local function ready(f,tab,pick)
    assert(f.menu.open(tab,pick))
    f.now=f.now+0.5 -- Past ARM: Select runs.
    f.menu.tick(f.now)
end
local function nav(f,...) for _,w in ipairs({...}) do f.menu.nav(w) end end
local function focused(f) return f.s.row_at and f.s.rows[f.s.row_at] end
local function labels(f)
    local out={}
    for _,r in ipairs(f.s.rows) do
        out[#out+1]=(r.kind=='header' and '#' or '')..r.label..(r.value~='' and '='..r.value or '')
    end
    return table.concat(out,'|')
end
-- Moves the row focus with up/down only until the row labelled label has it.
local function go(f,label)
    for _=1,#f.s.rows+1 do
        local r=focused(f)
        if r and r.label==label then return end
        f.menu.nav('down')
    end
    error('no row '..label..' in '..labels(f))
end
local function last(t) return t[#t] end

-- The view is made once, at the first tick.
local f=fake()
assert(f.made==1)
f.menu.tick(1); assert(f.made==1)

-- Open: input taken with the mouse shown, open sound, the first draw on PROTOCOL's list.
ready(f)
assert(f.menu.is_open() and f.shown.sp_menu==true)
assert(f.inputs[1].on==true and f.inputs[1].who=='sp_menu' and f.inputs[1].mouse==true)
assert(f.sounds[1]=='open')
assert(f.s.tab==1 and f.s.tabs[1]=='PROTOCOL' and f.s.tabs[5]=='SETTINGS' and f.s.title=='SURVIVAL PROTOCOL')
assert(f.s.focus=='list' and f.s.list_at==1 and f.s.row_at==nil and f.s.wallet=='40 Beta Seeds')
assert(f.s.list[1].label=='Just Warming Up' and f.s.list[2].locked==true and f.s.list[2].value=='Locked')
assert(f.s.detail.title=='Just Warming Up' and f.s.detail.desc=='Survive the Swarmers')
assert(f.s.detail.art.kind=='tier' and f.s.detail.art.tier==1 and f.s.bg==1)
assert(labels(f)=='Start run|#Record|Best wave=12|Clears=3|#Rewards|Colourways=1/2|Accessories=0/0|Tracks=0/1',
    labels(f))
-- Hints from right to left: Back, Select, Move.
assert(f.s.hints[1][1]=='Back' and f.s.hints[1][2]=='Negative' and f.s.hints[2][2]=='Positive')
assert(last(f.s.hints)[2]=='UI_DPad_Up' and #f.s.hints==3)

-- Tabs wrap both ways.
nav(f,'tab_left'); assert(f.s.tab==5 and last(f.sounds)=='tab')
nav(f,'tab_right'); assert(f.s.tab==1)
for _=1,5 do nav(f,'tab_right') end
assert(f.s.tab==1,'five steps right: back on PROTOCOL')

-- List and rows: down moves the tier (wrapping), right goes into the rows, left on an option row back to the list,
-- back from the rows to the list, back on the list closes.
nav(f,'down'); assert(f.s.list_at==2 and f.s.detail.dim==true and f.s.bg==2)
nav(f,'down'); assert(f.s.list_at==1)
nav(f,'right'); assert(f.s.focus=='rows' and focused(f).label=='Start run' and f.s.hints[2][1]=='Start')
assert(focused(f).info==false,'Start run is an action')
nav(f,'down'); assert(focused(f).label=='Best wave','headers are skipped')
assert(focused(f).info==true and f.s.hints[2][2]~='Positive','Best wave only shows a value: no Select hint')
nav(f,'up'); assert(focused(f).label=='Start run')
nav(f,'up'); assert(focused(f).label=='Tracks','up wraps to the last row')
nav(f,'left'); assert(f.s.focus=='list')
nav(f,'select'); assert(f.s.focus=='rows')
nav(f,'back'); assert(f.s.focus=='list' and f.menu.is_open())
nav(f,'back'); assert(not f.menu.is_open() and last(f.sounds)=='close' and f.drops==1)

-- The input comes back 0.15 s after a close, not before.
local n=#f.inputs
f.menu.tick(f.now+0.1); assert(#f.inputs==n)
f.menu.tick(f.now+0.16); assert(#f.inputs==n+1 and last(f.inputs).on==false and last(f.inputs).who=='sp_menu')

-- A locked tier refuses with the reason and runs nothing; an open one starts and the menu closes.
f=fake()
ready(f,'protocol',2)
assert(f.s.list_at==2,'pick: the tier focused')
nav(f,'right','select')
assert(#f.runs==0 and f.s.status.text==S.locked_why and f.s.status.tone=='warn' and last(f.sounds)=='refuse')
nav(f,'down'); assert(f.s.status==nil,'a move clears the status line')
nav(f,'back','up','right','select')
assert(f.runs[1]=='sp start 1' and not f.menu.is_open(),f.runs[1])
-- A refused start stays open with the run's why.
f=fake(); ready(f); f.refuse='a trip is under way'
nav(f,'right','select')
assert(f.menu.is_open() and f.s.status.text=='a trip is under way')

-- Select is armed 0.3 s after the open (the console's Enter).
f=fake()
assert(f.menu.open())
nav(f,'right','select')
assert(#f.runs==0,'Select before ARM does nothing')

-- Leave the run: first row while a trip is on, a second Select within 3 s runs coop sp back.
f=fake(); f.phase='run'; ready(f)
nav(f,'right')
assert(focused(f).label=='Leave the run')
nav(f,'select'); assert(#f.runs==0 and f.s.status.text==W.confirm_leave)
f.now=f.now+3.5; nav(f,'select'); assert(#f.runs==0,'past 3 s: asks again')
f.now=f.now+1; nav(f,'select'); assert(f.runs[1]=='sp back')

-- REWARDS: the wallet header, the offers of the focused tier; a buy needs a second Select within 3 s, a Select after
-- 3 s asks again; the restart note after a buy; a refused offer answers the shop's why.
f=fake(); ready(f,'rewards')
assert(f.s.tab==2)
assert(labels(f)=='#Beta Seeds: 40|Obsidian Catsuit=Owned|Obsidian Catsuit: Midnight Sapphire=15 Beta Seeds|'
    ..'Sector One Combat=20 Beta Seeds',labels(f))
nav(f,'right'); assert(focused(f).label=='Obsidian Catsuit' and f.s.detail.art.kind=='reward'
    and f.s.detail.art.owned==true and f.s.rows[f.s.row_at].info==true and f.s.hints[2][2]~='Positive',
    'an owned offer shows its value only: no popup icon, no Buy hint')
nav(f,'select'); assert(#f.runs==0 and f.s.status.text=='already owned')
go(f,'Obsidian Catsuit: Midnight Sapphire')
nav(f,'select'); assert(#f.runs==0 and f.s.status.text==S.confirm:format(15) and f.s.status.tone=='teal')
f.now=f.now+3.5; nav(f,'select'); assert(#f.runs==0 and f.s.status.text==S.confirm:format(15),'past 3 s: asks again')
f.now=f.now+2; nav(f,'select')
assert(f.runs[1]=='sp buy d1_c2' and f.s.status.text==S.restart,f.runs[1])
go(f,'Sector One Combat'); assert(f.s.detail.art.role=='d1_a','track role from SP')
f.view_state.points=10; nav(f,'select'); assert(f.s.status.text=='needs 20 Beta Seeds; you have 10')
f.view_state.points=40
-- Tier 2's locked offer.
nav(f,'back','down'); assert(labels(f)=='#Beta Seeds: 40|Vanguard Suit + Respirator=Locked',labels(f))
nav(f,'right','select'); assert(f.s.status.text=='clear tier 2 first')

-- JUKEBOX: Track rolls through the unlocked tracks, Play plays and mutes the game's music, Stop stops; a close stops
-- the track the menu started.
f=fake(); ready(f,'jukebox')
assert(f.s.focus=='rows' and f.s.list_at==nil and focused(f).label=='Track' and focused(f).value=='Sector One Combat')
assert(f.s.hints[3][1]=='Change' and f.s.hints[3][2]=='UI_DPad_Left','rolling row: Change hint')
nav(f,'right'); assert(focused(f).value=='Vector Surge' and last(f.sounds)=='change')
nav(f,'right'); assert(focused(f).value=='Sector One Combat','wraps')
nav(f,'left'); assert(focused(f).value=='Vector Surge')
nav(f,'down'); assert(focused(f).label=='Play')
nav(f,'select')
assert(f.music[1]=='play full\\d1_b true 800' and f.mutes[1]==true,f.music[1])
assert(focused(f).label=='Stop')
nav(f,'select'); assert(f.music[2]=='stop 600' and f.mutes[2]==false)
nav(f,'select'); assert(f.music[3]=='play full\\d1_b true 800')
nav(f,'back'); assert(not f.menu.is_open() and f.music[4]=='stop 600' and f.mutes[4]==false,'close stops it')
-- A close with nothing playing stops nothing.
f=fake(); ready(f,'jukebox'); nav(f,'menu'); assert(#f.music==0 and not f.menu.is_open())

-- ONLINE: Status, host with Who can join, join; as host invite and leave twice.
f=fake(); ready(f,'online')
assert(labels(f)=='Status=Not hosting|Host a session|Join a friend',labels(f))
go(f,'Host a session'); nav(f,'select'); assert(f.runs[1]=='sp host public')
go(f,'Join a friend'); nav(f,'select'); assert(f.runs[2]=='sp join')
f.mode='host'; f.who='friends'; nav(f,'up')
f.now=f.now+0.5 -- The rows changed under the focus: Select waits ARM again.
assert(labels(f)=='Status=Hosting|Invite a friend (Steam)|Leave the session',labels(f))
go(f,'Invite a friend (Steam)'); nav(f,'select'); assert(f.runs[3]=='sp invite')
go(f,'Leave the session'); nav(f,'select'); assert(#f.runs==3)
f.now=f.now+1; nav(f,'select'); assert(f.runs[4]=='sp leave')
f.mode=nil; nav(f,'down'); f.now=f.now+0.5
assert(labels(f)=='Online play is not available'); nav(f,'select'); assert(f.s.status.text==S.online_why)

-- SETTINGS: right cycles once, left twice (one step back).
f=fake(); ready(f,'settings')
assert(labels(f)=='Music volume=Normal|SP sounds=Normal',labels(f))
nav(f,'right'); assert(#f.cycles==1 and focused(f).value=='Louder')
nav(f,'left'); assert(#f.cycles==3 and f.cycles[3]=='music' and focused(f).value=='Normal')
nav(f,'down','left'); assert(#f.cycles==5 and f.cycles[5]=='sounds' and focused(f).value=='Quieter')
nav(f,'select'); assert(#f.cycles==6 and focused(f).value=='Normal','Select on a rolling row steps once')
f.env.RL_AUDIO.cycle=function() return false,'Could not save audio settings' end
nav(f,'right'); assert(f.s.status.text=='Could not save audio settings' and last(f.sounds)=='refuse')

-- No SP scripts: the record shows '-', owned counts come from the catalogue, JUKEBOX and SETTINGS show one row.
f=fake({nolegacy=true}); ready(f)
assert(labels(f)=='Start run|#Record|Best wave=-|Clears=-|#Rewards|Colourways=1/2|Accessories=0/0|Tracks=0/1',labels(f))
nav(f,'tab_right','tab_right'); assert(labels(f)==S.no_scripts)
nav(f,'select'); assert(f.s.status.text==S.no_scripts)
nav(f,'tab_right','tab_right'); assert(labels(f)==S.no_scripts)
nav(f,'tab_left','tab_left','tab_left','right'); go(f,'Sector One Combat'); assert(f.s.detail.art.role==nil)

-- SP scripts that raise: caught, each error logged once, the same fallbacks (RL_AUDIO stays when only require raises).
for _,opt in ipairs({{raise=true},{legacy_raise=true}}) do
    f=fake(opt); ready(f)
    assert(labels(f):find('Best wave=-',1,true),labels(f))
    nav(f,'tab_right','tab_right'); assert(labels(f)==S.no_scripts)
    nav(f,'tab_right','tab_right')
    if opt.legacy_raise then assert(labels(f)==S.no_scripts) else assert(labels(f):find('Music volume',1,true)) end
    local said,seen=0,{}
    for _,l in ipairs(f.logs) do
        if l:find('broke',1,true) then said=said+1; assert(not seen[l],'said twice: '..l); seen[l]=true end
    end
    assert(said>=1,'the error is logged')
end
-- A jukebox whose announcer raises refuses the play and stays usable.
f=fake(); ready(f,'jukebox')
f.env.require=function(name)
    if name=='announcer' then return {music=function() error('no helper') end,musicStop=function() end} end
    return {unlockedTracks=function() return {'d1_a'} end,TITLES={}}
end
nav(f,'down','select'); assert(f.s.status.text==S.no_scripts and focused(f).label=='Play')

-- No catalogue: one row that says why, no left list.
f=fake(); f.nolist='not on a co-op save'; ready(f)
assert(labels(f)=='Survival Protocol is unavailable' and f.s.list_at==nil and f.s.focus=='rows' and f.s.wallet==nil)
nav(f,'select'); assert(f.s.status.text=='not on a co-op save')
local n=0
for _,m in ipairs(f.logs) do if m=='sp menu: unavailable: not on a co-op save' then n=n+1 end end
assert(n==1,'the reason is logged once: '..n)
nav(f,'tab_right'); assert(labels(f)=='Survival Protocol is unavailable')
-- The catalogue comes in under the focused unavailable row: Select does not run the row that took its place
-- (Start run): the focus goes back to the list and Select waits Menu.ARM again.
f=fake(); f.nolist='the Steam link is not ready yet'; ready(f)
assert(f.s.focus=='rows' and focused(f).label=='Survival Protocol is unavailable')
f.nolist=nil
nav(f,'select')
assert(#f.runs==0,'a Select on a row that changed under it runs nothing: '..table.concat(f.runs,';'))
assert(f.s.focus=='list' and f.s.row_at==nil and labels(f):find('^Start run'))
f.now=f.now+0.5
nav(f,'right','select'); assert(f.runs[1],'past ARM Select runs again')
-- Moving the focus does not re-arm: the row ids stay the same.
f=fake(); ready(f); nav(f,'right','down','up','select'); assert(f.runs[1],'a plain move keeps Select armed')

-- Open refusals: the kit off, not ready, paused, out of the world, photo mode, a cutscene, another holder.
for _,c in ipairs({{'off','refused_off'},{'ready','refused_world'},{'paused','refused_paused'},
    {'world','refused_world'},
    {'photo','refused_photo'},{'cutscene','refused_cutscene'},{'holder','refused_busy'}}) do
    f=fake()
    if c[1]=='ready' or c[1]=='world' then f[c[1]]=false
    elseif c[1]=='holder' then f.holder='sbo_menu'
    else f[c[1]]=true end
    local ok,why,shown=f.menu.open()
    assert(ok==false and why and shown==S[c[2]] and not f.menu.is_open() and #f.inputs==0,c[1])
end
-- The kit turns off as it takes the input: refused, not open.
f=fake()
f.kit.input=function() f.off=true end
assert(f.menu.open()==false and not f.menu.is_open())

-- Forced close: the game paused (read every 0.25 s).
f=fake(); ready(f)
f.paused=true
f.menu.tick(f.now+0.3)
assert(not f.menu.is_open() and f.shown.sp_menu==false)
-- A map change (out of the world) and photo mode close it the same way.
for _,k in ipairs({'world','photo'}) do
    f=fake(); ready(f)
    if k=='world' then f.world=false else f.photo=true end
    f.menu.tick(f.now+0.3)
    assert(not f.menu.is_open(),k)
end

-- open while open switches the tab; close() (coop ui reset) closes; stop() keeps it closed.
f=fake(); ready(f)
assert(f.menu.open('online') and f.s.tab==4)
f.menu.close(); assert(not f.menu.is_open())
f.menu.stop(); assert(f.menu.open()==false)

-- The status line goes after 4 s.
f=fake(); ready(f,'protocol',2); nav(f,'right','select')
assert(f.s.status)
f.now=f.now+4.1; f.menu.tick(f.now); assert(f.s.status==nil)

-- Mouse: a resting mouse never takes the focus; one that moves onto a row or a list item does; click runs what is
-- under it (a tab switches).
f=fake()
f.hover={'row',3}
ready(f)
assert(f.s.focus=='list','the row under the mouse at the open does not take the focus')
f.now=f.now+0.2; f.menu.tick(f.now); assert(f.s.focus=='list','resting mouse')
f.hover={'row',4}; f.now=f.now+0.2; f.menu.tick(f.now)
assert(f.s.focus=='rows' and focused(f).label=='Clears')
f.hover={'list',2}; f.now=f.now+0.2; f.menu.tick(f.now)
assert(f.s.focus=='list' and f.s.list_at==2)
f.hover={'tab',3}; nav(f,'click'); assert(f.s.tab==3)
nav(f,'tab_left','tab_left'); f.hover={'row',1}; nav(f,'click')
assert(f.runs[1]=='sp start 1' and not f.menu.is_open(),'click runs the row under the mouse')

-- Parity: every tab's action with pad words alone (no click, no hover).
f=fake(); f.phase='idle'; ready(f)
local function pad(...) nav(f,...) end
pad('tab_right','right','down','select','select') -- REWARDS: buy Midnight Sapphire twice.
assert(f.runs[1]=='sp buy d1_c2',tostring(f.runs[1]))
pad('tab_right','down','select') -- JUKEBOX: Play.
assert(f.music[1]=='play full\\d1_a true 800')
pad('select') -- Stop.
pad('tab_right','down','select') -- ONLINE: host.
assert(f.runs[2]=='sp host public')
pad('down','select') -- join.
assert(f.runs[3]=='sp join')
pad('tab_right','right','down','left') -- SETTINGS: both presets.
assert(f.cycles[1]=='music' and f.cycles[2]=='sounds')
pad('tab_right','right','select') -- PROTOCOL: start.
assert(f.runs[4]=='sp start 1' and not f.menu.is_open())

-- No view (it failed at the first tick): open refuses and never takes the game's input.
f=fake({noview=true})
local ok_nv,why_nv=f.menu.open()
assert(not ok_nv and why_nv:find('co%-op UI') and #f.inputs==0 and not f.menu.is_open(),'open without a view')

-- An offer owned in a locked tier: its art lit (not dimmed to the silhouette); one not owned there stays dim.
f=fake(); ready(f,'rewards',2); nav(f,'right')
assert(focused(f).label=='Vanguard Suit + Respirator' and f.s.detail.dim==true,'locked, not owned: dim')
nav(f,'back'); f.view_state.offers[4].owned=true; nav(f,'right')
assert(f.s.detail.dim==false and f.s.detail.art.owned==true,'owned in a locked tier: lit')

-- The earned reward (SP's slot, not sold): the Jukebox under tier MYSTERY_DIFF, Owned or Locked from SP's
-- jukeboxUnlocked; Select says how it is earned; the art is its own icon, dim until owned. No title video row.
-- Offers keep their tier for their icon.
f=fake({earned=true}); ready(f,'rewards')
assert(labels(f)=='#Beta Seeds: 40|Obsidian Catsuit=Owned|Obsidian Catsuit: Midnight Sapphire=15 Beta Seeds|'
    ..'Sector One Combat=20 Beta Seeds',labels(f))
nav(f,'right'); assert(f.s.detail.art.tier==1,'the offer keeps its tier')
nav(f,'back','down')
assert(labels(f)=='#Beta Seeds: 40|Vanguard Suit + Respirator=Locked|Jukebox=Locked',labels(f))
nav(f,'right'); go(f,'Jukebox')
assert(f.s.detail.art.kind=='reward' and f.s.detail.art.reward=='jukebox' and f.s.detail.art.owned==false
    and f.s.detail.dim==true and f.s.detail.desc==S.jukebox_why)
nav(f,'select'); assert(#f.runs==0 and f.s.status.text==S.jukebox_why)
f.jukebox=true; nav(f,'back','right'); go(f,'Jukebox')
assert(focused(f).value==S.owned and f.s.detail.art.owned==true and f.s.detail.dim==false)
-- No SP scripts: no Jukebox row. An error in SP's check: the row is left out, the error logged once.
f=fake({nolegacy=true}); ready(f,'rewards',2)
assert(labels(f)=='#Beta Seeds: 40|Vanguard Suit + Respirator=Locked',labels(f))
f=fake({earned='raise'}); ready(f,'rewards',2)
assert(labels(f)=='#Beta Seeds: 40|Vanguard Suit + Respirator=Locked',labels(f))
local said=0
for _,l in ipairs(f.logs) do if l:find('jukebox broke') then said=said+1 end end
nav(f,'up','down'); assert(said==1,'logged once')

print('sp_menu_test ok')
