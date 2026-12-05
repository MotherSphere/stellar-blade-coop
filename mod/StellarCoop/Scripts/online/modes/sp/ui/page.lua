-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's page on the SBO menu's Modes tab (ui/kit/model.lua says a module page's shape): Open Survival
-- Protocol (closes the SBO menu, then opens SP's own menu, ui/menu.lua), SP's tiers
-- (Select starts an open one through coop sp start), Leave the run while a trip is on, the online rows (host, join,
-- invite, leave through coop sp), the wallet and SP's rewards (Select twice within 3 s buys through coop sp buy).
-- Its title is nil while SP has no SBO mode installed: the Modes tab then shows no row for it.
-- Tier and reward names come from SP's catalogue at run time. The rows are made anew at each draw. economy.list
-- reads the files at most every 2 s.
local Line=require('core.line')
local Shop=require('online.modes.sp.economy.shop')
local Page={}
local LABEL,CONFIRM=34,3 -- The menu's label columns (tests/lua/ui/text_test.lua); seconds for a second Select.
-- o: installed (economy.installed), list (economy.list), state (run.state), mode (the link's mode or nil), who (the
-- Who can join setting), run (main.lua's M.run: the console's checks and log line), clock, close (closes the SBO menu)
-- and open (opens SP's menu; true, or false and why); without open there is no Open Survival Protocol row.
function Page.new(o)
    local self={}
    local asked=nil -- {id=, at=}: the first Select of a row that runs on a second one.
    -- A row's select: fn runs on a second Select of the same row within 3 s; the first answers ask.
    local function twice(id,ask,fn)
        return function()
            local now=o.clock()
            if asked and asked.id==id and now-asked.at<=CONFIRM then asked=nil; return fn() end
            asked={id=id,at=now}
            return true,ask
        end
    end
    -- A row's select that runs at once: it forgets a pending first Select.
    local function once(fn) return function() asked=nil; return fn() end end
    local function head(rows,id,label) rows[#rows+1]={id=id,head=true,label=label} end
    -- A heading with no row under it goes.
    local function close(rows) if rows[#rows] and rows[#rows].head then rows[#rows]=nil end end
    local function add(rows,id,label,value,select)
        rows[#rows+1]={id=id,label=Line.wrap(label,LABEL)[1],value=value or '',select=select}
    end
    function self.title(w) if o.installed() then return w.row.sp end end
    function self.rows(w)
        local s,rows=w.spmenu,{}
        local ok,v=o.list()
        local why=not ok and v or nil
        if o.open then add(rows,'sp_menu',s.open_menu,'',once(function() o.close(); return o.open() end)) end
        head(rows,'h_runs',s.runs)
        if o.state().phase~='idle' then
            add(rows,'back',s.back,'',twice('back',w.confirm_leave,function() return o.run('sp','back') end))
        end
        for _,t in ipairs(ok and v.tiers or {}) do
            add(rows,'tier'..t.tier,t.name,t.open and s.open or s.locked,once(function()
                if not t.open then return false,s.locked_why end
                return o.run('sp','start',tostring(t.tier))
            end))
        end
        if ok and #v.tiers==0 and #v.offers==0 then why=s.no_tier end
        if why then add(rows,'none',s.unavailable,'',once(function() return false,why end)) end
        close(rows)
        local mode=o.mode()
        if mode then head(rows,'h_online',s.online) end
        if mode=='none' then
            add(rows,'host',w.row.host,'',once(function()
                local who=o.who()
                if who=='public' or who=='invitation' or who=='closed' then return o.run('sp','host',who) end
                return o.run('sp','host')
            end))
            add(rows,'join',s.join,'',once(function() return o.run('sp','join') end))
        elseif mode=='host' then
            add(rows,'invite',w.row.invite,'',once(function() return o.run('sp','invite') end))
        end
        if mode=='host' or mode=='guest' then
            add(rows,'leave',w.row.leave,'',twice('leave',w.confirm_leave,function() return o.run('sp','leave') end))
        end
        close(rows)
        if ok and #v.offers>0 then
            head(rows,'h_seeds',v.points and s.seeds:format(v.points) or s.shop)
            local names,tier={},nil
            for _,t in ipairs(v.tiers) do names[t.tier]=t.name end
            for _,of in ipairs(v.offers) do
                if of.tier~=tier then
                    tier=of.tier
                    head(rows,'h_tier'..tier,Line.wrap(names[tier] or s.tier:format(tier),LABEL)[1])
                end
                local value=of.owned and s.owned or not of.price and s.no_sale or of.locked and s.locked
                    or #of.missing>0 and s.needs or s.price:format(of.price)
                local id='buy '..of.id
                -- coop sp buy takes an id with an underscore, else the offer's number.
                local word=of.id:find('_') and not of.id:find('[^%w_-]') and of.id or tostring(of.n)
                local buy=twice(id,s.confirm:format(of.price or 0),function()
                    local done,m=o.run('sp','buy',word)
                    if done then return true,s.bought end
                    return false,m
                end)
                add(rows,id,of.name,value,function()
                    -- Without a wallet the points are not checked here: the economy says why.
                    local can,no=Shop.check(of,v.points or of.price or 0)
                    if not can then asked=nil; return false,no end
                    return buy()
                end)
            end
            head(rows,'h_restart',s.restart)
        end
        return rows
    end
    return self
end
return Page
