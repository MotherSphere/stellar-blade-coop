-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The tint parameters of SB's own materials: which vector parameter Global colours write on each material slot of a
-- stock look (SB's Nano Suit, Lily's costume). The Equipment page's studio (closet/equip/studio.lua) and the world EVE
-- (Tints.world below) read them. A slot whose material names none is left out of a stock paint (strict).
-- Tints.world paints the palette (closet/colour.lua's painter) on SB's suit on the world EVE's body while she wears no
-- closet body: only when the suit, its component or the palette changes. It gives SB's values back before a closet
-- body goes on (dress unpaint), while the dress is paused or stopped, while a game look (Tachy Mode) is on, at colours
-- off (the palette's empty paint) and at coop off.
local U=require('core.unreal')
local Made=require('closet.head.made')
local Pace=require('closet.pace')
local Tints={}
-- The tint parameters read on the studio's materials (game log 30 Nov 2026): BaseTint (CH_P_EVE_46, MA_Skin_EVE,
-- MA_NPC_01_Upper_2), Base Color Tint (MI_CH_P_EVE_Fusion_Suit03), Tint (MA_CH_NPC_01_Cloth). The first one a
-- material has is the one Global colours write.
Tints.TINTS={'BaseTint','Base Color Tint','Tint'}
-- SB's master suit materials that have 'Base Color Tint': 92 instances on them override it (game log 30 Nov 2026,
-- 19:14). An instance can override only a parameter its master has. A stock suit whose instance does not override it
-- (CH_P_EVE_Bayonetta_01: no tint name in its arrays) still has it through the master.
Tints.MASTERS={['MA_CH_Standard_Ver03']='Base Color Tint',['MA_CH_Standard_Cloth_Ver02']='Base Color Tint'}
-- Parents of her skin and hair (MA_Skin_EVE, MA_CH_Hair: Lily_Mesh_Body slots 0 and 3, game log 30 Nov 2026): Global
-- colours leave those slots.
Tints.SKIP={'MA_Skin','MA_CH_Hair'}

function Tints.mesh_of(c) local m=U.valid(c.SkeletalMesh); return m and Made.path_of(m) or nil end
function Tints.full_name(x)
    local n
    pcall(function() n=U.text(x:GetFullName()) end)
    return n or '?'
end
function Tints.address(c)
    local ok,at=pcall(U.address,c)
    return ok and at or Tints.full_name(c)
end
-- How many material slots a component has: GetNumMaterials, else its mesh's Materials, else GetMaterial until nil.
function Tints.slot_count(c)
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
-- Perf round 8 (run22: 'eve steps: tinted 21.0', one slot's read on a new material instance): the names, order and
-- parent chain of an asset parent (a /Game/ path, not a subobject) are kept for the Lua load. An asset's parameter
-- arrays do not change in game; a dynamic instance (/Engine/Transient) is read each time.
local params_kept,params_n={},0
local function asset_path(p) return type(p)=='string' and p:find('^/Game/') and not p:find(':',1,true) end
function Tints.params(mat,depth)
    depth=depth or 1
    local names,order,parents={},{},{}
    local m=U.valid(mat)
    if not m then return names,order,parents end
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
    if p and depth<8 then -- At most 8 materials down the chain.
        local pp=Made.path_of(p)
        parents[1]=pp or Tints.full_name(p)
        local kept=asset_path(pp) and params_kept[pp]
        if not kept then
            local _,o2,p2=Tints.params(p,depth+1)
            kept={o2,p2}
            if asset_path(pp) then
                if params_n>=256 then params_kept,params_n={},0 end
                params_kept[pp],params_n=kept,params_n+1
            end
        end
        for _,k in ipairs(kept[1]) do if not names[k] then names[k]=true; order[#order+1]=k end end
        for _,x in ipairs(kept[2]) do parents[#parents+1]=x end
    end
    return names,order,parents
end
-- Global colours never tint her skin (Schizo, 1 Dec 2026: on Planet Diving Suit (7th), CH_P_EVE_09 on master
-- MA_CH_P_EVE_09, one slider recoloured her skin). On a stock look a material whose name, parent chain or a parameter
-- name holds 'skin' (MA_Skin_EVE; ML_STK_SkinTint beside BaseTint on MA_CH_P_EVE_34_BB) is left out: no suit-only tint
-- parameter is proven on such a material. A pack's own slots keep their roles (closet/colour.lua SLOTS).
local function skinny(t) return type(t)=='string' and t:lower():find('skin',1,true)~=nil end
-- A slot's tint parameter (Tints.TINTS, the first its material has), or nil; 'skip' for her skin or hair. strict (a
-- stock look): any skin sign leaves the slot out. The second result says what was read: {mat, parents, params, why}.
-- K2_GetVectorParameterValue answers (0,0,0,1) for a name the material lacks (closet/colour.lua's comment): a
-- material whose arrays name none is asked that way, a heuristic only.
function Tints.tint_of(c,index,strict)
    local mat
    pcall(function() mat=U.valid(c:GetMaterial(index)) end)
    if not mat then return nil,{why='no material'} end
    local names,order,parents=Tints.params(mat)
    local seen={mat=Made.path_of(mat) or Tints.full_name(mat),parents=parents,params=order}
    local chain={seen.mat}
    for _,p in ipairs(parents) do chain[#chain+1]=p end
    for _,p in ipairs(chain) do
        for _,s in ipairs(Tints.SKIP) do if p:find(s,1,true) then seen.why='skin or hair: '..p return 'skip',seen end end
    end
    if strict then
        for _,p in ipairs(chain) do if skinny(p) then seen.why='skin: '..p return 'skip',seen end end
        for _,k in ipairs(order) do if skinny(k) then seen.why='skin param: '..k return 'skip',seen end end
    end
    for _,t in ipairs(Tints.TINTS) do if names['vec:'..t] then return t,seen end end
    for _,p in ipairs(parents) do
        for m,t in pairs(Tints.MASTERS) do if p:find(m,1,true) then return t,seen end end
    end
    for _,t in ipairs(Tints.TINTS) do
        local ok,v=pcall(function() return mat:K2_GetVectorParameterValue(FName(t)) end)
        if ok and type(v)=='table' and tonumber(v.R) and not (v.R==0 and v.G==0 and v.B==0 and v.A==1) then
            return t,seen
        end
    end
    seen.why='no tint parameter'
    return nil,seen
end
-- A key of what a stock paint covers: a new key paints from scratch (again), so a slot of an old mesh is never
-- given its old material back on a new mesh.
function Tints.parts_key(parts)
    local bits={}
    for _,p in ipairs(parts) do bits[#bits+1]=tostring(Tints.address(p.c))..'='..tostring(p.mesh) end
    return table.concat(bits,';')
end

-- o: {log, fits (closet/fits.lua: a stock fit's Outfit names the line), label (the line's word, default 'stock')}.
-- Returns {tinted, stock_parts, stock_n}.
function Tints.new(o)
    local log=o.log or function() end
    local label=o.label or 'stock'
    local self={stock_n={}} -- [side]: slots with a tint parameter in the last stock read.
    -- The parts as the colour painter takes them, each body slot with the tint parameter its material has (tints) and
    -- her skin and hair left out. strict (a stock look): a slot with no tint parameter is left out too. Read once per
    -- component, mesh, slots and gen (dress.applied: a new look's materials). A stock part (no fit, or a stock fit)
    -- says what it found once ('colour: <label> ...'); stock_n[side] keeps its count for the Colour and options page.
    local tint_cache,cached={},0
    -- Perf round 7 (run21: about 39 slots read in the 1747 ms studio tick): a read stopped at closet/pace.lua's budget
    -- (asked before each slot but a call's first) is kept here by its key and goes on at the next call; that call
    -- answers nil. Outside a span every read runs through.
    local reading={}
    local slots_said={} -- Meshes whose slot line was said this Lua load.
    function self.tinted(parts,strict,gen,side)
        local out,worked={},false
        for _,p in ipairs(parts or {}) do
            local c=p.c and U.valid(p.c)
            if p.head or not c then out[#out+1]=p else
                local idx={}
                for index in pairs(p.slots) do idx[#idx+1]=index end
                table.sort(idx)
                local key=tostring(Tints.address(c))..'|'..tostring(p.mesh)..'|'..table.concat(idx,',')..'|'
                    ..tostring(strict)..'|'..tostring(gen)
                local t=tint_cache[key]
                if not t then
                    t=reading[key] or {slots={},tints={},names={},n=0,read={},at=0}
                    reading[key]=nil
                    for k=t.at+1,#idx do
                        if worked and Pace.over() then reading[key]=t; return nil end
                        worked,t.at=true,k
                        local index=idx[k]
                        local name,seen=Tints.tint_of(c,index,strict)
                        t.read[#t.read+1]=('%d %s: %s%s -> %s'):format(index,tostring(p.slots[index]),
                            tostring(seen and seen.mat or '?'),
                            seen and seen.parents and #seen.parents>0 and ' < '..table.concat(seen.parents,' < ') or '',
                            name and name~='skip' and name or tostring(seen and seen.why or 'none'))
                        if name=='skip' then name=false end
                        if name then
                            t.slots[index],t.tints[index]=p.slots[index],name
                            t.n=t.n+1
                            if not t.names[name] then t.names[name]=true; t.names[#t.names+1]=name end
                        elseif name==nil and not strict then t.slots[index]=p.slots[index] end
                    end
                    if cached>=64 then tint_cache,cached,reading={},0,{} end
                    tint_cache[key],cached=t,cached+1
                    local f=p.fit and o.fits and o.fits.get and o.fits.get(p.fit)
                    if not p.fit or (f and f.Origin=='original') then
                        log(('colour: %s %s on %s: %d param(s)%s'):format(label,tostring(f and f.Outfit or p.mesh),
                            Tints.full_name(c),t.n,t.n>0 and ' '..table.concat(t.names,', ') or ', no tint parameter'))
                        -- Each slot once a mesh: slot, closet slot (FullOutfit: Primary), material < parents -> the
                        -- parameter painted, or why none.
                        local m=tostring(p.mesh)
                        if not slots_said[m] then
                            slots_said[m]=true
                            log(('colour: %s slots of %s (FullOutfit takes Primary): %s'):format(label,m,
                                table.concat(t.read,'; ')))
                        end
                        t.stock=true
                    end
                end
                if t.stock then self.stock_n[side]=t.n end
                out[#out+1]={c=c,fit=p.fit,mesh=p.mesh,slots=t.slots,tints=t.tints}
            end
        end
        return out
    end
    -- A stock look's parts on c (every slot FullOutfit, tinted strictly). c with no mesh or no slot (SB's clear between
    -- two cursor applies): no part.
    function self.stock_parts(c,side)
        c=U.valid(c)
        local n=c and Tints.slot_count(c) or 0
        if n<=0 then return {} end
        local slots={}
        for i=0,n-1 do slots[i]='FullOutfit' end
        return self.tinted({{c=c,fit=nil,mesh=Tints.mesh_of(c),slots=slots}},true,'stock',side)
    end
    return self
end

-- The world EVE's stock paint. o: {log, fits, dress (closet/dress.lua's: parts, plan), colour (closet/colour.lua's:
-- painter), her=fn -> EVE or nil (default the player pawn when EVE), game_looks (closet/dress.lua's GAME_LOOKS),
-- room=fn -> bool (round 21: whether the closet pass has room for a new suit's read; none: always)}. Returns {tick,
-- unpaint, stop}.
Tints.ROOM_WAIT=30
function Tints.world(o)
    local tints=Tints.new({log=o.log,fits=o.fits,label='world stock'})
    -- Read in pcall (main/ui.lua's way): no player, no EVE.
    local function player_eve() return U.her(U.valid(require('UEHelpers').GetPlayer())) end
    local her=o.her or function()
        local ok,eve=pcall(player_eve)
        return ok and eve or nil
    end
    local paint=o.colour.painter()
    -- What the last paint covered (painted.c, .mesh, .key; kept, its fields set again), painted_on false while nothing
    -- is painted.
    local painted,painted_on={},false
    -- The body's and mesh's addresses at the last stock read, the mesh path, that read and its key. Perf round 4 (run18:
    -- about 3.8 KB of garbage a closet pass idle on the grid): a tick on the same body and mesh builds no string or table.
    local sig_b,sig_m,path,parts,key=nil,nil,nil,{},nil
    local room_waits,room_said=0,false -- Round 21: passes a new suit's read waited for room; its line said.
    local self={}
    -- SB's values back: given back while the body still wears the mesh painted, else only forgotten (a new mesh:
    -- an old material never goes on it).
    local function give_back()
        if not painted_on then return end
        local c=U.valid(painted.c)
        paint({},not (c and Tints.mesh_of(c)==painted.mesh))
        painted_on=false
    end
    function self.unpaint() sig_b,sig_m=nil,nil; give_back() end
    -- Each frame after the colour layer's tick: SB's suit painted while no closet body is worn.
    function self.tick()
        local plan=o.dress.plan()
        if plan and plan.body then return self.unpaint() end -- A closet body: its parts never read.
        local eve=o.dress.parts() and her()
        local body=eve and U.valid(eve.Mesh)
        local mesh=body and U.valid(body.SkeletalMesh)
        if not mesh then return self.unpaint() end
        local b,m=Tints.address(body),Tints.address(mesh)
        if b~=sig_b or m~=sig_m then
            -- Round 21 (run37a 19:18:29.48: 'restore 14.0, packs 1.0, world tint 4.0, lily world 2.0' in a 21 ms
            -- pass at a world entry): a new suit's read and first paint wait for a pass with room (o.room:
            -- closet/wiring.lua's), Tints.ROOM_WAIT passes at most.
            if o.room and not o.room() and room_waits<Tints.ROOM_WAIT then
                room_waits=room_waits+1
                return
            end
            if room_waits>0 and not room_said and o.log then
                room_said=true
                o.log('closet world tint: a new suit read and painted in a pass with room (round 21)')
            end
            room_waits=0
            sig_b,sig_m,path=b,m,Made.path_of(mesh)
            if path and not (o.game_looks or {})[path] then
                parts=tints.stock_parts(body,'world')
                key=Tints.parts_key(parts)
            end
        end
        if not path or (o.game_looks or {})[path] then return give_back() end -- Read again only on a new mesh.
        paint(parts,not painted_on or painted.key~=key)
        painted.c,painted.mesh,painted.key,painted_on=body,path,key,true
    end
    -- coop off: SB's values back, then nothing kept.
    function self.stop() self.unpaint() end
    return self
end

return Tints
