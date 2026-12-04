-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character's roster (characters/roster.lua): 18 rows with unique ids. Each row has a look number, the character
-- code realm players receive. The numbers are frozen here: a number never moves to another row and is never reused.
-- EVE is look 0 and has no row. Lily's seven rows carry of='lily', the group the creator's outfit row walks.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Roster=require('characters.roster')
local LOOK={tachy=1,raven=2,kaya=3,scarlet=4,hazel=5,kara=6,enya=7,mothersphere=8,rael=9,roxanne=10,lily=11,
    lily_stargazer=12,lily_rainy=13,lily_shower=14,lily_offduty=15,lily_dayoff=16,lily_yorha=17,iberis=18}
local LILY={lily=true,lily_stargazer=true,lily_rainy=true,lily_shower=true,lily_offduty=true,lily_dayoff=true,
    lily_yorha=true}
assert(#Roster.list==18,#Roster.list)
local ids,looks,lilies={},{},0
for _,id in ipairs(Roster.list) do
    assert(not ids[id],'id twice: '..id)
    ids[id]=true
    local row=Roster.get(id)
    assert(row and row.id==id,id)
    assert(row.look==LOOK[id],id..' look '..tostring(row.look))
    assert(not looks[row.look],'look twice: '..tostring(row.look))
    looks[row.look]=true
    if LILY[id] then assert(row.of=='lily',id..' of'); lilies=lilies+1
    else assert(row.of==nil,id..' has of') end
end
for n=1,18 do assert(looks[n],'look '..n..' missing') end
assert(lilies==7,lilies)
assert(Roster.get('eve')==nil,'EVE has no row')
print('characters_roster_test ok')
