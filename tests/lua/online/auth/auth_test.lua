-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/auth/auth.lua and its wiring: the native auth= line read (a bad line gives nil, the local test build's word
-- is skipped), the tracker's notices for each change of state and each rise of a count, nothing old after a Lua
-- reload, a ban without a reason in T.en's words.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Auth=require('online.auth.auth')
local r=Auth.read('mod=x\nauth=ok 0 0 0\nlast=y\n')
assert(r.state=='ok' and r.asks==0 and r.hosts==0 and r.players==0 and r.reason==nil)
assert(Auth.read('auth=banned 1 0 0 cheating in races\n').reason=='cheating in races')
-- The local test build's word before the state
r=Auth.read('auth=local ok 2 1 0\n')
assert(r.state=='ok' and r.asks==2 and r.hosts==1 and r.players==0 and r.reason==nil)
assert(Auth.read('auth=local banned 1 0 0 cheating\n').reason=='cheating')
for _,bad in ipairs({'auth=nope 0 0 0\n','auth=ok 0 0\n','auth=ok a 0 0\n','mod=x\n','','auth=local\n',
        'auth=local local ok 0 0 0\n'}) do
    assert(Auth.read(bad)==nil,bad)
end
assert(Auth.read(nil)==nil)
local function info(s,a,h,p,why) return {state=s,asks=a or 0,hosts=h or 0,players=p or 0,reason=why} end
local function keys(list)
    local o={}
    for _,n in ipairs(list) do o[#o+1]=n.key..(n.arg and ':'..n.arg or '') end
    return table.concat(o,',')
end
local step=Auth.tracker()
assert(keys(step(info('off')))=='')                      -- primes
assert(keys(step(info('signing')))=='signing')
assert(keys(step(info('ok')))=='ok' and keys(step(info('ok')))=='')
assert(keys(step(info('banned',0,0,0,'x')))=='banned:x')
assert(keys(step(info('banned',1,0,0,'x')))=='banned:x') -- a refused ask says it again
assert(keys(step(info('signing',1)))=='' and keys(step(info('unreachable',1)))=='unreachable')
assert(keys(step(info('signing',1)))=='' and keys(step(info('unreachable',1)))=='')
assert(keys(step(info('expired',1)))=='expired')
assert(keys(step(info('off',1)))=='' and keys(step(info('signing',1)))=='signing')
assert(keys(step(info('ok',1,1)))=='ok,host_bad' and keys(step(info('ok',1,1,2)))=='player_refused')
local reload=Auth.tracker(); assert(keys(reload(info('banned',3,0,0,'x')))=='')  -- a Lua reload shows nothing old
-- The wiring: a fake link and tell, the words of T.en
local T=require('ui.text')
local said={}
local status='auth=off 0 0 0\n'
local M={link={status=function() return status end},tell=function(build) said[#said+1]=build(T.en) end}
require('online.auth.wiring').new(M)
M.auth_notice(); status='auth=banned 0 0 0\n'; M.auth_notice()
assert(said[1]=='SBO has banned this account from public play: no reason given')
print('auth_test ok')
