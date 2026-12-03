-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The staff tools' wiring (online/staff/): coop gm and coop staff, the answers said in the 250 ms loop (main/pass.lua
-- calls staff_tick) and staff_block, the Online page's staff block (main/input.lua lists it). The requests are native
-- (online/staff/staff.h, glue/realm.h). The teleport (G7) moves EVE through online.group's travel.place and checks
-- the answer's map against online.mmo's realm.
return {
uses={'online.group','online.mmo'},
exports={'staff_tick','staff_block'},
new=function(M)
local status=function() return M.link and M.link.status() end
local Loader=require('main.loader')
-- Late reads: online.group off (or no native part) moves nothing; online.mmo off reads map 0, which no answer has.
local travel,realm=Loader.get(M,'online.group','travel'),Loader.get(M,'online.mmo','realm')
local staff=require('online.staff.staff').new({
    ask=function(line)
        if not M.link then return false,'the staff tools need the native part' end
        return M.ask(line)()
    end,
    status=status,tell=M.tell,now=os.time,log=M.log,
    place=function(x,y,z,yaw)
        local t=travel()
        if not t then return false,'online.group is off' end
        return t.place(x,y,z,yaw)
    end,
    map=function()
        local r=realm()
        if not r then return 0,0 end
        local st=r.state()
        return st.region,st.channel
    end})
M.staff_tick=staff.tick
M.staff_block=staff.block
return require('online.staff.commands').new({staff=staff,status=status})
end,
}
