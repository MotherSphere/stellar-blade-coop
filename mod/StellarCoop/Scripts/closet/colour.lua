-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Copies online/partner/puppet.lua's dynamic instance code (tint: CreateDynamicMaterialInstance with the slot's own
-- material and FName('None'), then SetVectorParameterValue with {R,G,B,A}, in a pcall; plain: SetMaterial with the
-- material from before; value_name's FNames made once).
-- Stellar Closet's colour layer (coop closet colour, the menu's Colour tab): one palette over every piece worn. Four
-- roles: Primary (main garments), Secondary (gloves, shoes, bands, straps, belts), Accent (jewellery, piercings,
-- rings, metal trims) and Glow (emissive). Each is off (the pack's own colours) or on with its own colour: linear R, G
-- and B in 0..1, which the Colour tab's Red, Green and Blue sliders set in STEPs (a role turned on for the first time
-- starts at DEFAULT; a role turned off keeps its colour for the next on). A material slot's
-- role is the role of the closet slot its piece sits in (Colour.SLOTS lists every closet/slots.lua slot; head slots
-- never take a role; a pack suit
-- worn whole: its PieceHints' slot, else FullOutfit, closet/dress.lua's parts), so mixed
-- outfits from different packs share one palette. Primary, Secondary and Accent set 'Base Color Tint' to the colour
-- (the slot's alpha kept), or the parameter a part's tints name for that slot ({[index]=name}: closet/equip/studio.lua
-- names BaseTint, Base Color Tint or Tint as read on a stock suit's material). Glow sets 'EmissiveColor' on the slots of its own role (Dermal: body glows) whose glow is on
-- (not black): the colour times the glow's brightness (its largest channel), alpha kept. A slot whose glow is off keeps
-- it off. The glow of a piece in another role's slot (a jacket's, a watch's) keeps the pack's colour.
-- tick (each frame, on the game thread, menu open or not) puts the palette on when dress.applied() changes (the dress
-- made its materials and components again: the closet's instances went with them) and when the palette changes. On
-- each shown material slot of each worn component (dress.parts()) that a set role reaches:
-- CreateDynamicMaterialInstance with the slot's material (an instance already there is reused), then the role's values
-- set, each parameter's value read once before its first write. A slot no set role reaches any more gets its values
-- and its material from before back.
-- Nothing while the dress is paused (Tachy Mode) or stopped (an outside fight): the body wears another look.
-- The palette is kept in coop-closet-colour.txt (link.store) as words, one a role with a colour
-- (primary=on:0.515,0.007,0.021 glow=off:0.888,0.888,0.888), apart from the look. It is read once at new: it survives a
-- restart. A word of the swatch file before (primary=crimson) reads as that swatch's colour, on. off() (Reset Stellar
-- Closet, coop closet colour off) turns every role off, forgets the colours and clears the file. stop() (coop off)
-- forgets the instances: the dress's off gave the body its own materials back and removed the added components.
-- A slot whose pack colour control is set away from the pack's colour (o.options.owns, closet/options.lua) belongs to
-- the options layer: the palette never paints it; a record of the palette's there is forgotten, its material and
-- instance left as they are. A slot whose control is on the pack's colour (o.options.holds) gets the palette on the
-- instance both layers write: a role turned off gives back its values only, never the material (the options layer's
-- values are on that instance). tick also paints again after each options paint (o.options.revision): a slot set
-- back to the pack's colour gets the palette at once.
-- o: {dress=closet/dress.lua's (applied, parts), store=link.store(Colour.FILE), log=, options=closet/options.lua's
-- or nil}.
--
-- The game's parts, read in Ghidra (SB-Win64-Shipping.exe, build 26123051) on 26 Nov 2026:
--   UPrimitiveComponent.CreateDynamicMaterialInstance(ElementIndex int32, SourceMaterial, OptionalName FName) ->
--     MaterialInstanceDynamic: native entry 0x14662ae80 (name 0x146527a58), exec 0x1448f4660 (reads the three, calls
--     vtable +0x5b0), body FUN_1440e9330: a SourceMaterial is set on the slot first (vtable +0x590, SetMaterial's);
--     then the slot's material (vtable +0x588, GetMaterial's) is given back when it is a MaterialInstanceDynamic
--     (FUN_140f8cdf0's class) already, else a new instance of it is made (FUN_14430e740, outer the component) and set
--     on the slot. No material: null.
--   UPrimitiveComponent.SetMaterial(ElementIndex int32, Material): native entry 0x14662b380 (name 0x1466244c8), exec
--     0x1448f4c20 -> vtable +0x590. GetMaterial(ElementIndex int32) -> MaterialInterface: native entry 0x14662af60
--     (name 0x146623118), exec 0x1448f4d90 -> vtable +0x588.
--   UMaterialInstanceDynamic.SetVectorParameterValue(ParameterName FName, Value FLinearColor): native entry 0x1465e0ff0
--     (name 0x146578140), exec 0x144883770 -> FUN_14430d370 with {Name, Association 2, Index -1}: it adds or changes
--     the instance's own value (array +0xf0, 0x30 a value) and returns early when the value is the same. It never asks
--     whether the material has the parameter: a piece without it keeps its look, with no error.
--   UMaterialInstanceDynamic.K2_GetVectorParameterValue(ParameterName FName) -> FLinearColor: native entry 0x1465e0f80
--     (name 0x1465dd478), exec 0x144883460: the instance's own value, else its Parent's (+0xd0, virtual +0x3c8), else
--     (0,0,0,1). A parameter the material lacks answers (0,0,0,1): its glow reads as off.
-- The parameter names are pack data (the installed packs' *.dekcns.json VectorControls, read 26 Nov 2026): 'Base Color
-- Tint' is the cloth tint of 446 controls in 37 packs, 'EmissiveColor' the glow of 117 controls in 15 packs.
local U=require('core.unreal')
local Slots=require('closet.slots')
local Pace=require('closet.pace')
local Colour={}
Colour.FILE='coop-closet-colour.txt'
Colour.ROLES={'primary','secondary','accent','glow'} -- The Colour tab's rows, in order.
Colour.USE='Use: coop closet colour <primary|secondary|accent|glow> <on|off|swatch|<r> <g> <b>> | '..
    'coop closet colour off (r, g, b: 0-255)'
Colour.CHANNELS={'r','g','b'} -- The sliders under a role that is on, in order.
Colour.STEP=1/20 -- A slider's step in 0..1, as closet/options.lua's colour channels.
Colour.DEFAULT={R=0.888,G=0.888,B=0.888} -- A role's colour at its first on: the white swatch, which keeps the look.
-- Named colours (coop closet colour <role> <swatch>, the options layer's swatch cycle, the swatch file before): linear
-- RGB (the sRGB colour after each, decoded), picked to read well as a tint on cloth. White and black stay off the ends
-- of the scale, so a texture keeps its detail.
Colour.SWATCHES={
    {'white',0.888,0.888,0.888}, -- sRGB 242,242,242
    {'black',0.010,0.010,0.010}, -- sRGB 26,26,26
    {'charcoal',0.042,0.042,0.045}, -- sRGB 58,58,60
    {'silver',0.527,0.527,0.578}, -- sRGB 192,192,200
    {'gold',0.745,0.456,0.080}, -- sRGB 224,180,80
    {'crimson',0.515,0.007,0.021}, -- sRGB 190,20,40
    {'wine',0.156,0.007,0.021}, -- sRGB 110,20,40
    {'rose',0.791,0.262,0.352}, -- sRGB 230,140,160
    {'violet',0.188,0.045,0.456}, -- sRGB 120,60,180
    {'navy',0.007,0.013,0.080}, -- sRGB 20,30,80
    {'azure',0.021,0.223,0.791}, -- sRGB 40,130,230
    {'teal',0.007,0.223,0.223}, -- sRGB 20,130,130
    {'emerald',0.007,0.262,0.061}, -- sRGB 20,140,70
    {'sand',0.644,0.485,0.262}, -- sRGB 210,185,140
}
-- Every closet/slots.lua slot, once: the role whose colour it takes. none: her skin, what is painted on it, her own
-- head parts, nails and the weapon keep their colours.
Colour.SLOTS={
    primary={'SkinSuit','UndergarmentTop','UndergarmentBottom','Chest','Pants','Outerwear','Cape','Headwear',
        'FullOutfit'},
    secondary={'Legs','Shoes','Gloves','Sleeves','Belt','Garter','ThighStraps','ChestHardware','Armbands','Mask'},
    accent={'Collar','Necklace','NippleL','NippleR','Navel','BraceletL','BraceletR','Rings','ClitPiercing',
        'LabiaPiercing','AnalPlug','AnkletL','AnkletR','HairAccessory','Glasses','EarringL','EarringR','BrowPiercing',
        'NosePiercing','SeptumPiercing','LipPiercing','TonguePiercing'},
    glow={'Dermal'},
    none={'BaseBody','SkinTone','TanLines','SkinShine','TattooFull','TattooChest','TattooStomach','TattooBack',
        'TattooShoulders','TattooUpperArm','TattooForearm','TattooHand','Fingernails','TattooHips','TattooLowerBack',
        'TattooButt','PubicHair','Anus','TattooPubic','TattooThigh','TattooCalf','TattooFoot','Toenails','Face','Hair',
        'Ponytail','Ears','Eyes','Makeup','FaceTattoo','Weapon'},
}
local ROLE,IS_ROLE={},{}
for role,list in pairs(Colour.SLOTS) do
    -- The four roles stay body roles: a head slot (Slots.group) never takes one, whatever list it is in.
    for _,id in ipairs(list) do ROLE[id]=role~='none' and Slots.group(id)~='head' and role or nil end
end
for _,role in ipairs(Colour.ROLES) do IS_ROLE[role]=true end
local TINT,GLOW='Base Color Tint','EmissiveColor'
local round18=false -- Perf round 18's line said this Lua load.
local names={} -- FNames by text, made at their first use (puppet.lua's value_name; three names only).
local function fname(text)
    names[text]=names[text] or FName(text)
    return names[text]
end

-- A slot's role, nil for none.
function Colour.role(slot) return ROLE[slot] end

-- A Global role -> the pack VectorControl ParamName it should write (note 30).
-- Primary maps to Root Color / RootColor, Secondary to Tip Color / TipColor, when those controls exist.
-- Accent and Glow map only when a control of that name exists. Names are compared without spaces or case.
local function norm_param(s)
    return (tostring(s or ''):lower():gsub('[^%w]',''))
end
Colour.MAP_NAMES={
    primary={'rootcolor','rootcolour','primary'},
    secondary={'tipcolor','tipcolour','secondary'},
    accent={'accent','accentcolor','accentcolour'},
    glow={'glow','emissivecolor','emissivecolour'},
}
function Colour.maps_for(fit)
    local f=type(fit)=='table' and fit or require('closet.fits').get(fit)
    local ctrls=f and f.Controls and f.Controls.VectorControls
    local out={}
    if type(ctrls)~='table' then return out end
    for _,role in ipairs(Colour.ROLES) do
        for _,c in ipairs(ctrls) do
            if type(c)=='table' and not out[role] then
                local names={norm_param(c.ParamName),norm_param(c.DisplayName)}
                for _,want in ipairs(Colour.MAP_NAMES[role]) do
                    for _,n in ipairs(names) do
                        if n==want then
                            out[role]=c.ParamName or c.DisplayName
                        end
                    end
                end
            end
        end
    end
    return out
end
-- A swatch's linear R, G, B; nothing for off or an unknown id.
function Colour.swatch(id)
    for _,s in ipairs(Colour.SWATCHES) do if s[1]==id then return s[2],s[3],s[4] end end
end
local function clamp(x) return math.max(0,math.min(1,x)) end
-- A channel value on the 1e-6 grid (as closet/options.lua's step), so steps add up without drift.
local function tidy(x) return math.floor(clamp(x)*1e6+0.5)/1e6 end
-- A channel as the file writes it: six decimals at most, trailing zeros cut, never an exponent (the reader takes
-- digits and a point only).
local function word(x) return (('%.6f'):format(x):gsub('0+$',''):gsub('%.$','')) end

function Colour.new(o)
    local dress,log=o.dress,o.log or function() end
    local store=o.store or {save=function() end,load=function() end,clear=function() end}
    local self={}
    local palette={} -- Role -> {on=bool, R, G, B}; a role left out is off with no colour yet.
    -- 'part:index' (dress.parts()'s order, the same until applied() changes) -> {c, index, original, mid,
    -- was={[name]=the value before}, set={[name]=the closet's value while it is on}}.
    local tick_state={slots={}} -- The tick's painter's (self.painter gives a paint with slots of its own).
    -- The palette's words; applied(), the words, shown() and options.revision() as last put on.
    local wanted,seen,drawn,viewed,revised='',nil,nil,nil,nil
    local function words()
        local out={}
        for _,role in ipairs(Colour.ROLES) do
            local p=palette[role]
            if p then
                out[#out+1]=('%s=%s:%s,%s,%s'):format(role,p.on and 'on' or 'off',word(p.R),word(p.G),word(p.B))
            end
        end
        return table.concat(out,' ')
    end
    -- The palette from words (the file's form); a word that does not read is left out.
    local function parse(text)
        palette={}
        for role,value in (text or ''):gmatch('(%w+)=(%S+)') do
            local state,r,g,b=value:match('^(%a+):([%d.]+),([%d.]+),([%d.]+)$')
            r,g,b=tonumber(r),tonumber(g),tonumber(b)
            if not r then state,r,g,b='on',Colour.swatch(value) end -- The swatch file before.
            if IS_ROLE[role] and r and (state=='on' or state=='off') then
                palette[role]={on=state=='on',R=tidy(r),G=tidy(g),B=tidy(b)}
            end
        end
    end
    -- The file read once it reads (closet/presets.lua's rule): a read refused (a lock of another program, errno not 2)
    -- leaves the palette unread, logged once. It is read again before each change; until then a change is refused, so
    -- the file is never overwritten by the one role changed.
    local unread=false
    local function load()
        local line,why,code=store.load()
        if line==nil and code~=nil and code~=2 then
            if not unread then
                log('colour: '..Colour.FILE..' not read ('..tostring(why)..'): read again at the next change')
            end
            unread=true
            return false
        end
        if unread then log('colour: '..Colour.FILE..' read') end
        unread=false
        parse(line)
        return true
    end
    local UNREAD='closet: '..Colour.FILE..' is not read yet: try again'
    local function ready() return not unread or load() end
    load()
    wanted=words()
    local function keep()
        wanted=words()
        if wanted=='' then return store.clear() end
        local saved,why=store.save(wanted)
        if saved==false then log('colour: '..Colour.FILE..' not written: '..tostring(why)) end
    end
    -- The palette as words (closet/presets.lua's snapshot) and those words back: every role they leave out is off with
    -- no colour; kept in the file.
    function self.words() return words() end
    function self.wanted() return wanted end -- The palette's words as kept (no rebuild): the studio's signature.
    function self.take(text)
        if not ready() then return false,UNREAD end
        parse(text)
        keep()
        return true
    end

    -- The worn hair (or other head) fit's Global -> ParamName map, or empty.
    local function hair_maps()
        local choices=dress.choices and dress.choices()
        if not choices then return {} end
        local found={}
        for _,c in ipairs(choices) do
            local maps=Colour.maps_for(c.fit)
            for role,param in pairs(maps) do found[role]=param end
        end
        return found
    end
    -- A slot's dynamic instance (an instance already there is reused) and its material before; nil when the slot has
    -- no material or the engine refuses (said in the log). Perf round 18 (run35b 16:13:27: 'eve steps (ms): differs
    -- 2.0, colour 18.0', then 'colour 19.0', a row move with every role off): each slot a hair's maps reached got an
    -- instance and eight parameter reads, with nothing to write. No value is read here now: before() reads one at its
    -- first write.
    local function instance(c,index)
        local made,got=pcall(function()
            local original=U.valid(c:GetMaterial(index))
            if not original then return nil end
            local mid=U.valid(c:CreateDynamicMaterialInstance(index,original,fname('None')))
            if not mid then return nil end
            return {c=c,index=index,original=original,mid=mid,was={},set={}}
        end)
        if not made then log('colour: slot '..index..' not coloured: '..tostring(got)) end
        return made and got or nil
    end
    local function said18()
        if round18 then return end
        round18=true
        log("colour: an instance only where a value is written, each value read at its first write; a new look takes"
            .." a kept slot's instance again (perf round 18)")
    end
    -- A parameter's value on a slot's instance before the closet wrote it, read once at its first write. Ghidra
    -- 26123051, exec 0x144883460 (K2_GetVectorParameterValue): the instance's own value (array +0xf0), else its
    -- Parent's (+0xd0, virtual +0x3c8), so the read before our first write gives the value from before. nil when the
    -- read raises (said in the log): nothing is written on that parameter then.
    local function before(s,name)
        local v=s.was[name]
        if v then return v end
        local ok,got=pcall(function()
            local x=s.mid:K2_GetVectorParameterValue(fname(name))
            return {R=x.R,G=x.G,B=x.B,A=x.A}
        end)
        if not ok then log('colour: '..name..' not read on slot '..s.index..': '..tostring(got)); return nil end
        s.was[name]=got
        return got
    end
    -- One parameter of a slot: value set, or (nil) its value from before put back when the closet set it. A value
    -- already on is not sent again (puppet.lua's s.done).
    local function put(s,name,value)
        local on=s.set[name]
        if not (value or on) then return end
        if value and on and not s.force and on.R==value.R and on.G==value.G and on.B==value.B and on.A==value.A then
            return
        end
        s.set[name]=value
        local done,why=pcall(function() s.mid:SetVectorParameterValue(fname(name),value or s.was[name]) end)
        if not done then log('colour: '..name..' not set on slot '..s.index..': '..tostring(why)) end
    end
    -- A slot no set role reaches: its values from before, then its material from before (not on a slot the options
    -- layer also writes: its instance stays). options: the options answers of the painter that coloured it.
    local function give_back(s,options)
        -- Gone with the old world (a map change): nothing to give back.
        if not (U.valid(s.c) and U.valid(s.mid)) then return end
        for name in pairs(s.set) do put(s,name,nil) end
        if options and options.holds and options.holds(s.c,s.index) then return end
        local done,why=pcall(function() s.c:SetMaterial(s.index,s.original) end)
        if not done then log('colour: slot '..s.index..' not given back: '..tostring(why)) end
    end
    -- A record still on the worn component: after a map change dress.parts() gives the new EVE's Mesh before applied()
    -- grows, while the record's component and instance went with the old world.
    local function mine(s,c)
        local ok,same=pcall(function()
            return U.valid(s.c) and U.valid(s.mid) and U.valid(c) and U.address(s.c)==U.address(c)
        end)
        return s and ok and same and s or nil
    end
    -- Perf round 18: a record of the look before (st.old, by component address and slot, set by a painter's again)
    -- taken again when its slot still wears its instance: a row move that keeps the hair makes no instance and reads
    -- no value there. Ghidra 26123051: GetMaterial's exec 0x1448f4d90 answers the slot's material (vtable +0x588);
    -- CreateDynamicMaterialInstance's body 0x1440e9330 gives back an instance already on the slot. A slot the dress
    -- gave a new material: nil (a new instance, as before).
    local function taken(st,c,index)
        local old=st.old
        if not old then return nil end
        local ok,at=pcall(U.address,c)
        local k=ok and tostring(at)..':'..index
        local s=k and old[k]
        if not s then return nil end
        old[k]=nil
        local fine,on=pcall(function() return U.address(c:GetMaterial(index))==U.address(s.mid) end)
        s=fine and on and mine(s,c) or nil
        if s then said18() end
        return s
    end
    -- The palette on the worn parts; the slots it no longer reaches given back. st.slots: the slots this painter
    -- coloured ('part:slot' -> its record); st.options: the options answers it asks (o.options when none). Returns how
    -- many parts it coloured.
    -- Perf round 7 (closet/options.lua's paint_in): r keeps the paint's place, a slot a unit; nil when it stopped at
    -- closet/pace.lua's budget (the next call with r goes on), else how many parts it painted.
    local function paint_in(st,parts,r)
        local options=st.options or o.options
        local function owned(c,index) return options~=nil and options.owns(c,index) end
        r=r or {}
        if not r.kept then
            r.kept,r.hits,r.coloured,r.done={},{},0,0
            -- The worn hair's maps, read once a paint (perf round 18: twice a slot before). A head slot gets an
            -- instance only while a role they map is on.
            r.maps,r.mapped=hair_maps(),false
            for role in pairs(r.maps) do r.mapped=r.mapped or (palette[role]~=nil and palette[role].on==true) end
        end
        local kept,back,n=r.kept,0,0
        local u,worked=0,false
        for i,part in ipairs(parts) do
            for index,slot in pairs(part.slots) do
                u=u+1
                if u>r.done then
                    if worked and Pace.over() then return nil end
                    worked,r.done=true,u
                    local role=Colour.role(slot)
                    local p=role and palette[role]
                    p=p and p.on and p or nil
                    local tint=role~='glow' and p
                    local glow=role=='glow' and p
                    local maps=Slots.group(slot)=='head' and r.maps or nil
                    local hair_paint=maps~=nil and r.mapped
                    if maps and next(maps)~=nil and not hair_paint then said18() end
                    local key=i..':'..index
                    local name=part.tints and part.tints[index] or TINT -- A stock material's own tint (studio.lua).
                    local s=nil
                    if (tint or glow or hair_paint) and not owned(part.c,index) then
                        s=mine(st.slots[key],part.c)
                        if not s then
                            s=taken(st,part.c,index)
                            -- A slot the options layer also writes (held) may wear its values now: ours sent again.
                            if s and options and options.holds and options.holds(part.c,index) then s.force=true end
                            s=s or part.c and instance(part.c,index)
                        end
                    end
                    if s then
                        kept[key],r.coloured,r.hits[i]=s,r.coloured+1,true
                        if hair_paint then
                            -- Head slots: Global roles write the pack's real params (note 30), not Base Color Tint.
                            for map_role,param in pairs(maps) do
                                local rp=palette[map_role]
                                rp=rp and rp.on and rp or nil
                                local was=rp and before(s,param)
                                put(s,param,was and {R=rp.R,G=rp.G,B=rp.B,A=was.A} or nil)
                            end
                        else
                            local was=tint and before(s,name)
                            put(s,name,was and {R=tint.R,G=tint.G,B=tint.B,A=was.A} or nil)
                            local g=glow and before(s,GLOW)
                            local bright=g and math.max(g.R,g.G,g.B) or 0
                            put(s,GLOW,bright>0 and {R=glow.R*bright,G=glow.G*bright,B=glow.B*bright,A=g.A} or nil)
                        end
                        s.force=nil
                    end
                end
            end
        end
        for _ in pairs(r.hits) do n=n+1 end
        local coloured=r.coloured
        for key,s in pairs(st.slots) do
            if not kept[key] and not owned(s.c,s.index) then give_back(s,options); back=back+1 end
        end
        st.slots,st.old=kept,nil -- A record of the look before not taken is forgotten, as before.
        if coloured+back>0 then
            log(('colour: %d slot(s) coloured, %d given back (%s)'):format(coloured,back,
                wanted~='' and wanted or 'every role off'))
        end
        return n
    end
    local function paint(parts) return paint_in(tick_state,parts) end
    -- A paint of the palette on another parts list (the Equipment page's studio) with its own slots: it never gives
    -- back or replaces what the tick set, and the reverse. options: the answers (owns, holds) of that parts list's
    -- options painter (closet/options.lua's painter), o.options when none. paint(parts,again) -> how many parts it
    -- coloured; again (a new look on those parts: its materials are new) forgets its slots first, as the tick does.
    -- What a paint depends on, as one string: the palette, the worn look (hair maps), each part's component, mesh and
    -- fit, its slots and which of them its options own. Game check of 77d1e14c: the studio painted every frame.
    local function paint_key(parts,options)
        local bits={wanted,tostring(dress.applied and dress.applied())}
        for _,part in ipairs(parts) do
            local ok,at=pcall(U.address,part.c)
            bits[#bits+1]=tostring(ok and at)..'|'..tostring(part.mesh)..'|'..tostring(part.fit)
            for index,slot in pairs(part.slots) do
                local own=options and options.owns(part.c,index)
                bits[#bits+1]=tostring(index)..'='..tostring(slot)..(own and '*' or '')
            end
        end
        return table.concat(bits,';')
    end
    -- Perf round 7: paint(parts,again,go_on) also answers more: 'budget' when the paint stopped at closet/pace.lua's
    -- budget (a later call with go_on and the same key goes on from there, again ignored), else false.
    function self.painter(options)
        local own={slots={},options=options}
        local drawn_key,n,run,run_key=nil,0,nil,nil
        -- The last whole paint's inputs: the same parts table (closet/tints.lua makes a new one for a new body or
        -- mesh), palette, look and options revision answer at once, with no key built (the world tint each frame).
        local same_parts,same_w,same_gen,same_rev=nil,nil,nil,nil
        return function(parts,again,go_on)
            local opt=options or o.options
            local gen=dress.applied and dress.applied()
            local rev=opt and opt.revision and opt.revision()
            if not again and not go_on and run==nil and parts==same_parts and wanted==same_w and gen==same_gen
                and rev==same_rev then return n,false end
            local key=paint_key(parts,opt)
            if not (go_on and run and key==run_key) then
                if not again and key==drawn_key then return n,false end -- Nothing changed: no engine call, no line.
                if again then
                    -- Perf round 18: the look before's records (an unended run's too) kept by component and slot for
                    -- taken; the ones not taken are forgotten when this paint ends.
                    local old=own.old or {}
                    local function keep_old(s)
                        local ok,at=pcall(U.address,s.c)
                        if ok then old[tostring(at)..':'..s.index]=s end
                    end
                    for _,s in pairs(own.slots) do keep_old(s) end
                    for _,s in pairs(run and run.kept or {}) do keep_old(s) end
                    own.old,own.slots=old,{}
                end
                run,run_key={},key
            end
            local got=paint_in(own,parts,run)
            if got==nil then return n,'budget' end
            n,drawn_key,run=got,key,nil
            same_parts,same_w,same_gen,same_rev=parts,wanted,gen,rev
            return n,false
        end
    end

    -- Each frame: the palette put on again once the dress applied a look, showed other sections of it (dress.shown,
    -- closet/options.lua's toggles: the instances kept), the palette changed or the options layer painted
    -- (options.revision: a slot set to or away from the pack's colour).
    function self.tick()
        local gen,view=dress.applied(),dress.shown and dress.shown()
        local rev=o.options and o.options.revision and o.options.revision()
        if gen==seen and wanted==drawn and view==viewed and rev==revised then return end
        local parts=dress.parts()
        if not parts then return end -- Paused or stopped: the body wears another look.
        if gen~=seen then tick_state.slots={} end -- The dress made its materials and components again: ours went with them.
        -- An options paint may have written over a slot both layers write (held): its values are sent again
        -- (force), its record kept, so a role turned off still gives its value from before back.
        if rev~=revised and o.options and o.options.holds then
            for _,s in pairs(tick_state.slots) do if o.options.holds(s.c,s.index) then s.force=true end end
        end
        paint(parts)
        for _,s in pairs(tick_state.slots) do s.force=nil end
        seen,drawn,viewed,revised=gen,wanted,view,rev
    end
    -- A role's record, made at DEFAULT (off) when it has none.
    local function record(role)
        palette[role]=palette[role] or {on=false,R=Colour.DEFAULT.R,G=Colour.DEFAULT.G,B=Colour.DEFAULT.B}
        return palette[role]
    end
    local function changed(role)
        keep()
        local p=palette[role]
        local line=('colour %s %s %d %d %d'):format(role,p.on and 'on' or 'off',math.floor(p.R*255+0.5),
            math.floor(p.G*255+0.5),math.floor(p.B*255+0.5))
        log('colour: '..line)
        return true,'closet: '..line
    end
    -- Whether a role is on, and its colour (a copy: R, G, B in 0..1; DEFAULT for a role with none yet).
    function self.get(role)
        local p=palette[role] or Colour.DEFAULT
        return p.on==true,{R=p.R,G=p.G,B=p.B}
    end
    -- A role on or off (its colour kept), kept in the file at once.
    function self.turn(role,on)
        if not IS_ROLE[role] then return false,Colour.USE end
        if not ready() then return false,UNREAD end
        record(role).on=on==true
        return changed(role)
    end
    -- One channel (r, g or b) of a role's colour set to x in 0..1 (clamped), the role turned on.
    function self.channel(role,ch,x)
        local key=({r='R',g='G',b='B'})[ch]
        if not (IS_ROLE[role] and key and type(x)=='number') then return false,Colour.USE end
        if not ready() then return false,UNREAD end
        local p=record(role)
        p.on,p[key]=true,tidy(x)
        return changed(role)
    end
    -- A channel's step up (dir 1) or down (dir -1), clamped (left and right on its slider row).
    function self.step(role,ch,dir)
        local _,c=self.get(role)
        local key=({r='R',g='G',b='B'})[ch]
        if not key then return false,Colour.USE end
        return self.channel(role,ch,c[key]+dir*Colour.STEP)
    end
    -- coop closet colour <role> <on|off|swatch> or <role> <r> <g> <b> (each 0-255): the role on with that colour.
    function self.set(role,a,g,b)
        if not IS_ROLE[role] then return false,Colour.USE end
        local r=tonumber(a)
        -- Three words are R G B, all numbers; one word is on, off or a swatch.
        if g~=nil or b~=nil then
            g,b=tonumber(g),tonumber(b)
            if not (r and g and b) then return false,Colour.USE end
        elseif a=='on' or a=='off' then return self.turn(role,a=='on') end
        if r and g and b then
            r,g,b=r/255,g/255,b/255
        else
            r,g,b=Colour.swatch(a)
            if not r then
                local ids={}
                for _,s in ipairs(Colour.SWATCHES) do ids[#ids+1]=s[1] end
                return false,'closet: '..tostring(a)..' is not a colour ('..table.concat(ids,', ')..
                    ', on, off or R G B)'
            end
        end
        if not ready() then return false,UNREAD end
        palette[role]={on=true,R=tidy(r),G=tidy(g),B=tidy(b)}
        return changed(role)
    end
    -- Every role off and the file cleared (Reset Stellar Closet, coop closet colour off).
    function self.off()
        if not ready() then return false,UNREAD end
        palette={}
        keep()
        log('colour: every role off')
        return true,'closet: colours off'
    end
    -- coop off: the instances forgotten (the dress gave back what wore them); the palette stays for the next look.
    function self.stop() tick_state.slots,seen,drawn,viewed,revised={},nil,nil,nil,nil end
    return self
end

return Colour
