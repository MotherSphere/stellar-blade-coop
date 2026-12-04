-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/coop.lua, the relay of SP's lines, over a fake Link and in-memory files: SP's out file to mode line
-- sp (the first read sends none, each later line once in seq order, 2 a pass, a bad line dropped, nothing while no one
-- is linked, the .tmp while the file is missing, SP's seq kept while neither is there, SP's seq starting over, no out
-- file at the first pass); mode line sp to coop-sp-link-in.txt (the link line, a seq that goes on after the old
-- file's, the newest 64, link=down at the first pass, at the session's end and at coop off, a failed write tried
-- again); the start on mode word spstart (the host's once SB's entry returned 1, the guest's own run with role guest);
-- the host words. The lines here are made up.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local C=require('online.modes.sp.coop')

local disk={}
local fail_write=false
local files={
    read=function(p) if disk[p] then return disk[p] end return nil,p..': No such file or directory',2 end,
    write=function(p,text) if fail_write then return false end disk[p]=text return true end,
    remove=function(p) if disk[p] then disk[p]=nil return true end return nil,p..': No such file or directory',2 end,
    rename=function(a,b) if not disk[a] then return nil,'no file',2 end disk[b],disk[a]=disk[a],nil return true end,
}
local IN,OUT='SBO\\coop-sp-link-in.txt','SP\\sbo-link-out.txt'
local function lines(text)
    local t={}
    for l in tostring(text or ''):gmatch('[^\n]+') do t[#t+1]=l end
    return t
end
local function out(from,to)
    local t={}
    for n=from,to do t[#t+1]=n..'|g sp line '..n end
    disk[OUT]=table.concat(t,'\n')..'\n'
end

local L={_mode='none',_linked=false,_reqs={},_sent={},_inbox={},_refuse=false}
function L.mode() return L._mode end
function L.friend() return L._linked and 'Ada' or nil,L._linked end
function L.loopback() return false end
function L.members() return L._members or {} end
function L.changes() return {} end
function L.request(word) L._reqs[#L._reqs+1]=word return true end
function L.mode_line(word,text)
    if L._refuse then return false end
    L._sent[#L._sent+1]=word..' '..text
    return true
end
function L.take_mode(word)
    local t=L._inbox[word] or {}
    L._inbox[word]=nil
    return t
end
local function hear(word,text)
    L._inbox[word]=L._inbox[word] or {}
    table.insert(L._inbox[word],{from='7',text=text})
end

local trip={phase='idle'}
local starts={}
local run={
    start=function(tier,role,_,party)
        starts[#starts+1]=tier..' '..role..(party and ' '..party or '')
        if role=='solo' and L._mode~='none' then return false,'solo only' end
        trip={phase='start',tier=tier,run='R'..tier}
        return true,'started'
    end,
    state=function() return trip end,
}
local logs={}
local off=false
local afters=0
local function has(text)
    local n=0
    for _,l in ipairs(logs) do if l:find(text,1,true) then n=n+1 end end
    return n>0 and n
end
-- The old session's in file: linked as host, seq up to 7. A crash left it.
disk[IN]='link=up role=host\n5|h sp old 5\n6|h sp old 6\n7|h sp old 7\n'
out(1,3) -- SP's lines from before this Lua load.
local said={} -- The on-screen lines (o.tell), built over made-up words.
local R=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,off=function() return off end,
    log=function(m) logs[#logs+1]=m end,after=function() afters=afters+1 end,
    tell=function(build) said[#said+1]=build({sp={start={pair_only='PAIR'}}}) end})

-- First pass: link=down, the old lines kept, nothing of SP's old lines sent.
R.tick()
local f=lines(disk[IN])
assert(f[1]=='link=down role=none n=1' and f[#f]=='7|h sp old 7' and #f==4,disk[IN])
assert(#L._sent==0 and afters==1)
-- Lines SP writes while no one is linked are not sent, not even later.
out(1,4); R.tick()
assert(#L._sent==0)
-- The session: link=up role=guest. A partner's sp line goes on at seq 8.
L._mode,L._linked='guest',true
hear('sp','h sp hello')
R.tick()
f=lines(disk[IN])
assert(f[1]=='link=up role=guest n=2' and f[#f]=='8|h sp hello',disk[IN])
-- SP's new lines go once, in seq order. A line not h/g, with a byte the link refuses, or too long, is dropped and
-- logged.
disk[OUT]='4|g sp line 4\n9|g sp line 9\n5|g sp line 5\n6|x not ours\n7|g sp \1bad\n8|g '..('a'):rep(C.MAX)..'\n'
R.tick()
assert(#L._sent==2 and L._sent[1]=='sp g sp line 5' and L._sent[2]=='sp g sp line 9',table.concat(L._sent,','))
assert(has('SP line 6 not sent') and has('SP line 7 not sent') and has('SP line 8 not sent'),table.concat(logs,'\n'))
R.tick()
assert(#L._sent==2)
-- 2 a pass at most; the rest at the next passes.
out(1,14)
R.tick(); assert(#L._sent==4 and L._sent[4]=='sp g sp line 11',tostring(L._sent[4]))
R.tick(); assert(#L._sent==6 and L._sent[6]=='sp g sp line 13',tostring(L._sent[6]))
R.tick(); R.tick(); assert(#L._sent==7 and L._sent[7]=='sp g sp line 14',tostring(L._sent[7]))
-- A refused send is tried again at the next pass.
out(1,15); L._refuse=true; R.tick()
assert(#L._sent==7)
L._refuse=false; R.tick()
assert(#L._sent==8 and L._sent[8]=='sp g sp line 15')
-- While SP renames, its .tmp is read.
disk[OUT..'.tmp'],disk[OUT]='16|g sp line 16\n',nil
R.tick()
assert(L._sent[9]=='sp g sp line 16',tostring(L._sent[9]))
disk[OUT..'.tmp']=nil
-- A read between SP's remove and rename finds neither file: SP's seq is kept. Only the next new line goes.
R.tick()
out(1,17); R.tick()
assert(#L._sent==10 and L._sent[10]=='sp g sp line 17',table.concat(L._sent,','))
-- SP's seq starts over: every line of its file counts.
disk[OUT]='1|g sp again\n'
R.tick()
assert(L._sent[11]=='sp g sp again',tostring(L._sent[11]))
-- The in file keeps the newest 64, seq rising.
for n=1,70 do hear('sp','h sp n '..n) end
R.tick()
f=lines(disk[IN])
assert(#f==65 and f[2]=='15|h sp n 7' and f[65]=='78|h sp n 70',f[2]..' '..f[65])
-- A failed write is tried again at the next pass, logged once.
fail_write=true; hear('sp','h sp kept'); R.tick(); R.tick()
assert(not disk[IN]:find('kept') and has('not written')==1)
fail_write=false; R.tick()
assert(disk[IN]:find('79|h sp kept',1,true),disk[IN])
-- The session ends: link=down. A partner's line with no one linked is dropped.
L._mode,L._linked='none',false
hear('sp','h sp late')
R.tick()
f=lines(disk[IN])
assert(f[1]=='link=down role=none n=1' and not disk[IN]:find('late'),disk[IN])

-- The start: solo with no session, the host's with a guest linked, refused for a guest.
local ok,why=R.start(2)
assert(ok and starts[1]=='2 solo')
trip={phase='idle'}
L._mode,L._linked='host',true
R.tick()
ok,why=R.start(3)
assert(ok and starts[2]=='3 host',why)
local sent=#L._sent
R.tick()
assert(#L._sent==sent,'not sent before SB entered the run')
trip.phase='run'
R.tick()
assert(L._sent[#L._sent]=='spstart 3 R3',L._sent[#L._sent])
R.tick()
assert(#L._sent==sent+1,'sent once')
-- A host start that ends before the run sends nothing.
trip={phase='idle'}
ok=R.start(4)
assert(ok)
trip={phase='idle'}
R.tick(); trip={phase='run',tier=4,run='R4'}; R.tick()
assert(#L._sent==sent+1)
trip={phase='idle'}
L._mode='guest'
local n=#starts
ok,why=R.start(5)
assert(not ok and why:find('host starts') and #starts==n,why)
-- The guest hears the host's start: its own run, role guest. A bad line or one heard as host starts nothing.
hear('spstart','6 R6')
R.tick()
assert(starts[#starts]=='6 guest R6' and has('the host started tier 6 (run R6)'),table.concat(logs,'\n'))
n=#starts
hear('spstart','7 R7'); hear('spstart','x'); R.tick()
assert(#starts==n and has('not read'))
L._mode='host'
hear('spstart','2 R2'); R.tick()
assert(#starts==n and has('not a guest'))

-- start_from_normal_session: a host session opened by the normal session path (coop host's line), one guest linked:
-- the start sends spstart once SB's entry returned 1. In a match lobby (link.match()) the start is refused.
trip={phase='idle'}
L._mode,L._linked,L._members='none',false,nil
R.tick()
assert(L.request('host public 4'))
L._mode,L._linked,L._members='host',true,{{id='11',linked=true}}
R.tick()
n=#starts
ok,why=R.start(2)
assert(ok and starts[#starts]=='2 host',why)
trip.phase='run'
R.tick()
assert(L._sent[#L._sent]=='spstart 2 R2',L._sent[#L._sent])
trip={phase='idle'}
R.tick()
L.match=function() return {state='open',mode='race'} end
n=#starts
ok,why=R.start(2)
assert(not ok and why:find('match lobby') and #starts==n,why)
L.match=nil
L._members=nil

-- start_pair_only: stage 1 is pair-only. With 2 guests linked the host's start is refused with an on-screen line.
L._mode,L._linked,L._members='host',true,{{id='11',linked=true},{id='22',linked=true}}
trip={phase='idle'}
R.tick()
n=#starts
ok,why=R.start(3)
assert(not ok and why=='Survival Protocol takes 2 players for now' and #starts==n,why)
assert(said[#said]=='PAIR',tostring(said[#said]))
-- A lost member does not count.
L._members={{id='11',linked=true},{id='22',linked=true,lost=true}}
assert(R.start(3))
trip={phase='idle'}
R.tick()

-- announce_to_late_guest: a guest linked while the run is in its phase run gets spstart once for that run when no other
-- guest is in it. One who joins while another guest is in the run gets none (pair-only): it is logged once.
L._mode,L._linked,L._members='host',true,{{id='11',linked=true}}
trip={phase='idle'}
R.tick()
assert(R.start(3))
trip.phase='run'
R.tick()
assert(L._sent[#L._sent]=='spstart 3 R3')
sent=#L._sent
L._members={{id='11',linked=true},{id='22',linked=true}}
R.tick(); R.tick()
assert(#L._sent==sent,'22 joined while 11 is in the run: no start')
assert(has('guest 22 joined while another guest is in the run')==1,table.concat(logs,' / '))
-- 11 leaves: 22 is the pair's guest now and gets the start.
L._members={{id='11',linked=false},{id='22',linked=true}}
R.tick()
assert(#L._sent==sent+1 and L._sent[#L._sent]=='spstart 3 R3','late guest 22 got the start')
-- announce_once_per_guest_per_run: neither guest is told again; a guest who relinks is not told twice; a new run tells all.
R.tick(); R.tick()
assert(#L._sent==sent+1)
L._members={{id='11',linked=true},{id='22',linked=false}}
R.tick()
L._members={{id='11',linked=true},{id='22',linked=true}}
R.tick()
assert(#L._sent==sent+1,'relink of 22 in the same run is not told again')
-- announce_two_new_guests: a run that reaches phase run with 2 guests linked and none told sends nothing: the start
-- line goes to every member, so both would start (pair-only). Logged once. When one leaves, the other gets the start.
trip={phase='run',tier=5,run='R5'}
R.tick(); R.tick()
assert(#L._sent==sent+1,'two new guests: no start line')
assert(has('2 guests linked at the start of run R5: no start')==1,table.concat(logs,' / '))
L._members={{id='11',linked=true},{id='22',linked=false}}
R.tick()
assert(L._sent[#L._sent]=='spstart 5 R5' and #L._sent==sent+2,'the pair gets the start')
R.tick()
assert(#L._sent==sent+2)
trip={phase='idle'}
R.tick()

-- coop off: link=down role=none, nothing relayed, the run's tick not called.
L._mode,L._linked='guest',true
R.tick()
assert(lines(disk[IN])[1]=='link=up role=guest n=2')
off=true
local a=afters
sent=#L._sent
out(1,40)
hear('sp','h sp after off')
R.tick()
assert(lines(disk[IN])[1]=='link=down role=none n=1' and afters==a and #L._sent==sent and not disk[IN]:find('after off'))

-- No in file, SP's lines from before a Lua load in a session that is linked at the first pass: none sent, seq from 1.
disk={}
L._inbox={} -- A new game run: the link holds no line.
off=false
out(1,3)
local S=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,log=function() end})
L._mode,L._linked='host',true
sent=#L._sent
S.tick()
assert(#L._sent==sent and disk[IN]=='link=up role=host n=2\n',disk[IN])
hear('sp','g sp one'); S.tick()
assert(disk[IN]=='link=up role=host n=2\n1|g sp one\n',disk[IN])
assert(S.status_line():find('sp: host linked with Ada') and S.status_line():find('1 in'),S.status_line())
-- No out file at the first pass: SP has not written one in this game run. Its first lines are new and go.
disk[OUT]=nil
local T=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,log=function() end})
sent=#L._sent
T.tick()
assert(#L._sent==sent)
out(1,1); T.tick()
assert(#L._sent==sent+1 and L._sent[#L._sent]=='sp g sp line 1',tostring(L._sent[#L._sent]))
-- Linked with no role (no host or guest): down for SP.
L._mode='none'; S.tick()
assert(lines(disk[IN])[1]=='link=down role=none n=1',disk[IN])

-- The host words: the normal SBO host line, host alone is friends; max_players ends it (4 when missing).
L._mode,L._linked='none',false
assert(S.request('host public') and L._reqs[#L._reqs]=='host public 4')
assert(S.request('host') and L._reqs[#L._reqs]=='host friends 4')
local S3=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,settings={max_players=3},log=function() end})
assert(S3.request('host closed') and L._reqs[#L._reqs]=='host closed 3')
assert(S.request('find') and L._reqs[#L._reqs]=='list public')
L._mode=nil
ok,why=S.request('find'); assert(not ok and why:find('Steam'))
local dead=C.new({link=nil})
dead.poll(); assert(not dead.status.online)
ok,why=dead.request('find'); assert(not ok and why:find('Steam link'))
dead.tick()

-- Without SP installed nothing is opened or written: no in file, no read of SP's out file, linked or not, after coop
-- off too. The pass still goes on to after(). Once SP is there, the first pass writes the link line and sends none of
-- SP's old lines.
disk={}
out(1,3)
local opened=0
local spy={read=function(p) opened=opened+1 return files.read(p) end,write=files.write,remove=files.remove,
    rename=files.rename}
local sp_here=false
L._mode,L._linked='host',true
local before_after=afters
local D=C.new({link=L,files=spy,folder='SBO',sp_folder='SP',run=run,log=function() end,
    installed=function() return sp_here end,after=function() afters=afters+1 end})
hear('sp','g sp dormant')
D.tick(); D.tick()
assert(opened==0 and disk[IN]==nil and afters==before_after+2,opened)
off=true; D.tick(); off=false
assert(opened==0 and disk[IN]==nil)
sent=#L._sent
sp_here=true
D.tick()
assert(disk[IN]=='link=up role=host n=2\n' and #L._sent==sent,tostring(disk[IN]))
out(1,4); D.tick()
assert(#L._sent==sent+1 and L._sent[#L._sent]=='sp g sp line 4',tostring(L._sent[#L._sent]))
L._mode,L._linked='none',false

-- after_off: the passes after coop off call it (not after()), also with SP not installed; normal passes do not.
local offs=0
local OFF=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,log=function() end,off=function() return off end,
    installed=function() return false end,after=function() afters=afters+1 end,after_off=function() offs=offs+1 end})
local a_before=afters
OFF.tick(); assert(offs==0 and afters==a_before+1)
off=true; OFF.tick(); off=false
assert(offs==1 and afters==a_before+1,offs)

-- n: the head line carries the player count; a fake count counts only while no one is linked (coop sp players).
L._mode,L._linked='none',false
local P=C.new({link=L,files=files,folder='SBO',sp_folder='SP',run=run,log=function() end})
disk={}
P.tick()
-- head_line_has_n
assert(lines(disk[IN])[1]=='link=down role=none n=1',disk[IN])
assert(P.n()==1)
-- fake_count_only_unlinked
assert(P.set_fake(3)==3 and P.n()==3)
P.tick(); assert(lines(disk[IN])[1]=='link=down role=none n=3',disk[IN])
assert(P.status_line():find('n=3 (fake)',1,true),P.status_line())
L._mode,L._linked='host',true
P.tick(); assert(P.n()==2 and lines(disk[IN])[1]=='link=up role=host n=2',disk[IN])
-- head_fail_alldown: all_down(true) adds fail=alldown to the head (online.group's all-down on the host), false
-- drops it.
P.all_down(true); P.tick(); assert(lines(disk[IN])[1]=='link=up role=host n=2 fail=alldown',disk[IN])
P.all_down(false); P.tick(); assert(lines(disk[IN])[1]=='link=up role=host n=2',disk[IN])
assert(P.status_line():find('n=2',1,true) and not P.status_line():find('fake'),P.status_line())
L._mode,L._linked='none',false
P.poll(); assert(P.n()==3) -- the fake count is kept for the next unlinked time
P.set_fake(nil); assert(P.n()==1 and not P.status_line():find('fake'))
-- n_in_run_counts_run_members: in a run (run.party() not 0) n is 1 + the linked members whose vitals carry our party
-- id. A member who left the run (party 0) but stays in the session no longer counts. Out of a run the pair is 2.
local party,vits=0,{}
run.party=function() return party end
L.vitals=function(id) return vits[id] end
L.mate=function() return vits.host end
L._mode,L._linked,L._members='host',true,{{id='11',slot=1,linked=true},{id='22',slot=2,linked=false}}
P.poll(); assert(P.n()==2)
party,vits['11'],vits['22']=77,{party=77},{party=77}
assert(P.n()==2,P.n()) -- 22 is not linked.
vits['11'].party=0
assert(P.n()==1,P.n())
P.tick(); assert(lines(disk[IN])[1]=='link=up role=host n=1',disk[IN])
L._mode,L._members='guest',{{id='9',slot=0,linked=true}} -- On a guest the host is slot 0: link.mate()'s vitals.
vits.host={party=77}
assert(P.n()==2,P.n())
party=0; assert(P.n()==2)
-- head_rev: each revived() (online.group: a teammate revived us) in the run adds 1 to rev=<k> on the head. None while
-- k is 0. A new run (run.party() changes) starts it at 0 again, also when the revive comes before the next pass.
party=77
P.tick(); assert(lines(disk[IN])[1]=='link=up role=guest n=2',disk[IN])
P.revived(); P.tick(); assert(lines(disk[IN])[1]=='link=up role=guest n=2 rev=1',disk[IN])
P.revived(); P.all_down(true); P.tick()
assert(lines(disk[IN])[1]=='link=up role=guest n=2 rev=2 fail=alldown',disk[IN])
P.all_down(false)
party=88; vits.host.party=88; P.tick(); assert(lines(disk[IN])[1]=='link=up role=guest n=2',disk[IN])
party=99; vits.host.party=99; P.revived(); P.tick(); assert(lines(disk[IN])[1]=='link=up role=guest n=2 rev=1',disk[IN])
party=0; P.tick(); assert(lines(disk[IN])[1]=='link=up role=guest n=2',disk[IN])
run.party,L.vitals,L.mate,L._members=nil,nil,nil,nil
L._mode,L._linked='none',false
P.poll()
-- wave_file_parse
local w=C.parse_wave('run=R9 wave=4 seq=7 state=run down=1\n')
assert(w.run=='R9' and w.wave==4 and w.seq==7 and w.state=='run' and w.down==true)
w=C.parse_wave('run=R9 wave=10 seq=8 state=hold')
assert(w.wave==10 and w.state=='hold' and w.down==false)
assert(C.parse_wave('')==nil and C.parse_wave(nil)==nil and C.parse_wave('wave=3 seq=1 state=run')==nil)
assert(C.parse_wave('run=R wave=x seq=1 state=run')==nil and C.parse_wave('run=R wave=1 seq=1 state=bad')==nil)
disk['SP\\sbo-wave.txt']='run=R1 wave=2 seq=3 state=end\n'
w=P.wave(); assert(w and w.run=='R1' and w.wave==2 and w.state=='end',tostring(w))
disk['SP\\sbo-wave.txt']=nil
assert(P.wave()==nil)
disk['SP\\sbo-wave.txt.tmp']='run=R2 wave=1 seq=1 state=run\n' -- the .tmp while the file is missing
assert(P.wave().run=='R2')
print('sp_coop_test ok')
