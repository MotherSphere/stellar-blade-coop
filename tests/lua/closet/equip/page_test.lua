-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's controller (closet/equip/page.lua) over a fake list, salon, studio, dress and presets, the real
-- model, rows and fits: hover previews on the studio, select wears by pad, key and click, R3 and F mark a favourite,
-- an SB equip drops only that list's closet choice, a rebuild or sort is not an SB equip, the page ticks and stops the
-- wiring's instances. Choices are compared by slot ({[slot]=fit}).
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
local Fits = require('closet.fits')
local Slots = require('closet.slots')
local Model = require('closet.ui.model')
local Rows = require('closet.equip.rows')
local EquipPage = require('closet.equip.page')
EquipPage.TICK = 0 -- Every test tick reads the list.

local function suit(name)
    return {Outfit = name, Pack = 'p', Origin = 'custom', Slot = 'FullOutfit', Mesh = '/Game/S.S', Whole = true,
        Pieces = {}}
end
local function head(slot, name)
    return {Outfit = name, Pack = 'p', Origin = 'custom', Slot = slot, Mesh = '/Game/H.H', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end
Fits.BY_ID, Fits.PACKS = {}, {x = suit('X'), y = suit('Y'), h = head('Hair', 'H'), h2 = head('Hair', 'H2'),
    e = head('EarringL', 'E')}

-- Choices -> {[slot]=fit}; nil stays nil.
local function map(c)
    if not c then return nil end
    local out = {}
    for _, x in ipairs(c) do
        if x.slots then for _, s in ipairs(x.slots) do out[s] = x.fit end else out[Fits.get(x.fit).Slot] = x.fit end
    end
    return out
end
-- {[slot]=fit} -> choices (whole fits).
local function list_of(m)
    local out = {}
    for _, fit in pairs(m) do out[#out + 1] = {fit = fit} end
    table.sort(out, function(a, b) return a.fit < b.fit end)
    return out
end
-- A row as Rows gives it, by id.
local function row(id)
    local kind, rest = id:match('^(%a+):(.+)$')
    if kind == 'preset' then return {id = id, preset = tonumber(rest), fit = 'x'} end
    if kind then return {id = id, fit = rest, display = kind == 'stock' or nil} end
    return {id = id, action = id}
end

-- A page over fakes. w: the worn look {[slot]=fit}.
local function make(w)
    local s = {worn = list_of(w or {}), wears = {}, offs = 0, page = 1, bits = 0, held = 0, logs = {},
        favs = {}, fav_calls = {}, saves = {}, preset_wears = {}, thumbs = {}, preset_choices = {}, selects = {},
        holds = {}}
    -- The list: SB's n rows then ours (s.rows); s.at the engine index under the cursor; s.kind its kind.
    local L = {n = 3, rows = {}, at = 0, kind = 'suit', alias = 'BS_01', wi = 0, ticks = 0, stops = 0, refreshes = 0}
    function L.tick() L.ticks = L.ticks + 1; return L.kind end
    function L.hovered()
        local r = L.at >= L.n and L.rows[L.at - L.n + 1]
        if r then return r, L.at end
        return nil, L.at
    end
    function L.selected() return (L.hovered()) end -- The pad's selection: the fake's cursor.
    function L.worn_alias() return L.alias, L.wi end
    function L.refresh() L.refreshes = L.refreshes + 1 end
    function L.select_id(id) s.selects[#s.selects + 1] = id end
    function L.mark(prop, fn) for _, r in ipairs(L.rows) do r[prop] = fn(r) end end
    function L.stop() L.stops = L.stops + 1 end
    -- On our row: L.on('custom:x').
    function L.on(id)
        L.rows = {row(id)}
        L.at = L.n
        return L.rows[1]
    end
    function L.sb() L.at = 1 end
    local S = {up = false, sel = nil, alias = 'HR_01', ticks = 0, stops = 0, forgets = 0, marks = 0}
    function S.tick() S.ticks = S.ticks + 1 end
    function S.shown() return S.up end
    function S.hovered() return S.sel end -- The mouse's entry or the selection: tests set S.sel.
    function S.selected() return S.sel end
    function S.worn_alias() if S.up then return S.alias end end
    function S.mark(prop, fn) S.marks = S.marks + 1; if S.sel then S.sel[prop] = fn(S.sel) end end
    function S.forget() S.forgets = S.forgets + 1 end
    function S.stop() S.stops = S.stops + 1 end
    local ST = {shown = nil, ticks = 0, stops = 0, forgets = 0}
    function ST.show(c) ST.shown = c; return true end
    function ST.showing() return ST.shown end
    function ST.tick() ST.ticks = ST.ticks + 1 end
    function ST.forget() ST.shown = nil; ST.forgets = ST.forgets + 1 end
    function ST.stop() ST.stops = ST.stops + 1; ST.shown = nil end
    local D = {}
    function D.choices() return s.worn end
    function D.wear(c) s.wears[#s.wears + 1] = c; s.worn = c; return true, 'worn' end
    function D.off() s.offs = s.offs + 1; s.worn = {}; return true end
    local P = {}
    function P.fav(fit) s.fav_calls[#s.fav_calls + 1] = fit; s.favs[fit] = not s.favs[fit]; return true end
    function P.is_fav(fit) return s.favs[fit] == true end
    function P.save(name) s.saves[#s.saves + 1] = name == nil and 'nil' or name; return 1 end
    function P.wear(n) s.preset_wears[#s.preset_wears + 1] = n; return true end
    function P.choices(n) return s.preset_choices[n] end
    local TH = {run = function() s.thumbs[#s.thumbs + 1] = 'run' end,
        clear = function() s.thumbs[#s.thumbs + 1] = 'clear' end}
    local model = Model.new({slots = Slots, fits = Fits, installed = function() return true end})
    local p = EquipPage.new({list = L, salon = S, studio = ST, model = model, rows = Rows, closet = D, presets = P,
        thumbs = TH, pause_page = function() return s.page end, pad_bits = function() return s.bits end,
        dpad_held = function() return s.held end, log = function(m) s.logs[#s.logs + 1] = m end,
        pause_hold = function(n) s.holds[#s.holds + 1] = n; return s.hold_answer or 'set' end})
    return p, s, L, S, ST
end
local function count(lines, needle)
    local n = 0
    for _, l in ipairs(lines) do if l == needle then n = n + 1 end end
    return n
end

-- The last level handed to M.pause_hold, or nil.
local function held(s) return s.holds[#s.holds] end

return run('page', {
    -- The native hold (main/boot.lua's M.pause_hold) goes back to 0 on forget, stop, the menu closing and a tab change.
    forget_drops_the_hold = function()
        local p, s, _, S = make({})
        p.tick()
        eq(held(s), 0, 'the first tick sends 0: a Lua reload leaves no hold')
        p.hold(1) eq(held(s), 1)
        p.tick() eq(held(s), 1, 'kept while the page shows') eq(#s.holds, 2, 'sent once')
        p.forget() eq(held(s), 0, 'forget')
        p.hold(1) p.stop() eq(held(s), 0, 'stop')
        p.tick() p.hold(1)
        s.page, S.up = nil, false
        p.tick() eq(held(s), 0, 'the menu closed')
        s.page = 1
        p.tick() p.hold(1)
        s.page = 2
        p.tick() eq(held(s), 0, 'another tab')
    end,
    -- On our salon tile Confirm and the triggers reach only Lua: hold 3 (pick). SB's Back (B, Esc) still leaves the
    -- salon: the page does not take it and pick passes Cancel. On SB's tiles SB's Apply, dyes and Back work: hold 0.
    the_salon_holds_on_our_tile = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        eq(held(s), 3, 'our tile')
        eq(p.pad('select'), true) eq(p.key('select'), true) eq(#s.wears, 2, 'Confirm wears ours')
        eq(p.pad('back'), false, 'B reaches SB') eq(p.key('back'), false, 'Esc reaches SB')
        S.sel = nil; p.tick()
        eq(held(s), 0, 'an SB tile')
        S.sel = row('pack:h2'); p.tick() eq(held(s), 3)
        S.up = false; p.tick()
        eq(held(s), 0, 'the salon went down')
    end,
    our_list_row_holds_pick = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        eq(held(s), 3, 'our row')
        eq(p.pad('back'), false, 'B reaches SB') eq(p.key('back'), false, 'Esc reaches SB')
        L.sb(); p.tick()
        eq(held(s), 0, 'an SB row')
        L.on('custom:x'); p.tick() eq(held(s), 3)
        L.kind = nil; p.tick()
        eq(held(s), 0, 'the grid')
    end,
    the_salon_is_known_only_by_shown = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, false
        S.sel = row('pack:h2')
        for _ = 1, 3 do p.tick() end
        for _, n in ipairs(s.holds) do eq(n, 0, 'no hold without salon.shown()') end
    end,
    -- The level is read every frame (the list and salon reads keep their 0.1 s pace): a Confirm in the frame after a
    -- move onto our tile or row is already held.
    the_hold_follows_the_cursor_every_frame = function()
        EquipPage.TICK = 100
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        p.tick() eq(held(s), 0)
        S.sel = row('pack:h2'); p.tick()
        eq(held(s), 3, 'the next frame, inside the 0.1 s pace')
        eq(p.pad('select'), true)
        local q, t, L2 = make({})
        q.tick() eq(held(t), 0)
        L2.on('custom:x'); q.tick()
        eq(held(t), 3, 'our list row the next frame')
        EquipPage.TICK = 0
    end,
    -- An error in the page's reads drops the hold (SB's Confirm and Cancel work again) and logs one line.
    a_tick_error_drops_the_hold = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick() eq(held(s), 3)
        S.selected = function() error('salon gone') end
        p.tick() p.tick()
        eq(held(s), 0, 'hold dropped')
        local n = 0
        for _, l in ipairs(s.logs) do if l:find('salon gone', 1, true) then n = n + 1 end end
        eq(n, 1, 'one line')
    end,
    an_off_answer_is_logged_once = function()
        local p, s, L, S = make({})
        s.hold_answer = 'off'
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        S.sel = nil; p.tick()
        eq(count(s.logs, 'equip: the native hold is off: SB gets every action'), 1)
    end,
    hover_previews_our_row = function()
        local p, _, L, _, ST = make({Hair = 'h'})
        L.on('custom:x'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h'}, 'our row')
        L.sb(); p.tick()
        same(map(ST.showing()), {Hair = 'h'}, 'an SB row: the kept head')
    end,
    an_sb_row_shows_sbs_piece_under_the_kept_head = function()
        local p, _, L, _, ST = make({FullOutfit = 'x', Hair = 'h'})
        L.sb(); L.wi = 0; p.tick()
        same(map(ST.showing()), {Hair = 'h'}, 'another SB row: the custom suit off')
        L.at = 0; p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h'}, 'SB\'s worn row: the worn look')
    end,
    the_grid_shows_the_worn_look = function()
        local p, _, L, _, ST = make({FullOutfit = 'x'})
        L.kind = nil; p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'state 1')
    end,
    nothing_worn_gives_sbs_look = function()
        local p, _, L, _, ST = make({})
        L.on('custom:x'); p.tick()
        L.sb(); p.tick()
        eq(ST.showing(), nil, 'SB\'s own look back')
    end,
    select_wears_by_pad_key_and_click = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        eq(p.pad('select'), true, 'pad: ours') eq(#s.wears, 1)
        same(map(s.wears[1]), {FullOutfit = 'x'})
        eq(L.rows[1].Equiped, true, 'the row says worn')
        L.on('custom:y'); p.tick()
        eq(p.key('select'), true, 'key: ours') eq(#s.wears, 2)
        same(map(s.wears[2]), {FullOutfit = 'y'})
        -- Mouse: the same row before and after the click wears it.
        L.on('custom:x'); p.tick()
        eq(p.click('left'), true) eq(#s.wears, 3)
        -- A click that changes the row only hovers.
        L.on('custom:y')
        eq(p.click('left'), true, 'our row: ours') eq(#s.wears, 3, 'no wear')
    end,
    select_on_an_sb_row_is_not_ours = function()
        local p, s, L = make({})
        L.sb(); p.tick()
        eq(p.pad('select'), false) eq(p.key('select'), false) eq(p.click('left'), false) eq(#s.wears, 0)
    end,
    a_display_row_wears_it = function()
        local p, s, L = make({})
        L.on('stock:y'); p.tick()
        eq(p.pad('select'), true) same(map(s.wears[1]), {FullOutfit = 'y'})
    end,
    close_keeps_the_worn_look = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y'}, 'previewed')
        p.forget()
        for _, c in ipairs(s.wears) do ok(map(c).FullOutfit ~= 'y', 'y never worn') end
        eq(ST.showing(), nil)
    end,
    a_forget_shows_again_on_the_next_tick = function()
        local p, _, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        p.forget(); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y'}, 'shown again after forget')
    end,
    a_tab_change_forgets = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        s.page = 2; p.tick()
        eq(ST.forgets, 1, 'forget ran') eq(ST.showing(), nil) eq(p.shown(), false)
        p.tick()
        eq(ST.forgets, 1, 'once, not each tick')
    end,
    sb_equip_drops_only_the_suit = function()
        local p, s, L = make({FullOutfit = 'x', Hair = 'h'})
        L.alias = 'BS_01'; p.tick()
        L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {Hair = 'h'})
        p.tick()
        eq(#s.wears, 1, 'once')
    end,
    an_sb_equip_after_a_gap_drops_the_suit = function()
        local p, s, L = make({FullOutfit = 'x', Hair = 'h'})
        L.alias = 'BS_01'; p.tick()
        L.alias = nil; p.tick()
        L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {Hair = 'h'})
    end,
    an_sb_earring_equip_from_none_drops_the_pack_earring = function()
        local p, s, L = make({FullOutfit = 'x', EarringL = 'e'})
        L.kind, L.alias = 'earring', nil; p.tick()
        L.alias = 'BS_E'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    sb_hair_equip_from_none_drops_the_pack_hair = function()
        local p, s, L, S = make({FullOutfit = 'x', Hair = 'h'})
        L.kind, S.up, S.alias = nil, true, nil
        p.tick()
        S.alias = 'HR_02'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    sb_equip_with_nothing_left_takes_the_look_off = function()
        local p, s, L = make({FullOutfit = 'x'})
        p.tick(); L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 1)
    end,
    sb_equip_with_no_closet_suit_does_nothing = function()
        local p, s, L = make({Hair = 'h'})
        p.tick(); L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    sb_hair_equip_drops_the_pack_hair = function()
        local p, s, L, S = make({FullOutfit = 'x', Hair = 'h'})
        L.kind, S.up = nil, true
        S.alias = 'HR_01'; p.tick()
        S.alias = 'HR_02'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    a_salon_rebuild_is_not_an_sb_equip = function()
        local p, s, L, S = make({Hair = 'h'})
        L.kind, S.up = nil, true
        p.tick(); p.tick() -- A rebuild keeps the worn alias.
        S.up = false; p.tick()
        S.up, S.alias = true, 'HR_02'; p.tick(); p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    salon_hover_previews_our_tile = function()
        local p, _, L, S, ST = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('stock:h2'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h2'}, 'our tile')
        S.sel = nil; p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'an SB tile: the kept suit')
    end,
    -- The mouse moves only the hovered entry (salon.hovered), not the TileView's selection: it still previews and a
    -- click wears.
    salon_mouse_hover_previews_and_a_click_wears = function()
        local p, s, L, S, ST = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.selected = function() return nil end
        S.sel = row('pack:h2'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h2'}, 'the mouse on our tile')
        eq(p.click('left'), true) eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'h2'})
    end,
    salon_select_wears_by_pad_key_and_click = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        eq(p.pad('select'), true) eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'h2'})
        eq(S.sel.Equiped, true, 'the tile says worn')
        S.sel.Equiped = nil
        eq(p.key('select'), true) eq(#s.wears, 2) eq(S.sel.Equiped, true)
        S.sel.Equiped = nil
        p.tick()
        eq(p.click('left'), true) eq(#s.wears, 3) eq(S.sel.Equiped, true)
        eq(S.marks, 3, 'only the prop write on the grid')
    end,
    salon_sb_tile_is_not_ours = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        p.tick()
        eq(p.pad('select'), false) eq(p.key('select'), false) eq(p.click('left'), false) eq(#s.wears, 0)
    end,
    the_page_ticks_the_salon = function()
        local p, _, _, S = make({})
        p.tick() eq(S.ticks, 1)
        p.stop() eq(S.stops, 1)
    end,
    the_page_ticks_the_wiring_instances = function()
        local p, _, L, _, ST = make({})
        p.tick() eq(L.ticks, 1) eq(ST.ticks, 1)
        p.stop() eq(L.stops, 1) eq(ST.stops, 1)
    end,
    a_stop_that_raises_stops_the_others = function()
        local p, s, L, S, ST = make({})
        L.stop = function() error('list raised') end
        p.stop()
        eq(S.stops, 1) eq(ST.stops, 1) has(s.logs, 'list raised')
    end,
    a_rebuild_or_sort_is_not_an_sb_equip = function()
        local p, s, L = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        L.alias = nil; p.tick() -- Mid-rebuild: no worn row read.
        L.alias = 'BS_01'
        L.rows = {row('custom:y')}; L.at = 0; p.tick() -- Rebuilt and sorted: the same worn alias.
        L.kind, L.alias = 'hair', 'HR_02'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    filter_cycles_by_pad_and_key = function()
        local p, s, L = make({})
        eq(p.filter(), 'all')
        L.on('filter'); p.tick()
        eq(p.pad('select'), true) eq(p.filter(), 'favourites')
        eq(p.key('select'), true) eq(p.filter(), 'original')
        eq(L.refreshes, 2)
        p.tick()
        same(s.selects, {'filter'}, 'after the refill the selection is back on the filter row')
        p.tick()
        same(s.selects, {'filter'}, 'once')
    end,
    favourite_by_pad_and_key = function()
        local p, s, L = make({})
        L.on('custom:x')
        s.bits = 0; p.tick()
        s.bits = 4; p.tick()
        same(s.fav_calls, {'x'}) eq(L.rows[1].bFavorites, true) eq(L.refreshes, 0, 'filter all: marked, no refill')
        p.tick()
        eq(#s.fav_calls, 1, 'held: no second press')
        eq(p.key('fav'), true) same(s.fav_calls, {'x', 'x'})
        L.sb(); s.bits = 0; p.tick(); s.bits = 4; p.tick()
        eq(p.key('fav'), false) eq(#s.fav_calls, 2, 'an SB row: no call')
    end,
    -- Under the Favourites filter a favourite changes which rows show: refilled, the selection back on its row.
    a_favourite_under_the_favourites_filter_refills = function()
        local p, s, L = make({})
        L.on('filter'); p.tick()
        p.key('select')
        eq(p.filter(), 'favourites')
        L.on('custom:x'); p.tick()
        local n = L.refreshes
        eq(p.key('fav'), true) eq(L.refreshes, n + 1)
        p.tick()
        eq(s.selects[#s.selects], 'custom:x', 'the selection kept')
    end,
    a_favourite_needs_a_custom_outfit = function()
        local p, s, L = make({})
        L.on('stock:y'); p.tick()
        eq(p.key('fav'), false) eq(#s.fav_calls, 0)
    end,
    a_preset_row_previews_the_whole_preset = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        s.preset_choices[1] = {{fit = 'y'}, {fit = 'h2', slots = {'Hair'}}}
        L.on('preset:1'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y', Hair = 'h2'}, 'the preset with its hair')
        s.preset_choices[1] = nil
        L.on('preset:1'); p.forget(); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'no choices from presets: the worn look')
    end,
    a_preset_row_wears_it = function()
        local p, s, L = make({})
        L.on('preset:1'); p.tick()
        eq(p.pad('select'), true) same(s.preset_wears, {1})
        eq(p.key('select'), true) same(s.preset_wears, {1, 1})
    end,
    save_preset_saves = function()
        local p, s, L = make({})
        L.on('save_preset'); p.tick()
        eq(p.pad('select'), true) same(s.saves, {'nil'})
        eq(p.key('select'), true) same(s.saves, {'nil', 'nil'})
        eq(L.refreshes, 2, 'the presets changed: our rows again')
    end,
    make_and_clear_wait_for_their_tasks = function()
        local p, s, L = make({})
        L.on('make_thumbs'); p.tick()
        eq(p.pad('select'), true) eq(p.key('select'), true)
        eq(count(s.logs, 'make_thumbs: needs Task 10'), 2) same(s.thumbs, {})
        L.on('clear_thumbs'); p.tick()
        eq(p.pad('select'), true) eq(p.key('select'), true)
        eq(count(s.logs, 'clear_thumbs: needs Task 7b'), 2) same(s.thumbs, {})
        L.on('reset'); p.tick()
        eq(p.pad('select'), true) eq(count(s.logs, 'reset: needs Task 7b'), 1)
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    off_the_page_nothing_is_ours = function()
        local p, s, L = make({})
        s.page = 2
        L.on('custom:x'); p.tick()
        eq(p.shown(), false)
        for _, w in ipairs({'select', 'back', 'up', 'down', 'left', 'right', 'menu'}) do
            eq(p.pad(w), false, 'pad ' .. w)
        end
        for _, w in ipairs({'select', 'back', 'up', 'down', 'left', 'right', 'fav'}) do
            eq(p.key(w), false, 'key ' .. w)
        end
        eq(p.click('left'), false) eq(p.click('right'), false) eq(#s.wears, 0)
    end,
    back_with_no_page_is_not_ours = function()
        local p, _, L = make({})
        L.on('custom:x'); p.tick()
        eq(p.pad('back'), false) eq(p.key('back'), false) eq(p.click('right'), false)
    end,
    a_stick_right_opens_nothing = function()
        local p, s, L, _, ST = make({})
        L.on('custom:x'); p.tick()
        local shows = ST.shown
        eq(p.pad('right'), true, 'swallowed') eq(p.pad('left'), true)
        eq(count(s.logs, 'colour: needs Task 7b'), 0) eq(#s.wears, 0) eq(ST.shown, shows)
        s.held = 0; p.tick()
        s.held = 3; p.tick()
        eq(count(s.logs, 'colour: needs Task 7b'), 1, 'one D-pad Right press')
        p.tick() p.tick() p.tick()
        eq(count(s.logs, 'colour: needs Task 7b'), 1, 'held: nothing more')
        eq(p.key('right'), true, 'the Right arrow')
        eq(count(s.logs, 'colour: needs Task 7b'), 2)
    end,
})
