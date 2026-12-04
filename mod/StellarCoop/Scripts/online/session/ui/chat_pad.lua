-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The chat's pad layer (spec 6.10) under the chat box, on the Uplink kit: the quick strip ('chat_quick': 3 rows of 3
-- chips of 600 units, the 8 quick replies and Keyboard) or the on-screen keyboard ('chat_keys': rows 1-4 of 10 keys of
-- 180 units, row 5 of 6 keys of 300). Each cell is a kit row: the closet's mouse rows' focus look, and it takes the
-- mouse. A part of SB's own for each key would be too many. One of the two groups shows at a time. The view
-- (online/session/chat.lua) gives the labels and the focus; this file only draws them and says what the mouse is over.
local Keys=require('online.session.chat.keys')
local ChatPad={}
local PITCH,CHIP=80,600 -- Units between two rows; a chip's width.
local KEY_W={180,180,180,180,300} -- A key's width on each row.
local ICON,GLYPH=48,56 -- A pad glyph's side on row 5; the room left of row 5's keys for it.
-- The pad buttons that also do a key's job, named the PlayStation way on every pad (one scheme, Schizo 3 Dec 2026):
-- SB's DualSense textures (its UIKeyImageAssetTable rows Default_PS5_<key>, the probe dump of 3 Dec 2026), and the
-- button's name in the label while its texture is missing.
local DS='/Game/Art/UI/Texture/Interaction/DualSense/KeyIcon_DualSense_Gamepad_'
ChatPad.BUTTON={shift={path=DS..'LeftShoulder.KeyIcon_DualSense_Gamepad_LeftShoulder',name='L1'},
    space={path=DS..'FaceButton_Top.KeyIcon_DualSense_Gamepad_FaceButton_Top',name='Triangle'},
    delete={path=DS..'FaceButton_Right.KeyIcon_DualSense_Gamepad_FaceButton_Right',name='Circle'}}
-- A texture by path: in memory, else loaded; nil when neither (UE4SS's StaticFindObject and LoadAsset).
function ChatPad.texture(path)
    local ok,t=pcall(function()
        local x=StaticFindObject(path)
        if not (x and x:IsValid()) then x=LoadAsset(path) end
        return x and x:IsValid() and x or nil
    end)
    return ok and t or nil
end
-- o: {kit=ui.kit.kit's, theme=ui.THEME, texture=function(path) -> a Texture2D or nil (ChatPad.texture unless said)}.
function ChatPad.new(o)
    local kit=o.kit
    local texture=o.texture or ChatPad.texture
    kit.add('chat_quick',{x=96,y=1000,w=1800,h=240,hit=true},function(b)
        b.panel(0,0,1800,240)
        local chips={}
        for i=1,9 do chips[i]=b.row((i-1)%3*CHIP,(i-1)//3*PITCH,CHIP) end
        return {chips=chips}
    end)
    kit.add('chat_keys',{x=96,y=1000,w=1800,h=400,hit=true},function(b)
        b.panel(0,0,1800,400)
        local keys={}
        -- Row 5's keys that a pad button also does start GLYPH after their slot: its glyph sits there, left of the
        -- word, which keeps its room.
        for r,w in ipairs(KEY_W) do
            keys[r]={}
            for c=1,1800//w do
                local gap=(r==#KEY_W and ChatPad.BUTTON[Keys.TAIL[c] or '']) and GLYPH or 0
                keys[r][c]=b.row((c-1)*w+gap,(r-1)*PITCH,w-gap)
            end
        end
        local glyphs={} -- Row 5's: hidden until a key there names a pad button whose texture is found.
        local w=KEY_W[#KEY_W]
        for c=1,1800//w do
            glyphs[c]=b.image((c-1)*w+6,(#KEY_W-1)*PITCH+14,ICON,ICON)
            glyphs[c].show(false)
        end
        return {keys=keys,glyphs=glyphs}
    end)
    local found={} -- path -> its texture, or false: missing until the keyboard shows again.
    local function glyph(path)
        if found[path]==nil then found[path]=texture(path) or false end
        return found[path] or nil
    end
    local p,shown={},nil -- shown: the mode on screen, nil while hidden.
    local GROUP={strip='chat_quick',keys='chat_keys'}
    local function st(on) return on and 'focus' or 'normal' end
    -- s: {mode='strip'|'keys', chips={9 labels}, chip=its focus, keys=rows of labels, buttons=rows of BUTTON's keys
    -- ('shift', 'space', 'delete' or nil: the pad button that does the key's job, row 5 only), row=, col= (the key's
    -- focus)}.
    function p.draw(s)
        if shown~=s.mode then
            if s.mode=='keys' then for path,t in pairs(found) do if not t then found[path]=nil end end end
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
                for c,cell in ipairs(row) do
                    local l=s.keys[r][c] or ''
                    local b=s.buttons and s.buttons[r] and ChatPad.BUTTON[s.buttons[r][c] or '']
                    local t=b and glyph(b.path)
                    if b and not t then l=b.name..' '..l end
                    if r==#v.keys and v.glyphs[c] then
                        if t then v.glyphs[c].texture(t) end
                        v.glyphs[c].show(t~=nil)
                    end
                    cell.set(l,'',st(r==s.row and c==s.col))
                end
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
