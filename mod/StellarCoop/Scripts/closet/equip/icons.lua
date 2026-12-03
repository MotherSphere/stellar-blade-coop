-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The icons of our rows in SB's lists and our tiles in its Hair Salon: an IconAssetPath string per row. A PNG (a
-- preview picture or a closet glyph) is imported once into a Texture2D and given by its object path in SB's form
-- Texture2D'<path>' [V P3 log:602]. The ICON pick [V P4 log ICON]: both an imported glyph and a preview picture draw as
-- IconAssetPath. A texture only a Lua table holds was collected and drew an empty tile [V P4 log P16], so the default
-- import keeps each texture in the brush of a UImage in the root set. A texture that reads invalid is imported
-- again.
--
-- o: {import=fn(file) -> Texture2D|nil (default: ImportFileAsTexture2D, kept as above), log, folder=the mod folder
--     (the preview pictures), exists=fn(file) -> bool (default io.open)}
-- Icons.new(o) -> {path(file) -> 'Texture2D\'<path>\'' and its texture, or nil, glyph(name) -> the path of
--     closet/ui/icons/<name>.png, row(row) -> IconAssetPath|nil, placeholder(row) -> the row's glyph,
--     frame_next() -> fit, path, texture | nil,
--     waiting() -> how many icons wait for a frame, pass() -> ends an engine frame's work, drop(file), forget()}
-- A pack image is never framed while a row is built (game check of 77d1e14c: 4520 ms on the salon's open frame). The
-- row takes the pack image and its fit waits; frame_next frames one waiting icon a call (closet/wiring.lua: one a
-- frame while the salon or a list shows, never on the frame it opens).
-- B12 (run10 to run14: 6151 to 6300 ms on the first open of SB's Nano Suit list in a game session): rows import their
-- framed or preview PNG only while this engine frame's imports took under BUDGET; a later row takes its slot's glyph
-- and its file waits for frame_next like a framing. frame_next does one waiting icon a call, also when its image does
-- not load (it went on to the next: 37 images at about 170 ms each in one call). pass() says a frame over SLOW.
-- Review of 8a2c3e45: one failing lookup (walk, LoadAsset, walk) still took 120 to 170 ms in one call. frame_next now
-- takes one lookup step a call (closet/thumbs.lua's ensure_framed with a stage: the find, LoadAsset, the second find,
-- then the frame) and does nothing in a frame whose imports already took BUDGET.
local U=require('core.unreal')
local Fits=require('closet.fits')
local Thumbs=require('closet.thumbs')
local Slots=require('closet.slots')
local Icons={}
Icons.BUDGET=0.004 -- s of PNG imports a frame (perf round 3: 0.03 let one frame import for 30 ms of a fill).
Icons.SLOW=0.05 -- s of icon work in one frame that is said.
Icons.PRELOAD=96 -- Framed squares imported at most by preload_next (256x256 each).
Icons.PRELOAD_CHECKS=16 -- File checks at most a preload_next call.

-- SB's own Nano Suit icon, the last fallback of a suit or earring row [V P3 log:602].
Icons.DEFAULT="Texture2D'/Game/Art/UI/Texture/Item/NanoSuit/NanoSuit_Icon_BS_01.NanoSuit_Icon_BS_01'"
-- A fit's Slot -> its closet glyph (closet/ui/icons/<glyph>.png), else closet/slots.lua's glyph of the slot; every
-- other row takes the outfit glyph.
Icons.GLYPH={Hair='hair',Ponytail='ponytail',PonytailShort='ponytail_short',EarringL='earring'}
local HAIR={Hair=true,Ponytail=true,PonytailShort=true}
-- closet/ui/icons/ next to this file's folder.
local HERE=(package.searchpath('closet.equip.icons',package.path) or ''):match('^(.*[\\/])[^\\/]+$') or ''
local SEP=HERE:sub(-1)~='' and HERE:sub(-1) or '\\'
local GLYPHS=HERE..'..'..SEP..'ui'..SEP..'icons'..SEP
-- KismetRenderingLibrary's ImportFileAsTexture2D(WorldContextObject, Filename) [R closet/ui/view.lua:301-316]: a new
-- transient texture, its object path read with GetFullName. Run35c review [V Ghidra, build 26123051]: its exec
-- 0x1447fc790 (native entry 0x1465a3180) hands only the file name to its body FUN_144267a10: the controller we pass
-- as the world context never becomes the texture's outer (closet/thumbs.lua's kept: a rooted holder keeps no world).
local RENDER='/Script/Engine.Default__KismetRenderingLibrary'
local IMAGE='/Script/UMG.Image' -- UImage; SetBrushFromTexture native entry 0x1461e9e70 [R closet/ui/view.lua:87].
local PUBLIC,ROOT_SET=0x1,0x40000000 -- RF_Public; EInternalObjectFlags::RootSet [R ui/kit/pause_tab.lua:51].

local function default_import(file)
    local pc=U.controller()
    if not pc then return nil end
    local t=U.valid(U.find(RENDER):ImportFileAsTexture2D(pc,file))
    if not t then return nil end
    -- The holder: a root-set UImage whose brush references the texture, so the collector keeps it.
    local img=U.valid(StaticConstructObject(U.find(IMAGE),t:GetOuter(),FName('None'),PUBLIC,ROOT_SET))
    if img then img:SetBrushFromTexture(t,false) end
    return t
end
local function default_exists(file)
    local f=io.open(file,'rb')
    if f then f:close() return true end
    return false
end

function Icons.new(o)
    local log=o.log
    local import=o.import or default_import
    -- Perf round 5 (run19: a sort step's fill opened 2 or 3 files a row, about 15 ms): each file's answer kept for the
    -- Lua load while Thumbs.REV stays (closet/thumbs.lua bumps it at each file write or removal); a dropped file, a new
    -- framed icon and a new REV check again.
    local file_exists=o.exists or default_exists
    local known,known_rev={},Thumbs.REV
    local function exists(file)
        if known_rev~=Thumbs.REV then known,known_rev={},Thumbs.REV end
        local v=known[file]
        if v==nil then v=file_exists(file)==true; known[file]=v end
        return v
    end
    local clock=o.clock or os.clock
    local spent,done=0,{import=0,frame=0} -- This frame's icon work: its time and what it did.
    local files={} -- Fits whose framed or preview file waits for its import (B12).
    local cache,said={},{}
    local waiting,wanted,framed,total={},{},0,0 -- Fits in frame order, fit -> pack image, framed and asked this load.
    local failed={} -- Fits whose pack image did not load: their rows take their slot's glyph.
    local stages={} -- Fit -> its lookup's stage over calls (closet/thumbs.lua's ensure_framed), with its time.
    -- B15 (game check of 0e3cff2c: most CNS Head rows drew a generic suit outline): each fit's icon decision, said
    -- once a Lua load (its OutfitImage path, the framed file, the glyph's reason). Whether the image loads is said by
    -- frame_next ('framed N of M' or 'did not load'): a lookup here of a path not in memory costs 4 to 35 ms a row
    -- [R core/unreal.lua found].
    local function decided(row,what)
        if said['row:'..row.fit] then return end
        said['row:'..row.fit]=true
        local img=type(row.icon)=='string' and row.icon~='' and row.icon or 'none'
        log(('closet icons: %s (%s): %s; OutfitImage %s'):format(row.fit,tostring(row.slot or '-'),what,img))
    end
    local self={}
    if o.folder then Thumbs.prepare(o.folder) end -- At Lua load: no mkdir on a menu's frame.
    -- The imported texture's IconAssetPath, imported again when the engine freed it; nil when it does not import
    -- (said once per file).
    function self.path(file)
        local c=cache[file]
        local t=c and U.valid(c.o)
        if t and U.text(t:GetFullName())==c.full then return c.path,t end
        local ok,x=pcall(import,file)
        x=ok and U.valid(x)
        if not x then
            if not said[file] then said[file]=true; log('closet icons: '..file..' did not import ('..tostring(ok and 'no texture' or x)..')') end
            return nil
        end
        local f=U.text(x:GetFullName())
        c={o=x,full=f,path="Texture2D'"..(f:match('^%S+ (.+)$') or f).."'"}
        cache[file]=c
        return c.path,x
    end
    function self.glyph(name) return self.path(GLYPHS..name..'.png') end
    local function timed(what,fn,...)
        local t=clock()
        local a,b,c,d=fn(...)
        spent,done[what]=spent+clock()-t,done[what]+1
        return a,b,c,d
    end
    -- A row's file imported now when it is in the cache or this frame's imports took under BUDGET; else nil and the
    -- fit waits (frame_next imports it).
    local function load(fit,file)
        if cache[file] or spent<Icons.BUDGET then return timed('import',self.path,file) end
        if not files[fit] then
            files[fit]=file
            if wanted[fit]==nil then waiting[#waiting+1]=fit end
        end
    end
    -- A row's icon: a stock row's table icon (ItemTable row+0xd0, FSBItemTableProperty.Asset2D FString [V Ghidra
    -- 2026-11-29: property record 0x145e0edf0, name 0x145dd4bb0, gen 0x15 Str, offset 0xd0; struct params
    -- 0x146db2cb0], read into the fit's Image by closet/head/stock.lua and closet/suits.lua), then a fit's preview
    -- picture (an outfit's full.png, a head piece's <Slot>.png: the picture its tile shows), then its pack's own image
    -- (row.icon: the fit's Image), then the glyph of its slot, then SB's Nano Suit icon. A region piece (row.slot and
    -- row.fit) takes the same (game check of 1 Dec 2026: every Head row showed the face glyph, as the slot alone was
    -- read); a slot's header or None row (no fit) its slot's glyph. A hair row with none of those gives nil (the
    -- tile keeps SB's). A row with a glyph name (the Presets page's Save row) takes that glyph.
    function self.row(row)
        if row.glyph then
            local g=self.glyph(row.glyph)
            if g then return g end
        end
        if row.display and row.icon then return "Texture2D'"..row.icon.."'" end
        local slot=row.slot or row.fit and (Fits.get(row.fit) or {}).Slot
        if row.fit then
            if o.folder then
                -- B17 (game log b15): most head and face packs name SB's generic item icon as their OutfitImage (a suit
                -- outline). A pack's image under SB's own UI textures takes its slot's glyph; its framed square only
                -- when Make preview made it (Thumbs.made_file), not when it was framed from that image.
                local image=type(row.icon)=='string' and (row.icon:match("^%w+'(.*)'$") or row.icon) or ''
                -- B17b: an outfit pack (no known slot, or FullOutfit) keeps SB's costume picture: it fits its slot.
                local outfit=Slots.BY_ID[slot]==nil or slot==Slots.FULL_OUTFIT
                local stock=not outfit and image:find('^/Game/Art/UI/') and (Fits.get(row.fit) or {}).Origin~='original'
                -- Square 256x256 cache first (note 32): pack thumbs are taller and overflowed SB's frame.
                local framed=Thumbs.framed_file(o.folder,row.fit)
                local p=exists(framed) and (not stock or exists(Thumbs.made_file(o.folder,row.fit)))
                    and load(row.fit,framed)
                if p then decided(row,'framed '..framed); return p end
                local file=not files[row.fit] and Thumbs.file(o.folder,row.fit,
                    Slots.group(slot)=='head' and slot or Thumbs.FULL)
                p=file and exists(file) and load(row.fit,file)
                if p then decided(row,'preview '..file); return p end
                -- Its file waits for a later frame: the glyph until then.
                if files[row.fit] then return self.glyph(Icons.GLYPH[slot] or Slots.glyph(slot) or 'full_outfit') end
                if stock then
                    decided(row,"glyph: its OutfitImage is SB's stock UI texture")
                elseif failed[row.fit] then
                    decided(row,'glyph: its pack image did not load')
                elseif type(row.icon)=='string' and row.icon~='' then
                    decided(row,'pack image, framed at a later frame')
                    if wanted[row.fit]==nil and not Thumbs.framing_off() then
                        wanted[row.fit],total=row.icon,total+1
                        waiting[#waiting+1]=row.fit
                    end
                    return row.icon:find("'",1,true) and row.icon or "Texture2D'"..row.icon.."'"
                end
                if not (failed[row.fit] or stock) then decided(row,'glyph: no OutfitImage') end
                if HAIR[slot] and not said['image:'..row.fit] then
                    said['image:'..row.fit]=true
                    log('closet icons: '..row.fit..' has no OutfitImage and no preview picture: its tile shows the '
                        .."hair glyph or SB's icon")
                end
            elseif type(row.icon)=='string' and row.icon~='' then
                return row.icon:find("'",1,true) and row.icon or "Texture2D'"..row.icon.."'"
            end
        end
        local g=self.glyph(Icons.GLYPH[slot] or Slots.glyph(slot) or 'full_outfit')
        if g then return g end
        if not HAIR[slot] then return Icons.DEFAULT end
    end
    -- A row's icon until its turn comes (closet/equip/list.lua's lazy icons): its glyph name's, else its slot's glyph.
    -- No file check, no pack image: one cached import a glyph.
    function self.placeholder(row)
        if row.glyph then
            local g=self.glyph(row.glyph)
            if g then return g end
        end
        local slot=row.slot or row.fit and (Fits.get(row.fit) or {}).Slot
        return self.glyph(Icons.GLYPH[slot] or Slots.glyph(slot) or 'full_outfit')
    end
    -- The next waiting icon framed (one engine frame at most): its fit, its IconAssetPath and its texture, else nil.
    -- An image that does not load is said once and dropped (its rows take their slot's glyph from then on); with no
    -- world it waits for a later call.
    function self.frame_next()
        if spent>=Icons.BUDGET then return nil end -- This frame's imports took the budget: the next frame goes on.
        if #waiting>0 then
            local fit=waiting[1]
            local file=files[fit]
            if file then
                table.remove(waiting,1)
                files[fit]=nil
                local p,t=timed('import',self.path,file)
                if p then return fit,p,t end
                return nil
            end
            local st=stages[fit] or {ms=0}
            stages[fit]=st
            local t0=clock()
            local made,why,took,parts=timed('frame',Thumbs.ensure_framed,o.folder,fit,wanted[fit],o.world and o.world(),
                st)
            st.ms=st.ms+(clock()-t0)*1000
            if why=='later' or why=='no world' then return nil end
            table.remove(waiting,1)
            stages[fit]=nil
            if made then
                framed=framed+1
                known[made]=nil -- Written by this framing.
                local p=exists(made) and timed('import',self.path,made)
                local c=cache[made]
                log(('closet thumbs: framed %d of %d (%s%s)'):format(framed,total,fit,
                    took and (', %.0f ms: %s'):format(took*1000,parts) or ''))
                if p then return fit,p,c and c.o end
                return nil
            end
            if why~='no texture' then -- Framing is off (said by closet/thumbs.lua): only the file imports stay.
                local keep={}
                for _,f in ipairs(waiting) do if files[f] then keep[#keep+1]=f end end
                waiting=keep
                return nil
            end
            failed[fit]=true
            log(('closet thumbs: %s image %s did not load: its rows take the glyph (%.0f ms in %d steps, one a frame)')
                :format(fit,tostring(wanted[fit]),st.ms,st.steps or 0))
        end
    end
    -- Perf round 6 (run20: icons 15-16 ms a frame, one PNG import that cannot be split): the framed squares imported
    -- before a menu shows, one a call (closet/wiring.lua: one a frame on the title screen, after the hints' key
    -- icons). catalogue: the pack catalogue {[fit id]=item}; the hair fits first (the Hair Salon shows all its tiles at
    -- once), then by id; at most Icons.PRELOAD files (each texture is GPU memory) and PRELOAD_CHECKS file checks a
    -- call. True while more are left. An import that fails stops the preload (a menu imports as before).
    local pre,pre_i,pre_n,pre_ms=nil,1,0,0
    function self.preload_next(catalogue)
        if not o.folder then return false end
        if pre==nil then
            pre={}
            for id,item in pairs(catalogue or {}) do pre[#pre+1]={id=tostring(id),hair=type(item)=='table' and HAIR[item.Slot]==true} end
            table.sort(pre,function(a,b) if a.hair~=b.hair then return a.hair end return a.id<b.id end)
        end
        local checks=0
        while pre_i<=#pre and pre_n<Icons.PRELOAD and checks<Icons.PRELOAD_CHECKS do
            local file=Thumbs.framed_file(o.folder,pre[pre_i].id)
            pre_i,checks=pre_i+1,checks+1
            if not cache[file] and exists(file) then
                local t=clock()
                local p=self.path(file)
                pre_ms=pre_ms+(clock()-t)*1000
                if not p then
                    said[file]=nil -- A menu's import says it again.
                    log('closet icons: preload stopped: '..file..' did not import')
                    pre_i=#pre+1
                    return false
                end
                pre_n=pre_n+1
                return true
            end
        end
        if pre_i<=#pre and pre_n<Icons.PRELOAD then return true end
        if pre_n>0 then log(('closet icons: %d framed icons preloaded (%.0f ms, one a frame)'):format(pre_n,pre_ms)) end
        return false
    end
    function self.waiting() return #waiting end
    -- The end of an engine frame's icon work: said when it took over SLOW.
    function self.pass()
        if spent>Icons.SLOW then
            log(('closet icons: a frame took %.0f ms of icon work (%d imports, %d frames; %d waiting)'):format(spent*1000,
                done.import,done.frame,#waiting))
        end
        spent,done.import,done.frame=0,0,0
    end
    -- One file's texture dropped (a new preview picture of it): the next path imports it again. Its holder stays.
    function self.drop(file) cache[file]=nil; known={} end
    -- The cache dropped, no engine call (the holders stay in the root set).
    function self.forget() cache,known={},{} end
    return self
end

return Icons
