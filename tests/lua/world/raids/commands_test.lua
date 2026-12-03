-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/commands.lua: coop raid [status|list|go <tier>|leave|spot] over a fake flow, a fake sp_raid and a fake
-- EVE. Raid names and places are made up.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Commands=require('world.raids.commands')

local T=1800000000
local f={goes={},leaves=0,me={at={X=1234.4,Y=-50.6,Z=7},map='/game/wastelanda'}}
local c=Commands.new({
    status=function() return 'raid=idle why=none' end,
    list=function()
        if f.nolist then return nil,f.nolist end
        return {{tier=1,open=true,name='Made-up one'},{tier=2,open=false,name='Made-up two'},
            {tier=4,open=true,name='Made-up four'}}
    end,
    keys=function() return {{kind='pay',key='raid4@'..os.date('%Y-%m-%d',T)..'#'..T,amount=20,state='done'}} end,
    go=function(tier) f.goes[#f.goes+1]=tier; return true,'warping' end,
    leave=function() f.leaves=f.leaves+1; return true,'left' end,
    me=function() return f.me end,
    unix=function() return T+65 end,
    spots={{tier=1,world='WasteLandA'},{tier=2,world='WasteLandA'},{tier=4,world='WasteLandB'}},
})
local USE='Use: coop raid [status|list|go <tier>|leave|spot]'
local LIST='tier 1 Made-up one WasteLandA: arena\ntier 2 Made-up two WasteLandA: locked\n'
    ..'tier 4 Made-up four WasteLandB: back in 58:55'

local ok,m=c.raid('list'); assert(ok and m==LIST,m)
ok,m=c.raid(); assert(ok and m=='raid=idle why=none\n'..LIST,m)
ok,m=c.raid('status'); assert(ok and m=='raid=idle why=none\n'..LIST,m)
f.nolist='Survival Protocol is not installed'
ok,m=c.raid('list'); assert(not ok and m==f.nolist)
ok,m=c.raid('status'); assert(ok and m=='raid=idle why=none\nSurvival Protocol is not installed',m)
f.nolist=nil

ok,m=c.raid('go','2'); assert(ok and m=='warping' and f.goes[1]==2)
for _,bad in ipairs({{'go'},{'go','x'},{'go','1.5'},{'leave','now'},{'list','x'},{'nope'},{'go','1','2'}}) do
    ok,m=c.raid(bad[1],bad[2],bad[3]); assert(not ok and m==USE,table.concat(bad,' '))
end
assert(#f.goes==1)
ok,m=c.raid('leave'); assert(ok and m=='left' and f.leaves==1)

ok,m=c.raid('spot'); assert(ok and m=='raid spot: /game/wastelanda at=1234 -51 7',m)
f.me=nil
ok,m=c.raid('spot'); assert(not ok and m=='EVE is not read yet: try again in a moment',m)

print('raids_commands_test ok')
