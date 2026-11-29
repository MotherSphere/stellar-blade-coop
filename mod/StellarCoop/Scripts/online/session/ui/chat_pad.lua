-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The chat's pad layer (spec 6.10) under the chat box, on the Uplink kit: the quick strip ('chat_quick': 3 rows of 3
-- chips of 600 units, the 8 quick replies and Keyboard) or the on-screen keyboard ('chat_keys': rows 1-4 of 10 keys of
-- 180 units, row 5 of 6 keys of 300). Each cell is a kit row: the closet's mouse rows' focus look, and it takes the
-- mouse. A part of SB's own for each key would be too many. One of the two groups shows at a time. The view
-- (online/session/chat.lua) gives the labels and the focus; this file only draws them and says what the mouse is over.
local ChatPad={}
local PITCH,CHIP=80,600 -- Units between two rows; a chip's width.
local KEY_W={180,180,180,180,300} -- A key's width on each row.
-- o: {kit=ui.kit.kit's, theme=ui.THEME}.
function ChatPad.new(o)
    local kit=o.kit
    kit.add('chat_quick',{x=96,y=1000,w=1800,h=240,hit=true},function(b)
        b.panel(0,0,1800,240)
        local chips={}
        for i=1,9 do chips[i]=b.row((i-1)%3*CHIP,(i-1)//3*PITCH,CHIP) end
        return {chips=chips}
    end)
    kit.add('chat_keys',{x=96,y=1000,w=1800,h=400,hit=true},function(b)
        b.panel(0,0,1800,400)
        local keys={}
        for r,w in ipairs(KEY_W) do
            keys[r]={}
            for c=1,1800//w do keys[r][c]=b.row((c-1)*w,(r-1)*PITCH,w) end
        end
        return {keys=keys}
    end)
    local p,shown={},nil -- shown: the mode on screen, nil while hidden.
    local GROUP={strip='chat_quick',keys='chat_keys'}
    local function st(on) return on and 'focus' or 'normal' end
    -- s: {mode='strip'|'keys', chips={9 labels}, chip=its focus, keys=rows of labels, row=, col= (the key's focus)}.
    function p.draw(s)
        if shown~=s.mode then
            shown=s.mode
            kit.show(GROUP[s.mode],true)
            kit.show(s.mode=='strip' and 'chat_keys' or 'chat_quick',false)
        end
        local v=kit.view(GROUP[s.mode])
        if not v then return end
        if s.mode=='strip' then
            for i,c in ipairs(v.chips) do c.set(s.chips[i],'',st(i==s.chip)) end
        else
            for r,row in ipairs(v.keys) do
                for c,cell in ipairs(row) do cell.set(s.keys[r][c] or '','',st(r==s.row and c==s.col)) end
            end
        end
    end
    function p.hide()
        if not shown then return end
        shown=nil
        kit.show('chat_quick',false)
        kit.show('chat_keys',false)
    end
    -- What the mouse is over in the group shown: 'chip', i or 'key', row, col; nil over nothing.
    function p.hovered()
        local v=shown and kit.view(GROUP[shown])
        if not v then return nil end
        if shown=='strip' then
            for i,c in ipairs(v.chips) do if c.hovered() then return 'chip',i end end
            return nil
        end
        for r,row in ipairs(v.keys) do
            for c,cell in ipairs(row) do if cell.hovered() then return 'key',r,c end end
        end
    end
    return p
end
return ChatPad
