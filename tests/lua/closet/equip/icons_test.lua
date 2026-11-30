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
    return ({['p.hair'] = {Slot = 'Hair'}, ['p.ear'] = {Slot = 'EarringL'}, ['c.suit'] = {Slot = 'FullOutfit'}})[id]
end}
local Icons = require('closet.equip.icons')

local function tex(path) return F.obj('T', {GetFullName = function() return 'Texture2D ' .. path end}) end
local function make(o)
    local spy = {imports = {}, logs = {}}
    local textures = o and o.textures or {}
    local icons = Icons.new({log = function(m) spy.logs[#spy.logs + 1] = m end, folder = o and o.folder,
        exists = o and o.exists or function() return false end,
        import = function(file)
            spy.imports[#spy.imports + 1] = file
            local t = textures[file]
            if t == 'raise' then error('bad png') end
            return t
        end})
    return icons, spy
end

return run('icons', {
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
    a_region_row_takes_its_slot_glyph = function()
        local seen = {}
        local icons = make({folder = 'M', exists = function() return true end,
            textures = setmetatable({}, {__index = function(_, f)
                seen[#seen + 1] = f
                return tex('/Engine/Transient.G' .. #seen)
            end})})
        icons.row({fit = 'c.suit', slot = 'Gloves', icon = '/Game/P/S.S'})
        icons.row({id = 'slot:Eyes', header = true, slot = 'Eyes'})
        eq(#seen, 2, 'no picture, no pack image') ok(seen[1]:find('gloves.png$'), seen[1])
        ok(seen[2]:find('eyes.png$'), seen[2])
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
