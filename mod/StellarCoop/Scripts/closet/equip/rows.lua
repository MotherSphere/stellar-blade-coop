-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the rows we add after SB's own rows in its Nano Suit, Hair and Earring
-- lists and on Lily's Clothes list. Pure Lua, no engine calls: closet/ui/model.lua's rows and tiles, in SB's
-- order, with their text.
--
-- Rows.list(model, kind, o) -> {{id, text, icon, fit | action, worn, fav, display}, ...}
--   kind  'suit', 'lily', 'hair' or 'earring'
--   o     {filter='all'|'stock'|'custom' (default 'all'), owned={[ItemAlias name]=true} (the items SB's list holds, by
--         item row or equipment alias: a stock suit, hair or earring in it gets no row, SB shows it),
--         is_fav=function(fit)->bool, choices={[slot]=fit} (the worn choices), words=closet.equip's language table,
-- --         sort_row=text (a row of the action sort after it, in 'all' and 'stock': the mouse path into the closet's
--         sorts on SB's Nano Suit list)}
-- No preset rows: presets live only on the Presets page (closet/equip/page_model.lua's region_rows('presets')).
-- The filter is the closet's sort on SB's Nano Suit list (closet/equip/page.lua): 'all' (SB's own sorts) every row of
-- ours; 'stock' only the base-game suits SB does not own (SB's own rows show beside them); 'custom' only the custom
-- outfits (shown in the closet's own list over SB's hidden one). model must be built with no filter (or 'all').
-- A stock row SB does not own has display = true (shown for preview only). Ids: 'custom:<fit>', 'stock:<fit>',
-- 'pack:<fit>' (a hair, ponytail or earring pack fit), 'sort' (with sort_row), 'make_thumbs', 'clear_thumbs', 'reset'. A row of an action carries action=<that name>.
local Fits = require('closet.fits')
local Rows = {}

Rows.FILTERS = {'all', 'stock', 'custom'}
-- The slots whose choice marks a row as worn.
Rows.SLOTS = {suit = {'FullOutfit'}, lily = {'FullOutfit'}, hair = {'Hair', 'Ponytail', 'PonytailShort'},
    earring = {'EarringL'}, face = {'Glasses'}}
-- A pack fit's CharacterID (closet/cns_import.lua): EVE's Nano Suit list and Lily's Clothes list share FullOutfit.
local function who(fit) return (Fits.get(fit) or {}).CharacterID or 'EVE' end

-- A stock fit's ItemAlias name: its fit id without the 'SB.' of closet/suits.lua and closet/head/stock.lua.
local function alias(fit) return (fit:gsub('^SB%.', '')) end

function Rows.list(model, kind, o)
    local words, owned, choices = o.words, o.owned or {}, o.choices or {}
    local show, is_fav = o.filter or 'all', o.is_fav or function() return false end
    local all = show == 'all'
    local worn = {}
    for _, slot in ipairs(Rows.SLOTS[kind]) do
        if choices[slot] then worn[choices[slot]] = true end
    end
    local out = {}
    local function add(row) out[#out + 1] = row return row end
    local function action(name, text) add({id = name, text = text, action = name}) end
    local function fit_row(prefix, fit, text, row)
        row = row or {}
        row.id, row.fit, row.worn = prefix .. ':' .. fit, fit, worn[fit] or nil
        row.text = row.display and text .. ' ' .. words.stock or text
        local f = Fits.get(fit) or {}
        row.icon = f.Image
        if f.Description and f.Description ~= '' then row.line = f.Description end
        return add(row)
    end
    -- A stock row SB's own list holds is skipped (SB shows it).
    -- SB's ItemAlias may be the item row (the fit id) or the equipment alias (fit.Alias): either one counts.
    local function has_owned(fit)
        return (kind == 'suit' or kind == 'lily' or kind == 'hair' or kind == 'earring')
            and (owned[alias(fit)] or owned[(Fits.get(fit) or {}).Alias or false]) or false
    end

    if kind == 'suit' or kind == 'lily' then
        local want = kind == 'lily' and 'LILY' or 'EVE'
        local custom, stock = {}, {}
        for _, row in ipairs(model.rows('full')) do
            if row.filter then -- The model's filter row: no row (the sort is SB's control).
                if (all or show == 'stock') and o.sort_row then action('sort', o.sort_row) end
            elseif row.whole and who(row.whole) == want then
                local fav = is_fav(row.whole)
                if row.display then
                    if (all or show == 'stock') and not has_owned(row.whole) then
                        table.insert(stock, {row.whole, row, fav})
                    end
                elseif all or show == 'custom' then
                    table.insert(custom, {row.whole, row, fav})
                end
            end
        end
        -- Custom outfits after the sort row, stock suits after them, then the picture rows and Reset.
        for _, c in ipairs(custom) do
            fit_row('custom', c[1], c[2].outfit, {fav = c[3] or nil})
        end
        for _, c in ipairs(stock) do
            fit_row('stock', c[1], c[2].outfit, {display = true, fav = c[3] or nil})
        end
        if all then
            action('make_thumbs', words.make_thumbs)
            action('clear_thumbs', words.clear_thumbs)
            action('reset', words.reset)
        end
        return out
    end

    -- Face Decorations (SlotType 6): no extra rows. The page watches SB's worn alias and drops our Glasses overlay.
    if kind == 'face' then return out end

    -- Hair and earring: the pack fits of each slot, then the stock hairs SB does not own.
    local stock = {}
    for _, slot in ipairs(Rows.SLOTS[kind]) do
        for _, t in ipairs(model.tiles(slot)) do
            if t.fit then
                if t.display then
                    -- shortcut: the empty-mesh stock fit (SB.Ponytail_None) has nothing to preview, it gets no row.
                    local fit = Fits.get(t.fit)
                    if fit and fit.Mesh ~= '' and not has_owned(t.fit) then table.insert(stock, t) end
                else
                    fit_row('pack', t.fit, t.name)
                end
            end
        end
    end
    for _, t in ipairs(stock) do fit_row('stock', t.fit, t.name, {display = true}) end
    return out
end

return Rows
