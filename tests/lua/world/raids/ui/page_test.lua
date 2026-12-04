-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/raids/ui/page.lua over a fake sp_raid, a fake raid flow and fake clocks. Raid names, rates and ledger lines
-- are made up. One row per raid in tier order under its map's heading, its state from the ledger. Select asks, a
-- second Select of the same row within 3 s starts the raid. A locked or down boss refuses at once and starts nothing.
-- During a raid the page leads with Leave the raid (twice) and Online. Never an empty page.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Page=require('world.raids.ui.page')
local W={raids={title='Raid bosses',seeds='Beta Seeds: %d',wasteland='Wasteland',desert='Great Desert',
    tier='Tier %d  %s',price='%d seeds',back='Back in %d:%02d',locked='Locked',arena='Arena',
    unavailable='Not available now',missing='Survival Protocol is not installed',
    no_raid='No raid boss in Survival Protocol',under_way='Raid under way',leave='Leave the raid',
    menu='Co-op menu',confirm='Select again within 3 s to warp for %d Beta Seeds.',
    confirm_leave='Select again within 3 s to leave the raid.',locked_why='Clear this tier in Survival Protocol first.',
    down_why='This boss is back in %d:%02d.'}}

local T=1800000000 -- a made-up unix time
local SPOTS={{tier=1,world='WasteLandA',at={1,2,3},yaw=0,how='world'},{tier=2,world='WasteLandA'},
    {tier=4,world='WasteLandB'}}
local function fake()
    local f={now=0,unix=T,phase='idle',points=40,keyreads=0,goes={},leaves=0,menus=0}
    f.raids={{tier=1,open=true,name='Made-up one'},{tier=2,open=true,name='Made-up two'},
        {tier=3,open=true,name='No spot'},{tier=4,open=false,name='Made-up four'}}
    f.lines={{kind='pay',key='raid2@'..os.date('%Y-%m-%d',T-600)..'#'..(T-600),amount=10,state='done'}}
    f.page=Page.new({
        list=function()
            if f.nolist then return nil,f.nolist end
            return f.raids
        end,
        points=function()
            if f.points then return f.points end
            return nil,'not a co-op save'
        end,
        keys=function(prefix)
            assert(prefix=='raid')
            f.keyreads=f.keyreads+1
            if f.nokeys then return nil,'not a co-op save' end
            return f.lines
        end,
        state=function() return {phase=f.phase} end,
        go=function(tier) f.goes[#f.goes+1]=tier; return true,'warping' end,
        leave=function() f.leaves=f.leaves+1; return true,'left' end,
        menu=function() f.menus=f.menus+1 end,
        clock=function() return f.now end,
        unix=function() return f.unix end,
        spots=SPOTS,
    })
    return f
end
local function ids(rows)
    local out={}
    for _,r in ipairs(rows) do out[#out+1]=r.head and 'head:'..r.label or r.id..'|'..r.label..'|'..r.value end
    return table.concat(out,'\n')
end
local function row(f,id) for _,r in ipairs(f.page.rows(W)) do if r.id==id then return r end end end

local f=fake()
assert(f.page.title(W)=='Raid bosses')
local got=ids(f.page.rows(W))
assert(got==table.concat({
    'head:Beta Seeds: 40',
    'head:Wasteland',
    'raid1|Tier 1  Made-up one|10 seeds',
    'raid2|Tier 2  Made-up two|Back in 50:00',
    'raid3|Tier 3  No spot|Not available now',
    'head:Great Desert',
    'raid4|Tier 4  Made-up four|Locked'},'\n'),got)

-- The ledger lines and the wallet are read at most every 2 s.
f.keyreads=0
f.points=55
f.page.rows(W); f.page.rows(W)
assert(f.keyreads==0,'Cached')
assert(f.page.rows(W)[1].label=='Beta Seeds: 40','The wallet is cached too')
f.now=2.5
assert(f.page.rows(W)[1].label=='Beta Seeds: 55')
assert(f.keyreads==1,'Read again after 2 s')
f.points=40

-- Select asks, a second Select within 3 s starts the raid; after 3 s it asks again.
local ok,m=row(f,'raid1').select()
assert(ok==true and m=='Select again within 3 s to warp for 10 Beta Seeds.' and #f.goes==0)
f.now=f.now+2; ok,m=row(f,'raid1').select()
assert(ok==true and m=='warping' and f.goes[1]==1)
row(f,'raid1').select(); f.now=f.now+3.5; row(f,'raid1').select()
assert(#f.goes==1,'Too slow: asked again')
-- A first Select of another row forgets the pending one.
f.now=f.now+5; row(f,'raid1').select(); row(f,'raid4').select(); row(f,'raid1').select()
assert(#f.goes==1)

-- A locked or down boss refuses at once; no spot refuses with Not available now.
ok,m=row(f,'raid4').select(); assert(ok==false and m==W.raids.locked_why)
ok,m=row(f,'raid2').select(); assert(ok==false and m=='This boss is back in 50:00.',m)
ok,m=row(f,'raid3').select(); assert(ok==false and m==W.raids.unavailable)
assert(#f.goes==1)

-- The arena: a spot with no coordinates.
f.lines={}
f.now=f.now+5
assert(row(f,'raid2').value=='Arena')
-- No ledger lines (not a co-op save): every open row is not available now, the heading is the page's name.
f.nokeys=true; f.points=nil; f.now=f.now+5
got=ids(f.page.rows(W))
assert(got:find('head:Raid bosses',1,true)==1 and got:find('raid1|Tier 1  Made-up one|Not available now',1,true),got)
f.nokeys=nil; f.points=40; f.now=f.now+5

-- During a raid: the raid heading first, Leave the raid twice within 3 s, Co-op menu at once.
f.phase='up'
local rows=f.page.rows(W)
assert(rows[1].head and rows[1].label=='Raid under way' and rows[2].id=='leave' and rows[3].id=='menu',ids(rows))
ok,m=row(f,'leave').select(); assert(ok==true and m==W.raids.confirm_leave and f.leaves==0)
ok,m=row(f,'leave').select(); assert(ok==true and m=='left' and f.leaves==1)
row(f,'menu').select(); assert(f.menus==1)
f.phase='idle'

-- Never empty: without SP one row says so; with no raid line one row says that.
f.nolist='this Survival Protocol has no SBO mode: update it'
rows=f.page.rows(W)
assert(ids(rows)=='head:Beta Seeds: 40\nnone|Survival Protocol is not installed|',ids(rows))
ok,m=rows[2].select(); assert(ok==false and m==f.nolist)
f.nolist=nil; f.raids={}
rows=f.page.rows(W)
assert(ids(rows)=='head:Beta Seeds: 40\nnone|No raid boss in Survival Protocol|',ids(rows))

-- No title (the page leaves the Modes tab) while SP has no raid line.
local here=false
local q=Page.new({installed=function() return here end})
assert(q.title(W)==nil)
here=true
assert(q.title(W)=='Raid bosses' and f.page.title(W)=='Raid bosses')

print('raids_page_test ok')
