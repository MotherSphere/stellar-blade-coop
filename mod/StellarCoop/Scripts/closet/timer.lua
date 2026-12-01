-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's per-pass timer (Schizo 1 Dec 2026, perf round: "the best native feeling performance it can have").
-- main/frame.lua runs M.closet.tick under M.guarded, not M.peaked, so the minute's frame line never shows closet time.
-- This timer wraps every part of one closet pass (closet/wiring.lua: the restore, then each tick part) and says a pass
-- over BUDGET with its parts, once per cause: the slowest part, and its slowest lap when it has laps (the Equipment
-- page's list, salon, buttons and studio: closet/equip/page.lua calls lap after each).
-- While up() answers true (the pause menu shows) a summary line every SUMMARY s gives each part's and lap's average
-- and maximum per pass, the pass total, the longest time between two passes (a stall outside our parts shows there)
-- and the Lua heap (collectgarbage 'count', o.heap): the steady cost the first-line-per-cause log never shows again.
-- Timer.new{log=fn(line), clock=fn -> s (default os.clock), budget=s (default BUDGET), up=fn -> bool (default:
-- never), heap=fn -> KB} ->
--   part(name, fn, ...) -> fn's results (no guard here: the caller passes M.guarded's call)
--   lap(name)           -> the time since the part began or the last lap goes to that lap of the running part
--   finish()            -> this pass's total in s; a pass over budget said once per cause
local Timer = {}

Timer.BUDGET = 0.008 -- s: about 8 ms of ours a frame is the target, nothing over 16 ms.
Timer.SUMMARY = 10 -- s between two summary lines while up() holds.

function Timer.new(o)
    local clock = o.clock or os.clock
    local budget = o.budget or Timer.BUDGET
    local parts, order, laps = {}, {}, {} -- this pass: part -> s, parts in run order, part -> {lap -> s, order}
    local current, last, total = nil, 0, 0 -- the running part, its last lap's time, this pass's top-level time
    local said = {}
    local up = o.up or function() return false end
    local heap = o.heap or function() return collectgarbage('count') end
    local self = {}
    -- The summary's stats since its last line: per part and 'part/lap' {sum, max}, in first-seen order.
    local stats, stat_order, passes, pass_sum, pass_max, gap_max = {}, {}, 0, 0, 0, 0
    local since, last_end, heap_at = nil, nil, nil
    local function note(name, v)
        local st = stats[name]
        if not st then st = {sum = 0, max = 0}; stats[name] = st; stat_order[#stat_order + 1] = name end
        st.sum = st.sum + v
        if v > st.max then st.max = v end
    end

    function self.part(name, fn, ...)
        local was, was_last = current, last
        local began = clock()
        current, last = name, began
        local r = table.pack(fn(...))
        local spent = clock() - began
        current, last = was, was_last
        if not parts[name] then order[#order + 1] = name end
        parts[name] = (parts[name] or 0) + spent
        if not was then total = total + spent end -- a part inside another is in the breakdown, not twice in the total
        return table.unpack(r, 1, r.n)
    end

    function self.lap(name)
        if not current then return end
        local now = clock()
        local l = laps[current]
        if not l then l = {order = {}}; laps[current] = l end
        if not l[name] then l.order[#l.order + 1] = name end
        l[name] = (l[name] or 0) + now - last
        last = now
    end

    local function ms(s) return ('%.1f'):format(s * 1000) end

    function self.finish()
        local top = nil
        for _, name in ipairs(order) do
            if not top or parts[name] > parts[top] then top = name end
        end
        if total > budget then
            local cause, bits = top, {}
            local l = laps[top]
            if l then
                local worst
                for _, n in ipairs(l.order) do if not worst or l[n] > l[worst] then worst = n end end
                if worst then cause = top .. '/' .. worst end
            end
            if not said[cause] then
                said[cause] = true
                for _, name in ipairs(order) do
                    if parts[name] >= 0.0005 then
                        local sub, lp = {}, laps[name]
                        for _, n in ipairs(lp and lp.order or {}) do
                            if lp[n] >= 0.0005 then sub[#sub + 1] = n .. ' ' .. ms(lp[n]) end
                        end
                        bits[#bits + 1] = name .. ' ' .. ms(parts[name])
                            .. (#sub > 0 and ' (' .. table.concat(sub, ', ') .. ')' or '')
                    end
                end
                o.log(('closet pass: %s ms, over %s ms; first for %s: %s'):format(ms(total), ms(budget), cause,
                    table.concat(bits, ', ')))
            end
        end
        local spent = total
        local now = clock()
        if up() then
            if not since then since, heap_at = now, heap() end
            if last_end and now - spent - last_end > gap_max then gap_max = now - spent - last_end end
            passes, pass_sum = passes + 1, pass_sum + total
            if total > pass_max then pass_max = total end
            for _, name in ipairs(order) do
                note(name, parts[name])
                local lp = laps[name]
                for _, n in ipairs(lp and lp.order or {}) do note(name .. '/' .. n, lp[n]) end
            end
            if now - since >= Timer.SUMMARY then
                local bits = {}
                for _, name in ipairs(stat_order) do
                    local st = stats[name]
                    if st.max >= 0.0005 then
                        bits[#bits + 1] = ('%s %s/%s'):format(name, ms(st.sum / passes), ms(st.max))
                    end
                end
                local kb = heap()
                o.log(('closet summary: %.1f s, %d passes, pass avg/max %s/%s ms, longest gap %s ms, heap %d KB'
                    .. ' (%+d); avg/max ms: %s'):format(now - since, passes, ms(pass_sum / passes), ms(pass_max),
                    ms(gap_max), math.floor(kb), math.floor(kb - heap_at), table.concat(bits, ', ')))
                stats, stat_order, passes, pass_sum, pass_max, gap_max, since = {}, {}, 0, 0, 0, 0, nil
            end
            last_end = now
        else
            stats, stat_order, passes, pass_sum, pass_max, gap_max, since, last_end = {}, {}, 0, 0, 0, 0, nil, nil
        end
        parts, order, laps, current, total = {}, {}, {}, nil, 0
        return spent
    end

    return self
end

return Timer
