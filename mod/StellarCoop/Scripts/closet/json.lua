-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet: a small JSON decoder written for this mod. Pure Lua 5.4.
--
-- Takes what creator packs actually carry: objects, arrays, strings with escapes (\uXXXX and surrogate pairs to
-- UTF-8), numbers, true/false/null, and // or /* */ comments and trailing commas, which hand-written packs often
-- have. null decodes to Json.null so a present-but-null key is not mistaken for a missing one.
-- decode(text) returns value, or nil and an error message with the line number. Never raises on bad input.
local Json = {}

Json.null = setmetatable({}, {__tostring = function() return 'null' end})

local function line_of(text, at)
    local line = 1
    for _ in text:sub(1, at):gmatch('\n') do line = line + 1 end
    return line
end

local function utf8_char(code)
    if code < 0x80 then return string.char(code) end
    return utf8.char(code)
end

local Parser = {}
Parser.__index = Parser

function Parser:fail(message)
    error({json_error = ('line %d: %s'):format(line_of(self.text, self.at), message)}, 0)
end

function Parser:skip()
    local text = self.text
    while true do
        local _, stop = text:find('^[ \t\r\n]+', self.at)
        if stop then self.at = stop + 1 end
        if text:sub(self.at, self.at + 1) == '//' then
            local nl = text:find('\n', self.at, true)
            self.at = nl and nl + 1 or #text + 1
        elseif text:sub(self.at, self.at + 1) == '/*' then
            local close = text:find('*/', self.at + 2, true)
            if not close then self:fail('unclosed comment') end
            self.at = close + 2
        else
            return
        end
    end
end

function Parser:peek()
    self:skip()
    return self.text:sub(self.at, self.at)
end

function Parser:string()
    local text, parts = self.text, {}
    self.at = self.at + 1 -- opening quote
    while true do
        local start = self.at
        local stop = text:find('["\\%c]', start)
        if not stop then self:fail('unclosed string') end
        parts[#parts + 1] = text:sub(start, stop - 1)
        local c = text:sub(stop, stop)
        if c == '"' then
            self.at = stop + 1
            return table.concat(parts)
        elseif c == '\\' then
            local e = text:sub(stop + 1, stop + 1)
            local simple = ({['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r',
                t = '\t'})[e]
            if simple then
                parts[#parts + 1] = simple
                self.at = stop + 2
            elseif e == 'u' then
                local hex = text:sub(stop + 2, stop + 5)
                if not hex:match('^%x%x%x%x$') then self:fail('bad \\u escape') end
                local code = tonumber(hex, 16)
                self.at = stop + 6
                if code >= 0xD800 and code <= 0xDBFF then
                    local low = text:match('^\\u(%x%x%x%x)', self.at)
                    local low_code = low and tonumber(low, 16)
                    if low_code and low_code >= 0xDC00 and low_code <= 0xDFFF then
                        code = 0x10000 + (code - 0xD800) * 0x400 + (low_code - 0xDC00)
                        self.at = self.at + 6
                    else
                        code = 0xFFFD
                    end
                elseif code >= 0xDC00 and code <= 0xDFFF then
                    code = 0xFFFD
                end
                parts[#parts + 1] = utf8_char(code)
            else
                self:fail('bad escape \\' .. e)
            end
        else
            self:fail('control character in string')
        end
    end
end

function Parser:number()
    local s = self.text:match('^-?%d+%.?%d*[eE]?[-+]?%d*', self.at)
    local n = s and tonumber(s)
    if not n then self:fail('bad number') end
    self.at = self.at + #s
    return n
end

-- The words a literal may be.
local WORDS = {['true'] = true, ['false'] = false, null = Json.null}
-- The scalar at self.at (c: its first character, after skip): a string, a number, true, false or null.
function Parser:scalar(c)
    if c == '"' then return self:string() end
    if c == '-' or c:match('%d') then return self:number() end
    for word, result in pairs(WORDS) do
        if self.text:sub(self.at, self.at + #word - 1) == word then
            self.at = self.at + #word
            return result
        end
    end
    self:fail(c == '' and 'unexpected end of text' or 'unexpected character ' .. c)
end

-- An object's key and its colon.
function Parser:key()
    if self:peek() ~= '"' then self:fail('expected a key') end
    local key = self:string()
    if self:peek() ~= ':' then self:fail('expected : after key "' .. key .. '"') end
    self.at = self.at + 1
    return key
end

-- Perf round 19 (run36a 18:16:04-09: 'packs' passes of 16 to 51 ms, a large pack decoded in one pass; a 929 KB pack
-- decodes in about 156 ms): the decode is a loop over its own stack of open containers (no recursion), so it can stop
-- between two values and go on at its next call. Its state: depth, ts (the open tables), objs (whether each is an
-- object), keys (each object's key), state ('value': one to read, 'put': self.v to place, 'next': after a value). run
-- answers true and the value once the text ended; false once budget s went by (clock given, read every Json.EVERY
-- values placed).
Json.EVERY = 64
function Parser:run(budget, clock)
    local ts, objs, keys = self.ts, self.objs, self.keys
    local began, n = clock and clock(), 0
    while true do
        local state, d = self.state, self.depth
        if state == 'value' then
            if d > 64 then self:fail('nested too deep') end
            local c = self:peek()
            if c == '{' or c == '[' then
                self.at = self.at + 1
                local object = c == '{'
                if self:peek() == (object and '}' or ']') then
                    self.at = self.at + 1
                    self.v, self.state = {}, 'put'
                else
                    d = d + 1
                    self.depth, ts[d], objs[d] = d, {}, object
                    if object then keys[d] = self:key() end
                end
            else
                self.v, self.state = self:scalar(c), 'put'
            end
        elseif state == 'put' then
            if d == 0 then
                if self:peek() ~= '' then self:fail('text after the value') end
                return true, self.v
            end
            local t = ts[d]
            if objs[d] then t[keys[d]] = self.v else t[#t + 1] = self.v end
            self.v, self.state = nil, 'next'
            n = n + 1
            if clock and n % Json.EVERY == 0 and clock() - began >= budget then return false end
        else -- 'next': after a value in the open container d.
            local object = objs[d]
            local close = object and '}' or ']'
            local c = self:peek()
            if c == ',' then
                self.at = self.at + 1
                if self:peek() == close then
                    c = close -- A trailing comma.
                else
                    if object then keys[d] = self:key() end
                    self.state = 'value'
                end
            elseif c ~= close then
                self:fail(object and 'expected , or }' or 'expected , or ]')
            end
            if c == close then
                self.at = self.at + 1
                self.v, self.state, self.depth, ts[d], keys[d] = ts[d], 'put', d - 1, nil, nil
            end
        end
    end
end

local function parser_of(text)
    if text:sub(1, 3) == '\239\187\191' then text = text:sub(4) end -- UTF-8 BOM
    return setmetatable({text = text, at = 1, ts = {}, objs = {}, keys = {}, depth = 0, state = 'value'}, Parser)
end
-- A raise of run as decode's why.
local function why_of(e)
    if type(e) == 'table' and e.json_error then return e.json_error end
    return tostring(e)
end

-- Json.steps' last answer {text, value, why}, given to the next Json.decode of that same text once.
local kept = nil

function Json.decode(text)
    if kept and kept[1] == text then
        local k = kept
        kept = nil
        return k[2], k[3]
    end
    if type(text) ~= 'string' then return nil, 'not text' end
    local parser = parser_of(text)
    local ok, _, value = pcall(parser.run, parser)
    if ok then return value end
    return nil, why_of(_)
end

-- Json.steps(text) -> step(budget, clock): the decode in steps. Each call decodes until budget s went by (clock:
-- default os.clock) and answers false while text is left, else true and decode's answers (again at each later call).
-- Its answer is kept for the next Json.decode of that same text (closet/cns_import.lua's parse after closet/packs.lua's
-- steps), which then decodes nothing.
function Json.steps(text)
    local parser = type(text) == 'string' and parser_of(text) or nil
    local answer = not parser and {nil, 'not text'} or nil
    return function(budget, clock)
        if not answer then
            local ok, done, value = pcall(parser.run, parser, budget or math.huge, clock or os.clock)
            if ok and not done then return false end
            answer = ok and {value} or {nil, why_of(done)}
            parser = nil
            kept = {text, answer[1], answer[2]}
        end
        return true, answer[1], answer[2]
    end
end

return Json
