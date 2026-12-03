-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The layout of SB's detail panel under our tiles and rows (closet/equip/layout.lua) over fakes
-- (tests/lua/closet/equip/fakes.lua). tests/lua/closet/equip/page_test.lua covers the sends through the page.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local Layout = require('closet.equip.layout')

-- WB_DetailSelect with a WidgetTree: Overlay_Root > Text_Grade ('Rare') and HB_Star > two star Images.
local function panel()
    local d = F.widget('WB_DetailSelect', 4)
    local root, stars = F.panel('Overlay_Root'), F.panel('HB_Star')
    local grade = F.widget('Text_Grade', 1)
    function grade:GetText() return 'Rare' end
    local function star(name)
        local img = F.widget(name, 4)
        img.Brush = {ResourceObject = F.obj('T_UI_Star_On')}
        return img
    end
    stars.children = {star('Image_Star1'), star('Image_Star2')}
    root.children = {grade, stars}
    d.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
    d.Text_Grade, d.EnumRarity, d.Equip = grade, 3, true
    function d:EventNotification() end
    return d
end
local function make(debug)
    local s = {logs = {}, now = 0}
    local l = Layout.new({log = function(m) s.logs[#s.logs + 1] = m end, debug = function() return debug end,
        clock = function() return s.now end, register_hook = function() end})
    return l, s
end
local function lines(s, needle)
    local out = {}
    for _, m in ipairs(s.logs) do if m:find(needle, 1, true) then out[#out + 1] = m end end
    return out
end

-- WB_DetailSelect as run35's dump read it (stars_dump_run35.txt, cut short): WidgetSwitcher_408 > Overlay_Root >
-- SizeBox_Contents > VerticalBox_235 > OR_Grade > Grade_Bar (Hidden), Text_Grade (Hidden), grade (the stars); the
-- Arabic layout Overlay_Root_Ar > SizeBox_Contents_Ar > VerticalBox > OR_Grade_Ar > Grade_ar. walks counts the reads of
-- the root's children.
local function sb_panel()
    local d = F.widget('WB_DetailSelect', 4)
    local function box(name, kids)
        local w = F.panel(name)
        w.vis = 4
        w.children = kids
        return w
    end
    local grade = box('OR_Grade', {F.widget('Grade_Bar', 2), F.widget('Text_Grade', 2), F.widget('grade', 4)})
    local grade_ar = box('OR_Grade_Ar', {F.widget('Grade_ar', 4)})
    local root = box('WidgetSwitcher_408', {
        box('Overlay_Root', {box('SizeBox_Contents', {box('VerticalBox_235', {grade, F.widget('ScaleBox_0', 4)})})}),
        box('Overlay_Root_Ar', {box('SizeBox_Contents_Ar', {box('VerticalBox', {grade_ar})})})})
    local walks, count = 0, root.GetChildrenCount
    function root:GetChildrenCount() walks = walks + 1; return count(self) end
    d.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
    return d, grade, grade_ar, function() return walks end
end

return run('layout', {
    -- B37 stars, round 3 (run35's dump: the stars are the Image 'grade' in the Overlay 'OR_Grade', 'Grade_ar' in
    -- 'OR_Grade_Ar' in the Arabic layout; Blueprint data): Layout.stars finds both Overlays (by property, else one walk
    -- of the panel's own tree) once a panel. Detail's hide and give_back (closet/equip/list.lua's List.detail) hide
    -- them on ours and give SB's visibility back.
    the_stars_are_found_once_a_panel = function()
        Layout.stars_said = nil
        local said = {}
        local function say(m) said[#said + 1] = m end
        eq(#Layout.stars(F.widget('WB_DetailSelect', 4), say), 0, 'no tree: none') eq(#said, 0, 'no tree: no line')
        local d, grade, grade_ar, walks = sb_panel()
        local s = Layout.stars(d, say)
        eq(#s, 2) eq(s[1], grade) eq(s[2], grade_ar) eq(walks(), 1, 'one walk')
        same(said, {"equip layout: SB's stars on WB_DetailSelect: OR_Grade by a walk, OR_Grade_Ar by a walk "
            .. "(13 widgets walked), Hidden with SB's other detail lines on ours (B37 stars)"})
        eq(Layout.stars(d, say), s, 'the same panel: kept') eq(walks(), 1, 'no walk again') eq(#said, 1, 'one line')
        F.free(grade)
        Layout.stars(d, say)
        eq(walks(), 2, 'a freed star: found again')
        local e, eg, ea, ewalks = sb_panel()
        e.OR_Grade, e.OR_Grade_Ar = eg, ea
        local es = Layout.stars(e, say)
        eq(#es, 2, 'another panel') eq(es[1], eg) eq(es[2], ea) eq(ewalks(), 0, 'by property: no walk')
        local Detail = require('closet.equip.detail')
        local det = Detail.new()
        eq(det.hide(Layout.stars(e, say)), 2, 'both Hidden on ours') eq(eg.vis, 2) eq(ea.vis, 2)
        det.give_back()
        eq(eg.vis, 4, "SB's visibility back") eq(ea.vis, 4)
    end,
    -- Review of 3c50eee8 (closet/thumbs.lua's run35c note: IsValid passes on a reused pointer): the first call after
    -- Layout.GAP s with none (the pause menu closed) uses the kept stars only while the panel and each star keep their
    -- full names. A new panel at the freed one's address, a new star on the same panel: found again, nothing written at
    -- the old stars' addresses. A call within Layout.GAP s reads no full name (an idle tile's rest).
    the_kept_stars_are_checked_by_name_after_a_gap = function()
        local clock, t = Layout.clock, 100
        Layout.clock = function() return t end
        local good, why = pcall(function()
            Layout.reused_said = nil
            local said = {}
            local function say(m) said[#said + 1] = m end
            local d, grade, grade_ar = sb_panel()
            d.OR_Grade, d.OR_Grade_Ar = grade, grade_ar
            eq(Layout.stars(d, say)[1], grade)
            local names = 0
            for _, w in ipairs({d, grade, grade_ar}) do
                local get = w.GetFullName
                w.GetFullName = function(s) names = names + 1; return get(s) end
            end
            t = t + Layout.GAP / 2
            eq(Layout.stars(d, say)[1], grade) eq(names, 0, 'a call within Layout.GAP s reads no full name')
            -- The menu closed and the engine freed the panel: a new panel at its address, other widgets at the stars'.
            local e, eg, ea = sb_panel()
            e.OR_Grade, e.OR_Grade_Ar, e.GetAddress = eg, ea, d.GetAddress
            for _, w in ipairs({grade, grade_ar}) do
                w.GetFullName = function() return 'TextBlock /Engine/Transient.Other' end
            end
            t = t + Layout.GAP
            local s = Layout.stars(e, say)
            eq(s[1], eg, "the new panel's star") eq(s[2], ea)
            eq(require('closet.equip.detail').new().hide(s), 2) eq(grade.vis, 4, 'none at the old address')
            -- The same panel with a new star, another widget at the old star's address.
            local g2 = F.widget('grade', 4)
            e.OR_Grade = g2
            eg.GetFullName = function() return 'TextBlock /Engine/Transient.Other' end
            t = t + Layout.GAP
            eq(Layout.stars(e, say)[1], g2, 'a star of another name: found again')
            local n = 0
            for _, m in ipairs(said) do
                if m == "equip layout: SB's stars found again: the kept panel or a star is no longer the widget found "
                    .. 'there (review of 3c50eee8)' then n = n + 1 end
            end
            eq(n, 1, 'one line a Lua load')
        end)
        Layout.clock = clock
        if not good then error(why, 0) end
    end,
    -- Round 20 review: forget (closet/equip/page.lua as the Equipment page goes) drops Layout.stars' kept panel: a panel
    -- at the old one's address is walked again, within Layout.GAP s too.
    forget_drops_the_kept_stars = function()
        local clock, t = Layout.clock, 200
        Layout.clock = function() return t end
        local good, why = pcall(function()
            local d, grade, _, walks = sb_panel()
            eq(Layout.stars(d)[1], grade) eq(Layout.stars(d)[1], grade) eq(walks(), 1, 'kept')
            make(false).forget()
            local e, eg, _, ewalks = sb_panel()
            e.GetAddress = d.GetAddress -- A new panel at the old one's address within Layout.GAP s.
            eq(Layout.stars(e)[1], eg, "the new panel's star") eq(ewalks(), 1, 'walked again')
        end)
        Layout.clock = clock
        if not good then error(why, 0) end
    end,
    -- B37 stars (run34: our tiles and Custom rows drew the three stars of SB's last item; the stars' widget is
    -- Blueprint data): with coop closet debug on, a Layout.LEARN s after the first send of a Lua load, WB_DetailSelect's
    -- whole tree is dumped once: each widget's depth, name, class, visibility, a text's text and an image's brush.
    the_detail_tree_is_dumped_once_with_debug_on = function()
        Layout.dumped = nil
        local l, s = make(true)
        local d = panel()
        eq(l.want(d, 'InfoDetail', 'our tile presets', 'B37'), true)
        l.tick()
        eq(#lines(s, 'WB_DetailSelect tree'), 0, 'not before Layout.LEARN s')
        s.now = Layout.LEARN
        l.tick()
        local head = lines(s, 'WB_DetailSelect tree')
        eq(#head, 1)
        ok(head[1]:find("after our tile presets's send, 6 widget(s), EnumRarity 3, Equip true", 1, true), head[1])
        local tree = table.concat(lines(s, 'equip layout: tree '), ' | ')
        ok(tree:find("2 Text_Grade ? v1 'Rare'", 1, true), tree)
        ok(tree:find('3 Image_Star2 ? v4 brush T_UI_Star_On', 1, true), tree)
        ok(tree:find('0 WB_DetailSelect ? v4', 1, true), tree)
        s.now = 1
        l.want(d, 'EquipedDetail', 'our custom row', 'B37') s.now = 2 l.tick()
        eq(#lines(s, 'WB_DetailSelect tree'), 1, 'once a Lua load')
    end,
    the_detail_tree_is_not_dumped_with_debug_off = function()
        Layout.dumped = nil
        local l, s = make(false)
        l.want(panel(), 'InfoDetail', 'our tile presets', 'B37')
        s.now = 1; l.tick()
        eq(#lines(s, 'WB_DetailSelect tree'), 0)
    end,
})
