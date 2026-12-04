-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The realm bodies' files between Lua and the native part. coop-realm-bodies.txt, the native worker's
-- (online/mmo/bodies/feed.h): "gen <n>", then "b <slot> <f|s> <who> <look> <outfit: 48 hex> <name hex or -> <gear>" a
-- body (gear: 1 sword, 2 rifle, 4 bike).
-- coop-realm-display.txt, Lua's, read natively on "realm display <gen>" (online/mmo/bodies/display.h): "gen <n>",
-- "body <slot> <who> <actor> <mesh> <anim> <f|s|n> [a]" (addresses 0x...; a: the body runs the realm AnimBP),
-- "clip <id> <object>" (0 the locomotion blend space); while the realm AnimBP's class is loaded also "vars" (its
-- variable offsets, each bool with its byte mask), "fn play|stop <UFunction>" and "slot 0|1 <FName index> <number>". The native status line realm_bodies (online/mmo/bodies/bodies_game.inc): slots= (drawn slots of the last
-- table copy) and rb_need= (clip ids to load, or -). coop-realm-actors.txt: the actor paths Lua spawned, one a line,
-- for the sweep after a Lua reload.
local Display={}
Display.BODIES,Display.FILE,Display.ACTORS='coop-realm-bodies.txt','coop-realm-display.txt','coop-realm-actors.txt'
local function unhex(h)
    if h=='-' then return '' end
    return (h:gsub('%x%x',function(x) return string.char(tonumber(x,16)) end))
end
-- coop-realm-bodies.txt: {gen=, bodies={[slot]={tier='f'|'s', who=, look=, outfit=<hex>, name=, gear=}}}, nil when
-- malformed.
function Display.read_bodies(text)
    if type(text)~='string' then return nil end
    local gen=tonumber(text:match('^gen (%d+)\n'))
    if not gen then return nil end
    local out={gen=gen,bodies={}}
    for line in text:gmatch('[^\n]+') do
        if line:sub(1,2)=='b ' then
            local slot,tier,who,look,outfit,name,gear=line:match('^b (%d+) ([fs]) (%d+) (%d+) (%x+) (%S+) (%d+)$')
            slot=tonumber(slot)
            gear=math.tointeger(tonumber(gear))
            if not slot or slot>255 or #outfit~=48 or not (name=='-' or name:match('^%x+$') and #name%2==0) or
                gear>7 then
                return nil
            end
            out.bodies[slot]={tier=tier,who=math.tointeger(tonumber(who)),look=math.tointeger(tonumber(look)),
                outfit=outfit,name=unhex(name),gear=gear}
        elseif line:sub(1,4)~='gen ' then
            return nil
        end
    end
    return out
end
-- The realm_bodies status line: {slots=, need={ids}}, nil when absent.
function Display.status(text)
    local line=type(text)=='string' and text:match('realm_bodies ([^\n]*)')
    if not line then return nil end
    local need={}
    for id in (line:match('rb_need=([%d,]+)') or ''):gmatch('%d+') do need[#need+1]=math.tointeger(tonumber(id)) end
    return {slots=math.tointeger(tonumber(line:match('slots=(%d+)'))) or 0,need=need}
end
-- coop-realm-display.txt's text. bodies: {{slot=, who=, actor=, mesh=, anim= (addresses as numbers), tier='f'|'s'|'n',
-- abp=true on the realm AnimBP}} in slot order; clips: {[id]=address}; realm (nil while its class does not load):
-- {vars={speed=, direction=, mode=, jump_kind= (offsets), sprint=, battle=, lock_on=, rifle= ({offset, mask})},
-- play=, stop= (UFunction addresses), slots={[0]={index, number}, [1]={index, number}}}.
function Display.text(gen,bodies,clips,realm)
    local out={('gen %d'):format(gen)}
    if realm then
        local v=realm.vars
        local function bit(b) return ('0x%x:0x%x'):format(b[1],b[2]) end
        out[#out+1]=('vars 0x%x 0x%x 0x%x %s %s %s %s 0x%x'):format(v.speed,v.direction,v.mode,bit(v.sprint),
            bit(v.battle),bit(v.lock_on),bit(v.rifle),v.jump_kind)
        out[#out+1]=('fn play 0x%x'):format(realm.play)
        out[#out+1]=('fn stop 0x%x'):format(realm.stop)
        for i=0,1 do out[#out+1]=('slot %d %d %d'):format(i,realm.slots[i][1],realm.slots[i][2]) end
    end
    for _,b in ipairs(bodies) do
        out[#out+1]=('body %d %d 0x%x 0x%x 0x%x %s%s'):format(b.slot,b.who,b.actor,b.mesh,b.anim,b.tier,
            b.abp and ' a' or '')
    end
    local ids={}
    for id in pairs(clips) do ids[#ids+1]=id end
    table.sort(ids)
    for _,id in ipairs(ids) do out[#out+1]=('clip %d 0x%x'):format(id,clips[id]) end
    return table.concat(out,'\n')..'\n'
end
return Display
