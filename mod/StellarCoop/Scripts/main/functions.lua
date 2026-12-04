-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The function wheel: one page of SLOTS slots on the kit's wheel (ui/kit/wheel.lua, the runtime's M.wheel), held open
-- by D-pad Right (main/input.lua) or closet_key (main/keys.lua). Each slot is a module's entry (M.gunmode_wheel,
-- M.bike_wheel, M.sboxion_wheel, M.camp_wheel, M.chat_wheel: {title=function(words) -> its name or nil,
-- run=function(device) -> ok, message, shown}; device: 'pad' or 'key', the wheel's opener; shown false: a refusal that
-- says nothing). An entry that is absent, off (its stub gives no title) or whose title raises is a blank slot. The release runs the entry pointed at, resolved again then: one off since the open runs nothing. A fight or a
-- cutscene (guard) refuses the open and closes the open wheel. Refusals and the entries' shown words go on screen. Logs
-- functions: lines.
local T=require('ui.text')
local F={}
F.NAMES={'gunmode_wheel','bike_wheel','sboxion_wheel','camp_wheel','chat_wheel'}
F.SLOTS=6
-- An entry's name in w's words, or nil: absent, off or raising.
local function title(e,w)
    if type(e)~='table' then return nil end
    local ok,t=pcall(e.title,w)
    return ok and type(t)=='string' and t or nil
end
-- The wheel's page in w's words: SLOTS slots, NAMES in order, the rest false (blank).
function F.page(entry,w)
    local slots={}
    for i=1,F.SLOTS do
        local name=F.NAMES[i]
        local t=name and title(entry(name),w)
        slots[i]=t and {id=name,label=t} or false
    end
    return {title=w.functions.title,slots=slots}
end
F.FIGHT=1 -- Seconds between two fight reads (ui/kit/hub.lua's Hub.COMBAT): the read walks the actors.
-- read() at most once each s seconds of clock(); between, its last answer (true or false).
function F.every(s,read,clock)
    local at,last=-math.huge,false
    return function()
        local now=clock()
        if now>=at+s then at,last=now,read() and true or false end
        return last
    end
end
-- o: {wheel=function() -> M.wheel or nil, words=function() -> the player's words, entry=function(name) -> M[name],
-- guard=function() -> why the wheel must not open or stay open (a fight, a cutscene) or nil, log=function(line),
-- say=function(text, en)}.
function F.new(o)
    local self={}
    local function closed(why,id,device)
        if not id then return o.log('functions: closed ('..tostring(why)..')') end
        local e=o.entry(id)
        if not title(e,o.words()) then return o.log('functions: '..id..' is off') end
        local ran,ok,message,shown=pcall(e.run,device)
        if not ran then ok,message,shown=false,ok,nil end
        o.log('functions: '..id..' ('..tostring(why)..'): '..tostring(message))
        if shown then o.say(shown,message)
        elseif shown==nil and not ok then o.say(tostring(message),message) end
    end
    -- device: 'pad' (D-pad Right held) or 'key' (key: the F-key's number, 1 to 12, whose release plays).
    function self.press(device,key)
        local wheel=o.wheel()
        if not wheel or wheel.is_open() then return end
        local w=o.words()
        local why=o.guard()
        if why then
            o.log('functions: not opened: '..why)
            return o.say(w.functions.busy,T.en.functions.busy)
        end
        local ok,word,en=wheel.open({pages={F.page(o.entry,w)},title=w.functions.title,device=device,key=key,
            dpad='right',guard=o.guard,closed=function(why,id) return closed(why,id,device) end})
        if ok then return end
        o.log('functions: not opened: '..tostring(en))
        o.say(w.functions[word] or tostring(en),T.en.functions[word] or en)
    end
    -- Why the wheel must not open now (a fight, a cutscene) or nil: o.guard, for pad chat's gate (main/input.lua).
    self.guard=o.guard
    return self
end
return F
