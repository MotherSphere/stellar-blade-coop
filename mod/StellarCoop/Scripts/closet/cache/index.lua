-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's cache index across game sessions (Schizo 1 Dec 2026: "after the first time the user's list is
-- populated it caches the findings for future sessions"): each pack's parsed outfits (closet/cns_import.lua's items:
-- names, slot and kind, character, meshes, images, variants and options) and why it gave none, keyed by the pack's
-- path from Content\Paks with its size and write time (the stamp coop-cns-packs.txt carries). Its items are the
-- pack-to-items map: a removed or changed pack drops exactly its ids. Presets and the worn look name fits by id, so
-- the catalogue built from this file is all their lookups need.
-- One text file beside closet-thumbs (closet-index.txt): a header line, then one line a pack,
-- "P\t<path>\t<stamp>\t<Lua table literal>". The literal is loaded with no globals (Json.null as N), one pack at a
-- time, when the pack's turn comes in closet/packs.lua's steps. The header holds the version given (closet/wiring.lua:
-- the pack parser's format, closet/packs.lua's Packs.FORMAT): any other version, a missing file or a bad header reads
-- as an empty index (everything is parsed again and the file written anew); a bad line reads as that pack missing.
-- The file is written to a temporary name, then renamed.
-- Index.new{file=, version=, read=fn(path, limit, offset) -> text|nil, write=fn(path, text) -> true|nil, why,
-- log=fn(line)} ->
--   open_step()           -> true once the file is read: each call reads Index.CHUNK bytes of it (read's limit and
--                            offset; a read that gives more takes it as the whole file) and keeps its whole lines
--   open()                -> how many packs it holds (reads the file once, the rest of an open in steps with it; later
--                            calls do nothing)
--   has(path, stamp)      -> whether get would find a line or a kept rec with that stamp (no decode)
--   known()               -> {[path] = stamp} of the file as read (what the last session saw)
--   get(path, stamp)      -> {items=, why=} | nil (another stamp, no line or a bad one)
--   put(path, stamp, rec) -> rec kept for the next save (a rec that cannot be written is said once and left out)
--   put_steps(path, stamp, rec) -> step(budget, clock): put with its literal made in steps (true once kept)
--   save(paths)           -> writes the file with the packs of paths only ({[path]=true}) when anything changed
local Json = require('closet.json')

local Index = {}

Index.HEADER = 'sbo-closet-index 1'
-- Measured in game ('restore 40.0' on the title, the 1.3 MB file read and scanned in one pass): bytes
-- of the file read at each open step.
Index.CHUNK = 128 << 10
Index.DEPTH = 40 -- deeper tables are no pack's (a cycle): such a rec is not written

-- A string as a one-line literal: %q writes a line end as a backslash and the line end itself; every other control
-- byte as \ddd.
local function q(s) return (('%q'):format(s):gsub('\\\n', '\\n')) end

-- Index.encode_steps(v) -> step(budget, clock): v as a Lua literal on one line, in steps (a 929 KB
-- pack's items took about 66 ms in one call). A loop over its own stack of open tables (no recursion), each table's
-- keys in next's order (pairs'). Each call writes values until budget s went by (clock: default os.clock, read every
-- Index.EVERY values) and answers false while values are left, else true and the literal, or nil and why (again at
-- each later call). v must not change between its calls.
Index.EVERY = 64
function Index.encode_steps(v)
    local out, ts, ks, d = {}, {}, {}, 0 -- The literal's parts; the open tables and the last key of each.
    local answer, started = nil, false
    local function value(x)
        local t = type(x)
        if x == Json.null then out[#out + 1] = 'N'
        elseif t == 'string' then
            out[#out + 1] = q(x)
        elseif t == 'number' then
            if math.type(x) == 'integer' then out[#out + 1] = ('%d'):format(x)
            elseif x ~= x or x == math.huge or x == -math.huge then error('a number that is not finite', 0)
            else out[#out + 1] = ('%.17g'):format(x) end
        elseif t == 'boolean' then out[#out + 1] = tostring(x)
        elseif t == 'table' then
            if d > Index.DEPTH then error('tables nested deeper than ' .. Index.DEPTH, 0) end
            out[#out + 1] = '{'
            d = d + 1
            ts[d], ks[d] = x, nil
            return -- Its comma comes after its '}'.
        else error('a ' .. t .. ' value', 0) end
        if d > 0 then out[#out + 1] = ',' end
    end
    local function run(budget, clock)
        if not started then started = true; value(v) end
        local began, n = clock(), 0
        while d > 0 do
            local k, x = next(ts[d], ks[d])
            if k == nil then
                out[#out + 1] = '}'
                ts[d], ks[d], d = nil, nil, d - 1
                if d > 0 then out[#out + 1] = ',' end
            else
                ks[d] = k
                local kt = type(k)
                if kt == 'string' then out[#out + 1] = '[' .. q(k) .. ']='
                elseif kt == 'number' and math.type(k) == 'integer' then out[#out + 1] = '[' .. k .. ']='
                else error('a ' .. kt .. ' key', 0) end
                value(x)
                n = n + 1
                if n % Index.EVERY == 0 and clock() - began >= budget then return false end
            end
        end
        return true
    end
    return function(budget, clock)
        if not answer then
            local ok, done = pcall(run, budget or math.huge, clock or os.clock)
            if ok and not done then return false end
            answer = ok and {table.concat(out)} or {nil, done}
            out, ts, ks = nil, nil, nil
        end
        return true, answer[1], answer[2]
    end
end

-- v as a Lua literal on one line, or nil and why.
function Index.encode(v)
    local _, lit, why = Index.encode_steps(v)()
    return lit, why
end

-- A literal of encode back as its value, or nil and why. No globals: only N (Json.null). Outside its double-quoted
-- strings (the only kind encode writes) a text may hold only names, numbers, '{}[]=,' and spaces, with no '--',
-- '[[' or '[='. Anything else is refused before it runs: without a '(' no function can be called or made. Without
-- another kind of string or a comment no '(' can hide from this check. So an edited line cannot hang the game
-- thread or take its memory.
function Index.decode(text)
    local rest = text:gsub('\\.', ''):gsub('"[^"]*"', '')
    if rest:find('[^%w%s_.,=+%-{}%[%]]') or rest:find('--', 1, true) or rest:find('%[[%[=]') then
        return nil, 'not a literal: a call'
    end
    local f, why = load('return ' .. text, '=closet index', 't', {N = Json.null})
    if not f then return nil, why end
    local ok, v = pcall(f)
    if not ok then return nil, v end
    return v
end

-- A decoded line the loader can take: items an array of tables, each with a string UniqueFitID and DisplayName
-- (closet/cns_import.lua merge and closet/packs.lua items index and sort by them), and why nil or a string.
function Index.valid(v)
    if type(v) ~= 'table' or type(v.items) ~= 'table' then return false end
    if v.why ~= nil and type(v.why) ~= 'string' then return false end
    local n = 0
    for _ in pairs(v.items) do n = n + 1 end
    if n ~= #v.items then return false end
    for _, item in ipairs(v.items) do
        if type(item) ~= 'table' or type(item.UniqueFitID) ~= 'string' or type(item.DisplayName) ~= 'string' then
            return false
        end
    end
    return true
end

function Index.new(o)
    local lines, known, recs, dirty, opened = {}, {}, {}, false, false
    local said = {}
    local self = {}

    -- The open in steps: {at = bytes read, rest = the last chunk's line not ended, n = lines, headed = the header
    -- read}.
    local reading = nil
    function self.open_step()
        if opened then return true end
        local r = reading
        if not r then r = {at = 0, rest = '', n = 0}; reading = r end
        local chunk = o.read(o.file, Index.CHUNK, r.at)
        -- A read that ignores the limit gives the whole file: it is the last chunk.
        local last = chunk == nil or #chunk ~= Index.CHUNK
        local text, at = r.rest .. (chunk or ''), 1
        if not r.headed then
            local head = Index.HEADER .. '\t' .. tostring(o.version) .. '\n'
            if #text < #head and not last then -- The header goes on in the next chunk.
                r.rest, r.at = text, r.at + #chunk
                return false
            end
            r.headed = true
            if text:sub(1, #head) ~= head then
                if chunk then
                    o.log(('closet index: %s is of another version or not ours: every pack is read again')
                        :format(o.file))
                end
                text, last = '', true
            end
            at = #head + 1
        end
        -- Plain finds only (1.3 MB for 155 packs): each literal stays a range of its chunk until its pack's turn.
        while true do
            local stop = text:find('\n', at, true)
            if not stop then break end
            local t1 = text:sub(at, at + 1) == 'P\t' and text:find('\t', at + 2, true)
            local t2 = t1 and t1 < stop and text:find('\t', t1 + 1, true)
            if t2 and t2 < stop then
                local path, stamp = text:sub(at + 2, t1 - 1), text:sub(t1 + 1, t2 - 1)
                lines[path], known[path] = {stamp = stamp, text = text, from = t2 + 1, to = stop - 1}, stamp
                r.n = r.n + 1
            end
            at = stop + 1
        end
        r.rest, r.at = text:sub(at), r.at + #(chunk or '')
        if not last then return false end
        opened, reading, self.count = true, nil, r.n
        return true
    end
    function self.open()
        while not self.open_step() do end
        return self.count
    end
    function self.has(path, stamp)
        local r, l = recs[path], lines[path]
        return (r ~= nil and r.stamp == stamp) or (l ~= nil and l.stamp == stamp)
    end

    function self.known() return known end

    function self.get(path, stamp)
        local r = recs[path]
        if r and r.stamp == stamp then return r.rec end
        local l = lines[path]
        if not (l and l.stamp == stamp) then return nil end
        local v, why = Index.decode(l.lit or l.text:sub(l.from, l.to))
        if not Index.valid(v) then
            lines[path] = nil
            o.log(('closet index: %s: a bad line (%s): read again'):format(path, tostring(why or 'no items')))
            return nil
        end
        return v
    end

    -- put in steps: step(budget, clock) -> true once rec is kept as put keeps it (its literal made by
    -- Index.encode_steps), false while its literal goes on.
    function self.put_steps(path, stamp, rec)
        local step = Index.encode_steps({items = rec.items, why = rec.why})
        return function(budget, clock)
            local done, lit, why = step(budget, clock)
            if not done then return false end
            if not lit then
                if not said[path] then said[path] = true; o.log(('closet index: %s not kept: %s'):format(path, why)) end
                lines[path] = nil
                return true
            end
            recs[path] = {stamp = stamp, rec = rec}
            lines[path] = {stamp = stamp, lit = lit}
            dirty = true
            return true
        end
    end
    function self.put(path, stamp, rec) self.put_steps(path, stamp, rec)() end

    function self.save(paths)
        for path in pairs(lines) do
            if not paths[path] then lines[path], dirty = nil, true end
        end
        if not dirty then return false end
        local sorted = {}
        for path in pairs(lines) do sorted[#sorted + 1] = path end
        table.sort(sorted)
        local out = {Index.HEADER .. '\t' .. tostring(o.version)}
        for _, path in ipairs(sorted) do
            local l = lines[path]
            out[#out + 1] = 'P\t' .. path .. '\t' .. l.stamp .. '\t' .. (l.lit or l.text:sub(l.from, l.to))
        end
        local ok, why = o.write(o.file, table.concat(out, '\n') .. '\n')
        if not ok then o.log('closet index: not written: ' .. tostring(why)) return false end
        dirty = false
        return true
    end

    return self
end

-- The file write for Index.new: a temporary file, then renamed over the old one (a crash leaves the old file or none,
-- never a cut one; none rebuilds).
function Index.write_file(path, text)
    local tmp = path .. '.tmp'
    local f, why = io.open(tmp, 'wb')
    if not f then return nil, why end
    local ok, e = f:write(text)
    local closed = f:close() -- A full disk may fail only at the close's flush (core/link.lua's write).
    if not (ok and closed) then os.remove(tmp) return nil, e or 'the write did not end' end
    os.remove(path)
    local moved, e2 = os.rename(tmp, path)
    if not moved then return nil, e2 end
    return true
end

return Index
