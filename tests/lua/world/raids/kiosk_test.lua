-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/kiosk.lua over a fake EVE, a fake SP check, a fake raid state and a fake menu. At the kiosk spot (3D,
-- within its radius, on its map) with SP's raid lines: the hint gives the raid word and the press opens the raid page
-- on its raid rows. During a raid the press opens the page anywhere, its cursor on Leave the raid. The kiosk spot here
-- is made up for this test only.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Kiosk=require('world.raids.kiosk')
local W={raids={title='Raid bosses'}}

local MAP='/game/sbo_world/xion_p'
local f={installed=true,raid=false,me=nil,opened={},reads=0}
local function new(spot)
    return Kiosk.new({
        me=function() return f.me end,
        installed=function()
            f.reads=f.reads+1
            if f.installed then return true end
            return false,'Survival Protocol is not installed'
        end,
        under_way=function() return f.raid end,
        open=function(pick) f.opened[#f.opened+1]=pick end,
        spot=spot,
    })
end
local function at(x,y,z,map) f.me={at={X=x,Y=y,Z=z},map=map or MAP} end

-- Shipped: the kiosk has no place yet. No hint, no press. SP is not asked.
local shipped=new()
at(0,0,0)
assert(shipped.hint()==nil and shipped.press()==false and #f.opened==0 and f.reads==0)

local k=new({map=MAP,at={1000,2000,-100},radius=150})
local function said() local h=k.hint(); return h and h.say(W) end
at(1000,2000,-100); assert(said()=='Raid bosses','On the kiosk spot')
at(1100,2100,-100); assert(said()=='Raid bosses','Within 1.5 m flat')
at(1000,2000,100); assert(said()==nil,'2 m above: out of reach (3D)')
f.reads=0
at(1000,2000,-100,'/game/e04'); assert(said()==nil and k.press()==false,'Another map')
assert(f.reads==0,'Away from the kiosk: SP is not asked')
f.me=nil; assert(said()==nil and k.press()==false,'No EVE read yet')
at(1000,2000,-100); f.installed=false
assert(said()==nil and k.press()==false and #f.opened==0,'Without SP: no hint, no press')
f.installed=true

local rows={{head=true,label='Raid under way'},{id='leave'},{id='menu'},{head=true,label='Wasteland'},{id='raid1'},
    {id='raid2'}}
local function first(pick) for _,r in ipairs(rows) do if not r.head and pick(r) then return r.id end end end
at(1000,2000,-100); assert(k.press()==true and first(f.opened[1])=='raid1',tostring(first(f.opened[1])))
assert(not f.opened[1]({head=true,label='Wasteland'}),'A heading is never picked')

-- During a raid: the press anywhere, even without SP's lines, lands on Leave the raid. The hint stays the kiosk's.
f.raid=true
at(50000,-3000,200,'/game/wastelanda')
assert(said()==nil,'No hint away from the kiosk')
assert(k.press()==true and first(f.opened[2])=='leave',tostring(first(f.opened[2])))
f.me=nil; assert(k.press()==true and #f.opened==3,'No EVE read: the press is still the raid page')
f.raid=false
at(3000,2000,-100); assert(k.press()==false and #f.opened==3,'Out of reach, no raid: not the kiosk\'s press')

print('kiosk_test ok')
