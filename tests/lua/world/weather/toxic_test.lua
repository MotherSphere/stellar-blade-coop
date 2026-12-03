-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/toxic/toxic.lua: when a toxic storm can hurt EVE (the state on or held, the wx= line's kind toxic with
-- an amount), her exposure (no roof), one notice each time such a storm starts where she is, none after off().
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Toxic=require('world.weather.toxic.toxic')
local Notice=require('world.weather.ui.notice')
local Rule=require('world.weather.rule')
local function wx(k,a) return Rule.native(string.format(
    'wx=on r=desert k=%s a=%.3f w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1 tox=0\n',k,a)) end

-- 1. Running: on or held, kind toxic, an amount above 0. No line, another kind, a calm or another state: not running.
assert(Toxic.running('on',wx('toxic',1)) and Toxic.running('held',wx('toxic',0.2)))
assert(not Toxic.running('on',wx('toxic',0)) and not Toxic.running('on',wx('sand',1)) and not Toxic.running('on',nil))
for _,s in ipairs({'off','still','none','down'}) do assert(not Toxic.running(s,wx('toxic',1)),s) end

-- 2. Exposure: only while one runs and no roof covers her.
assert(Toxic.exposed(true,false) and not Toxic.exposed(true,true) and not Toxic.exposed(false,false))

-- 3. The notice: once when a storm starts where she is, again only after it ended; the text in the menu's language.
local told,logs={},{}
local T=Toxic.new({log=function(l) logs[#logs+1]=l end,
    tell=function(build) told[#told+1]=build({weather={toxic='TOXIC'}}) end})
T.pass({hurts=false,region='xion'}); assert(#told==0,'Xion: no toxic storm, no notice')
T.pass({hurts=true,region='desert'}); T.pass({hurts=true,region='desert'})
assert(#told==1 and told[1]=='TOXIC' and #logs==1 and logs[1]=='toxic: a toxic storm in desert, notice shown')
T.pass({hurts=false,region='desert'}); T.pass({hurts=true,region='desert'})
assert(#told==2,'A new storm, a new notice')
T.off(); T.pass({hurts=false,region='desert'}); assert(#told==2)
assert(Notice.toxic({weather={toxic='X'}})=='X')
print('world.weather toxic_test ok')
