-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters EVE can play as (coop character <id>), in the order coop character list names them. Each row: id
-- (the command word), name, body (the mesh put on EVE's CharacterMesh0), face (the mesh put on her Mesh_Face),
-- physics (a PhysicsAsset set on the body, or nil to keep the body's own), resize (whether the character keeps her
-- own size), hide_hair (whether EVE's hair components SBHair, SBPonytail and SBPonytailShort are hidden) and hair (nil,
-- or the character's own hair worn on SBHair, shown under hide_hair: mesh, anim the AnimBP class set on SBHair,
-- physics a PhysicsAsset or nil for none, rotation SBHair's RelativeRotation, location its RelativeLocation). Every
-- path under /Game/Art/Character/SBO/ is in SBO's pak zSBO_Characters_P, read in its retoc listing. Every other path is
-- a game path of build 26123051, read in its pak index (SB/Content/X is /Game/X).
local Roster={}
local ROWS={
    {id='tachy',name='Tachy',
        -- Tachy's NPC body, made on EVE's skeleton by SB (hair included).
        body='/Game/Art/Character/NPC/CH_NPC_TachyNPC/CH_NPC_TachyNPC_Body.CH_NPC_TachyNPC_Body',
        -- Tachy's NPC face with JALI morphs.
        face='/Game/Art/Character/NPC/CH_NPC_TachyNPC/CH_NPC_TachyNPC_Face_Jali2.CH_NPC_TachyNPC_Face_Jali2',
        resize=false,hide_hair=true},
    {id='raven',name='Raven',
        -- Raven's suit body and hair, a cut player mesh on EVE's skeleton.
        body='/Game/Art/Character/PC/CH_P_EVE_11/CH_P_EVE_11_1.CH_P_EVE_11_1',
        -- The Raven boss's face (CH_M_NA_53 is Raven's monster folder).
        face='/Game/Art/Character/Monster/CH_M_NA_53/CH_M_NA_53_Facial.CH_M_NA_53_Facial',
        -- The Raven boss's PhysicsAsset.
        physics='/Game/Art/Character/Monster/CH_M_NA_53/CH_M_NA_53_Physics.CH_M_NA_53_Physics',
        resize=false,hide_hair=true},
    {id='kaya',name='Kaya',
        -- Kaya's NPC body (CH_NPC_Kaya_Body) rebuilt on EVE's skeleton with her bone lengths along EVE's rest
        -- directions, her hair slot cut out (it is the hair below). SBO's pak zSBO_Characters_P (tools/characters/), not the game's paks.
        body='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Body.SBO_Kaya_Body',
        -- Kaya's NPC face (CH_NPC_Kaya_Facial) rebuilt on EVE's skeleton, her JALI morphs kept. Same pak.
        face='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Face.SBO_Kaya_Face',
        hair={
            -- Her own hair (CH_NPC_Kaya_Body's MI_CH_NPC_Kaya_Hair slot) rebound on the skeleton of SB's NieR hair
            -- EVE_HR_Nier_03 (DLC_1, EVE_HR_Nier_03_Skeleton, referenced and not shipped). Same pak.
            mesh='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Hair.SBO_Kaya_Hair',
            -- EVE_HR_Nier_03's AnimBP, on its skeleton (its pak data): 20 KawaiiPhysics nodes, six chains of 10
            -- bones (60 to 64 cm), move her hair. SB's own class, no AnimBP shipped. No row of
            -- SB/Content/Local/Data/EquipmentTable.uasset wears EVE_HR_Nier_03 (its only NieR hair row,
            -- Hair_Nier_001_Part1, wears EVE_HR_Nier_01). How the game wears Nier_03 was not read.
            anim='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C',
            -- No physics asset: EVE_HR_Nier_03's mesh has none and its AnimBP has no RigidBody node (both in its
            -- pak data). SetPhysicsAsset(nil) leaves SBHair with none. CH_P_EVE_Nier_03_HairPhysicsAsset exists
            -- under the Nier_03 suit; what uses it was not read.
            physics=nil,
            -- The RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of that table (socket
            -- Bip001-Head), not the Blueprint default rotation (90, 180, 90): her hair was built in that frame
            -- (tools/characters/maps/kaya_hair.json). The location also clears an EveHair_*_Base row's offset.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true}}
local BY_ID={}
Roster.list={}
for i,row in ipairs(ROWS) do
    Roster.list[i]=row.id
    BY_ID[row.id]=row
end
-- The row of id, or nil.
function Roster.get(id) return BY_ID[id] end
return Roster
