-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world.xionlift's copy of vehicles/bike/park.lua's key, number and read: the bike owns its own; a fix here does not
-- reach it.
-- The lift's record per Steam account and co-op save, no engine call: coop-lift-<steamid>-<saves><index>.txt beside
-- coop-settings.txt. It holds the two ends of the lift, one line each, version 1, tab-separated:
--   1  top|bottom  <map>  X  Y  Z  Yaw  Half
-- X Y Z: where EVE's actor stood when she placed that end, Yaw: where she looked, Half: her capsule's half height then
-- (all in centimetres and degrees, as the game's). The record lives in the mod's folder, never in SB's save.
-- tests/lua/world/xionlift/spot_test.lua covers it with lua5.4 alone.
local S={}
S.ENDS={'top','bottom'}
-- A number as text with a dot whatever the locale.
function S.number(v) return (string.format('%.9g',v):gsub(',','.')) end
-- The record's file for this account and save, from the status text: the mod= line's SteamID, the slot= line's index
-- while its verdict is coop (never a plain solo save), its saves= word. nil while any of them does not read (the
-- title, a load, saves=off, the Steam link not ready, a solo save).
function S.key(status)
    local raw='\n'..(status or '')
    local slot,index,saves=raw:match('\nslot=(%a+) index=(%d) marker=%S+ saves=(%a+)')
    local id=raw:match('\nmod=[^\r\n]* steamid=([1-9]%d*)')
    if not (id and slot=='coop' and (saves=='coop' or saves=='main')) then return nil end
    return ('coop-lift-%s-%s%s.txt'):format(id,saves,index)
end
-- The record's text from the ends ({top=<place>, bottom=<place>}, each may be nil): one line an end, top first. A
-- place is {map=, at={X,Y,Z}, yaw=, half=}.
function S.text(ends)
    local lines={}
    for _,which in ipairs(S.ENDS) do
        local p=ends[which]
        if p then
            lines[#lines+1]=table.concat({'1',which,p.map,S.number(p.at.X),S.number(p.at.Y),S.number(p.at.Z),
                S.number(p.yaw),S.number(p.half)},'\t')
        end
    end
    return table.concat(lines,'\n')..(#lines>0 and '\n' or '')
end
-- The ends from the record's text: {top=, bottom=}, then the refused lines as {n=<line number>, why=}. A line is
-- refused when it is not version 1, names no end or an end twice, has a map that is no lower-case package path, a
-- field missing or not a number, a position past 10,000,000 cm, an angle past 360 degrees or a half height outside
-- 10 to 300 cm.
function S.read(text)
    local ends,refused={},{}
    local n=0
    for line in (text or ''):gmatch('[^\r\n]+') do
        n=n+1
        local f={}
        for field in (line..'\t'):gmatch('([^\t]*)\t') do f[#f+1]=field end
        local which,map=f[2],f[3] or ''
        local why
        if #f~=8 or f[1]~='1' then why='not version 1 with 8 fields'
        elseif which~='top' and which~='bottom' then why='no end named'
        elseif ends[which] then why='a second '..which
        elseif #map>128 or not map:find('^/[a-z0-9_/%-]*$') then why='bad map'
        else
            local v={}
            for k=4,8 do v[k]=tonumber(f[k]) end
            -- NaN fails each comparison too.
            for k=4,6 do if not (v[k] and math.abs(v[k])<=1e7) then why='bad position' end end
            if not why and not (v[7] and math.abs(v[7])<=360) then why='bad yaw' end
            if not why and not (v[8] and v[8]>=10 and v[8]<=300) then why='bad half height' end
            if not why then ends[which]={map=map,at={X=v[4],Y=v[5],Z=v[6]},yaw=v[7],half=v[8]} end
        end
        if why then refused[#refused+1]={n=n,why=why} end
    end
    return ends,refused
end
return S
