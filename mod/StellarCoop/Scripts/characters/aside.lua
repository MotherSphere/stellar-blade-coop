-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- A Stellar Closet look set aside while a character is worn (characters/front.lua calls it). take() reads the
-- closet's worn choices through its exports (choices(), off()), keeps them in coop-character-closet.txt and takes the
-- look off; give() wears them again (wear(choices)) and clears the file once the closet wears them. The file outlives
-- a game start, so the look comes back at the next coop character off. o.closet() is M.closet (the stub of an off closet module reads nil).
local Aside={}
-- A fit id as one word: every byte outside A-Z a-z 0-9 _ . - becomes %XX.
local function enc(s) return (tostring(s):gsub('[^%w_%.%-]',function(c) return string.format('%%%02X',c:byte()) end)) end
local function dec(s) return (s:gsub('%%(%x%x)',function(h) return string.char(tonumber(h,16)) end)) end
-- choices -> "fit:Slot,Slot fit2" (the closet's own word shape), or nil for a slot that is not one word.
function Aside.encode(choices)
    local out={}
    for _,c in ipairs(choices) do
        local word=enc(c.fit)
        if c.slots then
            for _,s in ipairs(c.slots) do if not tostring(s):match('^%w+$') then return nil end end
            word=word..':'..table.concat(c.slots,',')
        end
        out[#out+1]=word
    end
    return table.concat(out,' ')
end
-- The words back to choices, or nil for a line that is not that shape.
function Aside.decode(line)
    local choices={}
    for word in tostring(line):gmatch('%S+') do
        local fit,slots=word:match('^([%w_%.%-%%]+):([%w,]+)$')
        if fit then
            local list={}
            for s in slots:gmatch('[^,]+') do list[#list+1]=s end
            choices[#choices+1]={fit=dec(fit),slots=list}
        elseif word:match('^[%w_%.%-%%]+$') then choices[#choices+1]={fit=dec(word)}
        else return nil end
    end
    return choices[1] and choices or nil
end
function Aside.new(o)
    local self={}
    local log,store=o.log or function() end,o.store
    -- nil when no closet look is on; true once it is kept and off; false and why when it is on but cannot be kept.
    function self.take()
        local c=o.closet()
        if not (c and c.worn and c.worn()) then return nil end
        local choices=c.choices and c.choices()
        local line=choices and choices[1] and Aside.encode(choices)
        if not line then return false,'the closet look is not one it names yet' end
        local saved,why=store.save(line)
        if saved==false then return false,'coop-character-closet.txt not written ('..tostring(why)..')' end
        local ok,off=pcall(c.off)
        if not ok then store.clear(); return false,'coop closet off failed: '..tostring(off) end
        log('closet look set aside: '..line)
        return true
    end
    -- Whether a look is kept.
    function self.kept() return store.load()~=nil end
    -- nil when none is kept, or when a newer closet look is on (the kept one is dropped: it never covers a newer one);
    -- else the closet's wear answer (ok, line). The file stays when the closet cannot wear it now (a load, the rifle out,
    -- the bike): the next coop character off tries again. A line that is not a look is dropped.
    function self.give()
        local line=store.load()
        if not line then return nil end
        local choices=Aside.decode(line)
        if not choices then store.clear(); log('closet look dropped: '..line); return false,'closet look dropped' end
        local c=o.closet()
        if c and c.worn and c.worn() then
            store.clear()
            log('closet look dropped, a newer one is on: '..line)
            return nil
        end
        if not (c and c.wear) then log('closet look kept, no closet now: '..line); return false,'no closet now' end
        local ran,ok,said=pcall(c.wear,choices)
        if not ran then ok,said=false,tostring(ok) end
        if ok then store.clear() end
        log('closet look '..(ok and 'back: ' or 'kept, not back now ('..tostring(said)..'): ')..line)
        return ok==true,said
    end
    return self
end
return Aside
