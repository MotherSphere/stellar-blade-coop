-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Strip and shade copied from closet/ui/view.lua (November 2026), the tab buttons, their keys' icons and the hover read.
-- The SBO menu's frame (ui/kit/hub_model.lua lists its tabs): two kit groups.
-- sbo_menu_body: the whole screen, a hit group (its shade and rows take the mouse). The left shade (x 0 to EDGE) with
-- its fade and the dither under the hints, three sets of 11 kit rows a tab draws its rows in (ui/kit/rows.lua: rows
-- for a 1640 wide list, list for a 400 wide one, side for a 1450 wide one right of it), the detail line (note), the
-- status line and the kit's key hints. Those hints show only where SB's hint part is not alive.
-- sbo_menu: the strip, a hit group of STRIP's size and no shade (the shade is the body's: a strip with one would block
-- the closet's own parts). It holds TABS kit texts (what shows while a tab part cannot be made), the title right
-- aligned at EDGE, SB's tab buttons (WB_Common_Tab_Btn) and the tab keys' icons. The hint parts, the right to left
-- row from EDGE, are made in the body group.
-- v.draw(s), s: {labels={tab words}, active=index, hints=nil or {{label, icon, icon2}} (an empty list: no hint row),
-- title=text}. Each part is made on the first draw and again only when what it shows changes. Every call on a part
-- runs in pcall (ui/kit/parts.lua's call). v.tab_hovered() is the index of the tab under the mouse, or nil. v.alive()
-- is false once a made part is gone (the root rebuilt by a map change). v.drop_all() drops every part.
local Parts=require('ui.kit.parts')
local HubView={}
HubView.GROUP='sbo_menu'
HubView.BODY='sbo_menu_body'
HubView.EDGE=2112 -- Kit units: the menu's right edge (55% of 3840).
HubView.STRIP={x=0,y=40,w=2112,h=240}
HubView.TABS=5
HubView.TAB_X,HubView.TAB_Y,HubView.TAB_STEP=160,120,266 -- Screen units: TABS tabs from 160, a tab key's icon at each end.
HubView.HINT_STEP,HubView.HINT_Y=400,1990
local EDGE,STRIP,TABS=HubView.EDGE,HubView.STRIP,HubView.TABS
local TAB_X,TAB_Y,TAB_STEP=HubView.TAB_X,HubView.TAB_Y,HubView.TAB_STEP
local HINT_STEP,HINT_Y=HubView.HINT_STEP,HubView.HINT_Y
local TAB_ICON_X=86 -- The left tab key's icon (UI_LeftShoulder: Q, the pad's LB); the right one after the last tab.
local HINTS=5 -- Hint parts at most.
local ROW_X,ROW_Y,PITCH,ZONE_DY,SLOTS=160,300,130,27,11
local FADE_W=400 -- The lobby's left gradient after the shade, ending at x 2512, left of EVE.
-- The pause menu's tab button (super /Script/SB.SBCommonTabButtonWidget): TextValue Text, then the native
-- RefreshDesign() puts it in TextBlock; FocusTabButton() and DefocusTabButton() set bFocused. Copied from
-- closet/ui/view.lua.
local TAB='/Game/Art/UI/Widget/GameMenu/Common/WB_Common_Tab_Btn.WB_Common_Tab_Btn_C'

-- The body group.
function HubView.body(o)
    local kit=o.kit
    kit.add(HubView.BODY,{x=0,y=0,w=3840,h=2160,fixed=true,hit=true},function(b)
        b.shade(0,0,EDGE,2160,{A=0.72})
        b.image(EDGE,0,FADE_W,2160,'shade_left') -- online/lobby/ui/lobby.lua's left gradient: the shade fades out.
        -- The dither under the hints ends with the shade: past it, beside EVE, it showed as a dark box.
        b.image(0,1860,EDGE,300,'dither',{A=0.8})
        local rows,list,side={},{},{}
        for i=1,SLOTS do
            local y=ROW_Y+(i-1)*PITCH+ZONE_DY
            rows[i],list[i],side[i]=b.row(ROW_X,y,1640),b.row(ROW_X,y,400),b.row(600,y,1450)
        end
        return {rows=rows,list=list,side=side,note=b.text(ROW_X,1760,'','name',nil,nil,{wrap=1640}),
            status=b.text(ROW_X,1820,'','hint'),hints=b.hints(112,HINT_Y,HINT_STEP,{{'move',''},{'enter',''},{'escape',''}})}
    end)
end

-- The strip. o: {kit, log, theme}.
function HubView.new(o)
    local kit,theme=o.kit,o.theme
    local P=Parts.new(kit,o.log,'hub')
    local call,sync=P.call,P.sync
    kit.add(HubView.GROUP,{x=STRIP.x,y=STRIP.y,w=STRIP.w,h=STRIP.h,fixed=true,hit=true},function(b)
        local tabs={}
        for i=1,TABS do tabs[i]=b.text(TAB_X+(i-1)*TAB_STEP,TAB_Y-STRIP.y,'','name') end
        return {tabs=tabs,title=b.text(EDGE-40,TAB_Y-STRIP.y,'','title',nil,{X=1,Y=0})}
    end)
    -- tabs: the tab parts (false: the kit text stands in); sig: their labels; focus: the active tab as last drawn.
    local tabs,sig,focus,keys,hint_parts,tab_broken={},nil,nil,{},{},false
    local function make_tab(i,label)
        if tab_broken then return false end
        local rec,why=kit.part(HubView.GROUP,TAB,TAB_X+(i-1)*TAB_STEP-STRIP.x,TAB_Y-STRIP.y,nil,nil,nil,true) -- hit: else no hover reaches it.
        if not rec then
            if not why:find('not up',1,true) then tab_broken=true; o.log('hub: '..why..'; the kit text in its place') end
            return false
        end
        call(rec,'tab label',function(w) w.TextValue=FText(label); w:RefreshDesign() end)
        return rec
    end
    local v={}
    function v.draw(s)
        local view=kit.view(HubView.GROUP)
        if not view then return end
        local labels=s.labels
        local whole=table.concat(labels,'|')==sig
        -- A tab left to its kit text is tried again at each draw while the UI is not up.
        for i=1,#labels do whole=whole and (tabs[i] and kit.alive(tabs[i])~=nil or tabs[i]==false and tab_broken) end
        if not whole then
            for _,rec in ipairs(tabs) do kit.drop(rec) end
            tabs,sig,focus={},table.concat(labels,'|'),nil
            for i,label in ipairs(labels) do tabs[i]=make_tab(i,label) end
        end
        for i=1,TABS do -- The kit text only where no part stands.
            local part=tabs[i]
            view.tabs[i].set(labels[i] and not part and labels[i] or '')
            view.tabs[i].color(i==s.active and theme.teal or theme.grey)
        end
        view.title.set(s.title or '')
        -- The tab keys' icons, as online/lobby/ui/lobby.lua shows them beside its settings tabs.
        sync(keys,HubView.GROUP,{Parts.hint(TAB_ICON_X,TAB_Y-STRIP.y,'','UI_LeftShoulder'),
            Parts.hint(TAB_X+#labels*TAB_STEP,TAB_Y-STRIP.y,'','UI_RightShoulder')},2)
        if focus~=s.active then
            focus=s.active
            for i,rec in ipairs(tabs) do
                call(rec,'tab focus',function(w) if i==s.active then w:FocusTabButton() else w:DefocusTabButton() end end)
            end
        end
        -- The hint row, right to left from EDGE, in the body: SB's hint parts; the kit's key and label show only
        -- where a part is not alive.
        local hints,specs=s.hints or {},{}
        for i,h in ipairs(hints) do
            if i<=HINTS then specs[i]=Parts.hint(EDGE-HINT_STEP*i,HINT_Y,h[1],h[2],h[3]) end
        end
        sync(hint_parts,HubView.BODY,specs,HINTS)
        local body=kit.view(HubView.BODY)
        if body then
            for i,slot in ipairs(body.hints) do
                local game=kit.alive(hint_parts[i])
                slot.set(not game and hints[i] and hints[i][1] or '')
                body.hints.icons[i].show(not game and hints[i]~=nil)
            end
        end
    end
    -- The tab under the mouse (its index), or nil.
    function v.tab_hovered()
        local hit
        for i,rec in ipairs(tabs) do
            call(rec,'tab hover',function(w) if w.Button_Action:IsHovered() then hit=hit or i end end)
        end
        return hit
    end
    -- false once a part made since the open is gone.
    function v.alive()
        for _,set in ipairs({tabs,keys,hint_parts}) do
            for _,rec in pairs(set) do if rec and not kit.alive(rec) then return false end end
        end
        return true
    end
    function v.drop_all()
        for _,set in ipairs({tabs,keys,hint_parts}) do
            for _,rec in pairs(set) do kit.drop(rec) end
        end
        tabs,sig,focus,keys,hint_parts={},nil,nil,{},{}
    end
    return v
end
return HubView
