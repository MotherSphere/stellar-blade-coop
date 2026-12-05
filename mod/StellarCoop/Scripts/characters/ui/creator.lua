-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The character creator's model: tabs Identity (1), Character (2) and Confirm (3). The list holds EVE first, then the
-- characters in the order of the approved mock. Lily's seven roster rows (of='lily') are one entry: its outfit row
-- k / 7 walks them, each labelled with the text between parentheses in the row's name, the plain row with the word
-- base the view passes. Left and right change the entry, or the outfit while the outfit row has the focus. Up and down
-- move between the two rows. The list shows SHOWN rows and scrolls to keep the shown entry in view.
-- Valider: on Identity a new name is checked alone (o.name_check). A free answer moves on to Character. The current
-- SBO name moves on with no check. A too_soon answer shows its date: the next Valider moves on and Confirm sends no
-- name. Every other answer keeps the player on Identity. Without the sign-in (o.signed false) Valider moves on. On
-- Confirm it sets the checked name, writes coop-creator.txt and its id in o.unsent (the mark of a pick the server has
-- not taken yet; characters/arrival.lua clears it), sends the character to the server (signed in only), wears it
-- (o.put, or o.off for EVE), restores the stage EVE, leaves the stage and closes.
-- Retour goes one tab back. On Identity it closes with nothing saved, after "Keep this choice?" when the pick or the
-- name changed since the open: Yes (select) confirms, No closes with nothing saved, Back stays.
-- The guards are functions (o.guards, each answering ok, why): the open refuses on the first that fails, a tick
-- closes on it. The model holds no stage code: o.show, o.restore, o.leave and o.warm are the wiring's. An open whose
-- o.show raises gives the stage EVE back and stays closed. An open that shows passes o.warm (optional) the roster ids
-- from the shown entry outwards, so the stage loads the neighbours' assets first.
local Roster=require('characters.roster')
local Creator={}
Creator.ORDER={'eve','tachy','raven','kaya','scarlet','enya','mothersphere','rael','roxanne','lily','iberis','kara',
    'hazel'}
Creator.SHOWN=12 -- The rows the mock's list fits at its 60 px pitch.
Creator.NAME_BYTES=48 -- online/mmo/mmo.lua's Mmo.NAME_BYTES: a longer name is never checked.
-- A name answer's key in ui/text's sboname words (as online/mmo/rule.lua's Rule.name_text maps them).
local WORDS={name_reserved='reserved',name_blocked='blocked',name_sanction='sanction',name_taken='taken',
    rate_limited='rate_limited',refused='refused',unreachable='unreachable',length='length'}
-- The entries: {id, name, rows (roster ids, 'eve' for EVE)}.
function Creator.entries()
    local out={}
    for _,id in ipairs(Creator.ORDER) do
        local rows={}
        for _,r in ipairs(Roster.list) do if Roster.get(r).of==id then rows[#rows+1]=r end end
        if #rows==0 then rows[1]=id end
        out[#out+1]={id=id,name=id=='eve' and 'EVE' or Roster.get(id).name,rows=rows}
    end
    return out
end
function Creator.new(o)
    local self={}
    local entries=Creator.entries()
    local open,tab,i,k,focus,top,start=false,1,1,1,'character',0,nil
    local text,answer,checking,free,too_soon,asking
    local function id() return entries[i].rows[k] end
    local function current() local s=o.name_state(); return s and s.name end
    local function guard()
        for _,g in ipairs(o.guards) do
            local ok,why=g()
            if not ok then return why or 'guard' end
        end
    end
    local function keep_in_view()
        if i<=top then top=i-1 elseif i>top+Creator.SHOWN then top=i-Creator.SHOWN end
    end
    local function show() keep_in_view(); o.show(id()) end
    -- The roster's ids from the shown entry outwards (its rows, the next entry, the one before, two on, two back...).
    local function around()
        local ids,n={},#entries
        for d=0,n-1 do
            local j=(i-1+(d%2==1 and 1 or -1)*((d+1)//2))%n+1
            for _,r in ipairs(entries[j].rows) do if r~='eve' then ids[#ids+1]=r end end
        end
        return ids
    end
    local function closed()
        open=false
        o.restore()
        o.leave()
    end
    local function confirm()
        local pick=id()
        if o.signed() and free then o.set_name(free) end
        o.store.save(pick)
        o.unsent.save(pick)
        if o.signed() then o.put_character(pick) end
        if pick=='eve' then o.off() else o.put(pick) end
        closed()
    end
    local function identity()
        if checking then return end
        if not o.signed() or too_soon or text==current() then free=nil; tab=2; return end
        if text=='' or #text>Creator.NAME_BYTES then answer={word='length'}; return end
        local s=o.name_state()
        if o.name_check(text) then checking={text=text,note=s and s.note or 0}
        else answer={word='unreachable'} end
    end
    local function step(d)
        if focus=='outfit' then k=(k-1+d)%#entries[i].rows+1
        else i=(i-1+d)%#entries+1; k=1 end
        show()
    end
    -- tab: 1 to 3 (default 1); at: the id shown first ('eve' or a roster id; an unknown one gives EVE).
    function self.open(at_tab,at)
        if open then return false,'open' end
        local why=guard()
        if why then return false,why end
        tab,i,k,focus,top=at_tab or 1,1,1,'character',0
        for n,e in ipairs(entries) do for m,r in ipairs(e.rows) do if r==at then i,k=n,m end end end
        start,text,answer,checking,free,too_soon,asking=id(),current() or '',nil,nil,nil,false,false
        local ok,e=pcall(show)
        if not ok then
            pcall(o.restore)
            return false,'the menu stage could not show '..start..': '..tostring(e)
        end
        open=true
        if o.warm then o.warm(around()) end
        return true
    end
    function self.is_open() return open end
    function self.id() return id() end
    -- n / N: the shown entry and the number of entries.
    function self.count() return i,#entries end
    -- k / K and the outfit's label for an entry of several rows; nil for the others. w: {base=} the plain row's word.
    function self.outfit(w)
        local rows=entries[i].rows
        if #rows<2 then return nil end
        return k,#rows,Roster.get(rows[k]).name:match('%((.+)%)') or w.base
    end
    -- top: the entries above the first row shown; more: an entry lies below the last row shown.
    function self.list() return {top=top,more=top+Creator.SHOWN<#entries} end
    function self.state()
        return {tab=tab,focus=focus,text=text,answer=answer,checking=checking~=nil,asking=asking}
    end
    -- The Identity text box's text.
    function self.type(t)
        text,answer,checking,free=t,nil,nil,nil
    end
    -- The answer under the Identity box in ui/text's sboname words, or nil.
    function self.answer_text(w)
        if not answer then return nil end
        if answer.word=='name_invalid' then return w[answer.why] or w.chars end
        if answer.word=='too_soon' then return w.too_soon:format(os.date('!%Y-%m-%d',answer['until'])) end
        local key=WORDS[answer.word]
        return key and w[key] or nil
    end
    -- A click on list row n.
    function self.pick(n)
        if not open or tab~=2 or not entries[n] then return end
        i,k,focus=n,1,'character'
        show()
    end
    -- word: left, right, up, down, select (Valider), back (Retour), prev (Q), next (E), yes, no.
    function self.press(word)
        if not open then return end
        if asking then
            if word=='select' or word=='yes' then confirm()
            elseif word=='no' then closed()
            elseif word=='back' then asking=false end
            return
        end
        if word=='next' and tab<3 then word='select' end
        if word=='select' then
            if tab==1 then identity() elseif tab==2 then tab=3 else confirm() end
        elseif word=='back' then
            if tab>1 then tab=tab-1
            elseif id()~=start or free then asking=true
            else closed() end
        elseif word=='prev' then tab=math.max(1,tab-1)
        elseif tab==2 and (word=='left' or word=='right') then step(word=='left' and -1 or 1)
        elseif tab==2 and word=='down' and #entries[i].rows>1 then focus='outfit'
        elseif tab==2 and word=='up' then focus='character' end
    end
    -- The wiring's check: the guards (a failure closes with nothing saved and gives its why), then the check's answer.
    function self.tick()
        if not open then return nil end
        local why=guard()
        if why then closed(); return why end
        local s=checking and o.name_state()
        if s and s.note~=checking.note and not s.busy then
            local t=checking.text
            checking=nil
            if s.word=='free' then free,answer,tab=t,nil,2
            else
                answer={word=s.word,why=s.why,['until']=s['until']}
                too_soon=s.word=='too_soon'
            end
        end
    end
    -- Closed with nothing saved (coop off, a map change): the stage EVE restored, the stage left.
    function self.close()
        if open then closed() end
    end
    return self
end
return Creator
