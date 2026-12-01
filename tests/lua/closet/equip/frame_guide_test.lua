-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Make preview's guide (closet/equip/frame_guide.lua) over fakes: a HitTestInvisible canvas of ours on the master's
-- root, full screen, holding the guide's four edges and four grid lines at FrameGuide.BOX; hide takes it out; a
-- master with no tree shows nothing and says why.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local FrameGuide = require('closet.equip.frame_guide')

local function slot()
    local s = F.obj('Slot')
    for _, k in ipairs({'SetPosition', 'SetSize', 'SetAnchors', 'SetOffsets'}) do s[k] = function(_, v) s[k] = v end end
    return s
end
local function widget(name)
    local w = F.obj(name, {children = {}})
    function w:SetVisibility(v) self.vis = v end
    function w:SetBrushColor(c) self.colour = c end
    function w:AddChildToCanvas(c) self.children[#self.children + 1] = c; c.parent = self; c.slot = slot(); return c.slot end
    function w:RemoveFromParent()
        for i, x in ipairs(self.parent.children) do if x == self then table.remove(self.parent.children, i) end end
    end
    return w
end
F.paths['/Script/UMG.CanvasPanel'] = F.obj('CanvasPanel', {make = function() return widget('CanvasPanel') end})
F.paths['/Script/UMG.Border'] = F.obj('Border', {make = function() return widget('Border') end})

return run('frame_guide', {
    the_guide_draws_its_box_and_goes = function()
        local root = widget('Root')
        local m = F.obj('Master', {WidgetTree = F.obj('Tree', {RootWidget = root})})
        local logs = {}
        local g = FrameGuide.new({log = function(l) logs[#logs + 1] = l end})
        eq(g.show(m), true) eq(g.shown(), true)
        local c = root.children[1]
        eq(c.vis, 3, 'HitTestInvisible: the mouse reaches the camera')
        same(c.slot.SetAnchors, {Minimum = {X = 0, Y = 0}, Maximum = {X = 1, Y = 1}}, 'full screen')
        eq(#c.children, 8, 'four edges and four grid lines')
        local B = FrameGuide.BOX
        same(c.children[1].slot.SetPosition, {X = B.x, Y = B.y}) same(c.children[1].slot.SetSize, {X = B.s, Y = 6})
        same(c.children[4].slot.SetPosition, {X = B.x + B.s - 6, Y = B.y}, 'the right edge inside the box')
        same(c.children[5].slot.SetPosition, {X = B.x + B.s / 3, Y = B.y}, 'a grid third')
        eq(c.children[1].colour, FrameGuide.EDGE_COLOUR) eq(c.children[5].colour, FrameGuide.LINE_COLOUR)
        g.show(m) eq(#root.children, 1, 'shown again: one guide')
        g.hide() eq(#root.children, 0, 'hidden: out of the root') eq(g.shown(), false)
        g.hide()
        eq(g.show(F.obj('Master', {})), false, 'no tree: not shown')
        ok(logs[1] and logs[1]:find('frame guide: not shown', 1, true), tostring(logs[1]))
        eq(g.box(), nil, 'none shown: no box')
    end,
    -- B19: show(master, box) draws the box given (frame_start's, centred on her) and box() names it.
    the_guide_draws_a_given_box = function()
        local root = widget('Root')
        local m = F.obj('Master', {WidgetTree = F.obj('Tree', {RootWidget = root})})
        local g = FrameGuide.new({})
        local B = {x = 1000, y = 200, s = 900}
        eq(g.show(m, B), true) same(g.box(), B)
        local c = root.children[1]
        same(c.children[1].slot.SetPosition, {X = 1000, Y = 200}) same(c.children[1].slot.SetSize, {X = 900, Y = 6})
        same(c.children[4].slot.SetPosition, {X = 1000 + 900 - 6, Y = 200}, 'its right edge')
        g.hide() eq(g.box(), nil)
    end,
    -- B19: place(x, y, half) centres a square of side 2 * half on x, y; never under MIN or over the screen's height;
    -- moved inside the 3840 by 2160 screen.
    place_centres_and_clamps = function()
        same(FrameGuide.place(2800, 600, 250), {x = 2550, y = 350, s = 500}, 'a head: centred')
        same(FrameGuide.place(2800, 1080, 900), {x = 1900, y = 180, s = 1800}, 'a body: centred')
        same(FrameGuide.place(2800, 1080, 2000), {x = 1680, y = 0, s = 2160}, 'too tall: the screen high, inside its right')
        same(FrameGuide.place(2800, 600, 10), {x = 2650, y = 450, s = FrameGuide.MIN}, 'tiny: MIN')
        same(FrameGuide.place(3800, 50, 250), {x = 3340, y = 0, s = 500}, 'off the top right: inside')
        same(FrameGuide.place(-200, 2400, 250), {x = 0, y = 1660, s = 500}, 'off the bottom left: inside')
        same(FrameGuide.place(100, 100, 100, {w = 1000, h = 500}), {x = 0, y = 0, s = 300}, 'another screen')
    end,
})
