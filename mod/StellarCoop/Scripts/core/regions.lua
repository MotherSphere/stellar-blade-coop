-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather regions of the maps, for every module to read (the precedent: core/worlds.lua). A region's index is its
-- row in native/src/game/worldclock.h's kRegionTable, the number the sky and weather requests carry;
-- tests/tools/regions_test.py checks both lists name the same regions in the same order. A map with no row (the Nest,
-- the labs, the ending, the beach, the FFA arena, the title world) has no region: it never gets weather.
local Regions={}

-- Index to name, from 0.
Regions.NAMES={[0]='wasteland','desert','eidos7','eidos9','xion','matrix11','spire4','nikke','matrix13','halls'}
local INDEX={}
for i=0,#Regions.NAMES do INDEX[Regions.NAMES[i]]=i end

-- Keys: the world's package path lowercased, as U.map_of gives it. precip: rain and snow fall there (false in the
-- closed halls). engine: SBO's own map with no SB env settings (world/daynight/rule.lua's sky='engine' rows). dry: a
-- storm there brings no rain.
Regions.MAPS={}
local function region(name,maps,flags)
    for _,map in ipairs(maps) do
        local f=flags[map] or flags
        Regions.MAPS[map]={name=name,index=INDEX[name],precip=f.precip~=false,engine=f.engine==true,
            dry=f.dry==true}
    end
end
local LOBBY='/game/sbo_lobby/'
region('wasteland',{'/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p'},{})
region('desert',{'/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'},{})
region('eidos7',{'/game/art/bg/worldmap/level_p/f02'},{})
region('eidos9',{'/game/art/bg/worldmap/level_p/f01'},{})
region('xion',{'/game/art/bg/worldmap/level_p/e04','/game/sbo_world/xion_p'},{})
region('matrix11',{'/game/art/bg/worldmap/dungeon_p/matrix_xi'},{})
region('spire4',{'/game/art/bg/worldmap/level_p/b07'},{dry=true})
region('nikke',{'/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_p',
    '/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_02_p'},{})
region('matrix13',{'/game/art/bg/worldmap_dlc_01/level_p/mxiii_p'},{engine=true})
region('halls',{LOBBY..'lobby_hotel',LOBBY..'lobby_station',LOBBY..'lobby_cloister',LOBBY..'lobby_foyer',
    LOBBY..'lobby_terrace'},{[LOBBY..'lobby_hotel']={engine=true},
    [LOBBY..'lobby_station']={engine=true,precip=false},[LOBBY..'lobby_cloister']={engine=true},
    [LOBBY..'lobby_foyer']={engine=true,precip=false},[LOBBY..'lobby_terrace']={engine=true}})

-- The region of a map: {name=, index=, precip=, engine=, dry=}, or nil.
function Regions.of(map) return map and Regions.MAPS[map] or nil end

return Regions
