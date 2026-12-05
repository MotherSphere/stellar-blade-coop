-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Our Exterior buttons (closet/equip/buttons.lua) over fakes of the Equipment page (tests/lua/closet/equip/fakes.lua):
-- Presets always first, the regions with pieces (Body while there are shape rows), each button is made once, two to a
-- row at SB's size (SB's SizeBox_0 without overrides) or four to a row at half SB's tile (the copy's own SizeBox_0,
-- no box of ours around it), between SB's Exterior rows and its Comrades title with SB's slot values, its glyph on
-- the icon Image told apart in SB's buttons; made again on a rebuilt menu, a freed row is never read, stop takes them out.
local run = dofile('tests/lua/closet/run.lua')
local F = dofile('tests/lua/closet/equip/fakes.lua')
local Fits = require('closet.fits')
local Slots = require('closet.slots')
local Model = require('closet.ui.model')
local Buttons = require('closet.equip.buttons')
Buttons.SPREAD = false -- Every build step in one tick (a_build_is_spread_one_tile_a_tick checks the spread).

local function fit(slot, name, origin)
    return {Outfit = name, Pack = 'p', Origin = origin or 'custom', Slot = slot, Mesh = '/Game/M.M', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end
local function model() return Model.new({slots = Slots, fits = Fits, installed = function() return true end}) end
local PC = F.obj('PlayerController')
local TEX = F.obj('Texture2D')
F.paths['/T/glyph'] = TEX
-- VerticalBox_0's children by name.
local function names(vb) local out = {} for i, c in ipairs(vb.children) do out[i] = c:GetFName() end return out end
-- The line of SB's SizeBox_0 without overrides (the fakes' default): our buttons at SB's size.
local BIG = "equip buttons: SB's SizeBox_0 in WB_Equip_LookButton3 has no width and height override: ours at SB's size, "
    .. '2 to a row'
-- A SizeBox_0 whose setters are kept on it (SB's copy holds one).
local function size_box()
    local w = F.panel('SizeBox_0')
    function w:SetWidthOverride(v) F.call('SetWidthOverride'); self.wo = v end
    function w:SetHeightOverride(v) F.call('SetHeightOverride'); self.ho = v end
    return w
end
-- Wrappers of ours would be made from these classes: none must be (the arrows and the hover lost them in game).
F.paths['/Script/UMG.SizeBox'] = F.class('SizeBox')
F.paths['/Script/UMG.ScaleBox'] = F.class('ScaleBox')
-- SB's LookButton3 with a SizeBox_0 of W by H (overrides on) and slot padding left and right.
local function sized(p, W, H, left, right)
    p.buttons[3].SizeBox_0 = F.obj('SizeBox_0', {bOverride_WidthOverride = true, bOverride_HeightOverride = true,
        WidthOverride = W, HeightOverride = H})
    p.buttons[3].Slot = F.obj('Slot', {Padding = {Left = left, Top = 0, Right = right, Bottom = 0},
        HorizontalAlignment = 0, VerticalAlignment = 0, Size = {Value = 1, SizeRule = 0}})
end
local function make(p, ids)
    local spy = {logs = {}}
    local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
        glyph = function(id) spy.glyph = id; return "Texture2D'/T/glyph'" end, controller = function() return PC end,
        log = function(m) spy.logs[#spy.logs + 1] = m end})
    return b, spy
end

return run('buttons', {
    -- Measured in game (buttons 0.3 KB and f_focus 3.4 KB a pass idle): a kept widget's full name (a new string)
    -- is checked at most once a second; its address and IsValid every pass.
    full_names_are_checked_once_a_second = function()
        ok(Buttons.NAMED >= 1, 'Buttons.NAMED ' .. Buttons.NAMED)
    end,
    -- In game WB_Equip_MainTab's VerticalBox_0 and LookButton1 are not its properties: found in its own WidgetTree
    -- (Overlay_MainTab > VerticalBox_0) by a walk.
    found_by_a_walk_of_the_tab_strip = function()
        F.reset()
        local p = F.page({})
        local vb = p.main.VerticalBox_0
        p.main.VerticalBox_0, p.main.WB_Equip_LookButton1, p.main.WB_Equip_LookButton3 = nil, nil, nil
        local overlay = F.panel('Overlay_MainTab')
        overlay.children[1] = vb
        p.main.WidgetTree = F.obj('WidgetTree', {RootWidget = overlay})
        F.reset()
        local b = make(p, {'head'})
        b.tick()
        eq(F.count('Create'), 1) eq(#vb.children, 7, "SB's six and our row")
    end,
    -- Measured in game (a build's first tick 13-17 ms): with no name of the tab a property, one walk of the tab's
    -- own tree finds VerticalBox_0, the Comrades title and SB's seven tiles (a walk a name went through every SB tile's
    -- tree on its way); one line says what it found.
    the_tab_names_are_found_in_one_walk = function()
        F.reset()
        local p = F.page({})
        local vb = p.main.VerticalBox_0
        p.main.VerticalBox_0 = nil
        for i = 1, 7 do p.main['WB_Equip_LookButton' .. i] = nil end
        local overlay = F.panel('Overlay_MainTab')
        overlay.children[1] = vb
        local walks, at = 0, overlay.GetChildAt
        function overlay:GetChildAt(i) if i == 0 then walks = walks + 1 end return at(self, i) end
        p.main.WidgetTree = F.obj('WidgetTree', {RootWidget = overlay})
        p.buttons[5].bLocked = true
        local b, spy = make(p, {'head'})
        b.tick()
        eq(F.count('Create'), 1) eq(walks, 1, 'one walk of the tab')
        eq(p.buttons[5].bLocked, false, 'Lily found: unlocked')
        eq(p.buttons[4].nav[Buttons.DIR.Right], p.buttons[5], 'the Comrades moves set')
        local line = nil
        for _, m in ipairs(spy.logs) do if m:find('^equip buttons: one walk of') then line = m end end
        eq(line, 'equip buttons: one walk of WB_Equip_MainTab (16 widgets) found VerticalBox_0, WB_Equip_LookButton1, '
            .. 'WB_Equip_LookButton2, WB_Equip_LookButton3, WB_Equip_LookButton7, HB_Patrner_Title, '
            .. 'WB_Equip_LookButton4, WB_Equip_LookButton5, WB_Equip_LookButton6')
    end,
    -- Measured in game (first tick 13-17 ms with the unlock and a walk for the Comrades title; SB's moves above
    -- 11.0 ms with another): the first tick reads no SB tile's tree. A build reads LookButton1's tree twice: its inner
    -- Buttons (its unlock, a step after the first tick) and its Images (the icon name).
    the_first_tick_reads_no_sb_tile_tree = function()
        F.reset()
        local p = F.page({})
        local lb1, reads = p.buttons[1], 0
        local tree = lb1.WidgetTree
        lb1.WidgetTree = nil
        setmetatable(lb1, {__index = function(_, k) if k == 'WidgetTree' then reads = reads + 1; return tree end end})
        p.buttons[5].bLocked = true
        local b = make(p, {'presets', 'head', 'body'})
        Buttons.SPREAD = true
        local good, why = pcall(function()
            b.tick()
            eq(reads, 0, "the first tick: no read of LookButton1's tree")
            eq(p.buttons[5].bLocked, true, 'the first tick unlocks nothing')
            local ticks = 1
            repeat b.tick(); ticks = ticks + 1 until not b.building() or ticks > 60
            eq(b.building(), false, 'built')
        end)
        Buttons.SPREAD = false
        if not good then error(why, 0) end
        eq(reads, 2, "LookButton1's tree: its inner Buttons and its Images")
        eq(p.buttons[5].bLocked, false, 'unlocked in a later step')
    end,
    each_missing_piece_is_logged_by_name = function()
        F.reset()
        local p = F.page({})
        p.main.VerticalBox_0, p.main.WB_Equip_LookButton1 = nil, nil
        local now = 0
        local logs = {}
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'head'} end,
            controller = function() return nil end, clock = function() return now end,
            log = function(m) logs[#logs + 1] = m end})
        b.tick() b.tick()
        same(logs, {'equip buttons: no VerticalBox_0, WB_Equip_LookButton1, the player controller'})
    end,
    the_controller_falls_back_to_find_first_of_then_the_owning_player = function()
        F.reset()
        local p = F.page({})
        package.loaded.UEHelpers = {GetPlayerController = function() return nil end}
        local first = PC
        FindFirstOf = function(c) if c == 'PlayerController' then return first end end
        local good, why = pcall(function()
            local b = Buttons.new({master = function() return p.master end, shown = function() return {'head'} end})
            b.tick() eq(F.count('Create'), 1, 'FindFirstOf')
            first = nil
            p.master.GetOwningPlayer = function() return PC end
            local q = F.page({})
            q.master.GetOwningPlayer = function() return PC end
            local c = Buttons.new({master = function() return q.master end, shown = function() return {'head'} end})
            c.tick() eq(F.count('Create'), 2, 'the owning player')
        end)
        FindFirstOf, package.loaded.UEHelpers = nil, nil
        if not good then error(why, 0) end
    end,
    a_tab_change_keeps_the_buttons = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick() b.forget() b.tick() b.forget() b.tick()
        eq(F.count('Create'), 2) eq(#p.main.VerticalBox_0.children, 7, 'one row of ours')
    end,
    shown_hides_empty_regions = function()
        local shape = {rows = function() return {'Breasts'} end}
        -- No pack: the stock eyes (Head) and the shape rows (Body). Stock hairs never show Head.
        Fits.BY_ID, Fits.PACKS = {}, {['SB.eyes'] = fit('Eyes', 'Eyes', 'original'),
            ['SB.hair'] = fit('Hair', 'Hair', 'original')}
        same(Buttons.shown(model(), Slots, shape), {'presets', 'head', 'body'})
        Fits.PACKS = {['SB.hair'] = fit('Hair', 'Hair', 'original')}
        same(Buttons.shown(model(), Slots, shape), {'presets', 'body'}, 'a hair alone shows no Head')
        Fits.PACKS['SB.eyes'] = fit('Eyes', 'Eyes', 'original')
        Fits.BY_ID.top = {Outfit = 'Top', Pack = 'p', Origin = 'custom', Slot = 'FullOutfit', Mesh = '/Game/T.T',
            Pieces = {{Slot = 'Chest', Name = 'Top'}}} -- A hand fit with a piece map: its pieces have slots.
        same(Buttons.shown(model(), Slots, shape), {'presets', 'head', 'torso', 'body'}, 'a Torso piece adds torso')
        same(Buttons.shown(model(), Slots, {rows = function() return {} end}), {'presets', 'head', 'torso'},
            'no shape row')
        Fits.BY_ID, Fits.PACKS = {}, {}
        same(Buttons.shown(model(), Slots, {rows = function() return {} end}), {'presets'},
            'no region content: Presets alone (the home of presets)')
        Fits.BY_ID, Fits.PACKS = {}, nil
    end,
    head_has_no_hair_or_earring = function()
        same(Buttons.slots('head', Slots), {'Face', 'Eyes', 'Glasses', 'Headwear', 'Mask'})
    end,
    -- Measured in game (buttons 199 ms in one pass): a build makes at most one tile a tick, in id order. It ends
    -- with the same tiles, rows and moves as a build in one tick. building() answers while it runs.
    a_build_is_spread_one_tile_a_tick = function()
        local ids = {'presets', 'head', 'torso', 'arms', 'legs', 'body'}
        F.reset()
        local q = F.page({})
        local one = make(q, ids)
        one.tick()
        local whole = {}
        for _, c in ipairs(F.calls) do if c:find('explicit$') or c:find('^AddChild') then whole[#whole + 1] = c end end
        eq(#whole > 10, true, 'the one-tick build: rows and moves logged')
        Buttons.SPREAD = true
        local good, why = pcall(function()
            F.reset()
            local p = F.page({})
            local b, spy = make(p, ids)
            local ticks, most, moves, ours_most, ours_ticks = 0, 0, 0, 0, 0
            repeat
                local before, calls = F.count('Create'), #F.calls
                b.tick()
                ticks = ticks + 1
                most = math.max(most, F.count('Create') - before)
                -- Measured in game (our moves 41 ms in one step): our moves one tile a tick (ticks 33 to 38, perf
                -- After the icon name, SB's seven tiles unlocked one a tick, each tile over three ticks, SB's
                -- rows around ours, then SB's moves one SB tile a tick, two above and two below); a tile has 4 moves at
                -- most (no inner Button in the fakes).
                if ticks >= 33 and ticks <= 38 then
                    local n = 0
                    for i = calls + 1, #F.calls do if F.calls[i] == 'WB_Equip_LookButton_C explicit' then n = n + 1 end end
                    ours_most = math.max(ours_most, n)
                    if n > 0 then ours_ticks = ours_ticks + 1 end
                end
                -- Measured in game (Comrades moves 135 ms in one step): after SB's moves and ours (tick 38) and the
                -- Comrades rows read (tick 39), one Comrades move a tick: its tile and its inner Buttons.
                if ticks == 39 then
                    for i = calls + 1, #F.calls do ok(not F.calls[i]:find('explicit$'), 'the rows read: no move') end
                end
                if ticks > 39 then
                    local n = 0
                    for i = calls + 1, #F.calls do if F.calls[i]:find('explicit$') then n = n + 1 end end
                    moves = math.max(moves, n)
                end
                -- The first tick takes SB's Comrades rows out and puts them back after ours (the finds and our
                -- rows), as the build in one tick did; no tile yet.
                if ticks == 1 then
                    local out = 0
                    for _, c in ipairs(F.calls) do if c:find('^RemoveChild') then out = out + 1 end end
                    eq(out > 0, true, 'first tick: the Comrades rows taken out')
                    eq(F.count('Create'), 0, 'first tick: no tile')
                end
            until not b.building() or ticks > 50
            eq(most, 1, 'no tick creates more than one tile')
            eq(moves, 1, "one Comrades move a tick (the fakes' Comrades tiles have no inner Button)")
            eq(ours_ticks, 6, 'our moves over six ticks') ok(ours_most <= 4, 'one tile a tick: ' .. ours_most)
            -- Review of c0d66a87: one line at the build's end names its slowest step.
            local said = 0
            for _, m in ipairs(spy.logs) do
                if m:find('^equip buttons: build of 6 tiles in 45 steps, [%d.]+ ms, first tick [%d.]+ ms, slowest step ') then
                    said = said + 1
                end
            end
            eq(said, 1, 'one build line')
            eq(F.count('Create'), 6, 'all six tiles') eq(ticks, 44, "finds and rows, then icon, seven unlocks, six tiles "
                .. "in three ticks each, SB's rows around ours, SB's moves from two tiles above and two below, our six "
                .. "tiles' moves, the Comrades rows, five Comrades moves")
            local got = {}
            for _, c in ipairs(F.calls) do if c:find('explicit$') or c:find('^AddChild') then got[#got + 1] = c end end
            same(got, whole, 'the same rows and moves as a build in one tick')
            F.reset() b.tick() eq(F.count('Create'), 0, 'built: no tile made again')
        end)
        Buttons.SPREAD = false
        if not good then error(why, 0) end
    end,
    -- Measured in game (tile steps 11-14 ms, the first Comrades step 80 ms): over a clock that charges each engine
    -- call (Create 7 ms and SetBrushFromTexture 3,'s tile step split as guessed; SetNavigationRuleExplicit 1.1,
    -- 's 41 ms for our six tiles' moves; any other logged call 0.1), every tick of a spread build stays under
    -- 8 ms. Measured in game ('slowest step tile 1 glyph 13.0 ms'): the glyph's texture (o.glyph, a 256x256 PNG
    -- import the first time a Lua load,'s 96 framed icons in 387 ms) charged 5 ms: its own step.
    a_spread_build_tick_stays_under_8_ms = function()
        local ids = {'presets', 'head', 'torso', 'arms', 'legs', 'body'}
        Buttons.SPREAD = true
        local good, why = pcall(function()
            F.reset()
            local now = 0
            local function charge(c)
                now = now + (c == 'Create' and 0.007 or c:find('^SetBrushFromTexture') and 0.003
                    or c:find('explicit$') and 0.0011 or 0.0001)
            end
            F.calls = setmetatable({}, {__newindex = function(t, k, v) rawset(t, k, v); charge(v) end})
            local p = F.page({})
            local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
                glyph = function() now = now + 0.005; return "Texture2D'/T/glyph'" end,
                controller = function() return PC end, clock = function() return now end, log = function() end})
            local ticks, worst, at = 0, 0, 0
            repeat
                local t0 = now
                b.tick()
                ticks = ticks + 1
                if now - t0 > worst then worst, at = now - t0, ticks end
            until not b.building() or ticks > 60
            eq(b.building(), false, 'built')
            ok(worst < 0.008, ('tick %d took %.1f ms'):format(at, worst * 1000))
        end)
        Buttons.SPREAD = false
        F.reset()
        if not good then error(why, 0) end
    end,
    -- Measured in game (the first build's moves step took 21 ms): SB's tiles' moves and ours are steps of their
    -- own. Measured in game ('s second launch: SB's moves above 11.0 ms): one SB tile a step, with its inner Buttons.
    sbs_moves_one_tile_a_step_then_ours = function()
        local ids = {'presets', 'head', 'torso', 'arms', 'legs', 'body'}
        Buttons.SPREAD = true
        local good, why = pcall(function()
            F.reset()
            local p = F.page({})
            local b = make(p, ids)
            local function moves()
                local sb, ours, tiles = 0, 0, {}
                for _, c in ipairs(F.calls) do
                    if c:find('^WB_Equip_LookButton_C explicit$') then ours = ours + 1
                    elseif c:find('^WB_Equip_LookButton%d explicit$') then sb = sb + 1; tiles[c] = true end
                end
                return sb, ours, tiles
            end
            -- Finds and rows, icon name, seven unlocks, six tiles in three ticks each, SB's rows around ours.
            for _ = 1, 28 do b.tick() end
            eq(F.count('Create'), 6)
            local sb, ours = moves()
            eq(sb, 0) eq(ours, 0)
            local seen = {}
            for _, name in ipairs({'WB_Equip_LookButton3', 'WB_Equip_LookButton7', 'WB_Equip_LookButton4',
                    'WB_Equip_LookButton5'}) do
                b.tick()
                local _, o2, tiles = moves()
                eq(o2, 0, 'ours not yet')
                local n = 0
                for t in pairs(tiles) do if not seen[t] then n = n + 1; seen[t] = true end end
                eq(n, 1, 'one SB tile a tick') ok(tiles[name .. ' explicit'], name)
            end
            sb = moves()
            b.tick()
            local sb2
            sb2, ours = moves()
            eq(sb2, sb, "SB's not set again") ok(ours > 0, 'ours set')
        end)
        Buttons.SPREAD = false
        if not good then error(why, 0) end
    end,
    tick_adds_each_button_once = function()
        F.reset()
        local p = F.page({})
        p.sb_rows[3].Slot = F.obj('Slot', {Padding = {Left = 0, Top = 12, Right = 0, Bottom = 4},
            HorizontalAlignment = 2, VerticalAlignment = 0, Size = {Value = 1, SizeRule = 0}})
        p.comrades.Slot = F.obj('Slot', {Padding = {Left = 0, Top = 30, Right = 0, Bottom = 0},
            HorizontalAlignment = 0, VerticalAlignment = 0, Size = {Value = 1, SizeRule = 0}})
        local b, spy = make(p, {'head', 'body'})
        b.tick() b.tick()
        eq(F.count('Create'), 2, 'two buttons') eq(F.count('AddChild HorizontalBox'), 2, 'one row of two')
        local vb = p.main.VerticalBox_0
        same(names(vb), {'HB_Look_Title', 'HorizontalBox_3', 'HorizontalBox_4', 'HorizontalBox', 'HB_Patrner_Title',
            'HorizontalBox_6', 'HorizontalBox_7'}, "between Exterior and Comrades; SB's rows keep their buttons")
        eq(#p.sb_rows[3].children, 2, 'LookButton3 and 7 stay in their row')
        local box = vb.children[4]
        same(box.Slot.SetPadding_v, {Left = 0, Top = 12, Right = 0, Bottom = 4}, 'our row: LookButton3 row padding')
        eq(box.Slot.SetHorizontalAlignment_v, 1, 'our row left as SB rows sit (HAlign_Left), not the row slot 2')
        same(vb.children[5].Slot.SetPadding_v, {Left = 0, Top = 30, Right = 0, Bottom = 0},
            'Comrades keeps its padding')
        eq(box.children[1].img.tex, TEX, 'the glyph on the icon Image') eq(box.children[1].bg.tex, nil, 'not the back')
        eq(spy.glyph, 'body')
        box.children[1].focus = true
        eq(b.focused(), 'head')
        box.children[1].focus, box.children[2].hover = false, true
        eq(b.focused(), nil) eq(b.hovered(), 'body')
        -- The mouse on the inner UMG Button only (the user widget reads no hover): still our button.
        box.children[2].hover = false
        eq(b.hovered(), nil)
        box.children[1].btn.hover = true
        eq(b.hovered(), 'head', 'the inner button hovered')
        box.children[1].btn.hover = false
        b.focus('body') eq(F.count('SetUserFocus WB_Equip_LookButton_C'), 1)
    end,
    -- Review of 807ecca5: focus_seen(prev) answers our focused button as focused() does, reading our rows first and
    -- no tile while the focus is on SB's tiles.
    focus_seen_reads_the_rows_then_the_kept_tile = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick() b.tick()
        local box = p.main.VerticalBox_0.children[4]
        local tiles = 0
        for _, t in ipairs(box.children) do
            local f = t.HasKeyboardFocus
            t.HasKeyboardFocus = function(self) tiles = tiles + 1; return f(self) end
        end
        eq(b.focus_seen(nil), nil, 'no focus on ours') eq(tiles, 0, 'no tile read')
        box.children[2].focus = true
        eq(b.focus_seen(nil), 'body', 'a move onto ours seen')
        tiles = 0
        -- Measured in game (f_focus 0.5 KB a pass idle with our tile focused): no row read while it keeps it.
        local row_reads, has = 0, box.HasFocusedDescendants
        box.HasFocusedDescendants = function(...) row_reads = row_reads + 1; return has(...) end
        eq(b.focus_seen('body'), 'body', 'kept') eq(tiles, 1, 'one tile read while it keeps the focus')
        eq(row_reads, 0, 'no row read while it keeps the focus')
        box.children[2].focus, box.children[1].focus = false, true
        eq(b.focus_seen('body'), 'head', 'a move between ours seen')
        box.children[1].focus = false
        eq(b.focus_seen('head'), nil, 'back on SB')
    end,
    -- SB's suit tile named SB's worn suit over the closet's pack outfit (game check): sb_tile tells the page which of
    -- SB's own tiles is hovered (a read on hover=true, kept until the next) or focused (focus_seen's last look), nil
    -- when none; no table or string made a call.
    sb_tile_names_sbs_hovered_or_focused_tile = function()
        F.reset()
        local p = F.page({})
        -- SB's tiles read the mouse as a UserWidget does (the fakes' F.obj has no IsHovered).
        for _, t in ipairs(p.buttons) do t.IsHovered = function(self) return self.hover == true end end
        local b = make(p, {'head', 'body'})
        b.tick() b.tick()
        eq(b.sb_tile(true), nil, 'none hovered, none focused')
        p.buttons[3].hover = true
        eq(b.sb_tile(true), 'WB_Equip_LookButton3', "SB's Earring tile hovered")
        p.buttons[3].hover = false
        eq(b.sb_tile(), 'WB_Equip_LookButton3', 'no hover read: the last one stands')
        eq(b.sb_tile(true), nil, 'the mouse left it')
        p.buttons[1].btn.hover = true
        eq(b.sb_tile(true), 'WB_Equip_LookButton1', "the inner Button of SB's suit tile hovered")
        p.buttons[1].btn.hover = false
        b.sb_tile(true)
        p.focused = 5
        eq(b.focus_seen(nil), nil, 'no tile of ours')
        eq(b.sb_tile(), 'WB_Equip_LookButton5', "SB's Lily tile focused")
        p.buttons[7].hover = true
        eq(b.sb_tile(true), 'WB_Equip_LookButton7', 'the hovered tile first')
        p.buttons[7].hover = false
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 10 do b.focus_seen(nil); b.sb_tile(true); b.sb_tile() end
        local kb = (collectgarbage('count') - before) / 10
        collectgarbage('restart')
        ok(kb < 0.05, ('%.3f KB a frame'):format(kb))
        eq(b.sb_tile(), 'WB_Equip_LookButton5')
        p.focused = nil
        eq(b.focus_seen(nil), nil) eq(b.sb_tile(), nil, 'the focus left SB tiles')
    end,
    -- Review of eef0b5f0: the page's read frames ask focused() only. A move between SB's tiles then names the new
    -- tile, not the one focus_seen saw last; a focus that left SB's tiles names none.
    sb_tile_follows_a_move_between_sbs_tiles_on_read_frames = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick() b.tick()
        p.focused = 1
        eq(b.focus_seen(nil), nil, 'no tile of ours')
        eq(b.sb_tile(), 'WB_Equip_LookButton1', "SB's suit tile")
        p.focused = 2
        eq(b.focused(), nil, 'no tile of ours')
        eq(b.sb_tile(), 'WB_Equip_LookButton2', "SB's face tile, seen by focused() alone")
        eq(b.focused(), nil)
        eq(b.sb_tile(), 'WB_Equip_LookButton2', 'it keeps the focus')
        p.focused = nil
        eq(b.focused(), nil)
        eq(b.sb_tile(), nil, 'the focus left SB tiles')
    end,
    -- Review of eef0b5f0: a new menu and stop() drop SB's tile of the old menu (its widgets may be freed).
    a_new_menu_or_stop_drops_sbs_tile = function()
        F.reset()
        local p = F.page({})
        local cur = p
        local b = Buttons.new({master = function() return cur.master end, shown = function() return {'head'} end,
            controller = function() return PC end, log = function() end})
        b.tick() b.tick()
        p.focused = 1
        b.focus_seen(nil)
        eq(b.sb_tile(), 'WB_Equip_LookButton1')
        cur = F.page({})
        b.tick()
        eq(b.sb_tile(), nil, 'a new menu')
        cur.focused = 3
        b.tick() b.focus_seen(nil)
        eq(b.sb_tile(), 'WB_Equip_LookButton3', "the new menu's tile")
        b.stop()
        eq(b.sb_tile(), nil, 'stop')
    end,
    -- Measured in game (f_focus 0.9 KB a pass idle): focused() reads our rows first, no tile while the focus is on
    -- SB's tiles; a tile of ours focused is still found.
    focused_reads_no_tile_while_sb_has_the_focus = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick() b.tick()
        local box = p.main.VerticalBox_0.children[4]
        local tiles = 0
        for _, t in ipairs(box.children) do
            local f = t.HasKeyboardFocus
            t.HasKeyboardFocus = function(self) tiles = tiles + 1; return f(self) end
        end
        eq(b.focused(), nil, 'no focus on ours') eq(tiles, 0, 'no tile read')
        box.children[2].focus = true
        eq(b.focused(), 'body', 'our focused tile found')
    end,
    -- S5 (game check of 2779a9bc): under(x, y) finds our tile by its on-screen rectangle (cached geometry through
    -- SlateBlueprintLibrary's LocalToViewport, the pointer's units) with no hover read; a tile whose rectangle reads
    -- empty is no hit and says so.
    under_finds_our_tile_by_its_rectangle = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick()
        local box = p.main.VerticalBox_0.children[4]
        box.children[1].GetCachedGeometry = function() return {x = 100, y = 700, w = 70, h = 70} end
        box.children[2].GetCachedGeometry = function() return {x = 0, y = 0, w = 0, h = 0} end
        F.paths['/Script/UMG.Default__SlateBlueprintLibrary'] = F.obj('SlateBlueprintLibrary', {
            GetLocalSize = function(_, g) return {X = g.w, Y = g.h} end,
            LocalToViewport = function(_, pc, g, at, _, out)
                assert(pc == PC, 'the controller as world context')
                out.X, out.Y = g.x + at.X, g.y + at.Y
            end})
        local id, line = b.under(130, 720)
        eq(id, 'head', 'inside with no hover')
        eq(line, 'pointer 130,720; head 100,700 170,770 in; body 240,1455 388,1603 out by layout (no rect: empty '
            .. '(0,0 0,0)): head')
        id, line = b.under(180, 720)
        eq(id, nil, 'outside')
        F.paths['/Script/UMG.Default__SlateBlueprintLibrary'] = nil
    end,
    -- Review of 2414ec2c: in game the cached geometry likely reads nothing (P11). Each tile then has its cell by layout
    -- on Buttons.AT (its place in our rows): a click inside a cell opens that tile with hover 0, a click outside every
    -- cell finds none.
    under_finds_our_tile_by_its_layout_cell_without_geometry = function()
        F.reset()
        local p = F.page({})
        sized(p, 140, 140, 0, 0)
        local b = make(p, {'presets', 'head', 'torso', 'arms', 'legs'})
        b.tick()
        local V = Buttons.VIEW -- No WidgetLayoutLibrary in the fakes: this PC's viewport.
        local A = {x = Buttons.AT.x * V.w, y = Buttons.AT.y * V.h, w = Buttons.AT.w * V.h}
        local c = A.w / 4
        local id, line = b.under(A.x + c / 2, A.y + c / 2)
        eq(id, 'presets', 'first cell, hover 0')
        assert(line:find('presets %d+,%d+ %d+,%d+ in by layout %(no rect: ') ~= nil, line)
        id = b.under(A.x + c / 2, A.y + c * 1.5)
        eq(id, 'legs', 'second row, first cell')
        id = b.under(A.x + c * 1.5, A.y + c / 2)
        eq(id, 'head')
        eq((b.under(A.x + c * 3.5, A.y + c * 1.5)), nil, 'an empty cell of the second row')
        eq((b.under(A.x - 1, A.y + c / 2)), nil, 'left of the cells')
        eq((b.under(A.x + c / 2, A.y - 1)), nil, 'above the cells: SB tiles')
    end,
    -- Another resolution or DPI: the layout cells are fractions of the viewport widget's local size, the pointer's
    -- units (GetViewportWidgetGeometry, then GetLocalSize). Today's numbers on this PC's viewport; half of them on a
    -- viewport of half its size. The size is said once while it stays.
    the_layout_cell_scales_with_the_viewport = function()
        F.reset()
        local p = F.page({})
        sized(p, 140, 140, 0, 0)
        local b, spy = make(p, {'presets', 'head'})
        b.tick()
        local size = {X = 3881, Y = 2160}
        F.paths['/Script/UMG.Default__WidgetLayoutLibrary'] = F.obj('WidgetLayoutLibrary', {
            GetViewportWidgetGeometry = function(_, pc) assert(pc == PC, 'the controller'); return {view = true} end})
        F.paths['/Script/UMG.Default__SlateBlueprintLibrary'] = F.obj('SlateBlueprintLibrary', {
            GetLocalSize = function(_, g) if g.view then return size end return {X = 0, Y = 0} end,
            LocalToViewport = function(_, _, _, _, _, out) out.X, out.Y = 0, 0 end})
        local _, line = b.under(100, 1460)
        ok(line:find('presets 92,1455 166,1529 in by layout', 1, true), line)
        size = {X = 3881 / 2, Y = 1080}
        local id
        id, line = b.under(50, 730)
        eq(id, 'presets', 'half the viewport: half the cell')
        ok(line:find('presets 46,728 83,764 in by layout', 1, true), line)
        b.under(50, 730)
        local said = 0
        for _, l in ipairs(spy.logs) do if l:find('equip buttons: viewport ', 1, true) then said = said + 1 end end
        eq(said, 2, 'said at each new size only')
        ok(table.concat(spy.logs, ' | '):find('viewport 1940x1080 in pointer units', 1, true), table.concat(spy.logs, ' | '))
        -- Freed: core.unreal's found cache looks them up again in later checks.
        F.free(F.paths['/Script/UMG.Default__WidgetLayoutLibrary'])
        F.free(F.paths['/Script/UMG.Default__SlateBlueprintLibrary'])
        F.paths['/Script/UMG.Default__WidgetLayoutLibrary'] = nil
        F.paths['/Script/UMG.Default__SlateBlueprintLibrary'] = nil
    end,
    -- S5: sb_hovered reads the mouse on SB's grid only: SB's tile (or a widget inside it) hovered, never ours.
    sb_hovered_reads_sbs_tiles_only = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick()
        eq(b.sb_hovered(), false, 'nothing hovered')
        p.buttons[3].IsHovered = function() return true end
        eq(b.sb_hovered(), true, "SB's Earring tile")
        p.buttons[3].IsHovered = function() return false end
        p.buttons[1].img.hover = true
        eq(b.sb_hovered(), true, "inside SB's tile's tree")
        p.buttons[1].img.hover = false
        local box = p.main.VerticalBox_0.children[4]
        box.children[1].hover, box.hover = true, true
        eq(b.sb_hovered(), false, "our tile and row are not SB's") eq(b.hovered(), 'head')
    end,
    a_rebuilt_master_gets_them_again = function()
        F.reset()
        local p = F.page({})
        local cur = p
        local b = Buttons.new({master = function() return cur.master end, shown = function() return {'head'} end,
            controller = function() return PC end})
        b.tick()
        cur = F.page({})
        b.tick() b.tick()
        eq(F.count('Create'), 2) eq(#cur.main.VerticalBox_0.children, 7)
    end,
    a_region_that_comes_makes_the_row_again_in_order = function()
        F.reset()
        local p = F.page({})
        local ids = {'head', 'body'}
        local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
            controller = function() return PC end})
        b.tick()
        ids = {'head', 'torso', 'body'}
        b.tick()
        eq(F.count('RemoveFromParent WB_Equip_LookButton_C'), 2) eq(F.count('Create'), 5)
        same(names(p.main.VerticalBox_0), {'HB_Look_Title', 'HorizontalBox_3', 'HorizontalBox_4', 'HorizontalBox',
            'HorizontalBox', 'HB_Patrner_Title', 'HorizontalBox_6', 'HorizontalBox_7'}, 'three buttons: two rows')
    end,
    a_freed_box_is_not_touched = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head'})
        b.tick()
        local box = p.main.VerticalBox_0.children[4]
        table.remove(p.main.VerticalBox_0.children, 4) -- SB's rebuild took it out.
        F.free(box)
        F.reset()
        b.tick()
        eq(F.touched, 0) eq(F.count("Create"), 1, "made again") eq(#p.main.VerticalBox_0.children, 7)
    end,
    stop_removes_the_buttons = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'head', 'body'})
        b.tick()
        b.stop()
        eq(F.count('RemoveFromParent WB_Equip_LookButton_C'), 2) eq(F.count('RemoveFromParent HorizontalBox'), 1)
        b.tick()
        local box = p.main.VerticalBox_0.children[4]
        for _, c in ipairs(box.children) do F.free(c) end
        F.free(box)
        F.reset()
        b.stop()
        for _, c in ipairs(F.calls) do ok(c:find(' base$'), "a freed row: no call (SB's rules back only): " .. c) end
        eq(F.count('WB_Equip_LookButton3 base'), 1, "SB's live tile gets its rule back") eq(F.touched, 0)
    end,
    -- In game an Image is no UPanelWidget: UE4SS answers its GetChildrenCount with a TrivialObject, which is not
    -- callable ('buttons.lua:83: attempt to call a TrivialObject value (method GetChildrenCount)').
    a_leaf_without_children_calls_still_draws = function()
        F.reset()
        local p = F.page({})
        local trivial = setmetatable({}, {__name = 'TrivialObject'})
        local function leaf(w) w.GetChildrenCount, w.GetChildAt = trivial, trivial end
        for _, i in ipairs({1, 3}) do leaf(p.buttons[i].img) leaf(p.buttons[i].bg) end
        local made = F.BUTTON_CLASS.make
        F.BUTTON_CLASS.make = function() local w = made(); leaf(w.img); leaf(w.bg); return w end
        local good, why = pcall(function()
            local b, spy = make(p, {'head'})
            b.tick()
            eq(F.count('Create'), 1, 'the button made')
            eq(p.main.VerticalBox_0.children[4].children[1].img.tex, TEX, 'its glyph')
            same(spy.logs, {BIG})
        end)
        F.BUTTON_CLASS.make = made
        if not good then error(why, 0) end
    end,
    an_icon_not_told_apart_draws_no_glyph = function()
        F.reset()
        local p = F.page({})
        p.buttons[3].img.Brush.ResourceObject = p.buttons[1].img.Brush.ResourceObject
        local b, spy = make(p, {'head'})
        b.tick()
        eq(F.count('SetBrushFromTexture Image_Icon') + F.count('SetBrushFromTexture Image_BG'), 0, 'no glyph')
        eq(#spy.logs, 2)
        eq(spy.logs[1], BIG)
        ok(spy.logs[2]:find("no icon Image told apart in SB's buttons: Image_BG=", 1, true), spy.logs[2])
    end,
    without_the_comrades_title_the_rows_go_last = function()
        F.reset()
        local p = F.page({})
        table.remove(p.main.VerticalBox_0.children, 4)
        local b, spy = make(p, {'head'})
        b.tick()
        eq(p.main.VerticalBox_0.children[6]:GetFName(), 'HorizontalBox')
        same(spy.logs, {BIG, "equip buttons: no HB_Patrner_Title: our rows after SB's",
            "equip buttons: SB's tiles around ours: 2 above, 0 below"})
    end,
    -- Half SB's tile: w = (W - p) / 2, h = w * H / W; no override (or none read): no size guessed.
    tile_is_half_sb_width_less_padding = function()
        local t = Buttons.tile(F.obj('SizeBox_0', {bOverride_WidthOverride = true, bOverride_HeightOverride = true,
            WidthOverride = 200, HeightOverride = 240}), {pad = {Left = 6, Right = 14}})
        eq(t.w, 90) eq(t.h, 108) eq(t.p, 20)
        eq(4 * (t.w + t.p), 2 * (200 + 20), "a row of four as wide as SB's row of two")
        eq(Buttons.tile(F.obj('SizeBox_0', {bOverride_WidthOverride = false, bOverride_HeightOverride = true,
            WidthOverride = 200, HeightOverride = 240}), nil), nil, 'width override off')
        eq(Buttons.tile(nil, nil), nil, 'no SizeBox_0')
        eq(Buttons.tile(F.obj('SizeBox_0', {bOverride_WidthOverride = true, bOverride_HeightOverride = true,
            WidthOverride = 0, HeightOverride = 240}), nil), nil, 'no width')
    end,
    -- Seven ids at half size: two rows of four and three, each copy directly in our row with its own SizeBox_0 sized
    -- to the tile (no SizeBox or ScaleBox of ours: Slate's arrows and hover reach the copy as on SB's tiles), the rows
    -- right under Earring and Hair, Comrades after them; focus and hover read on the copy.
    seven_small_tiles_make_two_rows_before_comrades = function()
        F.reset()
        local p = F.page({})
        sized(p, 200, 240, 6, 14)
        local make_button = F.BUTTON_CLASS.make
        F.BUTTON_CLASS.make = function()
            local w = make_button()
            w.SizeBox_0 = size_box()
            return w
        end
        local ids = {'presets', 'head', 'torso', 'arms', 'hips', 'legs', 'body'}
        local b, spy = make(p, ids)
        b.tick()
        F.BUTTON_CLASS.make = make_button
        eq(F.count('Create'), 7) eq(F.count('AddChild HorizontalBox'), 7)
        eq(F.count('AddChild SizeBox'), 0, 'no SizeBox of ours') eq(F.count('AddChild ScaleBox'), 0, 'no ScaleBox')
        local vb = p.main.VerticalBox_0
        same(names(vb), {'HB_Look_Title', 'HorizontalBox_3', 'HorizontalBox_4', 'HorizontalBox', 'HorizontalBox',
            'HB_Patrner_Title', 'HorizontalBox_6', 'HorizontalBox_7'}, 'two rows between Earring/Hair and Comrades')
        eq(#vb.children[4].children, 4, 'four to the first row') eq(#vb.children[5].children, 3, 'three to the next')
        local btn = vb.children[4].children[1]
        eq(btn:GetFName(), 'WB_Equip_LookButton_C', 'the copy itself in the row')
        eq(btn.SizeBox_0.wo, 90) eq(btn.SizeBox_0.ho, 108)
        same(btn.Slot.SetPadding_v, {Left = 6, Top = 0, Right = 14, Bottom = 0}, "SB's button padding kept")
        eq(btn.img.tex, TEX, 'its glyph')
        btn.focus = true
        eq(b.focused(), 'presets', 'the copy reads the focus')
        btn.focus = false
        vb.children[5].children[3].hover = true
        eq(b.hovered(), 'body')
        vb.children[5].children[3].hover = false
        -- What each tile reads, for the log of a click that finds none.
        btn.focus = true
        vb.children[4].children[2].hover = true
        local info = b.info()
        eq(info:find('presets copy 0/1, button 0', 1, true) ~= nil, true, info)
        eq(info:find('head copy 1/0, button 0', 1, true) ~= nil, true, info)
        eq(select(2, info:gsub('; ', '')), 6, 'seven tiles')
        btn.focus = false
        vb.children[4].children[2].hover = false
        -- Our rows sit left like SB's (HAlign_Left 1): a short last row is not centred.
        eq(vb.children[4].Slot.SetHorizontalAlignment_v, 1) eq(vb.children[5].Slot.SetHorizontalAlignment_v, 1)
        same(spy.logs, {'equip buttons: SB tile 200x240, padding 20: ours 90x108, 4 to a row'})
        b.stop()
        eq(F.count('RemoveFromParent HorizontalBox'), 2, 'both rows out')
        same(names(vb), {'HB_Look_Title', 'HorizontalBox_3', 'HorizontalBox_4', 'HB_Patrner_Title',
            'HorizontalBox_6', 'HorizontalBox_7'})
    end,
    -- Seven tiles four to a row under Earring and Hair (2 columns), above LookButton4 and 5: each column of SB's
    -- spans two of ours; a short row clamps the column; a row's ends have no Left or Right.
    links_match_columns_both_ways = function()
        local got = {}
        for _, l in ipairs(Buttons.links(7, 4, 2, 2)) do
            got[l.from[1] .. l.from[2] .. ' ' .. l.dir] = l.to[1] .. l.to[2]
        end
        same(got, {
            ['top1 Down'] = 'ours1', ['top2 Down'] = 'ours3', ['low1 Up'] = 'ours5', ['low2 Up'] = 'ours7',
            ['ours1 Up'] = 'top1', ['ours2 Up'] = 'top1', ['ours3 Up'] = 'top2', ['ours4 Up'] = 'top2',
            ['ours1 Down'] = 'ours5', ['ours2 Down'] = 'ours6', ['ours3 Down'] = 'ours7', ['ours4 Down'] = 'ours7',
            ['ours5 Up'] = 'ours1', ['ours6 Up'] = 'ours2', ['ours7 Up'] = 'ours3',
            ['ours5 Down'] = 'low1', ['ours6 Down'] = 'low1', ['ours7 Down'] = 'low2',
            ['ours1 Right'] = 'ours2', ['ours2 Right'] = 'ours3', ['ours3 Right'] = 'ours4',
            ['ours2 Left'] = 'ours1', ['ours3 Left'] = 'ours2', ['ours4 Left'] = 'ours3',
            ['ours5 Right'] = 'ours6', ['ours6 Right'] = 'ours7', ['ours6 Left'] = 'ours5', ['ours7 Left'] = 'ours6',
        })
        got = {}
        for _, l in ipairs(Buttons.links(1, 2, 2, 2)) do
            got[l.from[1] .. l.from[2] .. ' ' .. l.dir] = l.to[1] .. l.to[2]
        end
        same(got, {['top1 Down'] = 'ours1', ['top2 Down'] = 'ours1', ['low1 Up'] = 'ours1', ['low2 Up'] = 'ours1',
            ['ours1 Up'] = 'top1', ['ours1 Down'] = 'low1'}, "one tile at SB's size")
        same(Buttons.links(0, 4, 2, 2), {}, 'no tile: no move')
    end,
    -- The pad's D-pad and stick and the keyboard's arrows are all Slate navigation: one explicit rule per direction
    -- on each tile and its inner Buttons, landing on the target's inner Button. stop gives SB's rules back: Escape as
    -- read, a Custom one as Escape (logged).
    tick_sets_explicit_moves_and_stop_gives_sb_rules_back = function()
        F.reset()
        local p = F.page({})
        p.buttons[3].Navigation = F.obj('WidgetNavigation', {Down = {Rule = 4}})
        local b, spy = make(p, {'presets', 'head', 'body'})
        b.tick()
        local row = p.main.VerticalBox_0.children[4]
        local t1, t2 = row.children[1], row.children[2]
        local U, D, L, R = Buttons.DIR.Up, Buttons.DIR.Down, Buttons.DIR.Left, Buttons.DIR.Right
        eq(U, 2) eq(D, 3) eq(L, 0) eq(R, 1)
        eq(p.buttons[3].nav[D], t1.btn, 'Earring Down: our first tile')
        eq(p.buttons[3].btn.nav[D], t1.btn, "and on Earring's inner Button (Slate asks the leaf first)")
        eq(p.buttons[7].nav[D], t2.btn, 'Hair Down: our second tile (two of ours to a row at SB size)')
        eq(t1.nav[U], p.buttons[3].btn, 'Up: back to Earring') eq(t1.btn.nav[U], p.buttons[3].btn)
        eq(t2.nav[U], p.buttons[7], 'Up to Hair (no inner Button: the tile)')
        eq(t1.nav[R], t2.btn) eq(t2.nav[L], t1.btn) eq(t1.nav[L], nil, 'a row end')
        local t3 = p.main.VerticalBox_0.children[5].children[1]
        eq(t1.nav[D], t3.btn) eq(t3.nav[U], t1.btn)
        eq(t3.nav[D], p.buttons[4], 'last row Down: Comrades') eq(p.buttons[4].nav[U], t3.btn, 'and back Up')
        eq(p.buttons[5].nav[U], t3.btn, 'the second Comrades tile: the short row clamped')
        eq(p.buttons[4].nav[R], p.buttons[5], 'Drone Right: Lily')
        eq(p.buttons[5].nav[L], p.buttons[4], 'Lily Left: Drone')
        eq(p.buttons[4].nav[D], p.buttons[6], 'Drone Down: the mask tile')
        eq(p.buttons[5].nav[D], p.buttons[6], 'Lily Down: the mask tile (only tile on that row)')
        eq(p.buttons[6].nav[U], p.buttons[4], 'the mask tile Up: Drone')
        eq(p.buttons[1].nav[D], nil, "SB's upper row untouched")
        same(spy.logs[2], 'equip buttons: SB rules before ours (not Escape): WB_Equip_LookButton3 Down 4')
        b.stop()
        eq(p.buttons[3].base[D], 0, 'the Custom rule back as Escape') eq(p.buttons[7].base[D], 0)
        eq(p.buttons[4].base[U], 0, 'Comrades Up back')
        eq(p.buttons[4].base[R], 0, 'Drone Right back') eq(p.buttons[5].base[L], 0, 'Lily Left back')
        ok(spy.logs[#spy.logs]:find('SB rule WB_Equip_LookButton3 Down 4 given back as Escape', 1, true),
            spy.logs[#spy.logs])
    end,
    -- Game check of 53f7a686: Right from Drone stayed there when Lily was locked. FUN_141dd0f00 sets
    -- bLocked through FUN_141dafb90 [V Ghidra 26123051]; FUN_143d036b0 then rejects the nav target.
    -- A later tick (the tiles already built) still clears the lock, because SB may set it again.
    -- Review of 0dacf10f: SB's Comrades tiles whose icon texture changed while our rows took their rows out and
    -- put them back get their own texture again; a texture that changes a frame later (the next step) too. The build
    -- says the counts; with no change it says so and sets no brush.
    comrades_icons_changed_by_our_rows_are_put_back = function()
        local function run_build(reset)
            F.reset()
            local p = F.page({})
            local tex = {}
            for i = 4, 6 do
                tex[i] = F.obj('Texture2D_Comrade' .. i)
                F.button_tree(p.buttons[i], tex[i])
                local img = p.buttons[i].img
                function img:SetBrushFromTexture(t) F.call('SetBrushFromTexture comrade'); self.tex = t
                    self.Brush.ResourceObject = t end
            end
            local vb = p.main.VerticalBox_0
            local add = vb.AddChild
            function vb:AddChild(c)
                local sl = add(self, c)
                -- The engine's rebuild of a tile added back: its icon reset to SB's default (Lily at once, the Drone and
                -- Adam a step later).
                if reset and c == p.sb_rows[5] then p.buttons[5].img.Brush.ResourceObject = F.TRIANGLE end
                if reset and c == p.sb_rows[6] then p.later = true end
                return sl
            end
            local b, spy = make(p, {'head'})
            Buttons.SPREAD = true
            local good, why = pcall(function()
                local ticks = 0
                repeat
                    b.tick()
                    ticks = ticks + 1
                    if p.later then
                        p.later = false
                        p.buttons[4].img.Brush.ResourceObject = F.TRIANGLE
                        p.buttons[6].img.Brush.ResourceObject = F.TRIANGLE
                    end
                until not b.building() or ticks > 50
            end)
            Buttons.SPREAD = false
            if not good then error(why, 0) end
            local line = nil
            for _, m in ipairs(spy.logs) do if m:find("^equip buttons: SB's Comrades images") then line = m end end
            return p, tex, line, spy
        end
        local p, tex, line = run_build(true)
        for i = 4, 6 do eq(p.buttons[i].img.tex, tex[i], 'LookButton' .. i .. ' has its own icon again') end
        eq(F.count('SetBrushFromTexture comrade'), 3, 'each changed icon set once')
        ok(line and line:find('3 kept, 3 put back (WB_Equip_LookButton5 Image_Icon ', 1, true), tostring(line))
        p, tex, line = run_build(false)
        eq(F.count('SetBrushFromTexture comrade'), 0, 'no change: no brush set')
        for i = 4, 6 do eq(p.buttons[i].img.Brush.ResourceObject, tex[i]) end
        eq(line, "equip buttons: SB's Comrades images through our rows: 6 kept, 0 put back")
    end,
    -- Review of 0dacf10f: the build's line says its first tick's ms (the first show's frame 1).
    the_build_line_says_the_first_tick = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local spy = {logs = {}}
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'head'} end,
            controller = function() return PC end, clock = function() now = now + 0.001; return now end,
            log = function(m) spy.logs[#spy.logs + 1] = m end})
        Buttons.SPREAD = true
        local good, why = pcall(function()
            repeat b.tick() until not b.building()
        end)
        Buttons.SPREAD = false
        if not good then error(why, 0) end
        local line = nil
        for _, m in ipairs(spy.logs) do if m:find('^equip buttons: build of') then line = m end end
        ok(line and line:find(', first tick [%d.]+ ms, slowest step ') ~= nil, tostring(line))
        local first = tonumber(line:match('first tick ([%d.]+) ms'))
        ok(first and first > 0, 'the first tick timed: ' .. tostring(first))
    end,
    a_later_tick_unlocks_a_locked_comrades_tile = function()
        F.reset()
        local p = F.page({})
        local lily = p.buttons[5]
        lily.bLocked = true
        lily.enabled = false
        function lily:GetIsEnabled() return self.enabled ~= false end
        function lily:SetIsEnabled(v) self.enabled = v == true end
        local now = 0
        local spy = {logs = {}}
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'presets', 'head'} end,
            glyph = function() return "Texture2D'/T/glyph'" end, controller = function() return PC end,
            log = function(m) spy.logs[#spy.logs + 1] = m end, clock = function() return now end})
        b.tick()
        eq(lily.bLocked, false, 'cleared on the first tick') eq(lily.enabled, true)
        lily.bLocked = true
        lily.enabled = false
        b.tick()
        eq(lily.bLocked, true, 'not read again within Buttons.UNLOCK s')
        now = now + Buttons.UNLOCK
        b.tick()
        eq(lily.bLocked, false, 'cleared again while the tiles stay') eq(lily.enabled, true)
        local said = 0
        for _, l in ipairs(spy.logs) do
            if l:find('unlocked WB_Equip_LookButton5', 1, true) then said = said + 1 end
        end
        eq(said, 1, 'one line a Lua load')
    end,
    -- Measured in game (buttons 0.3 KB a pass idle on the top screen): a still read (the page's: no input) does
    -- not unlock SB's tiles again; the next read with input does.
    a_still_tick_unlocks_nothing = function()
        F.reset()
        local p = F.page({})
        local lily = p.buttons[5]
        local now = 0
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'presets', 'head'} end,
            glyph = function() return "Texture2D'/T/glyph'" end, controller = function() return PC end,
            log = function() end, clock = function() return now end})
        b.tick()
        lily.bLocked = true
        for _ = 1, 30 do now = now + 0.1; b.tick(true) end
        eq(lily.bLocked, true, 'not unlocked on 3 s of still ticks')
        now = now + 0.1; b.tick(false)
        eq(lily.bLocked, false, 'unlocked at the next read with input')
    end,
    -- Measured in game (buttons 0.3 KB a pass idle): the master by full name at most once a Buttons.NAMED s.
    a_quiet_tick_names_the_master_once_a_span = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'presets'} end,
            glyph = function() return "Texture2D'/T/glyph'" end, controller = function() return PC end,
            clock = function() return now end})
        b.tick()
        local n, get = 0, p.master.GetFullName
        p.master.GetFullName = function(...) n = n + 1; return get(...) end
        for _ = 1, 5 do now = now + 0.01; b.tick() end
        eq(n, 0, 'no full name inside the span')
        now = now + Buttons.NAMED
        b.tick() eq(n, 1, 'once after it')
        eq(F.count('Create'), 1, 'no tile made again')
    end,
    -- Measured in game (buttons 0.3 KB a pass idle): the main tab is kept by the master's address for a
    -- Buttons.NAMED s; a quiet tick reads no WB_Equip_Set and allocates next to nothing.
    a_quiet_tick_keeps_the_main_tab = function()
        F.reset()
        local p = F.page({})
        local now = 0
        local ids = {'presets'}
        local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
            glyph = function() return "Texture2D'/T/glyph'" end, controller = function() return PC end,
            clock = function() return now end})
        b.tick() now = now + 0.01 b.tick()
        local set, reads = rawget(p.master, 'WB_Equip_Set'), 0
        p.master.WB_Equip_Set = nil
        local mt = getmetatable(p.master) or {}
        local index = mt.__index
        mt.__index = function(t, k)
            if k == 'WB_Equip_Set' then reads = reads + 1; return set end
            if type(index) == 'function' then return index(t, k) elseif index then return index[k] end
        end
        setmetatable(p.master, mt)
        collectgarbage('collect') collectgarbage('stop')
        local before = collectgarbage('count')
        for _ = 1, 10 do now = now + 0.01; b.tick() end
        local kb = (collectgarbage('count') - before) / 10
        collectgarbage('restart')
        eq(reads, 0, 'no WB_Equip_Set read inside the span')
        ok(kb < 0.2, ('%.3f KB a tick'):format(kb))
        now = now + Buttons.NAMED
        b.tick() eq(reads, 1, 'read again after it')
    end,
    -- A tick with the same tiles walks no widget tree and sets no move again; a new Comrades row does.
    a_quiet_tick_walks_nothing = function()
        F.reset()
        local p = F.page({})
        local b = make(p, {'presets', 'head', 'body'})
        b.tick()
        local counted = {}
        for _, w in ipairs({p.main, p.main.VerticalBox_0, p.buttons[4], p.buttons[5]}) do
            local get, set = w.GetFName, w.SetNavigationRuleExplicit
            w.GetFName = function(...) counted.names = (counted.names or 0) + 1; return get(...) end
            if set then
                w.SetNavigationRuleExplicit = function(...) counted.moves = (counted.moves or 0) + 1; return set(...) end
            end
        end
        for _ = 1, 3 do b.tick() end
        eq(counted.names, nil, 'no walk by name') eq(counted.moves, nil, 'no move set again')
        eq(F.count('Create'), 3, 'no button made again')
        local vb = p.main.VerticalBox_0
        vb.children[#vb.children + 1] = F.panel('HorizontalBox_8') -- SB adds a Comrades row.
        b.tick()
        ok((counted.moves or 0) > 0, 'a new Comrades row: its moves set')
    end,
    -- A kept button is checked once a closet pass (o.pass), however often focused and hovered ask. Perf
    -- By its address and IsValid; its full name at most once a Buttons.NAMED s.
    a_button_is_checked_once_a_pass = function()
        F.reset()
        local p = F.page({})
        local at, now = 1, 0
        local b = Buttons.new({master = function() return p.master end, shown = function() return {'presets'} end,
            glyph = function() return "Texture2D'/T/glyph'" end, controller = function() return PC end,
            pass = function() return at end, clock = function() return now end})
        b.tick()
        local tile = p.main.VerticalBox_0.children[4].children[1]
        tile.GetAddress = function() return 77 end
        local reads = 0
        local get = tile.GetFullName
        tile.GetFullName = function(...) reads = reads + 1; return get(...) end
        at = 2
        for _ = 1, 3 do b.focused() b.hovered() end
        eq(reads, 1, 'one read in a pass')
        -- Focused() asks the tiles only while a row of ours holds the focus; hovered() asks each.
        at = 3
        b.hovered()
        eq(reads, 1, 'a new pass inside NAMED s: the address only')
        tile.GetAddress = function() return 78 end -- Another object at this place.
        at = 4
        b.hovered()
        eq(reads, 2, 'another address: the full name read')
        at, now = 5, now + Buttons.NAMED
        b.hovered()
        eq(reads, 3, 'NAMED s later: read again')
    end,
    no_tile_left_gives_sb_rules_back = function()
        F.reset()
        local p = F.page({})
        local ids = {'presets'}
        local b = Buttons.new({master = function() return p.master end, shown = function() return ids end,
            controller = function() return PC end})
        b.tick()
        ids = {}
        b.tick()
        eq(p.buttons[3].base[Buttons.DIR.Down], 0, 'Earring Down back') eq(F.count('WB_Equip_LookButton3 base'), 1)
    end,
    -- The game check of fc15cdc1: the mouse lit our tile while hovered() read none. A Button inside a user widget of
    -- the copy's tree is read too.
    hover_reads_a_button_inside_a_nested_user_widget = function()
        F.reset()
        local p = F.page({})
        local made = F.BUTTON_CLASS.make
        local nested
        F.BUTTON_CLASS.make = function()
            local w = made()
            local inner = F.panel('WB_Common_Button')
            nested = F.panel('Button_Deep')
            function nested:IsA(c) return c == F.UMG_BUTTON end
            inner.WidgetTree = F.obj('WidgetTree', {RootWidget = nested})
            w.WidgetTree.RootWidget.children[#w.WidgetTree.RootWidget.children + 1] = inner
            return w
        end
        local good, why = pcall(function()
            local b = make(p, {'head'})
            b.tick()
            eq(b.hovered(), nil)
            nested.hover = true
            eq(b.hovered(), 'head', 'the nested Button hovered')
        end)
        F.BUTTON_CLASS.make = made
        if not good then error(why, 0) end
    end,
    -- Measured in game (5 Dec 2026, each pause: 'build of 6 tiles in 48 steps, 620.0 ms', steps of 35 to 48 ms): a
    -- build walked every tile's tree again. A tile of a class walked once is read by place: the build for a new pause
    -- menu walks no tile tree, with the same glyphs, unlocks and inner Buttons.
    a_new_pause_menu_reads_the_tiles_by_place = function()
        Buttons.shapes = {}
        local made, walked = F.BUTTON_CLASS.make, 0
        -- Each child count read under a tile's tree root is a walk of that tree (a read by place takes GetChildAt).
        local function watch(w)
            local root = w.WidgetTree and w.WidgetTree.RootWidget
            if not root then return end
            local count = root.GetChildrenCount
            root.GetChildrenCount = function(self) walked = walked + 1; return count(self) end
        end
        F.BUTTON_CLASS.make = function()
            local w = made()
            w.GetClass = function() return F.BUTTON_CLASS end
            watch(w)
            return w
        end
        local good, why = pcall(function()
            F.reset()
            local cur = F.page({})
            for i = 1, 7 do watch(cur.buttons[i]) end
            local spy, shown = {logs = {}}, {'presets', 'head'}
            local b = Buttons.new({master = function() return cur.master end,
                shown = function() return shown end, glyph = function() return "Texture2D'/T/glyph'" end,
                controller = function() return PC end, log = function(m) spy.logs[#spy.logs + 1] = m end})
            -- Spread, as in game: the build's line says why it ran and its tree walks (Buttons.walks over the build).
            Buttons.SPREAD = true
            local function built()
                local ticks = 0
                repeat b.tick(); ticks = ticks + 1 until not b.building() or ticks > 60
                local line = nil
                for _, m in ipairs(spy.logs) do if m:find('^equip buttons: build of') then line = m end end
                spy.logs = {}
                return line
            end
            local line = built()
            ok(walked > 0, 'the first build walks')
            -- The fakes' SB tiles 2 and 4 to 7 have no tree: each build walks them again (the Comrades tiles' Images,
            -- the five tiles' inner Buttons), 8 walks. The first build also walks LookButton1's tree twice (its Images,
            -- its inner Buttons) and LookButton3's once (a find by name).
            ok(line and line:find('; for a new pause menu, 11 tree walks$'), tostring(line))
            cur = F.page({})
            for i = 1, 7 do watch(cur.buttons[i]) end
            cur.buttons[5].bLocked = true
            walked = 0
            line = built()
            ok(line and line:find('; for a new pause menu, 8 tree walks$'), tostring(line))
            eq(F.count('Create'), 4, 'built again for the new menu') eq(walked, 0, 'no tile tree walked')
            local copy = F.made[#F.made]
            eq(copy.img.tex, TEX, 'its glyph') eq(cur.buttons[5].bLocked, false, 'Lily unlocked')
            copy.btn.hover = true
            eq(b.hovered(), 'head', 'its inner Button read')
            -- Another build in the same menu: the cause set back after the build started.
            shown = {'presets', 'body'}
            line = built()
            ok(line and line:find('; for other regions, 8 tree walks$'), tostring(line))
            -- One of our rows freed by SB: the next build says so.
            local vb = cur.main.VerticalBox_0
            local row = vb.children[4]
            eq(row:GetFName(), 'HorizontalBox', 'our row')
            table.remove(vb.children, 4)
            F.free(row)
            line = built()
            ok(line and line:find('; for our rows gone, %d+ tree walks$'), tostring(line))
        end)
        Buttons.SPREAD = false
        F.BUTTON_CLASS.make = made
        Buttons.shapes = {}
        if not good then error(why, 0) end
    end,
    no_master_reads_nothing = function()
        F.reset()
        local b = Buttons.new({master = function() return nil end, shown = function() error('read') end})
        b.tick() b.stop()
        same(F.calls, {})
    end,
})
