-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A region's page in SB's list style (closet/equip/region_list.lua) over fakes of the Equipment page
-- (tests/lua/closet/equip/fakes.lua): our list in the pause menu's root canvas with a header row per slot and its
-- tiles (DataIndex -1, made by List.make_row), the row under the cursor in SB's detail panel, close and stop take it
-- out, a freed list is never read.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local List = require('closet.equip.list')
local RegionList = require('closet.equip.region_list')

local PC = F.obj('PlayerController')
-- Head with two slots of three tiles each: 2 headers + 6 rows.
local function rows()
    local out = {}
    for _, slot in ipairs({'Face', 'Eyes'}) do
        out[#out + 1] = {id = 'slot:' .. slot, text = slot, header = true, slot = slot, line = 'Head'}
        for i = 1, 3 do
            out[#out + 1] = {id = slot .. ':f' .. i, text = slot .. ' ' .. i, slot = slot, fit = 'f' .. i,
                line = 'Pack ' .. i}
        end
    end
    return out
end
-- The fill's budget reads the clock (RegionList.BUDGET): a test that does not time it gets a clock that stands still,
-- so a collector cycle or a busy machine never splits its fill (os.clock is wall time on Windows:
-- under_reads_the_row_under_the_pointer_only and no_row_class_logs_and_fills_later failed 20 runs of 24 in parallel).
local function still() return 0 end
local function make(p, o)
    o = o or {}
    local spy = {made = 0, icons = {}, logs = {}}
    local r = RegionList.new({master = function() return p.master end, class = function() return F.LIST_CLASS end,
        make_row = function(cls, lv, src) spy.made = spy.made + 1; return List.make_row(cls, lv, src) end,
        row_class = function() return F.CLASS end, controller = function() return PC end,
        icon = o.icon or function(row) spy.icons[#spy.icons + 1] = row.id; return "Texture2D'/G/" .. row.id .. "'" end,
        title = o.title, message = o.message, clock = o.clock or still, room = o.room,
        log = function(m) spy.logs[#spy.logs + 1] = m end})
    return r, spy
end
local function ours(p) return p.root.children[#p.root.children] end
local HIDDEN_V = 2 -- ESlateVisibility Hidden.

return run('region_list', {
    open_adds_header_and_tile_rows = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        eq(r.open('head', rows()), true) eq(r.shown(), true)
        local w = ours(p)
        eq(F.count('AddChildToCanvas CanvasPanel_0'), 1)
        same(w.slot.SetPosition_v, {X = RegionList.AT.x, Y = RegionList.AT.y})
        -- In game the list ran up over the pause menu's tab strip: it now starts below the strip (SB's list area from
        -- y 452 to 1900) and clips to its box.
        same(w.slot.SetSize_v, {X = 1240, Y = 1448}) eq(RegionList.AT.y, 452) eq(w.clip, 1, 'ClipToBounds')
        ok(RegionList.AT.x + RegionList.AT.w <= 1340, "SB's detail title drew over the list's right edge at 1740")
        local lv = w.ListView_Inven
        eq(#lv.items, 8) eq(spy.made, 8, 'made through make_row')
        for _, x in ipairs(lv.items) do eq(x.DataIndex, -1) eq(x.ItemAlias, 'None') end
        -- The selected style of SB's row reads the row's other fields: all 15 are set as SB's suit rows have them
        -- (Rarity 3, counts 0), not left at a new object's defaults.
        for _, x in ipairs(lv.items) do
            eq(x.Rarity, 3) eq(x.ShowCount, false) eq(x.Count, 0) eq(x.EnhanceLevel, 0) eq(x.StoreCount, 0)
            eq(x.ChargeCount, 0) eq(x.OverrideHide, false)
        end
        eq(lv.items[1].ItemName, 'Face') eq(lv.items[2].ItemName, 'Face 1') eq(lv.items[5].ItemName, 'Eyes')
        eq(lv.sel, lv.items[2], 'the first tile selected') eq(F.count('SetUserFocus ListView_Inven'), 1)
        eq(r.info(), 'visible yes, pos 100,452 size 1240,1448 z 0, focus yes', 'the open line: slot and focus')
        eq(r.selected().id, 'Face:f1')
        lv.select(4) eq(r.selected().id, 'slot:Eyes', 'a header row')
    end,
    rows_use_the_icon_fn = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('head', rows())
        -- The open draws glyphs; the icons come at the next tick (its first draw).
        eq(#spy.icons, 0, 'no icon read at the open')
        r.tick()
        eq(#spy.icons, 8) eq(ours(p).ListView_Inven.items[1].IconAssetPath, "Texture2D'/G/slot:Face'")
    end,
    -- Measured in game (region 13-21 ms passes as the Custom sort opened, a preview picture import on top of the
    -- open's reads): the icon reads wait for a pass with room, RegionList.ROOM_WAIT ticks in a row at most.
    icon_reads_wait_for_a_pass_with_room = function()
        F.reset()
        local p = F.page({})
        local room = false
        local r, spy = make(p, {room = function() return room end})
        r.open('head', rows())
        r.tick() r.tick()
        eq(#spy.icons, 0, 'busy passes: no icon read')
        room = true
        r.tick()
        eq(#spy.icons, 8, 'a pass with room: the icons read')
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('wait for a pass with room', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line a Lua load')
        F.reset()
        local q = F.page({})
        local r2, spy2 = make(q, {room = function() return false end})
        r2.open('head', rows())
        for _ = 1, RegionList.ROOM_WAIT + 2 do r2.tick() end
        ok(#spy2.icons >= 1, 'read after RegionList.ROOM_WAIT busy ticks')
    end,
    the_row_under_the_cursor_goes_into_sbs_detail = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        r.tick() eq(p.title.t, 'Face 1') eq(p.desc.t, 'Pack 1')
        ours(p).ListView_Inven.select(4)
        r.tick() eq(p.title.t, 'Eyes') eq(p.desc.t, 'Head', 'a header: the region')
        r.close() eq(p.title.t, 'SB name', "SB's text back") eq(p.desc.t, 'SB desc')
    end,
    -- Game check of 30fbada4: every Presets row showed SB's stale 'No equipped Earrings.': SB's empty-slot
    -- message gives way to the row's texts (List.empty_off), one line says so; close gives SB's state back.
    presets_rows_put_sbs_empty_slot_message_away = function()
        F.reset()
        local p = F.page({})
        local root, contents, empty = F.panel('Overlay_Root'), F.panel('SizeBox_Contents'), F.widget('SizeBox_EmptyMessage', 1)
        local bg = F.widget('Image_BG', 4)
        root.children, contents.children = {bg, contents, empty}, {p.title, p.desc}
        contents.parent, empty.parent, bg.parent = root, root, root
        for _, t in ipairs({p.title, p.desc}) do
            t.parent, t.vis = contents, 0
            function t:GetParent() return self.parent end
            function t:IsVisible() return true end
            function t:GetVisibility() return self.vis end
        end
        p.detail.Overlay_Root = root
        List.SB_ITEM, List.DUMPED = {}, {}
        require('closet.debug').on = true -- coop closet debug: Overlay_Root's children dumped.
        ok(List.learn(p.detail), "SB's real item: its message not drawn")
        contents.vis, empty.vis = 1, 4 -- SB's empty slot.
        local r, spy = make(p)
        r.open('presets', {{id = 'save', text = 'Save current look', line = 'Saves the look.'}})
        r.tick()
        eq(p.title.t, 'Save current look') eq(p.desc.t, 'Saves the look.')
        eq(contents.vis, 4, 'the row texts drawn') eq(empty.vis, 2, "SB's message hidden")
        empty.vis = 4 -- SB's refill showed it again.
        r.tick()
        eq(empty.vis, 2, 'hidden again')
        local said = 0
        for _, m in ipairs(spy.logs) do
            if m == "region list: presets: SB's empty-slot detail switched to our row's texts (2 widgets)" then said = said + 1 end
        end
        eq(said, 1, 'one line')
        eq(bg.vis, 4, "SB's background untouched")
        said = 0
        for _, m in ipairs(spy.logs) do
            if m == "equip detail: presets: SB's empty-slot message Hidden: SizeBox_EmptyMessage" then said = said + 1 end
            if m:find("equip detail: presets: Overlay_Root's children", 1, true) then said = said + 10 end
        end
        eq(said, 11, 'the dump and the hidden message, once each')
        r.close() eq(contents.vis, 1, "SB's state back") eq(empty.vis, 4)
    end,
    -- After a scroll SB's reused entries drew the old row's text over the new one: a scroll remakes the entries, once
    -- a scroll; a tick with no scroll and a selection move inside the window remake nothing.
    a_scroll_remakes_the_entries_once = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        local lv = ours(p).ListView_Inven
        lv.shown = 4
        r.tick()
        -- The icons in a tick of their own, the entries made again at the next.
        eq(F.count('RegenerateAllEntries'), 0, 'the icons read first')
        r.tick()
        -- The first tick reads the drawn rows' icons (the open drew glyphs): made again once.
        eq(F.count('RegenerateAllEntries'), 1, 'the first draw takes its icons')
        r.tick()
        eq(F.count('RegenerateAllEntries'), 1, 'no scroll')
        lv.select(3) r.tick()
        eq(F.count('RegenerateAllEntries'), 1, 'a move inside the window')
        lv.first = 2 r.tick()
        eq(F.count('RegenerateAllEntries'), 2, 'scrolled down')
        r.tick() r.tick()
        eq(F.count('RegenerateAllEntries'), 2, 'once a scroll')
        lv.first = 0 r.tick()
        eq(F.count('RegenerateAllEntries'), 3, 'scrolled back up')
    end,
    -- Measured in game (region 6.0 KB a pass idle on the Earrings Custom page, about 60 KB a read): a tick reads
    -- the drawn entries once; a still tick after a calm one reads none and keeps its row; a tick that is not still, or
    -- a still one less than RegionList.SETTLE s after a regen, reads them. The row's detail is written for List.QUIET s
    -- after a row change, then only when SB wrote over it.
    a_still_tick_reads_no_drawn_entry = function()
        F.reset()
        local now = 0
        local p = F.page({})
        local suffix = ''
        local r, spy = make(p, {clock = function() return now end,
            icon = function(row) return "Texture2D'/G/" .. row.id .. suffix .. "'" end})
        r.open('head', rows())
        local lv = ours(p).ListView_Inven
        local shown, reads = lv.GetDisplayedEntryWidgets, 0
        lv.GetDisplayedEntryWidgets = function(...) reads = reads + 1; return shown(...) end
        local detail, writes = List.detail, 0
        List.detail = function(...) writes = writes + 1; return detail(...) end
        local good, why = pcall(function()
            for _ = 1, 4 do now = now + 0.1; r.tick() end -- The first draw: icons, the regen, the name.
            reads = 0
            now = now + 0.1; r.tick()
            eq(reads, 1, 'one read of the drawn entries a tick')
            now = now + RegionList.SETTLE
            reads, writes = 0, 0
            local count, counts = lv.GetNumItems, 0
            lv.GetNumItems = function(...) counts = counts + 1; return count(...) end
            for _ = 1, 30 do now = now + 0.1; r.tick(true) end -- 3 s still.
            lv.GetNumItems = count
            eq(reads, 0, 'no drawn entry read on still ticks')
            -- Measured in game (region 0.6 KB a pass idle): our list's count once a List.QUIET s on still ticks.
            ok(counts <= math.ceil(3 / List.QUIET) + 1, counts .. ' count reads in 3 s still')
            ok(writes <= 1, writes .. ' detail writes in 3 s still')
            eq(r.seen().id, 'Face:f1', 'the row kept') eq(p.title.t, 'Face 1')
            p.title.t = 'Name 2' -- SB's refill wrote its row over ours.
            for _ = 1, math.ceil(List.QUIET / 0.1) + 1 do now = now + 0.1; r.tick(true) end
            eq(p.title.t, 'Face 1', 'ours again within List.QUIET s')
            -- Review: SB's empty-slot view keeps our title and writes its own description.
            local line = p.desc.t
            p.desc.t = 'No equipped Earrings.'
            for _ = 1, math.ceil(List.QUIET / 0.1) + 1 do now = now + 0.1; r.tick(true) end
            eq(p.desc.t, line, 'our description again within List.QUIET s')
            lv.select(3)
            now = now + 0.1; r.tick(false)
            eq(r.seen().id, 'Face:f3', 'a tick that is not still reads the selection')
            ok(reads >= 1, 'and the drawn entries')
            suffix = '2'
            eq(r.reicon(nil) > 0, true) -- Our entries made again: still ticks read for RegionList.SETTLE s.
            reads = 0
            for _ = 1, 5 do now = now + 0.1; r.tick(true) end
            ok(reads >= 1, 'read after a regen')
            local said = 0
            for _, m in ipairs(spy.logs) do
                if m:find('region list: still ticks read no drawn entry', 1, true)
                    or m:find("region list: the row's detail checked once a List.QUIET s", 1, true) then
                        said = said + 1 end
            end
            eq(said, 2, 'the still ticks and the detail check said once each')
            local said14 = 0
            for _, m in ipairs(spy.logs) do
                if m:find("our list's count and focus checked once a List.QUIET s", 1, true) then
                    said14 = said14 + 1
                end
            end
            eq(said14, 1, 'the count check said once')
        end)
        List.detail = detail
        if not good then error(why, 0) end
    end,
    a_mouse_hover_counts_until_the_pad_moves = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        local lv = ours(p).ListView_Inven
        r.selected()
        lv.hover(6) eq(r.selected().id, 'Eyes:f2', 'the mouse')
        lv.select(2) eq(r.selected().id, 'Face:f2', 'the pad moved last')
    end,
    -- Measured in game (a click on the VIP Guard row with the pointer jumped onto it wore Mai, the selected row): a
    -- click's row is the entry the pointer hovers now; the selection never stands in for it.
    -- Measured in game (a click on the VIP Guard row, the pointer on it, read no row): under(x, y) takes the pointer;
    -- a click over no hovered entry logs once what reads hovered from our ListView up (no row from geometry: FGeometry
    -- has no reflected property and reaches Lua empty).
    under_reads_the_row_under_the_pointer_only = function()
        F.reset()
        require('closet.debug').on = false -- An earlier check may have turned it on.
        local p = F.page({})
        local r, spy = make(p)
        r.open('head', rows())
        local lv = ours(p).ListView_Inven
        lv.select(2)
        eq(r.under(300, 900), nil, 'no hover: no row, the selection not used')
        lv.hover(6)
        eq(r.under(300, 900).id, 'Eyes:f2', 'the row under the pointer')
        lv.hover(nil)
        eq(r.under(300, 950), nil)
        local said = {}
        for _, m in ipairs(spy.logs) do if m:find('no drawn entry reads hovered', 1, true) then said[#said + 1] = m end end
        eq(#said, 1, 'once a Lua load with debug off')
        ok(said[1]:find("region list: no drawn entry reads hovered at the click (pointer 300,900; 8 drawn; not in SB's "
            .. "list: no layout): ListView_Inven h? v0 e?", 1, true), said[1])
        local Debug = require('closet.debug')
        Debug.on = true
        r.under(1, 2)
        Debug.on = false
        local again = 0
        for _, m in ipairs(spy.logs) do if m:find('(pointer 1,2;', 1, true) then again = again + 1 end end
        eq(again, 1, 'each click with coop closet debug on')
    end,
    -- Review: a click on a region row still did nothing: in SB's list (INTO) with no entry
    -- hovered, the row under the pointer by layout (RegionList.ROWS) from the list's known offset; nothing between
    -- rows, off the rows or past the whole rows. A hovered entry still answers first. A click by layout is logged once a
    -- Lua load (each click with coop closet debug on).
    under_finds_the_row_by_layout_in_sbs_list = function()
        F.reset()
        local Debug = require('closet.debug')
        Debug.on = false
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 0, 11 do many[#many + 1] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many, nil, p.lv)
        local lv = p.overlay.children[2]
        lv.select(1) r.tick()
        local R = RegionList.ROWS
        local x = R.x + R.w / 2
        local function at(i) return R.y + i * R.pitch + (R.pitch - R.gap) / 2 end
        eq(r.under(x, at(2)), nil, 'the offset set in this tick: not known yet')
        r.tick()
        eq(r.under(x, at(2)).id, 'custom:2', 'row 2 by layout, not the selection')
        eq(r.under(R.x + 1, at(0)).id, 'custom:0')
        eq(r.under(x, at(R.full - 1)).id, 'custom:' .. (R.full - 1), 'the last whole row')
        eq(r.under(x, at(R.full)), nil, 'past the whole rows')
        eq(r.under(x, R.y + 3 * R.pitch - R.gap / 2), nil, 'between rows')
        eq(r.under(R.x - 1, at(2)), nil, 'left of the rows') eq(r.under(R.x + R.w, at(2)), nil, 'right of them')
        eq(r.under(x, R.y - 1), nil, 'above the rows') eq(r.under(nil, nil), nil, 'no pointer')
        lv.hover(5) eq(r.under(x, at(2)).id, 'custom:5', 'a hovered entry first') lv.hover(nil)
        local function said()
            local out = {}
            for _, m in ipairs(spy.logs) do if m:find('region list: a click at', 1, true) then out[#out + 1] = m end end
            return out
        end
        eq(#said(), 1, 'once a Lua load with debug off')
        eq(said()[1], ('region list: a click at %s,%s: row 2 of the list (custom:2) under the offset 0, by layout '
            .. '(after a scroll)'):format(tostring(x), tostring(at(2))))
        Debug.on = true
        r.under(x, at(2)) r.under(x, at(3))
        Debug.on = false
        eq(#said(), 3, 'each click with coop closet debug on')
    end,
    -- After a scroll (the Custom list scrolled by the keys, two clicks on a drawn row acted on nothing): our
    -- list scrolls in whole rows we set to keep the selection in its RegionList.ROWS.full whole rows; a click by layout
    -- reads the rows from that offset once a later tick finds it drawn. A key scroll by a part of a row (the engine's)
    -- reads no row until our offset is drawn. No click answers a row the pointer is not on.
    a_click_follows_the_scroll_in_whole_rows = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 0, 29 do many[#many + 1] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many, nil, p.lv)
        local lv = p.overlay.children[2]
        local R = RegionList.ROWS
        local x = R.x + R.w / 2
        local function at(i) return R.y + i * R.pitch + (R.pitch - R.gap) / 2 end
        -- The row the pointer is on: the drawn rows start at the list's offset, a part of a row too.
        local function check(i, what)
            local row = r.under(x, at(i))
            if row then
                eq(row.id, 'custom:' .. math.floor((lv.offset or 0) + (at(i) - R.y) / R.pitch), what)
            end
            return row and row.id
        end
        local function all(what) for i = 0, R.full - 1 do check(i, what) end end
        while r.filling() do r.tick() end
        lv.select(1) r.tick() r.tick()
        eq(check(3, 'at the top'), 'custom:3')
        eq(F.count('SetScrollAnimationEnabled false'), 1, 'no scroll animation on our list')
        -- Keys move the selection to row 13: the engine scrolls by a part of a row (first drawn row 6).
        lv.select(13) lv.offset, lv.first = 6.6, 6
        all('a part of a row')
        eq(check(2, 'a part of a row'), nil, 'no row until our offset is drawn')
        r.tick()
        eq(lv.offset, 6, 'our offset keeps row 13 the last whole row') eq(F.count('SetScrollOffset 6'), 1)
        eq(check(2, 'set, not yet read back'), nil)
        r.tick()
        eq(check(2, 'scrolled by keys'), 'custom:8', 'the drawn row 2 is row 8')
        eq(check(R.full - 1, 'scrolled by keys'), 'custom:13')
        -- Keys move on to row 14: the engine's part of a row with the same first drawn row: the selection moved.
        lv.select(14) lv.offset = 6.6
        all('the selection moved') eq(check(2, 'the selection moved'), nil)
        r.tick() r.tick()
        eq(check(0, 'one row on'), 'custom:7')
        -- Whole rows: back up to row 2 (the engine puts it first).
        lv.select(2) lv.offset, lv.first = 2, 2
        r.tick() r.tick()
        eq(check(0, 'scrolled up'), 'custom:2')
        -- The engine draws row 25 in the middle: our offset moves the first drawn row, the entries made again.
        local regens = F.count('RegenerateAllEntries')
        lv.select(25) lv.offset, lv.first = 20.5, 20
        all('in the middle')
        r.tick()
        eq(lv.first, 18, 'row 25 the last whole row') ok(F.count('RegenerateAllEntries') > regens, 'entries made again')
        r.tick()
        eq(check(R.full - 1, 'our offset'), 'custom:25')
        local follow = 0
        for _, m in ipairs(spy.logs) do if m:find('(after a scroll)', 1, true) and m:find('whole rows set', 1, true)
            then follow = follow + 1 end end
        eq(follow, 1, 'one line a Lua load')
    end,
    -- At the list's end (with the last row selected no click acted on the bottom 8 rows): past
    -- the last item the engine back-fills the offset to the items less the rows its view holds, a part of a row. A
    -- click by layout reads the rows from both ends of the span RegionList.ROWS.bottom gives: the row under the pointer
    -- at both, else none. The middle of each of the bottom 8 rows reads its row for a view anywhere in the span, with
    -- the last row selected by keys or by the open. No click answers a row the pointer is not on or a gap.
    a_click_at_the_lists_end_reads_the_rows_from_its_bottom = function()
        local R = RegionList.ROWS
        local least, most = (R.bottom[1] - R.y) / R.pitch, (R.bottom[2] - R.y) / R.pitch
        local x = R.x + R.w / 2
        for _, h in ipairs({least + 0.01, (least + most) / 2, most - 0.01}) do
            for _, by_open in ipairs({false, true}) do
                F.reset()
                local Debug = require('closet.debug')
                Debug.on = false
                local p = F.page({})
                local r, spy = make(p)
                local many = {}
                for i = 0, 29 do many[#many + 1] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
                r.open('custom', many, nil, p.lv, by_open and 'custom:29' or nil)
                local lv = p.overlay.children[2]
                lv.rows = h
                while r.filling() do r.tick() end
                local what = ('a view of %.2f rows%s'):format(h, by_open and ', the last row opened' or '')
                -- y at the middle of row i's drawn part (below the view's top when the row is cut there).
                local function mid(i)
                    local off = lv.offset or 0
                    return (math.max(R.y, R.y + (i - off) * R.pitch) + R.y + (i + 1 - off) * R.pitch - R.gap) / 2
                end
                local function sweep(when)
                    for y = R.y, R.bottom[2], 4 do
                        local row = r.under(x, y)
                        if row then
                            local at = (lv.offset or 0) + (y - R.y) / R.pitch
                            local i = math.floor(at)
                            eq(row.id, 'custom:' .. i, ('%s, %s: the row under y %s'):format(what, when, y))
                            ok((at - i) * R.pitch < R.pitch - R.gap, ('%s, %s: y %s in a gap'):format(what, when, y))
                        end
                    end
                end
                local function bottom(when)
                    for i = 22, 29 do
                        eq((r.under(x, mid(i)) or {}).id, 'custom:' .. i, ('%s, %s: row %d'):format(what, when, i))
                    end
                    sweep(when)
                end
                if by_open then
                    r.tick() r.tick() r.tick()
                else
                    -- Keys walk down to the last row: the engine scrolls each row it reaches to the view's bottom.
                    for s = 1, 29 do
                        lv.select(s)
                        if s + 1 - h > (lv.offset or 0) then lv.offset = s + 1 - h; lv.first = math.floor(lv.offset) end
                        r.tick() r.tick() r.tick()
                    end
                end
                eq(lv.offset, 30 - h, what .. ': back-filled at the end')
                bottom('the last row selected')
                Debug.on = true
                r.under(x, mid(29))
                Debug.on = false
                eq(spy.logs[#spy.logs], ('region list: a click at %s,%s: row 29 of the list (custom:29) under the '
                    .. 'offset 21.35 to 21.70, by layout (after a scroll)'):format(tostring(x), tostring(mid(29))),
                    what)
                for _, s in ipairs({28, 25, 22}) do
                    lv.select(s) r.tick() r.tick()
                    bottom('row ' .. s .. ' selected')
                end
                lv.select(21) r.tick() r.tick()
                eq(lv.offset, 21, what .. ': row 21 first')
                eq((r.under(x, mid(21)) or {}).id, 'custom:21', what .. ': back to whole rows') sweep('row 21 selected')
                local lands = {}
                for _, m in ipairs(spy.logs) do
                    if m:find('(at the end)', 1, true) then lands[#lands + 1] = m end
                end
                eq(#lands, 1, what .. ': one line a Lua load')
                eq(lands[1], "region list: our offset 22 lands at the list's end (30 rows): 21.35 to 21.70; a click by "
                    .. 'layout reads the rows from both (at the end)', what)
            end
        end
    end,
    -- After a scroll (SB's asset may give our ListView a fixed line offset): its three scroll
    -- properties are logged once a Lua load. With bEnableFixedLineOffset our offset x lands at x less
    -- FixedLineScrollOffset: a click by layout reads the rows from there, at the list's end too.
    a_fixed_line_offset_moves_the_rows_a_click_reads = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 0, 29 do many[#many + 1] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many, nil, p.lv)
        local lv = p.overlay.children[2]
        lv.bEnableFixedLineOffset, lv.FixedLineScrollOffset, lv.bEnableScrollAnimation, lv.rows = true, 0.25, true, 8.4
        while r.filling() do r.tick() end
        local R = RegionList.ROWS
        local x = R.x + R.w / 2
        local function mid(i)
            local off = lv.offset or 0
            return (math.max(R.y, R.y + (i - off) * R.pitch) + R.y + (i + 1 - off) * R.pitch - R.gap) / 2
        end
        local function sweep(when)
            for y = R.y, R.bottom[2], 4 do
                local row = r.under(x, y)
                if row then
                    local at = (lv.offset or 0) + (y - R.y) / R.pitch
                    eq(row.id, 'custom:' .. math.floor(at), when .. ': the row under y ' .. y)
                end
            end
        end
        lv.select(13) r.tick() r.tick()
        eq(F.count('SetScrollOffset 6'), 1) eq(lv.offset, 5.75, 'our offset 6 lands a quarter row higher')
        for i = 6, 13 do eq((r.under(x, mid(i)) or {}).id, 'custom:' .. i, 'row ' .. i .. ' under the offset 5.75') end
        sweep('the offset 5.75')
        lv.select(29) r.tick() r.tick()
        eq(lv.offset, 20.75, "the list's end: back-filled, then a quarter row over its whole row")
        for i = 21, 28 do eq((r.under(x, mid(i)) or {}).id, 'custom:' .. i, 'row ' .. i .. ' at the end') end
        sweep("the list's end")
        local said = {}
        for _, m in ipairs(spy.logs) do if m:find('our ListView reads', 1, true) then said[#said + 1] = m end end
        eq(#said, 1, 'one line a Lua load')
        eq(said[1], 'region list: our ListView reads bEnableFixedLineOffset true, FixedLineScrollOffset 0.25, '
            .. 'bEnableScrollAnimation true (after a scroll)')
    end,
    -- Measured in game (a click on the VIP Guard row wore it while SB's selection stayed on A_TK): the row a
    -- click found (under) becomes the selection; the open's hold puts the open's row back no more after it.
    a_click_selects_its_row = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 0, 11 do many[#many + 1] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many, nil, p.lv, 'custom:1')
        local lv = p.overlay.children[2]
        eq(r.selected().id, 'custom:1', "the open's row")
        r.tick() r.tick() -- After a scroll: the list's offset set, then read back.
        local R = RegionList.ROWS
        local row = r.under(R.x + R.w / 2, R.y + 3 * R.pitch + (R.pitch - R.gap) / 2)
        eq(row.id, 'custom:3')
        eq(r.pick(row), true)
        eq(lv.sel, lv.items[4], 'the row clicked selected') eq(r.seen().id, 'custom:3', 'read again at once')
        r.tick()
        eq(r.selected().id, 'custom:3', "the open's hold puts no row back after a click")
        eq(r.pick({id = 'custom:3'}), false, 'a row not of this list: nothing') eq(r.pick(nil), false)
        eq(lv.sel, lv.items[4])
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('a click selects its row', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line a Lua load')
        r.close()
        eq(r.pick(row), false, 'no page: nothing')
    end,
    mark_sets_equiped_on_the_slot_rows = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        local list = rows()
        table.insert(list, 2, {id = 'none:Face', text = 'None', none = true, slot = 'Face'})
        r.open('head', list)
        local items = ours(p).ListView_Inven.items
        r.mark('Face', 'f2')
        eq(items[4].Equiped, true, 'Face 2') eq(items[3].Equiped, false) eq(items[2].Equiped, false, 'None')
        eq(items[7].Equiped, false, 'Eyes untouched') eq(items[1].Equiped, false, 'a header')
        r.mark('Face', nil) eq(items[2].Equiped, true, 'None worn') eq(items[4].Equiped, false)
    end,
    -- The Custom list's favourite (G, R3): each live row's bFavorites set from its fav in place, the drawn entries
    -- made again when one changed, none when nothing changed.
    fav_marks_set_sbs_favourite_mark_in_place = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        local list = rows()
        r.open('head', list)
        local items = ours(p).ListView_Inven.items
        local x
        for i, row in ipairs(list) do if row.fit then x = i; break end end
        eq(items[x].bFavorites, false, 'no star at the open')
        local n = F.count('RegenerateAllEntries')
        list[x].fav = true; r.fav_marks()
        eq(items[x].bFavorites, true, 'starred') eq(F.count('RegenerateAllEntries'), n + 1, 'entries made again')
        r.fav_marks() eq(F.count('RegenerateAllEntries'), n + 1, 'nothing changed: none')
        list[x].fav = nil; r.fav_marks() eq(items[x].bFavorites, false, 'unstarred')
        r.close() r.fav_marks()
    end,
    -- Measured in game (on the Nano Suit Custom list after Mai was worn SB's E marker stayed on the VIP Guard row and
    -- Mai's row got none): SB's list entry draws Equiped when it is made, so a mark that changed a row makes the drawn
    -- entries again. A mark that changed nothing makes none.
    a_mark_that_moves_the_worn_row_draws_the_entries_again = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('head', rows())
        local items = ours(p).ListView_Inven.items
        r.mark('Face', 'f1')
        eq(items[2].Equiped, true)
        local n = F.count('RegenerateAllEntries')
        ok(n >= 1, 'the worn row moved: entries made again')
        r.mark('Face', 'f1')
        eq(F.count('RegenerateAllEntries'), n, 'nothing changed: none')
        r.mark('Face', 'f2')
        eq(items[2].Equiped, false) eq(items[3].Equiped, true)
        eq(F.count('RegenerateAllEntries'), n + 1, 'moved again: made again')
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('a wear moved the worn row: entries made again', 1, true) then
            said = said + 1 end end
        eq(said, 1, 'one line a Lua load')
    end,
    close_removes_it = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        r.close()
        eq(F.count('RemoveFromParent WB_Equip_InvenList_C'), 1) eq(r.shown(), false) eq(r.selected(), nil)
        r.close() eq(F.count('RemoveFromParent WB_Equip_InvenList_C'), 1, 'once')
        r.open('torso', rows()) r.open('arms', rows())
        eq(F.count('RemoveFromParent WB_Equip_InvenList_C'), 2, 'a new open closes the last')
    end,
    a_freed_list_is_not_touched = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        F.free(ours(p))
        F.reset()
        r.tick() eq(r.selected(), nil) r.close() r.stop()
        eq(F.touched, 0) same(F.calls, {})
    end,
    -- In game two lists drew in one place (two rows' texts stacked after a scroll): forget (the page on another tab,
    -- the menu kept) dropped our list with no RemoveFromParent, so the next open added a second one.
    forget_then_open_leaves_one_list = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        local function lists()
            local n = 0
            for _, c in ipairs(p.root.children) do if c.ListView_Inven then n = n + 1 end end
            return n
        end
        r.open('head', rows()) r.forget() eq(lists(), 0, 'forget takes a live list out')
        r.open('head', rows()) r.close() r.open('torso', rows()) eq(lists(), 1)
        F.free(ours(p)) F.reset() r.forget() eq(F.touched, 0, 'a freed list is not touched')
    end,
    -- coop closet debug on: one line names the lists drawn at the first open (a walk); off: no walk.
    open_logs_the_visible_lists_once = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        local was = FindAllOf
        local sb = F.widget('WB_Equip_Inven', 4)
        local walks = 0
        FindAllOf = function(c)
            if c ~= 'WB_Equip_InvenList_C' then return nil end
            walks = walks + 1
            return {p.root.children[#p.root.children], sb}
        end
        local Debug = require('closet.debug')
        r.open('head', rows())
        eq(walks, 0, 'debug off: no walk')
        r.close()
        Debug.on = true
        local good, why = pcall(function() r.open('head', rows()) r.open('torso', rows()) end)
        Debug.on = false
        FindAllOf = was
        if not good then error(why, 0) end
        local n = 0
        for _, m in ipairs(spy.logs) do
            if m:find('WB_Equip_InvenList_C visible', 1, true) then
                n = n + 1
                ok(m:find('ours 1', 1, true), m) ok(m:find("SB's 1 (" .. sb:GetFullName() .. ')', 1, true), m)
            end
        end
        eq(n, 1, 'one line')
    end,
    stop_removes_it = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('head', rows())
        r.stop()
        eq(F.count('RemoveFromParent WB_Equip_InvenList_C'), 1) eq(r.shown(), false)
    end,
    -- A row whose icon raises keeps its glyph (lazy icons), logged once; the next rows still read theirs.
    -- The Presets page logs its row count at each fill (game check of b2183eca: only Save current look showed).
    a_row_that_raises_is_left_out_and_the_presets_count_logged = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p, {icon = function(row)
            if row.id == 'preset:1' then error('no glyph') end
            return "Texture2D'/G/x'"
        end})
        r.open('presets', {{id = 'save', text = 'Save'}, {id = 'preset:1', text = 'Preset 1'},
            {id = 'preset:2', text = 'Preset 2'}})
        r.tick()
        local lv = ours(p).ListView_Inven
        eq(#lv.items, 3, 'every row') eq(lv.items[3].ItemName, 'Preset 2')
        eq(lv.items[3].IconAssetPath, "Texture2D'/G/x'", 'the next row has its icon')
        local raised, counted = 0, 0
        for _, m in ipairs(spy.logs) do
            if m:find('region list: presets: row preset:1 keeps its glyph: ', 1, true) and m:find('no glyph', 1, true)
            then
                raised = raised + 1
            end
            if m == 'region list: presets: 3 rows, 3 in the list' then counted = counted + 1 end
        end
        eq(raised, 1, table.concat(spy.logs, ' | ')) eq(counted, 1)
    end,
    no_row_class_logs_and_fills_later = function()
        F.reset()
        local p = F.page({})
        local cls = nil
        local spy = {logs = {}}
        local r = RegionList.new({master = function() return p.master end, class = function() return F.LIST_CLASS end,
            make_row = List.make_row, row_class = function() return cls end, controller = function() return PC end,
            icon = function() end, log = function(m) spy.logs[#spy.logs + 1] = m end, clock = still})
        r.open('head', rows())
        eq(#ours(p).ListView_Inven.items, 0)
        eq(#spy.logs, 1) eq(spy.logs[1], 'region list: no row class yet (open an SB list first)')
        cls = F.CLASS
        r.tick() eq(#ours(p).ListView_Inven.items, 8)
    end,
    -- Game check of 28aab25a: back from a Colour page opened on a Custom row came to row 1. open's at selects the row
    -- with that id and scrolls it into view; an id not in the rows selects the first tile, no scroll.
    open_at_selects_and_scrolls_to_its_row = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        r.open('custom', rows(), nil, p.lv, 'Eyes:f2')
        local lv = p.overlay.children[2]
        eq(lv.sel, lv.items[7], 'the row with that id selected') eq(lv.scrolled, lv.items[7], 'scrolled into view')
        eq(r.selected().id, 'Eyes:f2')
        r.open('custom', rows(), nil, p.lv, 'gone')
        lv = p.overlay.children[2]
        eq(lv.sel, lv.items[2], 'the first tile') eq(lv.scrolled, nil, 'no scroll')
    end,
    -- Game check of 0e3cff2c: sort back to Default put the cursor on row 1. Entries drawn a frame after the open
    -- under a pointer at rest are no mouse move: the open's row stays the row under the cursor.
    a_pointer_at_rest_over_new_entries_is_no_mouse_move = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('custom', rows(), nil, p.lv, 'Eyes:f2')
        local lv = p.overlay.children[2]
        local drawn = lv.GetDisplayedEntryWidgets
        lv.GetDisplayedEntryWidgets = function() return {} end -- The open's frame: no entries drawn yet.
        eq(r.selected().id, 'Eyes:f2')
        lv.GetDisplayedEntryWidgets = drawn
        lv.hover(1) eq(r.selected().id, 'Eyes:f2', 'the pointer at rest on row 1')
        ok(table.concat(spy.logs, ' | '):find('pointer rests on row Face:f1', 1, true), 'logged')
        lv.hover(3) eq(r.selected().id, 'Face:f3', 'a mouse move')
    end,
    -- The open's row selected again when the selection moves off it in the first ticks after the open (logged).
    the_open_row_is_put_back_when_the_selection_moves_after_the_open = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('custom', rows(), nil, p.lv, 'Eyes:f2')
        local lv = p.overlay.children[2]
        lv.select(1) r.tick()
        eq(lv.sel, lv.items[7], 'put back') eq(r.selected().id, 'Eyes:f2')
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('left row Eyes:f2 for Face:f1', 1, true) then said = said + 1 end end
        eq(said, 1, 'logged')
        for _ = 1, 5 do r.tick() end
        lv.select(2) r.tick() eq(r.selected().id, 'Face:f2', 'later moves are the user\'s')
    end,
    -- Once framing made a fit's square (or dropped its image), the shown page's rows of that fit take their new
    -- icon (o.icon read again) and the entries are made again; unchanged icons make nothing again.
    reicon_puts_the_new_icons_on_a_shown_page = function()
        F.reset()
        local p = F.page({})
        local framed = {}
        local r = make(p, {icon = function(row) return framed[row.fit] or ("Texture2D'/G/" .. row.id .. "'") end})
        r.open('custom', rows(), nil, p.lv)
        r.tick()
        local lv = p.overlay.children[2]
        eq(r.reicon('f2'), 0, 'nothing new')
        framed.f2 = "Texture2D'/M/f2'"
        local n0 = F.count('RegenerateAllEntries')
        eq(r.reicon('f2'), 2, "f2's rows (Face and Eyes)")
        eq(lv.items[3].IconAssetPath, "Texture2D'/M/f2'") eq(lv.items[7].IconAssetPath, "Texture2D'/M/f2'")
        eq(lv.items[2].IconAssetPath, "Texture2D'/G/Face:f1'", 'other fits kept')
        eq(F.count('RegenerateAllEntries'), n0 + 1, 'the entries made again once')
        framed.f1 = "Texture2D'/M/f1'"
        eq(r.reicon(nil), 2, 'every row read again') eq(r.reicon(nil), 0)
        r.close() eq(r.reicon(nil), 0, 'no page: nothing')
    end,
    -- INTO (the Custom sort, game check of 70c7d235: our whole copy drawn in the root canvas showed a second list
    -- over SB's place): open with SB's ListView puts only our ListView in its parent panel with its slot's alignment
    -- and padding; nothing goes in the root canvas; close, forget and a second open leave SB's panel with SB's ListView
    -- alone (one of ours at most).
    into_puts_our_listview_in_sbs_place = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        eq(r.open('custom', rows(), nil, p.lv), true)
        eq(#p.root.children, 0, 'nothing in the root canvas') eq(F.count('AddChildToCanvas CanvasPanel_0'), 0)
        eq(#p.overlay.children, 2) local lv = p.overlay.children[2]
        ok(lv ~= p.lv and #lv.items == 8, "our ListView with our rows in SB's panel")
        eq(lv.Slot.SetHorizontalAlignment_v, 3) eq(lv.Slot.SetVerticalAlignment_v, 3)
        same(lv.Slot.SetPadding_v, p.lv.Slot.Padding)
        eq(lv.focus, true, 'focused') ok(r.info():find("in SB's list's Overlay_2", 1, true), r.info())
        lv.select(1) eq(r.selected().id, 'Face:f1', 'its rows read')
        r.open('custom', rows(), nil, p.lv) eq(#p.overlay.children, 2, 'a second open: one of ours')
        r.close() eq(#p.overlay.children, 1, 'close takes ours out') eq(p.overlay.children[1], p.lv)
        r.open('custom', rows(), nil, p.lv) r.forget() eq(#p.overlay.children, 1, 'forget takes ours out')
        r.open('custom', rows(), nil, p.lv) F.free(F.made[#F.made]) r.tick()
        eq(#p.overlay.children, 1, "our copy freed: our ListView out of SB's panel") eq(r.shown(), false)
        -- SB's ListView with no parent: our list in the root canvas, one line.
        local spy
        p = F.page({})
        r, spy = make(p)
        p.lv.parent = nil
        eq(r.open('custom', rows(), nil, p.lv), true) eq(#p.root.children, 1)
        local said = false
        for _, l in ipairs(spy.logs) do said = said or l:find("no parent of SB's list", 1, true) ~= nil end
        ok(said, "one line says why")
    end,
    -- TITLE: a region page in SB's place writes SB's list texts by name (game log after 9db1edbe): the headers
    -- Text_ListName and Text_ListName_ar the page's name; Text_Sort, Text_Sort_ar and Text_Message blank; every text
    -- logged once; close gives SB's texts back. Another text, even first in tree order, is left. The Custom sort leaves
    -- them (its label is page.lua's).
    a_region_page_takes_sbs_header_and_blanks_its_sort_label = function()
        F.reset()
        local p = F.page({})
        local gear = F.text('Text_Other', 'Gear')
        local sort, sort_ar = F.text('Text_Sort', 'By Stats'), F.text('Text_Sort_ar', 'By Stats')
        local name_ar = F.text('Text_ListName_ar', 'Nano Suit')
        local msg = F.text('Text_Message', 'No exospines available to Equip.')
        table.insert(p.list_root.children, 1, gear)
        for _, t in ipairs({sort, sort_ar, name_ar, msg}) do table.insert(p.list_root.children, t) end
        local r, spy = make(p, {title = function(id) return id == 'presets' and 'Presets' or id end})
        eq(r.open('presets', rows(), nil, p.lv), true)
        eq(p.header.t, 'Presets', 'the header: the page name') eq(name_ar.t, 'Presets', 'its Arabic twin too')
        eq(sort.t, '', 'sort label blank') eq(sort_ar.t, '', 'its Arabic twin blank') eq(msg.t, '', 'message blank')
        eq(gear.t, 'Gear', 'a text of another name left') eq(p.label.t, 'Default')
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l:find("SB's list texts: Text_Other='Gear', Text_ListName='Nano Suit'", 1, true) then said = said + 1 end
        end
        eq(said, 1, 'the texts logged once')
        r.close()
        eq(p.header.t, 'Nano Suit', "SB's header back") eq(name_ar.t, 'Nano Suit') eq(sort.t, 'By Stats')
        eq(sort_ar.t, 'By Stats') eq(msg.t, 'No exospines available to Equip.')
        r.open('custom', rows(), nil, p.lv)
        eq(p.header.t, 'Nano Suit', 'the Custom sort keeps SB header') eq(sort.t, 'By Stats') eq(msg.t ~= '', true)
        r.close()
        r.open('head', rows(), nil, p.lv) eq(p.header.t, 'head') r.forget()
        eq(p.header.t, 'Nano Suit', 'forget gives it back too') eq(name_ar.t, 'Nano Suit')
    end,
    -- Game check of 30fbada4: the Presets list header showed SB's sort key (up-arrow F) though presets never
    -- sort. On a page with no sort label the box holding Text_Sort is Hidden while it holds no other text of SB's list
    -- and not SB's ListView; SB showing it again hides it again; close gives SB's visibility back. A page with a sort
    -- keeps it. A box that holds the header too is kept (one line).
    a_page_with_no_sort_hides_sbs_sort_mark = function()
        F.reset()
        local p = F.page({})
        local box, key = F.panel('HorizontalBox_Sort'), F.panel('Image_Key')
        local sort = F.text('Text_Sort', 'Default')
        function sort:GetParent() return self.parent end
        box.children, sort.parent, key.parent, box.parent = {key, sort}, box, box, p.list_root
        table.insert(p.list_root.children, 1, box)
        function p.header:GetParent() return p.list_root end
        local r, spy = make(p, {title = function() return 'Presets' end})
        r.open('presets', rows(), nil, p.lv)
        eq(box.vis, HIDDEN_V, 'the sort mark hidden') eq(sort.t, '')
        box.vis = 0 -- SB's refill showed it.
        r.tick() eq(box.vis, HIDDEN_V, 'hidden again')
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l == "region list: presets: SB's sort mark hidden (HorizontalBox_Sort, no sort here; it holds Image_Key, "
                .. "Text_Sort; key icon Image inside: yes)" then said = said + 1 end
        end
        eq(said, 1, 'one line')
        r.close() eq(box.vis, 0, "SB's visibility back")
        r.open('head', rows(), nil, p.lv, nil, 'Default') eq(box.vis, 0, 'a page with a sort keeps it') r.close()
        -- The label's box holds the header too: kept.
        sort.parent = p.list_root
        r.open('presets', rows(), nil, p.lv)
        eq(p.list_root.vis, 0, 'the header box kept')
        local kept = false
        for _, l in ipairs(spy.logs) do if l:find("SB's sort mark kept", 1, true) then kept = true end end
        ok(kept, 'kept: said why')
        r.close()
    end,
    -- SB's key icon outside the sort label's box: the Image right beside the box is Hidden too and the
    -- line says so; an Image not beside it (a header background) is kept; close gives both back.
    a_sort_key_icon_beside_the_box_hides_too = function()
        F.reset()
        local p = F.page({})
        local bg, box, key = F.panel('Image_HeaderBg'), F.panel('SizeBox_Sort'), F.panel('Image_Key')
        local sort = F.text('Text_Sort', 'Default')
        function sort:GetParent() return self.parent end
        box.children, sort.parent = {sort}, box
        for _, x in ipairs({bg, key, box}) do x.parent = p.list_root end
        table.insert(p.list_root.children, 1, box)
        table.insert(p.list_root.children, 1, key)
        table.insert(p.list_root.children, 1, bg)
        function p.header:GetParent() return p.list_root end
        local r, spy = make(p, {title = function() return 'Presets' end})
        r.open('presets', rows(), nil, p.lv)
        eq(box.vis, HIDDEN_V, 'the box hidden') eq(key.vis, HIDDEN_V, 'the key icon beside it hidden')
        eq(bg.vis, 0, 'the header background kept')
        key.vis = 0 -- SB's refill showed it.
        r.tick() eq(key.vis, HIDDEN_V, 'hidden again')
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l == "region list: presets: SB's sort mark hidden (SizeBox_Sort, no sort here; it holds Text_Sort; key "
                .. "icon Image inside: no; hidden beside it: Image_Key)" then said = said + 1 end
        end
        eq(said, 1, 'one line')
        r.close() eq(box.vis, 0, "SB's visibility back") eq(key.vis, 0)
    end,
    -- P3 (Schizo 1 Dec 2026): a region page's sort label (open's label: Default or Favorites) in SB's Text_Sort and its
    -- Arabic twin; a favourite row draws SB's favourite mark (bFavorites).
    a_region_page_shows_its_sort_label_and_favourites = function()
        F.reset()
        local p = F.page({})
        local sort, sort_ar = F.text('Text_Sort', 'By Stats'), F.text('Text_Sort_ar', 'By Stats')
        for _, t in ipairs({sort, sort_ar}) do table.insert(p.list_root.children, t) end
        local r = make(p, {title = function() return 'Head' end})
        local list = rows()
        list[2].fav = true
        eq(r.open('head', list, nil, p.lv, nil, 'Favorites'), true)
        eq(sort.t, 'Favorites', 'the sort label') eq(sort_ar.t, 'Favorites')
        local lv = p.overlay.children[2]
        eq(lv.items[2].bFavorites, true, 'a favourite row marked') eq(lv.items[3].bFavorites, false)
        r.close() eq(sort.t, 'By Stats', "SB's label back")
        r.open('head', rows(), nil, p.lv) eq(sort.t, '', 'no label: blank as before')
    end,
    -- Coming soon pages write Text_Message (SB's empty-list line) and leave the sort label blank.
    a_coming_soon_page_writes_the_empty_list_message = function()
        F.reset()
        local p = F.page({})
        local msg = F.text('Text_Message', 'No exospines available to Equip.')
        table.insert(p.list_root.children, msg)
        local r = make(p, {title = function() return 'Torso' end,
            message = function(id) return id == 'torso' and 'This page is in beta. It is not ready yet.' or nil end})
        eq(r.open('torso', {}, nil, p.lv), true)
        eq(p.header.t, 'Torso') eq(msg.t, 'This page is in beta. It is not ready yet.')
        r.close()
        eq(msg.t, 'No exospines available to Equip.', "SB's message back")
        r.open('head', {}, nil, p.lv)
        eq(msg.t, '', 'a built page still blanks it')
        r.close()
    end,
    -- Game check of 8ed5d184: the Favorites sort with no favourite showed an empty list and SB's last detail
    -- (Exospine). An empty page writes o.message(region, rows) on SB's empty-list line and our panel: the page's name
    -- and that line, never SB's detail.
    an_empty_favourites_page_says_so_in_our_panel = function()
        F.reset()
        local p = F.page({})
        local msg = F.text('Text_Message', 'No exospines available to Equip.')
        table.insert(p.list_root.children, msg)
        local asked
        local r = make(p, {title = function() return 'Head' end,
            message = function(id, rows) asked = rows if #rows == 0 then return 'No favourites yet.' end end})
        eq(r.open('head', {}, nil, p.lv), true)
        eq(#asked, 0, 'the rows asked with the region')
        eq(msg.t, 'No favourites yet.')
        r.tick()
        eq(p.title.t, 'Head', 'our panel: the page name') eq(p.desc.t, 'No favourites yet.', 'and the line')
        r.close() eq(p.title.t, 'SB name', "SB's text back")
        r.open('head', rows(), nil, p.lv)
        eq(msg.t, '', 'rows: no line')
        r.close()
    end,
    -- SBListViewWidget pads its list with empty slots (bFillEmptySlot +0x8a4, USBListViewEmptyItem rows [V Ghidra
    -- FUN_142530c30]): the game showed 7 empty frames under the Presets page's 2 rows and our fill ran each tick
    -- (game log after 470769e0). Those slots are not rows: our rows stay, no fill again. SB's own rows still go out,
    -- the count of such refills logged once at close.
    sbs_empty_slots_are_not_rows_not_ours = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('presets', rows(), nil, p.lv)
        local lv = p.overlay.children[2]
        eq(#lv.items, 8)
        local empty = F.obj('SBListViewEmptyItem')
        for _ = 1, 7 do lv.items[#lv.items + 1] = F.item({}, empty) end
        local adds = F.count('AddItem')
        for _ = 1, 5 do r.tick() end
        eq(F.count('ClearListItems'), 0, 'no refill') eq(F.count('AddItem'), adds, 'no fill again')
        eq(#lv.items, 15, "SB's empty slots left as SB put them")
        local fills = 0
        for _, l in ipairs(spy.logs) do if l:find('presets: 8 rows', 1, true) then fills = fills + 1 end end
        eq(fills, 1, 'one fill, one line')
        for i = 0, 2 do lv.items[#lv.items + 1] = F.row(i) end
        r.tick() eq(F.count('ClearListItems'), 1, "SB's rows: ours put in again") eq(#lv.items, 8)
        for i = 0, 2 do lv.items[#lv.items + 1] = F.row(i) end
        r.tick() eq(F.count('ClearListItems'), 2)
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('rows not ours', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line at the first')
        r.close()
        local closed = nil
        for _, l in ipairs(spy.logs) do if l:find('our rows put in again 2 times', 1, true) then closed = l end end
        ok(closed ~= nil, 'the count logged at close')
    end,
    -- SB's refill writes its list texts and its detail panel back (game log after 470769e0: 'Exospine', 'Default',
    -- Chain-Type Exospine Mk2's title): while the page shows ours are written again when they differ; close gives
    -- back SB's first texts.
    sbs_refill_texts_are_written_over_again = function()
        F.reset()
        local p = F.page({})
        local sort = F.text('Text_Sort', 'Default')
        table.insert(p.list_root.children, sort)
        local r = make(p, {title = function() return 'Presets' end})
        r.open('presets', rows(), nil, p.lv)
        r.tick() eq(p.title.t, 'Face 1')
        p.header.t, sort.t, p.title.t, p.desc.t = 'Exospine', 'Default', 'Chain-Type Exospine Mk2', 'Exospine text'
        F.calls = {}
        r.tick()
        eq(p.header.t, 'Presets') eq(sort.t, '') eq(p.title.t, 'Face 1') eq(p.desc.t, 'Pack 1')
        F.calls = {}
        r.tick()
        local writes = 0
        for _, c in ipairs(F.calls) do if c:find('^SetText') then writes = writes + 1 end end
        eq(writes, 0, 'the same texts: no write')
        r.close()
        eq(p.header.t, 'Nano Suit', "SB's first header back") eq(sort.t, 'Default')
    end,
    -- S1 (sweep of c972e17c): the highlighted row of the Custom list drew its stars and no name. SB's entry shows the
    -- selected style in a TextBlock our row object does not fill. On the selected row's entry each shown TextBlock left
    -- blank takes the row's name while no shown TextBlock has it; the next selection gives it back. The entry's
    -- TextBlocks are logged once.
    the_selected_entry_shows_the_row_name = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('custom', {{id = 'custom:a', text = 'A2 Special', fit = 'a'}, {id = 'custom:b', text = 'B', fit = 'b'}})
        local lv = ours(p).ListView_Inven
        local function entry(item, name_vis, sel_vis)
            local root = F.panel('Overlay')
            local name = F.text('Text_Name', item.ItemName)
            local sel = F.text('Text_Name_Selected', '')
            name.vis, sel.vis = name_vis, sel_vis
            for _, t in ipairs({name, sel}) do
                function t:IsVisible() return self.vis end
                function t:GetVisibility() return self.vis and 4 or 1 end
            end
            root:AddChild(name) root:AddChild(sel)
            return F.obj('Entry', {item = item, IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root}), name = name, sel = sel})
        end
        local e1 = entry(lv.items[1], false, true)
        local e2 = entry(lv.items[2], true, false)
        function lv:GetDisplayedEntryWidgets() return {e1, e2} end
        r.tick()
        eq(e1.sel.t, 'A2 Special', 'the selected style takes the name') eq(e1.name.t, 'A2 Special')
        eq(e2.sel.t, '', 'an unselected entry untouched')
        r.tick() eq(F.count('SetText Text_Name_Selected'), 1, 'written once')
        local dumps = 0
        for _, l in ipairs(spy.logs) do
            if l:find("region list: selected entry's texts: Text_Name='A2 Special' hidden, Text_Name_Selected='' shown",
                1, true) then dumps = dumps + 1 end
        end
        eq(dumps, 1, 'the dump once')
        -- The selection moves: the name written given back; the new selected entry takes its own.
        e1.name.vis, e1.sel.vis, e2.name.vis, e2.sel.vis = true, false, false, true
        lv.select(1) r.tick()
        eq(e1.sel.t, '', 'given back') eq(e2.sel.t, 'B')
        -- An entry that shows the name already: nothing written.
        F.reset()
        e2.sel.t = 'B'
        r.tick() eq(F.count('SetText Text_Name_Selected'), 0)
    end,
    -- Game check of f629afd4: after Take picture on the Earrings Custom list the row's name was blank 1 to 3 s:
    -- a reicon makes the entries again. RegenerateAllEntries empties the drawn entries (Ghidra: FUN_143caffe0 sets
    -- the count +0x148 to 0), so the read right after it finds none. The entry drawn next is blank and gets the name at
    -- the read after, with no RENAME rest. One line.
    the_name_comes_back_on_the_entry_drawn_after_a_reicon = function()
        F.reset()
        local p = F.page({})
        local now, pic = 0, 'old'
        local r, spy = make(p, {clock = function() return now end,
            icon = function(row) return "Texture2D'/G/" .. row.id .. '_' .. pic .. "'" end})
        r.open('custom', {{id = 'custom:e', text = 'Bayonetta Earrings', fit = 'e'}, {id = 'custom:b', text = 'B', fit = 'b'}})
        local lv = ours(p).ListView_Inven
        local function entry(item)
            local root = F.panel('Overlay')
            local sel = F.text('Text_Name_Selected', '')
            function sel:IsVisible() return true end
            root:AddChild(sel)
            return F.obj('Entry', {item = item, IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root}), sel = sel})
        end
        local shown = {entry(lv.items[1])}
        function lv:GetDisplayedEntryWidgets() return shown end
        for _ = 1, 4 do r.tick() end
        eq(shown[1].sel.t, 'Bayonetta Earrings', 'named')
        pic = 'new' -- Take picture: a new icon of e.
        eq(r.reicon('e'), 1, 'its row in place')
        shown = {} -- No entry drawn right after the regen.
        r.tick()
        shown = {entry(lv.items[1])} -- The entry drawn after the regen: blank.
        r.tick()
        eq(shown[1].sel.t, 'Bayonetta Earrings', 'the new entry named at the next read')
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l == 'region list: the selected entry named again after its entries were made again' then
                said = said + 1
            end
        end
        eq(said, 1, table.concat(spy.logs, ' | '))
    end,
    -- Measured in game (Mai's row on the Nano Suit Custom list showed the new picture only after the selection moved
    -- away): Make preview's texture goes on the Images of the drawn entry that drew the old icon at once; no regen, so
    -- the selected entry keeps its name. A drawn entry with no such Image: the entries made again as before.
    reicon_puts_the_new_picture_on_the_drawn_entry = function()
        F.reset()
        local p = F.page({})
        local pic = 'old'
        local r, spy = make(p, {icon = function(row) return "Texture2D'/G/" .. row.id .. '_' .. pic .. "'" end})
        r.open('custom', {{id = 'custom:mai', text = 'Mai', fit = 'mai'}, {id = 'custom:b', text = 'B', fit = 'b'}})
        local lv = ours(p).ListView_Inven
        local old = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/custom:mai_old' end})
        local img = F.panel('Image_Icon')
        img.Brush = {ResourceObject = old}
        function img:SetBrushFromTexture(t, match) F.call('SetBrushFromTexture'); self.tex, self.match = t, match end
        local root = F.panel('Overlay')
        root:AddChild(img)
        local shown = {F.obj('Entry', {item = lv.items[1], IsHovered = function() return false end,
            WidgetTree = F.obj('WidgetTree', {RootWidget = root})})}
        function lv:GetDisplayedEntryWidgets() return shown end
        for _ = 1, 4 do r.tick() end
        eq(lv.items[1].IconAssetPath, "Texture2D'/G/custom:mai_old'")
        local n0 = F.count('RegenerateAllEntries')
        pic = 'new'
        local tex = F.obj('Texture2D_New')
        eq(r.reicon('mai', tex), 1, 'its row in place')
        eq(img.tex, tex, 'the drawn entry shows the new picture at once') eq(img.match, false)
        eq(lv.items[1].IconAssetPath, "Texture2D'/G/custom:mai_new'")
        eq(F.count('RegenerateAllEntries'), n0, 'no regen')
        ok(spy.logs[#spy.logs]:find('region list: mai icon read again on 1 row(s): 1 drawn entry(ies), 1 Image(s) given '
            .. 'the new picture, 0 with none', 1, true), spy.logs[#spy.logs])
        pic = 'newer'
        eq(r.reicon('mai', F.obj('Texture2D_Newer')), 1)
        eq(F.count('RegenerateAllEntries'), n0 + 1, 'no Image drew the old icon: made again')
    end,
    -- Measured in game (Mai's selected row on the Custom list drew her picture almost black): the selected entry's
    -- Images of our picture draw white again while SB's selected style comes (RegionList.LIT_FOR s after the change);
    -- the row left behind keeps SB's unselected style (review: no dark colour given back); a glyph keeps SB's
    -- style. Stars: each entry of ours hides its grade_<n>
    -- Image. With coop closet debug on the selected entry's tree is dumped once a Lua load.
    our_selected_picture_keeps_its_look_and_no_stars = function()
        F.reset()
        local Debug = require('closet.debug')
        Debug.on, RegionList.dumped, List.lit_said = true, nil, nil
        local p = F.page({})
        local now = 0
        local spy = {logs = {}}
        local r = RegionList.new({master = function() return p.master end, class = function() return F.LIST_CLASS end,
            make_row = List.make_row, row_class = function() return F.CLASS end, controller = function() return PC end,
            icon = function(row) return "Texture2D'/G/" .. row.id .. "'" end,
            placeholder = function(row) return row.id == 'custom:g' and "Texture2D'/G/custom:g'" or "Texture2D'/G/glyph'" end,
            clock = function() return now end, log = function(m) spy.logs[#spy.logs + 1] = m end})
        r.open('custom', {{id = 'custom:mai', text = 'Mai', fit = 'mai'}, {id = 'custom:g', text = 'G', fit = 'g'}})
        local lv = ours(p).ListView_Inven
        local function entry(item, path)
            local img, grade = F.panel('Image_Icon'), F.panel('Image_Grade')
            img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D ' .. path end})}
            img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
            function img:SetColorAndOpacity(c) F.call('SetColorAndOpacity'); self.ColorAndOpacity = c end
            grade.Brush = {ResourceObject = F.obj('grade_3')}
            local root = F.panel('Overlay')
            root:AddChild(img) root:AddChild(grade)
            return F.obj('Entry', {item = item, IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root})}), img, grade
        end
        local e1, i1, g1 = entry(lv.items[1], '/G/custom:mai')
        local e2, i2, g2 = entry(lv.items[2], '/G/custom:g')
        function lv:GetDisplayedEntryWidgets() return {e1, e2} end
        lv.select(0)
        for _ = 1, 3 do now = now + 0.05; r.tick() end
        same(i1.ColorAndOpacity, {R = 1, G = 1, B = 1, A = 1}, 'our selected picture drawn white')
        eq(i2.ColorAndOpacity.R, 0.1, 'not selected: left alone')
        eq(g1.vis, 2, 'its stars Hidden') eq(g2.vis, 2)
        i1.ColorAndOpacity = {R = 0.2, G = 0.2, B = 0.2, A = 1} -- SB's style a frame later.
        now = now + 0.05; r.tick()
        eq(i1.ColorAndOpacity.R, 1, 'white again within LIT_FOR')
        now = now + RegionList.LIT_FOR
        r.tick()
        i1.ColorAndOpacity = {R = 0.3, G = 0.3, B = 0.3, A = 1}
        now = now + 0.05; r.tick()
        eq(i1.ColorAndOpacity.R, 0.3, 'no write past LIT_FOR with the same selection')
        lv.select(1) -- The glyph row.
        i1.ColorAndOpacity = {R = 1, G = 1, B = 1, A = 1} -- SB's unselected style as the selection leaves.
        for _ = 1, 3 do now = now + 0.05; r.tick() end
        eq(i1.ColorAndOpacity.R, 1, 'the row left behind is not darkened')
        eq(i2.ColorAndOpacity.R, 0.1, "a glyph keeps SB's style")
        local log = table.concat(spy.logs, ' | ')
        ok(log:find(
            'equip: our picture on the selected entry drew ColorAndOpacity 0.10,0.10,0.10 (brush tint ?): white', 1, true),
            log)
        ok(log:find("region list: SB's grade stars hidden on our entries (1 Image(s) an entry)", 1, true), log)
        ok(log:find("region list: the entry our picture left keeps SB's style, no colour given back", 1, true), log)
        ok(log:find('equip: region list selected entry tree, 3 widget(s)', 1, true), log)
        ok(log:find('1 Image_Icon ? v0 c0.10,0.10,0.10,1.00 tint nil brush Texture2D', 1, true), log)
        Debug.on = false
    end,
    -- (AiK : War Aegis before its picture and AiK Ocean String, selected, drew their hanger white on SB's
    -- white highlight): a selected row whose icon is SB's outline (the framed square of an OutfitImage among SB's UI
    -- textures with no Make preview mark, or one of SB's DLC UI textures) keeps SB's selected style; a picture (Make
    -- preview's square, a pack's own image) is drawn white. One line a Lua load.
    a_selected_outline_keeps_sbs_style = function()
        F.reset()
        require('closet.debug').on = false
        package.loaded.UEHelpers = package.loaded.UEHelpers or {GetPlayer = function() return nil end}
        local Thumbs = require('closet.thumbs')
        local was, files, root = Thumbs.fs.exists, {}, List.FOLDER
        files[Thumbs.framed_file(root, 'aegis')] = true -- Framed from SB's outline, no picture made.
        files[Thumbs.framed_file(root, 'mai')], files[Thumbs.made_file(root, 'mai')] = true, true -- Make preview's.
        Thumbs.fs.exists = function(f) return files[f] == true end
        List.thumbs, Thumbs.REV, List.outline_said = Thumbs, Thumbs.REV + 1, nil
        local good, why = pcall(function()
            local p = F.page({})
            local now = 0
            local spy = {logs = {}}
            local DLC = '/Game/DLC_2/Art/UI/Texture/Item/Nanosuit/NanoSuit_Icon_BS_Nikke_06.NanoSuit_Icon_BS_Nikke_06'
            local function path(row) return row.fit == 'dlc' and DLC or '/Engine/Transient.Texture2D_' .. row.fit end
            local r = RegionList.new({master = function() return p.master end, class = function() return F.LIST_CLASS end,
                make_row = List.make_row, row_class = function() return F.CLASS end, controller = function() return PC end,
                icon = function(row) return "Texture2D'" .. path(row) .. "'" end,
                placeholder = function() return "Texture2D'/G/glyph'" end,
                clock = function() return now end, log = function(m) spy.logs[#spy.logs + 1] = m end})
            local rows = {
                {id = 'custom:aegis', text = 'War Aegis', fit = 'aegis',
                    icon = '/Game/Art/UI/Texture/Item/NanoSuit/NanoSuit_Icon_BS_42.NanoSuit_Icon_BS_42'},
                {id = 'custom:mai', text = 'Mai', fit = 'mai',
                    icon = '/Game/Art/UI/Texture/Item/LillyCostume/Deco_Icon_LilyCostume_003.Deco_Icon_LilyCostume_003'},
                {id = 'custom:own', text = 'Own', fit = 'own', icon = '/Game/OutfitMods/Own/own.own'},
                {id = 'custom:dlc', text = 'DLC', fit = 'dlc'}}
            r.open('custom', rows)
            local lv = ours(p).ListView_Inven
            local shown, imgs = {}, {}
            for i, row in ipairs(rows) do
                local img = F.panel('Image_Icon')
                img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D ' .. path(row) end})}
                img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1} -- SB's selected style.
                function img:SetColorAndOpacity(c) self.ColorAndOpacity = c end
                local root = F.panel('Overlay')
                root:AddChild(img)
                shown[i] = F.obj('Entry', {item = lv.items[i], IsHovered = function() return false end,
                    WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
                imgs[row.fit] = img
            end
            function lv:GetDisplayedEntryWidgets() return shown end
            local want = {aegis = 0.1, mai = 1, own = 1, dlc = 0.1}
            for i, row in ipairs(rows) do
                lv.select(i - 1)
                for _ = 1, 3 do now = now + 0.05; r.tick() end
                eq(imgs[row.fit].ColorAndOpacity.R, want[row.fit], row.fit .. ' selected')
            end
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('selected style, not made white', 1, true) then
                said = said + 1 end end
            eq(said, 1, 'one line a Lua load')
            local log = table.concat(spy.logs, ' | ')
            ok(log:find("equip: aegis's framed square is SB's outline (its OutfitImage /Game/Art/UI/Texture/Item/NanoSuit/"
                .. "NanoSuit_Icon_BS_42.NanoSuit_Icon_BS_42, no Make preview): it keeps SB's selected style, not made "
                .. 'white', 1, true), log)
        end)
        Thumbs.fs.exists, List.thumbs = was, nil
        if not good then error(why, 0) end
    end,
    -- After a picture (Take picture on the selected A_TK row, a glyph until then, drew its new
    -- picture dark until the selection moved): the selected entry's Images that took the picture draw white at once,
    -- then at the next tick (SB's style may come again); the row not selected keeps SB's style.
    a_new_picture_on_the_selected_entry_draws_white = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local now, pic = 0, nil
        local spy = {logs = {}}
        local r = RegionList.new({master = function() return p.master end, class = function() return F.LIST_CLASS end,
            make_row = List.make_row, row_class = function() return F.CLASS end, controller = function() return PC end,
            icon = function(row) return pic and "Texture2D'/G/" .. row.id .. pic .. "'" or "Texture2D'/G/glyph'" end,
            placeholder = function() return "Texture2D'/G/glyph'" end,
            clock = function() return now end, log = function(m) spy.logs[#spy.logs + 1] = m end})
        r.open('custom', {{id = 'custom:tk', text = 'TK', fit = 'tk'}, {id = 'custom:b', text = 'B', fit = 'b'}})
        local lv = ours(p).ListView_Inven
        local function entry(item)
            local img = F.panel('Image_Icon')
            img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/glyph' end})}
            img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
            function img:SetColorAndOpacity(c) self.ColorAndOpacity = c end
            function img:SetBrushFromTexture(x) self.Brush = {ResourceObject = x} end
            local root = F.panel('Overlay')
            root:AddChild(img)
            return F.obj('Entry', {item = item, IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root})}), img
        end
        local e1, i1 = entry(lv.items[1])
        local e2, i2 = entry(lv.items[2])
        function lv:GetDisplayedEntryWidgets() return {e1, e2} end
        lv.select(0)
        for _ = 1, 4 do now = now + 0.1; r.tick() end
        now = now + RegionList.LIT_FOR
        r.tick()
        eq(i1.ColorAndOpacity.R, 0.1, "a glyph keeps SB's style")
        pic = '_new'
        local tex = F.obj('Texture2D_New', {GetFullName = function() return 'Texture2D /G/custom:tk_new' end})
        eq(r.reicon('tk', tex), 1)
        eq(i1.Brush.ResourceObject, tex, 'the new picture on the selected entry')
        same(i1.ColorAndOpacity, {R = 1, G = 1, B = 1, A = 1}, 'drawn white at once')
        i1.ColorAndOpacity = {R = 0.2, G = 0.2, B = 0.2, A = 1} -- SB's selected style again a frame later.
        now = now + 0.05; r.tick(true)
        eq(i1.ColorAndOpacity.R, 1, 'white again at the next tick, a still one too')
        eq(i2.ColorAndOpacity.R, 0.1, 'not selected: left alone')
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('(after a picture)', 1, true) then said = said + 1 end end
        eq(said, 1, 'one line a Lua load')
    end,
    -- Stars: an entry's first walk costs (2 to 4 ms in game, 3 ms a walk here): a tick stops at RegionList.BUDGET after
    -- one entry; the next ticks read on (no rest) until every drawn entry hid its stars. No icon here: no regen, the
    -- first set of drawn entries still hides its stars.
    the_star_walks_spread_over_ticks = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local now = 0
        local r = make(p, {clock = function() return now end, icon = function() return nil end})
        local many = {}
        for i = 1, 5 do many[i] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many)
        local lv = ours(p).ListView_Inven
        local grades, shown = {}, {}
        for i = 1, 5 do
            local grade = F.panel('Image_Grade')
            grade.Brush = {ResourceObject = F.obj('grade_3')}
            local root = F.panel('Overlay')
            root:AddChild(grade)
            local count = root.GetChildrenCount
            function root:GetChildrenCount() now = now + 0.003; return count(self) end -- A walk's cost.
            grades[i] = grade
            shown[i] = F.obj('Entry', {item = lv.items[i], IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        end
        function lv:GetDisplayedEntryWidgets() return shown end
        local function hidden() local n = 0 for _, g in ipairs(grades) do if g.vis == 2 then n = n + 1 end end return n end
        local most, before, ticks = 0, 0, 0
        while hidden() < 5 and ticks < 40 do
            now = now + 0.05; r.tick(true); ticks = ticks + 1
            most = math.max(most, hidden() - before)
            before = hidden()
        end
        eq(hidden(), 5, 'every entry in the end (' .. ticks .. ' ticks)')
        ok(most <= 1, most .. ' entries walked in one tick')
    end,
    -- (review: the selected entry's name walk, our picture's walk and the stars' walks each
    -- had their own budget in one tick): a tick's entry walks share one RegionList.BUDGET from the tick's start, so with
    -- 3 ms walks one walk a tick. Our picture is still drawn white and every entry hides its stars in the end.
    a_ticks_entry_walks_share_one_budget = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local now = 0
        local r, spy = make(p, {clock = function() return now end,
            icon = function(row) return "Texture2D'/G/" .. row.id .. "'" end})
        local many = {}
        for i = 1, 4 do many[i] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many)
        local lv = ours(p).ListView_Inven
        for _ = 1, 4 do now = now + 0.05; r.tick() end
        local grades, shown, img = {}, {}, nil
        for i = 1, 4 do
            local grade, icon = F.panel('Image_Grade'), F.panel('Image_Icon')
            grade.Brush = {ResourceObject = F.obj('grade_3')}
            icon.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/custom:' .. i end})}
            icon.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
            function icon:SetColorAndOpacity(c) self.ColorAndOpacity = c end
            if i == 1 then img = icon end
            local root = F.panel('Overlay')
            root:AddChild(icon) root:AddChild(grade)
            local count = root.GetChildrenCount
            function root:GetChildrenCount() now = now + 0.003; return count(self) end -- A walk's cost.
            grades[i] = grade
            shown[i] = F.obj('Entry', {item = lv.items[i], IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        end
        function lv:GetDisplayedEntryWidgets() return shown end
        lv.select(0)
        local most = 0
        for _ = 1, 30 do
            local t0 = now
            now = now + 0.05; r.tick()
            most = math.max(most, now - t0 - 0.05)
        end
        ok(most <= RegionList.BUDGET + 1e-9, ('%.1f ms of entry walks in one tick'):format(most * 1000))
        eq(img.ColorAndOpacity.R, 1, 'our selected picture drawn white')
        local hidden = 0
        for _, g in ipairs(grades) do if g.vis == 2 then hidden = hidden + 1 end end
        eq(hidden, 4, 'every entry hid its stars')
        local log = table.concat(spy.logs, ' | ')
        ok(log:find("region list: a tick's entry walks (name, our picture, stars) share one RegionList.BUDGET", 1, true),
            log)
    end,
    -- Measured in game (region 0.1 KB a pass idle on the Custom list): our list's and ListView's full names are
    -- checked once a RegionList.NAMED s (1 s), not each tick.
    still_ticks_read_full_names_once_a_second = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local r = make(p, {clock = function() return now end})
        r.open('custom', {{id = 'custom:a', text = 'A', fit = 'a'}})
        for _ = 1, 20 do now = now + 0.05; r.tick() end
        eq(RegionList.NAMED, 1)
        local w, lv, names = ours(p), ours(p).ListView_Inven, 0
        for _, x in ipairs({w, lv}) do
            local f = x.GetFullName
            x.GetFullName = function(...) names = names + 1; return f(...) end
        end
        for _ = 1, 40 do now = now + 0.05; r.tick(true) end -- 2 s.
        ok(names <= 2 * 3, names .. ' full names in 2 s')
    end,
    -- Review of 526fbea2: the drawn entries and their items are read under pcall (as list.reicon), so a raise there
    -- leaves the page's answer whole; the rows still take the new icon.
    reicon_reads_the_drawn_entries_under_pcall = function()
        F.reset()
        local p = F.page({})
        local pic = 'old'
        local r = make(p, {icon = function(row) return "Texture2D'/G/" .. row.id .. '_' .. pic .. "'" end})
        r.open('custom', {{id = 'custom:mai', text = 'Mai', fit = 'mai'}})
        local lv = ours(p).ListView_Inven
        for _ = 1, 4 do r.tick() end
        local e = F.obj('Entry', {item = lv.items[1], IsHovered = function() return false end})
        function lv:GetDisplayedEntryWidgets() return {e} end
        local lib = F.paths['/Script/UMG.Default__UserObjectListEntryLibrary']
        local get = lib.GetListItemObject
        lib.GetListItemObject = function() error('entry gone') end
        pic = 'new'
        local good, n = pcall(r.reicon, 'mai', F.obj('Texture2D_New'))
        lib.GetListItemObject = get
        eq(good, true, tostring(n)) eq(n, 1)
        eq(lv.items[1].IconAssetPath, "Texture2D'/G/custom:mai_new'")
        function lv:GetDisplayedEntryWidgets() error('list gone') end
        pic = 'newer'
        good, n = pcall(r.reicon, 'mai', F.obj('Texture2D_Newer'))
        eq(good, true, tostring(n)) eq(n, 1)
    end,
    -- Measured in game (region 11-22 ms a fill step): a fill step ends once its rows took BUDGET s (each clock
    -- read here 0.5 ms later, about a row's cost in game), at least one row a step; the open's row further down is
    -- still selected when it comes.
    -- Measured in game ('sort 9.0' in the pass that opened the Custom sort): the open's rows count the open's own
    -- reads against their budget: a slow open puts its first row in, fill_step the rest.
    the_open_rows_count_the_open_reads = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local r = RegionList.new({master = function() return p.master end,
            class = function() now = now + RegionList.BUDGET + 0.001; return F.LIST_CLASS end, -- A slow list made.
            make_row = List.make_row, row_class = function() return F.CLASS end, controller = function() return PC end,
            icon = function() return nil end, clock = function() return now end, log = function() end})
        r.open('head', rows())
        local lv = ours(p).ListView_Inven
        eq(#lv.items, 1, 'the open took the budget: its first row only')
        while r.filling() do r.fill_step() end
        eq(#lv.items, 8, 'fill_step the rest')
    end,
    a_fill_step_ends_at_its_budget = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local r = make(p, {clock = function() now = now + 0.0005; return now end})
        local many = {}
        for i = 1, 60 do many[i] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many, nil, nil, 'custom:30')
        local lv = ours(p).ListView_Inven
        local most, before = #lv.items, #lv.items
        for _ = 1, 40 do
            r.fill_step()
            most, before = math.max(most, #lv.items - before), #lv.items
        end
        ok(most <= RegionList.BUDGET / 0.0005 + 1, most .. ' rows in one step')
        eq(#lv.items, 60, 'every row in') eq(lv.sel, lv.items[30], "the open's row selected")
    end,
    -- Measured in game (region 11-22 ms a read and 15.6 KB a pass on the Custom list of 238 rows): a steady read
    -- walks none of the rows (GetListItems), reads a full name once a NAMED s, walks the selected entry's tree again
    -- only after RENAME s. seen() between two reads reads nothing.
    a_steady_read_of_238_rows_walks_nothing = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local r = make(p, {clock = function() return now end})
        local many = {}
        for i = 1, 238 do many[i] = {id = 'custom:' .. i, text = 'Row ' .. i, fit = 'f' .. i} end
        r.open('custom', many)
        local lv = ours(p).ListView_Inven
        lv.shown = 12
        for _ = 1, 40 do now = now + 0.1; r.tick() end
        eq(r.filling(), false, 'every row in') eq(#lv.items, 238)
        local root = F.panel('Overlay')
        local name = F.text('Text_Name', 'Row 1')
        function name:IsVisible() return true end
        root:AddChild(name)
        local e = F.obj('Entry', {item = lv.items[1], IsHovered = function() return false end,
            WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        function lv:GetDisplayedEntryWidgets() return {e} end
        -- The walk of the fake entries before (no TextBlock) rests RENAME s as one that named the row.
        now = now + RegionList.RENAME; r.tick()
        local n = {}
        local function count(x, k)
            local f = x[k]
            x[k] = function(...) n[k] = (n[k] or 0) + 1; return f(...) end
        end
        count(lv, 'GetListItems') count(lv, 'GetDisplayedEntryWidgets') count(lv, 'GetFullName')
        count(ours(p), 'GetFullName') count(name, 'GetText')
        local reads = 0
        for _ = 1, 2 do now = now + 0.1; r.tick(); reads = reads + 1 end
        eq(n.GetListItems, nil, 'no row walk') ok((n.GetFullName or 0) <= 2, (n.GetFullName or 0) .. ' full names: once a NAMED s each')
        eq(n.GetText, nil, "the name shows: the entry's texts not read again")
        local drawn = n.GetDisplayedEntryWidgets
        ok(drawn <= 2 * reads, drawn .. ' entry reads in ' .. reads .. ' reads')
        eq(r.seen(), many[1], 'the row the last read saw') eq(n.GetDisplayedEntryWidgets, drawn, 'seen read nothing')
        now = now + RegionList.RENAME; r.tick()
        eq(n.GetText, 1, 'RENAME s later: looked at again')
        lv.items[#lv.items + 1] = F.item({}) -- SB put a row of its own in: the count changed, the rows walked.
        now = now + 0.1; r.tick()
        eq(n.GetListItems, 1, 'a new count: one walk')
    end,
    -- Review of e4001c0a: UMG's IsVisible reads the widget's own visibility only. A name block in a collapsed parent
    -- or on an inactive WidgetSwitcher page is not shown; a second shown blank block (a count, a badge) never takes
    -- the name: with more than one shown blank block nothing is written and the count is logged.
    the_selected_entry_reads_shown_through_its_parents = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        r.open('custom', {{id = 'custom:a', text = 'A2 Special', fit = 'a'}})
        local lv = ours(p).ListView_Inven
        -- root > Normal (collapsed) > Text_Name 'A2 Special'; root > Selected > Text_Name_Selected ''.
        local root, normal, selected = F.panel('Overlay'), F.panel('Normal'), F.panel('Selected')
        local name, sel = F.text('Text_Name', 'A2 Special'), F.text('Text_Name_Selected', '')
        for _, t in ipairs({name, sel}) do function t:IsVisible() return true end end
        normal.vis = 1
        normal:AddChild(name) selected:AddChild(sel) root:AddChild(normal) root:AddChild(selected)
        local e = F.obj('Entry', {item = lv.items[1], IsHovered = function() return false end,
            WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        function lv:GetDisplayedEntryWidgets() return {e} end
        r.tick()
        eq(sel.t, 'A2 Special', 'the name in a collapsed parent is not shown: the selected block takes it')
        -- The same on a WidgetSwitcher: its inactive page is not shown.
        F.reset()
        normal.vis = 0
        sel.t = ''
        function root:GetActiveWidgetIndex() return 1 end
        r.close()
        r.open('custom', {{id = 'custom:a', text = 'A2 Special', fit = 'a'}})
        lv = ours(p).ListView_Inven
        e.item = lv.items[1]
        function lv:GetDisplayedEntryWidgets() return {e} end
        r.tick()
        eq(sel.t, 'A2 Special', "the switcher's inactive page is not shown")
        -- An extra shown blank block: nothing written, the count logged.
        F.reset()
        root.GetActiveWidgetIndex = nil
        normal.vis = 1
        sel.t = ''
        local count = F.text('Text_Count', '')
        function count:IsVisible() return true end
        selected:AddChild(count)
        r.close()
        r.open('custom', {{id = 'custom:a', text = 'A2 Special', fit = 'a'}})
        lv = ours(p).ListView_Inven
        e.item = lv.items[1]
        function lv:GetDisplayedEntryWidgets() return {e} end
        r.tick()
        eq(sel.t, '', 'two blank blocks: none takes the name') eq(count.t, '')
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l:find('region list: the selected entry not named: 2 shown blank TextBlocks', 1, true) then
                said = said + 1
            end
        end
        eq(said, 1, 'the count logged once')
    end,
    -- S5 (game check of 30fbada4): 'visible yes, in SB's list's Overlay_2' and no row drawn. info walks our
    -- ListView's ancestors (through a user widget's WidgetTree to the user widget) with visibility and opacity.
    info_lists_each_ancestor_with_visibility_and_opacity = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        p.overlay.GetRenderOpacity = function() return 0 end
        p.list_root.GetRenderOpacity = function() return 1 end
        p.inven.GetRenderOpacity = function() return 0.5 end
        p.list_root.GetOuter = function() return p.inven.WidgetTree end
        p.inven.WidgetTree.GetOuter = function() return p.inven end
        eq(r.open('presets', rows(), nil, p.lv), true)
        local line = r.info()
        ok(line:find('up: Overlay_2 v0 o0.00 < Overlay_1 v0 o1.00 < WB_Equip_Inven v4 o0.50', 1, true), line)
    end,
    -- The rows read their icons from the row the list opens on to two pages on; a scroll
    -- reads the next ones, once each.
    icons_load_around_the_drawn_rows = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 1, 40 do many[i] = {id = 'r' .. i, text = 'R' .. i, fit = 'f' .. i} end
        r.open('head', many)
        repeat r.tick() until not r.filling() -- A chunk a tick.
        r.tick()
        local lv = ours(p).ListView_Inven
        eq(#lv.items, 40, 'every row in the list') eq(#spy.icons, 24, 'two pages of icons at the open')
        eq(lv.items[24].IconAssetPath, "Texture2D'/G/r24'") ok(lv.items[25].IconAssetPath ~= "Texture2D'/G/r25'")
        lv.first = 20
        r.tick()
        eq(#spy.icons, 40, 'the scroll reads the rest') eq(lv.items[40].IconAssetPath, "Texture2D'/G/r40'")
        r.tick()
        eq(#spy.icons, 40, 'once each')
    end,
    -- Measured in game (region 59 ms, 24 icon reads and RegenerateAllEntries in one tick): the icon reads stop at
    -- closet/pace.lua's budget and go on at the next tick; the entries are made again in a tick with no read, once
    -- the drawn rows have their icons.
    icon_reads_stop_at_the_budget = function()
        F.reset()
        local p = F.page({})
        local now, calls = 0, 0
        local Pace = require('closet.pace')
        local r = make(p, {clock = function() return now end,
            icon = function(row) calls = calls + 1; now = now + Pace.BUDGET / 4; return "Texture2D'/G/" .. row.id .. "'" end})
        local many = {}
        for i = 1, 40 do many[i] = {id = 'r' .. i, text = 'R' .. i, fit = 'f' .. i} end
        r.open('head', many)
        local reads, ticks, drawn = 0, 0, false
        repeat
            local c0, regen = calls, F.count('RegenerateAllEntries')
            r.tick()
            ticks = ticks + 1
            local n, d = calls - c0, F.count('RegenerateAllEntries') - regen
            ok(n <= 4, 'at most the budget of icons a tick: ' .. n)
            ok(not (n > 0 and d > 0), 'no tick reads icons and draws')
            if d > 0 then drawn = true; ok(reads >= 12, 'drawn once the first page has its icons: ' .. reads) end
            reads = reads + n
        until drawn or ticks > 30
        ok(drawn, 'drawn')
    end,
    -- Measured in game (region passes of 16 to 18 ms; the icon reads ran 3 to 4 ms, then one more read
    -- imported a preview picture for about 12 ms): a tick's reads after the first go on only while the tick is under
    -- RegionList.ICONS s from its start (its own reads before the icons count); icon_step reads one icon a call
    -- between ticks; the entries are made again at a tick once the drawn rows have theirs.
    a_tick_reads_icons_for_its_budget_and_a_frame_one = function()
        F.reset()
        require('closet.debug').on = false
        local p = F.page({})
        local now, calls = 0, 0
        local r, spy = make(p, {clock = function() return now end,
            room = function() now = now + 0.0015; return true end, -- The tick's reads before its icons: 1.5 ms.
            icon = function(row) calls = calls + 1; now = now + 0.0005; return "Texture2D'/G/" .. row.id .. "'" end})
        local many = {}
        for i = 1, 40 do many[i] = {id = 'r' .. i, text = 'R' .. i, fit = 'f' .. i} end
        r.open('head', many)
        eq(r.icon_step(), false, 'no icon before the first draw') eq(calls, 0)
        r.tick()
        eq(r.icon_step(), false, 'none while rows are put in (fill_step has the frame)')
        calls = 0
        while r.filling() do r.fill_step() end
        r.open('head', many) -- Again, every row in at once.
        while r.filling() do r.fill_step() end
        r.tick()
        eq(calls, 1, "the tick's reads took its budget: one icon")
        for i = 1, 4 do eq(r.icon_step(), true) eq(calls, 1 + i, 'one icon a step') end
        local regen = F.count('RegenerateAllEntries')
        while calls < 12 do r.icon_step() end
        r.tick()
        eq(F.count('RegenerateAllEntries'), regen + 1, 'the drawn rows have their icons: made again at the tick')
        while r.icon_step() do end
        eq(calls, 24, 'two pages of icons') eq(r.icon_step(), false, 'none left in the window')
        eq(calls, 24)
        local said = 0
        for _, m in ipairs(spy.logs) do if m:find('the frames between ticks one each', 1, true) then
            said = said + 1 end end
        eq(said, 1, 'one line a Lua load')
    end,
    -- Measured in game (the Custom sort's open of 238 rows took 31 ms): the open puts in RegionList.CHUNK rows;
    -- fill_step puts in a chunk a frame, the selection kept. Review of 45e465d3: the open's row further down is put in
    -- by the ticks, a chunk each and no draw, and selected once in; no other row is selected meanwhile.
    a_long_list_fills_a_chunk_a_frame = function()
        F.reset()
        local p = F.page({})
        local r, spy = make(p)
        local many = {}
        for i = 1, 100 do many[i] = {id = 'custom:c' .. i, text = 'C ' .. i, fit = 'c' .. i} end
        r.open('custom', many, nil, p.lv, 'custom:c70')
        local lv = p.overlay.children[2]
        eq(#lv.items, RegionList.CHUNK, 'one chunk at the open') eq(spy.made, RegionList.CHUNK)
        eq(lv.sel, nil, 'no row selected before the open row is in')
        local late = 0
        while #lv.items < 70 do
            local calls = #F.calls
            r.tick()
            late = late + 1
            local adds = 0
            for i = calls + 1, #F.calls do
                if F.calls[i] == 'AddItem' then adds = adds + 1 end
                ok(F.calls[i] ~= 'RegenerateAllEntries', 'no draw before the open row is in')
            end
            ok(adds <= RegionList.CHUNK, 'at most a chunk a tick')
            if #lv.items < 70 then eq(lv.sel, nil, 'still none selected') end
            ok(late < 20, 'the open row put in')
        end
        eq(lv.sel, lv.items[70], 'the open row selected') eq(lv.scrolled, lv.items[70])
        eq(r.filling(), true)
        while r.filling() do r.fill_step() end
        eq(#lv.items, 100, 'the rest a chunk a step') eq(r.filling(), false)
        eq(lv.sel, lv.items[70], 'the selection kept') eq(r.selected().id, 'custom:c70')
        r.open('custom', many, nil, p.lv, nil)
        lv = p.overlay.children[2]
        eq(#lv.items, RegionList.CHUNK, 'no open row: one chunk') eq(lv.sel, lv.items[1])
        -- Measured in game (region 22 ms, rows, icons and RegenerateAllEntries in one pass): each tick puts in at
        -- most a chunk or draws, never both; the first tick after the open draws.
        local ticks, both, most = 0, 0, 0
        repeat
            local calls = #F.calls
            r.tick()
            ticks = ticks + 1
            local adds, regen = 0, 0
            for i = calls + 1, #F.calls do
                if F.calls[i] == 'AddItem' then adds = adds + 1 end
                if F.calls[i] == 'RegenerateAllEntries' then regen = regen + 1 end
            end
            -- The icons are read in a tick of their own, the entries made again at the next.
            if ticks == 1 then eq(adds, 0, 'tick 1: the icons, no row') eq(regen, 0, 'tick 1: not drawn yet') end
            if ticks == 2 then eq(adds, 0, 'tick 2: the first draw, no row') eq(regen, 1, 'tick 2: drawn') end
            if adds > 0 and regen > 0 then both = both + 1 end
            most = math.max(most, adds)
        until not r.filling() or ticks > 50
        eq(both, 0, 'no tick puts rows in and draws') eq(most, RegionList.CHUNK, 'at most a chunk a tick')
        eq(#lv.items, 100)
        r.fill_step()
        eq(#lv.items, 100, 'done: no row twice')
        -- Rows a fill_step put in on the second page read their icons at a later tick.
        local iconed = 0
        for i = 1, 24 do if lv.items[i].IconAssetPath == "Texture2D'/G/custom:c" .. i .. "'" then iconed = iconed + 1 end end
        eq(iconed, 24, 'two pages of icons')    end,
    -- Review of 45e465d3: an open row further down that is left out (no row made) never keeps the list unselected or
    -- undrawn: once every row is in, the first tile is selected and the list draws.
    a_late_open_row_left_out_selects_the_first_tile = function()
        F.reset()
        local p = F.page({})
        local r = make(p)
        local many = {}
        for i = 1, 40 do many[i] = {id = 'custom:c' .. i, text = 'C ' .. i, fit = 'c' .. i} end
        local made, n = List.make_row, 0
        List.make_row = function(...) n = n + 1; if n == 30 then return nil end return made(...) end
        local fine, e = pcall(function()
            r.open('custom', many, nil, p.lv, 'custom:c30')
            local lv = p.overlay.children[2]
            for _ = 1, 10 do r.tick() end
            eq(#lv.items, 39, 'every other row in') eq(r.filling(), false)
            eq(lv.sel, lv.items[1], 'the first tile') ok(F.count('RegenerateAllEntries') > 0, 'drawn')
        end)
        List.make_row = made
        ok(fine, e)
    end,
})
