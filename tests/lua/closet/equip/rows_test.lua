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

local WORDS = {reset = 'Reset Stellar Closet',
    make_thumbs = 'Make preview pictures', clear_thumbs = 'Clear preview pictures', stock = '(preview only)',
    sorts = {custom = 'Custom', stock = 'Stock'}}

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
    -- Schizo's decision: no Colour and options row (the hint line's Colour & options hint is the mouse path). No
    -- 'Show:' filter row: the sort is SB's own control (closet/equip/page.lua's Custom and Stock steps).
    no_colour_row = function()
        with(packs(), presets(PRESETS), function(m)
            local rows = Rows.list(m, 'suit', opts({colour_row = true}))
            same({table.unpack(ids(rows), 1, 2)}, {'custom:c.a', 'custom:c.b'})
            for _, r in ipairs(rows) do ok(r.id ~= 'colour', 'no colour row') end
        end)
    end,
    -- No Sort row on SB's lists, even when a sort_row text is passed (the Triangle hint steps the sorts).
    the_sort_row_comes_first = function()
        with(packs(), presets(PRESETS), function(m)
            local rows = Rows.list(m, 'suit', opts({sort_row = 'Sort: Custom'}))
            same({table.unpack(ids(rows), 1, 2)}, {'custom:c.a', 'custom:c.b'})
            for _, r in ipairs(rows) do ok(r.id ~= 'sort', 'no Sort: Custom row') end
            local stock = Rows.list(m, 'suit', opts({filter = 'stock', owned = {s3 = true},
                sort_row = 'Sort: Default'}))
            same(ids(stock), {'stock:SB.s1', 'stock:SB.s2'})
            same(ids(Rows.list(m, 'suit', opts({filter = 'custom', sort_row = 'x'}))), {'custom:c.a', 'custom:c.b'})
        end)
    end,
        suit_rows_in_order = function()
        with(packs(), presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'suit', opts({owned = {s3 = true}}))), {
                'custom:c.a', 'custom:c.b', 'stock:SB.s1', 'stock:SB.s2', 'make_thumbs', 'clear_thumbs', 'reset'})
        end)
    end,
    -- Custom: only the custom outfits; Stock: only the base-game suits SB does not own (SB's rows show beside them).
    the_sorts_keep_only_their_rows = function()
        with(packs(), presets(PRESETS), function(m)
            local custom = Rows.list(m, 'suit', opts({filter = 'custom',
                is_fav = function(f) return f == 'c.b' end}))
            same(ids(custom), {'custom:c.a', 'custom:c.b'})
            ok(custom[2].fav, 'a favourite row says so')
            same(ids(Rows.list(m, 'suit', opts({filter = 'stock', owned = {s3 = true}}))),
                {'stock:SB.s1', 'stock:SB.s2'})
            eq(Rows.FILTERS[2], 'stock') eq(#Rows.FILTERS, 3)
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
            same(ids(rows), {'custom:e'})
            eq(rows[1].text, 'Hoops')
        end)
    end,
    -- B22: the Earring list's sorts as the Nano Suit list's: Custom keeps the pack earrings (with their favourite),
    -- Stock the stock earrings SB does not own. A hair list ignores the filter.
    earring_rows_follow_the_custom_and_stock_filters = function()
        with({e = head('EarringL', 'Hoops', 'custom'), ['SB.Earring_X'] = head('EarringL', 'Studs', 'original'),
            b = head('Hair', 'Bee', 'custom'), ['SB.Hair_001'] = head('Hair', 'Hair 1', 'original')}, nil, function(m)
            local fav = function(f) return f == 'e' end
            same(ids(Rows.list(m, 'earring', opts({is_fav = fav}))), {'custom:e', 'stock:SB.Earring_X'})
            local custom = Rows.list(m, 'earring', opts({filter = 'custom', is_fav = fav}))
            same(ids(custom), {'custom:e'}) eq(custom[1].fav, true, 'its favourite')
            same(ids(Rows.list(m, 'earring', opts({filter = 'stock'}))), {'stock:SB.Earring_X'})
            same(ids(Rows.list(m, 'hair', opts({filter = 'stock'}))), {'pack:b', 'stock:SB.Hair_001'})
        end)
    end,
    no_packs_no_hair_rows = function()
        with({}, nil, function(m) same(Rows.list(m, 'hair', opts()), {}) end)
    end,
    a_nil_presets_is_safe = function()
        with(packs(), nil, function(m)
            same(ids(Rows.list(m, 'suit', opts({filter = 'custom'}))), {'custom:c.a', 'custom:c.b'})
        end)
    end,
    text_comes_from_words = function()
        with(packs(), presets(PRESETS), function(m)
            local rows = Rows.list(m, 'suit', opts())
            eq(rows[#rows].text, 'Reset Stellar Closet') eq(rows[#rows].action, 'reset')
        end)
    end,
    -- Presets live only on the Presets page: no Save row or preset row in SB's lists, with presets saved.
    no_preset_rows_in_sbs_lists = function()
        with(packs(), presets(PRESETS), function(m)
            for _, kind in ipairs({'suit', 'hair', 'earring'}) do
                for _, r in ipairs(Rows.list(m, kind, opts({sort_row = 'Sort: Custom'}))) do
                    ok(r.preset == nil and r.id ~= 'save_preset' and not r.id:find('^preset:'), kind .. ': ' .. r.id)
                end
            end
        end)
    end,
    -- Lily's Clothes list shows only LILY FullOutfit fits; Eve's Nano Suit list does not.
    lily_outfits_are_on_her_list_only = function()
        local packs = packs()
        packs['c.lily'] = suit('Raincoat', 'custom')
        packs['c.lily'].CharacterID = 'LILY'
        with(packs, presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'lily', opts({filter = 'custom'}))), {'custom:c.lily'})
            local eve = ids(Rows.list(m, 'suit', opts({filter = 'custom'})))
            same(eve, {'custom:c.a', 'custom:c.b'})
            for _, id in ipairs(eve) do ok(id ~= 'custom:c.lily', id) end
        end)
    end,
    -- Adam's and the Drone's Clothes lists show only their own FullOutfit fits; with none installed, no row of ours.
    comrade_outfits_are_on_their_lists_only = function()
        local all = packs()
        all['c.adam'] = suit('Coat', 'custom')
        all['c.adam'].CharacterID = 'ADAM'
        all['c.drone'] = suit('Shell', 'custom')
        all['c.drone'].CharacterID = 'DRONE'
        with(all, presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'adam', opts({filter = 'custom'}))), {'custom:c.adam'})
            same(ids(Rows.list(m, 'drone', opts({filter = 'custom'}))), {'custom:c.drone'})
            same(ids(Rows.list(m, 'lily', opts({filter = 'custom'}))), {})
            same(ids(Rows.list(m, 'suit', opts({filter = 'custom'}))), {'custom:c.a', 'custom:c.b'})
            local worn = Rows.list(m, 'adam', opts({filter = 'custom', choices = {FullOutfit = 'c.adam'}}))
            eq(worn[1].worn, true, "Adam's choice marks his row")
        end)
        with(packs(), presets(PRESETS), function(m)
            same(ids(Rows.list(m, 'adam', opts({filter = 'custom'}))), {}, 'no Adam pack: no row')
            -- Game check of 8ed5d184: Adam's list showed Make preview pictures, Clear preview pictures and Reset
            -- Stellar Closet. Those rows stay on EVE's Nano Suit list only.
            for _, kind in ipairs({'lily', 'adam', 'drone'}) do
                for _, r in ipairs(Rows.list(m, kind, opts())) do ok(not r.action, kind .. ': ' .. r.id) end
            end
            local acts = {}
            for _, r in ipairs(Rows.list(m, 'suit', opts())) do if r.action then acts[#acts + 1] = r.id end end
            same(acts, {'make_thumbs', 'clear_thumbs', 'reset'}, "EVE's list keeps them")
        end)
    end,
    a_face_list_has_no_rows = function()
        with(packs(), nil, function(m) same(Rows.list(m, 'face', opts()), {}) end)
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
