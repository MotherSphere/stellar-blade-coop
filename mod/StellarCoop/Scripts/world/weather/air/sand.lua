-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The sandstorm's dust and sound (tests/lua/world/weather/sand_test.lua). world/weather/weather.lua calls pass(s) each
-- 250 ms pass with s={sand (0 to 1), covered, stopped, world (EVE's address), region (the region's name or nil)},
-- off() at coop off and sb() before it decides the state.
-- It spawns SB's thick dust and Matrix XI's sand wind once, attached to the player camera manager's root as the rain
-- part does, with their spawn rates times the amount (written on a change of 0.02 or more), and plays the Great
-- Desert's sandstorm sound as a 2D sound, spawned again when its component is gone. Stopped, covered or at 0, both
-- systems and the sound go. In the Great Desert it looks SB's story sandstorm volume up once per world and reads its
-- bActiveVolume every 8 passes (2 s): sb() is true while it is on, so weather.lua stands our sandstorm down.
-- o: log, asset(path) (the kept object or nil), root() (the camera manager's root or nil), address(object),
-- spawn(asset, root), valid(component), set(component, name, value), play(cue) (a 2D sound's component),
-- destroy(component), find(path) (the volume or nil), active(volume) (its bActiveVolume; may raise).
local Sand={MIN=0.02-1e-9,EVERY=8} -- MIN: a step of 0.02 counts, whatever the float rounding.
Sand.DUST='/Game/Art/FX/Enviroment/Common/NS_A_AirThickDust_01.NS_A_AirThickDust_01'
Sand.WIND='/Game/Art/FX/Enviroment/Matrix_XI/NS_SandWind_01.NS_SandWind_01'
Sand.SOUND='/Game/Sound/World/Ambient/E05/AMB_E05_Sandstorm_Cue.AMB_E05_Sandstorm_Cue'
Sand.PATHS={Sand.DUST,Sand.WIND,Sand.SOUND}
-- The full rates: each system's own user defaults (pak read, weather/notes/sand.md).
local RATES={{Sand.DUST,{{'SpawnRate',6}}},{Sand.WIND,{{'Particles_SpawnRate',40},{'Mesh_SpawnRate',2}}}}
-- SB's story sandstorm: MV_WLB20_SandtowerOn turns this volume's bActiveVolume off when the tower starts
-- (weather/notes/sand.md; bActiveVolume +0x320, weather/ghidra/env.md #48).
Sand.VOLUMES={'/Game/Art/BG/WorldMap/E05_GreatDesert_P/E05_SubLevel_ENV_VOL/E05_ENV_VOL.E05_ENV_VOL:'..
    'PersistentLevel.Base_FogArea'}

function Sand.new(o)
    local self={}
    local root,systems,wrote,sound=nil,{},nil,nil -- The root's address, the two components by path, the amount written.
    local world,vols,wait,sb=nil,nil,0,false -- The world; its volumes (false: none); passes to the next read; SB's on.
    local told={}

    local function kept(path)
        local a=o.asset(path)
        if not a and not told[path] then
            told[path]=true
            o.log('weather: '..path..' not kept: no sandstorm from it')
        end
        return a
    end
    local function drop()
        for _,c in pairs(systems) do if o.valid(c) then o.destroy(c) end end
        if sound and o.valid(sound) then o.destroy(sound) end
        systems,wrote,sound={},nil,nil
    end

    -- SB's story sandstorm volume of this world, read every EVERY passes. A miss or a read that raises is logged once.
    local function poll(region)
        if region~='desert' then return end
        if vols==nil then
            vols={}
            for _,p in ipairs(Sand.VOLUMES) do vols[#vols+1]=o.find(p) end
            if #vols==0 then
                vols=false
                o.log('weather: no SB sandstorm volume in this world: ours never stands down here')
            end
        end
        if not vols then return end
        wait=wait-1
        if wait>=0 then return end
        wait=Sand.EVERY-1
        local on=false
        for _,v in ipairs(vols) do
            local ok,r=pcall(o.active,v)
            if not ok then
                o.log('weather: the SB sandstorm volume is unreadable in this world: '..tostring(r))
                vols,sb=false,false
                return
            end
            on=on or r==true
        end
        sb=on
    end

    function self.pass(s)
        if s.world~=world then drop(); world,vols,wait,sb=s.world,nil,0,false end
        poll(s.region)
        local x=(s.stopped or s.covered) and 0 or s.sand or 0
        local r=x>0 and o.root() or nil
        local at=r and o.address(r)
        if x<=0 or not r then drop(); return end
        if at~=root then drop(); root=at end
        local fresh=false
        for _,e in ipairs(RATES) do
            local path=e[1]
            if not (systems[path] and o.valid(systems[path])) then
                local fx=kept(path)
                systems[path]=fx and o.spawn(fx,r) or nil
                fresh=fresh or systems[path]~=nil
            end
        end
        if fresh or wrote==nil or math.abs(x-wrote)>=Sand.MIN then
            for _,e in ipairs(RATES) do
                local c=systems[e[1]]
                if c then for _,v in ipairs(e[2]) do o.set(c,v[1],v[2]*x) end end
            end
            wrote=x
        end
        if not (sound and o.valid(sound)) then
            local cue=kept(Sand.SOUND)
            sound=cue and o.play(cue) or nil
        end
    end

    -- True while SB's story sandstorm volume is on in this world.
    function self.sb() return sb end

    function self.off()
        drop()
        root,world,vols,wait,sb=nil,nil,nil,0,false
    end
    return self
end
return Sand
