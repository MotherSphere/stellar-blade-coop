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
    function w:IsHovered() return self.hover == true end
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
    -- The Colour & options hint is the mouse path to the Colour page: a hint with an id is clickable and hovered()
    -- names it under the mouse; a hint without one is never clickable and never named.
    a_hint_with_an_id_is_clickable = function()
        local h, p = make()
        eq(h.hovered(), nil, 'no line')
        h.show({{'C  Camera', 'None'}, {'Right arrow  Colour & options', 'None', id = 'colour'}})
        local kids = p.root.children
        eq(kids[1].clickable, false) eq(kids[2].clickable, true)
        eq(h.hovered(), nil, 'the mouse elsewhere')
        kids[1].hover = true eq(h.hovered(), nil, 'a hint without an id')
        kids[2].hover = true eq(h.hovered(), 'colour')
        h.show(nil) eq(h.hovered(), nil, 'gone with the line')
    end,
    a_long_label_keeps_its_neighbour_clear = function()
        local list = {{'C  Leave', 'None'}, {'Shift+I J K L  Pan/Height', 'None'}}
        local at = Hints.layout(list)
        eq(at[1].x, Hints.RIGHT - Hints.width(list[1]))
        eq(Hints.width(list[1]), Hints.PAD + 8 * Hints.COLUMN)
        eq(at[2].x, at[1].x - Hints.GAP - Hints.width(list[2]), 'the second ends a gap before the first starts')
        eq(at[1].y, Hints.Y) eq(at[2].y, Hints.Y)
        eq(Hints.width({'カメラ', 'UI_LeftThumbstick'}), Hints.PAD + Hints.GLYPH + 6 * Hints.COLUMN,
            'a CJK character two columns')
    end,
    -- The game check of 6b1fa8d: the camera line ran past the right edge ('Leave' cut off) and its words overlapped.
    -- Every camera line of every language (pad and keyboard, with the sort hint) fits between LEFT and RIGHT, in rows
    -- going up from Y above SB's bar, with no two hints of a row over each other. Fixed numbers: geometry reads 0 while
    -- paused.
    every_camera_line_fits_the_screen = function()
        ok(Hints.RIGHT <= 3840 - 150, 'a margin from the right edge of 3840 (1920 px at scale 0.5)')
        ok(Hints.COLUMN >= 30 and Hints.GLYPH >= 90, 'widths the game check showed: about twice the old estimate')
        local langs = {'ar', 'da', 'de', 'en', 'es-MX', 'es', 'fi', 'fr', 'it', 'ja', 'ko', 'nl', 'no', 'pl', 'pt-BR',
            'pt', 'ru', 'sv', 'th', 'tr', 'zh-Hans', 'zh-Hant'}
        for _, lang in ipairs(langs) do
            local h = require('ui.text.' .. lang).closet.equip.hints
            local sort = {h.sort:format('Custom'), 'UI_FaceButton_Top'}
            local pad = {{h.leave, 'Negative'}, {h.reset, 'UI_RightThumbstick'}, {h.light, 'UI_DPad_Right'},
                {h.bright_hold, 'UI_FaceButton_Left'}, {h.zoom, 'UI_LeftTrigger', 'UI_RightTrigger'},
                {h.pan, 'UI_RightThumbstick'}, sort}
            local keys = {{'C  ' .. h.leave, 'None'}, {'Backspace  ' .. h.reset, 'None'},
                {'Shift+U O  ' .. h.bright, 'None'}, {'V  ' .. h.light, 'None'}, {'Shift+I J K L  ' .. h.pan, 'None'},
                sort}
            for _, line in ipairs({pad, keys}) do
                local at = Hints.layout(line)
                local rows = {}
                for i, a in ipairs(at) do
                    local w = Hints.width(line[i])
                    ok(a.x >= Hints.LEFT and a.x + w <= Hints.RIGHT, lang .. ': ' .. line[i][1] .. ' at ' .. a.x)
                    ok(a.y <= Hints.Y and (Hints.Y - a.y) % Hints.ROW == 0, lang .. ': a row above SB\'s bar')
                    rows[a.y] = rows[a.y] or {}
                    for _, b in ipairs(rows[a.y]) do
                        ok(a.x + w + Hints.GAP <= b.x or b.x + b.w + Hints.GAP <= a.x, lang .. ': ' .. line[i][1])
                    end
                    rows[a.y][#rows[a.y] + 1] = {x = a.x, w = w}
                end
                local n = 0
                for _ in pairs(rows) do n = n + 1 end
                ok(n <= 3, lang .. ': ' .. n .. ' rows')
            end
        end
        -- Right to left, then the next row up from the right again.
        local wide = {}
        for i = 1, 8 do wide[i] = {string.rep('W', 20), 'None'} end
        local at = Hints.layout(wide)
        eq(at[1].y, Hints.Y) ok(at[#at].y < Hints.Y, 'a second row')
        local first
        for i, a in ipairs(at) do if a.y < Hints.Y and not first then first = i end end
        eq(at[first].x, Hints.RIGHT - Hints.width(wide[first]), 'the row up starts at the right')
    end,
    no_menu_draws_nothing = function()
        F.reset()
        local h = Hints.new({master = function() return nil end, controller = function() return PC end})
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(F.count('Create'), 0)
    end,
})
