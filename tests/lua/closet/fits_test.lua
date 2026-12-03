-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The fit maps (closet/fits.lua): each names every material slot of its mesh exactly once (skin, a piece or unknown),
-- in known slots and regions, one piece a slot; and the lookups.
local run = dofile('tests/lua/closet/run.lua')
local Fits = require('closet.fits')
local Slots = require('closet.slots')

-- Material slot counts of the two meshes, read in game on 25 Nov 2026 (coop closet skin <fit> <n> on refuses an n
-- past the mesh's last slot).
local SLOT_COUNT = {AiK_CH27_14595 = 48, AiK_CH46_xSH_14462 = 44}

-- A pack item as closet/cns_import.lua makes it (only the fields Fits.pack reads), with two variants.
local function item(id, extra)
    local it = {UniqueFitID = id, DisplayName = 'Pack ' .. id, Slot = 'FullOutfit', Image = '/Game/I/P.P',
        File = '~mods\\P\\Some Pack.dekcns.json',
        Variants = {{Mesh = '/Game/P/V1.V1', HiddenMats = {7}}, {Mesh = '/Game/P/V2.V2', HiddenMats = {}}},
        UserConfigs = {MaterialToggles = {{MaterialIndex = 3, Value = false}, {MaterialIndex = 4, Value = true},
            {MaterialIndex = 5, Value = true}, {MaterialIndex = 5, Value = false}}, ShapeKeys = {},
            ScalarControls = {}, VectorControls = {}, TextureOptions = {}}}
    for k, v in pairs(extra or {}) do it[k] = v end
    return it
end

local tests = {
    a_pack_item_becomes_a_whole_fit = function()
        local it = item('p.suit')
        local fit = Fits.pack(it, 1)
        same({fit.Outfit, fit.Pack, fit.Origin, fit.Mesh, fit.Image, fit.Variant, fit.Whole},
            {'Pack p.suit', 'Some Pack', 'custom', '/Game/P/V1.V1', '/Game/I/P.P', 1, true}, 'the fields')
        same(fit.Hidden, {7}, 'the variant\'s HiddenMats') eq(fit.Controls, it.UserConfigs, 'the controls')
        same(fit.Toggles, {[3] = false, [4] = true, [5] = false}, 'each toggle\'s default; an off one wins a slot')
        same(fit.Pieces, {}, 'no piece map') eq(Fits.pack(it, 3), nil, 'no third variant')
        eq(Fits.pack(item('q', {File = '~mods\\Q\\QDekcns.json'}), 1).Pack, 'Q', 'a name without the dot')
    end,
    -- Hair parts (Schizo 1 Dec 2026): a hair with no part toggles of its own gets one per material slot of its mesh,
    -- named by its slot, on by default, once closet/head/parts.lua read the slot names. A pack's own toggles win.
    a_hair_without_toggles_gets_one_per_mesh_slot = function()
        local it = item('h.hair', {Slot = 'Hair'})
        it.UserConfigs.MaterialToggles = {}
        same(Fits.pack(it, 1).Controls.MaterialToggles, {}, 'no slot names read: no parts')
        Fits.SLOT_NAMES['/Game/P/V1.V1'] = {[0] = 'Hair', [1] = 'Headphones', [2] = ''}
        local fit = Fits.pack(it, 1)
        same(fit.Controls.MaterialToggles, {{MaterialIndex = 0, DisplayName = 'Hair', Part = 1, Value = true},
            {MaterialIndex = 1, DisplayName = 'Headphones', Part = 2, Value = true},
            {MaterialIndex = 2, DisplayName = '', Part = 3, Value = true}},
            'one toggle a slot, named by the slot, Part its place')
        same(fit.Toggles, {[0] = true, [1] = true, [2] = true}, 'all on')
        same(it.UserConfigs.MaterialToggles, {}, "the item's own list untouched")
        same(Fits.pack(it, 2).Controls.MaterialToggles, {}, 'variant 2 has another mesh: no names read')
        local own = item('k.hair', {Slot = 'Hair'})
        own.Variants[1].Mesh = '/Game/P/V1.V1'
        same(Fits.pack(own, 1).Toggles, {[3] = false, [4] = true, [5] = false}, "the pack's own toggles win")
        local suit = item('s.suit')
        suit.UserConfigs.MaterialToggles = {}
        same(Fits.pack(suit, 1).Controls.MaterialToggles, {}, 'a suit gets no parts')
        Fits.SLOT_NAMES['/Game/P/V1.V1'] = nil
    end,
    a_whole_fit_shows_all_but_hidden_and_off_toggles = function()
        same(Fits.shows(Fits.pack(item('p.suit'), 1), 9), {[0] = true, [1] = true, [2] = true, [4] = true,
            [6] = true, [8] = true}, '3 and 5 off, 7 hidden')
        same(Fits.shows(Fits.pack(item('p.suit'), 2), 4), {[0] = true, [1] = true, [2] = true}, 'variant 2')
    end,
    a_hand_fit_keeps_its_piece_map = function()
        local hand = Fits.BY_ID.AiK_CH27_14595
        local fit = Fits.pack(item('AiK_CH27_14595'), 1)
        eq(fit.Pieces, hand.Pieces, 'pieces') eq(fit.Skin, hand.Skin, 'skin') eq(fit.Unknown, hand.Unknown)
        eq(fit.Pack, 'AiK', 'the hand fit\'s pack name') eq(fit.Whole, true, 'worn whole from Full outfit')
        local all = Fits.all({AiK_CH27_14595 = item('AiK_CH27_14595'), ['p.suit'] = item('p.suit'),
            hair = item('hair', {Slot = 'Hair'})})
        eq(all.AiK_CH27_14595.Mesh, '/Game/P/V1.V1', 'the pack fit wins the id')
        eq(all.AiK_CH46_xSH_14462, Fits.BY_ID.AiK_CH46_xSH_14462, 'a hand fit with no pack stays')
        ok(all['p.suit'] and not all.hair, 'suits only')
        Fits.use({AiK_CH27_14595 = item('AiK_CH27_14595')})
        local good, why = pcall(function()
            eq(Fits.piece('AiK_CH27_14595', 'Chest'), hand.Pieces[2], 'the fitting tabs keep the hand pieces')
            eq(Fits.get('AiK_CH27_14595').Whole, true, 'the pack fit through Fits.get')
        end)
        Fits.use(nil)
        ok(good, why)
        eq(Fits.get('AiK_CH27_14595'), hand, 'no catalogue: the hand fit')
    end,
    a_head_item_becomes_a_head_fit = function()
        local it = item('h', {Slot = 'Hair', AnimationBP = '/Game/A.A_C', PhysicsAsset = '/Game/Q.Q'})
        it.Variants[1].PonyPhysics = '/Game/P.P'
        local fit = Fits.pack(it, 1)
        same({fit.Slot, fit.Origin, fit.AnimationBP, fit.PonyPhysics, fit.PhysicsAsset},
            {'Hair', 'custom', '/Game/A.A_C', '/Game/P.P', '/Game/Q.Q'}, 'the head fields')
        same(fit.Pieces, {{Slot = 'Hair', Name = 'Pack h'}}, 'one piece in its slot')
    end,
    a_stock_variant_brings_its_own_controls = function()
        local own = {MaterialToggles = {}, VectorControls = {{DisplayName = 'Root colour'}}}
        local it = item('SB.Hair_001', {Slot = 'Hair', Origin = 'original'})
        it.Variants[2].UserConfigs = own
        eq(Fits.pack(it, 2).Controls, own, 'its own controls')
        eq(Fits.pack(it, 1).Controls, it.UserConfigs, 'the item controls without one')
        eq(Fits.pack(it, 2).Origin, 'original')
    end,
    heads_list_stock_first = function()
        local ok_use = pcall(Fits.use, {b = item('b', {Slot = 'Hair', DisplayName = 'Zed'}),
            a = item('a', {Slot = 'Hair', DisplayName = 'zed'}), p = item('p', {Slot = 'Ponytail'}),
            ['SB.Hair_002'] = item('SB.Hair_002', {Slot = 'Hair', Origin = 'original', DisplayName = 'Beta'}),
            ['SB.Hair_001'] = item('SB.Hair_001', {Slot = 'Hair', Origin = 'original', DisplayName = 'alpha'}),
            s = item('s')})
        local good, why = pcall(function()
            same(Fits.heads('Hair'), {'SB.Hair_001', 'SB.Hair_002', 'a', 'b'}, 'stock first, then by name and id')
            same(Fits.heads('Ponytail'), {'p'}) eq(Fits.get('b').Slot, 'Hair')
            local all = Fits.all()
            ok(all.s and not all.b and not all.p and not all['SB.Hair_001'], 'Fits.all: suits only')
        end)
        Fits.use(nil)
        ok(ok_use and good, why)
    end,
    -- An Unlisted head item (closet/head/stock.lua's EARRING_NONE, FACE_NONE: a preset's empty SB slot) is a fit no
    -- slot lists (no tile, no row).
    unlisted_heads_are_fits_no_slot_lists = function()
        local ok_use = pcall(Fits.use, {e = item('e', {Slot = 'EarringL', Origin = 'original'}),
            n = item('n', {Slot = 'EarringL', Origin = 'original', Unlisted = true})})
        local good, why = pcall(function()
            same(Fits.heads('EarringL'), {'e'}) eq(Fits.get('n').Unlisted, true) eq(Fits.get('n').Slot, 'EarringL')
        end)
        Fits.use(nil)
        ok(ok_use and good, why)
    end,
    every_head_slot_reaches_the_packs = function()
        local catalogue = {s = item('s')}
        for _, slot in ipairs({'Face', 'Glasses', 'Mask', 'Headwear', 'EarringL'}) do
            catalogue['h.' .. slot] = item('h.' .. slot, {Slot = slot})
        end
        catalogue['w'] = item('w', {Slot = 'Weapon'})
        local ok_use = pcall(Fits.use, catalogue)
        local good, why = pcall(function()
            for _, slot in ipairs({'Face', 'Glasses', 'Mask', 'Headwear', 'EarringL'}) do
                same(Fits.heads(slot), {'h.' .. slot}, slot)
                eq(Fits.get('h.' .. slot).Slot, slot)
            end
            eq(Fits.get('w'), nil, 'a weapon is not a head fit')
        end)
        Fits.use(nil)
        ok(ok_use and good, why)
    end,
    variant_one_is_worn_by_default = function()
        local all = Fits.all({['p.suit'] = item('p.suit')})
        eq(all['p.suit'].Variant, 1) eq(all['p.suit'].Mesh, '/Game/P/V1.V1')
    end,
    every_slot_named_once = function()
        for id, fit in pairs(Fits.BY_ID) do
            local count = SLOT_COUNT[id]
            ok(count, id .. ': no slot count in this test')
            local seen = {}
            local function take(index, what)
                ok(math.type(index) == 'integer' and index >= 0 and index < count, id .. ': ' .. what .. ' index ' ..
                    tostring(index))
                ok(not seen[index], ('%s: index %d named twice (%s and %s)'):format(id, index, tostring(seen[index]),
                    what))
                seen[index] = what
            end
            for index in pairs(fit.Skin) do take(index, 'skin') end
            for _, piece in ipairs(fit.Pieces) do
                for _, index in ipairs(piece.Materials) do take(index, piece.Name) end
            end
            for _, index in ipairs(fit.Unknown) do take(index, 'unknown') end
            for index = 0, count - 1 do ok(seen[index], ('%s: index %d named nowhere'):format(id, index)) end
        end
    end,
    slots_and_regions_are_known = function()
        for id, fit in pairs(Fits.BY_ID) do
            local used = {}
            for _, piece in ipairs(fit.Pieces) do
                ok(Slots.known(piece.Slot), id .. ': slot ' .. tostring(piece.Slot))
                ok(not used[piece.Slot], id .. ': two pieces in ' .. piece.Slot)
                used[piece.Slot] = true
                for _, slot in ipairs(piece.Occupies or {}) do ok(Slots.known(slot), id .. ': occupies ' .. slot) end
            end
            for _, regions in pairs(fit.Skin) do
                for _, region in ipairs(regions) do ok(Slots.IS_REGION[region], id .. ': region ' .. region) end
            end
            ok(fit.Mesh:match('^/Game/'), id .. ': mesh path')
            ok(fit.Image == nil or fit.Image:match('^/Game/'), id .. ': image path')
            ok(fit.Origin == nil or fit.Origin == 'original' or fit.Origin == 'custom', id .. ': origin')
        end
    end,
    kunoichi_skin_covers_each_region_once = function()
        local fit = Fits.get('AiK_CH46_xSH_14462')
        local covered = {}
        for _, regions in pairs(fit.Skin) do
            for _, region in ipairs(regions) do
                ok(not covered[region], region .. ' twice') covered[region] = true
            end
        end
        for _, region in ipairs(Slots.REGIONS) do ok(covered[region], region .. ' missing') end
    end,
    lookups = function()
        eq(Fits.piece('AiK_CH46_xSH_14462', 'Shoes').Name, 'Shadow heel boots')
        same(Fits.piece('AiK_CH27_14595', 'Chest').Materials[1], 15)
        eq(Fits.piece('AiK_CH27_14595', 'Mask'), nil) eq(Fits.get('nope'), nil) eq(Fits.piece('nope', 'Shoes'), nil)
        eq(Fits.piece('AiK_CH27_14595', 'BaseBody'), nil, 'BaseBody is a pseudo slot of every fit with Skin')
    end,
    pack_line_is_readable_not_the_raw_id = function()
        eq(Fits.pack_line({Pack = 'AiK_CH55_9855', Outfit = 'AiK : Neurolink Prototype Suit'}, 'AiK_CH55_9855'), 'AiK')
        eq(Fits.pack_line({Pack = 'AiK', Author = 'AiK', Outfit = 'Ocean Maid'}, 'AiK_CH27_14595'), 'AiK / AiK')
        eq(Fits.pack_line({Pack = 'AiK_CH55_9855', Description = 'A custom suit', Outfit = 'X'}, 'AiK_CH55_9855'),
            'A custom suit')
        eq(Fits.pack_line({Pack = 'AiK_CH55_9855'}, 'AiK_CH55_9855'), '', 'no readable line: not the raw id')
    end,
}
-- Perf round 18 (run35d 16:29:37.11: the merge's 'packs 16.0'): Fits.use_steps makes Fits.use's pack fits, at least
-- one a call while under its budget, and sets Fits.ITEMS and Fits.PACKS at its last call only.
tests.use_in_steps_makes_the_same_fits = function()
    local catalogue = {}
    for i = 1, 5 do
        local id = 'p' .. i
        catalogue[id] = {UniqueFitID = id, DisplayName = id, Slot = 'FullOutfit', File = '~mods\\P\\p.dekcns.json',
            Variants = {{Mesh = '/Game/P/' .. id .. '.' .. id, HiddenMats = {}}}, UserConfigs = {MaterialToggles = {}}}
    end
    Fits.use(catalogue)
    local whole = Fits.PACKS
    Fits.use(nil)
    local before = Fits.PACKS
    local now = 0
    local step = Fits.use_steps(catalogue, function() now = now + 1; return now end)
    local calls = 0
    repeat calls = calls + 1 until step(0) or calls > 20
    eq(calls, 5, 'one fit a call at budget 0')
    same(Fits.PACKS, whole, "Fits.use's fits") eq(Fits.ITEMS, catalogue)
    local again = Fits.use_steps(catalogue)
    Fits.use(nil)
    eq(Fits.PACKS ~= before and Fits.PACKS ~= whole, true, 'a new table each use')
    local packs = Fits.PACKS
    ok(again(1) and Fits.PACKS ~= packs, 'a budget of 1 s: all in one call')
    Fits.use(nil)
end
run('fits_test', tests)
