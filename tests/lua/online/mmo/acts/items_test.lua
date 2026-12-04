-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/acts/items.lua on a fake ItemTable: a row name to its Id, an unknown one to 0, the outfit record's hex
-- (DESIGN 8.1, little endian, colours above 254 or unread as 255), the table read once, a failed read giving the zero
-- outfit and one log line.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Items=require('online.mmo.acts.items')

local reads,logs=0,{}
local items=Items.new({rows=function() reads=reads+1 return {A=101,B=202} end,log=function(l) logs[#logs+1]=l end})
assert(items.id_of('A')==101 and items.id_of('B')==202 and items.id_of('nope')==0 and items.id_of('-')==0)
assert(items.outfit_hex{suit='A',hair='B',ear='-',face='-',colours={0,3,255,300},pony=1}==
    '010100000003ffff65000000ca0000000000000000000000')
assert(items.outfit_hex{suit='-',hair='-',ear='B',face='A',colours={-1,254},pony=2}==
    '01020000fffeffff0000000000000000ca00000065000000')
assert(reads==1 and #logs==0) -- Read once a session.

local broken=Items.new({rows=function() error('no table') end,log=function(l) logs[#logs+1]=l end})
assert(broken.outfit_hex{suit='A',hair='B',colours={0,0,0,0},pony=1}=='01'..string.rep('00',23))
assert(broken.id_of('A')==0 and #logs==1 and logs[1]==Items.LOG)
print('online_mmo_acts_items_test ok')
