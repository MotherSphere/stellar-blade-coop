-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The character creator at the first Online arrival. Each CHECK s it reads four entries: an online session (the
-- link's mode host or guest), the SBO lobby (in_lobby() with no black hold of its arrival), the realm (joined, or a
-- join closed by 428 name_required) and the SBO sign-in (auth= ok). An entry that turns on is an arrival. At an arrival
-- with no character stored the creator opens on its Identity tab, at the first check whose guards all pass. Once open,
-- that arrival is spent: Retour or a failed guard closes it with nothing saved, and the next arrival asks again.
-- Stored: coop-creator.txt holds an id. Signed in, the server's row is asked once per sign-in (GET) and the creator
-- waits for its answer (at most WAIT checks). A null row with a local pick is filled once from the file (PUT). A row
-- that differs from the file wins: the file takes the server's id, which is worn once at the next check whose guards
-- pass (o.put for a roster id, o.off for eve), unless a new pick changed the file before.
-- o: now(), guards (the creator's, each answering ok, why), creator() (the creator's screen or nil), mode() (the
-- link's), lobby() (online.lobby's sbo or nil), realm() (online.mmo's realm or nil), status() (the native status
-- text), signed(), store (coop-creator.txt), put(id), off(), log(line). An off module reads nil: its entry never fires.
local Arrival={}
Arrival.CHECK=1 -- s between two checks (the creator's own check).
Arrival.WAIT=10 -- checks the creator waits for the server's answer before it trusts the file alone.
local ENTRIES={'session','lobby','realm','named','signin'}
function Arrival.new(o)
    local self={}
    local next_at,was,due,why_seen=0,{},nil,nil
    local tab -- An arrival waits for the creator: the tab it opens on.
    local asked,seen,wait=false,nil,0 -- The GET of this sign-in: sent, the chr= note before it, checks left to wait.
    local function on()
        local mode,lobby,realm=o.mode(),o.lobby(),o.realm()
        local err=realm and (('\n'..(o.status() or '')):match('\nrealm=[^\r\n]* err=(%S+)'))
        return {session=mode=='host' or mode=='guest',
            lobby=lobby~=nil and lobby.in_lobby()==true and lobby.arrival_held()~=true,
            realm=realm~=nil and realm.state().joined==true,
            named=err=='name_required',
            signin=o.signed()==true}
    end
    local function calm()
        for _,g in ipairs(o.guards) do if not g() then return false end end
        local c=o.creator()
        return not (c and c.is_open())
    end
    -- The chr= line's answers to our calls, each once.
    local function server(realm)
        local s=realm.character_state()
        if not s or s.note==seen or s.busy then return end
        seen=s.note
        if s.word=='shown' and s.state=='none' then
            wait=0
            local pick=o.store.load()
            if pick then
                o.log('creator: the server holds no character: filled with '..pick)
                realm.character(pick)
            end
        elseif s.word=='shown' and s.state=='set' and s.id then
            wait=0
            if s.id~=o.store.load() then
                o.log('creator: the server holds '..s.id..': coop-creator.txt takes it')
                o.store.save(s.id)
                due=s.id
            end
        elseif s.word~='set' then wait=0 end -- unreachable, refused, character_unknown: the file decides.
    end
    function self.tick()
        local t=o.now()
        if t<next_at then return end
        next_at=t+Arrival.CHECK
        local now=on()
        for _,e in ipairs(ENTRIES) do
            if now[e] and not was[e] then
                o.log('creator: Online arrival ('..e..')')
                tab=1
            end
            was[e]=now[e]
        end
        local realm=o.realm()
        if not now.signin or not realm then asked,wait=false,0
        elseif not asked then
            local s=realm.character_state()
            seen=s and s.note
            asked=realm.character()==true
            wait=asked and Arrival.WAIT or 0
        end
        if asked and realm then server(realm) end
        if wait>0 then wait=wait-1; return end
        if due and calm() then
            local id=due
            due=nil
            if id==o.store.load() then -- A pick made since keeps its own.
                if id=='eve' then o.off() else o.put(id) end
            end
        end
        local c=tab and o.creator()
        if not c then return end
        if o.store.load() then tab=nil; return end
        local ok,why=c.open(tab)
        if ok then tab,why_seen=nil,nil
        elseif why~=why_seen then
            why_seen=why
            o.log('creator: waits: '..tostring(why))
        end
    end
    return self
end
return Arrival
