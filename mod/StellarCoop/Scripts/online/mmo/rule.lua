-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO shared world's pure rules: the native part's realm= status line read (online/mmo/join.h's status_line plus
-- note= and until=), a map's hash (0 for the title screen and no map) and the weather region of a realm region
-- (core/regions.lua's rows, hashed once).
local Hash=require('online.mmo.hash')
local Regions=require('core.regions')
local Rule={}
Rule.TITLE='/game/lobby/lobby'
-- The realm region of a map path: its hash, 0 for none.
function Rule.map(path)
    if not path or path=='' or path==Rule.TITLE then return 0 end
    return Hash.of(path)
end
-- Map hash to weather region index, from core/regions.lua's maps.
local WX={}
for path,row in pairs(Regions.MAPS) do WX[Hash.of(path)]=row.index end
function Rule.wx(hash) return WX[hash] end
-- The realm= line of a status text: {phase=, joined=, map=, region=, channel=, roster=, rtt=, mid=, far=, err=,
-- note=, word=, ['until']=, signin=}, or nil when the text holds none. signin is false only for signin=0: a build
-- without the SBO sign-in.
function Rule.read(text)
    local line=('\n'..(text or '')):match('\n(realm=[^\r\n]*)')
    if not line then return nil end
    local f={}
    for k,v in line:gmatch('(%w+)=(%S+)') do f[k]=v end
    local note,word=(f.note or ''):match('^(%d+):(%S+)$')
    return {phase=f.realm,joined=f.joined=='1',map=tonumber(f.map or '',16) or 0,region=tonumber(f.r or '',16) or 0,
        channel=tonumber(f.ch) or 0,roster=tonumber(f.n) or 0,rtt=tonumber(f.rtt) or 0,mid=tonumber(f.mid) or 0,
        far=tonumber(f.far) or 0,err=f.err or '-',note=tonumber(note) or 0,word=word,
        ['until']=tonumber(f['until']) or 0,signin=f.signin~='0'}
end
-- Lowercase hex of a text's bytes; the text of such hex (nil for '-' or a bad digit).
function Rule.hex(text) return (text:gsub('.',function(c) return string.format('%02x',c:byte()) end)) end
function Rule.unhex(hex)
    if not hex or hex=='-' or #hex%2==1 or hex:find('[^0-9a-f]') then return nil end
    return (hex:gsub('..',function(h) return string.char(tonumber(h,16)) end))
end
-- The name= line of a status text (online/mmo/name.h's status_line): {state=, name= (nil for none), next=, note=,
-- word=, why=, ['until']=, busy=}, or nil when the text holds none.
function Rule.read_name(text)
    local line=('\n'..(text or '')):match('\n(name=[^\r\n]*)')
    if not line then return nil end
    local f={}
    for k,v in line:gmatch('(%w+)=(%S+)') do f[k]=v end
    local note,word=(f.note or ''):match('^(%d+):(%S+)$')
    return {state=f.name,name=Rule.unhex(f.shown),next=tonumber(f.next) or 0,note=tonumber(note) or 0,word=word,
        why=f.why or '-',['until']=tonumber(f['until']) or 0,busy=f.busy=='1'}
end
-- The chr= line of a status text (online/mmo/character.h's status_line): {state=, id= (nil for none), note=, word=,
-- busy=}, or nil when the text holds none.
function Rule.read_character(text)
    local line=('\n'..(text or '')):match('\n(chr=[^\r\n]*)')
    if not line then return nil end
    local f={}
    for k,v in line:gmatch('(%w+)=(%S+)') do f[k]=v end
    local note,word=(f.note or ''):match('^(%d+):(%S+)$')
    return {state=f.chr,id=f.id~='-' and f.id or nil,note=tonumber(note) or 0,word=word,busy=f.busy=='1'}
end
-- The realm_outfit line of a status text (online/mmo/acts/outfit.h's status_line): {gen=, suit=, hair=, ear=, face=
-- (row names, '-' for none), colours={4 numbers}, pony=, player=}, or nil when the text holds none.
function Rule.read_outfit(text)
    local line=('\n'..(text or '')):match('\n(realm_outfit [^\r\n]*)')
    if not line then return nil end
    local f={}
    for k,v in line:gmatch('(%w+)=(%S+)') do f[k]=v end
    local c={}
    for n in (f.colours or ''):gmatch('-?%d+') do c[#c+1]=math.tointeger(tonumber(n)) end
    local gen=math.tointeger(tonumber(f.gen or ''))
    if not gen or #c~=4 then return nil end
    return {gen=gen,suit=f.suit or '-',hair=f.hair or '-',ear=f.ear or '-',face=f.face or '-',colours=c,
        pony=math.tointeger(tonumber(f.pony or '')) or 0,player=f.player=='1'}
end
-- A UTC day of a Unix time, as the notices write it.
function Rule.day(t) return os.date('!%Y-%m-%d',t) end
-- What a name answer says in words w (ui/text's sboname table), nil for none: the note's word of info
-- (Rule.read_name's).
function Rule.name_text(w,info)
    local word=info.word
    if word=='shown' then
        if info.state=='set' and info.name then return w.shown:format(info.name) end
        return info.state=='reset' and w.reset or info.state=='sanctioned' and w.sanction or w.empty
    end
    if word=='set' then return w.set:format(info.name or '') end
    if word=='name_invalid' then return w[info.why] or w.chars end
    if word=='too_soon' then return w.too_soon:format(Rule.day(info['until'])) end
    local key=({name_reserved='reserved',name_blocked='blocked',name_sanction='sanction',name_taken='taken',
        rate_limited='rate_limited',refused='refused',unreachable='unreachable'})[word]
    return key and w[key] or nil
end
-- The yaw of a rotator in whole degrees 0 to 359.
function Rule.yaw(deg) return math.floor((deg or 0)+0.5)%360 end
return Rule
