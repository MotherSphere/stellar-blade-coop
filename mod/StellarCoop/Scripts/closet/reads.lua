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
-- Perf round 11 (run31: f_reads 0.4 KB a pass idle): s the six pad levels stay kept while all of them read at rest
-- (main/boot.lua's M.pad_levels makes a table each read). A push is seen within it.
M.REST=0.03
-- Perf round 13 (run32: f_reads 0.3 KB a pass idle): levels each within DRIFT of rest (a stick a level or two off its
-- centre) are kept REST s as at rest, the values read handed back. Every reader has a larger dead zone: the camera's
-- Cam.DEAD 0.2 and trigger release 0.15 (closet/equip/camera.lua), the page's slider repeat 0.5 (closet/equip/page.lua).
M.DRIFT=0.1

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
-- o.pass: the closet pass's number, or nil outside a pass. o.clock: s (os.clock).
function M.new(o)
    local B,pass,clock=o.M,o.pass or function() return nil end,o.clock or os.clock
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
    local rest_till,said,drift_said=-math.huge,false,false -- Until then levels read at rest stay kept between passes.
    local function levels() if B.pad_levels then return B.pad_levels() end end
    local function near(v) return v~=nil and v>=-M.DRIFT and v<=M.DRIFT end
    function self.pad_levels()
        local n=pass()
        if n==nil or n~=lv_at then
            local now=clock()
            if n==nil or now>=rest_till then
                a1,a2,a3,a4,a5,a6=run(levels)
                if a1==0 and a2==0 and a3==0 and a4==0 and a5==0 and a6==0 then
                    rest_till=now+M.REST
                    if not said then
                        said=true
                        if o.log then o.log(('closet reads: pad levels at rest kept %.2f s (perf round 11)'):format(M.REST)) end
                    end
                elseif near(a1) and near(a2) and near(a3) and near(a4) and near(a5) and near(a6) then
                    rest_till=now+M.REST
                    if not drift_said then
                        drift_said=true
                        if o.log then
                            o.log(('closet reads: pad levels within %.2f of rest kept %.2f s (perf round 13)'):format(
                                M.DRIFT,M.REST))
                        end
                    end
                else rest_till=-math.huge end
            end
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
