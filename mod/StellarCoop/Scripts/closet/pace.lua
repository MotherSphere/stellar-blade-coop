-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A paced span: Pace.BUDGET s of work a tick. Perf round 7 (run21: one studio tick of 1747 ms painting a new look):
-- closet/equip/studio.lua opens a span around its painters; the options and colour painters and tints.lua's tint read
-- ask Pace.over() after each slot and, when it answers true, keep their place and stop (the caller goes on at its next
-- tick). Outside a span over() is always false: a pawn tick or a comrade paint runs through as before. No coroutine:
-- whether UE4SS's object calls work from a Lua thread of ours is not proven.
-- tests/lua/closet/pace_test.lua covers it.
local Pace={BUDGET=0.004}
local clock,deadline=nil,nil

-- Opens a span timed by clk (os.clock by default).
function Pace.start(clk)
    clock=clk or os.clock
    deadline=clock()+Pace.BUDGET
end
-- Closes the span.
function Pace.stop() clock,deadline=nil,nil end
-- Whether the open span's budget is spent; false with no span.
function Pace.over() return deadline~=nil and clock()>=deadline end

return Pace
