-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's own menu: the model and controller (no engine call: the kit and the view are handed in).
-- Five tabs PROTOCOL, REWARDS, JUKEBOX, ONLINE and SETTINGS (tab_left and tab_right, wrapping). PROTOCOL and REWARDS
-- have a left list of SP's tiers; the rows are the focused tier's. PROTOCOL: Start run (a locked tier refuses with the
-- reason; an accepted start closes the menu), Leave the run while a trip is on (Select twice within 3 s), the tier's
-- record (best wave, clears) and its owned rewards. REWARDS: the wallet, then the tier's offers (Select twice within
-- 3 s buys through coop sp buy). JUKEBOX: a rolling Track row over SP's unlocked tracks, Play or Stop, Now playing; a
-- close stops the track the menu started. ONLINE: Status, then host, join, invite and leave (leave twice) through coop
-- sp. SETTINGS: SP's two audio presets (right steps once, left twice, which steps back through the three values).
-- Focus has two columns where a left list shows: right or Select on the list goes into the rows, left on an option
-- row and back from the rows go to the list, back on the list closes. On a rolling row left and right change its
-- value. menu closes. click runs the tab, list item or row under the mouse; the item the mouse moves onto takes the
-- focus (looked at every 0.1 s; a resting mouse never takes it). Every action has a pad word (up down left right
-- select back tab_left tab_right menu). Select and click run from 0.3 s after the open (the console's Enter).
-- open refuses with the kit off or not ready, out of the game world, with the game paused or showing a menu, in photo
-- mode, during a cutscene or while another screen holds the input. The same (read every 0.25 s in tick) close it
-- forced. The game's input comes back 0.15 s after a close. SP's scripts (o.legacy) give the record, owned counts,
-- jukebox and audio; every call into them is in pcall: without them (or on an error, logged once) those rows fall back
-- to the catalogue or to one row that says why.
--
-- The view (o.view(kit), made at the first tick that has the kit; ui/menu_view.lua) is called with:
--   view.draw(s): the whole state, each nav and every 0.25 s while open (the view sets texts on change only), with
--     s.tab (1..5), s.tabs {label...}, s.title, s.subtitle, s.wallet (text or nil: hidden),
--     s.list {{label, value, locked}...} (empty: no left list), s.list_at (the list's focused item or nil),
--     s.focus ('list' or 'rows'), s.rows {{kind='option'|'rolling'|'header', label, value, locked}...},
--     s.row_at (the focused row's index in s.rows, or nil while the list has the focus or no row can take it),
--     s.detail {title, desc, art, dim}: art nil or {kind='tier', tier=1..6} | {kind='reward', reward='colour'|
--       'accessory'|'prime'|'track'|'jukebox'|other, tier=the offer's tier, role=track role or nil, owned=bool} | {kind='track', role=}; dim: locked,
--     s.status {text, tone='warn'|'teal'} or nil, s.bg (the tier 1..6 whose background shows),
--     s.hints {{label, action, action2}...} from right to left (SB's hint widget resource actions).
--   view.hovered() -> 'tab'|'list'|'row', index (into s.tabs, s.list, s.rows) or nil: what is under the mouse.
--   view.drop() at each close: the view drops its SB parts. view.frame(now) (optional) each frame while open.
-- The kit (o.kit()) is used for off, ready, paused, holding, show, input and sound only; the group is Menu.GROUP.
--
-- o: kit() -> the kit or nil, view(kit) -> the view, words() -> ui/text words (w.spmenu, w.hint, w.row,
--   w.confirm_leave), list (economy.list), state (run.state), mode() (the link's mode or nil), who() (Who can join),
--   run (main.lua's M.run), legacy() -> SP's env (legacy/host.lua's legacy.env) or nil, world() (true in the game
--   world), photo(), cutscene() (optional), clock, log.
local Shop=require('online.modes.sp.economy.shop')
local Menu={}
Menu.GROUP='sp_menu'
Menu.TABS={'protocol','rewards','jukebox','online','settings'}
Menu.CONFIRM=3 -- Seconds for a second Select (as ui/page.lua).
Menu.ARM=0.3 -- Seconds after the open before Select and click run.
Menu.BACK=0.15 -- Seconds before the game's input comes back after a close.
Menu.HOVER=0.1 -- Seconds between two looks at what is under the mouse.
Menu.SLOW=0.25 -- Seconds between two guard reads and redraws while open.
Menu.STATUS=4 -- Seconds a status line stays.
-- Each tier's subtitle: copy of SP's DIFFICULTIES subs (legacy/main.lua:608-614) and of M.FINAL.sub (legacy/spmenu.lua
-- 268) for Omega (tier 6). SP's own data: it stays English, as the catalogue's tier names.
Menu.SUBS={'Survive the Swarmers','Face the Rushers','Break the Brutes','Shatter the Splitters','Fear the Juggernauts',
    'Revenants, faster foes, more hazards'}
-- open's refusals: the log's English and the key of the player's words in w.spmenu.
local WHY={off={'the Survival Protocol menu needs the co-op UI, which is off (see the log)','refused_off'},
    world={'the Survival Protocol menu opens in the game world only','refused_world'},
    paused={'the Survival Protocol menu does not open while the game is paused or shows a menu','refused_paused'},
    photo={'the Survival Protocol menu does not open in photo mode','refused_photo'},
    cutscene={'the Survival Protocol menu does not open during a cutscene','refused_cutscene'},
    busy={'the Survival Protocol menu does not open while another screen holds the input','refused_busy'}}
local SELECT_ACTIONS={'Positive'}

function Menu.new(o)
    local log=o.log or function() end
    local self={}
    local open,stopped,view=false,false,nil
    local tab,focus,li,ri=1,'list',1,1 -- li: the focused tier's index in the list; ri: the focused row.
    local asked,status=nil,nil -- {id, at}: a first Select; {text, tone, at}.
    local armed_at,back_at,hover,hover_at,slow_at=0,nil,false,0,0
    local bg=1
    local playing,track_i=nil,1 -- The track role the menu started; the Track row's index.
    local said={} -- Legacy errors said once each.
    local rows,list,cat,cat_why={},{},nil,nil -- The last build: rows, left list, the catalogue view or nil and why.
    local shown=nil -- {key, tab, at}: the last build's row ids and the focused row's id.
    local why_said=nil -- The catalogue's last refusal written to the log.
    local function kit() return o.kit() end
    local function words() return o.words() end
    local function sound(name) local k=kit(); if k then k.sound(name) end end
    -- SP's env, or nil; a value read from it in pcall, or nil (the error said once a key).
    local function try(key,fn,...)
        local ok,a,b=pcall(fn,...)
        if ok then return a,b end
        if not said[key] then said[key]=true; log('sp menu: '..key..': '..tostring(a)) end
        return nil
    end
    local function env()
        local e=try('legacy',o.legacy)
        return type(e)=='table' and e or nil
    end
    local function legacy(name)
        local e=env()
        if not (e and type(e.require)=='function') then return nil end
        local m=try(name,e.require,name)
        return type(m)=='table' and m or nil
    end
    local function set_status(text,tone) status=text and {text=text,tone=tone,at=o.clock()} or nil end
    -- A row's select that runs on a second Select of the same row within CONFIRM s; the first answers ask.
    local function twice(id,ask,fn)
        return function()
            local now=o.clock()
            if asked and asked.id==id and now-asked.at<=Menu.CONFIRM then asked=nil; return fn() end
            asked={id=id,at=now}
            return true,ask
        end
    end
    local function once(fn) return function() asked=nil; return fn() end end
    local function refuse(why) return once(function() return false,why end) end

    -- The track role of an offer id d<t>_t<k> (SP's M.TRACKS), or nil.
    local function role_of(id)
        local d,k=tostring(id):match('^d(%d+)_t(%d+)$')
        local m=d and legacy('spmenu')
        local t=m and type(m.TRACKS)=='table' and m.TRACKS[tonumber(d)]
        return type(t)=='table' and t[tonumber(k)] or nil
    end
    local function tier_detail(t)
        return {title=t.name,desc=Menu.SUBS[t.tier] or '',art={kind='tier',tier=t.tier},dim=not t.open}
    end
    local function title_of(m,role) return m and type(m.TITLES)=='table' and m.TITLES[role] or role end
    local function stop_track()
        if not playing then return true end
        playing=nil
        local e=env()
        local ann=legacy('announcer')
        if ann and type(ann.musicStop)=='function' then try('musicStop',ann.musicStop,600) end
        if e and type(e.rlBgmMute)=='function' then try('rlBgmMute',e.rlBgmMute,false) end
        return true
    end
    local function play_track(role)
        local e=env()
        local ann=legacy('announcer')
        if not (ann and type(ann.music)=='function') then return false,words().spmenu.no_scripts end
        if try('music',function() ann.music('full\\'..role,true,800); return true end)~=true then
            return false,words().spmenu.no_scripts
        end
        playing=role
        if e and type(e.rlBgmMute)=='function' then try('rlBgmMute',e.rlBgmMute,true) end
        return true
    end

    -- The close: the track the menu started stops, the view drops its parts, the input comes back BACK s later.
    local function close(why)
        if not open then return end
        open=false
        stop_track()
        asked,status=nil,nil
        if view and view.drop then try('view drop',view.drop) end
        local k=kit()
        if k then
            k.show(Menu.GROUP,false,o.clock())
            k.sound('close')
        end
        back_at=o.clock()+Menu.BACK
        log('sp menu: closed ('..tostring(why)..')')
    end

    -- The rows of each tab: {id, kind, label, value, locked, select=fn -> ok, note, step=fn(d) -> ok, note,
    -- verb, detail}.
    local function add(out,r) r.kind=r.kind or 'option'; r.value=r.value or ''; out[#out+1]=r; return r end
    local function head(out,label) out[#out+1]={kind='header',label=label,value=''} end
    local function count(m,d,kind)
        local l=m and type(m.ownedList)=='function' and try('ownedList',m.ownedList,d,kind)
        if type(l)=='table' then return #l end
    end
    local function protocol(w,s,out)
        if o.state().phase~='idle' then
            add(out,{id='leave',label=s.back,
                select=twice('leave',w.confirm_leave,function() return o.run('sp','back') end)})
        end
        if not cat then add(out,{id='none',label=s.sp_unavailable,select=refuse(cat_why or s.no_tier)}); return end
        local t=list[li]
        if not t then add(out,{id='none',label=s.sp_unavailable,select=refuse(s.no_tier)}); return end
        local d=t.tier
        add(out,{id='start',label=s.start,value=t.open and '' or s.locked,locked=not t.open,verb=s.verb_start,
            select=once(function()
                if not t.open then return false,s.locked_why end
                local ok,m=o.run('sp','start',tostring(d))
                if ok then close('start') end
                return ok,m
            end)})
        local m=legacy('spmenu')
        local P=m and type(m.P)=='table' and m.P or nil
        local function num(k) return P and tonumber(P[k]) or 0 end
        head(out,s.record)
        local best=num('best_'..d)
        add(out,{id='best',label=s.best,value=P and best>0 and tostring(best) or '-'})
        -- Omega's clears are final_clears (SP's catalogueText counts them so).
        local clears=d==6 and num('final_clears')+num('sbo_final_clears') or num('clears_'..d)+num('sbo_clears_'..d)
        add(out,{id='clears',label=s.clears,value=P and tostring(clears) or '-'})
        head(out,s.rewards)
        -- Owned from SP's ownedList, else the catalogue's owned offers; the totals from the catalogue's offers.
        local have,all={colour=0,accessory=0,track=0},{colour=0,accessory=0,track=0}
        for _,of in ipairs(cat.offers) do
            local k=of.kind=='prime' and 'accessory' or of.kind
            if of.tier==d and all[k] then all[k]=all[k]+1; if of.owned then have[k]=have[k]+1 end end
        end
        for _,r in ipairs({{'colour','colourways'},{'accessory','accessories'},{'track','tracks'}}) do
            local n=count(m,d,r[1]) or have[r[1]]
            add(out,{id=r[2],label=s[r[2]],value=n..'/'..all[r[1]]})
        end
    end
    local function rewards(w,s,out)
        if not cat then add(out,{id='none',label=s.sp_unavailable,select=refuse(cat_why or s.no_tier)}); return end
        head(out,cat.points and s.seeds:format(cat.points) or s.shop)
        local t=list[li]
        for _,of in ipairs(cat.offers) do
            if t and of.tier==t.tier then
                local value=of.owned and s.owned or not of.price and s.no_sale or of.locked and s.locked
                    or #of.missing>0 and s.needs_names:format(table.concat(of.missing_names or of.missing,', '))
                    or s.price:format(of.price)
                local id='buy '..of.id
                -- coop sp buy takes an id with an underscore, else the offer's number (ui/page.lua's rule).
                local word=of.id:find('_') and not of.id:find('[^%w_-]') and of.id or tostring(of.n)
                local buy=twice(id,s.confirm:format(of.price or 0),function()
                    local done,why=o.run('sp','buy',word)
                    if done then return true,s.restart end
                    return false,why
                end)
                add(out,{id=id,label=of.name,value=value,locked=of.locked,verb=s.verb_buy,info=of.owned or nil,
                    detail={title=of.name,desc=value,dim=of.locked and not of.owned, -- Owned: lit, even in a locked tier.
                        art={kind='reward',reward=of.kind,tier=of.tier,
                            role=of.kind=='track' and role_of(of.id) or nil,owned=of.owned}},
                    select=function()
                        local can,no=Shop.check(of,cat.points or of.price or 0)
                        if not can then asked=nil; return false,no end
                        return buy()
                    end})
            end
        end
        -- Earned, not sold (legacy/spmenu.lua's slots): the Jukebox under tier M.MYSTERY_DIFF, owned once SP's
        -- jukeboxUnlocked says so. An error there leaves the row out.
        local m=t and legacy('spmenu')
        if m and m.MYSTERY_DIFF==t.tier and type(m.jukeboxUnlocked)=='function' then
            local got=try('jukeboxUnlocked',m.jukeboxUnlocked)
            if got~=nil then
                got=got==true
                add(out,{id='jukebox',label=s.jukebox,value=got and s.owned or s.locked,locked=not got,
                    info=got or nil,
                    detail={title=s.jukebox,desc=got and s.owned or s.jukebox_why,dim=not got,
                        art={kind='reward',reward='jukebox',owned=got}},
                    select=refuse(got and s.owned or s.jukebox_why)})
            end
        end
    end
    local function jukebox(w,s,out)
        local m=legacy('spmenu')
        local tracks=m and type(m.unlockedTracks)=='function' and try('unlockedTracks',m.unlockedTracks)
        if type(tracks)~='table' then add(out,{id='none',label=s.no_scripts,select=refuse(s.no_scripts)}); return end
        if #tracks==0 then add(out,{id='none',label=s.no_tracks,select=refuse(s.no_tracks)}); return end
        track_i=math.max(1,math.min(#tracks,track_i))
        local role=tracks[track_i]
        local art={kind='track',role=role}
        add(out,{id='track',kind='rolling',label=s.track,value=title_of(m,role),
            detail={title=title_of(m,role),desc=s.track,art=art},
            step=function(dir)
                track_i=(track_i-1+dir)%#tracks+1
                if playing then return play_track(tracks[track_i]) end
                return true
            end})
        add(out,{id='play',label=playing and s.stop or s.play,verb=playing and s.stop or s.play,
            detail={title=title_of(m,role),desc=s.track,art=art},
            select=once(function()
                if playing then return stop_track() end
                return play_track(role)
            end)})
        add(out,{id='now',label=s.now_playing,value=playing and title_of(m,playing) or '-',
            detail={title=playing and title_of(m,playing) or '-',desc=s.now_playing,
                art=playing and {kind='track',role=playing} or art}})
    end
    local function online(w,s,out)
        local mode=o.mode()
        if not mode then add(out,{id='none',label=s.no_online,select=refuse(s.online_why)}); return end
        add(out,{id='status',label=s.status,
            value=mode=='host' and s.hosting or mode=='guest' and s.joined or s.not_hosting})
        if mode=='none' then
            add(out,{id='host',label=w.row.host,select=once(function()
                local who=o.who()
                if who=='public' or who=='invitation' or who=='closed' then return o.run('sp','host',who) end
                return o.run('sp','host')
            end)})
            add(out,{id='join',label=s.join,select=once(function() return o.run('sp','join') end)})
        elseif mode=='host' then
            add(out,{id='invite',label=w.row.invite,select=once(function() return o.run('sp','invite') end)})
        end
        if mode=='host' or mode=='guest' then
            add(out,{id='leave',label=w.row.leave,
                select=twice('leave',w.confirm_leave,function() return o.run('sp','leave') end)})
        end
    end
    local function settings(w,s,out)
        local e=env()
        local a=e and type(e.RL_AUDIO)=='table' and e.RL_AUDIO or nil
        if not (a and type(a.cycle)=='function' and type(a.label)=='function') then
            add(out,{id='none',label=s.no_scripts,select=refuse(s.no_scripts)})
            return
        end
        for _,r in ipairs({{'music','music'},{'sounds','sounds'}}) do
            local label=try('audio label',a.label,r[1]) or ''
            add(out,{id=r[1],kind='rolling',label=s[r[2]],value=s[tostring(label):lower()] or tostring(label),
                step=function(dir)
                    for _=1,dir>0 and 1 or 2 do
                        local ok,why=try('audio cycle',a.cycle,r[1])
                        if not ok then return false,why or s.no_scripts end
                    end
                    return true
                end})
        end
    end
    local BUILD={protocol=protocol,rewards=rewards,jukebox=jukebox,online=online,settings=settings}
    local function usable(i) return rows[i]~=nil and rows[i].kind~='header' end
    local function first_row()
        for i=1,#rows do if usable(i) then return i end end
    end
    -- The catalogue, the left list and the rows built anew; the focus kept on a usable item.
    local function build()
        local w=words()
        local s=w.spmenu
        local ok,v=o.list()
        cat=ok and type(v)=='table' and v or nil
        cat_why=not cat and v or nil
        -- Said once per reason while open: the row only says 'unavailable', the log says why.
        if not cat and cat_why~=why_said then why_said=cat_why; log('sp menu: unavailable: '..tostring(cat_why)) end
        if cat then why_said=nil end
        local id=Menu.TABS[tab]
        list=(id=='protocol' or id=='rewards') and cat and cat.tiers or {}
        if #list==0 then focus='rows' end
        li=math.max(1,math.min(#list,li))
        rows={}
        BUILD[id](w,s,rows)
        if not usable(ri) then ri=first_row() or 1 end
        -- The rows changed under a focused row (the catalogue came in after an unavailable row, a run started):
        -- the row under the cursor is not the one drawn, so the focus goes back and Select waits Menu.ARM again.
        local ids={}
        for i,r in ipairs(rows) do ids[i]=tostring(r.id) end
        local key=tab..'|'..li..'|'..table.concat(ids,',')
        local at=focus=='rows' and rows[ri] and rows[ri].id or nil
        if shown and shown.key~=key and shown.tab==tab and shown.at~=nil and at~=nil and shown.at~=at then
            focus=#list>0 and 'list' or 'rows'
            ri=first_row() or 1
            asked=nil
            armed_at=o.clock()+Menu.ARM
            at=focus=='rows' and rows[ri] and rows[ri].id or nil
        end
        shown={key=key,tab=tab,at=at}
        if list[li] and (id=='protocol' or id=='rewards') then bg=list[li].tier end
        return w,s
    end
    local function state()
        local w,s=build()
        local id=Menu.TABS[tab]
        local out={tab=tab,tabs={},title=s.title,subtitle=s.subtitle,list={},rows={},focus=focus,bg=bg}
        for i,t in ipairs(Menu.TABS) do out.tabs[i]=s['tab_'..t] end
        out.wallet=cat and cat.points and s.price:format(cat.points) or nil
        for i,t in ipairs(list) do out.list[i]={label=t.name,value=t.open and '' or s.locked,locked=not t.open} end
        out.list_at=#list>0 and li or nil
        -- info: a row that only shows a value (no select, no step, or an offer already owned): no popup icon, no Select hint.
        local function info(r) return r.info==true or (r.kind=='option' and not r.select and not r.step) end
        for i,r in ipairs(rows) do
            out.rows[i]={kind=r.kind,label=r.label,value=r.value,locked=r.locked==true,info=info(r)}
        end
        out.row_at=focus=='rows' and usable(ri) and ri or nil
        local r=out.row_at and rows[ri]
        if r and r.detail then out.detail=r.detail
        elseif list[li] and (id=='protocol' or id=='rewards') then out.detail=tier_detail(list[li])
        elseif r then out.detail={title=r.label,desc=r.value}
        else out.detail={title='',desc=''} end
        out.status=status and {text=status.text,tone=status.tone} or nil
        local h={{w.hint.back,'Negative'}}
        if not (r and info(r)) then h[2]={r and r.verb or w.hint.select,SELECT_ACTIONS[1]} end
        if r and r.kind=='rolling' then h[#h+1]={s.change,'UI_DPad_Left','UI_DPad_Right'} end
        h[#h+1]={w.hint.move,'UI_DPad_Up','UI_DPad_Down'}
        out.hints=h
        return out
    end
    local function draw()
        if not (open and view) then return end
        local ok,s=pcall(state)
        if not ok then return log('sp menu: state: '..tostring(s)) end
        try('view draw',view.draw,s)
    end
    local function answer(ok,note)
        if ok==false then sound('refuse'); set_status(note,'warn')
        elseif note then set_status(note,'teal') end
    end
    local function run_row(i)
        local r=rows[i]
        if not (r and r.select) then return end
        sound('select')
        answer(r.select())
    end
    local function step_row(i,dir)
        local r=rows[i]
        if not (r and r.step) then return false end
        local ok,note=r.step(dir)
        if ok==false then answer(ok,note) else sound('change') end
        return true
    end
    local function move_rows(dir)
        local n=#rows
        local i=ri
        for _=1,n do
            i=(i-1+dir)%n+1
            if usable(i) then break end
        end
        if usable(i) and i~=ri then ri=i; sound('move') end
    end
    local function switch(i)
        if i==tab then return end
        tab=i
        focus,ri,asked='list',1,nil
        sound('tab')
    end
    local function guard()
        local k=kit()
        if not k or k.off() then return 'off' end
        if not k.ready() or (o.world and not o.world()) then return 'world' end
        if k.paused() then return 'paused' end
        if o.photo and o.photo() then return 'photo' end
        if o.cutscene and o.cutscene() then return 'cutscene' end
    end

    function self.is_open() return open end
    -- tab: a tab id or number (default: the last one); pick: a tier to focus. true, or false, why (English), the
    -- player's words.
    function self.open(want,pick)
        if stopped then return false,'coop off is active until the game restarts' end
        local i=type(want)=='number' and want or nil
        for n,id in ipairs(Menu.TABS) do if id==want then i=n end end
        if open then
            if i then switch(i); draw() end
            return true
        end
        local why=guard()
        -- No view (not made yet, or it failed and said so in the log): the input would go to a menu nobody sees.
        if not why and not view then why='off' end
        local k=kit()
        if not why and k.holding() and not k.holding(Menu.GROUP) then why='busy' end
        if why then
            local w=try('words',words)
            return false,WHY[why][1],w and w.spmenu[WHY[why][2]] or WHY[why][1]
        end
        tab=i or tab
        focus,ri,asked,status,shown,why_said='list',1,nil,nil,nil,nil
        if pick then
            local ok,v=o.list()
            for n,t in ipairs(ok and type(v)=='table' and v.tiers or {}) do if t.tier==tonumber(pick) then li=n end end
        end
        local now=o.clock()
        open,back_at,hover,hover_at,slow_at,armed_at=true,nil,false,now,now+Menu.SLOW,now+Menu.ARM
        k.show(Menu.GROUP,true,now)
        k.input(true,Menu.GROUP,true)
        if k.off() then -- The kit turned off as it took the input: the menu would be open unseen.
            open=false
            return false,WHY.off[1],words().spmenu.refused_off
        end
        k.sound('open')
        log('sp menu: open on '..Menu.TABS[tab])
        draw()
        return true
    end
    function self.close(why) close(why or 'closed') end
    -- coop off: the menu closed with no engine call but the track's stop (kit.stop gives the game its input back).
    function self.stop()
        stop_track()
        stopped,open,back_at=true,false,nil
    end
    function self.nav(word)
        if not open then return end
        local k=kit()
        if not k or k.off() then return end -- Unseen: the next guard read closes it.
        if word=='menu' then sound('back'); return close('menu') end
        local now=o.clock()
        if (word=='select' or word=='click') and now<armed_at then return end
        build()
        if (word=='select' or word=='click') and now<armed_at then return draw() end -- build re-armed: the rows changed.
        local lists=#list>0
        if word=='up' or word=='down' or word=='left' or word=='right' or word=='tab_left' or word=='tab_right' then
            status=nil
        end
        local dir=(word=='up' or word=='left' or word=='tab_left') and -1 or 1
        if word=='tab_left' or word=='tab_right' then
            switch((tab-1+dir)%#Menu.TABS+1)
        elseif word=='click' then
            local what,i=nil,nil
            if view and view.hovered then what,i=try('view hovered',view.hovered) end
            if what=='tab' and Menu.TABS[i] then switch(i)
            elseif what=='list' and list[i] then
                if li~=i then li,ri,asked=i,1,nil end
                focus='list'
                sound('select')
            elseif what=='row' and usable(i) then
                focus,ri='rows',i
                build()
                if rows[ri] and rows[ri].step then step_row(ri,1) else run_row(ri) end
            end
        elseif focus=='list' and lists then
            if word=='up' or word=='down' then
                local was=li
                li=(li-1+dir)%#list+1
                if li~=was then ri,asked=1,nil; sound('move') end
            elseif word=='right' or word=='select' then
                focus,ri='rows',1
                build()
                sound('move')
            elseif word=='back' then
                sound('back')
                return close('back')
            end
        else
            if word=='up' or word=='down' then move_rows(dir)
            elseif word=='left' or word=='right' then
                if not step_row(ri,dir) and word=='left' and lists then focus='list'; sound('move') end
            elseif word=='select' then
                if rows[ri] and rows[ri].step and not rows[ri].select then step_row(ri,1) else run_row(ri) end
            elseif word=='back' then
                sound('back')
                if lists then focus='list' else return close('back') end
            end
        end
        draw()
    end
    -- Each frame: the view made once the kit is there, the game's input back once due; while open the guards and a
    -- redraw every SLOW s, the status line's end, the item the mouse moved onto every HOVER s.
    function self.tick(now)
        if stopped then return end
        local k=kit()
        if not k then return end
        if not view and o.view and not said.view then
            local ok,v=pcall(o.view,k)
            if ok and v then view=v else said.view=true; log('sp menu: the view was not made: '..tostring(v)) end
        end
        if back_at and now>=back_at then
            back_at=nil
            k.input(false,Menu.GROUP)
        end
        if not open then return end
        if view and view.frame then try('view frame',view.frame,now) end
        local dirty=false
        if now>=slow_at then
            slow_at=now+Menu.SLOW
            local why=guard()
            if why then return close(WHY[why][1]) end
            dirty=true
        end
        if status and now-status.at>=Menu.STATUS then status,dirty=nil,true end
        if view and view.hovered and now>=hover_at then
            hover_at=now+Menu.HOVER
            local what,i=try('view hovered',view.hovered)
            local key=what and what..tostring(i) or nil
            local moved=hover~=false and key~=hover
            hover=key
            if moved and what then
                build()
                if what=='list' and list[i] and (focus~='list' or li~=i) then
                    if li~=i then ri,asked=1,nil end
                    focus,li,dirty='list',i,true
                    sound('move')
                elseif what=='row' and usable(i) and (focus~='rows' or ri~=i) then
                    focus,ri,dirty='rows',i,true
                    sound('move')
                end
            end
        end
        if dirty then draw() end
    end
    return self
end
return Menu
