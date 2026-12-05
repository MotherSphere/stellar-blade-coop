-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/contract.lua: the key=value files SP and SBO exchange for the economy. Pure parsing, no state.
local Contract={}

local function int(v,lo,hi)
    local n=math.tointeger(tonumber(v))
    if n and n>=lo and n<=hi then return n end
end
local function word(v,max) return v and #v>=1 and #v<=(max or 40) and not v:find('[^%w_-]') and v or nil end

-- lines(text) -> list of {key,value} or nil,why. The first line must be version=1.
local function lines(text)
    if type(text)~='string' or text=='' then return nil,'empty file' end
    local out={}
    for line in text:gmatch('[^\r\n]+') do
        local k,v=line:match('^([%w_]+)=(.*)$')
        if k then out[#out+1]={k,v} end
    end
    if not out[1] or out[1][1]~='version' or out[1][2]~='1' then return nil,'version is not 1' end
    return out
end

local ENDED={clear=true,fail=true,quit=true,left=true,host=true} -- left: a guest left; host: the host left or closed.
local ROLE={solo=true,host=true,guest=true}
local function flag(v) if v=='0' then return false elseif v=='1' then return true end end
-- kind= of a request or a result: none (a run SBO pays) or raid (world.raids pays). Any other value is bad.
local function kind(kv,r)
    r.kind=kv.kind
    if kv.kind~=nil and kv.kind~='raid' then return 'missing or bad kind' end
end

function Contract.result(text)
    local ls,why=lines(text)
    if not ls then return nil,why end
    local kv={}
    for _,p in ipairs(ls) do kv[p[1]]=p[2] end
    local r={
        run=word(kv.run), slot=int(kv.slot,0,4), tier=int(kv.tier,1,6), waves=int(kv.waves,0,20),
        subboss=flag(kv.subboss), final=flag(kv.final), open=flag(kv.open),
        steamid=kv.steamid and kv.steamid:match('^%d+$'),
        ended=ENDED[kv.ended] and kv.ended, role=ROLE[kv.role] and kv.role,
    }
    for _,key in ipairs({'run','steamid','slot','tier','waves','subboss','final','ended','role','open'}) do
        if r[key]==nil then return nil,'missing or bad '..key end
    end
    -- joined: the first wave this player played (1 when SP writes none); a bad value refuses the file.
    r.joined=1
    if kv.joined~=nil then
        r.joined=int(kv.joined,1,20)
        if not r.joined then return nil,'missing or bad joined' end
    end
    local kw=kind(kv,r)
    if kw then return nil,kw end
    return r
end

local function item(v)
    local id,tier,kind,owned,needs,name=v:match('^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$')
    if not id then return nil end
    tier=int(tier,1,6)
    owned=flag(owned)
    if not (word(id) and tier and word(kind) and owned~=nil and name~='') then return nil end
    local list={}
    if needs~='-' then
        for n in needs:gmatch('[^,]+') do
            if not word(n) then return nil end
            list[#list+1]=n
        end
        if #list==0 then return nil end
    end
    return {id=id,tier=tier,kind=kind,name=name,owned=owned,needs=list}
end

-- tier=<1-6>|<open 0/1>|<stage row name>|<display name>: the stage's row name is what the native part looks up, so
-- only ASCII letters, digits and _ (1 to 40).
local function tier(v)
    local t,open,stage,name=v:match('^([^|]*)|([^|]*)|([^|]*)|(.*)$')
    if not t then return nil end
    t,open=int(t,1,6),flag(open)
    if not (t and open~=nil and #stage>=1 and #stage<=40 and not stage:find('[^A-Za-z0-9_]') and name~='') then
        return nil
    end
    return {tier=t,open=open,stage=stage,name=name}
end

-- A decimal 0 to max (10 by default) in plain digits (no sign, exponent, hex, inf or nan).
local function rate(v,max)
    if not (v:match('^%d+%.?%d*$') or v:match('^%.%d+$')) then return nil end
    local n=tonumber(v)
    if n and n<=(max or 10) then return n end
end

-- raid=<1-6>|<open 0/1>|<char id>|<spawn id>|<spawn index>|<hp rate add 0-50>|<attack rate add 0-50>|<display name>
-- char id: CharacterTable row of SP's boss (1 or more). spawn id and index: its EventSpawnTable key, 0 0 for none.
local function raid(v)
    local t,open,char,spawn,index,hp,atk,name=v:match('^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$')
    if not t then return nil end
    local r={tier=int(t,1,6),open=flag(open),char=int(char,1,0x7fffffff),spawn=int(spawn,0,0x7fffffff),
        index=int(index,0,0x7fffffff),hp=rate(hp,50),atk=rate(atk,50),name=name}
    for _,key in ipairs({'tier','open','char','spawn','index','hp','atk'}) do
        if r[key]==nil then return nil end
    end
    if name~='' then return r end
end

-- wtier= and wboss=<1-3>|<hp rate add>|<attack rate add>|<1 to 3 effect ids, comma-separated, or ->|<display name>
local function world_line(v)
    local t,hp,atk,ids,name=v:match('^([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$')
    if not t then return nil end
    t,hp,atk=int(t,1,3),rate(hp),rate(atk)
    if not (t and hp and atk and name~='') then return nil end
    local effects={}
    if ids~='-' then
        for id in (ids..','):gmatch('([^,]*),') do
            local n=int(id,1,0x7fffffff)
            if not n or #effects==3 then return nil end
            effects[#effects+1]=n
        end
    end
    return {tier=t,hp=hp,atk=atk,effects=effects,name=name}
end

-- sbo: SP's SBO-mode version (nil from an SP without it); tiers: SP's tier lines sorted by tier. world: with world=1
-- and all three wtier lines, {tiers={[1..3]=line}, bosses={[tier]=line}} (bosses may be empty), else nil. raids: SP's
-- raid lines sorted by tier. A bad item, tier, wtier, wboss or raid line, or a second line of a tier, is counted in
-- skipped.
function Contract.catalogue(text)
    local ls,why=lines(text)
    if not ls then return nil,why end
    local c={cleared={},items={},tiers={},raids={},skipped=0}
    local seen,raided={},{}
    local world,wtiers,wbosses=false,{},{}
    for _,p in ipairs(ls) do
        if p[1]=='world' then
            world=p[2]=='1'
        elseif p[1]=='wtier' or p[1]=='wboss' then
            local into=p[1]=='wtier' and wtiers or wbosses
            local l=world_line(p[2])
            if l and not into[l.tier] then into[l.tier]=l else c.skipped=c.skipped+1 end
        elseif p[1]=='sbo' then
            c.sbo=int(p[2],0,1000000)
            if not c.sbo then return nil,'bad sbo line' end
        elseif p[1]=='tier' then
            local t=tier(p[2])
            if t and not seen[t.tier] then
                seen[t.tier]=true
                c.tiers[#c.tiers+1]=t
            else
                c.skipped=c.skipped+1
            end
        elseif p[1]=='raid' then
            local r=raid(p[2])
            if r and not raided[r.tier] then
                raided[r.tier]=true
                c.raids[#c.raids+1]=r
            else
                c.skipped=c.skipped+1
            end
        elseif p[1]=='cleared' then
            local t,n=p[2]:match('^(%d+):(%d+)$')
            t,n=int(t,1,6),int(n,0,1000000)
            if not (t and n) then return nil,'bad cleared line' end
            c.cleared[t]=n
        elseif p[1]=='item' then
            local it=item(p[2])
            if it then c.items[#c.items+1]=it else c.skipped=c.skipped+1 end
        end
    end
    if world and wtiers[1] and wtiers[2] and wtiers[3] then c.world={tiers=wtiers,bosses=wbosses} end
    table.sort(c.tiers,function(a,b) return a.tier<b.tier end)
    table.sort(c.raids,function(a,b) return a.tier<b.tier end)
    return c
end

function Contract.bought(text)
    local set={}
    for line in (text or ''):gmatch('[^\r\n]+') do
        local id=line:match('^%s*(.-)%s*$')
        if id~='' and id:sub(1,1)~='#' then set[id]=true end
    end
    return set
end

function Contract.bought_text(set)
    local ids={}
    for id in pairs(set) do ids[#ids+1]=id end
    table.sort(ids)
    return #ids>0 and table.concat(ids,'\n')..'\n' or ''
end

local STATE={pending=true,done=true,dropped=true,unclear=true}
-- The lines, then the count of lines that do not parse (skipped).
function Contract.ledger(text)
    local out,skipped={},0
    for line in (text or ''):gmatch('[^\r\n]+') do
        local kind,key,amount,before,state=line:match('^(%a+) (%S+) (%-?%d+) (%-?%d+) (%a+)$')
        if (kind=='pay' or kind=='buy' or kind=='spend') and STATE[state] then
            out[#out+1]={kind=kind,key=key,amount=math.tointeger(tonumber(amount)),before=math.tointeger(tonumber(before)),state=state}
        else
            skipped=skipped+1
        end
    end
    return out,skipped
end

function Contract.ledger_text(entries)
    local out={}
    for _,e in ipairs(entries) do
        out[#out+1]=string.format('%s %s %d %d %s\n',e.kind,e.key,e.amount,e.before,e.state)
    end
    return table.concat(out)
end

-- r.kind: nil, or raid for a kind=raid line.
function Contract.request_text(r)
    return string.format('version=1\nrun=%s\nsteamid=%s\nslot=%d\ntier=%d\nrole=%s\n%s',r.run,r.steamid,r.slot,r.tier,
        r.role,r.kind and 'kind='..r.kind..'\n' or '')
end
-- request_text's file read back: {run, steamid, slot, tier, role, kind}, or nil and why.
function Contract.request(text)
    local ls,why=lines(text)
    if not ls then return nil,why end
    local kv={}
    for _,p in ipairs(ls) do kv[p[1]]=p[2] end
    local r={run=word(kv.run),steamid=kv.steamid and kv.steamid:match('^%d+$'),slot=int(kv.slot,0,4),
        tier=int(kv.tier,1,6),role=ROLE[kv.role] and kv.role}
    for _,key in ipairs({'run','steamid','slot','tier','role'}) do
        if r[key]==nil then return nil,'missing or bad '..key end
    end
    local kw=kind(kv,r)
    if kw then return nil,kw end
    return r
end

return Contract
