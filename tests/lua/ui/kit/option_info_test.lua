-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/online_page.lua's option fill and ui/kit/rows.lua's signature for a row that only shows a value (spec.info):
-- SB's popup icon ('icon' and its Arabic twin 'icon_ar' in WB_Setting_Button_Slot) is set Hidden (2); a row without
-- info leaves it as SB built it; info is in the part's signature, so a row that gains or loses it is made again.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
FText=function(s) return s end
FName=function(s) return s end
local Page=require('ui.kit.online_page')
local Rows=require('ui.kit.rows')

local function slot()
    local w={vis={}}
    for _,n in ipairs({'icon','icon_ar'}) do
        w[n]={type=function() return 'UObject' end,IsValid=function() return true end,
            SetVisibility=function(_,v) w.vis[n]=v end}
    end
    return w
end
local fill=Page.FILL.option
assert(fill.after,'the option kind has an after fill')
local w=slot()
fill.before(w,{label='Best wave',value='20',info=true})
fill.after(w,{label='Best wave',value='20',info=true})
assert(w.vis.icon==2 and w.vis.icon_ar==2,'an info row hides the popup icon')
local w2=slot()
fill.after(w2,{label='Start run',value=''})
assert(w2.vis.icon==nil and w2.vis.icon_ar==nil,'an action row keeps the icon')
fill.after({},{label='x',info=true}) -- A part without the icon (another build): nothing raises.

-- The signature: rows.lua makes each slot's part with spec.info in its sig.
local made={}
local kit={view=function() return {rows=setmetatable({},{__index=function() return {set=function() end} end}),
        note={set=function() end},status={set=function() end}} end,
    alive=function() return false end,drop=function() end}
local parts={sync=function(_,_,specs) made=specs end,look=function() end,call=function() end}
local r=Rows.new({kit=kit,parts=parts,group='g',slots='rows',layout={x=0,y=0,w=10,count=2}})
r.draw({{kind='option',label='A',value='1',info=true},{kind='option',label='A',value='1'}})
assert(made[1].sig~=made[2].sig and made[1].sig:find('info',1,true),'info is in the sig')
print('ui/kit/option_info_test ok')
