-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Our Exterior buttons (closet/equip/buttons.lua) over fakes of the Equipment page (tests/lua/closet/equip/fakes.lua):
-- the regions with pieces show (Body while there are shape rows), each button is made once in one box under SB's
-- seven, made again on a rebuilt menu, a freed box is never read, stop takes them out.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local Fits = require('closet.fits')
local Slots = require('closet.slots')
local Model = require('closet.ui.model')
local Buttons = require('closet.equip.buttons')

local function fit(slot, name, origin)
    return {Outfit = name, Pack = 'p', Origin = origin or 'custom', Slot = slot, Mesh = '/Game/M.M', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end
local function model() return Model.new({slots = Slots, fits = Fits, installed = function() return true end}) end
local PC = F.obj('PlayerController')
local TEX = F.obj('Texture2D')
F.paths['/T/glyph'] = TEX
local function make(p, ids)
    local spy = {logs = {}}
    local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
        glyph = function(id) spy.glyph = id; return "Texture2D'/T/glyph'" end, controller = function() return PC end,
        log = function(m) spy.logs[#spy.logs + 1] = m end})
    return b, spy
end

return run('buttons', {
    -- In game WB_Equip_MainTab's VerticalBox_0 and LookButton1 are not its properties: found in its own WidgetTree
    -- (Overlay_MainTab > VerticalBox_0) by a walk.
    found_by_a_walk_of_the_tab_strip = function()
        F.reset()
        local p = F.page({})
        local vb, lb = p.main.VerticalBox_0, p.main.WB_Equip_LookButton1
        p.main.VerticalBox_0, p.main.WB_Equip_LookButton1 = nil, nil
        local overlay = F.panel('Overlay_MainTab')
        overlay:AddChild(vb)
        vb:AddChild(lb)
        p.main.WidgetTree = F.obj('WidgetTree', {RootWidget = overlay})
        F.reset()
        local b = make(p, {'head'})
        b.tick()
        eq(F.count('Create'), 1) eq(#vb.children, 2, 'LookButton1 and our box')
    end,
    each_missing_piece_is_logged_by_name = function()
        F.reset()
        local p = F.page({})
        p.main.VerticalBox_0, p.main.WB_Equip_LookButton1 = nil, nil
        local now = 0
        local logs = {}
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'head'} end,
            controller = function() return nil end, clock = function() return now end,
            log = function(m) logs[#logs + 1] = m end})
        b.tick() b.tick()
        same(logs, {'equip buttons: no VerticalBox_0, WB_Equip_LookButton1, the player controller'})
    end,
    the_controller_falls_back_to_find_first_of_then_the_owning_player = function()
        F.reset()
        local p = F.page({})
        package.loaded.UEHelpers = {GetPlayerController = function() return nil end}
        local first = PC
        FindFirstOf = function(c) if c == 'PlayerController' then return first end end
        local good, why = pcall(function()
            local b = Buttons.new({master = function() return p.master end, shown = function() return {'head'} end})
            b.tick() eq(F.count('Create'), 1, 'FindFirstOf')
            first = nil
            p.master.GetOwningPlayer = function() return PC end
            local q = F.page({})
            q.master.GetOwningPlayer = function() return PC end
            local c = Buttons.new({master = function() return q.master end, shown = function() return {'head'} end})
            c.tick() eq(F.count('Create'), 2, 'the owning player')
        end)
        FindFirstOf, package.loaded.UEHelpers = nil, nil
        if not good then error(why, 0) end
    end,
    a_tab_change_keeps_the_buttons = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick() b.forget() b.tick() b.forget() b.tick()
        eq(F.count('AddChild VerticalBox_0'), 1, 'one box') eq(F.count('Create'), 2)
        eq(#p.main.VerticalBox_0.children, 1)
    end,
    shown_hides_empty_regions = function()
        local shape = {rows = function() return {'Breasts'} end}
        -- No pack: the stock eyes (Head) and the shape rows (Body). Stock hairs never show Head.
        Fits.BY_ID, Fits.PACKS = {}, {['SB.eyes'] = fit('Eyes', 'Eyes', 'original'),
            ['SB.hair'] = fit('Hair', 'Hair', 'original')}
        same(Buttons.shown(model(), Slots, shape), {'head', 'body'})
        Fits.PACKS = {['SB.hair'] = fit('Hair', 'Hair', 'original')}
        same(Buttons.shown(model(), Slots, shape), {'body'}, 'a hair alone shows no Head')
        Fits.PACKS['SB.eyes'] = fit('Eyes', 'Eyes', 'original')
        Fits.BY_ID.top = {Outfit = 'Top', Pack = 'p', Origin = 'custom', Slot = 'FullOutfit', Mesh = '/Game/T.T',
            Pieces = {{Slot = 'Chest', Name = 'Top'}}} -- A hand fit with a piece map: its pieces have slots.
        same(Buttons.shown(model(), Slots, shape), {'head', 'torso', 'body'}, 'a Torso piece adds torso')
        same(Buttons.shown(model(), Slots, {rows = function() return {} end}), {'head', 'torso'}, 'no shape row')
        Fits.BY_ID, Fits.PACKS = {}, nil
    end,
    head_has_no_hair_or_earring = function()
        same(Buttons.slots('head', Slots), {'Face', 'Eyes', 'Glasses', 'Headwear', 'Mask'})
    end,
    tick_adds_each_button_once = function()
        F.reset()
        local p = F.page({})
        local b, spy = make(p, {'head', 'body'})
        b.tick() b.tick()
        eq(F.count('Create'), 2, 'two buttons') eq(F.count('AddChild VerticalBox_0'), 1, 'one box')
        eq(F.count('AddChild HorizontalBox'), 2)
        eq(#p.main.VerticalBox_0.children, 1)
        local box = p.main.VerticalBox_0.children[1]
        eq(box.children[1].img.tex, TEX, 'the glyph on its Image') eq(spy.glyph, 'body')
        box.children[1].focus = true
        eq(b.focused(), 'head')
        box.children[1].focus, box.children[2].hover = false, true
        eq(b.focused(), nil) eq(b.hovered(), 'body')
        b.focus('body') eq(F.count('SetUserFocus WB_Equip_LookButton_C'), 1)
    end,
    a_rebuilt_master_gets_them_again = function()
        F.reset()
        local p = F.page({})
        local cur = p
        local b = Buttons.new({master = function() return cur.master end, shown = function() return {'head'} end,
            controller = function() return PC end})
        b.tick()
        cur = F.page({})
        b.tick() b.tick()
        eq(F.count('Create'), 2) eq(#cur.main.VerticalBox_0.children, 1)
    end,
    a_region_that_comes_makes_the_row_again_in_order = function()
        F.reset()
        local p = F.page({})
        local ids = {'head', 'body'}
        local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
            controller = function() return PC end})
        b.tick()
        ids = {'head', 'torso', 'body'}
        b.tick()
        eq(F.count('RemoveFromParent WB_Equip_LookButton_C'), 2) eq(F.count('Create'), 5)
        eq(F.count('AddChild VerticalBox_0'), 1, 'the same box')
    end,
    a_freed_box_is_not_touched = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head'})
        b.tick()
        local box = p.main.VerticalBox_0.children[1]
        F.free(box)
        F.reset()
        b.tick()
        eq(F.touched, 0) eq(F.count('Create'), 1, 'made again') eq(F.count('AddChild VerticalBox_0'), 1)
    end,
    stop_removes_the_buttons = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick()
        b.stop()
        eq(F.count('RemoveFromParent WB_Equip_LookButton_C'), 2) eq(F.count('RemoveFromParent HorizontalBox'), 1)
        b.tick()
        F.free(p.main.VerticalBox_0.children[2])
        F.reset()
        b.stop()
        same(F.calls, {}, 'a freed box: no call') eq(F.touched, 0)
    end,
    no_master_reads_nothing = function()
        F.reset()
        local b = Buttons.new({master = function() return nil end, shown = function() error('read') end})
        b.tick() b.stop()
        same(F.calls, {})
    end,
})
