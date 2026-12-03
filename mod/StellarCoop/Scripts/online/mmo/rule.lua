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
-- The yaw of a rotator in whole degrees 0 to 359.
function Rule.yaw(deg) return math.floor((deg or 0)+0.5)%360 end
return Rule
