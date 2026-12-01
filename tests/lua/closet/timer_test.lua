-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's per-pass timer (closet/timer.lua): parts and laps on a fake clock, a pass over budget said once per
-- cause with its breakdown, a quick pass said never.
local run=dofile('tests/lua/closet/run.lua')
local Timer=require('closet.timer')

local function fake()
    local env={now=0,logs={}}
    env.t=Timer.new({clock=function() return env.now end,log=function(m) env.logs[#env.logs+1]=m end})
    env.spend=function(s) env.now=env.now+s end
    return env
end

local tests={
    quick_pass_says_nothing=function()
        local e=fake()
        e.t.part('dress',function() e.spend(0.002) end)
        e.t.part('equip',function() e.spend(0.003) end)
        local total=e.t.finish()
        ok(math.abs(total-0.005)<1e-9,'total of the parts')
        eq(#e.logs,0,'under 8 ms: no line')
    end,
    slow_pass_said_once_per_cause_with_laps=function()
        local e=fake()
        local function pass()
            e.t.part('dress',function() e.spend(0.001) end)
            e.t.part('equip',function()
                e.spend(0.004); e.t.lap('list')
                e.spend(0.009); e.t.lap('studio')
            end)
            return e.t.finish()
        end
        pass()
        eq(#e.logs,1,'a slow pass is said')
        eq(e.logs[1],'closet pass: 14.0 ms, over 8.0 ms; first for equip/studio: dress 1.0, equip 13.0 '..
            '(list 4.0, studio 9.0)','total, cause and each part with its laps')
        pass()
        eq(#e.logs,1,'the same cause is said once')
        e.t.part('icons',function() e.spend(0.02) end)
        e.t.finish()
        eq(#e.logs,2,'a new cause is said')
        ok(e.logs[2]:find('first for icons: icons 20.0',1,true),'a part with no laps is its own cause')
    end,
    part_returns_results_and_nests=function()
        local e=fake()
        local a,b=e.t.part('restore',function(x) return x,2 end,1)
        eq(a,1,'first result') eq(b,2,'second result')
        e.t.part('equip',function()
            e.spend(0.001)
            e.t.part('packs',function() e.spend(0.01) end) -- once() inside the page's pass
            e.t.lap('list')
        end)
        e.t.finish()
        ok(e.logs[1]:find('packs 10.0',1,true),'a nested part is counted on its own')
    end,
}
run('timer_test',tests)
