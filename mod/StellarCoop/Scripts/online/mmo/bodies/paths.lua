-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The asset paths a realm body uses, read in the paks of build 26123051 (eve-extract json, 4 Dec 2026).
-- FACE: the mesh of Mesh_Face in CH_P_EVE_01_Blueprint. BASE_BODY: its CharacterMesh0. BASE_HAIR: EVE_HR_01.
-- SWORD: the MountingResourcePath of EquipmentTable's LightSword1 (EquipmentType_Weapon). SWORD_SOCKETS: the trail and
-- effect sockets of its skeleton CH_W_Sword_01_Skeleton. It has no FX_Trail_1 to FX_Trail_3: those sit on the Tachy
-- sword CH_W_Sword_03 (Eve_Tachy_Sword, EquipmentType_SecondaryWeapon), the target of the 51 trail keys naming them.
-- HAND_SOCKET: the Weapon socket of CH_P_EVE_01_Skeleton (bone Bip001-Prop1), LightSword1's EditorAttachSocket and
-- Eve_NikkeGun's AttachSocket. LightSword1's AttachSocket SC_SwordingPoint sits on Bip001-Head (the sword in her hair).
-- RIFLE: the mesh of EquipmentTable's Eve_NikkeGun (EquipmentType_SecondaryWeapon). BIKE: Adam_Vehicle_02, the body
-- vehicles/bike drives. FOOTSTEP_SURFACE0: SurfaceType_Default has a record with a sound in 32 of the 34 particle sets
-- of EVE's footstep set FS_PC (PPS_Evade_PC has no record, PPS_Waterfall_PC no sound).
return {
FACE='/Game/Art/Character/PC/CH_P_EVE_Head/CH_P_EVE_Face_Jali3.CH_P_EVE_Face_Jali3',
BASE_BODY='/Game/Art/Character/PC/CH_P_EVE_08/CH_P_EVE_08.CH_P_EVE_08',
BASE_HAIR='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01.EVE_HR_01',
SWORD='/Game/Art/Character/Weapon/Sword/CH_W_Sword_01/CH_W_Sword_01.CH_W_Sword_01',
SWORD_SOCKETS={'FX_Trail_Begin','FX_Trail_End','FX_Trail_End2','FX_WeaponFX_Begin','FX_WeaponFX_End'},
HAND_SOCKET='Weapon',
RIFLE='/Game/DLC_2/Art/Character/Weapon/Gun/CH_G_Nikke_01/GunNikke_Weapon.GunNikke_Weapon',
BIKE='/Game/Art/Character/ETC/Adam_vehicle_02/Adam_Vehicle_02.Adam_Vehicle_02',
FOOTSTEP_SURFACE0=true,
}
