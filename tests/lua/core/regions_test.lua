-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- core/regions.lua: the weather regions of the maps, their index, the closed halls and the fixed maps without one.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Regions=require('core.regions')

assert(#Regions.NAMES==9 and Regions.NAMES[0]=='wasteland' and Regions.NAMES[9]=='halls')
for map,row in pairs(Regions.MAPS) do
    assert(map==map:lower(),map)
    assert(Regions.NAMES[row.index]==row.name,map)
    assert(type(row.precip)=='boolean' and type(row.engine)=='boolean' and type(row.dry)=='boolean',map)
end
assert(Regions.of(nil)==nil)
local x=Regions.of('/game/sbo_world/xion_p')
assert(x.name=='xion' and x.index==4 and x.precip and not x.engine and not x.dry)
assert(Regions.of('/game/art/bg/worldmap/level_p/e04').index==4,'Vanilla Xion and SBO Xion share a region')
assert(Regions.of('/game/sbo_lobby/lobby_station').precip==false and Regions.of('/game/sbo_lobby/lobby_foyer').precip==false)
assert(Regions.of('/game/sbo_lobby/lobby_hotel').precip==true and Regions.of('/game/sbo_lobby/lobby_terrace').name=='halls')
assert(Regions.of('/game/art/bg/worldmap/level_p/b07').dry==true and Regions.of('/game/art/bg/worldmap/level_p/b07').name=='spire4')
assert(Regions.of('/game/art/bg/worldmap_dlc_01/level_p/mxiii_p').name=='matrix13')
assert(Regions.of('/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_02_p').name=='nikke')
for _,fixed in ipairs({'/game/dlc_2/art/bg/worldmap_nk/nk_p','/game/art/bg/worldmap/level_p/g03',
    '/game/art/bg/worldmap/level_p/c05','/game/art/bg/worldmap/dungeon_p/alteslab_p',
    '/game/art/bg/worldmap/dungeon_p/abysslab_p','/game/art/bg/worldmap/dungeon_p/ending_p',
    '/game/art/bg/worldmap/dungeon_p/epilogue_p','/game/lobby/lobby','/game/somewhere/else'}) do
    assert(Regions.of(fixed)==nil,fixed)
end
print('core regions_test ok')
