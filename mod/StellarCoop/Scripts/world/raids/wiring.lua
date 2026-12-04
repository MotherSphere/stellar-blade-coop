-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The wiring of raid bosses (world/raids/): SP's raid lines fought for Beta Seeds through online.modes.sp's sp_raid
-- export (its ledger, its way out of SBO Xion and its arena trip). Without SP installed the page has no row, the kiosk
-- shows no hint and the flow writes nothing.
-- main/pass.lua ticks M.raid every 250 ms and asks M.raid_kiosk.hint for the menu's hint. main/keys.lua and
-- main/input.lua ask M.raid_kiosk.press before they open the normal menu. The page (ui/page.lua, export raid_page) is a
-- module page under MODES while SP has raid lines. coop raid is commands.lua's.
return {
uses={'online.modes.sp','online.group'},
exports={'raid','raid_page','raid_kiosk'},
new=function(M)
local print=M.print
local log=function(m) print('[StellarCoop][RAID] '..tostring(m)..'\n') end
local sp=require('main.loader').view(M,'sp_raid')
local me=require('core.where').me
-- This save's SteamID and co-op index from the status text, as online.modes.sp reads them; nil off a co-op save.
local function ids()
    local raw='\n'..(M.link and M.link.status() or '')
    return raw:match('\nmod=[^\r\n]* steamid=([1-9]%d*)'),raw:match('\nslot=coop index=(%d+)')
end
-- The raid notices in the raids words of ui/text/: near; paid and refund with the amount and the total. The flow's
-- back is the refund: the page's back is the boss's time until it is back.
local WORD={near='near',paid='paid',back='refund'}
local function tell(id,...)
    local args=table.pack(...)
    M.tell(function(t) return t.raids[WORD[id]]:format(table.unpack(args,1,args.n)) end)
end
M.raid=require('world.raids.raid').new({
    sp=sp,
    travel=function(world,x,y,z) return M.travel.spot(world,x,y,z) end,
    me=me,
    status=function() return M.link and M.link.status() end,
    ask=function(line) return M.ask(line)() end,
    off=function() return M.off end,
    slot=function() return M.coop_slot('coop raid') end,
    mode=function() return M.link and M.link.mode() end,
    -- Photo mode here. The native part refuses a spawn in a cutscene; SP's run start does the same.
    blocked=function() if M.photo_state()~='0' then return 'photo mode is on' end end,
    path=function()
        local id,index=ids()
        return M.folder and id and index and M.folder..'\\coop-raid-'..id..'-'..index..'.txt' or nil
    end,
    files=require('core.link').files,
    tell=tell,
    log=log,
    clock=os.clock,
    unix=os.time,
})
-- Opens the menu on the raid page, its cursor on the first row pick is true for; a refusal logged and said.
local function open(pick)
    local ok,why,shown,en=M.menu.toggle(nil,M.raid_page,pick)
    if why then M.report(ok,why); M.say(shown or why,en) end
end
-- SP installed with at least one raid line.
local function installed()
    local list=sp.list()
    return type(list)=='table' and #list>0
end
M.raid_page=require('world.raids.ui.page').new({
    installed=installed,
    list=function() return sp.list() end,
    points=function() return sp.points() end,
    keys=function(prefix) return sp.keys(prefix) end,
    state=M.raid.state,go=M.raid.go,leave=M.raid.leave,
    menu=function() -- The co-op menu's main page in place of this one.
        M.menu.close()
        local ok,why,shown,en=M.menu.toggle()
        if why then M.report(ok,why); M.say(shown or why,en) end
    end,
    clock=os.clock,unix=os.time,log=log,
})
M.raid_kiosk=require('world.raids.kiosk').new({
    me=me,
    installed=installed,
    under_way=function() return M.raid.state().phase~='idle' end,
    open=open,
})
return require('world.raids.commands').new({status=M.raid.status,list=function() return sp.list() end,
    keys=function(prefix) return sp.keys(prefix) end,go=M.raid.go,leave=M.raid.leave,me=me,unix=os.time})
end,
}
