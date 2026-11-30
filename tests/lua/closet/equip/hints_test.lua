-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's hint line (closet/equip/hints.lua) over fakes of the pause menu: SB's key hints in its root
-- canvas at fixed numbers, label and glyphs set, never clickable; drawn again only when the list or the menu changes;
-- gone on nil and stop; a long label never runs under its neighbour.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local Parts = require('ui.kit.parts')
local Hints = require('closet.equip.hints')

-- SB's WB_Common_IndicatorBtnDefault: its label, glyphs and clickable flag.
F.paths[Parts.CLASS.hint] = F.class('WB_Common_IndicatorBtnDefault', function(w)
    function w:SetText(t) self.text = t end
    function w:SetResourceAction(a) self.icon = a end
    function w:SetResourceAction2(a) self.icon2 = a end
    function w:SetButtonClickable(b) self.clickable = b end
end)
local PC = F.obj('PlayerController')

local function make()
    F.reset()
    local p = F.page({})
    local h = Hints.new({master = function() return p.master end, controller = function() return PC end})
    return h, p
end

return run('hints', {
    a_line_shows_once_and_goes = function()
        local h, p = make()
        h.show({{'Leave', 'Negative'}, {'Brightness', 'UI_LeftTrigger', 'UI_RightTrigger'}})
        local kids = p.root.children
        eq(#kids, 2)
        eq(kids[1].text, 'Leave') eq(kids[1].icon, 'Negative') eq(kids[1].icon2, 'None') eq(kids[1].clickable, false)
        eq(kids[2].icon, 'UI_LeftTrigger') eq(kids[2].icon2, 'UI_RightTrigger')
        eq(kids[1].slot.SetPosition_v.Y, Hints.Y)
        ok(kids[2].slot.SetPosition_v.X < kids[1].slot.SetPosition_v.X, 'right to left')
        h.show({{'Leave', 'Negative'}, {'Brightness', 'UI_LeftTrigger', 'UI_RightTrigger'}})
        eq(F.count('Create'), 2, 'the same line is not drawn again')
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(F.count('Create'), 3) eq(F.count('RemoveFromParent WB_Common_IndicatorBtnDefault'), 2)
        h.show(nil)
        eq(F.count('RemoveFromParent WB_Common_IndicatorBtnDefault'), 3) eq(h.shown(), nil)
        h.show({{'C  Camera', 'None'}}) h.stop()
        eq(F.count('RemoveFromParent WB_Common_IndicatorBtnDefault'), 4)
    end,
    a_long_label_keeps_its_neighbour_clear = function()
        local list = {{'C  Leave', 'None'}, {'Shift+I J K L  Pan/Height', 'None'}}
        local x = Hints.x(list)
        eq(x[1], Hints.RIGHT - 8 * Hints.COLUMN)
        eq(x[2], x[1] - Hints.GAP - 25 * Hints.COLUMN, 'the second ends a gap before the first starts')
        local y = Hints.x({{'カメラ', 'UI_LeftThumbstick'}})
        eq(y[1], Hints.RIGHT - Hints.GLYPH - 6 * Hints.COLUMN, 'a CJK character two columns')
    end,
    no_menu_draws_nothing = function()
        F.reset()
        local h = Hints.new({master = function() return nil end, controller = function() return PC end})
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(F.count('Create'), 0)
    end,
})
