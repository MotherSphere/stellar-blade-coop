-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The options layer (closet/options.lua) over a fake dress and a fake store: piece toggles per outfit and variant
-- (followers copy their leader), the chosen variant, values kept only where they differ from the pack, saved values
-- of a gone outfit, variant or slot ignored and said once, the tick that shows a change on the worn look, a shape key
-- read back beside the Body tab's shape (closet/shape.lua) on the same name.
local run = dofile('tests/lua/closet/run.lua')
local Fits = require('closet.fits')
local Options = require('closet.options')

-- A pack suit: two variants; Jacket (3, on) leads Lining (5, off by its own default), Boots (4, on), Mystery (6, off).
local function suit(id)
    return {UniqueFitID = id, DisplayName = 'Suit ' .. id, Slot = 'FullOutfit', File = '~mods\\P\\p.dekcns.json',
        Variants = {{Mesh = '/Game/P/V1.V1', HiddenMats = {}, Materials = {}, Parameters = {}, Name = 'Plain'},
            {Mesh = '/Game/P/V2.V2', HiddenMats = {2}, Materials = {}, Parameters = {}}},
        PieceHints = {},
        UserConfigs = {MaterialToggles = {
            {DisplayName = 'Jacket', MaterialIndex = 3, Value = true},
            {DisplayName = 'Lining', MaterialIndex = 5, Value = false, ControlledBy = 'Jacket'},
            {DisplayName = 'Boots', MaterialIndex = 4, Value = true},
            {DisplayName = 'Mystery', MaterialIndex = 6, Value = false}}}}
end

local function rig(line)
    -- fail: what again and reshow give back (closet/dress.lua's apply gives nil and why when it fails); broken: the
    -- mesh paths that do not load (dress.loads).
    local r = {file = line, log = {}, again = 0, reshown = 0, plan = nil, fail = nil, broken = {}}
    r.store = {save = function(l) r.file = l; return true end, load = function() return r.file end,
        clear = function() r.file = nil end}
    r.dress = {plan = function() return r.plan end,
        again = function() r.again = r.again + 1; if r.fail then return nil, r.fail end return true end,
        reshow = function() r.reshown = r.reshown + 1; if r.fail then return nil, r.fail end return true end,
        loads = function(path) return not r.broken[path] end}
    r.new = function()
        return Options.new({store = r.store, dress = r.dress, head = r.head, log = function(m) r.log[#r.log + 1] = m end})
    end
    r.o = r.new()
    return r
end
local function count(lines, needle)
    local n = 0
    for _, l in ipairs(lines) do if l:find(needle, 1, true) then n = n + 1 end end
    return n
end
-- f() with the suit s in the catalogue, which goes again after.
local function with_suit(f)
    Fits.use({s = suit('s')})
    local good, why = pcall(f)
    Fits.use(nil)
    Fits.CHOSEN = {}
    ok(good, why)
end

-- The engine side of the material values: a component (closet/colour_test.lua's: CreateDynamicMaterialInstance hands
-- back an instance already on the slot, else makes one) whose instances keep each value set and whose SetMorphTarget
-- keeps each curve; textures by object path (StaticFindObject), a Texture2D when F_TEXTURES names it.
local addresses = 0
local function obj(name)
    addresses = addresses + 1
    local o = {name = name, alive = true, address = addresses}
    o.type = function() return 'UObject' end
    function o:IsValid() return self.alive end
    function o:GetAddress() return self.address end
    return o
end
local TEXTURE2D = obj('Texture2D class')
local textures = {}
-- A mod pack's textures the cooked registry does not list: only the asset registry helpers' GetAsset finds them.
local registry = {}
local HELPERS = obj('AssetRegistryHelpers')
function HELPERS:GetAsset(data) return registry[data.ObjectPath] end
StaticFindObject = function(path)
    if path == '/Script/Engine.Texture2D' then return TEXTURE2D end
    if path == '/Script/AssetRegistry.Default__AssetRegistryHelpers' then return HELPERS end
    return textures[path]
end
LoadAsset = function() end
FName = function(s) return s end
local function texture(path)
    local t = obj(path)
    function t:IsA(class) return class == TEXTURE2D end
    textures[path] = t
    return t
end
local function component(name, slots)
    local c = obj(name)
    c.mats, c.creates, c.morphs, c.morph_calls = {}, 0, {}, 0
    for _, i in ipairs(slots) do c.mats[i] = obj(name .. ' material ' .. i) end
    function c:GetMaterial(i) return self.mats[i] end
    function c:SetMaterial(i, m) self.mats[i] = m end
    function c:CreateDynamicMaterialInstance(i, source)
        if source then self.mats[i] = source end
        local now = self.mats[i]
        if not now then return nil end
        if now.mid then return now end
        local m = obj('MID ' .. i)
        m.mid, m.values, m.writes = true, {}, 0
        local function keep(self2, n, v) self2.values[n] = v; self2.writes = self2.writes + 1 end
        m.SetVectorParameterValue = function(self2, n, v)
            keep(self2, n, {R = v.R, G = v.G, B = v.B, A = v.A})
        end
        m.SetScalarParameterValue, m.SetTextureParameterValue = keep, keep
        -- closet/colour.lua reads a vector parameter before it sets one (its value from before).
        m.K2_GetVectorParameterValue = function(self2, n) return self2.values[n] or {R = 0, G = 0, B = 0, A = 1} end
        self.mats[i], self.creates = m, self.creates + 1
        return m
    end
    function c:SetMorphTarget(n, v, remove)
        self.morph_calls = self.morph_calls + 1
        if remove and math.abs(v) <= 1e-5 then self.morphs[n] = nil else self.morphs[n] = v end
    end
    -- As exec 0x14491efb0: the name's value in the curves, else 0.
    function c:GetMorphTarget(n) return self.morphs[n] or 0 end
    return c
end
-- A pack suit with material controls: colours on slots 3 (Top, 0..1), 4 (Glow, an HDR default above its Max) and 5
-- (Lining, follows Top); numbers on 3 (Shine, its own step) and 4 (Opacity, no range); a finish on 3 (Pattern, three
-- textures, the second missing); shape keys FB_Breast (named by ShapeKeyName) and TopReveal (by DisplayName).
local function dyed(id)
    local s = suit(id)
    s.UserConfigs.VectorControls = {
        {DisplayName = 'Top', ParamName = 'Base Color Tint', MaterialIndex = 3, Value = {0.5, 0.5, 0.5, 1},
            Min = {0, 0, 0, 0}, Max = {1, 1, 1, 1}, Step = {0.01, 0.01, 0.01, 0.01},
            Sliders = {true, true, true, false}},
        {DisplayName = 'Glow', ParamName = 'EmissiveColor', MaterialIndex = 4, Value = {32, 0, 0, 1},
            Min = {0, 0, 0, 0}, Max = {10, 10, 10, 1}},
        {DisplayName = 'Lining', ParamName = 'Base Color Tint', MaterialIndex = 5, Value = {0.5, 0.5, 0.5, 1},
            ControlledBy = 'Top'}}
    s.UserConfigs.ScalarControls = {
        {DisplayName = 'Shine', ParamName = 'Metallic', MaterialIndex = 3, Value = 0.5, Min = 0, Max = 1, Step = 0.1},
        {DisplayName = 'Opacity', ParamName = 'Opacity Inner', MaterialIndex = 4, Value = 0.32}}
    s.UserConfigs.TextureOptions = {
        {DisplayName = 'Pattern', ParamName = 'BaseColor', MaterialIndex = 3,
            OptionNames = {'Plain', 'Stripes', 'Dots'}, Textures = {'/Game/P/T0.T0', '/Game/P/T1.T1', '/Game/P/T2.T2'}, Value = 0}}
    s.UserConfigs.ShapeKeys = {
        {DisplayName = 'Breast', ShapeKeyName = 'FB_Breast', Min = -2, Max = 0, Step = 0.5, Value = 0},
        {DisplayName = 'TopReveal', Min = 0, Max = 1, Step = 1, Value = 0}}
    return s
end
-- f(r) with the dyed suit s worn as her body (dress.applied, dress.parts), textures T0 and T2 loading.
local function dyed_rig(f)
    Fits.use({s = dyed('s')})
    textures = {}
    local t0, t2 = texture('/Game/P/T0.T0'), texture('/Game/P/T2.T2')
    local good, why = pcall(function()
        local r = rig()
        r.gen, r.body = 1, component('Body', {3, 4, 5})
        r.parts = {{c = r.body, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
        r.dress.applied = function() return r.gen end
        r.dress.parts = function() return r.parts end
        r.t0, r.t2 = t0, t2
        r.value = function(i, n) local m = r.body.mats[i]; return m.mid and m.values[n] end
        f(r)
    end)
    Fits.use(nil)
    Fits.CHOSEN = {}
    ok(good, why)
end
local function near(got, want, what)
    for _, k in ipairs({'R', 'G', 'B', 'A'}) do
        ok(got and math.abs(got[k] - want[k]) < 1e-6, ('%s: %s %s, want %s'):format(what, k,
            tostring(got and got[k]), tostring(want[k])))
    end
end

-- A head item (Origin 'original', one variant) with colour controls {name=, index=} (MaterialIndex from 0).
local function stock_item(slot, id, colours)
    local list = {}
    for _, c in ipairs(colours) do
        list[#list + 1] = {DisplayName = c.name, ParamName = c.name, MaterialIndex = c.index, Value = {0.5, 0.5, 0.5, 1}}
    end
    return {UniqueFitID = id, DisplayName = id, Slot = slot, Origin = 'original', Variants = {{Mesh = '/Game/' .. id,
        HiddenMats = {}, Materials = {}, Parameters = {}, UserConfigs = {VectorControls = list}}}, PieceHints = {},
        UserConfigs = {MaterialToggles = {}}}
end

local tests = {
    -- painter(): the values on another parts list (the Equipment page's studio), as the tick puts them on dress.parts().
    painter_paints_the_given_parts = function()
        dyed_rig(function(r)
            r.o.tick()
            local studio = component('Studio', {3, 4, 5})
            local n = r.o.painter()({{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}})
            eq(n, 1, 'one part painted')
            for _, i in ipairs({3, 4, 5}) do
                ok(studio.mats[i].mid, 'slot ' .. i .. ' has an instance')
                same(studio.mats[i].values, r.body.mats[i].values, 'slot ' .. i .. ' as the tick put it')
            end
            eq(studio.morph_calls, r.body.morph_calls, 'the same shape keys')
        end)
    end,
    -- A painter keeps its own instances and slots: the tick and the painter never give back or replace each other's,
    -- and holds/owns stay the tick's (closet/colour.lua reads them for the pawn).
    a_painter_keeps_its_own_state = function()
        dyed_rig(function(r)
            r.o.tick()
            local mid, writes, morphs = r.body.mats[3], r.body.mats[3].writes, r.body.morph_calls
            local studio = component('Studio', {3, 4, 5})
            local paint = r.o.painter()
            paint({{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}})
            eq(r.body.mats[3], mid, 'the pawn keeps its instance') eq(mid.writes, writes, 'no write on the pawn')
            eq(r.body.morph_calls, morphs, 'no shape key call on the pawn')
            ok(r.o.holds(r.body, 3), 'holds is the tick state') ok(not r.o.holds(studio, 3), 'not the painter state')
            local smid, swrites, smorphs = studio.mats[3], studio.mats[3].writes, studio.morph_calls
            ok(r.o.step('s', 1, 'colour:1', 1, 'r'))
            r.o.tick()
            near(r.value(3, 'Base Color Tint'), {R = 0.55, G = 0.5, B = 0.5, A = 1}, 'the pawn repainted')
            eq(r.body.mats[3], mid, 'with its own instance')
            eq(studio.mats[3], smid, 'the studio keeps its instance') eq(smid.writes, swrites, 'no write on the studio')
            eq(studio.morph_calls, smorphs, 'no shape key call on the studio')
        end)
    end,
    -- A painter answers holds, owns and shaped for its own state (the studio's colour and shape painters ask them),
    -- never the tick's. paint(parts, true) forgets its state: a shape key lost with a mesh put on again is written again.
    a_painter_answers_for_its_own_state = function()
        dyed_rig(function(r)
            ok(r.o.step('s', 1, 'colour:1', 1, 'r')) ok(r.o.step('s', 1, 'shape:1', -1))
            r.o.tick()
            local studio = component('Studio', {3, 4, 5})
            local parts = {{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
            local paint, answers = r.o.painter()
            paint(parts)
            ok(answers.holds(studio, 3) and answers.owns(studio, 3), 'Top held and set away from the pack on the studio')
            ok(answers.holds(studio, 4) and not answers.owns(studio, 4), 'Glow held on the pack colour')
            eq(answers.shaped(studio, 'FB_Breast'), -0.5, 'the shape key on the studio')
            ok(not answers.holds(r.body, 3), 'not the pawn') eq(answers.shaped(r.body, 'FB_Breast'), nil)
            ok(r.o.holds(r.body, 3) and not r.o.holds(studio, 3), 'the tick answers stay the pawn ones')
            studio.morphs = {} -- The studio body put on again: its curves went with the mesh.
            local writes, reads = studio.mats[3].writes, 0
            local get = studio.GetMaterial
            studio.GetMaterial = function(...) reads = reads + 1; return get(...) end
            paint(parts)
            eq(studio.morphs.FB_Breast, nil, 'the same state: nothing written')
            eq(reads, 0, 'nothing changed (perf round): no material read')
            ok(r.o.step('s', 1, 'colour:1', 1, 'r'))
            paint(parts)
            ok(studio.mats[3].writes > writes, 'a value change paints')
            paint(parts, true)
            eq(studio.morphs.FB_Breast, -0.5, 'again: written again')
        end)
    end,
    a_head_variant_change_rewears_only_the_head = function()
        local item = suit('h')
        item.Slot = 'Hair'
        Fits.use({s = suit('s'), h = item})
        local good, why = pcall(function()
            local r = rig()
            r.rewore = {}
            r.head = {rewear = function(fit) r.rewore[#r.rewore + 1] = fit; return true end, applied = function() return 1 end}
            r.o = r.new()
            r.plan = {body = {fit = 's'}, added = {}, head = {{fit = 'h', slot = 'Hair'}}}
            ok(r.o.set_variant('h', 2))
            r.o.tick() r.o.tick()
            same(r.rewore, {'h'}, 'the head piece put on again once')
            eq(r.again, 0, 'her body is not dressed again')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    head_colours_are_painted = function()
        local item = stock_item('Hair', 'SB.H', {{name = 'RootColor', index = 0}})
        Fits.use({['SB.H'] = item})
        local good, why = pcall(function()
            local r = rig()
            local hair = component('Hair', {0})
            r.dress.applied = function() return 1 end
            r.dress.parts = function() return {{c = hair, fit = 'SB.H', slots = {[1] = 'Hair'}, head = true}} end
            ok(r.o.set('SB.H', 1, 'colour:1', {R = 0.2, G = 0.4, B = 0.6, A = 1}))
            r.o.tick()
            near(hair.mats[0].values.RootColor, {R = 0.2, G = 0.4, B = 0.6, A = 1}, 'RootColor on the hair slot')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    a_slot_whose_instance_was_taken_off_gets_a_new_one = function()
        -- In game (27 Nov 2026) the eye colour painted once, then later changes showed nothing: the slot's material
        -- was put back under the closet's instance, which kept taking the values.
        local item = stock_item('Hair', 'SB.H', {{name = 'RootColor', index = 0}})
        Fits.use({['SB.H'] = item})
        local good, why = pcall(function()
            local r = rig()
            local hair = component('Hair', {0})
            r.dress.applied = function() return 1 end
            r.dress.parts = function() return {{c = hair, fit = 'SB.H', slots = {[1] = 'Hair'}, head = true}} end
            ok(r.o.set('SB.H', 1, 'colour:1', {R = 0.2, G = 0.4, B = 0.6, A = 1}))
            r.o.tick()
            local first = hair.mats[0]
            hair.mats[0] = obj('Hair material 0') -- Something put the slot's own material back.
            ok(r.o.set('SB.H', 1, 'colour:1', {R = 0.9, G = 0.1, B = 0.1, A = 1}))
            r.o.tick()
            ok(hair.mats[0] ~= first, 'a new instance on the slot')
            near(hair.mats[0].values.RootColor, {R = 0.9, G = 0.1, B = 0.1, A = 1}, 'the new colour shows')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    one_control_paints_each_slot_it_lists = function()
        -- A control with MaterialIndices paints every slot it lists: a hair with four slots of one material showed its
        -- every control four times (Schizo's video of 27 Nov 2026).
        local item = stock_item('Hair', 'SB.H', {{name = 'RootColor', index = 0}})
        item.Variants[1].UserConfigs.VectorControls[1].MaterialIndices = {0, 2}
        Fits.use({['SB.H'] = item})
        local good, why = pcall(function()
            local r = rig()
            local hair = component('Hair', {0, 1, 2})
            r.dress.applied = function() return 1 end
            r.dress.parts = function() return {{c = hair, fit = 'SB.H', slots = {[1] = 'Hair'}, head = true}} end
            ok(r.o.set('SB.H', 1, 'colour:1', {R = 0.2, G = 0.4, B = 0.6, A = 1}))
            r.o.tick()
            near(hair.mats[0].values.RootColor, {R = 0.2, G = 0.4, B = 0.6, A = 1}, 'slot 0')
            near(hair.mats[2].values.RootColor, {R = 0.2, G = 0.4, B = 0.6, A = 1}, 'slot 2')
            eq(hair.mats[1].mid, nil, 'slot 1 untouched')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,

    a_head_repaint_follows_head_applied = function()
        Fits.use({['SB.H'] = stock_item('Hair', 'SB.H', {{name = 'RootColor', index = 0}})})
        local good, why = pcall(function()
            local r = rig()
            local made, gen = component('Hair', {0}), 1
            r.head = {applied = function() return gen end}
            r.new_o = r.new()
            r.dress.applied = function() return 1 end
            r.dress.parts = function() return {{c = made, fit = 'SB.H', slots = {}, head = true}} end
            local o = r.new_o
            local red = {R = 0.2, G = 0.4, B = 0.6, A = 1}
            ok(o.set('SB.H', 1, 'colour:1', red))
            o.tick()
            near(made.mats[0].values.RootColor, red, 'painted')
            made, gen = component('Hair again', {0}), 2 -- head.rewear: a new component, dress.applied() kept.
            o.tick()
            near(made.mats[0].values.RootColor, red, 'painted on the new instance')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    a_failed_head_rewear_does_not_dress_the_body_again = function()
        local item = suit('h')
        item.Slot = 'Hair'
        Fits.use({s = suit('s'), h = item})
        local good, why = pcall(function()
            local r = rig()
            local fails = true
            r.head = {rewear = function() if fails then return nil, 'no EVE' end return true end}
            r.o = r.new()
            r.plan = {body = {fit = 's'}, added = {}, head = {{fit = 'h', slot = 'Hair'}}}
            r.o.set_variant('s', 2) r.o.set_variant('h', 2)
            r.o.tick() r.o.tick()
            eq(r.again, 1, 'the body dressed once')
            fails = false
            r.o.tick() r.o.tick()
            eq(r.again, 1, 'not again when the head piece succeeds later')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    a_variant_2_stock_hair_gives_its_ponytail_variant_2_values = function()
        local hair = stock_item('Hair', 'SB.Hair_001', {{name = 'RootColor', index = 1}})
        hair.Variants[2] = {Mesh = '/Game/V2', HiddenMats = {}, Materials = {}, Parameters = {},
            UserConfigs = {VectorControls = {{DisplayName = 'Root', ParamName = 'RootColor', MaterialIndex = 1,
                Value = {0.1, 0.1, 0.1, 1}}}}}
        local pony = stock_item('Ponytail', 'SB.Ponytail_Long', {{name = 'RootColor', index = 0}})
        Fits.use({['SB.Hair_001'] = hair, ['SB.Ponytail_Long'] = pony})
        local good, why = pcall(function()
            local r = rig()
            local h, p = component('Hair', {1}), component('Pony', {0})
            r.dress.applied = function() return 1 end
            r.dress.parts = function()
                return {{c = h, fit = 'SB.Hair_001', slots = {}, head = true},
                    {c = p, fit = 'SB.Ponytail_Long', slots = {}, head = true}}
            end
            ok(r.o.set('SB.Hair_001', 1, 'colour:1', {R = 0.9, G = 0.9, B = 0.9, A = 1}))
            ok(r.o.set_variant('SB.Hair_001', 2))
            local blue = {R = 0.1, G = 0.2, B = 0.8, A = 1}
            ok(r.o.set('SB.Hair_001', 2, 'colour:1', blue))
            r.o.tick()
            near(p.mats[0].values.RootColor, blue, 'variant 2 values, not variant 1')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    a_stock_ponytail_follows_its_hair = function()
        local hair = stock_item('Hair', 'SB.Hair_001', {{name = 'RootColor', index = 1}})
        local pony = stock_item('Ponytail', 'SB.Ponytail_Long', {{name = 'RootColor', index = 0}})
        local pack = stock_item('Hair', 'pack', {{name = 'RootColor', index = 1}})
        pack.Origin = 'custom'
        Fits.use({['SB.Hair_001'] = hair, ['SB.Ponytail_Long'] = pony, pack = pack})
        local good, why = pcall(function()
            local r = rig()
            local h, p = component('Hair', {1}), component('Pony', {0})
            r.dress.applied = function() return 1 end
            r.dress.parts = function()
                return {{c = h, fit = r.hair, slots = {}, head = true},
                    {c = p, fit = 'SB.Ponytail_Long', slots = {}, head = true}}
            end
            r.hair = 'SB.Hair_001'
            local red = {R = 0.9, G = 0.1, B = 0.2, A = 1}
            ok(r.o.set('SB.Hair_001', 1, 'colour:1', red))
            r.o.tick()
            near(h.mats[1].values.RootColor, red, 'the hair')
            near(p.mats[0].values.RootColor, red, "the ponytail takes the hair's value")
            eq(r.file, 'SB.Hair_001 1 colour:1=0.9,0.1,0.2,1', 'only the hair keeps a value')
            -- A pack hair: the ponytail keeps its own.
            r.hair = 'pack'
            r.o.tick()
            ok(r.o.set('SB.Hair_001', 1, 'colour:1', {R = 0.3, G = 0.3, B = 0.3, A = 1}))
            local own = {R = 0.7, G = 0.7, B = 0.7, A = 1}
            ok(r.o.set('SB.Ponytail_Long', 1, 'colour:1', own))
            r.o.tick()
            near(p.mats[0].values.RootColor, own, 'with a pack hair the ponytail keeps its own')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- A stock hair with no colour controls (the cut hairs): the stock ponytail keeps its own values (Fits.follows).
    a_stock_hair_with_no_colour_controls_leaves_the_ponytail_its_own = function()
        local hair = stock_item('Hair', 'SB.Hair_024', {})
        hair.Variants[1].UserConfigs.ScalarControls = {{DisplayName = 'Shine', ParamName = 'Shine', MaterialIndex = 1,
            Value = 0.5}}
        local pony = stock_item('Ponytail', 'SB.Ponytail_Long', {{name = 'RootColor', index = 0}})
        pony.Variants[1].UserConfigs.ScalarControls = {{DisplayName = 'Shine', ParamName = 'Shine', MaterialIndex = 0,
            Value = 0.5}}
        Fits.use({['SB.Hair_024'] = hair, ['SB.Ponytail_Long'] = pony})
        local good, why = pcall(function()
            local r = rig()
            local h, p = component('Hair', {1}), component('Pony', {0})
            r.dress.applied = function() return 1 end
            r.dress.parts = function()
                return {{c = h, fit = 'SB.Hair_024', slots = {}, head = true},
                    {c = p, fit = 'SB.Ponytail_Long', slots = {}, head = true}}
            end
            ok(r.o.set('SB.Hair_024', 1, 'number:1', 0.9))
            ok(r.o.set('SB.Ponytail_Long', 1, 'number:1', 0.2))
            local own = {R = 0.7, G = 0.7, B = 0.7, A = 1}
            ok(r.o.set('SB.Ponytail_Long', 1, 'colour:1', own))
            r.o.tick()
            near(p.mats[0].values.RootColor, own, 'its own colour')
            eq(p.mats[0].values.Shine, 0.2, "its own number, not the hair's")
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- A worn head part whose component is gone (no c) beside a stock hair: the paint skips it.
    a_head_part_with_no_component_is_skipped = function()
        local hair = stock_item('Hair', 'SB.Hair_001', {{name = 'RootColor', index = 1}})
        local pony = stock_item('Ponytail', 'SB.Ponytail_Long', {{name = 'RootColor', index = 0}})
        Fits.use({['SB.Hair_001'] = hair, ['SB.Ponytail_Long'] = pony})
        local good, why = pcall(function()
            local r = rig()
            local h = component('Hair', {1})
            r.dress.applied = function() return 1 end
            r.dress.parts = function()
                return {{c = h, fit = 'SB.Hair_001', slots = {}, head = true},
                    {fit = 'SB.Ponytail_Long', slots = {}, head = true}}
            end
            local red = {R = 0.9, G = 0.1, B = 0.2, A = 1}
            ok(r.o.set('SB.Hair_001', 1, 'colour:1', red))
            r.o.tick()
            near(h.mats[1].values.RootColor, red, 'the hair painted')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- The options layer and the palette (closet/colour.lua) together on one held slot, through the real pack scan
    -- (closet/packs.lua over a fake list file, then Fits.use, as closet/wiring.lua's scan) and ticked in the wiring's
    -- order: a rescan whose pack list cannot be read, then one that reads it again, keeps the palette's colour; Primary
    -- turned off during a rescan's repaint gives the pack colour back.
    the_palette_and_options_agree_across_a_rescan = function()
        dyed_rig(function(r)
            local paks, list = 'C:\\SB\\Content\\Paks', 'C:\\SB\\coop-cns-packs.txt'
            local file = '~mods\\S\\s.dekcns.json'
            local listed = '1 1 ' .. file .. '\n'
            local text = '[{"UniqueFitID":"s","DisplayName":"S","OutfitPaths":["/Game/P/V1.V1"],'
                .. '"UserConfigs":{"VectorControls":[{"DisplayName":"Top","ParamName":"Base Color Tint",'
                .. '"MaterialIndex":3,"Value":[0.5,0.5,0.5,1]}]}}]'
            local packs = require('closet.packs').new({paks = paks, list = list, log = function() end,
                read = function(path, limit)
                    if path == list then
                        if not listed then return nil, list .. ': No such file or directory', 2 end
                        return listed
                    end
                    return limit and text:sub(1, limit) or text
                end})
            local function rescan() Fits.use((packs.scan())) end
            rescan()
            r.parts[1].slots = {[3] = 'FullOutfit'} -- A pack suit worn whole: its section is Primary's.
            local c = require('closet.colour').new({dress = r.dress, log = function() end, options = r.o,
                store = {save = function() return true end, load = function() return nil end, clear = function() end}})
            local function tick() r.o.tick(); c.tick() end
            local cr, cg, cb = require('closet.colour').swatch('crimson')
            local crimson, pack = {R = cr, G = cg, B = cb, A = 1}, {R = 0.5, G = 0.5, B = 0.5, A = 1}
            tick()
            near(r.value(3, 'Base Color Tint'), pack, 'the pack colour first')
            c.set('primary', 'crimson')
            tick()
            near(r.value(3, 'Base Color Tint'), crimson, 'the palette on the held slot')
            listed = nil -- The list file cannot be read.
            rescan()
            tick()
            near(r.value(3, 'Base Color Tint'), crimson, 'a failed list read: the palette stays')
            listed = '1 1 ' .. file .. '\n' -- Read again: options writes its pack colour anew.
            rescan()
            tick()
            near(r.value(3, 'Base Color Tint'), crimson, 'recovered: the palette over the pack colour again')
            rescan() -- The same pack again, Primary turned off before the next tick.
            c.set('primary', 'off')
            tick()
            near(r.value(3, 'Base Color Tint'), pack, 'Primary off during a repaint: the pack colour back')
        end)
    end,
    a_colour_swatch_and_custom_rgb_write_the_param = function()
        dyed_rig(function(r)
            r.o.tick()
            near(r.value(3, 'Base Color Tint'), {R = 0.5, G = 0.5, B = 0.5, A = 1}, 'the pack value written')
            near(r.value(5, 'Base Color Tint'), {R = 0.5, G = 0.5, B = 0.5, A = 1}, 'the follower too')
            eq(r.o.choice('s', 1, 1), 'pack')
            ok(r.o.cycle('s', 1, 1, 1))
            eq(r.o.choice('s', 1, 1), 'white', 'the first swatch after Pack colour')
            r.o.tick()
            near(r.value(3, 'Base Color Tint'), {R = 0.888, G = 0.888, B = 0.888, A = 1}, 'the swatch, the pack alpha')
            near(r.value(5, 'Base Color Tint'), {R = 0.888, G = 0.888, B = 0.888, A = 1}, 'Lining follows Top')
            eq(r.file, 's 1 colour:1=0.888,0.888,0.888,1', 'kept')
            ok(r.o.cycle('s', 1, 1, -1)) eq(r.o.choice('s', 1, 1), 'pack') eq(r.file, nil, 'the pack value again')
            ok(r.o.cycle('s', 1, 1, -1)) eq(r.o.choice('s', 1, 1), 'custom', 'Custom before Pack colour')
            ok(r.o.step('s', 1, 'colour:1', 1, 'r'))
            r.o.tick()
            near(r.value(3, 'Base Color Tint'), {R = 0.55, G = 0.5, B = 0.5, A = 1}, 'red a step up')
            eq(r.o.choice('s', 1, 1), 'custom')
            eq(r.file, 's 1 colour:1=custom:0.55,0.5,0.5,1', 'a custom value kept')
            eq(r.new().choice('s', 1, 1), 'custom', 'read back')
            ok(r.o.cycle('s', 1, 1, 1)) eq(r.o.choice('s', 1, 1), 'pack', 'Pack colour after Custom')
        end)
    end,
    a_value_above_max_is_kept_until_moved = function()
        dyed_rig(function(r)
            r.o.tick()
            near(r.value(4, 'EmissiveColor'), {R = 32, G = 0, B = 0, A = 1}, 'the HDR default written as it is')
            eq(r.o.get('s', 1, 'colour:2').R, 32, 'shown as it is')
            ok(r.o.step('s', 1, 'colour:2', -1, 'r'))
            eq(r.o.get('s', 1, 'colour:2').R, 10, 'moved: into its range')
            r.o.tick()
            near(r.value(4, 'EmissiveColor'), {R = 10, G = 0, B = 0, A = 1}, 'written')
        end)
    end,
    steps_are_one_twentieth_of_the_range_or_the_pack_step = function()
        dyed_rig(function(r)
            same({r.o.range('s', 'colour:1', 'r')}, {0, 1, 0.05}, 'a colour: 1/20 of its range')
            same({r.o.range('s', 'colour:2', 'g')}, {0, 10, 0.5}, 'an HDR colour: 1/20 of its range')
            same({r.o.range('s', 'number:1')}, {0, 1, 0.1}, 'a number: the pack step')
            same({r.o.range('s', 'number:2')}, {0, 1, 0.05}, 'no range: 0..1 in 1/20')
            same({r.o.range('s', 'shape:1')}, {-2, 0, 0.5}, 'a shape key: the pack range and step')
        end)
    end,
    -- Perf round 7 (run21: a studio tick of 1747 ms loading 28 finishes): with a route the painter never loads in its
    -- paint while the finish's async load is under way: it answers more and paints the finish once it is in.
    a_routed_painter_waits_for_a_finish_with_no_load = function()
        dyed_rig(function(r)
            local loads, gets = 0, 0
            LoadAsset = function() loads = loads + 1 end
            local get = HELPERS.GetAsset
            HELPERS.GetAsset = function(...) gets = gets + 1; return get(...) end
            local here = {}
            local route = {find = function(p) return here[p] end, ask = function() return true end}
            local studio = component('Studio', {3, 4, 5})
            local parts = {{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
            local paint = r.o.painter(route)
            local n, more = paint(parts, true)
            eq(n, 1) eq(more, 'wait', 'a finish waits')
            eq(loads, 0, 'no LoadAsset') eq(gets, 0, 'no GetAsset')
            eq(studio.mats[3].values.BaseColor, nil, 'the finish not written yet')
            ok(studio.mats[3].values.Metallic, 'the rest painted')
            n, more = paint(parts)
            eq(more, 'wait', 'painted again while it waits')
            here['/Game/P/T0.T0'] = r.t0
            n, more = paint(parts)
            eq(more, false, 'in') eq(studio.mats[3].values.BaseColor, r.t0, 'the finish written')
            eq(loads, 0) eq(gets, 0)
            local writes = studio.mats[3].writes
            paint(parts)
            eq(studio.mats[3].writes, writes, 'done: the same values make no call')
            HELPERS.GetAsset = get
            LoadAsset = function() end
        end)
    end,
    -- A finish still not in after the ask's wait is loaded in the paint, as before, and said.
    -- Perf round 7: inside a closet/pace.lua span the painter stops at the budget, answers 'budget' and goes on at the
    -- next call with go_on; the paint split over calls ends as one paint does (the same values, the same answers).
    a_paced_painter_goes_on_over_calls = function()
        dyed_rig(function(r)
            local Pace = require('closet.pace')
            ok(r.o.step('s', 1, 'colour:1', 1, 'r')) ok(r.o.step('s', 1, 'shape:1', -1))
            local whole, split = component('Whole', {3, 4, 5}), component('Split', {3, 4, 5})
            r.o.painter()({{c = whole, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}, true)
            local now = 0
            local clock = function() now = now + 0.003; return now end -- 3 ms a unit.
            local paint, answers = r.o.painter()
            local parts = {{c = split, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
            local calls, more, n = 0, 'budget', nil
            while more == 'budget' and calls < 20 do
                Pace.start(clock)
                n, more = paint(parts, true, calls > 0)
                Pace.stop()
                calls = calls + 1
            end
            eq(more, false) eq(n, 1, 'one part painted') ok(calls >= 3, 'split over ' .. calls .. ' calls')
            for _, i in ipairs({3, 4, 5}) do same(split.mats[i].values, whole.mats[i].values, 'slot ' .. i) end
            same(split.morphs, whole.morphs, 'the shape keys')
            eq(split.creates, 3, 'one instance a slot over every call')
            ok(answers.owns(split, 3), 'its answers once ended')
            local writes = split.mats[3].writes
            eq(select(2, paint(parts)), false) eq(split.mats[3].writes, writes, 'done: nothing again')
        end)
    end,
    a_routed_finish_not_in_after_the_wait_loads_in_the_paint = function()
        dyed_rig(function(r)
            local route = {find = function() return nil end, ask = function() return false end}
            local studio = component('Studio', {3, 4, 5})
            local n, more = r.o.painter(route)({{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}, true)
            eq(more, false) eq(studio.mats[3].values.BaseColor, r.t0, 'found by the paint')
            eq(count(r.log, 'options: /Game/P/T0.T0 not in after its async load: loaded in this frame'), 1)
            ok(n)
        end)
    end,
    -- Round 21 (run37c 19:21:57: 'not in after its async load: loaded in this frame' for a texture the game does not
    -- have, in studio ticks of 112 and 110 ms): a finish in Dress.GONE (o.gone, with or without a route) is left out
    -- with no load. Review of round 21: one the route says is not in after its async wait ('late'), or one in
    -- Dress.LATE (o.late) with no route, is left out of the paint with no load and nothing kept: a later paint finds it.
    a_gone_or_late_finish_is_left_out_with_no_load = function()
        dyed_rig(function(r)
            local loads, gets = 0, 0
            LoadAsset = function() loads = loads + 1 end
            local get = HELPERS.GetAsset
            HELPERS.GetAsset = function(...) gets = gets + 1; return get(...) end
            textures['/Game/P/T0.T0'] = nil
            local here = {}
            local route = {find = function(p) return here[p] end, ask = function() return false, 'late' end}
            local studio = component('Studio', {3, 4, 5})
            local parts = {{c = studio, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
            local paint = r.o.painter(route)
            local _, more = paint(parts, true)
            eq(more, false) eq(studio.mats[3].values.BaseColor, nil, 'left out') ok(studio.mats[3].values.Metallic)
            eq(loads, 0, 'no LoadAsset') eq(gets, 0, 'no GetAsset')
            local LATE_LINE = 'options: /Game/P/T0.T0 left out of this paint: not in after its async wait, found once '
                .. 'it is in, never loaded on the game thread (round 21)'
            eq(count(r.log, LATE_LINE), 1)
            here['/Game/P/T0.T0'] = r.t0 -- Its slow load came in.
            paint(parts, true)
            eq(studio.mats[3].values.BaseColor, r.t0, 'nothing kept: a later paint finds it') eq(loads, 0) eq(gets, 0)
            -- No route: a path in Dress.LATE is found through o.found (no load), left out until it is in.
            local found = nil
            local o3 = Options.new({store = r.store, dress = r.dress, late = {['/Game/P/T0.T0'] = true},
                found = function() return found end, log = function(m) r.log[#r.log + 1] = m end})
            local w3 = component('World3', {3, 4, 5})
            local paint3 = o3.painter()
            paint3({{c = w3, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}, true)
            eq(w3.mats[3].values.BaseColor, nil, 'no route: left out') eq(loads, 0) eq(gets, 0)
            eq(count(r.log, LATE_LINE), 2, 'said once a painter')
            found = r.t0
            paint3({{c = w3, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}, true)
            eq(w3.mats[3].values.BaseColor, r.t0, 'no route: found once in') eq(loads, 0) eq(gets, 0)
            local o2 = Options.new({store = r.store, dress = r.dress, gone = {['/Game/P/T0.T0'] = true},
                log = function(m) r.log[#r.log + 1] = m end})
            local world = component('World', {3, 4, 5})
            o2.painter()({{c = world, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}, true)
            eq(world.mats[3].values.BaseColor, nil, 'no route: left out') eq(loads, 0) eq(gets, 0)
            eq(count(r.log, 'options: /Game/P/T0.T0 left out with no load: it is in Dress.GONE (round 21)'), 1)
            HELPERS.GetAsset = get
            LoadAsset = function() end
        end)
    end,
    -- assets(fit): the finish textures the current values paint (closet/equip/studio.lua's warm asks them).
    assets_give_the_current_finish_textures = function()
        dyed_rig(function(r)
            same(r.o.assets('s'), {'/Game/P/T0.T0'}, 'the pack value')
            ok(r.o.set('s', 1, 'finish:1', 2))
            same(r.o.assets('s'), {'/Game/P/T2.T2'}, 'the kept value')
            same(r.o.finishes('s', 1), {0, 2}) -- Stripes (T1) found missing.
            ok(r.o.set('s', 1, 'finish:1', 1))
            same(r.o.assets('s'), {}, 'a known missing texture left out')
            same(r.o.assets('nothing'), {}, 'no such outfit')
        end)
    end,
    a_finish_only_the_asset_registry_finds_is_kept = function()
        dyed_rig(function(r)
            -- Stripes (T1) is in no memory and LoadAsset finds nothing: a mod pack's texture the registry lists.
            local stripes = obj('/Game/P/T1.T1')
            function stripes:IsA(class) return class == TEXTURE2D end
            registry['/Game/P/T1.T1'] = stripes
            same(r.o.finishes('s', 1), {0, 1, 2}, 'Stripes found through the asset registry')
            eq(count(r.log, 'T1.T1'), 0, 'nothing said')
            registry['/Game/P/T1.T1'] = nil
        end)
    end,
    a_finish_loads_its_texture_and_a_missing_one_is_dropped_once = function()
        dyed_rig(function(r)
            same(r.o.finishes('s', 1), {0, 2}, 'Stripes does not load: dropped')
            same(r.o.finishes('s', 1), {0, 2})
            eq(count(r.log, 'T1.T1'), 1, 'said once')
            r.o.tick()
            eq(r.value(3, 'BaseColor'), r.t0, 'the pack finish written')
            ok(r.o.set('s', 1, 'finish:1', 2))
            eq(r.file, 's 1 finish:1=2')
            r.o.tick()
            eq(r.value(3, 'BaseColor'), r.t2, 'Dots')
            ok(r.o.set('s', 1, 'finish:1', 1))
            r.o.tick()
            eq(r.value(3, 'BaseColor'), r.t2, 'a missing finish writes nothing')
            eq(count(r.log, 'T1.T1'), 1, 'still said once')
        end)
    end,
    a_number_row_clamps_to_min_max = function()
        dyed_rig(function(r)
            for _ = 1, 8 do r.o.step('s', 1, 'number:1', 1) end
            eq(r.o.get('s', 1, 'number:1'), 1, 'up to Max')
            for _ = 1, 30 do r.o.step('s', 1, 'number:1', -1) end
            eq(r.o.get('s', 1, 'number:1'), 0, 'down to Min')
            eq(r.file, 's 1 number:1=0')
            r.o.tick()
            eq(r.value(3, 'Metallic'), 0, 'written') eq(r.value(4, 'Opacity Inner'), 0.32, 'the other: its pack value')
            local good = r.o.set('s', 1, 'number:9', 1)
            eq(good, false, 'no such number')
        end)
    end,
    shape_keys_use_shapekeyname_else_displayname = function()
        dyed_rig(function(r)
            ok(r.o.step('s', 1, 'shape:1', -1)) ok(r.o.step('s', 1, 'shape:2', 1))
            r.o.tick()
            same(r.body.morphs, {FB_Breast = -0.5, TopReveal = 1}, 'ShapeKeyName, else DisplayName')
            -- shaped finds the value by the component's address: each read of her body is a new UE4SS wrapper.
            local again = setmetatable({}, {__index = r.body})
            eq(r.o.shaped(again, 'FB_Breast'), -0.5, 'another wrapper of her body: its value')
            eq(r.o.shaped(again, 'Nothing'), nil, 'a name not written: nil')
            r.o.reset('s')
            r.o.tick()
            same(r.body.morphs, {}, 'the pack values: the curves removed')
        end)
    end,
    -- A worn mesh put on again (gun mode's rebuild of her body) empties the curves while dress.applied() stays: the
    -- shape keys written are read back once a second and written again.
    a_shape_key_gone_with_a_rebuilt_body_is_written_again = function()
        dyed_rig(function(r)
            local now = 0
            local o = Options.new({store = r.store, dress = r.dress, log = function(m) r.log[#r.log + 1] = m end,
                clock = function() return now end})
            ok(o.step('s', 1, 'shape:2', 1))
            o.tick()
            same(r.body.morphs, {TopReveal = 1}, 'written')
            local calls = r.body.morph_calls
            now = now + 1.01
            o.tick()
            eq(r.body.morph_calls, calls, 'the curves still there: nothing written again')
            r.body.morphs = {}
            now = now + 1.01
            o.tick()
            same(r.body.morphs, {TopReveal = 1}, 'written again') ok(count(r.log, 'written again') == 1, 'said')
        end)
    end,
    -- The Body tab's shape (closet/shape.lua) and the pack's shape key write FB_Breast on one component: after the first
    -- paint neither reads the other's value as gone, so nothing is written or said again and the shape's value stays.
    two_writers_of_one_name_settle_after_the_first_paint = function()
        dyed_rig(function(r)
            package.loaded['closet.shape'] = nil
            local Shape = require('closet.shape')
            local now = 0
            local clock = function() return now end
            local morph = obj('FB_Breast')
            function morph:GetFName() return 'FB_Breast' end
            r.body.SkeletalMesh = {MorphTargets = {morph}}
            local o = Options.new({store = r.store, dress = r.dress, log = function(m) r.log[#r.log + 1] = m end,
                clock = clock})
            local file
            local s = Shape.new({dress = r.dress, log = function(m) r.log[#r.log + 1] = m end, clock = clock,
                store = {save = function(l) file = l; return true end, load = function() return file end,
                    clear = function() file = nil end}})
            s.set('FB_Breast', 50)
            o.tick() s.tick()
            eq(r.body.morphs.FB_Breast, 0.5, 'the shape written last')
            local calls, lines = r.body.morph_calls, #r.log
            for _ = 1, 600 do -- 10 s at 60 frames a second.
                now = now + 1 / 60
                o.tick() s.tick()
            end
            eq(r.body.morph_calls, calls, 'nothing written again') eq(#r.log, lines, 'nothing said again')
            eq(r.body.morphs.FB_Breast, 0.5, 'the shape\'s value stays')
            r.body.morphs = {} -- Her body rebuilt: both find their curve gone.
            now = now + 1.01
            o.tick() s.tick()
            eq(r.body.morphs.FB_Breast, 0.5, 'set again') has(r.log, 'a curve set is gone', 'the shape said it')
        end)
    end,
    -- The same two writers with the pack's shape key set away from 0 on the options page: after her body is rebuilt the
    -- options layer writes its value first. The shape reads that value as the pack's (not its own) and puts its value
    -- back. Then neither reads the other's value as gone.
    the_shape_wins_again_over_a_pack_value_after_a_rebuild = function()
        dyed_rig(function(r)
            package.loaded['closet.shape'] = nil
            local Shape = require('closet.shape')
            local now = 0
            local clock = function() return now end
            local morph = obj('FB_Breast')
            function morph:GetFName() return 'FB_Breast' end
            r.body.SkeletalMesh = {MorphTargets = {morph}}
            local o = Options.new({store = r.store, dress = r.dress, log = function(m) r.log[#r.log + 1] = m end,
                clock = clock})
            local file
            local s = Shape.new({dress = r.dress, options = o, log = function(m) r.log[#r.log + 1] = m end,
                clock = clock, store = {save = function(l) file = l; return true end, load = function() return file end,
                    clear = function() file = nil end}})
            ok(o.step('s', 1, 'shape:1', -1)) -- The pack's FB_Breast at -0.5.
            s.set('FB_Breast', 50)
            o.tick() s.tick()
            eq(r.body.morphs.FB_Breast, 0.5, 'the shape written last')
            r.body.morphs = {} -- Her body rebuilt: both find their curve gone.
            now = now + 1.01
            o.tick() s.tick() -- The options layer writes -0.5 back first: the shape reads it as the pack's.
            eq(r.body.morphs.FB_Breast, 0.5, 'set again') has(r.log, 'a curve set is gone', 'the shape said it')
            local calls, lines = r.body.morph_calls, #r.log
            for _ = 1, 600 do -- 10 s at 60 frames a second.
                now = now + 1 / 60
                o.tick() s.tick()
            end
            eq(r.body.morph_calls, calls, 'nothing written again') eq(#r.log, lines, 'nothing said again')
            eq(r.body.morphs.FB_Breast, 0.5, 'the shape\'s value stays')
        end)
    end,
    values_apply_again_after_applied_changes = function()
        dyed_rig(function(r)
            r.o.tick()
            local writes, morphs = r.body.mats[3].writes, r.body.morph_calls
            ok(writes >= 3, 'tint, number, finish on slot 3')
            r.o.tick()
            eq(r.body.mats[3].writes, writes, 'nothing changed: nothing written') eq(r.body.morph_calls, morphs)
            ok(r.o.set('s', 1, 'number:1', 0.7))
            r.o.tick()
            eq(r.body.mats[3].writes, writes + 1, 'only the changed value') eq(r.value(3, 'Metallic'), 0.7)
            r.gen, r.body = 2, component('Body again', {3, 4, 5}) -- A map load: the dress put the look on again.
            r.parts = {{c = r.body, fit = 's', mesh = '/Game/P/V1.V1', slots = {}}}
            r.o.tick()
            eq(r.value(3, 'Metallic'), 0.7, 'the kept value on the new body')
            near(r.value(3, 'Base Color Tint'), {R = 0.5, G = 0.5, B = 0.5, A = 1}, 'the pack values too')
            ok(r.o.holds(r.body, 3) and r.o.holds(r.body, 4), 'the slots with a pack colour control')
            -- revision grows with every paint, a pack rescan's too (Fits.PACKS replaced, no value changed): the
            -- palette (closet/colour.lua) paints after each.
            local rev = r.o.revision()
            require('closet.fits').PACKS = setmetatable({}, {__index = require('closet.fits').PACKS})
            r.o.tick()
            ok(r.o.revision() ~= rev, 'a rescan\'s repaint: a new revision')
            ok(not r.o.holds(r.body, 6), 'a slot without one')
            -- owns: a control changed away from the pack's colour (the palette leaves only those alone).
            ok(not r.o.owns(r.body, 3) and not r.o.owns(r.body, 4), 'on the pack colour: not owned')
            ok(r.o.step('s', 1, 'colour:1', 1, 'r'))
            r.o.tick()
            local custom = {}
            for _, i in ipairs({3, 4, 5}) do custom[#custom + 1] = r.o.owns(r.body, i) and i or nil end
            ok(#custom > 0, 'a custom colour: its slot owned')
            ok(not r.o.owns(r.body, 6), 'a slot without a control: never owned')
        end)
    end,
    a_follower_copies_its_leader = function()
        with_suit(function()
            local r = rig()
            same(r.o.toggles().s, {[3] = true, [4] = true, [5] = true, [6] = false}, 'Lining copies Jacket at once')
            ok(r.o.set('s', 1, 'toggle:3', false))
            same(r.o.toggles().s, {[3] = false, [4] = true, [5] = false, [6] = false}, 'and follows it off')
        end)
    end,
    -- coop closet option <fit> toggle <i> on|off: a set value that cannot show says why (a follower's value is its
    -- leader's; two toggles on one slot show it only when both are on). StageFighter_sf_fighter's 33 follows Collar
    -- (29) and Top (37).
    a_set_toggle_that_cannot_show_says_why = function()
        local s = suit('s')
        local list = s.UserConfigs.MaterialToggles
        list[#list + 1] = {DisplayName = 'Collar', MaterialIndex = 29, Value = true}
        list[#list + 1] = {DisplayName = 'Top', MaterialIndex = 37, Value = false}
        list[#list + 1] = {DisplayName = 'Collar strap', MaterialIndex = 33, Value = true, ControlledBy = 'Collar'}
        list[#list + 1] = {DisplayName = 'Top strap', MaterialIndex = 33, Value = false, ControlledBy = 'Top'}
        Fits.use({s = s})
        local good, why = pcall(function()
            local r = rig()
            local done, line = r.o.set('s', 1, 'toggle:4', false)
            ok(done) eq(line, 'closet: s variant 1 toggle:4 off', 'a toggle that shows: the plain line')
            done, line = r.o.set('s', 1, 'toggle:5', false)
            ok(done, 'a follower is still kept') eq(line, 'closet: s toggle 5 follows Jacket')
            done, line = r.o.set('s', 1, 'toggle:29', false)
            eq(line, 'closet: s variant 1 toggle:29 off', 'off always shows')
            done, line = r.o.set('s', 1, 'toggle:37', true)
            ok(done) eq(line, 'closet: s toggle 37 shares slot 33 with Collar strap, which is off')
            eq(r.o.toggles().s[33], false, 'the slot stays hidden')
            eq(count(r.log, 'options: closet: s variant 1 toggle:37 on'), 1, 'the set is logged as before')
            eq(count(r.log, 'options: closet: s toggle 37 shares slot 33'), 1, 'and why it cannot show')
            done, line = r.o.set('s', 1, 'toggle:29', true)
            eq(line, 'closet: s variant 1 toggle:29 on', 'both on: the slot shows')
            eq(r.o.toggles().s[33], true)
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- Round 21 (run37c 19:21:56: 'head: wear took 30.0 ms: ... plan 30.0' in a pass where the collector ran): toggles()
    -- keeps its map (callers only read it) until a value, a variant or parts read (Fits.REV) or the catalogue changes.
    toggles_are_kept_until_something_changes = function()
        with_suit(function()
            local r = rig()
            local a = r.o.toggles()
            ok(rawequal(r.o.toggles(), a), 'asked again: the same map, no new table')
            eq(count(r.log, 'options: the toggles map kept until a value, a variant or the catalogue changes (round 21)'),
                1)
            ok(r.o.set('s', 1, 'toggle:3', false))
            local b = r.o.toggles()
            ok(not rawequal(b, a), 'a value changed: made again') eq(b.s[3], false)
            ok(Fits.choose('s', 2))
            local c = r.o.toggles()
            ok(not rawequal(c, b), 'a fit made again (Fits.REV): made again')
            Fits.use({s = suit('s')})
            ok(not rawequal(r.o.toggles(), c), 'a new catalogue: made again')
        end)
    end,
    values_are_saved_per_fit_and_variant_and_only_when_changed = function()
        with_suit(function()
            local r = rig()
            ok(r.o.set('s', 1, 'toggle:4', true))
            eq(r.file, nil, 'the pack value: nothing kept')
            ok(r.o.set('s', 1, 'toggle:4', false))
            eq(r.file, 's 1 toggle:4=off', 'one value kept')
            eq(r.o.get('s', 1, 'toggle:4'), false) eq(r.o.get('s', 2, 'toggle:4'), true, 'variant 2 has its own')
            ok(r.o.set_variant('s', 2))
            eq(r.o.variant('s'), 2) eq(Fits.get('s').Mesh, '/Game/P/V2.V2', 'the fit wears variant 2')
            eq(r.o.toggles().s[4], true, 'variant 2\'s values')
            local again = r.new()
            eq(again.variant('s'), 2, 'read back') eq(again.get('s', 1, 'toggle:4'), false, 'read back')
            ok(r.o.set('s', 1, 'toggle:4', true))
            ok(r.o.set_variant('s', 1))
            eq(r.file, nil, 'every value the pack\'s again: the file goes')
            local good, why = r.o.set('s', 1, 'toggle:99', true)
            eq(good, false) ok(why:find('no toggle on slot 99', 1, true), why)
            good, why = r.o.set_variant('s', 3)
            eq(good, false) ok(why:find('no variant 3', 1, true), why)
        end)
    end,
    -- Any UniqueFitID: its file word is Fits.word's, read back as the same id (spaces, ':', '=', non-ASCII).
    any_pack_id_survives_the_file = function()
        local odd = 'Ocean = Maid:v2,(Shadow)+\195\136ve%01\t'
        Fits.use({[odd] = suit(odd)})
        local good, why = pcall(function()
            local r = rig()
            ok(r.o.set_variant(odd, 2))
            ok(r.o.set(odd, 2, 'toggle:4', false))
            ok(not r.file:find(' Maid', 1, true), r.file)
            -- A game restart: the catalogue scanned again with no variant chosen, so the variant comes from the file.
            Fits.CHOSEN = {}
            Fits.use({[odd] = suit(odd)})
            eq(Fits.PACKS[odd].Variant, 1, 'the scan alone wears the first')
            local again = r.new()
            eq(again.variant(odd), 2, 'its variant read back') eq(again.get(odd, 2, 'toggle:4'), false, 'its value')
            eq(again.toggles()[odd][4], false, 'in the plans\' toggles')
            again.off()
            eq(r.file, nil, 'off clears every value of it')
        end)
        Fits.use(nil)
        Fits.CHOSEN = {}
        ok(good, why)
    end,
    -- Hair parts: a hair whose parts are not read yet (closet/head/parts.lua: no toggle listed) still hands its kept
    -- toggles to the plans, so SB's own hair hides them after a Lua reload before its mesh is read.
    a_hair_not_read_yet_hands_its_kept_toggles = function()
        local h = suit('SB.Hair_Poppin')
        h.Slot, h.UserConfigs.MaterialToggles = 'Hair', {}
        Fits.use({['SB.Hair_Poppin'] = h})
        local good, why = pcall(function()
            local r = rig('SB.Hair_Poppin 1 toggle:1=off')
            same(r.o.toggles()['SB.Hair_Poppin'], {[1] = false}, 'its kept toggle')
            r.o.tick()
            eq(count(r.log, 'no toggle on slot 1'), 0, 'not said ignored: its parts are read later')
        end)
        Fits.use(nil)
        ok(good, why)
    end,
    a_saved_value_for_a_gone_slot_is_ignored_once = function()
        local r = rig('s 1 toggle:9=on\tgone 1 toggle:3=off\ts 1 toggle:4=off\ts variant=7')
        with_suit(function()
            r.o.tick() r.o.tick()
            same(r.o.toggles().s, {[3] = true, [4] = false, [5] = true, [6] = false}, 'slot 9 ignored, slot 4 kept')
            eq(r.o.variant('s'), 1, 'a gone variant: the first')
            Fits.use({s = suit('s')}) -- coop closet rescan
            r.o.tick()
            eq(count(r.log, 'no toggle on slot 9'), 1, 'said once')
            eq(count(r.log, 'gone is not installed'), 1, 'said once')
            eq(count(r.log, 'no variant 7'), 1, 'said once')
        end)
    end,
    the_tick_shows_a_change_on_the_worn_look = function()
        with_suit(function()
            local r = rig()
            r.o.set('s', 1, 'toggle:3', false)
            r.o.tick()
            eq(r.reshown, 0, 'nothing worn: nothing to show')
            r.plan = {body = {fit = 's'}, added = {}}
            r.o.set('s', 1, 'toggle:4', false)
            r.o.tick() r.o.tick()
            eq(r.reshown, 1, 'the worn outfit\'s toggles shown once') eq(r.again, 0)
            r.o.set_variant('s', 2)
            r.o.tick() r.o.tick()
            eq(r.again, 1, 'a new variant: dressed again once')
            r.plan = {body = {fit = 'other'}, added = {}}
            r.o.set('s', 2, 'toggle:4', false)
            r.o.tick()
            eq(r.reshown, 1, 'another outfit worn: nothing')
            r.plan = {added = {}, head = {{fit = 'h', slot = 'Hair'}}} -- closet/dress.lua's head-only look: no body.
            r.o.set('s', 2, 'toggle:4', true)
            r.o.tick()
            eq(r.reshown, 1, 'a head-only look: nothing')
        end)
    end,
    a_change_that_fails_to_show_is_asked_again = function()
        with_suit(function()
            local r = rig()
            r.plan = {body = {fit = 's'}, added = {}}
            r.fail = 'no EVE in the world'
            r.o.set_variant('s', 2)
            r.o.tick()
            eq(r.again, 1) eq(count(r.log, 'the change waits: no EVE in the world'), 1, 'the failure said')
            r.o.tick()
            eq(r.again, 2, 'asked again at the next tick')
            r.fail = nil
            r.o.tick() r.o.tick()
            eq(r.again, 3, 'shown once it works, then done')
            r.fail = 'EVE has no body mesh'
            r.o.set('s', 2, 'toggle:4', false)
            r.o.tick() r.o.tick()
            eq(r.reshown, 2, 'a toggle change asked again too')
        end)
    end,
    a_variant_whose_mesh_does_not_load_is_not_worn = function()
        with_suit(function()
            local r = rig()
            r.broken['/Game/P/V2.V2'] = true
            local good, why = r.o.set_variant('s', 2)
            eq(good, false) ok(why:find('does not load', 1, true), why)
            eq(r.o.variant('s'), 1, 'variant 1 kept') eq(Fits.get('s').Mesh, '/Game/P/V1.V1')
            eq(r.file, nil, 'nothing saved')
        end)
        -- A saved variant whose mesh no longer loads (a pack update): the first worn, said once, the value kept.
        local r = rig('s variant=2')
        r.broken['/Game/P/V2.V2'] = true
        with_suit(function()
            r.o.tick() r.o.tick()
            eq(r.o.variant('s'), 1, 'the first worn') eq(Fits.get('s').Mesh, '/Game/P/V1.V1')
            eq(count(r.log, 's variant 2: its mesh does not load'), 1, 'said once')
            eq(r.file, 's variant=2', 'the value stays in the file')
            Fits.use({s = suit('s')}) -- coop closet rescan: the chosen variant tried again
            r.o.tick()
            eq(Fits.get('s').Mesh, '/Game/P/V1.V1', 'still the first')
            eq(count(r.log, 's variant 2: its mesh does not load'), 1, 'said once')
            eq(count(r.log, 'has no variant'), 0, 'not said gone')
        end)
    end,
    coop_closet_option_sets_a_variant_or_a_toggle = function()
        with_suit(function()
            package.loaded.UEHelpers = package.loaded.UEHelpers or {GetPlayer = function() return nil end}
            local r = rig()
            local C = require('closet.commands').new({options = r.o})
            ok(C.closet('option', 's', 'variant', '2', nil, nil))
            eq(r.o.variant('s'), 2)
            ok(C.closet('option', 's', 'toggle', '4', 'off', nil))
            eq(r.o.get('s', 2, 'toggle:4'), false, 'in the variant worn')
            local good, why = C.closet('option', 's', 'toggle', '99', 'on', nil)
            eq(good, false) ok(why:find('no toggle on slot 99', 1, true), why)
            for _, bad in ipairs({{'option'}, {'option', 's', 'variant'}, {'option', 's', 'variant', 'x'},
                {'option', 's', 'toggle', '4'}, {'option', 's', 'toggle', '4', 'maybe'},
                {'option', 's', 'toggle', '4', 'on', 'more'}}) do
                eq(select(2, C.closet(table.unpack(bad))), Options.USE, table.concat(bad, ' '))
            end
            ok(require('closet.commands').USE:find('option <fit> toggle <slot> on|off', 1, true))
        end)
    end,
    reset_and_off_give_the_pack_values_back = function()
        with_suit(function()
            local r = rig('other 1 toggle:2=on')
            r.o.set('s', 1, 'toggle:4', false)
            r.o.set_variant('s', 2)
            r.o.reset('s')
            eq(r.o.variant('s'), 1) eq(r.o.get('s', 1, 'toggle:4'), true)
            eq(r.file, 'other 1 toggle:2=on', 'another outfit keeps its values')
            r.o.set('s', 1, 'toggle:4', false)
            r.o.off()
            eq(r.file, nil, 'the file cleared') eq(r.o.get('s', 1, 'toggle:4'), true)
            eq(Fits.get('s').Mesh, '/Game/P/V1.V1', 'variant 1 again')
        end)
    end,
}
run('options_test', tests)
