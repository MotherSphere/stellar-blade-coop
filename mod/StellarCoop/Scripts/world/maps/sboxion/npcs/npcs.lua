-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- SBO Xion's NPCs (world/maps/sboxion/sboxion.lua starts this part at each arrival and ticks it each 250 ms pass while
-- EVE's map is SBO Xion, after the rooms). Experimental: none of the underground district's NPCs has run in game.
-- An NPC of LIST is a display body in a room or on the underground district's plate, as
-- world/maps/matrix13/level/mila.lua makes Mila: a plain actor with one SkeletalMeshComponent that loops a clip
-- (world.body, core/actors.lua's spawn), collision off, no SB character, no row, no AI. So nothing of it can fight, die
-- or reach a save, SB shows no Talk prompt on it and each game makes its own. The mesh and every clip of a row are on
-- one skeleton, read from the store entries of the game's pakchunk0 (build 26123051): CH_NPC_EngineerMale and its six
-- clips all import CH_NPC_EngineerMale_Skeleton. The district's meshes and clips import CH_NPC_XionGuard_Skeleton,
-- CH_NPC_CitizenMale_A_Skeleton (the A, B and C meshes), CH_NPC_CitizenFemale_A_Skeleton,
-- CH_NPC_ScavengerFemale_A_Skeleton or CH_NPC_EngineerMale_Skeleton, each row its own mesh's (read again on
-- 2026-11-27 and on 2026-11-28 for the plate's rows).
-- Where it stands: a row's place and yaw are world numbers, made from the room's frame in its layout (room origin
-- plus the spot turned by the room's inward yaw). A skeletal mesh of SB faces its +Y [inference, as Mila's], so the
-- mesh turns MESH_YAW more.
-- When it is there: EVE within NEAR cm and the room's level loaded and visible (world.levels, asked again each WAIT
-- passes while it is not). A room the pak does not hold (o.gate, asked at each arrival) has no NPC and reads no
-- level. The body goes when she is FAR cm away. A body the engine dropped is removed and made again, DROPS times a
-- stay at most. A map change takes the actor with the world. coop off removes it.
-- The talk: EVE inside the room (past its door wall, by the room's frame) and within TALK cm of a body gets its line
-- once (o.say, the feed or the line above EVE). She gets it again only after she went AGAIN cm away. From the street a
-- wall stands between them, so nothing is said there. The plate's NPCs stand 3.7 m and more under the lower street
-- (the gate guard at Z -596, the street at G18 at -228), past TALK.
-- coop xion npc: the clip (a number of the row's clips) and a turn of the mesh in degrees, picked by hand for the NPC
-- nearest to EVE, for this Lua load only, on its body at once. A pick also lets a body that failed try again.
-- Shelter: rain, a storm, snow, sand or a toxic storm drawn at WET or more (world/weather's export, its wx= line) sends
-- an NPC whose row has a dry spot there; below WET it goes back. Either move happens only while EVE is more than SIGHT
-- cm from both spots, so she never sees it. A body shown at that moment moves through the engine's body_turn
-- (K2_SetWorldLocationAndRotation on its mesh, a place change); one not shown is made at the spot it is at when she
-- comes near. Each move says so once. A dry spot stands in its row's level, on the room side of its frame: the talk
-- keeps the row's frame. The dry spots are chosen in game: none is filled yet. Each arrival starts at home.
-- A body that cannot be made says so once and is not tried again until the next arrival or a pick. An error in a pass
-- turns the part off with one log line until the next arrival. Each body's actor path is kept in the store
-- (coop-xion-npcs.txt), so the next Lua load (Ctrl+R) removes the bodies this one left.
-- tests/lua/world/maps/sboxion/npcs/npcs_test.lua covers it.
local U=require('core.unreal')
local Keep=require('core.keep')
local Npcs={NEAR=3000,FAR=3500,TALK=300,AGAIN=600,WAIT=8,DROPS=3,MESH_YAW=-90,WET=0.3,SIGHT=3000}
local SHELTER={rain=true,storm=true,snow=true,sand=true,toxic=true} -- The kinds an NPC takes shelter from.
-- Copy of world/weather/weather.lua's DRAWN: the wx= states that draw the weather (off, none and down do not).
local DRAWN={on=true,held=true,still=true}
-- Is wx (the weather export's now(): the wx= line as a table, or nil) one to take shelter from.
function Npcs.wet(wx)
    return wx~=nil and DRAWN[wx.state]==true and SHELTER[wx.k]==true and (tonumber(wx.a) or 0)>=Npcs.WET
end
local NPC='/Game/Art/Character/NPC/'
local ENGINEER,GUARD,MALE=NPC..'CH_NPC_EngineerMale/',NPC..'CH_NPC_XionGuard/',NPC..'CH_NPC_CitizenMale_A/'
local FEMALE,SCAVENGER=NPC..'CH_NPC_CitizenFemale_A/',NPC..'CH_NPC_ScavengerFemale_A/'
local function asset(dir,name) return dir..name..'.'..name end
local function clips(dir,names)
    local out={}
    for i,name in ipairs(names) do out[i]=asset(dir,name) end
    return out
end
-- name: the key of its words (ui/text: xion.<name> and xion.<name>_hello). room: the level it stands in. frame: the
-- room's origin (the middle of its door wall) and its inward yaw, as its layout gives them. On the district's plate
-- an NPC in the open has the plate's edge as its frame. dry (optional): its spot out of the weather, {X=,Y=,Z=,yaw=}.
Npcs.LIST={
    -- The repairer of the repair shop D011, at the workbench with the tool board: the spot (132, -347) of the room's
    -- layout, facing the bench.
    {name='repairer',room='Xion_Rooms_D011',mesh=asset(ENGINEER,'CH_NPC_EngineerMale'),
        clips=clips(ENGINEER..'Animation/',{'N_Engineer_Work1','N_Engineer_Work2','N_Engineer_Work3',
            'N_Engineer_Dusting','N_Engineer_Snooping','N_Engineer_Idle'}),
        at={X=-10931.7,Y=3145.4,Z=414.0},yaw=-70,frame={X=-10650.4,Y=3388.3,yaw=-70}},
    -- The underground district (the plate of the eighth full test build): ten bodies, each place and yaw from the
    -- plate's layout of 28 November 2026, on the floor it stands on. room: the level of that floor. frame: the door
    -- wall of the NPC's room, turned inward, or for an NPC in the open the plate's edge on the side of G18's tunnel
    -- (grid u 26.91, v 35.5, the middle of that edge), turned inward. Each mesh, clips and skeleton as the district
    -- before the plate had them for the same role.
    -- The gate guard at the foot of the arch stair, on the terrace.
    {name='plate_gate_guard',room='Under_P1_Streets',mesh=asset(GUARD,'CH_NPC_XionGuard'),
        clips=clips(GUARD..'Animation/',{'N_XionGuard_KeepWatch1','N_XionGuard_KeepWatch2',
            'N_XionGuard_Idle','N_XionGuard_Idle2'}),
        at={X=-27.9,Y=6333.9,Z=-596.0},yaw=220,frame={X=-220.5,Y=4449.2,yaw=130}},
    -- The storyteller on the placette, by the cafe tables.
    {name='plate_storyteller',room='Under_P1_Streets',mesh=asset(MALE,'CH_NPC_CitizenMale_B'),
        clips=clips(MALE..'Animation/',{'N_Citizen_Stand_Talk_Loop','N_Citizen_Idle'}),
        at={X=-1188.6,Y=6534.8,Z=-1107.0},yaw=310,frame={X=-220.5,Y=4449.2,yaw=130}},
    -- The porter in her store under the yard, 2.25 m inside its door.
    {name='plate_porter',room='Under_P1_Shops',mesh=asset(SCAVENGER,'CH_NPC_ScavengerFemale_A'),
        clips=clips(SCAVENGER..'Animation/',{'N_Scavenger_Idle3','N_Scavenger_Idle1'}),
        at={X=-664.9,Y=5381.7,Z=-1103.0},yaw=220,frame={X=-766.9,Y=5161.6,yaw=43}},
    -- The welder in the junk yard's court, facing the rack by its back gate.
    {name='plate_welder',room='Under_P1_Shops',mesh=asset(ENGINEER,'CH_NPC_EngineerMale'),
        clips=clips(ENGINEER..'Animation/',{'N_Engineer_Work2','N_Engineer_Work1','N_Engineer_Work3'}),
        at={X=-649.6,Y=7666.0,Z=-1103.0},yaw=143,frame={X=-220.5,Y=4449.2,yaw=130}},
    -- A stall keeper at the stall on crates.
    {name='plate_stall_keeper_1',room='Under_P1_Streets',mesh=asset(FEMALE,'CH_NPC_CitizenFemale_A'),
        clips=clips(FEMALE..'Animation/',{'N_Citizen_Idle','N_Citizen_Stand_CrossArms','N_Citizen_Stand_Talk_Loop'}),
        at={X=-2437.0,Y=5409.0,Z=-1105.0},yaw=198,frame={X=-220.5,Y=4449.2,yaw=130}},
    -- A stall keeper at the vending kiosk.
    {name='plate_stall_keeper_2',room='Under_P1_Streets',mesh=asset(SCAVENGER,'CH_NPC_ScavengerFemale_A'),
        clips=clips(SCAVENGER..'Animation/',{'N_Scavenger_Idle1','N_Scavenger_Idle2','N_Scavenger_Idle3'}),
        at={X=-584.6,Y=6624.0,Z=-1107.0},yaw=159,frame={X=-220.5,Y=4449.2,yaw=130}},
    -- The cook behind the cantine's counter, 3.04 m inside its door.
    {name='plate_stall_keeper_3',room='Under_P1_Shops',mesh=asset(MALE,'CH_NPC_CitizenMale_C'),
        clips=clips(MALE..'Animation/',{'N_Citizen_Idle','N_Citizen_Stand_CrossArms','N_Citizen_Stand_Talk_Loop'}),
        at={X=-1158.5,Y=4445.4,Z=-1104.0},yaw=47,frame={X=-932.7,Y=4242.1,yaw=137}},
    -- A resident in the house with the lean-to, 4.17 m inside its door.
    {name='plate_resident_a',room='Under_P1_Streets',mesh=asset(MALE,'CH_NPC_CitizenMale_A'),
        clips=clips(MALE..'Animation/',{'N_Citizen_Idle','N_Citizen_Stand_Talk_Loop'}),
        at={X=-3281.4,Y=5979.7,Z=-1104.0},yaw=297,frame={X=-2906.6,Y=6163.8,yaw=207}},
    -- The mechanic at the radio shop's screens, 3.40 m inside its door.
    {name='plate_mechanic',room='Under_P1_Shops',mesh=asset(ENGINEER,'CH_NPC_EngineerMale_B'),
        clips=clips(ENGINEER..'Animation/',{'N_Engineer_Work1','N_Engineer_Work2',
            'N_Engineer_Work3','N_Engineer_Idle'}),
        at={X=-1984.4,Y=4091.8,Z=-1105.0},yaw=305,frame={X=-2180.3,Y=4369.8,yaw=305}},
    -- A resident in the plank home, 3.66 m inside its open side.
    {name='plate_resident_b',room='Under_P1_Shops',mesh=asset(FEMALE,'CH_NPC_CitizenFemale_A'),
        clips=clips(FEMALE..'Animation/',{'N_Citizen_Stand_Talk_Loop','N_Citizen_Idle'}),
        at={X=-3733.0,Y=6984.6,Z=-1103.0},yaw=224,frame={X=-3505.1,Y=7274.9,yaw=224}},
}
do
    local paths={}
    for _,n in ipairs(Npcs.LIST) do
        paths[#paths+1]=n.mesh
        for _,c in ipairs(n.clips) do paths[#paths+1]=c end
    end
    Keep.want(paths)
end
local function place(at) return string.format('(%.0f, %.0f, %.0f)',at.X,at.Y,at.Z) end
local function far(p,at) return math.sqrt((at.X-p.X)^2+(at.Y-p.Y)^2+(at.Z-p.Z)^2) end
local function short(path) return path:match('[^.]+$') end
-- Is a place inside the NPC's room: past the door wall along the room's inward yaw.
local function inside(n,at)
    local a=math.rad(n.frame.yaw)
    return (at.X-n.frame.X)*math.cos(a)+(at.Y-n.frame.Y)*math.sin(a)>=0
end

-- o: log(m), world, the engine calls (world/maps/sboxion/engine.lua's body, body_clip, body_turn, body_same,
-- body_gone, body_sweep and levels; a fake in the tests), weather() (world/weather's now(): the wx= line as a table,
-- nil while that module is off; optional: without it no weather), say(name) (shows the NPC's line; optional), store
-- (core/link.lua's store for the bodies' actor paths: save(line), load(); optional) and gate(umap) (true when the pak
-- holds the room level of that game path; optional: without it every room counts as held).
function Npcs.new(o)
    local log,world=o.log,o.world
    local store=o.store or {save=function() return true end,load=function() end}
    local off=nil -- The error that turned the part off until the next arrival.
    -- By row: {shown=<world.body's display>, failed=, spoke=, shut=<said>, wait=<passes>, drops=, absent=<no room>,
    -- dry=<at its dry spot>}.
    local state={}
    local pick={} -- By row: {clip=<a number of its clips>, turn=<degrees>}, coop xion npc's choice.
    local last=nil -- Where EVE was at the last pass.
    local self={}
    for i in ipairs(Npcs.LIST) do state[i],pick[i]={},{clip=1,turn=0} end
    -- Where row i stands now: its dry spot while sheltered, else its own.
    local function spot(i)
        local n=Npcs.LIST[i]
        if state[i].dry then return n.dry,n.dry.yaw end
        return n.at,n.yaw
    end
    local function yaw_of(i) return select(2,spot(i))+Npcs.MESH_YAW+pick[i].turn end
    -- The shown bodies' actor paths in the store, <name>=<path> each.
    local function save()
        local parts={}
        for i,n in ipairs(Npcs.LIST) do
            if state[i].shown then parts[#parts+1]=n.name..'='..tostring(state[i].shown.path) end
        end
        pcall(store.save,table.concat(parts,' '))
    end
    local function remove(i)
        local s=state[i]
        if not s.shown then return end
        local ok,why=pcall(world.body_gone,s.shown)
        if not ok then log('npcs: '..Npcs.LIST[i].name..': '..U.why(why)) end
        s.shown=nil
        save()
    end
    -- Is the room's level loaded and visible: true, or false and why.
    local function level_up(room)
        for _,l in ipairs(world.levels()) do
            if l.name==room then
                if l.loaded and l.visible then return true end
                return false,string.format('its level %s reads loaded %s visible %s',room,tostring(l.loaded),
                    tostring(l.visible))
            end
        end
        return false,'its level '..room..' is not on the streaming list'
    end
    local function show(i)
        local n,s=Npcs.LIST[i],state[i]
        s.wait=(s.wait or 0)-1
        if s.wait>0 then return end
        local up,why=level_up(n.room)
        if not up then
            s.wait=Npcs.WAIT
            if not s.shut then
                s.shut=true
                log('npcs: '..n.name..' stays away: '..why)
            end
            return
        end
        local clip=n.clips[pick[i].clip]
        local ok,d=pcall(world.body,(spot(i)),yaw_of(i),n.mesh)
        if ok then
            local played,e=pcall(world.body_clip,d,clip)
            if not played then
                pcall(world.body_gone,d)
                ok,d=false,e
            end
        end
        if not ok then
            s.failed=true
            return log('npcs: '..n.name..' has no body: '..U.why(d))
        end
        s.shown=d
        save()
        log(string.format('npcs: %s stands in %s at %s, yaw %.0f, clip %s',n.name,n.room,place((spot(i))),yaw_of(i),
            short(clip)))
    end
    -- Row i to its dry spot (dry true) or back, out of EVE's sight. A body that cannot move is removed: it is made
    -- again at its new spot when she comes near.
    local function shelter(i,dry)
        local n,s=Npcs.LIST[i],state[i]
        if not n.dry or (s.dry==true)==dry or far(n.at,last)<=Npcs.SIGHT or far(n.dry,last)<=Npcs.SIGHT then return end
        s.dry=dry or nil
        local to=spot(i)
        log(string.format('npcs: %s %s %s',n.name,dry and 'takes shelter at' or 'goes back to',place(to)))
        if not s.shown then return end
        local ok,why=pcall(world.body_turn,s.shown,to,yaw_of(i))
        if ok then return end
        log('npcs: '..n.name..' cannot move: '..U.why(why))
        remove(i)
    end
    local function tick(at)
        last=at
        local read,wx=pcall(o.weather or function() end)
        local wet=read and Npcs.wet(wx)
        for i,n in ipairs(Npcs.LIST) do
            shelter(i,wet)
            local s,d=state[i],far((spot(i)),at)
            if s.shown and not world.body_same(s.shown) then -- The engine dropped its actor.
                remove(i)
                s.drops=(s.drops or 0)+1
                if s.drops>=Npcs.DROPS then
                    s.failed=true
                    log(string.format('npcs: %s lost its body %d times: not made again in this stay',n.name,s.drops))
                end
            end
            if s.shown and d>Npcs.FAR then remove(i)
            elseif not s.shown and not s.failed and not s.absent and d<=Npcs.NEAR then show(i) end
            if s.shown and d<=Npcs.TALK and inside(n,at) then
                if not s.spoke then
                    s.spoke=true
                    if o.say then pcall(o.say,n.name) end
                    log(string.format('npcs: %s spoke, EVE %.0f cm away',n.name,d))
                end
            elseif d>Npcs.AGAIN then s.spoke=false end
        end
    end
    -- Each 250 ms pass while EVE's map is SBO Xion. at: where EVE is.
    function self.tick(at)
        if off or not at then return end
        local ok,e=pcall(tick,at)
        if ok then return end
        off=U.why(e)
        for i in ipairs(Npcs.LIST) do pcall(remove,i) end
        log('npcs: off until the next arrival: error ('..off..')')
    end
    -- Each arrival in SBO Xion: on, nothing kept of the stay before but the picks. The world of the stay before is
    -- gone with its actors. A body the store still names, left by an earlier Lua load, is removed.
    function self.arrive()
        off,last=nil,nil
        for i,n in ipairs(Npcs.LIST) do
            state[i]={}
            if o.gate then
                local asked,has=pcall(o.gate,'/Game/SBO_World/Rooms/'..n.room)
                if not (asked and has) then
                    state[i].absent=true
                    log('npcs: '..n.name..' stays away: this pak does not hold '..n.room)
                end
            end
        end
        local ok,line=pcall(store.load)
        if not ok then return end
        for name,path in (line or ''):gmatch('(%S-)=(%S+)') do
            for _,n in ipairs(Npcs.LIST) do
                if n.name==name then pcall(world.body_sweep,path,n.mesh) end
            end
        end
        save()
    end
    -- A map change or coop off: every body gone. A body of a world that is gone is not called.
    function self.stop()
        for i in ipairs(Npcs.LIST) do pcall(remove,i) end
        last=nil
    end
    -- One part of coop xion status.
    function self.status()
        if off then return 'npcs off' end
        local n=0
        for i in ipairs(Npcs.LIST) do if state[i].shown then n=n+1 end end
        return string.format('npcs %d of %d shown',n,#Npcs.LIST)
    end
    -- coop xion npc [<n> | turn <degrees>]: the clip or the turn of the NPC nearest to EVE.
    function self.command(what,value)
        local i,best=1,math.huge
        for k,n in ipairs(Npcs.LIST) do
            local d=last and far((spot(k)),last) or k
            if d<best then i,best=k,d end
        end
        local n,s,p=Npcs.LIST[i],state[i],pick[i]
        local names={}
        for k,c in ipairs(n.clips) do names[k]=k..' '..short(c) end
        local usage='Use: coop xion npc [<n> | turn <-180 to 180>]; clips of the '..n.name..': '
            ..table.concat(names,', ')
        if what=='turn' then
            local x=tonumber(value)
            if not x or x<-180 or x>180 then return false,usage end
            p.turn=x
        elseif what~=nil then
            local k=math.tointeger(tonumber(what))
            if not (k and n.clips[k]) or value~=nil then return false,usage end
            p.clip=k
        end
        local shown=s.shown and world.body_same(s.shown)
        local text=string.format('%s %s, clip %d %s, turned %.0f',n.name,
            shown and 'shown' or s.failed and 'has no body' or 'not shown',p.clip,short(n.clips[p.clip]),p.turn)
        if what==nil then return true,text..'. '..usage end
        s.failed,s.wait=false,nil
        if shown then
            local ok,why=pcall(function()
                if what=='turn' then world.body_turn(s.shown,(spot(i)),yaw_of(i))
                else world.body_clip(s.shown,n.clips[p.clip]) end
            end)
            if not ok then return false,n.name..': '..U.why(why) end
        end
        log('npcs: '..text)
        return true,text
    end
    return self
end
return Npcs
