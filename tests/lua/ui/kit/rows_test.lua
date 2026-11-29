-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/rows.lua on a fake kit: a header, an option, a rolling and a slider row each draw an SB part (or the kit row
-- while no part is alive), the focus, the empty slots, the detail and status lines, the hover and the drop.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
FText=function(s) return s end
FName=function(s) return s end
local Parts=require('ui.kit.parts')
local HubView=require('ui.kit.hub_view')
local Rows=require('ui.kit.rows')

local views,made,dropped,parts_ok={},{},{},false
local function widget()
  local w={}
  w.set=function(s) w.s=s end
  w.color=function(c) w.c=c end
  w.show=function(on) w.on=on end
  return w
end
local function row()
  local r={}
  r.set=function(l,v,st) r.l,r.v,r.st=l,v,st end
  r.hovered=function() return r.hover end
  return r
end
local b={shade=function() end,image=function() return widget() end,text=function(_,_,s) local w=widget(); w.s=s; return w end,
  row=function() return row() end,
  hints=function(_,_,_,list) local h={icons={}}; for i=1,#list do h[i]=widget(); h.icons[i]=widget() end; return h end}
local kit={add=function(name,_,build) views[name]=build(b) end,view=function(name) return views[name] end,
  part=function(group,class,x,y,w,h)
    local rec={group=group,class=class,x=x,y=y,w=w,h=h}
    made[#made+1]=rec
    if not parts_ok then return nil,'part '..class..': the UI is not up' end
    rec.w_=setmetatable({},{__index=function() return function() end end,__newindex=function() end})
    return rec
  end,
  alive=function(rec) return rec and not rec.dropped and rec.w_ or nil end,
  drop=function(rec) if rec and not rec.dropped then rec.dropped=true; dropped[#dropped+1]=rec end end,
  warm_part=function() end}

HubView.body{kit=kit,theme={white='white',grey='grey',teal='teal'}} -- the rows' kit zones live in the body group
local r=Rows.new{kit=kit,parts=Parts.new(kit,function() end,'hub'),group='sbo_menu_body',slots='rows',
  layout={x=160,y=300,w=1640,count=11}}
r.draw({{kind='header',label='SESSION'},{kind='option',label='Host a session'},{kind='rolling',label='Chat',value='On'}},2,'note','status')
local v=kit.view('sbo_menu_body')
assert(v.rows[1].l=='SESSION' and v.rows[1].st=='disabled' and v.rows[2].l=='Host a session' and v.rows[2].st=='focus')
assert(v.rows[3].v=='On' and v.rows[4].l=='' and v.note.s=='note' and v.status.s=='status')
parts_ok=true; r.draw({{kind='option',label='A'},{kind='slider',label='B',value='5',percent=0.5,row={min=0,max=10}}},1)
assert(v.note.s=='note' and v.status.s=='status','nil detail and status leave the lines as they are')
assert(made[#made-1].class==Parts.CLASS.option and made[#made-1].x==160 and made[#made-1].y==300 and made[#made-1].w==1640 and made[#made-1].h==130)
assert(made[#made].y==430 and v.rows[1].l=='','a live part hides the kit row text')
v.rows[2].hover=true; assert(r.hovered()==2)
r.drop(); assert(#dropped==2 and v.note.s=='' and v.status.s=='','drop clears its parts and both lines')
local side=Rows.new{kit=kit,parts=Parts.new(kit,function() end,'hub'),group='sbo_menu_body',slots='side',
  layout={x=600,y=300,w=1450,count=11}}
parts_ok=false; side.draw({{kind='option',label='S'}},1)
assert(v.side[1].l=='S' and v.rows[1].l=='','each Rows writes its own slot set')
v.side[1].hover=true; assert(side.hovered()==1 and r.hovered()==nil)
r.draw({{kind='option',label='A'},false},1); assert(v.rows[2].l=='')
-- A header part sits ZONE_DY under its slot. A slider's later value is written in place: no new part.
parts_ok=true; r.draw({{kind='header',label='H'},{kind='slider',label='B',value='5',percent=0.5,row={min=0,max=10}}},2)
assert(made[#made-1].class==Parts.CLASS.header and made[#made-1].y==300+Rows.ZONE_DY)
local n=#made; r.draw({{kind='header',label='H'},{kind='slider',label='B',value='6',percent=0.6,row={min=0,max=10}}},2)
assert(#made==n,'a new value or percent makes no new slider part')
print('rows_test ok')
