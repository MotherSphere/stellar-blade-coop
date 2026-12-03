-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Xion lift's logic, free of Unreal (the engine calls are o.engine's: world/xionlift/engine.lua, a fake in the
-- tests). A second lift, ours, between SB's Xion (E04, its top end) and SBO Xion (world/maps/sboxion, its bottom end),
-- built at run time from SB's own desert cabin. SB's own Great Desert lift is never touched or played. Nothing is
-- written into SB's files, levels or save: the two ends live in the mod's record (world/xionlift/spot.lua).
-- coop lift place: the end of the map EVE is in, where she stands, facing where she looks; refused off a co-op save,
-- off those two maps, to a guest of an online session, in a cutscene, in photo mode, during a warp, off the ground and
-- near any of SB's zone triggers (its lifts' and its story's). coop lift remove: that end gone.
-- Each 250 ms pass (tick): the cabin of this map's end spawned within NEAR of EVE, one piece a pass, removed past FAR,
-- removed while a cutscene plays, spawned only on a co-op save. A map change drops the handles (the actors went with
-- the world). One that is not the lift's own ends a ride with her input back. The actors' paths are kept in a store,
-- so the next Lua load sweeps what this one left.
-- The press (menu_key, or coop lift ride): in reach of the cabin, with the other end placed, no cutscene, warp, photo
-- mode or bike, and going down SBO Xion's own checks passed (M.sboxion.can_enter). Down: her move input held, the
-- gate drops, the cabin goes down, SB's sounds at SB's times, SB's black, then M.sboxion.enter_at(the bottom end):
-- SB's map change into SBO Xion. There the bottom cabin is spawned at once with the gate down, which rises. Up: the
-- same, then M.sboxion.leave(), SB's reload of the co-op save; in E04 under SB's black the top cabin is spawned, EVE
-- put on its floor and the gate rises. A refusal, or no map change in time, brings the cabin back with a notice.
-- Each frame (frame): the ride's motion and its steps on the game's clock, so photo mode pauses it.
local D=require('world.xionlift.data')
local S=require('world.xionlift.spot')
local L={}
local PIECES={'body','door','cable'}
-- A point turned by yaw in X and Y.
local function turn(x,y,yaw)
    local c,s=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
    return x*c-y*s,x*s+y*c
end
-- The lift's root from an end's record: her feet + FLOOR, her yaw.
function L.root(p) return {X=p.at.X,Y=p.at.Y,Z=p.at.Z-p.half+D.FLOOR,yaw=p.yaw} end
-- Where each piece stands with the cabin dz below its root: {at={X,Y,Z}, yaw=}.
function L.where(root,dz)
    local function at(o)
        local x,y=turn(o.X,o.Y,root.yaw)
        return {X=root.X+x,Y=root.Y+y,Z=root.Z+o.Z+dz}
    end
    return {body={at=at({X=0,Y=0,Z=0}),yaw=root.yaw},door={at=at(D.DOOR_AT),yaw=root.yaw},
        cable={at=at(D.CABLE_AT),yaw=root.yaw+D.CABLE_YAW}}
end
-- A value of keys ({{t,v},...}) at t: the first before them, the last after, linear between.
function L.at(keys,t)
    if t<=keys[1][1] then return keys[1][2] end
    for k=2,#keys do
        local a,b=keys[k-1],keys[k]
        if t<=b[1] then return a[2]+(b[2]-a[2])*(t-a[1])/(b[1]-a[1]) end
    end
    return keys[#keys][2]
end
-- Whether EVE's actor at is in reach of the cabin at root.
function L.reach(root,at)
    local x,y=turn(at.X-root.X,at.Y-root.Y,-root.yaw)
    local z=at.Z-(root.Z-D.FLOOR)
    return math.abs(x)<=D.REACH and math.abs(y)<=D.REACH and z>=0 and z<=D.RISE
end
-- The first zone trigger ({alias, at, yaw, ext}) the cabin's footprint at root meets, or nil.
function L.trigger(root,triggers)
    local floor=root.Z-D.FLOOR
    for _,t in ipairs(triggers) do
        local x,y=turn(root.X-t.at.X,root.Y-t.at.Y,-t.yaw)
        local dx,dy=math.max(0,math.abs(x)-t.ext.X),math.max(0,math.abs(y)-t.ext.Y)
        local apart=math.sqrt(dx*dx+dy*dy)
        if apart<D.FOOTPRINT and floor<=t.at.Z+t.ext.Z and floor+D.TALL>=t.at.Z-t.ext.Z then return t end
    end
end
-- A sound list's entries due between two times.
local function due(list,from,to)
    local out={}
    for _,s in ipairs(list) do if s[1]>from and s[1]<=to then out[#out+1]=s[2] end end
    return out
end
local function place(at) return string.format('(%.0f, %.0f, %.0f)',at.X,at.Y,at.Z) end

-- o: log(m), status() the native status text, me() core/where.lua's {at, map} or nil, slot(what) the co-op save check
-- (ok, why), mode() the link's mode ('none', 'host', 'guest' or nil), photo() main/base.lua's photo_state, busy() why
-- EVE cannot ride now (the bike) or nil, read(name) and write(name, text) of the mod's files, store (core/link.lua's,
-- for the actors' paths), sboxion() M.sboxion as read now (nil or a stub when off), say(key) a notice of T.lift[key] in
-- the menu's language, engine (world/xionlift/engine.lua).
function L.new(o)
    local log,e=o.log,o.engine
    local self={}
    local key,ends=nil,{} -- The record's file and its two ends.
    local map=nil -- The map of the last pass.
    local cab=nil -- {which, root, parts={body=,door=,cable=}, dz, gate, failed}
    local ride=nil -- {kind='down'|'up'|'arrive'|'back', t0, last, ...}
    local pending=nil -- {to='bottom'|'top', due=os.clock deadline}, then {to, landed=os.clock deadline, black}
    local holding={} -- The controllers' paths of her holds, kept in the store with the actors' paths.
    local left={} -- The holds an earlier Lua load left, given back at the first pass.
    local function line(name) return o.status():match(' '..name..'=(%S+)') end
    -- The cutscene or talk SB plays now, or nil (status.inc's theater word, read as world/maps/sboxion/recover.lua does).
    local function cutscene()
        local theater=line('theater')
        if theater and theater~='none' and theater~='fault' then return theater end
    end
    -- Why the game cannot take the lift now, or nil.
    local function blocked()
        if cutscene() then return 'a cutscene plays ('..cutscene()..')' end
        if line('warp')=='busy' then return 'a warp is under way' end
        if o.photo and o.photo()~='0' then return 'photo mode is on' end
    end
    local function which_of(m) return m==D.TOP_MAP and 'top' or m==D.BOTTOM_MAP and 'bottom' or nil end
    local function keep_paths()
        if not o.store then return end
        local paths={}
        for _,name in ipairs(PIECES) do
            local h=cab and cab.parts[name]
            if h then paths[#paths+1]=e.path(h) end
        end
        for _,path in ipairs(holding) do paths[#paths+1]='hold='..path end
        if #paths>0 then pcall(o.store.save,table.concat(paths,' ')) else pcall(o.store.clear) end
    end
    local function remove_cab()
        if not cab then return end
        for _,name in ipairs(PIECES) do
            local h=cab.parts[name]
            if h then
                local ok,why=pcall(e.remove,h)
                if not ok then log('lift: removal of the '..name..' failed: '..tostring(why)) end
            end
        end
        cab=nil
        keep_paths()
    end
    -- The record read again when its key changed (another save, a load).
    local function load()
        local k=S.key(o.status())
        if k==key then return end
        key,ends=k,{}
        if not k then return end
        local refused
        ends,refused=S.read(o.read(k))
        for _,r in ipairs(refused) do log('lift: '..k..' line '..r.n..' refused: '..r.why) end
    end
    local function save()
        local ok,why=o.write(key,S.text(ends))
        if not ok then log('lift: cannot write '..key..': kept in memory this game run ('..tostring(why)..')') end
    end
    -- Spawns the next missing piece of this map's cabin (all of them when all is set); false after a failure.
    local function spawn(all)
        for _,name in ipairs(PIECES) do
            if not cab.parts[name] then
                local w=L.where(cab.root,cab.dz)[name]
                local ok,h=pcall(e.spawn,name,w.at,w.yaw)
                if not ok then
                    log('lift: spawn of the '..name..' failed: '..tostring(h))
                    local root=cab.root
                    remove_cab()
                    cab={which=nil,root=root,parts={},failed=true}
                    return false
                end
                cab.parts[name]=h
                if name=='door' and cab.gate~=0 then pcall(e.gate,h,cab.gate) end
                keep_paths()
                if not all then return true end
            end
        end
        return true
    end
    local function whole() return cab and cab.parts.body and cab.parts.door and cab.parts.cable and true end
    -- The cabin of the end which on this map, made now with the gate down (an arrival), or nil and why.
    local function arrival_cab(which)
        remove_cab()
        local p=ends[which]
        if not (p and p.map==map) then return nil,'no '..which..' end on this map' end
        cab={which=which,root=L.root(p),parts={},dz=0,gate=D.GATE_DROP[#D.GATE_DROP][2]}
        if not spawn(true) then return nil,'the cabin could not be made' end
        return true
    end
    local function hold(on)
        local ok,why=pcall(e.hold,on)
        if not ok then log('lift: move input '..(on and 'hold' or 'release')..' failed: '..tostring(why)) end
        if not on then holding={} elseif ok and why then holding[#holding+1]=why end
        keep_paths()
    end
    -- why logged; the notice key said: 'failed' (the lift went back) unless given ('arrival').
    local function fail(why,key)
        log('lift: '..why)
        if o.say then o.say(key or 'failed') end
    end
    -- The cabin moved to dz and its gate to gate, only when they changed.
    local function show(dz,gate)
        if not whole() then return end
        if dz~=cab.dz then
            cab.dz=dz
            local w=L.where(cab.root,dz)
            for _,name in ipairs(PIECES) do e.place(cab.parts[name],w[name].at,w[name].yaw) end
        end
        if gate~=cab.gate then cab.gate=gate; e.gate(cab.parts.door,gate) end
    end
    -- The way back after a refusal: the cabin back to its root, then the gate up, then her input.
    local function back(why)
        fail(why)
        ride={kind='back',t0=e.time(),last=0,dz0=cab and cab.dz or 0,gate0=cab and cab.gate or 0}
    end
    local function start(kind,extra)
        ride={kind=kind,t0=e.time(),last=-1}
        for k,v in pairs(extra or {}) do ride[k]=v end
    end

    -- Each 250 ms pass.
    function self.tick()
        for _,path in ipairs(left) do
            local ok,why=pcall(e.unhold,path)
            log('lift: the move input hold of an earlier Lua load: '
                ..(ok and (why and 'given back' or 'its controller is gone') or 'not given back: '..tostring(why)))
        end
        left={}
        load()
        local m=o.me()
        if not m then return end
        if m.map~=map then
            map,cab=m.map,nil -- The actors went with the old world.
            keep_paths()
            if pending then
                ride=nil
                if which_of(map)~=pending.to then
                    log('lift: the map change put EVE on '..map..': no '..pending.to..' arrival')
                    pending=nil
                    hold(false)
                    return
                end
                -- The status's slot line can lag SB's map change (no record key, no ends): the arrival waits for it up
                -- to TOP_BLACK s, the top one under SB's black.
                pending={to=pending.to,landed=os.clock()+D.TOP_BLACK}
                if pending.to=='top' then pending.black=pcall(e.black,D.TOP_BLACK,0,1) end
            elseif ride then -- Not the lift's map change (SB's fast travel, a death, a warp): the ride ends there.
                log('lift: the map changed to '..map..' during the ride: the ride stops')
                ride=nil
                hold(false)
            end
        end
        if pending and pending.landed then
            if not key and os.clock()<=pending.landed then return end
            local to,black=pending.to,pending.black
            pending=nil
            if not key then return fail('no '..to..' cabin at the arrival: no co-op save read','arrival') end
            if to=='bottom' then
                local ok,why=arrival_cab('bottom')
                if not ok then return fail('no bottom cabin at the arrival: '..why,'arrival') end
                hold(true)
                start('arrive',{wait=D.ARRIVE_WAIT})
                log('lift: arrived in SBO Xion at '..place(m.at))
            else
                local ok,why=arrival_cab('top')
                if not ok then return fail('no top cabin at the arrival: '..why,'arrival') end
                local p=ends.top
                local put,said=pcall(e.put,p.at,p.yaw)
                if not put or said==false then
                    fail('the game refused the put at the top cabin'..(put and '' or ': '..tostring(said)),'arrival')
                else
                    hold(true)
                    log('lift: arrived in Xion at '..place(p.at)..(black and '' or ' (no black)'))
                end
                start('arrive',{wait=D.TOP_BLACK}) -- The gate rises even when she stands elsewhere.
            end
            return
        end
        if pending and os.clock()>pending.due then
            local to=pending.to
            pending=nil
            ride=nil
            if to=='bottom' then back('SBO Xion refused: no map change in '..D.WARP_WAIT..' s')
            else back('the way out reloaded nothing in '..D.RELOAD_WAIT..' s') end
            return
        end
        if ride then return end
        local which=which_of(map)
        local p=which and ends[which]
        local ok=p and p.map==map and o.slot('coop lift')
        if not ok or cutscene() then
            remove_cab() -- No end here, off a co-op save, or a cutscene: no cabin.
            return
        end
        local root=L.root(p)
        local far=math.sqrt((m.at.X-root.X)^2+(m.at.Y-root.Y)^2+(m.at.Z-root.Z)^2)
        if cab and (cab.root.X~=root.X or cab.root.Y~=root.Y or cab.root.Z~=root.Z or cab.root.yaw~=root.yaw) then
            remove_cab()
        end
        if far>D.FAR then remove_cab(); return end
        if cab and cab.failed then return end -- After a failure: again once she went past FAR.
        if far>D.NEAR and not cab then return end
        if not cab then cab={which=which,root=root,parts={},dz=0,gate=0} end
        for _,name in ipairs(PIECES) do
            local h=cab.parts[name]
            if h and not e.alive(h) then cab.parts[name]=nil end
        end
        spawn(false)
    end
    local step
    -- Each frame: the ride's motion and steps. A step that raises ends the ride where it is, her input given back.
    function self.frame()
        if not ride then return end
        local now=e.time()
        if not now then return end
        local kind=ride.kind
        local ok,why=pcall(step,now)
        if not ok then
            log('lift: the ride stopped at '..kind..': '..tostring(why))
            ride,pending=nil,nil
            hold(false)
        end
    end
    step=function(now)
        local t=now-ride.t0
        local last=ride.last
        ride.last=t
        local kind=ride.kind
        if kind=='down' or kind=='up' then
            if ride.waiting then return end
            local sign=kind=='down' and 1 or -1
            show(sign*L.at(D.CAB_DOWN,t),L.at(D.GATE_DROP,t))
            for _,s in ipairs(due(kind=='down' and D.DOWN_SOUNDS or D.UP_SOUNDS,last,t)) do
                local played,why=pcall(e.sound,s)
                if not played then log('lift: sound '..s..' did not play: '..tostring(why)) end
            end
            local black_at,go_at=kind=='down' and D.DOWN_BLACK or D.UP_BLACK,kind=='down' and D.DOWN_GO or D.UP_GO
            if last<black_at and t>=black_at then
                local ok,why=pcall(e.black,kind=='down' and 4 or 3,go_at-black_at,1)
                if not ok then log('lift: SB\'s black failed: '..tostring(why)) end
            end
            if last<go_at and t>=go_at then
                local x=o.sboxion()
                if kind=='down' then
                    local p=ends.bottom
                    local asked,why=false,'SBO Xion is off'
                    if x and x.enter_at then
                        asked,why=x.enter_at({X=p.at.X,Y=p.at.Y,Z=p.at.Z,Yaw=p.yaw},'lift')
                    end
                    if not asked then return back('SBO Xion refused: '..tostring(why)) end
                    log('lift: '..tostring(why))
                    pending={to='bottom',due=os.clock()+D.WARP_WAIT}
                else
                    local asked,why=false,'SBO Xion is off'
                    if x and x.leave then asked,why=x.leave() end
                    if not asked then return back('the way out was refused: '..tostring(why)) end
                    log('lift: '..tostring(why))
                    pending={to='top',due=os.clock()+D.RELOAD_WAIT}
                end
                ride.waiting=true
            end
            -- Whether EVE goes down with the floor: her feet and the floor's top twice a second while it moves.
            if t>=D.CAB_DOWN[1][1] and t<=D.CAB_DOWN[#D.CAB_DOWN][1]+0.5 and math.floor(t*2)~=math.floor(last*2) then
                local eve=e.eve()
                if eve and cab then
                    log(string.format('lift: ride %.1f s: floor top Z %.1f, EVE feet Z %.1f',t,
                        cab.root.Z-D.FLOOR+cab.dz,eve.at.Z-eve.half))
                end
            end
        elseif kind=='arrive' then
            if t<ride.wait then return end
            local g=L.at(D.GATE_RISE,t-ride.wait)
            show(cab and cab.dz or 0,g)
            if t-ride.wait>=D.GATE_RISE[#D.GATE_RISE][1] then ride=nil; hold(false) end
        elseif kind=='back' then
            local up=math.min(1,t/D.BACK_CAB)
            show(ride.dz0*(1-up),t<=D.BACK_CAB and ride.gate0 or math.max(ride.gate0,L.at(D.GATE_RISE,t-D.BACK_CAB)))
            if t>=D.BACK_CAB+D.GATE_RISE[#D.GATE_RISE][1] then ride=nil; hold(false) end
        end
    end
    -- The menu's hint while EVE stands in reach and may press: menu_key's word.
    function self.near()
        if ride or not whole() then return false end
        local m=o.me()
        return m~=nil and m.map==map and L.reach(cab.root,m.at)
    end
    function self.hint()
        if self.near() then return {word='lift_operate'} end
    end
    -- The press: true and what happens, or false and why (said on screen by the caller's report).
    function self.press()
        if ride or pending then return false,'coop lift: the lift is under way' end
        local ok,why=o.slot('coop lift')
        if not ok then return false,why end
        if not self.near() then return false,'coop lift: EVE is not in the lift\'s cabin' end
        local down=cab.which=='top'
        local other=down and 'bottom' or 'top'
        if not ends[other] then
            if o.say then o.say(down and 'no_bottom' or 'no_top') end
            return false,'coop lift: the lift has no '..other..' end yet'
        end
        why=blocked() or o.busy and o.busy()
        if why then
            if o.say then o.say('busy') end
            return false,'coop lift: the lift cannot run now: '..why
        end
        local x=o.sboxion()
        if not (x and x.can_enter) then return false,'coop lift: SBO Xion is off' end
        if down then
            local can,said=x.can_enter()
            if not can then return false,'coop lift: '..(said and tostring(said) or 'SBO Xion is off') end
        end
        if not e.time() then return false,'coop lift: no EVE in the world' end
        hold(true)
        start(down and 'down' or 'up')
        log('lift: ride '..(down and 'down' or 'up')..' from '..place(cab.root))
        return true,'coop lift: the ride '..(down and 'down to SBO Xion' or 'up to Xion')..' starts'
    end
    -- coop lift place / remove: the end of this map.
    function self.place()
        local ok,why=o.slot('coop lift place')
        if not ok then if o.say then o.say('solo') end return false,why end
        if o.mode and o.mode()=='guest' then
            if o.say then o.say('guest') end
            return false,'coop lift place: only the host places the lift in an online session'
        end
        local m=o.me()
        local which=m and which_of(m.map)
        if not which then return false,'coop lift place: EVE is not in Xion or SBO Xion' end
        if not key then return false,'coop lift place: no record for this save (no SteamID or slot read yet)' end
        if ride or pending then return false,'coop lift place: the lift is under way' end
        why=blocked()
        if why then if o.say then o.say('busy') end return false,'coop lift place: '..why end
        local eve=e.eve()
        if not eve then return false,'coop lift place: no EVE in the world' end
        if not eve.walking then return false,'coop lift place: EVE is not on the ground' end
        local p={map=m.map,at=eve.at,yaw=eve.yaw,half=eve.half}
        local hit=L.trigger(L.root(p),e.triggers())
        if hit then
            if o.say then o.say('trigger') end
            return false,'coop lift place: too close to SB\'s zone trigger '..hit.alias
        end
        ends[which]=p
        save()
        remove_cab()
        log('lift: '..which..' end placed at '..place(p.at)..string.format(', yaw %.1f, half %.1f',p.yaw,p.half))
        if o.say then o.say('placed') end
        return true,'coop lift place: the '..which..' end is placed here'
    end
    function self.remove()
        local ok,why=o.slot('coop lift remove')
        if not ok then return false,why end
        local m=o.me()
        local which=m and which_of(m.map)
        if not which then return false,'coop lift remove: EVE is not in Xion or SBO Xion' end
        if not key then return false,'coop lift remove: no record for this save' end
        if ride or pending then return false,'coop lift remove: the lift is under way' end
        if not ends[which] then return false,'coop lift remove: no '..which..' end placed' end
        ends[which]=nil
        save()
        remove_cab()
        if o.say then o.say('removed') end
        return true,'coop lift remove: the '..which..' end is removed'
    end
    function self.status()
        local parts={'record '..tostring(key)}
        for _,w in ipairs(S.ENDS) do
            local p=ends[w]
            parts[#parts+1]=w..' '..(p and place(p.at)..string.format(' yaw %.0f',p.yaw) or 'none')
        end
        local n=0
        for _,name in ipairs(PIECES) do if cab and cab.parts[name] then n=n+1 end end
        parts[#parts+1]='cabin '..(cab and (cab.failed and 'failed' or n..'/3') or 'none')
        parts[#parts+1]='ride '..(ride and ride.kind or 'none')..(pending and ', waiting for the '..pending.to or '')
        local word=e.word and e.word()
        parts[#parts+1]='SB word '..tostring(word)
        return true,'coop lift: '..table.concat(parts,'; ')
    end
    -- coop off: the ride ended with her input back, every actor removed, the store cleared.
    function self.stop()
        if ride or pending then hold(false) end
        ride,pending=nil,nil
        remove_cab()
        if o.store then pcall(o.store.clear) end
    end
    -- At each Lua load: the actors an earlier load left, by their paths, while each is still a lift piece; its holds of
    -- her move input kept for the first pass.
    if o.store then
        local ok,text=pcall(o.store.load)
        if ok and text then
            for path in text:gmatch('%S+') do
                if path:find('^hold=') then left[#left+1]=path:sub(6) else
                    local swept,why=pcall(e.sweep,path)
                    if not swept then log('lift: sweep of '..path..' failed: '..tostring(why))
                    elseif why then log('lift: removed '..path..' an earlier Lua load left') end
                end
            end
        end
        pcall(o.store.clear)
    end
    return self
end
return L
