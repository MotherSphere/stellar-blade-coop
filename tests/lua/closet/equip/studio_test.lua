-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's studio part (closet/equip/studio.lua) over a fake BP_Studio_GameMenu_C (its components named as
-- in the probe log), the real closet/dress.lua and a fake head part (closet/head/wear.lua: its studio mapping has its
-- own tests in tests/lua/closet/head/wear_test.lua). show dresses the studio body, each tick undoes SB's re-dress of a
-- component the plan set, the studio paints with its own three painters, a freed or missing studio is never read.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}

local function obj(path, fields)
    local o = fields or {}
    o.path = path
    o.alive = true
    o.type = function() return 'UObject' end
    function o:IsValid() return self.alive end
    function o:GetFullName() return 'Class ' .. self.path end
    function o:IsA() return false end
    return o
end
local function mesh(path, n)
    local m = obj(path)
    m.Skeleton = obj('/Game/Art/EVE/Skeleton.Skeleton')
    m.Materials = {}
    for i = 1, n do m.Materials[i] = {MaterialInterface = obj(path .. ':M' .. (i - 1))} end
    return m
end
-- A skeletal mesh component (tests/lua/closet/dress_test.lua's): each SetSkeletalMesh counted in w.sets.
local addresses = 0
local function component(w, path, owner)
    local c = obj(path)
    c.hidden, c.mats, c.owner, c.overrides = {}, {}, owner, 0
    addresses = addresses + 1
    c.addr = addresses
    function c:GetAddress() return self.addr end
    function c:SetSkeletalMesh(m)
        w.sets[#w.sets + 1] = self.path .. ' ' .. (m and m.path or 'nil')
        if m == self.SkeletalMesh then return end
        self.SkeletalMesh = m; self.hidden = {}
    end
    function c:SetMaterial(i, m) self.mats[i] = m; self.overrides = math.max(self.overrides, i + 1) end
    c.OverrideMaterials = {ForEach = function(_, f)
        for i = 0, c.overrides - 1 do f(i + 1, {get = function() return c.mats[i] end}) end
    end}
    function c:GetNumMaterials() return self.SkeletalMesh and #self.SkeletalMesh.Materials or 0 end
    function c:GetMaterial(i)
        return self.mats[i] or (self.SkeletalMesh and self.SkeletalMesh.Materials[i + 1].MaterialInterface)
    end
    function c:GetNumLODs() return 1 end
    function c:ShowMaterialSection(i, _, show, lod) self.hidden[lod .. ':' .. i] = not show or nil end
    function c:ShowAllMaterialSections() self.hidden = {} end
    function c:IsMaterialSectionShown(i, lod) return not self.hidden[lod .. ':' .. i] end
    function c:K2_DestroyComponent() self.alive = false end
    return c
end

local LEVEL = '/Game/Art/BG/WorldMap/Level_P/E04.E04:PersistentLevel.'
local OWN = '/Game/Art/Character/PC/CH_P_EVE_29/CH_P_EVE_29.CH_P_EVE_29' -- The studio body's own mesh [V P3 log:24].
local SB_SUIT = '/Game/Art/Character/PC/CH_P_EVE_09/CH_P_EVE_09.CH_P_EVE_09' -- SB's re-dress [V P3 log:623].
local SB_HAIR = '/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01' -- Mesh_Frindge's own [V P3 log:27].
local SUIT, HAIR, EAR = '/Game/P/V1.V1', '/Game/H/Hair.Hair', '/Game/E/Ear.Ear'
local MESH = {['h.hair'] = HAIR, ['e.ear'] = EAR}
local SLOT_PART = {Hair = 'SBHair', EarringL = 'SBAccSlot1'}

local function item(id, slot, path)
    return {UniqueFitID = id, DisplayName = id, Slot = slot, File = '~mods\\P\\p.dekcns.json',
        Variants = {{Mesh = path, HiddenMats = {}}}, UserConfigs = {MaterialToggles = {}}}
end

-- The fake head part: it wears each choice on the studio component its names map gives (Hair on Mesh_Frindge,
-- EarringL on Mesh_Acc1) and lists them in parts.
local function fake_head(w)
    return {new = function(o)
        local h = {o = o, list = {}, ticks = 0}
        w.head = h
        local function target(c) local a = o.her(); return a and a[o.names[SLOT_PART[c.slot]]] end
        function h.wear(list)
            h.list = list or {}
            for _, c in ipairs(h.list) do
                local comp = target(c)
                if not comp then return nil, 'no studio' end
                comp:SetSkeletalMesh(w.assets[MESH[c.fit]])
            end
            return true
        end
        function h.parts()
            local out = {}
            for _, c in ipairs(h.list) do out[#out + 1] = {c = target(c), fit = c.fit, mesh = MESH[c.fit], slots = {}, head = true} end
            return out
        end
        function h.give_back() h.list = {}; return true end
        function h.line() return '' end
        function h.restore() end
        function h.tick() h.ticks = h.ticks + 1 end
        function h.stop() h.list = {} end
        function h.applied() return 0 end
        return h
    end}
end

-- The fake options, colour and shape layers: each painter counted, each paint recorded {layer, parts, again}.
local function layers(w)
    local L = {made = {options = 0, colour = 0, shape = 0}, paints = {}, ticks = 0}
    L.answers = {owns = function() return false end, holds = function() return false end, shaped = function() end}
    local function painter(name)
        return function(given)
            L.made[name] = L.made[name] + 1
            L[name .. '_given'] = given
            local paint = function(parts, again)
                L.paints[#L.paints + 1] = {layer = name, parts = parts, again = again}
                return 0
            end
            if name == 'options' then return paint, L.answers end
            return paint
        end
    end
    local function tick() L.ticks = L.ticks + 1 end
    L.options = {painter = painter('options'), tick = tick, toggles = function() end}
    L.colour = {painter = painter('colour'), tick = tick}
    L.shape = {painter = painter('shape'), tick = tick}
    return L
end

local function actor(w, name)
    local s = obj(LEVEL .. name)
    s.StudioTag = {ToString = function() return 'GameMenu' end} -- FName [V P3 log:4].
    s.comps = {}
    local function add(field, cname, mesh_path)
        local c = component(w, s.path .. '.' .. cname, s)
        if mesh_path then c.SkeletalMesh = w.assets[mesh_path] end
        s[field] = c
        s.comps[#s.comps + 1] = c
    end
    add('MeshBody', 'Mesh_Body', OWN) -- [V pass2] MeshBody +0x358, the default subobject Mesh_Body.
    add('Mesh_Frindge', 'Mesh_Frindge', SB_HAIR)
    add('Mesh_Ponytail', 'Mesh_Ponytail')
    add('Mesh_Acc1', 'Mesh_Acc1')
    function s:K2_GetComponentsByClass() return {table.unpack(self.comps)} end
    function s:AddComponentByClass() error('the studio adds no mesh (parts=false)') end
    return s
end

-- A world with the studio s1, the pack suit, hair and earring, and a Studio over them. o: overrides for Studio.new.
local function world(o)
    local w = {assets = {}, log = {}, sets = {}, now = 100}
    for _, p in ipairs({OWN, SB_SUIT, SB_HAIR, SUIT, HAIR, EAR}) do w.assets[p] = mesh(p, 4) end
    StaticFindObject = function(path)
        if path:find('^/Game/') then return w.assets[path] end
        return obj(path)
    end
    LoadAsset = function() end
    FName = function(s) return s end
    package.loaded['core.unreal'] = nil
    package.loaded['closet.dress'] = nil
    package.loaded['closet.head.wear'] = fake_head(w)
    package.loaded['closet.equip.studio'] = nil
    local Fits = require('closet.fits')
    Fits.use({['p.suit'] = item('p.suit', 'FullOutfit', SUIT), ['h.hair'] = item('h.hair', 'Hair', HAIR),
        ['e.ear'] = item('e.ear', 'EarringL', EAR)})
    w.s1 = actor(w, 'BP_Studio_GameMenu_2')
    w.found = w.s1
    w.finds = 0
    w.L = layers(w)
    local args = {log = function(m) w.log[#w.log + 1] = m end, fits = Fits, options = w.L.options,
        colour = w.L.colour, shape = w.L.shape, toggles = function() end, packs = function() end,
        find = function() w.finds = w.finds + 1; return w.found end, clock = function() return w.now end}
    for k, v in pairs(o or {}) do args[k] = v end
    w.studio = require('closet.equip.studio').new(args)
    return w
end
local function done(f)
    return function()
        local good, why = pcall(f)
        require('closet.fits').use(nil)
        package.loaded['closet.head.wear'] = nil
        ok(good, why)
    end
end
local function path(c) return c.SkeletalMesh and c.SkeletalMesh.path end
local function count(w, needle)
    local n = 0
    for _, l in ipairs(w.log) do if l:find(needle, 1, true) then n = n + 1 end end
    return n
end
local SUIT_LOOK, HAIR_LOOK, EAR_LOOK = {{fit = 'p.suit'}}, {{fit = 'h.hair', slots = {'Hair'}}},
    {{fit = 'e.ear', slots = {'EarringL'}}}

run('studio_test', {
    actor_gives_the_studio = done(function()
        local w = world()
        eq(w.studio.actor(), w.s1, 'the studio found')
        eq(w.studio.actor(), w.s1) eq(w.finds, 1, 'kept: one walk')
        w.s1.alive, w.found = false, nil
        eq(w.studio.actor(), nil, 'a freed studio: nil')
    end),
    show_dresses_the_studio_body = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        eq(path(w.s1.MeshBody), SUIT, 'the suit on Mesh_Body')
        same(w.studio.showing(), SUIT_LOOK, 'showing gives the choices')
        same(w.head.o.names, {SBHair = 'Mesh_Frindge', SBPonytail = 'Mesh_Ponytail', Mesh_Face = 'Mesh_Face_Jali',
            SBAccSlot1 = 'Mesh_Acc1'}, 'the head part takes the studio names')
    end),
    a_redress_is_undone_on_the_next_tick = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        w.studio.tick()
        w.s1.MeshBody.SkeletalMesh = w.assets[SB_SUIT] -- SB's re-dress on a list move [V P3 log:623].
        w.L.paints = {}
        w.studio.tick()
        eq(path(w.s1.MeshBody), SUIT, 'the suit back')
        eq(w.L.paints[1].layer, 'options', 'the options painter first')
        eq(w.L.paints[1].parts[1].c, w.s1.MeshBody, 'with the studio parts')
    end),
    the_studio_paints_with_its_own_painters = done(function()
        local w = world()
        same(w.L.made, {options = 1, colour = 1, shape = 1}, 'each painter made once in new')
        eq(w.L.colour_given, w.L.answers, 'the colour painter asks the studio options answers')
        eq(w.L.shape_given, w.L.answers, 'the shape painter too')
        ok(w.studio.show(SUIT_LOOK))
        w.studio.tick() w.studio.tick()
        same(w.L.made, {options = 1, colour = 1, shape = 1}, 'no other painter made')
        eq(w.L.ticks, 0, "the layers' own ticks are never called")
        local layers_seen = {}
        for i = 1, 3 do layers_seen[i] = w.L.paints[i].layer end
        same(layers_seen, {'options', 'colour', 'shape'}, 'the three painters in order')
    end),
    -- A new look on the studio (a show, a re-apply) paints from scratch: its materials and curves are new.
    a_new_look_paints_again = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        w.studio.tick()
        for _, p in ipairs(w.L.paints) do eq(p.again, true, p.layer .. ': the first paint of a look') end
        w.L.paints = {}
        w.studio.tick()
        for _, p in ipairs(w.L.paints) do eq(p.again, false, p.layer .. ': the same look') end
        w.s1.MeshBody.SkeletalMesh = w.assets[SB_SUIT]
        w.L.paints = {}
        w.studio.tick()
        for _, p in ipairs(w.L.paints) do eq(p.again, true, p.layer .. ': after a re-apply') end
    end),
    a_late_sb_redress_is_undone = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        w.now = w.now + 0.1; w.studio.tick()
        w.now = w.now + 0.1; w.studio.tick()
        local sets = #w.sets
        eq(path(w.s1.MeshBody), SUIT)
        w.now = w.now + 0.3
        w.s1.MeshBody.SkeletalMesh = w.assets[SB_SUIT]
        eq(#w.sets, sets, 'two clean ticks set nothing')
        w.studio.tick()
        eq(path(w.s1.MeshBody), SUIT, 'the suit back')
    end),
    a_hair_redress_is_undone = done(function()
        local w = world()
        ok(w.studio.show(HAIR_LOOK))
        eq(path(w.s1.Mesh_Frindge), HAIR)
        w.studio.tick()
        w.s1.Mesh_Frindge.SkeletalMesh = w.assets[SB_HAIR]
        w.studio.tick()
        eq(path(w.s1.Mesh_Frindge), HAIR, 'our hair back')
    end),
    an_earring_redress_is_undone = done(function()
        local w = world()
        ok(w.studio.show(EAR_LOOK))
        w.studio.tick()
        w.s1.Mesh_Acc1.SkeletalMesh = nil -- SB's own: none [V P3 log:34].
        w.studio.tick()
        eq(path(w.s1.Mesh_Acc1), EAR, 'our earring back')
    end),
    nil_shows_sbs_look = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        ok(w.studio.show(nil))
        eq(path(w.s1.MeshBody), OWN, "SB's own body mesh back")
        eq(w.studio.showing(), nil)
        w.s1.MeshBody.SkeletalMesh = w.assets[SB_SUIT]
        local sets = #w.sets
        w.L.paints = {}
        w.studio.tick()
        eq(#w.sets, sets, 'no SetSkeletalMesh') eq(path(w.s1.MeshBody), SB_SUIT, "SB's re-dress stays")
        eq(#w.L.paints, 1, 'Global colours paint SB\'s own look')
        eq(w.L.paints[1].layer, 'colour')
        eq(w.L.paints[1].parts[1].c, w.s1.MeshBody)
        eq(w.L.paints[1].parts[1].slots[0], 'FullOutfit')
    end),
    a_freed_studio_is_not_read = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        w.studio.tick()
        local old = w.s1
        old.GetFullName = function() return 'BP_Studio_GameMenu_C ' .. LEVEL .. 'BP_Studio_GameMenu_3' end
        local body = old.MeshBody
        body.SetSkeletalMesh = function() error('the old studio body was called') end
        w.s2 = actor(w, 'BP_Studio_GameMenu_3')
        w.found = w.s2
        w.studio.tick()
        eq(path(w.s2.MeshBody), SUIT, 'the new studio dressed')
        eq(path(body), SUIT, 'the old one left as it was')
    end),
    no_studio_is_quiet = done(function()
        local w = world()
        w.found = nil
        local good, why = w.studio.show(SUIT_LOOK)
        eq(good, false) eq(why, 'no studio')
        eq(select(2, w.studio.show(SUIT_LOOK)), 'no studio')
        eq(count(w, 'no studio'), 1, 'logged once over two calls')
        eq(#w.sets, 0)
    end),
    -- The default find: FindAllOf('BP_Studio_GameMenu_C') filtered on StudioTag GameMenu; at most once a second while
    -- it finds none.
    the_default_find_takes_the_gamemenu_studio = done(function()
        local w = world({find = false})
        local other = actor(w, 'BP_Studio_Other')
        other.StudioTag = {ToString = function() return 'Photo' end}
        local walks = 0
        FindAllOf = function(class)
            walks = walks + 1
            eq(class, 'BP_Studio_GameMenu_C')
            return w.listed
        end
        w.listed = nil
        eq(select(2, w.studio.show(SUIT_LOOK)), 'no studio')
        w.studio.show(SUIT_LOOK)
        eq(walks, 1, 'no second walk within a second')
        w.now = w.now + 1.1
        w.listed = {other, w.s1}
        ok(w.studio.show(SUIT_LOOK))
        eq(path(w.s1.MeshBody), SUIT, 'the GameMenu studio') eq(path(other.MeshBody), OWN, 'not the other')
        FindAllOf = nil
    end),
    stop_gives_sbs_look_back = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        w.studio.stop()
        eq(path(w.s1.MeshBody), OWN, "SB's own body mesh back") eq(w.studio.showing(), nil)
    end),
    forget_makes_no_engine_call = done(function()
        local w = world()
        ok(w.studio.show(SUIT_LOOK))
        local sets, finds = #w.sets, w.finds
        w.studio.forget()
        w.s1.MeshBody.SkeletalMesh = w.assets[SB_SUIT]
        w.studio.tick()
        eq(#w.sets, sets, 'no SetSkeletalMesh') eq(w.finds, finds, 'no find') eq(w.studio.showing(), nil)
        ok(w.studio.show(SUIT_LOOK))
        eq(path(w.s1.MeshBody), SUIT, 'a new show dresses it again')
    end),
})
