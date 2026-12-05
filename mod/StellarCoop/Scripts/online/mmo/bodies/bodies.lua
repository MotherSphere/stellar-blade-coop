-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The realm bodies' Lua pass (DESIGN 10.1, 10.2), each 250 ms: coop-realm-bodies.txt (the native worker's slots) is
-- trusted only while the native status line realm_bodies says slots above 0, so a file of an earlier game run or a
-- session that ended draws nothing. A body is built for each new slot, freed when its slot goes, rebuilt when its
-- who (another player in the slot), its look or its outfit changes; a name or a tier change keeps it: the tier
-- (DESIGN 10.4, f full, s simple) switches on the same actor (build.lua's tier), its display line follows.
-- A body's assets resolve one a pass (the partner's pacing): look 0 from her outfit record (online/mmo/bodies/
-- outfit.lua), 1 to 18 from looks.lua, an unknown look or a body mesh that does not load as EVE's base suit (one log
-- line a look). Clips: the core set loads at the first slot, each id the native part asks (rb_need) after it, four a
-- pass, each held by the keeper (online/mmo/bodies/build.lua). coop-realm-display.txt is written on each change, then
-- realm display <gen> asked; realm view <bits> on each change of her photo mode, SB solo area or interior, while the
-- native part's realm_bodies line shows. The realm AnimBP (zSBO_Realm_P, DESIGN 10.3): its class is looked up at the
-- first body of a Lua load; loaded, every body runs it and the display file carries its layout (read once a class), the
-- montage UFunctions and the slot FNames; missing, every body is single-node (one log line). A body with
-- resize=true claims the real size (core/skeleton_size.lua) for online.mmo; the last one gone releases it. A new EVE
-- (a map load, a respawn) frees every body and the clip cache. After a Lua reload the actors listed in
-- coop-realm-actors.txt are swept at the first pass. Name tags (DESIGN 10.7): a full body with a name, drawn and under
-- 30 m from her camera (frame.lua's Frame.near) gets its tag at the pass, loses it when that no longer holds;
-- tagged() lists them for frame.lua's turn each frame. Gear (DESIGN 10.2): the file's gear bits per body give the
-- sword, the rifle or the bike (build.lua's gear); each mesh loads the first time a body wants it, one a pass. A mesh
-- that does not load is said once and never drawn. Sounds and effects (DESIGN 10.10): at the first body of a Lua load
-- the display file gets the five UFunctions the native part spawns with, the two default objects the static ones run
-- on and every socket name of shows.lua as an FName; each show asset the native part asks (rb_fx) loads, one a pass,
-- and gets an asset line; a body's sword, while shown, a weapon line (trails and keys aimed at the weapon go on it).
-- The body bench (DESIGN 13): bench(switches) takes coop realm benchset's post, hair, springs and cold
-- ({post=false, ...}, {} for all on); each body takes the switches again at the next pass (build.lua's tier); cold on
-- skips the core clips at the first slot, so the clips load the first time an id arrives (the cold run).
-- o: read(name) -> text or nil; write(name, text) -> ok; ask(line) -> ok, why; her() -> EVE or nil; address(object)
-- -> number; status() -> the native status text; skel (core.skeleton_size); log(line); view() -> bits (1 photo, 2 SB
-- solo area, 4 inside); camera() -> her camera's place {X,Y,Z} or nil; valid(object) -> it or nil; outfit
-- (outfit.lua's); load (load.lua); build (build.lua's).
local Display=require('online.mmo.bodies.display')
local Ponytail=require('online.mmo.bodies.ponytail')
local Paths=require('online.mmo.bodies.paths')
local Looks=require('online.mmo.bodies.looks')
local Frame=require('online.mmo.bodies.frame')
local Bodies={}
Bodies.WHO='online.mmo'
Bodies.ZERO='01'..string.rep('00',23)
-- The locomotion blend space (1D, Speed 0 to 800: its pak data), clip 0 of the display file.
Bodies.LOCO='/Game/Art/Character/PC/CH_P_EVE_01/Animation/IdleRun_BS_Peaceful.IdleRun_BS_Peaceful'
-- The clips loaded at the first slot (DESIGN 10.2): jumps, fall, landing and dodges.
Bodies.CORE={'Proto_Jump_Start','Proto_Jump_Run','Proto_Jump_Sprint','Proto_Jump_Double','Proto_Fall','Proto_Jump_End',
    'P_Eve_Peaceful_Evade_Forward','P_Eve_Peaceful_Evade_Backward','Proto_Lockon_Evade_Forward',
    'Proto_Lockon_Evade_Backward','Proto_Lockon_Evade_Left','Proto_Lockon_Evade_Right'}
Bodies.CLIPS_A_PASS=4
-- The realm AnimBP's class (tools/realm/), its two montage UFunctions and its two montage slots.
Bodies.ANIMBP='/Game/Mods/SBORealm/SBO_Realm_AnimBP.SBO_Realm_AnimBP_C'
Bodies.PLAY='/Script/Engine.AnimInstance:PlaySlotAnimationAsDynamicMontage'
Bodies.STOP='/Script/Engine.AnimInstance:Montage_Stop'
Bodies.SLOTS={[0]='DefaultSlot',[1]='UpperSlot'}
-- The spawns of the shows' sound, Niagara and trail keys (DESIGN 10.10) and the default objects the static ones run on.
Bodies.FX={sound='/Script/Engine.GameplayStatics:SpawnSoundAttached',
    system='/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAttached',
    emitter='/Script/Engine.GameplayStatics:SpawnEmitterAttached',
    begin='/Script/Engine.ParticleSystemComponent:BeginTrails',['end']='/Script/Engine.ParticleSystemComponent:EndTrails'}
Bodies.CDO={gameplay='/Script/Engine.Default__GameplayStatics',niagara='/Script/Niagara.Default__NiagaraFunctionLibrary'}
Bodies.FX_A_PASS=1 -- Show assets loaded a pass (each 0.25 s).
-- An FName's text as the engine splits it: a trailing _<digits> (no leading 0 unless the digit is alone, at most 9
-- digits) leaves the base name with number digits + 1; else the whole text with number 0.
function Bodies.split_name(text)
    local base,digits=text:match('^(.+)_(%d+)$')
    if digits and #digits<=9 and (#digits==1 or digits:sub(1,1)~='0') then
        return base,math.tointeger(tonumber(digits))+1
    end
    return text,0
end
local shows
local function show_rows()
    shows=shows or require('online.mmo.bodies.shows')
    return shows
end
local by_id,by_name
local function clip_rows()
    if not by_id then
        by_id,by_name={},{}
        for _,c in ipairs(require('online.mmo.bodies.clips')) do by_id[c.id]=c; by_name[c.name]=c.id end
    end
    return by_id,by_name
end
function Bodies.new(o)
    local self={}
    local bodies={} -- [slot]={who, look, outfit, name, tier, steps, at, got, handle, resize, failed, stuck}
    local tags={} -- The tag components of the last pass.
    local clips={} -- [id]=object; clip 0 the locomotion blend space.
    local queue,queued,failed={},{},{}
    local her_addr,swept,gen,view_sent,claimed,cored,last_file=nil,false,0,nil,false,false,nil
    local ALL_ON={}
    local switches=ALL_ON -- The bench's (bench()); a body built with others takes its tier again.
    local written=Display.text(0,{},{}) -- Nothing drawn: no file, no ask.
    local said={} -- Looks said once.
    local gear={} -- [key]=mesh, or false when it does not load (the gear meshes of paths.lua).
    local GEAR_PATHS={sword=Paths.SWORD,rifle=Paths.RIFLE,bike=Paths.BIKE}
    local GEAR_BITS={sword=1,rifle=2,bike=4} -- build.lua's Build.SWORD, RIFLE, BIKE.
    local realm -- nil: not looked up yet; false: missing; else {class=, lines=} (Display.text's realm).
    local fx -- nil: not looked up yet; else {fn=, cdo=, socks=} (Display.text's fx, without its assets).
    local fx_assets,fx_queue,fx_queued,fx_failed={},{},{},{} -- [index]=object; the asks waiting; the ones that failed.
    local function log(line) if o.log then o.log('realm bodies: '..line) end end
    local function want_clip(id)
        if clips[id] or queued[id] or failed[id] then return end
        queued[id]=true
        queue[#queue+1]=id
    end
    local function actors_file()
        local lines={}
        for _,b in pairs(bodies) do if b.handle then lines[#lines+1]=b.handle.path end end
        local k=o.build.keeper_path()
        if k then lines[#lines+1]=k end
        table.sort(lines)
        o.write(Display.ACTORS,#lines>0 and table.concat(lines,'\n')..'\n' or '')
    end
    local function release_size()
        for _,b in pairs(bodies) do if b.handle and b.resize then return end end
        if claimed then
            claimed=false
            local _,line=o.skel.release(Bodies.WHO)
            log(line)
        end
    end
    local function free(slot)
        local b=bodies[slot]
        bodies[slot]=nil
        if b and b.handle then
            pcall(o.build.free,b.handle)
            actors_file()
        end
        release_size()
    end
    -- The realm AnimBP, looked up once a Lua load: its class and the display file's lines, or false (one log line).
    local function lookup()
        local class=o.load.class_of(Bodies.ANIMBP)
        if not class then return nil end
        local vars,why=o.build.layout(class)
        local play,stop=o.valid(StaticFindObject(Bodies.PLAY)),o.valid(StaticFindObject(Bodies.STOP))
        if vars and play and stop then
            local slots={}
            for i,name in pairs(Bodies.SLOTS) do
                local index=tonumber(FName(name):GetComparisonIndex()) or 0
                -- 0 is None: the native part would refuse the whole display file.
                if index<=0 then return nil,'a montage slot name is not in the name table' end
                slots[i]={index,0}
            end
            return {class=class,lines={vars=vars,play=o.address(play),stop=o.address(stop),slots=slots}}
        end
        return nil,why or 'no AnimInstance montage function'
    end
    -- The sounds and effects' UFunctions, default objects and socket FNames, once a Lua load (DESIGN 10.10). A part
    -- that does not resolve is left out: the native part skips the keys that need it.
    local function fx_of()
        if fx then return fx end
        fx={fn={},cdo={},socks={}}
        for k,path in pairs(Bodies.FX) do
            local f=o.valid(StaticFindObject(path))
            fx.fn[k]=f and o.address(f) or nil
        end
        for k,path in pairs(Bodies.CDO) do
            local c=o.valid(StaticFindObject(path))
            fx.cdo[k]=c and o.address(c) or nil
        end
        local ok,why=pcall(function()
            for i,name in ipairs(show_rows().sockets) do
                local base,number=Bodies.split_name(name)
                local index=tonumber(FName(base):GetComparisonIndex()) or 0
                if index>0 then fx.socks[i]={index,number} end -- 0 is None: the native part would refuse the file.
            end
        end)
        if not ok then log('show socket names: '..tostring(why)) end
        return fx
    end
    local function realm_of()
        if realm~=nil then return realm or nil end
        local ok,got,why=pcall(lookup) -- A raise here would stop every pass: single-node bodies instead.
        if ok and got then
            realm=got
            return realm
        end
        if not ok then why=tostring(got) end
        realm=false
        log('the realm AnimBP does not load ('..(why or 'no '..Bodies.ANIMBP)..'): single-node bodies')
        return nil
    end
    -- The steps of a body: {key, path, kind} each, resolved one a pass. A roster look by its row, look 0 from the
    -- outfit, else EVE's base suit (zero outfit).
    local function plan(b,base)
        local steps={{key='loco',path=Bodies.LOCO,kind='asset'}}
        local function step(key,path,kind) if path then steps[#steps+1]={key=key,path=path,kind=kind or 'asset'} end end
        local row=not base and Looks[b.look]
        if row then
            step('body',row.body,'mesh')
            if not row.hide_face then step('face',row.face or Paths.FACE,'mesh') end
            step('physics',row.physics)
            for i,m in ipairs(row.materials or {}) do step('mat'..i,m.path) end
            if row.hair then step('piece1',row.hair,'mesh'); step('anim1',row.hair_anim,'class') end
            b.row,b.parts,b.resize=row,nil,row.resize==true
        else
            if b.look~=0 and not said[b.look] and not base then
                said[b.look]=true
                log('look '..tostring(b.look)..' is not in looks.lua: EVE\'s base suit')
            end
            local parts=o.outfit.parts(not base and b.look==0 and b.outfit or Bodies.ZERO)
            step('body',parts.body,'mesh')
            step('face',Paths.FACE,'mesh')
            step('physics',Ponytail.physics(parts.body),'physics')
            for i,p in ipairs(parts.pieces) do
                step('piece'..i,p.path,'mesh')
                step('anim'..i,p.anim,'class')
                if p.part=='pony' then step('cloth'..i,Ponytail.collision(parts.body)) end
            end
            for i,m in ipairs(parts.materials) do step('mat'..i,m.material) end
            b.row,b.parts,b.resize=nil,parts,false
        end
        b.steps,b.at,b.got,b.base=steps,1,{},base
    end
    local function spec_of(b)
        local g=b.got
        local r=realm_of()
        local s={body=g.body,face=g.face,loco=g.loco,materials={},pieces={},anim_class=r and r.class,pony=not b.row}
        if b.row then
            local r=b.row
            s.physics=g.physics
            for i,m in ipairs(r.materials or {}) do
                if g['mat'..i] then s.materials[#s.materials+1]={slot=m.slot,object=g['mat'..i]} end
            end
            if r.hair and g.piece1 then
                s.pieces[1]={mesh=g.piece1,anim=g.anim1,socket='Bip001-Head',loc=r.location,rot=r.rotation}
            end
        else
            s.physics=g.physics
            local parts,by_part=b.parts,{}
            for i,p in ipairs(parts.pieces) do
                if g['piece'..i] then
                    local piece={mesh=g['piece'..i],anim=g['anim'..i],socket=p.socket,loc=p.loc,rot=p.rot,
                        cloth=g['cloth'..i],materials={},acc=p.part=='ear' or p.part=='face'}
                    s.pieces[#s.pieces+1]=piece
                    by_part[p.part]=piece
                end
            end
            for i,m in ipairs(parts.materials) do
                local object=g['mat'..i]
                if object and m.part=='body' then s.materials[#s.materials+1]={slot=m.index,object=object}
                elseif object and by_part[m.part] then
                    local list=by_part[m.part].materials
                    list[#list+1]={index=m.index,object=object}
                end
            end
        end
        return s
    end
    -- The body of b on b's tier; a switch that raises leaves it as it is (stuck, one log line a Lua load).
    local function retier(slot,b)
        if b.stuck then return end
        if (b.handle.switched or ALL_ON)~=switches then b.handle.switched,b.handle.tier=switches,nil end
        if b.handle.tier==b.tier then return end
        local ok,why=pcall(o.build.tier,b.handle,b.tier,switches)
        if not ok then
            b.stuck=true
            if not said.tier then
                said.tier=true
                log('slot '..slot..': the tier does not switch ('..tostring(why)..')')
            end
        elseif b.handle.post_why and not said.post then
            said.post=true
            log('slot '..slot..': the post-process AnimBP stays on ('..b.handle.post_why..')')
        end
        if ok and b.handle.springs_why and not said.springs then
            said.springs=true
            log('slot '..slot..': the spring bones stay as they are ('..b.handle.springs_why..')')
        end
    end
    -- One step of a building body; the spawn after its last.
    local function build(slot,b,eve)
        local st=b.steps[b.at]
        if st then
            b.at=b.at+1
            local got
            if st.kind=='mesh' then got=o.load.mesh(st.path)
            elseif st.kind=='class' then got=o.load.class_of(st.path)
            elseif st.kind=='physics' then -- SB's name rule only when the body mesh has none of its own.
                local own=b.got.body and o.valid(b.got.body.PhysicsAsset)
                got=not own and o.load.asset(st.path) or nil
            else got=o.load.asset(st.path) end
            b.got[st.key]=got
            if st.key=='loco' and got then clips[0]=got end
            if st.key=='body' and not got then
                if b.base then
                    b.failed=true
                    log('slot '..slot..': EVE\'s base body does not load')
                    return
                end
                if not said['body'..tostring(b.look)] then
                    said['body'..tostring(b.look)]=true
                    log('look '..tostring(b.look)..': '..tostring(st.path)..' does not load: EVE\'s base suit')
                end
                plan(b,true)
            end
            return
        end
        local ok,h=pcall(o.build.spawn,spec_of(b),eve)
        if not ok then
            b.failed=true
            log('slot '..slot..': '..tostring(h))
            return
        end
        b.handle=h
        retier(slot,b)
        if h.why and not said.why then
            said.why=true
            log('slot '..slot..': '..h.why..': single-node')
        end
        actors_file()
        if b.resize and not claimed then
            local done,line=o.skel.claim(Bodies.WHO,b.got.body)
            claimed=done
            log(line)
        end
    end
    -- The tag of b: its name while it is a drawn full body under 30 m from cam, else none.
    local function retag(b,cam)
        local h=b.handle
        local ok,why=pcall(function()
            local want=cam and h.tier=='f' and b.name~='' and Frame.near(o.build.seen(h),cam) and b.name or nil
            if want or h.tag then o.build.tag(h,want) end
        end)
        if not ok and not said.tag then
            said.tag=true
            log('name tag: '..tostring(why))
        end
        if h.tag then tags[#tags+1]=h.tag end
    end
    function self.bench(s) switches=s and next(s)~=nil and s or ALL_ON end
    function self.tagged()
        local out={}
        for _,t in ipairs(tags) do if o.valid(t) then out[#out+1]=t end end
        return out
    end
    function self.free_all(why)
        local any=false
        for slot in pairs(bodies) do free(slot); any=true end
        if any then log('every body freed: '..why) end
    end
    -- The bodies an earlier Lua load left (coop-realm-actors.txt), once a load.
    function self.sweep()
        swept=true
        local text=o.read(Display.ACTORS)
        if not text or text=='' then return end
        for p in text:gmatch('[^\n]+') do pcall(o.build.sweep,p) end
        o.write(Display.ACTORS,'')
    end
    local function clear_cache()
        clips,queue,queued,failed,cored={},{},{},{},false
        pcall(o.build.drop_keeper)
    end
    function self.pass()
        if not swept then self.sweep() end
        local eve=o.her()
        local addr=eve and o.address(eve)
        if addr~=her_addr then
            if her_addr~=nil then
                self.free_all('a new EVE')
                clear_cache()
                actors_file()
            end
            her_addr=addr
        end
        local st=Display.status(o.status())
        local file=st and st.slots>0 and eve and (Display.read_bodies(o.read(Display.BODIES)) or last_file) or nil
        last_file=file -- A file caught while the worker renames it: the last one read stands in.
        local want=file and file.bodies or {}
        for slot,b in pairs(bodies) do
            local w=want[slot]
            if not w or w.who~=b.who or w.look~=b.look or w.outfit~=b.outfit then free(slot)
            else b.tier,b.name,b.gear=w.tier,w.name,w.gear end -- A name, a tier or the gear: the same body.
        end
        for slot,w in pairs(want) do
            if not bodies[slot] then
                local b={who=w.who,look=w.look,outfit=w.outfit,name=w.name,tier=w.tier,gear=w.gear}
                bodies[slot]=b
                plan(b,false)
            end
        end
        if next(want)~=nil and not cored and not switches.cold then
            cored=true
            local _,names=clip_rows()
            for _,n in ipairs(Bodies.CORE) do if names[n] then want_clip(names[n]) end end
        end
        for _,id in ipairs(st and st.need or {}) do want_clip(id) end
        for _,i in ipairs(st and st.fx or {}) do
            if not (fx_assets[i] or fx_queued[i] or fx_failed[i]) then
                fx_queued[i]=true
                fx_queue[#fx_queue+1]=i
            end
        end
        for slot,b in pairs(bodies) do
            if eve and not b.handle and not b.failed then build(slot,b,eve) end
        end
        local keeper_mesh
        for _,b in pairs(bodies) do if b.handle then keeper_mesh=b.got.body; break end end
        local rows=clip_rows()
        for _=1,Bodies.CLIPS_A_PASS do
            if not (eve and keeper_mesh and #queue>0) then break end
            local id=table.remove(queue,1)
            queued[id]=nil
            local c=rows[id]
            local clip=c and o.load.asset(c.path..'.'..c.name)
            if clip then
                clips[id]=clip
                local made=o.build.keep(clip,keeper_mesh,eve)
                if made then actors_file() end
            else
                failed[id]=true
                log('clip '..tostring(id)..' does not load')
            end
        end
        for _=1,Bodies.FX_A_PASS do -- The show assets the native part asked: one path a pass.
            if not (eve and #fx_queue>0) then break end
            local i=table.remove(fx_queue,1)
            fx_queued[i]=nil
            local path=show_rows().assets[i]
            local got=path and o.load.asset(path)
            if got then fx_assets[i]=got
            else
                fx_failed[i]=true
                log('show asset '..tostring(path or i)..' does not load')
            end
        end
        for _,key in ipairs({'sword','rifle','bike'}) do -- The gear a body wants: one mesh loaded a pass.
            local wanted=false
            for _,b in pairs(bodies) do if b.handle and (b.gear or 0)&GEAR_BITS[key]~=0 then wanted=true end end
            if wanted and gear[key]==nil then
                gear[key]=o.load.mesh(GEAR_PATHS[key]) or false
                if not gear[key] then log(key..': '..GEAR_PATHS[key]..' does not load') end
                break
            end
        end
        local meshes={sword=gear.sword or nil,rifle=gear.rifle or nil,bike=gear.bike or nil}
        local listed={}
        tags={}
        local cam=next(bodies) and o.camera()
        for slot,b in pairs(bodies) do
            if b.handle then
                retier(slot,b)
                retag(b,cam)
                local ok,why=pcall(o.build.gear,b.handle,b.gear,meshes,Paths.HAND_SOCKET)
                if not ok and not said.gear then
                    said.gear=true
                    log('slot '..slot..': gear: '..tostring(why))
                end
                local sword=b.handle.gear and b.handle.gear.sword
                listed[#listed+1]={slot=slot,who=b.who,actor=o.address(b.handle.actor),mesh=o.address(b.handle.body),
                    anim=o.address(b.handle.anim),tier=b.handle.tier,abp=b.handle.abp,
                    weapon=sword and sword.on and o.address(sword.c) or nil}
            end
        end
        table.sort(listed,function(a,b) return a.slot<b.slot end)
        local addresses={}
        for id,c in pairs(clips) do
            if o.valid(c) then addresses[id]=o.address(c) else clips[id]=nil end -- Collected: loaded again if asked.
        end
        local fx_lines
        if #listed>0 or fx then
            local f=fx_of()
            local loaded={}
            for i,a in pairs(fx_assets) do
                if o.valid(a) then loaded[i]=o.address(a) else fx_assets[i]=nil end -- Collected: loaded again if asked.
            end
            fx_lines={fn=f.fn,cdo=f.cdo,socks=f.socks,assets=loaded}
        end
        local lines=realm and realm.lines or nil
        local body=Display.text(0,listed,addresses,lines,fx_lines)
        if body~=written then
            gen=gen+1
            local text=Display.text(gen,listed,addresses,lines,fx_lines)
            if o.write(Display.FILE,text) and o.ask('realm display '..gen) then written=body end
        end
        local bits=st and o.view() -- Only while the native part draws or asks: no ask on a load with no realm.
        if bits and bits~=view_sent and o.ask('realm view '..bits) then view_sent=bits end
    end
    return self
end
return Bodies
