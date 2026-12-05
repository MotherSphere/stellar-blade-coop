-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/ui/menu_view.lua on a fake kit and fake icons: the group is added once in its place; SB's parts in
-- their places (tabs, LB and RB, left list, rows, detail pane, hints right to left); a draw of the state last drawn
-- makes no call; the kit's rows, texts and hints stand in when the parts cannot be made; the icon and background
-- file names (icons from the Icons folder); one PNG at most a frame, the sky layer first, a missing sky layer covered
-- black; two tiers' backgrounds held at most; a tier change hides the old far and mid layers; the Beta cube before the
-- wallet; a list item with no label; the hover; the rows window scrolls to the focused row; a slow draw logged once;
-- drop drops every part.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
FText=function(s) return s end
FName=function(s) return s end
local View=require('online.modes.sp.ui.menu_view')
local THEME=require('ui.kit.kit').THEME

local calls=0 -- Calls on the fake kit's widgets and parts: what the engine would see.
local function text()
    local t={s=''}
    t.set=function(s) calls=calls+1; t.s=s end
    t.color=function(c) calls=calls+1; t.c=c end
    t.show=function(on) calls=calls+1; t.on=on end
    return t
end
local function image(tex,x)
    local g={on=true,tex=tex,x=x}
    g.show=function(on) calls=calls+1; g.on=on end
    g.tint=function(c) calls=calls+1; g.c=c end
    g.turn=function() end
    g.texture=function(t) calls=calls+1; g.t=t; return true end
    return g
end
local function row()
    local r={}
    r.set=function(l,v,st) calls=calls+1; r.l,r.v,r.st=l,v,st end
    r.hovered=function() return r.hover==true end
    return r
end
-- A fake SB widget: every method call and property write recorded on its part.
local function widget(rec)
    local function method(name)
        return setmetatable({},{__call=function(_,_,arg)
            if name:find('%.type$') then return 'UObject' end -- core/unreal.lua's valid: a live object.
            if name:find('%.IsValid$') then return true end
            calls=calls+1
            rec.calls[#rec.calls+1]={name,arg}
            if name=='Button_Action.IsHovered' then return rec.hover==true end
        end,__index=function(_,k) return method(name..'.'..k) end})
    end
    return setmetatable({},{__index=function(_,k) return method(k) end,
        __newindex=function(_,k,v) calls=calls+1; rec.props[k]=v end})
end
local function new_kit()
    local kit={places={},views={},made={},dropped={},warmed={},parts_ok=true,adds=0}
    local function builder()
        local b={}
        function b.shade(x,y,w,h,c) kit.shade={x=x,y=y,w=w,h=h,c=c} end
        function b.image(x,_,_,_,tex) return image(tex,x) end
        function b.text(x,_,s,_,_,align) local t=text(); t.s,t.x,t.align=s,x,align; return t end
        function b.row() return row() end
        function b.hints(_,_,_,list)
            local h={icons={}}
            for i=1,#list do h[i]=text(); h.icons[i]=image() end
            return h
        end
        return b
    end
    function kit.add(name,place,build)
        kit.adds=kit.adds+1
        kit.places[name]=place
        kit.build=function() kit.views[name]=build(builder()) end
        kit.build()
    end
    function kit.view(name) return kit.views[name] end
    function kit.part(group,class,x,y,w,h,fill)
        local rec={group=group,class=class,x=x,y=y,w=w,h=h,calls={},props={}}
        kit.made[#kit.made+1]=rec
        if not kit.parts_ok then return nil,'part '..class..': Create failed' end
        rec.w_=widget(rec)
        if fill then fill(rec.w_) end
        return rec
    end
    function kit.alive(rec) return rec and not rec.dropped and rec.w_ or nil end
    function kit.drop(rec) if rec and not rec.dropped then rec.dropped=true; kit.dropped[#kit.dropped+1]=rec end end
    function kit.warm_part(p) kit.warmed[#kit.warmed+1]=p end
    return kit
end
local function live(kit,pattern)
    local out={}
    for _,rec in ipairs(kit.made) do
        if not rec.dropped and rec.w_ and rec.class:find(pattern,1,true) then out[#out+1]=rec end
    end
    return out
end
local function called(rec,name)
    for _,c in ipairs(rec.calls) do if c[1]==name then return c end end
end
local function hint_with(kit,action)
    for _,rec in ipairs(live(kit,'WB_Common_IndicatorBtnDefault')) do
        for _,c in ipairs(rec.calls) do if c[1]=='SetResourceAction' and c[2]==action then return rec end end
    end
end
-- Fake icons: files present in have; get counted; 'later' for files in later.
local function new_icons(have,later)
    local ic={gets={},passes=0,drops={}}
    function ic.drop(f) ic.drops[#ic.drops+1]=f end
    function ic.exists(f) return have[f]==true end
    function ic.get(f)
        ic.gets[#ic.gets+1]=f
        if later[f] then later[f]=nil; return nil,'later' end
        if not have[f] then return nil,'missing' end
        return {file=f}
    end
    function ic.pass() ic.passes=ic.passes+1 end
    return ic
end
local function state(o)
    o=o or {}
    local s={tab=o.tab or 1,tabs={'PROTOCOL','REWARDS','JUKEBOX','ONLINE','SETTINGS'},title='SURVIVAL PROTOCOL',
        subtitle='Combat simulation',wallet=o.wallet,focus=o.focus or 'list',
        list={{label='D1',value='',locked=false},{label='D2',value='Locked',locked=true}},list_at=o.list_at or 1,
        rows=o.rows or {{kind='option',label='Start run',value=''},{kind='header',label='Record'},
            {kind='option',label='Best wave',value='12'}},
        row_at=o.row_at,detail=o.detail or {title='D1',desc='Survive the Swarmers',art={kind='tier',tier=1}},
        status=o.status,bg=o.bg or 1,
        hints={{'Back','Negative'},{'Select','Positive'},{'Move','UI_DPad_Up','UI_DPad_Down'}}}
    return s
end

-- File names.
local F='C:\\SP'
assert(View.bg_file(F,1,1)=='C:\\SP\\Backgrounds\\d1\\sp_bg_d1_L0_sky_2048x1152_v02.png')
assert(View.bg_file(F,6,3)=='C:\\SP\\Backgrounds\\omega\\sp_bg_omega_L2_mid_2048x1152_v02.png')
local none=function() return false end
local all=function() return true end
assert(View.art_file({kind='tier',tier=3},false,all)=='sp_icon_3_red.png')
assert(View.art_file({kind='tier',tier=6},false,all)=='reward_mystery.png','Omega shows the mystery icon')
assert(View.art_file({kind='tier',tier=2},true,all)=='sp_icon_2_blue_sil.png','a locked tier shows its silhouette')
assert(View.art_file({kind='tier',tier=2},true,none)=='sp_icon_2_blue.png','no silhouette file: the lit one')
assert(View.art_file({kind='reward',reward='colour',owned=true},false,all)=='reward_outfit.png')
assert(View.art_file({kind='reward',reward='colour',owned=false},false,all)=='reward_outfit_sil.png')
-- SP's old menu's icons (legacy/spmenu.lua): Omega's colourways reward_outfit_omega, the accessory versions the
-- signature icons, a track without its own file reward_music, the earned Jukebox its own.
assert(View.art_file({kind='reward',reward='colour',tier=6,owned=true},false,all)=='reward_outfit_omega.png')
assert(View.art_file({kind='reward',reward='colour',tier=6,owned=false},false,all)=='reward_outfit_omega_sil.png')
assert(View.art_file({kind='reward',reward='accessory',owned=true},false,all)=='reward_outfit_sig.png')
assert(View.art_file({kind='reward',reward='accessory',owned=false},false,all)=='reward_outfit_sig_sil.png')
assert(View.art_file({kind='reward',reward='prime',owned=true},false,all)=='reward_outfit_sig_omega.png')
assert(View.art_file({kind='reward',reward='track',role='boss',owned=true},false,all)=='track_boss.png')
assert(View.art_file({kind='reward',reward='track',role='boss',owned=true},false,none)=='reward_music.png',
    'a track without its file: the music icon')
assert(View.art_file({kind='reward',reward='track',owned=false},false,all)=='reward_music_sil.png')
assert(View.art_file({kind='reward',reward='jukebox',owned=false},false,all)=='reward_jukebox_sil.png')
assert(View.art_file({kind='reward',reward='jukebox',owned=true},false,all)=='reward_jukebox.png')
assert(View.art_file({kind='reward',reward='other',owned=true},false,all)=='reward_mystery.png','unknown kind')
assert(View.art_file({kind='reward',reward='video',owned=true},false,all)=='reward_mystery.png','no video icon')
assert(View.art_file({kind='track',role='calm'},false,all)=='track_calm.png')
assert(View.art_file(nil,false,all)==nil)
local seen
assert(View.art_file({kind='tier',tier=1},false,function(f) return f=='C:\\SP\\Icons\\sp_icon_1_green.png' end,
    'C:\\SP\\Icons\\')=='C:\\SP\\Icons\\sp_icon_1_green.png','the lit icon in the Icons folder')
assert(View.art_file({kind='reward',reward='colour',owned=false},false,function(f) seen=f; return true end,
    'C:\\SP\\Icons\\')=='C:\\SP\\Icons\\reward_outfit_sil.png' and seen=='C:\\SP\\Icons\\reward_outfit_sil.png',
    'the silhouette looked up and given in the Icons folder')
local ICON='C:\\SP\\Icons\\sp_icon_1_green.png'

-- The group, the warm-up and the parts in their places.
local kit=new_kit()
local logs={}
local now=0
local icons=new_icons({},{})
local v=View.new{kit=kit,log=function(l) logs[#logs+1]=l end,sp_folder=F,icons=icons,clock=function() return now end}
local p=kit.places.sp_menu
assert(kit.adds==1 and p.x==0 and p.y==0 and p.w==3840 and p.h==2160 and p.fixed and p.hit)
assert(kit.shade.w==3840 and kit.shade.c.A==0.6,'a 0.6 black shade under it all')
assert(#kit.warmed==7,'six SB setting kinds and the tab button warmed')
v.draw(state{tab=2})
local tabs=live(kit,'WB_Common_Tab_Btn')
assert(#tabs==5 and tabs[1].x==520 and tabs[5].x==2200 and tabs[1].y==300)
assert(tabs[1].props.TextValue=='PROTOCOL' and called(tabs[1],'RefreshDesign'))
assert(called(tabs[2],'FocusTabButton') and not called(tabs[1],'FocusTabButton') and called(tabs[1],'DefocusTabButton'))
assert(hint_with(kit,'UI_LeftShoulder').x==400 and hint_with(kit,'UI_RightShoulder').x==2620)
local list=live(kit,'WB_Setting_TabButton')
assert(#list==2 and list[1].x==200 and list[1].y==452 and list[2].y==572)
assert(list[1].props.TabName=='D1' and list[2].props.TabName=='D2  Locked')
assert(called(list[2],'SetRenderOpacity') and not called(list[1],'SetRenderOpacity'),'a locked tier dims')
assert(called(list[1],'EventNotification')[2]=='StateFocus','the focused tier lit')
assert(#live(kit,'WB_Setting_Button_Slot')==2 and #live(kit,'WB_Setting_Category')==1)
local opt=live(kit,'WB_Setting_Button_Slot')[1]
assert(opt.x==736 and opt.y==452 and opt.props.Text_TitleValue=='Start run')
local pane=live(kit,'WB_Setting_SlotDetail')[1]
assert(pane.x==2556 and pane.y==452 and called(pane,'Thumbnail.SetVisibility'))
assert(called(pane,'Text_ItemName.SetText')[2]=='D1' and called(pane,'Text_Desc.SetText')[2]=='Survive the Swarmers')
assert(hint_with(kit,'Negative').x==3240 and hint_with(kit,'Positive').x==2840 and hint_with(kit,'UI_DPad_Up').x==2440,
    'hints right to left from x 3640')
local kv=kit.view('sp_menu')
assert(kv.title.s=='SURVIVAL PROTOCOL' and kv.subtitle.s=='Combat simulation')
assert(kv.tabs[1].s=='' and kv.rows[1].l=='' and kv.hints[1][1].s=='' and kv.hints[1].icons[1].on==false,
    'live parts hide the kit fallbacks')
assert(kv.detail_title.s=='' and kv.wallet.s=='' and kv.cube.on==false,'no wallet: hidden')
assert(kv.cube.x==3080 and kv.wallet.x==3080+56+16 and kv.wallet.align==nil,'the cube before the left-aligned wallet')
assert(kv.bg[1].on==false and kv.bg[2].on==false and kv.art.on==false,'no art before its texture')

-- The same state again: no call at all; a change redraws.
calls=0
local made=#kit.made
v.draw(state{tab=2})
assert(calls==0 and #kit.made==made,'a draw of the state last drawn makes no call')
v.draw(state{tab=2,wallet='120 Beta Seeds',status={text='Bought.',tone='teal'}})
assert(calls>0 and #kit.made==made,'a new wallet and status redraw texts, no part made again')
assert(kv.wallet.s=='120 Beta Seeds' and kv.cube.on==true and kv.status.s=='Bought.' and kv.status.c==THEME.teal)
v.draw(state{tab=2,status={text='No.',tone='warn'}})
assert(kv.status.c==THEME.warn and kv.wallet.s=='' and kv.cube.on==false)

-- One PNG a frame: the sky layer, the icon, then the far and mid layers; 'later' asks again next frame.
icons.gets={}
v.frame(0)
assert(#icons.gets==1 and icons.gets[1]:find('L0_sky',1,true),'the sky layer first')
assert(kv.cover.c and kv.cover.c.A==0.75,'a missing sky layer: covered black (0.9 over the shade)')
v.frame(0); assert(#icons.gets==2 and icons.gets[2]==ICON)
v.frame(0); v.frame(0); assert(#icons.gets==4 and icons.gets[4]:find('L2_mid',1,true))
v.frame(0); assert(#icons.gets==4,'nothing to import: no get')
assert(icons.passes==5,'the budget closed each frame')
local kit2=new_kit()
local sky=View.bg_file(F,1,1)
local icons2=new_icons({[sky]=true,[ICON]=true},{[ICON]=true})
local v2=View.new{kit=kit2,sp_folder=F,icons=icons2}
v2.draw(state())
local kv2=kit2.view('sp_menu')
v2.frame(0)
assert(kv2.bg[1].t.file==sky and kv2.bg[1].on==true and kv2.cover.c.A==0,'the sky layer shows, no cover')
v2.frame(0); assert(kv2.art.on==false,'later: not yet')
v2.frame(0); assert(#icons2.gets==3 and kv2.art.t.file==ICON and kv2.art.on==true)
v2.draw(state{detail={title='D2',desc='x',art={kind='tier',tier=2},dim=true}})
assert(kv2.art.on==false and kv2.art.c.A==0.5,'a new icon hides the old one; locked at half alpha')
v2.draw(state())
assert(kv2.art.on==true,'back to the icon it holds: shown with no import')
-- A tier change: the old far and mid layers hide at once; two tiers held at most, the third's layers dropped.
local function has(t,x) for _,y in ipairs(t) do if y==x then return true end end end
local kit5=new_kit()
local have5={}
for tier=1,3 do for l=1,3 do have5[View.bg_file(F,tier,l)]=true end end
local icons5=new_icons(have5,{})
local v5=View.new{kit=kit5,sp_folder=F,icons=icons5}
v5.draw(state{bg=1})
local kv5=kit5.view('sp_menu')
for _=1,4 do v5.frame(0) end
assert(kv5.bg[1].on and kv5.bg[2].on and kv5.bg[3].on and kv5.bg[3].t.file==View.bg_file(F,1,3))
v5.draw(state{bg=2})
assert(kv5.bg[1].on and kv5.bg[2].on==false and kv5.bg[3].on==false,'old far and mid layers hidden on a tier change')
v5.frame(0); assert(kv5.bg[1].t.file==View.bg_file(F,2,1) and kv5.bg[2].on==false)
v5.frame(0); v5.frame(0); assert(kv5.bg[2].on and kv5.bg[2].t.file==View.bg_file(F,2,2))
assert(#icons5.drops==0,'two tiers: nothing dropped')
v5.draw(state{bg=1}); v5.draw(state{bg=2})
assert(#icons5.drops==0,'back and forth between two tiers: nothing dropped')
v5.draw(state{bg=3})
assert(#icons5.drops==3 and has(icons5.drops,View.bg_file(F,1,1)) and has(icons5.drops,View.bg_file(F,1,3)),
    'a third tier: the oldest tier, its three layers dropped')
-- The one 1280x720 menu background, when it is there: one import per tier in the sky slot, the far and mid slots
-- empty and hidden; the third tier drops that one file.
assert(View.menu_bg_file(F,6)=='C:\\SP\\Backgrounds\\omega\\sp_menu_omega_1280x720.png')
local kit7=new_kit()
local have7={}
for tier=1,3 do have7[View.menu_bg_file(F,tier)]=true end
local icons7=new_icons(have7,{})
local v7=View.new{kit=kit7,sp_folder=F,icons=icons7}
v7.draw(state{bg=1})
local kv7=kit7.view('sp_menu')
for _=1,4 do v7.frame(0) end
assert(kv7.bg[1].on and kv7.bg[1].t.file==View.menu_bg_file(F,1),'the menu background in the sky slot')
assert(kv7.bg[2].on==false and kv7.bg[3].on==false,'no far or mid layer')
for _,g in ipairs(icons7.gets) do assert(not g:find('2048x1152',1,true),'no layer imported: '..g) end
v7.draw(state{bg=2}); v7.draw(state{bg=3})
assert(#icons7.drops==1 and icons7.drops[1]==View.menu_bg_file(F,1),'a third tier: its one file dropped')
-- A list item with no label draws; a draw that raises is tried again at the same state.
assert(pcall(v5.draw,state{bg=3,list={{value='x'},{label='D2'}}}),'a list item with no label draws')
local kit6=new_kit()
local v6=View.new{kit=kit6,sp_folder=F,icons=new_icons({},{})}
local bad=state(); bad.tabs={'A',{}} -- A table label: table.concat raises in draw_tabs.
assert(not pcall(v6.draw,bad))
calls=0
assert(not pcall(v6.draw,bad) and calls>0,'a draw that raised is tried again, not skipped as drawn')

-- Hover: a tab part, a list row, a row (in the rows window).
assert(v.hovered()==nil)
tabs[3].hover=true; local what,i=v.hovered(); assert(what=='tab' and i==3); tabs[3].hover=false
kv.list[2].hover=true; what,i=v.hovered(); assert(what=='list' and i==2); kv.list[2].hover=false
kv.rows[3].hover=true; what,i=v.hovered(); assert(what=='row' and i==3); kv.rows[3].hover=false

-- The rows window scrolls to the focused row.
local many={}
for n=1,15 do many[n]={kind='option',label='Row '..n,value=''} end
v.draw(state{rows=many,row_at=14,focus='rows'})
local slots=live(kit,'WB_Setting_Button_Slot')
local first
for _,rec in ipairs(slots) do if rec.y==452 then first=rec end end
assert(first.props.Text_TitleValue=='Row 4','rows 4 to 14 shown')
kv.rows[1].hover=true; what,i=v.hovered(); assert(what=='row' and i==4); kv.rows[1].hover=false

-- Parts that cannot be made: the kit draws the tabs, list, rows, pane and hints.
local kit3=new_kit()
kit3.parts_ok=false
local logs3={}
local v3=View.new{kit=kit3,log=function(l) logs3[#logs3+1]=l end,sp_folder=F,icons=new_icons({},{})}
v3.draw(state{focus='rows',row_at=3})
local kv3=kit3.view('sp_menu')
assert(kv3.tabs[1].s=='PROTOCOL' and kv3.tabs[1].c==THEME.teal and kv3.tabs[2].c==THEME.grey)
assert(kv3.list[1].l=='D1' and kv3.list[1].st=='focus' and kv3.list[2].v=='Locked' and kv3.list[2].st=='disabled')
assert(kv3.rows[1].l=='Start run' and kv3.rows[3].l=='Best wave' and kv3.rows[3].v=='12' and kv3.rows[3].st=='focus')
assert(kv3.detail_title.s=='D1' and kv3.detail_desc.s=='Survive the Swarmers')
assert(kv3.hints[1][1].s=='Back' and kv3.hints[1].icons[1].on==true and kv3.hints[4][1].s==''
    and kv3.hints[4].icons[1].on==false)
assert(#logs3>0,'the broken kinds are logged')
kv3.tab_zones[4].hover=true; what,i=v3.hovered(); assert(what=='tab' and i==4,'the kit tab zone takes the mouse')

-- A slow draw is logged once.
local kit4=new_kit()
local t4,logs4=0,{}
local v4=View.new{kit=kit4,log=function(l) logs4[#logs4+1]=l end,sp_folder=F,icons=new_icons({},{}),
    clock=function() t4=t4+0.01; return t4 end}
v4.draw(state()); v4.draw(state{tab=3})
local slow=0
for _,l in ipairs(logs4) do if l:find('a draw took',1,true) then slow=slow+1 end end
assert(slow==1,'a draw over 8 ms logged once')
local t5,logs5=0,{}
local v5b=View.new{kit=new_kit(),log=function(l) logs5[#logs5+1]=l end,sp_folder=F,icons=new_icons({},{}),
    clock=function() t5=t5+0.06; return t5 end}
v5b.draw(state()); v5b.draw(state{tab=3})
slow=0
for _,l in ipairs(logs5) do if l:find('a draw took',1,true) then slow=slow+1 end end
assert(slow==2 and logs5[#logs5]:find('(tab 3)',1,true),'each draw over 50 ms logged with its tab')

-- drop: every part dropped; the next draw makes them again. A rebuilt root (a new view) draws all again.
local before=#kit.dropped
v.drop()
assert(#live(kit,'WB_')==0 and #kit.dropped>before)
v.draw(state())
assert(#live(kit,'WB_Common_Tab_Btn')==5 and #live(kit,'WB_Setting_SlotDetail')==1)
kit.build()
local kvb=kit.view('sp_menu')
v.draw(state())
assert(kvb.title.s=='SURVIVAL PROTOCOL','a new view gets its texts')
print('menu_view_test ok')
