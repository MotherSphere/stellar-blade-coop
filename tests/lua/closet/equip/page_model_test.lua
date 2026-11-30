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

-- Model.options' answer for fit 'x': its header, a variant row, a section with one piece, Reset this outfit.
local OPTIONS = {x = {{header = 'X'}, {variant = true}, {section = 'Chest', toggles = {1}},
    {toggle = 1, name = 'Top', section = 'Chest', depth = 1}, {reset_fit = true}}}

local function make(list)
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
    local pm = PageModel.new({model = {options = function(fit) return OPTIONS[fit] or {} end}, options = options,
        colour = colour, shape = {off = function() log('shape.off') end},
        presets = {list = function() return list or {{n = 1, fit = 'x'}} end,
            wear = function(n) log('presets.wear ' .. n) end, delete = function(n) log('presets.delete ' .. n) end,
            rename = function(n, name) log('presets.rename ' .. n .. ' ' .. name); return true end},
        thumbs = {clear = function() log('thumbs.clear'); return not s.clear_fails, 'busy now' end,
            running = function() return s.running end},
        dress = {off = function()
            log('dress.off')
            if s.dress_raises then error('no EVE') end
            return true
        end, choices = function() return s.worn end},
        words = function() return T.en end, studio = {show = function(c) s.shows[#s.shows + 1] = c; return true end},
        tell = function(key) s.tells[#s.tells + 1] = key end,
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

return run('page_model', {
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
        eq(change(pm, 'role:primary', 1), 'set')
        same({table.unpack(ids(pm), 1, 2)}, {'role:primary', 'role:secondary'}, 'off: 1 row')
        eq(rows_of(pm)[1], role)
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
        eq(change(pm, 'rgb:accent:g', 1), 'set') eq(count(s.calls, 'colour.step accent g 1'), 1)
        eq(#s.shows, 0, 'no show call')
    end,
    preset_page_rows = function()
        local pm, s = make()
        pm.open_preset(1)
        same(ids(pm), {'wear', 'rename', 'delete'})
        eq(pm.categories({})[1].label, 'Preset 1')
        same({pick(pm, 'wear')}, {'closet', 'close'}) same(s.calls, {'presets.wear 1'})
        same({pick(pm, 'rename')}, {'closet', 'name', 1})
        local a, k, t = pick(pm, 'delete')
        eq(a, 'closet') eq(k, 'confirm') eq(t.delete, 1)
    end,
    name_page_rolls_and_saves = function()
        local pm, s = make()
        pm.open_name(1)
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
        for _, c in ipairs({'dress.off', 'options.off', 'colour.off', 'shape.off'}) do eq(count(s.calls, c), 1, c) end
        same(s.tells, {'closet.reset_done'})
        for _, c in ipairs(s.calls) do ok(not c:find('^presets'), 'no presets call') end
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
