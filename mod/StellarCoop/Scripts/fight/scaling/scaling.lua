-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/scaling/scaling.lua: Enemy scaling's flow, ticked every 250 ms. It decides the player count n and sends the
-- native part (native/src/fight/scaling/scaling.h) `scaling set <n> <hp> <balance> <attack> <boss>`, each scale
-- Scaling.scale(setting, n), or `scaling off` at one player. In an SP run n moves only at a wave start (SP's wave seq
-- rises), so the enemies of a wave keep the raise they got (design 5). In the open world it moves at each change. The
-- native part raises each new Monster and BossMonster once with the last line it took.
-- The four settings and n are the host's for both games: the host sends them on mode word scale ("<hp> <balance>
-- <attack> <boss> <n>") while the pair is linked, at once, at a change and every 5 s. A guest scales with the newest
-- good line, with the defaults (core/link.lua's) until one comes. She uses the host's n while linked. A 4-number line
-- (an older host) keeps her own n.
local Scaling={DAMAGE=1.10,WORD='scale',EVERY=5} -- DAMAGE: enemy_damage_scale until fight.enemies' settings have it.
local KEYS={'enemy_hp_scale','enemy_balance_scale','enemy_damage_scale','boss_hp_scale'}
local TOP={4,4,2,4} -- Each setting's highest value (core/link.lua's checks); the lowest is 1.

-- Each scale: 1 + (setting - 1) x (n - 1). The settings are the 2-player values; 1 player is 1.
function Scaling.scale(setting,n) return 1+(setting-1)*(n-1) end

-- A scale in plain digits (no exponent), trailing zeros cut, as link/protocol.h's millionths() reads it.
local function num(x)
    return (string.format('%.6f',x):gsub('0+$',''):gsub('%.$',''))
end

-- o: settings (main.lua's: enemy_hp_scale, enemy_balance_scale, enemy_damage_scale, boss_hp_scale); party() online.modes.sp's
-- sp_party view (n(), in_run(), wave() as {seq, ...} or nil), nil while that module is off; pair() true while the
-- online session's pair is linked; ask(line) true, or false and why; off() true after coop off; status() the native
-- part's status text; log(m). Optional: mode() the link's mode ('host', 'guest', ...), send(text) mode word scale's
-- line out (true when asked), take() its lines in ({from, text} each), clock() in seconds.
function Scaling.new(o)
    local self={}
    local host -- On a guest: the host's four settings from mode word scale, nil until a good line came.
    local host_n -- On a guest: the host's n from that line's fifth number, nil without one.
    local told,told_at -- On the host: the last values line sent and when.
    local defaults -- core/link.lua's settings defaults, read once.
    local sent -- The last line the native part took.
    local run_n,run_seq -- In an SP run: the n of the current wave and SP's wave seq it started at.
    local said -- The last refused ask's why, logged once.

    -- The open world's n: online.modes.sp's (2 linked, its fake count, else 1), else 2 while the pair is linked.
    local function world_n(p)
        local n=p and math.tointeger(p.n())
        if n then return n end
        return o.pair() and 2 or 1
    end
    -- The players the enemies are raised for now: on a linked guest the host's n when his line has one.
    function self.n()
        if host_n and o.mode and o.mode()=='guest' and o.pair() then return host_n end
        local p=o.party()
        if not (p and p.in_run()==true) then
            run_n,run_seq=nil,nil
            return world_n(p)
        end
        local w=p.wave()
        local seq=w and w.seq
        if run_n==nil then
            run_n,run_seq=world_n(p),seq -- The run's first read: its current wave takes the count now.
        elseif seq and (run_seq==nil or seq>run_seq) then
            run_n,run_seq=world_n(p),seq -- A wave start: the joiners and leavers count from this wave.
        end
        return run_n
    end
    -- The settings the line is made of: on a guest the host's (the defaults until his line came), else ours.
    local function values()
        if o.mode and o.mode()=='guest' then
            defaults=defaults or require('core.link').parse_settings('')
            return host or defaults
        end
        return o.settings or {}
    end
    -- The host's values line: four numbers, each 1 to its TOP, then n (1 to 4) or nothing. The settings and n (or
    -- nil), or nil for anything else.
    local function read(text)
        local t,i,n={},0,nil
        for w in tostring(text):gmatch('%S+') do
            i=i+1
            if i==#KEYS+1 then
                n=w:match('^[1-4]$') and math.tointeger(tonumber(w))
                if not n then return nil end
            else
                local x=w:match('^%d+%.?%d*$') and tonumber(w)
                if not (KEYS[i] and x and x>=1 and x<=TOP[i]) then return nil end
                t[KEYS[i]]=x
            end
        end
        if i<#KEYS then return nil end
        return t,n
    end
    -- Mode word scale: a guest keeps the host's newest good line; the host sends his own while the pair is linked.
    local function share()
        local mode=o.mode and o.mode()
        for _,l in ipairs(o.take and o.take() or {}) do
            local t,n
            if mode=='guest' then t,n=read(l.text) end
            if t then host,host_n=t,n end
        end
        if mode~='guest' then host,host_n=nil,nil end
        if not (mode=='host' and o.send and o.pair()) then told=nil return end
        local s=values()
        local text=string.format('%s %s %s %s %d',num(s.enemy_hp_scale or 1),num(s.enemy_balance_scale or 1),
            num(s.enemy_damage_scale or Scaling.DAMAGE),num(s.boss_hp_scale or 1),self.n())
        local now=o.clock and o.clock() or 0
        if text==told and now-told_at<Scaling.EVERY then return end
        if o.send(text) then told,told_at=text,now end
    end
    -- The line for n players.
    local function line(n)
        if n<=1 then return 'scaling off' end
        local s=values()
        return string.format('scaling set %d %s %s %s %s',n,num(Scaling.scale(s.enemy_hp_scale or 1,n)),
            num(Scaling.scale(s.enemy_balance_scale or 1,n)),num(Scaling.scale(s.enemy_damage_scale or Scaling.DAMAGE,n)),
            num(Scaling.scale(s.boss_hp_scale or 1,n)))
    end
    function self.want() return line(self.n()) end
    -- Enemies are raised: the native part took a scaling set line.
    function self.on() return sent~=nil and sent~='scaling off' end

    function self.tick()
        if o.off() then return end
        share()
        local l=self.want()
        -- The native part starts off: a first off is asked only while its line says on (from a Lua load before).
        if sent==nil and l=='scaling off' and not ('\n'..(o.status() or '')):find('\nscaling=on ') then sent=l end
        if l==sent then return end
        local ok,why=o.ask(l)
        if not ok then
            why='scaling: not asked: '..l..': '..tostring(why)
            if why~=said then said=why o.log(why) end
            return
        end
        sent,said=l,nil
    end
    -- coop scaling's line: the native part's scaling line, else what this flow wants.
    function self.line()
        local native=('\n'..(o.status() or '')):match('\n(scaling=[^\r\n]*)')
        return native or ('scaling: no native line yet, want '..self.want())
    end
    return self
end

return Scaling
