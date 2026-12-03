-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copies fight/gunmode/g0.lua's capture and export (a spawned SceneCapture2D, an RTF_RGBA8 render target,
-- CaptureScene, then ExportRenderTarget to a PNG, the folder made with mkdir when the export did not make it).
-- coop closet thumbs [redo] [<fit>]: a 256x256 picture of every piece of every installed outfit with a fit map
-- (closet/fits.lua's Fits.all: the hand fits and the installed packs' suits, a pack suit with no hand map only its
-- full picture, worn whole as Fits.shows says), made once in game and kept in <mod folder>\closet-thumbs\<fit>\<slot>.png, the whole outfit as
-- full.png (our rows and tiles on the Equipment page show them: closet/equip/icons.lua). <fit> is the fit id, or for
-- an id with characters a
-- folder name may not hold, those turned into _ and 8 hex digits of its hash. <fit>\stamp.txt names the fit's mesh and
-- pieces: a fit whose stamp changed (its pack's mesh, its fit map) is captured again; redo captures all. The pictures
-- show creators' assets: they stay on the player's PC and are never shipped.
-- The rig, spawned at the first tick of a run, 50 m above EVE (a capture that only its owner sees is not proven in
-- this game): a SceneCapture2D with a 256x256 RTF_RGBA8 target, LDR final colour and a show-only list holding one
-- added SkeletalMeshComponent (manual attachment: placed where EVE's body is, 50 m up, turned as hers, so its front is
-- hers), no collision, full mips. One step a frame on the game thread (the closet tick, under main/frame.lua's guard):
-- per outfit its mesh (closet/dress.lua's resolve and skeleton guard), LOD 0 forced and its textures streamed, WAIT s;
-- per picture its sections shown on every LOD (every other section hidden), then in the next frame the capture framed
-- on its region's two bones (REGIONS), CaptureScene and ExportRenderTarget. A file still missing after the export gets
-- its folder made and one more export; then it counts as failed. A fit's stamp is written once all its files are there.
-- It logs a line a fit and the count. It waits (looked at once a second) while the SBO menu is open, the game is
-- paused or shows a screen, EVE is not in the world, in a cutscene or in combat; a run refuses to start then, or while
-- one runs. The Equipment page's Make preview pictures row (closet/equip/page_model.lua) starts one. The rig goes, its
-- target released, at the end, at coop off (stop) and with its world (a
-- map change). Its path is kept in coop-closet-thumbs.txt (link.store): the next Lua load's first tick removes a rig a
-- reload left.
-- o: {log=, folder=M.folder, installed=function(fit id) (dress.installed), store=link.store(Thumbs.FILE),
-- world=function() M.hud_shown, paused=function() the game paused or showing a screen, menu_open=function(),
-- status=function() the link's status text or nil, room=function() true while the closet pass so far left room for
-- the canvas warm-up}; tests give fits=, fs=, her=, find=, usable=, clock=, controller=.
--
-- The game's parts, read in Ghidra (SB-Win64-Shipping.exe, build 26123051) on 26 Nov 2026:
--   ASceneCapture2D (class registered by FUN_140ddbe00) .CaptureComponent2D: object at 0x2d8 (params 0x14664d258).
--   USceneCaptureComponent: PrimitiveRenderMode byte at 0x260 (params 0x14664d598), ESceneCapturePrimitiveRenderMode
--     PRM_UseShowOnlyList 2 (enumerators 0x14664d218); CaptureSource byte at 0x261 (params 0x14664d6e0),
--     ESceneCaptureSource SCS_FinalColorLDR 2 (enumerators 0x146549040); bCaptureEveryFrame and bCaptureOnMovement
--     bools (params 0x14664d710, 0x14664d670); ShowOnlyComponent(InComponent): native entry 0x14664d4d0, exec
--     0x144909500.
--   USceneCaptureComponent2D: FOVAngle float at 0x324 (params 0x14664ca50), TextureTarget object at 0x330 (params
--     0x14664cb30); CaptureScene(): native entry 0x14664c468, exec 0x144909e00.
--   UKismetRenderingLibrary (native table 0x1465a30c0): CreateRenderTarget2D(WorldContextObject, Width, Height,
--     Format, ClearColor, bAutoGenerateMips): entry 0x1465a3100, exec 0x1447feae0; ETextureRenderTargetFormat
--     RTF_RGBA8 2 (enumerators 0x14668bd10). ExportRenderTarget(WorldContextObject, TextureRenderTarget, FilePath,
--     FileName): entry 0x1465a3150, exec 0x1447fd710, impl FUN_1442b04f0, which joins the path and the name, opens
--     the file with the file manager's writer ("FileWrite failed to create." when it cannot) and writes PNG for every
--     format but RTF_RGBA16f (6: HDR or EXR). ReleaseRenderTarget2D(TextureRenderTarget): entry 0x1465a31e0, exec
--     0x1447fe010.
--   USkinnedMeshComponent.SetForcedLOD(int): entry 0x14665f160, exec 0x14492ac00 (0 automatic, else LOD n-1, clamped
--     to the LOD count). UMeshComponent.PrestreamTextures(Seconds, bPrioritizeCharacterTextures, CookieMask): entry
--     0x1465e6cb0, exec 0x1448891f0. UPrimitiveComponent.bForceMipStreaming bool (params 0x146626d20).
--   AActor, its FClassFunctionLinkInfo entries {CreateFuncPtr, Name} (16 bytes each), each constructor building the
--   function's FFunctionParams, whose name is the entry's:
--     AddComponentByClass: link entry 0x1464cb810, constructor 0x1446be8d0, FFunctionParams 0x146e19150, name
--       0x1464d0868; its exec 0x1446b9010.
--     K2_SetActorLocationAndRotation: link entry 0x1464cbcf0, constructor 0x1446bf770, FFunctionParams 0x146e1a9b0,
--       name 0x1464d1178.
--     K2_DestroyActor: link entry 0x1464cbc40, constructor 0x1446bf560 (a jump to 0x152e7db40), FFunctionParams
--       0x146e1a640, name 0x1464d1518.
--   USceneComponent K2_GetComponentLocation, K2_GetComponentRotation, GetSocketLocation: native entries 0x14664bb30,
--     0x14664bb40, 0x14664b9f0. UPrimitiveComponent.GetNumMaterials: entry 0x14662af80.
local U=require('core.unreal')
local Player=require('core.player')
local Fits=require('closet.fits')
local Slots=require('closet.slots')
local Dress=require('closet.dress')
local Debug=require('closet.debug')
local Thumbs={}
Thumbs.DIR='closet-thumbs'
Thumbs.FULL='full' -- The whole outfit's picture: full.png.
Thumbs.FILE='coop-closet-thumbs.txt'
Thumbs.SIZE=256 -- px: the hair salon grid slot's icon size (its Image_Icon brush, widget JSON).
-- Square 256x256 copies under closet-thumbs/framed-alpha (note 32). The folder changed with the blend mode: every
-- PNG in framed and framed-inset has alpha 0 on every pixel (read from the files after the game check of 8ed5d184:
-- the blank salon tiles), so each icon is drawn once more.
Thumbs.FRAMED='framed-alpha'
-- The picture's share of the square: a transparent pad round it keeps a square pack image inside SB's rounded tile
-- frame (Schizo, 1 Dec 2026). The pad is in the PNG, not on the widget: a render scale on the tile's Image (0904b09c)
-- left every custom tile blank. shortcut: SB's own glyph inset is not measured (closet/equip/salon.lua logs SB's
-- brush once), tune INSET at the game check.
Thumbs.INSET=0.8
Thumbs.FRAMED_ORIG='framed-originals' -- Backups of source PNGs, never pack files.
Thumbs.UP=5000 -- cm above EVE.
Thumbs.WAIT=1 -- s after an outfit's mesh goes on, for its textures to stream in.
Thumbs.CHECK=1 -- s between two looks at the waits during a run.
Thumbs.NEAR=3000 -- cm: the closet menu's combat distance.
Thumbs.FOV=30 -- degrees.
Thumbs.VIEW={25,5} -- degrees: the capture turned right of her front, then raised above it.
Thumbs.MARGIN=1.2 -- The framed span over the bones' span.
-- px: the menu's Preview picture (snap), EVE's part of the screen: x 2112 to 3840 of 3840, the whole height, 0.8 as
-- wide as tall.
Thumbs.SNAP_W,Thumbs.SNAP_H=512,640
-- The capture's rotation from at to look and its horizontal FOV (degrees) for a target aspect (width over height) as
-- tall as a screen whose vertical half-angle has tangent tanv.
function Thumbs.aim(at,look,tanv,aspect)
    local dx,dy,dz=look.X-at.X,look.Y-at.Y,look.Z-at.Z
    local rot={Pitch=math.deg(math.atan(dz,math.sqrt(dx*dx+dy*dy))),Yaw=math.deg(math.atan(dy,dx)),Roll=0}
    return rot,2*math.deg(math.atan(tanv*aspect))
end
-- Make preview (make): the root canvas the guide box is in (3840 by 2160 units, the pause menu's).
Thumbs.SCREEN={w=3840,h=2160}
-- B30 (game check of 43ebf5e7: every picture aimed higher than the guide; pitch -3.0 asked for full-body shots, the
-- picture as from about +3, the salon's -1.6 as from +1.6): make no longer turns a square capture to the box. It
-- captures the studio camera's whole view (its place, its own rotation set by a reflected call after the spawn, its
-- FieldOfView) into a VIEW_W x VIEW_H target as wide as SCREEN, and crops the guide square from it by UV
-- (frame_texture's crop). The screen is that view: the game check measured the engine's projection as the plain tanv
-- model (front at 1920 1080, 7200 units a tangent right and up). shortcut: a viewport that is not 16:9 maps the
-- canvas to the view another way; measure it if a player reports a crop off on such a screen.
Thumbs.VIEW_W,Thumbs.VIEW_H=1920,1080
-- The last full view, written at a Make preview press while coop closet debug is on (closet/debug.lua), for a game
-- check to compare with a screenshot.
Thumbs.MAKE_VIEW='make-view'
Thumbs.MAKE_LAST='last.png'
-- B35 (game check of f629afd4: Take picture stalled the game 904 to 2357 ms: 3 captures at 1920x1080, last.png
-- written as a 1080p PNG, a pixel read on the 1080p target): make captures once into a view only as big as the square
-- needs (view_size). The square is drawn MAKE_WAIT ticks later (tick), when the capture has rendered, so the export's
-- flush does not wait for it on the press's frame; it is written at the tick after its draw (perf round 16).
Thumbs.VIEW_SS=2 -- Capture pixels per pixel of the drawn square, each way: the draw filters 2x2 into 1.
Thumbs.MAKE_WAIT=3 -- Ticks from the capture to the square's draw (its export: the tick after).
-- The full view's size, 16:9 in steps of 16 by 9 and at most VIEW_W x VIEW_H, whose crop (Thumbs.crop) holds VIEW_SS
-- capture pixels per pixel of the square frame_texture draws (SIZE x INSET).
function Thumbs.view_size(crop)
    local k=math.min(Thumbs.VIEW_W//16,math.ceil(Thumbs.SIZE*Thumbs.INSET*Thumbs.VIEW_SS/crop.w/16))
    return 16*k,9*k
end
-- LAYOUT: GetViewportSize [R ui/kit/kit.lua viewport].
local LAYOUT='/Script/UMG.Default__WidgetLayoutLibrary'
-- The screen place (SCREEN units) of the world point p by pc:ProjectWorldLocationToScreen(p, out, false) [R ui/kit/
-- kit.lua project: OUT table, viewport pixels] and the viewport's pixel size px; nil when it does not project.
function Thumbs.project(pc,px,p,screen)
    screen=screen or Thumbs.SCREEN
    local out={}
    local ok,on=pcall(function() return pc:ProjectWorldLocationToScreen(p,out,false) end)
    if not (ok and on and tonumber(out.X) and tonumber(out.Y)) then return nil end
    return out.X*screen.w/px.X,out.Y*screen.h/px.Y
end
-- B31 (game check of 43ebf5e7: full-body pictures much darker than the screen, A2's centre pixel R39 G23 B12; the
-- salon's head picture close): the capture gets the screen's look. The studio camera's PostProcessSettings
-- (UCameraComponent +0x320, record 0x14650cfc0) and PostProcessBlendWeight (+0x2f0, record 0x14650cf98) are copied
-- onto the capture's (USceneCaptureComponent2D +0x340, record 0x14664cad8; +0x8e0, record 0x14664cbc0; both
-- FPostProcessSettings, StaticStruct 0x144907270). Its rendering state is kept (USceneCaptureComponent
-- bAlwaysPersistRenderingState, record 0x14664d6a8, the byte at +0x263: GetViewState FUN_144101490 keeps the view
-- state while it or bCaptureEveryFrame, +0x262 bit 0, is set, read at 0x14410154e).
-- B31 still open at the game check of f629afd4 (3 captures in one frame, auto exposure sped up to 1000: still
-- darker): the capture's view is a camera cut, so its auto exposure goes straight to the target of its own picture,
-- as the screen's settles there. Read in Ghidra: USceneCaptureComponent2D.bCameraCutThisFrame (record 0x14664c840,
-- SetBit 0x14490a0c0: or dword [rcx+0x94c],1); the 2D capture's update FUN_14331adf0 copies bit 0 of +0x94c into
-- each view's bCameraCut (view +0xd90: lea r12,[r15+0x6b0] at 0x14331b596, mov [r12+0x6e0],al at 0x14331b5df), then
-- clears it (0x14331b651), so it is set before each CaptureScene; GetEyeAdaptationParameters FUN_1431d2770 sets
-- ForceTarget to 1 when view +0xd90 is set (cmp at 0x1431d2ec1, the store at +0x48 at 0x1431d2fda; FEyeAdaptation-
-- Parameters member 'ForceTarget' at offset 0x48, FUN_1431c7dc0). shortcut: what the shader does with ForceTarget
-- is in the shader cache, not in the exe; the next game check compares the picture with the screen.
-- B31, review of b4b0ceb5 (read in Ghidra, build 26123051): a second exposure term needs the view state's history.
-- GetEyeAdaptationParameters FUN_1431d2770 adds FPostProcessSettings.AutoExposureBiasCurve (record 0x1466416e8,
-- +0x350; the view's at +0x1160, cmp at 0x1431d2a3d) only when the float at [view +0x2208]+0x430 is above 0 (0x1431d2a57,
-- 0x1431d2a63, jbe at 0x1431d2a76; the curve read by the call at 0x1431d2b36). The FSceneView ctor FUN_1444fef70 sets
-- +0x2208 to the view's own state when the family's bResolveScene (+0x63, FUN_144509520 at 0x1445095a9) and its
-- PostProcessing flag are on (0x1444ffd23); a FinalColorLDR capture resolves its scene (FUN_14331a9b0 at 0x14331ab49).
-- That float (LastAverageSceneLuminance) comes back from the GPU in the eye adaptation pass FUN_1431d6150, through
-- FUN_1431d6d20 (called at 0x1431d61ad): it reads the readback of ring slot (cur+1)%3 (0x1431d6db0) into +0x42c and
-- +0x430 (0x1431d6e93) once its fence passed. Then it copies this render's slot. It copies only when the state holds
-- an earlier pass (bit 0 of +0x8, set after the call at 0x1431d6219; tested at 0x1431d618c) and FUN_1431d7930 found
-- pre-exposure relevant: EyeAdaptation, Lighting and PostProcessing on, bResolveScene (0x1431d794e). So a new view
-- state reads its first luminance at its 4th render at the earliest: the curve counts from its 5th. The capture's ShowFlags keep EyeAdaptation (bit 5) on: the
-- USceneCaptureComponent ctor FUN_1441010d0 sets them all (0x144101167) then clears 0xfffb7bff's other bits
-- (0x144101269); the 2D ctor clears 0xffff7ff7's (0x144101e82).
-- So the framing mode warms one capture up (warm): WARM_N small captures WARM_GAP ticks apart in its kept view state
-- (bAlwaysPersistRenderingState). The picture is that capture's next one. One capture more than the least: a readback
-- whose fence had not passed is read at the next render.
Thumbs.WARM_N=5
-- Perf round 15 (run34: the canvas warm-up's 30 ms in the pass of the stock probe's 43 ms, a 74 ms pass): the warm-up
-- waits for a pass whose parts before it left room (o.room), ROOM_WAIT passes at most (B35 wants it once a world).
Thumbs.ROOM_WAIT=300
Thumbs.WARM_GAP=3 -- Ticks between two warm-up captures.
Thumbs.WARM_W,Thumbs.WARM_H=128,72
-- B31, game check of ffff77e3 (warm-up, camera cut, no exposure curve: still dark; make-view\last.png, the capture
-- written as it is, as dark as the square: shadows black, highlights kept, as the screen raised to 2.2). Read in
-- Ghidra (build 26123051): the tonemapper's output parameters FUN_1432413b0 ask the family's render target (+0x18)
-- at vtable +0x20 (CALLs at 0x143241481, 0x14324149a) for its display gamma g: InverseGamma {1/g, 2.2/g,
-- 1/max(r.TonemapperGamma,1)}. A capture's family renders into its target's resource (SBO_SceneCapture_CreateRenderer
-- FUN_14331a9b0). That resource's vtable +0x20 (0x1464b51c8) is FUN_144604640: its owner's TargetGamma
-- (UTextureRenderTarget float +0xe0, record 0x14668bf68) when above 0.001 (0x14674f270); else 1.0 for the pixel
-- formats 9 and 10 or bForceLinearGamma (UTextureRenderTarget2D bit 0 of +0x102, SetBit 0x144967bf0); else 2.2. The
-- UTextureRenderTarget2D ctor FUN_144603560 sets bForceLinearGamma (OR AL,0x1 at 0x1446035ae); CreateRenderTarget2D
-- (exec 0x1447feae0) writes only the format, size, ClearColor and bAutoGenerateMips (0x1447fee77 to 0x1447feea1).
-- So every capture of ours had g 1.0 where the screen has 2.2: 2.2/g was 2.2. Each capture target now takes the
-- screen's display gamma as its TargetGamma (target): SB's USBBlueprintLibrary.GetDisplayGamma (native entry
-- 0x145d687f0, exec 0x14265e260, no parameter) returns the game viewport's own vtable +0x20 answer (CALL at
-- 0x14265e314), 2.2 (0x146d32488) without a viewport. SB sets GEngine.DisplayGamma (+0x904, record 0x146538180) from
-- its own settings (FUN_14224d7e0), so the screen's g is not always 2.2. TargetGamma does not change how a target is
-- sampled (the resource's init FUN_144603f70 reads the format, OverrideFormat +0x108 and bForceLinearGamma):
-- frame_texture's square target (g 1.0) copies the capture's bytes as they are (ffff77e3: last.png and the square
-- equally dark), then ExportRenderTarget writes them. RTF_RGBA8_SRGB (3, enumerators 0x14668bd10) is not taken: the
-- resource makes format 3 an sRGB texture (FUN_144603f70), which changes that copy. shortcut: what the tonemapper's
-- shader does with 2.2/g is in the shader cache, not in the exe; the next game check compares the picture with the
-- screen.
Thumbs.GAMMA=2.2 -- The screen's display gamma when SB's GetDisplayGamma does not answer (its own fallback, 0x146d32488).
local SB_LIB='/Script/SB.Default__SBBlueprintLibrary'
-- Returns the screen's display gamma (SB's GetDisplayGamma through find, U.find when nil). The second value says
-- why it is GAMMA when SB did not answer above GetDisplayGamma's own floor (0.001).
function Thumbs.screen_gamma(find)
    local ok,g=pcall(function() return U.value_of((find or U.find)(SB_LIB):GetDisplayGamma()) end)
    local n=ok and tonumber(g) or nil
    if n and n>0.001 then return n end
    return Thumbs.GAMMA,'SB\'s GetDisplayGamma '..(ok and 'gave '..tostring(g) or 'failed: '..tostring(g))
end
-- An FPostProcessSettings' exposure curve for the log: its object's name (none without one) with its bOverride
-- (record 0x146642218).
local function curve_of(q)
    local c=U.valid(q.AutoExposureBiasCurve)
    return ('%s (override %s)'):format(c and U.text(c:GetFullName()) or 'none',
        tostring(U.value_of(q.bOverride_AutoExposureBiasCurve)))
end
-- The world's PostProcessVolumes that carry an exposure curve, for the log. FindAllOf walks every object: only while
-- coop closet debug is on (closet/debug.lua). APostProcessVolume (ClassParams 0x146620060): Settings +0x320
-- (0x146620d38), Priority (0x146620d68), BlendWeight (0x146620d10), bEnabled (0x146620dd0), bUnbound (0x146620e08).
function Thumbs.volumes()
    if not Debug.on then return 'volumes not read (coop closet debug on reads them)' end
    local ok,got=pcall(function()
        local n,out=0,{}
        U.each(FindAllOf('PostProcessVolume') or {},function(_,v)
            n=n+1
            local s=v.Settings
            if U.valid(s.AutoExposureBiasCurve) or U.value_of(s.bOverride_AutoExposureBiasCurve)==true then
                out[#out+1]=('%s, enabled %s, unbound %s, weight %s, priority %s'):format(curve_of(s),
                    tostring(U.value_of(v.bEnabled)),tostring(U.value_of(v.bUnbound)),
                    tostring(U.value_of(v.BlendWeight)),tostring(U.value_of(v.Priority)))
            end
        end)
        return ('%d volume(s), %d with a curve%s'):format(n,#out,#out>0 and ': '..table.concat(out,'; ') or '')
    end)
    return ok and got or 'volumes not read: '..tostring(got)
end
-- Every field of struct src set on dst (the same struct type); a field that does not take its value whole is copied
-- field by field one level down (deep). The fields copied and the ones that failed.
function Thumbs.copy_struct(dst,src,deep)
    local n,bad=0,0
    src:ForEachProperty(function(p)
        local k=U.text(p:GetFName())
        if pcall(function() dst[k]=src[k] end) then n=n+1; return end
        local ok,_,b=false,nil,nil
        if deep then ok,_,b=pcall(function() return Thumbs.copy_struct(dst[k],src[k],false) end) end
        if ok and b==0 then n=n+1 else bad=bad+1 end
    end)
    return n,bad
end
-- The capture component c given the look of cam (the studio's CineCamera; nil: only its rendering state kept). A
-- line for the log: the fields copied and the exposure both read back.
function Thumbs.look_like(c,cam)
    local line='no camera'
    if cam then
        local ok,n,bad=pcall(Thumbs.copy_struct,c.PostProcessSettings,cam.PostProcessSettings,true)
        local okw=pcall(function() c.PostProcessBlendWeight=cam.PostProcessBlendWeight end)
        line=ok and ('%d fields copied, %d not'):format(n,bad) or 'not copied: '..tostring(n)
        if not okw then line=line..', weight not copied' end
    end
    c.bAlwaysPersistRenderingState=true
    local function exposure(x)
        local ok,got=pcall(function()
            local q=x.PostProcessSettings
            return ('weight %s, method %s, bias %s, min %s, max %s, curve %s'):format(
                tostring(U.value_of(x.PostProcessBlendWeight)),
                tostring(U.value_of(q.AutoExposureMethod)),tostring(U.value_of(q.AutoExposureBias)),
                tostring(U.value_of(q.AutoExposureMinBrightness)),tostring(U.value_of(q.AutoExposureMaxBrightness)),
                curve_of(q))
        end)
        return ok and got or 'not read'
    end
    return line..'; capture '..exposure(c)..(cam and '; camera '..exposure(cam) or '')
end
-- The guide square box ({x, y, s}, SCREEN units) as UV of the full view: {x, y, w, h}.
function Thumbs.crop(box,screen)
    screen=screen or Thumbs.SCREEN
    return {x=box.x/screen.w,y=box.y/screen.h,w=box.s/screen.w,h=box.s/screen.h}
end
-- Each region's two bones on the rig mesh (EVE's skeleton names, online/partner/puppet.lua's COLLISION_BONES), the
-- least span framed (cm) and how far the middle is raised (cm). Starting values, to tune in game: the rig mesh stands
-- in its reference pose, arms out. head min 28 (game check 1 Dec 2026: 40 made the Make preview guide fill the screen).
Thumbs.REGIONS={head={'Bip001-Head','Bip001-Neck',min=28,lift=10},torso={'Bip001-Neck','Bip001-Pelvis',min=60},
    arms={'Bip001-L-Hand','Bip001-R-Hand',min=60},hands={'Bip001-L-Hand','Bip001-R-Hand',min=40},
    hips={'Bip001-L-Thigh','Bip001-R-Thigh',min=45},legs={'Bip001-Pelvis','Bip001-L-Foot',min=90},
    feet={'Bip001-L-Foot','Bip001-R-Foot',min=35},full={'Bip001-Head','Bip001-L-Foot',min=170,lift=5}}
local CAPTURE,SKINNED='/Script/Engine.SceneCapture2D','/Script/Engine.SkeletalMeshComponent'
local RENDER='/Script/Engine.Default__KismetRenderingLibrary'
local RGBA8,FINAL_LDR,SHOW_ONLY=2,2,2 -- RTF_RGBA8, SCS_FinalColorLDR, PRM_UseShowOnlyList.
-- The refusals' words.
local WHY={menu='close the closet menu first',screen='not while the game is paused or shows a screen',
    loading='EVE is not in the world',cutscene='not during a cutscene',combat='not in combat'}

-- The files: present, the first line, written, a folder made, a folder deleted with everything in it.
Thumbs.fs={
    exists=function(p)
        local f=io.open(p,'rb')
        if f then f:close() end
        return f~=nil
    end,
    read=function(p)
        local f=io.open(p,'rb')
        if not f then return nil end
        local line=f:read('l')
        f:close()
        return line
    end,
    write=function(p,s)
        Thumbs.REV=Thumbs.REV+1
        local f=io.open(p,'wb')
        if not f then return false end
        f:write(s,'\n')
        f:close()
        return true
    end,
    mkdir=function(d) os.execute('mkdir "'..d..'" 2>nul') end,
    rmdir=function(d) Thumbs.REV=Thumbs.REV+1; os.execute('rmdir /s /q "'..d..'" 2>nul') end,
}
-- Perf round 5: bumped by each write and folder removal of Thumbs.fs (a Make preview mark, a run's stamp, a .none
-- mark, Clear): closet/equip/icons.lua's kept file checks are made again after it changes.
Thumbs.REV=0

-- A fit id's folder name: the id, or with every character outside [A-Za-z0-9_-] turned into _ and 8 hex digits of
-- its FNV-1a hash added.
function Thumbs.key(id)
    if id:match('^[%w_%-]+$') then return id end
    local h=0x811c9dc5
    for i=1,#id do h=((h~id:byte(i))*0x01000193)&0xffffffff end
    return (id:gsub('[^%w_%-]','_'))..('-%08x'):format(h)
end
function Thumbs.folder(root,id) return root..'\\'..Thumbs.DIR..'\\'..Thumbs.key(id) end
function Thumbs.file(root,id,slot) return Thumbs.folder(root,id)..'\\'..slot..'.png' end
function Thumbs.framed_folder(root) return root..'\\'..Thumbs.DIR..'\\'..Thumbs.FRAMED end
function Thumbs.framed_originals(root) return root..'\\'..Thumbs.DIR..'\\'..Thumbs.FRAMED_ORIG end
function Thumbs.framed_file(root,id) return Thumbs.framed_folder(root)..'\\'..Thumbs.key(id)..'.png' end
-- The mark make writes next to the framed square: that square is a Make preview picture, not a framed pack image.
function Thumbs.made_file(root,id) return Thumbs.framed_folder(root)..'\\'..Thumbs.key(id)..'.made' end
-- The mark of a pack image that did not load: its object path (B12: not looked up again while it reads the same).
function Thumbs.none_file(root,id) return Thumbs.framed_folder(root)..'\\'..Thumbs.key(id)..'.none' end

-- Draw source (a Texture2D) letterboxed into a SIZE x SIZE PNG at dest, with a transparent pad (note 32).
-- Pack OutfitImage assets live in user paks and are not edited. The copy is written to our cache only.
-- UKismetRenderingLibrary [V Ghidra, build 26123051]: BeginDrawCanvasToRenderTarget(WorldContextObject,
-- TextureRenderTarget, OUT Canvas, OUT Size, OUT Context) [param array 0x1465a3210, exec 0x1447fc2c0];
-- EndDrawCanvasToRenderTarget(WorldContextObject, const Context&) [param array 0x1465a3ae0]. UCanvas.K2_DrawTexture
-- (RenderTexture, ScreenPosition, ScreenSize, CoordinatePosition, CoordinateSize, RenderColor, BlendMode byte,
-- Rotation, PivotPoint) [param array 0x146511ee0]; EBlendMode Translucent 2. UE4SS needs every declared param: the
-- out ones go as tables (as ui/kit/kit.lua's ProjectWorldLocationToScreen). How UE4SS hands back the OUT Canvas is
-- not proven: the return values and the tables are searched, the first frame logs what came back.
-- The first failure turns framing off for this Lua load (the 37.9 s freeze of 3990933b: each custom icon retried a
-- failed frame). The caller frames at most one icon a frame (closet/equip/icons.lua's frame_next), never on the frame
-- a menu opens. Game check of 77d1e14c: the first frame took 4520 ms on the salon's open frame (a mkdir through
-- cmd.exe, a new render target per icon). The folder is made at Lua load (Thumbs.prepare), the render target kept
-- (rooted, see kept) and cleared for each icon. The first frame of a Lua load is the engine's warm-up: it is logged
-- with its parts and framing stays on. A later frame over Thumbs.SLOW s is logged with its parts and turns framing
-- off for this Lua load.
Thumbs.SLOW=0.25 -- s.
Thumbs.clock=os.clock
local frame={}
function Thumbs.frame_reset() frame={n=0,rt=nil,off=nil,told=nil} end
Thumbs.frame_reset()
-- EBlendMode BLEND_AlphaComposite 5 [V Ghidra FUN_144311a00, the EBlendMode name switch: 2 Translucent, 5
-- AlphaComposite]. Translucent left alpha 0 in the render target (dest alpha times one minus source alpha over a
-- clear of 0); AlphaComposite adds the source alpha.
local BLEND_ALPHA_COMPOSITE=5
local function first_canvas(...)
    for i=1,select('#',...) do
        local x=select(i,...)
        if type(x)=='table' and rawget(x,'K2_DrawTexture')==nil and getmetatable(x)==nil then
            for _,v in pairs(x) do if v~=nil and type(v)~='number' then return v end end
        elseif x~=nil and type(x)~='boolean' then return x end
    end
end
local function shape(x)
    if type(x)~='table' then return type(x) end
    local keys={}
    for k,v in pairs(x) do keys[#keys+1]=tostring(k)..'='..type(v) end
    return 'table{'..table.concat(keys,',')..'}'
end
-- The framed folder made once at Lua load, before any menu opens: a file opens in it, else mkdir (one cmd.exe).
function Thumbs.prepare(root)
    if not root then return end
    local probe=Thumbs.framed_folder(root)..'\\.keep'
    local f=io.open(probe,'ab')
    if f then f:close(); return end
    Thumbs.fs.mkdir(Thumbs.framed_folder(root))
end
-- The square target's holder: closet/equip/icons.lua's (a UImage; RF_Public; EInternalObjectFlags::RootSet).
local IMAGE='/Script/UMG.Image'
local PUBLIC,ROOT_SET=0x1,0x40000000
-- The render target kept for every icon while the Lua load lives, cleared to transparent; a failure raises.
-- Run35c crash (16:16:24, the second Take picture of a session): EXCEPTION_ACCESS_VIOLATION in the begin draw's body
-- FUN_1442b2cd0. It reads the target's resource at +0xa0 (0x1442b376b) for the FCanvas ctor FUN_144653350 (CALL at
-- 0x1442b37b7); FUN_144653580 calls that resource's vtable +0x18 at 0x1446535ba: garbage. The target lived only in
-- this Lua table. Read in Ghidra (build 26123051): CreateRenderTarget2D (exec 0x1447feae0) makes it with
-- FUN_14105aec0, which sets only the class and the world context as its outer: no object flag, no internal flag.
-- Nothing in the engine referenced it. A collection freed it while U.valid still passed on the pointer.
-- Now the target is held by the brush of a root-set UImage, as icons.lua holds its textures: SetBrushResourceObject
-- (native entry 0x1461e9e90, exec 0x143d46900, body 0x143caa9b0) stores it with FUN_142c649c0 at the brush's +0x48,
-- FSlateBrush.ResourceObject (Object record 0x145fe2038). Its world context (its outer) is SB's game instance, never a
-- world: a rooted target with a world as its outer could hold that world past a map change, which LoadMap's check
-- FUN_144639e00 reports ('Previously active world %s not cleaned up by garbage collection!', at 0x14463a17c). The game
-- instance is UWorld.OwningGameInstance (Object record 0x146693da0, offset 0x228). CreateRenderTarget2D asks the
-- context for its world through vtable +0x158 (FUN_144632260): SB's game instance (vtable 0x145e602e0, set by
-- FUN_142710cd0) answers with FUN_1441f07f0, its world context's world.
-- shortcut: a Lua reload makes one more rooted 256x256 target (the old one stays held); find the old holder by name
-- if reloads in play become common.
local function kept(lib, world)
    local rt=frame.rt
    if not rt then
        local gi=U.valid(world.OwningGameInstance) or error('no game instance',0)
        rt=U.valid(lib:CreateRenderTarget2D(gi,Thumbs.SIZE,Thumbs.SIZE,RGBA8,{R=0,G=0,B=0,A=0},false))
            or error('no render target',0)
        local holder=U.valid(StaticConstructObject(U.find(IMAGE),rt:GetOuter(),FName('None'),PUBLIC,ROOT_SET))
            or error('no root-set holder for the render target',0)
        holder:SetBrushResourceObject(rt)
        frame.rt=rt
        print('[StellarCoop][CL] closet thumbs: the square target made on the game instance, held by a root-set '
            ..'image (run35c crash)\n')
    end
    -- ClearRenderTarget2D(WorldContextObject, TextureRenderTarget, ClearColor) [V Ghidra, build 26123051:
    -- param array 0x1465a2f20, records 0x1465a2ef0 object +0x0, 0x1465a2f68 object +0x8, 0x1465a2f38 struct +0x10].
    lib:ClearRenderTarget2D(world,rt,{R=0,G=0,B=0,A=0})
    return rt
end
-- The kept square target cleared, then tex (crop: {x, y, w, h} its part as UV, nil the whole) drawn into it with the
-- pad; a failure raises. The target and the clock after its clear.
local function square(lib, world, tex, crop)
    local rt=kept(lib,world)
    local t_rt=Thumbs.clock()
    local src_w=tex.SizeX or tex.Blueprint_GetSizeX and tex:Blueprint_GetSizeX() or Thumbs.SIZE
    local src_h=tex.SizeY or tex.Blueprint_GetSizeY and tex:Blueprint_GetSizeY() or Thumbs.SIZE
    src_w,src_h=tonumber(src_w) or Thumbs.SIZE, tonumber(src_h) or Thumbs.SIZE
    local uv=crop or {x=0,y=0,w=1,h=1}
    src_w,src_h=src_w*uv.w,src_h*uv.h
    local scale=math.min(Thumbs.SIZE/src_w,Thumbs.SIZE/src_h)*Thumbs.INSET
    local w,h=math.floor(src_w*scale+0.5),math.floor(src_h*scale+0.5)
    local x,y=math.floor((Thumbs.SIZE-w)/2),math.floor((Thumbs.SIZE-h)/2)
    local out_canvas,out_size,ctx={},{},{}
    local r1,r2,r3=lib:BeginDrawCanvasToRenderTarget(world,rt,out_canvas,out_size,ctx)
    local canvas=first_canvas(r1,out_canvas,r2,r3)
    if not frame.told then
        frame.told=true
        print('[StellarCoop][CL] closet thumbs: begin draw gave '..shape(r1)..', canvas '..shape(out_canvas)
            ..', context '..shape(ctx)..'\n')
    end
    local drew,err=pcall(function()
        if not canvas then error('no canvas from BeginDrawCanvasToRenderTarget',0) end
        -- CoordinatePosition and CoordinateSize (FVector2D, record 0x146511d30 offset 0x18): the UV part drawn.
        canvas:K2_DrawTexture(tex,{X=x,Y=y},{X=w,Y=h},{X=uv.x,Y=uv.y},{X=uv.w,Y=uv.h},{R=1,G=1,B=1,A=1},
            BLEND_ALPHA_COMPOSITE,0,
            {X=0.5,Y=0.5})
    end)
    lib:EndDrawCanvasToRenderTarget(world,ctx)
    if not drew then error(err,0) end
    return rt,t_rt
end
-- B35 (game check of ffff77e3: the first Take picture of a Lua load took 45 ms in one tick, draw 33 ms with the begin
-- draw line 31 ms in, export 11 ms). Review of e62c7514: one call cannot be split over ticks, so it runs where the
-- frames are slow anyway (Thumbs.new's tick: the first ticks after a load). A world makes its canvas on its first begin
-- draw [V Ghidra, build 26123051: BeginDrawCanvasToRenderTarget FUN_1442b2cd0 (exec 0x1447fc2c0) and
-- EndDrawCanvasToRenderTarget FUN_1442b3aa0 (exec 0x1447fc150) read it at world+0x240 (Begin through FUN_144693990)
-- and make it (FUN_144078ec0) while that is null; UWorld.CanvasForRenderingToTarget is that field (UObject record
-- 0x146693e90, offset 0x240)].
-- frame_warm begins and ends one draw into the kept target with nothing drawn, nothing written. true, or nil and why
-- ('warm': the world has its canvas; 'held': a drawn square waits for its export). A failure turns framing off, as a
-- frame's does.
function Thumbs.frame_warm(world)
    if frame.off then return nil,frame.off end
    if frame.held then return nil,'held' end
    if not world then return nil,'no world' end
    if U.valid(world.CanvasForRenderingToTarget) then return nil,'warm' end
    local lib=U.find(RENDER)
    if not lib then return nil,'no KismetRenderingLibrary' end
    local t0=Thumbs.clock()
    local ran,why=pcall(function()
        local ctx={}
        lib:BeginDrawCanvasToRenderTarget(world,kept(lib,world),{},{},ctx)
        lib:EndDrawCanvasToRenderTarget(world,ctx)
    end)
    if not ran then
        frame.off=tostring(why)
        print('[StellarCoop][CL] closet thumbs: canvas warm-up failed: '..frame.off..' (framing off for this Lua load)\n')
        return nil,why
    end
    print(('[StellarCoop][CL] closet thumbs: canvas warm-up: the world\'s first begin draw took %.0f ms, in the '
        ..'first ticks after a load (B35)\n'):format((Thumbs.clock()-t0)*1000))
    return true
end
-- A frame that raised: framing off for this Lua load, one line.
local function frame_failed(why)
    frame.off=tostring(why)
    print('[StellarCoop][CL] closet thumbs: frame failed: '..frame.off..' (framing off for this Lua load, '
        ..frame.n..' framed before)\n')
    return nil,why
end
-- Perf round 16 (run34: Take picture's tick 18-23 ms, the square's draw and its PNG export in one tick): a frame in two
-- halves a caller may run in two ticks. frame_draw draws tex into the kept square target and holds it (frame.held):
-- ensure_framed and frame_warm wait until frame_export wrote it. crop (Make preview, B30): {x, y, w, h} the part of
-- tex drawn, as UV (Thumbs.crop); nil the whole texture. true, or nil and why.
function Thumbs.frame_draw(world, tex, crop)
    if frame.off then return nil,frame.off end
    if not (world and tex) then return nil,'no world or texture' end
    local lib=U.find(RENDER)
    if not lib then return nil,'no KismetRenderingLibrary' end
    local t0=Thumbs.clock()
    local ran,rt,t_rt=pcall(square,lib,world,tex,crop)
    if not ran then return frame_failed(rt) end
    frame.held={lib=lib,world=world,rt=rt,rt_s=t_rt-t0,draw_s=Thumbs.clock()-t_rt}
    return true
end
-- The held square written to dest_dir\dest_name (ExportRenderTarget). Read in Ghidra (build 26123051): its impl
-- FUN_1442b04f0 writes PNG through FUN_144267590 (CALL at 0x1442b152e), which reads the pixels with FUN_144265e30
-- (CALL at 0x144267605) then compresses them (ImageWrapper, GetCompressed(100) at 0x1442676f1). FUN_144265e30 calls
-- ReadPixels FUN_14461d020 (CALL at 0x144265fc2). ReadPixels runs its command FUN_14461d230 inline (CALL at
-- 0x14461d1a7) or enqueues it for the render thread (FUN_144647480 at 0x14461d1cd, FUN_1431b9100 at 0x14461d20f).
-- Both paths then wait in FUN_143a042c0(0) (CALL at 0x14461d1ae), which begins a render fence (FUN_143a038f0). The
-- command runs a scope named 'FlushRHIThreadTotal' (0x14592a638, LEA at 0x14461d27b), then reads the surface through
-- GDynamicRHI's vtable +0x310 (CALL at 0x14461d2f8). The game thread waits in that one call: it cannot be split in
-- Lua. The file, nil, the frame's s (draw and export), its parts, the export's s; or nil and why.
function Thumbs.frame_export(dest_dir, dest_name)
    local h=frame.held
    frame.held=nil
    if frame.off then return nil,frame.off end
    if not h then return nil,'no square drawn' end
    if not (dest_dir and dest_name) then return nil,'no path' end
    local lib,world,rt=h.lib,h.world,h.rt
    local file=dest_dir..'\\'..dest_name
    local clock=Thumbs.clock
    local t0=clock()
    local ran,why=pcall(function()
        -- One read a Lua load of the centre pixel (ReadRenderTargetPixel(WorldContextObject, TextureRenderTarget, X, Y)
        -- -> FColor, name in Ghidra at 0x14659e530): its alpha proves the blend mode at the next game check. Here, not
        -- in the draw: its flush is the export's own.
        if not frame.alpha_told then
            frame.alpha_told=true
            local ok,c=pcall(function() return lib:ReadRenderTargetPixel(world,rt,Thumbs.SIZE//2,Thumbs.SIZE//2) end)
            print('[StellarCoop][CL] closet thumbs: centre pixel of '..dest_name..' '..(ok and type(c)=='table'
                and ('R %s G %s B %s A %s'):format(tostring(c.R),tostring(c.G),tostring(c.B),tostring(c.A))
                or 'not read: '..tostring(c))..'\n')
        end
        lib:ExportRenderTarget(world,rt,dest_dir,dest_name)
        if not Thumbs.fs.exists(file) then error(file..' not written',0) end
    end)
    local export=clock()-t0
    local took=h.rt_s+h.draw_s+export
    local parts=('render target %.0f ms, draw %.0f ms, export %.0f ms'):format(h.rt_s*1000,h.draw_s*1000,
        export*1000)
    if not ran then return frame_failed(why) end
    frame.n=frame.n+1
    if frame.n==1 then
        -- The first frame of a Lua load pays the engine's warm-up: said with its parts, framing stays on.
        print(('[StellarCoop][CL] closet thumbs: %s took %.0f ms (%s): first frame of this Lua load (warm-up)\n'):format(
            dest_name,took*1000,parts))
    elseif took>Thumbs.SLOW then
        frame.off='a frame took '..('%.0f'):format(took*1000)..' ms'
        print(('[StellarCoop][CL] closet thumbs: %s took %.0f ms (%s): framing off for this Lua load\n'):format(
            dest_name,took*1000,parts))
    end
    return file,nil,took,parts,export
end
-- Both halves in one call (a pack image's frame: closet/equip/icons.lua's frame_next).
function Thumbs.frame_texture(world, tex, dest_dir, dest_name, crop)
    if not (world and tex and dest_dir and dest_name) then return nil,'no world, texture or path' end
    local drew,why=Thumbs.frame_draw(world,tex,crop)
    if not drew then return nil,why end
    return Thumbs.frame_export(dest_dir,dest_name)
end
function Thumbs.framing_off() return frame.off end
-- A square drawn by frame_draw waits for its export (perf round 16); frame_drop lets it go unwritten (coop off).
function Thumbs.framing_held() return frame.held~=nil end
function Thumbs.frame_drop() frame.held=nil end

local function path_of(o) return U.text(o:GetFullName()):match('^%S+ (.+)$') end
-- o while it is still the object met at path (core/actors.lua's same).
local function same(o,path)
    o=U.valid(o)
    return o and path_of(o)==path and o or nil
end

-- A texture by object path while it is in memory, never a load: core/unreal.lua's object_at, the engine's name-hash
-- find once proven (execConv_SoftObjectReferenceToObject 0x14482c540 calls FSoftObjectPath::ResolveObject
-- 0x142b82f40, whose only lookup is StaticFindObject 0x142b957b0 at 0x142b82f9a; build 26123051). Until the proof
-- (no pawn yet), or where the soft call fails, UE4SS's StaticFindObject walk.
function Thumbs.find(path)
    local ok, x, known = pcall(function() return U.object_at(path, U.controller()) end)
    if ok and known ~= nil then return U.valid(x) end
    return U.valid(StaticFindObject(path))
end
-- The lookup of a pack image path in steps: 'find' (in memory), 'load' (LoadAsset), 'found' (in memory again).
local LOOKUP = {'find', 'load', 'found'}

-- Build or reuse the square cache PNG for fit. source is a pack OutfitImage object path or a Texture2D.
-- User pak files are never written. nil and why: 'off' (framing is off for this Lua load), 'no texture' (the image
-- did not load: the tile keeps its pack icon), 'no world' (try again later), 'later' (stage only: the next step waits
-- for the next call) or the frame's error.
-- stage (B12 review of 8a2c3e45: each failing lookup still took 120 to 170 ms in one call): a table the caller keeps
-- per fit. With it, one step a call: the find, LoadAsset, the second find, then the frame, each on its own call.
-- Without it, all steps in one call. stage.steps counts the lookup steps taken.
function Thumbs.ensure_framed(root, id, source, world, stage)
    if not (root and id) then return nil,'no folder' end
    local dest = Thumbs.framed_file(root, id)
    if Thumbs.fs.exists(dest) then return dest end
    if frame.off then return nil,'off' end
    local tex
    local none, path = Thumbs.none_file(root, id), nil
    if type(source) == 'string' and source ~= '' then
        path = source:gsub("^Texture2D'", ''):gsub("'$", '')
        -- B12: an image that did not load in an earlier Lua load is not looked up again. Each try walked the object
        -- array and ran LoadAsset: about 170 ms, 37 of them in one frame of run14.
        -- shortcut: a pack that starts to load its image under the same path keeps the glyph until its .none file is
        -- deleted; check per pak mount if packs ever load their images late.
        if Thumbs.fs.read(none) == path then return nil,'no texture' end
        local st = stage or {}
        -- Run35c review: a texture found at an earlier call only while it is still the object it was (nothing of the
        -- engine holds it between two calls: a collection frees it). Gone, the lookup starts again. Round 18 review:
        -- checked by its own name at the find (st.at), never by the pack text. The two can differ (letter case, a
        -- redirector): the check then failed at each call and the fit was never framed.
        if st.tex then
            local ok, held = pcall(same, st.tex, st.at)
            tex = ok and held or nil
            if not tex then
                st.tex, st.n = nil, 0
                print('[StellarCoop][CL] closet thumbs: ' .. id .. ' image ' .. path .. ' went between two calls: '
                    .. 'looked up again (run35c review)\n')
            end
        end
        while not tex and (st.n or 0) < #LOOKUP do
            st.n = (st.n or 0) + 1
            st.steps = (st.steps or 0) + 1
            local step = LOOKUP[st.n]
            if step == 'load' then
                if type(LoadAsset) == 'function' then pcall(LoadAsset, path) end -- As closet/dress.lua does.
            else
                local ok, got, at = pcall(function()
                    local t = Thumbs.find(path)
                    return t, t and path_of(t)
                end)
                tex = ok and got or nil
                st.at = tex and at
            end
            st.tex = tex
            if tex and stage then return nil,'later' end -- Found: framed at the next call.
            if stage and st.n < #LOOKUP then return nil,'later' end
        end
    elseif source then
        tex = U.valid(source)
    end
    if not tex then
        if path then Thumbs.fs.write(none, path) end
        return nil,'no texture'
    end
    if not world then
        local ok, got = pcall(function()
            local p = require('core.player')
            local pawn = p.pawn and p.pawn() or p.get and p.get() or p.her and p.her()
            return pawn and pawn.GetWorld and pawn:GetWorld()
        end)
        world = ok and got or nil
    end
    if not world then return nil,'no world' end
    if frame.held then return nil,'later' end -- Make preview's square waits for its export in the kept target.
    return Thumbs.frame_texture(world, tex, Thumbs.framed_folder(root), Thumbs.key(id) .. '.png')
end
-- What a fit's pictures show: v1, its mesh, its skin slots, each piece's slot, materials and off mark.
function Thumbs.stamp(fit)
    local skin,pieces={},{}
    for index in pairs(fit.Skin or {}) do skin[#skin+1]=index end
    table.sort(skin)
    for _,p in ipairs(fit.Pieces) do
        pieces[#pieces+1]=p.Slot..'='..table.concat(p.Materials,',')..(p.Off and '-' or '')
    end
    local line='v1|'..fit.Mesh..'|'..table.concat(skin,',')..'|'..table.concat(pieces,';')
    if not fit.Whole then return line end
    -- A Whole fit (closet/fits.lua): also the slots its full picture hides.
    local hides={}
    for _,index in ipairs(fit.Hidden or {}) do hides[#hides+1]=index end
    for index,on in pairs(fit.Toggles or {}) do if not on then hides[#hides+1]=index end end
    table.sort(hides)
    return line..'|'..table.concat(hides,',')
end
-- A fit's pictures: {slot, show={[material index]=true}, region} a piece, then full (the pieces it shows by default
-- and its skin; a Whole fit's full has whole=fit instead: Fits.shows on the loaded mesh's slot count).
-- A piece's region: SLOT for the slots of the hands and the feet, else TAB of its closet/slots.lua menu, else full.
local TAB={full='full',head='head',torso='torso',arms='arms',hips='hips',intimate='hips',legs='legs',body='full',
    weapon='full'}
local SLOT={Gloves='hands',Fingernails='hands',TattooHand='hands',BraceletL='hands',BraceletR='hands',Rings='hands',
    Shoes='feet',Toenails='feet',TattooFoot='feet',AnkletL='feet',AnkletR='feet'}
local function region(slot) return SLOT[slot] or TAB[Slots.menu(slot) or slot] or 'full' end
function Thumbs.pictures(fit)
    local out,whole={},{}
    for index in pairs(fit.Skin or {}) do whole[index]=true end
    for _,p in ipairs(fit.Pieces) do
        local show={}
        for _,index in ipairs(p.Materials) do
            show[index]=true
            if not p.Off then whole[index]=true end
        end
        out[#out+1]={slot=p.Slot,show=show,region=region(p.Slot)}
    end
    out[#out+1]={slot=Thumbs.FULL,show=whole,region='full',whole=fit.Whole and fit or nil}
    return out
end
-- The capture's place and turn for the bones at a and b of a region spec {min=, lift=}, the mesh's front turned yaw:
-- the middle seen from VIEW degrees right of the front and above, at the distance whose FOV holds the span with its
-- margin. Also gives that distance.
-- The middle (raised by lift) of the bones at a and b of a region spec and the span framed (cm, min and MARGIN).
function Thumbs.span(a,b,spec)
    return {X=(a.X+b.X)/2,Y=(a.Y+b.Y)/2,Z=(a.Z+b.Z)/2+(spec.lift or 0)},
        math.max(math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2),spec.min or 0)*Thumbs.MARGIN
end
function Thumbs.frame(a,b,spec,yaw)
    local mid,span=Thumbs.span(a,b,spec)
    local d=span/2/math.tan(math.rad(Thumbs.FOV/2))
    local az,el=math.rad(yaw+Thumbs.VIEW[1]),math.rad(Thumbs.VIEW[2])
    local eye={X=mid.X+d*math.cos(el)*math.cos(az),Y=mid.Y+d*math.cos(el)*math.sin(az),Z=mid.Z+d*math.sin(el)}
    return eye,{Pitch=-Thumbs.VIEW[2],Yaw=math.deg(az)+180,Roll=0},d
end

-- A head fit (any slot of the head group): worn on her head, never a picture of its own.
function Thumbs.head(fit) return fit~=nil and Slots.group(fit.Slot)=='head' end

function Thumbs.new(o)
    local log=o.log or function() end
    local fits=o.fits or Fits
    local fs=o.fs or Thumbs.fs
    local store=o.store or {save=function() end,load=function() end,clear=function() end}
    local find=o.find or U.find
    local usable=o.usable or Dress.usable
    local clock=o.clock or os.clock
    local her=o.her or function() return U.her(U.valid(require('UEHelpers').GetPlayer())) end
    local self={}
    -- run: {jobs={{fit, slot, show, region, file, last=<the fit's stamp on its last picture>}}, i=the next job,
    -- shoot=its sections are shown, rig={actor, path, c, m, rt, world, yaw}, fit=the fit on the mesh, count=its
    -- material slots, wait=no capture before, made, failed, fit_made, fit_failed, check_at, busy, dirs={made folders}}.
    local run
    local swept=false
    -- Make preview between its capture and its export (B35): {fit, done, world, a=the capture, c=its component,
    -- rt=its target, crop, line=its 'preview made' words, view, look, ticks, press=the press's s, drawn=its square
    -- drawn, draw=the draw's s}.
    local pending
    -- Make preview's written square waiting for its answer at the next tick (review of 7b2611da): {fit, done, file}.
    local answering
    -- Make preview's capture warming up while the framing mode is open (B31, warm): {world, a, c, rt, look, volumes,
    -- n=its captures, ticks since the last, at=the last's s, ms=the slowest's ms}.
    local warm

    -- The key of the first wait (WHY), or nil; the menu left out with skip_menu.
    local function busy(skip_menu)
        if not skip_menu and o.menu_open and o.menu_open() then return 'menu' end
        if o.paused and o.paused() then return 'screen' end
        if o.world and not o.world() then return 'loading' end
        local eve=her()
        if not eve then return 'loading' end
        local theater=(o.status and o.status() or ''):match('theater=(%S+)') -- The link's cutscene state.
        if theater and theater~='none' and theater~='fault' or eve:IsAttachedToLevelSequenceWithoutPlayable()==true then
            return 'cutscene'
        end
        if eve:IsBattle()==true or Player.engaged(eve,Thumbs.NEAR) then return 'combat' end
        return nil
    end
    -- The rig gone if it is still the one made, its target released, the link file cleared. Run35c review: its
    -- target only while the rig is there (its TextureTarget holds it); with its world gone the pointer is stale.
    local function remove(rig)
        local a=same(rig.actor,rig.path)
        if a then
            pcall(function() a:K2_DestroyActor() end)
            if rig.rt then pcall(function() find(RENDER):ReleaseRenderTarget2D(rig.rt) end) end
        elseif rig.rt then
            log('closet thumbs: the rig\'s target left to its world, never released through a stale pointer (run35c)')
        end
        store.clear()
    end
    local function finish(why)
        local r=run
        run=nil
        if r.rig then remove(r.rig) end
        log(string.format('closet thumbs: %s, %d made, %d failed',why or 'done',r.made,r.failed))
    end
    -- An earlier Lua load's rig, by the path its file keeps: removed when it is still a SceneCapture2D.
    local function sweep()
        swept=true
        local p=store.load()
        if not p then return end
        local a=U.valid(StaticFindObject(p))
        if a and a:IsA(find(CAPTURE)) then
            a:K2_DestroyActor()
            log('closet thumbs: an earlier Lua load\'s capture rig removed')
        end
        store.clear()
    end
    -- A capture's w x h RTF_RGBA8 target at the screen's display gamma (B31, Thumbs.screen_gamma); the gamma logged
    -- when it changes.
    local gamma
    local function target(world,w,h)
        local rt=find(RENDER):CreateRenderTarget2D(world,w,h,RGBA8,{R=0,G=0,B=0,A=1},false)
        local g,why=Thumbs.screen_gamma(find)
        rt.TargetGamma=g
        if g~=gamma then
            gamma=g
            log(('closet thumbs: capture targets at display gamma %.2f, the screen\'s (B31: %s)'):format(g,
                why or 'SB\'s GetDisplayGamma'))
        end
        return rt
    end
    -- The rig, 50 m above EVE; its path kept before anything else can fail.
    local function spawn()
        local eve=her()
        local body=U.valid(eve.Mesh)
        local at,turn=U.value_of(body:K2_GetComponentLocation()),U.value_of(body:K2_GetComponentRotation())
        local base={X=at.X,Y=at.Y,Z=at.Z+Thumbs.UP}
        local world=eve:GetWorld()
        local a=U.valid(world:SpawnActor(find(CAPTURE),base,{Pitch=0,Yaw=0,Roll=0}))
        if not a then error('no SceneCapture2D could be spawned',0) end
        local rig={actor=a,path=path_of(a),world=world,yaw=U.value_of(eve:K2_GetActorRotation()).Yaw}
        run.rig=rig
        store.save(rig.path)
        local c=a.CaptureComponent2D
        rig.rt=target(world,Thumbs.SIZE,Thumbs.SIZE)
        c.TextureTarget=rig.rt
        c.bCaptureEveryFrame=false
        c.bCaptureOnMovement=false
        c.CaptureSource=FINAL_LDR
        c.PrimitiveRenderMode=SHOW_ONLY
        c.FOVAngle=Thumbs.FOV
        local m=U.valid(a:AddComponentByClass(find(SKINNED),true,
            {Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false))
        if not m then error('no mesh could be added to the rig',0) end
        m:SetCollisionEnabled(0)
        m.bForceMipStreaming=true
        m:K2_SetWorldLocationAndRotation(base,turn,false,{},true)
        c:ShowOnlyComponent(m)
        rig.c,rig.m=c,m
    end
    -- The fit's mesh on the rig, or its pictures skipped.
    local function load(job)
        local fit=fits.get(job.fit)
        local mesh,why=usable(fit.Mesh)
        if not mesh then
            log('closet thumbs: '..job.fit..' skipped: '..tostring(why))
            while run.jobs[run.i] and run.jobs[run.i].fit==job.fit do run.i,run.failed=run.i+1,run.failed+1 end
            return
        end
        local m=run.rig.m
        m:SetSkeletalMesh(mesh,true)
        m:SetForcedLOD(1) -- LOD 0.
        m:PrestreamTextures(2,true,0)
        run.fit,run.count,run.wait,run.shoot=job.fit,m:GetNumMaterials(),clock()+Thumbs.WAIT,false
        run.fit_made,run.fit_failed=0,0
    end
    -- The picture framed, captured and exported; the next job once its file is there or it failed again.
    local function shoot(job)
        local rig=run.rig
        local spec=Thumbs.REGIONS[job.region] or Thumbs.REGIONS.full
        local eye,rot=Thumbs.frame(U.value_of(rig.m:GetSocketLocation(FName(spec[1]))),
            U.value_of(rig.m:GetSocketLocation(FName(spec[2]))),spec,rig.yaw)
        rig.actor:K2_SetActorLocationAndRotation(eye,rot,false,{},false)
        rig.c:CaptureScene()
        local dir=Thumbs.folder(o.folder,job.fit)
        find(RENDER):ExportRenderTarget(rig.world,rig.rt,dir,job.slot..'.png')
        if fs.exists(job.file) then run.made,run.fit_made=run.made+1,run.fit_made+1
        elseif not run.dirs[dir] then -- The export made no folder: made once, the picture exported again.
            run.dirs[dir]=true
            fs.mkdir(dir)
            return
        else
            run.failed,run.fit_failed=run.failed+1,run.fit_failed+1
            log('closet thumbs: '..job.file..' not written')
        end
        run.i,run.shoot=run.i+1,false
        if job.last then
            if run.fit_failed==0 then fs.write(dir..'\\stamp.txt',job.last) end
            log(string.format('closet thumbs: %s %d/%d',job.fit,run.fit_made,run.fit_made+run.fit_failed))
        end
    end
    local function step()
        local job=run.jobs[run.i]
        if not job then return finish() end
        if not run.rig then return spawn() end
        if run.fit~=job.fit then return load(job) end
        if clock()<run.wait then return end
        if not run.shoot then -- Its sections on every LOD, the others hidden; the capture in the next frame.
            -- run.count: GetNumMaterials of the rig mesh (load).
            Dress.show_only(run.rig.m,run.count,job.whole and Fits.shows(job.whole,run.count) or job.show)
            run.shoot=true
            return
        end
        shoot(job)
    end

    -- coop closet thumbs: the pictures to make queued, the run started; or why not. menu: from the Equipment page's
    -- row, which skips the SBO menu's wait.
    function self.run(redo,only,menu)
        if run then return false,'closet thumbs: already running' end
        if only and not fits.get(only) then return false,'closet thumbs: no fit map for '..tostring(only) end
        if only and Thumbs.head(fits.get(only)) then return false,'closet thumbs: '..only..' is a head piece: no pictures' end
        if only and not o.installed(only) then return false,'closet thumbs: '..only..' is not installed' end
        if not o.folder then return false,'closet thumbs: the mod folder is not known' end
        local why=busy(menu)
        if why then return false,'closet thumbs: '..WHY[why] end
        local ids={}
        -- The bulk run skips the game's own suits (closet/suits.lua): the game's icon is their picture; a run of one
        -- (a row's Preview picture) still makes it.
        for id,fit in pairs(fits.all()) do
            local stock=not only and fit.Origin=='original' and fit.Slot=='FullOutfit'
            if (not only or id==only) and not stock and not Thumbs.head(fit) and o.installed(id) then ids[#ids+1]=id end
        end
        table.sort(ids)
        local jobs,outfits,cached={},0,0
        for _,id in ipairs(ids) do
            local fit=fits.get(id)
            local stamp=Thumbs.stamp(fit)
            local kept=not redo and fs.read(Thumbs.folder(o.folder,id)..'\\stamp.txt')==stamp
            local first=#jobs+1
            for _,p in ipairs(Thumbs.pictures(fit)) do
                p.fit,p.file=id,Thumbs.file(o.folder,id,p.slot)
                if kept and fs.exists(p.file) then cached=cached+1 else jobs[#jobs+1]=p end
            end
            if #jobs>=first then jobs[#jobs].last,outfits=stamp,outfits+1 end
        end
        if #jobs==0 then
            return true,'closet thumbs: every picture is there ('..cached..'); coop closet thumbs redo makes them again'
        end
        run={jobs=jobs,i=1,shoot=false,made=0,failed=0,check_at=0,dirs={}}
        local line=string.format('closet thumbs: %d picture(s) of %d outfit(s) to make, one a frame, %d cached',#jobs,
            outfits,cached)
        log(line)
        return true,line..' (UE4SS.log follows)'
    end
    -- Make preview's capture and its target gone. Run35c review: only while the capture is still the one spawned (its
    -- TextureTarget holds the target); one gone with its world took its target along.
    local function drop(p)
        if not same(p.a,p.path) then return end
        if p.rt then pcall(function() find(RENDER):ReleaseRenderTarget2D(p.rt) end) end
        pcall(function() p.a:K2_DestroyActor() end)
    end
    -- The capture c at the studio camera (shot): its place, its own rotation (B30; its front when the shot has none),
    -- its FieldOfView (the tanv view's width when absent). The rotation and the FOV.
    local function aim(c,shot)
        local rot=shot.rot or Thumbs.aim(shot.at,shot.look,1,1)
        local fov=tonumber(shot.fov) or 2*math.deg(math.atan(shot.tanv*Thumbs.VIEW_W/Thumbs.VIEW_H))
        -- B30: placed by USceneComponent.K2_SetWorldLocationAndRotation(NewLocation, NewRotation, bSweep,
        -- SweepHitResult, bTeleport) (native pair 0x14664bbc0: name 0x1466487d8, exec 0x14490a790), a reflected
        -- FRotator by field names, not SpawnActor's rotator (the picture came out turned up as far as the camera
        -- looked down).
        c:K2_SetWorldLocationAndRotation(shot.at,rot,false,{},true)
        c.FOVAngle=fov
        return rot,fov
    end
    -- Make preview's capture: a SceneCapture2D at the studio camera (aim), the whole scene in final LDR colour into a
    -- new w x h target, the camera's look (look_like, its rendering state kept). {world, a, c, rt, look, rot, fov}, or
    -- nil and why.
    local function preview_rig(world,shot,w,h)
        local p={world=world}
        local ran,why=pcall(function()
            p.a=U.valid(world:SpawnActor(find(CAPTURE),shot.at,{Pitch=0,Yaw=0,Roll=0}))
                or error('no SceneCapture2D could be spawned',0)
            p.path=path_of(p.a)
            p.c=p.a.CaptureComponent2D
            p.rot,p.fov=aim(p.c,shot)
            p.rt=target(world,w,h)
            p.c.TextureTarget=p.rt
            p.c.bCaptureEveryFrame=false
            p.c.bCaptureOnMovement=false
            p.c.CaptureSource=FINAL_LDR
            p.look=Thumbs.look_like(p.c,shot.cam)
        end)
        if not ran then drop(p); return nil,why end
        return p
    end
    -- The framing mode's end without a picture (closet/equip/page.lua), coop off: the warm capture gone.
    function self.cool()
        if not warm then return end
        drop(warm)
        log(('closet thumbs: preview warm-up dropped after %d capture(s)'):format(warm.n or 0))
        warm=nil
    end
    -- Make preview's framing mode opened (closet/equip/page.lua): a WARM_W x WARM_H capture at the studio camera
    -- (shot), captured now, then each WARM_GAP ticks until WARM_N (tick); make takes it (header, B31). The world's
    -- volumes read while coop closet debug is on. true, or false and why.
    -- shortcut: the warm-up looks where the camera was when the framing opened; the curve reads that luminance. Warm
    -- up again on a camera move if a game check finds pictures off after a long zoom.
    function self.warm(shot)
        self.cool()
        if run then return false,'closet thumbs: running' end
        if pending then return false,'closet thumbs: a preview picture is being made' end
        if not o.folder then return false,'closet thumbs: the mod folder is not known' end
        if not (shot and shot.at and shot.look and shot.tanv) then return false,'closet thumbs: no closet camera' end
        local eve=her()
        if not eve then return false,'closet thumbs: '..WHY.loading end
        local t0=clock()
        local p,why=preview_rig(eve:GetWorld(),shot,Thumbs.WARM_W,Thumbs.WARM_H)
        if not p then return false,'closet thumbs: '..tostring(why) end
        local ran,err=pcall(function() p.c:CaptureScene() end)
        if not ran then drop(p); return false,'closet thumbs: '..tostring(err) end
        p.volumes=Thumbs.volumes()
        p.n,p.ticks,p.at=1,0,clock()
        p.ms=(p.at-t0)*1000
        warm=p
        -- B31's check: the warm-up's cost and the curves the picture may need.
        log(('closet thumbs: preview warm-up: capture 1 of %d took %.0f ms on the game thread; %s; %s'):format(
            Thumbs.WARM_N,p.ms,p.look,p.volumes))
        return true
    end
    -- One warm-up capture WARM_GAP ticks after the last, until WARM_N; a capture gone (a map change) ends it.
    local function warm_step()
        warm.ticks=warm.ticks+1
        if warm.n>=Thumbs.WARM_N or warm.ticks<Thumbs.WARM_GAP then return end
        local t0=clock()
        local ran,why=pcall(function()
            if not same(warm.a,warm.path) then error('its capture went',0) end
            warm.c:CaptureScene()
        end)
        if not ran then
            log('closet thumbs: preview warm-up stopped after '..warm.n..' capture(s): '..tostring(why))
            drop(warm)
            warm=nil
            return
        end
        warm.n,warm.ticks,warm.at=warm.n+1,0,clock()
        warm.ms=math.max(warm.ms,(warm.at-t0)*1000)
        if warm.n==Thumbs.WARM_N then
            log(('closet thumbs: preview warm-up: %d captures, the slowest %.0f ms'):format(warm.n,warm.ms))
        end
    end
    -- Make preview's end: the capture gone, its answer done(false, why) and one line.
    local function make_failed(p,why)
        drop(p)
        log('closet thumbs: '..p.fit..' preview not made: '..tostring(why))
        if p.done then
            local ok,err=pcall(p.done,false,'closet thumbs: '..tostring(why))
            if not ok then log('closet thumbs: the preview picture\'s answer failed: '..tostring(err)) end
        end
    end
    -- Make preview's second part, MAKE_WAIT ticks after its capture: the guide square drawn from it into the kept
    -- target (Thumbs.frame_draw). Perf round 16 (run34: draw 9 ms and export 11-21 ms in one tick of 18-23 ms): the
    -- export waits for the next tick (finish_make). Run35c review: drawn only while the capture is still the one
    -- spawned (U.valid passes on a pointer whose object went; its full name then differs).
    local function draw_make()
        local p=pending
        local t0=clock()
        local ran,why=pcall(function()
            if not same(p.a,p.path) then error('the capture went before its draw',0) end
            local drew,err=Thumbs.frame_draw(p.world,p.rt,p.crop)
            if not drew then error(tostring(err),0) end
        end)
        p.draw=clock()-t0
        if ran then p.drawn=true; return end
        pending=nil
        make_failed(p,why)
    end
    -- Make preview's answer, the tick after its export (review of 7b2611da: run34's thumbs lap was 2 ms over the
    -- export with the answer's icon import and reicons in the same tick): done(true, file) and its time in one line.
    local function answer_make()
        local a=answering
        answering=nil
        local t0=clock()
        local ok,err=pcall(a.done,true,a.file)
        if not ok then log('closet thumbs: the preview picture\'s answer failed: '..tostring(err)) end
        log(('closet thumbs: %s preview answered at the tick after its export in %.0f ms (review of 7b2611da)')
            :format(a.fit,(clock()-t0)*1000))
    end
    -- Make preview's third part, the tick after its draw: the square written (Thumbs.frame_export), last.png while
    -- coop closet debug is on (the export's wait already paid), the capture gone, the mark, three log lines, then
    -- done(true, file) at the next tick (answer_make) or done(false, why) at once. Run35c review: a capture gone
    -- since the draw (its world with it) lets the held square go unwritten.
    local function finish_make()
        local p=pending
        pending=nil
        local t0=clock()
        local file,export,last_s=nil,0,0
        local ran,why=pcall(function()
            if not same(p.a,p.path) then
                Thumbs.frame_drop()
                error('the capture went before its export',0)
            end
            local t1=clock()
            local made,err,_,_,alone=Thumbs.frame_export(Thumbs.framed_folder(o.folder),Thumbs.key(p.fit)..'.png')
            export=tonumber(alone) or clock()-t1
            file=made or error(tostring(err),0)
            if Debug.on then
                local t2=clock()
                local dir=o.folder..'\\'..Thumbs.DIR..'\\'..Thumbs.MAKE_VIEW
                local last=dir..'\\'..Thumbs.MAKE_LAST
                find(RENDER):ExportRenderTarget(p.world,p.rt,dir,Thumbs.MAKE_LAST)
                if not fs.exists(last) then -- The export made no folder: made, the view exported again.
                    fs.mkdir(dir)
                    find(RENDER):ExportRenderTarget(p.world,p.rt,dir,Thumbs.MAKE_LAST)
                end
                if not fs.exists(last) then log('closet thumbs: '..last..' not written') end
                last_s=clock()-t2
            end
        end)
        if not ran then return make_failed(p,why) end
        drop(p)
        local t3=clock()
        if not fs.write(Thumbs.made_file(o.folder,p.fit),'make') then
            log('closet thumbs: '..p.fit..' mark not written')
        end
        local mark_s=clock()-t3
        -- B35's check: the press's game-thread time in its three ticks. Round 16 review: the export is frame_export's
        -- own figure; last.png and the mark have theirs.
        log(('%s; took %.0f ms on the game thread (press %.0f, draw %.0f, export %.0f, last.png %.0f, mark %.0f, %d '
            ..'ticks apart); %s\\%s %s'):format(p.line,(p.press+p.draw+clock()-t0)*1000,p.press*1000,p.draw*1000,
            export*1000,last_s*1000,mark_s*1000,p.ticks,Thumbs.MAKE_VIEW,Thumbs.MAKE_LAST,
            Debug.on and 'written (coop closet debug on)' or 'off (coop closet debug on writes it)'))
        log(p.view)
        log(p.look)
        if p.done then answering={fit=p.fit,done=p.done,file=file} end
    end
    -- B35, review of e62c7514: the world's first canvas draw (Thumbs.frame_warm) in the first ticks after our HUD
    -- shows again (a save load, a map change), where run33b's frames took 100 to 600 ms anyway, never on a press. Each
    -- tick with our HUD shown tries until EVE is there; a world that has its canvas draws nothing.
    local shown,canvas_due,canvas_waits=false,false,0
    local function warm_canvas()
        local eve=her()
        if not eve then return end
        if Thumbs.framing_held() then return end -- Make preview's square in the kept target: the next tick.
        canvas_due=false
        if Thumbs.frame_warm(eve:GetWorld())==true and canvas_waits>0 then
            log(('closet thumbs: canvas warm-up in a pass of its own after %d busy pass(es) (perf round 15)'):format(
                canvas_waits))
        end
    end
    -- Each frame on the game thread: an earlier load's rig swept once; the canvas warmed after a load; a Make
    -- preview's draw once it waited, its export at the next tick, its answer at the tick after; while running, one
    -- step unless it waits.
    function self.tick()
        if not swept then
            local ran,why=pcall(sweep)
            if not ran then log('closet thumbs: the sweep failed: '..tostring(why)) end
        end
        local up=(not o.world or o.world()) and true or false
        if up and not shown then canvas_due,canvas_waits=true,0 end
        shown=up
        if canvas_due and up and o.room and not o.room() and canvas_waits<Thumbs.ROOM_WAIT then
            canvas_waits=canvas_waits+1
        elseif canvas_due and up then
            local ran,why=pcall(warm_canvas)
            if not ran then
                canvas_due=false
                log('closet thumbs: the canvas warm-up failed: '..tostring(why))
            end
        end
        if answering then answer_make() end
        if pending then
            pending.ticks=pending.ticks+1
            if pending.drawn then finish_make()
            elseif pending.ticks>=Thumbs.MAKE_WAIT then draw_make() end
        end
        if warm then warm_step() end
        if not run then return end
        local rig=run.rig
        if rig and not same(rig.actor,rig.path) then return finish('stopped, the map changed') end
        -- A raise ends the run with its rig removed: main/frame.lua's guard logs a function's first raise only.
        local ran,why=pcall(function()
            local t=clock()
            if t>=run.check_at then run.check_at,run.busy=t+Thumbs.CHECK,busy() end
            if not run.busy then step() end
        end)
        if not ran then finish('stopped: '..tostring(why)) end
    end
    -- coop off: the run ends, its rig removed; a Make preview not yet written goes with its capture, a warm-up too; a
    -- written square's answer not yet given is dropped (its file stays for the next list).
    function self.stop()
        if run then finish('stopped') end
        self.cool()
        if answering then
            log('closet thumbs: '..answering.fit..' preview written, its answer dropped at coop off')
            answering=nil
        end
        if pending then
            if pending.drawn then Thumbs.frame_drop() end
            drop(pending)
            log('closet thumbs: '..pending.fit..' preview stopped before its export')
            pending=nil
        end
    end
    function self.running() return run~=nil end
    -- The Equipment page's Clear preview pictures: <mod folder>\closet-thumbs deleted with every picture and stamp in
    -- it;
    -- or why not (a run going would leave half its files).
    function self.clear()
        if run then return false,'closet thumbs: running' end
        if not o.folder then return false,'closet thumbs: the mod folder is not known' end
        fs.rmdir(o.folder..'\\'..Thumbs.DIR)
        log('closet thumbs: every picture deleted')
        return true
    end
    -- The Equipment page's Preview picture: fit's full.png (with slot, a head piece's <slot>.png, the picture its tile
    -- shows) as the studio camera shows EVE now (shot: the camera's
    -- {at, look, tanv}, closet/equip/camera.lua's shot): a SceneCapture2D at the camera looking at its look point, the
    -- whole scene, a SNAP_W x SNAP_H target, exported, then the capture and the target go. The file is there, or why
    -- not.
    -- Make preview (closet/equip/page.lua's framing mode): box ({x, y, s}, the guide in SCREEN units) as the studio
    -- camera shows it now (shot: {at, look, tanv, fov, rot}): its whole view captured once (B30: the camera's place,
    -- rotation and FieldOfView; B35: view_size), a camera cut (B31), by the warm capture when there is one (B31:
    -- warm), else by a new one. MAKE_WAIT ticks later (tick) the box is cropped
    -- from it (Thumbs.crop) into fit's square icon (framed_file, INSET: the picture every row of fit shows), then
    -- done(true, file) or done(false, why). true when the capture is made, or false and why.
    function self.make(fit,shot,box,done)
        if run then return false,'closet thumbs: running' end
        if pending then return false,'closet thumbs: a preview picture is being made' end
        if not o.folder then return false,'closet thumbs: the mod folder is not known' end
        if not (fit and fits.get(fit)) then return false,'closet thumbs: no fit map for '..tostring(fit) end
        if not (shot and shot.at and shot.look and shot.tanv and box) then return false,'closet thumbs: no closet camera' end
        local eve=her()
        if not eve then return false,'closet thumbs: '..WHY.loading end
        local t0=clock()
        local world=eve:GetWorld()
        if warm and not same(warm.a,warm.path) then self.cool() end -- Gone with its world.
        -- The controller's camera (APlayerCameraManager GetCameraLocation, GetFOVAngle [R fight/gunmode/g0.lua;
        -- closet/ui/probe.lua: GetFOVAngle native table 0x14661c960]), logged next to the studio camera.
        local seen,sfov='?','?'
        local okc,pc=pcall(o.controller or U.controller)
        if okc and pc then
            local okl,cl=pcall(function() return U.value_of(pc.PlayerCameraManager:GetCameraLocation()) end)
            local okf,cf=pcall(function() return U.value_of(pc.PlayerCameraManager:GetFOVAngle()) end)
            if okl and type(cl)=='table' and tonumber(cl.X) then seen=('%.1f %.1f %.1f'):format(cl.X,cl.Y,cl.Z) end
            if okf and tonumber(cf) then sfov=('%.1f'):format(cf) end
        end
        local crop=Thumbs.crop(box)
        local w,h=Thumbs.view_size(crop)
        local p,why,rot,fov
        -- B31's check: how far the warm-up came (its captures and the time since its last).
        local warmed='none'
        if warm then
            p,warm=warm,nil
            warmed=('%d of %d captures, the last %.0f ms before'):format(p.n,Thumbs.WARM_N,(t0-p.at)*1000)
            local small=p.rt
            p.rt=nil
            local ran,err=pcall(function()
                p.rt=target(world,w,h)
                p.c.TextureTarget=p.rt
                p.rot,p.fov=aim(p.c,shot) -- The camera as it is now.
            end)
            pcall(function() find(RENDER):ReleaseRenderTarget2D(small) end)
            if not ran then drop(p); return false,'closet thumbs: '..tostring(err) end
        else
            p,why=preview_rig(world,shot,w,h)
            if not p then return false,'closet thumbs: '..tostring(why) end
            p.volumes=Thumbs.volumes()
        end
        rot,fov=p.rot,p.fov
        p.fit,p.done,p.crop,p.ticks=fit,done,crop,0
        local back,cut
        local ran
        ran,why=pcall(function()
            local c=p.c
            c.bCameraCutThisFrame=true -- B31: its exposure straight to its target (header).
            cut=tostring(U.value_of(c.bCameraCutThisFrame))
            c:CaptureScene()
            -- Read back: K2_GetComponentLocation, K2_GetComponentRotation (native entries 0x14664bb30, 0x14664bb40),
            -- FOVAngle (+0x324).
            local okb,got=pcall(function()
                local l,r=U.value_of(c:K2_GetComponentLocation()),U.value_of(c:K2_GetComponentRotation())
                return ('%.1f %.1f %.1f, pitch %.1f yaw %.1f roll %.1f, FOVAngle %.1f'):format(l.X,l.Y,l.Z,r.Pitch,
                    r.Yaw,r.Roll,tonumber(U.value_of(c.FOVAngle)) or -1)
            end)
            back=okb and got or 'not read: '..tostring(got)
        end)
        if not ran then drop(p); return false,'closet thumbs: '..tostring(why) end
        -- The log lines finish_make writes once the picture is there.
        p.line=('closet thumbs: %s preview made from box %d %d %d: uv %.3f %.3f %.3f %.3f of a %dx%d view'):format(
            fit,box.x,box.y,box.s,crop.x,crop.y,crop.w,crop.h,w,h)
        -- B30's check: the capture as it read back against the studio camera asked for and the controller's.
        p.view=('closet thumbs: preview view: capture at %s; asked %.1f %.1f %.1f, pitch %.1f yaw %.1f roll %.1f, fov '
            ..'%.1f; controller camera %s fov %s'):format(back,shot.at.X,shot.at.Y,shot.at.Z,rot.Pitch,rot.Yaw,
            rot.Roll or 0,fov,seen,sfov)
        -- B31's check: the warm-up, the look copied with each exposure curve, the volumes' curves.
        p.look=('closet thumbs: preview look: 1 capture, camera cut %s, warm-up %s; %s; %s'):format(cut,warmed,
            tostring(p.look),tostring(p.volumes))
        p.press=clock()-t0
        pending=p
        return true
    end
    -- Make preview's guide place (B19): region's (REGIONS: head, full) two bones on mesh (the studio's Mesh_Body,
    -- EVE's skeleton) framed as Thumbs.span, projected as make's crop (Thumbs.project with the controller and
    -- GetViewportSize): {x, y} its middle on the screen and half the span's height there, in SCREEN units. nil and why
    -- when a bone or the projection does not read.
    function self.spot(mesh,region)
        local ran,got,why=pcall(function()
            local spec=Thumbs.REGIONS[region] or Thumbs.REGIONS.full
            local a=U.value_of(mesh:GetSocketLocation(FName(spec[1])))
            local b=U.value_of(mesh:GetSocketLocation(FName(spec[2])))
            local mid,span=Thumbs.span(a,b,spec)
            local pc=(o.controller or U.controller)()
            if not pc then return nil,'no player controller' end
            local px=U.value_of(find(LAYOUT):GetViewportSize(pc))
            if not (px and tonumber(px.X) and tonumber(px.Y) and px.X>0 and px.Y>0) then return nil,'no viewport' end
            local x,y=Thumbs.project(pc,px,mid)
            local _,top=Thumbs.project(pc,px,{X=mid.X,Y=mid.Y,Z=mid.Z+span/2})
            if not (x and top) then return nil,'her middle did not project' end
            return {x=x,y=y,half=math.abs(y-top)}
        end)
        if not ran then return nil,tostring(got) end
        return got,why
    end
    function self.snap(fit,shot,slot)
        if run then return false,'closet thumbs: running' end
        if not o.folder then return false,'closet thumbs: the mod folder is not known' end
        if not (fit and fits.get(fit)) then return false,'closet thumbs: no fit map for '..tostring(fit) end
        if Thumbs.head(fits.get(fit)) and not slot then
            return false,'closet thumbs: '..fit..' is a head piece: no pictures'
        end
        local name=(slot or Thumbs.FULL)..'.png'
        if not (shot and shot.at and shot.look and shot.tanv) then return false,'closet thumbs: no closet camera' end
        local eve=her()
        if not eve then return false,'closet thumbs: '..WHY.loading end
        local world=eve:GetWorld()
        local rot,fov=Thumbs.aim(shot.at,shot.look,shot.tanv,Thumbs.SNAP_W/Thumbs.SNAP_H)
        local a,rt
        local ran,why=pcall(function()
            a=U.valid(world:SpawnActor(find(CAPTURE),shot.at,rot)) or error('no SceneCapture2D could be spawned',0)
            local c=a.CaptureComponent2D
            rt=target(world,Thumbs.SNAP_W,Thumbs.SNAP_H)
            c.TextureTarget=rt
            c.bCaptureEveryFrame=false
            c.bCaptureOnMovement=false
            c.CaptureSource=FINAL_LDR
            c.FOVAngle=fov
            c:CaptureScene()
            local dir=Thumbs.folder(o.folder,fit)
            local file=dir..'\\'..name
            find(RENDER):ExportRenderTarget(world,rt,dir,name)
            if not fs.exists(file) then -- The export made no folder: made, the picture exported again.
                fs.mkdir(dir)
                find(RENDER):ExportRenderTarget(world,rt,dir,name)
            end
            if not fs.exists(file) then error(file..' not written',0) end
        end)
        if rt then pcall(function() find(RENDER):ReleaseRenderTarget2D(rt) end) end
        if a then pcall(function() a:K2_DestroyActor() end) end
        if not ran then return false,'closet thumbs: '..tostring(why) end
        log('closet thumbs: '..fit..' '..name..' picture taken')
        return true
    end
    return self
end

return Thumbs
