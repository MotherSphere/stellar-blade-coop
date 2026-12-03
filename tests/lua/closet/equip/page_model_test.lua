-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's sub-pages on the Equipment page (closet/equip/page_model.lua) over fake layers: the Colour and options
-- page (Global colours first, the outfit's sections, Reset this outfit), the preset page, the name page and the Yes/No
-- page. A change writes through its layer and shows the page's preview look on the studio.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
local T = require('ui.text')
local PageModel = require('closet.equip.page_model')
local Fits = require('closet.fits')
local Slots = require('closet.slots')
local Model = require('closet.ui.model')
local Buttons = require('closet.equip.buttons')

-- Model.options' answer for fit 'x': its header, a variant row, a section with one piece, Reset this outfit.
local OPTIONS = {x = {{header = 'X'}, {variant = true}, {section = 'Chest', toggles = {1}},
    {toggle = 1, name = 'Top', section = 'Chest', depth = 1}, {reset_fit = true}}}

local function make(list, cam)
    local s = {calls = {}, shows = {}, tells = {}, worn = {{fit = 'x'}, {fit = 'h', slots = {'Hair'}}}}
    local function log(x) s.calls[#s.calls + 1] = x end
    local options = {variant = function() return 1 end, get = function() return true end,
        set = function(_, _, key, v) log('options.set ' .. key .. ' ' .. tostring(v)); return true end,
        step = function() log('options.step'); return true end,
        cycle = function() log('options.cycle'); return true end,
        set_variant = function() log('options.set_variant'); return true end, choice = function() return 'pack' end,
        reset = function(fit) log('options.reset ' .. fit); return true end, off = function() log('options.off') end}
    s.on = {} -- The Global colour roles turned on.
    local colour = {get = function(r) return s.on[r] == true, {R = 0, G = 0, B = 0} end,
        turn = function(r, on) log('colour.turn ' .. r .. ' ' .. tostring(on)); s.on[r] = on; return true end,
        step = function(r, c, d) log('colour.step ' .. r .. ' ' .. c .. ' ' .. d); return true end,
        off = function() log('colour.off') end}
    s.lily_on = {} -- Lily's own palette's roles turned on.
    local lily_colour = {get = function(r) return s.lily_on[r] == true, {R = 0, G = 0, B = 0} end,
        turn = function(r, on) log('lily.turn ' .. r .. ' ' .. tostring(on)); s.lily_on[r] = on; return true end,
        step = function(r, c, d) log('lily.step ' .. r .. ' ' .. c .. ' ' .. d); return true end,
        off = function() log('lily.off') end}
    s.adam_on = {} -- Adam's own palette's roles turned on.
    local adam_colour = {get = function(r) return s.adam_on[r] == true, {R = 0, G = 0, B = 0} end,
        turn = function(r, on) log('adam.turn ' .. r .. ' ' .. tostring(on)); s.adam_on[r] = on; return true end,
        step = function(r, c, d) log('adam.step ' .. r .. ' ' .. c .. ' ' .. d); return true end,
        off = function() log('adam.off') end}
    local pm = PageModel.new({model = {options = function(fit) return OPTIONS[fit] or {} end}, options = options,
        colour = colour, lily_colour = lily_colour, comrade_colours = {adam = adam_colour}, shape = {off = function() log('shape.off') end},
        presets = {list = function() return list or {{n = 1, fit = 'x'}} end,
            wear = function(n) log('presets.wear ' .. n); if s.wear_fails then return false, 'gone' end return true end, delete = function(n) log('presets.delete ' .. n) end,
            overwrite = function(n) log('presets.overwrite ' .. n); return true end,
            rename = function(n, name) log('presets.rename ' .. n .. ' ' .. name); return true end,
            worn = function() return s.preset_worn end},
        thumbs = {clear = function() log('thumbs.clear'); return not s.clear_fails, 'busy now' end,
            running = function() return s.running end},
        dress = {off = function()
            log('dress.off')
            if s.dress_raises then error('no EVE') end
            return true
        end, choices = function() return s.worn end},
        words = function() return T.en end, studio = {show = function(c) s.shows[#s.shows + 1] = c; return true end,
            comrade = function(kind, fit)
                if kind == 'lily' then s.lilies = s.lilies or {}; s.lilies[#s.lilies + 1] = fit
                else s.comrades = s.comrades or {}; s.comrades[#s.comrades + 1] = kind .. ' ' .. fit end
            end,
            stock_tints = function() return s.tints end},
        tell = function(key) s.tells[#s.tells + 1] = key end, cam = cam,
        log = function(m) s.calls[#s.calls + 1] = 'log ' .. m end})
    s.options = options
    return pm, s
end
local function rows_of(pm)
    local out = {}
    for _, c in ipairs(pm.categories({})) do
        for _, sec in ipairs(c.sections) do for _, r in ipairs(sec.rows) do out[#out + 1] = r end end
    end
    return out
end
local function ids(pm)
    local out = {}
    for i, r in ipairs(rows_of(pm)) do out[i] = r.id end
    return out
end
local function owner(pm, id)
    for _, r in ipairs(rows_of(pm)) do
        if r.id == id then
            local m = pm.owner(r)
            m.point({}, r)
            assert(m.current({}) == r, id .. ' pointed')
            return m
        end
    end
    error('no row ' .. id)
end
local function change(pm, id, dir) return owner(pm, id).change({}, nil, dir) end
local function pick(pm, id) return owner(pm, id).select({}, 0, nil) end
local function count(list, x)
    local n = 0
    for _, v in ipairs(list) do if v == x then n = n + 1 end end
    return n
end
-- The name page's places as one string.
local function name_of(pm)
    local out = {}
    for i = 1, PageModel.PLACES do
        for _, r in ipairs(rows_of(pm)) do if r.id == 'c' .. i then out[i] = r.char end end
    end
    return table.concat(out)
end

-- A page model over the real closet/ui/model.lua: head pieces of each head slot (hairs, ponytails and an earring
-- among them), a hand outfit with a Chest piece; worn: the face f1. s.steps, s.shows count the shape and studio calls.
local function region_make()
    local function head(slot, name)
        return {Outfit = name, Pack = 'Pk', Origin = 'custom', Slot = slot, Mesh = '/Game/H.H', Whole = true,
            Pieces = {{Slot = slot, Name = name}}}
    end
    Fits.BY_ID = {top = {Outfit = 'Top', Pack = 'Pk', Origin = 'custom', Slot = 'FullOutfit', Mesh = '/Game/T.T',
        Pieces = {{Slot = 'Chest', Name = 'Top'}}}}
    Fits.PACKS = {}
    for _, slot in ipairs({'Face', 'Hair', 'Ponytail', 'PonytailShort', 'Eyes', 'EarringL', 'Glasses', 'Headwear',
        'Mask'}) do
        for i = 1, 2 do Fits.PACKS[slot .. i] = head(slot, slot .. ' ' .. i) end
    end
    local s = {steps = 0, shows = 0, worn = {{fit = 'Face1', slots = {'Face'}}}}
    local model = Model.new({slots = Slots, fits = Fits, installed = function() return true end})
    local pm = PageModel.new({model = model, words = function() return T.en end,
        shape = {rows = function() return {'Breasts', 'Hips'} end, get = function() return 30 end,
            step = function() s.steps = s.steps + 1; return true end},
        dress = {choices = function() return s.worn end},
        studio = {show = function() s.shows = s.shows + 1; return true end},
        presets = {list = function() return {} end}})
    return pm, s, model
end
local HAIRS = {Hair = true, Ponytail = true, PonytailShort = true, EarringL = true}

return run('page_model', {
    region_rows_lists_its_slots = function()
        local pm, _, model = region_make()
        local rows = pm.region_rows('head')
        local want, starts = {}, {}
        for _, slot in ipairs(Slots.in_menu('head')) do
            if not HAIRS[slot] then want[#want + 1] = 'none:' .. slot end
        end
        local at = {}
        for i, r in ipairs(rows) do
            ok(not r.header, 'no header row: SB draws it as a blank selected row')
            if r.none then starts[#starts + 1] = r.id; at[#at + 1] = i end
        end
        same(starts, want, 'Slots.in_menu order without hair and earring, each slot opened by its None row')
        same(starts, {'none:Face', 'none:Eyes', 'none:Glasses', 'none:Headwear', 'none:Mask'})
        for k, i in ipairs(at) do
            local n = rows[i]
            local name = T.en.closet.slots[n.slot]
            eq(n.text, name .. ': None') eq(n.line, T.en.closet.tabs.head)
            local tiles = model.tiles(n.slot)
            for j, tile in ipairs(tiles) do
                local r = rows[i + j - 1]
                eq(r.slot, n.slot)
                if not tile.none then eq(r.fit, tile.fit) eq(r.text, tile.name) eq(r.line, name .. ': Pk') end
            end
            eq(at[k + 1] or #rows + 1, i + #tiles, 'the next slot after the tiles')
        end
        eq(rows[2].worn, true, 'the worn face') eq(rows[1].worn, nil, 'None is not worn')
        local body = pm.region_rows('body')
        for _, r in ipairs(body) do
            ok(r.none or r.fit or r.id == 'shape', 'only slot rows and the Shape page row: ' .. r.id)
            ok(not r.id:find('^morph:'), 'no shape slider row')
        end
        eq(body[#body].id, 'shape') eq(body[#body].action, 'shape')
        Fits.BY_ID, Fits.PACKS = {}, nil
    end,
    no_region_has_hair = function()
        local pm = region_make()
        for _, id in ipairs(Buttons.REGIONS) do
            for _, r in ipairs(pm.region_rows(id)) do
                ok(not HAIRS[r.slot or ''], id .. ': ' .. r.id)
                ok(r.text ~= T.en.closet.slots.Hair and r.text ~= T.en.closet.slots.Ponytail, id .. ': ' .. r.id)
                ok(not (r.header and (r.id == 'slot:Hair' or r.id == 'slot:Ponytail' or r.id == 'slot:PonytailShort')),
                    r.id)
            end
        end
        Fits.BY_ID, Fits.PACKS = {}, nil
    end,
    open_shape_has_one_slider_per_shape_row = function()
        local pm, s = region_make()
        pm.open_shape()
        local rows = rows_of(pm)
        eq(#rows, 2) eq(rows[1].kind, 'slider') eq(rows[1].text, 'Breasts') eq(rows[1].shown, '30%')
        eq(rows[1].min, 0) eq(rows[1].max, 100)
        eq(rows[1].jump_step, 10, "a slider carries its step (Shape.STEP): a click or drag jumps to its place")
        eq(change(pm, 'morph:Breasts', 1), 'set')
        eq(s.steps, 1) eq(s.shows, 1, 'the worn look on the studio')
        eq(pm.categories({})[1].label, T.en.closet.options.shape)
        Fits.BY_ID, Fits.PACKS = {}, nil
    end,
    -- Hair parts: the Parts section reads 'Parts' (closet.options.parts), its rows toggle each part.
    a_hair_parts_section_is_named_parts = function()
        OPTIONS.hp = {{header = 'HP'}, {section = 'Parts', toggles = {1}},
            {toggle = 1, name = 'Headphones', section = 'Parts', depth = 1}, {reset_fit = true}}
        local pm, s = make()
        pm.open_outfit('hp', {{fit = 'hp', slots = {'Hair'}}})
        local cat
        for _, c in ipairs(pm.categories({})) do if c.id == 'section:Parts' then cat = c end end
        OPTIONS.hp = nil
        ok(cat, 'a Parts section') eq(cat.label, T.en.closet.options.parts) eq(T.en.closet.options.parts, 'Parts')
        local r = cat.sections[1].rows[2]
        eq(r.id, 'toggle:1') eq(r.text, 'Headphones')
        pm.owner(r).change(nil, nil, 1)
        ok(table.concat(s.calls, ' '):find('options.set toggle:1 false', 1, true), 'the part hidden')
    end,
    -- Game check of 6baae99f: hair parts made from mesh slots read 'Part 2 (Material #26)' ('Part 3' with no slot
    -- name); a pack's own toggle keeps its name.
    hair_parts_from_mesh_slots_read_part_n = function()
        OPTIONS.hp = {{header = 'HP'}, {section = 'Parts', toggles = {0, 1, 2}},
            {toggle = 0, name = 'Accessories', section = 'Parts', depth = 1},
            {toggle = 1, name = 'Material #26', section = 'Parts', depth = 1, part = 2},
            {toggle = 2, name = '', section = 'Parts', depth = 1, part = 3}, {reset_fit = true}}
        local pm = make()
        pm.open_outfit('hp', {{fit = 'hp', slots = {'Hair'}}})
        local cat
        for _, c in ipairs(pm.categories({})) do if c.id == 'section:Parts' then cat = c end end
        OPTIONS.hp = nil
        local rows = cat.sections[1].rows
        eq(rows[2].text, 'Accessories') eq(rows[3].text, 'Part 2 (Material #26)') eq(rows[4].text, 'Part 3')
        local n = 0
        for lang in ('ar da de en es-MX es fi fr it ja ko nl no pl pt-BR pt ru sv th tr zh-Hans zh-Hant'):gmatch('%S+') do
            local t = dofile('mod/StellarCoop/Scripts/ui/text/' .. lang .. '.lua')
            n = n + 1
            ok(t.closet.options.part:find('%d', 1, true), lang .. ' part')
            ok(t.closet.options.part_named:find('%d', 1, true) and t.closet.options.part_named:find('%s', 1, true),
                lang .. ' part_named')
        end
        eq(n, 22, 'every language file')
    end,
    global_colours_come_first = function()
        local pm = make()
        pm.open_outfit('x', {{fit = 'x'}})
        local cats = pm.categories({})
        eq(cats[1].id, 'global') eq(cats[1].label, T.en.closet.equip.global)
        eq(cats[2].id, 'outfit') eq(cats[2].label, 'X', 'the outfit\'s name over its variant row')
        eq(cats[3].id, 'section:Chest') eq(cats[3].label, T.en.closet.slots.Chest)
        eq(cats[#cats].id, 'reset_fit')
        for _, c in ipairs(cats) do ok(type(c.label) == 'string' and c.label ~= '', c.id .. ' has a label') end
        same({table.unpack(ids(pm), 1, 5)}, {'role:primary', 'role:secondary', 'role:accent', 'role:glow', 'variant'},
            'a role that is off: its On/Off row alone')
    end,
    -- A role that is on shows its Red, Green and Blue sliders under its row; turned off they go. The role row is the
    -- same table (the online page keeps its cursor on it by identity).
    a_role_on_shows_its_sliders = function()
        local pm = make()
        pm.open_outfit('x', {{fit = 'x'}})
        local role = rows_of(pm)[1]
        eq(change(pm, 'role:primary', 1), 'set')
        same({table.unpack(ids(pm), 1, 5)}, {'role:primary', 'rgb:primary:r', 'rgb:primary:g', 'rgb:primary:b',
            'role:secondary'}, 'on: 4 rows')
        eq(rows_of(pm)[1], role, 'the role row kept')
        local r = rows_of(pm)[2]
        eq(r.kind, 'slider') eq(r.min, 0) eq(r.max, 255) eq(r.default, 0) eq(r.shown, '0')
        eq(r.jump_step, 255 / 20, 'a channel slider carries its step in 0-255 (Colour.STEP)')
        eq(change(pm, 'role:primary', 1), 'set')
        same({table.unpack(ids(pm), 1, 2)}, {'role:primary', 'role:secondary'}, 'off: 1 row')
        eq(rows_of(pm)[1], role)
    end,
    -- Map rank 3 (user39 02:37:40: one press of a section row turned Pubic Hair 1-4 on together): a section row flips
    -- between every toggle off and the pack's defaults. It never turns default-off alternates on in bulk. A piece's
    -- own row still takes any choice.
    a_section_row_flips_between_all_off_and_the_pack_defaults = function()
        local function piece(i, section) return {toggle = i, name = 'P' .. i, section = section, depth = 1} end
        OPTIONS.alt = {{header = 'Alt'}, {section = 'Chest', toggles = {1, 2}}, piece(1, 'Chest'), piece(2, 'Chest'),
            {section = 'Other', toggles = {38, 39, 40, 41}}, piece(38, 'Other'), piece(39, 'Other'),
            piece(40, 'Other'), piece(41, 'Other'), {reset_fit = true}}
        local pm, s = make()
        local pack = {[1] = true, [2] = false, [38] = false, [39] = false, [40] = false, [41] = false}
        local now = {}
        local function at(key) return tonumber(key:match('^toggle:(%d+)$')) end
        s.options.default = function(_, key) return pack[at(key)] end
        s.options.get = function(_, _, key)
            if now[at(key)] ~= nil then return now[at(key)] end
            return pack[at(key)]
        end
        s.options.set = function(_, _, key, v) now[at(key)] = v; return true end
        local function on(list)
            local out = {}
            for _, i in ipairs(list) do if s.options.get(nil, 1, 'toggle:' .. i) then out[#out + 1] = i end end
            return table.concat(out, ',')
        end
        pm.open_outfit('alt', {{fit = 'alt'}})
        local alts = {38, 39, 40, 41}
        for _ = 1, 3 do
            change(pm, 'section:Other', 1)
            eq(on(alts), '', 'default-off alternates never turned on by the section row')
        end
        eq(change(pm, 'toggle:39', 1), 'set') eq(on(alts), '39', 'a piece\'s own row turns one on')
        eq(change(pm, 'toggle:40', 1), 'set') eq(on(alts), '39,40', 'single rows allow any choice')
        eq(change(pm, 'section:Other', 1), 'set') eq(on(alts), '', 'some on: every one off')
        change(pm, 'section:Other', 1)
        eq(on(alts), '', 'all off: the pack defaults, all off here')
        eq(on({1, 2}), '1', 'Chest at its defaults')
        eq(change(pm, 'section:Chest', 1), 'set') eq(on({1, 2}), '', 'Chest: every toggle off')
        eq(change(pm, 'section:Chest', 1), 'set') eq(on({1, 2}), '1', 'Chest: back to the defaults, 2 stays off')
        change(pm, 'toggle:2', 1)
        eq(on({1, 2}), '1,2')
        change(pm, 'section:Chest', 1)
        eq(on({1, 2}), '', 'the pack defaults changed: every toggle off')
        change(pm, 'section:Chest', 1)
        eq(on({1, 2}), '1')
        OPTIONS.alt = nil
    end,
    -- Map rank 7: the page hands closet/ui/model.lua's options the slots the preview look wears of the fit (nil: the
    -- fit worn whole), so a fit worn as pieces lists no toggle rows.
    the_page_hands_options_the_worn_slots = function()
        local _, s = make()
        Fits.PACKS = Fits.PACKS or {} -- The region checks before this one leave it nil.
        local seen = {}
        local model_options = function(fit, _, _, slots) seen[#seen + 1] = slots or 'whole'; return OPTIONS[fit] or {} end
        local pm = PageModel.new({model = {options = model_options}, options = s.options, colour = {get = function()
            return false, {R = 0, G = 0, B = 0} end}, words = function() return T.en end,
            studio = {show = function() return true end}, presets = {list = function() return {} end}})
        pm.open_outfit('x', {{fit = 'x', slots = {'Gloves', 'Shoes'}}, {fit = 'h', slots = {'Hair'}}})
        pm.categories({})
        same(seen[#seen], {'Gloves', 'Shoes'}, 'the fit\'s slots in the look')
        pm.open_outfit('x', {{fit = 'x'}})
        pm.categories({})
        eq(seen[#seen], 'whole')
    end,
    a_change_saves_and_shows = function()
        local pm, s = make()
        pm.open_outfit('x', {{fit = 'x'}})
        eq(#s.shows, 1, 'the outfit shows at the open')
        eq(change(pm, 'role:primary', -1), 'set') eq(count(s.calls, 'colour.turn primary true'), 1)
        eq(change(pm, 'rgb:primary:r', 1), 'set')
        eq(count(s.calls, 'colour.step primary r 1'), 1) eq(#s.shows, 3)
        eq(change(pm, 'toggle:1', 1), 'set') eq(count(s.calls, 'options.set toggle:1 false'), 1)
        eq(pick(pm, 'reset_fit'), 'set') eq(count(s.calls, 'options.reset x'), 1)
        eq(#s.shows, 5, 'each change shows')
    end,
    an_unworn_outfit_shows_while_edited = function()
        local pm, s = make()
        local look = {{fit = 'y'}, {fit = 'h', slots = {'Hair'}}}
        s.on.glow = true
        pm.open_outfit('y', look)
        change(pm, 'rgb:glow:b', 1)
        eq(s.shows[1], look, 'the preview look, not the worn one')
    end,
    -- An SB suit (or an outfit with no options): Global colours only, the studio keeps SB's preview.
    global_colours_alone_without_an_outfit = function()
        local pm, s = make()
        s.on.accent = true
        pm.open_outfit(nil, nil)
        local cats = pm.categories({})
        eq(#cats, 1) eq(cats[1].id, 'global')
        same(ids(pm), {'no_tint'})
        eq(rows_of(pm)[1].text, T.en.closet.equip.no_tint)
        eq(#s.shows, 0, 'no show call')
        local said = 0
        for _, c in ipairs(s.calls) do if c:find('^log colour: no tint parameter on the stock outfit') then said = said + 1 end end
        eq(said, 1, 'the no-tint line logged')
    end,
    -- A stock suit whose studio material has a tint parameter (studio.stock_tints): Primary alone, no no-tint line.
    -- Every stock slot is FullOutfit, which takes Primary: Secondary, Accent and Glow reach no slot of it (Schizo,
    -- 1 Dec 2026: on Planet Diving Suit (7th) some sliders changed nothing), so they are hidden.
    global_colours_on_a_stock_suit_with_tint_params = function()
        local pm, s = make()
        s.tints, s.on.primary = 2, true
        pm.open_outfit(nil, nil)
        local got = ids(pm)
        eq(got[1], 'role:primary') eq(got[2], 'rgb:primary:r')
        for _, id in ipairs(got) do
            ok(id ~= 'no_tint', 'no no-tint row')
            ok(not id:find('secondary', 1, true) and not id:find('accent', 1, true) and not id:find('glow', 1, true),
                'only Primary reaches a stock slot: ' .. id)
        end
        change(pm, 'rgb:primary:r', 1)
        eq(#s.shows, 0, 'no show call: the studio keeps the stock look')
    end,
    -- A Lily outfit's page ('lily'): its preview goes on the studio's Lily (studio.lily), never studio.show (EVE).
    a_lily_outfit_page_previews_on_lily = function()
        local pm, s = make()
        s.lily_on.primary = true
        pm.open_outfit('y', {{fit = 'y'}}, 'lily')
        change(pm, 'rgb:primary:r', 1)
        eq(#s.shows, 0, 'never on EVE') same(s.lilies, {'y', 'y'}, 'on Lily at the open and the change')
    end,
    -- Lily's page writes Lily's own palette (studio.lua's Lily painter reads it), never EVE's.
    a_lily_page_writes_her_own_palette = function()
        local pm, s = make()
        s.lily_on.primary = true
        pm.open_outfit('y', {{fit = 'y'}}, 'lily')
        change(pm, 'rgb:primary:r', 1)
        change(pm, 'role:primary', 1)
        eq(count(s.calls, 'lily.step primary r 1'), 1, "Lily's palette stepped")
        eq(count(s.calls, 'lily.turn primary false'), 1, "Lily's role turned")
        for _, c in ipairs(s.calls) do ok(not c:find('^colour%.'), "EVE's palette untouched: " .. c) end
        s.tints, s.lily_on.primary = 1, true
        pm.open_outfit(nil, nil, 'lily')
        change(pm, 'rgb:primary:r', 1)
        eq(count(s.calls, 'lily.step primary r 1'), 2, "Lily's stock suit: her palette too")
    end,
    -- Adam's page ('adam', closet/equip/comrades.lua): his preview on his studio body, his own palette written; EVE's
    -- and Lily's untouched.
    an_adam_page_previews_on_adam_and_writes_his_palette = function()
        local pm, s = make()
        s.adam_on.primary = true
        pm.open_outfit('y', {{fit = 'y'}}, 'adam')
        change(pm, 'rgb:primary:r', 1)
        eq(#s.shows, 0, 'never on EVE') eq(s.lilies, nil, 'never on Lily')
        same(s.comrades, {'adam y', 'adam y'}, 'on Adam at the open and the change')
        eq(count(s.calls, 'adam.step primary r 1'), 1, "Adam's palette stepped")
        for _, c in ipairs(s.calls) do
            ok(not c:find('^colour%.') and not c:find('^lily%.'), "EVE's and Lily's palettes untouched: " .. c)
        end
    end,
    -- A comrade with no palette given (the Drone here): no colour row, so EVE's palette is never written for it.
    a_comrade_with_no_palette_gets_no_colour_rows = function()
        local pm, s = make()
        s.on.primary = true
        pm.open_outfit(nil, nil, 'drone')
        for _, id in ipairs(ids(pm)) do
            ok(not id:find('^role:') and not id:find('^rgb:'), 'no colour row: ' .. id)
        end
    end,
    hair_global_shows_only_mapped_roles = function()
        local Fits = require('closet.fits')
        Fits.PACKS = Fits.PACKS or {}
        Fits.PACKS.hair_x = {Slot = 'Hair', Controls = {VectorControls = {
            {DisplayName = 'Root Color', ParamName = 'RootColor'},
            {DisplayName = 'Tip Color', ParamName = 'TipColor'},
        }}}
        local pm = make()
        pm.open_outfit('hair_x', {{fit = 'hair_x', slots = {'Hair'}}})
        same(ids(pm), {'role:primary', 'role:secondary'}, 'Accent and Glow hidden when the pack has no param')
        Fits.PACKS.hair_x = nil
    end,
    -- A preset's page over the Presets list: Load wears it and closes every page; Overwrite and Delete ask first.
    preset_page_rows = function()
        local pm, s = make()
        eq(pm.kind(), nil, 'no page open')
        pm.open_preset(1)
        eq(pm.kind(), 'preset', "B6: the hint line reads the page's kind")
        same(ids(pm), {'load', 'overwrite', 'rename', 'delete'})
        eq(pm.categories({})[1].label, 'Preset 1')
        eq(rows_of(pm)[1].text, T.en.closet.equip.load) eq(rows_of(pm)[2].text, T.en.closet.equip.overwrite)
        same({pick(pm, 'load')}, {'closet', 'close'}) same(s.calls, {'presets.wear 1'})
        same({pick(pm, 'rename')}, {'closet', 'name', 1})
        local a, k, t = pick(pm, 'delete')
        eq(a, 'closet') eq(k, 'confirm') eq(t.delete, 1)
        a, k, t = pick(pm, 'overwrite')
        eq(a, 'closet') eq(k, 'confirm') eq(t.overwrite, 1)
        same(s.calls, {'presets.wear 1'}, 'no overwrite before Yes')
    end,
    -- A refused Load says so on screen (all languages) and keeps the preset's page.
    a_refused_load_tells_and_keeps_the_page = function()
        local pm, s = make()
        s.wear_fails = true
        pm.open_preset(1)
        same({pick(pm, 'load')}, {}, 'no close')
        same(s.tells, {'closet.equip.load_failed'})
        eq(pm.categories({})[1].label, 'Preset 1', 'the page stays')
    end,
    -- Overwrite's Yes takes the look now and goes back to the preset's page; No only goes back.
    confirm_overwrite = function()
        local pm, s = make({{n = 2, fit = 'x', name = 'Beach'}})
        pm.open_confirm({overwrite = 2})
        eq(pm.categories({})[1].label, T.en.closet.equip.overwrite_ask:format('Beach'))
        same({pick(pm, 'no')}, {'closet', 'back'}) same(s.calls, {})
        same({pick(pm, 'yes')}, {'closet', 'back'}) same(s.calls, {'presets.overwrite 2'})
    end,
    -- The Presets page: Save current look first, then each preset (its name or Preset n, its outfit's name, Missing
    -- pieces when a pack is gone); the region's rows of no slot.
    -- The worn presets (presets.worn: each one EVE's look still equals) are the only rows marked worn.
    presets_page_marks_the_worn_preset_only = function()
        local pm, s = make({{n = 1}, {n = 3}})
        s.preset_worn = {[3] = true}
        local rows = pm.region_rows('presets')
        eq(rows[1].worn, nil, 'Save current look') eq(rows[2].worn, nil) eq(rows[3].worn, true)
        s.preset_worn = nil
        rows = pm.region_rows('presets')
        eq(rows[3].worn, nil, 'the look left it')
        pm.region_rows('presets')
        -- B20: every preset that equals the look is marked.
        s.preset_worn = {[1] = true, [3] = true}
        rows = pm.region_rows('presets')
        eq(rows[2].worn, true) eq(rows[3].worn, true)
        -- B9: one line a change of the mark, for the game check.
        same(s.calls, {'log presets page: worn mark on Preset 3', 'log presets page: worn mark on no preset',
            'log presets page: worn mark on Preset 1, Preset 3'})
    end,
    presets_page_rows = function()
        local by, packs = Fits.BY_ID, Fits.PACKS
        Fits.BY_ID, Fits.PACKS = {x = {Outfit = 'Ocean', Slot = 'FullOutfit', Mesh = '/Game/X.X'}}, {}
        local good, why = pcall(function()
            local pm = make({{n = 1, fit = 'x'}, {n = 3, fit = 'x', name = 'Beach', gone = true}, {n = 4}})
            local rows = pm.region_rows('presets')
            eq(#rows, 4)
            eq(rows[1].id, 'save') eq(rows[1].action, 'save') eq(rows[1].text, T.en.closet.equip.save_look)
            eq(rows[1].glyph, 'presets')
            -- B5 (game check of 30fbada4): its line says what it does in SB's detail panel.
            ok(T.en.closet.equip.save_look_line ~= nil) eq(rows[1].line, T.en.closet.equip.save_look_line)
            eq(rows[2].id, 'preset:1') eq(rows[2].preset, 1) eq(rows[2].text, 'Preset 1') eq(rows[2].fit, 'x')
            eq(rows[2].line, 'Ocean', "its outfit's name")
            eq(rows[3].text, 'Beach') eq(rows[3].line, T.en.closet.equip.missing)
            eq(rows[4].text, 'Preset 4') eq(rows[4].line, T.en.closet.tabs.presets, 'no outfit: the page name')
            for _, r in ipairs(rows) do eq(r.slot, nil, 'no slot row') eq(r.worn, nil, 'no preset worn') end
        end)
        Fits.BY_ID, Fits.PACKS = by, packs
        ok(good, why)
    end,
    name_page_rolls_and_saves = function()
        local pm, s = make()
        pm.open_name(1)
        eq(pm.kind(), 'name')
        eq(name_of(pm), 'Preset 1    ')
        eq(change(pm, 'c1', 1), 'set') eq(name_of(pm):sub(1, 1), 'Q')
        eq(change(pm, 'c1', -1), 'set') eq(name_of(pm):sub(1, 1), 'P')
        change(pm, 'c1', 1)
        same({pick(pm, 'save')}, {'closet', 'back'})
        same(s.calls, {'presets.rename 1 Qreset 1'}, 'trailing spaces trimmed')
        -- The last character and the first wrap.
        pm.open_name(1)
        change(pm, 'c12', 1) eq(name_of(pm):sub(12, 12), '-')
        change(pm, 'c12', 1) eq(name_of(pm):sub(12, 12), 'A', 'past the last character: the first')
        change(pm, 'c12', -1) eq(name_of(pm):sub(12, 12), '-', 'and back')
        eq(pick(pm, 'c12'), 'set', 'select is a step up') eq(name_of(pm):sub(12, 12), 'A')
    end,
    name_page_starts_from_the_label = function()
        local pm = make({{n = 1, fit = 'x'}, {n = 2, fit = 'x', name = 'my look'},
            {n = 3, fit = 'x', name = 'a fifteen chars'}})
        pm.open_name(1) eq(name_of(pm), 'Preset 1    ')
        pm.open_name(2) eq(name_of(pm), 'my look     ', 'lower case kept')
        change(pm, 'c1', 1) eq(name_of(pm):sub(1, 1), 'n')
        pm.open_name(3) eq(name_of(pm), 'a fifteen ch', 'cut to 12')
    end,
    confirm_yes_resets = function()
        local pm, s = make()
        pm.open_confirm('reset')
        same(ids(pm), {'yes', 'no'})
        eq(pm.categories({})[1].label, T.en.closet.equip.reset_ask)
        same({pick(pm, 'yes')}, {'closet', 'close'})
        for _, c in ipairs({'dress.off', 'options.off', 'colour.off', 'lily.off', 'shape.off'}) do
            eq(count(s.calls, c), 1, c)
        end
        same(s.tells, {'closet.reset_done'})
        for _, c in ipairs(s.calls) do ok(not c:find('^presets'), 'no presets call') end
    end,
    confirm_yes_resets_forgets_the_camera = function()
        local forgets = 0
        local pm = make(nil, {forget = function() forgets = forgets + 1 end})
        pm.open_confirm('reset')
        pick(pm, 'yes')
        eq(forgets, 1, 'cam.forget once')
        pm.open_confirm('clear') pick(pm, 'yes') eq(forgets, 1, 'clear does not forget the camera')
    end,
    -- A dress.off that raises (no EVE during a map change) stops the reset with one line, as the old menu did.
    a_reset_that_raises_stops = function()
        local pm, s = make()
        s.dress_raises = true
        pm.open_confirm('reset')
        same({pick(pm, 'yes')}, {'closet', 'close'})
        eq(count(s.calls, 'colour.off'), 0) eq(count(s.calls, 'options.off'), 0) same(s.tells, {})
        ok(s.calls[#s.calls]:find('^log page: reset failed: '), s.calls[#s.calls])
    end,
    confirm_yes_clears = function()
        local pm, s = make()
        pm.open_confirm('clear')
        eq(pm.categories({})[1].label, T.en.closet.equip.clear_ask)
        pick(pm, 'yes')
        same(s.calls, {'thumbs.clear'})
        same(s.tells, {'closet.thumbs.cleared'})
        -- Refused while pictures are made: its reason logged, Busy told.
        s.clear_fails, s.running, s.calls, s.tells = true, true, {}, {}
        pm.open_confirm('clear')
        pick(pm, 'yes')
        same(s.calls, {'thumbs.clear', 'log page: preview pictures not cleared: busy now'})
        same(s.tells, {'closet.thumbs.busy'})
        s.running, s.tells = false, {}
        pm.open_confirm('clear')
        pick(pm, 'yes')
        same(s.tells, {'closet.thumbs.failed'})
    end,
    confirm_yes_deletes = function()
        local pm, s = make({{n = 4, fit = 'x', name = 'Four'}})
        pm.open_confirm({delete = 4})
        eq(pm.categories({})[1].label, T.en.closet.equip.delete_ask:format('Four'))
        pick(pm, 'yes')
        same(s.calls, {'presets.delete 4'})
    end,
    confirm_no_does_nothing = function()
        for _, what in ipairs({'reset', 'clear', {delete = 1}}) do
            local pm, s = make()
            pm.open_confirm(what)
            same({pick(pm, 'no')}, {'closet', 'back'})
            same(s.calls, {}) same(s.tells, {})
        end
    end,
    a_row_of_another_page_has_no_owner = function()
        local pm = make()
        pm.open_preset(1)
        local r = rows_of(pm)[1]
        pm.open_confirm('clear')
        eq(pm.owner(r), nil)
        eq(pm.owner({id = 'yes'}), nil)
    end,
})
