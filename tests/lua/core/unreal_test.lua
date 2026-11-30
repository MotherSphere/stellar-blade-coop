-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- core/unreal.lua's kind: the UE4SS type name of a typed object, nil for an object whose __index raises (a stale
-- one), a table with no type, a number or nil; a wrapped parameter opened by value_of and valid; text nil for a value
-- whose ToString is not callable; no garbage per call.
-- The helpers the modules share: why without the file and line, metres from cm, her for an SBCharacter only; game_text,
-- a StringTable_UI word in the game's language: nil while the table is not loaded or its id is no name (nothing asked
-- then), for a key it does not hold, an empty text or any error.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local U=require('core.unreal')
local function object(fields)
    fields.type=fields.type or function() return 'UObject' end
    fields.IsValid=fields.IsValid or function() return true end
    return setmetatable({},{__index=fields})
end
local obj=object({})
local stale=setmetatable({},{__index=function(_,k) error('no '..k) end})
assert(U.kind(obj)=='UObject')
assert(U.kind(stale)==nil and U.kind({})==nil and U.kind(3)==nil and U.kind('UObject')==nil and U.kind(nil)==nil)
local param=object({type=function() return 'RemoteUnrealParam' end,get=function() return obj end})
assert(U.value_of(param)==obj and U.valid(param)==obj and U.valid(stale)==nil)
assert(U.valid(object({IsValid=function() return false end}))==nil)

-- text: a string as it is, an object's ToString; nil for a value whose ToString is not callable. In game, a UE4SS object
-- answers a missing method with a TrivialObject (truthy, not callable): name:ToString() raised every tick
-- ('core\unreal.lua:48: attempt to call a TrivialObject value (method 'ToString')').
assert(U.text('BS_01')=='BS_01' and U.text(object({ToString=function() return 'BS_02' end}))=='BS_02')
assert(U.text(object({type=function() return 'RemoteUnrealParam' end,get=function()
    return object({ToString=function() return 'BS_03' end}) end}))=='BS_03','a wrapped name opened first')
local trivial=setmetatable({},{__name='TrivialObject'})
assert(U.text(object({ToString=trivial}))==nil,'a TrivialObject in place of ToString: nil')
assert(U.text(object({ToString=setmetatable({},{__call=function() return 'BS_04' end})}))=='BS_04',
    'a callable UFunction object: its answer')
assert(not pcall(U.text,nil) and not pcall(U.text,stale),'nil or a stale object still raise (callers pcall them)')

-- No garbage: a function made in each call was 80 B a call (800 KB here).
collectgarbage('collect'); collectgarbage('stop')
local before=collectgarbage('count')
for _=1,10000 do U.kind(obj) end
local after=collectgarbage('count')
collectgarbage('restart')
assert(after-before<1,string.format('U.kind left %.1f KiB of garbage over 10000 calls',after-before))

assert(U.why('mod/x.lua:12: no row')=='no row' and U.why('a: b:3: c')=='c' and U.why('plain')=='plain')
assert(U.why(nil)=='nil')
assert(U.metres({X=0,Y=0,Z=0},{X=300,Y=-400,Z=0})==5 and U.metres({X=1,Y=2,Z=3},{X=1,Y=2,Z=103})==1)
local SBC=object({})
StaticFindObject=function(path) return path=='/Script/SB.SBCharacter' and SBC or nil end
local eve=object({IsA=function(_,c) return c==SBC end})
assert(U.her(eve)==eve and U.her(object({IsA=function() return false end}))==nil and U.her(nil)==nil)

-- game_text: the table's id a name and the key registered, its text; anything less, nil. Another table by its path.
local STRINGS='/Game/Local/Localize/StringTable_UI.StringTable_UI'
local ITEMS='/Game/Local/Localize/ItemStringTable.ItemStringTable'
local loaded,named,asked,words=false,false,0,{UI_Cancel='Annuler',UI_Empty=''}
local tables={[STRINGS]=words,[ITEMS]={Item_BetaCrystal_Name='Or'}}
EFindName={FNAME_Find=1}
FName=function(text,find)
    assert(tables[text] and find==EFindName.FNAME_Find,'never a new name')
    return object({GetComparisonIndex=function() return named and 7 or 0 end,ToString=function() return text end})
end
local STL=object({IsRegisteredTableEntry=function(_,id,key)
    asked=asked+1
    if key=='UI_Raise' then error('stale table') end
    return tables[id:ToString()][key]~=nil or key=='UI_Raise'
end})
local KTL=object({TextFromStringTable=function(_,id,key)
    return object({ToString=function() return tables[id:ToString()][key] end})
end})
StaticFindObject=function(path)
    if tables[path] then return loaded and object({}) or nil end
    return ({['/Script/Engine.Default__KismetStringTableLibrary']=STL,
        ['/Script/Engine.Default__KismetTextLibrary']=KTL})[path]
end
assert(U.game_text('UI_Cancel')==nil and asked==0,'Not loaded: nothing asked')
loaded=true
assert(U.game_text('UI_Cancel')==nil and asked==0,'Loaded, its id no name: nothing asked')
named=true
assert(U.game_text('UI_Cancel')=='Annuler' and U.game_text('UI_Missing')==nil and U.game_text('UI_Empty')==nil)
assert(U.game_text('UI_Raise')==nil,'An error: nil')
assert(U.game_text('Item_BetaCrystal_Name',ITEMS)=='Or' and U.game_text('Item_BetaCrystal_Name')==nil)
assert(U.game_text('UI_Cancel',ITEMS)==nil,'Its key read in the table at the path')
print('unreal_test ok')
