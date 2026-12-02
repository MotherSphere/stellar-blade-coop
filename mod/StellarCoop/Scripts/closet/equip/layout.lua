-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the layout of SB's detail panel (WB_DetailSelect) under our tiles (B32).
-- SB draws the panel's layout by EventNotification on it [V Ghidra 26123051: FUN_141db7710, SB's grid tile, queues
-- 'ShowDetail', 'HideDetail' or 'CollapseDetail', then 'UnEquipedDetail' (its second argument 0: an empty slot),
-- 'EquipedDetail' (sent at once through FUN_1422a71b0) or 'InfoDetail' (its fourth argument set), then 'Refresh'; the
-- queue runs FUN_1422b88b0, which finds the widget and calls EventNotification through FUN_1427e4c60].
-- The hook is on WB_DetailSelect's class (UE4SS hooks a function, every instance): an event counts only when its
-- context is the panel the page writes, compared by address (round 14 review). For that panel it keeps now, the
-- panel's last layout (SB's or ours); sb, SB's own last layout; touched, an event of SB's of any name after our last
-- send (its 'Refresh' or 'ShowDetail' may draw SB's layout again from SB's own data). B32 (game check of ffff77e3: the
-- console opened and closed over our Presets tile left SB's 'No equipped Earrings.'): the old state kept SB's last
-- layout name alone, from any WB_DetailSelect, and our tile sent its layout only while that name was
-- 'UnEquipedDetail'. Our own give-back at the focus loss left the panel in SB's empty layout with no record of it, so
-- an SB 'EquipedDetail' or 'InfoDetail' in between (on this panel or another) or a redraw by a 'Refresh' kept it there.
-- Now want(d, name) sends name whenever the panel's last layout is not name or SB touched the panel since our send:
-- every order of SB's events ends in ours. back(d) sends SB's own last layout when ours differs from it.
-- Each send logs once a name and cause (say); with coop closet debug on each hooked event and each send logs (name,
-- whose panel, the place o.where() names, the state) and each send the widgets the panel draws then (each TextBlock
-- with its text).
-- o: {log, say=fn(key, line) (once a key), register_hook (default RegisterHook), debug=fn -> bool, where=fn -> text,
--     changed=fn() (SB's event on the panel: the page writes it again), off=fn -> bool (coop off: the hook idles)}
-- Layout.new(o) -> {hook(d), want(d, name, cause) -> bool sent, back(d, cause) -> bool sent, stale(name) -> bool,
--     state() -> text, forget()}
local U=require('core.unreal')
local Layout={}
Layout.NAMES={UnEquipedDetail=true,EquipedDetail=true,InfoDetail=true}
Layout.ROOT='Overlay_Root' -- WB_DetailSelect's root, bound by name [V Ghidra FUN_141dc24b0, logic +0xb8].
Layout.CAP=80 -- Widgets a debug walk of the panel names at most.
local TEXT='/Script/UMG.TextBlock'

local function addr(x)
    local ok,a=pcall(U.address,x)
    return ok and a or nil
end
-- The panel's drawn widgets under Overlay_Root (debug): name, a TextBlock's text with it.
local function drawn(d)
    local out,cls={},U.find and U.find(TEXT)
    local function go(w,depth)
        w=U.valid(w)
        if not w or #out>=Layout.CAP or not w:IsVisible() then return end
        local name=U.text(w:GetFName()) or '?'
        if cls and w.IsA and w:IsA(cls) then name=name.."='"..tostring(U.text(w:GetText()) or '').."'" end
        out[#out+1]=name
        if depth>=6 then return end
        local n=0
        pcall(function() n=tonumber(w:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(w:GetChildAt(i),depth+1) end
    end
    local ok=pcall(function() go(d[Layout.ROOT] or d:GetWidgetFromName(FName(Layout.ROOT)),0) end)
    return ok and table.concat(out,', ') or 'not read'
end

function Layout.new(o)
    local log=o.log or function() end
    local say=o.say or function(_,line) log(line) end
    local debug=o.debug or function() return false end
    local where=o.where or function() return '?' end
    local s={at=nil,now=nil,sb=nil,ours=false,touched=false}
    local watch=nil -- nil: not tried this Lua load; true: hooked; else why not.
    local sending=false -- Our own EventNotification runs: the hook counts it as ours.
    local self={}
    function self.state()
        return ('now %s, sb %s, ours %s, touched %s'):format(tostring(s.now),tostring(s.sb),tostring(s.ours),
            tostring(s.touched))
    end
    local function event(ctx,text)
        if o.off and o.off() then return end
        local fine,name=pcall(function() return text:get():ToString() end)
        if not fine then return end
        local mine=s.at~=nil and addr(ctx)==s.at
        if debug() then
            log(('equip layout: %s %s on %s (at %s; %s)'):format(sending and 'our' or "SB's",tostring(name),
                mine and 'our panel' or 'another WB_DetailSelect '..tostring(addr(ctx)),where(),self.state()))
        end
        if not mine then return end
        if Layout.NAMES[name] then s.now=name end
        if sending then return end
        if Layout.NAMES[name] then s.sb,s.ours=name,false end
        s.touched=true
        if o.changed then o.changed() end
    end
    function self.hook(d)
        if not d then return end
        local a=addr(d)
        if a~=s.at then s.at,s.now,s.sb,s.ours,s.touched=a,nil,nil,false,false end -- Another panel: nothing known.
        if watch~=nil then return end
        local ok,err=pcall(function()
            local reg=assert(o.register_hook or RegisterHook,'no RegisterHook')
            local cls=assert(U.valid(d:GetClass()),'WB_DetailSelect has no class')
            local path=assert(U.text(cls:GetFullName()):match('^%S+%s+(.+)$'),'no class path')
            reg(path..':EventNotification',event)
        end)
        watch=ok or tostring(err)
        log(ok and "equip: SB's detail layouts watched (EventNotification on WB_DetailSelect) (B32)"
            or "equip: SB's detail layouts not watched: "..tostring(err))
    end
    local function send(d,name,cause)
        sending=true
        local fine,err=pcall(function() d:EventNotification(name) end)
        sending=false
        if fine then s.now,s.touched=name,false end
        say('layout '..name..' '..cause,cause..': '..name..' '..(fine and 'sent' or tostring(err)))
        if debug() then
            log(('equip layout: sent %s (%s, at %s; %s); the panel draws %s'):format(name,cause,where(),self.state(),
                drawn(d)))
        end
        return fine
    end
    -- true when the panel needs name sent (no engine call).
    function self.stale(name) return s.now~=name or s.touched end
    function self.want(d,name,cause)
        self.hook(d)
        if not self.stale(name) then return false end
        s.ours=s.ours or s.now~=name
        return send(d,name,cause)
    end
    function self.back(d,cause)
        self.hook(d)
        if not (s.ours and s.sb) then s.ours=false; return false end
        s.ours=false
        if s.now==s.sb then return false end
        return send(d,s.sb,cause)
    end
    -- The pause menu went: its panel's state is no longer known (the hook stays).
    function self.forget() s.at,s.now,s.sb,s.ours,s.touched=nil,nil,nil,false,false end
    return self
end

return Layout
