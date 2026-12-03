-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters EVE can play as (coop character <id>), in the order coop character list names them. Each row: id
-- (the command word), name, body (the mesh put on EVE's CharacterMesh0), face (the mesh put on her Mesh_Face),
-- physics (a PhysicsAsset set on the body, or nil to keep the body's own), resize (whether the character keeps her
-- own size) and hide_hair (whether EVE's hair components SBHair, SBPonytail and SBPonytailShort are hidden). Every
-- path is a game path of build 26123051, read in its pak index (SB/Content/X is /Game/X).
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
        resize=false,hide_hair=true}}
local BY_ID={}
Roster.list={}
for i,row in ipairs(ROWS) do
    Roster.list[i]=row.id
    BY_ID[row.id]=row
end
-- The row of id, or nil.
function Roster.get(id) return BY_ID[id] end
return Roster
