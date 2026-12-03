-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop closet thumbs (closet/thumbs.lua) on a fake game: the cache folder and file names, the capture queue (every
-- installed fit's pieces and full, cached ones skipped unless redo, a changed stamp captured again), one capture a
-- frame after the textures' wait, the sections shown per picture, the rig's settings, the rig removed on each end path
-- (done, coop off, a map change, a Lua reload), the refusals and the waits, a run from the menu's row that waits for
-- its close, a missing mesh, a folder the export did not make, the framing, the AActor link entries the header cites.
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
FName = function(s) return s end
local Player = require('core.player')
local Fits = require('closet.fits')
local Thumbs = require('closet.thumbs')
local frame_warm = Thumbs.frame_warm -- The real one: game() puts a fake in its place.

local MAID, KUNOICHI = 'AiK_CH27_14595', 'AiK_CH46_xSH_14462'
local CAPTURE, SKINNED = '/Script/Engine.SceneCapture2D', '/Script/Engine.SkeletalMeshComponent'
local RENDER = '/Script/Engine.Default__KismetRenderingLibrary'
local RIG = '/Game/Maps/A.A:PersistentLevel.SceneCapture2D_7'

local function obj(t)
    t.IsValid = t.IsValid or function(self) return self.valid ~= false end
    t.type = function() return 'UObject' end
    return t
end
-- A fake game: EVE, her world, the capture actor, its rig mesh, the rendering library, the files and the link file.
-- r.calls lists the engine calls in order ({name, ...}); r.files the files there; r.stamps what was written.
local function game(opt)
    opt = opt or {}
    local r = {calls = {}, log = {}, files = {}, stamps = {}, dirs = {}, t = 0, world = true, installed = {}}
    local function call(...) r.calls[#r.calls + 1] = {...} end
    r.meshes = {[Fits.get(MAID).Mesh] = {path = Fits.get(MAID).Mesh, count = 48},
        [Fits.get(KUNOICHI).Mesh] = {path = Fits.get(KUNOICHI).Mesh, count = 44}}
    -- Bones of the rig mesh in its reference pose (cm, world): hands 160 cm apart, the head 150 cm up.
    r.bones = {['Bip001-Head'] = {X = 0, Y = 0, Z = 5150}, ['Bip001-Neck'] = {X = 0, Y = 0, Z = 5140},
        ['Bip001-Pelvis'] = {X = 0, Y = 0, Z = 5095}, ['Bip001-L-Hand'] = {X = 0, Y = -80, Z = 5130},
        ['Bip001-R-Hand'] = {X = 0, Y = 80, Z = 5130}, ['Bip001-L-Thigh'] = {X = 0, Y = -10, Z = 5090},
        ['Bip001-R-Thigh'] = {X = 0, Y = 10, Z = 5090}, ['Bip001-L-Foot'] = {X = 0, Y = -12, Z = 5008},
        ['Bip001-R-Foot'] = {X = 0, Y = 12, Z = 5008}}
    local mesh = obj({sections = {}})
    function mesh:SetCollisionEnabled(n) call('collision', n) end
    function mesh:SetSkeletalMesh(m, re) call('mesh', m.path, re); r.count = m.count end
    function mesh:SetForcedLOD(n) call('lod', n) end
    function mesh:PrestreamTextures(s, p, c) call('prestream', s, p, c) end
    function mesh:GetNumMaterials() return r.count end
    function mesh:GetNumLODs() return 2 end
    function mesh:ShowAllMaterialSections(lod) mesh.sections[lod] = {} end
    function mesh:ShowMaterialSection(i, s, show, lod)
        assert(s == -1, 'no LODMaterialMap remap')
        if not show then mesh.sections[lod][i] = true end
    end
    function mesh:GetSocketLocation(name) return assert(r.bones[name], name) end
    function mesh:K2_SetWorldLocationAndRotation(at, rot) call('place mesh', at, rot) end
    local capture = obj({PostProcessSettings = {}})
    function capture:ShowOnlyComponent(c) call('show only', c) end
    -- The engine clears bCameraCutThisFrame after each capture (FUN_14331adf0 at 0x14331b651).
    function capture:CaptureScene()
        call('capture', capture.bCameraCutThisFrame == true)
        capture.bCameraCutThisFrame = false
    end
    function capture:K2_SetWorldLocationAndRotation(at, rot, sweep, _, teleport)
        call('place capture', at, rot, sweep, teleport)
        capture.at, capture.rot = at, rot
    end
    function capture:K2_GetComponentLocation() return capture.at end
    function capture:K2_GetComponentRotation() return capture.rot end
    local actor = obj({CaptureComponent2D = capture})
    function actor:AddComponentByClass(cls, manual, _, deferred)
        call('add', cls.path, manual, deferred)
        return mesh
    end
    function actor:K2_SetActorLocationAndRotation(at, rot, sweep, _, teleport)
        call('place', at, rot, sweep, teleport)
    end
    function actor:K2_DestroyActor() call('destroy'); actor.valid = false end
    function actor:GetFullName() return 'SceneCapture2D ' .. RIG end
    function actor:IsA(cls) return cls.path == CAPTURE end
    local world = obj({})
    function world:SpawnActor(cls, at, rot) call('spawn', cls.path, at, rot); return actor end
    local render = obj({path = RENDER})
    function render:CreateRenderTarget2D(w, x, y, f, clear, mips)
        assert(w == world, 'the world as context')
        call('rt', x, y, f, clear, mips)
        r.rt = obj({})
        return r.rt
    end
    -- Writes the PNG unless opt.no_dirs and its folder was not made.
    function render:ExportRenderTarget(w, rt, dir, name)
        assert(w == world and rt == r.rt, 'the world and the rig\'s render target')
        call('export', dir, name)
        if not opt.no_dirs or r.dirs[dir] then r.files[dir .. '\\' .. name] = true end
    end
    function render:ReleaseRenderTarget2D(rt) call('release', rt) end
    function render:ReadRenderTargetPixel(w, rt, x, y) call('pixel', x, y); return {R = 9, G = 8, B = 7, A = 255} end
    local classes = {[CAPTURE] = obj({path = CAPTURE}), [SKINNED] = obj({path = SKINNED}), [RENDER] = render}
    -- SB's GetDisplayGamma (B31): r.gamma, or a raise when r.gamma is 'fail'.
    classes['/Script/SB.Default__SBBlueprintLibrary'] = obj({GetDisplayGamma = function()
        if r.gamma == 'fail' then error('no viewport', 0) end
        return r.gamma
    end})
    -- The viewport 1920 by 1080 pixels (half the SCREEN units) for spot.
    classes['/Script/UMG.Default__WidgetLayoutLibrary'] =
        obj({GetViewportSize = function() return {X = 1920, Y = 1080} end})
    local body = obj({})
    function body:K2_GetComponentLocation() return {X = 100, Y = 200, Z = 0} end
    function body:K2_GetComponentRotation() return {Pitch = 0, Yaw = -90, Roll = 0} end
    r.eve = obj({Mesh = body})
    function r.eve:GetWorld() return world end
    function r.eve:K2_GetActorRotation() return {Pitch = 0, Yaw = 0, Roll = 0} end
    function r.eve:IsBattle() return r.battle == true end
    function r.eve:IsAttachedToLevelSequenceWithoutPlayable() return r.cutscene == true end
    Player.engaged = function() return r.near == true end
    r.objects = {}
    StaticFindObject = function(p) return r.objects[p] end
    r.mesh, r.capture, r.actor, r.world = mesh, capture, actor, world
    -- The canvas warm-up draw (B35) kept in r.warmed, out of r.calls: the real one is tested on frame_fake.
    r.warmed = {}
    Thumbs.frame_warm = function(w) r.warmed[#r.warmed + 1] = w; return true end
    r.thumbs = Thumbs.new({log = function(m) r.log[#r.log + 1] = m end, folder = 'M', fits = Fits,
        installed = function(id) return r.installed[id] ~= false end,
        store = {save = function(p) r.saved = p end, load = function() return r.saved end,
            clear = function() r.saved = nil end},
        fs = {exists = function(p) return r.files[p] == true end, read = function(p) return r.stamps[p] end,
            write = function(p, s) r.stamps[p] = s; return true end,
            mkdir = function(d) r.dirs[d] = true; call('mkdir', d) end,
            rmdir = function(d) r.removed_dirs = r.removed_dirs or {}; r.removed_dirs[#r.removed_dirs + 1] = d end},
        her = function() r.her_n = (r.her_n or 0) + 1; return r.eve end, find = function(p) return classes[p] end,
        controller = function() return r.pc end,
        usable = function(p)
            local m = r.meshes[p]
            if not m then return nil, p .. ' not found' end
            return m
        end,
        clock = function() return r.t end, world = function() return r.world end,
        room = function() return r.room ~= false end,
        paused = function() return r.paused == true end, menu_open = function() return r.menu == true end,
        status = function() return r.status end})
    return r
end
-- The calls named name since index from (1 when nil).
local function named(r, name, from)
    local out = {}
    for i = from or 1, #r.calls do if r.calls[i][1] == name then out[#out + 1] = r.calls[i] end end
    return out
end
-- Ticks until the run ends (at most n), 0.1 s apart; the exports of each tick.
local function drain(r, n)
    local per = {}
    for _ = 1, n or 400 do
        if not r.thumbs.running() then break end
        local before = #named(r, 'export')
        r.t = r.t + 0.1
        r.thumbs.tick()
        per[#per + 1] = #named(r, 'export') - before
    end
    return per
end
local function logged(r, needle)
    for _, line in ipairs(r.log) do if line:find(needle, 1, true) then return true end end
    return false
end
-- Every file of a fit there, with its stamp.
local function cache(r, id)
    for _, p in ipairs(Thumbs.pictures(Fits.get(id))) do r.files[Thumbs.file('M', id, p.slot)] = true end
    r.stamps[Thumbs.folder('M', id) .. '\\stamp.txt'] = Thumbs.stamp(Fits.get(id))
end

-- Make preview's two frame halves (perf round 16) faked: fn(world, tex, dir, name, crop) answers the export; draws
-- lists each draw {world, tex, crop}. Returns the function that puts the real ones back.
local function fake_frame(fn, draws)
    local draw, export = Thumbs.frame_draw, Thumbs.frame_export
    local held
    Thumbs.frame_draw = function(world, tex, crop)
        held = {world, tex, crop}
        if draws then draws[#draws + 1] = held end
        return true
    end
    Thumbs.frame_export = function(dir, name)
        local h = held
        held = nil
        return fn(h[1], h[2], dir, name, h[3])
    end
    return function() Thumbs.frame_draw, Thumbs.frame_export = draw, export end
end
local frame_fake -- Defined after the checks.
local tests = {
    -- A pack suit of the catalogue (closet/fits.lua's Fits.use) gets its full picture, worn whole: every section but
    -- its HiddenMats and its toggles off by default, counted by GetNumMaterials on the rig mesh.
    pack_suits_are_captured_whole = function()
        local PM = '/Game/P/V1.V1'
        Fits.use({['p.suit'] = {UniqueFitID = 'p.suit', DisplayName = 'P', Slot = 'FullOutfit',
            File = '~mods\\P\\p.dekcns.json', Variants = {{Mesh = PM, HiddenMats = {1}}},
            UserConfigs = {MaterialToggles = {{MaterialIndex = 3, Value = false}}}}})
        local good, why = pcall(function()
            local r = game()
            r.meshes[PM] = {path = PM, count = 5}
            local seen = {}
            local capture = r.capture.CaptureScene
            r.capture.CaptureScene = function(self)
                if r.count == 5 then
                    local hidden = {}
                    for i in pairs(r.mesh.sections[0]) do hidden[#hidden + 1] = i end
                    table.sort(hidden)
                    seen[#seen + 1] = hidden
                end
                return capture(self)
            end
            ok(r.thumbs.run(false))
            drain(r, 1000)
            same(seen, {{1, 3}}, 'one picture, slots 1 and 3 hidden')
            ok(r.files[Thumbs.file('M', 'p.suit', Thumbs.FULL)], 'its full.png')
            eq(r.stamps[Thumbs.folder('M', 'p.suit') .. '\\stamp.txt'], Thumbs.stamp(Fits.get('p.suit')), 'stamp')
            ok(Thumbs.stamp(Fits.get('p.suit')):find('|1,3', 1, true), 'the stamp holds what it hides')
            ok(logged(r, 'p.suit 1/1'), 'logged')
        end)
        Fits.use(nil)
        ok(good, why)
    end,

    folder_and_file_names = function()
        eq(Thumbs.key(MAID), MAID, 'a plain id is its own folder')
        eq(Thumbs.folder('M', MAID), 'M\\closet-thumbs\\' .. MAID, 'the folder')
        eq(Thumbs.file('M', MAID, 'Gloves'), 'M\\closet-thumbs\\' .. MAID .. '\\Gloves.png', 'a piece')
        eq(Thumbs.file('M', MAID, Thumbs.FULL), 'M\\closet-thumbs\\' .. MAID .. '\\full.png', 'the whole outfit')
        -- An id with characters a folder name may not hold: those turned into _, then 8 hex digits of its hash, so
        -- two ids that turn alike keep two folders.
        local a, b = Thumbs.key("Racer's High Edit"), Thumbs.key('Racer_s High Edit')
        ok(a:match("^Racer_s_High_Edit%-%x%x%x%x%x%x%x%x$"), a)
        ok(b:match('^Racer_s_High_Edit%-%x%x%x%x%x%x%x%x$'), b)
        ok(a ~= b, 'two folders')
        eq(Thumbs.key("Racer's High Edit"), a, 'the same id, the same folder')
    end,

    pictures_of_a_fit = function()
        -- One picture a piece, then full: the outfit as its pack shows it (the pieces not off and the skin).
        local fit = Fits.get(MAID)
        local list = Thumbs.pictures(fit)
        eq(#list, #fit.Pieces + 1, 'a picture a piece and full')
        eq(list[#list].slot, Thumbs.FULL, 'full last')
        local gloves
        for _, p in ipairs(list) do if p.slot == 'Gloves' then gloves = p end end
        same(gloves.show, {[17] = true, [24] = true, [25] = true}, 'a piece shows its own materials only')
        eq(gloves.region, 'hands', 'gloves are framed on the hands')
        local full = list[#list].show
        ok(full[14], 'full shows the skin')
        ok(full[15] and full[46], 'full shows the pieces not off')
        ok(not full[42] and not full[10], 'full leaves the pieces off by default hidden')
        ok(not full[1], 'full leaves the unknown slots hidden')
        eq(list[#list].region, 'full', 'full is framed whole')
    end,

    the_stamp_follows_the_mesh_and_the_pieces = function()
        local fit = Fits.get(MAID)
        local stamp = Thumbs.stamp(fit)
        ok(stamp:find(fit.Mesh, 1, true), 'the mesh path in the stamp')
        local moved = {Mesh = '/Game/Other.Other', Skin = fit.Skin, Pieces = fit.Pieces}
        ok(Thumbs.stamp(moved) ~= stamp, 'another mesh, another stamp')
        local fewer = {Mesh = fit.Mesh, Skin = fit.Skin, Pieces = {table.unpack(fit.Pieces, 2)}}
        ok(Thumbs.stamp(fewer) ~= stamp, 'other pieces, another stamp')
    end,

    -- A hair is worn on her head: no picture of it in a run (even a fit list that holds it), nor a full.png by snap;
    -- snap with its slot saves <slot>.png (the Preview picture on a head row, Schizo, 27 Nov 2026).
    every_head_slot_is_a_head_fit = function()
        for _, slot in ipairs({'Hair', 'Ponytail', 'Face', 'Glasses', 'Mask', 'Headwear', 'EarringL'}) do
            ok(Thumbs.head({Slot = slot}), slot)
        end
        ok(not Thumbs.head({Slot = 'FullOutfit'}) and not Thumbs.head({}) and not Thumbs.head(nil), 'not a suit')
    end,
    head_fits_get_no_pictures = function()
        Fits.use({['h.hair'] = {UniqueFitID = 'h.hair', DisplayName = 'H', Slot = 'Hair',
            File = '~mods\\H\\h.dekcns.json', Variants = {{Mesh = '/Game/H.H', HiddenMats = {}}},
            UserConfigs = {MaterialToggles = {}}}})
        local good, why = pcall(function()
            local r = game()
            local own = r.thumbs -- The rig's: its fakes can take a picture.
            local every = setmetatable({all = function()
                local out = Fits.all()
                out['h.hair'] = Fits.get('h.hair')
                return out
            end}, {__index = Fits})
            r.thumbs = Thumbs.new({log = function() end, folder = 'M', fits = every, installed = function() return true end,
                her = function() return r.eve end, paused = function() return false end,
                menu_open = function() return false end, world = function() return r.world end})
            local ok1, line = r.thumbs.run(false)
            ok(ok1 and line:find('24 picture', 1, true), 'the same 24 pictures: ' .. tostring(line))
            r.thumbs.stop()
            ok1, line = r.thumbs.run(false, 'h.hair')
            ok(not ok1 and line:find('head piece', 1, true), 'run of a hair refused: ' .. tostring(line))
            ok1, line = r.thumbs.snap('h.hair', {at = {X = 0, Y = 0, Z = 0}, look = {X = 1, Y = 0, Z = 0}, tanv = 0.4})
            ok(not ok1 and line:find('head piece', 1, true), 'snap of a hair refused: ' .. tostring(line))
            ok1, line = own.snap('h.hair', {at = {X = 0, Y = 0, Z = 0}, look = {X = 1, Y = 0, Z = 0}, tanv = 0.4},
                'Hair')
            ok(ok1, 'snap of a hair with its slot: ' .. tostring(line))
            same(named(r, 'export')[#named(r, 'export')], {'export', Thumbs.folder('M', 'h.hair'), 'Hair.png'},
                'saved as Hair.png')
        end)
        Fits.use(nil)
        ok(good, why)
    end,

    -- The game's own suits (closet/suits.lua, about 90): the bulk run skips them (their icon is their picture; a run
    -- of each would load ~131 meshes), a run of one still makes its pictures.
    stock_suits_are_left_out_of_the_bulk_run = function()
        Fits.use({['SB.BS_1'] = {UniqueFitID = 'SB.BS_1', DisplayName = 'S', Slot = 'FullOutfit', Origin = 'original',
            Variants = {{Mesh = '/Game/S/S1.S1', Materials = {}}}, UserConfigs = {MaterialToggles = {}}}})
        local good, why = pcall(function()
            local r = game()
            r.meshes['/Game/S/S1.S1'] = {path = '/Game/S/S1.S1', count = 4}
            local asked = {}
            local installed = r.installed
            r.installed = setmetatable({}, {__index = function(_, id) asked[id] = true return installed[id] end})
            local ok1, line = r.thumbs.run(false)
            ok(ok1 and line:find('24 picture', 1, true), 'the hand fits 24 only: ' .. tostring(line))
            ok(not asked['SB.BS_1'], 'its mesh not checked in the bulk run')
            r.thumbs.stop()
            ok1, line = r.thumbs.run(false, 'SB.BS_1')
            ok(ok1 and line:find('of 1 outfit', 1, true), 'a run of the one suit: ' .. tostring(line))
            r.thumbs.stop()
        end)
        Fits.use(nil)
        ok(good, why)
    end,

    the_queue_takes_every_installed_fit_and_skips_cached_ones = function()
        local r = game()
        local good, line = r.thumbs.run(false)
        ok(good, line)
        ok(line:find('24 picture', 1, true), line)
        r.thumbs.stop()
        -- A fit not installed: none of its pictures.
        r = game()
        r.installed[KUNOICHI] = false
        good, line = r.thumbs.run(false)
        ok(line:find('12 picture', 1, true), line)
        r.thumbs.stop()
        -- Ocean Maid cached under its stamp: Kunoichi Shadow's only; redo takes both again.
        r = game()
        cache(r, MAID)
        good, line = r.thumbs.run(false)
        ok(line:find('12 picture', 1, true), line)
        r.thumbs.stop()
        good, line = r.thumbs.run(true)
        ok(line:find('24 picture', 1, true), 'redo: ' .. line)
        r.thumbs.stop()
        -- One file gone: that one alone; a changed stamp (the pack's mesh changed): the whole fit again.
        r.files[Thumbs.file('M', MAID, 'Gloves')] = nil
        good, line = r.thumbs.run(false, MAID)
        ok(line:find('1 picture', 1, true), line)
        r.thumbs.stop()
        r.files[Thumbs.file('M', MAID, 'Gloves')] = true
        r.stamps[Thumbs.folder('M', MAID) .. '\\stamp.txt'] = 'v1|/Game/Old.Old|'
        good, line = r.thumbs.run(false, MAID)
        ok(line:find('12 picture', 1, true), line)
        r.thumbs.stop()
        -- Everything cached: nothing to run.
        cache(r, MAID)
        cache(r, KUNOICHI)
        good, line = r.thumbs.run(false)
        ok(good and not r.thumbs.running(), line)
        ok(line:find('redo', 1, true), 'it names redo: ' .. line)
        -- An unknown fit: refused.
        good, line = r.thumbs.run(false, 'nope')
        ok(not good and line:find('nope', 1, true), tostring(line))
    end,

    the_rig_and_one_capture_a_frame = function()
        local r = game()
        ok(r.thumbs.run(false, MAID))
        eq(#r.calls, 0, 'nothing before the first tick')
        r.thumbs.tick()
        -- The rig: a SceneCapture2D 50 m above EVE, a 256x256 RTF_RGBA8 target, LDR colour, the show-only list.
        local spawn = named(r, 'spawn')[1]
        eq(spawn[2], CAPTURE, 'a SceneCapture2D')
        same(spawn[3], {X = 100, Y = 200, Z = 5000}, '50 m above EVE')
        same(named(r, 'rt')[1], {'rt', 256, 256, 2, {R = 0, G = 0, B = 0, A = 1}, false}, 'the render target')
        local c = r.capture
        ok(c.TextureTarget == r.rt, 'the target')
        eq(c.bCaptureEveryFrame, false, 'no capture every frame')
        eq(c.bCaptureOnMovement, false, 'no capture on movement')
        eq(c.CaptureSource, 2, 'SCS_FinalColorLDR')
        eq(c.PrimitiveRenderMode, 2, 'PRM_UseShowOnlyList')
        eq(c.FOVAngle, Thumbs.FOV, 'the FOV')
        same(named(r, 'add')[1], {'add', SKINNED, true, false}, 'a skeletal mesh, manual attachment')
        same(named(r, 'collision')[1], {'collision', 0}, 'no collision')
        eq(r.mesh.bForceMipStreaming, true, 'full mips')
        same(named(r, 'place mesh')[1], {'place mesh', {X = 100, Y = 200, Z = 5000}, {Pitch = 0, Yaw = -90, Roll = 0}},
            'the mesh where her body is, 50 m up, turned as hers')
        ok(named(r, 'show only')[1][2] == r.mesh, 'the capture shows the mesh only')
        eq(r.saved, RIG, 'the rig\'s path in the link file')
        -- The outfit's mesh: LOD 0 forced, its textures streamed; no capture before WAIT s.
        r.t = 0.1
        r.thumbs.tick()
        same(named(r, 'mesh')[1], {'mesh', Fits.get(MAID).Mesh, true}, 'Ocean Maid\'s mesh')
        same(named(r, 'lod')[1], {'lod', 1}, 'LOD 0 forced')
        same(named(r, 'prestream')[1], {'prestream', 2, true, 0}, 'textures streamed')
        for _ = 1, 5 do r.t = r.t + 0.1; r.thumbs.tick() end
        eq(#named(r, 'capture'), 0, 'no capture before the wait')
        -- Then one export a tick at most, every picture once, into the fit's folder.
        local per = drain(r)
        for i, n in ipairs(per) do ok(n <= 1, 'tick ' .. i .. ': ' .. n .. ' exports') end
        local exports = named(r, 'export')
        eq(#exports, 12, 'every picture of Ocean Maid')
        eq(exports[1][2], 'M\\closet-thumbs\\' .. MAID, 'the folder')
        eq(exports[1][3], Fits.get(MAID).Pieces[1].Slot .. '.png', 'the first piece')
        eq(exports[12][3], 'full.png', 'full last')
        eq(#named(r, 'capture'), 12, 'one capture a picture')
        -- Each capture after its place: in front of EVE, right of her, a little above, looking back.
        local place = named(r, 'place')[1]
        ok(place[2].X > 0 and place[2].Y > 0, 'in front, on her right')
        eq(place[3].Pitch, -Thumbs.VIEW[2], 'looking a little down')
        eq(place[4], false, 'no sweep')
        -- The stamp once every file is there; the rig removed, its target released, the link file cleared.
        eq(r.stamps[Thumbs.folder('M', MAID) .. '\\stamp.txt'], Thumbs.stamp(Fits.get(MAID)), 'the stamp')
        eq(#named(r, 'destroy'), 1, 'the rig removed')
        same(named(r, 'release')[1], {'release', r.rt}, 'the target released')
        eq(r.saved, nil, 'the link file cleared')
        ok(logged(r, MAID .. ' 12/12'), 'the fit\'s count in the log')
        ok(logged(r, '12 made, 0 failed'), 'the summary')
    end,

    each_picture_shows_its_sections_only = function()
        local r = game()
        ok(r.thumbs.run(false, MAID))
        -- Before each capture: the sections of that picture shown on every LOD, all others hidden.
        local seen = {}
        local capture = r.capture.CaptureScene
        r.capture.CaptureScene = function(self)
            local hidden = {}
            for lod = 0, 1 do
                hidden[lod] = {}
                for i in pairs(r.mesh.sections[lod]) do hidden[lod][i] = true end
            end
            seen[#seen + 1] = hidden
            return capture(self)
        end
        drain(r)
        local list = Thumbs.pictures(Fits.get(MAID))
        eq(#seen, #list, 'a capture a picture')
        for k, p in ipairs(list) do
            for lod = 0, 1 do
                for i = 0, 47 do
                    eq(seen[k][lod][i] == true, not p.show[i], p.slot .. ' LOD ' .. lod .. ' slot ' .. i)
                end
            end
        end
    end,

    a_failed_picture_keeps_the_stamp_off = function()
        local r = game()
        ok(r.thumbs.run(false, MAID))
        local real = r.files
        r.files = setmetatable({}, {__newindex = function(t, k, v)
            if not k:find('Gloves', 1, true) then rawset(t, k, v) end
        end})
        drain(r)
        eq(r.stamps[Thumbs.folder('M', MAID) .. '\\stamp.txt'], nil, 'no stamp: the next run captures it again')
        ok(logged(r, MAID .. ' 11/12'), 'the count says one is missing')
        ok(logged(r, '11 made, 1 failed'), 'the summary')
        r.files = real
    end,

    a_missing_mesh_is_skipped = function()
        local r = game()
        r.meshes[Fits.get(KUNOICHI).Mesh] = nil
        r.installed[KUNOICHI] = true
        ok(r.thumbs.run(false))
        drain(r)
        eq(#named(r, 'export'), 12, 'Ocean Maid\'s pictures only')
        ok(logged(r, KUNOICHI .. ' skipped'), 'said')
        ok(logged(r, '12 made, 12 failed'), 'the summary')
    end,

    a_folder_the_export_did_not_make_is_made = function()
        local r = game({no_dirs = true})
        ok(r.thumbs.run(false, MAID))
        drain(r)
        local dir = 'M\\closet-thumbs\\' .. MAID
        same(named(r, 'mkdir'), {{'mkdir', dir}}, 'the folder made once')
        eq(#named(r, 'export'), 13, 'the first picture exported again')
        ok(logged(r, '12 made, 0 failed'), 'every picture made')
    end,

    the_rig_goes_on_each_end_path = function()
        -- coop off (stop).
        local r = game()
        ok(r.thumbs.run(false))
        r.thumbs.tick()
        r.thumbs.stop()
        eq(#named(r, 'destroy'), 1, 'stop: removed')
        eq(#named(r, 'release'), 1, 'stop: released')
        eq(r.saved, nil, 'stop: the link file cleared')
        eq(r.thumbs.running(), false, 'stop: not running')
        r.thumbs.stop()
        eq(#named(r, 'destroy'), 1, 'a second stop: nothing')
        -- A map change: the rig gone with its world.
        r = game()
        ok(r.thumbs.run(false))
        r.thumbs.tick()
        r.actor.valid = false
        r.t = 0.1
        r.thumbs.tick()
        eq(r.thumbs.running(), false, 'map: stopped')
        eq(#named(r, 'destroy'), 0, 'map: nothing to destroy')
        eq(#named(r, 'release'), 0, 'map: its target left to its world, never released through a stale pointer')
        ok(logged(r, 'left to its world'), 'map: the target said')
        eq(r.saved, nil, 'map: the link file cleared')
        ok(logged(r, 'map'), 'map: said')
        -- A Lua reload: the next load's first tick removes the rig the link file names, a SceneCapture2D only.
        r = game()
        local left = obj({})
        function left:IsA(cls) return cls.path == CAPTURE end
        function left:K2_DestroyActor() left.gone = true end
        r.objects['/Game/Old.Old:PersistentLevel.SceneCapture2D_3'] = left
        r.saved = '/Game/Old.Old:PersistentLevel.SceneCapture2D_3'
        r.thumbs.tick()
        eq(left.gone, true, 'reload: the earlier rig removed')
        eq(r.saved, nil, 'reload: the link file cleared')
        local other = obj({})
        function other:IsA() return false end
        function other:K2_DestroyActor() other.gone = true end
        r = game()
        r.objects['/Game/Old.Old:PersistentLevel.Thing_3'] = other
        r.saved = '/Game/Old.Old:PersistentLevel.Thing_3'
        r.thumbs.tick()
        eq(other.gone, nil, 'reload: never another object')
        -- An engine call that raises during a run: the run ends with its rig removed, said once.
        r = game()
        ok(r.thumbs.run(false))
        r.thumbs.tick()
        r.eve.IsBattle = function() error('gone', 0) end
        r.t = 1.5
        r.thumbs.tick()
        eq(r.thumbs.running(), false, 'raise: stopped')
        eq(#named(r, 'destroy'), 1, 'raise: removed')
        ok(logged(r, 'stopped: gone'), 'raise: said')
        -- A sweep that raises: said. The run's first step still comes.
        r = game()
        r.saved = '/Game/Old.Old:PersistentLevel.SceneCapture2D_3'
        StaticFindObject = function() error('no objects yet', 0) end
        ok(r.thumbs.run(false))
        r.thumbs.tick()
        ok(logged(r, 'the sweep failed: no objects yet'), 'sweep raise: said')
        eq(#named(r, 'spawn'), 1, 'sweep raise: the rig spawned in the same tick')
    end,

    refusals_and_waits = function()
        local r = game()
        r.battle = true
        local good, line = r.thumbs.run(false)
        ok(not good and line:find('combat', 1, true), tostring(line))
        r.battle, r.near = false, true
        good, line = r.thumbs.run(false)
        ok(not good and line:find('combat', 1, true), 'an enemy near: ' .. tostring(line))
        r.near, r.menu = false, true
        good, line = r.thumbs.run(false)
        ok(not good and line:find('menu', 1, true), tostring(line))
        r.menu, r.cutscene = false, true
        good, line = r.thumbs.run(false)
        ok(not good and line:find('cutscene', 1, true), tostring(line))
        r.cutscene, r.paused = false, true
        good, line = r.thumbs.run(false)
        ok(not good, tostring(line))
        r.paused = false
        good, line = r.thumbs.run(false)
        ok(good, line)
        good, line = r.thumbs.run(false)
        ok(not good and line:find('already', 1, true), tostring(line))
        eq(#named(r, 'spawn'), 0, 'no rig from a refusal')
        -- During a run, combat or the menu makes it wait (looked at once a second), then it goes on.
        r.thumbs.tick()
        r.battle = true
        for _ = 1, 40 do r.t = r.t + 0.1; r.thumbs.tick() end
        local calls = #r.calls
        for _ = 1, 20 do r.t = r.t + 0.1; r.thumbs.tick() end
        eq(#r.calls, calls, 'nothing while in combat')
        eq(r.thumbs.running(), true, 'still running')
        r.battle = false
        drain(r)
        eq(#named(r, 'export'), 24, 'every picture after the fight')
    end,

    a_run_from_the_menu_waits_for_its_close = function()
        -- The closet menu's row (closet/ui/menu.lua) starts a run while the menu is open: it waits for the close.
        -- The console's run is still refused while the menu is open; every other refusal still holds for the row.
        local r = game()
        r.menu = true
        local good, line = r.thumbs.run(false)
        ok(not good and line:find('menu', 1, true), 'the console: ' .. tostring(line))
        r.battle = true
        good, line = r.thumbs.run(false, nil, true)
        ok(not good and line:find('combat', 1, true), 'the row in combat: ' .. tostring(line))
        r.battle = false
        good, line = r.thumbs.run(false, nil, true)
        ok(good and r.thumbs.running(), tostring(line))
        for _ = 1, 30 do r.t = r.t + 0.1; r.thumbs.tick() end
        eq(#r.calls, 0, 'nothing while the menu is open')
        r.menu = false
        drain(r)
        eq(#named(r, 'export'), 24, 'every picture after the close')
    end,

    -- snap(fit, shot) takes the outfit's picture as the closet camera shows it: a SceneCapture2D at the camera's place
    -- looking at its look point, the whole scene (no show-only list), a SNAP_W x SNAP_H target (EVE's part of the
    -- screen), its FOV from the screen's vertical half-angle; exported as full.png, then the capture and the target go.
    snap_takes_the_camera_view_as_full_png = function()
        local function near(got, want, tol, what)
            ok(math.abs(got - want) <= tol, what .. ': ' .. got .. ' vs ' .. want)
        end
        local r = game()
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.4}
        local good, line = r.thumbs.snap(MAID, shot)
        ok(good, tostring(line))
        local spawn = named(r, 'spawn')[1]
        eq(spawn[2], CAPTURE, 'a SceneCapture2D') same(spawn[3], shot.at, 'at the camera')
        near(spawn[4].Yaw, 180, 1e-6, 'facing the look point') near(spawn[4].Pitch, 0, 1e-6, 'level')
        same(named(r, 'rt')[1], {'rt', Thumbs.SNAP_W, Thumbs.SNAP_H, 2, {R = 0, G = 0, B = 0, A = 1}, false},
            'EVE\'s part of the screen')
        local c = r.capture
        eq(c.CaptureSource, 2, 'SCS_FinalColorLDR') eq(c.PrimitiveRenderMode, nil, 'the whole scene')
        near(c.FOVAngle, 2 * math.deg(math.atan(0.4 * Thumbs.SNAP_W / Thumbs.SNAP_H)), 1e-6, 'the screen\'s height')
        eq(#named(r, 'capture'), 1, 'one capture')
        same(named(r, 'export')[1], {'export', 'M\\closet-thumbs\\' .. MAID, 'full.png'}, 'full.png in its folder')
        eq(#named(r, 'release'), 1, 'the target released') eq(#named(r, 'destroy'), 1, 'the capture gone')
        good, line = r.thumbs.snap('no.such.fit', shot)
        ok(not good and line:find('no.such.fit', 1, true), tostring(line))
        good, line = r.thumbs.snap(MAID, nil)
        ok(not good and line:find('camera', 1, true), 'no camera: ' .. tostring(line))
    end,

    -- B30: the guide square as UV of the full view (SCREEN units over the screen's size).
    crop_is_the_box_over_the_screen = function()
        same(Thumbs.crop({x = 1520, y = 0, s = 2160}), {x = 1520 / 3840, y = 0, w = 2160 / 3840, h = 1})
        same(Thumbs.crop({x = 100, y = 50, s = 10}, {w = 200, h = 100}), {x = 0.5, y = 0.5, w = 0.05, h = 0.1})
    end,
    -- B19: spot(mesh, region) projects the middle of region's bones on the studio's Mesh_Body (Thumbs.span) as make's
    -- crop does: the head's middle and half span from Bip001-Head and Bip001-Neck, the body's from Bip001-Head and
    -- Bip001-L-Foot, in SCREEN units; nil and why with no controller or a point that does not project.
    spot_projects_her_head_or_body = function()
        local function near(got, want, what) ok(math.abs(got - want) <= 1e-6, what .. ': ' .. got .. ' vs ' .. want) end
        local r = game()
        local bones = {['Bip001-Head'] = {X = 0, Y = 0, Z = 160}, ['Bip001-Neck'] = {X = 0, Y = 0, Z = 150},
            ['Bip001-L-Foot'] = {X = 0, Y = 0, Z = 0}}
        local mesh = {}
        function mesh:GetSocketLocation(n) return bones[n] end
        local none, why = r.thumbs.spot(mesh, 'head')
        eq(none, nil) eq(why, 'no player controller')
        r.pc = {}
        function r.pc:ProjectWorldLocationToScreen(p, out, rel)
            assert(rel == false)
            local dx, dy, dz = p.X - 300, p.Y, p.Z - 100 -- The camera at 300 0 100 looking along -X.
            out.X, out.Y = (2976 - 3000 * dy / -dx) / 2, (1080 - 3000 * dz / -dx) / 2
            return true
        end
        -- Head: middle 155 + lift 10 = 165 cm, span 28 (min) * 1.2: 16.8 cm up to its top.
        local h = r.thumbs.spot(mesh, 'head')
        near(h.x, 2976, 'head x') near(h.y, 430, 'head y') near(h.half, 168, 'head half')
        -- Body: middle 80 + lift 5 = 85 cm, span 170 (min) * 1.2: 102 cm up to its top.
        local b = r.thumbs.spot(mesh, 'full')
        near(b.x, 2976, 'body x') near(b.y, 1230, 'body y') near(b.half, 1020, 'body half')
        ok(b.y > h.y and b.half > h.half, 'the body lower and larger than the head')
        function r.pc:ProjectWorldLocationToScreen() return false end
        none, why = r.thumbs.spot(mesh, 'head')
        eq(none, nil) ok(why:find('project', 1, true), why)
        none, why = r.thumbs.spot({}, 'head')
        eq(none, nil) ok(why ~= nil, 'a mesh with no bones: why')
    end,
    -- make(fit, shot, box, done), B30 (game check of 43ebf5e7: every picture aimed higher than the guide): the studio
    -- camera's whole view captured (its place, its own rotation set on the capture component after the spawn, its
    -- FieldOfView), then the box cropped from it by UV into the fit's square icon; the capture and its target go; the
    -- read back logged. B35 (game check of f629afd4: Take picture stalled the game 904 to 2357 ms): one capture into
    -- a view only as big as the square needs; the square is drawn MAKE_WAIT ticks later and written at the tick after
    -- (perf round 16, run34: draw and export in one tick of 18-23 ms), done(true, file) at the tick after its export
    -- (review of 7b2611da: the answer's icon import and reicons 2 ms over the export); no pixel read and no last.png
    -- (coop closet debug off); the press's time logged with its draw, its export, last.png and the mark apart.
    make_crops_the_box_from_the_full_view = function()
        local r = game({no_dirs = true})
        local framed, draws = {}, {}
        local restore = fake_frame(function(world, tex, dir, name, crop)
            framed[#framed + 1] = {tex, dir, name, crop}
            return dir .. '\\' .. name
        end, draws)
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9,
            rot = {Pitch = -3, Yaw = 180, Roll = 0}}
        local box = {x = 1520, y = 0, s = 2160}
        local answers = {}
        local good, why = r.thumbs.make(MAID, shot, box, function(...) answers[#answers + 1] = {...} end)
        ok(good, tostring(why))
        same(named(r, 'spawn')[1][4], {Pitch = 0, Yaw = 0, Roll = 0}, 'spawned unturned')
        same(named(r, 'place capture')[1], {'place capture', shot.at, shot.rot, false, true}, "the camera's rotation")
        same(named(r, 'rt')[1], {'rt', 736, 414, 2, {R = 0, G = 0, B = 0, A = 1}, false}, 'the view the square needs')
        eq(r.capture.FOVAngle, 29.9, 'its FieldOfView')
        same(named(r, 'capture'), {{'capture', true}}, 'one capture, a camera cut (B31)')
        eq(#framed, 0, 'not framed on the press') eq(#answers, 0, 'no answer yet')
        for i = 1, Thumbs.MAKE_WAIT - 1 do r.thumbs.tick() end
        eq(#draws, 0, 'not drawn before MAKE_WAIT ticks') eq(#named(r, 'release'), 0, 'the target kept meanwhile')
        r.thumbs.tick()
        eq(#draws, 1, 'drawn at MAKE_WAIT ticks') eq(#framed, 0, 'perf round 16: not written in the tick of its draw')
        eq(#answers, 0, 'no answer yet') eq(#named(r, 'release'), 0, 'the capture kept until its export')
        r.thumbs.tick()
        eq(#draws, 1, 'perf round 16: no draw in the tick of its export')
        eq(#named(r, 'export'), 0, 'no last.png') eq(#named(r, 'mkdir'), 0) eq(#named(r, 'pixel'), 0, 'no pixel read')
        eq(#framed, 1, 'framed once') eq(framed[1][1], r.rt, 'from the full view')
        same(framed[1][4], Thumbs.crop(box), 'the guide square cropped by UV')
        eq(framed[1][2], Thumbs.framed_folder('M')) eq(framed[1][3], Thumbs.key(MAID) .. '.png')
        eq(#answers, 0, 'review of 7b2611da: no answer in the tick of its export')
        eq(r.stamps[Thumbs.made_file('M', MAID)], 'make', 'marked as a Make preview picture (B17)')
        eq(#named(r, 'release'), 1, 'the target released') eq(#named(r, 'destroy'), 1, 'the capture gone')
        ok(r.log[#r.log - 1]:find('preview view: capture at 300.0 0.0 100.0, pitch -3.0 yaw 180.0 roll 0.0, FOVAngle '
            .. '29.9; asked 300.0 0.0 100.0, pitch -3.0 yaw 180.0 roll 0.0, fov 29.9; controller camera ? fov ?', 1,
            true), r.log[#r.log - 1])
        ok(r.log[#r.log - 2]:find('uv 0.396 0.000 0.562 1.000 of a 736x414 view; took 0 ms on the game thread (press '
            .. '0, draw 0, export 0, last.png 0, mark 0, 4 ticks apart); make-view\\last.png off (coop closet debug on '
            .. 'writes it)', 1, true),
            r.log[#r.log - 2])
        ok(r.log[#r.log]:find('preview look: 1 capture, camera cut true, warm-up none; no camera; capture weight nil',
            1, true), r.log[#r.log])
        ok(r.log[#r.log]:find('curve none (override nil); volumes not read (coop closet debug on reads them)', 1, true),
            r.log[#r.log])
        r.thumbs.tick()
        eq(#framed, 1, 'no export in the tick of its answer')
        same(answers, {{true, Thumbs.framed_file('M', MAID)}}, 'answered with the file at the tick after its export')
        ok(r.log[#r.log]:find('closet thumbs: ' .. MAID .. ' preview answered at the tick after its export in 0 ms '
            .. '(review of 7b2611da)', 1, true), r.log[#r.log])
        r.thumbs.tick() eq(#answers, 1, 'answered once')
        -- No rotation in the shot: the camera's front (Thumbs.aim); no fov: the tanv view's width.
        r.actor.valid = true
        restore()
        restore = fake_frame(function(world, tex, dir, name) return dir .. '/' .. name end)
        local manager = {}
        function manager:GetCameraLocation() return {X = 301, Y = 0, Z = 100} end
        function manager:GetFOVAngle() return 50 end
        r.pc = {PlayerCameraManager = manager}
        good = r.thumbs.make(MAID, {at = shot.at, look = shot.look, tanv = 0.15}, box)
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        restore()
        ok(good, 'made')
        same(named(r, 'place capture')[2][3], Thumbs.aim(shot.at, shot.look, 1, 1), 'its front')
        ok(math.abs(r.capture.FOVAngle - 2 * math.deg(math.atan(0.15 * 16 / 9))) < 1e-9, 'tanv wide')
        ok(r.log[#r.log - 1]:find('controller camera 301.0 0.0 100.0 fov 50.0', 1, true), r.log[#r.log - 1])
        local bad
        bad, why = r.thumbs.make(MAID, nil, box)
        ok(not bad and why:find('camera', 1, true), tostring(why))
    end,
    -- B35: the view is 16:9 in steps of 16 by 9, VIEW_SS capture pixels a pixel of the drawn square across the crop,
    -- at most VIEW_W x VIEW_H.
    view_size_fits_the_square = function()
        same({Thumbs.view_size(Thumbs.crop({x = 0, y = 0, s = 2160}))}, {736, 414}, 'the full height')
        local w = Thumbs.view_size(Thumbs.crop({x = 0, y = 0, s = 1000}))
        ok(w * 1000 / 3840 >= Thumbs.SIZE * Thumbs.INSET * Thumbs.VIEW_SS, 'the crop holds VIEW_SS pixels a pixel')
        same({Thumbs.view_size(Thumbs.crop({x = 0, y = 0, s = 300}))}, {Thumbs.VIEW_W, Thumbs.VIEW_H}, 'at most')
    end,
    -- B35: last.png only while coop closet debug is on (closet/debug.lua), its folder made when the export did not
    -- make it; a second Make preview waits for the first's export; coop off drops a capture not yet written; a
    -- capture gone before its draw (a map change) answers false.
    -- Perf round 16: coop off between the square's draw and its export lets the held square go (Thumbs.frame_drop); a
    -- canvas warm-up due while a square is held waits for the tick after its export.
    make_lets_a_held_square_go_at_coop_off = function()
        local r = game()
        local drop, held = Thumbs.frame_drop, Thumbs.framing_held
        local dropped, holding = 0, false
        Thumbs.frame_drop = function() dropped = dropped + 1; holding = false end
        Thumbs.framing_held = function() return holding end
        local restore = fake_frame(function(world, tex, dir, name) return dir .. '\\' .. name end)
        local good, why = pcall(function()
            local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9}
            r.thumbs.tick()
            eq(#r.warmed, 1, 'warmed at the first tick')
            ok(r.thumbs.make(MAID, shot, {x = 1520, y = 0, s = 2160}))
            r.thumbs.stop()
            eq(dropped, 0, 'nothing drawn: nothing to drop')
            r.actor.valid = true
            ok(r.thumbs.make(MAID, shot, {x = 1520, y = 0, s = 2160}))
            for _ = 1, Thumbs.MAKE_WAIT do r.thumbs.tick() end
            holding = true
            r.thumbs.stop()
            eq(dropped, 1, 'the drawn square dropped')
            -- A new load (our HUD hidden then shown) while a square is held: no warm-up until it is free.
            holding = true
            r.world = false
            r.thumbs.tick()
            r.world = true
            r.thumbs.tick()
            eq(#r.warmed, 1, 'no warm-up while held')
            holding = false
            r.thumbs.tick()
            eq(#r.warmed, 2, 'the warm-up once free')
            -- Review of 7b2611da: coop off between the square's export and its answer drops the answer.
            r.actor.valid = true
            local answers = {}
            ok(r.thumbs.make(MAID, shot, {x = 1520, y = 0, s = 2160}, function(...) answers[#answers + 1] = {...} end))
            for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
            r.thumbs.stop()
            r.thumbs.tick()
            eq(#answers, 0, 'no answer after coop off')
            ok(logged(r, 'closet thumbs: ' .. MAID .. ' preview written, its answer dropped at coop off'), r.log[#r.log])
        end)
        restore()
        Thumbs.frame_drop, Thumbs.framing_held = drop, held
        if not good then error(why, 0) end
    end,
    -- Run35c review: Make preview never acts on a capture that went with its world. A pointer another object took
    -- (IsValid passes, its full name differs) is not drawn from; a capture gone between the draw and the export lets
    -- the held square go unwritten; a warm capture gone is neither released nor destroyed (its world took both).
    make_never_touches_a_capture_that_went = function()
        local r = game()
        local framed, draws = {}, {}
        local restore = fake_frame(function(_, _, dir, name) framed[#framed + 1] = name; return dir .. '\\' .. name end,
            draws)
        local drop = Thumbs.frame_drop
        local dropped = 0
        local good, why = pcall(function()
            local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9}
            local box = {x = 1520, y = 0, s = 2160}
            local answers = {}
            local function done(...) answers[#answers + 1] = {...} end
            ok(r.thumbs.make(MAID, shot, box, done))
            local full = r.actor.GetFullName
            r.actor.GetFullName = function() return 'Texture2D /Game/Other.Other' end
            for _ = 1, Thumbs.MAKE_WAIT do r.thumbs.tick() end
            eq(#draws, 0, 'never drawn from a stale capture')
            eq(#named(r, 'release'), 0, 'no release through a stale pointer') eq(#named(r, 'destroy'), 0, 'no destroy')
            eq(answers[1][1], false) ok(answers[1][2]:find('went before its draw', 1, true), tostring(answers[1][2]))
            r.actor.GetFullName = full
            Thumbs.frame_drop = function() dropped = dropped + 1 end
            ok(r.thumbs.make(MAID, shot, box, done))
            for _ = 1, Thumbs.MAKE_WAIT do r.thumbs.tick() end
            eq(#draws, 1, 'drawn')
            r.actor.valid = false
            r.thumbs.tick()
            eq(#framed, 0, 'not written') eq(dropped, 1, 'the held square let go')
            eq(answers[2][1], false) ok(answers[2][2]:find('went before its export', 1, true), tostring(answers[2][2]))
            eq(#named(r, 'release'), 0) eq(#named(r, 'destroy'), 0)
            r.actor.valid = true
            ok(r.thumbs.warm(shot))
            r.actor.valid = false
            r.thumbs.cool()
            eq(#named(r, 'release'), 0, 'cool: nothing released') eq(#named(r, 'destroy'), 0, 'cool: nothing destroyed')
        end)
        restore()
        Thumbs.frame_drop = drop
        if not good then error(why, 0) end
    end,
    -- Round 16 review: the 'preview made' line's export is frame_export's own figure (its fifth value), not the
    -- third part's whole time.
    make_logs_the_export_alone = function()
        local r = game()
        local restore = fake_frame(function(_, _, dir, name)
            r.t = r.t + 0.020
            return dir .. '\\' .. name, nil, 0.020, 'parts', 0.015
        end)
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9}
        ok(r.thumbs.make(MAID, shot, {x = 1520, y = 0, s = 2160}))
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        restore()
        ok(logged(r, 'took 20 ms on the game thread (press 0, draw 0, export 15, last.png 0, mark 0, 4 ticks apart)'),
            r.log[#r.log - 2])
    end,
    make_keeps_last_png_behind_the_debug_switch = function()
        local Debug = require('closet.debug')
        local r = game({no_dirs = true})
        local restore = fake_frame(function(world, tex, dir, name) return dir .. '\\' .. name end)
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9}
        local box = {x = 1520, y = 0, s = 2160}
        Debug.on = true
        ok(r.thumbs.make(MAID, shot, box))
        local busy, why = r.thumbs.make(MAID, shot, box)
        ok(not busy and why:find('being made', 1, true), tostring(why))
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        Debug.on = false
        local view = 'M\\closet-thumbs\\make-view'
        same(named(r, 'mkdir')[1], {'mkdir', view}, 'the view folder made when the export did not make it')
        eq(#named(r, 'export'), 2, 'exported again') ok(r.files[view .. '\\last.png'], 'last.png')
        ok(r.log[#r.log - 2]:find('last.png written (coop closet debug on)', 1, true), r.log[#r.log - 2])
        r.actor.valid = true
        ok(r.thumbs.make(MAID, shot, box))
        r.thumbs.stop()
        eq(#named(r, 'destroy'), 2, 'coop off: the capture gone') eq(#named(r, 'release'), 2, 'its target released')
        ok(logged(r, 'preview stopped before its export'))
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        eq(#named(r, 'export'), 2, 'nothing written after coop off')
        r.actor.valid = true
        local answers = {}
        ok(r.thumbs.make(MAID, shot, box, function(...) answers[#answers + 1] = {...} end))
        r.actor.valid = false
        for _ = 1, Thumbs.MAKE_WAIT do r.thumbs.tick() end
        restore()
        eq(answers[1][1], false) ok(answers[1][2]:find('went before its draw', 1, true), tostring(answers[1][2]))
    end,
    -- B35, review of e62c7514 (the framing's warm draw made a 33 ms tick): the canvas warms in the first tick after our
    -- HUD shows again (a save load, a map change) that has EVE, once a load. While the HUD is hidden nothing is asked.
    -- A warm-up that raises is said once, never tried again in that world.
    the_canvas_warms_in_the_first_ticks_after_a_load = function()
        local r = game()
        local world, eve = r.world, r.eve
        r.eve = nil
        r.thumbs.tick()
        eq(#r.warmed, 0, 'no EVE yet: no warm-up')
        r.eve = eve
        r.thumbs.tick()
        same(r.warmed, {world}, 'her world warmed at the next tick')
        for _ = 1, 5 do r.thumbs.tick() end
        eq(#r.warmed, 1, 'once a load')
        r.world = false
        r.thumbs.tick()
        r.world = world
        r.thumbs.tick()
        eq(#r.warmed, 2, 'again after the next load')
        -- A load with no EVE, then the HUD hidden again: her() is not asked while hidden.
        r.world, r.eve = false, nil
        r.thumbs.tick()
        r.world = world
        r.thumbs.tick()
        r.world = false
        local asked = r.her_n
        for _ = 1, 5 do r.thumbs.tick() end
        eq(r.her_n, asked, 'no her() while our HUD is hidden')
        r.world, r.eve = world, eve
        r.thumbs.tick()
        eq(#r.warmed, 3, 'the load warmed once EVE is there')
        -- A raise: said once, not tried again until the next load.
        Thumbs.frame_warm = function() error('boom', 0) end
        r.world = false
        r.thumbs.tick()
        r.world = world
        for _ = 1, 3 do r.thumbs.tick() end
        local said = 0
        for _, m in ipairs(r.log) do if m:find('canvas warm-up failed: boom', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line')
    end,
    -- Perf round 15 (run34: the warm-up's 30 ms in the pass of the stock probe's 43 ms): the canvas warm-up waits for
    -- a pass whose parts before it left room, Thumbs.ROOM_WAIT passes at most; one line says the passes it waited.
    the_canvas_warm_up_waits_for_a_pass_with_room = function()
        local r = game()
        r.room = false
        for _ = 1, 3 do r.thumbs.tick() end
        eq(#r.warmed, 0, 'a busy pass: no warm-up')
        r.room = true
        r.thumbs.tick()
        same(r.warmed, {r.world}, 'the first pass with room')
        ok(logged(r, 'closet thumbs: canvas warm-up in a pass of its own after 3 busy pass(es) (perf round 15)'),
            r.log[#r.log])
        -- Busy for good: the warm-up after ROOM_WAIT passes all the same (once a world, B35).
        local world = r.world
        r.world, r.room = false, false
        r.thumbs.tick()
        r.world = world
        for _ = 1, Thumbs.ROOM_WAIT do r.thumbs.tick() end
        eq(#r.warmed, 1, 'waits ROOM_WAIT passes')
        r.thumbs.tick()
        eq(#r.warmed, 2, 'then warms')
    end,
    -- B31, review of b4b0ceb5: the exposure curve counts only from a view state's 5th render (header). warm(shot)
    -- captures a small view at once (no camera cut), then each WARM_GAP ticks until WARM_N; make takes that capture
    -- (no new spawn) into a target the square needs, placed at the camera as it is then, its small target released.
    make_takes_the_warm_capture = function()
        local r = game()
        local framed = {}
        local restore = fake_frame(function(world, tex, dir, name) framed[#framed + 1] = tex; return dir .. '\\' .. name end)
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9,
            rot = {Pitch = -3, Yaw = 180, Roll = 0}}
        r.thumbs.tick()
        same(r.warmed, {r.world}, 'B35: the canvas warmed by the world\'s first tick, before the framing')
        local good, why = r.thumbs.warm(shot)
        ok(good, tostring(why))
        local small = r.rt
        same(named(r, 'rt')[1], {'rt', Thumbs.WARM_W, Thumbs.WARM_H, 2, {R = 0, G = 0, B = 0, A = 1}, false}, 'small')
        same(named(r, 'capture'), {{'capture', false}}, 'captured at once, no camera cut')
        eq(r.capture.bAlwaysPersistRenderingState, true, 'its view state kept')
        ok(logged(r, 'preview warm-up: capture 1 of 5 took 0 ms on the game thread'), r.log[#r.log])
        for _ = 1, Thumbs.WARM_GAP - 1 do r.thumbs.tick() end
        eq(#named(r, 'capture'), 1, 'not before WARM_GAP ticks')
        r.thumbs.tick() eq(#named(r, 'capture'), 2, 'the second after WARM_GAP ticks')
        for _ = 1, Thumbs.WARM_GAP * Thumbs.WARM_N do r.thumbs.tick() end
        eq(#named(r, 'capture'), Thumbs.WARM_N, 'WARM_N in all')
        eq(#r.warmed, 1, 'B35, review of e62c7514: the framing draws no canvas (it made a 33 ms tick)')
        ok(logged(r, 'preview warm-up: 5 captures, the slowest 0 ms'))
        r.t = 0.25
        local moved = {at = {X = 310, Y = 0, Z = 100}, look = shot.look, tanv = 0.15, fov = 20,
            rot = {Pitch = -5, Yaw = 180, Roll = 0}}
        local box = {x = 1520, y = 0, s = 2160}
        good, why = r.thumbs.make(MAID, moved, box)
        ok(good, tostring(why))
        eq(#named(r, 'spawn'), 1, 'no new capture')
        same(named(r, 'rt')[2], {'rt', 736, 414, 2, {R = 0, G = 0, B = 0, A = 1}, false}, 'the view the square needs')
        same(named(r, 'release'), {{'release', small}}, 'the small target released')
        same(named(r, 'place capture')[2], {'place capture', moved.at, moved.rot, false, true}, 'the camera now')
        eq(r.capture.FOVAngle, 20, 'its FOV now')
        same(named(r, 'capture')[Thumbs.WARM_N + 1], {'capture', true}, 'the picture: the next capture, a camera cut')
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        restore()
        eq(framed[1], r.rt, 'framed from the big target') eq(#named(r, 'destroy'), 1, 'the capture gone after')
        eq(#named(r, 'capture'), Thumbs.WARM_N + 1, 'no warm-up capture after the picture')
        ok(logged(r, 'preview look: 1 capture, camera cut true, warm-up 5 of 5 captures, the last 250 ms before'),
            r.log[#r.log])
        -- The framing left without a picture (cool), coop off (stop): the warm capture and its target gone.
        r.actor.valid = true
        ok(r.thumbs.warm(shot)) r.thumbs.cool()
        eq(#named(r, 'destroy'), 2, 'cool: gone') eq(named(r, 'release')[#named(r, 'release')][2], r.rt)
        ok(logged(r, 'preview warm-up dropped after 1 capture(s)'))
        r.actor.valid = true
        ok(r.thumbs.warm(shot)) r.thumbs.stop() eq(#named(r, 'destroy'), 3, 'stop: gone')
        -- Its capture gone with its world: the warm-up stops; make spawns a new capture.
        r.actor.valid = true
        ok(r.thumbs.warm(shot))
        r.actor.valid = false
        for _ = 1, Thumbs.WARM_GAP do r.thumbs.tick() end
        ok(logged(r, 'preview warm-up stopped after 1 capture(s): its capture went'))
        r.actor.valid = true
        local spawns = #named(r, 'spawn')
        ok(r.thumbs.make(MAID, shot, box)) eq(#named(r, 'spawn'), spawns + 1, 'a new capture')
        local busy
        busy, why = r.thumbs.warm(shot)
        ok(not busy and why:find('being made', 1, true), tostring(why))
    end,
    -- B31, review of b4b0ceb5: the look line names each exposure curve (the capture's, the camera's); while coop closet
    -- debug is on, the world's PostProcessVolumes with a curve too.
    the_look_line_names_the_exposure_curves = function()
        local Debug = require('closet.debug')
        local curve = obj({GetFullName = function() return 'CurveFloat /Game/Curves/Bias.Bias' end})
        local q = {bOverride_AutoExposureBiasCurve = true, AutoExposureBiasCurve = curve}
        local line = Thumbs.look_like(obj({PostProcessSettings = q}), nil)
        ok(line:find('curve CurveFloat /Game/Curves/Bias.Bias (override true)', 1, true), line)
        eq(Thumbs.volumes(), 'volumes not read (coop closet debug on reads them)', 'off: no object walk')
        local asked
        FindAllOf = function(name)
            asked = name
            return {obj({Settings = q, bEnabled = true, bUnbound = true, BlendWeight = 1, Priority = 0}),
                obj({Settings = {bOverride_AutoExposureBiasCurve = false}, bEnabled = true, bUnbound = false})}
        end
        Debug.on = true
        line = Thumbs.volumes()
        Debug.on = false
        FindAllOf = nil
        eq(asked, 'PostProcessVolume')
        eq(line, '2 volume(s), 1 with a curve: CurveFloat /Game/Curves/Bias.Bias (override true), enabled true, '
            .. 'unbound true, weight 1, priority 0')
    end,
    -- B31 (game check of 43ebf5e7: full-body pictures much darker than the screen): the capture takes the studio
    -- camera's PostProcessSettings, field by field (a struct field that does not take its value whole: its fields one
    -- by one) and its blend weight; its rendering state kept.
    make_gives_the_capture_the_cameras_look = function()
        local function struct(t, names)
            function t:ForEachProperty(fn) for _, n in ipairs(names) do fn({GetFName = function() return n end}) end end
            return t
        end
        local r = game()
        local store = {Film = {Slope = 0}}
        r.capture.PostProcessSettings = setmetatable({}, {__index = store, __newindex = function(_, k, v)
            if k == 'Film' then error('a struct takes a table', 0) end
            store[k] = v
        end})
        local cam = {PostProcessBlendWeight = 1, PostProcessSettings = struct({bOverride_AutoExposureBias = true,
            AutoExposureBias = 1.5, AutoExposureMethod = 1, Film = struct({Slope = 0.88}, {'Slope'})},
            {'bOverride_AutoExposureBias', 'AutoExposureBias', 'AutoExposureMethod', 'Film'})}
        local restore = fake_frame(function(world, tex, dir, name) return dir .. '/' .. name end)
        local good, why = r.thumbs.make(MAID, {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15,
            fov = 29.9, cam = cam}, {x = 1520, y = 0, s = 2160})
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        restore()
        ok(good, tostring(why))
        eq(store.AutoExposureBias, 1.5) eq(store.bOverride_AutoExposureBias, true) eq(store.AutoExposureMethod, 1)
        eq(store.Film.Slope, 0.88, 'a struct field copied one level down')
        eq(r.capture.PostProcessBlendWeight, 1, 'its weight')
        eq(r.capture.bAlwaysPersistRenderingState, true, 'its rendering state kept')
        eq(store.AutoExposureSpeedUp, nil, 'no speed: the camera cut sets the exposure')
        same(named(r, 'capture'), {{'capture', true}}, 'one capture, a camera cut')
        ok(r.log[#r.log]:find('4 fields copied, 0 not; capture weight 1, method 1, bias 1.5', 1, true), r.log[#r.log])
        ok(r.log[#r.log]:find('camera weight 1, method 1, bias 1.5', 1, true), r.log[#r.log])
    end,
    -- B31 (game check of ffff77e3: last.png, the capture as written, as dark as the square): a target's resource gives
    -- the tonemapper its owner's TargetGamma, else 1.0 under bForceLinearGamma (header). Each capture target (the
    -- warm-up's, make's, snap's, the bulk rig's) takes the screen's display gamma from SB's GetDisplayGamma, 2.2 when
    -- it does not answer; the gamma logged when it changes.
    capture_targets_take_the_screens_display_gamma = function()
        local r = game()
        r.gamma = 2.4
        local shot = {at = {X = 300, Y = 0, Z = 100}, look = {X = 0, Y = 0, Z = 100}, tanv = 0.15, fov = 29.9}
        local restore = fake_frame(function(world, tex, dir, name) return dir .. '\\' .. name end)
        ok(r.thumbs.warm(shot))
        eq(r.rt.TargetGamma, 2.4, 'the warm-up target')
        ok(r.thumbs.make(MAID, shot, {x = 1520, y = 0, s = 2160}))
        eq(r.rt.TargetGamma, 2.4, 'make\'s target')
        for _ = 1, Thumbs.MAKE_WAIT + 1 do r.thumbs.tick() end
        restore()
        r.actor.valid = true
        ok(r.thumbs.snap(MAID, shot)) eq(r.rt.TargetGamma, 2.4, 'snap\'s target')
        local said = 0
        for _, line in ipairs(r.log) do
            if line:find('capture targets at display gamma', 1, true) then said = said + 1 end
        end
        eq(said, 1, 'said once while it holds')
        ok(logged(r, 'closet thumbs: capture targets at display gamma 2.40, the screen\'s (B31: SB\'s GetDisplayGamma)'))
        -- The bulk rig: its target at the gamma of its spawn; a failed call: 2.2, said with why.
        r.actor.valid = true
        r.gamma = 'fail'
        ok(r.thumbs.run(false, MAID))
        r.thumbs.tick()
        eq(#named(r, 'spawn'), 3, 'the rig spawned') eq(r.rt.TargetGamma, Thumbs.GAMMA, 'the rig: 2.2')
        ok(logged(r, 'capture targets at display gamma 2.20, the screen\'s (B31: SB\'s GetDisplayGamma failed: no '
            .. 'viewport)'))
        r.thumbs.stop()
        -- No answer, or one at or under GetDisplayGamma's floor: 2.2 and why.
        local g, why = Thumbs.screen_gamma(function() return {GetDisplayGamma = function() return 0 end} end)
        eq(g, Thumbs.GAMMA) eq(why, 'SB\'s GetDisplayGamma gave 0')
        g, why = Thumbs.screen_gamma(function() return {GetDisplayGamma = function() return 1.8 end} end)
        eq(g, 1.8) eq(why, nil)
    end,
    -- clear() deletes the pictures' folder (<mod folder>\closet-thumbs) with everything in it; refused while a run
    -- goes (its files would come back half made) or with no mod folder.
    clear_deletes_the_pictures_folder = function()
        local r = game()
        local good, line = r.thumbs.clear()
        ok(good, tostring(line))
        same(r.removed_dirs, {'M\\' .. Thumbs.DIR}, 'the pictures folder deleted')
        r.menu = false
        ok(r.thumbs.run(false), 'a run')
        good, line = r.thumbs.clear()
        ok(not good and line:find('running', 1, true), 'refused while running: ' .. tostring(line))
        eq(#r.removed_dirs, 1, 'nothing deleted then')
        good, line = Thumbs.new({log = function() end, fs = {rmdir = function() error('called') end}}).clear()
        ok(not good and line:find('folder', 1, true), 'no mod folder: refused, ' .. tostring(line))
    end,

    -- The header cites each AActor function by its FClassFunctionLinkInfo entry {CreateFuncPtr, Name}, 16 bytes, and
    -- that entry's constructor and FFunctionParams: never an entry's Name field or the next function's constructor.
    the_actor_functions_are_cited_by_their_link_entries = function()
        local f = assert(io.open('mod/StellarCoop/Scripts/closet/thumbs.lua', 'rb'))
        local src = f:read('a')
        f:close()
        for _, want in ipairs({'AddComponentByClass: link entry 0x1464cb810, constructor 0x1446be8d0',
            'K2_SetActorLocationAndRotation: link entry 0x1464cbcf0, constructor 0x1446bf770',
            'K2_DestroyActor: link entry 0x1464cbc40, constructor 0x1446bf560'}) do
            ok(src:find(want, 1, true), 'cited: ' .. want)
        end
        for _, wrong in ipairs({'0x1464cb818', '0x1464cbcf8', '0x1464cbc48', '0x1446be900', '0x1446bf7a0',
            '0x1446bf590'}) do
            ok(not src:find(wrong, 1, true), 'not cited: ' .. wrong)
        end
    end,

    the_framing = function()
        -- Two bones 100 cm apart: the span with its margin fills the FOV; the eye looks back at their middle from
        -- VIEW degrees right of her front and above.
        local eye, rot, d = Thumbs.frame({X = 0, Y = -50, Z = 100}, {X = 0, Y = 50, Z = 100}, {min = 0}, 0)
        local want = 100 * Thumbs.MARGIN / 2 / math.tan(math.rad(Thumbs.FOV / 2))
        ok(math.abs(d - want) < 1e-6, 'distance ' .. d .. ', want ' .. want)
        local back = math.sqrt(eye.X ^ 2 + eye.Y ^ 2 + (eye.Z - 100) ^ 2)
        ok(math.abs(back - want) < 1e-6, 'the eye at that distance from the middle')
        ok(math.abs(math.deg(math.atan(eye.Y, eye.X)) - Thumbs.VIEW[1]) < 1e-6, 'right of her front')
        ok(math.abs(rot.Yaw - (Thumbs.VIEW[1] + 180)) < 1e-6, 'looking back')
        eq(rot.Pitch, -Thumbs.VIEW[2], 'looking down')
        -- A short span takes the region's least one; lift raises the middle.
        local _, _, short = Thumbs.frame({X = 0, Y = 0, Z = 0}, {X = 0, Y = 0, Z = 10}, {min = 40}, 0)
        ok(math.abs(short - 40 * Thumbs.MARGIN / 2 / math.tan(math.rad(Thumbs.FOV / 2))) < 1e-6, 'the least span')
        local high = Thumbs.frame({X = 0, Y = 0, Z = 0}, {X = 0, Y = 0, Z = 0}, {min = 40, lift = 10}, 0)
        local low = Thumbs.frame({X = 0, Y = 0, Z = 0}, {X = 0, Y = 0, Z = 0}, {min = 40}, 0)
        ok(math.abs(high.Z - low.Z - 10) < 1e-6, 'lift')
        -- Every region names two bones.
        for _, region in ipairs({'head', 'torso', 'arms', 'hands', 'hips', 'legs', 'feet', 'full'}) do
            local b = Thumbs.REGIONS[region]
            ok(b and b[1] and b[2], region)
        end
    end,
    framed_file_is_a_square_cache_path = function()
        eq(Thumbs.FRAMED, 'framed-alpha')
        eq(Thumbs.SIZE, 256)
        eq(Thumbs.framed_file('M', 'AiK_SplitHair_Classic_6300'),
            'M\\closet-thumbs\\framed-alpha\\AiK_SplitHair_Classic_6300.png')
        eq(Thumbs.framed_originals('M'), 'M\\closet-thumbs\\framed-originals')
    end,

    -- The square cache (ensure_framed, frame_texture) on a fake rendering library. f.calls lists the engine calls,
    -- f.dirs the mkdir calls, f.logs the printed lines.
    -- A failed frame turns framing off for this Lua load: no engine call, no mkdir for any later icon (the 37.9 s
    -- freeze of the 2-argument BeginDraw error, retried for every custom icon). One log line.
    a_failed_frame_is_never_retried = function()
        local f = frame_fake(function() error('UFunction expected 5 parameters, received 2', 0) end)
        for i = 1, 5 do eq(Thumbs.ensure_framed('M', 'hair' .. i, f.tex, f.world), nil) end
        f.done()
        eq(f.count('rt'), 1, 'one render target: the first try only')
        eq(#f.dirs <= 1, true, 'no mkdir per icon')
        eq(f.said('frame failed'), 1, 'one log line')
        eq(f.said('framing off'), 1, 'the line says framing is off')
    end,
    -- UKismetRenderingLibrary::BeginDrawCanvasToRenderTarget takes 5 params [V Ghidra param array 0x1465a3210]:
    -- WorldContextObject, TextureRenderTarget and the OUT Canvas, Size, Context. UE4SS wants every one: the out ones
    -- go as tables. K2_DrawTexture's BlendMode is AlphaComposite 5 [V Ghidra FUN_144311a00, EBlendMode names]: every
    -- framed PNG of 8ed5d184 drawn Translucent had alpha 0 on every pixel (read from the files), a blank tile. The
    -- centre pixel's alpha is read back once a Lua load (ReadRenderTargetPixel). EndDraw gets the same Context table.
    -- One log line names the count and the time.
    a_frame_passes_the_out_params = function()
        local f
        f = frame_fake(function(_, w, rt, canvas, size, ctx, ...)
            eq(select('#', ...), 0)
            eq(type(canvas), 'table') eq(type(size), 'table') eq(type(ctx), 'table')
            canvas.Canvas = f.canvas
            ctx.RenderTarget = rt
            return nil
        end)
        local got = Thumbs.ensure_framed('M', 'hair1', f.tex, f.world)
        eq(got, 'M\\closet-thumbs\\framed-alpha\\hair1.png')
        eq(f.blend, 5, 'AlphaComposite')
        eq(f.said('closet thumbs: centre pixel of hair1.png R 1 G 2 B 3 A 255'), 1, 'the alpha read back once')
        Thumbs.ensure_framed('M', 'hair9', f.tex, f.world)
        eq(f.said('closet thumbs: centre pixel'), 1, 'once a Lua load')
        eq(f.ended_ctx and f.ended_ctx.RenderTarget ~= nil, true, 'EndDraw gets the filled Context')
        eq(Thumbs.ensure_framed('M', 'hair1', f.tex, f.world), got, 'a cached file: no new frame')
        eq(f.count('rt'), 1)
        f.done()
    end,
    -- The picture sits inside SB's rounded tile frame (Schizo, 1 Dec 2026): drawn at INSET of the square, centred, with a
    -- transparent pad. A render scale on the tile's Image left every custom tile blank (game check of 8498f988).
    a_frame_pads_the_picture_inside_the_square = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        ok(Thumbs.INSET > 0.5 and Thumbs.INSET < 1, 'an inset under the whole square')
        ok(Thumbs.ensure_framed('M', 'pad', f.tex, f.world), 'framed')
        f.done()
        local h = math.floor(512 * (256 / 512) * Thumbs.INSET + 0.5)
        local w = math.floor(256 * (256 / 512) * Thumbs.INSET + 0.5)
        eq(f.size.Y, h) eq(f.size.X, w)
        eq(f.at.X, math.floor((256 - w) / 2)) eq(f.at.Y, math.floor((256 - h) / 2))
        ok(f.size.Y < 256, 'a pad above and below')
    end,
    -- B30: a crop draws only that UV part (CoordinatePosition, CoordinateSize), its size from that part's pixels.
    a_crop_draws_its_uv_part = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        local view = obj({SizeX = 1920, SizeY = 1080})
        ok(Thumbs.frame_texture(f.world, view, 'M', 'crop.png', {x = 0.25, y = 0, w = 0.5625, h = 1}), 'framed')
        f.done()
        same(f.uv, {X = 0.25, Y = 0}) same(f.uvs, {X = 0.5625, Y = 1})
        local side = math.floor(256 * Thumbs.INSET + 0.5)
        eq(f.size.X, side, 'square') eq(f.size.Y, side)
    end,
    -- Game check of 77d1e14c: the first frame took 4520 ms on the salon's open frame. The frame path spawns no
    -- mkdir (the folder is made at Lua load), keeps one render target and clears it for each icon.
    the_render_target_is_kept_and_no_mkdir_runs = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        for _, id in ipairs({'a', 'b', 'c'}) do ok(Thumbs.ensure_framed('M', id, f.tex, f.world), id) end
        f.done()
        eq(f.count('rt'), 1, 'one render target for three icons')
        eq(f.count('clear'), 3, 'cleared for each icon')
        eq(f.count('release'), 0, 'kept')
        eq(#f.dirs, 0, 'no mkdir on the frame path')
    end,
    -- The first frame of a Lua load is the engine's warm-up (game check of 64432887's parent: 4520 ms for icon 1):
    -- it is logged with its parts and framing stays on. A slow frame after it is logged and turns framing off for
    -- this Lua load (its file kept).
    a_slow_first_frame_is_warm_up = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        f.step = Thumbs.SLOW + 0.01
        ok(Thumbs.ensure_framed('M', 'a', f.tex, f.world), 'the slow first frame keeps its file')
        f.step = 0
        ok(Thumbs.ensure_framed('M', 'b', f.tex, f.world), 'framing stays on after the warm-up')
        ok(Thumbs.ensure_framed('M', 'c', f.tex, f.world))
        f.done()
        eq(f.said('framing off'), 0)
        eq(f.said('warm-up'), 1, 'the first frame is said as the warm-up')
        eq(f.said('render target'), 1, 'its line names the parts')
    end,
    -- B35 (game check of ffff77e3: the first Take picture of a Lua load drew 33 ms then wrote 11 ms in one tick; review
    -- of e62c7514): frame_warm begins and ends one draw into the kept target in a world without its canvas
    -- (UWorld.CanvasForRenderingToTarget, which the first begin draw makes), nothing drawn, nothing written; the next
    -- frame reuses the target. A world with its canvas draws nothing; a new world draws again. A failed warm-up turns
    -- framing off.
    the_canvas_warms_up_once_a_world = function()
        local f
        f = frame_fake(function(_, w, rt, canvas, size, ctx, ...)
            eq(select('#', ...), 0)
            eq(type(canvas), 'table') eq(type(size), 'table') eq(type(ctx), 'table')
            canvas.Canvas = f.canvas
            ctx.RenderTarget = rt
            w.CanvasForRenderingToTarget = f.canvas -- The engine's: made by the first begin draw of a world.
        end)
        ok(frame_warm(f.world), 'warmed')
        eq(f.count('rt'), 1) eq(f.count('clear'), 1) eq(f.count('begin'), 1) eq(f.count('end'), 1)
        eq(f.count('draw'), 0, 'nothing drawn') eq(f.count('export'), 0, 'nothing written')
        eq(f.count('pixel'), 0, 'no pixel read')
        eq(f.ended_ctx and f.ended_ctx.RenderTarget ~= nil, true, 'EndDraw gets the filled Context')
        eq(f.said('canvas warm-up: the world\'s first begin draw took 0 ms'), 1)
        local again, why = frame_warm(f.world)
        eq(again, nil) eq(why, 'warm') eq(f.count('begin'), 1, 'the world has its canvas')
        ok(Thumbs.ensure_framed('M', 'a', f.tex, f.world), 'the frame after it')
        eq(f.count('rt'), 1, 'the same kept target') eq(f.count('export'), 1)
        ok(frame_warm(obj({})), 'a new world warms again')
        eq(f.count('begin'), 3) eq(f.count('rt'), 1, 'into the kept target')
        f.done()
        f = frame_fake(function() error('UFunction expected 5 parameters, received 2', 0) end)
        again, why = frame_warm(f.world)
        local off = Thumbs.framing_off()
        eq(frame_warm(f.world), nil, 'framing off: no second try') eq(f.count('begin'), 1)
        f.done()
        eq(again, nil) ok(tostring(why):find('5 parameters', 1, true), tostring(why))
        ok(off, 'a failed warm-up turns framing off')
    end,
    -- Perf round 16 (run34: Take picture's tick 18-23 ms, 'draw 9 ms, export 11 ms' in one tick): frame_draw draws the
    -- square into the kept target and writes nothing; it holds the target: a pack icon's frame waits ('later', no
    -- engine call) and the canvas warm-up says 'held'. frame_export reads the centre pixel (once a Lua load) and
    -- writes it, its time apart. frame_drop lets a held square go.
    a_frame_draws_in_one_call_and_writes_in_the_next = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        ok(Thumbs.frame_draw(f.world, f.tex, {x = 0, y = 0, w = 1, h = 1}), 'drawn')
        eq(f.count('draw'), 1) eq(f.count('export'), 0, 'nothing written by the draw')
        eq(f.count('pixel'), 0, 'its pixel read goes with the export')
        ok(Thumbs.framing_held(), 'held')
        local calls = #f.calls
        local got, why = Thumbs.ensure_framed('M', 'other', f.tex, f.world, {})
        eq(got, nil) eq(why, 'later', 'a pack icon waits for the export')
        local warmed
        warmed, why = frame_warm(obj({}))
        eq(warmed, nil) eq(why, 'held', 'no canvas warm-up into the held target')
        eq(#f.calls, calls, 'no engine call while held')
        f.step = 0.011
        local file, err, took, parts, export = Thumbs.frame_export('M', 'mai.png')
        eq(err, nil) eq(file, 'M\\mai.png')
        eq(f.count('pixel'), 1) eq(f.count('export'), 1)
        ok(math.abs(export - 0.011) < 1e-9, 'the export timed alone: ' .. tostring(export))
        ok(parts:find('export 11 ms', 1, true), parts) ok(took >= export)
        ok(not Thumbs.framing_held(), 'free after the export')
        got, why = Thumbs.frame_export('M', 'mai.png')
        eq(got, nil) eq(why, 'no square drawn')
        ok(Thumbs.ensure_framed('M', 'other', f.tex, f.world), 'a pack icon frames again')
        ok(Thumbs.frame_draw(f.world, f.tex)) Thumbs.frame_drop()
        ok(not Thumbs.framing_held(), 'dropped')
        f.done()
    end,
    a_slow_second_frame_turns_framing_off = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        ok(Thumbs.ensure_framed('M', 'a', f.tex, f.world))
        f.step = Thumbs.SLOW + 0.01
        ok(Thumbs.ensure_framed('M', 'b', f.tex, f.world), 'the slow frame keeps its file')
        local got, why = Thumbs.ensure_framed('M', 'c', f.tex, f.world)
        f.done()
        eq(got, nil) eq(why, 'off')
        eq(f.count('export'), 2, 'no engine call after it')
        eq(f.said('framing off for this Lua load'), 1)
        eq(f.said('render target'), 2, 'the warm-up line and the slow line name the parts')
    end,
    -- No image to draw: nil and 'no texture', no engine call.
    no_texture_is_said = function()
        local f = frame_fake(function() end)
        local got, why = Thumbs.ensure_framed('M', 'a', nil, f.world)
        f.done()
        eq(got, nil) eq(why, 'no texture') eq(#f.calls, 0)
    end,
    -- Game check of bdc894a2: 17 of 22 pack images 'did not load' (not in memory yet). LoadAsset loads one by its
    -- path, then it is found and framed.
    a_pack_image_not_in_memory_is_loaded = function()
        local f
        f = frame_fake(function(_, w, rt, canvas, size, ctx)
            canvas.Canvas = f.canvas
            ctx.RenderTarget = rt
        end)
        local loaded, sfo, la = false, StaticFindObject, LoadAsset
        StaticFindObject = function(p) if loaded and p == '/Game/Pack/Icon.Icon' then return f.tex end end
        LoadAsset = function(p) if p == '/Game/Pack/Icon.Icon' then loaded = true end end
        local got, why = Thumbs.ensure_framed('M', 'packed', "Texture2D'/Game/Pack/Icon.Icon'", f.world)
        StaticFindObject, LoadAsset = sfo, la
        f.done()
        eq(why, nil) eq(got, 'M\\closet-thumbs\\framed-alpha\\packed.png')
    end,
    -- B12 (run14: 37 pack images that did not load, about 170 ms each, 6300 ms in one frame): a path that did not
    -- load is marked in its .none file and never looked up again while the pack names the same path; one walk of the
    -- object array before LoadAsset, not two.
    a_pack_image_that_did_not_load_is_not_looked_up_again = function()
        local f = frame_fake(function() end)
        local finds, loads, sfo, la = 0, 0, StaticFindObject, LoadAsset
        StaticFindObject = function() finds = finds + 1 end
        LoadAsset = function() loads = loads + 1 end
        local got, why = Thumbs.ensure_framed('M', 'gone', "Texture2D'/Game/Pack/Gone.Gone'", f.world)
        eq(got, nil) eq(why, 'no texture')
        eq(finds, 2, 'one walk before LoadAsset, one after') eq(loads, 1)
        eq(f.files[Thumbs.none_file('M', 'gone')], '/Game/Pack/Gone.Gone', 'marked')
        got, why = Thumbs.ensure_framed('M', 'gone', '/Game/Pack/Gone.Gone', f.world)
        eq(why, 'no texture') eq(finds, 2, 'no walk again') eq(loads, 1, 'no load again')
        Thumbs.ensure_framed('M', 'gone', '/Game/Pack/New.New', f.world)
        eq(loads, 2, 'a new path is tried')
        StaticFindObject, LoadAsset = sfo, la
        f.done()
    end,
    -- Review of 8a2c3e45 (B12): with a stage, one step a call. A failing path: the find, LoadAsset, the second find on
    -- three calls ('later', 'later', 'no texture'). A path found in memory is framed at the next call.
    a_staged_lookup_takes_one_step_a_call = function()
        local f
        f = frame_fake(function(_, w, rt, canvas, size, ctx)
            canvas.Canvas = f.canvas
            ctx.RenderTarget = rt
        end)
        local finds, loads, find, la = 0, 0, Thumbs.find, LoadAsset
        Thumbs.find = function(p) finds = finds + 1; if p == '/Game/Pack/Icon.Icon' then return f.tex end end
        LoadAsset = function() loads = loads + 1 end
        local st = {}
        local got, why = Thumbs.ensure_framed('M', 'gone', '/Game/Pack/Gone.Gone', f.world, st)
        eq(why, 'later') eq(finds, 1) eq(loads, 0)
        got, why = Thumbs.ensure_framed('M', 'gone', '/Game/Pack/Gone.Gone', f.world, st)
        eq(why, 'later') eq(finds, 1) eq(loads, 1)
        got, why = Thumbs.ensure_framed('M', 'gone', '/Game/Pack/Gone.Gone', f.world, st)
        eq(got, nil) eq(why, 'no texture') eq(finds, 2) eq(loads, 1) eq(st.steps, 3)
        eq(f.files[Thumbs.none_file('M', 'gone')], '/Game/Pack/Gone.Gone', 'marked')
        st = {}
        got, why = Thumbs.ensure_framed('M', 'packed', "Texture2D'/Game/Pack/Icon.Icon'", f.world, st)
        eq(why, 'later', 'found: framed at the next call') eq(f.count('draw'), 0)
        got, why = Thumbs.ensure_framed('M', 'packed', "Texture2D'/Game/Pack/Icon.Icon'", f.world, st)
        eq(why, nil) eq(got, Thumbs.framed_file('M', 'packed')) eq(finds, 3, 'no new find')
        Thumbs.find, LoadAsset = find, la
        f.done()
    end,
    -- Run35c crash (the second Take picture of a session, ~100 s after the first: BeginDrawCanvasToRenderTarget on a
    -- freed square target): the square target is made on the game instance (never a world) and held by a root-set
    -- UImage's brush, so a collection between two calls or between a draw and its export frees nothing we use. The
    -- old target lived only in a Lua table: the collection freed it while its pointer still passed IsValid.
    the_square_target_is_rooted_and_outlives_a_collection = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        local warmed = frame_warm(f.world)
        f.gc()
        local icon = Thumbs.ensure_framed('M', 'a', f.tex, f.world)
        local drew = Thumbs.frame_draw(f.world, f.tex)
        f.gc()
        local file = Thumbs.frame_export('M', 'mai.png')
        f.done()
        ok(warmed, 'warmed') ok(icon, 'an icon framed after a collection') ok(drew, 'a Take picture square drawn')
        eq(file, 'M\\mai.png', 'written after a collection between its draw and its export')
        eq(f.count('freed'), 0, 'no engine call on a freed target')
        eq(f.count('rt'), 1, 'one target kept')
        eq(f.ctx, f.gi, 'made on the game instance, never on a world')
        eq(#f.holders, 1, 'one holder')
        local h = f.holders[1]
        eq(h.internal, 0x40000000, 'in the root set') eq(h.flags, 0x1, 'RF_Public')
        eq(h.cls.path, '/Script/UMG.Image', 'a UImage') eq(h.brush, f.made[1], 'its brush holds the target')
        eq(h.outer, f.gi, 'beside the target, no world')
        eq(f.said('held by a root-set image'), 1, 'said once')
        -- No game instance to make it on: framing off, one line, no target.
        f = frame_fake(function() end)
        f.world.OwningGameInstance = nil
        local none, why = frame_warm(f.world)
        f.done()
        eq(none, nil) eq(why, 'no game instance') eq(f.count('rt'), 0)
    end,
    -- Run35c review: a texture a staged lookup found is held by nothing of the engine until its frame at the next
    -- call. A collection between the calls frees it (its pointer then names another object, IsValid still true): the
    -- lookup starts again, nothing is drawn from the stale pointer.
    a_staged_texture_that_went_is_looked_up_again = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        local PATH = '/Game/Pack/Icon.Icon'
        local stale = obj({SizeX = 256, SizeY = 512, GetFullName = function() return 'Texture2D ' .. PATH end})
        local fresh = obj({SizeX = 256, SizeY = 512, GetFullName = function() return 'Texture2D ' .. PATH end})
        local finds, find = 0, Thumbs.find
        Thumbs.find = function() finds = finds + 1; return finds == 1 and stale or fresh end
        local st, source = {}, "Texture2D'" .. PATH .. "'"
        local _, first = Thumbs.ensure_framed('M', 'packed', source, f.world, st)
        stale.GetFullName = function() return 'Texture2D /Game/Other.Other' end
        local _, second = Thumbs.ensure_framed('M', 'packed', source, f.world, st)
        local draws = f.count('draw')
        local got, third = Thumbs.ensure_framed('M', 'packed', source, f.world, st)
        Thumbs.find = find
        f.done()
        eq(first, 'later', 'found') eq(second, 'later', 'gone: looked up again') eq(finds, 2, 'one more find')
        eq(draws, 0, 'nothing drawn from the stale pointer')
        eq(third, nil) eq(got, Thumbs.framed_file('M', 'packed')) eq(f.drawn, fresh, 'the texture found again')
        eq(f.said('went between two calls'), 1, 'said')
    end,
    -- Round 18 review of 4ee39db0: the engine's name of the found texture can differ from the pack's OutfitImage text
    -- (run35's A2Special text 'icon.icon', a texture named 'icon.Icon'). The texture is checked by its own name: it is
    -- framed at the second call, with no new find and no 'went' line.
    a_staged_texture_named_apart_from_its_text_is_framed = function()
        local f
        f = frame_fake(function(_, _, rt, canvas, _, ctx) canvas.Canvas = f.canvas; ctx.RenderTarget = rt end)
        local tex = obj({SizeX = 256, SizeY = 256,
            GetFullName = function() return 'Texture2D /Game/OutfitMods/A2Special/icon.Icon' end})
        local finds, find = 0, Thumbs.find
        Thumbs.find = function() finds = finds + 1; return tex end
        local st, source = {}, '/Game/OutfitMods/A2Special/icon.icon'
        local _, first = Thumbs.ensure_framed('M', 'A2Special', source, f.world, st)
        local got, second = Thumbs.ensure_framed('M', 'A2Special', source, f.world, st)
        Thumbs.find = find
        f.done()
        eq(first, 'later', 'found') eq(second, nil, 'framed at the second call')
        eq(got, Thumbs.framed_file('M', 'A2Special')) eq(f.drawn, tex) eq(finds, 1, 'no new find')
        eq(f.said('went between two calls'), 0, 'no went line')
    end,
    -- prepare: the framed folder made once at Lua load, only when a file does not open in it.
    prepare_makes_the_folder_once = function()
        local dirs = {}
        local fs, open = Thumbs.fs, io.open
        Thumbs.fs = {mkdir = function(d) dirs[#dirs + 1] = d end}
        local exists = false
        io.open = function() if exists then return {close = function() end} end return nil end
        Thumbs.prepare('M')
        exists = true
        Thumbs.prepare('M')
        Thumbs.fs, io.open = fs, open
        same(dirs, {'M\\closet-thumbs\\framed-alpha'},'mkdir only while the folder is missing')
    end,
}

-- A fake rendering library for the framing; begin is BeginDrawCanvasToRenderTarget's body.
frame_fake = function(begin)
    local U = require('core.unreal')
    local f = {calls = {}, dirs = {}, logs = {}, files = {}, now = 100, step = 0}
    local function call(n) f.calls[#f.calls + 1] = n end
    function f.count(n) local k = 0 for _, c in ipairs(f.calls) do if c == n then k = k + 1 end end return k end
    function f.said(s) local k = 0 for _, l in ipairs(f.logs) do if l:find(s, 1, true) then k = k + 1 end end return k end
    -- SB's game instance (UWorld.OwningGameInstance): the square target's world context (run35c crash).
    f.gi = obj({})
    f.world = obj({OwningGameInstance = f.gi})
    f.tex = obj({SizeX = 256, SizeY = 512, GetFullName = function() return 'Texture2D /Game/Pack/Icon.Icon' end})
    f.canvas = obj({})
    function f.canvas:K2_DrawTexture(tex, at, size, uv, uvs, color, blend)
        call('draw'); f.drawn, f.blend, f.at, f.size, f.uv, f.uvs = tex, blend, at, size, uv, uvs
    end
    -- Run35c: the targets made (f.made) and the holders StaticConstructObject made (f.holders). f.gc() is the
    -- engine's collection: a target no root-set holder's brush holds is freed. Its pointer still passes IsValid (the
    -- game's: another object took it); an engine call on it is counted as 'freed' and raises.
    f.made, f.holders = {}, {}
    local image = obj({path = '/Script/UMG.Image'})
    function f.gc()
        for _, rt in ipairs(f.made) do
            local held = false
            for _, h in ipairs(f.holders) do held = held or (h.internal == 0x40000000 and h.brush == rt) end
            if not held then rt.freed = true end
        end
    end
    local function live(rt) if rt and rt.freed then call('freed'); error('a freed render target', 0) end end
    local lib = obj({})
    function lib:CreateRenderTarget2D(ctx)
        call('rt'); f.ctx = ctx
        local rt = obj({})
        function rt:GetOuter() return ctx end
        f.made[#f.made + 1] = rt
        return rt
    end
    function lib:BeginDrawCanvasToRenderTarget(w, rt, ...) live(rt); call('begin'); return begin(self, w, rt, ...) end
    function lib:EndDrawCanvasToRenderTarget(w, ctx) call('end'); f.ended_ctx = ctx end
    function lib:ExportRenderTarget(w, rt, dir, name)
        live(rt); call('export'); f.now = f.now + f.step; f.files[dir .. '\\' .. name] = true
    end
    function lib:ReleaseRenderTarget2D() call('release') end
    function lib:ClearRenderTarget2D(w, rt, color) live(rt); call('clear'); f.cleared = color end
    function lib:ReadRenderTargetPixel(w, rt, x, y) live(rt); call('pixel'); return {R = 1, G = 2, B = 3, A = 255} end
    local find, fs, clock, pr, sco = U.find, Thumbs.fs, Thumbs.clock, print, StaticConstructObject
    U.find = function(p) if p == RENDER then return lib elseif p == image.path then return image end return find(p) end
    StaticConstructObject = function(cls, outer, name, flags, internal)
        call('holder')
        local h = obj({cls = cls, outer = outer, name = name, flags = flags, internal = internal})
        function h:SetBrushResourceObject(x) h.brush = x end
        f.holders[#f.holders + 1] = h
        return h
    end
    Thumbs.fs = {exists = function(p) return f.files[p] == true end, mkdir = function(d) f.dirs[#f.dirs + 1] = d end,
        read = function(p) local v = f.files[p]; return type(v) == 'string' and v or nil end,
        write = function(p, v) f.files[p] = v; return true end}
    Thumbs.clock = function() return f.now end
    print = function(s) f.logs[#f.logs + 1] = s end
    Thumbs.frame_reset()
    function f.done()
        U.find, Thumbs.fs, Thumbs.clock, print, StaticConstructObject = find, fs, clock, pr, sco
        Thumbs.frame_reset()
    end
    return f
end

run('thumbs_test', tests)
