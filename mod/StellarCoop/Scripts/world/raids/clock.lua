-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/clock.lua: the raid's ledger keys and what they say. The ledger is the raid state: a warp is spent as
-- raidwarp<tier>#<unix>, its refund paid as raidback<tier>#<unix>, a kill paid as raid<tier>@<YYYY-MM-DD>#<kill id>.
-- The kill id is a unix time (open-world kill) or an arena run id <steamid>-<index>-<time>-<counter>. The lines are
-- sp_raid.keys('raid')'s: {kind, key, amount, state}. Pure: the day is the PC's local date (os.date).
local Rules=require('world.raids.rules')
local Clock={}

local function day(t) return os.date('%Y-%m-%d',t) end
-- The time in an id after #: all digits, or the third dash field of a run id. Else nil.
local function id_time(id)
    if type(id)~='string' then return nil end
    if id:match('^%d+$') then return math.tointeger(tonumber(id)) end
    local t=id:match('^[^%-]+%-[^%-]+%-(%d+)%-%d+$')
    return t and math.tointeger(tonumber(t))
end
-- The lines that count: a dropped line changed nothing. A pending or unclear one may have paid, so it counts.
local function each(lines,f)
    if type(lines)~='table' then return end
    for _,e in ipairs(lines) do
        if type(e)=='table' and type(e.key)=='string' and e.state~='dropped' then f(e) end
    end
end

function Clock.warp_key(tier,unix) return string.format('raidwarp%d#%d',tier,unix) end
function Clock.back_key(tier,unix) return string.format('raidback%d#%d',tier,unix) end
-- The kill's key: id a unix time, or a run id with t the time whose day it is (default: the id's own time). Nil when
-- the tier or the id is bad.
function Clock.kill_key(tier,id,t)
    tier=Rules.tier(tier)
    local own=math.type(id)=='integer' and id or id_time(id)
    if not tier or not own then return nil end
    return string.format('raid%d@%s#%s',tier,day(t or own),tostring(id))
end

-- The time of a kill key (the part after #), or nil.
function Clock.time_of(key) return id_time(type(key)=='string' and key:match('#(.*)$') or nil) end

-- The highest kill time of that tier, or nil. A key whose time does not parse is skipped and given to log.
function Clock.last_kill(lines,tier,log)
    local prefix='raid'..tostring(tier)..'@'
    local last
    each(lines,function(e)
        if e.key:sub(1,#prefix)~=prefix then return end
        local t=Clock.time_of(e.key)
        if not t then
            if log then log('raid: key '..e.key..' has no time, skipped') end
        elseif not last or t>last then last=t end
    end)
    return last
end

-- Seconds until that tier's boss is back at time now: 0 when up, at most RESPAWN.
function Clock.back_in(lines,tier,now,log)
    local last=Clock.last_kill(lines,tier,log)
    if not last then return 0 end
    return math.max(0,math.min(Rules.RESPAWN,last+Rules.RESPAWN-now))
end

-- True when the day of time t has no kill line of that tier. except: the kill's own key, so a retry pays the same.
function Clock.first_today(lines,tier,t,except)
    local prefix='raid'..tostring(tier)..'@'..day(t)..'#'
    local first=true
    each(lines,function(e)
        if e.key~=except and e.key:sub(1,#prefix)==prefix then first=false end
    end)
    return first
end

-- The seeds a kill of that tier at time t pays (rules.lua), or nil for a bad tier.
function Clock.reward(lines,tier,t,except)
    return Rules.reward(tier,Clock.first_today(lines,tier,t,except))
end

-- The state of the warp spent at unix (done, pending or unclear), or nil when the ledger did not spend it.
function Clock.spent(lines,tier,unix)
    local key,state=Clock.warp_key(tier,unix),nil
    each(lines,function(e) if e.key==key then state=e.state end end)
    return state
end

-- A raid row's state at time now: locked (not open in SP), down and the seconds until back, unavailable (no spot for
-- that tier, or no ledger lines), else how its spot is fought (world or arena, spots.lua's how()). r: sp_raid.list()'s
-- row; lines: sp_raid.keys('raid')'s or nil.
function Clock.state(r,how,lines,now,log)
    if not r.open then return 'locked' end
    if not how or type(lines)~='table' then return 'unavailable' end
    local back=Clock.back_in(lines,r.tier,now,log)
    if back>0 then return 'down',back end
    return how
end

return Clock
