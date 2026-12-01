-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's per-pass timer (Schizo 1 Dec 2026, perf round: "the best native feeling performance it can have").
-- main/frame.lua runs M.closet.tick under M.guarded, not M.peaked, so the minute's frame line never shows closet time.
-- This timer wraps every part of one closet pass (closet/wiring.lua: the restore, then each tick part) and says a pass
-- over BUDGET with its parts, once per cause: the slowest part, and its slowest lap when it has laps (the Equipment
-- page's list, salon, buttons and studio: closet/equip/page.lua calls lap after each).
-- Timer.new{log=fn(line), clock=fn -> s (default os.clock), budget=s (default BUDGET)} ->
--   part(name, fn, ...) -> fn's results (no guard here: the caller passes M.guarded's call)
--   lap(name)           -> the time since the part began or the last lap goes to that lap of the running part
--   finish()            -> this pass's total in s; a pass over budget said once per cause
local Timer = {}

Timer.BUDGET = 0.008 -- s: about 8 ms of ours a frame is the target, nothing over 16 ms.

function Timer.new(o)
    local clock = o.clock or os.clock
    local budget = o.budget or Timer.BUDGET
    local parts, order, laps = {}, {}, {} -- this pass: part -> s, parts in run order, part -> {lap -> s, order}
    local current, last, total = nil, 0, 0 -- the running part, its last lap's time, this pass's top-level time
    local said = {}
    local self = {}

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
        parts, order, laps, current, total = {}, {}, {}, nil, 0
        return spent
    end

    return self
end

return Timer
