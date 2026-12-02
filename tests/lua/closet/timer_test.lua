-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's per-pass timer (closet/timer.lua): parts and laps on a fake clock, a pass over budget said once per
-- cause with its breakdown, a quick pass said never.
local run=dofile('tests/lua/closet/run.lua')
local Timer=require('closet.timer')

local function fake()
    local env={now=0,logs={},up=false,kb=1000}
    env.t=Timer.new({clock=function() return env.now end,log=function(m) env.logs[#env.logs+1]=m end,
        up=function() return env.up end,heap=function() return env.kb end})
    env.spend=function(s) env.now=env.now+s end
    return env
end

local tests={
    -- Perf round 17: so_far counts the running top-level part's time too (spent counts the ended parts only).
    so_far_counts_the_running_part=function()
        local e=fake()
        e.t.part('dress',function() e.spend(0.002) end)
        local inside,spent
        e.t.part('equip',function()
            e.spend(0.003)
            e.t.part('inner',function() e.spend(0.001); inside=e.t.so_far() end)
            spent=e.t.spent()
        end)
        ok(math.abs(inside-0.006)<1e-9,'the running part counted: '..inside)
        ok(math.abs(spent-0.002)<1e-9,'spent: the ended parts only')
        ok(math.abs(e.t.so_far()-0.006)<1e-9,'no part running: the ended parts')
        e.t.finish()
    end,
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
        -- Perf round 8: a pass over twice the budget is said each time, as again for its cause.
        e.t.part('icons',function() e.spend(0.02) end)
        e.t.finish()
        eq(#e.logs,3,'over 16 ms: said again')
        ok(e.logs[3]:find('closet pass: 20.0 ms, over 8.0 ms; again for icons: icons 20.0',1,true),e.logs[3])
        pass()
        eq(#e.logs,3,'under 16 ms: still once')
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
    summary_every_10_s_while_up=function()
        local e=fake()
        local function pass(list,studio,gap)
            e.spend(gap or 0.05)
            e.t.part('equip',function()
                e.spend(list); e.t.lap('list')
                e.spend(studio); e.kb=e.kb+2.5; e.t.lap('studio')
            end)
            e.kb=e.kb-2.5 -- a collector step outside the parts: not counted
            e.t.finish()
        end
        pass(0.001,0.002) -- not up: no stats
        e.up=true
        pass(0.001,0.002)
        e.kb=1500
        pass(0.001,0.012,0.15) -- a 150 ms stall outside our parts, then a slow studio
        for _=1,197 do pass(0.001,0.002) end
        eq(#e.logs,2,'the slow pass line and one summary: '..table.concat(e.logs,' | '))
        local line=e.logs[2]
        ok(line:find('^closet summary: 10%.%d s, %d+ passes'),line)
        ok(line:find('longest gap 150.0 ms',1,true),'the stall: '..line)
        ok(line:find('heap 1500 KB (+500)',1,true),'heap and its growth: '..line)
        ok(line:find('equip/studio 2.1/12.0',1,true),'a lap avg/max: '..line)
        -- Perf round 4: the heap growth per pass of each part and lap (a collector step counts 0).
        ok(line:find('KB/pass: equip 2.5, equip/studio 2.5',1,true),'KB per pass: '..line)
        e.up=false
        for _=1,300 do pass(0.001,0.002) end
        eq(#e.logs,2,'no summary while the menu is down')
    end,
    -- Perf round 5 (run19: the salon open 30 to 85 ms with no code change, the heap at 97-99 MB): a lap whose heap
    -- went down ran a collector step: the pass's line names it, the summary counts such passes.
    a_collector_step_is_named=function()
        local e=fake()
        e.up=true
        e.t.part('equip',function()
            e.spend(0.002); e.kb=e.kb+3; e.t.lap('list')
            e.spend(0.02); e.kb=e.kb-500; e.t.lap('salon')
        end)
        e.t.finish()
        eq(e.logs[1],'closet pass: 22.0 ms, over 8.0 ms; first for equip/salon: equip 22.0 (list 2.0, salon 20.0); '..
            'the collector ran in equip/salon')
        e.t.part('icons',function() e.spend(0.02); e.kb=e.kb-100 end)
        e.t.finish()
        ok(e.logs[2]:find('; the collector ran in icons$'),'a part with no laps: '..e.logs[2])
        for _=1,300 do e.spend(0.05); e.t.part('equip',function() e.t.lap('list') end); e.t.finish() end
        local line=e.logs[#e.logs]
        ok(line:find('; collector in 2 passes$'),line)
    end,
    -- Perf round 3 (run17: heap +10 to +30 MB per 10 s): a steady pass (no line, no summary) builds no table and no
    -- string: 15 parts and 20 laps (the frame's f_* sub-laps, perf round 7), 1000 passes with the collector stopped.
    a_steady_pass_allocates_nothing=function()
        local e=fake()
        e.up=true
        local function body() end
        local laps={'list','salon','buttons','sort','rules','read','hover','f_sb','f_reads','f_cam','f_focus','f_tile',
            'f_top','f_line','hints','f_label','f_input','f_send','studio','packs'}
        local function equip() for _,l in ipairs(laps) do e.t.lap(l) end end
        local names={'restore','open','packs','dress','head','head parts','options','equip','icons','colour',
            'world tint','lily world','shape','probe','thumbs'}
        local function pass()
            for _,n in ipairs(names) do e.t.part(n,n=='equip' and equip or body) end
            e.t.finish()
        end
        for _=1,5 do pass() end
        collectgarbage('collect')
        collectgarbage('stop')
        local before=collectgarbage('count')
        for _=1,1000 do pass() end
        local kb=collectgarbage('count')-before
        collectgarbage('restart')
        ok(kb<1,('1000 passes allocated %.2f KB'):format(kb))
    end,
}
run('timer_test',tests)
