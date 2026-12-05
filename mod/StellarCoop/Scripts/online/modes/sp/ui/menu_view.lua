-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's menu drawn (ui/menu.lua's view): one full-screen kit group GROUP (3840x2160 units, fixed, hit)
-- in the place and parts of SB's Settings page (ui/kit/online_page.lua's Page.AT), as the SBO menu draws its pages.
-- Bottom to top: a 0.6 black shade; the focused tier's own SP art (layers L0 sky, L1 far, L2 mid, tinted 0.55), or a
-- black cover while its sky layer is missing; SB's left shade, bottom shade and the dither under the hints; the title,
-- the subtitle and the wallet with SB's Beta cube; the tab strip (SB's pause-menu tab buttons, the LB and RB hints at
-- its ends); the left list (SB's WB_Setting_TabButton), the rows (ui/kit/rows.lua: WB_Setting_Button_Slot,
-- WB_Setting_Rolling_Slot, WB_Setting_Category) and the description pane (WB_Setting_SlotDetail) with the focused
-- item's SP icon under it; the status line; SB's key hints, right to left. The kit's own drawing lies under every SB
-- part: it stands in where a part cannot be made and takes the mouse.
-- Engine work only on change: a draw whose state and kit view are the ones last drawn returns at once. PNGs (SP's
-- icons in o.sp_folder\Icons, backgrounds in o.sp_folder\Backgrounds) are imported in frame(), one file a frame at
-- most, through ui/icons.lua (its budget and its root-set holder keep each texture for the Lua load). Background layers
-- are held for two tiers at most: the focused one and the one before; another tier's are dropped from icons. On a tier
-- change the far and mid layers hide until their new textures are in, so two tiers' layers never mix. A draw over
-- SLOW s is logged once.
-- o: kit (ui/kit/kit.lua's), log(line), sp_folder (Mods\RoguelikeMode), icons (ui/icons.lua's; made when nil),
-- clock (os.clock when nil). View.new(o) -> {draw(s), hovered(), drop(), frame(now)} (ui/menu.lua's header).
local Parts=require('ui.kit.parts')
local Rows=require('ui.kit.rows')
local Page=require('ui.kit.online_page')
local Icons=require('online.modes.sp.ui.icons')
local THEME=require('ui.kit.kit').THEME
local View={}
View.GROUP='sp_menu'
View.SLOW=0.008 -- s: a draw that took longer is logged once (the menu performance rule's 8 ms a frame).
View.HITCH=0.05 -- s: a draw that took longer is logged each time, with its tab (the rule's 50 ms gap).
View.ROWS=11 -- Rows in SB's rows window (y 452 to 1900 at 130).
local AT=Page.AT
local TAB_X,TAB_Y,TAB_STEP,TAB_W=520,300,420,380
local TITLE_X,TITLE_Y,SUB_Y=200,150,236
local WALLET_X,WALLET_Y,CUBE=3640,170,56
local CUBE_X=WALLET_X-560 -- The cube at a fixed x, the wallet text left-aligned after it: ends near x 3640.
local ART_X,ART_Y,ART_S=2690,1180,512
local STATUS_X,STATUS_Y=AT.rows.x+AT.rows.shift,1910
local HINT_RIGHT,HINT_Y,HINT_STEP,HINTS=3640,1990,400,4
local KEYS={'escape','enter','arrows','arrows'} -- The kit's keyboard key under each hint slot, right to left.
-- The pause menu's tab button (super /Script/SB.SBCommonTabButtonWidget), as ui/kit/hub_view.lua makes it.
local TAB='/Game/Art/UI/Widget/GameMenu/Common/WB_Common_Tab_Btn.WB_Common_Tab_Btn_C'
local COLLAPSED=1 -- ESlateVisibility (ui/kit/online_page.lua's).
-- SP's tier list icons: copy of legacy/main.lua:7595 ICON_FILES; Omega (tier 6) shows reward_mystery.png.
View.TIER_ICONS={'sp_icon_1_green.png','sp_icon_2_blue.png','sp_icon_3_red.png','sp_icon_4_purple.png',
    'sp_icon_5_gold.png','reward_mystery.png'}
-- The rewards' icons as SP's old menu drew them (legacy/spmenu.lua): the accessory versions in the signature art,
-- Omega's colourways in the Omega art.
local REWARD_ICONS={colour='reward_outfit.png',accessory='reward_outfit_sig.png',prime='reward_outfit_sig_omega.png',
    jukebox='reward_jukebox.png'}
-- SP's background layers (legacy/spmenu.lua's bgFile and M.BG_LAYERS, the first three).
local LAYERS={'L0_sky','L1_far','L2_mid'}
local BG_TINT={R=0.55,G=0.55,B=0.55,A=1}
local BLACK=THEME.clear
local COVER={R=0,G=0,B=0,A=0.75} -- Over the 0.6 shade: 0.9 black where the tier's art is missing.
local DIM={R=1,G=1,B=1,A=0.5} -- A locked item's icon.

-- The background file of tier (1..6) and layer (1..3) in folder.
function View.bg_file(folder,tier,layer)
    local t=tier==6 and 'omega' or 'd'..tier
    return ('%s\\Backgrounds\\%s\\sp_bg_%s_%s_2048x1152_v02.png'):format(folder,t,t,LAYERS[layer])
end
-- The tier's menu background: its three layers in one 1280x720 PNG (SP's media build writes it next to the layers).
-- One import of a seventh of the layers' pixels, so a tier change does not stall the game thread for long.
function View.menu_bg_file(folder,tier)
    local t=tier==6 and 'omega' or 'd'..tier
    return ('%s\\Backgrounds\\%s\\sp_menu_%s_1280x720.png'):format(folder,t,t)
end
-- The icon's file for the detail's art (ui/menu.lua's s.detail.art) and dim, or nil: dir (the icons folder with its
-- trailing backslash, '' when nil) and the lit file, or its _sil silhouette for an item not owned or locked when
-- exists(path) says the silhouette is there.
function View.art_file(art,dim,exists,dir)
    dir=dir or ''
    if not art then return nil end
    local file,owned
    if art.kind=='tier' then file,owned=View.TIER_ICONS[art.tier],true
    elseif art.kind=='track' then file,owned=art.role and 'track_'..art.role..'.png' or 'reward_mystery.png',true
    elseif art.kind=='reward' then
        -- A track without its own file shows the music icon (as the old menu).
        if art.reward=='track' then
            file=art.role and exists(dir..'track_'..art.role..'.png') and 'track_'..art.role..'.png' or 'reward_music.png'
        elseif art.reward=='colour' and art.tier==6 then file='reward_outfit_omega.png'
        else file=REWARD_ICONS[art.reward] or 'reward_mystery.png' end
        owned=art.owned==true
    end
    if not file then return nil end
    if not owned or dim then
        local sil=file:gsub('%.png$','_sil.png')
        if exists(dir..sil) then return dir..sil end
    end
    return dir..file
end
-- A table as one string, keys sorted: the draw's signature.
local function flat(v,out)
    if type(v)~='table' then out[#out+1]=tostring(v); return end
    local keys={}
    for k in pairs(v) do keys[#keys+1]=k end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    out[#out+1]='{'
    for _,k in ipairs(keys) do out[#out+1]=tostring(k)..'='; flat(v[k],out); out[#out+1]=',' end
    out[#out+1]='}'
end

function View.new(o)
    local kit,log=o.kit,o.log or function() end
    local clock=o.clock or os.clock
    local folder=o.sp_folder or '.'
    local icon_dir=folder..'\\Icons\\'
    local icons=o.icons or Icons.new({log=log})
    local P=Parts.new(kit,log,'sp menu')
    for _,kind in ipairs({'tab','option','rolling','header','detail','hint'}) do kit.warm_part(Parts.ASSET[kind]) end
    kit.warm_part(TAB:sub(1,-3))
    kit.add(View.GROUP,{x=0,y=0,w=3840,h=2160,hit=true,fixed=true},function(b)
        local v={bg={},tabs={},tab_zones={},list={},rows={},hints={}}
        b.shade(0,0,3840,2160,{R=0,G=0,B=0,A=0.6})
        for i=1,#LAYERS do v.bg[i]=b.image(0,0,3840,2160,nil,BG_TINT) end
        v.cover=b.image(0,0,3840,2160,nil,BLACK)
        b.image(0,0,2400,2160,'shade_left')
        b.image(0,1500,3840,660,'shade_bottom')
        b.image(0,1860,3840,300,'dither',{R=0,G=0,B=0,A=0.8}) -- Black, as the Sessions screen's.
        v.title=b.text(TITLE_X,TITLE_Y,'','title',THEME.white)
        v.subtitle=b.text(TITLE_X,SUB_Y,'','head',THEME.grey)
        v.cube=b.image(CUBE_X,WALLET_Y-8,CUBE,CUBE,'cube4',THEME.white)
        v.wallet=b.text(CUBE_X+CUBE+16,WALLET_Y,'','item',THEME.text)
        for i=1,5 do
            local x=TAB_X+(i-1)*TAB_STEP
            v.tab_zones[i]=b.row(x,TAB_Y,TAB_W,0)
            v.tabs[i]=b.text(x+TAB_W/2,TAB_Y+12,'','name',THEME.grey,{X=0.5,Y=0})
        end
        for i=1,#View.TIER_ICONS do v.list[i]=b.row(AT.list.x,AT.list.y+(i-1)*AT.list.pitch+12,AT.list.w,200) end
        for i=1,View.ROWS do v.rows[i]=b.row(AT.rows.x,AT.rows.y+(i-1)*Rows.ROW_H+Rows.ZONE_DY,AT.rows.w) end
        v.note=b.text(AT.detail.x,AT.detail.y+1344,'','status') -- ui/kit/rows.lua's detail line; this page leaves it empty.
        v.detail_title=b.text(AT.detail.x,AT.detail.y,'','item',THEME.text,nil,{wrap=AT.detail.w})
        v.detail_desc=b.text(AT.detail.x,AT.detail.y+90,'','body',THEME.grey,nil,{wrap=AT.detail.w})
        v.art=b.image(ART_X,ART_Y,ART_S,ART_S,nil,THEME.white)
        v.status=b.text(STATUS_X,STATUS_Y,'','status',THEME.teal)
        for i=1,HINTS do v.hints[i]=b.hints(HINT_RIGHT-HINT_STEP*i,HINT_Y,HINT_STEP,{{KEYS[i],''}}) end
        return v
    end)
    local rows=Rows.new{kit=kit,parts=P,group=View.GROUP,slots='rows',
        layout={x=AT.rows.x,y=AT.rows.y,w=AT.rows.w,count=View.ROWS}}
    -- Parts by set; tab parts (false: the kit text stands in); what the last draw drew.
    local tabs,tab_sig,tab_focus,tab_broken,list_parts,keys,hint_parts,detail={},nil,nil,false,{},{},{},{}
    local drawn_view,drawn_sig,top,top_at,said_slow,tab_n,list_n=nil,nil,0,nil,false,0,0
    local held={} -- Tiers whose background layers icons holds, the focused one first: two at most.
    -- The tier's background files: the one menu background when it is there, else the sky, far and mid layers.
    local function bg_files(tier)
        local one=View.menu_bg_file(folder,tier)
        if icons.exists(one) then return {one} end
        local out={}
        for i=1,#LAYERS do out[i]=View.bg_file(folder,tier,i) end
        return out
    end
    local want,applied,good={},{},{} -- Image slot -> the file it should show, the file it was given, that file took.
    local slots_of -- The view's image slots by name.
    local function clear_marks()
        drawn_sig,tab_focus,applied,good=nil,nil,{},{}
    end
    local function make_tab(i,label)
        if tab_broken then return false end
        local rec,why=kit.part(View.GROUP,TAB,TAB_X+(i-1)*TAB_STEP,TAB_Y,nil,nil,nil,true) -- hit: else no hover.
        if not rec then
            if not why:find('not up',1,true) then tab_broken=true; log('sp menu: '..why..'; the kit text in its place') end
            return false
        end
        P.call(rec,'tab label',function(w) w.TextValue=FText(label); w:RefreshDesign() end)
        return rec
    end
    local function draw_tabs(v,s)
        local labels=s.tabs or {}
        tab_n=math.min(#labels,5)
        local sig=table.concat(labels,'|')
        local whole=sig==tab_sig
        for i=1,#labels do whole=whole and (tabs[i] and kit.alive(tabs[i])~=nil or tabs[i]==false and tab_broken) end
        if not whole then
            for _,rec in ipairs(tabs) do if rec then kit.drop(rec) end end
            tabs,tab_sig,tab_focus={},sig,nil
            for i,label in ipairs(labels) do tabs[i]=make_tab(i,label) end
        end
        for i=1,5 do
            v.tabs[i].set(labels[i] and not tabs[i] and labels[i] or '')
            v.tabs[i].color(i==s.tab and THEME.teal or THEME.grey)
        end
        if tab_focus~=s.tab then
            tab_focus=s.tab
            for i,rec in ipairs(tabs) do
                P.call(rec,'tab focus',function(w) if i==s.tab then w:FocusTabButton() else w:DefocusTabButton() end end)
            end
        end
        P.sync(keys,View.GROUP,{Parts.hint(TAB_X-120,TAB_Y,'','UI_LeftShoulder'),
            Parts.hint(TAB_X+#labels*TAB_STEP,TAB_Y,'','UI_RightShoulder')},2)
    end
    local function draw_list(v,s)
        local list,specs,labels=s.list or {},{},{}
        list_n=#list
        for i,it in ipairs(list) do
            local label=it.value and it.value~='' and (it.label or '')..'  '..it.value or it.label or ''
            labels[i]=label
            specs[i]={kind='tab',x=AT.list.x,y=AT.list.y+(i-1)*AT.list.pitch,sig=label..(it.locked and '|locked' or ''),
                fill=function(w) Page.FILL.tab.before(w,{label=label}) end}
        end
        P.sync(list_parts,View.GROUP,specs,#v.list)
        for i,row in ipairs(v.list) do
            local it,rec=list[i],list_parts[i]
            if rec and not rec.filled then
                rec.filled=true
                P.call(rec,'tab words',function(w) Page.FILL.tab.after(w,{label=labels[i]}) end)
                if it.locked then P.call(rec,'tab dim',function(w) w:SetRenderOpacity(0.5) end) end -- SB's dim look.
            end
            if rec then P.look(rec,i==s.list_at and 'focus' or 'normal') end
            local state=i==s.list_at and 'focus' or it and it.locked and 'disabled' or 'normal'
            if not it then row.set('','','normal')
            elseif kit.alive(rec) then row.set('','',state)
            else row.set(it.label,it.value or '',state) end
        end
    end
    local function draw_rows(s)
        local list=s.rows or {}
        if top_at~=tostring(s.tab)..'|'..tostring(s.list_at) then top_at,top=tostring(s.tab)..'|'..tostring(s.list_at),0 end
        local at=s.row_at
        if at and at>top+View.ROWS then top=at-View.ROWS elseif at and at<=top then top=at-1 end
        top=math.max(0,math.min(top,#list-View.ROWS))
        local specs={}
        for i=1,View.ROWS do
            local r=list[top+i]
            specs[i]=r and {kind=r.kind,label=r.label or '',value=r.value,info=r.info} or false
        end
        rows.draw(specs,at and at-top or nil)
    end
    local function draw_detail(v,s)
        local d=s.detail or {title='',desc=''}
        P.sync(detail,View.GROUP,{{kind='detail',x=AT.detail.x,y=AT.detail.y,sig='pane',fill=Page.FILL.detail.before}},1)
        local rec=detail[1]
        local game=kit.alive(rec)
        if rec and rec.stamp==nil then
            -- No video: SB's pane keeps its 780x468 Thumbnail image above the title; collapsed, the title moves up.
            P.call(rec,'detail media',function(w) w.Thumbnail:SetVisibility(COLLAPSED) end)
        end
        local stamp=(d.title or '')..'|'..(d.desc or '')
        if rec and rec.stamp~=stamp then
            rec.stamp=stamp
            P.call(rec,'detail words',function(w) Page.FILL.detail.after(w,{title=d.title or '',desc=d.desc or ''}) end)
        end
        v.detail_title.set(not game and d.title or '')
        v.detail_desc.set(not game and d.desc or '')
        want.art=View.art_file(d.art,d.dim,icons.exists,icon_dir)
        v.art.tint(d.dim and DIM or THEME.white)
        v.art.show(want.art~=nil and applied.art==want.art and good.art==true)
    end
    local function draw_hints(v,s)
        local h,specs=s.hints or {},{}
        for i=1,HINTS do
            local it=h[i]
            specs[i]=it and Parts.hint(HINT_RIGHT-HINT_STEP*i,HINT_Y,it[1] or '',it[2],it[3]) or false
        end
        P.sync(hint_parts,View.GROUP,specs,HINTS)
        for i,slot in ipairs(v.hints) do
            local game=kit.alive(hint_parts[i])
            slot[1].set(not game and h[i] and h[i][1] or '')
            slot.icons[1].show(not game and h[i]~=nil)
        end
    end
    local self={}
    function self.draw(s)
        local v=kit.view(View.GROUP)
        if not v then return end
        local out={}
        flat(s,out)
        local sig=table.concat(out)
        if v==drawn_view and sig==drawn_sig then return end
        if v~=drawn_view then clear_marks(); drawn_view=v end
        drawn_sig=nil -- Set at the end: a draw that raises halfway is tried again.
        local t0=clock()
        slots_of={bg1=v.bg[1],bg2=v.bg[2],bg3=v.bg[3],art=v.art}
        v.title.set(s.title or '')
        v.subtitle.set(s.subtitle or '')
        v.wallet.set(s.wallet or '')
        v.cube.show(s.wallet~=nil)
        draw_tabs(v,s)
        draw_list(v,s)
        draw_rows(s)
        draw_detail(v,s)
        if s.status then
            v.status.set(s.status.text or '')
            v.status.color(s.status.tone=='warn' and THEME.warn or THEME.teal)
        else v.status.set('') end
        draw_hints(v,s)
        local tier=s.bg or 1
        local files=bg_files(tier)
        local new_tier=want.bg1~=files[1]
        for i=1,#LAYERS do
            want['bg'..i]=files[i] -- nil for the far and mid slots when the one menu background is there.
            -- The far and mid layers hide on a tier change; the sky layer keeps the old tier's until the new one is in.
            if new_tier and i>1 then applied['bg'..i]=nil end
            if applied['bg'..i]==nil then v.bg[i].show(false) end -- Until its first texture; then kept till the next.
        end
        if held[1]~=tier then
            for i=#held,1,-1 do if held[i]==tier then table.remove(held,i) end end
            table.insert(held,1,tier)
            while #held>2 do
                local old=table.remove(held)
                for _,f in ipairs(bg_files(old)) do icons.drop(f) end
            end
        end
        drawn_sig=sig
        local spent=clock()-t0
        if spent>View.HITCH or spent>View.SLOW and not said_slow then
            said_slow=true
            log(('sp menu: a draw took %.0f ms (tab %s)'):format(spent*1000,tostring(s.tab)))
        end
    end
    -- Each frame while open: one PNG at most (the sky layer first, then the icon, then the far and mid layers) put
    -- in its image once imported; nothing while every image shows what it should.
    function self.frame()
        icons.pass()
        local v=kit.view(View.GROUP)
        if not v or v~=drawn_view or not slots_of then return end
        for _,name in ipairs({'bg1','art','bg2','bg3'}) do
            local f=want[name]
            if f and applied[name]~=f then
                local t,why=icons.get(f)
                if why=='later' then return end
                local img=slots_of[name]
                local ok=t and img.texture(t)
                applied[name],good[name]=f,ok==true
                img.show(ok==true)
                if name=='bg1' then v.cover.tint(ok and BLACK or COVER) end
                return
            end
        end
    end
    -- What is under the mouse: 'tab', 'list' or 'row' and its index, or nil.
    function self.hovered()
        local v=kit.view(View.GROUP)
        if not v then return nil end
        local hit
        for i,rec in ipairs(tabs) do
            if rec then P.call(rec,'tab hover',function(w) if w.Button_Action:IsHovered() then hit=hit or i end end) end
        end
        if hit then return 'tab',hit end
        for i=1,tab_n do if v.tab_zones[i].hovered() then return 'tab',i end end
        for i=1,list_n do if v.list[i].hovered() then return 'list',i end end
        local r=rows.hovered()
        if r then return 'row',top+r end
    end
    -- At each close: every SB part dropped, the next draw draws all again.
    function self.drop()
        for _,set in ipairs({tabs,list_parts,keys,hint_parts,detail}) do
            for _,rec in pairs(set) do if rec then kit.drop(rec) end end
        end
        rows.drop()
        tabs,tab_sig,list_parts,keys,hint_parts,detail={},nil,{},{},{},{}
        drawn_sig,tab_focus=nil,nil
    end
    return self
end
return View
