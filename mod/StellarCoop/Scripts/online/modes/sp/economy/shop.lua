-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/shop.lua: what the reward shop sells and why a purchase is refused. Pure, no state.
local Rules=require('online.modes.sp.economy.rules')
local Shop={}

-- catalogue: Contract.catalogue result. bought: set of ids. Returns offers sorted by tier, then catalogue order.
function Shop.offers(catalogue,bought)
    local owned,name={},{}
    for _,it in ipairs(catalogue.items) do
        owned[it.id]=it.owned or bought[it.id] or false
        name[it.id]=it.name
    end
    local list={}
    for i,it in ipairs(catalogue.items) do
        local missing,names={},{}
        for _,id in ipairs(it.needs) do
            if not owned[id] then missing[#missing+1]=id; names[#names+1]=name[id] or id end
        end
        list[#list+1]={i=i,id=it.id,tier=it.tier,kind=it.kind,name=it.name,price=Rules.price(it.kind,it.tier),
            owned=owned[it.id],locked=(catalogue.cleared[it.tier] or 0)==0,missing=missing,missing_names=names}
    end
    table.sort(list,function(a,b) if a.tier~=b.tier then return a.tier<b.tier end return a.i<b.i end)
    for n,o in ipairs(list) do o.n=n; o.i=nil end
    return list
end

-- true, or nil and the reason shown to the player.
function Shop.check(offer,points)
    if offer.owned then return nil,'already owned' end
    if not offer.price then return nil,'not for sale' end
    if offer.locked then return nil,'clear tier '..offer.tier..' first' end
    if #offer.missing>0 then return nil,'needs '..table.concat(offer.missing_names or offer.missing,', ')..' first' end
    if points<offer.price then return nil,'needs '..offer.price..' Beta Seeds; you have '..points end
    return true
end

return Shop
