-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's studio camera and lights, driven by closet/equip/page.lua on SB's Equipment page (SB's studio
-- moves its zoom and yaw only on a list). It writes SB's studio actor and adds its own point lights to it.
--   Zoom: TargetSplineProgress (0..1), yaw: TargetCameraRotationYaw (degrees); the studio damps both.
--   Pan and height: the RelativeLocation of every SceneComponent tagged Spline_Root (the PAN carrier), each from its
--   base: Y + pan, Z + height, each within PAN. The base is read at the first use on this studio and again each time
--   the camera mode starts (the live location less our offset). After such a write TargetSplineProgress is nudged by
--   NUDGE_BY for NUDGE_T seconds of ticks, then put back (NUDGE: the camera re-poses only after a spline progress
--   change; a key's word and the frame's tick run in one frame, so a one-tick nudge was undone before SB's studio
--   ticked). A run of carrier writes (a held stick or key) turns the nudge on and off on each write: SB's studio tick
--   re-poses only while |TargetSplineProgress - LastSplineProgress| > 0.001 and sets Last to Target under a 0.01 gap
--   [V Ghidra FUN_1424c3960: studio tick, +0x810 Target, +0x814 Last; FUN_1424c5380 writes +0x814], so a nudge held
--   still re-posed once and the pan moved in steps. A reset writes the base back and nudges.
--   Lights: SB's four RectLights hang under Mesh_Frindge and light only the hair and head. A preset adds point lights
--   of its own to the studio around EVE (candelas in the range of the old closet's closet/ui/lights.lua, 8 to 40, on
--   the light pivot in SB's frame at yaw 0: a front key, a side fill, back rims at body and head height),
--   with SB's hair lights dimmed (DIM of each one's Intensity read at the first use) so ours light her. Both times the
--   factor, one of LEVELS (near dark to strongly lit, x2 a step). The factor also scales SB's body spot lights (BODY,
--   each from its Intensity read at the first use): they light her body (Ch_Fill_SpotLight 400), so a factor on the
--   hair lights and ours alone only dimmed her slightly. Each factor change logs 'camera: brightness <factor>'.
--   game: SB's own, none added; studio: a white key, fill and rim; warm: a warm key and fill; cool: a cool key and
--   fill; rim: two strong back lights and a weak key, SB's rim lights kept. Starting values to tune in game, not game
--   facts. Ours go on a preset change, on stop (page close, tab change, coop off) and with the studio (a map change
--   frees it: no call then).
--   The light pivot (rig): SB's yaw orbits the camera and Ch_Light_Root together, so SB's body lights (HELD) and ours
--   hang under a SceneComponent of ours that SB's yaw never turns: the light stays where it is while the view turns.
--   stop() puts SB's lights back on Ch_Light_Root and takes the pivot off.
-- The lighting rule (Schizo 1 Dec 2026): the preset, factor, spin and lift change in the camera mode (Camera/Lighting)
-- only and hold on every page, list, the Hair Salon and SB's own view, across a menu reopen and a game restart (FILE),
-- until a reset in the camera mode. Before any set and after that reset: game x1, spin 0, lift 0 (SB's own lights at
-- SB's place). No page, list or row changes them; keep() puts them on a studio where the camera does not tick.
-- Zoom and yaw steps go from the studio's live values (SB's own Rotate and Zoom on the right stick move them too); a
-- reset writes 0 and 0. The nudge goes from the live progress and puts that value back.
-- Inputs: the words of closet/equip/page.lua (the keys: J/L turn YAW, U/O zoom ZOOM, I/K raise MOVE; Backspace reset;
-- V and the D-pad the presets, Shift+O/U the factor; C the mode). Shift + I/K held raise, Shift + J/L held pan (SLIDE
-- cm/s); a word made while Shift is held moves nothing (UE4SS may call the plain bind for the same press). A right drag
-- turns (MOUSE degrees a layout unit), a middle drag pans (MPAN cm). On SB's top Equipment screen (tick's top) a left
-- drag pans too once it passed DRAG layout units (a shorter press stays a click) and each mouse wheel notch zooms ZOOM
-- (up in), also outside the camera mode. In the camera mode only (Schizo 3 Dec 2026: 'LT + right stick pans'): the
-- right stick alone turns (X: the yaw of J/L and the right drag, TURN degrees a second at full) and zooms (Y: up in,
-- ZRATE a second at full, from the live value); LT held (pressed past PRESS, let go under RELEASE) + the right stick
-- pans (X) and raises (Y) (SLIDE cm/s at full) and turns or zooms nothing. DEAD of each stick axis and trigger is
-- ignored. LT and RT alone zoom no more: LT is the pan modifier and the right stick's Y zooms. SB's own right stick
-- turn and zoom is paused natively by the page: the stick hold zeroes UI_RightStick_XAxis (+0x410) and _YAxis (+0x414)
-- of the input singleton before FUN_141dbe790 reads them in SB's Equipment tick (X its turn, Y its zoom) [V Ghidra
-- 3 Dec 2026]. With Square (pad X) held LT and RT step the factor on their press instead (the first Square seen held
-- in a camera mode session logs once); Square wins over LT. Each mouse wheel notch zooms ZOOM (up in). The left stick
-- is never read (it walks SB's list). L3's press toggles the mode; R3 is read by closet/equip/page.lua only (its
-- camera reset). The first mode on logs the pad's mapping (once a Lua load: one camera a load).
-- The light around her (the camera mode only, aim): the words light_left and light_right (the Left and Right arrows)
-- turn the pivot SPIN degrees, light_raise and light_lower (Page Up, Page Down) raise it RAISE cm; Square held + the
-- right stick turns (X) and raises (Y) it, LT held or not; a Shift + right drag too. Outside the camera mode a Shift +
-- right drag turns the view and the words do nothing.
-- The preset, factor, spin and lift are written to FILE (preset \t factor \t spin \t lift) at each change (a held
-- stick or drag once it stops) and read before the first tick or word.
-- reset(): pose 0; in the camera mode also the lighting back to SB's own (logged, the file written).
-- forget() (Reset Stellar Closet): pose 0, SB's lights back, Game at x1, the file cleared. stop() (the page forgets or
-- coop off): SB's lights and carrier back and our lights off a studio that still lives, pose 0, mode off; the preset
-- stays and goes on again at the next tick. A studio that changed (by full name) is read again. The first engine
-- error logs once.
-- o: {studio=fn -> actor|nil, store (save, load, clear; nil: no file), pad_bits=fn -> bits (1 X: Square, 2 L3),
-- pad_levels=fn -> right stick x, y, LT, RT, left stick x, y (closet/native.lua's; the left stick is never read here),
-- held_keys=fn -> bits (1 right mouse, 2 middle, 4 Shift, 8 I, 16 J, 32 K, 64 L, 512 left mouse), mouse_wheel=fn ->
-- notches since the last call, pointer=fn -> x, y, log}
-- shot(): the studio's CineCamera for closet/thumbs.lua's snap and make: {at=its world location, look=LOOK cm along
-- its front, tanv=the tangent of its vertical half-angle, fov=its FieldOfView, rot=its rotation, cam=the component},
-- or nil (no studio, no camera, an engine error: logged once).
-- FieldOfView is the horizontal angle (2*atan(SensorWidth/2/focal)), so tanv=tan(FieldOfView/2)*SensorHeight/
-- SensorWidth from its Filmback; a Filmback that does not read gives SENSOR (13.5/24).
-- Cam.new(o) -> {tick(dt, top, view), keep(), word(w) -> bool, mode() -> bool, toggle(), reset(), shot() -> {at, look,
-- tanv}|nil, body() -> the studio's Mesh_Body|nil, frame(head), top_view(), light() -> preset, factor, spin, lift,
-- forget(), stop()}.
-- Facts:
--   ASBStudioActor.TargetSplineProgress float +0x810 (clamped 0..1), TargetCameraRotationYaw float +0x820, written by
--     reflected name [V pass2; P3 log step 4: damped, moves in SB's list only].
--   FUN_1424c3d30 collects the SceneComponents tagged L"Spline_Root" (string 0x145d00998); FUN_1424c41c0 turns them by
--     the yaw and keeps their RelativeLocation [V pass2]. Z+20 on them holds and moves the camera after a 0.002
--     TargetSplineProgress nudge [V probe log P5 PAN, NUDGE].
--   RectLightComponents CH_Hair_RectLight, Hair_RectLight_Right, Hair_Rim_RectLight_Left, Hair_Rim_RectLight_Right on
--     the studio, Intensity 15/10/5/5, LightColor bytes, Mobility 2.
--   SpotLightComponents on the studio under Ch_Light_Root, Light and Mesh_Frindge, Mobility 2; BODY
--     names those that light EVE (not BG_Light, Stage_*, SpotLight_Item_*, SpotLight_ACC*, *_notuse).
--   ULightComponent.SetIntensity (params 0x146e52ca0) and SetLightColor(FLinearColor, bSRGB) (params 0x146e52cf0)
--     [R closet/ui/lights.lua, read in Ghidra 26 Nov 2026]; bSRGB false keeps the bytes given (FLinearColor
--     ToFColor(false) [UE source]). USceneComponent.K2_SetRelativeLocation(NewLocation, bSweep, SweepHitResult,
--     bTeleport) [R closet/ui/lights.lua params 0x146e68370]; K2_SetRelativeRotation(NewRotation, bSweep, SweepHitResult,
--     bTeleport) (FFunctionParams 0x146e68410, params 0x146649fa0, read in Ghidra on 1 Dec 2026).
--   Our lights, as the old closet's closet/ui/lights.lua added them (read in Ghidra 26 Nov 2026, tested in game):
--     /Script/Engine.PointLightComponent (FUN_1448e6280); AActor.AddComponentByClass(Class, bManualAttachment,
--     RelativeTransform, bDeferredFinish) (params 0x146e19150) deferred, then FinishAddComponent(Component,
--     bManualAttachment, RelativeTransform) (params 0x146e193d0, attaches to the actor's root); KismetMathLibrary
--     MakeTransform (params 0x146e42e90); SetMobility (params 0x146e68870, 2 Movable, before the setters);
--     SetIntensityUnits (params 0x146e53700, 1 Candelas); SetSourceRadius (params 0x146e62140); SetCastShadows
--     (params 0x146e53350); SetAttenuationRadius (params 0x146e536b0, Movable and registered only);
--     K2_DestroyComponent(Object) (params 0x146e1be50). Placed in the world by
--     USceneComponent.K2_SetWorldLocationAndRotation(NewLocation, NewRotation, bSweep, SweepHitResult, bTeleport)
--     [R core/actors.lua:141, closet/thumbs.lua:278]. EVE's place: the studio's MeshBody (+0x358, Mesh_Body
--     [V pass2]) by K2_GetComponentLocation (native entry 0x14664bb30 [R closet/thumbs.lua]).
--   The studio camera: the CineCameraComponent named CineCamera under Root, FieldOfView 29.8629;
--     class registered by FUN_143d90260 in /Script/CinematicCamera [V pass2]. UCameraComponent.FieldOfView (name
--     0x145b2b848, next to SetFieldOfView and GetFieldOfView) and USceneComponent.GetForwardVector (native entry
--     0x14664b980, name 0x14657c500) read in Ghidra on 29 Nov 2026; K2_GetComponentLocation (native entry
--     0x14664bb30) [R closet/thumbs.lua]. A SceneCapture2D there wrote a 512x640 PNG while paused.
--   UCineCameraComponent.Filmback (FCameraFilmbackSettings, name 0x14620f5a0, property record 0x14620ffb0, offset
--     0x8ec; the older FilmbackSettings, name 0x145b50b40, is at 0x8e0) read in Ghidra on 29 Nov 2026; its
--     SensorWidth 24 and SensorHeight 13.5 read by these names in Lua. FUN_1424c5fe0 writes
--     SensorHeight (+0x8f0) 13.5 and SensorWidth (+0x8ec) 13.5*min(aspect, UIStudioAspectRatioMaxium, default
--     1.7778) (Ghidra, 29 Nov 2026).
local U=require('core.unreal')
local Cam={}
Cam.LIGHTS={'game','studio','warm','cool','rim'}
-- The light factor's levels, x2 a step: 0.03 near dark to 8 strongly lit (SB uses auto exposure: a smaller range
-- showed little). Starting values to tune in game.
Cam.LEVELS={0.03,0.06,0.125,0.25,0.5,1,2,4,8}
Cam.FILE='coop-closet-studio.txt'
Cam.YAW,Cam.ZOOM,Cam.MOVE=10,0.1,5 -- A J or L press in degrees, a U or O press or wheel notch, an I or K press in cm.
-- cm/s: Shift + I/J/K/L held and the stick at full. 100 pushed EVE to the screen's edge in 1.5 s (game check of
-- 6b1fa8d): about a tenth of the frame a second now.
Cam.SLIDE=20
Cam.PAN=40 -- cm either way, pan and height: EVE stays in the frame. shortcut: by the game check's 100 cm edge.
Cam.ZRATE=0.5 -- TargetSplineProgress a second at full: the right stick's Y (camera mode), a trigger (a region page).
Cam.DEAD=0.2 -- of each stick axis and trigger; the rest rescaled to 0..1.
-- A trigger's brightness press (Square held): pressed above PRESS, let go below RELEASE, so a slow pull that wavers
-- around one level gives one step (game log of b2183eca: one slow press stepped 4 times).
Cam.PRESS,Cam.RELEASE=0.3,0.15
Cam.MOUSE,Cam.MPAN=0.25,0.05 -- degrees a right drag turns, cm a middle drag pans, per layout unit.
Cam.NUDGE,Cam.NUDGE_BY=true,0.002 -- [P5 NUDGE yes]
Cam.NUDGE_T=0.1 -- s the nudge stays on after the last carrier write (about 6 frames).
Cam.TAG='Spline_Root' -- [V pass2 string 0x145d00998]
Cam.LIGHT_ROOT='Ch_Light_Root' -- The Spline_Root component SB's lights hang under.
Cam.SCENE='/Script/Engine.SceneComponent'
Cam.RECT='/Script/Engine.RectLightComponent'
Cam.SPOT='/Script/Engine.SpotLightComponent'
Cam.CINE='/Script/CinematicCamera.CineCameraComponent' -- The studio camera's class [V pass2 FUN_143d90260].
Cam.POINT='/Script/Engine.PointLightComponent' -- [R closet/ui/lights.lua: FUN_1448e6280]
Cam.MATH='/Script/Engine.Default__KismetMathLibrary' -- MakeTransform [R closet/ui/lights.lua: params 0x146e42e90]
Cam.LOOK=100 -- cm along the camera's front: the look point closet/thumbs.lua's aim turns the capture to.
Cam.SENSOR=13.5/24 -- SensorHeight over SensorWidth when the Filmback does not read.
Cam.NAMES={CH_Hair_RectLight=true,Hair_RectLight_Right=true,Hair_Rim_RectLight_Left=true,
    Hair_Rim_RectLight_Right=true}
-- SB's body lights whose parent is Ch_Light_Root: Ch_Fill_SpotLight1, Ch_Main_Sub_SpotLight and
-- Ch_R_Rim_SpotLight1 hang under them and go along.
Cam.HELD={Ch_Back_Rim_SpotLight=true,Ch_Fill_SpotLight=true,Ch_L_Rim_SpotLight=true,Ch_Main_SpotLight=true,
    Ch_R_Rim_SpotLight=true}
Cam.DRAG=8 -- Layout units a left press moves before it pans: a shorter press stays a click.
-- Degrees a second the right stick at full turns the view: in the camera mode and on a region page (tick's view).
-- shortcut: a starting value, not SB's own rate; tune at the game check.
Cam.TURN=90
-- TargetSplineProgress the Head page frames her head at (its open; its close puts the zoom from before back): the
-- 0.85 of the spline (game check 1 Dec 2026: 0.6 frames her upper body, its end, 1, is an extreme close-up, the face then sits behind the list and
-- the detail text) [V camera.lua facts: TargetSplineProgress clamped 0..1, the zoom in is up]. shortcut: a value seen
-- in game, to tune; frame() logs the camera's place.
Cam.HEAD=0.85
-- Game check of 43ebf5e7: on our Presets tile the camera showed SB's close-up of a slot (her chest, head cut
-- off). SB's tile focus handler FUN_141dd1d00 is bound to its own 13 tiles only (FUN_141dd08a0 in FUN_141dcffd0). It
-- writes the tile's SlotType (+0xb4) into the BP's SlotType, CurrSlotType (FUN_141dd2b30) and EnumSlotType
-- (FUN_141dc49e0) [V Ghidra 2 Dec 2026]. Our copy has no such binding, so SB's last camera stays. top_view() frames her
-- whole body there: TargetSplineProgress TOP on Spline_Eve, reached as a zoom step is. 0 is the far end of the spline
-- (HEAD's note: 0.6 her upper body, 1 an extreme close-up; game check of 9c3b2088: 10 wheel notches up from SB's top
-- view gave a head close-up).
-- shortcut: the end of the spline, not SB's own top view read; tune at the game check from the 'top view' line.
Cam.TOP=0
-- The spline SB's studio camera goes along for EVE (tag Spline_Eve, an SBCineCameraSplineComponent under Spline_Root).
-- SB's studio tick (FUN_1424c3960) re-poses through FUN_1424c5380(studio, &LastSplineComponentTag
-- +0x818, progress), which finds the spline by that tag (FUN_1424c51d0: component by tag) and does nothing for None,
-- LastSplineProgress (+0x814) left as is [V Ghidra 1 Dec 2026]. On the slot grid and our pages the tag is None (game
-- log: 'spline None', 'progress 1.000 last 0.000'), so a framing names it until LastSplineProgress reaches it.
Cam.SPLINE='Spline_Eve'
-- A zoom step from the tag None (SB's top view is not on Spline_Eve) starts from SB's view, not from
-- TargetSplineProgress: the progress of the Spline_Eve point nearest the CineCamera. SB poses the camera at the world
-- point of the spline's Position curve (+0x538) at input key clamp(progress, 0, 1) * span, span the point count (+0x540)
-- less 1, or the count for a closed loop (byte +0x619) [V Ghidra FUN_1424c5380 at 0x1424c544d-0x1424c5485, 1.0 at
-- 0x14674f988]. USplineComponent.FindInputKeyClosestToWorldLocation (exec 0x1449460c0) finds the key on that curve
-- (+0x538) from a world place; GetNumberOfSplinePoints (exec 0x14494d050) reads +0x540, IsClosedLoop (exec
-- 0x14494fec0) +0x619 [V Ghidra 2 Dec 2026]. Spline_Eve is found by its tag as FUN_1424c51d0 finds it.
Cam.SPLINE_CLASS='/Script/Engine.SplineComponent'
-- One owner of the zoom (game check of 31ad7ca8: the first camera mode after the menu opened logged a 'zoom from SB's
-- view' and a 'head framing reached' line each frame of the right stick; its turn and pan did not follow). SB's studio
-- tick turns the Spline_Roots on a yaw change (FUN_1424c41c0) and then re-poses the camera through FUN_1424c5380 by
-- LastSplineComponentTag, which writes the tag only when it finds that spline (FUN_1424c51d0) [V Ghidra FUN_1424c3960
-- at 0x1424c3ae1 and 0x1424c3b4b; FUN_1424c5380 skips at 0x1424c53fb, writes +0x818 at 0x1424c542f; 3 Dec 2026]: SB
-- never writes None back once a spline is named. With the tag None no turn, zoom or pan of ours moves the camera. So
-- the first turn, zoom, pan, reset or kept yaw of ours on the tag None names Spline_Eve from SB's view (Last and Target
-- the view's progress) and the tag stays named: no read of the view each frame, no tag put back. The entries that
-- worked came after SB's list had named its spline (the 04:56 log entry, after the suit list at 04:55:32). The
-- kept yaw: the yaw of our last turn (camera mode, the keys, a drag, a region page's stick) or of SB's own right stick
-- on its list holds on every menu. SB's camera set of a list open or close (FUN_141dbeed0 from FUN_141dc0110 and
-- FUN_141db6680) and of a studio show (FUN_1424bfaa0) call FUN_1424c3ee0 (0x141dbefcd, 0x1424bfc46), which turns the
-- Spline_Roots to 0 keeping their RelativeLocation and writes 0 to TargetCameraRotationYaw and LastCameraRotationYaw
-- (+0x820, +0x824) in one 8-byte write (0x1424c419a, RBP zeroed at 0x1424c3f1c) [V Ghidra 3 Dec 2026]. A yaw at 0 with
-- its Last at 0 while ours is kept is that reset: the kept yaw goes back with LastCameraRotationYaw SNAP off it, so
-- SB's tick turns to it at once (a gap over 0.001 turns, one over 0.01 is damped: FUN_1424c3960 at 0x1424c3ab2 and
-- 0x1424c3abb, 0.001 at 0x14674f274, 0.01 at 0x14674f354) and re-poses. Any other yaw SB wrote is kept. The pan and
-- height stay on the carrier (SB keeps its RelativeLocation); the zoom is the menu's (SB's list, the head framing, the
-- top view, SB's zoom).
Cam.SNAP=0.005
-- SB's camera glide (game check of 42fd72e1, a trace build on 3 Dec 2026): at a list open and at its close SB moves
-- the CineCamera itself (its parent is the studio's Root, not a Spline_Root) back to its yaw 0 place over about a
-- second. TargetCameraRotationYaw, LastCameraRotationYaw, both progresses and every Spline_Root stay as they were. At
-- the open SB's camera set follows and the kept yaw goes back (above); at the close nothing follows, so the view stayed
-- at yaw 0 with the kept yaw written. No Blueprint call moves it (hooks on MoveComponentTo and the SceneComponent
-- K2_Set*/K2_Add* rotation calls logged none). shortcut: the native mover is not read in Ghidra; read it if the
-- re-pose below shows a wobble in game. With a kept yaw and SB's studio still (Target and Last equal, yaw and
-- progress, no turn, zoom, pan or nudge of ours), a CineCamera RelativeRotation yaw that moved more than GLIDE degrees
-- since the last pass is SB's glide: LastCameraRotationYaw goes SNAP off the yaw, so SB's tick turns the Spline_Roots
-- there and re-poses the camera on the spline (FUN_1424c3960 calls FUN_1424c41c0, then FUN_1424c5380, which writes
-- the camera's relative place and rotation from the spline [V Ghidra 3 Dec 2026]). With yaw 0 the glide ends where
-- SB's own pose is, so nothing is done without a kept yaw.
Cam.GLIDE=0.05
-- Game check of c4964a5b (4 Dec 2026, log at 06:06:47): a left click on our Presets tile with the grid focus on SB's
-- Exospine tile showed the slot's torso close-up. Our top view was reached (LastSplineProgress 0 on Spline_Eve) 110 ms
-- after the click. SB's refill for its tile's focus change ran 60 ms after our open. The Exospine slot names no spline
-- (FUN_141dbf310: Spline_EVE for slot types 1/6/7, Spline_Lily 9, Spline_Adam 10, else None). FUN_1424c5380 does
-- nothing for None (FUN_1424c51d0 finds no component) [V Ghidra 4 Dec 2026]. So SB poses that close-up another way
-- (its Blueprint, or the studio LevelSequence FUN_1424bed50 spawns: not readable in Ghidra). SB's studio tick
-- (FUN_1424c3960) re-poses only while |TargetSplineProgress - LastSplineProgress| > 0.001 or the yaw gap is over 0.001
-- [V Ghidra 4 Dec 2026]: with the top view reached it never re-poses after SB's mover. So the top view holds from
-- top_view() until top_view(false) (the grid focus on another tile), a Head page framing or stop(). While it holds,
-- with TOP reached and nothing of ours due, a CineCamera RelativeLocation moved over TOP_HOLD cm, or RelativeRotation or
-- FieldOfView over GLIDE degrees, since the last pass is SB's mover (FUN_1424c5380 also writes the CineCamera's +0x968
-- and +0x914 from the spline's curves +0x648 and +0x660 [V Ghidra 4 Dec 2026], so a lens change counts); once it is still for a pass LastSplineProgress goes NUDGE_BY off
-- TOP, so SB's tick re-poses on Spline_Eve. shortcut: the mover is not read; the probe lines (page.lua's 'presets
-- open' and 'presets refill', +PROBE_T s) name what moves it at the next game check.
Cam.TOP_HOLD=0.5
Cam.REACH_N=300 -- applies (frames) a framing may take before one 'not reached' line names the values.
-- s after a Head page row's probe line (probe) that the second line reads the studio again: SB's damping has moved it.
Cam.PROBE_T=1
-- The studio's face component the probe names the mesh of: Mesh_Face_Jali, not EVE's Mesh_Face [R closet/equip/
-- studio.lua NAMES; a game log: BP_Studio_GameMenu_2.Mesh_Face_Jali]; its class [R closet/head/wear.lua].
local FACE,SKINNED='Mesh_Face_Jali','/Script/Engine.SkeletalMeshComponent'
-- Moving the light around her (the pivot, camera mode only): SPIN degrees a Left or Right arrow, RAISE cm a Page Up or
-- Page Down; SPIN_RATE degrees and LIFT_RATE cm a second with Square held and the right stick at full; MSPIN degrees
-- and MLIFT cm a layout unit of a Shift + right drag. The height within LIFT either way. Starting values to tune in game.
Cam.SPIN,Cam.RAISE,Cam.SPIN_RATE,Cam.LIFT_RATE,Cam.MSPIN,Cam.MLIFT,Cam.LIFT=15,10,90,40,0.5,0.2,100
Cam.BODY={Ch_Back_Rim_SpotLight=true,Ch_Fill_SpotLight=true,Ch_Fill_SpotLight1=true,Ch_L_Rim_SpotLight=true,
    Ch_Main_SpotLight=true,Ch_Main_Sub_SpotLight=true,Ch_R_Rim_SpotLight=true,Ch_R_Rim_SpotLight1=true,
    Leg_Rim_SpotLight=true,Leg_Rim_SpotLight1=true,Hair_SpotLight_Left=true}
-- Our lights: a SOURCE cm source, radius 2.5 REACH. Candelas in the old closet's tested range (closet/ui/lights.lua:
-- 8 to 40), placed near her so they light the whole body. Starting values to tune in game (SB uses auto exposure).
Cam.SOURCE,Cam.REACH=20,300
Cam.ADDED={game={},
    studio={{'key',{1,1,1},40},{'fill',{0.85,0.92,1},15},{'rim_l',{1,1,1},30}},
    warm={{'key',{1,0.72,0.45},40},{'fill',{1,0.8,0.6},12}},
    cool={{'key',{0.55,0.75,1},40},{'fill',{0.6,0.8,1},12}},
    rim={{'rim_l',{1,1,1},40},{'rim_r',{1,1,1},40},{'key',{1,1,1},8}}} -- {place, colour R G B, candelas}
-- Each place in cm from the light pivot (Ch_Light_Root's base, about her chest) in SB's frame at yaw 0: the camera on
-- -X (measured in game: CineCamera relLoc (-294.2, 24.7, 581.9), Ch_Light_Root relLoc (-31.0, 15.5, 559.0)),
-- so X away from the camera, Y its right, Z up. The key in front of her, left and above; the fill in front and right
-- at her height; the rims behind her, high, either side. Starting values to tune in game.
local PLACES={key={-120,-100,40},fill={-110,130,-20},rim_l={90,-80,60},rim_r={90,80,60}}
local RIM={Hair_Rim_RectLight_Left=true,Hair_Rim_RectLight_Right=true}
local WHITE={255,255,255}
Cam.DIM=0.3 -- SB's hair lights under one of our presets: ours light her.
-- Each preset's multiplier of SB's hair lights: their intensity and colour bytes from SB's own (base {i, col}).
local PRESETS={
    game=function(_,b) return b.i,b.col end,
    studio=function(_,b) return b.i*Cam.DIM,WHITE end,
    warm=function(_,b) return b.i*Cam.DIM,{255,200,150} end,
    cool=function(_,b) return b.i*Cam.DIM,{170,205,255} end,
    rim=function(name,b) return b.i*(RIM[name] and 1 or Cam.DIM),b.col end}

local KEEP_RELATIVE=0 -- EAttachmentRule::KeepRelative [V Ghidra 0x1465480e0: KeepRelative 0, KeepWorld 1, SnapToTarget 2].
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
-- The dead zone off a stick axis or trigger, the rest rescaled (closet/ui/camera.lua's rule).
local function dead(v)
    v=tonumber(v) or 0
    if math.abs(v)<=Cam.DEAD then return 0 end
    return (v>0 and 1 or -1)*(math.abs(v)-Cam.DEAD)/(1-Cam.DEAD)
end
-- The level nearest f by ratio; 1 for no number.
local function snap(f)
    f=tonumber(f)
    if not f or f~=f or f<=0 then return 1 end
    local best=1
    for _,l in ipairs(Cam.LEVELS) do if math.abs(math.log(f/l))<math.abs(math.log(f/best)) then best=l end end
    return best
end
function Cam.new(o)
    local log=o.log or function() end
    local self={}
    local pan,height=0,0
    local dyaw,dzoom,zero=0,0,false -- Steps due on the live yaw and progress; zero: both to 0 (reset).
    local saved=nil -- The live progress before the nudge, while it is on.
    -- SB's own lights until the lighting is set in the camera mode (Schizo 1 Dec 2026; before: 'studio', note 36).
    local preset,factor='game',1
    local on=false -- The camera mode.
    local framed=nil -- The zoom before the Head page framed her head (frame), or nil.
    -- While framed: {tsp, yaw} the last apply left. A change no input of ours made is put back (game check of
    -- 8ed5d184: the Head page's 'Face: None' row moved the framing). shortcut: who writes it is not read in Ghidra;
    -- the one-shot line names the values.
    local hold,hold_said=nil,false
    -- A framing (on or off) or the top view until LastSplineProgress reaches it: {goal, n applies, done (reached
    -- said)}.
    local want=nil
    local top=false -- The whole-body view due (top_view()).
    -- The top view held (Cam.TOP_HOLD's note) until top_view(false), a Head page framing or stop(); top_at: the
    -- CineCamera's {RelativeLocation, RelativeRotation} at the last still pass, nil after a write of ours; top_moved:
    -- SB moved it since; top_said: its line said (one a Lua load).
    local top_hold,top_at,top_moved,top_said=false,nil,false,false
    local kept=nil -- The kept yaw (Cam.SNAP's note), nil before our first turn and after a reset.
    local named_said,kept_said=false,false -- The spline named, the kept yaw put back: one line each a Lua load.
    local took_said=false -- A yaw of SB's taken as the kept one: one line a Lua load.
    -- The CineCamera's RelativeRotation yaw at the last still pass (Cam.GLIDE), nil when that pass was not still; its
    -- line said (one a Lua load).
    local glide_y,glide_said=nil,false
    local carrier_said=false -- The carrier hold's line said (once while framed).
    local probe_t,probe_tag=nil,nil -- The probe's second line due in probe_t s.
    local said_studio -- probe's line (below).
    local loaded=false -- The file read.
    -- at: {a=actor, full, roots={{c, base}}, light={c, base} (Ch_Light_Root's), lights={{c, name, i, col}},
    -- spots={{c, name, i}}, pivot (nil: not made yet, false: none), held={SB's lights on it}} for the studio last read.
    local at=nil
    -- Our lights on it {{c, def}}; built: the preset they are for (nil: none built); restep: their factor due.
    local added,built,restep={},nil,false
    local carrier,lit,nudged=false,false,false -- Writes due; the nudge on.
    local aimed,unsaved=false,false -- The pivot's write due; spin or lift not in the file yet (a held input).
    local nudge_t=0 -- s the nudge stays on.
    local flip=false -- The nudge written at the last carrier write (off: the live progress).
    local l3,lt,rt=0,false,false -- The last L3 bit and trigger presses.
    local px,py=nil,nil -- The mouse at the last tick while a drag button was held.
    local down,dragging=nil,false -- Where the left press started; past DRAG from there (a pan, no click).
    local wheel_n=0 -- The wheel notches the last tick read (the page counts one as input).
    local spin,lift=0,0 -- The light pivot's yaw (degrees) and height (cm) from SB's place.
    local said=false -- An engine error logged.
    local square=false -- Square seen held in this camera mode session (logged).
    local map_said=false -- The pad's mapping in the camera mode logged.

    local function full(x) return U.text(x:GetFullName()) end
    -- A trigger level pressed (was: pressed at the last tick: released only under RELEASE).
    local function pressed(was,v) v=tonumber(v) or 0; if was then return v>=Cam.RELEASE end return v>Cam.PRESS end
    local function fail(why) if not said then said=true; log('camera: '..tostring(why)) end end
    -- The studio read: its carrier and lights with SB's values, its camera and EVE's body, once a studio (by full
    -- name). A new studio drops our lights on the old one with no call (they went with it).
    local function studio()
        local a=U.valid(o.studio and o.studio())
        if not a then return nil end
        -- The studio's own object kept (closet/equip/studio.lua checks its full name once a pass), so the
        -- same object is the same studio; a new one is read by its full name.
        if at and rawequal(at.a,a) then return at end
        local name=full(a)
        if at and at.full==name and U.valid(at.a) then at.a=a; return at end
        at={a=a,full=name,roots={},lights={},spots={},held={}}
        added,built={},nil
        U.each(a:GetComponentsByTag(U.find(Cam.SCENE),FName(Cam.TAG)),function(_,c)
            c=U.valid(c)
            if c then local r=c.RelativeLocation; at.roots[#at.roots+1]={c=c,base={X=r.X,Y=r.Y,Z=r.Z}} end
        end)
        U.each(a:K2_GetComponentsByClass(U.find(Cam.RECT)),function(_,c)
            c=U.valid(c)
            local n=c and U.text(c:GetFName())
            if n and Cam.NAMES[n] then
                local col=c.LightColor
                at.lights[#at.lights+1]={c=c,name=n,i=c.Intensity,col={col.R,col.G,col.B}}
            end
        end)
        pcall(function()
            U.each(a:K2_GetComponentsByClass(U.find(Cam.SPOT)),function(_,c)
                c=U.valid(c)
                local n=c and U.text(c:GetFName())
                if n and Cam.BODY[n] then at.spots[#at.spots+1]={c=c,name=n,i=c.Intensity} end
            end)
        end)
        carrier=pan~=0 or height~=0
        lit=preset~='game' or factor~=1
        for _,r in ipairs(at.roots) do if U.text(r.c:GetFName())==Cam.LIGHT_ROOT then at.light=r end end
        return at
    end
    local function set_light(l,i,col)
        l.c:SetIntensity(i)
        l.c:SetLightColor({R=col[1]/255,G=col[2]/255,B=col[3]/255,A=1},false)
    end
    -- Our lights off the studio s while both live.
    local function clear(s)
        for _,l in ipairs(added) do
            pcall(function() if U.valid(l.c) and U.valid(s.a) then l.c:K2_DestroyComponent(s.a) end end)
        end
        added,built={},nil
    end
    local function attach(c,parent)
        c:K2_AttachToComponent(parent,FName('None'),KEEP_RELATIVE,KEEP_RELATIVE,KEEP_RELATIVE,false)
    end
    -- The pivot at Ch_Light_Root's base, turned by spin and raised by lift.
    local function aim_pivot(s)
        local b=s.light.base
        s.pivot:K2_SetRelativeLocation({X=b.X,Y=b.Y,Z=b.Z+lift},false,{},false)
        s.pivot:K2_SetRelativeRotation({Pitch=0,Yaw=spin,Roll=0},false,{},false) -- [V Ghidra params 0x146649fa0]
    end
    -- SB's yaw turns every Spline_Root component [V Ghidra FUN_1424c41c0, cached once by FUN_1424c3d30] and the
    -- CineCamera goes along the turned Spline_Eve [V Ghidra FUN_1424c5380], so SB's body lights under Ch_Light_Root
    -- orbited with the camera (Schizo's video of 1 Dec 2026). A pivot of ours carries them instead: a SceneComponent on
    -- the actor's root, not tagged (SB's yaw never turns it), at Ch_Light_Root's base. They keep their relative place
    -- (KeepRelative), SB's own place around her at yaw 0. An engine error logs once: SB's lights stay on SB's root.
    local function rig(s)
        if s.pivot~=nil then return end
        s.pivot=false
        if not (s.light and U.valid(s.light.c)) then return end
        local ran,why=pcall(function()
            local id=U.find(Cam.MATH):MakeTransform({X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
            local p=assert(U.valid(s.a:AddComponentByClass(U.find(Cam.SCENE),false,id,true)),'no pivot added')
            s.a:FinishAddComponent(p,false,id)
            s.pivot=p
            aim_pivot(s)
            for _,l in ipairs(s.spots) do
                if Cam.HELD[l.name] and U.valid(l.c) then attach(l.c,p); s.held[#s.held+1]=l.c end
            end
        end)
        if not ran then fail('lights not held: '..tostring(why)) end
    end
    -- SB's lights back on Ch_Light_Root (their relative place kept, so SB's own) and the pivot off.
    local function unrig(s)
        local root=s.light and U.valid(s.light.c)
        pcall(function()
            for _,c in ipairs(s.held) do if root and U.valid(c) then attach(c,root) end end
        end)
        pcall(function() if U.valid(s.pivot) and U.valid(s.a) then s.pivot:K2_DestroyComponent(s.a) end end)
        s.held,s.pivot={},nil
    end
    -- The preset's lights on the studio, as the old closet added them: deferred, Movable before the setters, then
    -- finished on the actor's root.
    local function build(s)
        clear(s)
        built=preset
        local defs=Cam.ADDED[preset] or {}
        if #defs==0 then return end
        local id=U.find(Cam.MATH):MakeTransform({X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
        for _,def in ipairs(defs) do
            local c=assert(U.valid(s.a:AddComponentByClass(U.find(Cam.POINT),false,id,true)),'no light added')
            added[#added+1]={c=c,def=def}
            c:SetMobility(2) -- Movable: before the setters, which a registered Static light refuses.
            c:SetIntensityUnits(1) -- Candelas.
            c:SetIntensity(def[3]*factor)
            c:SetLightColor({R=def[2][1],G=def[2][2],B=def[2][3],A=1},true)
            c:SetSourceRadius(Cam.SOURCE)
            c:SetCastShadows(false)
            s.a:FinishAddComponent(c,false,id)
            local p=PLACES[def[1]]
            if U.valid(s.pivot) then
                attach(c,s.pivot)
                c:K2_SetRelativeLocation({X=p[1],Y=p[2],Z=p[3]},false,{},false)
            else -- No pivot: on the actor's root at the same place (Root is not turned).
                local b=s.light and s.light.base or {X=0,Y=0,Z=0}
                c:K2_SetRelativeLocation({X=b.X+p[1],Y=b.Y+p[2],Z=b.Z+p[3]},false,{},false)
            end
            c:SetAttenuationRadius(2.5*Cam.REACH) -- Movable and registered.
        end
    end
    -- Our lights: off (base), built again on a preset change, their factor on a step. An engine error logs once and
    -- takes them off.
    local function ours_writes(s,base)
        if base then clear(s); return end
        rig(s)
        if built~=preset then build(s)
        elseif restep then
            for _,l in ipairs(added) do if U.valid(l.c) then l.c:SetIntensity(l.def[3]*factor) end end
        end
    end
    local function ours(s,base)
        local ran,why=pcall(ours_writes,s,base)
        restep=false
        if not ran then fail(why); clear(s) end
    end
    -- SB's view as a Spline_Eve progress (Cam.SPLINE_CLASS) while the tag is None, or nil (a spline named, none
    -- found). Read on a zoom step only (no per-frame cost).
    local function view_progress(a)
        local t=a.LastSplineComponentTag
        if t==nil then return nil end
        t=U.text(t)
        if not (t==nil or t=='' or t=='None') then return nil end
        local sp,c
        U.each(a:GetComponentsByTag(U.find(Cam.SPLINE_CLASS),FName(Cam.SPLINE)),function(_,x) sp=sp or U.valid(x) end)
        U.each(a:K2_GetComponentsByClass(U.find(Cam.CINE)),function(_,x) c=c or U.valid(x) end)
        if not (sp and c) then return nil end
        local span=sp:GetNumberOfSplinePoints()-(sp:IsClosedLoop() and 0 or 1)
        if not (type(span)=='number' and span>0) then return nil end
        local at=U.value_of(c:K2_GetComponentLocation())
        local key=sp:FindInputKeyClosestToWorldLocation({X=at.X,Y=at.Y,Z=at.Z})
        if type(key)~='number' or key~=key then return nil end
        return clamp(key/span,0,1)
    end
    -- Cam.SNAP's note: on the tag None, Spline_Eve named, from SB's view where it reads (Last and Target its
    -- progress). The progress to go from.
    local function own(a,tsp)
        local t=a.LastSplineComponentTag
        if t==nil then return tsp end
        t=U.text(t)
        if not (t==nil or t=='' or t=='None') then return tsp end
        local read,p=pcall(view_progress,a)
        if not read then fail(p); p=nil end
        if not named_said then
            named_said=true
            log(("camera: Spline_Eve named from SB's view at progress %s; it stays named for our turns, zooms and "..
                'pans (SB writes a tag only when it finds its spline)'):format(p and ('%.3f'):format(p) or 'unread'))
        end
        a.LastSplineComponentTag=FName(Cam.SPLINE)
        if not p then return tsp end
        a.LastSplineProgress,a.TargetSplineProgress=p,p
        return p
    end
    -- The studio's CineCamera, kept on s (false: none).
    local function cine(s)
        local c=s.cam
        if c==nil or (c and not U.valid(c)) then
            c=false
            U.each(s.a:K2_GetComponentsByClass(U.find(Cam.CINE)),function(_,x) c=c or U.valid(x) or false end)
            s.cam=c
        end
        return c
    end
    -- The writes due on the studio; base: SB's own values back (carrier and lights) and our lights off.
    -- apply's engine writes, made once (a function made each frame was garbage).
    local function apply_writes(s,base)
            local a=s.a
            local tsp=nudged and saved or a.TargetSplineProgress -- The live progress, the nudge left out.
            local restore=false -- SB's camera set reset the kept yaw (Cam.SNAP's note).
            if kept and not base and not zero and dyaw==0 then
                local yw=a.TargetCameraRotationYaw
                if math.abs(yw-kept)>0.01 then
                    if yw==0 and a.LastCameraRotationYaw==0 then restore=true
                    else
                        if not took_said then
                            took_said=true
                            log(("camera: SB's yaw %.1f (last %.1f) taken as the kept yaw over %.1f (one line a Lua "..
                                'load)'):format(yw,a.LastCameraRotationYaw,kept))
                        end
                        kept=yw
                    end
                end
            end
            if framed~=nil and hold and not zero and dyaw==0 and dzoom==0 and not base then
                -- On a restore the yaw is the kept one: the hold corrects from it (not twice).
                local yw=restore and kept or a.TargetCameraRotationYaw
                if math.abs(tsp-hold.tsp)>0.001 or math.abs(yw-hold.yaw)>0.01 then
                    if not hold_said then
                        hold_said=true
                        log(('camera: the head framing moved without us: progress %.3f yaw %.1f, put back to %.3f %.1f')
                            :format(tsp,yw,hold.tsp,hold.yaw))
                    end
                    dzoom,dyaw=hold.tsp-tsp,hold.yaw-yw
                end
            end
            -- The carrier (every Spline_Root) off the place the last apply left with no pan of ours due: put back where
            -- it was, then nudged so SB re-poses (as the zoom).
            local back=false
            if framed~=nil and hold and hold.roots and not carrier and not base then
                for _,r in ipairs(s.roots) do
                    local l=U.valid(r.c) and r.c.RelativeLocation
                    local w=hold.roots[r]
                    if l and w and math.abs(l.X-w.X)+math.abs(l.Y-w.Y)+math.abs(l.Z-w.Z)>0.5 then
                        if not carrier_said then
                            carrier_said=true
                            log(('camera: the head framing carrier %s moved without us: %.1f %.1f %.1f, put back to '..
                                '%.1f %.1f %.1f'):format(U.text(r.c:GetFName()),l.X,l.Y,l.Z,w.X,w.Y,w.Z))
                        end
                        r.c:K2_SetRelativeLocation({X=w.X,Y=w.Y,Z=w.Z},false,{},false)
                        back=true
                    end
                end
            end
            if not base and (zero or dyaw~=0 or dzoom~=0 or carrier or back or restore or top and framed==nil) then
                tsp=own(a,tsp)
            end
            if restore then
                a.TargetCameraRotationYaw,a.LastCameraRotationYaw=kept,kept+Cam.SNAP
                if not kept_said then
                    kept_said=true
                    log(("camera: SB's camera set put the yaw at 0: the kept yaw %.1f back at once (one line a Lua "..
                        'load)'):format(kept))
                end
            end
            -- SB's camera glide (Cam.GLIDE's note): the camera back on the spline at the kept yaw.
            local gy=nil
            if kept and not base and not restore and not zero and dyaw==0 and dzoom==0 and not carrier and not back
                and not nudged and a.TargetCameraRotationYaw==kept
                and math.abs(a.LastCameraRotationYaw-kept)<=0.001
                and math.abs(a.TargetSplineProgress-(a.LastSplineProgress or a.TargetSplineProgress))<=0.001 then
                local c=cine(s)
                local r=c and c.RelativeRotation
                gy=r and r.Yaw
                if gy and glide_y and math.abs(gy-glide_y)>Cam.GLIDE then
                    a.LastCameraRotationYaw=kept+Cam.SNAP
                    if not glide_said then
                        glide_said=true
                        log(("camera: SB moved its camera with the studio still (yaw %.1f to %.1f): back on the "..
                            'spline at the kept yaw %.1f (one line a Lua load)'):format(glide_y,gy,kept))
                    end
                end
            end
            glide_y=gy
            -- Cam.TOP_HOLD's note: SB moved the camera off our reached top view; once it is still, back at TOP.
            if top_hold and not base and framed==nil and not zero and dyaw==0 and dzoom==0 and not carrier
                and not back and not nudged and not top then
                local last=a.LastSplineProgress
                if type(last)=='number' and math.abs(a.TargetSplineProgress-Cam.TOP)<=0.001
                    and math.abs(last-Cam.TOP)<=0.001 then
                    local c=cine(s)
                    local l,r=c and c.RelativeLocation,c and c.RelativeRotation
                    local fov=c and tonumber(c.FieldOfView) or 0
                    if l and r then
                        local w=top_at
                        if w and (math.abs(l.X-w.X)+math.abs(l.Y-w.Y)+math.abs(l.Z-w.Z)>Cam.TOP_HOLD
                            or math.abs(r.Pitch-w.Pitch)+math.abs(r.Yaw-w.Yaw)+math.abs(r.Roll-w.Roll)>Cam.GLIDE
                            or math.abs(fov-w.fov)>Cam.GLIDE) then
                            top_moved=true
                            top_at={X=l.X,Y=l.Y,Z=l.Z,Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll,fov=fov}
                        elseif w and top_moved then
                            top_moved,top_at=false,nil
                            a.LastSplineProgress=Cam.TOP+(Cam.TOP+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY)
                            if not top_said then
                                top_said=true
                                log(('camera: SB moved its camera off our top view (now at %.1f %.1f %.1f yaw %.1f): '..
                                    'back on %s at %.3f (one line a Lua load)'):format(l.X,l.Y,l.Z,r.Yaw,
                                    tostring(U.text(a.LastSplineComponentTag)),Cam.TOP))
                            end
                        elseif not w then
                            top_at={X=l.X,Y=l.Y,Z=l.Z,Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll,fov=fov}
                        end
                    end
                else top_at=nil end
            end
            if zero then
                a.TargetCameraRotationYaw,tsp=0,0
                a.TargetSplineProgress=0
                kept=nil
            elseif dyaw~=0 or dzoom~=0 then
                a.TargetCameraRotationYaw=a.TargetCameraRotationYaw+dyaw
                if dyaw~=0 then kept=a.TargetCameraRotationYaw end
                tsp=clamp(tsp+dzoom,0,1) -- From SB's view on the tag None (own): no jump at the first step.
                a.TargetSplineProgress=tsp
            elseif top and framed==nil then
                -- SB damps from the view (Cam.SPLINE_CLASS) to TOP. A view already at TOP starts a nudge off it:
                -- SB re-poses only while LastSplineProgress differs from the target.
                local read,p=pcall(view_progress,a)
                if not read then fail(p); p=nil end
                p=p or tsp
                if math.abs(p-Cam.TOP)<=0.001 then
                    p=Cam.TOP+(Cam.TOP+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY)
                end
                log(('camera: top view on our Presets tile: progress %.3f to %.3f'):format(p,Cam.TOP))
                a.LastSplineProgress=p
                tsp=Cam.TOP
                a.TargetSplineProgress=tsp
                want={goal=tsp,n=0,done=false}
            end
            if back and Cam.NUDGE then -- The carrier put back: a nudge re-poses the camera from it.
                flip=not (nudged and flip)
                saved=tsp
                a.TargetSplineProgress=flip and tsp+(tsp+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY) or tsp
                nudged,nudge_t=true,Cam.NUDGE_T
            elseif carrier then
                for _,r in ipairs(s.roots) do
                    local b=r.base
                    local dy,dz=base and 0 or pan,base and 0 or height
                    if U.valid(r.c) then r.c:K2_SetRelativeLocation({X=b.X,Y=b.Y+dy,Z=b.Z+dz},false,{},false) end
                end
                if Cam.NUDGE and not base then
                    -- On and off on each write of a run (the first one on): SB re-poses only on a progress change.
                    flip=not (nudged and flip)
                    saved=tsp
                    a.TargetSplineProgress=flip and tsp+(tsp+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY) or tsp
                    nudged,nudge_t=true,Cam.NUDGE_T
                end
            elseif nudged and nudge_t>0 and not base then
                if tsp~=saved then -- A zoom step while nudged: the nudge from the new progress.
                    saved,flip=tsp,true
                    a.TargetSplineProgress=tsp+(tsp+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY)
                end
            elseif nudged then
                a.TargetSplineProgress=tsp
                nudged,saved=false,nil
            end
            if base and nudged then a.TargetSplineProgress=saved; nudged,saved=false,nil end
            hold=framed~=nil and {tsp=nudged and saved or a.TargetSplineProgress,yaw=a.TargetCameraRotationYaw,
                roots={}} or nil
            if hold then
                for _,r in ipairs(s.roots) do
                    local l=U.valid(r.c) and r.c.RelativeLocation
                    if l then hold.roots[r]={X=l.X,Y=l.Y,Z=l.Z} end
                end
            end
            local last=want and not base and a.LastSplineProgress
            if type(last)=='number' then
                local goal=hold and hold.tsp or want.goal
                local tag=U.text(a.LastSplineComponentTag)
                if math.abs(last-goal)<=0.001 then
                    if not want.done then
                        want.done=true
                        log(('camera: head framing reached: last %.3f'):format(last))
                    end
                    if framed==nil then want=nil end -- Reached: the tag stays named (Cam.SNAP's note).
                else
                    if want.done then want.done,want.n=false,0 end -- SB moved it (a view change): reach it again.
                    if tag==nil or tag=='' or tag=='None' then a.LastSplineComponentTag=FName(Cam.SPLINE) end
                    want.n=want.n+1
                    if want.n==Cam.REACH_N then
                        log(('camera: head framing not reached: progress %.3f last %.3f spline %s')
                            :format(a.TargetSplineProgress,last,tostring(U.text(a.LastSplineComponentTag))))
                    end
                end
            end
            if lit then
                local sb=base
                for _,l in ipairs(s.lights) do
                    if U.valid(l.c) then
                        if sb then set_light(l,l.i,l.col)
                        else local i,col=PRESETS[preset](l.name,l); set_light(l,i*factor,col) end
                    end
                end
                for _,l in ipairs(s.spots) do
                    if U.valid(l.c) then l.c:SetIntensity(sb and l.i or l.i*factor) end
                end
            end
    end
    local function apply(base)
        local s=studio()
        if not s then return end
        local ran,why=pcall(apply_writes,s,base)
        carrier,lit,dyaw,dzoom,zero,top=false,false,0,0,false,false
        if not ran then fail(why) end
        ours(s,base)
        if aimed and U.valid(s.pivot) then
            local moved,err=pcall(aim_pivot,s)
            if not moved then fail(err) end
        end
        aimed=false
    end
    local function write()
        unsaved=false
        if not o.store then return end
        local saved,why=o.store.save(preset..'\t'..string.format('%g',factor)..'\t'..string.format('%g',spin)..'\t'
            ..string.format('%g',lift))
        if saved==false then log('camera: '..Cam.FILE..' not written: '..tostring(why)) end
    end
    local function load()
        loaded=true
        local p,f,a,h=((o.store and o.store.load() or '')..'\t\t\t\t'):match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)')
        preset=PRESETS[p] and p or 'game'
        factor=snap(f)
        a,h=tonumber(a),tonumber(h)
        spin=a and a==a and math.abs(a)<=180 and a or 0
        lift=h and h==h and clamp(h,-Cam.LIFT,Cam.LIFT) or 0
        lit,aimed=true,true
    end
    local function next_light(d)
        for i,p in ipairs(Cam.LIGHTS) do
            if p==preset then preset=Cam.LIGHTS[(i-1+d)%#Cam.LIGHTS+1]; break end
        end
        lit=true
        write()
    end
    local function step(sign)
        local i=1
        for k,l in ipairs(Cam.LEVELS) do if l==factor then i=k end end
        local f=Cam.LEVELS[clamp(i+sign,1,#Cam.LEVELS)]
        if f==factor then return end
        factor,lit,restep=f,true,true
        log('camera: brightness '..string.format('%g',factor))
        write()
    end
    local function move(dp,dh)
        if dp==0 and dh==0 then return end
        pan,height=clamp(pan+dp,-Cam.PAN,Cam.PAN),clamp(height+dh,-Cam.PAN,Cam.PAN)
        carrier=true
    end
    local function turn(dy,dz) dyaw,dzoom=dyaw+dy,dzoom+dz end
    -- The light around her: the pivot's yaw by ds (kept in -180..180) and height by dl.
    local function aim(ds,dl)
        if ds==0 and dl==0 then return end
        spin=(spin+ds+180)%360-180
        lift=clamp(lift+dl,-Cam.LIFT,Cam.LIFT)
        aimed,unsaved=true,true
    end
    local function held(bits,b) return bits//b%2==1 end
    -- The camera mode on or off. On: the carrier's base read again (its live location less our offset), so a reset
    -- goes back to where SB has the studio now.
    local function set_mode(v)
        on=v
        if not v then return end
        square=false
        if not map_said then
            map_said=true
            log('camera: the pad in the camera mode (Schizo 3 Dec 2026): the right stick turns (X) and zooms (Y); '..
                'LT held + the right stick pans (X) and raises (Y); Square held + the right stick moves the light; '..
                'Square held + LT or RT steps the brightness')
        end
        local s=studio()
        if not s then return end
        local ran,why=pcall(function()
            for _,r in ipairs(s.roots) do
                if U.valid(r.c) then
                    local l=r.c.RelativeLocation
                    r.base={X=l.X,Y=l.Y-pan,Z=l.Z-height}
                end
            end
        end)
        if not ran then fail(why) end
    end

    -- top: SB's top Equipment screen (no list, no closet page): there a left drag pans and the wheel zooms outside the
    -- camera mode too (on a list they are SB's: a click, its scroll). Measured in game (f_cam 0.5-0.6 KB a pass
    -- idle on a region page, its pointer read each frame): top may be a function answering it, asked only when the
    -- left mouse button is held or the wheel turned.
    -- view: a region page: outside the camera mode the right stick's x turns (TURN) and LT and RT zoom (ZRATE).
    local function truth(v) if type(v)=='function' then return v()==true end return v and true or false end
    function self.tick(dt,top,view)
        dt=clamp(tonumber(dt) or 0,0,0.1)
        nudge_t=nudge_t-dt
        if probe_t then
            probe_t=probe_t-dt
            if probe_t<=0 then probe_t=nil; said_studio(tostring(probe_tag)..' +'..Cam.PROBE_T..' s') end
        end
        if not loaded then load() end
        local bits=o.pad_bits and o.pad_bits() or 0
        local now=bits//2%2 -- L3 [R closet/native.lua M.pad_bits: 2 L3]
        if now==1 and l3==0 then set_mode(not on) end
        l3=now
        local sx,sy,l,r=0,0,0,0
        if o.pad_levels then sx,sy,l,r=o.pad_levels() end -- The right stick and the triggers; never the left stick.
        local pl,pr=pressed(lt,l),pressed(rt,r)
        sx,sy,l,r=dead(sx),dead(sy),dead(l),dead(r)
        local aiming=false -- A held input moved the light this tick (the file waits until it stops).
        if on then
            if held(bits,1) then -- Square (pad X) held [R closet/native.lua M.pad_bits: 1 X]: the triggers step the
                -- factor and the right stick moves the light (X around her, Y up and down). Square wins over LT.
                if not square then square=true; log('camera: Square held') end
                if pr and not rt then step(1) end
                if pl and not lt then step(-1) end
                aim(sx*Cam.SPIN_RATE*dt,sy*Cam.LIFT_RATE*dt)
                aiming=sx~=0 or sy~=0
            elseif pl then move(sx*Cam.SLIDE*dt,sy*Cam.SLIDE*dt) -- LT held: the right stick pans (X) and raises (Y).
            else turn(sx*Cam.TURN*dt,sy*Cam.ZRATE*dt) end -- The right stick alone: X turns, Y zooms (up in).
        elseif view and (sx~=0 or r~=l) then turn(sx*Cam.TURN*dt,(r-l)*Cam.ZRATE*dt) end
        lt,rt=pl,pr
        local keys=o.held_keys and o.held_keys() or 0
        if held(keys,4) then
            local kx=(held(keys,64) and 1 or 0)-(held(keys,16) and 1 or 0) -- L right, J left.
            local ky=(held(keys,8) and 1 or 0)-(held(keys,32) and 1 or 0) -- I up, K down.
            move(kx*Cam.SLIDE*dt,ky*Cam.SLIDE*dt)
        end
        local rmb,mmb,lmb=held(keys,1),held(keys,2),held(keys,512) -- 512 left mouse [R closet/native.lua]
        if lmb then top=truth(top); lmb=top end
        local x,y
        if (rmb or mmb or lmb) and o.pointer then x,y=o.pointer() end
        if not (lmb and x) then down,dragging=nil,false elseif not down then down={x,y} end
        if x and px then
            local dx,dy=x-px,y-py
            if rmb and on and held(keys,4) then -- Shift + right drag in the camera mode: the light (up raises).
                aim(dx*Cam.MSPIN,-dy*Cam.MLIFT)
                aiming=aiming or dx~=0 or dy~=0
            elseif rmb and dx~=0 then turn(dx*Cam.MOUSE,0)
            elseif mmb then move(-dx*Cam.MPAN,dy*Cam.MPAN)
            elseif down then
                dragging=dragging or math.abs(x-down[1])+math.abs(y-down[2])>=Cam.DRAG
                if dragging then move(-dx*Cam.MPAN,dy*Cam.MPAN) end
            end
        end
        px,py=x,y
        local n=o.mouse_wheel and o.mouse_wheel() or 0
        wheel_n=n
        if n~=0 and not on then top=truth(top) end
        if (on or top) and n~=0 then turn(0,n*Cam.ZOOM) end
        if unsaved and not aiming then write() end
        apply()
    end
    function self.word(w)
        if not loaded then load() end -- The file first: a change before it would be lost.
        local shift=o.held_keys and held(o.held_keys() or 0,4)
        local moves={cam_left={-Cam.YAW,0},cam_right={Cam.YAW,0},cam_in={0,Cam.ZOOM},cam_out={0,-Cam.ZOOM}}
        if moves[w] then if not shift then turn(moves[w][1],moves[w][2]) end
        elseif w=='cam_up' or w=='cam_down' then if not shift then move(0,w=='cam_up' and Cam.MOVE or -Cam.MOVE) end
        elseif w=='cam_reset' then return self.reset() or true
        elseif w=='cam_mode' then self.toggle()
        elseif w:find('^light_') and not on then return true -- The lighting is set in the camera mode only.
        elseif w=='light_next' then next_light(1)
        elseif w=='light_prev' then next_light(-1)
        elseif w=='light_up' then step(1)
        elseif w=='light_down' then step(-1)
        elseif w=='light_left' or w=='light_right' or w=='light_raise' or w=='light_lower' then
            aim(w=='light_left' and -Cam.SPIN or w=='light_right' and Cam.SPIN or 0,
                w=='light_raise' and Cam.RAISE or w=='light_lower' and -Cam.RAISE or 0)
            write()
        else return false end
        apply()
        return true
    end
    -- The lighting kept where the camera does not tick (a closet page, the Hair Salon): the file read, a studio that
    -- came read and lit, nothing written otherwise. No page, list or row changes the lights (Schizo 1 Dec 2026: the
    -- Salon's CNS tile lit her brighter under the old owner rule).
    function self.keep()
        if not loaded then load() end
        apply()
    end
    function self.mode() return on end
    function self.wheel() return wheel_n end
    function self.toggle() set_mode(not on); return on end
    -- Zoom and yaw 0, the carrier back on its base and re-posed by the nudge (even with no offset of ours). In the
    -- camera mode the lighting too: SB's own lights at SB's place (game, x1, spin 0, lift 0), the file written.
    function self.reset()
        if not loaded then load() end
        dyaw,dzoom,zero=0,0,true
        pan,height,carrier=0,0,true
        if on then
            preset,factor,lit,restep='game',1,true,true
            spin,lift,aimed=0,0,true
            write()
            log("camera: lighting reset to SB's own")
        end
        apply()
    end
    function self.shot()
        local ran,got=pcall(function()
            local a=U.valid(o.studio and o.studio())
            if not a then return nil end
            local c
            U.each(a:K2_GetComponentsByClass(U.find(Cam.CINE)),function(_,x) c=c or U.valid(x) end)
            if not c then return nil end
            local at,f=U.value_of(c:K2_GetComponentLocation()),U.value_of(c:GetForwardVector())
            local read,ratio=pcall(function() local b=c.Filmback; return b.SensorHeight/b.SensorWidth end)
            if not (read and type(ratio)=='number' and ratio>0 and ratio<math.huge) then ratio=Cam.SENSOR end
            -- Rot, its own rotation (K2_GetComponentRotation, native entry 0x14664bb40 [R closet/thumbs.lua]),
            -- and cam, the component (Make preview copies its look: closet/thumbs.lua's make).
            local r=U.value_of(c:K2_GetComponentRotation())
            return {at={X=at.X,Y=at.Y,Z=at.Z},look={X=at.X+f.X*Cam.LOOK,Y=at.Y+f.Y*Cam.LOOK,Z=at.Z+f.Z*Cam.LOOK},
                tanv=math.tan(math.rad(c.FieldOfView/2))*ratio,fov=c.FieldOfView,
                rot={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},cam=c}
        end)
        if ran then return got end
        if not said then said=true; log('camera: '..tostring(got)) end
        return nil
    end
    -- EVE's body in the studio: its MeshBody (+0x358, Mesh_Body [V pass2]), for Make preview's guide place.
    function self.body()
        local ran,m=pcall(function() local a=U.valid(o.studio and o.studio()); return a and U.valid(a.MeshBody) end)
        return ran and m or nil
    end
    -- The Head page's framing: frame(true) zooms to HEAD and keeps the zoom from before (a second call keeps the
    -- first); frame(false) puts it back. Each logs the progress and the camera's place (shot), so a game check shows
    -- whether HEAD frames her head.
    function self.frame(head)
        if not loaded then load() end
        local s=studio()
        if not s then return end
        local ran,why=pcall(function()
            local live=nudged and saved or s.a.TargetSplineProgress
            if head then
                top_hold,top_at,top_moved=false,nil,false -- The Head page frames her head (Cam.TOP_HOLD's note).
                if framed==nil then framed=live end
                dzoom=Cam.HEAD-live
            elseif framed~=nil then
                dzoom,framed=framed-live,nil
            else return end
            want={goal=live+dzoom,n=0,done=false}
            local c=self.shot()
            log(('camera: head framing %s: progress %.3f to %.3f; camera at %s'):format(head and 'on' or 'off',live,
                live+dzoom,c and ('%.0f %.0f %.0f looking %.2f %.2f %.2f'):format(c.at.X,c.at.Y,c.at.Z,
                (c.look.X-c.at.X)/Cam.LOOK,(c.look.Y-c.at.Y)/Cam.LOOK,(c.look.Z-c.at.Z)/Cam.LOOK) or 'unread'))
        end)
        if not ran then fail(why) end
        apply()
    end
    -- Her whole body on the top screen (Cam.TOP), as a zoom step reaches it; nothing while the Head page frames. It
    -- holds after it is reached (Cam.TOP_HOLD) until top_view(false).
    function self.top_view(v)
        if v==false then top_hold,top_at,top_moved=false,nil,false; return end
        if not loaded then load() end
        top,top_hold,top_at,top_moved=true,true,nil,false
        apply()
    end
    -- One line of the studio as it frames her now (game check of 0e3cff2c: the 'Face: None' row moved the framing
    -- with no zoom or yaw change): the camera's place and front (shot), TargetSplineProgress, LastSplineProgress,
    -- TargetCameraRotationYaw, LastCameraRotationYaw and LastSplineComponentTag (ASBStudioActor +0x810, +0x814, +0x820,
    -- +0x824, +0x818 [V pass2]; names read in Ghidra 1 Dec 2026: 0x145efdf20, 0x145efdf08), every Spline_Root's
    -- RelativeLocation and the face component's mesh, IsVisible, RelativeLocation and world place (a hidden or moved
    -- face also crops the framing). Each value '?' when it does not read.
    said_studio=function(tag)
        local a=U.valid(o.studio and o.studio())
        if not a then log('camera: probe '..tostring(tag)..': no studio'); return end
        local function get(f) local ok,v=pcall(f); return ok and v~=nil and v or '?' end
        local function n(v) return type(v)=='number' and ('%.3f'):format(v) or tostring(v) end
        local c=self.shot()
        local roots={}
        pcall(function()
            U.each(a:GetComponentsByTag(U.find(Cam.SCENE),FName(Cam.TAG)),function(_,r)
                r=U.valid(r)
                local l=r and r.RelativeLocation
                if l then roots[#roots+1]=('%s %.1f %.1f %.1f'):format(U.text(r:GetFName()),l.X,l.Y,l.Z) end
            end)
        end)
        local face=get(function()
            local f
            U.each(a:K2_GetComponentsByClass(U.find(SKINNED)),function(_,x)
                x=U.valid(x)
                if x and U.text(x:GetFName())==FACE then f=x end
            end)
            if not f then return 'none' end
            local function v3(g) local ok,p=pcall(g)
                p=ok and U.value_of(p)
                return p and tonumber(p.X) and ('%.1f %.1f %.1f'):format(p.X,p.Y,p.Z) or '?' end
            local m=U.valid(f.SkeletalMesh)
            return ('%s visible %s rel %s world %s'):format(m and full(m) or 'no mesh',
                get(function() return tostring(f:IsVisible()) end),v3(function() return f.RelativeLocation end),
                v3(function() return f:K2_GetComponentLocation() end))
        end)
        -- Cam.TOP_HOLD's probe: the CineCamera's relative place, rotation and FieldOfView (a place move or a lens
        -- change). Also each LevelSequenceActor with the sequence it plays (SB's studio sequence, FUN_1424bed50).
        local rel=get(function()
            local l,r=c.cam.RelativeLocation,c.cam.RelativeRotation
            return ('%.1f %.1f %.1f rot %.1f %.1f %.1f fov %.2f'):format(l.X,l.Y,l.Z,r.Pitch,r.Yaw,r.Roll,c.fov)
        end)
        local seqs=get(function()
            local out={}
            -- Our copy of online/group/group.lua's read of the playing LevelSequenceActors.
            for _,x in ipairs((U.actors_of(U.find('/Script/LevelSequence.LevelSequenceActor'),'LevelSequenceActor',a))) do
                local p=U.valid(x.SequencePlayer)
                local q=p and U.valid(p.Sequence)
                out[#out+1]=('%s %s playing %s'):format(U.text(x:GetFName()),q and full(q) or 'no sequence',
                    p and tostring(p:IsPlaying()) or '?')
            end
            return #out>0 and table.concat(out,', ') or 'none'
        end)
        log(('camera: probe %s: camera %s; relative %s; sequences %s; progress %s last %s; yaw %s last %s; spline %s; '..
            'carrier %s; face %s')
            :format(tostring(tag),c and ('%.1f %.1f %.1f looking %.3f %.3f %.3f'):format(c.at.X,c.at.Y,c.at.Z,
            (c.look.X-c.at.X)/Cam.LOOK,(c.look.Y-c.at.Y)/Cam.LOOK,(c.look.Z-c.at.Z)/Cam.LOOK) or '?',tostring(rel),
            tostring(seqs),n(get(function() return a.TargetSplineProgress end)),n(get(function() return a.LastSplineProgress end)),
            n(get(function() return a.TargetCameraRotationYaw end)),
            n(get(function() return a.LastCameraRotationYaw end)),
            get(function() return U.text(a.LastSplineComponentTag) end),#roots>0 and table.concat(roots,', ') or '?',
            tostring(face)))
    end
    -- A Head page row change: the studio's line now and again PROBE_T s later (tick).
    function self.probe(tag)
        said_studio(tag)
        probe_t,probe_tag=Cam.PROBE_T,tag
    end
    function self.light() if not loaded then load() end return preset,factor,spin,lift end
    function self.forget()
        -- Coop off / Reset Stellar Closet: SB's own lights back (ours off) and the file cleared.
        -- The next open with no file uses the default front (studio) preset.
        preset,factor,lit='game',1,true
        spin,lift,aimed=0,0,true
        dyaw,dzoom,zero=0,0,true
        pan,height,carrier=0,0,true
        apply()
        if o.store and o.store.clear then o.store.clear() else write() end
    end
    function self.stop()
        if unsaved then write() end
        on=false
        dyaw,dzoom,zero=0,0,false
        -- SB's carrier and lights back; the progress from before a nudge back (no new nudge).
        if at then carrier,lit=true,true; apply(true); unrig(at) end
        pan,height=0,0
        carrier,nudged,saved=false,false,nil
        framed,hold,want,kept=nil,nil,nil,nil -- No Head page framing or kept yaw over SB's views after the page stops.
        carrier_said,probe_t=false,nil
        top_hold,top_at,top_moved=false,nil,false
        at=nil -- Read again next time: SB's values are back.
        px,py=nil,nil
    end
    return self
end

return Cam
