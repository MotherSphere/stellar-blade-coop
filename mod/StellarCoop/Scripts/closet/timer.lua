-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's per-pass timer (Schizo 1 Dec 2026, perf round: "the best native feeling performance it can have").
-- main/frame.lua runs M.closet.tick under M.guarded, not M.peaked, so the minute's frame line never shows closet time.
-- This timer wraps every part of one closet pass (closet/wiring.lua: the restore, then each tick part) and says a pass
-- over BUDGET with its parts, once per cause (each time when over twice BUDGET): the slowest part, and its slowest lap when it has laps (the Equipment
-- page's list, salon, buttons and studio: closet/equip/page.lua calls lap after each).
-- While up() answers true (the pause menu shows) a summary line every SUMMARY s gives each part's and lap's average
-- and maximum per pass, the pass total, the longest time between two passes (a stall outside our parts shows there)
-- and the Lua heap (collectgarbage 'count', o.heap): the steady cost the first-line-per-cause log never shows again.
-- Timer.new{log=fn(line), clock=fn -> s (default os.clock), budget=s (default BUDGET), up=fn -> bool (default:
-- never), heap=fn -> KB} ->
--   part(name, fn, ...) -> fn's results (no guard here: the caller passes M.guarded's call)
--   lap(name)           -> the time since the part began or the last lap goes to that lap of the running part
--   finish()            -> this pass's total in s; a pass over budget said once per cause
--   spent()             -> this pass's time so far in its ended top-level parts
--   so_far()            -> spent() and the running top-level part's time so far
local Timer = {}

Timer.BUDGET = 0.008 -- s: about 8 ms of ours a frame is the target, nothing over 16 ms.
Timer.SUMMARY = 10 -- s between two summary lines while up() holds.

function Timer.new(o)
    local clock = o.clock or os.clock
    local budget = o.budget or Timer.BUDGET
    -- Perf round 3 (run17: the heap grew 10-30 MB per 10 s; this timer made about 4 KB of tables a pass): this pass's
    -- parts and laps live in tables kept across passes, a part or lap is in this pass when its seen mark is the pass's
    -- number. part -> s, part -> seen, the parts in run order (n of them); per part: lap -> s, lap -> seen, laps in order.
    local pass_no = 1
    local p_time, p_seen, order, n_order = {}, {}, {}, 0
    local l_time, l_seen, l_order, l_n = {}, {}, {}, {}
    -- Perf round 4 (run18: about 3.8 KB of garbage a pass idle on the grid): the Lua heap each part and lap grew by
    -- (o.heap's KB; a collector step inside one counts as 0, never below), summed per pass like the times.
    local p_kb, l_kb = {}, {}
    local current, last, total = nil, 0, 0 -- the running part, its last lap's time, this pass's top-level time
    local top_began = nil -- the clock at which the running top-level part began (so_far)
    local last_kb = 0 -- the heap at the running part's start or its last lap
    -- Perf round 5 (run19: the salon open went from 30 to 85 ms with no code change, the heap at 97-99 MB): a lap or a
    -- part with no laps whose heap went down ran a collector step. This pass's first such one (gc_in) and how many
    -- passes since the last summary had one (gc_passes).
    local gc_in, gc_passes = nil, 0
    local said = {}
    local up = o.up or function() return false end
    local heap = o.heap or function() return collectgarbage('count') end
    local self = {}
    -- The summary's stats since its last line: per part {sum, max} and per part and lap {sum, max}, in first-seen order.
    local stats, stat_order, lstats, passes, pass_sum, pass_max, gap_max = {}, {}, {}, 0, 0, 0, 0
    local since, last_end, heap_at = nil, nil, nil
    local function note(st, v, kb)
        st.sum = st.sum + v
        if v > st.max then st.max = v end
        st.kb = st.kb + kb
    end
    -- The end of a part begun at began (the part it ran in: was, its last lap: was_last): its time noted, fn's
    -- results handed on (no table of them).
    local function done(name, was, was_last, began, kb0, was_kb, ...)
        local spent = clock() - began
        local grew = heap() - kb0
        current, last, last_kb = was, was_last, was_kb
        if p_seen[name] ~= pass_no then
            p_seen[name], p_time[name], p_kb[name] = pass_no, 0, 0
            n_order = n_order + 1
            order[n_order] = name
            l_n[name] = 0
        end
        p_time[name] = p_time[name] + spent
        if grew > 0 then p_kb[name] = p_kb[name] + grew end
        if grew < 0 and l_n[name] == 0 and not gc_in then gc_in = name end
        if not was then total = total + spent end -- a part inside another is in the breakdown, not twice in the total
        return ...
    end

    function self.part(name, fn, ...)
        local was, was_last, was_kb = current, last, last_kb
        local kb0 = heap()
        local began = clock()
        current, last, last_kb = name, began, kb0
        if not was then top_began = began end
        return done(name, was, was_last, began, kb0, was_kb, fn(...))
    end

    function self.lap(name)
        local part = current
        if not part then return end
        local now = clock()
        local kb = heap()
        local t, seen = l_time[part], l_seen[part]
        if not t then
            t, seen = {}, {}
            l_time[part], l_seen[part], l_order[part], l_kb[part] = t, seen, {}, {}
        end
        local lk = l_kb[part]
        if p_seen[part] ~= pass_no then -- its first lap in this pass, before the part ended
            p_seen[part], p_time[part], p_kb[part] = pass_no, 0, 0
            n_order = n_order + 1
            order[n_order] = part
            l_n[part] = 0
        end
        if seen[name] ~= pass_no then
            seen[name], t[name], lk[name] = pass_no, 0, 0
            local n = l_n[part] + 1
            l_n[part] = n
            l_order[part][n] = name
        end
        t[name] = t[name] + now - last
        if kb > last_kb then lk[name] = lk[name] + kb - last_kb end
        if kb < last_kb and not gc_in then gc_in = part .. '/' .. name end
        last, last_kb = now, kb
    end

    -- Perf round 5: this pass's time so far in its ended top-level parts (the icons wait on a busy pass).
    function self.spent() return total end
    -- Perf round 17 (run34: list opens of 17-23 ms, an icon import or a studio wear on top of the open's reads): this
    -- pass's time so far, the running top-level part's included, for a step that cannot be split inside a part.
    function self.so_far() return total + (current and top_began and clock() - top_began or 0) end

    local function ms(s) return ('%.1f'):format(s * 1000) end

    function self.finish()
        local top = nil
        for i = 1, n_order do
            local name = order[i]
            if not top or p_time[name] > p_time[top] then top = name end
        end
        if total > budget then
            local cause = top
            local worst
            for i = 1, top and l_n[top] or 0 do
                local n = l_order[top][i]
                if not worst or l_time[top][n] > l_time[top][worst] then worst = n end
            end
            if worst then cause = top .. '/' .. worst end
            -- Perf round 8 (run22: the 59 and 47 ms passes had no line, their cause said before): a pass over twice the
            -- budget (16 ms) is said each time.
            local first = not said[cause]
            if first or total > 2 * budget then
                said[cause] = true
                local bits = {}
                for i = 1, n_order do
                    local name = order[i]
                    if p_time[name] >= 0.0005 then
                        local sub = {}
                        for j = 1, l_n[name] do
                            local n = l_order[name][j]
                            if l_time[name][n] >= 0.0005 then sub[#sub + 1] = n .. ' ' .. ms(l_time[name][n]) end
                        end
                        bits[#bits + 1] = name .. ' ' .. ms(p_time[name])
                            .. (#sub > 0 and ' (' .. table.concat(sub, ', ') .. ')' or '')
                    end
                end
                o.log(('closet pass: %s ms, over %s ms; %s for %s: %s%s'):format(ms(total), ms(budget),
                    first and 'first' or 'again', cause,
                    table.concat(bits, ', '), gc_in and '; the collector ran in ' .. gc_in or ''))
            end
        end
        local spent = total
        local now = clock()
        if up() then
            if not since then since, heap_at = now, heap() end
            if last_end and now - spent - last_end > gap_max then gap_max = now - spent - last_end end
            passes, pass_sum = passes + 1, pass_sum + total
            if gc_in then gc_passes = gc_passes + 1 end
            if total > pass_max then pass_max = total end
            for i = 1, n_order do
                local name = order[i]
                local st = stats[name]
                if not st then
                    st = {sum = 0, max = 0, kb = 0}
                    stats[name], lstats[name] = st, {order = {}}
                    stat_order[#stat_order + 1] = name
                end
                note(st, p_time[name], p_kb[name])
                local ls = lstats[name]
                for j = 1, l_n[name] do
                    local n = l_order[name][j]
                    local lt = ls[n]
                    if not lt then lt = {sum = 0, max = 0, kb = 0}; ls[n] = lt; ls.order[#ls.order + 1] = n end
                    note(lt, l_time[name][n], l_kb[name][n])
                end
            end
            if now - since >= Timer.SUMMARY then
                local bits, kbs = {}, {}
                local function add(label, st)
                    if st.max >= 0.0005 then
                        bits[#bits + 1] = ('%s %s/%s'):format(label, ms(st.sum / passes), ms(st.max))
                    end
                    if st.kb / passes >= 0.05 then kbs[#kbs + 1] = ('%s %.1f'):format(label, st.kb / passes) end
                end
                for _, name in ipairs(stat_order) do
                    add(name, stats[name])
                    for _, n in ipairs(lstats[name].order) do add(name .. '/' .. n, lstats[name][n]) end
                end
                local kb = heap()
                o.log(('closet summary: %.1f s, %d passes, pass avg/max %s/%s ms, longest gap %s ms, heap %d KB'
                    .. ' (%+d); avg/max ms: %s; KB/pass: %s; collector in %d passes'):format(now - since, passes,
                    ms(pass_sum / passes), ms(pass_max), ms(gap_max), math.floor(kb), math.floor(kb - heap_at),
                    table.concat(bits, ', '), #kbs > 0 and table.concat(kbs, ', ') or 'none', gc_passes))
                stats, stat_order, lstats, passes, pass_sum, pass_max, gap_max, since = {}, {}, {}, 0, 0, 0, 0, nil
                gc_passes = 0
            end
            last_end = now
        elseif since or last_end then
            stats, stat_order, lstats, passes, pass_sum, pass_max, gap_max, since, last_end =
                {}, {}, {}, 0, 0, 0, 0, nil, nil
            gc_passes = 0
        end
        pass_no, n_order, current, total, gc_in = pass_no + 1, 0, nil, 0, nil
        return spent
    end

    return self
end

return Timer
