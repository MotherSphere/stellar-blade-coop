-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The friend picker of Invite a friend, in the pause menu's Online page (ui/kit/online_page.lua) and the SBO menu's
-- Online tab (ui/kit/hub_online.lua): the player's online Steam friends from the native part's pals= and pal= lines
-- (core/link.lua's pals), one row each, sorted by name. The pad, the keys and the mouse pick one; the picker sends
-- "invite <SteamID>". "friends" asks the native part for the list at open(): its answer is a snapshot, so items()
-- asks again every AGAIN s while the picker is open. close() sends "friends stop": each menu calls it on every way out.
-- With no link, or no pals= line WAIT s after the open, the one row is the Steam overlay's invite (the fallback).
-- The note "Invite sent to <name>." shows when Lua asks, before Steam answers: a refusal comes back only as the
-- native part's English notice ("Could not invite: Steam refused."). Not proven in game yet.
-- The focus follows its friend (her SteamID) when a new list reorders the rows, so a press or a click after the 5 s
-- refresh still invites the friend shown.
-- Picker.new{link=function() -> core/link.lua's link or nil, words=function() -> ui/text words}.
local Join=require('core.line')
local Picker={WAIT=3,SHOWN=10,AGAIN=5}

-- A friend's EPersonaState (1 to 6) in w's words: 2 Busy, 3 and 4 Away (Away, Snooze), else Online.
function Picker.word(w,state)
    if state==2 then return w.picker.busy end
    if state==3 or state==4 then return w.picker.away end
    return w.picker.online
end

function Picker.new(o)
    local p={}
    local focus,top,count=1,0,1
    local live,opened,asked=false,nil,nil -- Open; when open() ran and when "friends" was last sent.
    local last,held={},nil -- The rows items() gave last; the focused row's key (a friend's SteamID, else its id).
    local function key(item) return item and (item.pal and item.pal.id or item.id) end
    local function hold() held=key(last[focus]) end
    local function ask(line)
        local link=o.link()
        if link then link.request(line) end
    end
    function p.open(now)
        live,opened,asked,focus,top,last,held=true,now,now,1,0,{},nil
        ask('friends')
    end
    -- The rows now (now: the clock, or nil to read without asking again).
    function p.items(now)
        local w,link=o.words(),o.link()
        local list
        if not link then list={{id='overlay',text=w.picker.overlay}}
        else
            if now and asked and now>=asked+Picker.AGAIN then
                asked=now
                link.request('friends')
            end
            local pals=link.pals()
            if not pals then
                list={now and opened and now>=opened+Picker.WAIT and {id='overlay',text=w.picker.overlay}
                    or {id='note',text=w.picker.reading}}
            elseif #pals==0 then list={{id='note',text=w.picker.empty}}
            else
                list={}
                for i,pal in ipairs(pals) do
                    list[i]={id='pal',pal=pal,text=Join.name(pal.name) or pal.id,value=Picker.word(w,pal.state)}
                end
                table.sort(list,function(a,b)
                    local x,y=a.text:lower(),b.text:lower()
                    if x~=y then return x<y end
                    return a.pal.id<b.pal.id
                end)
            end
        end
        for i,item in ipairs(list) do if held~=nil and key(item)==held then focus=i end end
        count,last=#list,list
        focus=math.max(1,math.min(focus,count))
        hold()
        return list
    end
    function p.move(dir) focus=(focus-1+dir)%count+1; hold() end
    -- The focus, set first when i is given (the mouse): a row number of the last items(), or a row (its friend's
    -- place in them).
    function p.focus(i)
        if type(i)=='table' then
            local want=key(i)
            i=nil
            for n,item in ipairs(last) do if key(item)==want then i=n end end
        end
        if i then focus=math.max(1,math.min(i,count)); hold() end
        return focus
    end
    -- The first row shown less 1, for a window of n rows: the focus kept in view.
    function p.window(n)
        if focus<=top then top=focus-1 elseif focus>top+n then top=focus-n end
        top=math.max(0,math.min(top,count-n))
        return top
    end
    -- ok, the note for the pane, how: a friend asked to join, 'overlay' for the fallback row, false on a note row.
    function p.press(item)
        if not item then return false end
        if item.id=='overlay' then return true,nil,'overlay' end
        if item.id~='pal' then return false end
        local link=o.link()
        if not link then return false end
        link.request('invite '..item.pal.id)
        return true,o.words().picker.sent:format(item.text)
    end
    function p.close()
        if not live then return end
        live,opened,asked=false,nil,nil
        ask('friends stop')
    end
    return p
end
return Picker
