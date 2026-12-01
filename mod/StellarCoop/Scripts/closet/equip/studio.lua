-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Equipment page's studio EVE: the pause menu's studio actor (BP_Studio_GameMenu_C) dressed with the closet's
-- choices, display only. It holds its own closet/dress.lua and closet/head/wear.lua built on the studio: its body
-- MeshBody and its head components by their studio names. No file is kept, no watchdog runs (watch=false) and no
-- added mesh is made until the PARTS pick (parts). SB dresses the studio again when the list cursor moves (probe log
-- 2026-11-29: CH_P_EVE_09 back on Mesh_Body 2 s after a swap): each tick compares every component the plan set with its
-- planned mesh and puts the look on again on any difference. It then paints through its own options, colour and shape
-- painters (made once), never through the layers' ticks, which serve the real EVE.
-- The studio is kept with its full name and asked U.valid plus GetFullName before each use: SB may free it with the
-- level, and another object may sit at a freed one's address. A missing studio is said once until one is found.
-- Facts:
--   BP_Studio_GameMenu_C, one actor, StudioTag 'GameMenu' [V P3 log:4]; StudioTag is an FName at +0x3b0 [V pass2].
--   MeshBody (+0x358) is the default subobject Mesh_Body [V pass2]; its own mesh CH_P_EVE_29 [V P3 log:24].
--   The head components Mesh_Face_Jali, Mesh_Frindge (socket Bip001-Head), Mesh_Ponytail, Mesh_Acc1; no short
--   ponytail component [V P3 log:26-34, 104-125].
-- tests/lua/closet/equip/studio_test.lua covers it over fakes.
local U=require('core.unreal')
local Dress=require('closet.dress')
local Head=require('closet.head.wear')
local Made=require('closet.head.made')
local Studio={FIND=1} -- s between two walks for the studio while none is found (FindAllOf walks every object).
Studio.CLASS='BP_Studio_GameMenu_C' -- [V P3 log:4]
Studio.TAG='GameMenu' -- StudioTag [V P3 log:4]
-- EVE's head component names -> the studio's (closet/head/wear.lua's o.names) [V P3 log:104-125].
Studio.NAMES={SBHair='Mesh_Frindge',SBPonytail='Mesh_Ponytail',Mesh_Face='Mesh_Face_Jali',SBAccSlot1='Mesh_Acc1'}
-- Lily's body on the studio: an SBSkeletalMeshComponent Blueprint component of BP_Studio_GameMenu [V P3 log:118-119;
-- game log 30 Nov 2026 18:36:12: CH_NPC_Lily_02_TypeB, 4 slots, on BP_Studio_GameMenu_2.Lily_Mesh_Body].
Studio.LILY='Lily_Mesh_Body'
Studio.FILE='coop-closet-lily.txt' -- Lily's closet choice: her worn fit id, or no file.
Studio.COLOUR='coop-closet-lily-colour.txt' -- Lily's own palette (o.lily_colour, a closet/colour.lua of its own).
-- The tint parameters read on the studio's materials (game log 30 Nov 2026): BaseTint (CH_P_EVE_46, MA_Skin_EVE,
-- MA_NPC_01_Upper_2), Base Color Tint (MI_CH_P_EVE_Fusion_Suit03), Tint (MA_CH_NPC_01_Cloth). The first one a
-- material has is the one Global colours write.
Studio.TINTS={'BaseTint','Base Color Tint','Tint'}
-- SB's master suit materials that have 'Base Color Tint': 92 instances on them override it (game log 30 Nov 2026,
-- 19:14). An instance can override only a parameter its master has. A stock suit whose instance does not override it
-- (CH_P_EVE_Bayonetta_01: no tint name in its arrays) still has it through the master.
Studio.MASTERS={['MA_CH_Standard_Ver03']='Base Color Tint',['MA_CH_Standard_Cloth_Ver02']='Base Color Tint'}
-- Parents of her skin and hair (MA_Skin_EVE, MA_CH_Hair: Lily_Mesh_Body slots 0 and 3, game log 30 Nov 2026): Global
-- colours leave those slots.
Studio.SKIP={'MA_Skin','MA_CH_Hair'}

local function body_of(studio) return studio.MeshBody end -- [V pass2] MeshBody +0x358, Mesh_Body.
local function lily_of(studio) return studio[Studio.LILY] end
local function mesh_of(c) local m=U.valid(c.SkeletalMesh); return m and Made.path_of(m) or nil end
-- The GameMenu studio, or nil.
local function default_find()
    local found=nil
    U.each(FindAllOf(Studio.CLASS) or {},function(_,a)
        a=U.valid(a)
        if not found and a and U.text(a.StudioTag)==Studio.TAG then found=a end
    end)
    return found
end

-- o: {log, fits, packs, toggles, options, colour, shape (closet/options.lua's, colour.lua's, shape.lua's: their
-- painter), lily_colour (Lily's own closet/colour.lua: EVE's palette never paints her, hers never paints EVE), parts=bool (the PARTS pick, default false), find=fn -> actor|nil (default: FindAllOf above), clock}.
function Studio.new(o)
    local log=o.log
    local find=o.find or default_find
    local clock=o.clock or os.clock
    local actor,named=nil,nil -- The studio found and its full name.
    local find_at=-math.huge -- No walk before this clock (the last one found none).
    local choices=nil -- What show put on, or nil: SB's own look.
    local said,again_said=false,false -- 'no studio' logged; a failed put-on-again logged.
    local painted=nil -- dress.applied() at the last paint.
    local dumped_mats={} -- Mesh paths whose material parameter names were logged this Lua load.
    local scanned=false -- A one-shot walk of nearby preview meshes (note 22, 23, 28).
    local look_sig=nil -- Mesh_Body's and Lily_Mesh_Body's meshes at the last component dump.
    local stock_painted=nil -- What EVE's stock paint last covered (parts_key).
    local stock_n={} -- [side]: slots with a tint parameter in the last stock read ('eve', 'lily').
    local store=type(o.lily_store)=='table' and o.lily_store
        or {save=function() end,load=function() end,clear=function() end}
    local lily_worn=(store.load() or ''):match('^%s*(%S+)') -- Lily's closet choice, kept in Studio.FILE.
    local lily_hover=nil -- Lily's preview: a fit, false (SB's row) or nil (off her list).
    local lily_on=nil -- The fit Lily's dress wears now (nil: SB's own Lily).
    local lily_retry,lily_failed=-math.huge,nil -- A failed wear: tried again after FIND s, said once a fit.
    local lily_painted=nil -- What Lily's painters last covered.
    local world_said=false -- 'only the studio shows' logged.
    -- The studio's own painters: the colour and shape ones ask the options painter's answers (owns, holds, shaped).
    local paint_options,answers=o.options.painter()
    local paint_colour=o.colour.painter(answers)
    local paint_shape=o.shape.painter(answers)
    -- Lily's own options and colour painters: her parts never mix with EVE's (no shape: the body shapes are EVE's).
    local lily_options,lily_answers=o.options.painter()
    local lily_colour=o.lily_colour.painter(lily_answers)
    -- The kept studio while it lives under its full name, else nil. No walk.
    local function live()
        local a=U.valid(actor)
        if a and U.text(a:GetFullName())==named then return a end
    end
    local dress,head,lily
    local function never() return false end
    -- Lily's dress: her pack outfit on the studio's Lily_Mesh_Body, its body only (no added parts, no head). A new one
    -- drops the old one's state with no engine call.
    local function new_lily()
        lily=Dress.new({log=log,her=live,body=lily_of,watch=false,parts=false,fits=o.fits,packs=o.packs,
            toggles=o.toggles,clock=clock,paused=never,busy=function() return nil end})
    end
    -- A fresh dress and head: no state of an earlier studio, no engine call.
    local function make()
        head=Head.new({log=log,fits=o.fits,her=live,body=body_of,names=Studio.NAMES,paused=never,clock=clock})
        dress=Dress.new({log=log,her=live,body=body_of,watch=false,parts=o.parts==true,head=head,fits=o.fits,
            packs=o.packs,toggles=o.toggles,clock=clock,paused=never,busy=function() return nil end})
        new_lily()
        painted,lily_on,lily_hover,lily_painted,stock_painted,look_sig=nil,nil,nil,nil,nil,nil
    end
    make()
    -- The studio: the kept one, else a new one found (at most once a FIND s while none is found). A kept one that went
    -- takes its dress state with it.
    local function studio()
        local a=live()
        if a then return a end
        if named then actor,named=nil,nil; make() end
        local now=clock()
        if now<find_at then return nil end
        a=U.valid(find())
        if not a then find_at=now+Studio.FIND; return nil end
        actor,named=a,U.text(a:GetFullName())
        return a
    end
    -- Whether a component the plan set wears another mesh than the planned one (SB dressed the studio again).
    local function differs(a)
        local plan=dress.plan()
        local body=plan.body and U.valid(body_of(a))
        if body and mesh_of(body)~=plan.body.mesh then return true end
        for _,p in ipairs(head.parts()) do
            local c=p.mesh and U.valid(p.c)
            if c and mesh_of(c)~=p.mesh then return true end
        end
        return false
    end
    local function full_name(x)
        local n
        pcall(function() n=U.text(x:GetFullName()) end)
        return n or '?'
    end
    local function address(c)
        local ok,at=pcall(U.address,c)
        return ok and at or full_name(c)
    end
    -- How many material slots a component has: GetNumMaterials, else its mesh's Materials, else GetMaterial until nil.
    local function slot_count(c)
        local n=0
        pcall(function() n=c:GetNumMaterials() or 0 end)
        if n<=0 then
            pcall(function()
                local m=c.SkeletalMesh
                local mats=m and m.Materials
                if mats then
                    local k=0
                    U.each(mats,function() k=k+1 end)
                    n=k
                end
            end)
        end
        if n<=0 then
            pcall(function()
                for i=0,31 do
                    if U.valid(c:GetMaterial(i)) then n=i+1 else break end
                end
            end)
        end
        return n
    end
    -- A material's parameter names ('vec:BaseTint', ...) from its own arrays and its Parent chain's (an instance lists
    -- only the values it sets: the "params (none read)" lines of batch 7), and the chain's paths.
    local function params(mat)
        local names,order,parents={},{},{}
        local m=U.valid(mat)
        for _=1,8 do
            if not m then break end
            local function collect(arr,kind)
                pcall(function()
                    U.each(arr or {},function(_,e)
                        e=U.value_of(e)
                        local info=e and U.value_of(e.ParameterInfo)
                        local nm=info and (U.text(info.Name) or U.text(info.ParameterName))
                        local key=nm and nm~='' and kind..':'..nm
                        if key and not names[key] then names[key]=true; order[#order+1]=key end
                    end)
                end)
            end
            collect(m.VectorParameterValues,'vec')
            collect(m.ScalarParameterValues,'sca')
            collect(m.TextureParameterValues,'tex')
            local p
            pcall(function() p=U.valid(m.Parent) end)
            if p then parents[#parents+1]=Made.path_of(p) or full_name(p) end
            m=p
        end
        return names,order,parents
    end
    -- A slot's tint parameter (Studio.TINTS, the first its material has), or nil; 'skip' for her skin or hair.
    -- K2_GetVectorParameterValue answers (0,0,0,1) for a name the material lacks (closet/colour.lua's comment): a
    -- material whose arrays name none is asked that way, a heuristic only.
    local function tint_of(c,index)
        local mat
        pcall(function() mat=U.valid(c:GetMaterial(index)) end)
        if not mat then return nil end
        local names,_,parents=params(mat)
        parents[#parents+1]=Made.path_of(mat) or ''
        for _,p in ipairs(parents) do
            for _,s in ipairs(Studio.SKIP) do if p:find(s,1,true) then return 'skip' end end
        end
        for _,t in ipairs(Studio.TINTS) do if names['vec:'..t] then return t end end
        for _,p in ipairs(parents) do
            for m,t in pairs(Studio.MASTERS) do if p:find(m,1,true) then return t end end
        end
        for _,t in ipairs(Studio.TINTS) do
            local ok,v=pcall(function() return mat:K2_GetVectorParameterValue(FName(t)) end)
            if ok and type(v)=='table' and tonumber(v.R) and not (v.R==0 and v.G==0 and v.B==0 and v.A==1) then
                return t
            end
        end
        return nil
    end
    -- One-shot names of vector, scalar and texture parameters on a mesh component's materials (with their parent
    -- chain's). 'Base Color Tint' was a guess that did not change a stock suit or Lily in game (7fa3a457).
    local function dump_materials(c, tag)
        c=U.valid(c)
        if not c then return end
        local path=mesh_of(c) or full_name(c)
        local key=(tag or '')..':'..tostring(path)
        if dumped_mats[key] then return end
        dumped_mats[key]=true
        local n=slot_count(c)
        if n<=0 then
            log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' 0 slot(s) on '..full_name(c))
            return
        end
        log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' '..n..' slot(s) on '..full_name(c))
        for i=0,n-1 do
            local mat
            pcall(function() mat=U.valid(c:GetMaterial(i)) end)
            if mat then
                local _,names,parents=params(mat)
                log('studio: material '..tag..' slot '..i..' '..(Made.path_of(mat) or full_name(mat))
                    ..(parents[1] and (' parent '..table.concat(parents,' < ')) or '')
                    ..(#names>0 and (' params '..table.concat(names, ', ')) or ' params (none read)'))
            end
        end
    end
    -- Every skeletal component of the studio actor (K2_GetComponentsByClass: the exe has no GetComponentsByClass
    -- name, lily-tint-facts 4; closet/equip/camera.lua calls it on the studio).
    local function components(a)
        local out={}
        pcall(function()
            U.each(a:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(_,c)
                c=U.valid(c)
                if c then out[#out+1]=c end
            end)
        end)
        return out
    end
    local function scan_actor(a, tag)
        a=U.valid(a)
        if not a then return end
        dump_materials(body_of(a), tag..'-MeshBody')
        pcall(function()
            for name, _ in pairs(Studio.NAMES) do
                local c=U.valid(a[name]) or U.valid(a[Studio.NAMES[name]])
                if c then dump_materials(c, tag..'-'..tostring(name)) end
            end
        end)
        for _,c in ipairs(components(a)) do dump_materials(c, tag) end
    end
    -- The parts as the colour painter takes them, each body slot with the tint parameter its material has (tints) and
    -- her skin and hair left out. strict (a stock look): a slot with no tint parameter is left out too. Read once per
    -- component, mesh, slots and gen (dress.applied: a new look's materials). A stock part (no fit, or a stock fit)
    -- says what it found once ('colour: stock ...'); stock_n[side] keeps its count for the Colour and options page.
    local tint_cache,cached=({}),0
    local function tinted(parts,strict,gen,side)
        local out={}
        for _,p in ipairs(parts or {}) do
            local c=p.c and U.valid(p.c)
            if p.head or not c then out[#out+1]=p else
                local idx={}
                for index in pairs(p.slots) do idx[#idx+1]=index end
                table.sort(idx)
                local key=tostring(address(c))..'|'..tostring(p.mesh)..'|'..table.concat(idx,',')..'|'
                    ..tostring(strict)..'|'..tostring(gen)
                local t=tint_cache[key]
                if not t then
                    if cached>=64 then tint_cache,cached={},0 end
                    t={slots={},tints={},names={},n=0}
                    for _,index in ipairs(idx) do
                        local name=tint_of(c,index)
                        if name=='skip' then name=false end
                        if name then
                            t.slots[index],t.tints[index]=p.slots[index],name
                            t.n=t.n+1
                            if not t.names[name] then t.names[name]=true; t.names[#t.names+1]=name end
                        elseif name==nil and not strict then t.slots[index]=p.slots[index] end
                    end
                    tint_cache[key],cached=t,cached+1
                    local f=p.fit and o.fits and o.fits.get and o.fits.get(p.fit)
                    if not p.fit or (f and f.Origin=='original') then
                        log(('colour: stock %s on %s: %d param(s)%s'):format(tostring(f and f.Outfit or p.mesh),
                            full_name(c),t.n,t.n>0 and ' '..table.concat(t.names,', ') or ', no tint parameter'))
                        t.stock=true
                    end
                end
                if t.stock then stock_n[side]=t.n end
                out[#out+1]={c=c,fit=p.fit,mesh=p.mesh,slots=t.slots,tints=t.tints}
            end
        end
        return out
    end
    -- A stock look's parts on c (every slot FullOutfit, tinted strictly). c with no mesh or no slot (SB's clear between
    -- two cursor applies): no part, nothing else of the studio is tinted in its place (the weapon, slot components).
    local function stock_parts(c,side)
        c=U.valid(c)
        local n=c and slot_count(c) or 0
        if n<=0 then return {} end
        local slots={}
        for i=0,n-1 do slots[i]='FullOutfit' end
        return tinted({{c=c,fit=nil,mesh=mesh_of(c),slots=slots}},true,'stock',side)
    end
    -- A key of what a stock paint covers: a new key paints from scratch (again), so a slot of an old mesh is never
    -- given its old material back on a new mesh.
    local function parts_key(parts)
        local bits={}
        for _,p in ipairs(parts) do bits[#bits+1]=tostring(address(p.c))..'='..tostring(p.mesh) end
        return table.concat(bits,';')
    end
    -- Lily's preview and closet choice on the studio's Lily_Mesh_Body. want: the hovered row's fit, SB's own (nil)
    -- for SB's row, else her worn choice.
    local function lily_want() if lily_hover~=nil then return lily_hover or nil end return lily_worn end
    local function lily_tick(a)
        local body=U.valid(lily_of(a))
        if not body then return end
        local want=lily_want()
        if want~=lily_on then
            if not want then
                -- Our mesh still on her: her own given back. Else SB dressed her again (a new row's costume): ours
                -- is dropped with no engine call, so it never puts an older costume over SB's.
                local plan=lily.plan()
                if plan and plan.body and mesh_of(body)==plan.body.mesh then lily.off() else new_lily() end
                lily_on=nil
                log("lily: SB's own Lily back on "..Studio.LILY)
            else
                if not mesh_of(body) then return end -- Lily not shown: nothing put on until SB gives her a mesh.
                if clock()<lily_retry then return end
                if o.packs then o.packs() end
                local ok,why=lily.wear({{fit=want}})
                if not ok then
                    lily_retry=clock()+Studio.FIND
                    if lily_failed~=want then lily_failed=want; log('lily: '..want..' not shown: '..tostring(why)) end
                    return
                end
                lily_on,lily_failed=want,nil
                log('lily: preview '..want..' on '..Studio.LILY)
            end
        elseif lily_on then
            local plan=lily.plan()
            local m=mesh_of(body)
            if m and plan and plan.body and m~=plan.body.mesh then lily.again() end -- SB dressed her again.
        end
        local parts,key
        if lily_on then
            parts=lily.parts()
            if not parts then return end
            key='look '..tostring(lily.applied())
            local again=key~=lily_painted
            lily_painted=key
            lily_options(parts,again)
            lily_colour(tinted(parts,false,lily.applied(),'lily'),again)
        else
            parts=stock_parts(body,'lily')
            key='stock '..parts_key(parts)
            local again=key~=lily_painted
            lily_painted=key
            lily_colour(parts,again)
        end
    end
    local self={}
    -- The studio EVE dressed with choices (closet/dress.lua's list); nil gives SB's own look back and nothing is put on
    -- again. true and the line, or false and why ('no studio': none found).
    function self.show(c)
        if c==nil then
            choices=nil
            if live() then dress.off() end
            return true,'studio: SB look'
        end
        if not studio() then
            if not said then said=true; log('studio: no studio ('..Studio.CLASS..' with StudioTag '..Studio.TAG..')') end
            return false,'no studio'
        end
        said=false
        local ok,why=dress.wear(c)
        if not ok then return false,why end
        choices=c
        return true,why
    end
    function self.showing() return choices end
    -- The studio actor (the kept one, else a walk at most once a FIND s), or nil: closet/equip/camera.lua's.
    function self.actor() return studio() end
    -- Each tick: the shown look's components dumped once per mesh when it changes, Lily's look (her own dress and
    -- painters), then EVE's: put on (a new studio) or put on again (SB changed a component the plan set), painted by
    -- the studio's painters, from scratch after each new look (its materials and curves are new). With no look of
    -- ours: Global colours on SB's own studio look (a stock Nano Suit); the layers' ticks serve the real EVE.
    -- A walk for the studio only while the page shows a look of ours or Lily's list (choices, lily_hover): a saved
    -- Lily choice alone never walks (FindAllOf walks every object; the tick runs each frame, menu open or not).
    function self.tick()
        local a=(choices or lily_hover~=nil) and studio() or live()
        if not a then return end
        local sig=tostring(mesh_of(U.valid(body_of(a)) or {}))..'|'..tostring(mesh_of(U.valid(lily_of(a)) or {}))
        if sig~=look_sig then look_sig=sig; scan_actor(a,'look') end
        lily_tick(a)
        if not choices then
            local parts=stock_parts(body_of(a),'eve')
            local key='stock '..parts_key(parts)
            local again=key~=stock_painted
            stock_painted,painted=key,nil
            paint_colour(parts,again)
            return
        end
        stock_painted=nil
        if not scanned then scanned=true; pcall(scan_actor,a,'studio') end
        local ok,why=true,nil
        if not dress.plan() then ok,why=dress.wear(choices) elseif differs(a) then ok,why=dress.again() end
        if not ok then
            if not again_said then again_said=true; log('studio: not dressed again: '..tostring(why)) end
            return
        end
        again_said=false
        local parts=dress.parts()
        if not parts then return end
        local gen=dress.applied()
        local key,colour=tostring(gen),nil
        if dress.plan().body then colour=tinted(parts,false,gen,'eve') else
            -- A look with no body (game log 30 Nov 2026 19:17): SB's suit on Mesh_Body is a stock look, tinted as one.
            -- dress.parts()'s first part is that body with no slot (its mesh at wear time): SB's suit of now instead.
            colour=stock_parts(body_of(a),'eve')
            key=key..' stock '..parts_key(colour)
            for _,p in ipairs(tinted({table.unpack(parts,2)},false,gen,'eve')) do colour[#colour+1]=p end
        end
        local again=key~=painted
        painted=key
        paint_options(parts,again)
        paint_colour(colour,again)
        paint_shape(parts,again)
    end
    -- Lily's preview: a fit (our row on her Clothes list), false (SB's row: SB's own Lily), nil (off her list: her
    -- closet choice). Shown at the next tick, on Lily_Mesh_Body only: a Lily outfit is never dressed on EVE.
    function self.lily(fit) lily_hover=fit end
    -- Lily's closet choice (display only, kept in its own file): a fit worn, nil gives SB's own Lily back.
    function self.lily_wear(fit)
        lily_worn=fit
        local saved,why
        if fit then saved,why=store.save(fit) else saved,why=store.clear() end
        if saved==false then log('lily: closet file not written: '..tostring(why)) end
        log(fit and ('lily: worn '..fit) or "lily: worn none: SB's own Lily back")
        if fit and not world_said then
            world_said=true
            -- No world Lily actor or component is proven (lily-tint-facts 6): only the studio's Lily_Mesh_Body.
            log('lily: only the studio shows her closet choice: no world Lily is proven')
        end
        return true,fit and ('closet: Lily wears '..fit) or "closet: SB's own Lily"
    end
    function self.lily_worn() return lily_worn end
    -- How many slots of the stock look on the side shown (Lily on her Clothes list, else EVE) have a tint parameter
    -- (nil: none read yet): closet/equip/page_model.lua's Global colours, else its no-tint line.
    function self.stock_tints() return stock_n[lily_hover~=nil and 'lily' or 'eve'] end
    -- The studio and its dress state dropped, nothing shown; no engine call (SB's own look comes back with its next
    -- dress of the studio).
    -- Nearby preview meshes (the GameMenu studio, then any living skeletal mesh whose path or owner names Lily,
    -- a Comrade or a Partner). Called once from the Equipment page on Lily's Clothes (notes 22 and 23).
    function self.scan(tag)
        tag=tag or 'scan'
        local a=studio()
        if a then scan_actor(a, tag) end
        -- Always log every nearby preview mesh, even with no name hit (notes 23, 35): the Batch 6 log had
        -- no lily-hit line because the walk ran only on a region page, and name filters hid everything else.
        local seen,hits,cap=0,0,40
        pcall(function()
            U.each(FindAllOf('SkeletalMeshComponent') or {}, function(_, c)
                c=U.valid(c)
                if not c then return end
                seen=seen+1
                local n=(mesh_of(c) or '')..' '..full_name(c)
                local hit=n:find('Lily',1,true) or n:find('LILY',1,true) or n:find('Comrade',1,true)
                    or n:find('Partner',1,true) or n:find('OffDuty',1,true) or n:find('Off_Duty',1,true)
                if hit then
                    hits=hits+1
                    dump_materials(c, tag..'-hit')
                elseif seen<=cap then
                    log(tag..': mesh '..seen..' '..n)
                end
            end)
        end)
        log(tag..': scanned '..seen..' mesh(es), '..hits..' name-hit(s)'
            ..(seen>cap and (', first '..cap..' listed') or ''))
    end
    function self.forget()
        actor,named,choices=nil,nil,nil
        make()
    end
    -- coop off: SB's own look back on a studio that still lives, then forgotten.
    -- coop off: the stock tints given back (each colour painter's empty paint), then SB's own look back on a studio
    -- that still lives (EVE's and Lily's), then forgotten.
    function self.stop()
        if live() then
            paint_colour({},false)
            lily_colour({},false)
            lily.stop()
            dress.stop()
        end
        self.forget()
    end
    return self
end

return Studio
