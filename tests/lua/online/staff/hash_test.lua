-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/staff/hash.lua, online.staff's copy of online/mmo/hash.lua (with tests/lua/online/mmo/hash_test.lua's
-- checks): FNV-1a 32's published values, then the five map paths SBO-Server's docs/relay.md "Map hash"
-- lists with the same numbers.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Hash=require('online.staff.hash')
assert(Hash.of('')==0x811c9dc5 and Hash.of('a')==0xe40c292c)
local VECTORS={
    {'/game/sbo_world/xion_p',2009219326,'77c240fe'},
    {'/game/art/bg/worldmap/level_p/e04',3786820721,'e1b64c71'},
    {'/game/art/bg/worldmap/level_p/f02',184682914,'0b0209a2'},
    {'/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p',2869824495,'ab0e0bef'},
    {'/game/art/bg/worldmap_dlc_01/level_p/mxiii_p',965572017,'398d75b1'},
}
for _,v in ipairs(VECTORS) do
    assert(Hash.of(v[1])==v[2],v[1]..': '..Hash.of(v[1]))
    assert(Hash.hex(Hash.of(v[1]))==v[3],v[1])
end
print('online.staff hash_test ok')
