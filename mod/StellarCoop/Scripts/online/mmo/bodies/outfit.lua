-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A stranger's EVE from her outfit record (DESIGN 8.1, 10.2), the way SB builds EVE from equipment, from SB's tables
-- in the viewer's own game (nothing shipped by SBO): each part's ItemTable row by Id, its EquipmentAlias (the hair's
-- EquipmentAlias2 for the ponytail) to an EquipmentTable row. The suit gives the body mesh: MountingResourcePath, or
-- MountingResourcePathWhenLongHair when the hair row has bLongHair, or MountingResourcePathWhenForceBodyType1 when it
-- has ForceBodyType Type1. Hair, ponytail, earrings (Accessory1) and face accessory (Accessory2) are pieces with the
-- row's mesh, AnimBP (AnimAssetPath), AttachSocket and relative place. The ponytail length: Short takes the row
-- <key>_Short, Removed and a worn row with bUseHidePonytail take none. Colours: the EquipmentMaterialTable rows of the
-- part row's MaterialGroup at the record's colour (VariationIndex), by MaterialIndex; 255 skips the part. A worn row's
-- HideMeshSlot hides that piece. A zero or unknown suit gives EVE's base body, a zero or unknown hair the
-- Hair_Default rows; an unknown earring or face accessory gives none: each part alone.
-- ESBEquipmentType (enumerator table 0x145e28710, Ghidra, build 26123051): Hair1 5, Ponytail 6, Accessory1 8,
-- Accessory2 9, Body 13. ESBEquipmentForceBody (0x145e295c0): None 0, Type1 1. Field names from the pak's
-- EquipmentTable, EquipmentMaterialTable and ItemTable rows (eve-extract, build 26123051).
-- o: rows(table name) -> {row name = row}, each row's fields as plain Lua values (numbers, strings, booleans, {X,Y,Z}
-- and {Pitch,Yaw,Roll} tables), read once a session; raises when unread.
local Paths=require('online.mmo.bodies.paths')
local Outfit={}
Outfit.HAIR1,Outfit.PONYTAIL,Outfit.ACCESSORY1,Outfit.ACCESSORY2,Outfit.BODY=5,6,8,9,13
Outfit.BASE_HAIR,Outfit.BASE_PONY='Hair_Default_Part1','Hair_Default_Part2'
local PART={[5]='hair',[6]='pony',[8]='ear',[9]='face',[13]='body'}
local ENUM={EquipmentType_Hair1=5,EquipmentType_Ponytail=6,EquipmentType_Accessory1=8,EquipmentType_Accessory2=9,
    EquipmentType_Body=13,EquipmentForceBody_Type1=1}
-- An enum read as a number, or as its name ('ESBEquipmentType::EquipmentType_Body'): its value, 0 for none.
local function enum(v)
    if math.type(v)=='integer' then return v end
    if type(v)=='number' then return math.floor(v) end
    return type(v)=='string' and ENUM[v:match('([%w_]+)$') or ''] or 0
end
-- "SkeletalMesh'/Game/X.X'" or "/Game/X.X": the object path; nil for '', None or nothing.
local function path_of(v)
    if type(v)~='string' or v=='' or v=='None' then return nil end
    return v:match("'([^']+)'") or v
end
local function name(v) return type(v)=='string' and v~='' and v~='None' and v or nil end
-- The 48 hex digits of the record: {pony, colours={suit, hair, ear, face}, ids={suit, hair, ear, face}}.
function Outfit.decode(hex)
    local b={}
    for i=1,24 do b[i]=tonumber((hex or ''):sub(2*i-1,2*i),16) or 0 end
    local function u32(at) return b[at]|b[at+1]<<8|b[at+2]<<16|b[at+3]<<24 end
    return {pony=b[2]&3,colours={b[5],b[6],b[7],b[8]},ids={u32(9),u32(13),u32(17),u32(21)}}
end
function Outfit.new(o)
    local self={}
    local cache={}
    local by_id
    local function rows(t)
        if cache[t]==nil then
            local ok,got=pcall(o.rows,t)
            cache[t]=ok and type(got)=='table' and got or false
        end
        return cache[t] or {}
    end
    local function item(id)
        if id==0 then return nil end
        if not by_id then
            by_id={}
            for _,r in pairs(rows('ItemTable')) do
                if math.type(r.Id)=='integer' then by_id[r.Id]=r end
            end
        end
        return by_id[id]
    end
    local function equip(key) return key and rows('EquipmentTable')[key] or nil end
    -- The parts of a record (hex): {body=<mesh path>, pieces={{part=, path=, anim=, socket=, loc=, rot=}},
    -- materials={{part=, index=, material=}}, unknown={<part>=true}}.
    function self.parts(hex)
        local r=Outfit.decode(hex)
        local out={pieces={},materials={},unknown={}}
        local suit_item,hair_item=item(r.ids[1]),item(r.ids[2])
        local suit=suit_item and equip(name(suit_item.EquipmentAlias))
        if r.ids[1]~=0 and not (suit and enum(suit.Type)==Outfit.BODY) then out.unknown.body=true; suit=nil end
        local hair_key=hair_item and name(hair_item.EquipmentAlias)
        local pony_key=hair_item and name(hair_item.EquipmentAlias2)
        local hair=equip(hair_key)
        if r.ids[2]~=0 and not hair then out.unknown.hair=true end
        if not hair then hair_key,pony_key=Outfit.BASE_HAIR,Outfit.BASE_PONY; hair=equip(hair_key) end
        local worn={{part='body',row=suit,colour=r.colours[1]},{part='hair',row=hair,colour=r.colours[2]}}
        local function accessory(part,id,want,colour)
            if id==0 then return end
            local it=item(id)
            local row=it and equip(name(it.EquipmentAlias))
            if row and enum(row.Type)==want then worn[#worn+1]={part=part,row=row,colour=colour}
            else out.unknown[part]=true end
        end
        accessory('ear',r.ids[3],Outfit.ACCESSORY1,r.colours[3])
        accessory('face',r.ids[4],Outfit.ACCESSORY2,r.colours[4])
        local hide_pony=r.pony==2
        for _,w in ipairs(worn) do if w.row and w.row.bUseHidePonytail==true then hide_pony=true end end
        local pony=not hide_pony and pony_key and (r.pony==1 and equip(pony_key..'_Short') or equip(pony_key))
        if pony then worn[#worn+1]={part='pony',row=pony,colour=r.colours[2]} end
        out.body=suit and path_of(suit.MountingResourcePath) or Paths.BASE_BODY
        if suit and hair and hair.bLongHair==true then
            out.body=path_of(suit.MountingResourcePathWhenLongHair) or out.body
        end
        if suit and hair and enum(hair.ForceBodyType)==1 then
            out.body=path_of(suit.MountingResourcePathWhenForceBodyType1) or out.body
        end
        local hidden={}
        for _,w in ipairs(worn) do
            local slot=w.row and PART[enum(w.row.HideMeshSlot)]
            if slot then hidden[slot]=true end
        end
        local materials=rows('EquipmentMaterialTable')
        for _,w in ipairs(worn) do
            local row=w.row
            if row and not hidden[w.part] then
                if w.part~='body' and path_of(row.MountingResourcePath) then
                    local socket=name(row.AttachSocket)
                    out.pieces[#out.pieces+1]={part=w.part,path=path_of(row.MountingResourcePath),
                        anim=path_of(row.AnimAssetPath),socket=socket,loc=row.RelativePosition,rot=row.RelativeRotation}
                end
                local group=name(row.MaterialGroup)
                if group and w.colour~=255 then
                    local found={}
                    for _,m in pairs(materials) do
                        if m.Group==group and m.VariationIndex==w.colour and path_of(m.MaterialAssetPath) then
                            found[#found+1]={part=w.part,index=m.MaterialIndex,material=path_of(m.MaterialAssetPath)}
                        end
                    end
                    table.sort(found,function(a,b) return a.index<b.index end)
                    for _,f in ipairs(found) do out.materials[#out.materials+1]=f end
                end
            end
        end
        return out
    end
    return self
end
return Outfit
