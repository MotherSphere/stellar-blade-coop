-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The wiring of Stellar Closet (closet/): coop closet, which wears pieces of several outfits at once (M.closet,
-- closet/dress.lua), coop closet colour (M.closet_colour, closet/colour.lua), coop closet shape (M.closet_shape,
-- closet/shape.lua), coop closet option (M.closet_options, closet/options.lua), coop closet preset and favourite
-- (M.closet_presets, closet/presets.lua),
-- coop closet probe (closet/ui/probe.lua), the Equipment page's studio EVE (closet/equip/studio.lua), our rows in its
-- lists and tiles in its Hair Salon (closet/equip/list.lua, closet/equip/salon.lua), our Exterior buttons and region
-- pages (closet/equip/buttons.lua, closet/equip/region_list.lua), the page's controller
-- (M.closet_equip, closet/equip/page.lua, built at main/ui.lua's step equip with the native part loaded (M.link)),
-- coop closet thumbs (M.closet_thumbs, closet/thumbs.lua), the pack catalogue (M.closet_packs, closet/packs.lua, coop
-- closet rescan) and the SBO menu's Closet row (M.closet_open, which opens the pause menu on its Equipment page
-- through main/boot.lua's M.pause_open_equip). main/frame.lua runs its restore at the first tick and its tick each
-- frame; coop off stops it.
local stopped=false -- M.closet.stop ran: closet_open.shown answers nil, so the SBO menu drops the Closet row.
local equip -- The Equipment page's parts made in new ({list, salon, studio, model, rows, log, read_parts}), handed to build.equip.
-- SBO's own state that holds EVE's body or her rig, read at each call: coop closet wear and the dress refuse while it
-- is on. Its key, then the console's words. An off module's stub reads nil: it holds nothing. A coop wear hair
-- alone holds nothing the closet sets (SBHair). coop wear refuses a suit the other way round (eve/wiring.lua reads
-- M.closet.worn).
local function busy_of(M)
    if M.riding() then return 'bike','EVE rides the bike: bike_key gets her off' end
    if M.doro.active() then return 'doro','the Doro look is on: coop race look off ends it' end
    if M.gun.out() then return 'rifle','the rifle is out: put it away first' end
    if M.emote.active() then return 'emote','coop emote plays: coop emote off ends it' end
    if M.wear.worn() then return 'wear',"a coop wear suit is on: coop wear off suit gives the game's back" end
end
return {
uses={'eve','fight.gunmode','online.modes.race'},
exports={'closet','closet_thumbs','closet_colour','closet_shape','closet_packs','closet_options',
    'closet_presets','closet_open','closet_equip'},
new=function(M)
local print=M.print
stopped=false -- Each Lua load's new: a Closet row again.
-- closet/dress.lua's module lines (its resolve's) through main.lua's masking print, as every [CL] line.
require('closet.dress').log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end
local busy=function() return busy_of(M) end
local world_tint -- closet/tints.lua's world stock paint, made after the colour layer.
-- The pause menu shows its Equipment page (tab 1; M.pause_page answers nil and why without the DLL export): the dress,
-- head and thumbs gates stay open there, so the closet's look and preview pictures go on while that page is up.
local function equip_page() return M.pause_page~=nil and M.pause_page()==1 end
-- Inside M.closet.tick (in_pass), pass_n numbers the closet pass: the parts' once-a-pass memos (per_pass below).
local in_pass,pass_n=false,0
-- Perf round: reads every part makes many times a pass (the pause menu, the language), kept for the pass. Inside
-- M.closet.tick (in_pass) a memo answers its first value of the pass; outside a pass each call reads again.
local function per_pass(read)
    local at,v=-1,nil
    return function()
        if not in_pass then return read() end
        if at~=pass_n then at,v=pass_n,read() end
        return v
    end
end
-- Perf round 10 (run30: f_line 0.6 KB a pass, the language read each pass): inside passes a read kept for up to s
-- seconds (os.clock) across passes; outside a pass each call reads again.
local function per_while(s,read)
    local at,v=-math.huge,nil
    return function()
        if not in_pass then return read() end
        local now=os.clock()
        if now>=at then at,v=now+s,read() end
        return v
    end
end
local game_paused=per_pass(function() return M.kit~=nil and M.kit.paused(true) end)
-- Perf round 9 (run23: dress 0.4 KB a pass idle): the dress, its head part and thumbs ask paused several times a pass;
-- kit.paused (a pcall closure and the controller) runs once a pass.
local paused=per_pass(function() return game_paused() and not equip_page() end)
-- closet/dress.lua, logging [CL] lines: coop-closet.txt lets the next Lua load give EVE her own look back. No look
-- goes on again while the game is paused or shows one of its screens (its wardrobe among them). The pack catalogue is
-- read before a kept look is worn again (it may be a pack's suit). Its head part (closet/head/wear.lua) wears the Hair
-- and Ponytail choices on EVE's own head components; the dress keeps its line in coop-closet.txt. A hair's parts
-- turned off (closet/head/parts.lua, the options layer's toggles) are hidden on it, SB's own hair's too (parts_tick).
local function read_parts(fit)
    return require('closet.head.parts').read(fit,{log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
end
local look_preload -- Below: the restore's async preload of the kept look (perf round 14).
-- Perf round 15: main/frame.lua calls M.closet.restore once a frame outside the closet pass, then the dress tick calls
-- it again inside the pass: frames counts the first, so both calls of a frame read one number (the dress's o.frame, the
-- head part's too).
local frames=0
-- Perf round 18: a game world loaded (our HUD may show: never at the title screen). The restore and the world comrades'
-- walks wait for one.
local function in_world() return M.hud_shown==true end
local head=require('closet.head.wear').new({log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end,
    preload=function(paths,what) if look_preload then return look_preload(paths,what) end end, -- Perf round 15.
    frame=function() return frames end, -- Perf round 18: its held.
    fits=require('closet.fits'),paused=paused,read_parts=read_parts,
    toggles=function() return M.closet_options.toggles() end,
    tell=function(build) if M.tell then M.tell(build) end end})
M.closet=require('closet.dress').new({
    preload=function(paths,what) if look_preload then return look_preload(paths,what) end end,
    frame=function() return frames end,world=in_world,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end,
    store=M.link and M.link.store('coop-closet.txt'),paused=paused,
    packs=function(wait) return M.closet_packs.once(wait) end,toggles=function() return M.closet_options.toggles() end,head=head,
    unread=function() return M.closet_packs.unread() end,busy=busy,
    -- SB's suit painted by Global colours (closet/tints.lua's world, made below) gets its materials back first.
    unpaint=function() if world_tint then world_tint.unpaint() end end,
    -- The hairpin band (closet/pin.lua) goes on its bone under a body mesh with no SC_HairACC socket.
    pin=require('closet.pin').new({log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})})
-- The options layer (closet/options.lua): each pack outfit's variant and piece toggles in coop-closet-options.txt; the
-- dress's plans take its toggles. Its tick runs each frame right after the dress's, before the colour layer's, so a
-- variant or toggle change shows before the palette paints. The Colour and options page and coop closet option set
-- it.
local Options=require('closet.options')
local options=Options.new({dress=M.closet,store=M.link and M.link.store(Options.FILE),head=head,
    gone=require('closet.dress').GONE, -- Round 21: a finish the game does not have is never loaded.
    -- Review of round 21: a finish not in after its async wait is found once it is in, never loaded.
    late=require('closet.dress').LATE,found=require('closet.dress').found,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
M.closet_options=options
-- The colour layer (closet/colour.lua): its palette in coop-closet-colour.txt; its tick runs each frame right after the
-- dress's, page open or not, so a look the dress puts on gets the palette in the same frame. A restore or mix again
-- stage (M.closet.held) holds the options, colour and shape layers to the next frame (perf round 16). The Colour and
-- options page and coop closet colour set it. A slot whose pack colour control is set away from the pack's colour is
-- the options layer's (options.owns): options ticks before colour, so on a slot on the pack's colour the palette writes
-- last. The palette paints again in the frame of each options paint (options.revision).
local Colour=require('closet.colour')
local colour=Colour.new({dress=M.closet,store=M.link and M.link.store(Colour.FILE),options=options,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
M.closet_colour=colour
-- Global colours on SB's own suit on the world EVE while she wears no closet body (closet/tints.lua): its own
-- painter, ticked right after the colour layer's, given back before a closet body and at coop off.
local Tints=require('closet.tints')
local room -- Below (perf round 17). Perf round 19: a world comrade's wear waits for a pass with room too; round 21:
-- the world tint's read of a new suit too.
world_tint=Tints.world({dress=M.closet,colour=colour,fits=require('closet.fits'),room=function() return room() end,
    game_looks=require('closet.dress').GAME_LOOKS,log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
-- The shape layer (closet/shape.lua): its values in coop-closet-shape.txt; its tick runs each frame right after the
-- colour layer's, page open or not. The Shape page and coop closet shape set it. A name its row lets go of gets
-- back the value the options layer wrote there (options.shaped).
local Shape=require('closet.shape')
local shape=Shape.new({dress=M.closet,store=M.link and M.link.store(Shape.FILE),options=options,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
M.closet_shape=shape
-- Presets and favourites (closet/presets.lua) in coop-closet-presets.txt (an older file copied to
-- coop-closet-presets-v1.txt before it is converted): the Equipment page's Presets button and page, G or R3 on an
-- outfit's row, coop closet preset and coop closet favourite. A preset takes the dress's choices (SB's equipped
-- items in the slots the closet leaves to SB among them) and the options,
-- colour and shape layers, so it is made after them. It has no tick.
local Presets=require('closet.presets')
M.closet_presets=Presets.new({store=M.link and M.link.store(Presets.FILE),
    backup=M.link and M.link.store(Presets.BACKUP),options=options,dress=M.closet,colour=colour,shape=shape,
    -- SB's equipped suit, hair, earring and face accessory (main/boot.lua's M.closet_sb, read only).
    sb=function() if M.closet_sb then return M.closet_sb() end return nil,'no native part' end,
    ponytail=head.ponytail, -- Her ponytail as shown: SB's goes into a preset whose look has no ponytail of its own.
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
-- The Equipment page's studio EVE (closet/equip/studio.lua): its own dress, head and painters over the three layers'
-- values, no file. Added meshes on (the PARTS pick: yes). The page (closet/equip/page.lua) ticks and stops it. Each
-- comrade's closet choice on the studio (Lily, Adam, the Drone: closet/equip/comrades.lua) is kept in its own file
-- (coop-closet-lily.txt, coop-closet-adam.txt, coop-closet-drone.txt).
local Studio=require('closet.equip.studio')
local Comrades=require('closet.equip.comrades')
-- Each comrade's own palette (coop-closet-<kind>-colour.txt): only the studio's painter of that comrade and its Colour
-- & options page use it, so EVE's palette never paints a comrade, a comrade's never paints EVE or another comrade. No
-- dress and no tick: it paints only by painter.
local comrade_colours,comrade_stores={},{}
for _,k in ipairs(Comrades.KINDS) do
    comrade_colours[k]=Colour.new({dress={},store=M.link and M.link.store(Comrades[k].colour),options=options,
        log=function(m) print('[StellarCoop][CL] '..k..' '..tostring(m)..'\n') end})
    comrade_stores[k]=M.link and M.link.store(Comrades[k].file)
end
local function closet_pass() return in_pass and pass_n or nil end
-- Each comrade in the world (closet/comrade_world.lua), by kind: made after the studio, which tells it SB's costumes.
local comrade_worlds={}
local studio=Studio.new({pass=closet_pass,stores=comrade_stores,log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end,
    fits=require('closet.fits'),packs=function() M.closet_packs.once() end,toggles=options.toggles,options=options,
    colour=colour,colours=comrade_colours,shape=shape,parts=true,read_parts=read_parts,
    sb_mesh=function(kind,mesh) local w=comrade_worlds[kind]; if w then w.learn(mesh) end end})
-- Lily, Adam and the Drone in the world (closet/comrade_world.lua, B18): each one's closet choice and own palette on
-- the world comrade's body, ticked after the world tint, stopped at coop off. Never on EVE: the player is never a
-- candidate. The comrades that search in one pass share one walk. Adam and the Drone keep the costumes learnt off the
-- studio in coop-closet-<kind>-world.txt.
local ComradeWorld=require('closet.comrade_world')
local world_characters=ComradeWorld.characters(closet_pass)
-- Perf round 18 (run35d: 'lily world 72.0, adam world 25.0, drone world 6.0' in one pass): one comrade's walk a pass,
-- none outside a world (run35a: 'lily: a world walk took 17.0 ms' on the title).
local world_turn=ComradeWorld.turns(closet_pass)
local world_parts={} -- {timer part, guard name, comrade world} in Comrades.KINDS order (no string made a pass).
for _,k in ipairs(Comrades.KINDS) do
    comrade_worlds[k]=ComradeWorld.new({kind=k,log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end,
        fits=require('closet.fits'),packs=function(wait) return M.closet_packs.once(wait) end,toggles=options.toggles,
        preload=function(paths) if look_preload then return look_preload(paths) end end, -- Perf round 14.
        options=options,colour=comrade_colours[k],worn=function() return studio.comrade_worn(k) end,
        store=k~='lily' and M.link and M.link.store(Comrades[k].world) or nil,characters=world_characters,
        turn=world_turn,world=in_world,room=function() return room() end})
    world_parts[#world_parts+1]={k..' world','closet '..k..' world',comrade_worlds[k]}
end
-- Our rows in SB's Nano Suit and Earring lists (closet/equip/list.lua) and our tiles in its Hair Salon grid
-- (closet/equip/salon.lua), over closet/equip/rows.lua's rows of a model with no filter (Rows applies it) and the
-- icons of closet/equip/icons.lua. The page ticks both at most every EquipPage.TICK s from M.closet.tick, the list
-- only on the Equipment page. The salon's page may not read as tab 1, so its walk (two FindAllOf) runs at most every
-- FIND s while the game stays paused since the Equipment page showed, never while SB's list shows. coop off takes their rows out of
-- SB's lists. The filter is the page's (M.closet_equip.filter); until the page is built it reads 'all'. While a closet
-- page hides SB's list (showing) the list keeps its state.
local Rows=require('closet.equip.rows')
local equip_fits=require('closet.fits')
local model=require('closet.ui.model').new({slots=require('closet.slots'),fits=equip_fits,
    installed=M.closet.installed,presets=M.closet_presets})
local T=require('ui.text')
-- A language change shows within a second.
local all_words=per_while(1,function() return M.words and M.words() or T.en end)
local function words() return all_words().closet end
-- The worn choices as Rows takes them: {[slot]=fit}; a whole fit by its own Slot.
local function worn()
    local out={}
    for _,c in ipairs(M.closet.choices() or {}) do
        if c.slots then for _,s in ipairs(c.slots) do out[s]=c.fit end
        else local f=equip_fits.get(c.fit); if f then out[f.Slot or 'FullOutfit']=c.fit end end
    end
    return out
end
-- No Sort row on SB's lists: the Triangle hint (UI_FaceButton_Top) steps the closet's sorts. Game check of aae42b6a:
-- 'Sort: Custom' sat between Lily's stock outfits and her CNS rows.
local function rows_of(kind,owned,filter)
    local w=words()
    local f=filter or M.closet_equip.filter() or 'all'
    -- A comrade's rows are marked worn by its own closet choice (the studio's), never by EVE's.
    local choices=Comrades.is(kind) and {FullOutfit=studio.comrade_worn(kind)} or worn()
    return Rows.list(model,kind,{filter=f,owned=owned,
        is_fav=function(fit) return M.closet_presets.is_fav(fit) end,
        choices=choices,words=w.equip})
end
-- Perf round 5 (run19: a full name of the pause menu each closet pass, about 130 B): the menu the pause tab gave is kept
-- by its address while the game stays paused; the pause tab's own check (IsValid and full name) runs again at most once
-- a MASTER_NAMED s and at each pause (a menu opened again is read again at once).
local MASTER_NAMED=0.25
local kept_menu={m=nil,at=nil,till=-math.huge}
-- Perf round 6: one closure for every call (a new closure a call was garbage each pass).
local function get_address(x) return x:GetAddress() end
local function address_of(x) local ok,a=pcall(get_address,x); return ok and a or nil end
local menu_up=per_pass(function()
    local k=kept_menu
    if not (M.pause_tab~=nil and game_paused()) then k.m=nil; return nil end
    local now=os.clock()
    if k.m and now<k.till and k.at~=nil and k.m:IsValid() and address_of(k.m)==k.at then return k.m end
    local m=M.pause_tab.master() or nil
    k.m,k.at,k.till=m,m and address_of(m),now+MASTER_NAMED
    return m
end)
local log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end
-- The closet pass's timer (M.closet.tick below): its 10 s summary while the pause menu or the Hair Salon shows (perf
-- round 5: the salon had no summary, SB takes the pause menu out while it shows).
local salon -- closet/equip/salon.lua's, made below.
local timer=require('closet.timer').new({log=log,up=function() return menu_up()~=nil or (salon~=nil and salon.shown()) end})
local icons=require('closet.equip.icons').new({log=log,folder=M.folder})
-- Perf round 17 (run34: list opens of 17-23 ms, an icon import or a studio wear on top of the open's reads): a step
-- that cannot be split inside the Equipment page's part (an icon read, the rested row's studio wear) waits for a pass
-- whose time so far (closet/timer.lua's so_far, the running part's included) is under ROOM s.
local ROOM=0.004
room=function() return timer.so_far()<ROOM end
local list=require('closet.equip.list').new({log=log,master=menu_up,rows=rows_of,icon=icons.row,
    pass=function() return in_pass and pass_n or nil end, -- One read of SB's items a closet pass.
    lap=timer.lap,room=room,
    placeholder=icons.placeholder,
    hiding=function() return M.closet_equip.showing()==true end})
local Salon=require('closet.equip.salon')
local FIND=0.5
local find_at,listed,grid=0,false,nil
-- The salon's walk is allowed only for the Hair Salon opened from the Equipment page: set when the list ticks on that
-- page, dropped at any frame the game is not paused (M.closet.tick). A world shop's salon never gets our tiles: its
-- buy runs through Blueprint events the native hold does not see.
local armed=false
local last_why=nil -- The reason the salon's walk gave no grid, logged when it changes; nil once a grid shows.
local function note(why)
    if why and why~=last_why then log('salon: '..why) end
    last_why=why
end
local function none(why) note(why); grid=nil; return nil end
-- No pause menu needed: SB takes WB_GameMenu_Master out while the Hair Salon shows [V P4 log 15:09:49.974: no master,
-- no LookButton, indicator HairSalon_Back].
salon=Salon.new({log=log,rows=function(owned) return rows_of('hair',owned) end,icon=icons.row,
    hiding=function() return M.closet_equip.showing()==true end,
    find=function()
        if listed then return none("no walk while SB's list shows") end
        if not game_paused() then return none('no walk while the game is not paused') end
        if not armed then return none('no walk: the game was not paused on the Equipment page since') end
        -- Lazy work (perf round, feature 3): the Hair Salon shows in place of SB's pause menu (probe 4: no master
        -- while it shows), so no walk while the pause menu's master is drawn (two FindAllOf, 25 to 80 ms each).
        local m=menu_up()
        local drawn,yes=pcall(function() return m and m:IsVisible() end)
        if drawn and yes==true then return none('no walk while the pause menu shows') end
        local now=os.clock()
        if now>=find_at then
            local why
            find_at=now+FIND
            grid,why=Salon.find()
            if not grid then return none(why) end
            note(not menu_up() and 'the grid shows with no pause menu' or nil)
        end
        return grid
    end})
-- Pack images waiting for a square frame (closet/equip/icons.lua's frame_next): one a frame while the salon or SB's
-- list shows, never on the frame it opens (game check of 77d1e14c: 4520 ms on the salon's open frame). A framed
-- icon goes on its salon tile at once; SB's list fills its rows again once the last waiting icon is framed.
local framing_up,relist=false,false
-- Perf round 5 (run19: icons 15-16 ms a frame, one import or framing step that cannot be split): the next waiting icon
-- waits for a pass whose parts before it took under ICON_ROOM s, never on top of an open, a wear or a warm load.
local ICON_ROOM=0.002
-- Review of 0c156da8: a page whose steady pass stays at or over ICON_ROOM (os.clock steps 1 ms on Windows) would keep
-- its icons waiting for good; after ICON_WAIT busy passes in a row the next icon is framed anyway.
local ICON_WAIT=30
local icon_skips=0
-- A region page shows (its list made below): its pieces' pack images are framed there too (Schizo 1 Dec 2026: every
-- Head row showed the face glyph). A framed icon goes on its shown region rows at once; once the last waiting icon is
-- done the page's rows read their icons again, so an image that did not load shows its slot's glyph (B15).
local region_up=function() return false end
local region_reicon=function() end
local function frame_one()
    if not (salon.shown() or listed or region_up()) then framing_up=false; return end
    if not framing_up then framing_up=true; return end
    if icons.waiting()==0 then return end
    if timer.spent()>=ICON_ROOM and icon_skips<ICON_WAIT then icon_skips=icon_skips+1; return end
    icon_skips=0
    local fit,path,tex=icons.frame_next()
    if fit then salon.reicon(fit,path,tex); region_reicon(fit); relist=relist or listed end
    if icons.waiting()==0 then region_reicon(nil) end
    if relist and icons.waiting()==0 then relist=false; list.refresh() end
end
-- Each frame ends the icons' frame (B12: their PNG imports are capped a frame; a frame over 50 ms is said).
local function frame_icons()
    frame_one()
    icons.pass()
end
-- Our Exterior buttons (closet/equip/buttons.lua) under SB's seven: Presets, then the regions with pieces, each with
-- its glyph (closet/ui/icons/<id>.png). Perf round: the regions are read again only when the catalogue (Fits.use
-- makes a new Fits.PACKS) or the count of shape rows changed, not each second (closet/ui/model.lua's tiles walk every fit).
local Buttons=require('closet.equip.buttons')
-- The key: the catalogue tables and the shape row count, compared one by one (no string built at each read).
local shown_packs,shown_by,shown_n,shown_ids=nil,nil,nil,{}
local buttons=Buttons.new({log=log,master=menu_up,glyph=icons.glyph,
    pass=function() return in_pass and pass_n or nil end,shown=function()
    local r=shape.rows()
    local n=r and #r or 0
    if equip_fits.PACKS~=shown_packs or equip_fits.BY_ID~=shown_by or n~=shown_n then
        shown_packs,shown_by,shown_n=equip_fits.PACKS,equip_fits.BY_ID,n
        shown_ids=Buttons.shown(model,require('closet.slots'),shape)
    end
    return shown_ids
end})
-- A region's page (closet/equip/region_list.lua): our instance of SB's live list class with copies of SB's row (the
-- class kept by the list, else the class of a row SB's list still holds on the grid), the icons of icons.lua. In SB's
-- list frame its header reads the page's name (ui/text's closet.tabs).
local function sb_list() return menu_up().WB_Equip_Set.WB_Equip_Inven end
local region_list=require('closet.equip.region_list').new({log=log,master=menu_up,icon=icons.row,
    placeholder=icons.placeholder,room=room,
    title=function(id) return words().tabs[id] end,
    -- A coming soon page's line; a built page with no row (its Favorites sort with no favourite) says so.
    message=function(id,rows)
        local e=words().equip
        if require('closet.equip.page').COMING[id] then return e and e.tiles and e.tiles.coming end
        if rows and #rows==0 then return e and e.no_favs end
    end,
    make_row=require('closet.equip.list').make_row,
    class=function() local ok,c=pcall(function() return sb_list():GetClass() end); return ok and c or nil end,
    row_class=function()
        local c=list.row_class()
        if c then return c end
        local ok,r=pcall(function()
            local first=nil
            require('core.unreal').each(sb_list().ListView_Inven:GetListItems(),function(_,x) first=first or x end)
            return first and first:GetClass()
        end)
        return ok and r or nil
    end})
region_up=function() return region_list.shown() end
region_reicon=function(fit) region_list.reicon(fit) end
-- The list the page ticks: read only on the Equipment page; its kind also tells the salon's walk to wait.
local paced=setmetatable({tick=function(still)
    if not (menu_up() and equip_page()) then listed=false; return nil end
    armed=true
    M.closet_packs.once() -- Our rows list the packs' outfits: the catalogue read at the page's first show.
    timer.lap('packs')
    local kind=list.tick(still) -- still: closet/equip/page.lua's (perf round 13).
    listed=kind~=nil
    return kind
end},{__index=list})
-- Until main/ui.lua's step equip builds the page (with the native part loaded, M.link): every field does nothing.
M.closet_equip=setmetatable({},{__index=function() return function() end end})
equip={list=paced,salon=salon,studio=studio,comrade_colours=comrade_colours,read_parts=read_parts,
    sb_equip=function(kind) local w=comrade_worlds[kind]; if w then w.seek() end end,model=model,rows=Rows,log=log,master=menu_up,buttons=buttons,icons=icons,
    -- The Custom sort's rows by the sorted list's kind: the CNS earrings on SB's Earring list (B22), else EVE's outfits.
    custom_rows=function(kind) return rows_of(kind=='earring' and 'earring' or 'suit',{},'custom') end,
    region_list=region_list,words=all_words,
    -- The online page's guide words (ui/text/guide.lua) in the game's language, kept as the words.
    guide_words=per_while(1,function()
        return require('ui.text.guide').pick(M.kit and M.kit.language(),M.settings and M.settings.ui_language)
    end),
    -- The native input reads run on the frame's thread (closet/reads.lua): the ones that do not consume are kept for
    -- the pass, the reads at rest kept its REST s.
    reads=require('closet.reads').new({M=M,pass=closet_pass,log=log}),
    hints=require('closet.equip.hints').new({master=function()
        if salon.shown() then return salon.master() end
        return menu_up()
    end,log=log,
    -- SB's input device 5 drew DualSense glyphs (game logs user39 and run44: uidev=5 with SB's btn_ps_r_v and
    -- KeyIcon_DualSense_Gamepad_DPad_Left). shortcut: the bytes of other PlayStation pads are not seen in a log: they
    -- get SB's PlayStation textures drawn by closet/equip/hints.lua as any other pad does; add one once a log shows it.
    -- A keyboard (1, 2) or no report reads nil: its hints keep SB's key glyphs (review of 8b687a1b).
    ps=function()
        local d=M.link and M.link.uidev and M.link.uidev()
        if not d or d<3 or d>6 then return nil end
        return d==5
    end}),
    lap=timer.lap, -- The page's parts of a closet pass (closet/timer.lua): list, salon, buttons and the rest.
    room=room, -- Perf round 17: the rested row's studio wear waits for a pass with room.
    -- The pause menu's tab, asked only while a paused pause menu lives (never each frame in a world).
    pause_page=function() if menu_up() and M.pause_page then return (M.pause_page()) end end}
-- coop closet probe (closet/ui/probe.lua): its tick runs each frame after the dress watchdog's, under main/frame.lua's
-- guard of its own, so one that raises never skips the others. coop off stops it with the dress.
local probe=require('closet.ui.probe').new({kit=function() return M.kit end,world=function() return M.hud_shown end,
    own=function() return M.closet.own() end,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
-- coop closet thumbs: its rig's path in coop-closet-thumbs.txt; it waits while the SBO menu is open on any tab (it
-- covers the left of the screen), the game is paused or shows a screen, or our HUD is not shown (no game world).
local Thumbs=require('closet.thumbs')
local thumbs=Thumbs.new({log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end,folder=M.folder,
    installed=M.closet.installed,store=M.link and M.link.store(Thumbs.FILE),world=function() return M.hud_shown end,
    paused=paused,
    menu_open=function() return M.menu~=nil and M.menu.is_open() end,
    -- Perf round 15: thumbs ticks last; its canvas warm-up waits for a pass whose parts before it took under ICON_ROOM s.
    room=function() return timer.spent()<ICON_ROOM end,
    status=function() return M.link and M.link.status() end})
M.closet_thumbs=thumbs -- The Equipment page's Make preview pictures row starts it.
-- The pack catalogue (closet/packs.lua): every installed *.dekcns.json pack from the DLL's list coop-cns-packs.txt.
-- Each pack's outfits are kept across game sessions in closet-index.txt beside closet-thumbs (closet/cache/index.lua,
-- keyed by the pack parser's format, closet/packs.lua's Packs.FORMAT: an install that keeps the parser keeps the
-- index): an unchanged pack is not parsed again. The read runs in steps from the first closet
-- tick (the title screen), PACKS_BUDGET s a frame, so it ends before the pause menu opens; coop closet rescan and a
-- page that opens before it ended read it whole at once. Each later load (our HUD shown again: a save load, a map
-- change) runs the load check: each listed pack's size again, a gone pack out, a resized one read again.
local Index=require('closet.cache.index')
local Link=require('core.link')
local Packs=require('closet.packs')
M.closet_packs=Packs.new({paks=require('core.pak_gate').paks_of(M.folder),
    list=M.folder and M.folder..'\\coop-cns-packs.txt',read=Link.files.read,
    index=M.folder and Index.new({file=M.folder..'\\closet-index.txt',version='parser '..Packs.FORMAT,
        read=Link.files.read,write=Index.write_file,log=log}),
    size=function(path) -- Bytes by seek, no read; nil when it does not open (gone).
        local f=io.open(path,'rb')
        if not f then return nil end
        local n=f:seek('end')
        f:close()
        return n
    end,
    log=function(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end})
-- Each read's suits and head pieces become closet/fits.lua's pack fits (Fits.use): Full outfit lists the suits, the
-- Head tab the rest. The stock hairs and ponytails (closet/head/stock.lua, read from the game's tables) and the
-- stock suits (closet/suits.lua, from the same read) join the pack
-- catalogue there; a pack item whose id starts with SB. is refused (those ids are the stock's). Stock.build gives the
-- two cut hairs and a why when its read fails: that is merged and read again at the next once() in a world. It reads
-- the game's tables, so it runs in a world, on a frame of its own after the packs' last step.
local Fits=require('closet.fits')
local Stock=require('closet.head.stock')
local stock,stock_ok,last={},false,{}
local function say(m) print('[StellarCoop][CL] '..tostring(m)..'\n') end
local function merged_catalogue()
    local merged={}
    for id,item in pairs(last) do
        if tostring(id):sub(1,3)=='SB.' then say('pack item '..tostring(id)..' refused: SB. ids are the stock ids')
        else merged[id]=item end
    end
    for id,item in pairs(stock) do merged[id]=item end
    return merged
end
local function merge() Fits.use(merged_catalogue()) end
-- Perf round 18 (run35d 16:29:37.11: 'restore 5.0, packs 16.0, dress 5.0', the merge and the restore's preload ask in
-- one 22 ms pass): the read's merge in steps (Fits.use_steps). merged_at: the closet pass it ended in. A wait (the
-- restore, the world comrades) gets false in that pass.
local merging,merged_at,merge_passes=nil,nil,0
local stock_step=nil -- The async preload before the stock read (Stock.preload), or nil.
-- Review of 01c37afe: the stock read and its preload find through core/unreal.lua's object_at (the soft path, a
-- name-hash find), not UE4SS's StaticFindObject, a walk of the object array (25 to 35 ms a path not in memory: run32's
-- 'stock 5079 ms' are about 28.5 ms for each of its 178 loads, 'Asset loaded' lines 25 ms apart). Gives the object in
-- memory (or nil) with whether object_at could tell (no pawn for its proof yet: it cannot).
local function stock_find(p,pc)
    local ok,x,told=pcall(require('core.unreal').object_at,p,pc)
    if ok and told~=nil then return x,true end
    return nil,false
end
-- Perf round 15: the controller object_at's proof reads, set around a step of the read or its probe (with_pc) and
-- dropped after it: no game object is kept from one pass to the next.
local step_pc=nil
local function pc_dropped(...) step_pc=nil; return ... end
local function with_pc(f,...)
    local got,pc=pcall(require('core.unreal').controller)
    step_pc=got and pc or nil
    return pc_dropped(f(...))
end
-- Stock.env over stock_find, the walk where it cannot tell; n.soft and n.walk count the finds of each. async: Stock.env's.
local function stock_env(n,async)
    local U=require('core.unreal')
    return Stock.env(say,function(p)
        local x,told=stock_find(p,step_pc)
        if told then n.soft=n.soft+1; return x end
        n.walk=n.walk+1
        return U.valid(StaticFindObject(p))
    end,async)
end
-- Perf round 19 (run36a 18:16:53.8 to 55.9: 37 'Asset loaded' lines in the read in steps, its mesh units 22 to 27 ms):
-- a path the preload brought in that is gone again when its unit runs is asked async again, EVE as world context and
-- callback target as in the preload (closet/equip/studio.lua's Studio.load_async, polled by Studio.done_loading). Its
-- unit waits for it, STOCK_AGAIN_WAIT s at most. No EVE or no route: loaded at once as before. n.again counts them.
local STOCK_AGAIN_WAIT=2
local again_uuid=2000000 -- LatentInfo UUIDs of their own (the stock preload's count from 1, the restore's from 1000000).
local function stock_async(n)
    local U=require('core.unreal')
    return {clock=os.clock,wait=STOCK_AGAIN_WAIT,
        ask=function(p)
            local eve=assert(step_pc and U.valid(step_pc:K2_GetPawn()),'no EVE')
            again_uuid=again_uuid+1
            Studio.load_async(p,eve,again_uuid)
            n.again=n.again+1
        end,
        loaded=function(p)
            local x,told=stock_find(p,step_pc)
            if not told then return nil end
            if not x then return false end
            return Studio.done_loading(x)
        end}
end
local function read_stock(env)
    local ok,items,why=pcall(function() return Stock.build(env) end)
    if ok then stock,stock_ok=items or {},why==nil else say('stock: '..tostring(items)) end
end
local stock_work=nil -- The stock read in steps (stock_steps below), or nil.
local function build_stock()
    stock_step,stock_work=nil,nil
    timer.part('stock',function()
        local t0,n=os.clock(),{soft=0,walk=0}
        with_pc(read_stock,stock_env(n)) -- read_stock raises nothing: its pcall says why.
        -- The next game check times the read (the preload's probe has its own line).
        say(('stock: read in %.0f ms: %d find(s) through object_at, %d by the walk (review of 01c37afe)')
            :format((os.clock()-t0)*1000,n.soft,n.walk))
    end)
end
local PACKS_BUDGET=0.004 -- s of pack reading a frame.
local STOCK_BUDGET=0.004 -- s of the stock's preload or read a frame (below).
-- Perf round 15 (run34: perf round 14's coroutine over Stock.build stopped at its last line: UE4SS v4.0.0 refuses each
-- of its functions called on a coroutine thread, print among them, about 4 ms a refusal. Its steps took 90 ms, then
-- 18 to 22 ms, with the tables never read; then the read at once took 96 ms): Stock.steps' units, STOCK_BUDGET s a
-- pass, on the game thread (no coroutine): a unit of a kind that took the budget runs alone in its pass. Every line
-- is said between steps. true once the read ended. A step that raises: the read at once, as before.
local stock_stats,stock_n,stock_t0,stock_worst=nil,nil,0,0
local function stock_steps()
    local ended=false
    timer.part('stock',function()
        if not stock_work then
            stock_n,stock_t0,stock_worst={soft=0,walk=0,again=0},os.clock(),0
            stock_work,stock_stats=Stock.steps(stock_env(stock_n,stock_async(stock_n)))
        end
        local t=os.clock()
        local fine,done,items,why=pcall(with_pc,stock_work,STOCK_BUDGET)
        step_pc=nil
        stock_worst=math.max(stock_worst,os.clock()-t)
        if not fine then
            say('stock: the read in steps stopped ('..tostring(done)..'): read at once')
            stock_work=nil
            return
        end
        if not done then return end
        stock_work,ended=nil,true
        stock,stock_ok=items or {},why==nil
        local count=0
        for _ in pairs(stock) do count=count+1 end
        local st=stock_stats
        say(('stock: read in %.0f ms: %d find(s) through object_at, %d by the walk (review of 01c37afe), %d item(s), in '
            ..'%d pass(es) of %d unit(s), the longest %.0f ms, the slowest unit %.0f ms (%s) (perf round 15: no '
            ..'coroutine); %d path(s) gone since the preload asked async again, the slowest unit on %s (perf round '
            ..'19)'):format((os.clock()-stock_t0)*1000,stock_n.soft,stock_n.walk,count,st.steps,st.units,
            stock_worst*1000,st.slowest*1000,tostring(st.kind),stock_n.again,tostring(st.what or 'no path')))
    end)
    if stock_work==nil and not ended then build_stock(); ended=true end
    return ended
end
-- Perf round 13 (run32: 'stock 5079 ms' in one closet pass 0.3 s after the first world's ClientRestart, 178
-- synchronous LoadAsset calls, a 5.8 s gap of the game: the step waits for EVE in a world, never for SB's loading
-- screen, so it can freeze play): the paths the stock read would load (Stock.wanted, a find that walks nothing:
-- core/unreal.lua's object_at) are asked async first through closet/equip/studio.lua's Studio.load_async with EVE as
-- world context and callback target, then polled (Studio.done_loading), STOCK_BUDGET s a frame, for at most
-- STOCK_WAIT s (Stock.preload). The read then finds them in memory. No proof of the soft path, no flag table or a
-- call that raises: the read as before. The probe and the read still read the tables in their frames.
-- tests/lua/main/idle_test.lua (26 StaticFindObject calls in an idle world with no pawn: 8 walks of the read's finds,
-- 18 of the cut hairs' string tables): with no EVE the read ran at once. object_at cannot tell a path in memory
-- without her pawn, so each of its finds walked the object array (25 to 35 ms a path not in memory). Now the read
-- waits for EVE in a world; a page that opens first reads at once (M.closet_packs.once). One line says how long it
-- waited once she comes. Review of 083f44eb: the 18 string-table finds came with or without her pawn (core/unreal.lua's
-- game_text). Stock.env's text now finds the tables through the env's find too (closet/head/stock.lua).
local STOCK_WAIT=10
local eve_wait=nil -- os.clock() when the stock began to wait for EVE in this world, or nil.
local function stock_preloaded()
    if not (Stock.preload and Stock.steps and Studio.load_async and Studio.done_loading) then return true end
    if not stock_step then
        local U=require('core.unreal')
        local pc=U.controller()
        local eve=pc and U.valid(pc:K2_GetPawn())
        if not eve then eve_wait=eve_wait or os.clock(); return false end
        if eve_wait then
            say(('closet stock: the read waited %.1f s for EVE in this world (no walk without her pawn)')
                :format(os.clock()-eve_wait))
            eve_wait=nil
        end
        local uuid=0
        local function find(p) return stock_find(p,step_pc) end
        local env=stock_env({soft=0,walk=0})
        env.in_memory=function(p) return (find(p)) end
        -- Perf round 15 (run34: 'probe 43 ms' in the pass of the canvas warm-up's 30 ms): the probe in Stock.steps'
        -- units, STOCK_BUDGET s a pass (false until it ended), its row names looked up in none.
        local probe=Stock.steps(env,{mode='wanted'})
        stock_step=Stock.preload({wanted=function()
                local done,paths,why=probe(STOCK_BUDGET)
                if not done then return false end
                return paths,why
            end,
            ask=function(p)
                assert(U.valid(eve),'EVE is gone')
                uuid=uuid+1
                Studio.load_async(p,eve,uuid)
            end,
            loaded=function(p)
                local x,told=find(p)
                if not told then return nil end
                if not x then return false end
                return Studio.done_loading(x)
            end,
            clock=os.clock,budget=STOCK_BUDGET,wait=STOCK_WAIT,log=say})
    end
    local ok,e=pcall(with_pc,stock_step)
    step_pc=nil
    if not ok then error(e,0) end
    return e
end
-- Perf round 14 (run33: one 556 ms closet pass at the restore, the earrings' skeleton about 250 ms, the wear's loads
-- 93 ms): the kept look's paths not in memory (a find through object_at, no walk) asked async with EVE as world context
-- and callback target, polled STOCK_BUDGET s a pass for at most RESTORE_WAIT s, as the stock preload above (its own
-- LatentInfo UUIDs from RESTORE_UUID, none of the stock's). nil (worn at once): no EVE, no route.
local RESTORE_WAIT,RESTORE_UUID=5,1000000
-- Perf round 15: the dress's mix again asks through it too (what: 'closet mix again'). Each ask of the Lua load takes
-- a UUID of its own: an action of an earlier call may still wait in a paused world.
local uuid=RESTORE_UUID
function look_preload(paths,what)
    if not (Stock.preload and Studio.load_async and Studio.done_loading) then return nil end
    local U=require('core.unreal')
    local pc=U.controller()
    local eve=pc and U.valid(pc:K2_GetPawn())
    if not eve then return nil end
    local function find(p) return stock_find(p,pc) end
    return Stock.preload({what=what or 'closet restore',
        wanted=function()
            local out={}
            for _,p in ipairs(paths) do
                local x,told=find(p)
                if not told then return nil,'a find cannot tell a path in memory yet' end
                if not x then out[#out+1]=p end
            end
            return out
        end,
        ask=function(p)
            assert(U.valid(eve),'EVE is gone')
            uuid=uuid+1
            Studio.load_async(p,eve,uuid)
        end,
        loaded=function(p)
            local x,told=find(p)
            if not told then return nil end
            if not x then return false end
            return Studio.done_loading(x)
        end,
        -- Review of round 21: a path not in after its wait goes to Dress.LATE (Studio.late); the poll goes past it and
        -- the wear never loads it on the game thread.
        late=Studio.late and function(p,took) return Studio.late(p,took,find) end,
        clock=os.clock,budget=STOCK_BUDGET,wait=RESTORE_WAIT,log=say})
end
local ready=false -- The catalogue was merged into Fits at least once this Lua load.
local phase=nil -- The read in steps: 'read' (packs), 'stock' (the preload, in a world), 'stock read', 'merge', or nil.
local hud_was,loads=false,0 -- Our HUD at the last tick; its rises (the first is the boot's own world).
local keys_left=true -- Key icons of the hints still to preload (closet/equip/hints.lua preload_next).
-- Review of 083f44eb (tests/lua/main/idle_test.lua: 10 StaticFindObject calls at the title, one a key icon, each with a
-- LoadAsset on a miss): the key icons are asked async in a world as the look's paths (look_preload: EVE as world
-- context and callback target, polled STOCK_BUDGET s a pass), then held one a pass, each found through object_at's
-- soft path. No StaticFindObject, no LoadAsset on the game thread. No EVE yet: they wait. One the load did not bring
-- is left for the first show, which loads it as before.
local key_step,key_held=nil,false -- This world's async load of the key icons; true once it ended.
local function key_find(p) return (stock_find(p,step_pc)) end
local function keys_tick()
    if key_held then return with_pc(equip.hints.preload_next,key_find) end
    if not key_step then
        key_step=look_preload(equip.hints.key_paths(),'closet key icons')
        if not key_step then return true end
    end
    local fine,done=pcall(key_step)
    if fine and not done then return true end
    if not fine then say('closet key icons: the async load stopped ('..tostring(done)..'): held as found') end
    key_held=true
    return true
end
local icons_left=true -- Framed squares still to preload (closet/equip/icons.lua preload_next).
-- tests/lua/main/session_ui_test.lua (the boot read's 'no pack list' line in the first frame of a Lua load): the DLL
-- lists the packs at its start, which may come after the closet's first pass ('no start yet'). The boot read is quiet:
-- with no list it ends with an empty catalogue and no line. boot_why keeps why; the first page or wear that needs the
-- catalogue (once, not a wait) reads it again at once, which says the line if the list is still missing.
local boot_why=nil
local scan=M.closet_packs.scan
M.closet_packs.scan=function(fresh)
    boot_why=nil
    local catalogue,report=scan(fresh)
    last=catalogue or {}
    if not stock_ok then build_stock() end
    merge()
    ready,phase,merging=true,nil,nil
    return catalogue,report
end
-- The packs' step of a closet pass: the read at boot, the load check at each later load, then the stock and merge.
local function packs_tick()
    local hud=M.hud_shown==true
    if hud and not hud_was then
        loads=loads+1
        if loads>1 and ready and not phase then M.closet_packs.begin(true); phase='read' end
    end
    hud_was=hud
    if not hud then -- A load: the preload and the read start again in the next world, the key icons' load too.
        stock_step,stock_work,eve_wait,key_step,key_held=nil,nil,nil,nil,false
        if phase=='stock read' then phase='stock' end
    end
    if not ready and not phase then M.closet_packs.begin(nil,true); phase='read' end
    if phase=='read' then
        local done,catalogue,report=M.closet_packs.step(PACKS_BUDGET)
        if not done then return end
        if not ready then boot_why=report and report.why end
        local changed=not ready or (report and (report.read+report.indexed+report.removed)>0)
        last=catalogue or {}
        phase=(not ready or not stock_ok) and 'stock' or nil
        if not phase and changed then merge() end -- A load check that changed the catalogue.
    elseif phase=='stock' and hud then -- Stock.read finds the game's tables in a world only.
        if not stock_ok and not stock_preloaded() then return end
        -- Perf round 15 (run34: 'stock 90.0, packs 92.0' in the pass of the preload's last poll, the read's first step
        -- added to it): the read begins at the next pass.
        phase='stock read'
        if not stock_ok then say('closet stock: the read begins a pass after the preload ended (perf round 15)') end
    elseif phase=='stock read' and hud then
        if not stock_ok and not stock_steps() then return end
        -- Perf round 14 (review of c36bb66e): the merge in a pass of its own, the restore (it waits for ready) after.
        phase='merge'
    elseif phase=='merge' then
        merging=merging or Fits.use_steps(merged_catalogue())
        merge_passes=merge_passes+1
        if not merging(PACKS_BUDGET) then return end
        say(('closet packs: merged in %d pass(es) (perf round 18)'):format(merge_passes))
        merging,merged_at,merge_passes=nil,pass_n,0
        ready,phase=true,nil
    -- The hints' key icons in a world once the catalogue is in (keys_tick above). Review of 57f3c169: never a LoadAsset
    -- in a world (about 55 ms, a frame over 16 ms while the player is in control): the async load has none.
    elseif keys_left and hud and not phase then
        keys_left=keys_tick()
    -- Perf round 6 (run20: icons 15-16 ms a frame on a menu): then the framed squares of the catalogue, one a frame, on
    -- the title screen only (an import in a world is a frame over 16 ms while the player is in control).
    elseif icons_left and not hud and M.at_title==true then
        icons_left=icons.preload_next(last)
    end
end
-- The catalogue for a caller: true once merged. wait (the dress's restore, the world Lily): false while the read in
-- steps goes on, so the caller tries again later. Else (a page, a wear) a read not ended is ended now, under a guard
-- of its own, one line said. A stock read that failed is made again at the next call in a world (a map load).
M.closet_packs.once=function(wait)
    if ready and wait and in_pass and merged_at==pass_n then return false end -- Perf round 18: a pass after the merge.
    if ready then -- A load check going on keeps the catalogue it began with.
        if not stock_ok and M.hud_shown and not phase then
            M.guarded('closet stock',function() build_stock(); merge() end)
        end
        if boot_why and not wait then
            say(('closet packs: the boot read found %s (the DLL lists the packs at its start): read again at once')
                :format(boot_why))
            M.guarded('closet packs',M.closet_packs.scan)
        end
        return true
    end
    if wait then
        if not phase then M.closet_packs.begin(nil,true); phase='read' end
        return false
    end
    if phase then say('closet packs: needed before the read in steps ended: read at once') end
    M.guarded('closet packs',M.closet_packs.scan)
    return ready
end
-- The SBO menu's Closet row (ui/kit/hub_online.lua's has.closet, main/ui.lua) and coop closet menu: open closes the
-- SBO menu, then the next closet tick (the game thread) asks main/boot.lua's M.pause_open_equip once for the pause menu
-- on its Equipment page. 'opened' (SB took the request; its next UI tick may still refuse, SB's own behaviour) and
-- 'shown' (the open menu now on Equipment) tell nothing; any other answer, or no
-- export, tells closet.equip.no_open. shown answers true until coop off's M.closet.stop.
local open_asked=false
M.closet_open={shown=function() if not stopped then return true end end,
    open=function()
        if M.menu then M.menu.close() end
        open_asked=true
        return true,'closet menu: the pause menu opens on its Equipment page'
    end}
local function open_equip()
    open_asked=false
    local word,why=nil,'the runtime has no pause_open_equip'
    if M.pause_open_equip then word,why=M.pause_open_equip() end
    if word=='opened' or word=='shown' then return end
    log('closet open: the pause menu did not open: '..tostring(word or why))
    if M.tell then M.tell(function(t) return t.closet.equip.no_open end) end
end
local dress_tick,dress_stop,dress_restore=M.closet.tick,M.closet.stop,M.closet.restore
-- Perf round 18: the paint layers' next pass after a held one ('options', then 'colour'), nil when none waits; its
-- line said once a Lua load.
local paint_next,paint_said=nil,false
local tint_said=false -- Perf round 19: the world tint's wait for a world said once a Lua load.
-- Each part of a closet pass under a guard of its own, timed (closet/timer.lua): main/frame.lua calls the restore,
-- then the tick, each frame; the tick ends the pass, said when it took over closet/timer.lua's BUDGET.
local function run(part,name,f,...) return timer.part(part,M.guarded,name,f,...) end
M.closet.restore=function()
    if not in_pass then frames=frames+1 end
    run('restore','closet',dress_restore)
end
M.closet.tick=function()
    in_pass,pass_n=true,pass_n+1
    if open_asked then run('open','closet open',open_equip) end
    run('packs','closet packs',packs_tick)
    run('dress','closet',dress_tick)
    run('head','closet head',head.tick) -- Its own watchdog, also with no body mixed; before the options layer.
    run('head parts','closet head parts',head.parts_tick) -- SB's own hair's parts, with or without a closet look.
    -- Perf round 16: in a frame a restore or mix again stage wore, the paint layers wait for the next. A dress with no
    -- held (tests/lua/main/fixture.lua's stub) never holds them. Perf round 18: the head part's watchdog re-wear holds
    -- them too (review of round 16). The pass after a held one paints the options layer alone, the next the colour and
    -- shape layers (run35: 'options 5.0 ... colour 10.0' in one 17 ms pass after the restore's body).
    local held=(M.closet.held and M.closet.held()) or (head.held and head.held())
    local paint_options,paint_colour=not held,not held
    if held then paint_next='options'
    elseif paint_next=='options' then
        paint_colour,paint_next=false,'colour'
        if not paint_said then
            paint_said=true
            log('closet: after a held frame the options layer paints a frame before the colour and shape layers (perf '
                ..'round 18)')
        end
    elseif paint_next=='colour' then paint_options,paint_next=false,nil end
    if paint_options then run('options','closet options',options.tick) end
    -- The salon's permission dropped at an unpaused frame (no engine call while it is not set).
    if armed and not game_paused() then armed=false end
    run('equip','closet equip',M.closet_equip.tick) -- The page: list, salon, then the studio.
    run('icons','closet icons',frame_icons)
    if paint_colour then run('colour','closet colour',colour.tick) end
    -- Perf round 19 (run36a 18:16:04.53: 'world tint 7.0' on the title, the title's EVE read and painted): in a world
    -- only, as the restore and the world comrades.
    if in_world() then run('world tint','closet world tint',world_tint.tick)
    elseif not tint_said then
        tint_said=true
        log('closet world tint: waits for a world (perf round 19)')
    end
    for i=1,#world_parts do local p=world_parts[i]; run(p[1],p[2],p[3].tick) end
    if paint_colour then run('shape','closet shape',shape.tick) end
    run('probe','closet probe',probe.tick)
    run('thumbs','closet thumbs',thumbs.tick)
    timer.finish()
    in_pass=false
end
-- coop off: each part stopped under a guard of its own, as the tick does, so one that raises never skips the others.
-- The Closet row goes first, a waiting open with it.
M.closet.stop=function()
    stopped,open_asked=true,false
    M.guarded('closet',dress_stop)
    M.guarded('closet head',head.stop)
    M.guarded('closet options',options.stop)
    for i=1,#world_parts do local p=world_parts[i]; M.guarded(p[2],p[3].stop) end
    M.guarded('closet world tint',world_tint.stop) -- SB's suit values back before the colour records go.
    M.guarded('closet colour',colour.stop)
    M.guarded('closet shape',shape.stop)
    M.guarded('closet probe',probe.stop)
    M.guarded('closet thumbs',thumbs.stop)
    M.guarded('closet equip',M.closet_equip.stop) -- Each of list, salon and studio under a guard of its own.
end
return require('closet.commands').new({dress=M.closet,fits=require('closet.fits'),probe=probe,thumbs=thumbs,
    colour=colour,shape=shape,packs=M.closet_packs,options=options,
    presets=M.closet_presets,closet_open=M.closet_open})
end,
build={
-- The Equipment page's controller (closet/equip/page.lua) over the parts new made: hover, select, wear and favourite
-- on our rows and tiles; main/input.lua's pad_event and main/keys.lua's binds hand it their words while it shows.
-- R3 and the D-pad Right press come from main/boot.lua's pad_bits and coop_held (M.wheel_reads.held), the arrow
-- presses on a closet page from its nav_presses, the left clicks there from its left_clicks. The native hold
-- on SB's input goes through its M.pause_hold. The closet's pages (closet/equip/page_model.lua over the four layers,
-- presets, thumbs and the studio) show on a ui/kit/online_page.lua page in the paused pause menu; their notices go
-- through M.tell. The studio camera and lights (closet/equip/camera.lua) write the studio actor, keep their preset in
-- coop-closet-studio.txt and read main/boot.lua's pad bits and levels, held keys and mouse wheel and the kit's mouse.
equip=function(M,Ui)
    -- SB's own list close for Back on the Custom list (native/src/closet/equip_hold.h close_verdict), the closet's own
    -- export (Schizo 1 Dec 2026): 'asked' (SB's next Equipment tick closes its list), 'off' (not the pinned game build,
    -- coop off, or after its fault), or nil and why (an older DLL, no native part). How many of two arguments come back
    -- is the answer, as main/boot.lua's M.pause_hold.
    local function list_close(M)
        local f,no=nil,'no native part'
        if M.folder and package and package.loadlib then
            f,no=package.loadlib(M.folder..'\\StellarCoop.dll','coop_equip_list_close')
        end
        return function()
            if type(f)~='function' then
                return nil,'the native part has no coop_equip_list_close ('..tostring(no)..')'
            end
            local got=select('#',f(0,0))
            if got==1 then return 'asked' end
            if got==2 then return 'off' end
            return nil,'coop_equip_list_close answered '..got
        end
    end
    local Cam=require('closet.equip.camera')
    local cam=Cam.new({studio=equip.studio.actor,store=M.link and M.link.store(Cam.FILE),log=equip.log,
        pad_bits=equip.reads.pad_bits,pad_levels=equip.reads.pad_levels,held_keys=equip.reads.held_keys,
        mouse_wheel=equip.reads.mouse_wheel,
        pointer=function() if M.kit then return M.kit.pointer() end end})
    local pm=require('closet.equip.page_model').new({model=equip.model,options=M.closet_options,
        colour=M.closet_colour,comrade_colours=equip.comrade_colours,shape=M.closet_shape,presets=M.closet_presets,thumbs=M.closet_thumbs,dress=M.closet,
        words=equip.words,studio=equip.studio,log=equip.log,cam=cam,
        tell=function(key) -- 'closet.reset_done': that text of each language.
            if M.tell then M.tell(function(t) for k in key:gmatch('[^.]+') do t=t[k] end return t end) end
        end})
    M.closet_equip=require('closet.equip.page').new({list=equip.list,salon=equip.salon,studio=equip.studio,
        model=equip.model,rows=equip.rows,closet=M.closet,presets=M.closet_presets,thumbs=M.closet_thumbs,
        buttons=equip.buttons,region_list=equip.region_list,cam=cam,read_parts=equip.read_parts,
        hints=equip.hints,
        custom_rows=equip.custom_rows,sb_equip=equip.sb_equip,
        pause_top=function(on) if M.pause_top then return M.pause_top(on) end end,
        top_presses=function() if M.top_presses then return (M.top_presses()) end end,
        pause_sticks=function(on) if M.pause_sticks then return M.pause_sticks(on) end end,
        list_close=list_close(M),
        -- SB's input device: 3 to 6 a pad, 1 or 2 a keyboard [R ui/kit/kit.lua device()].
        pad_device=function() local d=M.link and M.link.uidev and M.link.uidev(); return d~=nil and d>=3 and d<=6 end,
        tell=function(pick) if M.tell then M.tell(pick) end end,
        made=function(fit) -- Make preview's square icon read again: on its salon tile and SB's list rows now.
            local file=require('closet.thumbs').framed_file(M.folder,fit)
            equip.icons.drop(file)
            local path,tex=equip.icons.path(file)
            if path then equip.salon.reicon(fit,path,tex) end
            -- B29: in place, the selection kept (a refill moved it to SB's first row). B39: tex on the drawn entries.
            equip.list.reicon(fit,tex)
            return tex -- B39: the region page's rows take it too (closet/equip/page.lua).
        end,
        pause_page=equip.pause_page,lap=equip.lap,room=equip.room,log=equip.log,page_model=pm,master=equip.master,
        words=equip.words,
        guide_words=equip.guide_words,
        theme=Ui and Ui.THEME,pointer=function() if M.kit then return M.kit.pointer() end end,
        sound=function(name) if M.kit then M.kit.sound(name) end end,
        pad_bits=equip.reads.pad_bits,dpad_held=equip.reads.dpad_held,nav_presses=equip.reads.nav_presses,
        nav_drop=function() if M.nav_presses_drop then M.nav_presses_drop() end end,
        left_clicks=equip.reads.left_clicks,held_keys=equip.reads.held_keys,nav_held=equip.reads.nav_held,
        pad_levels=equip.reads.pad_levels,
        pause_hold=function(n) if M.pause_hold then return (M.pause_hold(n)) end end})
end,
},
}
