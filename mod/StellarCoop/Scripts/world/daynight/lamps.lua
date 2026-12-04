-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Xion's night lamps on the clock (tests/lua/world/daynight/lamps_test.lua). SB keeps its lamp levels dark by day
-- through level visibility: its Xion01 light sequences call GameplayStatics LoadStreamLevel and UnloadStreamLevel once
-- when they play, which on these always-loaded entries only sets or clears ShouldBeVisible (weather/ghidra/env.md,
-- Build read 2026-12-04, Tasks 10.1 and 10.2). We write the same flag through ULevelStreaming's reflected
-- SetShouldBeVisible (native exec 0x14483D1E0, impl 0x1442D5390: bit 0x08 of the byte at +0xBA) and read it back
-- through the reflected bShouldBeVisible (the same bit, its set stub 0x14483D560).
-- Night side: the night levels shown, the day light levels hidden, as SB's Phase3_Night sequence leaves them. Day
-- side: the reverse, as its Phase3 sequence does. Nothing else writes these entries each frame (env.md), so a look
-- every 2 s puts back a sequence that played meanwhile. XionLight_Half and XionLight_Full stay SB's: they hold Xion's
-- power story, not the hour.
-- o: level(package) -> the streaming level of a sublevel in EVE's world or nil, log. t: a row's lamps (rule.lua):
-- night, day (lists of packages), power (the level SB shows while Xion's power is off in the story, or nil), alone
-- (true where no SB sequence plays: the levels start shown, so the day side is ours to write while the sky is not).
local U=require('core.unreal')
local Lamps={}
local LOOK_EVERY=8 -- Every 8 passes of 250 ms (2 s) while the side stays the same; at once when it changes.

function Lamps.new(o,t)
    local self={}
    local slots={}
    local function find(package)
        local ok,level=pcall(function() return U.valid(o.level(package)) end)
        return ok and level or nil
    end
    local wanted=0
    for _,role in ipairs({'night','day'}) do
        for _,package in ipairs(t[role] or {}) do
            wanted=wanted+1
            local level=find(package)
            if level then slots[#slots+1]={level=level,night=role=='night',what=package:match('[^/]+$')} end
        end
    end
    local power=t.power and {level=find(t.power),what=t.power:match('[^/]+$')} or nil
    o.log(string.format('daynight: lamp levels: %d of %d found%s',#slots,wanted,
        power and (power.level and ', the power level found' or ', the power level missing') or ''))
    if power and not power.level then power.dead=true end

    -- A level's ShouldBeVisible flag, or nil once it raised (logged once, the level left alone in this world). A level
    -- no longer valid is never called (pcall does not catch an access violation inside ProcessEvent).
    local function read(s)
        if s.dead then return nil end
        local ok,v=pcall(function() return assert(U.valid(s.level),'it is gone').bShouldBeVisible==true end)
        if ok then return v end
        s.dead=true
        o.log('daynight: lamp level '..s.what..' is unreadable: '..U.why(v)..'; left alone in this world')
    end
    local function write(s,v)
        local ok,e=pcall(function() assert(U.valid(s.level),'it is gone'):SetShouldBeVisible(v) end)
        if ok then return true end
        s.dead=true
        o.log('daynight: lamp level '..s.what..', SetShouldBeVisible: '..U.why(e)..'; left alone in this world')
    end

    local side,look,told=nil,0,nil
    -- One pass: live (the sky is ours), night (the sun at or under Rule.NIGHT_DOME_AT), held (Xion's story night: SB
    -- owns the levels). Live: the night or day side, each level written only when its flag differs.
    -- A written level counts as ours.
    -- Not live: the day side given back on the levels still as we left them (one SB changed is its), then nothing.
    -- On an alone row, not live: the day side written on every level, then nothing.
    function self.pass(live,night,held)
        local want=live and (night and 'night' or 'day') or held and 'story' or t.alone and 'day' or 'back'
        if want==side then
            if not live then return end
            look=look-1
            if look>=0 then return end
        end
        side,look=want,LOOK_EVERY-1
        local label,n={night='lit',day='out',story='left to SB (story night)',back='given back to SB'},0
        if live and power and read(power)~=false then want='power' end
        for _,s in ipairs(slots) do
            if want=='night' or want=='day' then
                local target=s.night==(want=='night')
                local v=read(s)
                if v~=nil then
                    if v~=target and write(s,target) then n=n+1 end
                    s.ours=target
                end
            elseif want=='back' then
                if s.ours==s.night and read(s)==s.ours and write(s,not s.night) then n=n+1 end
                s.ours=nil
            else s.ours=nil end
        end
        local text='daynight: lamps '..(label[want] or "left to SB (Xion's power is off in the story)")
            ..(n>0 and string.format(', %d level%s written',n,n==1 and '' or 's') or '')
        if text~=told or n>0 then told=text; o.log(text) end
    end
    return self
end
return Lamps
