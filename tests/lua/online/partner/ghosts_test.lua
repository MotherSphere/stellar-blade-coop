-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- One ghost per remote member of a match lobby, slots 1 to 6: made the first time her slot shows, toggled on once, fed
-- her slot's remote table every 250 ms, ticked and placed each frame, toggled off at coop off. Slot 0 is main.lua's.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local members,remotes,made,vits={},{},{},{}
local link={members=function() return members end,remote=function(k) return table.unpack(remotes[k] or {}) end,
    slot=function(k) return {k=k} end,vitals=function(id) return vits[id] end}
local function make(files,k,solo)
    local g={k=files.k,on=false,calls={},solo=solo}
    function g.toggle() g.on=not g.on; return true,'toggled' end
    function g.active() return g.on end
    function g.remote(...) g.calls[#g.calls+1]={...} end
    function g.tick() g.ticked=(g.ticked or 0)+1 end
    function g.place() g.placed=(g.placed or 0)+1 end
    made[k]=g; return g
end
local G=require('online.partner.ghosts').new(link,make)
members={{id='2002',slot=0,linked=true},{id='4003',slot=1,linked=true},{id='4004',slot=3,linked=true}}
remotes={[1]={7,1,'peer'},[3]={9,2,'peer'}}
G.sync()
assert(made[0]==nil and made[1].k==1 and made[3].k==3 and made[1].on and made[3].on,'slots 1 and 3, not slot 0')
assert(made[1].calls[1][1]==7 and made[3].calls[1][2]==2)
G.tick(); G.place()
assert(made[1].ticked==1 and made[3].placed==1)
members={{id='2002',slot=0,linked=true},{id='4003',slot=1,linked=true}}; remotes[3]=nil
G.sync()
assert(#made[3].calls==2 and made[3].calls[2][1]==nil,'a gone member clears her ghost')
G.off(); assert(not made[1].on and not made[3].on)
-- What the ghosts say comes back as {ok, message}, with the slot; a ghost that raises is said once and the others go on.
do
    members,remotes,made={{id='5005',slot=2,linked=true},{id='5006',slot=4,linked=true}},{},{}
    local H=require('online.partner.ghosts').new(link,make)
    local said=H.sync()
    assert(#said==2 and said[1][1]==true and said[1][2]=='slot 2: toggled' and said[2][2]=='slot 4: toggled',
        tostring(said[1] and said[1][2]))
    made[2].tick=function() error('broken',0) end
    made[4].tick=function() return false,'stopped' end
    said=H.tick()
    assert(#said==2 and said[1][1]==false and said[1][2]:find('^slot 2: error') and said[1][2]:find('broken',1,true)
        and said[2][1]==false and said[2][2]=='slot 4: stopped',tostring(said[1] and said[1][2]))
    said=H.tick()
    assert(#said==1 and said[1][2]=='slot 4: stopped','the error once')
    assert(#H.place()==0,'nothing to say')
    assert(H.get(2)==made[2] and H.get(4)==made[4] and H.get(1)==nil and H.get(0)==nil,'get(k): slot k\'s ghost')
end
-- Each ghost knows whether the member in its slot is in a solo area, from her vitals' zone type.
members,remotes,made={{id='5',slot=2,linked=true}},{},{}
vits={['5']={zone=6}}
require('online.partner.ghosts').new(link,make).sync()
assert(made[2].solo()==true)
vits['5'].zone=1
assert(made[2].solo()==false)
vits['5']=nil
assert(made[2].solo()==false,'No vitals: not solo')
-- ghost_kept_in_same_sp_run: in a solo area, a member of our SP run (her vitals' party = ours, from party()) keeps her
-- ghost. other_run_still_hidden: another run's member, or ours 0 (not in a run), does not.
local ours=77
members,remotes,made={{id='5',slot=2,linked=true}},{},{}
vits={['5']={zone=6,party=77}}
require('online.partner.ghosts').new(link,make,function() return ours end).sync()
assert(made[2].solo()==false,'ghost_kept_in_same_sp_run')
vits['5'].party=78
assert(made[2].solo()==true,'other_run_still_hidden')
ours,vits['5'].party=0,0
assert(made[2].solo()==true,'Not in a run: hidden')
-- Slot 0's check (online/partner/wiring.lua) is the same rule.
local Ghosts=require('online.partner.ghosts')
assert(Ghosts.solo({zone=6,party=77},77)==false and Ghosts.solo({zone=6,party=78},77)==true
    and Ghosts.solo(nil,77)==false and Ghosts.solo({zone=1,party=0},0)==false)
print('ghosts_test ok')
