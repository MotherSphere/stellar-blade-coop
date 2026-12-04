-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copied from closet/ui/hud.lua (November 2026), the SBO menu's entry: the chat glyph (icons/chat.png), then the
-- buttons that open the chat.
-- The SBO menu's entry in the HUD's item column, where gun mode's entry would start (gun mode's moves right of it by
-- lead()): the chat glyph (a speech bubble), then the buttons that open the chat: on a pad SB's PlayStation LB glyph,
-- then its D-pad Left glyph (pad chat, LB held then D-pad Left: main/input.lua), on every pad (one scheme, Schizo
-- 3 Dec 2026); on the keyboard its key (Enter). D-pad Left alone stays the game's. The glyph is imported at run time
-- with ImportFileAsTexture2D as closet/ui/view.lua imports its glyphs. The key follows the game's own D-pad marker:
-- the chat key's icon on the game's own key cell (btn_PcEmpty), the way the marker shows Q and R. Sizes come
-- from the game's own widgets (the key icon from btn_up, the hanger from the heal item's icon), so the entry scales
-- with the HUD. It is the HUD's own child (Overlay_ItemSlot), so it shows and hides with the HUD. Its parts are found
-- by name in the HUD's widget trees (Hud.PARTS, ed6385e6), so the look for the HUD on screen is the only walk of the
-- object array, made again only when no HUD was usable, every Hud.RETRY s. While the keep holds SB's HUD class, a hook
-- on its Construct names each new HUD: the entry is built at the first tick that HUD is on screen, with no walk
-- (d2de021b). An earlier Lua load's widgets in that HUD (Ctrl+R) are taken again, never made over. Every widget kept is
-- checked by its path before it is used, as a map change frees them and another object can then sit at a freed address
-- and pass IsValid (ed6385e6).
local Keep=require('core.keep')
local U=require('core.unreal')
local Hud={}

Hud.GAP=6         -- HUD units between the D-pad marker and gun mode's entry. The same gap separates its parts
Hud.KEY_SIZE=30   -- the key or pad glyph, until the game's btn_up has a drawn size
Hud.ICON_SIZE=34  -- the hanger icon, until the heal item's icon has a drawn size
-- Between our key and gun mode's key: as close as the D-pad marker's own glyphs sit (Schizo, 27 Nov 2026).
Hud.SPACE=2
-- The arrow beside the key on the keyboard, pointing at the entry's item: SB's own small triangle (base paks of
-- 26123051: /Game/Art/UI/Texture/Common/theater_subtitle_arrow, 61x32, white, pointing down), turned with
-- UWidget.SetRenderTransformAngle (native table entry 0x146203110: name 0x1461fff48, exec 0x143d75990 reads one float
-- into the widget's RenderTransform.Angle at +0xa8 and calls FUN_143d02f20, the transform update; Ghidra, 27 Nov 2026).
-- ARROW_W wide, half as high. The pad's D-pad glyphs point by themselves: no arrow there.
Hud.ARROW='/Game/Art/UI/Texture/Common/theater_subtitle_arrow.theater_subtitle_arrow'
Hud.ARROW_W,Hud.ARROW_PAD,Hud.ARROW_ANGLE=12,2,90 -- 90: the down arrow turned to point left, at the hanger
-- Below the health bars, on gun mode's row: the entry's centre this many marker heights below the marker's centre.
Hud.DOWN=1.5
-- s between two looks for the HUD while none on screen could take the entry: each look walks the object array once
-- (FindAllOf of WB_MainHUD_Master_C). A HUD whose item column could not be used is not tried again: only a new HUD is.
-- After a build the next look waits Hud.AGAIN s: a new HUD (a map change) gets the entry within that time.
Hud.RETRY,Hud.AGAIN=10,2
-- SB's HUD class (base paks of 26123051: /Game/Art/UI/Widget/HUD/WB_MainHUD_Master holds WB_MainHUD_Master_C, an
-- SBUserWidget whose own Construct overrides UserWidget's). Kept for the game run, so its hooked Construct stays.
Hud.HUD='/Game/Art/UI/Widget/HUD/WB_MainHUD_Master.WB_MainHUD_Master_C'
Hud.FRESH=30 -- s a HUD named by its Construct is checked for the screen before the looks alone go on
-- The game's widgets the entry uses, by their names in SB's HUD (the paks of 26123051): in WB_MainHUD_Master's widget
-- tree the D-pad marker (marker, a WB_MainHUD_Dpad) and the heal item (heal, a WB_MainHUD_ItemSlot); in the marker's
-- tree its root overlay (overlay), its up button (up), its gamepad layer (pad) and that layer's key cell (cell, an
-- image of btn_PcEmpty).
Hud.PARTS={marker='WB_MainHUD_Dpad',heal='WB_MainHUD_HealItem',overlay='Overlay_0',up='btn_up',pad='Overlay_ps',
    cell='btn'}
-- The chat glyph: ui/kit/icons/chat.png, next to this file's folder.
Hud.ICON='chat'
local HERE=(package.searchpath('ui.kit.menu_hud',package.path) or ''):match('^(.*[\\/])[^\\/]+$') or ''
Hud.ICON_FILE=HERE..'icons'..HERE:sub(-1)..Hud.ICON..'.png'
-- Copied from closet/ui/view.lua (November 2026):
-- KismetRenderingLibrary's ImportFileAsTexture2D(WorldContextObject, Filename): native entry 0x1465a3180 (its name at
-- 0x14659e5c0), exec 0x1447fc790, impl FUN_144267a10: an 8-bit PNG through the ImageWrapper module (FUN_1442680a0)
-- into a new texture of FUN_1445ff7a0 (Name None, flags 0x40 RF_Transient), so its object path is read at run time
-- with GetFullName (Ghidra, build 26123051, 26 Nov 2026).
local RENDER='/Script/Engine.Default__KismetRenderingLibrary'

-- SB's PlayStation glyphs for pad chat's two buttons. In pakchunk0 of 26123051 (listed with retoc on 27 Nov 2026,
-- a0de2736) the folder /Game/Art/UI/Texture/Interaction/DualSense/ holds KeyIcon_DualSense_Gamepad_DPad_Left and
-- KeyIcon_DualSense_Gamepad_LeftShoulder (SB's UIKeyImageAssetTable rows Default_PS5_<key> give that folder,
-- closet/equip/hints.lua).
Hud.PAD_LEFT='/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_Gamepad_DPad_Left.'
    ..'KeyIcon_DualSense_Gamepad_DPad_Left'
Hud.PAD_LB='/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_Gamepad_LeftShoulder.'
    ..'KeyIcon_DualSense_Gamepad_LeftShoulder'
-- The glyph textures for our entry from the one the game shows on its D-pad marker's up button: 'pad' (its gamepad
-- layer up) or a pad's DPad_Up on the marker's up button gives PAD_LEFT, then PAD_LB second; a keyboard key icon gives
-- the chat key's (KeyIcon_KeyBoard_<key>) alone. nil: no change known, or no key on the keyboard. With a DualSense the
-- up button shows SB's DualSense_Item DPad_Up while the gamepad layer reads hidden (game run of 4 Dec 2026), as gun
-- mode's Dpad.glyph_path reads it.
function Hud.glyph_path(up_path,key)
    if up_path=='pad' then return Hud.PAD_LEFT,Hud.PAD_LB end
    if type(up_path)~='string' then return nil end
    if up_path:find('Gamepad_DPad_Up',1,true) then return Hud.PAD_LEFT,Hud.PAD_LB end
    local dir=up_path:match('^(.*/)KeyIcon_KeyBoard_[%w_]+%.KeyIcon_KeyBoard_[%w_]+$')
    if dir and key then return dir..'KeyIcon_KeyBoard_'..key..'.KeyIcon_KeyBoard_'..key end
    return nil
end

-- Copied from fight/gunmode/mode.lua's g (November 2026), cut to what the entry uses. env: {log, hook_hud (path,
-- callback: a hook on the Construct of the widget class at path, registered by closet/wiring.lua; nil: the looks
-- alone)}.
function Hud.helpers(env)
    local g={}
    function g.log(m) env.log(m) end
    g.hook_hud=env.hook_hud
    local function is_valid(o) return o:IsValid() end
    local function get_field(o,k) return o[k] end
    function g.valid(o)
        if o==nil then return false end
        local ok,r=pcall(is_valid,o)
        return ok and r==true
    end
    function g.try(fn) local ok,r=pcall(fn); if ok then return r end end
    -- a property read without a closure
    function g.get(o,k) local ok,r=pcall(get_field,o,k); if ok then return r end end
    -- An object's path (its full name without its class), as core/actors.lua's path_of: StaticFindObject finds it by
    -- that path while it lives. nil when it cannot be read.
    function g.path(o)
        local f=g.valid(o) and g.try(function() return o:GetFullName() end)
        return type(f)=='string' and f:match('^%S+ (.+)$') or nil
    end
    -- An asset (/Game, /Engine) while it is in memory, else nil, with no walk of the object array: the keep's
    -- (core/keep.lua: loaded off the frame and held for the game run), else the engine's name hash through the soft
    -- path (core/unreal.lua's object_at). Before the soft path is proven (no pawn yet), or where it fails,
    -- StaticFindObject.
    function g.loaded(path)
        local ok_k,o=false,nil
        if Keep.serves(path) then ok_k,o=pcall(Keep.get,path) end -- (a raise here must not stop the tick: b34ce23e)
        if ok_k and g.valid(o) then return o end
        local ok,x,known=pcall(U.object_at,path,g.pc())
        if not (ok and known~=nil) then x=StaticFindObject(path) end
        if g.valid(x) then return x end
    end
    -- An asset by its path, loaded when missing (b812f708). The reference is kept and checked against its path at each
    -- use: nothing of the game may hold the asset, so the engine can collect it. Another object can then sit at the
    -- freed address and pass IsValid. nil when it cannot be found or loaded. A miss is not looked for again for 5 s.
    local assets,asset_missed={},{}
    function g.asset(path)
        local o=assets[path]
        if o and g.path(o)==path then return o end
        if (asset_missed[path] or -1)>os.clock() then return nil end
        o=g.loaded(path)
        if not g.valid(o) then o=g.try(function() return LoadAsset(path) end) end
        if g.valid(o) then assets[path]=o; return o end
        assets[path]=nil; asset_missed[path]=os.clock()+5.0
    end
    -- The controller: FindFirstOf walks the whole object array, so once a second at most while there is none
    -- (468f7ab6).
    local cached,pc_wait
    local cdos={}
    -- a class default object ('/Script/...Default__X') found once: they live as long as the game
    function g.cdo(path) local o=cdos[path]; if not o then o=StaticFindObject(path); cdos[path]=o end; return o end
    function g.pc()
        if g.valid(cached) then return cached end
        if (pc_wait or -1)>os.clock() then return nil end
        local pc=FindFirstOf('SBPlayerController')
        if g.valid(pc) then cached=pc; return pc end
        pc_wait=os.clock()+1.0
    end
    -- A PNG imported with the player controller, nil without one (closet/ui/view.lua's import).
    function g.import(file)
        local pc=U.controller()
        if not pc then return nil end
        return U.valid(U.find(RENDER):ImportFileAsTexture2D(pc,file)) or error('no texture from '..file,0)
    end
    return g
end

-- g: Hud.helpers(env), or the same calls.
function Hud.new(g)
    local self={}
    local ui={}
    local hud -- the HUD on screen the entry was built in, or the last look found
    local look_at,failed=0,nil -- the next look; the path of a HUD whose column was not usable
    local fresh,fresh_at,fresh_until -- the HUD its Construct named last; its path; until when it is checked
    local hooked,gone=false,false -- the Construct hook tried; the entry taken off for good (hide)
    Keep.want({Hud.HUD})

    -- The widget named name in outer (a widget tree or a panel), through UE4SS's StaticFindObject. cls: its UMG class
    -- (its subclasses too), Widget unless said. Names match in any case, as FNames do.
    local function inside(outer,name,cls)
        if not g.valid(outer) then return nil end
        local ok,o=pcall(StaticFindObject,g.cdo('/Script/UMG.'..(cls or 'Widget')),outer,name,false)
        return ok and g.valid(o) and o or nil
    end
    local function tree(w) return g.valid(w) and g.get(w,'WidgetTree') or nil end
    -- o while it is still the object recorded at path
    local function alive(o,path) return path~=nil and g.path(o)==path end
    -- One of our widgets, named. again: an earlier Lua load's widgets may stand in this HUD (Ctrl+R). Its widget of
    -- that name in outer is then taken again, off its parent until it is added back. Made again under the same name and
    -- outer, StaticAllocateObject (0x142b9bbf0 on 26123051, the function of the message at 0x145fb7de0) would destroy
    -- the live widget in place and build a new one at its address, under SB's panels that still hold it (ed6385e6).
    local function part(cls,outer,name,again)
        local o=again and inside(outer,name,cls)
        if o then pcall(function() o:RemoveFromParent() end); return o end
        return StaticConstructObject(g.cdo('/Script/UMG.'..cls),outer,FName(name))
    end
    -- The HUD on screen: of the WB_MainHUD_Master instances, the one in the viewport (others are never drawn).
    local function look()
        hud=nil
        pcall(function()
            for _,w in ipairs(FindAllOf('WB_MainHUD_Master_C') or {}) do
                if not w:GetFullName():find('Default__',1,true) and w:IsInViewport()==true then hud=w; break end
            end
        end)
        return hud~=nil
    end
    -- SB's HUD built (its Construct, on the game thread): only noted. It may not be on screen yet. tick builds.
    local function on_construct(ctx)
        if gone then return end
        local w=g.try(function() return ctx:get() end)
        local at=g.path(w)
        if at then fresh,fresh_at,fresh_until=w,at,os.clock()+Hud.FRESH end
    end
    -- Once a Lua load, as soon as the keep holds the HUD class (its Construct is then never freed). The closet's
    -- g.hook_hud registers it in closet/wiring.lua. A hook that fails leaves the looks alone.
    local function hook()
        if hooked or not g.hook_hud or not Keep.serves(Hud.HUD) then return end
        hooked=true
        local ok,e=pcall(g.hook_hud,Hud.HUD,on_construct)
        g.log(ok and 'hud: hook on: WB_MainHUD_Master_C:Construct' or ('hud: no Construct hook: '..tostring(e)))
    end

    -- The UMG enums passed as numbers (their tables read in Ghidra, build 26123051): ESlateVisibility at 0x1461f6f20
    -- (Visible 0, Collapsed 1, Hidden 2, HitTestInvisible 3, SelfHitTestInvisible 4), EHorizontalAlignment at
    -- 0x145fe1450 (Fill 0, Left 1, Center 2, Right 3) and EVerticalAlignment at 0x145fe1410 (Fill 0, Top 1, Center 2,
    -- Bottom 3).
    local function build()
        local P=Hud.PARTS
        local ht=tree(hud)
        local dpad=inside(ht,P.marker,'UserWidget')
        local dt=tree(dpad)
        -- the entry lives in the marker's own root overlay: placed against the marker without reading Slate geometry
        -- (FGeometry has no reflected fields, so UE4SS reads it as zeros). It is shown or hidden with the marker
        local overlay,up=inside(dt,P.overlay,'Overlay'),inside(dt,P.up,'Image')
        local pad_layer=inside(dt,P.pad,'Overlay') -- shown while a gamepad is in use
        -- the marker's key cell: its Image btn (the name in the paks of 26123051), found by name in the marker's
        -- widget tree
        local cell=inside(dt,P.cell,'Image')
        if not (overlay and dpad and up) then error('HUD item column not found',0) end
        local thumb=inside(ht,P.heal,'UserWidget') -- (its laid-out size is the potion icon's)
        local ok,err=pcall(function()
            -- An earlier load's entry in this marker has its row, the first part every build makes: with no row, none
            -- of its parts is there and none is looked for (4cdf5d4a).
            local again=inside(overlay,'ClosetSlot','HorizontalBox')~=nil
            local C=function(cls,outer,name) return part(cls,outer,name,again) end
            local box=C('HorizontalBox',overlay,'ClosetSlot')
            local lb=C('Image',box,'ClosetPadLB')       -- the pad's LB glyph, before the D-pad Left one
            local keyo=C('Overlay',box,'ClosetKey')     -- the key cell (keyboard) under the glyph
            local bg=C('Image',keyo,'ClosetKeyCell')
            local glyph=C('Image',keyo,'ClosetKeyGlyph')
            local img=C('Image',box,'ClosetIcon')
            local arrow=C('Image',box,'ClosetArrow')      -- keyboard only: points at the hanger
            if cell then pcall(function() bg:SetBrush(cell.Brush) end) end
            local function center(sl) pcall(function() sl:SetHorizontalAlignment(2); sl:SetVerticalAlignment(2) end) end
            center(keyo:AddChildToOverlay(bg)); center(keyo:AddChildToOverlay(glyph))
            -- the hanger first, then the key: with gun mode's key and rifle right of it the row reads hanger, closet
            -- key, gun key, rifle
            local si=box:AddChildToHorizontalBox(img)
            local sa=box:AddChildToHorizontalBox(arrow)
            local sl=box:AddChildToHorizontalBox(lb)
            local sk=box:AddChildToHorizontalBox(keyo)
            for _,s in ipairs({sk,sl,sa,si}) do pcall(function() s:SetVerticalAlignment(2) end) end
            pcall(function() sa:SetPadding({Left=Hud.GAP,Top=0,Right=0,Bottom=0}) end)
            pcall(function() sl:SetPadding({Left=Hud.GAP,Top=0,Right=0,Bottom=0}) end)
            pcall(function() sk:SetPadding({Left=Hud.GAP,Top=0,Right=0,Bottom=0}) end)
            -- held in a size box exactly the marker's laid-out size, so the marker never grows (a larger child, or a
            -- canvas, grew it and pushed the whole item column off the screen). The row inside keeps its own sizes and
            -- runs past the box to the right (nothing clips it); a render translation, outside layout, puts it beside
            -- gun mode's entry.
            local holder=C('SizeBox',overlay,'ClosetHolder')
            local hs=holder:AddChild(box)
            pcall(function() hs:SetHorizontalAlignment(1); hs:SetVerticalAlignment(2) end) -- left, centred
            local slot=overlay:AddChildToOverlay(holder)
            pcall(function() slot:SetHorizontalAlignment(1); slot:SetVerticalAlignment(2) end)
            box:SetVisibility(4); holder:SetVisibility(4) -- SelfHitTestInvisible
            -- Collapsed until follow shows them: a new Image with no brush draws a white square
            bg:SetVisibility(1); glyph:SetVisibility(1); img:SetVisibility(1); arrow:SetVisibility(1)
            lb:SetVisibility(1)
            ui.holder=holder
            ui.overlay,ui.dpad,ui.up,ui.thumb,ui.box,ui.slot=overlay,dpad,up,thumb,box,slot
            ui.box_at,ui.overlay_at,ui.holder_at=g.path(box),g.path(overlay),g.path(holder)
            ui.pad_layer=pad_layer
            ui.keyo,ui.bg,ui.glyph,ui.img,ui.arrow,ui.key_slot,ui.lb=keyo,bg,glyph,img,arrow,sk,lb
            ui.cell=cell~=nil
            ui.k,ui.i=Hud.KEY_SIZE,Hud.ICON_SIZE
            -- what follow last applied was applied to the last HUD's widgets: a new HUD gets its glyph, cell, icon,
            -- sizes and place at once. The pad glyph found is kept for its HUD (0e51255f).
            ui.up_path,ui.sized,ui.x,ui.placed,ui.follow_at,ui.icon=nil,nil,nil,nil,nil,nil
        end)
        if not ok then error(err,0) end
    end
    -- The entry built in the HUD on screen: the one its Construct named once it is on screen, else the one a look
    -- finds.
    local function make()
        if fresh and (os.clock()>fresh_until or g.path(fresh)~=fresh_at) then fresh=nil end
        local src='a look'
        if fresh and g.try(function() return fresh:IsInViewport() end)==true then
            hud,fresh,src=fresh,nil,'its Construct'
        else
            if look_at>os.clock() then return false end
            look_at=os.clock()+Hud.RETRY
            if not look() then
                if not ui.logged then ui.logged=true; g.log('hud: no HUD in the viewport') end
                return false
            end
        end
        local at=g.path(hud)
        if at==failed then return false end
        local ok,err=pcall(build)
        local built='built, key cell '..(ui.cell and 'found' or 'not found')..' (HUD from '..src..')'
        g.log('hud: menu entry '..(ok and built or ('not built: '..tostring(err))))
        if not ok then failed=at; return false end
        look_at=os.clock()+Hud.AGAIN
        return true
    end

    -- a widget's laid-out size (its desired size: the drawn geometry is not readable through UE4SS)
    local function drawn(w)
        local s=w and g.try(function() return w:GetDesiredSize() end)
        return (s and s.X and s.X>1) and s or nil
    end

    -- Sizes from the game's widgets, the glyph from its D-pad marker, the hanger icon, the place left of gun mode's
    -- entry (twice a second).
    local function follow(key)
        if (ui.follow_at or 0)>os.clock() then return end
        ui.follow_at=os.clock()+0.5
        local ks=g.try(function() local z=ui.up.Brush.ImageSize; return z.X>1 and z or nil end) or drawn(ui.up)
        local is=drawn(ui.thumb)
        local k=ks and math.floor(ks.X+0.5) or Hud.KEY_SIZE
        local i=is and math.floor(is.X+0.5) or Hud.ICON_SIZE
        if ui.k~=k or ui.i~=i or not ui.sized then
            ui.k,ui.i,ui.sized=k,i,true
            pcall(function() ui.glyph:SetBrushSize({X=k,Y=k}) end)
            pcall(function() ui.lb:SetBrushSize({X=k,Y=k}) end)
            pcall(function() ui.bg:SetBrushSize({X=k*1.25,Y=k*1.25}) end)
            pcall(function() ui.img:SetBrushSize({X=i,Y=i}) end)
        end
        -- the hanger: imported once a HUD (the image's brush holds the texture while the HUD lives), tried again at
        -- each follow until a controller exists and the file imports
        if not ui.icon then
            local ok,t=pcall(g.import,Hud.ICON_FILE)
            if ok and t then
                ui.icon=true
                pcall(function() ui.img:SetBrushFromTexture(t,false); ui.img:SetBrushSize({X=ui.i,Y=ui.i}) end)
                pcall(function() ui.img:SetVisibility(4) end)
            elseif not ok and not ui.icon_logged then
                ui.icon_logged=true; g.log('hud: no hanger icon: '..tostring(t))
            end
        end
        -- the glyph: the chat key's twin of what the game's marker shows. The marker's keyboard icons stay set while a
        -- gamepad is used (its gamepad layer, Overlay_ps, is shown instead), so a shown gamepad layer shows the
        -- PlayStation LB and D-pad Left glyphs, whatever the pad.
        local up=g.try(function()
            local r=ui.up.Brush.ResourceObject
            return r and r:GetFullName():match('^%S+ (.+)$')
        end)
        local vis=ui.pad_layer and g.try(function() return ui.pad_layer:GetVisibility() end)
        -- not Collapsed or Hidden: the gamepad layer is up; glyph_path gives LB and D-pad Left for 'pad'
        if vis~=nil and vis~=1 and vis~=2 then up='pad' end
        if up and (up~=ui.up_path or key~=ui.key) then
            ui.up_path,ui.key=up,key
            local path,lb_path=Hud.glyph_path(up,key)
            local t=path and g.asset(path)
            local lt=lb_path and g.asset(lb_path)
            -- on a pad both glyphs or none: D-pad Left alone would point at the game's own Hint key
            if lb_path and not lt then t=nil end
            if t then
                pcall(function() ui.glyph:SetBrushFromTexture(t,false); ui.glyph:SetBrushSize({X=ui.k,Y=ui.k}) end)
            end
            if lt and t then
                pcall(function() ui.lb:SetBrushFromTexture(lt,false); ui.lb:SetBrushSize({X=ui.k,Y=ui.k}) end)
            end
            ui.lb_on=(lt and t) and true or false
            pcall(function() ui.lb:SetVisibility(ui.lb_on and 4 or 1) end)
            if path and not t and not ui.glyph_logged then
                ui.glyph_logged=true
                g.log('hud: no glyph for '..tostring((lb_path and not lt) and lb_path or path)..' (from '..up..')')
            end
            -- no glyph (no closet key on the keyboard, or no texture): neither glyph nor cell shows. The key cell only
            -- with the keyboard (the marker's own cells belong to its keyboard layer). Never without the marker's
            -- cell: an Image with no brush draws a white square
            local kb=up:find('KeyBoard',1,true)~=nil
            pcall(function() ui.glyph:SetVisibility(t and 4 or 1) end)
            pcall(function() ui.bg:SetVisibility((t and kb and ui.cell) and 4 or 1) end)
            -- the arrow with a keyboard key: the key then sits ARROW_PAD after it, else GAP after the hanger
            local a=t and kb and g.asset(Hud.ARROW)
            if a then
                pcall(function()
                    ui.arrow:SetBrushFromTexture(a,false)
                    ui.arrow:SetBrushSize({X=Hud.ARROW_W,Y=Hud.ARROW_W/2})
                    ui.arrow:SetRenderTransformAngle(Hud.ARROW_ANGLE)
                end)
            end
            ui.arrow_on=a and true or false
            pcall(function() ui.arrow:SetVisibility(a and 4 or 1) end)
            pcall(function()
                local left=a and Hud.ARROW_PAD or ui.lb_on and Hud.SPACE or Hud.GAP
                ui.key_slot:SetPadding({Left=left,Top=0,Right=0,Bottom=0})
            end)
            g.log('hud: glyph '..tostring(path)..(t and '' or ' (missing)')..' from '..up)
        end
        -- place: the holder takes the marker's size, the row is moved by a render translation to where gun mode's
        -- row would start (the marker's width + GAP). Gun mode's row moves right by lead (below).
        local ok,perr=pcall(function()
            local ds=ui.dpad:GetDesiredSize()
            assert(ds and ds.X>0,'no desired size yet')
            local x=ds.X+Hud.GAP
            if not ui.x or math.abs(ui.x-x)>0.5 then
                ui.holder:SetWidthOverride(ds.X); ui.holder:SetHeightOverride(ds.Y)
                ui.box:SetRenderTranslation({X=x,Y=ds.Y*Hud.DOWN}); ui.x=x
                if not ui.placed then
                    ui.placed=true
                    g.log(('hud: placed at %.0f from the marker\'s left edge (marker %.0fx%.0f, key %d, icon %d)')
                        :format(x,ds.X,ds.Y,ui.k,ui.i))
                end
            end
        end)
        if not ok and not ui.place_logged then ui.place_logged=true; g.log('hud: not placed yet: '..tostring(perr)) end
    end

    -- From the closet's tick: the entry on the HUD with the key main/frame.lua's hud_key gives (key: 'Enter'; nil: no
    -- key or one with Shift, Ctrl or Alt, the pad glyph only). Nothing once hide took the entry off (coop off).
    function self.tick(key)
        if gone then return end
        hook()
        if not (alive(ui.box,ui.box_at) and alive(ui.overlay,ui.overlay_at)) then
            ui.box=nil
            if not make() then return end
        end
        follow(key)
    end

    -- HUD units the entry takes at the start of gun mode's row (the hanger, GAP, the arrow and ARROW_PAD on the
    -- keyboard, the LB glyph and SPACE on a pad, the key cell, SPACE): gun mode's entry (fight/gunmode/ui/dpad.lua)
    -- starts that far right, so the row reads hanger, chat buttons, gun key, rifle. nil while the entry is not placed
    -- on a HUD or after hide.
    function self.lead()
        if gone or not (ui.placed and alive(ui.box,ui.box_at)) then return nil end
        return ui.i+Hud.GAP+(ui.arrow_on and Hud.ARROW_W+Hud.ARROW_PAD or 0)+(ui.lb_on and ui.k+Hud.SPACE or 0)
            +ui.k*1.25+Hud.SPACE
    end

    -- Taken off the HUD (coop off). The Construct hook stays registered: it does nothing from then on.
    function self.hide()
        if alive(ui.holder,ui.holder_at) then pcall(function() ui.holder:RemoveFromParent() end) end
        ui,gone,fresh={},true,nil
    end

    return self
end

return Hud
