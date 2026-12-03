-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- closet/tints.lua's world paint over a fake world EVE (her Mesh), a fake dress (parts, plan) and a fake colour painter:
-- SB's suit is painted with its own tint names while no closet body is worn, only again on a new suit or body, and
-- SB's values come back (an empty paint) before a closet body, in a game look, while the dress is paused and at stop.
local run = dofile('tests/lua/closet/run.lua')

local addr = 0
local function obj(path, fields)
    local o = fields or {}
    addr = addr + 1
    o.path, o.alive, o.addr = path, true, addr
    o.type = function() return 'UObject' end
    function o:IsValid() return self.alive end
    function o:GetFullName() return 'Class ' .. self.path end
    function o:GetAddress() return self.addr end
    return o
end
local function mat(path, vecs)
    local m = obj(path)
    m.VectorParameterValues = {}
    for _, n in ipairs(vecs) do m.VectorParameterValues[#m.VectorParameterValues + 1] = {ParameterInfo = {Name = n}} end
    return m
end
-- A suit mesh whose slot 0 names BaseTint and slot 1 none.
local function suit(path)
    local m = obj(path)
    m.Materials = {{MaterialInterface = mat(path .. ':M0', {'BaseTint'})}, {MaterialInterface = mat(path .. ':M1', {})}}
    return m
end
local SB_SUIT = '/Game/Art/Character/PC/CH_P_EVE_29/CH_P_EVE_29_TypeB.CH_P_EVE_29_TypeB'
local OTHER = '/Game/Art/Character/PC/CH_P_EVE_09/CH_P_EVE_09.CH_P_EVE_09'
local TACHY = '/Game/Art/Character/PC/CH_P_EVE_10/CH_P_EVE_10.CH_P_EVE_10'

local function world(quiet, room)
    package.path = 'mod/StellarCoop/Scripts/?.lua;' .. package.path
    FName = function(s) return s end
    package.loaded['closet.tints'] = nil
    local w = {log = {}, paints = {}, parts = {}, plan = nil}
    w.body = obj('/Game/Level.Level:PersistentLevel.EVE.Mesh')
    w.body.SkeletalMesh = suit(SB_SUIT)
    function w.body:GetNumMaterials() return #self.SkeletalMesh.Materials end
    function w.body:GetMaterial(i) return self.SkeletalMesh.Materials[i + 1].MaterialInterface end
    w.eve = {Mesh = w.body}
    local dress = {parts = function() return w.parts end, plan = function() return w.plan end}
    local colour = {painter = function()
        if quiet then return function() w.n = (w.n or 0) + 1 end end -- A heap test: no table a paint.
        return function(parts, again) w.paints[#w.paints + 1] = {parts = parts, again = again} end
    end}
    w.tints = require('closet.tints').world({log = function(m) w.log[#w.log + 1] = m end, dress = dress,
        colour = colour, her = function() return w.eve end, game_looks = {[TACHY] = true}, room = room})
    return w
end
local function last(w) return w.paints[#w.paints] end

run('tints_test', {
    -- Round 21 (run37a 19:18:29.48: 'restore 14.0, packs 1.0, world tint 4.0, lily world 2.0' in a 21 ms pass at a
    -- world entry): a new suit's read and first paint wait for a pass with room (o.room), Tints.ROOM_WAIT passes at most.
    a_new_suit_waits_for_a_pass_with_room = function()
        local has = false
        local w = world(false, function() return has end)
        local Tints = require('closet.tints')
        w.tints.tick()
        eq(#w.paints, 0, 'no room: no read, no paint') eq(#w.log, 0, 'nothing read')
        has = true
        w.tints.tick()
        eq(#w.paints, 1, 'a pass with room: read and painted')
        eq(w.log[1], 'closet world tint: a new suit read and painted in a pass with room (round 21)')
        has = false
        w.tints.tick()
        eq(#w.paints, 2, 'the same suit: its paint needs no room')
        w.body.SkeletalMesh = suit(OTHER)
        for _ = 1, Tints.ROOM_WAIT do w.tints.tick() end
        eq(#w.paints, 2, 'a new suit waits')
        w.tints.tick()
        eq(#w.paints, 3, 'after ROOM_WAIT passes: read with no room') eq(last(w).parts[1].mesh, OTHER)
    end,
    -- Perf round 7: inside a closet/pace.lua span a tint read stops at the budget (nil) and goes on at the next call;
    -- the parts it ends with are the ones a read run through gives.
    a_paced_tint_read_goes_on_over_calls = function()
        world()
        local Pace = require('closet.pace')
        local Tints = require('closet.tints')
        local function body()
            local c = obj('/Game/Level.Level:PersistentLevel.Studio.Mesh')
            c.SkeletalMesh = obj(SB_SUIT)
            c.SkeletalMesh.Materials = {}
            for i = 1, 6 do
                c.SkeletalMesh.Materials[i] = {MaterialInterface = mat(SB_SUIT .. ':M' .. i, i % 2 == 0 and {'BaseTint'} or {})}
            end
            function c:GetNumMaterials() return #self.SkeletalMesh.Materials end
            function c:GetMaterial(i) return self.SkeletalMesh.Materials[i + 1].MaterialInterface end
            return c
        end
        local slots = {[0] = 'FullOutfit', [1] = 'FullOutfit', [2] = 'FullOutfit', [3] = 'FullOutfit', [4] = 'FullOutfit',
            [5] = 'FullOutfit'}
        local c = body()
        local whole = Tints.new({}).tinted({{c = body(), fit = 'f', mesh = SB_SUIT, slots = slots}}, false, 1, 'eve')
        local t = Tints.new({})
        local now = 0
        local clock = function() now = now + 0.003; return now end
        local calls, out = 0, nil
        while not out and calls < 20 do
            Pace.start(clock)
            out = t.tinted({{c = c, fit = 'f', mesh = SB_SUIT, slots = slots}}, false, 1, 'eve')
            Pace.stop()
            calls = calls + 1
        end
        ok(out, 'ended') ok(calls >= 3, 'split over ' .. calls .. ' calls')
        same(out[1].tints, whole[1].tints, 'the same tint names') same(out[1].slots, whole[1].slots, 'the same slots')
    end,
    sbs_suit_is_painted_with_its_tint_names = function()
        local w = world()
        w.tints.tick()
        local p = last(w)
        eq(#p.parts, 1) eq(p.parts[1].c, w.body)
        same(p.parts[1].slots, {[0] = 'FullOutfit'}, 'only the slot with a tint parameter')
        same(p.parts[1].tints, {[0] = 'BaseTint'})
        eq(p.again, true, 'from scratch the first time')
        eq(w.log[1], 'colour: world stock ' .. SB_SUIT .. ' on Class /Game/Level.Level:PersistentLevel.EVE.Mesh: '
            .. '1 param(s) BaseTint')
        ok(w.log[2]:find('colour: world stock slots of ' .. SB_SUIT .. ' (FullOutfit takes Primary): 0 FullOutfit: ', 1,
            true), 'each slot once a mesh: ' .. tostring(w.log[2]))
        ok(w.log[2]:find(':M0 -> BaseTint; 1 FullOutfit: ', 1, true), 'slot 0 paints BaseTint')
        ok(w.log[2]:find(':M1 -> no tint parameter', 1, true), 'slot 1 says why not')
        w.tints.tick()
        eq(last(w).again, false, 'the same suit: the painter decides (change only)')
        eq(#w.log, 2, 'said once')
    end,
    -- Schizo, 1 Dec 2026: Global colours recoloured her skin on Planet Diving Suit (7th). A stock material with a skin
    -- parameter (ML_STK_SkinTint beside BaseTint) or skin in its name or parent chain is never painted.
    a_stock_material_with_skin_is_never_painted = function()
        local w = world()
        local m = obj(OTHER)
        m.Materials = {{MaterialInterface = mat(OTHER .. ':Suit', {'BaseTint'})},
            {MaterialInterface = mat(OTHER .. ':Body', {'BaseTint', 'ML_STK_SkinTint'})},
            {MaterialInterface = mat('/Game/Art/Character/PC/CH_P_EVE_09/MI_EVE_09_Skin', {'BaseTint'})}}
        local parent = mat('/Game/Art/Character/Common/MA_Skin_EVE.MA_Skin_EVE', {})
        local child = mat(OTHER .. ':Arms', {'Base Color Tint'})
        child.Parent = parent
        m.Materials[4] = {MaterialInterface = child}
        w.body.SkeletalMesh = m
        w.tints.tick()
        local p = last(w)
        same(p.parts[1].slots, {[0] = 'FullOutfit'}, 'the suit slot alone')
        same(p.parts[1].tints, {[0] = 'BaseTint'})
        ok(w.log[2]:find('-> skin param: vec:ML_STK_SkinTint', 1, true), 'the skin parameter said')
        ok(w.log[2]:find('-> skin: /Game/Art/Character/PC/CH_P_EVE_09/MI_EVE_09_Skin', 1, true), 'skin in the name')
        ok(w.log[2]:find('-> skin or hair: /Game/Art/Character/Common/MA_Skin_EVE', 1, true), 'a skin parent')
    end,
    -- Perf round 8 (run22: 'eve steps: tinted 21.0', one slot's read on a new material instance): an asset parent's
    -- parameter names are read once a Lua load; a second material on the same parents reads only its own arrays. The
    -- names, their order and the parent chain stay as a full read gives them.
    an_asset_parents_params_are_read_once = function()
        local w = world()
        local Tints = require('closet.tints')
        local reads = 0
        local function counted(m)
            local arr = m.VectorParameterValues
            m.VectorParameterValues = nil
            return setmetatable(m, {__index = function(_, k)
                if k == 'VectorParameterValues' then reads = reads + 1; return arr end
            end})
        end
        local base = counted(mat('/Game/Art/Common/MA_Suit.MA_Suit', {'BaseTint', 'Rough'}))
        local inst = counted(mat('/Game/Art/Common/MI_Suit.MI_Suit', {'Rough', 'Sheen'}))
        inst.Parent = base
        local a = mat('/Engine/Transient.MaterialInstanceDynamic_1', {'Dirt'})
        a.Parent = inst
        local _, order, parents = Tints.params(a)
        same(order, {'vec:Dirt', 'vec:Rough', 'vec:Sheen', 'vec:BaseTint'})
        same(parents, {'/Game/Art/Common/MI_Suit.MI_Suit', '/Game/Art/Common/MA_Suit.MA_Suit'})
        eq(reads, 2, 'each parent read once')
        local b = mat('/Engine/Transient.MaterialInstanceDynamic_2', {'Wet'})
        b.Parent = inst
        local names2, order2, parents2 = Tints.params(b)
        same(order2, {'vec:Wet', 'vec:Rough', 'vec:Sheen', 'vec:BaseTint'}) same(parents2, parents)
        eq(names2['vec:BaseTint'], true)
        eq(reads, 2, 'the same parents: not read again')
        eq(w ~= nil, true)
    end,
    a_new_suit_paints_from_scratch = function()
        local w = world()
        w.tints.tick()
        w.body.SkeletalMesh = suit(OTHER) -- SB's equip of another suit.
        w.tints.tick()
        eq(last(w).again, true, 'records of the old suit forgotten, not given back')
        eq(last(w).parts[1].mesh, OTHER)
    end,
    a_closet_body_gives_sbs_values_back = function()
        local w = world()
        w.tints.tick()
        w.tints.unpaint() -- The dress about to put a closet body on.
        same(last(w).parts, {}) eq(last(w).again, false, 'given back: the same suit is on')
        w.plan = {body = {mesh = '/Game/P/V1.V1'}}
        local n = #w.paints
        w.tints.tick()
        eq(#w.paints, n, 'nothing painted under a closet body')
    end,
    a_head_only_look_still_paints_sbs_suit = function()
        local w = world()
        w.plan = {head = {}}
        w.tints.tick()
        eq(#last(w).parts, 1)
    end,
    a_changed_mesh_is_never_given_an_old_material = function()
        local w = world()
        w.tints.tick()
        w.plan = {body = {mesh = '/Game/P/V1.V1'}}
        w.body.SkeletalMesh = suit(OTHER)
        w.tints.tick()
        same(last(w).parts, {}) eq(last(w).again, true, 'forgotten only')
    end,
    a_game_look_or_a_paused_dress_gives_back = function()
        local w = world()
        w.tints.tick()
        w.parts = nil -- Paused or stopped.
        w.tints.tick()
        same(last(w).parts, {}) eq(last(w).again, false)
        w.parts = {}
        w.tints.tick()
        w.body.SkeletalMesh = suit(TACHY)
        w.tints.tick()
        same(last(w).parts, {}) eq(last(w).again, true, 'Tachy Mode: another mesh, forgotten')
    end,
    stop_gives_back_once = function()
        local w = world()
        w.tints.tick()
        w.tints.stop()
        same(last(w).parts, {})
        local n = #w.paints
        w.tints.stop()
        eq(#w.paints, n, 'nothing left to give back')
    end,
    -- Perf round 4 (run18: about 3.8 KB of garbage a closet pass idle on the grid): a tick on the same body and mesh
    -- reads no path, builds no key, string or table; a closet body skips the dress's parts.
    an_unchanged_suit_tick_allocates_nothing = function()
        local w = world(true)
        local Made = require('closet.head.made')
        local path_of, reads = Made.path_of, 0
        Made.path_of = function(...) reads = reads + 1; return path_of(...) end
        local good, why = pcall(function()
            w.tints.tick() w.tints.tick()
            local r = reads
            collectgarbage('collect') collectgarbage('stop')
            local before = collectgarbage('count')
            for _ = 1, 1000 do w.tints.tick() end
            local kb = collectgarbage('count') - before
            collectgarbage('restart')
            ok(kb < 1, ('1000 ticks allocated %.2f KB'):format(kb))
            eq(reads, r, 'no mesh path read again')
        end)
        Made.path_of = path_of
        ok(good, why)
    end,
    no_eve_paints_nothing = function()
        local w = world()
        w.eve = nil
        w.tints.tick()
        eq(#w.paints, 0)
    end,
})
