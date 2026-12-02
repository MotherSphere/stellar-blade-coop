-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Comrades of SB's Equipment page (Lily, Adam, the Drone): pure data, no engine call. Each one's list kind on SB's
-- Equipment page, the CNS CharacterID of its packs, its studio body component and its own files (its closet choice,
-- its own palette and, for Adam and the Drone, the costumes closet/comrade_world.lua learnt off the studio). EVE is
-- not a comrade: her lists are 'suit', 'face', 'earring' and the salon.
-- Facts (Ghidra, SB-Win64-Shipping.exe build 26123051, 1 Dec 2026):
--   FUN_141dcffd0 binds each LookButton with FUN_141dd08a0(page, mount, SlotType, name, tag): LookButton4 mount 10
--     SlotType 8 tag DAT_146f4bd60 = FName 'GameMenuEquipDrone' (written by FUN_140725ef0, string 0x145c2c160);
--     LookButton5 mount 11 SlotType 9 (Lily, list.lua); LookButton6 mount 12 SlotType 10 tag DAT_146f4bd70 = FName
--     'GameMenuEquipAdam' (written at 0x1407260eb, string 0x145c2c258). The mount numbers follow the enum
--     ESBUILogicGameMenuEquipMount's names (0x145f21a28..: ... NanoSuit, Acc, EarRing, Drone, Lily, Adam, Hair).
--   Studio components BP_Studio_GameMenu_2.Lily_Mesh_Body [V P3 log:118-119; game log 30 Nov 2026 18:36:12],
--     Adam_Mesh_Body and Drone_Mesh_Body (SBSkeletalMeshComponent) [game log 1 Dec 2026 03:00:14, studio material
--     dump, mesh None off their lists]. That SB puts Adam's and the Drone's costume on these two is inferred from
--     Lily's: the studio logs each component's mesh when it changes (closet/equip/studio.lua look dump).
--     Drone_02_murge (SkeletalMeshComponent) is logged with them.
--   CNS CharacterID values in installed packs: 'Adam'/'ADAM' and 'Drone'/'DRONE' (DekCNS-DefaultOutfitsAdam and
--     -Drone.dekcns.json); closet/cns_import.lua upper-cases them.
local Comrades = {}

Comrades.KINDS = {'lily', 'adam', 'drone'}
Comrades.lily = {id = 'LILY', slot = 9, button = 5, body = 'Lily_Mesh_Body', name = 'Lily',
    file = 'coop-closet-lily.txt', colour = 'coop-closet-lily-colour.txt'}
Comrades.adam = {id = 'ADAM', slot = 10, button = 6, body = 'Adam_Mesh_Body', name = 'Adam',
    file = 'coop-closet-adam.txt', colour = 'coop-closet-adam-colour.txt', world = 'coop-closet-adam-world.txt'}
Comrades.drone = {id = 'DRONE', slot = 8, button = 4, body = 'Drone_Mesh_Body', name = 'Drone',
    file = 'coop-closet-drone.txt', colour = 'coop-closet-drone-colour.txt', world = 'coop-closet-drone-world.txt'}
Comrades.SEEN = {'Drone_02_murge'} -- More studio components logged with the comrades' bodies.

-- Whether kind is a comrade's list kind.
function Comrades.is(kind)
    local c = kind ~= nil and Comrades[kind]
    return type(c) == 'table' and c.id ~= nil
end

return Comrades
