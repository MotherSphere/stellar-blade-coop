-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: our row's or tile's name in SB's detail panel. SB fills the panel from
-- its own data, so on our rows (DataIndex -1) it shows nothing useful [V P4 log DETAIL]. put writes our texts into the
-- panel's TextBlocks and keeps SB's own text of each. give_back puts SB's text back on each block that still shows
-- ours (SB may have written its next row's text first: that one is left alone). A freed block is never read (U.valid
-- then the full name).
-- Detail.new() -> {put(blocks, texts), give_back()}: blocks {TextBlock|nil, ...}, texts {string|nil, ...} by place.
local U=require('core.unreal')
local Detail={}

local function full(x) return U.text(x:GetFullName()) end

function Detail.new()
    local kept={} -- {w, full, sb (SB's FText), ours (our string)}
    local self={}
    function self.put(blocks,texts)
        for i,w in pairs(blocks) do
            w=U.valid(w)
            local text=texts[i]
            if w and text then
                local name=full(w)
                local k
                for _,x in ipairs(kept) do if x.full==name then k=x end end
                if not k then
                    k={w=w,full=name,sb=w:GetText()}
                    kept[#kept+1]=k
                end
                if k.ours~=text then w:SetText(FText(text)); k.ours=text end
            end
        end
    end
    function self.give_back()
        for _,k in ipairs(kept) do
            pcall(function()
                if U.valid(k.w) and full(k.w)==k.full and U.text(k.w:GetText())==k.ours then k.w:SetText(k.sb) end
            end)
        end
        kept={}
    end
    -- Every kept block dropped with no engine call (the menu was freed).
    function self.forget() kept={} end
    return self
end

return Detail
