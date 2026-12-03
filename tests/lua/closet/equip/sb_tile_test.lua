-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's worn fit on SB's own tiles (closet/equip/sb_tile.lua) over the real model and fits: the text of the
-- closet's own list row for that fit and its pack line, nil when the closet wears nothing of its own there.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
local Model = require('closet.ui.model')
local Slots = require('closet.slots')
local Fits = require('closet.fits')
local Rows = require('closet.equip.rows')
local SbTile = require('closet.equip.sb_tile')

local WORDS = {stock = '(preview only)'}
local function suit(name, origin, who)
    return {Outfit = name, Pack = 'Pack ' .. name, Author = 'BagOfPopcorn', Origin = origin, Slot = 'FullOutfit',
        Mesh = '/Game/S.S', Whole = true, CharacterID = who, Pieces = {}}
end
local function head(slot, name, origin)
    return {Outfit = name, Pack = 'p', Origin = origin, Slot = slot, Mesh = '/Game/H.H', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end
local function with(fn)
    Fits.BY_ID, Fits.PACKS = {}, {['c.sexy'] = suit('SexyArmor', 'custom'), ['SB.s1'] = suit('S1', 'original'),
        ['c.lily'] = suit('Cindy', 'custom', 'LILY'), ['c.hair'] = head('Hair', 'Long', 'custom'),
        ['SB.h1'] = head('Hair', 'Bob', 'original'), ['c.ear'] = head('EarringL', 'Hoop', 'custom'),
        ['c.glass'] = head('Glasses', 'Shades', 'custom')}
    local m = Model.new({slots = Slots, fits = Fits, installed = function() return true end})
    local good, why = pcall(fn, m)
    Fits.use(nil)
    if not good then error(why, 0) end
end
local function none() return nil end
-- The text the closet's own list row shows for fit in kind's list (closet/equip/rows.lua).
local function row_text(m, kind, fit)
    for _, r in ipairs(Rows.list(m, kind, {words = WORDS, choices = {}})) do if r.fit == fit then return r.text end end
end

return run('sb_tile', {
    -- The map of SB's tiles to the closet's kinds, each kind one of Rows.SLOTS.
    each_sb_tile_has_a_closet_kind = function()
        local n = 0
        for tile, kind in pairs(SbTile.KIND) do
            n = n + 1
            ok(tile:find('^WB_Equip_LookButton%d$'), tile) ok(Rows.SLOTS[kind], kind)
        end
        eq(n, 7)
        eq(SbTile.KIND.WB_Equip_LookButton1, 'suit') eq(SbTile.KIND.WB_Equip_LookButton7, 'hair')
        eq(SbTile.KIND.WB_Equip_LookButton4, 'drone') eq(SbTile.KIND.WB_Equip_LookButton5, 'lily')
        eq(SbTile.KIND.WB_Equip_LookButton6, 'adam')
    end,
    -- The game check: SB's suit tile named SB's 'Keyhole Suit' over the closet's pack outfit.
    the_suit_tile_names_the_closets_suit = function()
        with(function(m)
            local got = SbTile.text('WB_Equip_LookButton1', {{fit = 'c.sexy'}}, none, m, WORDS)
            same(got, {text = 'SexyArmor', line = 'Pack SexyArmor / BagOfPopcorn'})
            eq(got.text, row_text(m, 'suit', 'c.sexy'), 'the list row text')
            same(SbTile.text('WB_Equip_LookButton1', {{fit = 'SB.s1'}}, none, m, WORDS).text, 'S1 (preview only)',
                'a stock suit as its preview row')
            eq(SbTile.text('WB_Equip_LookButton1', {{fit = 'c.hair'}}, none, m, WORDS), nil, 'no suit worn')
            eq(SbTile.text('WB_Equip_LookButton1', {}, none, m, WORDS), nil, 'nothing worn')
            eq(SbTile.text('Presets', {{fit = 'c.sexy'}}, none, m, WORDS), nil, 'not an SB tile')
        end)
    end,
    -- Hair, earring and face: the model's tile of the fit in the kind's slots; a choice's own slots count.
    head_tiles_name_the_closets_piece = function()
        with(function(m)
            local worn = {{fit = 'c.sexy'}, {fit = 'c.hair'}, {fit = 'c.ear'}, {fit = 'c.glass'}}
            eq(SbTile.text('WB_Equip_LookButton7', worn, none, m, WORDS).text, 'Long')
            eq(SbTile.text('WB_Equip_LookButton7', worn, none, m, WORDS).text, row_text(m, 'hair', 'c.hair'))
            eq(SbTile.text('WB_Equip_LookButton3', worn, none, m, WORDS).text, 'Hoop')
            eq(SbTile.text('WB_Equip_LookButton2', worn, none, m, WORDS).text, 'Shades')
            eq(SbTile.text('WB_Equip_LookButton7', {{fit = 'SB.h1'}}, none, m, WORDS).text, 'Bob (preview only)')
            eq(SbTile.text('WB_Equip_LookButton7', {{fit = 'c.sexy', slots = {'Hair'}}}, none, m, WORDS), nil,
                'a suit worn in the Hair slot has no hair tile')
            eq(SbTile.text('WB_Equip_LookButton3', {{fit = 'c.sexy'}}, none, m, WORDS), nil, 'no earring worn')
        end)
    end,
    -- A comrade's tile: its own closet choice (the studio's), never EVE's.
    comrade_tiles_name_the_comrades_own_fit = function()
        with(function(m)
            local function worn(kind) return kind == 'lily' and 'c.lily' or nil end
            eq(SbTile.text('WB_Equip_LookButton5', {{fit = 'c.sexy'}}, worn, m, WORDS).text, 'Cindy')
            eq(SbTile.text('WB_Equip_LookButton5', {{fit = 'c.sexy'}}, worn, m, WORDS).text,
                row_text(m, 'lily', 'c.lily'))
            eq(SbTile.text('WB_Equip_LookButton6', {{fit = 'c.sexy'}}, worn, m, WORDS), nil, "Adam: EVE's suit not his")
        end)
    end,
    -- A suit's text never builds the model's rows (each fit sorted, a row each); the same fit asked again (the page's
    -- rest write each List.QUIET s) gives the same answer.
    the_same_fit_reads_no_model_rows_again = function()
        with(function(m)
            local rows, n = m.rows, 0
            m.rows = function(...) n = n + 1; return rows(...) end
            local a = SbTile.text('WB_Equip_LookButton1', {{fit = 'c.sexy'}}, none, m, WORDS)
            local b = SbTile.text('WB_Equip_LookButton1', {{fit = 'c.sexy'}}, none, m, WORDS)
            eq(a, b) eq(n, 0)
        end)
    end,
})
