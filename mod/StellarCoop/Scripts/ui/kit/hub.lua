-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The line_hint group and slow's world flag, booth hint and late input give-back copied from ui/kit/menu.lua.
-- The SBO menu's frame controller: ui/kit/hub_model.lua lists the tabs, ui/kit/hub_view.lua draws the strip, each tab
-- (the TAB CONTRACT) draws its own rows. It opens in a world only: never with the kit off, while a map loads, while the
-- game is paused or shows a menu, in photo mode, during a cutscene, in combat or while another SBO screen holds the
-- input. open(id, p, pick) and toggle(id, p, pick) answer true alone, or false, why in English, the same in the
-- player's words and in English. p and pick go to that tab's enter when it is the tab opened: a module's page and the
-- row to land on (ui/kit/hub_help.lua). An id a listed tab has wins; else Online near a camp phone booth, else the
-- last tab, else the first. A switch or a close asks the tab to leave (tab.leave(done, forced)) and waits for done;
-- meanwhile every word goes to the tab. The world gone, the kit off or rebuilt, the game paused, photo mode, a cutscene
-- or combat (read once a second) close it forced: the tab reverts at once. The kit off at the open or at a word closes
-- it the same way. The game's input comes back 150 ms after a close.
local HubModel=require('ui.kit.hub_model')
local HubView=require('ui.kit.hub_view')
local T=require('ui.text')
local Hub={}
Hub.BACK=0.15 -- Seconds before the game's input comes back after a close.
Hub.COMBAT=1 -- Seconds between two combat reads while open.
Hub.HINT_W,Hub.HINT_Y=700,1830 -- The booth hint's width and top, in the kit's 3840 by 2160 units.
local GROUP,BODY,WHO=HubView.GROUP,HubView.BODY,'sbo_menu'
local WHY={off='the SBO menu is off (the UI stopped, see the log): use the coop commands',
    world='the SBO menu opens in the game world only',
    paused='the SBO menu does not open while the game is paused or shows a menu',
    combat='the SBO menu does not open in combat',cutscene='the SBO menu does not open during a cutscene',
    photo='the SBO menu does not open in photo mode',
    busy='the SBO menu does not open while another SBO screen holds the input',
    empty='the SBO menu has no tab to show'}
local HUB={combat=true,cutscene=true,photo=true,busy=true,empty=true} -- Words of words.hub.refused, not words.refused.

-- o: {kit, words=function() -> ui/text words, settings (main.lua's), theme, actions (set, reset, act, away, bind),
-- tabs=function() -> the tabs, combat, cutscene, photo, loading, booth=function() -> booth.near's {id, class, d}
-- or nil, log}.
function Hub.new(o)
    local kit=o.kit
    -- The booth hint, at the bottom centre: '<menu key>  Co-op line' in the item style, on a pad too: no pad route
    -- opens the booth line.
    kit.add('line_hint',{x=(3840-Hub.HINT_W)/2,y=Hub.HINT_Y,w=Hub.HINT_W,h=90,pivot={X=0.5,Y=0.5}},function(b)
        b.panel(0,0,Hub.HINT_W,90)
        return {text=b.text(Hub.HINT_W/2,45,'','item',nil,{X=0.5,Y=0.5})}
    end)
    local v=HubView.new{kit=kit,log=o.log,theme=o.theme}
    local model=HubModel.new()
    -- list: the listed tabs ({id, tab, label}); cur: the active one; pending: the leave waiting for done.
    local menu,open,world,list,cur,pending,back_at,last_tick={},false,false,{},nil,nil,nil,nil
    local combat_at,in_combat=-math.huge,false
    local function refuse(key)
        local function word(w) return HUB[key] and w.hub.refused[key] or w.refused[key] end
        return false,WHY[key],word(o.words()),word(T.en)
    end
    local function draw()
        if not open then return end
        local words=o.words()
        local h=cur.tab.hints()
        local labels={}
        for i,e in ipairs(list) do labels[i]=e.label end
        -- SB's hint widget's resource actions, as ui/kit/menu.lua: move, select, back.
        v.draw{labels=labels,active=model.pick(list,cur.id),title=words.title,hints=h or {
            {words.hint.move,'UI_DPad_Up','UI_DPad_Down'},{words.hint.select,'Positive'},{words.hint.back,'Negative'}}}
        kit.show(BODY,not (h and #h==0))
        cur.tab.draw()
    end
    local function enter(e,p,pick)
        cur,model.last=e,e.id
        e.tab.enter(p,pick) -- A refusal is the tab's to show (M2).
        draw()
    end
    -- The tab to open on: id when listed, else Online near a booth, else the last tab, else the first.
    local function target(id)
        local booth=o.booth()
        local i=type(id)=='string' and model.pick(list,id)
        i=i or booth and model.pick(list,'online') or model.last and model.pick(list,model.last) or 1
        local e=list[i]
        if e.id=='online' and booth then
            o.log(string.format('line: booth %s (%s) at %.1f m',booth.id,booth.class,booth.d))
        end
        return e
    end
    local function finish()
        pending,open=nil,false
        cur.tab.drop()
        v.drop_all()
        kit.show(GROUP,false,os.clock())
        kit.show(BODY,false)
        kit.sound('close')
        back_at=os.clock()+Hub.BACK
    end
    -- The active tab asked to leave, then after() once it allows. Forced: it reverts at once, the frame never waits.
    local function leave(after,forced)
        if forced then
            pending=nil
            cur.tab.leave(function() end,true)
            return after()
        end
        local p={}
        pending=p
        cur.tab.leave(function(ok)
            if pending~=p then return end -- Stale: the frame closed or moved on.
            pending=nil
            if ok then after() end
        end,false)
    end
    local function switch(e)
        if e.id==cur.id then return draw() end
        leave(function() cur.tab.drop(); enter(e) end)
    end
    function menu.open(id,p,pick)
        if open then
            if not pending then switch(target(id)) end
            return true
        end
        if kit.off() then return refuse('off') end
        if not (world and kit.ready()) or o.loading() then return refuse('world') end
        if kit.paused() then return refuse('paused') end
        if o.photo() then return refuse('photo') end
        if o.cutscene() then return refuse('cutscene') end
        if o.combat() then return refuse('combat') end
        if kit.holding() and not kit.holding(WHO) then return refuse('busy') end
        combat_at,in_combat=os.clock(),false
        list=model.list(o.tabs(),o.words())
        if #list==0 then return refuse('empty') end -- HubModel.step divides by #list.
        local e=target(id)
        open,back_at,pending=true,nil,nil
        kit.show(GROUP,true,os.clock())
        kit.input(true,WHO,true)
        if kit.off() then -- It turned off as it took the input: the menu would be open unseen.
            cur=e
            finish()
            return refuse('off')
        end
        kit.show('line_hint',false)
        kit.sound('open')
        if e.id==id then enter(e,p,pick) else enter(e) end -- A page and row for the tab asked only.
        return true
    end
    function menu.close()
        if open and not pending then leave(finish) end
    end
    function menu.toggle(id,p,pick)
        if not open then return menu.open(id,p,pick) end
        menu.close()
        return true
    end
    function menu.is_open() return open end
    function menu.tab() return open and cur.id or nil end
    function menu.capturing()
        return open and cur.tab.capturing~=nil and cur.tab.capturing()==true
    end
    function menu.capture(name)
        if not menu.capturing() then return false end
        local taken=cur.tab.capture~=nil and cur.tab.capture(name)==true
        draw()
        return taken
    end
    -- A word: tab_left and tab_right switch, a click on a strip tab switches to it; the rest goes to the tab, whose
    -- 'close' closes. While a leave waits or the tab captures a key, every word goes to the tab.
    function menu.nav(word)
        if not open then return end
        if kit.off() then return leave(finish,true) end -- Unseen: no word reaches the tab.
        if not (pending or menu.capturing()) then
            if word=='tab_left' or word=='tab_right' then
                local i=model.pick(list,cur.id) or 1
                return switch(list[model.step(list,i,word=='tab_left' and -1 or 1)])
            end
            local hit=word=='click' and v.tab_hovered()
            if hit and list[hit] then return switch(list[hit]) end
        end
        if cur.tab.nav(word)=='close' and not pending then return menu.close() end
        draw()
    end
    -- Each 250 ms: whether our HUD may show (a world, not our photo mode); at: the booth within reach, or a hall seat's
    -- {word='sit'|'stand'} or a module's spot's {say=function(words)}, whose hint shows while the menu is closed, the
    -- kit on and the game not paused.
    function menu.slow(shown,at)
        world=shown==true
        local hint=world and at~=nil and not open and not kit.off() and not kit.paused()
        kit.show('line_hint',hint)
        local h=hint and kit.view('line_hint')
        if h then
            local w=o.words()
            local word=at.say and at.say(w) or at.word and w[at.word] or w.line.prompt
            -- The hint is menu_key's name, on a pad too: no pad route opens the booth line. A hall seat's hint is
            -- menu_key's as well: menu_key (View held on a pad) sits. A module's spot's too: menu_key (View held) opens
            -- its page.
            local key=o.settings.menu_key.name
            h.text.set(key..'  '..word)
        end
        if open then
            local now=os.clock()
            if now>=combat_at+Hub.COMBAT then combat_at,in_combat=now,o.combat() and true or false end
            if not world or kit.off() or not kit.ready() or kit.paused() or o.photo() or o.cutscene() or in_combat
                or not v.alive() then
                return leave(finish,true)
            end
            list=model.list(o.tabs(),o.words())
            if not model.pick(list,cur.id) then -- Its module stopped: dropped without a leave.
                if #list==0 then return finish() end
                pending=nil
                cur.tab.drop()
                return enter(list[1])
            end
        end
        if not (open or back_at) then kit.input(false,WHO) end
        draw()
    end
    -- Each frame: the game's input back once due, then every listed tab's tick.
    function menu.tick(now)
        if back_at and now>=back_at then
            back_at=nil
            kit.input(false,WHO)
        end
        local dt=last_tick and now-last_tick or 0
        last_tick=now
        for _,e in ipairs(list) do e.tab.tick(dt) end
    end
    -- coop off: closed forced (kit.stop gives the game its input back), the hint hidden.
    function menu.stop()
        if open then leave(finish,true) end
        back_at=nil
        kit.show('line_hint',false)
    end
    for _,k in ipairs({'set','reset','act','away','bind'}) do
        menu[k]=function(...) return o.actions[k](...) end
    end
    return menu
end
return Hub
