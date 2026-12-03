-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The aurora on the nights the calendar gives one (tests/lua/world/weather/aurora_test.lua). world/weather/weather.lua
-- calls pass(s) each 250 ms pass with s={aurora (the wx= line's au, or the solo test), engine (the map's
-- core/regions.lua flag), stopped, world (EVE's address)} and off() at coop off. SB's aurora mesh is added as one
-- StaticMeshComponent of ours, tagged SBO_Aurora, on day/night's sky host (its sky_host(): the first dome's actor,
-- Xion's night dome's or a SkyCreator), made at the first aurora night of that host. A Lua reload finds it by its tag.
-- A new host destroys the old host's one. It fades in over 60 s once the aurora runs, out over 60 s once it stops.
-- It shows while that ramp, the state draws and the star fade (day/night's stars()) are above 0: its own material
-- instance gets Intensity and Opacity at their values in SB's material times the ramp and the fade. Which of the two
-- the shader reads is not proven from the pak; both are written. Never on an engine map (the halls, Matrix XIII). Its
-- transform is absolute (a dome's scale of 350 to 25000 would stretch it): OFFSET from EVE, moved after her each time
-- she is MOVE from where it was placed, shrunk with its distance on a dome whose sphere is too small. off() removes it.
-- shortcut: one mesh (001_A_SM) where SB's Spire 4 places three of each; add 001_B_SM if the test finds it thin.
-- o: log, asset(path) (the keep's object or nil), host() (day/night's sky_host: a valid actor and its dome's root
-- component, or nil), fade() (day/night's stars or 0), address(actor), room(dome) (the dome's sphere {X,Y,R} or nil),
-- where() (EVE's location or nil), find(host) (its component tagged TAG or nil), make(host, mesh) (a new tagged
-- component with that mesh, absolute transform, no collision, no shadow; raises when it cannot),
-- place(c, at, rotation, scale), set(c, material, values) (a dynamic instance of material on slot 0, made once, gets
-- each scalar), show(c, on), valid(c), destroy(c).
local Aurora={TAG='SBO_Aurora'}
-- SB's aurora curtain (pak 2026-12-03: 610 m x 4917 m x 300 m, pivot at its base, no collision, no shadow) and its
-- default material, which the mesh imports; the keep holds both.
Aurora.MESH='/Game/Art/BG/Actor/Nature/Aurora/001_A_SM.001_A_SM'
Aurora.MI='/Game/Art/BG/Actor/Nature/Aurora/001_A_MI2.001_A_MI2'
Aurora.PATHS={Aurora.MESH,Aurora.MI}
Aurora.INTENSITY=100 -- 001_A_MI2's own Intensity (its Opacity is 1).
-- SB's placement of 001_A_SM2_8 in C05_ENV_Ending_Night (pak 2026-12-03), from that level's origin: 5.5 km out on +X,
-- its base 1.2 km up, pitch 6, scale (1, 4.53, 8.97): a curtain 22 km long and 2.7 km tall. Here the same numbers are
-- an offset from EVE along the map's X axis, yaw 0: it stands on the map's +X side whichever way she looks.
Aurora.OFFSET={X=551000,Y=0,Z=119000}
Aurora.ROT={Pitch=6,Yaw=0,Roll=0}
Aurora.SCALE={X=1,Y=4.5295,Z=8.9659}
Aurora.MOVE=2000 -- 20 m: 0.2 degree at 5.5 km.
-- The curtain's far ends from EVE across the ground: hypot(5.51 km, 11.14 km) (half of 4917 m x 4.5295).
Aurora.REACH=1243000
Aurora.MARGIN=50000 -- 500 m inside a dome's sphere.
Aurora.SMALLEST=0.3 -- Never shrunk below 0.3 of SB's size.
-- 60 s from none to full, in 250 ms passes: the calendar's flag turns on and off at once at 22:00 and 02:00.
Aurora.RAMP=0.25/60

-- The share of SB's size that keeps the curtain inside a dome's sphere room={X,Y,R} for EVE at eve (1 with no room):
-- the Wasteland's opaque star sphere is 14.3 km in radius; the other domes are 41 to 1024 km.
function Aurora.fit(room,eve)
    if not room then return 1 end
    local d=math.sqrt((eve.X-room.X)^2+(eve.Y-room.Y)^2)
    return math.max(Aurora.SMALLEST,math.min(1,(room.R-d-Aurora.MARGIN)/Aurora.REACH))
end

function Aurora.new(o)
    local self={}
    local host_at,world=nil,nil
    -- On this host: {c, on, fade, at, k} or false when it could not be made.
    -- shortcut: a failed make is not tried again until the host's address or EVE's changes; a dome streamed out and
    -- back at the same address keeps none. Retry on a timer if the game test shows it.
    local c=nil
    local room=nil -- The host dome's sphere {X,Y,R}, or nil (a SkyCreator, or unread).
    local r=0 -- The ramp, 0 to 1.

    local function show(on)
        if c and c.on~=on and o.valid(c.c) then
            o.show(c.c,on)
            c.on=on
        end
    end

    function self.pass(s)
        local h,dome=o.host()
        local at=h and o.address(h)
        if at~=host_at or s.world~=world or (c and not o.valid(c.c)) then
            if c and o.valid(c.c) then o.destroy(c.c) end -- An old host's one never piles up.
            host_at,world=at,s.world
            local found=h and o.find(h)
            c=found and {c=found} or nil
            room=dome and o.room(dome) or nil
        end
        r=s.aurora and math.min(1,r+Aurora.RAMP) or math.max(0,r-Aurora.RAMP)
        local fade=(h and o.fade() or 0)*r
        if not h or s.engine or s.stopped or fade<=0 then return show(false) end
        local eve=o.where()
        if not eve then return show(false) end
        if c==nil then
            local mesh=o.asset(Aurora.MESH)
            if not mesh then return end
            local ok,made=pcall(o.make,h,mesh)
            c=ok and made and {c=made} or false
            o.log(c and 'weather: aurora made' or 'weather: no aurora on this host: '..tostring(made))
        end
        if not c then return end
        if not c.at or math.abs(eve.X-c.at.X)>=Aurora.MOVE or math.abs(eve.Y-c.at.Y)>=Aurora.MOVE then
            c.at={X=eve.X,Y=eve.Y}
            local k=Aurora.fit(room,eve)
            local O,S=Aurora.OFFSET,Aurora.SCALE
            o.place(c.c,{X=eve.X+O.X*k,Y=eve.Y+O.Y*k,Z=eve.Z+O.Z*k},Aurora.ROT,{X=S.X*k,Y=S.Y*k,Z=S.Z*k})
        end
        if fade~=c.fade then
            c.fade=fade
            o.set(c.c,o.asset(Aurora.MI),{Intensity=Aurora.INTENSITY*fade,Opacity=fade})
        end
        show(true)
    end

    function self.off()
        if c and o.valid(c.c) then
            o.destroy(c.c)
            o.log('weather: aurora removed')
        end
        c,host_at,world,room,r=nil,nil,nil,nil,0
    end
    return self
end
return Aurora
