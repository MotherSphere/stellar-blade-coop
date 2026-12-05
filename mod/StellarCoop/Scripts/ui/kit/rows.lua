-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Setting rows for the SBO menu's tabs (ui/kit/hub_view.lua's body group): SB's Settings parts (ui/kit/online_page.lua's
-- kinds and fills) in a column of slots, a kit row of the body group under each for the mouse and as the fallback.
-- Rows.new(o), o: {kit, parts=Parts.new's, group=the body group, slots='rows'|'list'|'side' (the kit rows to use),
-- layout={x, y, w, count}}. r.draw(specs, focus, detail, status): specs[i] is {kind=, label=, value=, percent=, row=}
-- or false (an empty slot; spec.y is ignored), slot i at layout.y+(i-1)*ROW_H; focus the slot lit; detail and status
-- the two lines under the rows (left as they are when nil). r.hovered() is the slot under the mouse, or nil. r.drop()
-- drops the parts and clears the rows and both lines.
local Parts=require('ui.kit.parts')
local Page=require('ui.kit.online_page')
local Rows={}
Rows.ROW_H=130
Rows.ZONE_DY=27 -- The kit row and SB's header sit this far under their slot's top.

function Rows.new(o)
    local kit,parts,layout=o.kit,o.parts,o.layout
    local set,shown={},{} -- shown[i]: slot i held a spec at the last draw.
    local function view() return kit.view(o.group) end
    local r={}
    function r.draw(specs,focus,detail,status)
        local v=view()
        if not v then return end
        local made={}
        for i=1,layout.count do
            local s=specs[i]
            shown[i]=s and true or false
            if not s then made[i]=false
            elseif s.kind=='header' then made[i]=Parts.header(layout.x,layout.y+(i-1)*Rows.ROW_H+Rows.ZONE_DY,s.label)
            else
                -- A slider's value and place are written in place below: they are not in its signature.
                made[i]={kind=s.kind,x=layout.x,y=layout.y+(i-1)*Rows.ROW_H,w=layout.w,h=Rows.ROW_H,
                    sig=s.kind..'|'..s.label..(s.kind~='slider' and '|'..(s.value or '') or '')..(s.info and '|info' or ''),
                    fill=function(w) Page.FILL[s.kind].before(w,s) end}
            end
        end
        parts.sync(set,o.group,made,layout.count)
        for i=1,layout.count do
            local s,rec=specs[i],set[i]
            local head=s and s.kind=='header'
            local state=head and 'disabled' or i==focus and 'focus' or 'normal'
            if not s then v[o.slots][i].set('','','normal')
            else
                local fill=Page.FILL[s.kind]
                if rec and not head then parts.look(rec,state) end
                if rec and fill.after then
                    local stamp=(s.value or '')..'|'..(s.percent or 0)
                    if rec.stamp~=stamp then
                        rec.stamp=stamp
                        parts.call(rec,s.kind..' words',function(w)
                            if s.kind=='slider' then w.CurrentPercent=s.percent end
                            fill.after(w,s)
                        end)
                    end
                end
                if kit.alive(rec) then v[o.slots][i].set('','',state)
                else v[o.slots][i].set(s.label,s.value or '',state) end
            end
        end
        if detail~=nil then v.note.set(detail) end
        if status~=nil then v.status.set(status) end
    end
    function r.hovered()
        local v=view()
        for i=1,layout.count do
            if shown[i] and v and v[o.slots][i].hovered() then return i end
        end
    end
    function r.drop()
        for i=1,layout.count do kit.drop(set[i]) end
        set,shown={},{}
        local v=view()
        if not v then return end
        for i=1,layout.count do v[o.slots][i].set('','','normal') end
        v.note.set('')
        v.status.set('')
    end
    return r
end
return Rows
