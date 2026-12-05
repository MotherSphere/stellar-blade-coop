-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- fight/tiers/ui/page.lua over a fake tiers flow: no title without SP; the save's setting, the state and the open
-- seeds; Select turns the setting over, pays now or says why the tiers are off.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Page=require('fight.tiers.ui.page')
local W={tiers={title='World tiers',save='This save',on='On',off='Off',now_on='World tiers are on for this save.',
    now_off='World tiers are off for this save.',state='State',active='Active',held='Held',pay='Pay now',
    seeds='%d seeds'}}
local f={installed=true,save=false,native='off',want='off',why='off on this save',open=0,sets={},pays=0}
local p=Page.new({
    installed=function() return f.installed end,
    state=function() return {want=f.want,why=f.why,native=f.native,held=f.held,save=f.save,open=f.open} end,
    set=function(on) f.sets[#f.sets+1]=on if f.refuse then return false,f.refuse end f.save=on return true end,
    pay=function() f.pays=f.pays+1 if f.refuse then return nil,f.refuse end return 4 end,
})
local function row(id) for _,r in ipairs(p.rows(W)) do if r.id==id then return r end end end
local function ids()
    local out={}
    for _,r in ipairs(p.rows(W)) do out[#out+1]=r.id..'|'..r.label..'|'..r.value end
    return table.concat(out,'\n')
end
assert(p.title(W)=='World tiers')
f.installed=false
assert(p.title(W)==nil,'No row without SP')
f.installed=true
assert(ids()=='save|This save|Off\nstate|State|Off\npay|Pay now|0 seeds',ids())
local ok,said=row('state').select()
assert(ok==false and said=='off on this save',said)
ok,said=row('save').select()
assert(ok and said==W.tiers.now_on and f.sets[1]==true)
f.native,f.want,f.why='on','on',nil
f.open=7
assert(row('save').value=='On' and row('state').value=='Active' and row('pay').value=='7 seeds')
ok,said=row('state').select()
assert(ok==true and said=='Active')
f.native,f.held='held','photo'
assert(row('state').value=='Held')
ok,said=row('state').select()
assert(ok==false and said=='photo')
ok,said=row('pay').select()
assert(ok and f.pays==1 and said=='4 seeds',tostring(said))
ok,said=row('save').select()
assert(ok and said==W.tiers.now_off and f.sets[2]==false)
f.refuse='world tiers run on a co-op save only'
ok,said=row('save').select()
assert(ok==false and said==f.refuse)
ok,said=row('pay').select()
assert(ok==false and said==f.refuse)
print('tiers page_test ok')
