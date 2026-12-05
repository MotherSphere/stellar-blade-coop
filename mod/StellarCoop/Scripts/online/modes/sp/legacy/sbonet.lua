-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's sbonet.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header.
--[[
  sbonet v3 (SP multiplayer wave 2): the head may also carry rev=<k> (how many times SBO's group revived us in this run),
  before or after fail=alldown. The state carries it as rev (0 when missing). Any other word makes the head unread.
  sbonet v2 (SP multiplayer stage 1): the head may end in fail=alldown (SBO: every player of the run is down); the state
  carries it as fail = "alldown". Any other ending makes the head unread, as before.
  sbonet v1 (lua488 task P3, 12-03, desktop Claude) - Survival Protocol's co-op over Stellar Blade Online's link in SBO
  mode. Same interface as spnet.lua (available, cmd, tick, take, why), so coop.lua runs on it unchanged. In SBO mode
  coopmenu builds this net and spnet.dll is never loaded: SBO owns Steam, the online session and the partner.

  Two files. Each is rewritten whole (.tmp, remove, rename), lines <seq>|<payload>, the newest 64 kept. A reader takes
  the lines whose seq is above the last seq it took.
    sbo-link-out.txt     SP's folder (Mods\RoguelikeMode\): SP's own co-op lines ('send r <line>', the h / g line).
                         A new session goes on after the highest seq of the old file.
    coop-sp-link-in.txt  SBO's folder (Mods\StellarCoop\): the partner's lines, plus link=<up|down> role=<host|guest|none>.
                         The first read of a load takes no line (they are from before it: coop.lua's heartbeat sends the
                         newest line again within 2 s). A seq below the last taken means SBO started over: all lines count.
  Every other command (send u, data, host, join, leave, invite, find, loopback) is dropped with one log line per word:
  SBO hosts, joins and invites. File access goes through o.io, so tests run without the game.
]]
local S = {}
S.VERSION = 1
S.KEEP = 64
S.OUT, S.IN = "sbo-link-out.txt", "coop-sp-link-in.txt"
local ROLE = { host = true, guest = true, none = true }

local REAL = {
    read = function(p) local f = io.open(p, "rb"); if not f then return nil end; local t = f:read("*a"); f:close(); return t end,
    write = function(p, t) local f, e = io.open(p, "wb"); if not f then return false, e end; local w, we = f:write(t); f:close(); return w ~= nil, we end,
    remove = function(p) return os.remove(p) end,
    rename = function(a, b) return os.rename(a, b) end,
}

-- a link file: { linked, role, top = the highest seq, lines = { { seq, text } } in file order }
function S.parse(raw)
    local p = { linked = false, role = "none", top = 0, lines = {} }
    for line in tostring(raw or ""):gmatch("[^\r\n]+") do
        local up, role, pn, rest = line:match("^link=(%a+) role=(%a+) n=(%d+)(.*)$")
        local fail, rev = nil, nil
        for w in tostring(rest or ""):gmatch("%S+") do   -- (v2) fail=alldown, (v3) rev=<k>
            if w == "fail=alldown" then fail = "alldown"
            elseif w:match("^rev=%d+$") then rev = math.tointeger(tonumber(w:sub(5)))
            else up = nil end
        end
        if not up then up, role = line:match("^link=(%a+) role=(%a+)$") end
        local n, text = line:match("^(%d+)|(.*)$")
        n = n and math.tointeger(tonumber(n))
        if up then p.linked, p.role = up == "up", ROLE[role] and role or "none"
            p.n = pn and math.tointeger(tonumber(pn)) -- 1-4, checked below
            p.fail, p.rev = fail, rev or 0   -- (v2) (v3)
        elseif n then
            p.lines[#p.lines + 1] = { seq = n, text = text }
            if n > p.top then p.top = n end
        end
    end
    if not (p.n and p.n >= 1 and p.n <= 4) then p.n = p.linked and 2 or 1 end
    p.rev = p.rev or 0
    return p
end

-- spnet's state (spnet.lua parse) with the fields coop.lua reads
local function state(loaded, linked, role, n, fail, rev)
    return { fail = fail, rev = rev or 0, loaded = loaded, steam = loaded and "ready" or "off", role = role or "none", mode = "none", members = n or (linked and 2 or 1),
        max = 2, linked = linked == true, search = "idle", games = {}, ingame = {}, online = {}, notices = {}, msgs = {} }
end

-- o = { dir = SP's folder, sbo_dir = SBO's folder, log = fn, io = { read, write, remove, rename } (default: real files) }
function S.new(o)
    local fs, log = o.io or REAL, o.log or function() end
    local self = { why = nil, seq = 0, out = {}, dirty = false, last = nil, inbox = {}, state = state(false), dropped = {} }
    if not (o.dir and o.sbo_dir) then self.why = "SP's or SBO's folder is unknown" end
    local outPath = tostring(o.dir) .. "\\" .. S.OUT
    local inPath = tostring(o.sbo_dir) .. "\\" .. S.IN
    if not self.why then self.seq = S.parse(fs.read(outPath) or fs.read(outPath .. ".tmp")).top end

    function self.available() return self.why == nil end
    function self.cmd(line)
        line = tostring(line or ""):gsub("[\r\n]", " ")
        local text = line:match("^send r (.+)$")
        if text then
            self.seq = self.seq + 1
            self.out[#self.out + 1] = self.seq .. "|" .. text
            if #self.out > S.KEEP then table.remove(self.out, 1) end
            self.dirty = true
            return
        end
        local word = line:match("^send %a") or line:match("^%S*")
        if not self.dropped[word] then
            self.dropped[word] = true
            log("SBONET: '" .. word .. "' dropped (SBO mode: SBO hosts and joins)")
        end
    end
    local function save()
        local tmp = outPath .. ".tmp"
        local ok, e = fs.write(tmp, table.concat(self.out, "\n") .. "\n")
        if ok then fs.remove(outPath); ok, e = fs.rename(tmp, outPath) end
        return ok, e
    end
    function self.tick()
        if self.why then return self.state end
        if self.dirty then
            local ok, e = save()
            if ok then self.dirty, self.failed = false, nil
            elseif not self.failed then
                self.failed = true
                log("SBONET: could not write " .. S.OUT .. " (" .. tostring(e or "no reason given") .. "), trying again at the next tick")
            end
        end
        local raw = fs.read(inPath) or fs.read(inPath .. ".tmp")
        local s
        if raw then
            local p = S.parse(raw)
            if self.last == nil then self.last = p.top elseif p.top < self.last then self.last = 0 end
            local new = {}
            for _, l in ipairs(p.lines) do if l.seq > self.last then new[#new + 1] = l end end
            table.sort(new, function(a, b) return a.seq < b.seq end)
            for _, l in ipairs(new) do self.inbox[#self.inbox + 1] = { reliable = true, text = l.text } end
            self.last = math.max(self.last, p.top)
            s = state(true, p.linked, p.role, p.n, p.fail, p.rev)
        else
            s = state(false)
        end
        local was = self.state
        if s.loaded ~= was.loaded or s.role ~= was.role or s.linked ~= was.linked then
            log(s.loaded and ("SBONET: " .. s.role .. (s.linked and " linked" or "")) or ("SBONET: no " .. S.IN .. " (SBO's relay is off)"))
        end
        self.state = s
        return s
    end
    -- the partner's lines taken since the last take()
    function self.take()
        local t = self.inbox
        self.inbox = {}
        return t
    end
    return self
end

return S
