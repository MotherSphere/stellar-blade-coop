-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The first Online arrival (characters/arrival.lua) over fakes: each entry opens the creator once at a calm check,
-- never under the lobby's black hold, in a match or with a failed guard; Retour asks again at the next arrival; a
-- stored pick opens nothing; the server's row asked once per sign-in and waited for; a null row filled once from the
-- file; a differing row written to the file and worn once; 428 name_required opens on Identity; an off module's entry
-- never fires. A pick not on the server yet (the unsent mark) is sent again over a differing row, at once or at the next
-- sign-in; the server's set answer or a row that holds it clears the mark. A renewal of the sign-in is no arrival. A
-- creator already open spends the arrival. A refused open goes to o.waits once per reason.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Arrival=require('characters.arrival')

local t,calls,file,unsent,waited,mode,status,guard_ok,lobby,realm,creator,opened
local function rec(s) calls[#calls+1]=s end
local function joined() local s=table.concat(calls,', '); calls={}; return s end
local function fresh()
    t,calls,file,unsent,waited,mode,status,guard_ok,opened=0,{},nil,nil,{},'none','',true,0
    lobby={inside=false,held=false}
    lobby.in_lobby=function() return lobby.inside end
    lobby.arrival_held=function() return lobby.held end
    -- chr: the chr= line (state, id, note, word, busy); answer(): the server's answer to the next call.
    realm={joined=false,chr=nil}
    realm.state=function() return {joined=realm.joined} end
    realm.character_state=function() return realm.chr end
    realm.character=function(id) rec('server '..(id or 'get')); return true end
    creator={open=false}
    creator.is_open=function() return creator.open end
    creator.open_at=function(tab)
        if creator.open then return false,'open' end
        if not guard_ok then return false,'a match is on' end
        creator.open,opened=true,opened+1
        rec('open '..tab)
        return true
    end
end
local function new(extra)
    local o={now=function() return t end,
        guards={function() return guard_ok,'a match is on' end},
        creator=function() return {is_open=creator.is_open,open=creator.open_at} end,
        mode=function() return mode end,lobby=function() return lobby end,realm=function() return realm end,
        status=function() return status end,signed=function() return status:find('auth=ok',1,true)~=nil end,
        store={load=function() return file end,save=function(id) rec('file '..id); file=id; return true end},
        unsent={load=function() return unsent end,save=function(id) unsent=id end,clear=function() unsent=nil end},
        put=function(id) rec('put '..id) end,off=function() rec('off') end,
        known=function() return true end,
        waits=function(why) waited[#waited+1]=why end,log=function() end}
    for k,v in pairs(extra or {}) do o[k]=v end
    return Arrival.new(o)
end
local a
local function check(n) for _=1,n or 1 do t=t+Arrival.CHECK; a.tick() end end
local function answer(state,id,word)
    local note=(realm.chr and realm.chr.note or 0)+1
    realm.chr={state=state,id=id,note=note,word=word or 'shown',busy=false}
end

-- Nothing Online: nothing opens.
fresh(); a=new()
check(3)
assert(opened==0 and joined()=='',joined())

-- Each entry opens once at a calm check; Retour (closed with nothing saved) asks again at the next arrival only.
for _,entry in ipairs({'session','lobby','realm','signin'}) do
    fresh(); a=new()
    realm.character=function() return false end -- No server answer to wait for here.
    local function set(v)
        if entry=='session' then mode=v and 'guest' or 'none'
        elseif entry=='lobby' then lobby.inside=v
        elseif entry=='realm' then realm.joined=v
        else status=v and 'auth=ok 76561198000000001' or '' end
    end
    set(true)
    check()
    assert(opened==1 and joined()=='open 1',entry)
    creator.open=false -- Retour on Identity.
    check(3)
    assert(opened==1,entry..': once per arrival')
    set(false); check()
    set(true); check()
    assert(opened==2,entry..': the next arrival asks again')
end

-- Under the lobby's black hold: no arrival. It counts once the hold lifts.
fresh(); a=new()
lobby.inside,lobby.held=true,true
check(3)
assert(opened==0)
lobby.held=false
check()
assert(opened==1)

-- A failed guard (a match, a fight): the arrival waits for the first calm check.
fresh(); a=new()
guard_ok=false
mode='host'
check(5)
assert(opened==0)
assert(table.concat(waited,',')=='a match is on','o.waits once per reason')
guard_ok=true
check()
assert(opened==1 and joined()=='open 1')

-- The creator already open (from the Online page) spends the arrival: nothing opens once it closes.
fresh(); a=new()
creator.open=true
mode='host'
check()
creator.open=false
check(3)
assert(opened==0)

-- A stored pick: nothing opens.
fresh(); a=new()
file='kaya'
mode='host'
check(3)
assert(opened==0)

-- 428 name_required: the creator opens on Identity.
fresh(); a=new()
status='realm=closed joined=0 map=0 ch=0 n=0 rtt=0 mid=0 far=0 err=name_required note=3:name_required'
check()
assert(opened==1 and joined()=='open 1')

-- online.mmo off: neither the realm nor its 428 ever fires.
fresh(); a=new({realm=function() end})
realm.joined=true
status='realm=closed joined=0 err=name_required'
check(3)
assert(opened==0)
-- online.lobby off: its entry never fires.
fresh(); a=new({lobby=function() end})
lobby.inside=true
check(3)
assert(opened==0)

-- Signed in: the server's row asked once; the creator waits for the answer.
fresh(); a=new()
realm.chr={state='-',note=0,word='-',busy=false}
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get' and opened==0)
check(2)
assert(opened==0,'Waits for the server')
-- The server holds none and the file none: the creator opens.
answer('none')
check()
assert(opened==1 and joined()=='open 1')
check(3)
assert(joined()=='','One GET per sign-in')

-- The server answers nothing (unreachable) or nothing within WAIT checks: the file decides.
fresh(); a=new()
realm.chr={state='-',note=0,word='-',busy=false}
status='auth=ok 76561198000000001'
check(Arrival.WAIT)
assert(opened==0)
check()
assert(opened==1)
fresh(); a=new()
status='auth=ok 76561198000000001'
check()
answer('-',nil,'unreachable')
check()
assert(opened==1)

-- A null row with a local pick: one PUT with it, stored, nothing opens.
fresh(); a=new()
file='raven'
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get')
answer('none')
check()
assert(joined()=='server raven',joined())
answer('set','raven','set')
check(3)
assert(joined()=='' and opened==0)

-- The server holds kaya, the file nothing: the file takes kaya and kaya is put on once; nothing opens.
fresh(); a=new()
status='auth=ok 76561198000000001'
check()
joined()
answer('set','kaya')
check()
assert(joined()=='file kaya, put kaya',tostring(table.concat(calls,', ')))
check(3)
assert(joined()=='' and opened==0)

-- The server holds an id this mod's roster does not know (a newer mod picked it): the file keeps kaya, nothing worn.
fresh(); a=new({known=function(id) return id~='olivia' end})
file='kaya'
status='auth=ok 76561198000000001'
check()
joined()
answer('set','olivia')
check(3)
assert(joined()=='' and file=='kaya' and opened==0,tostring(table.concat(calls,', ')))

-- The server holds eve, the file kaya: the file takes eve and the character comes off once.
fresh(); a=new()
file='kaya'
status='auth=ok 76561198000000001'
check()
joined()
answer('set','eve')
check()
assert(joined()=='file eve, off')
check(3)
assert(joined()=='')

-- The wear waits for a calm check; a pick made since keeps its own.
fresh(); a=new()
status='auth=ok 76561198000000001'
check()
joined()
guard_ok=false
answer('set','kaya')
check(2)
assert(joined()=='file kaya')
guard_ok=true
creator.open=true
check()
assert(joined()=='','Not while the creator is open')
creator.open=false
file='raven'
check()
assert(joined()=='','The new pick stays')

-- A new sign-in asks the server again.
fresh(); a=new()
file='kaya'
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get')
status=''
check()
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get')

-- A pick not on the server yet (unsent kaya) over the server's tachy: sent again, the file keeps kaya. The set answer
-- clears the mark.
fresh(); a=new()
file,unsent='kaya','kaya'
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get')
answer('set','tachy')
check()
assert(joined()=='server kaya' and file=='kaya',table.concat(calls,', '))
answer('set','kaya','set')
check()
assert(unsent==nil and joined()=='','The set answer clears the mark')
-- Confirmed, its PUT unreachable, then a new sign-in where the server holds tachy: the file keeps kaya, a PUT goes.
fresh(); a=new()
file,unsent='kaya','kaya'
status='auth=ok 76561198000000001'
check()
joined()
answer('-',nil,'unreachable')
check()
status=''
check()
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get')
answer('set','tachy')
check()
assert(joined()=='server kaya' and file=='kaya' and unsent=='kaya',table.concat(calls,', '))
-- The row already holds the unsent pick: the mark is cleared, nothing sent.
fresh(); a=new()
file,unsent='kaya','kaya'
status='auth=ok 76561198000000001'
check()
joined()
answer('set','kaya')
check()
assert(unsent==nil and joined()=='')

-- A renewal of the sign-in (auth= expired, then ok again): no arrival, no new GET.
fresh(); a=new()
realm.character=function(id) rec('server '..(id or 'get')); return true end
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get' and opened==0)
answer('none')
check()
assert(opened==1 and joined()=='open 1')
creator.open=false -- Retour on Identity.
status='auth=expired 0 0 0'
check()
status='auth=ok 76561198000000001'
check(3)
assert(opened==1 and joined()=='','A renewal is no arrival')
status='auth=local signing 0 0 0'
check()
status='auth=local ok 76561198000000001'
check()
assert(opened==1 and joined()=='','The test build\'s line: likewise')
status='auth=off 0 0 0'
check()
status='auth=ok 76561198000000001'
check()
assert(joined()=='server get','A sign-out, then a sign-in: asked again')
print('arrival_test ok')
