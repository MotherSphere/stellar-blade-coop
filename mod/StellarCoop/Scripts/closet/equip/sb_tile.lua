-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the closet's worn fit named on SB's own tile. SB's detail panel on its
-- suit tile showed SB's worn suit ('Keyhole Suit') while the closet dressed EVE in a pack outfit (game check, a photo
-- Schizo took). closet/equip/page.lua writes this text in SB's texts' place while SB's tile is focused or hovered
-- (closet/equip/buttons.lua's sb_tile). Pure Lua, no engine calls.
-- SbTile.text(tile, choices, comrade_worn, model, words) -> {text, line}|nil
--   tile          SB's tile name (SbTile.KIND's keys)
--   choices       the closet's worn choices ({{fit, slots}, ...}, closet/equip/page.lua's worn())
--   comrade_worn  fn(kind) -> the fit a comrade wears by the closet (closet/equip/studio.lua's comrade_worn)
--   model, words  closet/ui/model.lua's model (built with no filter) and closet.equip's language table
-- text is the one the closet's own list row shows for that fit (closet/equip/rows.lua's fit_row), line its pack line
-- (closet/equip/list.lua's List.line). nil when the closet wears nothing of its own in the tile's slots: SB's own item
-- text stays.
local Fits = require('closet.fits')
local Rows = require('closet.equip.rows')
local Comrades = require('closet.equip.comrades')
local SbTile = {}
local EMPTY = {} -- Never written: no choices.

-- SB's tile -> the closet's kind (Rows.SLOTS). closet/equip/buttons.lua's header: HorizontalBox_3 holds LookButton1
-- and 2, HorizontalBox_4 LookButton3 and 7 (SB's last Exterior row is 'Earring, Hair'); LookButton1's icon is the worn
-- suit's, LookButton3's the earring's [V P3 log tree]. closet/equip/comrades.lua: LookButton4 the Drone, LookButton5
-- Lily, LookButton6 Adam [V Ghidra 26123051: FUN_141dcffd0's binds]. closet/equip/list.lua's List.BUTTONS: 1 suit,
-- 2 face, 3 earring, LookButton7 the salon (hair).
-- LookButton2 = face comes from the row order (Nano Suit, Face Decorations, Earring, Hair) and List.BUTTONS. The game
-- check of ac43021d confirmed it: glasses worn, the Face Decorations tile logged WB_Equip_LookButton2 (face).
SbTile.KIND = {WB_Equip_LookButton1 = 'suit', WB_Equip_LookButton2 = 'face', WB_Equip_LookButton3 = 'earring',
    WB_Equip_LookButton7 = 'hair', WB_Equip_LookButton4 = 'drone', WB_Equip_LookButton5 = 'lily',
    WB_Equip_LookButton6 = 'adam'}

-- Whether choice c holds slot: its own slots, else its fit's Slot (a suit with none: FullOutfit), the rule of
-- closet/equip/page.lua's slots(c) with no table made.
local function holds(c, slot)
    if c.slots then
        for _, s in ipairs(c.slots) do if s == slot then return true end end
        return false
    end
    local f = Fits.get(c.fit)
    return (f and f.Slot or 'FullOutfit') == slot
end

-- The fit the closet wears in kind's slots: the first slot of Rows.SLOTS[kind] that a choice holds, the last choice
-- holding it (as page.lua's mark_worn); a comrade's own closet choice.
local function worn_fit(kind, choices, comrade_worn)
    if Comrades.is(kind) then return comrade_worn(kind) end
    for _, slot in ipairs(Rows.SLOTS[kind]) do
        local fit = nil
        for _, c in ipairs(choices or EMPTY) do if holds(c, slot) then fit = c.fit end end
        if fit then return fit end
    end
    return nil
end

-- The list row's text: a suit's or comrade's whole outfit (the Outfit of a fit model.rows('full') lists: Fits.all(),
-- every stock fit and each pack fit of no slot or FullOutfit), a head piece's model.tiles(slot) entry (its name); a
-- stock fit (origin original) with words.stock after it, as fit_row.
local function text_of(kind, fit, model, words)
    if kind == 'suit' or Comrades.is(kind) then
        local f = Fits.get(fit)
        if not (f and (Fits.BY_ID[fit] or f.Slot == nil or f.Slot == 'FullOutfit')) then return nil end
        return Fits.origin(fit) == 'original' and words.stock and f.Outfit .. ' ' .. words.stock or f.Outfit
    end
    for _, slot in ipairs(Rows.SLOTS[kind]) do
        for _, t in ipairs(model.tiles(slot)) do
            if t.fit == fit then return t.display and words.stock and t.name .. ' ' .. words.stock or t.name end
        end
    end
    return nil
end

-- The last answer, given again while the kind, fit, its Fits entry, model and words stay (the page asks again each
-- List.QUIET s on the same tile: no model rows made then).
local last = {}
function SbTile.text(tile, choices, comrade_worn, model, words)
    local kind = SbTile.KIND[tile]
    if not kind then return nil end
    local fit = worn_fit(kind, choices, comrade_worn)
    if not fit then return nil end
    local f = Fits.get(fit)
    if last.kind == kind and last.fit == fit and last.f == f and last.model == model and last.words == words then
        return last.out
    end
    local text = text_of(kind, fit, model, words or {})
    local out = text and {text = text, line = f and Fits.pack_line(f, fit) or ''} or nil
    last = {kind = kind, fit = fit, f = f, model = model, words = words, out = out}
    return out
end

return SbTile
