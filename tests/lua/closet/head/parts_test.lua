-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The hair parts reader (closet/head/parts.lua): a hair's mesh slot names read once a mesh, its fit made again with
-- one toggle a slot; a pack's own toggles kept; a mesh that does not load says why.
local run = dofile('tests/lua/closet/run.lua')
local Fits = require('closet.fits')
local Parts = require('closet.head.parts')

local function lists(toggles)
    return {MaterialToggles = toggles or {}, ShapeKeys = {}, ScalarControls = {}, VectorControls = {},
        TextureOptions = {}}
end
local function hair(id, toggles, mesh)
    return {UniqueFitID = id, DisplayName = id, Slot = 'Hair', Origin = 'original', File = 'x.dekcns.json',
        Variants = {{Mesh = mesh or '/Game/H/Poppin.Poppin', HiddenMats = {}}}, UserConfigs = lists(toggles)}
end

local tests = {
    a_hair_reads_its_slots_once = function()
        Fits.SLOT_NAMES = {}
        Fits.use({['SB.Hair_Poppin'] = hair('SB.Hair_Poppin'), ['SB.Hair_Twin'] = hair('SB.Hair_Twin')})
        local loads, lines = 0, {}
        local o = {log = function(l) lines[#lines + 1] = l end, load = function(path)
            loads = loads + 1
            eq(path, '/Game/H/Poppin.Poppin')
            return {Materials = {{MaterialSlotName = 'Hair'}, {MaterialSlotName = 'Headphones'}}}
        end}
        eq(Parts.read('SB.Hair_Poppin', o), true)
        same(Fits.get('SB.Hair_Poppin').Controls.MaterialToggles, {
            {MaterialIndex = 0, DisplayName = 'Hair', Part = 1, Value = true},
            {MaterialIndex = 1, DisplayName = 'Headphones', Part = 2, Value = true}}, 'one toggle a slot')
        same(lines, {'hair parts: /Game/H/Poppin.Poppin: 2 slot(s): 0=Hair 1=Headphones'})
        eq(Parts.read('SB.Hair_Poppin', o), true, 'read before') eq(Parts.read('SB.Hair_Twin', o), true, 'same mesh')
        eq(loads, 1, 'one load a mesh') eq(#lines, 1)
        Fits.use(nil) Fits.SLOT_NAMES = {}
    end,
    a_pack_hair_keeps_its_own_toggles = function()
        Fits.SLOT_NAMES = {}
        Fits.use({k7 = hair('k7', {{MaterialIndex = 2, DisplayName = 'Hat', Value = true}})})
        eq(Parts.read('k7', {load = function() error('no load for a pack with toggles') end}), true)
        same(Fits.get('k7').Controls.MaterialToggles, {{MaterialIndex = 2, DisplayName = 'Hat', Value = true}})
        Fits.use(nil)
    end,
    not_a_hair_or_no_mesh_says_why = function()
        Fits.SLOT_NAMES = {}
        local suit = hair('s')
        suit.Slot = 'FullOutfit'
        Fits.use({s = suit, h = hair('h')})
        local good, why = Parts.read('s', {})
        eq(good, false) eq(why, 's is not a hair')
        good, why = Parts.read('h', {load = function() return nil, 'missing on this PC' end})
        eq(good, false) eq(why, 'missing on this PC') eq(Fits.SLOT_NAMES['/Game/H/Poppin.Poppin'], nil)
        Fits.use(nil)
    end,
}

run('parts_test', tests)
