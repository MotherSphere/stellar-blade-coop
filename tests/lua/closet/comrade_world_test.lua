-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- closet/comrade_world.lua over a fake world: the player EVE and two other SBCharacters, one of them Lily (her
-- MeshInfoList body wears the costume SB's GetEquipLilyMeshAssetPath gives), the real closet/dress.lua and fake options
-- and colour painters. Her closet choice goes on her body only, again after SB dresses her again and after a map
-- change; her own palette paints her; EVE is never dressed; coop off gives SB's Lily back.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}

local addresses = 0
local function obj(path, fields)
    local o = fields or {}
    addresses = addresses + 1
    o.path, o.alive, o.addr = path, true, addresses
    o.type = function() return 'UObject' end
    function o:IsValid() return self.alive end
    function o:GetFullName() return 'Class ' .. self.path end
    function o:GetAddress() return self.addr end
    function o:IsA() return false end
    return o
end
local function mesh(path, n)
    local m = obj(path)
    m.Skeleton = obj('/Game/Art/Skeleton.Skeleton')
    m.Materials = {}
    for i = 1, n do m.Materials[i] = {MaterialInterface = obj(path .. ':M' .. (i - 1))} end
    return m
end
local function component(w, path)
    local c = obj(path)
    c.mats, c.overrides, c.hidden = {}, 0, {}
    function c:SetSkeletalMesh(m) w.sets[#w.sets + 1] = self.path .. ' ' .. (m and m.path or 'nil'); self.SkeletalMesh = m end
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
    return c
end

local LEVEL = '/Game/Maps/World.World:PersistentLevel.'
-- Her costume as GetEquipLilyMeshAssetPath would give it (a path with no object part) and its mesh.
local COSTUME = '/Game/Art/Character/NPC/CH_NPC_Lily_02/CH_NPC_Lily_02_TypeB'
local LILY_OWN = COSTUME .. '.CH_NPC_Lily_02_TypeB'
local NEW_COSTUME = '/Game/Art/Character/NPC/CH_NPC_Lily_03/CH_NPC_Lily_03.CH_NPC_Lily_03'
local EVE_SUIT = '/Game/Art/Character/PC/CH_P_EVE_29/CH_P_EVE_29.CH_P_EVE_29'
local NPC = '/Game/Art/Character/NPC/CH_NPC_01/CH_NPC_01_Body.CH_NPC_01_Body'
local LSUIT = '/Game/L/Lily.Lily'
-- Adam's costume as the studio's Adam_Mesh_Body shows it, another Adam costume, and a pack suit.
local ADAM_OWN = '/Game/Art/Character/NPC/CH_NPC_Adam_01/CH_NPC_Adam_01_Body.CH_NPC_Adam_01_Body'
local ADAM_OTHER = '/Game/Art/Character/NPC/CH_NPC_Adam_02/CH_NPC_Adam_02_Body.CH_NPC_Adam_02_Body'
local ASUIT = '/Game/A/Adam.Adam'

-- An SBCharacter: CharacterDataId (BroadcastSpawnInfo) and a MeshInfoList whose first entry is its body.
local function character(w, name, id, body_mesh)
    local a = obj(LEVEL .. name)
    local body = component(w, a.path .. '.Body')
    body.SkeletalMesh = w.assets[body_mesh]
    a.body = body
    a.BroadcastSpawnInfo = {CharacterDataId = id}
    a.MeshInfoList = {{MeshComponent = body}, {MeshComponent = nil}}
    function a:AddComponentByClass() error('no added mesh on Lily (parts=false)') end
    function a:K2_GetComponentsByClass() return {body} end
    return a
end

local function world(o)
    o = o or {}
    local w = {assets = {}, log = {}, sets = {}, paints = {}, now = 100, worn = o.worn, path = COSTUME}
    for _, p in ipairs({LILY_OWN, NEW_COSTUME, EVE_SUIT, NPC, LSUIT, ADAM_OWN, ADAM_OTHER, ASUIT}) do w.assets[p] = mesh(p, 4) end
    StaticFindObject = function(path)
        if path:find('^/Game/') then return w.assets[path] end
        return obj(path)
    end
    LoadAsset = function() end
    FName = function(s) return s end
    package.loaded['core.unreal'] = nil
    package.loaded['closet.dress'] = nil
    package.loaded['closet.tints'] = nil
    package.loaded['closet.comrade_world'] = nil
    local Fits = require('closet.fits')
    Fits.use({['l.suit'] = {UniqueFitID = 'l.suit', DisplayName = 'l.suit', Slot = 'FullOutfit', CharacterID = 'LILY',
        File = '~mods\\P\\p.dekcns.json', Variants = {{Mesh = LSUIT, HiddenMats = {}}},
        UserConfigs = {MaterialToggles = {}}},
        ['a.suit'] = {UniqueFitID = 'a.suit', DisplayName = 'a.suit', Slot = 'FullOutfit', CharacterID = 'ADAM',
        File = '~mods\\P\\a.dekcns.json', Variants = {{Mesh = ASUIT, HiddenMats = {}}},
        UserConfigs = {MaterialToggles = {}}},
        ['v.suit'] = {UniqueFitID = 'v.suit', DisplayName = 'v.suit', Slot = 'FullOutfit', CharacterID = 'EVE',
        File = '~mods\\P\\v.dekcns.json', Variants = {{Mesh = EVE_SUIT, HiddenMats = {}}},
        UserConfigs = {MaterialToggles = {}}}})
    w.eve = character(w, 'EVE', 1, EVE_SUIT)
    w.npc = character(w, 'NPC', 2, NPC)
    w.lily = character(w, 'Lily', 30010, LILY_OWN)
    w.adam = character(w, 'Adam', 30020, ADAM_OWN)
    w.chars = {w.eve, w.npc, w.lily, w.adam}
    local function painter(name)
        return function()
            local paint = function(parts, again) w.paints[#w.paints + 1] = {layer = name, parts = parts, again = again} end
            if name == 'options' then
                return paint, {owns = function() return false end, holds = function() return false end}
            end
            return paint
        end
    end
    w.palette = o.palette or ''
    w.L = require('closet.comrade_world').new({log = function(m) w.log[#w.log + 1] = m end, fits = Fits,
        options = {painter = painter('options'), changes = o.changes},
        colour = {painter = painter('colour'), words = o.words or function() return w.palette end, wanted = o.wanted},
        toggles = o.toggles or function() end, packs = function() end, worn = function() return w.worn end,
        clock = function() return w.now end, player = function() return w.eve end,
        path = not o.kind and function() return w.path end or nil, kind = o.kind, store = o.store,
        characters = function() return w.chars end, preload = o.preload, world = o.world, turn = o.turn, room = o.room})
    return w
end
local function path(c) return c.SkeletalMesh and c.SkeletalMesh.path end
local function colours(w)
    local out = {}
    for _, p in ipairs(w.paints) do if p.layer == 'colour' then out[#out + 1] = p end end
    return out
end
local function count(w, needle)
    local n = 0
    for _, l in ipairs(w.log) do if l:find(needle, 1, true) then n = n + 1 end end
    return n
end
local function done(f)
    return function()
        local good, why = pcall(f)
        require('closet.fits').use(nil)
        ok(good, why)
    end
end

run('comrade_world_test', {
    -- Rank 6 of the hide-option map: a toggle change of her worn outfit shows its sections again on the mesh she wears
    -- (her dress's reshow), with no wear. Before, it took effect only at her next wear.
    a_toggle_change_shows_her_sections_again = done(function()
        local map, changes = {}, 0
        local w = world({worn = 'l.suit', toggles = function() return map end, changes = function() return changes end})
        w.L.tick() w.L.tick()
        eq(path(w.lily.body), LSUIT, 'her outfit on')
        local sets = #w.sets
        map, changes = {['l.suit'] = {[2] = false}}, 1
        w.L.tick()
        eq(w.lily.body.hidden['0:2'], true, 'the section turned off hidden')
        eq(#w.sets, sets, 'not worn again')
        map, changes = {}, 2
        w.L.tick()
        eq(w.lily.body.hidden['0:2'], nil, 'shown again')
        eq(#w.sets, sets, 'still not worn again')
    end),
    -- Measured in game ('lily world 117 ms', its wear's loads 106 ms): with a preload route her outfit's mesh is
    -- asked async first, a step a pass; she wears it at the pass after the preload ended.
    her_choice_is_asked_async_before_it_is_worn = done(function()
        local asked, steps = nil, 0
        local w = world({worn = 'l.suit', preload = function(paths)
            asked = paths
            return function() steps = steps + 1; return steps >= 2 end
        end})
        w.L.tick()
        same(asked, {LSUIT}, "her outfit's mesh asked") eq(steps, 1)
        eq(path(w.lily.body), LILY_OWN, 'not worn while it loads')
        w.now = w.now + 0.1; w.L.tick()
        eq(steps, 2) eq(path(w.lily.body), LILY_OWN, 'the preload ended: worn at the next pass')
        w.now = w.now + 0.1; w.L.tick()
        eq(path(w.lily.body), LSUIT, 'worn after the preload')
        eq(count(w, 'lily: world l.suit asked async before it is worn'), 1)
    end),
    -- (review of 63d0962f: the preload's state outlived a map change, so the second load of the same fit
    -- in a Lua load wore it with a synchronous load, 'lily world 108 ms' after a warp): the Lily found again after a
    -- map change has her outfit's mesh asked again first; its skeleton too when Dress.SKELETONS puts one on it.
    her_choice_is_asked_async_again_after_a_map_change = done(function()
        local asked = {}
        local w = world({worn = 'l.suit', preload = function(paths)
            asked[#asked + 1] = paths
            return function() return true end
        end})
        local Dress = require('closet.dress')
        local skel = '/Game/S/Skel.Skel'
        Dress.SKELETONS[LSUIT] = skel
        local good, why = pcall(function()
            for _ = 1, 3 do w.now = w.now + 0.1; w.L.tick() end
            eq(path(w.lily.body), LSUIT, 'worn after the preload')
            same(asked, {{LSUIT, skel}}, 'her mesh and its skeleton asked once')
            w.lily.alive = false -- The map changes.
            local again = character(w, 'Lily2', 30010, LILY_OWN)
            w.chars = {w.eve, again}
            w.L.tick()
            w.now = w.now + 10
            w.L.tick()
            eq(#asked, 2, 'asked again for the Lily found again')
            eq(path(again.body), LILY_OWN, 'not worn while it loads')
            for _ = 1, 3 do w.now = w.now + 0.1; w.L.tick() end
            eq(path(again.body), LSUIT, 'the new Lily dressed')
            eq(count(w, "lily: the world comrade's preload dropped with her"), 1)
        end)
        Dress.SKELETONS[LSUIT] = nil
        if not good then error(why, 0) end
    end),
    her_choice_goes_on_the_world_lily_only = done(function()
        local w = world({worn = 'l.suit'})
        w.L.tick()
        eq(path(w.lily.body), LSUIT, 'her closet outfit on her body')
        eq(path(w.eve.body), EVE_SUIT, 'EVE is never dressed') eq(path(w.npc.body), NPC)
        eq(count(w, 'lily: world l.suit on Class ' .. LEVEL .. 'Lily.Body'), 1)
        -- Measured in game ('lily world 16.0', her wear and paint in one tick): her paint at the next pass.
        eq(#colours(w), 0, 'no paint in the pass of her wear')
        w.L.tick()
        local c = colours(w)
        eq(c[#c].parts[1].c, w.lily.body, 'her own palette paints her')
        eq(path(w.adam.body), ADAM_OWN, 'Adam untouched by her choice')
    end),
    -- Measured in game ('restore 6.0, lily world 16.0' in a 22 ms pass): her wear waits for a pass
    -- with room (ROOM_WAIT passes at most) and her paint comes at the pass after it; one line says it.
    her_wear_waits_for_a_pass_with_room = done(function()
        local room = false
        local w = world({worn = 'l.suit', room = function() return room end})
        w.L.tick()
        eq(path(w.lily.body), LILY_OWN, 'no room: not worn')
        room = true
        w.L.tick()
        eq(path(w.lily.body), LSUIT, 'worn in a pass with room') eq(#colours(w), 0, 'no paint in it')
        w.L.tick()
        ok(#colours(w) > 0, 'painted at the next pass')
        eq(count(w, 'lily: world wear in a pass with room, its paint at the next pass'), 1)
        room = false
        w = world({worn = 'l.suit', room = function() return room end})
        for _ = 1, require('closet.comrade_world').ROOM_WAIT do w.L.tick() end
        eq(path(w.lily.body), LILY_OWN, 'it waits ROOM_WAIT passes')
        w.L.tick()
        eq(path(w.lily.body), LSUIT, 'then it is worn')
    end),
    the_candidates_are_logged_once = done(function()
        local w = world({worn = 'l.suit'})
        w.path = '/Game/None/Nothing'
        w.L.tick() w.now = w.now + 5 w.L.tick()
        eq(count(w, 'lily: world candidate Class ' .. LEVEL .. 'Lily id 30010 body ' .. LILY_OWN), 1)
        eq(count(w, 'lily: world candidate Class ' .. LEVEL .. 'EVE'), 0, 'the player is no candidate')
        eq(count(w, 'lily: no world Lily'), 1, 'said once')
        eq(path(w.lily.body), LILY_OWN, 'nothing dressed')
        -- Measured in game (16 candidate lines for each of the three comrades in one pass at the world entry): the
        -- next comrade's walk on that map lists none.
        local Fits = require('closet.fits')
        local drone = require('closet.comrade_world').new({log = function(m) w.log[#w.log + 1] = m end, fits = Fits,
            kind = 'drone', options = {painter = function() return function() end, {} end},
            colour = {painter = function() return function() end end, words = function() return 'primary=on:1,0,0' end},
            toggles = function() end, packs = function() end, worn = function() end, clock = function() return w.now end,
            player = function() return w.eve end, characters = function() return w.chars end,
            store = {load = function() return '/Game/None/Drone' end}})
        drone.tick()
        eq(count(w, 'drone: no world Drone'), 1, 'the drone walked') eq(count(w, 'drone: world candidate'), 0)
    end),
    the_player_is_never_lily = done(function()
        local w = world({worn = 'l.suit'})
        w.path = EVE_SUIT
        w.chars = {w.eve, w.npc}
        w.L.tick()
        eq(path(w.eve.body), EVE_SUIT, 'EVE wears her suit')
    end),
    no_choice_and_no_palette_walks_for_nothing = done(function()
        local w = world()
        local walks = 0
        w.chars = setmetatable({}, {__index = function() walks = walks + 1 end})
        w.L.tick()
        eq(walks, 0) eq(#w.paints, 0)
    end),
    her_palette_alone_paints_her_stock_costume = done(function()
        local w = world({palette = 'primary=on:1,0,0'})
        w.L.tick()
        local c = colours(w)
        eq(path(w.lily.body), LILY_OWN, 'her costume kept')
        ok(#c > 0, 'painted') eq(c[#c].again, true)
        eq(c[#c].parts[1].c, w.lily.body) same(c[#c].parts[1].slots, {}, 'no tint parameter on the fake costume')
    end),
    sb_dressing_her_again_puts_the_choice_back = done(function()
        local w = world({worn = 'l.suit'})
        w.L.tick()
        w.lily.body.SkeletalMesh = w.assets[NEW_COSTUME] -- SB's equip of another costume.
        local READ = require('closet.comrade_world').READ
        w.L.tick()
        eq(path(w.lily.body), NEW_COSTUME, 'not read again inside READ s')
        w.now = w.now + READ w.L.tick() w.L.tick()
        eq(path(w.lily.body), LSUIT, 'worn again within READ s')
        w.worn = nil
        w.L.tick()
        eq(path(w.lily.body), NEW_COSTUME, "SB's newest costume back, not the older one")
    end),
    -- Measured in game (lily world 0.3 KB a pass): an unchanged world Lily rests a whole second between reads;
    -- SB's equip of her costume (seek) reads at the next tick.
    a_rested_lily_reads_once_a_second_and_at_once_after_an_sb_equip = done(function()
        local w = world({worn = 'l.suit'})
        w.L.tick() w.L.tick()
        eq(require('closet.comrade_world').READ, 1)
        eq(count(w, 'lily: world look rests 1.0 s between reads'), 1)
        w.lily.body.SkeletalMesh = w.assets[NEW_COSTUME]
        w.now = w.now + 0.5 w.L.tick()
        eq(path(w.lily.body), NEW_COSTUME, 'not read again inside the second')
        w.L.seek()
        w.L.tick() w.L.tick()
        eq(path(w.lily.body), LSUIT, "worn again at once after SB's equip")
    end),
    a_map_change_finds_her_again = done(function()
        local w = world({worn = 'l.suit'})
        w.L.tick()
        w.lily.alive = false
        local again = character(w, 'Lily2', 30010, LILY_OWN)
        w.chars = {w.eve, again}
        w.L.tick()
        eq(path(again.body), LILY_OWN, 'no walk before FIND s')
        w.now = w.now + 10
        w.L.tick() w.L.tick()
        eq(path(again.body), LSUIT, 'the new Lily dressed')
    end),
    -- The world search is never periodic: a map load (a new player), a new choice or palette, or SB's equip of her
    -- costume (seek) starts at most TRIES walks backing off from FIND s, then none until the next such event.
    no_lily_walks_only_after_a_map_load_a_choice_or_an_equip = done(function()
        local w = world({worn = 'l.suit'})
        w.path = '/Game/None/Nothing'
        local walks = 0
        local chars = w.chars
        local function walk_at(t) w.now = t w.L.tick() end
        w.chars = setmetatable({}, {__index = function(_, i) if i == 1 then walks = walks + 1 end return chars[i] end})
        for t = 100, 3700, 0.5 do walk_at(t) end
        local LilyWorld = require('closet.comrade_world')
        eq(walks, LilyWorld.TRIES, 'TRIES walks in an hour, then none')
        eq(count(w, 'lily: a world walk took'), 1, 'the cost is logged once')
        w.eve = character(w, 'EVE2', 1, EVE_SUIT) -- A map change: a new player.
        chars[1] = w.eve
        for t = 3701, 7300, 0.5 do walk_at(t) end
        eq(walks, 2 * LilyWorld.TRIES, 'a map load: TRIES walks again')
        w.L.seek() -- SB's equip of her costume (closet/equip/page.lua's drop).
        for t = 7301, 10900, 0.5 do walk_at(t) end
        eq(walks, 3 * LilyWorld.TRIES, "SB's equip: TRIES walks again")
        w.worn = 'l.other'
        for t = 10901, 14500, 0.5 do walk_at(t) end
        eq(walks, 4 * LilyWorld.TRIES, 'a new choice: TRIES walks again')
    end),
    -- Measured in game (lily world 0.3 KB a pass idle): with her look, palette and options unchanged, the frames
    -- inside READ s read nothing (no full name, no mesh, no material count) and allocate next to nothing; a palette
    -- change still paints at the next frame.
    an_unchanged_world_lily_reads_nothing_between_reads = done(function()
        local w = world({worn = 'l.suit', palette = 'primary=on:1,0,0'})
        w.L.tick() w.L.tick()
        local reads = 0
        for _, k in ipairs({'GetFullName', 'GetNumMaterials'}) do
            local f = w.lily.body[k] or w.lily[k]
            w.lily.body[k] = function(...) reads = reads + 1; return f(...) end
            local g = w.lily[k]
            if g then w.lily[k] = function(...) reads = reads + 1; return g(...) end end
        end
        local paints = #w.paints
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 5 do w.now = w.now + 0.01; w.L.tick() end
        local kb = (collectgarbage('count') - before) / 5
        collectgarbage('restart')
        eq(reads, 0, 'no engine read inside READ s') eq(#w.paints, paints, 'no paint call')
        ok(kb < 0.05, ('%.3f KB a tick'):format(kb))
        w.palette = 'primary=on:0,1,0'
        w.now = w.now + 0.01 w.L.tick()
        ok(#w.paints > paints, 'a palette change paints at once')
    end),
    -- Measured in game (lily, adam and drone world 0.3 KB a pass each): with no world comrade found, the frames
    -- between walks take the kept palette words (colour.wanted), never a rebuilt string (colour.words).
    no_world_comrade_allocates_nothing_between_walks = done(function()
        local built = 0
        local w
        w = world({worn = 'l.suit', palette = 'primary=on:1,0,0 secondary=on:0,1,0',
            words = function() built = built + 1; return ('%s'):format(w.palette) .. '' end,
            wanted = function() return w.palette end})
        w.chars = {w.eve, w.npc}
        w.L.tick()
        built = 0
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 50 do w.now = w.now + 0.01; w.L.tick() end
        local kb = (collectgarbage('count') - before) / 50
        collectgarbage('restart')
        eq(built, 0, 'no palette words rebuilt between walks')
        ok(kb < 0.02, ('%.3f KB a tick'):format(kb))
    end),
    -- Its full name is read once a NAMED s while its address holds; a new object at its address is dropped then.
    a_found_lily_reads_her_name_once_a_named_window = done(function()
        local w = world({worn = 'l.suit', palette = 'primary=on:1,0,0'})
        local LilyWorld = require('closet.comrade_world')
        w.L.tick() w.L.tick()
        local names = 0
        local g = w.lily.GetFullName
        w.lily.GetFullName = function(...) names = names + 1; return g(...) end
        for _ = 1, 20 do w.now = w.now + LilyWorld.READ; w.L.tick() end
        ok(names <= math.ceil(20 * LilyWorld.READ / LilyWorld.NAMED) + 1, names .. ' name reads in 2 s')
    end),
    stop_gives_sbs_lily_back = done(function()
        local w = world({worn = 'l.suit'})
        w.L.tick() w.L.tick() -- Her wear, then her paint.
        w.L.stop()
        eq(path(w.lily.body), LILY_OWN, "SB's costume back")
        local c = colours(w)
        same(c[#c].parts, {}, 'her palette given back')
    end),
    -- Measured in game (Adam's recolour reached only the studio): Adam has no GetEquip call in the exe. The costume SB shows
    -- on the studio's Adam_Mesh_Body (learn) finds the world Adam, kept in his file for a new session.
    adam_is_found_by_the_costume_seen_on_the_studio = done(function()
        local file = {}
        local store = {save = function(l) file.line = l; return true end, load = function() return file.line end,
            clear = function() file.line = nil end}
        local w = world({kind = 'adam', worn = 'a.suit', palette = 'primary=on:0,1,1', store = store})
        local walks = 0
        local chars = w.chars
        w.chars = setmetatable({}, {__index = function(_, i) if i == 1 then walks = walks + 1 end return chars[i] end})
        w.L.tick()
        eq(walks, 0, 'no costume learnt: no walk') eq(path(w.adam.body), ADAM_OWN)
        eq(count(w, 'adam: no world Adam: no Adam costume seen on the studio yet'), 1)
        w.L.learn(ADAM_OWN)
        eq(file.line, '/Game/Art/Character/NPC/CH_NPC_Adam_01/CH_NPC_Adam_01_Body', 'kept in his file')
        eq(count(w, 'adam: costume /Game/Art/Character/NPC/CH_NPC_Adam_01/CH_NPC_Adam_01_Body seen on the studio'), 1)
        w.L.learn(ADAM_OWN)
        eq(count(w, 'adam: costume '), 1, 'a costume once')
        w.now = w.now + 5
        w.L.tick()
        eq(walks, 1, 'learnt: walked at once')
        eq(path(w.adam.body), ASUIT, 'his closet outfit on the world Adam')
        eq(path(w.lily.body), LILY_OWN, 'Lily untouched') eq(path(w.eve.body), EVE_SUIT, 'EVE never dressed')
        eq(count(w, 'adam: world Adam Class ' .. LEVEL .. 'Adam, body Class ' .. LEVEL .. 'Adam.Body'), 1)
        eq(count(w, 'adam: world a.suit on Class ' .. LEVEL .. 'Adam.Body'), 1)
        w.L.tick() -- His paint at the pass after his wear.
        local c = colours(w)
        eq(c[#c].parts[1].c, w.adam.body, 'his own palette paints him')
    end),
    adams_palette_alone_paints_his_world_costume_after_a_new_session = done(function()
        local store = {save = function() return true end, clear = function() end,
            load = function() return '/Game/Art/Character/NPC/CH_NPC_Adam_09/X /Game/Art/Character/NPC/CH_NPC_Adam_01/CH_NPC_Adam_01_Body' end}
        local w = world({kind = 'adam', palette = 'primary=on:0,1,1', store = store})
        w.L.tick()
        eq(path(w.adam.body), ADAM_OWN, 'his costume kept')
        local c = colours(w)
        ok(#c > 0, 'painted') eq(c[#c].parts[1].c, w.adam.body, 'his costume painted, from the kept file')
    end),
    -- A world comrade's dress is its own character's (Dress.plan's character): an EVE pack fit is refused on him.
    a_world_comrade_refuses_an_eve_pack_fit = done(function()
        local w = world({kind = 'adam', worn = 'v.suit'})
        w.L.learn(ADAM_OWN)
        w.L.tick() w.L.tick()
        eq(path(w.adam.body), ADAM_OWN, "EVE's fit refused on Adam")
        ok(count(w, 'v.suit is for EVE') > 0, 'the refusal is said')
        w.worn = 'a.suit'
        w.L.tick() w.L.tick()
        eq(path(w.adam.body), ASUIT, 'his own fit worn')
    end),
    the_player_is_never_adam = done(function()
        local w = world({kind = 'adam', worn = 'a.suit'})
        w.eve.body.SkeletalMesh = w.assets[ADAM_OWN]
        w.chars = {w.eve, w.npc}
        w.L.learn(ADAM_OWN)
        w.L.tick()
        eq(path(w.eve.body), ADAM_OWN, 'EVE never dressed')
        eq(count(w, 'adam: no world Adam: no SBCharacter wears /Game/Art/Character/NPC/CH_NPC_Adam_01/CH_NPC_Adam_01_Body'), 1)
    end),
    -- Any SB costume seen on his studio body finds him: a hovered SB row's preview does not hide the worn one.
    any_learnt_adam_costume_finds_him = done(function()
        local w = world({kind = 'adam', palette = 'primary=on:0,1,1'})
        w.L.learn(ADAM_OTHER) w.L.learn(ADAM_OWN)
        w.L.tick()
        local c = colours(w)
        ok(#c > 0 and c[#c].parts[1].c == w.adam.body, 'found by his second costume')
    end),
    lily_never_learns = done(function()
        local w = world({worn = 'l.suit'})
        w.L.learn(ADAM_OWN)
        eq(count(w, 'costume'), 0, 'Lily is found by SB\'s call only')
    end),
    -- Measured in game ('lily world 72.0, adam world 25.0' in one pass): a walk reads
    -- ComradeWorld.BUDGET s of candidates a pass (at least one). It goes on at the next passes.
    a_walk_goes_on_over_passes = done(function()
        local w = world({worn = 'l.suit'})
        local CW = require('closet.comrade_world')
        local budget = CW.BUDGET
        CW.BUDGET = 0 -- One candidate a pass.
        local good, why = pcall(function()
            w.L.tick()
            eq(count(w, 'lily: world Lily'), 0, 'the NPC read in the first pass (EVE is no candidate)')
            w.L.tick()
            eq(count(w, 'lily: world Lily'), 1, 'Lily read in the next pass')
            w.L.tick()
            eq(path(w.lily.body), LSUIT, 'her choice on her body')
            ok(count(w, 'lily: a world walk took') == 1 and count(w, 'in steps of 0.0 ms a pass') == 1,
                table.concat(w.log, '\n'))
        end)
        CW.BUDGET = budget
        ok(good, why)
    end),
    -- Measured in game ('lily: a world walk took 17.0 ms' on the title): no walk outside a world (o.world, the
    -- wiring's M.hud_shown); in a world it walks at once.
    no_walk_outside_a_world = done(function()
        local in_world = false
        local w = world({worn = 'l.suit', world = function() return in_world end})
        local walks = 0
        local chars = w.chars
        w.chars = setmetatable({}, {__index = function(_, i) if i == 1 then walks = walks + 1 end return chars[i] end})
        for _ = 1, 5 do w.now = w.now + 5 w.L.tick() end
        eq(walks, 0, 'no walk at the title') eq(path(w.lily.body), LILY_OWN)
        in_world = true
        w.L.tick() w.L.tick()
        eq(walks, 1, 'walked once in the world') eq(path(w.lily.body), LSUIT)
    end),
    -- One comrade's walk a pass (ComradeWorld.turns over the closet pass); the others wait for their
    -- own pass. Outside a pass every kind may walk.
    one_comrade_walks_a_pass = done(function()
        local CW = require('closet.comrade_world')
        local n = 1
        local turn = CW.turns(function() return n end)
        ok(turn('lily'), 'the first kind of the pass') ok(turn('lily'), 'that kind again in it')
        ok(not turn('adam'), 'another kind waits')
        n = 2
        ok(turn('adam'), 'a new pass: the first to ask') ok(not turn('lily'))
        local outside = CW.turns(function() return nil end)
        ok(outside('lily') and outside('adam'), 'outside a pass: always')
        local w = world({worn = 'l.suit', turn = function() return false end})
        w.L.tick() w.now = w.now + 5 w.L.tick()
        eq(path(w.lily.body), LILY_OWN, 'not her turn: no walk')
        eq(count(w, 'lily: no world'), 0, 'nothing said')
    end),
    -- The comrades searching in one closet pass share one walk of every SBCharacter.
    one_walk_a_pass_is_shared = done(function()
        local CW = require('closet.comrade_world')
        local U = require('core.unreal')
        local walks, n = 0, 1
        local actors_of = U.actors_of
        U.actors_of = function() walks = walks + 1 return {} end
        local good, why = pcall(function()
            local chars = CW.characters(function() return n end)
            chars() chars()
            eq(walks, 1, 'one walk in a pass')
            n = 2 chars()
            eq(walks, 2, 'a new pass walks again')
            local outside = CW.characters(function() return nil end)
            outside() outside()
            eq(walks, 4, 'outside a pass each call walks')
        end)
        U.actors_of = actors_of
        ok(good, why)
    end),
})
