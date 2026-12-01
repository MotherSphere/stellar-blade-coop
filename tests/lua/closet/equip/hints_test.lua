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
            local keys = {{h.leave, 'None', key = 'C'}, {h.reset, 'None', key = 'BackSpace', text = 'Backspace'},
                {'Shift+U O  ' .. h.bright, 'None'}, {h.light, 'None', key = 'V'}, {'Shift+I J K L  ' .. h.pan, 'None'},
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
    -- Schizo 1 Dec 2026: our keyboard hints drew a white dot and a letter ('C  Camera'); SB's own bar draws a square
    -- key icon (KeyIcon_KeyBoard_<key>). A hint with a key takes that texture on the Image SB's own hints draw their
    -- key icons on (read from SB's hints, never guessed). Game check of 8ed5d184 (dump): SB draws its key on icon_ps
    -- inside the shown SizeBox_1; icon_ps_3 holds a key texture too but its SizeBox_3 is collapsed. Only an Image
    -- whose boxes are all drawn counts. With the icon on it the label stands alone. One dump a Lua load names our
    -- hint's widgets and SB's 'View Stats' hint's.
    a_key_hint_draws_sbs_key_icon = function()
        F.reset()
        local p = F.page({})
        local KEY_C, KEY_ESC = F.obj('Texture2D_C'), F.obj('KeyIcon_KeyBoard_Escape')
        local KEY_R = F.obj('KeyIcon_KeyBoard_R')
        local function tree(w, res, hidden_res)
            local root = F.panel('Overlay')
            local box1, box3 = F.panel('SizeBox_1'), F.panel('SizeBox_3')
            box3.vis = 1 -- Collapsed, as SB's SizeBox_3.
            local img = F.panel('Image_ps')
            img.Brush = {ResourceObject = res or F.obj('btn_ps_00')}
            function img:SetBrushFromTexture(t) self.tex = t end
            local img3 = F.panel('Image_ps_3')
            img3.Brush = {ResourceObject = hidden_res}
            function img3:SetBrushFromTexture(t) self.tex = t end
            box1:AddChild(img) box3:AddChild(img3)
            root:AddChild(box1) root:AddChild(box3)
            w.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
            w.key_img, w.hidden_img = img, img3
        end
        local sb = F.panel('WB_Common_IndicatorBtnDefault')
        KEY_ESC.GetFullName = function() return 'Texture2D /Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_Escape' end
        KEY_R.GetFullName = function() return 'Texture2D /Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_R' end
        tree(sb, KEY_R, KEY_ESC)
        local made = F.paths[Parts.CLASS.hint].make
        F.paths[Parts.CLASS.hint].make = function() local w = made() tree(w, nil, KEY_ESC) return w end
        local asked = {}
        local logs = {}
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_hints = function() return {sb} end, log = function(m) logs[#logs + 1] = m end,
            key_texture = function(k) asked[#asked + 1] = k return k == 'C' and KEY_C or nil end})
        h.show({{'Camera', 'None', key = 'C'}, {'Reset', 'None', key = 'BackSpace', text = 'Backspace'}})
        local kids = p.root.children
        eq(kids[1].text, 'Camera', 'the icon shows the key') ok(kids[1].key_img.tex == KEY_C, 'on icon_ps')
        eq(kids[1].hidden_img.tex, nil, 'never on the collapsed box')
        local ours, sbs = 0, 0
        for _, l in ipairs(logs) do
            if l:find('^equip hints: ours ') then ours = ours + 1 end
            if l:find("^equip hints: SB's ") and l:find('KeyIcon_KeyBoard_R', 1, true) then sbs = sbs + 1 end
        end
        ok(ours >= 3, 'our hint dumped: ' .. ours) eq(sbs, 1, "SB's key Image dumped with its resource")
        eq(kids[2].text, 'Backspace  Reset', 'no texture: the text') eq(kids[2].key_img.tex, nil)
        same(asked, {'C', 'BackSpace'})
        eq(Hints.key_path('C'), '/Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_C.KeyIcon_KeyBoard_C')
        ok(Hints.width({'Camera', 'None', key = 'C'}) >= Hints.PAD + Hints.GLYPH + 6 * Hints.COLUMN, 'a glyph wide')
        ok(Hints.width({'Reset', 'None', key = 'BackSpace', text = 'Backspace'}) >= Hints.PAD + 16 * Hints.COLUMN,
            'its text fits when no icon comes')
        local before = #logs
        h.show({{'Leave', 'None', key = 'C'}})
        local again = 0
        for i = before + 1, #logs do if logs[i]:find('^equip hints: ours ') then again = again + 1 end end
        eq(again, 0, 'one dump a Lua load')
        -- No Image of SB's hints holds a key icon: every key stays text.
        F.reset()
        p = F.page({})
        sb.key_img.Brush.ResourceObject = F.obj('Other')
        sb.hidden_img.Brush.ResourceObject = F.obj('Other')
        h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_hints = function() return {sb} end, log = function() end,
            key_texture = function() return KEY_C end})
        h.show({{'Camera', 'None', key = 'C'}})
        eq(p.root.children[1].text, 'C  Camera')
        F.paths[Parts.CLASS.hint].make = made
    end,
    no_menu_draws_nothing = function()
        F.reset()
        local h = Hints.new({master = function() return nil end, controller = function() return PC end})
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(F.count('Create'), 0)
    end,
})
