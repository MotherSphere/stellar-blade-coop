-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: key hints beside and above SB's own hint bar (the studio camera's keys,
-- the Custom or Stock sort, Colour & options). Each hint is SB's WB_Common_IndicatorBtnDefault (ui/kit/parts.lua's
-- hint part: its label, its glyph by SB's resource action, not clickable unless it has an id) made by
-- WidgetBlueprintLibrary's Create in the pause menu's root canvas at fixed numbers: no geometry reads while paused.
-- The line is made again when the hints, their places or the pause menu change; a freed widget is never read
-- (U.valid then the full name). Never a notice.
--
-- o: {master=fn -> the pause menu|nil, controller=fn (default core/unreal.lua's), log, ps=fn -> false while SB reads a
--     pad whose glyphs are not PlayStation's (nil: no such read). For tests: key_texture=fn(key) -> Texture2D|nil,
--     pad_key=fn(ui_action) -> Gamepad_ key|nil, ps_path=fn(key) -> texture path|nil, ps_texture=fn(path),
--     sb_hints=fn -> SB's WB_Common_IndicatorBtnDefault_C widgets,
--     sb_bar=fn(menu) -> the width of SB's shown hint bar (0: none shown, nil: shown and not measured)}
-- Hints.new(o) -> {show(list), shown() -> list|nil, hovered() -> id|nil, stop()}: list {{label, icon, icon2, id=,
-- key=, text=, short=, base=}, ...} right to left from Hints.RIGHT (nil or empty: no line). icon 'None' draws the
-- label alone (the keyboard's words). A hint with an id is clickable: hovered() gives the id of the one under the
-- mouse (its IsHovered), for the page's click. short: the label used when the line does not fit two rows with the
-- full labels (Colour & options: 'Customize', approved by Schizo 1 Dec 2026). base: the hint's own label while label is a result message ('<preset> saved'): the line is laid out
-- with base, the message takes the room to its left (Hints.layout).
-- Schizo 1 Dec 2026: our hints and SB's bar take at most two rows, with the same gap between every two hints. Each
-- hint drawn is measured (its GetDesiredSize a frame after its Create, kept by label and glyphs); the line is laid out
-- again with the measured widths. Before a measure: Hints.width's estimate.
-- A keyboard hint with key (a texture name, 'C') puts SB's square key icon KeyIcon_KeyBoard_<key> (Hints.key_path) on
-- the Image that SB's own hints draw their key icons on (read from SB's live hints, never guessed, one line): only an
-- Image whose boxes are all drawn counts (icon_ps in SizeBox_1, dump of 8ed5d184). With the icon the label stands
-- alone. No icon or no such Image: the key's text (text, else key) before the label, so a hint is never blank. One dump a Lua
-- load names each widget of our first key hint and of SB's 'View Stats' hint (else SB's first hint with a key icon):
-- name, class, visibility, brush resource, text.
-- shortcut: IsHovered on SB's indicator made clickable is not seen in game yet, check it at the game check.
-- Hints.layout(list, o) -> {x, y, label, w, hide} of each, plus rows (the rows of ours) and over (more than two rows
-- with SB's bar): see Hints.layout. Hints.width(hint, keyed) -> its estimated width by its glyphs and label columns
-- (keyed: its key draws as SB's key icon), so a long label never runs under its neighbour.
local U=require('core.unreal')
local Widget=require('closet.equip.widget')
local Parts=require('ui.kit.parts')
local Debug=require('closet.debug')
local Hints={}

-- In the pause menu's root canvas units (3840 by 2160, 1920 px at scale 0.5): the row Y right-aligned one row above
-- SB's hint bar (y 1990 in the lobby's and the SBO menu's hint rows [R ui/kit/hub_view.lua HINT_Y,
-- online/session/ui/create.lua HINT_Y]), more rows ROW higher each, between LEFT (the studio half) and RIGHT.
-- shortcut: SB's own bar is not measured while paused, tune Y at the game check.
Hints.LEFT,Hints.RIGHT,Hints.Y,Hints.ROW=1920,3640,1880,90
-- SB's bar's row: the row of the lobby's and the SBO menu's hints, made to sit as SB's [R ui/kit/hub_view.lua HINT_Y].
-- shortcut: SB's bar's place is not read (geometry reads 0 while paused [V probe log P7]), tune at the game check.
Hints.BAR_Y=1990
-- A hint's width: PAD for its frame, GLYPH a glyph, COLUMN a column of its label (a CJK character two), GAP between
-- two. The old 78 a glyph and 17 a column [R tests/lua/ui/text_test.lua] ran 'Leave' past the right edge of 3840 and
-- overlapped the words (game check of 6b1fa8d): about twice that each. shortcut: estimated, no geometry while paused.
Hints.PAD,Hints.GLYPH,Hints.COLUMN,Hints.GAP=24,96,32,48
-- One button scheme, PlayStation's (Schizo 3 Dec 2026: 'circle, triangle, X and square'; 'I just want the button
-- icons to reflect the PlayStation button symbols'). SB draws a pad action's glyph for the pad it reads: PlayStation
-- glyphs for a DualSense (closet/wiring.lua's ps). On any other pad each pad hint of ours gets SB's own PlayStation
-- texture for its action. The exe names no glyph texture (Ghidra, build 26123051, 3 Dec 2026). The three steps are
-- game data read at run time (coop closet probe 11, game runs of 5ccd1f7b and afaff191, 3 Dec 2026):
--   the hint's action -> SB's UI action: the hint's InputAction1 once SetResourceAction ran (Positive gave
--     UI_FaceButton_Bottom, Negative UI_FaceButton_Right, each UI_ action itself). A second action is a UI_ action.
--   UI action -> pad key: the engine's InputSettings ActionMappings, the action's first Gamepad_ key
--     (UI_FaceButton_Bottom Gamepad_FaceButton_Bottom, UI_SpecialLeft Gamepad_Special_Left).
--   pad key -> texture: the AssetPath of the row Default_PS5_<key> of SB's UIKeyImageAssetTable
--     (/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_<key>).
-- The textures go on the hint's shown Images that hold a pad glyph (a texture under Hints.GLYPHS) in name order: the
-- first takes the first action, the next one the second. A step that gives nothing keeps SB's glyph, with one line.
-- shortcut: the table's tag SB's own hints use on a DualSense (Default, Item, HUD or ActionAssist rows) is not seen in
-- a log. Default's is used. Compare with a DualSense log.
Hints.INPUT='/Script/Engine.Default__InputSettings'
Hints.KEY_IMAGES='/Game/Local/Data/UIKeyImageAssetTable.UIKeyImageAssetTable'
Hints.PS_ROW='Default_PS5_'
Hints.GLYPHS='/Game/Art/UI/Texture/Interaction/'
-- The pad actions our lines use (closet/equip/page.lua). page_test checks every pad line against it.
Hints.ACTIONS={Positive=true,Negative=true,UI_FaceButton_Top=true,UI_FaceButton_Left=true,UI_LeftThumbstick=true,
    UI_RightThumbstick=true,UI_LeftTrigger=true,UI_SpecialLeft=true,UI_DPad_Left=true,UI_DPad_Right=true}
-- A table AssetPath as UE4SS reads it (Texture2D'/Game/...') to its object path; nil for none.
function Hints.asset_path(s)
    s=tostring(s or '')
    local p=s:match("'(.-)'") or s
    return p:find('^/') and p or nil
end
-- An object path in memory, or nil: core/unreal.lua's object_at (a name-hash find, no walk) once it can tell, else
-- UE4SS's StaticFindObject (a walk of the object array: 25 to 35 ms in game for a path not in memory).
local function find(p)
    local ok,x,told=pcall(function() return U.object_at(p,U.controller()) end)
    if ok and told~=nil then return x end
    return U.valid(StaticFindObject(p))
end
-- A UI action's Gamepad_ key from InputSettings' ActionMappings (read once a Lua load, at the first need), or nil.
local pad_keys=nil
function Hints.pad_key(a)
    if not pad_keys then
        -- Kept only after a whole walk of a found InputSettings: a failed read is tried again at the next need.
        local s=find(Hints.INPUT)
        if not s then return nil end
        local keys={}
        local ok=pcall(U.each,s.ActionMappings,function(_,m)
            -- A row that cannot be read is skipped; the others are kept.
            local okr,name,key=pcall(function()
                m=U.value_of(m)
                return U.text(m.ActionName),U.text(m.Key.KeyName)
            end)
            if okr and name and key and key:find('^Gamepad_') and not keys[name] then keys[name]=key end
        end)
        if not ok then return nil end
        pad_keys=keys
    end
    return pad_keys[a]
end
-- A pad key's PlayStation texture path: the AssetPath of SB's UIKeyImageAssetTable row Hints.PS_ROW..key, or nil.
-- The table is found once and kept while it lives. One that neither is in memory nor loads is asked once a Lua load.
local key_images,key_images_lost=nil,false -- {o, full}
function Hints.ps_path(key)
    local c=key_images
    local dt=c and U.valid(c.o)
    if dt and U.text(dt:GetFullName())~=c.full then dt=nil end
    if not dt and not key_images_lost then
        dt=find(Hints.KEY_IMAGES)
        if not dt and type(LoadAsset)=='function' then
            pcall(LoadAsset,Hints.KEY_IMAGES)
            dt=find(Hints.KEY_IMAGES)
        end
        key_images=dt and {o=dt,full=U.text(dt:GetFullName())} or nil
        key_images_lost=dt==nil
    end
    local row=dt and U.value_of(dt:FindRow(Hints.PS_ROW..key))
    return row and Hints.asset_path(U.text(row.AssetPath)) or nil
end
-- A texture by path: in memory, else after LoadAsset; nil when neither.
function Hints.ps_texture(p)
    local t=find(p)
    if not t and type(LoadAsset)=='function' then pcall(LoadAsset,p); t=find(p) end
    return t
end
-- Said once a Lua load; one constant, so the quiet frame's once() makes no string.
local PS_LINE="equip hints: SB reads a pad with no PlayStation glyphs: our pad hints get SB's PlayStation \z
    textures (one scheme, Schizo 3 Dec 2026)"
local WIDGETS='/Script/UMG.Default__WidgetBlueprintLibrary' -- Create(pc, class, pc) [R ui/kit/online_page.lua:462]
-- SB's keyboard key icons [R ui/kit/kit.lua KEY; game logs: KeyIcon_KeyBoard_F8, _Enter, _G].
Hints.KEY='/Game/Art/UI/Texture/Interaction/PC/KeyIcon_KeyBoard_'
Hints.SB_HINT='WB_Common_IndicatorBtnDefault_C' -- SB's own hints, the class of Parts.CLASS.hint.
Hints.SB_BAR='WB_Common_Indicator_C' -- SB's hint bar.
local IMAGE='/Script/UMG.Image'
function Hints.key_path(k) return Hints.KEY..k..'.KeyIcon_KeyBoard_'..k end
-- The keys our lines draw (closet/equip/page.lua's key= hints), preloaded one a frame (preload_next):'s first
-- show spent about 55 of its 66 ms of hints in one LoadAsset of KeyIcon_KeyBoard_C.
Hints.KEYS={'C','V','BackSpace','F','Right','G','N','P','Enter','Escape'}
-- Copy of closet/equip/icons.lua's holder: RF_Public; EInternalObjectFlags::RootSet [R ui/kit/pause_tab.lua:51].
local PUBLIC,ROOT_SET=0x1,0x40000000
-- A root-set UImage whose brush references t, so the collector keeps the key icon while no hint of ours draws it.
-- find (preload_next's): the Image class through it when it answers, else once a Lua load (core/unreal.lua's U.find).
local function default_hold(t,find)
    local cls=find and U.valid(find(IMAGE)) or U.find(IMAGE)
    local img=U.valid(StaticConstructObject(cls,t:GetOuter(),FName('None'),PUBLIC,ROOT_SET))
    if img then img:SetBrushFromTexture(t,false) end
    return img
end

local function full(x) return U.text(x:GetFullName()) end
local function columns(text)
    local n=0
    for _,c in utf8.codes(text) do n=n+((c>=0x1100 and c<=0xFFE6) and 2 or 1) end
    return n
end
-- A key hint is a glyph wide (keyed), or its key's text wide when no icon comes.
function Hints.width(h,keyed)
    local glyphs=(h[2]~='None' and 1 or 0)+(h[3] and 1 or 0)
    local key=h.key and (keyed and Hints.GLYPH or math.max(Hints.GLYPH,columns((h.text or h.key)..'  ')*Hints.COLUMN)) or 0
    return Hints.PAD+glyphs*Hints.GLYPH+key+columns(h[1])*Hints.COLUMN
end
-- The Images of w's tree by name, a Collapsed or Hidden widget and its children left out (closet/equip/widget.lua).
local function images(w) return Widget.images(w,true) end
local function resource(img)
    local ok,r=pcall(function() return U.text(U.valid(img.Brush.ResourceObject):GetFullName()) end)
    return ok and r or 'none'
end
-- Each widget of w's tree as one line each (name, class, visibility, shown, brush resource, text), at most 60.
function Hints.tree_lines(w)
    local out={}
    local function go(v,depth)
        v=U.valid(v)
        if not v or #out>=60 then return end
        local bits={U.text(v:GetFName()) or '?'}
        pcall(function() local c=v:GetClass() bits[#bits+1]='class '..tostring(U.text(c:GetFName())) end)
        pcall(function() bits[#bits+1]='vis '..tostring(v:GetVisibility()) end)
        pcall(function() bits[#bits+1]=v:IsVisible() and 'shown' or 'hidden' end)
        local ok,r=pcall(function() return U.valid(v.Brush.ResourceObject) end)
        if ok and r then bits[#bits+1]='resource '..resource(v) end
        pcall(function() local t=U.text(v:GetText()) if t and t~='' then bits[#bits+1]='text '..t end end)
        out[#out+1]=string.rep('.',depth)..table.concat(bits,' ')
        pcall(function()
            local tree=U.valid(v.WidgetTree)
            if tree then go(tree.RootWidget,depth+1) end
        end)
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i),depth+1) end
    end
    go(w,0)
    return out
end
-- The rows, bottom up: 1 SB's bar's row (BAR_Y) left of SB's shown bar (o.bar its width, 0 none shown; nil: shown
-- and not measured, the row not ours), 2 the row above (Y), then ROW higher each (over: past two rows with SB's bar).
-- Right to left from each row's right end, GAP between every two hints; a hint that would pass LEFT goes to the next
-- row. A line that does not fit two rows is laid out again with each hint's short label where it is narrower. A
-- line that still does not fit goes on up (over), never over another hint. A hint with base is placed
-- by its base label's width; its label (a message) runs left from its right end (at most to LEFT, then right from
-- LEFT) over the hints of its row there, which are hidden (hide). o.width(hint) -> its width (default Hints.width).
-- fit: each hint goes on the lowest row with room for it (a short hint fills SB's row after a long one passed it).
local function plan(list,o,short,fit)
    local width=o.width or Hints.width
    local function row(k)
        if k==1 then
            if o.bar==nil then return nil end
            return {y=Hints.BAR_Y,right=Hints.RIGHT-(o.bar>0 and o.bar+Hints.GAP or 0),k=1}
        end
        return {y=Hints.Y-(k-2)*Hints.ROW,right=Hints.RIGHT,k=k}
    end
    local out,k,r,top={},nil,nil,0
    local opened={}
    local function next_row()
        repeat k=(k or 0)+1; r=row(k) until r
        r.used=false
        opened[#opened+1]=r
    end
    next_row()
    for i,h in ipairs(list) do
        local label=h[1]
        local w=width(setmetatable({[1]=h.base or label},{__index=h}))
        if short and h.short and not h.base then -- Its short label only where it is narrower.
            local ws=width(setmetatable({[1]=h.short},{__index=h}))
            if ws<w then label,w=h.short,ws end
        end
        local at=nil
        if fit then for _,q in ipairs(opened) do if not at and q.right-w>=Hints.LEFT then at=q end end end
        if not at then
            while r.right-w<Hints.LEFT and (r.used or r.right<Hints.RIGHT) do next_row() end
            at=r
        end
        local x=math.max(Hints.LEFT,at.right-w)
        out[i]={x=x,y=at.y,label=label,w=w,k=at.k}
        at.right,at.used,top=x-Hints.GAP,true,math.max(top,at.k)
    end
    -- A message over its neighbours: its real width from its right end; the hints of its row it covers hidden.
    for i,h in ipairs(list) do
        if h.base then
            local a=out[i]
            local real=width(setmetatable({[1]=a.label},{__index=h}))
            if real>a.w then
                a.x,a.w=math.max(Hints.LEFT,a.x+a.w-real),real
                -- Placed at LEFT it also runs right over the hints before it in the list.
                for j,b in ipairs(out) do
                    if j~=i and b.k==a.k and b.x+b.w+Hints.GAP>a.x and b.x<a.x+a.w+Hints.GAP then b.hide=true end
                end
            end
        end
    end
    out.rows,out.over=0,top>2
    local seen={}
    for _,a in ipairs(out) do if not seen[a.k] then seen[a.k]=true; out.rows=out.rows+1 end end
    return out
end
-- S2 (sweep of c972e17c): over two rows the line is tried with the short labels, then each hint on the lowest row
-- with room (full labels, then short ones); the first that fits two rows, else the one with the fewest rows.
function Hints.layout(list,o)
    o=o or {}
    local out=plan(list,o,false)
    if not out.over then return out end
    local has=false
    for _,h in ipairs(list) do if h.short then has=true end end
    local tries=has and {{true,false},{false,true},{true,true}} or {{false,true}}
    for _,t in ipairs(tries) do
        local cut=plan(list,o,t[1],t[2])
        if not cut.over then return cut end
        if cut.rows<out.rows then out=cut end
    end
    return out
end

-- Measured in game (hints 2-3 ms each frame in): a line found drawn, placed and measured is not read again (its
-- widths, SB's bar, the layout) for QUIET s while the list and the pause menu object stay the same.
Hints.QUIET=0.25
-- (the first show's hints 10 ms in, a Create each hint): a line is drawn a part a frame. A show
-- makes hints until BUDGET s passed (one at least); the next show of the same line, menu and places goes on.
Hints.BUDGET=0.004
-- Measured in game (hints 0.2 KB a pass idle): our hints and SB's bars are checked by address, their full names
-- (a new string each) once a Hints.NAMED s, the pause menu's for SB's bars too.
Hints.NAMED=1
-- Measured in game (hints 0.3 KB a pass idle on the top screen, SB's bars read each Hints.QUIET s): s between two
-- checks of a quiet line while the page reads no input (show's still).
Hints.STILL=1
function Hints.new(o)
    local log=o.log or function() end
    local clock=o.clock or os.clock
    local quiet_s,quiet_m,quiet_until=nil,nil,-math.huge
    -- Measured in game (hints 0.2 KB a pass idle): SB's bar width the quiet line was laid out on; at the end of a
    -- QUIET s the same line on the same menu over the same bar with its hints alive rests again with no layout.
    local quiet_bar=nil
    local still_said,quiet_long=false,false -- quiet_long: the quiet window is a Hints.STILL one.
    local function id_of(x)
        local ok,at=pcall(U.address,x)
        return ok and at or tostring(x)
    end
    -- A kept widget k ({w, full, at, named}) still the one kept: its address each call, its full name once a
    -- Hints.NAMED s (another object at a freed one's address shows then).
    local named_said=false
    local function alive(k)
        local w=U.valid(k.w)
        if not (w and id_of(w)==k.at) then return false end
        local now=clock()
        if k.named and now<k.named then
            if not named_said then
                named_said=true
                log('equip hints: hints checked by address, full names once a Hints.NAMED s')
            end
            return true
        end
        k.named=now+Hints.NAMED
        return full(w)==k.full
    end
    local controller=o.controller or U.controller
    local kept={} -- {w, full, at, named, id, sig, label, est}: the hints drawn.
    local sig,mname,placed=nil,nil,nil -- The list, the pause menu and the places they were drawn for.
    local rest=nil -- A line part drawn: {i=its next hint, at=its layout, list, s, menu, m}.
    local said=false
    local told={}
    local function once(m) if not told[m] then told[m]=true; log(m) end end
    local key_texture=o.key_texture or function(k)
        local p=Hints.key_path(k)
        local t=U.valid(StaticFindObject(p))
        if not t and type(LoadAsset)=='function' then pcall(LoadAsset,p); t=U.valid(StaticFindObject(p)) end
        return t
    end
    local sb_hints=o.sb_hints or function() return FindAllOf and FindAllOf(Hints.SB_HINT) or {} end
    local hold=o.hold or default_hold
    -- The Image name SB's hints draw key icons on (nil: not read yet, false: SB's hints read and none holds one).
    local key_img=nil
    local function key_image()
        if key_img~=nil then return key_img or nil end
        local count,seen,any={},{},false
        U.each(sb_hints() or {},function(_,w)
            w=U.valid(w)
            if not w then return end
            any=true
            for name,img in pairs(images(w)) do
                local r=resource(img)
                if r:find('KeyIcon_KeyBoard_',1,true) then count[name]=(count[name] or 0)+1 end
                if #seen<12 then seen[#seen+1]=name..'='..r end
            end
        end)
        local n=0
        for name,c in pairs(count) do if c>n then key_img,n=name,c end end
        if key_img then log("equip hints: key icons on SB's Image "..key_img)
        else
            once("equip hints: no key icon Image in SB's hints: "..(#seen>0 and table.concat(seen,', ') or 'none'))
            if any then key_img=false end -- SB's hints read: not walked again at each hint.
        end
        return key_img or nil
    end
    -- One dump a Lua load: our first key hint and SB's 'View Stats' hint (else SB's first with a key icon).
    local dumped=false
    local function dump(ours)
        if dumped then return end
        dumped=true
        for _,l in ipairs(Hints.tree_lines(ours)) do log('equip hints: ours '..l) end
        local pick,any=nil,nil
        U.each(sb_hints() or {},function(_,w)
            w=U.valid(w)
            if not w or pick then return end
            for _,k in ipairs(kept) do if k.w==w then return end end
            local lines=Hints.tree_lines(w)
            local all=table.concat(lines,';')
            if all:find('View Stats',1,true) then pick=lines
            elseif not any and all:find('KeyIcon_KeyBoard_',1,true) then any=lines end
        end)
        pick=pick or any
        if not pick then log("equip hints: no SB hint with 'View Stats' or a key icon to dump") return end
        for _,l in ipairs(pick) do log("equip hints: SB's "..l) end
    end
    -- Each key's texture {o, full}, or false: none (asked once a key). (game check of 0a043523: a crash at
    -- SB+0x3c777d7 in FUN_143c776d0 under FUN_142c90750, the Slate paint that reads a widget's brush at +0x2d8 and
    -- that brush's ResourceObject at +0x48, here a freed object): a key icon only
    -- our hints draw is held only by our hint's Image, so the collector frees it once that hint is gone. A cached
    -- texture is used only while it reads valid with its own full name, else it is found again (LoadAsset).
    -- find (preload_next's): the texture in memory through it, no LoadAsset; one it does not give is left for the
    -- first show.
    local texs={}
    local function texture(k,find)
        local c=texs[k]
        if c and not (U.valid(c.o) and full(c.o)==c.full) then
            once('equip hints: key icon '..k..' was freed since its last hint: found again')
            c=nil
        end
        if c==nil then
            local t
            if find then
                t=U.valid(find(Hints.key_path(k)))
                if not t then return nil end
            else t=U.valid(key_texture(k)) end
            c=t and {o=t,full=full(t)} or false
            texs[k]=c
            if t then pcall(hold,t,find) end -- Kept alive: the freed texture is not found again at each later hint.
        end
        if not c then once('equip hints: no key icon '..Hints.key_path(k)..': its text kept') end
        return c and c.o or nil
    end
    -- PlayStation glyphs on a pad that is no DualSense (Hints.pad_key, ps_path, ps_texture; each replaced in tests).
    local pad_key=o.pad_key or Hints.pad_key
    local ps_path=o.ps_path or Hints.ps_path
    local ps_texture=o.ps_texture or Hints.ps_texture
    -- Each UI action's PlayStation texture {o, full}, or false: none (found once an action, held as the key icons
    -- are: the freed brush resource).
    local glyphs,glyphs_menu={},nil -- glyphs_menu: the pause menu's full name its misses were asked in.
    local function ps_glyph(a)
        local c=glyphs[a]
        if c and not (U.valid(c.o) and full(c.o)==c.full) then c=nil end
        if c==nil then
            local key=pad_key(a)
            local p=key and ps_path(key)
            local t=p and U.valid(ps_texture(p))
            c=t and {o=t,full=full(t)} or false
            glyphs[a]=c
            if t then
                pcall(hold,t)
                log('equip hints: PlayStation glyph of '..a..': '..key..' '..p)
            else
                once('equip hints: no PlayStation glyph for '..a..' (pad key '..tostring(key)..', texture '
                    ..tostring(p)..'): its glyph stays SB\'s')
            end
        end
        return c and c.o or nil
    end
    -- After SB filled hint w of h: SB's PlayStation textures on its pad glyph Images, icon_ps for action 1 and
    -- icon_ps_2 for action 2 (the widget's fields, probe 11). A field's Image is used while shown with an Interaction
    -- glyph or with none: SB has no glyph of its own for UI_SpecialLeft (Make preview, Save preset) and draws a blank
    -- white dot there on every pad (Schizo's DualSense screenshot, 3 Dec 2026; SB's touchpad textures are a dotted
    -- trapezoid, read from the game's paks). A keyboard key Image is never used. Without those fields the shown glyph
    -- Images in name order are used. blank (a DualSense): only a field's Image that shows no KeyIcon_DualSense_
    -- texture is drawn on, SB's own glyphs stay. SB's white dot is an Interaction texture of its own (the game run of
    -- 4 Dec 2026 skipped it as a glyph), so a DualSense glyph is told by its name, not by its folder.
    local function ps_draw(w,h,blank)
        local acts={}
        local ok1,a1=pcall(function() return U.text(w.InputAction1) end)
        acts[1]=ok1 and a1 and a1~='' and a1~='None' and a1 or nil
        if not acts[1] then once('equip hints: '..h[2]..' gave no InputAction1: its glyph stays SB\'s') end
        if h[3] and h[3]:find('^UI_') then acts[2]=h[3] end
        local all,names=images(w),{}
        for name,img in pairs(all) do
            local r=resource(img)
            if r:find(Hints.GLYPHS,1,true) and not r:find('KeyIcon_KeyBoard_',1,true) then names[#names+1]=name end
        end
        table.sort(names)
        local field={'icon_ps','icon_ps_2'}
        for i,a in pairs(acts) do
            -- The field's Image by its name in the tree (a UE4SS object read twice is two Lua values).
            local okf,fname=pcall(function() local f=U.valid(w[field[i]]) return f and U.text(f:GetFName()) end)
            local img
            if okf and fname then
                img=all[fname]
                local r=img and resource(img) or ''
                if r:find('KeyIcon_KeyBoard_',1,true) or (blank and r:find('KeyIcon_DualSense_',1,true)) then
                    img=nil
                elseif blank and img then
                    once('equip hints: '..a..' on a DualSense: SB showed '..(r~='' and r or 'no texture')
                        ..': our PlayStation glyph drawn on it')
                end
            elseif blank then
                once('equip hints: no '..field[i]..' Image in our hint for '..a..": SB's glyph stays")
            else img=names[i] and all[names[i]] end
            local t=img and ps_glyph(a)
            if t then img:SetBrushFromTexture(t,false)
            elseif not img and not blank then
                once('equip hints: no pad glyph Image '..i..' in our hint for '..a..": SB's glyph")
            end
        end
    end
    -- The drawn widths (GetDesiredSize) by a hint's label and glyphs; the estimate until one is measured.
    -- S2 (sweep of c972e17c): a label never drawn (Customize) kept its raw estimate, wider than the drawn ones
    -- (0.69 to 0.77 of it in the game logs), so the short label never fitted: an unmeasured hint's estimate is scaled
    -- by the drawn widths' sum over their estimates' sum.
    local measured={}
    local got,est=0,0 -- The measured widths' sum and their raw estimates' sum.
    local function hsig(h,label) return label..'|'..h[2]..'|'..(h[3] or '')..'|'..(h.key or '') end
    local function raw(h) return Hints.width(h,h.key~=nil and texture(h.key)~=nil) end
    local function width(h) return measured[hsig(h,h[1])] or raw(h)*(est>0 and got/est or 1) end
    -- Each hint drawn: its desired width once Slate measured it (0 on its Create's frame).
    local function measure()
        for _,k in ipairs(kept) do
            local ok,x=pcall(function()
                return alive(k) and tonumber(k.w:GetDesiredSize().X) or 0
            end)
            if ok and x and x>0 and math.abs((measured[k.sig] or 0)-x)>0.5 then
                if not measured[k.sig] then
                    log(('equip hints: %s measured %.0f wide (estimate %.0f)'):format(k.label,x,k.est))
                    got,est=got+x,est+k.raw
                end
                measured[k.sig]=x
            end
        end
    end
    -- SB's shown hint bar's width in menu m (its bar found once a menu): 0 none shown, nil shown and not
    -- measured or wider than our half. One line a width a Lua load names the bar, its desired size and its slot.
    local bars,bars_in={},nil
    local bars_at,bars_till=nil,-math.huge -- The menu's address and when its full name is read again.
    local bar_said={} -- The widths of SB's bar logged.
    local sb_bar=o.sb_bar or function(m)
        local m_at,now=id_of(m),clock()
        if m_at~=bars_at or now>=bars_till then
            local menu=full(m)
            bars_at,bars_till=m_at,now+Hints.NAMED
            if bars_in~=menu then
                bars,bars_in={},menu
                -- The menu's WB_Common_Indicator, read by name as SB reads it (closet/equip/page.lua's hint_bars);
                -- the walk only for a menu without it.
                local okb,named=pcall(function() return U.valid(m.WB_Common_Indicator) end)
                local function add(_,w)
                    w=U.valid(w)
                    if w then bars[#bars+1]={w=w,full=full(w),at=id_of(w),named=now+Hints.NAMED} end
                end
                if okb and named then add(nil,named)
                else U.each(FindAllOf and FindAllOf(Hints.SB_BAR) or {},add) end
            end
        end
        local most=0
        for _,b in ipairs(bars) do
            local ok,shown=pcall(function() return alive(b) and b.w:IsVisible() end)
            if ok and shown then
                local okx,x=pcall(function() return tonumber(b.w:GetDesiredSize().X) or 0 end)
                x=okx and x or 0
                -- One line a width (S2: the Nano Suit list's bar is not known to be the top screen's 1086).
                if not bar_said[math.floor(x)] and x>0 then
                    bar_said[math.floor(x)]=true
                    local bits={}
                    pcall(function() local s=b.w:GetDesiredSize() bits[#bits+1]=('desired %.0fx%.0f'):format(s.X,s.Y) end)
                    pcall(function() local v=b.w.Slot:GetPosition() bits[#bits+1]=('slot at %.0f,%.0f'):format(v.X,v.Y) end)
                    pcall(function() local v=b.w.Slot:GetSize() bits[#bits+1]=('size %.0f,%.0f'):format(v.X,v.Y) end)
                    pcall(function() local v=b.w.Slot:GetAlignment() bits[#bits+1]=('alignment %.2f,%.2f'):format(v.X,v.Y) end)
                    log("equip hints: SB's bar "..b.full..' '..table.concat(bits,' '))
                end
                if not (x>0 and x<=Hints.RIGHT-Hints.LEFT) then return nil end
                most=math.max(most,x)
            end
        end
        return most
    end
    local function drop()
        for _,k in ipairs(kept) do
            pcall(function() if alive(k) then k.w:RemoveFromParent() end end)
        end
        kept,sig,mname,placed,rest={},nil,nil,nil,nil
        quiet_s,quiet_until=nil,-math.huge
    end
    local function live()
        for _,k in ipairs(kept) do if not alive(k) then return false end end
        return true
    end
    local self={}
    local now=nil
    local build -- The line's next part (below).
    -- One key icon of Hints.KEYS looked up (LoadAsset when not in memory) and held a call. find(path) -> the object in
    -- memory or nil: the lookup goes through it alone (closet/wiring.lua: core/unreal.lua's object_at after an async
    -- load in a world). true while keys remain; one line at the end.
    local next_key,pre_ms,pre_n=1,0,0
    function self.preload_next(find)
        local k=Hints.KEYS[next_key]
        if not k then return false end
        next_key=next_key+1
        local t0=clock()
        if texture(k,find) then pre_n=pre_n+1 end
        pre_ms=pre_ms+(clock()-t0)*1000
        if Hints.KEYS[next_key] then return true end
        log(('equip hints: key icons preloaded: %d of %d in %.0f ms, one a frame%s'):format(pre_n,#Hints.KEYS,pre_ms,
            find and ', found by their soft path after an async load in a world' or ''))
        return false
    end
    -- The paths of Hints.KEYS, for closet/wiring.lua's async load.
    function self.key_paths()
        local out={}
        for i,k in ipairs(Hints.KEYS) do out[i]=Hints.key_path(k) end
        return out
    end
    -- The line's signature as a number (a string of the whole line was built every frame): ver goes up
    -- when a hint's label, glyphs, id or key differ from the last call's line, kept flat in prev (5 values a hint).
    local ver,prev,prev_n=0,{},-1
    local function version(list)
        local n=list and #list or 0
        local same=n==prev_n
        for i=1,n do
            local h,j=list[i],(i-1)*5
            if same and not (prev[j+1]==h[1] and prev[j+2]==h[2] and prev[j+3]==h[3] and prev[j+4]==h.id
                and prev[j+5]==h.key) then same=false end
            prev[j+1],prev[j+2],prev[j+3],prev[j+4],prev[j+5]=h[1],h[2],h[3],h.id,h.key
        end
        prev_n=n
        if not same then ver=ver+1 end
        return ver
    end
    -- still (closet/equip/page.lua: no input for its SENSE s): a quiet line is checked once a Hints.STILL s.
    function self.show(list,still)
        list=list and #list>0 and list or nil
        local v=version(list)
        -- A pad with no PlayStation glyphs: the line is drawn again with SB's PlayStation textures (ps_draw).
        local psd=list and o.ps and o.ps()==false or false
        -- A DualSense: SB's glyphs stay, a blank one (SB's white dot) gets SB's PlayStation texture (ps_draw's blank).
        local psb=list and not psd and o.ps and o.ps()==true or false
        local s=list and v*3+(psd and 1 or psb and 2 or 0) or nil
        if psd then once(PS_LINE) end
        local m=o.master and U.valid(o.master())
        local m_id=m and id_of(m)
        if s==quiet_s and m_id==quiet_m and s~=nil then
            if clock()<quiet_until and (still or not quiet_long) then return end -- Input ends a still window.
            local okb,bar=pcall(sb_bar,m)
            if (okb and bar or nil)==quiet_bar and live() then
                quiet_until,quiet_long=clock()+(still and Hints.STILL or Hints.QUIET),still==true
                if still and not still_said then
                    still_said=true
                    log('equip hints: a quiet line checked once a Hints.STILL s with no input')
                end
                return
            end
        end
        local menu=m and full(m)
        if s==sig and menu==mname and live() then measure() end
        local at,p,bar_w=nil,nil,nil
        if list and m then
            local okb,bar=pcall(sb_bar,m)
            bar_w=okb and bar or nil
            at=Hints.layout(list,{width=width,bar=bar_w})
            local bits={}
            for i,a in ipairs(at) do bits[i]=a.label..'@'..a.x..','..a.y..(a.hide and 'h' or '') end
            p=table.concat(bits,';')
            if at.over then once('equip hints: the line takes '..at.rows..' rows of ours: '..p) end
        end
        if rest and s==rest.s and menu==rest.menu and p==placed and live() then return build() end
        if s==sig and menu==mname and p==placed and live() then
            local all=true
            for _,k in ipairs(kept) do all=all and measured[k.sig]~=nil end
            if all then quiet_s,quiet_m,quiet_until,quiet_bar,quiet_long=s,m_id,clock()+Hints.QUIET,bar_w,false end
            return
        end
        drop()
        now,placed=list,p
        if not (list and m) then return end
        -- A new pause menu asks again for the actions that had no PlayStation glyph; a new line of the same menu does
        -- not.
        if menu~=glyphs_menu then
            glyphs_menu=menu
            for a,c in pairs(glyphs) do if c==false then glyphs[a]=nil end end
        end
        rest={i=1,at=at,list=list,s=s,menu=menu,m=m,psd=psd,psb=psb}
        return build()
    end
    -- The line's next hints from rest.i until BUDGET s passed; the last one sets the line drawn (sig, mname).
    build=function()
        local r,t0=rest,clock()
        local list,at,m=r.list,r.at,r.m
        local ok,why=pcall(function()
            local root=assert(U.valid(U.valid(m.WidgetTree).RootWidget),'the pause menu has no root widget')
            local pc=assert(controller(),'no player controller')
            local found,cls=pcall(U.find,Parts.CLASS.hint) -- Kept while it lives: no array walk at each rebuild.
            cls=assert(found and cls,'no '..Parts.CLASS.hint)
            while r.i<=#list do
                if r.i>1 and clock()-t0>=Hints.BUDGET then return end
                local i,h=r.i,list[r.i]
                r.i=r.i+1
                if not at[i].hide then
                    local label=at[i].label
                    local tex=h.key and texture(h.key)
                    local name=tex and key_image()
                    -- No icon to draw the key with: its text before the label, so a hint is never blank.
                    local spoken=h.key and not name and ((h.text or h.key)..'  '..label)
                    local spec=Parts.hint(at[i].x,at[i].y,spoken or label,h[2],h[3])
                    local w=assert(U.valid(U.find(WIDGETS):Create(pc,cls,pc)),'Create gave no hint')
                    local one=setmetatable({[1]=label},{__index=h})
                    kept[#kept+1]={w=w,full=full(w),at=id_of(w),named=clock()+Hints.NAMED,id=h.id,sig=hsig(h,label),label=label,est=width(one),raw=raw(one)}
                    local slot=assert(U.valid(root:AddChildToCanvas(w)),'the root took no hint')
                    slot:SetPosition({X=spec.x,Y=spec.y})
                    slot:SetAutoSize(true)
                    spec.fill(w)
                    if (r.psd or r.psb) and h[2]~='None' then
                        local okd,e=pcall(ps_draw,w,h,r.psb)
                        if not okd then once('equip hints: PlayStation glyphs: '..tostring(e)) end
                    end
                    if h[2]=='None' and not name then
                        -- SB's hint draws a white dot on its key Image for the action 'None'; words alone collapse
                        -- that Image's SizeBox (SizeBox_1 > Overlay_0 > icon_ps, dump of 635127f9).
                        local img=key_image() and images(w)[key_image()]
                        local box=img
                        for _=1,3 do
                            local up=box and U.valid(box:GetParent())
                            if not up then break end
                            box=up
                            if tostring(U.text(up:GetFName())):find('^SizeBox') then break end
                        end
                        if box and not tostring(U.text(box:GetFName())):find('^SizeBox') then box=img end
                        if box then pcall(function() box:SetVisibility(1) end) end -- Collapsed.
                    end
                    if name then
                        local img=images(w)[name]
                        if img then
                            img:SetBrushFromTexture(tex,false)
                            pcall(function() img:SetVisibility(4) end) -- SelfHitTestInvisible: shown.
                        else
                            once('equip hints: no Image '..name..' in our hint: the key as text')
                            pcall(function() w:SetText(FText((h.text or h.key)..'  '..label)) end)
                        end
                    end
                    if h.key and Debug.on then dump(w) end -- coop closet debug
                    if h.id then w:SetButtonClickable(true) end
                end
            end
        end)
        if ok then
            if r.i>#list then rest,sig,mname=nil,r.s,r.menu end
            return
        end
        drop()
        if not said then said=true; log('equip hints: '..tostring(why)) end
    end
    function self.shown() return now end
    function self.hovered()
        for _,k in ipairs(kept) do
            local id=k.id
            if id then
                local ok,on=pcall(function() return alive(k) and k.w:IsHovered() end)
                if ok and on then return id end
            end
        end
        return nil
    end
    function self.stop() drop(); now=nil end
    return self
end

return Hints
