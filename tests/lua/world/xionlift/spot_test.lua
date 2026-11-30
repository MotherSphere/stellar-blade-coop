-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The lift's record (world/xionlift/spot.lua): the key per account and co-op save, none on a solo save or with a field
-- missing; the two ends written and read back; each refused line with its number and why.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local S=require('world.xionlift.spot')
local MOD='mod=v1 steamid=76561198000000001'
assert(S.key(MOD..'\nslot=coop index=4 marker=ab saves=coop\n')=='coop-lift-76561198000000001-coop4.txt')
assert(S.key('slot=coop index=2 marker=ab saves=main\n'..MOD)=='coop-lift-76561198000000001-main2.txt')
assert(S.key(MOD..'\nslot=main index=4 marker=ab saves=coop\n')==nil,'A plain save has no lift')
assert(S.key(MOD..'\nslot=solo index=4 marker=ab saves=coop\n')==nil,'A solo save has no lift')
assert(S.key('slot=coop index=4 marker=ab saves=coop\n')==nil,'No SteamID: no key')
assert(S.key(MOD)==nil and S.key(nil)==nil,'No slot: no key')
local top={map='/game/art/bg/worldmap/level_p/e04',at={X=3100.25,Y=-2800.5,Z=-900},yaw=-139.6,half=90}
local bottom={map='/game/sbo_world/xion_p',at={X=-8304,Y=7201,Z=225},yaw=45,half=90}
local text=S.text({top=top,bottom=bottom})
assert(text=='1\ttop\t/game/art/bg/worldmap/level_p/e04\t3100.25\t-2800.5\t-900\t-139.6\t90\n'
    ..'1\tbottom\t/game/sbo_world/xion_p\t-8304\t7201\t225\t45\t90\n',text)
local ends,refused=S.read(text)
assert(#refused==0 and ends.top.at.X==3100.25 and ends.top.yaw==-139.6 and ends.bottom.map==bottom.map
    and ends.bottom.half==90,'Both ends read back')
assert(S.text({})=='' and next((S.read(nil)))==nil,'No end: an empty record')
ends=S.read(S.text({bottom=bottom}))
assert(ends.top==nil and ends.bottom.at.Z==225,'One end alone')
local bad={
    {'2\ttop\t/game/a\t1\t2\t3\t4\t90','not version 1 with 8 fields'},
    {'1\tside\t/game/a\t1\t2\t3\t4\t90','no end named'},
    {'1\ttop\t/Game/A\t1\t2\t3\t4\t90','bad map'},
    {'1\ttop\t/game/a\t1e8\t2\t3\t4\t90','bad position'},
    {'1\ttop\t/game/a\tx\t2\t3\t4\t90','bad position'},
    {'1\ttop\t/game/a\t1\t2\t3\t400\t90','bad yaw'},
    {'1\ttop\t/game/a\t1\t2\t3\t4\t5','bad half height'},
    {'1\ttop\t/game/a\t1\t2\t3\t4','not version 1 with 8 fields'},
}
for _,b in ipairs(bad) do
    ends,refused=S.read(b[1])
    assert(ends.top==nil and #refused==1 and refused[1].n==1 and refused[1].why==b[2],b[1]..': '..tostring(
        refused[1] and refused[1].why))
end
ends,refused=S.read(S.text({top=top})..S.text({top=top}))
assert(ends.top and #refused==1 and refused[1].n==2 and refused[1].why=='a second top','A second top is refused')
print('xionlift_spot_test ok')
