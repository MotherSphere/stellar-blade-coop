-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's native input reads (main/boot.lua's M.pad_bits, M.pad_levels, M.held_keys, M.nav_held, M.mouse_wheel,
-- M.nav_presses, M.left_clicks and M.wheel_reads.held) as the Equipment page and its camera call them.
-- Perf round 6 (run20: equip/frame 11.3 KB a pass on an idle grid): each read pushes up to 1024 arguments
-- (coop_keys) or 390 (coop_levels, six times). The frame's Lua thread starts each frame with a small stack, so those
-- pushes grew it again every frame. Here every read runs on one kept coroutine: its stack grows once and stays (until
-- a collector cycle shrinks it). The reads that do not consume (pad bits, levels, held keys, menu keys, D-pad held)
-- are also kept for the closet pass (pass() answers its number, nil outside a pass), so the page and the camera read
-- each once a pass. The mouse wheel, arrow presses and left clicks consume: never kept, each call reads.
local M={}

-- One kept coroutine that runs f() and hands its results back. A read that raises ends the coroutine: the error goes
-- to the caller and the next call makes a new one.
function M.runner()
    local co=nil
    local function body(f) while true do f=coroutine.yield(f()) end end
    local function back(ok,...)
        if not ok then co=nil; error((...),0) end
        return ...
    end
    return function(f)
        if co==nil or coroutine.status(co)~='suspended' then co=coroutine.create(body) end
        return back(coroutine.resume(co,f))
    end
end

-- o.M: the table main/boot.lua's reads hang on (each read at call time: nil while the native part has none).
-- o.pass: the closet pass's number, or nil outside a pass.
function M.new(o)
    local B,pass=o.M,o.pass or function() return nil end
    local run=M.runner()
    local self={}
    -- A one-value read kept for the pass.
    local function kept(name,read)
        local at,v=nil,nil
        self[name]=function()
            local n=pass()
            if n~=nil and n==at then return v end
            v=run(read)
            at=n
            return v
        end
    end
    kept('pad_bits',function() return B.pad_bits and B.pad_bits() end)
    kept('held_keys',function() return B.held_keys and B.held_keys() end)
    kept('nav_held',function() return B.nav_held and B.nav_held() end)
    kept('dpad_held',function() return B.wheel_reads and B.wheel_reads.held() end)
    -- The six levels kept in six upvalues: no table a call.
    local lv_at,a1,a2,a3,a4,a5,a6=nil,nil,nil,nil,nil,nil,nil
    local function levels() if B.pad_levels then return B.pad_levels() end end
    function self.pad_levels()
        local n=pass()
        if n==nil or n~=lv_at then
            a1,a2,a3,a4,a5,a6=run(levels)
            lv_at=n
        end
        return a1,a2,a3,a4,a5,a6
    end
    local function wheel() return B.mouse_wheel and B.mouse_wheel() end
    local function presses() if B.nav_presses then return B.nav_presses() end end
    local function clicks() if B.left_clicks then return B.left_clicks() end end
    function self.mouse_wheel() return run(wheel) end
    function self.nav_presses() return run(presses) end
    function self.left_clicks() return run(clicks) end
    return self
end

return M
