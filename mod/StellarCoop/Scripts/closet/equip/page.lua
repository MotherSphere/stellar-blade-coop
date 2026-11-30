-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: the page's controller over the wiring's list (closet/equip/list.lua),
-- salon (closet/equip/salon.lua) and studio (closet/equip/studio.lua). It ticks and stops all three. Display only:
-- the look goes on the real EVE through M.closet (coop-closet.txt), never into SB's equipment, inventory or save.
--
-- o: {list, salon, studio (built by the wiring), model (closet/ui/model.lua's, no filter), rows=closet/equip/rows.lua,
--     closet=M.closet (choices, wear, off), presets=M.closet_presets (wear, save, fav, is_fav), thumbs=M.closet_thumbs,
--     pause_page=fn -> the pause menu's tab or nil, pad_bits=fn -> X/L3/R3 bits (4 R3), dpad_held=fn -> coop_held's
--     answer (3 D-pad Right alone), pause_hold=fn(n) -> 'set'|'off'|nil (main/boot.lua's M.pause_hold), log, clock}
-- EquipPage.new(o) -> {shown, pad, key, click, tick, forget, stop, filter, hold}
--
-- Rules, each list read at most every TICK s:
--   Hover: our row -> the studio shows the worn choices with that row. An SB row -> the worn choices without the
--     list's Rows.SLOTS[kind] (SB's piece under the kept head and colours); SB's worn row -> the worn look. The
--     grid (no list kind, no salon) -> the worn look. The Hair Salon: the same with salon.selected() and kind hair.
--   Select (pad A, Enter, Space, a click on the row under the cursor before and after it) on our row wears it.
--   An SB equip: worn_alias() changed between two reads of the same kind (or of the salon while it stays up). Only
--     that kind's closet choice comes off. A rebuild, a sort or an LB/RB list switch keeps the alias: nothing.
--   R3 (a press edge of pad_bits' 4) and F mark a custom outfit as a favourite. The D-pad Right press (coop_held
--     going to 3) and the Right arrow are the Colour key (Task 7b). The pad's left and right (the left stick makes
--     them too) are swallowed.
--   The pause menu off tab 1 with no Hair Salon up: forget (the studio drops its look, no engine call).
--   The native hold (native/src/closet/equip_hold.h) keeps SB's Equipment and Hair Salon actions from SB: the level
--     hold(n) asked (1 all: a closet page where Lua takes Back, 2 the camera), else 3 (pick: Confirm and the triggers,
--     SB's Back still works) while our row is selected in SB's list (list.selected()) or our tile in the Hair Salon
--     (salon.shown() and salon.selected()), else 0. Read every frame (a Confirm right after a move is held), sent
--     only on a change. 0 on forget, stop, the menu closing, a tab change, the salon going down and an error in the
--     page's reads (one log line). The first tick sends 0, so a Lua reload leaves no hold.
local Fits=require('closet.fits')
local EquipPage={TICK=0.1} -- s between two reads of SB's list and salon.

function EquipPage.new(o)
    local list,salon,studio,model=o.list,o.salon,o.studio,o.model
    local Rows=o.rows or require('closet.equip.rows')
    local log=o.log or function() end
    local clock=o.clock or function() return os.clock() end
    local filter=1 -- Index in Rows.FILTERS.
    local up=false -- The page (or the salon) shows: set by tick.
    local at=-math.huge -- No list read before this clock.
    local cur=nil -- {row, kind} under the cursor at the last read (row nil: SB's).
    local base_kind,base_alias=nil,nil -- The list's kind and worn alias at the last read.
    local salon_base,salon_alias=false,nil -- The salon's worn alias read while it stays up.
    local r3,dpad=nil,nil -- The last R3 bit and coop_held answer (nil: no read yet).
    local shown_sig=nil -- The look the studio was asked to show.
    local reselect=nil -- The id of our row to select again after the refill a refresh asked for.
    local asked=0 -- The hold level hold(n) asked.
    local sent=nil -- The hold level last handed to pause_hold (nil: none yet).
    local said_off=false -- The native hold's 'off' logged.
    local failed=false -- The last tick raised (its line logged).

    local function worn() return o.closet.choices() or {} end
    -- The slots a choice holds for these rules: its own list, else its fit's Slot (a suit with none: FullOutfit).
    local function slots(c)
        if c.slots then return c.slots end
        local f=Fits.get(c.fit)
        return {f and f.Slot or 'FullOutfit'}
    end
    -- choices without kind's slots, and whether one came off.
    local function without(choices,kind)
        local drop={}
        for _,s in ipairs(Rows.SLOTS[kind] or {}) do drop[s]=true end
        local out,hit={},false
        for _,c in ipairs(choices) do
            local t=false
            for _,s in ipairs(slots(c)) do t=t or drop[s]==true end
            if t then hit=true else out[#out+1]=c end
        end
        return out,hit
    end
    -- choices with row's fit: a suit worn whole (the head choices stay), a head piece in its own slot.
    local function with(choices,row,kind)
        if kind=='suit' then return model.whole(row.fit,choices) end
        local f=Fits.get(row.fit)
        if not f then return choices end
        return model.choose(choices,f.Slot,row.fit)
    end
    local function sig(c)
        local parts={}
        for _,x in ipairs(c) do parts[#parts+1]=tostring(x.fit)..':'..table.concat(x.slots or {},',') end
        return table.concat(parts,' ')
    end
    local function show(c)
        local s=sig(c)
        if s==shown_sig then return end
        -- Nothing worn: SB's own look (the studio's dress refuses an empty list).
        local ok
        if #c==0 then ok=studio.show(nil) else ok=studio.show(c) end
        if ok then shown_sig=s end
    end
    -- Our rows of the kind's list marked worn by the closet's choices now.
    local function mark_worn(target,kind)
        local by={}
        for _,c in ipairs(worn()) do for _,s in ipairs(slots(c)) do by[s]=c.fit end end
        target.mark('Equiped',function(r)
            if r.preset or not r.fit then return false end
            for _,s in ipairs(Rows.SLOTS[kind] or {}) do if by[s]==r.fit then return true end end
            return false
        end)
    end
    -- kind's closet choice off (an SB equip), when one is set.
    local function drop(kind,target)
        local c,hit=without(worn(),kind)
        if not hit then return end
        if #c==0 then o.closet.off() else o.closet.wear(c) end
        mark_worn(target,kind)
    end

    -- The row under the cursor now: {row, kind, target}.
    local function read(kind)
        if salon.shown() then return {row=salon.hovered(),kind='hair',target=salon} end
        if not kind then return {kind=nil} end
        local row,i=list.hovered()
        local _,worn_at=list.worn_alias()
        return {row=row,kind=kind,target=list,sb_worn=row==nil and i==worn_at}
    end
    local function hover(now)
        cur=now
        local w=worn()
        if not now.kind then return show(w) end
        local row=now.row
        -- A preset row: what wearing it would put on (presets.choices), else the worn look.
        if row and row.preset then return show(o.presets.choices and o.presets.choices(row.preset) or w) end
        if row then return show(row.fit and with(w,row,now.kind) or w) end
        if now.sb_worn then return show(w) end
        show((without(w,now.kind)))
    end
    -- An SB equip: after the baseline (nil allowed: nothing worn) a nil read is a rebuild in progress and is
    -- ignored; any other alias than the baseline is SB's equip.
    local function equip_rules(kind)
        if kind then
            local alias=list.worn_alias()
            if kind~=base_kind then base_kind,base_alias=kind,alias
            elseif alias~=nil and alias~=base_alias then
                drop(kind,list)
                base_alias=alias
            end
        else base_kind,base_alias=nil,nil end
        if salon.shown() then
            local alias=salon.worn_alias()
            if not salon_base then salon_base,salon_alias=true,alias
            elseif alias~=nil and alias~=salon_alias then
                drop('hair',salon)
                salon_alias=alias
            end
        else salon_base,salon_alias=false,nil end
    end

    local function select()
        local now=read(cur and cur.kind)
        local row=now.row
        if not row then return false end
        if row.action=='save_preset' then
            o.presets.save(nil)
            list.refresh()
        elseif row.preset then
            o.presets.wear(row.preset)
            mark_worn(now.target,now.kind)
        elseif row.action=='filter' then
            filter=filter%#Rows.FILTERS+1
            list.refresh()
            reselect=row.id
        elseif row.action=='make_thumbs' then log('make_thumbs: needs Task 10')
        elseif row.action=='clear_thumbs' then log('clear_thumbs: needs Task 7b')
        elseif row.action=='reset' then log('reset: needs Task 7b')
        elseif row.fit then
            o.closet.wear(with(worn(),row,now.kind))
            mark_worn(now.target,now.kind)
        else return false end
        return true
    end
    local function fav()
        local row=cur and cur.target==list and cur.row
        if not (row and row.fit and row.id:find('^custom:')) then return false end
        o.presets.fav(row.fit)
        list.mark('bFavorites',function(r) return r.fit~=nil and o.presets.is_fav(r.fit) end)
        -- Only the Favourites filter changes which rows show: a refill there, the selection back on this row.
        if Rows.FILTERS[filter]=='favourites' then list.refresh(); reselect=row.id end
        return true
    end
    local function colour() log('colour: needs Task 7b'); return true end
    -- Our row or tile under the pad's and keys' cursor: the selection only (a cheap read, every frame).
    local function ours()
        if salon.shown() then return salon.selected()~=nil end
        return cur~=nil and cur.kind~=nil and list.selected()~=nil
    end
    local function level()
        if asked~=0 then return asked end
        return ours() and 3 or 0
    end
    local function send(n)
        if n==sent then return end
        sent=n
        local got=o.pause_hold and o.pause_hold(n)
        if got~='set' and n~=0 and not said_off then
            said_off=true
            log('equip: the native hold is off: SB gets every action')
        end
    end

    local self={}
    function self.shown() return up end
    function self.filter() return Rows.FILTERS[filter] end
    -- 0 off, 1 every SB action but the pause key, 2 the triggers and Cancel, 3 Confirm and the triggers
    -- (closet/equip_hold.h's Hold).
    function self.hold(n)
        asked=n
        send(level())
    end
    function self.pad(word)
        if not up then return false end
        if word=='select' then return select() end
        return word=='left' or word=='right' -- The left stick makes them too: they do nothing here.
    end
    function self.key(word)
        if not up then return false end
        if word=='select' then return select() end
        if word=='right' then return colour() end
        if word=='fav' then return fav() end
        return false
    end
    -- A left click on the row the cursor was on at the last read wears it; on another row it only hovers.
    function self.click(button)
        if not up or button~='left' then return false end
        local before=cur and cur.row
        local now=read(cur and cur.kind)
        if now.row and before and now.row.id==before.id then return select() end
        hover(now)
        return now.row~=nil
    end
    local function pass()
        local t=clock()
        if t>=at then
            at=t+EquipPage.TICK
            local kind=list.tick()
            if reselect then list.select_id(reselect); reselect=nil end
            salon.tick()
            local was=up
            up=o.pause_page()==1 or salon.shown()
            if not up then
                if was then self.forget() end
            else
                equip_rules(kind)
                hover(read(kind))
            end
        end
        if up then
            local bits=o.pad_bits and o.pad_bits() or 0
            local r=(bits//4)%2 -- R3 [R main/boot.lua M.pad_bits: 4 R3]
            if r==1 and r3==0 then fav() end
            r3=r
            local h=o.dpad_held and o.dpad_held() or 0
            if h==3 and dpad~=nil and dpad~=3 then colour() end -- 3 D-pad Right alone [R main/boot.lua coop_held]
            dpad=h
        end
        send(up and level() or 0)
    end
    -- An error in the reads never leaves SB's Confirm and Cancel held: hold 0 and one line until a tick runs clean.
    function self.tick()
        local fine,e=pcall(pass)
        if fine then failed=false
        else
            send(0)
            if not failed then failed=true; log('equip: tick: '..tostring(e)) end
        end
        studio.tick()
    end
    local function reset()
        up,cur,base_kind,base_alias,salon_base,salon_alias,r3,dpad,shown_sig=false,nil,nil,nil,false,nil,nil,nil,nil
        reselect,asked=nil,0
        at=-math.huge
        send(0)
    end
    -- The pause menu closed, rebuilt or on another tab: the studio drops its look with no engine call.
    function self.forget()
        reset()
        studio.forget()
    end
    -- coop off: our rows and tiles out of SB's widgets, SB's look back on the studio; one that raises skips nothing.
    function self.stop()
        reset()
        for _,p in ipairs({{'list',list},{'salon',salon},{'studio',studio}}) do
            local ok,e=pcall(p[2].stop)
            if not ok then log('equip: '..p[1]..' stop: '..tostring(e)) end
        end
    end
    return self
end

return EquipPage
