-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/ui/page.lua: the world tiers page (export tiers_page), a page on the SBO menu's Modes tab
-- (ui/kit/model.lua says its shape). Its title is nil while SP has no SBO mode installed: no row then. Rows: this
-- save's setting (Select turns it over), the state (on, held or off; Select says why) and the seeds of the open kills
-- (Select pays them now).
-- Words: the tiers table of ui/text/.
local Page={}
-- o: installed() (true with SP's SBO mode), state() (fight/tiers/tiers.lua's: want, why, native, held, save, open),
-- set(on) and pay() (its own: ok and why).
function Page.new(o)
    local self={}
    function self.title(w) if o.installed()==true then return w.tiers.title end end
    function self.rows(w)
        local t,s=w.tiers,o.state()
        local state=s.native=='held' and t.held or s.native=='on' and t.active or t.off
        return {
            {id='save',label=t.save,value=s.save and t.on or t.off,select=function()
                local ok,why=o.set(not s.save)
                if not ok then return false,why end
                return true,s.save and t.now_off or t.now_on
            end},
            {id='state',label=t.state,value=state,select=function()
                if s.native=='held' then return false,s.held end
                if s.native=='on' then return true,t.active end
                return false,s.why
            end},
            {id='pay',label=t.pay,value=t.seeds:format(s.open or 0),select=function()
                local paid,why=o.pay()
                if not paid then return false,why end
                return true,t.seeds:format(paid)
            end},
        }
    end
    return self
end
return Page
