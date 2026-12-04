-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The forecast (tests/lua/world/weather/forecast_test.lua): the native part's wxf= spells (world/weather/rule.lua's
-- Rule.forecast) for her region and the members' regions, in local real time. The Online page's forecast section
-- (ui/kit/online_page.lua through the forecast export of world/weather/wiring.lua) and coop weather forecast read it.
local Forecast={}

-- For each region name of names, once and in order: {r=, spells= its first two spells of list, in time order}.
function Forecast.rows(list,names)
    local out,seen={},{}
    for _,r in ipairs(names) do
        if not seen[r] then
            seen[r]=true
            local spells={}
            for _,c in ipairs(list) do if c.r==r and #spells<2 then spells[#spells+1]=c end end
            out[#out+1]={r=r,spells=spells}
        end
    end
    return out
end

-- A spell c in w's words, in local time: its kind, its start and end, or its end alone once it runs (now: the shared
-- clock's UTC s, Rule.forecast's list.now).
function Forecast.spell(w,c,now)
    local x=w.weather
    local kind=x.kinds[c.k] or c.k
    if c.from<=now then return x.now:format(kind,os.date('%H:%M',c.to)) end
    return x.spell:format(kind,os.date('%H:%M',c.from),os.date('%H:%M',c.to))
end

-- The Online page's block (ui/kit/online_page.lua's Page.blocks form): a row a region with its name, its first spell
-- as the value, both spells in the pane, calm for a region with none; running or not by the line's shared clock
-- (list.now). nil without the wxf= line.
function Forecast.block(w,list,names)
    if not list then return nil end
    local now=list.now
    local x,rows=w.weather,{}
    for i,row in ipairs(Forecast.rows(list,names)) do
        local texts={}
        for j,c in ipairs(row.spells) do texts[j]=Forecast.spell(w,c,now) end
        rows[i]={id=row.r,text=x.regions[row.r] or row.r,shown=texts[1] or x.calm,
            desc=#texts>0 and table.concat(texts,'\n') or x.calm}
    end
    return {id='forecast',label=x.forecast,rows=rows}
end

return Forecast
