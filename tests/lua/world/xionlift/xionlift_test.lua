-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop lift (world/xionlift/commands.lua): place, remove and ride go to their calls, status and the word alone to the
-- status; another word or one too many is refused with the use line; without the Steam link every word says so. The
-- wiring (world/xionlift/wiring.lua) builds the lift with the link's actors store and its notices in the menu's words,
-- and builds none without the link.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Commands=require('world.xionlift.commands')
local calls={}
local function call(name) return function() calls[#calls+1]=name; return true,name end end
local Cmd=Commands.new({lift={place=call('place'),remove=call('remove'),press=call('press'),status=call('status')}})
local USE='Use: coop lift [place|remove|ride|status]'
for i,w in ipairs({{'place','place'},{'remove','remove'},{'ride','press'},{'status','status'},{nil,'status'}}) do
    local ok,line=Cmd.lift(w[1])
    assert(ok and line==w[2] and calls[i]==w[2],tostring(line))
end
for _,words in ipairs({{'up'},{'place','now'}}) do
    local ok,line=Cmd.lift(table.unpack(words))
    assert(not ok and line==USE and #calls==5,line)
end
local ok,line=Commands.new({}).lift('place')
assert(not ok and line=='coop lift needs the Steam link and the native part',line)
-- wiring
package.loaded.UEHelpers={}
local built
package.loaded['world.xionlift.lift']={new=function(o) built=o; return {status=function() return true,'wired' end} end}
package.loaded['world.xionlift.engine']={}
package.loaded['core.keep']={want=function() end}
local told,names={},{}
local M={print=function() end,coop_slot=function() return true end,photo_state=function() return '0' end,
    riding=function() return false end,tell=function(build) told[#told+1]=build(require('ui.text').fr) end,
    link={status=function() return '' end,mode=function() return 'none' end,read_file=function() end,
        write_file=function() return true end,store=function(name) names[#names+1]=name; return {} end}}
local wired=require('world.xionlift.wiring').new(M)
assert(names[1]=='coop-lift-actors.txt' and #names==1 and built.store,'The actors\' store')
built.say('placed')
built.say('failed')
built.say('arrival')
assert(told[1]=='Ascenseur posé ici.' and told[2]=='L\'ascenseur est revenu.'
    and told[3]=='L\'ascenseur n\'a pas pu amener EVE dans sa cabine.',tostring(told[3]))
ok,line=wired.lift('status')
assert(ok and line=='wired' and M.lift)
M.link=nil
wired=require('world.xionlift.wiring').new(M)
assert(not M.lift and #names==1,'No lift without the Steam link')
print('xionlift_test ok')
