-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character (characters/commands.lua): a roster id and off go to the wear, the word alone and status to its
-- status line; list names the roster (characters/roster.lua) with or without the wear; another word or one too many
-- is refused with the use line; without the wear (no Steam link) every word but list says so. The roster's rows carry
-- a body and a face path. The wiring (characters/wiring.lua) hands the commands M.characters.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Commands=require('characters.commands')
local Roster=require('characters.roster')
local USE='Use: coop character [<name> [mix]|off|list]'
assert(Roster.list[1]=='tachy' and Roster.list[2]=='raven' and Roster.list[3]=='kaya' and Roster.list[4]=='scarlet'
    and Roster.list[5]=='hazel' and Roster.list[6]=='kara' and Roster.list[7]=='enya' and Roster.list[8]=='mothersphere'
    and Roster.list[9]=='rael' and Roster.list[10]=='roxanne' and Roster.list[11]=='lily'
    and Roster.list[12]=='lily_stargazer' and Roster.list[13]=='lily_rainy' and Roster.list[14]=='lily_shower'
    and Roster.list[15]=='lily_offduty' and Roster.list[16]=='lily_dayoff' and Roster.list[17]=='lily_yorha'
    and Roster.list[18]=='iberis' and #Roster.list==18,
    'The roster: tachy, raven, kaya, scarlet, hazel, kara, enya, mothersphere, rael, roxanne, Lily\'s seven outfits, iberis')
-- Lily: one row per outfit, each body and its face rebuilt in SBO's pak, all seven wearing the one hair cut on SB's
-- EVE_HR_05 rig, her own size.
local LILY={lily='Artemis',lily_stargazer='Stargazer',lily_rainy='Rainy',lily_shower='Shower',lily_offduty='OffDuty',
    lily_dayoff='DayOff',lily_yorha='YoRHa'}
for id,asset in pairs(LILY) do
    local row=Roster.get(id); local d='/Game/Art/Character/SBO/Lily/SBO_Lily_'..asset
    assert(row.body==d..'_Body.SBO_Lily_'..asset..'_Body' and row.face==d..'_Face.SBO_Lily_'..asset..'_Face'
        and row.hide_face==nil and row.resize==true and row.hide_hair==true and row.physics==nil and row.materials==nil,id)
    assert(row.hair.mesh=='/Game/Art/Character/SBO/Lily/SBO_Lily_Hair.SBO_Lily_Hair'
        and row.hair.anim=='/Game/Art/Character/PC/00_HR/EVE_HR_05/EVE_HR_05_AnimBP.EVE_HR_05_AnimBP_C'
        and row.hair.physics==nil and row.hair.rotation.Pitch==-90 and row.hair.rotation.Yaw==0
        and row.hair.rotation.Roll==-90 and row.hair.location.X==0 and row.hair.location.Y==0
        and row.hair.location.Z==0,id..' hair: her one hair on the EVE_HR_05 rig, its AnimBP, the Hair_*_Part1 frame')
end
assert(Roster.get('lily').name=='Lily' and Roster.get('lily_stargazer').name=='Lily (Stargazer Coat)'
    and Roster.get('lily_yorha').name=='Lily (YoRHa No.9 Type S)','Lily names')
-- Hazel: her body rebuilt in SBO's pak, her own size, no face of her own (Mesh_Face hidden), EVE's hair hidden.
local hazel=Roster.get('hazel')
assert(hazel.name=='Hazel' and hazel.body=='/Game/Art/Character/SBO/Hazel/SBO_Hazel_Body.SBO_Hazel_Body'
    and hazel.face==nil and hazel.hide_face==true and hazel.resize==true and hazel.hide_hair==true and hazel.hair==nil
    and hazel.physics==nil and hazel.materials==nil,'Hazel row')
-- Kara: her body rebuilt in SBO's pak, Kaya's face fitted on her head, her hair on EVE_HR_01's rig, her own size.
local kara=Roster.get('kara')
assert(kara.name=='Kara' and kara.body=='/Game/Art/Character/SBO/Kara/SBO_Kara_Body.SBO_Kara_Body'
    and kara.face=='/Game/Art/Character/SBO/Kara/SBO_Kara_Face.SBO_Kara_Face' and kara.hide_face==nil
    and kara.resize==true and kara.hide_hair==true and kara.physics==nil and kara.materials==nil,'Kara row')
assert(kara.hair.mesh=='/Game/Art/Character/SBO/Kara/SBO_Kara_Hair.SBO_Kara_Hair'
    and kara.hair.anim=='/Game/Art/Character/PC/00_HR/EVE_HR_01/EVE_HR_01_AnimBP.EVE_HR_01_AnimBP_C'
    and kara.hair.physics==nil and kara.hair.rotation.Pitch==-90 and kara.hair.rotation.Yaw==0
    and kara.hair.rotation.Roll==-90 and kara.hair.location.X==0 and kara.hair.location.Y==0
    and kara.hair.location.Z==0,'Kara hair: her mesh on the EVE_HR_01 rig, its AnimBP, the Hair_*_Part1 frame')
-- Enya: her C body and her own face rebuilt in SBO's pak, her hair on EVE_HR_Nikke_02's rig, her own size.
local enya=Roster.get('enya')
assert(enya.name=='Enya' and enya.body=='/Game/Art/Character/SBO/Enya/SBO_Enya_Body.SBO_Enya_Body'
    and enya.face=='/Game/Art/Character/SBO/Enya/SBO_Enya_Face.SBO_Enya_Face' and enya.hide_face==nil
    and enya.resize==true and enya.hide_hair==true and enya.physics==nil and enya.materials==nil,'Enya row')
assert(enya.hair.mesh=='/Game/Art/Character/SBO/Enya/SBO_Enya_Hair.SBO_Enya_Hair'
    and enya.hair.anim=='/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_02/EVE_HR_Nikke_02_AnimBP.EVE_HR_Nikke_02_AnimBP_C'
    and enya.hair.physics==nil and enya.hair.rotation.Pitch==-90 and enya.hair.rotation.Yaw==0
    and enya.hair.rotation.Roll==-90 and enya.hair.location.X==0 and enya.hair.location.Y==0
    and enya.hair.location.Z==0,'Enya hair: her mesh on the EVE_HR_Nikke_02 rig, its AnimBP, the Hair_*_Part1 frame')
-- Mother Sphere: her body (skirt on CH_P_EVE_50's chains, named in the mesh) and her own face rebuilt in SBO's pak,
-- her hair on EVE_HR_Nier_03's rig as Kaya's, her own size.
local ms=Roster.get('mothersphere')
assert(ms.name=='Mother Sphere' and ms.body=='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Body.SBO_MotherSphere_Body'
    and ms.face=='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Face.SBO_MotherSphere_Face' and ms.hide_face==nil
    and ms.resize==true and ms.hide_hair==true and ms.physics==nil and ms.materials==nil,'Mother Sphere row')
assert(ms.hair.mesh=='/Game/Art/Character/SBO/MotherSphere/SBO_MotherSphere_Hair.SBO_MotherSphere_Hair'
    and ms.hair.anim=='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C'
    and ms.hair.physics==nil and ms.hair.rotation.Pitch==-90 and ms.hair.rotation.Yaw==0
    and ms.hair.rotation.Roll==-90 and ms.hair.location.X==0 and ms.hair.location.Y==0
    and ms.hair.location.Z==0,'Mother Sphere hair: her mesh on the EVE_HR_Nier_03 rig, its AnimBP, the Hair_*_Part1 frame')
-- Rael: her body (cape on CH_P_EVE_20's chains, named in the mesh, mask on the head) and her own face rebuilt in SBO's
-- pak, her ponytail on EVE_HR_Nier_03's rig as Kaya's hair, her own size.
local rael=Roster.get('rael')
assert(rael.name=='Rael' and rael.body=='/Game/Art/Character/SBO/Rael/SBO_Rael_Body.SBO_Rael_Body'
    and rael.face=='/Game/Art/Character/SBO/Rael/SBO_Rael_Face.SBO_Rael_Face' and rael.hide_face==nil
    and rael.resize==true and rael.hide_hair==true and rael.physics==nil and rael.materials==nil,'Rael row')
assert(rael.hair.mesh=='/Game/Art/Character/SBO/Rael/SBO_Rael_Hair.SBO_Rael_Hair'
    and rael.hair.anim=='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C'
    and rael.hair.physics==nil and rael.hair.rotation.Pitch==-90 and rael.hair.rotation.Yaw==0
    and rael.hair.rotation.Roll==-90 and rael.hair.location.X==0 and rael.hair.location.Y==0
    and rael.hair.location.Z==0,'Rael hair: her mesh on the EVE_HR_Nier_03 rig, its AnimBP, the Hair_*_Part1 frame')
-- Roxanne: her body (skirt on CH_P_EVE_20's chains, named in the mesh) and her own face with its respirator rebuilt in
-- SBO's pak, her hair and hoses on EVE_HR_Nier_03's rig as Kaya's hair, her own size.
local rox=Roster.get('roxanne')
assert(rox.name=='Roxanne' and rox.body=='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Body.SBO_Roxanne_Body'
    and rox.face=='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Face.SBO_Roxanne_Face' and rox.hide_face==nil
    and rox.resize==true and rox.hide_hair==true and rox.physics==nil and rox.materials==nil,'Roxanne row')
assert(rox.hair.mesh=='/Game/Art/Character/SBO/Roxanne/SBO_Roxanne_Hair.SBO_Roxanne_Hair'
    and rox.hair.anim=='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C'
    and rox.hair.physics==nil and rox.hair.rotation.Pitch==-90 and rox.hair.rotation.Yaw==0
    and rox.hair.rotation.Roll==-90 and rox.hair.location.X==0 and rox.hair.location.Y==0
    and rox.hair.location.Z==0,'Roxanne hair: her mesh on the EVE_HR_Nier_03 rig, its AnimBP, the Hair_*_Part1 frame')
-- Iberis: her body (skirt on CH_P_EVE_50's chains, named in the mesh) and Lily's JALI2 face with her eye material
-- rebuilt in SBO's pak, her hair on CH_P_EVE_Hair25's rig, her own size.
local ib=Roster.get('iberis')
assert(ib.name=='Iberis' and ib.body=='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Body.SBO_Iberis_Body'
    and ib.face=='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Face.SBO_Iberis_Face' and ib.hide_face==nil
    and ib.resize==true and ib.hide_hair==true and ib.physics==nil and ib.materials==nil,'Iberis row')
assert(ib.hair.mesh=='/Game/Art/Character/SBO/Iberis/SBO_Iberis_Hair.SBO_Iberis_Hair'
    and ib.hair.anim=='/Game/Art/Character/PC/00_HR/EVE_HR_25/CH_P_EVE_Hair25_AnimBP.CH_P_EVE_Hair25_AnimBP_C'
    and ib.hair.physics==nil and ib.hair.rotation.Pitch==-90 and ib.hair.rotation.Yaw==0
    and ib.hair.rotation.Roll==-90 and ib.hair.location.X==0 and ib.hair.location.Y==0
    and ib.hair.location.Z==0,'Iberis hair: her mesh on the CH_P_EVE_Hair25 rig, its AnimBP, the Hair_*_Part1 frame')
-- Kaya is rebuilt on EVE's skeleton in SBO's pak, keeps her own size and hides EVE's hair (hers is in her body).
local kaya=Roster.get('kaya')
assert(kaya.name=='Kaya' and kaya.resize==true and kaya.hide_hair==true and kaya.physics==nil,'Kaya row')
assert(kaya.body=='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Body.SBO_Kaya_Body'
    and kaya.face=='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Face.SBO_Kaya_Face','Kaya paths')
assert(kaya.hair.mesh=='/Game/Art/Character/SBO/Kaya/SBO_Kaya_Hair.SBO_Kaya_Hair'
    and kaya.hair.anim=='/Game/DLC_1/Art/Character/PC/00_HR/EVE_HR_Nier_03/EVE_HR_Nier_03_AnimBP.EVE_HR_Nier_03_AnimBP_C'
    and kaya.hair.physics==nil and kaya.hair.rotation.Pitch==-90 and kaya.hair.rotation.Yaw==0
    and kaya.hair.rotation.Roll==-90,'Kaya hair: her mesh on the NieR 3 hair rig, its AnimBP, no physics asset')
assert(not Roster.get('tachy').resize and not Roster.get('raven').resize,'Tachy and Raven have EVE\'s rig')
-- Scarlet: SB's own EVE version of her body with her skin on slot 1 (Basebody), her face, SB's Nikke hair on SBHair.
local scarlet=Roster.get('scarlet')
assert(scarlet.name=='Scarlet' and scarlet.resize==false and scarlet.hide_hair==true and scarlet.physics==nil
    and scarlet.body=='/Game/DLC_2/Art/Character/PC/CH_P_EVE_Nikke_01/CH_P_EVE_Nikke_01.CH_P_EVE_Nikke_01'
    and scarlet.face=='/Game/DLC_2/Art/Character/Monster/CH_M_NA_961/CH_M_NA_961_Facial.CH_M_NA_961_Facial','Scarlet row')
assert(#scarlet.materials==1 and scarlet.materials[1].slot==1 and scarlet.materials[1].path==
    '/Game/DLC_2/Art/Character/Monster/CH_M_NA_961/Materials/MI_CH_M_NA_961_Skin.MI_CH_M_NA_961_Skin','Scarlet skin')
assert(scarlet.hair.mesh=='/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_01/EVE_HR_Nikke_01.EVE_HR_Nikke_01'
    and scarlet.hair.anim==
        '/Game/DLC_2/Art/Character/PC/00_HR/EVE_HR_Nikke_01/EVE_HR_Nikke_01_AnimBP.EVE_HR_Nikke_01_AnimBP_C'
    and scarlet.hair.physics==nil and scarlet.hair.rotation.Pitch==-90 and scarlet.hair.rotation.Yaw==0
    and scarlet.hair.rotation.Roll==-90 and scarlet.hair.location.X==0 and scarlet.hair.location.Y==0
    and scarlet.hair.location.Z==0,'Scarlet hair: the Nikke hair, its AnimBP, the Hair_*_Part1 frame')
for _,id in ipairs(Roster.list) do
    local row=Roster.get(id)
    assert(row and row.id==id and row.name and row.body:find('^/Game/') and (row.face or ''):find('^/Game/')
        or row.face==nil and row.hide_face==true,id)
end
assert(Roster.get('nobody')==nil,'An unknown id has no row')
local calls={}
local Cmd=Commands.new({wear={put=function(id,mix) calls[#calls+1]='put '..id..(mix and ' mix' or ''); return true,'put '..id end,
    off=function() calls[#calls+1]='off'; return true,'off' end,
    status=function() calls[#calls+1]='status'; return true,'status' end,
    probe=function() calls[#calls+1]='probe'; return true,'probe' end}})
for i,w in ipairs({{'tachy','put tachy'},{'raven','put raven'},{'off','off'},{'status','status'},{nil,'status'}}) do
    local ok,line=Cmd.character(w[1])
    assert(ok and line==w[2] and calls[i]==w[2],tostring(line))
end
for _,words in ipairs({{'nobody'},{'tachy','now'},{'off','now'},{'list','now'}}) do
    local ok,line=Cmd.character(table.unpack(words))
    assert(not ok and line==USE and #calls==5,tostring(line))
end
local ok,line=Cmd.character('list')
assert(ok and line=='coop character: tachy (Tachy), raven (Raven), kaya (Kaya), scarlet (Scarlet), hazel (Hazel), kara (Kara), enya (Enya), mothersphere (Mother Sphere), rael (Rael), roxanne (Roxanne), lily (Lily), lily_stargazer (Lily (Stargazer Coat)), lily_rainy (Lily (Rainy Day)), lily_shower (Lily (Shower Day)), lily_offduty (Lily (Off-duty)), lily_dayoff (Lily (Day Off)), lily_yorha (Lily (YoRHa No.9 Type S)), iberis (Iberis)' and #calls==5,line)
ok,line=Cmd.character('tachy','mix')
assert(ok and calls[6]=='put tachy mix','mix reaches the wear')
ok,line=Cmd.character('probe')
assert(ok and line=='probe' and calls[#calls]=='probe','probe reaches the wear')
ok,line=Cmd.character('off','mix')
assert(not ok and line==USE and #calls==7,'mix only follows a name')
local bare=Commands.new({})
ok,line=bare.character('list')
assert(ok and line=='coop character: tachy (Tachy), raven (Raven), kaya (Kaya), scarlet (Scarlet), hazel (Hazel), kara (Kara), enya (Enya), mothersphere (Mother Sphere), rael (Rael), roxanne (Roxanne), lily (Lily), lily_stargazer (Lily (Stargazer Coat)), lily_rainy (Lily (Rainy Day)), lily_shower (Lily (Shower Day)), lily_offduty (Lily (Off-duty)), lily_dayoff (Lily (Day Off)), lily_yorha (Lily (YoRHa No.9 Type S)), iberis (Iberis)',line)
for _,word in ipairs({'tachy','off','status'}) do
    ok,line=bare.character(word)
    assert(not ok and line=='coop character needs the Steam link and the native part',line)
end
ok,line=bare.character('nobody')
assert(not ok and line==USE,line)
-- coop character pick: the character creator (o.creator()) on its Character tab, its answer given back; a word after
-- pick is refused; no creator (no Steam link) or an off module's stub says what it needs.
local tabs={}
local picker=Commands.new({creator=function()
    return {open=function(tab) tabs[#tabs+1]=tab; return false,'EVE is in a fight' end}
end})
ok,line=picker.character('pick')
assert(ok==false and line=='EVE is in a fight' and tabs[1]==2,tostring(line))
ok,line=picker.character('pick','now')
assert(not ok and line=='Use: coop character pick' and #tabs==1,line)
for _,creator in ipairs({function() end,function() return require('main.loader').STUB end}) do
    ok,line=Commands.new({creator=creator}).character('pick')
    assert(not ok and line=='coop character pick needs the Steam link and the co-op UI',tostring(line))
end
-- wiring (it builds characters/stage.lua, which reads characters/wear.lua's helpers)
package.loaded.UEHelpers={GetPlayer=function() return nil end}
local shown={}
local M={characters={put=function(id) return true,'wired '..id end,worn=function() end},
    tell=function(build) shown[#shown+1]=build(require('ui.text').en) end}
local wired=require('characters.wiring').new(M)
ok,line=wired.character('raven')
assert(ok and line=='wired raven',line)
assert(shown[1]=='Raven is on. coop character off brings EVE back.',tostring(shown[1]))
print('characters_commands_test ok')
