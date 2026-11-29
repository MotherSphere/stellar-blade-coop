-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's Help tab (the TAB CONTRACT of ui/kit/hub.lua): the first-launch guide (the menu closes, then the guide
-- opens through actions.away), Write a bug report (runs in place, its note in the detail line), then one row per
-- test-tool page that has a title (o.pages). A page row opens the page: its rows run select (and step on left and
-- right) and show the note they answer. Back closes an open page, with no page open it closes the menu. The mouse: a
-- click presses the hovered row, and each HOVER s a row the mouse moved onto takes the focus.
-- o: {rows=ui/kit/rows.lua's, words=function() -> ui/text words, guide_words=function() -> ui/text/guide words,
-- actions=main's {act, away}, pages=function() -> the pages ({title=function(words) -> text or nil,
-- rows=function(words) -> {{id=, label=, value=, select=function() -> ok, note, step=function(dir) -> ok, note}}}),
-- close=function() the menu's close, log=}.
local HubHelp={HOVER=0.1}

function HubHelp.new(o)
    local tab={id='help'}
    local page,focus,note,back=nil,1,nil,1 -- page: the open page; back: the list's focus to return to.
    local hover,acc,active=false,0,false
    -- The rows now: the open page's, else guide, report and the titled pages; the focus kept inside them.
    local function list()
        local words,out=o.words(),{}
        if page then
            for _,r in ipairs(page.rows(words)) do out[#out+1]=r end
        else
            out[1]={id='guide',label=o.guide_words().row}
            out[2]={id='report',label=words.row.report}
            for _,p in ipairs(o.pages()) do
                local title=p.title(words)
                if title then out[#out+1]={id='page',label=title,page=p} end
            end
        end
        focus=math.max(1,math.min(focus,math.max(#out,1)))
        return out
    end
    function tab.title(words) return words.hub.tabs.help end
    function tab.enter() page,focus,note,back,hover,acc=nil,1,nil,1,false,0 end
    function tab.leave(done) done(true) end
    function tab.draw()
        active=true
        local specs={}
        for i,r in ipairs(list()) do specs[i]={kind='option',label=r.label,value=r.value or ''} end
        o.rows.draw(specs,focus,note or '')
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
            if not page then return 'close' end
            page,focus,note=nil,back,nil
        elseif word=='up' or word=='down' then
            focus=(focus-1+(word=='up' and -1 or 1))%#list()+1
            note=nil
        elseif word=='select' or (page and (word=='left' or word=='right')) then press(word)
        elseif word=='click' then
            local slot=o.rows.hovered()
            if slot and list()[slot] then focus=slot; press('select') end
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
        if moved and slot and list()[slot] then
            focus,note=slot,nil
            tab.draw()
        end
    end
    return tab
end
return HubHelp
