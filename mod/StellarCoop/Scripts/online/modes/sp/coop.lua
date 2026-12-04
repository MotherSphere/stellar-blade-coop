-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's online-session relay (online/modes/sp/). SP's own lines are SP's: they go through as they are,
-- never read here.
-- Out: SP writes sbo-link-out.txt in its folder (Mods\RoguelikeMode\), lines <seq>|<line>, the newest 64. Each line
-- with a seq above the last one taken goes on the Link mode line with word sp, 2 a pass at most. The first read of a
-- Lua load takes none: they are from before it (SP sends its newest line again every 2 s). A line that comes while no
-- one is linked is not sent.
-- In: the members' sp lines and the link state go to coop-sp-link-in.txt in Mods\StellarCoop\: first
-- link=<up|down> role=<host|guest|none> n=<players>[ rev=<k>][ fail=alldown] (rev: online.group's revives of us in
-- this run, none while 0; fail: online.group's all_down() on the host), then
-- <seq>|<line>, the newest 64. The seq only rises: a Lua load goes on after
-- the old file's highest. The first pass, the session's end and coop off write link=down, so SP never takes an old
-- file's link=up for a session.
-- n is 2 while the pair is linked (in a run: 1 + the linked members of the run), else 1. coop sp players <1-4> sets a fake count for tests: it counts only while no one
-- is linked. SP's sbo-wave.txt (run=<id> wave=<n> seq=<k> state=<hold|run|end> [down=<0|1>]) is read by wave().
-- Both files are rewritten whole through a .tmp, a remove and a rename. A reader takes the .tmp while the file is
-- missing.
-- SBO's own start goes on mode word spstart: the host's run sends "<tier> <run>" once SB's entry returned 1. The
-- guest's SBO then starts its own run with role guest (run/run.lua, which leaves the tier's lock to SP).
-- Mode lines do not pass in a match lobby: the run is played in a normal SBO session we host (coop host or coop sp host).
-- Without SP installed (o.installed() false) neither file is opened or written: the relay stays dormant.
-- Game calls are passed in (link, files, run), so tests run with plain Lua.
local C={}
C.MODE_WORD='sp'
C.START_WORD='spstart'
C.KEEP=64
C.PER_PASS=2 -- SP's lines sent a pass at most: the request queue holds 8, the link sends 16 mode lines a second.
C.MAX=400 -- Bytes of one line at most: the link's message holds 512 with its own words before the line.
C.IN='coop-sp-link-in.txt'
C.OUT='sbo-link-out.txt'
C.WAVE='sbo-wave.txt'

-- Console host words. Each maps to the who word the native host request takes.
local HOST_WHO={host='friends',['host friends']='friends',['host public']='public',
    ['host invitation']='invitation',['host closed']='closed'}

-- A link file's numbered lines: {top=the highest seq, lines={{seq,text}} in seq order}. Other lines are skipped.
function C.parse(text)
    local p={top=0,lines={}}
    for line in tostring(text or ''):gmatch('[^\r\n]+') do
        local n,rest=line:match('^(%d+)|(.*)$')
        n=n and math.tointeger(tonumber(n))
        if n then
            p.lines[#p.lines+1]={seq=n,text=rest}
            if n>p.top then p.top=n end
        end
    end
    table.sort(p.lines,function(a,b) return a.seq<b.seq end)
    return p
end
-- SP's sbo-wave.txt line: {run, wave, seq, state, down(boolean)}, or nil when a field is missing or not as SP writes it.
function C.parse_wave(text)
    local t={}
    for k,v in tostring(text or ''):gmatch('(%a+)=(%S+)') do t[k]=v end
    local wave,seq=math.tointeger(tonumber(t.wave)),math.tointeger(tonumber(t.seq))
    if not (t.run and wave and seq and (t.state=='hold' or t.state=='run' or t.state=='end')) then return nil end
    return {run=t.run,wave=wave,seq=seq,state=t.state,down=t.down=='1'}
end
-- A line the link carries for SP: h or g first, printable ASCII only, C.MAX bytes at most.
function C.lineOk(text)
    return #text<=C.MAX and text:match('^[hg] [\32-\126]*$')~=nil
end

-- Status from core/link.lua: mode(), friend(), loopback().
function C.fromLink(link)
    if not link then return {online=false,mode='none',linked=false} end
    local mode=link.mode()
    local name,linked=link.friend()
    return {online=true,steam=mode~=nil and 'ready' or 'off',mode=(mode=='host' or mode=='guest') and mode or 'none',
        linked=linked==true or (link.loopback and link.loopback()==true) or false,friend=name}
end

-- o: link (core/link.lua's, or a fake), files (core/link.lua's read, write, remove, rename), folder (the mod's) and
-- sp_folder (SP's), run (run/run.lua's: start, state), off() true after coop off, settings (main.lua's, optional),
-- log(m), tell(build) (optional: an on-screen line, main/base.lua's M.tell), after() (optional: called at the end of each pass), after_off() (optional: called in the passes after coop off), installed() (optional: true while SP is installed; the
-- relay's files wait for it).
function C.new(o)
    local link,files,log=o.link,o.files,o.log or function() end
    local inPath=files and o.folder and o.folder..'\\'..C.IN
    local outPath=files and o.sp_folder and o.sp_folder..'\\'..C.OUT
    local wavePath=files and o.sp_folder and o.sp_folder..'\\'..C.WAVE
    local self={status={online=false},sent=0,heard=0}
    local incoming,starts={},{} -- Lines taken from the link by poll(), handled by the next pass.
    local inSeq,inLines,inHead,inDirty,inFailed=nil,{},nil,true,false -- inSeq: nil until the first pass.
    local outLast=nil -- SP's last seq taken: nil until the first pass.
    local fake=nil -- coop sp players: a test player count, used while no one is linked.
    local alldown=false -- online.group's all-down on the host (all_down()): SP fails the run on fail=alldown.
    local rev,revParty=0,0 -- Teammates' revives of us in the run of party id revParty (revived()): the head's rev=<k>.
    local pending=nil -- The host's tier, sent to the guest once SB's entry returned 1.
    local told={} -- The run's start line: run=its id, then each guest SteamID it went to.
    local held={} -- The run's guests who joined while another guest was in it (stage 1 is pair-only): logged once.

    -- A file's text, or its .tmp's while the file is missing; nil when neither is there.
    local function read(p)
        local text=files.read(p)
        if text==nil then text=files.read(p..'.tmp') end
        return text
    end
    local function first()
        if inSeq then return end
        local p=C.parse(inPath and read(inPath))
        inSeq,inLines=p.top,p.lines
        while #inLines>C.KEEP do table.remove(inLines,1) end
    end
    local function head(text)
        if text~=inHead then inHead,inDirty=text,true end
    end
    local function flush()
        if not (inDirty and inPath) then return end
        local t={inHead}
        for _,l in ipairs(inLines) do t[#t+1]=l.seq..'|'..l.text end
        local ok=files.write(inPath..'.tmp',table.concat(t,'\n')..'\n')
        if ok then
            files.remove(inPath) -- rename never replaces on Windows.
            ok=files.rename(inPath..'.tmp',inPath)==true
        end
        if ok then inDirty,inFailed=false,false
        elseif not inFailed then inFailed=true; log(C.IN..' not written: tried again at the next pass') end
    end
    -- SP's new lines on mode line sp. up: someone is linked.
    -- While no one is linked the file is not read: the first read after the link comes up takes none of its lines.
    local function relay(up)
        if not outPath then return end
        if not up then outLast=nil return end
        local text=read(outPath)
        -- No file: SP has written none yet (its first lines are new) or it is between its remove and its rename.
        if text==nil then outLast=outLast or 0 return end
        local p=C.parse(text)
        if outLast==nil then outLast=p.top return end
        if p.top<outLast then outLast=0 end -- SP started its seq over.
        local n=0
        for _,l in ipairs(p.lines) do
            if l.seq>outLast then
                if n>=C.PER_PASS then return end
                if not C.lineOk(l.text) then
                    log('SP line '..l.seq..' not sent: not a line the link carries')
                elseif link.mode_line(C.MODE_WORD,l.text)==false then
                    return -- Tried again at the next pass.
                else
                    n,self.sent=n+1,self.sent+1
                end
                outLast=l.seq
            end
        end
    end
    -- The host's start lines, heard as guest: our own run with role guest.
    local function started(s)
        for _,text in ipairs(starts) do
            local tier,run=tostring(text):match('^([1-6]) (%S+)$')
            if s.mode~='guest' then log('SP start line "'..tostring(text)..'" ignored: EVE is not a guest')
            elseif not tier then log('SP start line "'..tostring(text)..'" not read')
            else
                local ok,why=o.run.start(math.tointeger(tonumber(tier)),'guest',nil,run) -- His run id: one party.
                log(string.format('the host started tier %s (run %s): %s%s',tier,run,ok and '' or 'refused: ',
                    tostring(why)))
            end
        end
        starts={}
    end
    -- The linked guests' SteamIDs now (link.members(): linked, not lost), or {} without the roster.
    local function guests()
        local t={}
        for _,m in ipairs(link.members and link.members() or {}) do
            if m.linked and not m.lost then t[#t+1]=m.id end
        end
        return t
    end
    -- The host's start goes to the guest once SB's entry returned 1, the run's phase run. Later in the same run a guest
    -- newly linked gets it once (told: the run's guests already sent it; the line goes to every member, so a guest
    -- already in the run ignores a second one only because none is sent). Stage 1 is pair-only: a guest who joins while
    -- another told guest is linked gets none. She stays in the open world. It is logged once.
    local function announce(s)
        if not (link and o.run) then return end
        local st=o.run.state()
        if st.phase=='idle' then pending=nil told={} held={} return end
        if st.phase~='run' then return end
        if told.run~=st.run then told,held={run=st.run},{} end
        local tier=pending or st.tier
        if not s.linked or s.mode~='host' then
            if pending then log('the run started with no one linked: it runs alone') pending=nil end
            return
        end
        local new,inrun={},false
        for _,id in ipairs(guests()) do
            if told[id] then inrun=true else new[#new+1]=id end
        end
        if inrun then
            for _,id in ipairs(new) do
                if not held[id] then
                    held[id]=true
                    log('guest '..id..' joined while another guest is in the run: no start (Survival Protocol takes 2 '
                        ..'players for now)')
                end
            end
            return
        end
        if #new==0 and not pending then return end
        if not tier then return end
        if #new>=2 then -- The start line goes to every member: both would start. Pair-only until one leaves.
            if not held.two then
                held.two=true
                log('2 guests linked at the start of run '..tostring(st.run)..': no start (Survival Protocol takes 2 '
                    ..'players for now)')
            end
            return
        end
        if link.mode_line(C.START_WORD,tier..' '..tostring(st.run))~=false then
            for _,id in ipairs(new) do told[id]=true end
            log(string.format('start sent to the guest: tier %d, run %s',tier,tostring(st.run)))
            pending=nil
        end
    end

    -- The link's state as of the pass's own changes() (main/pass.lua reads the status once a pass).
    function self.poll()
        local was=self.status
        self.status=C.fromLink(link)
        local s=self.status
        if link and link.take_mode then
            for _,m in ipairs(link.take_mode(C.MODE_WORD) or {}) do incoming[#incoming+1]=m.text end
            for _,m in ipairs(link.take_mode(C.START_WORD) or {}) do starts[#starts+1]=m.text end
        end
        if s.mode~=was.mode or s.linked~=was.linked then
            log(string.format('SP link: %s%s%s',s.mode,s.linked and ' linked' or '',
                s.friend and (' with '..s.friend) or ''))
        end
        return s
    end
    -- 'host' alone means friends. The host line is the normal SBO host's (online/session/commands.lua): it ends in the
    -- max_players setting (4 when missing). friends_ask=on adds ask on public and invitation, as coop host does. True and
    -- the line sent, or false and why.
    function self.request(word)
        self.poll()
        if not link then return false,'Survival Protocol needs the Steam link' end
        if self.status.steam~='ready' and word~='loopback on' and word~='loopback off' then
            return false,'Steam is not ready yet'
        end
        local who=HOST_WHO[word]
        if who then
            word='host '..who
            local ask=o.settings and o.settings.friends_ask and (who=='public' or who=='invitation')
            if ask then word=word..' ask' end
            word=word..' '..(o.settings and o.settings.max_players or 4)
        elseif word=='find' then word='list public'
        elseif word=='loopback on' then word='loopback'
        elseif word=='loopback off' then word='leave' end
        local ok,why=link.request(word)
        if ok==false then return false,why or 'link refused' end
        log('SP request '..word)
        return true,word
    end
    -- coop sp start <tier>: solo with no online session, the host's run in any SBO session we host that is not a match
    -- lobby (its mode lines do not pass). A guest's run starts from the host's.
    function self.start(tier)
        local mode=self.poll().mode
        if mode=='guest' then return false,'coop sp start: in an online session the host starts the run' end
        if link and link.match and link.match() then
            return false,'coop sp start: a match lobby does not carry Survival Protocol: host a normal session'
        end
        -- Stage 1 is pair-only: the host with 2 or more guests linked starts no run.
        if mode=='host' and #guests()>=2 then
            if o.tell then o.tell(function(w) return w.sp.start.pair_only end) end
            return false,'Survival Protocol takes 2 players for now'
        end
        local role=mode=='host' and 'host' or 'solo'
        local ok,why=o.run.start(tier,role)
        if ok and role=='host' then pending=tier end
        return ok,why
    end
    -- The players: in a run (run.party() not 0) with the pair linked, 1 + the linked members whose vitals carry our
    -- party id (a member who left the run counts no more). Else 2 for the linked pair, else the fake count if one is
    -- set, else 1. A member's vitals as online.group reads them: link.mate() for slot 0, else link.vitals(id).
    function self.n()
        local s=self.status
        if not (s.linked and s.mode~='none') then return fake or 1 end
        local id=o.run and o.run.party and o.run.party() or 0
        if id==0 then return 2 end
        local n=1
        for _,m in ipairs(link.members and link.members() or {}) do
            local v=m.linked and (m.slot==0 and link.mate and link.mate() or link.vitals and link.vitals(m.id))
            if v and v.party==id then n=n+1 end
        end
        return n
    end
    -- coop sp players: n 1 to 4 sets the fake count, nil clears it. Returns the count.
    function self.set_fake(n) fake=n return n end
    -- on true: every player of our run is down (online.group's read on the host); the head carries fail=alldown.
    function self.all_down(on) alldown=on==true end
    -- The revive count starts at 0 again when run.party() changes (a new run, or none).
    local function revs()
        local id=o.run and o.run.party and o.run.party() or 0
        if id~=revParty then rev,revParty=0,id end
        return rev
    end
    -- online.group: a teammate revived us in our SP run. SP clears its down when the head's rev=<k> rises.
    function self.revived() rev=revs()+1 end
    -- SP's wave line, or nil without the file (its .tmp counts while the file is missing) or with a bad one.
    function self.wave()
        return wavePath and C.parse_wave(read(wavePath)) or nil
    end
    function self.status_line()
        local s=self.status
        local linked=s.linked and s.mode~='none'
        return string.format('sp: %s%s%s, n=%d%s, relay %d out %d in',s.mode,s.linked and ' linked' or '',
            s.friend and (' with '..s.friend) or '',self.n(),(fake and not linked) and ' (fake)' or '',self.sent,self.heard)
    end
    -- The 250 ms pass (main/pass.lua), also after coop off.
    function self.tick()
        local sp=not o.installed or o.installed()==true
        if sp then first() end
        if o.off and o.off() then -- SP reads the session's end. Nothing is relayed any more.
            if o.after_off then o.after_off() end
            if not sp then return end
            head('link=down role=none n=1')
            return flush()
        end
        local s=self.poll()
        local up=s.linked and s.mode~='none'
        if sp then
            local k=revs()
            head(string.format('link=%s role=%s n=%d%s%s',up and 'up' or 'down',s.mode,self.n(),
                k>0 and ' rev='..k or '',alldown and ' fail=alldown' or ''))
            for _,text in ipairs(incoming) do
                if up and type(text)=='string' and not text:find('[\r\n]') then
                    inSeq,self.heard=inSeq+1,self.heard+1
                    inLines[#inLines+1]={seq=inSeq,text=text}
                    if #inLines>C.KEEP then table.remove(inLines,1) end
                    inDirty=true
                end
            end
            relay(up)
            flush()
        else
            outLast=nil -- Once SP is there, its first read takes none of its old lines.
        end
        incoming={}
        started(s)
        if o.after then o.after() end
        announce(s)
    end
    return self
end

return C
