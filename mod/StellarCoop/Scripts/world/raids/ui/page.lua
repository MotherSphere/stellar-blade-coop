-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/ui/page.lua: the raid page (export raid_page), opened from the kiosk, from coop raid and during a raid
-- by menu_key or View held anywhere. One row per SP raid in tier order under its map's heading: its state (price,
-- back in mm:ss, locked, arena, not available now). Select asks, a second Select of the same row within 3 s starts the
-- raid. While a raid is on, Leave the raid (twice within 3 s) and Online (the SBO menu's Online tab) come first.
-- Never an empty page.
-- Names come from SP's catalogue at run time. The rows are made anew at each draw from cached values: SP's catalogue
-- (2 s cache in online.modes.sp), the ledger lines and the wallet (2 s cache here). Words: the raids table of
-- ui/text/.
local Line=require('core.line')
local Clock=require('world.raids.clock')
local Rules=require('world.raids.rules')
local Spots=require('world.raids.spots')
local Page={}
local LABEL,CONFIRM,EVERY=34,3,2 -- The menu's label columns; seconds for a second Select; seconds the ledger is kept.
local function mmss(s) return s//60,s%60 end
-- o: installed() (optional: true while SP has a raid line), list, points and keys (online.modes.sp's sp_raid), state()
-- (the raid flow's {phase}, idle when none), go(tier) and leave() (the flow's start and leave: ok and why), menu()
-- (this page gives way to the SBO menu's Online tab), clock() in seconds, unix() the unix time, log(m) (optional),
-- spots (tests only; default Spots.LIST).
function Page.new(o)
    local self={}
    local asked=nil -- {id=, at=}: the first Select of a row that runs on a second one.
    local cache=nil -- {at=clock, lines=, points=}: sp_raid.keys('raid')'s lines and the wallet, or nil when not read.
    local function read()
        local now=o.clock()
        if not cache or now-cache.at>=EVERY then cache={at=now,lines=o.keys('raid'),points=o.points()} end
        return cache
    end
    local function twice(id,ask,fn)
        return function()
            local now=o.clock()
            if asked and asked.id==id and now-asked.at<=CONFIRM then asked=nil; return fn() end
            asked={id=id,at=now}
            return true,ask
        end
    end
    local function once(fn) return function() asked=nil; return fn() end end
    local function head(rows,id,label) rows[#rows+1]={id=id,head=true,label=label} end
    local function add(rows,id,label,value,select)
        rows[#rows+1]={id=id,label=Line.wrap(label,LABEL)[1],value=value or '',select=select}
    end
    -- No title (no row on the Modes tab) while o.installed() says SP has no raid line.
    function self.title(w) if not o.installed or o.installed() then return w.raids.title end end
    function self.rows(w)
        local r,rows=w.raids,{}
        if o.state().phase~='idle' then
            head(rows,'h_raid',r.under_way)
            add(rows,'leave',r.leave,'',twice('leave',r.confirm_leave,function() return o.leave() end))
            add(rows,'menu',r.menu,'',once(function() return o.menu() end))
        end
        local points=read().points
        head(rows,'h_seeds',points and r.seeds:format(points) or r.title)
        local list,why=o.list()
        if not list then
            add(rows,'none',r.missing,'',once(function() return false,why end))
            return rows
        end
        if #list==0 then
            add(rows,'none',r.no_raid,'',once(function() return false,r.no_raid end))
            return rows
        end
        local ledger,now,world=read().lines,o.unix(),nil
        for _,raid in ipairs(list) do
            local spot=Spots.of(raid.tier,o.spots)
            if spot and spot.world~=world then
                world=spot.world
                head(rows,'h_'..world,r[Spots.WORLDS[world]] or world)
            end
            local state,back=Clock.state(raid,Spots.how(spot),ledger,now,o.log)
            local value=state=='locked' and r.locked or state=='down' and r.back:format(mmss(back))
                or state=='arena' and r.arena or state=='world' and r.price:format(Rules.PRICE) or r.unavailable
            local id='raid'..raid.tier
            local start=twice(id,r.confirm:format(Rules.PRICE),function() return o.go(raid.tier) end)
            add(rows,id,r.tier:format(raid.tier,raid.name),value,function()
                if state=='locked' then asked=nil; return false,r.locked_why end
                if state=='down' then asked=nil; return false,r.down_why:format(mmss(back)) end
                if state=='unavailable' then asked=nil; return false,r.unavailable end
                return start()
            end)
        end
        return rows
    end
    return self
end
return Page
