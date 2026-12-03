-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The staff tools, Lua's side (GM-DESIGN section 7, her answer A of Q4): coop gm's words turned into the native part's
-- gm lines (online/staff/staff.h posts them to sbo-api's staff routes with the API token), each answer said once in
-- the player's language, the Online page's staff block. Her role is the stf claim of her token, from the native gm=
-- line: without it every word but coop gm itself answers "not staff" with no request. An action on a player (kick,
-- mute, ban, warn, note, name reset, unban, weather) runs only when the same command comes twice within CONFIRM s: the
-- first one names the player of that slot. A reason is sent as the hex of its bytes.
-- coop gm tp <slot|steamid> (G7, confirmed the same way): sbo-api answers the target's place on the map of her realm
-- session (it moves her to the target's channel first when needed). That answer is acted on once: on the same map,
-- within TP_FRESH s of the ask, through online.group's travel.place.
-- o: ask(line) -> ok, why; status() -> the native status text; tell(fn(words) -> text); now() -> seconds;
-- log(text); place(x, y, z, yaw) -> ok, how or why, 'busy' when only the moment refuses; map() -> her realm map hash
-- (0 when off).
local Hash=require('online.staff.hash')
local Regions=require('core.regions')
local Staff={}
Staff.CONFIRM=10
Staff.TP_FRESH=15 -- s: a teleport answer older than this after its ask moves nothing (the target moved on).
Staff.USE='Use: coop gm | gm who <slot> | gm kick <slot> <reason> | gm mute <slot> 24h|7d <rule> <reason> | '
    ..'gm ban <slot> 24h|3d|7d|30d|permanent <rule> <reason> | gm warn|note <slot> <rule> <reason> | '
    ..'gm unban <sanction id> <reason> | gm name reset <slot> <reason> | '
    ..'gm weather <region> <kind> <minutes> [peak] <reason> | gm weather end <id> <reason> | gm watch on|off | '
    ..'gm tp <slot|steamid>'
Staff.REFUSED='coop gm: the staff tools need the SBO sign-in of the local test build'
local function hex(text) return (text:gsub('.',function(c) return string.format('%02x',c:byte()) end)) end
local function unhex(h)
    if not h or h=='-' or #h%2==1 or h:find('[^0-9a-f]') then return nil end
    return (h:gsub('..',function(x) return string.char(tonumber(x,16)) end))
end
-- The gm= and gmr= lines of a status text: {role= (nil for none), note=, word=, msg=, busy=, roster={[slot]=name},
-- watch= (the realm= line's), signin=}, or nil when the text holds no gm= line.
function Staff.read(text)
    text='\n'..(text or '')
    local line=text:match('\n(gm=[^\r\n]*)')
    if not line then return nil end
    local f={}
    for k,v in line:gmatch('(%w+)=(%S+)') do f[k]=v end
    local note,word=(f.note or ''):match('^(%d+):(%S+)$')
    local roster={}
    for slot,h in (text:match('\ngmr=([^\r\n]*)') or ''):gmatch('(%d+):([0-9a-f%-]+)') do
        roster[tonumber(slot)]=unhex(h) or ''
    end
    return {role=f.gm~='-' and f.gm or nil,note=tonumber(note) or 0,word=word,msg=unhex(f.msg),busy=f.busy=='1',
        roster=roster,watch=text:match('\nrealm=[^\r\n]* watch=1')~=nil,signin=text:match('\nrealm=[^\r\n]* signin=0')==nil}
end
-- A realm map hash as a word: its region's name in core/regions.lua, else its 8 hex digits.
function Staff.region(hash)
    for map,r in pairs(Regions.MAPS) do if Hash.of(map)==hash then return r.name end end
    return Hash.hex(hash)
end
-- What an answer says in words w (ui/text's staff table): info is Staff.read's. A teleport's place (tp) is no text:
-- Staff.new's tick acts on it.
function Staff.text(w,info)
    local word,msg=info.word,info.msg or ''
    if word=='elsewhere' then
        local region,channel=msg:match('^(%x+) (%d+)$')
        return w.tp_elsewhere:format(Staff.region(tonumber(region or '0',16)),tonumber(channel) or 0)
    end
    if word=='absent' or word=='no_seat' or word=='no_place' then return w['tp_'..word] end
    if word=='move' then return w['tp_move_'..msg] end
    if word=='me' then return w.me:format(w[msg] or msg) end
    if word=='profile' then
        local name,list=msg:match('^([^\t]*)\t(.*)$')
        return w.profile:format(name or msg,(list and list~='') and list or w.none)
    end
    if word=='done' or word=='refused' or word=='world' then return w[word]:format(msg) end
    if word=='slot' then return w.no_slot:format(tonumber(msg) or 0) end
    if word=='usage' or word=='reason' then return w[word] end -- The native part's own refusals: nothing was sent.
    local key=({unknown=1,rate_limited=1,bad_request=1,unreachable=1,busy=1,not_staff=1})[word] and word
    return key and w[key] or nil
end
function Staff.new(o)
    local self={}
    local seen,last=nil,nil
    local pending,pending_at=nil,nil
    local tp=nil -- The last teleport asked: {at=, who=}.
    -- A teleport's place, once: on her realm map, within TP_FRESH s of the ask, then online.group's travel.place.
    local function arrive(msg)
        local asked=tp
        tp=nil
        local map,x,y,z,yaw,channel=(msg or ''):match('^(%x+) (%-?%d+) (%-?%d+) (%-?%d+) (%d+) [01] (%d+)$')
        if not map or not asked then return o.log('staff: a teleport answer with no ask or no place: '..tostring(msg)) end
        if o.now()-asked.at>Staff.TP_FRESH then
            return o.log('staff: the teleport answer came '..(o.now()-asked.at)..' s after the ask: nothing moved')
        end
        map=tonumber(map,16)
        if map~=(o.map()) then
            o.log('staff: the teleport answer is for map '..Hash.hex(map)..', not her realm map: nothing moved')
            return o.tell(function(w)
                return w.staff and w.staff.tp_elsewhere:format(Staff.region(map),tonumber(channel))
            end)
        end
        local ok,how,kind=o.place(tonumber(x),tonumber(y),tonumber(z),tonumber(yaw))
        o.log('staff: teleport to '..asked.who..': '..tostring(how))
        o.tell(function(w)
            local t=w.staff
            return t and (ok and t.tp_go:format(asked.who) or kind=='busy' and t.tp_busy or t.tp_failed)
        end)
    end
    function self.tick()
        last=Staff.read(o.status())
        if last and last.note~=seen then
            local first=seen==nil
            seen=last.note
            local info=last
            if first or not info.word or info.word=='-' then return end
            if info.word=='tp' then return arrive(info.msg) end
            o.tell(function(w) return w.staff and Staff.text(w.staff,info) end)
        end
    end
    local function ask(line)
        local ok,why=o.ask(line)
        return ok,ok and line or why
    end
    -- An action on a player: asked again within CONFIRM s, it goes; else its words and the player are named. The
    -- summary holds the name in that slot now: a slot that changed hands since the first ask is named again first.
    local function confirm(line,summary)
        local now,key=o.now(),line..'\n'..summary
        if pending==key and pending_at and now-pending_at<=Staff.CONFIRM then
            pending=nil
            return ask(line)
        end
        pending,pending_at=key,now
        o.tell(function(w) return w.staff and w.staff.confirm:format(summary) end)
        return true,'gm: confirm within '..Staff.CONFIRM..' s'
    end
    -- A slot and the name the roster gives it.
    local function slot_name(slot)
        local name=last and last.roster[tonumber(slot)]
        return 'slot '..slot..(name and name~='' and ' ('..name..')' or '')
    end
    -- The summary of an action on a slot: its words, the slot and its name.
    local function on_slot(verb,slot) return verb..' '..slot_name(slot) end
    -- coop gm <text>: text is the whole rest of the line (main/input.lua).
    function self.command(text)
        local info=Staff.read(o.status())
        if info and not info.signin then return false,Staff.REFUSED end
        text=(text or ''):match('^%s*(.-)%s*$')
        if text=='' then return ask('gm me') end
        if not (info and info.role) then
            o.tell(function(w) return w.staff and w.staff.not_staff end)
            return false,'coop gm: not staff'
        end
        local slot=text:match('^who%s+(%d+)$')
        if slot then return ask('gm who '..slot) end
        local on=text:match('^watch%s+(o[nf]f?)$')
        if on=='on' or on=='off' then return ask('realm watch '..on) end
        local target=text:match('^tp%s+(%d+)$')
        if target then
            local who=#target==17 and target or slot_name(target)
            local line='gm tp '..target
            local ok,said=confirm(line,'teleport to '..who..', watch '..(info.watch and 'on' or 'off'))
            if said==line then tp={at=o.now(),who=who} end
            return ok,said
        end
        local verb,why
        verb,slot,why=text:match('^(kick)%s+(%d+)%s+(.+)$')
        if verb then return confirm('gm kick '..slot..' '..hex(why),on_slot(verb,slot)) end
        slot,why=text:match('^name%s+reset%s+(%d+)%s+(.+)$')
        if slot then return confirm('gm name_reset '..slot..' '..hex(why),on_slot('name reset',slot)) end
        local rule
        verb,slot,rule,why=text:match('^(%a+)%s+(%d+)%s+([%d.]+)%s+(.+)$')
        if verb=='warn' or verb=='note' then
            return confirm('gm '..verb..' '..slot..' '..rule..' '..hex(why),on_slot(verb,slot))
        end
        local length
        verb,slot,length,rule,why=text:match('^(%a+)%s+(%d+)%s+(%w+)%s+([%d.]+)%s+(.+)$')
        if verb=='mute' or verb=='ban' then
            return confirm('gm '..verb..' '..slot..' '..length..' '..rule..' '..hex(why),
                on_slot(verb..' '..length,slot))
        end
        local id
        id,why=text:match('^unban%s+(%d+)%s+(.+)$')
        if id then return confirm('gm unban '..id..' '..hex(why),'unban #'..id) end
        id,why=text:match('^weather%s+end%s+(%d+)%s+(.+)$')
        if id then return confirm('gm weather_end '..id..' '..hex(why),'weather end #'..id) end
        local region,kind,minutes,rest=text:match('^weather%s+(%S+)%s+(%S+)%s+(%d+)%s+(.+)$')
        if region then
            local peak,after=rest:match('^(%d+)%s+(.+)$')
            if not (peak and tonumber(peak)<=100) then peak,after='0',rest end
            return confirm('gm weather '..region..' '..kind..' '..minutes..' '..peak..' '..hex(after),
                'weather '..region..' '..kind..' '..minutes..' min')
        end
        return false,Staff.USE
    end
    -- The Online page's staff block in words w, nil without the stf claim: her role, the hidden watch (a press turns
    -- it on or off) and one row a player of her channel (a press asks that player's profile).
    function self.block(w)
        local info=Staff.read(o.status())
        local t=w.staff
        if not t or not info or not info.role then return nil end
        local rows={{id='role',text=t.role,shown=t[info.role] or info.role,desc=t.about,press=function()
                return (ask('gm me')),nil
            end},
            {id='watch',kind='rolling',text=t.watch,shown=info.watch and t.on or t.off,desc=t.watch_about,
                press=function() return (ask('realm watch '..(info.watch and 'off' or 'on'))),nil end}}
        local slots={}
        for slot in pairs(info.roster) do slots[#slots+1]=slot end
        table.sort(slots)
        for _,slot in ipairs(slots) do
            rows[#rows+1]={id='slot'..slot,text=t.slot:format(slot),shown=info.roster[slot],
                desc=t.slot_about:format(slot,slot),press=function()
                    if info.busy then return false,t.busy end
                    return (ask('gm who '..slot)),nil
                end}
        end
        return {id='staff',label=t.head,rows=rows}
    end
    return self
end
return Staff
