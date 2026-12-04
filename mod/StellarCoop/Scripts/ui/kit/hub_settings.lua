-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's Settings tab (the TAB CONTRACT of ui/kit/hub.lua): ui/kit/online_model.lua's categories with the rows
-- that hold a setting (a key, a player's mute, Reset all keys), in the layout of SB's Settings page: the sections on
-- the left (o.list), the focused section's rows on the right (o.rows), its description under them. Two focus levels:
-- select or right on the list goes into the rows, back in the rows returns to the list, back on the list closes. A row
-- is pressed through the co-op menu's own model (online_page.lua's Page.ask); a key row waits for the next key
-- (capture): while it waits the tab takes every word, so the menu neither switches tab nor closes. The mouse: a click
-- on a section picks it, a click on a row focuses and presses it, and each HOVER s a slot the mouse moved onto takes
-- the focus (a header never does, nor any slot while a key row waits).
-- o: {rows=ui/kit/rows.lua's on the right, list=its on the left, words=function() -> ui/text words,
-- guide_words=function() -> ui/text/guide words, ctx=function() -> online_model's ctx, actions=main's {act, bind},
-- sound=function(name) the kit's or nil, log=}. Sounds as the old F5 panel's: move, select, change (a value stepped),
-- back.
local Page=require('ui.kit.online_page')
local Online=require('ui.kit.online_model')
local HubSettings={HOVER=0.1}

-- A row the tab keeps: a setting with a key, a player's mute, Reset all keys.
function HubSettings.keep(row) return (row.key or row.member or row.id=='reset_keys') and true or false end

-- online_model's categories for ctx with the kept rows only; a section or a category left empty drops. model:
-- the online_model instance whose rows a press goes through (default: a new one).
function HubSettings.categories(ctx,model)
    local out={}
    for _,cat in ipairs((model or Online.new()).categories(ctx)) do
        local sections={}
        for _,sec in ipairs(cat.sections) do
            local rows={}
            for _,row in ipairs(sec.rows) do if HubSettings.keep(row) then rows[#rows+1]=row end end
            if #rows>0 then sections[#sections+1]={id=sec.id,rows=rows} end
        end
        if #sections>0 then out[#out+1]={id=cat.id,sections=sections} end
    end
    return out
end

-- The index of the spec whose look is 'focus', or nil.
local function focused(specs)
    for i,s in ipairs(specs) do if s and s.look=='focus' then return i end end
end

function HubSettings.new(o)
    local tab={id='settings'}
    local function sound(name) if o.sound then o.sound(name) end end
    local model=Online.new()
    local cur,ctx,cats,note=Page.cursor(),{},{},nil
    local hover,acc,active=false,0,false -- hover: the slot under the mouse at the last look (false: none yet).
    local function now()
        ctx=o.ctx()
        cats=HubSettings.categories(ctx,model)
        cur.cat=math.max(1,math.min(cur.cat,math.max(#cats,1)))
        return cats
    end
    -- The line index (headers count) of the row in the rows window's slot i, or nil: no row there.
    local function line_at(slot)
        local list=cats[cur.cat] and Page.lines(cats[cur.cat]) or {}
        local p=Page.place(list,cur.top)[slot]
        return p and not list[p.i].head and p.i or nil
    end
    local function moved() model.forget(); cur.note=nil end
    function tab.title(words) return words.hub.tabs.settings end
    function tab.enter()
        cur,note,hover,acc=Page.cursor(),nil,false,0
        now(); model.forget()
    end
    function tab.leave(done) cur.capturing=nil; model.forget(); done(true) end
    function tab.draw()
        active=true
        now()
        local specs=Page.specs(cats,cur,o.words(),o.guide_words(),ctx)
        o.list.draw(specs.list,focused(specs.list))
        o.rows.draw(specs.rows,focused(specs.rows),specs.detail.desc)
    end
    function tab.drop() active=false; cur.capturing=nil; o.list.drop(); o.rows.drop() end
    -- The frame's hints, but while a key row waits: Enter (select) puts back the key's default (the old F5 panel's).
    function tab.hints()
        if not cur.capturing then return nil end
        local w=o.words().hint
        return {{w.move,'UI_DPad_Up','UI_DPad_Down'},{w.default,'Positive'},{w.back,'Negative'}}
    end
    function tab.capturing() return cur.capturing~=nil end
    -- A key pressed while a key row waits: through the co-op menu's bind. Taken: the wait ends. Refused: it goes on,
    -- the why in the pane. True when the wait took the key (even a refused one), false when no key row waits.
    local function take(name)
        local taken,_,n=o.actions.bind(cur.capturing,name)
        cur.note=n
        if taken then cur.capturing=nil end
    end
    function tab.capture(name)
        if not cur.capturing then return false end
        take(name)
        return true
    end
    -- The row under the cursor pressed with word (Page.press's) through the co-op menu's model.
    local function press(word)
        local cat=cats[cur.cat]
        local line=cat and Page.lines(cat)[cur.row]
        line=line and line.row
        if not line then return end
        local how,dir=Page.press(line,word)
        if not how or how=='sub' then return end
        sound(how=='change' and 'change' or 'select')
        ctx=o.ctx()
        local action,key,text=Page.ask(model,ctx,line,how,dir,os.clock())
        if not action then return end
        if action=='rebind' then cur.capturing,cur.note=key,o.words().capture; return end
        local _,n=o.actions.act(action,key,text,ctx)
        cur.note=n
        Page.keep(cur,now(),cat.id,line)
    end
    function tab.nav(word)
        now()
        if cur.capturing then
            local how=Page.wait(word)
            if how=='stop' then cur.capturing,cur.note=nil,nil; sound('back') elseif how then take(how) end
            return nil
        end
        if not cur.list and (word=='select' or word=='left' or word=='right') then press(word); return nil end
        if word=='click' then
            local i=o.list.hovered()
            if i and cats[i] then
                cur.list,cur.cat,cur.row,cur.top=true,i,Page.first(Page.lines(cats[i])),0
                moved(); return nil
            end
            local r=line_at(o.rows.hovered() or 0)
            if r then cur.list,cur.row=false,r; moved(); press('select') end
            return nil
        end
        local a=Page.move(cur,cats,word)
        moved()
        if word=='up' or word=='down' then sound('move')
        elseif word=='back' then sound('back')
        elseif word=='select' or word=='right' then sound('select') end
        return a
    end
    function tab.tick(dt)
        if not active then return end
        acc=acc+dt
        if acc<HubSettings.HOVER then return end
        acc=0
        now()
        local l,r=o.list.hovered(),o.rows.hovered()
        local at=l and 'l'..l or r and 'r'..r or nil
        local was=hover
        hover=at
        if was==false or at==was or cur.capturing then return end -- Waiting for a key: the mouse moves nothing.
        if l and cats[l] then
            if cur.list and cur.cat==l then return end
            cur.list,cur.cat,cur.row,cur.top=true,l,Page.first(Page.lines(cats[l])),0
        else
            local row=line_at(r or 0)
            if not row or (not cur.list and cur.row==row) then return end
            cur.list,cur.row=false,row
        end
        moved()
        sound('move')
        tab.draw()
    end
    return tab
end
return HubSettings
