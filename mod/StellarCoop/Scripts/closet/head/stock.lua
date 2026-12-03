-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet's stock head catalogue: the game's hair and ponytail rows (ItemTable, EquipmentTable,
-- EquipmentMaterialTable, read by the caller) as pack-shaped items (closet/cns_import.lua's item shape), so the
-- Head tab, fits and options treat a stock piece like a pack piece. Stock.items is pure; Stock.read reaches the game
-- only through env.
--
-- Stock.read(env) -> rows | nil, why: the three live tables as the rows below, each engine call in a pcall.
--   env = {find(path) -> UDataTable or nil (StaticFindObject-like), load(path) -> object or nil (LoadAsset-like),
--          text(v) -> string (an FText's words; a string is an ItemStringTable key, closet/head/cut.lua's), log(line)}
-- Stock.build(env) -> items[, why]: Stock.items(Stock.read(env)), the suits of closet/suits.lua's Suits.items on the
-- same rows (a raise there is logged, the suits left out), plus Cut.items(env). A failed read (or a raise in
-- Stock.items) gives the cut hairs alone and its why. The why and each row left out are logged once a Lua load.
--
-- Stock.items(rows) -> items, missing
--   rows = {items={[row]={Category, Name, Asset2D, EquipmentAlias, EquipmentAlias2}},
--           equipment={[alias]={Type, MountingResourcePath, AnimAssetPath, MaterialGroup, RelativeRotation,
--                               bUseHidePonytail}},
--           materials={{Group, VariationIndex, MaterialIndex, MaterialAssetPath, IconColorAssetPath}...},
--           names={[key]=text}, mats={[path]={parent=path, vectors={[name]={R,G,B,A}}, scalars={[name]=x}}},
--           mesh_mats={[mesh]={[slot+1]=path}} (a one-colour hair's mesh materials)}
--   items = {['SB.<row>'] = item}; missing = sorted lines for rows left out, 'Hair_Nikke_02: no equipment row ...'.
-- Every hair row of the game whose parts exist is listed. Controls (Schizo, 27 Nov 2026: every hair adjustable,
-- colour, scatter, gloss and every main parameter it sets): a variant's material under MA_CH_Hair gets RootColor and
-- TipColor, then every other colour and number its instance chain sets (not its master's own; DyeColor where the
-- instance sets it). Other slots of that hair (a hairpin) get none. A hair with no slot under MA_CH_Hair (the Nikke
-- hairs' own master) gets every colour and number its instances set. A one-colour hair (a salon row with no
-- material) takes these from its mesh's own materials (rows.mesh_mats), which it keeps. The ponytail a stock hair
-- brings is SB.Ponytail_Long: which length shows is for the
-- wear part, not here.
local Stock = {}

-- Asset data: SB/Content/Art/Character/Generic/GlobalMasterMaterials/MA_CH_Hair.uasset, the parent of every stock
-- hair material instance (read 27 Nov 2026 in the dumps of MA_CH_Hair and of MI_EVE_HR_01_TypeA).
Stock.HAIR_MASTER = '/Game/Art/Character/Generic/GlobalMasterMaterials/MA_CH_Hair'

-- EquipmentTable rows (SB/Content/Local/Data/EquipmentTable.uasset, read 27 Nov 2026): the default hair's ponytail,
-- long (Hair_Default_Part2, CH_P_EVE_Hair_PonyTail_2) and short (Hair_Default_Part2_Short, ..._PonyTail_Short), both
-- in material group EM_Hair_Default_Part2. Every stock hair's ponytail is the same mesh: only its group changes.
-- Glyph: its tile's picture (closet/ui/icons/<glyph>.png): each stock ponytail its own (Schizo, 27 Nov 2026).
local PONYTAILS = {{id = 'SB.Ponytail_Long', alias = 'Hair_Default_Part2', glyph = 'ponytail_long'},
    {id = 'SB.Ponytail_Short', alias = 'Hair_Default_Part2_Short', glyph = 'ponytail_short'}}
Stock.PONYTAIL_NONE = 'SB.Ponytail_None'
-- Nothing in the earring or face accessory slot: a preset of a slot SB leaves empty (closet/presets.lua) wears it, so
-- closet/head/wear.lua hides SB's own piece there. Unlisted: no tile and no row offers it.
Stock.EARRING_NONE, Stock.FACE_NONE = 'SB.EarringL_None', 'SB.Glasses_None'

local COLOURS = {{'RootColor', 'Root colour'}, {'TipColor', 'Tip colour'}, {'DyeColor', 'Dye colour'}}
-- The hair's main numbers (MA_CH_Hair's scalar parameters that change its look): only these are controls; the
-- technical ones (MipBias, MaskedAlpha, EdgeMask*, Occlusion*, LowQualityScatter) crowded the options page (Schizo,
-- 27 Nov 2026).
local NUMBERS = {Brightness = true, Scatter = true, Roughness = true, Specular = true, TipPower = true,
    DyeRoughness = true, DyeScatter = true}
-- Vectors that place or clip the hair, not colour it (MA_CH_Hair's ClipMask*, ExclusivePlane*, Tangent*): no control.
local function layout(name)
    return name:find('^ClipMask') or name:find('^ExclusivePlane') or name:find('^Tangent') or name:find('Pivot')
        or name:find('Axis$')
end

-- A table's path "Class'/Game/X.X'" -> '/Game/X.X'; 'None' and '' -> nil.
local function plain(p)
    if type(p) ~= 'string' then return nil end
    p = p:match("^%w+'(.*)'$") or p
    if p == '' or p == 'None' then return nil end
    return p
end
Stock.plain = plain -- closet/suits.lua reads its rows' paths with it.
-- The word a key's type part reads as, written after the name (game check of 8ed5d184).
Stock.TYPE_WORDS = {FaceAccessory = 'Glasses', Earring = 'Earrings', NanoSuit = 'Suit', BS = 'Suit', Hair = 'Hair'}
-- An ItemStringTable key no table has, as words: Item_FaceAccessory_Bayonetta_001_Name -> Bayonetta Glasses 01
-- (name, type word, the last number in two digits). A type with no word stays in front.
function Stock.key_words(key)
    key = Stock.loc_key(key) or key
    local parts = {}
    for p in key:gsub('^Item_', ''):gsub('_Name$', ''):gmatch('[^_]+') do parts[#parts + 1] = p end
    local kind = Stock.TYPE_WORDS[parts[1]]
    if not kind then return table.concat(parts, ' ') end
    table.remove(parts, 1)
    local n = tonumber(parts[#parts]) and table.remove(parts)
    parts[#parts + 1] = kind
    if n then parts[#parts + 1] = string.format('%02d', tonumber(n)) end
    return table.concat(parts, ' ')
end
-- A raw ItemStringTable key, with a live FText wrap <...> stripped, or nil.
function Stock.loc_key(words)
    if type(words) ~= 'string' then return nil end
    words = words:match('^<(.*)>$') or words
    if words:match('^Item_[%w_]+_Name$') then return words end
end
-- Words to show for a name that may be a raw key or a wrapped key (game check: <Item_BS_Bayonetta_01_Name> on the
-- Nano Suit tiles). A key the string table has becomes its entry; otherwise key_words.
function Stock.plain_name(words, text)
    if type(words) ~= 'string' then return words end
    local key = Stock.loc_key(words)
    if key then
        if text then
            local ok, named = pcall(text, key)
            if ok and type(named) == 'string' and named ~= '' and not Stock.loc_key(named) then return named end
        end
        return Stock.key_words(key)
    end
    -- A wrap that is not a loc key: show the inner text.
    local inner = words:match('^<(.*)>$')
    if inner and inner ~= '' then return inner end
    return words
end

-- A package path with its '.Object' part cut: a parent is written either way.
local function package_of(p) return (plain(p) or ''):gsub('%.[^./]*$', '') end

local function lists()
    return {ShapeKeys = {}, MaterialToggles = {}, ScalarControls = {}, VectorControls = {}, TextureOptions = {}}
end

-- The variations of a material group in order: {slots={[MaterialIndex+1]=path}, icon=}.
local function group_variations(materials, group)
    local by, order = {}, {}
    for _, m in ipairs(materials) do
        if m.Group == group then
            local v = by[m.VariationIndex]
            if not v then v = {slots = {}, index = m.VariationIndex} by[m.VariationIndex] = v order[#order + 1] = m.VariationIndex end
            local path = plain(m.MaterialAssetPath)
            if path then v.slots[m.MaterialIndex + 1] = path end
            v.icon = v.icon or plain(m.IconColorAssetPath)
        end
    end
    table.sort(order)
    local out = {}
    for _, index in ipairs(order) do out[#out + 1] = by[index] end
    return out
end

-- A vector's value on a material: its own, else its parent's (up the chain the caller loaded into mats, the master
-- last), else nil.
local function vector_of(mats, path, name)
    for _ = 1, 8 do
        local mat = mats[path] or mats[package_of(path)]
        if not mat then return nil end
        local v = mat.vectors and mat.vectors[name]
        if v then return v end
        path = mat.parent
        if not plain(path) then return nil end
    end
end

-- True when the chain of parents from a material reaches MA_CH_Hair (the master itself need not be in mats).
local function under_hair_master(mats, path)
    for _ = 1, 8 do
        local mat = mats[path] or mats[package_of(path)]
        if not mat or not plain(mat.parent) then return false end
        if package_of(mat.parent) == Stock.HAIR_MASTER then return true end
        path = mat.parent
    end
    return false
end

-- Every vector and scalar the instances of a material's chain set, the nearest instance's value first: {vectors=
-- {[name]=v}, scalars={[name]=x}}. The master itself sets none (its own values are not read).
local function set_by_chain(mats, path)
    local out = {vectors = {}, scalars = {}}
    for _ = 1, 8 do
        local mat = mats[path] or mats[package_of(path)]
        if not mat then break end
        for k, v in pairs(mat.vectors or {}) do if out.vectors[k] == nil then out.vectors[k] = v end end
        for k, x in pairs(mat.scalars or {}) do if out.scalars[k] == nil then out.scalars[k] = x end end
        path = mat.parent
        if not plain(path) then break end
    end
    return out
end
local function sorted_keys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out)
    return out
end
-- lost(why) is called for a root or tip colour no material of a hair chain has: its control is left out.
-- The controls of one ParamName and one value on several slots made one, its MaterialIndices every such slot (YoRHa's
-- four alike slots listed each control four times, Schizo's video of 27 Nov 2026). A slot whose value differs keeps
-- its own control, so a value left alone paints each slot as it was.
local function alike(a, b)
    if type(a) == 'table' and type(b) == 'table' then
        for k = 1, 4 do if math.abs((a[k] or 0) - (b[k] or 0)) > 1e-6 then return false end end
        return true
    end
    return type(a) == 'number' and type(b) == 'number' and math.abs(a - b) <= 1e-6
end
local function merged(list)
    local out = {}
    for _, c in ipairs(list) do
        local into
        for _, o in ipairs(out) do
            if o.ParamName == c.ParamName and alike(o.Value, c.Value) then into = o; break end
        end
        if into then
            into.MaterialIndices = into.MaterialIndices or {into.MaterialIndex}
            into.MaterialIndices[#into.MaterialIndices + 1] = c.MaterialIndex
        else
            out[#out + 1] = c
        end
    end
    return out
end
local function hair_controls(slots, mats, lost)
    local configs = lists()
    local vectors, scalars = configs.VectorControls, configs.ScalarControls
    local last = 0
    for i in pairs(slots) do if i > last then last = i end end
    local any_hair = false
    for i = 1, last do any_hair = any_hair or (slots[i] and mats[slots[i]] and under_hair_master(mats, slots[i])) end
    for i = 1, last do
        local mat = slots[i] and mats[slots[i]]
        local hair = mat and under_hair_master(mats, slots[i])
        if mat and (hair or not any_hair) then
            local set = set_by_chain(mats, slots[i])
            local done = {}
            if hair then
                for _, c in ipairs(COLOURS) do
                    local name = c[1]
                    -- Dye is only a control where the instance itself sets it.
                    local v = name == 'DyeColor' and mat.vectors and mat.vectors[name] or
                        name ~= 'DyeColor' and vector_of(mats, slots[i], name)
                    if v then
                        vectors[#vectors + 1] = {DisplayName = c[2], ParamName = name, MaterialIndex = i - 1,
                            Value = {v.R, v.G, v.B, v.A or 1}}
                    elseif name ~= 'DyeColor' then
                        lost(('no %s on %s or its parents'):format(name, slots[i]))
                    end
                    done[name] = true
                end
            end
            for _, name in ipairs(sorted_keys(set.vectors)) do
                local v = set.vectors[name]
                -- A hair's colours are root, tip and dye alone; another material's every colour.
                if not hair and not done[name] and not layout(name) and type(v.R) == 'number' then
                    vectors[#vectors + 1] = {DisplayName = name, ParamName = name, MaterialIndex = i - 1,
                        Value = {v.R, v.G or 0, v.B or 0, v.A or 1}}
                end
            end
            for _, name in ipairs(sorted_keys(set.scalars)) do
                local x = set.scalars[name]
                if type(x) == 'number' and NUMBERS[name] then
                    scalars[#scalars + 1] = {DisplayName = name, ParamName = name,
                        MaterialIndex = i - 1, Value = x, Min = math.min(0, x * 2), Max = math.max(1, x * 2)}
                end
            end
        end
    end
    configs.VectorControls, configs.ScalarControls = merged(vectors), merged(scalars)
    return configs
end
Stock.hair_controls = hair_controls

-- The master a material's chain ends at, by its object name ('MA_ACC'), '' when unknown.
local function master_of(mats, path)
    for _ = 1, 8 do
        local mat = mats[path] or mats[package_of(path)]
        if not mat or not plain(mat.parent) then break end
        path = mat.parent
    end
    return (plain(path) or ''):match('([^./]+)$') or ''
end

-- Earrings and glasses: the look-changing colours and numbers of their masters (MA_ACC, MA_ACC_Glass; names as the
-- asset dumps list them, 27 Nov 2026). Each is a control on the slot whose material chain ends at that master and
-- sets it; the other parameters (flake, AO, textures, glass fresnel and HDR) are not.
local ACC_PARAMS = {
    MA_ACC = {vectors = {'Base Color Tint', 'MetalTint', 'GemTint', 'Gem02_Tint'},
        scalars = {'Brightness', 'Metallic', 'GlobalRoughness'}},
    MA_ACC_Glass = {vectors = {'GlassColor In', 'GlassColor Out'}, scalars = {'Opacity Inner', 'Opacity Out'}},
}
local function accessory_controls(slots, mats, lost)
    local configs = lists()
    local last = 0
    for i in pairs(slots) do if i > last then last = i end end
    for i = 1, last do
        local allow = slots[i] and mats[slots[i]] and ACC_PARAMS[master_of(mats, slots[i])]
        if allow then
            local set = set_by_chain(mats, slots[i])
            for _, name in ipairs(allow.vectors) do
                local v = set.vectors[name]
                if type(v) == 'table' and type(v.R) == 'number' then
                    configs.VectorControls[#configs.VectorControls + 1] = {DisplayName = name, ParamName = name,
                        MaterialIndex = i - 1, Value = {v.R, v.G or 0, v.B or 0, v.A or 1}}
                end
            end
            for _, name in ipairs(allow.scalars) do
                local x = set.scalars[name]
                if type(x) == 'number' then
                    configs.ScalarControls[#configs.ScalarControls + 1] = {DisplayName = name, ParamName = name,
                        MaterialIndex = i - 1, Value = x, Min = math.min(0, x * 2), Max = math.max(1, x * 2)}
                end
            end
        end
    end
    configs.VectorControls, configs.ScalarControls = merged(configs.VectorControls), merged(configs.ScalarControls)
    return configs
end
Stock.accessory_controls = accessory_controls

-- EVE's own eyes: Mesh_Face's mesh, from the asset dump of CH_P_EVE_Face_Jali3 (27 Nov 2026): material slot 4 EyeBall =
-- MI_EyeRefractive1 and slot 7 brow = MI_EyeBrow1. The colour parameters that change the look, per slot.
Stock.FACE_MESH = '/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3'
Stock.EYES_ID = 'SB.Eyes_Own'
local EYES = {
    {slot = 4, vectors = {{'IrisHueTint', 'Iris colour'}, {'ScleraTint', 'Sclera colour'}},
        scalars = {'IrisHueShift', 'IrisBrightness'}},
    {slot = 7, vectors = {{'BaseColour', 'Brow colour'}}, scalars = {}},
}
local function eyes_controls(rows, lost)
    local configs = lists()
    local slots, mats = (rows.mesh_mats or {})[Stock.FACE_MESH] or {}, rows.mats or {}
    for _, e in ipairs(EYES) do
        local path = slots[e.slot + 1]
        if not (path and mats[path]) then
            lost('no material in slot ' .. e.slot .. ' of ' .. Stock.FACE_MESH)
        else
            local set = set_by_chain(mats, path)
            for _, p in ipairs(e.vectors) do
                local v = vector_of(mats, path, p[1])
                if v then
                    configs.VectorControls[#configs.VectorControls + 1] = {DisplayName = p[2], ParamName = p[1],
                        MaterialIndex = e.slot, Value = {v.R, v.G, v.B, v.A or 1}}
                else
                    lost('no ' .. p[1] .. ' on ' .. path .. ' or its parents')
                end
            end
            for _, name in ipairs(e.scalars) do
                local x = set.scalars[name]
                if type(x) == 'number' then
                    configs.ScalarControls[#configs.ScalarControls + 1] = {DisplayName = name, ParamName = name,
                        MaterialIndex = e.slot, Value = x, Min = math.min(0, x * 2), Max = math.max(1, x * 2)}
                end
            end
        end
    end
    return configs
end

-- controls(slots, mats, lost) builds a variant's controls from its materials by slot: hair_controls for hair.
local function variants_of(rows, group, mesh, lost, controls)
    local variants = {}
    for _, v in ipairs(group_variations(rows.materials or {}, group)) do
        -- A variation with no material of its own (a one-colour hair) keeps its mesh's materials: its controls come
        -- from those (rows.mesh_mats), none while they are not known.
        local own = next(v.slots) ~= nil
        local slots = own and v.slots or (rows.mesh_mats or {})[mesh] or {}
        -- VariationIndex: the game's own number of this colour (an equipped hair's, closet/presets.lua's SB items).
        variants[#variants + 1] = {Mesh = mesh, Materials = v.slots, Icon = v.icon, VariationIndex = v.index,
            UserConfigs = controls(slots, rows.mats or {}, lost)}
    end
    if #variants == 0 then
        variants[1] = {Mesh = mesh, Materials = {},
            UserConfigs = controls((rows.mesh_mats or {})[mesh] or {}, rows.mats or {}, lost)}
    end
    return variants
end

local function rotation_of(eq)
    local r = eq.RelativeRotation
    if type(r) ~= 'table' then return nil end
    return {Pitch = r.Pitch or 0, Yaw = r.Yaw or 0, Roll = r.Roll or 0}
end

local function item_of(rows, id, slot, name, image, eq, extra, lost, controls)
    local mesh = plain(eq.MountingResourcePath)
    local variants = variants_of(rows, eq.MaterialGroup, mesh, lost, controls or hair_controls)
    local item = {UniqueFitID = id, Slot = slot, Origin = 'original', DisplayName = name, Image = image,
        AnimationBP = plain(eq.AnimAssetPath), Rotation = rotation_of(eq), HidePonytail = false, Mesh = mesh,
        Variants = variants, UserConfigs = variants[1].UserConfigs, PieceHints = {}}
    for k, v in pairs(extra or {}) do item[k] = v end
    return item
end

-- A row's closet slot by its category: Hair, EarRing -> EarringL (one mesh carries both ears), FaceAccessory ->
-- Glasses. Another category is not ours; a fake row without one is taken as hair.
local function slot_of(row)
    local c = row.Category
    if type(c) ~= 'string' then return 'Hair' end
    return c:find('Hair$') and 'Hair' or c:find('EarRing$') and 'EarringL' or c:find('FaceAccessory$') and 'Glasses'
        or nil
end

-- Stock.items in parts (perf round 18, run35d: 'the slowest unit 21 ms (items)', a 22 ms pass): a list of functions
-- (the ponytails and empty slots, then one a hair, earring or glasses row, by row name, then the eyes) and the tables
-- they fill: run in order, they make Stock.items' answer. Stock.steps runs each as a unit of its own.
function Stock.item_parts(rows)
    local items, missing = {}, {}
    local equipment = rows.equipment or {}
    local names = rows.names or {}
    local said = {}
    local function lost(row, why)
        local line = row .. ': ' .. why
        if not said[line] then said[line] = true missing[#missing + 1] = line end
    end
    local parts = {}

    local have_long = false
    parts[1] = function()
    for _, p in ipairs(PONYTAILS) do
        local eq = equipment[p.alias]
        if eq and plain(eq.MountingResourcePath) then
            items[p.id] = item_of(rows, p.id, 'Ponytail', names[p.id] or p.alias, nil, eq, nil,
                function(why) lost(p.id:gsub('^SB%.', ''), why) end)
            items[p.id].Glyph = p.glyph
            items[p.id].Alias = p.alias
            have_long = have_long or p.id == 'SB.Ponytail_Long'
        else
            lost((p.id:gsub('^SB%.', '')), 'no equipment row ' .. p.alias)
        end
    end
    local none = lists()
    items[Stock.PONYTAIL_NONE] = {UniqueFitID = Stock.PONYTAIL_NONE, Slot = 'Ponytail', Origin = 'original',
        DisplayName = names[Stock.PONYTAIL_NONE] or 'Ponytail_None', HidePonytail = false, Mesh = '',
        Glyph = 'ponytail_none',
        Variants = {{Mesh = '', Materials = {}, UserConfigs = none}}, UserConfigs = none, PieceHints = {}}
    for id, slot in pairs({[Stock.EARRING_NONE] = 'EarringL', [Stock.FACE_NONE] = 'Glasses'}) do
        local empty = lists()
        items[id] = {UniqueFitID = id, Slot = slot, Origin = 'original', DisplayName = id:gsub('^SB%.', ''),
            HidePonytail = false, Mesh = '', Unlisted = true,
            Variants = {{Mesh = '', Materials = {}, UserConfigs = empty}}, UserConfigs = empty, PieceHints = {}}
    end
    end

    local order = {}
    for row, it in pairs(rows.items or {}) do if slot_of(it) then order[#order + 1] = row end end
    table.sort(order)
    for _, row in ipairs(order) do parts[#parts + 1] = function()
        local it = rows.items[row]
        local slot = slot_of(it)
        local alias = slot and plain(it.EquipmentAlias)
        if slot and not alias then
            lost(row, 'no equipment alias')
        elseif alias then
            local eq = equipment[alias]
            if not eq then
                lost(row, 'no equipment row ' .. alias)
            elseif not plain(eq.MountingResourcePath) then
                lost(row, 'no mesh in equipment row ' .. alias)
            else
                local id = 'SB.' .. row
                local function why(w) lost(row, w) end
                if slot == 'Hair' then
                    local hide = plain(it.EquipmentAlias2) == nil or eq.bUseHidePonytail == true
                    items[id] = item_of(rows, id, slot, names[it.Name] or row, plain(it.Asset2D), eq,
                        {HidePonytail = hide, Alias = alias,
                            Ponytail = (not hide and have_long) and 'SB.Ponytail_Long' or nil}, why)
                else -- Earrings carry their AnimAssetPath (KawaiiPhysics, probe 8); glasses have none.
                    items[id] = item_of(rows, id, slot, names[it.Name] or row, plain(it.Asset2D), eq, {Alias = alias}, why,
                        accessory_controls)
                end
            end
        end
    end end

    -- EVE's own eyes: no mesh swap, colours on Mesh_Face's slots 4 and 7 (the menu locks the row for another face).
    parts[#parts + 1] = function()
    local configs = eyes_controls(rows, function(why) lost('Eyes_Own', why) end)
    items[Stock.EYES_ID] = {UniqueFitID = Stock.EYES_ID, Slot = 'Eyes', Origin = 'original',
        DisplayName = names[Stock.EYES_ID] or 'Eyes_Own', HidePonytail = false, Mesh = '',
        Variants = {{Mesh = '', Materials = {}, UserConfigs = configs}}, UserConfigs = configs, PieceHints = {}}
    table.sort(missing)
    end
    return parts, items, missing
end

function Stock.items(rows)
    local parts, items, missing = Stock.item_parts(rows)
    for _, f in ipairs(parts) do f() end
    return items, missing
end

-- The live tables (build 26123051): FUN_14262edd0 loads L"/Game/Local/" joined with an entry of DAT_146f68d30, among
-- them "Data/ItemTable.ItemTable" 0x145bf6dc0, "Data/EquipmentTable.EquipmentTable" 0x145bf7240 and
-- "Data/EquipmentMaterialTable.EquipmentMaterialTable" 0x145bf7208.
Stock.TABLES = {'/Game/Local/Data/ItemTable.ItemTable', '/Game/Local/Data/EquipmentTable.EquipmentTable',
    '/Game/Local/Data/EquipmentMaterialTable.EquipmentMaterialTable'}
-- ESBItemCategory_Hair = 21: the enumerator array 0x145e2b9a0 pairs the name 0x145e49098 with 21 (a UE4SS enum
-- property reads as its number). A string category (a fake, a future UE4SS) passes as it is.
-- Read again 27 Nov 2026 (the same array, 16-byte entries of name pointer and value): 0x145e49110 "ESBItemCategory_
-- FaceAccessory" pairs with 22 and 0x145e49130 "ESBItemCategory_EarRing" with 23 (the number probe 8 read in game).
-- Read again 27 Nov 2026: 0x145e48ec8 "ESBItemCategory_NanoSuit" pairs with 4 (the entry at 0x145e2b9e0: name pointer
-- 0x145e48ec8, value 4); probe 9 compares the live Category with it.
Stock.NANOSUIT = 4
local CATEGORIES = {[4] = 'ESBItemCategory_NanoSuit', [21] = 'ESBItemCategory_Hair',
    [22] = 'ESBItemCategory_FaceAccessory', [23] = 'ESBItemCategory_EarRing'}

-- Row fields and their reflected types (EPropertyGenFlags in the FGenericPropertyParams that name them): ItemTable
-- (SBItemTableProperty) Asset2D Str (0x145e0edf0), EquipmentAlias and EquipmentAlias2 Name (0x145e0d818, 0x145e0d7f0),
-- Name an FText (the asset dump: an ItemStringTable key); EquipmentTable (SBEquipmentTableProperty)
-- MountingResourcePath Str (0x145dfcb60), MaterialGroup Name (0x145dfca98), bUseHidePonytail Bool (0x145dfc2d0);
-- EquipmentMaterialTable (SBEquipmentMaterialTableProperty) MaterialAssetPath Str (0x145dfb308), IconColorAssetPath
-- Str (0x145dfb380). Checked against SB/Content/Local/Data/{ItemTable,EquipmentTable,EquipmentMaterialTable}.uasset.
local ITEM_FIELDS = {'Asset2D', 'EquipmentAlias', 'EquipmentAlias2'}
local EQUIPMENT_FIELDS = {'MountingResourcePath', 'AnimAssetPath', 'MaterialGroup'}
local MATERIAL_FIELDS = {'Group', 'MaterialAssetPath', 'IconColorAssetPath'}

local U = require('core.unreal')
local Cut = require('closet.head.cut')

local function str(v)
    local ok, s = pcall(U.text, v)
    return ok and type(s) == 'string' and s or nil
end
local function num(v) return tonumber(U.value_of(v)) end
local function copy(row, fields, out)
    for _, f in ipairs(fields) do out[f] = str(row[f]) end
    return out
end

-- A material and its parents up to the master into mats, keyed by object path: {parent=path, vectors, scalars}.
-- Engine facts as closet/ui/probe.lua's test 6 cites them: UMaterialInstance.VectorParameterValues
-- TArray<FVectorParameterValue> at 0xf0 (params 0x1465da110), its ParameterInfo.Name an FName; Parent and
-- ParameterValue (FLinearColor) as the MI_EVE_HR_14_TypeA asset dump holds them. ScalarParameterValues
-- TArray<FScalarParameterValue> at 0xe0 (params 0x1465d9fe8, name 0x145b52468, its struct's params 0x1465da018),
-- ParameterValue a float (Ghidra, build 26123051, 27 Nov 2026). A master has neither: pcall gives none.
local function path_of(o)
    local ok, p = pcall(function() return str(o:GetFullName()):match('^%S+ (.+)$') end)
    return ok and p or nil
end
local function add_chain(mats, path, object)
    for _ = 1, 8 do
        if not path or not object or mats[path] then return end
        local vectors = {}
        pcall(U.each, object.VectorParameterValues, function(_, p)
            local ok, name = pcall(function() return str(p.ParameterInfo.Name) end)
            local v = U.value_of(p.ParameterValue)
            if ok and name and v ~= nil then
                vectors[name] = {R = num(v.R), G = num(v.G), B = num(v.B), A = num(v.A)}
            end
        end)
        local scalars = {}
        pcall(U.each, object.ScalarParameterValues, function(_, p)
            local ok, name = pcall(function() return str(p.ParameterInfo.Name) end)
            local x = num(p.ParameterValue)
            if ok and name and x ~= nil then scalars[name] = x end
        end)
        local ok, parent = pcall(function() return U.value_of(object.Parent) end)
        parent = ok and parent or nil
        local parent_path = parent and path_of(parent)
        mats[path] = {parent = parent_path, vectors = vectors, scalars = scalars}
        path, object = parent_path, parent
    end
end

local said = {}
local function say(env, line)
    if env.quiet then return end -- Stock.wanted's read: its lines stay for the real read.
    if said[line] then return end
    said[line] = true
    pcall(env.log, line)
end

-- Perf round 15 (run34, review of df6390bc): perf round 14 ran Stock.build in a coroutine, paused before a load. In
-- game UE4SS v4.0.0 refused each of its functions called there ("[process_lua_function] The lua state ... has no
-- instance inside lua_instances", a stack traceback built each time: about 4 ms a call). Its first step (90 ms) was
-- about 24 such refusals with the tables never read. Each later step (18 to 22 ms) was one of the cut hairs' 7
-- materials, about 4 refusals. Its last line raised out of it. The work is now a queue of units on the game thread
-- with plain Lua state between steps: a table found, a table's row names (one ForEachRow), a row (one FindRow), a name
-- looked up, a material, a mesh, the items, the cut hairs, a cut material, their controls. No game object stays from
-- one step to the next: a step finds the tables it reads again.
-- Stock.steps(env, o) -> step, stats. o = {mode = 'read' (Stock.read's answers), 'build' (Stock.build's, the default)
-- or 'wanted' (Stock.wanted's, env.in_memory as there), clock = fn -> s (default os.clock)}.
--   step(budget) -> false while units are left, else true and the mode's answers (again at each later call). It runs
--   units for up to budget s (none: to the end). Before a unit after the first, the step stops when that unit's kind
--   has no time yet or the step's time and the slowest unit of that kind so far reach budget: a slow kind (a load)
--   runs one a step, a new kind starts a step. A unit that raises raises out of step (Stock.build raised so too).
--   stats = {steps, units, slowest = s, kind = the slowest unit's kind, what = its path or nil}.
-- Perf round 19 (run36a 18:16:53.8 to 55.9: 37 'Asset loaded' lines in the read, one a pass, its mesh units 22 to 27
-- ms, 939 finds where run35's reads made 199): paths the preload brought in were gone again when their units ran,
-- each loaded synchronously in its pass. A material or mesh whose env.load answers false (Stock.env's async ask: not in
-- yet) answers Stock.WAIT: the step ends before that unit and runs it again at its next call.
Stock.WAIT = {}
function Stock.steps(env, o)
    o = o or {}
    local mode, clock = o.mode or 'build', o.clock or os.clock
    local paths, seen = {}, {} -- Stock.wanted's answer: the paths not in memory, in load order.
    if mode == 'wanted' then
        local real = env
        -- Names change no load: the probe looks none up (no text), says nothing and loads nothing.
        env = setmetatable({quiet = true, log = function() end, text = function() return nil end, load = function(path)
            local x = real.in_memory(path)
            if x ~= nil then return x end
            if not seen[path] then seen[path] = true; paths[#paths + 1] = path end
            return nil
        end}, {__index = real})
    end
    local q, at = {}, 1 -- The units {kind, fn, a, b}; at: the next one.
    local function push(kind, fn, a, b) q[#q + 1] = {kind, fn, a, b} end
    local ended, answer = false, {}
    local function finish(x, y) ended, answer = true, {x, y} end
    local found = {} -- This step's tables by index (false: not found), emptied at the step's end.
    local function dt(i)
        if found[i] == nil then
            local ok, x = pcall(env.find, Stock.TABLES[i])
            found[i] = ok and x ~= nil and x or false
        end
        return found[i] or nil
    end
    local rows = {items = {}, equipment = {}, materials = {}, names = {}, mats = {}}
    local cut_unit, names_unit, plan_unit
    -- A read that failed: Stock.read and Stock.wanted answer nil and why, Stock.build the cut hairs alone and why.
    local function fail(why)
        q, at = {}, 1
        if mode ~= 'build' then return finish(nil, why) end
        say(env, why)
        push('cut', cut_unit, why)
    end
    local function name_unit(n, words) rows.names[n] = Stock.plain_name(words, env.text) end
    local readers = {
        function(n, row)
            local c = U.value_of(row.Category)
            c = type(c) == 'number' and (CATEGORIES[c] or 'ESBItemCategory_' .. c) or str(c)
            -- NanoSuit rows are closet/suits.lua's (Stock.build adds them); Stock.items leaves them out.
            if c and (c:find('Hair$') or c:find('EarRing$') or c:find('FaceAccessory$') or c:find('NanoSuit$')) then
                rows.items[n] = copy(row, ITEM_FIELDS, {Category = c, Name = n})
                if mode == 'wanted' then return end
                local ok, words = pcall(env.text, U.value_of(row.Name))
                -- The live FText gave back its own ItemStringTable key in game (Item_Hair_003_Name on the tiles, 27
                -- Nov 2026), sometimes wrapped in <...> (game check: <Item_BS_Bayonetta_01_Name> on the Nano Suit
                -- tiles). Such words are looked up as a key (a unit of its own); a key no table has reads as words.
                if ok then push('name', name_unit, n, words) end
            end
        end,
        function(n, row)
            local eq = copy(row, EQUIPMENT_FIELDS, {Type = U.value_of(row.Type),
                bUseHidePonytail = U.value_of(row.bUseHidePonytail) == true})
            local r = U.value_of(row.RelativeRotation)
            if r ~= nil then eq.RelativeRotation = {Pitch = num(r.Pitch), Yaw = num(r.Yaw), Roll = num(r.Roll)} end
            rows.equipment[n] = eq
        end,
        function(n, row)
            local m = copy(row, MATERIAL_FIELDS,
                {VariationIndex = num(row.VariationIndex), MaterialIndex = num(row.MaterialIndex)})
            -- Stock.items groups by these three: a row without one is left out.
            if m.Group and m.VariationIndex and m.MaterialIndex then
                rows.materials[#rows.materials + 1] = m
            else
                say(env, 'stock: EquipmentMaterialTable row ' .. n ..
                    ' skipped: no Group, VariationIndex or MaterialIndex')
            end
        end,
    }
    local function find_unit(i)
        if not dt(i) then fail('stock: ' .. Stock.TABLES[i] .. ' not found') end
    end
    local function read_row(t, i, n)
        local row = U.value_of(t:FindRow(n))
        if row ~= nil then readers[i](n, row) end
    end
    local function row_unit(i, n)
        local t = dt(i)
        if not t then return fail('stock: ' .. Stock.TABLES[i] .. ' not found') end
        local ok, e = pcall(read_row, t, i, n)
        if not ok then fail('stock: ' .. Stock.TABLES[i] .. ': ' .. tostring(e)) end
    end
    -- How UE4SS's Lua reaches the rows, from this repo's in-game use: ForEachRow gives each row's name
    -- (fight/gunmode/data.lua), FindRow(string) gives the row whose fields read by name (fight/gunmode/aim.lua: "Only
    -- FindRow(string) is used: another lookup crashed").
    function names_unit(i)
        local t = dt(i)
        if not t then return fail('stock: ' .. Stock.TABLES[i] .. ' not found') end
        local list = {}
        local ok, e = pcall(function() t:ForEachRow(function(key) list[#list + 1] = str(key) end) end)
        if not ok then return fail('stock: ' .. Stock.TABLES[i] .. ': ' .. tostring(e)) end
        if #list == 0 then return fail('stock: ' .. Stock.TABLES[i] .. ' has no rows') end
        for _, n in ipairs(list) do push('row', row_unit, i, n) end
        if i < #Stock.TABLES then push('names', names_unit, i + 1) else push('plan', plan_unit) end
    end
    local function material_unit(path)
        if rows.mats[path] then return end -- Read already as an earlier material's parent.
        local ok, object = pcall(env.load, path)
        if ok and object == false then return Stock.WAIT end
        if ok and object ~= nil then
            add_chain(rows.mats, path, object)
        else
            say(env, 'stock: ' .. path .. ' did not load')
        end
    end
    -- A hair whose group has no material (a one-colour hair: Nier, Nikke) keeps its mesh's: those load for its
    -- controls. USkeletalMesh.Materials, each FSkeletalMaterial's MaterialInterface, as closet/dress.lua's
    -- own_materials reads them.
    -- Earrings and glasses have no group either: their meshes' materials load the same way. So does EVE's face
    -- mesh (Stock.FACE_MESH) for the eyes.
    local function mesh_unit(mesh)
        if rows.mesh_mats[mesh] then return end
        local ok, object = pcall(env.load, mesh)
        if ok and object == false then return Stock.WAIT end
        local slots = {}
        if ok and object ~= nil then
            pcall(U.each, object.Materials, function(index, slot)
                local m = U.value_of(U.value_of(slot).MaterialInterface)
                local path = m and path_of(m)
                if path then
                    slots[index] = path
                    if not rows.mats[path] then add_chain(rows.mats, path, m) end
                end
            end)
        else
            say(env, 'stock: ' .. mesh .. ' did not load')
        end
        rows.mesh_mats[mesh] = slots
    end
    local items_unit
    local function read_end()
        if mode == 'read' then return finish(rows) end
        push(mode == 'wanted' and 'cut' or 'items', mode == 'wanted' and cut_unit or items_unit)
    end
    function plan_unit()
        -- Only the hair and ponytail groups' materials load: those of a hair row's equipment and the stock ponytails.
        local groups = {}
        local function want(alias)
            local eq = alias and rows.equipment[alias]
            if eq and eq.MaterialGroup then groups[eq.MaterialGroup] = true end
        end
        for _, it in pairs(rows.items) do want(it.EquipmentAlias) want(it.EquipmentAlias2) end
        for _, p in ipairs(PONYTAILS) do want(p.alias) end
        local with_material = {}
        for _, m in ipairs(rows.materials) do
            local path = groups[m.Group] and plain(m.MaterialAssetPath)
            if path then
                with_material[m.Group] = true
                push('material', material_unit, path)
            end
        end
        rows.mesh_mats = {}
        -- A suit's mesh is not loaded here (131 suits; no controls of theirs are read): dress loads the one worn.
        for _, it in pairs(rows.items) do
            local eq = not it.Category:find('NanoSuit$') and rows.equipment[it.EquipmentAlias or '']
            local mesh = eq and plain(eq.MountingResourcePath)
            if mesh and not with_material[eq.MaterialGroup or ''] then push('mesh', mesh_unit, mesh) end
        end
        push('mesh', mesh_unit, Stock.FACE_MESH)
        push('end', read_end)
    end
    local items, missing -- Stock.build's: the stock items and the lines of rows left out.
    -- Perf round 18 (run35d: 'the slowest unit 21 ms (items)'): Stock.item_parts' parts each a unit of kind 'items',
    -- then the suits a unit of their own. A part that raises fails the read, as Stock.items did.
    local function item_unit(part)
        local ok, e = pcall(part)
        if not ok then fail('stock: ' .. tostring(e)) end
    end
    local function suits_unit()
        -- The suits on their own pcall: a raise there leaves the suits out, the head items stay. Required here:
        -- closet/suits.lua requires this file.
        local fine, suits, gone = pcall(function() return require('closet.suits').items(rows) end)
        if not fine then
            say(env, 'stock: suits left out: ' .. tostring(suits))
        else
            for id, it in pairs(suits) do items[id] = it end
            table.move(gone, 1, #gone, #missing + 1, missing)
            table.sort(missing)
        end
        for _, line in ipairs(missing) do say(env, 'stock: ' .. line) end
        push('cut', cut_unit)
    end
    function items_unit()
        local ok, parts, its, miss = pcall(Stock.item_parts, rows)
        if not ok then return fail('stock: ' .. tostring(parts)) end
        items, missing = its, miss
        for _, part in ipairs(parts) do push('items', item_unit, part) end
        push('suits', suits_unit)
        say(env, ('stock: the catalogue in %d unit(s), the suits in one of their own (perf round 18)'):format(#parts))
    end
    -- The two cut hairs with the stock hairs' controls: their materials (and parents) loaded, then hair_controls.
    local cut, cut_mats, cut_why = nil, {}, nil
    local function cut_material(path)
        if cut_mats[path] then return end
        local ok, object = pcall(env.load, path)
        if ok and object == false then return Stock.WAIT end
        if ok and object ~= nil then add_chain(cut_mats, path, object) end
    end
    local function cut_end()
        if mode == 'wanted' then return finish(paths) end
        for _, it in pairs(cut) do
            local v = it.Variants and it.Variants[1]
            if v then
                local slots = {}
                for i, path in pairs(v.Materials or {}) do
                    path = plain(path)
                    if path then slots[i] = path end
                end
                local configs = hair_controls(slots, cut_mats, function(line) say(env, 'stock: ' .. line) end)
                v.UserConfigs, it.UserConfigs = configs, configs
            end
        end
        -- A failed read leaves the stock rows out; the two cut hairs stay (the spec's one exception).
        if cut_why then return finish(cut, cut_why) end
        for id, it in pairs(cut) do items[id] = it end
        finish(items)
    end
    function cut_unit(why)
        cut_why = why
        cut = Cut.items(env)
        for _, it in pairs(cut) do
            local v = it.Variants and it.Variants[1]
            for _, path in pairs(v and v.Materials or {}) do
                path = plain(path)
                if path then push('material', cut_material, path) end
            end
        end
        push('controls', cut_end)
    end
    for i = 1, #Stock.TABLES do push('find', find_unit, i) end
    push('names', names_unit, 1)

    local stats = {steps = 0, units = 0, slowest = 0, kind = nil, what = nil}
    local slow = {} -- Each kind's slowest unit so far, in s.
    local function run(u) return u[2](u[3], u[4]) end
    local function step(budget)
        if not ended then
            budget = budget or math.huge
            stats.steps = stats.steps + 1
            local began, n = clock(), 0
            while not ended and at <= #q do
                local u = q[at]
                local s = slow[u[1]]
                if n > 0 and budget < math.huge and (s == nil or clock() - began + s >= budget) then break end
                at = at + 1
                local t = clock()
                local ran, e = pcall(run, u)
                if not ran then found = {}; error(e, 0) end
                if e == Stock.WAIT then at = at - 1; break end -- Its path is not in yet: again at the next step.
                local d = clock() - t
                if s == nil or d > s then slow[u[1]] = d end
                if stats.kind == nil or d > stats.slowest then
                    stats.slowest, stats.kind = d, u[1]
                    stats.what = type(u[3]) == 'string' and u[3] or nil
                end
                n, stats.units = n + 1, stats.units + 1
            end
            found = {}
            if not ended and at > #q then finish(nil, 'stock: the read ended with no answer') end
        end
        if ended then return true, answer[1], answer[2] end
        return false
    end
    return step, stats
end

-- The game's env, on the game thread: a table only while in memory, a material loaded when it is not, an FText's
-- words, an ItemStringTable key in the player's language through core/unreal.lua's game_text (KismetStringTableLibrary
-- IsRegisteredTableEntry, then KismetTextLibrary TextFromStringTable, its name string 0x1465b6d28).
local ITEM_STRINGS = '/Game/Local/Localize/ItemStringTable.ItemStringTable'
-- The game's other string tables, tried for a key ItemStringTable lacks (the Bayonetta suits' names, 27 Nov 2026):
-- their names are strings at 0x145bf8a68..0x145bf8be0, loaded from "/Game/Local/Localize/%s.%s" (0x145d4fec8, Ghidra,
-- build 26123051). One in memory only is asked (game_text needs it found).
local OTHER_STRINGS = {'StringTable_UI', 'CharacterStringTable', 'StringTable_Seq', 'QuestStringTable',
    'EffectStringTable', 'SkillStringTable', 'StringTable_Records', 'StringTable_Activity'}
local TABLE_LIB = '/Script/Engine.Default__KismetStringTableLibrary'
local TEXT_LIB = '/Script/Engine.Default__KismetTextLibrary'
-- Copy of core/unreal.lua's U.game_text: the string table and the two libraries are found through find, not UE4SS's
-- StaticFindObject (review of 083f44eb: tests/lua/main/idle_test.lua counted 18 StaticFindObject calls with EVE in a
-- world, the cut hairs' names asked in ItemStringTable and the 8 other tables). With closet/wiring.lua's find each
-- one is the soft path: FSoftObjectPath::ResolveObject 0x142b82f40 calls StaticFindObject 0x142b957b0 at 0x142b82f9a
-- with UObject's class (0x142bb0670), no outer and the whole path, so a library's default object is found as a table
-- (Ghidra, build 26123051). lib finds the libraries. nil while the table is not in memory or the key not registered, or
-- on any error.
local function game_text(find, lib, key, path)
    local good, text = pcall(function()
        if not find(path) then return nil end
        local id = FName(path, EFindName.FNAME_Find)
        if id:GetComparisonIndex() == 0 or not lib(TABLE_LIB):IsRegisteredTableEntry(id, key) then return nil end
        return U.text(lib(TEXT_LIB):TextFromStringTable(id, key))
    end)
    return good and text ~= '' and text or nil
end
-- find (review of 01c37afe: closet/wiring.lua gives core/unreal.lua's object_at, a name-hash find) -> the object in
-- memory or nil, for the find, the load, the string tables and their libraries; nil: UE4SS's StaticFindObject, a walk
-- of the object array, with the libraries found once a Lua load (core/unreal.lua's U.find).
-- async (perf round 19, closet/wiring.lua's read in steps): {ask = fn(path) (raises: no async route), loaded =
-- fn(path) -> true | false | nil (nil: cannot be told), clock = fn -> s, wait = s}. load then asks a path not in memory
-- async and answers false (its unit waits: Stock.WAIT) until it is in, for at most wait s. Then, or with no route, it
-- loads as before.
local text_said = false -- One line a Lua load: the string tables found through the find given.
function Stock.env(log,find,async)
    local given, lib = find ~= nil, find or U.find
    find=find or function(path) return U.valid(StaticFindObject(path)) end
    local asked = {} -- Each path asked async and not in yet: when it was asked.
    return {find = find, log = log,
        load = function(path)
            local t = asked[path]
            if t then
                local fine, l = pcall(async.loaded, path)
                if not fine then l = nil end
                if l == false and async.clock() - t < async.wait then return false end
                asked[path] = nil
                if l ~= true then pcall(LoadAsset, path) end -- The wait out, or a load that cannot be told.
                return find(path)
            end
            local o = find(path)
            if o then return o end
            if async and pcall(async.ask, path) then
                asked[path] = async.clock()
                return false
            end
            pcall(LoadAsset, path)
            return find(path)
        end,
        text = function(v)
            if type(v) == 'string' then
                if given and not text_said then
                    text_said = true
                    if log then
                        log('stock: string tables and their libraries found through the find given (review of 083f44eb)')
                    end
                end
                local words = game_text(find, lib, v, ITEM_STRINGS)
                for _, t in ipairs(OTHER_STRINGS) do
                    words = words or game_text(find, lib, v, '/Game/Local/Localize/' .. t .. '.' .. t)
                end
                return words
            end
            return U.text(v)
        end}
end

-- Stock.read, Stock.build and Stock.wanted: Stock.steps run to its end in one call (coop closet rescan, a page that
-- opens before the read in steps ended, coop closet probe's test 7).
local function to_end(env, mode)
    local _, a, b = Stock.steps(env, {mode = mode})()
    return a, b
end
function Stock.read(env) return to_end(env, 'read') end
function Stock.build(env) return to_end(env, 'build') end

-- Perf round 13 (run32: 'stock 5079 ms' in one closet pass at the first world, 178 synchronous LoadAsset calls of the
-- hair, ponytail, accessory and eye materials and meshes with the game frozen): the paths Stock.build would load that
-- are not in memory now, in its order, with nothing loaded and no line said. env.in_memory(path) -> the object while it
-- is in memory (a find that walks nothing), else nil. closet/wiring.lua asks them async before Stock.build. nil and why
-- when the tables do not read.
function Stock.wanted(env) return to_end(env, 'wanted') end

-- The async preload before Stock.build (closet/wiring.lua), one step a frame. o = {wanted = fn -> paths | nil, why
-- (Stock.wanted), ask = fn(path) (raises: no async route), loaded = fn(path) -> true | false | nil (nil: cannot be told),
-- clock, budget = s of asks or polls a step, wait = s at most, log}. The probe is a step of its own, then the asks, then
-- the polls in order. step() answers true once Stock.build may run: every path in, the wait out, or no async route
-- (the build then loads what is missing as before). One line at each end.
-- o.what names its lines (default 'closet stock'; the restore's preload, closet/wiring.lua, is 'closet restore').
-- Perf round 15 (run34: 'probe 43 ms' in one pass, the stock's tables read whole with every name looked up): wanted
-- may answer false while its probe goes on in steps (Stock.steps' 'wanted' mode): the probe is then a step a call.
-- Review of round 21 (run37a 19:18:46.92: 'closet key icons: 5 of 5 path(s) not in after 5 s', 9 of 10 found 190 ms
-- later: one path the game lacks held the poll): o.late(path, s) -> true for a path not in after its wait
-- (closet/wiring.lua's look_preload: closet/equip/studio.lua's Studio.late, kept in Dress.LATE). The poll goes past
-- such a path. At the wait's end each path left gets that verdict, a budget a step. Such paths are found once in and
-- never loaded on the game thread. No o.late (the stock read): the read loads what is missing, as before.
function Stock.preload(o)
    local what = o.what or 'closet stock'
    local stage, paths, i, t0 = 'probe', nil, 1, nil
    local probe_s, probes = 0, 0 -- The probe's time and steps.
    local late, loading = 0, 0 -- Paths not in after their wait (o.late); paths still loading at the wait's end.
    local function done(line)
        if line then o.log(line) end
        stage = 'done'
        return true
    end
    return function()
        if stage == 'done' then return true end
        local began = o.clock()
        if stage == 'probe' then
            local ok, p, why = pcall(o.wanted)
            probe_s, probes = probe_s + o.clock() - began, probes + 1
            if ok and p == false then return false end
            if not (ok and p) then return done(what .. ': no async preload: ' .. tostring(ok and why or p)) end
            paths = p
            o.log(('%s: %d path(s) to load asked async before the read (perf round 13; probe %.0f ms in %d pass(es), '
                .. 'perf round 15)'):format(what, #paths, probe_s * 1000, probes))
            if #paths == 0 then return done() end
            stage = 'ask'
            return false
        end
        if stage == 'ask' then
            while i <= #paths do
                local ok, e = pcall(o.ask, paths[i])
                if not ok then return done(what .. ': no async preload: ' .. tostring(e)) end
                i = i + 1
                if o.clock() - began >= o.budget then break end
            end
            if i > #paths then stage, i, t0 = 'wait', 1, o.clock() end
            return false
        end
        local out = stage == 'out' -- Past the wait (o.late): each path left gets its verdict.
        while i <= #paths do
            local l = o.loaded(paths[i])
            if l == nil then return done(what .. ': a load cannot be told: the read loads what is missing') end
            if not l then
                if o.late and o.late(paths[i], o.clock() - t0) then late = late + 1
                elseif out then loading = loading + 1
                else break end
            end
            i = i + 1
            if o.clock() - began >= o.budget then break end
        end
        local never = ': found once in, never loaded on the game thread (round 21)'
        if i > #paths and out then
            return done(('%s: %d of %d path(s) not in after %.0f s, %d of them still loading%s'):format(what,
                late + loading, #paths, o.wait, loading, never))
        end
        if i > #paths then
            if late == 0 then
                return done(('%s: %d path(s) in after %.0f ms'):format(what, #paths, (o.clock() - t0) * 1000))
            end
            return done(('%s: %d of %d path(s) in after %.0f ms, %d not in after their wait%s'):format(what,
                #paths - late, #paths, (o.clock() - t0) * 1000, late, never))
        end
        if not out and o.clock() - t0 >= o.wait then
            if o.late then stage = 'out'; return false end
            return done(('%s: %d of %d path(s) not in after %.0f s: the read loads them'):format(what, #paths - i + 1,
                #paths, o.wait))
        end
        return false
    end
end

return Stock
