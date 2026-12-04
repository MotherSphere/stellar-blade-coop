-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's native input reads (closet/native.lua's M.pad_bits, M.pad_levels, M.held_keys, M.nav_held,
-- M.nav_presses and M.left_clicks, main/boot.lua's M.mouse_wheel and M.wheel_reads.held) as the Equipment page and its
-- camera call them. Measured in game (equip/frame 11.3 KB a pass on an idle grid): each read pushes up to 1024
-- arguments (coop_keys) or 390 (coop_levels, six times). The frame's Lua thread starts each frame with a small stack,
-- so those pushes grow it again every frame. A kept coroutine once held a stack that stayed grown. The mod may hold no
-- coroutine (tests/lua/online/partner/puppet_test.lua: UE4SS refuses every call from one), so the reads run on the
-- frame's own thread. Shortcut: the reads that do not consume (pad bits, held keys, menu keys, D-pad held, levels) are
-- kept for the closet pass (pass() answers its number, nil outside a pass) and kept REST s across passes while they
-- read at rest, so an idle frame mostly makes no native call and its thread does not grow. A frame that reads still
-- grows it; the next game check reads the f_reads lap. The mouse wheel and arrow presses consume: never kept for a
-- pass, a read that found nothing waits REST s. The left clicks consume: each call reads.
local M={}
-- Measured in game (88f40fb2: equip/f_rd_in 3.4 KB a pass idle at 0.03 s): with no coroutine each native read grows the
-- frame's fresh thread. The at-rest keep is 0.1 s now (closet only): a press or a stick move starts up to 0.1 s
-- later. shortcut: StellarCoop.dll's reads push up to 1024 arguments (their exports live in glue/tick.cpp, a shared
-- piece). A read that hands its value back would end this keep. That needs a shared-piece change with MotherSphere's
-- permission.
-- Measured in game (f_reads 0.4 KB a pass idle): s the six pad levels stay kept while all of them read at rest
-- (closet/native.lua's M.pad_levels makes a table each read). A push is seen within it.
M.REST=0.1
-- Measured in game (f_reads 0.3 KB a pass idle): levels each within DRIFT of rest (a stick a level or two off its
-- centre) are kept REST s as at rest, the values read handed back. Every reader has a larger dead zone: the camera's
-- Cam.DEAD 0.2 and trigger release 0.15 (closet/equip/camera.lua), the page's slider repeat 0.5 (closet/equip/page.lua).
M.DRIFT=0.1

-- o.M: the table closet/native.lua's and main/boot.lua's reads hang on (each read at call time: nil while the native
-- part has none). o.pass: the closet pass's number, or nil outside a pass. o.clock: s (os.clock).
function M.new(o)
    local B,pass,clock=o.M,o.pass or function() return nil end,o.clock or os.clock
    local self={}
    local kept_said=false
    -- A one-value read kept for the pass. With rest: a read at rest (0) also kept REST s across passes (a press is
    -- seen within it). Only the held keys (1024 arguments) take it: a pad button or a key tap shorter than REST s
    -- fell between two reads (an L3 click opened no Camera/Lighting after f28782be). The pad bits (16 arguments),
    -- the menu keys (16) and the D-pad (4) read at each pass.
    local function kept(name,read,rest)
        local at,v,till=nil,nil,-math.huge
        self[name]=function()
            local n=pass()
            if n~=nil and n==at then return v end
            if n~=nil and clock()<till then at=n; return v end
            v=read()
            at=n
            if rest and n~=nil and v==0 then
                till=clock()+M.REST
                if not kept_said then
                    kept_said=true
                    if o.log then
                        o.log(("closet reads: held keys at rest kept %.2f s, read on the frame's thread (no "
                            ..'coroutine in the mod)'):format(M.REST))
                    end
                end
            else till=-math.huge end
            return v
        end
    end
    kept('pad_bits',function() return B.pad_bits and B.pad_bits() end)
    kept('held_keys',function() return B.held_keys and B.held_keys() end,true)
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
                a1,a2,a3,a4,a5,a6=levels()
                if a1==0 and a2==0 and a3==0 and a4==0 and a5==0 and a6==0 then
                    rest_till=now+M.REST
                    if not said then
                        said=true
                        if o.log then o.log(('closet reads: pad levels at rest kept %.2f s'):format(M.REST)) end
                    end
                elseif near(a1) and near(a2) and near(a3) and near(a4) and near(a5) and near(a6) then
                    rest_till=now+M.REST
                    if not drift_said then
                        drift_said=true
                        if o.log then
                            o.log(('closet reads: pad levels within %.2f of rest kept %.2f s'):format(
                                M.DRIFT,M.REST))
                        end
                    end
                else rest_till=-math.huge end
            end
            lv_at=n
        end
        return a1,a2,a3,a4,a5,a6
    end
    -- The wheel (130 arguments) and the arrow presses (290) after a read that found nothing (0 notches; 0 up and 0
    -- down) wait REST s before the next native call: the native part counts what comes meanwhile and hands it to that
    -- call. nil (not in front) is never kept. The left clicks (18 arguments) read at each call: page.lua's front
    -- check reads their nil or number at once.
    local wheel_till,press_till=-math.huge,-math.huge
    function self.mouse_wheel()
        if not B.mouse_wheel then return nil end
        local now=clock()
        if now<wheel_till then return 0 end
        local v=B.mouse_wheel()
        wheel_till=v==0 and now+M.REST or -math.huge
        return v
    end
    function self.nav_presses()
        if not B.nav_presses then return nil end
        local now=clock()
        if now<press_till then return 0,0 end
        local u,d=B.nav_presses()
        press_till=(u==0 and d==0) and now+M.REST or -math.huge
        return u,d
    end
    function self.left_clicks() if B.left_clicks then return B.left_clicks() end end
    return self
end

return M
