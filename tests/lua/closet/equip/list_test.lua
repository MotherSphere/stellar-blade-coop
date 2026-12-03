-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Our rows in SB's Nano Suit and Earring lists (closet/equip/list.lua) over fakes of the Equipment page
-- (tests/lua/closet/equip/fakes.lua): they go after SB's rows once, come back once after a rebuild, are never added
-- off a list or on the Hair Salon. A freed list is never read. Indices are the engine's (0-based).
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local List = require('closet.equip.list')
local CHUNK = List.CHUNK
List.CHUNK = math.huge -- Every fill in one step (a_fill_adds_chunk_rows_a_step checks the chunks).
local BUDGET = List.BUDGET
List.BUDGET = math.huge -- No clock cut (a_fill_step_ends_at_its_budget checks it).

local function sb(n, slot)
    local out = {}
    for i = 1, n do out[i] = F.row(i - 1, nil, slot) end
    return out
end
-- A list over page p; o.rows(kind, owned) gives our rows (default 10); spy.rows the calls.
local function make(p, o)
    o = o or {}
    local spy = {rows = {}, logs = {}}
    local l = List.new({master = function() return p.master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
        hiding = o.hiding, icon = o.icon, pass = o.pass, text = o.text, room = o.room,
        rows = o.rows or function(kind, owned)
            spy.rows[#spy.rows + 1] = {kind, owned}
            return F.rows(o.n or 10)
        end})
    return l, spy
end
local function ours(lv)
    local c = 0
    for _, x in ipairs(lv.items) do if x.DataIndex == -1 then c = c + 1 end end
    return c
end

return run('list', {
    -- Perf round 12 (run31: list 0.4 KB a pass idle on the top screen): the master's and SB's ListView's full names
    -- are checked at most once a second.
    full_names_are_checked_once_a_second = function()
        ok(List.NAMED >= 1, 'List.NAMED ' .. List.NAMED)
    end,
    -- Perf round 3 (run17: list 106 ms at the first Nano Suit open): a fill adds at most CHUNK rows a step, in order;
    -- the list reads intact meanwhile (no refill), a selection asked before its row is in lands when it comes, a mark
    -- set meanwhile reaches the later rows.
    -- Review of 94dc11b5: a step also ends once its rows took BUDGET s (at least one row a step).
    a_fill_step_ends_at_its_budget = function()
        local clock, t = List.clock, 0
        List.BUDGET = BUDGET
        List.clock = function() t = t + 0.0015; return t end -- Each read 1.5 ms later.
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(4), focused = 1, list = true})
            local lv = p.lv
            local l = make(p, {n = 10})
            eq(l.tick(), 'suit')
            local first = ours(lv)
            -- Perf round 5: the first step reads SB's aliases and lists our rows first (stages).
            eq(first < 10, true, 'the first step stopped at its budget')
            local steps = 1
            while l.filling() and steps < 20 do
                local before = ours(lv)
                l.fill_step()
                steps = steps + 1
                eq(ours(lv) - before <= 3, true, 'no step adds more than its budget holds')
            end
            eq(ours(lv), 10, 'all rows in')
        end)
        List.clock, List.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    -- Perf round 17 (run34: l_hover 9-12 ms at list opens): a fill step in the list's tick counts the tick's reads
    -- before it against its budget: a tick whose reads took the budget adds no row of ours; the frame steps add them.
    a_fill_step_in_a_tick_counts_the_reads_before_it = function()
        local clock, now = List.clock, 0
        List.BUDGET, List.tick_budget_said = BUDGET, nil
        List.clock = function() return now end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(4), focused = 1, list = true})
            local get = p.lv.GetListItems
            p.lv.GetListItems = function(...) now = now + BUDGET + 0.001; return get(...) end -- A slow items read.
            local l, spy = make(p, {n = 10})
            eq(l.tick(), 'suit')
            eq(ours(p.lv), 0, 'the reads took the budget: no row in this tick') eq(l.filling(), true)
            -- Review of ea93153b: a running fill stepped in a later tick counts that tick's reads too.
            l.tick()
            eq(ours(p.lv), 0, 'a later tick whose reads took the budget adds no row') eq(l.filling(), true)
            local steps = 0
            while l.filling() and steps < 20 do l.fill_step(); steps = steps + 1 end
            eq(ours(p.lv), 10, 'the frame steps add them')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('counts the list tick', 1, true) then said = said + 1 end end
            eq(said, 1)
        end)
        List.clock, List.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    a_fill_adds_chunk_rows_a_step = function()
        List.CHUNK = CHUNK
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(4), focused = 1, list = true})
            local lv = p.lv
            local n = CHUNK * 2 + 1
            local l, spy = make(p, {n = n})
            eq(l.tick(), 'suit')
            eq(ours(lv), CHUNK, 'the first step: CHUNK rows') eq(l.filling(), true)
            l.select_id('custom:c' .. n) -- The last row: not in yet.
            l.mark('Equiped', function(r) return r.id == 'custom:c' .. n end)
            local steps = 1
            while l.filling() and steps < 20 do
                local before = ours(lv)
                l.fill_step()
                steps = steps + 1
                eq(ours(lv) - before <= CHUNK, true, 'no step adds more than CHUNK rows')
            end
            eq(steps, math.ceil(n / CHUNK), 'all rows after ceil(N/CHUNK) steps')
            eq(ours(lv), n) eq(#spy.rows, 1, 'one rows call: no refill')
            for i = 1, n do eq(lv.items[4 + i].ItemName, 'Ours ' .. i, 'in order') end
            eq(lv.sel, lv.items[4 + n], 'the selection asked meanwhile')
            eq(lv.items[4 + n].Equiped, true, 'the mark set meanwhile')
            l.tick() eq(#spy.rows, 1, 'intact after the fill')
        end)
        List.CHUNK = math.huge
        if not good then error(why, 0) end
    end,
    -- Perf round: SB's items are read once a closet pass (o.pass), shared by the tick, hovered, native and worn_alias;
    -- a new pass over a changed list (here SB's sort) reads them again, a fill too. Perf round 13: a new pass over an
    -- unchanged list does not (an_idle_list_reads_its_items_once_an_again).
    items_read_once_a_pass = function()
        F.reset()
        local p = F.page({items = sb(6), focused = 1})
        local reads, at = 0, 1
        local get = p.lv.GetListItems
        p.lv.GetListItems = function(...) reads = reads + 1; return get(...) end
        local l = make(p, {pass = function() return at end})
        l.tick() -- the fill reads again after it changed the items
        local filled = reads
        at = 2
        reads = 0
        p.inven.SortIndex = 1
        l.tick() l.hovered() l.native() l.worn_alias()
        eq(reads, 1, 'one read in a pass')
        at = 3
        p.inven.SortIndex = 2
        l.native()
        eq(reads, 2, 'a new pass reads again')
        ok(filled >= 2, 'the fill read the new items: ' .. filled)
    end,
    -- B13 (sweep of a6b17da6): Bayonetta Glasses 02's description read <Item_FaceAccessory_Bayonetta_002_Content>. A
    -- description that is a whole wrapped key gets its string table text, else an empty line; never the key. The
    -- Arabic layout's twin Text_Desc_ar [V run35 log: WB_DetailSelect tree] is read by its name; an SB description is
    -- left alone. Perf round 18 (run35: 'list 29.0', 'l_detail 27.0'): the panel's tree is never walked for it.
    sbs_raw_description_keys_never_show = function()
        F.reset()
        local p = F.page({items = sb(3), focused = 1})
        local twin = F.text('Text_Desc_ar', '<Item_FaceAccessory_Bayonetta_002_Content>')
        p.detail.Text_Desc_ar = twin
        local root = F.panel('Overlay_Root')
        local walked = 0
        function root:GetChildrenCount() walked = walked + 1; return 0 end
        p.detail.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
        p.desc.t = '<Item_FaceAccessory_Bayonetta_002_Content>'
        local table_text = {Item_FaceAccessory_Bayonetta_001_Content = 'Glasses worn by a witch.'}
        local l, spy = make(p, {text = function(k) return table_text[k] end})
        p.lv.select(1)
        l.tick()
        eq(p.desc.t, '', 'no table text: an empty line') eq(twin.t, '', 'its Arabic twin too')
        ok(table.concat(spy.logs, ' | '):find('Item_FaceAccessory_Bayonetta_002_Content -> (an empty line)', 1, true),
            table.concat(spy.logs, ' | '))
        p.desc.t = '<Item_FaceAccessory_Bayonetta_001_Content>'
        l.tick()
        eq(p.desc.t, 'Glasses worn by a witch.', 'the table text')
        p.desc.t = 'A stock description.'
        l.tick()
        eq(p.desc.t, 'A stock description.', "SB's own text left alone")
        eq(walked, 0, "the panel's tree never walked")
    end,
    -- Perf round 17 (run34: the collector ran in l_names and l_detail at list opens, 39-79 ms passes): a walk of a
    -- drawn entry's tree makes no closure a widget (it made about 0.56 KB a widget here).
    a_names_walk_makes_little_garbage_a_widget = function()
        local Names = require('closet.equip.names')
        local said = {}
        Names.walk_said = nil
        local n = Names.new({log = function(m) said[#said + 1] = m end, text = function() return nil end})
        local root = F.panel('Root')
        for i = 1, 30 do
            local box = F.panel('Box' .. i)
            for j = 1, 4 do box.children[j] = F.text('T' .. j, 'Plain text ' .. j) end
            root.children[i] = box
        end
        local e = F.obj('Entry', {WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        local widgets = 1 + 30 * 5 + 1
        for _ = 1, 3 do n.tree(e) end
        collectgarbage('collect')
        collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 10 do n.tree(e) end
        local kb = (collectgarbage('count') - before) / 10 / widgets
        collectgarbage('restart')
        ok(kb < 0.35, ('%.3f KB a widget'):format(kb))
        eq(#said, 1, 'one line a Lua load')
    end,
    -- B13 regression (run34: Bayonetta Glasses 01's description read <Item_FaceAccessory_Bayonetta_001_Content>; no
    -- game log ever named that key): SB writes the description through FText::Format of its 'DescFullFormat' entry
    -- [V Ghidra 26123051: FUN_142633cc0, called by the panel filler FUN_141dc6b70 for Text_Desc (+0xb68)], so the key
    -- sits inside a longer text. Each wrapped Item_ key inside it gets its table text or nothing; the rest stays.
    a_description_key_inside_sbs_text_never_shows = function()
        F.reset()
        local p = F.page({items = sb(3), focused = 1})
        local table_text = {Item_FaceAccessory_Bayonetta_001_Content = 'Glasses worn by a witch.'}
        local l, spy = make(p, {text = function(k) return table_text[k] end})
        p.lv.select(1)
        p.desc.t = '<Desc><Item_FaceAccessory_Bayonetta_001_Content></>'
        l.tick()
        eq(p.desc.t, '<Desc>Glasses worn by a witch.</>', "the table text, SB's style kept")
        p.desc.t = '<Item_FaceAccessory_Bayonetta_002_Content>\r\n'
        l.tick()
        eq(p.desc.t, '\r\n', 'no table text: the key gone')
        p.desc.t = '<Desc>A stock description.</>'
        l.tick()
        eq(p.desc.t, '<Desc>A stock description.</>', "SB's own text left alone")
        eq(#(function()
            local out = {}
            for _, m in ipairs(spy.logs) do if m:find('inside SB', 1, true) then out[#out + 1] = m end end
            return out
        end)(), 1, 'one line a Lua load')
    end,
    -- Game logs 1 Dec 2026: SB's owned Bayonetta rows (DataIndex 44-47) and its detail title read the wrapped key
    -- <Item_BS_Bayonetta_01_Name>; no string table has it. The rows' ItemName and the title get the words.
    sbs_raw_name_keys_read_as_words = function()
        F.reset()
        local p = F.page({items = sb(3), focused = 1})
        p.lv.items[2].ItemName = '<Item_BS_Bayonetta_01_Name>'
        local ar = F.text('Text_ItemName_Ar', '<Item_BS_Bayonetta_01_Name>')
        p.detail.Text_ItemName_Ar = ar
        p.title.t = '<Item_BS_Bayonetta_01_Name>'
        local l, spy = make(p)
        p.lv.select(1)
        l.tick()
        eq(p.lv.items[2].ItemName, 'Bayonetta Suit 01', "SB's row") eq(p.lv.items[1].ItemName, 'Name 0', 'a name left alone')
        eq(F.count('RegenerateAllEntries'), 1, 'its entries drawn again')
        eq(p.title.t, 'Bayonetta Suit 01', 'the detail title') eq(ar.t, 'Bayonetta Suit 01', 'its Arabic layout too')
        eq(#spy.logs, 1) eq(spy.logs[1], 'closet names: Item_BS_Bayonetta_01_Name -> Bayonetta Suit 01')
        F.reset()
        l.tick()
        eq(F.count('RegenerateAllEntries'), 0, 'once') eq(F.count('SetText Text_ItemName'), 0, 'no write on words')
        eq(#spy.logs, 1, 'said once')
        -- Perf round: a pass over the same rows reads a slice of them in turn, so a key SB puts back on a kept row
        -- gets its words within a few passes; a rebuild of SB's rows (a new row object) reads them all again.
        -- Perf round 10: once every row was read, a slice comes once a List.QUIET s.
        local slice, clock, t = List.NAME_SLICE, List.clock, 1000
        List.NAME_SLICE = 1
        List.clock = function() return t end
        p.lv.items[2].ItemName = '<Item_BS_Bayonetta_01_Name>'
        for _ = 1, 3 do t = t + List.QUIET; l.tick() end
        List.NAME_SLICE, List.clock = slice, clock
        eq(p.lv.items[2].ItemName, 'Bayonetta Suit 01', 'a key put back on a kept row: words within 3 slices of 1')
        -- Perf round 9: a rebuild reads its new rows at once (a kept row in its turn, as above).
        local new = F.row(9)
        new.ItemName = '<Item_BS_Bayonetta_01_Name>'
        table.insert(p.lv.items, 3, new)
        l.tick()
        eq(new.ItemName, 'Bayonetta Suit 01', 'rows rebuilt: the new row read at once')
    end,
    -- Perf round 9 (run23: list 20-55 ms at an open and at SB's sort): SB's sort of the same rows reads no name; new
    -- rows are read NAME_NEW a pass, the rest in the slices that follow.
    sbs_sort_of_named_rows_reads_no_name = function()
        F.reset()
        local p = F.page({items = sb(100), focused = 1})
        local reads = 0
        for _, x in ipairs(p.lv.items) do
            local name = x.ItemName
            x.ItemName = nil
            setmetatable(x, {__index = function(_, k) if k == 'ItemName' then reads = reads + 1; return name end end,
                __newindex = function(t, k, v) if k == 'ItemName' then name = v else rawset(t, k, v) end end})
        end
        local l = make(p)
        l.tick()
        ok(reads <= List.NAME_NEW + 2, reads .. ' names read at the open (the rows, then the selected one)')
        for _ = 1, 6 do l.tick() end
        reads = 0
        local items = p.lv.items
        local n = #items
        for i = 1, n // 2 do items[i], items[n + 1 - i] = items[n + 1 - i], items[i] end -- SB's sort: the same rows.
        l.tick()
        ok(reads <= 1, reads .. " names read after SB's sort (100 before; one: the refill's template row, List.PROPS)")
    end,
    -- Schizo, 1 Dec 2026: the face accessory list still showed <Item_FaceAccessory_Bayonetta_001_Name>. A drawn entry
    -- that kept the key it drew gets the words on its own text block, once a set of drawn entries.
    a_drawn_entry_that_kept_a_key_reads_words = function()
        F.reset()
        local p = F.page({items = sb(2, 6), focused = 2})
        p.lv.items[1].ItemName = '<Item_FaceAccessory_Bayonetta_001_Name>'
        local label = F.text('Text_Name', '<Item_FaceAccessory_Bayonetta_001_Name>')
        local other = F.text('Text_Count', '1')
        function p.lv:GetDisplayedEntryWidgets()
            local root = F.panel('Overlay_Entry')
            root.children = {label, other}
            return {F.obj('Entry_1', {item = self.items[1], WidgetTree = F.obj('WidgetTree', {RootWidget = root}),
                IsHovered = function() return false end})}
        end
        local l, spy = make(p, {rows = function() return {} end})
        l.tick()
        eq(p.lv.items[1].ItemName, 'Bayonetta Glasses 01', "SB's row data")
        eq(label.t, 'Bayonetta Glasses 01', 'the drawn entry') eq(other.t, '1', 'no key: left alone')
        local keys = 0 -- The walk's own line is said once a Lua load, by whichever test walks first.
        for _, m in ipairs(spy.logs) do if m:find('closet names: Item_', 1, true) then keys = keys + 1 end end
        eq(keys, 1, 'said once a key')
        F.reset()
        l.tick()
        eq(F.count('SetText Text_Name'), 0, 'no second write')
    end,
    -- A list of no closet kind (an Exospine list): SB's detail title still gets words for a raw key.
    a_list_of_no_kind_names_its_detail_title = function()
        F.reset()
        local p = F.page({items = sb(2, 3), focused = 6})
        p.title.t = '<Item_Adam_Cloth_01_Name>'
        local l = make(p)
        eq(l.tick(), nil)
        eq(p.title.t, 'Adam Cloth 01')
    end,
    appends_rows_after_sbs = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        eq(l.tick(), 'suit')
        eq(#p.lv.items, 58) eq(l.native(), 48)
        for i = 49, 58 do eq(p.lv.items[i].DataIndex, -1, 'ours after SB\'s') eq(p.lv.items[i].ItemAlias, 'None') end
        eq(p.lv.items[49].ItemName, 'Ours 1')
    end,
    -- Fix round 3's root cause 1 was unproven: a visible list that reads no kind says once what it read.
    a_visible_list_with_no_kind_logs_once = function()
        F.reset()
        local p = F.page({items = sb(4, 3), focused = 2})
        local l, spy = make(p)
        eq(l.tick(), nil) eq(l.tick(), nil)
        same(spy.logs, {'equip: list shows but no kind: SlotType 3 of the first of 4 SB rows, focused LookButton none'})
        eq(ours(p.lv), 0, 'no rows of ours')
    end,
    -- Game log after 9db1edbe: a region page shows SB's list frame (SelfHitTestInvisible) over the grid, SB refills
    -- its ListView with the focused slot's rows (Exospine, SlotType 3). The frame our page showed is no SB list.
    a_list_frame_our_page_showed_is_not_sbs_list = function()
        F.reset()
        local p = F.page({items = sb(16, 3), list = false})
        local hiding = false
        local l, spy = make(p, {hiding = function() return hiding end})
        eq(l.tick(), nil)
        hiding, p.inven.vis = true, 4
        eq(l.tick(), nil) eq(l.tick(), nil)
        same(spy.logs, {}, 'no list read under our page') eq(#spy.rows, 0) eq(ours(p.lv), 0)
    end,
    a_rebuild_adds_our_rows_once = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.items = sb(48)
        l.tick() eq(#p.lv.items, 58)
        F.reset()
        l.tick() l.tick() eq(#p.lv.items, 58, 'no duplicate') eq(ours(p.lv), 10)
        same(F.calls, {}, 'nothing removed or added again')
    end,
    a_sort_that_moves_our_rows_puts_them_after_sbs_again = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        local mine = table.remove(p.lv.items, 49)
        table.insert(p.lv.items, 1, mine)
        l.tick()
        eq(#p.lv.items, 58)
        for i = 1, 48 do ok(p.lv.items[i].DataIndex ~= -1, 'SB\'s first') end
    end,
    a_freed_list_is_not_touched = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        F.free(p.lv)
        F.reset()
        eq(l.tick(), nil) eq(F.touched, 0, 'no read of a freed list') same(F.calls, {})
        eq(l.native(), 0) eq((l.hovered()), nil) eq(l.worn_alias(), nil) eq(F.touched, 0)
    end,
    hovered_reads_our_row = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.select(49)
        local row, at = l.hovered()
        eq(row.id, 'custom:c2', 'our row 2') eq(at, 49)
        p.lv.select(2)
        row, at = l.hovered()
        eq(row, nil) eq(at, 2)
    end,
    -- The page's hold reads the selection alone every frame: the mouse's hovered entry does not count, a freed list is
    -- not read.
    selected_reads_the_selection_only = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.select(49)
        eq(l.selected().id, 'custom:c2', 'our row 2')
        p.lv.select(3) p.lv.hover(50)
        eq(l.selected(), nil, 'the mouse on our row, the selection on SB\'s')
        F.free(p.lv)
        F.reset()
        eq(l.selected(), nil) eq(F.touched, 0, 'no read of a freed list')
    end,
    -- HOVER: the mouse moves only the hovered entry, keys and pad the selection: the last one that moved counts.
    hovered_follows_the_mouse_then_the_pad = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.select(3)
        eq((l.hovered()), nil)
        p.lv.hover(50)
        eq(l.hovered().id, 'custom:c3', 'the mouse on our row 3')
        p.lv.select(48)
        eq(l.hovered().id, 'custom:c1', 'the pad moved last')
        p.lv.hover(nil)
        eq(l.hovered().id, 'custom:c1')
    end,
    -- B40 (run34: a click with the pointer jumped onto a row wore the selected one): a click's row is the entry the
    -- pointer hovers now; the selection never stands in for it.
    under_reads_the_row_under_the_pointer_only = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.select(49)
        local r, i = l.under()
        eq(r, nil, 'no hover: no row, the selection not used') eq(i, -1)
        p.lv.hover(50)
        r, i = l.under()
        eq(r.id, 'custom:c3', 'our row under the pointer') eq(i, 50)
        p.lv.hover(3)
        r, i = l.under()
        eq(r, nil, "SB's row") eq(i, 3)
    end,
    -- After a refill (the filter, a favourite) the page puts the selection back on the row with the same id.
    select_id_selects_our_row_after_a_refill = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        l.refresh()
        l.tick()
        l.select_id('custom:c3')
        eq(p.lv.sel, p.lv.items[51]) eq(l.hovered().id, 'custom:c3')
        l.select_id('custom:none')
        eq(p.lv.sel, p.lv.items[51], 'no such row: the selection stays')
        F.free(p.lv)
        F.reset()
        l.select_id('custom:c1')
        eq(F.touched, 0) same(F.calls, {})
    end,
    -- B29 (game check of 43ebf5e7: after Take picture on Lily's Cindy row the highlight went to SB's row 1): a
    -- picture's new icon goes on our rows of its fit in place: no row removed or added, the selection kept, the drawn
    -- entries made again.
    reicon_keeps_the_selection = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local path = "Texture2D'/Old.Old'"
        local l, spy = make(p, {rows = function()
            local r = F.rows(3)
            for _, x in ipairs(r) do x.fit = x.id == 'custom:c2' and 'cindy' or 'other' end
            return r
        end, icon = function() return path end})
        l.tick()
        l.select_id('custom:c2')
        local sel, items = p.lv.sel, #p.lv.items
        F.reset()
        path = "Texture2D'/New.New'"
        eq(l.reicon('cindy'), 1, 'one row of the fit')
        eq(p.lv.sel, sel, 'the selection stays') eq(#p.lv.items, items)
        eq(F.count('RemoveItem'), 0, 'no refill') eq(F.count('AddItem'), 0)
        eq(sel.IconAssetPath, path, 'its new icon') eq(p.lv.items[49].IconAssetPath, "Texture2D'/Old.Old'", 'others kept')
        eq(F.count('RegenerateAllEntries'), 1, 'drawn again')
        ok(spy.logs[#spy.logs]:find('cindy icon read again on 1 row', 1, true), spy.logs[#spy.logs])
    end,
    -- B39 (run34: after Take picture the Drone's Bayonetta Weapons row, the Earrings Custom row and Lily's Cindy row kept
    -- the old dark icon 12 s and more; 'icon read again on 1 row(s)' each time): with the new picture's texture, every
    -- Image of the drawn entry that drew the old icon takes it at once (the selected style's too, in a user widget
    -- inside the entry); other Images stay; no regen. A drawn entry with no such Image is made again as before.
    reicon_puts_the_new_picture_on_the_drawn_entry = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local path = "Texture2D'/Old.Old'"
        local l, spy = make(p, {rows = function()
            local r = F.rows(3)
            for _, x in ipairs(r) do x.fit = x.id == 'custom:c2' and 'cindy' or 'other' end
            return r
        end, icon = function() return path end})
        l.tick()
        l.select_id('custom:c2')
        local sel = p.lv.sel
        p.lv:GetDisplayedEntryWidgets()
        local entry = p.lv.entry_of[sel]
        local old, bg = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /Old.Old' end}), F.obj('BG')
        local function image(name, res)
            local i = F.panel(name)
            i.Brush = {ResourceObject = res}
            function i:SetBrushFromTexture(t, match) F.call('SetBrushFromTexture ' .. name); self.tex, self.match = t, match end
            return i
        end
        local icon, chosen, back = image('Image_Icon', old), image('Image_Selected', old), image('Image_BG', bg)
        local inner = F.obj('WB_Selected', {WidgetTree = F.obj('WidgetTree', {RootWidget = F.panel('Overlay_Sel')})})
        inner.WidgetTree.RootWidget:AddChild(chosen)
        local root = F.panel('Overlay')
        root:AddChild(back) root:AddChild(icon) root:AddChild(inner)
        entry.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
        F.reset()
        path = "Texture2D'/New.New'"
        local tex = F.obj('Texture2D_New')
        eq(l.reicon('cindy', tex), 1, 'one row of the fit')
        eq(sel.IconAssetPath, path, 'its new icon for the next draw')
        ok(icon.tex == tex and chosen.tex == tex, 'both Images that drew the old icon take the new picture')
        eq(icon.match, false, 'their size kept') eq(back.tex, nil, 'another Image left alone')
        eq(F.count('RegenerateAllEntries'), 0, 'no regen') eq(p.lv.sel, sel, 'the selection stays')
        ok(spy.logs[#spy.logs]:find('1 drawn entry(ies), 2 Image(s) given the new picture, 0 with none (B39)', 1, true),
            spy.logs[#spy.logs])
        -- The next picture: the entry's Images hold tex, not the path now read: none found, the entries made again.
        icon.Brush.ResourceObject, chosen.Brush.ResourceObject = bg, bg
        path = "Texture2D'/Newer.Newer'"
        eq(l.reicon('cindy', F.obj('Texture2D_Newer')), 1)
        eq(F.count('RegenerateAllEntries'), 1, 'made again when no Image drew the old icon')
        ok(spy.logs[#spy.logs]:find('0 Image(s) given the new picture, 1 with none (B39): entries made again', 1, true),
            spy.logs[#spy.logs])
    end,
    -- Perf round 12 (run31: l_split 0.6-0.7 KB a pass on an idle open list): a read over the same objects at the same
    -- places keeps the last split's tables (13.4 KB a read over these fakes before, 6.1 after); SB's equip (a flag on
    -- the same row) is still read; another order splits again.
    an_unchanged_list_keeps_its_split = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(48), focused = 1})
            local master = F.engine(p.master)
            local l = List.new({master = function() return master end, log = function() end,
                pass = function() return pass end, rows = function() return F.rows(10) end})
            for _ = 1, 60 do pass = pass + 1; t = t + 0.1; l.tick() end
            local n = 20
            collectgarbage('collect') collectgarbage('stop')
            local before = collectgarbage('count')
            for _ = 1, n do pass = pass + 1; t = t + 0.1; l.tick() end
            local kb = (collectgarbage('count') - before) / n
            collectgarbage('restart')
            ok(kb < 9, ('%.3f KB a read'):format(kb))
            for _, x in ipairs(p.lv.items) do x.Equiped = false end
            p.lv.items[7].Equiped = true
            pass = pass + 1; t = t + 0.1
            local _, i = l.worn_alias()
            eq(i, 6, "SB's equip on the same rows read")
            p.lv.items[1], p.lv.items[2] = p.lv.items[2], p.lv.items[1]
            pass = pass + 1
            eq(l.native(), 48)
            p.lv.items[7].Equiped, p.lv.items[1].Equiped = false, true
            pass = pass + 1
            _, i = l.worn_alias()
            eq(i, 0, 'another order: split again')
        end)
        List.clock = clock
        collectgarbage('restart')
        if not good then error(why, 0) end
    end,
    -- Perf round 13 (run32: l_split 15-29 KB a pass on the 237 rows of an idle Nano Suit list, 1.8 on the Earrings
    -- list): GetListItems runs once a List.AGAIN s while SB's row count, its SortIndex and the engine index of SB's
    -- first row and of our first row stay. SB's rebuild that keeps the count (a blank row in place of ours), a sort
    -- and a count change are each read at the next list read.
    an_idle_list_reads_its_items_once_an_again = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.rest_said = nil -- Said once a Lua load: another check may have said it.
            local p = F.page({items = sb(48), focused = 1})
            local master = F.engine(p.master)
            local spy = {logs = {}}
            local l = List.new({master = function() return master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end, rows = function() return F.rows(2) end})
            -- Review of round 13: still reads (the page's: no input, the pointer still) rest; one after input does not.
            local still = true
            local function read(n) for _ = 1, n do pass = pass + 1; t = t + 0.1; l.tick(still); l.worn_alias() end end
            read(5)
            eq(ours(p.lv), 2)
            local get, calls = p.lv.GetListItems, 0
            p.lv.GetListItems = function(...) calls = calls + 1; return get(...) end
            read(100) -- 10 s idle.
            ok(calls <= math.ceil(10 / List.AGAIN) + 1, calls .. ' item reads in 10 s idle')
            calls, still = 0, false
            read(3)
            eq(calls, 3, 'a read after input reads the items')
            still = true
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('(perf round 13)', 1, true) then said = said + 1 end end
            eq(said, 1, 'said once')
            -- SB rebuilt its list: a blank row where ours was, the count kept.
            p.lv.items[49] = F.blank()
            read(1)
            eq(ours(p.lv), 2, 'ours put in again at the next read')
            -- SB's sort: its SortIndex moved, the rows swapped.
            calls = 0
            p.inven.SortIndex = 1
            read(1)
            eq(calls, 1, 'a sort reads the items')
            -- SB dropped a row: another count.
            calls = 0
            table.remove(p.lv.items, 3)
            read(1)
            ok(calls >= 1, 'a new count reads the items')
            -- SB's first row swapped with its second, nothing else changed.
            read(3)
            calls = 0
            p.lv.items[1], p.lv.items[2] = p.lv.items[2], p.lv.items[1]
            read(1)
            eq(calls, 1, "SB's first row moved: read")
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Perf round 16 (run34: l_split 0.4 KB a pass on the idle Nano Suit Custom list): under a closet page (hiding) SB's
    -- hidden list rests on reads after input too, over engine-like objects l_split makes a tenth of a full read's
    -- garbage; a sort under it is still read, its cause said once a Lua load.
    a_hidden_list_rests_on_reads_after_input = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local hid_said, rest_said = List.hid_said, List.hid_rest_said
        local good, why = pcall(function()
            F.reset()
            List.hid_said, List.hid_rest_said = nil, nil -- Said once a Lua load: another check may have said them.
            local p = F.page({items = sb(200), focused = 1})
            local master = F.engine(p.master)
            local spy = {logs = {}}
            local hide = false
            local laps, last = {}, 0
            local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
            local l = List.new({master = function() return master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end, rows = function() return F.rows(30) end,
                hiding = function() return hide end, lap = lap})
            local function read(n) for _ = 1, n do pass = pass + 1; t = t + 0.1; last = collectgarbage('count'); l.tick(false) end end
            read(5)
            eq(ours(p.lv), 30)
            local get, calls = p.lv.GetListItems, 0
            p.lv.GetListItems = function(...) calls = calls + 1; return get(...) end
            collectgarbage('collect') collectgarbage('stop')
            laps.l_split = 0
            read(10)
            local full = laps.l_split / 10
            eq(calls, 10, 'off a closet page a read after input reads the items')
            hide = true
            calls, laps.l_split = 0, 0
            -- Perf round 18 (run35: l_split 0.4 KB a pass on the idle Custom list): the first rows' places are read
            -- once a List.QUIET s under a closet page, not each pass.
            local index, places = p.lv.GetIndexForItem, 0
            p.lv.GetIndexForItem = function(...) places = places + 1; return index(...) end
            read(100) -- 10 s under a closet page, no still read.
            p.lv.GetIndexForItem = index
            local rested = laps.l_split / 100
            collectgarbage('restart')
            ok(calls <= math.ceil(10 / List.AGAIN) + 1, calls .. ' item reads in 10 s under a closet page')
            ok(places <= 2 * (math.ceil(10 / List.QUIET) + 1), places .. ' place reads in 10 s under a closet page')
            ok(rested < full / 10, ('l_split %.3f KB a read, %.3f with each read'):format(rested, full))
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('rests on reads after input too (perf round 16)', 1, true) then said = said + 1 end end
            eq(said, 1, 'said once')
            calls = 0
            p.inven.SortIndex = 1
            read(1)
            eq(calls, 1, 'a sort under it is read')
            ok(table.concat(spy.logs, ' | '):find("equip: SB's hidden list under a closet page read again: its SortIndex 1, "
                .. 'was nil (perf round 16)', 1, true), table.concat(spy.logs, ' | '))
        end)
        collectgarbage('restart')
        List.clock, List.hid_said, List.hid_rest_said = clock, hid_said, rest_said
        if not good then error(why, 0) end
    end,
    -- Perf round 13 (run32: list 0.3 KB a pass idle on the top screen): off a list, a still read (the page's: no
    -- input) asks no LookButton for the focus; a read with input does.
    a_still_read_off_a_list_asks_no_look_button = function()
        F.reset()
        local p = F.page({items = sb(4), list = false, focused = 2})
        p.main.HasFocusedDescendants = function() return true end -- A tile of ours holds the focus.
        local l = make(p)
        l.tick()
        local asks = 0
        for _, bt in ipairs(p.buttons) do
            local has = bt.HasKeyboardFocus
            bt.HasKeyboardFocus = function(...) asks = asks + 1; return has(...) end
        end
        for _ = 1, 20 do l.tick(true) end
        eq(asks, 0, 'no LookButton asked on still reads')
        l.tick(false)
        ok(asks >= 1, 'asked on a read with input')
    end,
    -- Perf round 13 (run32: l_names 2.8 KB a pass on the Earrings Custom page): under a closet page (SB's list hidden)
    -- the list read reads no drawn entry; the first read after the page closed reads them again.
    a_hidden_list_reads_no_drawn_entry = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local hide = false
        local l = make(p, {hiding = function() return hide end})
        l.tick()
        local shown, calls = p.lv.GetDisplayedEntryWidgets, 0
        p.lv.GetDisplayedEntryWidgets = function(...) calls = calls + 1; return shown(...) end
        hide = true
        for _ = 1, 20 do l.tick() end
        eq(calls, 0, 'no drawn entry read under a closet page')
        hide = false
        l.tick()
        ok(calls >= 1, 'read again once the page closed')
    end,
    -- Perf round 11 (run31: l_detail 8-9 KB a pass idle on our row): our row's panel is written at each read for
    -- List.QUIET s after the row changed, then once a List.QUIET s; SB's text written over ours comes back as ours by
    -- then; another row writes at once.
    our_rows_detail_rests_between_writes = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(48), focused = 1})
            local l, spy = make(p, {rows = function()
                return {{id = 'custom:c1', text = 'Ours 1'}, {id = 'custom:c2', text = 'Ours 2'}}
            end})
            l.tick()
            local detail, writes = List.detail, 0
            List.detail = function(...) writes = writes + 1; return detail(...) end
            p.lv.select(49)
            for _ = 1, 30 do t = t + 0.1; l.tick() end -- 3 s on our row.
            List.detail = detail
            ok(writes <= math.ceil(List.QUIET / 0.1) + math.ceil(3 / List.QUIET) + 1, writes .. ' writes in 3 s')
            eq(p.title.t, 'Ours 2')
            p.title.t = 'Name 2' -- SB's refill wrote its text over ours.
            for _ = 1, math.ceil(List.QUIET / 0.1) + 1 do t = t + 0.1; l.tick() end
            eq(p.title.t, 'Ours 2', 'ours again within List.QUIET s')
            p.lv.select(48) t = t + 0.1; l.tick()
            eq(p.title.t, 'Ours 1', 'another row: written at once')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('detail panel rests between writes', 1, true) then said = said + 1 end end
            eq(said, 1)
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- SB's detail panel is blank on our rows [V P4 log DETAIL]: our row's name and its pack go into it; SB's texts
    -- come back on an SB row unless SB wrote its own first; a panel SB hid is shown and its visibility put back off
    -- the list.
    our_row_shows_its_name_in_sbs_detail = function()
        F.reset()
        local Fits = require('closet.fits')
        Fits.PACKS = {c2 = {Outfit = 'C2', Pack = 'Pack Two', Slot = 'FullOutfit', Pieces = {}}}
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p, {rows = function()
            return {{id = 'custom:c1', text = 'Ours 1'}, {id = 'custom:c2', text = 'Ours 2', fit = 'c2'}}
        end})
        l.tick()
        p.detail.vis = 2 -- SB hid it on a row it does not know.
        p.lv.select(49)
        l.tick()
        eq(p.title.t, 'Ours 2') eq(p.desc.t, 'Pack Two') eq(p.detail.vis, 4, 'shown')
        p.lv.select(48) l.tick()
        eq(p.title.t, 'Ours 1') eq(p.desc.t, '', 'no pack: no stale text')
        p.title.t = 'Name 2' -- SB's own row wrote its text first.
        p.lv.select(2) l.tick()
        eq(p.title.t, 'Name 2', "SB's new text kept") eq(p.desc.t, 'SB desc', "SB's text back")
        eq(p.detail.vis, 4, 'SB sets the visibility of its own row')
        p.detail.vis = 2
        p.lv.select(49) l.tick() eq(p.title.t, 'Ours 2') eq(p.detail.vis, 4)
        p.inven.vis = 1
        l.tick() eq(p.detail.vis, 2, 'its visibility back off the list') eq(p.title.t, 'Name 2')
        Fits.PACKS = nil
    end,
    -- B5 (game check of 30fbada4): after an empty SB slot SB's panel showed 'No equipped Earrings.' over our rows: its
    -- message box shown, its item box (our texts) Collapsed. Round 2: on SB's real item List.learn reads which of
    -- Overlay_Root's children SB does not draw (its message). On our row our texts' boxes are shown and only that
    -- message is Hidden: SB's background and badge are untouched. All given back off our row. Overlay_Root's children
    -- dumped once a page kind. Nothing learned: nothing Hidden, one line says so. Without Overlay_Root nothing changes.
    sbs_empty_slot_message_gives_way_to_our_texts = function()
        F.reset()
        List.SB_ITEM, List.DUMPED = {}, {}
        require('closet.debug').on = true -- coop closet debug: Overlay_Root's children dumped.
        local p = F.page({items = sb(48), focused = 1})
        local root, contents, vb = F.panel('Overlay_Root'), F.panel('SizeBox_Contents'), F.panel('VerticalBox_235')
        local badge, empty = F.widget('Badge_Equip', 1), F.widget('SizeBox_EmptyMessage', 1)
        local bg = F.widget('Image_BG', 4)
        root.children = {bg, badge, contents, empty}
        contents.children, contents.parent, badge.parent, empty.parent, bg.parent = {vb}, root, root, root, root
        vb.children, vb.parent = {p.title, p.desc}, contents
        for _, t in ipairs({p.title, p.desc}) do
            t.parent, t.vis = vb, 0
            function t:GetParent() return self.parent end
            function t:IsVisible() return self.vis ~= 1 and self.vis ~= 2 end
            function t:GetVisibility() return self.vis end
            function t:SetVisibility(v) self.vis = v end
        end
        p.detail.Overlay_Root = root
        local l, spy = make(p, {rows = function() return {{id = 'custom:c1', text = 'Ours 1'}} end})
        -- SB's empty slot before any real item of SB: nothing known, nothing Hidden.
        contents.vis, empty.vis = 1, 4
        l.tick()
        p.lv.select(48) l.tick()
        eq(contents.vis, 4, 'our texts drawn') eq(empty.vis, 4, 'not known: kept') eq(bg.vis, 4)
        p.lv.select(2) l.tick()
        eq(contents.vis, 1, "SB's own visibility back")
        -- SB's real item: its item box drawn, its message not.
        contents.vis, empty.vis = 0, 1
        l.tick()
        contents.vis, empty.vis = 1, 4 -- SB's empty slot.
        p.lv.select(48) l.tick()
        eq(p.title.t, 'Ours 1')
        eq(contents.vis, 4, 'our texts drawn') eq(vb.vis, 0, 'a shown box kept as it was')
        eq(empty.vis, 2, "SB's empty-slot message hidden") eq(badge.vis, 1, 'its badge untouched')
        eq(bg.vis, 4, "SB's background untouched")
        eq(List.empty_off(p.detail, {hide = function() return 0 end, show = function() return 0 end,
            ours = function() return false end}, {p.title}), 0, 'nothing to switch: 0')
        p.lv.select(2) l.tick()
        eq(contents.vis, 1, "SB's own visibility back") eq(empty.vis, 4) eq(badge.vis, 1)
        local function said(m) local c = 0 for _, x in ipairs(spy.logs) do if x == m then c = c + 1 end end return c end
        eq(said("equip detail: custom: Overlay_Root's children (name class visibility): Image_BG ? 4, Badge_Equip ? 1, "
            .. "SizeBox_Contents ? 1 (ours), SizeBox_EmptyMessage ? 4"), 1, 'one dump a kind')
        eq(said("equip detail: custom: SB's empty-slot message not known (no real item of SB seen yet): nothing Hidden"), 1)
        eq(said("equip detail: custom: SB's empty-slot message Hidden: SizeBox_EmptyMessage"), 1)
        p.detail.Overlay_Root = nil
        p.lv.select(48) l.tick()
        eq(contents.vis, 1, 'no Overlay_Root: nothing shown') eq(empty.vis, 4, 'nothing hidden')
    end,
    -- Perf round 12 (run31: l_detail up to 59 ms at a list open's first write): Overlay_Root's children and our
    -- blocks' boxes are walked once a List.AGAIN s per root and blocks; the visibilities are still read each write.
    overlay_root_is_walked_once_an_again = function()
        local clock, now = List.clock, 0
        List.clock = function() return now end
        local good, why = pcall(function()
            F.reset()
            List.SB_ITEM, List.DUMPED, List.tree_said = {}, {}, nil
            local p = F.page({items = sb(4), focused = 1})
            local root, contents = F.panel('Overlay_Root'), F.panel('SizeBox_Contents')
            local empty = F.widget('SizeBox_EmptyMessage', 4)
            root.children, contents.parent, empty.parent = {contents, empty}, root, root
            contents.children = {p.title, p.desc}
            local ups, counts = 0, 0
            for _, t in ipairs({p.title, p.desc}) do
                t.parent, t.vis = contents, 0
                function t:GetParent() ups = ups + 1; return self.parent end
                function t:IsVisible() return self.vis ~= 1 and self.vis ~= 2 end
                function t:GetVisibility() return self.vis end
                function t:SetVisibility(v) self.vis = v end
            end
            local cc = root.GetChildrenCount
            root.GetChildrenCount = function(...) counts = counts + 1; return cc(...) end
            p.detail.Overlay_Root = root
            local said = {}
            local det = {hide = function() return 0 end, show = function() return 0 end, ours = function() return false end}
            List.empty_off(p.detail, det, {p.title, p.desc}, 'custom', function(m) said[#said + 1] = m end)
            ok(ups > 0 and counts == 1, ups .. ' parent reads, ' .. counts .. ' child counts at the first write')
            ups, counts = 0, 0
            contents.vis = 1 -- SB collapsed our box: read again at the next write.
            local switched = 0
            det.show = function(ws) for _, w in ipairs(ws) do if not w:IsVisible() then switched = switched + 1 end end return 0 end
            now = now + List.AGAIN / 2
            List.empty_off(p.detail, det, {p.title, p.desc}, 'custom', function(m) said[#said + 1] = m end)
            eq(ups, 0, 'no parent read inside List.AGAIN s') eq(counts, 0, 'no child read')
            eq(switched, 1, 'the visibility read live')
            ok(table.concat(said, ' | '):find('Overlay_Root walked once a List.AGAIN s', 1, true), table.concat(said, ' | '))
            now = now + List.AGAIN
            List.empty_off(p.detail, det, {p.title, p.desc}, 'custom', nil)
            ok(ups > 0 and counts == 1, 'walked again after List.AGAIN s')
            ups, counts = 0, 0
            List.empty_off(p.detail, det, {p.title}, 'custom', nil)
            ok(ups > 0, 'other blocks: walked')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Perf round 4 (run18: equip/frame 31-38 ms once a window idle on the grid): a learned panel is not read again
    -- while it and its Overlay_Root stay, until List.AGAIN s; another panel is learned at once.
    a_learned_panel_is_not_read_again = function()
        local clock, now = List.clock, 0
        List.clock = function() return now end
        local learn_now, runs = List.learn_now, 0
        List.learn_now = function() runs = runs + 1; return true end
        local d1, d2 = {Overlay_Root = {}}, {Overlay_Root = {}}
        local good, why = pcall(function()
            List.learn(d1)
            for _ = 1, 590 do now = now + 1 / 60; List.learn(d1) end -- 9.8 s of frames
            eq(runs, 2, 'learned once, again after List.AGAIN s only')
            List.learn(d2)
            eq(runs, 3, 'another panel: at once')
        end)
        List.clock, List.learn_now = clock, learn_now
        ok(good, why)
    end,
    -- In game SB's stats and skill lines of its last row stayed under our row's name: hidden on ours, back on SB's
    -- rows unless SB set them itself, back off the list.
    sbs_other_detail_lines_hide_on_our_row = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local lines = {}
        for i, name in ipairs(List.SB_LINES) do
            lines[i] = F.widget(name, i == 3 and 1 or 4) -- WB_EnhanceLevel Collapsed by SB, the others shown.
            p.detail[name] = lines[i]
        end
        -- B37 stars (run35's dump): SB's stars Overlays hide with the other lines (closet/equip/layout.lua finds them).
        local grade, grade_ar = F.widget('OR_Grade', 4), F.widget('OR_Grade_Ar', 4)
        p.detail.OR_Grade, p.detail.OR_Grade_Ar = grade, grade_ar
        local l = make(p, {rows = function() return {{id = 'custom:c1', text = 'Ours 1'}} end})
        l.tick()
        p.lv.select(48) l.tick()
        for i, w in ipairs(lines) do eq(w.vis, 2, List.SB_LINES[i] .. ' hidden on our row') end
        eq(grade.vis, 2, "SB's stars hidden on our row") eq(grade_ar.vis, 2, "SB's Arabic stars hidden on our row")
        p.lv.select(2) l.tick()
        eq(lines[1].vis, 4, 'back on an SB row') eq(lines[3].vis, 1, 'Collapsed as SB had it')
        eq(grade.vis, 4, "SB's stars back on an SB row")
        p.lv.select(48) l.tick()
        lines[2].vis = 1 -- SB's next row collapsed it itself.
        p.lv.select(3) l.tick()
        eq(lines[2].vis, 1, "SB's own visibility kept") eq(lines[1].vis, 4)
        p.lv.select(48) l.tick()
        p.inven.vis = 1
        l.tick() eq(lines[1].vis, 4, 'back off the list')
    end,
    off_a_list_does_nothing = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1, list = false})
        local l, spy = make(p)
        eq(l.tick(), nil) eq(F.count('AddItem'), 0) eq(#spy.rows, 0)
    end,
    refresh_swaps_the_rows = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local n = 10
        local l = make(p, {rows = function() return F.rows(n, n == 10 and 'a:' or 'b:') end})
        l.tick()
        n = 3
        l.tick() eq(#p.lv.items, 58, 'no change without refresh')
        l.refresh()
        l.tick()
        eq(#p.lv.items, 51) eq(F.count('RemoveItem'), 10) eq(p.lv.items[49].ItemName, 'Ours 1')
        p.lv.select(48) eq(l.hovered().id, 'b:1')
    end,
    -- Perf round 5 (run18: list 120-155 ms on a sort step): a refresh runs in stages under List.BUDGET a frame (SB's
    -- aliases, our rows listed, our old rows out, the new ones in); the old rows go out a budget a frame, and the end is
    -- the same list as a refresh in one frame.
    a_refresh_spreads_over_frames = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        List.BUDGET, List.CHUNK = BUDGET, CHUNK
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(20), focused = 1})
            local n = 30
            local l = make(p, {rows = function() return F.rows(n, n == 30 and 'a:' or 'b:') end})
            local lv = p.lv
            local add, remove, writes = lv.AddItem, lv.RemoveItem, 0
            lv.AddItem = function(...) t = t + 0.001; writes = writes + 1; return add(...) end
            lv.RemoveItem = function(...) t = t + 0.001; writes = writes + 1; return remove(...) end
            l.tick()
            while l.filling() do l.fill_step() end
            eq(ours(lv), 30, 'the first fill in')
            n = 25
            l.refresh()
            writes = 0
            l.tick()
            ok(ours(lv) >= 25, 'the old rows go out a budget a frame: ' .. ours(lv))
            local most, steps = writes, 0
            while l.filling() and steps < 100 do
                writes = 0
                l.fill_step()
                steps = steps + 1
                most = math.max(most, writes)
            end
            eq(ours(lv), 25, 'the new rows in')
            ok(most <= 5, 'at most a budget of writes a frame: ' .. most)
            eq(lv.items[21].ItemName, 'Ours 1') eq(lv.items[45].ItemName, 'Ours 25')
            p.lv.select(20) eq(l.hovered().id, 'b:1')
        end)
        List.clock, List.BUDGET, List.CHUNK = clock, math.huge, math.huge
        if not good then error(why, 0) end
    end,
    -- Review of 3ccb8ce8 (finding d): a sort step's refill, with SB's alias reads, o.rows, each RemoveItem and AddItem
    -- costing clock time, does no more in one frame than List.BUDGET plus its single largest unit (o.rows here, 3 ms).
    -- A slow o.rows is logged with its time.
    a_sort_step_refill_stays_in_its_frame_budget = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        List.BUDGET, List.CHUNK = BUDGET, CHUNK
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(20), focused = 1})
            local cost = 0.003
            local l, spy = make(p, {rows = function() t = t + cost; return F.rows(30) end})
            local lv = p.lv
            local add, remove = lv.AddItem, lv.RemoveItem
            lv.AddItem = function(...) t = t + 0.0015; return add(...) end
            lv.RemoveItem = function(...) t = t + 0.0015; return remove(...) end
            l.tick()
            while l.filling() do l.fill_step() end
            l.refresh()
            local most, steps = 0, 0
            local t0 = t
            l.tick()
            most = t - t0
            while l.filling() and steps < 200 do
                t0 = t
                l.fill_step()
                steps = steps + 1
                most = math.max(most, t - t0)
            end
            eq(ours(lv), 30, 'the rows in again')
            ok(most <= BUDGET + cost + 1e-9, ('at most a budget and one unit a frame: %.1f ms'):format(most * 1000))
            for _, m in ipairs(spy.logs) do ok(not m:find('rows listed', 1, true), 'o.rows within the budget: no line') end
            cost = 0.006
            l.refresh()
            l.tick()
            while l.filling() do l.fill_step() end
            local said = false
            for _, m in ipairs(spy.logs) do said = said or m:find('rows listed in 6.0 ms (30 rows)', 1, true) ~= nil end
            ok(said, 'a slow o.rows is logged: ' .. table.concat(spy.logs, ' | '))
        end)
        List.clock, List.BUDGET, List.CHUNK = clock, math.huge, math.huge
        if not good then error(why, 0) end
    end,
    -- Finding d: closet/equip/rows.lua over the real model for 600 suits (about twice the 313 of the game check's index)
    -- takes less than the 8 ms closet budget (2 List.BUDGET) in lua5.4, so the rows stage is no frame spike.
    the_rows_stage_of_600_fits_fits_the_budget = function()
        package.loaded.UEHelpers = package.loaded.UEHelpers or {GetPlayer = function() return nil end}
        local Model, Slots, Fits = require('closet.ui.model'), require('closet.slots'), require('closet.fits')
        local Rows = require('closet.equip.rows')
        local packs = {}
        for i = 1, 600 do
            local origin = i % 3 == 0 and 'original' or 'custom'
            packs[(origin == 'original' and 'SB.' or 'c.') .. i] = {Outfit = 'Name ' .. (i * 7919) % 1000,
                Pack = 'p' .. i, Origin = origin, Slot = 'FullOutfit', Mesh = '/Game/S.S', Whole = true,
                Image = '/Game/x', Pieces = {}}
        end
        local by, was = Fits.BY_ID, Fits.PACKS
        Fits.BY_ID, Fits.PACKS = {}, packs
        local good, why = pcall(function()
            local m = Model.new({slots = Slots, fits = Fits, installed = function() return true end,
                presets = {list = function() return {} end, is_fav = function() return false end}})
            local w = {reset = 'R', make_thumbs = 'M', clear_thumbs = 'C', stock = '(s)'}
            Rows.list(m, 'suit', {words = w})
            local t0, n = os.clock(), 5
            local rows
            for _ = 1, n do rows = Rows.list(m, 'suit', {words = w, owned = {}, choices = {}}) end
            local each = (os.clock() - t0) / n
            eq(#rows, 603, 'every suit and the three action rows')
            ok(each < 2 * BUDGET, ('Rows.list of 600 suits: %.1f ms'):format(each * 1000))
        end)
        Fits.BY_ID, Fits.PACKS = by, was
        if not good then error(why, 0) end
    end,
    kind_comes_from_the_focused_button = function()
        F.reset()
        local p = F.page({items = {}, focused = 3, list = false})
        local l, spy = make(p)
        eq(l.tick(), nil, 'the grid')
        p.inven.vis = 4
        p.focused = nil -- the list took the focus
        eq(l.tick(), 'earring')
        eq(spy.rows[1], nil, 'no class yet: no rows')
    end,
    the_salon_is_not_a_list = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 7, no_inven = true})
        local l, spy = make(p)
        eq(l.tick(), nil) eq(F.count('AddItem'), 0) eq(#spy.rows, 0)
    end,
    an_empty_sb_list_uses_the_kept_class = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l, spy = make(p)
        l.tick()
        -- Back to the grid, LookButton3, then SB's empty Earring list.
        p.inven.vis = 1; p.focused = 3; l.tick()
        p.lv.items = {}; p.inven.vis = 4; p.focused = nil
        eq(l.tick(), 'earring')
        eq(#p.lv.items, 10) eq(p.lv.items[1].GetClass(), F.CLASS) eq(p.lv.items[1].SlotType, 7)
        eq(spy.rows[2][1], 'earring')
    end,
    an_empty_list_with_no_class_is_quiet = function()
        F.reset()
        local p = F.page({items = {}, focused = 3, list = false})
        local l, spy = make(p)
        l.tick()
        p.inven.vis, p.focused = 4, nil
        l.tick() l.tick()
        eq(F.count('AddItem'), 0) eq(#spy.logs, 1) eq(spy.logs[1], 'equip: no row class yet')
    end,
    stop_removes_our_rows = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        l.tick()
        p.lv.select(49) l.tick()
        l.stop()
        eq(F.count('RemoveItem'), 10) eq(#p.lv.items, 48) eq(p.detail.vis, 0, 'detail as SB left it')
        eq(p.title.t, 'SB name', "SB's text back")
        l.tick()
        F.free(p.lv)
        F.reset()
        l.stop()
        eq(F.touched, 0) same(F.calls, {})
    end,
    worn_alias_skips_our_rows = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p, {rows = function()
            local r = F.rows(3)
            r[2].worn = true
            return r
        end})
        l.tick()
        p.lv.items[4].Equiped = true
        eq(p.lv.items[50].Equiped, true, 'our row 2 worn')
        eq(l.worn_alias(), 'BS_3')
        local _, at = l.worn_alias()
        eq(at, 3, 'the engine index of SB\'s worn row')
    end,
    -- Perf round (review of 76f2e4e0): the Equiped flags are read once a pass; a new pass reads them again.
    worn_alias_reads_the_rows_once_a_pass = function()
        F.reset()
        local p = F.page({items = sb(6), focused = 1})
        local at = 1
        local l = make(p, {pass = function() return at end})
        l.tick()
        at = 2
        p.lv.items[2].Equiped = true
        eq(l.worn_alias(), 'BS_1')
        p.lv.items[2].Equiped, p.lv.items[4].Equiped = false, true -- Not read again in this pass.
        eq(l.worn_alias(), 'BS_1', 'the same pass: no read')
        at = 3
        eq(l.worn_alias(), 'BS_3', 'a new pass reads again')
        p.lv.items[4].Equiped = false
        at = 4
        eq(l.worn_alias(), nil, 'none worn')
        p.lv.items[5].Equiped = true
        eq(l.worn_alias(), nil, 'none worn kept in the pass')
    end,
    -- The page marks our rows (worn, favourite) on the live list only; a freed list is never read.
    mark_sets_a_prop_on_our_live_rows = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p, {n = 3})
        l.tick()
        l.mark('Equiped', function(r) return r.id == 'custom:c2' end)
        eq(p.lv.items[50].Equiped, true) eq(p.lv.items[49].Equiped, false) eq(p.lv.items[51].Equiped, false)
        eq(p.lv.items[4].Equiped, false, 'SB\'s rows untouched')
        F.free(p.lv)
        F.reset()
        l.mark('Equiped', function() return true end)
        eq(F.touched, 0) same(F.calls, {})
    end,
    -- B37b (run34: Lily's worn 'Lily - FFXV Cindy' row showed SB's E marker, yet the panel had no Equipped badge and
    -- SB's bar said Equip): the page reads a row's worn state from row.worn, so the Equiped mark keeps it: a marked
    -- row reads worn, the others not, the rows a running fill adds later too.
    the_equiped_mark_keeps_row_worn = function()
        List.CHUNK, List.worn_said = 1, nil
        local good, why = pcall(function()
            F.reset()
            local items = sb(3, 9)
            local p = F.page({items = items, focused = 1})
            local rows = {{id = 'custom:a', text = 'A', fit = 'a'}, {id = 'custom:b', text = 'B', fit = 'b', worn = true},
                {id = 'custom:c', text = 'C', fit = 'c'}}
            local l, spy = make(p, {rows = function() return rows end})
            eq(l.tick(), 'lily')
            eq(l.filling(), true, 'one row a step')
            l.mark('Equiped', function(r) return r.fit == 'a' end)
            eq(rows[1].worn, true, 'a row in the list: marked worn')
            l.mark('Equiped', function(r) return r.fit == 'c' end)
            eq(rows[1].worn, nil, 'not worn now')
            while l.filling() do l.fill_step() end
            eq(rows[2].worn, nil, 'the mark took it off as the fill added it')
            eq(rows[3].worn, true, 'a row the fill added after the mark') eq(p.lv.items[6].Equiped, true)
            p.lv.select(5)
            eq(l.selected().worn, true, 'the selected row reads worn')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('(B37b)', 1, true) then said = said + 1 end end
            eq(said, 1, 'one line a Lua load')
        end)
        List.CHUNK = math.huge
        if not good then error(why, 0) end
    end,
    rows_get_sbs_aliases = function()
        F.reset()
        local p = F.page({items = {F.row(0, 'BS_01'), F.row(1, 'BS_Raven')}, focused = 1})
        local l, spy = make(p)
        l.tick()
        eq(spy.rows[1][1], 'suit') same(spy.rows[1][2], {BS_01 = true, BS_Raven = true})
    end,
    make_row_copies_the_props = function()
        F.reset()
        local lv = F.view()
        local src = F.row(5, 'BS_05')
        local x = List.make_row(F.CLASS, lv, src)
        for _, k in ipairs(List.PROPS) do
            if k == 'DataIndex' then eq(x[k], -1) else eq(x[k], src[k], k) end
        end
        eq(#List.PROPS, 15)
        F.reset()
        eq(List.make_row(nil, lv, src), nil) same(F.calls, {})
    end,
    -- Perf round 9 (run23: list 0.5 KB a pass idle on the grid): a read off a list over UE4SS-like objects (F.engine)
    -- reads its widgets through kept objects and asks at most two LookButton focus calls (3.1 KB a read before).
    an_idle_grid_read_allocates_next_to_nothing = function()
        F.reset()
        local p = F.page({items = sb(4), focused = 3, list = false})
        local asks = 0
        p.main.HasFocusedDescendants = function() return p.focused ~= nil end -- Not counted: the tab's own ask.
        for _, b in ipairs(p.buttons) do
            local k, d = b.HasKeyboardFocus, b.HasFocusedDescendants
            b.HasKeyboardFocus = function(...) asks = asks + 1; return k(...) end
            b.HasFocusedDescendants = function(...) asks = asks + 1; return d(...) end
        end
        local master = F.engine(p.master)
        local clock, t = List.clock, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            local l = List.new({master = function() return master end, log = function() end,
                rows = function() return F.rows(10) end})
            for _ = 1, 20 do t = t + 0.1; l.tick() end
            asks = 0
            collectgarbage('collect') collectgarbage('stop')
            local before = collectgarbage('count')
            local n = 40
            for _ = 1, n do t = t + 0.1; l.tick() end
            local kb = (collectgarbage('count') - before) / n
            collectgarbage('restart')
            ok(kb < 0.6, ('%.3f KB a read (3.1 before perf round 9; a method read is a new function)'):format(kb))
            ok(asks <= 2 * n, asks .. ' focus asks in ' .. n .. ' reads')
            p.focused = 5
            t = t + 0.1 l.tick()
            p.inven.vis, p.lv.items = 4, {}
            t = t + 0.1
            eq(l.tick(), 'lily', 'the newly focused LookButton5 noted (an empty list: Lily Clothes)')
        end)
        List.clock = clock
        collectgarbage('restart')
        ok(good, why)
    end,
    -- Perf round 10 (run27-28: list 12.8-17.5 KB a pass with SB's Earring list open): an open list read over
    -- UE4SS-like objects, once every row was named, reads no ItemName inside a List.QUIET s, reads the drawn entries
    -- once a pass (shared by the names and the hover) and builds no signature string.
    an_idle_open_list_read_reads_no_names_inside_quiet = function()
        F.reset()
        local p = F.page({items = sb(30), focused = 1})
        local names = 0
        for _, x in ipairs(p.lv.items) do
            local name = x.ItemName
            x.ItemName = nil
            setmetatable(x, {__index = function(_, k) if k == 'ItemName' then names = names + 1; return name end end})
        end
        local shows, get = 0, p.lv.GetDisplayedEntryWidgets
        p.lv.GetDisplayedEntryWidgets = function(...) shows = shows + 1; return get(...) end
        local master = F.engine(p.master)
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            local l = List.new({master = function() return master end, log = function() end,
                pass = function() return pass end, rows = function() return F.rows(10) end})
            for _ = 1, 40 do pass = pass + 1; t = t + 0.1; l.tick(); l.hovered() end
            pass = pass + 1; t = t + List.QUIET; l.tick() -- A slice now: the next one a List.QUIET s later.
            names, shows = 0, 0
            local n = 4
            collectgarbage('collect') collectgarbage('stop')
            local before = collectgarbage('count')
            for _ = 1, n do pass = pass + 1; t = t + 0.1; l.tick(); l.hovered() end
            local kb = (collectgarbage('count') - before) / n
            collectgarbage('restart')
            eq(names, 0, 'no ItemName read inside a List.QUIET s')
            eq(shows, n, 'the drawn entries once a pass')
            -- 16.5 KB a read over these fakes before perf round 10; most of the rest is the fakes' wrap of each item.
            ok(kb < 13, ('%.3f KB a read'):format(kb))
            t = t + List.QUIET; pass = pass + 1; l.tick()
            ok(names > 0 and names <= List.NAME_SLICE, names .. ' names in the slice after it')
        end)
        List.clock = clock
        collectgarbage('restart')
        ok(good, why)
    end,
    row_class_is_kept = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local l = make(p)
        eq(l.row_class(), nil)
        l.tick()
        eq(l.row_class(), F.CLASS)
        l.forget()
        eq(l.row_class(), F.CLASS, 'kept for the session')
    end,
    a_second_inven_list_is_ignored = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        p.set.WB_Equip_InvenList_C_0 = F.untouchable()
        p.main.WB_Equip_LookButton8 = F.untouchable()
        local l = make(p)
        l.tick() l.hovered() l.native()
        eq(F.touched, 0, 'never read')
    end,
    our_button_copies_do_not_set_kind = function()
        F.reset()
        local p = F.page({items = {}, list = false})
        local copy = F.obj('WB_Equip_LookButton_C', {HasKeyboardFocus = function() return true end,
            HasFocusedDescendants = function() return true end})
        p.main.WB_Equip_LookButton_C_0 = copy
        local l, spy = make(p)
        l.tick()
        p.inven.vis = 4
        eq(l.tick(), nil, 'an empty list after only our copy had focus: no kind') eq(#spy.rows, 0)
    end,
    -- A widget that does not resolve is said once per pause menu (a game-step failure shows in the log).
    a_missing_widget_is_said_once_per_master = function()
        F.reset()
        local p = F.page({items = sb(2), focused = 1, no_inven = true})
        local l, spy = make(p)
        l.tick() l.tick()
        same(spy.logs, {'equip: WB_Equip_Inven not found in this pause menu'})
        p.master.WB_Equip_Set = nil
        l.tick()
        same(spy.logs, {'equip: WB_Equip_Inven not found in this pause menu',
            'equip: WB_Equip_Set not found in this pause menu'})
        l.tick()
        eq(#spy.logs, 2, 'once each')
    end,
    a_widget_found_by_name_when_not_a_variable = function()
        F.reset()
        local p = F.page({items = sb(2), focused = 1})
        local inven = p.set.WB_Equip_Inven
        p.set.WB_Equip_Inven = nil
        p.set.GetWidgetFromName = function(_, name) return name == 'WB_Equip_Inven' and inven or nil end
        local l = make(p)
        eq(l.tick(), 'suit') eq(#p.lv.items, 12)
    end,
    our_rows_show_no_red_dot = function()
        F.reset()
        local p = F.page({items = sb(2), focused = 1})
        p.lv.items[1].RedDotState = 0
        local l = make(p)
        l.tick()
        eq(p.lv.items[3].RedDotState, 2)
    end,
    a_hide_by_us_keeps_state_2 = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local hiding = false
        local l = make(p, {hiding = function() return hiding end})
        l.tick()
        hiding, p.inven.vis = true, 2
        eq(l.tick(), 'suit') eq(F.count('RemoveItem'), 0) eq(#p.lv.items, 58)
    end,
    -- Review of c29981ad: the Colour page hides SB's detail panel; the list ticks under it on our selected row and
    -- never shows the panel again while the page hides SB's list.
    the_detail_panel_stays_hidden_under_a_closet_page = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local hiding = false
        local l = make(p, {hiding = function() return hiding end})
        l.tick()
        p.detail.vis = 2
        p.lv.select(49) l.tick() eq(p.detail.vis, 4, 'shown on our row')
        hiding, p.inven.vis, p.detail.vis = true, 2, 2
        p.title.t = 'kept'
        l.tick() l.tick()
        eq(p.detail.vis, 2, 'stays Hidden under the page') eq(p.title.t, 'kept', 'no text written under the page')
    end,
    -- Face Decorations (SlotType 6, LookButton 2): kind 'face', no extra rows (the page watches SB's worn alias).
    a_face_list_has_kind_and_no_extra_rows = function()
        F.reset()
        local p = F.page({items = sb(4, 6), focused = 2})
        local l, spy = make(p, {n = 0})
        eq(l.tick(), 'face') eq(spy.rows[1][1], 'face') eq(ours(p.lv), 0, 'SB\'s rows only')
    end,
    -- Lily's Clothes (SlotType 9, LookButton 5) [V FUN_141dcffd0] [V log 2026-11-30 13:56:24].
    a_lily_list_gets_our_rows = function()
        F.reset()
        local p = F.page({items = sb(9, 9), focused = 5})
        local l, spy = make(p)
        eq(l.tick(), 'lily') eq(spy.rows[1][1], 'lily') eq(ours(p.lv), 10)
        eq(p.lv.items[#p.lv.items].SlotType, 9)
    end,
    -- Adam's Clothes (SlotType 10, LookButton 6) and the Drone's (SlotType 8, LookButton 4) [V FUN_141dcffd0:
    -- tags GameMenuEquipAdam, GameMenuEquipDrone]: their kinds, our rows after SB's.
    comrade_lists_get_our_rows = function()
        for _, c in ipairs({{10, 6, 'adam'}, {8, 4, 'drone'}}) do
            F.reset()
            local p = F.page({items = sb(3, c[1]), focused = c[2]})
            local l, spy = make(p)
            eq(l.tick(), c[3]) eq(spy.rows[1][1], c[3]) eq(ours(p.lv), 10, c[3])
            eq(List.BUTTONS[c[2]], c[3], c[3] .. ': an empty list answers by its button') eq(List.SLOT[c[3]], c[1])
        end
    end,
    -- B27 (game check of 43ebf5e7): the Drone's list with its pack row Bayonetta Weapons clicked was filled again each
    -- pass and the highlight went to SB's Pod 042 Pack. A refill (SB rebuilt its list: our rows gone, its own row
    -- selected) puts the selection back on our row; a list left intact is not filled again; the refills' cause is said
    -- once, then once a List.SAY s while they go on.
    a_refill_keeps_the_selection_on_our_row = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(1, 8), focused = 4})
            local rows = {{id = 'custom:bw', text = 'Bayonetta Weapons', fit = 'bw'}}
            local l, spy = make(p, {rows = function() return rows end})
            eq(l.tick(), 'drone') eq(ours(p.lv), 1)
            local mine = p.lv.items[2]
            p.lv.sel = mine
            eq(l.tick(), 'drone') eq(p.lv.items[2], mine, 'intact: not filled again')
            local function said(s) local n = 0 for _, m in ipairs(spy.logs) do if m == s then n = n + 1 end end return n end
            for i = 1, 3 do -- SB rebuilds: a fresh row of its own, selected; ours gone.
                t = t + 0.1
                local fresh = F.row(0, 'Pod042', 8)
                p.lv.items, p.lv.sel = {fresh}, fresh
                eq(l.tick(), 'drone')
                eq(ours(p.lv), 1, 'our row back')
                eq(p.lv.sel, p.lv.items[2], 'the selection back on our row ' .. i)
                eq(p.lv.sel.ItemName, 'Bayonetta Weapons')
            end
            eq(said("equip: drone list filled again 1 time(s): SB rebuilt its list (none of our rows in it), 1 SB "
                .. "row(s); the selection on custom:bw at the last read"), 1, table.concat(spy.logs, ' | '))
            t = t + List.SAY
            p.lv.items, p.lv.sel = {F.row(0, 'Pod042', 8)}, nil
            l.tick()
            eq(said("equip: drone list filled again 3 time(s) in 1.2 s: SB rebuilt its list (none of our rows in it), "
                .. "1 SB row(s); the selection on custom:bw at the last read"), 1, table.concat(spy.logs, ' | '))
            -- The user on SB's row: a rebuild leaves SB's selection.
            p.lv.sel = p.lv.items[1]
            l.tick()
            local fresh = F.row(0, 'Pod042', 8)
            p.lv.items, p.lv.sel = {fresh}, fresh
            l.tick()
            eq(p.lv.sel, fresh, "SB's row stays selected")
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- B27 round 2 (run31: while SB rebuilt the Drone's list, 'our drone rows listed' came again and again and l_names
    -- took 21-28 ms a read): a refill of the same kind over the same SB rows owned takes the rows of the last listing
    -- (with the marks set since), and a list whose rows read no raw key walks no drawn entry's tree. A refresh, other
    -- rows owned or RELIST s list again; a raw key read starts the walks.
    sbs_rebuilds_list_our_rows_once_and_walk_no_entry = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local function fresh(n) local out = sb(n, 8) out[1].ItemAlias = 'Pod042' return out end
            local p = F.page({items = fresh(4), focused = 4})
            local walks = 0
            local entries = p.lv.GetDisplayedEntryWidgets
            function p.lv:GetDisplayedEntryWidgets()
                local out = entries(self)
                for _, e in ipairs(out) do e.GetChildrenCount = function() walks = walks + 1 return 0 end end
                return out
            end
            local listings = 0
            local rows = {{id = 'custom:bw', text = 'Bayonetta Weapons', fit = 'bw'}}
            local l, spy = make(p, {rows = function() listings = listings + 1 return rows end})
            local function said(s) local n = 0 for _, m in ipairs(spy.logs) do if m == s then n = n + 1 end end return n end
            eq(l.tick(), 'drone') eq(listings, 1) eq(ours(p.lv), 1)
            l.mark('bFavorites', function(r) return r.fit == 'bw' end)
            for i = 1, 3 do -- SB rebuilds: fresh rows of its own, ours gone.
                t = t + 0.1
                p.lv.items = fresh(4)
                eq(l.tick(), 'drone')
                eq(ours(p.lv), 1, 'our row back ' .. i)
                eq(p.lv.items[5].bFavorites, true, 'the mark set since the listing ' .. i)
            end
            eq(listings, 1, 'listed once over 3 rebuilds')
            eq(walks, 0, 'no drawn entry walked: the rows read words')
            eq(said('equip: drone list filled again with the rows of its last listing (1 rows): not listed again'), 1)
            eq(said('equip: drone list reads no raw key: its drawn entries are not walked for one'), 1)
            l.refresh() l.tick()
            eq(listings, 2, 'a refresh lists again')
            local other = fresh(5)
            p.lv.items = other
            l.tick()
            eq(listings, 3, 'other SB rows owned: listed again')
            t = t + List.RELIST
            p.lv.items = fresh(5)
            l.tick()
            eq(listings, 4, 'RELIST s later: listed again')
            local keyed = fresh(5)
            keyed[2].ItemName = '<Item_BS_Bayonetta_01_Name>'
            p.lv.items = keyed
            l.tick()
            ok(walks > 0, 'a raw key read: the drawn entries are walked')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- B27 round 3 (game check of f629afd4: the Drone's list filled again ten times a second): SB's list pads its items
    -- with blank entries (SBListViewEmptyItem) and keeps them after every other item at each change, one blank fewer
    -- for an item added, one more for one removed. Our row lands before the blanks: the list stays intact, SB's row
    -- count is its own rows', keys, pad and mouse land on our row. A list of blanks alone answers by its button.
    sbs_blank_rows_are_no_sb_rows = function()
        local clock, t = List.clock, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local items = sb(5, 8)
            for _ = 1, 4 do items[#items + 1] = F.blank() end
            local p = F.page({items = items, focused = 4})
            local lv = p.lv
            local function pad(n) -- SBListViewWidget's change of its items: others first, blanks after.
                local others, blanks = {}, {}
                for _, x in ipairs(lv.items) do
                    if x:GetClass() == F.EMPTY then blanks[#blanks + 1] = x else others[#others + 1] = x end
                end
                for _ = 1, n do if #blanks > 0 then table.remove(blanks) end end
                for _ = 1, -n do blanks[#blanks + 1] = F.blank() end
                for _, x in ipairs(blanks) do others[#others + 1] = x end
                lv.items = others
            end
            local add, remove = lv.AddItem, lv.RemoveItem
            function lv:AddItem(x) add(self, x); pad(1) end
            function lv:RemoveItem(x) remove(self, x); pad(-1) end
            local listings = 0
            local rows = {{id = 'custom:bw', text = 'Bayonetta Weapons', fit = 'bw'}}
            local l, spy = make(p, {rows = function() listings = listings + 1 return rows end})
            local function said(s) local n = 0 for _, m in ipairs(spy.logs) do if m == s then n = n + 1 end end return n end
            eq(l.tick(), 'drone')
            local mine = lv.items[6]
            eq(mine.ItemName, 'Bayonetta Weapons', 'our row after the 5 SB rows') eq(#lv.items, 9, '3 blanks after it')
            for _ = 1, 10 do t = t + 0.1; eq(l.tick(), 'drone') end
            eq(lv.items[6], mine, 'intact: not filled again') eq(listings, 1)
            eq(F.count('RemoveItem'), 0, 'never taken out')
            for _, m in ipairs(spy.logs) do ok(not m:find('filled again', 1, true), m) end
            eq(l.native(), 5, "SB's own rows")
            lv.select(5) -- Keys and pad: the selection on our row.
            eq(l.selected().id, 'custom:bw')
            local row, at = l.hovered()
            eq(row.id, 'custom:bw') eq(at, 5)
            lv.select(0) l.hovered()
            lv.hover(5) -- The mouse on our row.
            row, at = l.hovered()
            eq(row.id, 'custom:bw', 'the mouse') eq(at, 5)
            eq(said("equip: drone list holds 4 blank row(s) of SB's (SBListViewEmptyItem) after 5 SB row(s): not SB "
                .. 'rows (B27)'), 1, table.concat(spy.logs, ' | '))
            -- Adam's list with no row of SB's: blanks alone; its kind by its button, no row copied from a blank.
            local blanks = {}
            for i = 1, 9 do blanks[i] = F.blank() end
            local p2 = F.page({items = blanks, focused = 6, list = false})
            local l2, spy2 = make(p2, {rows = function() return rows end})
            local constructs = F.count('construct')
            eq(l2.tick(), nil, 'the grid: its focused button noted')
            p2.inven.vis = 4 -- The list opens.
            eq(l2.tick(), 'adam', 'the kind by its button') eq(l2.native(), 0)
            eq(l2.row_class(), nil, 'no row class from a blank') eq(F.count('construct'), constructs, 'no row made')
            ok(table.concat(spy2.logs, ' | '):find('equip: no row class yet', 1, true), table.concat(spy2.logs, ' | '))
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Review of round 13: a split asks each item's class through UE4SS's IsA itself (pcall(x.IsA, x, empty)), with
    -- no closure made an item.
    a_split_asks_is_a_with_no_closure = function()
        F.reset()
        local items, wrapped = sb(5, 8), 0
        for _ = 1, 4 do
            local b = F.blank()
            local is_a = b.IsA
            b.IsA = function(...)
                -- A closure's 'return x:IsA(empty)' reaches it as a tail call; pcall calls it.
                if debug.getinfo(1, 't').istailcall then wrapped = wrapped + 1 end
                return is_a(...)
            end
            items[#items + 1] = b
        end
        local p = F.page({items = items, focused = 4})
        local l = make(p, {rows = function() return {{id = 'custom:bw', text = 'Bayonetta Weapons', fit = 'bw'}} end})
        eq(l.tick(), 'drone')
        eq(l.native(), 5, "SB's own rows")
        eq(wrapped, 0, 'IsA called by pcall itself, not through a closure')
    end,
    -- Perf round 14 (run33: l_names 0.5, l_hover 0.3 and read 0.3 KB a pass on the idle Drone list): the hover is
    -- read once a pass (the tick and the page's read share it); still reads over the same rows read no drawn entry,
    -- no hover and no selection; a read after input reads them again.
    still_reads_keep_the_hover_and_the_selection = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.still_said = nil -- Said once a Lua load: another check may have said it.
            local p = F.page({items = sb(5, 8), focused = 4})
            local spy = {logs = {}}
            local l = List.new({master = function() return p.master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end, rows = function() return F.rows(2) end})
            local function read(n, still)
                for _ = 1, n do pass = pass + 1; t = t + 0.1; l.tick(still); l.hovered(); l.selected(still) end
            end
            read(5, false)
            p.lv.select(5)
            read(1, false)
            eq(l.selected(false).id, 'custom:c1', 'our first row selected')
            local shown, reads = p.lv.GetDisplayedEntryWidgets, 0
            p.lv.GetDisplayedEntryWidgets = function(...) reads = reads + 1; return shown(...) end
            local sel, sels = p.lv.BP_GetSelectedItem, 0
            p.lv.BP_GetSelectedItem = function(...) sels = sels + 1; return sel(...) end
            read(1, false)
            eq(reads, 1, 'one read of the drawn entries a pass') eq(sels, 2, 'hovered and selected once each a pass')
            reads, sels = 0, 0
            read(30, true) -- 3 s still.
            eq(reads, 0, 'no drawn entry read on still reads') eq(sels, 0, 'no selection read on still reads')
            local row, at = l.hovered()
            eq(row.id, 'custom:c1', 'the hover kept') eq(at, 5)
            p.lv.select(6) -- The user's Down.
            read(1, false)
            ok(reads >= 1 and sels >= 1, 'a read after input reads them')
            eq(l.selected(false).id, 'custom:c2') eq((l.hovered()).id, 'custom:c2')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('still list reads read no drawn entry', 1, true) then said = said + 1 end end
            eq(said, 1, 'said once')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Final check of round 15: the rest line (review of round 13) and the hover line (review of 240e9ec5) each have a
    -- flag of their own, so the first one said does not keep the other from the log.
    the_rest_line_and_the_hover_line_are_both_said = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.input_said, List.hover_said = nil, nil -- Said once a Lua load: another check may have said them.
            local p = F.page({items = sb(5, 8), focused = 4})
            local spy = {logs = {}}
            local l = List.new({master = function() return p.master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end, rows = function() return F.rows(2) end})
            local function read(n, still)
                for _ = 1, n do pass = pass + 1; t = t + 0.1; l.tick(still); l.hovered(still); l.selected(still) end
            end
            read(5, false)
            read(30, true)
            l.hovered() -- A press right after a move: the hover read now.
            read(1, false)
            local function said(part)
                local n = 0
                for _, m in ipairs(spy.logs) do if m:find(part, 1, true) then n = n + 1 end end
                return n
            end
            eq(said("reads the list's hover now"), 1, 'the hover line said once')
            read(30, true)
            l.hovered()
            read(1, false)
            eq(said("reads the list's hover now"), 1, 'the hover line said once a Lua load')
            eq(said('rested on still reads only'), 1, 'the rest line said too')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Perf round 11 (run31: l_names 22-27 ms in the pass of a sort change): on a list kind that read a raw key, new
    -- drawn entries are walked List.BUDGET s a pass (at least one entry), the rest at the next passes; every entry is
    -- walked in the end. Perf round 18 (run35b: 'l_names 6.0', two 3 ms entries in a pass): the next entry waits once
    -- the time so far and the last entry's walk reach the budget, so 3 ms entries go one a pass.
    new_drawn_entries_are_walked_a_budget_a_pass = function()
        local clock, t = List.clock, 0
        List.clock, List.BUDGET = function() return t end, BUDGET
        local good, why = pcall(function()
            F.reset()
            local items = sb(6, 8)
            items[2].ItemName = '<Item_BS_Bayonetta_01_Name>'
            local p = F.page({items = items, focused = 1})
            local walked = {}
            local entries = p.lv.GetDisplayedEntryWidgets
            function p.lv:GetDisplayedEntryWidgets()
                local out = entries(self)
                for i, e in ipairs(out) do
                    e.GetChildrenCount = function() walked[i] = (walked[i] or 0) + 1; t = t + 0.003; return 0 end
                end
                return out
            end
            local l, spy = make(p, {rows = function() return {{id = 'custom:a', text = 'A', fit = 'a'}} end})
            l.tick()
            local n = #p.lv:GetDisplayedEntryWidgets()
            ok(n >= 4, n .. ' drawn entries')
            for k in pairs(walked) do walked[k] = nil end
            -- SB's sort: its rows in another order, the drawn entries made again.
            local back = {}
            for i = #p.lv.items, 1, -1 do back[#back + 1] = p.lv.items[i] end
            p.lv.items = back
            pcall(function() p.lv:RegenerateAllEntries() end)
            local per = {}
            for pass = 1, n + 2 do
                local before = 0
                for _, v in pairs(walked) do before = before + v end
                t = t + 0.1; l.tick()
                local after = 0
                for _, v in pairs(walked) do after = after + v end
                per[pass] = after - before
            end
            local most = 0
            for _, v in ipairs(per) do most = math.max(most, v) end
            ok(most <= math.max(1, math.floor(List.BUDGET / 0.003)), most .. ' entries walked in one pass')
            local all = 0
            for _ in pairs(walked) do all = all + 1 end
            ok(all >= n - 1, all .. ' of ' .. n .. ' entries walked in the end')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('drawn entries walked', 1, true) then said = said + 1 end end
            eq(said, 1, 'said once')
        end)
        List.clock, List.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    -- Perf round 19 (review of round 18: 'l_names 6.0' came back, the stars' and the names' walks each with its own
    -- budget): on a new set of drawn entries of a keyed list the tick's entry walks share one List.BUDGET from the
    -- tick's start, so with 3 ms walks one walk a tick; every entry is still walked in the end.
    a_ticks_entry_walks_share_one_budget = function()
        local clock, t = List.clock, 0
        List.clock, List.BUDGET = function() return t end, BUDGET
        local good, why = pcall(function()
            F.reset()
            local items = sb(6, 8)
            items[2].ItemName = '<Item_BS_Bayonetta_01_Name>'
            local p = F.page({items = items, focused = 1})
            List.room_said = nil
            local l, spy = make(p, {rows = function() return {{id = 'custom:a', text = 'A', fit = 'a'}} end})
            l.tick()
            local roots = {}
            local entries = p.lv.GetDisplayedEntryWidgets
            function p.lv:GetDisplayedEntryWidgets()
                local out = entries(self)
                for _, e in ipairs(out) do
                    if not roots[e] then
                        local root, grade = F.panel('Overlay'), F.panel('Image_Grade')
                        grade.Brush = {ResourceObject = F.obj('grade_3')}
                        root:AddChild(grade)
                        local count = root.GetChildrenCount
                        function root:GetChildrenCount() t = t + 0.003; return count(self) end -- A walk's cost.
                        roots[e] = root
                        e.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
                    end
                end
                return out
            end
            -- SB's sort: its rows in another order, the drawn entries made again.
            local back = {}
            for i = #p.lv.items, 1, -1 do back[#back + 1] = p.lv.items[i] end
            p.lv.items = back
            local most = 0
            for _ = 1, 40 do
                local t0 = t
                t = t + 0.1; l.tick()
                most = math.max(most, t - t0 - 0.1)
            end
            ok(most <= List.BUDGET + 1e-9, ('%.1f ms of entry walks in one tick'):format(most * 1000))
            local hidden = 0
            for _, root in pairs(roots) do if root.children[1].vis == 2 then hidden = hidden + 1 end end
            ok(hidden >= 1, hidden .. " entries of our row hid their stars")
            local log = table.concat(spy.logs, ' | ')
            ok(log:find("equip: a tick's entry walks (stars, names, our picture) share one List.BUDGET", 1, true), log)
        end)
        List.clock, List.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    -- Perf round 19 (review of round 18: List.lit walked the selected entry again at each selection): an entry's
    -- Images are read once while they live (List.IMAGES by the entry's address), for its stars and our picture alike.
    an_entrys_images_are_walked_once = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(2, 9), focused = 5})
            local l = List.new({master = function() return p.master end, log = function() end,
                pass = function() return pass end, rows = function()
                    return {{id = 'custom:a', text = 'A'}, {id = 'custom:b', text = 'B'}} end,
                icon = function(row) return "Texture2D'/G/" .. row.id .. "'" end,
                placeholder = function() return "Texture2D'/G/glyph'" end})
            local function read(n) for _ = 1, n do pass = pass + 1; t = t + 0.05; l.tick() end end
            read(3)
            eq(ours(p.lv), 2)
            local walks = {}
            local function entry(item, path)
                local img = F.panel('Image_Icon')
                img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D ' .. path end})}
                img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
                function img:SetColorAndOpacity(c) self.ColorAndOpacity = c end
                local root = F.panel('Overlay')
                root:AddChild(img)
                local e = F.obj('Entry', {item = item, IsHovered = function() return false end})
                local tree = F.obj('WidgetTree', {RootWidget = root})
                e.WidgetTree = setmetatable({}, {__index = function(_, k)
                    if k == 'RootWidget' then walks[e] = (walks[e] or 0) + 1 end
                    return tree[k] end})
                return e, img
            end
            local ea, ia = entry(p.lv.items[3], '/G/custom:a')
            local eb, ib = entry(p.lv.items[4], '/G/custom:b')
            function p.lv:GetDisplayedEntryWidgets() return {ea, eb} end
            read(3)
            for _, i in ipairs({2, 3, 2, 3, 2}) do
                p.lv.select(i)
                if i == 2 then ia.ColorAndOpacity.R = 0.1 else ib.ColorAndOpacity.R = 0.1 end -- SB's selected style.
                read(2)
                eq((i == 2 and ia or ib).ColorAndOpacity.R, 1, 'our selected picture drawn white')
            end
            eq(walks[ea], 1, "our first row's entry walked once") eq(walks[eb], 1, "our second row's entry walked once")
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Perf round 20 (run36b: l_split 3 to 7 ms with the collector at list opens): while our fill adds its chunks, a
    -- read keeps the tables and kinds of the items still at their places; only the new items are read for their kind.
    -- An SB rebuild (other items) is read whole again.
    a_fill_reads_the_kind_of_new_items_only = function()
        local chunk = List.CHUNK
        List.CHUNK = 5
        local good, why = pcall(function()
            F.reset()
            local items = sb(100)
            local kinds = 0 -- The blank checks of SB's rows (IsA SBListViewEmptyItem): one a row each time its kind is read.
            for _, x in ipairs(items) do
                local isa = x.IsA
                x.IsA = function(s, c) if c == F.EMPTY then kinds = kinds + 1 end return isa(s, c) end
            end
            local p = F.page({items = items, focused = 1})
            local pass = 0
            local l = make(p, {n = 20, pass = function() return pass end})
            pass = pass + 1; l.tick()
            -- Review of perf round 20: the fill's start and its remove stage keep the tables (no memo={}).
            eq(kinds, 100, 'the first read reads every kind once, the fill started in it too')
            local first = kinds
            local reads = 0
            while l.filling() and reads < 20 do pass = pass + 1; l.tick(); reads = reads + 1 end
            eq(ours(p.lv), 20, 'filled') ok(reads >= 3, reads .. ' reads during the fill')
            eq(kinds, first, "SB's rows at their places: their kinds not read again")
            pass = pass + 1; l.tick()
            eq(kinds, first, 'nor after the fill')
            eq(l.native(), 100, "SB's rows")
            -- SB rebuilds its list: new items, read whole.
            p.lv.items = sb(100)
            pass = pass + 1; l.tick()
            eq(l.native(), 100, "SB's new rows read")
            reads = 0
            while l.filling() and reads < 20 do pass = pass + 1; l.tick(); reads = reads + 1 end
            eq(ours(p.lv), 20, 'our rows back after the rebuild') eq(l.native(), 100)
        end)
        List.CHUNK = chunk
        if not good then error(why, 0) end
    end,
    -- Review of perf round 20: an SB item replaced after the kept ones ([A, B] read, then [A, C]) is read. SB's rows are
    -- A and C, not the B of the last read.
    an_sb_item_replaced_after_kept_ones_is_read = function()
        F.reset()
        local a, b, c = F.row(0), F.row(1), F.row(2)
        b.Equiped = true
        local p = F.page({items = {a, b}, focused = 1})
        local pass = 1
        local l = make(p, {pass = function() return pass end, rows = function() return {} end})
        l.tick()
        pass = 2
        eq(l.worn_alias(), 'BS_1')
        p.lv.items = {a, c}
        pass = 3
        eq(l.native(), 2) eq(l.worn_alias(), nil, 'B left the list: none worn')
    end,
    -- B42 after a picture (run36b 18:18:42: Take picture on the selected row, a glyph until then, drew its new picture
    -- dark until the selection moved): the selected entry's Images that took the picture draw white at once, then at the
    -- next read, a still one too.
    a_new_picture_on_our_selected_entry_draws_white = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.relit_said = nil
            local p = F.page({items = sb(2, 9), focused = 5})
            local spy = {logs = {}}
            local pic = nil
            local l = List.new({master = function() return p.master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end,
                rows = function() return {{id = 'custom:cindy', text = 'Cindy', fit = 'cindy'}} end,
                icon = function(row) return pic and "Texture2D'/G/" .. row.id .. pic .. "'" or "Texture2D'/G/glyph'" end,
                placeholder = function() return "Texture2D'/G/glyph'" end})
            local function read(n, still) for _ = 1, n do pass = pass + 1; t = t + 0.05; l.tick(still) end end
            read(3)
            local img = F.panel('Image_Icon')
            img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/glyph' end})}
            img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1} -- SB's selected style on the glyph.
            function img:SetColorAndOpacity(c) self.ColorAndOpacity = c end
            function img:SetBrushFromTexture(x) self.Brush = {ResourceObject = x} end
            local root = F.panel('Overlay')
            root:AddChild(img)
            local e3 = F.obj('Entry', {item = p.lv.items[3], IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
            function p.lv:GetDisplayedEntryWidgets() return {e3} end
            p.lv.select(2)
            read(2) t = t + List.LIT_FOR; read(2, true)
            eq(img.ColorAndOpacity.R, 0.1, "a glyph keeps SB's style")
            pic = '_new'
            local tex = F.obj('Texture2D_New', {GetFullName = function() return 'Texture2D /G/custom:cindy_new' end})
            eq(l.reicon('cindy', tex), 1)
            eq(img.Brush.ResourceObject, tex, 'the new picture on the selected entry')
            same(img.ColorAndOpacity, {R = 1, G = 1, B = 1, A = 1}, 'drawn white at once')
            img.ColorAndOpacity = {R = 0.2, G = 0.2, B = 0.2, A = 1} -- SB's selected style a frame later.
            read(1, true)
            eq(img.ColorAndOpacity.R, 1, 'white again at the next read, a still one too')
            local said = 0
            for _, m in ipairs(spy.logs) do if m:find('(B42 after a picture)', 1, true) then said = said + 1 end end
            eq(said, 1, 'one line a Lua load')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Round 20 review: SB's ListView changed within one pause menu (a new list, its entry at the old entry's address,
    -- the same selected index): List.lit's Images kept for the old entry go with the old list; the new entry's picture
    -- is walked and drawn white, the old Image is not written.
    a_new_sb_list_drops_the_lit_images = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(2, 9), focused = 5})
            local l = List.new({master = function() return p.master end, log = function() end,
                pass = function() return pass end, rows = function() return {{id = 'custom:cindy', text = 'Cindy'}} end,
                icon = function(row) return "Texture2D'/G/" .. row.id .. "'" end,
                placeholder = function() return "Texture2D'/G/glyph'" end})
            local function read(n) for _ = 1, n do pass = pass + 1; t = t + 0.05; l.tick() end end
            local function image()
                local img = F.panel('Image_Icon')
                img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/custom:cindy' end})}
                img.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
                function img:SetColorAndOpacity(c) self.ColorAndOpacity = c end
                return img
            end
            read(3)
            local name, root, i1 = 'Entry A', F.panel('Overlay'), image()
            root:AddChild(i1)
            local e = F.obj('Entry', {item = p.lv.items[3], IsHovered = function() return false end,
                WidgetTree = F.obj('WidgetTree', {RootWidget = root}), GetFullName = function() return name end})
            function p.lv:GetDisplayedEntryWidgets() return {e} end
            read(2)
            p.lv.select(2)
            read(1)
            eq(i1.ColorAndOpacity.R, 1, 'our picture lit on the first list')
            -- SB's new ListView in the same pause menu: the entry at the old one's address draws our row (selected, the
            -- same index) from the new list's first read.
            local lv2 = F.view(sb(2, 9))
            local i2 = image()
            e.item, name, root.children = nil, 'Entry B', {i2}
            setmetatable(e, {__index = function(_, k) if k == 'item' then return lv2.items[3] end end})
            function lv2:GetDisplayedEntryWidgets() return {e} end
            function lv2:BP_GetSelectedItem() return self.items[3] end
            i1.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
            p.inven.ListView_Inven = lv2
            t = t + List.QUIET -- The page's widgets read again.
            read(3)
            eq(ours(lv2), 1, 'our row in the new list')
            eq(i2.ColorAndOpacity.R, 1, "the new list's picture drawn white")
            eq(i1.ColorAndOpacity.R, 0.1, "the old list's Image not written")
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- B42 (run35: Lily - FFXV Cindy selected on Lily's list drew its picture almost black): our selected row's entry
    -- draws our picture white (List.lit); no read on still reads. Review of round 18: the row left behind keeps SB's
    -- unselected style (no dark colour given back), at stop too. Stars: our row's entry hides its grade_<n> Image, SB's
    -- rows keep theirs, an entry of ours that comes back with SB's row shows them again.
    our_selected_picture_keeps_its_look_on_sbs_list = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.lit_said, List.stars_said, List.stars_none_said, List.left_said = nil, nil, nil, nil
            local p = F.page({items = sb(2, 9), focused = 5})
            local spy = {logs = {}}
            local l = List.new({master = function() return p.master end, log = function(m) spy.logs[#spy.logs + 1] = m end,
                pass = function() return pass end, rows = function() return {{id = 'custom:cindy', text = 'Cindy'}} end,
                icon = function(row) return "Texture2D'/G/" .. row.id .. "'" end,
                placeholder = function() return "Texture2D'/G/glyph'" end})
            local function read(n, still) for _ = 1, n do pass = pass + 1; t = t + 0.05; l.tick(still) end end
            read(3)
            eq(ours(p.lv), 1)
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
            local e1, i1, g1 = entry(p.lv.items[1], '/Game/I0.I0')
            local e3, i3, g3 = entry(p.lv.items[3], '/G/custom:cindy')
            local shown = {e1, e3}
            function p.lv:GetDisplayedEntryWidgets() return shown end
            read(2)
            eq(p.lv.items[3].IconAssetPath, "Texture2D'/G/custom:cindy'", 'our row read its picture')
            p.lv.select(2)
            read(1)
            same(i3.ColorAndOpacity, {R = 1, G = 1, B = 1, A = 1}, 'our selected picture drawn white')
            eq(i1.ColorAndOpacity.R, 0.1, "SB's row left alone")
            eq(g3.vis, 2, "our row's stars Hidden") eq(g1.vis, 0, "SB's row keeps its stars")
            local walks = 0
            local get = e3.WidgetTree
            e3.WidgetTree = setmetatable({}, {__index = function(_, k) if k == 'RootWidget' then walks = walks + 1 end
                return get[k] end})
            i3.ColorAndOpacity = {R = 0.2, G = 0.2, B = 0.2, A = 1}
            read(5, true)
            eq(i3.ColorAndOpacity.R, 0.2, 'no read on still reads') eq(walks, 0)
            e3.WidgetTree = get
            p.lv.select(0) -- SB's row.
            i3.ColorAndOpacity = {R = 1, G = 1, B = 1, A = 1} -- SB's unselected style as the selection leaves.
            read(1)
            eq(i3.ColorAndOpacity.R, 1, 'the row left behind is not darkened')
            e3.item = p.lv.items[1] -- SB's list draws SB's row in the entry that drew ours.
            shown = {e3, e1}
            read(1)
            eq(g3.vis, 0, "SB's row in our old entry: its stars back")
            -- Our row back in that entry and selected: white again; stop writes nothing on the entries it frees.
            e3.item = p.lv.items[3]
            p.lv.select(2)
            i3.ColorAndOpacity = {R = 0.1, G = 0.1, B = 0.1, A = 1}
            read(1)
            eq(i3.ColorAndOpacity.R, 1)
            i3.ColorAndOpacity = {R = 1, G = 1, B = 1, A = 1}
            l.stop()
            eq(i3.ColorAndOpacity.R, 1, 'stop leaves the freed entry as SB draws it')
            local log = table.concat(spy.logs, ' | ')
            ok(log:find("equip: SB's grade stars hidden on our rows' entries (1 Image(s) an entry)", 1, true), log)
            ok(log:find('(B42)', 1, true), log)
            ok(log:find("equip: the entry our picture left keeps SB's style, no colour given back", 1, true), log)
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Review of 3c50eee8 (closet/thumbs.lua's run35c note: IsValid passes on a reused pointer): an entry's kept Images
    -- (List.IMAGES) and grade stars (List.GRADES) are used only while the entry and each Image keep the full names read
    -- when they were kept. A new entry at a freed entry's address, other widgets at its Images' addresses (their
    -- names changed): the new entry's own stars are Hidden, nothing is written at the old Images' addresses.
    a_widget_at_a_freed_entrys_address_takes_none_of_its_images = function()
        List.reused_said = nil
        local said = {}
        local function say(m) said[#said + 1] = m end
        local function entry(at)
            local img, grade = F.panel('Image_Icon'), F.panel('Image_Grade')
            img.Brush = {ResourceObject = F.obj('Texture2D', {GetFullName = function() return 'Texture2D /G/a' end})}
            img.ColorAndOpacity = {R = 1, G = 1, B = 1, A = 1}
            grade.Brush = {ResourceObject = F.obj('grade_3')}
            local root = F.panel('Overlay')
            root:AddChild(img) root:AddChild(grade)
            local e = F.obj('Entry', {WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
            if at then e.GetAddress = at.GetAddress end -- At a freed entry's address.
            return e, grade
        end
        local function other(w) w.GetFullName = function() return 'TextBlock /Engine/Transient.Other' end; w.vis = 0 end
        -- List.IMAGES: the first entry's Images kept by our picture's light (List.lit), then it is freed.
        local e1, g1 = entry()
        List.lit(e1, "Texture2D'/G/a'", {}, say)
        eq(List.known(e1), true, 'kept')
        local e2, g2 = entry(e1)
        other(g1)
        eq(List.known(e2, say), false, "a new entry at the old one's address: not known")
        local n, found = List.stars(e2, true, nil, say)
        eq(n, 1) eq(found, 1) eq(g2.vis, 2, "the new entry's stars Hidden") eq(g1.vis, 0, 'none at the old address')
        -- List.GRADES: the second entry's stars kept, then it is freed too.
        local e3, g3 = entry(e1)
        other(g2)
        List.stars(e3, true, nil, say)
        eq(g3.vis, 2, "the third entry's stars Hidden") eq(g2.vis, 0, "none at the second entry's star address")
        same(said, {"equip: an entry's kept Images dropped: the entry or an Image is no longer the widget walked "
            .. '(review of 3c50eee8)'}, 'one line a Lua load')
    end,
    -- Review of 3c50eee8: the entries' kept Images, grade stars and Hidden stars end with the list (stop: coop off; a
    -- new pause menu runs the same forget). A new entry at the address of one freed with the old menu then hides its
    -- own stars, never the widget now at the old star's address. One line a Lua load.
    a_stop_drops_the_entries_kept_images_and_stars = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock = function() return t end
        local good, why = pcall(function()
            F.reset()
            List.dropped_said = nil
            local p = F.page({items = sb(2, 9), focused = 5})
            local l, spy = make(p, {pass = function() return pass end,
                rows = function() return {{id = 'custom:cindy', text = 'Cindy'}} end})
            local function read(n) for _ = 1, n do pass = pass + 1; t = t + 0.05; l.tick() end end
            read(3)
            eq(ours(p.lv), 1)
            local function entry(item, at)
                local grade = F.panel('Image_Grade')
                grade.Brush = {ResourceObject = F.obj('grade_3')}
                local root = F.panel('Overlay')
                root:AddChild(grade)
                local e = F.obj('Entry', {item = item, IsHovered = function() return false end,
                    WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
                if at then e.GetAddress = at.GetAddress end
                return e, grade
            end
            local e3, g3 = entry(p.lv.items[3])
            function p.lv:GetDisplayedEntryWidgets() return {e3} end
            read(2)
            eq(g3.vis, 2, "our row's stars Hidden")
            ok(next(List.IMAGES) and next(List.GRADES) and next(List.STARS), 'kept')
            l.stop()
            eq(next(List.IMAGES), nil, 'Images dropped') eq(next(List.GRADES), nil, 'grade stars dropped')
            eq(next(List.STARS), nil, 'Hidden stars dropped')
            local log = table.concat(spy.logs, ' | ')
            ok(log:find("equip: the entries' kept Images and Hidden stars dropped with the list (review of 3c50eee8)",
                1, true), log)
            -- The next menu: another widget at the old star's address, a new entry at the old entry's.
            g3.GetFullName = function() return 'TextBlock /Engine/Transient.Other' end
            g3.vis = 0
            local en, gn = entry(nil, e3)
            List.stars(en, true)
            eq(gn.vis, 2, "the new entry's stars Hidden") eq(g3.vis, 0, 'none at the old address')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    -- Review of 45a0ec38: a remade grade record drops what List.STARS kept at its Images' addresses. An Image we Hid
    -- (List.STARS at its address 0) was freed. SB's new grade Image at that address reads Hidden: the hide skips it.
    -- SB's row in the entry later keeps it Hidden. The 0 kept for the freed Image is never given to it.
    a_remade_grade_record_drops_the_visibility_kept_at_its_images = function()
        local grade = F.panel('Image_Grade')
        grade.Brush = {ResourceObject = F.obj('grade_3')}
        grade.vis = 2 -- SB's own Hidden stars.
        local root = F.panel('Overlay')
        root:AddChild(grade)
        local e = F.obj('Entry', {WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
        List.STARS[grade.GetAddress()] = 0 -- Kept for the freed Image at this address.
        local n, found = List.stars(e, true)
        eq(n, 0, 'already Hidden: none changed') eq(found, 1)
        eq(List.STARS[grade.GetAddress()], nil, "the freed Image's visibility dropped")
        List.stars(e, false)
        eq(grade.vis, 2, "SB's row keeps its Hidden stars")
    end,
    -- B19 (world comrades check of 111755e4): Lily's Clothes opened on SB's Rainy Day (its Equipped badge, the studio
    -- on it) while the closet dressed Lily in Cindy; Space on a CNS row did not move the badge. The comrade's closet
    -- outfit is the worn one: our row badged, SB's badge off, the list opens on our row (once a list open); a mark
    -- moves the badge at once (the drawn entries made again); the closet outfit off gives SB's badge back.
    -- Stars: an entry's first walk costs (2 to 4 ms in game, 3 ms here): the next entry waits for the next read once
    -- the time so far and the last walk reach List.BUDGET; the next reads go on, still ones too.
    the_star_walks_spread_over_reads = function()
        local clock, t, pass = List.clock, 0, 0
        List.clock, List.BUDGET = function() return t end, BUDGET
        local good, why = pcall(function()
            F.reset()
            local p = F.page({items = sb(1, 9), focused = 5})
            local l = List.new({master = function() return p.master end, log = function() end,
                pass = function() return pass end, rows = function() return F.rows(5) end})
            local function read(still) pass = pass + 1; t = t + 0.05; l.tick(still) end
            read() read()
            eq(ours(p.lv), 5)
            local grades, shown = {}, {}
            for i = 2, 6 do
                local grade = F.panel('Image_Grade')
                grade.Brush = {ResourceObject = F.obj('grade_3')}
                local root = F.panel('Overlay')
                root:AddChild(grade)
                local count = root.GetChildrenCount
                function root:GetChildrenCount() t = t + 0.003; return count(self) end -- A walk's cost.
                grades[#grades + 1] = grade
                shown[#shown + 1] = F.obj('Entry', {item = p.lv.items[i], IsHovered = function() return false end,
                    WidgetTree = F.obj('WidgetTree', {RootWidget = root})})
            end
            function p.lv:GetDisplayedEntryWidgets() return shown end
            local function hidden() local n = 0 for _, g in ipairs(grades) do if g.vis == 2 then n = n + 1 end end return n end
            read()
            eq(hidden(), 1, 'one walk a read')
            for _ = 1, 10 do read(true) end
            eq(hidden(), 5, 'the still reads go on')
        end)
        List.clock, List.BUDGET = clock, math.huge
        if not good then error(why, 0) end
    end,
    a_comrade_list_opens_on_its_worn_closet_outfit = function()
        F.reset()
        local items = sb(3, 9)
        items[2].Equiped = true
        local p = F.page({items = items, focused = 5})
        local rows = {{id = 'custom:a', text = 'A', fit = 'a'}, {id = 'custom:b', text = 'B', fit = 'b', worn = true}}
        local l, spy = make(p, {rows = function() return rows end})
        eq(l.tick(), 'lily')
        local a, b = p.lv.items[4], p.lv.items[5]
        eq(b.Equiped, true, 'our worn row badged at the fill')
        eq(l.worn_alias(), 'BS_1', "SB's badge before the aim")
        eq(l.aim('b'), true, "SB's badge changed")
        eq(items[2].Equiped, false, "SB's badge off") eq(b.Equiped, true) eq(l.worn_alias(), nil)
        eq(p.lv.sel, b, 'the list opens on our row') eq(p.lv.scrolled, b, 'scrolled into view')
        ok(F.count('RegenerateAllEntries') >= 1, 'drawn again')
        ok(table.concat(spy.logs, ' | '):find("lily list opens on the worn b row, SB's BS_1 badge off", 1, true),
            table.concat(spy.logs, ' | '))
        p.lv.sel = nil
        eq(l.aim('b'), false, 'once a list open') eq(p.lv.sel, nil)
        local before = F.count('RegenerateAllEntries')
        eq(l.mark('Equiped', function(r) return r.fit == 'a' end), false, "SB's badge stays off")
        eq(a.Equiped, true) eq(b.Equiped, false, 'the badge moved') eq(items[2].Equiped, false)
        eq(F.count('RegenerateAllEntries'), before + 1, 'the moved badge drawn at once')
        eq(l.mark('Equiped', function() return false end), true, 'the closet outfit off')
        eq(items[2].Equiped, true, "SB's badge back") eq(l.worn_alias(), 'BS_1')
        eq(l.aim(nil), false, 'nothing taken off: nothing to give back')
        -- LB/RB to Adam's Clothes in the same list: it opens on his own worn row.
        local adam = sb(3, 10)
        p.lv.items, p.lv.sel = adam, nil
        eq(l.tick(), 'adam')
        eq(l.aim('b'), false, 'no SB badge on his list') eq(p.lv.sel, p.lv.items[5], 'his list opens on his worn row')
    end,
    -- Review of 8e457337 (perf): an idle aim (aimed, marked) reads no full name; a fit with no row reads none either.
    an_idle_aim_reads_no_full_name = function()
        F.reset()
        local items = sb(3, 9)
        items[2].Equiped = true
        local p = F.page({items = items, focused = 5})
        local l = make(p, {rows = function() return {{id = 'custom:a', text = 'A', fit = 'a'},
            {id = 'custom:b', text = 'B', fit = 'b'}} end})
        eq(l.tick(), 'lily')
        eq(l.aim('b'), true)
        local n = 0
        for _, x in ipairs(p.lv.items) do
            local get = x.GetFullName
            x.GetFullName = function(...) n = n + 1; return get(...) end
        end
        eq(l.aim('b'), false) eq(l.aim('b'), false)
        eq(n, 0, 'no full name on an idle aim')
        l.forget()
        eq(l.tick(), 'lily')
        n = 0
        eq(l.aim('none'), false, 'no row of that fit')
        eq(n, 0, 'no full name a row')
    end,
    -- Review of 8e457337: aim took SB's badge off; SB's refill brings fresh rows with SB's badge. While that fill runs
    -- the list settles (the page reads no SB equip); the filled list's aim takes the badge off again. Another kind's
    -- list does not settle on the last list's badge.
    a_comrade_list_settles_while_a_refill_runs = function()
        List.CHUNK = 1
        local good, why = pcall(function()
            F.reset()
            local items = sb(3, 9)
            items[2].Equiped = true
            local p = F.page({items = items, focused = 5})
            local rows = {{id = 'custom:a', text = 'A', fit = 'a'}, {id = 'custom:b', text = 'B', fit = 'b'}}
            local l = make(p, {rows = function() return rows end})
            eq(l.tick(), 'lily')
            while l.filling() do l.fill_step() end
            eq(l.settling(), false, 'nothing taken off yet')
            eq(l.aim('b'), true) eq(l.worn_alias(), nil)
            local fresh = sb(3, 9)
            fresh[2].Equiped = true
            p.lv.items = fresh -- SB's refill: its badge back, our rows gone.
            eq(l.tick(), 'lily') eq(l.filling(), true)
            eq(l.worn_alias(), 'BS_1', "SB's badge back meanwhile") eq(l.settling(), true, 'settles while it fills')
            eq(l.aim('b'), false, 'no aim before the fill ends')
            while l.filling() do l.fill_step() end
            eq(l.aim('b'), true, 'the filled list: badge off again') eq(fresh[2].Equiped, false)
            eq(l.settling(), false)
            p.lv.items = sb(3, 10)
            eq(l.tick(), 'adam') eq(l.settling(), false, "Lily's badge is not Adam's list's")
        end)
        List.CHUNK = math.huge
        if not good then error(why, 0) end
    end,
    -- B19: EVE's Nano Suit list keeps SB's badge (SB's suit stays worn under the closet outfit); aim is for comrades.
    the_nano_suit_list_keeps_sbs_badge = function()
        F.reset()
        local items = sb(3)
        items[2].Equiped = true
        local p = F.page({items = items, focused = 1})
        local l = make(p, {rows = function() return {{id = 'custom:b', text = 'B', fit = 'b'}} end})
        eq(l.tick(), 'suit')
        eq(l.aim('b'), false) eq(p.lv.sel, nil)
        eq(l.mark('Equiped', function(r) return r.fit == 'b' end), false)
        eq(p.lv.items[4].Equiped, true) eq(items[2].Equiped, true, "SB's badge stays")
    end,
    a_new_master_forgets_with_no_call = function()
        F.reset()
        local p = F.page({items = sb(48), focused = 1})
        local q = F.page({items = sb(48), focused = 1})
        local now = p
        local l = List.new({master = function() return now.master end, log = function() end,
            rows = function() return F.rows(2) end})
        l.tick()
        F.free(p.lv)
        now = q
        F.reset()
        eq(l.tick(), 'suit') eq(F.touched, 0) eq(#q.lv.items, 50)
    end,
    our_rows_take_the_icon_text_and_marks = function()
        F.reset()
        local p = F.page({items = sb(2), focused = 1})
        local l = make(p, {icon = function(row) return row.id == 'x' and "Texture2D'/T.T'" or nil end,
            rows = function() return {{id = 'x', text = 'X', fav = true, worn = true}, {id = 'y', text = 'Y'}} end})
        l.tick()
        local x, y = p.lv.items[3], p.lv.items[4]
        eq(x.IconAssetPath, "Texture2D'/T.T'") eq(x.bFavorites, true) eq(x.Equiped, true) eq(x.ItemName, 'X')
        eq(y.IconAssetPath, p.lv.items[1].IconAssetPath, 'no icon: SB\'s first row\'s kept')
        eq(y.bFavorites, false) eq(y.Equiped, false)
    end,
    -- Perf round, feature 3: our rows' icons load for the drawn rows and List.AHEAD past the last drawn one only, at
    -- the fill and at each scroll; a drawn row that got its icon late has the entries made again.
    icons_load_for_drawn_rows_and_one_page_ahead = function()
        F.reset()
        local p = F.page({items = sb(20), focused = 1})
        p.lv.shown = 5 -- SB's first five rows drawn
        local asked = {}
        local l = make(p, {n = 30, icon = function(row) asked[#asked + 1] = row.id; return "Texture2D'/I.I'" end})
        l.tick()
        eq(ours(p.lv), 30, 'every row of ours added') eq(#asked, 0, 'none drawn or one page near: no icon read')
        p.lv.first = 15 -- drawn 15..19: our first rows (20..) are within one page
        l.tick()
        eq(#asked, List.AHEAD, 'one page ahead') eq(F.count('RegenerateAllEntries'), 0, 'none of them drawn yet')
        eq(p.lv.items[21].IconAssetPath, "Texture2D'/I.I'", 'the first of ours has its icon')
        p.lv.first = 45 -- a jump to the end: rows 45..49 drawn, their icons late
        l.tick()
        eq(#asked, 30, 'every row read once')
        -- Perf round 8: the entries are made again at the next read, with no icon read in it.
        eq(F.count('RegenerateAllEntries'), 0, 'not in the tick of the reads')
        l.tick()
        eq(#asked, 30, 'no row read twice') eq(F.count('RegenerateAllEntries'), 1, 'the drawn entries made again')
        l.tick()
        eq(F.count('RegenerateAllEntries'), 1, 'once')
    end,
    -- Perf round 17 (run34: 17-21 ms passes as a list opened: an icon import on top of the open's reads): the icon
    -- reads wait for a pass with room, List.ROOM_WAIT reads in a row at most.
    icon_reads_wait_for_a_pass_with_room = function()
        F.reset()
        List.room_said = nil
        local p = F.page({items = sb(3), focused = 1})
        local asked, room = {}, false
        local l, spy = make(p, {n = 3, room = function() return room end,
            icon = function(row) asked[#asked + 1] = row.id; return "Texture2D'/I.I'" end})
        l.tick()
        eq(ours(p.lv), 3, 'the fill ran') eq(#asked, 0, 'a busy pass: no icon read')
        l.tick()
        eq(#asked, 0, 'still busy')
        room = true
        l.tick()
        eq(#asked, 3, 'a pass with room: the icons read')
        eq(#(function()
            local out = {}
            for _, m in ipairs(spy.logs) do if m:find('wait for a pass with room', 1, true) then out[#out + 1] = m end end
            return out
        end)(), 1, 'one line a Lua load')
        -- Busy for good: the icons all the same after List.ROOM_WAIT reads.
        F.reset()
        local q = F.page({items = sb(3), focused = 1})
        local n = 0
        local m = make(q, {n = 3, room = function() return false end, icon = function() n = n + 1; return "Texture2D'/I.I'" end})
        for _ = 1, List.ROOM_WAIT + 2 do m.tick() end
        ok(n >= 1, 'read after List.ROOM_WAIT busy reads')
    end,
    -- Perf round 8 (run22: list 47 ms, the fill's icon reads and a redraw in one pass): the icon reads stop at
    -- closet/pace.lua's budget and go on at the next read; no read makes the entries again in its own call.
    -- Perf round 8 (run22: list 0.5 KB a pass idle): the master and SB's ListView are read by full name at most once
    -- a List.NAMED s; a new master (another address) is seen at the next read.
    full_names_once_a_named_span = function()
        F.reset()
        local now, clock = 0, List.clock
        List.clock = function() return now end
        local good, why = pcall(function()
            local p = F.page({items = sb(3), focused = 1})
            local l = make(p, {n = 2})
            l.tick()
            local n = 0
            for _, w in ipairs({p.master, p.lv}) do
                local get = w.GetFullName
                w.GetFullName = function(...) n = n + 1; return get(...) end
            end
            for _ = 1, 5 do now = now + 0.01; l.tick() end
            eq(n, 0, 'no full name inside the span')
            now = now + List.NAMED
            l.tick()
            eq(n, 2, 'each once after it')
            local at = p.master.GetAddress() + 1000
            p.master.GetAddress = function() return at end
            p.master.GetFullName = function() n = n + 1; return 'Class WB_GameMenu_Master_C_2' end
            now = now + 0.01
            l.tick()
            eq(n, 3, 'a new master: its name at once')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
    icon_reads_stop_at_the_budget = function()
        F.reset()
        local Pace = require('closet.pace')
        local now, clock = 0, List.clock
        List.clock = function() return now end
        local good, why = pcall(function()
            local p = F.page({items = sb(2), focused = 1})
            p.lv.shown = 10
            local asked = 0
            local l = make(p, {n = 12, icon = function()
                asked = asked + 1; now = now + Pace.BUDGET / 3; return "Texture2D'/I.I'" end})
            local ticks, drawn = 0, false
            repeat
                local a0, r0 = asked, F.count('RegenerateAllEntries')
                l.tick()
                ticks = ticks + 1
                local n, d = asked - a0, F.count('RegenerateAllEntries') - r0
                ok(n <= 3, 'at most the budget of icons a read: ' .. n)
                ok(not (n > 0 and d > 0), 'no read takes icons and draws')
                if d > 0 then drawn = true end
            until drawn or ticks > 20
            ok(drawn, 'the drawn entries made again') eq(asked, 12, 'every row read once')
        end)
        List.clock = clock
        if not good then error(why, 0) end
    end,
})
