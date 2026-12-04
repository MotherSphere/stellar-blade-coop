-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Widget reads the Equipment page's files share (closet/equip/: buttons, hints, list, region_list, salon).
--   Widget.child(w, name)          -> w's widget of that name (its Blueprint variable), or nil
--   Widget.images(w, skip_hidden)  -> the Image widgets of w's own tree by name (user widgets inside it are not
--                                     entered); skip_hidden: a Collapsed (1) or Hidden (2) widget and its children left
--                                     out (SB's icon_ps_3 holds a key texture in its collapsed SizeBox_3)
local U=require('core.unreal')
local Widget={}

local IMAGE='/Script/UMG.Image'

-- Only the property: UUserWidget.GetWidgetFromName is C++ only in UE 4.26 and the exe has no UFunction of that name
-- (Ghidra, build 26123051: no 'GetWidgetFromName' string, where 'GetChildrenCount' is at 0x1461eb558), so UE4SS
-- cannot call it.
function Widget.child(w,name)
    if not w then return nil end
    return U.valid(w[name])
end

function Widget.images(w,skip_hidden)
    local out={}
    local function go(v)
        v=U.valid(v)
        if not v then return end
        if skip_hidden then
            local ok,vis=pcall(function() return tonumber(v:GetVisibility()) end)
            if ok and (vis==1 or vis==2) then return end
        end
        if v:IsA(U.find(IMAGE)) then out[U.text(v:GetFName())]=v end
        -- Only a UPanelWidget has children: UE4SS answers the name on any other widget (an Image) with a
        -- TrivialObject that is not callable, so the count is read under pcall.
        local n=0
        pcall(function() n=tonumber(v:GetChildrenCount()) or 0 end)
        for i=0,n-1 do go(v:GetChildAt(i)) end
    end
    local tree=U.valid(w and w.WidgetTree)
    if tree then go(tree.RootWidget) end
    return out
end

return Widget
