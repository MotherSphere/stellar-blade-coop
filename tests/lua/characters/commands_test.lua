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
assert(Roster.list[1]=='tachy' and Roster.list[2]=='raven' and Roster.list[3]=='kaya','The roster: tachy, raven, kaya')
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
for _,id in ipairs(Roster.list) do
    local row=Roster.get(id)
    assert(row and row.id==id and row.name and row.body:find('^/Game/') and row.face:find('^/Game/'),id)
end
assert(Roster.get('nobody')==nil,'An unknown id has no row')
local calls={}
local Cmd=Commands.new({wear={put=function(id,mix) calls[#calls+1]='put '..id..(mix and ' mix' or ''); return true,'put '..id end,
    off=function() calls[#calls+1]='off'; return true,'off' end,
    status=function() calls[#calls+1]='status'; return true,'status' end}})
for i,w in ipairs({{'tachy','put tachy'},{'raven','put raven'},{'off','off'},{'status','status'},{nil,'status'}}) do
    local ok,line=Cmd.character(w[1])
    assert(ok and line==w[2] and calls[i]==w[2],tostring(line))
end
for _,words in ipairs({{'nobody'},{'tachy','now'},{'off','now'},{'list','now'}}) do
    local ok,line=Cmd.character(table.unpack(words))
    assert(not ok and line==USE and #calls==5,tostring(line))
end
local ok,line=Cmd.character('list')
assert(ok and line=='coop character: tachy (Tachy), raven (Raven), kaya (Kaya)' and #calls==5,line)
ok,line=Cmd.character('tachy','mix')
assert(ok and calls[6]=='put tachy mix','mix reaches the wear')
ok,line=Cmd.character('off','mix')
assert(not ok and line==USE and #calls==6,'mix only follows a name')
local bare=Commands.new({})
ok,line=bare.character('list')
assert(ok and line=='coop character: tachy (Tachy), raven (Raven), kaya (Kaya)',line)
for _,word in ipairs({'tachy','off','status'}) do
    ok,line=bare.character(word)
    assert(not ok and line=='coop character needs the Steam link and the native part',line)
end
ok,line=bare.character('nobody')
assert(not ok and line==USE,line)
-- wiring
local shown={}
local M={characters={put=function(id) return true,'wired '..id end,worn=function() end},
    tell=function(build) shown[#shown+1]=build(require('ui.text').en) end}
local wired=require('characters.wiring').new(M)
ok,line=wired.character('raven')
assert(ok and line=='wired raven',line)
assert(shown[1]=='Raven is on. coop character off brings EVE back.',tostring(shown[1]))
print('characters_commands_test ok')
