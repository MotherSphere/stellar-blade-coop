-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Her outfit for the realm wire (DESIGN 6.7, 8.1): the native part names her four parts by their ItemTable row names
-- (an FName differs between PCs), this file turns each into the row's numeric Id and the whole into the 24 bytes of
-- the outfit record, as 48 hex digits for "realm outfit". The ItemTable is read once a session through o.rows(), a
-- map of row name to Id (online/mmo/wiring.lua reads it through UE4SS: ForEachRow, then FindRow). The row field is
-- "Id", a UInt32 at +0x10 of SBItemTableProperty (its struct params 0x146db2cb0, Ghidra, build 26123051).
-- o: rows() -> {name=id}; log(line).
local Items={}
Items.LOG='realm outfit: the ItemTable did not read, the outfit goes out with no item'
Items.ZERO='01'..string.rep('00',23) -- ver 1, nothing else.
local function u32(n) return string.format('%02x%02x%02x%02x',n&0xff,(n>>8)&0xff,(n>>16)&0xff,(n>>24)&0xff) end
-- A colour the record carries: 0 to 254 as read, 255 for none (unread, above 254, or not a number).
local function colour(c) return (math.type(c)=='integer' and c>=0 and c<=254) and c or 255 end
function Items.new(o)
    local self={}
    local ids,failed=nil,false
    local function rows()
        if ids or failed then return ids end
        local ok,got=pcall(o.rows)
        if ok and type(got)=='table' then ids=got else
            failed=true
            o.log(Items.LOG)
        end
        return ids
    end
    -- The row's Id, 0 for none or an unknown row.
    function self.id_of(name)
        local t=rows()
        local v=t and name and t[name]
        return (math.type(v)=='integer' and v>=0 and v<=0xffffffff) and v or 0
    end
    -- f: {suit=, hair=, ear=, face= (row names, '-' for none), colours={4 numbers}, pony=0|1|2}: the record as hex,
    -- little endian (DESIGN 8.1). With no ItemTable: ver 1 and zeros.
    function self.outfit_hex(f)
        if not rows() then return Items.ZERO end
        local c=f.colours or {}
        local pony=(math.type(f.pony)=='integer' and f.pony>=0 and f.pony<=2) and f.pony or 0
        return string.format('01%02x0000%02x%02x%02x%02x',pony,colour(c[1]),colour(c[2]),colour(c[3]),colour(c[4]))
            ..u32(self.id_of(f.suit))..u32(self.id_of(f.hair))..u32(self.id_of(f.ear))..u32(self.id_of(f.face))
    end
    return self
end
return Items
