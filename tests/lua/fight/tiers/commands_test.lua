-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/commands.lua: coop tiers [status|on|off|pay|force <1-3|boss>] over a fake tiers flow.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Commands=require('fight.tiers.commands')
local f={set={},forced={}}
local tiers={
    line=function() return 'tiers: off save off' end,
    set=function(on) f.set[#f.set+1]=on if f.refuse then return false,f.refuse end return true end,
    pay=function() if f.refuse then return nil,f.refuse end return 12,nil end,
    force=function(word) f.forced[#f.forced+1]=word return true end,
}
local c=Commands.new({tiers=tiers})
local ok,said=c.tiers()
assert(ok and said=='tiers: off save off')
assert(c.tiers('status')==true)
ok,said=c.tiers('on')
assert(ok and said:find('on for this save',1,true) and f.set[1]==true,said)
ok,said=c.tiers('off')
assert(ok and said:find('off for this save',1,true) and f.set[2]==false,said)
ok,said=c.tiers('pay')
assert(ok and said:find('12',1,true),said)
assert(c.tiers('force','boss') and f.forced[1]=='boss')
f.refuse='world tiers run on a co-op save only'
ok,said=c.tiers('on')
assert(ok==false and said==f.refuse)
ok,said=c.tiers('pay')
assert(ok==false and said==f.refuse)
for _,bad in ipairs({{'x'},{'on','x'},{'status','x'},{'pay','x'},{'force'},{'force','1','2'}}) do
    ok,said=c.tiers(bad[1],bad[2],bad[3])
    assert(ok==false and said:find('^Use: coop tiers'),tostring(said))
end
print('tiers commands_test ok')
