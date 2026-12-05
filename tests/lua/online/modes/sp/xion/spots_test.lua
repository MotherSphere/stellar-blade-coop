-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/xion/spots.lua: the cabinet and vending spots in SBO Xion over a fake EVE, a fake install check and
-- a fake menu. The shipped spots carry the coordinates read in game, apart by more than both radii. The list
-- further down is made up for this test only. Within a spot's radius (3D) on SBO Xion's map the hint gives that spot's word
-- and the press opens SP's page on its rows. Off the map, out of reach or without SP: nothing.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Spots=require('online.modes.sp.xion.spots')
local W=require('ui.text').en

-- Shipped: two spots on SBO Xion's map, a radius of 3 m at most, coordinates read in game.
assert(#Spots.LIST==2 and Spots.LIST[1].name=='cabinet' and Spots.LIST[2].name=='vending')
for _,s in ipairs(Spots.LIST) do
    assert(s.map=='/game/sbo_world/xion_p' and #s.at==3 and s.radius>0 and s.radius<=300,s.name)
end
local c,v=Spots.LIST[1].at,Spots.LIST[2].at
local apart=math.sqrt((c[1]-v[1])^2+(c[2]-v[2])^2+(c[3]-v[3])^2)
assert(apart>Spots.LIST[1].radius+Spots.LIST[2].radius,'The spots do not overlap: '..apart)

local f={installed=true,me=nil,opened={},reads=0}
local function new(list)
    return Spots.new({
        me=function() return f.me end,
        installed=function()
            f.reads=f.reads+1
            if f.installed then return true end
            return false,'Survival Protocol is not installed'
        end,
        open=function(pick) f.opened[#f.opened+1]=pick end,
        list=list,
    })
end
local MAP='/game/sbo_world/xion_p'
f.me={at={X=0,Y=0,Z=0},map=MAP}
-- The shipped list: the cabinet where EVE stood for the reading, nothing at the map's origin.
local shipped=new()
assert(shipped.hint()==nil and shipped.press()==false and #f.opened==0,'Far from both spots: no spot')
f.me={at={X=c[1],Y=c[2],Z=c[3]},map=MAP}
assert(shipped.hint().say(W)==W.spmenu.cabinet,'On the shipped cabinet spot')
f.me={at={X=0,Y=0,Z=0},map=MAP}

-- Made-up coordinates, test only.
local list={
    {name='cabinet',map=MAP,at={1000,2000,-100},radius=200,rows=Spots.LIST[1].rows},
    {name='vending',map=MAP,at={1600,2000,-100},radius=200,rows=Spots.LIST[2].rows},
}
local s=new(list)
local function at(x,y,z,map) f.me={at={X=x,Y=y,Z=z},map=map or MAP} end
local function said() local h=s.hint(); return h and h.say(W) end

at(1000,2000,-100); assert(said()==W.spmenu.cabinet,'On the cabinet spot')
at(1150,2100,-100); assert(said()==W.spmenu.cabinet,'Within 2 m flat')
at(1000,2000,150); assert(said()==nil,'2.5 m above: out of reach (3D)')
at(1000,2201,-100); assert(said()==nil,'Just past the radius')
at(1600,2000,-100); assert(said()==W.spmenu.vending,'On the vending spot')
f.reads=0
at(1000,2000,-100,'/game/e04'); assert(said()==nil and s.press()==false,'Another map')
assert(f.reads==0,'Off SBO Xion: the catalogue is not read')
f.me=nil; assert(said()==nil and s.press()==false,'No EVE read yet')
at(1000,2000,-100); f.installed=false
assert(said()==nil and s.press()==false and #f.opened==0,'Without SP: no hint, no press')
f.installed=true

-- The press: SP's page on the spot's rows (the cabinet on its tier rows, vending on its shop rows).
local rows={{id='back'},{head=true,label='Runs'},{id='tier1'},{id='tier2'},{head=true,label='Online'},{id='host'},
    {head=true,label='Shop'},{id='buy a_one'},{id='buy a_two'}}
local function first(pick) for _,r in ipairs(rows) do if not r.head and pick(r) then return r.id end end end
at(1000,2000,-100); assert(s.press()==true and first(f.opened[1])=='tier1',tostring(first(f.opened[1])))
at(1600,2000,-100); assert(s.press()==true and first(f.opened[2])=='buy a_one',tostring(first(f.opened[2])))
assert(not f.opened[1]({head=true,label='Runs'}),'A heading is never picked')
at(3000,2000,-100); assert(s.press()==false and #f.opened==2,'Out of reach: not SP\'s press')

print('sp_spots_test ok')
