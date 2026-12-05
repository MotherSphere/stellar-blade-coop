-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/legacy/spmenu.lua's syncOutfits in a temporary game folder with outfits_all.txt: the DekCNS list
-- names every version as OutfitDatas (one shared mesh per group of versions, the version's own materials) and has no
-- OutfitPaths, which would name meshes the rebuilt SurvivalProtocolOutfits_P no longer holds.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local SEP=package.config:sub(1,1)
local V=require('online.modes.sp.outfits.variants')

local root=os.tmpname()
os.remove(root)
local dir=root..'\\Binaries\\Win64\\ue4ss\\Mods\\RoguelikeMode'
local out=root..'\\Content\\Paks\\~mods\\SurvivalProtocolOutfits'
if SEP=='\\' then
    os.execute('mkdir "'..dir..'"')
    os.execute('mkdir "'..out..'"')
end
local f=assert(io.open(dir..'\\outfits_all.txt','w'))
f:write('all\n')
f:close()

local env=setmetatable({},{__index=_G})
env._G=env
env.require=require
local M=assert(loadfile('mod/StellarCoop/Scripts/online/modes/sp/legacy/spmenu.lua','t',env))()
M.init({dir=dir,log=function() end,try=pcall,valid=function(x) return x~=nil end,
    safe=function(fn,...) return pcall(fn,...) end})
M.syncOutfits()

local h=assert(io.open(out..'\\survival_protocol_outfits.dekcns.json','r'))
local body=h:read('a')
h:close()
assert(not body:find('OutfitPaths',1,true),'OutfitPaths still written')
local _,datas=body:gsub('"OutfitDatas"','')
assert(datas==6,'outfits '..datas)
local _,meshes=body:gsub('"Mesh"','')
assert(meshes==49,'versions '..meshes)
-- Misa's version 3 sits on the v1 mesh with its own v3 materials.
local mats={}
for i,m in ipairs(V.materials('d4_misa',3)) do mats[i]='"'..m..'"' end
local want='{"Mesh": "'..V.mesh('d4_misa',3)..'", "Materials": ['..table.concat(mats,', ')..']'
assert(body:find(want,1,true),'Misa v3 entry missing')
assert(not body:find('SK_d4_misa_v3',1,true),'a dropped mesh is named')
print('online/modes/sp/legacy/spmenu_outfits_test ok')
