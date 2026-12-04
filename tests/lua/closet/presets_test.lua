-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Presets and favourites (closet/presets.lua) over the real options, colour and shape layers (closet/options.lua,
-- colour.lua, shape.lua), a fake dress and fake stores: a preset is a snapshot of every closet choice, each worn fit's
-- variant and values, the global colours and the shape; wear puts every layer back, then wears; a failed wear puts the
-- layers as before; a gone fit is left out; overwrite keeps the name; an older file is backed up, then converted;
-- coop closet preset and coop closet favourite.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end} -- closet/dress.lua needs it to load
local Fits = require('closet.fits')
local Options = require('closet.options')
local Colour = require('closet.colour')
local Shape = require('closet.shape')
local Presets = require('closet.presets')

-- A pack suit: two variants; Jacket (3) and Boots (4) on, a colour on slot 3.
local function suit(id)
    return {UniqueFitID = id, DisplayName = 'Suit ' .. id, Slot = 'FullOutfit', File = '~mods\\P\\p.dekcns.json',
        Variants = {{Mesh = '/Game/P/V1.V1', HiddenMats = {}, Materials = {}, Parameters = {}},
            {Mesh = '/Game/P/V2.V2', HiddenMats = {}, Materials = {}, Parameters = {}}},
        PieceHints = {},
        UserConfigs = {MaterialToggles = {
            {DisplayName = 'Jacket', MaterialIndex = 3, Value = true},
            {DisplayName = 'Boots', MaterialIndex = 4, Value = true}},
            VectorControls = {{DisplayName = 'Tint', MaterialIndex = 3, ParamName = 'Tint', Value = {1, 1, 1, 1}}}}}
end
local function hair(id, slot)
    return {UniqueFitID = id, DisplayName = id, Slot = slot or 'Hair', File = '~mods\\H\\h.dekcns.json',
        Variants = {{Mesh = '/Game/H/V1.V1', HiddenMats = {}, Materials = {}, Parameters = {}},
            {Mesh = '/Game/H/V2.V2', HiddenMats = {}, Materials = {}, Parameters = {}}},
        PieceHints = {}, UserConfigs = {MaterialToggles = {}, VectorControls = {
            {DisplayName = 'Tint', MaterialIndex = 3, ParamName = 'Tint', Value = {1, 1, 1, 1}}}}}
end
local function store()
    local s = {}
    s.save = function(l) s.file = l; return true end
    s.load = function() return s.file end
    s.clear = function() s.file = nil end
    return s
end
local function rig()
    local r = {log = {}, worn = {}, offs = 0, choices = {{fit = 's'}}, ostore = store(), pstore = store(),
        bstore = store(), cstore = store(), sstore = store()}
    r.dress = {plan = function() end, again = function() return true end, reshow = function() return true end,
        loads = function() return true end, choices = function() return r.choices end,
        installed = function(fit) return Fits.get(fit) ~= nil end,
        wear = function(c) r.worn[#r.worn + 1] = c; return true, 'closet: worn' end,
        off = function() r.offs = r.offs + 1 end}
    local log = function(m) r.log[#r.log + 1] = m end
    r.options = Options.new({store = r.ostore, dress = r.dress, log = log})
    r.colour = Colour.new({dress = r.dress, store = r.cstore, log = log})
    r.shape = Shape.new({dress = r.dress, store = r.sstore, log = log})
    r.new = function()
        return Presets.new({store = r.pstore, backup = r.bstore, options = r.options, dress = r.dress,
            colour = r.colour, shape = r.shape, log = log,
            sb = function() return r.sb, 'coop_closet_sb is off' end, ponytail = r.ponytail})
    end
    r.p = r.new()
    return r
end
local function with_suit(f)
    Fits.use({s = suit('s'), t = suit('t')})
    local good, why = pcall(f)
    Fits.use(nil)
    Fits.CHOSEN = {}
    ok(good, why)
end
local function has(log, text)
    for _, m in ipairs(log) do if m:find(text, 1, true) then return true end end
    return false
end

run('presets', {
    -- The whole look: the suit and a hair, their variants and values, the global colours and the shape.
    save_is_a_snapshot_and_wear_puts_every_layer_back = function()
        with_suit(function()
            Fits.use({s = suit('s'), t = suit('t'), h = hair('h')})
            local r = rig()
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            r.options.set_variant('s', 2)
            r.options.set('s', 2, 'toggle:4', false)
            r.options.set('s', 2, 'colour:1', {R = 0.5, G = 0.25, B = 1, A = 1, custom = true})
            r.options.set_variant('h', 2)
            r.colour.turn('primary', true)
            r.colour.channel('primary', 'r', 0.5)
            r.shape.set('Breasts', 40)
            eq(r.p.save(), 1, 'the first preset is 1')
            eq(r.p.save('Night out'), 2, 'the next is 2')
            local file = r.pstore.file
            ok(file:find('^v2\t') or file:find('\tv2\t') or file:find('\tv2$'), 'the v2 marker: ' .. file)
            ok(file:find('1 look s h:Hair', 1, true), 'the look: ' .. file)
            ok(file:find('1 o:s variant=2', 1, true) and file:find('1 o:s toggle:4=off', 1, true), file)
            ok(file:find('1 o:h variant=2', 1, true), 'the hair variant: ' .. file)
            ok(file:find('1 c:primary=on:0.5,', 1, true), 'the colour: ' .. file)
            ok(file:find('1 s:Breasts=40', 1, true), 'the shape: ' .. file)
            local list = r.p.list()
            eq(#list, 2) eq(list[1].n, 1) eq(list[1].name, nil, 'no name: the menu shows Preset 1')
            eq(list[1].fit, 's', 'its whole outfit') eq(list[1].gone, false) eq(list[2].name, 'Night out')
            -- Another look, then preset 1 back.
            r.options.set_variant('s', 1)
            r.options.reset('s')
            r.options.set_variant('h', 1)
            r.colour.off()
            r.shape.set('Breasts', 0)
            r.shape.set('Waist', 30)
            r.choices = {{fit = 't'}}
            local good, line = r.p.wear(1)
            ok(good, line)
            same(r.worn[#r.worn], {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'every choice worn')
            eq(r.options.variant('s'), 2, 'its variant') eq(r.options.get('s', 2, 'toggle:4'), false, 'its toggle')
            same(r.options.get('s', 2, 'colour:1'), {R = 0.5, G = 0.25, B = 1, A = 1, custom = true}, 'its colour')
            eq(r.options.variant('h'), 2, 'the hair variant')
            local on, c = r.colour.get('primary')
            eq(on, true, 'the global colour on') eq(c.R, 0.5, 'its red')
            eq(r.shape.get('Breasts'), 40, 'the shape') eq(r.shape.get('Waist'), 0, 'a value it did not hold: 0')
            -- Read back across Lua loads.
            local again = r.new().list()
            eq(#again, 2) eq(again[2].name, 'Night out')
            same(r.new().choices(1), {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'its choices read back')
            -- A wear with another put.
            local put
            r.p.wear(2, function(cc) put = cc; return true end)
            same(put, {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'the given put wears it')
        end)
    end,
    -- No closet choice is a look too (SB's own pieces): wear takes the closet look off, colours and shape still set.
    an_empty_look_takes_the_closet_look_off = function()
        with_suit(function()
            local r = rig()
            r.choices = {}
            r.shape.set('Breasts', 20)
            eq(r.p.save(), 1, 'a preset with no choice')
            ok(r.pstore.file:find('1 look', 1, true), r.pstore.file)
            r.shape.set('Breasts', 0)
            r.choices = {{fit = 's'}}
            ok(r.p.wear(1))
            eq(r.offs, 1, 'dress.off') eq(#r.worn, 0, 'nothing worn') eq(r.shape.get('Breasts'), 20, 'its shape')
        end)
    end,
    a_failed_wear_puts_every_layer_back = function()
        with_suit(function()
            local r = rig()
            r.options.set_variant('s', 2)
            r.options.set('s', 2, 'toggle:4', false)
            r.colour.turn('accent', true)
            r.shape.set('Breasts', 60)
            r.p.save()
            r.options.reset('s')
            r.options.set('s', 2, 'toggle:3', false)
            r.options.set_variant('s', 1)
            r.colour.off()
            r.colour.turn('glow', true)
            r.shape.set('Breasts', 10)
            local before, cbefore, sbefore = r.options.words('s', 2), r.colour.words(), r.shape.words()
            r.dress.wear = function() return false, 'no EVE in the world' end
            local good, why = r.p.wear(1)
            eq(good, false, 'not worn') eq(why, 'no EVE in the world', 'the dress says why')
            eq(r.options.variant('s'), 1, 'the variant from before')
            same(r.options.words('s', 2), before, 'the values from before')
            eq(r.colour.words(), cbefore, 'the colours from before')
            eq(r.shape.words(), sbefore, 'the shape from before')
        end)
    end,
    a_gone_fit_is_left_out_and_the_rest_worn = function()
        with_suit(function()
            Fits.use({s = suit('s'), h = hair('h')})
            local r = rig()
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            eq(r.p.save(), 1)
            Fits.use({s = suit('s')}) -- The hair pack removed.
            local p = r.new()
            eq(p.list()[1].gone, true, 'marked: a piece is missing')
            same(p.choices(1), {{fit = 's'}}, 'the gone hair left out')
            ok(p.wear(1)) same(r.worn[#r.worn], {{fit = 's'}}, 'the rest worn')
            ok(has(r.log, 'h is not installed, left out'), 'logged')
            Fits.use({t = suit('t')}) -- Every piece of it gone.
            local good, why = r.new().wear(1)
            eq(good, false) ok(why:find('not installed', 1, true), why)
            eq(r.new().choices(1), nil, 'no choices to preview')
            ok(r.pstore.file:find('1 look s h:Hair', 1, true), 'the file keeps it: ' .. r.pstore.file)
        end)
    end,
    overwrite_takes_the_look_now_and_keeps_the_name = function()
        with_suit(function()
            local r = rig()
            eq(r.p.save('Beach'), 1)
            r.choices = {{fit = 't'}}
            r.shape.set('Breasts', 50)
            ok(r.p.overwrite(1))
            local list = r.p.list()
            eq(list[1].name, 'Beach', 'the name stays') eq(list[1].fit, 't', 'the new look')
            same(r.p.choices(1), {{fit = 't'}})
            ok(r.pstore.file:find('1 s:Breasts=50', 1, true), r.pstore.file)
            eq((r.p.overwrite(9)), false, 'no preset 9')
        end)
    end,
    -- An older file: copied to the backup first, then each preset converted (its outfit and head pieces, variants
    -- and values; keep=colour and keep=shape, keep=head with no head line), favourites kept, written as v2.
    an_older_file_is_backed_up_then_converted = function()
        with_suit(function()
            Fits.use({s = suit('s'), h = hair('h')})
            local r = rig()
            local old = 'fav s\t1 s 2\t1 name=Old\t1 toggle:4=off\t2 s 1\t2 head h Hair 2\t2 h:h colour:1=0.5,0.25,1,1'
            r.pstore.file = old
            r.p = r.new()
            eq(r.bstore.file, old, 'the old line backed up whole')
            ok(r.pstore.file:find('v2', 1, true), 'written as v2: ' .. r.pstore.file)
            ok(r.pstore.file:find('1 keep=colour', 1, true) and r.pstore.file:find('1 keep=shape', 1, true) and
                r.pstore.file:find('1 keep=head', 1, true), r.pstore.file)
            ok(not r.pstore.file:find('2 keep=head', 1, true), 'preset 2 held its hair')
            ok(has(r.log, '2 presets converted to v2, old file in coop-closet-presets-v1.txt'), 'logged')
            eq(r.p.is_fav('s'), true, 'the favourite kept')
            local list = r.p.list()
            eq(#list, 2) eq(list[1].name, 'Old')
            same(r.p.choices(2), {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'the hair kept')
            -- keep=colour/shape: the live colours and shape stay; keep=head: the worn hair stays.
            r.colour.turn('glow', true)
            r.shape.set('Breasts', 30)
            r.choices = {{fit = 'h', slots = {'Hair'}}}
            ok(r.p.wear(1))
            same(r.worn[#r.worn], {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'the worn hair stays')
            eq(r.options.variant('s'), 2) eq(r.options.get('s', 2, 'toggle:4'), false)
            eq((r.colour.get('glow')), true, 'the colours left as they are') eq(r.shape.get('Breasts'), 30)
            -- Overwrite drops the keep flags.
            r.p.overwrite(1)
            ok(not r.pstore.file:find('1 keep=', 1, true), r.pstore.file)
            -- Read again: no second conversion.
            local logs = #r.log
            r.new()
            ok(not has({table.unpack(r.log, logs + 1)}, 'converted'), 'once')
        end)
    end,
    a_backup_not_written_leaves_the_file = function()
        with_suit(function()
            local r = rig()
            local old = '1 s 2\t1 name=Old'
            r.pstore.file = old
            r.bstore.save = function() return false, 'disk full' end
            r.p = r.new()
            eq(r.pstore.file, old, 'the file as it was')
            ok(has(r.log, 'coop-closet-presets-v1.txt not written (disk full)'), 'logged')
            eq(r.p.list()[1].name, 'Old', 'read in memory')
            ok(r.p.wear(1))
        end)
    end,
    -- A later change tries the backup again and writes nothing while it still fails: the older file is never
    -- overwritten without its copy.
    a_change_after_a_failed_backup_backs_up_first = function()
        with_suit(function()
            local r = rig()
            local old = '1 s 2\t1 name=Old'
            r.pstore.file = old
            r.bstore.save = function() return false, 'disk full' end
            r.p = r.new()
            local n, why = r.p.save('New')
            eq(n, nil, 'refused') ok(why and why:find('not written', 1, true), tostring(why))
            eq(r.pstore.file, old, 'the older file as it was') eq(#r.p.list(), 1, 'the new preset dropped')
            r.bstore.save = function(l) r.bstore.file = l; return true end
            ok(r.p.save('New'), 'saved once the backup writes')
            eq(r.bstore.file, old, 'the older file backed up') ok(r.pstore.file:find('v2', 1, true), 'then v2')
        end)
    end,
    -- A write that fails (a full disk, a lock) is never told as done: each change is refused and undone in memory.
    a_failed_write_is_refused_and_undone = function()
        with_suit(function()
            local r = rig()
            assert(r.p.save('One')) assert(r.p.save('Two'))
            local file = r.pstore.file
            r.pstore.save = function() return false, 'locked' end
            eq(r.p.save('Three'), nil, 'save refused') eq(#r.p.list(), 2)
            eq(r.p.overwrite(1), false, 'overwrite refused')
            eq(r.p.rename(1, 'Renamed'), false, 'rename refused') eq(r.p.list()[1].name, 'One')
            eq(r.p.delete(1), false, 'delete refused') eq(#r.p.list(), 2)
            eq(r.p.fav('s'), false, 'favourite refused') eq(r.p.is_fav('s'), false)
            eq(r.pstore.file, file, 'the file as it was')
        end)
    end,
    -- The installed file of the game check (one converted preset of a pack outfit not installed here): listed, on the
    -- Presets page too. A first read refused by a lock (errno 13) leaves the presets unread, logged, tried again at
    -- the next use; nothing is written while unread. This exact line also listed before the retry (b2183eca): the
    -- game log shows no refused read of this file, so the cause of the empty Presets page is not proven. The read
    -- logs what it held for the next game check.
    the_installed_file_lists_its_preset_after_a_refused_read = function()
        local line = '1 keep=colour\t1 keep=head\t1 keep=shape\t1 look AiK_VIPGuard_9099.dekcnsAiK_Weapon_VIP_12008\t' ..
            '1 o:AiK_VIPGuard_9099.dekcnsAiK_Weapon_VIP_12008 colour:1=custom:0.75,0.75,0.75,1\t' ..
            '1 o:AiK_VIPGuard_9099.dekcnsAiK_Weapon_VIP_12008 variant=1\tfav AncientAngel719_P\tv2'
        with_suit(function()
            local r = rig()
            r.pstore.file = line
            local locked = true
            local load = r.pstore.load
            r.pstore.load = function()
                if locked then return nil, 'Permission denied', 13 end
                return load()
            end
            local p = r.new()
            ok(has(r.log, 'coop-closet-presets.txt not read (Permission denied)'), 'logged')
            eq(#p.list(), 0, 'nothing read yet')
            eq((p.save('x')), nil, 'no save while unread')
            eq(r.pstore.file, line, 'the file untouched')
            locked = false
            local list = p.list()
            eq(#list, 1, 'read at the next use')
            ok(has(r.log, 'presets: 1 read from coop-closet-presets.txt (v2), 0 with a look that does not read, ' ..
                '1 favourites'), 'what the read held, logged')
            eq(list[1].n, 1) eq(list[1].fit, 'AiK_VIPGuard_9099.dekcnsAiK_Weapon_VIP_12008') eq(list[1].gone, true)
            eq(p.is_fav('AncientAngel719_P'), true)
            -- The Presets page's rows of that file.
            local T = require('ui.text')
            local pm = require('closet.equip.page_model').new({model = {}, presets = p, words = function() return T.en end,
                dress = r.dress})
            local rows = pm.region_rows('presets')
            eq(#rows, 2) eq(rows[2].id, 'preset:1') eq(rows[2].text, 'Preset 1') eq(rows[2].line, T.en.closet.equip.missing)
        end)
    end,
    -- The read logs once what the file held: no file, an empty file, v2.
    the_first_read_logs_what_the_file_held = function()
        with_suit(function()
            for _, c in ipairs({{nil, '0 read from coop-closet-presets.txt (no file)'},
                {'', '0 read from coop-closet-presets.txt (empty)'},
                {table.concat({'1 look s', '2 look s', 'v2'}, '\t'),
                    '2 read from coop-closet-presets.txt (v2), 0 with a look that does not read'}}) do
                local r = rig()
                r.pstore.file = c[1]
                local p = r.new()
                ok(has(r.log, 'presets: ' .. c[2]), table.concat(r.log, ' | '))
                local n = #r.log
                p.list() p.list()
                eq(#r.log, n, 'once')
            end
        end)
    end,
    -- A look line Dress.parse refuses: the preset is refused (no dress.off, nothing worn), kept in the file as it was.
    a_look_that_does_not_read_refuses_the_preset = function()
        with_suit(function()
            local r = rig()
            r.pstore.file = '1 look s b@d\t1 name=Odd\tv2'
            local p = r.new()
            eq(p.list()[1].gone, true, 'listed as gone')
            local good, why = p.wear(1)
            eq(good, false) ok(why:find('does not read', 1, true), why)
            eq(r.offs, 0, 'no piece taken off') eq(#r.worn, 0, 'nothing worn')
            eq(p.choices(1), nil, 'no preview')
            p.save('Other')
            ok(r.pstore.file:find('1 look s b@d', 1, true), 'its look kept: ' .. r.pstore.file)
        end)
    end,
    -- SB's own equipped items (o.sb) go into the snapshot as the stock fits of their rows, in the slots the closet
    -- leaves to SB: a suit's _VarN row as its base suit's variant, a hair's VariationIndex as its variant; a slot with a
    -- closet choice keeps the closet's; a row with no stock fit and an unread text are left out, logged.
    sb_items_are_in_the_snapshot = function()
        local function stock(id, slot, variants)
            local it = hair(id, slot)
            it.Origin, it.Variants = 'original', variants
            it.UserConfigs.MaterialToggles = {{MaterialIndex = 1, DisplayName = 'Part', Value = true}}
            return it
        end
        local function v(extra)
            local x = {Mesh = '/Game/S/V.V', HiddenMats = {}, Materials = {}, Parameters = {}}
            for k, val in pairs(extra) do x[k] = val end
            return x
        end
        local good, why = pcall(function()
            Fits.use({['SB.BS_05_E'] = stock('SB.BS_05_E', 'FullOutfit', {v({Row = 'BS_05_E'}), v({Row = 'BS_05_Var2_E'})}),
                ['SB.HR_1'] = stock('SB.HR_1', 'Hair', {v({VariationIndex = 0}), v({VariationIndex = 3})}),
                ['SB.Acc_7'] = stock('SB.Acc_7', 'Glasses', {v({VariationIndex = 0})}),
                h = hair('h')})
            local r = rig()
            r.choices = {}
            r.sb = '5=BS_05_Var2_E:0 8=HR_1:3 10=- 11=Acc_7:0'
            eq(r.p.save(), 1)
            same(r.p.choices(1), {{fit = 'SB.BS_05_E'}, {fit = 'SB.HR_1', slots = {'Hair'}},
                {fit = 'SB.Acc_7', slots = {'Glasses'}}}, "SB's suit, hair and face accessory")
            ok(r.pstore.file:find('1 o:SB.BS_05_E variant=2', 1, true), 'the _Var2 row: variant 2: ' .. r.pstore.file)
            ok(r.pstore.file:find('1 o:SB.HR_1 variant=2', 1, true), 'VariationIndex 3: variant 2: ' .. r.pstore.file)
            -- A closet hair: SB's hair left out; a closet piece outside the head: SB's suit left out.
            r.choices = {{fit = 'h', slots = {'Hair'}}}
            eq(r.p.save(), 2)
            same(r.p.choices(2), {{fit = 'SB.BS_05_E'}, {fit = 'h', slots = {'Hair'}},
                {fit = 'SB.Acc_7', slots = {'Glasses'}}}, "the closet's hair kept")
            r.choices = {{fit = 'h', slots = {'Torso'}}}
            eq(r.p.save(), 3)
            same(r.p.choices(3), {{fit = 'h', slots = {'Torso'}}, {fit = 'SB.HR_1', slots = {'Hair'}},
                {fit = 'SB.Acc_7', slots = {'Glasses'}}}, 'no SB suit under closet pieces')
            -- A row with no stock fit: left out, logged; no text: none, logged once.
            r.choices, r.sb = {}, '8=HR_Gone:0'
            eq(r.p.save(), 4) same(r.p.choices(4), {}) ok(has(r.log, "SB's HR_Gone has no stock fit"), 'logged')
            r.sb = nil
            eq(r.p.save(), 5) same(r.p.choices(5), {})
            ok(has(r.log, "SB's own items not read (coop_closet_sb is off)"), 'logged')
            -- A suit row of the catalogue with no fit (as a hair's): no stock fit either.
            Fits.PACKS['SB.BS_05_E'] = nil
            r.sb = '5=BS_05_E:0'
            eq(r.p.save(), 6) same(r.p.choices(6), {}) ok(has(r.log, "SB's BS_05_E has no stock fit"), 'a suit too')
            -- Values kept on SB's own items from an earlier closet wear never show in the world: only the hair's part
            -- toggles do (head/wear.lua's own_parts). The game run of 4 Dec 2026 saved SB's pink hair with teal
            -- colours its preset then showed.
            ok(r.options.set('SB.HR_1', 2, 'colour:1', {R = 0.007, G = 0.223, B = 0.223, A = 1}), 'a kept colour')
            ok(r.options.set('SB.HR_1', 2, 'toggle:1', false), 'a kept toggle')
            Fits.PACKS['SB.BS_05_E'] = stock('SB.BS_05_E', 'FullOutfit',
                {v({Row = 'BS_05_E'}), v({Row = 'BS_05_Var2_E'})})
            r.choices, r.sb = {}, '5=BS_05_Var2_E:0 8=HR_1:3'
            eq(r.p.save(), 7)
            ok(r.pstore.file:find('7 o:SB.HR_1 toggle:1=off', 1, true), 'the hair toggle kept: ' .. r.pstore.file)
            ok(not r.pstore.file:find('7 o:SB.HR_1 colour:1', 1, true), 'no colour SB never showed')
            ok(not r.pstore.file:find('7 o:SB.BS_05_E toggle:1', 1, true), 'no value on SB\'s suit')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- An exact snapshot (Schizo, 30 Nov 2026): a slot SB leaves empty is kept as nothing there (the earring and face
    -- accessory as closet/head/stock.lua's empty fits, which hide SB's piece at Load); an SB row with no stock fit yet
    -- is kept as its row ('<n> sb <word>') and worn once the catalogue has its fit; SB's ponytail as worn (o.ponytail)
    -- when the look has no ponytail of its own. A slot with a closet choice keeps the closet's.
    an_exact_snapshot_keeps_empty_slots_rows_and_the_ponytail = function()
        local function stock(id, slot, variants)
            local it = hair(id, slot)
            it.Origin, it.Variants = 'original', variants or {{Mesh = '/Game/S/V.V', HiddenMats = {}, Materials = {},
                Parameters = {}}}
            return it
        end
        local function v(index) return {Mesh = '/Game/S/V.V', HiddenMats = {}, Materials = {}, Parameters = {},
            VariationIndex = index} end
        local function none(id, slot)
            local it = stock(id, slot, {{Mesh = '', HiddenMats = {}, Materials = {}, Parameters = {}}})
            it.Unlisted = true
            return it
        end
        local base = {['SB.EarringL_None'] = none('SB.EarringL_None', 'EarringL'),
            ['SB.Glasses_None'] = none('SB.Glasses_None', 'Glasses'),
            ['SB.Ponytail_Short'] = stock('SB.Ponytail_Short', 'Ponytail'), e = hair('e', 'EarringL'),
            p = hair('p', 'Ponytail')}
        local function catalogue(extra)
            local c = {}
            for k, x in pairs(base) do c[k] = x end
            for k, x in pairs(extra or {}) do c[k] = x end
            Fits.use(c)
        end
        local good, why = pcall(function()
            catalogue()
            local r = rig()
            r.ponytail = function() return 'SB.Ponytail_Short' end
            r.p = r.new()
            r.choices, r.sb = {}, '5=- 8=HR_Later:2 10=- 11=-'
            eq(r.p.save(), 1)
            same(r.p.choices(1), {{fit = 'SB.EarringL_None', slots = {'EarringL'}},
                {fit = 'SB.Glasses_None', slots = {'Glasses'}}, {fit = 'SB.Ponytail_Short', slots = {'Ponytail'}}},
                'empty earring and face accessory, the ponytail as worn')
            ok(r.pstore.file:find('1 sb 8=HR_Later:2', 1, true), 'the row kept: ' .. r.pstore.file)
            ok(r.pstore.file:find('1 sb 5=-', 1, true), 'the empty suit slot kept: ' .. r.pstore.file)
            -- At Load with no fit yet: SB's own stays, said.
            ok(r.p.wear(1))
            ok(has(r.log, "SB's HR_Later has no stock fit yet: SB's own stays in its slot"), 'logged')
            ok(has(r.log, "SB's NanoSuit slot was empty: no closet piece shows nothing there"), 'logged')
            -- The catalogue has its fit now (read after the save): worn at Load in its VariationIndex's variant, read
            -- back from the file too.
            catalogue({['SB.HR_Later'] = stock('SB.HR_Later', 'Hair', {v(0), v(2)})})
            r.p = r.new()
            same(r.p.choices(1), {{fit = 'SB.EarringL_None', slots = {'EarringL'}},
                {fit = 'SB.Glasses_None', slots = {'Glasses'}}, {fit = 'SB.Ponytail_Short', slots = {'Ponytail'}},
                {fit = 'SB.HR_Later', slots = {'Hair'}}}, 'the row worn once it has a fit')
            ok(r.p.wear(1))
            eq(r.options.variant('SB.HR_Later'), 2, 'its VariationIndex 2: variant 2')
            -- Closet choices in those slots keep the closet's: no empty earring, no SB ponytail.
            r.choices = {{fit = 'e', slots = {'EarringL'}}, {fit = 'p', slots = {'Ponytail'}}}
            r.sb = '10=- 11=-'
            eq(r.p.save(), 2)
            same(r.p.choices(2), {{fit = 'e', slots = {'EarringL'}}, {fit = 'p', slots = {'Ponytail'}},
                {fit = 'SB.Glasses_None', slots = {'Glasses'}}}, "the closet's own kept")
            -- No ponytail read: none added, said once.
            r.ponytail = function() return nil, 'no EVE' end
            r.p = r.new()
            r.choices, r.sb = {}, ''
            eq(r.p.save(), 3) same(r.p.choices(3), {})
            ok(has(r.log, "SB's ponytail not read (no EVE): left out"), 'logged')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- Schizo 1 Dec 2026: a loaded preset counts as worn only while EVE's look still equals its snapshot. Any change
    -- (an item, a swap, a colour, an option, the shape) leaves it; the preset itself is unchanged until Overwrite.
    worn_is_the_preset_the_look_still_equals = function()
        with_suit(function()
            Fits.use({s = suit('s'), t = suit('t'), h = hair('h')})
            local r = rig()
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            r.colour.turn('primary', true)
            eq(r.p.save('A'), 1)
            r.choices = {{fit = 't'}}
            eq(r.p.save('B'), 2)
            same(r.p.worn(), {[2] = true}, 'the look now is preset 2')
            r.choices = {{fit = 'h', slots = {'Hair'}}, {fit = 's'}}
            same(r.p.worn(), {[1] = true}, 'the same pieces in another order')
            local file = r.pstore.file
            r.choices = {{fit = 's'}} eq(r.p.worn(), nil, 'an item off')
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            r.options.set_variant('h', 2) eq(r.p.worn(), nil, 'a swap of variant')
            r.options.set_variant('h', 1) same(r.p.worn(), {[1] = true})
            r.options.set('s', 1, 'toggle:4', false) eq(r.p.worn(), nil, 'an option')
            r.options.set('s', 1, 'toggle:4', true) same(r.p.worn(), {[1] = true})
            r.colour.channel('primary', 'r', 0.5) eq(r.p.worn(), nil, 'a colour')
            eq(r.pstore.file, file, 'the presets are never changed by it')
            ok(r.p.overwrite(1)) same(r.p.worn(), {[1] = true}, 'Overwrite takes the look now')
            r.shape.set('Breasts', 40) eq(r.p.worn(), nil, 'the shape')
        end)
    end,
    -- Game check of 30fbada4: Load of the installed converted preset (keep=colour, keep=head, keep=shape) showed
    -- no worn mark. Its compare held the worn head (the hair, SB's ponytail, SB's empty earring slot) the preset leaves
    -- as it is. A keep=head preset compares the look without the head; its own outfit still counts.
    a_loaded_older_preset_counts_as_worn = function()
        with_suit(function()
            Fits.use({s = suit('s'), t = suit('t'), h = hair('h'), y = hair('y', 'Ponytail')})
            local r = rig()
            r.pstore.file = '1 keep=colour	1 keep=head	1 keep=shape	1 look s	' ..
                '1 o:s colour:1=custom:0.75,0.75,0.75,1	1 o:s variant=1	v2'
            r.sb, r.ponytail = '10=-', function() return 'y' end
            r.p = r.new()
            r.choices = {{fit = 't'}, {fit = 'h', slots = {'Hair'}}}
            r.colour.turn('glow', true)
            eq(r.p.worn(), nil, 'another outfit')
            ok(r.p.wear(1))
            r.choices = r.worn[#r.worn]
            same(r.choices, {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}, 'the worn hair stays')
            same(r.p.worn(), {[1] = true}, 'Load: worn')
            r.choices = {{fit = 's'}}
            same(r.p.worn(), {[1] = true}, 'its head is no part of it')
            r.options.set('s', 1, 'colour:1', {R = 0.5, G = 0.5, B = 0.5, A = 1, custom = true})
            eq(r.p.worn(), nil, 'its outfit changed')
        end)
    end,
    -- Sweep of 519a5db9: Save made Preset 4 from the look; only Preset 1 (keep=head, equal on the body) was
    -- marked worn. Every preset that equals the look is marked, the new one too.
    a_saved_preset_is_worn_next_to_an_older_match = function()
        with_suit(function()
            Fits.use({s = suit('s'), h = hair('h')})
            local r = rig()
            r.pstore.file = '1 keep=head	1 look s	1 o:s variant=1	v2'
            r.p = r.new()
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            same(r.p.worn(), {[1] = true}, 'the keep=head preset matches on the body')
            eq(r.p.save(), 2)
            same(r.p.worn(), {[1] = true, [2] = true}, 'the saved preset is worn too')
            r.choices = {{fit = 's'}}
            same(r.p.worn(), {[1] = true}, 'the hair off: only the keep=head one')
        end)
    end,
    delete_and_rename_keep_the_other_numbers = function()
        with_suit(function()
            local r = rig()
            r.p.save(); r.p.save(); r.p.save()
            ok(r.p.delete(2))
            eq(#r.p.list(), 2, 'one gone')
            eq(r.p.save(), 2, 'a new one takes the free number')
            ok(r.p.rename(3, 'Beach'))
            eq(r.p.list()[3].name, 'Beach', 'renamed')
            ok(r.p.rename(3, nil))
            eq(r.p.list()[3].name, nil, 'no name: Preset 3 again')
            eq((r.p.delete(9)), false, 'no preset 9')
            eq((r.p.rename(9, 'x')), false, 'no preset 9 to rename')
            eq((r.p.wear(9)), false, 'no preset 9 to wear')
        end)
    end,
    preset_by_command = function()
        with_suit(function()
            local r = rig()
            local cmd = require('closet.commands').new({presets = r.p, dress = r.dress})
            local good, line = cmd.closet('preset', 'save')
            ok(good, line)
            ok(cmd.closet('preset', 'rename', '1', 'Night', 'out'))
            eq(r.p.list()[1].name, 'Night out', 'the words after the number are the name')
            ok(cmd.closet('preset', 'save', 'Day'))
            eq(r.p.list()[2].name, 'Day', 'save takes a name')
            ok(cmd.closet('preset', 'wear', '2'))
            same(r.worn[1], {{fit = 's'}}, 'preset wear wears it through the dress')
            r.choices = {{fit = 't'}}
            ok(cmd.closet('preset', 'overwrite', '2'))
            eq(r.p.list()[2].fit, 't', 'overwritten')
            ok(cmd.closet('preset', 'delete', '2'))
            eq(#r.p.list(), 1, 'deleted')
            ok(cmd.closet('favourite', 's'))
            eq(r.p.is_fav('s'), true, 'coop closet favourite marks it')
            eq((cmd.closet('preset', 'wear', 'x')), false, 'not a number')
            eq((cmd.closet('preset')), false, 'no word')
            eq((cmd.closet('favourite')), false, 'no fit')
        end)
    end,
    -- Any UniqueFitID: its file word is Fits.word's, read back as the same id in a favourite and in a preset.
    any_pack_id_survives_the_file = function()
        local odd = '1 name=Ocean Maid:v2,(Shadow)+\195\136ve%01\t'
        Fits.use({[odd] = suit(odd)})
        local good, why = pcall(function()
            local r = rig()
            r.choices = {{fit = odd}}
            r.options.set_variant(odd, 2)
            ok(r.p.fav(odd))
            eq(r.p.save('Look'), 1)
            local p = r.new()
            eq(p.is_fav(odd), true, 'the favourite read back')
            local list = p.list()
            eq(#list, 1) eq(list[1].fit, odd, 'the preset\'s outfit') eq(list[1].name, 'Look') eq(list[1].gone, false)
            r.options.set_variant(odd, 1)
            ok(p.wear(1)) eq(r.options.variant(odd), 2, 'its variant by its odd id')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- Game check of 4 Dec 2026 05:48 (the Presets page's first open by a click: one 847 ms closet pass, two
    -- 'Asset loaded' before 'presets page: worn mark on no preset'): list() asked dress.installed of each preset
    -- fit, a synchronous LoadAsset of each mesh not asked before. list() reads dress.known (no load); warm asks the
    -- unknown meshes async, then dress.installed of each a pass after they are in.
    list_never_loads_and_warm_asks_the_meshes_async = function()
        with_suit(function()
            Fits.use({s = suit('s'), h = hair('h')})
            local r = rig()
            r.choices = {{fit = 's'}, {fit = 'h', slots = {'Hair'}}}
            eq(r.p.save(), 1)
            local cache, installs = {}, {}
            r.dress.known = function(fit) return cache[fit] end
            r.dress.installed = function(fit)
                installs[#installs + 1] = fit; cache[fit] = fit ~= 'h'; return cache[fit]
            end
            local asked, steps = nil, 0
            local p = Presets.new({store = r.pstore, options = r.options, dress = r.dress, colour = r.colour,
                shape = r.shape, log = function(m) r.log[#r.log + 1] = m end,
                preload = function(paths, what)
                    asked = {paths = paths, what = what}
                    return function() steps = steps + 1; return steps >= 2 end
                end})
            eq(p.list()[1].gone, false, 'not known yet: not marked') same(installs, {}, 'no installed: no load')
            eq(p.warm(), true, 'work to do')
            same(asked.paths, {Fits.get('s').Mesh, Fits.get('h').Mesh}, 'the unknown meshes asked async')
            eq(asked.what, 'closet presets') same(installs, {}, 'nothing checked before they are in')
            eq(p.warm(), true, 'the async load still runs') eq(p.warm(), true, 'its last step')
            same(installs, {}, 'checked a pass after the last step')
            eq(p.warm(), false, 'checked: done') same(installs, {'s', 'h'}, 'each fit checked once')
            eq(p.list()[1].gone, true, 'the missing hair marks it') eq(p.warm(), false, 'nothing left to ask')
            eq(#installs, 2, 'no check again')
            local q = Presets.new({store = r.pstore, options = r.options, dress = r.dress, colour = r.colour,
                shape = r.shape, log = function(m) r.log[#r.log + 1] = m end})
            cache = {}
            eq(q.warm(), false, 'no async route: nothing asked') eq(#installs, 2, 'and never loaded on the game thread')
            ok(has(r.log, 'presets: no async load of their meshes'), 'said')
        end)
    end,
    favourites_toggle_and_stay = function()
        with_suit(function()
            local r = rig()
            eq(r.p.is_fav('s'), false, 'not yet')
            ok(r.p.fav('s'))
            eq(r.p.is_fav('s'), true, 'marked')
            r.p.save('Look')
            local p = r.new()
            eq(p.is_fav('s'), true, 'read back')
            eq(p.list()[1].name, 'Look', 'presets and favourites in one file')
            ok(p.fav('s'))
            eq(p.is_fav('s'), false, 'toggled off')
            eq(r.new().is_fav('s'), false, 'saved off')
        end)
    end,
})
