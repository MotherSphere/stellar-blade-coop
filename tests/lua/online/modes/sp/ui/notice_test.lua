-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/ui/notice.lua over a fake kit and fake state: the open line in a solo run while hosting unlinked, its
-- count of the session's max_players (4 when the setting is missing). No line while idle. Nothing when linked, in a menu,
-- in photo mode (no world HUD), in a cutscene (game paused), as a guest or with no link. Nothing after a HUD error.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Notice=require('online.modes.sp.ui.notice')

local function fake(settings)
    local f={mode='host',linked=false,installed=true,off=false,phase='run',world=true,paused=false,shown={},groups={}}
    local kit={}
    function kit.add(name,place,build)
        local b={text=function() return {set=function(t) f.line=t end,color=function() end} end}
        f.place,f.view=place,build(b)
        f.groups[name]=true
    end
    function kit.view(name) return f.groups[name] and f.view or nil end
    function kit.show(name,on) f.shown[name]=on end
    function kit.paused() return f.paused end
    function kit.language() return 'en' end
    function kit.off() return false end
    f.notice=Notice.new({
        kit=function() return kit end,
        theme={text=0},
        settings=settings or {ui_language='english'},
        status=function() return {mode=f.mode,linked=f.linked} end,
        installed=function() return f.installed end,
        off=function() return f.off end,
        phase=function() return f.phase end,
        world=function() return f.world end,
        log=function(m) f.logged=m end,
    })
    return f
end

-- open_text_in_solo_run: the count's cap is the session's max_players, 4 without the setting.
local f=fake()
f.notice.tick()
assert(f.line=='SP host \u{B7} open to join (1/4)',tostring(f.line))
assert(f.shown.sp_notice==true)
assert(f.place.pivot.X==1,'right edge: pivot on the right')
assert(f.place.x+f.place.w==3840-96,'right edge: x+w')
f=fake({ui_language='english',max_players=3})
f.notice.tick()
assert(f.line=='SP host \u{B7} open to join (1/3)',tostring(f.line))

-- hidden_when_idle: an SBO host session with no SP run shows no line.
f=fake(); f.phase='idle'
f.notice.tick()
assert(f.shown.sp_notice==false and f.line==nil,tostring(f.line))

-- hidden_when_linked_or_menu
local function hidden(set)
    local g=fake(); set(g); g.notice.tick()
    assert(g.shown.sp_notice==false,'shown')
end
hidden(function(g) g.linked=true end)
hidden(function(g) g.linked=true; g.phase='idle' end)
hidden(function(g) g.paused=true end)  -- menu or cutscene: the game is paused
hidden(function(g) g.world=false end)  -- title screen or own photo mode
hidden(function(g) g.mode='guest' end)
hidden(function(g) g.mode='none' end)
hidden(function(g) g.phase='back' end)
hidden(function(g) g.installed=false end) -- an SBO host without Survival Protocol
hidden(function(g) g.off=true end)
-- coop off takes a shown line away.
f=fake(); f.notice.tick(); assert(f.shown.sp_notice==true)
f.off=true; f.notice.tick(); assert(f.shown.sp_notice==false)
-- It goes when the state changes.
f=fake(); f.notice.tick(); assert(f.shown.sp_notice==true)
f.linked=true; f.notice.tick(); assert(f.shown.sp_notice==false)
f.linked=false; f.notice.tick(); assert(f.shown.sp_notice==true)
-- Without a kit nothing is read.
local g=Notice.new({kit=function() return nil end,status=function() error('read') end})
g.tick()
-- A HUD error logs once and stops it.
g=fake(); g.notice=Notice.new({kit=function() error('boom') end,log=function(m) g.logged=m end})
g.notice.tick(); assert(g.logged and g.logged:find('boom')); g.logged=nil
g.notice.tick(); assert(not g.logged)
io.stdout:write('online.modes.sp ui notice_test ok\n')
