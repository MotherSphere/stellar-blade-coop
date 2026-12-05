-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the page's controller over the wiring's list (closet/equip/list.lua),
-- salon (closet/equip/salon.lua) and studio (closet/equip/studio.lua). It ticks and stops all three. Display only:
-- the look goes on the real EVE through M.closet (coop-closet.txt), never into SB's equipment, inventory or save.
--
-- o: {list, salon, studio (built by the wiring), model (closet/ui/model.lua's, no filter), rows=closet/equip/rows.lua,
--     closet=M.closet (choices, wear, off), presets=M.closet_presets (save, choices, fav, is_fav),
--     thumbs=M.closet_thumbs (run, snap, clear),
--     pause_page=fn -> the pause menu's tab or nil, pad_bits=fn -> X/L3/R3/Back bits (4 R3, 8 Back), dpad_held=fn -> coop_held's
--     answer (3 D-pad Right alone), pause_hold=fn(n) -> 'set'|'off'|nil (closet/native.lua's M.pause_hold), log, clock,
--     page_model=closet/equip/page_model.lua's, master=fn -> the pause menu (M.pause_tab.master) or nil,
--     words, guide_words, theme, pointer, sound (ui/kit/online_page.lua's inputs), online_page=nil (the kit's),
--     nav_presses=fn -> the Up and Down arrow presses since the last call (closet/native.lua's M.nav_presses) or nil,
--     nav_drop=fn (M.nav_presses_drop: every press counted so far forgotten, the left clicks too) or nil,
--     left_clicks=fn -> the left mouse button presses since the last call (closet/native.lua's M.left_clicks) or nil,
--     held_keys=fn -> closet/native.lua's M.held_keys bits (512 left mouse) or nil, nav_held=fn -> M.nav_held bits
--     (4 left, 8 right) or nil, pad_levels=fn -> M.pad_levels or nil (a closet page's slider drag and held repeat),
--     read_parts=fn(fit) (closet/head/parts.lua's read: a hair's parts before its options page) or nil,
--     buttons=closet/equip/buttons.lua's (our Exterior buttons) or nil, region_list=closet/equip/region_list.lua's or
--     nil, cam=closet/equip/camera.lua's or nil,
--     tell=fn(picker) (M.tell: a notice in the player's language) or nil, made=fn(fit) (Make preview's new square
--     icon of fit: imported again, our rows filled again) or nil, hints=closet/equip/hints.lua's or nil,
--     frame_guide=closet/equip/frame_guide.lua's (default: a new one), sb_equip=fn(kind) (SB equipped a comrade's
--     costume on its list: closet/comrade_world.lua seeks Lily again) or nil,
--     pad_device=fn -> true while SB reads a pad, or nil,
--     custom_rows=fn -> Rows.list rows of the Custom sort (the custom outfits) or nil, pause_top=fn(on) ->
--     'set'|'off'|nil (closet/native.lua's M.pause_top), top_presses=fn -> SB's kept sort presses since the last call
--     or nil, pause_sticks=fn(on) -> 'set'|'off'|nil (closet/native.lua's M.pause_sticks),
--     list_close=fn -> 'asked'|'off'|nil, why (closet/wiring.lua's coop_equip_list_close: SB's own list close) or nil,
--     room=fn -> true while the closet pass so far leaves room for the rested row's studio wear (none: always)}
-- EquipPage.new(o) -> {shown, showing, sorting, pad, key, click, tick, forget, stop, filter, sort, hold}
--
-- Rules, each list read at most every TICK s:
--   Hover: our row -> the studio shows the worn choices with that row. An SB row -> the worn choices without the
--     list's Rows.SLOTS[kind] (SB's piece under the kept head and colours); SB's worn row -> the worn look. The
--     grid (no list kind, no salon) -> the worn look. The Hair Salon: the same with salon.selected() and kind hair.
--   Select (pad A, Enter, Space, a click on the row under the cursor before and after it) on our row wears it.
--   An SB equip: worn_alias() changed between two reads of the same kind (or of the salon while it stays up). Only
--     that kind's closet choice comes off. A rebuild, a sort or an LB/RB list switch keeps the alias: nothing.
--   R3 (a press edge of pad_bits' 4) and G (SB's own Favorite keys; F is SB's sort key) mark a custom outfit as a
--     favourite. The D-pad Right press (coop_held going to 3) and the Right arrow are the Colour key: on a custom
--     outfit row its Colour and options page, on any hair tile in the Hair Salon (SB's own as its stock hair)
--     its options page (a right click on the tile is the mouse's way), on an SB suit row in SB's own sort the Global
--     colours alone (the studio keeps SB's preview). In Stock a base-game row (SB's own, a stock row) opens no page
--     (game check of 28aab25a: the hint showed on base-game rows in Stock). SB has no
--     pause menu there: the page goes into the salon's WB_HairSalon_Master_C when its root is a canvas (salon.master).
--     The pad's left and right (the left stick makes them too) are swallowed. The hint line shows 'Colour & options'
--     (the D-pad Right glyph on a pad, 'Right arrow' on the keyboard) beside the camera hint while a row of ours with
--     options (a custom outfit, a pack hair tile) or an SB suit row outside Stock is under the cursor and no closet
--     page shows; a left click on that
--     hint is the Colour key (the mouse path, Schizo's decision: no Colour and options row).
--   The closet's sorts (Schizo's decision: the Nano Suit sort is SB's own Triangle control): SB's SortIndex is read on
--     its Nano Suit list each tick; once it comes back to a value seen in this cycle (SB went round its own modes) the
--     Custom sort opens: the custom outfits (o.custom_rows) in the closet's own region list over SB's hidden list,
--     hold 1 (SB's list and indices untouched: no Confirm, click or shifted index reaches an SB item). The top hold
--     (o.pause_top) is on while a closet sort is: SB's sort presses (Triangle, SB's keyboard key) are kept from SB
--     and counted (o.top_presses): one goes to Stock (SB's rows and our unowned stock rows only:
--     filter 'stock'), the next back to SB's own sort, at the mode SB had. Without the top hold each SortIndex change
--     is the step, as is a SortIndex change under a closet sort (SB sorted past the hold: a click). No Sort row on
--     the Custom list or SB's list: a click on the 'Sort: <name>' hint steps (the mouse's way out of Custom and
--     Stock). Select, hover and back on the Custom list work as on a region page (back: SB's own sort again). A
--     SortIndex that does not read on an open Nano Suit list is said once.
--     Leaving the Nano Suit list ends the closet's sort. The hint line shows 'Sort: <name>' with SB's Triangle glyph.
--     The Custom list stands in for SB's ListView alone (closet/equip/region_list.lua INTO): SB's list frame with its
--     header, SB's tab strip and hint bar stay; SB's sort label (the one text of WB_Equip_Inven SB's own sort step
--     changed) shows 'Custom' or 'Stock', SB's text back after them. On the Custom list the camera works as on SB's
--     list; a custom outfit row's Colour key (D-pad Right, Right arrow, a click on its hint) opens its Colour and
--     options page, which hides SB's list frame, tab strip and hint bar as a first entry; its back opens the Custom
--     list again. R3, G and a click on SB's Favorite hint mark the custom outfit under the cursor a favourite there
--     (region_fav: its star marked in place, no new open).
--     Back on the Custom list alone (Esc, B, a right click; Schizo 1 Dec 2026: one press) asks SB's own list close
--     (o.list_close, SB's Cancel of its list state natively): SB's grid comes with the Nano Suit tile focused. Without
--     the native close (an older DLL, coop off) back shows SB's list as before.
--     The closet's sort comes back when its list opens again (Schizo 1 Dec 2026: 'remember what the sorting option
--     was'). SB keeps one sort for its list, not one a slot: WB_Equip_Inven's C++ part holds it at +0x3c0, written by
--     its sort step FUN_141dcda10; its refill FUN_141dc9810 keeps it when the slot's modes have it, else takes the
--     slot's first mode (0x141dca2f0-0x141dca307) [V Ghidra 1 Dec 2026]. The same here: one closet sort kept with its
--     list kind over SB's grid; a list of another kind drops it (that list has no Custom or Stock).
--     The Custom list closing (Stock, back) gives SB's list the focus again. Each sort step and each closed page entry
--     logs its cause once a Lua load ('closet sort step from ...', 'page entry <id> closed: <cause>').
--   The closet's pages (closet/equip/page_model.lua on one ui/kit/online_page.lua page in the master, rows in SB's list
--     box at EquipPage.AT): the Colour key (its hint's click the mouse path), Reset and Clear preview pictures (Yes/No
--     first), the Presets page's preset and name pages. A stack: each page opened on it; back (pad B,
--     Esc, a right click) pops one (the press that closes the last page keeps the hold at 1 for DROP s: SB's Cancel of
--     that press never leaves its list); the first entry hid SB's WB_Equip_Inven, WB_Equip_MainTab and its shown hint
--     bar (WB_Common_Indicator_C, the list's hints) and kept the list's index, its pop puts back what it hid and the
--     index (SetSelectedIndex). While a page shows: hold(1), no hover, SB-equip, favourite or Colour key rule, the
--     pad's and keys' words go to the page. A left click presses the page's row under the mouse; a click that finds
--     no row there runs nothing (a stray click never Loads, Deletes or Overwrites). The left clicks come from
--     left_clicks while it counts (one press a click: UE4SS's left mouse bind ran no click on a page in a game check),
--     the bind's then dropped, also for CLICK_SAME s after a counted click (a late bind runs no row of what is under
--     the page); the clicks made before the page opened are dropped. The keys' up and down come from nav_presses
--     while it counts (one row a press: UE4SS's binds miss a press shorter than their poll), the binds' then dropped;
--     the presses made before the first page opened are dropped. Its close fills our rows again, the selection back on
--     the row that opened it; the Colour and options page changes no row, so its close keeps SB's list as it was. The
--     hover rules then show the look again. An online page that turned itself off closes the stack the same way (one
--     line). Each page shows Back (B, Esc), Select (A, Enter) but on the Shape page, and Change value (D-pad Left
--     and Right, the arrows) on the Colour and options and Shape pages; a click on each does its word (
--     presets_hints, page_hint). A Colour and options page with a piece (a pack or stock fit: a region page's piece,
--     a Custom list row, a salon tile with SB's own as its stock hair fit, an earring, a Nano Suit or comrade outfit)
--     also shows Apply (pad Y, F, a click on its hint; pace.apply): the page closes as Back does, then the piece is
--     worn with the options shown, as Select wears it, its worn mark set. Back alone wears nothing (the look from
--     before the page). A Global colours page alone has none: its colours are live. forget and stop close it; stop
--     also takes its canvas (the master root's child its build added) out of the master.
--   Our Exterior buttons (closet/equip/buttons.lua, ticked with the list): while one has the focus the hold is 3 (pick:
--     SB's Confirm would open its Nano Suit list; its Cancel leaves the grid as from SB's own buttons). Select on it
--     (pad A, Enter, Space) or a left click on the button under the mouse (at the click or at the last frame's read:
--     the click may run after Slate moved the hover or the focus), or on the one the click focused (its focus changed
--     since the last frame's read: by this click; or at a frame up to CLICK_FOCUS s after a click that found none,
--     each such click logged with buttons.info()), or the one last hovered with the pointer not moved Cam.DRAG since
--     (Slate may drop a hover with no move), opens its region's page: the first entry of the stack
--     (SB's hint bar hidden, SB's grid drawn HitTestInvisible; SB's list frame shown with its ListView hidden),
--     closet/equip/region_list.lua's ListView in SB's ListView's place (INTO) with page_model.region_rows, SB's
--     header the page's name and its sort label blank (region_list TITLE). SB refills the list frame our page shows: its ListView
--     showing again under a region page is Hidden again. A page opened over a region page hides SB's list frame as
--     a first entry.
--     Back (B, Esc) on our button is SB's. On SB's grid the left clicks come from left_clicks while it counts (the
--     bind's then dropped; a count made before a pass that read none dropped). A click on SB's own tile gives the
--     list it opens the keys' focus (focus_sb), once more a frame later.
--   On a region page: the row under the cursor shows on the studio (a piece: model.choose into the worn choices; a
--     header: the worn look); select on a piece or None (pad A, Enter, Space, a left click) wears it (model.choose
--     then closet.wear); on a header nothing; the pad's and arrows' moves are the list's own (UMG). Back (B, Esc, a
--     right click) closes it, SB's list and grid come back and the focus goes back to our button. On Body the Colour
--     key (D-pad Right, Right arrow) and the Shape row open the Shape page (page_model.open_shape) over it: its entry
--     hides only the region list; its back opens the region list again, SB's list still hidden.
--   The Presets page (our Presets button, page_model.region_rows('presets')), the only home of presets: the row under
--     the cursor shows on the studio (a preset: what wearing it puts on, presets.choices; Save current look: the worn
--     look); select (pad A, Enter, Space, a left click) on Save current look saves EVE's whole look as a preset, then
--     its name page opens over the list; on a preset row its preset page (Load, Overwrite with current look, Rename,
--     Delete) opens over the list. Back (B, Esc, a right click) on those pages opens the list again, the row that
--     opened them selected (land); a Yes/No question opens on No; Load and Delete's Yes close every page (the
--     focus back on the Presets button). The Colour
--     key does nothing there. Its list and pages show Select (A, Enter) and Back (B, Esc) hints, the name page also
--     Change letter (D-pad Left and Right, the arrows); a click on each does its word (presets_hints, page_hint).
--     A click on our button that SB's own button took too (not seen in the probe, kept safe): SB's list showing at the
--     click opens no region page.
--   The studio camera (closet/equip/camera.lua) works on SB's Equipment page with no closet page and no Hair Salon up:
--     SB's Exterior grid and its lists (SB's studio damps zoom and yaw only on a list [research]; pan and lights work
--     on both), and on a region page alone (Schizo 1 Dec 2026): there the mouse off our list moves it as on the top
--     screen (a right press over EVE turns, not back), the right stick turns and LT and RT zoom (cam.tick's view, SB's
--     right stick paused), its hints show, and the Head page zooms in on her head at its open (cam.frame), the zoom
--     from before back at its close. There it ticks each frame and takes the camera words of the keys (cam_*,
--     light_*). Elsewhere those words and L3 do nothing and log once ('camera: not on a closet page' on a page over a
--     region page, once a page open). On a region page a pack piece (a slot and a fit) opens its Colour and options
--     page by D-pad Right, the Right arrow and a click on its hint, as on SB's list. A region page of pieces sorts
--     Default or Favorites (F, Triangle, a click on its 'Sort:' hint; its name in SB's sort label); G, R3 or a click
--     on its hint marks the piece under the cursor a favourite (presets.fav, the Nano Suit list's), SB's favourite
--     mark on its row. Camera mode (L3 in the camera, C, cam_mode) asks hold 1 (every SB action: R3 is SB's favourite, Triangle
--     its sort, Square its stats [V Ghidra FUN_141db0f80]); leaving it (L3, C, B, Esc, a page or the salon) asks hold
--     0, 1 under a closet page. A press that leaves it (L3, C, B, Esc, a click on Leave) leaves the mode only: the
--     hold stays 1 for DROP s, so SB's Cancel of that B or Esc never closes SB's page (sync). SB's hint bar is Hidden
--     while it is on (its actions held).
--     In camera mode (Camera/Lighting) R3 resets the camera in place of the favourite, the
--     D-pad Right press (coop_held 3) steps the light preset in place of the Colour key, the Right and Left arrows move
--     the light around her (light_right, light_left); the right stick turns and zooms, LT held + the right stick pans
--     (closet/equip/camera.lua), so SB's own right stick turn and zoom is paused natively (o.pause_sticks, on a change;
--     off at the first tick, on leaving and on forget). Its keys show in a hint line of SB's key hints above SB's hint
--     bar (closet/equip/hints.lua, o.hints): the pad's glyphs while SB reads a pad (o.pad_device), else the keyboard's
--     key names; out of camera mode only its L3 or C.
--   Make preview (Schizo 1 Dec 2026, closet/thumbs.lua's make): P, the pad's View held (the pad word menu) or a click
--     on its hint on a row of ours (a custom or pack row of SB's lists, our salon tile, a region piece, a Custom list
--     row; no closet page, not the camera mode) opens the framing mode: its square guide (closet/equip/frame_guide.lua)
--     centred on her (guide_box: her head on the Head page and in the salon, her body elsewhere), hold 1, the camera free (the mouse as on the top screen, the keys' camera words, the pad's
--     view: right stick turns, LT and RT zoom), the look kept. Enter, Space, A or a click on Take picture captures the
--     guide's square into the fit's square icon (thumbs.make with cam.shot()); once thumbs answers (a few ticks
--     later) made(fit) and the region page's icons read again; told saved or failed (logged). Esc, B or a click on Cancel leaves with no picture. On an SB row: nothing,
--     false. Make preview pictures (pad A, Enter, Space, a click) starts the bulk run while paused:
--     thumbs.run(false, nil, true), its answer logged; when a run it started ends, list.refresh() once.
--   The pause menu off tab 1 with no Hair Salon up: forget (the studio drops its look, no engine call).
--   The native hold (native/src/closet/equip_hold.h) keeps SB's Equipment and Hair Salon actions from SB: the level
--     hold(n) asked (1 all: a closet page or the camera mode, where Lua takes Back), else 3 (pick: Confirm and the
--     triggers, SB's Back still works) while our row is selected in SB's list (list.selected()) or our tile in the Hair
--     Salon (salon.shown() and salon.selected()), else 0. Read every frame (a Confirm right after a move is held), sent
--     only on a change. 0 on forget, stop, the menu closing, a tab change, the salon going down and an error in the
--     page's reads (one log line; 0 and the top hold off on every frame until a list read runs clean). The first
--     tick sends 0, so a Lua reload leaves no hold.
local Fits=require('closet.fits')
local List=require('closet.equip.list')
local Detail=require('closet.equip.detail')
local Layout=require('closet.equip.layout')
local RegionList=require('closet.equip.region_list')
local Comrades=require('closet.equip.comrades')
local SbTile=require('closet.equip.sb_tile')
local Debug=require('closet.debug')
local Hints=require('closet.equip.hints')
local U=require('core.unreal')
local NONE={} -- A stand-in for o.buttons, o.region_list or o.cam when the wiring gives none.
for _,k in ipairs({'tick','forget','stop','close','focus','word','toggle','reset','shot','show','frame'}) do
    NONE[k]=function() end
end
NONE.mode=function() return false end
-- The camera's words from the keys (main/keys.lua).
local CAM_WORDS={cam_left=true,cam_right=true,cam_up=true,cam_down=true,cam_in=true,cam_out=true,cam_reset=true,
    cam_mode=true,light_next=true,light_up=true,light_down=true,light_raise=true,light_lower=true}
local EquipPage={TICK=0.1} -- s between two reads of SB's list and salon.
-- s the cursor rests on one row or tile before its look goes on the studio (ruling, game check of 03602efe: the hover
-- wear cost 50-147 ms and ran on every row passed while scrolling). Keys, pad and mouse alike; select wears at once.
EquipPage.HOVER_WEAR=0.12
-- The closet's pages in SB's list box, in the online page's 3840 by 2160 units. SB's list box has no readable geometry
-- while paused [P11: GetCachedGeometry 0], so these are fixed numbers left of the studio EVE (the Exterior buttons sit
-- near x 166-314 [P4 log mouse]): SB's Settings rows (1640 wide, drawn 60 right) from y 300 down to y 1900.
-- shortcut: placed by eye from the probe's mouse points, tune them at the game check.
EquipPage.AT={rows={x=100,y=300,w=1640,h=130,head=100,band=40,bottom=1900,shift=60}}
EquipPage.TOP_SETTLE=2.0 -- s after the top hold turns on in which its counted presses are dropped (game log 06:11: SB sends one more press 1.5 s after its sort step).
EquipPage.CLICK_SAME=0.5 -- s after a left click counted on a page in which the bind's left click is dropped.
EquipPage.CLICK_FOCUS=0.5 -- s after a left click that found none of our buttons in which a focus it gives opens it.
-- S after SB's window came to the front (left_clicks read again after a read not in front) in which a click on a
-- row of ours acts on nothing: it is the click that brought the window to the front.
EquipPage.FRONT=0.3
EquipPage.ROOM_WAIT=10 -- List reads in a row a rested row's studio wear waits for a pass with room.
-- Times one region page puts our list in again after SB showed its own list under it (S5): SB's open of its list for
-- the same click comes once; a cap keeps a list SB shows each frame from making ours again each frame.
EquipPage.REMOUNT=3
-- s after a click that found no hint hovered in which a hint's hover that starts acts once (game check of 635127f9:
-- SB's hint took its hover a frame after the click). shortcut: a mouse moved onto a hint this soon after a stray click
-- also acts; narrow it if the game check shows such clicks.
EquipPage.CLICK_HINT=0.3
EquipPage.DROP=0.25 -- s after a D-pad Right open in which the same press's pad word right is dropped.
EquipPage.SAVED=2 -- s the Save preset hint reads '<preset> saved' after a save.
-- Region tiles whose page is not built yet (Schizo 2026-11-30): Torso, Arms, Hips, Legs and Body
-- show a coming soon message instead of a list of pieces.
EquipPage.COMING={torso=true,arms=true,hips=true,legs=true,body=true}
-- s before a look the studio did not show is asked again (a failed wear was tried again at each pass).
EquipPage.RETRY=1
-- Frames a first show of the page is spread over (869 ms in one frame in): frame 1 SB's list, the
-- salon and our buttons' first build step, frame 3 on the hints, from frame WARM on the studio and the hover's look.
EquipPage.WARM=3
-- Measured in game (equip/frame 16 KB of garbage a pass idle on SB's grid, about 50 UE4SS reads a frame): our tiles'
-- focus and hover and SB's list shown are read on a frame of the list read (TICK), and on each frame while input may
-- move them: SENSE s after a pad word, a key, a click or a held key, D-pad or pad bit, after a page opened or closed,
-- and while a click waits for its focus or hover. Between, the frame keeps their last read.
EquipPage.SENSE=0.3
-- Game check of 9c3b2088: s after the page stack closes onto our tile in which SB's list close (our InvenClose)
-- may still write its last tile into the detail panel or take the keys' focus: every frame reads, the tile's texts
-- are written again each TICK, the focus goes back to our tile while no input came since the close.
EquipPage.SETTLE=1
-- Measured in game (f_input 2.1 KB a pass on a closet page): s between two ticks of the online page while the
-- pointer stays still (each tick there draws the page again: about 10 KB). A pointer move ticks it at once; the page's
-- own presses draw at once.
EquipPage.STILL=1
-- s between two full-name checks of SB's kept sort label.: 1 s, was 0.25 (each check a
-- new string).
EquipPage.LABEL_NAMED=1
-- Measured in game (f_focus 3.4 KB a pass idle): s between two reads of our tiles' focus and hover that only a
-- list read makes (input, a page change, a click, a settle or a pointer move read them at once).
EquipPage.IDLE=1
local HIDDEN=2 -- ESlateVisibility.
local FAV_PART='_favoritesoff' -- Casing: SB's bar type's Favorite part, compared without case (pace.part).
local EMPTY={} -- Never written: an empty list to walk with no table made.
-- ESlateVisibility::SelfHitTestInvisible (its name at 0x1461f3e00 in the exe; value as closet/equip/region_list.lua SHOWN):
-- SB's list frame shown under a region page, its children (our ListView) still take the mouse.
local SHOWN=4
-- ESlateVisibility::HitTestInvisible [V Ghidra: enum table 0x1461f6f20 pairs the name at 0x1461f3e28 with 3]: SB's
-- Equipment grid drawn under a region page, the mouse passing it (no click reaches SB's grid buttons there).
local DRAWN=3
local INDICATOR='WB_Common_Indicator_C' -- SB's hint bar.
local MENU='WB_GameMenu_Master_C' -- SB's pause menu class.
local SET='WB_Equip_Set_C' -- The Equipment page's class in the pause menu.
local TEXT='/Script/UMG.TextBlock' -- UMG's text widget class (SB's sort label is one; its name is not read).
local WALK_CAP=500 -- Widgets read at most by one walk of WB_Equip_Inven's tree.

function EquipPage.new(o)
    local list,salon,studio,model=o.list,o.salon,o.studio,o.model
    local buttons,region,cam=o.buttons or NONE,o.region_list or NONE,o.cam or NONE
    local hints=o.hints or NONE
    local Rows=o.rows or require('closet.equip.rows')
    local log=o.log or function() end
    local lap=o.lap or function() end -- closet/timer.lua's lap: the time since the last lap goes to that part.
    local clock=o.clock or function() return os.clock() end
    local sort=nil -- The closet's own sort on the Nano Suit list or Lily's Clothes: nil (SB's), 'custom' or 'stock'.
    local sort_last,sort_seen=nil,{} -- SB's SortIndex at the last read; the ones seen since SB's cycle started.
    local sort_kind=nil -- The list kind the closet sort was started on (a kind change drops it).
    local kept=nil -- {kind, sort, away}: the closet sort its list closed with; away once SB's grid showed after it.
    local top_on=nil -- The top hold as last handed to pause_top (nil: none yet; the first tick sends false).
    local top_ok=false -- The top hold is set: SB's sort presses reach only Lua (else read from SortIndex).
    local top_at=-math.huge -- clock() when the top hold turned on: presses read in the TOP_SETTLE s after are dropped.
    local said_top=false -- The top hold's refusal logged.
    local said_sort=false -- SortIndex not read on an open Nano Suit list logged.
    local scanned={} -- [kind]: one preview-mesh walk on a comrade's Clothes list (notes 22 and 23).
    local up=false -- The page (or the salon) shows: set by tick.
    local at=-math.huge -- No list read before this clock.
    local cur=nil -- {row, kind} under the cursor at the last read (row nil: SB's).
    local base_kind,base_alias=nil,nil -- The list's kind and worn alias at the last read.
    local salon_base,salon_alias=false,nil -- The salon's worn alias read while it stays up.
    local r3,dpad=nil,nil -- The last R3 bit and coop_held answer (nil: no read yet).
    local view_bit=nil -- The last Back (View) bit of pad_bits (nil: no read yet).
    local saved=nil -- {n, at}: the preset Save preset made last and when.
    local shown_sig=nil -- The look the studio was asked to show.
    local reselect=nil -- The id of our row to select again after the refill a refresh asked for.
    local asked=0 -- The hold level hold(n) asked.
    local sent=nil -- The hold level last handed to pause_hold (nil: none yet).
    local said_off=false -- The native hold's 'off' logged.
    local said_buttons=false -- Our buttons' tick raised (its line logged).
    local said_custom=false -- The Custom sort's open logged.
    local said_reshow={} -- [region id]: SB's list shown again under that page logged.
    local said_menu=false -- The pause menu the Custom sort found at its open logged.
    local pinned=nil -- {m, full}: the pause menu the Custom sort found drawn at its open, used until a page ends.
    local failed=false -- A list read raised and none ran clean since (its line logged; every hold given back).
    local self={}
    local Page=o.online_page or require('ui.kit.online_page')
    local pm=o.page_model
    local kit=nil -- The online page the closet's pages show on, made at the first open.
    -- The pages shown, last on top: {how=fn (opens it in pm), hid={{w, full, vis}}, index, from, same=true (an outfit's
    -- Colour and options page or a region page: no row of ours changes), region=id (a region page: no online page),
    -- over=true (an online page over a region page: it hid the region list)}.
    local stack={}
    local todo=nil -- What a page's answer asked ({key, arg}), run after the press.
    local canvas=nil -- {w, full}: the online page's canvas, the master root's child its build added.
    local dropped_at=-math.huge -- Until this clock the pad word right is dropped (a D-pad Right open).
    local bulk=false -- A bulk run Make preview pictures started may still run.
    local counted=false -- nav_presses counted the arrow presses at its last read: the binds' up and down dropped.
    local clicks_counted=false -- left_clicks counted at its last read: the bind's left click on a page dropped.
    local clicks_at=-math.huge -- The clock of the last counted left click.
    local bars={} -- SB's hint bars {w, full} found by the last FindAllOf walk (walked again when one died).
    local bars_in=nil -- The pause menu's full name at that walk (another menu: walked again).
    local release_at=-math.huge -- Until this clock the hold stays 1: the press that closed the last page.
    local cam_on=false -- The camera mode as last handed to the hold.
    local framing=nil -- Make preview's framing mode: {fit, box} while its guide shows (frame_start), else nil.
    local guide=o.frame_guide or require('closet.equip.frame_guide').new({log=log})
    local sticks_on=nil -- The stick hold as last handed to pause_sticks (nil: none yet; the first tick sends false).
    local l3=nil -- The last L3 bit (the camera reads its own; this one only logs a refused press).
    local cam_said=nil -- The camera's refusal last logged (nil again once the camera works).
    local cam_at=nil -- The clock of the camera's last tick (nil: none since it last worked).
    local focus={id=nil} -- Our Exterior button with the focus at the last frame's read.
    local hov=nil -- Our Exterior button under the mouse at the last frame's read.
    local clicked=nil -- When a left click found none of our buttons: a focus it gives at a later frame opens it.
    local click_at=nil -- {at, x, y}: a click that read nothing hovered on the grid: our tile hovered soon opens (S5).
    local hint_wait=nil -- {button, at}: a click that found no hint hovered (EquipPage.CLICK_HINT).
    -- S5 (game check of 70ba5632): UE4SS's left mouse bind ran no line for two of four clicks on the Presets tile, so
    -- on SB's grid the native count (left_clicks) presses too. clicks_read: the last pass read it (grid or page), so
    -- the count holds no backlog from another tab or a region page.
    local clicks_read=false
    local sb_click=nil -- {at, n}: a left click on SB's own grid tile: SB's list it opens takes the keys' focus.
    local said_why={} -- The causes of a closed page entry or a sort step logged (one line a cause a Lua load).
    -- SB's sort label: no name of it is read, so it is the one TextBlock of WB_Equip_Inven whose text SB's own sort
    -- step changed (texts_at: the texts at the last SortIndex read), or of several the one back at its text for that
    -- SortIndex (texts_by), or all of several that changed from one same text to one same text (game log after
    -- 5f09eac1: SB's Text_Sort and Text_Sort_ar both went 'Default' to 'By Name'). Under a closet sort each shows the
    -- closet sort's name (SB's text kept to give back).
    local label=nil -- {{w, full, sb (SB's FText while ours shows), ours}, ...}: the label set.
    local texts_at=nil -- {[full]={w, text}}: WB_Equip_Inven's TextBlocks at the last SortIndex read.
    local said_label=false -- A sort step that changed no single text logged.
    local texts_by={} -- {[full]={[SortIndex]=text}}: each TextBlock's first text at each SortIndex in this cycle.

    local function worn() return o.closet.choices() or {} end
    -- One line a cause a Lua load: why a page entry closed or the closet's sort stepped (the game check of f57735d6
    -- showed the Custom list gone with no line that said why).
    local function why(key,line)
        if said_why[key] then return end
        said_why[key]=true
        log('equip: '..line)
    end
    local function entry_id(e) return e and (e.region or 'page') or 'none' end
    local function popped(e,cause)
        why('pop '..cause..' '..entry_id(e),('page entry %s closed: %s'):format(entry_id(e),cause))
        -- SB's list hidden again under this region page: the count once at its close, not a line a frame.
        if e and e.rehid then
            log(("equip: SB's list hidden again %d times under the %s page"):format(e.rehid,tostring(e.region)))
            e.rehid=nil
        end
    end
    -- The slots a choice holds for these rules: its own list, else its fit's Slot (a suit with none: FullOutfit).
    local function slots(c)
        if c.slots then return c.slots end
        local f=Fits.get(c.fit)
        return {f and f.Slot or 'FullOutfit'}
    end
    -- choices without kind's slots, and whether one came off.
    local function without(choices,kind)
        local drop={}
        for _,s in ipairs(Rows.SLOTS[kind] or {}) do drop[s]=true end
        local out,hit={},false
        for _,c in ipairs(choices) do
            local t=false
            for _,s in ipairs(slots(c)) do t=t or drop[s]==true end
            if t then hit=true else out[#out+1]=c end
        end
        return out,hit
    end
    -- choices with row's fit: a suit worn whole (the head choices stay), a head piece in its own slot.
    local function with(choices,row,kind)
        if kind=='suit' or Comrades.is(kind) then return model.whole(row.fit,choices) end
        local f=Fits.get(row.fit)
        if not f then return choices end
        return model.choose(choices,f.Slot,row.fit)
    end
    local function sig(c)
        local parts={}
        for _,x in ipairs(c) do parts[#parts+1]=tostring(x.fit)..':'..table.concat(x.slots or {},',') end
        return table.concat(parts,' ')
    end
    -- Measured in game (one local: the page's function is at Lua's 200 locals): n page ticks since the page went up
    -- (EquipPage.WARM), refused[look sig] = when a look the studio refused is asked again.
    local pace={n=0,refused={},hints={},fmts={}}
    -- Input seen (EquipPage.SENSE): at, the clock of the last; bits, h, the pad bits and D-pad held at the
    -- last frame; depth, top, the stack at the last read; f, tile, our focused button and the tile panel's id then.
    -- listed: sb_list_shown's read kept for the frame part (on) while the stack stays (depth, top).
    pace.sense={at=-math.huge,bits=0,h=0,depth=0,top=nil,f=nil,tile=false,
        listed={on=false,v=false,depth=0,top=nil}}
    -- Measured in game (f_input 2.1 KB a pass on a closet page): the pointer read once a pass (kx, ky; inpass,
    -- read); tx, ty, the pointer at the kit's last tick; kdue, the kit's next tick with the pointer still.
    pace.kdue=-math.huge
    function pace.pointer()
        if not o.pointer then return nil end
        if not pace.inpass then return o.pointer() end
        if not pace.read then pace.read=true; pace.kx,pace.ky=o.pointer() end
        return pace.kx,pace.ky
    end
    -- Measured in game (with SB's window behind another one a click on the VIP Guard row of the Custom list wore Mai,
    -- the selected row; 'the game is in front' came after the click): left_clicks reads nil while no window of SB's is
    -- in front [R native/src/closet/wheel_game.inc click_read]. Each read c goes through pace.front: away, the last
    -- read was nil; front_at, the clock of a read in front after one not in front. A click on a row of ours
    -- EquipPage.FRONT s after front_at, or while away once a read was in front, brought SB's window to the front:
    -- pace.came_front. A count that never reads in front (an older DLL, no subclass) drops nothing.
    function pace.front(c)
        if c~=nil then
            if pace.away then pace.front_at=clock() end
            pace.away,pace.seen_front=false,true
        else pace.away=true end
    end
    function pace.came_front()
        return pace.away==true and pace.seen_front==true or clock()-(pace.front_at or -math.huge)<EquipPage.FRONT
    end
    -- Measured in game (region 6.0 KB a pass idle): a region page's tick is still when no input came for
    -- EquipPage.SENSE s (pad, keys, held keys, clicks, the mouse wheel: sense.at), the stack is the one the frame part
    -- last read and the pointer did not move since the last region tick (closet/equip/region_list.lua keeps its last
    -- read then).
    function pace.still(t)
        local s=pace.sense
        local read,px,py=pcall(pace.pointer) -- A pointer read that raises is no still read; the pass goes on.
        local moved=not read or px~=s.rx or py~=s.ry
        s.rx,s.ry=px,py
        return not moved and t-s.at>=EquipPage.SENSE and s.depth==#stack and s.top==stack[#stack]
    end
    -- Measured in game (about 3.8 KB of garbage a closet pass idle on the grid): a hint table kept per slot while its
    -- fields stay; a new one a frame was garbage (closet/equip/hints.lua compares the fields, not the tables).
    -- Base too (Make preview's message in its hint's place).
    function pace.hint(slot,a,b,id,key,text,short,base)
        local k=pace.hints[slot]
        if k and k[1]==a and k[2]==b and k.id==id and k.key==key and k.text==text and k.short==short and k.base==base then
            return k
        end
        k={a,b,id=id,key=key,text=text,short=short,base=base}
        pace.hints[slot]=k
        return k
    end
    -- Measured in game (f_line 0.5 KB a pass while a closet sort is on): f:format(x) kept per slot, made again
    -- only when f or x changes.
    function pace.fmt(slot,f,x)
        local k=pace.fmts[slot]
        if k and k.f==f and k.x==x then return k.s end
        k={f=f,x=x,s=f:format(x)}
        pace.fmts[slot]=k
        return k.s
    end
    function pace.ok(k) return pace.n>=math.min(k,EquipPage.WARM) end
    -- True once the cursor rested EquipPage.HOVER_WEAR s on the same row (kind, our row's id, the engine index) at
    -- clock t; until then the next list read is pulled to the rest's end. No string is built: fields compared.
    function pace.rest(kind,id,i,t)
        local p=pace.pend
        if not p then p={}; pace.pend=p end
        if p.kind~=kind or p.id~=id or p.i~=i or not p.at then p.kind,p.id,p.i,p.at,pace.warm=kind,id,i,t,nil end
        if t-p.at>=EquipPage.HOVER_WEAR then return true end
        if p.at+EquipPage.HOVER_WEAR<at then at=p.at+EquipPage.HOVER_WEAR end
        return false
    end
    -- The rested row's pack assets go into memory first (studio.warm, one load a
    -- frame between the reads), then it wears: the wear's frame loads nothing. A selected row (rested) wears at once.
    -- True: wear now.
    function pace.ready(row)
        local fit=row and row.fit
        if not (fit and studio.warmed) or pace.pend.at==-math.huge or studio.warmed(fit) then pace.warm=nil; return true end
        pace.warm=fit
        return false
    end
    -- Measured in game ('hover 13.0' on top of a list open's reads, 66 ms; region 11 and studio 5 as the Custom
    -- list's rows went by): the rested row's studio wear is one step that cannot be split. It waits for a pass with
    -- room (o.room: the closet pass so far under closet/wiring.lua's ROOM), the next read pulled to the next frame,
    -- EquipPage.ROOM_WAIT reads in a row at most. True: wear now. One line a Lua load.
    function pace.room()
        local w=pace.room_waits or 0
        if not o.room or o.room() or w>=EquipPage.ROOM_WAIT then pace.room_waits=0; return true end
        pace.room_waits,at=w+1,clock()
        if not pace.room_said then
            pace.room_said=true
            log("equip: the rested row's studio wear waits for a pass with room")
        end
        return false
    end
    -- Measured in game (hover 0.1 KB a pass idle on the top screen and the Drone list, region 0.2 on the Custom
    -- list): each list read past the rest showed the look again (the closet's choices copied, the look's sig made). A
    -- rested read whose kind, row, index, the closet's choices (o.closet.choices_key) and shown look are the same as
    -- at its last show, which showed it, shows nothing: same_look is true. A preset row is shown each time (a save may
    -- change it under the same row). looked() keeps what the show answered.
    -- Review (Minor f): a new studio actor (closet/equip/studio.lua's make() at its replacement) drops each
    -- comrade's preview (c.hover). The studio's actor (studio.actor(), kept by studio.lua while it lives, a new object
    -- once replaced) is part of the key: the read after a replacement runs hover() again, so studio.comrade(kind, fit)
    -- puts the comrade's preview back on the same row. One line the first time.
    function pace.same_look(kind,row,i)
        local key=o.closet.choices_key and o.closet.choices_key()
        local a=studio.actor and studio.actor() or nil
        local h=pace.hv
        if key~=nil and h and h.ok and h.key==key and h.kind==kind and h.row==row and h.i==i and h.sig==shown_sig
            and rawequal(h.a,a) and not (row and row.preset) then
            if not pace.look_said then
                pace.look_said=true
                log('equip: a rested read with the same row and choices shows nothing again')
            end
            return true
        end
        if h and h.ok and h.key==key and h.kind==kind and h.row==row and not rawequal(h.a,a) and not pace.actor_said then
            pace.actor_said=true
            log('equip: a new studio actor shows the rested row again (its comrade preview back)')
        end
        pace.hv={key=key,kind=kind,row=row,i=i,a=a}
        return false
    end
    function pace.looked()
        local h=pace.hv
        if h then h.ok,h.sig=pace.show_ok,shown_sig end
    end
    -- The row just selected counts as rested: its look goes on the studio at the next read.
    function pace.rested(kind,id,i)
        local p=pace.pend
        if not p then p={}; pace.pend=p end
        p.kind,p.id,p.i,p.at=kind,id,i,-math.huge
    end
    local function show(c)
        local s=sig(c)
        pace.show_ok=false -- Whether this look is the one shown (pace.same_look).
        if s==shown_sig then pace.show_ok=true; return end
        if pace.refused[s] and clock()<pace.refused[s] then return end
        -- Nothing worn: SB's own look (the studio's dress refuses an empty list).
        local ok,why
        if #c==0 then ok,why=studio.show(nil) else ok,why=studio.show(c) end
        if ok then shown_sig,pace.refused,pace.show_ok=s,{},true; return end
        if not pace.refused[s] then log('equip: the studio did not show the look ('..tostring(why)..'): asked again'
            ..' every '..EquipPage.RETRY..' s') end
        pace.refused[s]=clock()+EquipPage.RETRY
    end
    -- Our rows of the kind's list marked worn by the closet's choices now.
    local function mark_worn(target,kind)
        local by={}
        -- A comrade's own choice (studio.comrade_wear), not EVE's.
        if Comrades.is(kind) then by.FullOutfit=studio.comrade_worn(kind)
        else for _,c in ipairs(worn()) do for _,s in ipairs(slots(c)) do by[s]=c.fit end end end
        local moved=target.mark('Equiped',function(r)
            if not r.fit then return false end
            for _,s in ipairs(Rows.SLOTS[kind] or {}) do if by[s]==r.fit then return true end end
            return false
        end)
        -- Salon.mark took SB's badge off for a closet hair: SB's Apply of that hair later is still read as SB's.
        if target==salon and salon_base then salon_alias=salon.worn_alias() end
        -- The same on a comrade's list (list.mark moved SB's badge).
        if target==list and moved and base_kind==kind then base_alias=list.worn_alias() end
    end
    -- kind's closet choice off (an SB equip), when one is set.
    local function drop(kind,target)
        if Comrades.is(kind) then -- SB's own equip on a comrade: its closet choice off, never EVE's suit.
            if studio.comrade_worn(kind) then studio.comrade_wear(kind,nil) end
            if o.sb_equip then o.sb_equip(kind) end -- The world comrade is sought again (closet/comrade_world.lua).
            return mark_worn(target,kind)
        end
        local c,hit=without(worn(),kind)
        if not hit then return end
        if #c==0 then o.closet.off() else o.closet.wear(c) end
        mark_worn(target,kind)
    end

    -- The row under the cursor now: {row, kind, target} (in the salon tile: SB's tile object under it). still: the
    -- tick's still read (pace.still), when the list may keep its last hover; a press reads the list now.
    -- Measured in game (the top screen's reads): off a list the read is one kept empty table (no caller writes
    -- into a read). A field of pace: the page's function is at Lua's 200 locals.
    pace.no_kind={}
    local function read(kind,still)
        if salon.shown() then
            local row,tile,i=salon.hovered()
            return {row=row,tile=tile,kind='hair',target=salon,i=i}
        end
        if not kind then return pace.no_kind end
        local row,i,sel=list.hovered(still)
        local _,worn_at=list.worn_alias()
        return {row=row,kind=kind,target=list,sb_worn=row==nil and i==worn_at,i=i,sel=sel}
    end
    local function hover(now)
        cur=now
        local w=worn()
        -- A comrade's Clothes list: our row previews on the studio's comrade (studio.comrade), SB's row shows SB's own
        -- (false), off its list its closet choice (nil). EVE keeps her worn look: a comrade's outfit is never dressed on
        -- EVE or on another comrade.
        for _,k in ipairs(Comrades.KINDS) do
            if k~=now.kind then studio.comrade(k,nil) end
        end
        if Comrades.is(now.kind) then
            studio.comrade(now.kind,now.row and now.row.fit or false)
            return show(w)
        end
        if not now.kind then return show(w) end
        local row=now.row
        if row then return show(row.fit and with(w,row,now.kind) or w) end
        -- An SB row, including the one marked Equiped: preview SB's piece, not the closet overlay of this kind.
        -- Game check of aae42b6a: Keyhole Suit showed Equiped while the closet body (LKE_SF6MaiBiker) stayed on.
        show((without(w,now.kind)))
    end
    -- An SB equip: after the baseline (nil allowed: nothing worn) a nil read is a rebuild in progress and is
    -- ignored; any other alias than the baseline is SB's equip.
    local function equip_rules(kind)
        if kind then
            local alias=list.worn_alias()
            if kind~=base_kind then base_kind,base_alias=kind,alias
            -- Review of 8e457337: a refill of a comrade's list brings SB's badge back before aim takes it off again
            -- (list.settling): not SB's equip, as the salon's filling below. The baseline follows it (aim's take-off
            -- after the fill sets it again).
            elseif list.settling and list.settling() then
                if alias~=nil and alias~=base_alias then
                    log(("equip: %s list refill: SB's %s badge is not an SB equip, the closet outfit kept"):format(kind,
                        alias))
                    base_alias=alias
                end
            elseif alias~=nil and alias~=base_alias then
                drop(kind,list)
                base_alias=alias
            end
        else base_kind,base_alias=nil,nil end
        -- A running fill: aim has not taken a rebuild's old SB badge off yet, so wait for it.
        if salon.shown() and salon.filling and salon.filling() then return end
        if salon.shown() then
            local alias=salon.worn_alias()
            if not salon_base then salon_base,salon_alias=true,alias
            elseif alias~=nil and alias~=salon_alias then
                drop('hair',salon)
                salon_alias=alias
            end
        else salon_base,salon_alias=false,nil end
    end

    local function full(x) return U.text(x:GetFullName()) end
    -- The pause menu the pages work in: the one the Custom sort found drawn while it lives, else o.master's.
    -- Measured in game (f_sb 2.4 KB a pass idle on the Earrings Custom page, three full names of the pinned menu a
    -- frame): the pinned menu is checked by its address at each call, by its full name once a List.NAMED s.
    local function menu()
        if pinned and U.valid(pinned.m) then
            local got,at=pcall(U.address,pinned.m)
            local now=clock()
            if got and at~=nil and at==pinned.at and now<pinned.till then return pinned.m end
            if full(pinned.m)==pinned.full then
                pinned.at,pinned.till=got and at or nil,now+List.NAMED
                return pinned.m
            end
        end
        pinned=nil
        return o.master and U.valid(o.master())
    end
    -- The pause menu that draws the Equipment page, found again by one FindAllOf walk: a menu whose WB_Equip_Set
    -- shows, one in the viewport first, o.master's first among equals. o.master's when the walk finds none. The game
    -- check of a22c2580 hid widgets and added our list that were not the drawn ones. One line a Lua load with the full
    -- names of the menu and WB_Equip_Set used against the ones found.
    local function drawn_menu()
        local kept=o.master and U.valid(o.master())
        local best,score=kept,-1
        local menus,sets={},{}
        local function yes(f) local ok,v=pcall(f); return ok and v==true end
        -- o.master's menu drawn in the viewport with its WB_Equip_Set shown scores the walk's best (3): taken with no
        -- walk (two walks of every object at each Custom open were measured in game).
        if kept and yes(function()
            local set=U.valid(kept.WB_Equip_Set)
            return set~=nil and kept:IsVisible() and kept:IsInViewport() and set:IsVisible()
        end) then return kept end
        U.each(FindAllOf and FindAllOf(MENU) or {},function(_,m)
            m=U.valid(m)
            local set=m and U.valid(m.WB_Equip_Set)
            if not (set and yes(function() return m:IsVisible() and set:IsVisible() end)) then return end
            local view=yes(function() return m:IsInViewport() end)
            menus[#menus+1]=full(m)..(view and ' (in the viewport)' or '')
            local k=(view and 2 or 0)+(kept and U.address(m)==U.address(kept) and 1 or 0)
            if k>score then best,score=m,k end
        end)
        U.each(FindAllOf and FindAllOf(SET) or {},function(_,w)
            w=U.valid(w)
            if w and yes(function() return w:IsVisible() end) then sets[#sets+1]=full(w) end
        end)
        if not said_menu then
            said_menu=true
            local function name(x) return x and full(x) or 'none' end
            local set=best and U.valid(best.WB_Equip_Set)
            log(('equip: Custom sort menu: used %s with %s; kept %s; shown menus: %s; visible WB_Equip_Set_C: %s')
                :format(name(best),name(set),name(kept),#menus>0 and table.concat(menus,'; ') or 'none',
                #sets>0 and table.concat(sets,'; ') or 'none'))
        end
        return best
    end
    -- SB's hint bars in master m: its WB_Common_Indicator, the one SB reads by name (Ghidra, build 26123051: the
    -- Equipment logic FUN_141db82b0 gets it through FUN_1425369d0, the widget's name map at +0x388 and +0x3d8). A menu
    -- without it: the last walk's while each lives and m is the same menu, else a FindAllOf walk (25 to 80 ms).
    local function hint_bars(m)
        local okb,named=pcall(function() return U.valid(m.WB_Common_Indicator) end)
        if okb and named then return {named} end
        local live,menu={},full(m)
        for _,b in ipairs(bars) do if U.valid(b.w) and full(b.w)==b.full then live[#live+1]=b.w end end
        if #live>0 and #live==#bars and menu==bars_in then return live end
        bars,bars_in,live={},menu,{}
        U.each(FindAllOf and FindAllOf(INDICATOR) or {},function(_,w)
            w=U.valid(w)
            if w then bars[#bars+1]={w=w,full=full(w)}; live[#live+1]=w end
        end)
        return live
    end
    -- SB's Nano Suit ListView (WB_Equip_Set > WB_Equip_Inven > ListView_Inven) in pause menu m (default menu()), or
    -- nil.
    local function sb_view(m)
        m=m or menu()
        local ok,lv=pcall(function() return U.valid(m.WB_Equip_Set.WB_Equip_Inven.ListView_Inven) end)
        return ok and lv or nil
    end
    -- Measured in game (f_sb 2.4 KB a pass idle on a region page, five field reads a frame): menu()'s WB_Equip_Inven
    -- and SB's ListView kept by the menu's address for a List.QUIET s, as inven_visible's.
    function pace.sb_widgets()
        local m=menu()
        if not m then return nil,nil end
        local k,now=pace.sbw,clock()
        local got,at=pcall(U.address,m)
        if k and got and k.at==at and now<k.till and U.valid(k.inven) and (k.lv==false or U.valid(k.lv)) then
            return k.inven,k.lv or nil
        end
        local set=U.valid(m.WB_Equip_Set)
        local inven=set and U.valid(set.WB_Equip_Inven)
        local lv=inven and U.valid(inven.ListView_Inven) or nil
        pace.sbw=inven and got and {at=at,inven=inven,lv=lv or false,till=now+List.QUIET} or nil
        if not pace.sbw_said then
            pace.sbw_said=true
            log("equip: SB's list frame and ListView kept by the menu's address a List.QUIET s")
        end
        return inven,lv
    end
    -- The list's selected index into e.index, then SB's list, its tab strip and its shown hint bar (the list's hints)
    -- Hidden, each recorded in e.hid ({w, full, vis}) before its write, so a raise midway leaves e with what to put
    -- back. The Custom sort (e.region 'custom') hides SB's ListView alone: our ListView stands in for it under SB's
    -- header and sort label, SB's tab strip and hint bar stay (camera and Colour & options as on SB's list).
    local function hide(e)
        e.hid={}
        local m=menu()
        local set=m and U.valid(m.WB_Equip_Set)
        if not set then -- The Hair Salon (no pause menu): its grid and SelectDetail Hidden while our page shows
            -- over it. SelectDetail is the name, desc and swatch panel that drew through the colour page
            -- (measured in game: WB_HairSalon_SelectDetail vis 0 shown, RichTextBlock_Item 'Standard Long').
            -- The grid is hidden the same way; put_back restores each saved visibility (game check of 7fa3a457:
            -- a second hide of the grid that was not put back left the icons gone).
            local g=salon.shown() and salon.grid and U.valid(salon.grid())
            if g then e.hid[#e.hid+1]={w=g,full=full(g),vis=g:GetVisibility()}; g:SetVisibility(HIDDEN) end
            local d=salon.shown() and salon.detail and U.valid(salon.detail())
            if d then e.hid[#e.hid+1]={w=d,full=full(d),vis=d:GetVisibility()}; d:SetVisibility(HIDDEN) end
            -- SB's salon header ('Gwen Hair Salon', '// HAIR STYLES') drew over our page (Schizo, 1 Dec 2026).
            for _,w in ipairs(salon.shown() and salon.chrome and salon.chrome() or {}) do
                w=U.valid(w)
                if w then e.hid[#e.hid+1]={w=w,full=full(w),vis=w:GetVisibility()}; w:SetVisibility(HIDDEN) end
            end
            -- SB's salon hint bar (Zoom In/Out, Rotate, Back) drew its Back beside our page's own (game check of
            -- 4 Dec 2026): Hidden as the pause menu's bar is. The bar the salon's find kept, no FindAllOf walk.
            local b=salon.shown() and salon.bar and U.valid(salon.bar())
            if b and b:IsVisible() then e.hid[#e.hid+1]={w=b,full=full(b),vis=b:GetVisibility()}; b:SetVisibility(HIDDEN) end
            return
        end
        local inven=U.valid(set.WB_Equip_Inven)
        local lv=inven and U.valid(inven.ListView_Inven)
        local sel=lv and U.valid(lv:BP_GetSelectedItem())
        if sel then e.index={lv=lv,full=full(lv),i=lv:GetIndexForItem(sel)} end
        local hide_list={}
        if e.region=='custom' then hide_list[1]=lv
        elseif e.region then
            -- A region page stands in for SB's list (region_list.lua TITLE): SB's list frame shown at its place, SB's
            -- ListView hidden, our ListView in its place. SB's Equipment grid stays drawn as under SB's own lists
            -- (game check of 470769e0: it was gone on region pages only), HitTestInvisible: a click there reaches no
            -- SB grid button.
            hide_list[1]=lv
            for _,w in ipairs(hint_bars(m)) do if w:IsVisible() then hide_list[#hide_list+1]=w end end
            if inven then
                e.hid[#e.hid+1]={w=inven,full=full(inven),vis=inven:GetVisibility()}
                inven:SetVisibility(SHOWN)
            end
            local tab=U.valid(set.WB_Equip_MainTab)
            if tab then
                e.hid[#e.hid+1]={w=tab,full=full(tab),vis=tab:GetVisibility()}
                tab:SetVisibility(DRAWN)
            end
        else
            for _,name in ipairs({'WB_Equip_Inven','WB_Equip_MainTab'}) do
                hide_list[#hide_list+1]=U.valid(set[name])
            end
            for _,w in ipairs(hint_bars(m)) do if w:IsVisible() then hide_list[#hide_list+1]=w end end
        end
        for _,w in ipairs(hide_list) do
            e.hid[#e.hid+1]={w=w,full=full(w),vis=w:GetVisibility()}
            w:SetVisibility(HIDDEN)
        end
    end
    -- SB's own list shows (WB_Equip_Inven visible): SB opened its Nano Suit list itself.
    -- Measured in game (about 3.8 KB of garbage a closet pass idle on the grid): the read made once, not a function
    -- made at each of its two or three calls a frame.
    -- Measured in game (f_reads 0.2 KB a pass idle, two field reads a read): WB_Equip_Inven kept by the menu's
    -- address (pace.inven), read again through the fields once a List.QUIET s.
    local function inven_visible()
        local m=menu()
        if not m then return false end
        local k,now=pace.inven,clock()
        local ok,at=pcall(U.address,m)
        local inven=k and ok and k.at==at and now<k.till and U.valid(k.w)
        if not inven then
            local set=U.valid(m.WB_Equip_Set)
            inven=set and U.valid(set.WB_Equip_Inven)
            pace.inven=inven and ok and {at=at,w=inven,till=now+List.QUIET} or nil
        end
        return inven~=nil and inven~=false and inven:IsVisible()
    end
    -- The frame part of a pass keeps its read (sense.listed) while no page opened or closed since.
    local function sb_list_shown()
        local m=pace.sense.listed
        if m.on and m.depth==#stack and m.top==stack[#stack] then return m.v end
        local ok,shown=pcall(inven_visible)
        return ok and shown==true
    end
    -- S5 (game check of 30fbada4): a region page opened on SB's grid after a visit to an SB list drew no row (from a
    -- fresh menu it drew). Read cause, not yet seen in game: SB's own close of that list left its list frame drawn
    -- closed, and our page only showed the frame (Visibility). SB draws its list frame through the BP event
    -- EventNotification(FString) on the widgets of its equip logic [V Ghidra 26123051: FUN_1427e4c60 finds the
    -- UFunction named EventNotification (FName built by FUN_14092ef70) and calls it with the string]: its list open
    -- (FUN_141db6090, the enter of list state 2) sends 'InvenOpen' to WB_Equip_Set (the logic's widget, whose
    -- children FUN_141db15b0 finds as WB_Equip_MainTab, WB_Equip_Inven and WB_DetailSelect) and 'DimOff' to
    -- WB_Equip_Inven (FUN_141dcdb20(inven, 0)); its close to the grid (FUN_141db6680) sends 'DimOn' to WB_Equip_Inven
    -- and 'InvenClose' to WB_Equip_Set. A region page opened on the grid sends SB's open, its close SB's close: the
    -- frame draws as when SB opens a list, whatever SB drew before. One line each.
    -- S5: which of SB's list open or close was the last one sent. 'InvenOpen' is sent only by SB's list
    -- open (FUN_141db6090, the enter of list state 2: string 0x145c2a510, read there alone) and 'InvenClose' only by
    -- its close to the grid (FUN_141db6680: string 0x145c2a4f8, read there alone) [V Ghidra 26123051]. SB's grid tile
    -- select (FUN_141dd1d00, bound to each WB_Equip_LookButton by FUN_141dd08a0) refills the list (FUN_141db8c60) and
    -- sends neither: SB's list showing under a page is not by itself SB's list open. A hook on WB_Equip_Set's
    -- EventNotification (SB calls it through ProcessEvent, FUN_1427e4c60) sees SB's own; ours run with sending set.
    local frame_watch=nil -- nil: not tried this Lua load; true: hooked; else why not (a string).
    local sb_event=nil -- SB's last 'InvenOpen' or 'InvenClose' the hook saw since the last pass read it.
    local sending=false -- Our own EventNotification runs: the hook leaves it.
    local off=false -- coop off ran: the hook does nothing.
    local function watch_frame(set)
        if frame_watch~=nil then return end
        local ok,err=pcall(function()
            local reg=assert(o.register_hook or RegisterHook,'no RegisterHook')
            local cls=assert(U.valid(set:GetClass()),'WB_Equip_Set has no class')
            local path=assert(U.text(cls:GetFullName()):match('^%S+%s+(.+)$'),'no class path')
            reg(path..':EventNotification',function(_,text)
                if sending or off then return end
                local fine,name=pcall(function() return text:get():ToString() end)
                if fine and (name=='InvenOpen' or name=='InvenClose') then sb_event=name end
            end)
        end)
        frame_watch=ok or tostring(err)
        log(ok and "equip: SB's list frame events watched (EventNotification on WB_Equip_Set)"
            or "equip: SB's list frame events not watched: "..tostring(err))
    end
    local function sb_frame(opened,region)
        local m=menu()
        local set=m and U.valid(m.WB_Equip_Set)
        local inven=set and U.valid(set.WB_Equip_Inven)
        if set then watch_frame(set) end
        local said={}
        local function event(w,name,what)
            if not w then said[#said+1]=name..': no '..what; return end
            sending=true
            local fine,err=pcall(function() w:EventNotification(name) end)
            sending=false
            said[#said+1]=name..' on '..what..' '..(fine and 'sent' or tostring(err))
        end
        if opened then
            event(set,'InvenOpen','WB_Equip_Set'); event(inven,'DimOff','WB_Equip_Inven')
        else
            event(inven,'DimOn','WB_Equip_Inven'); event(set,'InvenClose','WB_Equip_Set')
        end
        log(("equip: SB's list frame drawn %s for the %s page: %s"):format(opened and 'open' or 'closed',
            tostring(region),table.concat(said,', ')))
    end
    -- What an entry hid back, on the widgets that still live (by full name); the list's index back. An entry that
    -- drew SB's list frame open (e.frame) draws it closed again.
    -- S5: the close is sent only when our open was the last one sent and SB is still on its grid. SB's own
    -- open after ours (e.sb 'InvenOpen': SB in list state 2) keeps SB's list open: WB_Equip_Inven stays shown, SB's
    -- ListView takes the visibility SB gave it (e.sb_vis). SB's own close after ours: SB drew it closed. One line.
    local function put_back(e)
        local open_sb=e.sb=='InvenOpen'
        if e.frame or e.sb then
            local case=e.sb=='InvenOpen' and 'SB opened its own list after ours: no close sent, its list stays open'
                or e.sb=='InvenClose' and 'SB closed its list itself after ours: no close sent'
                or frame_watch==true and 'our open was the last one sent, SB on its grid: close sent'
                or "SB's events not watched ("..tostring(frame_watch).."): close sent"
            log(("equip: SB's list frame at the %s page's close: %s"):format(tostring(e.region),case))
        end
        if e.frame then e.frame=nil; pcall(sb_frame,false,e.region) end
        local inven_full,lv_full
        if open_sb then
            pcall(function()
                local inven=U.valid(menu().WB_Equip_Set.WB_Equip_Inven)
                inven_full=full(inven)
                lv_full=full(U.valid(inven.ListView_Inven))
            end)
        end
        for _,h in ipairs(e.hid or {}) do
            pcall(function()
                if not (U.valid(h.w) and full(h.w)==h.full) then return end
                if open_sb and h.full==inven_full then return end
                h.w:SetVisibility(open_sb and h.full==lv_full and e.sb_vis or h.vis)
            end)
        end
        local x=e.index
        if x and x.i>=0 then
            pcall(function() if U.valid(x.lv) and full(x.lv)==x.full then x.lv:SetSelectedIndex(x.i) end end)
        end
    end
    -- SB's hint bars the camera mode Hid, {w, full, vis} each. The camera mode holds every SB action, so SB's bar
    -- (Favorite, Equip, View Stats, Back) is Hidden while it is on (shown again by SB: Hidden again) and our camera line
    -- takes its row. Off: each one's own visibility back where SB's bar shows (SB's grid, its list, the Custom list
    -- alone); under another closet page it waits for that page to close (the page hides the bar there).
    local cam_bars={}
    local function w_hidden(w) return U.valid(w) and w:GetVisibility()==HIDDEN end
    local function cam_bar(on)
        if on then
            local m=menu()
            for _,w in ipairs(m and hint_bars(m) or {}) do
                if w:IsVisible() then
                    local seen=false
                    for _,b in ipairs(cam_bars) do if b.w==w then seen=true end end
                    if not seen then cam_bars[#cam_bars+1]={w=w,full=full(w),vis=w:GetVisibility()} end
                    w:SetVisibility(HIDDEN)
                end
            end
        elseif #cam_bars>0 and not salon.shown() and (#stack==0 or #stack==1 and stack[1].region=='custom') then
            -- Only a bar still Hidden (our value): one SB changed since, or the Hair Salon took, is left alone.
            local back={}
            for _,b in ipairs(cam_bars) do
                local ok,hid=pcall(w_hidden,b.w)
                if ok and hid then back[#back+1]=b end
            end
            put_back({hid=back})
            cam_bars={}
        end
    end
    -- World comrades check of 111755e4: on a custom outfit row SB's bar kept its own 'G Favorite' beside ours. SB
    -- switches its bar's hints by the IndicatorType FName of the menu's WB_Common_Indicator, then sends it
    -- EventNotification('Refresh'), at each of its own rows: 'Equip' or 'UnEquip', or 'Equip_FavoritesOff' and
    -- 'UnEquip_FavoritesOff' by the item's byte +0x4a [V Ghidra 26123051: FUN_141dce9a0, strings 0x145c2bef8 and
    -- 0x145c2bf20; its 'Refresh' runs FUN_1422b88b0 -> FUN_1427e4c60, EventNotification]. It does that only for an
    -- index in its native array (FUN_141dcd260: param_2 < inven+0x200): on our rows its bar keeps the last SB row's.
    -- So on our custom row (where our clickable Favorite shows: the mouse's way) SB's bar takes the item's other type
    -- and its Favorite hint is Collapsed (below); off it, onto a row of ours or off the list, SB's type comes back
    -- while the bar still reads ours. On an SB row SB set its own: left alone. Engine reads and writes on a row change
    -- and until the hint is found, none idle.
    -- pace.fav_bar: {id, w, full, was, set, before, tries}, the custom row and SB's bar we switched (w nil: nothing to
    -- switch). Kept in pace: the page's function is at Lua's 200 locals.
    -- Again (game of 9454cc26): the FavoritesOff type still draws SB's 'G Favorite' ('G Deselect Favorite'
    -- on the other type). Both are the same item's two states: no type of SB's list's bar lacks the Favorite hint.
    -- SB's bar (USBIndicator) builds one hint a row of its IndicatorDataMap[IndicatorType] into its ButtonHorizontalBox
    -- in row order; its Refresh shows each of them again (SelfHitTestInvisible, Collapsed by a hidden channel) [V Ghidra
    -- 26123051: FUN_142515aa0 adds them to +0x680 ButtonHorizontalBox and the array +0x740; FUN_1425157f0
    -- RefreshIndicator, its text FUN_142516220]. The rows live in SB's assets, not read: the switch between the two
    -- types tells its Favorite hint, the one hint whose label changed. That hint is Collapsed while our row stays; the
    -- Refresh of the type put back (or SB's own on its rows) shows it again. SB may run the Refresh a frame later: the
    -- labels are read again each frame until one changed, at most FAV_TRIES frames a row, none once it is found.
    pace.FAV_TRIES=30
    -- The label of a hint of SB's bar (its first TextBlock), or nil.
    function pace.label(b)
        local cls=U.find(TEXT)
        local function go(v)
            v=U.valid(v)
            if not v then return nil end
            if v:IsA(cls) then return U.text(v:GetText()) end
            local n=0
            pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
            for i=0,n-1 do
                local t=go(v:GetChildAt(i))
                if t then return t end
            end
        end
        local ok,t=pcall(function() return go(U.valid(b.WidgetTree).RootWidget) end)
        return ok and t or nil
    end
    -- Each hint of SB's bar w in order: its label, false while it is not shown.
    function pace.bar_labels(w)
        local out={}
        local box=U.valid(w.ButtonHorizontalBox)
        for i=0,(box and tonumber(box:GetChildrenCount()) or 0)-1 do
            local b=U.valid(box:GetChildAt(i))
            out[i+1]=b and b:IsVisible() and (pace.label(b) or '') or false
        end
        return out
    end
    -- f (pace.fav_bar) with its labels before the switch: the one hint whose label changed since, Collapsed.
    function pace.sb_fav_hide(f)
        -- Game check of f477f5c4/ca2cf81a: SB shows the hint again each frame (its Refresh sets each hint's own
        -- visibility). Its content (the hint's root widget, which Refresh leaves alone) is Collapsed: the hint draws
        -- nothing and takes no room. Read each frame while our row stays; one rebuilt by SB is found by its labels.
        if f.hb then
            local b=U.valid(f.hb)
            if not b then
                f.hb=nil
                local box=U.valid(f.w) and U.valid(f.w.ButtonHorizontalBox)
                for i=0,(box and tonumber(box:GetChildrenCount()) or 0)-1 do
                    local c=U.valid(box:GetChildAt(i))
                    local t=c and pace.label(c)
                    if t and (t==f.labels[1] or t==f.labels[2]) then f.hb,b=c,c; break end
                end
            end
            -- Measured in game (f_line 1.0 KB a pass on the idle Drone list): the content Collapsed is asked
            -- through the root kept since (no WidgetTree read a frame); a hint SB made again reads its own.
            local r=f.root and f.root_of==b and U.valid(f.root) or (b and pace.fav_root(b))
            if r and not f.root_said then
                f.root_said=true
                log("equip hints: SB's Favorite hint's content kept, read through it each frame")
            end
            -- Measured in game (f_line 0.2 KB a pass on the idle Drone list, one IsVisible a frame; no game log
            -- had SB show the content again): the kept content is asked once a List.QUIET s with no input for
            -- EquipPage.SENSE s, each frame after input.
            local now=clock()
            if r and rawequal(r,f.root) and now-pace.sense.at>=EquipPage.SENSE and now<(f.vis_at or -math.huge) then
                if not pace.fav_rest_said then
                    pace.fav_rest_said=true
                    log("equip hints: SB's Favorite hint's content asked once a List.QUIET s with no input")
                end
                return
            end
            f.vis_at=now+List.QUIET
            if r and r:IsVisible() then
                if not rawequal(r,f.root) then f.root,f.root_vis,f.root_of=r,r:GetVisibility(),b end
                r:SetVisibility(1)
                if not f.again then f.again=true; log("equip hints: SB's Favorite hint shown again on our "..f.id..' row: Collapsed again') end
            end
            return
        end
        if not f.before then return end
        if not (U.valid(f.w) and full(f.w)==f.full) then f.before=nil; return end
        f.tries=f.tries+1
        local now,at,n=pace.bar_labels(f.w),nil,0
        for i,t in ipairs(now) do
            if t and t~=f.before[i] then at,n=i,n+1 end
        end
        if n==1 then
            local b=U.valid(U.valid(f.w.ButtonHorizontalBox):GetChildAt(at-1))
            b:SetVisibility(1) -- Collapsed.
            local r=pace.fav_root(b)
            if r then f.root,f.root_vis,f.root_of=r,r:GetVisibility(),b; r:SetVisibility(1) end
            log(("equip hints: SB's Favorite hint hidden on our %s row (hint %d of %d: '%s' -> '%s')")
                :format(f.id,at,#now,tostring(f.before[at] or ''),now[at]))
            f.hb,f.labels=b,{f.before[at],now[at]}
            f.before=nil
        elseif n>1 or f.tries>=pace.FAV_TRIES then
            why('fav_hide',("SB's Favorite hint not told in its bar (%d labels changed in %d frames): it stays")
                :format(n,f.tries))
            f.before=nil
        end
    end
    -- The root widget of SB's hint b, or nil.
    function pace.fav_root(b)
        local ok,r=pcall(function() return U.valid(U.valid(b.WidgetTree).RootWidget) end)
        return ok and r or nil
    end
    -- Game check of 43ebf5e7: Lily's Clothes opened on our worn Cindy row showed 'G Favorite' twice: a list that
    -- opens on our row reads SB's bar before SB gave it its list type (no Equip or UnEquip), so nothing was switched.
    -- The bar's type is read again each frame while our row stays, for FAV_WAIT s, and switched once it reads one.
    pace.FAV_WAIT=2
    -- Casing (SB's bar read 'Unequip' right after we wrote FName('UnEquip')): an FName's text is the
    -- spelling its name entry was made with, the first one the game stored. FName(text) finds an entry by a hash of
    -- the text with A-Z folded to a-z and a compare that folds case through the table at 0x145f62c20. It stores a new
    -- entry with the text as given only when none matched [V Ghidra 26123051: FName ctor FUN_14293e3b0 ->
    -- FUN_14293dde0 -> FNamePool store FUN_14293d130 (hash FUN_142952ba0, compare FUN_14281c5d0, new entry
    -- FUN_142953fe0)]. SB finds its bar's hints by IndicatorType's 8-byte FName value, one entry for every spelling
    -- [V Ghidra 26123051: USBIndicator::RefreshIndicator FUN_1425157f0, CMP of IndicatorDataMap's key at 0x142515879].
    -- So the bar's type is compared without case. Its Favorite part (_FavoritesOff) is kept as read.
    -- pace.part(t): t without its Favorite part (any case), or nil. pace.same(a, b): a and b alike without case.
    -- pace.listed(t): t's part without the Favorite part is Equip or UnEquip. A spelling other than SB's is said once.
    function pace.part(t)
        if t==nil then return nil end
        local n=#t-#FAV_PART
        if n>0 and t:sub(n+1):lower()==FAV_PART then return t:sub(1,n) end
        return t
    end
    function pace.same(a,b) return a~=nil and b~=nil and (a==b or a:lower()==b:lower()) end
    function pace.listed(t)
        local base=pace.part(t)
        local l=base and base:lower()
        if l~='equip' and l~='unequip' then return false end
        if base~='Equip' and base~='UnEquip' then
            why('bar case '..base,("SB's bar reads %s: taken as %s without case (an FName's text is its name "
                ..'entry\'s first spelling)'):format(t,l=='equip' and 'Equip' or 'UnEquip'))
        end
        return true
    end
    -- In game (Lily's list: our 'G Favorite' beside SB's 'G Favorite'): SB's bar shows its own Favorite hint on our
    -- custom row until pace.sb_fav_hide Collapsed it (f.hb): while it is looked for on a bar we switched (f.before),
    -- ours goes, so Favorite shows once. review: with no switch (no bar, or a bar with no list type within
    -- FAV_WAIT s), a hint not told in FAV_TRIES frames or one lost after it was found, ours shows (the mouse's way).
    function pace.sb_fav_shown()
        local f=pace.fav_bar
        if not (f and f.w and f.hb==nil and f.before~=nil) then
            if f and f.hb==nil and not pace.fav_back_said then
                pace.fav_back_said=true
                log("equip hints: our Favorite hint shows on our "..f.id.." row with no hint of SB's bar Collapsed as"
                    .." its Favorite")
            end
            return false
        end
        if not pace.fav_once_said then
            pace.fav_once_said=true
            log("equip hints: our Favorite hint left out while SB's bar shows its own (Favorite once)")
        end
        return true
    end
    function pace.sb_fav(id,sb_row)
        local f=pace.fav_bar
        if f and f.id==id and (f.w or not f.wait or clock()>=f.wait) then return pace.sb_fav_hide(f) end
        local wait=f and f.id==id and f.wait or nil -- Our row stays: its first read's deadline kept.
        pace.fav_bar=nil
        if f and f.root and U.valid(f.root) then pcall(f.root.SetVisibility,f.root,f.root_vis or 3) end -- Its content back.
        if f and f.w and not sb_row and U.valid(f.w) and full(f.w)==f.full and pace.same(U.text(f.w.IndicatorType),f.set) then
            f.w.IndicatorType=FName(f.was)
            f.w:EventNotification('Refresh')
        end
        if not id then return end
        local m=menu()
        local w=m and U.valid(m.WB_Common_Indicator)
        if m and not w then why('fav_bar',"no WB_Common_Indicator in the pause menu: SB's Favorite hint stays") end
        local was=w and U.text(w.IndicatorType)
        local base=pace.part(was)
        if not pace.listed(was) then
            if w and not wait then
                log(("equip hints: SB's bar reads %s on our %s row: read again until it reads Equip or UnEquip")
                    :format(tostring(was),id))
            end
            pace.fav_bar={id=id,wait=w and (wait or clock()+pace.FAV_WAIT) or nil}
            return
        end
        local set=was==base and base..'_FavoritesOff' or base -- The item's other state.
        local before=pace.bar_labels(w)
        w.IndicatorType=FName(set)
        w:EventNotification('Refresh')
        pace.fav_bar={id=id,w=w,full=full(w),was=was,set=set,before=before,tries=0}
        log("equip hints: SB's bar switched on our "..id..' row ('..was..' -> '..set..')'..(wait and ', once it read'
            ..' its list type' or ''))
        pace.sb_fav_hide(pace.fav_bar) -- A Refresh run at once: found now.
    end
    -- (game check of ffff77e3: SB's 'Unequip' (Space) on Custom rows EVE does not wear): SB's bar type follows its
    -- row worn: Equip for a row not worn, UnEquip for a worn one, each with or without _FavoritesOff [V Ghidra 26123051:
    -- SBO_EquipInven_SetIndicator (FUN_141dce9a0) tests its second argument (0x141dcec44) and writes
    -- WB_Common_Indicator.IndicatorType, then sends it 'Refresh']. On the Custom list SB's bar keeps the type of SB's
    -- hidden row. The Custom row under the cursor (row, nil off it) gets the same from its fit worn, the Favorite part
    -- of SB's type kept; SB's type back when the row leaves (while the bar still reads ours). Pure Lua while the row and
    -- its worn mark stay; the bar is read again once a List.QUIET s (SB's refill writes its own type). One line a type.
    -- pace.bar: {want, w, full, was, set, at}.
    -- On SB's list pace.sb_fav switches the Favorite part of the type we set, so the bar reads ours while its
    -- Equip or UnEquip part is ours; SB's own part comes back with the Favorite part it reads then. on_list: row is ours
    -- on SB's list (pace.bar.list); sb_row: the cursor left such a row for SB's own row, whose type SB wrote itself on
    -- its selection: nothing given back.
    -- Review of a9b2b694: SB writes its type only on a selection move [V Ghidra 26123051: SBO_EquipInven_SetIndicator's
    -- one caller is SBO_EquipInven_SelectRow; FUN_141dc9560 calls it on 'ListFocusChanged' at 0x141dc9722]. The mouse
    -- moves only the hover: nothing given back only when SB's selection (sel, list.hovered's third
    -- value) moved since the bar was set (pace.bar.sel).
    function pace.sb_equip(row,sb_row,on_list,sel)
        local b=pace.bar
        local want=row and (row.worn and 'UnEquip' or 'Equip') or nil
        if b and b.want==want and clock()<b.at then return end
        if b and b.w and b.want~=want then
            pace.bar=nil
            local now=U.valid(b.w) and full(b.w)==b.full and U.text(b.w.IndicatorType) or nil
            local back=pace.part(b.was)
            local moved=sb_row and b.list and sel~=b.sel
            if moved and now and pace.same(pace.part(now),b.want) then
                why('bar sb sel',"SB's bar type left to SB: its selection moved from our row to its own")
            end
            if now and not moved and pace.same(pace.part(now),b.want) and not pace.same(back,b.want) then
                local to=back..now:sub(#b.want+1)
                b.w.IndicatorType=FName(to)
                b.w:EventNotification('Refresh')
                why('bar back '..to,("SB's bar type back as our Custom row leaves: %s -> %s"):format(now,to))
            end
            b=nil
        end
        if not want then pace.bar=nil; return end
        local w=b and b.w and U.valid(b.w) and full(b.w)==b.full and b.w
        if not w then local m=menu(); w=m and U.valid(m.WB_Common_Indicator) end
        local now=w and U.text(w.IndicatorType)
        local base=pace.part(now)
        if not pace.listed(now) then
            why('bar type '..tostring(now),("SB's bar reads %s on our Custom row: no Equip or UnEquip to set")
                :format(tostring(now)))
            pace.bar={want=want,at=clock()+List.QUIET}
            return
        end
        local set=want..now:sub(#base+1)
        -- SB's own type: the bar's unless it still reads ours.
        local was=b and b.w and pace.same(base,b.want) and b.was or now
        pace.bar={want=want,w=w,full=b and b.full or full(w),was=was,set=set,at=clock()+List.QUIET,list=on_list,sel=sel}
        if pace.same(now,set) then return end
        w.IndicatorType=FName(set)
        w:EventNotification('Refresh')
        why('bar '..set,("SB's bar on our Custom row: %s -> %s, as the row is %s"):format(now,set,
            row.worn and 'worn' or 'not worn'))
    end
    -- The root's child count of master m, or nil.
    local function children(m)
        local ok,n=pcall(function() return tonumber(U.valid(U.valid(m.WidgetTree).RootWidget):GetChildrenCount()) end)
        return ok and n or nil
    end
    -- The online page built in m; a child its build added to the master's root is its canvas (stop removes it).
    local function build(m)
        local before=children(m)
        local built,why=kit.build(m)
        local after=built and before and children(m)
        if after and after>before then
            pcall(function()
                local w=U.valid(U.valid(U.valid(m.WidgetTree).RootWidget):GetChildAt(after-1))
                if w then canvas={w=w,full=full(w)} end
            end)
        end
        return built,why
    end
    -- The arrow presses counted so far dropped (made on SB's list, any number); true while nav_presses counts them.
    local function drain()
        if o.nav_drop then o.nav_drop() end
        clicks_counted=o.left_clicks~=nil and o.left_clicks()~=nil
        return o.nav_presses~=nil and o.nav_presses()~=nil
    end
    local closed -- Forward: every page closed after the online page turned itself off.
    local sort_off -- Forward: the closet's sort off (SB's own sort again).
    -- SB's list takes the focus back from our Custom list, which closed with it (the game check of f57735d6: in Stock
    -- the arrows moved nothing). e.index's list (SB's ListView_Inven at the Custom open), else the drawn menu's.
    -- true when SetUserFocus ran on SB's list.
    local function focus_sb(e)
        local ok,err=pcall(function()
            local x=e and e.index
            local lv=x and U.valid(x.lv) and full(x.lv)==x.full and x.lv
            if not lv then local m=menu(); lv=m and U.valid(m.WB_Equip_Set.WB_Equip_Inven.ListView_Inven) end
            local pc=(o.controller or U.controller)()
            assert(lv,'no ListView_Inven')
            assert(pc,'no player controller')
            lv:SetUserFocus(pc)
        end)
        if not ok then why('focus',"SB's list not focused: "..tostring(err)) end
        return ok
    end
    local refocus=false -- sb_took ran: the next pass checks the focus once more (Slate's focus may come a frame late).
    -- A left click on our tile while SB's list shows (SB's own tile took that click, or SB's list was open): no region
    -- page. (game check of 30fbada4): the first Esc after such a click did nothing, the second left SB's list. The
    -- press focused our tile (UMG focuses a button on its press), so SB's list lost the keys' focus: it is given back,
    -- and once more at the next pass if our tile has the focus then. 'focused again' only when SetUserFocus ran.
    local function sb_took(on)
        local ok=focus_sb(nil)
        refocus=true
        log("equip: SB's list opened by the click"..on..": no region page; SB's list "..
            (ok and 'focused again' or 'not focused'))
    end
    -- true when the online page turned itself off (an engine error): the stack closed with one line.
    local function gone()
        if not (kit and kit.off()) then return false end
        closed()
        return true
    end
    -- SB's detail panel (WB_Equip_Set > WB_DetailSelect) on our small tile id (focused or under the
    -- mouse): the tile's name (ui/text's closet.tabs) and one line about it (closet.equip.tiles), SB's other lines
    -- Hidden (List.detail). SB writes the panel on its own tiles only, so its last item stayed there (Schizo: the
    -- Exospine's name under Presets). id nil: SB's texts, lines and visibility back.
    local tile_detail=Detail.new()
    local tile_on,tile_hid=false,nil -- Our texts in the panel; {d, full, vis}: the panel shown for them.
    -- (game check of f629afd4: the Presets tile reached by Down from the empty Earrings tile kept SB's 'No
    -- equipped Earrings.' 3 s and more): SB draws its panel's empty-slot layout by EventNotification 'UnEquipedDetail'
    -- on WB_DetailSelect [V Ghidra 26123051: FUN_141db7710 loads 'UnEquipedDetail' (0x145c2a528 at 0x141db7d56) when
    -- its second argument is 0, for the equip logic's WB_DetailSelect (logic +0xc8, found by name in FUN_141db15b0);
    -- SB's tile focus delegate FUN_141dd1d00 runs it through FUN_141dd2b30 (call at 0x141dd1e92) on a focus and on a
    -- defocus, for SB's last focused tile]. Down from SB's empty tile onto ours draws SB's empty-slot layout after our
    -- texts went in, over them. closet/equip/layout.lua keeps the panel's layout from a hook on its EventNotification:
    -- our tile takes SB's item layout whenever the panel's last layout is another or SB touched the panel since, and
    -- our texts are written at the next read (each order of SB's events, a focus lost to the console or another window
    -- and back included). (game check of ffff77e3: SB's 'E Equipped' badge on our tiles): a tile is no item, so it
    -- takes 'InfoDetail', SB's layout of an item not worn, not 'EquipedDetail'. Back on SB's grid tile with no page of
    -- ours (the mouse leaving our tile moves no focus: SB sends none), SB's own last layout again. A page opened over
    -- our tile keeps ours; a region page's row takes its own (pass). One line each; coop closet debug on logs every
    -- event and send.
    -- lay.said: the tiles whose switch was logged.
    local lay=Layout.new({log=log,say=function(k,line) why(k,line) end,register_hook=o.register_hook,
        clock=clock,
        debug=function() return Debug.on end,off=function() return off end,
        changed=function() pace.sense.tile_at=nil end,
        where=function()
            local top=stack[#stack]
            local r=top and top.region and region.seen and region.seen()
            return top and top.region and ('row '..tostring(r and r.id)..' of the '..top.region..' page')
                or 'tile '..tostring(pace.sense.tile)
        end})
    lay.said={}
    -- (on Lily's list our worn row 'Lily - FFXV Cindy' drew SB's E marker, yet the panel showed no Equipped
    -- badge): SB draws a row past its own as one not worn [V Ghidra 26123051: SBO_EquipInven_SelectRow calls
    -- SBO_EquipInven_SetIndicator(inven, 0, 1, 0, 0) at 0x141dcd3f6: 'InfoDetail', Equip]. Our row of SB's list (now:
    -- the list read) takes 'EquipedDetail' while its fit is worn (row.worn, kept by the list's Equiped mark); once it
    -- is not, SB's own last layout comes back. Pure Lua while nothing changes (pace.lsent: our send stands).
    function pace.list_layout(now)
        local r=now.target==list and now.row
        local worn=r and r.fit and r.worn==true
        if not (worn and lay.stale('EquipedDetail') or not worn and pace.lsent) then return end
        local m=menu()
        local d=m and U.valid(m.WB_Equip_Set) and U.valid(m.WB_Equip_Set.WB_DetailSelect)
        if not d then return end
        if worn then
            if lay.want(d,'EquipedDetail','our '..tostring(now.kind)..' list row') then pace.lsent=true end
        else
            pace.lsent=nil
            lay.back(d,'our '..tostring(now.kind)..' list row not worn')
        end
    end
    local function tile_back()
        tile_on=false
        tile_detail.give_back()
        local h=tile_hid
        -- A page over the grid Hid the panel: its visibility is given back at the next one.
        if h and not (U.valid(h.d) and full(h.d)==h.full) then tile_hid=nil
        elseif h and h.d:GetVisibility()==SHOWN then h.d:SetVisibility(h.vis); tile_hid=nil end
    end
    -- SB's own tile (id a name of SbTile.KIND, closet/equip/buttons.lua's sb_tile) while the closet wears a fit of its
    -- own in that tile's slots: the closet's fit in SB's texts' place (game check: SB's suit tile named SB's worn
    -- 'Keyhole Suit' over the closet's pack outfit), SB's layout kept. SB writes its panel on its tile's focus: the
    -- rest write (List.QUIET) writes ours again when SB's text stands (List.holds).
    -- keep: a page opens over the tile (SB's texts back, our layout kept for its rows).
    local function tile_panel(id,keep)
        local t=o.words and o.words() or {}
        local title=id and t.closet and t.closet.tabs and t.closet.tabs[id]
        local sbt=not title and id and SbTile.text(id,worn(),studio.comrade_worn,model,t.closet and t.closet.equip)
        if sbt then
            local m=menu()
            local d=m and U.valid(m.WB_Equip_Set) and U.valid(m.WB_Equip_Set.WB_DetailSelect)
            if not d then return end
            -- Game check of ac43021d: SB's empty Face Decorations tile kept 'No equipped Face Decorations.' over the
            -- closet's glasses. SB's empty-slot layout takes SB's worn-item one (the closet's fit is worn there).
            if #stack==0 and not pace.lsent then
                lay.hook(d)
                if lay.sb_layout()=='UnEquipedDetail' then
                    lay.want(d,'EquipedDetail',"SB's empty tile with the closet's worn fit")
                else lay.back(d,"SB's tile again") end
            end
            if not (tile_on and List.holds(d,sbt,log)) then
                List.detail(d,tile_detail,sbt,function(vis) tile_hid=tile_hid or {d=d,full=full(d),vis=vis} end,
                    'tile',log)
            end
            tile_on=true
            if not lay.said[id] then
                lay.said[id]=true
                log(("equip: SB's tile %s (%s) names the closet's worn fit: %s"):format(id,SbTile.KIND[id],sbt.text))
            end
        elseif title then
            local d=U.valid(menu() and U.valid(menu().WB_Equip_Set) and menu().WB_Equip_Set.WB_DetailSelect)
            if not d then return end
            lay.want(d,'InfoDetail','our tile '..id)
            local lines=t.closet.equip and t.closet.equip.tiles or {}
            local kind=id=='presets' and 'presets' or EquipPage.COMING[id] and 'coming' or 'region'
            local n=List.detail(d,tile_detail,{text=title,line=lines[kind] or ''},
                function(vis) tile_hid=tile_hid or {d=d,full=full(d),vis=vis} end,'tile',log)
            -- SB's empty-slot message was over our tile's texts (List.empty_off), one line a tile.
            if n>0 and not lay.said[id] then
                lay.said[id]=true
                log(("equip: SB's empty-slot detail switched to tile %s's texts (%d widgets)"):format(id,n))
            end
            tile_on=true
        else
            if tile_on then tile_back() end
            -- SB's own tile in the panel: what SB does not draw on a real item (List.learn).
            local m=menu()
            local d=m and U.valid(m.WB_Equip_Set) and U.valid(m.WB_Equip_Set.WB_DetailSelect)
            -- A page of ours over the panel keeps its layout; so does our worn list row's (pace.list_layout).
            if d and not keep and #stack==0 and not pace.lsent then lay.back(d,"SB's tile again") end
            List.learn(d)
        end
    end
    -- The page how opens (a pm.open_* call) on top of the stack; the first one builds the online page in the master
    -- and hides SB's list. same: no row of ours changes under it. false when no master takes it.
    -- The first entry hides SB's list (e.hid, e.index); false (with what it hid back) when it does not.
    local function first(e)
        pcall(tile_panel,nil,true) -- SB's texts back before a page or region list keeps them as SB's.
        pace.sense.tile=nil -- The panel's tile is nil now, so the tile under the closed stack is written again.
        local hidden,err=pcall(hide,e)
        if hidden then
            shown_sig=nil -- The hover rules show the look again once the stack empties.
            return true
        end
        put_back(e)
        log('equip: the list not hidden: '..tostring(err))
        return false
    end
    -- The widget the closet's pages show in: the pause menu, else on the Hair Salon (SB takes the pause menu out) the
    -- salon's master when its root is a canvas (online_page builds its canvas there; anything else would turn the
    -- page off for the Lua load). nil: none, one line.
    local function host()
        local m=menu()
        if m then return m end
        local sm=salon.shown() and salon.master and U.valid(salon.master())
        if not sm then log('equip: no pause menu for the closet page'); return nil end
        local ok,canvas=pcall(function()
            return U.valid(U.valid(sm.WidgetTree).RootWidget):IsA(U.find('/Script/UMG.CanvasPanel'))
        end)
        if ok and canvas then return sm end
        log("equip: the Hair Salon's root is not a canvas: no closet page there")
        return nil
    end
    -- The kit's cursor (on the page's first row at its show) walked down onto our row id (the page is flat: one
    -- line a row).: back onto the row that opened the page above;: a Yes/No question opens on No.
    local function land(id,why)
        if not (id and kit) then return end
        local i=0
        for _,c in ipairs(pm.categories({})) do
            for _,sec in ipairs(c.sections) do
                for _,r in ipairs(sec.rows) do
                    if r.id==id then
                        for _=1,i do kit.nav('down',clock()) end
                        log('equip: the cursor on '..tostring(id)..' ('..why..')')
                        return
                    end
                    i=i+1
                end
            end
        end
    end
    -- apply: the Colour & options page's Apply (pace.apply), nil on every other page.
    local function open(how,from,same,apply)
        local e={how=how,from=from,same=same,apply=apply}
        local top=stack[#stack]
        if not top or top.region then
            local m=host()
            if not m then if o.sound then o.sound('refuse') end return false end
            kit=kit or Page.new({log=log,words=o.words,guide_words=o.guide_words or function() return {} end,
                ctx=function() return {} end,theme=o.theme,pointer=pace.pointer,
                sound=o.sound or function() end,
                model=pm,at=EquipPage.AT,act=function(action,key,arg)
                    if action=='closet' then todo={key,arg} end
                    return action=='set' or action=='closet'
                end})
            local built,why=build(m)
            if not built then log('equip: the closet page is off: '..tostring(why)); return false end
            -- Over a region page or the Custom list (SB's list frame shown) it hides SB's list as a first entry.
            if not first(e) then return false end
        end
        if top and top.region then popped(top,'a page opened over it'); region.close(); e.over=true end
        -- SB's detail panel (WB_Equip_Set > WB_DetailSelect) Hidden under the page as a first entry,
        -- after the region list gave SB's texts back (game check of 28aab25a: SB's item title and text over the Colour page).
        if e.hid then
            pcall(function()
                local d=U.valid(menu().WB_Equip_Set.WB_DetailSelect)
                if d then e.hid[#e.hid+1]={w=d,full=full(d),vis=d:GetVisibility()}; d:SetVisibility(HIDDEN) end
            end)
        end
        counted=drain() -- Presses made on SB's list or the region list are dropped.
        how()
        stack[#stack+1]=e
        kit.show(true)
        pace.kdue=-math.huge -- The kit's first tick on the new page at once.
        if pm.kind()=='confirm' then land('no','a Yes/No question opens on No') end
        self.hold(1)
        return not gone()
    end
    -- The stack emptied (root: its first entry): the page collapsed, our rows filled again with the selection back on
    -- the row that opened it unless no row changed (the Colour and options page: SB's list stays as put_back left it,
    -- its index back), the page's preview look gone (the next tick shows the hover look), hold 0.
    -- release: the press was a back (Esc, B, a right click, a Yes/No answer): the hold stays 1 for DROP s, so SB's own
    -- Cancel or Confirm of that same press, read before or after ours in the frame, never reaches SB's list.
    local function ended(root,release)
        if kit then pcall(kit.show,false) end
        if release then release_at=clock()+EquipPage.DROP end
        pinned=nil
        if not (root and root.same) then
            list.refresh()
            reselect=root and root.from
        end
        shown_sig=nil
        self.hold(0)
    end
    -- A region page with a sort (Schizo 1 Dec 2026): a built page of pieces, not Presets, Custom or a coming soon one.
    local function sortable(id) return id~=nil and id~='presets' and id~='custom' and not EquipPage.COMING[id] end
    -- Its rows: page_model.region_rows with each piece's favourite (fav: presets.is_fav, the Nano Suit list's); in
    -- the Favorites sort ('fav') the favourite pieces only.
    local function region_rows(id,sort)
        local rows=pm.region_rows(id)
        if not sortable(id) then return rows end
        local out={}
        for _,r in ipairs(rows) do
            r.fav=r.fit~=nil and o.presets.is_fav(r.fit) or nil
            if sort~='fav' or r.fav then out[#out+1]=r end
        end
        return out
    end
    -- Its sort label in SB's sort label: Default or Favorites; nil on a page with no sort.
    local function region_label(e)
        if not sortable(e.region) then return nil end
        local s=((((o.words and o.words() or {}).closet or {}).equip or {}).sorts) or {}
        return e.sort=='fav' and s.fav or s.sb
    end
    -- One level back: the entry's own hidden widgets back; the page under it again, or the page closed (hold 0, our
    -- rows filled again, the selection back on the row that opened it).
    local function back()
        local e=table.remove(stack)
        if not e then return false end
        popped(e,'back')
        if e.region then region.close() end
        put_back(e)
        if #stack==0 then
            ended(e,true)
            if e.region=='head' and cam.frame then cam.frame(false) end -- The framing from before the Head page.
            if e.region=='custom' then -- Back on the Custom sort: SB's own list close, else SB's list as SB sorted it.
                local got,no=nil,'no list_close'
                if o.list_close then got,no=o.list_close() end
                log(("equip: back on the Custom list: SB's list close %s; Custom kept for the list's next open")
                    :format(got=='asked' and 'asked' or 'not asked ('..tostring(got or no)..')'))
                kept={kind=sort_kind,sort='custom'}
                sort_off()
                if got~='asked' then focus_sb(e) end
            elseif e.sb=='InvenOpen' then focus_sb(nil) -- SB opened its own list under it: that list keeps the keys.
            elseif e.region then -- The focus back on the button that opened it; the grid settles.
                buttons.focus(e.region)
                pace.sense.settle={id=e.region,at=clock()}
            end
        elseif e.over then -- The region page under it again.
            if kit then pcall(kit.show,false) end
            local top=stack[#stack]
            -- The row that opened the page selected again (game check of 28aab25a: back came to row 1).
            region.open(top.region,top.rows or region_rows(top.region,top.sort),menu(),sb_view(),e.from,region_label(top))
            -- S3 (sweep of c972e17c): back from a Custom row's Colour & options page was followed by a second back
            -- that closed the Custom list (the screen read as SB's Default list). Once a Lua load: what shows then.
            if top.region=='custom' then
                local lv=sb_view()
                local texts={}
                for _,l in ipairs(label or EMPTY) do
                    pcall(function() texts[#texts+1]=U.text(l.w:GetText()) or '?' end)
                end
                why('back custom',("back to the Custom list from its page: SB's ListView %s, our list %s, sort %s, "..
                    "label %s"):format(lv and (lv:IsVisible() and 'visible' or 'hidden') or 'none',
                    region.info and region.info() or '?',tostring(sort),#texts>0 and table.concat(texts,', ')
                    or 'not learned'))
            end
        else
            stack[#stack].how()
            kit.show(true)
            land(e.from,'back on the row that opened the page')
            gone()
        end
        return true
    end
    closed=function()
        log('equip: the closet page turned off: its pages closed')
        local root=stack[1]
        while #stack>0 do
            local e=table.remove(stack)
            popped(e,'the online page turned off')
            if e.region then region.close() end
            put_back(e)
        end
        ended(root)
    end
    -- A region's page: the first entry (SB's list hidden), our region list with its rows (default
    -- page_model.region_rows); hold 1. The Custom sort opens through it too.
    local function open_region(id,rows)
        if #stack>0 then return false end
        local m=menu()
        if not m then log('equip: no pause menu for the region page'); return false end
        local e={region=id,same=true,rows=rows}
        local grid=id~='custom' and not sb_list_shown() -- SB's grid under it: its list frame drawn open (sb_frame).
        if not first(e) then return false end
        cam_said=nil -- The camera's refusal is logged again on this page.
        -- Our list stands in for SB's ListView (closet/equip/region_list.lua INTO, TITLE).
        -- Coming soon pages (Torso, Arms, Hips, Legs, Body) open the same list frame with no
        -- item rows: Text_Message carries the coming soon line (SB's empty-list pattern).
        if EquipPage.COMING[id] then rows={} end
        if not region.open(id,rows or region_rows(id),m,sb_view(m),nil,region_label(e)) then
            put_back(e)
            shown_sig=nil
            return false
        end
        counted=drain()
        stack[#stack+1]=e
        if grid then sb_event=nil; e.frame=true; pcall(sb_frame,true,id) end -- SB's events from before ours dropped.
        self.hold(1)
        -- The Head page frames her head (Schizo 1 Dec 2026); its close puts the zoom from before back.
        if id=='head' and cam.frame then cam.frame(true) end
        -- Game check of 4 Dec 2026: the Presets page opened on a slot's close-up. SB's list camera set FUN_141dbeed0
        -- writes TargetSplineProgress and LastSplineProgress (+0x810, +0x814) to 0 or 1 by the slot and re-poses at
        -- once (FUN_1424c5380) [V Ghidra 4 Dec 2026]. A click opens the page with no focus change, so the tile's top
        -- view never ran. Her whole body again after the open, on every path.
        -- Game check of c4964a5b: SB moved its camera after the top view was reached; it holds there (closet/equip/
        -- camera.lua's TOP_HOLD) and the probe names the mover. Another page releases the hold.
        if id=='presets' and cam.top_view then
            cam.top_view()
            if cam.probe then pcall(cam.probe,'presets open') end
        elseif cam.top_view then cam.top_view(false) end
        return true
    end
    local function on_region() local top=stack[#stack]; return top and top.region or nil end
    local probed=nil -- The Head page row the camera's probe last logged.
    -- The Custom list alone on the stack: SB's list frame, tab strip and hint bar show, as on SB's own list.
    local function custom_only() return #stack==1 and stack[1].region=='custom' end
    -- The top hold handed to pause_top on a change: on while the closet's sort is on (SB's sort presses then reach
    -- only Lua, counted natively); without it (an older DLL, the hold off) the sort follows SB's SortIndex instead.
    local function top(on)
        if on==top_on then return end
        top_on=on
        local got,why=nil,'no pause_top'
        if o.pause_top then got,why=o.pause_top(on) end
        top_ok=on and got=='set'
        -- Game log 05:58:55-57: a press counted before the hold (or the one that opened Custom) stepped Custom to Stock
        -- 1.5 s later with no key pressed. A count kept from before is read and dropped here.
        if top_ok then
            top_at=clock()
            if o.top_presses then o.top_presses() end
        end
        if on and not top_ok and not said_top then
            said_top=true
            log('equip: the sort hold is off ('..tostring(got or why)..'): the closet sort follows SB\'s sort')
        end
    end
    -- The Custom sort: the custom outfits in the closet's own list over SB's hidden one (SB's list and its indices
    -- stay as SB has them, so no Confirm, click or index of SB's reaches an SB item from these rows); hold 1.
    -- On SB's Earring list the custom rows are the CNS earrings, in EarringL; with none installed the cycle stays
    -- SB's own (no Custom, no Stock).
    local function open_custom()
        -- (game check of ffff77e3: SB's 'Unequip' (Space) on Custom rows): on the Custom list Space is our select
        -- (region_select: our outfit on or off, display only); SB's Confirm, its state 2 handler FUN_141db7110 that
        -- equips or unequips the selected row of SB's hidden list (its worn suit when the list opened on it) [V Ghidra
        -- 26123051: bound at state 2's entry +0x28 by FUN_141db0f80, LEA at 0x141db1259; it calls FUN_141dcbd40 with
        -- the list's selected index (0x141db7164), the function that reads 'BodySuitUnEquip' (0x145c2b610)], is kept
        -- from SB by hold 1.
        -- Without the native hold (an older DLL, a slot that would not swap, a fault: SB gets every action) the list
        -- does not open, so no press of ours can reach SB's worn suit.
        if not pace.held then
            why('custom no hold',"the Custom sort needs the native hold (SB's Confirm on its hidden worn row): "..
                "SB's own sorts stay")
            return false
        end
        local rows={}
        local slot=(Rows.SLOTS[sort_kind] or EMPTY)[1] or 'FullOutfit'
        for _,r in ipairs(o.custom_rows and o.custom_rows(sort_kind) or {}) do
            r.slot=r.slot or slot
            r.fav=r.fit~=nil and o.presets.is_fav(r.fit) or nil -- Its star (the Nano Suit list's favourites).
            rows[#rows+1]=r
        end
        if sort_kind=='earring' and #rows==0 then
            why('no custom earrings',"no CNS earring installed: the Earring list keeps SB's own sorts")
            return false
        end
        -- Measured in game ('sort 12.0' as the Custom list opened): the open's parts in laps of their
        -- own in the slow pass line (s_rows the rows, s_menu the menu found, s_open our list made and filled).
        lap('s_rows')
        -- Game check of 9c3b2088: no 'Sort: Stock' row (it drew as an outfit row with a hanger glyph); the
        -- 'Sort: Custom' hint steps to Stock (Triangle, F, a click on it).
        local m=drawn_menu()
        pinned=m and {m=m,full=full(m)} or nil
        lap('s_menu')
        local opened=open_region('custom',rows)
        lap('s_open')
        if not opened then pinned=nil; return false end
        if not said_custom then -- One line a Lua load: what the Custom open left on screen.
            said_custom=true
            local hid={}
            for _,h in ipairs(stack[#stack].hid or {}) do
                hid[#hid+1]=U.valid(h.w) and U.text(h.w:GetFName()) or h.full
            end
            log(("equip: Custom sort open: %d rows, our list %s, SB's list %s; hid %s; %s"):format(#rows,
                region.shown() and 'shown' or 'not shown',
                (function() local lv=sb_view(); return lv and lv:IsVisible() end)() and 'visible' or 'hidden',
                table.concat(hid,', '),region.info and region.info() or 'no info'))
        end
        return true
    end
    sort_off=function()
        sort=nil
        sort_seen={}
        if sort_last~=nil then sort_seen[sort_last]=true end
        list.refresh()
        top(false)
    end
    -- One step of the closet's sort after SB's own: Custom (SB's cycle wrapped), then Stock, then SB's own again.
    -- cause: what stepped it (logged once a cause, with the sort it left).
    local function sort_step(cause)
        kept=nil -- A sort chosen on the list: the one kept from before is old.
        why('step '..tostring(sort)..' '..cause,("closet sort step from %s: %s"):format(sort or "SB's",cause))
        if sort==nil then
            if not open_custom() then return end
            sort='custom'
            top(true)
        elseif sort=='custom' then
            local e=stack[#stack]
            if e and e.region=='custom' then
                popped(e,'sort step to Stock ('..cause..')')
                table.remove(stack); region.close(); put_back(e); ended(e); focus_sb(e)
            end
            sort='stock'
            list.refresh()
            top(true)
        else sort_off() end
    end
    -- The closet sort its list closed with, again at that list's next open (kept): Custom opens the Custom list,
    -- Stock filters SB's rows; the top hold on as at a sort step.
    local function sort_again()
        local k=kept
        kept=nil
        log(("equip: closet sort back at the list's open: %s (kept since the list closed)"):format(k.sort))
        if k.sort=='custom' then
            if not open_custom() then return end
        else list.refresh() end
        sort=k.sort
        top(true)
    end
    -- The TextBlocks of SB's WB_Equip_Inven by full name ({w, text}); its ListView's entries are not walked (a
    -- ListView has no panel children). A widget of SB's own inside it (a UserWidget: no panel children, its own
    -- WidgetTree) is walked through its tree: the game check of 28aab25a showed SB's label unchanged with no line. nil
    -- when the tree does not read (its error logged once).
    local function inven_texts()
        local ok,out=pcall(function()
            local inven=U.valid(menu().WB_Equip_Set.WB_Equip_Inven)
            local cls=U.find(TEXT)
            local out,seen={},0
            local function go(v)
                v=U.valid(v)
                if not v or seen>=WALK_CAP then return end
                seen=seen+1
                if v:IsA(cls) then out[full(v)]={w=v,text=U.text(v:GetText())}; return end
                local n=0
                pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
                for i=0,n-1 do go(v:GetChildAt(i)) end
                local tree=nil
                pcall(function() tree=U.valid(U.valid(v.WidgetTree).RootWidget) end)
                if tree then go(tree) end
            end
            go(U.valid(inven.WidgetTree).RootWidget)
            return out
        end)
        if not ok then why('texts',"SB's list texts not read: "..tostring(out)) end
        return ok and out or nil
    end
    -- Keeps each text's first value at SortIndex v (texts_by).
    local function keep_texts(now,v)
        for k,x in pairs(now or {}) do
            texts_by[k]=texts_by[k] or {}
            if texts_by[k][v]==nil then texts_by[k][v]=x.text end
        end
    end
    -- After SB's own sort step to SortIndex v: the one text that changed since the last read is SB's sort label
    -- (logged once). With more than one: the label learned on an earlier step, else the one text back at the value
    -- it had when SortIndex was v before (a sort label returns to its text when SB's cycle wraps).
    local function learn_label(v)
        local now=inven_texts()
        if now and texts_at then
            local changed={}
            for k,x in pairs(now) do
                if texts_at[k] and texts_at[k].text~=x.text then
                    changed[#changed+1]={w=x.w,full=k,was=texts_at[k].text,text=x.text}
                end
            end
            table.sort(changed,function(a,b) return a.full<b.full end)
            local c=#changed==1 and {changed[1]} or nil
            if not c and #changed>1 and label then
                local known={}
                for _,l in ipairs(label) do known[l.full]=true end
                for _,x in ipairs(changed) do if known[x.full] then c=c or {}; c[#c+1]=x end end
            end
            if not c and #changed>1 then
                local same=true
                for _,x in ipairs(changed) do
                    if x.was~=changed[1].was or x.text~=changed[1].text then same=false end
                end
                if same then c=changed end
            end
            if not c and #changed>1 then
                local back={}
                for _,x in ipairs(changed) do
                    if texts_by[x.full] and texts_by[x.full][v]==x.text then back[#back+1]=x end
                end
                if #back==1 then c=back end
            end
            if c then
                local fulls={}
                for i,x in ipairs(c) do fulls[i]=x.full end
                if not (label and table.concat(fulls,'|')==label.key) then
                    label={key=table.concat(fulls,'|')}
                    for i,x in ipairs(c) do label[i]={w=x.w,full=x.full} end
                end
                why('label found',("SB's sort label: %s ('%s' to '%s')"):format(table.concat(fulls,', '),
                    tostring(c[1].was),tostring(c[1].text)))
            elseif not said_label then
                said_label=true
                local all={}
                for i,x in ipairs(changed) do
                    all[i]=("%s ('%s' to '%s')"):format(x.full,tostring(x.was),tostring(x.text))
                end
                log(("equip: SB's sort step changed %d texts of its list: the sort label not found%s"):format(
                    #changed,#all>0 and ': '..table.concat(all,', ') or ''))
            end
        end
        texts_at=now
        keep_texts(now,v)
    end
    -- Each of SB's sort labels shows text (a closet sort's name); nil: SB's own text back (when ours still shows).
    -- Measured in game (f_label 1.4-2.0 KB a pass under a closet sort): a label is ours by its address each frame,
    -- by its full name at most once an EquipPage.LABEL_NAMED s (another object at a freed one's address shows then).
    function pace.label_ok(l,w)
        local got,at=pcall(U.address,w)
        at=got and at or nil
        local now=clock()
        if at~=nil and at==l.at and now<l.named_till then return true end
        local good=full(w)==l.full
        l.at,l.named_till=good and at or nil,now+EquipPage.LABEL_NAMED
        return good
    end
    local function label_show(text)
        -- Measured in game (f_label 1.0 KB a pass idle under a closet sort, two label texts read a frame): the same
        -- text on the same labels with no input for EquipPage.SENSE s (SB writes its label after its sort key) is
        -- checked once a List.QUIET s.
        local now=clock()
        if text~=nil and text==pace.lb_text and label==pace.lb_set and now-pace.sense.at>=EquipPage.SENSE
            and now<pace.lb_due then
            if not pace.lb_said then
                pace.lb_said=true
                log("equip: SB's sort label checked once a List.QUIET s with no input")
            end
            return
        end
        pace.lb_text,pace.lb_set,pace.lb_due=text,label,now+List.QUIET
        for _,l in ipairs(label or EMPTY) do
            local w=l.w
            -- SB's own text with none of ours to give back reads nothing (a full name a label a frame).
            if (text~=nil or l.sb~=nil) and U.valid(w) and pace.label_ok(l,w) then
                if text then
                    if not l.sb then l.sb=w:GetText() end
                    -- Again after SB's UpdateSort wrote it.
                    if U.text(w:GetText())~=text then w:SetText(FText(text)) end
                    l.ours=text
                elseif l.sb then
                    if U.text(w:GetText())==l.ours then w:SetText(l.sb) end
                    l.sb,l.ours=nil,nil
                end
            end
        end
    end
    -- SB's sort read on its Nano Suit list or Lily's Clothes (SB writes SortIndex at each sort
    -- [V Ghidra FUN_141dca650]): a value seen before in this cycle means SB's cycle wrapped: the Custom sort. Under
    -- the closet's sort a change is a step only without the top hold. Off those lists the closet's sort ends. A
    -- change of list kind drops a closet sort so the Nano Suit Custom list does not stay on Lily's Clothes. SB's
    -- own step also teaches the sort label (learn_label).
    local function sort_read(kind)
        -- The Nano Suit list, a comrade's Clothes or the Earring list (its CNS earrings, open_custom).
        local sorted=kind=='suit' or Comrades.is(kind) or kind=='earring'
        if not sorted and on_region()~='custom' then
            if sort then kept={kind=sort_kind,sort=sort}; sort_off() end
            if kept and kind~=nil then kept=nil end -- Another kind's list: SB's refill drops a mode it has not.
            if kept then kept.away=true end -- SB's grid: the closet sort waits for its list.
            -- An empty set kept (a new one each read off a list was garbage).
            if next(sort_seen)~=nil then sort_seen={}
            elseif not pace.off_said then
                pace.off_said=true
                log('equip: a read off a list keeps its empty sort set and read, no table made')
            end
            sort_last,sort_kind=nil,nil
            return
        end
        if kept and kept.kind~=kind then kept=nil end
        if sorted and sort_kind and sort_kind~=kind then
            if sort then sort_off() end
            sort_last,sort_seen=nil,{}
        end
        if sorted then sort_kind=kind end
        local v=list.sort_index and list.sort_index()
        if v==nil then
            if sorted and not said_sort then
                said_sort=true
                log("equip: SB's SortIndex does not read on the "
                    ..(kind=='suit' and "Nano Suit" or kind=='earring' and "Earring" or Comrades[kind].name.." Clothes")
                    .." list: the Triangle hint steps the closet's sort")
            end
            return
        end
        if sort_last==nil then
            sort_last,sort_seen,texts_by=v,{[v]=true},{}
            texts_at=inven_texts()
            keep_texts(texts_at,v)
            if kept and kept.away and not sort then sort_again() end
            return
        end
        if v==sort_last then return end
        kept=nil -- SB sorted its list: that sort is the one to keep now.
        local was=sort_last
        sort_last=v
        if not sort then learn_label(v) end
        if sort then sort_step('SortIndex '..was..' to '..v..(top_ok and ' under the top hold' or ''))
        elseif sort_seen[v] then sort_step('SortIndex '..was..' to '..v..', seen in this cycle')
        else sort_seen[v]=true end
    end
    -- Measured in game ('sort 9.0, region 5.0' in the 21 ms pass that opened the Custom sort; the 'region' lap was
    -- the rest of SB's list's read after the open): SB's list's sort read (lap 'sort'); true when it opened a page, whose
    -- pass then reads no more of SB's list (rules, hover, wear). One line a Lua load.
    -- Measured in game ('sort 12.0' with 'hints 3.0' in the 18 ms pass that opened the Custom list): the
    -- hint line of the new page waits for the next pass (pace.hints_wait).
    function pace.sort_opened(kind)
        sort_read(kind)
        lap('sort')
        if #stack==0 then return false end
        if not pace.opened_said then
            pace.opened_said=true
            log("equip: a sort step that opened a page ends its pass's list read there")
        end
        pace.hints_wait=true
        return true
    end
    -- Why the camera does nothing here, or nil on SB's list with no closet page.
    -- A region page alone (Head, Presets, ...): the camera works there too (Schizo 1 Dec 2026); a page over it not.
    local function region_view() return #stack==1 and stack[1].region~=nil and not custom_only() end
    -- The mouse read and off our region list's box (RegionList.AT): there the mouse moves the camera, a right press
    -- turns it (on the list a right click is back). No mouse read: false.
    local function off_list()
        local x,y=pace.pointer()
        local A=RegionList.AT
        return x~=nil and y~=nil and not (x>=A.x and x<A.x+A.w and y>=A.y and y<A.y+A.h)
    end
    local function cam_where()
        if framing or region_view() then return nil end
        if stack[1] and stack[1].region and not custom_only() then return 'camera: not on a closet page' end
        -- SB's Exterior grid, one of its lists or the Custom list in SB's list.
        if (#stack==0 or custom_only()) and not salon.shown() then return nil end
        return "camera: only on SB's Equipment page"
    end
    -- true when the camera does nothing here (its reason logged once).
    local function refused()
        local why=cam_where()
        if not why then return false end
        if why~=cam_said then cam_said=why; log(why) end
        return true
    end
    -- The camera's mode handed to the hold: 1 on (every SB action held: R3 is SB's favourite, Triangle its sort,
    -- Square its stats, Confirm its equip [V Ghidra FUN_141db0f80 state 2 handlers]; Lua takes Back), 0 off. Its keys
    -- show in the hint line (camera_hints), never as a notice.
    -- SB's right stick turn and zoom paused natively while the camera mode is on (our camera turns, zooms and pans
    -- with it then: closet/equip/camera.lua).
    local function sticks(on)
        if on==sticks_on then return end
        sticks_on=on
        if o.pause_sticks then o.pause_sticks(on) end
    end
    -- SB's right stick paused in the camera mode and on a region page (our view turns and zooms there: cam.tick's view).
    -- press: a press left the mode (B, Esc, C, L3, a click on Leave). The hold stays 1 for DROP s, as after a page's
    -- Back (ended): SB's Cancel of that same press, read after ours in the frame, never reaches SB's page (game check
    -- of 7ad8692d: B in the camera mode on SB's top screen closed the pause menu; the mode was left with hold 0 at once).
    local function sync(press)
        local m=cam.mode()==true
        sticks(m or region_view() or framing~=nil)
        if m==cam_on then return end
        cam_on=m
        if press and not m then
            release_at=clock()+EquipPage.DROP
            why('cam leave','the camera mode left by a press: hold 1 for '..EquipPage.DROP..
                " s, so SB's Cancel of that press stays held")
        end
        self.hold((m or #stack>0) and 1 or 0)
    end
    -- The hint line (closet/equip/hints.lua) in reading order, or nil: in camera mode its keys, else the key that turns
    -- it on, where the camera works (no closet page, no salon); the pad's glyphs while SB reads a pad (o.pad_device),
    -- else the keyboard's words (closet keys of main/keys.lua). A hint with an id is the mouse's way to its word
    -- (self.click: camera, light, bright, reset, leave); the drags and the wheel move the view.
    -- (per-frame garbage): the camera's hints are made once a words table, device and mode (pace.cam), the
    -- line handed out is one table kept (pace.line) that the frame's other hints are added to.
    function pace.camera_items(h,pad) -- A field of pace, not a local: the page's function is at Lua's 200 locals.
        if pad then
            if not cam_on then return {{h.camera,'UI_LeftThumbstick',id='camera'}} end
            -- In an order that fills two rows (closet/equip/hints_test.lua the_busiest_lines_take_the_fewest_rows).
            -- Schizo 3 Dec 2026: the right stick turns and zooms, LT held + the right stick pans and raises.
            -- Review of 3e1797be: Brightness is the short label (Hints.layout S2). Without it fi, pl and ru took three rows.
            -- Game check of 31ad7ca8 (Schizo: 'there should still be an onscreen indicator ... that L3 leaves'): Leave
            -- shows L3 beside Circle.
            -- With L3 on Leave it, no and sv took three rows: Light moves second (the only order of the old one with
            -- three hints moved that keeps two rows in every language).
            return {{h.bright_hold,'UI_FaceButton_Left',id='bright',short=h.bright},
                {h.light,'UI_DPad_Right',id='light'},
                {h.rotate..'/'..h.zoom,'UI_RightThumbstick'},
                {h.move,'UI_FaceButton_Left','UI_RightThumbstick'},
                {h.pan,'UI_LeftTrigger','UI_RightThumbstick'},
                {h.reset,'UI_RightThumbstick',id='reset'},{h.leave,'Negative','UI_LeftThumbstick',id='leave'}}
        end
        -- A one-key hint draws SB's square key icon (closet/equip/hints.lua's key); a hint of several keys is their
        -- words with no glyph (one Move light hint; Shift + right drag moves the light too, not hinted).
        if not cam_on then return {{h.camera,'None',key='C',id='camera'}} end
        return {{'Shift+I J K L  '..h.pan,'None'},{'Shift+U O  '..h.bright,'None',id='bright'},
            {'Left Right PgUp PgDn  '..h.move,'None'},{h.light,'None',key='V',id='light'},
            {h.reset,'None',key='BackSpace',text='Backspace',id='reset'},{h.leave,'None',key='C',id='leave'}}
    end
    local function camera_hints()
        if cam_where() then return nil end
        local t=(o.words and o.words() or {}).closet
        local h=t and t.equip and t.equip.hints
        if not h then return nil end
        local pad=(o.pad_device and o.pad_device()) and true or false
        local c=pace.cam
        if not (c and c.h==h and c.pad==pad and c.on==cam_on) then
            c={h=h,pad=pad,on=cam_on,items=pace.camera_items(h,pad)}
            pace.cam=c
        end
        local line=pace.line
        if not line then line={}; pace.line=line end
        for i=#line,1,-1 do line[i]=nil end
        for i,x in ipairs(c.items) do line[i]=x end
        return line
    end
    -- The hint line shown: reading order to the hints' right-to-left slots.
    local function show_hints(list)
        local out=nil
        if list then
            out=pace.out
            if not out then out={}; pace.out=out end
            for i=#out,1,-1 do out[i]=nil end
            for i=#list,1,-1 do out[#out+1]=list[i] end
        end
        lap('f_line')
        if out and not pace.ok(2) then return end -- A first show: the hints wait their frame.
        if pace.hints_wait then -- A pass that opened a page shows its hints at the next pass.
            pace.hints_wait=nil
            if not pace.hints_said then
                pace.hints_said=true
                log('equip: the hints of a page a sort step opened show at the next pass')
            end
            return
        end
        -- Measured in game (hints 0.3 KB a pass idle on the top screen): still with no input for EquipPage.SENSE s.
        local ok,e=pcall(hints.show,out,clock()-pace.sense.at>=EquipPage.SENSE)
        lap('hints')
        if not ok then log('equip: hints: '..tostring(e)) end
    end
    -- press: B, Esc or a click on Leave (sync's DROP); nil: a page or the salon came.
    local function leave(press)
        if cam.mode() then cam.toggle() end
        sync(press)
        return true
    end
    -- A camera word of the keys, or a camera-mode word (back leaves, the Right and Left arrows move the light around
    -- her); nil: not one.
    local function cam_word(word)
        if CAM_WORDS[word] then
            if refused() then return true end
            if word=='cam_mode' then cam.toggle(); sync(true) else cam.word(word) end
            return true
        end
        if not cam_on then return nil end
        if word=='back' then return leave(true) end
        -- Left and Right no longer step the light presets (note 36): they move the light around her (its hint shows
        -- them). V and the D-pad Right step the presets.
        if word=='right' or word=='left' then cam.word(word=='right' and 'light_right' or 'light_left'); return true end
        return nil
    end
    -- The worn choices with a region row: a piece or None in its slot; a header or the Shape row: the worn look; a
    -- preset row: what wearing it puts on.
    local function region_look(row)
        local w=worn()
        if on_region()=='custom' then return row and row.fit and with(w,row,sort_kind or 'suit') or w end
        if row and row.preset then return o.presets.choices(row.preset) or w end
        if row and row.slot and (row.fit or row.none) then return model.choose(w,row.slot,row.fit) end
        return w
    end
    -- Measured in game (a click on the VIP Guard row, never hovered, wore it in 161 ms, 'loads 142'): a
    -- Select or a click on a row whose assets are not in memory (studio.warmed: a row never rested on, or its warm-up
    -- still running) asks them first, as the rested row's studio wear does (studio.warm: SB's async LoadAsset, one load
    -- a frame past its wait). pace.due keeps the wear {fit, go, where}: the frames between two list reads step the warm
    -- (pace.due_step), the frame after the one that found every asset in wears (go), on the page or list it was asked
    -- on (where). The last Select wins. true: the wear waits. One line a Lua load.
    function pace.where() return stack[#stack] or cur and cur.kind or nil end
    function pace.cold(fit,go)
        pace.due=nil
        if not (fit and studio.warm and studio.warmed) or studio.warmed(fit) then return false end
        pace.due={fit=fit,go=go,where=pace.where()}
        if not pace.cold_said then
            pace.cold_said=true
            log('equip: a Select or a click on a row whose assets are not in memory asks them first, worn at a '..
                'later pass')
        end
        return true
    end
    function pace.due_step()
        local d=pace.due
        if d.where~=pace.where() then pace.due=nil; return end -- Another page or list: no wear.
        if d.ready then pace.due=nil; return d.go() end
        local fine,done=pcall(studio.warm,d.fit)
        if not fine or done then d.ready=true end
    end
    -- Select on the region page's row under the cursor (at: a click's row): a piece or None worn, the Shape row
    -- opens its page. warm: its assets are in (pace.cold's wear).
    local function region_select(at,warm)
        local row=at or region.selected()
        if not row or row.header then return true end
        pace.due=nil -- The last Select wins.
        if row.action=='shape' then return open(function() pm.open_shape() end) end
        if row.action=='save' then -- Save current look: saved, then its name page over the Presets list.
            local n,why=o.presets.save(nil)
            if not n then log('equip: no preset saved: '..tostring(why)); return true end
            return open(function() pm.open_name(n) end,'preset:'..n)
        end
        if row.preset then local n=row.preset; return open(function() pm.open_preset(n) end,row.id) end
        -- Custom sort: Space on a worn custom outfit takes it off, like stock Unequip (note 38).
        -- Hover only previews (studio.show in the tick). Equiped follows closet.choices, not the highlight (note 37).
        if custom_only() and row.fit then
            local worn_on=false
            for _,x in ipairs(worn()) do if x.fit==row.fit then worn_on=true; break end end
            if worn_on then
                local c=without(worn(),sort_kind or 'suit')
                if #c==0 then o.closet.off() else o.closet.wear(c) end
                if region.mark then region.mark(row.slot,nil) end
                log('equip: took custom '..tostring(row.fit)..' off')
                return true
            end
        end
        if not warm and pace.cold(row.fit,function() return region_select(row,true) end) then return true end
        local c=region_look(row)
        if #c==0 then o.closet.off() else o.closet.wear(c) end
        if region.mark then region.mark(row.slot,row.fit) end -- Equiped on the slot's rows now.
        pace.rested(on_region(),row.id,nil)
        if custom_only() and row.fit then log('equip: wore custom '..tostring(row.fit)) end
        return true
    end
    -- Every page closed with no refill (forget, stop): what each entry hid back, top first.
    local function drop(cause)
        pinned=nil
        if #stack==0 then return end
        if kit then pcall(kit.show,false) end
        while #stack>0 do
            local e=table.remove(stack)
            popped(e,cause)
            if e.region then pcall(region.close) end
            if e.region=='head' and cam.frame then pcall(cam.frame,false) end
            put_back(e)
        end
        asked=0
    end
    -- A page's answer after a press: back, close (every level), the name page or a Yes/No page on top.
    local function run_todo()
        local t=todo
        todo=nil
        if not t then return end
        if t[1]=='back' then back()
        elseif t[1]=='close' then while #stack>0 do back() end
        elseif t[1]=='name' then open(function() pm.open_name(t[2]) end,pm.pressed())
        elseif t[1]=='confirm' then open(function() pm.open_confirm(t[2]) end,pm.pressed()) end
    end
    -- The direction held now for a slider's repeat: the keys (nav_held: 4 left, 8 right
    -- [R closet/native.lua coop_nav]), the D-pad (h, coop_held: 1 Left alone, 3 Right alone) or the left stick's x
    -- past half (pad_levels' fifth).
    local function held_dir(h)
        local n=o.nav_held and o.nav_held() or 0
        local x=0
        if o.pad_levels then x=select(5,o.pad_levels()) or 0 end
        if (n//4)%2==1 or h==1 or x<-0.5 then return 'left' end
        if (n//8)%2==1 or h==3 or x>0.5 then return 'right' end
        return nil
    end
    local function nav(word)
        kit.nav(word,clock())
        if not gone() then run_todo() end
        return true
    end
    -- A left click on the page: the row under the mouse pressed (the kit's hit test), then what its answer asked.
    local function page_click()
        kit.click(clock())
        if not gone() then run_todo() end
        return true
    end

    -- now: a click's read, else the cursor's read now. warm: its assets are in (pace.cold's wear).
    local function select(now,warm)
        now=now or read(cur and cur.kind)
        local row=now.row
        if not row then return false end
        pace.due=nil -- The last Select wins.
        if row.action=='make_thumbs' then
            local good,line=o.thumbs.run(false,nil,true) -- menu: the run skips the SBO menu's wait.
            bulk=bulk or good==true
            log('equip: '..tostring(line))
        elseif row.action=='sort' then -- The Sort row: the mouse's way into Custom and out of Stock.
            sort_step("SB's list's Sort row")
        elseif row.action=='clear_thumbs' then open(function() pm.open_confirm('clear') end,row.id)
        elseif row.action=='reset' then open(function() pm.open_confirm('reset') end,row.id)
        elseif row.fit then
            -- A comrade's outfit is its closet choice on the studio (studio.comrade_wear), never worn on EVE. Select
            -- on the worn one takes it off: SB's own back.
            -- Review of 4e698520: on EVE's lists our worn row's bar says Unequip; Select on it takes it off, as
            -- on the Custom page (region_select, note 38).
            local on=false
            if now.target==list and not Comrades.is(now.kind) then
                for _,x in ipairs(worn()) do on=on or x.fit==row.fit end
            end
            -- A row whose assets are not in memory asks them first (pace.cold), worn at a later pass.
            if not (warm or on or Comrades.is(now.kind)) and pace.cold(row.fit,function() return select(now,true) end) then
                return true
            end
            if Comrades.is(now.kind) then
                studio.comrade_wear(now.kind,studio.comrade_worn(now.kind)~=row.fit and row.fit or nil)
            elseif on then
                local c=without(worn(),now.kind)
                if #c==0 then o.closet.off() else o.closet.wear(c) end
                log('equip: took '..tostring(row.fit)..' off on the '..tostring(now.kind)..' list')
            else o.closet.wear(with(worn(),row,now.kind)) end
            mark_worn(now.target,now.kind)
            pace.rested(now.kind,row.id,now.i)
        else return false end
        return true
    end
    local function fav()
        local row=cur and cur.target==list and cur.row
        if not (row and row.fit and row.id:find('^custom:')) then return false end
        o.presets.fav(row.fit)
        list.mark('bFavorites',function(r) return r.fit~=nil and o.presets.is_fav(r.fit) end)
        return true
    end
    -- The picture word on our list row: a custom outfit's picture; told.
    -- SB's top Equipment screen: no closet page, no SB list, no salon, not the camera mode.
    local function top_screen()
        return up and #stack==0 and o.pause_page()==1 and not salon.shown() and not sb_list_shown() and not cam_on
    end
    -- Save preset (Schizo, 1 Dec 2026): EVE's whole look as a new preset, as the Presets page's Save current look
    -- (presets.save); presets still live only on the Presets page. On the top screen only. Its hint then reads
    -- '<preset> saved' for SAVED s.
    local function save_preset(how)
        if not top_screen() then return false end
        local n,why=o.presets.save(nil)
        if not n then log('equip: no preset saved: '..tostring(why)); return true end
        saved={n=n,at=clock()}
        log('equip: Save preset by '..how..': preset '..n..' saved')
        return true
    end
    -- The Save preset hint on the top screen, or nil: SB's View glyph on a pad (UI_SpecialLeft), N's key icon on the
    -- keyboard; clickable.
    local function save_hint()
        if not top_screen() then return nil end
        local t=(o.words and o.words() or {}).closet
        local h=t and t.equip and t.equip.hints
        if not (h and h.save_preset) then return nil end
        local label,base=h.save_preset,nil
        if saved and clock()-saved.at<EquipPage.SAVED then
            -- Game check of 35f4859c: presets.list() asks dress.installed of every preset's fits, a synchronous load
            -- of each mesh not read yet (760 ms on the first save). presets.save(nil) makes a preset with no name.
            label=h.preset_saved:format(t.presets.name:format(saved.n))
            base=h.save_preset -- The message in place of its label: no row more (closet/equip/hints.lua).
        end
        -- The same hint table while its label, base and device stay (a new one a frame was garbage).
        local pad=(o.pad_device and o.pad_device()) and true or false
        local k=pace.save_hint
        if k and k[1]==label and k.base==base and pace.save_pad==pad then return k end
        if pad then k={label,'UI_SpecialLeft',id='save_preset',base=base}
        else k={label,'None',key='N',id='save_preset',base=base} end
        pace.save_hint,pace.save_pad=k,pad
        return k
    end
    -- A row with options to open: our custom outfit or pack row (fit), not a base-game row (a stock row: display; SB's
    -- own rows are nil). Game check of 28aab25a: in Stock the Colour & options hint showed on base-game suit rows.
    local function has_options(row) return row~=nil and row.fit~=nil and not row.display end
    -- A region page's pack piece (a slot and a fit): not None, a preset row or an action row.
    local function region_options(row) return has_options(row) and row.slot~=nil and not row.preset end
    -- The hair under the salon's cursor with a Colour and options page (Schizo 1 Dec 2026: parts on every hair): our
    -- tile's row (a pack or a stock hair), or SB's own tile as its stock hair fit by its ItemAlias ('SB.<alias>', else
    -- the stock hair whose Alias it is). nil: no hair fit.
    -- Measured in game (asked each frame by the hints, a walk of every pack on a miss): the answer kept for the read
    -- (cur) and the catalogue (Fits.PACKS) it was made on.
    local function salon_row()
        if not (cur and cur.target==salon) then return nil end
        if cur.row then return cur.row.fit~=nil and cur.row or nil end
        local k=pace.salon_row
        if k and k.cur==cur and k.packs==Fits.PACKS then return k.row end
        local ok,alias=pcall(function() return U.text(cur.tile.ItemAlias) end)
        local row=nil
        if ok and alias then
            if Fits.get('SB.'..alias) then row={id='stock:SB.'..alias,fit='SB.'..alias}
            else
                local ids={}
                for id,f in pairs(Fits.PACKS or {}) do if f.Slot=='Hair' and f.Alias==alias then ids[#ids+1]=id end end
                table.sort(ids)
                row=ids[1] and {id='stock:'..ids[1],fit=ids[1]} or nil
            end
        end
        pace.salon_row={cur=cur,packs=Fits.PACKS,row=row}
        return row
    end
    -- Make preview (Schizo 1 Dec 2026): the row of ours under the cursor that can take a picture: a custom or pack row
    -- of SB's lists (the Nano Suit list, Lily's), our pack tile in the Hair Salon, a piece of a region page or a row of
    -- the Custom list; nil elsewhere (a closet page, the camera mode, SB's rows, stock rows).
    -- Measured in game (f_line 12.2 KB a pass on the Custom list): seen, the hint line's ask, takes the region
    -- list's row as its last read saw it (region.seen) instead of reading the list again each frame.
    local function preview_row(seen)
        if cam_on or framing then return nil end
        if region_view() then local r=(seen and region.seen or region.selected)(); return region_options(r) and r or nil end
        if custom_only() then local r=(seen and region.seen or region.selected)(); return has_options(r) and r or nil end
        if #stack>0 or not cur then return nil end
        if (cur.target==list or cur.target==salon) and has_options(cur.row) then return cur.row end
        return nil
    end
    local snapped=nil -- {at, name|nil}: the last Make preview (no name: it failed), told in its hint for SAVED s.
    -- Make preview's guide square: centred on her head on the Head page and in the Hair Salon, on her body on
    -- the other lists, from the studio's Mesh_Body (cam.body) projected as the crop is (thumbs.spot), clamped on the
    -- screen (FrameGuide.place); FrameGuide.BOX when her place does not read. The centre logged once an open.
    local function guide_box()
        local Guide=require('closet.equip.frame_guide')
        local head=(region_view() and stack[1].region=='head') or (#stack==0 and cur~=nil and cur.target==salon)
        local part=head and 'head' or 'full'
        local mesh=cam.body and cam.body()
        local spot,why=nil,'no studio body'
        if mesh and o.thumbs and o.thumbs.spot then spot,why=o.thumbs.spot(mesh,part) end
        if not spot then
            log('equip: Make preview guide at its fixed place ('..tostring(why)..')')
            return Guide.BOX
        end
        local box=Guide.place(spot.x,spot.y,spot.half)
        log(('equip: Make preview guide on her %s: centre %.0f %.0f, box %d %d %d'):format(part,spot.x,spot.y,box.x,
            box.y,box.s))
        return box
    end
    -- The framing mode's end (a picture taken or Back): the guide goes, the hold back to the page's. why logged (Back:
    -- cancelled); Take picture logs its answer instead.
    local function frame_end(why)
        if not framing then return end
        if why then log('equip: Make preview of '..tostring(framing.fit)..' '..why) end
        framing=nil
        pcall(guide.hide)
        if o.thumbs and o.thumbs.cool then pcall(o.thumbs.cool) end -- The warm capture make did not take.
        self.hold(#stack>0 and 1 or 0)
    end
    -- Make preview (P, the pad's View held, a click on its hint): the framing mode on the row under the cursor, its
    -- guide (closet/equip/frame_guide.lua) over the studio; the camera free (mouse, keys, pad), every SB action held.
    -- false: no row of ours to picture.
    local function frame_start()
        local row=preview_row()
        if not row then return false end
        local m=host()
        local box=m and guide_box()
        if not (m and guide.show(m,box)) then return true end
        framing={fit=row.fit,box=box}
        self.hold(1)
        log('equip: Make preview of '..row.fit..': framing')
        -- The capture of the picture warms up while the guide shows (closet/thumbs.lua's warm).
        if o.thumbs and o.thumbs.warm then
            local ran,good,why=pcall(o.thumbs.warm,cam.shot())
            if not (ran and good) then log('equip: Make preview warm-up not started: '..tostring(ran and why or good)) end
        end
        return true
    end
    -- Take picture (Enter, Space, the pad's A, a click on its hint): the guide's square from the studio camera into the
    -- row's square icon (thumbs.make). The framing mode ends at once either way.
    local function frame_snap()
        local fit=framing.fit
        -- Its answer, once thumbs.make wrote the square (a few ticks after the capture) or failed: every row of
        -- its fit shows it (o.made), told in the Make preview hint for SAVED s, as Save preset (game check of
        -- 8ed5d184: a chat line over the list). Taken or failed logged once, here (game check of ffff77e3: taken
        -- was logged on the press, before the picture was written).
        local function answer(good,why)
            if not good then
                log('equip: Make preview of '..fit..' failed: '..tostring(why))
                snapped={at=clock()}
                return
            end
            log('equip: Make preview of '..fit..' taken')
            local tex=o.made and o.made(fit) or nil
            -- (game check of f629afd4: after Take picture on the Earrings Custom list the row's name was blank 1
            -- to 3 s): a region page or the Custom list was opened again on its row, a new list whose first draws show
            -- the selected row without its name. Its rows of fit take the new icon in place (region.reicon, as
            -- list.reicon for): the list, its selection and the name on the selected entry stay.: the new
            -- picture's texture (o.made's answer) goes on its drawn entries at once.
            if region_view() or custom_only() then
                log(('equip: Make preview of %s: icon read again on %d row(s) of the region page, no reopen')
                    :format(fit,region.reicon(fit,tex)))
            end
            snapped={at=clock(),name=Fits.get(fit) and Fits.get(fit).Outfit or fit}
        end
        pcall(guide.hide) -- The guide out of the picture.
        local ran,good,why=pcall(o.thumbs.make,fit,cam.shot(),framing.box,answer)
        frame_end()
        if not (ran and good) then answer(false,ran and why or good) end
        return true
    end
    -- A word in the framing mode: select takes the picture, back cancels, the rest is taken and does nothing (the
    -- camera's keys reach it before).
    local function frame_word(word)
        if word=='select' then return frame_snap() end
        if word=='back' then frame_end('cancelled') end
        return true
    end
    -- The Colour key on our list row: an outfit's Colour and options page (the preview look: worn with it); else
    -- nothing of ours (SB's rows and the stock rows: no page, as no hint).
    local function colour()
        -- A pack piece of a region page (Head's face and head pieces): its Colour and options page over the page, the
        -- piece worn with the look on the studio; back opens the region page again on that row.
        if region_view() then
            local row=region.selected()
            if not region_options(row) then return false end
            local fit,look=row.fit,region_look(row)
            return open(function() pm.open_outfit(fit,look) end,row.id,nil,
                function() if not pace.on(fit) then region_select(row,true) end end)
        end
        if custom_only() then -- A custom outfit row of the Custom list: its Colour and options page over it.
            local row=region.selected()
            if not (row and row.fit) then return false end
            local fit,look=row.fit,with(worn(),row,sort_kind or 'suit')
            -- Select on a worn Custom row takes it off: Apply wears only one not worn.
            return open(function() pm.open_outfit(fit,look) end,row.id,true,
                function() if not pace.on(fit) then region_select(row,true) end end)
        end
        -- Any hair tile in the Hair Salon (salon_row): its options page (Global colours on top, its hair options and
        -- parts), its parts read first (closet/head/parts.lua).
        if cur and cur.target==salon then
            local row=salon_row()
            if not row then return false end
            if o.read_parts then pcall(o.read_parts,row.fit) end
            local fit,look=row.fit,with(worn(),row,'hair')
            -- SB's own tile: its stock hair fit worn by the closet, so its options reach the world EVE.
            return open(function() pm.open_outfit(fit,look) end,row.id,true,function()
                if not pace.on(fit) then o.closet.wear(with(worn(),row,'hair')) end
                mark_worn(salon,'hair')
            end)
        end
        if not (cur and cur.target==list) then return false end
        local row=cur.row
        local who=Comrades.is(cur.kind) and cur.kind or nil
        local dressed=cur.kind=='suit' or who~=nil -- The Nano Suit list or a comrade's Clothes.
        -- A base-game suit row (SB's own, our stock row) in any sort, EVE's or a comrade's: the Global colours alone
        -- (its own palette), the studio keeps the preview (Schizo 30 Nov 2026: colours on base-game suits). An action
        -- row opens nothing.
        if dressed and (row==nil or row.display) then
            return open(function() pm.open_outfit(nil,nil,who) end,row and row.id or nil,true)
        end
        -- A pack or stock earring of SB's Earring list (CNS Ears packs, stock accessory controls): its options page,
        -- the earring worn with the look on the studio. SB's own row (no row of ours) has none.
        if cur.kind=='earring' and row and row.fit then
            local fit,look=row.fit,with(worn(),row,'earring')
            return open(function() pm.open_outfit(fit,look) end,row.id,true,function()
                if not pace.on(fit) then o.closet.wear(with(worn(),row,'earring')) end
                mark_worn(list,'earring')
            end)
        end
        if not (has_options(row) and dressed) then return false end
        -- A comrade's outfit's options page uses that outfit alone on the studio's comrade: never mixed into EVE's.
        local look=who and {{fit=row.fit}} or with(worn(),row,'suit')
        local fit=row.fit
        return open(function() pm.open_outfit(fit,look,who) end,row.id,true,function()
            if who then -- The comrade's closet choice, as Select makes it (never EVE's).
                if studio.comrade_worn(who)~=fit then studio.comrade_wear(who,fit) end
            elseif not pace.on(fit) then o.closet.wear(with(worn(),row,'suit')) end
            mark_worn(list,who or 'suit')
        end)
    end
    -- fit worn by EVE now (its options then show live: the options layer writes every worn outfit).
    function pace.on(fit)
        for _,x in ipairs(worn()) do if x.fit==fit then return true end end
        return false
    end
    -- Apply on the Colour & options page (Y, F, a click on its hint; game check of 7ad8692d: the salon's options were
    -- gone after Back, the hair not worn): the page closes as Back does, then its piece is worn with the options shown,
    -- as Select wears it (the kept look and coop-closet.txt as any wear), its worn mark on its row or tile. A piece
    -- already worn shows them live: the page only closes. nil: no Apply on the page on top (a Global colours page, the
    -- Shape, Presets and Yes/No pages). The Y press's SB sort count is dropped for DROP s (the Custom list under it).
    function pace.apply()
        local e=stack[#stack]
        if not (e and e.apply) then return nil end
        local wear=e.apply
        back()
        pace.top_drop=clock()+EquipPage.DROP
        wear()
        why('apply','Apply on a Colour & options page: the page closed, its piece worn with the options shown')
        return true
    end
    -- The Colour & options hint shows: no closet page, our Nano Suit row or hair tile with options under the cursor
    -- (colour() opens its page).
    local function can_colour(seen)
        if cam_on then return false end
        if region_view() then return region_options((seen and region.seen or region.selected)()) end
        if custom_only() then return has_options((seen and region.seen or region.selected)()) end
        if #stack>0 or not cur then return false end
        if cur.target==salon then return salon_row()~=nil end
        if cur.target~=list then return false end
        if cur.kind=='earring' then return cur.row~=nil and cur.row.fit~=nil end -- Pack and stock earrings.
        -- Base-game suit rows (SB's own, our stock row) open the Global colours; custom ones their page; action rows none.
        return (cur.kind=='suit' or Comrades.is(cur.kind)) and (cur.row==nil or cur.row.display or has_options(cur.row))
    end
    -- Our row or tile under the pad's and keys' cursor: the selection only (a cheap read, every frame).
    -- Measured in game (f_send 0.5 KB a pass on the idle Drone list): with no input for EquipPage.SENSE s the
    -- list keeps its last read of the selection (closet/equip/list.lua selected).
    local function ours()
        if salon.shown() then return salon.selected()~=nil end
        return cur~=nil and cur.kind~=nil and list.selected(clock()-pace.sense.at>=EquipPage.SENSE)~=nil
    end
    local function level()
        if asked~=0 then return asked end
        if clock()<release_at then return 1 end
        -- Our Exterior button: pick (SB's Confirm would open its Nano Suit list; its Cancel leaves the grid as from
        -- SB's own buttons).
        if #stack==0 and focus.id then return 3 end -- The frame's read (pass).
        return ours() and 3 or 0
    end
    -- On our Exterior button with no page: select opens its region; back is SB's (its Cancel passes the pick hold and
    -- leaves the grid, as from SB's own buttons); nil off it.
    local function on_button(word)
        local id=#stack==0 and buttons.focused and buttons.focused()
        if not id then return nil end
        if word=='select' then open_region(id); return true end
        if word=='back' then return false end
        return nil
    end
    -- The region page alone with a sort: its sort steps Default -> Favorites -> Default, the page filled again with
    -- the cursor on its row.
    local function region_sort()
        local e=region_view() and stack[1]
        if not (e and sortable(e.region)) then return false end
        -- The cursor's row kept across sorts: an empty Favorites list has none (game check of 8ed5d184: row 1).
        local row=region.selected()
        if row then e.sort_at=row.id end
        e.sort=e.sort~='fav' and 'fav' or nil
        region.open(e.region,region_rows(e.region,e.sort),menu(),sb_view(),e.sort_at,region_label(e))
        log('equip: '..e.region..' page sort '..(e.sort or 'default')..': cursor row '..tostring(row and row.id)..
            ', opened on '..tostring(e.sort_at))
        return true
    end
    -- The piece under the cursor marked a favourite or not (presets.fav), the page filled again on that row. On the
    -- Custom list the stars are marked in place (region.fav_marks): its open is over the 8 ms budget ('sort 12.0').
    local function region_fav()
        local e=(region_view() or custom_only()) and stack[1]
        local custom=e and e.region=='custom'
        local row=e and (custom or sortable(e.region)) and region.selected()
        if not (row and row.fit and row.slot) then return false end
        o.presets.fav(row.fit)
        if custom then
            for _,r in ipairs(e.rows or EMPTY) do r.fav=r.fit~=nil and o.presets.is_fav(r.fit) or nil end
            region.fav_marks()
            return true
        end
        region.open(e.region,region_rows(e.region,e.sort),menu(),sb_view(),row.id,region_label(e))
        return true
    end
    -- The Body page off a pack piece: its Right arrow, D-pad Right and Shape hint open the Shape page (a pack piece's
    -- open its Colour & options).
    local function on_shape(seen)
        return region_view() and on_region()=='body' and not region_options((seen and region.seen or region.selected)())
    end
    -- A word on a region page: back closes it, select wears; Body's Colour key (the Right arrow; the pad's D-pad Right
    -- is read in the tick) opens the Shape page off a pack piece (on_shape); the moves are the list's own.
    local function region_word(word,pad)
        if word=='back' then return back() end
        if word=='refresh' then region_sort(); return true end -- F, Triangle: Default and Favorites.
        if word=='fav' then region_fav(); return true end -- G.
        if word=='menu' then frame_start(); return true end -- The pad's View held: Make preview.
        if word=='select' then return region_select() end
        if word=='right' and not pad and on_shape() then return open(function() pm.open_shape() end) end
        if word=='right' and not pad and region_view() then colour(); return true end -- The Right arrow: Colour & options.
        if word=='right' and not pad and custom_only() then colour() end -- The Right arrow: Colour & options.
        return true
    end
    local function send(n)
        if n==sent then return end
        sent=n
        local got=o.pause_hold and o.pause_hold(n)
        pace.held=got=='set' -- The Custom list opens only while SB's actions can be kept (open_custom).
        if got~='set' and n~=0 and not said_off then
            said_off=true
            log('equip: the native hold is off: SB gets every action')
        end
    end

    function self.shown() return up end
    function self.in_salon() return salon.shown() end
    -- F is the page's (main/keys.lua's F then sends refresh): a region page with a sort shown alone (its sort step) or
    -- a page with an Apply on top (pace.apply). No engine call.
    function self.sorting()
        local e=region_view() and stack[1]
        return e and sortable(e.region) or stack[#stack]~=nil and stack[#stack].apply~=nil
    end
    function self.showing() return #stack>0 end
    -- The rows' filter (closet/equip/rows.lua) for SB's list: 'stock' in the Stock sort, else 'all' (the Custom sort's
    -- rows are in the closet's own list).
    function self.filter() return sort=='stock' and 'stock' or 'all' end
    function self.sort() return sort end
    -- 0 off, 1 every SB action but the pause key, 2 the triggers and Cancel, 3 Confirm and the triggers
    -- (closet/equip_hold.h's Hold).
    function self.hold(n)
        pace.sense.at=clock()
        asked=n
        send(level())
    end
    -- A word while a closet page shows: back pops one level; select, up, down, left and right are the page's; refresh
    -- (Y, F) is the Colour & options page's Apply; the others are taken and do nothing.
    local function paged(word)
        if word=='back' then return back() end
        if word=='refresh' then pace.apply(); return true end
        if word=='select' or word=='up' or word=='down' or word=='left' or word=='right' then return nav(word) end
        return true
    end
    function self.pad(word)
        if not up then return false end
        pace.sense.at,pace.sense.settle=clock(),nil -- An input ends the grid's settle.
        if framing then return frame_word(word) end
        if cam_on and word=='back' then return leave(true) end
        if on_region() then return region_word(word,true) end
        local b=on_button(word)
        if b~=nil then return b end
        if #stack>0 then
            if word=='right' and clock()<dropped_at then return true end -- The D-pad press that opened the page.
            return paged(word)
        end
        if word=='select' then return select() end
        if word=='refresh' then return salon.shown() and colour() or false end -- Y: salon Colour & options.
        if word=='menu' then return frame_start() end -- View held: Make preview.
        -- On a list, left and right are swallowed (the left stick makes them too). In the Hair Salon they move
        -- SB's grid, so they are not taken here.
        if salon.shown() then return false end
        return word=='left' or word=='right'
    end
    function self.key(word)
        if not up then return false end
        pace.sense.at,pace.sense.settle=clock(),nil -- An input ends the grid's settle.
        if framing then -- The camera's keys move the view; C (its mode) does nothing there.
            if CAM_WORDS[word] and word~='cam_mode' then cam.word(word); return true end
            return frame_word(word)
        end
        if word=='picture' and frame_start() then return true end -- P: Make preview.
        local c=cam_word(word)
        if c~=nil then return c end
        if word=='preset_save' then return save_preset('N') end
        if on_region() then return region_word(word,false) end
        local b=on_button(word)
        if b~=nil then return b end
        if #stack>0 then
            if counted and (word=='up' or word=='down') then return true end -- nav_presses walks them.
            return paged(word)
        end
        if word=='select' then return select() end
        -- In the Hair Salon the arrows move the grid (the UE4SS bind would otherwise eat them).
        if salon.shown() then
            if word=='left' or word=='right' or word=='up' or word=='down' then
                return salon.step and salon.step(word) or true
            end
            if word=='refresh' then return colour() end -- F: Colour & options (UI_FaceButton_Top).
            return false
        end
        if word=='right' then return colour() end
        if word=='refresh' then return false end
        if word=='fav' then return fav() end
        return false
    end
    -- Game check of 30fbada4: the Presets pages (its list, a preset's page, the name page, a Yes/No page) showed
    -- no Select or Back with SB's hint bar hidden. Their hints in reading order, or nil off them: the name page's
    -- Change letter (D-pad Left and Right, the Left and Right arrows; a left click on it the next letter, a right click
    -- the one before), Select (A, Enter) and Back (B, Esc), each clickable.
    -- Sweep of 519a5db9: the Colour & options page (EVE's, a comrade's, the Hair Salon's), the Shape page and a
    -- Yes/No page over them showed no hints either: every page of page_model on top gets them. Its kind picks them:
    -- Change value (D-pad Left and Right, the arrows; clicks as Change letter) on the outfit and Shape pages, Select
    -- on every page but Shape (its rows are sliders only), Back on all.
    local function presets_on()
        return stack[1]~=nil and (stack[1].region=='presets' or stack[#stack].region==nil)
    end
    local presets_said=nil -- The ids of the page hints logged last.
    local function presets_hints()
        if not presets_on() or cam_on or framing then return nil end
        local h=(((o.words and o.words() or {}).closet or {}).equip or {}).hints
        if not (h and h.select and h.back) then return nil end
        local pad=(o.pad_device and o.pad_device()) and true or false
        local kind=stack[#stack].region==nil and pm.kind and pm.kind() or nil
        local ap=kind=='outfit' and stack[#stack].apply~=nil and h.apply~=nil -- Apply (pace.apply): Y, F.
        -- Built once a change of words, device, page kind or Apply: no garbage a frame while a page stays open.
        local c=pace.ph
        if c and c.h==h and c.pad==pad and c.kind==kind and c.ap==ap then return c.items end
        local out={}
        c={h=h,pad=pad,kind=kind,ap=ap,items=out}
        pace.ph=c
        if (kind=='outfit' or kind=='shape') and h.value then
            out[#out+1]=pad and {h.value,'UI_DPad_Left','UI_DPad_Right',id='value'}
                or {'Left Right  '..h.value,'None',id='value'}
        end
        if kind=='name' and h.letter then
            out[#out+1]=pad and {h.letter,'UI_DPad_Left','UI_DPad_Right',id='letter'}
                or {'Left Right  '..h.letter,'None',id='letter'}
        end
        if ap then
            -- Schizo 3 Dec 2026: SB's Triangle glyph in the salon too, never its name as text (the F beside its glyph
            -- of the game check of aae42b6a was the keyboard's). shortcut: not seen in the salon with a pad yet.
            out[#out+1]=pad and {h.apply,'UI_FaceButton_Top',id='apply'}
                or {h.apply,'None',key='F',id='apply'}
        end
        if kind~='shape' then
            out[#out+1]=pad and {h.select,'Positive',id='select'} or {h.select,'None',key='Enter',id='select'}
        end
        -- Back gets SB's square Escape key icon (ui/kit/kit.lua key_escape). Change letter keeps the
        -- text form of the camera's 'Left Right PgUp PgDn' hint: hints.lua draws one key icon a hint.
        out[#out+1]=pad and {h.back,'Negative',id='back'} or {h.back,'None',key='Escape',text='Esc',id='back'}
        local ids={}
        for i,x in ipairs(out) do ids[i]=x.id end
        c.said=table.concat(ids,' ')
        return out
    end
    -- A click on a Presets hint: its word, true when taken, nil when h is none of them. counted: the click came from
    -- left_clicks (on a page the bind's own click is then left to it).
    local function page_hint(h,button,counted_click)
        if not presets_on() or not (h=='select' or h=='back' or h=='letter' or h=='value' or h=='apply') then return nil end
        local on_page=stack[#stack].region==nil -- A page of page_model on top (else the Presets list).
        if on_page and button=='left' and clicks_counted and not counted_click then return true end
        local what=stack[1].region=='presets' and 'Presets' or 'page'
        log('equip: '..what..' hint '..h..' clicked ('..button..')')
        if h=='letter' or h=='value' then
            if on_page then nav(button=='right' and 'left' or 'right') end
            return true
        end
        if button~='left' then -- A right click is Back here, as everywhere on these pages.
            log('equip: '..what..' hint '..h..' right click: Back')
            return back()
        end
        if h=='back' then return back() end
        if h=='apply' then pace.apply(); return true end
        if on_page then return nav('select') end
        return region_select()
    end
    -- Game check of 28a20d00 (log 05:50:18): on the Custom list a click on SB's own Favorite hint in SB's bar acted on
    -- nothing (our list is not SB's). pace.sb_fav_hovered: 'sb_fav' while the pointer is on the hint of SB's bar
    -- (menu().WB_Common_Indicator's ButtonHorizontalBox, read by IsHovered) whose action (InputAction1, the
    -- WB_Common_IndicatorBtnDefault field closet/equip/hints.lua reads) has Gamepad_RightThumbstick for its pad key in
    -- InputSettings (Hints.pad_key): R3, one of SB's Favorite keys. Read at a click and for CLICK_HINT s after it only.
    -- pace.hovered: our hint's id, else that one on the Custom list outside the camera mode.
    pace.FAV_KEY='Gamepad_RightThumbstick'
    function pace.sb_fav_hovered()
        local m=menu()
        local w=m and U.valid(m.WB_Common_Indicator)
        local box=w and U.valid(w.ButtonHorizontalBox)
        for i=0,(box and tonumber(box:GetChildrenCount()) or 0)-1 do
            local b=U.valid(box:GetChildAt(i))
            if b and b:IsHovered() then
                local a=U.text(b.InputAction1)
                local key=a and (o.pad_key or Hints.pad_key)(a)
                if not pace.sb_hint_said then
                    pace.sb_hint_said=true
                    log(("equip: SB's hint %d hovered at a click on the Custom list: action %s, pad key %s")
                        :format(i+1,tostring(a),tostring(key)))
                end
                return key==pace.FAV_KEY and 'sb_fav' or nil
            end
        end
        return nil
    end
    function pace.hovered()
        local h=hints.hovered and hints.hovered()
        if h or not custom_only() or cam_on then return h end
        local ok,id=pcall(pace.sb_fav_hovered)
        if not ok then why('sb_fav_hover',"SB's Favorite hint's hover: "..tostring(id)) end
        return ok and id or nil
    end
    -- A click on our hint id (closet/equip/hints.lua): its word, or nil when it does nothing there. Framing: Take
    -- picture and Cancel. Camera/Lighting's hints: the mouse's way to L3/C, D-pad Right/V, Square+RT/Shift+O (a right
    -- click: Square+LT/Shift+U), R3/Backspace and B/C. The rest, left clicks only, not CLICK_SAME s after a counted one.
    local function hint_act(h,button)
        if framing then
            if h=='snap' then return frame_snap() end
            if h=='cancel' then frame_end('cancelled') end
            return true
        end
        if button=='left' and h=='preview' and frame_start() then return true end
        if h=='camera' and not cam_on then return cam_word('cam_mode') end
        if cam_on and (h=='light' or h=='bright' or h=='reset') then
            return cam_word(h=='light' and 'light_next' or h=='reset' and 'cam_reset'
                or button=='right' and 'light_down' or 'light_up')
        end
        if cam_on and h=='leave' then return leave(true) end
        local ph=page_hint(h,button)
        if ph~=nil then return ph end
        if button~='left' then return nil end
        -- A late bind of a click left_clicks ran: nothing under the page it pressed.
        if clock()-clicks_at<EquipPage.CLICK_SAME then return true end
        if h=='colour' and can_colour() then return colour() end
        if h=='save_preset' then return save_preset('a click') end
        if h=='region_sort' and region_sort() then return true end
        if h=='sort' and sort and (#stack==0 or custom_only()) then sort_step('a click on the Sort hint'); return true end
        if h=='fav' and (region_fav() or fav()) then return true end
        if h=='sb_fav' then -- SB's Favorite hint on the Custom list: our row's favourite, as G (never SB's hidden row).
            log("equip: SB's Favorite hint clicked on the Custom list")
            region_fav()
            return true
        end
        if h=='shape' and on_shape() then return open(function() pm.open_shape() end) end
        return nil
    end
    -- A left click on the row the cursor was on at the last read wears it; on another row it only hovers.
    -- counted: the click came from left_clicks (the pass); the bind's left click on SB's grid is then left to it.
    function self.click(button,counted)
        if not up then return false end
        pace.sense.at,pace.sense.settle=clock(),nil -- An input ends the grid's settle.
        if button=='left' and not counted and #stack==0 and not framing and clicks_counted and clicks_read then
            return true
        end
        local h=pace.hovered()
        -- SB's hint takes its hover a frame after the click; a hover starting within CLICK_HINT s acts (pass).
        local px,py=pace.pointer()
        hint_wait=not h and {button=button,at=clock(),x=px,y=py} or nil
        if framing then -- Its hints are its mouse path; a drag moves the camera.
            if h then hint_act(h,button) end
            return true
        end
        local r=h and hint_act(h,button)
        if r~=nil then return r end
        if button=='left' and not counted and clock()-clicks_at<EquipPage.CLICK_SAME then return true end
        if on_region() then
            if button=='right' then
                if region_view() and off_list() then return true end -- Over EVE: the camera's right drag turns.
                return back()
            end
            if button=='left' and region_view() and off_list() then return true end -- Over EVE: the left drag pans.
            if button~='left' then return false end
            -- Measured in game (a click on the VIP Guard row with SB's window behind another one wore Mai, the selected
            -- row): a click acts on the row under the pointer now only, never on the selection. The click that brought
            -- SB's window to the front acts on nothing.
            -- In game (a click on the VIP Guard row acted on nothing: IsHovered is never true on our region list): the
            -- row is the one drawn under px, py, the pointer read at this click (pace.pointer: WidgetLayoutLibrary's
            -- GetMousePositionOnViewport [V Ghidra 26123051: native pair 0x14620d6a0, exec 0x143d861a0], the
            -- viewport's layout units of EquipPage.AT and RegionList.AT).
            local front=pace.came_front()
            local row=not front and region.under and region.under(px,py) or nil
            if not row then
                why('click page '..(front and 'front' or 'none'),('a click on the %s page acts on nothing: %s'):format(
                    tostring(on_region()),front and "it brought SB's window to the front" or 'no row under the pointer'))
                return true
            end
            -- The row clicked becomes the selection (region.pick); the preview and the bar follow it.
            if region.pick then pcall(region.pick,row) end
            return region_select(row)
        end
        -- The button under the mouse, else the one the click itself just focused (UMG focuses a button on its press;
        -- a hover read that misses the click must not leave it focused only).
        -- S5 (game check of 2779a9bc): the pointer inside our tile's on-screen rectangle first; IsHovered read 0 on
        -- Presets under the still pointer. IsHovered stays the second sign.
        -- A place verdict is final (game check of de200e32: a stale hover opened Presets on a click on SB's
        -- Exospine tile); hover and focus decide only where the place cannot be read.
        local placed,by_place=nil,false
        if #stack==0 and button=='left' and px and py and buttons.under and not salon.shown() then
            local line
            placed,line=buttons.under(px,py)
            by_place=line~=nil
            log('equip: grid click by place: '..tostring(line))
        end
        local hovered=#stack==0 and button=='left' and (placed or not by_place and buttons.hovered and
            (buttons.hovered() or hov))
        local f=not hovered and not by_place and #stack==0 and button=='left' and buttons.focused and buttons.focused()
        if f and f~=focus.id then hovered=f end -- Focused by this click: the last frame's read had another.
        if #stack==0 and button=='left' and not hovered then
            clicked=clock()
            -- Game check of ffff77e3: the place read none of ours, so a focus that comes later is no click on
            -- our tile. A click that brought SB's window to the front gave the keys' focus back to Legs and opened it.
            pace.sense.click_placed=by_place
            -- What our buttons read at a click that found none (the game check of b2183eca: a click on a small tile
            -- only focused it): the next game check shows which widget had the hover or the focus.
            if buttons.info then log('equip: left click on none of our buttons: '..buttons.info()) end
            -- S5 (sweep of c972e17c): after leaving a list one click on the Presets tile read no hover and no focus,
            -- and SB opened its own Nano Suit list for it. Nothing hovered (ours or SB's) on the grid: our tile
            -- hovered a frame later (CLICK_FOCUS s at most) opens its page. No hold is sent here: this bind runs
            -- through ExecuteInGameThread (main/keys.lua), so nothing orders it before SB's own handling of the
            -- press. Our copies carry none of SB's tile delegates (FUN_141dd08a0 binds them by name to
            -- WB_Equip_LookButton1..7 only [Ghidra 26123051]); SB acted on its focused tile: its 'OnDefocused' refill
            -- (FUN_141dd1d00, read in S5 at the reshow in pass()).
            -- SB's list that shows after this click (CLICK_FOCUS s at most) takes the focus (the pass). Not gated
            -- on sb_hovered: SB's tiles read no hover either (game check of 09586557, 12:27:47: the Esc after a click
            -- on the Nano Suit tile did nothing and no focus line was logged).
            if not salon.shown() then sb_click={at=clicked,n=0} end
            if not salon.shown() and not sb_list_shown() then click_at={at=clicked,x=px,y=py} end
        end
        if hovered then
            -- SB's own button took the click too and opened its list: no region page over it.
            if sb_list_shown() then sb_took(''); return true end
            return open_region(hovered)
        end
        if #stack==0 and button=='right' and salon.shown() then -- The mouse's Colour key on our hair tile.
            hover(read(nil))
            return colour()
        end
        if #stack>0 then
            if button=='right' then return back() end
            if clicks_counted then return true end -- left_clicks presses it (the pass).
            return page_click()
        end
        if button~='left' then return false end
        local before=cur and cur.row
        local now=read(cur and cur.kind)
        -- On SB's list a click acts on the row under the pointer now (list.under), never on the selection; the
        -- click that brought SB's window to the front acts on nothing.
        if now.target==list and list.under then
            local front=pace.came_front()
            local r,i=nil,-1
            if not front then r,i=list.under() end
            if front or i<0 then
                why('click list '..(front and 'front' or 'none'),('a click on the %s list acts on nothing: %s')
                    :format(tostring(now.kind),front and "it brought SB's window to the front" or 'no row under the pointer'))
                return true
            end
            now.row,now.i=r,i
        end
        if now.row and before and now.row.id==before.id then return select(now) end
        hover(now)
        return now.row~=nil
    end
    local function pass()
        local sense=pace.sense
        lay.tick() -- The panel's drawn widgets read after our first send of each layout (before this pass sends).
        if top_on==nil then top(false) end -- A Lua reload under a closet sort leaves no native top hold on.
        if sticks_on==nil then sticks(false) end -- Nor a stick hold of the camera mode.
        local t=clock()
        local clean=false
        if t>=at then
            at=t+EquipPage.TICK
            -- Whether this read is still (pace.still), for the list, our buttons and a region page.
            local still=pace.still(t)
            local kind=list.tick(still)
            if not EquipPage.named_said then -- Once a Lua load: the full-name check spans the next game check reads.
                EquipPage.named_said=true
                log(('equip: full names checked once a %.2f s (buttons), %.2f s (list), %.2f s (sort label)')
                    :format(require('closet.equip.buttons').NAMED,List.NAMED,EquipPage.LABEL_NAMED))
            end
            if reselect then list.select_id(reselect); reselect=nil end
            lap('list')
            salon.tick()
            lap('salon')
            -- The salon opens on the worn closet hair (its tile marked, SB's badge off, the cursor there), before
            -- equip_rules reads SB's badge.
            if salon.aim and salon.shown() then
                local hair=nil
                for _,c in ipairs(worn()) do
                    for _,sl in ipairs(slots(c)) do if sl=='Hair' then hair=hair or c.fit end end
                end
                salon.aim(hair)
            end
            local was=up
            local equip=o.pause_page()==1
            up=equip or salon.shown()
            -- Review of fb992dc3: off the page each read counts as input, so the reads for EquipPage.SENSE s after the
            -- page comes up (another tab or the game, then Equipment) are no still reads. SB runs its tiles' lock check
            -- FUN_141dd0d00 in its own calls (its list open, its logic's vtable entry FUN_141db38a0, the unlock end
            -- FUN_141dbd430 of its logic tick) [V Ghidra 26123051]: those reads unlock its tiles and note the focus.
            if not up then sense.at=t
            elseif not was and not pace.up_said then
                pace.up_said=true
                log('equip: the reads as the page comes up count as input')
            end
            -- Our buttons from the first read (their rows before SB fills its Comrades tiles); the build spreads
            -- its tiles. Our buttons never stop the page's reads: one line a Lua load when they raise.
            if equip then
                local fine,e=pcall(buttons.tick,still)
                if not fine and not said_buttons then said_buttons=true; log('equip: buttons: '..tostring(e)) end
                lap('buttons')
                pace.bt=t
            end
            if not up then
                if was then self.forget(('pause page %s, salon %s'):format(tostring(o.pause_page() or 'none'),
                    salon.shown() and 'up' or 'down')) end
            elseif on_region() then -- A region page: its row under the cursor on the studio.
                if on_region()=='custom' then sort_read(kind) end
                -- Measured in game (region 6.0 KB a pass idle): the row the tick read (one read of the drawn
                -- entries, none on a still tick), not a read of its own.
                region.tick(still)
                local row=region.seen()
                -- Game check of ffff77e3: SB's leftover 'E Equipped' on Custom rows EVE does not wear: the row's
                -- layout as SB draws its own rows (closet/equip/layout.lua): 'EquipedDetail' on a worn row, else
                -- 'InfoDetail'. Pure Lua while the panel holds it.
                local lw=row and (row.worn and 'EquipedDetail' or 'InfoDetail')
                if lw and lay.stale(lw) then
                    local m=menu()
                    local d=m and U.valid(m.WB_Equip_Set) and U.valid(m.WB_Equip_Set.WB_DetailSelect)
                    if d then lay.want(d,lw,'our '..on_region()..' row') end
                end
                -- Game check of 0e3cff2c: the Head page's 'Face: None' row moved the framing; each row change
                -- logs the studio (cam.probe) to show what moved.
                local id=on_region()=='head' and row and row.id or nil
                if id and id~=probed and cam.probe then probed=id; pcall(cam.probe,'head row '..tostring(id)) end
                -- Framing: the look kept. The row's look once the cursor rested on it (EquipPage.HOVER_WEAR).
                if not framing and pace.rest(on_region(),row and row.id,nil,t) and pace.ready(row)
                    and not pace.same_look(on_region(),row,nil) and pace.room() then
                    show(region_look(row))
                    pace.looked()
                end
            elseif #stack==0 and pace.sort_opened(kind) then -- The rest at the next pass.
            elseif #stack==0 then -- A closet page shows: no hover or SB-equip rule under it.
                -- The hover part's sub-laps (sort, rules, read, then hover: the wear) name a slow hover pass; the sort's
                -- read ran in pace.sort_opened.
                -- A comrade's Clothes (not a region page): one preview-mesh walk each, even with no name hit (notes 23,
                -- 35): the log names the component SB dresses with Adam's or the Drone's costume.
                if Debug.on and Comrades.is(kind) and not scanned[kind] and o.studio and o.studio.scan then
                    scanned[kind]=true
                    pcall(o.studio.scan, kind)
                end
                -- A comrade's list opens on its worn closet outfit (our row marked, SB's badge off, the cursor
                -- there), before equip_rules reads SB's badge.
                if Comrades.is(kind) and list.aim and list.aim(studio.comrade_worn(kind)) and base_kind==kind then
                    base_alias=list.worn_alias()
                end
                equip_rules(kind)
                lap('rules')
                if not framing and pace.ok(EquipPage.WARM) then -- Framing: the look kept (the mouse moves the camera).
                    local now=read(kind,still)
                    lap('read')
                    cur=now -- The hints and select read the row under the cursor at once; the studio waits the rest.
                    pace.list_layout(now)
                    if pace.rest(now.kind,now.row and now.row.id,now.i,t) and pace.ready(now.row)
                        and not pace.same_look(now.kind,now.row,now.i) and pace.room() then
                        hover(now)
                        pace.looked()
                    end
                end
            end
            lap(on_region() and 'region' or 'hover')
            clean=true -- A list read in this pass: a clean end of the pass ends the error state.
        end
        -- A fill of our rows or salon tiles adds its next chunk each frame (closet/equip/list.lua List.CHUNK,
        -- closet/equip/salon.lua Salon.CHUNK), not one a list read.
        if up and not clean then -- A read frame stepped them in its ticks.
            -- Review of Measured in game (the VIP Guard wear without its loads about 19 ms; one icon read can
            -- import a picture for about 12 ms): a frame that steps a fill, a warm or a wear reads no region icon.
            local busy=false
            if list.filling and list.filling() then pcall(list.fill_step); lap('list'); busy=true end
            if salon.filling and salon.filling() then pcall(salon.fill_step); lap('salon'); busy=true end
            -- A region page's or the Custom sort's rows after the open's chunk (RegionList.CHUNK).
            if region.filling and region.filling() then pcall(region.fill_step); lap('region'); busy=true end
            -- The rested row's assets, one load a frame; all in: a read at the next frame wears it (pace.ready).
            -- A Select's waiting wear first (pace.due_step), its wear in a frame of its own.
            if pace.due then
                local fine,e=pcall(pace.due_step)
                if not fine then pace.due=nil; log('equip: the waiting wear stopped: '..tostring(e)) end
                lap(pace.due and 'warm' or 'wear')
                busy=true
            elseif pace.warm then
                local fine,done=pcall(studio.warm,pace.warm)
                if not fine or done then pace.warm,at=nil,t end
                lap('warm')
                busy=true
            end
            -- Measured in game (region passes of 16 to 18 ms, icon reads then a picture's import): a
            -- region page's next icon, one a frame between two list reads (region.icon_step), in a frame with no step
            -- above. One line a Lua load.
            if busy then
                if on_region() and region.icon_step and not pace.icon_said then
                    pace.icon_said=true
                    log('equip: a frame that steps a fill, a warm or a wear reads no region icon')
                end
            elseif on_region() and region.icon_step then
                local fine,e=pcall(region.icon_step)
                if not fine then why('icon step',"the region list's icon step: "..tostring(e)) end
                if e then lap('region') end -- A read or a raise.
            end
        end
        -- A build of our buttons runs one step a frame (closet/equip/buttons.lua Buttons.SPREAD), not one a list read.
        if up and pace.bt~=t and o.pause_page()==1 and buttons.building and buttons.building() then
            local fine,e=pcall(buttons.tick)
            if not fine and not said_buttons then said_buttons=true; log('equip: buttons: '..tostring(e)) end
            lap('buttons')
        end
        if up then
            -- SB's refill shows its list again: after its own sort over the Custom list (game check of 58cd56e5: SB's
            -- rows and sort label over it) and at once under a region page, whose shown list frame SB fills with the
            -- focused slot's rows (game log after 9db1edbe: Exospine under the Presets page). SB's ListView Hidden
            -- again on each frame; the page stays. The entry keeps SB's visibility to give back. SB's grid takes no
            -- click under a region page (HitTestInvisible) and the native hold keeps SB's Confirm: no user action of
            -- SB's opens its list there.
            local r=on_region()
            -- S5: SB's own list open or close after ours, seen by the frame hook (watch_frame): our close is
            -- not sent then (put_back); one line.
            if sb_event then
                local ev=sb_event
                sb_event=nil
                local e=stack[1]
                if e and e.frame then
                    e.frame,e.sb=nil,ev
                    log(("equip: SB sent its own %s after ours under the %s page: SB's list is %s"):format(ev,
                        tostring(e.region),ev=='InvenOpen' and 'open (SB took the click)' or 'closed'))
                end
            end
            local inven_r,sb=nil,nil
            -- Measured in game (f_sb 0.7 KB a pass idle on the Nano Suit Custom page): with no input for
            -- EquipPage.SENSE s SB's list and frame are read once an EquipPage.TICK s, not each frame (SB shows them
            -- again after its tile's focus change, which follows input).
            local quiet=t-sense.at>=EquipPage.SENSE
            if r and (not quiet or t>=(sense.sbv_at or -math.huge)) then
                sense.sbv_at=t+EquipPage.TICK
                inven_r,sb=pace.sb_widgets()
                if quiet and not sense.sbv_said then
                    sense.sbv_said=true
                    log("equip: SB's list under a closet page read once a TICK with no input")
                end
            end
            if sb and sb:IsVisible() then
                local e=stack[#stack]
                if e.sb_vis==nil then pcall(function() e.sb_vis=sb:GetVisibility() end) end -- SB's own, for put_back.
                pcall(function() sb:SetVisibility(HIDDEN) end)
                e.rehid=(e.rehid or 0)+1
                if not said_reshow[r] then
                    said_reshow[r]=true
                    log(r=='custom' and "equip: SB's list showed under the Custom sort: hidden again"
                        or "equip: SB's list showed under the "..r.." page: hidden again")
                end
                -- S5: which SB path this is [V Ghidra 26123051]. FUN_141dd08a0 binds three delegates to each
                -- WB_Equip_LookButton (FUN_141dc7c50): +0x1b8 FUN_141dd1d00 fires on 'OnFocused' and 'OnDefocused',
                -- +0x1a8 FUN_141dd1eb0 on 'OnHovered' and 'OnUnhovered' (FUN_141dc79e0, the button's only string
                -- dispatch), +0x1c8 (LAB_141dd37e0) on SB's UI input action bound to the button (FUN_141dc7f00 through
                -- FUN_141d49700, type 2): it runs the delegate at WB_Equip_MainTab+0x180, which FUN_141db15b0 binds to
                -- FUN_141dbf8e0, the tile press that opens a list (FUN_141dbfbf0, FUN_141dc0110: state 2, InvenOpen).
                -- A click on our tile moves the keys' focus off SB's last tile: its 'OnDefocused' runs FUN_141dd1d00,
                -- which refills the list of MainTab+0x108 (the last focused tile, not changed on a defocus: Nano Suit)
                -- through FUN_141db8c60 and leaves the list state alone. FUN_141db8c60 also calls FUN_141dcdb20(inven,
                -- 1): 'DimOn', queued (FUN_1428387a0), sent unless the byte at WB_Equip_Inven+0x3c4 is already 1. Our
                -- DimOff does not change that byte. This is the refill case, not SB's list open. The keyboard path
                -- moves the focus before Enter, so its refill comes before our open; the click's comes after it. The
                -- click cannot be kept from SB: the focus change runs in Slate before main/keys.lua's
                -- ExecuteInGameThread bind reads the click. So after SB's refill under a page our open drew (e.frame
                -- of the bottom entry, no SB event since), our InvenOpen and DimOff are sent again: ours are the last,
                -- as on the keyboard path. REMOUNT times an entry at most; one line each.
                local f=stack[1]
                if f and f.frame and (f.reframes or 0)<EquipPage.REMOUNT then
                    f.reframes=(f.reframes or 0)+1
                    log(("equip: SB's refill (its tile's focus change) ran after our open under the %s page (%d): "..
                        "SB's list frame drawn open again"):format(r,f.reframes))
                    pcall(sb_frame,true,f.region)
                    -- Game check of f035c2c4 (4 Dec 2026): after a click the refill comes after our open and the
                    -- Presets page showed the slot's close-up again. Her whole body again, as at the open.
                    if f.region=='presets' and cam.top_view then
                        cam.top_view()
                        if cam.probe then pcall(cam.probe,'presets refill') end
                    end
                end
                -- S5 (game check of 0a043523): one click on the Presets tile opened our page, then SB opened its
                -- focused Nano Suit list for the same click. Hidden again, SB's ListView went and our rows did not
                -- draw (page blank). Over a region page (not the Custom sort, whose refill keeps our list) our list is
                -- put in again after SB's open, as the keyboard's open puts it: SB's list frame as SB left it, our
                -- ListView in its parent panel, SB's texts written, the row under the cursor kept. REMOUNT times an
                -- entry at most.
                if r~='custom' and (e.remounts or 0)<EquipPage.REMOUNT then
                    e.remounts=(e.remounts or 0)+1
                    local row=region.selected()
                    local fine,err=pcall(region.open,r,e.rows or region_rows(r,e.sort),menu(),sb_view(),
                        row and row.id or nil,region_label(e))
                    log(("equip: our list put in again over SB's list under the %s page (%d): %s"):format(r,
                        e.remounts,fine and (region.info and region.info() or 'no info') or tostring(err)))
                end
            end
            -- Game check of 53f7a686: the Presets and Head pages wrote their rows and took the
            -- focus (region list: 3 rows; Up/Down cycled the selection), but only the detail
            -- panel showed the selected row. On the Exterior grid WB_Equip_Inven is Collapsed
            -- (page_test STATE vis=1). hide() shows it (SelfHitTestInvisible); SB collapses it
            -- again when the focused slot is not one of its own list slots. Keep the frame
            -- shown while a region page is open (Visible 0 or SelfHitTestInvisible 4 stay).
            if r and inven_r then
                local vis=inven_r:GetVisibility()
                if vis~=SHOWN and vis~=0 then pcall(function() inven_r:SetVisibility(SHOWN) end) end
            end
            -- Measured in game (equip/frame 11.2 KB a pass idle on SB's grid, under 0.5 KB over fakes): the frame
            -- lap split into sub-laps (f_*), each with its KB a pass in the timer's summary, so a game check names the
            -- allocator: f_sb SB's list frame, f_reads the native reads, f_cam the camera, f_focus our tiles' focus
            -- and hover, f_tile the detail panel, f_top the top hold and hint waits, f_line the hint line, f_label
            -- SB's sort label, f_input the page's input, f_send the hold sent.
            -- Measured in game (idle: top screen f_focus 0.5, f_reads, f_cam, f_tile 0.1 each; Custom list f_sb,
            -- f_reads, f_cam, f_tile 0.1 each, KB a pass). What stays, and why. f_focus: buttons.focus_seen's one
            -- engine call a frame (closet/equip/buttons.lua): a focus move no input showed (a stick move, a key tap
            -- under a frame) is seen at the next frame (the hold before an Enter or A reaches SB's
            -- Confirm on our tile; the top view). f_reads: SB's list shown read at each list read with no input (one
            -- IsVisible a TICK: SB's list closed with no input seen within a read) and closet/reads.lua's pad levels.
            -- f_sb: SB's list under a closet page read once a TICK with no input (shown again by SB, it
            -- is Hidden within a TICK). f_tile: the detail panel written again once a List.QUIET s (SB's refill writes
            -- over it). f_rd_in and f_cam: closet/reads.lua's native reads and closet/equip/studio.lua's
            -- actor(); camera.lua's own tick makes no garbage (camera_test). page.lua makes no table or string a frame
            -- in these laps (page_test's idle grid bounds).
            lap('f_sb')
            local bits=o.pad_bits and o.pad_bits() or 0
            local r=(bits//4)%2 -- R3 [R closet/native.lua M.pad_bits: 4 R3]
            local h=o.dpad_held and o.dpad_held() or 0
            -- Measured in game (every grid read frame of each minute came 'from input or a wait'): coop_held's 2
            -- means no D-pad read (no window of SB's in front, or a change of focus with no fresh D-pad press since
            -- [R native/src/glue/tick.cpp coop_held]), never a hold: no input. It stayed 2 after an alt-tab.
            if h==2 then
                h=0
                if not sense.no_dpad then
                    sense.no_dpad=true
                    log('equip: coop_held 2 (no D-pad read since a change of focus) counts as no input')
                end
            end
            -- Whether this frame reads our tiles' focus and hover and SB's list (EquipPage.SENSE).
            local inp=bits~=0 or h~=0 or (o.held_keys and o.held_keys() or 0)~=0
                or (o.nav_held and o.nav_held() or 0)~=0
            if inp or bits~=sense.bits or h~=sense.h then sense.at=t end
            sense.bits,sense.h=bits,h
            lap('f_rd_in') -- The native reads apart from SB's list read (f_reads) for the game check.
            -- Measured in game (f_focus 0.9 -> 5.8 and f_tile 0.4 -> 4.4 KB a pass after the click that opened the
            -- Hair Salon): a click older than CLICK_FOCUS opens nothing (each use checks that age), so it no longer
            -- keeps every frame a read frame.
            if clicked and clock()-clicked>EquipPage.CLICK_FOCUS then clicked=nil end
            local st=sense.settle
            -- A page opened, a press after the close's own was let go or SETTLE s end the grid's settle (a pad
            -- word, key or click ends it too: self.pad, self.key, self.click).
            if st and not inp then st.free=true end
            if st and (#stack>0 or inp and st.free or t-st.at>EquipPage.SETTLE) then
                sense.settle,st=nil,nil
            end
            -- Measured in game (f_focus 3.4 KB a pass idle): a list read alone reads our tiles' focus and hover
            -- once an EquipPage.IDLE s, or at once after a pointer move (read at the list read); input, a page change,
            -- a click or a settle at once, as before. SB's list shown and the detail panel keep each list read.
            local busy=t-sense.at<EquipPage.SENSE or sense.depth~=#stack or sense.top~=stack[#stack]
                or refocus or clicked~=nil or click_at~=nil or sb_click~=nil or hint_wait~=nil or st~=nil
            local live=busy
            if clean and not busy then
                local px,py=nil,nil
                if #stack==0 then px,py=pace.pointer() end
                live=t>=(sense.idle or -math.huge) or px~=sense.hx or py~=sense.hy
            end
            local listed=sense.listed
            if clean and not live then
                listed.on=false
                listed.v,listed.depth,listed.top=sb_list_shown(),#stack,stack[#stack]
            end
            if live then
                sense.idle=t+EquipPage.IDLE
                -- One line a minute: the share of read frames that came from input or a wait (the next game check
                -- sees whether one keeps every frame a read frame).
                sense.n_live=(sense.n_live or 0)+1
                if busy then sense.n_busy=(sense.n_busy or 0)+1 end
                if t>=(sense.said_at or -math.huge) then
                    if sense.said_at then
                        log(('equip: grid read frames in the last minute: %d, %d of them from input or a wait')
                            :format(sense.n_live,sense.n_busy or 0))
                    end
                    sense.said_at,sense.n_live,sense.n_busy=t+60,0,0
                end
                sense.depth,sense.top=#stack,stack[#stack]
                listed.on=false
                listed.v,listed.depth,listed.top=sb_list_shown(),#stack,stack[#stack]
            end
            listed.on=true
            -- The camera's pad levels (kept for the pass, closet/reads.lua) read here: f_cam keeps the camera's own
            -- reads.
            if o.pad_levels and not cam_where() then o.pad_levels() end
            lap('f_reads')
            local l=(bits//2)%2 -- L3 [R closet/native.lua M.pad_bits: 2 L3]
            local v=(bits//8)%2 -- Back (View) [R closet/native.lua M.pad_bits: 8 Back]
            if v==1 and view_bit==0 then save_preset("the pad's View") end
            view_bit=v
            -- The lighting set in Camera/Lighting holds everywhere (Schizo 1 Dec 2026): no page, list or row of ours
            -- changes it. Where the camera does not tick, keep() still puts it on a studio that came.
            if not cam_where() then
                cam_said=nil
                local t=clock()
                -- SB's top Equipment screen (no list, no page): a left drag pans and the wheel zooms there; on a region
                -- page too with the mouse off our list (over it the wheel scrolls and a click picks), and the pad turns.
                local view=region_view() or framing~=nil
                -- Measured in game (f_cam 0.5-0.6 KB a pass idle on a region page): off_list is handed, not read: the
                -- camera reads the pointer only for a left press or a wheel notch (closet/equip/camera.lua's tick).
                cam.tick(cam_at and t-cam_at or 0,framing~=nil or #stack==0 and not sb_list_shown() or view and off_list,
                    view)
                if view and not pace.top_said then
                    pace.top_said=true
                    log('equip: a region page reads the pointer for the camera at a left press or a wheel notch only')
                end
                -- A wheel notch the camera read is input (it scrolls a list under a still pointer).
                if cam.wheel and (cam.wheel() or 0)~=0 then sense.at=t end
                cam_at=t
                sync(true) -- L3 toggles the mode in cam.tick.
            else
                cam_at=nil
                if cam_on then leave() end
                sticks(false)
                if cam.keep then cam.keep() end
                if l==1 and l3==0 then refused() end
            end
            l3=l
            lap('f_cam')
            local f=sense.f
            if live then f=#stack==0 and buttons.focused and buttons.focused() or nil
            -- Measured in game (f_focus 0.5 KB a pass on the idle Drone list): SB's list shown (the last read's,
            -- kept for the frame) holds the keys' focus; our tiles are read at the reads and after input, not each
            -- frame between.
            elseif #stack==0 and buttons.focus_seen and sb_list_shown() then
                if not sense.seen_said then
                    sense.seen_said=true
                    log("equip: our tiles' focus not read between list reads while SB's list shows")
                end
            elseif #stack==0 and buttons.focus_seen then
                -- Review of 807ecca5: a focus move no input showed (the left stick, a key tap under a frame) is seen at
                -- once (level's hold 3 before an Enter or A reaches SB's Confirm on our tile); the frames after read all.
                f=buttons.focus_seen(f)
                if f~=sense.f then sense.at=t end
            end
            -- Our tile focused at the pass after sb_took (the button's focus came after the click's read):
            -- SB's list takes it back once more.
            if refocus then
                refocus=false
                if f and sb_list_shown() then
                    local ok=focus_sb(nil)
                    log("equip: "..f.." had the focus a frame after the click over SB's list: SB's list "..
                        (ok and 'focused again' or 'not focused'))
                    f=nil
                end
            end
            -- SB's list close took the keys' focus onto its last tile after ours went back: ours again, one line.
            if st and f~=st.id and not sb_list_shown() then
                buttons.focus(st.id)
                why('settle focus '..st.id,("the grid after the %s page closed: SB's tile took the focus, ours again")
                    :format(st.id))
            end
            sense.f=f
            if f~=focus.id then
                focus={id=f}
                -- SB's camera stays on its last tile's close-up there (closet/equip/camera.lua's TOP).
                if f=='presets' and not sb_list_shown() and cam.top_view then cam.top_view()
                -- Another tile focused, ours or SB's (f nil on the grid): SB's own slot camera there (camera.lua's
                -- TOP_HOLD released).
                elseif (f or #stack==0) and cam.top_view then cam.top_view(false) end
                -- Focused after a left click that found no button (Slate's focus came after the click's read).
                if f and clicked and clock()-clicked<=EquipPage.CLICK_FOCUS then
                    clicked=nil
                    if sb_list_shown() then sb_took('')
                    elseif sense.click_placed then
                        log('equip: '..f..' focused after a click whose place read none of ours: not opened')
                    else log('equip: '..f..' focused by the click a frame later: opened'); open_region(f) end
                end
            end
            -- Measured in game (f_focus 3.4 KB a pass idle on the grid): the hover is read again on a read frame
            -- after a pointer move, while a click waits or once an EquipPage.STILL s (our tiles built under a still
            -- pointer). No pointer read: each read frame, as before. The pointer is read once a pass (pace.pointer).
            if live and #stack==0 then
                local px,py=pace.pointer()
                if px==nil or px~=sense.hx or py~=sense.hy or clicked or click_at or t>=(sense.hdue or -math.huge) then
                    sense.hx,sense.hy,sense.hdue=px,py,t+EquipPage.STILL
                    hov=buttons.hovered and buttons.hovered() or nil
                    -- SB's tiles' hover read with ours (closet/equip/sb_tile.lua names the closet's fit there).
                    if not hov and buttons.sb_tile then buttons.sb_tile(true) end
                    if not sense.hsaid then
                        sense.hsaid=true
                        log('equip: grid hover read after a pointer move or once a '..EquipPage.STILL..' s')
                    end
                end
            elseif live then hov=nil end
            -- S5: our tile hovered a frame after the click opens it; a pointer that moved a drag's length since is no
            -- click on it. SB's list opened by that click: no page over it, logged (the next game check's evidence).
            if click_at then
                local ca=click_at
                local px,py=pace.pointer()
                local moved=ca.x and px and py and math.abs(px-ca.x)+math.abs(py-ca.y)>=require('closet.equip.camera').DRAG
                if #stack>0 or moved or clock()-ca.at>EquipPage.CLICK_FOCUS then click_at=nil
                elseif hov then
                    click_at=nil
                    -- SB's tile under the mouse: the click was SB's. Measured in game (5 Dec 2026, 'f_input 504.0' to
                    -- 741 ms on each grid click on none of ours): sb_hovered walks SB's whole grid, so it is read
                    -- here, when one of ours shows the hover, not at every click.
                    if not (buttons.sb_hovered and buttons.sb_hovered()) then
                        clicked=nil
                        if sb_list_shown() then sb_took(' on '..hov)
                        else log('equip: '..hov..' hovered after the click: opened'); open_region(hov) end
                    end
                end
            end
            -- Game check of 70ba5632: a click on SB's own tile opened SB's list with the keys' focus left on the
            -- tile (the next Esc did nothing). SB's ListView takes the focus when the list shows, and once more at
            -- the next pass (Slate's focus may come a frame late). 'focused' only when SetUserFocus ran.
            if sb_click then
                if #stack>0 then sb_click=nil
                elseif sb_list_shown() then
                    sb_click.n=sb_click.n+1
                    local ok=focus_sb(nil)
                    log("equip: SB's list opened by a click on SB's tile: SB's list "..
                        (ok and (sb_click.n==1 and 'focused' or 'focused again a frame later') or 'not focused'))
                    if sb_click.n>=2 then sb_click=nil end
                elseif sb_click.n>0 or clock()-sb_click.at>EquipPage.CLICK_FOCUS then sb_click=nil end
            end
            lap('f_focus')
            -- No tile of ours: SB's focused or hovered tile by name (its panel names the closet's worn fit there), not
            -- under the Hair Salon.
            local tile=#stack==0 and o.pause_page()==1 and not sb_list_shown()
                and (hov or focus.id or buttons.sb_tile and not salon.shown() and buttons.sb_tile()) or nil
            -- The panel again on a read frame or a tile change only. Measured in game (f_tile 0.4 KB a
            -- pass idle): on the same tile again once a List.QUIET s (SB's refill writing over ours), not each read.
            -- While the grid settles after a page closed, each TICK (SB's list close writes its last tile late).
            if tile~=sense.tile or (live or clean) and t>=(sense.tile_at or -math.huge) then
                sense.tile,sense.tile_at=tile,t+(st and EquipPage.TICK or List.QUIET)
                local fine_tile,e_tile=pcall(tile_panel,tile)
                if not fine_tile then why('tile',"SB's detail panel on our tile: "..tostring(e_tile)) end
            end
            lap('f_tile')
            if sort and top_ok and o.top_presses then
                local n=o.top_presses() or 0
                if clock()-top_at<EquipPage.TOP_SETTLE then n=0 end -- Read and dropped: no press of the user yet.
                if #stack>0 and not custom_only() then n=0 end -- A closet page over the Custom list: not a step.
                if clock()<(pace.top_drop or -math.huge) then n=0 end -- The Y press of an Apply: not a step.
                for _=1,math.min(n,2) do if sort then sort_step('top hold presses '..n) end end
            end
            -- A hint whose hover started after a click that found none acts once for that click.
            if hint_wait then
                local hw=hint_wait
                local id=clock()-hw.at<=EquipPage.CLICK_HINT and pace.hovered()
                local px,py=pace.pointer()
                -- A pointer that moved Cam.DRAG units since the click is a drag or a move onto the hint: no act.
                if hw.x and px and py and math.abs(px-hw.x)+math.abs(py-hw.y)>=require('closet.equip.camera').DRAG then
                    hint_wait,id=nil,nil
                end
                if id or clock()-hw.at>EquipPage.CLICK_HINT then hint_wait=nil end
                if id then
                    log('equip: hint '..id..' hovered after the click: acted')
                    hint_act(id,hw.button)
                end
            end
            lap('f_top')
            local fine_bar,e_bar=pcall(cam_bar,cam_on)
            if not fine_bar then why('bar',"SB's hint bar in the camera mode: "..tostring(e_bar)) end
            local line=camera_hints()
            local sh=save_hint()
            if sh then line=line or {}; line[#line+1]=sh end
            if can_colour(true) then
                local eq=((o.words and o.words() or {}).closet or {}).equip
                local c=eq and eq.hints and eq.hints.colour
                -- Schizo 1 Dec 2026: 'Customize' when the line does not fit two rows (closet/equip/hints.lua).
                local cs=eq and eq.hints.colour_short
                if c then
                    line=line or {}
                    if salon.shown() then
                        -- UI_FaceButton_Top also paints the keyboard F next to its glyph on the keyboard (game
                        -- check of aae42b6a: a white circle and F crowded together): the keyboard's hint is F's key
                        -- icon alone. Schizo 3 Dec 2026: on a pad SB's Triangle glyph ('I just want the button icons
                        -- to reflect the PlayStation button symbols'), never a name as text.
                        -- shortcut: the salon's Triangle hint on a pad is not seen in game, check it with a pad.
                        line[#line+1]=o.pad_device and o.pad_device()
                            and pace.hint('colour',c,'UI_FaceButton_Top','colour',nil,nil,cs)
                            or pace.hint('colour',c,'None','colour','F',nil,cs)
                    else
                        line[#line+1]=o.pad_device and o.pad_device() and pace.hint('colour',c,'UI_DPad_Right','colour',nil,nil,cs)
                            or pace.hint('colour',c,'None','colour','Right','Right arrow',cs)
                    end
                end
            end
            if sort and (#stack==0 or on_region()=='custom') then
                local t=(o.words and o.words() or {}).closet
                local eq=t and t.equip
                if eq and eq.hints and eq.sorts then
                    -- Clickable (the mouse's step out of Custom and Stock, no Sort row).
                    local h=pace.hint('sort',pace.fmt('sort',eq.hints.sort,eq.sorts[sort]),'UI_FaceButton_Top','sort')
                    line=line or {}
                    table.insert(line,1,h)
                end
            end
            -- A region page's sort (F, Triangle) and the favourite mark of the piece under the cursor (G, R3).
            local e=region_view() and stack[1]
            if e and sortable(e.region) and not cam_on then
                local eq=((o.words and o.words() or {}).closet or {}).equip
                if eq and eq.hints and eq.sorts then
                    line=line or {}
                    table.insert(line,1,pace.hint('region_sort',pace.fmt('region_sort',eq.hints.sort,region_label(e) or ''),
                        'UI_FaceButton_Top','region_sort'))
                    local row=region.seen()
                    if row and row.fit and row.slot then
                        line[#line+1]=o.pad_device and o.pad_device() and pace.hint('fav',eq.hints.fav,'UI_RightThumbstick','fav')
                            or pace.hint('fav',eq.hints.fav,'None','fav','G')
                    end
                end
            end
            -- SB's Equip or Unequip hint on the Custom row under the cursor as it is worn (pace.sb_equip).:
            -- our worn row of SB's list too (SB gives a row past its own Equip, list_layout); not worn, SB's own.
            local lrow=#stack==0 and not cam_on and cur and cur.target==list and cur.row
            local crow=custom_only() and not cam_on and region.seen() or lrow and lrow.fit and lrow.worn and lrow or nil
            local fine_eq,e_eq=pcall(pace.sb_equip,crow and crow.fit and crow or nil,
                #stack==0 and cur and cur.target==list and cur.row==nil,crow~=nil and crow==lrow,cur and cur.sel)
            if not fine_eq then why('sb_equip',"SB's Equip hint on our Custom row: "..tostring(e_eq)) end
            -- A custom outfit row of SB's list: its favourite mark (G, R3, a click on this hint).
            local fr=#stack==0 and not cam_on and cur and cur.target==list and cur.row
            local fav_id=fr and fr.fit and fr.id:find('^custom:') and fr.id or nil
            local fine_fav,e_fav=pcall(pace.sb_fav,fav_id,cur and cur.target==list and cur.row==nil)
            if not fine_fav then why('fav',"SB's Favorite hint: "..tostring(e_fav)) end
            if fav_id and not pace.sb_fav_shown() then -- Favorite once (SB's own while it shows).
                local eq=((o.words and o.words() or {}).closet or {}).equip
                if eq and eq.hints then
                    line=line or {}
                    line[#line+1]=o.pad_device and o.pad_device() and pace.hint('fav',eq.hints.fav,'UI_RightThumbstick','fav')
                        or pace.hint('fav',eq.hints.fav,'None','fav','G')
                end
            end
            -- The Body page off a pack piece: the Shape page (D-pad Right, the Right arrow, a click on this hint).
            if on_shape(true) and not cam_on then
                local w=((o.words and o.words() or {}).closet or {}).options
                if w and w.shape then
                    line=line or {}
                    line[#line+1]=o.pad_device and o.pad_device() and pace.hint('shape',w.shape,'UI_DPad_Right','shape')
                        or pace.hint('shape',w.shape,'None','shape','Right','Right arrow')
                end
            end
            local ph=presets_hints()
            if ph then
                if not line then -- A table kept across frames (pace.pline), emptied: no garbage a frame.
                    line=pace.pline or {}
                    pace.pline=line
                    for i=#line,1,-1 do line[i]=nil end
                end
                for _,x in ipairs(ph) do line[#line+1]=x end
            end
            local said=ph and pace.ph.said or nil
            if said~=presets_said then
                presets_said=said
                if said then log('equip: '..(stack[1].region=='presets' and 'Presets' or 'page')..' hints: '..said) end
            end
            if framing then -- The framing mode's own line: Take picture and Cancel (clickable).
                local h=(((o.words and o.words() or {}).closet or {}).equip or {}).hints
                line=nil
                if h then
                    line=o.pad_device and o.pad_device() and {{h.snap,'Positive',id='snap'},{h.cancel,'Negative',id='cancel'}}
                        or {{h.snap,'None',key='Enter',id='snap'},{h.cancel,'None',key='Escape',text='Esc',id='cancel'}}
                end
            elseif preview_row(true) then -- Make preview on a row of ours: View (pad), P (keys), clickable.
                local t=(o.words and o.words() or {}).closet or {}
                local h=(t.equip or {}).hints
                if h and h.preview then
                    local label,base=h.preview,nil
                    if snapped and clock()-snapped.at<EquipPage.SAVED and t.picture then
                        label=snapped.name and t.picture.saved:format(snapped.name) or t.picture.failed
                        base=h.preview -- The message in place of its label: no row more (closet/equip/hints.lua).
                    end
                    line=line or {}
                    -- Measured in game (f_line 1.0 KB a pass on the idle Drone list): the hint table kept.
                    line[#line+1]=o.pad_device and o.pad_device()
                        and pace.hint('preview',label,'UI_SpecialLeft','preview',nil,nil,nil,base)
                        or pace.hint('preview',label,'None','preview','P',nil,nil,base)
                end
            end
            show_hints(line)
            local names=(((o.words and o.words() or {}).closet or {}).equip or {}).sorts
            local ok_label,e_label=pcall(label_show,sort and names and names[sort] or nil)
            if not ok_label then why('label',"SB's sort label: "..tostring(e_label)) end
            lap('f_label')
            local reading=false -- left_clicks read in this pass (clicks_read).
            if framing then -- Its words only (pad words and keys): no R3, D-pad or count here.
            elseif on_region() and not custom_only() then
                if o.left_clicks then pace.front(o.left_clicks()) end -- SB's window in front (the bind clicks here).
                -- 3 D-pad Right alone [R main/boot.lua coop_held]: in the camera mode the light preset, on Body the
                -- Shape page, on a pack piece its Colour and options page. R3 in the camera mode: its reset.
                local edge=h==3 and dpad~=nil and dpad~=3
                if edge and cam_on then cam.word('light_next')
                elseif edge and on_shape() and open(function() pm.open_shape() end) then
                    dropped_at=clock()+EquipPage.DROP
                elseif edge and colour() then dropped_at=clock()+EquipPage.DROP end
                if r==1 and r3==0 then if cam_on then cam.reset() else region_fav() end end
            elseif #stack>0 and not custom_only() then
                -- shortcut: the ups of a frame walk before its downs, the order of both in one frame is not counted.
                local u,d=nil,nil
                if o.nav_presses then u,d=o.nav_presses() end
                counted=u~=nil
                for _=1,u or 0 do if #stack>0 then nav('up') end end
                for _=1,d or 0 do if #stack>0 then nav('down') end end
                local c=o.left_clicks and o.left_clicks()
                clicks_counted=c~=nil
                if o.left_clicks then pace.front(c) end -- .
                reading=true
                local top0=stack[#stack]
                for _=1,c or 0 do -- A click that closed the pages, opened a region page or another page ends the clicks.
                    if #stack==0 or on_region() or custom_only() then break end
                    clicks_at=clock()
                    local hh=hints.hovered and hints.hovered()
                    -- Only a click on no page hint presses the row (a refused Back or Select presses nothing).
                    if not hh or page_hint(hh,'left',true)==nil then page_click() end
                    if stack[#stack]~=top0 then break end -- The rest would press the new page (Yes on Delete).
                end
                if #stack>0 then
                    -- The kit's hover look only after a pointer move; with the pointer still, a tick once a STILL s.
                    local now,px,py=clock(),pace.pointer()
                    if px~=pace.tx or py~=pace.ty or now>=pace.kdue then
                        if now>=pace.kdue then pace.kdue=now+EquipPage.STILL end
                        pace.tx,pace.ty=px,py
                        kit.tick(now)
                    end
                    -- Sliders: the left mouse button held drags (held_keys 512), a held direction repeats. Only the
                    -- outfit and Shape pages have sliders (no pad level read on the others).
                    local keys=o.held_keys and o.held_keys() or 0
                    if kit.drag then kit.drag((keys//512)%2==1,now) end
                    local k=pm.kind()
                    if kit.hold then kit.hold((k=='outfit' or k=='shape') and held_dir(h) or nil,now) end
                end
                gone()
            else
                -- SB's window in front on the Custom list too (the bind clicks there; the count is not pressed).
                if custom_only() and o.left_clicks then pace.front(o.left_clicks()) end
                -- The Custom list's favourite is region_fav's (its rows are not SB's list's rows under cur).
                if r==1 and r3==0 then if cam_on then cam.reset() elseif not region_fav() then fav() end end
                -- 3 D-pad Right alone, 1 D-pad Left alone [R main/boot.lua coop_held]
                if cam_on then
                    -- D-pad Right steps the light preset, as its hint shows (the pad's way to V).
                    if h==3 and dpad~=nil and dpad~=3 then cam.word('light_next') end
                elseif (not salon.shown()) and h==3 and dpad~=nil and dpad~=3 and colour() then
                    dropped_at=clock()+EquipPage.DROP end
                -- S5: SB's grid's left clicks from the native count (each WM_LBUTTONDOWN), pressed as the bind's
                -- (self.click); a count after a pass with no read is a backlog (another tab, a region page): dropped.
                if #stack==0 and o.left_clicks then
                    local c=o.left_clicks()
                    clicks_counted=c~=nil
                    pace.front(c) -- .
                    if c and not clicks_read then c=0 end
                    reading=c~=nil
                    for i=1,c or 0 do
                        if #stack>0 or not up then break end -- A click that opened a page ends the clicks.
                        if i==1 then log('equip: '..c..' left click(s) counted on the grid') end
                        self.click('left',true)
                        -- A late bind of this click presses nothing on the page it opened. A click that opened none
                        -- arms no guard: the late hint hover (hint_wait) and the next hint click act.
                        if #stack>0 then clicks_at=clock()
                        else log('equip: grid click opened no page: no CLICK_SAME guard') end
                    end
                end
            end
            lap('f_input')
            clicks_read=reading
            r3,dpad=r,h
        end
        pace.sense.listed.on=false -- Outside the frame part (binds, the next list read) SB's list is read again.
        local n=up and level() or 0
        if clean then failed=false end
        send(failed and 0 or n)
        lap('f_send')
    end
    -- An error in the reads never leaves an SB action held: hold 0, the top hold off and SB's arrow presses its own on
    -- every frame until a list read runs clean (the frames between two list reads too); one line with its traceback.
    function self.tick()
        if bulk and not (o.thumbs.running and o.thumbs.running()) then bulk=false; list.refresh() end
        pace.inpass,pace.read=true,false
        local fine,e=xpcall(pass,debug.traceback)
        pace.inpass=false
        if not fine then
            if not failed then failed=true; log('equip: tick: '..tostring(e)) end
            send(0)
            top(false)
            counted=false
            clicks_counted,clicks_read=false,false
        end
        if not up or pace.ok(EquipPage.WARM) then studio.tick() end
        lap('studio')
        if up then pace.n=pace.n+1 else pace.n=0 end
    end
    local function reset(cause)
        if framing then framing=nil; pcall(guide.hide); if o.thumbs and o.thumbs.cool then pcall(o.thumbs.cool) end end
        drop(cause)
        todo=nil
        up,cur,base_kind,base_alias,salon_base,salon_alias,r3,dpad,shown_sig=false,nil,nil,nil,false,nil,nil,nil,nil
        reselect,asked,release_at=nil,0,-math.huge
        pace.pend,pace.warm,pace.hv,pace.due=nil,nil,nil,nil
        cam_on,l3,cam_said,cam_at=false,nil,nil,nil
        sort,sort_last,sort_seen,sort_kind=nil,nil,{},nil
        pcall(label_show,nil) -- SB's sort label back while it lives.
        texts_at,hint_wait,sb_click,clicks_read,clicked,click_at=nil,nil,nil,false,nil,nil
        pcall(put_back,{hid=cam_bars}) -- SB's hint bar back from the camera mode.
        cam_bars={}
        pcall(pace.sb_fav,nil) -- SB's Favorite hint back while its bar still reads ours.
        pace.fav_bar=nil
        pcall(pace.sb_equip,nil) -- SB's Equip or UnEquip type back while its bar still reads ours.
        pace.bar=nil
        top(false)
        sticks(false)
        at=-math.huge
        send(0)
    end
    -- The pause menu closed, rebuilt or on another tab: the studio drops its look with no engine call.
    function self.forget(cause)
        reset('forget'..(cause and ' ('..cause..')' or ''))
        pcall(tile_back) -- SB's panel back while it lives (give_back checks the widget and its name).
        tile_detail.forget()
        tile_on,tile_hid=false,nil
        lay.forget()
        pcall(hints.stop)
        region.forget()
        buttons.forget()
        local ok,e=pcall(cam.stop) -- SB's lights and carrier back, the mode off.
        if not ok then log('equip: camera stop: '..tostring(e)) end
        studio.forget()
    end
    -- coop off: our rows and tiles out of SB's widgets, SB's look back on the studio; one that raises skips nothing.
    function self.stop()
        off=true -- The frame hook (watch_frame) does nothing from now on.
        pcall(tile_panel,nil) -- SB's detail panel back.
        reset('stop')
        if kit then -- The canvas out of the master, every reference of the online page dropped.
            local c=canvas
            canvas=nil
            local ok,e=pcall(function()
                if c and U.valid(c.w) and full(c.w)==c.full then c.w:RemoveFromParent() end
                kit.forget()
            end)
            if not ok then log('equip: page stop: '..tostring(e)) end
        end
        local parts={{'hints',hints},{'camera',cam},{'region list',region},{'buttons',buttons},{'list',list},
            {'salon',salon},
            {'studio',studio}}
        for _,p in ipairs(parts) do
            local ok,e=pcall(p[2].stop)
            if not ok then log('equip: '..p[1]..' stop: '..tostring(e)) end
        end
    end
    return self
end

return EquipPage
