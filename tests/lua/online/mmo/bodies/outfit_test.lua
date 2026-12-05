-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/bodies/outfit.lua on fake tables (field names and values as the pak's rows hold them): the long-hair and
-- force-body suit meshes, the short ponytail, the ponytail hidden by option or by a worn row, colour rows by group and
-- index, colour 255, an unknown id falling back for its own part only, a zero record giving EVE's base suit.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Outfit=require('online.mmo.bodies.outfit')
local Paths=require('online.mmo.bodies.paths')
local function u32(n) return string.format('%02x%02x%02x%02x',n&0xff,(n>>8)&0xff,(n>>16)&0xff,(n>>24)&0xff) end
local function record(o)
    local c=o.colours or {255,255,255,255}
    return string.format('01%02x0000%02x%02x%02x%02x',o.pony or 0,c[1],c[2],c[3],c[4])
        ..u32(o.suit or 0)..u32(o.hair or 0)..u32(o.ear or 0)..u32(o.face or 0)
end
local function mesh(p) return "SkeletalMesh'"..p.."'" end
local TABLES={
    ItemTable={
        BS_1={Id=101,EquipmentAlias='BS_1'},BS_2={Id=102,EquipmentAlias='BS_2'},
        Hair_A={Id=201,EquipmentAlias='Hair_A_Part1',EquipmentAlias2='Hair_A_Part2'},
        Hair_Long={Id=202,EquipmentAlias='Hair_Long_Part1',EquipmentAlias2='Hair_Long_Part2'},
        Hair_Force={Id=203,EquipmentAlias='Hair_Force_Part1',EquipmentAlias2='Hair_Force_Part2'},
        Earring_1={Id=301,EquipmentAlias='Earring_1'},Glasses_1={Id=401,EquipmentAlias='Glasses_1'},
        BS_Hide={Id=103,EquipmentAlias='BS_Hide'}},
    EquipmentTable={
        BS_1={Type=13,MountingResourcePath=mesh('/Game/S/Suit1.Suit1'),
            MountingResourcePathWhenLongHair=mesh('/Game/S/Suit1_Long.Suit1_Long'),
            MountingResourcePathWhenForceBodyType1=mesh('/Game/S/Suit1_Force.Suit1_Force'),MaterialGroup='None'},
        BS_2={Type='ESBEquipmentType::EquipmentType_Body',MountingResourcePath=mesh('/Game/S/Suit2.Suit2')},
        BS_Hide={Type=13,MountingResourcePath=mesh('/Game/S/Bayo.Bayo'),bUseHidePonytail=true,HideMeshSlot=8},
        Hair_A_Part1={Type=5,MountingResourcePath=mesh('/Game/H/A.A'),AnimAssetPath='/Game/H/A_AnimBP.A_AnimBP_C',
            AttachSocket='Bip001-Head',RelativePosition={X=0,Y=0,Z=0},RelativeRotation={Pitch=-90,Yaw=0,Roll=-90},
            MaterialGroup='EM_A',bLongHair=false,ForceBodyType=0},
        Hair_A_Part2={Type=6,MountingResourcePath=mesh('/Game/H/Pony.Pony'),AttachSocket='None',MaterialGroup='EM_A2'},
        Hair_A_Part2_Short={Type=6,MountingResourcePath=mesh('/Game/H/Pony_Short.Pony_Short'),AttachSocket='None',
            MaterialGroup='EM_A2'},
        Hair_Long_Part1={Type=5,MountingResourcePath=mesh('/Game/H/Long.Long'),AttachSocket='Bip001-Head',
            bLongHair=true},
        Hair_Force_Part1={Type=5,MountingResourcePath=mesh('/Game/H/Force.Force'),AttachSocket='Bip001-Head',
            ForceBodyType='ESBEquipmentForceBody::EquipmentForceBody_Type1'},
        Hair_Default_Part1={Type=5,MountingResourcePath=mesh('/Game/H/Def.Def'),AttachSocket='Bip001-Head'},
        Hair_Default_Part2={Type=6,MountingResourcePath=mesh('/Game/H/DefPony.DefPony'),AttachSocket='None'},
        Earring_1={Type=8,MountingResourcePath=mesh('/Game/A/Ear.Ear'),AttachSocket='Bip001-Head'},
        Glasses_1={Type=9,MountingResourcePath=mesh('/Game/A/Glasses.Glasses'),AttachSocket='Bip001-Head'}},
    EquipmentMaterialTable={
        EM_A_0={Group='EM_A',VariationIndex=0,MaterialIndex=1,MaterialAssetPath="MaterialInstanceConstant'/Game/M/A0b.A0b'"},
        EM_A_0b={Group='EM_A',VariationIndex=0,MaterialIndex=0,MaterialAssetPath='/Game/M/A0a.A0a'},
        EM_A_2={Group='EM_A',VariationIndex=2,MaterialIndex=0,MaterialAssetPath='/Game/M/A2.A2'},
        EM_A2_2={Group='EM_A2',VariationIndex=2,MaterialIndex=0,MaterialAssetPath='/Game/M/P2.P2'}}}
local reads=0
local outfit=Outfit.new({rows=function(t) reads=reads+1 return TABLES[t] end})
local function piece(parts,part)
    for _,p in ipairs(parts.pieces) do if p.part==part then return p end end
end
do -- A plain outfit: suit, hair with its ponytail, earring and glasses.
    local p=outfit.parts(record({suit=101,hair=201,ear=301,face=401,colours={255,255,255,255}}))
    assert(p.body=='/Game/S/Suit1.Suit1',p.body)
    local h=piece(p,'hair')
    assert(h.path=='/Game/H/A.A' and h.anim=='/Game/H/A_AnimBP.A_AnimBP_C' and h.socket=='Bip001-Head'
        and h.rot.Pitch==-90)
    assert(piece(p,'pony').path=='/Game/H/Pony.Pony' and piece(p,'pony').socket==nil)
    assert(piece(p,'ear').path=='/Game/A/Ear.Ear' and piece(p,'face').path=='/Game/A/Glasses.Glasses')
    assert(next(p.unknown)==nil)
end
assert(outfit.parts(record({suit=101,hair=202})).body=='/Game/S/Suit1_Long.Suit1_Long') -- long hair body
assert(outfit.parts(record({suit=101,hair=203})).body=='/Game/S/Suit1_Force.Suit1_Force') -- force body
assert(outfit.parts(record({suit=102,hair=202})).body=='/Game/S/Suit2.Suit2') -- An enum by name; no long mesh.
assert(piece(outfit.parts(record({suit=101,hair=201,pony=1})),'pony').path=='/Game/H/Pony_Short.Pony_Short') -- short ponytail
do -- hidden ponytail: by option 2, by a worn row's bUseHidePonytail; that row's HideMeshSlot 8 hides the earring
    assert(piece(outfit.parts(record({suit=101,hair=201,pony=2})),'pony')==nil)
    local p=outfit.parts(record({suit=103,hair=201,ear=301}))
    assert(piece(p,'pony')==nil and piece(p,'ear')==nil and piece(p,'hair'))
end
do -- colour rows: group EM_A at colour 0 gives its two rows by MaterialIndex; the ponytail its own group's
    local p=outfit.parts(record({suit=101,hair=201,colours={255,0,255,255}}))
    assert(#p.materials==2 and p.materials[1].index==0 and p.materials[1].material=='/Game/M/A0a.A0a'
        and p.materials[2].index==1 and p.materials[2].material=='/Game/M/A0b.A0b' and p.materials[1].part=='hair')
    p=outfit.parts(record({suit=101,hair=201,colours={255,2,255,255}}))
    assert(#p.materials==2 and p.materials[1].material=='/Game/M/A2.A2' and p.materials[2].part=='pony'
        and p.materials[2].material=='/Game/M/P2.P2')
end
assert(#outfit.parts(record({suit=101,hair=201,colours={255,255,255,255}})).materials==0) -- colour 255 skips
do -- unknown id per part: an unknown suit gives the base body and keeps her hair; an unknown hair the default hair
    local p=outfit.parts(record({suit=999,hair=201,ear=998}))
    assert(p.body==Paths.BASE_BODY and p.unknown.body and p.unknown.ear and piece(p,'hair').path=='/Game/H/A.A')
    p=outfit.parts(record({suit=101,hair=997}))
    assert(p.body=='/Game/S/Suit1.Suit1' and p.unknown.hair and piece(p,'hair').path=='/Game/H/Def.Def'
        and piece(p,'pony').path=='/Game/H/DefPony.DefPony')
    assert(outfit.parts(record({suit=301})).unknown.body) -- An earring's id as the suit: not a body row.
end
do -- zero outfit base suit
    local p=outfit.parts(record({}))
    assert(p.body==Paths.BASE_BODY and piece(p,'hair').path=='/Game/H/Def.Def' and next(p.unknown)==nil)
end
assert(reads==3,'each table read once a session: '..reads)
do -- Tables that do not read: EVE's base body, nothing else, no raise.
    local none=Outfit.new({rows=function() error('unread') end}).parts(record({suit=101,hair=201}))
    assert(none.body==Paths.BASE_BODY and #none.pieces==0)
end
print('online/mmo/bodies outfit_test ok')
