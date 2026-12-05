-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The outfit variants of SurvivalProtocolOutfits_P as rebuilt on 2026-12-04 without duplicate meshes: in each outfit
-- versions 1-4 share the mesh SK_<key>_v1 and versions 5-8 share SK_<key>_v5 (d6_valkyrie's version 9 has its own).
-- A version is a mesh plus a material list. BASE[key] lists each mesh's first version with its material slots in
-- order, read from the cooked meshes of the old pak (retoc to-legacy, then each SkeletalMesh's material entries).
-- Version v's list is its base list with "_v<base>_" changed to "_v<v>_" in every path (true for all 49 versions of
-- the old pak). legacy/spmenu.lua's syncOutfits writes them as DekCNS OutfitDatas.
local V={}
V.ROOT='/Game/OutfitMods/SurvivalProtocol/'
V.BASE={
    d1_elebrith={
        {first=1,last=4,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatSatin.MI_d1_elebrith_v1_SPQ_CatSatin',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatLatexAcc.MI_d1_elebrith_v1_SPQ_CatLatexAcc',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatTrim.MI_d1_elebrith_v1_SPQ_CatTrim',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatChrome.MI_d1_elebrith_v1_SPQ_CatChrome',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatGold.MI_d1_elebrith_v1_SPQ_CatGold',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatMetal.MI_d1_elebrith_v1_SPQ_CatMetal',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_d1_elebrith_latex.MI_d1_elebrith_v1_d1_elebrith_latex',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatInner.MI_d1_elebrith_v1_SPQ_CatInner',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v1_SPQ_CatZipTape.MI_d1_elebrith_v1_SPQ_CatZipTape',
        }},
        {first=5,last=8,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatSatin.MI_d1_elebrith_v5_SPQ_CatSatin',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatLatexAcc.MI_d1_elebrith_v5_SPQ_CatLatexAcc',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatTrim.MI_d1_elebrith_v5_SPQ_CatTrim',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatChrome.MI_d1_elebrith_v5_SPQ_CatChrome',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatGold.MI_d1_elebrith_v5_SPQ_CatGold',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatMetal.MI_d1_elebrith_v5_SPQ_CatMetal',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_d1_elebrith_latex.MI_d1_elebrith_v5_d1_elebrith_latex',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatInner.MI_d1_elebrith_v5_SPQ_CatInner',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_CatZipTape.MI_d1_elebrith_v5_SPQ_CatZipTape',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_EarLatex.MI_d1_elebrith_v5_SPQ_EarLatex',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_EarTrim.MI_d1_elebrith_v5_SPQ_EarTrim',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_EarSatin.MI_d1_elebrith_v5_SPQ_EarSatin',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_EarChrome.MI_d1_elebrith_v5_SPQ_EarChrome',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SPQ_EarGold.MI_d1_elebrith_v5_SPQ_EarGold',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d1_elebrith_v5_SP_CatGem.MI_d1_elebrith_v5_SP_CatGem',
        }},
    },
    d2_scifi={
        {first=1,last=4,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v1_d2_scifi_plates.MI_d2_scifi_v1_d2_scifi_plates',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v1_d2_scifi_under.MI_d2_scifi_v1_d2_scifi_under',
        }},
        {first=5,last=8,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v5_d2_scifi_plates.MI_d2_scifi_v5_d2_scifi_plates',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v5_d2_scifi_under.MI_d2_scifi_v5_d2_scifi_under',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v5_SP_MaskShell.MI_d2_scifi_v5_SP_MaskShell',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v5_SP_MaskMetal.MI_d2_scifi_v5_SP_MaskMetal',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d2_scifi_v5_SP_MaskGlow.MI_d2_scifi_v5_SP_MaskGlow',
        }},
    },
    d3_lily={
        {first=1,last=4,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v1_d3_lily_bra.MI_d3_lily_v1_d3_lily_bra',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v1_d3_lily_pants.MI_d3_lily_v1_d3_lily_pants',
        }},
        {first=5,last=8,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v5_d3_lily_bra.MI_d3_lily_v5_d3_lily_bra',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v5_d3_lily_pants.MI_d3_lily_v5_d3_lily_pants',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v5_SP_ShadesLens.MI_d3_lily_v5_SP_ShadesLens',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d3_lily_v5_SP_ShadesFrame.MI_d3_lily_v5_SP_ShadesFrame',
        }},
    },
    d4_misa={
        {first=1,last=4,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v1_d4_misa_harness.MI_d4_misa_v1_d4_misa_harness',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v1_d4_misa_stocking.MI_d4_misa_v1_d4_misa_stocking',
        }},
        {first=5,last=8,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v5_d4_misa_harness.MI_d4_misa_v5_d4_misa_harness',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v5_d4_misa_stocking.MI_d4_misa_v5_d4_misa_stocking',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v5_SP_BeretTrim.MI_d4_misa_v5_SP_BeretTrim',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v5_SP_BeretFelt.MI_d4_misa_v5_SP_BeretFelt',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d4_misa_v5_SP_BeretBadge.MI_d4_misa_v5_SP_BeretBadge',
        }},
    },
    d5_royal={
        {first=1,last=4,materials={
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v1_d5_royal_bodice.MI_d5_royal_v1_d5_royal_bodice',
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v1_d5_royal_briefs.MI_d5_royal_v1_d5_royal_briefs',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v1_d5_royal_gloves.MI_d5_royal_v1_d5_royal_gloves',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v1_d5_royal_skirt.MI_d5_royal_v1_d5_royal_skirt',
        }},
        {first=5,last=8,materials={
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_d5_royal_bodice.MI_d5_royal_v5_d5_royal_bodice',
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_d5_royal_briefs.MI_d5_royal_v5_d5_royal_briefs',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_d5_royal_gloves.MI_d5_royal_v5_d5_royal_gloves',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_d5_royal_skirt.MI_d5_royal_v5_d5_royal_skirt',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_SP_Horn.MI_d5_royal_v5_SP_Horn',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d5_royal_v5_SP_HornTip.MI_d5_royal_v5_SP_HornTip',
        }},
    },
    d6_valkyrie={
        {first=1,last=4,materials={
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_bikini.MI_d6_valkyrie_v1_d6_valkyrie_bikini',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_bikini_trim.MI_d6_valkyrie_v1_d6_valkyrie_bikini_trim',
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_collar.MI_d6_valkyrie_v1_d6_valkyrie_collar',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_gloves.MI_d6_valkyrie_v1_d6_valkyrie_gloves',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_pasties.MI_d6_valkyrie_v1_d6_valkyrie_pasties',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_ring.MI_d6_valkyrie_v1_d6_valkyrie_ring',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v1_d6_valkyrie_stock.MI_d6_valkyrie_v1_d6_valkyrie_stock',
        }},
        {first=5,last=8,materials={
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_bikini.MI_d6_valkyrie_v5_d6_valkyrie_bikini',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_bikini_trim.MI_d6_valkyrie_v5_d6_valkyrie_bikini_trim',
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_collar.MI_d6_valkyrie_v5_d6_valkyrie_collar',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_gloves.MI_d6_valkyrie_v5_d6_valkyrie_gloves',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_pasties.MI_d6_valkyrie_v5_d6_valkyrie_pasties',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_ring.MI_d6_valkyrie_v5_d6_valkyrie_ring',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_d6_valkyrie_stock.MI_d6_valkyrie_v5_d6_valkyrie_stock',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_SP_ValkChrome.MI_d6_valkyrie_v5_SP_ValkChrome',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v5_SP_ValkGem.MI_d6_valkyrie_v5_SP_ValkGem',
        }},
        {first=9,last=9,materials={
            '/Game/Art/Character/PC/CH_P_EVE_ReferenceBody/Materials/MI_Basebody_V02_F2.MI_Basebody_V02_F2',
            '/Game/Art/Character/PC/CH_P_EVE_43/Materials/MI_CH_P_EVE_43.MI_CH_P_EVE_43',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_d6_valkyrie_o_pasties.MI_d6_valkyrie_v9_d6_valkyrie_o_pasties',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_d6_valkyrie_o_strings.MI_d6_valkyrie_v9_d6_valkyrie_o_strings',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_d6_valkyrie_o_thong.MI_d6_valkyrie_v9_d6_valkyrie_o_thong',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_d6_valkyrie_o_thong_trim.MI_d6_valkyrie_v9_d6_valkyrie_o_thong_trim',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_d6_valkyrie_o_ties.MI_d6_valkyrie_v9_d6_valkyrie_o_ties',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_SP_ValkChrome.MI_d6_valkyrie_v9_SP_ValkChrome',
            '/Game/OutfitMods/SurvivalProtocol/Mat2/MI_d6_valkyrie_v9_SP_ValkGem.MI_d6_valkyrie_v9_SP_ValkGem',
        }},
    },
}
-- The base group of version v of outfit key, or nil.
local function group(key,v)
    for _,g in ipairs(V.BASE[key] or {}) do
        if v>=g.first and v<=g.last then return g end
    end
end
-- The mesh object path of version v of outfit key, or nil.
function V.mesh(key,v)
    local g=group(key,v)
    if not g then return nil end
    return string.format('%s%s/SK_%s_v%d.SK_%s_v%d',V.ROOT,key,key,g.first,key,g.first)
end
-- The material object paths of version v of outfit key in slot order, or nil.
function V.materials(key,v)
    local g=group(key,v)
    if not g then return nil end
    local out={}
    for i,p in ipairs(g.materials) do
        out[i]=(p:gsub('_v'..g.first..'_','_v'..v..'_'))
    end
    return out
end
return V
