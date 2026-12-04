-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Our tiles in SB's Hair Salon grid (closet/equip/salon.lua) over a fake WB_HairSalonGridList_C and its TileView
-- (tests/lua/closet/equip/fakes.lua): added once after SB's styles with an inert Index, back once after a rebuild,
-- forgotten when the salon goes, a freed grid never read. Indices are the engine's (0-based).
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local Salon = require('closet.equip.salon')
local CHUNK = Salon.CHUNK
Salon.CHUNK = math.huge -- Every fill in one step (a_fill_adds_chunk_tiles_a_step checks the chunks).
local BUDGET = Salon.BUDGET
Salon.BUDGET = math.huge -- No clock cut (a_fill_step_ends_at_its_budget checks it).

local function sb(n)
    local out = {}
    for i = 1, n do out[i] = F.tile(i - 1) end
    return out
end
local function grid(items)
    local g = F.widget('WB_HairSalonGridList', 4)
    g.TileView_ItemList = F.view(items)
    return g
end
local function make(g, o)
    o = o or {}
    local spy = {rows = {}, logs = {}}
    local s = Salon.new({find = function() return g.now end, log = function(m) spy.logs[#spy.logs + 1] = m end,
        icon = o.icon, hiding = o.hiding,
        rows = o.rows or function(owned)
            spy.rows[#spy.rows + 1] = owned
            return F.rows(o.n or 3, 'pack:h')
        end})
    return s, spy
end

return run('salon', {
    -- A tick over the same tiles at the same places keeps the last split's tables (15.9 KB a tick over
    -- these fakes before, 11.5 after); SB's rebuild (other tiles) splits and fills again.
    an_unchanged_grid_keeps_its_split = function()
        local clock, t = Salon.clock, 0
        Salon.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local g = grid(sb(22))
            local tv = g.TileView_ItemList
            local s, spy = make({now = g}, {n = 20})
            for _ = 1, 30 do t = t + 0.1; s.tick() end
            collectgarbage('collect') collectgarbage('stop')
            local before = collectgarbage('count')
            for _ = 1, 20 do t = t + 0.1; s.tick() end
            local kb = (collectgarbage('count') - before) / 20
            collectgarbage('restart')
            ok(kb < 13.5, ('%.3f KB a tick'):format(kb))
            ok(table.concat(spy.logs, ' | '):find('salon: tiles unchanged since the last read', 1, true),
                table.concat(spy.logs, ' | '))
            tv.items = sb(22) -- SB rebuilt its grid: our tiles gone.
            t = t + 0.1; s.tick()
            eq(#tv.items, 42, 'filled again') eq(#spy.rows, 2)
        end)
        Salon.clock = clock
        collectgarbage('restart')
        if not good then error(why, 0) end
    end,
    -- (salon passes 17-27 ms in the game check of 43ebf5e7): an idle tick reads SB's tile names once a
    -- Salon.NAMES s (a new set of tiles at once) and checks our tiles by address, no full name a tile.
    an_idle_salon_tick_rests_names_and_full_names = function()
        local clock, t = Salon.clock, 0
        Salon.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local g = grid(sb(22))
            local tv = g.TileView_ItemList
            local s, spy = make({now = g}, {n = 20})
            s.tick()
            local names, fulls = 0, 0
            for _, x in ipairs(tv.items) do
                local name = x.ItemName
                x.ItemName = nil
                setmetatable(x, {__index = function(_, k) if k == 'ItemName' then names = names + 1; return name end end})
                local gf = x.GetFullName
                x.GetFullName = function(...) fulls = fulls + 1; return gf(...) end
            end
            local ticks = 20
            for _ = 1, ticks do t = t + 0.1; s.tick() end
            eq(#tv.items, 42, 'intact: no refill')
            ok(names <= 22 * math.ceil(ticks * 0.1 / Salon.NAMES), names .. ' names in ' .. ticks .. ' ticks')
            eq(fulls, 0, 'no full name of a tile')
            ok(table.concat(spy.logs, ' | '):find("SB's tile names read on a new set of tiles", 1, true),
                table.concat(spy.logs, ' | '))
            names = 0
            table.remove(tv.items, 1) -- SB's new set: read at once.
            t = t + 0.01; s.tick()
            ok(names >= 21, names .. ' names on a new set')
        end)
        Salon.clock = clock
        if not good then error(why, 0) end
    end,
    -- Measured in game (salon 73 ms at its open): a fill adds at most CHUNK tiles a step, in order, read intact
    -- meanwhile; one line at its end; aim waits for the whole fill.
    a_fill_adds_chunk_tiles_a_step = function()
        Salon.CHUNK = CHUNK
        local good, why = pcall(function()
            F.reset()
            local g = grid(sb(4))
            local tv = g.TileView_ItemList
            local n = CHUNK * 2 + 3
            local s, spy = make({now = g}, {n = n})
            s.tick()
            eq(#tv.items, 4 + CHUNK, 'the first step') eq(s.filling(), true)
            eq(s.aim('pack:h1'), false, 'no aim before the whole fill')
            local steps = 1
            while s.filling() and steps < 20 do
                local before = #tv.items
                s.fill_step()
                steps = steps + 1
                eq(#tv.items - before <= CHUNK, true, 'no step adds more than CHUNK tiles')
            end
            eq(steps, math.ceil(n / CHUNK)) eq(#tv.items, 4 + n) eq(#spy.rows, 1, 'no refill')
            for i = 1, n do eq(tv.items[4 + i].ItemName, 'Ours ' .. i, 'in order') end
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('tiles added', 1, true) then said = said + 1 end end
            eq(said, 1, 'one line at the end')
            s.tick() eq(#spy.rows, 1, 'intact after the fill')
        end)
        Salon.CHUNK = math.huge
        if not good then error(why, 0) end
    end,
    -- Review of 94dc11b5: a step also ends once its tiles took BUDGET s (at least one tile a step).
    a_fill_step_ends_at_its_budget = function()
        local clock, t = Salon.clock, 0
        Salon.BUDGET = BUDGET
        Salon.clock = function() t = t + 0.0015; return t end -- Each read 1.5 ms later.
        local good, why = pcall(function()
            F.reset()
            local g = grid(sb(4))
            local tv = g.TileView_ItemList
            local s = make({now = g}, {n = 10})
            s.tick()
            local first = #tv.items - 4
            eq(first > 0 and first < 10, true, 'the first step stopped at its budget')
            local steps = 1
            while s.filling() and steps < 20 do
                local before = #tv.items
                s.fill_step()
                steps = steps + 1
                eq(#tv.items - before <= 3, true, 'no step adds more than its budget holds')
            end
            eq(#tv.items, 14, 'all tiles in')
        end)
        Salon.clock, Salon.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    -- The salon's master: the first outer of the live view that is a WB_HairSalon_Master_C.
    master_is_the_views_salon_master = function()
        F.reset()
        local g = grid(sb(3))
        local tv = g.TileView_ItemList
        local s = make({now = g})
        s.tick()
        local master = F.obj('WB_HairSalon_Master_C', {GetFullName = function()
            return 'WB_HairSalon_Master_C /Engine/Transient.WB_HairSalon_Master_C_77' end})
        local tree = F.obj('WidgetTree', {GetOuter = function() return master end})
        local grid = F.obj('WB_HairSalonGridList_C', {GetOuter = function() return tree end})
        tv.GetOuter = function() return grid end
        eq(s.master(), master)
        -- Kept by its address while it lives (no outer walk a frame); a freed one is walked for again.
        local outers = 0
        tv.GetOuter = function() outers = outers + 1; return nil end
        eq(s.master(), master, 'kept') eq(outers, 0, 'no walk')
        F.free(master)
        eq(s.master(), nil) eq(outers, 1, 'walked again')
    end,
    -- SB's salon header (Text_Header_Title, _1, _3 on the master) for the page to hide; none off the salon.
    chrome_is_the_salon_header = function()
        F.reset()
        local g = grid(sb(3))
        local tv = g.TileView_ItemList
        local s = make({now = g})
        eq(#s.chrome(), 0, 'no salon: none')
        s.tick()
        local a, b, c = F.widget('Text_Header_Title', 0), F.widget('Text_Header_Title_1', 0), F.widget('Text_Header_Title_3', 0)
        -- Game check of 6baae99f: the 'Gwen' logo is Image_Signboard inside the WB_Shop_Signboard user widget.
        local sign = F.widget('WB_Shop_Signboard', 4)
        local master = F.obj('WB_HairSalon_Master_C', {GetFullName = function()
            return 'WB_HairSalon_Master_C /Engine/Transient.WB_HairSalon_Master_C_77' end,
            Text_Header_Title = a, Text_Header_Title_1 = b, Text_Header_Title_3 = c, WB_Shop_Signboard = sign})
        local tree = F.obj('WidgetTree', {GetOuter = function() return master end})
        local gl = F.obj('WB_HairSalonGridList_C', {GetOuter = function() return tree end})
        tv.GetOuter = function() return gl end
        local got = s.chrome()
        eq(#got, 4) eq(got[1], a) eq(got[2], b) eq(got[3], c) eq(got[4], sign, 'the logo signboard')
        -- Game check of 8ed5d184: the 'Gwen' logo Image still drew over the colour page. Every drawn Image of the
        -- master's canvas outside the grid and SelectDetail is chrome too; a collapsed box's Images are not.
        local canvas = F.panel('CanvasPanel_20')
        local logo, footer = F.panel('Image_Logo'), F.panel('Image_shadow_footer_1')
        local shut = F.panel('Overlay_0') shut.vis = 1
        local inside = F.panel('Image_InShut')
        shut:AddChild(inside)
        local detail = F.panel('WB_HairSalon_SelectDetail')
        local deep = F.panel('Image_Detail')
        detail:AddChild(deep)
        local box = F.panel('HB_Root')
        box:AddChild(logo) box:AddChild(detail)
        canvas:AddChild(footer) canvas:AddChild(shut) canvas:AddChild(box)
        master.WidgetTree = F.obj('WidgetTree', {RootWidget = canvas})
        got = s.chrome()
        eq(#got, 6, 'the three headers, the signboard and two drawn Images')
        eq(got[5], footer) eq(got[6], logo)
    end,
    -- F4 (1 Dec 2026): SB's lists showed raw name keys. An SB tile whose ItemName is a raw key gets its words (its
    -- entries drawn again); on SB's tile the detail title (RichTextBlock_Item) gets them too.
    sbs_raw_tile_keys_read_as_words = function()
        F.reset()
        local tiles = sb(3)
        tiles[2].ItemName = '<Item_Hair_Bayonetta_01_Name>'
        local g = grid(tiles)
        local tv = g.TileView_ItemList
        local title = F.text('RichTextBlock_Item', '<Item_Hair_Bayonetta_01_Name>')
        local panel = F.obj('WB_HairSalon_SelectDetail', {RichTextBlock_Item = title})
        local master = F.obj('WB_HairSalon_Master_C', {GetFullName = function()
            return 'WB_HairSalon_Master_C /Engine/Transient.WB_HairSalon_Master_C_77' end,
            WB_HairSalon_SelectDetail = panel})
        local tree = F.obj('WidgetTree', {GetOuter = function() return master end})
        local gl = F.obj('WB_HairSalonGridList_C', {GetOuter = function() return tree end})
        tv.GetOuter = function() return gl end
        local s, spy = make({now = g})
        tv.select(1)
        s.tick()
        eq(tiles[2].ItemName, 'Bayonetta Hair 01', "SB's tile") eq(tiles[1].ItemName, 'Hair 0', 'a name left alone')
        eq(F.count('RegenerateAllEntries'), 1, 'its entries drawn again')
        eq(title.t, 'Bayonetta Hair 01', 'the detail title on SB tile')
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('closet names: Item_Hair_Bayonetta_01_Name', 1, true) then said = said + 1 end end
        eq(said, 1)
        F.reset() s.tick()
        eq(F.count('RegenerateAllEntries'), 0, 'once')
    end,
    -- The salon keeps SB's last style name on our tiles: the TextBlock under this salon master that shows the last SB
    -- tile's name is found once (one walk) and gets our tile's text; SB's text back on an SB tile.
    our_tile_shows_its_name_in_the_detail = function()
        F.reset()
        local g = grid(sb(12))
        local tv = g.TileView_ItemList
        tv.GetFullName = function() return 'TileView /T.WB_HairSalon_Master_C_77.WidgetTree.TileView_ItemList' end
        local name = F.text('Text_Name', 'Hair 3')
        name.GetFullName = function() return 'TextBlock /T.WB_HairSalon_Master_C_77.WidgetTree.Text_Name' end
        local other = F.text('Text_Other', 'Hair 3') -- Another menu's block with the same text: not it.
        other.GetFullName = function() return 'TextBlock /T.WB_Shop_C_1.WidgetTree.Text_Other' end
        local walks = 0
        FindAllOf = function(c) if c == 'TextBlock' then walks = walks + 1; return {other, name} end end
        local s, spy = make({now = g})
        local good, why = pcall(function()
            tv.select(3) s.tick()
            eq(name.t, 'Hair 3', 'an SB tile: nothing written')
            tv.select(13) s.tick()
            eq(name.t, 'Ours 2') eq(other.t, 'Hair 3') eq(walks, 1)
            tv.select(12) s.tick() eq(name.t, 'Ours 1') eq(walks, 1, 'found once')
            tv.select(4) s.tick() eq(name.t, 'Hair 3', "SB's text back")
            local found = 0
            for _, l in ipairs(spy.logs) do if l:find('salon: the detail name found', 1, true) then found = found + 1 end end
            eq(found, 1)
            s.stop()
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- A tile whose alias reads as a TrivialObject (U.text nil) is left out of owned: our tiles still go in.
    an_unread_alias_is_left_out_of_owned = function()
        F.reset()
        local items = sb(3)
        items[2].ItemAlias = {ToString = setmetatable({}, {__name = 'TrivialObject'})}
        local g = grid(items)
        local s, spy = make({now = g})
        s.tick()
        eq(#g.TileView_ItemList.items, 6, "our 3 tiles after SB's 3")
        eq(spy.rows[1].HR_0, true) eq(spy.rows[1].HR_2, true)
    end,
    tiles_are_added_once_after_sbs = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        local tv = g.TileView_ItemList
        eq(#tv.items, 15)
        for i = 13, 15 do
            local t = tv.items[i]
            eq(t.Index, 11 + 1000 + (i - 13), 'Index from the SALON_INDEX base') eq(t.ItemAlias, 'None')
            eq(t.Equiped, false) eq(t.Purchased, true)
        end
        eq(tv.items[13].ItemName, 'Ours 1')
        s.tick() s.tick() eq(#tv.items, 15)
    end,
    a_rebuild_adds_our_tiles_once = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        g.TileView_ItemList.items = sb(12)
        s.tick() eq(#g.TileView_ItemList.items, 15)
        F.reset()
        s.tick() s.tick() eq(#g.TileView_ItemList.items, 15) same(F.calls, {}, 'nothing removed or added again')
    end,
    a_freed_grid_is_not_touched = function()
        F.reset()
        local g = grid(sb(12))
        local box = {now = g}
        local s = make(box)
        s.tick()
        F.free(g)
        F.reset()
        s.tick()
        eq(F.touched, 0) same(F.calls, {}) eq(s.shown(), false)
        eq(s.selected(), nil) eq(s.worn_alias(), nil) eq(F.touched, 0)
    end,
    stop_removes_our_tiles = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        s.stop()
        eq(F.count('RemoveItem'), 3) eq(#g.TileView_ItemList.items, 12)
        s.tick()
        F.free(g.TileView_ItemList)
        F.reset()
        s.stop()
        eq(F.touched, 0) same(F.calls, {})
    end,
    shown_follows_the_salon = function()
        F.reset()
        local g = grid(sb(12))
        local box = {now = g}
        local s = make(box)
        s.tick() eq(s.shown(), true)
        box.now = nil
        F.reset()
        s.tick() eq(s.shown(), false) same(F.calls, {}, 'forgotten with no engine call')
        g.TileView_ItemList.items = sb(12)
        box.now = g
        s.tick() eq(#g.TileView_ItemList.items, 15, 'added again')
    end,
    -- The closet's options page hides the grid (find then sees none visible): the salon stays up on the live view
    -- and grid() gives the grid to give back; with the page gone a missing grid is the salon going.
    the_grid_hidden_by_our_page_keeps_the_salon = function()
        F.reset()
        local g = grid(sb(12))
        local box, hid = {now = g}, false
        local s = make(box, {hiding = function() return hid end})
        s.tick() eq(s.grid(), g, 'the live grid')
        hid, box.now = true, nil
        s.tick() eq(s.shown(), true, 'still up') eq(s.grid(), g) eq(#g.TileView_ItemList.items, 15, 'no refill')
        hid = false
        s.tick() eq(s.shown(), false) eq(s.grid(), nil)
    end,
    selected_reads_our_tile = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        g.TileView_ItemList.select(13)
        eq(s.selected().id, 'pack:h2', 'our row 2')
        g.TileView_ItemList.select(3)
        eq(s.selected(), nil)
    end,
    -- Measured in game (the salon frames 37 ms, the heap at 97-99 MB): the selection read each frame reads no tile
    -- list (SB's tile count from the last tick); the thumb fit writes our brushes again only when a drawn entry, its
    -- item or the selection changed.
    the_salon_reads_little_each_frame = function()
        F.reset()
        local g = grid(sb(12))
        local tv = g.TileView_ItemList
        local imgs, sets = {}, 0
        function tv:GetDisplayedEntryWidgets()
            local out = {}
            for i, x in ipairs(self.items) do
                imgs[i] = imgs[i] or F.obj('Image', {SetBrushFromTexture = function() sets = sets + 1 end,
                    Brush = {ImageSize = {X = 256, Y = 256}, ResourceObject = F.obj('Texture2D')}})
                local e = self.entries and self.entries[i] or F.obj('Entry', {item = x, Image_Item_Thumb = imgs[i],
                    IsHovered = function() return false end})
                self.entries = self.entries or {}
                self.entries[i] = e
                e.item = x
                out[#out + 1] = e
            end
            return out
        end
        local s = make({now = g})
        s.tick()
        local lists, get = 0, tv.GetListItems
        tv.GetListItems = function(...) lists = lists + 1; return get(...) end
        tv.select(13)
        for _ = 1, 10 do eq(s.selected().id, 'pack:h2') end
        eq(lists, 0, 'no tile list read a frame')
        s.tick()
        sets = 0
        s.tick()
        eq(sets, 0, 'the same entries, items and selection: no brush written')
        tv.select(14)
        s.tick()
        eq(sets, 3, 'the selection moved: our three brushes again')
    end,
    owned_stock_hair_gets_no_tile = function()
        F.reset()
        local g = grid({F.tile(0, 'HR_01'), F.tile(1, 'HR_02')})
        local s, spy = make({now = g})
        s.tick()
        same(spy.rows[1], {HR_01 = true, HR_02 = true})
    end,
    worn_alias_skips_our_tiles = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        g.TileView_ItemList.items[4].Equiped = true
        g.TileView_ItemList.items[14].Equiped = true
        eq(s.worn_alias(), 'HR_3')
    end,
    -- HOVER: the mouse moves only the hovered entry, keys and pad the selection: the last one that moved counts.
    hovered_follows_the_mouse_then_the_pad = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        local tv = g.TileView_ItemList
        tv.select(3)
        eq(s.hovered(), nil, 'an SB tile')
        tv.hover(13)
        eq(s.hovered().id, 'pack:h2', 'the mouse on our tile 2')
        tv.select(12)
        eq(s.hovered().id, 'pack:h1', 'the pad moved last')
        tv.hover(nil)
        eq(s.hovered().id, 'pack:h1')
        F.free(tv)
        F.reset()
        eq(s.hovered(), nil) eq(F.touched, 0)
    end,
    -- The page marks our tiles (worn) on the live view only; a freed view is never read.
    mark_sets_a_prop_on_our_live_tiles = function()
        F.reset()
        local g = grid(sb(12))
        local s = make({now = g})
        s.tick()
        s.mark('Equiped', function(r) return r.id == 'pack:h2' end)
        local items = g.TileView_ItemList.items
        eq(items[14].Equiped, true) eq(items[13].Equiped, false) eq(items[4].Equiped, false, 'SB\'s tiles untouched')
        F.free(g.TileView_ItemList)
        F.reset()
        s.mark('Equiped', function() return true end)
        eq(F.touched, 0) same(F.calls, {})
    end,
    -- Schizo 1 Dec 2026: with a closet hair worn the salon opened on SB's hair (its E badge, the cursor, the studio).
    -- aim(fit) once a view: our worn tile marked Equiped, SB's badge off, the cursor on our tile and scrolled into
    -- view. After a rebuild SB's same badge goes off again with no cursor move; with no closet hair it comes back.
    the_worn_closet_hair_is_aimed_at_on_open = function()
        F.reset()
        local items = sb(12)
        items[4].Equiped = true -- SB's own hair (HR_3).
        local g = grid(items)
        local tv = g.TileView_ItemList
        local s, spy = make({now = g}, {rows = function()
            return {{id = 'pack:a', fit = 'a'}, {id = 'pack:b', fit = 'b'}, {id = 'pack:c', fit = 'c'}}
        end})
        eq(s.aim('b'), false, 'no salon yet')
        s.tick()
        eq(s.aim('b'), true)
        eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 13, 'the cursor on our worn tile')
        eq(tv.scroll_index, 13, 'scrolled into view')
        eq(tv.items[14].Equiped, true, 'our tile marked worn') eq(tv.items[13].Equiped, false)
        eq(tv.items[4].Equiped, false, "SB's E badge off")
        eq(s.worn_alias(), nil, 'no SB tile reads worn')
        eq(s.aim('b'), false, 'once a view') eq(F.count('BP_SetSelectedItem'), 1)
        tv.select(2)
        tv.items[4].Equiped = true -- SB's rebuild marks its hair again.
        table.remove(tv.items, 15) s.tick()
        s.aim('b')
        eq(tv.items[4].Equiped, false, 'off again after the rebuild')
        eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 2, 'the cursor stays where the player put it')
        s.aim(nil)
        eq(tv.items[4].Equiped, true, "SB's badge back with no closet hair")
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('aimed at', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line')
    end,
    an_other_sb_badge_is_left_alone = function()
        F.reset()
        local items = sb(12)
        items[4].Equiped = true
        local g = grid(items)
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function() return {{id = 'pack:a', fit = 'a'}} end})
        s.tick() s.aim('a')
        tv.items[6].Equiped = true -- SB's Apply of another hair: its badge is SB's equip.
        s.tick() s.aim('a')
        eq(tv.items[6].Equiped, true) eq(s.worn_alias(), 'HR_5')
        s.aim(nil)
        eq(tv.items[4].Equiped, false, 'the old badge stays off: SB marks another')
    end,
    -- Review of a0bc1184: SB's Apply of the hair whose badge aim took off sets that badge again on the same tile. aim
    -- leaves it on (SB's badge goes off once a fill), so the page's SB-equip rule reads it and drops the closet hair.
    sbs_apply_of_the_hair_aim_took_off_stays = function()
        F.reset()
        local items = sb(12)
        items[4].Equiped = true
        local g = grid(items)
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function() return {{id = 'pack:a', fit = 'a'}} end})
        s.tick() s.aim('a')
        eq(tv.items[4].Equiped, false, 'off at open')
        tv.items[4].Equiped = true -- SB's Apply of that same hair.
        s.tick() s.aim('a')
        eq(tv.items[4].Equiped, true, 'SB\'s equip stays') eq(s.worn_alias(), 'HR_3')
    end,
    -- Game check of 03602efe: after Apply the E badge moves at once. A closet hair worn: our tile marked, SB's
    -- old badge off, the drawn entries made again. SB's hair worn (the closet hair off): our tile unmarked, made again.
    the_worn_badge_moves_at_apply = function()
        F.reset()
        local items = sb(12)
        items[4].Equiped = true -- SB's hair HR_3 worn.
        local g = grid(items)
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function() return {{id = 'pack:a', fit = 'a'}, {id = 'pack:b', fit = 'b'}} end})
        s.tick()
        F.reset()
        s.mark('Equiped', function(r) return r.fit == 'a' end) -- Apply on our tile a.
        eq(tv.items[13].Equiped, true, 'our tile badged') eq(tv.items[4].Equiped, false, "SB's old badge off")
        eq(F.count('RegenerateAllEntries'), 1, 'the drawn entries made again')
        F.reset()
        s.mark('Equiped', function(r) return r.fit == 'a' end)
        eq(F.count('RegenerateAllEntries'), 0, 'no change: not made again')
        s.mark('Equiped', function(r) return r.fit == 'b' end) -- Apply on our tile b.
        eq(tv.items[13].Equiped, false) eq(tv.items[14].Equiped, true)
        eq(F.count('RegenerateAllEntries'), 1)
        tv.items[6].Equiped = true -- SB's Apply of HR_5: the page drops the closet hair.
        F.reset()
        s.mark('Equiped', function() return false end)
        eq(tv.items[14].Equiped, false, 'our badge off') eq(tv.items[6].Equiped, true, "SB's new badge stays")
        eq(F.count('RegenerateAllEntries'), 1)
        s.aim(nil)
        eq(tv.items[4].Equiped, false, 'the old SB badge stays off: SB marks another')
    end,
    -- Review of 6cf08ef0 (case a): Apply on SB's tile HR_5 wears its stock fit SB.HR_5. rows.lua leaves that hair out
    -- of our tiles, so SB's HR_5 tile shows it worn and SB's badge on HR_3 goes off (display only). worn_alias skips
    -- our mark, so the page reads no SB equip. A stock fit by its Alias moves the mark. SB's rebuild gets it again.
    -- SB's Apply of another hair reads as SB's equip. With no closet hair SB's own badge comes back.
    sbs_tile_of_the_worn_stock_hair_shows_worn = function()
        local Fits = require('closet.fits')
        local was = Fits.PACKS
        Fits.PACKS = {['SB.Hair_Twin'] = {Slot = 'Hair', Alias = 'HR_7'}}
        local good, why = pcall(function()
            F.reset()
            local items = sb(12)
            items[4].Equiped = true -- SB's own hair HR_3.
            local g = grid(items)
            local tv = g.TileView_ItemList
            local s, spy = make({now = g}, {rows = function() return {{id = 'pack:a', fit = 'a'}} end})
            s.tick()
            F.reset()
            eq(s.aim('SB.HR_5'), false, 'no cursor move')
            eq(items[6].Equiped, true, "SB's HR_5 tile marked worn") eq(items[4].Equiped, false, "SB's HR_3 badge off")
            eq(tv.items[13].Equiped, false, 'our tile not worn')
            eq(s.worn_alias(), nil, 'our mark is no SB equip')
            eq(F.count('RegenerateAllEntries'), 1, 'the drawn entries made again')
            s.aim('SB.HR_5')
            eq(F.count('RegenerateAllEntries'), 1, 'once a fit')
            s.aim('SB.Hair_Twin')
            eq(items[8].Equiped, true, 'the tile of its Alias') eq(items[6].Equiped, false, 'our old mark off')
            eq(s.worn_alias(), nil)
            items[4].Equiped, items[8].Equiped = true, false -- SB rebuilt its grid: its own badge back, ours gone.
            table.remove(tv.items, 13) s.tick() s.aim('SB.Hair_Twin')
            eq(items[8].Equiped, true, 'marked again after the rebuild') eq(items[4].Equiped, false)
            items[10].Equiped = true -- SB's Apply of HR_9.
            eq(s.worn_alias(), 'HR_9', "SB's equip read")
            items[10].Equiped = false
            s.aim(nil)
            eq(items[8].Equiped, false, 'our mark off') eq(items[4].Equiped, true, "SB's own badge back")
            local said = 0
            for _, m in ipairs(spy.logs) do
                if m:find("SB's tile of the worn stock hair", 1, true) then said = said + 1 end
            end
            eq(said, 1, 'one line')
        end)
        Fits.PACKS = was
        ok(good, why)
    end,
    -- Review of 6cf08ef0 (case b): a closet pack hair worn took SB's HR_3 badge off. Apply on SB's own HR_3 tile wears
    -- SB.HR_3: that tile shows E again, no SB equip read. A closet tile worn after it takes our mark off, the badge to
    -- give back still HR_3.
    apply_on_sbs_own_tile_after_a_closet_hair_marks_it = function()
        F.reset()
        local items = sb(12)
        items[4].Equiped = true -- SB's own hair HR_3 (Poppin' Twin Tails).
        local g = grid(items)
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function() return {{id = 'pack:a', fit = 'a'}} end})
        s.tick() s.aim('a')
        eq(items[4].Equiped, false, ': off under the closet hair')
        s.mark('Equiped', function() return false end) -- Apply on SB's HR_3 tile: our tile a off.
        s.aim('SB.HR_3')
        eq(items[4].Equiped, true, 'HR_3 shows E') eq(tv.items[13].Equiped, false)
        eq(s.worn_alias(), nil, 'no SB equip read')
        s.mark('Equiped', function(r) return r.fit == 'a' end) -- Select on our tile a.
        eq(items[4].Equiped, false, 'our mark off') eq(tv.items[13].Equiped, true)
        s.aim('a')
        s.mark('Equiped', function() return false end)
        s.aim(nil)
        eq(items[4].Equiped, true, "SB's HR_3 badge back")
    end,
    make_tile_never_uses_minus_one = function()
        F.reset()
        local tv = F.view()
        local src = F.tile(4, 'HR_04')
        local t = Salon.make_tile(F.TILE_CLASS, tv, src, 1004)
        eq(t.Index, 1004) eq(t.ItemAlias, 'None') eq(t.Equiped, false) eq(t.Purchased, true)
        eq(t.IconAssetPath, src.IconAssetPath)
        eq(t.RedDotState, 2, 'no red dot') eq(t.bNeedPlayAddGoods, false) eq(t.bAddedByFriendShipLevelUp, false)
        F.reset()
        eq(Salon.make_tile(nil, tv, src, 1004), nil) same(F.calls, {})
    end,
    a_tile_takes_its_icon_or_keeps_sbs = function()
        F.reset()
        local g = grid(sb(2))
        local s = make({now = g}, {icon = function(row) return row.id == 'pack:h1' and "Texture2D'/T.T'" or nil end})
        s.tick()
        local tv = g.TileView_ItemList
        eq(tv.items[3].IconAssetPath, "Texture2D'/T.T'") eq(tv.items[4].IconAssetPath, tv.items[1].IconAssetPath)
    end,
    -- reicon: an icon framed after the tiles went in (closet/equip/icons.lua's frame_next) goes on that fit's tile
    -- (IconAssetPath) and on its shown entry's thumb (SetBrushFromTexture); other tiles are left alone.
    a_framed_icon_goes_on_its_tile = function()
        F.reset()
        local g = grid(sb(2))
        local s, spy = make({now = g}, {rows = function()
            return {{id = 'pack:a', text = 'A', fit = 'a'}, {id = 'pack:b', text = 'B', fit = 'b'}}
        end})
        s.tick()
        local tv = g.TileView_ItemList
        local imgs = {}
        function tv:GetDisplayedEntryWidgets()
            local out = {}
            for i, x in ipairs(self.items) do
                imgs[i] = imgs[i] or F.obj('Image', {SetBrushFromTexture = function(img, t, match)
                    img.tex, img.match = t, match
                end})
                out[#out + 1] = F.obj('Entry', {item = x, Image_Item_Thumb = imgs[i],
                    IsHovered = function() return false end})
            end
            return out
        end
        local tex = F.obj('Texture2D')
        eq(s.reicon('b', "Texture2D'/F.F'", tex), 1)
        eq(tv.items[4].IconAssetPath, "Texture2D'/F.F'") ok(tv.items[3].IconAssetPath ~= "Texture2D'/F.F'", 'a kept')
        ok(imgs[4].tex == tex, 'the shown entry takes the texture') eq(imgs[4].match, false)
        eq(imgs[3].tex, nil, 'the other entry left alone') eq(imgs[1].tex, nil, "SB's entry left alone")
        eq(s.reicon('none', "Texture2D'/F.F'", tex), 0)
        -- Game check of 8ed5d184: tiles blank after the swap. One line a Lua load names the tile's brush after it.
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('salon: tile brush after the framed icon of b: ', 1, true) then said = said + 1 end end
        eq(said, 1, 'the brush said once')
        s.reicon('a', "Texture2D'/F.F'", tex)
        said = 0
        for _, l in ipairs(spy.logs) do if l:find('salon: tile brush after', 1, true) then said = said + 1 end end
        eq(said, 1, 'once a Lua load')
    end,
    -- Measured in game (salon 0.1 KB a pass idle on the top screen): with no salon a list read made the forget's six
    -- tables each time. Forget runs once a salon goes; reads with no salon make nothing.
    no_salon_reads_make_no_tables = function()
        F.reset()
        local g = grid(sb(2))
        local s, spy = make(g)
        g.now = g
        s.tick()
        eq(s.shown(), true)
        g.now = nil
        s.tick()
        eq(s.shown(), false, 'forgotten when it went')
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 100 do s.tick() end
        local kb = (collectgarbage('count') - before) / 100
        collectgarbage('restart')
        ok(kb < 0.01, ('%.3f KB a read with no salon'):format(kb))
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('no tables made at reads with none', 1, true) then
            said = said + 1 end end
        eq(said, 1, 'said once')
        g.now = g
        s.tick()
        eq(s.shown(), true, 'back when it shows again')
    end,
    -- Measured in game (after Take picture the list rows kept the old picture; the salon tile's thumb took it): any
    -- other Image of the shown tile that still drew the tile's old icon takes the new picture too; one line a Lua load.
    a_new_picture_goes_on_every_image_of_its_tile = function()
        F.reset()
        local g = grid(sb(2))
        local s, spy = make({now = g}, {rows = function()
            return {{id = 'pack:a', text = 'A', fit = 'a'}, {id = 'pack:b', text = 'B', fit = 'b'}}
        end, icon = function(row) return "Texture2D'/Old/" .. row.fit .. "'" end})
        s.tick()
        local tv = g.TileView_ItemList
        local function image(name, res)
            local i = F.panel(name)
            i.Brush = {ResourceObject = res}
            function i:SetBrushFromTexture(t, match) self.tex, self.match = t, match end
            return i
        end
        local old = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /Old/b' end})
        local thumb, focus, frame = image('Image_Item_Thumb', old), image('Image_Focus_Icon', old), image('Image_Frame', F.BG)
        local root = F.panel('Overlay')
        root:AddChild(thumb) root:AddChild(focus) root:AddChild(frame)
        local entry = F.obj('Entry', {item = tv.items[4], Image_Item_Thumb = thumb, IsHovered = function() return false end,
            WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        function tv:GetDisplayedEntryWidgets() return {entry} end
        local tex = F.obj('Texture2D_New')
        eq(s.reicon('b', "Texture2D'/New/b'", tex), 1)
        ok(thumb.tex == tex, 'its thumb') ok(focus.tex == tex, 'its other Image that drew the old icon')
        eq(focus.match, false) eq(frame.tex, nil, 'its frame left alone')
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('drew the old icon: given the new one', 1, true) then
            said = said + 1 end end
        eq(said, 1)
    end,
    -- Our pack icons take SB's brush size and no render scale: SetRenderScale on the tile's Image (0904b09c) left every
    -- custom tile blank (game check of 8498f988). The pad inside SB's frame is in the framed PNG (closet/thumbs.lua
    -- INSET). One line a Lua load names SB's tile Image and ours. The entry's slot is never sized (SetSize wrapped the
    -- grid at 4 columns in 7fa3a457).
    our_icons_take_no_render_scale = function()
        F.reset()
        local g = grid(sb(2))
        local tv = g.TileView_ItemList
        local s, spy = make({now = g}, {rows = function() return {{id = 'pack:a', text = 'A', fit = 'a'}} end})
        local imgs = {}
        function tv:GetDisplayedEntryWidgets()
            local out = {}
            for i, x in ipairs(self.items) do
                imgs[i] = imgs[i] or F.obj('Image', {Brush = {ImageSize = {X = 256, Y = 256}},
                    SetRenderScale = function() error('no render scale on a tile image') end,
                    SetBrushSize = function(img, v) img.size = v end})
                out[#out + 1] = F.obj('Entry', {item = x, Image_Item_Thumb = imgs[i], IsHovered = function() return false end,
                    Slot = {SetSize = function() error('the entry slot is never sized') end}})
            end
            return out
        end
        eq(Salon.THUMB_SCALE, nil, 'no render scale')
        s.tick() s.tick()
        eq(imgs[3].size.X, 256, "SB's frame size")
        local sb_line, our_line = 0, 0
        for _, l in ipairs(spy.logs) do
            if l:find("salon: SB's tile image: ", 1, true) then sb_line = sb_line + 1 end
            if l:find('salon: our tile image: ', 1, true) and l:find('size 256x256', 1, true) then our_line = our_line + 1 end
        end
        eq(sb_line, 1, 'once') eq(our_line, 1, 'once, with its brush size')
        -- Game check of 6baae99f (a gap at row 2 column 1): one line per drawn entry, once a Lua load.
        local entry_lines = {}
        for _, l in ipairs(spy.logs) do
            if l:find('salon: entry ', 1, true) then entry_lines[#entry_lines + 1] = l end
        end
        eq(#entry_lines, 3, 'one line per drawn entry, once')
        ok(entry_lines[1]:find('alias HR_0', 1, true) and entry_lines[3]:find('ours true', 1, true), entry_lines[1])
    end,
    -- SALON_UP: a visible grid with a TileView_ItemList while the hint bar says HairSalon or HairSalon_Back.
    find_takes_the_salon_grid_only_while_the_salon_is_up = function()
        local all = {}
        FindAllOf = function(cls) return all[cls] end
        local bar = F.widget('WB_Common_Indicator', 0)
        local g = grid(sb(2))
        all.WB_Common_Indicator_C, all.WB_HairSalonGridList_C = {bar}, {g}
        bar.IndicatorType = 'Equip'
        eq(Salon.find(), nil, 'the Equipment page')
        bar.IndicatorType = 'HairSalon_Back'
        eq(Salon.find(), g)
        -- Casing: an FName's text is its name entry's first spelling; the type is compared without case.
        bar.IndicatorType = 'Hairsalon_back'
        eq(Salon.find(), g, 'another spelling of the same name')
        bar.IndicatorType = 'HairSalon'
        g.vis = 2
        eq(Salon.find(), nil, 'a hidden grid')
        g.vis = 4
        g.TileView_ItemList = nil
        eq(Salon.find(), nil, 'no TileView_ItemList')
        g.TileView_ItemList = F.view()
        eq(Salon.find(), g)
        bar.vis = 1
        eq(Salon.find(), nil, 'a hidden hint bar')
        all = {}
        eq(Salon.find(), nil, 'nothing found')
    end,
    -- While the grid it found shows and the bar it read still says the salon is up, find walks nothing (two
    -- FindAllOf walks of 25 to 80 ms each were made every 0.5 s while the salon was open).
    find_keeps_the_grid_while_the_salon_stays_up = function()
        local all, walks = {}, 0
        FindAllOf = function(cls) walks = walks + 1; return all[cls] end
        local bar = F.widget('WB_Common_Indicator', 0)
        local g = grid(sb(2))
        all.WB_Common_Indicator_C, all.WB_HairSalonGridList_C = {bar}, {g}
        bar.IndicatorType = 'HairSalon'
        eq(Salon.find(), g) eq(walks, 2)
        eq(Salon.find(), g, 'kept') eq(walks, 2, 'no walk')
        eq(Salon.bar(), bar, 'the kept hint bar') eq(walks, 2, 'the bar read with no walk')
        bar.IndicatorType = 'Equip'
        eq(Salon.find(), nil, 'the bar changed: walked again') eq(walks, 4)
        eq(Salon.bar(), nil, 'no bar kept once the salon is not up')
        bar.IndicatorType = 'HairSalon'
        eq(Salon.find(), g) g.vis = 2
        eq(Salon.find(), nil, 'the grid hidden: walked again')
        FindAllOf = nil
    end,
    -- Each nil says why, so the log shows where the salon stops: no shown grid, or a grid under another hint bar.
    find_says_why_it_gives_nil = function()
        local all = {}
        FindAllOf = function(cls) return all[cls] end
        local bar = F.widget('WB_Common_Indicator', 0)
        local g = grid(sb(2))
        g.vis = 2
        all.WB_Common_Indicator_C, all.WB_HairSalonGridList_C = {bar}, {g}
        local _, why = Salon.find()
        eq(why, '1 WB_HairSalonGridList_C found, none visible with a TileView_ItemList')
        g.vis = 4
        bar.IndicatorType = 'EquipMount'
        _, why = Salon.find()
        eq(why, 'a salon grid shows but the hint bar reads EquipMount')
    end,
    -- One line per fill with the count, one line once when there is no hair row or a tile is not made.
    a_fill_says_what_it_added = function()
        F.reset()
        local g = grid(sb(2))
        local s, spy = make({now = g})
        -- The one-shot entry lines (each new Salon) are left out here.
        local function lines()
            local out = {}
            for _, l in ipairs(spy.logs) do if not l:find('salon: entry ', 1, true) then out[#out + 1] = l end end
            return out
        end
        s.tick()
        same(lines(), {"salon: 3 tiles added after SB's 2"})
        F.reset()
        g = grid(sb(2))
        s, spy = make({now = g}, {n = 0})
        s.tick() s.forget() s.tick()
        same(lines(), {'salon: no hair row to add', "salon: 0 tiles added after SB's 2",
            "salon: 0 tiles added after SB's 2"})
        F.reset()
        g = grid(sb(2))
        s, spy = make({now = g})
        local construct = StaticConstructObject
        StaticConstructObject = function() return nil end
        s.tick() s.forget() s.tick()
        StaticConstructObject = construct
        same(lines(), {'salon: a tile was not made', "salon: 0 tiles added after SB's 2",
            "salon: 0 tiles added after SB's 2"})
    end,
    an_empty_grid_with_no_class_is_quiet = function()
        F.reset()
        local g = grid({})
        local s, spy = make({now = g})
        s.tick() s.tick()
        eq(F.count('AddItem'), 0) same(spy.logs, {'salon: no tile class yet'})
    end,

    -- The arrows walk the live TileView (the UE4SS bind eats them in the salon).
    step_moves_the_selection = function()
        F.reset()
        local g = grid(sb(8))
        local tv = g.TileView_ItemList
        local s = make({now = g})
        s.tick()
        tv.select(0)
        eq(s.step('right'), true) eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 1)
        eq(s.step('left'), true) eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 0)
        eq(s.step('left'), true) eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 0, 'no wrap')
        eq(s.step('down'), true) -- five columns (Salon.COLS): index 0 goes to 5
        eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 5)
        eq(tv.scroll_index, 5, 'the grid scrolls the highlight into view')
        eq(tv.scrolled, nil, 'ScrollIndexIntoView worked: no second scroll call')
    end,
    -- The bind does not always swallow the key: when SB already moved the selection, we do not step again.
    step_skips_when_the_selection_already_moved = function()
        F.reset()
        local g = grid(sb(8))
        local tv = g.TileView_ItemList
        local s = make({now = g})
        s.tick()
        tv.select(0)
        s.tick() -- The last tick saw index 0.
        tv.select(2) -- SB already moved this press.
        eq(s.step('right'), true)
        eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 2, 'SB already moved: we do not step again')
        eq(tv.scroll_index, 2, 'a move SB already made still scrolls into view')
        eq(s.step('right'), true)
        eq(tv:GetIndexForItem(tv:BP_GetSelectedItem()), 3, 'the next press with no SB move steps once')
    end,
    -- UE4SS hands a UFunction back as userdata with a __call metamethod, never a Lua function. The step scrolls only
    -- (ScrollIndexIntoView [V Ghidra exec 0x143d4b0d0]): no NavigateToIndex, SetSelectedIndex or BP_NavigateToItem,
    -- which navigate or select and could step twice. One log line names the function used.
    step_scrolls_through_a_ufunction_userdata = function()
        F.reset()
        local g = grid(sb(8))
        local tv = g.TileView_ItemList
        local function ufunction(fn) return setmetatable({}, {__call = function(_, ...) return fn(...) end}) end
        local plain = tv.ScrollIndexIntoView
        tv.ScrollIndexIntoView = ufunction(plain)
        local s, spy = make({now = g})
        s.tick()
        tv.select(0)
        s.tick()
        eq(s.step('down'), true)
        eq(tv.scroll_index, 5, 'a userdata UFunction is called')
        eq(F.count('NavigateToIndex') + F.count('SetSelectedIndex') + F.count('BP_NavigateToItem'), 0,
            'no navigate or select call after a step')
        eq(F.count('ScrollIndexIntoView'), 1)
        local said = 0
        for _, m in ipairs(spy.logs) do if m == 'salon: scroll into view ScrollIndexIntoView ok' then said = said + 1 end end
        eq(said, 1, 'the function used is logged once')
        s.step('down')
        said = 0
        for _, m in ipairs(spy.logs) do if m:find('scroll into view', 1, true) then said = said + 1 end end
        eq(said, 1, 'the same result is not logged again')
    end,
    -- No ScrollIndexIntoView (a TrivialObject raises when called): BP_ScrollItemIntoView of the item instead.
    step_falls_back_to_scroll_item = function()
        F.reset()
        local g = grid(sb(8))
        local tv = g.TileView_ItemList
        tv.ScrollIndexIntoView = setmetatable({}, {})
        local s, spy = make({now = g})
        s.tick()
        tv.select(0)
        s.tick()
        s.step('down')
        eq(tv.scrolled, tv:BP_GetSelectedItem())
        local found
        for _, m in ipairs(spy.logs) do if m == 'salon: scroll into view BP_ScrollItemIntoView ok' then found = true end end
        eq(found, true)
    end,
    -- Named Text_Name / Text_Desc under the salon master get the custom hair's own text, not the last SB style.
    named_detail_widgets_get_the_tile_name_and_line = function()
        F.reset()
        local g = grid(sb(3))
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function()
            return {{id = 'pack:h', text = 'Isobel', fit = 'h', line = 'A custom braid'}}
        end})
        local title = F.text('RichTextBlock_Item', 'Noble Elegance')
        local desc = F.text('RichTextBlock_Desc', 'A stock style')
        local colors = F.widget('OL_ColorSlot_Group', 0)
        local panel = F.obj('WB_HairSalon_SelectDetail', {RichTextBlock_Item = title, RichTextBlock_Desc = desc,
            OL_ColorSlot_Group = colors, GetFullName = function()
                return 'WB_HairSalon_SelectDetail_C /T.WB_HairSalon_Master_C_1.WidgetTree.WB_HairSalon_SelectDetail' end})
        local master = F.obj('WB_HairSalon_Master_C', {WB_HairSalon_SelectDetail = panel,
            OL_ColorSlot_Group = colors, GetFullName = function()
                return 'WB_HairSalon_Master_C /T.WB_HairSalon_Master_C_1' end})
        local tree = F.obj('WidgetTree', {GetOuter = function() return master end})
        local gridw = F.obj('WB_HairSalonGridList_C', {GetOuter = function() return tree end})
        tv.GetOuter = function() return gridw end
        tv.GetFullName = function() return 'TileView /T.WB_HairSalon_Master_C_1.WidgetTree.TileView_ItemList' end
        s.tick()
        tv.select(3) -- first of ours (3 SB + 1)
        s.tick()
        eq(title.t, 'Isobel') eq(desc.t, 'A custom braid')
        eq(colors.vis, 1, 'the colour swatches hidden on our tile')
        tv.select(0); s.tick()
        eq(colors.vis, 0, 'the swatches given back on an SB tile')
    end,
    -- SB's colour preset row (OL_ColorSlot_Group: 1, four swatches, 3) lives in the SelectDetail's own tree
    -- [V Ghidra FUN_141e2b3d0], which the master's properties do not reach: found there, hidden on our tile.
    the_colour_row_in_the_detail_tree_hides_on_our_tile = function()
        F.reset()
        local g = grid(sb(3))
        local tv = g.TileView_ItemList
        local s = make({now = g}, {rows = function() return {{id = 'pack:h', text = 'Isobel', fit = 'h'}} end})
        local colors = F.widget('OL_ColorSlot_Group', 0)
        local panel = F.obj('WB_HairSalon_SelectDetail', {GetFullName = function()
            return 'WB_HairSalon_SelectDetail_C /T.WB_HairSalon_Master_C_1.WidgetTree.WB_HairSalon_SelectDetail' end})
        panel.WidgetTree = F.obj('WidgetTree', {OL_ColorSlot_Group = colors})
        local master = F.obj('WB_HairSalon_Master_C', {WB_HairSalon_SelectDetail = panel, GetFullName = function()
            return 'WB_HairSalon_Master_C /T.WB_HairSalon_Master_C_1' end})
        local tree = F.obj('WidgetTree', {GetOuter = function() return master end})
        local gridw = F.obj('WB_HairSalonGridList_C', {GetOuter = function() return tree end})
        tv.GetOuter = function() return gridw end
        s.tick()
        tv.select(3) s.tick()
        eq(colors.vis, 1, 'hidden on our tile')
        tv.select(1) s.tick()
        eq(colors.vis, 0, "shown again on SB's tile")
    end,
})
