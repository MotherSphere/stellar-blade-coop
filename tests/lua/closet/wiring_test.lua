-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's wiring (closet/wiring.lua) over stub parts: coop off stops each part under a guard of its own, so a part
-- whose stop raises never skips the others. The dress refuses while SBO's own state holds EVE's body, read through its
-- modules' exports.
local run = dofile('tests/lua/closet/run.lua')
local Loader = require('main.loader')

-- UE4SS v4.0.0 refuses each of its functions called on a coroutine thread (run34 12:44:07: print in the coroutine of
-- perf round 14 raised '[process_lua_function] The lua state ... has no instance inside lua_instances unordered map').
local function ue4ss(f)
    return function(...)
        local _, main = coroutine.running()
        if not main then
            error('[process_lua_function] The lua state has no instance inside lua_instances unordered map', 2)
        end
        return f(...)
    end
end

-- Each part a stub whose stop is counted; raising: the parts whose stop raises; real: the closet modules not stubbed
-- (given.rows_out: what the Rows stub gives); fields: M's fields at new (folder, VERSION).
local function wire(raising, real, fields)
    local stopped, logged, given = {}, {}, {}
    local function part(name)
        return {tick = function()
            if given.ticked then given.ticked[#given.ticked + 1] = name end
            if given.on_tick and given.on_tick[name] then given.on_tick[name]() end
        end, stop = function()
            stopped[#stopped + 1] = name
            if raising[name] then error(name .. ' raised') end
        end}
    end
    local stubs = {
        ['closet.dress'] = {new = function(o)
            given.dress = o
            local d = part('dress'); d.installed = function() end; d.choices = function() return {} end
            d.held = function() return given.held == true end
            return d
        end},
        ['closet.head.wear'] = {new = function(o)
            given.head = o
            local h = part('head'); h.ponytail = function() return 'SB.Ponytail_Long' end
            h.held = function() return given.head_held == true end
            h.parts_tick = function() if given.ticked then given.ticked[#given.ticked + 1] = 'head parts' end end
            return h
        end},
        ['closet.equip.studio'] = {new = function(o)
            given.studio = o
            local p = part('studio')
            given.studio_part = p
            p.show, p.forget = function() return true end, function() end
            p.lily_worn = function() end
            p.comrade_worn = function(k) return k .. '.fit' end
            return p
        end},
        ['closet.equip.list'] = {new = function(o)
            given.list = o
            local p = part('list')
            local tick = p.tick
            given.list_part = p
            p.tick = function() return tick() end
            p.hovered, p.worn_alias = function() return nil, -1 end, function() end
            return p
        end},
        ['closet.equip.salon'] = {new = function(o)
                given.salon = o
                local p = part('salon')
                p.shown = function() return given.salon_up == true end
                p.reicon = function(...) given.reicon = {...} end
                return p
            end,
            find = function()
                given.finds = (given.finds or 0) + 1
                if given.find_why then return nil, given.find_why end
                return 'grid'
            end},
        ['closet.equip.icons'] = {new = function(o)
            given.icons = o
            return {row = function() end, waiting = function() return given.waiting or 0 end,
                preload_next = function() given.icon_preloads = (given.icon_preloads or 0) + 1; return false end,
                drop = function(file) given.dropped = file end,
                pass = function() given.passes = (given.passes or 0) + 1 end,
                path = function(file) given.pathed = file; return 'path', 'tex' end,
                frame_next = function()
                    given.framed = (given.framed or 0) + 1
                    given.waiting = given.waiting - 1
                    return 'fit' .. given.framed, 'path', 'tex'
                end}
        end},
        ['closet.equip.rows'] = {FILTERS = {'all', 'custom'}, SLOTS = {suit = {'FullOutfit'}},
            list = function(model, kind, o)
                given.rows = {model = model, kind = kind, o = o}; return given.rows_out or {} end},
        ['closet.ui.model'] = {new = function(o)
            given.model = o
            return {whole = function(fit) return {{fit = fit}} end}
        end},
        -- The online page the closet's pages show on: its options in given.page_opts, removes counted.
        ['ui.kit.online_page'] = {new = function(o)
            given.page_opts = o
            local function none() end
            return {build = function(m) -- Its canvas added once to the master's root, as online_page's build.
                    if not given.canvas then
                        given.canvas = {RemoveFromParent = function() given.removed = (given.removed or 0) + 1 end}
                        m.WidgetTree.RootWidget:AddChildToCanvas(given.canvas)
                    end
                    return true
                end, show = function(on) given.page_up = on end, tick = none,
                click = function() given.clicks = (given.clicks or 0) + 1 end,
                nav = function(w) given.navs = (given.navs or '') .. w .. ' ' end,
                off = function() return false end, forget = none}
        end},
        ['closet.head.stock'] = {build = function() return {} end, env = function() end, loc_key = function() end,
            steps = function() return function() return true, {} end, {steps = 1, units = 0, slowest = 0} end},
        ['closet.pin'] = {new = function() return {} end},
        ['closet.options'] = {FILE = 'o', new = function() return part('options') end},
        ['closet.presets'] = {FILE = 'p', BACKUP = 'p1', new = function(o) given.presets = o; return {} end},
        ['closet.colour'] = {FILE = 'c', new = function() return part('colour') end},
        ['closet.comrade_world'] = {characters = function(pass)
            given.world_pass = pass
            return function() return 'one walk a pass' end
        end, turns = function(pass)
            given.turn_pass = pass
            return function() return 'one comrade a pass' end
        end, new = function(o)
            given.worlds = given.worlds or {}
            given.worlds[o.kind] = o
            local w = part(o.kind .. ' world')
            w.learn = function(m) given.learnt = (given.learnt or '') .. o.kind .. '=' .. m .. ' ' end
            w.seek = function() given.sought = (given.sought or '') .. o.kind .. ' ' end
            return w
        end},
        ['closet.tints'] = {world = function(o)
            given.world_tint = o
            local p = part('world tint')
            p.unpaint = function() given.unpainted = (given.unpainted or 0) + 1 end
            return p
        end},
        ['closet.shape'] = {FILE = 's', new = function() return part('shape') end},
        ['closet.ui.probe'] = {new = function() return part('probe') end},
        ['closet.thumbs'] = {FILE = 't', new = function(o) given.thumbs = o; return part('thumbs') end},
        -- The read in steps: given.step_done ends it at the next step (a load check: given.report).
        ['closet.packs'] = {FORMAT = 7, new = function(o)
            given.packs = o
            return {scan = function() given.scans = (given.scans or 0) + 1 end,
                begin = function(check, quiet)
                    given.begun, given.check, given.quiet = (given.begun or 0) + 1, check, quiet
                end,
                step = function()
                    given.steps = (given.steps or 0) + 1
                    if given.step_done then return true, {}, given.report or {read = 1, indexed = 0, removed = 0} end
                    return false
                end}
        end},
        ['closet.fits'] = {use = function() end,
            use_steps = function() return function() given.merges = (given.merges or 0) + 1; return true end end,
            get = function(id) return ({['c.suit'] = {Slot = 'FullOutfit'}})[id] end},
        ['closet.commands'] = {new = function(o) given.commands = o; return {} end},
        ['core.pak_gate'] = {paks_of = function() end},
        ['core.link'] = {files = {}},
    }
    for name in pairs(real or {}) do stubs[name] = nil end
    given.dress_mod = stubs['closet.dress']
    for name, stub in pairs(stubs) do package.loaded[name] = stub end
    package.loaded['closet.wiring'] = nil
    local M = {print = ue4ss(function(m) given.printed = given.printed or {}; given.printed[#given.printed + 1] = m end)}
    for k, v in pairs(fields or {}) do M[k] = v end
    function M.guarded(name, f, ...)
        local good, why = pcall(f, ...)
        if not good then logged[#logged + 1] = name .. ': ' .. tostring(why) end
    end
    local wiring = require('closet.wiring')
    wiring.new(M)
    M.link, M.kit = {store = function() end}, {}
    wiring.build.equip(M, {})
    -- Every part runs at each tick of the page (tests/lua/closet/equip/page_test.lua checks the first show's spread).
    package.loaded['closet.equip.page'].WARM = 0
    for name in pairs(stubs) do package.loaded[name] = nil end
    return M, stopped, logged, given
end

local function contains(list, x)
    for _, v in ipairs(list) do if v == x then return true end end
    return false
end

-- The Equipment page shows while paused (pause menu tab 1): one closet tick lets the salon's walk run after it.
local function arm(M, master)
    M.pause_tab = {master = function() return master or {} end}
    M.kit.paused = function() return true end
    M.pause_page = function() return 1 end
    M.closet.tick()
end

local ALL = {'dress', 'head', 'options', 'lily world', 'adam world', 'drone world', 'world tint', 'colour', 'shape', 'probe', 'thumbs', 'list', 'salon', 'studio'}

local tests = {
    -- A preset is a snapshot of the dress's choices and the options, colour and shape layers: made after them, given
    -- them; the older file's copy goes to its own store.
    presets_get_every_layer = function()
        local M, _, _, given = wire({})
        eq(given.presets.colour, M.closet_colour, 'the colour layer') eq(given.presets.shape, M.closet_shape)
        eq(given.presets.options, M.closet_options) eq(given.presets.dress, M.closet)
        ok(given.presets.colour ~= nil and given.presets.shape ~= nil, 'built before the presets')
        eq(given.presets.ponytail(), 'SB.Ponytail_Long', "the head part's ponytail read")
    end,
    coop_off_stops_every_part = function()
        local M, stopped, logged = wire({})
        M.closet.stop()
        same(stopped, ALL, 'every part, in order') same(logged, {}, 'nothing raised')
    end,
    a_stop_that_raises_never_skips_the_others = function()
        local M, stopped, logged = wire({dress = true, options = true})
        M.closet.stop()
        same(stopped, ALL, 'every part stopped')
        eq(#logged, 2, 'both errors logged')
        ok(logged[1]:find('^closet: .*dress raised'), logged[1])
        ok(logged[2]:find('^closet options: .*options raised'), logged[2])
    end,
    -- The bike ride (the runtime's riding), the Doro look, the rifle out, an emote, a coop wear suit (eve/wear.lua's
    -- worn() leaves a hair alone out): each one's key (closet.refused) and its words, for the dress. Off modules' stubs
    -- hold nothing.
    sbo_state_that_holds_her_body_refuses = function()
        local M, _, _, given = wire({})
        M.riding = function() return false end
        M.doro, M.gun, M.emote, M.wear = Loader.STUB, Loader.STUB, Loader.STUB, Loader.STUB
        eq(given.dress.busy(), nil, 'off modules hold nothing')
        local on = {}
        M.riding = function() return on.bike end
        M.doro = {active = function() return on.doro end}
        M.gun = {out = function() return on.rifle end}
        M.emote = {active = function() return on.emote end}
        M.wear = {worn = function() return on.wear end}
        eq(given.dress.busy(), nil, 'none on')
        for _, key in ipairs({'bike', 'doro', 'rifle', 'emote', 'wear'}) do
            on = {[key] = true}
            local got, why = given.dress.busy()
            eq(got, key, key) eq(type(why), 'string', key .. ': its words')
            if key == 'wear' then ok(why:find('coop wear off suit', 1, true), why) end
        end
    end,
    -- The SBO menu's Closet row (M.closet_open, ui/kit/hub_online.lua's has.closet): shown answers true while the closet
    -- is on and nil once coop off's M.closet.stop ran, so the row goes.
    closet_open_is_exported = function()
        local M = wire({})
        eq(M.closet_open.shown(), true, 'closet on: the row shows')
        ok(contains(require('closet.wiring').exports, 'closet_open'), 'listed in exports')
        M.closet.stop()
        eq(M.closet_open.shown(), nil, 'stopped: no row')
    end,
    -- The F5 Closet tab is gone: the Closet row opens the pause menu's Equipment page instead.
    no_closet_tab = function()
        local M = wire({})
        eq(M.closet_tab, nil, 'no Closet tab after new')
        ok(not contains(require('closet.wiring').exports, 'closet_tab'), 'not in exports')
    end,
    -- The old F5 Closet screen is gone: no closet_menu export.
    no_closet_menu = function()
        local M = wire({})
        eq(M.closet_menu, nil, 'no closet menu after new')
        ok(not contains(require('closet.wiring').exports, 'closet_menu'), 'not in exports')
    end,
    -- The pack catalogue is read in steps from the first closet tick (perf round, feature 2). The Equipment page that
    -- shows before the read ended reads it at once (our rows list the packs' outfits), once.
    the_equipment_page_reads_the_packs_once = function()
        local M, _, _, given = wire({})
        eq(given.scans, nil, 'no scan at new') eq(given.begun, nil, 'no read at new')
        arm(M)
        eq(given.begun, 1, 'the first tick begins the read') eq(given.steps, 1, 'one step')
        eq(given.scans, 1, 'the Equipment page: the read ended at once')
        M.closet.tick()
        eq(given.scans, 1, 'not again') eq(given.steps, 1, 'no more steps')
    end,
    -- The dress's restore and the world Lily wait (false) while the read goes on; at its end in a world the stock is
    -- read and the catalogue merged, then they get true. Each later rise of our HUD (a save load) begins the load check.
    the_packs_read_in_steps_then_a_load_check_at_each_load = function()
        local M, _, _, given = wire({})
        eq(given.dress.packs(true), false, 'the restore waits') eq(given.begun, 1, 'its ask begins the read')
        M.closet.tick()
        eq(given.dress.packs(true), false, 'still going') eq(given.steps, 1)
        given.step_done = true
        M.closet.tick()
        eq(given.dress.packs(true), false, 'the packs done, the stock waits for a world')
        M.hud_shown = true
        M.closet.tick()
        eq(given.dress.packs(true), false, 'the preload in a world, the read at the next pass (perf round 15)')
        M.closet.tick()
        eq(given.dress.packs(true), false, 'the stock read in a world, the merge at the next pass (perf round 14)')
        -- Perf round 18 (run35d: the merge and the restore's preload ask in one 22 ms pass): the merge in steps
        -- (Fits.use_steps); the dress's wait in the pass the merge ended gets false, the next call true.
        local in_pass = nil
        given.on_tick = {dress = function() in_pass = given.dress.packs(true) end}
        M.closet.tick()
        given.on_tick = nil
        eq(given.merges, 1, 'merged in steps') eq(in_pass, false, 'no restore in the merge pass')
        ok(given.printed[#given.printed]:find('closet packs: merged in 1 pass(es) (perf round 18)', 1, true))
        eq(given.dress.packs(true), true, 'merged in a world') eq(given.scans, nil, 'never read at once')
        M.hud_shown = false
        M.closet.tick()
        M.hud_shown = true
        M.closet.tick()
        eq(given.begun, 2, 'a load: the check begun') eq(given.check, true, 'as the load check')
        eq(given.dress.packs(true), true, 'the catalogue stays while the check goes on')
        ok(given.packs.size, 'the loader can size a pack')
        -- Perf round 14: the restore's async preload route; with no EVE (no controller here) none, worn at once.
        eq(given.dress.preload({'/Game/X.X'}), nil, 'no EVE: no preload')
    end,
    -- Perf round 15 (run34: perf round 14's coroutine stopped: UE4SS refused print on its thread, each of its calls
    -- there raised, the tables were never read): the stock read runs Stock.steps' units on the game thread, one 5 ms
    -- load a pass at most, the merge in a pass of its own, then the restore gets true. The fake engine and print raise
    -- on a coroutine thread, as UE4SS does.
    the_stock_read_runs_in_steps_with_no_coroutine = function()
        local Stock = require('closet.head.stock')
        local env_of = Stock.env
        local loads, per_pass = 0, {}
        local function name(x) return {ToString = ue4ss(function() return x end)} end
        local function dt(rows)
            return {ForEachRow = ue4ss(function(_, fn) for _, k in ipairs(rows.order) do fn(name(k)) end end),
                FindRow = ue4ss(function(_, k) return rows[k] end)}
        end
        local tables = {
            [Stock.TABLES[1]] = dt({order = {'Hair_001'}, Hair_001 = {Category = 21, Name = name('Hair one'),
                EquipmentAlias = name('Hair_001_Part1'), EquipmentAlias2 = name('None')}}),
            [Stock.TABLES[2]] = dt({order = {'Hair_001_Part1'}, Hair_001_Part1 = {Type = 5,
                MountingResourcePath = name('/Game/A/H.H'), AnimAssetPath = name('None'),
                MaterialGroup = name('EM_H'), bUseHidePonytail = false}}),
            [Stock.TABLES[3]] = dt({order = {'EM_H_V0'}, EM_H_V0 = {Group = name('EM_H'), VariationIndex = 0,
                MaterialIndex = 0, MaterialAssetPath = name('/Game/A/MI_H.MI_H')}}),
        }
        local routes = {}
        Stock.env = function(log, _, async)
            routes[#routes + 1] = async or false
            return {log = log, find = ue4ss(function(p) return tables[p] end),
                text = ue4ss(function(v) if type(v) == 'string' then return nil end return v:ToString() end),
                load = ue4ss(function()
                    local t = os.clock()
                    while os.clock() - t < 0.005 do end -- A load of 5 ms (none gives an object).
                    loads = loads + 1
                end)}
        end
        local good, why = pcall(function()
            local M, _, logged, given = wire({}, {['closet.head.stock'] = true})
            given.step_done = true
            M.closet.tick()
            M.hud_shown = true
            for i = 1, 40 do
                local before = loads
                M.closet.tick()
                per_pass[i] = loads - before
                if given.dress.packs(true) then break end
            end
            eq(given.dress.packs(true), true, 'merged')
            for i, n in ipairs(per_pass) do ok(n <= 1, 'pass ' .. i .. ': ' .. n .. ' loads') end
            eq(loads, 9, "the hair's material, the face mesh, the cut hairs' 7 materials")
            eq(per_pass[#per_pass], 0, 'the merge in a pass of its own')
            local said, items = 0, nil
            for _, l in ipairs(given.printed or {}) do
                ok(not l:find('stopped', 1, true), l)
                local n = l:match('stock: read in %d+ ms: 0 find%(s%) through object_at, 0 by the walk %(review of '
                    .. '01c37afe%), (%d+) item%(s%), in %d+ pass%(es%) of %d+ unit%(s%), the longest %d+ ms, the '
                    .. 'slowest unit %d+ ms %(%a+%) %(perf round 15: no coroutine%)')
                if n then said, items = said + 1, tonumber(n) end
            end
            eq(said, 1, 'one line with the passes and units')
            ok(items and items > 3, 'the stock hair, the stock ponytails, the cut hairs: ' .. tostring(items))
            -- Perf round 19: the read in steps asks a path gone since its preload async again (no EVE here: none).
            eq(#routes, 1, 'one env for the read')
            local r = routes[1]
            ok(r and type(r.ask) == 'function' and type(r.loaded) == 'function' and r.wait > 0, 'its async route')
            eq(r.loaded('/Game/X.X'), nil, 'no pawn for the soft path: cannot be told')
            local again = 0
            for _, l in ipairs(given.printed or {}) do
                if l:find('; 0 path(s) gone since the preload asked async again, the slowest unit on ', 1, true) then
                    again = again + 1
                end
            end
            eq(again, 1, 'the line says how many were asked again')
            same(logged, {}, 'no part raised')
        end)
        Stock.env = env_of
        ok(good, why)
    end,
    -- Perf round 19 (run36a 18:16:04-09: an install's new mod version made closet-index.txt another version's, 155
    -- packs parsed again): the index is keyed by the pack parser's format (closet/packs.lua's Packs.FORMAT), never by
    -- the mod's version.
    the_index_is_keyed_by_the_parser_format = function()
        local was = package.loaded['closet.cache.index']
        local made
        package.loaded['closet.cache.index'] = {new = function(o) made = o; return {} end, write_file = function() end}
        local good, why = pcall(function()
            wire({}, nil, {folder = 'MOD', VERSION = '9.9.9'})
            ok(made, 'an index with a folder')
            eq(made.version, 'parser 7', "the stub's Packs.FORMAT")
        end)
        package.loaded['closet.cache.index'] = was
        ok(good, why)
    end,
    -- Perf round 15 (run34: 'stock 90.0, packs 92.0' in the pass of the preload's last poll, the read's first step
    -- added to it): the read's first step comes a pass after the preload ended; a load in between asks the preload
    -- again.
    the_stock_read_begins_a_pass_after_the_preload = function()
        local was = package.loaded['closet.head.stock']
        local steps = 0
        package.loaded['closet.head.stock'] = {loc_key = function() end, env = function() return {} end,
            steps = function()
                return function() steps = steps + 1; return steps >= 2, {} end, {steps = steps, units = 1, slowest = 0}
            end}
        local good, why = pcall(function()
            local M, _, _, given = wire({}, {['closet.head.stock'] = true})
            given.step_done = true
            M.closet.tick()
            M.hud_shown = true
            M.closet.tick()
            eq(steps, 0, 'the preload ended (no route here): no read in its pass')
            M.closet.tick()
            eq(steps, 1, 'the read a pass after')
            M.hud_shown = false
            M.closet.tick()
            M.hud_shown = true
            M.closet.tick()
            eq(steps, 1, 'a load between: the preload again first')
            M.closet.tick()
            eq(steps, 2, 'then the read')
            local said = 0
            for _, l in ipairs(given.printed or {}) do
                if l:find('closet stock: the read begins a pass after the preload ended (perf round 15)', 1, true) then
                    said = said + 1
                end
            end
            eq(said, 2, 'said at each preload end')
        end)
        package.loaded['closet.head.stock'] = was
        ok(good, why)
    end,
    -- Review of 01c37afe: the stock read's env finds through core/unreal.lua's object_at (the soft path, a name-hash
    -- find), the walk (StaticFindObject) only where object_at cannot tell; one line gives the read's time and routes.
    the_stock_read_finds_by_the_soft_path = function()
        local U = require('core.unreal')
        local object_at, walk = U.object_at, StaticFindObject
        local asks, walks = {}, 0
        U.object_at = function(p) asks[#asks + 1] = p; return 'in memory', true end
        StaticFindObject = function() walks = walks + 1 end
        local was = package.loaded['closet.head.stock']
        local find
        package.loaded['closet.head.stock'] = {env = function(_, f) find = f; return {} end,
            build = function() eq(find('/Game/X.X'), 'in memory'); return {} end, loc_key = function() end,
            steps = function()
                return function() eq(find('/Game/X.X'), 'in memory'); return true, {} end, {steps = 1, units = 1,
                    slowest = 0}
            end}
        local good, why = pcall(function()
            local M, _, _, given = wire({}, {['closet.head.stock'] = true})
            given.step_done = true
            M.closet.tick()
            M.hud_shown = true
            M.closet.tick()
            M.closet.tick()
            same(asks, {'/Game/X.X'}, 'found by object_at') eq(walks, 0, 'no walk')
            U.object_at = function() return nil, nil end -- No pawn for its proof yet.
            find('/Game/Y.Y')
            eq(walks, 1, 'object_at cannot tell: the walk')
            local said = 0
            for _, l in ipairs(given.printed or {}) do
                if l:find('stock: read in %d+ ms: 1 find%(s%) through object_at, 0 by the walk %(review of 01c37afe%)') then
                    said = said + 1
                end
            end
            eq(said, 1, 'one line with the time and routes')
        end)
        U.object_at, StaticFindObject = object_at, walk
        package.loaded['closet.head.stock'] = was
        ok(good, why)
    end,
    -- tests/lua/main/session_ui_test.lua (the boot read's 'no pack list' line in the first frame of a Lua load): the boot
    -- read is quiet. The first page or wear that needs the catalogue reads it again at once with one line; a wait never.
    the_boot_read_with_no_pack_list_reads_again_at_the_first_page = function()
        local M, _, _, given = wire({})
        M.closet.tick()
        eq(given.begun, 1) eq(given.quiet, true, 'the boot read of the first pass is quiet')
        M, _, _, given = wire({})
        given.step_done, given.report = true, {read = 0, indexed = 0, removed = 0, why = 'no pack list'}
        eq(given.dress.packs(true), false, 'the restore waits')
        eq(given.quiet, true, "the boot read of the restore's wait is quiet")
        M.closet.tick()
        M.hud_shown = true
        for _ = 1, 3 do M.closet.tick() end
        eq(given.dress.packs(true), true, 'merged') eq(given.scans, nil, 'a wait reads nothing again')
        M.closet_packs.once()
        eq(given.scans, 1, 'the first page reads the packs again')
        local said = 0
        for _, l in ipairs(given.printed or {}) do
            if l:find('closet packs: the boot read found no pack list (the DLL lists the packs at its start): read '
                .. 'again at once', 1, true) then said = said + 1 end
        end
        eq(said, 1, 'one line')
        M.closet_packs.once()
        eq(given.scans, 1, 'once a Lua load')
    end,
    -- tests/lua/main/idle_test.lua (26 StaticFindObject calls in an idle world with no pawn): with no EVE the stock read
    -- waits. No probe, no read, no walk and no line until she comes; then the preload begins with one line on the wait.
    the_stock_read_waits_for_eve_in_a_world = function()
        local U = require('core.unreal')
        local controller, walk = U.controller, StaticFindObject
        local stock, studio = package.loaded['closet.head.stock'], package.loaded['closet.equip.studio']
        local pawn, walks, probes, preloads, reads = nil, 0, 0, 0, 0
        local pc = {K2_GetPawn = function() return pawn end}
        U.controller = function() return pc end
        StaticFindObject = function() walks = walks + 1 end
        package.loaded['closet.head.stock'] = {loc_key = function() end, env = function() return {} end,
            steps = function(_, o)
                if o and o.mode == 'wanted' then probes = probes + 1; return function() return true, {} end end
                return function() reads = reads + 1; return true, {} end, {steps = 1, units = 1, slowest = 0}
            end,
            preload = function() preloads = preloads + 1; return function() return true end end}
        package.loaded['closet.equip.studio'] = {load_async = function() end, done_loading = function() return true end,
            new = function()
                local function none() end
                return {tick = none, stop = none, show = function() return true end, forget = none, lily_worn = none,
                    comrade_worn = function(k) return k .. '.fit' end}
            end}
        local good, why = pcall(function()
            local M, _, logged, given = wire({}, {['closet.head.stock'] = true, ['closet.equip.studio'] = true})
            given.step_done = true
            M.closet.tick()
            M.hud_shown = true
            for _ = 1, 4 do M.closet.tick() end
            eq(probes, 0, 'no probe') eq(preloads, 0, 'no preload') eq(reads, 0, 'no read') eq(walks, 0, 'no walk')
            for _, l in ipairs(given.printed or {}) do ok(not l:find('closet stock', 1, true), l) end
            eq(given.dress.packs(true), false, 'the restore waits with the read')
            pawn = {type = function() return 'UObject' end, IsValid = function() return true end}
            M.closet.tick()
            eq(probes, 1, 'EVE: the probe') eq(preloads, 1, 'EVE: the preload')
            local said = 0
            for _, l in ipairs(given.printed or {}) do
                if l:find('closet stock: the read waited %d+%.%d s for EVE in this world %(no walk without her pawn%)')
                then said = said + 1 end
            end
            eq(said, 1, 'one line on the wait')
            M.closet.tick()
            M.closet.tick()
            eq(reads, 1, 'then the read')
            same(logged, {}, 'no part raised')
        end)
        U.controller, StaticFindObject = controller, walk
        package.loaded['closet.head.stock'], package.loaded['closet.equip.studio'] = stock, studio
        ok(good, why)
    end,
    -- Review of round 21 (run37a 19:18:46.92: one key icon the game lacks held its preload 5 s): the look's async
    -- preload (the restore's, the key icons') gives Stock.preload o.late: closet/equip/studio.lua's Studio.late over its
    -- find (object_at, no walk). The poll goes past a path not in after its wait; nothing loads it.
    the_look_preload_goes_past_a_late_path = function()
        local U = require('core.unreal')
        package.loaded['closet.head.stock'] = nil
        local Real = require('closet.head.stock')
        local saved = {U.controller, U.object_at, StaticFindObject, LoadAsset}
        local stock, studio = package.loaded['closet.head.stock'], package.loaded['closet.equip.studio']
        local pawn = {type = function() return 'UObject' end, IsValid = function() return true end}
        local pc = {K2_GetPawn = function() return pawn end}
        local mem, lates, walks, loads = {}, {}, 0, 0
        U.controller = function() return pc end
        U.object_at = function(p, ctx) if ctx == pc then return mem[p], true end end -- The soft path, proven.
        StaticFindObject = function() walks = walks + 1 end
        LoadAsset = function() loads = loads + 1 end
        package.loaded['closet.head.stock'] = {loc_key = function() end, env = function() return {} end,
            steps = function() return function() return true, {} end, {steps = 1, units = 1, slowest = 0} end,
            preload = Real.preload}
        package.loaded['closet.equip.studio'] = {done_loading = function() return true end,
            load_async = function(p) if p == '/Game/B.B' then mem[p] = {} end end, -- '/Game/A.A' never comes in.
            late = function(p, _, find) lates[#lates + 1] = p; return find(p) == nil end,
            new = function()
                local function none() end
                return {tick = none, stop = none, show = function() return true end, forget = none, lily_worn = none,
                    comrade_worn = function(k) return k .. '.fit' end}
            end}
        local good, why = pcall(function()
            local _, _, logged, given = wire({}, {['closet.head.stock'] = true, ['closet.equip.studio'] = true})
            local step = given.dress.preload({'/Game/A.A', '/Game/B.B'})
            eq(type(step), 'function', 'EVE: an async preload')
            local ended = false
            for _ = 1, 10 do if step() then ended = true; break end end
            ok(ended, 'ended at once past the late path') same(lates, {'/Game/A.A'}, 'its verdict through Studio.late')
            eq(walks, 0, 'no StaticFindObject') eq(loads, 0, 'no LoadAsset')
            local said = 0
            for _, l in ipairs(given.printed or {}) do
                if l:find('closet restore: 1 of 2 path(s) in after ', 1, true) and l:find(' ms, 1 not in after their '
                    .. 'wait: found once in, never loaded on the game thread (round 21)', 1, true) then said = said + 1 end
            end
            eq(said, 1, 'its line')
            same(logged, {}, 'no part raised')
        end)
        U.controller, U.object_at, StaticFindObject, LoadAsset = table.unpack(saved)
        package.loaded['closet.head.stock'], package.loaded['closet.equip.studio'] = stock, studio
        if not good then error(why, 0) end
    end,
    -- Review of 083f44eb (tests/lua/main/idle_test.lua: 10 StaticFindObject calls at the title, one a key icon, each
    -- with a LoadAsset on a miss): the hints' key icons load in a world once the catalogue is in, asked async with EVE
    -- as world context, then held one a pass, each found through object_at's soft path (the Image class too). Nothing
    -- at the title or in a world without EVE. No StaticFindObject, no LoadAsset (review of 57f3c169: about 55 ms in a
    -- world is a frame over 16 ms in play).
    the_key_icons_load_async_in_a_world_and_are_held_through_the_soft_path = function()
        local U, Hints = require('core.unreal'), require('closet.equip.hints')
        package.loaded['closet.head.stock'] = nil
        local Real = require('closet.head.stock')
        local saved = {U.controller, U.object_at, StaticFindObject, LoadAsset, StaticConstructObject, FName, Hints.new}
        local stock, studio = package.loaded['closet.head.stock'], package.loaded['closet.equip.studio']
        local pawn, walks, loads, asked, calls, built, mem = nil, 0, 0, {}, {}, {}, {}
        local function obj(name, extra)
            local o = {type = function() return 'UObject' end, IsValid = function() return true end,
                GetFullName = function() return name end, GetOuter = function() return 'outer' end}
            for k, v in pairs(extra or {}) do o[k] = v end
            return o
        end
        local pc = {K2_GetPawn = function() return pawn end}
        local IMAGE = obj('Class /Script/UMG.Image')
        mem['/Script/UMG.Image'] = IMAGE
        U.controller = function() return pc end
        U.object_at = function(p, ctx) if ctx == pc then return mem[p], true end end -- The soft path, proven.
        StaticFindObject = function() walks = walks + 1 end
        LoadAsset = function() loads = loads + 1 end
        FName = function(n) return n end
        StaticConstructObject = function(cls)
            built[#built + 1] = cls
            return obj('Image', {SetBrushFromTexture = function() end})
        end
        Hints.new = function(o)
            local h = saved[7](o)
            local next = h.preload_next
            h.preload_next = function(find) calls[#calls + 1] = find or false; return next(find) end
            return h
        end
        package.loaded['closet.head.stock'] = {loc_key = function() end, env = function() return {} end,
            steps = function(_, o)
                if o and o.mode == 'wanted' then return function() return true, {} end end
                return function() return true, {} end, {steps = 1, units = 1, slowest = 0}
            end,
            preload = Real.preload}
        package.loaded['closet.equip.studio'] = {done_loading = function() return true end,
            load_async = function(p, a) -- Loaded at once, EVE the world context.
                ok(a == pawn, 'EVE as world context')
                asked[#asked + 1] = p
                mem[p] = obj('Texture2D ' .. p)
            end,
            new = function()
                local function none() end
                return {tick = none, stop = none, show = function() return true end, forget = none, lily_worn = none,
                    comrade_worn = function(k) return k .. '.fit' end}
            end}
        local good, why = pcall(function()
            local M, _, logged, given = wire({}, {['closet.head.stock'] = true, ['closet.equip.studio'] = true})
            given.step_done = true
            M.at_title = true
            for _ = 1, 5 do M.closet.tick() end
            eq(#calls, 0, 'nothing at the title') eq(#asked, 0, 'no ask at the title')
            eq(given.icon_preloads, 1, "the title's framed squares go on")
            M.at_title, M.hud_shown = false, true
            for _ = 1, 5 do M.closet.tick() end
            eq(#calls, 0, 'no EVE: nothing') eq(#asked, 0, 'no EVE: no ask')
            pawn = obj('EVE')
            for _ = 1, 30 do M.closet.tick() end
            eq(#asked, #Hints.KEYS, 'each key icon asked async')
            eq(asked[1], Hints.key_path(Hints.KEYS[1]))
            eq(#calls, #Hints.KEYS, 'then one held a pass')
            for _, f in ipairs(calls) do eq(type(f), 'function', 'found through the find given') end
            eq(#built, #Hints.KEYS, 'each held') ok(built[1] == IMAGE, 'the Image class through the soft path')
            eq(walks, 0, 'no StaticFindObject') eq(loads, 0, 'no LoadAsset')
            local said = false
            for _, l in ipairs(given.printed or {}) do
                if l:find(('equip hints: key icons preloaded: %d of %d in %%d+ ms, one a frame, found by their soft path '
                    .. 'after an async load in a world %%(review of 083f44eb%%)'):format(#Hints.KEYS, #Hints.KEYS)) then
                    said = true
                end
            end
            ok(said, 'one line at the end')
            same(logged, {}, 'no part raised')
        end)
        U.controller, U.object_at, StaticFindObject, LoadAsset, StaticConstructObject, FName, Hints.new = table.unpack(saved)
        package.loaded['closet.head.stock'], package.loaded['closet.equip.studio'] = stock, studio
        if not good then error(why, 0) end
    end,
    -- The Equipment page (the pause menu's tab 1, M.pause_page) opens the head, dress and thumbs gates while paused;
    -- another tab, or no export (nil and why), keeps them shut.
    paused_gates_open_on_the_equipment_page = function()
        local M, _, _, given = wire({})
        M.kit.paused = function() return true end
        M.pause_page = function() return 1 end
        eq(given.head.paused(), false, 'head') eq(given.dress.paused(), false, 'dress')
        eq(given.thumbs.paused(), false, 'thumbs')
        M.pause_page = function() return 2 end
        eq(given.head.paused(), true, 'head on tab 2') eq(given.dress.paused(), true) eq(given.thumbs.paused(), true)
        M.pause_page = function() return nil, 'no export' end
        eq(given.head.paused(), true, 'head without the export') eq(given.dress.paused(), true)
        eq(given.thumbs.paused(), true)
        M.pause_page = nil
        eq(given.dress.paused(), true, 'no pause_page at all')
    end,
    -- Task 10: coop closet thumbs' run from Make preview pictures (menu=true) on the Equipment page is not refused for
    -- the pause (closet/thumbs.lua's 'screen' wait reads the wiring's paused); on another tab it is. The real
    -- closet/thumbs.lua over the options the wiring gave, with a folder and no EVE (its next wait: loading).
    thumbs_run_on_the_equipment_page = function()
        local M, _, _, given = wire({})
        package.loaded['closet.thumbs'] = nil
        local helpers = package.loaded.UEHelpers
        package.loaded.UEHelpers = helpers or {GetPlayer = function() return nil end} -- core/player.lua's require.
        local o = {folder = 'F', her = function() return nil end}
        for k, v in pairs(given.thumbs) do if o[k] == nil then o[k] = v end end
        local thumbs = require('closet.thumbs').new(o)
        M.kit.paused, M.hud_shown = function() return true end, true
        M.pause_page = function() return 1 end
        local good, why = thumbs.run(false, nil, true)
        eq(good, false) ok(not why:find('paused', 1, true), why) ok(why:find('not in the world', 1, true), why)
        M.pause_page = function() return 2 end
        good, why = thumbs.run(false, nil, true)
        eq(good, false) eq(why, 'closet thumbs: not while the game is paused or shows a screen')
        package.loaded['closet.thumbs'], package.loaded.UEHelpers = nil, helpers
    end,
    -- Perf round 19 (run36a 18:16:04.53: 'world tint 7.0' on the title, the title's EVE read and painted): the world
    -- tint ticks in a world only; its wait is said once.
    the_world_tint_waits_for_a_world = function()
        local M, _, _, given = wire({})
        given.ticked = {}
        M.closet.tick() M.closet.tick()
        ok(not contains(given.ticked, 'world tint'), 'not at the title')
        local said = 0
        for _, l in ipairs(given.printed or {}) do
            if l:find('closet world tint: waits for a world (perf round 19)', 1, true) then said = said + 1 end
        end
        eq(said, 1, 'said once')
        M.hud_shown = true
        given.ticked = {}
        M.closet.tick()
        ok(contains(given.ticked, 'world tint'), 'in a world')
    end,
    -- The world stock paint (closet/tints.lua) paints over the dress with the colour layer's palette; the dress's
    -- unpaint reaches it before a closet body goes on.
    the_world_tint_is_wired_to_the_dress = function()
        local M, _, _, given = wire({})
        eq(given.world_tint.dress, M.closet) eq(given.world_tint.colour, M.closet_colour)
        given.dress.unpaint()
        eq(given.unpainted, 1, "the dress's unpaint is the world tint's")
        -- Each world comrade (closet/comrade_world.lua, B18): its choice is the studio's, its palette its own, one
        -- walk a pass shared; SB's costume seen on the studio teaches it, SB's equip seeks it again.
        for _, k in ipairs({'lily', 'adam', 'drone'}) do
            local w = given.worlds[k]
            eq(w.worn(), k .. '.fit', k .. ': the studio choice') eq(w.colour, given.studio.colours[k], k .. ': its palette')
            eq(w.room(), true, k .. ': the room gate of the closet pass (perf round 19)')
            eq(w.characters(), 'one walk a pass', k .. ': the shared walk')
            eq(w.turn(), 'one comrade a pass', k .. ': perf round 18: the shared turn')
            M.hud_shown = false
            eq(w.world(), false, k .. ': perf round 18: no walk outside a world')
            M.hud_shown = true
            eq(w.world(), true, k .. ': a world')
        end
        eq(type(given.world_pass), 'function', 'walked once a closet pass')
        eq(given.turn_pass, given.world_pass, 'one turn a closet pass')
        eq(given.dress.world, given.worlds.lily.world, "perf round 18: the dress's restore waits for a world too")
        given.studio.sb_mesh('adam', '/Game/A/Adam.Adam') given.studio.sb_mesh('eve', '/Game/E/E.E')
        eq(given.learnt, 'adam=/Game/A/Adam.Adam ', "the studio's costume reaches the world Adam only")
        -- Each comrade (closet/equip/comrades.lua) has a palette of its own on the studio: never EVE's, never another's.
        local seen = {[given.world_tint.colour] = true}
        for _, k in ipairs({'lily', 'adam', 'drone'}) do
            local c = given.studio.colours[k]
            ok(c and not seen[c], k .. ': its own palette') seen[c or k] = true
        end
    end,
    -- The studio part (closet/equip/studio.lua): one, with added parts (the PARTS pick: yes), ticked by the page
    -- after the list and the salon, after the options layer, under the page's guard.
    -- Perf round 4 (run18: the heap grew about 40 MB in 10 s idle on SB's Exterior grid, about 3.8 KB a closet pass):
    -- idle on the grid, a closet pass (the wiring, its timer and memos, the page over stub parts) allocates next to
    -- nothing.
    an_idle_pass_on_the_grid_allocates_next_to_nothing = function()
        -- The hint line drawn and quiet, as in game (a fake menu takes no hint, so the real line would be drawn again
        -- each frame; closet/equip/hints_test.lua covers its quiet frames).
        local noop = function() end
        package.loaded['closet.equip.hints'] = {new = function()
            return setmetatable({}, {__index = function() return noop end})
        end}
        local M, _, logged = wire({})
        package.loaded['closet.equip.hints'] = nil
        -- The pause menu as UE4SS gives it (a fake that answers type and IsValid; a plain table made every U.valid
        -- raise, an error string a call).
        -- Its full name a new string each read, as UE4SS gives it (perf round 5: a long string is not interned).
        local name = 'GameEngine_2147482610:BP_SBGameInstance_C_2147482557.WB_GameMenu_Master_C_2147470000'
        local master = {type = function() return 'UObject' end, IsValid = function() return true end,
            GetFullName = function() return 'WB_GameMenu_Master_C /Engine/Transient.' .. name end,
            GetAddress = function() return 1 end}
        arm(M, master)
        for _ = 1, 50 do M.closet.tick() end
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        local n = 2000
        for _ = 1, n do M.closet.tick() end
        local kb = (collectgarbage('count') - before) / n
        collectgarbage('restart')
        ok(kb < 0.25, ('%.3f KB a pass'):format(kb))
        same(logged, {}, 'nothing raised')
    end,
    -- Perf round 9 (run23: dress 0.4 KB a pass idle): inside a closet pass the dress, head and thumbs gates and the
    -- salon's arm check read kit.paused once; outside a pass each call reads again.
    kit_paused_is_read_once_a_pass = function()
        local M, _, logged, given = wire({})
        arm(M)
        local reads = 0
        M.kit.paused = function() reads = reads + 1; return true end
        M.pause_page = function() return 2 end
        -- Each part's tick asks the three gates, as the dress, its head part and thumbs do in one pass.
        given.ticked = setmetatable({}, {__newindex = function()
            given.dress.paused() given.head.paused() given.thumbs.paused()
        end})
        for _ = 1, 10 do
            reads = 0
            M.closet.tick()
            ok(reads <= 1, reads .. ' kit.paused reads in one pass')
        end
        given.ticked, reads = nil, 0
        eq(given.dress.paused(), true) eq(given.head.paused(), true)
        eq(reads, 2, 'outside a pass each call reads')
        same(logged, {}, 'nothing raised')
    end,
    the_studio_ticks_after_the_options_layer = function()
        local M, _, logged, given = wire({})
        eq(given.studio.parts, true, 'added parts')
        -- Hair parts: EVE's head reads a hair's parts and the options layer's toggles; so does the studio.
        eq(type(given.head.read_parts), 'function', "EVE's head reads hair parts")
        eq(type(given.head.toggles), 'function', "EVE's head takes the toggles")
        eq(type(given.studio.read_parts), 'function', 'the studio reads hair parts')
        ok(given.studio.options and given.studio.colour and given.studio.shape, 'the three layers given')
        given.ticked = {}
        M.hud_shown = true -- In a world: the world tint ticks there only (perf round 19).
        M.pause_page = function() return 1 end
        M.pause_tab, M.kit.paused = {master = function() return {} end}, function() return true end
        M.closet.tick()
        same(given.ticked, {'dress', 'head', 'head parts', 'options', 'list', 'salon', 'studio', 'colour', 'world tint', 'lily world',
            'adam world', 'drone world', 'shape', 'probe',
            'thumbs'})
        same(logged, {}, 'nothing raised')
    end,
    -- Perf round 16 (review of 451064ef and 26889b36: a restore or mix again frame of set 10-11 with options 3-4 and
    -- colour 6): in a frame the dress holds (a stage wore), the options, colour and shape layers wait for the next.
    the_paint_layers_wait_for_the_frame_after_a_held_one = function()
        local M, _, logged, given = wire({})
        M.pause_page = function() return 2 end
        M.kit.paused = function() return false end
        given.held, given.ticked = true, {}
        M.closet.tick()
        ok(contains(given.ticked, 'dress'), 'the dress ticks')
        for _, p in ipairs({'options', 'colour', 'shape'}) do ok(not contains(given.ticked, p), p .. ' waits') end
        -- Perf round 18 (run35: 'options 5.0 ... colour 10.0' in one 17 ms pass after the restore's body): the options
        -- layer at the next frame, the colour and shape layers at the one after.
        given.held, given.ticked = false, {}
        M.closet.tick()
        ok(contains(given.ticked, 'options'), 'options at the next frame')
        for _, p in ipairs({'colour', 'shape'}) do ok(not contains(given.ticked, p), p .. ' waits a frame more') end
        given.ticked = {}
        M.closet.tick()
        ok(not contains(given.ticked, 'options'), 'options painted the frame before')
        for _, p in ipairs({'colour', 'shape'}) do ok(contains(given.ticked, p), p .. ' at the frame after') end
        given.ticked = {}
        M.closet.tick()
        for _, p in ipairs({'options', 'colour', 'shape'}) do ok(contains(given.ticked, p), p .. ' each frame again') end
        -- The head part's watchdog re-wear holds them too.
        given.head_held, given.ticked = true, {}
        M.closet.tick()
        for _, p in ipairs({'options', 'colour', 'shape'}) do ok(not contains(given.ticked, p), p .. ': head held') end
        eq(type(given.head.frame), 'function', "the head part reads the wiring's frame")
        same(logged, {}, 'nothing raised')
    end,
    -- Review of round 16: closet/dress.lua's module lines (its resolve's 'is not in this game') go through main.lua's
    -- masking print (M.print), never the global print.
    the_dress_module_lines_go_through_the_masking_print = function()
        local _, _, _, given = wire({})
        given.dress_mod.log('dress: /Game/X.X is not in this game')
        eq(given.printed and given.printed[#given.printed], '[StellarCoop][CL] dress: /Game/X.X is not in this game\n')
    end,
    -- P5 Make preview: a made icon (o.made) is read again from its framed file, goes on its salon tile with its
    -- texture and on SB's list rows in place (B29: a refill moved the selection to SB's first row), with its texture
    -- for their drawn entries (B39).
    a_made_preview_reaches_the_rows = function()
        local Page = require('closet.equip.page')
        local new, opts = Page.new, nil
        Page.new = function(o) opts = o; return new(o) end
        local M, _, logged, given = wire({})
        Page.new = new
        local refreshes, reicons = 0, {}
        given.list_part.refresh = function() refreshes = refreshes + 1 end
        local texs = {}
        given.list_part.reicon = function(fit, tex) reicons[#reicons + 1] = fit; texs[#texs + 1] = tex end
        package.loaded.UEHelpers = package.loaded.UEHelpers or {GetPlayer = function() return nil end}
        M.folder = 'MOD'
        eq(opts.made('fit1'), 'tex', "B39: the new picture's texture answered for the region page")
        local Thumbs = require('closet.thumbs')
        eq(given.dropped, Thumbs.framed_file(M.folder, 'fit1')) eq(given.pathed, given.dropped)
        same(given.reicon, {'fit1', 'path', 'tex'}, 'on its salon tile') same(reicons, {'fit1'}, "on SB's list rows")
        same(texs, {'tex'}, "B39: SB's list rows' drawn entries take the texture")
        eq(refreshes, 0, "SB's list not filled again (B29)")
        eq(type(opts.read_parts), 'function', "the page reads a hair's parts before its options page")
        -- B18: SB's equip of a comrade's costume seeks that world comrade again, no other.
        opts.sb_equip('adam') opts.sb_equip('suit')
        eq(given.sought, 'adam ', 'the world Adam sought again')
        same(logged, {}, 'nothing raised')
    end,
    -- P4 (Schizo 1 Dec 2026): a region page's pack images are framed too, one a frame, never on its open frame.
    icons_frame_on_a_region_page = function()
        local RL = require('closet.equip.region_list')
        local new, up = RL.new, false
        RL.new = function(o) local r = new(o); r.shown = function() return up end; return r end
        local M, _, logged, given = wire({})
        RL.new = new
        given.waiting = 1
        M.closet.tick() eq(given.framed, nil, 'no page: no frame')
        up = true
        M.closet.tick() eq(given.framed, nil, 'its open frame: no frame')
        M.closet.tick() eq(given.framed, 1, 'framed on the region page')
        same(logged, {}, 'nothing raised')
    end,
    -- Game check of 77d1e14c: 4520 ms of framing on the salon's open frame. Waiting icons are framed one a frame while
    -- the salon shows, never on the frame it opens; each goes on its tile (salon.reicon).
    icons_frame_one_a_frame_never_on_the_open_frame = function()
        local M, _, logged, given = wire({})
        given.waiting = 2
        M.closet.tick()
        eq(given.framed, nil, 'the salon is not up: no frame')
        eq(given.passes, 1, "B12: each tick ends the icons' frame")
        given.salon_up = true
        M.closet.tick()
        eq(given.framed, nil, 'the frame the salon opens: no frame')
        M.closet.tick()
        eq(given.framed, 1, 'one a frame') same(given.reicon, {'fit1', 'path', 'tex'}, 'on its tile')
        M.closet.tick() M.closet.tick()
        eq(given.framed, 2, 'none left after two')
        given.salon_up, given.waiting = false, 1
        M.closet.tick()
        given.salon_up = true
        M.closet.tick()
        eq(given.framed, 2, 'opened again: that frame frames nothing')
        same(logged, {}, 'nothing raised')
    end,
    -- Perf round 5 (run19: icons 15-16 ms a frame): a waiting icon is framed only on a pass whose parts before it
    -- took under ICON_ROOM (2 ms), never on top of a busy frame.
    icons_wait_for_a_quiet_pass = function()
        local M, _, logged, given = wire({})
        given.waiting, given.salon_up = 1, true
        M.closet.tick()
        local busy = true
        M.closet_equip.tick = function()
            if busy then local t = os.clock(); while os.clock() - t < 0.004 do end end
        end
        M.closet.tick()
        eq(given.framed, nil, 'a busy pass: no frame')
        busy = false
        M.closet.tick()
        eq(given.framed, 1, 'a quiet pass frames it')
        same(logged, {}, 'nothing raised')
    end,
    -- Review of 0c156da8: a page whose every pass stays over ICON_ROOM still frames its icons, one after 30 busy
    -- passes in a row (ICON_WAIT).
    icons_frame_after_thirty_busy_passes = function()
        local M, _, logged, given = wire({})
        given.waiting, given.salon_up = 2, true
        M.closet.tick()
        M.closet_equip.tick = function() local t = os.clock(); while os.clock() - t < 0.004 do end end
        for _ = 1, 30 do M.closet.tick() end
        eq(given.framed, nil, '30 busy passes: no frame')
        M.closet.tick()
        eq(given.framed, 1, 'the 31st frames one anyway')
        for _ = 1, 30 do M.closet.tick() end
        eq(given.framed, 1, 'the count starts again')
        M.closet.tick()
        eq(given.framed, 2, 'the next one after 30 more')
        same(logged, {}, 'nothing raised')
    end,
    -- Our rows (closet/equip/list.lua) read the pause menu only while the game is paused and a pause menu lives. The
    -- salon's walk (closet/equip/salon.lua) runs only while the game is paused.
    the_list_and_salon_read_the_menu_only_while_paused = function()
        local M, _, _, given = wire({})
        local master = {}
        arm(M, master)
        M.kit.paused = function() return false end
        eq(given.list.master(), nil, 'not paused') eq(given.salon.find(), nil) eq(given.finds, nil, 'no walk')
        M.kit.paused = function() return true end
        eq(given.list.master(), master) eq(given.salon.find(), 'grid') eq(given.finds, 1)
        M.pause_tab = nil
        eq(given.list.master(), nil, 'no pause tab')
    end,
    -- Perf round, feature 3: no salon walk while SB's pause menu (its master) is drawn: the salon shows in its place.
    no_salon_walk_while_the_pause_menu_shows = function()
        local M, _, _, given = wire({})
        local master = {IsVisible = function() return true end}
        arm(M, master)
        eq(given.salon.find(), nil, 'the grid page drawn') eq(given.finds, nil, 'no walk')
        master.IsVisible = function() return false end
        eq(given.salon.find(), 'grid', 'the master not drawn: walk') eq(given.finds, 1)
    end,
    -- SB takes its pause menu out while the Hair Salon shows (probe 4 log 15:09:49.974: no WB_GameMenu_Master and no
    -- LookButton while the hint bar reads HairSalon_Back): the salon's walk runs while paused with no pause menu.
    -- A reason for no grid is logged when it changes.
    the_salon_walks_with_no_pause_menu = function()
        local M, _, _, given = wire({})
        local clock, now = os.clock, 100
        os.clock = function() return now end
        local good, why = pcall(function()
            arm(M)
            given.printed = {}
            M.pause_tab = {master = function() return nil end}
            M.kit.paused = function() return true end
            eq(given.list.master(), nil, 'the list needs the pause menu')
            eq(given.salon.find(), 'grid', 'the salon walks') eq(given.finds, 1)
            ok(contains(given.printed, "[StellarCoop][CL] salon: the grid shows with no pause menu\n"))
            given.printed = {}
            now = now + 1
            eq(given.salon.find(), 'grid') same(given.printed, {}, 'once')
            given.find_why = 'no grid'
            now = now + 1
            eq(given.salon.find(), nil)
            now = now + 1
            eq(given.salon.find(), nil)
            same(given.printed, {'[StellarCoop][CL] salon: no grid\n'}, 'a reason once while it stays')
            M.pause_tab = nil
            now = now + 1
            eq(given.salon.find(), nil, 'no pause tab: still a walk, still no grid')
        end)
        os.clock = clock
        if not good then error(why, 0) end
    end,
    -- A reason is logged again after another one: a 'not paused' line in the world does not use up the salon's lines.
    -- A shown grid clears the reason.
    the_salon_logs_a_reason_on_change = function()
        local M, _, _, given = wire({})
        local clock, now = os.clock, 100
        os.clock = function() return now end
        local good, why = pcall(function()
            local function walk(paused)
                now = now + 1
                M.kit.paused = function() return paused end
                return given.salon.find()
            end
            arm(M)
            given.printed = {}
            walk(false) walk(false)
            same(given.printed, {'[StellarCoop][CL] salon: no walk while the game is not paused\n'})
            arm(M)
            given.printed, given.find_why = {}, 'no grid'
            walk(true) walk(true)
            given.find_why = nil
            eq(walk(true), 'grid')
            given.find_why = 'no grid'
            walk(true)
            same(given.printed, {'[StellarCoop][CL] salon: no grid\n', '[StellarCoop][CL] salon: no grid\n'},
                'again after a shown grid')
        end)
        os.clock = clock
        if not good then error(why, 0) end
    end,
    -- Our tiles go only into the Hair Salon opened from the Equipment page: the game paused on that page and still
    -- paused since. A world shop's salon (no Equipment page before) or an unpaused frame in between: no walk.
    the_salon_walks_only_after_the_equipment_page = function()
        local M, _, _, given = wire({})
        local clock, now = os.clock, 100
        os.clock = function() return now end
        local good, why = pcall(function()
            local master = {}
            M.pause_tab = {master = function() return master end}
            M.kit.paused = function() return true end
            M.pause_page = function() return 2 end
            M.closet.tick()
            master = nil
            given.printed = {}
            eq(given.salon.find(), nil, 'a world shop: no walk') eq(given.finds, nil)
            now = now + 1
            eq(given.salon.find(), nil)
            same(given.printed, {'[StellarCoop][CL] salon: no walk: the game was not paused on the Equipment page '
                .. 'since\n'}, 'one line')
            arm(M)
            M.pause_tab = {master = function() return nil end}
            M.closet.tick() M.closet.tick()
            now = now + 1
            eq(given.salon.find(), 'grid', 'the salon from the Equipment page') eq(given.finds, 1)
            arm(M)
            M.kit.paused = function() return false end
            M.closet.tick()
            M.kit.paused = function() return true end
            M.pause_tab = {master = function() return nil end}
            M.closet.tick()
            now = now + 1
            eq(given.salon.find(), nil, 'an unpaused frame in between') eq(given.finds, 1)
        end)
        os.clock = clock
        if not good then error(why, 0) end
    end,
    -- M.closet.tick runs each frame: the list ticks only on the Equipment page, list and salon at most every 0.1 s,
    -- the salon's walk at most every 0.5 s and never while SB's list shows.
    the_list_and_salon_tick_at_their_pace = function()
        local M, _, _, given = wire({})
        M.hud_shown = true -- In a world: the world tint ticks there only (perf round 19).
        local clock, now = os.clock, 100
        os.clock = function() return now end
        local good, why = pcall(function()
            local master = {}
            M.pause_tab = {master = function() return master end}
            M.kit.paused = function() return true end
            M.pause_page = function() return 2 end
            given.ticked = {}
            M.closet.tick()
            ok(not contains(given.ticked, 'list'), 'another tab: no list tick')
            ok(contains(given.ticked, 'salon'), 'the salon may be up off tab 1')
            M.pause_page = function() return 1 end
            now = now + 0.1
            given.ticked = {}
            M.closet.tick() M.closet.tick()
            eq(#given.ticked, 2 * 13 + 2, 'list and salon once in 0.1 s')
            now = now + 0.1
            given.ticked = {}
            M.closet.tick()
            ok(contains(given.ticked, 'list') and contains(given.ticked, 'salon'), 'again after 0.1 s')
            given.finds = 0
            now = now + 0.5
            for _ = 1, 10 do given.salon.find() end
            eq(given.finds, 1, 'one walk in 0.5 s')
            now = now + 0.5
            given.salon.find() eq(given.finds, 2)
            -- SB's list shows (the list's tick answers a kind): no walk.
            given.list_part.tick = function() return 'suit' end
            now = now + 0.5
            M.closet.tick()
            eq(given.salon.find(), nil) eq(given.finds, 2, 'no walk while SB\'s list shows')
        end)
        os.clock = clock
        if not good then error(why, 0) end
    end,
    -- Rows.list gets the model with no filter, SB's owned names, the filter 'all', the favourites and the worn choices
    -- by slot (a whole fit by its own Slot); the salon asks for the hair rows.
    rows_get_the_worn_choices_by_slot = function()
        local M, _, _, given = wire({})
        eq(given.model.filter, nil, 'the model has no filter')
        M.closet.choices = function() return {{fit = 'c.suit'}, {fit = 'h.x', slots = {'Hair', 'Ponytail'}}} end
        M.closet_presets = {is_fav = function(fit) return fit == 'c.suit' end}
        given.list.rows('suit', {BS_01 = true})
        local r = given.rows
        eq(r.kind, 'suit') same(r.o.owned, {BS_01 = true}) eq(r.o.filter, 'all')
        same(r.o.choices, {FullOutfit = 'c.suit', Hair = 'h.x', Ponytail = 'h.x'})
        eq(r.o.is_fav('c.suit'), true) eq(r.o.words.reset, require('ui.text').en.closet.equip.reset)
        eq(r.o.preset_name, nil, 'no preset rows: presets live only on the Presets page')
        given.salon.rows({HR_01 = true})
        eq(given.rows.kind, 'hair') same(given.rows.o.owned, {HR_01 = true})
        M.closet.choices = function() return nil end
        given.list.rows('earring', {})
        same(given.rows.o.choices, {}, 'nothing worn')
    end,
    -- One list, one salon and one studio: the wiring's, ticked and stopped by the page (closet/equip/page.lua). Over
    -- the real list and a fake Equipment page, one tick adds our rows once; coop off takes them out once.
    one_list_and_one_studio = function()
        local F = dofile('tests/lua/closet/equip/fakes.lua')
        F.reset()
        local p = F.page({items = {F.row(0), F.row(1)}, focused = 1})
        local M, _, logged, given = wire({}, {['closet.equip.list'] = true})
        given.rows_out = F.rows(3)
        M.pause_tab, M.kit.paused = {master = function() return p.master end}, function() return true end
        M.pause_page = function() return 1 end
        M.closet.tick()
        local function ours()
            local n = 0
            for _, x in ipairs(p.lv.items) do if x.DataIndex == -1 then n = n + 1 end end
            return n
        end
        eq(ours(), 3, 'our rows once') eq(F.count('AddItem'), 3, 'no duplicate')
        ok(M.closet_equip.shown(), 'the page shows')
        M.closet.stop()
        eq(ours(), 0) eq(F.count('RemoveItem'), 3, 'taken out once') same(logged, {}, 'nothing raised')
    end,
    -- coop off (closet off) with the Colour page up: the native hold 0, SB's list and tab strip back, the page's canvas
    -- out of the master, our rows out of SB's list.
    off_drops_the_hold_and_shows_sbs_list = function()
        local F = dofile('tests/lua/closet/equip/fakes.lua')
        F.reset()
        local p = F.page({items = {F.row(0), F.row(1)}, focused = 1})
        p.main = F.widget('WB_Equip_MainTab', 4)
        p.set.WB_Equip_MainTab = p.main
        local root = F.obj('CanvasPanel_0', {children = {}})
        function root:GetChildrenCount() return #self.children end
        function root:GetChildAt(i) return self.children[i + 1] end
        function root:AddChildToCanvas(c) self.children[#self.children + 1] = F.obj('CanvasPanel', c) end
        p.master.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
        local M, _, logged, given = wire({}, {['closet.equip.list'] = true})
        given.rows_out = F.rows(3)
        for _, r in ipairs(given.rows_out) do r.fit = 'c.suit' end
        local holds = {}
        M.pause_hold = function(n) holds[#holds + 1] = n; return 'set' end
        M.pause_tab, M.kit.paused = {master = function() return p.master end}, function() return true end
        M.pause_page = function() return 1 end
        local Page = require('closet.equip.page')
        local tick = Page.TICK
        Page.TICK = 0 -- Each tick reads the list.
        M.closet.tick()
        p.lv.select(2) -- Our first row.
        M.closet.tick()
        Page.TICK = tick
        M.nav_presses_drop = function() given.drops = (given.drops or 0) + 1 end
        eq(M.closet_equip.key('right'), true, 'the Colour key opens the page')
        eq(holds[#holds], 1) eq(p.inven.vis, 2, 'SB list Hidden') eq(p.main.vis, 2) eq(given.page_up, true)
        M.closet.tick()
        eq(p.inven.vis, 2, 'still Hidden') eq(F.count('AddItem'), 3, 'the list keeps its state: no refill')
        -- The native arrow presses (main/boot.lua's M.nav_presses) walk the page's rows; the open dropped the older
        -- ones (M.nav_presses_drop).
        eq(given.drops, 1, 'dropped at the open')
        M.nav_presses = function() return 1, 2 end
        M.closet.tick()
        M.nav_presses = nil
        eq(given.navs, 'up down down ', 'one row a press')
        -- The native left clicks (main/boot.lua's M.left_clicks) press the row under the mouse, one press a click.
        M.left_clicks = function() return 2 end
        M.closet.tick()
        M.left_clicks = nil
        eq(given.clicks, 2, 'one press a click')
        M.closet.stop()
        eq(holds[#holds], 0, 'the hold off') eq(p.inven.vis, 4, 'SB list as it was') eq(p.main.vis, 4)
        eq(given.removed, 1, 'the page canvas out') eq(F.count('RemoveItem'), 3, 'our rows out')
        same(logged, {}, 'nothing raised')
        local inputs = given.page_opts
        eq(type(inputs.guide_words), 'function') eq(type(inputs.ctx), 'function') eq(type(inputs.act), 'function')
    end,
    -- Perf round: the pause menu, the pause and the language are read once a closet pass, however many parts ask; a
    -- read outside a pass reads again.
    menu_and_words_read_once_a_pass = function()
        local F = dofile('tests/lua/closet/equip/fakes.lua')
        F.reset()
        local p = F.page({items = {F.row(0), F.row(1)}, focused = 1})
        local M, _, logged, given = wire({})
        local masters, pauses, langs = 0, 0, 0
        M.pause_tab = {master = function() masters = masters + 1; return p.master end}
        M.kit.paused = function() pauses = pauses + 1; return true end
        M.words = function() langs = langs + 1; return require('ui.text').en end
        M.pause_page = function() return 1 end
        M.closet.tick()
        eq(masters, 1, 'one master read a pass') eq(pauses, 1, 'one pause read a pass')
        ok(langs <= 1, 'at most one language read a pass: ' .. langs)
        M.closet.tick()
        eq(pauses, 2, 'a new pass reads the pause again')
        -- Perf round 5: the menu is kept by its address while the game stays paused (its full name checked again a
        -- MASTER_NAMED s later); a pause again reads it again at once.
        eq(masters, 1, 'the kept menu') eq(given.list.master(), p.master)
        local paused = true
        M.kit.paused = function() pauses = pauses + 1; return paused end
        paused = false; M.closet.tick()
        eq(given.list.master(), nil, 'not paused: no menu')
        paused = true; M.closet.tick()
        eq(masters, 2, 'paused again: read again') eq(given.list.master(), p.master)
        -- Another object at the kept address's place (another address): read again.
        local addr = p.master.GetAddress
        p.master.GetAddress = function() return -1 end
        M.closet.tick()
        eq(masters, 3, 'another address: read again')
        p.master.GetAddress = addr
        same(logged, {}, 'nothing raised')
    end,
    -- Perf round 10 (run30: f_line 0.6 KB a pass, the language read each pass): inside passes the words are read at
    -- most once a second (os.clock), not once a pass.
    words_read_once_a_second_across_passes = function()
        local F = dofile('tests/lua/closet/equip/fakes.lua')
        F.reset()
        local p = F.page({items = {F.row(0), F.row(1)}, focused = 1})
        local M, _, logged = wire({})
        local langs = 0
        M.pause_tab = {master = function() return p.master end}
        M.kit.paused = function() return true end
        M.words = function() langs = langs + 1; return require('ui.text').en end
        M.pause_page = function() return 1 end
        local t0 = os.clock()
        for _ = 1, 100 do M.closet.tick() end
        local runs = math.floor(os.clock() - t0) + 1
        ok(langs <= runs, langs .. ' language reads in 100 passes (' .. runs .. ' s)')
        same(logged, {}, 'nothing raised')
    end,
    -- Until main/ui.lua's step equip builds the page, M.closet_equip answers nothing; the rows read the page's filter.
    the_page_owns_the_filter = function()
        local M, _, _, given = wire({})
        given.list.rows('suit', {})
        eq(given.rows.o.filter, 'all')
        eq(given.list.hiding(), false, 'no page shows')
        M.closet_equip = {filter = function() return 'custom' end}
        given.list.rows('suit', {})
        eq(given.rows.o.filter, 'custom')
        eq(given.rows.o.colour_row, nil, "no Colour and options row: the hint line's Colour & options is the mouse path")
        -- A closet page that hides SB's list keeps the list's state (closet/equip/list.lua's hiding).
        M.closet_equip.showing = function() return true end
        eq(given.list.hiding(), true)
        ok(contains(require('closet.wiring').exports, 'closet_equip'), 'listed in exports')
    end,
    thumbs_wait_while_the_sbo_menu_is_open = function()
        local M, _, _, given = wire({})
        M.menu = {is_open = function() return true end}
        eq(given.thumbs.menu_open(), true)
        M.menu.is_open = function() return false end
        eq(given.thumbs.menu_open(), false)
        M.menu = nil
        eq(given.thumbs.menu_open(), false, 'no SBO menu: nothing waits')
    end,
    -- coop closet menu and the Closet row (M.closet_open.open, handed to the commands): the SBO menu closes at once, then
    -- the next closet tick asks M.pause_open_equip once. 'opened' and 'shown' (the open menu now on Equipment) tell
    -- nothing; 'locked', 'off' and no export tell closet.equip.no_open once.
    coop_closet_menu_opens_the_equipment_page = function()
        local M, _, _, given = wire({})
        local T = require('ui.text')
        local calls, told = {}, {}
        M.menu = {close = function() calls[#calls + 1] = 'close' end}
        M.pause_open_equip = function() calls[#calls + 1] = 'open'; return 'opened' end
        M.tell = function(pick) told[#told + 1] = pick(T.en) end
        local good, line = given.commands.closet_open.open()
        eq(good, true) eq(type(line), 'string', 'a line, never OK: nil')
        same(calls, {'close'}, 'the SBO menu closed first, nothing asked yet')
        M.closet.tick()
        same(calls, {'close', 'open'}, 'asked on the next tick')
        M.closet.tick()
        same(calls, {'close', 'open'}, 'asked once')
        eq(#told, 0, 'opened: no notice')
        for _, answer in ipairs({'shown', 'locked', 'off', false}) do
            told = {}
            M.pause_open_equip = answer and function() return answer end or nil
            given.commands.closet_open.open()
            M.closet.tick()
            eq(#told, answer == 'shown' and 0 or 1, tostring(answer))
            if answer ~= 'shown' then eq(told[1], T.en.closet.equip.no_open, tostring(answer)) end
        end
        M.menu = nil
        eq((given.commands.closet_open.open()), true, 'no SBO menu: the open still asks')
    end,
    -- Review of 8b687a1b: the hints' ps reads a pad's glyphs only. A keyboard (SB's input device 1 or 2) or no report
    -- reads nil, so its hints keep SB's key glyphs. Device 5 draws PlayStation glyphs; another pad does not.
    hints_read_playstation_glyphs_of_a_pad_only = function()
        local seen
        package.loaded['closet.equip.hints'] = {new = function(o)
            seen = o
            return setmetatable({}, {__index = function() return function() end end})
        end}
        local M = wire({})
        package.loaded['closet.equip.hints'] = nil
        local dev
        M.link.uidev = function() return dev end
        for _, c in ipairs({{nil, nil}, {0, nil}, {1, nil}, {2, nil}, {3, false}, {5, true}, {6, false}}) do
            dev = c[1]
            eq(seen.ps(), c[2], 'device ' .. tostring(c[1]))
        end
    end,
}
run('wiring_test', tests)
