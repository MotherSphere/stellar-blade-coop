-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The aurora on the nights the calendar gives one (tests/lua/world/weather/aurora_test.lua). world/weather/weather.lua
-- calls pass(s) each 250 ms pass with s={aurora (the wx= line's au, or the solo test), engine (the map's
-- core/regions.lua flag), stopped, world (EVE's address)} and off() at coop off. SB's aurora mesh is added as one
-- StaticMeshComponent of ours, tagged SBO_Aurora, on day/night's sky host (its sky_host(): the first dome's actor, Xion's
-- night dome's or a SkyCreator), made at the first aurora night of that host. A Lua reload finds it by its tag. It
-- shows while the aurora runs, the state draws and the star fade (day/night's stars()) is above 0: its own material
-- instance gets Intensity and Opacity at their values in SB's material times the fade. Which of the two the shader
-- reads is not proven from the pak; both are written. Never on an engine map (the halls, Matrix XIII). Its transform is
-- absolute (a dome's scale of 350 to 25000 would stretch it): OFFSET from EVE, moved after her each time she is MOVE
-- from where it was placed. off() removes it.
-- shortcut: one mesh (001_A_SM) where SB's Spire 4 places three of each; add 001_B_SM if the test finds it thin.
-- o: log, asset(path) (the keep's object or nil), host() (day/night's sky_host or nil), fade() (day/night's stars or
-- 0), address(actor), where() (EVE's location or nil), find(host) (its component tagged TAG or nil), make(host, mesh)
-- (a new tagged component with that mesh, absolute transform, no collision, no shadow; raises when it cannot),
-- place(c, at, rotation, scale), set(c, material, values) (a dynamic instance of material on slot 0, made once, gets
-- each scalar), show(c, on), valid(c), destroy(c).
local Aurora={TAG='SBO_Aurora'}
-- SB's aurora curtain (pak 2026-12-03: 610 m x 4917 m x 300 m, pivot at its base, no collision, no shadow) and its
-- default material, which the mesh imports; the keep holds both.
Aurora.MESH='/Game/Art/BG/Actor/Nature/Aurora/001_A_SM.001_A_SM'
Aurora.MI='/Game/Art/BG/Actor/Nature/Aurora/001_A_MI2.001_A_MI2'
Aurora.PATHS={Aurora.MESH,Aurora.MI}
Aurora.INTENSITY=100 -- 001_A_MI2's own Intensity (its Opacity is 1).
-- SB's placement in C05_ENV_Ending_Night (001_A_SM2_8, pak 2026-12-03): 5.5 km out, its base 1.2 km up, pitch 6,
-- scale (1, 4.53, 8.97): a curtain 22 km long and 2.7 km tall. Here they are taken from EVE. Yaw 0 runs it across the line from EVE (the mesh is long on its Y axis). The
-- Wasteland's star sphere is 14.3 km in radius: this stays inside it around its centre.
Aurora.OFFSET={X=551000,Y=0,Z=119000}
Aurora.ROT={Pitch=6,Yaw=0,Roll=0}
Aurora.SCALE={X=1,Y=4.5295,Z=8.9659}
Aurora.MOVE=2000 -- 20 m: 0.2 degree at 5.5 km.

function Aurora.new(o)
    local self={}
    local host_at,world=nil,nil
    local c=nil -- On this host: {c, on, fade, at} or false when it could not be made.

    local function show(on)
        if c and c.on~=on and o.valid(c.c) then
            o.show(c.c,on)
            c.on=on
        end
    end

    function self.pass(s)
        local h=o.host()
        local at=h and o.address(h)
        if at~=host_at or s.world~=world or (c and not o.valid(c.c)) then
            show(false)
            host_at,world=at,s.world
            local found=h and o.find(h)
            c=found and {c=found} or nil
        end
        local fade=h and o.fade() or 0
        local eve=o.where()
        if not (s.aurora and not s.engine and not s.stopped and fade>0 and eve) then return show(false) end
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
            o.place(c.c,{X=eve.X+Aurora.OFFSET.X,Y=eve.Y+Aurora.OFFSET.Y,Z=eve.Z+Aurora.OFFSET.Z},Aurora.ROT,
                Aurora.SCALE)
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
        c,host_at,world=nil,nil,nil
    end
    return self
end
return Aurora
