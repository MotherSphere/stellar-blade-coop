-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_view.lua on a fake kit: the groups and their places, the tab parts and their focus, the tab keys' hints,
-- the hint row right to left in the body, the kit texts that stand in while no part is alive, the hover and drop_all.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
FText=function(s) return s end
FName=function(s) return s end
local HubView=require('ui.kit.hub_view')

local views,places,order,made,dropped,shades,parts_ok={},{},{},{},{},{},false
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
local function builder(group)
  return {shade=function(x,y,w,h) shades[#shades+1]={group=group,x=x,y=y,w=w,h=h} end,image=function() return widget() end,
    text=function(_,_,s) local w=widget(); w.s=s; return w end,row=function() return row() end,
    hints=function(_,_,_,list) local h={icons={}}; for i=1,#list do h[i]=widget(); h.icons[i]=widget() end; return h end}
end
local kit={add=function(name,place,build) places[name]=place; order[#order+1]=name; views[name]=build(builder(name)) end,
  view=function(name) return views[name] end,
  part=function(group,class,x,y,w,h,fill)
    local rec={group=group,class=class,x=x,y=y,w=w,h=h,calls={}}
    made[#made+1]=rec
    if not parts_ok then return nil,'part '..class..': the UI is not up' end
    rec.w_=setmetatable({},{__index=function(_,name) return function(_,arg) rec.calls[#rec.calls+1]={name,arg} end end,
      __newindex=function() end})
    if fill then fill(rec.w_) end
    return rec
  end,
  alive=function(rec) return rec and not rec.dropped and rec.w_ or nil end,
  drop=function(rec) if rec and not rec.dropped then rec.dropped=true; dropped[#dropped+1]=rec end end,
  warm_part=function() end}

-- The live parts of a group whose class path has pattern.
local function live(group,pattern)
  local out={}
  for _,rec in ipairs(made) do
    if rec.group==group and not rec.dropped and rec.w_ and rec.class:find(pattern,1,true) then out[#out+1]=rec end
  end
  return out
end
local function tab_x() local t={}; for i,rec in ipairs(live('sbo_menu','WB_Common_Tab_Btn')) do t[i]=rec.x end return table.concat(t,' ') end
local function tab_y() return live('sbo_menu','WB_Common_Tab_Btn')[1].y end
local function hint_rec(icon)
  for _,group in ipairs({'sbo_menu','sbo_menu_body'}) do
    for _,rec in ipairs(live(group,'WB_Common_IndicatorBtnDefault')) do
      for _,c in ipairs(rec.calls) do if c[1]=='SetResourceAction' and c[2]==icon then return rec end end
    end
  end
end
local function hint_at(icon) local r=hint_rec(icon); return r and r.x..','..r.y end
local function hint_group(icon) local r=hint_rec(icon); return r and r.group end
local function focused()
  local at
  for i,rec in ipairs(live('sbo_menu','WB_Common_Tab_Btn')) do
    local last
    for _,c in ipairs(rec.calls) do if c[1]=='FocusTabButton' or c[1]=='DefocusTabButton' then last=c[1] end end
    if last=='FocusTabButton' then assert(not at,'one focused tab'); at=i end
  end
  return at
end

assert(HubView.GROUP=='sbo_menu' and HubView.BODY=='sbo_menu_body' and HubView.EDGE==2112)
local theme={white='white',grey='grey',teal='teal'}
HubView.body{kit=kit,theme=theme}
local v=HubView.new{kit=kit,log=function() end,theme=theme}
assert(table.concat(order,' ')=='sbo_menu_body sbo_menu')
local b,s=places.sbo_menu_body,places.sbo_menu
assert(b.fixed and b.hit and b.w==3840 and b.h==2160 and shades[1].w==2112 and shades[1].group=='sbo_menu_body')
assert(s.hit and s.x==0 and s.y==40 and s.w==2112 and s.h==240 and #shades==1,'the strip has no shade: it never blocks the closet')
parts_ok=true; v.draw{labels={'Online','Settings','Help'},active=2,title='SBO'}
-- tab parts at x 160, 426, 692; group units: screen y 120 minus the strip's 40; shoulders at 86 and 958
assert(tab_x()=='160 426 692' and tab_y()==80 and hint_at('UI_LeftShoulder')=='86,80' and hint_at('UI_RightShoulder')=='958,80')
assert(focused()==2,'FocusTabButton on the active tab only')
v.draw{labels={'Online','Settings','Help'},active=2,hints={{'Move','UI_DPad_Up','UI_DPad_Down'},{'Select','Positive'},{'Back','Negative'}}}
assert(hint_at('Positive')=='1312,1990' and hint_group('Positive')=='sbo_menu_body','right to left from EDGE, in the body')
assert(v.alive())
v.draw{labels={'Online','Settings','Help'},active=3,hints={}}
assert(focused()==3 and tab_x()=='160 426 692','a new active tab moves the focus and keeps the parts')
assert(hint_at('Positive')==nil,'an empty list draws no hint row')
parts_ok=false; v.draw{labels={'Online','Help'},active=1,title='SBO'}
local kv=kit.view('sbo_menu')
assert(kv.tabs[1].s=='Online' and kv.tabs[1].c=='teal' and kv.tabs[2].c=='grey' and kv.tabs[3].s=='')
assert(kv.title.s=='SBO')
parts_ok=true; v.draw{labels={'Online','Help'},active=1}
assert(kv.tabs[1].s=='' and tab_x()=='160 426','a live part hides the kit text')
v.drop_all(); assert(#dropped>=5 and #live('sbo_menu','WB_Common_Tab_Btn')==0)
print('hub_view_test ok')
