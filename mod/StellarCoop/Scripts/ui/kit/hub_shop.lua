-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's Shop tab: SB's shop screens of the team shop and Night Operation, opened from rows.
-- Select on a row closes the menu. Its shop's open() runs at the first tick after the menu gave the game's input back:
-- SB's shop screen never opens under the menu's input mode. A refusal is said on screen. Outside a co-op save the
-- rows carry the lock word and Select only shows it. Sounds as hub_online.lua: move, select, back.
-- o: {rows=ui/kit/rows.lua's, words=function() -> ui/text words, shops=function() -> {{id='team'|'night',
-- open=function() -> ok,msg}}, coop_slot=function(what) -> ok,why, sound=function(name) or nil,
-- held=function() -> true while the SBO menu holds the game's input, say=function(text) shows a refusal on screen}.
local HubShop={}

function HubShop.new(o)
    local tab={id='shop'}
    local focus,msg,queued=1,nil,nil -- queued: the shop to open once the input is back.
    local function sound(name) if o.sound then o.sound(name) end end
    local function now() local list=o.shops(); focus=math.max(1,math.min(focus,#list)); return list end
    function tab.title(words) if #o.shops()>0 then return words.hub.tabs.shop end end
    function tab.enter() focus,msg,queued=1,nil,nil end
    function tab.leave(done) done(true) end
    function tab.draw()
        local words=o.words()
        local locked=not (o.coop_slot('shop'))
        local specs={}
        for i,shop in ipairs(now()) do
            specs[i]={kind='option',id=shop.id,label=words.hub.shop[shop.id],value=locked and words.hub.shop.locked or ''}
        end
        o.rows.draw(specs,focus,msg)
    end
    function tab.drop() o.rows.drop() end
    function tab.hints() return nil end
    function tab.tick()
        if not queued or o.held() then return end
        local shop=queued
        queued=nil
        local ok,text=shop.open()
        if not ok and text then o.say(text) end
    end
    local function choose()
        local shop=now()[focus]
        if not shop then return end
        if not (o.coop_slot('shop')) then msg=o.words().hub.shop.locked; return end
        queued=shop
        return 'close'
    end
    function tab.nav(word)
        if word=='back' then sound('back'); return 'close' end
        local list=now()
        if word=='up' or word=='down' then
            if #list==0 then return end
            focus=(focus-1+(word=='up' and -1 or 1))%#list+1
            sound('move')
        elseif word=='select' then sound('select'); return choose()
        elseif word=='click' then
            local slot=o.rows.hovered()
            if slot and list[slot] then focus=slot; sound('select'); return choose() end
        end
    end
    return tab
end

return HubShop
