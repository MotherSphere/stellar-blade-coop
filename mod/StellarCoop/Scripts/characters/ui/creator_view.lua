-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The character creator's screen (coop character pick): characters/ui/creator.lua's model drawn with ui/kit parts over
-- SB's menu stage, in the layout of the approved mock (1920x1080 px), doubled to the kit's 3840x2160 units. Kit group
-- GROUP holds the tabs between Q and E, the "Username:" line under them, the list of Creator.SHOWN rows from y 452 at
-- a 120-unit pitch (the mock's y 226 and 60 px) with the "more" arrow at y 1912 (the mock's 956), the name between two
-- arrows under the figure with n / N, Lily's outfit row with k / 7, the right pane read from the roster row, the
-- Identity tab's answer line, the "Keep this choice?" question and the key hints. Kit group NAME holds the Identity
-- tab's text box alone, so it shows on that tab only.
-- Open, the screen holds the game's input with the mouse cursor: as NAME on the Identity tab with the sign-in (the
-- text box has the keys), else as GROUP. The game is not paused. The input comes back BACK s after a close. Select
-- does nothing for ARM s after the open: the console's Enter that typed coop character pick reaches the Enter bind too.
-- o: kit, model (Creator.new's), words() (ui/text's table), log(line), enter() (SB's menu stage entered: ok, why),
-- signed() (signed in to SBO), steam() (the Steam name), stored() (coop-creator.txt's id or nil), now() (os.clock).
local Creator=require('characters.ui.creator')
local Roster=require('characters.roster')
local THEME=require('ui.kit.kit').THEME
local T=require('ui.text')
local View={}
View.GROUP='character_creator'
View.NAME='character_creator_name'
View.BACK=0.15 -- s before the game's input comes back after a close (the old closet menu's Menu.BACK).
View.ARM=0.3 -- s after the open while Select does nothing (the old closet menu's Menu.ARM).
View.CHECK=1 -- s between two runs of the model's tick: its guards and the name check's answer.
local TAB_X,TAB_Y,TAB_STEP=1520,88,400 -- The three tab labels, centred; Q and E outside them.
local USER_Y,HEAD_Y=236,356
local LIST_X,LIST_Y,PITCH,LIST_W=200,452,120,416
local MORE_X,MORE_Y=366,1912
local PICK_X,PICK_Y,ARROW_DX=1920,1684,320 -- The name under the figure and its arrows.
local OUTFIT_Y,OUTFIT_DX=1840,300
local PANE_X,PANE_R,PANE_Y,PANE_W,ROW_STEP=2680,3540,452,860,72
local FIELD_X,FIELD_Y,FIELD_W,FIELD_H=200,452,1100,96
local ASK_X,ASK_Y,ASK_W,ASK_H=1420,880,1000,400
local HINT_X,HINT_Y,HINT_STEP=2440,1990,440
-- The pane's rows for row id ('eve' or a roster id) in words c: size, animated face, hair, outfits (n of them).
function View.facts(c,id,n)
    local row=Roster.get(id)
    if not row then return {{c.size,c.eve_size},{c.face,c.yes},{c.hair,c.physics},{c.outfits,tostring(n)}} end
    return {{c.size,row.resize and c.own or c.eve_size},{c.face,row.hide_face and c.no or c.yes},
        {c.hair,row.hair and row.hair.anim and c.physics or c.body},{c.outfits,tostring(n)}}
end
function View.new(o)
    local kit,model,log=o.kit,o.model,o.log or function() end
    local now=o.now or os.clock
    local self={}
    local entries=Creator.entries()
    local open,held,back_at,opened,check_at,shown_tab=false,nil,nil,0,0,nil
    local function words() return o.words and o.words() or T.en end
    kit.add(View.GROUP,{x=0,y=0,w=3840,h=2160,hit=true,fixed=true},function(b)
        local v={tabs={},bars={},rows={},pane={}}
        v.q=b.text(TAB_X-300,TAB_Y,'Q','item',THEME.text,{X=0.5,Y=0})
        v.e=b.text(TAB_X+2*TAB_STEP+300,TAB_Y,'E','item',THEME.text,{X=0.5,Y=0})
        for i=1,3 do
            v.tabs[i]=b.text(TAB_X+(i-1)*TAB_STEP,TAB_Y,'','item',THEME.grey,{X=0.5,Y=0})
            v.bars[i]=b.image(TAB_X+(i-1)*TAB_STEP-100,TAB_Y+62,200,6,nil,THEME.white)
        end
        v.user=b.text(LIST_X,USER_Y,'','status',THEME.grey)
        v.mark=b.image(LIST_X,HEAD_Y+6,36,36,'mark',THEME.text)
        v.head=b.text(LIST_X+52,HEAD_Y,'','item',THEME.text)
        for i=1,Creator.SHOWN do v.rows[i]=b.row(LIST_X,LIST_Y+(i-1)*PITCH+12,LIST_W,150) end
        v.more=b.image(MORE_X,MORE_Y,36,22,'chevron',THEME.grey)
        v.more.turn(180)
        v.name=b.text(PICK_X,PICK_Y,'','title',THEME.white,{X=0.5,Y=0})
        v.left=b.image(PICK_X-ARROW_DX,PICK_Y+12,36,36,'chevron',THEME.white)
        v.right=b.image(PICK_X+ARROW_DX-36,PICK_Y+12,36,36,'chevron',THEME.white)
        v.left.turn(-90); v.right.turn(90)
        v.left_zone=b.row(PICK_X-ARROW_DX-20,PICK_Y,80,0)
        v.right_zone=b.row(PICK_X+ARROW_DX-60,PICK_Y,80,0)
        v.count=b.text(PICK_X,PICK_Y+90,'','status',THEME.grey,{X=0.5,Y=0})
        v.outfit=b.text(PICK_X,OUTFIT_Y,'','name',THEME.text,{X=0.5,Y=0})
        v.outfit_left=b.image(PICK_X-OUTFIT_DX,OUTFIT_Y+8,24,24,'chevron',THEME.grey)
        v.outfit_right=b.image(PICK_X+OUTFIT_DX-24,OUTFIT_Y+8,24,24,'chevron',THEME.grey)
        v.outfit_left.turn(-90); v.outfit_right.turn(90)
        v.outfit_left_zone=b.row(PICK_X-OUTFIT_DX-20,OUTFIT_Y-12,70,0)
        v.outfit_right_zone=b.row(PICK_X+OUTFIT_DX-50,OUTFIT_Y-12,70,0)
        v.title=b.text(PANE_X,PANE_Y,'','title',THEME.warn)
        for i=1,4 do
            local y=PANE_Y+100+(i-1)*ROW_STEP
            v.pane[i]={b.text(PANE_X,y,'','body',THEME.grey),b.text(PANE_R,y,'','body',THEME.text,{X=1,Y=0})}
        end
        v.online_mark=b.image(PANE_X,PANE_Y+100+4*ROW_STEP+46,36,36,'mark',THEME.text)
        v.online=b.text(PANE_X+52,PANE_Y+100+4*ROW_STEP+40,'','item',THEME.text)
        v.note=b.text(PANE_X,PANE_Y+100+4*ROW_STEP+110,'','status',THEME.grey,nil,{wrap=PANE_W})
        v.line=b.text(FIELD_X,FIELD_Y,'','body',THEME.text,nil,{wrap=FIELD_W})
        v.answer=b.text(FIELD_X,FIELD_Y+FIELD_H+40,'','body',THEME.grey,nil,{wrap=FIELD_W})
        v.ask_back=b.image(ASK_X,ASK_Y,ASK_W,ASK_H,nil,THEME.panel)
        v.ask=b.text(ASK_X+ASK_W/2,ASK_Y+50,'','title',THEME.text,{X=0.5,Y=0})
        v.yes=b.row(ASK_X+100,ASK_Y+170,ASK_W-200,0)
        v.no=b.row(ASK_X+100,ASK_Y+270,ASK_W-200,0)
        v.hints=b.hints(HINT_X,HINT_Y,HINT_STEP,{{'arrows',''},{'enter',''},{'escape',''}})
        return v
    end)
    kit.add(View.NAME,{x=0,y=0,w=3840,h=2160,fixed=true},function(b)
        return {field=b.field(FIELD_X,FIELD_Y,FIELD_W,FIELD_H,'')}
    end)
    -- The holder the tab wants: the text box's group on the Identity tab with the sign-in, else the screen's.
    local function wanted() return model.state().tab==1 and o.signed() and View.NAME or View.GROUP end
    local function hold()
        local want=wanted()
        if want==held then return end
        held=want
        kit.show(View.NAME,want==View.NAME) -- Shown first: the input gives the box its keyboard focus.
        kit.input(true,want,true,true)
    end
    local function draw()
        local v=open and kit.view(View.GROUP)
        if not v then return end
        local w=words()
        local c=w.characters.creator
        local s=model.state()
        local tab,signed=s.tab,o.signed()
        local char,confirm=tab==2,tab==3
        if tab==1 and shown_tab~=1 then -- The text box shows what the model holds, not what was typed and left.
            local name=kit.view(View.NAME)
            if name then name.field.set(s.text); name.field.hint(c.hint) end
        end
        shown_tab=tab
        for i,key in ipairs({'identity','character','confirm'}) do
            v.tabs[i].set(c[key])
            v.tabs[i].color(i==tab and THEME.white or i<tab and THEME.text or THEME.grey)
            v.bars[i].show(i==tab)
        end
        local user=s.text~='' and s.text or o.steam() or ''
        v.user.set(c.user:format(user))
        v.mark.show(char)
        v.head.set(char and c.head or '')
        local n,count=model.count()
        local l=model.list()
        for i=1,Creator.SHOWN do
            local e=char and entries[l.top+i]
            if e then
                local note=#e.rows>1 and c.outfits_note:format(#e.rows) or ''
                v.rows[i].set(e.name,note,l.top+i==n and 'focus' or 'normal')
            else v.rows[i].set('','','normal') end
        end
        v.more.show(char and l.more)
        local e=entries[n]
        v.name.set((char or confirm) and e.name or '')
        v.name.color(char and s.focus=='outfit' and THEME.grey or THEME.white)
        v.left.show(char); v.right.show(char)
        v.count.set((char or confirm) and n..' / '..count or '')
        local k,kk,label=model.outfit(c)
        v.outfit.set((char or confirm) and k and label..'   '..k..' / '..kk or '')
        v.outfit.color(s.focus=='outfit' and THEME.white or THEME.text)
        v.outfit_left.show(char and k~=nil); v.outfit_right.show(char and k~=nil)
        v.title.set((char or confirm) and e.name or '')
        local rows=char and View.facts(c,model.id(),#e.rows)
            or confirm and {{c.name,user},{c.character,k and e.name..' ('..label..')' or e.name}} or {}
        for i,p in ipairs(v.pane) do
            p[1].set(rows[i] and rows[i][1] or '')
            p[2].set(rows[i] and rows[i][2] or '')
        end
        v.online_mark.show(char or confirm)
        v.online.set((char or confirm) and c.online or '')
        v.note.set((char or confirm) and c.note or '')
        v.line.set(tab==1 and not signed and c.steam:format(o.steam() or '')..'\n'..c.signin or '')
        local answer=tab==1 and signed and (s.checking and c.checking or model.answer_text(w.sboname)) or nil
        v.answer.set(answer or '')
        v.ask_back.show(s.asking)
        v.ask.set(s.asking and c.keep or '')
        v.yes.set(s.asking and c.yes or '','','normal')
        v.no.set(s.asking and c.no or '','','normal')
        local h=v.hints
        h[1].set(char and not s.asking and w.lobby.hint.change or '')
        h.icons[1].show(char and not s.asking)
        h[2].set(s.asking and c.yes or w.hint.select)
        h[3].set(w.hint.back)
    end
    -- The model closed (Confirm, Retour, a guard): the screen goes, the input comes back BACK s later.
    local function finish(why)
        open=false
        kit.show(View.GROUP,false)
        kit.show(View.NAME,false)
        kit.sound('close')
        back_at=now()+View.BACK
        log('creator: closed'..(why and ': '..why or ''))
    end
    function self.is_open() return open end
    -- Typing in the text box: the letters, Space, Q and E are the box's (main/keys.lua sends it the arrows only).
    function self.typing() return open and held==View.NAME end
    -- tab: 1 to 3; at: the id shown first (coop-creator.txt's when nil). The model's guards first, then SB's menu
    -- stage entered: true, or false and why (English, for the log and the console).
    function self.open(tab,at)
        if open then return false,'the character creator is open' end
        if kit.off() or not kit.ready() then return false,'the character creator needs the co-op UI' end
        local ok,why=model.open(tab,at or o.stored())
        if not ok then return false,why end
        local ran,entered,refused=pcall(o.enter)
        if not ran then entered,refused=false,'the menu stage could not be entered: '..tostring(entered) end
        if not entered then
            model.close()
            return false,refused
        end
        open,held,back_at,opened,check_at,shown_tab=true,nil,nil,now(),now()+View.CHECK,nil
        kit.show(View.GROUP,true)
        kit.sound('open')
        hold()
        draw()
        log('creator: open on tab '..(tab or 1)..' with '..model.id())
        return true,'The character creator is open.'
    end
    -- Closed with nothing saved (coop ui reset, a map change, coop off).
    function self.close()
        if model.is_open() then model.close() end
        if open then finish('closed') end
    end
    -- coop off: closed, the input back at once (no tick runs after coop off).
    function self.stop()
        self.close()
        back_at=nil
        if held then kit.input(false,held) end
        held=nil
    end
    -- The thing under the mouse: 'row' and the entry, or an arrow's or the question's word.
    local function under()
        local v=kit.view(View.GROUP)
        if not v then return nil end
        local s=model.state()
        if s.asking then
            if v.yes.hovered() then return 'yes' end
            if v.no.hovered() then return 'no' end
            return nil
        end
        if s.tab~=2 then return nil end
        for i,r in ipairs(v.rows) do
            if r.hovered() then return 'row',model.list().top+i end
        end
        if v.left_zone.hovered() then return 'left','up' end
        if v.right_zone.hovered() then return 'right','up' end
        if v.outfit_left_zone.hovered() then return 'left','down' end
        if v.outfit_right_zone.hovered() then return 'right','down' end
    end
    -- A key, the pad or the mouse: up, down, left, right, select, back, tab_left (Q, LB), tab_right (E, RB),
    -- refresh (F, Y: No on the question) or click (a left click).
    function self.nav(what)
        if not open then return end
        local s=model.state()
        if what=='click' then
            local thing,arg=under()
            if thing=='row' then model.pick(arg)
            elseif thing=='yes' or thing=='no' then model.press(thing)
            elseif thing then model.press(arg); model.press(thing) end
            if thing then kit.sound(thing=='no' and 'back' or 'select') end
        elseif what=='select' then
            if now()<opened+View.ARM then return end
            if held==View.NAME then
                local name=kit.view(View.NAME)
                local text=name and name.field.text()
                if text and text~=s.text then model.type(text) end
            end
            kit.sound('select')
            model.press('select')
        elseif what=='tab_left' or what=='tab_right' then
            kit.sound('tab')
            model.press(what=='tab_left' and 'prev' or 'next')
        elseif what=='refresh' then
            if s.asking then model.press('no') end
        elseif what=='back' then
            kit.sound('back')
            model.press('back')
        elseif what=='up' or what=='down' or what=='left' or what=='right' then
            if s.tab==2 and not s.asking then kit.sound('move') end
            model.press(what)
        end
        if not model.is_open() then return finish() end
        hold()
        draw()
    end
    -- The characters tick (each 250 ms): the input back once due; while open, the model's tick each CHECK s (a failed
    -- guard closes it with nothing saved; the name check's answer), then the screen drawn again.
    function self.tick()
        local t=now()
        if back_at and t>=back_at then
            back_at=nil
            if held then kit.input(false,held) end
            held=nil
        end
        if not open then return end
        if kit.off() then return self.close() end
        if t>=check_at then
            check_at=t+View.CHECK
            local why=model.tick()
            if not model.is_open() then return finish(why) end
        end
        hold()
        draw()
    end
    return self
end
return View
