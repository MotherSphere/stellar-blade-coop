-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.staff's copy of online/mmo/hash.lua (December 2026), to name a region in coop gm tp's answers: online.mmo
-- owns its own; a fix here does not reach it.
-- The map hash of the SBO shared world: FNV-1a 32 of a map's world package path, lowercased, as core/unreal.lua's
-- map_of gives it. A realm region is one map: the join's region, the presence's map, the pose header's map field and
-- the regions line of the server's world.conf all use this number (SBO-Server docs/relay.md "Map hash", with the same
-- five test vectors as tests/lua/online/mmo/hash_test.lua).
local Hash={}
function Hash.of(path)
    local h=2166136261
    for i=1,#path do h=((h~path:byte(i))*16777619)&0xffffffff end
    return h
end
-- The hash as the status line shows it: 8 lowercase hex digits.
function Hash.hex(h) return string.format('%08x',h) end
return Hash
