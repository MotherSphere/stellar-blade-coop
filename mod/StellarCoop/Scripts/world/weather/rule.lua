-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's rules, with no engine call (tests/lua/world/weather/rule_test.lua). Lua never computes the weather: the
-- native part prints it (wx=, wxf=) from the shared calendar (native/src/game/worldclock.h), the same on every PC.
local Rule={}

-- The kinds a test spell may set (coop weather set), as the native part spells them.
Rule.KINDS={clear=true,rain=true,storm=true,snow=true,sand=true,toxic=true,wind=true}

-- The wx= line as a table: state, r (region name), k (kind), a, w, m (numbers), au (boolean), bolt={n=, age=, m=},
-- src, cal; a field it does not know kept as a number or a word. nil when the text has none (an older DLL).
function Rule.native(text)
    local line=text and ('\n'..text):match('\nwx=([^\r\n]*)')
    if not line then return nil end
    local t={state=line:match('^(%S+)')}
    for k,v in line:gmatch('(%w+)=(%S+)') do
        if k=='bolt' then
            local n,age,m=v:match('^(%d+),(%d+),(%d+)$')
            t.bolt={n=tonumber(n),age=tonumber(age),m=tonumber(m)}
        elseif k=='au' then
            t.au=v=='1'
        else
            t[k]=tonumber(v) or v
        end
    end
    return t
end

-- coop weather bench's wxt= line as {p50, p95, p99, n} (frame times in us, the window's frame count), or nil.
function Rule.bench(text)
    local line=text and ('\n'..text):match('\nwxt=([^\r\n]*)')
    if not line then return nil end
    local p50,p95,p99,n=line:match('^p50=(%d+) p95=(%d+) p99=(%d+) n=(%d+)$')
    return p50 and {p50=tonumber(p50),p95=tonumber(p95),p99=tonumber(p99),n=tonumber(n)} or nil
end

-- The wxf= line as a list of {r, k, from, to} (UTC seconds on the shared clock), empty when no spell comes, with now:
-- the shared clock when the native part wrote the line. Compare the spells with now, never with os.time (the PC's own
-- clock, off by the Steam correction on a PC whose clock is wrong). nil when the text has no such line.
function Rule.forecast(text)
    local line=text and ('\n'..text):match('\nwxf=([^\r\n]*)')
    local now=line and line:match('^now=(%d+)')
    if not now then return nil end
    local list={now=tonumber(now)}
    for entry in line:gmatch('[^;]+') do
        local r,k,from,to=entry:match('^(%w+):(%a+):(%d+):(%d+)$')
        if r then list[#list+1]={r=r,k=k,from=tonumber(from),to=tonumber(to)} end
    end
    return list
end

-- Solo, for s={mode, members (link.members()), match (link.match()), realm}: no member linked (hosting with nobody
-- linked counts), no match, no realm join (online/mmo's joined flag).
function Rule.solo(s)
    for _,m in ipairs(s.members or {}) do if m.linked then return false end end
    return s.match==nil and not s.realm
end

local DOWN={['Boss Challenge']=true,['training room']=true,['SBO lobby']=true}
local HELD={['photo mode']=true,["another player's pause"]=true}
local STILL={pinned=true,['Night Operation']=true,['match hour']=true}
-- The state and its reason for s={region (core/regions.lua's row or nil), setting_on, solo, why (day/night's reason,
-- nil when that module is off), kind (the wx= line's, nil before one), sb_sand (SB's story sandstorm is on)}. First
-- match wins. Talks and cutscenes are no input: the weather keeps running.
function Rule.state(s)
    if not s.region then return 'none','no region' end
    if DOWN[s.why] then return 'down',s.why end
    if s.sb_sand and s.kind=='sand' then return 'down','SB sandstorm' end
    if not s.setting_on and s.solo then return 'off','weather=off' end
    if HELD[s.why] then return 'held',s.why end
    if STILL[s.why] then return 'still',s.why end
    return 'on',s.why or 'clock'
end

-- What the day/night ask carries: wx (the weather's light drawn) while on or held, the region's index or 127.
function Rule.sky_bits(state,region)
    return state=='on' or state=='held',region and region.index or 127
end

return Rule
