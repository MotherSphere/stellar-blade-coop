-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Our rows for SB's Nano Suit, Hair and Earring lists (closet/equip/rows.lua) over the real model and fits.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
local Model = require('closet.ui.model')
local Slots = require('closet.slots')
local Fits = require('closet.fits')
local Rows = require('closet.equip.rows')

local WORDS = {save_preset = 'Save look as preset', filter = 'Show: %s', reset = 'Reset Stellar Closet',
    make_thumbs = 'Make preview pictures', clear_thumbs = 'Clear preview pictures', stock = '(preview only)',
    colour = 'Colour and options',
    filters = {all = 'All', favourites = 'Favourites', original = 'Original', custom = 'Custom'}}

local function suit(name, origin)
    return {Outfit = name, Pack = 'p', Origin = origin, Slot = 'FullOutfit', Mesh = '/Game/S.S', Whole = true,
        Image = '/Game/' .. name, Pieces = {}}
end
local function head(slot, name, origin, mesh)
    return {Outfit = name, Pack = 'p', Origin = origin, Slot = slot, Mesh = mesh or '/Game/H.H', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end

-- A model over the given presets and PACKS (hand fits none); fn(model).
local function with(packs, presets, fn)
    Fits.BY_ID, Fits.PACKS = {}, packs
    local m = Model.new({slots = Slots, fits = Fits, installed = function() return true end, presets = presets})
    local good, why = pcall(fn, m)
    Fits.use(nil)
    if not good then error(why, 0) end
end
local function presets(list)
    return {list = function() return list end, is_fav = function(id) return id == 'c.b' end}
end
local PRESETS = {{n = 1, name = 'One', fit = 'c.a'}, {n = 2, name = 'Two', fit = 'c.b'}}
local function packs()
    return {['c.a'] = suit('Alpha', 'custom'), ['c.b'] = suit('Beta', 'custom'),
        ['SB.s1'] = suit('S1', 'original'), ['SB.s2'] = suit('S2', 'original'), ['SB.s3'] = suit('S3', 'original')}
end
local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.id end
    return out
end
local function opts(o)
    o = o or {}
    o.words, o.owned, o.choices = o.words or WORDS, o.owned or {}, o.choices or {}
    return o
end

return run('rows', {
    -- HINT no: the Colour and options row comes right after the header rows (the mouse path to the Colour page).
    the_colour_row_comes_after_the_headers = function()
        with(packs(), presets(PRESETS), function(m)
            local rows = Rows.list(m, 'suit', opts({colour_row = true}))
            same({table.unpack(ids(rows), 1, 6)}, {'save_preset', 'preset:1', 'preset:2', 'filter', 'colour',
                'custom:c.a'})
            eq(rows[5].action, 'colour') eq(rows[5].text, 'Colour and options')
            for _, r in ipairs(Rows.list(m, 'suit', opts())) do ok(r.id ~= 'colour', 'no colour row by default') end
        end)
    end,
    suit_rows_in_order = function()
        with(packs(), presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'suit', opts({owned = {s3 = true}}))), {'save_preset', 'preset:1', 'preset:2',
                'filter', 'custom:c.a', 'custom:c.b', 'stock:SB.s1', 'stock:SB.s2', 'make_thumbs', 'clear_thumbs',
                'reset'})
        end)
    end,
    the_filter_hides_only_our_rows = function()
        with(packs(), presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'suit', opts({filter = 'custom'}))), {'save_preset', 'preset:1', 'preset:2',
                'filter', 'custom:c.a', 'custom:c.b', 'make_thumbs', 'clear_thumbs', 'reset'})
            same(ids(Rows.list(m, 'suit', opts({filter = 'original'}))), {'save_preset', 'preset:1', 'preset:2',
                'filter', 'stock:SB.s1', 'stock:SB.s2', 'stock:SB.s3', 'make_thumbs', 'clear_thumbs', 'reset'})
            local fav = Rows.list(m, 'suit', opts({filter = 'favourites', is_fav = function(f) return f == 'c.b' end}))
            same(ids(fav), {'save_preset', 'preset:1', 'preset:2', 'filter', 'custom:c.b', 'make_thumbs',
                'clear_thumbs', 'reset'})
            ok(fav[5].fav, 'a favourite row says so')
        end)
    end,
    owned_stock_gets_no_row = function()
        with(packs(), presets({}), function(m)
            for _, r in ipairs(Rows.list(m, 'suit', opts({owned = {s1 = true, s2 = true, s3 = true}}))) do
                ok(not r.id:find('^stock:'), 'no stock row')
            end
        end)
    end,
    unowned_stock_is_display_only = function()
        with(packs(), presets({}), function(m)
            local n = 0
            for _, r in ipairs(Rows.list(m, 'suit', opts())) do
                if r.id:find('^stock:') then n = n + 1; eq(r.display, true, r.id) end
                if r.id:find('^custom:') then eq(r.display, nil, r.id) end
            end
            eq(n, 3)
        end)
    end,
    stock_text_gets_the_suffix_and_icon = function()
        with(packs(), presets({}), function(m)
            local row
            for _, r in ipairs(Rows.list(m, 'suit', opts())) do if r.id == 'stock:SB.s1' then row = r end end
            eq(row.text, 'S1 (preview only)')
            eq(row.icon, '/Game/S1')
            eq(row.fit, 'SB.s1')
        end)
    end,
    owned_by_item_row_or_by_alias_hides_the_stock_row = function()
        local p = packs()
        p['SB.s1'].Alias = 'alias_one'
        with(p, presets({}), function(m)
            local function has(owned, id)
                for _, r in ipairs(Rows.list(m, 'suit', opts({owned = owned}))) do if r.id == id then return true end end
                return false
            end
            ok(has({}, 'stock:SB.s1'), 'unowned')
            ok(not has({s1 = true}, 'stock:SB.s1'), 'item row name')
            ok(not has({alias_one = true}, 'stock:SB.s1'), 'equipment alias')
            ok(has({alias_one = true}, 'stock:SB.s2'), 'another suit stays')
        end)
    end,
    owned_earrings_and_hairs_match_the_alias = function()
        local e = head('EarringL', 'Hoops', 'original')
        e.Alias = 'Ear_01'
        with({['SB.Earring_X'] = e}, nil, function(m)
            same(ids(Rows.list(m, 'earring', opts())), {'stock:SB.Earring_X'})
            same(ids(Rows.list(m, 'earring', opts({owned = {Ear_01 = true}}))), {})
            same(ids(Rows.list(m, 'earring', opts({owned = {Earring_X = true}}))), {})
        end)
        local h = head('Hair', 'Hair 1', 'original')
        h.Alias = 'Hair_A'
        with({['SB.Hair_001'] = h}, nil, function(m)
            same(ids(Rows.list(m, 'hair', opts({owned = {Hair_A = true}}))), {})
        end)
    end,
    favourites_keep_a_stock_row_only_when_it_is_a_favourite = function()
        with(packs(), presets({}), function(m)
            local function stock(is_fav)
                local out = {}
                for _, r in ipairs(Rows.list(m, 'suit', opts({filter = 'favourites', is_fav = is_fav}))) do
                    if r.id:find('^stock:') then out[#out + 1] = r.id end
                end
                return out
            end
            same(stock(function() return false end), {})
            same(stock(function(f) return f == 'SB.s2' end), {'stock:SB.s2'})
        end)
    end,
    rows_do_not_load_meshes = function()
        local loads = 0
        Fits.BY_ID, Fits.PACKS = {}, packs()
        local m = Model.new({slots = Slots, fits = Fits, presets = presets(PRESETS),
            installed = function() loads = loads + 1 return true end})
        Rows.list(m, 'suit', opts())
        Fits.use(nil)
        eq(loads, 0)
    end,
    owned_stock_hair_gets_no_row = function()
        with({['SB.Hair_001'] = head('Hair', 'Hair 1', 'original'), ['SB.Hair_002'] = head('Hair', 'Hair 2', 'original')},
            nil, function(m)
            same(ids(Rows.list(m, 'hair', opts({owned = {Hair_001 = true}}))), {'stock:SB.Hair_002'})
            same(ids(Rows.list(m, 'hair', opts({owned = {Hair_001 = true, Hair_002 = true}}))), {})
        end)
    end,
    unowned_stock_hair_is_display_only = function()
        with({['SB.Hair_001'] = head('Hair', 'Hair 1', 'original')}, nil, function(m)
            local rows = Rows.list(m, 'hair', opts())
            eq(#rows, 1)
            eq(rows[1].display, true)
            eq(rows[1].fit, 'SB.Hair_001')
            eq(rows[1].text, 'Hair 1 (preview only)')
        end)
    end,
    hair_rows_are_pack_hairs_and_ponytails = function()
        with({b = head('Hair', 'Bee', 'custom'), q = head('Ponytail', 'Queue', 'custom'),
            ['SB.Hair_001'] = head('Hair', 'Hair 1', 'original')}, nil, function(m)
            same(ids(Rows.list(m, 'hair', opts())), {'pack:b', 'pack:q', 'stock:SB.Hair_001'})
        end)
    end,
    earring_rows_are_pack_earrings = function()
        with({e = head('EarringL', 'Hoops', 'custom')}, nil, function(m)
            local rows = Rows.list(m, 'earring', opts())
            same(ids(rows), {'pack:e'})
            eq(rows[1].text, 'Hoops')
        end)
    end,
    no_packs_no_hair_rows = function()
        with({}, nil, function(m) same(Rows.list(m, 'hair', opts()), {}) end)
    end,
    a_nil_presets_with_favourites_is_safe = function()
        with(packs(), nil, function(m)
            same(ids(Rows.list(m, 'suit', opts({filter = 'favourites'}))), {'make_thumbs', 'clear_thumbs', 'reset'})
        end)
    end,
    text_comes_from_words = function()
        with(packs(), presets(PRESETS), function(m)
            local rows = Rows.list(m, 'suit', opts({filter = 'original'}))
            eq(rows[1].text, 'Save look as preset')
            eq(rows[1].action, 'save_preset')
            eq(rows[4].text, 'Show: Original')
            eq(rows[4].action, 'filter')
            eq(rows[2].text, 'One')
            eq(rows[2].preset, 1)
        end)
    end,
    -- A preset saved with no name (the Save look as preset row saves none) reads 'Preset n', as on the closet menu.
    a_preset_with_no_name_reads_preset_n = function()
        with(packs(), presets({{n = 3, fit = 'c.a'}}), function(m)
            local rows = Rows.list(m, 'suit', opts({preset_name = 'Preset %d'}))
            eq(rows[2].id, 'preset:3') eq(rows[2].text, 'Preset 3')
        end)
    end,
    worn_marks_the_chosen_row = function()
        with(packs(), presets(PRESETS), function(m)
            for _, r in ipairs(Rows.list(m, 'suit', opts({choices = {FullOutfit = 'c.b'}}))) do
                eq(r.worn or false, r.id == 'custom:c.b', r.id)
            end
        end)
        with({b = head('Hair', 'Bee', 'custom'), h = head('Hair', 'Hay', 'custom')}, nil, function(m)
            for _, r in ipairs(Rows.list(m, 'hair', opts({choices = {Hair = 'h'}}))) do
                eq(r.worn or false, r.id == 'pack:h', r.id)
            end
        end)
    end,
})
