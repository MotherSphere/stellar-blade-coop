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
    function w:GetDesiredSize() return {X = self.desired or 0, Y = 60} end
end)
local PC = F.obj('PlayerController')

local function make()
    F.reset()
    local p = F.page({})
    local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
        sb_bar = function() return 0 end})
    return h, p
end

-- The rows a line takes in reading order split at the fewest rows by hand (widths ws; the first row's room a, the
-- others' b): the layout must take no more.
local function fewest(ws, a, b)
    local rows, room, used = 1, a, false
    for _, w in ipairs(ws) do
        if used and room - w < 0 then rows, room, used = rows + 1, b, false end
        room, used = room - w - Hints.GAP, true
    end
    return rows
end
-- Every hint inside LEFT..RIGHT, rows from SB's row up, no two over each other, the same GAP between every two
-- neighbours of a row, SB's bar (width bar) left clear on its row.
local function check(at, ws, bar, what)
    local rows = {}
    for i, a in ipairs(at) do
        ok(a.x >= Hints.LEFT and a.x + ws[i] <= Hints.RIGHT, what .. ': ' .. a.label .. ' at ' .. a.x)
        if a.y == Hints.BAR_Y then
            ok(bar ~= nil, what .. ": SB's row only when SB's bar is measured")
            ok(a.x + ws[i] <= Hints.RIGHT - (bar > 0 and bar + Hints.GAP or 0), what .. ": SB's bar clear")
        else ok(a.y <= Hints.Y and (Hints.Y - a.y) % Hints.ROW == 0, what .. ': a row of ours') end
        local r = rows[a.y]
        if r then eq(r.x - (a.x + ws[i]), Hints.GAP, what .. ': the same gap before ' .. a.label) end
        rows[a.y] = {x = a.x}
    end
end

return run('hints', {
    -- Schizo 3 Dec 2026 ('I just want the button icons to reflect the PlayStation button symbols'): while SB reads a
    -- pad with no PlayStation glyphs (o.ps false) each pad hint keeps its label and actions and gets SB's own
    -- PlayStation texture on its glyph Images: its InputAction1 (SB's UI action), that action's Gamepad_ key
    -- (InputSettings), the key's Default_PS5_ row of UIKeyImageAssetTable. A second action is its UI_ action. A
    -- keyboard hint stays. With PlayStation glyphs (o.ps true) or a keyboard (o.ps nil) SB's glyph stays.
    pad_hints_draw_sbs_playstation_textures = function()
        F.reset()
        local p = F.page({})
        local XBOX = '/Game/Art/UI/Texture/Interaction/XBOX_Item/KeyIcon_XboxOne_'
        local function glyph(path)
            return F.obj('Texture2D', {GetFullName = function() return 'Texture2D ' .. path end})
        end
        local made = F.paths[Parts.CLASS.hint].make
        local sb_glyphs = XBOX -- The textures SB draws: a DualSense's are KeyIcon_DualSense_ ones.
        F.paths[Parts.CLASS.hint].make = function()
            local w = made()
            -- Tree names in the other order than the fields: the fields pick the Images (icon_ps, icon_ps_2).
            local root, img, img2 = F.panel('Overlay'), F.panel('Image_z'), F.panel('Image_a')
            for _, i in ipairs({img, img2}) do
                i.Brush = {ResourceObject = glyph(sb_glyphs .. 'Gamepad_FaceButton_Bottom')}
                function i:SetBrushFromTexture(t) self.tex = t end
                root:AddChild(i)
            end
            w.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
            w.glyph, w.glyph2 = img, img2
            w.icon_ps, w.icon_ps_2 = img, img2
            -- SB's SetResourceAction: the UI action it reads (probe 11), the second glyph's box only with an action.
            function w:SetResourceAction(a)
                self.icon = a
                self.InputAction1 = ({Positive = 'UI_FaceButton_Bottom', Negative = 'UI_FaceButton_Right'})[a] or a
            end
            function w:SetResourceAction2(a) self.icon2 = a; img2.vis = a == 'None' and 1 or 0 end
            return w
        end
        local KEYS = {UI_FaceButton_Bottom = 'Gamepad_FaceButton_Bottom', UI_FaceButton_Right = 'Gamepad_FaceButton_Right',
            UI_FaceButton_Top = 'Gamepad_FaceButton_Top', UI_LeftThumbstick = 'Gamepad_LeftThumbstick',
            UI_RightThumbstick = 'Gamepad_RightThumbstick'}
        local tex, loads, held = {}, {}, {}
        local ps, logs = false, {}
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, ps = function() return ps end,
            log = function(m) logs[#logs + 1] = m end, key_texture = function() return nil end,
            hold = function(t) held[#held + 1] = t end,
            pad_key = function(a) return KEYS[a] end,
            ps_path = function(k) return '/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_' .. k end,
            ps_texture = function(path)
                loads[#loads + 1] = path
                tex[path] = tex[path] or glyph(path)
                return tex[path]
            end})
        local DS = '/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_'
        local line = {{'Leave', 'Negative', 'UI_LeftThumbstick', id = 'leave'}, {'Apply', 'UI_FaceButton_Top'},
            {'Select', 'Positive'}, {'Pan', 'UI_LeftTrigger', 'UI_RightThumbstick'}, {'Camera', 'None', key = 'C'}}
        h.show(line)
        local k = p.root.children
        same({k[1].text, k[1].icon, k[1].icon2}, {'Leave', 'Negative', 'UI_LeftThumbstick'}, 'label and actions kept')
        ok(k[1].glyph.tex == tex[DS .. 'Gamepad_FaceButton_Right'], 'Negative: Circle')
        ok(k[1].glyph2.tex == tex[DS .. 'Gamepad_LeftThumbstick'], 'its second action: L3')
        ok(k[2].glyph.tex == tex[DS .. 'Gamepad_FaceButton_Top'], 'Triangle') eq(k[2].glyph2.tex, nil, 'one action')
        ok(k[3].glyph.tex == tex[DS .. 'Gamepad_FaceButton_Bottom'], 'Positive: Cross')
        eq(k[4].glyph.tex, nil, "no pad key read: SB's glyph stays")
        ok(k[4].glyph2.tex == tex[DS .. 'Gamepad_RightThumbstick'], 'its second action still drawn')
        eq(k[5].text, 'C  Camera', 'a keyboard hint stays') eq(k[5].glyph.tex, nil)
        eq(k[1].clickable, true, 'Leave still clicks')
        local n = #loads
        eq(n, 5, 'each action loaded once') eq(#held, 5, 'each texture held')
        local said, none = 0, 0
        for _, l in ipairs(logs) do
            if l:find("get SB's PlayStation textures", 1, true) then said = said + 1 end
            if l:find('no PlayStation glyph for UI_LeftTrigger', 1, true) then none = none + 1 end
        end
        eq(said, 1, 'one line') eq(none, 1, 'the miss said once')
        h.show({{'Apply', 'UI_FaceButton_Top'}})
        eq(#loads, n, 'a texture found again is not loaded again')
        -- A miss is not asked again at each new line of the same pause menu, only in a new one.
        KEYS.UI_LeftTrigger = 'Gamepad_LeftTrigger'
        h.show({{'Pan', 'UI_LeftTrigger', 'UI_RightThumbstick'}})
        eq(p.root.children[1].glyph.tex, nil, 'the same menu: the miss kept') eq(#loads, n, 'nothing read')
        h.show({{'Pan', 'UI_LeftTrigger'}, {'Apply', 'UI_FaceButton_Top'}})
        eq(#loads, n, 'another line: nothing read')
        none = 0
        for _, l in ipairs(logs) do if l:find('no PlayStation glyph for UI_LeftTrigger', 1, true) then
            none = none + 1 end end
        eq(none, 1, 'the miss still said once')
        local old = p
        p = F.page({})
        h.show({{'Pan', 'UI_LeftTrigger', 'UI_RightThumbstick'}})
        ok(p.root.children[1].glyph.tex == tex[DS .. 'Gamepad_LeftTrigger'], 'a new pause menu asks again')
        p = old
        ps, sb_glyphs = true, DS; h.show(line)
        k = p.root.children
        eq(k[1].icon, 'Negative') eq(k[1].glyph.tex, nil, "a DualSense: SB's own glyph")
        ps = nil; h.show({{'Sort: Name', 'UI_FaceButton_Top'}})
        eq(p.root.children[1].glyph.tex, nil, "a keyboard: SB's key glyph") eq(p.root.children[1].text, 'Sort: Name')
        eq(Hints.asset_path("Texture2D'/Game/A/B.B'"), '/Game/A/B.B') eq(Hints.asset_path('None'), nil)
        F.paths[Parts.CLASS.hint].make = made
    end,
    -- Schizo 3 Dec 2026 ('the glyph for make preview isn't showing up properly', a DualSense screenshot): SB's hint
    -- has no glyph of its own for UI_SpecialLeft (Make preview, Save preset) and draws its blank white dot. The
    -- DualSense touchpad sends Gamepad_Special_Left (Ghidra, build 26123051: ScePad slot table FUN_1412e9f00); its
    -- Default_PS5_ row names KeyIcon_DualSense_Gamepad_Special_Left, the touchpad. Its icon_ps then gets that
    -- texture on every pad, a DualSense included. A glyph SB drew itself on a DualSense stays SB's.
    the_touchpad_glyph_replaces_sbs_blank_dot = function()
        F.reset()
        local p = F.page({})
        local DS = '/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_'
        local function glyph(path)
            return F.obj('Texture2D', {GetFullName = function() return 'Texture2D ' .. path end})
        end
        local made = F.paths[Parts.CLASS.hint].make
        F.paths[Parts.CLASS.hint].make = function()
            local w = made()
            local root, img = F.panel('Overlay'), F.panel('Image_ps')
            function img:SetBrushFromTexture(t) self.tex = t end
            root:AddChild(img)
            w.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
            w.glyph, w.icon_ps = img, img
            -- SB's own glyph for an action it knows; its white dot for UI_SpecialLeft. The dot is an Interaction
            -- texture that is no DualSense glyph (the game run of 4 Dec 2026 skipped it as a glyph). Its name here
            -- is made up: the test needs only that it is no KeyIcon_DualSense_ texture.
            function w:SetResourceAction(a)
                self.icon = a
                self.InputAction1 = ({Positive = 'UI_FaceButton_Bottom'})[a] or a
                img.Brush = {ResourceObject = glyph(a ~= 'UI_SpecialLeft' and DS .. 'Gamepad_FaceButton_Bottom'
                    or '/Game/Art/UI/Texture/Interaction/Blank_Dot')}
            end
            return w
        end
        local KEYS = {UI_FaceButton_Bottom = 'Gamepad_FaceButton_Bottom', UI_SpecialLeft = 'Gamepad_Special_Left'}
        local tex = {}
        local function drawn(img, key) return img.tex ~= nil and img.tex == tex[DS .. key] end
        local ps = true
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, ps = function() return ps end, key_texture = function() return nil end,
            hold = function() end, pad_key = function(a) return KEYS[a] end,
            ps_path = function(k) return DS .. k end,
            ps_texture = function(path) tex[path] = tex[path] or glyph(path); return tex[path] end})
        local line = {{'Make preview', 'UI_SpecialLeft', id = 'preview'}, {'Equip', 'Positive'}}
        h.show(line)
        local k = p.root.children
        ok(drawn(k[1].glyph, 'Gamepad_Special_Left'), 'a DualSense: the touchpad on the blank dot')
        eq(k[2].glyph.tex, nil, "a DualSense: SB's own Cross stays")
        ps = false; h.show(line)
        k = p.root.children
        ok(drawn(k[1].glyph, 'Gamepad_Special_Left'), 'any other pad: the touchpad on the blank dot')
        ok(drawn(k[2].glyph, 'Gamepad_FaceButton_Bottom'), 'any other pad: Cross')
        F.paths[Parts.CLASS.hint].make = made
    end,
    -- The readers over the game's objects (probe 11, 3 Dec 2026): a UI action's first Gamepad_ key in InputSettings'
    -- ActionMappings (the keyboard's before it skipped), the AssetPath of SB's Default_PS5_<key> row.
    the_readers_take_the_pad_key_and_the_ps5_row = function()
        local find = StaticFindObject
        local mappings = {
            {ActionName = 'UI_FaceButton_Bottom', Key = {KeyName = 'SpaceBar'}},
            {ActionName = 'UI_FaceButton_Bottom', Key = {KeyName = 'Gamepad_FaceButton_Bottom'}},
            {ActionName = 'UI_FaceButton_Bottom', Key = {KeyName = 'Gamepad_Special_Left'}},
            {ActionName = 'UI_SpecialLeft', Key = {KeyName = 'Gamepad_Special_Left'}}}
        local rows = {Default_PS5_Gamepad_FaceButton_Bottom = {AssetPath =
            "Texture2D'/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_Gamepad_FaceButton_Bottom.KeyIcon_DualSense_Gamepad_FaceButton_Bottom'"}}
        table.insert(mappings, 1, {ActionName = 'UI_Broken', Key = {}})
        local asked, up = {}, false
        StaticFindObject = function(p)
            asked[#asked + 1] = p
            if p == Hints.INPUT then return up and F.obj('InputSettings', {ActionMappings = mappings}) or nil end
            if p == Hints.KEY_IMAGES then
                return F.obj('UIKeyImageAssetTable', {FindRow = function(_, k) return rows[k] end})
            end
        end
        local good, why = pcall(function()
            eq(Hints.pad_key('UI_FaceButton_Bottom'), nil, 'no InputSettings yet')
            up = true
            eq(Hints.pad_key('UI_FaceButton_Bottom'), 'Gamepad_FaceButton_Bottom', 'read again once it is there')
            eq(Hints.pad_key('UI_SpecialLeft'), 'Gamepad_Special_Left')
            eq(Hints.pad_key('UI_Nothing'), nil)
            local n = 0
            for _, p in ipairs(asked) do if p == Hints.INPUT then n = n + 1 end end
            eq(n, 2, 'InputSettings read until found, then kept')
            eq(Hints.ps_path('Gamepad_FaceButton_Bottom'), '/Game/Art/UI/Texture/Interaction/DualSense/'
                .. 'KeyIcon_DualSense_Gamepad_FaceButton_Bottom.KeyIcon_DualSense_Gamepad_FaceButton_Bottom')
            eq(Hints.ps_path('Gamepad_DPad_Up'), nil, 'no row')
            n = 0
            for _, p in ipairs(asked) do if p == Hints.KEY_IMAGES then n = n + 1 end end
            eq(n, 1, 'the table found once, then kept')
        end)
        StaticFindObject = find
        if not good then error(why, 0) end
    end,
    -- A table that is neither in memory nor loads is asked once a Lua load: no walk and no load at each later glyph.
    a_table_that_does_not_load_is_asked_once = function()
        local find, load = StaticFindObject, LoadAsset
        package.loaded['closet.equip.hints'] = nil
        local H = require('closet.equip.hints')
        local walks, loads = 0, 0
        StaticFindObject = function(p) if p == H.KEY_IMAGES then walks = walks + 1 end end
        LoadAsset = function() loads = loads + 1 end
        local good, why = pcall(function()
            eq(H.ps_path('Gamepad_FaceButton_Bottom'), nil) eq(H.ps_path('Gamepad_FaceButton_Right'), nil)
            eq(walks, 2, 'looked for before and after its one load') eq(loads, 1, 'one load')
        end)
        StaticFindObject, LoadAsset = find, load
        package.loaded['closet.equip.hints'] = Hints
        if not good then error(why, 0) end
    end,
    -- SB's bar is read by name from the menu (its WB_Common_Indicator, as SB reads it), with no walk.
    sbs_bar_is_read_by_name = function()
        F.reset()
        local p = F.page({})
        local walks, logs = 0, {}
        local bar = F.widget('WB_Common_Indicator', 4)
        function bar:GetDesiredSize() return {X = 500, Y = 60} end
        p.master.WB_Common_Indicator = bar
        local find = FindAllOf
        FindAllOf = function() walks = walks + 1; return {} end
        local good, why = pcall(function()
            local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
                log = function(m) logs[#logs + 1] = m end})
            h.show({{'Select', 'Positive'}})
            eq(walks, 0, 'no walk')
            local said = false
            for _, l in ipairs(logs) do said = said or l:find("SB's bar", 1, true) ~= nil end
            ok(said, 'its width read')
        end)
        FindAllOf = find
        if not good then error(why, 0) end
    end,
    -- On a pad with no PlayStation glyphs a quiet line makes no string a frame (the page's frame laps make none).
    a_quiet_pad_line_makes_no_garbage = function()
        F.reset()
        local p = F.page({})
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, ps = function() return false end, log = function() end,
            pad_key = function() return nil end})
        local line = {{'Select', 'Positive'}}
        h.show(line, true)
        for _, w in ipairs(p.root.children) do w.desired = 100 end
        for _ = 1, 3 do h.show(line, true) end
        collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 200 do h.show(line, true) end
        local grew = (collectgarbage('count') - before) * 1024
        collectgarbage('restart')
        eq(grew, 0, 'bytes over 200 quiet frames')
    end,
    a_line_shows_once_and_goes = function()
        local h, p = make()
        h.show({{'Leave', 'Negative'}, {'Brightness', 'UI_LeftTrigger', 'UI_RightTrigger'}})
        local kids = p.root.children
        eq(#kids, 2)
        eq(kids[1].text, 'Leave') eq(kids[1].icon, 'Negative') eq(kids[1].icon2, 'None') eq(kids[1].clickable, false)
        eq(kids[2].icon, 'UI_LeftTrigger') eq(kids[2].icon2, 'UI_RightTrigger')
        eq(kids[1].slot.SetPosition_v.Y, Hints.BAR_Y, "SB's bar hidden: our line on its row")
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
    -- Schizo 1 Dec 2026: our hints and SB's bar take at most two rows with the same gap between every two hints;
    -- the Head page showed three. The busiest lines of every language (the Head page with SB's bar hidden there, SB's
    -- Nano Suit list beside SB's bar, the salon, the camera mode; pad and keyboard) by the estimate: inside LEFT..RIGHT,
    -- no two over each other, equal gaps, rows from SB's row up and never more than the fewest a split in reading
    -- order needs. The Head page of English fits two rows.
    the_busiest_lines_take_the_fewest_rows = function()
        ok(Hints.RIGHT <= 3840 - 150, 'a margin from the right edge of 3840 (1920 px at scale 0.5)')
        ok(Hints.COLUMN >= 30 and Hints.GLYPH >= 90, 'widths the game check showed: about twice the old estimate')
        local width = function(h) return Hints.width(h, h.key ~= nil) end
        local langs = {'ar', 'da', 'de', 'en', 'es-MX', 'es', 'fi', 'fr', 'it', 'ja', 'ko', 'nl', 'no', 'pl', 'pt-BR',
            'pt', 'ru', 'sv', 'th', 'tr', 'zh-Hans', 'zh-Hant'}
        for _, lang in ipairs(langs) do
            local T = require('ui.text.' .. lang).closet.equip
            local h = T.hints
            ok(h.colour_short and h.colour_short ~= '', lang .. ': the short Colour & options label')
            local sb, custom = h.sort:format(T.sorts.sb), h.sort:format(T.sorts.custom)
            -- SB's list hints (Favorite, Equip, View Stats, Back: page_test's SB hint bar) as SB's bar by the estimate.
            local bar = 0
            for _, l in ipairs({'Favorite', 'Equip', 'View Stats', 'Back'}) do
                bar = bar + Hints.width({l, 'X'}) + Hints.GAP
            end
            local lines = {
                head_pad = {0, {sb, 'UI_FaceButton_Top', id = 'region_sort'}, {h.camera, 'UI_LeftThumbstick'},
                    {h.colour, 'UI_DPad_Right', short = h.colour_short}, {h.fav, 'UI_RightThumbstick'},
                    {h.preview, 'UI_SpecialLeft'}},
                head_keys = {0, {sb, 'UI_FaceButton_Top'}, {h.camera, 'None', key = 'C'},
                    {h.colour, 'None', key = 'Right', text = 'Right arrow', short = h.colour_short},
                    {h.fav, 'None', key = 'G'}, {h.preview, 'None', key = 'P'}},
                list_pad = {bar, {custom, 'UI_FaceButton_Top'}, {h.camera, 'UI_LeftThumbstick'},
                    {h.save_preset, 'UI_SpecialLeft'}, {h.colour, 'UI_DPad_Right', short = h.colour_short},
                    {h.preview, 'UI_SpecialLeft'}},
                salon_keys = {bar, {h.colour, 'None', key = 'F', short = h.colour_short},
                    {h.preview, 'None', key = 'P'}},
                camera_pad = {0, {custom, 'UI_FaceButton_Top'}, {h.bright_hold, 'UI_FaceButton_Left', short = h.bright},
                    {h.light, 'UI_DPad_Right'}, {h.rotate .. '/' .. h.zoom, 'UI_RightThumbstick'},
                    {h.move, 'UI_FaceButton_Left', 'UI_RightThumbstick'},
                    {h.pan, 'UI_LeftTrigger', 'UI_RightThumbstick'},
                    {h.reset, 'UI_RightThumbstick'}, {h.leave, 'Negative', 'UI_LeftThumbstick'}},
                camera_keys = {0, {custom, 'UI_FaceButton_Top'}, {'Shift+I J K L  ' .. h.pan, 'None'},
                    {'Shift+U O  ' .. h.bright, 'None'}, {'Left Right PgUp PgDn  ' .. h.move, 'None'},
                    {h.light, 'None', key = 'V'}, {h.reset, 'None', key = 'BackSpace', text = 'Backspace'},
                    {h.leave, 'None', key = 'C'}},
            }
            for name, l in pairs(lines) do
                local line = {}
                for i = #l, 2, -1 do line[#line + 1] = l[i] end -- Reading order to right to left.
                local at = Hints.layout(line, {width = width, bar = l[1]})
                local ws = {}
                for i, a in ipairs(at) do ws[i] = width(setmetatable({a.label}, {__index = line[i]})) end
                check(at, ws, l[1], lang .. ' ' .. name)
                local room = Hints.RIGHT - Hints.LEFT
                local first = room - (l[1] > 0 and l[1] + Hints.GAP or 0)
                local need = math.min(fewest(ws, first, room), 1 + fewest(ws, room, room))
                ok(at.rows <= need, lang .. ' ' .. name .. ': ' .. at.rows .. ' rows, ' .. need .. ' do')
                -- The camera mode hides SB's bar (closet/equip/page.lua); English takes two rows at the widths
                -- the game check of 635127f9 measured (0.71 to 0.77 of the estimate for words, to 0.86 for a key).
                if lang == 'en' and name:find('^camera') then
                    local real = function(x) return width(x) * (x.key and 0.86 or 0.77) end
                    local at2 = Hints.layout(line, {width = real, bar = 0})
                    eq(at2.rows, 2, name .. ': two rows') eq(at2.over, false, name)
                end
                -- Review of 3e1797be: the pad's camera line (closet/equip/page.lua pace.camera_items) took three rows in
                -- fi, pl and ru (pt and pt-BR with the Sort hint) at those widths. Two rows in every language, with and
                -- without the Sort hint (a region page has none). de, fr and nl took three with it before 3e1797be.
                if name == 'camera_pad' then
                    for _, f in ipairs({0.71, 0.77}) do
                        local real = function(x) return width(x) * (x.key and 0.86 or f) end
                        for _, sort in ipairs({true, false}) do
                            local l2 = sort and line or {table.unpack(line, 1, #line - 1)} -- The Sort hint is last.
                            local at2 = Hints.layout(l2, {width = real, bar = 0})
                            local most = (sort and (lang == 'de' or lang == 'fr' or lang == 'nl')) and 3 or 2
                            ok(at2.rows <= most, lang .. ' camera_pad x' .. f .. (sort and ' with' or ' without') ..
                                ' the Sort hint: ' .. at2.rows .. ' rows, at most ' .. most)
                        end
                    end
                end
                if lang == 'en' and name:find('^head') then
                    eq(at.rows, 2, 'the Head page: two rows') eq(at.over, false)
                    eq(at[1].y, Hints.BAR_Y, "SB's bar hidden on a region page: its row ours")
                end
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
    -- By numbers: SB's row left of SB's measured bar first, then the row above; nil (SB's bar shown, not
    -- measured): its row is never ours. The short label only when the full labels do not fit two rows.
    two_rows_with_sbs_bar = function()
        local W = {a = 400, b = 500, c = 600, d = 300, C = 200}
        local width = function(h) return W[h[1]] end
        local line = {{'a', 'X'}, {'b', 'X'}, {'c', 'X', short = 'C'}}
        local at = Hints.layout(line, {width = width, bar = 900})
        eq(at[1].y, Hints.BAR_Y) eq(at[1].x, Hints.RIGHT - 900 - Hints.GAP - 400)
        eq(at[2].y, Hints.Y, 'b passes LEFT on SB\'s row: the row above') eq(at[2].x, Hints.RIGHT - 500)
        eq(at[3].y, Hints.Y) eq(at[3].x, at[2].x - Hints.GAP - 600) eq(at[3].label, 'c', 'fits: the full label')
        eq(at.rows, 2) eq(at.over, false)
        line[4] = {'d', 'X'} line[5] = {'d', 'X'}
        at = Hints.layout(line, {width = width, bar = 900})
        eq(at[3].label, 'C', 'Customize when the full labels need a third row') eq(at.over, false)
        at = Hints.layout({{'a', 'X'}}, {width = width, bar = nil})
        eq(at[1].y, Hints.Y, "SB's bar not measured: its row not ours")
        at = Hints.layout({{'a', 'X'}}, {width = width, bar = 0})
        eq(at[1].y, Hints.BAR_Y) eq(at[1].x, Hints.RIGHT - 400, "SB's bar hidden: its row from the right")
        W.e = 1800
        at = Hints.layout({{'e', 'X'}, {'a', 'X'}}, {width = width, bar = 0})
        eq(at[1].x, Hints.LEFT, 'wider than the room: at LEFT') eq(at[2].y, Hints.Y)
    end,
    -- A result message ('<preset> saved', 'Preview picture saved for X.') takes its hint's place: the line is laid out
    -- with the hint's own label (base), the message runs left over its row's hints there, which are hidden for its
    -- 2 s. No row more.
    a_message_takes_its_hints_place = function()
        local W = {Preview = 300, Colour = 400, Camera = 400, Sort = 300, ['Preview picture saved for X.'] = 900}
        local width = function(h) return W[h[1]] end
        local line = {{'Preview', 'X'}, {'Colour', 'X'}, {'Camera', 'X'}, {'Sort', 'X'}}
        local before = Hints.layout(line, {width = width, bar = 0})
        line[1] = {'Preview picture saved for X.', 'X', base = 'Preview'}
        local at = Hints.layout(line, {width = width, bar = 0})
        eq(at.rows, before.rows, 'no row more')
        eq(at[1].x + at[1].w, before[1].x + before[1].w, 'its right end kept') eq(at[1].w, 900)
        eq(at[2].hide, true, 'Colour under it: hidden') eq(at[3].hide, true, 'Camera under it: hidden')
        eq(at[4].hide, nil, 'Sort clear of it') eq(at[4].x, before[4].x, 'the others keep their places')
        -- Review of 5f901693: Make preview is the last hint of the Head page line (leftmost). Its message is wider than
        -- the room left of it: placed at LEFT, it runs right over the earlier hints of its row. Every hint of its row
        -- it meets is hidden; no shown hint overlaps it.
        W['Preview picture saved for X.'] = 1200
        local last = {{'Sort', 'X'}, {'Camera', 'X'}, {'Colour', 'X'}, {'Preview', 'X'}}
        before = Hints.layout(last, {width = width, bar = 0})
        last[4] = {'Preview picture saved for X.', 'X', base = 'Preview'}
        at = Hints.layout(last, {width = width, bar = 0})
        local m = at[4]
        eq(m.x, Hints.LEFT, 'wider than the room left of it: at LEFT') eq(m.w, 1200)
        for i = 1, 3 do
            local b = at[i]
            ok(b.hide or b.k ~= m.k or b.x >= m.x + m.w + Hints.GAP or b.x + b.w + Hints.GAP <= m.x,
                b.label .. ' shown under the message')
        end
        eq(at[2].hide, true, 'Camera under it: hidden') eq(at[3].hide, true, 'Colour under it: hidden')
        eq(at[1].hide, nil, 'Sort clear of it') eq(at[1].x, before[1].x)
        -- Drawn: a hidden hint is not made, the message is.
        local h, p = make()
        h.show({{string.rep('Saved ', 6), 'X', base = 'Make'}, {'Colour', 'X'}})
        eq(#p.root.children, 1, 'Colour under the message: not drawn')
        eq(p.root.children[1].text, string.rep('Saved ', 6))
    end,
    -- The widths drawn: each hint's GetDesiredSize a frame after its Create (0 before); the line is laid out again
    -- with them, the same gap between every two.
    measured_widths_lay_out_the_line = function()
        local logs = {}
        F.reset()
        local p = F.page({})
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, log = function(m) logs[#logs + 1] = m end})
        local line = {{'Leave', 'Negative'}, {'Brightness', 'UI_LeftTrigger', 'UI_RightTrigger'}}
        h.show(line)
        local kids = p.root.children
        eq(kids[1].slot.SetPosition_v.X, Hints.RIGHT - Hints.width(line[1]), 'the estimate first')
        kids[1].desired, kids[2].desired = 150, 330
        h.show(line)
        kids = p.root.children
        eq(F.count('Create'), 4, 'laid out again with the measured widths')
        eq(kids[#kids - 1].slot.SetPosition_v.X, Hints.RIGHT - 150)
        eq(kids[#kids].slot.SetPosition_v.X, Hints.RIGHT - 150 - Hints.GAP - 330, 'the same gap')
        h.show(line)
        eq(F.count('Create'), 4, 'measured once: not drawn again')
        local said = 0
        for _, l in ipairs(logs) do if l:find('measured 150 wide', 1, true) then said = said + 1 end end
        eq(said, 1, 'each width said once')
        -- SB's bar shown and measured: our line left of it on its row.
        F.reset()
        p = F.page({})
        h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 600 end})
        h.show({{'Leave', 'Negative'}})
        eq(p.root.children[1].slot.SetPosition_v.Y, Hints.BAR_Y)
        eq(p.root.children[1].slot.SetPosition_v.X, Hints.RIGHT - 600 - Hints.GAP - Hints.width({'Leave', 'Negative'}))
    end,
    -- A line drawn, placed and measured is not read again (no width, no SB bar, no layout) for QUIET s
    -- while the list and the pause menu stay; then it is checked again. A new list is drawn at once.
    a_quiet_line_reads_nothing = function()
        F.reset()
        local p = F.page({})
        local now, bars = 0, 0
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() bars = bars + 1; return 0 end, clock = function() return now end})
        local line = {{'Leave', 'Negative'}}
        h.show(line)
        p.root.children[1].desired = 150
        h.show(line) -- measured and laid out again
        h.show(line) -- all measured: quiet from now
        local seen = bars
        for _ = 1, 5 do h.show(line) end
        eq(bars, seen, "no SB bar read while quiet")
        now = now + Hints.QUIET
        h.show(line)
        eq(bars, seen + 1, 'read again after QUIET s')
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(p.root.children[#p.root.children].text, 'Camera', 'a new list at once')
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
        require('closet.debug').on = true -- coop closet debug: the hint tree dump.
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
        -- SB's hint draws a white dot on that Image for the action 'None': a hint drawn as words collapses its
        -- box; a key icon or a pad glyph keeps it.
        eq(kids[2].key_img.parent.vis, 1, 'the key as text: no dot') ok(kids[1].key_img.parent.vis ~= 1, 'the icon box shown')
        same(asked, {'C', 'BackSpace'})
        eq(Hints.key_path('C'), '/Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_C.KeyIcon_KeyBoard_C')
        ok(Hints.width({'Camera', 'None', key = 'C'}) >= Hints.PAD + Hints.GLYPH + 6 * Hints.COLUMN, 'a glyph wide')
        ok(Hints.width({'Reset', 'None', key = 'BackSpace', text = 'Backspace'}) >= Hints.PAD + 16 * Hints.COLUMN,
            'its text fits when no icon comes')
        h.show({{'Shift+U O  Brightness', 'None'}, {'Pan', 'UI_RightThumbstick'}})
        kids = p.root.children
        eq(kids[#kids - 1].key_img.parent.vis, 1, 'words alone: no dot') ok(kids[#kids].key_img.parent.vis ~= 1, 'a glyph')
        local before = #logs
        h.show({{'Leave', 'None', key = 'C'}})
        local again = 0
        for i = before + 1, #logs do if logs[i]:find('^equip hints: ours ') then again = again + 1 end end
        eq(again, 0, 'one dump a Lua load')
        require('closet.debug').on = false
        -- Game check of 0a043523, crash in Slate's brush paint on a freed ResourceObject: the collector freed key C's
        -- texture once no hint of ours drew it. The next hint with C finds it again and never puts the freed one on
        -- a brush.
        local old = KEY_C
        F.free(old)
        KEY_C = F.obj('Texture2D_C')
        local n = #asked
        h.show({{'Camera', 'None', key = 'C'}})
        eq(asked[n + 1], 'C', 'the freed key icon found again')
        ok(p.root.children[1].key_img.tex == KEY_C, 'the live texture on the brush')
        local said = false
        for _, l in ipairs(logs) do said = said or l:find('key icon C was freed', 1, true) ~= nil end
        ok(said, 'one line says the key icon was found again')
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
    -- Measured in game (hints 66 ms at the first show, about 55 of it one LoadAsset of key C): the key icons are
    -- looked up one a call off the menu and held, so the first show asks none; SB's hints read once with no key Image.
    key_icons_are_preloaded_one_a_call_and_held = function()
        F.reset()
        local p = F.page({})
        local asked, held, walks, logs = {}, {}, 0, {}
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_hints = function() walks = walks + 1; return {F.panel('WB_Common_IndicatorBtnDefault')} end,
            log = function(m) logs[#logs + 1] = m end,
            hold = function(t) held[#held + 1] = t end, clock = function() return 0 end,
            key_texture = function(k) asked[#asked + 1] = k; return k ~= 'N' and F.obj('Texture2D_' .. k) or nil end})
        local calls = 0
        while h.preload_next() do
            calls = calls + 1
            eq(#asked, calls, 'one key a call')
        end
        eq(#asked, #Hints.KEYS, 'every key') eq(#held, #Hints.KEYS - 1, 'each texture found held')
        eq(logs[#logs], ('equip hints: key icons preloaded: %d of %d in 0 ms, one a frame'):format(#Hints.KEYS - 1,
            #Hints.KEYS))
        eq(h.preload_next(), false, 'done')
        h.show({{'Camera', 'None', key = 'C'}, {'Save', 'None', key = 'N'}})
        eq(#asked, #Hints.KEYS, 'the first show asks no key icon')
        local w = walks
        h.show({{'Leave', 'None', key = 'C'}})
        eq(walks, w, "SB's hints with no key Image: not walked again")
    end,
    -- Review of 083f44eb: with a find (closet/wiring.lua's soft path after the async load) each key goes through it
    -- alone, its texture held with the find given; a key it does not give is left for the first show, which looks it
    -- up as before.
    key_icons_preloaded_through_a_find_leave_a_miss_to_the_first_show = function()
        F.reset()
        local p = F.page({})
        local asked, found, held, logs = {}, {}, {}, {}
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_hints = function() return {F.panel('WB_Common_IndicatorBtnDefault')} end,
            log = function(m) logs[#logs + 1] = m end, clock = function() return 0 end,
            hold = function(t, find) held[#held + 1] = {t, find} end,
            key_texture = function(k) asked[#asked + 1] = k; return F.obj('Texture2D_' .. k) end})
        local function find(path)
            found[#found + 1] = path
            if not path:find('KeyIcon_KeyBoard_N', 1, true) then return F.obj('Texture2D_' .. path) end
        end
        while h.preload_next(find) do end
        eq(#found, #Hints.KEYS, 'each key through the find') eq(#asked, 0, 'no lookup of its own')
        eq(#held, #Hints.KEYS - 1, 'each found held') ok(held[1][2] == find, 'held with the find given')
        eq(logs[#logs], ('equip hints: key icons preloaded: %d of %d in 0 ms, one a frame, found by their soft path '
            .. 'after an async load in a world'):format(#Hints.KEYS - 1, #Hints.KEYS))
        h.show({{'Camera', 'None', key = 'C'}, {'Save', 'None', key = 'N'}})
        same(asked, {'N'}, 'the miss looked up at the first show, the others held')
    end,
    -- (per-frame garbage): the same line shown again builds no signature string; a changed one is drawn.
    the_same_line_again_builds_no_string = function()
        local h, p = make()
        local line = {{'Leave', 'Negative', id = 'leave'}, {'Pan', 'UI_RightThumbstick'}}
        h.show(line)
        for _, w in ipairs(p.root.children) do w.desired = 120 end
        h.show(line) -- Measured: laid out again.
        for _, w in ipairs(p.root.children) do w.desired = 120 end
        h.show(line) h.show(line) -- Placed and measured: quiet.
        local n = #p.root.children
        collectgarbage('collect')
        collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 200 do h.show(line) end
        local kb = collectgarbage('count') - before
        collectgarbage('restart')
        ok(kb < 10, ('200 shows of the same line allocated %.1f KB'):format(kb))
        eq(#p.root.children, n, 'not drawn again')
        h.show({{'Leave', 'Negative', id = 'leave'}, {'Zoom', 'UI_RightThumbstick'}})
        eq(p.root.children[#p.root.children].text, 'Zoom', 'a changed label: drawn again')
    end,
    -- Measured in game (hints 0.2 KB a pass idle): after each QUIET s the same line on the same menu over the same
    -- SB bar with its hints alive rests again with no layout and no measure; a new bar width lays out again; after a
    -- stop the line is drawn again.
    a_quiet_line_rests_with_no_layout = function()
        F.reset()
        local p = F.page({})
        local now, bar = 0, 0
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return bar end, clock = function() return now end})
        local line = {{'Leave', 'Negative', id = 'leave'}, {'Pan', 'UI_RightThumbstick'}}
        h.show(line)
        for _, w in ipairs(p.root.children) do w.desired = 120 end
        h.show(line) h.show(line)
        local layout, laid = Hints.layout, 0
        Hints.layout = function(...) laid = laid + 1; return layout(...) end
        local good, why = pcall(function()
            local sizes = 0
            for _, w in ipairs(p.root.children) do
                local f = w.GetDesiredSize
                w.GetDesiredSize = function(...) sizes = sizes + 1; return f(...) end
            end
            for _ = 1, 20 do now = now + Hints.QUIET; h.show(line) end
            eq(laid, 0, 'no layout') eq(sizes, 0, 'no measure')
            bar = 900
            now = now + Hints.QUIET; h.show(line)
            eq(laid, 1, "SB's bar changed: laid out again")
            h.stop()
            local n = F.count('Create')
            now = now + Hints.QUIET; h.show(line)
            eq(F.count('Create'), n + 2, 'after a stop: drawn again')
        end)
        Hints.layout = layout
        ok(good, why)
    end,
    -- Measured in game (hints 0.3 KB a pass idle on the top screen): a still show (no input) checks a quiet line
    -- once a Hints.STILL s; a show with input checks it within Hints.QUIET s again.
    a_still_quiet_line_is_checked_once_a_still = function()
        F.reset()
        local p = F.page({})
        local now, bars = 0, 0
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() bars = bars + 1; return 0 end, clock = function() return now end, log = function() end})
        local line = {{'Leave', 'Negative', id = 'leave'}, {'Pan', 'UI_RightThumbstick'}}
        h.show(line)
        for _, w in ipairs(p.root.children) do w.desired = 120 end
        h.show(line) h.show(line)
        bars = 0
        for _ = 1, 300 do now = now + 0.01; h.show(line, true) end -- 3 s still.
        ok(bars <= math.ceil(3 / Hints.STILL) + 1, bars .. ' checks in 3 s still')
        h.show(line, true)
        bars = 0
        now = now + Hints.QUIET
        h.show(line, false)
        eq(bars, 1, 'input: checked within Hints.QUIET s')
    end,
    -- Measured in game (hints 0.2 KB a pass idle): the quiet line's hints are checked by address at each QUIET s,
    -- their full names once a Hints.NAMED s; a hint freed is still seen at once.
    a_quiet_line_reads_full_names_once_a_named = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local logs = {}
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, clock = function() return now end,
            log = function(m) logs[#logs + 1] = m end})
        local line = {{'Leave', 'Negative', id = 'leave'}, {'Pan', 'UI_RightThumbstick'}}
        h.show(line)
        for _, w in ipairs(p.root.children) do w.desired = 120 end
        h.show(line) h.show(line)
        local fulls = 0
        for _, w in ipairs(p.root.children) do
            local f = w.GetFullName
            w.GetFullName = function(...) fulls = fulls + 1; return f(...) end
        end
        local secs = 4
        for _ = 1, secs / Hints.QUIET do now = now + Hints.QUIET; h.show(line) end
        local n = #p.root.children
        ok(fulls <= n * (secs / Hints.NAMED + 1), fulls .. ' full names of ' .. n .. ' hints in ' .. secs .. ' s')
        ok(table.concat(logs, ' | '):find('hints checked by address', 1, true), table.concat(logs, ' | '))
        local creates = F.count('Create')
        F.free(p.root.children[1]) -- Freed: drawn again at the next check.
        now = now + Hints.QUIET; h.show(line)
        eq(F.count('Create') > creates, true, 'a freed hint: the line drawn again')
    end,
    -- Measured in game (the first show's hints 10 ms; hints 21 ms): over a clock that charges each engine
    -- call (Create 7 ms as closet/equip/buttons_test.lua guesses for a widget Create, any other logged call 0.1), each
    -- show of a six-hint line stays under 16 ms. The line ends drawn as a show in one go draws it, then rests.
    a_line_is_drawn_a_part_a_show_under_16_ms = function()
        F.reset()
        local now = 0
        local calls = F.calls
        F.calls = setmetatable({}, {__newindex = function(t, k, v)
            rawset(t, k, v); now = now + (v == 'Create' and 0.007 or 0.0001)
        end})
        local good, why = pcall(function()
            local p = F.page({})
            local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
                sb_bar = function() return 0 end, clock = function() return now end})
            local line = {{'Leave', 'Negative'}, {'Pan', 'UI_RightThumbstick'}, {'Zoom', 'UI_LeftTrigger'},
                {'Rotate', 'UI_LeftThumbstick'}, {'Light', 'UI_RightTrigger'}, {'Sort', 'UI_Up', id = 'sort'}}
            local shows, worst = 0, 0
            repeat
                local t0 = now
                h.show(line)
                shows = shows + 1
                worst = math.max(worst, now - t0)
            until #p.root.children == #line or shows > 20
            eq(#p.root.children, #line, 'every hint drawn')
            ok(shows > 1, 'drawn over ' .. shows .. ' shows')
            ok(worst < 0.016, ('a show took %.1f ms'):format(worst * 1000))
            for i, w in ipairs(p.root.children) do eq(w.text, line[i][1]) end
            eq(p.root.children[6].clickable, true, 'its id: clickable')
            local n = F.count('Create')
            for _ = 1, 3 do h.show(line) end
            eq(F.count('Create'), n, 'drawn: not drawn again')
            eq(F.count('RemoveFromParent WB_Common_IndicatorBtnDefault'), 0, 'no part dropped')
        end)
        F.calls = calls
        F.reset()
        ok(good, why)
    end,
    no_menu_draws_nothing = function()
        F.reset()
        local h = Hints.new({master = function() return nil end, controller = function() return PC end})
        h.show({{'Camera', 'UI_LeftThumbstick'}})
        eq(F.count('Create'), 0)
    end,
    -- S2 (sweep of c972e17c): on the Nano Suit list and the Custom list our hints (Sort, Camera/Lighting, Colour &
    -- options, Make preview) and SB's bar took three rows. At the widths the game logs measured (unmeasured ones at
    -- 0.73 of the estimate: the drawn widths were 0.69 to 0.77 of it) each page's busiest line, keyboard and pad,
    -- takes at most two rows with SB's bar: SB's bar measured (1086 on the top screen; wider ones), not measured (nil:
    -- its row not ours) or hidden (0). No hint is left out: one moves into SB's row when it has room.
    lists_fit_two_rows_at_the_drawn_widths = function()
        local M = {['Sort: Default'] = 372, ['Camera/Lighting'] = 448, ['Colour & options'] = 444,
            ['Make preview'] = 386, Favorite = 284}
        local width = function(h) return M[h[1]] or Hints.width(h, h.key ~= nil) * 0.73 end
        local T = require('ui.text.en').closet.equip
        local h = T.hints
        local function line(sort, fav, preview, pad)
            local l = {}
            if sort then l[#l + 1] = {h.sort:format(T.sorts[sort]), 'UI_FaceButton_Top'} end
            l[#l + 1] = pad and {h.camera, 'UI_LeftThumbstick'} or {h.camera, 'None', key = 'C'}
            l[#l + 1] = pad and {h.colour, 'UI_DPad_Right', id = 'colour', short = h.colour_short}
                or {h.colour, 'None', key = 'Right', text = 'Right arrow', id = 'colour', short = h.colour_short}
            if fav then l[#l + 1] = pad and {h.fav, 'UI_RightThumbstick'} or {h.fav, 'None', key = 'G'} end
            if preview then l[#l + 1] = pad and {h.preview, 'UI_SpecialLeft'} or {h.preview, 'None', key = 'P'} end
            return l
        end
        local cases = {
            {'custom list', line('custom', false, true), {false, 1086, 1500, 1700}},
            {'Nano Suit list, a custom row', line('custom', true, true), {1086, 1388}},
            {'Nano Suit list, an SB row', line(nil, false, false), {false, 1086, 1500}},
            {'Stock', line('stock', false, false), {false, 1086, 1500}},
            {'Head page', line('sb', true, true), {0}},
            {'salon', {{h.colour, 'None', key = 'F', short = h.colour_short}, {h.preview, 'None', key = 'P'}},
                {false, 1086}},
        }
        for _, c in ipairs(cases) do
            for _, pad in ipairs({false, true}) do
                local l = c[2]
                if pad and c[1] ~= 'salon' then
                    l = line(c[1]:find('Stock') and 'stock' or c[1]:find('Head') and 'sb'
                        or c[1]:find('SB row') and nil or 'custom', c[1]:find('custom row') or c[1]:find('Head'),
                        not (c[1]:find('SB row') or c[1]:find('Stock')), true)
                end
                for _, bar in ipairs(c[3]) do
                    local b = bar or nil
                    local what = c[1] .. (pad and ' pad' or ' keys') .. ' bar ' .. tostring(b)
                    local at = Hints.layout(l, {width = width, bar = b})
                    eq(#at, #l, what .. ': every hint') eq(at.over, false, what .. ": two rows with SB's bar")
                    local ws = {}
                    for i, a in ipairs(at) do ws[i] = width(setmetatable({a.label}, {__index = l[i]})) end
                    check(at, ws, b, what)
                end
            end
        end
    end,
    -- S2: a label never drawn (Customize) takes the drawn widths' scale, so the short label fits where the full
    -- labels do not: the Custom list with SB's bar not measured, drawn in one row of ours.
    an_undrawn_label_takes_the_drawn_scale = function()
        F.reset()
        local p = F.page({})
        local h = Hints.new({master = function() return p.master end, controller = function() return PC end,
            sb_bar = function() return nil end, key_texture = function() return nil end})
        local line = {{'Sort: Custom', 'UI_FaceButton_Top'}, {'Camera/Lighting', 'UI_LeftThumbstick'},
            {'Colour & options', 'UI_DPad_Right', id = 'colour', short = 'Customize'}, {'Make preview', 'UI_SpecialLeft'}}
        h.show(line)
        local M = {['Sort: Custom'] = 372, ['Camera/Lighting'] = 448, ['Colour & options'] = 444,
            ['Make preview'] = 386}
        for _ = 1, 3 do
            for _, w in ipairs(p.root.children) do w.desired = M[w.text] or 0.73 * Hints.width({w.text, 'X'}) end
            h.show(line)
        end
        local ys, labels = {}, {}
        for _, w in ipairs(p.root.children) do ys[w.slot.SetPosition_v.Y] = true; labels[w.text] = true end
        local n = 0
        for _ in pairs(ys) do n = n + 1 end
        eq(n, 1, "one row of ours above SB's bar") ok(labels.Customize, 'the short label drawn')
        eq(#p.root.children, 4, 'every hint')
    end,
})
