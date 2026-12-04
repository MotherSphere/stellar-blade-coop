-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's controller (closet/equip/page.lua) over a fake list, salon, studio, dress and presets, the real
-- model, rows and fits: hover previews on the studio, select wears by pad, key and click, R3 and G mark a favourite,
-- an SB equip drops only that list's closet choice, a rebuild or sort is not an SB equip, the page ticks and stops the
-- wiring's instances. The closet's sub-pages (closet/equip/page_model.lua, real, over a fake online page that runs a
-- press on its cursor's row through the model's owner): opened by the Colour key, the Colour and options row, Reset and
-- Clear preview pictures, the Presets page's rows; a stack that back pops one level; SB's list hidden under them and its
-- index kept. Our Exterior buttons and region pages (fake buttons and region list): select by pad, key and click
-- opens a region, back closes it, a tile wears, Body's Colour key and Shape row open the Shape page, the Presets
-- button opens the Presets page. Choices are compared by slot ({[slot]=fit}).
local run = dofile('tests/lua/closet/run.lua')
package.loaded.UEHelpers = {GetPlayer = function() return nil end}
local F = dofile('tests/lua/closet/equip/fakes.lua')
local T = require('ui.text')
local PageModel = require('closet.equip.page_model')
local Fits = require('closet.fits')
local Slots = require('closet.slots')
local Model = require('closet.ui.model')
local Rows = require('closet.equip.rows')
local EquipPage = require('closet.equip.page')
EquipPage.TICK = 0 -- Every test tick reads the list.
local WARM = EquipPage.WARM
EquipPage.WARM = 0 -- Every test tick runs every part (a_first_show_takes_one_part_a_frame checks the spread).
local HOVER_WEAR = EquipPage.HOVER_WEAR
EquipPage.HOVER_WEAR = 0 -- Every read wears its row (the_hover_wear_waits_for_the_cursor_to_rest checks the rest).

local function suit(name)
    return {Outfit = name, Pack = 'p', Origin = 'custom', Slot = 'FullOutfit', Mesh = '/Game/S.S', Whole = true,
        Pieces = {}}
end
local function head(slot, name)
    return {Outfit = name, Pack = 'p', Origin = 'custom', Slot = slot, Mesh = '/Game/H.H', Whole = true,
        Pieces = {{Slot = slot, Name = name}}}
end
Fits.BY_ID, Fits.PACKS = {}, {x = suit('X'), y = suit('Y'), h = head('Hair', 'H'), h2 = head('Hair', 'H2'),
    e = head('EarringL', 'E'), g = head('Glasses', 'G'), k = head('SkinSuit', 'K')}
local PC = F.obj('PlayerController')

-- Choices -> {[slot]=fit}; nil stays nil.
local function map(c)
    if not c then return nil end
    local out = {}
    for _, x in ipairs(c) do
        if x.slots then for _, s in ipairs(x.slots) do out[s] = x.fit end else out[Fits.get(x.fit).Slot] = x.fit end
    end
    return out
end
-- {[slot]=fit} -> choices (whole fits).
local function list_of(m)
    local out = {}
    for _, fit in pairs(m) do out[#out + 1] = {fit = fit} end
    table.sort(out, function(a, b) return a.fit < b.fit end)
    return out
end
-- A row as Rows gives it, by id.
local function row(id)
    local kind, rest = id:match('^(%a+):(.+)$')
    if kind == 'preset' then return {id = id, preset = tonumber(rest), fit = 'x'} end
    if kind then return {id = id, fit = rest, display = kind == 'stock' or nil} end
    return {id = id, action = id}
end

-- Any engine object: every field is another one, every call answers another one (the real online page's parts).
local function any(name)
    return setmetatable({}, {__index = function(_, k)
        if k == 'type' then return function() return 'UObject' end end
        if k == 'IsValid' then return function() return true end end
        if k == 'GetAddress' then return function() return 7 end end
        if k == 'GetFullName' then return function() return name end end
        return any(name .. '.' .. k)
    end, __newindex = function() end, __call = function() return any(name .. '()') end})
end

-- Schizo 3 Dec 2026 (one button scheme, PlayStation's): every line a check shows while the pad is SB's device is read
-- here. Each pad action of a hint is one closet/equip/hints.lua draws SB's PlayStation texture for (Hints.ACTIONS); no
-- label starts with an Xbox letter (A, B, X, Y) or a PlayStation name as text. The last check (zz_, the checks run in
-- name order) names the hints that fail.
local PS_BAD, PS_SEEN = {}, 0
local function ps_read(s, hints)
    local PS = require('closet.equip.hints').ACTIONS
    local show = hints.show
    hints.show = function(l, ...)
        if s.pad_dev and l then
            PS_SEEN = PS_SEEN + 1
            for _, h in ipairs(l) do
                local named = h[2] == 'None' or (PS[h[2]] and (h[3] == nil or PS[h[3]]))
                for _, t in ipairs({h[1], h.short, h.base}) do
                    local w = tostring(t)
                    if w:find('^[ABXY]  ') or w:find('^Cross') or w:find('^Circle') or w:find('^Triangle')
                        or w:find('^Square') then named = false end
                end
                if not named then
                    PS_BAD[#PS_BAD + 1] = tostring(h[1]) .. ' ' .. tostring(h[2]) .. ' ' .. tostring(h[3])
                end
            end
        end
        return show(l, ...)
    end
    return hints
end

-- A page over fakes. w: the worn look {[slot]=fit}. real: the real ui/kit/online_page.lua (engine calls on any()).
-- opts: {options=, colour=} the page model's options and colour layers (default: off and variant only; every role
-- off).
local function make(w, real, opts)
    F.reset() -- F.count reads this page's engine calls only.
    local s = {worn = list_of(w or {}), wears = {}, offs = 0, page = 1, bits = 0, held = 0, logs = {},
        favs = {}, fav_calls = {}, saves = {}, preset_wears = {}, thumbs = {}, preset_choices = {}, selects = {},
        holds = {}, opens = {}, now = 0, sounds = {}, tells = {}}
    -- The list: SB's n rows then ours (s.rows); s.at the engine index under the cursor; s.kind its kind.
    local L = {n = 3, rows = {}, at = 0, kind = 'suit', alias = 'BS_01', wi = 0, ticks = 0, stops = 0, refreshes = 0}
    function L.tick() L.ticks = L.ticks + 1; return L.kind end
    -- The third value: SB's selection's index, L.sel (the mouse moved only the hover), else the cursor's.
    function L.hovered()
        local r = L.at >= L.n and L.rows[L.at - L.n + 1]
        if r then return r, L.at, L.sel or L.at end
        return nil, L.at, L.sel or L.at
    end
    function L.selected() return (L.hovered()) end -- The pad's selection: the fake's cursor.
    -- The row under the pointer at a click: L.pointer (false: none, an index: that engine index), else the cursor.
    function L.under()
        if L.pointer == false then return nil, -1 end
        if L.pointer then return L.pointer >= L.n and L.rows[L.pointer - L.n + 1] or nil, L.pointer end
        return L.hovered()
    end
    function L.worn_alias() return L.alias, L.wi end
    function L.refresh() L.refreshes = L.refreshes + 1 end
    function L.select_id(id) s.selects[#s.selects + 1] = id end
    function L.mark(prop, fn) for _, r in ipairs(L.rows) do r[prop] = fn(r) end end
    function L.stop() L.stops = L.stops + 1 end
    function L.sort_index() return L.sort end -- SB's SortIndex (nil: none read).
    -- On our row: L.on('custom:x').
    function L.on(id)
        L.rows = {row(id)}
        L.at = L.n
        return L.rows[1]
    end
    function L.sb() L.at = 1 end
    local S = {up = false, sel = nil, alias = 'HR_01', ticks = 0, stops = 0, forgets = 0, marks = 0, steps = {}}
    function S.step(word) S.steps[#S.steps + 1] = word; return true end
    function S.tick() S.ticks = S.ticks + 1 end
    function S.shown() return S.up end
    -- The mouse's entry or the selection: tests set S.sel (our tile's row) or S.tile (SB's tile object).
    function S.hovered() return S.sel, S.tile end
    function S.selected() return S.sel end
    function S.worn_alias() if S.up then return S.alias end end
    function S.mark(prop, fn) S.marks = S.marks + 1; if S.sel then S.sel[prop] = fn(S.sel) end end
    function S.forget() S.forgets = S.forgets + 1 end
    function S.stop() S.stops = S.stops + 1 end
    function S.master() return s.salon_master end
    function S.grid() return s.salon_grid end
    function S.detail() return s.salon_detail end
    function S.chrome() return s.salon_chrome or {} end
    function S.bar() return s.salon_bar end
    local ST = {shown = nil, ticks = 0, stops = 0, forgets = 0, shows = 0}
    function ST.show(c) ST.shown = c; ST.shows = ST.shows + 1; return true end
    function ST.showing() return ST.shown end
    function ST.tick() ST.ticks = ST.ticks + 1 end
    function ST.forget() ST.shown = nil; ST.forgets = ST.forgets + 1 end
    function ST.stop() ST.stops = ST.stops + 1; ST.shown = nil end
    -- Lily's studio preview (ST.lily_at: the last fit, false or nil handed) and closet choice (ST.lily_fit).
    ST.lilies, ST.lily_wears = {}, {}
    function ST.lily(fit) ST.lily_at = fit; ST.lilies[#ST.lilies + 1] = fit == nil and 'nil' or fit end
    function ST.lily_wear(fit) ST.lily_fit = fit; ST.lily_wears[#ST.lily_wears + 1] = fit or 'none'; return true end
    function ST.lily_worn() return ST.lily_fit end
    -- The comrades' studio API (closet/equip/studio.lua): Lily's goes to the fields above; Adam's and the Drone's to
    -- ST.at[kind] (the last preview handed) and ST.worn[kind] (the closet choice).
    ST.at, ST.worn = {}, {}
    function ST.comrade(kind, fit) if kind == 'lily' then return ST.lily(fit) end ST.at[kind] = fit end
    function ST.comrade_wear(kind, fit)
        if kind == 'lily' then return ST.lily_wear(fit) end
        ST.worn[kind] = fit
        return true
    end
    function ST.comrade_worn(kind) if kind == 'lily' then return ST.lily_worn() end return ST.worn[kind] end
    function ST.stock_tints() return ST.tints end
    local D = {}
    function D.choices() return s.worn end
    function D.wear(c) s.wears[#s.wears + 1] = c; s.worn = c; return true, 'worn' end
    function D.off() s.offs = s.offs + 1; s.worn = {}; return true end
    local P = {}
    function P.fav(fit) s.fav_calls[#s.fav_calls + 1] = fit; s.favs[fit] = not s.favs[fit]; return true end
    function P.is_fav(fit) return s.favs[fit] == true end
    function P.save(name) s.saves[#s.saves + 1] = name == nil and 'nil' or name; return 1 end
    function P.wear(n) s.preset_wears[#s.preset_wears + 1] = n; return true end
    function P.choices(n) return s.preset_choices[n] end
    function P.list() s.lists = (s.lists or 0) + 1; return {{n = 1, fit = 'x'}} end
    function P.rename(n, name) s.renames = (s.renames or 0) + 1; return true end
    function P.delete(n) s.deletes = (s.deletes or 0) + 1 end
    -- Our Exterior buttons: B.focus_id has the focus, B.hover_id the mouse.
    local B = {focuses = {}, ticks = 0, stops = 0, forgets = 0}
    function B.tick() B.ticks = B.ticks + 1 end
    function B.focused() return B.focus_id end
    function B.focus_seen() B.seen = (B.seen or 0) + 1; return B.focus_id end
    function B.hovered() return B.hover_id end
    function B.focus(id) B.focuses[#B.focuses + 1] = id end
    function B.forget() B.forgets = B.forgets + 1 end
    function B.stop() B.stops = B.stops + 1 end
    -- The region list: R.opens the regions opened, R.sel the row under its cursor.
    local R = {opens = {}, closes = 0, up = false, ticks = 0, stops = 0, forgets = 0}
    function R.open(id, rows, _, into, at, label)
        R.opens[#R.opens + 1] = id; R.rows, R.up, R.at, R.into, R.from, R.label = rows, true, at, into, at, label
        return true
    end
    function R.close() if R.up then R.closes = R.closes + 1 end R.up = false end
    function R.shown() return R.up end
    function R.selected() return R.sel end
    -- The row under the pointer at a click. By place when R.spots is set ({row, x, y, w, h} each, in the
    -- pointer's units: the row drawn under x, y, else none); else R.pointer (false: none, a row: that row), else the
    -- selected row.
    function R.under(x, y)
        if R.spots then
            for _, sp in ipairs(R.spots) do
                if x and y and x >= sp.x and x < sp.x + sp.w and y >= sp.y and y < sp.y + sp.h then return sp.row end
            end
            return nil
        end
        if R.pointer == false then return nil end return R.pointer or R.sel
    end
    -- A click's row becomes the selection (R.picks counts them).
    function R.pick(r) R.picks = (R.picks or 0) + 1; R.sel = r; return true end
    function R.seen() return R.selected() end -- The last read: the fake reads at once.
    function R.tick() R.ticks = R.ticks + 1 end
    function R.filling() return R.up and (R.left or 0) > 0 end
    function R.fill_step() R.left = R.left - 1; R.steps = (R.steps or 0) + 1 end
    function R.mark(slot, fit) R.marked = {slot, fit} end
    function R.fav_marks() R.fav_marked = (R.fav_marked or 0) + 1 end
    function R.reicon(fit, tex)
        R.reicons = R.reicons or {}; R.reicons[#R.reicons + 1] = fit
        R.reicon_tex = tex
        return 1
    end
    function R.forget() R.forgets = R.forgets + 1; R.up = false end
    function R.stop() R.stops = R.stops + 1; R.up = false end
    local TH = {run = function(redo, only, menu)
            s.thumbs[#s.thumbs + 1] = {'run', redo, only, menu}
            return true, 'closet thumbs: 2 picture(s) of 1 outfit(s) to make'
        end,
        clear = function() s.thumbs[#s.thumbs + 1] = 'clear' end,
        running = function() return s.running == true end,
        -- The answer comes through done, at once here unless s.snap_later keeps it (s.snap_done) for the test.
        make = function(fit, shot, box, done)
            s.thumbs[#s.thumbs + 1] = {'make', fit, shot, box}
            if s.snap_fails then return false, 'closet thumbs: no closet camera' end
            if s.snap_later then s.snap_done = done else done(true, 'framed.png') end
            return true
        end,
        -- The warm-up of the picture's capture (s.warms: its shots; s.warm_fails: refused) and its drop (s.cools).
        warm = function(shot)
            s.warms = s.warms or {}
            s.warms[#s.warms + 1] = shot
            if s.warm_fails then return false, 'closet thumbs: a preview picture is being made' end
            return true
        end,
        cool = function() s.cools = (s.cools or 0) + 1 end,
        -- Her place on the screen for Make preview's guide: s.spots[region], asks kept in s.spot_asks.
        spot = function(mesh, region)
            s.spot_asks = s.spot_asks or {}
            s.spot_asks[#s.spot_asks + 1] = {mesh, region}
            if s.spots and s.spots[region] then return s.spots[region] end
            return nil, 'her middle did not project'
        end,
        snap = function(fit, shot, slot)
            s.thumbs[#s.thumbs + 1] = {'snap', fit, shot, slot}
            if s.snap_fails then return false, 'closet thumbs: no closet camera' end
            return true
        end}
    local model = Model.new({slots = Slots, fits = Fits, installed = function() return true end})
    -- SB's Equipment page (fakes.lua): 8 SB rows, the cursor on index 5; WB_Equip_MainTab with a visibility.
    local items = {}
    for i = 0, 7 do items[#items + 1] = F.row(i) end
    local W = F.page({items = items})
    local tab = W.main
    W.main = F.widget('WB_Equip_MainTab', 4)
    -- The real buttons find SB's tiles and VerticalBox_0 under it.
    if opts and opts.real_buttons then for k, v in pairs(tab) do if W.main[k] == nil then W.main[k] = v end end end
    W.main.WB_Equip_LookButton7 = W.buttons[7]
    W.set.WB_Equip_MainTab = W.main
    function W.lv:SetSelectedIndex(i) F.call('SetSelectedIndex ' .. i); self.sel = self.items[i + 1] end
    W.lv.select(5)
    -- The master's root canvas: its children (the online page's build adds one).
    local root = F.obj('CanvasPanel_0', {children = {}})
    function root:GetChildrenCount() return #self.children end
    function root:GetChildAt(i) return self.children[i + 1] end
    function root:AddChildToCanvas(c)
        self.children[#self.children + 1] = c; c.parent = self; return any('slot')
    end
    W.master.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
    W.root = root
    local NOOP = function() return true end
    local pm = PageModel.new({model = model,
        options = opts and opts.options or {off = NOOP, variant = function() return 1 end},
        colour = opts and opts.colour or {off = NOOP,
            get = function() return false, {R = 0, G = 0, B = 0} end, turn = NOOP, step = NOOP},
        lily_colour = {off = NOOP, get = function() return false, {R = 0, G = 0, B = 0} end, turn = NOOP, step = NOOP},
        comrade_colours = {adam = {off = NOOP, get = function() return false, {R = 0, G = 0, B = 0} end, turn = NOOP,
            step = NOOP}},
        shape = {off = NOOP, rows = function() return {'Breasts'} end, get = function() return 0 end,
            step = function() s.steps = (s.steps or 0) + 1; return true end},
        presets = P, thumbs = TH, dress = D, words = function() return T.en end, studio = ST,
        tell = function() end})
    for _, k in ipairs({'open_outfit', 'open_preset', 'open_name', 'open_confirm', 'open_shape'}) do
        local f = pm[k]
        pm[k] = function(a, b, c) s.opens[#s.opens + 1] = {k, a, b, c}; return f(a, b, c) end
    end
    -- The online page: K.at is the id of its cursor's row (nil: the first row; a show puts it there, down walks to the
    -- next row, as the real page's flat rows); select, left, right and a click press it through the model's owner and
    -- hand the answer to the page's act, as online_page's press does.
    local K = {navs = {}, shows = {}, clicks = 0, ticks = 0, removes = 0, builds = 0, forgets = 0, off = false}
    local function press(word)
        local r
        for _, c in ipairs(K.opts.model.categories({})) do
            for _, sec in ipairs(c.sections) do
                for _, x in ipairs(sec.rows) do if not r and (K.at == nil or x.id == K.at) then r = x end end
            end
        end
        if not r then return end
        local m = K.opts.model.owner(r)
        m.point({}, r)
        local a, k, t
        if word == 'select' then a, k, t = m.select({}, 0, nil)
        elseif r.key then a, k, t = m.change({}, nil, word == 'left' and -1 or 1) end
        if a then K.opts.act(a, k, t, {}) end
    end
    local online_page = {new = function(opts)
        K.opts = opts
        return {build = function(m)
                K.builds = K.builds + 1
                if not K.canvas then -- Once a master, as online_page's build.
                    K.canvas = F.obj('CanvasPanel', {RemoveFromParent = function() K.removes = K.removes + 1 end})
                    m.WidgetTree.RootWidget:AddChildToCanvas(K.canvas)
                end
                return true
            end,
            off = function() return K.off end, forget = function() K.forgets = K.forgets + 1 end,
            show = function(on) K.shows[#K.shows + 1] = on; K.up = on; if on then K.at = nil end end,
            shown = function() return K.up end,
            nav = function(word, now)
                K.navs[#K.navs + 1] = word
                if word == 'down' then
                    local ids = {}
                    for _, c in ipairs(K.opts.model.categories({})) do
                        for _, sec in ipairs(c.sections) do for _, x in ipairs(sec.rows) do ids[#ids + 1] = x.id end end
                    end
                    local i = 1
                    for k, id in ipairs(ids) do if id == K.at then i = k end end
                    K.at = ids[i % #ids + 1]
                end
                if word == 'select' or word == 'left' or word == 'right' then press(word) end
            end,
            -- K.miss: the click finds no row under the mouse (the game check of c6cf001 on the preset page).
            click = function() K.clicks = K.clicks + 1; if not K.miss then press('select') end end,
            tick = function() K.ticks = K.ticks + 1 end,
            drag = function(down) K.drags = K.drags or {}; K.drags[#K.drags + 1] = down end,
            hold = function(word) K.holds = K.holds or {}; K.holds[#K.holds + 1] = tostring(word) end}
    end}
    if real then online_page = require('ui.kit.online_page') end
    -- opts.engine: W's master as UE4SS gives it (fakes.lua F.engine: a new proxy a property read, a new function an
    -- engine method read, a new string a full name), for the list, the buttons and the page.
    local master = opts and opts.engine and F.engine(W.master) or W.master
    s.master = master
    -- opts.real_buttons: the real closet/equip/buttons.lua over the master with the ids opts.real_buttons in place of B.
    if opts and opts.real_buttons then
        B = require('closet.equip.buttons').new({master = function() return master end,
            shown = function() return opts.real_buttons end, glyph = function() return nil end,
            controller = function() return PC end, clock = function() return s.now end,
            pass = function() return s.pass end, log = function(m) s.logs[#s.logs + 1] = m end})
    end
    -- opts.real_list: the real closet/equip/list.lua over W (its rows from opts.real_list(kind, owned)) in place of L.
    local p
    local list = L
    if opts and opts.real_list then
        list = require('closet.equip.list').new({log = function(m) s.logs[#s.logs + 1] = m end,
            master = function() return master end, rows = opts.real_list, pass = function() return s.pass end,
            hiding = function() return p.showing() end})
    end
    -- opts.real_region: the real closet/equip/region_list.lua over W in place of R.
    local region = R
    if opts and opts.real_region then
        -- On the page's clock (a still tick's checks wait List.QUIET s of it).
        region = require('closet.equip.region_list').new({master = function() return W.master end,
            clock = function() return s.now end,
            class = function() return F.LIST_CLASS end, make_row = require('closet.equip.list').make_row,
            row_class = function() return F.CLASS end, controller = function() return PC end,
            icon = function() return nil end, log = function(m) s.logs[#s.logs + 1] = m end})
    end
    p = EquipPage.new({list = list, salon = S, studio = ST, model = model, rows = Rows, closet = D, presets = P,
        thumbs = TH, pause_page = function() return s.page end, pad_bits = function() return s.bits end,
        pad_key = function(a) return s.pad_keys and s.pad_keys[a] end, -- InputSettings' Gamepad_ key of a UI action.
        dpad_held = function() return s.held end,
        held_keys = function() return s.keys end, nav_held = function() return s.nav end,
        pad_levels = function() if s.levels then return table.unpack(s.levels) end end, log = function(m) s.logs[#s.logs + 1] = m end,
        pause_hold = function(n) s.holds[#s.holds + 1] = n; return s.hold_answer or 'set' end,
        clock = function() return s.now end, page_model = pm, online_page = online_page,
        room = function() return s.room ~= false end, -- The closet pass so far left room (s.room false: none).
        buttons = B, region_list = region, controller = function() return PC end, cam = opts and opts.cam,
        lap = opts and opts.lap,
        hints = ps_read(s, opts and opts.hints or {show = function(l) s.hint_line = l end, stop = NOOP,
            hovered = function() return s.hint_hover end}), pad_device = function() return s.pad_dev end,
        -- The Earring list's custom rows: s.ear_ids (the CNS earrings installed), none by default.
        custom_rows = function(kind)
            if kind ~= 'earring' then return {row('custom:x'), row('custom:y')} end
            local out = {}
            for i, id in ipairs(s.ear_ids or {}) do out[i] = row(id) end
            return out
        end,
        pause_top = function(on) s.tops = s.tops or {}; s.tops[#s.tops + 1] = on; return s.top_answer or 'set' end,
        pause_sticks = function(on) s.sticks = s.sticks or {}; s.sticks[#s.sticks + 1] = on; return 'set' end,
        -- SB's own list close (coop_equip_list_close): asks counted; s.close_answer ('asked', 'off') or nil (none).
        list_close = function() s.list_closes = (s.list_closes or 0) + 1; return s.close_answer end,
        top_presses = function() local n = s.top_n or 0; s.top_n = 0; return n end,
        tell = function(f) s.tells[#s.tells + 1] = f(T.en) end,
        master = function() if not s.no_menu then return master end end, words = function() return T.en end,
        sound = function(n) s.sounds[#s.sounds + 1] = n end,
        made = function(fit) s.made = s.made or {}; s.made[#s.made + 1] = fit; return s.made_tex end,
        read_parts = function(fit) s.reads = s.reads or {}; s.reads[#s.reads + 1] = fit; return true end,
        sb_equip = function(kind) s.sb_equips = s.sb_equips or {}; s.sb_equips[#s.sb_equips + 1] = kind end,
        -- UE4SS's RegisterHook: s.hooks[path] the callback.
        register_hook = function(path, fn) s.hooks = s.hooks or {}; s.hooks[path] = fn end,
        -- Make preview's guide: s.guide true while shown, its shows counted.
        frame_guide = {show = function(_, box)
                s.guide, s.guide_shows, s.guide_box = true, (s.guide_shows or 0) + 1, box
                return true
            end,
            hide = function() s.guide = false end, shown = function() return s.guide == true end},
        guide_words = function() return {} end,
        theme = {text = 't', grey = 'g', beta = 'b', focus = 'f', clear = 'c'},
        pointer = function() if s.mouse then return s.mouse[1], s.mouse[2] end end,
        -- The native arrow presses since the last read (s.up, s.down) while s.counting, else nil (no count).
        -- 16 of each a read, the rest kept, as the native part; nav_drop forgets them (coop_navdrop).
        nav_presses = function()
            if not s.counting then return nil end
            local u, d = math.min(s.up or 0, 16), math.min(s.down or 0, 16)
            s.up, s.down = (s.up or 0) - u, (s.down or 0) - d
            return u, d
        end,
        -- The native left clicks since the last read (s.clicks) while s.clicking, else nil; 16 a read, the rest kept.
        -- nav_drop forgets them too (coop_navdrop).
        left_clicks = function()
            if not s.clicking then return nil end
            local n = math.min(s.clicks or 0, 16)
            s.clicks = (s.clicks or 0) - n
            return n
        end,
        nav_drop = function() s.drops = (s.drops or 0) + 1; s.up, s.down, s.clicks = 0, 0, 0 end})
    s.W, s.K, s.pm, s.R, s.L, s.S, s.D = W, K, pm, R, L, S, D
    return p, s, L, S, ST, B, R
end
-- The last sub-page opened: {'open_outfit', fit, look}, ...
local function opened(s) return s.opens[#s.opens] end
local HIDDEN = 2
local function count(lines, needle)
    local n = 0
    for _, l in ipairs(lines) do if l == needle then n = n + 1 end end
    return n
end
-- SB's bar (WB_Common_Indicator) of type t with three hints in its ButtonHorizontalBox, their labels set by its type
-- at each Refresh as USBIndicator's RefreshIndicator does (the second one is the Favorite hint); bar.refreshes counts
-- the Refreshes.
local BAR_LABELS = {Equip = {'Equip', 'Deselect Favorite', 'View Stats'},
    Equip_FavoritesOff = {'Equip', 'Favorite', 'View Stats'}, UnEquip = {'Unequip', 'Deselect Favorite', 'View Stats'},
    UnEquip_FavoritesOff = {'Unequip', 'Favorite', 'View Stats'}}
local function labelled_bar(t)
    local bar = F.widget('WB_Common_Indicator', 4)
    bar.IndicatorType, bar.refreshes = t, 0
    local box = F.panel('ButtonHorizontalBox')
    bar.ButtonHorizontalBox = box
    local texts = {}
    for i = 1, 3 do
        local b = F.panel('Hint' .. i)
        texts[i] = F.text('text_ps', BAR_LABELS[t][i])
        local root = F.panel('Overlay_1')
        root:AddChild(texts[i])
        b.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
        b.vis = 4
        box:AddChild(b)
    end
    function bar:EventNotification(name)
        if name ~= 'Refresh' then return end
        self.refreshes = self.refreshes + 1
        local l = BAR_LABELS[self.IndicatorType]
        for i = 1, 3 do texts[i].t = l and l[i] or '?'; box.children[i].vis = 4 end
    end
    return bar
end

-- A camera (closet/equip/camera.lua's shape): c.on its mode, its words, ticks, toggles, resets and stops counted.
local function fake_cam()
    local c = {on = false, words = {}, ticks = 0, toggles = 0, resets = 0, stops = 0}
    function c.tick(_, top) c.ticks = c.ticks + 1; c.top = top end
    function c.word(w) c.words[#c.words + 1] = w; return true end
    function c.mode() return c.on end
    function c.toggle() c.toggles = c.toggles + 1; c.on = not c.on; return c.on end
    function c.reset() c.resets = c.resets + 1 end
    function c.forget() end
    function c.stop() c.stops = c.stops + 1; c.on = false end
    c.keeps = 0
    function c.keep() c.keeps = c.keeps + 1 end
    function c.own() error('no owner rule: the lighting holds everywhere') end
    return c
end

-- The last level handed to M.pause_hold, or nil.
local function held(s) return s.holds[#s.holds] end
local function ids_of(rows) local out = {} for i, r in ipairs(rows or {}) do out[i] = r.id end return out end

-- A page on the Exterior grid (no list kind) with our button id focused.
local function on_button(w, id, opts)
    local p, s, L, S, ST, B, R = make(w, nil, opts)
    L.kind = nil
    s.W.inven.vis = 1 -- SB's grid: WB_Equip_Inven Collapsed (STATE).
    p.tick()
    B.focus_id = id
    p.tick()
    return p, s, L, S, ST, B, R
end

return run('page', {
    -- SB's kept sort label's full name is checked at most once a second; the full-name spans said once.
    full_names_are_checked_once_a_second = function()
        ok(EquipPage.LABEL_NAMED >= 1, 'EquipPage.LABEL_NAMED ' .. EquipPage.LABEL_NAMED)
    end,
    -- A region page's rows after the open's chunk go in a chunk a frame (closet/equip/region_list.lua
    -- fill_step), not only at the list read.
    a_region_page_fills_its_rows_each_frame = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'head')
        eq(p.pad('select'), true) eq(R.up, true)
        R.left = 3
        s.now = s.now + 0.2; p.tick() -- The list read.
        local steps = R.steps or 0
        for _ = 1, 3 do s.now = s.now + 0.01; p.tick() end
        eq((R.steps or 0) - steps, 3, 'one step a frame')
        eq(R.left, 0, 'all in') eq(R.filling(), false)
        EquipPage.TICK = tick
    end,
    -- Measured in game (region passes of 16 to 18 ms, icon reads then a picture's import): a region
    -- page's frames between two list reads read its next icon (region.icon_step), one a frame; none off a region page.
    a_region_page_reads_an_icon_a_frame_between_reads = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'head')
            local steps = 0
            function R.icon_step() steps = steps + 1; return true end
            s.now = s.now + 0.01; p.tick()
            eq(steps, 0, 'no region page: no icon step')
            eq(p.pad('select'), true) eq(R.up, true)
            s.now = s.now + 0.2; p.tick() -- The list read.
            eq(steps, 0, 'none in the frame of the list read')
            for _ = 1, 3 do s.now = s.now + 0.01; p.tick() end
            eq(steps, 3, 'one a frame between the reads')
        end)
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    a_button_opens_its_region_by_pad_key_and_click = function()
        local p, s, _, _, ST, B, R = on_button({FullOutfit = 'x'}, 'head')
        eq(held(s), 3, "our button: pick holds SB's Confirm, its Cancel passes")
        eq(p.pad('select'), true)
        same(R.opens, {'head'}) eq(held(s), 1)
        eq(s.W.inven.vis, 4, "SB's list frame shown: ours stands in for its ListView")
        eq(s.W.lv.vis, HIDDEN, "SB's ListView hidden") eq(R.into, s.W.lv, 'our list into its place')
        -- SB's own lists keep its Equipment grid on screen (game check of 470769e0): it draws, the mouse passes it.
        eq(s.W.main.vis, 3, "SB's grid shown, HitTestInvisible") eq(p.showing(), true)
        same(R.rows, s.pm.region_rows('head'), 'page_model.region_rows')
        -- An unworn tile under the cursor shows on the studio with the worn look.
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Glasses = 'g'})
        R.sel = {id = 'slot:Glasses', header = true, slot = 'Glasses'}
        p.tick() same(map(ST.showing()), {FullOutfit = 'x'}, 'a header: the worn look')
        eq(p.pad('select'), true) eq(#s.wears, 0, 'a header wears nothing')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        eq(p.pad('select'), true)
        same(map(s.wears[1]), {FullOutfit = 'x', Glasses = 'g'}, 'the tile worn')
        same(R.marked, {'Glasses', 'g'}, 'its slot rows marked')
        p.tick() same(map(ST.showing()), {FullOutfit = 'x', Glasses = 'g'})
        R.sel = {id = 'none:Glasses', none = true, slot = 'Glasses'}
        eq(p.key('select'), true) same(map(s.wears[2]), {FullOutfit = 'x'}, 'None takes it off')
        eq(p.pad('back'), true) eq(R.up, false) same(B.focuses, {'head'}, 'the focus back on our button')
        -- The keys.
        s.now = 1
        eq(p.key('select'), true) same(R.opens, {'head', 'head'}) eq(s.W.lv.vis, HIDDEN)
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        eq(p.key('select'), true) eq(#s.wears, 3)
        eq(p.key('up'), true, 'the list moves itself') eq(p.key('back'), true) eq(R.up, false)
        -- The mouse: a click on the button under it.
        s.now = 2
        B.focus_id, B.hover_id = nil, 'torso'
        p.tick() eq(held(s), 0)
        eq(p.click('left'), true) same(R.opens, {'head', 'head', 'torso'}) eq(held(s), 1)
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        eq(p.click('left'), true) eq(#s.wears, 4, 'a click on a tile wears it')
    end,
    -- The Presets button opens the Presets page (pad A, Enter, a click); its rows: Save current look, then each
    -- preset. A preset row under the cursor shows what wearing it puts on; select on it (A, Enter, a click) opens its
    -- page over the list; back (B, Esc, a right click) opens the list again on that row; Load wears it and closes every
    -- page, the focus back on the Presets button.
    the_presets_button_opens_the_presets_page_by_pad_key_and_click = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, _, _, ST, B, R = on_button({FullOutfit = 'x'}, how ~= 'click' and 'presets' or nil)
            local function press() -- Select on the row or button under the cursor.
                if how == 'pad' then return p.pad('select') elseif how == 'key' then return p.key('select') end
                return p.click('left')
            end
            local function go_back()
                if how == 'pad' then return p.pad('back') elseif how == 'key' then return p.key('back') end
                return p.click('right')
            end
            if how == 'click' then B.hover_id = 'presets'; p.tick() end
            eq(press(), true)
            same(R.opens, {'presets'}, how) eq(held(s), 1) eq(s.W.lv.vis, HIDDEN, how .. ": SB's ListView hidden")
            eq(s.W.inven.vis, 4, how .. ": SB's list frame shown") eq(R.into, s.W.lv, how)
            same(R.rows, s.pm.region_rows('presets'), how .. ': page_model.region_rows')
            same(ids_of(R.rows), {'save', 'preset:1'}, how)
            B.hover_id = nil
            -- Hover: a preset row shows what wearing it puts on; Save current look the worn look.
            s.preset_choices[1] = {{fit = 'y'}}
            R.sel = R.rows[2]
            p.tick() same(map(ST.showing()), {FullOutfit = 'y'}, how .. ': the preset on the studio')
            R.sel = R.rows[1]
            p.tick() same(map(ST.showing()), {FullOutfit = 'x'}, how .. ': the worn look')
            -- A preset row: its page over the list; back: the list again on that row.
            R.sel = R.rows[2]
            eq(press(), true)
            same(opened(s), {'open_preset', 1}, how) eq(R.up, false, how .. ': the list hidden under it')
            eq(#s.preset_wears, 0, how .. ': select wears nothing')
            eq(go_back(), true)
            eq(R.up, true, how) eq(R.opens[#R.opens], 'presets') eq(R.at, 'preset:1', how .. ': the row reselected')
            -- Save current look: saved, then its name page; back: the list again on the new preset.
            R.sel = R.rows[1]
            eq(press(), true)
            same(s.saves, {'nil'}, how) same(opened(s), {'open_name', 1}, how)
            eq(go_back(), true) eq(R.up, true) eq(R.at, 'preset:1', how .. ': the new preset selected')
            -- Load: worn, every page closed, the focus back on the Presets button.
            R.sel = R.rows[2]
            press()
            s.K.at = 'load'
            if how == 'click' then p.click('left') else press() end
            same(s.preset_wears, {1}, how) eq(p.showing(), false, how .. ': every page closed')
            same(B.focuses, {'presets'}, how) eq(s.W.inven.vis, 1, how .. ": SB's grid as it was")
            -- Back on the list goes to the grid too (after the grid's settle, which focuses our tile again).
            s.now = 1 + EquipPage.SETTLE
            B.focus_id = 'presets'; p.tick()
            if how == 'click' then B.focus_id, B.hover_id = nil, 'presets'; p.tick() end
            press()
            eq(go_back(), true) eq(p.showing(), false) same(B.focuses, {'presets', 'presets'}, how)
        end
    end,
    -- Game check of 30fbada4: the Presets list, a preset's page, the name page and a Yes/No page showed no Select
    -- or Back. They show Select (A, Enter) and Back (B, Esc), the name page also Change letter (D-pad Left and Right,
    -- the arrows); each hint's click does its word, a counted click too. One line a change of the hints.
    presets_pages_show_select_and_back = function()
        local h = T.en.closet.equip.hints
        local function hint(s, id) for _, x in ipairs(s.hint_line or {}) do if x.id == id then return x end end end
        local function click(s, p, id, button)
            s.hint_hover = id
            local r = p.click(button or 'left')
            s.hint_hover = nil
            return r
        end
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        p.tick()
        same(hint(s, 'select'), {h.select, 'None', key = 'Enter', id = 'select'}, "Enter's square key icon")
        same(hint(s, 'back'), {h.back, 'None', key = 'Escape', text = 'Esc', id = 'back'}, "Escape's square key icon")
        eq(hint(s, 'letter'), nil)
        ok(hint(s, 'camera'), 'Camera/Lighting kept')
        s.pad_dev = true; p.tick()
        same(hint(s, 'select'), {h.select, 'Positive', id = 'select'}) same(hint(s, 'back'), {h.back, 'Negative', id = 'back'})
        s.pad_dev = false; p.tick()
        eq(click(s, p, 'select'), true) same(opened(s), {'open_preset', 1}, "a click on Select: the row's page")
        p.tick()
        ok(hint(s, 'select'), 'the preset page') ok(hint(s, 'back')) eq(hint(s, 'letter'), nil)
        s.K.at = 'rename'; click(s, p, 'select')
        same(opened(s), {'open_name', 1}, 'Select pressed Rename')
        p.tick() same(hint(s, 'letter'), {'Left Right  ' .. h.letter, 'None', id = 'letter'}, 'the name page')
        ok(hint(s, 'select')) ok(hint(s, 'back'))
        s.pad_dev = true; p.tick()
        same(hint(s, 'letter'), {h.letter, 'UI_DPad_Left', 'UI_DPad_Right', id = 'letter'}); s.pad_dev = false
        s.K.at = 'c1'
        click(s, p, 'letter') eq(s.K.navs[#s.K.navs], 'right', 'a left click: the next letter')
        click(s, p, 'letter', 'right') eq(s.K.navs[#s.K.navs], 'left', 'a right click: the one before')
        eq(click(s, p, 'back'), true) same(opened(s), {'open_preset', 1}, 'a click on Back: the preset page')
        -- A right click on a Presets hint is Back, as everywhere on these pages.
        s.K.at = 'rename'; click(s, p, 'select') same(opened(s), {'open_name', 1})
        click(s, p, 'select', 'right') same(opened(s), {'open_preset', 1}, 'a right click on Select: Back')
        s.K.at = 'rename'; click(s, p, 'select') same(opened(s), {'open_name', 1})
        click(s, p, 'back', 'right') same(opened(s), {'open_preset', 1}, 'a right click on Back: Back')
        eq(count(s.logs, 'equip: Presets hint back right click: Back'), 1)
        s.K.at = 'delete'; click(s, p, 'select')
        eq(opened(s)[1], 'open_confirm', 'the Yes/No page')
        p.tick() ok(hint(s, 'select'), 'the Yes/No page') ok(hint(s, 'back'))
        click(s, p, 'back') same(opened(s), {'open_preset', 1})
        -- A counted click on Select presses the cursor's row (Load); the bind's own click is dropped.
        s.clicking = true; p.tick()
        s.K.at, s.hint_hover, s.clicks = 'load', 'select', 1
        p.tick()
        same(s.preset_wears, {1}, 'Load once') eq(p.showing(), false, 'every page closed')
        eq(p.click('left'), true) same(s.preset_wears, {1}, 'the late bind ran nothing')
        s.hint_hover = nil; p.tick()
        eq(hint(s, 'select'), nil, 'off the Presets pages')
        eq(count(s.logs, 'equip: Presets hints: letter select back'), 1, 'one line a change')
        eq(count(s.logs, 'equip: Presets hint letter clicked (right)'), 1)
    end,
    -- Sweep of 519a5db9: the Colour & options page (EVE's, a comrade's), the Shape page and a Yes/No page over
    -- them showed no hints. The outfit page shows Change value, Select and Back (and Apply on a piece's page: F, Y;
    -- not on Global colours alone); the Shape page Change value and Back; the Yes/No page Select and Back. Each hint's
    -- click does its word; the hints are built once while a page stays.
    customize_pages_show_value_select_and_back = function()
        local h = T.en.closet.equip.hints
        local function hint(s, id) for _, x in ipairs(s.hint_line or {}) do if x.id == id then return x end end end
        local function ids(s)
            local out = {}
            for _, x in ipairs(s.hint_line or {}) do if x.id then out[#out + 1] = x.id end end
            return table.concat(out, ' ')
        end
        local function click(s, p, id, button)
            s.hint_hover = id
            local r = p.click(button or 'left')
            s.hint_hover = nil
            return r
        end
        local p, s, L = make({FullOutfit = 'x'})
        L.on('custom:x'); p.tick()
        eq(hint(s, 'value'), nil, 'no page: no Change value')
        eq(p.key('right'), true) eq(opened(s)[1], 'open_outfit')
        p.tick()
        -- The hint line is drawn right to left: Back, Select, Apply, Change value in reading order.
        eq(ids(s), 'back select apply value', 'the Colour & options page')
        same(hint(s, 'apply'), {h.apply, 'None', key = 'F', id = 'apply'}, "F's square key icon")
        same(hint(s, 'value'), {'Left Right  ' .. h.value, 'None', id = 'value'})
        same(hint(s, 'select'), {h.select, 'None', key = 'Enter', id = 'select'})
        same(hint(s, 'back'), {h.back, 'None', key = 'Escape', text = 'Esc', id = 'back'})
        local first = s.hint_line[1]
        p.tick() eq(s.hint_line[1], first, 'the same hint tables a frame later')
        s.pad_dev = true; p.tick()
        same(hint(s, 'value'), {h.value, 'UI_DPad_Left', 'UI_DPad_Right', id = 'value'})
        same(hint(s, 'back'), {h.back, 'Negative', id = 'back'})
        same(hint(s, 'apply'), {h.apply, 'UI_FaceButton_Top', id = 'apply'}, "the pad's Y glyph")
        s.pad_dev = false; p.tick()
        s.K.at = 'rgb:primary:r'
        local n = #s.K.navs
        click(s, p, 'value') eq(s.K.navs[n + 1], 'right', 'a left click: the next value')
        click(s, p, 'value', 'right') eq(s.K.navs[n + 2], 'left', 'a right click: the one before')
        click(s, p, 'select') eq(s.K.navs[n + 3], 'select', 'a click on Select: the row pressed')
        eq(count(s.logs, 'equip: page hints: value apply select back'), 1, 'one line a change')
        eq(count(s.logs, 'equip: page hint value clicked (right)'), 1)
        eq(click(s, p, 'back'), true) eq(p.showing(), false, 'a click on Back closes the page')
        p.tick() eq(hint(s, 'value'), nil, 'off the page')
        -- A comrade's Global colours: the same hints.
        s.now = s.now + EquipPage.DROP
        L.kind = 'lily'; L.sb(); p.tick()
        p.key('right') eq(opened(s)[4], 'lily') p.tick()
        eq(ids(s), 'back select value', "Lily's page")
        eq(click(s, p, 'back', 'right'), true) eq(p.showing(), false, 'a right click on a hint: Back')
        -- The Shape page: Change value and Back (its rows are sliders only).
        local q, t = on_button({FullOutfit = 'x'}, 'body')
        q.pad('select') q.key('right') eq(opened(t)[1], 'open_shape')
        q.tick() eq(ids(t), 'back value', 'the Shape page')
    end,
    -- A left click on a page that finds no row under the mouse runs nothing on any page: a stray click never Loads,
    -- Deletes or Overwrites. A click the page took (its row under the mouse) runs that row once.
    a_missed_click_runs_no_row = function()
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        p.pad('select')
        same(opened(s), {'open_preset', 1})
        s.K.miss, s.K.at = true, 'load'
        eq(p.click('left'), true)
        eq(#s.preset_wears, 0, 'no Load') eq(p.showing(), true, 'the page stays') eq(s.K.clicks, 1)
        eq(count(s.logs, "equip: a left click found no row of the page under the mouse: the cursor's row runs"
            .. ' (no mouse position)'), 0)
        s.K.miss = false
        p.click('left')
        same(s.preset_wears, {1}, 'once')
    end,
    -- UE4SS's left mouse bind ran no click on a closet page in game: while a page shows, the native part's count of
    -- left clicks presses the row under the mouse, one press a click, and the bind's left click is dropped (also for
    -- CLICK_SAME s after a counted click, so a late bind never runs a row of the page under it). The clicks made before
    -- the page opened are dropped. Without the count the bind presses the row.
    every_counted_left_click_presses_the_row_under_the_mouse = function()
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'presets')
        s.clicking = true
        p.pad('select')
        R.sel = R.rows[2]
        s.clicks = 3 -- Clicks made on the Presets list.
        p.pad('select')
        same(opened(s), {'open_preset', 1})
        p.tick() eq(s.K.clicks, 0, 'the clicks before the page dropped')
        s.K.at, s.clicks = 'rename', 1
        p.tick()
        eq(s.K.clicks, 1, 'one press') same(opened(s), {'open_name', 1}, 'Rename ran: the name page')
        eq(p.click('left'), true) eq(s.K.clicks, 1, 'the bind dropped while counted')
        -- A counted click that leaves the pages: the bind's late click runs no row under them.
        p.key('back') same(opened(s), {'open_preset', 1})
        s.K.at, s.clicks = 'load', 1
        p.tick()
        same(s.preset_wears, {1}, 'Load ran') eq(p.showing(), false, 'every page closed')
        local opens = #s.opens
        eq(p.click('left'), true) eq(#s.opens, opens, 'no page from the late bind') same(s.preset_wears, {1})
        -- No count: the bind presses the row.
        s.now = s.now + EquipPage.CLICK_SAME + 1
        p.pad('select')
        R.sel = R.rows[2]
        p.pad('select')
        s.clicking = false
        p.tick()
        s.K.at = 'rename'
        local n = s.K.clicks
        p.click('left')
        eq(s.K.clicks, n + 1, 'the bind presses') same(opened(s), {'open_name', 1})
    end,
    -- A burst of counted clicks ends at the click that opened another page: the rest never press Yes on the question.
    a_click_burst_never_answers_the_page_it_opened = function()
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'presets')
        s.clicking = true
        p.pad('select')
        R.sel = R.rows[2]
        p.pad('select')
        same(opened(s), {'open_preset', 1})
        local open_confirm = s.pm.open_confirm
        s.pm.open_confirm = function(a, b) s.K.at = 'yes'; return open_confirm(a, b) end
        s.K.at, s.clicks = 'delete', 2
        p.tick()
        same(opened(s), {'open_confirm', {delete = 1}}) eq(s.deletes, nil, 'no preset deleted')
        eq(p.showing(), true, 'the question stays') eq(s.K.clicks, 1, 'the second click dropped')
    end,
    -- A click that finds no row on a Yes/No page runs nothing: the cursor starts on Yes (Delete cannot be undone).
    a_missed_click_on_a_confirm_page_runs_no_yes = function()
        local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        p.pad('select')
        s.K.at = 'delete'
        p.click('left')
        same(opened(s), {'open_confirm', {delete = 1}})
        s.K.miss, s.K.at = true, 'yes'
        eq(p.click('left'), true)
        eq(s.deletes, nil, 'no preset deleted') eq(p.showing(), true, 'the question stays')
        eq(count(s.logs, "equip: a left click found no row of the page under the mouse: the cursor's row runs"
            .. ' (no mouse position)'), 0)
        -- A click on Yes itself still answers.
        s.K.miss = false
        p.click('left')
        eq(s.deletes, 1, 'a click on Yes deletes')
    end,
    -- SB's detail panel keeps SB's last item on our small tiles (Schizo: 'Chain-Type Exospine Mk2' under Presets). Our
    -- tile focused or under the mouse: its name and one line about it, SB's other lines Hidden. An SB tile focused
    -- again, a page opened over it or coop off: SB's texts and lines back.
    our_tile_writes_sbs_detail_panel = function()
        local p, s, _, _, _, B = on_button({FullOutfit = 'x'}, 'presets')
        local W = s.W
        local skill = F.widget('VB_Skill', 0)
        W.detail.VB_Skill = skill
        -- The panel of the same tile is written again once a List.QUIET s.
        s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        eq(W.title.t, 'Presets') eq(W.desc.t, T.en.closet.equip.tiles.presets) eq(skill.vis, HIDDEN, 'SB lines hidden')
        B.focus_id = 'torso'; p.tick()
        eq(W.title.t, 'Torso') eq(W.desc.t, T.en.closet.equip.tiles.coming)
        -- An SB tile focused: SB's texts and lines back.
        B.focus_id = nil; p.tick()
        eq(W.title.t, 'SB name') eq(W.desc.t, 'SB desc') eq(skill.vis, 0)
        -- The mouse on our tile writes it too.
        B.hover_id = 'head'; p.tick()
        eq(W.title.t, 'Head')
        B.hover_id = nil; p.tick()
        eq(W.title.t, 'SB name')
        -- A page over the grid gives SB's texts back; coop off too.
        B.focus_id = 'presets'; p.tick()
        eq(W.title.t, 'Presets')
        p.pad('select') eq(p.showing(), true)
        p.tick()
        eq(W.title.t, 'SB name', 'a page shows: SB text back')
        p.pad('back') p.tick()
        eq(W.title.t, 'Presets')
        p.stop()
        eq(W.title.t, 'SB name', 'coop off') eq(skill.vis, 0)
    end,
    -- Game check (a photo Schizo took): SB's suit tile focused showed SB's worn 'Keyhole Suit' in the detail panel while
    -- the closet dressed EVE in a pack outfit. SB's tile (buttons' sb_tile) with a closet suit worn: the closet's row
    -- text and pack line, written again when SB writes its own over it, SB's back when the tile goes. With no closet
    -- fit in the tile's slots SB's text stays.
    sbs_tile_names_the_closets_worn_fit = function()
        local p, s, _, _, _, B = on_button({FullOutfit = 'x'}, nil)
        local W = s.W
        local QUIET = require('closet.equip.list').QUIET
        function B.sb_tile() return B.sb_id end
        W.title.t, W.desc.t = 'Keyhole Suit', 'SB suit desc'
        B.sb_id = 'WB_Equip_LookButton1'; s.now = s.now + 0.1; p.tick()
        eq(W.title.t, 'X', "the closet's suit") eq(W.desc.t, Fits.pack_line(Fits.get('x'), 'x'))
        eq(count(s.logs, "equip: SB's tile WB_Equip_LookButton1 (suit) names the closet's worn fit: X"), 1)
        -- SB writes its own panel on its tile's focus: ours again at the rest write.
        W.title.t = 'Keyhole Suit'
        s.now = s.now + QUIET; p.tick()
        eq(W.title.t, 'X', 'written again over SB')
        -- SB's Earring tile: no closet earring worn, SB's text back.
        B.sb_id = 'WB_Equip_LookButton3'; s.now = s.now + 0.1; p.tick()
        eq(W.title.t, 'Keyhole Suit', "SB's text back") eq(W.desc.t, 'SB suit desc')
        -- Our own tile keeps its texts.
        B.focus_id = 'presets'; s.now = s.now + 0.1; p.tick()
        eq(W.title.t, 'Presets')
        p.stop()
        -- No closet suit worn: SB's suit tile keeps SB's text; the closet's hair on SB's Hair tile.
        p, s, _, _, _, B = on_button({Hair = 'h'}, nil)
        W = s.W
        function B.sb_tile() return B.sb_id end
        B.sb_id = 'WB_Equip_LookButton1'; s.now = s.now + 0.1; p.tick()
        eq(W.title.t, 'SB name', 'no closet suit: SB text stays')
        B.sb_id = 'WB_Equip_LookButton7'; s.now = s.now + 0.1; p.tick()
        eq(W.title.t, 'H', "the closet's hair")
    end,
    -- Game check of 9c3b2088: Delete -> Yes closed the Presets page back to the grid on the Presets tile; SB's
    -- list close then wrote 'No equipped Earrings.' over the tile's texts and they never came back. The tile's texts
    -- are written again while the grid settles after the stack closes.
    our_tile_texts_come_back_after_sb_writes_over_them_at_a_page_close = function()
        local p, s, _, _, _, B, R = on_button({FullOutfit = 'x'}, 'presets')
        local W = s.W
        B.focus_id = 'presets'; s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        p.pad('select')
        R.sel = R.rows[2]
        p.pad('select')
        s.K.at = 'delete'; p.pad('select')
        same(opened(s), {'open_confirm', {delete = 1}})
        s.K.at = 'yes'; p.pad('select')
        eq(s.deletes, 1) eq(p.showing(), false, 'every page closed')
        eq(B.focuses[#B.focuses], 'presets', 'the focus back on the Presets tile')
        s.now = s.now + 0.05; p.tick()
        eq(W.title.t, 'Presets', 'the tile at the close')
        -- SB's InvenClose writes its last tile into the panel frames later: the tile's texts again within a TICK.
        W.title.t, W.desc.t = 'Earrings', 'No equipped Earrings.'
        for _ = 1, 2 do s.now = s.now + 0.1; p.tick() end
        eq(W.title.t, 'Presets', 'the tile again') eq(W.desc.t, T.en.closet.equip.tiles.presets)
        -- SB's close takes the keys' focus onto its last tile: ours again, its texts again.
        local n = #B.focuses
        B.focus_id = nil; W.title.t = 'Earrings'
        s.now = s.now + 0.1; p.tick()
        eq(#B.focuses, n + 1) eq(B.focuses[#B.focuses], 'presets', 'our tile focused again')
        B.focus_id = 'presets'
        for _ = 1, 2 do s.now = s.now + 0.1; p.tick() end
        eq(W.title.t, 'Presets', 'the tile again after the focus came back')
        eq(count(s.logs, "equip: the grid after the presets page closed: SB's tile took the focus, ours again"), 1)
        -- Past SETTLE s (or after an input) SB's tile keeps the focus it takes.
        s.now = s.now + EquipPage.SETTLE; p.tick()
        n = #B.focuses
        B.focus_id = nil
        for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
        eq(#B.focuses, n, 'no focus taken back after the settle')
    end,
    -- Game check of 30fbada4: the grid on the Presets tile kept SB's 'No equipped Earrings.' (SB's empty-slot
    -- message over its collapsed item box): the tile's texts drawn, the message Hidden, one line a tile.
    our_tile_puts_sbs_empty_slot_message_away = function()
        local p, s, _, _, _, B = on_button({FullOutfit = 'x'}, 'presets')
        local W = s.W
        require('closet.equip.list').SB_ITEM = {}
        local root, contents, empty = F.panel('Overlay_Root'), F.panel('SizeBox_Contents'), F.widget('SizeBox_EmptyMessage', 1)
        local bg = F.widget('Image_BG', 4)
        root.children, contents.children = {bg, contents, empty}, {W.title, W.desc}
        contents.parent, empty.parent, bg.parent = root, root, root
        for _, t in ipairs({W.title, W.desc}) do
            t.parent = contents
            function t:GetParent() return self.parent end
            function t:IsVisible() return true end
        end
        W.detail.Overlay_Root = root
        -- SB's own tile on a real item: its message not drawn (List.learn).
        s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        contents.vis, empty.vis = 1, 4 -- SB's empty slot.
        B.focus_id = 'presets'; s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        eq(W.title.t, 'Presets') eq(contents.vis, 4, 'the tile texts drawn') eq(empty.vis, HIDDEN)
        eq(bg.vis, 4, "SB's background untouched")
        p.tick()
        eq(count(s.logs, "equip: SB's empty-slot detail switched to tile presets's texts (2 widgets)"), 1)
        eq(count(s.logs, "equip detail: tile: SB's empty-slot message Hidden: SizeBox_EmptyMessage"), 1)
        B.focus_id = nil; p.tick()
        eq(contents.vis, 1, "SB's state back") eq(empty.vis, 4)
    end,
    -- Game check of f629afd4: Down from SB's empty Earrings tile onto the Presets tile kept SB's 'No equipped
    -- Earrings.': the defocus of SB's tile draws SB's empty-slot layout ('UnEquipedDetail' on WB_DetailSelect) after
    -- our texts went in. SB's empty layout under our tile gets SB's 'InfoDetail', at once and after each later SB
    -- layout, with our texts written again; idle nothing more is sent. SB's tile again with no SB layout since gets
    -- 'UnEquipedDetail' back; a page opened over our tile keeps ours.
    our_tile_takes_sbs_item_layout_over_its_empty_one = function()
        local p, s, L, _, _, B = make({FullOutfit = 'x'})
        L.kind = nil
        local W = s.W
        W.inven.vis = 1
        local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
        W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
            return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
        local sent = {}
        local function sb(name) -- SB's event through ProcessEvent: the hook sees it.
            s.hooks[PATH](W.detail, {get = function() return {ToString = function() return name end} end})
        end
        function W.detail:EventNotification(name) sent[#sent + 1] = name; sb(name) end -- Ours pass the hook too.
        p.tick()
        sb('UnEquipedDetail') -- SB's empty Earrings tile focused.
        s.now = s.now + 0.1; p.tick()
        same(sent, {}, "SB's tile: nothing of ours")
        B.focus_id = 'presets'; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail'}, 'our tile: the item layout') eq(W.title.t, 'Presets')
        -- SB's defocus events come after ours: its empty layout and a refresh of its texts.
        sb('UnEquipedDetail')
        W.title.t, W.desc.t = 'Earrings', 'No equipped Earrings.'
        s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail', 'InfoDetail'}, 'the item layout again')
        eq(W.title.t, 'Presets', 'the tile texts at once') eq(W.desc.t, T.en.closet.equip.tiles.presets)
        for _ = 1, 30 do s.now = s.now + 0.1; p.tick() end
        eq(#sent, 2, 'idle: nothing more sent') eq(W.title.t, 'Presets', '3 s later')
        eq(count(s.logs, "equip: SB's detail layouts watched (EventNotification on WB_DetailSelect)"), 1)
        eq(count(s.logs, "equip: our tile presets: InfoDetail sent"), 1)
        -- The mouse leaves our tile: no focus moved, no SB layout since: SB's empty one back.
        B.focus_id = nil; s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'UnEquipedDetail', "SB's layout back") eq(#sent, 3)
        eq(count(s.logs, "equip: SB's tile again: UnEquipedDetail sent"), 1)
        -- A page over our tile keeps the item layout for its rows.
        B.focus_id = 'presets'; s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'InfoDetail')
        p.pad('select') eq(p.showing(), true)
        p.tick()
        eq(sent[#sent], 'InfoDetail', 'the page keeps it') eq(#sent, 4)
    end,
    -- Game check of ac43021d: the closet's glasses worn, SB's Face Decorations tile (LookButton2, SB's slot empty) kept
    -- 'No equipped Face Decorations.' over the closet's text. SB's empty-slot layout ('UnEquipedDetail') under SB's
    -- tile with a closet fit worn there gets SB's worn-item layout ('EquipedDetail'). SB's layout comes back when the
    -- tile goes. SB's tile over a real item of SB's keeps SB's layout.
    sbs_empty_tile_with_a_closet_fit_takes_the_worn_layout = function()
        local p, s, L, _, _, B = make({FullOutfit = 'x'})
        L.kind = nil
        local W = s.W
        W.inven.vis = 1
        local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
        W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
            return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
        local sent = {}
        local function sb(name)
            s.hooks[PATH](W.detail, {get = function() return {ToString = function() return name end} end})
        end
        function W.detail:EventNotification(name) sent[#sent + 1] = name; sb(name) end
        function B.sb_tile() return B.sb_id end
        p.tick()
        sb('UnEquipedDetail') -- SB's empty slot focused.
        B.sb_id = 'WB_Equip_LookButton1'; s.now = s.now + 0.1; p.tick()
        same(sent, {'EquipedDetail'}, "the worn layout over SB's empty one") eq(W.title.t, 'X')
        for _ = 1, 30 do s.now = s.now + 0.1; p.tick() end
        eq(#sent, 1, 'idle: nothing more sent')
        B.sb_id = nil; s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'UnEquipedDetail', "SB's layout back with the tile gone")
        -- SB's tile on a real item of SB's: SB's own layout stays.
        sb('EquipedDetail')
        local n = #sent
        B.sb_id = 'WB_Equip_LookButton1'; s.now = s.now + 0.1; p.tick()
        eq(#sent, n, "SB's item layout kept") eq(W.title.t, 'X')
    end,
    -- Game check of ffff77e3: with the Presets tile focused, the console (F10) took the focus and gave it back;
    -- SB's 'No equipped Earrings.' stayed. Our give-back at the focus loss leaves the panel in SB's empty layout; SB's
    -- events come in any order: its empty layout and 'Refresh' before or after the focus comes back, an
    -- 'EquipedDetail' on another WB_DetailSelect (the hook is the class's), a 'Refresh' alone that draws SB's empty
    -- slot again from its own data. Each order ends in the item layout with our texts.
    our_tile_ends_in_its_layout_after_a_focus_loss = function()
        local orders = {
            before = function(sb) sb('UnEquipedDetail'); sb('Refresh') end,
            after = function(sb, back) back(); sb('UnEquipedDetail'); sb('Refresh') end,
            another_panel = function(sb, back, other) other('EquipedDetail'); back() end,
            refresh_alone = function(sb, back) back(); sb('Refresh') end}
        for name, order in pairs(orders) do
            local p, s, L, _, _, B = make({FullOutfit = 'x'})
            L.kind = nil
            local W = s.W
            W.inven.vis = 1
            local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
            W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
                return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
            -- The panel's Blueprint: a layout name draws that layout; 'Refresh' draws its slot's own one (SB's data:
            -- the empty Earrings slot), as SB's own last layout.
            W.detail.layout = 'EquipedDetail'
            local sb_own = 'UnEquipedDetail'
            local function draw(w, n) if n == 'Refresh' then w.layout = sb_own elseif n:find('Detail$') then w.layout = n end end
            local function hook(ctx, n) s.hooks[PATH](ctx, {get = function() return {ToString = function() return n end} end}) end
            local function sb(n) hook(W.detail, n); draw(W.detail, n) end
            local other = F.obj('WB_DetailSelect')
            local function to_other(n) hook(other, n) end
            function W.detail:EventNotification(n) hook(self, n); draw(self, n) end -- Ours pass the hook too.
            local function settle() for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end end
            p.tick()
            sb('UnEquipedDetail') -- SB's empty Earrings tile focused.
            settle()
            B.focus_id = 'presets'; settle()
            eq(W.detail.layout, 'InfoDetail', name .. ': our tile') eq(W.title.t, 'Presets', name)
            B.focus_id = nil; settle() -- The console (or another window) has the focus.
            eq(W.detail.layout, 'UnEquipedDetail', name .. ": SB's layout given back")
            local function back() B.focus_id = 'presets'; settle() end
            order(sb, back, to_other)
            if B.focus_id ~= 'presets' then back() end
            for _ = 1, 10 do s.now = s.now + 0.1; p.tick() end -- Within a second (a touch alone: Layout.AGAIN).
            eq(W.detail.layout, 'InfoDetail', name .. ': the item layout at the end')
            eq(W.title.t, 'Presets', name .. ': our title') eq(W.desc.t, T.en.closet.equip.tiles.presets, name)
        end
    end,
    -- Review: the hook is the class's: an event of another WB_DetailSelect is not the panel's.
    sbs_layout_on_another_panel_is_not_ours = function()
        local p, s, L, _, _, B = make({FullOutfit = 'x'})
        L.kind = nil
        local W = s.W
        W.inven.vis = 1
        local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
        W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
            return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
        local sent = {}
        local function hook(ctx, n) s.hooks[PATH](ctx, {get = function() return {ToString = function() return n end} end}) end
        function W.detail:EventNotification(n) sent[#sent + 1] = n; hook(self, n) end
        p.tick()
        hook(W.detail, 'UnEquipedDetail')
        B.focus_id = 'presets'; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail'})
        hook(F.obj('WB_DetailSelect'), 'UnEquipedDetail') -- Another panel: ours keeps its layout.
        for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
        same(sent, {'InfoDetail'}, 'nothing sent again')
        -- coop closet debug on: each event and each send logs its panel, place and state.
        require('closet.debug').on = true
        hook(F.obj('WB_DetailSelect'), 'InfoDetail')
        hook(W.detail, 'UnEquipedDetail')
        s.now = s.now + 0.1; p.tick()
        require('closet.debug').on = false
        local n_other, n_ours, n_sent = 0, 0, 0
        for _, l in ipairs(s.logs) do
            if l:find("^equip layout: SB's InfoDetail on another WB_DetailSelect") then n_other = n_other + 1 end
            if l:find("^equip layout: SB's UnEquipedDetail on our panel %(at tile presets;") then n_ours = n_ours + 1 end
            if l:find('^equip layout: sent InfoDetail %(our tile presets, at tile presets; now ') then n_sent = n_sent + 1 end
        end
        eq(n_other, 1) eq(n_ours, 1) eq(n_sent, 1)
        same(sent, {'InfoDetail', 'InfoDetail'})
    end,
    -- Game check of ffff77e3: our tiles showed SB's 'E Equipped' badge. SB draws it with 'EquipedDetail' (its
    -- worn rows and tiles); a tile is no item: 'InfoDetail' over SB's worn suit's layout, SB's own back on SB's tile.
    our_tile_draws_no_equipped_badge = function()
        local p, s, L, _, _, B = make({FullOutfit = 'x'})
        L.kind = nil
        local W = s.W
        W.inven.vis = 1
        local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
        W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
            return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
        local sent = {}
        local function hook(n) s.hooks[PATH](W.detail, {get = function() return {ToString = function() return n end} end}) end
        function W.detail:EventNotification(n) sent[#sent + 1] = n; hook(n) end
        -- SB's filler wrote its Blueprint variables and Text_Grade for its worn suit (stars: named, open).
        W.detail.EnumRarity, W.detail.Equip = 3, true
        W.detail.Text_Grade = F.text('Text_Grade', 'Rare')
        function W.detail.Text_Grade:IsVisible() return true end
        p.tick()
        hook('EquipedDetail') -- SB's Nano Suit tile: the worn suit.
        s.now = s.now + 0.1; p.tick()
        same(sent, {}, "SB's tile: nothing of ours")
        B.focus_id = 'legs'; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail'}, 'our tile: no Equipped badge')
        eq(count(s.logs, 'equip: our tile legs: InfoDetail sent'), 1)
        B.focus_id = nil; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail', 'EquipedDetail'}, "SB's tile again: SB's own layout")
        B.focus_id = 'legs'; s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'InfoDetail')
        eq(count(s.logs, "equip layout: our tile legs: the panel keeps SB's last item's EnumRarity 3, Equip true, "..
            "Text_Grade 'Rare' drawn (stars, open)"), 1, 'one line a cause')
    end,
    -- A Custom row's badge follows whether its fit is worn, as SB draws its own rows: 'EquipedDetail' on the worn
    -- row, 'InfoDetail' on the others; a wear moves it; SB's touch of the panel gets it again. The badge's widget is
    -- found by SB's own toggle: one line names what each layout draws alone.
    custom_rows_badge_follows_worn = function()
        local Layout = require('closet.equip.layout')
        Layout.seen, Layout.found = {}, false
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        local W = s.W
        local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
        W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
            return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
        -- The panel's Blueprint: 'EquipedDetail' draws the badge, 'InfoDetail' hides it.
        local root, badge = F.panel('Overlay_Root'), F.text('Text_Equipped', 'Equipped')
        badge.vis = 4
        function badge:GetVisibility() return self.vis end
        function badge:IsVisible() return self.vis ~= 1 and self.vis ~= 2 end
        root.children = {badge}
        W.detail.Overlay_Root = root
        local sent = {}
        local function hook(n) s.hooks[PATH](W.detail, {get = function() return {ToString = function() return n end} end}) end
        function W.detail:EventNotification(n)
            sent[#sent + 1] = n
            hook(n)
            if n == 'EquipedDetail' then badge.vis = 4 elseif n == 'InfoDetail' then badge.vis = 1 end
        end
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        function R.mark(slot, fit) for _, r in ipairs(R.rows) do if r.slot == slot then r.worn = r.fit == fit or nil end end end
        R.rows[1].worn = true -- custom:x worn.
        hook('EquipedDetail') -- SB's last row: its worn suit.
        R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail'}, 'a row not worn: no badge') eq(badge.vis, 1)
        R.sel = R.rows[1]; s.now = s.now + 0.1; p.tick()
        same(sent, {'InfoDetail', 'EquipedDetail'}, 'the worn row: the badge') eq(badge.vis, 4)
        for _ = 1, 5 do s.now = s.now + 0.1; p.tick() end
        eq(#sent, 2, 'idle: nothing more')
        eq(count(s.logs, "equip layout: drawn under 'EquipedDetail' alone: Text_Equipped='Equipped'; under 'InfoDetail' "..
            "alone: none (SB's Equipped badge found by its toggle)"), 1)
        R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'InfoDetail')
        p.pad('select') -- Worn now: the badge.
        eq(R.rows[2].worn, true)
        s.now = s.now + 0.1; p.tick()
        eq(sent[#sent], 'EquipedDetail', 'worn now: the badge') eq(badge.vis, 4)
        local n = #sent
        hook('Refresh'); badge.vis = 1 -- SB redraws its own row's layout.
        s.now = s.now + 0.1; p.tick()
        eq(#sent, n, 'a touch alone: not within Layout.AGAIN s of our send')
        s.now = s.now + require('closet.equip.layout').AGAIN; p.tick()
        eq(#sent, n + 1, 'ours again after SB touched the panel') eq(badge.vis, 4)
        for _ = 1, 3 do hook('Refresh'); s.now = s.now + 0.1; p.tick() end
        eq(#sent, n + 1, 'SB touching it each frame: at most one send a Layout.AGAIN s')
        eq(count(s.logs, 'equip: our custom row: EquipedDetail sent'), 1)
        eq(count(s.logs, 'equip: our custom row: InfoDetail sent'), 1)
        eq(count(s.logs, "equip layout: our custom row: the panel keeps SB's last item's EnumRarity nil, Equip nil, "..
            'Text_Grade none (stars, open)'), 1)
    end,
    -- The pause menu leaving the equip tab with our tile in the panel gives SB's name and lines back.
    forget_gives_sbs_detail_panel_back = function()
        local p, s, _, _, _, B = on_button({FullOutfit = 'x'}, 'presets')
        local W = s.W
        local skill = F.widget('VB_Skill', 0)
        W.detail.VB_Skill = skill
        B.focus_id = 'presets'; s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        eq(W.title.t, 'Presets') eq(skill.vis, HIDDEN)
        s.page = 2; s.now = s.now + 1; p.tick()
        eq(W.title.t, 'SB name', "SB's title back") eq(skill.vis, 0, "SB's line shown")
    end,
    -- The Colour key does nothing on the Presets page: no preset page by D-pad Right or the Right arrow.
    no_colour_key_on_the_presets_page = function()
        local p, s, _, _, _, _, R = on_button({}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        eq(p.key('right'), true) s.held = 3; p.tick()
        eq(#s.opens, 0, 'no page') eq(R.up, true)
    end,
    back_on_a_region_page_shows_sbs_list = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, _, _, _, B, R = on_button({}, 'arms')
            p.pad('select') eq(s.W.lv.vis, HIDDEN)
            if how == 'pad' then eq(p.pad('back'), true)
            elseif how == 'key' then eq(p.key('back'), true)
            else eq(p.click('right'), true) end
            eq(R.up, false, how) eq(R.closes, 1, how) eq(s.W.inven.vis, 1, how .. ": SB's grid as it was")
            eq(s.W.main.vis, 4, how) eq(p.showing(), false) eq(held(s), 1, how .. ': SB\'s Cancel of the press held')
            s.now = 1
            p.tick() eq(held(s), 3, how .. ': our button has the focus again (pick)')
            B.focus_id = nil
            p.tick() eq(held(s), 0, how)
        end
    end,
    body_colour_key_opens_the_shape_page_by_pad_key_and_click = function()
        for _, how in ipairs({'dpad', 'key', 'click', 'hint'}) do
            local p, s, _, _, _, _, R = on_button({FullOutfit = 'x'}, 'body')
            p.pad('select')
            eq(p.pad('right'), true) eq(#s.opens, 0, 'a stick right opens nothing')
            -- The Shape hint: the mouse's way while the Body page lists no Shape row.
            p.tick()
            local shape
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'shape' then shape = h end end
            ok(shape, how .. ': the Shape hint') eq(shape and shape.key, 'Right', how)
            if how == 'dpad' then s.held = 3; p.tick()
            elseif how == 'key' then eq(p.key('right'), true)
            elseif how == 'hint' then s.hint_hover = 'shape'; eq(p.click('left'), true); s.hint_hover = nil
            else R.sel = {id = 'shape', action = 'shape'}; eq(p.click('left'), true) end
            eq(opened(s)[1], 'open_shape', how) eq(R.up, false, how .. ': the region list hidden')
            eq(s.W.inven.vis, HIDDEN, how .. ": SB's list frame hidden under the Shape page")
            eq(p.pad('back'), true)
            eq(R.up, true, how .. ': the region list again') eq(R.opens[#R.opens], 'body')
            eq(s.W.inven.vis, 4, how .. ": SB's list frame again") eq(s.W.lv.vis, HIDDEN, how) eq(held(s), 1)
            eq(p.pad('back'), true) eq(s.W.inven.vis, 1, how)
        end
        -- Only Body has the Shape page.
        local p, s = on_button({}, 'head')
        p.pad('select') eq(p.key('right'), true) eq(#s.opens, 0)
    end,
    -- Game check of 53f7a686: SB collapses WB_Equip_Inven (vis 1) after our region page showed it.
    -- The list stayed open and focused, so Up/Down cycled rows only in the detail panel.
    sbs_collapse_of_the_list_frame_is_shown_again = function()
        local p, s, _, _, _, _, R = on_button({}, 'presets')
        eq(p.pad('select'), true) eq(s.W.inven.vis, 4) eq(R.up, true)
        s.W.inven.vis = 1
        p.tick()
        eq(s.W.inven.vis, 4, "SB's list frame shown again") eq(R.up, true)
        s.W.inven.vis = 2 -- Hidden
        p.tick()
        eq(s.W.inven.vis, 4) eq(p.pad('back'), true) eq(s.W.inven.vis, 1)
    end,
    -- Torso, Arms, Hips, Legs and Body are not built yet: the list frame opens with no item rows.
    unfinished_region_tiles_open_an_empty_list = function()
        for _, id in ipairs({'torso', 'arms', 'hips', 'legs', 'body'}) do
            local p, s, _, _, _, _, R = on_button({}, id)
            eq(p.pad('select'), true, id)
            same(R.opens, {id}, id) same(R.rows, {}, id .. ': no item rows')
            eq(s.W.inven.vis, 4, id) eq(p.pad('back'), true, id)
        end
        local p, s, _, _, _, _, R = on_button({}, 'head')
        eq(p.pad('select'), true)
        eq(#R.rows > 0, true, 'Head still lists its pieces')
    end,
    -- Measured in game (region 6.0 KB a pass idle): the region page's tick is still once no input came for
    -- EquipPage.SENSE s with the pointer and the wheel still; a key, a pointer move or a wheel notch ends it.
    a_region_tick_is_still_with_no_input = function()
        local cam = {wheel = function() return 0 end, mode = function() return false end, tick = function() end,
            keep = function() end, stop = function() end}
        local p, s, _, _, _, _, R = on_button({}, 'head', {cam = cam})
        s.mouse = {500, 700}
        p.pad('select') eq(R.up, true)
        local stills = {}
        R.tick = function(still) stills[#stills + 1] = still end
        local function step(secs) for _ = 1, math.floor(secs / 0.05) do s.now = s.now + 0.05; p.tick() end end
        step(EquipPage.SENSE + 0.2)
        eq(stills[#stills], true, 'still after SENSE s')
        s.mouse = {510, 700}
        step(0.05)
        eq(stills[#stills], false, 'a pointer move')
        step(EquipPage.SENSE + 0.2)
        eq(stills[#stills], true)
        p.key('down')
        step(0.05)
        eq(stills[#stills], false, 'a key')
        step(EquipPage.SENSE + 0.2)
        cam.wheel = function() return 1 end
        step(0.05)
        cam.wheel = function() return 0 end
        step(0.05)
        eq(stills[#stills], false, 'a wheel notch')
    end,
    -- Review of fb992dc3: the reads where the Equipment page comes up again (another tab, then Equipment) with the
    -- pointer still are no still reads for EquipPage.SENSE s: the list notes the focused LookButton and our buttons
    -- unlock SB's tiles (SB runs its tiles' lock check in its own calls, not only after input).
    reads_after_the_page_comes_up_again_are_not_still = function()
        local p, s, L, _, _, B = make({})
        s.mouse = {500, 700}
        local stills, bstills = {}, {}
        L.tick = function(still) stills[#stills + 1] = still; return L.kind end
        B.tick = function(still) bstills[#bstills + 1] = still end
        local function step(secs) for _ = 1, math.floor(secs / 0.05) do s.now = s.now + 0.05; p.tick() end end
        step(EquipPage.SENSE + 0.2)
        eq(stills[#stills], true, 'still on the page') eq(bstills[#bstills], true)
        s.page = 2
        step(1)
        s.page = 1
        stills, bstills = {}, {}
        step(EquipPage.SENSE - 0.1)
        ok(#stills >= 3 and #bstills >= 3, #stills .. ' list reads')
        for i = 1, #stills do eq(stills[i], false, 'list read ' .. i .. ' after the page came up') end
        for i = 1, #bstills do eq(bstills[i], false, 'buttons read ' .. i .. ' after the page came up') end
        step(EquipPage.SENSE)
        eq(stills[#stills], true, 'still again after SENSE s') eq(bstills[#bstills], true)
        eq(count(s.logs, 'equip: the reads as the page comes up count as input'), 1)
    end,
    -- forget on a tab change (or the menu closing) closes the region list and puts SB's widgets back.
    a_tab_change_closes_the_region_page = function()
        local p, s, _, _, _, _, R = on_button({}, 'legs')
        p.pad('select') eq(R.up, true)
        s.page = 2
        p.tick()
        eq(R.closes, 1) eq(R.up, false) eq(s.W.inven.vis, 1) eq(held(s), 0)
    end,
    -- A click on our button that SB's own button took too (SB's list shows): no region page. SB's ListView showing
    -- under a region page is SB's refill of the list frame our page showed (game log after 9db1edbe: the Presets page
    -- closed 0.1 s after its open): hidden again, the page stays.
    a_click_sb_took_too_leaves_sbs_list = function()
        local p, s, _, _, _, B, R = on_button({}, nil)
        B.hover_id = 'head'
        s.W.inven.vis = 4 -- SB's Nano Suit list opened by the same click.
        eq(p.click('left'), true) eq(#R.opens, 0) eq(s.W.inven.vis, 4)
        s.W.inven.vis = 1 -- The grid.
        eq(p.click('left'), true) eq(#R.opens, 1) eq(s.W.lv.vis, HIDDEN)
        R.sel = {id = 'head:Hair'}
        for i = 1, 2 do
            s.W.lv.vis = 0 -- SB refilled its list under our page: its ListView shows again.
            p.tick()
            eq(R.up, true, 'the region page stays') eq(s.W.lv.vis, HIDDEN, "SB's ListView hidden again")
            eq(s.W.inven.vis, 4, "SB's list frame still shown") eq(p.showing(), true)
            -- S5 (game check of 0a043523): our list put in again after SB's open, in SB's ListView's panel, on the
            -- row under the cursor.
            eq(#R.opens, 1 + i, 'our list put in again') eq(R.opens[#R.opens], 'head') eq(R.into, s.W.lv)
            eq(R.at, 'head:Hair')
        end
        for _ = 1, EquipPage.REMOUNT do s.W.lv.vis = 0; p.tick() end
        eq(#R.opens, 1 + EquipPage.REMOUNT, 'at most REMOUNT times an entry')
        local n, again = 0, 0
        for _, l in ipairs(s.logs) do
            if l:find("SB's list opened", 1, true) then n = n + 1 end
            if l == "equip: SB's list showed under the head page: hidden again" then again = again + 1 end
        end
        eq(n, 1) eq(again, 1, 'one line a Lua load')
        eq(p.pad('back'), true) eq(s.W.inven.vis, 1, 'back: the grid as before the page')
        local count = 0
        for _, l in ipairs(s.logs) do
            if l == ("equip: SB's list hidden again %d times under the head page"):format(2 + EquipPage.REMOUNT) then
                count = count + 1
            end
        end
        eq(count, 1, 'the count once at close')
    end,
    -- S5 (game check of 30fbada4): after a visit to an SB list (SB's close drew its list frame closed: DimOn,
    -- InvenClose) a region page opened on the grid drew no row. A page opened on SB's grid sends SB's list open
    -- (EventNotification 'InvenOpen' to WB_Equip_Set, 'DimOff' to WB_Equip_Inven) and its close SB's close; one line
    -- each. Over SB's own list (the Custom sort, a list SB opened) none is sent.
    a_region_page_on_the_grid_draws_sbs_list_frame_open = function()
        for _, how in ipairs({'pad', 'click', 'forget'}) do
            local p, s, _, _, _, B, R = on_button({}, 'presets')
            local sent = {}
            s.W.set.EventNotification = function(_, n) sent[#sent + 1] = 'set ' .. n end
            s.W.inven.EventNotification = function(_, n) sent[#sent + 1] = 'inven ' .. n end
            if how == 'click' then B.focus_id, B.hover_id = nil, 'presets'; eq(p.click('left'), true)
            else eq(p.pad('select'), true) end
            eq(R.up, true, how) same(sent, {'set InvenOpen', 'inven DimOff'}, how .. ': open')
            eq(count(s.logs, "equip: SB's list frame drawn open for the presets page: InvenOpen on WB_Equip_Set "..
                'sent, DimOff on WB_Equip_Inven sent'), 1, how)
            p.tick()
            eq(#sent, 2, how .. ': once a page')
            if how == 'forget' then s.page = 2; p.tick() else eq(p.pad('back'), true) end
            same(sent, {'set InvenOpen', 'inven DimOff', 'inven DimOn', 'set InvenClose'}, how .. ': close')
            eq(count(s.logs, "equip: SB's list frame drawn closed for the presets page: DimOn on WB_Equip_Inven "..
                'sent, InvenClose on WB_Equip_Set sent'), 1, how)
        end
        -- SB's list on screen (SB opened it): the page stands in for it with no event.
        local p, s, _, _, _, B, R = on_button({}, 'presets')
        local sent = {}
        s.W.set.EventNotification = function(_, n) sent[#sent + 1] = n end
        s.W.inven.EventNotification = function(_, n) sent[#sent + 1] = n end
        s.W.inven.vis = 4
        eq(p.pad('select'), true) eq(R.up, true) eq(p.pad('back'), true)
        same(sent, {}, "SB's list open: no event")
    end,
    -- S5: the click's focus change runs SB's tile-defocus refill (FUN_141dd1d00, FUN_141db8c60: DimOn queued)
    -- after our open: our InvenOpen and DimOff are sent again, so ours are the last as on the keyboard path. The close
    -- is still sent (SB stayed on its grid).
    sbs_refill_after_our_click_open_draws_the_frame_open_again = function()
        local p, s, _, _, _, B, R = on_button({}, nil)
        local sent = {}
        s.W.set.EventNotification = function(_, n) sent[#sent + 1] = 'set ' .. n end
        s.W.inven.EventNotification = function(_, n) sent[#sent + 1] = 'inven ' .. n end
        B.hover_id = 'presets'
        eq(p.click('left'), true) eq(R.up, true)
        same(sent, {'set InvenOpen', 'inven DimOff'}, 'our open')
        s.W.lv.vis = 0 -- SB's refill shows its ListView, no SB event.
        p.tick()
        same(sent, {'set InvenOpen', 'inven DimOff', 'set InvenOpen', 'inven DimOff'}, 'ours again after the refill')
        eq(count(s.logs, "equip: SB's refill (its tile's focus change) ran after our open under the presets page (1): "..
            "SB's list frame drawn open again"), 1)
        p.tick()
        eq(#sent, 4, 'no refill: nothing sent')
        for _ = 1, EquipPage.REMOUNT + 1 do s.W.lv.vis = 0; p.tick() end
        eq(#sent, 2 + 2 * EquipPage.REMOUNT, 'at most REMOUNT times an entry')
        eq(p.pad('back'), true)
        same({sent[#sent - 1], sent[#sent]}, {'inven DimOn', 'set InvenClose'}, 'the close sent')
        -- SB's list on screen at the open (no frame of ours): its refill sends nothing.
        local p2, s2, _, _, _, _, R2 = on_button({}, 'presets')
        local sent2 = {}
        s2.W.set.EventNotification = function(_, n) sent2[#sent2 + 1] = n end
        s2.W.inven.EventNotification = function(_, n) sent2[#sent2 + 1] = n end
        s2.W.inven.vis = 4
        eq(p2.pad('select'), true) eq(R2.up, true)
        s2.W.lv.vis = 0
        p2.tick()
        same(sent2, {}, "SB's list open under the page: no event")
    end,
    -- S5: the close is sent only when our open was the last one sent and SB is still on its grid. SB's own
    -- InvenOpen after ours (the click's press reached SB's tile: SB in list state 2) keeps SB's list open at our
    -- close; SB's own InvenClose after ours sends none either. The hook leaves our own events.
    sbs_own_list_open_after_our_click_open_gets_no_close = function()
        local function hooked(s)
            s.W.set.GetClass = function() return F.obj('X', {GetFullName = function()
                return 'WidgetBlueprintGeneratedClass /Game/UI/WB_Equip_Set.WB_Equip_Set_C' end}) end
        end
        local function say(s, name)
            s.hooks['/Game/UI/WB_Equip_Set.WB_Equip_Set_C:EventNotification'](s.W.set,
                {get = function() return {ToString = function() return name end} end})
        end
        for _, ev in ipairs({'none', 'InvenOpen', 'InvenClose'}) do
            local p, s, _, _, _, B, R = on_button({}, nil)
            hooked(s)
            local sent = {}
            s.W.set.EventNotification = function(_, n)
                sent[#sent + 1] = n
                say(s, n) -- Our own event goes through the hook too (SB's ProcessEvent): it is left.
            end
            s.W.inven.EventNotification = function(_, n) sent[#sent + 1] = n end
            B.hover_id = 'presets'
            eq(p.click('left'), true) eq(R.up, true, ev)
            same(sent, {'InvenOpen', 'DimOff'}, ev .. ': our open')
            eq(count(s.logs, "equip: SB's list frame events watched (EventNotification on WB_Equip_Set)"), 1, ev)
            if ev ~= 'none' then
                say(s, ev) -- SB's own, from the same click.
                s.W.lv.vis = 0 -- SB's refill shows its ListView.
            end
            p.tick()
            eq(p.pad('back'), true)
            if ev == 'none' then
                same(sent, {'InvenOpen', 'DimOff', 'DimOn', 'InvenClose'}, 'ours last: close sent')
                eq(count(s.logs, "equip: SB's list frame at the presets page's close: our open was the last one "..
                    'sent, SB on its grid: close sent'), 1)
                eq(s.W.inven.vis, 1, 'the grid as before the page')
            elseif ev == 'InvenOpen' then
                same(sent, {'InvenOpen', 'DimOff'}, "SB's open after ours: no close")
                eq(count(s.logs, "equip: SB sent its own InvenOpen after ours under the presets page: SB's list is "..
                    'open (SB took the click)'), 1)
                eq(count(s.logs, "equip: SB's list frame at the presets page's close: SB opened its own list after "..
                    'ours: no close sent, its list stays open'), 1)
                eq(s.W.inven.vis, 4, "SB's list stays shown") eq(s.W.lv.vis, 0, "SB's ListView as SB showed it")
            else
                same(sent, {'InvenOpen', 'DimOff'}, "SB's close after ours: no close")
                eq(count(s.logs, "equip: SB's list frame at the presets page's close: SB closed its list itself "..
                    'after ours: no close sent'), 1)
            end
        end
        -- No RegisterHook answer (the class does not read): the close is sent as before, said so.
        local p, s, _, _, _, B = on_button({}, nil)
        B.hover_id = 'presets'
        eq(p.click('left'), true) eq(p.pad('back'), true)
        local said = 0
        for _, l in ipairs(s.logs) do
            if l:find("equip: SB's list frame at the presets page's close: SB's events not watched (", 1, true)
                and l:find('): close sent', 1, true) then said = said + 1 end
        end
        eq(said, 1, 'not watched: close sent')
        local closes = 0
        for _, l in ipairs(s.logs) do
            if l:find("equip: SB's list frame drawn closed for the presets page:", 1, true) then closes = closes + 1 end
        end
        eq(closes, 1, 'the close tried as before')
    end,
    -- The button's focus may come a frame after the click: at the next pass SB's list takes it back once
    -- more. 'focused again' only when SetUserFocus ran.
    a_late_focus_on_our_tile_over_sbs_list_is_given_back = function()
        local p, s, _, _, _, B, R = on_button({}, nil)
        local focused = 0
        s.W.lv.SetUserFocus = function() focused = focused + 1 end
        B.hover_id = 'presets'
        s.W.inven.vis = 4 -- SB's Nano Suit list.
        eq(p.click('left'), true) eq(focused, 1)
        B.focus_id = 'presets' -- Slate's focus on our tile a frame late.
        p.tick()
        eq(focused, 2, 'given back once more') eq(#R.opens, 0)
        eq(count(s.logs, "equip: presets had the focus a frame after the click over SB's list: SB's list focused "..
            'again'), 1)
        p.tick()
        eq(focused, 2, 'once a click')
        -- SetUserFocus did not run (it raised): no 'focused again'.
        s.W.lv.SetUserFocus = function() error('no focus') end
        eq(p.click('left'), true)
        eq(count(s.logs, "equip: SB's list opened by the click: no region page; SB's list not focused"), 1)
    end,
    -- Game check of 30fbada4: a click on our tile while SB's list shows focused our tile; the first Esc then did
    -- nothing. SB's list takes the keys' focus back.
    a_click_on_our_tile_over_sbs_list_gives_it_the_focus_back = function()
        local p, s, _, _, _, B, R = on_button({}, nil)
        local focused = 0
        s.W.lv.SetUserFocus = function() focused = focused + 1 end
        B.hover_id = 'presets'
        s.W.inven.vis = 4 -- SB's Nano Suit list.
        eq(p.click('left'), true) eq(#R.opens, 0) eq(focused, 1, "SB's ListView focused again")
        eq(count(s.logs, "equip: SB's list opened by the click: no region page; SB's list focused again"), 1)
    end,
    -- In game the first Esc on the grid right after a region page was swallowed: the focus was back on our button,
    -- whose hold 1 kept SB's Cancel and whose back only moved the focus. Now back there is SB's (pick passes Cancel).
    back_on_our_button_is_sbs_back = function()
        F.reset()
        local p, s, _, _, _, _, R = on_button({}, 'head')
        eq(p.pad('back'), false) eq(p.key('back'), false)
        eq(F.count('SetUserFocus WB_Equip_LookButton7'), 0) eq(#R.opens, 0)
        eq(held(s), 3, "SB's Cancel passes")
    end,
    the_first_esc_after_a_region_page_reaches_sb = function()
        for _, how in ipairs({'pad', 'key'}) do
            local p, s, _, _, _, B, R = on_button({}, 'head')
            p.pad('select') eq(R.up, true)
            if how == 'pad' then p.pad('back') else p.key('back') end
            eq(held(s), 1, how .. ': the closing press is held') same(B.focuses, {'head'})
            s.now = s.now + EquipPage.DROP + 0.01; p.tick()
            eq(held(s), 3, how .. ": the next back on our button passes SB's Cancel")
            if how == 'pad' then eq(p.pad('back'), false) else eq(p.key('back'), false) end
        end
    end,
    -- A single left click on our button opens its region (HARD RULE: as Space does), also when the hover read misses
    -- the click and only the focus the click gave shows it.
    one_click_on_our_button_opens_it = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.hover_id = 'arms'
        eq(p.click('left'), true) same(R.opens, {'arms'}, 'hovered')
        p.pad('back'); s.now = 1; B.hover_id = nil; B.focus_id = nil; p.tick()
        B.focus_id = 'legs'; s.now = 1.1 -- The press focused it; the click runs before the next tick.
        eq(p.click('left'), true) same(R.opens, {'arms', 'legs'}, 'focused by the click')
        p.pad('back'); s.now = 2; p.tick() -- This tick read the pad's focus on legs.
        s.now = 2.1 -- A click elsewhere a tenth of a second later: the focus did not change by this click.
        eq(p.click('left'), false) same(R.opens, {'arms', 'legs'}, 'no time window')
        s.now = 3; p.tick() -- Focused by the pad a second ago: a click elsewhere opens nothing.
        eq(p.click('left'), false) same(R.opens, {'arms', 'legs'})
        -- The mouse on our button at the last frame's read; the read at the click misses it (game check of 1f93a90).
        B.hover_id = 'hips'; s.now = 4; p.tick()
        B.hover_id = nil
        eq(p.click('left'), true) same(R.opens, {'arms', 'legs', 'hips'}, 'hovered at the last frame')
        p.pad('back'); s.now = 5; p.tick()
        eq(p.click('left'), false) same(R.opens, {'arms', 'legs', 'hips'}, 'no hover at that frame: nothing')
    end,
    -- A click whose focus on our small tile shows only at a later frame (game check of b2183eca: a click on a small
    -- tile only focused it) opens that tile; the click logs what our buttons read.
    a_click_that_focuses_our_button_a_frame_later_opens_it = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.info = function() return 'presets copy 0/0, button 0' end
        s.now = 1; p.tick()
        eq(p.click('left'), false) eq(#R.opens, 0, 'no hover, no focus yet')
        eq(count(s.logs, 'equip: left click on none of our buttons: presets copy 0/0, button 0'), 1)
        B.focus_id = 'presets'; s.now = 1.2; p.tick()
        same(R.opens, {'presets'}, 'focused by the click at the next frame')
        p.pad('back'); B.focus_id = nil; s.now = 3; p.tick()
        eq(p.click('left'), false)
        B.focus_id = 'head'; s.now = 3 + EquipPage.CLICK_FOCUS + 0.1; p.tick()
        same(R.opens, {'presets'}, 'a focus after the window is the pad\'s: nothing opens')
    end,
    -- S5 (sweep of c972e17c): after leaving a list one click on the Presets tile read no hover and no focus, and SB
    -- opened its own Nano Suit list for it. A left click on the grid that reads nothing hovered (ours or SB's): our
    -- tile hovered a frame later (CLICK_FOCUS s at most) opens its page. No hold is sent for it
    -- (the click bind runs after SB may have taken the press). SB's list opened by the same click: no page over it,
    -- logged.
    a_click_on_our_tile_with_no_hover_opens_it_a_frame_later = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.info = function() return 'presets copy 0/0, button 0' end
        B.sb_hovered = function() return false end
        s.now = 1; p.tick() eq(held(s), 0, 'the grid: no hold')
        eq(p.click('left'), false) eq(held(s), 0, 'no hold sent by the click')
        B.hover_id = 'presets'; s.now = 1.1; p.tick()
        same(R.opens, {'presets'}, 'hovered a frame later: its page')
        eq(held(s), 1, "the page's hold")
        -- The window ends with no tile of ours: nothing opens.
        p.pad('back'); B.hover_id = nil; s.now = 3; p.tick()
        p.click('left')
        s.now = 3 + EquipPage.CLICK_FOCUS + 0.1; B.hover_id = 'head'; p.tick() eq(#R.opens, 1, 'after the window')
        B.hover_id = nil; p.tick()
        -- SB's own tile under the mouse: a later hover of ours is no click on it.
        B.sb_hovered = function() return true end
        s.now = 5; p.tick() p.click('left')
        B.hover_id = 'head'; s.now = 5.1; p.tick() eq(#R.opens, 1, "SB's hovered tile: SB's click")
        B.hover_id = nil; s.now = 6; p.tick()
        -- A pointer that moved a drag's length since the click: a hover then is no click on it.
        B.sb_hovered = function() return false end
        s.mouse = {100, 100}; s.now = 7; p.tick() p.click('left')
        s.mouse = {400, 400}; B.hover_id = 'head'; s.now = 7.1; p.tick()
        same(R.opens, {'presets'}, 'moved onto the tile: no open')
        B.hover_id = nil; s.now = 9; p.tick()
    end,
    -- Measured in game (5 Dec 2026: 'f_input 504.0' to 741 ms on each grid click on none of ours, the pause menu's tabs
    -- among them): sb_hovered walks SB's whole grid. It is read only when our tile shows the hover after the click.
    a_grid_click_reads_sbs_hover_only_when_ours_comes = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.info = function() return 'presets copy 0/0, button 0' end
        local reads = 0
        B.sb_hovered = function() reads = reads + 1; return false end
        s.now = 1; p.tick()
        eq(p.click('left'), false) eq(reads, 0, 'no walk at the click')
        s.now = 1.1; p.tick() eq(reads, 0, 'none while no tile of ours shows the hover')
        s.now = 1.2; p.tick() s.now = 1 + EquipPage.CLICK_FOCUS + 0.1; p.tick() eq(reads, 0, 'none at the window end')
        p.click('left')
        B.hover_id = 'presets'; s.now = 2.1; p.tick()
        eq(reads, 1, 'read once our tile shows the hover') same(R.opens, {'presets'})
    end,
    a_click_that_sbs_list_took_opens_no_page_over_it = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.info = function() return 'presets copy 0/0, button 0' end
        B.sb_hovered = function() return false end
        s.now = 1; p.tick() p.click('left')
        -- SB opens its focused tile's list on the same click; our tile reads the hover a frame later.
        s.W.inven.vis = 0; B.hover_id = 'presets'; s.now = 1.1; p.tick()
        eq(#R.opens, 0, "no page over SB's list")
        local n = 0
        for _, l in ipairs(s.logs) do
            if l:find("SB's list opened by the click on presets: no region page", 1, true) then n = n + 1 end
        end
        eq(n, 1, 'logged once')
        -- The click is spent: SB's list closing within the window opens nothing.
        s.W.inven.vis = 1; s.now = 1.2; p.tick() eq(#R.opens, 0)
    end,
    -- S5 (game check of 70ba5632): UE4SS's left mouse bind ran no line for two of four clicks on the Presets tile. On
    -- SB's grid the native count presses: the bind's click is left to it, a backlog from before is dropped, and the
    -- late bind of a click that opened a page presses nothing there.
    grid_clicks_come_from_the_native_count = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1
        s.clicking, s.clicks = true, 3 -- Made on another tab.
        s.now = 1; p.tick()
        eq(#R.opens, 0, 'the backlog dropped') eq(s.clicks, 0)
        B.hover_id = 'presets'; s.now = 1.1; p.tick()
        eq(p.click('left'), true) eq(#R.opens, 0, "the bind's click left to the count")
        s.clicks = 1; s.now = 1.2; p.tick()
        same(R.opens, {'presets'}, 'one counted click opens the tile')
        eq(count(s.logs, 'equip: 1 left click(s) counted on the grid'), 1)
        eq(p.click('left'), true) same(R.opens, {'presets'}, 'its late bind presses nothing on the page')
    end,
    -- S5 (game check of 2779a9bc): a counted click on Presets under the still pointer read 'presets copy 0/1, button
    -- 0'. The pointer inside our tile's rectangle opens it with IsHovered 0; outside every tile it opens nothing. One
    -- line per click with the pointer, the rectangles and the verdict.
    a_grid_click_inside_our_tiles_rectangle_opens_it_without_hover = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; s.clicking, s.clicks = true, 0
        B.sb_hovered = function() return false end
        function B.under(x, y)
            local hit = x >= 10 and x < 80 and y >= 10 and y < 80 and 'presets' or nil
            return hit, 'pointer ' .. x .. ',' .. y .. ': ' .. (hit or 'none')
        end
        s.now = 1; p.tick()
        s.mouse = {200, 40}; s.clicks = 1; s.now = 1.1; p.tick()
        eq(#R.opens, 0, 'outside the rectangle: nothing')
        eq(count(s.logs, 'equip: grid click by place: pointer 200,40: none'), 1)
        s.mouse = {40, 40}; s.clicks = 1; s.now = 2; p.tick()
        same(R.opens, {'presets'}, 'inside the rectangle with hover 0: the tile opens')
        eq(count(s.logs, 'equip: grid click by place: pointer 40,40: presets'), 1)
    end,
    -- Review of bdd97964: a counted grid click that opened no page arms no CLICK_SAME guard. the late hint hover
    -- (Save preset) still acts, and a second hint click 0.35 s later acts too.
    a_counted_grid_click_with_a_late_hint_hover_acts = function()
        local p, s, L = make({}, nil, {cam = fake_cam()})
        L.kind = nil; s.W.inven.vis = 1; s.clicking, s.clicks = true, 0
        s.now = 1; p.tick()
        s.clicks = 1; s.now = 1.1; p.tick()
        s.hint_hover = 'save_preset'; s.now = 1.12; p.tick(); s.now = 1.14; p.tick(); s.hint_hover = nil
        eq(#s.saves, 1, 'the late hover of a counted click saves')
        eq(count(s.logs, 'equip: grid click opened no page: no CLICK_SAME guard'), 1)
        s.hint_hover = 'save_preset'; s.now = 1.45; s.clicks = 1; p.tick(); s.hint_hover = nil
        eq(#s.saves, 2, 'a second hint click 0.35 s later saves')
    end,
    -- Game check of de200e32: a click on SB's Exospine tile opened our Presets page from a stale hover. A place
    -- verdict of none opens nothing, whatever the hover and focus read.
    a_click_placed_outside_our_tiles_ignores_a_stale_hover = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; s.clicking, s.clicks = true, 0
        B.sb_hovered = function() return false end
        function B.under(x, y) return nil, 'pointer ' .. x .. ',' .. y .. ': none' end
        B.hover_id = 'presets'; B.focus_id = 'presets'; s.now = 1; p.tick()
        s.mouse = {166, 516}; s.clicks = 1; s.now = 1.1; p.tick()
        eq(#R.opens, 0, 'placed outside: no page')
    end,
    -- Game check of ffff77e3: the keys left the focus on Legs; SB's window went behind another one and the
    -- focus read nothing. A click on empty space brought the window back, SB gave Legs its focus again a frame later
    -- and our page opened Legs. A place verdict of none opens nothing on a later focus either.
    a_focus_after_a_click_placed_outside_opens_nothing = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; s.clicking, s.clicks = true, 0
        B.sb_hovered = function() return false end
        function B.under(x, y) return nil, 'pointer ' .. x .. ',' .. y .. ': none' end
        B.focus_id = 'legs'; s.now = 1; p.tick()
        B.focus_id = nil; s.now = 1.5; p.tick()
        s.mouse = {1583, 1794}; s.clicks = 1; s.now = 2; p.tick()
        B.focus_id = 'legs'; s.now = 2.05; p.tick()
        eq(#R.opens, 0, 'the focus given back after a click placed outside: no page')
        eq(count(s.logs, 'equip: legs focused after a click whose place read none of ours: not opened'), 1)
    end,
    -- Game check of 70ba5632: a click on SB's own tile opened SB's list with the keys' focus left on the tile;
    -- the next Esc did nothing. SB's ListView takes the focus when the list shows and once more a frame later;
    -- 'focused' only when SetUserFocus ran.
    a_click_on_sbs_own_tile_gives_sbs_list_the_focus = function()
        local p, s, L, _, _, B, R = make({})
        L.kind = nil; s.W.inven.vis = 1; s.now = 1; p.tick()
        local focused = 0
        s.W.lv.SetUserFocus = function() focused = focused + 1 end
        B.sb_hovered = function() return true end
        p.click('left') eq(focused, 0, 'no list yet')
        s.W.inven.vis = 0; s.now = 1.1; p.tick()
        eq(focused, 1) eq(count(s.logs, "equip: SB's list opened by a click on SB's tile: SB's list focused"), 1)
        s.now = 1.2; p.tick()
        eq(focused, 2, 'once more a frame later')
        eq(count(s.logs, "equip: SB's list opened by a click on SB's tile: SB's list focused again a frame later"), 1)
        s.now = 1.3; p.tick() eq(focused, 2, 'twice a click') eq(#R.opens, 0)
        s.W.lv.SetUserFocus = function() error('no focus') end
        p.click('left'); s.now = 1.4; p.tick(); s.now = 1.5; p.tick()
        eq(count(s.logs, "equip: SB's list opened by a click on SB's tile: SB's list not focused"), 2)
        -- A click on SB's tile that opens no list: nothing once the window ends.
        s.W.lv.SetUserFocus = function() focused = focused + 1 end
        s.W.inven.vis = 1; s.now = 2; p.tick() p.click('left')
        s.now = 2 + EquipPage.CLICK_FOCUS + 0.1; p.tick()
        s.W.inven.vis = 0; s.now = 4; p.tick() eq(focused, 2, 'no focus long after the click')
        -- SB's tile read no hover (game check of 09586557): the list it opens still takes the focus.
        local q, t = make({})
        q.tick()
        local got = 0
        t.W.lv.SetUserFocus = function() got = got + 1 end
        t.W.inven.vis = 1; t.now = 1; q.tick()
        q.click('left') t.W.inven.vis = 0; t.now = 1.1; q.tick()
        eq(got, 1, 'focused with no hover on SB tile')
    end,
    the_page_ticks_and_stops_the_buttons_and_region_list = function()
        local p, _, L, _, _, B, R = make({})
        p.tick() eq(B.ticks, 1, 'on the Equipment page')
        p.forget() eq(B.forgets, 1) eq(R.forgets, 1)
        p.stop() eq(B.stops, 1) eq(R.stops, 1)
        local q, t, _, S, _, B2 = make({})
        L.kind = nil
        t.page, S.up = nil, true
        q.tick() eq(B2.ticks, 0, 'not on the Hair Salon')
    end,
    -- The native hold (closet/native.lua's M.pause_hold) goes back to 0 on forget, stop, the menu closing
    -- and a tab change.
    forget_drops_the_hold = function()
        local p, s, _, S = make({})
        p.tick()
        eq(held(s), 0, 'the first tick sends 0: a Lua reload leaves no hold')
        p.hold(1) eq(held(s), 1)
        p.tick() eq(held(s), 1, 'kept while the page shows') eq(#s.holds, 2, 'sent once')
        p.forget() eq(held(s), 0, 'forget')
        p.hold(1) p.stop() eq(held(s), 0, 'stop')
        p.tick() p.hold(1)
        s.page, S.up = nil, false
        p.tick() eq(held(s), 0, 'the menu closed')
        s.page = 1
        p.tick() p.hold(1)
        s.page = 2
        p.tick() eq(held(s), 0, 'another tab')
        -- A shown page closes with it: SB's list back, the hold 0.
        local q, t, L = make({})
        q.tick() L.on('custom:x'); q.tick()
        q.key('right') eq(held(t), 1) eq(t.W.inven.vis, HIDDEN)
        q.forget()
        eq(held(t), 0) eq(t.W.inven.vis, 4, 'SB list as it was') eq(t.K.shows[#t.K.shows], false)
        eq(q.showing(), false)
    end,
    -- On our salon tile Confirm and the triggers reach only Lua: hold 3 (pick). SB's Back (B, Esc) still leaves the
    -- salon: the page does not take it and pick passes Cancel. On SB's tiles SB's Apply, dyes and Back work: hold 0.
    the_salon_holds_on_our_tile = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        eq(held(s), 3, 'our tile')
        eq(p.pad('select'), true) eq(p.key('select'), true) eq(#s.wears, 2, 'Confirm wears ours')
        eq(p.pad('back'), false, 'B reaches SB') eq(p.key('back'), false, 'Esc reaches SB')
        S.sel = nil; p.tick()
        eq(held(s), 0, 'an SB tile')
        S.sel = row('pack:h2'); p.tick() eq(held(s), 3)
        S.up = false; p.tick()
        eq(held(s), 0, 'the salon went down')
    end,
    our_list_row_holds_pick = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        eq(held(s), 3, 'our row')
        eq(p.pad('back'), false, 'B reaches SB') eq(p.key('back'), false, 'Esc reaches SB')
        L.sb(); p.tick()
        eq(held(s), 0, 'an SB row')
        L.on('custom:x'); p.tick() eq(held(s), 3)
        L.kind = nil; p.tick()
        eq(held(s), 0, 'the grid')
    end,
    the_salon_is_known_only_by_shown = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, false
        S.sel = row('pack:h2')
        for _ = 1, 3 do p.tick() end
        for _, n in ipairs(s.holds) do eq(n, 0, 'no hold without salon.shown()') end
    end,
    -- The level is read every frame (the list and salon reads keep their 0.1 s pace): a Confirm in the frame after a
    -- move onto our tile or row is already held.
    the_hold_follows_the_cursor_every_frame = function()
        EquipPage.TICK = 100
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        p.tick() eq(held(s), 0)
        S.sel = row('pack:h2'); p.tick()
        eq(held(s), 3, 'the next frame, inside the 0.1 s pace')
        eq(p.pad('select'), true)
        local q, t, L2 = make({})
        q.tick() eq(held(t), 0)
        L2.on('custom:x'); q.tick()
        eq(held(t), 3, 'our list row the next frame')
        EquipPage.TICK = 0
    end,
    -- An error in the page's reads drops the hold (SB's Confirm and Cancel work again) and logs one line.
    a_tick_error_drops_the_hold = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick() eq(held(s), 3)
        S.selected = function() error('salon gone') end
        p.tick() p.tick()
        eq(held(s), 0, 'hold dropped')
        local n = 0
        for _, l in ipairs(s.logs) do if l:find('salon gone', 1, true) then n = n + 1 end end
        eq(n, 1, 'one line')
    end,
    -- Without the native hold SB's Confirm (Space) would reach SB's hidden list on the Custom list (its worn
    -- suit's Unequip): the Custom sort does not open, one line; SB's own sorts stay.
    no_custom_sort_without_the_native_hold = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        s.hold_answer = 'off'
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), nil, 'no Custom sort') eq(R.up, false, 'no Custom list')
        eq(count(s.logs, "equip: the Custom sort needs the native hold (SB's Confirm on its hidden worn row): SB's own "..
            'sorts stay'), 1)
    end,
    an_off_answer_is_logged_once = function()
        local p, s, L, S = make({})
        s.hold_answer = 'off'
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        S.sel = nil; p.tick()
        eq(count(s.logs, 'equip: the native hold is off: SB gets every action'), 1)
    end,
    hover_previews_our_row = function()
        local p, _, L, _, ST = make({Hair = 'h'})
        L.on('custom:x'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h'}, 'our row')
        L.sb(); p.tick()
        same(map(ST.showing()), {Hair = 'h'}, 'an SB row: the kept head')
    end,
    an_sb_row_shows_sbs_piece_under_the_kept_head = function()
        local p, _, L, _, ST = make({FullOutfit = 'x', Hair = 'h'})
        L.sb(); L.wi = 0; p.tick()
        same(map(ST.showing()), {Hair = 'h'}, 'another SB row: the custom suit off')
        L.at = 0; p.tick()
        same(map(ST.showing()), {Hair = 'h'}, 'SB\'s Equiped row: the stock suit, the kept head')
    end,
    the_grid_shows_the_worn_look = function()
        local p, _, L, _, ST = make({FullOutfit = 'x'})
        L.kind = nil; p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'state 1')
    end,
    nothing_worn_gives_sbs_look = function()
        local p, _, L, _, ST = make({})
        L.on('custom:x'); p.tick()
        L.sb(); p.tick()
        eq(ST.showing(), nil, 'SB\'s own look back')
    end,
    select_wears_by_pad_key_and_click = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        eq(p.pad('select'), true, 'pad: ours') eq(#s.wears, 1)
        same(map(s.wears[1]), {FullOutfit = 'x'})
        eq(L.rows[1].Equiped, true, 'the row says worn')
        L.on('custom:y'); p.tick()
        eq(p.key('select'), true, 'key: ours') eq(#s.wears, 2)
        same(map(s.wears[2]), {FullOutfit = 'y'})
        -- Mouse: the same row before and after the click wears it.
        L.on('custom:x'); p.tick()
        eq(p.click('left'), true) eq(#s.wears, 3)
        -- A click that changes the row only hovers.
        L.on('custom:y')
        eq(p.click('left'), true, 'our row: ours') eq(#s.wears, 3, 'no wear')
    end,
    select_on_an_sb_row_is_not_ours = function()
        local p, s, L = make({})
        L.sb(); p.tick()
        eq(p.pad('select'), false) eq(p.key('select'), false) eq(p.click('left'), false) eq(#s.wears, 0)
    end,
    a_display_row_wears_it = function()
        local p, s, L = make({})
        L.on('stock:y'); p.tick()
        eq(p.pad('select'), true) same(map(s.wears[1]), {FullOutfit = 'y'})
    end,
    close_keeps_the_worn_look = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y'}, 'previewed')
        p.forget()
        for _, c in ipairs(s.wears) do ok(map(c).FullOutfit ~= 'y', 'y never worn') end
        eq(ST.showing(), nil)
    end,
    a_forget_shows_again_on_the_next_tick = function()
        local p, _, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        p.forget(); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y'}, 'shown again after forget')
    end,
    a_tab_change_forgets = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        s.page = 2; p.tick()
        eq(ST.forgets, 1, 'forget ran') eq(ST.showing(), nil) eq(p.shown(), false)
        p.tick()
        eq(ST.forgets, 1, 'once, not each tick')
    end,
    sb_equip_drops_only_the_suit = function()
        local p, s, L = make({FullOutfit = 'x', Hair = 'h'})
        L.alias = 'BS_01'; p.tick()
        L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {Hair = 'h'})
        p.tick()
        eq(#s.wears, 1, 'once')
    end,
    an_sb_equip_after_a_gap_drops_the_suit = function()
        local p, s, L = make({FullOutfit = 'x', Hair = 'h'})
        L.alias = 'BS_01'; p.tick()
        L.alias = nil; p.tick()
        L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {Hair = 'h'})
    end,
    an_sb_earring_equip_from_none_drops_the_pack_earring = function()
        local p, s, L = make({FullOutfit = 'x', EarringL = 'e'})
        L.kind, L.alias = 'earring', nil; p.tick()
        L.alias = 'BS_E'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    sb_hair_equip_from_none_drops_the_pack_hair = function()
        local p, s, L, S = make({FullOutfit = 'x', Hair = 'h'})
        L.kind, S.up, S.alias = nil, true, nil
        p.tick()
        S.alias = 'HR_02'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    -- Apply on our salon tile takes SB's badge off (salon.mark); SB's Apply of that old hair later is SB's equip.
    sbs_apply_of_the_old_hair_after_a_closet_hair_drops_it = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up, S.alias = nil, true, 'HR_01'
        p.tick()
        local mark = S.mark
        function S.mark(prop, fn) mark(prop, fn); if S.sel and S.sel.Equiped then S.alias = nil end end
        S.sel = {id = 'hair:h', fit = 'h'}; p.tick()
        eq(p.pad('select'), true)
        same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'h'}, 'the closet hair worn')
        p.tick()
        S.sel = nil; S.alias = 'HR_01'; p.tick() -- SB's Apply of the hair it wore before.
        eq(#s.wears, 2) same(map(s.wears[2]), {FullOutfit = 'x'}, 'the SB hair: the closet hair off')
    end,
    -- Review of 23e461c9: an SB rebuild marks its old hair Equiped again; while the chunked fill runs aim has not
    -- taken that badge off yet, so the SB-equip rule waits for the fill (the closet hair stays).
    a_salon_rebuild_during_a_chunked_fill_keeps_the_closet_hair = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up, S.alias = nil, true, 'HR_01'
        p.tick()
        local mark = S.mark
        function S.mark(prop, fn) mark(prop, fn); if S.sel and S.sel.Equiped then S.alias = nil end end
        S.sel = {id = 'hair:h', fit = 'h'}; p.tick()
        eq(p.pad('select'), true)
        eq(#s.wears, 1) p.tick()
        local fill = true
        S.filling = function() return fill end; S.fill_step = function() end
        S.sel = nil; S.alias = 'HR_01'; p.tick(); p.tick() -- The rebuild: SB's old badge back, the fill running.
        eq(#s.wears, 1, 'no drop while the fill runs')
        fill = false; S.alias = nil; p.tick() -- The fill in: aim took the badge off again.
        eq(#s.wears, 1, 'the closet hair stays')
    end,
    sb_equip_with_nothing_left_takes_the_look_off = function()
        local p, s, L = make({FullOutfit = 'x'})
        p.tick(); L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 1)
    end,
    sb_equip_with_no_closet_suit_does_nothing = function()
        local p, s, L = make({Hair = 'h'})
        p.tick(); L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    sb_hair_equip_drops_the_pack_hair = function()
        local p, s, L, S = make({FullOutfit = 'x', Hair = 'h'})
        L.kind, S.up = nil, true
        S.alias = 'HR_01'; p.tick()
        S.alias = 'HR_02'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    -- Face Decorations (SlotType 6): an SB equip drops the closet Glasses overlay so only the selected pair shows.
    sb_face_equip_drops_the_closet_glasses = function()
        local p, s, L = make({FullOutfit = 'x', Glasses = 'g'})
        L.kind, L.alias = 'face', 'FaceAccessory_001'
        p.tick()
        L.alias = 'FaceAccessory_029'; p.tick()
        eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x'})
    end,
    -- A Lily CNS row is not worn on EVE. It previews on the studio's Lily (studio.lily), EVE's preview unchanged;
    -- SB's row gives SB's Lily (false); leaving her list hands nil (her closet choice).
    a_lily_row_is_not_worn_on_eve = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.kind = 'lily'
        L.on('custom:y'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'EVE preview unchanged')
        eq(ST.lily_at, 'y', "previewed on the studio's Lily")
        eq(p.pad('select'), true) eq(#s.wears, 0, 'not worn on EVE') eq(s.offs, 0)
        L.sb(); p.tick()
        eq(ST.lily_at, false, "SB's row: SB's own Lily")
        L.kind = 'suit'; L.on('custom:x'); p.tick()
        eq(ST.lily_at, nil, 'off her list: her closet choice')
    end,
    -- Wear on our Lily row (pad A, Enter or Space, a click on the row) keeps it as Lily's closet choice; the same
    -- press on the worn row takes it off (SB's own Lily back). EVE's choices never change.
    a_lily_row_is_worn_on_lily_by_pad_key_and_click = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.kind = 'lily'
        local r = L.on('custom:y'); p.tick()
        eq(p.pad('select'), true) eq(ST.lily_fit, 'y', 'pad A wears it on Lily') eq(r.Equiped, true, 'marked worn')
        eq(p.key('select'), true) eq(ST.lily_fit, nil, 'Enter or Space on the worn row: SB\'s Lily back')
        eq(r.Equiped, false)
        eq(p.click('left'), true)
        eq(ST.lily_fit, 'y', 'a click on the row under the cursor wears it')
        same(ST.lily_wears, {'y', 'none', 'y'})
        eq(#s.wears, 0, "EVE's choices untouched") eq(s.offs, 0)
    end,
    -- Adam's and the Drone's Clothes lists (closet/equip/comrades.lua): our row previews and is worn on that comrade
    -- only (pad A, Enter or Space, a click), never on EVE or Lily; SB's row gives SB's own; SB's own equip drops the
    -- comrade's choice; Colour & options opens with that comrade's own palette (pad D-pad Right, the Right arrow).
    adam_and_drone_rows_stay_on_their_comrade = function()
        for _, kind in ipairs({'adam', 'drone'}) do
            local p, s, L, _, ST = make({FullOutfit = 'x'})
            L.kind = kind
            local r = L.on('custom:y'); p.tick()
            same(map(ST.showing()), {FullOutfit = 'x'}, kind .. ': EVE preview unchanged')
            eq(ST.at[kind], 'y', kind .. ': previewed on its studio body') eq(ST.lily_at, nil, 'never on Lily')
            eq(p.pad('select'), true) eq(ST.worn[kind], 'y', kind .. ': pad A wears it') eq(r.Equiped, true)
            eq(p.key('select'), true) eq(ST.worn[kind], nil, kind .. ": Enter on the worn row: SB's own back")
            eq(p.click('left'), true) eq(ST.worn[kind], 'y', kind .. ': a click wears it')
            eq(#s.wears, 0, "EVE's choices untouched") eq(s.offs, 0) eq(ST.lily_fit, nil, "Lily's choice untouched")
            L.sb(); p.tick()
            eq(ST.at[kind], false, kind .. ": SB's row: SB's own")
            L.alias = 'Costume_001'; p.tick()
            L.alias = 'Costume_002'; p.tick()
            eq(ST.worn[kind], nil, kind .. ": SB's equip drops its closet choice") eq(#s.wears, 0)
            L.kind = 'suit'; L.on('custom:x'); p.tick()
            eq(ST.at[kind], nil, kind .. ': off its list: its closet choice')
        end
    end,
    -- SB's own Lily equip drops Lily's closet choice, never EVE's suit.
    an_sb_lily_equip_drops_lilys_choice = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        ST.lily_fit = 'y'
        L.kind, L.alias = 'lily', 'LilyCostume_001'; p.tick()
        L.alias = 'LilyCostume_002'; p.tick()
        eq(ST.lily_fit, nil, "Lily's closet choice off") eq(#s.wears, 0, "EVE's suit kept") eq(s.offs, 0)
        same(s.sb_equips, {'lily'}, "SB's equip told (closet/comrade_world.lua seeks her again)")
    end,
    -- World comrades check of 111755e4: Lily's Clothes opens on her worn closet outfit (list.aim with her closet
    -- choice, before the SB-equip rule). aim took SB's badge off after the rule's first read: SB's equip of that same
    -- item later is still SB's equip and drops her closet choice.
    a_lily_list_opens_on_her_worn_closet_outfit = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        ST.lily_fit = 'y'
        local aims, filled, took = {}, false, false
        function L.aim(fit) -- SB's badge off once a fill.
            aims[#aims + 1] = fit or 'none'
            if filled and not took then took, L.alias = true, nil; return true end
            return false
        end
        L.kind, L.alias = 'lily', 'LilyCostume_001'; p.tick()
        eq(aims[1], 'y', 'aimed at her closet choice')
        filled = true; p.tick()
        eq(L.alias, nil, "SB's badge off") eq(ST.lily_fit, 'y', 'not an SB equip')
        L.alias = 'LilyCostume_001'; p.tick()
        eq(ST.lily_fit, nil, "SB's equip of the item it badged before: her closet choice off")
        same(s.sb_equips, {'lily'})
        L.kind = 'suit'; local n = #aims; p.tick() eq(#aims, n, "EVE's Nano Suit list: no aim")
    end,
    -- Review of 8e457337: aim took SB's badge off; a refill of Lily's list (SB's sort) brings SB's badge back on its
    -- fresh rows while it fills (list.settling). Not an SB equip: her closet choice stays. Aim takes the badge off again
    -- after the fill; SB's equip after that still drops it.
    a_comrade_list_refill_keeps_her_closet_outfit = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        ST.lily_fit = 'y'
        local settling = false
        function L.aim() if L.alias and not settling then L.alias = nil; return true end return false end
        function L.settling() return settling end
        L.kind, L.alias = 'lily', 'LilyCostume_001'; p.tick()
        eq(L.alias, nil, "SB's badge off") eq(ST.lily_fit, 'y')
        settling, L.alias = true, 'LilyCostume_001'; p.tick(); p.tick()
        eq(ST.lily_fit, 'y', 'a refill: her closet choice kept') eq(s.sb_equips, nil, 'no SB equip told')
        ok(table.concat(s.logs, ' | '):find("lily list refill: SB's LilyCostume_001 badge is not an SB equip", 1,
            true), table.concat(s.logs, ' | '))
        settling = false; p.tick()
        eq(L.alias, nil, 'aim took it off again') eq(ST.lily_fit, 'y')
        function L.aim() return false end
        L.alias = 'LilyCostume_002'; p.tick()
        eq(ST.lily_fit, nil, "SB's equip after the refill: her closet choice off")
    end,
    a_salon_rebuild_is_not_an_sb_equip = function()
        local p, s, L, S = make({Hair = 'h'})
        L.kind, S.up = nil, true
        p.tick(); p.tick() -- A rebuild keeps the worn alias.
        S.up = false; p.tick()
        S.up, S.alias = true, 'HR_02'; p.tick(); p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    -- The salon opens on the worn closet hair (Schizo, 1 Dec 2026): each pass hands salon.aim the worn hair's fit
    -- (nil with none), before the SB-equip rule reads SB's badge.
    the_salon_aims_at_the_worn_closet_hair = function()
        local p, _, L, S = make({FullOutfit = 'x', Hair = 'h'})
        S.aims = {}
        function S.aim(fit) S.aims[#S.aims + 1] = fit or 'none'; S.alias = nil; return false end
        L.kind, S.up = nil, true
        p.tick()
        same(S.aims, {'h'})
        local p2, _, L2, S2 = make({FullOutfit = 'x'})
        S2.aims = {}
        function S2.aim(fit) S2.aims[#S2.aims + 1] = fit or 'none'; return false end
        L2.kind, S2.up = nil, true
        p2.tick()
        same(S2.aims, {'none'})
    end,
    salon_hover_previews_our_tile = function()
        local p, _, L, S, ST = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('stock:h2'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h2'}, 'our tile')
        S.sel = nil; p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'an SB tile: the kept suit')
    end,
    -- The mouse moves only the hovered entry (salon.hovered), not the TileView's selection: it still previews and a
    -- click wears.
    salon_mouse_hover_previews_and_a_click_wears = function()
        local p, s, L, S, ST = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.selected = function() return nil end
        S.sel = row('pack:h2'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h2'}, 'the mouse on our tile')
        eq(p.click('left'), true) eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'h2'})
    end,
    salon_select_wears_by_pad_key_and_click = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind, S.up = nil, true
        S.sel = row('pack:h2'); p.tick()
        eq(p.pad('select'), true) eq(#s.wears, 1) same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'h2'})
        eq(S.sel.Equiped, true, 'the tile says worn')
        S.sel.Equiped = nil
        eq(p.key('select'), true) eq(#s.wears, 2) eq(S.sel.Equiped, true)
        S.sel.Equiped = nil
        p.tick()
        eq(p.click('left'), true) eq(#s.wears, 3) eq(S.sel.Equiped, true)
        eq(S.marks, 3, 'only the prop write on the grid')
    end,
    salon_sb_tile_is_not_ours = function()
        local p, s, L, S = make({})
        L.kind, S.up = nil, true
        p.tick()
        eq(p.pad('select'), false) eq(p.key('select'), false) eq(p.click('left'), false) eq(#s.wears, 0)
    end,
    the_page_ticks_the_salon = function()
        local p, _, _, S = make({})
        p.tick() eq(S.ticks, 1)
        p.stop() eq(S.stops, 1)
    end,
    the_page_ticks_the_wiring_instances = function()
        local p, _, L, _, ST = make({})
        p.tick() eq(L.ticks, 1) eq(ST.ticks, 1)
        p.stop() eq(L.stops, 1) eq(ST.stops, 1)
    end,
    a_stop_that_raises_stops_the_others = function()
        local p, s, L, S, ST = make({})
        L.stop = function() error('list raised') end
        p.stop()
        eq(S.stops, 1) eq(ST.stops, 1) has(s.logs, 'list raised')
    end,
    a_rebuild_or_sort_is_not_an_sb_equip = function()
        local p, s, L = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        L.alias = nil; p.tick() -- Mid-rebuild: no worn row read.
        L.alias = 'BS_01'
        L.rows = {row('custom:y')}; L.at = 0; p.tick() -- Rebuilt and sorted: the same worn alias.
        L.kind, L.alias = 'hair', 'HR_02'; p.tick()
        eq(#s.wears, 0) eq(s.offs, 0)
    end,
    -- Schizo's decision: the Nano Suit sort is SB's own control (Triangle, SB's keyboard sort key, its label's click:
    -- all SB's input, kept natively by the top hold). After SB's own modes (SB's SortIndex coming back to one seen in
    -- this cycle) come Custom (only our custom outfits, in the closet's own list over SB's hidden one) and Stock (SB's
    -- rows and our unowned stock rows), then SB's own again. No 'Show:' row.
    sorts_follow_sbs_own_cycle = function()
        local p, s, L = make({})
        L.sort = 0; L.sb(); p.tick()
        eq(p.sort(), nil) eq(p.filter(), 'all')
        L.sort = 1; p.tick() L.sort = 2; p.tick()
        eq(p.sort(), nil, "SB's own modes")
        L.sort = 0; p.tick() -- SB's cycle wrapped.
        eq(p.sort(), 'custom') same(s.tops, {false, true}, 'the first tick off, then the top hold on')
        eq(s.W.lv.vis, HIDDEN, "SB's ListView hidden under ours") same(s.R.opens, {'custom'})
        same(ids_of(s.R.rows), {'custom:x', 'custom:y'}, 'only the custom outfits (no Sort: Stock row)')
        eq(held(s), 1, "every SB action held: no Confirm reaches SB's equip")
        local items = #s.W.lv.items
        -- Triangle (kept by the top hold, counted): Stock.
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock') eq(p.filter(), 'stock') eq(s.W.lv.vis, 0, "SB's list back") eq(s.R.up, false)
        eq(#s.W.lv.items, items, "SB's list items untouched")
        -- Again: SB's own sort; the rows refilled each time.
        local n = L.refreshes
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil) eq(p.filter(), 'all') eq(L.refreshes, n + 1) same(s.tops, {false, true, false})
        -- The next cycle needs SB to go round again.
        L.sort = 1; p.tick() eq(p.sort(), nil)
    end,
    -- Lily's Clothes takes the same closet cycle as the Nano Suit list (Stock and Custom after SB's own modes).
    lily_sorts_follow_sbs_own_cycle = function()
        local p, s, L = make({})
        L.kind = 'lily'
        L.sort = 0; L.sb(); p.tick()
        eq(p.sort(), nil) eq(p.filter(), 'all')
        L.sort = 1; p.tick()
        eq(p.sort(), nil, "SB's own modes")
        L.sort = 0; p.tick()
        eq(p.sort(), 'custom', "Lily's cycle wrapped: Custom")
        same(s.R.opens, {'custom'})
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock') eq(p.filter(), 'stock')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil, "SB's own sort again")
    end,
    -- Measured in game (Default and By Name only with a CNS earring pack installed): SB's Earring list takes the same
    -- closet cycle: Custom (the CNS earrings, in EarringL), then Stock, then SB's own. Select wears the earring with
    -- the look, Select again takes it off; its Colour & options page opens on it. With no CNS earring the cycle stays
    -- SB's own.
    earring_sorts_follow_sbs_own_cycle_with_cns_earrings = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        s.ear_ids = {'custom:e'}
        L.kind = 'earring'
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick()
        eq(p.sort(), nil, "SB's own modes")
        L.sort = 0; p.tick()
        eq(p.sort(), 'custom', 'the Earring cycle wrapped: Custom')
        same(ids_of(R.rows), {'custom:e'}, ': no Sort: Stock row') eq(R.rows[1].slot, 'EarringL')
        R.sel = R.rows[1]; p.tick()
        eq(p.key('select'), true)
        same(map(s.wears[#s.wears]), {FullOutfit = 'x', EarringL = 'e'}, 'worn with the look') same(R.marked, {'EarringL', 'e'})
        s.worn = s.wears[#s.wears]
        eq(p.key('select'), true)
        same(map(s.wears[#s.wears]), {FullOutfit = 'x'}, 'Select again takes it off')
        eq(p.key('right'), true, 'Colour & options')
        eq(opened(s)[2], 'e') same(map(opened(s)[3]), {FullOutfit = 'x', EarringL = 'e'})
        p.pad('back')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock') eq(p.filter(), 'stock')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil, "SB's own sort again")
        -- No CNS earring: SB's own cycle only, said once.
        p, s, L = make({})
        L.kind = 'earring'
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), nil, 'no Custom without CNS earrings')
        eq(count(s.logs, "equip: no CNS earring installed: the Earring list keeps SB's own sorts"), 1)
    end,
    -- A closet sort started on the Nano Suit list does not stay on when the cursor moves to Lily's Clothes.
    a_closet_sort_does_not_carry_to_lily = function()
        local p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        L.kind = 'lily'; p.tick()
        eq(p.sort(), nil, 'Lily starts on SB\'s own sort')
    end,
    -- Game log 05:58:55-57: the F press that opened Custom was followed 1.5 s later by 'top hold presses 1' (Custom to
    -- Stock) with no key pressed. A count kept from before the top hold is dropped when it turns on. A count read in
    -- the first TOP_SETTLE s after it is dropped too, not kept for later.
    a_count_from_before_the_top_hold_keeps_custom = function()
        local p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick()
        s.top_n = 1 -- Counted before the hold.
        L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick(); p.tick()
        eq(p.sort(), 'custom', 'the count from before the hold dropped')
        -- Again, the count arriving just after the hold turned on.
        p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        s.top_n = 1; s.now = s.now + 0.1; p.tick()
        eq(p.sort(), 'custom', 'a count in the first TOP_SETTLE s dropped')
        s.now = s.now + EquipPage.TOP_SETTLE; p.tick()
        eq(p.sort(), 'custom', 'not kept for later')
        s.top_n = 1; p.tick()
        eq(p.sort(), 'stock', 'the next press steps')
    end,
    -- Game log 06:11:41-43: Custom opened, then SB sent one more press 1.5 s later with no key pressed: Custom stays.
    a_late_press_with_no_user_press_keeps_custom = function()
        local p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        s.now = s.now + 1.5; s.top_n = 1; p.tick()
        eq(p.sort(), 'custom', 'the late press 1.5 s after Custom opened dropped')
        s.now = s.now + 0.6; s.top_n = 1; p.tick()
        eq(p.sort(), 'stock', 'a press after the settle steps')
    end,
    -- In game SB's own sort key (F on the keyboard) rebuilt SB's Nano Suit list and a row's read then raised in our
    -- list read on every tick ('unreal.lua:48: attempt to call a TrivialObject value (method 'ToString')'): the sort
    -- read after it never ran (no Custom), the preview kept the last look. The real list over SB's rebuilt rows: the
    -- whole cycle Default, By Name, By Stats, Custom, Stock, Default; the preview follows SB's selection.
    sbs_sort_rebuild_keeps_the_cycle_and_the_preview = function()
        local trivial = setmetatable({}, {__name = 'TrivialObject'})
        local p, s, _, _, ST, _, R = make({}, nil, {real_list = function()
            return {{id = 'custom:y', fit = 'y', text = 'Y'}}
        end})
        local W = s.W
        W.inven.SortIndex = 0
        p.tick()
        eq(#W.lv.items, 9, "our row after SB's 8")
        -- The user's Down moves SB's selection (a still read keeps its last).
        W.lv.select(8); p.pad('down'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'y'}, 'our row on the studio')
        -- SB sorts: new row objects, one whose alias reads as a TrivialObject, the selection on an SB row.
        local function sb_sort(mode)
            local items = {}
            for i = 0, 7 do items[#items + 1] = F.row(i) end
            items[3].ItemAlias = {ToString = trivial}
            W.lv.items = items
            W.lv.select(2)
            W.inven.SortIndex = mode
            p.tick()
        end
        sb_sort(1)
        for _, l in ipairs(s.logs) do ok(not l:find('^equip: tick:'), l) end
        eq(ST.showing(), nil, "SB's row: SB's own look, not the stale one")
        eq(#W.lv.items, 9, 'our row added again')
        sb_sort(2)
        eq(p.sort(), nil, "SB's own modes")
        sb_sort(0)
        eq(p.sort(), 'custom', 'SB went round: Custom') same(R.opens, {'custom'}) eq(s.tops[#s.tops], true)
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil, "SB's own sort again") eq(s.tops[#s.tops], false)
        for _, l in ipairs(s.logs) do ok(not l:find('^equip: tick:'), l) end
    end,
    -- In game SB's own sort key wrapped SB's cycle: the hint said a closet sort was on, yet SB's rows and SB's sort
    -- label showed and the Custom list never did. SB's refill after its sort shows its list again over ours. The real
    -- list and the real region list: Custom shows our ListView with the custom outfits in SB's ListView's place, SB's
    -- ListView kept Hidden; Stock shows SB's list with our unowned stock rows; SB's own sort again takes our list out,
    -- SB's list shown.
    -- Measured in game (f_line 12.2 KB a pass with the Custom list up): the hint line takes the row the region
    -- list's last read saw (region.seen); only the reads read our list's entries.
    the_custom_list_hint_line_reads_no_entry_between_reads = function()
        local tick = EquipPage.TICK
        local p, s = make({}, nil, {real_region = true, real_list = function()
            return {{id = 'custom:y', fit = 'y', text = 'Y'}}
        end})
        local W = s.W
        local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; p.tick()
        W.inven.SortIndex = 0; p.tick()
        eq(p.sort(), 'custom')
        EquipPage.TICK = 0.1
        step(30)
        local w = W.overlay.children[2]
        local lv = w.ListView_Inven or w
        local drawn, reads = 0, 0
        local d, n = lv.GetDisplayedEntryWidgets, lv.GetNumItems
        lv.GetDisplayedEntryWidgets = function(...) drawn = drawn + 1; return d(...) end
        lv.GetNumItems = function(...) reads = reads + 1; return n(...) end
        step(110)
        EquipPage.TICK = tick
        ok(reads > 0, 'the list read')
        -- A read: its first drawn row, its selection, the selected entry's name (no entry tree in the fake).
        ok(drawn <= 3 * reads, drawn .. ' entry reads in ' .. reads .. ' list reads (110 frames, 247 before)')
    end,
    custom_list_stays_over_sbs_list_after_sbs_refill = function()
        local pg
        local p, s = make({}, nil, {real_region = true, real_list = function()
            if pg and pg.filter() == 'stock' then return {{id = 'stock:a', fit = 'a', text = 'Stock A'}} end
            return {{id = 'custom:y', fit = 'y', text = 'Y'}}
        end})
        pg = p
        local W = s.W
        local function names(lv) local out = {} for i, x in ipairs(lv.items) do out[i] = x.ItemName end return out end
        local function ours() local c = W.overlay.children[2]; return c ~= W.lv and c or nil end
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; p.tick()
        W.inven.SortIndex = 0; p.tick()
        eq(p.sort(), 'custom', "SB's cycle wrapped: Custom")
        local w = ours()
        ok(w, "our ListView in SB's list") eq(w:IsVisible(), true)
        same(names(w), {'', ''}, 'the two custom outfits (no text in the fake)')
        eq(W.lv.vis, HIDDEN, "SB's ListView hidden") eq(W.inven.vis, 4, "SB's list frame shown")
        local seen = 0
        for _, l in ipairs(s.logs) do
            if l:find("^equip: Custom sort open: 2 rows, our list shown, SB's list hidden") then seen = seen + 1 end
        end
        eq(seen, 1, 'one line at the Custom open')
        -- SB's refill shows its ListView again: hidden again, our list kept.
        W.lv.vis = 4; p.tick()
        eq(W.lv.vis, HIDDEN, "SB's ListView hidden again under the Custom list") eq(ours(), w) eq(p.sort(), 'custom')
        W.lv.vis = 4; p.tick()
        local again = 0
        for _, l in ipairs(s.logs) do
            if l:find("^equip: SB's list showed under the Custom sort") then again = again + 1 end
        end
        eq(again, 1, 'one line a Lua load')
        -- Stock: SB's list with our unowned stock row, our list gone.
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick(); p.tick() -- The step, then the list read that refills SB's list.
        eq(p.sort(), 'stock') eq(ours(), nil, "our list out of SB's") eq(W.lv.vis, 0, "SB's list shown")
        local n = names(W.lv)
        eq(n[#n], 'Stock A', 'our unowned stock row after SB rows')
        -- SB's own sort again: SB's list, our rows of SB's modes.
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick(); p.tick()
        eq(p.sort(), nil) eq(ours(), nil) eq(W.lv.vis, 0)
        n = names(W.lv)
        eq(n[#n], 'Y')
    end,
    -- In game (bb5bb6aa) the Custom open logged our list shown and SB's list hidden, yet SB's Nano Suit rows and the
    -- label Default showed and the arrows moved nothing: SB's refill after its sort reached our copy of SB's list class
    -- (its rows put in our ListView) and the focus went off our list. A refill of our list gives our rows back and our
    -- list takes the focus again.
    -- Game check of 70c7d235: our whole copy of SB's list widget in the root canvas drew a second list over SB's place
    -- (two rows' texts stacked), higher than SB's list, with its own header 'Gear' and sort label; SB's tab strip and
    -- hint bar were hidden with SB's list (no camera or Colour & options hint). Custom now hides SB's ListView alone
    -- and puts our ListView in its parent with its slot's alignment and padding: nothing of ours in the root canvas,
    -- one ListView with our rows shown, SB's list frame (its header and sort label), tab strip and hint bar stay.
    custom_stands_in_for_sbs_listview_and_keeps_our_rows_and_focus = function()
        local function lines_with(logs, needle)
            local n = 0
            for _, l in ipairs(logs) do if l:find(needle, 1, true) then n = n + 1 end end
            return n
        end
        local function hid_names()
            local out = {}
            for _, c in ipairs(F.calls) do
                local name, v = c:match('^SetVisibility (%S+) (%d+)$')
                if name and tonumber(v) == HIDDEN then out[#out + 1] = name end
            end
            table.sort(out)
            return out
        end
        local bar = F.widget('WB_Common_Indicator', 4)
        FindAllOf = function(cls) if cls == 'WB_Common_Indicator_C' then return {bar} end end
        local good, why = pcall(function()
            local p, s = make({}, nil, {real_region = true, real_list = function()
                return {{id = 'custom:y', fit = 'y', text = 'Y'}}
            end})
            local W = s.W
            W.inven.SortIndex = 0; p.tick()
            W.inven.SortIndex = 1; p.tick()
            F.calls = {}
            W.inven.SortIndex = 0; p.tick()
            eq(p.sort(), 'custom')
            same(hid_names(), {'ListView_Inven'}, "Custom hides SB's ListView alone")
            eq(W.inven.vis, 4, "SB's list frame shown") eq(W.main.vis, 4, "SB's tab strip shown")
            eq(bar.vis, 4, "SB's hint bar shown")
            eq(#W.root.children, 0, 'nothing of ours in the root canvas')
            eq(#W.overlay.children, 2, "SB's ListView and ours in SB's list's panel")
            local lv = W.overlay.children[2]
            ok(lv ~= W.lv and #lv.items == 2, 'our ListView with our rows (2 outfits)')
            same(lv.Slot.SetHorizontalAlignment_v, 3) same(lv.Slot.SetVerticalAlignment_v, 3)
            same(lv.Slot.SetPadding_v, W.lv.Slot.Padding, "SB's ListView's place")
            local shown = 0
            for _, x in ipairs(W.overlay.children) do if x:IsVisible() then shown = shown + 1 end end
            eq(shown, 1, 'one list shows')
            eq(F.count('SetUserFocus ListView_Inven'), 1, 'our list focused at the open') eq(lv.focus, true)
            local line
            for _, l in ipairs(s.logs) do if l:find('^equip: Custom sort open:') then line = l end end
            ok(line:find("SB's list hidden; hid ListView_Inven;", 1, true), line)
            ok(line:find("in SB's list's Overlay_2", 1, true), line) ok(line:find('focus yes', 1, true), line)
            ok(line:find('visible yes', 1, true), line)
            -- Stock: our ListView out of SB's, SB's ListView back.
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
            eq(p.sort(), 'stock') eq(#W.overlay.children, 1, "only SB's ListView") eq(W.overlay.children[1], W.lv)
            eq(W.lv.vis, 0)
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- A refill of our Custom list by SB gives our rows back; our list takes the focus again.
    custom_keeps_our_rows_and_focus = function()
        local function lines_with(logs, needle)
            local n = 0
            for _, l in ipairs(logs) do if l:find(needle, 1, true) then n = n + 1 end end
            return n
        end
        local p, s = make({}, nil, {real_region = true, real_list = function()
            return {{id = 'custom:y', fit = 'y', text = 'Y'}}
        end})
        local W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; p.tick()
        F.calls = {}
        W.inven.SortIndex = 0; p.tick()
        local lv = W.overlay.children[2]
        -- SB's refill puts SB's rows in our list and takes the focus: our rows and the focus back.
        local n = #lv.items
        for i = 0, 4 do lv.items[#lv.items + 1] = F.row(i) end
        lv.focus = false
        p.tick()
        eq(#lv.items, n, 'only our rows') eq(lv.items[1].DataIndex, -1, 'ours first')
        eq(lv.focus, true, 'our list has the focus again') eq(F.count('SetUserFocus ListView_Inven'), 2)
        eq(lines_with(s.logs, 'rows not ours'), 1, 'one line')
        p.tick() eq(F.count('SetUserFocus ListView_Inven'), 2, 'focused: no call')
        -- The focus alone taken: our list takes it again.
        lv.focus = false
        p.tick() eq(lv.focus, true) eq(F.count('SetUserFocus ListView_Inven'), 3)
        eq(lines_with(s.logs, 'took the focus again'), 1, 'one line')
    end,
    -- In game (a22c2580) the Custom open logged SB's list, its tab strip and its hint bar hidden and our list shown
    -- with the focus, yet all of SB's stayed on screen and our list never showed: they were not the drawn widgets.
    -- A kept pause menu that is not drawn and another one drawn (in the viewport, its WB_Equip_Set shown): Custom
    -- hides the drawn menu's SB list, puts our list in its place and logs both menus' full names once.
    custom_uses_the_drawn_pause_menu_over_a_stale_kept_one = function()
        local live = F.page({items = {F.row(0)}})
        live.main = F.widget('WB_Equip_MainTab', 4)
        live.set.WB_Equip_MainTab = live.main
        local good, why = pcall(function()
            local p, s = make({}, nil, {real_region = true, real_list = function()
                return {{id = 'custom:y', fit = 'y', text = 'Y'}}
            end})
            local W = s.W
            local function shown() return true end
            W.master.IsVisible, W.set.IsVisible = shown, shown
            W.master.IsInViewport = function() return false end
            live.master.IsVisible, live.set.IsVisible = shown, shown
            live.master.IsInViewport = function() return true end
            FindAllOf = function(cls)
                if cls == 'WB_GameMenu_Master_C' then return {W.master, live.master} end
                if cls == 'WB_Equip_Set_C' then return {W.set, live.set} end
            end
            W.inven.SortIndex = 0; p.tick()
            W.inven.SortIndex = 1; p.tick()
            W.inven.SortIndex = 0; p.tick()
            eq(p.sort(), 'custom')
            eq(live.lv.vis, HIDDEN, "the drawn menu's SB list hidden")
            eq(W.lv.vis, 0, "the kept menu's list left alone")
            eq(#live.overlay.children, 2, 'our list in the drawn menu')
            eq(#W.overlay.children, 1, 'none in the kept one')
            local line
            for _, l in ipairs(s.logs) do if l:find('^equip: Custom sort menu:') then line = l end end
            ok(line, 'one line names the menus')
            ok(line:find('used ' .. live.master:GetFullName() .. ' with ' .. live.set:GetFullName(), 1, true), line)
            ok(line:find('kept ' .. W.master:GetFullName(), 1, true), line)
            -- SB's refill shows the drawn list again: hidden again in the drawn menu.
            live.lv.vis = 4; p.tick()
            eq(live.lv.vis, HIDDEN, 'hidden again in the drawn menu')
            -- Back to SB's own sort: the drawn menu's widgets back, our list out of it.
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick(); p.tick()
            eq(p.sort(), 'stock') eq(live.lv.vis, 0, 'its list back') eq(#live.overlay.children, 1)
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- Two walks of every object at each Custom open were measured in game: o.master's menu drawn in the viewport with
    -- its WB_Equip_Set shown is taken with no walk, the first open too.
    a_later_custom_open_walks_no_object = function()
        local walks = 0
        local good, why = pcall(function()
            local p, s = make({}, nil, {real_region = true, real_list = function()
                return {{id = 'custom:y', fit = 'y', text = 'Y'}}
            end})
            local W = s.W
            local function shown() return true end
            W.master.IsVisible, W.set.IsVisible, W.master.IsInViewport = shown, shown, shown
            FindAllOf = function(cls)
                if cls == 'WB_GameMenu_Master_C' then walks = walks + 1; return {W.master} end
                if cls == 'WB_Equip_Set_C' then return {W.set} end
            end
            local function custom()
                W.inven.SortIndex = 0; p.tick()
                W.inven.SortIndex = 1; p.tick()
                W.inven.SortIndex = 0; p.tick()
                eq(p.sort(), 'custom')
            end
            custom()
            eq(walks, 0, 'the first open walks none')
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
            eq(p.sort(), nil)
            custom()
            eq(walks, 0, 'a later open: no walk')
            eq(W.lv.vis, HIDDEN, "SB's list hidden in the kept menu")
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- In game a read raised on every list read (each TICK s): the frames between them ran clean, so the hold went back
    -- to the camera mode's 1 there and the line was logged 536 times. Until a list read runs clean: hold 0 on every
    -- frame, the top hold off, one line with where it raised.
    an_error_in_the_reads_gives_every_hold_back = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        local tick = L.tick
        L.sb(); p.tick()
        p.key('cam_mode') eq(held(s), 1, 'camera mode')
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            L.tick = function() error('a read') end
            s.now = 1; p.tick()
            eq(held(s), 0, 'the error: hold 0') eq(s.tops[#s.tops], false, 'the top hold off')
            s.now = 1.05; p.tick()
            eq(held(s), 0, 'a frame with no list read: still 0')
            s.now = 1.2; p.tick()
            local n = 0
            for _, l in ipairs(s.logs) do if l:find('^equip: tick:') then n = n + 1; ok(l:find('traceback'), l) end end
            eq(n, 1, 'one line until a list read runs clean')
            L.tick = tick
            s.now = 1.4; p.tick()
            eq(held(s), 1, 'clean again: the camera mode holds again')
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- A Lua reload during a closet sort left the native top hold on: a new page's first tick hands pause_top false.
    a_new_pages_first_tick_calls_pause_top_false = function()
        local p, s = make({})
        p.tick()
        same(s.tops, {false}, 'sent once at the first tick')
        p.tick()
        same(s.tops, {false}, 'not again')
    end,
    custom_sort_rows_by_pad_key_and_mouse = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, L, _, ST, _, R = make({FullOutfit = 'y'})
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom', how)
            R.sel = {id = 'custom:x', fit = 'x', slot = 'FullOutfit'}
            p.tick()
            same(map(ST.showing()), {FullOutfit = 'x'}, how .. ': the row under the cursor on the studio')
            if how == 'pad' then eq(p.pad('select'), true)
            elseif how == 'key' then eq(p.key('select'), true) else eq(p.click('left'), true) end
            same(map(s.wears[#s.wears]), {FullOutfit = 'x'}, how .. ': worn') same(R.marked, {'FullOutfit', 'x'})
            eq(held(s), 1, how)
            -- Back leaves the Custom sort: SB's list as SB sorted it.
            if how == 'pad' then p.pad('back') elseif how == 'key' then p.key('back') else p.click('right') end
            eq(p.sort(), nil, how) eq(R.up, false) eq(s.W.inven.vis, 4)
        end
    end,
    -- In game (f57735d6) one F past SB's last mode logged the Custom open (one menu, our list shown and focused); then
    -- SB's MainTab, SB's list and its hint bar showed with 'Sort: Stock' and the arrows moved nothing, with no line
    -- that said what closed the Custom list. The real sequence: SB's list, the wrap (the top hold counts nothing on
    -- that frame), SB's refill showing WB_Equip_Inven once, more ticks: Custom stays on top with SB's widgets hidden and
    -- no entry closed. The next counted F goes to Stock: one line names the cause and the entry, SB's list takes the
    -- focus back from our list (else the arrows move nothing).
    custom_stays_after_sbs_refill_and_its_close_is_named_and_refocuses_sbs_list = function()
        local p, s = make({}, nil, {real_region = true, real_list = function()
            return {{id = 'custom:y', fit = 'y', text = 'Y'}}
        end})
        local W = s.W
        function W.lv:SetUserFocus() self.focus = true end
        local function ours() local c = W.overlay.children[2]; return c ~= W.lv and c or nil end
        local function lines(needle)
            local out = {}
            for _, l in ipairs(s.logs) do if l:find(needle, 1, true) then out[#out + 1] = l end end
            return out
        end
        W.inven.SortIndex = 0; p.tick() s.now = s.now + 0.2
        W.inven.SortIndex = 1; p.tick() s.now = s.now + 0.2
        W.inven.SortIndex = 0; s.top_n = 0; p.tick() -- The wrap: Custom.
        eq(p.sort(), 'custom') ok(ours(), "our list in SB's")
        W.lv.vis = 4 -- SB's refill shows its list once.
        for _ = 1, 6 do s.now = s.now + 0.2; p.tick() end
        eq(p.sort(), 'custom', 'still Custom') ok(ours(), "our list still in SB's") eq(p.showing(), true)
        eq(W.lv.vis, HIDDEN, "SB's ListView hidden") eq(W.main.vis, 4, "SB's tab strip shown")
        eq(#lines('page entry'), 0, 'no entry closed')
        W.lv.focus = false
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE; p.tick() -- The next F, kept by the top hold.
        eq(p.sort(), 'stock') eq(ours(), nil) eq(W.lv.vis, 0)
        same(lines('page entry'), {'equip: page entry custom closed: sort step to Stock (top hold presses 1)'})
        eq(#lines('closet sort step from custom: top hold presses 1'), 1)
        eq(W.lv.focus, true, "SB's list has the focus back")
        -- Again by the same cause: no second line.
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick() eq(p.sort(), nil)
        s.now = s.now + 0.2; W.inven.SortIndex = 1; p.tick() s.now = s.now + 0.2; W.inven.SortIndex = 0; p.tick()
        eq(p.sort(), 'custom')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick() eq(p.sort(), 'stock')
        eq(#lines('page entry custom closed: sort step to Stock'), 1, 'one line a cause')
    end,
    -- Game check of 9c3b2088: no Sort: Stock row on the Custom list (it drew as an outfit row with a hanger
    -- glyph). A left click on the 'Sort: <name>' hint steps Custom to Stock, then to SB's own sort; a SortIndex
    -- change under a closet sort (SB's sort clicked past the top hold) steps too.
    sort_hint_click_and_sbs_click_step = function()
        local p, s, L, _, _, _, R = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        for _, r in ipairs(R.rows) do ok(r.action ~= 'sort', 'no Sort row on the Custom list') end
        s.hint_hover = 'sort'
        eq(p.click('left'), true)
        eq(p.sort(), 'stock', 'a click on the Sort hint') eq(#s.wears, 0, 'nothing worn')
        eq(count(s.logs, 'equip: closet sort step from custom: a click on the Sort hint'), 1)
        s.now = s.now + EquipPage.CLICK_SAME + 0.01
        eq(p.click('left'), true)
        eq(p.sort(), nil, "a click again: SB's own sort")
        s.hint_hover = nil
        L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        L.sort = 1; p.tick()
        eq(p.sort(), 'stock', 'a SortIndex change steps')
    end,
    -- No Sort row on SB's list (game check of aae42b6a: it sat between Lily's stock outfits and her CNS rows).
    -- The Triangle hint and SortIndex still step Custom, then Stock, then SB's own sort.
    the_sort_row_on_sbs_list_steps_by_pad_key_and_click = function()
        local p, s, L = make({})
        L.sort = 0; L.sb(); p.tick()
        for _, r in ipairs(L.rows) do ok(r.action ~= 'sort', 'no Sort row on SB list') end
        L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom', 'SortIndex wraps into Custom')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock')
    end,
        -- SortIndex not read on an open Nano Suit list: the closet sort cannot follow SB's control (only the Sort row);
    -- said once.
    an_unread_sortindex_logs_once = function()
        local p, s, L = make({})
        L.sort = nil; L.sb(); p.tick(); p.tick()
        eq(count(s.logs, "equip: SB's SortIndex does not read on the Nano Suit list: "
            .. "the Triangle hint steps the closet's sort"), 1)
    end,
    -- Without the top hold (an older DLL) SB's own sort runs under ours: each SortIndex change is a step.
    sorts_follow_sortindex_without_the_top_hold = function()
        local p, s, L = make({})
        s.top_answer = 'off'
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        L.sort = 1; p.tick() eq(p.sort(), 'stock')
        L.sort = 2; p.tick() eq(p.sort(), nil)
        eq(count(s.logs, "equip: the sort hold is off (off): the closet sort follows SB's sort"), 1)
    end,
    the_sort_shows_in_the_hint_line = function()
        local shows = {}
        local H = {show = function(list) shows[#shows + 1] = list or false end, stop = function() end}
        local p, s, L = make({}, nil, {hints = H})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick(); p.tick()
        local line = shows[#shows]
        same(line[#line], {'Sort: Custom', 'UI_FaceButton_Top', id = 'sort'}, 'first in reading order')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick(); p.tick()
        line = shows[#shows]
        same(line[#line], {'Sort: Stock', 'UI_FaceButton_Top', id = 'sort'})
        -- Leaving the Nano Suit list ends the closet's sort.
        L.kind = nil; p.tick()
        eq(p.sort(), nil)
    end,
    favourite_by_pad_and_key = function()
        local p, s, L = make({})
        L.on('custom:x')
        s.bits = 0; p.tick()
        s.bits = 4; p.tick()
        same(s.fav_calls, {'x'}) eq(L.rows[1].bFavorites, true) eq(L.refreshes, 0, 'filter all: marked, no refill')
        p.tick()
        eq(#s.fav_calls, 1, 'held: no second press')
        eq(p.key('fav'), true) same(s.fav_calls, {'x', 'x'})
        -- The mouse: a click on the Favorite hint of a custom row (G on keys, R3 on the pad).
        local function fav_hint()
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'fav' then return h end end
        end
        s.bits = 0; p.tick()
        eq(fav_hint() and fav_hint().key, 'G', 'the keyboard hint')
        s.pad_dev = true; p.tick() eq(fav_hint() and fav_hint()[2], 'UI_RightThumbstick', 'the pad hint')
        s.hint_hover = 'fav'; eq(p.click('left'), true); s.hint_hover = nil
        same(s.fav_calls, {'x', 'x', 'x'}, 'a click on the hint')
        L.sb(); s.bits = 0; p.tick(); s.bits = 4; p.tick()
        eq(fav_hint(), nil, 'an SB row: no hint')
        eq(p.key('fav'), false) eq(#s.fav_calls, 3, 'an SB row: no call')
    end,
    -- Game check of ffff77e3: SB's bar showed 'Unequip' (Space) on Custom rows EVE does not wear: it kept the
    -- type of SB's hidden worn row. SB's rule on its own rows: Equip for a row not worn, UnEquip for a worn one, the
    -- Favorite part kept. A Custom row gets it from its fit worn; SB's type back when the Custom list closes. Space
    -- there: hold 1 keeps SB's Confirm (state 2's FUN_141db7110, SB's equip or unequip of its hidden row) from SB, so
    -- only our outfit goes on or off; SB's worn suit is never touched.
    custom_rows_take_sbs_equip_or_unequip_hint = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        local bar = F.widget('WB_Common_Indicator', 4)
        bar.IndicatorType = 'UnEquip' -- SB's hidden row: its worn suit.
        local refreshes = 0
        function bar:EventNotification(name) if name == 'Refresh' then refreshes = refreshes + 1 end end
        s.master.WB_Common_Indicator = bar
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        function R.mark(slot, fit) for _, r in ipairs(R.rows) do if r.slot == slot then r.worn = r.fit == fit or nil end end end
        R.rows[1].worn = true -- custom:x worn.
        R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'Equip', 'a row not worn: Equip') eq(refreshes, 1)
        for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
        eq(refreshes, 1, 'idle: nothing more')
        R.sel = R.rows[1]; s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'UnEquip', 'the worn row: UnEquip')
        -- SB's refill writes its own type: ours again within a List.QUIET s.
        R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'Equip')
        bar.IndicatorType = 'UnEquip_FavoritesOff'
        s.now = s.now + require('closet.equip.list').QUIET; p.tick()
        eq(bar.IndicatorType, 'Equip_FavoritesOff', "ours again, SB's Favorite part kept")
        -- Space on the row not worn: hold 1 (SB's Confirm kept); our outfit on, SB's suit untouched.
        eq(held(s), 1, "the Custom list keeps SB's Confirm")
        local wears = #s.wears
        p.key('select')
        eq(#s.wears, wears + 1) same(map(s.wears[#s.wears]), {FullOutfit = 'y'}, 'ours worn')
        eq(held(s), 1, 'still held')
        s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'UnEquip_FavoritesOff', 'worn now: Unequip')
        eq(count(s.logs, "equip: SB's bar on our Custom row: UnEquip -> Equip, as the row is not worn"), 1)
        -- Back closes the Custom list: SB's type back.
        p.key('back')
        eq(p.sort(), nil)
        s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'UnEquip_FavoritesOff', "SB's type back (it read this at the row's first read)")
    end,
    -- Review of af7092d5: SB's type comes back when our Custom row not worn leaves, whatever ours was. SB's hidden
    -- row is worn (UnEquip); the cursor on a Custom row not worn set Equip. Off the row, Back and a menu forget each
    -- give UnEquip back, so SB's own worn row never shows Equip.
    custom_row_leaving_gives_sbs_bar_type_back = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        local bar = F.widget('WB_Common_Indicator', 4)
        bar.IndicatorType = 'UnEquip'
        function bar:EventNotification() end
        s.master.WB_Common_Indicator = bar
        local function custom()
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom')
            R.rows[1].worn = true
            R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Equip', 'the row not worn: Equip')
        end
        custom()
        -- Its read again after a List.QUIET s finds ours: SB's type stays the one read first.
        s.now = s.now + require('closet.equip.list').QUIET + 0.1; p.tick()
        R.sel = nil; s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'UnEquip', "off the row: SB's type back")
        eq(count(s.logs, "equip: SB's bar type back as our Custom row leaves: Equip -> UnEquip"), 1)
        R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'Equip')
        p.key('back')
        eq(p.sort(), nil)
        s.now = s.now + 0.1; p.tick()
        eq(bar.IndicatorType, 'UnEquip', "Back: SB's type back")
        custom()
        p.forget('menu')
        eq(bar.IndicatorType, 'UnEquip', "a forget (Esc): SB's type back")
    end,
    -- Casing ("SB's bar reads Unequip on our Custom row: no Equip or UnEquip to set", then on Lily's
    -- list "SB's bar reads Unequip ...: read again until it reads Equip or UnEquip" forever). An FName's text is its
    -- name entry's first spelling: FName('UnEquip') reads back 'Unequip' in this game. The bar's type is compared
    -- without case: our Custom rows read Equip when not worn and Unequip when worn, the Favorite part is switched on
    -- Lily's list and SB's type comes back as each row leaves.
    sbs_bar_type_is_compared_without_case = function()
        local fname = FName
        -- The name table: one entry a name without case, its text the spelling stored first.
        local entries = {unequip = 'Unequip', unequip_favoritesoff = 'UnEquip_FavoritesOff'}
        FName = function(t) local k = t:lower(); entries[k] = entries[k] or t; return entries[k] end
        local good, why = pcall(function()
            local QUIET = require('closet.equip.list').QUIET
            local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
            local bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'Unequip' -- SB's hidden row: its worn suit.
            local refreshes = 0
            function bar:EventNotification(name) if name == 'Refresh' then refreshes = refreshes + 1 end end
            s.master.WB_Common_Indicator = bar
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom')
            R.rows[1].worn = true
            R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Equip', 'a row not worn: Equip') eq(refreshes, 1)
            R.sel = R.rows[1]; s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Unequip', 'the worn row: UnEquip, read back as the name table spells it')
            local n = refreshes
            s.now = s.now + QUIET + 0.1; p.tick()
            eq(refreshes, n, 'read again: ours, nothing written')
            eq(count(s.logs, "equip: SB's bar reads Unequip on our Custom row: no Equip or UnEquip to set"), 0)
            eq(count(s.logs, "equip: SB's bar reads Unequip: taken as UnEquip without case (an FName's text is "
                .. "its name entry's first spelling)"), 1)
            R.sel = R.rows[2]; s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Equip', 'the row not worn again: Equip')
            p.key('back')
            s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Unequip', "Back: SB's type back")
            -- Lily's list: our worn row past SB's own (SB wrote Equip), then our row not worn on a bar SB left on Unequip.
            p, s, L = make({})
            bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'Equip'
            function bar:EventNotification() end
            s.master.WB_Common_Indicator = bar
            L.kind = 'lily'
            L.on('custom:x').worn = true
            s.now = 0.1; p.tick()
            eq(bar.IndicatorType, 'UnEquip_FavoritesOff', 'the worn row: Unequip with the Favorite part switched')
            s.now = s.now + QUIET + 0.1; p.tick()
            eq(bar.IndicatorType, 'UnEquip_FavoritesOff', 'read again: kept')
            L.on('stock:y'); s.now = s.now + 0.1; p.tick()
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'Equip', "off our worn row: SB's Equip back")
            bar.IndicatorType = 'Unequip'
            L.on('custom:z'); s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'UnEquip_FavoritesOff', 'a row not worn: the Favorite part switched')
            eq(count(s.logs, "equip hints: SB's bar reads Unequip on our custom:z row: read again until it reads Equip or "
                .. 'UnEquip'), 0)
            L.on('stock:y'); s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'Unequip', "off it: SB's type back")
        end)
        FName = fname
        if not good then error(why, 0) end
    end,
    -- Measured in game (with SB's window behind another one a click on the VIP Guard row of the Nano Suit Custom list
    -- wore Mai, the selected row; the pointer had jumped onto the row with no move the list saw). A click acts on the
    -- row under the pointer only: none under it, nothing (no select, no wear). The click that brought SB's window to
    -- the front (left_clicks read nil, then a count) acts on nothing for EquipPage.FRONT s.
    -- In game (a click on the VIP Guard row acted on nothing: the list's IsHovered is never true there): the region
    -- list is asked for the row drawn under the pointer read at the click (region.under(x, y)).
    a_click_acts_only_on_the_row_under_the_pointer = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        local mai, vip = R.rows[2], R.rows[1]
        R.spots = {{row = vip, x = 300, y = 500, w = 1400, h = 120}, {row = mai, x = 300, y = 620, w = 1400, h = 120}}
        R.sel, s.mouse = mai, {900, 1500} -- Mai selected; the pointer below the rows.
        s.now = 0.1; p.tick()
        local wears = #s.wears
        eq(p.click('left'), true) eq(#s.wears, wears, 'no row under the pointer: nothing worn')
        eq(count(s.logs, 'equip: a click on the custom page acts on nothing: no row under the pointer'), 1)
        eq(R.picks, nil, 'no row: the selection stays')
        s.mouse = {900, 560} -- On VIP Guard.
        p.click('left')
        eq(#s.wears, wears, 'the worn VIP Guard row clicked: taken off, Mai never worn')
        eq(s.offs, 1, 'the row under the pointer acted (VIP Guard off)')
        eq(R.sel, vip, ' : the row clicked selected') eq(R.picks, 1)
        -- SB's window behind another one, then a click brings it to the front.
        s.clicking = true; s.now = 1; p.tick()
        s.clicking = nil; s.now = 2; p.tick()
        s.mouse = {900, 680} -- On Mai.
        p.click('left')
        eq(#s.wears, wears, 'away: nothing') eq(s.offs, 1)
        s.clicking = true; s.now = 3; p.tick()
        p.click('left')
        eq(#s.wears, wears, 'the click that brought the window to the front: nothing')
        eq(count(s.logs, "equip: a click on the custom page acts on nothing: it brought SB's window to the front"), 1)
        s.now = 3 + EquipPage.FRONT + 0.1; p.tick()
        p.click('left')
        eq(#s.wears, wears + 1, 'a click after it: the row under the pointer worn')
        same(map(s.wears[#s.wears]), {FullOutfit = 'y'}, 'Mai, the row under the pointer')
    end,
    -- Measured in game ('sort 12.0' with 'hints 3.0' in the 18 ms pass that opened the Custom list): the
    -- new page's hints show at the next pass. The open's parts are laps of their own (s_rows, s_menu, s_open).
    the_hints_of_a_page_a_sort_opened_wait_a_pass = function()
        local shows, laps = {}, {}
        local p, s, L = make({FullOutfit = 'x'}, nil, {hints = {show = function(l) shows[#shows + 1] = l end,
            stop = function() end, hovered = function() return nil end},
            lap = function(name) laps[#laps + 1] = name end})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick()
        local n = #shows
        ok(n > 0, 'hints shown on the list')
        laps = {}
        L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        local order = table.concat(laps, ' ')
        ok(order:find('s_rows s_menu s_open sort', 1, true), order)
        eq(#shows, n, 'the pass that opened the page shows no hints')
        p.tick()
        eq(#shows, n + 1, 'shown at the next pass')
        p.tick()
        eq(#shows, n + 2, 'then each pass')
        eq(count(s.logs, 'equip: the hints of a page a sort step opened show at the next pass'), 1)
    end,
    -- Measured in game (a click on the VIP Guard row, never hovered, wore it in 161 ms, 'loads 142'): the
    -- click selects the row at once; its assets are asked first (studio.warm), its wear comes at a later frame. A page
    -- left before they are in wears nothing.
    a_click_on_a_cold_region_row_wears_it_once_its_assets_are_in = function()
        local p, s, L, _, ST, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local loads, mem = {}, {}
            function ST.warm(fit)
                if mem[fit] then return true end
                loads[#loads + 1] = fit
                mem[fit] = #loads >= 2 -- Two loads to bring y in.
                return false
            end
            function ST.warmed(fit) return mem[fit] == true end
            local vip, mai = R.rows[1], R.rows[2]
            R.spots = {{row = vip, x = 300, y = 500, w = 1400, h = 120}, {row = mai, x = 300, y = 620, w = 1400, h = 120}}
            R.sel, s.mouse = vip, {900, 680} -- On Mai, VIP Guard selected.
            s.now = 1; p.tick()
            local wears = #s.wears
            eq(p.click('left'), true)
            eq(R.sel, mai, 'selected at once') eq(#s.wears, wears, 'its assets not in: no wear in the click')
            s.now = 1.01; p.tick() s.now = 1.02; p.tick()
            eq(#loads, 2, 'one load a frame') eq(#s.wears, wears)
            s.now = 1.03; p.tick() eq(#s.wears, wears, 'all in: the wear waits for the next frame')
            s.now = 1.04; p.tick() eq(#s.wears, wears + 1, 'worn') same(map(s.wears[#s.wears]), {FullOutfit = 'y'})
            eq(#loads, 2, 'the wear loads nothing') same(R.marked, {'FullOutfit', 'y'}, 'its row marked worn')
            -- A page left before the assets are in: no wear.
            mem = {}
            s.mouse = {900, 560} -- On VIP Guard, no longer worn.
            s.now = 1.2; p.tick()
            eq(p.click('left'), true) eq(R.sel, vip) eq(s.offs, 0, 'not worn: no take-off')
            s.now = 1.21; p.tick() eq(#loads, 3) same(loads, {'y', 'y', 'x'})
            eq(p.pad('back'), true) -- Back: the Custom page closes.
            for i = 1, 4 do s.now = 1.21 + i / 100; p.tick() end
            eq(#s.wears, wears + 1, 'the page left: nothing worn')
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- Review of Measured in game (the VIP Guard wear without its loads about 19 ms; one icon read can import a
    -- picture's full.png for about 12 ms): a frame that steps a waiting wear, a warm or a fill reads no region icon.
    a_frame_that_steps_a_wear_a_warm_or_a_fill_reads_no_icon = function()
        local p, s, L, _, ST, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local loads, mem, icons = 0, {x = true}, 0
            function ST.warm(fit)
                if mem[fit] then return true end
                loads = loads + 1
                mem[fit] = loads >= 2 -- Two loads to bring y in.
                return false
            end
            function ST.warmed(fit) return mem[fit] == true end
            function R.icon_step() icons = icons + 1; return true end
            local vip, mai = R.rows[1], R.rows[2]
            R.spots = {{row = mai, x = 300, y = 620, w = 1400, h = 120}}
            R.sel, s.mouse = vip, {900, 680} -- On Mai, VIP Guard selected.
            s.now = 1; p.tick()
            local wears = #s.wears
            eq(p.click('left'), true)
            for i = 1, 4 do -- Two loads, the frame that finds them in, the wear.
                s.now = 1 + i / 100; p.tick()
                eq(icons, 0, 'frame ' .. i .. ' steps the waiting wear: no icon')
            end
            eq(#s.wears, wears + 1, 'worn in the fourth frame') eq(loads, 2)
            s.now = 1.05; p.tick() eq(icons, 1, 'the frame after the wear reads one')
            R.left = 1 -- One fill step left: none in its frame, the last one too.
            s.now = 1.06; p.tick() eq(R.steps, 1) eq(icons, 1, 'a fill step: no icon')
            s.now = 1.07; p.tick() eq(icons, 2)
            -- The rested row's warm (pace.warm): none in its frames.
            mem.x = nil
            R.sel = vip; s.now = 1.1; p.tick() -- A list read: VIP Guard rested, its assets not in.
            local n = icons
            s.now = 1.11; p.tick() s.now = 1.12; p.tick()
            eq(loads, 3, 'one load, then all in') eq(icons, n, "the rested row's warm: no icon in its frames")
            eq(count(s.logs, 'equip: a frame that steps a fill, a warm or a wear reads no region icon'), 1)
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- Review of: the last click wins. A click that takes the worn row off drops the wear a click on a cold
    -- row left waiting.
    a_take_off_click_drops_a_waiting_wear = function()
        local p, s, L, _, ST, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local mem = {x = true}
            function ST.warm(fit) if mem[fit] then return true end mem[fit] = true; return false end
            function ST.warmed(fit) return mem[fit] == true end
            local vip, mai = R.rows[1], R.rows[2]
            R.spots = {{row = vip, x = 300, y = 500, w = 1400, h = 120}, {row = mai, x = 300, y = 620, w = 1400, h = 120}}
            R.sel = vip
            s.now = 1; p.tick()
            local wears = #s.wears
            s.mouse = {900, 680}; eq(p.click('left'), true) eq(#s.wears, wears, 'Mai: its assets asked first')
            s.now = 1.01; p.tick()
            s.mouse = {900, 560}; eq(p.click('left'), true) eq(s.offs, 1, 'the worn VIP Guard taken off')
            for i = 2, 5 do s.now = 1 + i / 100; p.tick() end
            eq(#s.wears, wears, 'the last click wins: Mai never worn')
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- Review of on SB's list: a take-off is never asked first (its assets need not be in). The last
    -- Select wins: a take-off after a waiting wear drops it. The wear is dropped on another list (pace.due's where) and
    -- at a forget.
    a_selects_waiting_wear_follows_the_last_select_and_its_list = function()
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local p, s, L, _, ST = make({FullOutfit = 'x'})
            local mem = {}
            function ST.warm(fit) if mem[fit] then return true end mem[fit] = true; return false end
            function ST.warmed(fit) return mem[fit] == true end
            L.rows = {row('custom:x'), row('custom:y')}
            s.now = 1; L.at = 3; p.tick() -- On x, worn, its assets not in.
            eq(p.pad('select'), true) eq(s.offs, 1, 'the worn row taken off at once')
            local wears = #s.wears
            -- y asked first, then x (not worn now) the last Select: y never worn.
            mem = {}
            s.now = 2; L.at = 4; p.tick()
            eq(p.pad('select'), true) eq(#s.wears, wears, 'y: its assets asked first')
            s.now = 2.01; L.at = 3; p.tick()
            eq(p.pad('select'), true) eq(#s.wears, wears, 'x: its assets asked first')
            for i = 2, 5 do s.now = 2 + i / 100; p.tick() end
            eq(#s.wears, wears + 1, 'the last Select worn') same(map(s.wears[#s.wears]), {FullOutfit = 'x'})
            -- x worn: Select on y asked first, then Select on the worn x takes it off. y never worn.
            wears = #s.wears
            mem = {x = true}
            s.now = 3; L.at = 4; p.tick()
            eq(p.pad('select'), true) eq(#s.wears, wears, 'y: its assets asked first')
            s.now = 3.01; L.at = 3; p.tick()
            eq(p.pad('select'), true) eq(s.offs, 2, 'the worn x taken off')
            for i = 2, 5 do s.now = 3 + i / 100; p.tick() end
            eq(#s.wears, wears, 'the take-off was the last Select: y never worn')
            -- Another list at the next read: no wear.
            mem = {}
            s.now = 4; L.at = 4; p.tick()
            s.now = 4.09; eq(p.pad('select'), true)
            s.now = 4.1; L.kind = 'earring'; p.tick()
            for i = 1, 4 do s.now = 4.1 + i / 100; p.tick() end
            eq(#s.wears, wears, 'another list: no wear')
            -- A forget: no wear on the same list after it.
            mem = {}
            L.kind = 'suit'; s.now = 5; L.at = 4; p.tick()
            eq(p.pad('select'), true)
            p.forget()
            for i = 1, 30 do s.now = 5 + i / 100; p.tick() end
            eq(#s.wears, wears, 'forgotten: no wear')
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- A click's selection that raises (BP_SetSelectedItem) still leaves the clicked row worn.
    a_click_wears_its_row_when_its_selection_raises = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        R.spots = {{row = R.rows[2], x = 300, y = 620, w = 1400, h = 120}}
        s.mouse = {900, 680}
        function R.pick() error('BP_SetSelectedItem raised') end
        s.now = 0.1; p.tick()
        local wears = #s.wears
        eq(p.click('left'), true)
        eq(#s.wears, wears + 1, 'worn') same(map(s.wears[#s.wears]), {FullOutfit = 'y'})
    end,
    -- On SB's list: a click on our selected row wears it only while the pointer is over it.
    a_click_on_sbs_list_acts_only_on_the_row_under_the_pointer = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        L.pointer = false
        local wears = #s.wears
        eq(p.click('left'), true) eq(#s.wears, wears, 'the pointer over no row: our selected row not worn')
        eq(count(s.logs, 'equip: a click on the suit list acts on nothing: no row under the pointer'), 1)
        L.pointer = L.n
        p.click('left')
        eq(#s.wears, wears + 1, 'the pointer over our row: worn') same(map(s.wears[#s.wears]), {FullOutfit = 'x'})
        -- Review of 15562bea: SB's window behind another one, then the click that brings it to the front: the bind's
        -- click while away, then a counted click in EquipPage.FRONT s. Neither wears nor takes off.
        s.clicking = true; s.now = 1; p.tick()
        s.clicking = nil; s.now = 2; p.tick()
        eq(p.click('left'), true)
        eq(#s.wears, wears + 1, 'away: nothing worn') eq(s.offs, 0, 'away: nothing taken off')
        eq(count(s.logs, "equip: a click on the suit list acts on nothing: it brought SB's window to the front"), 1)
        s.clicking = true; s.now = 3; p.tick()
        s.clicks = 1; s.now = 3.1; p.tick()
        eq(s.clicks, 0, 'the count read')
        eq(#s.wears, wears + 1, 'the click that brought the window to the front: nothing') eq(s.offs, 0)
        s.clicks = 1; s.now = 3 + EquipPage.FRONT + 0.1; p.tick()
        eq(s.offs, 1, 'a click after it: our worn row under the pointer taken off')
    end,
    -- (on Lily's list our row 'Lily - FFXV Cindy' was worn and drew SB's E marker, yet the panel showed no
    -- Equipped badge and SB's bar said Equip): SB draws a row past its own as one not worn [V Ghidra 26123051:
    -- SBO_EquipInven_SelectRow calls SetIndicator(inven, 0, 1, 0, 0) at 0x141dcd3f6]. Our worn row of SB's list takes
    -- 'EquipedDetail' and UnEquip, the Favorite part kept; once it is no longer worn SB's own layout and type come back.
    -- EVE's Nano Suit list as Lily's.
    our_worn_row_of_sbs_list_shows_the_badge_and_unequip = function()
        for _, kind in ipairs({'lily', 'suit'}) do
            local Layout = require('closet.equip.layout')
            Layout.seen, Layout.found = {}, false
            local p, s, L = make({})
            local W = s.W
            local PATH = '/Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C:EventNotification'
            W.detail.GetClass = function() return F.obj('X', {GetFullName = function()
                return 'WidgetBlueprintGeneratedClass /Game/UI/Equip/WB_DetailSelect.WB_DetailSelect_C' end}) end
            local sent = {}
            local function hook(n) s.hooks[PATH](W.detail, {get = function() return {ToString = function() return n end} end}) end
            function W.detail:EventNotification(n) sent[#sent + 1] = n; hook(n) end
            local bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'Equip' -- SB's SetIndicator on a row past its own.
            function bar:EventNotification() end
            s.master.WB_Common_Indicator = bar
            L.kind = kind
            L.on('custom:x').worn = true
            s.now = 0.1; p.tick()
            same(sent, {'EquipedDetail'}, kind .. ': the worn row: the badge')
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'UnEquip', kind .. ': the worn row: Unequip')
            eq(count(s.logs, 'equip: our ' .. kind .. ' list row: EquipedDetail sent'), 1, kind)
            hook('InfoDetail') -- SB selects our row again: its own layout of a row past its own.
            s.now = 0.2; p.tick()
            eq(sent[#sent], 'EquipedDetail', kind .. ': ours again')
            for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
            eq(#sent, 2, kind .. ': idle: nothing more')
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'UnEquip', kind .. ': still Unequip')
            L.rows[1].worn = nil -- Taken off (select on it again).
            s.now = s.now + 0.1; p.tick()
            eq(sent[#sent], 'InfoDetail', kind .. ": not worn: SB's own layout back")
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'Equip', kind .. ": not worn: SB's Equip back")
            local n = #sent
            for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
            eq(#sent, n, kind .. ': idle: nothing more')
            -- Worn again, then SB's own worn row: SB writes its UnEquip itself; nothing of ours given back over it.
            L.rows[1].worn = true
            s.now = s.now + 0.1; p.tick()
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'UnEquip', kind .. ': worn again')
            L.sb(); bar.IndicatorType = 'UnEquip'
            s.now = s.now + 0.1; p.tick()
            eq(bar.IndicatorType, 'UnEquip', kind .. ": SB's worn row: SB's own type left alone")
        end
    end,
    -- Review of 4e698520: on EVE's list our worn row's bar says Unequip. Select on it (pad, keys, a click) takes
    -- it off, as on the Custom page (note 38); Select again wears it.
    select_on_our_worn_row_of_sbs_list_takes_it_off = function()
        local p, s, L = make({FullOutfit = 'x'})
        L.on('custom:x'); s.now = 0.1; p.tick()
        local wears = #s.wears
        eq(p.pad('select'), true) eq(s.offs, 1, 'pad: taken off') eq(#s.wears, wears, 'pad: not worn again')
        eq(count(s.logs, 'equip: took x off on the suit list'), 1)
        eq(p.key('select'), true) eq(#s.wears, wears + 1, 'keys on it not worn: worn')
        same(map(s.wears[#s.wears]), {FullOutfit = 'x'})
        s.now = 0.2; p.tick()
        eq(p.click('left'), true) eq(s.offs, 2, 'a click: taken off') eq(#s.wears, wears + 1, 'a click: not worn again')
    end,
    -- Review of a9b2b694: on SB's list the mouse moves only the hover; SB runs no SelectRow and writes no type. The
    -- pointer leaving our worn row for SB's row gives SB's own type back; a selection move (keys, pad) leaves SB's type.
    the_hover_leaving_our_worn_row_gives_sbs_bar_type_back = function()
        for _, kind in ipairs({'lily', 'suit'}) do
            local p, s, L = make({})
            local bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'Equip' -- SB's SetIndicator on a row past its own.
            function bar:EventNotification() end
            s.master.WB_Common_Indicator = bar
            L.kind = kind
            L.on('custom:x').worn = true
            L.sel = L.n -- SB's selection on our row.
            s.now = 0.1; p.tick()
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'UnEquip', kind .. ': the worn row: Unequip')
            L.sb() -- The pointer onto SB's row: the hover moved, the selection stayed.
            s.now = 0.2; p.tick()
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'Equip', kind .. ": the hover alone: SB's type back")
            L.at = L.n; s.now = 0.3; p.tick()
            eq((bar.IndicatorType:gsub('_FavoritesOff$', '')), 'UnEquip', kind .. ': back on the worn row')
            L.sel = nil; L.sb(); bar.IndicatorType = 'UnEquip' -- The pad onto SB's worn row: SB wrote its type.
            s.now = 0.4; p.tick()
            eq(bar.IndicatorType, 'UnEquip', kind .. ": the selection moved: SB's own type left alone")
            eq(count(s.logs, "equip: SB's bar type left to SB: its selection moved from our row to its own"), 1,
                kind)
        end
    end,
    -- World comrades check of 111755e4: on a CNS row SB's bar kept its own 'G Favorite' beside ours. On our
    -- custom row SB's WB_Common_Indicator takes its FavoritesOff type (one Refresh), our clickable hint stays; on our
    -- other rows its type comes back; on an SB row SB's own type is left alone; Lily's list as the Nano Suit list.
    -- In game (Lily's list: our 'G Favorite' beside SB's): ours shows only once SB's Favorite hint is Collapsed; while
    -- a switched bar's Favorite hint is looked for ours goes (Favorite once). review: a hint not told in
    -- FAV_TRIES frames stays SB's own and ours shows again (the mouse's way).
    sbs_favorite_hint_shows_once_on_a_custom_row = function()
        for _, kind in ipairs({'suit', 'lily'}) do
            local p, s, L = make({})
            local bar = labelled_bar('UnEquip')
            s.master.WB_Common_Indicator = bar
            L.kind = kind
            L.on('custom:x'); p.tick()
            eq(bar.IndicatorType, 'UnEquip_FavoritesOff', kind .. ": SB's Favorite off") eq(bar.refreshes, 1, kind)
            eq(bar.ButtonHorizontalBox.children[2].vis, 1, kind .. ": SB's Favorite hint Collapsed")
            local function fav() for _, h in ipairs(s.hint_line or {}) do if h.id == 'fav' then return h end end end
            ok(fav(), kind .. ': our Favorite hint stays (the mouse)')
            local said = "SB's bar switched on our custom:x row (UnEquip -> UnEquip_FavoritesOff)"
            ok(table.concat(s.logs, ' | '):find(said, 1, true), kind)
            p.tick() eq(bar.refreshes, 1, kind .. ': once a row')
            L.on('stock:y'); p.tick()
            eq(bar.IndicatorType, 'UnEquip', kind .. ": SB's type back on our other row") eq(bar.refreshes, 2, kind)
            L.on('custom:x'); p.tick() eq(bar.IndicatorType, 'UnEquip_FavoritesOff', kind)
            ok(fav(), kind .. ': ours again')
            L.sb(); bar.IndicatorType = 'Equip'; p.tick()
            eq(bar.IndicatorType, 'Equip', kind .. ": SB's row: SB's own type left alone") eq(bar.refreshes, 3, kind)
            -- A bar whose Favorite hint is not told (no hints in its box): SB's own stays, ours goes while it is
            -- looked for and shows once it is not told after FAV_TRIES frames.
            bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'UnEquip'
            function bar:EventNotification() end
            s.master.WB_Common_Indicator = bar
            L.on('custom:z'); p.tick()
            eq(bar.IndicatorType, 'UnEquip_FavoritesOff', kind)
            eq(fav(), nil, kind .. ": SB's Favorite hint looked for: ours left out")
            eq(count(s.logs, "equip hints: our Favorite hint left out while SB's bar shows its own (Favorite once)"),
                1, kind)
            for _ = 1, 40 do p.tick() end
            ok(fav(), kind .. ': not told after FAV_TRIES frames: ours shows')
            eq(count(s.logs, "equip hints: our Favorite hint shows on our custom:z row with no hint of SB's bar Collapsed"
                .. ' as its Favorite'), 1, kind)
        end
    end,
    -- Again (game of 9454cc26): the FavoritesOff type still drew SB's 'G Favorite' (the item's other
    -- state). SB's Favorite hint is the one hint of its bar's ButtonHorizontalBox whose label changed with the type: it
    -- is Collapsed on our custom row, also when SB runs its Refresh a frame later; the type put back shows it again.
    -- The Nano Suit list as Lily's list; a bar already on a FavoritesOff type switches to the other one.
    sbs_favorite_hint_is_hidden_on_a_custom_row = function()
        for _, case in ipairs({{'suit', true}, {'lily', true}, {'lily', false}}) do
            local kind, at_once = case[1], case[2]
            local p, s, L = make({})
            local bar = F.widget('WB_Common_Indicator', 4)
            bar.IndicatorType = 'Equip_FavoritesOff'
            local box = F.panel('ButtonHorizontalBox')
            bar.ButtonHorizontalBox = box
            local labels = {Equip = {'Equip', 'Deselect Favorite', 'View Stats'},
                Equip_FavoritesOff = {'Equip', 'Favorite', 'View Stats'}}
            local texts = {}
            for i = 1, 3 do
                local b = F.panel('Hint' .. i)
                texts[i] = F.text('text_ps', labels.Equip_FavoritesOff[i])
                local root = F.panel('Overlay_1')
                root:AddChild(texts[i])
                b.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
                b.vis = 4
                box:AddChild(b)
            end
            local function apply() -- SB's RefreshIndicator: each row's label, each hint shown.
                for i = 1, 3 do texts[i].t = labels[bar.IndicatorType][i]; box.children[i].vis = 4 end
            end
            function bar:EventNotification(name) if name == 'Refresh' and at_once then apply() end end
            s.master.WB_Common_Indicator = bar
            L.kind = kind
            local tag = kind .. (at_once and ' at once' or ' a frame later')
            L.on('custom:x'); p.tick()
            eq(bar.IndicatorType, 'Equip', tag .. ': the other type')
            if not at_once then
                eq(box.children[2].vis, 4, tag .. ': not hidden before SB refreshed')
                -- SB's Favorite hint shows: ours is left out (Favorite once).
                for _, h in ipairs(s.hint_line or {}) do ok(h.id ~= 'fav', tag .. ': no Favorite of ours beside SB\'s') end
                apply(); p.tick()
            end
            eq(box.children[2].vis, 1, tag .. ": SB's Favorite hint Collapsed")
            eq(box.children[1].vis, 4, tag) eq(box.children[3].vis, 4, tag)
            local said = "equip hints: SB's Favorite hint hidden on our custom:x row (hint 2 of 3: 'Favorite' -> 'Deselect Favorite')"
            eq(count(s.logs, said), 1, tag)
            local function fav() for _, h in ipairs(s.hint_line or {}) do if h.id == 'fav' then return h end end end
            ok(fav(), tag .. ': our Favorite hint stays')
            local calls = #F.calls
            p.tick() p.tick()
            eq(#F.calls, calls, tag .. ': nothing written once found')
            -- Measured in game (f_line 1.0 KB a pass on the idle Drone list): the content is asked through the
            -- root kept, no WidgetTree read a frame.
            local hb = box.children[2]
            local tree, tree_reads = rawget(hb, 'WidgetTree'), 0
            hb.WidgetTree = nil
            setmetatable(hb, {__index = function(_, k) if k == 'WidgetTree' then tree_reads = tree_reads + 1; return tree end end})
            p.tick() p.tick() p.tick()
            setmetatable(hb, nil); hb.WidgetTree = tree
            eq(tree_reads, 0, tag .. ': no WidgetTree read a frame')
            -- Game check of f477f5c4: SB showed the hint again right after; the next tick Collapses it again.
            local root = box.children[2].WidgetTree.RootWidget
            eq(root.vis, 1, tag .. ": the hint's content Collapsed (SB's Refresh leaves it)")
            local QUIET = require('closet.equip.list').QUIET
            box.children[2].vis = 4; root.vis = 4; s.now = s.now + QUIET; p.tick() -- No input here: a List.QUIET s on.
            eq(root.vis, 1, tag .. ': content Collapsed again after SB showed it')
            eq(count(s.logs, "equip hints: SB's Favorite hint shown again on our custom:x row: Collapsed again"), 1, tag)
            -- Measured in game (f_line 0.2 KB a pass on the idle Drone list, one IsVisible a frame): with no input
            -- for EquipPage.SENSE s the kept content is asked once a List.QUIET s; shown again then, Collapsed again
            -- within it.
            local visible, reads = root.IsVisible, 0
            root.IsVisible = function(...) reads = reads + 1; return visible(...) end
            s.now = s.now + EquipPage.SENSE + 0.01; p.tick()
            reads = 0
            for _ = 1, 20 do s.now = s.now + 0.01; p.tick() end
            ok(reads <= 1, tag .. ': ' .. reads .. ' content reads in 0.2 s idle')
            root.vis = 4
            s.now = s.now + QUIET; p.tick()
            root.IsVisible = visible
            eq(root.vis, 1, tag .. ': Collapsed again within List.QUIET s')
            eq(count(s.logs, "equip hints: SB's Favorite hint's content asked once a List.QUIET s with no input"), 1,
                tag)
            at_once = true
            L.on('stock:y'); p.tick()
            eq(bar.IndicatorType, 'Equip_FavoritesOff', tag .. ': type back') eq(box.children[2].vis, 4, tag .. ': shown again')
            ok(root.vis ~= 1, tag .. ": the hint's content back")
        end
    end,
    -- Measured in game (f_line 0.2 KB a pass on the idle Drone list): over engine-like objects (fakes.lua
    -- F.engine), idle on our custom row of a comrade's list with SB's Favorite hint Collapsed, the hint line's lap
    -- allocates under 0.05 KB a frame (one IsVisible a frame before).
    an_idle_custom_row_with_sbs_favorite_hidden_allocates_little = function()
        local laps, last = {}, 0
        local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
        local p, s, L = make({}, nil, {engine = true, lap = lap})
        local W = s.W
        local bar = F.widget('WB_Common_Indicator', 4)
        bar.IndicatorType = 'Equip_FavoritesOff'
        local box = F.panel('ButtonHorizontalBox')
        bar.ButtonHorizontalBox = box
        local labels = {Equip = {'Equip', 'Deselect Favorite'}, Equip_FavoritesOff = {'Equip', 'Favorite'}}
        local texts = {}
        for i = 1, 2 do
            local b = F.panel('Hint' .. i)
            texts[i] = F.text('text_ps', labels.Equip_FavoritesOff[i])
            local root = F.panel('Overlay_1')
            root:AddChild(texts[i])
            b.WidgetTree = F.obj('WidgetTree', {RootWidget = root})
            box:AddChild(b)
        end
        function bar:EventNotification(name)
            if name == 'Refresh' then for i = 1, 2 do texts[i].t = labels[bar.IndicatorType][i] end end
        end
        W.master.WB_Common_Indicator = bar
        L.kind = 'drone'
        L.on('custom:x')
        local function step(n) for _ = 1, n do s.now = s.now + 0.009; p.tick() end end
        step(math.ceil(EquipPage.SENSE / 0.009) + 20)
        eq(box.children[2].WidgetTree.RootWidget.vis, 1, "SB's Favorite hint's content Collapsed")
        local n = 220
        collectgarbage('collect') collectgarbage('stop')
        for k in pairs(laps) do laps[k] = 0 end
        last = collectgarbage('count')
        step(n)
        collectgarbage('restart')
        ok((laps.f_line or 0) / n < 0.05, ('f_line %.3f KB a frame'):format((laps.f_line or 0) / n))
    end,
    -- Review (Minor f): studio.lua's make() drops each comrade's preview (c.hover) when the studio actor is
    -- replaced. The next rested read on the same row and choices hands the preview again (studio.actor() in the key).
    a_new_studio_actor_shows_the_rested_row_again = function()
        local p, s, L, _, ST = make({})
        s.D.choices_key = function() return s.worn end
        local actor = {}
        function ST.actor() return actor end
        L.kind = 'lily'
        L.on('custom:x')
        local function step(n) for _ = 1, n do s.now = s.now + 0.11; p.tick() end end
        step(5)
        eq(ST.lily_at, 'x', "the row's preview on Lily")
        local n = #ST.lilies
        step(5)
        eq(#ST.lilies, n, 'rested: not handed again')
        ST.lily_at = nil -- studio.lua's make() at the replacement: the comrade's preview dropped.
        actor = {} -- The new studio actor.
        step(2)
        eq(ST.lily_at, 'x', "the row's preview back on the new studio")
        step(5)
        eq(#ST.lilies, n + 1, 'once: rested again on the new studio')
        eq(count(s.logs, 'equip: a new studio actor shows the rested row again (its comrade preview back)'), 1)
    end,
    -- Measured in game (hover 0.1 KB a pass idle on the top screen and the Drone list, region 0.2 on the Custom
    -- list): a rested read shows its look once; the closet's choices are not copied again while the read, the choices
    -- (D.choices_key) and the shown look stay. New choices show again; a look the studio refused is asked again.
    a_rested_read_shows_its_look_once = function()
        for _, where in ipairs({'grid', 'list', 'custom'}) do
            local laps, last = {}, 0
            local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
            local p, s, L, _, ST, _, R = make({}, nil, {lap = lap})
            local D = s.D
            D.choices_key = function() return s.worn end
            local choices, get = 0, D.choices
            D.choices = function() choices = choices + 1; return get() end
            if where == 'grid' then L.kind = nil
            elseif where == 'list' then L.on('custom:x')
            else
                L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
                eq(p.sort(), 'custom', where)
                R.sel = R.rows[2]
            end
            local function step(n) for _ = 1, n do s.now = s.now + 0.11; p.tick() end end
            step(10)
            local shows = ST.shows
            choices = 0
            collectgarbage('collect') collectgarbage('stop')
            for k in pairs(laps) do laps[k] = 0 end
            last = collectgarbage('count')
            step(30)
            collectgarbage('restart')
            ok(choices <= 1, where .. ': ' .. choices .. ' copies of the choices in 30 idle reads')
            -- The look's sig (a table and a string a read before: 0.228 KB a read on the grid) made no more: the hover
            -- lap stays under 0.05 KB a read. The Custom page's region lap also holds the layout send over these fakes.
            local kb = (laps.hover or 0) / 30
            if where ~= 'custom' then ok(kb < 0.05, ('%s: %.3f KB a read'):format(where, kb)) end
            eq(ST.shows, shows, where .. ': nothing shown again')
            ok(count(s.logs, 'equip: a rested read with the same row and choices shows nothing again') == 1,
                where .. ': said once')
            choices = 0
            s.worn = {{fit = 'w', slots = {'Hair'}}} -- New choices (a new table): their look made again.
            step(2)
            ok(choices >= 1, where .. ': new choices read')
            if where == 'grid' then
                eq(ST.shows, shows + 1, where .. ': new choices shown')
                local show = ST.show
                ST.show = function() ST.shows = ST.shows + 1; return false, 'refused' end
                s.worn = {{fit = 'v', slots = {'Gloves'}}}
                step(2)
                local asked = ST.shows
                s.now = s.now + EquipPage.RETRY
                step(2)
                ST.show = show
                ok(ST.shows > asked, where .. ': a refused look asked again')
            end
        end
    end,
    -- Measured in game (the top screen idle): a list read off a list makes no table in its sort and read laps (a
    -- new empty sort set and a new read each time before).
    a_read_off_a_list_makes_no_table = function()
        local laps, last = {}, 0
        local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
        local p, s, L = make({}, nil, {lap = lap})
        L.kind = nil
        local function step(n) for _ = 1, n do s.now = s.now + 0.11; p.tick() end end
        step(10)
        collectgarbage('collect') collectgarbage('stop')
        for k in pairs(laps) do laps[k] = 0 end
        last = collectgarbage('count')
        step(30)
        collectgarbage('restart')
        local kb = ((laps.sort or 0) + (laps.read or 0)) / 30
        ok(kb < 0.01, ('sort and read %.3f KB a read'):format(kb))
        eq(count(s.logs, 'equip: a read off a list keeps its empty sort set and read, no table made'), 1)
    end,
    -- Game check of 43ebf5e7: Lily's Clothes opened on our worn Cindy row showed SB's 'G Favorite' beside ours.
    -- SB's bar had no list type yet at the open: it is read again while our row stays and switched once it has one;
    -- after FAV_WAIT s it is read no more.
    sbs_favorite_hint_is_switched_when_a_list_opens_on_our_row = function()
        local p, s, L = make({})
        s.now = 0
        local bar = F.widget('WB_Common_Indicator', 4)
        bar.IndicatorType = 'Main'
        local refreshes = 0
        function bar:EventNotification(name) if name == 'Refresh' then refreshes = refreshes + 1 end end
        s.master.WB_Common_Indicator = bar
        L.kind = 'lily'
        L.on('custom:x'); p.tick()
        eq(bar.IndicatorType, 'Main', 'no list type: nothing switched') eq(refreshes, 0)
        eq(count(s.logs, "equip hints: SB's bar reads Main on our custom:x row: read again until it reads Equip or UnEquip"), 1)
        s.now = 0.5; bar.IndicatorType = 'UnEquip'; p.tick()
        eq(bar.IndicatorType, 'UnEquip_FavoritesOff', "SB's list type: switched") eq(refreshes, 1)
        eq(count(s.logs, "equip hints: SB's bar switched on our custom:x row (UnEquip -> UnEquip_FavoritesOff), once it read its list type"), 1)
        L.on('stock:y'); p.tick()
        bar.IndicatorType = 'Main'
        L.on('custom:x'); p.tick()
        s.now = 0.5 + 2 + 0.1; bar.IndicatorType = 'Equip'; p.tick()
        eq(bar.IndicatorType, 'Equip', 'past FAV_WAIT s: read no more') eq(refreshes, 2)
    end,
    -- Review: a bar that never reads its list type (the wait, then past FAV_WAIT s) was not switched, so
    -- no Favorite hint of SB's is looked for: our clickable Favorite shows all the while on the suit and Lily lists.
    our_favorite_hint_shows_on_a_bar_with_no_list_type = function()
        for _, kind in ipairs({'suit', 'lily'}) do
            local p, s, L = make({})
            s.now = 0
            local bar = labelled_bar('Equip')
            bar.IndicatorType = 'Main'
            s.master.WB_Common_Indicator = bar
            L.kind = kind
            local function fav() for _, h in ipairs(s.hint_line or {}) do if h.id == 'fav' then return h end end end
            for _, t in ipairs({0, 3, 10}) do
                s.now = t; L.on('custom:x'); p.tick()
                eq(bar.IndicatorType, 'Main', kind .. ': nothing switched') eq(bar.refreshes, 0, kind)
                ok(fav(), ('%s at %d s: ours shows'):format(kind, t))
            end
            eq(count(s.logs, "equip hints: our Favorite hint left out while SB's bar shows its own (Favorite once)"),
                0, kind)
        end
    end,
    -- Without a changed label SB's hint stays, said once after FAV_TRIES frames.
    sbs_favorite_hint_not_told_is_said_once = function()
        local p, s, L = make({})
        local bar = F.widget('WB_Common_Indicator', 4)
        bar.IndicatorType = 'UnEquip'
        function bar:EventNotification() end
        s.master.WB_Common_Indicator = bar
        L.on('custom:x')
        for _ = 1, 40 do p.tick() end
        eq(count(s.logs, "equip: SB's Favorite hint not told in its bar (0 labels changed in 30 frames): it stays"), 1)
    end,
    a_favourite_needs_a_custom_outfit = function()
        local p, s, L = make({})
        L.on('stock:y'); p.tick()
        eq(p.key('fav'), false) eq(#s.fav_calls, 0)
    end,
    -- Task 10: Make preview pictures starts the bulk run while paused (menu=true: it skips the SBO menu's wait) by pad
    -- A, Enter or Space and a click on the row.
    make_thumbs_by_pad_and_key = function()
        local p, s, L = make({})
        L.on('make_thumbs'); p.tick()
        eq(p.pad('select'), true) same(s.thumbs, {{'run', false, nil, true}}, 'pad A')
        eq(p.key('select'), true) same(s.thumbs[2], {'run', false, nil, true}, 'Enter or Space')
        eq(p.click('left'), true) same(s.thumbs[3], {'run', false, nil, true}, 'a click on the row')
        eq(#s.thumbs, 3) eq(count(s.logs, 'make_thumbs: needs Task 10'), 0)
    end,
    -- Task 10 fix: once a bulk run the row started ends, our rows are filled again (their pictures may be new).
    a_bulk_run_end_refreshes_the_rows = function()
        local p, s, L = make({})
        L.on('make_thumbs'); p.tick()
        s.running = true
        p.pad('select'); local before = L.refreshes
        p.tick() eq(L.refreshes, before, 'still running')
        s.running = false
        p.tick() eq(L.refreshes, before + 1, 'ended: refreshed') p.tick() eq(L.refreshes, before + 1, 'once')
    end,
    -- P5 Make preview (Schizo 1 Dec 2026): P, the pad's View held (menu) or a click on its hint on a row of ours opens
    -- the framing mode: the guide shows, every SB action held, the camera free (mouse, pad view); Enter, Space, A or a
    -- click on Take picture captures the guide's square (thumbs.make with the guide's BOX) into the row's icon
    -- (o.made), told; Esc, B or a click on Cancel leaves it; nothing on SB's rows.
    make_preview_by_p_view_and_click = function()
        local Guide = require('closet.equip.frame_guide')
        local SHOT = {at = {X = 1, Y = 2, Z = 3}, look = {X = 101, Y = 2, Z = 3}, tanv = 0.2666}
        for _, how in ipairs({'key', 'pad', 'click'}) do
            local c = fake_cam()
            function c.shot() return SHOT end
            function c.tick(_, top, view) c.ticks = c.ticks + 1; c.top, c.view = top, view end
            local p, s, L = make({FullOutfit = 'y'}, nil, {cam = c})
            L.on('custom:x'); p.tick()
            if how == 'key' then eq(p.key('picture'), true)
            elseif how == 'pad' then eq(p.pad('menu'), true)
            else s.hint_hover = 'preview'; eq(p.click('left'), true); s.hint_hover = nil end
            eq(s.guide, true, how .. ': the guide shows') eq(held(s), 1, how .. ': every SB action held')
            p.tick() eq(c.top, true, how .. ': the mouse moves the camera') eq(c.view, true, how .. ': the pad too')
            local ids = {}
            for _, h in ipairs(s.hint_line or {}) do ids[#ids + 1] = h.id end
            same(ids, {'cancel', 'snap'}, how .. ': Take picture, then Cancel (the hints right to left)')
            eq(p.key('cam_left'), true) same(c.words, {'cam_left'}, how .. ': J turns')
            eq(p.key('down'), true) eq(p.pad('right'), true) eq(#s.opens, 0, how .. ': nothing else runs')
            if how == 'key' then eq(p.key('select'), true)
            elseif how == 'pad' then eq(p.pad('select'), true)
            else s.hint_hover = 'snap'; eq(p.click('left'), true); s.hint_hover = nil end
            same(s.thumbs, {{'make', 'x', SHOT, Guide.BOX}}, how .. ': the guide square')
            same(s.made, {'x'}, how .. ': its icon read again') eq(s.guide, false, how .. ': the guide gone')
            -- Game check of 8ed5d184: the notice drew as a chat line over the left column. The Make preview hint
            -- reads it for EquipPage.SAVED s instead, as Save preset does; no chat line.
            eq(#s.tells, 0, how .. ': no chat line') eq(held(s), 3, how .. ': our row: pick')
            local function preview_label()
                p.tick()
                for _, h in ipairs(s.hint_line or {}) do if h.id == 'preview' then return h[1], h.base end end
            end
            -- The message is laid out in its hint's place (base), never on a row more.
            local said, base = preview_label()
            -- Measured in game (f_line 1.0 KB a pass on the idle Drone list): the same hint table a frame.
            local function preview() for _, h in ipairs(s.hint_line or {}) do if h.id == 'preview' then return h end end end
            local kept = preview()
            p.tick()
            ok(rawequal(preview(), kept), how .. ': the Make preview hint table kept')
            eq(said, T.en.closet.picture.saved:format('X'), how .. ': the hint says it')
            eq(base, T.en.closet.equip.hints.preview, how .. ': in the place of Make preview')
            s.now = (s.now or 0) + EquipPage.SAVED + 1
            said, base = preview_label()
            eq(said, T.en.closet.equip.hints.preview, how .. ': then Make preview again') eq(base, nil)
            -- Back leaves it with no picture.
            p.key('picture')
            if how == 'key' then p.key('back') elseif how == 'pad' then p.pad('back')
            else s.hint_hover = 'cancel'; p.click('left'); s.hint_hover = nil end
            eq(s.guide, false, how .. ': cancelled') eq(#s.thumbs, 1, how .. ': no picture')
            s.snap_fails = true; p.key('picture'); p.key('select')
            eq(#s.tells, 0, how .. ': no chat line on a failure') eq(#s.made, 1, how .. ': never on a failure')
            eq(preview_label(), T.en.closet.picture.failed, how .. ': the hint says the failure')
            s.snap_fails = false
            L.sb(); p.tick()
            eq(p.key('picture'), false, 'SB row: P') eq(p.pad('menu'), false, 'SB row: View held')
        end
        -- A region piece: its rows of the fit take the new icon in place (game check of f629afd4: the page opened
        -- again on its row drew the row's name blank 1 to 3 s): no reopen, the selection stays.
        local p, s, _, _, _, _, R = on_button({}, 'head')
        p.pad('select')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        p.tick() eq(p.pad('menu'), true) eq(s.guide, true, 'a region piece')
        local opens = #R.opens
        s.made_tex = {'the new picture'} -- O.made's texture goes on the region page's drawn entry.
        p.pad('select') eq(#R.opens, opens, 'not opened again') same(R.reicons, {'g'}, 'its icon read again in place')
        eq(R.reicon_tex, s.made_tex, ": with o.made's texture")
        eq(R.sel.id, 'Glasses:g') eq(p.showing(), true) eq(held(s), 1)
        eq(count(s.logs, 'equip: Make preview of g: icon read again on 1 row(s) of the region page, no reopen'), 1)
    end,
    -- Game check of f629afd4: Take picture stalled the game 904 to 2357 ms: thumbs.make answers a few ticks
    -- after its capture. The framing mode ends on the press; the icon is read again and the hint tells saved only once
    -- the answer comes, failed when it says so.
    make_preview_waits_for_the_picture = function()
        local c = fake_cam()
        function c.shot() return {} end
        local p, s, L = make({FullOutfit = 'y'}, nil, {cam = c})
        L.on('custom:x'); p.tick()
        s.snap_later = true
        local function preview_label()
            p.tick()
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'preview' then return h[1] end end
        end
        p.key('picture'); p.key('select')
        eq(s.guide, false, 'the framing mode ends on the press') eq(s.made, nil, 'no icon before the answer')
        eq(preview_label(), T.en.closet.equip.hints.preview, 'nothing told yet')
        -- Game check of ffff77e3: taken or failed logged once, on the answer, never on the press.
        eq(count(s.logs, 'equip: Make preview of x taken'), 0, 'not logged before the answer')
        s.snap_done(true, 'framed.png')
        same(s.made, {'x'}, 'the icon read again on the answer')
        eq(count(s.logs, 'equip: Make preview of x taken'), 1, 'logged on the answer')
        eq(preview_label(), T.en.closet.picture.saved:format('X'), 'told saved')
        s.now = (s.now or 0) + EquipPage.SAVED + 1
        p.key('picture'); p.key('select')
        s.snap_done(false, 'closet thumbs: the capture went before its export')
        eq(#s.made, 1, 'never on a failure') eq(preview_label(), T.en.closet.picture.failed, 'told failed')
        eq(count(s.logs, 'equip: Make preview of x failed: closet thumbs: the capture went before its export'), 1)
        eq(count(s.logs, 'equip: Make preview of x taken'), 1, 'a failure is not logged as taken')
        -- A press thumbs refuses: failed once, at once.
        s.snap_later, s.snap_fails = false, true
        p.key('picture'); p.key('select')
        s.snap_fails = false
        eq(count(s.logs, 'equip: Make preview of x failed: closet thumbs: no closet camera'), 1)
        eq(count(s.logs, 'equip: Make preview of x taken'), 1)
    end,
    -- Review of b4b0ceb5: the framing mode warms the picture's capture up (thumbs.warm with the studio camera's
    -- shot) as its guide shows; Cancel drops it (thumbs.cool), as the page's close does; Take picture hands it to
    -- thumbs.make. A refused warm-up is logged and the framing goes on.
    make_preview_warms_the_capture_up = function()
        local SHOT = {at = {X = 1, Y = 2, Z = 3}, look = {X = 101, Y = 2, Z = 3}, tanv = 0.2666}
        local c = fake_cam()
        function c.shot() return SHOT end
        local p, s, L = make({FullOutfit = 'y'}, nil, {cam = c})
        L.on('custom:x'); p.tick()
        p.key('picture')
        same(s.warms, {SHOT}, 'warmed up at the camera as the guide shows') eq(s.cools, nil)
        p.key('back')
        eq(s.cools, 1, 'Cancel: dropped') eq(#s.thumbs, 0, 'no picture')
        p.key('picture'); p.key('select')
        eq(#s.warms, 2) eq(s.thumbs[1][1], 'make', 'Take picture: make takes it')
        s.warm_fails = true
        p.key('picture')
        eq(s.guide, true, 'a refused warm-up: the framing goes on')
        eq(count(s.logs, 'equip: Make preview warm-up not started: closet thumbs: a preview picture is being made'), 1)
        local cools = s.cools
        p.forget()
        eq(s.cools, cools + 1, 'the pause menu closed in the framing mode: dropped')
    end,
    -- Make preview's guide opens centred on her: her head (thumbs.spot 'head') on the Head page, her body
    -- ('full') on SB's lists, from the studio's Mesh_Body (cam.body), placed by FrameGuide.place and logged once; the
    -- picture is that box. Her place not read: the fixed FrameGuide.BOX, logged with why.
    make_preview_centres_the_guide_on_her = function()
        local Guide = require('closet.equip.frame_guide')
        local BODY = {}
        local function logged(s, needle)
            local n = 0
            for _, l in ipairs(s.logs) do if l:find(needle, 1, true) then n = n + 1 end end
            return n
        end
        -- SB's list (the Nano Suit list): her body, by key P.
        local c = fake_cam()
        function c.shot() return {} end
        function c.body() return BODY end
        local p, s, L = make({FullOutfit = 'y'}, nil, {cam = c})
        s.spots = {full = {x = 2800, y = 1100, half = 900}, head = {x = 2900, y = 500, half = 250}}
        L.on('custom:x'); p.tick()
        eq(p.key('picture'), true)
        same(s.spot_asks, {{BODY, 'full'}}, 'her body on a list')
        local box = Guide.place(2800, 1100, 900)
        same(s.guide_box, box, 'the guide on her body')
        eq(logged(s, 'equip: Make preview guide on her full: centre 2800 1100, box 1900 200 1800'), 1, 'logged once')
        p.key('select')
        same(s.thumbs[#s.thumbs][4], box, 'the picture is that box')
        -- Her place not read: the fixed box, said why.
        s.spots = nil
        p.key('picture') same(s.guide_box, Guide.BOX, 'the fixed box')
        eq(logged(s, 'equip: Make preview guide at its fixed place (her middle did not project)'), 1)
        p.key('back')
        -- The Head page: her head, by the pad's View held.
        local c2 = fake_cam()
        function c2.shot() return {} end
        function c2.body() return BODY end
        local p2, s2, _, _, _, _, R = on_button({}, 'head', {cam = c2})
        s2.spots = {full = {x = 2800, y = 1100, half = 900}, head = {x = 2900, y = 500, half = 250}}
        p2.pad('select')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        p2.tick() eq(p2.pad('menu'), true)
        same(s2.spot_asks[#s2.spot_asks], {BODY, 'head'}, 'her head on the Head page')
        same(s2.guide_box, Guide.place(2900, 500, 250), 'the guide on her head')
        p2.pad('select')
        same(s2.thumbs[#s2.thumbs][4], Guide.place(2900, 500, 250), 'the head picture is that box')
    end,
    reset_asks_first = function()
        local p, s, L = make({FullOutfit = 'x'})
        L.on('reset'); p.tick()
        eq(p.pad('select'), true) same(opened(s), {'open_confirm', 'reset'}) eq(s.offs, 0)
        p.pad('back')
        eq(p.key('select'), true) eq(#s.opens, 2) eq(s.offs, 0)
        s.K.at = 'yes'; p.key('select')
        eq(s.offs, 1, 'Yes resets') eq(p.showing(), false)
    end,
    clear_asks_first_by_pad_key_and_click = function()
        local p, s, L = make({})
        L.on('clear_thumbs'); p.tick()
        eq(p.pad('select'), true) same(opened(s), {'open_confirm', 'clear'}) same(s.thumbs, {})
        s.K.at = 'yes'; p.pad('select')
        same(s.thumbs, {'clear'}, 'Yes by pad') eq(p.showing(), false)
        s.K.at = nil; L.on('clear_thumbs'); p.tick()
        eq(p.key('select'), true) eq(#s.opens, 2) same(s.thumbs, {'clear'})
        s.K.at = 'yes'; p.key('select')
        same(s.thumbs, {'clear', 'clear'}, 'Yes by key')
        s.K.at = nil; L.on('clear_thumbs'); p.tick()
        eq(p.click('left'), true) eq(#s.opens, 3, 'a click on the row') same(s.thumbs, {'clear', 'clear'})
        s.K.at = 'yes'; eq(p.click('left'), true)
        same(s.thumbs, {'clear', 'clear', 'clear'}, 'Yes by a click')
        s.K.at = nil; L.on('clear_thumbs'); p.tick()
        p.pad('select'); p.pad('back')
        eq(#s.thumbs, 3, 'back makes no call') eq(p.showing(), false)
    end,
    off_the_page_nothing_is_ours = function()
        local p, s, L = make({})
        s.page = 2
        L.on('custom:x'); p.tick()
        eq(p.shown(), false)
        for _, w in ipairs({'select', 'back', 'up', 'down', 'left', 'right', 'menu'}) do
            eq(p.pad(w), false, 'pad ' .. w)
        end
        for _, w in ipairs({'select', 'back', 'up', 'down', 'left', 'right', 'fav'}) do
            eq(p.key(w), false, 'key ' .. w)
        end
        eq(p.click('left'), false) eq(p.click('right'), false) eq(#s.wears, 0)
    end,
    back_with_no_page_is_not_ours = function()
        local p, _, L = make({})
        L.on('custom:x'); p.tick()
        eq(p.pad('back'), false) eq(p.key('back'), false) eq(p.click('right'), false)
    end,
    a_stick_right_does_not_open_the_page = function()
        local p, s, L, _, ST = make({})
        L.on('custom:x'); p.tick()
        local shows = ST.shown
        eq(p.pad('right'), true, 'swallowed') eq(p.pad('left'), true)
        eq(#s.opens, 0) eq(#s.wears, 0) eq(ST.shown, shows) eq(p.showing(), false)
    end,
    right_opens_the_colour_page_by_pad_and_key = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        s.held = 0; p.tick()
        s.held = 3; p.tick()
        eq(opened(s)[1], 'open_outfit') eq(opened(s)[2], 'x') same(map(opened(s)[3]), {FullOutfit = 'x'})
        eq(held(s), 1) eq(s.W.inven.vis, HIDDEN, 'SB list Hidden') eq(s.W.main.vis, HIDDEN)
        p.tick() p.tick() eq(#s.opens, 1, 'held: nothing more')
        eq(p.pad('back'), true)
        eq(p.showing(), false) eq(held(s), 1, 'the same B kept from SB')
        s.now = s.now + EquipPage.DROP; p.tick()
        eq(held(s), 3, 'hold(0) asked: back to pick on our row')
        eq(s.W.inven.vis, 4, 'SB list shows') eq(s.W.main.vis, 4)
        eq(p.key('right'), true, 'the Right arrow') eq(#s.opens, 2) eq(held(s), 1) eq(s.W.inven.vis, HIDDEN)
        eq(p.key('back'), true) eq(p.showing(), false) eq(s.W.inven.vis, 4)
    end,
    -- The press that opened the page by the D-pad also comes as the pad word right: it does not change the first row.
    a_dpad_open_drops_its_own_right = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        s.held = 0; p.tick(); s.held = 3; p.tick()
        eq(p.showing(), true)
        eq(p.pad('right'), true) same(s.K.navs, {}, 'dropped')
        s.now = 1
        p.pad('right') same(s.K.navs, {'right'}, 'a later press reaches the page')
    end,
    -- Schizo's decision: no Colour and options row; a left click on the hint line's Colour & options hint opens the
    -- highlighted outfit's page (the mouse path), a right click goes back.
    mouse_opens_and_closes = function()
        local p, s, L = make({})
        L.on('custom:y'); p.tick()
        s.hint_hover = 'colour'
        eq(p.click('left'), true) eq(opened(s)[2], 'y') eq(p.showing(), true)
        eq(p.click('right'), true, 'a right click goes back') eq(p.showing(), false)
        p.tick()
        eq(p.click('left'), true) eq(#s.opens, 2, 'the hint again') eq(opened(s)[2], 'y')
        eq(p.click('right'), true) eq(p.showing(), false)
        eq(p.click('right'), false, 'no page: SB gets it')
    end,
    -- The Colour & options hint beside the camera hint: the D-pad Right glyph on a pad, the Right arrow word on the
    -- keyboard; shown on SB's and our Nano Suit rows with no closet page, hidden under a page.
    -- Lily's Clothes list: the Colour & options hint on our CNS row and on SB's stock row (same as Eve's Nano Suit).
    the_colour_hint_shows_on_a_lily_cns_row = function()
        local p, s, L = make({})
        local function has(want)
            for _, h in ipairs(s.hint_line or {}) do if h[1] == want[1] and h[2] == want[2] then return h end end
        end
        L.kind = 'lily'
        L.on('custom:y'); p.tick()
        local h = has({'Colour & options', 'None'})
        ok(h, 'the keyboard hint on our Lily row') eq(h.id, 'colour') eq(h.key, 'Right') eq(h.text, 'Right arrow')
        eq(p.key('right'), true) eq(p.showing(), true) eq(opened(s)[2], 'y')
        p.key('back') eq(p.showing(), false)
        L.sb(); p.tick()
        ok(has({'Colour & options', 'None'}), "on SB's Lily stock row, as on Eve's")
        eq(p.key('right'), true, 'Right opens Global colours on Lily stock rows')
        eq(p.showing(), true) eq(opened(s)[2], nil)
    end,
    -- Adam's Clothes list: Colour & options on our CNS row and on SB's stock row by D-pad Right, the Right arrow or a
    -- click on its hint; the page is Adam's ('adam'), its outfit alone, never EVE's look.
    the_colour_page_opens_on_adams_rows_by_pad_key_and_click = function()
        for _, how in ipairs({'dpad', 'key', 'click'}) do
            local p, s, L = make({FullOutfit = 'x'})
            L.kind = 'adam'
            local function press()
                if how == 'dpad' then s.held = 3; p.tick(); s.held = 0; p.tick()
                elseif how == 'key' then eq(p.key('right'), true, how)
                else s.hint_hover = 'colour'; eq(p.click('left'), true, how); s.hint_hover = nil end
            end
            L.on('custom:y'); p.tick()
            press()
            eq(p.showing(), true, how) eq(opened(s)[2], 'y', how) eq(opened(s)[4], 'adam', how .. ': his page')
            same(map(opened(s)[3]), {FullOutfit = 'y'}, how .. ': his outfit alone')
            p.pad('back') eq(p.showing(), false, how)
            L.sb(); p.tick()
            press()
            eq(p.showing(), true, how .. ': SB row') eq(opened(s)[2], nil) eq(opened(s)[4], 'adam')
        end
    end,
    -- SB's Earring list: our pack earring row and a stock earring row open their Colour & options by D-pad Right, the
    -- Right arrow or a click on its hint (CNS Ears packs and stock accessory controls); SB's own row has none.
    earring_rows_open_colour_by_pad_key_and_click = function()
        for _, how in ipairs({'dpad', 'key', 'click'}) do
            for _, id in ipairs({'custom:e1', 'stock:SB.e2'}) do
                local p, s, L = make({FullOutfit = 'x'})
                L.kind = 'earring'
                local r = L.on(id); p.tick()
                local hint = false
                for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then hint = true end end
                eq(hint, true, how .. ' ' .. id .. ': the hint')
                if how == 'dpad' then s.held = 3; p.tick(); s.held = 0
                elseif how == 'key' then eq(p.key('right'), true, how)
                else s.hint_hover = 'colour'; eq(p.click('left'), true, how); s.hint_hover = nil end
                eq(p.showing(), true, how .. ' ' .. id) eq(opened(s)[1], 'open_outfit') eq(opened(s)[2], r.fit, how)
                p.pad('back') eq(p.showing(), false)
                L.sb(); p.tick()
                hint = false
                for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then hint = true end end
                eq(hint, false, "SB's own earring row: no hint") eq(p.key('right'), false)
            end
        end
    end,
    the_colour_hint_shows_on_a_suit_row = function()
        local p, s, L = make({})
        local function has(want)
            for _, h in ipairs(s.hint_line or {}) do if h[1] == want[1] and h[2] == want[2] then return h end end
        end
        L.on('custom:x'); p.tick()
        local h = has({'Colour & options', 'None'})
        ok(h, 'the keyboard hint') eq(h.id, 'colour') eq(h.key, 'Right')
        ok(has({'Camera/Lighting', 'None'}).key == 'C', 'beside the camera hint, its key C')
        s.pad_dev = true; p.tick()
        ok(has({'Colour & options', 'UI_DPad_Right'}), 'the pad hint')
        L.sb(); p.tick() ok(has({'Colour & options', 'UI_DPad_Right'}), "on SB's suit row in SB's sort")
        L.on('custom:x'); p.tick()
        p.key('right') eq(p.showing(), true) p.tick()
        ok(not has({'Colour & options', 'UI_DPad_Right'}), 'not under a closet page')
        s.hint_hover = 'colour'
        eq(p.click('left'), true) eq(#s.opens, 1, "a click under a page is the page's, not the hint's")
    end,
    page_nav_reaches_online_page = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        for _, w in ipairs({'down', 'left'}) do eq(p.pad(w), true) eq(p.key(w), true) end
        same(s.K.navs, {'down', 'down', 'left', 'left'})
        eq(p.click('left'), true) eq(s.K.clicks, 1)
        p.tick() ok(s.K.ticks >= 1, 'the page ticks while it shows')
    end,
    -- Sliders (Schizo 1 Dec 2026): the left mouse button held drags (coop_keys 512), a held direction repeats: the
    -- keys (coop_nav 4 left, 8 right), the D-pad (coop_held 1 left, 3 right) or the left stick past half.
    held_inputs_reach_the_page = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        local function last(t) return t and t[#t] end
        s.keys, s.nav = 512, 8; p.tick()
        eq(last(s.K.drags), true, 'left mouse held') eq(last(s.K.holds), 'right', 'Right arrow held')
        s.keys, s.nav = 0, 4; p.tick()
        eq(last(s.K.drags), false) eq(last(s.K.holds), 'left', 'Left arrow held')
        s.nav, s.held = 0, 1; p.tick() eq(last(s.K.holds), 'left', 'D-pad Left held')
        s.held = 3; p.tick() eq(last(s.K.holds), 'right', 'D-pad Right held')
        s.held, s.levels = 0, {0, 0, 0, 0, 0.9, 0}; p.tick() eq(last(s.K.holds), 'right', 'left stick right')
        s.levels = {0, 0, 0, 0, -0.9, 0}; p.tick() eq(last(s.K.holds), 'left', 'left stick left')
        s.levels = nil; p.tick() eq(last(s.K.holds), 'nil', 'nothing held')
    end,
    a_hidden_list_keeps_its_index = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        s.W.lv.select(6)
        p.key('back')
        eq(F.count('SetSelectedIndex 5'), 1, 'SB index back')
    end,
    -- Measured in game (869 ms in one frame in): the page's first show takes one part a frame: frame 1 the list,
    -- frame 2 our buttons, frame 3 the hints, from frame WARM on the studio and the hover's look. A page that went down
    -- and up again starts over.
    -- Ruling (game check of 03602efe): the look under the cursor goes on the studio only after the cursor rested
    -- HOVER_WEAR s on one row; rows passed while scrolling wear nothing. The list's rows (keys, pad and mouse read the
    -- same cursor), SB's rows by index, a region page's rows and the salon's tiles alike; select wears at once.
    the_hover_wear_waits_for_the_cursor_to_rest = function()
        EquipPage.HOVER_WEAR = HOVER_WEAR
        local good, why = pcall(function()
            local p, s, L, S, ST = make({FullOutfit = 'x'})
            L.rows = {row('custom:x'), row('custom:y'), row('custom:y2')}
            Fits.PACKS.y2 = suit('Y2')
            s.now = 1; L.at = 3; p.tick()
            local shows = ST.shows
            s.now = 1.05; L.at = 4; p.tick()
            s.now = 1.10; L.at = 5; p.tick()
            s.now = 1.15; L.at = 1; p.tick() -- SB's row 1: by index
            s.now = 1.20; L.at = 2; p.tick()
            eq(ST.shows, shows, 'rows passed 50 ms apart: no studio show')
            s.now = 1.20 + HOVER_WEAR - 0.01; p.tick() eq(ST.shows, shows, 'not yet rested')
            s.now = 1.20 + HOVER_WEAR + 0.001; p.tick() eq(ST.shows, shows + 1, 'rested on SB row 2: one show')
            s.now = 2; L.at = 4; p.tick()
            s.now = 2 + HOVER_WEAR + 0.001; p.tick() eq(ST.shows, shows + 2, 'rested on our row y')
            same(map(ST.showing()), {FullOutfit = 'y'})
            p.tick() eq(ST.shows, shows + 2, 'resting on: no other show')
            -- Select wears at once: the next read shows it with no rest.
            s.now = 3; L.at = 5; p.tick()
            eq(p.pad('select'), true)
            s.now = 3.01; p.tick() same(map(ST.showing()), {FullOutfit = 'y2'}, 'select: shown at the next read')
            -- The salon's tiles: SB's by index, ours by row.
            local a, b = {id = 'hair:h', fit = 'h'}, {id = 'hair:h2', fit = 'h2'}
            S.up = true
            local n = ST.shows
            s.now = 4; S.sel = a; p.tick()
            s.now = 4.05; S.sel = b; p.tick()
            eq(ST.shows, n, 'salon tiles passed: no show')
            s.now = 4.05 + HOVER_WEAR + 0.001; p.tick() eq(ST.shows, n + 1, 'rested on a salon tile')
            eq(map(ST.showing()).Hair, 'h2')
        end)
        EquipPage.HOVER_WEAR = 0
        if not good then error(why, 0) end
    end,
    -- Measured in game ('hover 13.0' on top of a list open's reads; region 11 and studio 5 as the Custom list's
    -- rows went by): the rested row's studio wear waits for a pass with room, EquipPage.ROOM_WAIT reads at most.
    the_rested_row_wear_waits_for_a_pass_with_room = function()
        local p, s, L, _, ST, _, R = make({FullOutfit = 'x'})
        L.on('custom:y')
        s.room = false
        local shows = ST.shows
        s.now = 1; p.tick()
        eq(ST.shows, shows, 'a busy pass: no studio wear')
        eq(count(s.logs, "equip: the rested row's studio wear waits for a pass with room"), 1)
        s.room = nil; s.now = 1.01; p.tick()
        eq(ST.shows, shows + 1, 'a pass with room: worn') same(map(ST.showing()), {FullOutfit = 'y'})
        -- Busy for good: worn after EquipPage.ROOM_WAIT reads all the same.
        L.on('custom:x'); s.room = false
        for i = 1, EquipPage.ROOM_WAIT do s.now = 2 + i / 100; p.tick() end
        eq(ST.shows, shows + 1, 'waits EquipPage.ROOM_WAIT reads')
        s.now = 3; p.tick()
        eq(ST.shows, shows + 2, 'then worn')
        -- The Custom list's rows wait the same way.
        L.sort = 0; L.sb(); s.room = nil; p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        local n = ST.shows
        R.sel = R.rows[2]; s.room = false; s.now = 4; p.tick()
        eq(ST.shows, n, 'a busy pass on the Custom list: no wear')
        s.room = nil; s.now = 4.01; p.tick()
        eq(ST.shows, n + 1, 'a pass with room: worn')
    end,
    -- Measured in game ('sort 9.0, region 5.0' in the 21 ms pass that opened the Custom sort; the 'region' lap was
    -- the rest of SB's list's read after the open): a sort step that opened a page reads no more of SB's list in that
    -- pass (no rules, hover or wear); the next pass reads the page.
    a_sort_step_that_opens_a_page_ends_its_pass_list_read = function()
        local p, s, L, _, _, _, R = make({FullOutfit = 'x'})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick()
        local wa, before = 0, R.ticks
        local worn_alias = L.worn_alias
        function L.worn_alias() wa = wa + 1; return worn_alias() end
        L.sort = 0; p.tick()
        eq(p.sort(), 'custom', 'this pass opened it')
        eq(wa, 0, "no SB list read after the open: no rules")
        eq(R.ticks, before, 'nor the page')
        p.tick()
        eq(R.ticks, before + 1, 'the page read at the next pass')
        eq(count(s.logs, "equip: a sort step that opened a page ends its pass's list read there"), 1)
    end,
    -- A rested row's pack assets load one a frame (studio.warm) before the wear, so
    -- the wear's frame loads nothing; a row left while warming stops its loads; select wears at once.
    a_rested_row_wears_once_its_assets_are_in = function()
        EquipPage.HOVER_WEAR, EquipPage.TICK = HOVER_WEAR, 0.1
        local good, why = pcall(function()
            local p, s, L, _, ST = make({FullOutfit = 'x'})
            local loads, mem = {}, {}
            local need = {y = 2, y2 = 2} -- Two assets each to load.
            function ST.warm(fit)
                if mem[fit] then return true end
                loads[#loads + 1] = fit
                need[fit] = need[fit] - 1
                if need[fit] == 0 then mem[fit] = true end
                return false
            end
            function ST.warmed(fit) return mem[fit] == true end
            L.rows = {row('custom:x'), row('custom:y'), row('custom:y2')}
            Fits.PACKS.y2 = suit('Y2')
            s.now = 1; L.at = 4; p.tick()
            local shows = ST.shows
            s.now = 1.01; p.tick() s.now = 1.02; p.tick()
            eq(#loads, 0, 'resting: nothing loads before the rest ends')
            s.now = 1 + HOVER_WEAR + 0.001; p.tick() eq(ST.shows, shows, 'rested: its assets first')
            s.now = 1.13; p.tick() eq(#loads, 1, 'one load a frame')
            eq(ST.shows, shows, 'no wear in a load frame')
            s.now = 1.14; p.tick() s.now = 1.15; p.tick()
            eq(#loads, 2) eq(ST.shows, shows, 'all in: the next frame reads')
            s.now = 1.16; p.tick() eq(ST.shows, shows + 1, 'worn with nothing to load')
            same(map(ST.showing()), {FullOutfit = 'y'})
            -- A row left while it warms: its loads stop.
            s.now = 2; L.at = 5; p.tick()
            s.now = 2 + HOVER_WEAR + 0.001; p.tick()
            s.now = 2.13; p.tick() eq(#loads, 3)
            s.now = 2.23; L.at = 3; p.tick() -- The next read: another row.
            s.now = 2.24; p.tick() s.now = 2.25; p.tick()
            eq(#loads, 3, 'left: no more loads for y2')
            -- Measured in game (a click wear of a row never rested on loaded 142 ms in its frame): Select on a row
            -- whose assets are not in asks them first; worn at the frame after the one that found them in, then
            -- shown at the next read.
            s.now = 3; L.at = 5; p.tick()
            local wears = #s.wears
            eq(p.pad('select'), true)
            eq(#s.wears, wears, 'its assets not in: no wear in the press')
            s.now = 3.01; p.tick() eq(#loads, 4, "the warm's last load in a frame of its own") eq(#s.wears, wears)
            s.now = 3.02; p.tick() eq(#s.wears, wears, 'all in: the wear waits for the next frame')
            s.now = 3.03; p.tick() eq(#s.wears, wears + 1, 'worn') same(map(s.wears[#s.wears]), {FullOutfit = 'y2'})
            eq(#loads, 4, 'the wear loads nothing')
            s.now = 3.11; p.tick() same(map(ST.showing()), {FullOutfit = 'y2'}, 'select: shown at the next read')
            -- Its assets in: Select wears at once.
            eq(p.pad('select'), true) eq(#s.wears, wears + 1, 'the worn row: taken off at once') eq(s.offs, 1)
            eq(p.pad('select'), true) eq(#s.wears, wears + 2, 'worn at once') eq(count(s.logs, 'equip: a Select or a '
                .. 'click on a row whose assets are not in memory asks them first, worn at a later pass'), 1)
        end)
        EquipPage.HOVER_WEAR, EquipPage.TICK = 0, 0
        if not good then error(why, 0) end
    end,
    a_region_row_wears_after_the_rest = function()
        EquipPage.HOVER_WEAR = HOVER_WEAR
        local good, why = pcall(function()
            local p, s, _, _, ST, _, R = on_button({FullOutfit = 'x'}, 'head')
            s.now = 1; eq(p.pad('select'), true)
            local n = ST.shows
            R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}; s.now = 1.1; p.tick()
            R.sel = {id = 'Hair:h', slot = 'Hair', fit = 'h'}; s.now = 1.15; p.tick()
            eq(ST.shows, n, 'region rows passed: no show')
            s.now = 1.15 + HOVER_WEAR + 0.001; p.tick() eq(ST.shows, n + 1, 'rested')
            same(map(ST.showing()), {FullOutfit = 'x', Hair = 'h'})
        end)
        EquipPage.HOVER_WEAR = 0
        if not good then error(why, 0) end
    end,
    -- A build of our buttons (closet/equip/buttons.lua building) steps each frame, not only at the list's reads.
    a_running_button_build_ticks_each_frame = function()
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local p, s, _, _, _, B = make({FullOutfit = 'x'})
            s.now = 1; p.tick() eq(B.ticks, 1, 'the read')
            s.now = 1.01; p.tick() eq(B.ticks, 1, 'no build: no tick between reads')
            B.building = function() return true end
            s.now = 1.02; p.tick() s.now = 1.03; p.tick()
            eq(B.ticks, 3, 'a build: one tick a frame')
            s.now = 1.2; p.tick() eq(B.ticks, 4, 'a read frame: one tick, not two')
            -- Our rows' and salon tiles' fills: one chunk a frame between the reads (the read's tick steps it itself).
            local L, S = s.L, s.S
            local ls, ss = 0, 0
            L.filling = function() return true end; L.fill_step = function() ls = ls + 1 end
            S.filling = function() return true end; S.fill_step = function() ss = ss + 1 end
            s.now = 1.21; p.tick() s.now = 1.22; p.tick()
            eq(ls, 2, 'list: a chunk a frame') eq(ss, 2, 'salon: a chunk a frame')
            s.now = 1.4; p.tick() eq(ls, 2, 'a read frame: the tick steps it')
        end)
        EquipPage.TICK = 0
        if not good then error(why, 0) end
    end,
    -- (per-frame garbage): the hint line of a frame like the last is the same tables, not new ones.
    the_same_hint_line_is_not_built_again = function()
        local p, s, L = make({FullOutfit = 'x'}, nil, {cam = fake_cam()})
        L.kind = nil
        s.W.inven.vis = 1
        local function camera()
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'camera' then return h end end
        end
        p.tick()
        local line, first = s.hint_line, camera()
        ok(first ~= nil, 'a camera hint shown')
        local function save()
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'save_preset' then return h end end
        end
        local saved = save()
        ok(saved ~= nil, 'a save preset hint shown')
        p.tick()
        eq(s.hint_line, line, 'the same line table') eq(camera(), first, 'the same camera hint')
        eq(save(), saved, ': the same save preset hint')
        s.pad_dev = true; p.tick()
        ok(camera() ~= first, 'another device: its own hints')
        ok(save() ~= saved, 'another device: its own save preset hint')
    end,
    a_first_show_takes_one_part_a_frame = function()
        EquipPage.WARM = WARM
        local good, why = pcall(function()
            local p, s, L, _, ST, B = make({FullOutfit = 'x'})
            L.on('custom:y')
            local function at() return {L.ticks, B.ticks, s.hint_line ~= nil, ST.ticks, ST.shows} end
            p.tick()
            -- Our buttons' first step (their rows) in frame 1, before SB fills its Comrades tiles.
            same(at(), {1, 1, false, 0, 0}, 'frame 1: the list and our buttons')
            p.tick()
            same(at(), {2, 2, false, 0, 0}, 'frame 2: our buttons go on')
            p.tick()
            same(at(), {3, 3, true, 0, 0}, 'frame 3: the hints')
            p.tick()
            eq(ST.ticks, 1, 'frame 4: the studio') eq(ST.shows, 1, 'and the look under the cursor')
            s.page = 2; p.tick() -- another tab: the page goes down
            s.page = 1
            local b = B.ticks
            p.tick()
            eq(B.ticks, b + 1, 'up again: frame 1 again, our buttons from the first read')
        end)
        EquipPage.WARM = 0
        ok(good, why)
    end,
    -- A look the studio refuses is asked again once an EquipPage.RETRY s, not at each pass; one line.
    a_refused_look_waits_before_it_is_asked_again = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        function ST.show(c) ST.shows = ST.shows + 1; return false, 'busy' end
        L.on('custom:y')
        p.tick()
        local n = ST.shows
        ok(n >= 1, 'asked once')
        p.tick() p.tick()
        eq(ST.shows, n, 'not asked again before RETRY s')
        s.now = s.now + EquipPage.RETRY
        p.tick()
        eq(ST.shows, n + 1, 'asked again after RETRY s')
        eq(count(s.logs, 'equip: the studio did not show the look (busy): asked again every 1 s'), 1, 'one line')
    end,
    a_shown_page_skips_the_hover_rules = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('custom:y'); p.tick()
        p.key('right')
        local n = ST.shows
        L.sb(); p.tick(); p.tick()
        eq(ST.shows, n, 'no show from the hover rules')
        L.alias = 'BS_Raven'; p.tick()
        eq(#s.wears, 0, 'no SB-equip rule either')
    end,
    -- Game check of 30fbada4: back from the name page and No on the Delete question put the cursor on Load. The
    -- row that opened them is under the cursor again.: Delete's and Overwrite's questions open on No.
    back_lands_on_the_row_that_opened_the_page = function()
        local p, s, _, _, _, _, R = on_button({}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        p.key('select')
        same(opened(s), {'open_preset', 1})
        s.K.at = 'rename'; p.key('select')
        same(opened(s), {'open_name', 1})
        p.key('back')
        same(opened(s), {'open_preset', 1}) eq(s.K.at, 'rename', 'back from the name page: on Rename')
        eq(count(s.logs, 'equip: the cursor on rename (back on the row that opened the page)'), 1)
        s.K.at = 'delete'; p.key('select')
        same(opened(s), {'open_confirm', {delete = 1}}) eq(s.K.at, 'no', 'the Delete question opens on No')
        eq(count(s.logs, 'equip: the cursor on no (a Yes/No question opens on No)'), 1)
        p.key('select')
        eq(s.deletes, nil, 'No keeps the preset') same(opened(s), {'open_preset', 1})
        eq(s.K.at, 'delete', 'No: on Delete')
        s.K.at = 'overwrite'; p.key('select')
        same(opened(s), {'open_confirm', {overwrite = 1}}) eq(s.K.at, 'no', 'the Overwrite question opens on No')
        p.key('back')
        same(opened(s), {'open_preset', 1}) eq(s.K.at, 'overwrite', 'back: on Overwrite')
    end,
    back_pops_one_level = function()
        local p, s, _, _, _, _, R = on_button({}, 'presets')
        p.pad('select')
        R.sel = R.rows[2]
        p.key('select')
        s.K.at = 'rename'; p.key('select')
        same(opened(s), {'open_name', 1}) eq(s.W.inven.vis, HIDDEN)
        s.K.at = nil
        eq(p.key('back'), true)
        same(opened(s), {'open_preset', 1}, 'the preset page again') eq(p.showing(), true)
        eq(s.W.inven.vis, HIDDEN, 'SB list stays Hidden') eq(held(s), 1)
        eq(p.pad('back'), true) eq(R.up, true, 'the Presets list again')
        eq(p.pad('back'), true) eq(p.showing(), false) eq(s.W.inven.vis, 1, "SB's grid")
    end,
    -- The page's preview look goes with the page: the next tick shows the hover look (the worn one on an action row).
    closing_shows_the_hover_look_again = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.on('reset'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'the worn look on the row')
        L.on('custom:y'); p.tick()
        p.key('right')
        same(map(ST.showing()), {FullOutfit = 'y'}, 'the edited outfit at once')
        s.K.at = 'rgb:primary:r'; p.pad('right')
        p.pad('back'); L.on('reset'); p.tick()
        same(map(ST.showing()), {FullOutfit = 'x'}, 'the worn look again')
    end,
    -- An SB suit row in SB's own sort: the Global colours alone, by the D-pad, the Right arrow and the Colour & options
    -- hint's click (only Stock loses them).
    an_sb_row_opens_the_global_colours = function()
        local p, s, L, _, ST = make({FullOutfit = 'x'})
        L.sb(); p.tick()
        local n = ST.shows
        s.held = 0; p.tick(); s.held = 3; p.tick()
        eq(opened(s)[1], 'open_outfit') eq(opened(s)[2], nil, 'no outfit: Global colours only') eq(opened(s)[3], nil)
        eq(ST.shows, n, "the studio keeps SB's preview") eq(held(s), 1)
        p.pad('back')
        eq(p.key('right'), true) eq(#s.opens, 2) eq(opened(s)[2], nil)
        p.key('back')
        L.sb(); p.tick()
        s.hint_hover = 'colour'
        eq(p.click('left'), true) eq(#s.opens, 3, 'the hint on an SB row') eq(opened(s)[2], nil)
    end,
    -- Schizo 30 Nov 2026: colours on base-game suits. In every sort, Stock too, a base-game suit row (SB's own, our
    -- stock row) shows the Colour & options hint; the D-pad Right, the Right arrow and a click on the hint open the
    -- Global colours alone (fit nil). Lily's stock rows too, her page marked 'lily'. A stock hair tile keeps no page.
    a_base_game_suit_row_opens_global_colours = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        local function hint() for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then return true end end end
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock')
        for _, at in ipairs({'sb', 'stock:y'}) do
            if at == 'sb' then L.sb() else L.on(at) end
            p.tick()
            ok(hint(), at .. ': the Colour hint')
            local n = #s.opens
            s.held = 0; p.tick(); s.held = 3; p.tick()
            eq(#s.opens, n + 1, at .. ': D-pad Right') eq(opened(s)[2], nil, 'Global colours alone')
            p.pad('back'); s.now = s.now + EquipPage.DROP; p.tick()
            p.key('right') eq(#s.opens, n + 2, at .. ': Right arrow') eq(opened(s)[2], nil)
            p.key('back'); s.now = s.now + EquipPage.DROP; p.tick()
            s.hint_hover = 'colour'; p.click('left'); s.hint_hover = nil
            eq(#s.opens, n + 3, at .. ': a click on the hint') eq(opened(s)[2], nil)
            p.click('right'); s.now = s.now + EquipPage.DROP; p.tick()
        end
        L.kind = 'lily'; L.sb(); p.tick()
        ok(hint(), "Lily's stock row: the hint")
        p.key('right') eq(opened(s)[2], nil) eq(opened(s)[4], 'lily', "Lily's Global colours")
        p.key('back'); s.now = s.now + EquipPage.DROP; p.tick()
        L.kind = 'suit'
        L.on('custom:x'); p.tick()
        ok(hint(), 'a custom outfit row keeps the hint')
        eq(p.key('right'), true) eq(opened(s)[1], 'open_outfit') eq(opened(s)[2], 'x')
        p.key('back')
        -- The Hair Salon: a stock tile has the hint and its page too (its parts, Schizo 1 Dec 2026), a pack tile both.
        local n = #s.opens
        L.kind = nil; S.up = true; S.sel = row('stock:h2'); p.tick()
        ok(hint(), 'a stock hair tile: the hint')
        p.click('right') eq(#s.opens, n + 1, 'a stock hair tile: its page') eq(opened(s)[2], 'h2')
        p.key('back')
        S.sel = row('pack:h'); p.tick()
        ok(hint(), 'a pack hair tile keeps the hint')
    end,
    -- The action rows (Make thumbnails, Clear thumbnails, Reset Stellar Closet) are no suit: no Colour hint, and the
    -- D-pad Right and the Right arrow open no page (EVE's list and Lily's).
    action_rows_open_no_global_colours = function()
        local p, s, L = make({FullOutfit = 'x'})
        local function hint() for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then return true end end end
        for _, kind in ipairs({'suit', 'lily'}) do
            L.kind = kind
            for _, at in ipairs({'make_thumbs', 'clear_thumbs', 'reset'}) do
                L.on(at); p.tick()
                ok(not hint(), kind .. ' ' .. at .. ': no Colour hint')
                local n = #s.opens
                s.held = 0; p.tick(); s.held = 3; p.tick()
                p.key('right')
                eq(#s.opens, n, kind .. ' ' .. at .. ': no page')
            end
        end
    end,
    -- An online page that turned itself off (an engine error): the stack closes, SB's list back, hold 0.
    an_off_page_closes_its_stack = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        s.K.off = true
        p.pad('down')
        eq(p.showing(), false) eq(s.W.inven.vis, 4) eq(held(s), 3, 'hold(0) asked: pick on our row')
        eq(count(s.logs, 'equip: the closet page turned off: its pages closed'), 1)
        eq(p.key('right'), false, 'an off page opens nothing') eq(s.W.inven.vis, 4)
        s.K.off = false
        p.key('right') eq(p.showing(), true)
        s.K.off = true; p.tick()
        eq(p.showing(), false, 'by the tick too')
        s.K.off = false
        p.key('right'); s.K.off = true; p.click('left')
        eq(p.showing(), false, 'by a click too')
    end,
    a_raise_while_hiding_puts_back = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        s.W.main.SetVisibility = function() error('freed') end
        eq(p.key('right'), false)
        eq(s.W.inven.vis, 4, 'SB list back') eq(p.showing(), false) ok(held(s) ~= 1, 'no hold')
    end,
    stop_takes_the_canvas_out = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        p.stop()
        eq(s.K.removes, 1, 'the canvas out of the master') eq(s.K.forgets, 1) eq(s.W.inven.vis, 4)
    end,
    -- The real online page over the real page model, flat (no list): the Yes/No page opens on No, select there
    -- reaches the act as back.
    a_real_online_page_runs_no_as_back = function()
        local find, construct = StaticFindObject, StaticConstructObject
        StaticFindObject = function(path) if path:find('^/Script/UMG%.') then return any(path) end return find(path) end
        StaticConstructObject = function() return any('widget') end
        local good, why = pcall(function()
            local p, s, L = make({}, true)
            L.on('clear_thumbs'); p.tick()
            eq(p.pad('select'), true) eq(p.showing(), true) eq(s.W.inven.vis, HIDDEN)
            p.pad('select')
            eq(p.showing(), false, 'No: back') same(s.thumbs, {}, 'no call') eq(s.W.inven.vis, 4)
        end)
        StaticFindObject, StaticConstructObject = find, construct
        if not good then error(why, 0) end
    end,
    -- UE4SS's binds poll the keys held and miss a press shorter than their poll: while a page shows, the native part's
    -- count of Up and Down arrow presses walks the rows, one row a press, and the binds' up and down are dropped. The
    -- presses made on SB's list before the page opened are dropped. Without the count the binds walk the rows.
    every_arrow_press_moves_one_row = function()
        local p, s, L = make({})
        s.counting = true
        L.on('custom:x'); p.tick()
        s.down = 2000 -- A backlog made on SB's list.
        p.key('right') eq(p.showing(), true) eq(s.drops, 1, 'dropped at the open')
        p.tick() eq(#s.K.navs, 0, 'the presses before the page dropped')
        s.down, s.up = 20, 1
        p.tick() p.tick()
        eq(count(s.K.navs, 'down'), 20, 'every press') eq(count(s.K.navs, 'up'), 1)
        p.key('down') p.key('up') eq(#s.K.navs, 21, 'the binds dropped while counted')
        p.pad('down') eq(#s.K.navs, 22, 'the pad still walks')
        s.counting = false
        p.tick()
        p.key('down') eq(s.K.navs[#s.K.navs], 'down', 'no count: the binds walk') eq(#s.K.navs, 23)
        s.down = 3
        p.key('back') p.tick() eq(#s.K.navs, 23, 'no page: no walk')
    end,
    -- A pack outfit with toggles and colours (no variant): its sections come after the Global colour rows, 4 while
    -- every role is off. They show in the real online page's first window: 4 Down presses put the cursor on the
    -- section's on/off row.
    a_pack_with_toggles_and_colours_reaches_its_sections = function()
        local find, construct = StaticFindObject, StaticConstructObject
        StaticFindObject = function(path) if path:find('^/Script/UMG%.') then return any(path) end return find(path) end
        StaticConstructObject = function() return any('widget') end
        local t = suit('T')
        t.Controls = {MaterialToggles = {{MaterialIndex = 2, DisplayName = 'Jacket', Value = true}},
            VectorControls = {{MaterialIndex = 2, DisplayName = 'Tint'}}, TextureOptions = {}, ScalarControls = {},
            ShapeKeys = {}}
        Fits.PACKS.t = t
        local sets = {}
        local options = {off = function() end, variant = function() return 1 end, get = function() return true end,
            choice = function() return 'pack' end,
            set = function(_, _, key, v) sets[#sets + 1] = key .. '=' .. tostring(v); return true end}
        local good, why = pcall(function()
            local p, s, L = make({}, true, {options = options})
            s.counting = true
            L.on('custom:t'); p.tick()
            p.key('right') eq(p.showing(), true)
            local cats = s.pm.categories({})
            eq(cats[1].id, 'global') eq(cats[2].id, 'outfit') eq(#cats[2].sections[1].rows, 0, 'one variant: no row')
            eq(cats[3].id, 'section:Other') eq(cats[3].sections[1].rows[1].id, 'section:Other')
            eq(cats[3].sections[1].rows[2].id, 'toggle:2') eq(cats[#cats].id, 'reset_fit')
            local Page = require('ui.kit.online_page')
            local lines = Page.lines(Page.flat(cats, T.en)[1])
            local at
            for i, l in ipairs(lines) do if l.row and l.row.id == 'section:Other' then at = i end end
            ok(at and at <= #Page.place(lines, 0, EquipPage.AT), 'in the first window')
            s.down = 4
            p.tick()
            p.key('right')
            same(sets, {'toggle:2=false'}, 'the on/off row of the section turned its piece off')
        end)
        Fits.PACKS.t = nil
        StaticFindObject, StaticConstructObject = find, construct
        if not good then error(why, 0) end
    end,
    -- The Colour and options page changes no row of ours: its close keeps SB's list as it was (no refill, the list's
    -- index back). A refill there (RemoveItem and AddItem right after SB's list showed again) left an unnamed row
    -- and another order in game. Another page (Reset's Yes/No) still refills, the selection back on its row.
    closing_the_colour_page_keeps_our_rows = function()
        F.reset()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right') eq(p.showing(), true)
        p.key('back') eq(p.showing(), false)
        p.tick()
        eq(L.refreshes, 0, 'no refill') same(s.selects, {}, 'no reselect')
        eq(F.count('SetSelectedIndex 5'), 1, 'the index back')
        s.hint_hover = 'colour'
        p.click('left') eq(p.showing(), true) eq(opened(s)[2], 'x', 'the hint on the highlighted suit')
        p.pad('back') p.tick()
        eq(L.refreshes, 0, 'the hint: no refill')
        L.on('reset'); p.tick()
        p.key('select') eq(p.showing(), true)
        p.key('back') p.tick()
        eq(L.refreshes, 1, "Reset's page refills") eq(s.selects[#s.selects], 'reset')
    end,
    -- SB's hint bar (WB_Common_Indicator_C) keeps the list's hints (Favorite, Equip, View Stats, Back): Hidden while a
    -- closet page shows, its own visibility back after; a bar not shown is left alone. Found by one FindAllOf walk,
    -- kept while it lives.
    sbs_hint_bar_hides_under_a_page = function()
        local walks = 0
        local bar, off = F.widget('WB_Common_Indicator_C', 4), F.widget('WB_Common_Indicator_C', 1)
        FindAllOf = function(cls)
            if cls ~= 'WB_Common_Indicator_C' then return nil end
            walks = walks + 1
            return {bar, off}
        end
        local good, why = pcall(function()
            local p, s, L = make({})
            L.on('custom:x'); p.tick()
            p.key('right') eq(bar.vis, HIDDEN, 'hidden under the page') eq(off.vis, 1, 'a bar not shown left alone')
            p.key('back') eq(bar.vis, 4, 'its own visibility back')
            p.key('right') eq(bar.vis, HIDDEN) eq(walks, 1, 'kept while it lives')
            p.forget() eq(bar.vis, 4, 'forget puts it back')
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- SB reads its hint bar by name from the pause menu (the master's WB_Common_Indicator): the page does the same,
    -- with no walk; the walk stays only for a menu without that property.
    sbs_hint_bar_is_read_by_name = function()
        local walks = 0
        local bar = F.widget('WB_Common_Indicator_C', 4)
        FindAllOf = function(cls) if cls == 'WB_Common_Indicator_C' then walks = walks + 1; return {bar} end end
        local good, why = pcall(function()
            local p, s, L = make({})
            s.master.WB_Common_Indicator = bar
            L.on('custom:x'); p.tick()
            p.key('right') eq(bar.vis, HIDDEN, 'hidden under the page')
            p.key('back') eq(bar.vis, 4, 'its own visibility back')
            eq(walks, 0, 'no walk')
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- Game check of 635127f9: in the camera mode the keyboard line took three rows with SB's bar. The camera
    -- mode holds every SB action (hold 1), so SB's bar (Favorite, Equip, View Stats, Back) is Hidden while it is on
    -- and our line takes its row; its own visibility back on leaving, at once on SB's grid, its list and the Custom
    -- list, after the page closes on a region page (the page hides it there); forget puts it back.
    camera_mode_hides_sbs_hint_bar = function()
        local bar, off = F.widget('WB_Common_Indicator_C', 4), F.widget('WB_Common_Indicator_C', 1)
        FindAllOf = function(cls) if cls == 'WB_Common_Indicator_C' then return {bar, off} end end
        local good, why = pcall(function()
            local c = fake_cam()
            local p, s, L = make({}, nil, {cam = c})
            L.on('custom:x'); p.tick()
            eq(bar.vis, 4, 'shown out of the camera mode')
            p.key('cam_mode'); p.tick() eq(bar.vis, HIDDEN, 'hidden in the camera mode') eq(off.vis, 1, 'one not shown left alone')
            bar.vis = 4; p.tick() eq(bar.vis, HIDDEN, 'SB showed it again: hidden again')
            p.key('cam_mode'); p.tick() eq(bar.vis, 4, 'its own visibility back on leaving')
            p.key('cam_mode'); p.tick() eq(bar.vis, HIDDEN)
            p.forget() eq(bar.vis, 4, 'forget puts it back')
            -- A region page: the camera mode left there, the bar stays Hidden under the page until it closes.
            local q, t = on_button({}, 'head', {cam = fake_cam()})
            q.tick(); q.key('cam_mode'); q.tick() eq(bar.vis, HIDDEN)
            q.pad('select'); q.tick() q.key('cam_mode'); q.tick() eq(bar.vis, HIDDEN, 'under the region page')
            q.pad('back'); q.tick() eq(bar.vis, 4, 'the page closed: back')
            ok(t ~= nil)
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- On the real online page: Right on a role that is off turns it on; its R, G and B rows come under it and the
    -- cursor stays on the role row (the next Down lands on its R slider).
    a_role_turned_on_keeps_the_cursor = function()
        local find, construct = StaticFindObject, StaticConstructObject
        StaticFindObject = function(path) if path:find('^/Script/UMG%.') then return any(path) end return find(path) end
        StaticConstructObject = function() return any('widget') end
        local on, calls = {}, {}
        local colour = {off = function() end, get = function(r) return on[r] == true, {R = 0, G = 0, B = 0} end,
            turn = function(r, v) on[r] = v; calls[#calls + 1] = 'turn ' .. r .. ' ' .. tostring(v); return true end,
            step = function(r, c, d) calls[#calls + 1] = 'step ' .. r .. ' ' .. c .. ' ' .. d; return true end}
        local good, why = pcall(function()
            local p, s, L = make({}, true, {colour = colour})
            s.counting = true
            L.on('custom:x'); p.tick()
            p.key('right') eq(p.showing(), true)
            p.key('right') -- The cursor's row: role:primary.
            s.down = 1
            p.tick()
            p.key('right')
            same(calls, {'turn primary true', 'step primary r 1'}, 'the cursor stayed on the role row')
        end)
        StaticFindObject, StaticConstructObject = find, construct
        if not good then error(why, 0) end
    end,
    -- One Esc, one B or one right click pops one level: the press that closes the last page leaves the hold at all
    -- (1) for EquipPage.DROP s, so SB's Cancel of that same press (read before or after ours in the frame) never
    -- leaves SB's list. Then the hold follows the cursor again (pick on our row).
    one_back_closes_only_the_page = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, L = make({})
            L.on('custom:x'); p.tick()
            p.key('right') eq(held(s), 1, how)
            if how == 'pad' then p.pad('back') elseif how == 'key' then p.key('back') else p.click('right') end
            eq(p.showing(), false, how) eq(held(s), 1, how .. ': the Cancel of the same press held from SB')
            s.now = s.now + EquipPage.DROP / 2; p.tick() eq(held(s), 1, how .. ': still held')
            s.now = s.now + EquipPage.DROP; p.tick() eq(held(s), 3, how .. ': pick on our row')
        end
    end,
    -- The hint bars are walked again when one of them died or the pause menu is another one.
    the_hint_bars_are_found_again = function()
        local walks = 0
        local a, b = F.widget('WB_Common_Indicator_C', 4), F.widget('WB_Common_Indicator_C', 4)
        local found = {a, b}
        FindAllOf = function(cls)
            if cls ~= 'WB_Common_Indicator_C' then return nil end
            walks = walks + 1
            return found
        end
        local good, why = pcall(function()
            local p, s, L = make({})
            L.on('custom:x'); p.tick()
            p.key('right') p.key('back') eq(walks, 1)
            F.free(b)
            local c = F.widget('WB_Common_Indicator_C', 4)
            found = {a, c}
            s.now = s.now + 1
            p.key('right') eq(walks, 2, 'one bar died: walked again') eq(c.vis, HIDDEN) eq(a.vis, HIDDEN)
            p.key('back')
            p.key('right') p.key('back') eq(walks, 2, 'all live: no walk')
            s.W.master.GetFullName = function() return 'Class WB_GameMenu_Master_new' end
            p.key('right') eq(walks, 3, 'another pause menu: walked again')
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    page_new_gets_its_inputs = function()
        local p, s, L = make({})
        L.on('custom:x'); p.tick()
        p.key('right')
        local o = s.K.opts
        eq(type(o.guide_words), 'function') eq(type(o.ctx), 'function') eq(type(o.act), 'function')
        eq(type(o.words), 'function') eq(o.model, s.pm) eq(o.at.list, nil) eq(o.at.detail, nil)
        ok(o.at.rows.x and o.at.rows.bottom, 'rows in the list box') eq(o.mouse_wheel, nil)
        eq(s.K.builds, 1)
    end,
    -- Studio camera (closet/equip/camera.lua): B, Esc, C, L3 or a click on Leave leave the camera mode only, on SB's
    -- list and on its top screen. Game check of 7ad8692d: B in the mode on SB's top screen closed the pause menu (the
    -- hold went to 0 at once, so SB's Cancel of that press passed). The hold stays 1 for DROP s after the press, then 0;
    -- the camera is neither reset nor stopped (its pose and lights stay).
    back_in_camera_mode_stays_on_the_list = function()
        for _, where in ipairs({'list', 'top'}) do
            for _, how in ipairs({'pad', 'key', 'c', 'l3', 'click'}) do
                local at = where .. ' ' .. how
                local c = fake_cam()
                local p, s, L = make({}, nil, {cam = c})
                if where == 'list' then L.sb() else L.kind = nil; s.W.inven.vis = 1 end
                p.tick()
                eq(p.key('cam_mode'), true, at) eq(c.on, true) eq(held(s), 1, 'camera: every SB action held')
                same(s.tells, {}, 'no notice: the keys show in the hint line')
                p.tick()
                local r
                if how == 'pad' then r = p.pad('back')
                elseif how == 'key' then r = p.key('back')
                elseif how == 'c' then r = p.key('cam_mode')
                elseif how == 'l3' then c.on = false; p.tick(); r = true -- The camera's own L3 toggle in its tick.
                else s.hint_hover = 'leave'; r = p.click('left'); s.hint_hover = nil end
                eq(r, true, at) eq(c.on, false, at) eq(p.showing(), false, at .. ': no page')
                eq(held(s), 1, at .. ": hold 1 after the press: SB's Cancel of it stays held")
                s.now = s.now + EquipPage.DROP / 2; p.tick() eq(held(s), 1, at .. ': still within DROP s')
                s.now = s.now + EquipPage.DROP; p.tick() eq(held(s), 0, at .. ': then hold 0')
                eq(c.resets, 0, at .. ': the pose kept') eq(c.stops, 0, at .. ': the lights kept')
                eq(c.ticks > 0, true, at .. ': the camera ticks')
                eq(count(s.logs, "equip: the camera mode left by a press: hold 1 for " .. EquipPage.DROP ..
                    " s, so SB's Cancel of that press stays held"), 1, at .. ': one line')
            end
        end
        -- The Hair Salon coming up turns the mode off.
        local c = fake_cam()
        local p, s, L, S = make({}, nil, {cam = c})
        L.sb(); p.tick()
        p.key('cam_mode')
        S.up = true; p.tick()
        eq(c.on, false) eq(held(s), 0)
        -- The page forgetting stops the camera.
        p.forget() ok(c.stops >= 1, 'forget stops the camera')
    end,
    -- Schizo 1 Dec 2026: on SB's top Equipment screen a left drag pans and the wheel zooms (the camera's top); on SB's
    -- list they stay SB's (a click, its scroll).
    the_camera_knows_the_top_screen = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        eq(c.top, true, "SB's grid: the top screen")
        L.sb(); s.W.inven.vis = 4; p.tick()
        eq(c.top, false, "SB's list")
    end,
    -- Schizo 1 Dec 2026: on the top Equipment screen only, Save preset saves EVE's whole look as a new preset
    -- (presets.save, as Save current look) by N, the pad's Back (View: pad_bits 8, a press edge) or a click on its
    -- hint; the hint then reads '<preset> saved' for SAVED s. Not on SB's list, a closet page, the salon or in
    -- camera mode.
    save_preset_on_the_top_screen = function()
        local c = fake_cam()
        local p, s, L, S = make({}, nil, {cam = c})
        local h = T.en.closet.equip.hints
        local function hint()
            for _, x in ipairs(s.hint_line or {}) do if x.id == 'save_preset' then return x end end
        end
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        same(hint(), {h.save_preset, 'None', key = 'N', id = 'save_preset'}, "the keyboard hint: SB's N icon")
        eq(p.key('preset_save'), true) same(s.saves, {'nil'}, 'N: a new preset, no name')
        local lists = s.lists or 0
        s.now = s.now + 0.2; p.tick()
        eq(hint()[1], h.preset_saved:format('Preset 1'), 'the confirmation')
        -- Game check of 35f4859c: presets.list() asks dress.installed of every preset's fits, a synchronous load of each
        -- mesh not read yet (760 ms on the first save). A new preset has no name: the hint never lists the presets.
        eq(s.lists or 0, lists, 'the confirmation lists no preset')
        eq(hint().base, h.save_preset, ': in the place of Save preset, never on a row more')
        s.now = s.now + EquipPage.SAVED + 0.1; p.tick()
        eq(hint()[1], h.save_preset, 'back after SAVED s') eq(hint().base, nil)
        s.pad_dev = true; s.now = s.now + 0.2; p.tick()
        same(hint(), {h.save_preset, 'UI_SpecialLeft', id = 'save_preset'}, 'the pad hint: the View glyph')
        s.bits = 8; s.now = s.now + 0.2; p.tick()
        eq(#s.saves, 2, "the pad's Back") s.now = s.now + 0.2; p.tick()
        eq(#s.saves, 2, 'held: one save') s.bits = 0; s.now = s.now + 0.2; p.tick()
        s.hint_hover = 'save_preset'
        eq(p.click('left'), true) eq(#s.saves, 3, 'a click on the hint')
        s.hint_hover = nil
        -- Not on SB's list, nor in camera mode, nor in the salon.
        L.sb(); s.W.inven.vis = 4; s.now = s.now + 0.2; p.tick()
        eq(hint(), nil, "no hint on SB's list") eq(p.key('preset_save'), false)
        s.bits = 8; s.now = s.now + 0.2; p.tick() s.bits = 0
        L.kind = nil; s.W.inven.vis = 1; s.now = s.now + 0.2; p.tick()
        S.up = true; s.now = s.now + 0.2; p.tick()
        eq(hint(), nil, 'no hint in the salon') eq(p.key('preset_save'), false)
        eq(#s.saves, 3, 'nothing saved off the top screen')
    end,
    camera_keys_reach_the_camera_on_sbs_list = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.sb(); p.tick()
        for _, w in ipairs({'cam_left', 'cam_in', 'cam_reset', 'light_next', 'light_down'}) do eq(p.key(w), true, w) end
        same(c.words, {'cam_left', 'cam_in', 'cam_reset', 'light_next', 'light_down'})
        p.stop() eq(c.stops, 1, 'stop stops the camera')
    end,
    -- In the camera mode the D-pad Right steps the light preset (its hint shows it; V on the keyboard); the Right and
    -- Left arrows move the light around her (note 36: they no longer step presets); Page Up and Page Down raise and
    -- lower it. The D-pad Left and the stick's words call nothing. No Colour page.
    -- The mouse path of Camera/Lighting: a click on its hints turns it on, steps the light, makes it brighter (left
    -- click) or darker (right click), resets and leaves; on SB's list, the top screen and a region page.
    camera_hints_take_clicks = function()
        for _, where in ipairs({'list', 'top', 'region'}) do
            local c = fake_cam()
            local p, s, L
            if where == 'region' then p, s = on_button({}, 'head', {cam = c}); p.pad('select')
            else p, s, L = make({}, nil, {cam = c}); if where == 'list' then L.on('custom:x') else L.kind = nil end end
            p.tick()
            local function click(id, button)
                s.hint_hover = id; local r = p.click(button or 'left'); s.hint_hover = nil; return r
            end
            local function has(id)
                for _, h in ipairs(s.hint_line or {}) do if h.id == id then return true end end
                return false
            end
            ok(has('camera'), where .. ': the Camera/Lighting hint is clickable')
            eq(click('camera'), true, where) eq(c.on, true, where) eq(held(s), 1, where .. ': the camera hold')
            p.tick()
            for _, id in ipairs({'light', 'bright', 'reset', 'leave'}) do ok(has(id), where .. ': ' .. id) end
            eq(click('light'), true) eq(click('bright'), true) eq(click('bright', 'right'), true)
            eq(click('reset'), true)
            same(c.words, {'light_next', 'light_up', 'light_down', 'cam_reset'}, where)
            eq(click('leave'), true) eq(c.on, false, where .. ': left') eq(#s.opens, 0, where)
        end
    end,
    -- Game check of 635127f9: SB's hint takes its hover a frame after the click, so the click read none and a
    -- second click acted. A hint whose hover starts within CLICK_HINT s after a click that found none acts once; a
    -- click that found its hint acts once at the click, never again at the next frames.
    hint_click_acts_when_its_hover_comes_a_frame_later = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.on('custom:x'); p.tick()
        local function late(id, button)
            s.hint_hover = nil; p.click(button or 'left')
            s.now = s.now + 0.02; s.hint_hover = id; p.tick()
            s.now = s.now + 0.02; p.tick(); s.hint_hover = nil; p.tick()
        end
        late('camera') eq(c.on, true, 'one click turns Camera/Lighting on')
        late('light') late('bright') late('bright', 'right') late('reset')
        same(c.words, {'light_next', 'light_up', 'light_down', 'cam_reset'}, 'each once')
        -- Hovered at the click: acts at the click only.
        s.hint_hover = 'light'; p.click('left'); s.now = s.now + 0.02; p.tick(); p.tick(); s.hint_hover = nil
        same(c.words, {'light_next', 'light_up', 'light_down', 'cam_reset', 'light_next'}, 'not again a frame later')
        -- A hover that starts later than CLICK_HINT s after the click does nothing.
        p.click('left'); s.now = s.now + EquipPage.CLICK_HINT + 0.1; s.hint_hover = 'light'; p.tick(); s.hint_hover = nil
        eq(#c.words, 5, 'too late: no step')
        late('leave') eq(c.on, false, 'one click leaves')
    end,
    -- Review: the bar is restored only while still Hidden (our value) and not under the Hair Salon.
    camera_off_leaves_a_bar_the_salon_or_sb_changed = function()
        local bar = F.widget('WB_Common_Indicator_C', 4)
        FindAllOf = function(cls) if cls == 'WB_Common_Indicator_C' then return {bar} end end
        local good, why = pcall(function()
            local c = fake_cam()
            local p, s, L, S = make({}, nil, {cam = c})
            L.on('custom:x'); p.tick()
            p.key('cam_mode'); p.tick() eq(bar.vis, HIDDEN)
            S.up = true; c.on = false; p.tick() eq(bar.vis, HIDDEN, 'the salon is up: not forced back on')
            S.up = false; p.tick() eq(bar.vis, 4, 'the salon closed: back')
            p.key('cam_mode'); p.tick() eq(bar.vis, HIDDEN)
            bar.vis = 1; c.on = false; p.tick() eq(bar.vis, 1, 'SB changed it: left alone')
        end)
        FindAllOf = nil
        if not good then error(why, 0) end
    end,
    -- Review: a click that found no hint arms the delayed hover only while the pointer stays within DRAG.
    hint_click_ignores_a_hover_after_the_pointer_moved = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.on('custom:x'); p.tick()
        s.mouse = {2400, 1000}; p.click('left')
        s.now = s.now + 0.05; s.mouse = {2400 + require('closet.equip.camera').DRAG + 2, 1000}
        s.hint_hover = 'camera'; p.tick(); s.hint_hover = nil; p.tick()
        eq(c.on, false, 'moved past DRAG onto a hint: no action')
        s.mouse = {2400, 1000}; p.click('left')
        s.now = s.now + 0.02; s.hint_hover = 'camera'; p.tick(); p.tick(); s.hint_hover = nil
        eq(c.toggles, 1, 'pointer still: acts once')
    end,
    camera_mode_light_keys_and_dpad = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.on('custom:x'); p.tick()
        p.key('cam_mode')
        s.held = 0; p.tick(); s.held = 3; p.tick()
        same(c.words, {'light_next'}, 'D-pad Right: the next preset') eq(#s.opens, 0, 'no Colour page')
        p.tick() same(c.words, {'light_next'}, 'once a press')
        c.words = {}
        eq(p.key('right'), true) same(c.words, {'light_right'}, 'the Right arrow moves the light') eq(#s.opens, 0)
        s.held = 0; p.tick(); s.held = 1; p.tick()
        same(c.words, {'light_right'}, 'D-pad Left does nothing')
        eq(p.key('left'), true) same(c.words, {'light_right', 'light_left'}, 'the Left arrow')
        eq(p.key('light_raise'), true) eq(p.key('light_lower'), true)
        same(c.words, {'light_right', 'light_left', 'light_raise', 'light_lower'}, 'Page Up and Page Down')
        c.words = {}
        eq(p.pad('right'), true) eq(p.pad('left'), true) eq(#c.words, 0, 'the stick\'s words call nothing')
        eq(p.key('light_next'), true) same(c.words, {'light_next'}, 'V cycles the light')
        -- Out of the camera mode the arrows are the list's and the Colour key's again.
        p.key('cam_mode'); c.words = {}
        p.key('left') same(c.words, {}, 'no light word')
    end,
    intensity_by_pad_and_key = function()
        local Cam = require('closet.equip.camera')
        local lv, bits = {0, 0, 0, 0}, 1 -- Square (pad X) held: the triggers step the factor.
        local cam = Cam.new({studio = function() return nil end,
            store = {save = function() return true end, load = function() return nil end},
            pad_bits = function() return bits end, pad_levels = function() return table.unpack(lv) end})
        local p, s, L = make({}, nil, {cam = cam})
        L.sb(); p.tick()
        p.key('cam_mode'); p.tick()
        lv = {0, 0, 0, 1}; p.tick()
        local _, f = cam.light() eq(f, 2, 'Square + RT under the camera hold')
        lv = {0, 0, 0, 0}; p.tick()
        eq(p.key('light_up'), true) _, f = cam.light() eq(f, 4, 'Shift+O')
        lv = {0, 0, 1, 0}; p.tick()
        _, f = cam.light() eq(f, 2, 'LT')
        lv = {0, 0, 0, 0}; p.tick()
        eq(p.key('light_down'), true) _, f = cam.light() eq(f, 1, 'Shift+U')
        eq(held(s), 1)
    end,
    -- The Custom list: G, R3 or a click on SB's Favorite hint marks the custom outfit under the cursor a favourite
    -- (presets.fav), the row's star marked in place: no new open (the Custom open measured 12 ms). Stars show on the
    -- first open. R3 in camera mode resets the camera.
    favourite_on_the_custom_list = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local c = fake_cam()
            local p, s, L, _, _, _, R = make({}, nil, {cam = c})
            s.favs.y = true
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom', how)
            eq(R.rows[1].fav, nil, how .. ': x not starred') eq(R.rows[2].fav, true, how .. ': y starred at the open')
            local opens = #R.opens
            R.sel = R.rows[1]; s.bits = 0; p.tick()
            if how == 'pad' then s.bits = 4; p.tick(); s.bits = 0; p.tick()
            elseif how == 'key' then eq(p.key('fav'), true)
            else s.hint_hover = 'fav'; eq(p.click('left'), true); s.hint_hover = nil end
            same(s.fav_calls, {'x'}, how .. ': marked') eq(R.rows[1].fav, true, how .. ': x starred')
            eq(R.rows[2].fav, true, how .. ': y kept') eq(R.fav_marked, 1, how .. ': the stars marked in place')
            eq(#R.opens, opens, how .. ': no new open')
            if how == 'pad' then
                p.key('cam_mode')
                s.bits = 4; p.tick()
                eq(c.resets, 1, 'camera mode: R3 resets the camera') same(s.fav_calls, {'x'}, 'camera mode: no favourite')
            end
        end
    end,
    -- Game check of 28a20d00 (log 05:50:18): on the Custom list a left click on SB's own 'G Favorite' hint in SB's
    -- bar acted on nothing. The hint of SB's bar under the pointer whose action has R3 for its pad key (SB's Favorite
    -- keys G and R3) marks the custom outfit under the cursor a favourite, as G does: at the click or with the hover
    -- SB's hint takes a frame later. Another hint of SB's bar leaves it to SB. SB's hidden row is never marked.
    a_click_on_sbs_favorite_hint_marks_the_custom_row = function()
        for _, late in ipairs({false, true}) do
            local p, s, L, _, _, _, R = make({})
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom')
            local bar = labelled_bar('Equip')
            s.master.WB_Common_Indicator = bar
            local acts = {'Positive', 'UI_Favorite', 'UI_ViewStats'}
            for i, b in ipairs(bar.ButtonHorizontalBox.children) do b.InputAction1 = acts[i] end
            s.pad_keys = {Positive = 'Gamepad_FaceButton_Bottom', UI_Favorite = 'Gamepad_RightThumbstick',
                UI_ViewStats = 'Gamepad_FaceButton_Top'}
            R.sel = R.rows[1]; s.bits = 0; p.tick()
            local opens = #R.opens
            -- SB's View Stats hint: left to SB.
            bar.ButtonHorizontalBox.children[3].hover = true
            eq(p.click('left'), true) s.now = s.now + 0.05; p.tick()
            bar.ButtonHorizontalBox.children[3].hover = false
            same(s.fav_calls or {}, {}, 'View Stats: no favourite')
            s.now = s.now + 1; p.tick()
            local fav = bar.ButtonHorizontalBox.children[2]
            if late then
                eq(p.click('left'), true) fav.hover = true; s.now = s.now + 0.05; p.tick()
            else
                fav.hover = true; eq(p.click('left'), true)
            end
            fav.hover = false; s.now = s.now + 0.05; p.tick()
            same(s.fav_calls, {'x'}, tostring(late) .. ': x marked once') eq(R.rows[1].fav, true)
            eq(R.fav_marked, 1, 'the stars marked in place') eq(#R.opens, opens, 'no new open')
        end
    end,
    r3_is_favourite_outside_camera_mode = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.on('custom:x'); s.bits = 0; p.tick(); s.bits = 4; p.tick()
        same(s.fav_calls, {'x'}) eq(c.resets, 0)
        s.bits = 0; p.tick()
        p.key('cam_mode')
        s.bits = 4; p.tick()
        eq(c.resets, 1) same(s.fav_calls, {'x'}, 'no favourite in camera mode')
    end,
    -- Schizo 1 Dec 2026: the lighting set in Camera/Lighting holds on every page and list, the salon and SB's own
    -- view; no page or row of ours changes it (the old owner rule lit her brighter on a CNS tile in the Salon). Where
    -- the camera does not tick (a page over a region page, the Hair Salon) the page calls keep(); the camera's tick
    -- covers the rest.
    the_lighting_follows_no_page_or_row = function()
        local c = fake_cam()
        local p, s, L, S, _, B = on_button({}, 'head', {cam = c})
        local ticks, keeps = c.ticks, c.keeps
        p.tick() ok(c.ticks > ticks, "SB's grid: the camera ticks") eq(c.keeps, keeps)
        p.pad('select'); ticks = c.ticks; p.tick()
        ok(c.ticks > ticks, 'a region page: the camera ticks (Schizo 1 Dec 2026)') same(c.words, {})
        p.pad('back'); p.tick()
        -- The Hair Salon: a stock tile, then a CNS tile, then a stock tile again: kept each frame, nothing else.
        local c2 = fake_cam()
        local q, _, L2, S2 = make({}, nil, {cam = c2})
        L2.kind = nil; S2.up = true
        for _, sel in ipairs({false, true, false}) do
            local k = c2.keeps
            S2.sel = sel and row('pack:h2') or nil; q.tick()
            eq(c2.keeps, k + 1, 'kept on every frame') eq(c2.ticks, 0, 'no camera tick in the salon')
        end
        same(c2.words, {}, 'no light word from a tile')
    end,
    -- Schizo 1 Dec 2026: the camera works on a region page alone (keys, L3, its ticks with the pad's view, SB's right
    -- stick paused there); on a page over it not, said once a page open.
    camera_works_on_a_region_page = function()
        local c = fake_cam()
        -- Top may be a function (asked by the camera for a left press or a wheel notch): asked here.
        function c.tick(_, top, view)
            c.ticks = c.ticks + 1
            if type(top) == 'function' then top = top() == true end
            c.top, c.view = top, view
        end
        local p, s, _, _, _, _, R = on_button({}, 'head', {cam = c})
        eq(p.pad('select'), true)
        local before = c.ticks
        eq(p.key('cam_left'), true) same(c.words, {'cam_left'}, 'J turns')
        p.tick() ok(c.ticks > before, 'the camera ticks') eq(c.view, true, "the pad's view")
        eq(c.top, false, 'no mouse read: not the mouse camera')
        eq(s.sticks[#s.sticks], true, "SB's right stick paused: ours turns")
        s.mouse = {2400, 1000}; p.tick() eq(c.top, true, 'the mouse over EVE: drags and the wheel move the camera')
        s.mouse = {500, 1000}; p.tick() eq(c.top, false, 'over our list: its scroll and clicks')
        eq(p.key('cam_mode'), true) eq(c.toggles, 1, 'C: the camera mode')
        p.key('cam_mode')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        p.key('right') eq(opened(s)[1], 'open_outfit', 'Colour & options over the page')
        eq(p.key('cam_left'), true) eq(#c.words, 1, 'no camera word under a closet page')
        eq(count(s.logs, 'camera: not on a closet page'), 1, 'said once')
        p.tick() eq(s.sticks[#s.sticks], false, "SB's right stick back under the page")
    end,
    -- Measured in game (f_cam 0.5-0.6 KB a pass idle on a region page, the pointer read each frame for the camera's
    -- top): with the pointer and the pad still, the camera gets top unread; the pointer is read once a list tick
    -- (pace.still), not each frame.
    an_idle_region_page_reads_the_pointer_once_a_tick = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            local c = fake_cam()
            function c.tick(_, top, view) c.ticks = c.ticks + 1; c.top, c.view = top, view end
            local p, s = on_button({}, 'head', {cam = c})
            eq(p.pad('select'), true)
            s.mouse = {2400, 1000}
            for _ = 1, 50 do s.now = s.now + 0.009; p.tick() end
            eq(c.view, true, 'a region page')
            eq(type(c.top), 'function', 'top handed unread')
            local m, reads = s.mouse, 0
            s.mouse = setmetatable({}, {__index = function(_, i) if i == 1 then reads = reads + 1 end return m[i] end})
            for _ = 1, 110 do s.now = s.now + 0.009; p.tick() end
            ok(reads <= 12, reads .. ' pointer reads in 110 idle frames')
            s.mouse = m
            eq(c.top(), true, 'asked: the mouse over EVE')
            s.mouse = {500, 1000}
            eq(c.top(), false, 'asked: over our list')
            eq(count(s.logs, 'equip: a region page reads the pointer for the camera at a left press or a wheel notch '..
                'only'), 1, 'said once')
        end)
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    -- The mouse on a region page: a right click on our list is back, over EVE it is the camera's turn (no back);
    -- a left click over EVE wears nothing.
    region_page_right_click_is_back_only_on_the_list = function()
        local p, s, _, _, _, _, R = on_button({}, 'head')
        p.pad('select')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
        s.mouse = {2400, 1000}
        eq(p.click('left'), true) eq(#s.wears, 0, 'a left click over EVE wears nothing')
        eq(p.click('right'), true) eq(R.up, true, 'over EVE: the camera turns, the page stays')
        s.mouse = {500, 1000}
        eq(p.click('right'), true) eq(R.up, false, 'on the list: back')
    end,
    -- P3 (Schizo 1 Dec 2026): a region page's sort is Default or Favorites (F, Triangle: the 'refresh' word, or a click
    -- on its hint), its label in SB's sort label; G, R3 or a click on its hint marks the piece under the cursor a
    -- favourite (the Nano Suit list's favourites), the page filled again on that row.
    region_page_sorts_default_and_favorites = function()
        local function find(rows, id) for _, r in ipairs(rows or {}) do if r.id == id then return r end end end
        local function hint(s, id) for _, h in ipairs(s.hint_line or {}) do if h.id == id then return h end end end
        for _, how in ipairs({'key', 'pad', 'click'}) do
            local p, s, _, _, _, _, R = on_button({}, 'head')
            p.pad('select')
            eq(R.label, T.en.closet.equip.sorts.sb, how .. ': Default') ok(find(R.rows, 'Glasses:g'), how)
            eq(p.sorting(), true, how .. ": F reaches the page (main/keys.lua)")
            R.sel = find(R.rows, 'Glasses:g')
            p.tick() ok(hint(s, 'fav'), how .. ': the favourite hint on a piece') ok(hint(s, 'region_sort'), how)
            if how == 'key' then eq(p.key('fav'), true)
            elseif how == 'pad' then s.bits = 4; p.tick(); s.bits = 0; p.tick()
            else s.hint_hover = 'fav'; eq(p.click('left'), true); s.hint_hover = nil end
            same(s.fav_calls, {'g'}, how .. ': marked') eq(find(R.rows, 'Glasses:g').fav, true, how)
            eq(R.at, 'Glasses:g', how .. ': on that row again')
            if how == 'key' then eq(p.key('refresh'), true)
            elseif how == 'pad' then eq(p.pad('refresh'), true)
            else s.hint_hover = 'region_sort'; eq(p.click('left'), true); s.hint_hover = nil end
            eq(R.label, T.en.closet.equip.sorts.fav, how .. ': Favorites')
            same(ids_of(R.rows), {'Glasses:g'}, how .. ': the favourites only')
            -- Game check of 8ed5d184: back to Default the cursor went to row 1. With no row under the cursor (an empty
            -- Favorites list) the row from before the sort is kept.
            R.sel = nil
            if how == 'pad' then p.pad('refresh') else p.key('refresh') end
            eq(R.label, T.en.closet.equip.sorts.sb, how .. ': Default again') ok(#R.rows > 1, how)
            eq(R.at, 'Glasses:g', how .. ': the cursor row kept')
        end
        -- The Presets page has no sort.
        local p, s, _, _, _, _, R = on_button({}, 'presets')
        p.pad('select') eq(R.label, nil) p.key('refresh') eq(R.label, nil) same(s.fav_calls, {})
        eq(p.sorting(), false, "F stays SB's")
    end,
    -- The Head page zooms in on her head at its open, the zoom from before back at its close (back, forget).
    head_page_frames_her_head = function()
        local c = fake_cam()
        c.frames = {}
        function c.frame(on) c.frames[#c.frames + 1] = on end
        local p = on_button({}, 'head', {cam = c})
        p.pad('select') same(c.frames, {true}, 'framed at the open')
        p.pad('back') same(c.frames, {true, false}, 'back at the close')
        local q, _, _, _, _, B = on_button({}, 'presets', {cam = c})
        q.pad('select') same(c.frames, {true, false}, 'Presets: no framing')
        q.pad('back'); B.focus_id = 'head'; q.tick(); q.pad('select')
        q.forget('test') same(c.frames, {true, false, true, false}, 'forget puts it back')
    end,
    -- Focus on our Presets tile on the top screen frames her whole body (cam.top_view), once a focus change; the Head
    -- tile does not. The Presets page's open frames it again after SB's list open (its camera set FUN_141dbeed0
    -- snaps to a slot's close-up); back on the tile after the Presets page frames it again.
    presets_tile_focus_frames_her_whole_body = function()
        local c = fake_cam()
        c.tops, c.released, c.probes = 0, 0, {}
        function c.top_view(v) if v == false then c.released = c.released + 1 else c.tops = c.tops + 1 end end
        function c.probe(tag) c.probes[#c.probes + 1] = tag end
        local p, _, _, _, _, B = on_button({}, 'presets', {cam = c})
        eq(c.tops, 1, 'focused: the top view') p.tick() eq(c.tops, 1, 'once a focus change')
        B.focus_id = 'head'; p.tick() eq(c.tops, 1, 'the Head tile: no top view')
        eq(c.released, 1, "the Head tile: the top view's hold released")
        B.focus_id = 'presets'; p.tick() eq(c.tops, 2, 'back on Presets')
        p.pad('select') eq(c.tops, 3, 'the Presets page frames her whole body at its open')
        same(c.probes, {'presets open'}, 'the open probes the studio')
        p.tick() eq(c.tops, 3, 'once an open') eq(c.released, 1, 'the page open: the hold kept')
        p.pad('back') p.tick() eq(c.tops, 4, 'the grid on the Presets tile again') eq(c.released, 1, 'still held')
        B.focus_id = 'head'; p.tick() p.pad('select') eq(c.released, 3, 'the Head tile and its page release it')
        -- Final check of 298db9a2: SB's own tile (no id of ours) releases it too, so SB's slot close-up stays SB's.
        p.pad('back') B.focus_id = 'presets'; p.tick() local held = c.released
        B.focus_id = nil; p.tick() eq(c.released, held + 1, "SB's tile: the top view's hold released")
        -- The key and the mouse open the page the same way (a click opens it with no focus change).
        for _, how in ipairs({'key', 'click'}) do
            local d = fake_cam()
            d.tops, d.probes = 0, {}
            function d.top_view(v) if v ~= false then d.tops = d.tops + 1 end end
            function d.probe(tag) d.probes[#d.probes + 1] = tag end
            local q, s, _, _, _, QB = on_button({}, 'head', {cam = d})
            if how == 'key' then
                QB.focus_id = 'presets'; q.tick()
                eq(d.tops, 1, how .. ': the tile') eq(q.key('select'), true)
            else
                s.now = 2
                QB.focus_id, QB.hover_id = nil, 'presets'; q.tick()
                eq(d.tops, 0, how .. ': no focus, no top view') eq(q.click('left'), true)
            end
            eq(d.tops, how == 'key' and 2 or 1, how .. ': the Presets page frames her whole body at its open')
            -- Game check of f035c2c4 (4 Dec 2026): a click's SB refill runs after our open and puts the slot's close-up
            -- back; the open drawn again frames her whole body again.
            if how == 'click' then
                s.W.lv.vis = 0; q.tick()
                eq(d.tops, 2, 'click: the refill after the open, framed again') q.tick() eq(d.tops, 2, 'once a refill')
                same(d.probes, {'presets open', 'presets refill'}, 'click: the open and the refill probe the studio')
            end
        end
    end,
    -- Each row change on the Head page logs the studio (cam.probe with the row's id); other pages do not.
    head_page_probes_the_studio_on_a_row_change = function()
        local c = fake_cam()
        c.probes = {}
        function c.probe(tag) c.probes[#c.probes + 1] = tag end
        local p, _, _, _, _, _, R = on_button({}, 'head', {cam = c})
        p.pad('select')
        R.sel = {id = 'none:Face', slot = 'Face', none = true} p.tick() p.tick()
        R.sel = {id = 'Face:f', slot = 'Face', fit = 'f'} p.tick() p.tick()
        same(c.probes, {'head row none:Face', 'head row Face:f'}, 'once a change')
        p.pad('back')
        local q, _, _, _, _, B, Q = on_button({}, 'presets', {cam = c})
        q.pad('select') Q.sel = {id = 'save', action = 'save'} q.tick()
        eq(#c.probes, 2, 'Presets: no row probe (its open probes with a top view: presets_tile_focus_frames_her_whole_body)')
    end,
    -- A pack piece of a region page (Head's glasses): Colour & options by D-pad Right, the Right arrow and a click on
    -- its hint; the hint shows on a piece only (not None); back opens the Head page on that row.
    region_piece_opens_colour_by_dpad_key_and_hint = function()
        for _, how in ipairs({'dpad', 'key', 'hint'}) do
            -- Body: a pack piece's Right and D-pad Right open its Colour & options, not the Shape page.
            local b, bs, _, _, _, _, BR = on_button({}, 'body')
            b.pad('select')
            BR.sel = {id = 'SkinSuit:k', slot = 'SkinSuit', fit = 'k'}
            b.tick()
            if how == 'dpad' then bs.held = 3; b.tick()
            elseif how == 'key' then eq(b.key('right'), true)
            else bs.hint_hover = 'colour'; eq(b.click('left'), true); bs.hint_hover = nil end
            eq(opened(bs)[1], 'open_outfit', 'body ' .. how) eq(opened(bs)[2], 'k', 'body ' .. how)
            local p, s, _, _, _, _, R = on_button({}, 'head')
            p.pad('select')
            local function has(id)
                for _, h in ipairs(s.hint_line or {}) do if h.id == id then return true end end
                return false
            end
            R.sel = {id = 'none:Glasses', slot = 'Glasses', none = true}
            p.tick() eq(has('colour'), false, how .. ': None has no Colour & options')
            R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}
            p.tick() eq(has('colour'), true, how .. ': the Colour & options hint')
            if how == 'dpad' then s.held = 3; p.tick()
            elseif how == 'key' then eq(p.key('right'), true)
            else s.hint_hover = 'colour'; eq(p.click('left'), true); s.hint_hover = nil end
            eq(opened(s)[1], 'open_outfit', how) eq(opened(s)[2], 'g', how)
            same(map(opened(s)[3]), {Glasses = 'g'}, how .. ': the piece on the studio')
            eq(R.up, false, how)
            eq(p.pad('back'), true) eq(R.up, true, how .. ': the Head page again') eq(R.from, 'Glasses:g', how)
            s.held = 0
        end
    end,
    -- The in-game case: SB's real Nano Suit list or Exterior grid read by closet/equip/list.lua (fakes of the pause
    -- menu), the real camera: L3's press turns the camera mode on (every SB action held) and off, by pad; C by key.
    -- Before, the page refused the camera on the grid ('camera: only on SB's Nano Suit and Earring lists').
    camera_mode_works_on_sbs_grid_and_list = function()
        local List = require('closet.equip.list')
        local Cam = require('closet.equip.camera')
        for _, where in ipairs({'list', 'grid'}) do
            for _, how in ipairs({'pad', 'key'}) do
                local items = {}
                for i = 0, 7 do items[#items + 1] = F.row(i) end
                local W = F.page({items = items, list = where == 'list'})
                W.lv.select(where == 'list' and 2 or nil)
                local bits, holds, logs, now = 0, {}, {}, 0
                local list = List.new({log = function(m) logs[#logs + 1] = m end,
                    master = function() return W.master end, rows = function() return {} end})
                local cam = Cam.new({studio = function() return nil end, pad_bits = function() return bits end})
                local stub = function() end
                local S = {tick = stub, shown = function() return false end, hovered = stub, selected = stub,
                    worn_alias = stub, forget = stub, stop = stub}
                local ST = {show = function() return true end, tick = stub, forget = stub, stop = stub, lily = stub, comrade = stub}
                local model = Model.new({slots = Slots, fits = Fits, installed = function() return true end})
                local p = EquipPage.new({list = list, salon = S, studio = ST, model = model,
                    closet = {choices = function() return {} end}, presets = {}, thumbs = {},
                    pause_page = function() return 1 end, pad_bits = function() return bits end,
                    dpad_held = function() return 0 end, log = function(m) logs[#logs + 1] = m end,
                    pause_hold = function(n) holds[#holds + 1] = n; return 'set' end, clock = function() return now end,
                    cam = cam, master = function() return W.master end})
                p.tick()
                eq(list.tick() == 'suit', where == 'list', where)
                if how == 'pad' then bits = 2; p.tick() else eq(p.key('cam_mode'), true) end
                eq(cam.mode(), true, where .. ' ' .. how) eq(holds[#holds], 1, 'camera mode: hold 1')
                if how == 'pad' then bits = 0; p.tick(); bits = 2; p.tick() else p.key('cam_mode') end
                eq(cam.mode(), false, 'off again') eq(holds[#holds], 1, 'hold 1 for DROP s after the press')
                now = EquipPage.DROP + 1; p.tick() eq(holds[#holds], 0)
                for _, l in ipairs(logs) do ok(not l:find('^camera: only'), l) end
            end
        end
    end,
    -- The camera's keys show as SB's key hints (closet/equip/hints.lua) above SB's hint bar, never as a notice: the
    -- pad's glyphs while SB reads a pad, else the keyboard's words; none on a region page.
    -- The camera mode pans with the right stick: SB's own right stick turn and zoom is paused natively (pause_sticks)
    -- while it is on; off again on leaving it, at the first tick (a Lua reload) and on forget.
    camera_mode_pauses_sbs_right_stick = function()
        local c = fake_cam()
        local p, s, L = make({}, nil, {cam = c})
        L.sb(); p.tick()
        same(s.sticks, {false}, 'the first tick: off')
        p.key('cam_mode'); p.tick()
        same(s.sticks, {false, true}, 'on with the camera mode')
        p.pad('back'); p.tick()
        same(s.sticks, {false, true, false}, 'off with B')
        s.bits = 2; p.tick() -- L3 in the camera.
        c.on = true; p.tick()
        same(s.sticks, {false, true, false, true})
        p.forget()
        same(s.sticks, {false, true, false, true, false}, 'forget')
    end,
    camera_keys_show_in_the_hint_line = function()
        local shows = {}
        local H = {show = function(list) shows[#shows + 1] = list or false end, stop = function() end}
        local c = fake_cam()
        local p, s, L, _, _, B, R = make({}, nil, {cam = c, hints = H})
        local h = T.en.closet.equip.hints
        s.pad_dev = true
        L.on('custom:x'); p.tick()
        same(shows[#shows], {{h.preview, 'UI_SpecialLeft', id = 'preview'}, {h.fav, 'UI_RightThumbstick', id = 'fav'},
            {h.colour, 'UI_DPad_Right', id = 'colour', short = h.colour_short},
            {h.camera, 'UI_LeftThumbstick', id = 'camera'}},
            'L3 Camera on a custom outfit row of SB\'s list, Colour & options, Favorite and Make preview beside it')
        p.key('cam_mode'); p.tick()
        local line = shows[#shows]
        -- Schizo's pad map (3 Dec 2026: 'LT + right stick pans'): right stick Rotate/Zoom, LT held + right stick pan
        -- and height, Square held + LT/RT brightness, Square held + right stick the light around her, D-pad Right
        -- light, R3 reset, Circle leave (the left stick stays SB's list). Clickable as before: Brightness, Light,
        -- Reset, Leave. Game check of 31ad7ca8: Leave shows L3 beside Circle (L3 leaves too).
        -- Ordered to fill two rows (closet/equip/hints_test.lua the_camera_lines_take_two_rows).
        same(line, {{h.leave, 'Negative', 'UI_LeftThumbstick', id = 'leave'},
            {h.reset, 'UI_RightThumbstick', id = 'reset'},
            {h.pan, 'UI_LeftTrigger', 'UI_RightThumbstick'},
            {h.move, 'UI_FaceButton_Left', 'UI_RightThumbstick'},
            {h.rotate .. '/' .. h.zoom, 'UI_RightThumbstick'}, {h.light, 'UI_DPad_Right', id = 'light'},
            {h.bright_hold, 'UI_FaceButton_Left', id = 'bright', short = h.bright}}, 'right to left: Leave first')
        eq(h.rotate .. '/' .. h.zoom, 'Rotate/Zoom') eq(h.pan, 'Pan/Height')
        eq(h.bright_hold, 'Hold + triggers: Brightness', 'no Zoom hint on the triggers any more')
        eq(h.camera, 'Camera/Lighting')
        s.pad_dev = false; p.tick()
        line = shows[#shows]
        -- One Move light hint with its keys; a hint of several keys is their text (closet/equip/hints.lua: no dot).
        same(line, {{h.leave, 'None', key = 'C', id = 'leave'},
            {h.reset, 'None', key = 'BackSpace', text = 'Backspace', id = 'reset'},
            {h.light, 'None', key = 'V', id = 'light'}, {'Left Right PgUp PgDn  ' .. h.move, 'None'},
            {'Shift+U O  ' .. h.bright, 'None', id = 'bright'}, {'Shift+I J K L  ' .. h.pan, 'None'}},
            'the keyboard line, right to left')
        p.key('cam_mode'); p.tick()
        same(shows[#shows], {{h.preview, 'None', key = 'P', id = 'preview'}, {h.fav, 'None', key = 'G', id = 'fav'},
            {h.colour, 'None', key = 'Right', text = 'Right arrow', id = 'colour', short = h.colour_short},
            {h.camera, 'None', key = 'C', id = 'camera'}})
        same(s.tells, {}, 'no notice')
        -- A region page: the camera line too (Schizo 1 Dec 2026: its bottom bar was empty).
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        B.focus_id = 'head'; p.tick(); p.pad('select'); p.tick()
        same(shows[#shows], {{h.camera, 'None', key = 'C', id = 'camera'},
            {h.sort:format(T.en.closet.equip.sorts.sb), 'UI_FaceButton_Top', id = 'region_sort'}},
            'the camera hint and the sort on a region page')
    end,
    -- In the Hair Salon, Colour & options is F (keyboard) and Y (pad, UI_FaceButton_Top / refresh): Right and the
    -- D-pad move the hairstyle grid. A right click on our tile and a click on the hint still open the options page.
    -- SB has no pause menu while the salon shows: the page goes into the salon's master when its root is a canvas.
    hair_tile_opens_its_options_by_pad_key_and_mouse = function()
        F.paths['/Script/UMG.CanvasPanel'] = F.paths['/Script/UMG.CanvasPanel'] or F.obj('CanvasPanel')
        -- The salon root answers IsA for the canvas class (U.find may hold another test's class object).
        local function colour_hint(s)
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then return true end end
            return false
        end
        for _, how in ipairs({'pad', 'key', 'mouse', 'hint'}) do
            local p, s, L, S = make({FullOutfit = 'x'})
            L.kind = nil; S.up = true
            s.no_menu = true
            local root = F.obj('CanvasPanel_Salon', {children = {}})
            function root:IsA() return true end
            function root:GetChildrenCount() return #self.children end
            function root:GetChildAt(i) return self.children[i + 1] end
            function root:AddChildToCanvas(c)
        self.children[#self.children + 1] = c; c.parent = self; return any('slot')
    end
            local detail = F.widget('WB_HairSalon_SelectDetail', 0)
            s.salon_detail = detail
            s.salon_master = F.obj('WB_HairSalon_Master_C', {WidgetTree = F.obj('WidgetTree', {RootWidget = root}),
                WB_HairSalon_SelectDetail = detail})
            s.salon_grid = F.widget('WB_HairSalonGridList_C', 4)
            -- SB's salon header ('Gwen Hair Salon', '// SHOP NAME', '// HAIR STYLES'; salon widget dump 1 Dec 2026).
            s.salon_chrome = {F.widget('Text_Header_Title', 0), F.widget('Text_Header_Title_1', 0),
                F.widget('Text_Header_Title_3', 0)}
            -- SB's salon hint bar (Zoom In/Out, Rotate, Back): its Back drew beside the page's own Back.
            s.salon_bar = F.widget('WB_Common_Indicator', 0)
            S.sel = row('pack:h2'); p.tick()
            eq(colour_hint(s), true, how .. ': the Colour & options hint on our tile')
            if how == 'pad' then eq(p.pad('refresh'), true)
            elseif how == 'key' then eq(p.key('refresh'), true)
            elseif how == 'hint' then s.hint_hover = 'colour'; eq(p.click('left'), true)
            else eq(p.click('right'), true) end
            local o = opened(s)
            eq(o and o[1], 'open_outfit', how) eq(o[2], 'h2', how .. ': the hair fit')
            same(map(o[3]), {FullOutfit = 'x', Hair = 'h2'}, how .. ': the look with the hair')
            eq(p.showing(), true) eq(held(s), 1, how .. ': every salon action held')
            eq(#root.children, 1, how .. ": the page's canvas in the salon's master")
            eq(s.salon_grid.vis, HIDDEN, how .. ": SB's salon grid hidden under the page")
            eq(detail.vis, HIDDEN, how .. ': the SelectDetail panel hidden under the page')
            for _, w in ipairs(s.salon_chrome) do eq(w.vis, HIDDEN, how .. ": SB's salon header hidden under the page") end
            eq(s.salon_bar.vis, HIDDEN, how .. ": SB's salon hint bar hidden under the page")
            eq(p.pad('back'), true) eq(p.showing(), false)
            eq(s.salon_grid.vis, 4, how .. ': the grid given back')
            eq(detail.vis, 0, how .. ': the SelectDetail panel given back')
            for _, w in ipairs(s.salon_chrome) do eq(w.vis, 0, how .. ": SB's salon header given back") end
            eq(s.salon_bar.vis, 0, how .. ': the salon hint bar given back')
            -- SB's own tile: nothing.
            s.now = s.now + 1
            S.sel = nil; p.tick()
            eq(colour_hint(s), false, how .. ": no hint on SB's tile")
            eq(p.key('right'), true, how .. ': Right walks the grid') eq(#s.opens, 1, how .. ': Right does not open options')
            eq(p.click('right'), false, how)
        end
        -- A salon master whose root is no canvas: no page, one line, the refusal sound.
        local p, s, L, S = make({})
        L.kind = nil; S.up = true; s.no_menu = true
        s.salon_master = F.obj('WB_HairSalon_Master_C', {WidgetTree = F.obj('WidgetTree', {RootWidget =
            F.obj('Overlay', {IsA = function() return false end})})})
        S.sel = row('pack:h2'); p.tick()
        eq(p.key('refresh'), false) eq(p.showing(), false)
        eq(count(s.logs, "equip: the Hair Salon's root is not a canvas: no closet page there"), 1)
        same(s.sounds, {'refuse'})
    end,
    -- Hair parts (Schizo 1 Dec 2026): every hair tile of the salon opens Colour & options: SB's own tile as its stock
    -- hair fit (by ItemAlias: 'SB.<alias>', else the stock hair whose Alias it is), a stock tile of ours too. The
    -- page reads the hair's parts first. Pad Y, the F key, a right click and a click on the hint. A tile with no hair
    -- fit opens nothing.
    every_salon_hair_tile_opens_colour_and_parts_by_pad_key_and_mouse = function()
        local Fits = require('closet.fits')
        local was = Fits.PACKS
        local packs = {}
        for k, v in pairs(was or {}) do packs[k] = v end
        Fits.PACKS = packs
        for k, v in pairs({['SB.HR_Poppin'] = {Slot = 'Hair', Origin = 'original', Mesh = '/Game/P.P',
                Pieces = {{Slot = 'Hair', Name = 'Poppin'}}},
            ['SB.Hair_Twin'] = {Slot = 'Hair', Origin = 'original', Alias = 'HR_Twin', Mesh = '/Game/T.T',
                Pieces = {{Slot = 'Hair', Name = 'Twin'}}}}) do packs[k] = v end
        local function colour_hint(s)
            for _, h in ipairs(s.hint_line or {}) do if h.id == 'colour' then return true end end
            return false
        end
        local good, why = pcall(function()
            for _, how in ipairs({'pad', 'key', 'mouse', 'hint'}) do
                for _, case in ipairs({{tile = {ItemAlias = 'HR_Poppin'}, fit = 'SB.HR_Poppin', what = "SB's tile"},
                    {tile = {ItemAlias = 'HR_Twin'}, fit = 'SB.Hair_Twin', what = "SB's tile by Alias"},
                    {sel = row('stock:SB.HR_Poppin'), fit = 'SB.HR_Poppin', what = 'our stock tile'}}) do
                    local p, s, L, S = make({FullOutfit = 'x'})
                    local at = how .. ', ' .. case.what
                    L.kind = nil; S.up = true
                    S.sel, S.tile = case.sel, case.tile; p.tick()
                    eq(colour_hint(s), true, at .. ': the Colour & options hint')
                    if how == 'pad' then eq(p.pad('refresh'), true, at)
                    elseif how == 'key' then eq(p.key('refresh'), true, at)
                    elseif how == 'hint' then s.hint_hover = 'colour'; eq(p.click('left'), true, at)
                    else eq(p.click('right'), true, at) end
                    local o = opened(s)
                    eq(o and o[1], 'open_outfit', at) eq(o[2], case.fit, at .. ': the hair fit')
                    same(map(o[3]), {FullOutfit = 'x', Hair = case.fit}, at .. ': the look with the hair')
                    same(s.reads, {case.fit}, at .. ': its parts read first')
                    eq(p.pad('back'), true) eq(p.showing(), false)
                end
            end
            local p, s, L, S = make({})
            L.kind = nil; S.up = true
            S.tile = {ItemAlias = 'HR_Unknown'}; p.tick()
            eq(colour_hint(s), false, 'no hair fit: no hint')
            eq(p.key('refresh'), false) eq(p.click('right'), false) eq(#s.opens, 0)
        end)
        Fits.PACKS = was
        ok(good, why)
    end,
    -- Apply (game check of 7ad8692d: on SB's own Poppin' Twin Tails tile the Colour & options set Part 2 Off and the
    -- colours; after Back the salon showed the hair without them): pad Y, the F key and a click on its hint close the
    -- page and wear its hair, SB's own tile as its stock hair fit, the worn marks set (salon.mark). Back wears nothing:
    -- the look from before stays. A tile already worn keeps its options: no wear again, no reset.
    salon_apply_wears_the_hair_by_pad_key_and_click = function()
        local Fits = require('closet.fits')
        local was = Fits.PACKS
        local packs = {}
        for k, v in pairs(was or {}) do packs[k] = v end
        packs['SB.HR_Poppin'] = {Slot = 'Hair', Origin = 'original', Mesh = '/Game/P.P',
            Pieces = {{Slot = 'Hair', Name = 'Poppin'}}}
        Fits.PACKS = packs
        local line = 'equip: Apply on a Colour & options page: the page closed, its piece worn with the options shown'
        local function apply_hint(s)
            for _, x in ipairs(s.hint_line or {}) do if x.id == 'apply' then return x end end
        end
        local good, why = pcall(function()
            for _, how in ipairs({'pad', 'key', 'click'}) do
                local p, s, L, S = make({FullOutfit = 'x'})
                L.kind = nil; S.up = true; S.tile = {ItemAlias = 'HR_Poppin'}; p.tick()
                eq(p.sorting(), false, how .. ': no page, F is the salon\'s Colour & options')
                eq(p.pad('refresh'), true) eq(opened(s)[2], 'SB.HR_Poppin', how)
                p.tick()
                ok(apply_hint(s), how .. ': the Apply hint')
                local word = T.en.closet.equip.hints.apply
                s.pad_dev = true; p.tick()
                same(apply_hint(s), {word, 'UI_FaceButton_Top', id = 'apply'},
                    how .. ": the salon's pad hint is SB's Triangle glyph, no name as text")
                s.pad_dev = false; p.tick()
                same(apply_hint(s), {word, 'None', key = 'F', id = 'apply'}, how .. ": F's square key icon")
                eq(p.sorting(), true, how .. ": F reaches the page (main/keys.lua's F)")
                local marks = S.marks
                if how == 'pad' then eq(p.pad('refresh'), true, how)
                elseif how == 'key' then eq(p.key('refresh'), true, how)
                else s.hint_hover = 'apply'; eq(p.click('left'), true, how); s.hint_hover = nil end
                eq(p.showing(), false, how .. ': the page closed')
                eq(#s.wears, 1, how .. ': one wear')
                same(map(s.wears[1]), {FullOutfit = 'x', Hair = 'SB.HR_Poppin'}, how .. ': the stock hair worn')
                ok(S.marks > marks, how .. ': the worn marks set')
                eq(held(s), 1, how .. ": SB's action of that press held for DROP s")
                eq(count(s.logs, line), 1, how .. ': one line')
            end
            -- Back: nothing worn, the look from before.
            local p, s, L, S = make({FullOutfit = 'x'})
            L.kind = nil; S.up = true; S.tile = {ItemAlias = 'HR_Poppin'}; p.tick()
            p.pad('refresh') eq(p.showing(), true)
            eq(p.pad('back'), true) eq(p.showing(), false) eq(#s.wears, 0, 'Back: no wear')
            same(map(s.worn), {FullOutfit = 'x'}, 'Back: the look from before')
            -- Our tile already worn: Apply closes the page, no wear again, its options never reset.
            local resets = 0
            local function reset() resets = resets + 1 end
            local q, t, M, R2 = make({FullOutfit = 'x', Hair = 'h2'}, nil,
                {options = {off = reset, reset = reset, variant = function() return 1 end}})
            M.kind = nil; R2.up = true; R2.sel = row('pack:h2'); q.tick()
            q.key('refresh') eq(q.showing(), true, 'the worn tile\'s page')
            eq(q.key('refresh'), true) eq(q.showing(), false, 'Apply closes it')
            eq(#t.wears, 0, 'worn already: no wear again') eq(resets, 0, 'its options kept')
            eq(R2.sel.Equiped, true, 'its worn mark')
        end)
        Fits.PACKS = was
        ok(good, why)
    end,
    -- The other Colour & options pages with a piece get the same Apply (Y): a region page's piece (the region page
    -- again, the piece worn and marked), SB's Nano Suit list's custom row, its Earring list's pack earring, a comrade's
    -- outfit (the comrade's closet choice, never EVE's) and a Custom list row (the Custom list again; the Y press is
    -- no sort step for DROP s). A Global colours page alone (an SB suit row) has no Apply: its colours are live.
    apply_on_every_colour_page_with_a_piece = function()
        -- A region page's piece.
        local p, s, _, _, _, _, R = on_button({}, 'head')
        p.pad('select')
        R.sel = {id = 'Glasses:g', slot = 'Glasses', fit = 'g'}; p.tick()
        eq(p.key('right'), true) eq(opened(s)[2], 'g')
        eq(p.pad('refresh'), true)
        eq(R.up, true, 'the Head page again') same(map(s.wears[#s.wears]), {Glasses = 'g'}, 'the piece worn')
        same(R.marked, {'Glasses', 'g'}, 'its worn mark')
        -- SB's Nano Suit list: our custom row.
        local q, t, L = make({FullOutfit = 'x'})
        local r = L.on('custom:y'); q.tick()
        q.key('right') eq(opened(t)[2], 'y')
        eq(q.pad('refresh'), true) eq(q.showing(), false)
        same(map(t.wears[#t.wears]), {FullOutfit = 'y'}, 'the suit worn') eq(r.Equiped, true, 'its worn mark')
        -- SB's Earring list: our pack earring.
        local e, es, EL = make({FullOutfit = 'x'})
        EL.kind = 'earring'
        local er = EL.on('custom:e'); e.tick()
        e.key('right') eq(opened(es)[2], 'e')
        eq(e.key('refresh'), true) eq(e.showing(), false)
        same(map(es.wears[#es.wears]), {FullOutfit = 'x', EarringL = 'e'}, 'the earring worn')
        eq(er.Equiped, true, 'its worn mark')
        -- Adam's outfit: his closet choice on the studio, EVE's look untouched.
        local a, as, AL, _, AST = make({FullOutfit = 'x'})
        AL.kind = 'adam'
        AL.on('custom:y'); a.tick()
        a.key('right') eq(opened(as)[4], 'adam')
        eq(a.pad('refresh'), true) eq(a.showing(), false)
        eq(AST.worn.adam, 'y', "Adam's choice") eq(#as.wears, 0, 'never on EVE')
        -- An SB suit row: Global colours alone, no Apply (Y is taken, the page stays).
        local g, gs, GL = make({FullOutfit = 'x'})
        GL.sb(); g.tick()
        g.key('right') eq(opened(gs)[2], nil) g.tick()
        for _, x in ipairs(gs.hint_line or {}) do ok(x.id ~= 'apply', 'no Apply hint on Global colours') end
        eq(g.sorting(), false, 'F stays SB\'s there') eq(g.pad('refresh'), true) eq(g.showing(), true, 'Y: nothing')
        eq(#gs.wears, 0)
        -- A Custom list row: the Custom list again, the row worn; the Y press counted by the top hold is no sort step.
        local c, cs, CL, _, _, _, CR = make({FullOutfit = 'y'})
        CL.sort = 0; CL.sb(); c.tick() CL.sort = 1; c.tick() CL.sort = 0; c.tick()
        eq(c.sort(), 'custom')
        cs.now = cs.now + EquipPage.TOP_SETTLE + 0.01
        CR.sel = {id = 'custom:x', fit = 'x', slot = 'FullOutfit'}; c.tick()
        eq(c.key('right'), true) eq(opened(cs)[2], 'x')
        eq(c.pad('refresh'), true)
        eq(c.sort(), 'custom', 'the Custom list again') same(map(cs.wears[#cs.wears]), {FullOutfit = 'x'}, 'worn')
        same(CR.marked, {'FullOutfit', 'x'}, 'its worn mark')
        cs.top_n = 1; c.tick()
        eq(c.sort(), 'custom', 'the Y of the Apply: no sort step')
        cs.now = cs.now + EquipPage.DROP + 0.01; cs.top_n = 1; c.tick()
        eq(c.sort(), 'stock', 'a later Y steps the sort again')
    end,
    -- SB's salon tile under the cursor is matched to its hair fit once a read (cur), not each frame.
    a_salon_tile_is_matched_once_a_read = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, S = make({})
        L.kind = nil; S.up = true
        local reads = 0
        S.tile = setmetatable({}, {__index = function(_, k) if k == 'ItemAlias' then reads = reads + 1; return 'HR_None' end end})
        s.now = 1; p.tick()
        local first = reads
        for i = 1, 8 do s.now = 1 + i * 0.01; p.tick() end
        EquipPage.TICK = tick
        ok(first >= 1, 'read at the list read')
        eq(reads, first, 'the frames between: no read')
    end,
    -- In the Hair Salon, Right walks the grid (it is not Colour & options). Y / F (refresh) opens options.
    -- The pad's left and right are not swallowed, so SB can move the grid too.
    salon_arrows_walk_the_grid_and_y_opens_options = function()
        local p, s, L, S = make({FullOutfit = 'x'})
        L.kind = nil; S.up = true
        S.sel = row('pack:h2'); p.tick()
        local function has(label, icon, key)
            for _, h in ipairs(s.hint_line or {}) do
                if h[1] == label and h[2] == icon and h.id == 'colour' and h.key == key then return true end
            end
        end
        ok(has('Colour & options', 'None', 'F'), 'the keyboard salon hint: the F key icon')
        s.pad_dev = true; p.tick()
        ok(has('Colour & options', 'UI_FaceButton_Top'), "the pad salon hint: SB's Triangle glyph, no name as text")
        eq(p.key('right'), true) same(S.steps, {'right'}) eq(p.showing(), false, 'Right does not open options')
        eq(p.key('left'), true) eq(p.pad('left'), false, 'the pad\'s Left is SB\'s') eq(p.pad('right'), false)
        eq(p.key('refresh'), true) eq(p.showing(), true)
        s.held = 0; p.tick(); s.held = 3; p.tick()
        eq(#s.opens, 1, 'D-pad Right does not open options in the salon')
    end,
    camera_mode_then_a_region_page_keeps_the_page_hold = function()
        local c = fake_cam()
        local p, s, L, _, _, B = make({}, nil, {cam = c})
        L.kind = nil; s.W.inven.vis = 1; p.tick()
        p.key('cam_mode') eq(c.on, true, 'the camera works on the grid') eq(held(s), 1)
        B.focus_id = 'head'; p.tick()
        eq(p.pad('select'), true) p.tick()
        eq(c.on, true, 'the camera works on the region page too') eq(held(s), 1, 'the page keeps its hold')
        eq(p.pad('back'), true) eq(c.on, false, 'B leaves the camera mode first') eq(p.showing(), true)
        eq(held(s), 1, 'the page keeps its hold')
    end,
    -- Game check of 70c7d235: in Custom only 'Sort: Custom' showed; the camera hint, the Colour & options hint and SB's
    -- tab strip and hint bar were gone. In Custom the camera works (C, cam_mode) and a highlighted custom outfit opens
    -- its Colour and options page by D-pad Right, the Right arrow and a click on its hint, as on SB's list. The page
    -- hides SB's list frame, tab strip and hint bar under it; its back gives them back and opens the Custom list again.
    custom_has_the_camera_and_colour_by_pad_key_and_mouse = function()
        local function hint(s, id, text)
            for _, h in ipairs(s.hint_line or {}) do
                if (id and h.id == id) or (text and tostring(h[1]):find(text, 1, true)) then return true end
            end
            return false
        end
        for _, how in ipairs({'pad', 'key', 'hint'}) do
            local c = fake_cam()
            local p, s, L, _, _, _, R = make({}, nil, {cam = c})
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom', how) eq(s.W.main.vis, 4, how .. ": SB's tab strip shown")
            R.sel = {id = 'custom:x', fit = 'x', slot = 'FullOutfit'}
            p.tick()
            ok(hint(s, nil, 'Camera'), how .. ': the camera hint') ok(hint(s, 'colour'), how .. ': the Colour hint')
            ok(hint(s, nil, 'Sort: Custom'), how .. ': the sort hint')
            if how == 'pad' then s.held = 0; p.tick(); s.held = 3; p.tick()
            elseif how == 'key' then eq(p.key('right'), true)
            else s.hint_hover = 'colour'; eq(p.click('left'), true) end
            local o = opened(s)
            eq(o and o[1], 'open_outfit', how) eq(o[2], 'x', how .. ': the outfit')
            eq(s.W.inven.vis, HIDDEN, how .. ": SB's list frame hidden under the page")
            eq(s.W.main.vis, HIDDEN, how .. ": SB's tab strip hidden under the page") eq(R.up, false)
            eq(p.pad('back'), true)
            eq(p.sort(), 'custom', how .. ': still Custom') eq(R.up, true, how .. ': the Custom list again')
            same(ids_of(R.rows), {'custom:x', 'custom:y'}, how .. ': its rows')
            eq(s.W.inven.vis, 4, how) eq(s.W.main.vis, 4, how) eq(s.W.lv.vis, HIDDEN, how .. ": SB's ListView hidden")
            -- The camera: C (cam_mode) turns it on and off; its keys take right in camera mode.
            eq(p.key('cam_mode'), true) eq(c.on, true, how .. ': the camera works in Custom') eq(held(s), 1)
            eq(p.key('right'), true) same(c.words, {'light_right'}, how .. ': right moves the light, no preset step')
            eq(p.key('back'), true) eq(c.on, false, how .. ': back leaves the camera') eq(p.sort(), 'custom')
        end
    end,
    -- Game check of 28aab25a: on the Colour page opened from a Custom row SB's detail panel (its title and text) drew
    -- over the page. It is Hidden while the page shows (from the Custom list and from SB's list), given back on back.
    sbs_detail_panel_hides_under_the_colour_page = function()
        local p, s, L, _, _, _, R = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.sort(), 'custom')
        R.sel = {id = 'custom:x', fit = 'x', slot = 'FullOutfit'}; p.tick()
        s.W.detail.vis = 4 -- Shown by the region list's detail.
        eq(p.key('right'), true) eq(opened(s)[1], 'open_outfit')
        eq(s.W.detail.vis, HIDDEN, "SB's detail panel hidden under the page")
        eq(p.key('back'), true) eq(R.up, true)
        eq(s.W.detail.vis, 4, 'given back')
        -- From SB's list.
        p, s, L = make({})
        L.on('custom:x'); p.tick()
        eq(p.key('right'), true) eq(s.W.detail.vis, HIDDEN, "from SB's list too")
        eq(p.key('back'), true) eq(s.W.detail.vis, 0, 'given back')
    end,
    -- Game check of 28aab25a: back from the Colour page reopened the Custom list at row 1. It opens again on the
    -- outfit that opened the page.
    back_from_the_colour_page_keeps_the_custom_row = function()
        local p, s, L, _, _, _, R = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(R.at, nil, 'the first open: the first row')
        R.sel = {id = 'custom:y', fit = 'y', slot = 'FullOutfit'}; p.tick()
        eq(p.key('right'), true) eq(p.pad('back'), true)
        eq(R.up, true) eq(R.at, 'custom:y', 'the Custom list again on the outfit that opened the page')
    end,
    -- S3 (sweep of c972e17c): back from a Custom row's Colour & options page (Esc, B, a right click) must give the
    -- Custom list again on the same row, never close it too. One back: one level. A line once a Lua load says what the
    -- Custom list shows after that back (SB's ListView, our list, the sort and the label).
    back_from_the_colour_page_leaves_the_custom_list_open_by_pad_key_and_click = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, L, _, _, _, R = make({})
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            R.sel = {id = 'custom:y', fit = 'y', slot = 'FullOutfit'}; p.tick()
            eq(p.key('right'), true, how) eq(opened(s)[1], 'open_outfit', how)
            local closes = R.closes
            if how == 'pad' then eq(p.pad('back'), true)
            elseif how == 'key' then eq(p.key('back'), true)
            else eq(p.click('right'), true) end
            for _ = 1, 3 do s.now = s.now + 0.1; p.tick() end
            eq(p.sort(), 'custom', how .. ': still Custom') eq(R.up, true, how .. ': the Custom list again')
            eq(R.at, 'custom:y', how .. ': on the row that opened the page') eq(R.closes, closes, how .. ': not closed')
            eq(p.showing(), true, how) eq(s.W.lv.vis, HIDDEN, how .. ": SB's ListView hidden")
            local n = 0
            for _, l in ipairs(s.logs) do if l:find('equip: back to the Custom list from its page: ', 1, true) then n = n + 1 end end
            eq(n, 1, how .. ': the line once')
        end
    end,
    -- Game check of 70c7d235: SB's sort label showed SB's mode in Custom. The label is the one text of SB's list that
    -- SB's own sort step changed: it shows Custom and Stock under the closet's sorts, SB's own text after them.
    sbs_sort_label_shows_the_closet_sort = function()
        local p, s = make({}, nil, {real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom') eq(W.header.t, 'Nano Suit', 'the header is not the label')
        W.label.t = 'Default'; p.tick()
        eq(W.label.t, 'Custom', "again after SB's UpdateSort wrote it")
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock') eq(W.label.t, 'Stock')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil) eq(W.label.t, 'Default', "SB's own text back")
        -- Two texts changed by one sort step: no label, one line.
        p, s = make({}, nil, {real_list = function() return {} end})
        W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; W.header.t = 'Other'; p.tick()
        W.inven.SortIndex = 0; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'By Name', 'no label found: left as SB has it')
        local said = {}
        for _, l in ipairs(s.logs) do
            if l:find("equip: SB's sort step changed 2 texts of its list: the sort label not found", 1, true) then
                said[#said + 1] = l
            end
        end
        eq(#said, 1, 'one line')
        local names = {W.header:GetFullName(), W.label:GetFullName()}
        table.sort(names)
        local texts = {[W.header:GetFullName()] = "('Nano Suit' to 'Other')",
            [W.label:GetFullName()] = "('Default' to 'By Name')"}
        eq(said[1], ("equip: SB's sort step changed 2 texts of its list: the sort label not found: %s %s, %s %s")
            :format(names[1], texts[names[1]], names[2], texts[names[2]]), 'every candidate by full name and texts')
    end,
    -- Game check of 101205e5: each SB sort step changed 2 texts of its list, nothing learned before, and the label read
    -- Default in Custom and Stock. Over SB's full cycle the label is the one text back at its text for that SortIndex
    -- when the cycle wraps: it shows Custom. The other text is left alone.
    -- Measured in game (f_label 1.4-2.0 KB a pass under a closet sort): the label's full name is read at most once
    -- an EquipPage.LABEL_NAMED s; SB's write over it is still undone in the next frame.: in the next
    -- frame while input is recent (SB writes its label after its sort key), within List.QUIET s with none.
    sbs_sort_label_is_named_once_a_span = function()
        local p, s = make({}, nil, {real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom')
        local names, get = 0, W.label.GetFullName
        W.label.GetFullName = function(...) names = names + 1; return get(...) end
        for _ = 1, 40 do s.now = s.now + 0.009; p.tick() end
        ok(names <= math.ceil(40 * 0.009 / EquipPage.LABEL_NAMED) + 1, names .. ' full names in 40 frames')
        p.key('down') -- Input: SB's sort key, say.
        W.label.t = 'Default'; s.now = s.now + 0.009; p.tick()
        eq(W.label.t, 'Custom', "SB's write undone in the next frame")
        for _ = 1, 40 do s.now = s.now + 0.009; p.tick() end
        W.label.t = 'Default'
        for _ = 1, math.ceil(require('closet.equip.list').QUIET / 0.009) + 1 do s.now = s.now + 0.009; p.tick() end
        eq(W.label.t, 'Custom', "SB's write with no input undone within List.QUIET s")
    end,
    sbs_sort_label_is_the_text_back_when_the_cycle_wraps = function()
        local p, s = make({}, nil, {real_list = function() return {} end})
        local W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; W.header.t = 'B'; p.tick()
        W.inven.SortIndex = 2; W.label.t = 'By Stats'; W.header.t = 'C'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; W.header.t = 'D'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom', 'the label found and set to Custom')
        eq(W.header.t, 'D', 'the other text untouched')
        eq(count(s.logs, ("equip: SB's sort label: %s ('By Stats' to 'Default')"):format(W.label:GetFullName())), 1,
            'the label logged')
        -- Both texts back at their texts when the cycle wraps: no label, the one candidate line.
        p, s = make({}, nil, {real_list = function() return {} end})
        W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; W.header.t = 'B'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; W.header.t = 'Nano Suit'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Default', 'no label found: left as SB has it')
        local said = 0
        for _, l in ipairs(s.logs) do
            if l:find("equip: SB's sort step changed 2 texts of its list: the sort label not found: ", 1, true) then
                said = said + 1
            end
            ok(not l:find("equip: SB's sort label: ", 1, true), 'no label line')
        end
        eq(said, 1, 'one candidate line')
    end,
    -- Game log after 5f09eac1: SB's sort step changed Text_Sort and Text_Sort_ar, both 'Default' to 'By Name', and no
    -- label was found. Texts that all changed from one same text to one same text are all labels: each shows Custom
    -- and Stock, each gets SB's text back after. What was taken is logged once.
    sbs_two_sort_labels_with_one_text_both_show_the_closet_sort = function()
        local p, s = make({}, nil, {real_list = function() return {} end})
        local W = s.W
        local ar = F.text('Text_Sort_ar', 'Default')
        table.insert(W.list_root.children, ar)
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; ar.t = 'By Name'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; ar.t = 'Default'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom', 'the first label') eq(ar.t, 'Custom', 'the second label')
        eq(W.header.t, 'Nano Suit', 'the header is not a label')
        W.label.t = 'Default'; ar.t = 'Default'; p.tick()
        eq(W.label.t, 'Custom', "again after SB's UpdateSort") eq(ar.t, 'Custom', "again after SB's UpdateSort")
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock') eq(W.label.t, 'Stock') eq(ar.t, 'Stock')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), nil) eq(W.label.t, 'Default', "SB's text back") eq(ar.t, 'Default', "SB's text back")
        local names = {W.label:GetFullName(), ar:GetFullName()}
        table.sort(names)
        eq(count(s.logs, ("equip: SB's sort label: %s, %s ('Default' to 'By Name')"):format(names[1], names[2])), 1,
            'both logged once')
        for _, l in ipairs(s.logs) do ok(not l:find('the sort label not found', 1, true), 'no not-found line') end
    end,
    -- Two texts change on a later step: the label learned on an earlier step is kept.
    sbs_sort_label_learned_earlier_wins_over_a_second_text = function()
        local p, s = make({}, nil, {real_list = function() return {} end})
        local W = s.W
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; p.tick()
        W.inven.SortIndex = 2; W.label.t = 'By Stats'; W.header.t = 'Other'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; W.header.t = 'Nano Suit'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom') eq(W.header.t, 'Nano Suit', 'the header is not the label')
        for _, l in ipairs(s.logs) do
            ok(not l:find('the sort label not found', 1, true), 'no line: the label was known')
        end
    end,
    -- Game check of 28aab25a: SB's label read Default in Custom and Stock with no label line. SB's label inside a
    -- widget of SB's own (a UserWidget: its own WidgetTree, no panel children) is found through its tree, and what
    -- was found is logged once; a tree that raises is logged once.
    sbs_sort_label_inside_its_own_widget_is_found_and_logged = function()
        local p, s = make({}, nil, {real_list = function() return {} end})
        local W = s.W
        local inner = F.panel('Overlay_Sort')
        local sort = F.obj('WB_Common_Sort', {WidgetTree = F.obj('WidgetTree', {RootWidget = inner}),
            IsA = function() return false end})
        W.list_root.children = {W.header, sort, W.overlay}
        inner.children = {W.label}
        W.inven.SortIndex = 0; p.tick()
        W.inven.SortIndex = 1; W.label.t = 'By Name'; p.tick()
        W.inven.SortIndex = 2; W.label.t = 'By Stats'; p.tick()
        W.inven.SortIndex = 0; W.label.t = 'Default'; p.tick(); p.tick()
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom', 'the nested label shows Custom')
        local n = 0
        for _, l in ipairs(s.logs) do if l:find("equip: SB's sort label: ", 1, true) then n = n + 1 end end
        eq(n, 1, 'what was found logged once')
        ok(count(s.logs, ("equip: SB's sort label: %s ('Default' to 'By Name')"):format(W.label:GetFullName())) == 1,
            'its name and texts')
        -- A tree that raises: one line.
        p, s = make({}, nil, {real_list = function() return {} end})
        s.W.inven.WidgetTree = nil
        s.W.inven.SortIndex = 0; p.tick()
        s.W.inven.SortIndex = 1; p.tick(); s.W.inven.SortIndex = 2; p.tick()
        local m = 0
        for _, l in ipairs(s.logs) do if l:find("equip: SB's list texts not read: ", 1, true) then m = m + 1 end end
        eq(m, 1, 'the unread tree logged once')
    end,
    -- Schizo 1 Dec 2026: "it should only take one press": back on the Custom list alone (Esc, B, a right click)
    -- asks SB's own list close, so SB's grid comes in one press; SB's list is not focused for a second back. The
    -- Custom sort is kept for the list's next open. Without the native close SB's list gets the focus as before.
    back_on_the_custom_list_asks_sbs_list_close_by_pad_key_and_click = function()
        for _, how in ipairs({'pad', 'key', 'click'}) do
            local p, s, L, _, _, _, R = make({})
            local focused = 0
            s.W.lv.SetUserFocus = function() focused = focused + 1 end
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            eq(p.sort(), 'custom', how)
            s.close_answer = 'asked'
            focused = 0
            if how == 'pad' then eq(p.pad('back'), true)
            elseif how == 'key' then eq(p.key('back'), true)
            else eq(p.click('right'), true) end
            eq(s.list_closes, 1, how .. ': one ask') eq(R.up, false, how .. ': our list closed')
            eq(p.showing(), false, how) eq(p.sort(), nil, how) eq(focused, 0, how .. ": SB's list not focused")
            eq(count(s.logs, "equip: back on the Custom list: SB's list close asked; Custom kept for the list's next open"),
                1, how .. ': the line')
            -- An older DLL: SB's list as before, focused.
            p, s, L = make({})
            focused = 0
            s.W.lv.SetUserFocus = function() focused = focused + 1 end
            L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
            focused = 0
            eq(p.key('back'), true)
            eq(s.list_closes, 1) eq(p.sort(), nil) ok(focused >= 1, how .. ": no native close: SB's list focused")
        end
    end,
    -- Schizo 1 Dec 2026: "ideally it should remember what the sorting option was when you return". SB keeps one sort
    -- for its list (WB_Equip_Inven +0x3c0, kept by its refill FUN_141dc9810 when the slot has that mode): the closet's
    -- Custom or Stock comes back when the same list opens again after SB's grid; a list of another kind drops it, as
    -- does a sort chosen on the list.
    the_closet_sort_comes_back_when_its_list_opens_again = function()
        local function grid_then(p, s, L, kind)
            L.kind = nil; s.now = s.now + 0.1; p.tick()
            L.kind = kind; s.now = s.now + 0.1; p.tick()
        end
        -- Custom: back (one press), SB's grid, the Nano Suit list again: Custom again.
        local p, s, L, _, _, _, R = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        s.close_answer = 'asked'
        eq(p.key('back'), true) eq(p.sort(), nil)
        s.now = s.now + 0.1; p.tick() eq(p.sort(), nil, "SB's list still up a frame: no reopen")
        grid_then(p, s, L, 'suit')
        eq(p.sort(), 'custom', 'Custom again') same(R.opens, {'custom', 'custom'}) eq(s.tops[#s.tops], true)
        eq(count(s.logs, "equip: closet sort back at the list's open: custom (kept since the list closed)"), 1)
        -- Stock: SB's own back leaves the list, the list again: Stock again.
        p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        eq(p.sort(), 'stock')
        grid_then(p, s, L, 'suit')
        eq(p.sort(), 'stock', 'Stock again') eq(p.filter(), 'stock') eq(s.tops[#s.tops], true)
        -- Another kind's list between: dropped.
        p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        grid_then(p, s, L, 'earring')
        grid_then(p, s, L, 'suit')
        eq(p.sort(), nil, "Earrings between: SB's own sort")
        -- Lily's Clothes after the Nano Suit list: not carried.
        p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; p.tick()
        grid_then(p, s, L, 'lily')
        eq(p.sort(), nil, 'not carried to Lily')
        -- SB's own sort chosen after a back that left SB's list (no native close): that sort is kept, not Custom.
        p, s, L = make({})
        L.sort = 0; L.sb(); p.tick() L.sort = 1; p.tick() L.sort = 0; p.tick()
        eq(p.key('back'), true)
        L.sort = 1; s.now = s.now + 0.1; p.tick()
        grid_then(p, s, L, 'suit')
        eq(p.sort(), nil, "SB's By Name chosen last: no Custom")
    end,
    -- Between two list reads our tiles' focus is read only on a frame input may have moved it (a pad
    -- word, a key, a held key or pad bit, EquipPage.SENSE s after); with none, at the next list read (TICK).
    focus_is_read_after_input_or_at_the_list_read = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, _, _, B = make({})
        L.kind = nil
        s.W.inven.vis = 1
        s.now = 1; p.tick()
        s.now = 1 + EquipPage.SENSE + 0.01; p.tick() -- Quiet since: no read.
        local reads, focused = 0, B.focused
        B.focused = function() reads = reads + 1; return focused() end
        B.focus_id = 'head'
        B.seen = 0
        s.now = s.now + 0.01; p.tick()
        -- Review of 807ecca5: a focus move with no input (the left stick, a key tap under a frame) is seen by
        -- focus_seen at that frame: SB's Confirm is held before an Enter or A reaches our tile.
        eq(B.seen, 1, 'no input: the cheap read') eq(held(s), 3, 'moved with no input: held at once')
        eq(reads, 0, 'focused() not read at that frame')
        s.now = s.now + 0.01; p.tick()
        eq(reads, 1, 'the frame after the move reads all') eq(held(s), 3)
        B.focus_id = nil
        s.now = s.now + EquipPage.SENSE + 0.01; p.tick()
        -- The cheap read saw the move; the frame after it reads all, then quiet.
        s.now = s.now + EquipPage.SENSE + 0.01; p.tick()
        reads = 0
        s.now = s.now + 0.01; p.tick()
        eq(reads, 0, 'quiet: focused() not read') eq(held(s), 0)
        B.focus_id = 'head'
        p.pad('down') reads = 0 -- Its own read (on_button) aside.
        s.now = s.now + 0.01; p.tick()
        eq(reads, 1, 'read after a pad word') eq(held(s), 3, "our tile: SB's Confirm held")
        B.focus_id = nil
        s.now = s.now + 0.01; p.tick()
        eq(reads, 2, 'read again while input is recent') eq(held(s), 0)
        s.now = s.now + EquipPage.SENSE; p.tick() reads = 0
        B.focus_id = 'head'
        s.keys = 4; s.now = s.now + 0.01; p.tick() s.keys = 0
        eq(reads, 1, 'a held key reads it') eq(held(s), 3)
        B.focus_id = nil
        s.now = s.now + EquipPage.SENSE + 0.01; p.tick() -- The list read (TICK) reads it.
        eq(held(s), 0, 'the list read sees it')
        EquipPage.TICK = tick
    end,
    -- Measured in game (f_focus 3.4 KB a pass idle on the grid): with no input and the pointer still, the list
    -- reads (TICK) read our tiles' focus and hover once an EquipPage.IDLE s, not at each read; a pointer move reads
    -- the hover at the next list read. SB's list shown is still read at each list read.
    idle_list_reads_read_the_focus_and_hover_once_an_idle_window = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, _, _, B = make({})
        L.kind = nil
        s.W.inven.vis = 1
        s.mouse = {500, 700}
        s.now = 1; p.tick()
        s.now = 1 + EquipPage.SENSE + 0.01; p.tick()
        local focused, hovered, hovers, reads = B.focused, B.hovered, 0, 0
        B.focused = function() reads = reads + 1; return focused() end
        B.hovered = function() hovers = hovers + 1; return hovered() end
        local function step(secs) for _ = 1, math.floor(secs / 0.009) do s.now = s.now + 0.009; p.tick() end end
        step(3)
        ok(reads <= math.ceil(3 / EquipPage.IDLE) + 1, reads .. ' focus reads in 3 s idle')
        ok(hovers <= math.ceil(3 / EquipPage.IDLE) + 1, hovers .. ' hover reads in 3 s idle')
        hovers = 0
        B.hover_id = 'head'
        s.mouse = {520, 700}
        step(EquipPage.TICK + 0.01)
        eq(hovers, 1, 'a pointer move: the hover read at the next list read')
        s.W.inven.vis = 4
        step(EquipPage.TICK + 0.01)
        eq(B.hover_id, 'head')
        eq(count(s.logs, 'equip: grid hover read after a pointer move or once a 1 s'), 1)
        EquipPage.TICK = tick
    end,
    -- Measured in game (every grid read frame of each minute came 'from input or a wait', f_focus 0.9 KB a pass
    -- idle): coop_held answers 2 from a change of focus (an alt-tab, a click on another window) until a fresh D-pad
    -- press [R native/src/glue/tick.cpp coop_held]. That 2 is no hold: an idle grid with it reads our tiles' focus
    -- once an EquipPage.IDLE s, as with 0. A real hold (3) still reads at once.
    the_d_pad_not_read_answer_is_no_input = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, _, _, B = make({})
        L.kind = nil
        s.W.inven.vis = 1
        s.held = 2
        s.now = 1; p.tick()
        s.now = 1 + EquipPage.SENSE + 0.01; p.tick()
        local focused, reads = B.focused, 0
        B.focused = function() reads = reads + 1; return focused() end
        local function step(secs) for _ = 1, math.floor(secs / 0.009) do s.now = s.now + 0.009; p.tick() end end
        step(3)
        ok(reads <= math.ceil(3 / EquipPage.IDLE) + 1, reads .. ' focus reads in 3 s with coop_held 2')
        eq(count(s.logs, 'equip: coop_held 2 (no D-pad read since a change of focus) counts as no input'),
            1)
        reads = 0
        s.held = 3
        step(0.05)
        ok(reads >= 4, reads .. ' focus reads while D-pad Right is held')
        EquipPage.TICK = tick
    end,
    -- Measured in game (f_sb 0.7 KB a pass idle on the Nano Suit Custom page): under a region page with no input
    -- SB's list is read once an EquipPage.TICK s; shown again by SB it is Hidden within that.
    a_quiet_region_page_reads_sbs_list_once_a_tick = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, _, _, B, R = make({})
        L.kind = nil
        s.W.inven.vis = 1
        s.now = 1; p.tick()
        B.focus_id = 'head'; p.tick(); p.pad('select'); p.tick()
        eq(R.opens[#R.opens], 'head', 'the Head page')
        local function step(secs) for _ = 1, math.floor(secs / 0.009) do s.now = s.now + 0.009; p.tick() end end
        local lv = s.W.lv
        local vis, reads = lv.IsVisible, 0
        local good, why = pcall(function()
            step(EquipPage.SENSE + 0.05)
            lv.IsVisible = function(...) reads = reads + 1; return vis(...) end
            step(3)
            ok(reads <= math.ceil(3 / EquipPage.TICK) + 2, reads .. " reads of SB's list in 3 s with no input")
            lv.vis = 0 -- SB showed its list again.
            step(EquipPage.TICK + 0.02)
            eq(lv.vis, 2, 'Hidden again within a TICK')
            eq(count(s.logs, "equip: SB's list under a closet page read once a TICK with no input"), 1)
        end)
        lv.IsVisible = vis
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    -- Measured in game (f_focus 0.5 KB a pass on the idle Drone list): while SB's list shows, the frames between
    -- the list reads do not ask our tiles' focus; on the grid they do.
    no_tile_focus_read_between_reads_while_sbs_list_shows = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s, L, _, _, B = make({})
        L.kind = 'suit'
        s.W.inven.vis = 4
        s.now = 1; p.tick()
        local function step(secs) for _ = 1, math.floor(secs / 0.009) do s.now = s.now + 0.009; p.tick() end end
        local good, why = pcall(function()
            step(EquipPage.SENSE + 0.05)
            B.seen = 0
            step(3)
            eq(B.seen, 0, "no focus_seen while SB's list shows")
            eq(count(s.logs, "equip: our tiles' focus not read between list reads while SB's list shows"),
                1)
            L.kind = nil
            s.W.inven.vis = 1 -- SB's list closed: the grid.
            step(0.5)
            ok(B.seen > 10, B.seen .. ' focus_seen on the grid')
        end)
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    -- Measured in game (equip/frame made 16 KB of garbage a pass idle on SB's Exterior grid, the top allocator,
    -- while the plain-table fakes made none): idle on the grid over engine-like objects (fakes.lua F.engine), with six
    -- tiles of ours with their inner buttons, SB's list closed and SB's sort label learned, the frame part of a pass
    -- (its f_* sub-laps) allocates under 0.5 KB.
    -- (f_focus 0.275 KB a frame with our tile focused, 0.157 before; 1.2 KB a
    -- pass idle on the top screen with our Presets tile focused): an idle grid frame with our tile focused. Each lap
    -- named is bounded (the next game check sees the same names).
    -- With the focus on a widget inside our tile (HasFocusedDescendants), the tile
    -- asks that call first: one engine call a frame, not two (f_focus 0.297 KB a frame here before, 0.157 after).
    an_idle_grid_frame_with_our_tile_focused_allocates_little = function()
        local Buttons = require('closet.equip.buttons')
        local tick, spread = EquipPage.TICK, Buttons.SPREAD
        EquipPage.TICK, Buttons.SPREAD = 0.1, false
        local good, why = pcall(function()
          for _, inside in ipairs({false, true}) do
            local laps, last = {}, 0
            local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
            local p, s = make({}, nil, {engine = true, real_buttons = {'presets', 'head', 'torso', 'arms', 'hips', 'legs'},
                lap = lap, real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
            local W = s.W
            local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
            W.inven.vis = 1 -- SB's grid: its list closed.
            step(50)
            local tile = nil
            for _, r in ipairs(W.main.VerticalBox_0.children) do
                if not tile and r:GetFName() == 'HorizontalBox' then tile = r.children[1] end
            end
            ok(tile, 'our first tile built')
            W.focused = nil
            if inside then tile.children = {F.panel('Inner')}; tile.children[1].focus = true else tile.focus = true end
            step(math.ceil(EquipPage.SENSE / 0.009) + 50)
            local n = 220
            collectgarbage('collect') collectgarbage('stop')
            for k in pairs(laps) do laps[k] = 0 end
            last = collectgarbage('count')
            step(n)
            collectgarbage('restart')
            -- f_focus: one engine call a frame stays (focus_seen asks our focused tile: a focus move no input showed
            -- is seen at once), about 0.14 KB in these fakes; the reads once an EquipPage.IDLE s.
            -- f_tile: SB's detail panel on our tile written again once a List.QUIET s (SB's refill writes over it).
            for k, most in pairs({f_focus = 0.2, f_tile = 0.07, f_reads = 0.02, f_sb = 0.02, f_cam = 0.02}) do
                ok(laps[k], 'the ' .. k .. ' lap')
                ok(laps[k] / n < most, ('%s%s %.3f KB a frame'):format(inside and 'inside: ' or '', k, laps[k] / n))
            end
          end
        end)
        EquipPage.TICK, Buttons.SPREAD = tick, spread
        if not good then error(why, 0) end
    end,
    -- Measured in game (top screen 1.2 KB a pass idle, f_focus 0.5 with SB's tile focused): between the reads SB's
    -- tile that held the keys' focus is asked first, one engine call a frame while it keeps it; our rows are read once
    -- it lost it. A move onto our tile with no input is still seen at the next frame.
    an_idle_grid_frame_with_sbs_tile_focused_asks_that_tile_only = function()
        local Buttons = require('closet.equip.buttons')
        local tick, spread = EquipPage.TICK, Buttons.SPREAD
        EquipPage.TICK, Buttons.SPREAD = 0.1, false
        local good, why = pcall(function()
            local laps, last = {}, 0
            local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
            local ids = {'presets', 'head', 'torso', 'arms', 'hips', 'legs', 'feet', 'body'}
            local c = fake_cam()
            c.tops = 0
            function c.top_view(v) if v ~= false then c.tops = c.tops + 1 end end
            local p, s = make({}, nil, {engine = true, real_buttons = ids, lap = lap, cam = c,
                real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
            local W = s.W
            local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
            W.inven.vis = 1 -- SB's grid: its list closed.
            W.focused = 3 -- SB's Earring tile holds the keys' focus.
            step(math.ceil(EquipPage.SENSE / 0.009) + 50)
            local asks = 0
            local rows = {}
            for _, r in ipairs(W.main.VerticalBox_0.children) do
                if r:GetFName() == 'HorizontalBox' then
                    rows[#rows + 1] = r
                    local has = r.HasFocusedDescendants
                    r.HasFocusedDescendants = function(...) asks = asks + 1; return has(...) end
                end
            end
            ok(#rows >= 4, 'our rows built: ' .. #rows)
            local n = 220
            collectgarbage('collect') collectgarbage('stop')
            for k in pairs(laps) do laps[k] = 0 end
            last = collectgarbage('count')
            step(n)
            collectgarbage('restart')
            ok(asks <= 2 * math.ceil(n * 0.009 / EquipPage.IDLE) * #rows + #rows, asks .. ' row reads in ' .. n .. ' frames')
            -- One engine call a frame: about 0.15 KB in these fakes (880 row reads in 220 frames before).
            ok(laps.f_focus / n < 0.2, ('f_focus %.3f KB a frame'):format(laps.f_focus / n))
            ok(count(s.logs, "equip buttons: SB's focused tile asked first, no row read while it keeps the focus")
                == 1, 'one line')
            -- A move onto our Presets tile with no input (a stick tap under a frame): seen at the next frame (the
            -- top view follows the focus).
            W.focused = nil
            rows[1].children[1].focus = true
            local tops = c.tops
            step(1)
            eq(c.tops, tops + 1, 'the move onto our tile seen at the next frame')
        end)
        EquipPage.TICK, Buttons.SPREAD = tick, spread
        if not good then error(why, 0) end
    end,
    an_idle_grid_frame_allocates_under_half_a_kb = function()
        local Buttons = require('closet.equip.buttons')
        local tick, spread = EquipPage.TICK, Buttons.SPREAD
        EquipPage.TICK, Buttons.SPREAD = 0.1, false
        local laps, last = {}, 0
        local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
        local ids = {'presets', 'head', 'torso', 'arms', 'hips', 'legs'}
        -- The real hint line (closet/equip/hints.lua) over SB's indicator class, on the page's clock.
        local Parts, Hints = require('ui.kit.parts'), require('closet.equip.hints')
        F.paths[Parts.CLASS.hint] = F.class('WB_Common_IndicatorBtnDefault', function(w)
            function w:SetText(t) self.text = t end
            function w:SetResourceAction(a) self.icon = a end
            function w:SetResourceAction2(a) self.icon2 = a end
            function w:SetButtonClickable(b) self.clickable = b end
            function w:IsHovered() return false end
            function w:GetDesiredSize() return {X = 200, Y = 60} end
        end)
        local s
        local hints = Hints.new({master = function() return s.master end, controller = function() return PC end,
            sb_bar = function() return 0 end, clock = function() return s.now end,
            key_texture = function() return nil end})
        local p
        p, s = make({}, nil, {engine = true, real_buttons = ids, lap = lap, hints = hints,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n)
            for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end
        end
        -- SB's sort label learned on the Nano Suit list, then SB's own sort again.
        W.inven.SortIndex = 0; step(12)
        W.inven.SortIndex = 1; W.label.t = 'By Name'; step(12)
        W.inven.SortIndex = 0; W.label.t = 'Default'; step(24)
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom')
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; step(12)
        s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; step(12)
        eq(p.sort(), nil) eq(W.label.t, 'Default')
        -- SB's grid: its list closed (WB_Equip_Inven Collapsed), our six tiles built.
        W.inven.vis = 1
        step(50)
        local made = 0
        for _, c in ipairs(W.main.VerticalBox_0.children) do made = made + #(rawget(c, 'children') or {}) end
        ok(made >= 6, 'our tiles built: ' .. made)
        local n = 220
        collectgarbage('collect') collectgarbage('stop')
        for k in pairs(laps) do laps[k] = 0 end
        last = collectgarbage('count')
        step(n)
        local kb = 0
        for k, v in pairs(laps) do if k:find('^f_') then kb = kb + v end end
        kb = kb / n
        -- Each sub-lap of the frame is timed on its own (the next game check names the allocator).
        for _, k in ipairs({'f_sb', 'f_rd_in', 'f_reads', 'f_cam', 'f_focus', 'f_tile', 'f_top', 'f_line', 'f_label', 'f_input',
            'f_send'}) do ok(laps[k], 'the ' .. k .. ' lap') end
        eq(laps.frame, nil, 'no frame lap left')
        collectgarbage('restart')
        EquipPage.TICK, Buttons.SPREAD = tick, spread
        ok(kb < 0.5, ('%.3f KB a frame'):format(kb))
        -- Measured in game (f_focus 0.9 and list 0.5 KB a pass idle): our tiles' focus is read through our rows
        -- while SB's tile holds it (0.28 KB a frame here before), SB's list widgets are kept (0.13 before), the
        -- detail panel is read again once a List.QUIET s (0.04 before), SB's list frame is kept by the menu's address
        -- (f_reads 0.024 before).
        for k, most in pairs({f_focus = 0.2, list = 0.05, f_tile = 0.02, f_reads = 0.02}) do
            ok(laps[k] / n < most, ('%s %.3f KB a frame'):format(k, laps[k] / n))
        end
        -- Measured in game (hints 0.2 KB a pass idle, equip 3.8 in all): the real hint line rests. The whole
        -- equip pass (every lap) stays under 0.5 KB. The studio, the dress and the world Lily have their own bounds
        -- (studio_test, dress_test, comrade_world_test); wiring_test bounds the closet pass's other parts.
        ok(hints.shown(), 'a hint line shown')
        ok((laps.hints or 0) / n < 0.02, ('hints %.3f KB a frame'):format((laps.hints or 0) / n))
        local all = 0
        for _, v in pairs(laps) do all = all + v end
        ok(all / n < 0.5, ('the equip pass %.3f KB a frame'):format(all / n))
    end,
    -- Measured in game (list 55 ms on the sort step, f_focus 23 ms): over a clock that charges each logged engine
    -- call (Create 7 ms as closet/equip/buttons_test.lua guesses, any other 0.1 ms), with the real list and buttons
    -- over engine-like objects, every pass of the Custom sort step, SB's sort again and the idle grid after it (the
    -- focus and hover part included) stays under 16 ms.
    a_sort_step_and_the_focus_stay_under_16_ms_a_pass = function()
        local Buttons, List = require('closet.equip.buttons'), require('closet.equip.list')
        local tick, spread, lclock = EquipPage.TICK, Buttons.SPREAD, List.clock
        EquipPage.TICK, Buttons.SPREAD = 0.1, true
        local calls = F.calls
        local s
        local laps, worst, at = {}, 0, nil
        local good, why = pcall(function()
            local ids = {'presets', 'head', 'torso', 'arms', 'hips', 'legs'}
            local rows = {}
            for i = 1, 238 do rows[i] = {id = 'custom:' .. i, fit = 'f' .. i, text = 'Row ' .. i} end
            local p
            p, s = make({}, nil, {engine = true, real_buttons = ids, lap = function(name) laps[name] = true end,
                real_list = function() return rows end})
            List.clock = function() return s.now end
            F.calls = setmetatable({}, {__newindex = function(t, k, v)
                rawset(t, k, v); s.now = s.now + (v == 'Create' and 0.007 or 0.0001)
            end})
            local W = s.W
            local function step(n, what)
                for _ = 1, n do
                    s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009
                    local t0 = s.now
                    p.tick()
                    if s.now - t0 > worst then worst, at = s.now - t0, what end
                end
            end
            step(40, 'the first show')
            W.inven.SortIndex = 0; step(12, "SB's list")
            W.inven.SortIndex = 1; W.label.t = 'By Name'; step(12, "SB's sort")
            W.inven.SortIndex = 0; W.label.t = 'Default'; step(24, 'the Custom sort step')
            eq(p.sort(), 'custom')
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; step(12, 'the stock sort step')
            s.top_n = 1; s.now = s.now + EquipPage.TOP_SETTLE + 0.01; step(12, "SB's sort again")
            W.inven.vis = 1
            step(60, 'the idle grid')
        end)
        F.calls = calls
        EquipPage.TICK, Buttons.SPREAD, List.clock = tick, spread, lclock
        ok(good, why)
        ok(laps.f_focus and laps.list, 'the focus and list parts ran')
        ok(worst < 0.016, ('%s: a pass took %.1f ms'):format(tostring(at), worst * 1000))
    end,
    -- Measured in game (f_send 0.5 KB, l_hover and read 0.3 KB a pass on the idle Drone list): on SB's list with
    -- our row selected and no input, the hold's level keeps the list's last read of the selection, the reads keep the
    -- hover; a Down reads them again.
    -- A move then a press (pad, keys or a click) before the next list tick reads
    -- the row under the cursor now, not the last still tick's: idle on our row Y, then Up (or the mouse) onto SB's
    -- row and the press with no list tick between wears nothing.
    a_press_after_a_move_reads_the_row_under_the_cursor_now = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local good, why = pcall(function()
            for _, how in ipairs({'pad', 'key', 'mouse'}) do
                local p, s = make({}, nil, {engine = true,
                    real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
                local W = s.W
                local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
                s.mouse = {10, 10}
                W.inven.SortIndex = 0
                step(12)
                eq(#W.lv.items, 9, how .. ": our row after SB's 8")
                if how == 'mouse' then W.lv.hover(8); s.mouse = {20, 20} else W.lv.select(8); p[how]('down') end
                step(math.ceil(EquipPage.SENSE / 0.009) + 24) -- Still list ticks on our row.
                s.pass = nil -- The binds run outside a closet pass (closet/wiring.lua's pass()).
                local worn = #s.wears
                if how == 'mouse' then
                    W.lv.hover(7); s.mouse = {20, 10}
                    p.click('left')
                else
                    W.lv.select(7); p[how]('up')
                    p[how]('select')
                end
                eq(#s.wears, worn, how .. ": SB's row under the cursor: nothing of ours worn")
                if how == 'mouse' then
                    W.lv.hover(8); s.mouse = {20, 20}
                    p.click('left'); p.click('left')
                else
                    W.lv.select(8); p[how]('down')
                    p[how]('select')
                end
                eq(#s.wears, worn + 1, how .. ': back on our row: it is worn')
            end
        end)
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    an_idle_list_reads_no_selection_each_frame = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s = make({}, nil, {engine = true,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
        W.inven.SortIndex = 0
        step(12)
        eq(#W.lv.items, 9, "our row after SB's 8")
        W.lv.select(8); p.pad('down')
        step(math.ceil(EquipPage.SENSE / 0.009) + 12)
        eq(held(s), 3, "our row: SB's Confirm held")
        local get, sels = W.lv.BP_GetSelectedItem, 0
        W.lv.BP_GetSelectedItem = function(...) sels = sels + 1; return get(...) end
        local good, why = pcall(function()
            step(math.floor(3 / 0.009))
            ok(sels <= 2, sels .. ' selection reads in 3 s idle')
            eq(held(s), 3, 'still held')
            W.lv.select(7); p.pad('up') -- SB's row.
            step(12)
            eq(held(s), 0, "SB's row: SB's Confirm is SB's")
        end)
        W.lv.BP_GetSelectedItem = get
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    -- Measured in game (f_line 0.5 KB a pass idle while a closet sort is on): the sort hint's text is formatted
    -- once a change, not each frame.
    an_idle_frame_with_a_closet_sort_formats_no_hint = function()
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local laps, last = {}, 0
        local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
        local p, s = make({}, nil, {engine = true, lap = lap,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n)
            for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end
        end
        W.inven.SortIndex = 0; step(12)
        W.inven.SortIndex = 1; W.label.t = 'By Name'; step(12)
        W.inven.SortIndex = 0; W.label.t = 'Default'; step(24)
        eq(p.sort(), 'custom')
        local format, n = string.format, 0
        string.format = function(...) n = n + 1; return format(...) end
        step(40)
        string.format = format
        EquipPage.TICK = tick
        eq(n, 0, 'no format in 40 idle frames')
    end,
    -- Measured in game (f_sb 2.4 KB a pass idle on the Earrings Custom page): the menu the Custom sort pinned is
    -- named at most once a List.NAMED s, SB's list frame and ListView read through its fields once a List.QUIET s.
    an_idle_custom_sort_names_its_menu_once_a_span = function()
        local List = require('closet.equip.list')
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s = make({}, nil, {engine = true,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
        W.inven.SortIndex = 0; step(12)
        W.inven.SortIndex = 1; W.label.t = 'By Name'; step(12)
        W.inven.SortIndex = 0; W.label.t = 'Default'; step(24)
        eq(p.sort(), 'custom') eq(p.showing(), true, 'the Custom sort page')
        local get, names = W.master.GetFullName, 0
        W.master.GetFullName = function(...) names = names + 1; return get(...) end
        local set = W.master.WB_Equip_Set
        local reads = 0
        W.master.WB_Equip_Set = nil
        setmetatable(W.master, {__index = function(_, k)
            if k == 'WB_Equip_Set' then reads = reads + 1; return set end
        end})
        local good, why = pcall(function()
            step(math.floor(3 / 0.009))
            ok(names <= math.ceil(3 / List.NAMED) + 2, names .. ' full names of the menu in 3 s')
            ok(reads <= 3 * math.ceil(3 / List.QUIET) + 6, reads .. ' WB_Equip_Set reads in 3 s')
        end)
        setmetatable(W.master, nil)
        W.master.WB_Equip_Set = set
        EquipPage.TICK = tick
        if not good then error(why, 0) end
    end,
    -- Measured in game (f_label 1.0 KB a pass idle under a closet sort): with no input SB's sort label is read once
    -- a List.QUIET s, not each frame; SB's own text written back is ours again within List.QUIET s.
    an_idle_closet_sort_reads_its_label_once_a_quiet = function()
        local QUIET = require('closet.equip.list').QUIET
        local tick = EquipPage.TICK
        EquipPage.TICK = 0.1
        local p, s = make({}, nil, {engine = true,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n) for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end end
        W.inven.SortIndex = 0; step(12)
        W.inven.SortIndex = 1; W.label.t = 'By Name'; step(12)
        W.inven.SortIndex = 0; W.label.t = 'Default'; step(24)
        eq(p.sort(), 'custom') eq(W.label.t, 'Custom')
        step(math.ceil(EquipPage.SENSE / 0.009) + 1) -- The sort step's input window ends.
        local get, reads = W.label.GetText, 0
        W.label.GetText = function(...) reads = reads + 1; return get(...) end
        step(math.floor(3 / 0.009))
        ok(reads <= 2 * math.ceil(3 / QUIET) + 2, reads .. ' label reads in 3 s idle')
        W.label.t = 'Default' -- SB's UpdateSort wrote its own text back.
        step(math.ceil(QUIET / 0.009) + 1)
        eq(W.label.t, 'Custom', 'ours again within List.QUIET s')
        EquipPage.TICK = tick
    end,
    -- Measured in game (equip 3.8 KB a pass idle before the Hair Salon, 13.2 after; f_focus 0.9 -> 5.8, f_tile
    -- 0.4 -> 4.4): the left click that opens the Salon finds none of our buttons and left `clicked` set for good, so
    -- every frame read the focus, the hover and the detail panel. After that click and a new master, an idle grid frame
    -- allocates no more than before, and reads no focus or hover between the reads.
    an_idle_frame_after_a_stray_click_and_a_new_master_allocates_as_before = function()
        local Buttons = require('closet.equip.buttons')
        local tick, spread = EquipPage.TICK, Buttons.SPREAD
        EquipPage.TICK, Buttons.SPREAD = 0.1, false
        local laps, last = {}, 0
        local function lap(name) local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now end
        local ids = {'presets', 'head', 'torso', 'arms', 'hips', 'legs'}
        local p, s = make({}, nil, {engine = true, real_buttons = ids, lap = lap,
            real_list = function() return {{id = 'custom:y', fit = 'y', text = 'Y'}} end})
        local W = s.W
        local function step(n)
            for _ = 1, n do s.pass = (s.pass or 0) + 1; s.now = s.now + 0.009; p.tick() end
        end
        W.inven.vis = 1
        step(50)
        local function measure()
            local n = 220
            collectgarbage('collect') collectgarbage('stop')
            for k in pairs(laps) do laps[k] = 0 end
            last = collectgarbage('count')
            step(n)
            local kb = 0
            for k, v in pairs(laps) do if k:find('^f_') then kb = kb + v end end
            collectgarbage('restart')
            return kb / n
        end
        local before = measure()
        eq(p.click('left'), false, 'a click on none of our buttons opens nothing')
        -- SB builds a new WB_GameMenu_Master (back from the Hair Salon): a new address and full name.
        local at = W.master.GetAddress() + 100000
        W.master.GetAddress = function() return at end
        W.master.GetFullName = function() return 'WB_GameMenu_Master_C /Engine/Transient.WB_GameMenu_Master_C_2' end
        step(math.ceil((EquipPage.CLICK_FOCUS + 3 * EquipPage.TICK) / 0.009))
        local after = measure()
        EquipPage.TICK, Buttons.SPREAD = tick, spread
        ok(after <= before + 0.05, ('%.3f KB a frame after, %.3f before'):format(after, before))
    end,
    -- Measured in game (f_input 2.1 KB a pass idle on the Presets Delete Yes/No page): on a real online page with
    -- the pointer still, the kit ticks (its hover test Page.under and its draw) once an EquipPage.STILL s, not each
    -- frame. The pointer is read once a pass. A pointer move reaches the kit's hover test in the same frame.
    an_idle_closet_page_frame_allocates_under_a_tenth_of_a_kb = function()
        local Page = require('ui.kit.online_page')
        local find, construct, under = StaticFindObject, StaticConstructObject, Page.under
        StaticFindObject = function(path) if path:find('^/Script/UMG%.') then return any(path) end return find(path) end
        StaticConstructObject = function() return any('widget') end
        local unders = 0
        Page.under = function(...) unders = unders + 1; return under(...) end
        local good, why = pcall(function()
            local laps, last = {}, 0
            local function lap(name)
                local now = collectgarbage('count'); laps[name] = (laps[name] or 0) + now - last; last = now
            end
            local p, s, L = make({}, true, {engine = true, lap = lap})
            s.mouse = {500, 700}
            L.on('clear_thumbs'); p.tick()
            eq(p.pad('select'), true) eq(p.showing(), true)
            local function step(n) for _ = 1, n do s.now = s.now + 0.009; p.tick() end end
            step(40)
            -- A Yes/No page has no slider: no pad level read for a held direction.
            local levels = 0
            s.levels = setmetatable({}, {__len = function() levels = levels + 1; return 0 end})
            step(5)
            eq(levels, 0, 'no pad level read on a Yes/No page')
            s.levels = nil
            local n = 220
            unders = 0
            collectgarbage('collect') collectgarbage('stop')
            for k in pairs(laps) do laps[k] = 0 end
            last = collectgarbage('count')
            step(n)
            collectgarbage('restart')
            ok((laps.f_input or 0) / n < 0.1, ('f_input %.3f KB a frame'):format((laps.f_input or 0) / n))
            ok(unders <= math.ceil(n * 0.009 / EquipPage.STILL) + 1, unders .. ' hover tests in ' .. n .. ' frames')
            unders = 0
            s.mouse = {520, 700}
            s.now = s.now + 0.009; p.tick()
            eq(unders, 1, 'a pointer move: the hover test in that frame')
            eq(p.showing(), true)
        end)
        StaticFindObject, StaticConstructObject, Page.under = find, construct, under
        if not good then error(why, 0) end
    end,
    -- Named to run last: every pad line the checks above showed (ps_read).
    zz_every_pad_hint_says_playstation = function()
        ok(PS_SEEN > 20, 'pad lines read: ' .. PS_SEEN)
        eq(#PS_BAD, 0, 'hints with an action no PlayStation texture is drawn for, or a button name as text: ' .. table.concat(PS_BAD, '; '))
    end,
})
