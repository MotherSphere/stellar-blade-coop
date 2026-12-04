-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's tab list (ui/kit/hub_model.lua): pure, requires nothing. A tab with a nil or empty title is hidden.
local HubModel={}

function HubModel.new()
  local m={last=nil}
  function m.list(tabs,words)
    local out={}
    for _,tab in ipairs(tabs) do
      local label=tab.title(words)
      if label and label~='' then out[#out+1]={id=tab.id,tab=tab,label=label} end
    end
    return out
  end
  function m.pick(list,id)
    for i,e in ipairs(list) do if e.id==id then return i end end
    return nil
  end
  function m.step(list,index,dir) return (index-1+dir)%#list+1 end
  return m
end

return HubModel
