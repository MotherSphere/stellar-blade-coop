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

return run('layout', {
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
