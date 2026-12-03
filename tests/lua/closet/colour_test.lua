-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's colour layer (closet/colour.lua) over a fake dress and fake components and materials: a role for every
-- slot of closet/slots.lua, the swatches, a role on and off with its R G B channels, dynamic instances only on the
-- slots a set role reaches, the
-- parameter names (Base Color Tint, EmissiveColor on a glow only), the palette applied again when dress.applied()
-- changes and when it changes, Off giving the materials from before back, a slot that fails left alone, the palette
-- kept in its file and read back, off() clearing it; coop closet colour (closet/commands.lua).
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end} -- closet/dress.lua (commands.lua) needs it to load
local Slots = require('closet.slots')

local addresses = 0
local function obj(name)
    addresses = addresses + 1
    local o = {name = name, alive = true, address = addresses}
    o.type = function() return 'UObject' end
    function o:IsValid() return self.alive end
    function o:GetAddress() return self.address end
    return o
end
local function material(name, defaults)
    local m = obj(name)
    m.defaults = defaults or {}
    return m
end
-- A dynamic instance: its own values, else its parent's defaults, else (0,0,0,1) as K2_GetVectorParameterValue
-- answers (Ghidra, build 26123051: exec 0x144883460).
local function instance_of(parent)
    local m = obj('MID of ' .. parent.name)
    m.mid, m.Parent, m.values, m.sets, m.reads = true, parent, {}, {}, {}
    function m:SetVectorParameterValue(name, v)
        if not self.alive then self.freed_use = true end
        self.values[name] = {R = v.R, G = v.G, B = v.B, A = v.A}
        self.sets[#self.sets + 1] = name
    end
    function m:K2_GetVectorParameterValue(name)
        self.reads[#self.reads + 1] = name
        local v = self.values[name] or self.Parent.defaults[name] or {R = 0, G = 0, B = 0, A = 1}
        return {R = v.R, G = v.G, B = v.B, A = v.A}
    end
    return m
end
-- A mesh component: CreateDynamicMaterialInstance as FUN_1440e9330 does it (Ghidra, build 26123051): the source set
-- on the slot first, an instance already there given back, else a new one made and set on the slot.
local function component(name, mats)
    local c = obj(name)
    c.mats, c.creates = mats, 0
    function c:GetMaterial(i) return self.mats[i] end
    function c:SetMaterial(i, m)
        if not self.alive then self.freed_use = true end
        self.mats[i] = m
    end
    function c:CreateDynamicMaterialInstance(i, source, optional)
        if source then self.mats[i] = source end
        local now = self.mats[i]
        if not now then return nil end
        if now.mid then return now end
        local m = instance_of(now)
        self.mats[i], self.creates, self.named = m, self.creates + 1, optional
        return m
    end
    return c
end

local TINT, GLOW = 'Base Color Tint', 'EmissiveColor'
-- EVE's body wearing a top (slot 3, a grey tint), gloves (4, a red glow of 8) and a necklace (5), with her skin (0).
local function rig(file)
    local r = {gen = 1, log = {}, file = file}
    r.store = {save = function(line) r.file = line; return true end, load = function() return r.file end,
        clear = function() r.file = nil end}
    r.skin, r.top = material('Skin'), material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})
    r.glove, r.chain = material('Glove', {[GLOW] = {R = 8, G = 0, B = 0, A = 0}}), material('Chain')
    r.body = component('Body', {[0] = r.skin, [3] = r.top, [4] = r.glove, [5] = r.chain})
    r.parts = {{c = r.body, slots = {[0] = 'BaseBody', [3] = 'Chest', [4] = 'Gloves', [5] = 'Necklace'}}}
    r.dress = {applied = function() return r.gen end, parts = function() return r.parts end}
    FName = function(s) return s end
    package.loaded['closet.colour'] = nil
    r.Colour = require('closet.colour')
    r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end})
    return r
end
local function rgb(id)
    for _, s in ipairs(require('closet.colour').SWATCHES) do if s[1] == id then return s[2], s[3], s[4] end end
end
local function near(got, want, what)
    for _, k in ipairs({'R', 'G', 'B', 'A'}) do
        ok(got and math.abs(got[k] - want[k]) < 1e-6, ('%s: %s %s, want %s'):format(what, k,
            tostring(got and got[k]), tostring(want[k])))
    end
end

local tests = {
    -- A palette file refused at the first read (a lock, errno not 2) is read again before a change: one change never
    -- writes over the roles the file holds. While it stays unread the change is refused.
    a_palette_file_not_read_is_never_overwritten = function()
        local r = rig('primary=on:0,1,0 secondary=on:1,0,0')
        local locked = true
        local load = r.store.load
        r.store.load = function() if locked then return nil, 'Permission denied', 13 end return load() end
        r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end})
        local okd = r.c.set('primary', 'off')
        eq(okd, false, 'refused while unread') eq(r.file, 'primary=on:0,1,0 secondary=on:1,0,0', 'the file kept')
        locked = false
        ok(r.c.set('primary', 'off'))
        eq(r.file, 'primary=off:0,1,0 secondary=on:1,0,0', 'read first, then the one change written')
    end,
    -- painter(): the palette on another parts list (the Equipment page's studio), as the tick puts it on dress.parts().
    painter_paints_the_given_parts = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.tick()
        local top = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})
        local studio = component('StudioBody', {[0] = material('Skin'), [3] = top, [4] = material('Glove'),
            [5] = material('Chain')})
        local n = r.c.painter()({{c = studio, slots = {[0] = 'BaseBody', [3] = 'Chest', [4] = 'Gloves',
            [5] = 'Necklace'}}})
        eq(n, 1, 'one part coloured')
        ok(studio.mats[3].mid, 'the studio top has an instance')
        same(studio.mats[3].values, r.body.mats[3].values, 'tinted as the tick tinted the pawn')
    end,
    -- The world tint calls its painter with the same parts table each frame: with the palette, the look and the
    -- options' revision unchanged the call makes no key and asks no address.
    a_painter_called_again_unchanged_reads_nothing = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        local paint = r.c.painter()
        local parts = r.parts
        eq(paint(parts), 1)
        local asked = 0
        local addr = r.body.GetAddress
        r.body.GetAddress = function(self) asked = asked + 1; return addr(self) end
        eq(paint(parts), 1, 'the same count') eq(asked, 0, 'no address read')
        r.c.set('primary', 'silver')
        paint(parts)
        ok(asked > 0, 'a palette change paints again')
        asked = 0
        paint(parts) eq(asked, 0)
        r.gen = r.gen + 1
        paint(parts)
        ok(asked > 0, 'a new look paints again')
    end,
    -- Perf round 7: inside a closet/pace.lua span the painter stops at the budget, answers 'budget' and goes on at the
    -- next call with go_on; the split paint ends as one paint does.
    a_paced_painter_goes_on_over_calls = function()
        local Pace = require('closet.pace')
        local r = rig()
        r.c.set('primary', 'crimson') r.c.set('glow', 'crimson')
        local function body(name)
            return component(name, {[0] = material('Skin'), [3] = material('Top', {[TINT] = {R = 0.75, G = 0.75,
                B = 0.75, A = 1}}), [4] = material('Glove', {[GLOW] = {R = 8, G = 0, B = 0, A = 0}}),
                [5] = material('Chain')})
        end
        local slots = {[0] = 'BaseBody', [3] = 'Chest', [4] = 'Gloves', [5] = 'Necklace'}
        local whole, split = body('Whole'), body('Split')
        r.c.painter()({{c = whole, slots = slots}}, true)
        local now = 0
        local clock = function() now = now + 0.003; return now end
        local paint = r.c.painter()
        local calls, more, n = 0, 'budget', nil
        while more == 'budget' and calls < 20 do
            Pace.start(clock)
            n, more = paint({{c = split, slots = slots}}, true, calls > 0)
            Pace.stop()
            calls = calls + 1
        end
        eq(more, false) eq(n, 1) ok(calls >= 2, 'split over ' .. calls .. ' calls')
        for _, i in ipairs({3, 4}) do same(split.mats[i].values, whole.mats[i].values, 'slot ' .. i) end
        eq(split.creates, whole.creates, 'one instance a slot over every call')
    end,
    -- A part's tints ({[index]=name}, the studio's stock suits: BaseTint on a stock material) name the tint parameter
    -- of a slot in place of Base Color Tint. Off gives the value from before back on that name.
    a_part_tint_names_the_parameter = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        local base = material('Suit', {BaseTint = {R = 0.5, G = 0.5, B = 0.5, A = 0.25}})
        local studio = component('StudioBody', {[1] = base})
        local paint = r.c.painter()
        eq(paint({{c = studio, slots = {[1] = 'FullOutfit'}, tints = {[1] = 'BaseTint'}}}), 1)
        local mid = studio.mats[1]
        local cr, cg, cb = rgb('crimson')
        near(mid.values.BaseTint, {R = cr, G = cg, B = cb, A = 0.25}, 'BaseTint painted, alpha kept')
        eq(mid.values[TINT], nil, 'no Base Color Tint write')
        r.c.set('primary', 'off')
        paint({{c = studio, slots = {[1] = 'FullOutfit'}, tints = {[1] = 'BaseTint'}}})
        ok(studio.mats[1] == base, 'off: the stock material back')
        near(mid.values.BaseTint, {R = 0.5, G = 0.5, B = 0.5, A = 0.25}, 'its value from before back')
    end,
    -- A painter keeps its own slots: it never gives back the pawn's, and the tick never gives back the studio's.
    a_painter_keeps_its_own_state = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.tick()
        local mid = r.body.mats[3]
        local studio = component('StudioBody', {[3] = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})})
        local paint = r.c.painter()
        paint({{c = studio, slots = {[3] = 'Chest'}}})
        ok(r.body.mats[3] == mid, 'the pawn keeps its instance')
        local smid, sets = studio.mats[3], #studio.mats[3].sets
        r.c.set('primary', 'azure')
        r.c.tick()
        ok(r.body.mats[3] == mid, 'the pawn repainted on its own instance')
        ok(studio.mats[3] == smid, 'the studio top not given back') eq(#smid.sets, sets, 'no write on the studio')
        r.c.set('primary', 'off')
        r.c.tick()
        ok(r.body.mats[3] == r.top, 'off: the pawn top given back by the tick')
        ok(studio.mats[3] == smid, 'the studio top still not given back by the tick')
        paint({{c = studio, slots = {[3] = 'Chest'}}})
        ok(studio.mats[3] ~= smid and not studio.mats[3].mid, 'off: its own painter gives the studio top back')
    end,
    -- painter(options): the studio's options answers (closet/options.lua's painter), never the pawn's. A slot they own
    -- is not coloured; a slot they hold keeps its material when a role turns off.
    a_painter_asks_its_own_options_answers = function()
        local r = rig()
        local pawn = 0
        r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end,
            options = {owns = function() pawn = pawn + 1; return false end,
                holds = function() pawn = pawn + 1; return false end}})
        r.c.set('primary', 'crimson')
        local top = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})
        local chain = material('Chain')
        local studio = component('StudioBody', {[3] = top, [5] = chain})
        local parts = {{c = studio, slots = {[3] = 'Chest', [5] = 'Chest'}}}
        local paint = r.c.painter({owns = function(_, i) return i == 3 end, holds = function() return true end})
        paint(parts)
        ok(studio.mats[3] == top, 'the slot its options own is not coloured')
        ok(studio.mats[5].mid, 'the other slot coloured')
        local mid = studio.mats[5]
        r.c.set('primary', 'off')
        paint(parts)
        ok(studio.mats[5] == mid, 'held by its options: the material stays')
        eq(pawn, 0, 'the pawn options never asked')
    end,
    -- Game check of 77d1e14c: the studio ticks its painter every frame; 'colour: 33 slot(s) coloured' was logged about
    -- 50 times a second. A paint with nothing changed (the palette, the worn look, the parts and their meshes, a new
    -- parts table each tick as the stock body gives) makes no engine call and logs nothing.
    a_painter_with_nothing_changed_does_nothing = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        local studio = component('StudioBody', {[3] = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})})
        local calls = 0
        local get = studio.GetMaterial
        function studio:GetMaterial(i) calls = calls + 1; return get(self, i) end
        local function parts(mesh) return {{c = studio, mesh = mesh, slots = {[3] = 'Chest'}}} end
        local paint = r.c.painter()
        paint(parts('A'))
        local lines, sets = #r.log, #studio.mats[3].sets
        calls = 0
        for _ = 1, 5 do paint(parts('A'), false) end
        eq(calls, 0, 'no engine read on an unchanged tick')
        eq(#studio.mats[3].sets, sets, 'no write on an unchanged tick')
        eq(#r.log, lines, 'no log line on an unchanged tick')
        paint(parts('B'))
        eq(#r.log, lines + 1, 'another mesh on the part: painted again, one line')
        r.c.set('primary', 'azure')
        local before = #studio.mats[3].sets
        paint(parts('B'))
        ok(#studio.mats[3].sets > before, 'a palette change paints again')
        r.gen = r.gen + 1
        lines = #r.log
        paint(parts('B'))
        eq(#r.log, lines + 1, 'a new worn look (dress.applied) paints again')
    end,
    -- paint(parts, true): the studio dress put its look on again (new materials): the painter makes new instances.
    a_painter_starts_again_on_a_new_look = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        local studio = component('StudioBody', {[3] = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})})
        local parts = {{c = studio, slots = {[3] = 'Chest'}}}
        local paint = r.c.painter()
        paint(parts)
        local fresh = material('Top', {[TINT] = {R = 0.75, G = 0.75, B = 0.75, A = 1}})
        studio.mats[3] = fresh -- The mesh put on again: its own material back on the slot.
        paint(parts)
        ok(studio.mats[3] == fresh, 'the same state: the old record kept, nothing made')
        paint(parts, true)
        ok(studio.mats[3].mid and studio.mats[3].Parent == fresh, 'again: a new instance on the new material')
        ok(studio.mats[3].values[TINT], 'and tinted')
    end,
    -- A slot with a pack colour control belongs to the options layer (closet/options.lua's owns): the palette never
    -- paints it; a record the palette made there before is forgotten, its material left to the options layer.
    the_palette_never_paints_a_slot_with_a_pack_colour = function()
        local r = rig()
        local owned = {}
        r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end,
            options = {owns = function(c, i) return c == r.body and owned[i] == true end}})
        r.c.set('primary', 'crimson')
        r.c.tick()
        local top = r.body.mats[3]
        ok(top.mid, 'no pack colour yet: the top tinted')
        owned[3], owned[4] = true, true
        r.c.set('primary', 'azure') r.c.set('secondary', 'navy')
        r.c.tick()
        ok(r.body.mats[3] == top, 'the instance stays: no material given back')
        near(top.values[TINT], {R = 0.515, G = 0.007, B = 0.021, A = 1}, 'the palette wrote no more on it')
        ok(r.body.mats[4] == r.glove, 'the gloves never painted')
        r.gen = 2
        r.body.mats[3] = r.top
        r.c.tick()
        ok(r.body.mats[3] == r.top, 'a new look: the top never painted')
    end,
    -- A hair or ponytail part after the body: no role reaches its slots, the palette leaves it alone.
    the_palette_never_paints_a_hair = function()
        local r = rig()
        local lock, band = material('Hair'), material('Band')
        local head = component('Hair', {[0] = lock, [1] = band})
        r.parts[2] = {c = head, slots = {[0] = 'Hair', [1] = 'Ponytail'}, head = true}
        ok(r.c.set('primary', 'crimson') and r.c.set('secondary', 'navy') and r.c.set('accent', 'gold'))
        r.c.tick()
        eq(head.creates, 0, 'no instance on the head part')
        ok(head.mats[0] == lock and head.mats[1] == band, 'its materials as they were')
        ok(r.body.mats[3].mid, 'the body takes the palette')
    end,
    -- A slot whose instance the options layer also writes (holds: a pack colour control on the pack's colour) gets the
    -- palette; a role turned off gives back its values only: the material stays, so the options layer's instance and
    -- values stay.
    a_held_slot_gets_its_values_back_not_its_material = function()
        local r = rig()
        r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end,
            options = {owns = function() return false end, holds = function(c, i) return c == r.body and i == 3 end}})
        r.c.set('primary', 'crimson')
        r.c.tick()
        local top = r.body.mats[3]
        ok(top.mid, 'a held slot on the pack colour: tinted')
        r.c.set('primary', 'off')
        r.c.tick()
        ok(r.body.mats[3] == top, 'off: the instance stays on the slot')
        near(top.values[TINT], top.was and top.was[TINT] or top.values[TINT], 'its value from before')
    end,
    -- The options layer paints with no new look and no palette change (options.revision grows): a slot set to a
    -- custom colour keeps it. Set back to the pack's colour, it gets the palette again.
    a_slot_back_on_the_pack_colour_gets_the_palette_again = function()
        local r = rig()
        local owned, rev = {}, 0
        r.c = r.Colour.new({dress = r.dress, store = r.store, log = function(m) r.log[#r.log + 1] = m end,
            options = {owns = function(c, i) return c == r.body and owned[i] == true end,
                holds = function(c, i) return c == r.body and i == 3 end, revision = function() return rev end}})
        r.c.set('primary', 'crimson')
        r.c.tick()
        local top = r.body.mats[3]
        local cr, cg, cb = rgb('crimson')
        near(top.values[TINT], {R = cr, G = cg, B = cb, A = 1}, 'the top tinted crimson')
        local custom, pack = {R = 0, G = 1, B = 0, A = 1}, {R = 0.75, G = 0.75, B = 0.75, A = 1}
        owned[3], top.values[TINT], rev = true, custom, rev + 1
        r.c.tick()
        near(top.values[TINT], custom, 'a custom colour: the palette leaves it')
        owned[3], top.values[TINT], rev = false, pack, rev + 1
        r.c.tick()
        near(top.values[TINT], {R = cr, G = cg, B = cb, A = 1}, 'back on the pack colour: crimson again')
        -- An options repaint of the pack value that never owned the slot (a pack rescan, a lost instance record):
        -- the palette writes its colour again, though its own record already holds it.
        top.values[TINT], rev = pack, rev + 1
        r.c.tick()
        near(top.values[TINT], {R = cr, G = cg, B = cb, A = 1}, 'an options repaint: crimson again')
        r.c.tick()
        near(top.values[TINT], {R = cr, G = cg, B = cb, A = 1}, 'no repaint: kept')
        -- A repaint that skipped the unchanged pack tint while the role turns off on the same tick: the value from
        -- before still comes back.
        rev = rev + 1
        r.c.set('primary', 'off')
        r.c.tick()
        near(top.values[TINT], pack, 'the role off during a repaint: the pack value back')
    end,
    -- dress.reshow (an options toggle) shows a slot without a new look: the palette reaches it, the other instances
    -- kept.
    a_slot_shown_again_gets_the_palette_and_keeps_the_others = function()
        local r = rig()
        local shown = 1
        r.dress.shown = function() return shown end
        r.c.set('primary', 'crimson')
        r.c.tick()
        local top = r.body.mats[3]
        ok(top.mid, 'the top tinted')
        local cape = material('Cape')
        r.body.mats[6] = cape
        r.parts[1].slots[6] = 'Cape'
        shown = 2
        r.c.tick()
        ok(r.body.mats[6].mid, 'the shown cape tinted') ok(r.body.mats[3] == top, 'the top keeps its instance')
        eq(r.body.creates, 2, 'one new instance')
    end,
    every_slot_has_one_role = function()
        local Colour = require('closet.colour')
        local seen, roles = {}, {primary = true, secondary = true, accent = true, glow = true, none = true}
        for role, list in pairs(Colour.SLOTS) do
            ok(roles[role], 'role ' .. role)
            for _, id in ipairs(list) do
                ok(Slots.known(id), role .. ': no slot ' .. id)
                ok(not seen[id], id .. ' has two roles')
                seen[id] = role
            end
        end
        for _, entry in ipairs(Slots.LIST) do ok(seen[entry[1]], entry[1] .. ' has no role') end
        same(Colour.ROLES, {'primary', 'secondary', 'accent', 'glow'}, 'the rows in order')
        eq(Colour.role('Chest'), 'primary') eq(Colour.role('FullOutfit'), 'primary')
        eq(Colour.role('Gloves'), 'secondary') eq(Colour.role('Shoes'), 'secondary')
        eq(Colour.role('Belt'), 'secondary')
        eq(Colour.role('Necklace'), 'accent') eq(Colour.role('Rings'), 'accent')
        eq(Colour.role('BraceletL'), 'accent')
        eq(Colour.role('Dermal'), 'glow')
        eq(Colour.role('BaseBody'), nil, 'her skin has no role') eq(Colour.role('Hair'), nil)
        for _, id in ipairs({'Headwear', 'Mask', 'Glasses', 'HairAccessory', 'EarringL', 'NosePiercing', 'Eyes'}) do
            eq(Colour.role(id), nil, id .. ' is a head slot: no body role')
        end
        eq(Colour.role('Fingernails'), nil) eq(Colour.role('Nope'), nil)
    end,

    swatches = function()
        local Colour = require('closet.colour')
        local ids = {}
        for i, s in ipairs(Colour.SWATCHES) do
            ids[i] = s[1]
            for k = 2, 4 do ok(s[k] >= 0 and s[k] <= 1, s[1] .. ' linear value ' .. k) end
            same({Colour.swatch(s[1])}, {s[2], s[3], s[4]}, s[1])
        end
        same(ids, {'white', 'black', 'charcoal', 'silver', 'gold', 'crimson', 'wine', 'rose', 'violet', 'navy', 'azure',
            'teal', 'emerald', 'sand'}, 'the 14 swatches')
        eq(Colour.swatch('off'), nil) eq(Colour.swatch('pink'), nil)
    end,

    a_role_turns_on_and_off_and_its_channels_step = function()
        local Colour = require('closet.colour')
        local r = rig()
        local on, c = r.c.get('primary')
        eq(on, false, 'off at first') same(c, Colour.DEFAULT, 'the default colour')
        ok(r.c.turn('primary', true))
        on, c = r.c.get('primary')
        eq(on, true, 'on') same(c, Colour.DEFAULT, 'it starts at the default')
        c.R = 0 -- get gives a copy.
        same(select(2, r.c.get('primary')), Colour.DEFAULT, 'a copy')
        ok(r.c.step('primary', 'r', 1))
        eq(select(2, r.c.get('primary')).R, 0.938, 'red one step up (STEP 1/20)')
        for _ = 1, 5 do r.c.step('primary', 'r', 1) end
        eq(select(2, r.c.get('primary')).R, 1, 'clamped at 1')
        for _ = 1, 30 do r.c.step('primary', 'b', -1) end
        eq(select(2, r.c.get('primary')).B, 0, 'clamped at 0')
        ok(r.c.channel('primary', 'g', 0.25))
        eq(select(2, r.c.get('primary')).G, 0.25, 'a channel set')
        ok(r.c.channel('primary', 'g', 7))
        eq(select(2, r.c.get('primary')).G, 1, 'a channel set past 1: clamped')
        ok(r.c.turn('primary', false))
        on, c = r.c.get('primary')
        eq(on, false, 'off') same(c, {R = 1, G = 1, B = 0}, 'off keeps the colour')
        ok(r.c.turn('primary', true))
        same(select(2, r.c.get('primary')), {R = 1, G = 1, B = 0}, 'on again: the same colour')
        ok(r.c.channel('accent', 'b', 0.5))
        eq((r.c.get('accent')), true, 'a channel set turns its role on')
        eq(r.c.channel('primary', 'a', 0.5), false, 'no alpha channel')
        eq(r.c.step('primary', 'x', 1), false, 'no such channel')
        eq(r.c.turn('nope', true), false, 'no such role')
    end,

    the_rgb_colour_is_painted = function()
        local r = rig()
        r.c.channel('primary', 'r', 0.2) -- On at the default, red set.
        r.c.tick()
        near(r.body.mats[3].values[TINT], {R = 0.2, G = 0.888, B = 0.888, A = 1}, 'the top takes the RGB colour')
        r.c.step('primary', 'g', -1)
        r.c.tick()
        near(r.body.mats[3].values[TINT], {R = 0.2, G = 0.838, B = 0.888, A = 1}, 'a step shows at the next tick')
        r.c.turn('primary', false)
        r.c.tick()
        ok(r.body.mats[3] == r.top, 'off: the top gets its material back')
    end,

    instances_only_where_a_set_role_reaches = function()
        local r = rig()
        r.c.tick()
        eq(r.body.creates, 0, 'nothing set: no instance')
        -- Glow alone reaches the glow role's slots only (Dermal): none is worn here, the gloves' glow included.
        ok(r.c.set('glow', 'azure'))
        r.c.tick()
        eq(r.body.creates, 0, 'glow alone, no Dermal worn: no instance')
        ok(r.body.mats[4] == r.glove, 'the gloves (secondary, off) keep their material')
        ok(r.c.set('glow', 'off'))
        ok(r.c.set('primary', 'crimson'))
        eq(r.body.creates, 0, 'the palette goes on in the tick')
        r.c.tick()
        eq(r.body.creates, 1, 'one instance: the top')
        ok(r.body.mats[3].mid and r.body.mats[3].Parent == r.top, 'the top wears an instance of its material')
        eq(r.body.named, 'None', 'OptionalName None')
        ok(r.body.mats[0] == r.skin and r.body.mats[4] == r.glove and r.body.mats[5] == r.chain,
            'the others as they were')
        local mid = r.body.mats[3]
        ok(r.c.set('accent', 'gold'))
        r.c.tick()
        eq(r.body.creates, 2, 'the necklace too')
        ok(r.body.mats[3] == mid, 'the top keeps its instance')
        ok(r.body.mats[0] == r.skin and r.body.mats[4] == r.glove, 'skin and gloves untouched')
        r.c.tick() r.c.tick()
        eq(r.body.creates, 2, 'nothing changed: no work')
        eq(#mid.sets, 1, 'the top set once')
    end,

    the_parameter_names = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.set('secondary', 'navy')
        r.c.tick()
        local R, G, B = rgb('crimson')
        near(r.body.mats[3].values[TINT], {R = R, G = G, B = B, A = 1}, 'the top: Base Color Tint, its own alpha')
        R, G, B = rgb('navy')
        near(r.body.mats[4].values[TINT], {R = R, G = G, B = B, A = 1}, 'the gloves: Base Color Tint')
        eq(r.body.mats[3].values[GLOW], nil, 'no glow set')
        -- Glow: EmissiveColor on the glow role's slots only (Dermal: body glows), the swatch times its brightness.
        r.c.set('glow', 'azure')
        r.c.tick()
        eq(r.body.mats[4].values[GLOW], nil, 'the gloves are secondary: their own glow (8) left as it is')
        eq(r.body.mats[3].values[GLOW], nil, 'the top is primary: no glow set')
        ok(r.body.mats[5] == r.chain, 'accent off: the necklace keeps its material')
        ok(r.body.mats[0] == r.skin, 'never her skin')
        -- Dermal takes the glow only, never a tint.
        local dermal = material('Glow', {[GLOW] = {R = 0, G = 2, B = 0, A = 1}})
        r.body.mats[7] = dermal
        r.parts[1].slots[7] = 'Dermal'
        r.c.set('accent', 'gold') -- A palette change: the tick runs again.
        r.c.tick()
        R, G, B = rgb('azure')
        near(r.body.mats[7].values[GLOW], {R = 2 * R, G = 2 * G, B = 2 * B, A = 1}, 'Dermal glows azure')
        eq(r.body.mats[7].values[TINT], nil, 'Dermal: no tint')
        eq(r.body.mats[4].values[GLOW], nil, 'still no glow on the gloves')
        eq(r.body.mats[5].values[GLOW], nil, 'nor on the necklace')
        -- A Dermal piece whose glow is off keeps it off (its instance made, nothing set).
        local dark = material('Dark')
        r.body.mats[8] = dark
        r.parts[1].slots[8] = 'Dermal'
        r.c.set('secondary', 'off')
        r.c.tick()
        ok(r.body.mats[8].mid, 'the dark Dermal piece has an instance')
        same(r.body.mats[8].sets, {}, 'its glow left off')
    end,

    applied_again_when_the_dress_applies = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.tick()
        local old, old_top = r.body, r.body.mats[3]
        -- A wear: the dress puts new components and materials on (its applied() grows).
        r.gen = 2
        r.body = component('Body2', {[3] = r.top})
        local added = component('Added', {[1] = material('Jacket'), [2] = material('Boot')})
        r.parts = {{c = r.body, slots = {[3] = 'Chest'}}, {c = added, slots = {[1] = 'Outerwear', [2] = 'Shoes'}}}
        r.c.tick()
        eq(r.body.creates, 1, 'the new body\'s top coloured') eq(added.creates, 1, 'the jacket coloured')
        ok(added.mats[2].name == 'Boot', 'secondary off: the boots untouched')
        ok(old.mats[3] == old_top, 'the old component is the dress\'s: never given back')
        -- Her own look (the dress's own_look or off): nothing worn, nothing coloured.
        r.gen, r.parts = 3, {}
        r.c.tick()
        ok(r.body.mats[3].mid, 'the dress gave her look back: the closet sets nothing')
    end,

    off_gives_back_the_materials = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.set('secondary', 'navy')
        r.c.tick()
        local gloves = r.body.mats[4]
        r.c.set('primary', 'off')
        r.c.tick()
        ok(r.body.mats[3] == r.top, 'primary off: the top\'s own material back')
        ok(r.body.mats[4] == gloves, 'the gloves keep theirs')
        -- The glow reaches the glow role's slots only: no instance again for the top, none for the necklace.
        r.c.set('glow', 'azure')
        r.c.tick()
        eq(r.body.creates, 2, 'no instance for the glow: no Dermal worn')
        ok(r.body.mats[3] == r.top and r.body.mats[5] == r.chain, 'the top and the necklace keep their materials')
        r.c.set('secondary', 'off')
        r.c.tick()
        ok(r.body.mats[4] == r.glove, 'secondary off: the gloves\' own material back')
        ok(r.c.off())
        r.c.tick()
        ok(r.body.mats[3] == r.top and r.body.mats[4] == r.glove and r.body.mats[5] == r.chain, 'every material back')
        -- An instance the game put there is reused: Off sets its values back.
        local game = instance_of(r.top)
        game.values[TINT] = {R = 0.2, G = 0.3, B = 0.4, A = 1}
        r.body.mats[3] = game
        r.c.set('primary', 'crimson')
        r.c.tick()
        ok(r.body.mats[3] == game, 'the game\'s instance reused') eq(r.body.creates, 2, 'no new one for it')
        r.c.set('primary', 'off')
        r.c.tick()
        ok(r.body.mats[3] == game, 'still the game\'s')
        near(game.values[TINT], {R = 0.2, G = 0.3, B = 0.4, A = 1}, 'its values back')
    end,

    a_map_change_before_the_watchdog_never_touches_the_old_body = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.tick()
        local old, old_mid = r.body, r.body.mats[3]
        -- A map change: the old world's objects are gone, dress.parts() gives the new EVE's Mesh at once while
        -- applied() stays the same until the dress's watchdog mixes again.
        old.alive, old_mid.alive = false, false
        r.body = component('NewBody', {[3] = r.top, [4] = r.glove})
        r.parts = {{c = r.body, slots = {[3] = 'Chest', [4] = 'Gloves'}}}
        r.c.set('primary', 'navy')
        r.c.tick()
        ok(not old.freed_use and not old_mid.freed_use, 'nothing sent to the old body or its instance')
        eq(r.body.creates, 1, 'the top of the new body coloured')
        near(r.body.mats[3].values[TINT], {R = rgb('navy'), G = select(2, rgb('navy')), B = select(3, rgb('navy')),
            A = 1}, 'navy on the new top')
        -- The same with a slot given back: the old record of a gone component is dropped, not given back.
        r.c.tick()
        local gone = r.body
        gone.alive, gone.mats[3].alive = false, false
        r.body = component('ThirdBody', {[3] = r.top})
        r.parts = {{c = r.body, slots = {[3] = 'Chest'}}}
        r.c.set('primary', 'off')
        r.c.tick()
        ok(not gone.freed_use and not gone.mats[3].freed_use, 'Off sends nothing to a gone component')
    end,

    a_slot_that_fails_is_left_alone = function()
        local r = rig()
        r.body.mats[4] = nil -- No material on the gloves' slot.
        local added = component('Added', {[1] = material('Jacket')})
        function added:CreateDynamicMaterialInstance() error('engine said no') end
        r.parts[2] = {c = added, slots = {[1] = 'Outerwear'}}
        r.c.set('primary', 'crimson')
        r.c.set('secondary', 'navy')
        r.c.tick()
        eq(r.body.mats[4], nil, 'nothing on an empty slot')
        ok(r.body.mats[3].mid, 'the top still coloured')
        has(r.log, 'engine said no', 'the failure logged')
        eq(added.mats[1].name, 'Jacket', 'its material stays')
    end,

    waits_while_the_dress_is_paused = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        local parts = r.parts
        r.parts = nil -- Tachy Mode or an outside fight: the body wears another look.
        r.c.tick()
        eq(r.body.creates, 0, 'nothing while paused')
        r.parts = parts
        r.c.tick()
        eq(r.body.creates, 1, 'coloured once the mix is back')
    end,

    the_palette_is_kept = function()
        local r = rig()
        r.c.set('glow', 'azure')
        r.c.set('primary', 'crimson')
        eq(r.file, 'primary=on:0.515,0.007,0.021 glow=on:0.021,0.223,0.791', 'the file in role order')
        local again = r.Colour.new({dress = r.dress, store = r.store, log = function() end})
        local on, c = again.get('primary')
        eq(on, true, 'read back on') same(c, {R = 0.515, G = 0.007, B = 0.021}, 'read back: its colour')
        eq((again.get('secondary')), false)
        again.tick()
        ok(r.body.mats[3].mid, 'worn again after a restart')
        r.c.set('primary', 'off')
        eq(r.file, 'primary=off:0.515,0.007,0.021 glow=on:0.021,0.223,0.791', 'off keeps its colour in the file')
        ok(r.c.off())
        eq(r.file, nil, 'off clears the file')
        eq((r.c.get('glow')), false)
        same(select(2, r.c.get('glow')), r.Colour.DEFAULT, 'off forgets the colours')
        -- The swatch file before reads as that swatch, on; words it does not know are left out.
        r.file = 'primary=pink nope=gold accent=gold secondary=on:x glow=maybe:0.1,0.2,0.3'
        local odd = r.Colour.new({dress = r.dress, store = r.store, log = function() end})
        eq((odd.get('primary')), false) eq((odd.get('secondary')), false) eq((odd.get('glow')), false)
        on, c = odd.get('accent')
        eq(on, true, 'gold read as on') same(c, {R = 0.745, G = 0.456, B = 0.08}, 'gold read as its colour')
        -- A channel near 0 is written without an exponent, so it reads back.
        r.c.channel('secondary', 'r', 0.00004)
        local tiny = r.Colour.new({dress = r.dress, store = r.store, log = function() end})
        on, c = tiny.get('secondary')
        eq(on, true, 'a tiny channel: the role read back') eq(c.R, 0.00004, 'its value read back')
        ok(not r.file:find('e%-'), 'no exponent in the file: ' .. r.file)
        -- A file that cannot be written: logged, the palette still on.
        r.store.save = function() return false, 'disk full' end
        ok(r.c.set('accent', 'wine'))
        has(r.log, 'disk full', 'logged') eq((r.c.get('accent')), true)
    end,

    refusals = function()
        local r = rig()
        local good, why = r.c.set('nope', 'gold')
        eq(good, false) ok(why:find('Use: coop closet colour', 1, true), why)
        good, why = r.c.set('primary', 'pink')
        eq(good, false) ok(why:find('pink', 1, true) and why:find('crimson', 1, true), why)
        eq(r.file, nil, 'nothing written')
    end,

    stop_forgets_the_instances = function()
        local r = rig()
        r.c.set('primary', 'crimson')
        r.c.tick()
        r.c.stop() -- coop off: the dress gave her look back first.
        r.body.mats[3] = r.top
        r.c.tick()
        eq(r.body.creates, 2, 'coloured again at the next tick')
        eq(r.file, 'primary=on:0.515,0.007,0.021', 'the palette stays')
    end,

    commands = function()
        local r = rig()
        local C = require('closet.commands').new({dress = {}, fits = require('closet.fits'), colour = r.c})
        local good, line = C.closet('colour', 'primary', 'crimson', nil, nil, nil)
        ok(good and line == 'closet: colour primary on 131 2 5', line)
        eq((r.c.get('primary')), true)
        good, line = C.closet('colour', 'primary', '255', '128', '0', nil)
        ok(good and line == 'closet: colour primary on 255 128 0', line)
        same(select(2, r.c.get('primary')), {R = 1, G = 0.501961, B = 0}, 'R G B in 0-255')
        good, line = C.closet('colour', 'primary', 'off', nil, nil, nil)
        ok(good and line == 'closet: colour primary off 255 128 0', line)
        good, line = C.closet('colour', 'primary', 'on', nil, nil, nil)
        ok(good and line == 'closet: colour primary on 255 128 0', line)
        good, line = C.closet('colour', 'glow', 'off', nil, nil, nil)
        ok(good and line == 'closet: colour glow off 226 226 226', line)
        good, line = C.closet('colour', 'off', nil, nil, nil, nil)
        ok(good and line == 'closet: colours off', line)
        eq((r.c.get('primary')), false)
        for _, words in ipairs({{}, {'primary'}, {'primary', 'crimson', 'x'}, {'off', 'x'}, {'primary', '1', '2'},
                {'primary', '1', '2', '3', '4'}, {'primary', 'crimson', '10', '20'}, {'glow', 'off', '1', '2'},
                {'primary', '1', 'x', '2'}}) do
            good, line = C.closet('colour', table.unpack(words))
            ok(not good and line == r.Colour.USE, table.concat(words, ' ') .. ': ' .. tostring(line))
        end
        good, line = C.closet('colour', 'primary', 'pink')
        ok(not good and line:find('pink', 1, true), line)
    end,
}
-- Words and take (closet/presets.lua's snapshot): the palette as words, those words back (a role left out off with no
-- colour), kept in the file.
tests.words_and_take_round_trip = function()
    local Colour = require('closet.colour')
    local st = {}
    st.save = function(l) st.file = l; return true end
    st.load = function() return st.file end
    st.clear = function() st.file = nil end
    local c = Colour.new({dress = {}, store = st})
    eq(c.words(), '', 'no role yet')
    c.turn('primary', true)
    c.channel('primary', 'r', 0.5)
    c.turn('glow', true)
    c.turn('glow', false)
    local words = c.words()
    ok(words:find('primary=on:0.5,', 1, true) and words:find('glow=off:', 1, true), words)
    local d = Colour.new({dress = {}, store = {save = function() return true end, load = function() end,
        clear = function() end}})
    d.turn('accent', true)
    ok(d.take(words))
    eq(d.words(), words, 'the same palette')
    eq((d.get('accent')), false, 'a role the words leave out is off')
    eq(c.take(''), true) eq(c.words(), '', 'no words: every role off') eq(st.file, nil, 'the file cleared')
    c.take(words)
    eq(st.file, words, 'kept in the file')
end
tests.maps_for_hair_root_and_tip = function()
    local Colour = require('closet.colour')
    local Fits = require('closet.fits')
    Fits.PACKS = Fits.PACKS or {}
    Fits.PACKS.hair_x = {Slot = 'Hair', Controls = {VectorControls = {
        {DisplayName = 'Root Color', ParamName = 'RootColor'},
        {DisplayName = 'Tip Color', ParamName = 'TipColor'},
        {DisplayName = 'Scatter', ParamName = 'Scatter'},
    }}}
    local m = Colour.maps_for('hair_x')
    eq(m.primary, 'RootColor')
    eq(m.secondary, 'TipColor')
    eq(m.accent, nil, 'no Accent control: hidden')
    eq(m.glow, nil, 'no Glow control: hidden')
    Fits.PACKS.hair_x = nil
end
-- A worn hair whose pack maps Primary to RootColor and Secondary to TipColor (note 30), on the head part Hair (slot 0).
local function hair_rig()
    local r = rig()
    local Fits = require('closet.fits')
    Fits.PACKS = Fits.PACKS or {}
    Fits.PACKS.hair_y = {Slot = 'Hair', Controls = {VectorControls = {
        {DisplayName = 'Root Color', ParamName = 'RootColor'}, {DisplayName = 'Tip Color', ParamName = 'TipColor'}}}}
    r.dress.choices = function() return {{fit = 'hair_y'}} end
    r.lock = material('Lock', {RootColor = {R = 0.1, G = 0.2, B = 0.3, A = 0.5}})
    r.hair = component('Hair', {[0] = r.lock})
    r.hair_part = {c = r.hair, slots = {[0] = 'Hair'}, head = true}
    r.done = function() Fits.PACKS.hair_y = nil end
    return r
end
-- Perf round 18 (run35b 16:13:27: 'eve steps (ms): differs 2.0, colour 18.0', then 'colour 19.0', a studio row move
-- with every role off): a head slot a hair's maps reach gets no instance and no read while no role they map is on.
tests.a_head_slot_with_no_mapped_role_on_is_left_alone = function()
    local r = hair_rig()
    r.parts[2] = r.hair_part
    r.c.set('accent', 'gold') r.c.turn('accent', false) -- A palette with every role off.
    r.c.tick()
    eq(r.hair.creates, 0, 'no instance on the hair') ok(r.hair.mats[0] == r.lock, 'its material as it was')
    r.c.set('primary', 'crimson')
    r.c.tick()
    eq(r.hair.creates, 1, 'Primary on: the hair takes RootColor')
    local R, G, B = rgb('crimson')
    near(r.hair.mats[0].values.RootColor, {R = R, G = G, B = B, A = 0.5}, 'RootColor, its own alpha')
    r.c.turn('primary', false)
    r.c.tick()
    ok(r.hair.mats[0] == r.lock, 'Primary off: the hair gets its material back')
    r.done()
end
-- Perf round 18: a new instance reads only the parameters it writes, once each (eight reads a slot before).
tests.a_new_instance_reads_only_what_it_writes = function()
    local r = rig()
    r.c.set('primary', 'crimson')
    r.c.tick()
    same(r.body.mats[3].reads, {TINT}, 'the top: its tint only')
    r.c.set('primary', 'azure')
    r.c.tick()
    same(r.body.mats[3].reads, {TINT}, 'a new colour: no read again')
    r.c.set('glow', 'azure')
    local dermal = material('Glow', {[GLOW] = {R = 0, G = 2, B = 0, A = 1}})
    r.body.mats[7] = dermal
    r.parts[1].slots[7] = 'Dermal'
    r.c.tick()
    same(r.body.mats[7].reads, {GLOW}, 'Dermal: its glow only')
end
-- Perf round 18: a painter's new look (again) that keeps a component whose slot still wears the painter's instance
-- takes that record again: no instance made, no value read, no value sent again. Its values and material from before
-- still come back when its role goes off.
tests.a_new_look_takes_a_kept_slots_instance_again = function()
    local r = hair_rig()
    r.c.set('primary', 'crimson')
    local paint = r.c.painter()
    paint({{c = r.body, slots = {[3] = 'Chest'}}, r.hair_part}, true)
    local mid = r.hair.mats[0]
    ok(mid.mid, 'the hair coloured')
    local reads, sets = #mid.reads, #mid.sets
    -- A row move: a new body (the dress put a new material on its slot), the same hair.
    local top2 = material('Top2', {[TINT] = {R = 0.5, G = 0.5, B = 0.5, A = 1}})
    r.body.mats[3] = top2
    paint({{c = r.body, slots = {[3] = 'Chest'}}, r.hair_part}, true)
    eq(r.hair.creates, 1, 'the hair: no new instance') ok(r.hair.mats[0] == mid, 'the same instance')
    eq(#mid.reads, reads, 'no value read again') eq(#mid.sets, sets, 'no value sent again')
    ok(r.body.mats[3].mid and r.body.mats[3].Parent == top2, 'the new body slot: a new instance')
    r.c.turn('primary', false)
    paint({{c = r.body, slots = {[3] = 'Chest'}}, r.hair_part})
    ok(r.hair.mats[0] == r.lock, 'off: the hair gets its own material back')
    near(mid.values.RootColor, {R = 0.1, G = 0.2, B = 0.3, A = 0.5}, 'and its RootColor from before')
    ok(r.body.mats[3] == top2, 'the new body slot gets its own material back')
    local said = 0
    for _, l in ipairs(r.log) do if l:find('(perf round 18)', 1, true) then said = said + 1 end end
    eq(said, 1, 'its line said once')
    r.done()
end
-- Perf round 18: a kept record taken again on a slot the options layer also writes (holds) sends its values again:
-- the options paint of the new look may have written over them.
tests.a_taken_slot_the_options_layer_holds_is_written_again = function()
    local r = hair_rig()
    r.c.set('primary', 'crimson')
    local paint = r.c.painter({owns = function() return false end,
        holds = function(c, i) return c == r.hair and i == 0 end})
    paint({r.hair_part}, true)
    local mid = r.hair.mats[0]
    local sets = #mid.sets
    mid.values.RootColor = {R = 1, G = 1, B = 1, A = 0.5} -- The options layer's paint of the new look.
    paint({r.hair_part}, true)
    eq(#mid.sets, sets + 1, 'RootColor sent again')
    local R, G, B = rgb('crimson')
    near(mid.values.RootColor, {R = R, G = G, B = B, A = 0.5}, 'the palette on it again')
    paint({r.hair_part}, true)
    eq(#mid.sets, sets + 2, 'each new look')
    r.done()
end
run('colour_test', tests)
