-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The stock head catalogue (closet/head/stock.lua): hair and ponytail rows of the game's tables as pack-shaped items.
local run = dofile('tests/lua/closet/run.lua')
local Stock = require('closet.head.stock')
local Cut = require('closet.head.cut')

local MASTER = Stock.HAIR_MASTER
local KINDS = {'ShapeKeys', 'MaterialToggles', 'ScalarControls', 'VectorControls', 'TextureOptions'}

local function mat(r, g, b, extra)
    local v = {RootColor = {R = r, G = g, B = b, A = 1}, TipColor = {R = b, G = g, B = r, A = 1}}
    for k, x in pairs(extra or {}) do v[k] = x end
    return {parent = MASTER, vectors = v}
end

-- Hair_001: 4 variations on M0 (the hair); Hair_Default's ponytail group has 4 on M0 too.
local function rows()
    local r = {
        items = {
            Hair_001 = {Category = 'ESBItemCategory::ESBItemCategory_Hair', Name = 'Item_Hair_001_Name',
                Asset2D = "Texture2D'/Game/UI/Hair_001.Hair_001'", EquipmentAlias = 'Hair_001_Part1',
                EquipmentAlias2 = 'Hair_001_Part2'},
            Earring_001 = {Category = 'ESBItemCategory::ESBItemCategory_EarRing', Name = 'Item_Earring_001_Name',
                Asset2D = "Texture2D'/Game/UI/Earring_001.Earring_001'", EquipmentAlias = 'Earring_001',
                EquipmentAlias2 = 'None'},
            FaceAccessory_001 = {Category = 'ESBItemCategory::ESBItemCategory_FaceAccessory', Name = 'g',
                EquipmentAlias = 'FaceAccessory_001'},
        },
        equipment = {
            Hair_001_Part1 = {Type = 'EquipmentType_Hair1', MountingResourcePath = '/Game/A/H07.H07',
                AnimAssetPath = '/Game/A/H07_AnimBP.H07_AnimBP_C', MaterialGroup = 'EM_Hair_001_Part1',
                RelativeRotation = {Pitch = -90, Yaw = 0, Roll = -90}, bUseHidePonytail = false},
            Hair_Default_Part2 = {Type = 'EquipmentType_Ponytail', MountingResourcePath = '/Game/A/Pony.Pony',
                AnimAssetPath = 'None', MaterialGroup = 'EM_Hair_Default_Part2'},
            Hair_Default_Part2_Short = {Type = 'EquipmentType_Ponytail',
                MountingResourcePath = "SkeletalMesh'/Game/A/PonyShort.PonyShort'", AnimAssetPath = 'None',
                MaterialGroup = 'EM_Hair_Default_Part2'},
            Earring_001 = {Type = 8, MountingResourcePath = "SkeletalMesh'/Game/E/E1.E1'",
                AnimAssetPath = '/Game/E/E1_AnimBP.E1_AnimBP_C', MaterialGroup = 'None'},
            FaceAccessory_001 = {Type = 9, MountingResourcePath = "SkeletalMesh'/Game/E/G1.G1'",
                AnimAssetPath = 'None', MaterialGroup = 'None'},
        },
        materials = {}, names = {Item_Hair_001_Name = 'Hair 1', Item_Earring_001_Name = 'Ring'}, mats = {},
        -- The meshes' own materials: an earring (MA_ACC), glasses (frame MA_ACC, lens MA_ACC_Glass), EVE's face.
        mesh_mats = {['/Game/E/E1.E1'] = {'/Game/E/MI_E1'}, ['/Game/E/G1.G1'] = {'/Game/E/MI_G1', '/Game/E/MI_Lens'},
            [Stock.FACE_MESH] = {[5] = '/Game/F/MI_Eye', [8] = '/Game/F/MI_Brow'}},
    }
    local function v(R, G, B) return {R = R, G = G, B = B, A = 1} end
    r.mats = {
        ['/Game/E/MI_E1'] = {parent = '/Game/E/MA_ACC.MA_ACC', scalars = {Brightness = 0.5, FlakeIntencity = 3},
            vectors = {MetalTint = v(1, 0.5, 0.4), GemTint = v(9, 0, 0), Flakecolor = v(1, 1, 1)}},
        ['/Game/E/MI_G1'] = {parent = '/Game/E/MA_ACC.MA_ACC', scalars = {Metallic = 1, GlobalRoughness = 0.3},
            vectors = {}},
        ['/Game/E/MI_Lens'] = {parent = '/Game/E/MA_ACC_Glass.MA_ACC_Glass', scalars = {['Opacity Out'] = 1,
            HDR_Intensity = 2}, vectors = {['GlassColor In'] = v(0.1, 0.1, 0.1)}},
        ['/Game/E/MA_ACC.MA_ACC'] = {vectors = {}, scalars = {}},
        ['/Game/F/MI_Eye'] = {parent = '/Game/F/M_Eye.M_Eye',
            scalars = {IrisHueShift = 0, IrisBrightness = 5, PupilScale = 1},
            vectors = {IrisHueTint = v(0.65, 0.6, 1), ScleraTint = v(1, 1, 1),
                EyeCornerDarknessColor = v(0.3, 0.1, 0.1)}},
        ['/Game/F/MI_Brow'] = {parent = '/Game/F/M_Brow.M_Brow', vectors = {BaseColour = v(0.01, 0.004, 0.0006)}},
    }
    for v = 0, 3 do
        local p = '/Game/A/MI_H07_V' .. v
        r.materials[#r.materials + 1] = {Group = 'EM_Hair_001_Part1', VariationIndex = v, MaterialIndex = 0,
            MaterialAssetPath = p, IconColorAssetPath = '/Game/I/V' .. v}
        r.mats[p] = mat(v, 0.5, 0.25)
        local t = '/Game/A/MI_Tail_V' .. v
        r.materials[#r.materials + 1] = {Group = 'EM_Hair_Default_Part2', VariationIndex = v, MaterialIndex = 0,
            MaterialAssetPath = t}
        r.mats[t] = mat(v, 0.1, 0.2)
    end
    return r
end

-- The live side as UE4SS gives it: DataTables walked by ForEachRow (row names) and read by FindRow, FNames and
-- FStrings with ToString, an FText the text reader turns into words, the Category enum as a number, material objects
-- with Parent and VectorParameterValues.
local function name(s) return {ToString = function() return s end} end
local function table_of(rows)
    local dt = {}
    function dt:ForEachRow(fn) for _, k in ipairs(rows.order) do fn(name(k), rows[k]) end end
    function dt:FindRow(k) return rows[k] end
    return dt
end
local function object(path, parent, vectors)
    local o = {Parent = parent, VectorParameterValues = vectors or {}}
    function o:GetFullName() return name('MaterialInstanceConstant ' .. path) end
    return o
end
local function live()
    local master = {GetFullName = function() return name('Material ' .. MASTER .. '.MA_CH_Hair') end}
    local mid = object('/Game/A/Mid.Mid', master,
        {{ParameterInfo = {Name = name('TipColor')}, ParameterValue = {R = 0.5, G = 0.6, B = 0.7, A = 1}}})
    local mi = object('/Game/A/MI.MI', mid,
        {{ParameterInfo = {Name = name('RootColor')}, ParameterValue = {R = 0.1, G = 0.2, B = 0.3, A = 1}}})
    mi.ScalarParameterValues = {{ParameterInfo = {Name = name('Scatter')}, ParameterValue = 0.25}}
    local log = {}
    local env = {log = function(m) log[#log + 1] = m end, loaded = {},
        text = function(v) if type(v) == 'string' then return v == 'Item_Hair_024_Name' and 'Nyaaa' or nil end
            return 'said ' .. v:ToString() end}
    env.tables = {
        [Stock.TABLES[1]] = table_of({order = {'Hair_001', 'Earring_001'},
            Hair_001 = {Category = 21, Name = name('Item_Hair_001_Name'),
                Asset2D = name("Texture2D'/Game/UI/Hair_001.Hair_001'"), EquipmentAlias = name('Hair_001_Part1'),
                EquipmentAlias2 = name('Hair_001_Part2')},
            Earring_001 = {Category = 23, Name = name('E'), EquipmentAlias = name('Earring_001')}}),
        [Stock.TABLES[2]] = table_of({order = {'Hair_001_Part1'},
            Hair_001_Part1 = {Type = 5, MountingResourcePath = name("SkeletalMesh'/Game/A/H07.H07'"),
                AnimAssetPath = name('/Game/A/H07_AnimBP.H07_AnimBP_C'), MaterialGroup = name('EM_Hair_001_Part1'),
                RelativeRotation = {Pitch = -90, Yaw = 0, Roll = -90}, bUseHidePonytail = false}}),
        [Stock.TABLES[3]] = table_of({order = {'EM_Hair_001_Part1_V0_M0'},
            EM_Hair_001_Part1_V0_M0 = {Group = name('EM_Hair_001_Part1'), VariationIndex = 0, MaterialIndex = 0,
                MaterialAssetPath = name("MaterialInstanceConstant'/Game/A/MI.MI'"),
                IconColorAssetPath = name("Texture2D'/Game/I/V0.V0'")}}),
    }
    env.find = function(path) return env.tables[path] end
    -- EVE's face mesh: slot 4 the eyeball, slot 7 the brow (0-based), the others plain.
    local eye = object('/Game/F/MI_Eye.MI_Eye', nil, {
        {ParameterInfo = {Name = name('IrisHueTint')}, ParameterValue = {R = 0.65, G = 0.6, B = 1, A = 1}},
        {ParameterInfo = {Name = name('ScleraTint')}, ParameterValue = {R = 1, G = 1, B = 1, A = 1}}})
    eye.ScalarParameterValues = {{ParameterInfo = {Name = name('IrisBrightness')}, ParameterValue = 5}}
    local brow = object('/Game/F/MI_Brow.MI_Brow', nil,
        {{ParameterInfo = {Name = name('BaseColour')}, ParameterValue = {R = 0.01, G = 0.004, B = 0.0006, A = 1}}})
    local face = {Materials = {}}
    for i = 1, 8 do
        face.Materials[i] = {MaterialInterface = i == 5 and eye or i == 8 and brow
            or object('/Game/F/Other' .. i .. '.Other' .. i)}
    end
    env.load = function(path)
        env.loaded[#env.loaded + 1] = path
        return path == '/Game/A/MI.MI' and mi or path == Stock.FACE_MESH and face or nil
    end
    return env, log
end

local tests = {
    -- Perf round 13 (run32: 'stock 5079 ms' at the first world, 178 synchronous loads): Stock.wanted names the paths
    -- Stock.build would load that are not in memory, in its order, loads none and says nothing; the real read after it
    -- still says its lines.
    wanted_names_the_paths_to_load_and_loads_none = function()
        local env, log = live()
        local loads = #env.loaded
        local mi = env.load('/Game/A/MI.MI')
        env.loaded = {}
        env.in_memory = function(path) return path == '/Game/A/MI.MI' and mi or nil end
        local wanted = assert(Stock.wanted(env))
        same(env.loaded, {}, 'nothing loaded')
        eq(wanted[1], Stock.FACE_MESH, 'the face mesh first: the hair material is in memory')
        for _, p in ipairs(wanted) do ok(p ~= '/Game/A/MI.MI', 'no path in memory') end
        ok(#wanted > 1, "the cut hairs' materials too")
        eq(#log, 0, 'nothing said')
        local n = #wanted
        env.in_memory = function() return nil end
        wanted = assert(Stock.wanted(env))
        eq(wanted[1], '/Game/A/MI.MI', 'in the read order') eq(wanted[2], Stock.FACE_MESH) eq(#wanted, n + 1)
        ok(loads == 0, 'the env made nothing at its build')
    end,
    -- Perf round 15 (run34: perf round 14's coroutine over Stock.build stopped in game): Stock.steps runs the read in
    -- units on the caller's thread, to the budget a step: a load of 5 ms one a step, a new kind at the start of a step,
    -- the tables found again in each step that reads them. Its answers are Stock.build's.
    the_read_runs_in_units_a_slow_kind_one_a_step = function()
        local env = live()
        local now, finds = 0, 0
        local find, load = env.find, env.load
        env.find = function(p) finds = finds + 1; return find(p) end
        env.load = function(p) now = now + 0.005; return load(p) end
        for _, t in pairs(env.tables) do
            local row = t.FindRow
            t.FindRow = function(dt, k) now = now + 0.0005; return row(dt, k) end
        end
        local step, stats = Stock.steps(env, {clock = function() return now end})
        local steps, done, items, why = 0, false, nil, nil
        repeat
            local before = #env.loaded
            done, items, why = step(0.004)
            steps = steps + 1
            ok(#env.loaded - before <= 1, 'step ' .. steps .. ': ' .. (#env.loaded - before) .. ' loads')
        until done or steps > 100
        ok(done, 'it ends') eq(why, nil)
        ok(steps > #env.loaded, 'each load in a step of its own: ' .. steps .. ' steps')
        ok(finds > #Stock.TABLES, 'a table found again in a later step: ' .. finds .. ' finds')
        eq(stats.steps, steps) eq(stats.kind, 'material', 'a load the slowest')
        same(items, Stock.build(live()), "Stock.build's items")
        eq(step(0.004), true, 'done stays done')
    end,
    -- Perf round 19 (run36a: the preload's paths gone again when their units ran, 37 synchronous loads, mesh units of
    -- 22 to 27 ms): a unit whose load answers false (not in yet) ends its step and runs again at the next one; the read
    -- ends with Stock.build's items.
    the_unit_of_a_path_not_in_waits_for_the_next_step = function()
        local env = live()
        local load, calls, now = env.load, {}, 0
        env.load = function(p)
            calls[p] = (calls[p] or 0) + 1
            if calls[p] <= 2 then return false end
            now = now + 0.005
            return load(p)
        end
        local step, stats = Stock.steps(env, {clock = function() return now end})
        local steps, done, items, why = 0, false, nil, nil
        repeat done, items, why = step(0.004); steps = steps + 1 until done or steps > 500
        ok(done, 'it ends') eq(why, nil)
        ok(next(calls) ~= nil, 'loads asked')
        for p, n in pairs(calls) do eq(n, 3, p .. ': two waits, then its read') end
        same(items, Stock.build(live()), "Stock.build's items")
        eq(stats.what ~= nil and type(stats.what), 'string', "the slowest unit's path")
    end,
    -- Perf round 19: with an async route the env asks a path not in memory async and answers false until it is in
    -- (loaded true), for at most its wait; then, or with no route, LoadAsset as before.
    the_env_asks_a_path_not_in_memory_async = function()
        local saved = LoadAsset
        local loads, asks, mem, now, done = {}, {}, {}, 0, false
        local obj = {}
        LoadAsset = function(p) loads[#loads + 1] = p; mem[p] = obj end
        local good, why = pcall(function()
            local function route(ask)
                return {ask = ask or function(p) asks[#asks + 1] = p end, clock = function() return now end, wait = 2,
                    loaded = function(p) if not mem[p] then return false end return done end}
            end
            local env = Stock.env(function() end, function(p) return mem[p] end, route())
            eq(env.load('/Game/M.M'), false, 'asked, not in yet') same(asks, {'/Game/M.M'})
            eq(env.load('/Game/M.M'), false, 'not in yet') eq(#asks, 1, 'asked once')
            mem['/Game/M.M'] = obj
            eq(env.load('/Game/M.M'), false, 'in memory, still loading')
            done = true
            ok(env.load('/Game/M.M') == obj, 'in') same(loads, {}, 'no LoadAsset')
            done = false
            eq(env.load('/Game/N.N'), false)
            now = 2
            ok(env.load('/Game/N.N') == obj, 'the wait out: loaded') same(loads, {'/Game/N.N'})
            env = Stock.env(function() end, function(p) return mem[p] end, route(function() error('no EVE') end))
            ok(env.load('/Game/P.P') == obj, 'no route: loaded at once') same(loads, {'/Game/N.N', '/Game/P.P'})
        end)
        LoadAsset = saved
        ok(good, why)
    end,
    -- Review of 01c37afe: the env's find and load go through the find given (closet/wiring.lua: core/unreal.lua's
    -- object_at, the soft path), never UE4SS's StaticFindObject (a walk of the object array); a miss loads, then finds
    -- again through it.
    the_env_finds_and_loads_through_the_find_given = function()
        local saved_find, saved_load = StaticFindObject, LoadAsset
        local walks, loads, finds, mem = 0, {}, {}, {}
        StaticFindObject = function() walks = walks + 1 end
        LoadAsset = function(p) loads[#loads + 1] = p; mem[p] = {IsValid = function() return true end,
            type = function() return 'UObject' end} end
        local good, why = pcall(function()
            local env = Stock.env(function() end, function(p) finds[#finds + 1] = p; return mem[p] end)
            eq(env.find('/Game/T.T'), nil)
            ok(env.load('/Game/M.M') == mem['/Game/M.M'], 'loaded, then found')
            same(loads, {'/Game/M.M'}) same(finds, {'/Game/T.T', '/Game/M.M', '/Game/M.M'})
            ok(env.load('/Game/M.M') == mem['/Game/M.M']) eq(#loads, 1, 'in memory: no load')
            eq(walks, 0, 'no StaticFindObject')
            -- No find given: the walk as before.
            Stock.env(function() end).find('/Game/T.T')
            eq(walks, 1)
        end)
        StaticFindObject, LoadAsset = saved_find, saved_load
        ok(good, why)
    end,
    -- Review of 083f44eb (tests/lua/main/idle_test.lua with EVE in a world: 18 StaticFindObject calls, the cut hairs'
    -- names asked in each string table through core/unreal.lua's game_text): a key's words come through the find given,
    -- the string table and the two libraries alike, never through UE4SS's StaticFindObject.
    the_env_texts_find_the_string_tables_through_the_find_given = function()
        local saved = {StaticFindObject, FName, EFindName}
        local walks, finds = 0, {}
        StaticFindObject = function() walks = walks + 1 end
        EFindName = {FNAME_Find = 0}
        FName = function(path) return {path = path, GetComparisonIndex = function() return 7 end} end
        local function obj(t)
            t.IsValid, t.type = function() return true end, function() return 'UObject' end
            return t
        end
        local UI = '/Game/Local/Localize/StringTable_UI.StringTable_UI'
        local mem = {[UI] = obj({}),
            ['/Script/Engine.Default__KismetStringTableLibrary'] = obj({IsRegisteredTableEntry = function(_, id, key)
                return id.path == UI and key == 'Item_Suit_001_Name' end}),
            ['/Script/Engine.Default__KismetTextLibrary'] = obj({TextFromStringTable = function(_, id, key)
                return {ToString = function() return id.path == UI and key == 'Item_Suit_001_Name' and 'Suit 01' end}
            end})}
        local good, why = pcall(function()
            local env = Stock.env(function() end, function(p) finds[#finds + 1] = p; return mem[p] end)
            eq(env.text('Item_Suit_001_Name'), 'Suit 01', 'the words of the table in memory')
            eq(env.text('Item_None_Name'), nil, 'a key no table has')
            eq(walks, 0, 'no StaticFindObject')
            ok(#finds > 0 and finds[1] == '/Game/Local/Localize/ItemStringTable.ItemStringTable', tostring(finds[1]))
            local libs = 0
            for _, p in ipairs(finds) do if p:find('^/Script/Engine%.Default__Kismet') then libs = libs + 1 end end
            ok(libs >= 2, 'the libraries through the find given: ' .. libs)
        end)
        StaticFindObject, FName, EFindName = saved[1], saved[2], saved[3]
        ok(good, why)
    end,
    -- Perf round 13: the preload runs a step a frame: the probe alone, then the asks and the polls each to the budget;
    -- it ends once every path is in, at its wait, at an ask that raises or a load that cannot be told.
    the_preload_asks_then_waits_a_step_a_frame = function()
        local now, asked, lines = 0, {}, {}
        local in_mem = {}
        local function make(o)
            o = o or {}
            return Stock.preload({wanted = o.wanted or function() return {'/a', '/b', '/c'} end,
                ask = o.ask or function(p) asked[#asked + 1] = p; now = now + 0.003 end,
                loaded = o.loaded or function(p) now = now + 0.001; return in_mem[p] == true end,
                clock = function() return now end, budget = 0.004, wait = 10, log = function(m) lines[#lines + 1] = m end})
        end
        local step = make()
        eq(step(), false, 'the probe') same(asked, {}, 'no ask with the probe')
        eq(step(), false) same(asked, {'/a', '/b'}, 'asks to the budget')
        eq(step(), false) same(asked, {'/a', '/b', '/c'})
        eq(step(), false, 'none in yet')
        in_mem['/a'], in_mem['/b'] = true, true
        eq(step(), false, 'one still out')
        in_mem['/c'] = true
        eq(step(), true, 'all in') eq(step(), true, 'done stays done')
        ok(lines[#lines]:find('3 path(s) in after', 1, true), lines[#lines])
        -- The wait out.
        step = make({loaded = function() return false end})
        for _ = 1, 4 do step() end
        now = now + 10
        eq(step(), true, 'the wait out') ok(lines[#lines]:find('not in after 10 s', 1, true), lines[#lines])
        -- No async route: an ask that raises, a load that cannot be told, tables that do not read.
        eq(make({ask = function() error('no LoadAsset') end})(), false)
        step = make({ask = function() error('no LoadAsset') end})
        step()
        eq(step(), true, 'an ask that raises ends it')
        step = make({loaded = function() return nil end})
        for _ = 1, 3 do step() end
        eq(step(), true, 'a load that cannot be told ends it')
        eq(make({wanted = function() return nil, 'no table' end})(), true, 'no tables: the read as before')
        ok(lines[#lines]:find('no table', 1, true), lines[#lines])
        eq(make({wanted = function() return {} end})(), true, 'nothing to load')
        -- Perf round 14: the restore's preload (closet/wiring.lua) names its own lines.
        local restore = Stock.preload({what = 'closet restore', wanted = function() return {'/a'} end,
            ask = function() end, loaded = function() return true end, clock = function() return now end,
            budget = 0.004, wait = 10, log = function(m) lines[#lines + 1] = m end})
        restore()
        ok(lines[#lines]:find('^closet restore: 1 path%(s%) to load asked async'), lines[#lines])
        restore() eq(restore(), true)
        ok(lines[#lines]:find('^closet restore: 1 path%(s%) in after'), lines[#lines])
    end,
    -- Review of round 21 (run37a 19:18:46.92: 'closet key icons: 5 of 5 path(s) not in after 5 s', then 9 of 10 found
    -- 190 ms later): with o.late the poll goes past a path not in after its wait; the others are counted. At the wait's
    -- end each path left gets the verdict, a budget a step; the line says no load follows. Without o.late, as before.
    the_preload_polls_past_a_late_path = function()
        local now, lines, in_mem, verdicts = 0, {}, {}, {}
        local function make(late)
            return Stock.preload({what = 'closet key icons', wanted = function() return {'/a', '/b', '/c'} end,
                ask = function() end, loaded = function(p) now = now + 0.001; return in_mem[p] or false end,
                late = late, clock = function() return now end, budget = 0.004, wait = 5,
                log = function(m) lines[#lines + 1] = m end})
        end
        local step = make(function(p, took)
            verdicts[#verdicts + 1] = p
            return p == '/a' and took >= 1 -- '/a' the game lacks: not in after a 1 s wait.
        end)
        step() step() -- The probe, the asks.
        in_mem['/b'], in_mem['/c'] = true, true
        eq(step(), false, "'/a' within its wait holds the poll") same(verdicts, {'/a'})
        now = now + 1
        eq(step(), true, "past '/a' once it is late: '/b' and '/c' counted")
        eq(lines[#lines]:match('^closet key icons: 2 of 3 path%(s%) in after %d+ ms, 1 not in after their wait: found '
            .. 'once in, never loaded on the game thread %(round 21%)$') ~= nil, true, lines[#lines])
        -- The wait's end: each path left gets the verdict; one still loading is counted.
        in_mem, verdicts, now = {['/c'] = true}, {}, 0
        step = make(function(p) verdicts[#verdicts + 1] = p; return p == '/a' and now >= 5 end)
        step() step()
        eq(step(), false) same(verdicts, {'/a'}, 'held at the first path')
        now = now + 5
        eq(step(), false, "'/a' late, '/b' still loading at the wait out: its verdict at the next step")
        eq(step(), true)
        same(verdicts, {'/a', '/a', '/b', '/b'}, "each path left asked, '/c' in")
        eq(lines[#lines], 'closet key icons: 2 of 3 path(s) not in after 5 s, 1 of them still loading: found once in, '
            .. 'never loaded on the game thread (round 21)')
    end,
    -- Perf round 15 (run34: 'probe 43 ms' in one pass): the probe runs in steps. wanted answers false while it goes on,
    -- each call a step of the preload; the asks start at the step after it ended; its line gives its time and steps.
    -- Stock.steps' wanted mode is that probe: Stock.wanted's paths, a 5 ms find one a step, no name looked up.
    the_preload_probe_runs_in_steps = function()
        local env = live()
        local now, lines, asked, texts = 0, {}, {}, 0
        local text = env.text
        env.text = function(v) texts = texts + 1; return text(v) end
        env.in_memory = function() now = now + 0.005; return nil end
        local probe = Stock.steps(env, {mode = 'wanted', clock = function() return now end})
        local step = Stock.preload({wanted = function()
                local done, paths, why = probe(0.004)
                if not done then return false end
                return paths, why
            end,
            ask = function(p) asked[#asked + 1] = p end, loaded = function() return true end,
            clock = function() return now end, budget = 0.004, wait = 10, log = function(m) lines[#lines + 1] = m end})
        local steps = 0
        repeat steps = steps + 1 until step() == false and #lines > 0 or steps > 100
        ok(steps > 3, 'the probe took ' .. steps .. ' steps') same(asked, {}, 'no ask in a probe step')
        local function none_in()
            local e = live()
            e.in_memory = function() return nil end
            return Stock.wanted(e)
        end
        local n = #none_in()
        ok(lines[1]:find(('^closet stock: %d path%%(s%%) to load asked async before the read %%(perf round 13; probe '
            .. '%%d+ ms in %d pass%%(es%%), perf round 15%%)$'):format(n, steps)), lines[1])
        eq(texts, 0, 'no name looked up by the probe')
        eq(step(), false) eq(#asked, n, 'the asks at the step after it')
        -- Its paths are Stock.wanted's, each find of 5 ms in a step of its own.
        env = live()
        env.in_memory = function() now = now + 0.005; return nil end
        probe = Stock.steps(env, {mode = 'wanted', clock = function() return now end})
        local finds, done, paths = 0, false, nil
        repeat
            local t = now
            done, paths = probe(0.004)
            ok(now - t <= 0.005 + 1e-9, 'one 5 ms find a step at most')
            finds = finds + 1
        until done or finds > 100
        same(paths, none_in(), "Stock.wanted's paths")
    end,
    a_row_text_that_is_its_key_is_looked_up = function()
        -- In game the live row's FText gave back its ItemStringTable key (Item_Hair_003_Name on the tiles, Schizo's
        -- screenshot of 27 Nov 2026): such words are looked up as a key; a key the table lacks keeps the key.
        local env = live()
        env.text = function(v)
            if type(v) == 'string' then return v == 'Item_Hair_001_Name' and 'Sharp Bob' or nil end
            return v:ToString()
        end
        local r = assert(Stock.read(env))
        same(r.names, {Hair_001 = 'Sharp Bob', Earring_001 = 'E'}, 'the key looked up')
        env.text = function(v) if type(v) == 'string' then return nil end return v:ToString() end
        r = assert(Stock.read(env))
        -- A key no table has reads as words (Item_BS_Bayonetta_01_Name on the tiles in game, 27 Nov 2026).
        same(r.names, {Hair_001 = 'Hair 01', Earring_001 = 'E'}, 'no entry: the key as words')
        -- Game check of 8ed5d184: the type word goes after the name, the number has two digits.
        eq(Stock.key_words('Item_BS_Bayonetta_01_Name'), 'Bayonetta Suit 01', 'a suit key')
        eq(Stock.key_words('<Item_BS_Bayonetta_01_Name>'), 'Bayonetta Suit 01', 'a wrapped key')
        eq(Stock.key_words('Item_NanoSuit_Bayonetta_3_Name'), 'Bayonetta Suit 03', 'NanoSuit is a suit')
        eq(Stock.key_words('Item_FaceAccessory_Bayonetta_001_Name'), 'Bayonetta Glasses 01', 'glasses')
        eq(Stock.key_words('Item_Earring_Bayonetta_002_Name'), 'Bayonetta Earrings 02', 'earrings')
        eq(Stock.key_words('Item_Hair_Bayonetta_01_Name'), 'Bayonetta Hair 01', 'hair')
        eq(Stock.key_words('Item_Hair_Long_Tail_Name'), 'Long Tail Hair', 'no number')
        eq(Stock.key_words('Item_Gadget_X_01_Name'), 'Gadget X 01', 'a type with no word: kept in front')
        eq(Stock.loc_key('<Item_BS_Bayonetta_04_Name>'), 'Item_BS_Bayonetta_04_Name')
        env.text = function(v)
            if type(v) == 'string' then return v == 'Item_Hair_001_Name' and 'Sharp Bob' or nil end
            return '<' .. v:ToString() .. '>'
        end
        r = assert(Stock.read(env))
        same(r.names, {Hair_001 = 'Sharp Bob', Earring_001 = 'E'}, 'a wrapped key looked up')
        env.text = function(v)
            if type(v) == 'string' then return nil end
            return '<' .. v:ToString() .. '>'
        end
        r = assert(Stock.read(env))
        same(r.names, {Hair_001 = 'Hair 01', Earring_001 = 'E'}, 'a wrapped key with no entry, as words')
    end,
    the_reader_loads_a_one_colour_hairs_mesh_materials = function()
        local env = live()
        local mi_y = object('/Game/Y/MI_Y.MI_Y', nil,
            {{ParameterInfo = {Name = name('RootColor')}, ParameterValue = {R = 0.9, G = 0.9, B = 0.9, A = 1}}})
        mi_y.ScalarParameterValues = {{ParameterInfo = {Name = name('Roughness')}, ParameterValue = 0.4}}
        local mesh_y = {Materials = {{MaterialInterface = mi_y}}}
        env.tables[Stock.TABLES[1]] = table_of({order = {'Hair_Nier_001'},
            Hair_Nier_001 = {Category = 21, Name = name('Item_Hair_Nier_001_Name'),
                EquipmentAlias = name('Hair_Nier_001_Part1'), EquipmentAlias2 = name('None')}})
        env.tables[Stock.TABLES[2]] = table_of({order = {'Hair_Nier_001_Part1'},
            Hair_Nier_001_Part1 = {Type = 5, MountingResourcePath = name("SkeletalMesh'/Game/Y/Y.Y'"),
                AnimAssetPath = name('None'), MaterialGroup = name('EM_Hair_Nier_001_Part1')}})
        env.tables[Stock.TABLES[3]] = table_of({order = {'EM_Nier_V0'},
            EM_Nier_V0 = {Group = name('EM_Hair_Nier_001_Part1'), VariationIndex = 0, MaterialIndex = 0,
                MaterialAssetPath = name('')}})
        env.load = function(path) env.loaded[#env.loaded + 1] = path; return path == '/Game/Y/Y.Y' and mesh_y or nil end
        local r = assert(Stock.read(env))
        same(env.loaded, {'/Game/Y/Y.Y', Stock.FACE_MESH}, 'the one-colour hair\'s mesh loaded, then the face')
        same(r.mesh_mats['/Game/Y/Y.Y'], {[1] = '/Game/Y/MI_Y.MI_Y'}, 'its material slots')
        eq(r.mats['/Game/Y/MI_Y.MI_Y'].scalars.Roughness, 0.4, 'its numbers read')
        local it = Stock.items(r)['SB.Hair_Nier_001']
        eq(it.UserConfigs.ScalarControls[1].ParamName, 'Roughness', 'a roughness control')
    end,

    the_cut_hairs_get_controls_too = function()
        -- Nyaaa and Mecha Rabbit had no controls; like every stock hair they get those their materials set.
        local env = live()
        local cut = require('closet.head.cut')
        local items = cut.items(env)
        local hair_mat = items['SB.Hair_024'].Variants[1].Materials[1]
        local path = hair_mat:match("^%w+'(.*)'$") or hair_mat
        local master = {GetFullName = function() return name('Material ' .. MASTER .. '.MA_CH_Hair') end}
        local mi = object(path, master,
            {{ParameterInfo = {Name = name('RootColor')}, ParameterValue = {R = 0.2, G = 0.2, B = 0.2, A = 1}},
             {ParameterInfo = {Name = name('TipColor')}, ParameterValue = {R = 0.3, G = 0.3, B = 0.3, A = 1}}})
        mi.ScalarParameterValues = {{ParameterInfo = {Name = name('Scatter')}, ParameterValue = 0.1}}
        local load = env.load
        env.load = function(p) if p == path then return mi end return load(p) end
        local built = Stock.build(env)
        local c = built['SB.Hair_024'].UserConfigs
        eq(c.VectorControls[1] and c.VectorControls[1].ParamName, 'RootColor', 'a root colour control')
        eq(c.ScalarControls[1] and c.ScalarControls[1].ParamName, 'Scatter', 'a scatter control')
        eq(built['SB.Hair_024'].Variants[1].UserConfigs, c, 'on its variant too')
    end,

    the_reader_turns_fake_tables_into_rows = function()
        local env = live()
        local r = assert(Stock.read(env))
        same(r.items, {Hair_001 = {Category = 'ESBItemCategory_Hair', Name = 'Hair_001',
            Asset2D = "Texture2D'/Game/UI/Hair_001.Hair_001'", EquipmentAlias = 'Hair_001_Part1',
            EquipmentAlias2 = 'Hair_001_Part2'},
            Earring_001 = {Category = 'ESBItemCategory_EarRing', Name = 'Earring_001', EquipmentAlias = 'Earring_001'}},
            'hair and earring rows, the enums named (21, 23)')
        same(r.names, {Hair_001 = 'said Item_Hair_001_Name', Earring_001 = 'said E'}, 'name through the text reader')
        same(r.equipment.Hair_001_Part1, {Type = 5, MountingResourcePath = "SkeletalMesh'/Game/A/H07.H07'",
            AnimAssetPath = '/Game/A/H07_AnimBP.H07_AnimBP_C', MaterialGroup = 'EM_Hair_001_Part1',
            RelativeRotation = {Pitch = -90, Yaw = 0, Roll = -90}, bUseHidePonytail = false}, 'equipment row')
        same(r.materials, {{Group = 'EM_Hair_001_Part1', VariationIndex = 0, MaterialIndex = 0,
            MaterialAssetPath = "MaterialInstanceConstant'/Game/A/MI.MI'",
            IconColorAssetPath = "Texture2D'/Game/I/V0.V0'"}}, 'material row')
        same(env.loaded, {'/Game/A/MI.MI', Stock.FACE_MESH}, 'the hair group material by its plain path, the face')
        same(r.mats['/Game/A/MI.MI'], {parent = '/Game/A/Mid.Mid',
            vectors = {RootColor = {R = 0.1, G = 0.2, B = 0.3, A = 1}}, scalars = {Scatter = 0.25}}, 'the instance')
        same(r.mats['/Game/A/Mid.Mid'], {parent = MASTER .. '.MA_CH_Hair',
            vectors = {TipColor = {R = 0.5, G = 0.6, B = 0.7, A = 1}}, scalars = {}}, 'its parent')
        same(r.mats[MASTER .. '.MA_CH_Hair'], {vectors = {}, scalars = {}}, 'the master ends the chain')
        local c = Stock.items(r)['SB.Hair_001'].UserConfigs.VectorControls
        eq(#c, 2, 'root and tip through the chain')
        same(c[2].Value, {0.5, 0.6, 0.7, 1}, 'tip from the parent')
    end,

    a_missing_table_is_said_and_gives_nothing = function()
        local env, log = live()
        env.tables[Stock.TABLES[2]] = nil
        local rows, why = Stock.read(env)
        eq(rows, nil, 'no rows')
        eq(why, 'stock: /Game/Local/Data/EquipmentTable.EquipmentTable not found', 'why')
        local items, why2 = Stock.build(env)
        eq(why2, why, 'the build says why')
        local ids = {}
        for id in pairs(items) do ids[#ids + 1] = id end
        table.sort(ids)
        same(ids, {'SB.Hair_024', 'SB.Hair_025'}, 'only the cut hairs stay')
        Stock.build(env)
        eq(#log, 1, 'said once') eq(log[1], why, 'the why')
    end,

    a_material_row_with_a_missing_index_is_skipped = function()
        local env, log = live()
        local mt = env.tables[Stock.TABLES[3]]
        local good = mt:FindRow('EM_Hair_001_Part1_V0_M0')
        env.tables[Stock.TABLES[3]] = table_of({order = {'Bad', 'EM_Hair_001_Part1_V0_M0'},
            Bad = {Group = name('EM_Hair_001_Part1'), MaterialIndex = 1,
                MaterialAssetPath = name("MaterialInstanceConstant'/Game/A/Bad.Bad'")},
            EM_Hair_001_Part1_V0_M0 = good})
        local r = assert(Stock.read(env))
        eq(#r.materials, 1, 'the bad row left out')
        same(log, {'stock: EquipmentMaterialTable row Bad skipped: no Group, VariationIndex or MaterialIndex'}, 'said')
        ok(Stock.items(r)['SB.Hair_001'], 'the hair stays, no raise')
    end,

    -- Perf round 18: the catalogue in parts (Stock.item_parts): its making or one part that raises fails the read.
    a_raising_catalogue_is_a_failed_read = function()
        local env = live()
        local parts_was = Stock.item_parts
        Stock.item_parts = function() error('bad row', 0) end
        local items, why = Stock.build(env)
        Stock.item_parts = function(rows)
            local parts, its, miss = parts_was(rows)
            parts[2] = function() error('bad part', 0) end
            return parts, its, miss
        end
        local items2, why2 = Stock.build(live())
        Stock.item_parts = parts_was
        eq(why, 'stock: bad row', 'why')
        ok(items['SB.Hair_024'] and items['SB.Hair_025'] and not items['SB.Hair_001'], 'the cut hairs only')
        eq(why2, 'stock: bad part', 'a part that raises')
        ok(items2['SB.Hair_024'] and not items2['SB.Hair_001'], 'the cut hairs only again')
    end,
    -- Perf round 18 (run35d: 'the slowest unit 21 ms (items)', a 22 ms pass): the catalogue runs a unit a row (kind
    -- items), the suits a unit of their own (kind suits); a step stops between them at its budget.
    the_catalogue_runs_in_units_a_row = function()
        local env = live()
        local now = 0
        local parts_was = Stock.item_parts
        local made = 0
        Stock.item_parts = function(rows)
            local parts, its, miss = parts_was(rows)
            made = #parts
            for i, f in ipairs(parts) do parts[i] = function() now = now + 0.003; return f() end end
            return parts, its, miss
        end
        local good, why = pcall(function()
            local step = Stock.steps(env, {clock = function() return now end})
            local most, steps = 0, 0
            repeat
                local t = now
                local done = step(0.004)
                most = math.max(most, now - t)
                steps = steps + 1
            until done or steps > 200
            ok(made > 2, 'parts: ' .. made)
            ok(most < 0.007, ('no step ran two parts of 3 ms: %.3f s'):format(most))
        end)
        Stock.item_parts = parts_was
        ok(good, why)
    end,

    a_throwing_table_is_a_why = function()
        local env = live()
        env.tables[Stock.TABLES[3]].ForEachRow = function() error('boom', 0) end
        local rows, why = Stock.read(env)
        eq(rows, nil, 'no rows')
        eq(why, 'stock: /Game/Local/Data/EquipmentMaterialTable.EquipmentMaterialTable: boom', 'why')
        env.tables[Stock.TABLES[3]] = table_of({order = {}})
        rows, why = Stock.read(env)
        eq(why, 'stock: /Game/Local/Data/EquipmentMaterialTable.EquipmentMaterialTable has no rows', 'empty')
    end,

    the_cut_hairs_are_items = function()
        local items = Cut.items(live())
        local a, b = items['SB.Hair_024'], items['SB.Hair_025']
        for _, it in ipairs({a, b}) do
            eq(it.Slot, 'Hair', 'slot') eq(it.Origin, 'original', 'origin') eq(#it.Variants, 1, 'one variant')
            eq(it.Variants[1].Mesh, it.Mesh, 'variant mesh')
        end
        eq(a.DisplayName, 'Nyaaa', 'name from ItemStringTable') eq(b.DisplayName, 'Hair_025', 'row when unnamed')
        local HR = '/Game/Art/Character/PC/00_HR/'
        eq(a.Mesh, HR .. 'EVE_HR_14/EVE_HR_14.EVE_HR_14', 'mesh 24')
        eq(a.AnimationBP, HR .. 'EVE_HR_14/EVE_HR_14_AnimBP.EVE_HR_14_AnimBP_C', 'anim class 24')
        eq(a.PhysicsAsset, HR .. 'EVE_HR_14/EVE_HR_14_Physics.EVE_HR_14_Physics', 'physics 24')
        same(a.Variants[1].Materials, {HR .. 'EVE_HR_14/Materials/MI_EVE_HR_14_TypeA.MI_EVE_HR_14_TypeA',
            HR .. 'EVE_HR_11/Materials/MI_EVE_HR_11_Hairpin.MI_EVE_HR_11_Hairpin',
            HR .. 'EVE_HR_14/Materials/MI_EVE_HR_14_Emissive.MI_EVE_HR_14_Emissive',
            HR .. 'EVE_HR_14/Materials/MI_EVE_HR_14_Band.MI_EVE_HR_14_Band'}, 'materials 24')
        eq(b.Mesh, HR .. 'EVE_HR_15/EVE_HR_15.EVE_HR_15', 'mesh 25')
        eq(b.AnimationBP, HR .. 'EVE_HR_15/EVE_HR_15_AnimBP.EVE_HR_15_AnimBP_C', 'anim class 25')
        eq(b.PhysicsAsset, HR .. 'EVE_HR_15/EVE_HR_15_Physics.EVE_HR_15_Physics', 'physics 25')
        same(b.Variants[1].Materials, {HR .. 'EVE_HR_06/Material/MI_EVE_HR_06_TypeA.MI_EVE_HR_06_TypeA',
            HR .. 'EVE_HR_15/Materials/MI_EVE_HR_15.MI_EVE_HR_15',
            HR .. 'EVE_HR_15/Materials/MI_EVE_HR_15_Emissive.MI_EVE_HR_15_Emissive'}, 'materials 25')
    end,

    the_build_is_the_stock_items_and_the_cut_hairs = function()
        local env, log = live()
        local items = assert(Stock.build(env))
        ok(items['SB.Hair_001'] and items['SB.Ponytail_None'] and items['SB.Hair_024'] and items['SB.Hair_025'],
            'stock and cut')
        -- Perf round 18's line (said once a Lua load: an earlier check may have said it).
        for i = #log, 1, -1 do
            if log[i]:find('^stock: the catalogue in %d+ unit%(s%), the suits in one of their own %(perf round 18%)$') then
                table.remove(log, i)
            end
        end
        same(log, {'stock: Earring_001: no equipment row Earring_001',
            'stock: Ponytail_Long: no equipment row Hair_Default_Part2',
            'stock: Ponytail_Short: no equipment row Hair_Default_Part2_Short'}, 'rows left out are said')
        Stock.build(env)
        eq(#log, 3, 'said once')
    end,

    a_stock_hair_becomes_a_hair_item = function()
        local items = Stock.items(rows())
        local it = items['SB.Hair_001']
        eq(it.Slot, 'Hair', 'slot')
        eq(it.Origin, 'original', 'origin')
        eq(it.UniqueFitID, 'SB.Hair_001', 'id')
        eq(it.DisplayName, 'Hair 1', 'name from names')
        eq(it.Image, '/Game/UI/Hair_001.Hair_001', 'table path cut to the asset path')
        eq(#it.Variants, 4, 'variants')
        eq(it.Variants[2].Materials[1], '/Game/A/MI_H07_V1', 'variant 2 material')
        eq(it.Variants[2].Mesh, '/Game/A/H07.H07', 'variant mesh')
        eq(it.Variants[1].VariationIndex, 0) eq(it.Variants[2].VariationIndex, 1, "the game's colour number")
        eq(it.Mesh, '/Game/A/H07.H07', 'item mesh')
        eq(it.AnimationBP, '/Game/A/H07_AnimBP.H07_AnimBP_C', 'anim class')
        same(it.Rotation, {Pitch = -90, Yaw = 0, Roll = -90}, 'rotation')
        eq(it.UserConfigs, it.Variants[1].UserConfigs, 'item configs are the first variant\'s')
        for _, v in ipairs(it.Variants) do
            for _, k in ipairs(KINDS) do ok(type(v.UserConfigs[k]) == 'table', k .. ' list') end
        end
    end,

    colour_controls_only_for_hair_materials = function()
        local r = rows()
        r.materials = {
            {Group = 'EM_Hair_001_Part1', VariationIndex = 0, MaterialIndex = 0, MaterialAssetPath = '/Game/A/Pin'},
            {Group = 'EM_Hair_001_Part1', VariationIndex = 0, MaterialIndex = 1, MaterialAssetPath = '/Game/A/Hair'},
            {Group = 'EM_Hair_001_Part1', VariationIndex = 1, MaterialIndex = 0, MaterialAssetPath = '/Game/A/Pin'},
            {Group = 'EM_Hair_001_Part1', VariationIndex = 1, MaterialIndex = 1, MaterialAssetPath = '/Game/A/Dyed'},
        }
        r.mats = {['/Game/A/Pin'] = {parent = '/Game/Other/MA_Pin',
                vectors = {RootColor = {R = 9, G = 9, B = 9, A = 1}}},
            ['/Game/A/Hair'] = mat(0.1, 0.2, 0.3),
            ['/Game/A/Dyed'] = mat(0.4, 0.5, 0.6, {DyeColor = {R = 0.7, G = 0.8, B = 0.9, A = 1}})}
        local v = Stock.items(r)['SB.Hair_001'].Variants
        local c = v[1].UserConfigs.VectorControls
        eq(#c, 2, 'root and tip on the hair material only')
        eq(c[1].ParamName, 'RootColor', 'first')
        eq(c[2].ParamName, 'TipColor', 'second')
        eq(c[1].MaterialIndex, 1, 'the hair slot, not the pin')
        eq(c[2].MaterialIndex, 1, 'the hair slot, not the pin')
        same(c[1].Value, {0.1, 0.2, 0.3, 1}, 'root value')
        same(c[2].Value, {0.3, 0.2, 0.1, 1}, 'tip value')
        local d = v[2].UserConfigs.VectorControls
        eq(#d, 3, 'dye added where the instance sets it')
        eq(d[3].ParamName, 'DyeColor', 'dye')
        same(d[3].Value, {0.7, 0.8, 0.9, 1}, 'dye value')
        same(d[1].Value, {0.4, 0.5, 0.6, 1}, 'values follow the variant')
    end,

    a_one_colour_hair_keeps_its_mesh_materials = function()
        local r = rows()
        r.items.Hair_Nikke_01 = {Category = 'ESBItemCategory_Hair', Name = 'N', EquipmentAlias = 'Hair_Nikke_01_Part1',
            EquipmentAlias2 = 'None'}
        r.equipment.Hair_Nikke_01_Part1 = {MountingResourcePath = '/Game/N/N.N',
            MaterialGroup = 'EM_Hair_Nikke_01_Part1'}
        r.materials[#r.materials + 1] = {Group = 'EM_Hair_Nikke_01_Part1', VariationIndex = 0, MaterialIndex = 0,
            MaterialAssetPath = '', IconColorAssetPath = '/Game/I/N'}
        local it = Stock.items(r)['SB.Hair_Nikke_01']
        eq(#it.Variants, 1, 'one variant')
        same(it.Variants[1].Materials, {}, 'no material override')
        same(it.UserConfigs.VectorControls, {}, 'no controls while its mesh materials are not known')
    end,

    a_one_colour_hair_gets_controls_from_its_mesh = function()
        -- YoRHa (Nier) and Nikke hairs have one salon row with no material (Schizo, 27 Nov 2026: "they should all
        -- have adjustable color/scatter/gloss"): their controls come from the mesh's own materials; the mesh keeps
        -- them (no override).
        local r = rows()
        r.items.Hair_Nier_001 = {Category = 'ESBItemCategory_Hair', Name = 'Y', EquipmentAlias = 'Hair_Nier_001_Part1',
            EquipmentAlias2 = 'None'}
        r.equipment.Hair_Nier_001_Part1 = {MountingResourcePath = '/Game/Y/Y.Y',
            MaterialGroup = 'EM_Hair_Nier_001_Part1'}
        r.materials[#r.materials + 1] = {Group = 'EM_Hair_Nier_001_Part1', VariationIndex = 0, MaterialIndex = 0,
            MaterialAssetPath = ''}
        r.mesh_mats = {['/Game/Y/Y.Y'] = {[1] = '/Game/Y/MI_Y'}}
        r.mats['/Game/Y/MI_Y'] = mat(0.4, 0.3, 0.2)
        r.mats['/Game/Y/MI_Y'].scalars = {Scatter = 0.2, Roughness = 0.5}
        local it = Stock.items(r)['SB.Hair_Nier_001']
        same(it.Variants[1].Materials, {}, 'the mesh keeps its materials')
        local names = {}
        for _, c in ipairs(it.UserConfigs.VectorControls) do names[#names + 1] = c.ParamName end
        same(names, {'RootColor', 'TipColor'}, 'root and tip from the mesh material')
        local s = it.UserConfigs.ScalarControls
        eq(#s, 2, 'scatter and roughness')
        eq(s[1].ParamName, 'Roughness') eq(s[1].Value, 0.5) eq(s[1].MaterialIndex, 0)
        eq(s[2].ParamName, 'Scatter') eq(s[2].Value, 0.2)
        ok(s[2].Min <= 0 and s[2].Max >= 1, 'a range around its value')
    end,

    slots_of_one_value_share_their_controls = function()
        -- A hair whose slots carry the same values (YoRHa's four) lists each control once, for all those slots
        -- (Schizo's video of 27 Nov 2026); a slot with another value keeps its own control, so no default changes.
        local r = rows()
        r.mats['/Game/A/MI_H07_V0'] = mat(0.1, 0.2, 0.3)
        r.mats['/Game/A/MI_H07_V0'].scalars = {Brightness = 0.7}
        r.mats['/Game/A/MI_H07_V0b'] = mat(0.1, 0.2, 0.3)
        r.mats['/Game/A/MI_H07_V0b'].scalars = {Brightness = 0.7}
        r.mats['/Game/A/MI_H07_V0c'] = mat(0.9, 0.2, 0.3)
        r.mats['/Game/A/MI_H07_V0c'].scalars = {Brightness = 0.7}
        local configs = Stock.hair_controls({'/Game/A/MI_H07_V0', '/Game/A/MI_H07_V0b', '/Game/A/MI_H07_V0c'},
            r.mats, function() end)
        local roots, bright = {}, {}
        for _, c in ipairs(configs.VectorControls) do
            if c.ParamName == 'RootColor' then roots[#roots + 1] = c end
        end
        for _, c in ipairs(configs.ScalarControls) do
            if c.ParamName == 'Brightness' then bright[#bright + 1] = c end
        end
        eq(#roots, 2, 'root colour: one for the two alike slots, one for the other')
        same(roots[1].MaterialIndices, {0, 1}, 'the alike slots') eq(roots[2].MaterialIndex, 2, 'its own slot')
        eq(#bright, 1, 'brightness once') same(bright[1].MaterialIndices, {0, 1, 2}, 'on all three slots')
    end,

    technical_numbers_are_left_out = function()
        -- Only a hair's main numbers are controls: MipBias, MaskedAlpha, EdgeMask*, Occlusion* and the like crowded
        -- the options page (Schizo's screenshot of 27 Nov 2026).
        local r = rows()
        local m = mat(0.1, 0.2, 0.3, {SpecularColor = {R = 1, G = 1, B = 1, A = 1}})
        m.scalars = {Brightness = 0.7, MipBias = -1, MaskedAlpha = 1, EdgeMaskMin = 9.6, OcclusionAmtRoot = 0,
            LowQualityScatter = 0.2, Specular = 0.5}
        r.mats['/Game/A/MI_H07_V0'] = m
        local sc = {}
        for _, x in ipairs(Stock.items(r)['SB.Hair_001'].Variants[1].UserConfigs.ScalarControls) do
            sc[#sc + 1] = x.ParamName
        end
        same(sc, {'Brightness', 'Specular'}, 'only the main numbers')
        local vec = {}
        for _, x in ipairs(Stock.items(r)['SB.Hair_001'].Variants[1].UserConfigs.VectorControls) do
            vec[#vec + 1] = x.ParamName
        end
        same(vec, {'RootColor', 'TipColor'}, 'the hair colours: root and tip only')
    end,

    every_parameter_the_instance_sets_is_a_control = function()
        -- Every colour and number a hair's material instance sets (not its master's own) is a control: scatter,
        -- brightness and the like, not only root and tip. Layout vectors (ClipMask...) are left out.
        local r = rows()
        local m = mat(0.1, 0.2, 0.3, {DyeColor = {R = 0.7, G = 0.8, B = 0.9, A = 1},
            ClipMaskPlane = {R = 1, G = 0, B = 0, A = 0}})
        m.scalars = {Brightness = 0.381, Scatter = 0.076, RandomHueVariation = -1.345}
        r.mats['/Game/A/MI_H07_V0'] = m
        local c = Stock.items(r)['SB.Hair_001'].Variants[1].UserConfigs
        local vec = {}
        for _, x in ipairs(c.VectorControls) do vec[#vec + 1] = x.ParamName end
        same(vec, {'RootColor', 'TipColor', 'DyeColor'}, 'colours: root, tip, then dye; no layout vector')
        local sc = {}
        for _, x in ipairs(c.ScalarControls) do sc[#sc + 1] = x.ParamName end
        same(sc, {'Brightness', 'Scatter'}, 'every main number it sets, by name')
        for _, x in ipairs(c.ScalarControls) do
            ok(x.Min <= x.Value and x.Value <= x.Max, x.ParamName .. ' within its range')
        end
    end,

    stock_ponytails_have_their_own_glyphs = function()
        local items = Stock.items(rows())
        eq(items['SB.Ponytail_Long'].Glyph, 'ponytail_long') eq(items['SB.Ponytail_Short'].Glyph, 'ponytail_short')
        eq(items['SB.Ponytail_None'].Glyph, 'ponytail_none')
    end,

    -- Nothing in the earring or face accessory slot (a preset of an empty SB slot): no mesh, listed nowhere.
    empty_earring_and_face_accessory_fits = function()
        local items = Stock.items(rows())
        for id, slot in pairs({[Stock.EARRING_NONE] = 'EarringL', [Stock.FACE_NONE] = 'Glasses'}) do
            local it = items[id]
            ok(it, id)
            eq(it.Slot, slot, id) eq(it.Mesh, '', id) eq(it.Variants[1].Mesh, '', id) eq(it.Unlisted, true, id)
            eq(it.Origin, 'original', id)
        end
        eq(Stock.EARRING_NONE, 'SB.EarringL_None') eq(Stock.FACE_NONE, 'SB.Glasses_None')
    end,
    stock_ponytails_follow_their_hair = function()
        local items = Stock.items(rows())
        eq(items['SB.Hair_001'].Ponytail, 'SB.Ponytail_Long', 'the hair brings the long ponytail')
        eq(items['SB.Hair_001'].HidePonytail, false, 'not hidden')
        local long, short = items['SB.Ponytail_Long'], items['SB.Ponytail_Short']
        eq(long.Slot, 'Ponytail', 'slot')
        eq(long.Mesh, '/Game/A/Pony.Pony', 'long mesh')
        eq(short.Mesh, '/Game/A/PonyShort.PonyShort', 'short mesh, class wrapper cut')
        eq(#long.Variants, 4, 'long variants')
        eq(#short.Variants, 4, 'short variants')
        eq(long.Variants[3].Materials[1], '/Game/A/MI_Tail_V2', 'group of the default ponytail')
        eq(items['SB.Ponytail_None'].Variants[1].Mesh, '', 'none has no mesh')
        eq(items['SB.Ponytail_None'].Slot, 'Ponytail', 'none slot')
    end,

    a_hair_with_no_ponytail_hides_it = function()
        local r = rows()
        r.items.Hair_002 = {Category = 'ESBItemCategory_Hair', Name = 'B', EquipmentAlias = 'Hair_002_Part1',
            EquipmentAlias2 = 'None'}
        r.items.Hair_003 = {Category = 'ESBItemCategory_Hair', Name = 'C', EquipmentAlias = 'Hair_003_Part1',
            EquipmentAlias2 = 'Hair_003_Part2'}
        r.equipment.Hair_002_Part1 = {MountingResourcePath = '/Game/B/B.B', MaterialGroup = 'G2'}
        r.equipment.Hair_003_Part1 = {MountingResourcePath = '/Game/C/C.C', MaterialGroup = 'G3',
            bUseHidePonytail = true}
        local items = Stock.items(r)
        for _, id in ipairs({'SB.Hair_002', 'SB.Hair_003'}) do
            eq(items[id].HidePonytail, true, id .. ' hides')
            eq(items[id].Ponytail, nil, id .. ' brings none')
        end
    end,

    a_colour_the_instance_leaves_out_comes_from_its_parents = function()
        local r = rows()
        r.materials = {{Group = 'EM_Hair_001_Part1', VariationIndex = 0, MaterialIndex = 0,
            MaterialAssetPath = '/Game/A/Child'}}
        r.mats = {['/Game/A/Child'] = {parent = '/Game/A/Mid', vectors = {RootColor = {R = 1, G = 2, B = 3, A = 1}}},
            ['/Game/A/Mid'] = {parent = MASTER .. '.MA_CH_Hair', vectors = {}},
            [MASTER] = {vectors = {TipColor = {R = 0.5, G = 0.6, B = 0.7, A = 1}}}}
        local function hair_lines(missing)
            local out = {}
            for _, l in ipairs(missing) do if l:find('^Hair') then out[#out + 1] = l end end
            return out
        end
        local items, missing = Stock.items(r)
        local c = items['SB.Hair_001'].UserConfigs.VectorControls
        eq(#c, 2, 'both controls')
        same(c[1].Value, {1, 2, 3, 1}, 'root from the instance')
        same(c[2].Value, {0.5, 0.6, 0.7, 1}, 'tip from the master')
        same(hair_lines(missing), {}, 'nothing lost')
        r.mats[MASTER] = nil
        items, missing = Stock.items(r)
        c = items['SB.Hair_001'].UserConfigs.VectorControls
        eq(#c, 1, 'no tip without a value')
        eq(c[1].ParamName, 'RootColor', 'root stays')
        same(hair_lines(missing), {'Hair_001: no TipColor on /Game/A/Child or its parents'}, 'said once')
    end,

    stock_earrings_and_glasses_are_head_items = function()
        local items, missing = Stock.items(rows())
        local e, g = items['SB.Earring_001'], items['SB.FaceAccessory_001']
        eq(e.Slot, 'EarringL', 'earring slot') eq(g.Slot, 'Glasses', 'glasses slot')
        eq(e.Origin, 'original', 'origin') eq(e.UniqueFitID, 'SB.Earring_001', 'id')
        eq(e.Mesh, '/Game/E/E1.E1', 'class wrapper cut') eq(e.Variants[1].Mesh, e.Mesh, 'variant mesh')
        eq(e.AnimationBP, '/Game/E/E1_AnimBP.E1_AnimBP_C', 'earrings carry their anim class')
        eq(g.AnimationBP, nil, 'glasses have none')
        eq(e.DisplayName, 'Ring', 'name from names') eq(g.DisplayName, 'FaceAccessory_001', 'row when unnamed')
        eq(e.Image, '/Game/UI/Earring_001.Earring_001', 'icon path') eq(e.HidePonytail, false, 'no ponytail change')
        same(e.Variants[1].Materials, {}, 'the mesh keeps its materials')
        same(missing, {}, 'nothing lost')
    end,

    accessory_controls_are_the_look_changing_values_of_their_master = function()
        local items = Stock.items(rows())
        local c = items['SB.Earring_001'].UserConfigs
        local v, s = {}, {}
        for _, x in ipairs(c.VectorControls) do v[#v + 1] = x.ParamName end
        for _, x in ipairs(c.ScalarControls) do s[#s + 1] = x.ParamName end
        same(v, {'MetalTint', 'GemTint'}, 'allow-listed colours it sets, not Flakecolor')
        same(s, {'Brightness'}, 'allow-listed numbers it sets (FlakeIntencity is not one)')
        eq(c.VectorControls[1].MaterialIndex, 0, 'slot') same(c.VectorControls[1].Value, {1, 0.5, 0.4, 1}, 'value')
        local g = items['SB.FaceAccessory_001'].UserConfigs
        local gv, gs = {}, {}
        for _, x in ipairs(g.VectorControls) do gv[#gv + 1] = x.ParamName .. '@' .. x.MaterialIndex end
        for _, x in ipairs(g.ScalarControls) do gs[#gs + 1] = x.ParamName .. '@' .. x.MaterialIndex end
        same(gv, {'GlassColor In@1'}, 'the lens colour on slot 1 (MA_ACC_Glass)')
        same(gs, {'Metallic@0', 'GlobalRoughness@0', 'Opacity Out@1'}, 'frame and lens numbers, not HDR_Intensity')
        local m = g.ScalarControls[1]
        ok(m.Min <= m.Value and m.Value <= m.Max, 'a range around the value')
    end,

    an_accessory_with_no_equipment_row_is_left_out_and_said = function()
        local r = rows()
        r.equipment.Earring_001 = nil
        r.items.FaceAccessory_002 = {Category = 'ESBItemCategory_FaceAccessory', Name = 'h',
            EquipmentAlias = 'None'}
        local items, missing = Stock.items(r)
        eq(items['SB.Earring_001'], nil, 'left out')
        eq(items['SB.FaceAccessory_002'], nil, 'no alias, left out')
        same(missing, {'Earring_001: no equipment row Earring_001', 'FaceAccessory_002: no equipment alias'}, 'said')
    end,

    the_stock_eyes_are_colours_on_the_face_mesh = function()
        local it = Stock.items(rows())['SB.Eyes_Own']
        eq(it.Slot, 'Eyes', 'slot') eq(it.Origin, 'original', 'origin') eq(it.UniqueFitID, 'SB.Eyes_Own', 'id')
        eq(it.Mesh, '', 'no mesh swap') eq(it.Variants[1].Mesh, '', 'variant too')
        local c = it.UserConfigs
        local v, s = {}, {}
        for _, x in ipairs(c.VectorControls) do v[#v + 1] = x.ParamName .. '@' .. x.MaterialIndex end
        for _, x in ipairs(c.ScalarControls) do s[#s + 1] = x.ParamName .. '@' .. x.MaterialIndex end
        same(v, {'IrisHueTint@4', 'ScleraTint@4', 'BaseColour@7'}, 'iris and sclera on slot 4, brow on 7')
        same(s, {'IrisHueShift@4', 'IrisBrightness@4'}, 'the numbers the eye sets')
        same(c.VectorControls[1].Value, {0.65, 0.6, 1, 1}, 'the material value')
        eq(it.Variants[1].UserConfigs, c, 'on its variant too')
    end,

    eyes_without_their_face_materials_keep_the_item_and_say_so = function()
        local r = rows()
        r.mesh_mats[Stock.FACE_MESH] = nil
        local it, missing = Stock.items(r)
        ok(it['SB.Eyes_Own'] ~= nil, 'the item stays')
        same(it['SB.Eyes_Own'].UserConfigs.VectorControls, {}, 'no controls')
        eq(#missing, 2, 'both slots said')
    end,

    the_reader_loads_the_face_and_accessory_meshes = function()
        local env = live()
        local r = assert(Stock.read(env))
        eq(r.mats['/Game/F/MI_Eye.MI_Eye'].scalars.IrisBrightness, 5, 'the eye material read')
        same(r.mesh_mats[Stock.FACE_MESH][5], '/Game/F/MI_Eye.MI_Eye', 'slot 4, one-based')
        local items = Stock.items(r)
        eq(items['SB.Eyes_Own'].UserConfigs.VectorControls[3].ParamName, 'BaseColour', 'from the live reads')
    end,

    a_hair_row_with_no_alias_is_reported = function()
        local r = rows()
        r.items.Hair_009 = {Category = 'ESBItemCategory_Hair', Name = 'Z', EquipmentAlias = 'None'}
        local items, missing = Stock.items(r)
        eq(items['SB.Hair_009'], nil, 'left out')
        same(missing, {'Hair_009: no equipment alias'}, 'said')
    end,

    rows_with_missing_parts_are_left_out = function()
        local r = rows()
        r.items.Hair_Nikke_02 = {Category = 'ESBItemCategory_Hair', Name = 'N2', EquipmentAlias = 'Hair_Nikke_02_Part1',
            EquipmentAlias2 = 'None'}
        local items, missing = Stock.items(r)
        eq(items['SB.Hair_Nikke_02'], nil, 'left out')
        same(missing, {'Hair_Nikke_02: no equipment row Hair_Nikke_02_Part1'}, 'said')
        ok(items['SB.Hair_001'] ~= nil, 'the rest stays')
    end,
}

run('stock_test', tests)
