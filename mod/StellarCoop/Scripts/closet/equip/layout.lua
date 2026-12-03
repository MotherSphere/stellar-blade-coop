-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the layout of SB's detail panel (WB_DetailSelect) under our tiles and
-- rows (B32, B37). SB draws the panel's layout by EventNotification on it [V Ghidra 26123051: FUN_141db7710, SB's grid
-- tile, queues 'ShowDetail', 'HideDetail' or 'CollapseDetail', then 'UnEquipedDetail' (its second argument 0: an empty
-- slot), 'EquipedDetail' (sent at once through FUN_1422a71b0) or 'InfoDetail' (its fourth argument set, 0x141db7934),
-- then 'Refresh'; SBO_EquipInven_SetIndicator (FUN_141dce9a0), SB's list row, tests its second argument (the row worn,
-- 0x141dcec44): 'EquipedDetail' (0x141dcec98) with the hint type UnEquip for a worn row, 'InfoDetail' (0x141dcee35)
-- with Equip for a row not worn; the queue runs FUN_1422b88b0, which finds the widget and calls EventNotification
-- through FUN_1427e4c60]. B37 (game check of ffff77e3): our tiles took 'EquipedDetail' and drew SB's 'E Equipped'
-- badge. The badge is Blueprint data, not in the exe: it is found at run time from SB's own toggle. The widgets the
-- panel draws a Layout.LEARN s after our first send of each of the two layouts are read once a Lua load; one line names
-- those drawn under one and not the other (each TextBlock with its text).
-- The hook is on WB_DetailSelect's class (UE4SS hooks a function, every instance): an event counts only when its
-- context is the panel the page writes, compared by address (round 14 review). For that panel it keeps now, the
-- panel's last layout (SB's or ours); sb, SB's own last layout; touched, an event of SB's of any name after our last
-- send (its 'Refresh' or 'ShowDetail' may draw SB's layout again from SB's own data). B32 (game check of ffff77e3: the
-- console opened and closed over our Presets tile left SB's 'No equipped Earrings.'): the old state kept SB's last
-- layout name alone, from any WB_DetailSelect. Our tile sent its layout only while that name was
-- 'UnEquipedDetail'. Our own give-back at the focus loss left the panel in SB's empty layout with no record of it, so
-- an SB 'EquipedDetail' or 'InfoDetail' in between (on this panel or another) or a redraw by a 'Refresh' kept it there.
-- Now want(d, name) sends name whenever the panel's last layout is not name or SB touched the panel since our send
-- (a touch alone at most once a Layout.AGAIN s, so an event SB sent each frame costs no send a frame): every order of
-- SB's events ends in ours. back(d) sends SB's own last layout when ours differs from it.
-- Each send logs once a name and cause (say); with coop closet debug on each hooked event and each send logs (name,
-- whose panel, the place o.where() names, the state) and each send the widgets the panel draws then (each TextBlock
-- with its text).
-- o: {log, say=fn(key, line) (once a key), register_hook (default RegisterHook), debug=fn -> bool, where=fn -> text,
--     changed=fn() (SB's event on the panel: the page writes it again), off=fn -> bool (coop off: the hook idles),
--     clock=fn (default os.clock)}
-- Layout.new(o) -> {hook(d), want(d, name, cause, bug) -> bool sent, back(d, cause, bug) -> bool sent,
--     stale(name) -> bool, tick() (the page each frame: the toggle read when due), state() -> text, forget()}
-- cause names the place in the send's line, bug its tag ('B32').
local U=require('core.unreal')
local Layout={}
Layout.NAMES={UnEquipedDetail=true,EquipedDetail=true,InfoDetail=true}
Layout.ROOT='Overlay_Root' -- WB_DetailSelect's root, bound by name [V Ghidra FUN_141dc24b0, logic +0xb8].
Layout.CAP=80 -- Widgets a walk of the panel names at most.
Layout.AGAIN=0.5 -- s after our send before a touch of SB's alone (no layout name) sends ours again.
Layout.LEARN=0.1 -- s after our send at which the panel's drawn widgets are read for the toggle (B37).
Layout.TOGGLE={EquipedDetail=true,InfoDetail=true} -- The two layouts whose drawn widgets are compared (B37).
local TEXT='/Script/UMG.TextBlock'

local function addr(x)
    local ok,a=pcall(U.address,x)
    return ok and a or nil
end
-- The panel's drawn widgets under Overlay_Root: {[name]=label} (a TextBlock's label has its text), or nil.
local function drawn(d)
    local out,n_out,cls={},0,U.find and U.find(TEXT)
    local function go(w,depth)
        w=U.valid(w)
        if not w or n_out>=Layout.CAP or not w:IsVisible() then return end
        local name=U.text(w:GetFName()) or '?'
        n_out=n_out+1
        out[name]=cls and w.IsA and w:IsA(cls) and name.."='"..tostring(U.text(w:GetText()) or '').."'" or name
        if depth>=6 then return end
        local n=0
        pcall(function() n=tonumber(w:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(w:GetChildAt(i),depth+1) end
    end
    local ok=pcall(function() go(d[Layout.ROOT] or d:GetWidgetFromName(FName(Layout.ROOT)),0) end)
    return ok and out or nil
end
-- The labels of set's widgets not in but, sorted, or 'none'.
local function labels(set,but)
    local out={}
    for k,v in pairs(set or {}) do if not (but and but[k]) then out[#out+1]=v end end
    table.sort(out)
    return #out>0 and table.concat(out,', ') or 'none'
end
Layout.seen={} -- [layout] = drawn(d) a LEARN s after our first send of it this Lua load (B37); found: the line said.
-- B37 stars (game check of ffff77e3: the three stars of SB's last item on our tiles and Custom rows; open): SB's panel
-- filler writes two Blueprint variables of the panel by name, EnumRarity (the item's rarity byte) and the bool Equip
-- (the item worn), Text_Grade's text from the rarity's ESBItemRarityType name, then sends the panel 'Refresh' [V Ghidra
-- 26123051: FUN_141dc6b70 finds 'EnumRarity' (0x145c2b940, LEA at 0x141dc6d76) and 'Equip' (0x145c2b718, LEA at
-- 0x141dc6fb2) on the panel, writes Text_Grade (logic +0x198, bound by name in FUN_141dc24b0 at 0x141dc27db) through
-- FUN_1426339f0 at 0x141dc70bc, then 'Refresh' (DAT_146f52fb0) at once at 0x141dc713d]. Our layouts write none of
-- them, so the panel keeps SB's last item's. The stars' widget is Blueprint data: no exe value names one that draws
-- none. One line a cause (our tile or row kind) a Lua load names what the panel keeps, for the next game check.
-- B37 stars, round 2 (run34: 'the panel keeps SB's last item's EnumRarity 3, Equip true, Text_Grade 'Rare' not drawn';
-- the stars still drawn): ESBItemRarityType reads None 0, Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5 [V Ghidra
-- 26123051: its names table at 0x145e2bba0]. How the Blueprint draws the stars from EnumRarity is BP data, not in the
-- exe, so nothing hides them yet. With coop closet debug on, a Layout.LEARN s after the first send of a Lua load,
-- WB_DetailSelect's whole widget tree is dumped once (nested user widgets too, Layout.DUMP_CAP widgets at most,
-- Layout.DUMP_LINE a log line): each widget's depth, name, class and visibility, a text's text, an image's brush
-- resource. The next game run names the stars' widget from it.
Layout.DUMP_CAP=400
Layout.DUMP_LINE=25
function Layout.tree(d)
    local n=0
    local lines={}
    local function get(f)
        local ok,v=pcall(f)
        return ok and v or nil
    end
    local function go(w,depth)
        w=U.valid(w)
        if not w or n>=Layout.DUMP_CAP then return end
        n=n+1
        local text=get(function() return U.text(w:GetText()) end)
        local brush=get(function() return U.text(U.valid(w.Brush.ResourceObject):GetFName()) end)
        lines[#lines+1]=('%d %s %s v%s%s%s'):format(depth,get(function() return U.text(w:GetFName()) end) or '?',
            get(function() return U.text(w:GetClass():GetFName()) end) or '?',
            tostring(get(function() return w:GetVisibility() end) or '?'),text and (" '%s'"):format(text) or '',
            brush and ' brush '..brush or '')
        go(get(function() return U.valid(w.WidgetTree).RootWidget end),depth+1)
        for i=0,(tonumber(get(function() return w:GetChildrenCount() end)) or 0)-1 do
            go(get(function() return w:GetChildAt(i) end),depth+1)
        end
    end
    go(d,0)
    return lines
end
-- B37 stars, round 3 (run35 dump, debug on): SB draws its last item's three stars on WB_DetailSelect's Image 'grade'
-- (brush grade_3) in the Overlay 'OR_Grade' (with Grade_Bar and Text_Grade, both Hidden); the Arabic layout has
-- 'Grade_ar' in 'OR_Grade_Ar'. Both Overlays are Blueprint data: no exe string names them, while 'Text_Grade' is one
-- [V Ghidra 26123051: search_strings 'OR_Grade' and 'Grade_ar' find none; 'Text_Grade' at 0x145c2aab8].
-- Layout.stars(d, say) -> {OR_Grade, OR_Grade_Ar} found on panel d (each as d's property, else by one walk of d's own
-- tree), kept by d's address: a later call on the same panel reads no tree. closet/equip/list.lua's List.detail hides
-- them with SB's other detail lines on our tiles and rows; closet/equip/detail.lua gives each back when SB's own item
-- shows. say(line): one line a Lua load names how each was found (none while a panel has no tree to read).
-- Review of 3c50eee8 (closet/thumbs.lua's run35c note: IsValid passes on a reused pointer): the panel's and each
-- star's full names are kept when found. The first call after Layout.GAP s with none uses them only while each still
-- has its name (closet/thumbs.lua's same): a widget the engine put at a freed panel's address is read again, one line a
-- Lua load through say. The calls of an idle tile (one a List.QUIET s) and of each pass after a change read no name.
-- shortcut: the panel lives as long as its pause menu, so a freed one comes after the calls stopped. A panel freed and
-- replaced within Layout.GAP s of a call keeps the old stars: check at each call if a game log shows one.
Layout.STARS={'OR_Grade','OR_Grade_Ar'}
Layout.GAP=1 -- s: twice closet/equip/list.lua's List.QUIET.
Layout.clock=os.clock
local stars={} -- The last panel's stars; at: its address; full, names: its and their full names when found; used: s.
local function full(x) return U.text(x:GetFullName()) end
function Layout.stars(d,say)
    local a,now=addr(d),Layout.clock()
    local gap=now>=(stars.used or -math.huge)+Layout.GAP
    stars.used=now
    if a~=nil and a==stars.at then
        local live=not gap or full(d)==stars.full
        for i=1,live and #stars or 0 do
            local w=U.valid(stars[i])
            if not (w and (not gap or full(w)==stars.names[i])) then live=false; break end
        end
        if live then return stars end
        if gap and say and not Layout.reused_said then
            Layout.reused_said=true
            say("equip layout: SB's stars found again: the kept panel or a star is no longer the widget found there "..
                '(review of 3c50eee8)')
        end
    end
    local out,how,miss,left={at=a,full=full(d),names={},used=now},{},{},0
    for _,name in ipairs(Layout.STARS) do
        local ok,w=pcall(function() return U.valid(d[name]) end)
        if ok and w then out[#out+1]=w; how[#how+1]=name..' by property'
        else miss[name]=true; left=left+1 end
    end
    local n=0
    local function go(w)
        w=U.valid(w)
        if left==0 or not w or n>=Layout.DUMP_CAP then return end
        n=n+1
        local ok,name=pcall(function() return U.text(w:GetFName()) end)
        if ok and miss[name] then miss[name]=nil; left=left-1; out[#out+1]=w; how[#how+1]=name..' by a walk' end
        local c=0
        pcall(function() c=tonumber(w:GetChildrenCount()) or 0 end)
        for i=0,c-1 do go(w:GetChildAt(i)) end
    end
    if left>0 then pcall(function() go(U.valid(d.WidgetTree).RootWidget) end) end
    for _,name in ipairs(Layout.STARS) do if miss[name] then how[#how+1]=name..' not found' end end
    for i,w in ipairs(out) do out.names[i]=full(w) end
    stars=out
    if say and (n>0 or #out>0) and not Layout.stars_said then -- A panel with no tree read says nothing.
        Layout.stars_said=true
        say(("equip layout: SB's stars on WB_DetailSelect: %s (%d widgets walked), Hidden with SB's other detail "..
            'lines on ours (B37 stars)'):format(table.concat(how,', '),n))
    end
    return out
end
local function kept(d)
    local function read(f)
        local ok,v=pcall(f)
        return ok and tostring(v) or 'not read'
    end
    local ok,g=pcall(function() return U.valid(d.Text_Grade) end)
    g=ok and g or nil
    return ('EnumRarity %s, Equip %s, Text_Grade %s'):format(read(function() return d.EnumRarity end),
        read(function() return d.Equip end),g and ("'%s' %s"):format(read(function() return U.text(g:GetText()) end),
            read(function() return g:IsVisible() and 'drawn' or 'not drawn' end)) or 'none')
end

function Layout.new(o)
    local log=o.log or function() end
    local say=o.say or function(_,line) log(line) end
    local debug=o.debug or function() return false end
    local clock=o.clock or os.clock
    local where=o.where or function() return '?' end
    local s={at=nil,now=nil,sb=nil,ours=false,touched=false}
    local watch=nil -- nil: not tried this Lua load; true: hooked; else why not.
    local sending=false -- Our own EventNotification runs: the hook counts it as ours.
    local kept_said={} -- The causes whose B37 stars line was said.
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
        if a~=s.at then s.at,s.now,s.sb,s.ours,s.touched,s.learn=a,nil,nil,false,false,nil end -- Another panel.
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
    local function send(d,name,cause,bug)
        sending=true
        local fine,err=pcall(function() d:EventNotification(name) end)
        sending=false
        if fine then s.now,s.touched,s.sent_at=name,false,clock() end
        say('layout '..name..' '..cause,cause..': '..name..' '..(fine and 'sent' or tostring(err))..
            (bug and ' ('..bug..')' or ''))
        if debug() then
            log(('equip layout: sent %s (%s, at %s; %s); the panel draws %s'):format(name,cause,where(),self.state(),
                labels(drawn(d))))
        end
        if fine and Layout.TOGGLE[name] and not kept_said[cause] then
            kept_said[cause]=true
            log(("equip layout: %s: the panel keeps SB's last item's %s (B37 stars, open)"):format(cause,kept(d)))
        end
        if fine and Layout.TOGGLE[name] and not Layout.seen[name] then
            s.learn={name=name,d=d,at=clock()+Layout.LEARN}
        end
        if fine and debug() and not Layout.dumped then
            Layout.dumped=true
            s.dump={d=d,cause=cause,at=clock()+Layout.LEARN}
        end
        return fine
    end
    -- The B37 stars tree dump (coop closet debug), a Layout.LEARN s after the send that asked it.
    local function dump(x)
        local ok,lines=pcall(Layout.tree,x.d)
        if not ok then log('equip layout: WB_DetailSelect tree not read: '..tostring(lines)); return end
        local n=#lines
        log(("equip layout: WB_DetailSelect tree after %s's send, %d widget(s), %s (debug, B37 stars): depth name class "..
            "visibility 'text' brush"):format(x.cause,n,kept(x.d)))
        for i=1,n,Layout.DUMP_LINE do
            log(('equip layout: tree %d-%d: %s'):format(i,math.min(n,i+Layout.DUMP_LINE-1),
                table.concat(lines,'; ',i,math.min(n,i+Layout.DUMP_LINE-1))))
        end
    end
    function self.tick()
        local x=s.dump
        if x and clock()>=x.at then s.dump=nil; dump(x) end
        local l=s.learn
        if not l or clock()<l.at then return end
        s.learn=nil
        if s.now~=l.name or s.touched then return end -- SB drew since: read at a later send.
        Layout.seen[l.name]=drawn(l.d)
        local e,i=Layout.seen.EquipedDetail,Layout.seen.InfoDetail
        if e and i and not Layout.found then
            Layout.found=true
            log(("equip layout: drawn under 'EquipedDetail' alone: %s; under 'InfoDetail' alone: %s (B37: SB's "..
                'Equipped badge found by its toggle)'):format(labels(e,i),labels(i,e)))
        end
    end
    -- SB's last layout on the panel (a name of Layout.NAMES), or nil: none seen since the panel was hooked.
    function self.sb_layout() return s.sb end
    -- true when the panel needs name sent (no engine call).
    function self.stale(name)
        return s.now~=name or s.touched and clock()>=(s.sent_at or -math.huge)+Layout.AGAIN
    end
    function self.want(d,name,cause,bug)
        self.hook(d)
        if not self.stale(name) then return false end
        s.ours=s.ours or s.now~=name
        return send(d,name,cause,bug)
    end
    function self.back(d,cause,bug)
        self.hook(d)
        if not (s.ours and s.sb) then s.ours=false; return false end
        s.ours=false
        if s.now==s.sb then return false end
        return send(d,s.sb,cause,bug)
    end
    -- The pause menu went: its panel's state is no longer known (the hook stays). Round 20 review: Layout.stars' kept
    -- panel and stars go with it (no engine call).
    function self.forget()
        s.at,s.now,s.sb,s.ours,s.touched,s.learn,s.dump=nil,nil,nil,false,false,nil,nil
        stars={}
    end
    return self
end

return Layout
