-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's Help tab (the TAB CONTRACT of ui/kit/hub.lua): the first-launch guide (the menu closes, then the guide
-- opens through actions.away), Write a bug report (runs in place, its note in the detail line), then one row per
-- test-tool page that has a title (o.pages). A page row opens the page: its rows run select (and step on left and
-- right) and show the note they answer; its headings (head=true) show as headers that the focus skips. A list longer
-- than SLOTS rows scrolls with the focus. Back closes an open page, with no page open it closes the menu. The mouse: a
-- click presses the hovered row, and each HOVER s a row the mouse moved onto takes the focus.
-- o: {rows=ui/kit/rows.lua's, words=function() -> ui/text words, guide_words=function() -> ui/text/guide words,
-- actions=main's {act, away}, pages=function() -> the pages ({title=function(words) -> text or nil,
-- rows=function(words) -> {{id=, label=, value=, select=function() -> ok, note, step=function(dir) -> ok, note}}}),
-- close=function() the menu's close, sound=function(name) the kit's or nil, version=the mod's version (on the status
-- line, as the old F5 panel showed it) or nil, log=}. Sounds as the old F5 panel's:
-- move, select, change (a page row stepped), back.
-- o.id: the tab's id and its word in words.hub.tabs (default 'help'). o.plain: no Guide and bug report rows, the tab
-- shown only while a page has a title, the open page's title on the status line. The Modes tab is a plain one: the
-- modules' MODES pages (main/ui.lua).
local HubHelp={HOVER=0.1}
HubHelp.SLOTS=11 -- The rows shown at once (main/ui.lua's layout count for the main rows): a longer page scrolls.

function HubHelp.new(o)
    local tab={id=o.id or 'help'}
    local function sound(name) if o.sound then o.sound(name) end end
    local page,focus,note,back=nil,1,nil,1 -- page: the open page; back: the list's focus to return to.
    local hover,acc,active=false,0,false
    local top=0 -- The rows above the first slot.
    -- The rows now: the open page's, else guide and report (not plain) and the titled pages; the focus kept inside
    -- them.
    local function list()
        local words,out=o.words(),{}
        if page then
            for _,r in ipairs(page.rows(words)) do out[#out+1]=r end
        else
            if not o.plain then
                out[1]={id='guide',label=o.guide_words().row}
                out[2]={id='report',label=words.row.report}
            end
            for _,p in ipairs(o.pages()) do
                local title=p.title(words)
                if title then out[#out+1]={id='page',label=title,page=p} end
            end
        end
        focus=math.max(1,math.min(focus,math.max(#out,1)))
        for _=1,#out do if out[focus].head then focus=focus%#out+1 end end -- Off a heading (the next row down).
        return out
    end
    local function row(slot) local r=list()[top+slot]; return r and not r.head and r or nil end
    function tab.title(words)
        if not o.plain then return words.hub.tabs[tab.id] end
        for _,p in ipairs(o.pages()) do if p.title(words) then return words.hub.tabs[tab.id] end end
    end
    -- p: a page to open as Select on its row opens it (a module's spot); pick: the focus on its first row pick is true
    -- for. A page not listed: the list.
    function tab.enter(p,pick)
        page,focus,note,back,hover,acc,top=nil,1,nil,1,false,0,0
        for i,r in ipairs(p and list() or {}) do
            if r.page==p then page,back=p,i; break end
        end
        for i,r in ipairs(page and pick and list() or {}) do
            if not r.head and pick(r) then focus=i; break end
        end
    end
    function tab.leave(done) done(true) end
    function tab.draw()
        active=true
        local all,specs,n=list(),{},HubHelp.SLOTS
        -- Scrolled to keep the focused row and the ones above and below it in view (ui/kit/menu.lua's rule).
        top=math.max(0,math.min(top,#all-n))
        if focus<=top+1 then top=math.max(0,focus-2) elseif focus>=top+n then top=math.min(#all-n,focus-n+1) end
        for i=1,n do
            local r=all[top+i]
            if r then
                specs[i]=r.head and {kind='header',label=r.label} or {kind='option',label=r.label,value=r.value or ''}
            end
        end
        o.rows.draw(specs,focus-top,note or '',o.version or page and o.plain and page.title(o.words()) or '')
    end
    function tab.drop() active=false; o.rows.drop() end
    function tab.hints() return nil end
    local function press(word)
        local r=list()[focus]
        if not r then return end
        note=nil
        if page then
            local f=word=='select' and r.select or r.step
            if f then note=select(2,f(word=='left' and -1 or 1)) end
        elseif word~='select' then return
        elseif r.id=='guide' then o.close(); o.actions.away('guide')
        elseif r.id=='report' then note=select(2,o.actions.act('report'))
        else page,back,focus=r.page,focus,1 end
    end
    function tab.nav(word)
        if word=='back' then
            sound('back')
            if not page then return 'close' end
            page,focus,note=nil,back,nil
        elseif word=='up' or word=='down' then
            local rows=list()
            for _=1,#rows do
                focus=(focus-1+(word=='up' and -1 or 1))%#rows+1
                if not rows[focus].head then break end
            end
            note=nil
            sound('move')
        elseif word=='select' or (page and (word=='left' or word=='right')) then
            sound(word=='select' and 'select' or 'change')
            press(word)
        elseif word=='click' then
            local slot=o.rows.hovered()
            if slot and row(slot) then focus=top+slot; sound('select'); press('select') end
        end
    end
    function tab.tick(dt)
        if not active then return end
        acc=acc+dt
        if acc<HubHelp.HOVER then return end
        acc=0
        local slot=o.rows.hovered()
        local moved=hover~=false and slot~=hover
        hover=slot
        if moved and slot and row(slot) then
            focus,note=top+slot,nil
            sound('move')
            tab.draw()
        end
    end
    return tab
end
return HubHelp
