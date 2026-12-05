-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO shared world, Lua's side: at each 250 ms pass it sends the map's hash when it changes (realm map) and,
-- while realm is on, EVE's place and yaw (realm at), read through UE's reflection (no game memory read); it says each
-- new notice of the native part's realm= line in the player's language. Her SBO name: coop name asks it, coop name
-- <pseudo> sets it (the native part checks it first, online/mmo/name.h); each answer of its name= line is said in the
-- player's language; name_block() is the Online page's SBO name block. name_check() checks a name alone and
-- name_state() reads the answer; character() reads or sets her stored character and character_state() reads its chr=
-- line (online/mmo/character.h): the character creator's calls. look(n) gives the native part the worn character's
-- look for the realm wire (0 for EVE; online/mmo/session.h). The join, the UDP session and the clock are
-- native (online/mmo/, glue/realm.h). The realm sender (online/mmo/acts/): each new realm_outfit line of the native
-- part goes back as realm outfit <hex> (acts/items.lua's record). realm at carries Lua's state bits and the gun stance
-- when o.at_state gives them, with the newest gun shot o.shot hands over once as <clip id>,<ms since> (- for none, a
-- wait over 65535 ms as 65535: no shot for the native part). coop realm probe on|off asks the sender's probe log. coop
-- realm mirror <0-18>|off asks the mirror slot (online/mmo/bodies/feed.h: her own sender drawn 3 m to her right in that
-- look). coop realm bench <0-64> [full|simple|mix]|off and benchset <word> <value> ask the body bench (online/mmo/
-- bodies/bench.h, DESIGN 13): ring 1-300, acts 0-8, look 0-18|mix, post, hair, springs, sounds and cold on|off, each
-- kept until bench off; o.bench(switches) hands post, hair, springs and cold to the bodies' pass ({post=false, ...},
-- {} at bench off). At the end of each tick o.bodies() runs the realm bodies' pass (online/mmo/bodies/bodies.lua).
-- o: ask(line) -> ok, why; status() -> the native status text; her() -> EVE or nil; map_of(eve); place(eve) -> x, y,
-- z (cm), yaw (degrees); tell(fn(words) -> text); log(line); item_rows() -> {ItemTable row name = Id} (raises when
-- unread); at_state() -> state bits, stance (0|1), or nil for the four-word realm at; shot() -> the newest shot's clip
-- id and the clock it was seen at, or nil (online/mmo/bodies/frame.lua's take_shot); clock() -> seconds (os.clock by
-- default); bodies() (optional); bench(switches) (optional).
local Rule=require('online.mmo.rule')
local Items=require('online.mmo.acts.items')
local Mmo={}
Mmo.USE='Use: coop realm [on|off|status|with <steamid>|with off|probe on|probe off|mirror <0-18>|mirror off|'
    ..'bench <0-64> [full|simple|mix]|bench off|benchset <word> <value>]'
Mmo.BENCH_USE='Use: coop realm benchset ring <1-300>|acts <0-8>|look <0-18|mix>|post|hair|springs|sounds|cold <on|off>'
-- benchset's number words: their lowest and highest values.
local BENCH_NUMBERS={ring={1,300},acts={0,8},look={0,18}}
local BENCH_SWITCHES={post=true,hair=true,springs=true,sounds=true,cold=true}
Mmo.REFUSED='realm on: the shared world needs the SBO sign-in of the local test build'
Mmo.NAME_REFUSED='coop name: SBO names need the SBO sign-in of the local test build'
Mmo.NAME_BYTES=48 -- api.md: at most 48 bytes of UTF-8.
Mmo.CHARACTER_REFUSED='character: the stored character needs the SBO sign-in of the local test build'
Mmo.CHARACTER_BAD='character: an id is 1 to 32 bytes of a-z, 0-9 and _'
Mmo.LOOK_BAD='look: a whole number from 0 to 4294967295'
function Mmo.new(o)
    local self={}
    local sent_map,seen_note,seen_name=nil,nil,nil
    local last,named=nil,nil -- The last realm= and name= lines read.
    local sent_outfit=nil -- The gen of the last realm_outfit line sent back.
    local items=Items.new({rows=function() return o.item_rows() end,log=o.log})
    -- The realm's state for other modules: {joined, region (the map hash), wx (weather region index or nil), channel,
    -- roster}. joined holds 60 s past a lost session (online/mmo/join.h).
    function self.state()
        local r=last
        if not r then return {joined=false,region=0,wx=nil,channel=0,roster=0} end
        return {joined=r.joined,region=r.map,wx=Rule.wx(r.map),channel=r.channel,roster=r.roster}
    end
    function self.tick()
        local text=o.status()
        last,named=Rule.read(text),Rule.read_name(text)
        if named and named.note~=seen_name then -- Each name answer once; none from the line a new Lua load finds.
            local first=seen_name==nil
            seen_name=named.note
            local info=named
            if not first and info.word and info.word~='-' then
                o.tell(function(w) return w.sboname and Rule.name_text(w.sboname,info) end)
            end
        end
        local eve=o.her()
        local hash=Rule.map(eve and o.map_of(eve))
        -- Asked when it differs from the native part's (0 before any) and was not just asked: a Lua load finds the
        -- native part's hash in the status line.
        local held=last and last.map or 0
        if hash==held then sent_map=nil elseif hash~=sent_map and o.ask('realm map '..hash) then sent_map=hash end
        if last and last.phase~='off' and eve and hash~=0 then -- realm on, as the native part holds it.
            local x,y,z,yaw=o.place(eve)
            if x then
                local at=string.format('realm at %d %d %d %d',math.floor(x+0.5),math.floor(y+0.5),math.floor(z+0.5),
                    Rule.yaw(yaw))
                local st,stance
                if o.at_state then st,stance=o.at_state() end
                if st then
                    local id,seen
                    if o.shot then id,seen=o.shot() end
                    local shot='-'
                    if id then
                        local ms=math.floor(((o.clock or os.clock)()-seen)*1000+0.5)
                        shot=string.format('%d,%d',id,math.max(0,math.min(65535,ms)))
                    end
                    at=string.format('%s %d %d %s',at,st,stance,shot)
                end
                o.ask(at)
            end
        end
        local fit=Rule.read_outfit(text) -- Her outfit, as the sender read it: its record to the worker once a gen.
        if fit and fit.gen~=sent_outfit and o.ask('realm outfit '..items.outfit_hex(fit)) then sent_outfit=fit.gen end
        if last and last.note~=seen_note then
            local first=seen_note==nil
            seen_note=last.note
            -- A new Lua load does not say again the notice the native part already holds.
            if not first and last.word and last.word~='-' then
                local word,stamp=last.word,last['until']
                o.tell(function(w)
                    local t=w.mmo and w.mmo[word]
                    if word=='banned' then
                        return t and t:format(stamp>0 and os.date('!%Y-%m-%d',stamp) or w.mmo.no_end) or nil
                    end
                    if word=='joined' then return t and t:format(last.channel) or nil end
                    return t
                end)
            end
        end
        if o.bodies then o.bodies() end
    end
    -- coop name: her SBO name asked; coop name <pseudo>: checked, then set. Its answer comes as a notice.
    function self.name(text)
        local r=Rule.read(o.status())
        if r and not r.signin then return false,Mmo.NAME_REFUSED end
        if text==nil or text=='' then
            local ok,why=o.ask('realm name')
            return ok,ok and 'name asked' or why
        end
        if #text>Mmo.NAME_BYTES then
            o.tell(function(w) return w.sboname and w.sboname.length end)
            return false,'coop name: at most '..Mmo.NAME_BYTES..' bytes'
        end
        local ok,why=o.ask('realm name '..Rule.hex(text))
        return ok,ok and 'name check asked' or why
    end
    -- A name checked alone, nothing set: the name= line's word is free when no one holds it.
    function self.name_check(text)
        local r=Rule.read(o.status())
        if r and not r.signin then return false,Mmo.NAME_REFUSED end
        if text==nil or text=='' then return false,'coop name: no name to check' end
        if #text>Mmo.NAME_BYTES then return false,'coop name: at most '..Mmo.NAME_BYTES..' bytes' end
        local ok,why=o.ask('realm name check '..Rule.hex(text))
        return ok,ok and 'name check asked' or why
    end
    -- The name= line now (Rule.read_name's), nil before the native part wrote one.
    function self.name_state() return Rule.read_name(o.status()) end
    -- Her stored character: asked with no id, set with one ('eve' or a roster id).
    function self.character(id)
        local r=Rule.read(o.status())
        if r and not r.signin then return false,Mmo.CHARACTER_REFUSED end
        if id==nil then
            local ok,why=o.ask('realm character')
            return ok,ok and 'character asked' or why
        end
        if type(id)~='string' or #id>32 or not id:match('^[a-z0-9_]+$') then return false,Mmo.CHARACTER_BAD end
        local ok,why=o.ask('realm character '..id)
        return ok,ok and 'character '..id..' asked' or why
    end
    -- The worn character's look (the roster row's look, 0 for EVE): hello and presence carry it; a change while
    -- seated sends a profile. The caller asks it at each change of the worn entry.
    function self.look(n)
        if math.type(n)~='integer' or n<0 or n>0xffffffff then return false,Mmo.LOOK_BAD end
        local ok,why=o.ask('realm look '..n)
        return ok,ok and 'look '..n or why
    end
    -- The chr= line now (Rule.read_character's), nil before the native part wrote one.
    function self.character_state() return Rule.read_character(o.status()) end
    -- The Online page's SBO name block in words w (ui/kit/online_page.lua's o.blocks): her name, its state and when
    -- she may change it; select reads it again. Nothing in a build without the sign-in.
    function self.name_block(w)
        local r=Rule.read(o.status())
        local n,t=named,w.sboname
        if not t or not r or not r.signin then return nil end
        local shown=not n and t.unknown or n.state=='-' and t.unknown or n.name or t.none
        local desc=t.about
        if n and n.next>os.time() then desc=desc..' '..t.too_soon:format(Rule.day(n.next)) end
        return {id='sboname',label=t.head,rows={{id='name',text=t.row,shown=shown,desc=desc,press=function()
            if n and n.busy then return false,t.busy end
            local ok=o.ask('realm name')
            return ok==true,nil
        end}}}
    end
    local switches={} -- The bench's post, hair, springs and cold, false for off.
    local function bench_switches()
        if o.bench then o.bench({post=switches.post,hair=switches.hair,springs=switches.springs,cold=switches.cold}) end
    end
    function self.command(sub,arg,extra)
        if sub=='bench' then
            local n=arg and arg:match('^%d+$') and tonumber(arg)
            local fine=arg=='off' and extra==nil or n and n<=64 and (extra==nil or extra=='full' or extra=='simple'
                or extra=='mix')
            if not fine then return false,Mmo.USE end
            local line='realm bench '..arg..(extra and ' '..extra or '')
            local ok,why=o.ask(line)
            if ok and arg=='off' then
                switches={}
                bench_switches()
            end
            return ok,ok and line or why
        end
        if sub=='benchset' then
            local range=BENCH_NUMBERS[arg]
            local v=extra and extra:match('^%d+$') and tonumber(extra)
            local fine=range and (v and v>=range[1] and v<=range[2] or arg=='look' and extra=='mix')
                or BENCH_SWITCHES[arg] and (extra=='on' or extra=='off')
            if not fine then return false,Mmo.BENCH_USE end
            local line='realm benchset '..arg..' '..extra
            local ok,why=o.ask(line)
            if ok and BENCH_SWITCHES[arg] and arg~='sounds' then -- Sounds are the native part's alone.
                switches[arg]=extra=='on'
                bench_switches()
            end
            return ok,ok and line or why
        end
        if extra~=nil then return false,Mmo.USE end
        if sub=='with' then -- A member bot's SteamID listed in her join, or none: the one-PC group test.
            if arg~='off' and not (arg and arg:match('^%d+$') and #arg==17) then return false,Mmo.USE end
            local ok,why=o.ask('realm with '..arg)
            return ok,ok and ('realm with '..arg) or why
        end
        if sub=='probe' then -- The sender's probe log (test A).
            if arg~='on' and arg~='off' then return false,Mmo.USE end
            local ok,why=o.ask('realm probe '..arg)
            return ok,ok and ('realm probe '..arg) or why
        end
        if sub=='mirror' then -- The mirror slot's look: 0 EVE in her outfit, 1 to 18 a roster body (test B).
            local look=arg and arg:match('^%d+$') and tonumber(arg)
            if arg~='off' and not (look and look<=18) then return false,Mmo.USE end
            local line='realm mirror '..(arg=='off' and 'off' or string.format('%d',look))
            local ok,why=o.ask(line)
            return ok,ok and line or why
        end
        if arg~=nil then return false,Mmo.USE end
        if sub=='on' or sub=='off' then
            -- A build without the SBO sign-in says signin=0: its native part refuses realm on too.
            local r=Rule.read(o.status())
            if sub=='on' and r and not r.signin then return false,Mmo.REFUSED end
            local ok,why=o.ask('realm '..sub)
            return ok,ok and ('realm '..sub) or why
        end
        if sub==nil or sub=='status' then
            local r=Rule.read(o.status())
            if not r then return true,'realm: no status from the native part yet' end
            return true,string.format('realm=%s joined=%s map=%08x ch=%d n=%d rtt=%d mid=%d far=%d err=%s',r.phase,
                r.joined and 1 or 0,r.map,r.channel,r.roster,r.rtt,r.mid,r.far,r.err)
        end
        return false,Mmo.USE
    end
    return self
end
return Mmo
