-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/economy.lua: pays Survival Protocol runs in Beta Seeds and sells its rewards, through Night
-- Operation's wallet (its seeds export). SP writes sbo-result.txt and sbo-catalogue.txt in its folder. SBO writes
-- coop-sp-ledger-<steamid>-<index>.txt, coop-sp-bought-<steamid>.txt, coop-sp-request.txt and coop-sp-player.txt (the
-- SteamID's digits, no line end) in the mod folder.
local Contract=require('online.modes.sp.economy.contract')
local Ledger=require('online.modes.sp.economy.ledger')
local Rules=require('online.modes.sp.economy.rules')
local Shop=require('online.modes.sp.economy.shop')
local Economy={}
Economy.EVERY=2 -- Seconds between two ticks that read the files.
local OFF='Night Operation is off until the mod reloads: no Beta Seeds wallet'
local NO_SBO='this Survival Protocol has no SBO mode: update it'
local ROLE={solo=true,host=true,guest=true}

-- o: status() the native part's status text; seeds() Night Operation's {points, change, busy}, nil while it is off;
-- files (core/link.lua's read, write, remove, rename); folder (the mod's) and sp_folder (SP's); lobby() true while an
-- SBO lobby record is not closed; trip() true while an SP trip is on (run/run.lua's); tell(build) a notice; log(m);
-- clock() in seconds.
function Economy.new(o)
    local files=o.files
    local self={}
    local last,bad,counter=nil,nil,0 -- The last tick's clock, the last bad sbo-result.txt logged, requests made.
    local said,unpaid={},{} -- Log lines said once (run and why), unpaid notices told once (run).
    local told={} -- Paid notices told once (run), for a line settle() finished.
    local FILE={} -- The metatable that marks read()'s raise as a file error.
    local player=nil -- The SteamID in coop-sp-player.txt, once written in this Lua load.

    local function ledger_name(id,index) return 'coop-sp-ledger-'..id..'-'..index..'.txt' end
    local function bought_name(id) return 'coop-sp-bought-'..id..'.txt' end

    -- A file of ours: nil when there is none. One that cannot be opened raises {why}, so the ledger never writes over
    -- it; guard() turns that raise into a refusal. With no file, its .tmp: the newest text when a write removed the
    -- file and then failed to rename the .tmp.
    local function read(name)
        local p=o.folder..'\\'..name
        local text,e,code=files.read(p)
        if text==nil and code==2 then text,e,code=files.read(p..'.tmp') end
        if text==nil and code~=2 then error(setmetatable({name..' not read: '..tostring(e)},FILE)) end
        return text
    end
    -- fn wrapped: read()'s raise returns false, why and true (a file error). Any other error raises on.
    local function guard(fn)
        return function(...)
            local r=table.pack(pcall(fn,...))
            if r[1] then return table.unpack(r,2,r.n) end
            if getmetatable(r[2])~=FILE then error(r[2],0) end
            return false,r[2][1],true
        end
    end
    -- Through a .tmp file and a rename, as Night Operation's records are written. A rename that fails leaves the
    -- complete .tmp, which read() takes while the file is missing; the file is never written in place.
    local function write(name,text)
        local p=o.folder..'\\'..name
        if not files.write(p..'.tmp',text) then return false end
        files.remove(p) -- rename never replaces on Windows.
        return files.rename(p..'.tmp',p)==true
    end
    -- This player's SteamID and co-op slot index from the status text, as Night Operation's wallet reads them.
    function self.ids()
        if not o.folder then return nil,'the mod cannot write its files' end
        local raw='\n'..(o.status() or '')
        local index=raw:match('\nslot=coop index=(%d+)')
        if not index then return nil,'Beta Seeds are paid and spent on a co-op save only' end
        local id=raw:match('\nmod=[^\r\n]* steamid=([1-9]%d*)')
        if not id then return nil,'the Steam link is not ready yet: try again in a moment' end
        -- SP reads the SteamID there to find this player's bought list. Written again only when it changes.
        if id~=player and write('coop-sp-player.txt',id) then player=id end
        return id,index
    end
    local function points()
        local s=o.seeds()
        if not s then return nil,OFF end
        return s.points()
    end
    -- Night Operation's why while its shop screen is open or its run is on (the wallet file is not the count then), or
    -- nil.
    local function busy()
        local s=o.seeds()
        return s and s.busy()
    end
    local function ledger(id,index)
        return Ledger.new({points=points,
            change=function(delta)
                local s=o.seeds()
                if not s then return nil,OFF end
                return s.change(delta)
            end,
            read=read,write=write,log=o.log,ledger_name=ledger_name(id,index),bought_name=bought_name(id)})
    end
    -- The ledger's line of a run, any state, or nil.
    local function listed(id,index,run)
        for _,e in ipairs(Contract.ledger(read(ledger_name(id,index)))) do
            if e.kind=='pay' and e.key==run then return e end
        end
    end
    local function result_file() return files.read(o.sp_folder..'\\sbo-result.txt') end
    -- sbo-result.txt's run when it is this save's: the result, or nil, why and what to log once (a file that does not
    -- parse, or cannot be opened), then the result of another save. text, e and code: result_file()'s, read here when
    -- not given.
    local function result(id,index,text,e,code)
        if text==nil and code==nil then text,e,code=result_file() end
        if text==nil then
            if code==2 then return nil,'no run to pay' end
            return nil,'sbo-result.txt not read: '..tostring(e),e
        end
        local r,why=Contract.result(text)
        if not r then return nil,'sbo-result.txt ignored: '..why,text end
        if r.steamid~=id or r.slot~=tonumber(index) then return nil,'the last run was played on another save',nil,r end
        return r
    end

    -- The last work that found nothing to do: {ledger name and text, result text and open code, ok, why}. While both
    -- files hold the same text the next work answers the same without a parse.
    local quiet=nil
    -- The ledger settled, then sbo-result.txt's run paid when it is this save's and not in the ledger yet: true and
    -- what happened, or false and why it waits.
    local work=guard(function()
        local id,index=self.ids()
        if not id then return false,index end
        local nb=busy()
        if nb then return false,nb end
        local name=ledger_name(id,index)
        local lt=read(name)
        local rt,re,rc=result_file()
        if quiet and quiet.name==name and quiet.ledger==lt and quiet.result==rt and quiet.code==rc then
            return quiet.ok,quiet.why
        end
        quiet=nil
        -- With no pending line there is nothing to settle: an answer below holds while neither file changes.
        local calm=not (lt and lt:find(' pending',1,true))
        local function hold(ok,why)
            if calm then quiet={name=name,ledger=lt,result=rt,code=rc,ok=ok,why=why} end
            return ok,why
        end
        local L=ledger(id,index)
        local _,sw,done=L.settle()
        if sw then -- A ledger line that does not parse: nothing is paid until someone looks at the file.
            if not said[sw] then said[sw]=true o.log(sw) end
            return false,sw
        end
        for _,d in ipairs(done or {}) do -- A payout credited in an earlier tick or Lua load: told now, once.
            local total=points()
            if total and not told[d.key] then
                told[d.key]=true
                o.tell(function(t) return t.spseeds.paid:format(d.amount,total) end)
            end
        end
        local r,why,key=result(id,index,rt,re,rc)
        if not r then
            if key~=nil and key~=bad then bad=key o.log(why) end
            return hold(key==nil,why)
        end
        local e=listed(id,index,r.run)
        if e then return hold(true,'run '..r.run..' is in the ledger ('..e.state..')') end
        local amount=Rules.earned(r)
        local total,pw,mark=L.pay(r.run,amount)
        if total then
            told[r.run]=true
            if amount>0 then o.tell(function(t) return t.spseeds.paid:format(amount,total) end) end
            return true,string.format('run %s paid: +%d Beta Seeds, %d in all',r.run,amount,total)
        end
        why='run '..r.run..' not paid yet: '..tostring(pw)
        if not said[why] then said[why]=true o.log(why) end
        if mark==Ledger.UNWRITTEN and not unpaid[r.run] then
            unpaid[r.run]=true
            o.tell(function(t) return t.spseeds.unpaid end)
        end
        return false,why
    end)
    -- The 250 ms tick (coop.lua's after): the work at most every EVERY seconds. A file error is logged once and tried
    -- again on the next ticks. Without SP installed nothing is read or written.
    function self.tick()
        local now=o.clock()
        if last and now-last<Economy.EVERY then return end
        last=now
        if not self.installed() then return end
        local _,why,unread=work()
        if unread and not said[why] then said[why]=true o.log(why) end
    end
    -- coop sp pay: the work now.
    function self.pay()
        last=o.clock()
        local ok,why=work()
        return ok,'Survival Protocol: '..why
    end
    -- Why world_pay waits: Night Operation's busy why, or an SP trip; nil when it can pay.
    function self.busy()
        if o.trip and o.trip() then return 'a Survival Protocol trip is on' end
        return busy()
    end
    -- A world tier batch (fight.tiers): one ledger pay line of amount seeds under key wt-<n>, paid once on this co-op
    -- save. The new total, or nil or false and why (Ledger.UNWRITTEN third as pay, true third on a file error).
    self.world_pay=guard(function(key,amount)
        if type(key)~='string' or not key:match('^wt%-[1-9]%d*$') then return nil,'the key is wt-<n>' end
        if math.type(amount)~='integer' or amount<0 then return nil,'the amount is a whole number of 0 or more' end
        local nb=self.busy()
        if nb then return nil,nb end
        local id,index=self.ids()
        if not id then return nil,index end
        return ledger(id,index).pay(key,amount)
    end)
    -- world.raids' wallet (sp_raid's points): this co-op save's Beta Seeds, or nil and why.
    function self.points()
        local id,why=self.ids()
        if not id then return nil,why end
        return points()
    end
    -- world.raids' ledger lines (raid<tier>@<day>#<id> and raidback<tier>#<unix> paid, raidwarp<tier>#<unix> spent):
    -- the new total; a key whose line is done or unclear gives the wallet total and the ledger's why (already paid or
    -- already bought), so a retry counts as done. A line still pending after settle() gives nil and try again. A
    -- dropped line no longer blocks the key. Else nil or false and why (Ledger.UNWRITTEN third, true on a file
    -- error).
    local function raid_step(kind,least)
        return guard(function(key,amount)
            if type(key)~='string' or #key>80 or not key:match('^raid[%w@#%-]+$') then
                return nil,'the key is raid followed by letters, digits, @, # or -'
            end
            if math.type(amount)~='integer' or amount<least then
                return nil,'the amount is a whole number of '..least..' or more'
            end
            local nb=self.busy()
            if nb then return nil,nb end
            local id,index=self.ids()
            if not id then return nil,index end
            local L=ledger(id,index)
            local total,why,mark=L[kind](key,amount)
            if total then return total end
            if why=='already paid' or why=='already bought' then
                L.settle()
                local state
                for _,e in ipairs(Contract.ledger(read(ledger_name(id,index)))) do
                    if e.kind==kind and e.key==key and e.state~='dropped' then state=e.state end
                end
                -- An unclear line may have paid: it is settled for world.raids, which would else retry for ever.
                if state=='unclear' and not said[key] then
                    said[key]=true
                    o.log('ledger: '..key..' is unclear: counted as done, nothing paid again')
                elseif state~='done' and state~='unclear' then
                    return nil,'a payout or purchase is still being settled: try again in a moment'
                end
                local n,pw=points()
                if n then return n,why end
                return nil,pw
            end
            return nil,why,mark
        end)
    end
    self.raid_pay=raid_step('pay',0)
    self.raid_spend=raid_step('spend',1)
    -- This save's ledger lines whose key starts with prefix (plain text), any state: {kind, key, amount, state} each.
    -- Or false and why (true third on a file error).
    self.ledger_keys=guard(function(prefix)
        if type(prefix)~='string' then return nil,'the prefix is text' end
        local id,index=self.ids()
        if not id then return nil,index end
        local out={}
        for _,e in ipairs(Contract.ledger(read(ledger_name(id,index)))) do
            if e.key:sub(1,#prefix)==prefix then
                out[#out+1]={kind=e.kind,key=e.key,amount=e.amount,state=e.state}
            end
        end
        return out
    end)
    -- sbo-result.txt's kind=raid result of that run: {tier, final, ended}, else nil. world.raids pays it.
    function self.raid_result(run)
        local text=o.sp_folder and files.read(o.sp_folder..'\\sbo-result.txt')
        local r=text and Contract.result(text)
        if r and r.run==run and r.kind=='raid' then return {tier=r.tier,final=r.final,ended=r.ended} end
    end
    -- coop sp seeds
    function self.seeds()
        local id,why=self.ids()
        if not id then return false,why end
        local n,pw=points()
        if not n then return false,pw end
        return true,string.format('Survival Protocol: %d Beta Seeds on this co-op save.',n)
    end
    -- SP's sbo-catalogue.txt (economy/contract.lua's table), read at most every EVERY seconds, or nil and why.
    local cat=nil -- The last read: {at=clock, c=the table, why}.
    local function catalogue()
        local now=o.clock()
        if cat and now-cat.at<Economy.EVERY then return cat.c,cat.why end
        if not o.sp_folder then return nil,'the mod cannot read its files' end
        local text,e,code=files.read(o.sp_folder..'\\sbo-catalogue.txt')
        local c,why
        if text==nil then
            why=code==2 and 'no reward list yet: start Survival Protocol once' or 'sbo-catalogue.txt not read: '
                ..tostring(e)
        else
            c,why=Contract.catalogue(text)
            if not c then why='sbo-catalogue.txt ignored: '..why end
        end
        cat={at=now,c=c,why=why}
        return c,why
    end
    -- SP's tiers ({tier, open, stage, name}, sorted by tier) from an SP with its SBO mode (sbo=1 or more), or nil and
    -- why.
    function self.tiers()
        local c,why=catalogue()
        if c and not (c.sbo and c.sbo>=1) then c,why=nil,NO_SBO end
        return c and c.tiers,why
    end
    -- SP's world tier lines ({tiers={[1..3]=line}, bosses={[tier]=line}}, economy/contract.lua's world) from an SP with
    -- its SBO mode, or nil and why. fight.tiers reads them through the sp_world export.
    function self.world()
        local c,why=catalogue()
        if c and not (c.sbo and c.sbo>=1) then return nil,NO_SBO end
        if c and not c.world then return nil,'this Survival Protocol has no world tier lines' end
        return c and c.world,why
    end
    -- SP's raid lines ({tier, open, char, spawn, index, hp, atk, name}, sorted by tier; economy/contract.lua's raids)
    -- from an SP with its SBO mode, or nil and why. An SP with no raid line gives an empty list.
    function self.raids()
        local c,why=catalogue()
        if c and not (c.sbo and c.sbo>=1) then return nil,NO_SBO end
        return c and c.raids,why
    end
    -- Survival Protocol with its SBO mode: true, or false and why. Without it SBO shows no SP row, page or spot.
    function self.installed()
        local t,why=self.tiers()
        return t~=nil,why
    end
    -- The offers (economy/shop.lua's) of SP's catalogue with this SteamID's bought list, then the catalogue; or nil and
    -- why.
    local function offers(id)
        local c,why=catalogue()
        if not c then return nil,why end
        return Shop.offers(c,Contract.bought(read(bought_name(id)))),c
    end
    -- The pages' view: true and {tiers, cleared, offers, points (nil while there is no wallet), why (points' why)}, or
    -- false and why.
    local view=guard(function()
        local id,why=self.ids()
        if not id then return false,why end
        local list,c=offers(id)
        if not list then return false,c end
        local n,pw=points()
        return true,{tiers=c.tiers,cleared=c.cleared,offers=list,points=n,why=pw}
    end)
    local shown=nil -- view()'s last answer: {at=clock, ok, view or why}. A buy or a request drops it.
    -- The pages' view, read at most every EVERY seconds: the pages draw it many times a second.
    function self.list()
        local now=o.clock()
        if not (shown and now-shown.at<Economy.EVERY) then
            local ok,v=view()
            shown={at=now,ok,v}
        end
        return shown[1],shown[2]
    end
    -- coop sp shop: one offer a line, <n> <name> (tier <t>) <price> and owned, locked or needs <names>. An offer with
    -- no price says not for sale in place of the price.
    self.shop=guard(function()
        local id,why=self.ids()
        if not id then return false,why end
        local list,ow=offers(id)
        if not list then return false,ow end
        if #list==0 then return true,'Survival Protocol: the reward list is empty' end
        local rows={}
        for _,of in ipairs(list) do
            local state=of.owned and ' owned' or not of.price and ' not for sale' or of.locked and ' locked'
                or #of.missing>0 and ' needs '..table.concat(of.missing_names,', ') or ''
            rows[#rows+1]=string.format('%d %s (tier %d)%s%s',of.n,of.name,of.tier,of.price and ' '..of.price or '',
                state)
        end
        return true,table.concat(rows,'\n')
    end)
    -- coop sp buy <n|id>: offer n of coop sp shop, or the offer of that id, for its price in Beta Seeds.
    self.buy=guard(function(n)
        shown=nil
        local nb=busy()
        if nb then return false,nb end
        local id,index=self.ids()
        if not id then return false,index end
        local list,why=offers(id)
        if not list then return false,why end
        local of=list[n]
        for _,x in ipairs(list) do if x.id==n then of=x end end
        if not of then return false,'no reward '..tostring(n)..' in coop sp shop ('..#list..' listed)' end
        local have,pw=points()
        if not have then return false,pw end
        local ok,cw=Shop.check(of,have)
        if not ok then return false,cw end
        local total,bw=ledger(id,index).buy(of.id,of.price)
        if not total then return false,bw end
        return true,string.format('Survival Protocol: %s bought for %d Beta Seeds, %d left. It shows after a game '
            ..'restart.',of.name,of.price,total)
    end)
    -- request()'s refusals: this save's SteamID and index, or false and why.
    local function ready(tier,role)
        if math.type(tier)~='integer' or tier<1 or tier>6 then return false,'the tier is a whole number from 1 to 6' end
        if not ROLE[role] then return false,'the role is solo, host or guest' end
        local nb=busy()
        if nb then return false,nb end
        -- The run's save, made while the lobby's record is not closed, is put back at the title (game/sbo.h
        -- title_action).
        if o.lobby() then
            return false,'an SBO lobby session is still open: quit to the title to restore the co-op save'
        end
        local id,index=self.ids()
        if not id then return false,index end
        local r,why,key,other=result(id,index)
        if not r and key~=nil then return false,why end
        if r and not listed(id,index,r.run) then return false,'the last run is not paid yet' end
        if other and other.steamid==id and not listed(id,other.slot,other.run) then
            return false,'another save has an unpaid Survival Protocol run'
        end
        return id,index
    end
    -- Whether request() would write now: true, or false and why. coop sp start asks it before EVE leaves SBO Xion.
    self.check=guard(function(tier,role)
        local id,why=ready(tier,role)
        if not id then return false,why end
        return true
    end)
    -- A new run id of this save (<steamid>-<index>-<unix>-<counter>), or nil and why. run/run.lua takes it at the start
    -- so the caller has it before the request is written.
    function self.run_id()
        local id,index=self.ids()
        if not id then return nil,index end
        counter=counter+1
        return string.format('%s-%s-%d-%d',id,index,os.time(),counter)
    end
    -- SP's run request for this save (tier 1 to 6; role solo, host or guest; kind nil or raid; run: run_id()'s, or nil
    -- for a new one): true and its run id, or false and why. Refused while sbo-result.txt holds a run of this save or
    -- of another save of this SteamID that the save's ledger does not hold yet, or cannot be read or parsed, so SP
    -- never writes a new result over an unpaid one.
    self.request=guard(function(tier,role,kind,run)
        shown=nil
        if kind~=nil and kind~='raid' then return false,'the kind is raid or none' end
        local id,index=ready(tier,role)
        if not id then return false,index end
        run=run or self.run_id()
        local text=Contract.request_text({run=run,steamid=id,slot=tonumber(index),tier=tier,role=role,kind=kind})
        if not write('coop-sp-request.txt',text) then return false,'coop-sp-request.txt not written' end
        o.log(string.format('request: run %s, tier %d, %s%s',run,tier,role,kind and ', '..kind or ''))
        return true,run
    end)
    -- The request on disk (economy/contract.lua's request), or nil: online/modes/sp/run/run.lua takes a run up with it
    -- after a Lua reload.
    function self.requested()
        local text=o.folder and files.read(o.folder..'\\coop-sp-request.txt')
        return text and Contract.request(text) or nil
    end
    -- How SP ended that run: sbo-result.txt's ended (clear, fail or quit) when the file holds that run, else nil.
    function self.ended(run)
        local text=o.sp_folder and files.read(o.sp_folder..'\\sbo-result.txt')
        local r=text and Contract.result(text)
        return r and r.run==run and r.ended or nil
    end
    -- coop-sp-request.txt and its .tmp removed: true once neither is on disk, or false and why. A request left there
    -- arms SP at the next map load.
    function self.unrequest()
        if not o.folder then return true end
        for _,p in ipairs({o.folder..'\\coop-sp-request.txt',o.folder..'\\coop-sp-request.txt.tmp'}) do
            local gone,e,code=files.remove(p)
            if not gone and code~=2 then return false,'coop-sp-request.txt not removed: '..tostring(e) end
        end
        return true
    end
    return self
end

return Economy
