-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/clock.lua: the ledger keys of a raid and what they say. Made-up ledgers, as sp_raid.keys('raid') gives.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Clock=require('world.raids.clock')

local T=1800000000 -- a made-up unix time
local function day(t) return os.date('%Y-%m-%d',t) end
local function line(kind,key,amount,state) return {kind=kind,key=key,amount=amount,state=state or 'done'} end
local logs={}
local function log(m) logs[#logs+1]=m end

-- the keys
assert(Clock.warp_key(2,T)=='raidwarp2#'..T)
assert(Clock.back_key(2,T)=='raidback2#'..T)
assert(Clock.kill_key(3,T)=='raid3@'..day(T)..'#'..T)
-- an arena kill: the run id after #, the day of the time given
assert(Clock.kill_key(3,'76500000000000001-1-'..T..'-4',T)=='raid3@'..day(T)..'#76500000000000001-1-'..T..'-4')
assert(Clock.kill_key(0,T)==nil and Clock.kill_key(3,'x')==nil and Clock.kill_key(3,'a-b-c-d')==nil)

-- the time of a key: digits are a unix time, a run id gives its third dash field
assert(Clock.time_of('raid3@2027-01-15#'..T)==T)
assert(Clock.time_of('raid3@2027-01-15#76500000000000001-1-'..(T+5)..'-4')==T+5)
assert(Clock.time_of('raid3@2027-01-15#76500000000000001-1-x-4')==nil)
assert(Clock.time_of('raid3@2027-01-15#')==nil and Clock.time_of('raid3@2027-01-15')==nil)

-- last kill: the highest time among raid<tier>@ lines, both forms; other tiers, warps and refunds do not count
local lines={
    line('spend','raidwarp2#'..(T+9000),10),
    line('pay','raidback2#'..(T+9000),10),
    line('pay',Clock.kill_key(2,T),50),
    line('pay',Clock.kill_key(2,'76500000000000001-1-'..(T+600)..'-2',T+600),10),
    line('pay',Clock.kill_key(5,T+5000),125),
    line('pay','raid2@2027-01-15#76500000000000001-1-later-3',10),
}
assert(Clock.last_kill(lines,2,log)==T+600)
assert(#logs==1 and logs[1]:find('raid2@2027-01-15#76500000000000001-1-later-3',1,true),logs[1])
assert(Clock.last_kill(lines,5)==T+5000 and Clock.last_kill(lines,1)==nil)
-- raid1@ is not raid12@ nor raid1x: a tier is matched up to its @
assert(Clock.last_kill({line('pay','raid12@'..day(T)..'#'..T,5)},1)==nil)

-- respawn: down for 3600 s after the last kill
assert(Clock.back_in(lines,2,T+600)==3600)
assert(Clock.back_in(lines,2,T+600+3599)==1)
assert(Clock.back_in(lines,2,T+600+3600)==0)
assert(Clock.back_in(lines,1,T)==0)
-- a clock moved back before the kill still says at most 3600 s
assert(Clock.back_in(lines,2,T-100000)==3600)

-- first kill of the day: no raid<tier>@<today> line, pending or done
assert(Clock.first_today(lines,2,T)==false)
assert(Clock.first_today(lines,2,T+86400*2)==true)
assert(Clock.first_today(lines,1,T)==true)
assert(Clock.first_today({line('pay',Clock.kill_key(2,T),50,'pending')},2,T)==false)
-- a retry of the same kill finds its own key and is still the first: the amount stays the same
assert(Clock.first_today({line('pay',Clock.kill_key(2,T),50,'pending')},2,T,Clock.kill_key(2,T))==true)
assert(Clock.reward(lines,2,T+86400*2)==50 and Clock.reward(lines,2,T+10)==10)
assert(Clock.reward({line('pay',Clock.kill_key(2,T),50)},2,T,Clock.kill_key(2,T))==50)
assert(Clock.reward(lines,9,T)==nil)

-- a dropped line wrote nothing: it is no kill
local dropped={line('pay',Clock.kill_key(4,T),100,'dropped')}
assert(Clock.last_kill(dropped,4)==nil and Clock.first_today(dropped,4,T)==true)

-- spent: the warp's line state, nil when the ledger did not spend it (a dropped line spent nothing)
assert(Clock.spent(lines,2,T+9000)=='done')
assert(Clock.spent(lines,2,T+9001)==nil and Clock.spent(lines,3,T+9000)==nil)
assert(Clock.spent({line('spend','raidwarp2#'..T,10,'pending')},2,T)=='pending')
assert(Clock.spent({line('spend','raidwarp2#'..T,10,'dropped')},2,T)==nil)

-- nil or a broken list reads as no lines
assert(Clock.last_kill(nil,2)==nil and Clock.back_in(nil,2,T)==0 and Clock.first_today(nil,2,T)==true)
assert(Clock.last_kill({{key=5},{}},2)==nil)

-- a row's state: locked before down, down before how the spot is fought; no spot or no ledger lines: unavailable
local open,shut={tier=2,open=true},{tier=2,open=false}
assert(Clock.state(shut,'world',lines,T+600)=='locked')
local st,secs=Clock.state(open,'world',lines,T+600+60)
assert(st=='down' and secs==3540,tostring(st))
assert(Clock.state(open,'world',lines,T+600+3600)=='world')
assert(Clock.state(open,'arena',lines,T+600+3600)=='arena')
assert(Clock.state(open,nil,lines,T)=='unavailable' and Clock.state(open,'world',nil,T)=='unavailable')
assert(Clock.state({tier=1,open=true},'arena',{},T)=='arena')

print('clock_test ok')
