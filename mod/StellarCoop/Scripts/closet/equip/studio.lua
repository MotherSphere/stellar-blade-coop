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

local function body_of(studio) return studio.MeshBody end -- [V pass2] MeshBody +0x358, Mesh_Body.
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
-- painter), parts=bool (the PARTS pick, default false), find=fn -> actor|nil (default: FindAllOf above), clock}.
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
    -- The studio's own painters: the colour and shape ones ask the options painter's answers (owns, holds, shaped).
    local paint_options,answers=o.options.painter()
    local paint_colour=o.colour.painter(answers)
    local paint_shape=o.shape.painter(answers)
    -- The kept studio while it lives under its full name, else nil. No walk.
    local function live()
        local a=U.valid(actor)
        if a and U.text(a:GetFullName())==named then return a end
    end
    local dress,head
    -- A fresh dress and head: no state of an earlier studio, no engine call.
    local function make()
        local function never() return false end
        head=Head.new({log=log,fits=o.fits,her=live,body=body_of,names=Studio.NAMES,paused=never,clock=clock})
        dress=Dress.new({log=log,her=live,body=body_of,watch=false,parts=o.parts==true,head=head,fits=o.fits,
            packs=o.packs,toggles=o.toggles,clock=clock,paused=never,busy=function() return nil end})
        painted=nil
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
    -- The live studio body's material slots as FullOutfit (Global colours Primary) when SB's own look is showing.
    -- Game check of aae42b6a: sliders moved on a stock Nano Suit but the studio was not painted (tick returned
    -- early when choices was nil). 'Base Color Tint' is the palette's cloth parameter (closet/colour.lua).
    local function stock_body_parts(a)
        local body=U.valid(body_of(a))
        if not body then return nil end
        local n=0
        pcall(function() n=body:GetNumMaterials() or 0 end)
        if n<=0 then
            pcall(function()
                local m=body.SkeletalMesh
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
                    if U.valid(body:GetMaterial(i)) then n=i+1 else break end
                end
            end)
        end
        if n<=0 then return nil end
        local slots={}
        for i=0,n-1 do slots[i]='FullOutfit' end
        return {{c=body,fit=nil,mesh=mesh_of(body),slots=slots}}
    end
    local function full_name(x)
        local n
        pcall(function() n=U.text(x:GetFullName()) end)
        return n or '?'
    end
    -- One-shot names of vector, scalar and texture parameters on a mesh component's materials. 'Base Color Tint'
    -- was a guess that did not change a stock suit or Lily in game (7fa3a457).
    local function dump_materials(c, tag)
        c=U.valid(c)
        if not c then return end
        local path=mesh_of(c) or full_name(c)
        local key=(tag or '')..':'..tostring(path)
        if dumped_mats[key] then return end
        dumped_mats[key]=true
        local n=0
        pcall(function() n=c:GetNumMaterials() or 0 end)
        if n<=0 then
            dumped_mats[key]=nil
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
        if n<=0 then
            log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' 0 slot(s) on '..full_name(c)
                ..' (will try again)')
            return
        end
        log('studio: material dump '..tostring(tag)..' mesh '..tostring(path)..' '..n..' slot(s) on '..full_name(c))
        for i=0,math.max(n-1,0) do
            local mat
            pcall(function() mat=U.valid(c:GetMaterial(i)) end)
            if mat then
                local names={}
                local function collect(arr, kind)
                    pcall(function()
                        U.each(arr or {}, function(_, e)
                            e=U.value_of(e)
                            local info=e and U.value_of(e.ParameterInfo)
                            local nm=info and (U.text(info.Name) or U.text(info.ParameterName))
                            if nm and nm~='' then names[#names+1]=kind..':'..nm end
                        end)
                    end)
                end
                collect(mat.VectorParameterValues, 'vec')
                collect(mat.ScalarParameterValues, 'sca')
                collect(mat.TextureParameterValues, 'tex')
                local parent
                pcall(function() parent=mat.Parent and Made.path_of(mat.Parent) end)
                log('studio: material '..tag..' slot '..i..' '..(Made.path_of(mat) or full_name(mat))
                    ..(parent and (' parent '..parent) or '')
                    ..(#names>0 and (' params '..table.concat(names, ', ')) or ' params (none read)'))
            end
        end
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
        pcall(function()
            local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
            local comps=cls and a:GetComponentsByClass(cls)
            U.each(comps or {}, function(_, c) dump_materials(c, tag) end)
        end)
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
    -- Each tick while a look is shown: put on (a new studio) or put on again (SB changed a component the plan set),
    -- then painted by the studio's painters, from scratch after each new look (its materials and curves are new).
    function self.tick()
        if not choices then
            -- Global colours on SB's own studio look (a stock Nano Suit): the layers' ticks serve the real EVE.
            local a=live()
            if not a then return end
            local parts=stock_body_parts(a)
            if parts then
                dump_materials(body_of(a),'stock-body')
                paint_colour(parts,false)
            end
            return
        end
        local a=studio()
        if not a then return end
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
        local again=gen~=painted
        painted=gen
        paint_options(parts,again)
        paint_colour(parts,again)
        paint_shape(parts,again)
    end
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
    function self.stop()
        if live() then dress.stop() end
        self.forget()
    end
    return self
end

return Studio
