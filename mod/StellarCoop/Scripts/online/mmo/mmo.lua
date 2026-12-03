-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO shared world, Lua's side: at each 250 ms pass it sends the map's hash when it changes (realm map) and,
-- while realm is on, EVE's place and yaw (realm at), read through UE's reflection (no game memory read); it says each
-- new notice of the native part's realm= line in the player's language. The join, the UDP session and the clock are
-- native (online/mmo/, glue/realm.h). o: ask(line) -> ok, why; status() -> the native status text; her() -> EVE or
-- nil; map_of(eve); place(eve) -> x, y, z (cm), yaw (degrees); tell(fn(words) -> text); log(line).
local Rule=require('online.mmo.rule')
local Mmo={}
Mmo.USE='Use: coop realm [on|off|status|with <steamid>|with off]'
Mmo.REFUSED='realm on: the shared world needs the SBO sign-in of the local test build'
function Mmo.new(o)
    local self={}
    local sent_map,seen_note=nil,nil
    local last=nil -- The last realm= line read.
    -- The realm's state for other modules: {joined, region (the map hash), wx (weather region index or nil), channel,
    -- roster}. joined holds 60 s past a lost session (online/mmo/join.h).
    function self.state()
        local r=last
        if not r then return {joined=false,region=0,wx=nil,channel=0,roster=0} end
        return {joined=r.joined,region=r.map,wx=Rule.wx(r.map),channel=r.channel,roster=r.roster}
    end
    function self.tick()
        last=Rule.read(o.status())
        local eve=o.her()
        local hash=Rule.map(eve and o.map_of(eve))
        -- Asked when it differs from the native part's (0 before any) and was not just asked: a Lua load finds the
        -- native part's hash in the status line.
        local held=last and last.map or 0
        if hash==held then sent_map=nil elseif hash~=sent_map and o.ask('realm map '..hash) then sent_map=hash end
        if last and last.phase~='off' and eve and hash~=0 then -- realm on, as the native part holds it.
            local x,y,z,yaw=o.place(eve)
            if x then o.ask(string.format('realm at %d %d %d %d',math.floor(x+0.5),math.floor(y+0.5),math.floor(z+0.5),
                Rule.yaw(yaw))) end
        end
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
    end
    function self.command(sub,arg)
        if sub=='with' then -- A member bot's SteamID listed in her join, or none: the one-PC group test.
            if arg~='off' and not (arg and arg:match('^%d+$') and #arg==17) then return false,Mmo.USE end
            local ok,why=o.ask('realm with '..arg)
            return ok,ok and ('realm with '..arg) or why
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
