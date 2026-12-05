-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The wiring of Survival Protocol (online/modes/sp/): the relay (coop.lua) of SP's lines on mode line word sp and of
-- SBO's start on word spstart.
-- Ghosts, revive and shared enemies stay in online.partner, online.group and fight.enemies.
-- main/pass.lua ticks M.sp every 250 ms, also after coop off (the relay then writes link=down once).
-- The economy (economy/economy.lua) pays SP's runs in Beta Seeds and sells SP's rewards. The run (run/run.lua) ticks
-- after the bridge and runs the economy's payout while no trip is on.
-- The page (ui/page.lua, export sp_page) is a page on the SBO menu's Modes tab (main/ui.lua hands it over). Its first
-- row closes the SBO menu and opens SP's own menu.
-- SP's own menu (ui/menu.lua drawn by ui/menu_view.lua, export sp_menu): main/base.lua's open_screen hands it the keys
-- and pad words while it is open. The spots, the clerk, the page's first row and coop sp menu open it.
-- The spots (xion/spots.lua, export sp_spots): the cabinet and vending kiosk in SBO Xion open SP's menu on its
-- PROTOCOL or REWARDS tab (main/pass.lua shows their hint, main/keys.lua and main/input.lua take the press).
-- The world export (sp_world): SP's world tier lines and their pay through this save's ledger, for fight.tiers.
-- The raid export (sp_raid): SP's raid lines, the one ledger, the way out of SBO Xion and the arena trip, for
-- world.raids.
-- The waiting notice (ui/notice.lua) is a line on the screen's right edge in a solo run while we host with no one linked.
-- The party export (sp_party): the player count (a fake one from coop sp players), the run's phase and SP's wave file.
-- The SP clerk (xion/clerk.lua): a Xion guard at SBO Xion's vending kiosk whose choices open SP's menu on its
-- PROTOCOL or REWARDS tab or world.raids' page (its raid_page export) on its raid rows. Ticked after SP's relay, after
-- coop off too.
-- SP's own scripts (legacy/, loaded by legacy/host.lua in an env of their own) with SP's state and media in
-- Mods\RoguelikeMode: the frame export (sp_frame) runs their timer queue from main/frame.lua, then SP's menu's tick.
-- Their hooks, keys and timers pause at coop off and while this module is off. Nothing loads while UE4SS also runs the
-- installed SP.
return {
uses={'online.modes.nightop','online.lobby','world.raids'},
exports={'sp','sp_page','sp_spots','sp_world','sp_raid','sp_party','sp_frame','sp_menu'},
new=function(M)
local print=M.print
local log=function(m) print('[StellarCoop][SP] '..tostring(m)..'\n') end
-- The SBO lobby (online.lobby's sbo export): its active() is true while the session record is not closed. nil while
-- that module is off or has no Steam link: no record then.
local lobby=require('main.loader').get(M,'online.lobby','sbo')
local sp_folder=M.folder and M.folder..'\\..\\RoguelikeMode'
local run -- Made after the economy, which asks it whether a trip is on.
local economy=require('online.modes.sp.economy.economy').new({
    status=function() return M.link and M.link.status() end,
    -- Night Operation's wallet; nil while that module is off: no Beta Seeds are paid or spent.
    seeds=require('main.loader').get(M,'online.modes.nightop','seeds'),
    files=require('core.link').files,
    folder=M.folder,
    sp_folder=sp_folder,
    lobby=function()
        local s=lobby()
        return s~=nil and s.active()
    end,
    trip=function() return run~=nil and run.state().phase~='idle' end,
    tell=M.tell,
    log=log,
    clock=os.clock,
})
-- coop sp start <tier> and coop sp back: SP's run from the co-op save through the native part's sprun words. Its tick
-- runs the economy's payout only while no trip is on.
run=require('online.modes.sp.run.run').new({
    status=function() return M.link and M.link.status() end,
    ask=function(line) return M.ask(line)() end,
    slot=M.coop_slot,
    mode=function() return M.link and M.link.mode() end,
    off=function() return M.off end,
    me=require('core.where').me,
    economy=economy,
    log=log,
    clock=os.clock,
})
-- The waiting notice on the screen's right edge (ui/notice.lua): ticked with the relay below; its group joins the kit at
-- the first tick (M.kit exists once main/ui.lua has run).
local notice=require('online.modes.sp.ui.notice').new({
    kit=function() return M.kit end,
    theme=require('ui.kit.kit').THEME,
    settings=M.settings or {},
    status=function() return M.sp.status end,
    installed=economy.installed,
    off=function() return M.off==true end,
    phase=function() return run.state().phase end,
    world=function() return M.hud_shown==true end,
    log=log,
})
-- The relay: SP's lines through SP's sbo-link-out.txt and our coop-sp-link-in.txt; coop sp start's role (solo or
-- host) and the host's start sent to the guest.
M.sp=require('online.modes.sp.coop').new({
    link=M.link,
    files=require('core.link').files,
    folder=M.folder,
    sp_folder=sp_folder,
    run=run,
    off=function() return M.off end,
    settings=M.settings,
    log=log,
    tell=M.tell, -- coop sp start's pair-only refusal on screen.
    after=function() run.tick(); notice.tick() end,
    after_off=notice.tick, -- The pass after coop off skips after(): the line must still go.
    installed=economy.installed, -- Without SP its two files are neither read nor written.
})
-- The SBO lobby's B screen shows its Survival Protocol row only while this is true (online/lobby/wiring.lua).
M.sp.installed=economy.installed
-- SP's own scripts (legacy/host.lua's result, started below): the menu reads their env (nil while they are not loaded).
local legacy
-- online.modes.sp's copy of main/ui.lua's cutscene() for the SBO menu.
-- A cutscene: the native part's theater state, or EVE held by a level sequence; read in pcall.
local U,UE=require('core.unreal'),require('UEHelpers')
local function cutscene()
    local ok,yes=pcall(function()
        local theater=(M.link.status() or ''):match('theater=(%S+)')
        if theater and theater~='none' and theater~='fault' then return true end
        local eve=U.her(UE.GetPlayer())
        return eve~=nil and eve:IsAttachedToLevelSequenceWithoutPlayable()==true
    end)
    return ok and yes==true
end
-- SP's own menu: its view and kit group are made at its first tick once M.kit exists (main/ui.lua has run), never at an
-- open. Its rows run the coop sp words through M.run.
local menu=require('online.modes.sp.ui.menu').new({
    kit=function() return M.kit end,
    view=function(kit) return require('online.modes.sp.ui.menu_view').new({kit=kit,log=log,sp_folder=sp_folder}) end,
    words=M.words,
    list=economy.list,
    state=run.state,
    mode=function() return M.link and M.link.mode() end,
    who=function() return M.settings and M.settings.who_can_join end,
    run=function(...) return M.run(...) end,
    legacy=function() return legacy and legacy.env end,
    world=function() return M.hud_shown==true end,
    photo=function() return M.photo_state()~='0' end,
    cutscene=cutscene,
    clock=os.clock,
    log=log,
})
M.sp_menu=menu
-- An open of SP's menu on tab ('protocol', 'rewards'...); a refusal logged and said as F5's.
local function open_menu(tab)
    local ok,why,shown=menu.open(tab)
    if why then M.report(ok,why); M.say(shown or why,why) end
    return ok,why
end
-- The page's open: SP's menu opens once the SBO menu has closed and given the input back (its give-back comes 0.15 s
-- after its close), within 1 s; after that it opens or says why.
local due
-- SP's page: its rows run the coop sp words through M.run (the console's checks and log line). Its first row closes the
-- SBO menu and opens SP's menu on PROTOCOL.
M.sp_page=require('online.modes.sp.ui.page').new({
    close=function() M.menu.close() end,
    open=function() due=os.clock()+1; return true end,
    installed=economy.installed,
    list=economy.list,
    state=run.state,
    mode=function() return M.link and M.link.mode() end,
    who=function() return M.settings and M.settings.who_can_join end,
    run=function(...) return M.run(...) end,
    clock=os.clock,
})
-- SP's spots in SBO Xion: SP's menu, on PROTOCOL at the cabinet and on REWARDS at the vending kiosk.
M.sp_spots=require('online.modes.sp.xion.spots').new({
    me=require('core.where').me,
    installed=economy.installed,
    open=function(_,name) open_menu(name=='cabinet' and 'protocol' or 'rewards') end,
})
-- fight.tiers' view: installed() as SP's row; lines() the world tier lines or nil and why; tiers() SP's tier lines (the
-- highest open one picks the boss lines); pay(key, amount) a wt-<n> batch through the ledger, refused while busy() (an
-- SP trip or Night Operation's busy why).
M.sp_world={installed=economy.installed,lines=economy.world,tiers=economy.tiers,pay=economy.world_pay,
    busy=economy.busy}
-- world.raids' view: list() SP's raid lines or nil and why; points() the wallet or nil and why; keys(prefix) the
-- ledger lines of that key prefix; pay and spend(key, amount) through the one ledger (a key already done gives the
-- total and already paid or bought); busy() as sp_world's; leave_xion() and left() the way out of SBO Xion (left() also
-- true once an arena trip ended; false and why after a leave that failed); arena(tier)
-- SP's raid trip: its run id, or nil and why; result(run id) SP's kind=raid result of that run or nil.
M.sp_raid={list=economy.raids,points=economy.points,keys=economy.ledger_keys,pay=economy.raid_pay,
    spend=economy.raid_spend,busy=economy.busy,leave_xion=run.leave,left=run.left,
    arena=function(tier)
        local ok,why,id=run.start(tier,'solo','raid')
        if not ok then return nil,why end
        return id,why
    end,
    result=economy.raid_result}
-- The party's view (online.group reads it): n() the players, in_run() true while the run's phase is run, wave() SP's
-- sbo-wave.txt as {run, wave, seq, state, down} or nil, party() our party id while in a run (FNV-1a 32 of the run id
-- its players share, as a member's vitals carry hers: core/link.lua's party), else 0, all_down(on) online.group's
-- all-down on the host (the head's fail=alldown), revived() online.group's teammate revive of us (the head's rev=<k>).
M.sp_party={n=M.sp.n,in_run=function() return run.state().phase=='run' end,wave=M.sp.wave,party=run.party,
    all_down=M.sp.all_down,revived=M.sp.revived}
-- The SP clerk, logging [SP] lines: each 250 ms after the relay's pass (main/pass.lua ticks M.sp), after coop off too.
local Clerk=require('online.modes.sp.xion.clerk')
local raid_page=require('main.loader').get(M,'world.raids','raid_page')
local open=function(page,rows)
    local ok,why,shown,en=M.menu.toggle(nil,page,function(row) return row.id~=nil and row.id:match(rows)~=nil end)
    if why then M.report(ok,why); M.say(shown or why,en) end
end
local clerk=Clerk.new({
    game=Clerk.game(log),
    watcher=require('core.picks').watcher({log=log,paused=function() return M.kit~=nil and M.kit.paused(true) end}),
    log=log,
    status=function() return M.link and M.link.status() end,
    ask=function(line) return M.ask(line)() end,
    me=require('core.where').me,
    installed=economy.installed,
    words=M.words,
    -- The spots' rows (xion/spots.lua) and the raid kiosk's (world/raids/kiosk.lua's raid rows).
    open=function(kind)
        if kind=='raid' then
            local page=raid_page()
            if not page then return log('clerk: raid page: world.raids is off until the mod reloads') end
            return open(page,'^raid%d')
        end
        open_menu(kind=='sp' and 'protocol' or 'rewards')
    end,
    paused=function() return M.kit~=nil and M.kit.paused(true) end,
    off=function() return M.off end,
    clock=os.clock,
})
local relay_tick=M.sp.tick
M.sp.tick=function()
    local ok,e=pcall(relay_tick) -- The clerk ticks even when the relay raises; the error still reaches M.guarded.
    clerk.tick()
    -- coop off: SP's menu stops here, as main/frame.lua no longer runs M.sp_frame then.
    if M.off==true then pcall(menu.stop) end
    if not ok then error(e,0) end
end
-- SP's own scripts, after the clerk: their hooks and timers stop at coop off or with this module off.
legacy=require('online.modes.sp.legacy.host').start({folder=M.folder,log=log,
    off=function() return M.off==true or M.off_modules['online.modes.sp']~=nil end})
-- SP's menu each frame (not after coop off: M.sp.tick stops it then); the page's open once the SBO menu gave the input
-- back.
local function menu_tick()
    local now=os.clock()
    if due and (now>=due or not M.menu.is_open() and not (M.kit and M.kit.holding())) then
        due=nil
        open_menu('protocol')
    end
    menu.tick(now)
end
local said -- The menu's last error, logged once until another one.
M.sp_frame=function()
    local ok,e=pcall(legacy.frame)
    local done,why=pcall(menu_tick) -- A menu error is logged here and never stops SP's loops.
    if not done and why~=said then log('sp menu: '..tostring(why)) end
    said=not done and why or nil
    if not ok then error(e,0) end
end
return require('online.modes.sp.commands').new({sp=M.sp,economy=economy,run=run,clerk=clerk,menu=menu})
end,
}
