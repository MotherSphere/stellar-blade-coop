-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's waiting notice: one line on the right edge of the screen, a kit group of its own.
-- Only in a solo run while we host with no one linked: "open to join (1/<max_players>)", the session's size from the
-- max_players setting (4 when missing). No line while idle: an SBO host session with no run shows none. Hidden when
-- linked, as a guest, in the run's other phases, with the game paused (its menus, a cutscene) and out of a world or in
-- our own photo mode (main/pass.lua's hud_shown). The group is added at the first tick that has the kit
-- (the kit builds its root again once). The first error logs and turns the line off for this Lua load.
local T=require('ui.text')
local Notice={}
local SIDE,TOP,W,H=96,60,1000,60 -- Kit layout units (3840 wide): in from the right edge, down from the top.
local RIGHT={X=1,Y=0.5}
-- The line's key in the words (w.sp.notice), or nil for no line. st: the SP link's status ({mode, linked}); installed:
-- false when Survival Protocol is not installed (link mode 'host' is true for any SBO host).
function Notice.which(st,phase,installed)
    if not installed or st.mode~='host' or st.linked then return nil end
    if phase=='run' then return 'open' end
end
-- o: kit() (the UI kit or nil), theme (ui.kit.kit's THEME), settings (ui_language, max_players), status() (the SP relay's status),
-- installed() (true while SP is installed), off() (true after coop off: no line), phase() (the run's phase), world() (true while our HUD may show), log(line).
function Notice.new(o)
    local self={}
    local added,failed,line,shown,drawn=false,false,nil,nil,nil -- drawn: the view that has the line.
    local function step()
        local kit=o.kit()
        if not kit then return end
        if not added then
            added=true
            kit.add('sp_notice',{x=3840-SIDE-W,y=TOP,w=W,h=H,pivot={X=1,Y=0}},function(b)
                return {line=b.text(W,H/2,'','body',o.theme.text,RIGHT)}
            end)
        end
        local key=not o.off() and o.world() and not kit.paused() and Notice.which(o.status(),o.phase(),o.installed()) or nil
        if shown~=(key~=nil) then shown=key~=nil; kit.show('sp_notice',shown) end
        local view=key and kit.view('sp_notice')
        if not view then return end
        local w=T.pick(kit.language(),o.settings.ui_language)
        local text=w.sp.notice[key]:format(1,tonumber(o.settings.max_players) or 4)
        -- A rebuilt root gives a new view: its line is empty.
        if text~=line or view~=drawn then line,drawn=text,view; view.line.set(text) end
    end
    -- Every 250 ms (main/pass.lua's SP tick).
    function self.tick()
        if failed then return end
        local ok,e=pcall(step)
        if not ok then failed=true; o.log('STOP: notice: '..tostring(e)) end
    end
    return self
end
return Notice
