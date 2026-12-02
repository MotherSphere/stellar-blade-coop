-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet inside SB's Equipment page: our row's or tile's name in SB's detail panel. SB fills the panel from
-- its own data, so on our rows (DataIndex -1) it shows nothing useful [V P4 log DETAIL]. put writes our texts into the
-- panel's TextBlocks whose text differs from ours and keeps SB's own text of each (the first read). give_back puts SB's text back on each block that still shows
-- ours (SB may have written its next row's text first: that one is left alone). A freed block is never read (U.valid
-- then the full name). hide makes SB's other detail lines (its stats, skills, enhance level) Hidden while ours shows;
-- give_back puts back the visibility of each one still Hidden (SB set its own on its next row: left alone). SB's
-- detail lines use Collapsed and its visible kinds, so Hidden marks ours. show makes SB's widgets that hold our texts
-- SelfHitTestInvisible while ours shows (B5: SB collapsed its item box under its empty-slot message); give_back puts
-- back the visibility of each one still SelfHitTestInvisible.
-- Detail.new() -> {put(blocks, texts), hide(widgets) -> n, show(widgets) -> n, ours(w) -> bool, give_back(), forget()}: blocks
-- {TextBlock|nil, ...}, texts {string|nil, ...} by place, widgets {widget, ...}; n the widgets whose visibility changed.
local U=require('core.unreal')
local Detail={}

local function full(x) return U.text(x:GetFullName()) end
local HIDDEN=2 -- ESlateVisibility.
local SHOWN=4 -- ESlateVisibility SelfHitTestInvisible.

function Detail.new()
    local kept={} -- {w, full, sb (SB's FText), ours (our string)}
    local hidden={} -- {w, full, vis (SB's visibility)} by full name.
    local shown={} -- {w, full, vis (SB's visibility)} by full name: SB's widgets we showed.
    local self={}
    function self.hide(widgets)
        local n=0
        for _,w in ipairs(widgets) do
            w=U.valid(w)
            if w then
                local name=full(w)
                if not hidden[name] then hidden[name]={w=w,full=name,vis=w:GetVisibility()} end
                if w:GetVisibility()~=HIDDEN then w:SetVisibility(HIDDEN); n=n+1 end
            end
        end
        return n
    end
    function self.show(widgets)
        local n=0
        for _,w in ipairs(widgets) do
            w=U.valid(w)
            if w and not w:IsVisible() then
                local name=full(w)
                if not shown[name] then shown[name]={w=w,full=name,vis=w:GetVisibility()} end
                w:SetVisibility(SHOWN); n=n+1
            end
        end
        return n
    end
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
                -- The block's own text read: SB's refill writes its row's text back over ours (game log after
                -- 470769e0: Chain-Type Exospine Mk2 on the Presets page).
                if (U.text(w:GetText()) or '')~=text then w:SetText(FText(text)) end
                k.ours=text
            end
        end
    end
    function self.give_back()
        -- Perf round 9: nothing kept, nothing made (three new tables each read off a list were garbage).
        if next(kept)==nil and next(hidden)==nil and next(shown)==nil then return end
        for _,k in ipairs(kept) do
            pcall(function()
                if U.valid(k.w) and full(k.w)==k.full and U.text(k.w:GetText())==k.ours then k.w:SetText(k.sb) end
            end)
        end
        kept={}
        for _,h in pairs(hidden) do
            pcall(function()
                if U.valid(h.w) and full(h.w)==h.full and h.w:GetVisibility()==HIDDEN then h.w:SetVisibility(h.vis) end
            end)
        end
        hidden={}
        for _,h in pairs(shown) do
            pcall(function()
                if U.valid(h.w) and full(h.w)==h.full and h.w:GetVisibility()==SHOWN then h.w:SetVisibility(h.vis) end
            end)
        end
        shown={}
    end
    -- true when w's visibility is switched by us now (hide or show, not given back yet).
    function self.ours(w)
        local name=full(w)
        return hidden[name]~=nil or shown[name]~=nil
    end
    -- Every kept block dropped with no engine call (the menu was freed).
    function self.forget() kept,hidden,shown={},{},{} end
    return self
end

return Detail
