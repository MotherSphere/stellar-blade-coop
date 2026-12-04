-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The pause menu's Online tab (ui/kit/pause_tab.lua) over fakes. Covered: nothing before the game is ready; the class
-- loaded, the keeper made and the Construct hook registered once; a Construct adds one button after SB's 8 with the
-- word, SB's last button's style, RefreshDesign, the visibilities of SB's last button and of its Button_Action; a
-- button without Button_Action stops the tab and leaves no half-made button; a second Construct adds none; a row
-- rebuilt to SB's 8 gets it again at the next slow while paused. With no page: a click over the Button (its IsHovered,
-- not the button's; the cached geometry is never read) closes the pause menu once through the native part's close (SB's
-- own, never the widget's CloseSelf), one elsewhere or with no pause menu does nothing; RB closes it, the co-op menu
-- opens at the first tick after the unpause, or after 2 s still paused a give-up line and notice; a close refused for
-- now logs one line and waits for nothing, one that can never work stops the tab with one STOP line and asks pausetab
-- off; pause_tab off makes nothing and asks pausetab off; the asks: once a change, a refused one again at the next slow
-- and logged once; a pause menu of another shape stops the tab with one STOP line and asks pausetab off; coop off stops
-- it. With a page: RB and a hovered click read the tab, build the page, enter, show it, focus our button and defocus
-- SB's button of the tab left, with the shown line and SB's pages now and 0.5 s later; each click logs both hovers in
-- one line and SB's tab one frame later; on tab 9 the page's mouse look runs each frame (a page off there takes the
-- fault path); the page hides when SB shows another tab or the menu closed; it forgets the master when that is gone;
-- Open the co-op menu closes then opens the co-op menu, back in the list closes only; the entry's locked and none
-- change nothing with one line each, off or a page that does not build take the path before the page; a page that turns
-- off while shown closes and opens the co-op menu; coop off hides it with SB's close. The page's nav and click get the
-- clock; their 'close' (the Online tab written off on the page) closes the pause menu with no co-op menu. An F-key goes
-- to the page's capture only while the page shows. Their 'away' and a row's id close the pause menu, then run that row
-- once unpaused (o.away), or give up after 2 s; a run that raises is one line.
-- A freed pause menu or button (the crash of 25 November 2026): no read of it from the frame's hover look, a click or
-- LB and RB; a rebuilt row gets ours again; another widget at the kept button's address is not asked.
-- Another mod's button after ours: ours is found by its name, never made again or moved. A new pause menu whose row
-- ends with another mod's button gets ours once, after it, with SB's 8th button's style.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local MASTER='/Game/Art/UI/Widget/GameMenu/WB_GameMenu_Master.WB_GameMenu_Master'
local MASTER_KEEPER=MASTER..'.StellarCoop_PauseTabKeeper'
local addresses=0
local function object(fields)
    fields=fields or {}
    addresses=addresses+8
    local address=addresses
    fields.type=function() return 'UObject' end
    fields.IsValid=function() return true end
    fields.GetAddress=function() return address end
    fields.GetFullName=fields.GetFullName or function() return 'Widget '..address end
    return fields
end
-- SB freed this widget: it reads invalid. Any other read of it counts in touched: in the game such a read crashes
-- inside UE4SS, where no pcall reaches.
local touched=0
local function free(o)
    local kept={}
    for k,v in pairs(o) do kept[k]=v end
    for k in pairs(kept) do o[k]=nil end
    setmetatable(o,{__index=function(_,k)
        if k=='type' or k=='GetAddress' then return kept[k] end
        if k=='IsValid' then return function() return false end end
        touched=touched+1
        return kept[k]
    end})
end
local missing=setmetatable({},{__index=function(_,k)
    if k=='type' then return function() return 'UObject' end end
    if k=='IsValid' then return function() return false end end
end})
local logs,hooks,objects,loaded,constructed
-- hovered: our Button_Action's IsHovered; shop_hovered: the Shop button's; widget_hovered: our button's own (the user
-- widget's).
local hovered,shop_hovered,widget_hovered,ask_refusal
local function reset()
    logs,hooks,objects,loaded,constructed={},{},{},{},{}
    hovered,shop_hovered,widget_hovered,ask_refusal=false,false,false,nil
end
reset()
StaticFindObject=function(path) return objects[path] or missing end
LoadAsset=function(path)
    loaded[#loaded+1]=path
    objects[path..'_C']=object({GetOuter=function() return object() end})
end
StaticConstructObject=function(class,outer,name,flags,internal)
    constructed[#constructed+1]={class=class,outer=outer,name=name,flags=flags,internal=internal}
    objects[MASTER_KEEPER]=object()
    return objects[MASTER_KEEPER]
end
FName=function(s) return s end
FText=function(s) return s end
RegisterHook=function(path,f) hooks[#hooks+1]={path=path,f=f} end
local Tab=require('ui.kit.pause_tab')

-- SB's focus look on a tab button, counted.
local function looks(fields)
    fields.focus,fields.defocus=0,0
    fields.FocusTabButton=function(self) self.focus=self.focus+1 end
    fields.DefocusTabButton=function(self) self.defocus=self.defocus+1 end
    return fields
end
-- A pause menu whose tab row holds SB's 8 buttons, each with the five style fields, SelfHitTestInvisible with a
-- Visible Button_Action; no_action: ours has no Button_Action.
local function menu(no_tap_set,no_action)
    local buttons,class={},object()
    local function button(i)
        return object(looks({TextWidthValue=200+i,MinTextMargin=10+i,TextColor='color'..i,TextFont='font'..i,
            TextShadowColor='shadow'..i,GetVisibility=function() return 4 end,
            Button_Action=object({GetVisibility=function() return 0 end})}))
    end
    for i=1,8 do buttons[i]=button(i) end
    local row=object({
        GetChildrenCount=function() return #buttons end,
        GetChildAt=function(_,i) return buttons[i+1] end,
        RemoveChild=function(_,c)
            for i,x in ipairs(buttons) do if x==c then table.remove(buttons,i); return true end end
        end,
    })
    local tabs=object({TabButtonClass=class,TabButtonContainer=row,
        CreateDynamicChildUserWidget=function(_,c,panel)
            assert(c==class and panel==row)
            local k=#buttons+1 -- 9: the Online button, 10: the Shop button.
            local made=object(looks({refreshed=0,
                TextBlock=object({SetText=function(self,t) self.text=t end}),
                Button_Action=not no_action and object({SetVisibility=function(self,v) self.visibility=v end,
                    GetVisibility=function(self) return self.visibility end,
                    IsHovered=function() if k==10 then return shop_hovered end return hovered end}) or nil,
                RefreshDesign=function(self) self.refreshed=self.refreshed+1 end,
                SetVisibility=function(self,v) self.visibility=v end,GetVisibility=function(self) return self.visibility end,
                IsHovered=function() if widget_hovered=='raise' then error('refused') end return widget_hovered end,
                GetCachedGeometry=function() error('the cached geometry was read') end}))
            buttons[#buttons+1]=made
            return made
        end})
    -- CloseSelf counted: it skips SB's own close (its menu-close save, the shown tab's deactivate), so never called.
    local m=object({closes=0,CloseSelf=function(self) self.closes=self.closes+1 end})
    if not no_tap_set then m.WB_Tap_Set=object({WB_Common_Tabs=tabs}) end
    return m,buttons
end

local function new(page,shop)
    -- closes: the native closes asked; answer: what the next ones return (closed by default). enters, tabs: the native
    -- entry's and tab read's calls; entry, now: what they answer.
    local s={opens=0,notices=0,asks={},paused=true,enabled=true,ready=true,closes=0,answer={true},enters=0,tabs=0,
        entry='entered',now=8}
    -- aways: the ids o.away ran; away_raise: it raises that; entered: the tabs the native entry got; asked: what the
    -- last RB or LB asked for (nil: none read); shop_raise: the Shop word raises that.
    s.sounds,s.aways,s.entered={},{},{}
    s.tab=Tab.new({log=function(line) logs[#logs+1]=line end,ready=function() return s.ready end,page=page,shop=shop,
        sound=function(name) s.sounds[#s.sounds+1]=name end,
        enter=page and function(tab) s.enters=s.enters+1; s.entered[#s.entered+1]=tab; return s.entry end or nil,
        tab=page and function() s.tabs=s.tabs+1; return s.now end or nil,
        enabled=function() return s.enabled end,word=function() return 'Online' end,
        shop_word=function() if s.shop_raise then error(s.shop_raise) end return 'Shop' end,
        asked=function() return s.asked end,
        paused=function() return s.paused end,open=function(p) s.opens,s.opened=s.opens+1,p end,
        away=function(id) s.aways[#s.aways+1]=id; if s.away_raise then error(s.away_raise) end end,
        notice=function(what) s.notices,s.noticed=s.notices+1,what end,
        ask=function(line)
            s.asks[#s.asks+1]=line
            if ask_refusal then return false,ask_refusal end
            return true,'asked the native part: '..line
        end,
        close=function() s.closes=s.closes+1; return table.unpack(s.answer) end})
    return s
end
local function construct(m) for _,h in ipairs(hooks) do if h.path==MASTER..'_C:Construct' then h.f(m) end end end
local function logged(text) for _,l in ipairs(logs) do if l:find(text,1,true) then return true end end end

-- Not ready: no hook, no keeper, no load. Ready: the class loaded, one keeper, the Construct hook, once.
reset()
local s=new()
s.ready=false
s.tab.tick(0)
assert(#hooks==0 and #constructed==0 and #loaded==0,'Not ready: nothing')
s.ready=true
s.tab.tick(0); s.tab.tick(0)
assert(#loaded==1 and loaded[1]==MASTER and #constructed==1 and constructed[1].internal==0x40000000
    and constructed[1].name=='StellarCoop_PauseTabKeeper','The class loaded and kept once')
assert(#hooks==1 and hooks[1].path==MASTER..'_C:Construct' and #logs==1 and logs[1]:find('hook on',1,true),
    'One Construct hook')

-- A Construct: our button after SB's 8, with the word, SB's last button's style and visibilities, refreshed.
local m,buttons=menu()
construct(m)
local ours=buttons[9]
assert(#buttons==10 and ours.TextValue=='Online' and ours.TextBlock.text=='Online' and buttons[10].TextValue=='Shop'
    and buttons[10].TextBlock.text=='Shop','Our button after SB\'s 8')
for _,k in ipairs({'TextWidthValue','MinTextMargin','TextColor','TextFont','TextShadowColor'}) do
    assert(ours[k]==buttons[8][k],'Style copied from SB\'s last button: '..k)
end
assert(ours.refreshed==1 and ours.visibility==4 and ours.Button_Action.visibility==0,
    'RefreshDesign once; ours and its Button_Action take the mouse as SB\'s last button and its Button_Action')
construct(m)
assert(#buttons==10,'A second Construct of that pause menu adds none')
-- The asks: pausetab on at the first slow, none while nothing changes.
s.tab.slow(); s.tab.slow()
assert(#s.asks==1 and s.asks[1]=='pausetab on','Asked on once')
-- A row rebuilt to SB's 8 gets ours again as the 9th at the next slow while paused.
table.remove(buttons); table.remove(buttons)
s.paused=false; s.tab.slow()
assert(#buttons==8,'Not paused: the row is left alone')
s.paused=true; s.tab.slow()
assert(#buttons==10 and buttons[9]~=ours and buttons[9].TextValue=='Online' and buttons[10].TextValue=='Shop',
    'Added again')
-- Only the Shop button dropped: only it is made again.
local online_before=buttons[9]
table.remove(buttons); s.tab.slow()
assert(#buttons==10 and buttons[9]==online_before and buttons[10].TextValue=='Shop','Only the Shop button made again')

-- A click: over the Button (its IsHovered; the button's own answers no, as in the game) closes the pause menu once;
-- elsewhere nothing.
assert(s.tab.armed(),'Armed while a pause menu has our button')
s.tab.click(1); assert(s.closes==0,'A click elsewhere: nothing')
hovered=true
s.tab.click(1); s.tab.click(1.1)
assert(s.closes==1 and m.closes==0 and not s.tab.armed(),
    'A click over the button: closed once by SB\'s own close, then no pause menu')
s.tab.tick(1.5); assert(s.opens==0,'Still paused: not yet')
s.paused=false
s.tab.tick(1.6); s.tab.tick(1.7)
assert(s.opens==1,'The first tick after the unpause opens the co-op menu once')

-- RB on Settings: closed once; the co-op menu waits for the unpause; still paused 2 s on: the give-up.
s.paused=true
local m2=menu(); construct(m2)
s.tab.event(10); s.tab.event(10.1)
assert(s.closes==2 and m2.closes==0 and not logged('nothing opened'),'RB: closed once by SB\'s own close')
s.tab.tick(11); s.tab.tick(12.1); s.tab.tick(13)
assert(s.opens==1 and s.notices==1
    and logged("pause tab: the game stayed paused for 2 s; the pause menu is the player's"),
    'Still paused after 2 s: one line, one notice, no open')
-- With no pause menu seen: nothing closed, one line.
s.tab.event(20); assert(logged('nothing opened'))
-- A close refused for now (SB has no pause menu open): one line, no wait, the tab still works at the next pause menu.
s.answer={false,'the game has no pause menu open'}
local m7=menu(); construct(m7)
local before=#logs
s.tab.event(30); s.tab.tick(30.1); s.paused=false; s.tab.tick(30.2)
assert(s.closes==3 and #logs==before+1 and logs[#logs]=='pause tab: nothing closed: the game has no pause menu open'
    and s.opens==1 and s.notices==1,'Refused for now: one line, nothing opened')
s.paused=true; s.answer={true}
local m8=menu(); construct(m8)
s.tab.event(40); s.paused=false; s.tab.tick(40.1)
assert(s.closes==4 and s.opens==2,'The next pause menu closes and opens the co-op menu')
-- A close that can never work (no export in the native part, or it is off): one STOP line, pausetab off at the next
-- slow, no more buttons.
s.paused=true; s.answer={false,'the native part has no coop_pause_close (not exported)',true}
local m9,b9=menu(); construct(m9)
s.tab.event(50)
assert(logs[#logs]=='STOP: the native part has no coop_pause_close (not exported); the pause menu keeps its 8 tabs '
    ..'until the mod reloads' and not s.tab.armed(),logs[#logs])
s.tab.slow(); assert(s.asks[#s.asks]=='pausetab off','Stopped: off asked')
local m10,b10=menu(); construct(m10)
assert(#b9==10 and #b10==8 and m9.closes==0,'Stopped: no more buttons')

-- pause_tab off: no button, RB and a click do nothing, pausetab off asked at the next slow.
reset()
s=new(); s.tab.tick(0)
s.enabled=false
local m3,b3=menu(); construct(m3)
s.tab.event(1); hovered=true; s.tab.click(1)
assert(#b3==8 and s.closes==0 and m3.closes==0 and not s.tab.armed() and #logs==1,'Off: nothing')
s.tab.slow(); assert(s.asks[1]=='pausetab off','Off asked')
-- A refused ask: asked again at the next slow, logged once.
s.enabled=true; ask_refusal='coop-request.txt cannot be written'
s.tab.slow(); s.tab.slow()
assert(#s.asks==3 and s.asks[3]=='pausetab on' and #logs==2
    and logs[2]=='pause tab: pausetab on not asked: coop-request.txt cannot be written','Refused: again, one line')
ask_refusal=nil
s.tab.slow(); s.tab.slow(); assert(#s.asks==4,'Asked once more, then nothing')

-- A pause menu with no WB_Tap_Set: one STOP line, pausetab off at the next slow, RB does nothing.
reset()
s=new(); s.tab.tick(0); s.tab.slow()
local m4=menu(true); construct(m4); construct(m4)
assert(#logs==2 and logs[2]:find('^STOP: ') and logs[2]:find('the pause menu has no WB_Tap_Set; the pause menu keeps '
    ..'its 8 tabs until the mod reloads$'),logs[2])
s.tab.slow(); assert(s.asks[#s.asks]=='pausetab off','Failed: off asked')
s.tab.event(1); assert(s.closes==0 and m4.closes==0 and #logs==2,'Failed: RB does nothing')

-- coop off: no more buttons, not armed.
reset()
s=new(); s.tab.tick(0)
local m5,b5=menu(); construct(m5)
assert(s.tab.armed())
s.tab.stop()
assert(not s.tab.armed())
local m6,b6=menu(); construct(m6)
assert(#b5==10 and #b6==8,'Stopped: no more buttons')
-- The keep: the class wanted when the tab is made; while the keep has not settled the hook waits (hooked stays false:
-- no hook, no load); once settled it installs from the keep's class, with no lookup and no LoadAsset.
do
    local Keep=require('core.keep')
    local keep_fake=dofile('tests/lua/core/keep_fake.lua')
    reset()
    local function class(p)
        return object({GetOuter=function() return object() end,GetFullName=function() return 'Class '..p end})
    end
    objects[MASTER..'_C']=class(MASTER..'_C')
    local kf=keep_fake(function(p) return objects[p],true end)
    local s=new()
    assert(Keep.wanted(MASTER..'_C'))
    Keep.slow()
    for _=1,5 do s.tab.tick(0) end
    assert(#hooks==0 and #loaded==0,'The hook waits for the keep')
    kf.settle()
    local saved_find=StaticFindObject
    StaticFindObject=function(p) assert(not Keep.wanted(p),'A kept class looked up: '..p); return saved_find(p) end
    s.tab.tick(0)
    assert(#hooks==1 and #loaded==0,#hooks)
    StaticFindObject=saved_find
    Keep.reset()
end
-- A tab button without Button_Action: one STOP line, the half-made button removed.
reset()
s=new(); s.tab.tick(0)
local m11,b11=menu(false,true); construct(m11)
assert(#b11==8 and logs[#logs]:find('^STOP: ') and logs[#logs]:find('the tab button has no Button_Action; the pause '
    ..'menu keeps its 8 tabs until the mod reloads$'),logs[#logs])

-- With the page (a fake of ui/kit/online_page.lua's): what it was asked, in order.
local function fake_page()
    local p={calls={},on=false,off=false,built=true,answer=nil,clicked=nil,vis='WB_GameMenu_Setting=Hidden',ticks={}}
    local function note(...) p.calls[#p.calls+1]=table.concat({...},' ') end
    p.page={build=function(m) note('build'); p.master=m; return p.built,not p.built and 'no canvas' or nil end,
        show=function(on) note('show',tostring(on)); if not p.off then p.on=on end end,
        shown=function() return p.on end,
        nav=function(word,now) note('nav',word); p.nav_at=now; return p.answer,p.arg end,
        click=function(now) note('click'); p.click_at=now; return p.clicked,p.arg end,
        capture=function(name)
            note('capture',name)
            if p.capture_off then p.off,p.on=true,false end
            return p.capturing
        end,
        tick=function(now) p.ticks[#p.ticks+1]=now; if p.tick_off then p.off,p.on=true,false end end,
        visibility=function() return p.vis end,
        forget=function() note('forget'); p.on=false end,
        off=function() return p.off end}
    return p
end
local function count(list,text) local n=0 for _,l in ipairs(list) do if l==text then n=n+1 end end return n end
-- RB on Settings: the tab read, the page built, the entry, the page shown; our button focused, SB's Settings button
-- defocused; the shown line and SB's pages now and 0.5 s later.
reset()
local p=fake_page()
s=new(p.page); s.tab.tick(0)
local m12,b12=menu(); construct(m12)
s.tab.event(10)
assert(s.tabs==1 and s.enters==1 and table.concat(p.calls,',')=='build,show true' and p.master==m12,
    table.concat(p.calls,','))
assert(b12[9].focus==1 and b12[8].defocus==1 and b12[7].defocus==0 and s.closes==0,'Ours focused, Settings defocused')
assert(s.tab.page_shown() and logged('online page shown (from tab 8, by LB or RB)')
    and logs[#logs]=="online page: SB's pages after the deactivate: WB_GameMenu_Setting=Hidden",logs[#logs])
s.now=9
s.tab.tick(10.2); assert(not logged('0.5 s after'),'Not yet')
p.vis='WB_GameMenu_Setting=Collapsed'
s.tab.tick(10.6); s.tab.tick(10.7)
assert(count(logs,"online page: SB's pages 0.5 s after the deactivate: WB_GameMenu_Setting=Collapsed")==1)
assert(table.concat(p.ticks,' ')=='10.2 10.6 10.7','The page\'s mouse look each frame on tab 9')
-- The keys: a move stays on the page; back in the list closes the pause menu only (no co-op menu).
s.tab.nav('down',10.8); assert(s.closes==0 and p.calls[#p.calls]=='nav down')
p.answer='close'; s.tab.nav('back',10.9)
assert(s.closes==1 and not s.tab.page_shown() and b12[9].defocus==1,'Back in the list: SB\'s close, the page hidden')
s.paused=false; s.tab.tick(11); assert(s.opens==0,'No co-op menu after Back')
-- Open the co-op menu: SB's close, then the co-op menu once unpaused.
s.paused=true; p.answer=nil
local m13=menu(); construct(m13)
s.now=8; s.tab.event(20); s.now=9
p.answer='open_menu'; s.tab.nav('select',20.05)
assert(s.closes==2 and not s.tab.page_shown(),'Open the co-op menu: SB\'s close')
s.tab.tick(20.1); assert(s.opens==0,'Still paused: not yet')
s.paused=false; s.tab.tick(20.2); assert(s.opens==1,'Then the co-op menu')
-- A hovered click: the same entry by a click; SB's tab one frame later. Each click: both answers in one line.
s.paused,p.answer,hovered=true,nil,false
local m14,b14=menu(); construct(m14)
s.now=3
-- The mouse onto our tab: the hover sound once as it arrives, again only after it left.
hovered=true; s.tab.tick(29); s.tab.tick(29.2)
assert(count(s.sounds,'move')==1,'Once as the mouse arrives')
hovered=false; s.tab.tick(29.4); hovered=true; s.tab.tick(29.6)
assert(count(s.sounds,'move')==2,'Again after it left')
hovered=false; s.tab.tick(29.8)
widget_hovered=true
s.tab.click(30); s.tab.click(30.1)
assert(count(logs,'click: Online tab hovered: Button_Action no, tab button yes')==2
    and p.calls[#p.calls]=='show false','Not over the Button: one line each click, no entry')
widget_hovered='raise' -- The question asked for the log alone is refused: one line, the tab goes on.
s.tab.click(30.15)
assert(logged('click: Online tab hovered: Button_Action no, tab button refused') and s.tab.armed())
hovered,widget_hovered=true,false
s.tab.click(30.2)
assert(logged('click: Online tab hovered: Button_Action yes, tab button no')
    and s.sounds[#s.sounds]=='wheel_move' and logged('online page shown (from tab 3, by a click)')
    and b14[3].defocus==1 and b14[9].focus==1)
s.now=9
s.tab.tick(30.3)
assert(logged("click: one frame later SB's pause menu shows tab 9"),logs[#logs])
-- A click while the page shows is the page's: on Open the co-op menu SB's close, then the co-op menu.
p.clicked='open_menu'; s.tab.click(30.4)
assert(p.calls[#p.calls-1]=='click' and s.closes==3 and not s.tab.page_shown())
p.clicked,s.paused=nil,false
s.tab.tick(30.5); assert(s.opens==2,'Then the co-op menu')
s.paused=true
-- SB leaves tab 9 by itself: another tab, a close, the menu gone.
local m15,b15=menu(); construct(m15)
s.now=8; s.tab.event(40)
s.now=1; s.tab.tick(40.1)
assert(not s.tab.page_shown() and logs[#logs]=='online page hidden: SB shows tab 1' and b15[9].defocus==1)
s.now=8; s.tab.event(41); s.now='none'; s.tab.tick(41.1)
assert(logs[#logs]=='online page hidden: the pause menu closed')
s.now=8; s.tab.event(42); s.now=9
m15.IsValid=function() return false end
s.tab.tick(42.1)
assert(logs[#logs]=='online page hidden: the pause menu is gone' and p.calls[#p.calls]=='forget')
assert(s.closes==3,'SB closed it by itself: no close of ours')
-- The entry's answers: locked and none change nothing, one line each; off takes the path before the page.
local m16=menu(); construct(m16)
local calls=#p.calls
s.now=8; s.entry='locked'; s.tab.event(50)
assert(logs[#logs]=="online page: SB's tab lock is on; nothing changed" and not s.tab.page_shown())
s.entry='none'; s.tab.event(51)
assert(logs[#logs]=='online page: the game has no pause menu open' and not s.tab.page_shown() and s.closes==3)
assert(table.concat(p.calls,',',calls+1)=='build,build','Built, never shown')
s.entry='off'; s.tab.event(52)
assert(logged('online page: not entered (off)') and s.closes==4)
s.paused=false; s.tab.tick(52.1); assert(s.opens==3,'The path before the page: the co-op menu')
-- A page that does not build: the path before the page.
s.paused,s.entry,p.built=true,'entered',false
local m17=menu(); construct(m17)
s.tab.event(60); assert(s.closes==5 and not s.tab.page_shown())
p.built=true
-- A page that turns off while shown: SB's close, the co-op menu, one line; in its mouse look too.
local m18,b18=menu(); construct(m18)
s.tab.event(70); s.now=9
p.off=true; p.on=false
s.tab.nav('down',70.1)
assert(logged('online page: off while shown; the pause menu closes and the co-op menu opens as before')
    and s.closes==6 and b18[9].defocus==1)
p.off=false
local m20,b20=menu(); construct(m20)
s.now=8; s.tab.event(75); s.now=9
p.tick_off=true; s.tab.tick(75.1); p.tick_off=false
assert(count(logs,'online page: off while shown; the pause menu closes and the co-op menu opens as before')==2
    and s.closes==7 and b20[9].defocus==1 and not s.tab.page_shown(),'Off in its mouse look: the same path')
p.off=false
-- coop off with the page shown: hidden, SB's close once, one line; no more buttons.
local m19=menu(); construct(m19)
s.tab.event(80)
s.tab.stop()
assert(not s.tab.page_shown() and s.closes==8 and logged('online page hidden: coop off') and not s.tab.armed())
-- The page's nav and click get the clock (a confirm row's 3 s window). The Online tab written off on the page (nav or
-- a click answering close): SB's close, no co-op menu after it.
reset()
p=fake_page()
s=new(p.page); s.tab.tick(0)
local m21=menu(); construct(m21)
s.tab.event(90); s.now=9
p.answer='close'; s.tab.nav('right',90.5)
assert(p.nav_at==90.5 and s.closes==1 and not s.tab.page_shown(),'Off by the keys: closed')
local m22=menu(); construct(m22)
s.now=8; s.tab.event(91); s.now=9
p.clicked='close'; s.tab.click(91.5)
assert(p.click_at==91.5 and s.closes==2 and not s.tab.page_shown(),'Off by a click: closed')
s.paused=false; s.tab.tick(92); assert(s.opens==0,'No co-op menu')
-- An F-key (main/keys.lua): false while the page is hidden, the page's capture while it shows; a page that turns off
-- in it takes the fault path.
s.paused=true
assert(s.tab.capture('F7',93)==false and not p.calls[#p.calls]:find('capture',1,true),'Hidden: not asked')
local m23=menu(); construct(m23)
s.now=8; s.tab.event(94); s.now=9
p.capturing=true
assert(s.tab.capture('Shift+F7',94.5)==true and p.calls[#p.calls]=='capture Shift+F7','Shown: the page\'s')
p.capturing=false
assert(s.tab.capture('F7',94.6)==false,'No key row waits: not taken')
p.capture_off=true
assert(s.tab.capture('F7',94.7)==true and s.closes==3 and not s.tab.page_shown()
    and logged('online page: off while shown; the pause menu closes and the co-op menu opens as before'))
p.capture_off,p.off=false,false
-- A row of the page that needs the game world ('away' and its id): SB's close once, nothing while paused, the row run
-- once at the first unpaused tick (never the co-op menu); still paused after 2 s: the give-up line and notice, nothing
-- run; a run that raises: one line, the tab goes on.
local function shown(at) construct(menu()); s.now=8; s.tab.event(at); s.now=9 end
shown(95)
p.answer,p.arg='away','find'; s.tab.nav('select',95.1)
assert(s.closes==4 and not s.tab.page_shown(),'SB\'s close')
s.tab.tick(95.2); assert(#s.aways==0,'Still paused: nothing run')
s.paused=false; s.tab.tick(95.3); s.tab.tick(95.4)
assert(table.concat(s.aways,' ')=='find' and s.opens==0,'Run once after the unpause')
s.paused=true; shown(96)
local notices=s.notices
p.clicked,p.arg='away','host'; s.tab.click(96.1)
s.tab.tick(97); s.tab.tick(98.2); s.paused=false; s.tab.tick(98.3)
assert(s.closes==5 and #s.aways==1 and s.notices==notices+1
    and count(logs,"pause tab: the game stayed paused for 2 s; the pause menu is the player's")==1,'Given up')
s.paused=true; shown(99)
s.away_raise='no guide today'
p.answer,p.arg='away','guide'; s.tab.nav('select',99.1)
s.paused=false; s.tab.tick(99.2); s.away_raise=nil
assert(logs[#logs]=='pause tab: guide failed: no guide today' and #s.aways==2,logs[#logs])
s.paused=true; shown(100); assert(s.tab.page_shown(),'The tab goes on')
-- 'open_menu' and a Test tools page: the co-op menu opened on that page once unpaused.
p.answer,p.arg='open_menu','P'; s.tab.nav('select',100.1); s.paused=false; s.tab.tick(100.2)
assert(s.opened=='P' and s.opens==1,tostring(s.opened))
p.answer,p.clicked,p.arg=nil,nil,nil

-- A freed button. On 25 November 2026 the game crashed inside UE4SS: the pause menu was closed, SB had freed its
-- widgets, a cursor left shown read as a paused game and the frame's hover look called the kept button. The kept
-- button is asked only whether it lives: no read of it from the frame, a click or LB and RB. The tab is not armed
-- until a pause menu gets a new button.
reset(); s=new(); s.tab.tick(0)
local m20,b20=menu(); construct(m20)
hovered=true; s.tab.tick(1)
assert(count(s.sounds,'move')==1 and s.tab.armed(),'The hover look runs on a live button')
free(b20[9]); free(m20)
s.tab.tick(2); s.tab.tick(3)
assert(touched==0 and not s.tab.armed(),'The frame look: '..touched..' reads of a freed widget')
s.tab.click(4); s.tab.event(5)
assert(touched==0 and s.closes==0,'Not armed: nothing')
-- A click first, then LB or RB first, each on a tab that was still armed.
local m21,b21=menu(); construct(m21)
free(b21[9]); free(m21)
s.tab.click(6)
assert(touched==0 and s.closes==0 and not s.tab.armed(),'A click: '..touched..' reads of a freed widget')
local m22,b22=menu(); construct(m22)
free(b22[9]); free(m22)
s.tab.event(7)
assert(touched==0 and s.closes==0 and not s.tab.armed(),'LB or RB: '..touched..' reads of a freed widget')
assert(logs[#logs]=='pause tab: LB or RB at an end of the tab row with no Online tab shown; nothing opened',logs[#logs])
-- Only the button freed (SB rebuilt the tab row): the same, then ours again at the next slow.
local m23,b23=menu(); construct(m23)
free(b23[9]); table.remove(b23); table.remove(b23)
s.tab.tick(8)
assert(touched==0 and not s.tab.armed(),'A rebuilt row: '..touched..' reads of a freed widget')
s.tab.slow()
assert(#b23==10 and s.tab.armed(),'Added again')
-- The kept button's address given to another widget: it lives under another name. It is not ours: no call on it.
local asks=0
b23[9].Button_Action.IsHovered=function() asks=asks+1; return true end
b23[9].GetFullName=function() return 'WB_Common_Tab_Btn_C of another menu' end
s.tab.tick(9); s.tab.click(10)
assert(asks==0 and s.closes==0 and not s.tab.armed(),'Another widget at the kept address is not asked')
-- Only the pause menu freed: its button is not asked either.
local m24,b24=menu(); construct(m24)
b24[9].Button_Action.IsHovered=function() asks=asks+1; return true end
free(m24)
s.tab.tick(11); s.tab.click(12)
assert(asks==0 and touched==0 and not s.tab.armed(),'The button of a freed pause menu is not asked')
-- Only the Shop button freed (SB rebuilt the row without it): no read of it from the frame, a click or LB and RB; the
-- Online tab works on; the next slow makes the Shop button again.
reset()
p=fake_page()
local q=fake_page()
s=new(p.page,q.page); s.tab.tick(0)
local m25,b25=menu(); construct(m25)
local shop25=b25[10]
free(shop25); table.remove(b25)
touched=0
shop_hovered=true; s.tab.tick(1); s.tab.click(2)
-- LB or RB asking for it: the Online page entered instead while it does not show; one line. Asked again while the
-- Online page shows: one line, nothing else.
local n25=#logs
s.asked=10; s.tab.event(3)
assert(touched==0 and not q.on and p.on and s.closes==0 and s.tab.armed(),'The freed Shop button: '..touched..' reads')
assert(logs[n25+1]=='pause tab: LB or RB asked for the Shop tab with no Shop tab shown; the Online page entered',
    tostring(logs[n25+1]))
local entered=#s.entered
s.asked=10; s.tab.event(3.5)
assert(p.on and not q.on and #s.entered==entered,'The Online page showing: not entered again')
assert(logs[#logs]=='pause tab: LB or RB asked for the Shop tab with no Shop tab shown; nothing opened',logs[#logs])
s.asked=9; s.tab.event(4)
assert(p.on and touched==0,'The Online tab works on')
s.tab.slow()
assert(#b25==10 and b25[10]~=shop25 and b25[10].TextValue=='Shop' and touched==0,'The Shop button made again')
shop_hovered=false
-- A Shop button that cannot be made: one line, the Online tab works on; no other try until the mod reloads.
reset()
p=fake_page()
s=new(p.page); s.tab.tick(0)
s.shop_raise='no Shop word'
local m26,b26=menu(); construct(m26)
assert(#b26==9 and b26[9].TextValue=='Online' and s.tab.armed()
    and logs[#logs]=='pause tab: no Shop tab until the mod reloads: no Shop word',logs[#logs])
s.tab.slow(); s.tab.slow()
assert(#b26==9 and count(logs,'pause tab: no Shop tab until the mod reloads: no Shop word')==1,'Logged once')
s.tab.event(5); assert(p.on and b26[9].focus==1,'The Online page shows')

-- Tab 10: the Shop page. LB or RB asking for 10 hides the Online page, shows the Shop page, moves our focus look to
-- the Shop button; SB's tab read keeps it while it is 10. Its 'away' closes the pause menu, then runs the shop once
-- unpaused, or gives up after 2 s with the step's notice. A click on the Shop button enters it, also from the Online
-- page. SB's other tab hides it. With no Shop page, the co-op menu opens on its Shop tab.
reset()
p,q=fake_page(),fake_page()
s=new(p.page,q.page); s.tab.tick(0)
local m30,b30=menu(); construct(m30)
s.now,s.asked=8,9; s.tab.event(110)
assert(p.on and not q.on and s.entered[1]==9,'Asked 9: the Online page')
s.entry,s.asked='locked',10; s.tab.event(110.5)
assert(p.on and not q.on and s.tab.page_shown(),'An entry refused leaves the Online page shown')
s.entry='entered'
s.asked=10; s.tab.event(111); s.now=10
assert(not p.on and q.on and s.entered[#s.entered]==10 and b30[10].focus==1 and b30[9].defocus>=1
    and s.tab.page_shown() and logged('shop page shown (from tab 8, by LB or RB)'),'Asked 10: the Shop page')
s.tab.tick(111.1)
assert(q.on and s.tab.page_shown() and q.ticks[#q.ticks]==111.1,'Tab 10: kept')
q.answer,q.arg='away','shop_team'; s.tab.nav('select',111.2)
assert(q.calls[#q.calls-1]=='nav select' and not s.tab.page_shown() and s.closes==1 and b30[10].defocus==1,
    'Select: SB\'s close')
s.tab.tick(111.3); assert(#s.aways==0,'Still paused: nothing run')
s.paused=false; s.tab.tick(111.4)
assert(s.aways[#s.aways]=='shop_team','The shop opens once the game runs')
-- The mouse: a click on the Shop button enters it; a click on the page's row runs that shop after the unpause.
s.paused,q.answer,q.arg=true,nil,nil
local m31,b31=menu(); construct(m31)
s.now=3; shop_hovered=true
s.tab.tick(112); assert(s.sounds[#s.sounds]=='move','The hover sound on the Shop button')
s.tab.click(112.05)
assert(q.on and s.entered[#s.entered]==10 and b31[10].focus==1 and b31[3].defocus==1
    and logged('click: Shop tab hovered'),'A click on the Shop button')
shop_hovered=false; s.now=10
q.clicked,q.arg='away','shop_night'; s.tab.click(112.1)
assert(not s.tab.page_shown(),'A row clicked: SB\'s close')
s.paused=false; s.tab.tick(112.2)
assert(s.aways[#s.aways]=='shop_night','Then that shop')
-- From the Online page, a click on the Shop button.
s.paused,q.clicked,q.arg=true,nil,nil
local m34,b34=menu(); construct(m34)
s.now,s.asked=8,9; s.tab.event(112.5); s.now=9
shop_hovered=true; s.tab.click(112.6); s.now=10
assert(not p.on and q.on and b34[9].defocus>=1 and b34[10].focus==1,'Online page to Shop page by a click')
shop_hovered=false
-- Still paused 2 s after a shop asked: the give-up names the step.
local m32=menu(); construct(m32)
s.now,s.asked=8,10; s.tab.event(113); s.now=10
q.answer,q.arg='away','shop_team'; s.tab.nav('select',113.1)
s.tab.tick(114); s.tab.tick(115.2)
assert(s.noticed=='shop_team','The give-up notice names the shop')
-- Shop to Online: LB on Shop (asked 9) hides the Shop page, shows the Online page, moves the focus look back.
local m35,b35=menu(); construct(m35)
s.now,s.asked=8,10; s.tab.event(115.5); s.now=10
assert(q.on and b35[10].focus==1)
s.asked=9; s.tab.event(115.6); s.now=9
assert(not q.on and p.on and b35[9].focus==1 and b35[10].defocus>=1 and s.entered[#s.entered]==9,'LB on Shop: Online')
-- The hover sound on our other button while a page shows: Online's on the Online page none, Shop's on it once.
local moves=count(s.sounds,'move')
hovered=true; s.tab.tick(115.65); assert(count(s.sounds,'move')==moves,"The shown tab's own button: no sound")
hovered,shop_hovered=false,true; s.tab.tick(115.7); s.tab.tick(115.72)
assert(count(s.sounds,'move')==moves+1,'The Shop button under the mouse on the Online page: one sound')
shop_hovered=false; s.tab.tick(115.74)
-- Shop to Online by a click on the Online button.
s.asked=10; s.tab.event(115.8); s.now=10
assert(q.on and not p.on)
hovered=true; s.tab.tick(115.85)
assert(count(s.sounds,'move')==moves+2,'The Online button under the mouse on the Shop page: one sound')
local defocus=b35[10].defocus
s.tab.click(115.9); s.now=9
assert(not q.on and p.on and b35[9].focus==2 and b35[10].defocus==defocus+1 and logged('click: Online tab hovered')
    and s.entered[#s.entered]==9,'A click on the Online button: Online')
hovered=false
-- A tab-10 entry the native part refuses (off): the path before the page, the co-op menu on its Shop tab.
s.paused=true; s.opened=nil
local m36=menu(); construct(m36)
s.entry,s.now,s.asked='off',8,10; s.tab.event(115.95)
s.paused=false; s.tab.tick(115.97); s.paused=true; s.entry='entered'
assert(logged('online page: not entered (off)') and s.opened=='shop',tostring(s.opened))
-- SB shows another tab: the Shop page hides.
q.answer,q.arg=nil,nil
local m33,b33=menu(); construct(m33)
s.now=8; s.tab.event(116); s.now=10; s.tab.tick(116.1); assert(q.on)
s.now=1; s.tab.tick(116.2)
assert(not q.on and logs[#logs]=='online page hidden: SB shows tab 1' and b33[10].defocus==1,logs[#logs])
-- No Shop page: asked 10 takes the path before the page, the co-op menu on its Shop tab.
reset()
p=fake_page()
s=new(p.page); s.tab.tick(0)
construct(menu())
s.now,s.asked=8,10; s.tab.event(120)
s.paused=false; s.tab.tick(120.1)
assert(s.opened=='shop' and not p.on and s.closes==1,tostring(s.opened))
-- master(): the live pause menu kept since its Construct (closet/equip reads it), asked as ours() asks a button: nil
-- once SB freed it, with no read of the freed one; another widget at the kept address is not it.
reset()
s=new(); s.tab.tick(0)
local m40=menu(); construct(m40)
assert(s.tab.master()==m40,'master gives the pause menu')
touched=0
free(m40)
assert(s.tab.master()==nil and touched==0,'a freed pause menu: nil, '..touched..' reads of it')
local m41=menu(); construct(m41)
assert(s.tab.master()==m41,'the next pause menu')
m41.GetFullName=function() return 'WB_GameMenu_Master_C of another menu' end
assert(s.tab.master()==nil,'another widget at the kept address is not it')
-- Another mod's button appended after ours (30 November 2026: SB Mod Menu's "Mods button last" rule and the old "Online
-- button last" rule here made one more Online button a round). Ours are found anywhere in the row by their full
-- names. They are never made again or moved: twenty passes of the 250 ms loop and a second Construct leave SB's 8,
-- our Online and Shop buttons and the other mod's button.
do
    reset(); s=new(); s.tab.tick(0)
    local m,b=menu(); construct(m)
    local online,shop=b[9],b[10]
    assert(online.TextValue=='Online' and shop.TextValue=='Shop','Ours made: Online, then Shop')
    b[11]=object({GetFullName=function() return 'WB_Common_Tab_Btn_C of another mod' end})
    for _=1,20 do s.tab.slow() end
    construct(m)
    assert(#b==11 and b[9]==online and b[10]==shop and s.tab.armed(),
        'Ours once with another after them: '..#b..' buttons')
    -- A new pause menu whose row already ends with another mod's button: ours once, after it, styled as SB's 8th.
    local m2,b2=menu()
    b2[9]=object({GetFullName=function() return 'WB_Common_Tab_Btn_C of another mod' end})
    construct(m2); construct(m2)
    for _=1,20 do s.tab.slow() end
    assert(#b2==11 and b2[10].TextValue=='Online' and b2[11].TextValue=='Shop' and #b==11,
        'Ours once in the new pause menu: '..#b2)
    for _,k in ipairs({'TextWidthValue','MinTextMargin','TextColor','TextFont','TextShadowColor'}) do
        assert(b2[10][k]==b2[8][k] and b2[11][k]==b2[8][k],'Style copied from SB\'s 8th button: '..k)
    end
    -- The first pause menu built again after the second one: ours in each row are still found, none is made again.
    construct(m); construct(m2); construct(m)
    for _=1,20 do s.tab.slow() end
    assert(#b==11 and #b2==11 and b[9]==online and b[10]==shop,'Ours once per pause menu: '..#b..' and '..#b2)
end
print('pause_tab_test ok')
