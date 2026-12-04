-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Stellar Closet's presets and favourites (the Equipment page's Presets button and page, G or R3 on an outfit's row,
-- coop closet preset and coop closet favourite).
-- A preset is a number from 1, a name or none (the menu then shows "Preset n") and a snapshot of everything the closet
-- keeps of EVE's look: every worn closet choice (closet/dress.lua's choices: a whole outfit, region pieces, head pieces
-- such as hairs and ponytails, pack earrings), each worn fit's variant and kept option values (closet/options.lua's
-- words: toggles, colours, finishes, numbers, shape keys, hair options), the four global colour roles
-- (closet/colour.lua's words) and every Body Shape value (closet/shape.lua's words). save takes the first free number;
-- overwrite takes a new snapshot under the same number and name.
-- SB's own equipment is in it too: the suit, hair, earring and face accessory SB has equipped on EVE (o.sb's text,
-- native/src/closet/sb_equip.h) in each slot the closet leaves to SB (no closet choice there; the suit only with no
-- closet choice outside the head) become choices of the closet's stock fit of that ItemTable row (closet/suits.lua's
-- SB.<row>, a _VarN row as its base suit's variant; closet/head/stock.lua's SB.<row> in Hair, EarringL or Glasses, the
-- hair's colour as the variant of its VariationIndex). Load shows them through the closet like any choice: SB's save
-- is never written. o.sb answering nil (an older DLL, coop off) leaves them all out, logged once.
-- An exact snapshot (Schizo, 30 Nov 2026: "the preset should be an exact snapshot of how Eve appeared"):
--   An earring or face accessory slot SB leaves empty ('10=-', '11=-') becomes closet/head/stock.lua's EARRING_NONE or
--   FACE_NONE choice: Load hides what SB has there then (closet/head/wear.lua).
--   A row with no stock fit at save (the catalogue not read yet) is kept as its word ('<n> sb <type>=<row>:<v>') and
--   worn at Load once the catalogue has its fit; until then SB's own stays in that slot, logged at Load. So is an
--   empty slot whose empty fit is not known yet.
--   SB's ponytail as worn at save (o.ponytail: SB.Ponytail_None, _Short or _Long, closet/head/wear.lua's ponytail())
--   becomes a Ponytail choice when the look has none of its own.
--   Limit: an empty suit or hair slot ('5=-', '8=-') is kept as its word only: the closet has no piece that shows
--   nothing there, so Load leaves SB's own (logged).
-- Not in a snapshot: the dress's body mode and skin (never kept in a file).
-- wear(n, put) gives each worn fit its variant and values (set_variant, take), then the colours and the shape (take),
-- then wears the choices with put (default dress.wear; no choice: dress.off). A fit whose pack is gone is left out
-- (logged), the rest worn; a preset with none of its fits left is refused. A wear that fails puts every layer back.
-- A favourite is an outfit's UniqueFitID; fav turns it on or off.
-- Both are kept in coop-closet-presets.txt (link.store, one line) as items split by tabs, sorted: 'v2' (the format),
-- 'fav <fit>', '<n> name=<name>', '<n> look <Dress.words>' ('<n> look' alone: no closet choice), '<n> o:<fit>
-- variant=<v>', '<n> o:<fit> <key>=<value>', '<n> c:<colour word>', '<n> s:<morph>=<value>', '<n> sb <SB word>'
-- and, on a converted older preset only, '<n> keep=<colour|shape|head>' (wear leaves that layer as it is: the older
-- preset held none). Each fit id as Fits.word gives it. They are read once at new.
-- A look line Dress.parse refuses keeps its preset as it is in the file: listed as gone, refused at wear and in
-- choices (never worn as no look). A read of the file that is refused (errno not 2) is tried again at each use; until
-- it reads nothing is written.
-- An older file (no 'v2': '<n> <fit> <variant>', '<n> <key>=<value>', '<n> head <fit> <slot> <variant>', '<n>
-- h:<fit> <key>=<value>') is copied whole to coop-closet-presets-v1.txt (o.backup) first, then converted and written
-- as v2. A copy that is not written leaves the file as it is (the presets read in memory, logged once).
-- o: {store=link.store(Presets.FILE), backup=link.store(Presets.BACKUP), options=closet/options.lua's (variant,
--     set_variant, words, take), dress=closet/dress.lua's (choices, installed, known, wear, off),
--     colour=closet/colour.lua's (words, take), shape=closet/shape.lua's (words, take), sb=fn -> text|nil, why
--     (closet/native.lua's M.closet_sb), ponytail=fn -> fit id|nil, why (closet/head/wear.lua's ponytail),
--     preload=fn(paths, what) -> step|nil (closet/wiring.lua's look_preload: warm's async load), log=}.
--     dress.known (no load) marks list()'s gone; dress.installed is asked by warm, choices and wear.
local Fits=require('closet.fits')
local Slots=require('closet.slots')
local Dress=require('closet.dress')
local Stock=require('closet.head.stock')
local Presets={}
Presets.FILE='coop-closet-presets.txt'
Presets.BACKUP='coop-closet-presets-v1.txt'
Presets.USE='Use: coop closet preset save [name] | coop closet preset wear|overwrite|delete <n> | '..
    'coop closet preset rename <n> [name] | coop closet favourite <fit>'
local NONE={words=function() return '' end,take=function() return true end}
-- ESBEquipType -> the closet slot of its stock fit (native/src/closet/sb_equip.h's types).
Presets.SB={[5]='FullOutfit',[8]='Hair',[10]='EarringL',[11]='Glasses'}
-- The closet piece that shows nothing in an empty slot of ESBEquipType t (none for the suit and the hair).
Presets.EMPTY={[10]=Stock.EARRING_NONE,[11]=Stock.FACE_NONE}
local NAMES={[5]='NanoSuit',[8]='Hair1',[10]='Accessory1',[11]='Accessory2'} -- ESBEquipType's (0x145e2cf70).
-- The stock fit and variant of SB's item of ESBEquipType t (ItemTable row, VariationIndex v), or nil. A suit or a head
-- row counts only with its fit (Fits.get).
function Presets.stock(t,row,v)
    local items=Fits.ITEMS or {}
    if t==5 then
        for id,item in pairs(items) do
            if item.Origin=='original' and item.Slot=='FullOutfit' and Fits.get(id) then
                for k,x in ipairs(item.Variants or {}) do if x.Row==row then return id,k end end
            end
        end
    end
    local id='SB.'..row
    local item=items[id]
    if not (item and Fits.get(id)) then return nil end
    for k,x in ipairs(item.Variants or {}) do if x.VariationIndex==v then return id,k end end
    return id,1
end

-- The older format's presets: n -> {fit, variant, name, values, heads={{fit, slot, variant, values}}}; nil when the
-- line holds none.
local function read_v1(line,favs)
    local presets,any={},false
    for item in line:gmatch('[^\t]+') do
        local fit=item:match('^fav (%S+)$')
        local n,name=item:match('^(%d+) name=(.+)$')
        local n2,fit2,v=item:match('^(%d+) (%S+) (%d+)$')
        local n3,value=item:match('^(%d+) (%S+=%S+)$')
        local n4,hfit,hslot,hv=item:match('^(%d+) head (%S+) (%S+) (%d+)$')
        local n5,hof,hvalue=item:match('^(%d+) h:(%S+) (%S+=%S+)$')
        n=tonumber(n or n4 or n5 or n2 or n3)
        if fit then favs[Fits.unword(fit)]=true
        elseif n then
            any=true
            presets[n]=presets[n] or {values={},heads={}}
            if name then presets[n].name=name
            elseif hfit then
                table.insert(presets[n].heads,{fit=Fits.unword(hfit),slot=hslot,variant=tonumber(hv),values={}})
            elseif hof then hof=Fits.unword(hof)
                presets[n].hvalues=presets[n].hvalues or {}
                presets[n].hvalues[hof]=presets[n].hvalues[hof] or {}
                table.insert(presets[n].hvalues[hof],hvalue)
            elseif fit2 then presets[n].fit,presets[n].variant=Fits.unword(fit2),tonumber(v)
            else table.insert(presets[n].values,value) end
        end
    end
    for n,p in pairs(presets) do
        if not p.fit then presets[n]=nil end -- An item with no outfit line.
        for _,h in ipairs(p.heads) do h.values=(p.hvalues or {})[h.fit] or {} end
    end
    return any and presets or nil
end
-- An older preset as a snapshot: its outfit and head pieces, their variants and values; colours and shape kept as
-- they are at wear (it held none), the worn head pieces too when it held none.
local function convert(p)
    local s={name=p.name,look={{fit=p.fit}},opts={[p.fit]={variant=p.variant or 1,words=p.values}},
        colour={},shape={},keep={colour=true,shape=true,head=#p.heads==0 or nil}}
    for _,h in ipairs(p.heads) do
        s.look[#s.look+1]={fit=h.fit,slots={h.slot}}
        s.opts[h.fit]={variant=h.variant or 1,words=h.values}
    end
    return s
end

function Presets.new(o)
    local options,dress,log=o.options,o.dress,o.log or function() end
    local colour,shape=o.colour or NONE,o.shape or NONE
    local store=o.store or {save=function() end,load=function() end,clear=function() end}
    local self={}
    -- n -> {name, look=choices, opts={[fit]={variant, words}}, colour={words}, shape={words}, keep={...}}; fit -> true.
    local presets,favs={},{}
    local loaded,said_unread=false,false
    local v1=nil -- An older file whose backup was not written: each write tries the backup first.
    -- The file written: true, or false and why (nothing written: the caller puts its change back).
    local function keep()
        if v1 then
            local saved,why=false,'no backup store'
            if o.backup then saved,why=o.backup.save(v1) end
            if saved~=true then
                log('presets: '..Presets.BACKUP..' not written ('..tostring(why)..'): '..Presets.FILE..' left as it is')
                return false,Presets.BACKUP..' not written: '..tostring(why)
            end
            v1=nil
        end
        local out={'v2'}
        for fit in pairs(favs) do out[#out+1]='fav '..Fits.word(fit) end
        for n,p in pairs(presets) do
            if p.name then out[#out+1]=n..' name='..p.name end
            local look=p.raw or Dress.words(p.look)
            out[#out+1]=n..' look'..(look~='' and ' '..look or '')
            for fit,x in pairs(p.opts) do
                out[#out+1]=n..' o:'..Fits.word(fit)..' variant='..x.variant
                for _,w in ipairs(x.words) do out[#out+1]=n..' o:'..Fits.word(fit)..' '..w end
            end
            for _,w in ipairs(p.colour) do out[#out+1]=n..' c:'..w end
            for _,w in ipairs(p.shape) do out[#out+1]=n..' s:'..w end
            for _,w in ipairs(p.sb or {}) do out[#out+1]=n..' sb '..w end
            for what in pairs(p.keep or {}) do out[#out+1]=n..' keep='..what end
        end
        table.sort(out)
        local saved,why
        if #out==1 then saved,why=store.clear() else saved,why=store.save(table.concat(out,'\t')) end
        if saved==false then
            log('presets: '..Presets.FILE..' not written: '..tostring(why))
            return false,Presets.FILE..' not written: '..tostring(why)
        end
        return true
    end
    local function read(line)
        local v2=false
        for item in line:gmatch('[^\t]+') do if item=='v2' then v2=true end end
        if v2 then
            for item in line:gmatch('[^\t]+') do
                local fit=item:match('^fav (%S+)$')
                local n=tonumber(item:match('^(%d+) '))
                if fit then favs[Fits.unword(fit)]=true
                elseif n then
                    local p=presets[n] or {opts={},colour={},shape={},keep={},sb={}}
                    presets[n]=p
                    local rest=item:match('^%d+ (.*)$')
                    local name=rest:match('^name=(.+)$')
                    local look=rest:match('^look ?(.*)$')
                    local ofit,ov=rest:match('^o:(%S+) variant=(%d+)$')
                    local wfit,word=rest:match('^o:(%S+) (%S+=%S+)$')
                    if name then p.name=name
                    elseif look then
                        local words={}
                        for w in look:gmatch('%S+') do words[#words+1]=w end
                        -- A look Dress.parse refuses: the preset is kept as it is in the file and refused at wear,
                        -- never worn as no look (that takes every closet piece off).
                        p.look=Dress.parse(words)
                        if not p.look then p.look,p.raw={},look end
                    elseif ofit then
                        ofit=Fits.unword(ofit)
                        p.opts[ofit]=p.opts[ofit] or {words={}}
                        p.opts[ofit].variant=tonumber(ov)
                    elseif wfit then
                        wfit=Fits.unword(wfit)
                        p.opts[wfit]=p.opts[wfit] or {words={}}
                        table.insert(p.opts[wfit].words,word)
                    elseif rest:match('^c:') then table.insert(p.colour,rest:sub(3))
                    elseif rest:match('^s:') then table.insert(p.shape,rest:sub(3))
                    elseif rest:match('^sb %S+$') then table.insert(p.sb,rest:sub(4))
                    elseif rest:match('^keep=') then p.keep[rest:sub(6)]=true end
                end
            end
            for n,p in pairs(presets) do
                if not p.look then presets[n]=nil end -- Items with no look line.
                for _,x in pairs(p.opts) do x.variant=x.variant or 1 end
            end
            return 'v2'
        else
            local old=read_v1(line,favs)
            if old then
                local saved,why=false,'no backup store'
                if o.backup then saved,why=o.backup.save(line) end
                for n,p in pairs(old) do presets[n]=convert(p) end
                local count=0
                for _ in pairs(presets) do count=count+1 end
                if saved~=true then
                    v1=line
                    log('presets: '..Presets.BACKUP..' not written ('..tostring(why)..'): '..Presets.FILE..
                        ' left as it is, '..count..' older presets read')
                else
                    keep()
                    log('presets: '..count..' presets converted to v2, old file in '..Presets.BACKUP)
                end
                return saved==true and 'converted' or 'older, not converted'
            end
            return line=='' and 'empty' or 'no v2 marker, no older preset'
        end
    end
    -- The file read once it reads: a read refused (a lock of another program, errno not 2) leaves the presets unread
    -- (logged once). It is tried again at each use; until then nothing is written (the file is never overwritten by an
    -- empty list) and the presets list is empty.
    local function ensure()
        if loaded then return true end
        local line,why,code=store.load()
        if line==nil and code~=nil and code~=2 then
            if not said_unread then
                said_unread=true
                log('presets: '..Presets.FILE..' not read ('..tostring(why)..'): tried again at the next use')
            end
            return false
        end
        loaded=true
        local kind=line==nil and 'no file' or read(line)
        if said_unread then log('presets: '..Presets.FILE..' read') end
        -- One line a Lua load: what the file held, so a game check shows whether the Presets page got its presets.
        local count,bad,nfav=0,0,0
        for _,p in pairs(presets) do count=count+1; if p.raw then bad=bad+1 end end
        for _ in pairs(favs) do nfav=nfav+1 end
        log(('presets: %d read from %s (%s), %d with a look that does not read, %d favourites'):format(count,
            Presets.FILE,kind,bad,nfav))
        return true
    end
    ensure()
    local UNREAD='closet: '..Presets.FILE..' is not read yet: try again'
    local function label(n) return presets[n].name or 'Preset '..n end
    -- A name with its tabs and line ends as spaces, nil when empty.
    local function clean(name)
        name=name and tostring(name):gsub('[\t\r\n]',' '):match('^%s*(.-)%s*$')
        return name~='' and name or nil
    end
    local function split(text,sep)
        local out={}
        for w in (text or ''):gmatch(sep) do out[#out+1]=w end
        return out
    end
    local said_sb,said_pony=false,false
    -- The slots a list of choices takes, and whether one is outside the head (SB's suit then stays out).
    local function taken_of(list)
        local taken,body={},false
        for _,c in ipairs(list) do
            local f=Fits.get(c.fit)
            for _,slot in ipairs(c.slots or {f and f.Slot or 'FullOutfit'}) do
                taken[slot]=true
                body=body or Slots.group(slot)~='head'
            end
        end
        return taken,body
    end
    -- SB's word '<t>=<row>:<v>' or '<t>=-' as a choice {fit, slots, variant}, or nil and why.
    local function resolve(t,val)
        local slot=Presets.SB[t]
        if val=='-' then
            local id=Presets.EMPTY[t]
            if id and Fits.get(id) then return {fit=id,slots={slot},variant=1} end
            return nil,id and id..' is not known yet' or "SB's "..NAMES[t]..' slot was empty: no closet piece shows '..
                'nothing there'
        end
        local row,v=val:match('^([^:]+):(%-?%d+)$')
        local fit,variant
        if row then fit,variant=Presets.stock(t,row,tonumber(v)) end
        if fit then return {fit=fit,slots=slot~='FullOutfit' and {slot} or nil,variant=variant} end
        return nil,"SB's "..tostring(row or val)..' has no stock fit yet'
    end
    -- Each SB word of text ('<t>=...') for a slot list leaves to SB, with resolve's answer: each_one(t, val, choice,
    -- why).
    local function sb_words(list,text,each_one)
        local taken,body=taken_of(list)
        for t,val in text:gmatch('(%d+)=(%S+)') do
            t=tonumber(t)
            local slot=Presets.SB[t]
            if slot and not taken[slot] and not (slot=='FullOutfit' and body) then each_one(t,val,resolve(t,val)) end
        end
    end
    -- SB's equipped items to add to look (Presets.SB): {fit, slots, variant} for each slot the closet leaves to SB
    -- that resolves now, then the words of the others (tried again at Load).
    local function sb_choices(look,quiet)
        local text,why=nil,'no read'
        if o.sb then text,why=o.sb() end
        if not text then
            if not said_sb then said_sb=true; log("presets: SB's own items not read ("..tostring(why)..'): left out') end
            return {},{}
        end
        local out,rest={},{}
        sb_words(look,text,function(t,val,c,why_not)
            if c then out[#out+1]=c
            else
                rest[#rest+1]=t..'='..val
                if not quiet then log('presets: '..why_not..': kept as its word') end
            end
        end)
        return out,rest
    end
    -- EVE's look now as a snapshot (no name); quiet: no line for an SB row kept as its word (worn's compare).
    local function snapshot(quiet)
        local look={}
        local opts={}
        for _,c in ipairs(dress.choices() or {}) do
            look[#look+1]={fit=c.fit,slots=c.slots}
            if not opts[c.fit] then
                local v=options.variant(c.fit)
                opts[c.fit]={variant=v,words=options.words(c.fit,v)}
            end
        end
        local sb,rest=sb_choices(look,quiet)
        for _,c in ipairs(sb) do
            table.insert(look,c.slots and #look+1 or 1,{fit=c.fit,slots=c.slots}) -- A whole suit first.
            -- An SB item as it shows: the world paints no kept value on SB's own items, only the hair's part toggles
            -- (closet/head/wear.lua's own_parts). Values kept from an earlier closet wear stay out (game run of 4 Dec
            -- 2026: SB's pink hair saved with teal colours it never showed).
            if not opts[c.fit] then
                local words={}
                if c.slots and c.slots[1]=='Hair' then
                    for _,w in ipairs(options.words(c.fit,c.variant)) do
                        if w:find('^toggle:') then words[#words+1]=w end
                    end
                end
                opts[c.fit]={variant=c.variant,words=words}
            end
        end
        if not taken_of(look).Ponytail then -- SB's ponytail as worn now.
            local id,why=nil,'no read'
            if o.ponytail then id,why=o.ponytail() end
            if id and Fits.get(id) then
                look[#look+1]={fit=id,slots={'Ponytail'}}
                local v=options.variant(id)
                opts[id]=opts[id] or {variant=v,words=options.words(id,v)}
            elseif not said_pony then
                said_pony=true
                log("presets: SB's ponytail not read ("..tostring(id and id..' is not known' or why)..'): left out')
            end
        end
        return {look=look,opts=opts,colour=split(colour.words(),'%S+'),shape=split(shape.words(),'[^\t]+'),keep={},
            sb=rest}
    end
    local function installed(fit) return Fits.get(fit)~=nil and dress.installed(fit) end
    -- Game check of 4 Dec 2026 05:48 (the Presets page's first open: one 847 ms closet pass, two 'Asset loaded'
    -- before its 'worn mark' line): list() asked installed of each preset fit, a synchronous LoadAsset of each mesh not
    -- asked before. list() reads dress.known instead (the cached answer, no load; nil: not asked yet, not marked).
    local stale=true -- A preset fit not known yet: warm has work.
    local function known(fit)
        if Fits.get(fit)==nil then return false end
        if not dress.known then return installed(fit) end
        local k=dress.known(fit)
        if k==nil then stale=true end
        return k
    end
    -- A choice of a head piece (its slots, or its fit's own, of group head).
    local function is_head(c)
        local fit=Fits.get(c.fit)
        local list=c.slots or {fit and fit.Slot}
        for _,slot in ipairs(list) do if Slots.group(slot)~='head' then return false end end
        return #list>0
    end
    -- Preset p's choices that wear puts on: its installed ones (gone(fit) hears of each left out); an older preset with
    -- keep=head adds the worn head pieces; then each SB word kept for a slot still free that resolves now (its fit's
    -- variant set in p.opts; say(why) hears of each that does not). nil when it had choices and none is installed.
    local function pick(p,gone,say)
        if p.raw then return nil end -- Its look did not read.
        local out={}
        for _,c in ipairs(p.look) do
            if installed(c.fit) then out[#out+1]={fit=c.fit,slots=c.slots}
            elseif gone then gone(c.fit) end
        end
        if #p.look>0 and #out==0 then return nil end
        if p.keep.head then
            for _,c in ipairs(dress.choices() or {}) do if is_head(c) then out[#out+1]=c end end
        end
        local added={}
        sb_words(out,table.concat(p.sb or {},' '),function(_,_,c,why)
            if c and installed(c.fit) then
                added[#added+1]=c
                p.opts[c.fit]=p.opts[c.fit] or {variant=c.variant,words={}}
            elseif say then say(c and c.fit..' is not installed' or why) end
        end)
        for _,c in ipairs(added) do table.insert(out,c.slots and #out+1 or 1,{fit=c.fit,slots=c.slots}) end
        return out
    end

    -- A snapshot's look as sorted words (its name aside; a layer wear leaves as it is, keep=, aside), so two looks
    -- compare whatever the order of their choices.
    local function look_sig(p)
        local out={}
        for _,c in ipairs(p.look) do out[#out+1]='l '..Dress.words({c}) end
        for fit,x in pairs(p.opts) do
            out[#out+1]='o '..Fits.word(fit)..' variant='..tostring(x.variant)
            for _,w in ipairs(x.words) do out[#out+1]='o '..Fits.word(fit)..' '..w end
        end
        if not (p.keep or {}).colour then for _,w in ipairs(p.colour) do out[#out+1]='c '..w end end
        if not (p.keep or {}).shape then for _,w in ipairs(p.shape) do out[#out+1]='s '..w end end
        for _,w in ipairs(p.sb or {}) do out[#out+1]='sb '..w end
        table.sort(out)
        return table.concat(out,'	')
    end
    -- A snapshot without its head: no head choice, no values of a fit worn only there, no SB word of a head slot.
    -- (game check of 30fbada4): an older preset's keep=head leaves the worn head as it is, so it is no part of the
    -- look that preset compares.
    local function headless(s)
        local look,opts,sb={},{},{}
        for _,c in ipairs(s.look) do
            if not is_head(c) then look[#look+1]=c; opts[c.fit]=s.opts[c.fit] end
        end
        for _,w in ipairs(s.sb or {}) do
            local slot=Presets.SB[tonumber(w:match('^(%d+)=') or '')]
            if not (slot and Slots.group(slot)=='head') then sb[#sb+1]=w end
        end
        return {look=look,opts=opts,colour=s.colour,shape=s.shape,sb=sb,keep=s.keep}
    end
    -- The presets EVE wears now: {[n]=true} for each n whose snapshot her look still equals, else nil (Schizo, 1 Dec
    -- 2026: any change to her look leaves the loaded preset; the preset itself changes only by overwrite).: every
    -- match, so a preset saved from the look is marked next to an older keep=head one that matches on the body.
    function self.worn()
        if not ensure() then return nil end
        local snap=nil
        local on=nil
        for n,p in pairs(presets) do
            if not p.raw then
                snap=snap or snapshot(true)
                local now={look=snap.look,opts=snap.opts,colour=snap.colour,shape=snap.shape,sb=snap.sb,keep=p.keep}
                if p.keep.head then now,p=headless(now),headless(p) end
                if look_sig(p)==look_sig(now) then on=on or {}; on[n]=true end
            end
        end
        return on
    end
    -- EVE's whole look as preset n (the first free number), named or not.
    function self.save(name)
        if not ensure() then return nil,UNREAD end
        local n=1
        while presets[n] do n=n+1 end
        local p=snapshot()
        p.name=clean(name)
        presets[n]=p
        local saved,why=keep()
        if not saved then presets[n]=nil; return nil,'closet: '..why end
        log('presets: '..label(n)..' saved: '..#p.look..' choice(s), '..#p.colour..' colour(s), '..#p.shape..
            ' shape value(s)')
        return n,'closet: '..label(n)..' saved'
    end
    -- Preset n takes EVE's whole look now; its name stays, an older preset's keep flags go.
    function self.overwrite(n)
        if not ensure() then return false,UNREAD end
        n=tonumber(n)
        if not presets[n] then return false,'closet: no preset '..tostring(n) end
        local p,was=snapshot(),presets[n]
        p.name=was.name
        presets[n]=p
        local saved,why=keep()
        if not saved then presets[n]=was; return false,'closet: '..why end
        log('presets: '..label(n)..' overwritten')
        return true,'closet: '..label(n)..' overwritten'
    end
    -- The choices wear(n) would put on, nothing worn or set (the Presets page's hover); nil for no preset n or one with
    -- none of its fits installed.
    function self.choices(n)
        ensure()
        local p=presets[tonumber(n)]
        return p and pick(p) or nil
    end
    -- Preset n on EVE: each fit's variant and values, the colours and the shape, then its choices worn by put (default
    -- dress.wear; none: dress.off). put also gets back, which puts every layer as it was.
    function self.wear(n,put)
        if not ensure() then return false,UNREAD end
        n=tonumber(n)
        local p=presets[n]
        if not p then return false,'closet: no preset '..tostring(n) end
        if p.raw then return false,'closet: '..label(n)..': its look does not read ('..p.raw..')' end
        local choices=pick(p,function(fit) log('presets: '..label(n)..': '..fit..' is not installed, left out') end,
            function(why) log('presets: '..label(n)..': '..why..": SB's own stays in its slot") end)
        if not choices then return false,'closet: '..label(n)..': its pieces are not installed' end
        -- Each layer as it was, for back.
        local pieces={}
        for _,c in ipairs(choices) do
            local x=p.opts[c.fit]
            if x and not pieces[c.fit] then
                local was=options.variant(c.fit)
                pieces[c.fit]={fit=c.fit,x=x,was=was,words=options.words(c.fit,x.variant)}
            end
        end
        local cwas,swas=colour.words(),shape.words()
        local function back()
            for _,piece in pairs(pieces) do
                options.take(piece.fit,piece.x.variant,piece.words)
                if options.variant(piece.fit)~=piece.was then options.set_variant(piece.fit,piece.was) end
            end
            if not p.keep.colour then colour.take(cwas) end
            if not p.keep.shape then shape.take(swas) end
            log('presets: '..label(n)..': every layer back as it was')
        end
        for _,piece in pairs(pieces) do
            if options.variant(piece.fit)~=piece.x.variant then
                local good,why=options.set_variant(piece.fit,piece.x.variant)
                if not good then back() return false,why end
            end
            options.take(piece.fit,piece.x.variant,piece.x.words)
        end
        if not p.keep.colour then colour.take(table.concat(p.colour,' ')) end
        if not p.keep.shape then shape.take(table.concat(p.shape,'\t')) end
        log('presets: '..label(n)..' worn')
        local good,why
        if #choices==0 then
            local ran,err=pcall(dress.off)
            good,why=ran,ran and 'closet: '..label(n)..' worn' or err
        else good,why=(put or dress.wear)(choices,back) end
        if not good then back() end -- A wear that failed (no EVE during a map change): every layer as before.
        return good,why
    end
    function self.delete(n)
        if not ensure() then return false,UNREAD end
        n=tonumber(n)
        if not presets[n] then return false,'closet: no preset '..tostring(n) end
        local was,p=label(n),presets[n]
        presets[n]=nil
        local saved,why=keep()
        if not saved then presets[n]=p; return false,'closet: '..why end
        log('presets: '..was..' deleted')
        return true,'closet: '..was..' deleted'
    end
    -- A preset's name (nil or empty: none, so "Preset n").
    function self.rename(n,name)
        if not ensure() then return false,UNREAD end
        n=tonumber(n)
        if not presets[n] then return false,'closet: no preset '..tostring(n) end
        local was=presets[n].name
        presets[n].name=clean(name)
        local saved,why=keep()
        if not saved then presets[n].name=was; return false,'closet: '..why end
        log('presets: preset '..n..' is '..label(n))
        return true,'closet: preset '..n..' is '..label(n)
    end
    -- The presets by number: {n, name (nil: none), fit (its whole outfit, else its first choice's, else nil),
    -- gone=a fit of it is not installed}.
    function self.list()
        ensure()
        local out={}
        for n,p in pairs(presets) do
            local fit,gone=nil,p.raw~=nil
            for _,c in ipairs(p.look) do
                local f=Fits.get(c.fit)
                if not c.slots and f and (f.Slot or 'FullOutfit')=='FullOutfit' then fit=fit or c.fit end
                gone=known(c.fit)==false or gone
            end
            out[#out+1]={n=n,name=p.name,fit=fit or (p.look[1] and p.look[1].fit),gone=gone}
        end
        table.sort(out,function(a,b) return a.n<b.n end)
        return out
    end
    -- One step a closet pass while it answers true (closet/wiring.lua, in a world): the preset fits that
    -- dress.known does not know (their looks and SB words) asked async through o.preload (closet/wiring.lua's
    -- look_preload), then installed of each a pass after the last poll, so list() and the hover's choices find every
    -- answer cached. No route: nothing asked, never a load on the game thread here.
    local warming=nil -- {fits, step} while a warm runs.
    function self.warm()
        if not warming then
            if not (stale and loaded) then return false end
            stale=false
            local fits,paths,seen={},{},{}
            local function add(fit)
                local f=Fits.get(fit)
                if seen[fit] or not f or not dress.known or dress.known(fit)~=nil then return end
                seen[fit]=true
                fits[#fits+1]=fit
                paths[#paths+1]=f.Mesh
                paths[#paths+1]=Dress.SKELETONS[f.Mesh] -- nil adds nothing.
            end
            for _,p in pairs(presets) do
                for _,c in ipairs(p.look) do add(c.fit) end
                sb_words(p.look,table.concat(p.sb or {},' '),function(_,_,c) if c then add(c.fit) end end)
            end
            if #fits==0 then return false end
            local fine,step=pcall(o.preload or function() return nil,'no route' end,paths,'closet presets')
            if not (fine and type(step)=='function') then
                log('presets: no async load of their meshes ('..tostring(fine and 'no route' or step)
                    ..'): a mesh not known stays unmarked until a wear asks it')
                return false
            end
            warming={fits=fits,step=step}
            return true
        end
        if warming.step then
            local fine,done=pcall(warming.step)
            if fine and not done then return true end
            if not fine then log('presets: the async load of their meshes stopped ('..tostring(done)..')') end
            warming.step=nil
            return true -- Checked at the next pass: the last poll and the checks in a pass each.
        end
        for _,fit in ipairs(warming.fits) do installed(fit) end -- In memory now (or Dress.LATE): a find, no load.
        log(('presets: %d mesh(es) asked async, then checked'):format(#warming.fits))
        warming=nil
        return false
    end
    function self.fav(fit)
        if type(fit)~='string' or fit=='' then return false,Presets.USE end
        if not ensure() then return false,UNREAD end
        local was=favs[fit]
        favs[fit]=not was or nil
        local saved,why=keep()
        if not saved then favs[fit]=was; return false,'closet: '..why end
        local line2='closet: '..fit..(favs[fit] and ' is a favourite' or ' is not a favourite')
        log('presets: '..line2)
        return true,line2
    end
    function self.is_fav(fit) ensure(); return favs[fit]==true end
    return self
end

return Presets
