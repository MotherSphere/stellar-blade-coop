-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The icons of our rows and tiles (closet/equip/icons.lua): one import per file while its texture lives, a failed
-- import said once. The ICON pick's order: a stock row's table icon, the outfit's preview picture, the glyph, SB's
-- Nano Suit icon (a hair tile keeps SB's).
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
package.loaded['closet.fits'] = {get = function(id)
    return ({['p.hair'] = {Slot = 'Hair'}, ['p.ear'] = {Slot = 'EarringL'}, ['c.suit'] = {Slot = 'FullOutfit'},
        ['p.face'] = {Slot = 'Face', Origin = 'custom'}, ['SB.glass'] = {Slot = 'Glasses', Origin = 'original'}})[id]
end}
local Icons = require('closet.equip.icons')
require('closet.thumbs').prepare = function() end -- No folder made on disk by these tests.

local function tex(path) return F.obj('T', {GetFullName = function() return 'Texture2D ' .. path end}) end
local function make(o)
    local spy = {imports = {}, logs = {}}
    local textures = o and o.textures or {}
    local icons = Icons.new({log = function(m) spy.logs[#spy.logs + 1] = m end, folder = o and o.folder,
        exists = o and o.exists or function() return false end, clock = o and o.clock,
        import = function(file)
            spy.imports[#spy.imports + 1] = file
            if o and o.cost then o.cost(file) end
            local t = textures[file]
            if t == 'raise' then error('bad png') end
            return t
        end})
    return icons, spy
end

return run('icons', {
    -- Perf round 6 (run20: icons 15-16 ms a frame, one import): preload_next imports one framed square a call, the
    -- hair fits first; a row of a preloaded fit later imports nothing.
    preload_imports_one_framed_square_a_call = function()
        local Thumbs = require('closet.thumbs')
        local framed = {[Thumbs.framed_file('M', 'p.hair')] = tex('/Engine/Transient.Hair'),
            [Thumbs.framed_file('M', 'c.suit')] = tex('/Engine/Transient.Suit')}
        local now = 0
        local icons, spy = make({folder = 'M', textures = framed, clock = function() return now end,
            exists = function(f) return framed[f] ~= nil end, cost = function() now = now + 0.015 end})
        local catalogue = {['c.suit'] = {Slot = 'FullOutfit'}, ['p.hair'] = {Slot = 'Hair'}, ['x.none'] = {Slot = 'Face'}}
        eq(icons.preload_next(catalogue), true) eq(#spy.imports, 1, 'one import a call')
        eq(spy.imports[1], Thumbs.framed_file('M', 'p.hair'), 'the hair fit first')
        eq(icons.preload_next(catalogue), true) eq(#spy.imports, 2)
        eq(icons.preload_next(catalogue), false, 'none left') eq(#spy.imports, 2, 'no file: no import')
        icons.pass()
        now = now + 1
        eq(icons.row({fit = 'c.suit'}), "Texture2D'/Engine/Transient.Suit'", 'the preloaded square')
        eq(#spy.imports, 2, 'preloaded: no import at the menu')
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('^closet icons: 2 framed icons preloaded') then said = said + 1 end end
        eq(said, 1, 'the preload said once')
    end,
    a_failed_preload_import_stops_it = function()
        local Thumbs = require('closet.thumbs')
        local icons, spy = make({folder = 'M', exists = function() return true end})
        eq(icons.preload_next({a = {}, b = {}}), false, 'the first import failed: stop')
        eq(#spy.imports, 1) eq(icons.preload_next({a = {}, b = {}}), false) eq(#spy.imports, 1)
        icons.path(Thumbs.framed_file('M', 'a'))
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('did not import (', 1, true) then said = said + 1 end end
        eq(said, 2, "the import's line at the preload, then the menu's own import says it again")
        eq(spy.logs[2], 'closet icons: preload stopped: ' .. Thumbs.framed_file('M', 'a') .. ' did not import')
    end,
    -- Perf round 5 (run19: a sort step's fill opened 2 or 3 files a row): each file's answer is kept; a write or
    -- removal through closet/thumbs.lua (Thumbs.REV) and a dropped file check again.
    a_file_is_checked_once_until_the_thumbs_change = function()
        local Thumbs = require('closet.thumbs')
        local checks = {}
        local icons = make({folder = 'M', exists = function(f) checks[f] = (checks[f] or 0) + 1; return false end})
        for _ = 1, 3 do icons.row({fit = 'c.suit'}) end
        local n = 0
        for f, c in pairs(checks) do n = n + 1; eq(c, 1, f .. ': checked once') end
        ok(n >= 1, 'files checked')
        Thumbs.REV = Thumbs.REV + 1
        icons.row({fit = 'c.suit'})
        for f, c in pairs(checks) do eq(c, 2, f .. ': checked again after a thumbs write') end
        icons.drop(Thumbs.framed_file('M', 'c.suit'))
        icons.row({fit = 'c.suit'})
        for f, c in pairs(checks) do eq(c, 3, f .. ': checked again after a drop') end
    end,
    -- A pack hair tile takes its preview picture (Hair.png) where it exists, then its pack's image, then its glyph.
    a_hair_tile_takes_its_picture_then_its_pack_image = function()
        local pic = tex('/Engine/Transient.HairPic')
        local icons, spy = make({folder = 'M', exists = function(f) return f:find('Hair.png', 1, true) ~= nil end,
            textures = setmetatable({}, {__index = function(_, f)
                if f:find('Hair.png', 1, true) then return pic end
            end})})
        eq(icons.row({fit = 'p.hair'}), "Texture2D'/Engine/Transient.HairPic'")
        ok(spy.imports[1]:find('closet-thumbs', 1, true), spy.imports[1])
        local icons2 = make({folder = 'M'})
        eq(icons2.row({fit = 'p.hair', icon = '/Game/P/H.H'}), "Texture2D'/Game/P/H.H'", 'the pack image')
        eq(icons2.row({fit = 'c.suit', icon = "Texture2D'/Game/P/S.S'"}), "Texture2D'/Game/P/S.S'", 'kept as given')
    end,
    -- P4 (Schizo 1 Dec 2026: every Head row showed the face glyph): a region piece (a slot and a fit) takes the same
    -- icons as the Nano Suit list's rows: its framed square, its preview picture, its pack's image (framed later);
    -- a header or None row (no fit) its slot's glyph.
    a_region_piece_takes_its_pack_image_and_a_header_its_glyph = function()
        local seen = {}
        local icons = make({folder = 'M', exists = function(f) return f:find('.png$') ~= nil and f:find('icons') end,
            textures = setmetatable({}, {__index = function(_, f)
                seen[#seen + 1] = f
                return tex('/Engine/Transient.G' .. #seen)
            end})})
        eq(icons.row({fit = 'c.suit', slot = 'Gloves', icon = '/Game/P/S.S'}), "Texture2D'/Game/P/S.S'",
            "the pack's image, not the slot glyph")
        eq(icons.waiting(), 1, 'framed like the salon thumbs at a later frame')
        icons.row({id = 'slot:Eyes', header = true, slot = 'Eyes'})
        icons.row({id = 'none:Eyes', none = true, slot = 'Eyes'})
        eq(#seen, 1, 'one glyph import') ok(seen[1]:find('eyes.png$'), seen[1])
        local pic = tex('/Engine/Transient.Framed')
        local icons2 = make({folder = 'M', exists = function(f) return f:find('framed', 1, true) ~= nil end,
            textures = setmetatable({}, {__index = function(_, f) if f:find('framed', 1, true) then return pic end end})})
        eq(icons2.row({fit = 'c.suit', slot = 'Gloves', icon = '/Game/P/S.S'}), "Texture2D'/Engine/Transient.Framed'",
            'its framed square once made')
    end,
    -- B17 (game log b15): most head and face packs name SB's generic item icon (/Game/Art/UI/Texture/Item/..., a suit
    -- outline) as their OutfitImage. A pack whose image is a stock SB UI texture takes its slot's glyph, never framed;
    -- a Make preview picture (framed square with its Thumbs.made_file mark) wins. A stock fit keeps SB's icon.
    a_pack_with_a_stock_ui_image_takes_its_glyph = function()
        local STOCK = '/Game/Art/UI/Texture/Item/Makeup/Icon_Makeup_CNS.Icon_Makeup_CNS'
        local Thumbs = require('closet.thumbs')
        local files = {}
        local function named(_, f) return tex('/Engine/Transient.' .. f:match('[^/\\]+$')) end
        local icons, spy = make({folder = 'M', exists = function(f) return files[f] == true end,
            textures = setmetatable({}, {__index = named})})
        files[Thumbs.framed_file('M', 'p.face')] = true -- Framed from the stock image by an earlier load.
        eq(icons.row({fit = 'p.face', slot = 'Face', icon = STOCK}), "Texture2D'/Engine/Transient.face.png'", 'the glyph')
        eq(icons.waiting(), 0, 'never framed')
        ok(spy.logs[#spy.logs]:find("glyph: its OutfitImage is SB's stock UI texture", 1, true), spy.logs[#spy.logs])
        files[Thumbs.made_file('M', 'p.face')] = true
        local icons2 = make({folder = 'M', exists = function(f) return files[f] == true end,
            textures = setmetatable({}, {__index = named})})
        eq(icons2.row({fit = 'p.face', slot = 'Face', icon = "Texture2D'" .. STOCK .. "'"}),
            "Texture2D'/Engine/Transient." .. Thumbs.key('p.face') .. ".png'", 'its Make preview picture')
        local icons3 = make({folder = 'M'})
        local glass = '/Game/Art/UI/Texture/Item/glasses/Deco_Icon_FaceAccessory_001.Deco_Icon_FaceAccessory_001'
        eq(icons3.row({fit = 'SB.glass', slot = 'Glasses', icon = glass}), "Texture2D'" .. glass .. "'", "SB's own icon")
    end,
    -- B17b: an outfit pack whose image is SB's own costume picture keeps it; a face pack with a suit picture takes the glyph.
    a_stock_costume_picture_stays_on_an_outfit_pack = function()
        local suit = '/Game/Art/UI/Texture/Item/NanoSuit/NanoSuit_Icon_BS_20.NanoSuit_Icon_BS_20'
        local icons = make({folder = 'M', textures = setmetatable({}, {__index = function(_, f)
            return tex('/Engine/Transient.' .. f:match('[^/\\]+$')) end})})
        eq(icons.row({fit = 'c.suit', slot = 'FullOutfit', icon = suit}), "Texture2D'" .. suit .. "'", 'full outfit')
        eq(icons.row({fit = 'c.suit', icon = suit}), "Texture2D'" .. suit .. "'", 'no slot')
        eq(icons.row({fit = 'p.face', slot = 'Face', icon = suit}), "Texture2D'/Engine/Transient.face.png'", 'face glyph')
    end,
    -- B12 (run10 to run14: 6151 to 6300 ms on the first Nano Suit list open of a game session): while rows are
    -- built, PNG imports stop once this frame's took BUDGET; the later rows take their glyph and their file waits.
    -- frame_next imports one a call; pass() ends the frame and says one over SLOW.
    row_imports_are_capped_a_frame = function()
        local now = 0
        local icons, spy = make({folder = 'M', clock = function() return now end,
            exists = function(f) return f:find('framed', 1, true) ~= nil end,
            cost = function(f) if f:find('framed', 1, true) then now = now + 0.06 end end,
            textures = setmetatable({}, {__index = function(_, f)
                return tex('/Engine/Transient.' .. f:match('[^/\\]+$'))
            end})})
        local got = {}
        for i = 1, 10 do got[i] = icons.row({fit = 'c' .. i, slot = 'FullOutfit'}) end
        local framed = 0
        for _, f in ipairs(spy.imports) do if f:find('framed', 1, true) then framed = framed + 1 end end
        eq(framed, 1, 'the first import of 60 ms passes the 4 ms budget (perf round 3)')
        eq(got[1], "Texture2D'/Engine/Transient.c1.png'", 'the first rows take their square')
        eq(got[10], "Texture2D'/Engine/Transient.full_outfit.png'", 'a later row the glyph for now')
        eq(icons.waiting(), 9, 'the others wait')
        icons.pass()
        ok(table.concat(spy.logs, ' | '):find('a frame took 60 ms of icon work (1 imports, 0 frames; 9 waiting)', 1,
            true), table.concat(spy.logs, ' | '))
        local fit, path = icons.frame_next()
        eq(fit, 'c2') eq(path, "Texture2D'/Engine/Transient.c2.png'")
        eq(icons.waiting(), 8, 'one a call')
        icons.pass()
        local n = #spy.logs
        icons.pass()
        eq(#spy.logs, n, 'a light frame says nothing')
        eq(icons.row({fit = 'c2', slot = 'FullOutfit'}), "Texture2D'/Engine/Transient.c2.png'", 'cached: no budget')
        for _ = 1, 8 do icons.frame_next(); icons.pass() end -- One a frame: each frame ends with pass().
        eq(icons.waiting(), 0)
        eq(icons.row({fit = 'c10', slot = 'FullOutfit'}), "Texture2D'/Engine/Transient.c10.png'", 'all in at the end')
    end,
    a_file_is_imported_once = function()
        local t = tex('/Engine/Transient.Texture2D_1')
        local icons, spy = make({textures = {['a.png'] = t}})
        eq(icons.path('a.png'), "Texture2D'/Engine/Transient.Texture2D_1'")
        eq(icons.path('a.png'), "Texture2D'/Engine/Transient.Texture2D_1'")
        eq(#spy.imports, 1)
        t.IsValid = function() return false end -- collected: imported again
        icons.path('a.png') eq(#spy.imports, 2)
        icons.forget() icons.path('a.png') eq(#spy.imports, 3, 'forget drops the cache')
        -- Task 10 fix: a new preview picture of the file: drop makes the next path import it again.
        t.IsValid = function() return true end -- live again
        icons.drop('a.png') icons.path('a.png') eq(#spy.imports, 4, 'drop: imported again')
        icons.path('a.png') eq(#spy.imports, 4, 'then cached')
    end,
    an_import_failure_is_nil_and_logged_once = function()
        local icons, spy = make({textures = {['b.png'] = 'raise'}})
        eq(icons.path('b.png'), nil) eq(icons.path('b.png'), nil) eq(icons.path('c.png'), nil)
        eq(#spy.logs, 2, 'once per file')
        ok(spy.logs[1]:find('b.png', 1, true), spy.logs[1])
    end,
    a_stock_row_takes_its_table_icon = function()
        local icons = make()
        eq(icons.row({fit = 'SB.x', display = true, icon = '/Game/I/X.X'}), "Texture2D'/Game/I/X.X'")
    end,
    a_suit_takes_its_picture_then_the_glyph_then_sbs_icon = function()
        local pic = tex('/Engine/Transient.Pic')
        local glyph = tex('/Engine/Transient.Glyph')
        local files = {}
        local icons, spy = make({folder = 'M', exists = function(f) return f:find('full.png', 1, true) ~= nil end,
            textures = setmetatable(files, {__index = function(_, f)
                if f:find('full.png', 1, true) then return pic end
                if f:find('full_outfit.png', 1, true) then return glyph end
            end})})
        eq(icons.row({fit = 'c.suit'}), "Texture2D'/Engine/Transient.Pic'")
        ok(spy.imports[1]:find('closet-thumbs', 1, true), spy.imports[1])
        local icons2 = make({textures = setmetatable({}, {__index = function(_, f)
            if f:find('full_outfit.png', 1, true) then return glyph end
        end})})
        eq(icons2.row({fit = 'c.suit'}), "Texture2D'/Engine/Transient.Glyph'")
        eq(icons2.row({id = 'reset', action = 'reset'}), "Texture2D'/Engine/Transient.Glyph'", 'an action row')
        local icons3 = make()
        eq(icons3.row({fit = 'c.suit'}), Icons.DEFAULT) eq(icons3.row({fit = 'p.ear'}), Icons.DEFAULT)
        eq(icons3.row({fit = 'p.hair'}), nil, 'a hair tile keeps SB\'s icon')
    end,
    -- Game check of 77d1e14c: framing in row() cost 4520 ms on the salon's open frame. A row never frames: it takes
    -- the pack image and its fit waits once; frame_next frames one waiting icon a call and says 'framed N of M'.
    a_row_never_frames_and_frame_next_frames_one = function()
        local Thumbs = require('closet.thumbs')
        local ensure, prepare = Thumbs.ensure_framed, Thumbs.prepare
        local asked, prepared, done = {}, {}, {}
        Thumbs.prepare = function(root) prepared[#prepared + 1] = root end
        Thumbs.ensure_framed = function(root, fit, source)
            asked[#asked + 1] = fit
            if source == '/Game/P/Gone.Gone' then return nil, 'no texture' end
            done[Thumbs.framed_file(root, fit)] = true
            return Thumbs.framed_file(root, fit), nil, 0.012, 'parts'
        end
        local framed = tex('/Engine/Transient.Framed')
        local icons, spy = make({folder = 'M', exists = function(f) return done[f] == true end,
            textures = setmetatable({}, {__index = function(_, f) if done[f] then return framed end end})})
        eq(#prepared, 1, 'the folder prepared at load')
        eq(icons.row({fit = 'p.hair', icon = '/Game/P/H.H'}), "Texture2D'/Game/P/H.H'", 'the pack image for now')
        icons.row({fit = 'p.hair', icon = '/Game/P/H.H'})
        icons.row({fit = 'p.gone', icon = '/Game/P/Gone.Gone'})
        icons.row({fit = 'c.suit', icon = '/Game/P/S.S'})
        eq(#asked, 0, 'no frame while rows are built')
        eq(icons.waiting(), 3, 'each fit waits once')
        local fit, path, t = icons.frame_next()
        eq(fit, 'p.hair') eq(path, "Texture2D'/Engine/Transient.Framed'") ok(t == framed, 'its texture')
        eq(#asked, 1, 'one frame a call')
        eq(icons.frame_next(), nil, 'B12: an image that does not load ends the call')
        eq(#asked, 2, 'one try a call, also when it fails')
        fit = icons.frame_next()
        eq(fit, 'c.suit', 'the next one at the next call')
        eq(icons.waiting(), 0)
        eq(icons.frame_next(), nil, 'nothing left')
        local said = table.concat(spy.logs, ' | ')
        ok(said:find('framed 1 of 3 (p.hair', 1, true), said)
        ok(said:find('framed 2 of 3 (c.suit', 1, true), said)
        ok(said:find('p.gone image /Game/P/Gone.Gone did not load', 1, true), said)
        eq(icons.row({fit = 'p.hair', icon = '/Game/P/H.H'}), "Texture2D'/Engine/Transient.Framed'", 'framed after')
        Thumbs.ensure_framed, Thumbs.prepare = ensure, prepare
    end,
    -- B15 (game check of 0e3cff2c: most CNS Head rows drew a generic suit outline): a pack image that does not load
    -- gives its rows their slot's glyph; each fit's icon decision is said once with its OutfitImage.
    a_pack_image_that_does_not_load_gives_the_glyph = function()
        local Thumbs = require('closet.thumbs')
        local ensure = Thumbs.ensure_framed
        Thumbs.ensure_framed = function() return nil, 'no texture' end
        local icons, spy = make({folder = 'M', textures = setmetatable({}, {__index = function(_, f)
            if f:find('icons', 1, true) then return tex('/Engine/Transient.Glyph') end
        end})})
        local img = '/Game/OutfitMods/P/Mask_Icon.Mask_Icon' -- A pack's own image (B17: a stock UI one takes the glyph).
        local row = {fit = 'p.mask', slot = 'Mask', icon = img}
        eq(icons.row(row), "Texture2D'" .. img .. "'", 'the pack image first')
        eq(icons.frame_next(), nil, 'not framed')
        eq(icons.row(row), "Texture2D'/Engine/Transient.Glyph'", 'then the glyph')
        Thumbs.ensure_framed = ensure
        local said = table.concat(spy.logs, ' | ')
        ok(said:find('closet icons: p.mask (Mask): pack image, framed at a later frame; OutfitImage ' .. img, 1, true),
            said)
        ok(said:find('p.mask image ' .. img .. ' did not load: its rows take the glyph', 1, true), said)
        local n = 0
        for _, l in ipairs(spy.logs) do if l:find('closet icons: p.mask (', 1, true) then n = n + 1 end end
        eq(n, 1, 'the decision said once')
        icons.row({fit = 'c.suit', slot = 'Mask'})
        ok(table.concat(spy.logs, ' | '):find('c.suit (Mask): glyph: no OutfitImage; OutfitImage none', 1, true))
    end,
    -- Review of 8a2c3e45 (B12): a failing lookup (find, LoadAsset, find) took 120 to 170 ms in one call. frame_next
    -- takes one engine step a call; the third call says it did not load and marks it.
    a_failing_lookup_takes_one_engine_step_a_call = function()
        local Thumbs = require('closet.thumbs')
        local find, fs, la = Thumbs.find, Thumbs.fs, LoadAsset
        local steps, files = 0, {}
        Thumbs.find = function() steps = steps + 1 end
        LoadAsset = function() steps = steps + 1 end
        Thumbs.fs = {exists = function() return false end, read = function(p) return files[p] end,
            write = function(p, v) files[p] = v end}
        -- A fixed clock: the real one made the logged '0 ms' read '1 ms' on a slow run.
        local icons, spy = make({folder = 'M', clock = function() return 0 end})
        icons.row({fit = 'p.gone', icon = '/Game/P/Gone.Gone'})
        icons.row({fit = 'c.suit', icon = '/Game/P/S.S'})
        for call = 1, 3 do
            eq(icons.frame_next(), nil)
            eq(steps, call, 'one engine step in call ' .. call)
            icons.pass()
        end
        eq(icons.waiting(), 1, 'the next fit waits for the next call')
        Thumbs.find, Thumbs.fs, LoadAsset = find, fs, la
        eq(files[Thumbs.none_file('M', 'p.gone')], '/Game/P/Gone.Gone', 'marked')
        ok(table.concat(spy.logs, ' | '):find('p.gone image /Game/P/Gone.Gone did not load: its rows take the glyph'
            .. ' (0 ms in 3 steps, one a frame)', 1, true), table.concat(spy.logs, ' | '))
    end,
    -- A frame whose row imports took BUDGET does no frame_next work; the next frame goes on.
    frame_next_waits_when_the_frame_took_its_budget = function()
        local Thumbs = require('closet.thumbs')
        local ensure = Thumbs.ensure_framed
        local asked = 0
        Thumbs.ensure_framed = function() asked = asked + 1; return nil, 'later' end
        local now = 0
        local icons = make({folder = 'M', clock = function() return now end,
            exists = function(f) return f == Thumbs.framed_file('M', 'c1') end,
            cost = function() now = now + Icons.BUDGET end,
            textures = setmetatable({}, {__index = function() return tex('/Engine/Transient.T') end})})
        icons.row({fit = 'c1', slot = 'FullOutfit'})
        icons.row({fit = 'p.hair', icon = '/Game/P/H.H'})
        eq(icons.frame_next(), nil) eq(asked, 0, 'no lookup in a frame over its budget')
        icons.pass()
        icons.frame_next()
        eq(asked, 1, 'the next frame goes on')
        Thumbs.ensure_framed = ensure
    end,
    -- A hair pack with no OutfitImage and no preview picture: said once (its tile shows the glyph or SB's icon).
    a_hair_pack_with_no_image_is_said_once = function()
        local icons, spy = make({folder = 'M'})
        icons.row({fit = 'p.hair'}) icons.row({fit = 'p.hair'})
        local n = 0
        for _, l in ipairs(spy.logs) do if l:find('p.hair has no OutfitImage', 1, true) then n = n + 1 end end
        eq(n, 1)
    end,
    hair_and_earring_take_their_glyph = function()
        local seen = {}
        local icons = make({textures = setmetatable({}, {__index = function(_, f)
            seen[#seen + 1] = f
            return tex('/Engine/Transient.G' .. #seen)
        end})})
        icons.row({fit = 'p.hair'}) icons.row({fit = 'p.ear'})
        ok(seen[1]:find('hair.png$'), seen[1]) ok(seen[2]:find('earring.png$'), seen[2])
    end,
})
