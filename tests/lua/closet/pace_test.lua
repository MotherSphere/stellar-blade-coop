-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Paced spans (closet/pace.lua) over a fake clock: over() answers once the budget is spent inside a span, never
-- outside one.
local run=dofile('tests/lua/closet/run.lua')
local Pace=require('closet.pace')

run('pace_test',{
    over_answers_inside_a_span_only=function()
        local now=0
        local clock=function() return now end
        eq(Pace.over(),false,'no span')
        Pace.start(clock)
        eq(Pace.over(),false,'budget left')
        now=Pace.BUDGET
        eq(Pace.over(),true,'budget spent')
        Pace.stop()
        eq(Pace.over(),false,'closed: a pawn paint runs through')
        Pace.start(clock)
        eq(Pace.over(),false,'a new span: a new budget')
        Pace.stop()
    end,
})
