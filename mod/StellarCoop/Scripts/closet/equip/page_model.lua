-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the model of its sub-pages for ui/kit/online_page.lua (o.model). Pure Lua,
-- no engine call. One page at a time, opened by closet/equip/page.lua (its stack):
--   open_outfit(fit, look): Global colours (each role of closet/colour.lua a rolling On/Off row, then its R, G and B
--     sliders in 0-255 while it is on), then closet/ui/model.lua's options(fit) rows by section (the outfit's name over
--     its variant row, each section under its name, a piece's controls below it once select opened them), then Reset
--     this outfit. options gets the slots look wears of fit: a fit worn as pieces lists no toggle rows. A section
--     row turns every toggle off, or back to the pack's defaults when all are off; a piece's row flips its toggle.
--     look is the preview look (the worn choices with fit): shown on the studio at the open and at each change.
--     fit nil (an SB suit, an outfit with no options): Global colours only; with look nil the studio keeps SB's
--     preview (no show call). who a comrade's kind ('lily', 'adam', 'drone'): that comrade's page, its fit previewed
--     on the studio's comrade (studio.comrade), never on EVE, its Global colours its own palette.
--   open_preset(n): a preset's page over the Presets list: Load (presets.wear, every page closes), Overwrite with
--     current look (a Yes/No page first), Rename (the name page), Delete (a Yes/No page first).
--   open_name(n): 12 rolling places of PageModel.CHARS from the preset's label (cut to 12), then Save.
--   open_confirm(what): Yes, No. what: 'reset' (every layer off; a dress.off that raises stops it with one line),
--     'clear' (the preview pictures: its refusal logged, Busy told while pictures are made), {delete=n} (every page
--     closes), {overwrite=n} (presets.overwrite, then back to the preset's page).
--   open_shape(): the Body region's Shape page: one slider per closet/shape.lua row (0-100 %), each change a
--     shape.step then the worn look on the studio.
-- region_rows(id): the rows of a region's page (closet/equip/region_list.lua, SB's list style), pure: per slot of the
--   region (closet/equip/buttons.lua's Buttons.slots: Head without hair and earring) that slot's closet/ui/model.lua
--   tiles, no header row (SB's list draws one as a selected blank row): None {id='none:<slot>', text='<slot name>:
--   None' (closet.options.named), none=true, slot, worn, line=closet.tabs.<region>} first, then each piece
--   {id='<slot>:<fit>', text, icon, slot, fit, worn, line='<slot name>: <pack>'}. Body ends with a Shape row
--   {id='shape', action='shape'} while shape.rows() is not empty: the
--   mouse's way to the Shape page (the HINT pick is no, as the Colour and options row).
--   region_rows('presets'): the Presets page, the only home of presets (closet/presets.lua): Save current look
--   {id='save', action='save', glyph='presets', line=closet.equip.save_look_line} first, then one row per preset {id='preset:<n>', preset=n, text=its
--   name or closet.presets.name, fit=its whole outfit (the row's icon), line=that outfit's name, or
--   closet.equip.missing when a piece's pack is gone}.
-- Each category has one section and a label: the page has no list (at.list nil), so a category is a header row.
-- A change writes through its layer at once and answers 'set'. A select that leaves the page answers 'closet' and
-- what page.lua does: 'back' (one level), 'close' (every level), 'name' and n, 'confirm' and what. nil: refused.
--
-- o: {model=closet/ui/model.lua's, options, colour, comrade_colours={[kind]=a comrade's own palette: get, turn, step,
--     off; its page writes it, never colour} (lily_colour stands for comrade_colours.lily), shape (off, rows, get,
--     step), presets (wear, overwrite, delete, rename, list),
--     thumbs (clear), dress=M.closet (off, choices), words=fn -> ui/text's words, studio (show, comrade, stock_tints),
--     tell=fn(key: 'closet.reset_done'), log, cam=nil (Task 9: forget on reset)}
local Fits = require('closet.fits')
local Colour = require('closet.colour')
local Slots = require('closet.slots')
local Buttons = require('closet.equip.buttons')
local PageModel = {PLACES = 12, CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 -'}

local function byte(x) return math.floor(x * 255 + 0.5) end
local function digits(step) return math.min(3, #((('%g'):format(step or 1)):match('%.(%d+)$') or '')) end

function PageModel.new(o)
    local self = {LIST = 0} -- No list widgets.
    local palettes = {} -- Each comrade's own palette by kind.
    for k, v in pairs(o.comrade_colours or {}) do palettes[k] = v end
    palettes.lily = palettes.lily or o.lily_colour
    local log = o.log or function() end
    local page = nil -- {kind, fit, look, open} | {kind='preset', n} | {kind='name', n, chars} | {kind='confirm', what}
    local rows, mine = {}, {} -- The page's row tables by id (the page keeps its cursor by identity); ours.
    local function w() return o.words() end
    local function label(n)
        for _, p in ipairs(o.presets.list()) do if p.n == n and p.name then return p.name end end
        return w().closet.presets.name:format(n) -- closet/presets.lua's label rule, in the player's language.
    end
    local function show()
        local look = page.look
        -- A comrade's outfit page: its outfit on the studio's comrade, never on EVE.
        if page.who then
            if page.fit then o.studio.comrade(page.who, page.fit) end
        elseif look and #look > 0 then o.studio.show(look) end
        return 'set'
    end
    -- Row id with these fields (run: fn(dir, select) -> the owner's answer).
    local function row(id, fields)
        local r = rows[id] or {id = id}
        rows[id], mine[r] = r, true
        for k, v in pairs(fields) do r[k] = v end
        if r.kind ~= 'option' then r.key = id end -- left and right change a row with a key (Page.press).
        return r
    end
    local function rolling(id, text, shown, run)
        return row(id, {kind = 'rolling', text = text, shown = shown, run = run})
    end
    local function option(id, text, run) return row(id, {kind = 'option', text = text, run = run}) end
    -- step: one run(dir)'s move in the units of x, lo and hi (online_page's jump_step: a click or drag sets the
    -- place, run(n) takes n steps at once).
    local function slider(id, text, x, lo, hi, shown, run, step)
        return row(id, {kind = 'slider', text = text, shown = shown, default = x, min = lo, max = hi, run = run,
            jump_step = step})
    end
    local function cat(id, text, list)
        return {id = id, label = text, sections = {{id = id, label = text, rows = list}}}
    end
    -- A layer call that answers ok: shown on the studio; a refusal: nil.
    local function wrote(ok) if ok then return show() end end
    local function open(p) page, rows, mine = p, {}, {} end

    local function global_rows(t, roles)
        local list = {}
        -- A comrade's page: its own palette, never EVE's (none given: no colour rows).
        local pal = o.colour
        if page.who then pal = palettes[page.who] end
        for _, role in ipairs(pal and roles or {}) do
            local on, c = pal.get(role)
            list[#list + 1] = rolling('role:' .. role, t.closet.colour.roles[role], on and t.closet.options.on or
                t.closet.options.off, function() return wrote(pal.turn(role, not on)) end)
            for _, ch in ipairs(on and Colour.CHANNELS or {}) do -- A role that is off: its On/Off row alone.
                local x = byte(c[ch:upper()])
                list[#list + 1] = slider('rgb:' .. role .. ':' .. ch, t.closet.options.channels[ch], x, 0, 255,
                    tostring(x), function(dir, sel) if not sel then return wrote(pal.step(role, ch, dir)) end end,
                    255 * Colour.STEP)
            end
        end
        return list
    end
    -- Global colours: a stock suit with no outfit (fit nil) gets Primary when the studio read a tint parameter on its
    -- material (studio.stock_tints: BaseTint, Base Color Tint or Tint); with none the page says so (logged) and offers no
    -- sliders. Every stock slot is FullOutfit (closet/tints.lua), which takes Primary: the other roles reach no slot of
    -- a stock suit and are hidden (Schizo, 1 Dec 2026: sliders that changed nothing). A hair pack shows only the roles that map onto its VectorControls
    -- (Primary -> Root Color, Secondary -> Tip Color); roles with no param are hidden (note 30). A body pack keeps
    -- every role, as those sliders still write Base Color Tint on its cloth slots.
    local function global(t, fit)
        local f = fit and Fits.get(fit) or nil
        local hair = f and (f.Slot == 'Hair' or f.Slot == 'Ponytail' or f.Slot == 'PonytailShort'
            or Slots.group(f.Slot or '') == 'head')
        if not fit then
            local n = o.studio.stock_tints and o.studio.stock_tints() or 0
            if (n or 0) > 0 then return cat('global', t.closet.equip.global, global_rows(t, {Colour.role('FullOutfit')})) end
            if not page.no_tint_said then
                page.no_tint_said = true
                log('colour: no tint parameter on the stock outfit (' .. tostring(page.who or 'eve') .. ')')
            end
            return cat('global', t.closet.equip.global, {
                option('no_tint', t.closet.equip.no_tint, function() end)})
        end
        if hair then
            local maps = Colour.maps_for(fit)
            local roles = {}
            for _, role in ipairs(Colour.ROLES) do if maps[role] then roles[#roles + 1] = role end end
            if #roles == 0 then return nil end
            return cat('global', t.closet.equip.global, global_rows(t, roles))
        end
        return cat('global', t.closet.equip.global, global_rows(t, Colour.ROLES))
    end
    -- The options rows of the outfit, as the closet's old menu (closet/ui/menu.lua, since removed) drew them.
    local function outfit(t, out)
        local fit, opt = page.fit, o.options
        local v = opt.variant(fit)
        local f = Fits.get(fit) or {}
        local ctl = f.Controls or {}
        local to = t.closet.options
        local function kind_title(item, kind)
            local name = item.name
            if name and name ~= '' and name ~= item.of then return to.named:format(to.kinds[kind], name) end
            return to.kinds[kind]
        end
        -- A section row: any toggle on, every one off; all off, the pack's defaults. Never every one on: a section
        -- holds alternates the pack keeps off, drawn on one surface (user39: Pubic Hair 1-4 on at once).
        local function section(list)
            local any = false
            for _, i in ipairs(list) do any = any or opt.get(fit, v, 'toggle:' .. i) == true end
            local ok, changed = true, false
            for _, i in ipairs(list) do
                local key = 'toggle:' .. i
                local want = not any and opt.default(fit, key) == true
                if (opt.get(fit, v, key) == true) ~= want then
                    changed = true
                    ok = opt.set(fit, v, key, want) and ok
                end
            end
            if changed then return wrote(ok) end -- Nothing to change (all off, the defaults all off): refused.
        end
        local cur
        local function custom(n) return opt.choice(fit, v, n) == 'custom' end
        -- The slots the preview look wears of the fit (nil: worn whole, or not in the look).
        local worn
        for _, c in ipairs(page.look or {}) do if c.fit == fit then worn = c.slots end end
        for _, item in ipairs(o.model.options(fit, page.open, custom, worn)) do
            if item.header then
                cur = cat('outfit', item.header, {})
                out[#out + 1] = cur
            elseif item.reset_fit then
                out[#out + 1] = cat('reset_fit', to.reset, {option('reset_fit', to.reset,
                    function() return wrote(opt.reset(fit)) end)})
            elseif item.toggles then -- A section row (a piece names its section too).
                local name = item.section == 'Shape' and to.shape or item.section == 'Parts' and to.parts
                    or t.closet.slots[item.section] or to.other
                cur = cat('section:' .. item.section, name, {})
                out[#out + 1] = cur
                if #item.toggles > 0 then
                    local on = 0
                    for _, i in ipairs(item.toggles) do if opt.get(fit, v, 'toggle:' .. i) then on = on + 1 end end
                    table.insert(cur.sections[1].rows, rolling('section:' .. item.section, name,
                        ('%d/%d'):format(on, #item.toggles), function() return section(item.toggles) end))
                end
            else
                local r
                if item.variant then
                    local all = f.Variants or {}
                    r = rolling('variant', to.variant, all[v] and all[v].Name or ('%d/%d'):format(v, #all),
                        function(dir)
                            for k = 1, #all - 1 do
                                if opt.set_variant(fit, (v - 1 + dir * k) % #all + 1) then return show() end
                            end
                        end)
                elseif item.toggle then
                    local on = opt.get(fit, v, 'toggle:' .. item.toggle)
                    -- A hair part made from a mesh slot: 'Part 2 (Material #26)', 'Part 3' when the slot has no name.
                    local label = item.name or ''
                    if item.part then
                        label = label ~= '' and to.part_named:format(item.part, label) or to.part:format(item.part)
                    end
                    r = rolling('toggle:' .. item.toggle, label, on and to.on or to.off, function(_, sel)
                        if sel and item.controls then -- Select shows or hides its controls.
                            page.open = page.open ~= item.toggle and item.toggle or nil
                            return 'set'
                        end
                        local key = 'toggle:' .. item.toggle
                        return wrote(opt.set(fit, v, key, opt.get(fit, v, key) ~= true))
                    end)
                elseif item.colour or item.channel then
                    local n = item.colour or item.channel
                    local key = 'colour:' .. n
                    local c = opt.get(fit, v, key)
                    if item.channel then
                        local x = byte(c[item.c:upper()])
                        r = slider('channel:' .. n .. ':' .. item.c, to.channels[item.c], x, 0, 255, tostring(x),
                            function(dir, sel) if not sel then return wrote(opt.step(fit, v, key, dir, item.c)) end end,
                            255 * (select(3, opt.range(fit, key, item.c)) or 1 / 20))
                    else
                        local choice = opt.choice(fit, v, n)
                        local shown = choice == 'pack' and to.pack or choice == 'custom' and
                            byte(c.R) .. ' ' .. byte(c.G) .. ' ' .. byte(c.B) or t.closet.colour.swatches[choice]
                        r = rolling('colour:' .. n, kind_title(item, 'colour'), shown,
                            function(dir) return wrote(opt.cycle(fit, v, n, dir)) end)
                    end
                elseif item.finish then
                    local key = 'finish:' .. item.finish
                    local at = opt.get(fit, v, key)
                    local names = type((ctl.TextureOptions or {})[item.finish]) == 'table'
                        and ctl.TextureOptions[item.finish].OptionNames
                    local name = type(names) == 'table' and names[at + 1]
                    r = rolling(key, kind_title(item, 'finish'), type(name) == 'string' and name or tostring(at + 1),
                        function(dir)
                            local list, k = opt.finishes(fit, item.finish), nil
                            for j, i in ipairs(list) do if i == at then k = j end end
                            local to_i = k and list[(k - 1 + dir) % #list + 1] or list[dir > 0 and 1 or #list]
                            if to_i then return wrote(opt.set(fit, v, key, to_i)) end
                        end)
                elseif item.number or item.shape then
                    local key = item.number and 'number:' .. item.number or 'shape:' .. item.shape
                    local lo, hi, step = opt.range(fit, key)
                    local x = opt.get(fit, v, key)
                    r = slider(key, item.number and kind_title(item, 'number') or item.name or '', x, lo or 0, hi or 1,
                        ('%.' .. digits(step) .. 'f'):format(x),
                        function(dir, sel) if not sel then return wrote(opt.step(fit, v, key, dir)) end end, step)
                end
                if r then
                    if not cur then cur = cat('outfit', f.Outfit or fit, {}); out[#out + 1] = cur end
                    table.insert(cur.sections[1].rows, r)
                end
            end
        end
    end

    function self.categories()
        local t = w()
        local eq = t.closet.equip
        if not page then return {} end
        if page.kind == 'outfit' then
            local out = {}
            local g = global(t, page.fit)
            if g then out[#out + 1] = g end
            if page.fit then outfit(t, out) end
            return out
        elseif page.kind == 'preset' then
            local n = page.n
            return {cat('preset', label(n), {
                option('load', eq.load, function()
                    -- A refused Load (pieces gone, no EVE, a look that does not read) says so and keeps the page.
                    local good, why = o.presets.wear(n)
                    if good then return 'closet', 'close' end
                    log('presets: Load refused: ' .. tostring(why))
                    o.tell('closet.equip.load_failed')
                end),
                option('overwrite', eq.overwrite, function() return 'closet', 'confirm', {overwrite = n} end),
                option('rename', eq.rename, function() return 'closet', 'name', n end),
                option('delete', eq.delete, function() return 'closet', 'confirm', {delete = n} end)})}
        elseif page.kind == 'shape' then
            local list = {}
            for _, name in ipairs(o.shape.rows() or {}) do
                local x = o.shape.get(name)
                list[#list + 1] = slider('morph:' .. name, name, x, 0, 100, t.closet.shape.value:format(x),
                    function(dir, sel) if not sel then return wrote(o.shape.step(name, dir)) end end,
                    require('closet.shape').STEP)
            end
            return {cat('shape', t.closet.options.shape, list)}
        elseif page.kind == 'name' then
            local list, C = {}, PageModel.CHARS
            for i = 1, PageModel.PLACES do
                local k = page.chars[i]
                local ch = C:sub(k, k)
                local r = rolling('c' .. i, tostring(i), ch == ' ' and '_' or ch, function(dir)
                    page.chars[i] = (k - 1 + dir) % #C + 1
                    return 'set'
                end)
                r.char = ch
                list[i] = r
            end
            local name = ''
            for i = 1, PageModel.PLACES do name = name .. list[i].char end
            name = name:match('^(.-)%s*$')
            list[#list + 1] = row('save', {kind = 'option', text = eq.save, shown = name, run = function()
                o.presets.rename(page.n, name)
                return 'closet', 'back'
            end})
            return {cat('name', eq.name, list)}
        end
        local what = page.what
        local ask = what == 'reset' and eq.reset_ask or what == 'clear' and eq.clear_ask or
            what.overwrite and eq.overwrite_ask:format(label(what.overwrite)) or eq.delete_ask:format(label(what.delete))
        return {cat('confirm', ask, {
            option('yes', eq.yes, function()
                if what == 'reset' then
                    local ran, why = pcall(o.dress.off)
                    if not ran then
                        log('page: reset failed: ' .. tostring(why))
                        return 'closet', 'close'
                    end
                    o.colour.off()
                    for _, pal in pairs(palettes) do pal.off() end
                    o.shape.off()
                    o.options.off()
                    o.tell('closet.reset_done')
                    if o.cam then o.cam.forget() end
                elseif what == 'clear' then
                    local ran, good, why = pcall(o.thumbs.clear)
                    if ran and good then o.tell('closet.thumbs.cleared')
                    else
                        log('page: preview pictures not cleared: ' .. tostring(ran and why or good))
                        local busy = ran and o.thumbs.running and o.thumbs.running()
                        o.tell(busy and 'closet.thumbs.busy' or 'closet.thumbs.failed')
                    end
                elseif what.overwrite then
                    o.presets.overwrite(what.overwrite)
                    return 'closet', 'back' -- The preset's page again.
                else o.presets.delete(what.delete) end
                return 'closet', 'close'
            end),
            option('no', eq.no, function() return 'closet', 'back' end)})}
    end
    -- online_page's owner of one of our rows (online_model.lua's contract): change for left and right, select.
    local pressed = nil -- The id of the row selected last (the row a page opened from it lands on at its back).
    function self.owner(r)
        if not mine[r] then return nil end
        local pointed = nil
        return {point = function(_, x) pointed = x end, current = function() return pointed end,
            change = function(_, _, dir) return r.run(dir, false) end,
            select = function() pressed = r.id; return r.run(1, true) end}
    end
    function self.pressed() return pressed end
    function self.forget() end -- No confirm window: Yes and No are rows.

    function self.open_outfit(fit, look, who)
        open({kind = 'outfit', fit = fit, look = look, who = who})
        show() -- The edited outfit on the studio at once.
    end
    function self.open_preset(n) open({kind = 'preset', n = n}) end
    function self.open_name(n)
        local chars, C = {}, PageModel.CHARS
        local text = label(n):sub(1, PageModel.PLACES)
        for i = 1, PageModel.PLACES do
            local ch = text:sub(i, i)
            chars[i] = C:find(ch ~= '' and ch or ' ', 1, true) or C:find(' ', 1, true) -- Outside CHARS: a space.
        end
        open({kind = 'name', n = n, chars = chars})
    end
    function self.open_confirm(what) open({kind = 'confirm', what = what}) end
    -- The open page's kind ('outfit', 'preset', 'name', 'confirm', 'shape') or nil: the hint line's page.
    function self.kind() return page and page.kind or nil end
    function self.open_shape() open({kind = 'shape', look = o.dress.choices and o.dress.choices() or nil}) end
    local said_worn = false -- The worn marks logged last (one line a change, for the game check).
    -- The Presets page's rows (region_rows('presets')).
    local function preset_rows(t)
        local eq, region = t.closet.equip, t.closet.tabs.presets
        -- Its line says what it does (SB's detail panel under the row).
        local out = {{id = 'save', text = eq.save_look, action = 'save', glyph = 'presets', line = eq.save_look_line or region}}
        -- Marked worn only while EVE's look still equals its snapshot (presets.worn: each preset that does).
        local on = o.presets.worn and o.presets.worn() or {}
        local list, marked = o.presets.list(), {}
        for _, p in ipairs(list) do if on[p.n] then marked[#marked + 1] = label(p.n) end end
        local said = #marked > 0 and table.concat(marked, ', ') or 'no preset'
        if said ~= said_worn then
            said_worn = said
            log('presets page: worn mark on ' .. said)
        end
        for _, p in ipairs(list) do
            local f = p.fit and Fits.get(p.fit)
            out[#out + 1] = {id = 'preset:' .. p.n, preset = p.n, text = p.name or t.closet.presets.name:format(p.n),
                fit = p.fit, line = p.gone and eq.missing or f and (f.Outfit or p.fit) or region,
                worn = on[p.n] or nil}
        end
        return out
    end
    function self.region_rows(id)
        local t = w()
        if id == 'presets' then return preset_rows(t) end
        local worn = o.dress.choices and o.dress.choices() or {}
        local region = t.closet.tabs[id]
        local out = {}
        for _, slot in ipairs(Buttons.slots(id, Slots)) do
            local name = t.closet.slots[slot] or slot
            local on = o.model.worn(worn, slot)
            for _, tile in ipairs(o.model.tiles(slot)) do
                if tile.none then
                    local none = t.closet.options.named:format(name, t.closet.row.none)
                    out[#out + 1] = {id = 'none:' .. slot, text = none, none = true, slot = slot, worn = on == nil or nil, line = region}
                else
                    out[#out + 1] = {id = slot .. ':' .. tile.fit, text = tile.name or tile.outfit or tile.fit,
                        icon = (Fits.get(tile.fit) or {}).Image, slot = slot, fit = tile.fit,
                        worn = on == tile.fit or nil, line = t.closet.options.named:format(name, tile.pack or region)}
                end
            end
        end
        if id == 'body' and o.shape and #(o.shape.rows() or {}) > 0 then
            out[#out + 1] = {id = 'shape', text = t.closet.options.shape, action = 'shape', line = region}
        end
        return out
    end
    return self
end

return PageModel
