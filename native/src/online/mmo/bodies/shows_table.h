// Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
// SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
// SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
// Written by tools/realm_tables.py from an eve-extract listing of the paks of build 26123051. Do not edit by hand.
// The show table of the realm bodies, the rows of online/mmo/bodies/shows.lua. kShows is sorted by name
// for show_id; kShowById holds each row's place in kShows by id - kFirstShow. kShowKeys holds the keys of
// each show in start order: kind 1 anim (clip), 2 sound, 3 Niagara, 4 trail. asset indexes kShowAssets,
// sock and sock2 index kShowSockets; 0 is none. flags: bit 0 follow, 1 attach, 2 target equipment, 3 the
// secondary weapon, 4 Accessory3. width_mode: 0 centre, 1 first, 2 second (the engine's ETrailWidthMode).
// first_clip: the clip of the show's first anim key, 0 when it has none.
#pragma once
#include <cstdint>
#include <string_view>

namespace coop::mmo::bodies {

struct ShowKey {
    uint8_t kind;
    uint32_t at_ms, dur_ms;
    uint16_t asset, clip;
    uint8_t sock, sock2, flags, width_mode;
    float volume, pitch, scale, loc[3], rot[3];
};
struct ShowRow { const char *name; uint16_t id, first_key, key_count, first_clip; };

inline constexpr uint16_t kFirstShow = 16;
inline constexpr const char *kShowAssets[] = {
    "",
    "/Game/Sound/Character/Skill/SE_HealPoint.SE_HealPoint",
    "/Game/Art/FX/Char/PC/Common/NS_Healing_01.NS_Healing_01",
    "/Game/Sound/Character/SE/EVE_PC_CocaCola_04BGM_kr.EVE_PC_CocaCola_04BGM_kr",
    "/Game/Sound/Character/SE/EVE_PC_CocaCola_01_Cue.EVE_PC_CocaCola_01_Cue",
    "/Game/Sound/Character/SE/EVE_PC_CocaCola_02.EVE_PC_CocaCola_02",
    "/Game/Sound/Character/SE/EVE_PC_CocaCola_03.EVE_PC_CocaCola_03",
    "/Game/Sound/Haptic/HapticResources/Foley/PC/PC_LoopSlope_Cue_Vibration.PC_LoopSlope_Cue_Vibration",
    "/Game/Sound/Character/SE/Slope/new/SE_Hypertube_LoopSlope_Cue.SE_Hypertube_LoopSlope_Cue",
    "/Game/Art/FX/Char/PC/Common/Slope/NS_A_SlopeSlide_Loop.NS_A_SlopeSlide_Loop",
    "/Game/Sound/Character/Hit/PCHitSound/CSS_Hit_JumpHigh_Light_Cue.CSS_Hit_JumpHigh_Light_Cue",
    "/Game/Sound/Character/Hit/PCHitSound/CSS_Hit_JumpHigh_End_Cue.CSS_Hit_JumpHigh_End_Cue",
    "/Game/Art/FX/Enviroment/AbyssLab/NS_A_GlinderDeath.NS_A_GlinderDeath",
    "/Game/Sound/LevelSeq/AYL/FanGrinder/MV_AYL01_GrinderDeath1_Blood_Cue.MV_AYL01_GrinderDeath1_Blood_Cue",
    "/Game/Sound/LevelSeq/AYL/FanGrinder/MV_AYL01_GrinderDeath1_Gore_Short_Cue.MV_AYL01_GrinderDeath1_Gore_Short_Cue",
    "/Game/Sound/Character/SE/SE_Dead_Laser_Cue.SE_Dead_Laser_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Beam/NS_A_Beam_ShockDead.NS_A_Beam_ShockDead",
    "/Game/Sound/Character/Skill/Resurrect/PC_Resurrect_Cue.PC_Resurrect_Cue",
    "/Game/Art/FX/Char/PC/Skill/Resurrect/NS_Resurrect_1.NS_Resurrect_1",
    "/Game/Art/FX/Char/PC/Common/Item/NS_E_HP2Burst_Potion_04.NS_E_HP2Burst_Potion_04",
    "/Game/Sound/Character/SE/Basic/PC_Basic_Use_Buff_Whoosh_Cue.PC_Basic_Use_Buff_Whoosh_Cue",
    "/Game/Sound/Character/SE/Basic/PC_Basic_Use_Buff_Cue.PC_Basic_Use_Buff_Cue",
    "/Game/Art/FX/Char/PC/Common/Item/NS_E_HP2Burst_Potion_02.NS_E_HP2Burst_Potion_02",
    "/Game/Art/FX/Char/PC/Common/Item/NS_A_AmpleUse_01.NS_A_AmpleUse_01",
    "/Game/Sound/Character/SE/EVE_SE_AmpleToss_Cue.EVE_SE_AmpleToss_Cue",
    "/Game/Sound/Character/SE/Basic/PC_Basic_UsePotion_Cue.PC_Basic_UsePotion_Cue",
    "/Game/Art/FX/Char/PC/Common/Item/NS_A_AmpleUse_02.NS_A_AmpleUse_02",
    "/Game/Sound/Character/Skill/Resurrect/PC_Resurrect_UW_Cue.PC_Resurrect_UW_Cue",
    "/Game/DLC_2/Art/FX/MiniGame/NS_A_GuideLaser.NS_A_GuideLaser",
    "/Game/Sound/Character/SE/CanShowing/PC_SE_Item_CanShowing_pop_Cue.PC_SE_Item_CanShowing_pop_Cue",
    "/Game/Sound/Character/SE/CanShowing/PC_SE_Item_CanShowing_1_Cue.PC_SE_Item_CanShowing_1_Cue",
    "/Game/Sound/Character/SE/CanShowing/PC_SE_Item_CanShowing_2_Cue.PC_SE_Item_CanShowing_2_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Wind/NS_PC_SpinTrail_01.NS_PC_SpinTrail_01",
    "/Game/Sound/Motion/PC/PC_Foley_SlidingDown_GroundDodge_Cue.PC_Foley_SlidingDown_GroundDodge_Cue",
    "/Game/Sound/Character/Hit/PCHitSound/Result_Hit_Sliding_Strong_Cue.Result_Hit_Sliding_Strong_Cue",
    "/Game/Sound/Character/Hit/PCHitSound/Result_Hit_Sliding_Weak_Cue.Result_Hit_Sliding_Weak_Cue",
    "/Game/Sound/Character/SE/Fishing/bobber_fishing_bite_cue.bobber_fishing_bite_cue",
    "/Game/Sound/Character/SE/Fishing/bobber_fishing_fight_cue.bobber_fishing_fight_cue",
    "/Game/Sound/Character/SE/Fishing/bobber_fishing_fight_dmg_Cue.bobber_fishing_fight_dmg_Cue",
    "/Game/Sound/Character/SE/Fishing/bobber_fishing_touch_cue.bobber_fishing_touch_cue",
    "/Game/Sound/Character/SE/Fishing/PC_Fishing_Catch_S_Jingle_Cue.PC_Fishing_Catch_S_Jingle_Cue",
    "/Game/Sound/Character/SE/Fishing/pc_fishing_catch_S_cue.pc_fishing_catch_S_cue",
    "/Game/Sound/Character/SE/Fishing/PC_Fishing_Catch_L_Jingle_Cue.PC_Fishing_Catch_L_Jingle_Cue",
    "/Game/Sound/Character/SE/Fishing/pc_fishing_catch_L_cue.pc_fishing_catch_L_cue",
    "/Game/Sound/Character/SE/Basic/PC_Basic_UsePotion_Nikke_Cue.PC_Basic_UsePotion_Nikke_Cue",
    "/Game/DLC_2/Art/FX/MiniGame/NS_F_Nikke_Heal_01.NS_F_Nikke_Heal_01",
    "/Game/Sound/World/SE/SE_AngelRemain_TakeIdle1_Cue.SE_AngelRemain_TakeIdle1_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/CoreGet/NS_A_CoreGet_Base.NS_A_CoreGet_Base",
    "/Game/Art/FX/Enviroment/Interactive/Item/CoreGet/NS_A_Core_LensFlare.NS_A_Core_LensFlare",
    "/Game/Sound/World/SE/SE_AngelRemain_TakeIdle2_Cue.SE_AngelRemain_TakeIdle2_Cue",
    "/Game/Sound/World/SE/SE_AngelRemain_Get_Cue.SE_AngelRemain_Get_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/CoreGet/NS_A_CoreGet_Absorb.NS_A_CoreGet_Absorb",
    "/Game/Sound/Character/SE/PC_SE_BulletCharger_Get_Cue.PC_SE_BulletCharger_Get_Cue",
    "/Game/Sound/Object/Object_Cabinet_Open_Cue.Object_Cabinet_Open_Cue",
    "/Game/Sound/Character/SE/SE_CampTeleport_Telephone_Grab_Cue.SE_CampTeleport_Telephone_Grab_Cue",
    "/Game/Sound/Character/SE/SE_CampTeleport_Telephone_Down_Cue.SE_CampTeleport_Telephone_Down_Cue",
    "/Game/Sound/Character/SE/SE_CampTeleport_Telephone_Down.SE_CampTeleport_Telephone_Down",
    "/Game/Art/FX/Enviroment/Interactive/Camp/Reset/NS_A_Camp_AreaReset.NS_A_Camp_AreaReset",
    "/Game/Sound/Character/SE/EVE_CampRest_Cue.EVE_CampRest_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/FuisionCell/NS_A_OnHand_FusionCell.NS_A_OnHand_FusionCell",
    "/Game/Sound/Object/FusionCellCar/Object_FusionCell_Get_Cue.Object_FusionCell_Get_Cue",
    "/Game/Sound/UI/UI_RequestBoard_Cue.UI_RequestBoard_Cue",
    "/Game/Sound/Character/SE/Common/PC_SuitBox_TakeItem1_Cue.PC_SuitBox_TakeItem1_Cue",
    "/Game/Sound/Character/SE/Common/PC_SuitBox_TakeItem2_Cue.PC_SuitBox_TakeItem2_Cue",
    "/Game/Sound/UI/UI_ItemGet_BoxInteraction_Cue.UI_ItemGet_BoxInteraction_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/KeyItem/Suit/NS_A_Suit_Base.NS_A_Suit_Base",
    "/Game/Sound/Character/SE/Common/PC_SuitBox_TakeItem3_Cue.PC_SuitBox_TakeItem3_Cue",
    "/Game/Art/FX/Char/PC/Common/Cloth/NS_A_ClothChange.NS_A_ClothChange",
    "/Game/Art/FX/Enviroment/Interactive/Item/KeyItem/Suit/NS_A_Suit_Get_Hand.NS_A_Suit_Get_Hand",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Lightning/NE_A_LightingGround.NE_A_LightingGround",
    "/Game/Sound/Character/SE/Common/PC_SuitBox_TakeItem4_Cue.PC_SuitBox_TakeItem4_Cue",
    "/Game/Sound/Object/Object_SupplyBox_Normal_Interaction_Cue.Object_SupplyBox_Normal_Interaction_Cue",
    "/Game/Sound/Ambient/Object/sfx_console_touch_Cue.sfx_console_touch_Cue",
    "/Game/Sound/Ambient/Object/sfx_screen_touch_Cue.sfx_screen_touch_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Camp/NS_A_CoinInsert_flash.NS_A_CoinInsert_flash",
    "/Game/Sound/Character/SE/EVE_SE_Rope_MoveEnd_Cue.EVE_SE_Rope_MoveEnd_Cue",
    "/Game/Sound/Character/SE/EVE_SE_Rope_Move_Loop_Cue.EVE_SE_Rope_Move_Loop_Cue",
    "/Game/Sound/Character/SE/EVE_SE_Rope_MoveStart_Cue.EVE_SE_Rope_MoveStart_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/FlashGrenade/NS_D_Cast_FlashGrenade.NS_D_Cast_FlashGrenade",
    "/Game/Art/FX/Enviroment/Interactive/Item/NS_A_Cast_GrenadeCommon.NS_A_Cast_GrenadeCommon",
    "/Game/Sound/Character/SE/WallRun/P_Eve_WallRun_Loop.P_Eve_WallRun_Loop",
    "/Game/Sound/Skill/PC/Grenade/P_Eve_sword_use_FlashGrenade_1_Cue.P_Eve_sword_use_FlashGrenade_1_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/FlashGrenade/NS_D_FlashGrenade_Explosion.NS_D_FlashGrenade_Explosion",
    "/Game/Sound/Skill/PC/Grenade/P_Eve_sword_use_cgrenade_1_Cue.P_Eve_sword_use_cgrenade_1_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/ConcussionGrenade/NS_E_Cast_ConcussionGrenade.NS_E_Cast_ConcussionGrenade",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/ConcussionGrenade/NS_E_ConcussionGrenade.NS_E_ConcussionGrenade",
    "/Game/Sound/Skill/PC/Grenade/P_Eve_sword_use_pgrenade_1_Cue.P_Eve_sword_use_pgrenade_1_Cue",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/PulseGrenade/NS_E_Cast_PulseGrenade.NS_E_Cast_PulseGrenade",
    "/Game/Art/FX/Enviroment/Interactive/Item/Grenade/PulseGrenade/NS_E_PulseGrenade.NS_E_PulseGrenade",
    "/Game/Sound/Character/Hit/CPS_Monster_CRK_Hard_Cue.CPS_Monster_CRK_Hard_Cue",
    "/Game/Sound/Character/Skill/AirDrop/PC_Skill_AirDropAttack_2_Cue.PC_Skill_AirDropAttack_2_Cue",
    "/Game/Sound/Character/SE/EVE_PC_DamageAddImpactSE.EVE_PC_DamageAddImpactSE",
    "/Game/Sound/Skill/PC/Common_Whoosh/PC_Skill_Whoosh_Sharp_M_Cue.PC_Skill_Whoosh_Sharp_M_Cue",
    "/Game/Sound/Character/Skill/SE_Move_Air_Whoosh_01_Cue.SE_Move_Air_Whoosh_01_Cue",
    "/Game/Sound/Character/SE/EVE_SE_LinkSignal_Cue.EVE_SE_LinkSignal_Cue",
    "/Game/Sound/Character/Skill/SE_Downer_Evade_00_Cue.SE_Downer_Evade_00_Cue",
    "/Game/Sound/Character/Skill/AirDrop/PC_Skill_AirDropAttack_S_Sword_Cue.PC_Skill_AirDropAttack_S_Sword_Cue",
    "/Game/Sound/Motion/PC/PC_Foley_Jump_whoosh_Cue.PC_Foley_Jump_whoosh_Cue",
    "/Game/Sound/Character/Skill/AirDrop/PC_Skill_AirDropAttack_3_Cue.PC_Skill_AirDropAttack_3_Cue",
    "/Game/Sound/Character/Skill/SE_AddHitImpact_Low1_Cue.SE_AddHitImpact_Low1_Cue",
    "/Game/Sound/Skill/PC/BackStab/PC_Skill_BackStab_Impact_Cue.PC_Skill_BackStab_Impact_Cue",
    "/Game/Art/FX/Char/PC/Skill/EvadeParryChainAttack/NS_PC_EvadeAtkThrust_01.NS_PC_EvadeAtkThrust_01",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_dashAttack_whoosh_Cue.PC_Skill_dashAttack_whoosh_Cue",
    "/Game/Sound/Skill/PC/BackStab/PC_Skill_BackStab_FX_Cue.PC_Skill_BackStab_FX_Cue",
    "/Game/Art/FX/Char/PC/Skill/EvadeParryChainAttack/NS_PC_EvadeAtkStab_02.NS_PC_EvadeAtkStab_02",
    "/Game/Sound/Skill/PC/BackStab/PC_Skill_BackStab_Animal_Stab2_Flash_Cue.PC_Skill_BackStab_Animal_Stab2_Flash_Cue",
    "/Game/Sound/Skill/PC/BackStab/PC_Skill_BackStab_BassDrop_Cue.PC_Skill_BackStab_BassDrop_Cue",
    "/Game/Sound/Character/SE/EVE_SE_LinkSignal.EVE_SE_LinkSignal",
    "/Game/Art/FX/Char/PC/Skill/Attack/P_A_AnimTrail_SwordThrust_01.P_A_AnimTrail_SwordThrust_01",
    "/Game/Sound/Skill/Monster/Raven/M_Raven_Skill_Kick_Riser_Cue.M_Raven_Skill_Kick_Riser_Cue",
    "/Game/Sound/Skill/Monster/Raven/M_Raven_Skill_Kick2_Cue.M_Raven_Skill_Kick2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo1_Sword_Cue.PC_Skill_JustParry_LightAttackCombo1_Sword_Cue",
    "/Game/Sound/Character/Hit/Statue/CPS_Monster_Statue_LinkAttack_02_Cue.CPS_Monster_Statue_LinkAttack_02_Cue",
    "/Game/Sound/UI/QTE/UI_QTE_Success_Cue.UI_QTE_Success_Cue",
    "/Game/Sound/Character/Skill/Link/Animal/PC_LinkAttack_Animal_Stab1_Cue.PC_LinkAttack_Animal_Stab1_Cue",
    "/Game/Sound/Character/Skill/Link/Animal/PC_LinkAttack_Animal_Stab2_Cue.PC_LinkAttack_Animal_Stab2_Cue",
    "/Game/Sound/Character/Skill/Link/P_Eve_LinkAttack_RiserLayer01_Cue.P_Eve_LinkAttack_RiserLayer01_Cue",
    "/Game/Sound/Character/Skill/Link/Animal/PC_LinkAttack_Animal_Stab3_Cue.PC_LinkAttack_Animal_Stab3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Kick_impact_Cue.PC_LinkAttack_Boss_Kick_impact_Cue",
    "/Game/Sound/Character/Hit/hit_common_blood_power_00_Cue.hit_common_blood_power_00_Cue",
    "/Game/Art/FX/Char/Common/Hit/NS_HitPhy_Monster_01.NS_HitPhy_Monster_01",
    "/Game/Sound/Skill/PC/Common_Whoosh/PC_Skill_Whoosh_Sharp_M_Cine_Cue.PC_Skill_Whoosh_Sharp_M_Cine_Cue",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_BloodShape_01.NS_BloodShape_01",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_Blood_Flooded.NS_Blood_Flooded",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_jump_01_Cue.PC_LinkAttack_Boss_jump_01_Cue",
    "/Game/Sound/Skill/PC/Common_Whoosh/PC_Skill_Whoosh_Elder_Big_Cue.PC_Skill_Whoosh_Elder_Big_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Behemoth/PC_LinkAttack_Behemoth_Riser_Cue.PC_LinkAttack_Behemoth_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore2_MONO_short_Cue.PC_LinkAttack_Boss_Gore2_MONO_short_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_BassDrop_Cue.PC_LinkAttack_Boss_BassDrop_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Flesh_Stab4_Cue.PC_LinkAttack_Boss_Flesh_Stab4_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Gore_Impact_Cue.PC_LinkAttack_Crawler_Gore_Impact_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Blood_Drip_Cue.PC_LinkAttack_Boss_Blood_Drip_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Riser3_Cue.PC_LinkAttack_Boss_Riser3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Riser3_2_Cue.PC_LinkAttack_Boss_Riser3_2_Cue",
    "/Game/Art/FX/Char/PC/Skill/Attack/P_A_AnimTrail_SwordLightAtk_01.P_A_AnimTrail_SwordLightAtk_01",
    "/Game/Sound/Character/Skill/Link/PC_LinkAttack_Common_Riser_Cue.PC_LinkAttack_Common_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Bassdrop_Cue.PC_LinkAttack_Bassdrop_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_add_metal_Cue.PC_LinkAttack_Crawler_Hit_add_metal_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Metal_4_Cue.PC_LinkAttack_Crawler_Metal_4_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Metal_1_Cue.PC_LinkAttack_Crawler_Metal_1_Cue",
    "/Game/Art/FX/Char/Common/Hit/Metal/NS_Hit_Metal_Strong_01.NS_Hit_Metal_Strong_01",
    "/Game/Art/FX/Enviroment/Common/Sparks/NS_A_ImpactSparks_01.NS_A_ImpactSparks_01",
    "/Game/Art/FX/Enviroment/OrbitElev/Cinematic/MV_SE08_01_EliteNative_QTE_S01_Success/NS_D_SparkLoop_A_01.NS_D_SparkLoop_A_01",
    "/Game/Art/FX/Enviroment/OrbitElev/Cinematic/MV_SE10_AlphaNative_End_S03/NS_A_CableSparks.NS_A_CableSparks",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Metal_2_Cue.PC_LinkAttack_Crawler_Metal_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Metal_Riser_Cue.PC_LinkAttack_Crawler_Metal_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Metal_3_Cue.PC_LinkAttack_Crawler_Metal_3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Jump_Cue.PC_LinkAttack_Crawler_Jump_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_1_Cue.PC_LinkAttack_Crawler_Hit_1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Flesh_Stab3_Cue.PC_LinkAttack_Boss_Flesh_Stab3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Stab_1_Cue.PC_LinkAttack_Crawler_Stab_1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_2_Cue.PC_LinkAttack_Crawler_Hit_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_3_Cue.PC_LinkAttack_Crawler_Hit_3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_4_Cue.PC_LinkAttack_Crawler_Hit_4_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Stab_2_Cue.PC_LinkAttack_Crawler_Stab_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_5_Cue.PC_LinkAttack_Crawler_Hit_5_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit02_4_Cue.PC_LinkAttack_Crawler_Hit02_4_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Gore_Cue.PC_LinkAttack_Crawler_Gore_Cue",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_Blood_Flooded_02.NS_Blood_Flooded_02",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Last_Riser_Cue.PC_LinkAttack_Crawler_Last_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit_6_Cue.PC_LinkAttack_Crawler_Hit_6_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Last_Drop_Cue.PC_LinkAttack_Crawler_Last_Drop_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_LinkAttack_Sword_2_Cue.PC_Skill_LinkAttack_Sword_2_Cue",
    "/Game/Sound/Character/Skill/Link/P_Eve_LinkAttack_RiserLayer02_Cue.P_Eve_LinkAttack_RiserLayer02_Cue",
    "/Game/Sound/Character/Hit/CPS_Monster_LinkAttack_01_Flesh_Cue.CPS_Monster_LinkAttack_01_Flesh_Cue",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_Blood_Flooded_Attached.NS_Blood_Flooded_Attached",
    "/Game/Sound/Character/Skill/Link/Boss/Elder2/PC_LinkAttack_Elder2_Blood_3_Cue.PC_LinkAttack_Elder2_Blood_3_Cue",
    "/Game/Sound/Motion/PC/PC_whoosh_BigMotion_3_Cue.PC_whoosh_BigMotion_3_Cue",
    "/Game/Sound/SoundAsset/Attenuations/Character/PC_Skill_noPanning.PC_Skill_noPanning",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_LinkAttack_Sword_Cue.PC_Skill_LinkAttack_Sword_Cue",
    "/Game/Sound/Character/Skill/Link/Quadruped/PC_LinkAttack_Quadruped_Stab3_Cue.PC_LinkAttack_Quadruped_Stab3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Elder2/PC_LinkAttack_Elder2_Blood_1_Cue.PC_LinkAttack_Elder2_Blood_1_Cue",
    "/Game/Sound/Character/Hit/CPS_Monster_LinkAttack_02_Flesh_Cue.CPS_Monster_LinkAttack_02_Flesh_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore_Splash_Cue.PC_LinkAttack_Boss_Gore_Splash_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Elder2/PC_LinkAttack_Elder2_Blood_2_Cue.PC_LinkAttack_Elder2_Blood_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Flesh_Stab4_NoEffect_Cue.PC_LinkAttack_Boss_Flesh_Stab4_NoEffect_Cue",
    "/Game/Sound/FootSteps/monster/Elder/Elder2/M_Elder2_Bodyfall_Default_Cue.M_Elder2_Bodyfall_Default_Cue",
    "/Game/Sound/Character/Hit/CPS_LinkAttack_Flesh_Impact_FX_Light_Cue.CPS_LinkAttack_Flesh_Impact_FX_Light_Cue",
    "/Game/Sound/SoundAsset/Attenuations/Character/MonSkill_Far_NOPanning.MonSkill_Far_NOPanning",
    "/Game/Sound/Motion/PC/PC_whoosh_BigMotion_2_Cue.PC_whoosh_BigMotion_2_Cue",
    "/Game/Sound/Character/Skill/Link/PC_LinkAttack_Common_Metal_Stab1_Cue.PC_LinkAttack_Common_Metal_Stab1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/GorillaB/PC_LinkAttack_GorillaB_Stab1_Cue.PC_LinkAttack_GorillaB_Stab1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Exosuit/PC_LinkAttack_Exosuit_Spark_Cue.PC_LinkAttack_Exosuit_Spark_Cue",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_A_ImpactSparks_Loop_1.NS_A_ImpactSparks_Loop_1",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Electric_01.NS_A_Weapon_Electric_01",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Riser_Cue.PC_LinkAttack_Boss_Riser_Cue",
    "/Game/Sound/Character/Hit/Machine/CPS_Monster_Machine_Critical_Cue.CPS_Monster_Machine_Critical_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Metal_Stab4_Cue.PC_LinkAttack_Boss_Metal_Stab4_Cue",
    "/Game/Sound/Character/Hit/Machine/CPS_Monster_LinkAttack_Metal_01_Cue.CPS_Monster_LinkAttack_Metal_01_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Exosuit/PC_LinkAttack_Exosuit_Explosion_Cue.PC_LinkAttack_Exosuit_Explosion_Cue",
    "/Game/Sound/Character/Hit/Statue/CPS_Monster_Statue_Critical_Cue.CPS_Monster_Statue_Critical_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore_MONO_Cue.PC_LinkAttack_Boss_Gore_MONO_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore2_MONO_Cue.PC_LinkAttack_Boss_Gore2_MONO_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Riser2_Cue.PC_LinkAttack_Boss_Riser2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Bassdrop2_Cue.PC_LinkAttack_Bassdrop2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Statue_Stab2_Cue.PC_LinkAttack_Boss_Statue_Stab2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Statue_Stab4_Cue.PC_LinkAttack_Boss_Statue_Stab4_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid1_Riser1_Cue.PC_LinkAttack_Humanoid1_Riser1_Cue",
    "/Game/Sound/Character/SE/SE_Cloth_whoosh_01_Cue.SE_Cloth_whoosh_01_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid1_EveWhoosh1_Cue.PC_LinkAttack_Humanoid1_EveWhoosh1_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid1_Riser3_Cue.PC_LinkAttack_Humanoid1_Riser3_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid1_EveWhoosh2_Cue.PC_LinkAttack_Humanoid1_EveWhoosh2_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid1_Riser2_Cue.PC_LinkAttack_Humanoid1_Riser2_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid2_Riser1_Cue.PC_LinkAttack_Humanoid2_Riser1_Cue",
    "/Game/Sound/Character/Skill/Link/Humanoid/PC_LinkAttack_Humanoid2_Riser2_Cue.PC_LinkAttack_Humanoid2_Riser2_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy1_Gore_Cue.PC_LinkAttack_HumanoidHeavy1_Gore_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy1_Riser1_Cue.PC_LinkAttack_HumanoidHeavy1_Riser1_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy1_whoosh_Cue.PC_LinkAttack_HumanoidHeavy1_whoosh_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy2_Riser_Cue.PC_LinkAttack_HumanoidHeavy2_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy2_Bassdrop_Cue.PC_LinkAttack_HumanoidHeavy2_Bassdrop_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy2_whoosh_Cue.PC_LinkAttack_HumanoidHeavy2_whoosh_Cue",
    "/Game/Sound/Character/Skill/Link/HumanoidHeavy/PC_LinkAttack_HumanoidHeavy3_Riser_Cue.PC_LinkAttack_HumanoidHeavy3_Riser_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Ringing_2_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Ringing_2_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Ringing_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Ringing_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Stab_1_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Stab_1_Cue",
    "/Game/Sound/Voice/Monster/Mann/Special/M_Mann_vo_Skill_Link_Painful_B_Cue.M_Mann_vo_Skill_Link_Painful_B_Cue",
    "/Game/Art/FX/Char/Common/Hit/Link/NS_Blood_FloorDecalLoop.NS_Blood_FloorDecalLoop",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_1_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_1_Cue",
    "/Game/Sound/Voice/Monster/Mann/Special/M_Mann_vo_Skill_Link_Painful_C_Cue.M_Mann_vo_Skill_Link_Painful_C_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Whoosh_1_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Whoosh_1_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_3_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_3_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Bone_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Bone_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Riser_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Riser_Cue",
    "/Game/Sound/Voice/Monster/Mann/Special/M_Mann_vo_Skill_Link_Painful_D_Cue.M_Mann_vo_Skill_Link_Painful_D_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_2_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Gore_2_Cue",
    "/Game/Sound/Voice/Monster/Mann/Special/M_Mann_vo_Skill_Link_Painful_D_2_Cue.M_Mann_vo_Skill_Link_Painful_D_2_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Blood_1_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Blood_1_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Stab_2_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Stab_2_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_M_Mann_CounterLinkEscape_Blood_2_Cue.M_Mann_Skill_M_Mann_CounterLinkEscape_Blood_2_Cue",
    "/Game/Sound/Voice/Monster/Mann/Special/M_Mann_vo_Skill_L.M_Mann_vo_Skill_L",
    "/Game/Sound/Voice/Monster/Mann/M_Mann_vo_dmg_L_Link_Cue.M_Mann_vo_dmg_L_Link_Cue",
    "/Game/Sound/Skill/Monster/Mann/M_Mann_Skill_Link_Blood_Cue.M_Mann_Skill_Link_Blood_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Marionette/PC_LinkAttack_Marionette_jump_Cue.PC_LinkAttack_Marionette_jump_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Marionette/PC_LinkAttack_Marionette_Whoosh_Cue.PC_LinkAttack_Marionette_Whoosh_Cue",
    "/Game/Sound/Voice/Monster/Marionette/M_Marionette_vo_doll_dmg_M_Cue.M_Marionette_vo_doll_dmg_M_Cue",
    "/Game/Sound/Voice/Monster/Marionette/M_Marionette_vo_main_dmg_M_Cue.M_Marionette_vo_main_dmg_M_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Marionette/PC_LinkAttack_Marionette_Spark_Cue.PC_LinkAttack_Marionette_Spark_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Metal_Stab2_Cue.PC_LinkAttack_Boss_Metal_Stab2_Cue",
    "/Game/Sound/Voice/Monster/Marionette/M_Marionette_vo_main_atk_S2_Cue.M_Marionette_vo_main_atk_S2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Marionette/PC_LinkAttack_Marionette_Riser_Cue.PC_LinkAttack_Marionette_Riser_Cue",
    "/Game/Sound/Voice/Monster/Marionette/M_Marionette_vo_main_dmg_L_Cue.M_Marionette_vo_main_dmg_L_Cue",
    "/Game/Sound/Voice/Monster/Marionette/M_Marionette_vo_doll_dmg_L_Cue.M_Marionette_vo_doll_dmg_L_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Opener/PC_LinkAttack_Opener_Stab1_Cue.PC_LinkAttack_Opener_Stab1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Opener/PC_LinkAttack_Opener_bassdrop_Cue.PC_LinkAttack_Opener_bassdrop_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Opener/PC_LinkAttack_Opener_Stab1_2_Cue.PC_LinkAttack_Opener_Stab1_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Opener/PC_LinkAttack_Opener_Stab2_Cue.PC_LinkAttack_Opener_Stab2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore2_Cue.PC_LinkAttack_Boss_Gore2_Cue",
    "/Game/Sound/Character/Skill/Link/Quadruped/PC_LinkAttack_Quadruped_Riser_Cue.PC_LinkAttack_Quadruped_Riser_Cue",
    "/Game/Sound/Character/Skill/Link/Quadruped/PC_LinkAttack_Quadruped_Gore_Cue.PC_LinkAttack_Quadruped_Gore_Cue",
    "/Game/Sound/Skill/Monster/SawShark/M_SawShark_skill_SAW_Blood_Cue.M_SawShark_skill_SAW_Blood_Cue",
    "/Game/Sound/Skill/Monster/Raven/M_Raven_Skill_Stab_Cue.M_Raven_Skill_Stab_Cue",
    "/Game/Sound/Skill/Monster/Raven/M_Raven_Skill_StabEnd_Cue.M_Raven_Skill_StabEnd_Cue",
    "/Game/Sound/Character/Skill/Link/Quadruped/PC_LinkAttack_Quadruped_Stab4_2_Cue.PC_LinkAttack_Quadruped_Stab4_2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Bassdrop3_Cue.PC_LinkAttack_Bassdrop3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Stab1_Cue.PC_LinkSkill_Raven_Stab1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Riser1_Cue.PC_LinkSkill_Raven_Riser1_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Stab2_Cue.PC_LinkSkill_Raven_Stab2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Clothwhoosh_Cue.PC_LinkSkill_Raven_Clothwhoosh_Cue",
    "/Game/Sound/Character/Skill/Link/P_Eve_LinkAttack_RiserLayer01.P_Eve_LinkAttack_RiserLayer01",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Riser3_Cue.PC_LinkSkill_Raven_Riser3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Raven/PC_LinkSkill_Raven_Kick_Cue.PC_LinkSkill_Raven_Kick_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Flesh_Stab1_Cue.PC_LinkAttack_Boss_Flesh_Stab1_Cue",
    "/Game/Sound/Character/Skill/Proto_WhooshSword_Mid_04.Proto_WhooshSword_Mid_04",
    "/Game/Sound/Character/Skill/Link/PC_LinkAttack_Common_Flesh_Stab3_Cue.PC_LinkAttack_Common_Flesh_Stab3_Cue",
    "/Game/Sound/Character/Hit/CPS_Monster_LinkAttack_03_Flesh_Cue.CPS_Monster_LinkAttack_03_Flesh_Cue",
    "/Game/Sound/Character/Hit/CPS_LinkAttack_Flesh_Impact_FX_Cue.CPS_LinkAttack_Flesh_Impact_FX_Cue",
    "/Game/Sound/Voice/Monster/SawShark/M_SawShark_vo_parry_Cue.M_SawShark_vo_parry_Cue",
    "/Game/Art/FX/Char/Common/Hit/Flesh/NS_Hit_Flesh_OnSword_01.NS_Hit_Flesh_OnSword_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_Kick_Cue.PC_LinkSkill_Scarlet_Kick_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Kick/NS_PC_KickTrail_01.NS_PC_KickTrail_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_riser1_Cue.PC_LinkSkill_Scarlet_riser1_Cue",
    "/Game/Art/FX/Char/Common/Hit/NS_Hit_Kick_01.NS_Hit_Kick_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_Parry_Cue.PC_LinkSkill_Scarlet_Parry_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_riser2_Cue.PC_LinkSkill_Scarlet_riser2_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_stab_Cue.PC_LinkSkill_Scarlet_stab_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/LInkSKill/PC_LinkSkill_Scarlet_bodyfall_Cue.PC_LinkSkill_Scarlet_bodyfall_Cue",
    "/Game/Sound/Voice/Monster/SkullJuggernaut/M_Juggernaut_vo_parry_Cue.M_Juggernaut_vo_parry_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Crawler/PC_LinkAttack_Crawler_Hit02_3_Cue.PC_LinkAttack_Crawler_Hit02_3_Cue",
    "/Game/Sound/Character/Skill/Link/PC_LinkAttack_Common_Flesh_Stab2_Cue.PC_LinkAttack_Common_Flesh_Stab2_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Gore_short_Cue.PC_LinkAttack_Boss_Gore_short_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Tachy/PC_LinkAttack_Tachy_Gore_Cue.PC_LinkAttack_Tachy_Gore_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/PC_LinkAttack_Boss_Metal_Stab3_Cue.PC_LinkAttack_Boss_Metal_Stab3_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/Tachy/PC_LinkAttack_Tachy_Jump_big_Cue.PC_LinkAttack_Tachy_Jump_big_Cue",
    "/Game/Sound/Motion/PC/PC_whoosh_BigMotion_1_Cue.PC_whoosh_BigMotion_1_Cue",
    "/Game/Sound/Character/Skill/SE_AddHitImpact_Low1.SE_AddHitImpact_Low1",
    "/Game/Sound/Character/Skill/Link/Boss/WeaponMaster/PC_LinkSkill_WeaponMaster_Spark_Cue.PC_LinkSkill_WeaponMaster_Spark_Cue",
    "/Game/Sound/Character/Hit/Machine/CPS_Monster_Machine_Heavy_Cue.CPS_Monster_Machine_Heavy_Cue",
    "/Game/Sound/Character/Skill/Link/Boss/WeaponMaster/PC_LinkSkill_WeaponMaster_Kick_Cue.PC_LinkSkill_WeaponMaster_Kick_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Swrod_atk_Cue.PC_Skill_Fusion_Swrod_atk_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/P_B_Eve_FusionAnimTrail_01.P_B_Eve_FusionAnimTrail_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_Eve_Fusion_Trail_01.NS_B_Eve_Fusion_Trail_01",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Air_StrongAttack1_E_1_Cue.P_Eve_Fusion_Air_StrongAttack1_E_1_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Whoosh_Big_Cue.P_Eve_Fusion_Whoosh_Big_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_TachyMode_Blink_01.NS_A_TachyMode_Blink_01",
    "/Game/Sound/Skill/Monster/Tachy/M_Tachy_skill_BassDrop_Cue.M_Tachy_skill_BassDrop_Cue",
    "/Game/Sound/Skill/Monster/Tachy/M_Tachy_Skill_Impact_normal_Cue.M_Tachy_Skill_Impact_normal_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Air_StrongAttack1_E_2_Cue.P_Eve_Fusion_Air_StrongAttack1_E_2_Cue",
    "/Game/Art/FX/Char/Monster/Tachy/NS_A_BlinkLightningGround.NS_A_BlinkLightningGround",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_Elder2_Stamp_01.NS_B_Elder2_Stamp_01",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Wing_M_Cue.PC_Skill_Fusion_Wing_M_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Air_StrongAttack1_S_1_Cue.P_Eve_Fusion_Air_StrongAttack1_S_1_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_DashAttack_Whoosh_Cue.PC_Skill_Fusion_DashAttack_Whoosh_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Wing_L_Cue.PC_Skill_Fusion_Wing_L_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Air_StrongAttack1_S_2_Cue.P_Eve_Fusion_Air_StrongAttack1_S_2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_skill_JustEvade_LightAttack_1_Cue.PC_skill_JustEvade_LightAttack_1_Cue",
    "/Game/Art/FX/Char/PC/Skill/Attack/NS_A_ParTrail_SwordThrustAtk_01.NS_A_ParTrail_SwordThrustAtk_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_BurstStance_LensFlare.NS_A_BurstStance_LensFlare",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_PC_FusionEvadeAtkStab_01.NS_PC_FusionEvadeAtkStab_01",
    "/Game/Sound/Skill/PC/Sword/PC_skill_JustEvade_LightAttack_2_Cue.PC_skill_JustEvade_LightAttack_2_Cue",
    "/Game/Sound/Character/Skill/EVE_SE_elec_spark_S_Cue.EVE_SE_elec_spark_S_Cue",
    "/Game/Art/FX/Char/PC/Skill/Attack/P_A_AnimTrail_JustEvadeAtk.P_A_AnimTrail_JustEvadeAtk",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_sep_1_Cue.PC_Skill_JustEvade_LightAttackCombo_sep_1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_1_Cue.PC_Skill_JustEvade_LightAttackCombo_1_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Swrod_S_Cue.PC_Skill_Fusion_Swrod_S_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_PC_FusionEvadeAtk_01.NS_PC_FusionEvadeAtk_01",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_sep_2_Cue.PC_Skill_JustEvade_LightAttackCombo_sep_2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_sep_3_Cue.PC_Skill_JustEvade_LightAttackCombo_sep_3_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_sep_4_Cue.PC_Skill_JustEvade_LightAttackCombo_sep_4_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_2_Cue.PC_Skill_JustEvade_LightAttackCombo_2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_3_Cue.PC_Skill_JustEvade_LightAttackCombo_3_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_Mesh_Trail_01.NS_B_Mesh_Trail_01",
    "/Game/Sound/Skill/PC/Sword/PC_skill_JustEvade_StrongAttack_2_Cue.PC_skill_JustEvade_StrongAttack_2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_StrongAttackCombo_1_Cue.PC_Skill_JustEvade_StrongAttackCombo_1_Cue",
    "/Game/Sound/Skill/PC/ChainStab/PC_Skill_ChainStab_Impact1_Cue.PC_Skill_ChainStab_Impact1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_StrongAttackCombo_2_Cue.PC_Skill_JustEvade_StrongAttackCombo_2_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Evade_Cue.PC_Skill_Fusion_Evade_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Signal_Cue.PC_Skill_Fusion_Signal_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_StrongAttackCombo_4_Cue.PC_Skill_JustEvade_StrongAttackCombo_4_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttack_1_Cue.PC_Skill_JustParry_LightAttack_1_Cue",
    "/Game/Sound/Skill/PC/Sword/P_Eve_Sword_JustParry_LightAttack1_Rush_cUE.P_Eve_Sword_JustParry_LightAttack1_Rush_cUE",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Swrod_L_Cue.PC_Skill_Fusion_Swrod_L_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo_Sample_L_Cue.PC_Skill_JustParry_LightAttackCombo_Sample_L_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo2_1_Cue.PC_Skill_JustParry_LightAttackCombo2_1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo_Attack_Cue.PC_Skill_JustParry_LightAttackCombo_Attack_Cue",
    "/Game/Art/FX/Char/PC/Skill/JustAddSkills/NS_A_AddAtk_1.NS_A_AddAtk_1",
    "/Game/Art/FX/Char/PC/Skill/JustAddSkills/NS_A_Disapear_02.NS_A_Disapear_02",
    "/Game/Art/FX/Char/PC/Common/SkillFX/MeshTrails/NS_A_MeshTrail_05.NS_A_MeshTrail_05",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Wind/NS_MeshWind_02.NS_MeshWind_02",
    "/Game/Art/FX/Char/PC/Skill/JustAddSkills/NS_A_HitScratchLines.NS_A_HitScratchLines",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo_Sample_R_Cue.PC_Skill_JustParry_LightAttackCombo_Sample_R_Cue",
    "/Game/Sound/SoundAsset/Attenuations/Character/PC_Skill_pan.PC_Skill_pan",
    "/Game/Sound/Skill/PC/ChainStab/PC_Skill_ChainStab_Impact3_Cue.PC_Skill_ChainStab_Impact3_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_impact_Cue.P_Eve_Fusion_Skill_impact_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/MeshTrails/NS_A_MeshTrail_06.NS_A_MeshTrail_06",
    "/Game/Art/FX/Char/PC/Skill/JustAddSkills/NS_A_Apear_02.NS_A_Apear_02",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttack_1_Cue.PC_Skill_JustParry_StrongAttack_1_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Signal_S_Cue.PC_Skill_Fusion_Signal_S_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttack_3_Cue.PC_Skill_JustParry_StrongAttack_3_Cue",
    "/Game/Art/FX/Char/PC/Skill/SpinAttack/NS_PC_MassSpinBlur_01.NS_PC_MassSpinBlur_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_Fusion_Electric_Charge_01.NS_A_Fusion_Electric_Charge_01",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_Cast_Cue.P_Eve_Fusion_Skill_Cast_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttackCombo_1_Cue.PC_Skill_JustParry_StrongAttackCombo_1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttackCombo_2_Cue.PC_Skill_JustParry_StrongAttackCombo_2_Cue",
    "/Game/Sound/Motion/PC/PC_bar_swing_2_Cue.PC_bar_swing_2_Cue",
    "/Game/Sound/Skill/PC/Tahcy/tachy_evade_cue.tachy_evade_cue",
    "/Game/Art/FX/Char/PC/Skill/Thrust/NS_PC_ThrustTrail_01.NS_PC_ThrustTrail_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_Fusion_Particles_1.NS_B_Fusion_Particles_1",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_FinishATK_Cast_Cue.PC_Skill_Tachy_FinishATK_Cast_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Wing_S_Cue.PC_Skill_Fusion_Wing_S_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Guard_S_Cue.PC_Skill_Fusion_Guard_S_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_Impact_Cue.PC_Skill_JustEvade_Impact_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_FusionEvadeParticle_01.NS_A_FusionEvadeParticle_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_FusionEvadeBody_01.NS_A_FusionEvadeBody_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_Fusion_Signal_Sword_01.NS_A_Fusion_Signal_Sword_01",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade3_Cue.PC_Skill_JustEvade3_Cue",
    "/Game/Sound/Skill/PC/Fusion/PC_Skill_Fusion_Swrod_FX_Cue.PC_Skill_Fusion_Swrod_FX_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_Eve_Fusion_LightTrail_01.NS_B_Eve_Fusion_LightTrail_01",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_Flash.NS_A_Flash",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ParrySlash1_Parry_Loop_Cue.P_Eve_Fusion_Skill_ParrySlash1_Parry_Loop_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ParrySlash1_Parry_Start_Cue.P_Eve_Fusion_Skill_ParrySlash1_Parry_Start_Cue",
    "/Game/Sound/Skill/PC/Tahcy/eve_skill_tachyParrySlash_Cue.eve_skill_tachyParrySlash_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_ParryMode.NS_A_ParryMode",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_Parry_E_Cue.PC_Skill_Tachy_ParrySlash1_Parry_E_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ScrewAttack1_1_Cue.P_Eve_Fusion_Skill_ScrewAttack1_1_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ScrewAttack1_3_Cue.P_Eve_Fusion_Skill_ScrewAttack1_3_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ScrewAttack1_2_Cue.P_Eve_Fusion_Skill_ScrewAttack1_2_Cue",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ScrewAttack1_4_Cue.P_Eve_Fusion_Skill_ScrewAttack1_4_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Wind/NS_PC_SpinTrail_01_Tr.NS_PC_SpinTrail_01_Tr",
    "/Game/Sound/Skill/PC/Fusion/P_Eve_Fusion_Skill_ScrewAttack1_5_Cue.P_Eve_Fusion_Skill_ScrewAttack1_5_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_A_ScrewAtk_1.NS_A_ScrewAtk_1",
    "/Game/Sound/Character/SE/PC_SE_ExtraSprint_Begin_Cue.PC_SE_ExtraSprint_Begin_Cue",
    "/Game/Art/FX/Char/PC/Skill/Thrust/NS_PC_Thrust_01.NS_PC_Thrust_01",
    "/Game/Sound/Character/SE/PC_SE_ExtraSprint_Loop_Cue.PC_SE_ExtraSprint_Loop_Cue",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_Fusion_Buff_1.NS_Fusion_Buff_1",
    "/Game/Art/FX/Char/PC/Common/FusionMode/NS_B_FusionModeWeapon_01.NS_B_FusionModeWeapon_01",
    "/Game/Art/FX/Char/PC/Common/FusionMode/P_B_Eve_FusionMode_AnimTrail_01.P_B_Eve_FusionMode_AnimTrail_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/P_Eve_GunNikke_Evade_Cue.P_Eve_GunNikke_Evade_Cue",
    "/Game/DLC_2/Art/FX/MiniGame/NS_A_NikkeEvade.NS_A_NikkeEvade",
    "/Game/Art/FX/Char/Common/Impact/Loop/NS_Loop_Default_S_01.NS_Loop_Default_S_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/GUN/P_Eve_GunNikke_ShootSlug_Cue.P_Eve_GunNikke_ShootSlug_Cue",
    "/Game/DLC_2/Art/FX/MiniGame/NS_A_BulletDrop.NS_A_BulletDrop",
    "/Game/DLC_2/Art/FX/MiniGame/NS_A_NikkeGunFire.NS_A_NikkeGunFire",
    "/Game/DLC_2/Sound/SFX_D2/PC/GUN/P_Eve_GunNikke_ShootSlug2_Cue.P_Eve_GunNikke_ShootSlug2_Cue",
    "/Game/DLC_2/Art/FX/MiniGame/NS_A_NikkeGunBurstFire.NS_A_NikkeGunBurstFire",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootExplosive_CueCue.P_Eve_Gun_ShootExplosive_CueCue",
    "/Game/Sound/Motion/Common/sfx_gun_noammo_Cue.sfx_gun_noammo_Cue",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootGorgon_Charge.P_Eve_Gun_ShootGorgon_Charge",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootGorgon_ChargeEnd.P_Eve_Gun_ShootGorgon_ChargeEnd",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootGorgon_Cancel1.P_Eve_Gun_ShootGorgon_Cancel1",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootGorgon_Cancel2_cue.P_Eve_Gun_ShootGorgon_Cancel2_cue",
    "/Game/Sound/Skill/PC/Gun/Missile/P_Eve_Gun_ShootMissile1_Cancel_Cue.P_Eve_Gun_ShootMissile1_Cancel_Cue",
    "/Game/Sound/Skill/PC/Gun/Missile/P_Eve_Gun_ShootMissile1_E_Cue.P_Eve_Gun_ShootMissile1_E_Cue",
    "/Game/Art/FX/Char/PC/Skill/Gun/NS_A_GunProhectile_Fire_Normal.NS_A_GunProhectile_Fire_Normal",
    "/Game/Sound/Skill/PC/Gun/Drone_Gun_Missile_Change_Cue.Drone_Gun_Missile_Change_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_Cancel_Cue.Drone_Gun_ShootRailgun1_Cancel_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/P_Eve_Gun_ShootRailgun1_E_Cue.P_Eve_Gun_ShootRailgun1_E_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_L1_Cue.Drone_Gun_ShootRailgun1_L1_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_L2_Cue.Drone_Gun_ShootRailgun1_L2_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_L3_Cue.Drone_Gun_ShootRailgun1_L3_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_L4_Cue.Drone_Gun_ShootRailgun1_L4_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S1_Shot_Cue.Drone_Gun_ShootRailgun1_S1_Shot_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S1_Cue.Drone_Gun_ShootRailgun1_S1_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S2_Shot_Cue.Drone_Gun_ShootRailgun1_S2_Shot_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S2_Cue.Drone_Gun_ShootRailgun1_S2_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S3_Shot_Cue.Drone_Gun_ShootRailgun1_S3_Shot_Cue",
    "/Game/Sound/Skill/PC/Gun/RailGun/Drone_Gun_ShootRailgun1_S3_Cue.Drone_Gun_ShootRailgun1_S3_Cue",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootScatterSlug_Cue.P_Eve_Gun_ShootScatterSlug_Cue",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootShockSlug_Cue.P_Eve_Gun_ShootShockSlug_Cue",
    "/Game/Sound/Skill/PC/Gun/P_Eve_Gun_ShootSlug_Cue.P_Eve_Gun_ShootSlug_Cue",
    "/Game/Sound/Skill/PC/Evade/PC_Evade_Jump_Cue.PC_Evade_Jump_Cue",
    "/Game/Art/FX/Char/PC/Skill/Thrust/NS_PC_AirDash_01.NS_PC_AirDash_01",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_E_FX_Cue.PC_Skill_Air_GuardBreak_E_FX_Cue",
    "/Game/Art/FX/Char/PC/Skill/ShieldBreakKick/NS_A_KickCharge.NS_A_KickCharge",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Lightning/NS_A_LightningForce.NS_A_LightningForce",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_fall_Cue.PC_Skill_Air_GuardBreak_fall_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_E_fall_FX_Cue.PC_Skill_Air_GuardBreak_E_fall_FX_Cue",
    "/Game/Art/FX/Char/PC/Skill/ShieldBreakKick/NS_A_ChargeKickTrail.NS_A_ChargeKickTrail",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Kick/NS_PC_KickTrail_02.NS_PC_KickTrail_02",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_S_Cue.PC_Skill_Air_GuardBreak_S_Cue",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstSkill_Signal_Cue.PC_Skill_BurstSkill_Signal_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_S_fx_Cue.PC_Skill_Air_GuardBreak_S_fx_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_GuardBreak_L_Cue.PC_Skill_Air_GuardBreak_L_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_RollingAttack_E_Cue.PC_Skill_Air_RollingAttack_E_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_RollingAttack_L_Cue.PC_Skill_Air_RollingAttack_L_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Wind/NS_MeshWind_01.NS_MeshWind_01",
    "/Game/Art/FX/Char/PC/Skill/Attack/NS_A_ParTrail_SwordDefaultAtk_01.NS_A_ParTrail_SwordDefaultAtk_01",
    "/Game/Sound/Character/Skill/Sword_Finish_Attack_2.Sword_Finish_Attack_2",
    "/Game/Sound/Character/Skill/SE_Sword_swish_X2_01_Cue.SE_Sword_swish_X2_01_Cue",
    "/Game/Sound/Skill/PC/AIR/PC_Skill_Air_RollingAttack_S_Cue.PC_Skill_Air_RollingAttack_S_Cue",
    "/Game/Art/FX/Char/PC/Skill/ChainStab/NS_PC_ChainStab_01.NS_PC_ChainStab_01",
    "/Game/Sound/Skill/PC/ChainStab/PC_Skill_ChainStab_Impact2_Cue.PC_Skill_ChainStab_Impact2_Cue",
    "/Game/Sound/Skill/PC/ChainStab/EX/PC_Skill_EX_ChainStab_whoosh_Cue.PC_Skill_EX_ChainStab_whoosh_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/PC_Skill_ShieldBreak_Atk1_Cue.PC_Skill_ShieldBreak_Atk1_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Signal_Sword.NS_A_Weapon_Signal_Sword",
    "/Game/Sound/Skill/PC/Charge/PC_BetaSkill_Signal_Cue.PC_BetaSkill_Signal_Cue",
    "/Game/Sound/Skill/PC/ChainStab/PC_Skill_ChainStab_Combo_Cue.PC_Skill_ChainStab_Combo_Cue",
    "/Game/Art/FX/Char/PC/Skill/ChainStab/NS_PC_ChainStab_02.NS_PC_ChainStab_02",
    "/Game/Sound/Skill/PC/ChainStab/EX/PC_Skill_ChainStab_EX_riser_Cue.PC_Skill_ChainStab_EX_riser_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_ChargeSignal.NS_A_Weapon_ChargeSignal",
    "/Game/Sound/Skill/PC/ChainStab/EX/PC_Skill_ChainStab_EX_Combo_Cue.PC_Skill_ChainStab_EX_Combo_Cue",
    "/Game/Art/FX/Char/PC/Skill/ChainStab/NS_PC_ChainStab_01_EX.NS_PC_ChainStab_01_EX",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeWhoosh_Cue.PC_Skill_ChargeWhoosh_Cue",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeSlash_Cue.PC_Skill_ChargeSlash_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/MeshTrails/NS_A_MeshTrail_03.NS_A_MeshTrail_03",
    "/Game/Art/FX/Char/PC/Skill/ChargeSlash/NS_ChargeSlash_MeshTrail_02.NS_ChargeSlash_MeshTrail_02",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeStart_Cue.PC_Skill_ChargeStart_Cue",
    "/Game/Art/FX/Char/PC/Skill/ChargeSlash/NS_A_ChargeStart.NS_A_ChargeStart",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeSlash_fx_Cue.PC_Skill_ChargeSlash_fx_Cue",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargePoint_1_Cue.PC_Skill_ChargePoint_1_Cue",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargePoint_2_Cue.PC_Skill_ChargePoint_2_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_ChargeUp.NS_A_Weapon_ChargeUp",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeSlash_long_Cue.PC_Skill_ChargeSlash_long_Cue",
    "/Game/Art/FX/Char/PC/Skill/ChargeSlash/NS_ChargeSlash_MeshTrail_01.NS_ChargeSlash_MeshTrail_01",
    "/Game/Sound/Skill/PC/Common_Whoosh/PC_Skill_Whoosh_Sharp_S2_Cue.PC_Skill_Whoosh_Sharp_S2_Cue",
    "/Game/Sound/Skill/PC/Charge/EX/PC_Skill_EX_ChargeSlash_Impact_Cue.PC_Skill_EX_ChargeSlash_Impact_Cue",
    "/Game/Sound/Skill/PC/Charge/EX/PC_Skill_EX_ChargeSlash_Atk1_Cue.PC_Skill_EX_ChargeSlash_Atk1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_skill_StrongAttack10_1_Cue.PC_skill_StrongAttack10_1_Cue",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeCombo_Cue.PC_Skill_ChargeCombo_Cue",
    "/Game/Sound/Skill/PC/Charge/SE_energy_spark_Cue.SE_energy_spark_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Electric_Charge_01.NS_A_Weapon_Electric_Charge_01",
    "/Game/Sound/Skill/PC/Charge/PC_Skill_ChargeSlash_Combo_Cue.PC_Skill_ChargeSlash_Combo_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/PC_Skill_ShieldBreak_Start_Cue.PC_Skill_ShieldBreak_Start_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/PC_Skill_ShieldBreak_Loop_Cue.PC_Skill_ShieldBreak_Loop_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/PC_Skill_ChargePoint_2_Cue.PC_Skill_ChargePoint_2_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/EX/PC_Skill_EX_ShieldBreak_Combo_Whoosh_Cue.PC_Skill_EX_ShieldBreak_Combo_Whoosh_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/EX/PC_Skill_EX_ShieldBreak_Combo_Atk_Cue.PC_Skill_EX_ShieldBreak_Combo_Atk_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/PC_Skill_ShieldBreak_Atk2_Cue.PC_Skill_ShieldBreak_Atk2_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Burst_01.NS_A_Weapon_Burst_01",
    "/Game/Sound/Skill/PC/SwordAura/PC_Skill_SwordAura_Cue.PC_Skill_SwordAura_Cue",
    "/Game/Art/FX/Char/PC/Skill/SwordAura/P_A_AnimTrail_Sword_Aura_Blue.P_A_AnimTrail_Sword_Aura_Blue",
    "/Game/Art/FX/Char/PC/Skill/SwordAura/NS_A_SwordAura_Fire_Blue_1.NS_A_SwordAura_Fire_Blue_1",
    "/Game/Sound/Skill/PC/SwordAura/PC_Skill_SwordAura2_Cue.PC_Skill_SwordAura2_Cue",
    "/Game/Art/FX/Char/PC/Skill/SwordAura/NS_A_SwordAura_Fire_Blue.NS_A_SwordAura_Fire_Blue",
    "/Game/Sound/Skill/PC/SwordAura/EX/PC_Skill_EX_SwordAura2_Cue.PC_Skill_EX_SwordAura2_Cue",
    "/Game/Sound/Skill/PC/SwordAura/PC_Skill_SwordAura_Combo_Cue.PC_Skill_SwordAura_Combo_Cue",
    "/Game/Sound/Character/SE/EVE_bodyfall_common_01_Cue.EVE_bodyfall_common_01_Cue",
    "/Game/Sound/SoundAsset/Attenuations/Character/PC_Skill.PC_Skill",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstFinishAttack_Riser_Cue.PC_Skill_BurstFinishAttack_Riser_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_A_WeaponFX_SwordFlame_01.NS_A_WeaponFX_SwordFlame_01",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/P_A_AnimTrail_Sword_ExStance_01_01.P_A_AnimTrail_Sword_ExStance_01_01",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstSpinAttack_1_Cue.PC_Skill_BurstSpinAttack_1_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_A_BurstStance_LensFlare.NS_A_BurstStance_LensFlare",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstFinishAttack_Impact_Cue.PC_Skill_BurstFinishAttack_Impact_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_A_PCBurstFinishImpact_Light.NS_A_PCBurstFinishImpact_Light",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_C_PCBurstAir_Ele_End_01.NS_C_PCBurstAir_Ele_End_01",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstFinishAttack_Spark_long_Cue.PC_Skill_BurstFinishAttack_Spark_long_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_A_PCBurstFinishImpact_Mid.NS_A_PCBurstFinishImpact_Mid",
    "/Game/Art/FX/Char/PC/Common/SkillFX/Lightning/NS_A_LightningForce_radial.NS_A_LightningForce_radial",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/NS_A_PCBurstFinishImpact_Heavy.NS_A_PCBurstFinishImpact_Heavy",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Sword_Cue.PC_Skill_MassiveATK_Sword_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Riser3_Cue.PC_Skill_MassiveATK_Riser3_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Riser_Cue.PC_Skill_MassiveATK_Riser_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Catch_Cue.PC_Skill_MassiveATK_Catch_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_BurstChargeBody_01.NS_A_BurstChargeBody_01",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_1_03_Cue.PC_Skill_MassiveATK_main_1_03_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_Disapear_01.NS_A_Disapear_01",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_1_Cue.PC_Skill_MassiveATK_main_1_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Impact_2_Cue.PC_Skill_MassiveATK_Impact_2_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_1_02_Cue.PC_Skill_MassiveATK_main_1_02_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_Impact_1_Cue.PC_Skill_MassiveATK_Impact_1_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_MassiveSwing.NS_A_MassiveSwing",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_MassiveAtk_Scratch_1.NS_A_MassiveAtk_Scratch_1",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_2_Cue.PC_Skill_MassiveATK_main_2_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_LastWhoosh_Cue.PC_Skill_MassiveATK_LastWhoosh_Cue",
    "/Game/Art/FX/Char/PC/Skill/Attack/P_A_AnimTrail_SwordStrongAtk_01.P_A_AnimTrail_SwordStrongAtk_01",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_3_Cue.PC_Skill_MassiveATK_main_3_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_4_Cue.PC_Skill_MassiveATK_main_4_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_impact_Cue.PC_Skill_MassiveATK_main_impact_Cue",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_Glass_Cue.PC_Skill_MassiveATK_main_Glass_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_Apear_01.NS_A_Apear_01",
    "/Game/Sound/Skill/PC/Burst/Massive/PC_Skill_MassiveATK_main_tail_Cue.PC_Skill_MassiveATK_main_tail_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_Flash.NS_A_Flash",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_Burst_MeleeCombatBuff1_1_Cue.PC_Skill_Burst_MeleeCombatBuff1_1_Cue",
    "/Game/Art/FX/Char/PC/Skill/Buff/NS_A_meleeBuff_Start.NS_A_meleeBuff_Start",
    "/Game/Art/FX/Char/PC/Skill/Buff/NS_A_meleeBuff_Start_Flare.NS_A_meleeBuff_Start_Flare",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_WeaponFX_SwordFlame_01.NS_A_WeaponFX_SwordFlame_01",
    "/Game/Art/FX/Char/PC/Skill/Buff/NS_PC_meleeBuff_1.NS_PC_meleeBuff_1",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/P_A_AnimTrail_Sword_ExStance_01_02.P_A_AnimTrail_Sword_ExStance_01_02",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttack_2_Cue.PC_Skill_JustParry_StrongAttack_2_Cue",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstSpinAttack_2_Cue.PC_Skill_BurstSpinAttack_2_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstStance/P_A_AnimTrail_Sword_ExStance_01_04.P_A_AnimTrail_Sword_ExStance_01_04",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_BurstSpinAttack_Ribbon.NS_A_BurstSpinAttack_Ribbon",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstSpinAttack_3_Cue.PC_Skill_BurstSpinAttack_3_Cue",
    "/Game/Art/FX/Char/PC/Skill/BurstSkills/NS_A_BurstSpinAttack.NS_A_BurstSpinAttack",
    "/Game/Sound/Skill/PC/Burst/PC_Skill_BurstSpinAttack_4_Cue.PC_Skill_BurstSpinAttack_4_Cue",
    "/Game/Sound/Motion/PC/PC_Foley_Jump_whoosh2_Cue.PC_Foley_Jump_whoosh2_Cue",
    "/Game/Sound/Character/SE/Move_Whoosh_cloth_01_Cue.Move_Whoosh_cloth_01_Cue",
    "/Game/Sound/Character/Skill/EVE_Skill_start_03_Cue.EVE_Skill_start_03_Cue",
    "/Game/Sound/Character/Skill/Proto_Sword_Strongattack_02.Proto_Sword_Strongattack_02",
    "/Game/Sound/Character/Skill/SE_Sword_Whoosh_01_Cue.SE_Sword_Whoosh_01_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Signal_Sword_2.NS_A_Weapon_Signal_Sword_2",
    "/Game/Art/FX/Char/PC/Skill/EvadeParryChainAttack/NS_PC_EvadeAtkStab_01.NS_PC_EvadeAtkStab_01",
    "/Game/Art/FX/Char/PC/Skill/EvadeParryChainAttack/NS_PC_EvadeAtkStab_03.NS_PC_EvadeAtkStab_03",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_LightAttackCombo_last_Cue.PC_Skill_JustEvade_LightAttackCombo_last_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_LightningForce.NS_A_LightningForce",
    "/Game/Sound/Skill/PC/Sword/PC_skill_JustEvade_StrongAttack_1_Cue.PC_skill_JustEvade_StrongAttack_1_Cue",
    "/Game/Art/FX/Char/PC/Common/SkillFX/MeshTrails/NS_A_MeshTrail_04.NS_A_MeshTrail_04",
    "/Game/Sound/Skill/PC/Sword/PC_skill_JustEvade_StrongAttack_3_Cue.PC_skill_JustEvade_StrongAttack_3_Cue",
    "/Game/Sound/Character/Skill/Swing_sword_Short_01_Cue.Swing_sword_Short_01_Cue",
    "/Game/Art/FX/Char/PC/Skill/Attack/NS_A_ParTrail_SwordThrustAtk_02.NS_A_ParTrail_SwordThrustAtk_02",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustEvade_StrongAttackCombo_signal_Cue.PC_Skill_JustEvade_StrongAttackCombo_signal_Cue",
    "/Game/Sound/Character/SE/SE_fast_whoosh_00_Cue.SE_fast_whoosh_00_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttack_2_Cue.PC_Skill_JustParry_LightAttack_2_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_LightAttackCombo2_2_Cue.PC_Skill_JustParry_LightAttackCombo2_2_Cue",
    "/Game/Sound/Character/Skill/Proto_Sword_Strongattack_02_Cue.Proto_Sword_Strongattack_02_Cue",
    "/Game/Sound/Character/Skill/EVE_SE_elec_spark_Cue.EVE_SE_elec_spark_Cue",
    "/Game/Sound/Skill/Monster/VipGuard/M_VipGuard_WhooshSword_Mid_04_Cue.M_VipGuard_WhooshSword_Mid_04_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttackCombo_Riser_Cue.PC_Skill_JustParry_StrongAttackCombo_Riser_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JustParry_StrongAttackCombo_Layer_Cue.PC_Skill_JustParry_StrongAttackCombo_Layer_Cue",
    "/Game/Sound/Character/Skill/SE_Sword_Stab_01_Cue.SE_Sword_Stab_01_Cue",
    "/Game/Sound/Skill/PC/Common_Whoosh/PC_Skill_Whoosh_Sharp_S_Cue.PC_Skill_Whoosh_Sharp_S_Cue",
    "/Game/Sound/Character/Skill/Swing_sword_Short_07.Swing_sword_Short_07",
    "/Game/Sound/Character/Skill/SE_Sword_swing_long_00_Cue.SE_Sword_swing_long_00_Cue",
    "/Game/Sound/Character/Skill/Proto_WhooshSword_Mid_01.Proto_WhooshSword_Mid_01",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_JuestEvade_whoosh_Cue.PC_Skill_JuestEvade_whoosh_Cue",
    "/Game/Sound/Skill/PC/ShieldBreak/Proto_Whoosh_Skills_01.Proto_Whoosh_Skills_01",
    "/Game/Sound/Character/Skill/Swing_sword_Mid_01_Cue.Swing_sword_Mid_01_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_sword_finishattack_1_Cue.PC_Skill_sword_finishattack_1_Cue",
    "/Game/Sound/Character/Skill/Proto_Whoosh_Skills_02_Cue.Proto_Whoosh_Skills_02_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_FlashBehindAttack_E_1_Cue.PC_Skill_FlashBehindAttack_E_1_Cue",
    "/Game/Art/FX/Char/PC/Skill/Blink/NS_B_BlinkRefraction_02.NS_B_BlinkRefraction_02",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_FlashBehindAttack_E_2_Cue.PC_Skill_FlashBehindAttack_E_2_Cue",
    "/Game/Sound/Character/Skill/PC_Electric_Whoosh_Cue.PC_Electric_Whoosh_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_FlashBehindAttack_S_Cue.PC_Skill_FlashBehindAttack_S_Cue",
    "/Game/Art/FX/Char/PC/Skill/Blink/NS_B_BlinkRefraction_01.NS_B_BlinkRefraction_01",
    "/Game/Art/FX/Char/Monster/Common/Signal/NS_A_FlashSet.NS_A_FlashSet",
    "/Game/Sound/Character/Skill/Proto_Whoosh_Skills_03.Proto_Whoosh_Skills_03",
    "/Game/Sound/Character/Skill/EVE_SE_SwishSofft.EVE_SE_SwishSofft",
    "/Game/Art/FX/Char/PC/Skill/Evade/NS_A_EvadeParticle_02.NS_A_EvadeParticle_02",
    "/Game/Art/FX/Char/PC/Skill/Evade/NS_A_EvadeBody_01.NS_A_EvadeBody_01",
    "/Game/Art/FX/Char/PC/Common/SkillFX/MeshTrails/NS_A_MeshTrail_01.NS_A_MeshTrail_01",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_swish2_Cue.PC_Skill_MoveBackAttack_swish2_Cue",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_swish3_Cue.PC_Skill_MoveBackAttack_swish3_Cue",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_E_Cue.PC_Skill_MoveBackAttack_E_Cue",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_bassdrop_Cue.PC_Skill_MoveBackAttack_bassdrop_Cue",
    "/Game/Sound/Character/Skill/P_Eve_Sword_Normal_MoveBackAttack1_E_02_Cue.P_Eve_Sword_Normal_MoveBackAttack1_E_02_Cue",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_S_01_Cue.PC_Skill_MoveBackAttack_S_01_Cue",
    "/Game/Sound/Skill/PC/MoveBackAttack/PC_Skill_MoveBackAttack_swish_Cue.PC_Skill_MoveBackAttack_swish_Cue",
    "/Game/Art/FX/Char/Monster/Common/Signal/NS_A_FlashSet_2.NS_A_FlashSet_2",
    "/Game/Sound/Character/SE/EVE_SE_Shing01.EVE_SE_Shing01",
    "/Game/Sound/Skill/PC/Sword/PC_skill_StrongAttack10_3_Cue.PC_skill_StrongAttack10_3_Cue",
    "/Game/Sound/Character/SE/SE_sword_sheathe_00_Cue.SE_sword_sheathe_00_Cue",
    "/Game/Sound/Character/Skill/EVE_magic_spark_explo_03_Cue.EVE_magic_spark_explo_03_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_skill_StrongAttack10_2_Cue.PC_skill_StrongAttack10_2_Cue",
    "/Game/Sound/Character/Skill/Proto_Sword_Strongattack_01.Proto_Sword_Strongattack_01",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_Sword_Normal_StrongAttack3_Whoosh_Cue.PC_Skill_Sword_Normal_StrongAttack3_Whoosh_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_Skill_Sword_Normal_StrongAttack8_Whoosh_Cue.PC_Skill_Sword_Normal_StrongAttack8_Whoosh_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_skill_StrongAttack8_1_Cue.PC_skill_StrongAttack8_1_Cue",
    "/Game/Sound/Skill/PC/Sword/PC_skill_StrongAttack8_2_Cue.PC_skill_StrongAttack8_2_Cue",
    "/Game/Sound/Character/Skill/SE_Sword_swing_mid_00_Cue.SE_Sword_swing_mid_00_Cue",
    "/Game/Sound/Character/Skill/Proto_Sword_Air_Strongattack.Proto_Sword_Air_Strongattack",
    "/Game/Art/FX/Enviroment/Water/PlaneWater/NS_A_WaterInBubble_01.NS_A_WaterInBubble_01",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_E_Protector_Cue.PC_Skill_Tachy_E_Protector_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyModeEnd.NS_A_TachyModeEnd",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyModeEndExplosion.NS_A_TachyModeEndExplosion",
    "/Game/Art/FX/Char/PC/Skill/FusionTachy/NS_A_FusionTachyModeEnd_Wing.NS_A_FusionTachyModeEnd_Wing",
    "/Game/Sound/Skill/PC/Tahcy/Fusion_ver/PC_Skill_Tachy_Fusion_S_Cue.PC_Skill_Tachy_Fusion_S_Cue",
    "/Game/Sound/Skill/PC/Tahcy/Fusion_ver/PC_Skill_Tachy_Fusion_S_Impact_Cue.PC_Skill_Tachy_Fusion_S_Impact_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_C_TachyModeTrail_01.NS_C_TachyModeTrail_01",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyModeWeapon.NS_A_TachyModeWeapon",
    "/Game/Art/FX/Char/PC/Common/ExMode/P_A_AnimTrail_Sword_TachyMode.P_A_AnimTrail_Sword_TachyMode",
    "/Game/Art/FX/Char/PC/Common/ExMode/P_A_AnimTrail_Sword_TachyMode_Impact.P_A_AnimTrail_Sword_TachyMode_Impact",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Sword_atk_Cue.PC_Skill_Tachy_Sword_atk_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Sword_Big_02_Cue.PC_Skill_Tachy_Sword_Big_02_Cue",
    "/Game/Art/FX/Char/Monster/Tachy/NS_ChargeSlash_LightningForce.NS_ChargeSlash_LightningForce",
    "/Game/Art/FX/Char/Monster/Tachy/NS_A_BlinkLightning.NS_A_BlinkLightning",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Stamp_impact_1_Cue.PC_Skill_Tachy_Stamp_impact_1_Cue",
    "/Game/Art/FX/Char/Monster/Tachy/NS_C_Tachy_Impact_01.NS_C_Tachy_Impact_01",
    "/Game/Sound/Skill/Monster/Tachy/M_Tachy_skill_Electric_FX_Cue.M_Tachy_skill_Electric_FX_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Appear_whoosh_Cue.PC_Skill_Tachy_Appear_whoosh_Cue",
    "/Game/Sound/Skill/Monster/Tachy/M_Tachy_skill_Blink_1_Cue.M_Tachy_skill_Blink_1_Cue",
    "/Game/Sound/Skill/PC/Tahcy/eve_skill_tachyEnd_Cue.eve_skill_tachyEnd_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyModeEnd_Wing.NS_A_TachyModeEnd_Wing",
    "/Game/Sound/Skill/PC/Tahcy/PC_tachy_swish_xs_cue.PC_tachy_swish_xs_cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_tachy_swish_L1_cue1.PC_tachy_swish_L1_cue1",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Sword_Big_Cue.PC_Skill_Tachy_Sword_Big_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_tachy_swish_M1_cue1.PC_tachy_swish_M1_cue1",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyMode_Impact_1.NS_A_TachyMode_Impact_1",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Sharp_Cue.PC_Skill_Tachy_Sharp_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyMode_Blink.NS_A_TachyMode_Blink",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_FX_Fire_Cue.PC_Skill_Tachy_FX_Fire_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_Strong_ParTrail_01.NS_A_Strong_ParTrail_01",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Impact_Big_Cue.PC_Skill_Tachy_Impact_Big_Cue",
    "/Game/Sound/Skill/Monster/Tachy/M_Tachy_skill_Blink_2_Cue.M_Tachy_skill_Blink_2_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_TachyMode_Impact_2.NS_A_TachyMode_Impact_2",
    "/Game/Sound/Skill/PC/Tahcy/tachy_swish_L1_cue.tachy_swish_L1_cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_Sword_fire_Cue.PC_Skill_Tachy_Sword_fire_Cue",
    "/Game/Sound/Effect/magic_energy_spark_01_Cue.magic_energy_spark_01_Cue",
    "/Game/Sound/Skill/PC/Tahcy/eve_skill_tachySword_02_Cue.eve_skill_tachySword_02_Cue",
    "/Game/Sound/Skill/PC/Tahcy/tachy_move_Cue.tachy_move_Cue",
    "/Game/Sound/Skill/PC/Tahcy/tachy_battle_end_Cue.tachy_battle_end_Cue",
    "/Game/Sound/Skill/PC/Tahcy/tachy_guard_Cue.tachy_guard_Cue",
    "/Game/Sound/Skill/PC/Tahcy/eve_skill_tachyStart_Cue.eve_skill_tachyStart_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_1_Cue.PC_Skill_Scarlet_1_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_Sword1_Cue.PC_Skill_Scarlet_Sword1_Cue",
    "/Game/DLC_2/Art/FX/EVE/NS_AOnFocusEVE.NS_AOnFocusEVE",
    "/Game/DLC_2/Art/FX/EVE/NS_A_Weapon_Electric_01.NS_A_Weapon_Electric_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_2_Cue.PC_Skill_Scarlet_2_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_3_Cue.PC_Skill_Scarlet_3_Cue",
    "/Game/DLC_2/Art/FX/Scarlet/NS_D_Scarlet_Signal_02.NS_D_Scarlet_Signal_02",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_4_Cue.PC_Skill_Scarlet_4_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_5_Cue.PC_Skill_Scarlet_5_Cue",
    "/Game/DLC_2/Art/FX/EVE/NS_A_Blink.NS_A_Blink",
    "/Game/DLC_2/Art/FX/EVE/NS_A_MassiveSwing.NS_A_MassiveSwing",
    "/Game/DLC_2/Art/FX/EVE/NS_A_MassiveAtk_Scratch_1.NS_A_MassiveAtk_Scratch_1",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_6_Cue.PC_Skill_Scarlet_6_Cue",
    "/Game/DLC_2/Art/FX/EVE/NS_A_AfterLeafDrop.NS_A_AfterLeafDrop",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_7_Cue.PC_Skill_Scarlet_7_Cue",
    "/Game/DLC_2/Art/FX/Scarlet/NS_A_BlinkTrails.NS_A_BlinkTrails",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_8_Cue.PC_Skill_Scarlet_8_Cue",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_9_Cue.PC_Skill_Scarlet_9_Cue",
    "/Game/DLC_2/Art/FX/EVE/NS_A_EndSignal_01.NS_A_EndSignal_01",
    "/Game/DLC_2/Sound/SFX_D2/PC/TachyMode_Scarlet/PC_Skill_Scarlet_Sword2_Cue.PC_Skill_Scarlet_Sword2_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_Parry_Cast_2_Cue.PC_Skill_Tachy_ParrySlash1_Parry_Cast_2_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_Parry_Cast_Cue.PC_Skill_Tachy_ParrySlash1_Parry_Cast_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_impact_Cue.PC_Skill_Tachy_ParrySlash1_impact_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ScrewAttack_Sword_3_Cue.PC_Skill_Tachy_ScrewAttack_Sword_3_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_Parry_Loop_Cue.PC_Skill_Tachy_ParrySlash1_Parry_Loop_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ParrySlash1_Parry_S_Cue.PC_Skill_Tachy_ParrySlash1_Parry_S_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ScrewAttack_Sword_1_Cue.PC_Skill_Tachy_ScrewAttack_Sword_1_Cue",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ScrewAttack_Fire_Cue.PC_Skill_Tachy_ScrewAttack_Fire_Cue",
    "/Game/Art/FX/Char/PC/Common/ExMode/NS_A_ScrewAtk_1.NS_A_ScrewAtk_1",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ScrewAttack_Tail_Cue.PC_Skill_Tachy_ScrewAttack_Tail_Cue",
    "/Game/Art/FX/Char/PC/Skill/SwordAura/NS_A_SwordAura_Fire_Tachy.NS_A_SwordAura_Fire_Tachy",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_Tachy_ScrewAttack_Fire_low_Cue.PC_Skill_Tachy_ScrewAttack_Fire_low_Cue",
    "/Game/Art/FX/Enviroment/Studio/NS_LockedClothUI.NS_LockedClothUI",
    "/Game/Sound/Character/SE/EVE_PC_SwordMechanismOpen_Cue.EVE_PC_SwordMechanismOpen_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_FastDraw_01.NS_A_Weapon_FastDraw_01",
    "/Game/Sound/Character/SE/EVE_PC_SwordMechanismClose_Cue.EVE_PC_SwordMechanismClose_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Fold_02.NS_A_Weapon_Fold_02",
    "/Game/Sound/Character/SE/Eve_FoldSword_NonTail_Cue.Eve_FoldSword_NonTail_Cue",
    "/Game/Art/FX/Char/PC/WeaponFX/NS_A_Weapon_Fold_NonPonyTail.NS_A_Weapon_Fold_NonPonyTail",
    "/Game/Sound/Skill/PC/Tahcy/PC_Skill_TachyMode_WeaponEnd_Cue.PC_Skill_TachyMode_WeaponEnd_Cue",
};

inline constexpr const char *kShowSockets[] = {
    "",
    "Weapon",
    "Bip001-R-Hand",
    "Bip001-Spine",
    "FX_Weapon_Core",
    "FX_CenterofMass",
    "SC_AssistWeapon",
    "FX_Mark_01",
    "Bip001-L-Hand",
    "FX_Fire",
    "Bip001-Prop2",
    "FX_Hand_L",
    "Bip001-Prop1",
    "FX_Prop",
    "RootSocket",
    "0",
    "FX_Trail_Begin",
    "FX_Trail_End",
    "FX_Albow_R",
    "FX_head",
    "Bip001-Head",
    "FX_WeaponFX_Begin",
    "FX_Foot_L",
    "FX_WeaponFX_End",
    "FX_Foot_R",
    "Bip001-R-Foot",
    "FX_Trail_1",
    "FX_Trail_2",
    "FX_Trail_3",
    "weapon",
    "Rootsocket",
    "FX_Slot",
    "FX_GunFire_Normal",
    "FX_Trail_End2",
    "Bip001-Neck",
    "Bip001-R-Forearm",
    "Bip001-R-UpperArm",
};

inline constexpr ShowKey kShowKeys[] = {
    {1, 0, 4000, 0, 180, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 18
    {1, 0, 4000, 0, 182, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 18
    {1, 0, 4000, 0, 180, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 19
    {1, 0, 4000, 0, 182, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 20
    {1, 0, 1500, 0, 698, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 21
    {1, 0, 1500, 0, 698, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 22
    {2, 0, 0, 1, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 28
    {3, 0, 0, 2, 0, 1, 0, 2, 0, 1.0f, 1.0f, 0.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 28
    {1, 0, 19333, 0, 685, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 30
    {2, 0, 0, 3, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 30
    {2, 2100, 0, 4, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 30
    {2, 5200, 0, 5, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 30
    {2, 9200, 0, 6, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 30
    {1, 0, 8500, 0, 687, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 31
    {2, 2100, 0, 4, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 31
    {2, 5200, 0, 5, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 31
    {2, 0, 10000, 7, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 32
    {2, 0, 10000, 8, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 32
    {3, 0, 10000, 9, 0, 4, 0, 6, 0, 1.0f, 1.0f, 1.0f, {60.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 32
    {2, 0, 1000, 7, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 33
    {2, 0, 1000, 8, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 33
    {2, 0, 0, 10, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 34
    {2, 0, 0, 11, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 35
    {1, 0, 3400, 0, 696, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 36
    {3, 0, 2022, 12, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 39
    {2, 39, 0, 13, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 39
    {2, 44, 0, 14, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 39
    {1, 0, 2000, 0, 50, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 40
    {2, 0, 1900, 15, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 40
    {3, 0, 1900, 16, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 40
    {1, 0, 2000, 0, 50, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 41
    {2, 0, 1900, 15, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 41
    {3, 0, 1900, 16, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 41
    {1, 0, 8800, 0, 874, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 42
    {1, 0, 1400, 0, 510, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 44
    {2, 0, 0, 17, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 44
    {3, 109, 0, 18, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 44
    {1, 0, 1400, 0, 877, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 45
    {2, 0, 0, 17, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 45
    {3, 109, 0, 18, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 45
    {3, 0, 794, 19, 0, 6, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 46
    {2, 4, 0, 20, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 46
    {2, 656, 0, 21, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 46
    {3, 663, 0, 22, 0, 7, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 46
    {3, 12, 887, 23, 0, 6, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 47
    {2, 184, 0, 24, 0, 8, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 47
    {2, 923, 0, 25, 0, 8, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 47
    {3, 923, 0, 26, 0, 6, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 47
    {1, 0, 2667, 0, 512, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 48
    {2, 0, 0, 17, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 48
    {1, 0, 2667, 0, 513, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 49
    {2, 0, 0, 27, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 49
    {3, 103, 198, 28, 0, 9, 0, 14, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, -8.5f}, {0.0f, 0.0f, 0.0f}},  // 50
    {1, 0, 6670, 0, 115, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 53
    {2, 1352, 0, 29, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 53
    {2, 1666, 0, 30, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 53
    {1, 0, 6670, 0, 116, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 54
    {2, 1039, 0, 29, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 54
    {2, 1361, 0, 31, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 54
    {1, 0, 6667, 0, 117, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 55
    {2, 1360, 0, 29, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 55
    {2, 1666, 0, 30, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 55
    {1, 0, 6667, 0, 118, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 56
    {2, 816, 0, 29, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 56
    {2, 1122, 0, 31, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 56
    {1, 0, 4100, 0, 1755, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 57
    {1, 0, 4100, 0, 608, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 58
    {1, 0, 4100, 0, 609, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 59
    {1, 0, 1850, 0, 894, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 60
    {1, 0, 8000, 0, 895, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 61
    {1, 0, 2000, 0, 185, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 62
    {1, 0, 3300, 0, 1843, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 63
    {1, 0, 7000, 0, 890, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 64
    {1, 0, 2500, 0, 891, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 65
    {1, 0, 1000, 0, 892, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 66
    {1, 0, 1500, 0, 893, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 67
    {1, 0, 3000, 0, 581, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 68
    {1, 0, 1400, 0, 587, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 69
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 69
    {2, 9, 0, 33, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 69
    {1, 0, 3000, 0, 587, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 70
    {2, 0, 0, 34, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 70
    {1, 0, 1300, 0, 591, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 71
    {2, 0, 0, 35, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 71
    {1, 0, 1667, 0, 193, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 72
    {2, 0, 0, 36, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 73
    {2, 0, 0, 37, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 74
    {2, 0, 0, 38, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 75
    {2, 0, 0, 37, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 76
    {2, 0, 0, 38, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 77
    {2, 0, 0, 39, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 78
    {1, 0, 3870, 0, 195, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 79
    {1, 0, 1560, 0, 196, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 80
    {1, 0, 5000, 0, 199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 81
    {2, 0, 0, 40, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 81
    {2, 1098, 0, 41, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 81
    {1, 0, 5000, 0, 199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 82
    {2, 0, 0, 42, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 82
    {2, 1109, 0, 43, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 82
    {1, 0, 5000, 0, 199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 83
    {2, 0, 0, 42, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 83
    {2, 1109, 0, 43, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 83
    {1, 0, 5000, 0, 199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 84
    {2, 0, 0, 40, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 84
    {2, 861, 0, 41, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 84
    {1, 0, 1500, 0, 200, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 85
    {1, 0, 4530, 0, 201, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 86
    {1, 0, 1533, 0, 218, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 87
    {1, 0, 3333, 0, 219, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 88
    {1, 0, 5130, 0, 221, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 89
    {1, 0, 1230, 0, 229, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 91
    {1, 0, 1330, 0, 232, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 92
    {2, 0, 0, 44, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 93
    {3, 0, 0, 45, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 93
    {1, 0, 10000, 0, 933, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {2, 1396, 0, 46, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {3, 1734, 6730, 47, 0, 10, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {3, 1734, 6730, 48, 0, 10, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {2, 6233, 0, 49, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {2, 7114, 0, 50, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {3, 8306, 0, 51, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 94
    {1, 0, 10000, 0, 933, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {2, 1396, 0, 46, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {3, 1734, 6730, 48, 0, 10, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {3, 2303, 6144, 47, 0, 10, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {2, 6233, 0, 49, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {2, 7114, 0, 50, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {3, 8306, 0, 51, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 95
    {1, 0, 3333, 0, 936, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 96
    {1, 0, 3333, 0, 935, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 97
    {1, 0, 3333, 0, 936, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 98
    {1, 0, 8000, 0, 937, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 99
    {1, 0, 4000, 0, 939, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 101
    {1, 0, 4000, 0, 940, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 102
    {1, 0, 10433, 0, 941, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 103
    {1, 0, 8833, 0, 1829, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 104
    {1, 0, 8167, 0, 1830, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 105
    {1, 0, 6000, 0, 942, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 106
    {1, 0, 8000, 0, 943, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 107
    {1, 0, 1400, 0, 968, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 108
    {2, 198, 0, 52, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 108
    {1, 0, 8400, 0, 944, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 109
    {1, 0, 2100, 0, 1002, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 110
    {2, 358, 0, 53, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 110
    {1, 0, 5000, 0, 949, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 111
    {2, 923, 0, 54, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 111
    {2, 3165, 0, 55, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 111
    {1, 0, 3000, 0, 949, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 112
    {2, 1276, 0, 56, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 112
    {1, 0, 1400, 0, 952, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 113
    {1, 0, 1300, 0, 953, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 114
    {3, 0, 0, 57, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 115
    {2, 8, 0, 58, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 115
    {1, 0, 2433, 0, 954, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 116
    {1, 0, 4800, 0, 955, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 117
    {1, 0, 2000, 0, 956, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 118
    {1, 0, 2000, 0, 957, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 119
    {1, 0, 4800, 0, 958, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 120
    {1, 0, 2000, 0, 875, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 121
    {1, 2000, 500, 0, 1000, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 121
    {1, 2500, 1900, 0, 998, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 121
    {1, 0, 1500, 0, 959, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 122
    {1, 0, 3000, 0, 1000, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 123
    {1, 0, 2000, 0, 875, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 124
    {1, 0, 4800, 0, 960, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 125
    {1, 0, 3733, 0, 961, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 126
    {1, 0, 3733, 0, 961, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 127
    {1, 0, 4767, 0, 963, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 128
    {1, 0, 5500, 0, 964, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 129
    {1, 0, 3000, 0, 965, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 130
    {1, 0, 2200, 0, 966, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 131
    {1, 0, 3667, 0, 967, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 132
    {3, 556, 853, 59, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 3.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 132
    {1, 0, 1400, 0, 968, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 133
    {2, 200, 0, 60, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 133
    {1, 0, 2167, 0, 969, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 134
    {1, 0, 2000, 0, 970, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 135
    {1, 0, 1667, 0, 971, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 136
    {1, 0, 2000, 0, 972, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 137
    {1, 0, 2000, 0, 973, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 138
    {1, 0, 2433, 0, 974, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 139
    {1, 0, 6733, 0, 975, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 140
    {1, 0, 1500, 0, 976, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 141
    {1, 0, 3533, 0, 977, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 142
    {1, 0, 2000, 0, 978, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 143
    {1, 0, 2433, 0, 979, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 144
    {1, 0, 2500, 0, 980, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 145
    {1, 0, 3733, 0, 981, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 146
    {1, 0, 8000, 0, 982, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 147
    {1, 0, 4767, 0, 983, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 148
    {1, 0, 9000, 0, 984, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 149
    {1, 0, 3167, 0, 985, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 150
    {1, 0, 2433, 0, 979, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 151
    {2, 699, 0, 61, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 151
    {1, 0, 1733, 0, 986, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 152
    {1, 0, 7067, 0, 988, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 153
    {1, 0, 10000, 0, 989, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {2, 2713, 0, 62, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {2, 5111, 0, 63, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {2, 5256, 0, 64, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {3, 5445, 2437, 65, 0, 12, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {3, 5445, 2437, 48, 0, 12, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {2, 7402, 0, 66, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {3, 7854, 0, 67, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {3, 7854, 0, 68, 0, 12, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {3, 7854, 494, 69, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 15.0f, 0.0f}, {80.0f, 0.0f, 15.0f}},  // 154
    {3, 7917, 348, 69, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, -15.0f, -30.0f}, {90.0f, 0.0f, -40.0f}},  // 154
    {3, 8052, 829, 69, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, -15.0f, 20.0f}, {70.0f, 0.0f, -20.0f}},  // 154
    {3, 8102, 494, 69, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -52.338127f}, {70.0f, 0.0f, 10.0f}},  // 154
    {2, 9078, 0, 70, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 154
    {1, 0, 9500, 0, 990, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 156
    {1, 0, 9500, 0, 991, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 157
    {1, 0, 210000, 0, 992, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 159
    {1, 0, 210000, 0, 993, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 160
    {1, 0, 5000, 0, 994, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 162
    {1, 0, 5000, 0, 995, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 163
    {1, 0, 3000, 0, 996, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 164
    {1, 0, 3000, 0, 997, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 165
    {1, 0, 3000, 0, 996, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 166
    {1, 0, 4600, 0, 987, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 167
    {1, 0, 1900, 0, 998, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 168
    {1, 0, 5167, 0, 999, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 169
    {1, 0, 2800, 0, 1001, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 170
    {1, 0, 3000, 0, 1000, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 171
    {1, 0, 2100, 0, 1002, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 172
    {2, 333, 0, 71, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 172
    {1, 0, 4233, 0, 1003, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 174
    {1, 0, 4233, 0, 1004, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 175
    {1, 0, 8000, 0, 1005, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 176
    {1, 0, 3170, 0, 1006, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 178
    {1, 0, 3170, 0, 1007, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 179
    {1, 0, 2433, 0, 979, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 180
    {2, 707, 0, 72, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 180
    {1, 0, 2433, 0, 979, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 181
    {2, 703, 0, 73, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 181
    {1, 0, 1500, 0, 1009, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 182
    {1, 0, 1500, 0, 1009, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 183
    {1, 0, 15000, 0, 1010, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 184
    {1, 0, 1500, 0, 1011, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 185
    {1, 1500, 2000, 0, 1010, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 185
    {1, 0, 3667, 0, 1012, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 186
    {3, 581, 0, 74, 0, 13, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 186
    {2, 2180, 0, 4, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 186
    {1, 0, 4933, 0, 1013, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 187
    {1, 0, 3667, 0, 1014, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 188
    {3, 581, 0, 74, 0, 13, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 188
    {2, 2180, 0, 4, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 188
    {1, 0, 3000, 0, 1015, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 189
    {1, 0, 3000, 0, 1016, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 190
    {1, 0, 5267, 0, 1017, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 191
    {1, 0, 0, 0, 1026, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 192
    {1, 0, 0, 0, 1027, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 193
    {1, 0, 0, 0, 1028, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 194
    {1, 0, 0, 0, 1029, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 195
    {2, 0, 1000, 75, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 199
    {2, 0, 5000, 76, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 200
    {2, 0, 1000, 77, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 201
    {1, 0, 1200, 0, 1751, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 204
    {1, 0, 2700, 0, 120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 205
    {1, 0, 2700, 0, 121, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 205
    {3, 136, 545, 78, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {-9.5f, -2.8f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 205
    {1, 0, 2500, 0, 1084, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 206
    {1, 0, 2700, 0, 120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 207
    {1, 0, 2700, 0, 121, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 207
    {3, 136, 545, 79, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {-9.5f, -2.8f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 207
    {1, 0, 5000, 0, 651, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 208
    {2, 0, 4000, 80, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 209
    {1, 0, 2700, 0, 120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 210
    {1, 0, 2700, 0, 121, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 210
    {3, 57, 603, 78, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 210
    {2, 134, 0, 81, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 210
    {3, 600, 0, 82, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 210
    {1, 0, 2500, 0, 122, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 211
    {1, 0, 2500, 0, 123, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 211
    {2, 91, 0, 83, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 211
    {3, 100, 300, 84, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {-9.5f, -2.8f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 211
    {3, 400, 0, 85, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {30.0f, 0.0f, 30.0f}, {0.0f, 0.0f, 0.0f}},  // 211
    {1, 0, 2700, 0, 120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 212
    {1, 0, 2700, 0, 121, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 212
    {2, 134, 0, 86, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 212
    {3, 136, 352, 87, 0, 11, 0, 2, 0, 1.0f, 1.0f, 1.0f, {-2.0f, 0.0f, 3.0f}, {0.0f, 0.0f, 0.0f}},  // 212
    {3, 700, 0, 88, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {30.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 212
    {1, 0, 4200, 0, 1055, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 214
    {2, 86, 0, 89, 0, 0, 0, 0, 0, 0.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 214
    {2, 361, 0, 90, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 214
    {2, 581, 0, 91, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 214
    {2, 809, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 214
    {1, 0, 300, 0, 1057, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 215
    {2, 0, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 215
    {1, 0, 500, 0, 1058, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 216
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 216
    {2, 5, 0, 95, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 216
    {2, 5, 0, 96, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 216
    {1, 0, 2600, 0, 1056, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 61, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 225, 0, 90, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 447, 0, 97, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 468, 0, 91, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 825, 0, 98, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {2, 828, 0, 99, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 217
    {1, 0, 500, 0, 1124, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {2, 0, 0, 100, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {3, 0, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {70.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {90.0f, 0.0f, 0.0f}},  // 218
    {2, 121, 0, 93, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {2, 139, 0, 102, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {1, 500, 3550, 0, 1122, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {2, 689, 0, 103, 0, 2, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {3, 778, 0, 104, 0, 15, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {2, 1077, 0, 105, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 218
    {1, 0, 500, 0, 1124, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {2, 0, 0, 100, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {3, 0, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {70.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {90.0f, 0.0f, 0.0f}},  // 219
    {2, 40, 0, 93, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {2, 44, 0, 102, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {1, 500, 2400, 0, 1123, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {2, 570, 0, 103, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {3, 778, 0, 104, 0, 15, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {2, 1201, 0, 106, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 219
    {1, 0, 10200, 0, 577, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {2, 0, 0, 107, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {4, 205, 386, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {2, 2687, 0, 109, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {2, 2979, 0, 110, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {2, 4751, 0, 111, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {2, 5262, 0, 112, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 220
    {1, 0, 10200, 0, 577, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 0, 0, 107, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {4, 205, 386, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 2687, 0, 109, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 2979, 0, 110, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 4751, 0, 111, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 5262, 0, 112, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 221
    {2, 0, 0, 113, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 222
    {1, 0, 3617, 0, 1141, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {2, 230, 0, 114, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {2, 828, 0, 115, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {2, 1132, 0, 116, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {2, 1738, 0, 117, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 223
    {1, 0, 7233, 0, 1142, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 121, 0, 118, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 124, 0, 119, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {3, 390, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 224
    {2, 2658, 0, 121, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {3, 2918, 993, 122, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {180.0f, -20.0f, 0.0f}},  // 224
    {3, 2918, 1952, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-90.0f, -20.0f, 0.0f}},  // 224
    {2, 3807, 0, 124, 0, 0, 0, 0, 0, 1.4f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 3811, 0, 125, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 3970, 0, 126, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 4016, 0, 127, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 4139, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 4751, 0, 121, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {2, 4793, 1950, 129, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {3, 4823, 72, 122, 0, 14, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {180.0f, 0.0f, 0.0f}},  // 224
    {2, 4848, 1950, 130, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {3, 4918, 72, 122, 0, 14, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {180.0f, 0.0f, 0.0f}},  // 224
    {2, 5055, 0, 131, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 224
    {1, 0, 4733, 0, 1140, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 1094, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 1159, 0, 132, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 1182, 0, 91, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 1182, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 1182, 0, 119, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {3, 1219, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 225
    {2, 1594, 0, 133, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 2762, 1950, 129, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {2, 2839, 0, 131, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {4, 2979, 535, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 225
    {1, 0, 4733, 0, 1140, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {2, 27, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {2, 809, 0, 135, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {2, 1173, 0, 136, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {2, 1211, 0, 119, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {2, 1219, 0, 91, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {3, 1219, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {4, 3050, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 226
    {1, 0, 6000, 0, 1144, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {3, 796, 2206, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {-90.0f, -20.0f, 0.0f}},  // 227
    {2, 1094, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 1159, 0, 132, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 1167, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 1182, 0, 91, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 1182, 0, 119, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 1628, 0, 133, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 2544, 0, 121, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 2577, 1950, 129, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {2, 2619, 0, 131, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {4, 2841, 535, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 227
    {1, 0, 4733, 0, 1140, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {2, 797, 0, 135, 0, 0, 0, 0, 0, 0.85f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {2, 1078, 0, 136, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {2, 1182, 0, 91, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {2, 1182, 0, 119, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {3, 1219, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 228
    {4, 2979, 535, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 228
    {1, 0, 10700, 0, 1147, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 719, 0, 137, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 719, 0, 138, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 736, 0, 139, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {3, 875, 2990, 140, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {-90.0f, -30.0f, 0.0f}},  // 229
    {3, 1015, 2990, 141, 0, 0, 0, 6, 0, 1.0f, 1.0f, 0.8f, {0.0f, 0.0f, 25.0f}, {90.0f, 0.0f, 0.0f}},  // 229
    {3, 1464, 2546, 142, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.2f, {0.0f, 0.0f, 30.0f}, {180.0f, 0.0f, 0.0f}},  // 229
    {3, 1464, 2546, 143, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.2f, {0.0f, 0.0f, 20.0f}, {90.0f, 35.0f, 0.0f}},  // 229
    {2, 1479, 0, 144, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 2619, 0, 145, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 3417, 0, 146, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 4403, 0, 147, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 5430, 0, 148, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 6457, 0, 149, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 7118, 0, 150, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 7492, 0, 130, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 7492, 0, 151, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 8090, 0, 130, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 8105, 0, 152, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 8537, 0, 130, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 8537, 0, 153, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 8756, 0, 154, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 9228, 0, 121, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 9263, 0, 130, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 9263, 0, 155, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 9345, 0, 156, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 9488, 0, 157, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {3, 9628, 918, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 2.0f, {0.0f, 10.0f, 70.0f}, {180.0f, 0.0f, 0.0f}},  // 229
    {2, 9752, 0, 159, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 10501, 2500, 160, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 10501, 0, 161, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {2, 10652, 2900, 131, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {1, 10700, 2900, 0, 1146, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 229
    {1, 0, 7500, 0, 1148, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 310, 0, 162, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 321, 0, 163, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 412, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 420, 0, 118, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 462, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {3, 606, 439, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, -20.0f, 0.0f}},  // 230
    {2, 667, 0, 166, 0, 0, 0, 0, 0, 2.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 938, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 1171, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 1171, 0, 150, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 1182, 0, 119, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 2003, 0, 169, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 2112, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 2121, 0, 170, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 2195, 0, 171, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {3, 2461, 1651, 165, 0, 19, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, 0.0f, 0.0f}},  // 230
    {2, 3190, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 3190, 0, 118, 0, 0, 0, 0, 0, 0.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 3194, 0, 172, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 3202, 0, 149, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 3939, 0, 124, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4052, 0, 173, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4069, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4132, 0, 129, 0, 0, 0, 0, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4139, 0, 174, 0, 0, 0, 0, 0, 2.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4908, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4910, 0, 162, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4915, 0, 154, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4921, 0, 128, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4924, 2550, 175, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 4936, 0, 119, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {2, 5679, 0, 176, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 230
    {1, 0, 6717, 0, 1149, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 121, 0, 177, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 153, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 225, 0, 179, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 905, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 938, 0, 180, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 941, 0, 181, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 941, 0, 119, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 951, 0, 182, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {3, 1048, 2032, 183, 0, 0, 0, 6, 0, 1.0f, 1.0f, 0.9f, {0.0f, 0.0f, 40.0f}, {90.0f, 0.0f, 0.0f}},  // 231
    {3, 1218, 3607, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 1355, 0, 185, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 1665, 0, 186, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 2050, 0, 164, 0, 0, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 2080, 0, 180, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {4, 3000, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3033, 0, 187, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3068, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3073, 0, 188, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3073, 0, 169, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3073, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {2, 3209, 0, 189, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 231
    {1, 0, 5400, 0, 1151, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 288, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 369, 0, 181, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 412, 0, 190, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 479, 0, 191, 0, 0, 0, 0, 0, 0.65f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 710, 0, 192, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {3, 717, 1624, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {-90.0f, 0.0f, 0.0f}},  // 232
    {3, 717, 1624, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {-90.0f, 0.0f, 0.0f}},  // 232
    {2, 923, 0, 193, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 1972, 0, 194, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 1975, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 2697, 0, 135, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {4, 3050, 641, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 3414, 0, 185, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 3568, 0, 181, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 3625, 0, 190, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {3, 3693, 1807, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {-90.0f, 0.0f, 0.0f}},  // 232
    {3, 3693, 1807, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {-90.0f, 0.0f, 0.0f}},  // 232
    {3, 3693, 0, 120, 0, 0, 0, 6, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {3, 3693, 1807, 183, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {90.0f, 0.0f, 0.0f}},  // 232
    {2, 3732, 0, 195, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 4257, 0, 192, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {1, 5400, 2067, 0, 1150, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 5423, 2040, 196, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 5448, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 5449, 2000, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {4, 5458, 641, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {2, 5470, 1980, 164, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 232
    {1, 0, 5300, 0, 1152, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 318, 0, 197, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 870, 0, 198, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {3, 1061, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 233
    {2, 1324, 0, 199, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 1566, 0, 200, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 1907, 0, 198, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {3, 2234, 0, 120, 0, 0, 0, 0, 0, 1.0f, 1.0f, 0.7f, {100.0f, 0.0f, 160.0f}, {0.0f, -90.0f, -45.0f}},  // 233
    {2, 2618, 0, 201, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 3034, 0, 202, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {2, 3271, 0, 198, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {3, 3474, 0, 120, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {90.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 233
    {1, 0, 6400, 0, 1153, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 234
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 234
    {2, 288, 0, 203, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 234
    {2, 1176, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 234
    {2, 2907, 0, 204, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 234
    {1, 0, 6267, 0, 1154, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {2, 634, 0, 205, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {2, 1400, 0, 206, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {2, 3276, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {2, 3323, 0, 207, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 235
    {1, 0, 6267, 0, 1155, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 208, 0, 208, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 912, 0, 209, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 1329, 0, 199, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 1722, 0, 167, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 3051, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 3145, 0, 210, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 3182, 0, 136, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {3, 3411, 0, 120, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {2, 3474, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 236
    {1, 0, 4900, 0, 1156, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 37, 0, 211, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 814, 0, 97, 0, 0, 0, 0, 0, 1.65f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 1919, 0, 163, 0, 0, 0, 0, 0, 1.25f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 1970, 0, 136, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {4, 2075, 188, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {2, 2338, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 237
    {1, 0, 9200, 0, 1158, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 15, 0, 212, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 15, 0, 213, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 590, 0, 214, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {3, 1111, 822, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {3, 1111, 0, 122, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {0.0f, 0.0f, 180.0f}},  // 238
    {2, 1127, 0, 215, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {3, 1397, 1833, 216, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {2, 1425, 0, 217, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 1604, 0, 218, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {3, 1844, 1872, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {3, 1844, 1872, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {2, 2166, 0, 219, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 2491, 0, 220, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 2733, 0, 221, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 2746, 0, 222, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 2753, 0, 223, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 3324, 0, 224, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 3725, 0, 225, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {3, 4126, 2378, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {3, 4160, 2341, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 238
    {2, 4607, 0, 226, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 5071, 0, 227, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 5072, 0, 228, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 5170, 0, 229, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 6107, 0, 230, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {2, 6395, 0, 231, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 238
    {1, 0, 9200, 0, 1158, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 15, 0, 212, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 15, 0, 213, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 590, 0, 214, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {3, 1111, 822, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {3, 1111, 0, 122, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 25.0f}, {0.0f, 0.0f, 180.0f}},  // 239
    {2, 1127, 0, 215, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {3, 1397, 1833, 216, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {2, 1425, 0, 217, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 1604, 0, 218, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {3, 1844, 1872, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {3, 1844, 1872, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {2, 2166, 0, 219, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 2497, 0, 220, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 2731, 0, 221, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 2746, 0, 222, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 2753, 0, 223, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 3329, 0, 224, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 3725, 0, 225, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {3, 4126, 2378, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {3, 4160, 2341, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 45.0f}, {-90.0f, 0.0f, 0.0f}},  // 239
    {2, 4607, 0, 226, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 5071, 0, 228, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 5076, 0, 227, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 5170, 0, 229, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 6107, 0, 230, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {2, 6388, 0, 231, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 239
    {1, 0, 7200, 0, 1159, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 127, 0, 162, 0, 0, 0, 1, 0, 0.6f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {4, 489, 1100, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 581, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 784, 0, 179, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 847, 0, 232, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 858, 0, 177, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 862, 0, 233, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 1549, 0, 164, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 1633, 0, 234, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 1654, 0, 235, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 1907, 0, 236, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 1912, 0, 237, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {3, 2199, 4238, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 3181, 0, 238, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 3315, 0, 186, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 3424, 0, 239, 0, 0, 0, 1, 0, 0.85f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 5109, 2000, 187, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 5134, 0, 240, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 5134, 0, 241, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {4, 5258, 1100, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 5589, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {2, 5738, 0, 92, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 240
    {1, 0, 5000, 0, 1161, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 154, 0, 242, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 245, 0, 243, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {3, 382, 2990, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.2f, {0.0f, 0.0f, 30.0f}, {-90.0f, -20.0f, 0.0f}},  // 241
    {3, 1254, 2024, 216, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.35f, {0.0f, 0.0f, 30.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 1874, 0, 244, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 2597, 0, 185, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 2902, 0, 245, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {3, 3409, 1457, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {180.0f, 0.0f, 0.0f}},  // 241
    {2, 3447, 0, 246, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 4683, 0, 149, 0, 3, 0, 0, 0, 0.9f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {4, 4858, 383, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 4882, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 4892, 1850, 129, 0, 3, 0, 0, 0, 0.9f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {2, 4893, 0, 92, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {3, 4946, 0, 122, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.35f, {-60.0f, -20.0f, 60.0f}, {-30.0f, 0.0f, 0.0f}},  // 241
    {3, 4946, 505, 216, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.35f, {0.0f, 0.0f, 30.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {1, 5000, 1750, 0, 1160, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 241
    {3, 5072, 0, 122, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.6f, {-50.0f, -40.0f, 60.0f}, {-30.0f, 0.0f, 20.0f}},  // 241
    {3, 5135, 411, 158, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.6f, {-50.0f, -40.0f, 60.0f}, {-30.0f, 0.0f, 20.0f}},  // 241
    {1, 0, 8033, 0, 1162, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {4, 448, 425, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 1003, 0, 247, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 1995, 0, 170, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 2299, 0, 248, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4640, 0, 92, 0, 0, 0, 0, 0, 0.6f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4697, 0, 249, 0, 0, 0, 1, 0, 0.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4697, 0, 250, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4702, 0, 89, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4702, 0, 173, 0, 0, 0, 1, 0, 0.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4704, 0, 163, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {4, 4708, 425, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4723, 0, 251, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4759, 3250, 252, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4910, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4941, 0, 89, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4950, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {2, 4953, 0, 253, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 242
    {1, 0, 3667, 0, 1168, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 665, 0, 254, 0, 0, 0, 0, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 1213, 0, 255, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 1515, 0, 256, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 1602, 0, 169, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 1720, 0, 257, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 1731, 0, 258, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 2598, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 2744, 0, 128, 0, 0, 0, 0, 0, 1.4f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3155, 0, 259, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3544, 0, 136, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3555, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3584, 0, 260, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3584, 0, 91, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {2, 3591, 0, 119, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {1, 3666, 2450, 0, 1167, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 243
    {3, 3684, 0, 120, 0, 22, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 243
    {1, 0, 2000, 0, 1166, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 207, 0, 261, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 239, 0, 162, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 247, 0, 262, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {3, 382, 1639, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, -20.0f, 0.0f}},  // 244
    {3, 382, 1639, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, -20.0f, 0.0f}},  // 244
    {2, 454, 0, 185, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 582, 0, 246, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 895, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 980, 0, 263, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1286, 0, 173, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1303, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1348, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1401, 0, 149, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1963, 2740, 129, 0, 3, 0, 1, 0, 0.75f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {4, 1980, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1983, 0, 128, 0, 20, 0, 1, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1996, 2700, 264, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1996, 0, 118, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {2, 1996, 0, 169, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {1, 2000, 2683, 0, 1165, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 244
    {1, 0, 4733, 0, 1140, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {2, 1008, 0, 135, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {2, 1182, 0, 91, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {2, 1182, 0, 119, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {3, 1219, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 245
    {4, 3050, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 245
    {1, 0, 7300, 0, 1169, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 140, 0, 265, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 225, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 487, 0, 179, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 503, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 1006, 0, 261, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {3, 1272, 2990, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, 0.0f, 0.0f}},  // 246
    {3, 1272, 2990, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, 0.0f, 0.0f}},  // 246
    {2, 1535, 0, 173, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 2678, 0, 173, 0, 0, 0, 0, 0, 0.7f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 2688, 0, 185, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 3680, 0, 173, 0, 0, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 3681, 0, 149, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 3992, 0, 249, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 4001, 0, 149, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {4, 4384, 842, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 4479, 2800, 129, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 4544, 2000, 266, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 4544, 0, 169, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {2, 4550, 0, 130, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {3, 4663, 448, 267, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 246
    {1, 0, 5500, 0, 1170, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {2, 0, 0, 268, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {3, 252, 247, 269, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {2, 318, 0, 270, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {3, 368, 0, 271, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {50.0f, -12.0f, 150.0f}, {10.0f, 0.0f, 0.0f}},  // 247
    {2, 746, 0, 272, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {4, 864, 737, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {2, 1412, 0, 273, 0, 3, 0, 1, 0, 1.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {4, 1666, 731, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {2, 2310, 0, 92, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {2, 2431, 0, 274, 0, 3, 0, 1, 0, 1.4f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {3, 3051, 938, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-90.0f, 0.0f, 0.0f}},  // 247
    {3, 3051, 938, 165, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-90.0f, 0.0f, 0.0f}},  // 247
    {2, 3312, 0, 275, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 247
    {1, 0, 6433, 0, 1171, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 103, 0, 261, 0, 20, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 518, 0, 276, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {3, 765, 2351, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, 0.0f, 0.0f}},  // 248
    {3, 765, 2351, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, 0.0f, 0.0f}},  // 248
    {2, 1093, 0, 277, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 1104, 0, 278, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 1104, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 1107, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 1114, 0, 116, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2079, 0, 149, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2082, 0, 279, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2103, 0, 91, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2126, 0, 89, 0, 0, 0, 0, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2365, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2941, 0, 169, 0, 20, 0, 1, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {2, 2944, 2900, 175, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {4, 2985, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {3, 3006, 448, 267, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 248
    {1, 0, 8233, 0, 1172, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 229, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 271, 0, 162, 0, 20, 0, 1, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {3, 689, 1376, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {-90.0f, -20.0f, 0.0f}},  // 249
    {2, 950, 0, 280, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1017, 0, 279, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1017, 0, 258, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1201, 0, 91, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1205, 0, 119, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1210, 0, 265, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {3, 1539, 237, 267, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 1576, 0, 164, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 2161, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 2263, 0, 281, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 2273, 0, 118, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 2273, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {3, 2463, 0, 120, 0, 18, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {0.0f, 90.0f, -90.0f}},  // 249
    {4, 2985, 465, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 3034, 0, 282, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 3091, 0, 167, 0, 0, 0, 0, 0, 2.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 3852, 0, 283, 0, 0, 0, 0, 0, 2.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 4060, 0, 284, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 4070, 1730, 237, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 4075, 0, 130, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {2, 4080, 0, 169, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 249
    {3, 4176, 949, 123, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {90.0f, -20.0f, 0.0f}},  // 249
    {3, 4176, 613, 158, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {90.0f, -20.0f, 0.0f}},  // 249
    {1, 0, 6933, 0, 1173, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 243, 0, 180, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 316, 0, 89, 0, 0, 0, 1, 0, 1.5f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 331, 0, 285, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {3, 432, 2355, 183, 0, 0, 0, 6, 0, 1.0f, 1.0f, 0.6f, {0.0f, 0.0f, 50.0f}, {90.0f, 0.0f, 0.0f}},  // 250
    {2, 611, 0, 185, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 1446, 0, 286, 0, 0, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {3, 1614, 1915, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 1684, 0, 186, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 2817, 0, 186, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {4, 2956, 429, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 3012, 0, 135, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 3115, 0, 92, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 3147, 0, 188, 0, 0, 0, 0, 0, 1.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 3147, 0, 169, 0, 20, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 3422, 0, 128, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 4210, 0, 124, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 4247, 0, 287, 0, 25, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {2, 4258, 0, 128, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 250
    {3, 4373, 0, 120, 0, 22, 0, 0, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, 0.0f}, {-40.0f, 180.0f, 0.0f}},  // 250
    {1, 0, 1200, 0, 1228, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 252
    {2, 128, 0, 288, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 252
    {4, 152, 603, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 252
    {3, 180, 281, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 252
    {1, 0, 1050, 0, 1229, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 253
    {2, 140, 0, 288, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 253
    {4, 241, 237, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 253
    {3, 250, 201, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 253
    {1, 0, 1600, 0, 1230, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 254
    {4, 225, 223, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 254
    {3, 242, 201, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 254
    {1, 0, 3250, 0, 1232, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {2, 0, 0, 291, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {2, 64, 0, 292, 0, 3, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {3, 182, 49, 293, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {2, 292, 0, 294, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {2, 292, 0, 295, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {2, 296, 0, 296, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {3, 315, 685, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-50.0f, -120.0f, 0.0f}},  // 255
    {3, 362, 0, 298, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.3f, {40.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {3, 362, 480, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -20.0f}, {70.0f, 120.0f, -20.0f}},  // 255
    {3, 511, 685, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {70.0f, 60.0f, 0.0f}},  // 255
    {3, 771, 480, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {70.0f, -30.0f, -20.0f}},  // 255
    {2, 1592, 0, 299, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 255
    {1, 0, 500, 0, 1233, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {2, 106, 0, 300, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {2, 106, 0, 301, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {2, 118, 0, 302, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {2, 424, 0, 303, 0, 3, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {3, 450, 49, 293, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 256
    {1, 0, 1700, 0, 1105, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {2, 0, 0, 304, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {3, 0, 295, 305, 0, 23, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {3, 0, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 257
    {3, 15, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {3, 19, 0, 306, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {4, 36, 238, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {3, 124, 0, 307, 0, 15, 0, 0, 0, 1.0f, 1.0f, 1.0f, {160.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 257
    {2, 150, 1300, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {2, 154, 0, 309, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 257
    {1, 0, 2950, 0, 1106, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {4, 274, 797, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 275, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 279, 0, 312, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 279, 0, 313, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 292, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 338, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 447, 0, 315, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 447, 0, 313, 0, 0, 0, 1, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 545, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 630, 0, 316, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 630, 0, 313, 0, 0, 0, 1, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 714, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 789, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 789, 0, 313, 0, 0, 0, 1, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 843, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 258
    {3, 907, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 912, 0, 313, 0, 0, 0, 1, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 915, 0, 317, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 1035, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 1227, 0, 318, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 1229, 0, 92, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {4, 1286, 289, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 1321, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 1348, 0, 319, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {2, 1348, 0, 296, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 1466, 0, 314, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 1466, 0, 307, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 258
    {3, 1500, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 258
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 259
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 259
    {4, 71, 256, 289, 0, 27, 28, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 259
    {3, 97, 262, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 259
    {3, 131, 0, 320, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 15.0f, 85.0f}, {5.0f, 110.0f, 18.0f}},  // 259
    {2, 172, 0, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 259
    {2, 174, 3900, 321, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 259
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 259
    {1, 0, 2750, 0, 1108, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 0, 0, 322, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 0, 0, 323, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 37, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {10.0f, 0.0f, 0.0f}},  // 260
    {4, 160, 198, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 163, 191, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 260
    {2, 443, 0, 324, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 445, 0, 325, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 596, 249, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 260
    {4, 623, 300, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 947, 0, 326, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 1065, 0, 306, 0, 21, 0, 14, 0, 1.0f, 1.0f, 0.55f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 1146, 0, 111, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 1228, 512, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 260
    {4, 1248, 300, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 1312, 2700, 327, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {2, 1314, 3800, 296, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 260
    {3, 1421, 0, 307, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 0.0f}, {120.0f, 0.0f, 0.0f}},  // 260
    {3, 1421, 0, 314, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 0.0f}, {120.0f, 0.0f, 0.0f}},  // 260
    {3, 1421, 256, 101, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {-90.0f, 0.0f, 0.0f}},  // 260
    {3, 1421, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 260
    {1, 0, 400, 0, 1111, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {3, 46, 0, 306, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {2, 54, 0, 326, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {3, 56, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {2, 81, 0, 328, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {2, 153, 0, 329, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {3, 193, 99, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {3, 307, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 160.0f, 36.0f}},  // 261
    {2, 341, 0, 330, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {1, 400, 1800, 0, 1110, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 261
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 262
    {3, 0, 457, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 262
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 262
    {2, 47, 2000, 301, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 262
    {3, 131, 0, 320, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 15.0f, 85.0f}, {5.0f, 160.0f, 18.0f}},  // 262
    {4, 134, 126, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 262
    {3, 304, 295, 305, 0, 23, 0, 10, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 262
    {1, 0, 850, 0, 1118, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 43, 1352, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 76, 0, 331, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 78, 0, 332, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 80, 0, 333, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 97, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 97, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 102, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {250.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 102, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {100.0f, 0.0f, 85.0f}, {0.0f, 150.0f, 36.0f}},  // 263
    {3, 113, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 252, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.425f, {150.0f, 60.0f, 85.0f}, {-30.0f, 0.0f, -30.0f}},  // 263
    {3, 252, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {170.0f, 0.0f, 65.0f}, {0.0f, -130.0f, 0.0f}},  // 263
    {3, 266, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 269, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, 400.0f, 0.0f}, {0.0f, -110.0f, 0.0f}},  // 263
    {3, 269, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 40.0f, 70.0f}, {0.0f, -130.0f, 0.0f}},  // 263
    {2, 270, 0, 339, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 270, 0, 333, 0, 0, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 420, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 422, 0, 331, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 429, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, -100.0f, 70.0f}, {0.0f, 135.0f, 0.0f}},  // 263
    {3, 429, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, -400.0f, 0.0f}, {0.0f, 130.0f, 0.0f}},  // 263
    {3, 430, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -15.0f, 60.0f}, {0.0f, 135.0f, 0.0f}},  // 263
    {3, 437, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 535, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 535, 0, 339, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 557, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {125.0f, 0.0f, 70.0f}, {0.0f, -90.0f, 0.0f}},  // 263
    {3, 557, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {140.0f, 350.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 263
    {3, 560, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -50.0f, 50.0f}, {0.0f, -90.0f, 0.0f}},  // 263
    {3, 576, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 668, 0, 341, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 752, 1300, 333, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {2, 752, 2900, 342, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 821, 0, 343, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.8f, {100.0f, 20.0f, 60.0f}, {0.0f, 180.0f, 0.0f}},  // 263
    {3, 821, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {500.0f, -30.0f, 0.0f}, {0.0f, 180.0f, 0.0f}},  // 263
    {3, 830, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 70.0f}, {0.0f, 180.0f, 0.0f}},  // 263
    {3, 844, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {1, 850, 2800, 0, 1117, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {3, 911, 0, 344, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 263
    {1, 0, 3500, 0, 1119, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {2, 7, 0, 345, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {4, 130, 275, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {3, 141, 186, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 264
    {3, 173, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 264
    {3, 210, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 110.0f}, {-5.0f, 150.0f, 62.0f}},  // 264
    {3, 227, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {20.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 62.0f}},  // 264
    {2, 433, 0, 346, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {2, 433, 0, 347, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {3, 539, 0, 306, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {4, 622, 471, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 264
    {3, 649, 0, 320, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 90.0f}, {10.0f, 110.0f, 10.0f}},  // 264
    {3, 653, 186, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 264
    {3, 681, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 264
    {3, 722, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {75.0f, 0.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 264
    {1, 0, 3500, 0, 1120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {3, 82, 967, 349, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {2, 148, 0, 350, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {2, 148, 0, 351, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {3, 431, 0, 306, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {2, 665, 0, 352, 0, 3, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {2, 667, 0, 296, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {3, 715, 0, 320, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, -15.0f, 90.0f}, {180.0f, -30.0f, -10.0f}},  // 265
    {3, 742, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {180.0f, 0.0f, -10.0f}},  // 265
    {3, 744, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {180.0f, 0.0f, -10.0f}},  // 265
    {3, 791, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, -15.0f, 75.0f}, {180.0f, 0.0f, -10.0f}},  // 265
    {2, 1294, 0, 353, 0, 3, 0, 1, 0, 3.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 265
    {2, 0, 0, 354, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 266
    {1, 0, 2700, 0, 1260, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {2, 34, 0, 303, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {2, 92, 0, 301, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {2, 92, 0, 102, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {2, 94, 0, 93, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {3, 242, 0, 355, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {4, 351, 447, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {3, 353, 451, 290, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 267
    {3, 550, 0, 356, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {195.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {2, 1061, 0, 313, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 267
    {1, 0, 2650, 0, 1261, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 0, 0, 301, 0, 3, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 0, 0, 326, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 0, 0, 303, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 133, 0, 292, 0, 3, 0, 0, 0, 1.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {3, 247, 49, 293, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {3, 488, 56, 293, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {4, 675, 488, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {3, 680, 525, 290, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 718, 0, 296, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 718, 0, 294, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 718, 0, 295, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {3, 806, 0, 298, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {190.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 268
    {2, 0, 0, 325, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 269
    {1, 0, 2100, 0, 1263, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 270
    {2, 32, 0, 357, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 270
    {2, 63, 0, 301, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 270
    {4, 404, 488, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 270
    {3, 517, 262, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 270
    {3, 595, 0, 356, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {140.0f, -40.0f, 0.0f}, {0.0f, 7.0f, 0.0f}},  // 270
    {1, 0, 800, 0, 1264, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 271
    {2, 94, 0, 358, 0, 3, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 271
    {1, 0, 99000, 0, 1265, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 272
    {1, 0, 200, 0, 1266, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 273
    {2, 16, 0, 359, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 273
    {2, 0, 0, 326, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {2, 0, 0, 360, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {3, 0, 0, 361, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {3, 0, 846, 362, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {1, 10, 1400, 0, 1559, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {3, 36, 0, 363, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {2, 38, 0, 364, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {2, 160, 0, 365, 0, 0, 0, 1, 0, 1.4f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 274
    {1, 0, 2467, 0, 1267, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 275
    {3, 138, 200, 366, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 275
    {4, 138, 198, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 275
    {1, 0, 3200, 0, 1268, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 276
    {3, 150, 200, 366, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 276
    {4, 157, 205, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 276
    {1, 0, 1650, 0, 1269, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 277
    {4, 161, 140, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 277
    {3, 163, 135, 366, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 277
    {4, 366, 161, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 277
    {3, 367, 135, 366, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 277
    {1, 0, 2200, 0, 1270, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 278
    {4, 203, 651, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 278
    {3, 206, 649, 366, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 278
    {1, 0, 1650, 0, 1271, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 279
    {4, 218, 488, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 279
    {3, 361, 186, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 279
    {1, 0, 2350, 0, 1272, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 280
    {4, 351, 443, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 280
    {3, 431, 191, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 280
    {1, 0, 2400, 0, 1273, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 281
    {4, 503, 479, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 281
    {3, 563, 262, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 281
    {1, 0, 3800, 0, 1287, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {2, 247, 0, 326, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 389, 0, 306, 0, 0, 0, 12, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 6.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 578, 190, 367, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 586, 0, 337, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 30.0f, 100.0f}, {0.0f, 0.0f, -15.0f}},  // 282
    {3, 664, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {50.0f, 20.0f, 90.0f}, {0.0f, 100.0f, -30.0f}},  // 282
    {3, 880, 190, 367, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 935, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {70.0f, 0.0f, 85.0f}, {0.0f, 0.0f, 20.0f}},  // 282
    {3, 957, 0, 337, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 17.0f}},  // 282
    {4, 1342, 126, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 1348, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 85.0f}, {0.0f, 90.0f, -142.0f}},  // 282
    {3, 1613, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {70.0f, 0.0f, 85.0f}, {0.0f, 50.0f, -40.0f}},  // 282
    {3, 2028, 190, 367, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {3, 2072, 0, 320, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {30.0f, 20.0f, 85.0f}, {0.0f, 120.0f, 0.0f}},  // 282
    {4, 2095, 197, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 282
    {1, 0, 2000, 0, 1288, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 283
    {4, 435, 307, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 283
    {3, 492, 186, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 283
    {3, 494, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {10.0f, 23.0f, 110.0f}, {5.0f, 30.0f, -55.0f}},  // 283
    {3, 606, 0, 356, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 70.0f, 0.0f}, {0.0f, -3.0f, 0.0f}},  // 283
    {1, 0, 2300, 0, 1289, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {2, 0, 1500, 368, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {2, 0, 0, 369, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {2, 0, 0, 370, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {3, 118, 0, 371, 0, 5, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {2, 1472, 0, 372, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 284
    {1, 0, 2100, 0, 1290, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {2, 4, 0, 373, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {2, 283, 0, 374, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {2, 285, 0, 375, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {2, 290, 0, 376, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {3, 298, 1481, 377, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {90.0f, 0.0f, 0.0f}},  // 285
    {2, 312, 0, 378, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 285
    {3, 358, 576, 379, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 285
    {1, 0, 4300, 0, 1291, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {4, 138, 144, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {3, 151, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, -20.0f, 100.0f}, {0.0f, -150.0f, 140.0f}},  // 286
    {4, 429, 308, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {3, 465, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 90.0f}, {0.0f, 90.0f, -10.0f}},  // 286
    {2, 810, 0, 350, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {4, 1579, 380, 289, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {3, 1634, 451, 290, 0, 28, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {3, 1639, 0, 356, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {-100.0f, 40.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 286
    {3, 1653, 248, 290, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 286
    {3, 1684, 0, 320, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {40.0f, 5.0f, 105.0f}, {0.0f, 200.0f, 100.0f}},  // 286
    {2, 72, 0, 380, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 287
    {3, 94, 0, 381, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 287
    {2, 0, 5000, 382, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 288
    {3, 0, 4058, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {90.0f, 0.0f, 0.0f}},  // 288
    {3, 619, 979, 383, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -10.0f}, {0.0f, 0.0f, 0.0f}},  // 289
    {3, 796, 795, 384, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 289
    {4, 796, 796, 385, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 289
    {1, 0, 2000, 0, 1824, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 290
    {1, 0, 1367, 0, 1827, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 291
    {2, 0, 0, 386, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 291
    {3, 0, 0, 387, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 291
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 291
    {3, 0, 456, 388, 0, 30, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 291
    {1, 0, 1367, 0, 1828, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 292
    {2, 0, 0, 386, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 292
    {3, 0, 0, 387, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 292
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 292
    {3, 0, 456, 388, 0, 30, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 292
    {1, 100, 1000, 0, 1822, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 293
    {1, 0, 467, 0, 1823, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 294
    {2, 17, 0, 389, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 294
    {3, 18, 0, 390, 0, 31, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 294
    {3, 18, 0, 391, 0, 9, 0, 12, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 294
    {1, 0, 467, 0, 1823, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 295
    {2, 16, 0, 392, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 295
    {3, 18, 0, 393, 0, 9, 0, 12, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 295
    {1, 0, 600, 0, 1825, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 296
    {1, 0, 500, 0, 902, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 297
    {1, 0, 500, 0, 902, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 297
    {1, 0, 1500, 0, 906, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 298
    {1, 0, 1200, 0, 907, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 299
    {1, 0, 1100, 0, 909, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 300
    {1, 0, 1100, 0, 910, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 301
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 302
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 302
    {2, 0, 0, 394, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 302
    {2, 0, 0, 395, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 303
    {2, 0, 12000, 396, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 305
    {2, 10000, 0, 397, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 305
    {2, 0, 0, 398, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 306
    {2, 0, 0, 399, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 307
    {2, 0, 0, 400, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 308
    {1, 0, 590, 0, 916, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 309
    {1, 0, 590, 0, 916, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 309
    {2, 0, 0, 401, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 309
    {3, 0, 0, 402, 0, 32, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 309
    {2, 0, 0, 403, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 310
    {1, 0, 600, 0, 918, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 311
    {2, 0, 0, 404, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 311
    {1, 0, 1500, 0, 918, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 312
    {2, 0, 0, 405, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 312
    {1, 0, 2000, 0, 919, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 313
    {2, 0, 2100, 406, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 313
    {1, 0, 2000, 0, 919, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 314
    {2, 0, 2100, 407, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 314
    {1, 0, 2000, 0, 919, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 315
    {2, 0, 2100, 408, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 315
    {1, 0, 10000, 0, 919, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 316
    {2, 0, 10099, 409, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 316
    {1, 0, 600, 0, 922, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 317
    {1, 0, 700, 0, 924, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 318
    {2, 0, 0, 410, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 318
    {2, 70, 2130, 411, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 318
    {1, 700, 1400, 0, 923, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 318
    {1, 0, 700, 0, 924, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 319
    {2, 0, 0, 412, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 319
    {2, 70, 4120, 413, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 319
    {1, 700, 3400, 0, 923, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 319
    {1, 0, 700, 0, 924, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 320
    {2, 0, 0, 414, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 320
    {2, 70, 6120, 415, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 320
    {1, 700, 5400, 0, 923, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 320
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 321
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 321
    {2, 0, 0, 416, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 321
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 322
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 322
    {2, 0, 0, 417, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 322
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 323
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 323
    {2, 0, 0, 418, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 323
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 324
    {1, 0, 600, 0, 917, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 324
    {2, 0, 0, 418, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 15.0f}, {0.0f, 0.0f, 0.0f}},  // 324
    {1, 10, 1500, 0, 1127, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 326
    {1, 10, 1400, 0, 1104, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 328
    {1, 0, 1400, 0, 1471, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 329
    {1, 0, 1400, 0, 1472, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 330
    {1, 10, 1667, 0, 1473, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 331
    {1, 10, 1667, 0, 1474, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 331
    {2, 14, 1882, 419, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 331
    {3, 68, 528, 420, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 331
    {2, 0, 0, 421, 0, 25, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 332
    {3, 0, 645, 422, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {-83.0f, 0.0f, 0.0f}},  // 332
    {1, 1, 1800, 0, 1048, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 332
    {3, 13, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 10.0f}, {30.0f, 0.0f, 0.0f}},  // 332
    {1, 0, 600, 0, 1049, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 333
    {2, 0, 0, 424, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 333
    {2, 0, 0, 425, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 333
    {3, 0, 193, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 0.7f, {0.0f, 0.0f, -5.0f}, {0.0f, 0.0f, 0.0f}},  // 333
    {3, 1, 162, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 333
    {3, 13, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 333
    {1, 0, 200, 0, 1051, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 334
    {1, 0, 500, 0, 1052, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 335
    {2, 0, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 335
    {2, 3, 0, 428, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 335
    {1, 0, 500, 0, 1052, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 336
    {2, 0, 0, 167, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 336
    {2, 95, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 336
    {2, 111, 0, 430, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 336
    {2, 333, 0, 431, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 336
    {1, 0, 1133, 0, 1618, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 337
    {4, 203, 208, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 337
    {1, 0, 1000, 0, 1619, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 338
    {4, 179, 257, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 338
    {1, 0, 1200, 0, 1620, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 339
    {4, 182, 240, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 339
    {1, 0, 1600, 0, 1621, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 340
    {4, 202, 278, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 340
    {1, 0, 1300, 0, 1059, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 341
    {2, 103, 0, 432, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 341
    {1, 0, 767, 0, 1060, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {2, 0, 0, 433, 0, 0, 0, 1, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {3, 0, 0, 434, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.55f, {0.0f, -50.0f, 120.0f}, {-20.0f, 0.0f, 260.0f}},  // 342
    {3, 0, 518, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {4, 0, 520, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {2, 131, 0, 436, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {2, 213, 0, 437, 0, 0, 0, 1, 0, 0.3f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 342
    {1, 0, 633, 0, 1061, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 343
    {2, 25, 0, 438, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 343
    {2, 34, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 343
    {1, 0, 2500, 0, 1195, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 344
    {3, 271, 1808, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 344
    {2, 331, 0, 323, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 344
    {3, 400, 0, 439, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 15.0f, 110.0f}, {85.0f, 0.0f, 10.0f}},  // 344
    {2, 433, 0, 440, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 344
    {3, 533, 0, 439, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {160.0f, 0.0f, 110.0f}, {80.0f, 0.0f, 15.0f}},  // 344
    {2, 762, 0, 341, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 344
    {3, 917, 0, 439, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {150.0f, 6.0f, 85.0f}, {85.0f, 0.0f, -70.0f}},  // 344
    {3, 964, 574, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 344
    {3, 1039, 196, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 344
    {1, 0, 2350, 0, 1062, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 271, 1808, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {2, 272, 0, 441, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {2, 304, 0, 440, 0, 2, 0, 1, 0, 0.9f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 400, 0, 439, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 15.0f, 110.0f}, {85.0f, 0.0f, 10.0f}},  // 345
    {2, 478, 0, 323, 0, 2, 0, 1, 0, 0.9f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 501, 0, 439, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {2, 593, 0, 323, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 609, 0, 439, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 731, 0, 439, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {2, 819, 0, 442, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {2, 888, 0, 341, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {3, 1027, 0, 439, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 345
    {1, 0, 2083, 0, 1197, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {3, 42, 1985, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {3, 140, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {2, 197, 0, 444, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {2, 554, 0, 167, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {2, 601, 1450, 445, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {3, 828, 0, 446, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {3, 828, 0, 439, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 346
    {3, 848, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 346
    {3, 858, 0, 423, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 120.0f}, {90.0f, 0.0f, 0.0f}},  // 346
    {3, 868, 249, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {0.0f, 90.0f, 30.0f}},  // 346
    {3, 990, 249, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 90.0f}, {0.0f, 90.0f, 50.0f}},  // 346
    {3, 1043, 249, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 346
    {3, 1141, 695, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 346
    {3, 1310, 384, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 346
    {1, 0, 2550, 0, 1064, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {2, 27, 0, 447, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {3, 42, 1985, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {2, 197, 0, 444, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {3, 421, 0, 448, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {2, 560, 0, 449, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {3, 776, 0, 446, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {110.0f, 10.0f, 110.0f}, {95.0f, 0.0f, 0.0f}},  // 347
    {3, 805, 0, 450, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 347
    {1, 0, 2950, 0, 1199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 348
    {2, 0, 0, 451, 0, 0, 0, 0, 0, 0.75f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 348
    {3, 0, 960, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 348
    {4, 50, 225, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 348
    {2, 52, 2890, 452, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 348
    {3, 97, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 15.0f, 90.0f}, {10.0f, 110.0f, 10.0f}},  // 348
    {3, 97, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, 15.0f, 80.0f}, {10.0f, -10.0f, 6.0f}},  // 348
    {3, 147, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 348
    {1, 0, 700, 0, 1070, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 349
    {2, 0, 0, 455, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 349
    {3, 100, 596, 456, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 349
    {1, 0, 3500, 0, 1071, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {2, 0, 3500, 457, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {2, 0, 0, 458, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {3, 0, 6518, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {2, 363, 0, 444, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {2, 500, 0, 459, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {3, 500, 6004, 460, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {3, 500, 0, 448, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {3, 500, 5952, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {0.0f, 90.0f, -10.0f}},  // 350
    {3, 500, 0, 448, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 350
    {3, 565, 5895, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 22.0f}, {30.0f, 70.0f, 0.0f}},  // 350
    {3, 730, 5895, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {30.0f, 70.0f, 0.0f}},  // 350
    {1, 0, 2950, 0, 1199, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 351
    {2, 0, 0, 451, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 351
    {3, 0, 1493, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 351
    {2, 35, 2900, 461, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 351
    {4, 50, 225, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 351
    {3, 97, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 15.0f, 90.0f}, {10.0f, 110.0f, 10.0f}},  // 351
    {3, 97, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, 15.0f, 80.0f}, {10.0f, -10.0f, 6.0f}},  // 351
    {3, 123, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 351
    {3, 147, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 351
    {3, 162, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, 15.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 351
    {3, 224, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 351
    {3, 268, 580, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 351
    {3, 306, 464, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 351
    {3, 495, 686, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 351
    {3, 562, 806, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 90.0f, 0.0f}},  // 351
    {1, 0, 1600, 0, 1065, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {2, 0, 0, 452, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {2, 0, 0, 463, 0, 2, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {3, 0, 960, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {2, 49, 0, 464, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {4, 50, 225, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 352
    {3, 97, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {40.0f, 10.0f, 90.0f}, {8.0f, 110.0f, 4.0f}},  // 352
    {3, 97, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {40.0f, 10.0f, 90.0f}, {8.0f, -10.0f, 4.0f}},  // 352
    {1, 0, 650, 0, 1066, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 353
    {2, 0, 0, 455, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 353
    {3, 100, 596, 456, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 353
    {1, 0, 1500, 0, 1067, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {2, 0, 3500, 457, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {2, 0, 0, 458, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {3, 0, 6518, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {2, 452, 0, 444, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {2, 500, 0, 459, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {3, 500, 6004, 460, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {3, 500, 0, 448, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 354
    {3, 502, 5952, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {0.0f, 90.0f, -10.0f}},  // 354
    {3, 529, 5895, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 22.0f}, {30.0f, 70.0f, 0.0f}},  // 354
    {3, 549, 5895, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {30.0f, 70.0f, 0.0f}},  // 354
    {1, 0, 2500, 0, 1068, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {2, 0, 0, 465, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 0, 1493, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 75, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 355
    {3, 89, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 355
    {3, 95, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {35.0f, 0.0f, 100.0f}, {6.0f, 0.0f, 7.0f}},  // 355
    {3, 97, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 15.0f, 105.0f}, {9.0f, 110.0f, 7.0f}},  // 355
    {3, 102, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {50.0f, 0.0f, 100.0f}, {10.0f, -50.0f, 5.0f}},  // 355
    {4, 109, 82, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 294, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 15.0f, 95.0f}, {-10.0f, 90.0f, 173.0f}},  // 355
    {4, 299, 82, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 301, 0, 434, 0, 14, 0, 2, 0, 1.0f, 1.0f, 2.0f, {50.0f, 0.0f, 100.0f}, {-10.0f, 0.0f, 170.0f}},  // 355
    {4, 526, 134, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 544, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 15.0f, 105.0f}, {10.0f, 90.0f, 12.0f}},  // 355
    {3, 546, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 0.0f, 10.0f}},  // 355
    {2, 738, 0, 463, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {2, 757, 0, 341, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {2, 767, 0, 452, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 873, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {5.0f, 180.0f, 5.0f}},  // 355
    {4, 875, 134, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 355
    {3, 877, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {50.0f, 0.0f, 95.0f}, {6.0f, 0.0f, 7.0f}},  // 355
    {3, 877, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {40.0f, -15.0f, 90.0f}, {4.0f, 110.0f, 7.0f}},  // 355
    {3, 877, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {40.0f, -15.0f, 85.0f}, {4.0f, -50.0f, 6.0f}},  // 355
    {3, 1001, 180, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 355
    {3, 1029, 309, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 90.0f, 0.0f}},  // 355
    {1, 0, 2650, 0, 1200, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 0, 0, 466, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 10, 0, 467, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 75, 0, 459, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 76, 0, 468, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 82, 967, 469, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 92, 0, 444, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 100, 2600, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 224, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 356
    {3, 268, 405, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 356
    {3, 306, 331, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 356
    {3, 431, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 553, 2090, 470, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {2, 599, 0, 451, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 715, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -15.0f, 90.0f}, {180.0f, -30.0f, -10.0f}},  // 356
    {4, 732, 270, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 742, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {180.0f, 0.0f, -10.0f}},  // 356
    {3, 744, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {180.0f, 0.0f, -10.0f}},  // 356
    {3, 744, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, -15.0f, 80.0f}, {180.0f, 180.0f, -8.0f}},  // 356
    {3, 791, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, -15.0f, 75.0f}, {180.0f, 0.0f, -10.0f}},  // 356
    {3, 855, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 90.0f}, {0.0f, 0.0f, 0.0f}},  // 356
    {3, 1147, 410, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 90.0f, 0.0f}},  // 356
    {3, 1163, 430, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 356
    {1, 0, 2950, 0, 1069, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 0, 0, 466, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 75, 0, 459, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 100, 2140, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 133, 0, 444, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 449, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 619, 0, 452, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 628, 0, 323, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 632, 0, 92, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 746, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {35.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 15.0f}},  // 357
    {3, 746, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {180.0f, 0.0f, -10.0f}},  // 357
    {3, 746, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -15.0f, 100.0f}, {180.0f, -30.0f, 15.0f}},  // 357
    {3, 746, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 2.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 15.0f}},  // 357
    {2, 918, 0, 341, 0, 2, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 954, 2000, 461, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {2, 971, 0, 463, 0, 2, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {4, 1089, 214, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 1099, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, 0.0f, 60.0f}, {180.0f, 180.0f, 0.0f}},  // 357
    {3, 1102, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 0.0f, 85.0f}, {180.0f, -30.0f, 0.0f}},  // 357
    {3, 1129, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {35.0f, 0.0f, 85.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 1134, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 2.0f, {50.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {3, 1230, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 90.0f}, {0.0f, 0.0f, 0.0f}},  // 357
    {1, 0, 900, 0, 1077, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 358
    {2, 51, 0, 471, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 358
    {3, 100, 1100, 456, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 12.0f}, {0.0f, 0.0f, 0.0f}},  // 358
    {1, 900, 0, 0, 1078, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 358
    {1, 0, 10800, 0, 1078, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {2, 480, 0, 444, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {2, 500, 6500, 472, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {2, 500, 0, 473, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {3, 500, 6483, 69, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {30.0f, -30.0f, 5.0f}},  // 359
    {3, 500, 0, 448, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 10.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {3, 500, 6483, 422, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {-95.0f, 0.0f, 0.0f}},  // 359
    {3, 500, 5683, 69, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, -120.0f, -10.0f}},  // 359
    {3, 500, 0, 448, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 10.0f}, {0.0f, 0.0f, 0.0f}},  // 359
    {1, 0, 850, 0, 1208, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 360
    {2, 136, 0, 442, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 360
    {3, 150, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 360
    {3, 170, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 360
    {3, 170, 323, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -5.0f}, {0.0f, 0.0f, 0.0f}},  // 360
    {3, 265, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 10.0f}, {30.0f, 0.0f, 0.0f}},  // 360
    {1, 0, 1617, 0, 1207, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 361
    {1, 0, 900, 0, 1072, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 362
    {2, 51, 0, 471, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 362
    {3, 100, 1100, 456, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 12.0f}, {0.0f, 0.0f, 0.0f}},  // 362
    {1, 900, 0, 0, 1078, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 362
    {1, 0, 1500, 0, 1078, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 363
    {2, 480, 0, 444, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 363
    {2, 500, 6500, 472, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 363
    {2, 500, 0, 473, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 363
    {3, 500, 6483, 69, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 30.0f}, {30.0f, -30.0f, 5.0f}},  // 363
    {3, 500, 6483, 422, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {-95.0f, 0.0f, 0.0f}},  // 363
    {3, 500, 5683, 69, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, -120.0f, -10.0f}},  // 363
    {3, 500, 0, 448, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 10.0f}, {0.0f, 0.0f, 0.0f}},  // 363
    {1, 0, 2400, 0, 1076, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {2, 95, 0, 442, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 150, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 364
    {3, 170, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 170, 323, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 265, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {90.0f, 0.0f, 50.0f}, {30.0f, 0.0f, 0.0f}},  // 364
    {2, 390, 0, 474, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 610, 863, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 610, 728, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 618, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 0.6f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 90.0f}},  // 364
    {3, 642, 0, 434, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 90.0f}},  // 364
    {2, 784, 0, 475, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 977, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 0.6f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 90.0f}},  // 364
    {3, 1680, 289, 427, 0, 22, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 1680, 352, 426, 0, 22, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 364
    {3, 1699, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {30.0f, 0.0f, 50.0f}, {30.0f, 0.0f, 0.0f}},  // 364
    {3, 1699, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 0.6f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 90.0f}},  // 364
    {3, 1699, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.45f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 90.0f}},  // 364
    {1, 0, 900, 0, 1075, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 365
    {2, 110, 0, 442, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 365
    {3, 150, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 365
    {3, 170, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 365
    {3, 250, 0, 434, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 90.0f}},  // 365
    {1, 0, 900, 0, 1210, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 366
    {2, 27, 0, 476, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 366
    {3, 150, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 366
    {3, 170, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 366
    {3, 250, 0, 434, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 90.0f}},  // 366
    {1, 0, 1417, 0, 1211, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {2, 115, 0, 442, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 150, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, -90.0f}},  // 367
    {3, 170, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 170, 323, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -5.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 265, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 10.0f}, {30.0f, 0.0f, 0.0f}},  // 367
    {2, 639, 0, 476, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 747, 323, 426, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -5.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 747, 349, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 367
    {3, 792, 0, 434, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 90.0f}},  // 367
    {3, 821, 0, 423, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 10.0f}, {30.0f, 0.0f, 0.0f}},  // 367
    {1, 0, 2100, 0, 1079, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {3, 42, 961, 477, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {2, 252, 0, 478, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {3, 254, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {50.0f, -5.0f, 110.0f}, {-2.0f, 110.0f, 155.0f}},  // 368
    {4, 257, 121, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {3, 376, 0, 480, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 110.0f}, {0.0f, 0.0f, 155.0f}},  // 368
    {2, 495, 0, 481, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {3, 524, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {50.0f, -5.0f, 120.0f}, {0.0f, 150.0f, 33.0f}},  // 368
    {4, 532, 249, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 368
    {3, 633, 0, 482, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 120.0f}, {0.0f, 0.0f, 33.0f}},  // 368
    {1, 0, 2100, 0, 1079, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {3, 42, 961, 477, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {2, 166, 0, 451, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {2, 191, 0, 478, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {3, 254, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {50.0f, -5.0f, 110.0f}, {-2.0f, 110.0f, 155.0f}},  // 369
    {4, 257, 125, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {3, 297, 0, 462, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.1f, {80.0f, -5.0f, 110.0f}, {0.0f, -30.0f, 155.0f}},  // 369
    {3, 376, 0, 482, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 110.0f}, {0.0f, 0.0f, 155.0f}},  // 369
    {2, 393, 0, 483, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {2, 410, 0, 451, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {3, 524, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {50.0f, -5.0f, 120.0f}, {0.0f, 150.0f, 33.0f}},  // 369
    {4, 532, 249, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 369
    {3, 596, 0, 462, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.1f, {70.0f, -5.0f, 120.0f}, {0.0f, 0.0f, 30.0f}},  // 369
    {3, 633, 0, 482, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 120.0f}, {0.0f, 0.0f, 33.0f}},  // 369
    {1, 0, 2500, 0, 1084, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 370
    {3, 0, 650, 477, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 370
    {2, 52, 0, 92, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 370
    {2, 74, 0, 484, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 370
    {4, 117, 493, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 370
    {3, 232, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.6f, {30.0f, 10.0f, 120.0f}, {-5.0f, 100.0f, 95.0f}},  // 370
    {3, 250, 0, 482, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {180.0f, -5.0f, 120.0f}, {0.0f, 0.0f, 95.0f}},  // 370
    {1, 0, 2500, 0, 1084, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {3, 0, 650, 477, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {2, 42, 0, 442, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {2, 54, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {2, 101, 0, 483, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {4, 117, 493, 479, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 371
    {3, 241, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.6f, {30.0f, 10.0f, 120.0f}, {-5.0f, 150.0f, 95.0f}},  // 371
    {3, 317, 0, 482, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {180.0f, -5.0f, 120.0f}, {0.0f, 0.0f, 95.0f}},  // 371
    {1, 0, 2330, 0, 178, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 372
    {2, 0, 0, 485, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 372
    {1, 0, 2900, 0, 1217, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {2, 0, 0, 487, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {3, 198, 649, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {4, 264, 733, 489, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {2, 389, 0, 490, 0, 0, 0, 1, 0, 1.5f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {3, 446, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {2, 737, 2160, 492, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {3, 852, 0, 493, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {3, 992, 0, 494, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {2, 1006, 1890, 495, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 373
    {1, 0, 2900, 0, 1217, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {2, 0, 0, 487, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {3, 198, 649, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {4, 264, 733, 489, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {2, 389, 0, 490, 0, 0, 0, 1, 0, 1.5f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {3, 446, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {2, 737, 2160, 492, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {3, 851, 0, 496, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {3, 992, 0, 494, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {2, 1006, 1890, 495, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 374
    {1, 0, 2900, 0, 1217, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {2, 0, 0, 487, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 198, 649, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {4, 264, 733, 489, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {2, 389, 0, 490, 0, 0, 0, 1, 0, 1.5f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 446, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {2, 737, 2160, 492, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 850, 0, 496, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 850, 0, 497, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 850, 0, 498, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {2, 984, 1910, 495, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {3, 992, 0, 494, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 3.0f}, {0.0f, 0.0f, 0.0f}},  // 375
    {1, 0, 2000, 0, 1222, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 125, 0, 499, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 173, 1833, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {4, 184, 495, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 379, 0, 500, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 460, 0, 501, 0, 0, 0, 1, 0, 1.0f, 1.4f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 523, 0, 502, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 643, 1352, 469, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 858, 1045, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 376
    {3, 888, 1066, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 376
    {3, 944, 1019, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 0.0f}},  // 376
    {3, 993, 993, 503, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1625, 0, 490, 0, 0, 0, 1, 0, 1.5f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 1786, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1789, 0, 504, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 1961, 0, 505, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1962, 0, 506, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1968, 0, 507, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1974, 0, 508, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 1977, 0, 509, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 2000, 0, 510, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {150.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 2000, 0, 511, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 2701, 0, 512, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3243, 0, 513, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3246, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {1, 3330, 2100, 0, 1221, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {4, 3356, 184, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3365, 1900, 515, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 3414, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 0.0f, 90.0f}, {10.0f, 35.0f, 10.0f}},  // 376
    {2, 3427, 2500, 516, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3430, 1400, 517, 0, 0, 0, 1, 0, 0.75f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3430, 2100, 352, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3508, 1530, 518, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 3534, 0, 519, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 3568, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {2, 3702, 4000, 520, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {3, 3772, 0, 521, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 376
    {1, 0, 2000, 0, 1222, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 125, 0, 499, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 173, 1833, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {4, 184, 495, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 379, 0, 500, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 460, 0, 501, 0, 0, 0, 1, 0, 1.0f, 1.4f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 523, 0, 502, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 643, 1352, 469, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 858, 1045, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 377
    {3, 888, 1066, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 377
    {3, 944, 1019, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 0.0f}},  // 377
    {3, 993, 993, 503, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1625, 0, 490, 0, 0, 0, 1, 0, 1.5f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 1786, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1789, 0, 504, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 1961, 0, 505, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1962, 0, 506, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1968, 0, 507, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1974, 0, 508, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 1977, 0, 509, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 2000, 0, 510, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {150.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 2000, 0, 511, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 2701, 0, 512, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3243, 0, 513, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3246, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {1, 3330, 2100, 0, 1221, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {4, 3356, 184, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3365, 1900, 515, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 3414, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, 0.0f, 90.0f}, {10.0f, 35.0f, 10.0f}},  // 377
    {2, 3427, 2500, 516, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3430, 1400, 517, 0, 0, 0, 1, 0, 0.75f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3430, 2100, 352, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3508, 1500, 518, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 3534, 0, 519, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 3568, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {2, 3702, 4000, 520, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {3, 3772, 0, 521, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 377
    {1, 0, 2000, 0, 1086, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {2, 53, 0, 522, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {4, 170, 258, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {3, 177, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {3, 180, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -1.5f, {0.0f, 0.0f, 100.0f}, {0.0f, 180.0f, 0.0f}},  // 378
    {3, 264, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {0.0f, 0.0f, 130.0f}, {0.0f, 100.0f, -15.0f}},  // 378
    {3, 278, 0, 523, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {3, 285, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {0.0f, 0.0f, 130.0f}, {0.0f, 160.0f, 15.0f}},  // 378
    {3, 404, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -1.5f, {0.0f, 0.0f, 50.0f}, {0.0f, 180.0f, 0.0f}},  // 378
    {2, 462, 0, 92, 0, 3, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {4, 513, 258, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {2, 551, 0, 490, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {3, 796, 0, 524, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 378
    {3, 84, 1517, 525, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 379
    {3, 86, 1510, 526, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -10.0f}, {0.0f, 0.0f, 0.0f}},  // 380
    {4, 196, 1370, 527, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 380
    {1, 0, 3350, 0, 1087, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {3, 107, 1689, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 110, 0, 490, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {3, 232, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 413, 1700, 528, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {3, 426, 1968, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {10.0f, 0.0f, 0.0f}},  // 381
    {2, 452, 2500, 529, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {4, 458, 190, 530, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {3, 469, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -5.0f, 90.0f}, {0.0f, 160.0f, 5.0f}},  // 381
    {3, 492, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.25f, {65.0f, -25.0f, 80.0f}, {0.0f, 0.0f, 6.0f}},  // 381
    {3, 500, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 381
    {3, 542, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {75.0f, 15.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 381
    {3, 557, 0, 531, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {30.0f, 30.0f, 30.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 603, 2500, 532, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {3, 718, 830, 533, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 757, 2100, 534, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 783, 2100, 167, 0, 0, 0, 1, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {2, 1662, 0, 535, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 381
    {1, 0, 3350, 0, 1087, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {3, 107, 1689, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 110, 0, 490, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {3, 232, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 413, 0, 528, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {3, 426, 1968, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {10.0f, 0.0f, 0.0f}},  // 382
    {2, 452, 0, 529, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {4, 458, 190, 530, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {3, 469, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -5.0f, 90.0f}, {0.0f, 160.0f, 5.0f}},  // 382
    {3, 492, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.25f, {65.0f, -25.0f, 80.0f}, {0.0f, 0.0f, 6.0f}},  // 382
    {3, 500, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 382
    {3, 542, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {75.0f, 15.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 382
    {3, 557, 0, 531, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {30.0f, 30.0f, 30.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 603, 0, 532, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {3, 718, 830, 533, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 757, 0, 534, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 783, 0, 167, 0, 0, 0, 1, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 1662, 0, 535, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 382
    {2, 0, 0, 536, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 383
    {1, 0, 3667, 0, 1654, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 0, 0, 93, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 0, 0, 537, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 0, 0, 102, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {3, 11, 0, 355, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {3, 50, 0, 381, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, -15.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 142, 0, 538, 0, 0, 0, 0, 0, 0.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 187, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {4, 337, 238, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {2, 395, 0, 463, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 384
    {1, 0, 1700, 0, 1105, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {2, 0, 0, 304, 0, 0, 0, 1, 0, 1.0f, 1.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {3, 0, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {3, 0, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 385
    {3, 15, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {3, 19, 0, 540, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {4, 36, 238, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {3, 124, 0, 541, 0, 15, 0, 0, 0, 1.0f, 1.0f, 1.0f, {160.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 385
    {3, 124, 0, 104, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.25f, {180.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 385
    {2, 167, 2680, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 385
    {1, 0, 2950, 0, 1106, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 246, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 247, 0, 312, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {4, 274, 797, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 292, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 338, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 404, 0, 315, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 545, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 591, 0, 316, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 698, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 770, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 843, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 386
    {2, 877, 0, 317, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 907, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 1035, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 1229, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {4, 1286, 289, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 1321, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 1348, 2600, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 1348, 2700, 319, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {2, 1348, 2400, 543, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 1436, 0, 544, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 386
    {3, 1466, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 1466, 0, 541, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 386
    {3, 1500, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 386
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {2, 0, 0, 545, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {3, 0, 457, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 387
    {4, 71, 256, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {3, 131, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 15.0f, 85.0f}, {5.0f, 110.0f, 18.0f}},  // 387
    {3, 154, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.1f, {40.0f, 25.0f, 50.0f}, {10.0f, -30.0f, 18.0f}},  // 387
    {2, 156, 3900, 321, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {2, 186, 3200, 547, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {2, 1742, 0, 548, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 387
    {1, 0, 2750, 0, 1108, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 0, 0, 322, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 37, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {10.0f, 0.0f, 0.0f}},  // 388
    {3, 162, 649, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {4, 165, 259, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {4, 165, 259, 530, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 167, 1071, 549, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 335, 0, 324, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {4, 624, 294, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {4, 624, 883, 530, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 826, 0, 550, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 1065, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 0.55f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 1195, 0, 121, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {4, 1247, 272, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 1321, 2700, 327, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 1327, 2400, 352, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {2, 1327, 2400, 543, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 1456, 0, 544, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 75.0f}, {90.0f, 0.0f, 0.0f}},  // 388
    {3, 1459, 0, 541, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 1459, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 388
    {3, 1459, 256, 101, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {-90.0f, 0.0f, 0.0f}},  // 388
    {3, 1459, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 388
    {1, 0, 400, 0, 1111, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {3, 46, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {3, 56, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 81, 0, 328, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 151, 0, 329, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 170, 0, 551, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 170, 0, 167, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {3, 193, 99, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 272, 1200, 552, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 273, 1300, 333, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {2, 273, 2700, 553, 0, 0, 0, 1, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {3, 307, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.35f, {0.0f, 0.0f, 85.0f}, {0.0f, 150.0f, 36.0f}},  // 389
    {1, 400, 1800, 0, 1110, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 389
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {2, 0, 0, 111, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {3, 0, 457, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 390
    {2, 104, 0, 323, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {2, 131, 1700, 528, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {2, 131, 0, 554, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {3, 131, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 15.0f, 85.0f}, {5.0f, 110.0f, 18.0f}},  // 390
    {2, 150, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {2, 150, 1120, 555, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {3, 154, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.1f, {40.0f, 25.0f, 50.0f}, {10.0f, -30.0f, 18.0f}},  // 390
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {2, 1742, 0, 556, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 390
    {1, 0, 850, 0, 1118, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 43, 1352, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 76, 0, 331, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 78, 0, 332, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 80, 0, 333, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 97, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 97, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 102, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {250.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 102, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {100.0f, 0.0f, 85.0f}, {0.0f, 150.0f, 36.0f}},  // 391
    {3, 113, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 252, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.425f, {150.0f, 60.0f, 85.0f}, {-30.0f, 0.0f, -30.0f}},  // 391
    {3, 252, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {170.0f, 0.0f, 65.0f}, {0.0f, -130.0f, 0.0f}},  // 391
    {3, 266, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 269, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, 400.0f, 0.0f}, {0.0f, -110.0f, 0.0f}},  // 391
    {3, 269, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 40.0f, 70.0f}, {0.0f, -130.0f, 0.0f}},  // 391
    {2, 270, 0, 339, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 270, 0, 333, 0, 0, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 420, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 422, 0, 331, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 429, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, -100.0f, 70.0f}, {0.0f, 135.0f, 0.0f}},  // 391
    {3, 429, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, -400.0f, 0.0f}, {0.0f, 130.0f, 0.0f}},  // 391
    {3, 430, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -15.0f, 60.0f}, {0.0f, 135.0f, 0.0f}},  // 391
    {3, 437, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 535, 0, 339, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 535, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 557, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {125.0f, 0.0f, 70.0f}, {0.0f, -90.0f, 0.0f}},  // 391
    {3, 557, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {140.0f, 350.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 391
    {3, 560, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -50.0f, 50.0f}, {0.0f, -90.0f, 0.0f}},  // 391
    {3, 576, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 668, 1770, 341, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 729, 1310, 333, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 821, 0, 343, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.8f, {100.0f, 20.0f, 60.0f}, {0.0f, 180.0f, 0.0f}},  // 391
    {3, 821, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {500.0f, -30.0f, 0.0f}, {0.0f, 180.0f, 0.0f}},  // 391
    {3, 830, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 70.0f}, {0.0f, 180.0f, 0.0f}},  // 391
    {3, 844, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {1, 850, 2800, 0, 1117, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {3, 911, 0, 344, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {2, 2046, 0, 548, 0, 3, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 391
    {1, 0, 3500, 0, 1119, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {2, 7, 0, 345, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {4, 130, 221, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {3, 173, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 392
    {3, 197, 289, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {3, 210, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.2f, {40.0f, 0.0f, 110.0f}, {-5.0f, 150.0f, 62.0f}},  // 392
    {3, 227, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {20.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 62.0f}},  // 392
    {2, 399, 0, 347, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {3, 539, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {2, 584, 1700, 528, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {4, 622, 471, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {3, 649, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {50.0f, 0.0f, 90.0f}, {10.0f, 110.0f, 10.0f}},  // 392
    {3, 673, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.05f, {65.0f, 0.0f, 80.0f}, {10.0f, -10.0f, 6.0f}},  // 392
    {3, 681, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 392
    {3, 722, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {75.0f, 0.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 392
    {2, 1806, 0, 548, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 392
    {1, 0, 3500, 0, 1120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {3, 82, 967, 469, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 87, 0, 351, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {3, 100, 2600, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 116, 0, 557, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {3, 224, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 393
    {3, 268, 405, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 393
    {3, 306, 331, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 393
    {3, 431, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 596, 1770, 341, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {4, 656, 135, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 706, 1300, 558, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 706, 2100, 352, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {3, 715, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -15.0f, 90.0f}, {180.0f, -30.0f, -10.0f}},  // 393
    {3, 742, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {180.0f, 0.0f, -10.0f}},  // 393
    {3, 744, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {180.0f, 0.0f, -10.0f}},  // 393
    {3, 744, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, -15.0f, 80.0f}, {180.0f, 180.0f, -8.0f}},  // 393
    {3, 791, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, -15.0f, 75.0f}, {180.0f, 0.0f, -10.0f}},  // 393
    {3, 855, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 90.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {3, 1147, 410, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 90.0f, 0.0f}},  // 393
    {3, 1163, 430, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 393
    {2, 1294, 0, 353, 0, 3, 0, 1, 0, 3.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {2, 2185, 0, 548, 0, 3, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 393
    {1, 0, 3667, 0, 1654, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {2, 0, 0, 93, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {2, 0, 0, 537, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {2, 0, 0, 102, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {3, 11, 0, 355, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {3, 50, 0, 381, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, -15.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {2, 187, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {4, 337, 208, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {2, 395, 0, 463, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 396
    {1, 0, 3667, 0, 1654, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 0, 0, 93, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 0, 0, 537, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 0, 0, 102, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {3, 11, 0, 355, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {3, 50, 0, 381, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, -15.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 142, 0, 538, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 187, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {4, 337, 208, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {2, 422, 0, 463, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 397
    {1, 0, 4033, 0, 1798, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {4, 21, 587, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {3, 64, 638, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {3, 128, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 153, 0, 548, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 153, 0, 559, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 153, 0, 560, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 338, 0, 559, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 338, 0, 560, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 338, 0, 561, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 606, 0, 539, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 648, 0, 92, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 687, 0, 562, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 692, 0, 563, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {3, 710, 516, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {4, 720, 525, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {2, 2364, 0, 548, 0, 0, 0, 0, 0, 0.5f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 398
    {1, 0, 4033, 0, 1798, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {4, 21, 587, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {3, 64, 638, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 66, 0, 429, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {3, 128, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 153, 0, 559, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 153, 0, 560, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 153, 0, 548, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 327, 0, 561, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 327, 0, 463, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 332, 0, 559, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 332, 0, 560, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 606, 0, 539, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 644, 0, 562, 0, 0, 0, 0, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 648, 0, 92, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 648, 0, 563, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {3, 710, 516, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {4, 720, 525, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {2, 2364, 0, 548, 0, 0, 0, 0, 0, 0.5f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 399
    {1, 0, 2100, 0, 1126, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {2, 0, 0, 564, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {2, 0, 0, 312, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {3, 15, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {3, 77, 1723, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {2, 251, 0, 322, 0, 2, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {2, 251, 0, 304, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {4, 375, 368, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 400
    {3, 408, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {50.0f, -15.0f, 90.0f}, {180.0f, -60.0f, -10.0f}},  // 400
    {3, 436, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, -15.0f, 80.0f}, {180.0f, 180.0f, -8.0f}},  // 400
    {3, 440, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {180.0f, 0.0f, -10.0f}},  // 400
    {3, 474, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, -15.0f, 75.0f}, {180.0f, 0.0f, -10.0f}},  // 400
    {1, 0, 1400, 0, 733, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 402
    {1, 0, 1400, 0, 738, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 402
    {1, 20, 1400, 0, 1559, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 403
    {1, 20, 1400, 0, 1559, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 403
    {1, 0, 3533, 0, 1788, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 404
    {4, 426, 281, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 404
    {3, 439, 179, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 404
    {1, 0, 2150, 0, 1790, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 405
    {4, 337, 420, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 405
    {2, 343, 0, 548, 0, 0, 0, 1, 0, 1.2f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 405
    {2, 344, 0, 92, 0, 0, 0, 1, 0, 0.4f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 405
    {3, 360, 440, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 405
    {1, 0, 2400, 0, 1792, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {2, 144, 0, 565, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {4, 308, 774, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {3, 619, 265, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {2, 620, 0, 92, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {2, 620, 0, 562, 0, 0, 0, 0, 0, 0.7f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {2, 620, 0, 566, 0, 0, 0, 1, 0, 1.0f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 406
    {1, 0, 2400, 0, 1792, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 144, 0, 565, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 148, 0, 567, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {4, 308, 774, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {3, 619, 265, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 620, 0, 562, 0, 0, 0, 0, 0, 0.7f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 620, 0, 566, 0, 0, 0, 1, 0, 1.0f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 620, 0, 92, 0, 0, 0, 0, 0, 0.9f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {2, 620, 0, 552, 0, 0, 0, 0, 0, 0.55f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 407
    {1, 0, 3700, 0, 1794, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 159, 0, 567, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 163, 0, 568, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {4, 575, 231, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 589, 0, 566, 0, 0, 0, 1, 0, 1.0f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 589, 0, 562, 0, 0, 0, 0, 0, 0.7f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 589, 0, 552, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {2, 590, 0, 92, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {3, 590, 117, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 408
    {1, 0, 3700, 0, 1794, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 243, 0, 567, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 243, 0, 568, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {4, 575, 231, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 589, 0, 566, 0, 0, 0, 1, 0, 1.0f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 589, 0, 562, 0, 0, 0, 0, 0, 0.7f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 589, 0, 552, 0, 0, 0, 0, 0, 0.7f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {2, 590, 0, 92, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {3, 590, 117, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 409
    {1, 0, 3400, 0, 1128, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {2, 39, 0, 569, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {3, 113, 476, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {3, 115, 0, 570, 0, 7, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {3, 133, 251, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-50.0f, 50.0f, 0.0f}},  // 410
    {3, 179, 251, 69, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, -6.0f, 0.0f}, {30.0f, -60.0f, 0.0f}},  // 410
    {3, 213, 149, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {-20.0f, 10.0f, 0.0f}},  // 410
    {2, 444, 0, 571, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {2, 448, 0, 322, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {4, 659, 391, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {3, 697, 134, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 410
    {1, 0, 100, 0, 1129, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {2, 0, 0, 94, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {2, 0, 0, 572, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {2, 0, 0, 573, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {3, 0, 100, 574, 0, 7, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {3, 4, 0, 575, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {2, 34, 0, 576, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 411
    {1, 0, 1000, 0, 1397, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 412
    {1, 0, 700, 0, 1398, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 413
    {2, 58, 0, 577, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 413
    {1, 0, 2300, 0, 1402, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 414
    {1, 0, 1333, 0, 1396, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 415
    {1, 0, 1083, 0, 1396, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 416
    {2, 0, 0, 360, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {3, 0, 0, 578, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {3, 0, 846, 579, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {1, 10, 1400, 0, 1559, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {3, 36, 0, 540, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {2, 38, 0, 364, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 417
    {1, 0, 2967, 0, 1135, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 418
    {4, 172, 140, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 418
    {1, 0, 2967, 0, 1630, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 419
    {4, 172, 140, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 419
    {1, 0, 2967, 0, 1628, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 420
    {4, 172, 140, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 420
    {1, 0, 3000, 0, 1634, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 421
    {4, 239, 249, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 421
    {1, 0, 3333, 0, 1637, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 422
    {4, 194, 308, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 422
    {1, 0, 3200, 0, 1640, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 423
    {4, 374, 437, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 423
    {1, 0, 3200, 0, 1640, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 424
    {4, 374, 437, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 424
    {1, 0, 1400, 0, 1136, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 425
    {3, 95, 0, 580, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {20.0f, 10.0f, 120.0f}, {0.0f, 135.0f, 70.0f}},  // 425
    {4, 113, 94, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 425
    {3, 131, 80, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 425
    {3, 263, 0, 580, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {25.0f, -15.0f, 115.0f}, {7.0f, 90.0f, 130.0f}},  // 425
    {4, 272, 135, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 425
    {3, 285, 101, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 425
    {1, 0, 1500, 0, 1137, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 426
    {3, 143, 606, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 426
    {4, 169, 174, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 426
    {3, 181, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -20.0f}, {0.0f, 0.0f, 0.0f}},  // 426
    {3, 191, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.6f, {10.0f, 0.0f, 120.0f}, {20.0f, 0.0f, -30.0f}},  // 426
    {4, 563, 210, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 426
    {3, 585, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.6f, {10.0f, 0.0f, 140.0f}, {20.0f, 0.0f, 50.0f}},  // 426
    {1, 0, 2800, 0, 1138, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 427
    {4, 235, 260, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 427
    {4, 620, 95, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 427
    {1, 0, 1750, 0, 1139, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 428
    {3, 298, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 428
    {3, 341, 256, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 428
    {3, 342, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.6f, {10.0f, 0.0f, 100.0f}, {0.0f, 135.0f, 33.0f}},  // 428
    {4, 344, 228, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 428
    {3, 358, 0, 580, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {25.0f, 10.0f, 93.5f}, {0.0f, 135.0f, 33.0f}},  // 428
    {1, 0, 1983, 0, 1175, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {2, 0, 0, 581, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {2, 0, 0, 582, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {3, 4, 435, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {3, 9, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {3, 13, 0, 434, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 90.0f}},  // 429
    {2, 38, 0, 583, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {2, 49, 0, 584, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {2, 447, 0, 585, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 429
    {1, 0, 250, 0, 1176, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {2, 0, 0, 586, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {2, 0, 0, 587, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {3, 5, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {3, 10, 0, 588, 0, 21, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {3, 127, 123, 427, 0, 24, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 430
    {1, 0, 3800, 0, 1182, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 0, 0, 589, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 0, 0, 466, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {3, 134, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {3, 140, 1759, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 473, 0, 590, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 473, 0, 591, 0, 0, 0, 0, 0, 1.5f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 479, 0, 572, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {4, 861, 144, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {3, 869, 133, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 909, 0, 566, 0, 0, 0, 1, 0, 0.6f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 909, 0, 592, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 909, 0, 463, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {2, 909, 0, 593, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 431
    {3, 909, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.05f, {70.0f, 5.0f, 80.0f}, {0.0f, -30.0f, 8.0f}},  // 431
    {3, 909, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.4f, {45.0f, 15.0f, 90.0f}, {1.0f, 110.0f, 8.0f}},  // 431
    {3, 909, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 7.0f}},  // 431
    {1, 0, 3800, 0, 1182, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 0, 0, 589, 0, 0, 0, 0, 0, 0.8f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 39, 0, 466, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {3, 140, 1759, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 473, 0, 591, 0, 0, 0, 0, 0, 1.5f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 473, 0, 590, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 479, 0, 572, 0, 0, 0, 0, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {4, 861, 144, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {3, 869, 133, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 909, 0, 566, 0, 0, 0, 1, 0, 0.6f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 909, 0, 463, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 909, 0, 592, 0, 0, 0, 0, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {2, 909, 0, 593, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 432
    {3, 909, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.05f, {70.0f, 5.0f, 80.0f}, {0.0f, -30.0f, 8.0f}},  // 432
    {3, 909, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.4f, {45.0f, 15.0f, 90.0f}, {1.0f, 110.0f, 8.0f}},  // 432
    {3, 909, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 7.0f}},  // 432
    {1, 0, 3200, 0, 1648, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 433
    {2, 132, 0, 594, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 433
    {2, 164, 0, 566, 0, 0, 0, 1, 0, 0.8f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 433
    {4, 200, 513, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 433
    {3, 246, 153, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 433
    {1, 0, 3200, 0, 1647, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 434
    {2, 132, 0, 594, 0, 0, 0, 0, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 434
    {4, 209, 513, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 434
    {3, 253, 157, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 434
    {1, 0, 3760, 0, 1650, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {2, 144, 0, 565, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {4, 552, 310, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {3, 571, 289, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {2, 572, 0, 92, 0, 0, 0, 0, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {2, 574, 0, 562, 0, 0, 0, 0, 0, 0.7f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 435
    {1, 0, 1650, 0, 1183, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 436
    {2, 180, 0, 424, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 436
    {3, 193, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 436
    {3, 220, 244, 269, 0, 22, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 436
    {2, 222, 0, 595, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 436
    {3, 272, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.3f, {0.0f, 0.0f, 100.0f}, {-25.0f, 0.0f, 30.0f}},  // 436
    {1, 0, 1417, 0, 1186, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 437
    {1, 0, 583, 0, 1187, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 438
    {1, 0, 1267, 0, 1185, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 439
    {4, 259, 168, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 439
    {4, 536, 62, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 439
    {4, 839, 151, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 439
    {1, 0, 1267, 0, 1185, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 440
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 440
    {4, 259, 168, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 440
    {4, 536, 62, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 440
    {4, 839, 151, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 440
    {1, 0, 150, 0, 1191, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {1, 150, 3050, 0, 1190, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {2, 150, 0, 102, 0, 0, 0, 1, 0, 0.5f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {2, 150, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {2, 150, 0, 92, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {4, 150, 119, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 441
    {1, 0, 150, 0, 1191, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {1, 150, 3050, 0, 1190, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {2, 150, 0, 102, 0, 0, 0, 1, 0, 0.5f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {2, 150, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {2, 150, 0, 92, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {4, 150, 119, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 442
    {1, 0, 2650, 0, 1192, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 29, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 72, 0, 595, 0, 0, 0, 1, 0, 1.0f, 1.4f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 72, 0, 463, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 290, 0, 437, 0, 0, 0, 1, 0, 0.8f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {4, 325, 336, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 412, 0, 539, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 501, 0, 92, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 501, 0, 564, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {2, 501, 0, 539, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {4, 616, 349, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {3, 641, 258, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 443
    {3, 688, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.7f, {0.0f, 0.0f, 120.0f}, {22.0f, 0.0f, -60.0f}},  // 443
    {3, 728, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {25.0f, 0.0f, 130.0f}, {20.0f, 60.0f, -60.0f}},  // 443
    {3, 757, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.5f, {0.0f, -20.0f, 105.0f}, {22.0f, 90.0f, -60.0f}},  // 443
    {1, 0, 2650, 0, 1192, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 29, 0, 93, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 72, 0, 463, 0, 0, 0, 1, 0, 0.6f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 72, 0, 595, 0, 0, 0, 1, 0, 1.0f, 1.4f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 100, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 290, 0, 437, 0, 0, 0, 1, 0, 0.8f, 0.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {4, 325, 336, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 412, 0, 539, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 501, 0, 564, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 501, 0, 92, 0, 0, 0, 1, 0, 0.8f, 0.85f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {2, 501, 0, 539, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {4, 616, 349, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {3, 641, 258, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 444
    {3, 688, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.7f, {0.0f, 0.0f, 120.0f}, {22.0f, 0.0f, -60.0f}},  // 444
    {3, 728, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {25.0f, 0.0f, 130.0f}, {20.0f, 60.0f, -60.0f}},  // 444
    {3, 757, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.5f, {0.0f, -20.0f, 105.0f}, {22.0f, 90.0f, -60.0f}},  // 444
    {1, 0, 3000, 0, 1193, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {2, 178, 0, 596, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {2, 179, 0, 597, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {3, 259, 191, 269, 0, 22, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {3, 436, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {3, 571, 289, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {2, 614, 0, 598, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {2, 617, 0, 566, 0, 0, 0, 1, 0, 0.6f, 0.7f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {3, 638, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {40.0f, 0.0f, 150.0f}, {10.0f, 60.0f, -65.0f}},  // 445
    {4, 641, 226, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {3, 688, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.7f, {30.0f, 0.0f, 135.0f}, {10.0f, 0.0f, -65.0f}},  // 445
    {2, 703, 0, 599, 0, 0, 0, 1, 0, 0.75f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 445
    {1, 0, 3000, 0, 1193, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {2, 69, 0, 429, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {3, 259, 191, 269, 0, 22, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {2, 281, 0, 596, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {2, 288, 0, 597, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {3, 436, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {3, 571, 289, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {2, 627, 0, 598, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {2, 629, 0, 566, 0, 0, 0, 1, 0, 0.6f, 0.7f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {3, 638, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {40.0f, 0.0f, 150.0f}, {10.0f, 60.0f, -65.0f}},  // 446
    {4, 641, 226, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {3, 688, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, -1.7f, {30.0f, 0.0f, 135.0f}, {10.0f, 0.0f, -65.0f}},  // 446
    {2, 703, 0, 599, 0, 0, 0, 1, 0, 0.75f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 446
    {1, 0, 3050, 0, 1194, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {2, 0, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {4, 153, 143, 514, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {3, 155, 144, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {2, 195, 0, 566, 0, 0, 0, 1, 0, 1.0f, 0.8f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {2, 195, 0, 92, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 447
    {3, 243, 0, 580, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.22f, {40.0f, 0.0f, 90.0f}, {-9.0f, 100.0f, 180.0f}},  // 447
    {1, 0, 2000, 0, 1626, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 448
    {2, 0, 0, 600, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 448
    {4, 98, 112, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 448
    {3, 143, 66, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 448
    {1, 0, 2060, 0, 1632, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 449
    {2, 0, 0, 600, 0, 0, 0, 0, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 449
    {4, 24, 264, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 449
    {3, 110, 177, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 449
    {1, 0, 2110, 0, 1635, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 450
    {2, 49, 0, 552, 0, 3, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 450
    {4, 129, 434, 134, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 450
    {3, 144, 177, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 450
    {1, 0, 800, 0, 1226, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 451
    {1, 0, 850, 0, 1227, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 452
    {3, 238, 1822, 601, 0, 7, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 452
    {3, 619, 979, 383, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -10.0f}, {0.0f, 0.0f, 0.0f}},  // 453
    {3, 796, 795, 384, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 453
    {4, 796, 796, 385, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 453
    {1, 0, 1700, 0, 1239, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {2, 641, 0, 602, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {3, 700, 0, 603, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {3, 700, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {3, 702, 0, 604, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 3.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {3, 748, 198, 605, 0, 0, 0, 22, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 454
    {1, 0, 2000, 0, 1282, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 455
    {2, 243, 0, 606, 0, 34, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 455
    {2, 684, 0, 607, 0, 34, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 455
    {1, 0, 2000, 0, 1283, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 456
    {2, 243, 0, 606, 0, 34, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 456
    {2, 684, 0, 607, 0, 34, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 456
    {3, 796, 795, 608, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 457
    {3, 796, 795, 609, 0, 21, 0, 14, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 457
    {4, 796, 796, 610, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 457
    {1, 0, 1200, 0, 1228, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 458
    {4, 152, 343, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 458
    {2, 157, 0, 612, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 458
    {1, 0, 1050, 0, 1229, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 459
    {2, 231, 0, 612, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 459
    {4, 241, 237, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 459
    {1, 0, 1600, 0, 1230, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 460
    {4, 225, 223, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 460
    {2, 231, 0, 612, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 460
    {1, 0, 3250, 0, 1232, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {2, 53, 0, 354, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {2, 302, 0, 613, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 308, 0, 614, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 311, 538, 615, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 315, 685, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {-50.0f, -120.0f, 0.0f}},  // 461
    {2, 348, 0, 295, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {2, 352, 0, 294, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {2, 354, 0, 616, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 362, 0, 617, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 362, 480, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, -20.0f}, {70.0f, 120.0f, -20.0f}},  // 461
    {2, 435, 0, 618, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 461
    {3, 511, 685, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {70.0f, 60.0f, 0.0f}},  // 461
    {3, 771, 480, 297, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 20.0f}, {70.0f, -30.0f, -20.0f}},  // 461
    {1, 0, 500, 0, 1233, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 462
    {2, 106, 0, 619, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 462
    {2, 106, 0, 354, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 462
    {2, 106, 0, 620, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 462
    {1, 0, 700, 0, 1238, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 463
    {2, 43, 0, 621, 0, 34, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 463
    {3, 46, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 463
    {3, 158, 0, 603, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 463
    {1, 0, 1700, 0, 1239, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {2, 641, 0, 602, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {3, 700, 0, 603, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {3, 700, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {3, 702, 0, 604, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 3.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {3, 748, 198, 622, 0, 0, 0, 22, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 464
    {1, 0, 1700, 0, 1105, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {2, 0, 0, 304, 0, 0, 0, 1, 0, 1.0f, 1.9f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {3, 0, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {3, 0, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 465
    {3, 15, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {3, 19, 0, 540, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {4, 36, 238, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {3, 124, 0, 541, 0, 15, 0, 0, 0, 1.0f, 1.0f, 1.0f, {160.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 465
    {3, 124, 0, 104, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.25f, {180.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 465
    {2, 167, 1300, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 465
    {1, 0, 2950, 0, 1106, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {4, 274, 797, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 275, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 279, 0, 312, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 292, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 338, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 443, 0, 315, 0, 0, 0, 1, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 545, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 615, 0, 316, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 714, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 789, 0, 311, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 843, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 466
    {2, 900, 0, 317, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 907, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 1035, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 1229, 0, 92, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {4, 1286, 289, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 1321, 256, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 1348, 0, 319, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 1348, 0, 543, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {2, 1348, 0, 308, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 1436, 0, 544, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 100.0f}, {90.0f, 0.0f, 0.0f}},  // 466
    {3, 1466, 0, 542, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 1466, 0, 541, 0, 29, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 466
    {3, 1500, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 466
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {2, 0, 0, 545, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {3, 0, 457, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 467
    {4, 71, 256, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {3, 131, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 15.0f, 85.0f}, {5.0f, 110.0f, 18.0f}},  // 467
    {3, 154, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.1f, {40.0f, 25.0f, 50.0f}, {10.0f, -30.0f, 18.0f}},  // 467
    {2, 156, 3900, 321, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {2, 186, 3200, 547, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {2, 1742, 0, 623, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 467
    {1, 0, 2750, 0, 1108, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 0, 0, 322, 0, 0, 0, 0, 0, 1.0f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 37, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {10.0f, 0.0f, 0.0f}},  // 468
    {3, 162, 649, 488, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {4, 165, 259, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {4, 165, 259, 530, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 167, 1071, 549, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 335, 0, 324, 0, 0, 0, 0, 0, 1.0f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {4, 624, 294, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {4, 624, 883, 530, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 826, 0, 550, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 1065, 0, 491, 0, 21, 0, 6, 0, 1.0f, 1.0f, 0.55f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 1195, 0, 121, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {4, 1247, 272, 310, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 1323, 2700, 327, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 1327, 2400, 543, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {2, 1327, 0, 352, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 1456, 0, 544, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 75.0f}, {90.0f, 0.0f, 0.0f}},  // 468
    {3, 1459, 0, 541, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 1459, 0, 542, 0, 0, 0, 4, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 75.0f}, {0.0f, 0.0f, 0.0f}},  // 468
    {3, 1459, 256, 101, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {-90.0f, 0.0f, 0.0f}},  // 468
    {3, 1459, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 100.0f}, {0.0f, 90.0f, 30.0f}},  // 468
    {1, 0, 400, 0, 1111, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {3, 46, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {3, 56, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 81, 0, 328, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 151, 0, 329, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 170, 0, 551, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 170, 0, 167, 0, 0, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {3, 193, 99, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 272, 0, 552, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 273, 0, 624, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 273, 0, 625, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {3, 307, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.35f, {0.0f, 0.0f, 85.0f}, {0.0f, 150.0f, 36.0f}},  // 469
    {1, 400, 1800, 0, 1110, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {2, 1403, 0, 623, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 469
    {1, 0, 3100, 0, 1107, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {2, 0, 0, 111, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {3, 0, 457, 101, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {80.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {3, 7, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 470
    {2, 104, 0, 323, 0, 0, 0, 0, 0, 1.3f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {2, 131, 0, 624, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {2, 131, 1700, 528, 0, 0, 0, 0, 0, 1.0f, 1.1f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {3, 131, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 15.0f, 85.0f}, {5.0f, 110.0f, 18.0f}},  // 470
    {2, 150, 0, 555, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {2, 150, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {3, 154, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.1f, {40.0f, 25.0f, 50.0f}, {10.0f, -30.0f, 18.0f}},  // 470
    {3, 304, 295, 305, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {2, 1742, 0, 623, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 470
    {1, 0, 850, 0, 1118, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 43, 1352, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 78, 0, 332, 0, 3, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 80, 0, 333, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 80, 0, 333, 0, 0, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 97, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 97, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 102, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {250.0f, 0.0f, 65.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 102, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {100.0f, 0.0f, 85.0f}, {0.0f, 150.0f, 36.0f}},  // 471
    {3, 113, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 252, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.425f, {150.0f, 60.0f, 85.0f}, {-30.0f, 0.0f, -30.0f}},  // 471
    {3, 252, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {170.0f, 0.0f, 65.0f}, {0.0f, -130.0f, 0.0f}},  // 471
    {3, 266, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 269, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, 400.0f, 0.0f}, {0.0f, -110.0f, 0.0f}},  // 471
    {3, 269, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 40.0f, 70.0f}, {0.0f, -130.0f, 0.0f}},  // 471
    {2, 270, 0, 339, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 270, 0, 333, 0, 0, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 420, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 422, 0, 331, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -200.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 429, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, -100.0f, 70.0f}, {0.0f, 135.0f, 0.0f}},  // 471
    {3, 429, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {450.0f, -400.0f, 0.0f}, {0.0f, 130.0f, 0.0f}},  // 471
    {3, 430, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -15.0f, 60.0f}, {0.0f, 135.0f, 0.0f}},  // 471
    {3, 437, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 535, 0, 339, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 535, 0, 333, 0, 3, 0, 1, 0, 0.0f, 1.3f, 1.0f, {0.0f, 300.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 557, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {125.0f, 0.0f, 70.0f}, {0.0f, -90.0f, 0.0f}},  // 471
    {3, 557, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {140.0f, 350.0f, 0.0f}, {0.0f, -90.0f, 0.0f}},  // 471
    {3, 560, 0, 336, 0, 14, 0, 0, 0, 1.0f, 1.0f, 2.0f, {120.0f, -50.0f, 50.0f}, {0.0f, -90.0f, 0.0f}},  // 471
    {3, 576, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 668, 0, 341, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 729, 1310, 333, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, -10.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 821, 0, 343, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.8f, {100.0f, 20.0f, 60.0f}, {0.0f, 180.0f, 0.0f}},  // 471
    {3, 821, 0, 335, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {500.0f, -30.0f, 0.0f}, {0.0f, 180.0f, 0.0f}},  // 471
    {3, 830, 0, 334, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {100.0f, 0.0f, 70.0f}, {0.0f, 180.0f, 0.0f}},  // 471
    {3, 844, 0, 338, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {200.0f, 0.0f, 60.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {1, 850, 2800, 0, 1117, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {3, 911, 0, 344, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {2, 2046, 0, 623, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 471
    {1, 0, 3500, 0, 1119, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {2, 7, 0, 345, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {4, 130, 221, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {3, 173, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {10.0f, 0.0f, 13.0f}},  // 472
    {3, 197, 289, 435, 0, 23, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {3, 210, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.2f, {40.0f, 0.0f, 110.0f}, {-5.0f, 150.0f, 62.0f}},  // 472
    {3, 227, 0, 337, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {20.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 62.0f}},  // 472
    {2, 433, 0, 347, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {3, 539, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {2, 594, 0, 528, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {4, 622, 471, 108, 0, 16, 17, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {2, 626, 0, 626, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {3, 649, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {50.0f, 0.0f, 90.0f}, {10.0f, 110.0f, 10.0f}},  // 472
    {3, 673, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.05f, {65.0f, 0.0f, 80.0f}, {10.0f, -10.0f, 6.0f}},  // 472
    {3, 681, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {10.0f, 180.0f, 15.0f}},  // 472
    {3, 722, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {75.0f, 0.0f, 75.0f}, {6.0f, 110.0f, 7.0f}},  // 472
    {2, 1789, 0, 623, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 472
    {1, 0, 3500, 0, 1120, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {3, 82, 967, 469, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 87, 0, 351, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {3, 100, 2600, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 116, 0, 557, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {3, 224, 471, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 40.0f}, {0.0f, 90.0f, 0.0f}},  // 473
    {3, 268, 405, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 473
    {3, 306, 331, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 90.0f, 0.0f}},  // 473
    {3, 431, 0, 443, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 596, 0, 341, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {4, 656, 135, 108, 0, 21, 33, 0, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 706, 0, 352, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 706, 0, 558, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {3, 715, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.75f, {50.0f, -15.0f, 90.0f}, {180.0f, -30.0f, -10.0f}},  // 473
    {3, 742, 0, 337, 0, 14, 0, 0, 0, 1.0f, 1.0f, -2.0f, {50.0f, 0.0f, 100.0f}, {180.0f, 0.0f, -10.0f}},  // 473
    {3, 744, 0, 32, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {40.0f, 0.0f, 70.0f}, {180.0f, 0.0f, -10.0f}},  // 473
    {3, 744, 0, 462, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.3f, {65.0f, -15.0f, 80.0f}, {180.0f, 180.0f, -8.0f}},  // 473
    {3, 791, 0, 348, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.15f, {75.0f, -15.0f, 75.0f}, {180.0f, 0.0f, -10.0f}},  // 473
    {3, 855, 0, 423, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.3f, {15.0f, 0.0f, 90.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {3, 1147, 410, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 85.0f}, {0.0f, 90.0f, 0.0f}},  // 473
    {3, 1163, 430, 69, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 55.0f}, {0.0f, 90.0f, 0.0f}},  // 473
    {2, 1294, 0, 353, 0, 3, 0, 1, 0, 3.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 2185, 0, 623, 0, 3, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 473
    {2, 0, 0, 354, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 474
    {1, 0, 2700, 0, 1260, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {2, 0, 0, 93, 0, 0, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {2, 0, 0, 102, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {3, 11, 0, 355, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {3, 50, 0, 381, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.0f, {100.0f, -15.0f, 100.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {2, 187, 0, 539, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {4, 351, 447, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {2, 395, 0, 619, 0, 0, 0, 1, 0, 0.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {2, 395, 0, 463, 0, 0, 0, 1, 0, 0.6f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {3, 452, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {30.0f, 10.0f, 145.0f}, {5.0f, 135.0f, 85.0f}},  // 475
    {3, 550, 0, 627, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {195.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 475
    {1, 0, 2650, 0, 1261, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 31, 0, 619, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 34, 0, 628, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {3, 247, 49, 629, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 257, 0, 630, 0, 3, 0, 1, 0, 1.3f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 467, 0, 612, 0, 3, 0, 1, 0, 1.2f, 1.2f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {3, 488, 56, 629, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 662, 0, 618, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {4, 675, 488, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {3, 685, 203, 631, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 476
    {2, 711, 3500, 632, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 712, 2700, 633, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 714, 2700, 613, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {3, 807, 0, 634, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {190.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 476
    {2, 0, 0, 354, 0, 0, 0, 1, 0, 0.8f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 477
    {1, 0, 3400, 0, 1262, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {4, 245, 574, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 295, 0, 635, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 352, 0, 636, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {3, 452, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 10.0f, 165.0f}, {0.0f, 120.0f, 85.0f}},  // 478
    {2, 468, 0, 625, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 500, 0, 637, 0, 35, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 518, 0, 357, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {3, 550, 0, 627, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {195.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 566, 0, 612, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {4, 1261, 574, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1309, 0, 636, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1313, 0, 619, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1313, 0, 635, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {3, 1488, 0, 453, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {0.0f, 10.0f, 100.0f}, {0.0f, 120.0f, -85.0f}},  // 478
    {2, 1524, 0, 638, 0, 35, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1526, 0, 632, 0, 35, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1530, 0, 592, 0, 35, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {2, 1531, 0, 613, 0, 35, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {3, 1542, 0, 634, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {190.0f, 0.0f, 5.0f}, {0.0f, 0.0f, 0.0f}},  // 478
    {1, 0, 2100, 0, 1263, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 479
    {2, 32, 0, 357, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 479
    {4, 404, 488, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 479
    {2, 486, 0, 619, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 479
    {3, 520, 229, 631, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 479
    {2, 586, 0, 636, 0, 3, 0, 1, 0, 1.5f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 479
    {3, 595, 0, 627, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {140.0f, -40.0f, 0.0f}, {0.0f, 7.0f, 0.0f}},  // 479
    {1, 0, 800, 0, 1264, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 480
    {2, 181, 0, 639, 0, 3, 0, 1, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 480
    {2, 181, 0, 640, 0, 3, 0, 1, 0, 1.2f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 480
    {1, 0, 99000, 0, 1265, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 481
    {1, 0, 200, 0, 1266, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 482
    {2, 67, 0, 641, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 482
    {2, 0, 0, 360, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {3, 0, 0, 578, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {3, 0, 846, 579, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {3, 0, 0, 32, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {1, 10, 1400, 0, 1559, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {3, 36, 0, 540, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {2, 38, 0, 364, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 483
    {1, 0, 2467, 0, 1267, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 484
    {4, 138, 211, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 484
    {1, 0, 3200, 0, 1268, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 485
    {4, 157, 205, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 485
    {1, 0, 1650, 0, 1269, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 486
    {4, 161, 140, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 486
    {4, 366, 161, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 486
    {1, 0, 2200, 0, 1270, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 487
    {4, 203, 479, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 487
    {1, 0, 1650, 0, 1271, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 488
    {4, 218, 488, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 488
    {3, 299, 203, 631, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 488
    {1, 0, 2350, 0, 1272, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 489
    {4, 351, 395, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 489
    {3, 431, 191, 631, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 489
    {1, 0, 2400, 0, 1273, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 490
    {4, 276, 597, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 490
    {3, 620, 123, 631, 0, 0, 0, 14, 0, 1.0f, 1.0f, 1.0f, {20.0f, 0.0f, 180.0f}, {-90.0f, 0.0f, 0.0f}},  // 490
    {1, 0, 2000, 0, 1282, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 491
    {2, 243, 0, 642, 0, 34, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 491
    {2, 684, 0, 632, 0, 34, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 491
    {1, 0, 2000, 0, 1283, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 492
    {2, 243, 0, 642, 0, 34, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 492
    {1, 0, 2000, 0, 1284, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 0, 0, 643, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 0, 0, 644, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 179, 0, 645, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 224, 1178, 646, 0, 12, 0, 2, 0, 1.0f, 1.0f, 1.0f, {15.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 594, 0, 647, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 1033, 0, 648, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 1395, 0, 649, 0, 12, 0, 0, 0, 1.0f, 1.0f, 0.6f, {20.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 1424, 0, 650, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 1454, 0, 651, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 1902, 0, 652, 0, 5, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 1937, 0, 653, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 1937, 0, 654, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 100.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 2414, 0, 655, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 2980, 0, 656, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {50.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {1, 3000, 3550, 0, 1240, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 3193, 0, 657, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 3240, 360, 658, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 3824, 0, 659, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 3824, 0, 660, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {3, 5260, 0, 661, 0, 0, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {2, 5927, 0, 662, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 493
    {1, 0, 3800, 0, 1287, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 494
    {3, 389, 0, 491, 0, 0, 0, 12, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 6.0f}, {0.0f, 0.0f, 0.0f}},  // 494
    {3, 578, 190, 367, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 494
    {3, 586, 0, 337, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 30.0f, 100.0f}, {0.0f, 0.0f, -15.0f}},  // 494
    {3, 612, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {125.0f, 20.0f, 100.0f}, {0.0f, 100.0f, -15.0f}},  // 494
    {3, 681, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {100.0f, 40.0f, 100.0f}, {-5.0f, 100.0f, 0.0f}},  // 494
    {3, 721, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {100.0f, 45.0f, 90.0f}, {0.0f, 100.0f, -5.0f}},  // 494
    {3, 880, 190, 367, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 130.0f}, {0.0f, 0.0f, 0.0f}},  // 494
    {3, 898, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {100.0f, 0.0f, 85.0f}, {0.0f, 80.0f, 20.0f}},  // 494
    {3, 932, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {100.0f, 10.0f, 85.0f}, {0.0f, 90.0f, -10.0f}},  // 494
    {3, 957, 0, 337, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 17.0f}},  // 494
    {3, 1018, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {100.0f, 5.0f, 85.0f}, {5.0f, 100.0f, 15.0f}},  // 494
    {3, 1348, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {50.0f, 0.0f, 85.0f}, {0.0f, 90.0f, -142.0f}},  // 494
    {3, 1613, 0, 453, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.45f, {70.0f, 0.0f, 85.0f}, {15.0f, 90.0f, -40.0f}},  // 494
    {2, 2003, 0, 636, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 494
    {3, 2072, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.7f, {30.0f, 20.0f, 85.0f}, {0.0f, 120.0f, 0.0f}},  // 494
    {3, 2072, 0, 454, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.25f, {80.0f, 10.0f, 70.0f}, {0.0f, -30.0f, 0.0f}},  // 494
    {1, 0, 2000, 0, 1288, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {2, 273, 0, 663, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {2, 296, 0, 664, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {2, 409, 0, 613, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {2, 409, 0, 665, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {2, 409, 0, 666, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {4, 435, 261, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 495
    {3, 484, 0, 546, 0, 14, 0, 2, 0, 1.0f, 1.0f, 1.5f, {10.0f, 23.0f, 110.0f}, {-7.0f, 120.0f, -40.0f}},  // 495
    {1, 0, 2300, 0, 1289, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {2, 0, 1500, 667, 0, 0, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {2, 0, 0, 641, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {2, 0, 0, 668, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {2, 0, 0, 370, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {3, 118, 0, 371, 0, 5, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {2, 1472, 0, 372, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 496
    {1, 0, 2100, 0, 1290, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 497
    {2, 32, 0, 669, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 497
    {2, 297, 1800, 670, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 497
    {3, 298, 1481, 377, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {90.0f, 0.0f, 0.0f}},  // 497
    {2, 320, 1800, 324, 0, 3, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 497
    {3, 358, 576, 671, 0, 0, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 110.0f}, {90.0f, 0.0f, 0.0f}},  // 497
    {2, 987, 2000, 672, 0, 3, 0, 1, 0, 0.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 497
    {1, 0, 4300, 0, 1291, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 71, 0, 638, 0, 36, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 74, 0, 612, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 75, 0, 636, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {4, 138, 125, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {3, 151, 0, 546, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.51f, {0.0f, -20.0f, 100.0f}, {0.0f, 140.0f, 142.0f}},  // 498
    {3, 184, 0, 673, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 80.0f}, {0.0f, 0.0f, 140.0f}},  // 498
    {2, 370, 0, 636, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 378, 0, 638, 0, 36, 0, 1, 0, 1.0f, 1.3f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 386, 0, 612, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {4, 429, 217, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {3, 465, 0, 546, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.5f, {40.0f, 0.0f, 90.0f}, {0.0f, 90.0f, -10.0f}},  // 498
    {3, 513, 0, 673, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 80.0f}, {0.0f, 0.0f, -10.0f}},  // 498
    {2, 819, 0, 664, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 1485, 0, 636, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 1485, 0, 674, 0, 36, 0, 1, 0, 0.5f, 1.5f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {2, 1533, 0, 612, 0, 36, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {4, 1579, 380, 611, 0, 26, 27, 12, 1, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 498
    {3, 1684, 0, 546, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.55f, {40.0f, 5.0f, 105.0f}, {0.0f, 130.0f, 100.0f}},  // 498
    {3, 1739, 0, 673, 0, 14, 0, 0, 0, 1.0f, 1.0f, 1.0f, {120.0f, 0.0f, 50.0f}, {0.0f, 0.0f, 90.0f}},  // 498
    {3, 0, 103, 675, 0, 5, 0, 2, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 180.0f, 0.0f}},  // 505
    {2, 112, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 526
    {3, 133, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 526
    {2, 112, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 527
    {3, 133, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 527
    {2, 112, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 528
    {3, 133, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 528
    {2, 405, 0, 678, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 529
    {3, 405, 602, 679, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 529
    {2, 405, 0, 678, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 530
    {3, 405, 602, 679, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 530
    {2, 0, 0, 678, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 531
    {2, 0, 0, 678, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 532
    {3, 0, 1995, 525, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 533
    {2, 414, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 534
    {3, 493, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 534
    {2, 414, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 535
    {3, 493, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 535
    {2, 112, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 537
    {3, 133, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 537
    {3, 11, 301, 184, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 538
    {2, 37, 0, 680, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 538
    {3, 51, 602, 681, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {-10.0f, 0.0f, 0.0f}, {90.0f, 0.0f, 0.0f}},  // 538
    {2, 0, 0, 680, 0, 20, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 539
    {2, 414, 0, 676, 0, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 541
    {3, 493, 602, 677, 0, 21, 0, 6, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 541
    {2, 0, 0, 682, 0, 2, 0, 1, 0, 1.0f, 1.0f, 1.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},  // 553
};

inline constexpr ShowRow kShows[] = {
    {"Eve_AttackWeakPoint", 16, 0, 0, 0},
    {"Eve_ChangeToTachySword", 526, 2640, 2, 0},
    {"Eve_Dead_Common", 17, 0, 0, 0},
    {"Eve_Dead_Down", 18, 0, 2, 180},
    {"Eve_Dead_DownFaceDown", 19, 2, 1, 180},
    {"Eve_Dead_DownFaceUp", 20, 3, 1, 182},
    {"Eve_Drawing", 21, 4, 1, 698},
    {"Eve_Drawing_LockOn", 22, 5, 1, 698},
    {"Eve_Drawing_Moving", 23, 6, 0, 0},
    {"Eve_Drawing_Moving_LockOn", 24, 6, 0, 0},
    {"Eve_Drawing_NoneAnim", 25, 6, 0, 0},
    {"Eve_Drawing_NoneAnim_LockOn", 26, 6, 0, 0},
    {"Eve_EndSlope", 27, 6, 0, 0},
    {"Eve_EndSlope_NonTail", 536, 2657, 0, 0},
    {"Eve_FastUnFoldSword", 527, 2642, 2, 0},
    {"Eve_FastUnFoldSword_Fusion", 528, 2644, 2, 0},
    {"Eve_FastUnFoldSword_NonTail", 537, 2657, 2, 0},
    {"Eve_FoldSword", 529, 2646, 2, 0},
    {"Eve_FoldSword_Fusion", 530, 2648, 2, 0},
    {"Eve_FoldSword_NonTail", 538, 2659, 3, 0},
    {"Eve_ForceFoldSword", 531, 2650, 1, 0},
    {"Eve_ForceFoldSword_Fusion", 532, 2651, 1, 0},
    {"Eve_ForceFoldSword_NonTail", 539, 2662, 1, 0},
    {"Eve_Interaction_ApplyVendingMachineEffect", 28, 6, 2, 0},
    {"Eve_Interaction_ControlBox", 29, 8, 0, 0},
    {"Eve_Interaction_UseVendingMachine", 30, 8, 5, 685},
    {"Eve_Interaction_UseVendingMachine_short", 31, 13, 3, 687},
    {"Eve_LoopSlope", 32, 16, 3, 0},
    {"Eve_StartSlope", 33, 19, 2, 0},
    {"Eve_StartSlope_NonTail", 540, 2663, 0, 0},
    {"Eve_SwordBuff_01", 533, 2652, 1, 0},
    {"Eve_Sword_Landing_Damage", 34, 21, 1, 0},
    {"Eve_Sword_Landing_Stiff", 35, 22, 1, 0},
    {"Eve_Swording", 36, 23, 1, 696},
    {"Eve_Swording_Moving", 37, 24, 0, 0},
    {"Eve_Swording_NoneAnim", 38, 24, 0, 0},
    {"Eve_UnFoldSword", 534, 2653, 2, 0},
    {"Eve_UnFoldSword_Fusion", 535, 2655, 2, 0},
    {"Eve_UnFoldSword_NonTail", 541, 2663, 2, 0},
    {"Eve_immediateStartSlope_NonTail", 542, 2665, 0, 0},
    {"P_EVE_Dead_Grinder", 39, 24, 3, 0},
    {"P_EVE_Dead_Laser", 40, 27, 3, 50},
    {"P_EVE_Dead_Laser_BalanceBeam", 41, 30, 3, 50},
    {"P_EVE_ExtraSprint_Begin", 287, 1120, 2, 0},
    {"P_EVE_ExtraSprint_Loop", 288, 1122, 2, 0},
    {"P_EVE_Interaction_ReadBook", 42, 33, 1, 874},
    {"P_EVE_LevelAction_Stumble_01", 43, 34, 0, 0},
    {"P_EVE_Resurrect", 44, 34, 3, 510},
    {"P_EVE_Resurrect_BalanceBeam", 45, 37, 3, 877},
    {"P_EVE_SWORD_USE_Buff", 46, 40, 4, 0},
    {"P_EVE_SWORD_USE_POTION", 47, 44, 4, 0},
    {"P_EVE_Swim_Resurrect", 48, 48, 2, 512},
    {"P_EVE_UIStudio_Nanosuit_Lock", 505, 2639, 1, 0},
    {"P_EVE_UWSwim_Resurrect", 49, 50, 2, 513},
    {"P_Eve_AimNikke_Loop", 50, 52, 1, 0},
    {"P_Eve_Aim_Loop", 51, 53, 0, 0},
    {"P_Eve_AirDead", 52, 53, 0, 0},
    {"P_Eve_Can_Showing", 53, 53, 3, 115},
    {"P_Eve_Can_Showing1", 54, 56, 3, 116},
    {"P_Eve_Can_Showing_Shelf", 55, 59, 3, 117},
    {"P_Eve_Can_Showing_Shelf1", 56, 62, 3, 118},
    {"P_Eve_ClearNikkeStage_Alice", 555, 2666, 0, 0},
    {"P_Eve_ClearNikkeStage_Anis", 556, 2666, 0, 0},
    {"P_Eve_ClearNikkeStage_Dorothy", 557, 2666, 0, 0},
    {"P_Eve_ClearNikkeStage_Modernia", 558, 2666, 0, 0},
    {"P_Eve_ClearNikkeStage_Rapi", 559, 2666, 0, 0},
    {"P_Eve_Dead", 57, 65, 1, 1755},
    {"P_Eve_Dead2", 58, 66, 1, 608},
    {"P_Eve_Dead3", 59, 67, 1, 609},
    {"P_Eve_Dead_BalanceBeam", 60, 68, 1, 894},
    {"P_Eve_Dead_DesertHole", 61, 69, 1, 895},
    {"P_Eve_Dead_Falling", 62, 70, 1, 185},
    {"P_Eve_Dead_Nikke", 63, 71, 1, 1843},
    {"P_Eve_EM_Bar_TypeB_Disable_Falling_End", 64, 72, 1, 890},
    {"P_Eve_EM_Bar_TypeB_Disable_Falling_Loop", 65, 73, 1, 891},
    {"P_Eve_EM_Bar_TypeB_Disable_Falling_Start", 66, 74, 1, 892},
    {"P_Eve_EM_Bar_TypeB_Disable_Progress_0", 67, 75, 1, 893},
    {"P_Eve_EM_Sliding_Dead", 68, 76, 1, 581},
    {"P_Eve_EM_Sliding_GroundGodge", 69, 77, 3, 587},
    {"P_Eve_EM_Sliding_Hit_Strong", 70, 80, 2, 587},
    {"P_Eve_EM_Sliding_Hit_Weak", 71, 82, 2, 591},
    {"P_Eve_Fishing_Aim_Cast1", 72, 84, 1, 193},
    {"P_Eve_Fishing_Bobber_Bite", 73, 85, 1, 0},
    {"P_Eve_Fishing_Bobber_Fighting_Left", 74, 86, 1, 0},
    {"P_Eve_Fishing_Bobber_Fighting_LeftDamage", 75, 87, 1, 0},
    {"P_Eve_Fishing_Bobber_Fighting_Right", 76, 88, 1, 0},
    {"P_Eve_Fishing_Bobber_Fighting_RightDamage", 77, 89, 1, 0},
    {"P_Eve_Fishing_Bobber_Touch", 78, 90, 1, 0},
    {"P_Eve_Fishing_Casting_End", 79, 91, 1, 195},
    {"P_Eve_Fishing_Casting_Start", 80, 92, 1, 196},
    {"P_Eve_Fishing_Catch", 81, 93, 3, 199},
    {"P_Eve_Fishing_Catch_Large", 82, 96, 3, 199},
    {"P_Eve_Fishing_Catch_Large1", 83, 99, 3, 199},
    {"P_Eve_Fishing_Catch_Weird", 84, 102, 3, 199},
    {"P_Eve_Fishing_End", 85, 105, 1, 200},
    {"P_Eve_Fishing_Fight_Fail", 86, 106, 1, 201},
    {"P_Eve_Fishing_Hook", 87, 107, 1, 218},
    {"P_Eve_Fishing_Hook_Fail", 88, 108, 1, 219},
    {"P_Eve_Fishing_Lure_change", 89, 109, 1, 221},
    {"P_Eve_Fishing_Start", 90, 110, 0, 0},
    {"P_Eve_Fishing_TakeBack_End", 91, 110, 1, 229},
    {"P_Eve_Fishing_TakeBack_Start", 92, 111, 1, 232},
    {"P_Eve_Fusion2Mode_Weapon", 546, 2665, 0, 0},
    {"P_Eve_Fusion2Mode_WeaponEndInstant", 547, 2665, 0, 0},
    {"P_Eve_FusionMode_FX", 289, 1124, 3, 0},
    {"P_Eve_FusionMode_Weapon", 548, 2665, 0, 0},
    {"P_Eve_FusionMode_WeaponEndInstant", 549, 2665, 0, 0},
    {"P_Eve_Fusion_Air_LightAttack1", 252, 827, 4, 1228},
    {"P_Eve_Fusion_Air_LightAttack2", 253, 831, 4, 1229},
    {"P_Eve_Fusion_Air_LightAttack3", 254, 835, 3, 1230},
    {"P_Eve_Fusion_Air_StrongAttack1_E", 255, 838, 13, 1232},
    {"P_Eve_Fusion_Air_StrongAttack1_S", 256, 851, 6, 1233},
    {"P_Eve_Fusion_JustEvade_LightAttack1", 257, 857, 10, 1105},
    {"P_Eve_Fusion_JustEvade_LightAttackCombo1", 258, 867, 29, 1106},
    {"P_Eve_Fusion_JustEvade_StrongAttack1", 259, 896, 8, 1107},
    {"P_Eve_Fusion_JustEvade_StrongAttackCombo1", 260, 904, 21, 1108},
    {"P_Eve_Fusion_JustParry_LightAttack1", 261, 925, 10, 1111},
    {"P_Eve_Fusion_JustParry_LightAttackCombo1", 262, 935, 7, 1107},
    {"P_Eve_Fusion_JustParry_LightAttackCombo2", 263, 942, 38, 1118},
    {"P_Eve_Fusion_JustParry_StrongAttack1", 264, 980, 15, 1119},
    {"P_Eve_Fusion_JustParry_StrongAttackCombo1", 265, 995, 12, 1120},
    {"P_Eve_Fusion_Lockon_Evade1", 266, 1007, 1, 0},
    {"P_Eve_Fusion_Normal_DashAttack1", 267, 1008, 10, 1260},
    {"P_Eve_Fusion_Normal_DashAttackCombo1", 268, 1018, 13, 1261},
    {"P_Eve_Fusion_Normal_Evade1", 269, 1031, 1, 0},
    {"P_Eve_Fusion_Normal_FinishAttack1", 270, 1032, 6, 1263},
    {"P_Eve_Fusion_Normal_Guard1_E", 271, 1038, 2, 1264},
    {"P_Eve_Fusion_Normal_Guard1_L", 272, 1040, 1, 1265},
    {"P_Eve_Fusion_Normal_Guard1_S", 273, 1041, 2, 1266},
    {"P_Eve_Fusion_Normal_JustEvade1", 274, 1043, 9, 1559},
    {"P_Eve_Fusion_Normal_LightAttack1", 275, 1052, 3, 1267},
    {"P_Eve_Fusion_Normal_LightAttack2", 276, 1055, 3, 1268},
    {"P_Eve_Fusion_Normal_LightAttack3", 277, 1058, 5, 1269},
    {"P_Eve_Fusion_Normal_LightAttack4", 278, 1063, 3, 1270},
    {"P_Eve_Fusion_Normal_StrongAttack1", 279, 1066, 3, 1271},
    {"P_Eve_Fusion_Normal_StrongAttack2", 280, 1069, 3, 1272},
    {"P_Eve_Fusion_Normal_StrongAttack3", 281, 1072, 3, 1273},
    {"P_Eve_Fusion_Skill_ChainStab1", 282, 1075, 15, 1287},
    {"P_Eve_Fusion_Skill_ParrySlash1", 283, 1090, 5, 1288},
    {"P_Eve_Fusion_Skill_ParrySlash1_Parry", 284, 1095, 6, 1289},
    {"P_Eve_Fusion_Skill_ScrewAttack1", 285, 1101, 8, 1290},
    {"P_Eve_Fusion_Skill_SwordAura1", 286, 1109, 11, 1291},
    {"P_Eve_Guide_TimeScale_StepDependent_1", 213, 282, 0, 0},
    {"P_Eve_GunNikke_End", 290, 1127, 1, 1824},
    {"P_Eve_GunNikke_EvadeLeft1", 291, 1128, 5, 1827},
    {"P_Eve_GunNikke_EvadeRight1", 292, 1133, 5, 1828},
    {"P_Eve_GunNikke_Potion", 93, 112, 2, 0},
    {"P_Eve_GunNikke_Reload", 293, 1138, 1, 1822},
    {"P_Eve_GunNikke_ShootSlug1", 294, 1139, 4, 1823},
    {"P_Eve_GunNikke_ShootSlug2", 295, 1143, 3, 1823},
    {"P_Eve_GunNikke_Start", 296, 1146, 1, 1825},
    {"P_Eve_Gun_ChangeHeavy1", 297, 1147, 2, 902},
    {"P_Eve_Gun_E", 298, 1149, 1, 906},
    {"P_Eve_Gun_E_Peaceful", 299, 1150, 1, 907},
    {"P_Eve_Gun_S", 300, 1151, 1, 909},
    {"P_Eve_Gun_S_Peaceful", 301, 1152, 1, 910},
    {"P_Eve_Gun_ShootExplosiveSlug1", 302, 1153, 3, 917},
    {"P_Eve_Gun_ShootFail1", 303, 1156, 1, 0},
    {"P_Eve_Gun_ShootGorgon1", 304, 1157, 0, 0},
    {"P_Eve_Gun_ShootGorgon1_1_L", 305, 1157, 2, 0},
    {"P_Eve_Gun_ShootGorgon1_Cancel", 306, 1159, 1, 0},
    {"P_Eve_Gun_ShootGorgon1_Cancel2", 307, 1160, 1, 0},
    {"P_Eve_Gun_ShootMissile1_Cancel", 308, 1161, 1, 0},
    {"P_Eve_Gun_ShootMissile1_E", 309, 1162, 4, 916},
    {"P_Eve_Gun_ShootMissile1_S", 310, 1166, 1, 0},
    {"P_Eve_Gun_ShootRailgun1_Cancel", 311, 1167, 2, 918},
    {"P_Eve_Gun_ShootRailgun1_E", 312, 1169, 2, 918},
    {"P_Eve_Gun_ShootRailgun1_L1", 313, 1171, 2, 919},
    {"P_Eve_Gun_ShootRailgun1_L2", 314, 1173, 2, 919},
    {"P_Eve_Gun_ShootRailgun1_L3", 315, 1175, 2, 919},
    {"P_Eve_Gun_ShootRailgun1_L4", 316, 1177, 2, 919},
    {"P_Eve_Gun_ShootRailgun1_S", 317, 1179, 1, 922},
    {"P_Eve_Gun_ShootRailgun1_S1", 318, 1180, 4, 924},
    {"P_Eve_Gun_ShootRailgun1_S2", 319, 1184, 4, 924},
    {"P_Eve_Gun_ShootRailgun1_S3", 320, 1188, 4, 924},
    {"P_Eve_Gun_ShootScatterSlug1", 321, 1192, 3, 917},
    {"P_Eve_Gun_ShootShockSlug1", 322, 1195, 3, 917},
    {"P_Eve_Gun_ShootSlug1", 323, 1198, 3, 917},
    {"P_Eve_Gun_ShootSlug2", 324, 1201, 3, 917},
    {"P_Eve_Interaction_AngelRemains_TakeBetaCore", 94, 114, 7, 933},
    {"P_Eve_Interaction_AngelRemains_TakeBodyCore", 95, 121, 7, 933},
    {"P_Eve_Interaction_BarChair_End", 96, 128, 1, 936},
    {"P_Eve_Interaction_BarChair_End_Left", 97, 129, 1, 935},
    {"P_Eve_Interaction_BarChair_End_Right", 98, 130, 1, 936},
    {"P_Eve_Interaction_BarChair_Loop", 99, 131, 1, 937},
    {"P_Eve_Interaction_BarChair_Start", 100, 132, 0, 0},
    {"P_Eve_Interaction_BarChair_Start_Left", 101, 132, 1, 939},
    {"P_Eve_Interaction_BarChair_Start_Right", 102, 133, 1, 940},
    {"P_Eve_Interaction_Billiards", 103, 134, 1, 941},
    {"P_Eve_Interaction_Bolt_Sit_Pet", 104, 135, 1, 1829},
    {"P_Eve_Interaction_Bolt_Stand_Pet_2", 105, 136, 1, 1830},
    {"P_Eve_Interaction_BookShelf", 106, 137, 1, 942},
    {"P_Eve_Interaction_Bottle", 107, 138, 1, 943},
    {"P_Eve_Interaction_BulletCharger", 108, 139, 2, 968},
    {"P_Eve_Interaction_BunkBed", 109, 141, 1, 944},
    {"P_Eve_Interaction_Cabinet_Open", 110, 142, 2, 1002},
    {"P_Eve_Interaction_CampTeleport", 111, 144, 3, 949},
    {"P_Eve_Interaction_CampTeleport_End", 112, 147, 2, 949},
    {"P_Eve_Interaction_CarIED_Acquire", 113, 149, 1, 952},
    {"P_Eve_Interaction_CardControl_Push", 114, 150, 1, 953},
    {"P_Eve_Interaction_CommonChair_FirstTime", 115, 151, 2, 0},
    {"P_Eve_Interaction_ControlMachine_Passcode", 116, 153, 1, 954},
    {"P_Eve_Interaction_Corpse", 117, 154, 1, 955},
    {"P_Eve_Interaction_Corpse_Swim", 118, 155, 1, 956},
    {"P_Eve_Interaction_Corpse_UWSWim", 119, 156, 1, 957},
    {"P_Eve_Interaction_CountBox", 120, 157, 1, 958},
    {"P_Eve_Interaction_DollImitation", 121, 158, 3, 875},
    {"P_Eve_Interaction_DollImitation_End", 122, 161, 1, 959},
    {"P_Eve_Interaction_DollImitation_Loop", 123, 162, 1, 1000},
    {"P_Eve_Interaction_DollImitation_Start", 124, 163, 1, 875},
    {"P_Eve_Interaction_Droppod_SwitchControl", 125, 164, 1, 960},
    {"P_Eve_Interaction_FoldingChair_End", 126, 165, 1, 961},
    {"P_Eve_Interaction_FoldingChair_Loop", 127, 166, 1, 961},
    {"P_Eve_Interaction_FoldingChair_Start", 128, 167, 1, 963},
    {"P_Eve_Interaction_FoldingDoor", 129, 168, 1, 964},
    {"P_Eve_Interaction_Guitar", 130, 169, 1, 965},
    {"P_Eve_Interaction_HangingTire", 131, 170, 1, 966},
    {"P_Eve_Interaction_IEDDevice_Connect", 132, 171, 2, 967},
    {"P_Eve_Interaction_IEDDevice_Disconnect", 133, 173, 2, 968},
    {"P_Eve_Interaction_KneeSit_End", 134, 175, 1, 969},
    {"P_Eve_Interaction_KneeSit_Loop", 135, 176, 1, 970},
    {"P_Eve_Interaction_KneeSit_Start", 136, 177, 1, 971},
    {"P_Eve_Interaction_LiftLever_Pull", 137, 178, 1, 972},
    {"P_Eve_Interaction_LiftLever_Push", 138, 179, 1, 973},
    {"P_Eve_Interaction_LiftSwitch", 139, 180, 1, 974},
    {"P_Eve_Interaction_MemoBoard", 140, 181, 1, 975},
    {"P_Eve_Interaction_MemoBoard_End", 141, 182, 1, 976},
    {"P_Eve_Interaction_MemoBoard_Loop", 142, 183, 1, 977},
    {"P_Eve_Interaction_MemoBoard_Start", 143, 184, 1, 978},
    {"P_Eve_Interaction_Normal_Push", 144, 185, 1, 979},
    {"P_Eve_Interaction_OpenLockedDoor", 145, 186, 1, 980},
    {"P_Eve_Interaction_OutDoorChair_End", 146, 187, 1, 981},
    {"P_Eve_Interaction_OutDoorChair_Loop", 147, 188, 1, 982},
    {"P_Eve_Interaction_OutDoorChair_Start", 148, 189, 1, 983},
    {"P_Eve_Interaction_Piano", 149, 190, 1, 984},
    {"P_Eve_Interaction_Pull", 150, 191, 1, 985},
    {"P_Eve_Interaction_RequestBoardTouch", 151, 192, 2, 979},
    {"P_Eve_Interaction_Shove", 152, 194, 1, 986},
    {"P_Eve_Interaction_SmallBox_OnTheFloor", 153, 195, 1, 988},
    {"P_Eve_Interaction_SuitBox_TakeItem", 154, 196, 14, 989},
    {"P_Eve_Interaction_Sunbed_End", 155, 210, 0, 0},
    {"P_Eve_Interaction_Sunbed_End_Left", 156, 210, 1, 990},
    {"P_Eve_Interaction_Sunbed_End_Right", 157, 211, 1, 991},
    {"P_Eve_Interaction_Sunbed_Loop", 158, 212, 0, 0},
    {"P_Eve_Interaction_Sunbed_Loop_Left", 159, 212, 1, 992},
    {"P_Eve_Interaction_Sunbed_Loop_Right", 160, 213, 1, 993},
    {"P_Eve_Interaction_Sunbed_Start", 161, 214, 0, 0},
    {"P_Eve_Interaction_Sunbed_Start_Left", 162, 214, 1, 994},
    {"P_Eve_Interaction_Sunbed_Start_Right", 163, 215, 1, 995},
    {"P_Eve_Interaction_SupplyBox04", 164, 216, 1, 996},
    {"P_Eve_Interaction_SupplyBox05_OnTheFloor", 165, 217, 1, 997},
    {"P_Eve_Interaction_SupplyBox05_Up", 166, 218, 1, 996},
    {"P_Eve_Interaction_SupplyBox06_Up", 167, 219, 1, 987},
    {"P_Eve_Interaction_SupplyBox_Display_Cancel", 168, 220, 1, 998},
    {"P_Eve_Interaction_SupplyBox_Display_End", 169, 221, 1, 999},
    {"P_Eve_Interaction_SupplyBox_Display_StartLoop", 170, 222, 1, 1001},
    {"P_Eve_Interaction_SupplyBox_Display_StartLooping", 171, 223, 1, 1000},
    {"P_Eve_Interaction_SupplyBox_Normal", 172, 224, 2, 1002},
    {"P_Eve_Interaction_TableChair_End", 173, 226, 0, 0},
    {"P_Eve_Interaction_TableChair_End_Left", 174, 226, 1, 1003},
    {"P_Eve_Interaction_TableChair_End_Right", 175, 227, 1, 1004},
    {"P_Eve_Interaction_TableChair_Loop", 176, 228, 1, 1005},
    {"P_Eve_Interaction_TableChair_Start", 177, 229, 0, 0},
    {"P_Eve_Interaction_TableChair_Start_Left", 178, 229, 1, 1006},
    {"P_Eve_Interaction_TableChair_Start_Right", 179, 230, 1, 1007},
    {"P_Eve_Interaction_Touch_Console", 180, 231, 2, 979},
    {"P_Eve_Interaction_Touch_Screen", 181, 233, 2, 979},
    {"P_Eve_Interaction_VeinMatching_End", 182, 235, 1, 1009},
    {"P_Eve_Interaction_VeinMatching_Immediate_End", 183, 236, 1, 1009},
    {"P_Eve_Interaction_VeinMatching_Loop", 184, 237, 1, 1010},
    {"P_Eve_Interaction_VeinMatching_Start", 185, 238, 2, 1011},
    {"P_Eve_Interaction_VendingMachine", 186, 240, 3, 1012},
    {"P_Eve_Interaction_VendingMachine_Fake", 187, 243, 1, 1013},
    {"P_Eve_Interaction_VendingMachine_Simple", 188, 244, 3, 1014},
    {"P_Eve_Interaction_VendingMachine_Simple_Trouble", 189, 247, 1, 1015},
    {"P_Eve_Interaction_VendingMachine_Trouble", 190, 248, 1, 1016},
    {"P_Eve_Interaction_WineBottle_EVE", 191, 249, 1, 1017},
    {"P_Eve_Peaceful_Evade1", 325, 1204, 0, 0},
    {"P_Eve_Peaceful_Evade1_T", 326, 1204, 1, 1127},
    {"P_Eve_Peaceful_Evade2", 327, 1205, 0, 0},
    {"P_Eve_Peaceful_Evade2_T", 328, 1205, 1, 1104},
    {"P_Eve_Peaceful_IdleEventAnim", 192, 250, 1, 1026},
    {"P_Eve_Peaceful_IdleEventAnim_1", 193, 251, 1, 1027},
    {"P_Eve_Peaceful_IdleEventAnim_2", 194, 252, 1, 1028},
    {"P_Eve_Peaceful_IdleEventAnim_3", 195, 253, 1, 1029},
    {"P_Eve_RopeEnd", 196, 254, 0, 0},
    {"P_Eve_RopeEnd_Immediate", 197, 254, 0, 0},
    {"P_Eve_RopeEnd_Immediate_NonTail", 543, 2665, 0, 0},
    {"P_Eve_RopeEnd_NonTail", 544, 2665, 0, 0},
    {"P_Eve_RopeStart", 198, 254, 0, 0},
    {"P_Eve_RopeStart_NonTail", 545, 2665, 0, 0},
    {"P_Eve_Rope_MoveEnd", 199, 254, 1, 0},
    {"P_Eve_Rope_MoveLoop", 200, 255, 1, 0},
    {"P_Eve_Rope_MoveStart", 201, 256, 1, 0},
    {"P_Eve_Slip_End", 202, 257, 0, 0},
    {"P_Eve_Slip_Loop", 203, 257, 0, 0},
    {"P_Eve_Sword_Air_DropAttack1_E", 214, 282, 5, 1055},
    {"P_Eve_Sword_Air_DropAttack1_L", 215, 287, 2, 1057},
    {"P_Eve_Sword_Air_DropAttack1_S", 216, 289, 4, 1058},
    {"P_Eve_Sword_Air_DropAttack2_E", 217, 293, 7, 1056},
    {"P_Eve_Sword_Air_Evade1_E", 329, 1206, 1, 1471},
    {"P_Eve_Sword_Air_Evade1_Peaceful_E", 330, 1207, 1, 1472},
    {"P_Eve_Sword_Air_Evade1_S", 331, 1208, 4, 1473},
    {"P_Eve_Sword_Air_GuardBreakAttack1_E", 332, 1212, 4, 1048},
    {"P_Eve_Sword_Air_GuardBreakAttack1_E_Fall", 333, 1216, 6, 1049},
    {"P_Eve_Sword_Air_GuardBreakAttack1_L", 334, 1222, 1, 1051},
    {"P_Eve_Sword_Air_GuardBreakAttack1_S", 335, 1223, 3, 1052},
    {"P_Eve_Sword_Air_GuardBreakAttack1_S_Ex", 336, 1226, 5, 1052},
    {"P_Eve_Sword_Air_LightAttack1", 337, 1231, 2, 1618},
    {"P_Eve_Sword_Air_LightAttack2", 338, 1233, 2, 1619},
    {"P_Eve_Sword_Air_LightAttack3", 339, 1235, 2, 1620},
    {"P_Eve_Sword_Air_LightAttack4", 340, 1237, 2, 1621},
    {"P_Eve_Sword_Air_RollingAttack1_E", 341, 1239, 2, 1059},
    {"P_Eve_Sword_Air_RollingAttack1_L", 342, 1241, 7, 1060},
    {"P_Eve_Sword_Air_RollingAttack1_S_Ex", 343, 1248, 3, 1061},
    {"P_Eve_Sword_Beta_ChainStab1", 344, 1251, 10, 1195},
    {"P_Eve_Sword_Beta_ChainStab1_Ex", 345, 1261, 13, 1062},
    {"P_Eve_Sword_Beta_ChainStabCombo1", 346, 1274, 15, 1197},
    {"P_Eve_Sword_Beta_ChainStabCombo1_Ex", 347, 1289, 8, 1064},
    {"P_Eve_Sword_Beta_ChargeSlash1", 348, 1297, 8, 1199},
    {"P_Eve_Sword_Beta_ChargeSlash1_Charge", 349, 1305, 3, 1070},
    {"P_Eve_Sword_Beta_ChargeSlash1_ChargeLoop", 350, 1308, 12, 1071},
    {"P_Eve_Sword_Beta_ChargeSlash1_Charged", 351, 1320, 15, 1199},
    {"P_Eve_Sword_Beta_ChargeSlash1_Ex", 352, 1335, 8, 1065},
    {"P_Eve_Sword_Beta_ChargeSlash1_Ex_Charge", 353, 1343, 3, 1066},
    {"P_Eve_Sword_Beta_ChargeSlash1_Ex_ChargeLoop", 354, 1346, 11, 1067},
    {"P_Eve_Sword_Beta_ChargeSlash1_Ex_Charged", 355, 1357, 25, 1068},
    {"P_Eve_Sword_Beta_ChargeSlashCombo1", 356, 1382, 23, 1200},
    {"P_Eve_Sword_Beta_ChargeSlashCombo1_Ex", 357, 1405, 22, 1069},
    {"P_Eve_Sword_Beta_ShieldBreak1_Charge", 358, 1427, 4, 1077},
    {"P_Eve_Sword_Beta_ShieldBreak1_ChargeLoop", 359, 1431, 9, 1078},
    {"P_Eve_Sword_Beta_ShieldBreak1_Charged_S", 360, 1440, 6, 1208},
    {"P_Eve_Sword_Beta_ShieldBreak1_E", 361, 1446, 1, 1207},
    {"P_Eve_Sword_Beta_ShieldBreak1_Ex_Charge", 362, 1447, 4, 1072},
    {"P_Eve_Sword_Beta_ShieldBreak1_Ex_ChargeLoop", 363, 1451, 8, 1078},
    {"P_Eve_Sword_Beta_ShieldBreak1_Ex_Charged_S", 364, 1459, 18, 1076},
    {"P_Eve_Sword_Beta_ShieldBreak1_Ex_S", 365, 1477, 5, 1075},
    {"P_Eve_Sword_Beta_ShieldBreak1_S", 366, 1482, 5, 1210},
    {"P_Eve_Sword_Beta_ShieldBreak2_Charged_S", 367, 1487, 11, 1211},
    {"P_Eve_Sword_Beta_SwordAura1", 368, 1498, 10, 1079},
    {"P_Eve_Sword_Beta_SwordAura1_Ex", 369, 1508, 14, 1079},
    {"P_Eve_Sword_Beta_SwordAuraCombo1_1", 370, 1522, 7, 1084},
    {"P_Eve_Sword_Beta_SwordAuraCombo1_Ex", 371, 1529, 8, 1084},
    {"P_Eve_Sword_BreakFall", 372, 1537, 2, 178},
    {"P_Eve_Sword_Burst_FinishAttack1", 373, 1539, 10, 1217},
    {"P_Eve_Sword_Burst_FinishAttack2", 374, 1549, 10, 1217},
    {"P_Eve_Sword_Burst_FinishAttack3", 375, 1559, 12, 1217},
    {"P_Eve_Sword_Burst_MassiveAttack1", 376, 1571, 37, 1222},
    {"P_Eve_Sword_Burst_MassiveAttack2", 377, 1608, 37, 1222},
    {"P_Eve_Sword_Burst_MeleeCombatBuff1", 378, 1645, 13, 1086},
    {"P_Eve_Sword_Burst_MeleeCombatBuffAtk_FX", 379, 1658, 1, 0},
    {"P_Eve_Sword_Burst_MeleeCombatBuff_FX", 380, 1659, 2, 0},
    {"P_Eve_Sword_Burst_SpinAttack1", 381, 1661, 18, 1087},
    {"P_Eve_Sword_Burst_SpinAttack2", 382, 1679, 18, 1087},
    {"P_Eve_Sword_Evade_Evade1", 383, 1697, 1, 0},
    {"P_Eve_Sword_Falling", 204, 257, 1, 1751},
    {"P_Eve_Sword_JustEvade_DashAttack1", 384, 1698, 11, 1654},
    {"P_Eve_Sword_JustEvade_LightAttack1", 385, 1709, 10, 1105},
    {"P_Eve_Sword_JustEvade_LightAttackCombo1", 386, 1719, 25, 1106},
    {"P_Eve_Sword_JustEvade_StrongAttack1", 387, 1744, 11, 1107},
    {"P_Eve_Sword_JustEvade_StrongAttackCombo1", 388, 1755, 22, 1108},
    {"P_Eve_Sword_JustParry_LightAttack1", 389, 1777, 13, 1111},
    {"P_Eve_Sword_JustParry_LightAttackCombo1", 390, 1790, 13, 1107},
    {"P_Eve_Sword_JustParry_LightAttackCombo2", 391, 1803, 38, 1118},
    {"P_Eve_Sword_JustParry_StrongAttack1", 392, 1841, 16, 1119},
    {"P_Eve_Sword_JustParry_StrongAttackCombo1", 393, 1857, 23, 1120},
    {"P_Eve_Sword_LockonEvade_Evade1", 394, 1880, 0, 0},
    {"P_Eve_Sword_Lockon_Evade1", 395, 1880, 0, 0},
    {"P_Eve_Sword_Normal_BackStab1_Animal", 218, 300, 10, 1124},
    {"P_Eve_Sword_Normal_BackStab1_Common", 219, 310, 10, 1124},
    {"P_Eve_Sword_Normal_DashAttack1", 396, 1880, 10, 1654},
    {"P_Eve_Sword_Normal_DashAttack1_Ex", 397, 1890, 12, 1654},
    {"P_Eve_Sword_Normal_DashAttackCombo1", 398, 1902, 17, 1798},
    {"P_Eve_Sword_Normal_DashAttackCombo1_Ex", 399, 1919, 19, 1798},
    {"P_Eve_Sword_Normal_DashAttackCombo2", 400, 1938, 12, 1126},
    {"P_Eve_Sword_Normal_Evade1", 401, 1950, 0, 0},
    {"P_Eve_Sword_Normal_FastGetup1", 402, 1950, 2, 733},
    {"P_Eve_Sword_Normal_FastGetupDirection1", 403, 1952, 2, 1559},
    {"P_Eve_Sword_Normal_FinishAttack1", 404, 1954, 3, 1788},
    {"P_Eve_Sword_Normal_FinishAttack2", 405, 1957, 5, 1790},
    {"P_Eve_Sword_Normal_FinishAttack3", 406, 1962, 7, 1792},
    {"P_Eve_Sword_Normal_FinishAttack3_Ex", 407, 1969, 10, 1792},
    {"P_Eve_Sword_Normal_FinishAttack4", 408, 1979, 9, 1794},
    {"P_Eve_Sword_Normal_FinishAttack4_Ex", 409, 1988, 10, 1794},
    {"P_Eve_Sword_Normal_FinishLinkAttack1_Juggernaut", 220, 320, 7, 577},
    {"P_Eve_Sword_Normal_FinishLinkAttack1_JuggernautChallenge", 221, 327, 7, 577},
    {"P_Eve_Sword_Normal_FinishLinkAttack1_Signal", 222, 334, 1, 0},
    {"P_Eve_Sword_Normal_FlashBehindAttack_E", 410, 1998, 11, 1128},
    {"P_Eve_Sword_Normal_FlashBehindAttack_S", 411, 2009, 7, 1129},
    {"P_Eve_Sword_Normal_Guard1", 412, 2016, 1, 1397},
    {"P_Eve_Sword_Normal_Guard1_Fast", 413, 2017, 2, 1398},
    {"P_Eve_Sword_Normal_Guard1_JustParry", 414, 2019, 1, 1402},
    {"P_Eve_Sword_Normal_Guard3", 415, 2020, 1, 1396},
    {"P_Eve_Sword_Normal_Guard3_Fast", 416, 2021, 1, 1396},
    {"P_Eve_Sword_Normal_JustEvade1", 417, 2022, 7, 1559},
    {"P_Eve_Sword_Normal_LightAttack1_LRotation", 418, 2029, 2, 1135},
    {"P_Eve_Sword_Normal_LightAttack1_Lfront", 419, 2031, 2, 1630},
    {"P_Eve_Sword_Normal_LightAttack1_Rfront", 420, 2033, 2, 1628},
    {"P_Eve_Sword_Normal_LightAttack2", 421, 2035, 2, 1634},
    {"P_Eve_Sword_Normal_LightAttack3", 422, 2037, 2, 1637},
    {"P_Eve_Sword_Normal_LightAttack4", 423, 2039, 2, 1640},
    {"P_Eve_Sword_Normal_LightAttack4_Ex", 424, 2041, 2, 1640},
    {"P_Eve_Sword_Normal_LightAttack5", 425, 2043, 7, 1136},
    {"P_Eve_Sword_Normal_LightAttack6", 426, 2050, 7, 1137},
    {"P_Eve_Sword_Normal_LightAttack7", 427, 2057, 3, 1138},
    {"P_Eve_Sword_Normal_LightAttack8", 428, 2060, 6, 1139},
    {"P_Eve_Sword_Normal_LinkAttack1_Animal", 223, 335, 6, 1141},
    {"P_Eve_Sword_Normal_LinkAttack1_Behemoth", 224, 341, 19, 1142},
    {"P_Eve_Sword_Normal_LinkAttack1_Boss", 225, 360, 12, 1140},
    {"P_Eve_Sword_Normal_LinkAttack1_BotRange", 226, 372, 8, 1140},
    {"P_Eve_Sword_Normal_LinkAttack1_Brute", 227, 380, 13, 1144},
    {"P_Eve_Sword_Normal_LinkAttack1_Common", 228, 393, 8, 1140},
    {"P_Eve_Sword_Normal_LinkAttack1_Crawler", 229, 401, 33, 1147},
    {"P_Eve_Sword_Normal_LinkAttack1_ElderPhase2", 230, 434, 33, 1148},
    {"P_Eve_Sword_Normal_LinkAttack1_Exosuit", 231, 467, 22, 1149},
    {"P_Eve_Sword_Normal_LinkAttack1_Gorilla", 232, 489, 29, 1151},
    {"P_Eve_Sword_Normal_LinkAttack1_Humanoid1", 233, 518, 13, 1152},
    {"P_Eve_Sword_Normal_LinkAttack1_Humanoid2", 234, 531, 5, 1153},
    {"P_Eve_Sword_Normal_LinkAttack1_HumanoidHeavy1", 235, 536, 6, 1154},
    {"P_Eve_Sword_Normal_LinkAttack1_HumanoidHeavy2", 236, 542, 11, 1155},
    {"P_Eve_Sword_Normal_LinkAttack1_HumanoidHeavy3", 237, 553, 8, 1156},
    {"P_Eve_Sword_Normal_LinkAttack1_Mann", 238, 561, 27, 1158},
    {"P_Eve_Sword_Normal_LinkAttack1_Mann_2", 239, 588, 27, 1158},
    {"P_Eve_Sword_Normal_LinkAttack1_Marionette", 240, 615, 23, 1159},
    {"P_Eve_Sword_Normal_LinkAttack1_Opener", 241, 638, 21, 1161},
    {"P_Eve_Sword_Normal_LinkAttack1_Quadruped1", 242, 659, 19, 1162},
    {"P_Eve_Sword_Normal_LinkAttack1_Raven", 243, 678, 18, 1168},
    {"P_Eve_Sword_Normal_LinkAttack1_RavenBeast", 244, 696, 22, 1166},
    {"P_Eve_Sword_Normal_LinkAttack1_RoyalGuardFemale", 245, 718, 7, 1140},
    {"P_Eve_Sword_Normal_LinkAttack1_Sawshark", 246, 725, 21, 1169},
    {"P_Eve_Sword_Normal_LinkAttack1_Scarlet", 247, 746, 14, 1170},
    {"P_Eve_Sword_Normal_LinkAttack1_SkullJuggernaut", 248, 760, 19, 1171},
    {"P_Eve_Sword_Normal_LinkAttack1_Tachy", 249, 779, 27, 1172},
    {"P_Eve_Sword_Normal_LinkAttack1_WeaponMasterA", 250, 806, 21, 1173},
    {"P_Eve_Sword_Normal_LinkAttack1_WeaponMasterA_Getup", 251, 827, 0, 0},
    {"P_Eve_Sword_Normal_MoveBackAttack1_E", 429, 2066, 9, 1175},
    {"P_Eve_Sword_Normal_MoveBackAttack1_S", 430, 2075, 6, 1176},
    {"P_Eve_Sword_Normal_StrongAttack10", 431, 2081, 17, 1182},
    {"P_Eve_Sword_Normal_StrongAttack10_Ex", 432, 2098, 17, 1182},
    {"P_Eve_Sword_Normal_StrongAttack1_Lfront", 433, 2115, 5, 1648},
    {"P_Eve_Sword_Normal_StrongAttack1_Rfront", 434, 2120, 4, 1647},
    {"P_Eve_Sword_Normal_StrongAttack2", 435, 2124, 6, 1650},
    {"P_Eve_Sword_Normal_StrongAttack3", 436, 2130, 6, 1183},
    {"P_Eve_Sword_Normal_StrongAttack5_E", 437, 2136, 1, 1186},
    {"P_Eve_Sword_Normal_StrongAttack5_L", 438, 2137, 1, 1187},
    {"P_Eve_Sword_Normal_StrongAttack5_S", 439, 2138, 4, 1185},
    {"P_Eve_Sword_Normal_StrongAttack5_S_Ex", 440, 2142, 5, 1185},
    {"P_Eve_Sword_Normal_StrongAttack6", 441, 2147, 6, 1191},
    {"P_Eve_Sword_Normal_StrongAttack6_Ex", 442, 2153, 7, 1191},
    {"P_Eve_Sword_Normal_StrongAttack7", 443, 2160, 16, 1192},
    {"P_Eve_Sword_Normal_StrongAttack7_Ex", 444, 2176, 17, 1192},
    {"P_Eve_Sword_Normal_StrongAttack8", 445, 2193, 12, 1193},
    {"P_Eve_Sword_Normal_StrongAttack8_Ex", 446, 2205, 13, 1193},
    {"P_Eve_Sword_Normal_StrongAttack9", 447, 2218, 7, 1194},
    {"P_Eve_Sword_Parry_LightAttack1", 448, 2225, 4, 1626},
    {"P_Eve_Sword_Parry_LightAttack2", 449, 2229, 4, 1632},
    {"P_Eve_Sword_Parry_LightAttack3", 450, 2233, 4, 1635},
    {"P_Eve_Sword_Swim_Dash1", 451, 2237, 1, 1226},
    {"P_Eve_Sword_UWSwim_Dash1", 452, 2238, 2, 1227},
    {"P_Eve_Sword_Use_HealGrenade", 205, 258, 3, 120},
    {"P_Eve_Sword_Use_SlowGrenade", 206, 261, 1, 1084},
    {"P_Eve_Sword_Use_TrapGrenade", 207, 262, 3, 120},
    {"P_Eve_TachyFusionMode_FX", 453, 2240, 3, 0},
    {"P_Eve_TachyFusionMode_Weapon", 550, 2665, 0, 0},
    {"P_Eve_TachyFusion_E_Protector", 454, 2243, 6, 1239},
    {"P_Eve_TachyFusion_S", 455, 2249, 3, 1282},
    {"P_Eve_TachyFusion_S_Peaceful", 456, 2252, 3, 1283},
    {"P_Eve_TachyMode_FX", 457, 2255, 3, 0},
    {"P_Eve_TachyMode_PT_WeaponEnd", 551, 2665, 0, 0},
    {"P_Eve_TachyMode_Weapon", 552, 2665, 0, 0},
    {"P_Eve_TachyMode_WeaponEnd", 553, 2665, 1, 0},
    {"P_Eve_TachyMode_WeaponEndInstant", 554, 2666, 0, 0},
    {"P_Eve_Tachy_Air_LightAttack1", 458, 2258, 3, 1228},
    {"P_Eve_Tachy_Air_LightAttack2", 459, 2261, 3, 1229},
    {"P_Eve_Tachy_Air_LightAttack3", 460, 2264, 3, 1230},
    {"P_Eve_Tachy_Air_StrongAttack1_E", 461, 2267, 14, 1232},
    {"P_Eve_Tachy_Air_StrongAttack1_S", 462, 2281, 4, 1233},
    {"P_Eve_Tachy_E", 463, 2285, 4, 1238},
    {"P_Eve_Tachy_E_Protector", 464, 2289, 6, 1239},
    {"P_Eve_Tachy_JustEvade_LightAttack1", 465, 2295, 10, 1105},
    {"P_Eve_Tachy_JustEvade_LightAttackCombo1", 466, 2305, 25, 1106},
    {"P_Eve_Tachy_JustEvade_StrongAttack1", 467, 2330, 11, 1107},
    {"P_Eve_Tachy_JustEvade_StrongAttackCombo1", 468, 2341, 22, 1108},
    {"P_Eve_Tachy_JustParry_LightAttack1_S", 469, 2363, 14, 1111},
    {"P_Eve_Tachy_JustParry_LightAttackCombo1", 470, 2377, 13, 1107},
    {"P_Eve_Tachy_JustParry_LightAttackCombo2", 471, 2390, 38, 1118},
    {"P_Eve_Tachy_JustParry_StrongAttack1", 472, 2428, 17, 1119},
    {"P_Eve_Tachy_JustParry_StrongAttackCombo1", 473, 2445, 23, 1120},
    {"P_Eve_Tachy_Lockon_Evade1", 474, 2468, 1, 0},
    {"P_Eve_Tachy_Normal_DashAttack1", 475, 2469, 11, 1260},
    {"P_Eve_Tachy_Normal_DashAttackCombo1", 476, 2480, 14, 1261},
    {"P_Eve_Tachy_Normal_Evade1", 477, 2494, 1, 0},
    {"P_Eve_Tachy_Normal_FinishAttack1", 478, 2495, 20, 1262},
    {"P_Eve_Tachy_Normal_FinishAttack2", 479, 2515, 7, 1263},
    {"P_Eve_Tachy_Normal_Guard1_E", 480, 2522, 3, 1264},
    {"P_Eve_Tachy_Normal_Guard1_L", 481, 2525, 1, 1265},
    {"P_Eve_Tachy_Normal_Guard1_S", 482, 2526, 2, 1266},
    {"P_Eve_Tachy_Normal_JustEvade1", 483, 2528, 7, 1559},
    {"P_Eve_Tachy_Normal_LightAttack1", 484, 2535, 2, 1267},
    {"P_Eve_Tachy_Normal_LightAttack2", 485, 2537, 2, 1268},
    {"P_Eve_Tachy_Normal_LightAttack3", 486, 2539, 3, 1269},
    {"P_Eve_Tachy_Normal_LightAttack4", 487, 2542, 2, 1270},
    {"P_Eve_Tachy_Normal_StrongAttack1", 488, 2544, 3, 1271},
    {"P_Eve_Tachy_Normal_StrongAttack2", 489, 2547, 3, 1272},
    {"P_Eve_Tachy_Normal_StrongAttack3", 490, 2550, 3, 1273},
    {"P_Eve_Tachy_S", 491, 2553, 3, 1282},
    {"P_Eve_Tachy_S_Peaceful", 492, 2556, 2, 1283},
    {"P_Eve_Tachy_S_Scarlet", 493, 2558, 22, 1284},
    {"P_Eve_Tachy_Skill_ChainStab1", 494, 2580, 17, 1287},
    {"P_Eve_Tachy_Skill_ParrySlash1", 495, 2597, 8, 1288},
    {"P_Eve_Tachy_Skill_ParrySlash1_Parry", 496, 2605, 7, 1289},
    {"P_Eve_Tachy_Skill_ScrewAttack1", 497, 2612, 7, 1290},
    {"P_Eve_Tachy_Skill_SwordAura1", 498, 2619, 20, 1291},
    {"P_Eve_UIStudio_Adam_End", 506, 2640, 0, 0},
    {"P_Eve_UIStudio_Adam_Start", 514, 2640, 0, 0},
    {"P_Eve_UIStudio_BodyToLook", 522, 2640, 0, 0},
    {"P_Eve_UIStudio_Body_Loop", 523, 2640, 0, 0},
    {"P_Eve_UIStudio_Drone_End", 507, 2640, 0, 0},
    {"P_Eve_UIStudio_Drone_Start", 515, 2640, 0, 0},
    {"P_Eve_UIStudio_Earring_End", 508, 2640, 0, 0},
    {"P_Eve_UIStudio_Earring_Start", 516, 2640, 0, 0},
    {"P_Eve_UIStudio_Exospine_End", 509, 2640, 0, 0},
    {"P_Eve_UIStudio_Exospine_Start", 517, 2640, 0, 0},
    {"P_Eve_UIStudio_FaceAcc_End", 510, 2640, 0, 0},
    {"P_Eve_UIStudio_FaceAcc_Start", 518, 2640, 0, 0},
    {"P_Eve_UIStudio_Gear_End", 511, 2640, 0, 0},
    {"P_Eve_UIStudio_Gear_Start", 519, 2640, 0, 0},
    {"P_Eve_UIStudio_Hair_Start", 501, 2639, 0, 0},
    {"P_Eve_UIStudio_Hide", 499, 2639, 0, 0},
    {"P_Eve_UIStudio_Lily_End", 512, 2640, 0, 0},
    {"P_Eve_UIStudio_Lily_Start", 520, 2640, 0, 0},
    {"P_Eve_UIStudio_LookToBody", 524, 2640, 0, 0},
    {"P_Eve_UIStudio_Look_Loop", 525, 2640, 0, 0},
    {"P_Eve_UIStudio_Menu_Loop", 502, 2639, 0, 0},
    {"P_Eve_UIStudio_Menu_Start", 503, 2639, 0, 0},
    {"P_Eve_UIStudio_Nanosuit_End", 513, 2640, 0, 0},
    {"P_Eve_UIStudio_Nanosuit_Start", 521, 2640, 0, 0},
    {"P_Eve_UIStudio_Shop_Start", 504, 2639, 0, 0},
    {"P_Eve_UIStudio_Show", 500, 2639, 0, 0},
    {"P_Eve_UWSWim_Dead_L", 208, 265, 1, 651},
    {"P_Eve_WallRun_Loop", 209, 266, 1, 0},
    {"P_Eve_sword_use_FlashGrenade", 210, 267, 5, 120},
    {"P_Eve_sword_use_cgrenade", 211, 272, 5, 122},
    {"P_Eve_sword_use_pgrenade", 212, 277, 5, 120},
};

inline constexpr uint16_t kShowById[] = {
    0,  // 16
    2,  // 17
    3,  // 18
    4,  // 19
    5,  // 20
    6,  // 21
    7,  // 22
    8,  // 23
    9,  // 24
    10,  // 25
    11,  // 26
    12,  // 27
    23,  // 28
    24,  // 29
    25,  // 30
    26,  // 31
    27,  // 32
    28,  // 33
    31,  // 34
    32,  // 35
    33,  // 36
    34,  // 37
    35,  // 38
    40,  // 39
    41,  // 40
    42,  // 41
    45,  // 42
    46,  // 43
    47,  // 44
    48,  // 45
    49,  // 46
    50,  // 47
    51,  // 48
    53,  // 49
    54,  // 50
    55,  // 51
    56,  // 52
    57,  // 53
    58,  // 54
    59,  // 55
    60,  // 56
    66,  // 57
    67,  // 58
    68,  // 59
    69,  // 60
    70,  // 61
    71,  // 62
    72,  // 63
    73,  // 64
    74,  // 65
    75,  // 66
    76,  // 67
    77,  // 68
    78,  // 69
    79,  // 70
    80,  // 71
    81,  // 72
    82,  // 73
    83,  // 74
    84,  // 75
    85,  // 76
    86,  // 77
    87,  // 78
    88,  // 79
    89,  // 80
    90,  // 81
    91,  // 82
    92,  // 83
    93,  // 84
    94,  // 85
    95,  // 86
    96,  // 87
    97,  // 88
    98,  // 89
    99,  // 90
    100,  // 91
    101,  // 92
    146,  // 93
    179,  // 94
    180,  // 95
    181,  // 96
    182,  // 97
    183,  // 98
    184,  // 99
    185,  // 100
    186,  // 101
    187,  // 102
    188,  // 103
    189,  // 104
    190,  // 105
    191,  // 106
    192,  // 107
    193,  // 108
    194,  // 109
    195,  // 110
    196,  // 111
    197,  // 112
    198,  // 113
    199,  // 114
    200,  // 115
    201,  // 116
    202,  // 117
    203,  // 118
    204,  // 119
    205,  // 120
    206,  // 121
    207,  // 122
    208,  // 123
    209,  // 124
    210,  // 125
    211,  // 126
    212,  // 127
    213,  // 128
    214,  // 129
    215,  // 130
    216,  // 131
    217,  // 132
    218,  // 133
    219,  // 134
    220,  // 135
    221,  // 136
    222,  // 137
    223,  // 138
    224,  // 139
    225,  // 140
    226,  // 141
    227,  // 142
    228,  // 143
    229,  // 144
    230,  // 145
    231,  // 146
    232,  // 147
    233,  // 148
    234,  // 149
    235,  // 150
    236,  // 151
    237,  // 152
    238,  // 153
    239,  // 154
    240,  // 155
    241,  // 156
    242,  // 157
    243,  // 158
    244,  // 159
    245,  // 160
    246,  // 161
    247,  // 162
    248,  // 163
    249,  // 164
    250,  // 165
    251,  // 166
    252,  // 167
    253,  // 168
    254,  // 169
    255,  // 170
    256,  // 171
    257,  // 172
    258,  // 173
    259,  // 174
    260,  // 175
    261,  // 176
    262,  // 177
    263,  // 178
    264,  // 179
    265,  // 180
    266,  // 181
    267,  // 182
    268,  // 183
    269,  // 184
    270,  // 185
    271,  // 186
    272,  // 187
    273,  // 188
    274,  // 189
    275,  // 190
    276,  // 191
    281,  // 192
    282,  // 193
    283,  // 194
    284,  // 195
    285,  // 196
    286,  // 197
    289,  // 198
    291,  // 199
    292,  // 200
    293,  // 201
    294,  // 202
    295,  // 203
    355,  // 204
    459,  // 205
    460,  // 206
    461,  // 207
    539,  // 208
    540,  // 209
    541,  // 210
    542,  // 211
    543,  // 212
    142,  // 213
    296,  // 214
    297,  // 215
    298,  // 216
    299,  // 217
    368,  // 218
    369,  // 219
    384,  // 220
    385,  // 221
    386,  // 222
    406,  // 223
    407,  // 224
    408,  // 225
    409,  // 226
    410,  // 227
    411,  // 228
    412,  // 229
    413,  // 230
    414,  // 231
    415,  // 232
    416,  // 233
    417,  // 234
    418,  // 235
    419,  // 236
    420,  // 237
    421,  // 238
    422,  // 239
    423,  // 240
    424,  // 241
    425,  // 242
    426,  // 243
    427,  // 244
    428,  // 245
    429,  // 246
    430,  // 247
    431,  // 248
    432,  // 249
    433,  // 250
    434,  // 251
    107,  // 252
    108,  // 253
    109,  // 254
    110,  // 255
    111,  // 256
    112,  // 257
    113,  // 258
    114,  // 259
    115,  // 260
    116,  // 261
    117,  // 262
    118,  // 263
    119,  // 264
    120,  // 265
    121,  // 266
    122,  // 267
    123,  // 268
    124,  // 269
    125,  // 270
    126,  // 271
    127,  // 272
    128,  // 273
    129,  // 274
    130,  // 275
    131,  // 276
    132,  // 277
    133,  // 278
    134,  // 279
    135,  // 280
    136,  // 281
    137,  // 282
    138,  // 283
    139,  // 284
    140,  // 285
    141,  // 286
    43,  // 287
    44,  // 288
    104,  // 289
    143,  // 290
    144,  // 291
    145,  // 292
    147,  // 293
    148,  // 294
    149,  // 295
    150,  // 296
    151,  // 297
    152,  // 298
    153,  // 299
    154,  // 300
    155,  // 301
    156,  // 302
    157,  // 303
    158,  // 304
    159,  // 305
    160,  // 306
    161,  // 307
    162,  // 308
    163,  // 309
    164,  // 310
    165,  // 311
    166,  // 312
    167,  // 313
    168,  // 314
    169,  // 315
    170,  // 316
    171,  // 317
    172,  // 318
    173,  // 319
    174,  // 320
    175,  // 321
    176,  // 322
    177,  // 323
    178,  // 324
    277,  // 325
    278,  // 326
    279,  // 327
    280,  // 328
    300,  // 329
    301,  // 330
    302,  // 331
    303,  // 332
    304,  // 333
    305,  // 334
    306,  // 335
    307,  // 336
    308,  // 337
    309,  // 338
    310,  // 339
    311,  // 340
    312,  // 341
    313,  // 342
    314,  // 343
    315,  // 344
    316,  // 345
    317,  // 346
    318,  // 347
    319,  // 348
    320,  // 349
    321,  // 350
    322,  // 351
    323,  // 352
    324,  // 353
    325,  // 354
    326,  // 355
    327,  // 356
    328,  // 357
    329,  // 358
    330,  // 359
    331,  // 360
    332,  // 361
    333,  // 362
    334,  // 363
    335,  // 364
    336,  // 365
    337,  // 366
    338,  // 367
    339,  // 368
    340,  // 369
    341,  // 370
    342,  // 371
    343,  // 372
    344,  // 373
    345,  // 374
    346,  // 375
    347,  // 376
    348,  // 377
    349,  // 378
    350,  // 379
    351,  // 380
    352,  // 381
    353,  // 382
    354,  // 383
    356,  // 384
    357,  // 385
    358,  // 386
    359,  // 387
    360,  // 388
    361,  // 389
    362,  // 390
    363,  // 391
    364,  // 392
    365,  // 393
    366,  // 394
    367,  // 395
    370,  // 396
    371,  // 397
    372,  // 398
    373,  // 399
    374,  // 400
    375,  // 401
    376,  // 402
    377,  // 403
    378,  // 404
    379,  // 405
    380,  // 406
    381,  // 407
    382,  // 408
    383,  // 409
    387,  // 410
    388,  // 411
    389,  // 412
    390,  // 413
    391,  // 414
    392,  // 415
    393,  // 416
    394,  // 417
    395,  // 418
    396,  // 419
    397,  // 420
    398,  // 421
    399,  // 422
    400,  // 423
    401,  // 424
    402,  // 425
    403,  // 426
    404,  // 427
    405,  // 428
    435,  // 429
    436,  // 430
    437,  // 431
    438,  // 432
    439,  // 433
    440,  // 434
    441,  // 435
    442,  // 436
    443,  // 437
    444,  // 438
    445,  // 439
    446,  // 440
    447,  // 441
    448,  // 442
    449,  // 443
    450,  // 444
    451,  // 445
    452,  // 446
    453,  // 447
    454,  // 448
    455,  // 449
    456,  // 450
    457,  // 451
    458,  // 452
    462,  // 453
    464,  // 454
    465,  // 455
    466,  // 456
    467,  // 457
    472,  // 458
    473,  // 459
    474,  // 460
    475,  // 461
    476,  // 462
    477,  // 463
    478,  // 464
    479,  // 465
    480,  // 466
    481,  // 467
    482,  // 468
    483,  // 469
    484,  // 470
    485,  // 471
    486,  // 472
    487,  // 473
    488,  // 474
    489,  // 475
    490,  // 476
    491,  // 477
    492,  // 478
    493,  // 479
    494,  // 480
    495,  // 481
    496,  // 482
    497,  // 483
    498,  // 484
    499,  // 485
    500,  // 486
    501,  // 487
    502,  // 488
    503,  // 489
    504,  // 490
    505,  // 491
    506,  // 492
    507,  // 493
    508,  // 494
    509,  // 495
    510,  // 496
    511,  // 497
    512,  // 498
    528,  // 499
    538,  // 500
    527,  // 501
    533,  // 502
    534,  // 503
    537,  // 504
    52,  // 505
    513,  // 506
    517,  // 507
    519,  // 508
    521,  // 509
    523,  // 510
    525,  // 511
    529,  // 512
    535,  // 513
    514,  // 514
    518,  // 515
    520,  // 516
    522,  // 517
    524,  // 518
    526,  // 519
    530,  // 520
    536,  // 521
    515,  // 522
    516,  // 523
    531,  // 524
    532,  // 525
    1,  // 526
    14,  // 527
    15,  // 528
    17,  // 529
    18,  // 530
    20,  // 531
    21,  // 532
    30,  // 533
    36,  // 534
    37,  // 535
    13,  // 536
    16,  // 537
    19,  // 538
    22,  // 539
    29,  // 540
    38,  // 541
    39,  // 542
    287,  // 543
    288,  // 544
    290,  // 545
    102,  // 546
    103,  // 547
    105,  // 548
    106,  // 549
    463,  // 550
    468,  // 551
    469,  // 552
    470,  // 553
    471,  // 554
    61,  // 555
    62,  // 556
    63,  // 557
    64,  // 558
    65,  // 559
};

// The id of a show object name, 0 when it has no row.
inline uint16_t show_id(std::string_view name) {
    size_t lo = 0, hi = sizeof(kShows) / sizeof(kShows[0]);
    while (lo < hi) {
        size_t mid = (lo + hi) / 2;
        int c = name.compare(kShows[mid].name);
        if (c == 0) return kShows[mid].id;
        if (c < 0) hi = mid; else lo = mid + 1;
    }
    return 0;
}

// The row of a show id, nullptr when it has none.
inline const ShowRow *show_row(uint16_t id) {
    if (id < kFirstShow || size_t(id - kFirstShow) >= sizeof(kShowById) / sizeof(kShowById[0])) return nullptr;
    return &kShows[kShowById[id - kFirstShow]];
}

}  // namespace coop::mmo::bodies
