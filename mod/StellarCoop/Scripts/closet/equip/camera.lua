-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's studio camera and lights, driven by closet/equip/page.lua while SB's Nano Suit or Earring list
-- shows (SB's studio moves its zoom and yaw only there). It spawns nothing: it writes SB's studio actor.
--   Zoom: TargetSplineProgress (0..1), yaw: TargetCameraRotationYaw (degrees); the studio damps both.
--   Pan and height: the RelativeLocation of every SceneComponent tagged Spline_Root (the PAN carrier), each from the
--   location read at the first use on this studio: Y + pan, Z + height. After such a write TargetSplineProgress is
--   nudged by NUDGE_BY for one tick, then put back (NUDGE: the camera re-poses only after a spline progress change).
--   Lights: the studio's four RectLights; a preset is a multiplier of each one's Intensity and LightColor read at the
--   first use, times the factor. game: SB's own; studio: 1.5x, white; warm and cool: their colour; rim: the two rim
--   lights 3x, the others 0.5x. Starting values to tune in game, not game facts.
-- Zoom and yaw steps go from the studio's live values (SB's own Rotate and Zoom on the right stick move them too); a
-- reset writes 0 and 0. The nudge goes from the live progress and puts that value back.
-- Inputs: the words of closet/equip/page.lua (the keys: J/L turn YAW, U/O zoom ZOOM, I/K raise MOVE; Backspace reset;
-- V and the D-pad the presets, Shift+O/U and the triggers the factor; C the mode). Shift + I/K held raise, Shift + J/L
-- held pan (SLIDE cm/s); a word made while Shift is held moves nothing (UE4SS may call the plain bind for the same
-- press). A right drag turns (MOUSE degrees a layout unit), a middle drag pans (MPAN cm). In the camera mode only:
-- the left stick pans and raises (SLIDE cm/s at full, DEAD ignored, as the old closet camera's stick), LT and RT
-- step the factor on their press, each mouse wheel notch zooms ZOOM (up in). L3's press toggles the mode; R3 is read
-- by closet/equip/page.lua only (its camera reset).
-- The preset and factor are written to FILE (preset \t factor) at each change and read before the first tick or word.
-- forget() (Reset Stellar Closet): pose 0, SB's lights back, Game at x1, the file cleared. stop() (the page forgets or
-- coop off): SB's lights and carrier back on a studio that still lives, pose 0, mode off; the preset stays and goes on
-- again at the next tick. A studio that changed (by full name) is read again. The first engine error logs once.
-- o: {studio=fn -> actor|nil, store (save, load, clear; nil: no file), pad_bits=fn -> bits (2 L3), pad_levels=fn ->
-- right stick x, y, LT, RT, left stick x, y (main/boot.lua's; the right stick is SB's, never read here), held_keys=fn -> bits (1 right mouse, 2 middle, 4 Shift, 8 I, 16 J, 32 K, 64 L), mouse_wheel=fn ->
-- notches since the last call, pointer=fn -> x, y, log}
-- shot(): the studio's CineCamera for closet/thumbs.lua's snap: {at=its world location, look=LOOK cm along its front,
-- tanv=the tangent of its vertical half-angle}, or nil (no studio, no camera, an engine error: logged once).
-- FieldOfView is the horizontal angle (2*atan(SensorWidth/2/focal)), so tanv=tan(FieldOfView/2)*SensorHeight/
-- SensorWidth from its Filmback; a Filmback that does not read gives SENSOR (13.5/24).
-- Cam.new(o) -> {tick(dt), word(w) -> bool, mode() -> bool, toggle(), reset(), shot() -> {at, look, tanv}|nil,
-- light() -> preset, factor, forget(), stop()}
-- Facts:
--   ASBStudioActor.TargetSplineProgress float +0x810 (clamped 0..1), TargetCameraRotationYaw float +0x820, written by
--     reflected name [V pass2; P3 log step 4: damped, moves in SB's list only].
--   FUN_1424c3d30 collects the SceneComponents tagged L"Spline_Root" (string 0x145d00998); FUN_1424c41c0 turns them by
--     the yaw and keeps their RelativeLocation [V pass2]. Z+20 on them holds and moves the camera after a 0.002
--     TargetSplineProgress nudge [V probe log P5 PAN, NUDGE].
--   RectLightComponents CH_Hair_RectLight, Hair_RectLight_Right, Hair_Rim_RectLight_Left, Hair_Rim_RectLight_Right on
--     the studio, Intensity 15/10/5/5, LightColor bytes, Mobility 2 [V P3 log:106-109].
--   ULightComponent.SetIntensity (params 0x146e52ca0) and SetLightColor(FLinearColor, bSRGB) (params 0x146e52cf0)
--     [R closet/ui/lights.lua, read in Ghidra 26 Nov 2026]; bSRGB false keeps the bytes given (FLinearColor
--     ToFColor(false) [UE source]). USceneComponent.K2_SetRelativeLocation(NewLocation, bSweep, SweepHitResult,
--     bTeleport) [R closet/ui/lights.lua params 0x146e68370].
--   The studio camera: the CineCameraComponent named CineCamera under Root, FieldOfView 29.8629 [V P3 log:90-91];
--     class registered by FUN_143d90260 in /Script/CinematicCamera [V pass2]. UCameraComponent.FieldOfView (name
--     0x145b2b848, next to SetFieldOfView and GetFieldOfView) and USceneComponent.GetForwardVector (native entry
--     0x14664b980, name 0x14657c500) read in Ghidra on 29 Nov 2026; K2_GetComponentLocation (native entry
--     0x14664bb30) [R closet/thumbs.lua]. A SceneCapture2D there wrote a 512x640 PNG while paused [V P4 log P9].
--   UCineCameraComponent.Filmback (FCameraFilmbackSettings, name 0x14620f5a0, property record 0x14620ffb0, offset
--     0x8ec; the older FilmbackSettings, name 0x145b50b40, is at 0x8e0) read in Ghidra on 29 Nov 2026; its
--     SensorWidth 24 and SensorHeight 13.5 read by these names in Lua [V P3 log:91]. FUN_1424c5fe0 writes
--     SensorHeight (+0x8f0) 13.5 and SensorWidth (+0x8ec) 13.5*min(aspect, UIStudioAspectRatioMaxium, default
--     1.7778) (Ghidra, 29 Nov 2026).
local U=require('core.unreal')
local Cam={}
Cam.LIGHTS={'game','studio','warm','cool','rim'}
Cam.STEP,Cam.LOW,Cam.HIGH=0.25,0.25,2 -- The light factor.
Cam.FILE='coop-closet-studio.txt'
Cam.YAW,Cam.ZOOM,Cam.MOVE=10,0.1,10 -- A J or L press in degrees, a U or O press or wheel notch, an I or K press in cm.
Cam.SLIDE=100 -- cm/s: Shift + I/J/K/L held and the stick at full.
Cam.PAN=100 -- cm either way, pan and height. shortcut: a guess, tune it at the game check.
Cam.DEAD=0.2 -- of each stick axis and trigger; the rest rescaled to 0..1.
Cam.MOUSE,Cam.MPAN=0.25,0.25 -- degrees a right drag turns, cm a middle drag pans, per layout unit.
Cam.NUDGE,Cam.NUDGE_BY=true,0.002 -- [P5 NUDGE yes]
Cam.TAG='Spline_Root' -- [V pass2 string 0x145d00998]
Cam.SCENE='/Script/Engine.SceneComponent'
Cam.RECT='/Script/Engine.RectLightComponent' -- [V P3 log:106-109]
Cam.CINE='/Script/CinematicCamera.CineCameraComponent' -- The studio camera's class [V pass2 FUN_143d90260].
Cam.LOOK=100 -- cm along the camera's front: the look point closet/thumbs.lua's aim turns the capture to.
Cam.SENSOR=13.5/24 -- SensorHeight over SensorWidth when the Filmback does not read [V P3 log:91].
Cam.NAMES={CH_Hair_RectLight=true,Hair_RectLight_Right=true,Hair_Rim_RectLight_Left=true,
    Hair_Rim_RectLight_Right=true} -- [V P3 log:106-109]
local RIM={Hair_Rim_RectLight_Left=true,Hair_Rim_RectLight_Right=true}
local WHITE={255,255,255}
-- Each preset's light: its intensity and colour bytes from SB's own (base {i, col}).
local PRESETS={
    game=function(_,b) return b.i,b.col end,
    studio=function(_,b) return b.i*1.5,WHITE end,
    warm=function(_,b) return b.i,{255,214,170} end,
    cool=function(_,b) return b.i,{190,215,255} end,
    rim=function(name,b) return b.i*(RIM[name] and 3 or 0.5),b.col end}

local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
-- The dead zone off a stick axis or trigger, the rest rescaled (closet/ui/camera.lua's rule).
local function dead(v)
    v=tonumber(v) or 0
    if math.abs(v)<=Cam.DEAD then return 0 end
    return (v>0 and 1 or -1)*(math.abs(v)-Cam.DEAD)/(1-Cam.DEAD)
end
local function snap(f)
    f=tonumber(f)
    if not f or f~=f then return 1 end
    return clamp(math.floor(f/Cam.STEP+0.5)*Cam.STEP,Cam.LOW,Cam.HIGH)
end

function Cam.new(o)
    local log=o.log or function() end
    local self={}
    local pan,height=0,0
    local dyaw,dzoom,zero=0,0,false -- Steps due on the live yaw and progress; zero: both to 0 (reset).
    local saved=nil -- The live progress before the nudge, while it is on.
    local preset,factor='game',1
    local on=false -- The camera mode.
    local loaded=false -- The file read.
    -- at: {a=actor, full, roots={{c, base}}, lights={{c, name, i, col}}} for the studio last read.
    local at=nil
    local carrier,lit,nudged=false,false,false -- Writes due; the nudge on.
    local l3,lt,rt=0,false,false -- The last L3 bit and trigger presses.
    local px,py=nil,nil -- The mouse at the last tick while a drag button was held.
    local said=false -- An engine error logged.

    local function full(x) return U.text(x:GetFullName()) end
    -- The studio read: its carrier and lights with SB's values, once a studio (by full name).
    local function studio()
        local a=U.valid(o.studio and o.studio())
        if not a then return nil end
        local name=full(a)
        if at and at.full==name and U.valid(at.a) then return at end
        at={a=a,full=name,roots={},lights={}}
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
        carrier=pan~=0 or height~=0
        lit=preset~='game' or factor~=1
        return at
    end
    local function set_light(l,i,col)
        l.c:SetIntensity(i)
        l.c:SetLightColor({R=col[1]/255,G=col[2]/255,B=col[3]/255,A=1},false)
    end
    -- The writes due on the studio; base: SB's own values back (carrier and lights).
    local function apply(base)
        local s=studio()
        if not s then return end
        local ran,why=pcall(function()
            local a=s.a
            local tsp=nudged and saved or a.TargetSplineProgress -- The live progress, the nudge left out.
            if zero then
                a.TargetCameraRotationYaw,tsp=0,0
                a.TargetSplineProgress=0
            elseif dyaw~=0 or dzoom~=0 then
                a.TargetCameraRotationYaw=a.TargetCameraRotationYaw+dyaw
                tsp=clamp(tsp+dzoom,0,1)
                a.TargetSplineProgress=tsp
            end
            if carrier then
                for _,r in ipairs(s.roots) do
                    local b=r.base
                    local dy,dz=base and 0 or pan,base and 0 or height
                    if U.valid(r.c) then r.c:K2_SetRelativeLocation({X=b.X,Y=b.Y+dy,Z=b.Z+dz},false,{},false) end
                end
                if Cam.NUDGE and not base then
                    saved=tsp
                    a.TargetSplineProgress=tsp+(tsp+Cam.NUDGE_BY>1 and -Cam.NUDGE_BY or Cam.NUDGE_BY)
                    nudged=true
                end
            elseif nudged then
                a.TargetSplineProgress=tsp
                nudged,saved=false,nil
            end
            if base and nudged then a.TargetSplineProgress=saved; nudged,saved=false,nil end
            if lit then
                for _,l in ipairs(s.lights) do
                    if U.valid(l.c) then
                        if base then set_light(l,l.i,l.col)
                        else local i,col=PRESETS[preset](l.name,l); set_light(l,i*factor,col) end
                    end
                end
            end
        end)
        carrier,lit,dyaw,dzoom,zero=false,false,0,0,false
        if not ran and not said then said=true; log('camera: '..tostring(why)) end
    end
    local function write()
        if not o.store then return end
        local saved,why=o.store.save(preset..'\t'..string.format('%g',factor))
        if saved==false then log('camera: '..Cam.FILE..' not written: '..tostring(why)) end
    end
    local function load()
        loaded=true
        local p,f=((o.store and o.store.load() or '')..'\t\t'):match('^([^\t]*)\t([^\t]*)')
        preset=PRESETS[p] and p or 'game'
        factor=snap(f)
        lit=true
    end
    local function next_light(d)
        for i,p in ipairs(Cam.LIGHTS) do
            if p==preset then preset=Cam.LIGHTS[(i-1+d)%#Cam.LIGHTS+1]; break end
        end
        lit=true
        write()
    end
    local function step(sign)
        factor=clamp(factor+sign*Cam.STEP,Cam.LOW,Cam.HIGH)
        lit=true
        write()
    end
    local function move(dp,dh)
        if dp==0 and dh==0 then return end
        pan,height=clamp(pan+dp,-Cam.PAN,Cam.PAN),clamp(height+dh,-Cam.PAN,Cam.PAN)
        carrier=true
    end
    local function turn(dy,dz) dyaw,dzoom=dyaw+dy,dzoom+dz end
    local function held(bits,b) return bits//b%2==1 end

    function self.tick(dt)
        dt=clamp(tonumber(dt) or 0,0,0.1)
        if not loaded then load() end
        local bits=o.pad_bits and o.pad_bits() or 0
        local now=bits//2%2 -- L3 [R main/boot.lua M.pad_bits: 2 L3]
        if now==1 and l3==0 then on=not on end
        l3=now
        local sx,sy,l,r=0,0,0,0
        if o.pad_levels then local _; _,_,l,r,sx,sy=o.pad_levels() end -- The left stick: 5th and 6th.
        sx,sy,l,r=dead(sx),dead(sy),dead(l),dead(r)
        if on then
            move(sx*Cam.SLIDE*dt,sy*Cam.SLIDE*dt)
            if r~=0 and not rt then step(1) end
            if l~=0 and not lt then step(-1) end
        end
        lt,rt=l~=0,r~=0
        local keys=o.held_keys and o.held_keys() or 0
        if held(keys,4) then
            local kx=(held(keys,64) and 1 or 0)-(held(keys,16) and 1 or 0) -- L right, J left.
            local ky=(held(keys,8) and 1 or 0)-(held(keys,32) and 1 or 0) -- I up, K down.
            move(kx*Cam.SLIDE*dt,ky*Cam.SLIDE*dt)
        end
        local rmb,mmb=held(keys,1),held(keys,2)
        local x,y
        if (rmb or mmb) and o.pointer then x,y=o.pointer() end
        if x and px then
            local dx,dy=x-px,y-py
            if rmb and dx~=0 then turn(dx*Cam.MOUSE,0)
            elseif mmb then move(-dx*Cam.MPAN,dy*Cam.MPAN) end
        end
        px,py=x,y
        local n=o.mouse_wheel and o.mouse_wheel() or 0
        if on and n~=0 then turn(0,n*Cam.ZOOM) end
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
        elseif w=='light_next' then next_light(1)
        elseif w=='light_prev' then next_light(-1)
        elseif w=='light_up' then step(1)
        elseif w=='light_down' then step(-1)
        else return false end
        apply()
        return true
    end
    function self.mode() return on end
    function self.toggle() on=not on; return on end
    function self.reset()
        dyaw,dzoom,zero=0,0,true
        if pan~=0 or height~=0 then pan,height,carrier=0,0,true end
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
            return {at={X=at.X,Y=at.Y,Z=at.Z},look={X=at.X+f.X*Cam.LOOK,Y=at.Y+f.Y*Cam.LOOK,Z=at.Z+f.Z*Cam.LOOK},
                tanv=math.tan(math.rad(c.FieldOfView/2))*ratio}
        end)
        if ran then return got end
        if not said then said=true; log('camera: '..tostring(got)) end
        return nil
    end
    function self.light() if not loaded then load() end return preset,factor end
    function self.forget()
        preset,factor,lit='game',1,true
        self.reset()
        if o.store and o.store.clear then o.store.clear() else write() end
    end
    function self.stop()
        on=false
        dyaw,dzoom,zero=0,0,false
        -- SB's carrier and lights back; the progress from before a nudge back (no new nudge).
        if at then carrier,lit=true,true; apply(true) end
        pan,height=0,0
        carrier,nudged,saved=false,false,nil
        at=nil -- Read again next time: SB's values are back.
        px,py=nil,nil
    end
    return self
end

return Cam
