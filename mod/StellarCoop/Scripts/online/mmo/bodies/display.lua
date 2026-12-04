-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The realm bodies' files between Lua and the native part. coop-realm-bodies.txt, the native worker's
-- (online/mmo/bodies/feed.h): "gen <n>", then "b <slot> <f|s> <who> <look> <outfit: 48 hex> <name hex or ->" a body.
-- coop-realm-display.txt, Lua's, read natively on "realm display <gen>" (online/mmo/bodies/display.h): "gen <n>",
-- "body <slot> <who> <actor> <mesh> <anim> <f|s|n>" (addresses 0x...), "clip <id> <object>" (0 the locomotion blend
-- space). The native status line realm_bodies (online/mmo/bodies/bodies_game.inc): slots= (drawn slots of the last
-- table copy) and rb_need= (clip ids to load, or -). coop-realm-actors.txt: the actor paths Lua spawned, one a line,
-- for the sweep after a Lua reload.
local Display={}
Display.BODIES,Display.FILE,Display.ACTORS='coop-realm-bodies.txt','coop-realm-display.txt','coop-realm-actors.txt'
local function unhex(h)
    if h=='-' then return '' end
    return (h:gsub('%x%x',function(x) return string.char(tonumber(x,16)) end))
end
-- coop-realm-bodies.txt: {gen=, bodies={[slot]={tier='f'|'s', who=, look=, outfit=<hex>, name=}}}, nil when malformed.
function Display.read_bodies(text)
    if type(text)~='string' then return nil end
    local gen=tonumber(text:match('^gen (%d+)\n'))
    if not gen then return nil end
    local out={gen=gen,bodies={}}
    for line in text:gmatch('[^\n]+') do
        if line:sub(1,2)=='b ' then
            local slot,tier,who,look,outfit,name=line:match('^b (%d+) ([fs]) (%d+) (%d+) (%x+) (%S+)$')
            slot=tonumber(slot)
            if not slot or slot>255 or #outfit~=48 or not (name=='-' or name:match('^%x+$') and #name%2==0) then
                return nil
            end
            out.bodies[slot]={tier=tier,who=math.tointeger(tonumber(who)),look=math.tointeger(tonumber(look)),
                outfit=outfit,name=unhex(name)}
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
-- coop-realm-display.txt's text. bodies: {{slot=, who=, actor=, mesh=, anim= (addresses as numbers), tier='f'|'s'|'n'}}
-- in slot order; clips: {[id]=address}.
function Display.text(gen,bodies,clips)
    local out={('gen %d'):format(gen)}
    for _,b in ipairs(bodies) do
        out[#out+1]=('body %d %d 0x%x 0x%x 0x%x %s'):format(b.slot,b.who,b.actor,b.mesh,b.anim,b.tier)
    end
    local ids={}
    for id in pairs(clips) do ids[#ids+1]=id end
    table.sort(ids)
    for _,id in ipairs(ids) do out[#out+1]=('clip %d 0x%x'):format(id,clips[id]) end
    return table.concat(out,'\n')..'\n'
end
return Display
