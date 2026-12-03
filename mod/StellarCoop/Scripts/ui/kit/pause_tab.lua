-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The pause menu's Online and Shop tabs and their pages. SB's pause menu (WB_GameMenu_Master) has 8 tabs; this adds a
-- 9th button (Online) after them and a 10th (Shop, o.shop_word). A Shop button that cannot be made is left out with one
-- line: the Online tab works on. SB's GameMenu logic maps tabs 1 to 8 to its own pages in code, so the Online page and
-- the Shop page are SBO's own widgets in the master (ui/kit/online_page.lua, the Shop page over ui/kit/shop_model.lua).
-- The buttons and their Button_Action take the mouse as SB's last button's do (their visibilities copied): the class
-- binds that Button's OnHovered and OnUnhovered to its Hover and UnHover animations
-- (WB_Common_Tab_Btn's ComponentDelegateBinding), so the hover look plays as on SB's tabs. SB binds each tab's click
-- once, at its GameMenu logic's init (FUN_141d90210, vtable 0x145c266f8 slot 7, calls FUN_141d929b0 -> FUN_141d7f2f0 ->
-- FUN_141d49a00 -> FUN_141d49700: action 3 Bind, event 1 OnClicked on Button_Action at the path
-- WB_Tap_Set/WB_Common_Tabs/<the tab's ESBUILogicType name>, split at '/' and resolved by name in FUN_142535310): ours
-- are made later under other names, so SB's click binding never reaches them. A left click (main/keys.lua's mouse
-- bind) asks each Button's IsHovered. RB on Settings reaches the tabs through the native part (ui/pause_tab.h: RB on
-- the highest enabled tab and LB on the lowest become coop_pad's event 12; the keyboard's keys too, as SB maps them to
-- the same actions; RB on Online and LB on Equipment ask for Shop, LB on Shop for Online). At event 12 (read then only)
-- the native part's coop_pause_asked says which of our tabs the press asked for (9 or 10). A press or a click on our
-- button enters its page: the native part's coop_pause_enter (9) or coop_pause_enter_shop (10) runs the shown page's
-- deactivate (as SB's own tab change does), then writes that tab as the open one. The other SBO page hides first. The
-- page shows. Its button takes SB's focus look; the button of the tab left loses it. While a page shows, the open tab
-- is read each frame (coop_pause_page). SB's previous and next (LB, RB, the arrows), a click on one of SB's tabs and
-- SB's close (the pause key) leave our tab by SB's own code: the page hides as soon as the tab is not its own. A click
-- on our other button enters that page. The native part keeps SB's Back from SB on our tabs, so main/keys.lua and
-- main/input.lua hand Esc, the pad's B and the navigation words to the page shown (nav). Back in its left list runs
-- SB's close (coop_pause_close, what SB's Back runs). A row of the page that needs the game world (the page's 'away',
-- a shop of the Shop page too) runs SB's close, then that row (o.away) once the game is unpaused, with the same
-- give-up and a notice naming the step; a step that raises then is logged with one line, the tab goes on. The
-- page hides at coop off (with SB's close) and when the master is gone. With no page (it did not load or build, or an
-- older DLL without the exports) the tab does what it did before the page: SB's close, then the co-op menu (on its
-- Shop tab for tab 10) once the game is unpaused, as menu_key does; still paused after WAIT s, it gives up with one
-- log line and one notice. A page that turns off while shown hides, closes the pause menu and opens the co-op menu,
-- with one line. A close the native part cannot make at all stops the tab as an error does.
--
-- The button copies its text style from SB's last button. A container rebuilt without it gets it again from the 250 ms
-- loop while the game is paused. A button of ours still in the row, at any place, is never made again or moved. The
-- kept pause menu and button are asked whether they still live before each use from the frame, a click or LB and RB: SB
-- frees them after a close or a rebuilt row, while a cursor left shown still reads as a paused game. A rooted,
-- never-shown master keeps the class in memory, so the hook stays on it. Every engine call runs in pcall on the game
-- thread; the first error stops the tab until the next Lua load with one STOP
-- line. The native part is then asked pausetab off, so RB on Settings wraps to Equipment as in the game. Only UI: no
-- save, trophy or inventory call of its own (SB's close saves only as it does on Back). Its [PT] lines answer what only
-- the game can tell: whether the Button and the button are hovered on a click (both answers each click, until a game
-- test shows the Button's holds), SB's tab one frame after that click, what SB's deactivate left shown (at the entry
-- and LOOK s later).
-- tests/lua/ui/kit/pause_tab_test.lua covers it over fakes.
local U=require('core.unreal')
local Keep=require('core.keep')
local Tab={WAIT=2,LOOK=0.5}
local MASTER='/Game/Art/UI/Widget/GameMenu/WB_GameMenu_Master.WB_GameMenu_Master'
local KEEPER=MASTER..'.StellarCoop_PauseTabKeeper'
local PUBLIC,ROOT_SET=0x1,0x40000000 -- As online/group/region_tabs.lua: RF_Public; EInternalObjectFlags::RootSet.
local STYLE={'TextWidthValue','MinTextMargin','TextColor','TextFont','TextShadowColor'}

-- A class by its asset's path: the keep's (core/keep.lua) when it serves it, else loaded when it is not in memory.
local function class_of(asset)
    if Keep.serves(asset..'_C') then return assert(Keep.get(asset..'_C'),asset..' is not in memory') end
    local class=U.valid(StaticFindObject(asset..'_C'))
    if class then return class end
    pcall(LoadAsset,asset)
    return assert(U.valid(StaticFindObject(asset..'_C')),asset..' is not in this game build')
end

-- o: {log=function(line), ready=function() the game is far enough to load the menu's class, enabled=function() the
-- pause_tab setting, word=function() the tab's word in the menu's language, paused=function() the game is paused,
-- open=function(p) the SBO menu as menu_key opens it, on its Shop tab when p is 'shop', else on its Online tab (p, a
-- Test tools page, is not used), away=function(id) the co-op menu's run of a row that needs the game world, or the
-- shop of a 'shop_' id, notice=function(what) the give-up notice of the step what (a row's id, 'the co-op menu'),
-- ask=function(line) the native ask: ok, why, close=function() SB's close of the pause menu through the native part:
-- true, or false and why with lasting true when no later close can work, page=ui/kit/online_page.lua's or nil,
-- shop=the Shop page (ui/kit/online_page.lua's over ui/kit/shop_model.lua) or nil, enter=function(tab) the native
-- entry of tab 9 or 10: 'entered', 'shown', 'none', 'locked', 'off', or nil and why, tab=function() the open tab: 1
-- to 10, 'other', 'none', 'off', or nil and why, asked=function() the tab the last RB or LB asked for: 9, 10 or nil}.
function Tab.new(o)
    local log=o.log
    local pages={[9]=o.page,[10]=o.shop} -- Our pages by their tab.
    local hooked,failed,stopped=false,false,false
    -- closed_at: the clock of our close; pending: the step that runs once the game is unpaused, {what=, run=}.
    local master,button,closed_at,pending=nil,nil,nil,nil
    local named=nil -- Our button's full name, read when it was made.
    local master_named=nil -- The pause menu's full name, read at its Construct (self.master).
    local shop_button,shop_named,shop_failed=nil,nil,false -- The 10th button, its full name, a make that raised.
    -- The full names of every button of ours, one per pause menu and tab, as keys: 'online' or 'shop'.
    local mine={}
    local asked,refused=nil,nil -- The last ask written (true: on); the last refusal logged.
    -- The tab of the page shown by us (false, 9 or 10); when to log SB's pages again; a click to report at the next
    -- tick; a refused tab look said.
    local showing,look_at,clicked,look_said=false,nil,false,false
    local sound=o.sound or function() end -- The kit's sounds by name.
    local over,over_at=false,0 -- Our tab the mouse was on at the last look (false: none); when to look again.
    Keep.want({MASTER..'_C'})
    local function fail(e)
        failed=true
        log('STOP: '..tostring(e)..'; the pause menu keeps its 8 tabs until the mod reloads')
    end
    -- A tab button with word, styled from style (SB's 8th button). No half-made button stays.
    local function make(tabs,row,style,word)
        local made=assert(U.valid(tabs:CreateDynamicChildUserWidget(tabs.TabButtonClass,row)),'no tab button')
        local ok,e=pcall(function()
            for _,k in ipairs(STYLE) do made[k]=style[k] end
            made.TextValue=FText(word)
            assert(U.valid(made.TextBlock),'the tab button has no TextBlock'):SetText(FText(word))
            made:RefreshDesign()
            -- Ours takes the mouse as SB's buttons do: the button and its Button_Action as SB's last one has them.
            made:SetVisibility(style:GetVisibility())
            local sb=assert(U.valid(style.Button_Action),"SB's last tab button has no Button_Action")
            assert(U.valid(made.Button_Action),'the tab button has no Button_Action'):SetVisibility(sb:GetVisibility())
        end)
        if not ok then
            pcall(row.RemoveChild,row,made)
            error(e,0)
        end
        return made,U.text(made:GetFullName())
    end
    -- Ours once per pause menu, at the end of its tab row: the Online tab, then the Shop tab. Ours are looked for in
    -- the whole row by the full names of all the buttons we made: one found anywhere is kept where it is. Another mod's
    -- button after ours changes nothing, nor does an older pause menu built again. On 30 November 2026 an "ours must
    -- be last" rule here and one in SB Mod Menu made one more Online button a round. The style comes from SB's 8th
    -- button. A Shop button that cannot be made: one line, no other try until the mod reloads; the Online tab stays.
    local function add()
        local tabs=assert(U.valid(master.WB_Tap_Set),'the pause menu has no WB_Tap_Set')
        tabs=assert(U.valid(tabs.WB_Common_Tabs),'WB_Tap_Set has no WB_Common_Tabs')
        local row=assert(U.valid(tabs.TabButtonContainer),'the tabs have no TabButtonContainer')
        local n=row:GetChildrenCount()
        assert(n>0,'the tab row is empty')
        local has={}
        for i=0,n-1 do
            local c=U.valid(row:GetChildAt(i))
            local name=c and U.text(c:GetFullName())
            local which=name and mine[name]
            if which=='online' then button,named=c,name elseif which=='shop' then shop_button,shop_named=c,name end
            if which then has[which]=true end
        end
        local shop=o.shop_word and not shop_failed and not has.shop
        if has.online and not shop then return end
        local last=assert(U.valid(row:GetChildAt(math.min(n,8)-1)),"the tab row has no SB's last button")
        if not has.online then
            button,named=make(tabs,row,last,o.word())
            mine[named]='online'
        end
        if not shop then return end
        local ok,b,name=pcall(function() return make(tabs,row,last,o.shop_word()) end)
        if ok then shop_button,shop_named=b,name; mine[name]='shop'; return end
        shop_button,shop_failed=nil,true
        log('pause tab: no Shop tab until the mod reloads: '..U.why(b))
    end
    -- Our button while SB still has it and its pause menu, else nil with the kept one dropped. SB frees both after
    -- a close and frees the buttons when it rebuilds the tab row. A call on a freed widget crashed the game inside
    -- UE4SS, where no pcall reaches (25 November 2026). The kept objects themselves are asked, the button with its
    -- name as ui/kit/kit.lua's alive does: a child read off a freed button would read as valid.
    local function ours(b,name)
        local w=U.valid(master) and U.valid(b)
        if w and U.text(w:GetFullName())==name then return w end
    end
    -- Our Online button if it lives, else nil with it dropped.
    local function online()
        local b=ours(button,named)
        if not b then button=nil end
        return b
    end
    -- Our button of tab (9 or 10) if it lives, else nil (a dead Shop button dropped).
    local function mine(tab)
        if tab==9 then return online() end
        local b=ours(shop_button,shop_named)
        if not b then shop_button=nil end
        return b
    end
    -- Whether the mouse is over our button of tab: its Button_Action's IsHovered; a refused read is no.
    local function hovered(tab)
        local b=mine(tab)
        local ok,on=pcall(function() return b.Button_Action:IsHovered()==true end)
        return b~=nil and ok and on
    end
    -- Both pages forgotten (the master went).
    local function forget()
        for _,p in pairs(pages) do p.forget() end
    end
    local function on_construct(ctx)
        if failed or stopped or not o.enabled() then return end
        local ok,e=pcall(function()
            local m=assert(U.valid(ctx),'Construct gave no pause menu')
            if showing and not (master and U.valid(master) and U.address(master)==U.address(m)) then
                showing=false
                forget()
                log('online page hidden: the pause menu was made again')
            end
            master,master_named=m,U.text(m:GetFullName())
            add()
        end)
        if not ok then fail(e) end
    end
    local function install()
        local class=class_of(MASTER)
        if not U.valid(StaticFindObject(KEEPER)) then
            assert(U.valid(StaticConstructObject(class,class:GetOuter(),FName('StellarCoop_PauseTabKeeper',1),PUBLIC,
                ROOT_SET)),'no keeper')
        end
        RegisterHook(MASTER..'_C:Construct',on_construct)
        log('hook on: WB_GameMenu_Master_C:Construct')
    end
    -- SB's focus look on a tab button: FocusTabButton or DefocusTabButton; a refusal logged once a Lua load.
    local function tab_look(b,focus)
        local ok,why=pcall(function()
            b=assert(U.valid(b),'no tab button')
            if focus then b:FocusTabButton() else b:DefocusTabButton() end
        end)
        if not ok and not look_said then
            look_said=true
            log('online page: tab looks refused: '..U.why(why))
        end
    end
    -- SB's button of tab t (1 to 8): the row's button t - 1, only while the row holds that many before ours; nil for 9
    -- and 10 (ours: mine).
    local function sb_button(t)
        if type(t)~='number' or t<1 or t>8 then return nil end
        local ok,b=pcall(function()
            local row=master.WB_Tap_Set.WB_Common_Tabs.TabButtonContainer
            if t>row:GetChildrenCount()-1 then return nil end
            local x=U.valid(row:GetChildAt(t-1))
            for _,b in ipairs({button or false,shop_button or false}) do
                if b and x and U.address(x)==U.address(b) then return nil end
            end
            return x
        end)
        return ok and b or nil
    end
    -- The page shown hidden by us, its button's focus look off, with why in a line.
    local function hide(why)
        local tab=showing
        showing=false
        pages[tab].show(false)
        local b=mine(tab)
        if b then tab_look(b,false) end
        if why then log('online page hidden: '..why) end
    end
    -- The pause menu closed through SB's own close (the page hidden first); step (what: its name in the log) runs from
    -- tick once the game runs again.
    local function close(now,what,step)
        if showing then hide() end
        local shown=U.valid(master)
        master=nil
        if not shown then return log('pause tab: the pause menu was gone; nothing closed') end
        local ok,why,lasting=o.close()
        if lasting then return fail(why) end
        if not ok then return log('pause tab: nothing closed: '..tostring(why)) end
        if step then closed_at,pending=now,{what=what,run=step} end
    end
    -- SB's close, then the co-op menu (on module page p when given).
    local function to_menu(now,p) close(now,'the co-op menu',function() o.open(p) end) end
    -- The page's answer to a press: 'open_menu' (a module page) or 'away' (a row's id) close the pause menu, then open
    -- the co-op menu or run that row; 'close' closes it only.
    local function answer(now,a,b)
        if a=='open_menu' then to_menu(now,b)
        elseif a=='away' then close(now,b,function() o.away(b) end)
        elseif a=='close' then close(now) end
    end
    -- A page that turned off while shown: the pause menu closed and the co-op menu opened (on its Shop tab for the Shop
    -- page), as before the page.
    local function fault(now)
        log('online page: off while shown; the pause menu closes and the co-op menu opens as before')
        local tab=showing
        showing=false
        local b=mine(tab)
        if b then tab_look(b,false) end
        to_menu(now,tab==10 and 'shop' or nil)
    end
    -- The page of tab (9 or 10) entered from SB's tab now (RB or a click: by), or the path before the page when it
    -- cannot be. Once entered, the other SBO page hides first; an entry refused leaves it shown.
    local function enter(now,by,tab)
        local page,menu_tab=pages[tab],tab==10 and 'shop' or nil
        if not (page and not page.off() and o.enter and o.tab) then return to_menu(now,menu_tab) end
        local from=o.tab()
        if not page.build(master) then return to_menu(now,menu_tab) end -- The page logged why it is off.
        local answer,why=o.enter(tab)
        if answer=='entered' or answer=='shown' and not page.shown() then
            local hid=showing~=tab and showing -- The other SBO page, hidden here with its focus look.
            if hid then hide() end
            page.show(true)
            showing=tab
            if page.off() then return fault(now) end
            local b=mine(tab)
            if b then tab_look(b,true) end
            local left=from~=hid and ((from==9 or from==10) and mine(from) or sb_button(from))
            if left then tab_look(left,false) end
            log((tab==10 and 'shop' or 'online')..' page shown (from tab '..tostring(from)..', by '..by..')')
            -- shortcut: ui_move, the list items' sound; the cue SB's own tab row plays is native and not read yet.
            sound('wheel_move')
            log("online page: SB's pages after the deactivate: "..page.visibility())
            look_at=now+Tab.LOOK
        elseif answer=='locked' then log("online page: SB's tab lock is on; nothing changed")
        elseif answer=='none' then log('online page: the game has no pause menu open')
        elseif answer~='shown' then
            -- No promise here: with the native part off, the close below is refused too and the tab stops.
            log('online page: not entered ('..tostring(answer or why)..')')
            to_menu(now,menu_tab)
        end
    end
    local self={}
    -- Whether a left click may be ours: a pause menu got our button. No engine call: the key thread reads it.
    function self.armed() return master~=nil and button~=nil and not failed and not stopped and o.enabled() end
    -- The live pause menu (WB_GameMenu_Master) kept since its Construct, or nil: asked as ours() asks our button, the
    -- kept object first, then its full name (another widget may sit at a freed one's address). closet/equip reads it.
    function self.master()
        local w=U.valid(master)
        if w and U.text(w:GetFullName())==master_named then return w end
    end
    -- Whether the page shows (the keys and the pad go to nav then). No engine call: the key thread reads it.
    function self.page_shown()
        return (pages[9]~=nil and pages[9].shown()) or (pages[10]~=nil and pages[10].shown())
    end
    -- Each frame: the hook once a Lua load, as soon as the game is far enough and the keep settled; the tab one frame
    -- after a click; while a page shows, the open tab, hidden when it is not its own or the pause menu is gone, else
    -- the page's mouse look; then, after a close, its step (the co-op menu, a row of the page) once the game is
    -- unpaused, in pcall with one line when it raises, or the give-up after WAIT s.
    function self.tick(now)
        if not hooked and not stopped and o.ready() and (not Keep.wanted(MASTER..'_C') or Keep.ready()) then
            hooked=true
            local ok,e=pcall(install)
            if not ok then fail(e) end
        end
        -- The mouse onto our tab: a hover sound once as it arrives, since SB's own tabs sound under the mouse and ours
        -- plays none. A refused read is only no sound.
        -- shortcut: the kit's move cue (UI_Common_Hover_Cue); SB's own tab hover cue is native and not read yet.
        -- While a page shows, only our other button sounds: the shown tab's own button is the focused one.
        if now>=over_at and self.armed() and o.paused() then
            over_at=now -- Each frame: SB's own tabs answer the mouse at once.
            local on=showing~=9 and hovered(9) and 9 or showing~=10 and hovered(10) and 10
            if on and on~=over then sound('move') end
            over=on
        end
        if clicked then
            clicked=false
            local t,why=o.tab()
            local now_tab=t=='none' and 'is closed' or 'shows tab '..tostring(t or why)
            log("click: one frame later SB's pause menu "..now_tab)
        end
        if showing then
            local page=pages[showing]
            if page.off() then fault(now)
            elseif not U.valid(master) then
                showing,master=false,nil
                forget()
                log('online page hidden: the pause menu is gone')
            else
                local t,why=o.tab()
                if t~=showing then
                    hide(type(t)=='number' and 'SB shows tab '..t or t=='none' and 'the pause menu closed'
                        or 'the native part answers '..tostring(t or why))
                else
                    if look_at and now>=look_at then
                        look_at=nil
                        log("online page: SB's pages "..Tab.LOOK..' s after the deactivate: '..page.visibility())
                    end
                    page.tick(now) -- The item the mouse moved onto takes the focus look.
                    if page.off() then fault(now) end
                end
            end
        end
        if not closed_at then return end
        if not o.paused() then
            local step=pending
            closed_at,pending=nil,nil
            local ok,why=pcall(step.run)
            if not ok then log('pause tab: '..step.what..' failed: '..U.why(why)) end
            return
        end
        if now-closed_at<Tab.WAIT then return end
        local what=pending.what
        closed_at,pending=nil,nil
        log("pause tab: the game stayed paused for 2 s; the pause menu is the player's")
        o.notice(what)
    end
    -- Every 250 ms: the native part asked on or off whenever that changes (a refused ask again at the next pass, logged
    -- once), then ours back after SB's buttons if a rebuild dropped it while the game is paused.
    function self.slow()
        if stopped then return end
        local want=o.enabled() and not failed
        if want~=asked then
            local line=want and 'pausetab on' or 'pausetab off'
            local ok,why=o.ask(line)
            if ok then
                asked,refused=want,nil
            else
                local text='pause tab: '..line..' not asked: '..tostring(why)
                if text~=refused then refused=text; log(text) end
            end
        end
        if not (want and master and o.paused()) then return end
        local ok,e=pcall(function()
            master=U.valid(master)
            if master then add() end
        end)
        if not ok then fail(e) end
    end
    -- RB or LB at an end of the tab row (coop_pad's event 12): the page of the tab it asked for (coop_pause_asked, read
    -- here only; 9 when it gives none) entered while that tab's button lives, the Online page for a Shop tab with no
    -- button (one line, nothing more while the Online page shows). With the tab on, no button made (no
    -- Construct seen yet) and no close waiting, one line each time: the native part took the press.
    function self.event(now)
        if self.armed() and online() then
            local tab=o.asked and o.asked()==10 and 10 or 9
            if mine(tab) then return enter(now,'LB or RB',tab) end
            -- No Shop button (its make failed, or the menu freed it): the Online page, unless it already shows.
            if showing~=9 then
                log('pause tab: LB or RB asked for the Shop tab with no Shop tab shown; the Online page entered')
                return enter(now,'LB or RB',9)
            end
            return log('pause tab: LB or RB asked for the Shop tab with no Shop tab shown; nothing opened')
        end
        if not (failed or stopped or closed_at) and o.enabled() then
            log('pause tab: LB or RB at an end of the tab row with no Online tab shown; nothing opened')
        end
    end
    -- A left click while armed and paused: over our other button, that page entered; else the page's while it shows
    -- (its answer: Open the co-op menu or a row that needs the game world runs after SB's close; the Online tab written
    -- off closes the pause menu), else the page entered when the mouse is over one of our Button_Actions. The Online
    -- Button_Action's IsHovered and the button's, logged each click.
    function self.click(now)
        if not self.armed() or not o.paused() then return end
        if showing then
            local other=showing==9 and 10 or 9
            if hovered(other) then
                log('click: '..(other==10 and 'Shop' or 'Online')..' tab hovered')
                clicked=o.tab~=nil
                return enter(now,'a click',other)
            end
            local page=pages[showing]
            local a,b=page.click(now)
            if page.off() then return fault(now) end
            return answer(now,a,b)
        end
        local b=online()
        if not b then return end
        local ok,over=pcall(function()
            return assert(U.valid(b.Button_Action),'the tab button lost its Button_Action'):IsHovered()==true
        end)
        if not ok then return fail(over) end
        -- shortcut: both answers each click while unproven; the Button's alone once a game test shows it holds. The
        -- tab button's own answer is only for the log: a refusal there never stops the tab.
        local asked,widget=pcall(function() return b:IsHovered()==true end)
        local function yes(b) return b and 'yes' or 'no' end
        log('click: Online tab hovered: Button_Action '..yes(over)..', tab button '
            ..(asked and yes(widget) or 'refused'))
        local tab=over and 9 or hovered(10) and 10
        if not tab then return end
        if tab==10 then log('click: Shop tab hovered') end
        clicked=o.tab~=nil
        enter(now,'a click',tab)
    end
    -- A navigation word on the game thread while the page shows ('up', 'down', 'left', 'right', 'select', 'back'), at
    -- now: Open the co-op menu closes the pause menu and opens the co-op menu, a row that needs the game world closes
    -- it and runs that row; back in the list and the Online tab written off on the page close the pause menu.
    function self.nav(word,now)
        if not showing then return end
        local page=pages[showing]
        local a,b=page.nav(word,now)
        if page.off() then return fault(now) end
        answer(now,a,b)
    end
    -- A key pressed (main/keys.lua's F-keys, keybind.text's name) while the page shows: true when one of its key rows
    -- waited for it. A page that turned off doing it takes the fault path.
    function self.capture(name,now)
        if not showing then return false end
        local page=pages[showing]
        local took=page.capture(name)
        if page.off() then
            fault(now)
            return true
        end
        return took
    end
    -- coop off: the page hidden with SB's close, as Back; no more buttons. The native part puts its slot back.
    function self.stop()
        if showing then
            hide('coop off')
            local ok,why=o.close()
            if not ok then log('pause tab: nothing closed: '..tostring(why)) end
        end
        stopped=true
    end
    return self
end
return Tab
