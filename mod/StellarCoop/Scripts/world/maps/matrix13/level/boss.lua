-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Matrix XIII's Lion and Gardener when the game spawns them from their spawn rows (DLC02_40_E_CharS_051 and
-- DLC02_20_E_CharS_904, the mxspawn batch; world/maps/matrix13/level/travel.lua ticks this file).
-- fight/bosses/enemy.lua fixes only the bodies its own spawn call made, so in world 2800, once a second, this file
-- looks for a body of each boss's blueprint within NEAR of its spawn point and fixes it once: the Lion through
-- fight/bosses/lion.lua's adopt (the anim instance its mesh lacks, else the hidden Behemoth leader), the Gardener's
-- mesh turned -90 degrees about its root (its skeleton faces +Y). While a boss it fixed lives, the boss bar's name
-- reads its name in the game's language (world/maps/matrix13/words.lua's boss.<name>; in French as LIST's fr) instead
-- of the row name (<M_LionC>, <M_Gardener>); its text blocks are walked for under the arrival's black, then found by
-- their path. One [MXBOSS] line a fix. When EVE stands within
-- ARENA of a boss point for WAIT s with no body there, one line says so and that coop mxiii boss spawns one; that
-- command is the key-0 fallback: coop lion's or coop gardener fight's own spawn, with no spawn row (no saved death, no
-- zone storage). It is never automatic: a boss killed in an earlier session stays dead through its row's SaveType, and
-- an automatic spawn would bring it back at every visit. The Stalker is a plain row-backed character and needs neither:
-- it is listed for its death alone. A body of the three seen near its point is followed wherever it goes, and its death
-- (not standing, no controller; a dying body loses its controller at once) sets Boss.dead[row] and logs one line;
-- world/maps/matrix13/quest/zone_talks.lua reads that. A body that disappears without that read (a camp rest resets the
-- zone) counts as no death. The fallback Lion has no spawn row, so no EventOnDead: its death read here fires the row's
-- three events that enable the fan levers (CreateSBZoneEvent kind 10, as the row's ZoneEventTable rows say; read on
-- build 26123051: exec 0x142669a50 queues it, FUN_141abdd80 runs it through RunEvent FUN_141ca5a10, whose case 10
-- FUN_141ca3000 applies the EventEnvControlTable row of that name; never run in game).
local U=require('core.unreal')
local N=require('core.player')
local Rows=require('world.maps.matrix13.level.rows')
local W=require('world.maps.matrix13.words')
local culture_of=require('world.maps.matrix13.culture')
local Boss={}
Boss.MAP='/mxiii_p'
-- fr: the French name on the boss bar (the Lion has none in SB; the Gardener is SB's Char_M_Gardener_AlbumName).
Boss.LIST={
    {row='DLC02_40_E_CharS_051',name='Lion',fr='Lion',class='CH_M_NA_02_BluePrint_Large_C',shown='^<M_LionC[%w_]*>$',
        fix='lion',on_dead={'DLC02_40_E_EnvC_631','DLC02_40_E_EnvC_632','DLC02_40_E_EnvC_633'}},
    {row='DLC02_20_E_CharS_904',name='Gardener',fr='La guivre',class='CH_M_NA_01_BluePrint_C',
        shown='^<M_Gardener[%w_]*>$',fix='gardener',mesh_yaw=-90},
    -- [inference] The class of CharacterAppearanceTable's M_Sawshark row, which its donor row's look is taken to use.
    {row='DLC02_30_E_CharS_029',name='Stalker',class='CH_M_NA_13_Blueprint_C'},
}
Boss.dead={} -- By row: the bosses seen dying this Lua load (world/maps/matrix13/quest/zone_talks.lua keeps them per
-- save).
-- cm: a body this near its point is the row's; EVE this near a point is in its arena; a point this near EVE is looked
-- at (a body search may walk every object, 25 to 80 ms, so only near a boss); s EVE waits in an arena before the note.
Boss.NEAR,Boss.ARENA,Boss.LOOK,Boss.WAIT=3000,2500,8000,20
local EVERY,LOOK=1,10 -- s between passes, s between looks for the boss bar's text blocks.
local ENV_CONTROL=10 -- ESBZoneEventType ZoneEvent_ZoneEnvControl (enum entry 10 at 0x145e29ba0, build 26123051).
-- The only zone events this file fires: the Lion's three lever events, kind 10.
function Boss.allowed(kind,name)
    return kind==ENV_CONTROL and (name=='DLC02_40_E_EnvC_631' or name=='DLC02_40_E_EnvC_632'
        or name=='DLC02_40_E_EnvC_633')
end
local function find_name(t) return FName(t,EFindName.FNAME_Find) end
local function zone_event(kind,name)
    assert(Boss.allowed(kind,name),'zone event refused')
    U.find('/Script/SB.Default__SBBlueprintLibrary'):CreateSBZoneEvent(kind,find_name(name))
end
local BOSS_TEXT,LIVE='TextBlock_BossName','/Engine/Transient'
local LANGUAGE='/Script/Engine.Default__KismetInternationalizationLibrary'

local function far(a,b) return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2) end
local function xyz(t) return {X=t[1],Y=t[2],Z=t[3]} end

-- o: log (the [MXBOSS] lines), lion() and gardener() (fight/bosses/lion.lua's and fight/bosses/gardener.lua's
-- instances, read at each call; nil, or nil from the call: no fix, no fallback), points
-- (world/maps/matrix13/level/rows.lua's BOSS by default), find(path) (the object at a path, or nil; core/unreal.lua's
-- object_at).
function Boss.new(o)
    local log=o.log
    local points=o.points or Rows.BOSS
    local self={}
    local next_pass,next_look,blocks=0,0,{}
    local primed,paths=false,{} -- Primed under the arrival's black; the boss bar's text block paths.
    local state={} -- By row: fixed (the body's address), waited (os.clock EVE came near), said, fallback (spawned so).
    local world=nil -- The address of the world state was read in.
    local function reset()
        world,blocks=nil,{}
        for _,b in ipairs(Boss.LIST) do state[b.row]={} end
    end
    reset()
    local function in_world()
        local ok,map,eve=pcall(function()
            local x=U.valid(N.her())
            return x and U.map_of(x),x
        end)
        return ok and map and map:sub(-#Boss.MAP)==Boss.MAP and eve or nil
    end
    local function fix(b,c)
        if not b.fix then return 'no fix needed' end
        if b.fix=='lion' then
            local lion=o.lion and o.lion()
            if not lion or not lion.adopt then return 'no coop lion to fix it' end
            return lion.adopt(c)
        end
        local m=assert(U.valid(c.Mesh),'no mesh on the body')
        m:K2_SetRelativeRotation({Pitch=0,Yaw=b.mesh_yaw,Roll=0},false,{},false)
        return string.format('mesh turned %d degrees',b.mesh_yaw)
    end
    local function fire(b)
        for _,event in ipairs(b.on_dead or {}) do
            local ok,e=pcall(zone_event,ENV_CONTROL,event)
            log('fallback '..b.name..' dead: '..event..(ok and ' fired' or ' not fired ('..tostring(e)..')'))
        end
    end
    -- The boss bar's text blocks into blocks by a walk of every object; their paths.
    local function walk_blocks()
        local found={}
        U.each(FindAllOf('TextBlock') or {},function(_,t)
            t=U.valid(t)
            if t and U.text(t:GetFName())==BOSS_TEXT and U.text(t:GetFullName()):find(LIVE,1,true) then
                blocks[#blocks+1]=t
                found[#found+1]=U.text(t:GetFullName()):match('^%S+ (.+)$')
            end
        end)
        return found
    end
    -- The boss bar's name in the game's language (English when the language read fails), while a fixed boss lives.
    local function names(now,living)
        if not next(living) then return end
        local held=false
        for _,t in ipairs(blocks) do held=held or U.valid(t)~=nil end
        if not held and now>=next_look then
            next_look,blocks=now+LOOK,{}
            if primed then -- No walk in play: the paths prime() kept (o.find, a name-hash find).
                for _,p in ipairs(paths) do
                    local t=U.valid(o.find(p))
                    if t then blocks[#blocks+1]=t end
                end
            else walk_blocks() end
        end
        for _,t in ipairs(blocks) do
            local shown=U.valid(t) and U.text(t:GetText())
            for _,b in ipairs(Boss.LIST) do
                if shown and living[b.row] and b.shown and shown:find(b.shown) then
                    local read,raw=pcall(function() return U.text(U.find(LANGUAGE):GetCurrentLanguage()) end)
                    local name=W.line(culture_of(read and raw or nil),'boss.'..b.name,b.name,b.fr)
                    t:SetText(FText(name))
                    log(string.format('boss name: %s -> %s',shown,name))
                end
            end
        end
    end
    local function pass(now,eve)
        local here=U.value_of(eve:K2_GetActorLocation())
        local living={}
        for _,b in ipairs(Boss.LIST) do
            local s,p=state[b.row],points[b.row]
            local spot=p and xyz(p.at)
            local seen=s.body and U.valid(s.body)
            if seen then
                local st=seen.InteractionState
                if type(st)=='number' and st~=0 and st~=1 and not U.valid(seen.Controller) then
                    s.body,Boss.dead[b.row]=nil,true
                    log(string.format('%s %s dead',b.name,b.row))
                    if s.fallback then fire(b) end
                end
            end
            if spot and far(here,spot)<=Boss.LOOK then
                local found=U.actors_of(U.find('/Script/SB.SBCharacter'),b.class,eve)
                local body=nil
                for _,c in ipairs(found) do
                    local ok,d=pcall(function() return far(U.value_of(c:K2_GetActorLocation()),spot) end)
                    if ok and d<=Boss.NEAR and U.text(c:GetFullName()):match('^%S+')==b.class then body=c end
                end
                if body then
                    living[b.row]=true
                    if not Boss.dead[b.row] then s.body=body end
                    local a=U.address(body)
                    if s.fixed~=a then
                        s.fixed=a
                        local ok,said=pcall(fix,b,body)
                        log(string.format('%s %s found near its point: %s',b.name,b.row,ok and said or 'not fixed ('
                            ..tostring(said)..')'))
                    end
                    s.waited=nil
                elseif far(here,spot)<=Boss.ARENA then
                    s.waited=s.waited or now
                    if b.fix and now-s.waited>=Boss.WAIT and not s.said then
                        s.said=true
                        log(string.format('no %s body within %d m of %s after %d s: coop mxiii boss spawns one (key 0, '
                            ..'no saved death)',b.name,Boss.NEAR//100,b.row,Boss.WAIT))
                    end
                else
                    s.waited=nil
                end
            end
        end
        names(now,living)
    end
    function self.tick()
        local now=os.clock()
        if now<next_pass then return end
        next_pass=now+EVERY
        local eve=in_world()
        if not eve then return reset() end
        -- By address: a reload of world 2800 that no tick saw out of it frees the bodies and blocks held.
        local w=U.valid(eve:GetWorld())
        local here=w and U.address(w)
        if world and here~=world then reset() end
        world=here
        local ok,e=pcall(pass,now,eve)
        if not ok then log('pass failed: '..tostring(e)) end
    end
    -- Under the arrival's black (world/maps/matrix13/level/travel.lua): the class hash's proof (core/unreal.lua's
    -- actors_of, one walk of the player controllers once a Lua load), then the boss bar's text blocks walked for once
    -- and their paths kept. No block found (the bar not built yet) or a failed walk: not primed, so the look walks as
    -- before.
    function self.prime(eve)
        local ok,e=pcall(function()
            U.actors_of(U.find('/Script/Engine.PlayerController'),'PlayerController',eve)
            blocks={}
            paths=walk_blocks()
        end)
        primed=ok and #paths>0
        if not ok then log('prime failed: '..tostring(e)) end
    end
    -- coop mxiii boss: the boss whose point is nearest EVE within ARENA, spawned by its own command.
    function self.command()
        local eve=in_world()
        if not eve then return false,'coop mxiii boss works in Matrix XIII only' end
        local here=U.value_of(eve:K2_GetActorLocation())
        local best,d
        for _,b in ipairs(Boss.LIST) do
            local p=b.fix and points[b.row]
            local x=p and far(here,xyz(p.at))
            if x and x<=Boss.ARENA and (not d or x<d) then best,d=b,x end
        end
        if not best then return false,'coop mxiii boss: no Lion or Gardener spawn point within 25 m' end
        log('fallback: '..best.name..' by its own command, key 0, no saved death')
        state[best.row].fallback=true
        if best.fix=='lion' then
            local lion=o.lion and o.lion()
            if not lion then return false,'coop mxiii boss: no coop lion' end
            return lion.command()
        end
        local gardener=o.gardener and o.gardener()
        if not gardener then return false,'coop mxiii boss: no coop gardener fight' end
        return gardener.command()
    end
    return self
end
return Boss
