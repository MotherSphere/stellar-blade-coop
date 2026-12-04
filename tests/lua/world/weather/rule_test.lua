-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's rules (world/weather/rule.lua): the wx= and wxf= lines, solo, the state in its order, the sky bits.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rule=require('world.weather.rule')

-- 1. The native lines; an older DLL has none.
local text='engine=on\nsky=cycle h=12.0000\nwx=on r=xion k=storm a=0.750 w=0.525 m=0.000 au=1 '
    ..'bolt=170000123,2500,1029 src=steam cal=1 tox=12\nwxf=now=1763380000;desert:sand:1763380920:1763381370;halls:rain:1:2\n'
local n=Rule.native(text)
assert(n.state=='on' and n.r=='xion' and n.k=='storm' and n.a==0.75 and n.w==0.525 and n.m==0 and n.au==true)
assert(n.bolt.n==170000123 and n.bolt.age==2500 and n.bolt.m==1029 and n.src=='steam' and n.cal==1 and n.tox==12)
assert(Rule.native('engine=on\nsky=off\n')==nil and Rule.native(nil)==nil)
assert(Rule.native('wx=none r=none k=clear a=0.000 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1').state=='none')
local f=Rule.forecast(text)
assert(#f==2 and f.now==1763380000 and f[1].r=='desert' and f[1].k=='sand' and f[1].from==1763380920 and f[1].to==1763381370)
assert(f[2].r=='halls' and f[2].k=='rain' and f[2].from==1 and f[2].to==2)
assert(#Rule.forecast('wxf=now=5\n')==0 and Rule.forecast('wxf=now=5\n').now==5)
assert(Rule.forecast('engine=on\n')==nil and Rule.forecast(nil)==nil)
assert(Rule.forecast('wxf=xion:rain:1:2\n')==nil,'No shared clock in the line: no forecast')

-- 2. Solo: no linked member, no match, no realm. Hosting with nobody linked is still solo.
assert(Rule.solo({mode='none',members={}}))
assert(not Rule.solo({mode='host',members={{id='1',linked=true}}}))
assert(not Rule.solo({mode='guest',members={{id='1',linked=true},{id='2',linked=false}}}))
assert(Rule.solo({mode='host',members={{id='1',linked=false}}}),'Hosting with nobody linked')
assert(not Rule.solo({mode='none',members={},match={state='searching'}}),'A match')
assert(not Rule.solo({mode='none',members={},realm=true}),'The realm')
assert(Rule.solo({}),'Nothing known: no link')

-- 3. The state, first match first.
local X={name='xion',index=4}
local function st(s) return (Rule.state(s)) end
assert(st({region=nil,setting_on=false,solo=true,why='Boss Challenge'})=='none')
for _,why in ipairs({'Boss Challenge','training room','SBO lobby'}) do
    assert(st({region=X,setting_on=false,solo=true,why=why})=='down',why)
    assert(select(2,Rule.state({region=X,setting_on=true,solo=false,why=why}))==why)
end
assert(st({region=X,setting_on=false,solo=true,why='photo mode'})=='off')
assert(st({region=X,setting_on=false,solo=false,why='clock'})=='on','The setting counts in solo only')
for _,why in ipairs({'photo mode',"another player's pause"}) do
    assert(st({region=X,setting_on=true,solo=true,why=why})=='held',why)
end
for _,why in ipairs({'pinned','Night Operation','match hour'}) do
    assert(st({region=X,setting_on=true,solo=true,why=why})=='still',why)
end
for _,why in ipairs({'clock','fixed map','daynight=off','coop daynight off','Xion story night','no map',
    'coop off'}) do
    assert(st({region=X,setting_on=true,solo=true,why=why})=='on',why)
end
assert(st({region=X,setting_on=true,solo=true})=='on','Day/night off: nil')
-- SB's story sandstorm stands a sandstorm down, after the zone rule; any other kind goes on.
local D={name='desert',index=1}
assert(st({region=D,setting_on=true,solo=true,why='clock',kind='sand',sb_sand=true})=='down')
assert(select(2,Rule.state({region=D,setting_on=true,solo=true,why='clock',kind='sand',sb_sand=true}))=='SB sandstorm')
assert(select(2,Rule.state({region=D,setting_on=true,solo=true,why='training room',kind='sand',sb_sand=true}))==
    'training room')
assert(st({region=D,setting_on=true,solo=true,why='clock',kind='toxic',sb_sand=true})=='on')
assert(st({region=D,setting_on=true,solo=true,why='clock',kind='sand',sb_sand=false})=='on')

-- 4. The sky bits: the weather's light only while on or held; the region always, 127 without one.
assert(select(1,Rule.sky_bits('on',X))==true and select(2,Rule.sky_bits('on',X))==4)
assert(Rule.sky_bits('held',X)==true)
for _,s in ipairs({'off','still','none','down'}) do assert(Rule.sky_bits(s,X)==false,s) end
assert(select(2,Rule.sky_bits('none',nil))==127 and Rule.sky_bits(nil,nil)==false)

-- 5. The kinds a test spell may set.
assert(Rule.KINDS.rain and Rule.KINDS.clear and Rule.KINDS.toxic and not Rule.KINDS.hail)
print('weather rule_test ok')
