-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters EVE can play as (coop character <id>), in the order coop character list names them. Each row: id
-- (the command word), name, body (the mesh put on EVE's CharacterMesh0), face (the mesh put on her Mesh_Face, or nil to
-- leave EVE's), hide_face (whether Mesh_Face is hidden in game: a character whose head is part of her body),
-- physics (a PhysicsAsset set on the body, or nil to keep the body's own), resize (whether the character keeps her
-- own size), hide_hair (whether EVE's hair components SBHair, SBPonytail and SBPonytailShort are hidden) and hair (nil,
-- or the character's own hair worn on SBHair, shown under hide_hair: mesh, anim the AnimBP class set on SBHair,
-- physics a PhysicsAsset or nil for none, rotation SBHair's RelativeRotation, location its RelativeLocation) and
-- materials (nil, or {slot=<0-based slot of the body>, path=<material>} put on the body after it). Every
-- path under /Game/Art/Character/SBO/ is in SBO's pak zSBO_Characters_P, read in its retoc listing. Every other path is
-- a game path of build 26123051, read in its pak index (SB/Content/X is /Game/X).
-- look is the number realm players receive for the character: 1 to 18 today, never moved or reused (EVE is 0
-- and has no row). of='lily' marks Lily's seven rows, the group of the creator's outfit row.
local Roster={}
-- Lily's hair, worn by her seven rows: the MI_CH_HR_NPC_Lily slot of her bodies, cut once from CH_NPC_Lily_03.
local LILY_HAIR={
    -- Rebound on the skeleton of SB's short hair EVE_HR_05 (EVE_HR_05_Skeleton, referenced and not shipped): her ten
    -- strands on its ten chains (tools/characters/maps/lily_hair.json). SBO's pak zSBO_Characters_P.
    mesh='/Game/Art/Character/SBO/Lily/SBO_Lily_Hair.SBO_Lily_Hair',
    -- EVE_HR_05's AnimBP, on its skeleton (its pak data): 10 KawaiiPhysics nodes, no RigidBody node. SB's own class.
    anim='/Game/Art/Character/PC/00_HR/EVE_HR_05/EVE_HR_05_AnimBP.EVE_HR_05_AnimBP_C',
    -- No physics asset: the AnimBP has no RigidBody node.
    physics=nil,
    -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
    -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
    rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}}
local ROWS={
    {id='tachy',name='Tachy',look=1,
        -- Tachy's NPC body, made on EVE's skeleton by SB (hair included).
        body='/Game/Art/Character/NPC/CH_NPC_TachyNPC/CH_NPC_TachyNPC_Body.CH_NPC_TachyNPC_Body',
        -- Tachy's NPC face with JALI morphs.
        face='/Game/Art/Character/NPC/CH_NPC_TachyNPC/CH_NPC_TachyNPC_Face_Jali2.CH_NPC_TachyNPC_Face_Jali2',
        resize=false,hide_hair=true},
    {id='raven',name='Raven',look=2,
        -- Raven's suit body and hair, a cut player mesh on EVE's skeleton.
        body='/Game/Art/Character/PC/CH_P_EVE_11/CH_P_EVE_11_1.CH_P_EVE_11_1',
        -- The Raven boss's face (CH_M_NA_53 is Raven's monster folder).
        face='/Game/Art/Character/Monster/CH_M_NA_53/CH_M_NA_53_Facial.CH_M_NA_53_Facial',
        -- The Raven boss's PhysicsAsset.
        physics='/Game/Art/Character/Monster/CH_M_NA_53/CH_M_NA_53_Physics.CH_M_NA_53_Physics',
        resize=false,hide_hair=true},
    {id='kaya',name='Kaya',look=3,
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
        resize=true,hide_hair=true},
    {id='scarlet',name='Scarlet',look=4,
        -- SB's own EVE version of Scarlet's body (DLC_2, slots Hongryeon_01, Basebody, Hongryeon_03), on EVE's skeleton
        -- CH_P_EVE_01_Skeleton. Its post-process AnimBP CH_P_EVE_Nikke_01_AnimBP moves her skirts, tail and ribbons.
        body='/Game/DLC_2/Art/Character/PC/CH_P_EVE_Nikke_01/CH_P_EVE_Nikke_01.CH_P_EVE_Nikke_01',
        -- Scarlet's own face (her monster folder CH_M_NA_961), on EVE's skeleton, JALI morphs.
        face='/Game/DLC_2/Art/Character/Monster/CH_M_NA_961/CH_M_NA_961_Facial.CH_M_NA_961_Facial',
        materials={
            -- Slot 1 (Basebody) wears EVE's skin MI_CH_P_EVE_BB_V03_TypeA on this body. Scarlet's own body
            -- CH_M_NA_961 wears this skin in its slot 1.
            {slot=1,
                path='/Game/DLC_2/Art/Character/Monster/CH_M_NA_961/Materials/MI_CH_M_NA_961_Skin.MI_CH_M_NA_961_Skin'}},
        hair={
            -- SB's hair for Scarlet on EVE (DLC_2): hair, hat and fur on EVE_HR_Nikke_01_Skeleton. No row of
            -- SB/Content/Local/Data/EquipmentTable.uasset wears it.
            mesh='/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_01/EVE_HR_Nikke_01.EVE_HR_Nikke_01',
            -- The hair mesh's own post-process AnimBP, KawaiiPhysics on hair, hat and fur. Set as the anim class, as each
            -- Hair_*_Part1 row of that table sets its hair's AnimBP. UE 4.26 then makes no second post-process
            -- instance of the same class (SkeletalMeshComponent.cpp NeedToSpawnPostPhysicsInstance, 848-852).
            anim='/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_01/EVE_HR_Nikke_01_AnimBP.EVE_HR_Nikke_01_AnimBP_C',
            -- No override: SBHair then uses the hair mesh's own EVE_HR_Nikke_01_Physics
            -- (USkinnedMeshComponent::GetPhysicsAsset, UE 4.26).
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of that table, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=false,hide_hair=true},
    {id='hazel',name='Hazel',look=5,
        -- Hazel's NPC body, the masked female scavenger CH_NPC_ScavengerFemale_A (one slot, her helmet included), rebuilt
        -- on EVE's skeleton with her bone lengths along EVE's rest directions (tools/characters/maps/hazel.json on
        -- maps/scavenger.json). SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Hazel/SBO_Hazel_Body.SBO_Hazel_Body',
        -- No face: her head is the helmet of her body. EVE's face stays on Mesh_Face, hidden, as her hair components.
        hide_face=true,
        resize=true,hide_hair=true},
    {id='kara',name='Kara',look=6,
        -- Kara's NPC body (CH_NPC_Kara slots 6 and 7, MI_ScavengerFemale_CV2) rebuilt on EVE's skeleton with her bone
        -- lengths along EVE's rest directions (tools/characters/maps/kara.json on maps/scavenger.json), her head slots
        -- left out. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Kara/SBO_Kara_Body.SBO_Kara_Body',
        -- Her own head has no JALI morphs. This is her sister Kaya's face (CH_NPC_Kaya_Facial, 180 morphs, Kaya's head
        -- materials) fitted on Kara's head and rebuilt on EVE's skeleton. Same pak.
        face='/Game/Art/Character/SBO/Kara/SBO_Kara_Face.SBO_Kara_Face',
        hair={
            -- Her own hair (CH_NPC_Kara slot Hair_02, MI_CH_NPC_Kara_Hair) on the skeleton of EVE's short hair
            -- EVE_HR_01 (EVE_HR_01_Skeleton, referenced and not shipped), with the weights of the EVE_HR_01 mesh
            -- (tools/characters/maps/kara_hair.json). Same pak.
            mesh='/Game/Art/Character/SBO/Kara/SBO_Kara_Hair.SBO_Kara_Hair',
            -- EVE_HR_01's AnimBP, on its skeleton (its pak data): KawaiiPhysics on the four front VF chains and the
            -- two side ex chains. SB's own class, no AnimBP shipped.
            anim='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01_AnimBP.EVE_HR_01_AnimBP_C',
            -- No physics asset: EVE_HR_01_PhysicsAsset only holds kinematic bodies and the AnimBP has no RigidBody
            -- node (both in its pak data).
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true},
    {id='enya',name='Enya',look=7,
        -- Enya's NPC body of her third look (CH_NPC_Enya_C_Body, worn by CH_NPC_Enya_Blueprint; CH_NPC_Enya_Blueprint_C
        -- wears her first body) rebuilt on EVE's skeleton with her bone lengths along EVE's rest directions
        -- (tools/characters/maps/enya.json), her hair slot cut out. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Enya/SBO_Enya_Body.SBO_Enya_Body',
        -- Her own face (CH_NPC_Enya_Facial, 180 JALI morphs) rebuilt on EVE's skeleton. Same pak.
        face='/Game/Art/Character/SBO/Enya/SBO_Enya_Face.SBO_Enya_Face',
        hair={
            -- Her own hair (CH_NPC_Enya_C_Body's Hair slot, MI_NPC_EnyaHair) rebound on the skeleton of SB's hair
            -- EVE_HR_Nikke_02 (DLC_2, EVE_HR_Nikke_02_Skeleton, referenced and not shipped): her nine strands on its long
            -- and side chains (tools/characters/maps/enya_hair.json). Same pak.
            mesh='/Game/Art/Character/SBO/Enya/SBO_Enya_Hair.SBO_Enya_Hair',
            -- EVE_HR_Nikke_02's AnimBP, on its skeleton (its pak data): 35 KawaiiPhysics nodes, no RigidBody node.
            -- SB's own class, no AnimBP shipped.
            anim='/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_02/EVE_HR_Nikke_02_AnimBP.EVE_HR_Nikke_02_AnimBP_C',
            -- No physics asset: the AnimBP has no RigidBody node. EVE_HR_Nikke_02_Physics belongs to SB's own hair
            -- mesh, not to the rebuilt one.
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true},
    {id='mothersphere',name='Mother Sphere',look=8,
        -- Mother Sphere's NPC body (CH_NPC_Motherspier_Body, worn by CH_NPC_Motherspier_Blueprint) rebuilt on EVE's
        -- skeleton with her bone lengths along EVE's rest directions (tools/characters/maps/mothersphere.json), her hair
        -- slot cut out. Its six skirt chains are laid on the skirt chains of SB's suit CH_P_EVE_50. The mesh names that
        -- suit's post-process AnimBP (/Game/Art/Character/PC/CH_P_EVE_50/Blueprints/CH_P_EVE_50_AnimBP, SB's own class,
        -- not shipped), which moves them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Body.SBO_MotherSphere_Body',
        -- Her own face (CH_NPC_Motherspier_Facial, 164 JALI morphs) rebuilt on EVE's skeleton. Same pak.
        face='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Face.SBO_MotherSphere_Face',
        hair={
            -- Her own hair (CH_NPC_Motherspier_Body's MI_CH_NPC_Motherspier_Hair01 slot) rebound on the skeleton of
            -- SB's NieR hair EVE_HR_Nier_03 (DLC_1, EVE_HR_Nier_03_Skeleton, referenced and not shipped): her five
            -- strands on its long chains (tools/characters/maps/mothersphere_hair.json). Same pak.
            mesh='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Hair.SBO_MotherSphere_Hair',
            -- EVE_HR_Nier_03's AnimBP, as for Kaya (its pak data): 20 KawaiiPhysics nodes. SB's own class.
            anim='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C',
            -- No physics asset, as for Kaya: the AnimBP has no RigidBody node.
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true},
    {id='rael',name='Rael',look=9,
        -- Rael's NPC body (CH_NPC_Rael_Body, worn by CH_NPC_Rael_Blueprint_NPC) rebuilt on EVE's skeleton with her bone
        -- lengths along EVE's rest directions (tools/characters/maps/rael.json), without its FX slot (Hide), her hair
        -- slot cut out, her mask rigid on the head. Her cape is laid on the cape chains Ab-CapeA-BKL01/BKR01 of SB's suit
        -- CH_P_EVE_20. The mesh names that suit's post-process AnimBP
        -- (/Game/Art/Character/PC/CH_P_EVE_20/Blueprints/CH_P_EVE_20_AnimBP, SB's own class, not shipped), which moves
        -- them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Rael/SBO_Rael_Body.SBO_Rael_Body',
        -- Her own face (CH_NPC_Rael_Face, 28 morphs for brows, eyes and lids; the mask covers her mouth) rebuilt on
        -- EVE's skeleton. Same pak.
        face='/Game/Art/Character/SBO/Rael/SBO_Rael_Face.SBO_Rael_Face',
        hair={
            -- Her ponytail (CH_NPC_Rael_Body's CH_NPC_Guard_Female_01_08_hair slot) rebound on the skeleton of SB's
            -- NieR hair EVE_HR_Nier_03 (DLC_1, EVE_HR_Nier_03_Skeleton, referenced and not shipped): Hair1-7 on its
            -- chain Ab-Long-Bk-B (tools/characters/maps/rael_hair.json). Same pak.
            mesh='/Game/Art/Character/SBO/Rael/SBO_Rael_Hair.SBO_Rael_Hair',
            -- EVE_HR_Nier_03's AnimBP, as for Kaya (its pak data): 20 KawaiiPhysics nodes. SB's own class.
            anim='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C',
            -- No physics asset, as for Kaya: the AnimBP has no RigidBody node.
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true},
    {id='roxanne',name='Roxanne',look=10,
        -- Roxanne's NPC body (CH_NPC_Roxane_Body, worn by CH_NPC_Roxane_Blueprint) rebuilt on EVE's skeleton with her
        -- bone lengths along EVE's rest directions (tools/characters/maps/roxanne.json), her hair slot and the two hoses
        -- of her Metal slot cut out. Her skirt is laid on the skirt chains Ab-X-SkirtD/E/Q of SB's suit CH_P_EVE_20. The
        -- mesh names that suit's post-process AnimBP
        -- (/Game/Art/Character/PC/CH_P_EVE_20/Blueprints/CH_P_EVE_20_AnimBP, SB's own class, not shipped), which moves
        -- them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Body.SBO_Roxanne_Body',
        -- Her own face (CH_NPC_Roxane_Facial, 134 morphs) with its respirator and collar, rebuilt on EVE's skeleton.
        -- Same pak.
        face='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Face.SBO_Roxanne_Face',
        hair={
            -- Her hair (CH_NPC_Roxane_Body's MI_CH_NPC_Xion_Female_01_Hair slot) and her hoses HairHoseA/B rebound on
            -- the skeleton of SB's NieR hair EVE_HR_Nier_03 (DLC_1, EVE_HR_Nier_03_Skeleton, referenced and not
            -- shipped): the hoses on its chains Ab-Long-Bk-A and Ab-Long-Bk-B (tools/characters/maps/roxanne_hair.json).
            -- Same pak.
            mesh='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Hair.SBO_Roxanne_Hair',
            -- EVE_HR_Nier_03's AnimBP, as for Kaya (its pak data): 20 KawaiiPhysics nodes. SB's own class.
            anim='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C',
            -- No physics asset, as for Kaya: the AnimBP has no RigidBody node.
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
            rotation={Pitch=-90,Yaw=0,Roll=-90},location={X=0,Y=0,Z=0}},
        resize=true,hide_hair=true},
    {id='lily',name='Lily',of='lily',look=11,
        -- Lily's Artemis body (CH_NPC_01/CH_NPC_01_Body, worn by CH_NPC_01_Blueprint) rebuilt on EVE's skeleton with
        -- her bone lengths along EVE's rest directions (tools/characters/maps/lily.json), her hair slot cut out. SBO's
        -- pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_Artemis_Body.SBO_Lily_Artemis_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_Artemis_Face.SBO_Lily_Artemis_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_stargazer',name='Lily (Stargazer Coat)',of='lily',look=12,
        -- Lily's Stargazer Coat body (CH_NPC_01_DX/CH_NPC_Lilly_DX) rebuilt on EVE's skeleton with her bone lengths
        -- along EVE's rest directions (tools/characters/maps/lily_stargazer.json), her hair slot cut out. Her skirt is
        -- laid on skirt chains of SB's suit CH_P_EVE_50. The mesh names that suit's post-process AnimBP
        -- (/Game/Art/Character/PC/CH_P_EVE_50/Blueprints/CH_P_EVE_50_AnimBP, SB's own class, not shipped), which moves
        -- them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_Stargazer_Body.SBO_Lily_Stargazer_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_Stargazer_Face.SBO_Lily_Stargazer_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_rainy',name='Lily (Rainy Day)',of='lily',look=13,
        -- Lily's Rainy Day body (CH_NPC_Lily_02/CH_NPC_Lily_02_TypeB) rebuilt on EVE's skeleton with her bone lengths
        -- along EVE's rest directions (tools/characters/maps/lily_rainy.json), her hair slot cut out. SBO's pak
        -- zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_Rainy_Body.SBO_Lily_Rainy_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_Rainy_Face.SBO_Lily_Rainy_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_shower',name='Lily (Shower Day)',of='lily',look=14,
        -- Lily's Shower Day body (CH_NPC_Lily_02/CH_NPC_Lily_TypeC) rebuilt on EVE's skeleton with her bone lengths
        -- along EVE's rest directions (tools/characters/maps/lily_shower.json), her hair slot cut out. SBO's pak
        -- zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_Shower_Body.SBO_Lily_Shower_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_Shower_Face.SBO_Lily_Shower_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_offduty',name='Lily (Off-duty)',of='lily',look=15,
        -- Lily's Off-duty body (CH_NPC_Lily_03/CH_NPC_Lily_03) rebuilt on EVE's skeleton with her bone lengths along
        -- EVE's rest directions (tools/characters/maps/lily_offduty.json), her hair slot cut out. SBO's pak
        -- zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_OffDuty_Body.SBO_Lily_OffDuty_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_OffDuty_Face.SBO_Lily_OffDuty_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_dayoff',name='Lily (Day Off)',of='lily',look=16,
        -- Lily's Day Off body (CH_NPC_Lily_03/CH_NPC_Lily_03_TypeB) rebuilt on EVE's skeleton with her bone lengths
        -- along EVE's rest directions (tools/characters/maps/lily_dayoff.json), her hair slot cut out. SBO's pak
        -- zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_DayOff_Body.SBO_Lily_DayOff_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_DayOff_Face.SBO_Lily_DayOff_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='lily_yorha',name='Lily (YoRHa No.9 Type S)',of='lily',look=17,
        -- Lily's YoRHa No.9 Type S body (DLC_1 CH_NPC_Lily_Nier_01) without its proxy section, rebuilt on EVE's
        -- skeleton with her bone lengths along EVE's rest directions (tools/characters/maps/lily_yorha.json), her hair
        -- slot cut out. Her skirt (its cloth simulation lost) is laid on skirt chains of SB's suit CH_P_EVE_50. The
        -- mesh names that suit's post-process AnimBP (/Game/Art/Character/PC/CH_P_EVE_50/Blueprints/CH_P_EVE_50_AnimBP,
        -- SB's own class, not shipped), which moves them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Lily/SBO_Lily_YoRHa_Body.SBO_Lily_YoRHa_Body',
        -- Her own face (CH_NPC_01_Face_JALI2, 166 JALI morphs) rebuilt on EVE's skeleton with this body. Same pak.
        face='/Game/Art/Character/SBO/Lily/SBO_Lily_YoRHa_Face.SBO_Lily_YoRHa_Face',
        hair=LILY_HAIR,resize=true,hide_hair=true},
    {id='iberis',name='Iberis',look=18,
        -- Iberis's NPC mesh (CH_NPC_Iberis, worn by CH_NPC_Iberis_Blueprint) without its head slots, rebuilt on EVE's
        -- skeleton with her bone lengths along EVE's rest directions (tools/characters/maps/iberis.json), her hair slot
        -- cut out. Her six skirt chains are laid on the skirt chains of SB's suit CH_P_EVE_50. The mesh names that
        -- suit's post-process AnimBP (/Game/Art/Character/PC/CH_P_EVE_50/Blueprints/CH_P_EVE_50_AnimBP, SB's own class,
        -- not shipped), which moves them. SBO's pak zSBO_Characters_P, not the game's paks.
        body='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Body.SBO_Iberis_Body',
        -- Lily's face (CH_NPC_01_Face_JALI2, 166 JALI morphs: her head slots are that mesh) rebuilt on her armature with
        -- her eye material MI_CH_NPC_Iberis_Eyes and the lash, tearline and teeth materials of her head. Same pak.
        face='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Face.SBO_Iberis_Face',
        hair={
            -- Her own hair (CH_NPC_Iberis's MI_CH_NPC_Iberis_Hair slot) rebound on the skeleton of SB's hair
            -- CH_P_EVE_Hair25 (CH_P_EVE_Hair25_Skeleton, referenced and not shipped): her six strands on six of its
            -- chains (tools/characters/maps/iberis_hair.json). Same pak.
            mesh='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Hair.SBO_Iberis_Hair',
            -- CH_P_EVE_Hair25's AnimBP, on its skeleton (its pak data): 11 KawaiiPhysics nodes, no RigidBody node.
            -- SB's own class.
            anim='/Game/Art/Character/PC/00_HR/EVE_HR_25/CH_P_EVE_Hair25_AnimBP.CH_P_EVE_Hair25_AnimBP_C',
            -- No physics asset: the AnimBP has no RigidBody node.
            physics=nil,
            -- RelativeRotation and RelativePosition of all 14 Hair_*_Part1 rows of
            -- SB/Content/Local/Data/EquipmentTable.uasset, as for Kaya.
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
