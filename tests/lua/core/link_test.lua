-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The Steam link's Lua side: requests reach the native part whole, and each status line is reported once.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local files,renames,refuse={},0,nil
local fs={
    read=function(path,limit,offset)
        if refuse and refuse>0 then refuse=refuse-1; return nil,'Permission denied',13 end
        local text=files[path]
        if text==nil then return nil,path..': No such file or directory',2 end
        if text and offset then text=text:sub(offset+1) end
        if text and limit then text=text:sub(1,limit) end
        return text
    end,
    write=function(path,text) files[path]=text; return true end,
    append=function(path,text) files[path]=(files[path] or '')..text; return true end,
    remove=function(path) files[path]=nil; return true end,
    rename=function(from,to)
        if files[to] then return nil,'exists' end -- Windows' rename never replaces.
        renames=renames+1; files[to],files[from]=files[from],nil; return true
    end,
}
local link=require('core.link').new('C:\\Mod',fs)
local REQUEST,STATUS='C:\\Mod\\coop-request.txt','C:\\Mod\\coop-status.txt'

local ok,message=link.request('host')
assert(ok and files[REQUEST]=='host\n' and not files[REQUEST..'.tmp'] and renames==1,message)
ok,message=link.request('join 42') -- The native part has not taken the previous request: this one waits for it.
assert(ok and files[REQUEST]=='host\n',message)
link.changes(); assert(files[REQUEST]=='host\n','Still not taken')
files[REQUEST]=nil -- The native part took it.
link.changes(); assert(files[REQUEST]=='join 42\n','The next goes once the last was taken')
files[REQUEST]=nil
local write=fs.write
fs.write=function() return false end
ok,message=link.request('leave')
assert(not ok and message:find('cannot write'),message)
fs.write=write
-- The native part holds the last request open while it reads it: Lua cannot read or remove it, and the rename fails.
-- The new one waits in the queue, and the file being read is never removed (it could be the next one, deleted unread).
local read,remove,removed=fs.read,fs.remove,false
files[REQUEST]='saves coop\n'
fs.read=function(path) if path==REQUEST then return nil end return read(path) end
fs.remove=function(path) if path==REQUEST then removed=true; return nil,'busy' end return remove(path) end
ok,message=link.request('saves main')
assert(ok and files[REQUEST]=='saves coop\n' and not removed,message)
fs.read=read
files[REQUEST]=nil -- The native part took it.
link.changes(); assert(files[REQUEST]=='saves main\n' and not removed,'Sent once the last was taken')
fs.remove=remove
files[REQUEST]=nil

assert(#link.changes()==0,'No status yet')
assert(link.status()==nil)
files[STATUS]='steamid=1 relay=100\nrole=none lobby=0\nlast=Steam ready\n'
local lines=link.changes()
assert(#lines==3 and lines[1]=='steamid=1 relay=100' and lines[3]=='last=Steam ready')
assert(#link.changes()==0,'Unchanged lines are not reported again')
files[STATUS]='steamid=1 relay=100\r\nrole=host lobby=7\r\nlast=hosting lobby 7\r\n'
lines=link.changes()
assert(#lines==2 and lines[1]=='role=host lobby=7' and lines[2]=='last=hosting lobby 7')
files[STATUS]='steamid=1 relay=100\nrole=none lobby=0\nlast=Steam ready\n'
assert(#link.changes()==2,'A line seen before, then gone, is new again')
files[STATUS]='steamid=1 relay=100\nrole=host lobby=7\npeer=2 name=Bob rtt_ms=40\nfight=on mode=on sim_us=12/40\n'
    ..'last=#3 Bob is in the lobby\n'
lines=link.changes()
assert(#lines==2 and lines[1]=='role=host lobby=7' and lines[2]=='last=#3 Bob is in the lobby',
    'Peer and fight lines stay out of the log')
assert(link.status():find('peer=2 name=Bob',1,true) and link.status():find('\nfight=on ',1,true),
    'coop status still shows them')

assert(link.session('42-7') and files['C:\\Mod\\coop-session.txt']=='42-7\n')
assert(link.components('generation 1\n') and files['C:\\Mod\\coop-components.txt']=='generation 1\n')
assert(link.components('generation 2\n') and files['C:\\Mod\\coop-components.txt']=='generation 2\n','Replaced, not refused')
assert(link.components(nil) and files['C:\\Mod\\coop-components.txt']==nil,'Withdrawn with the ghost')
-- The display file goes the same way; the remote table is the native part's, only read.
local DISPLAY,REMOTE='C:\\Mod\\coop-display.txt','C:\\Mod\\coop-remote.txt'
assert(link.display('display 7\n') and files[DISPLAY]=='display 7\n' and not files[DISPLAY..'.tmp'])
assert(link.display('display 8\n') and files[DISPLAY]=='display 8\n')
assert(link.display(nil) and files[DISPLAY]==nil)
assert(link.remote_table()==nil)
files[REMOTE]='SBT 9\ngeneration 7\n'
assert(link.remote_table()=='SBT 9\ngeneration 7\n' and files[REMOTE],'Read, never removed')
-- Her drone as the native part found it: the actor's address text, or nil.
local DRONE='C:\\Mod\\coop-drone.txt'
assert(link.drone()==nil,'No file yet')
files[DRONE]='drone 0x1f2e3d4c5b60\n'; assert(link.drone()=='0x1f2e3d4c5b60')
files[DRONE]='drone none\n'; assert(link.drone()==nil)
files[DRONE]='drone 12\n'; assert(link.drone()==nil,'only 0x and hex digits')
files[DRONE]='drone 0x\n'; assert(link.drone()==nil,'no digit')
files[DRONE]='drone 0x1f2e3d4c5b60 extra\n'; assert(link.drone()==nil,'one word')
files[DRONE]=nil

-- The remote table the native part holds, from the status as of the last changes().
files[STATUS]='mod=v\nengine=on loopback=on 120 30 1 remote=1797 3 loopback\nlast=#5 remote table\n'
link.changes()
local g,n,source=link.remote()
assert(g==1797 and n==3 and source=='loopback',tostring(g))
files[STATUS]='mod=v\nengine=on replay=on remote=1798 4 replay\nlast=#6 replay on\n'
link.changes()
g,n,source=link.remote()
assert(g==1798 and n==4 and source=='replay')
files[STATUS]='mod=v\nengine=on remote=5 2 peer\nlast=#7 peer linked: poses and tables go over Steam\n'
link.changes()
g,n,source=link.remote()
assert(g==5 and n==2 and source=='peer','A linked friend\'s table')
-- The co-op saves' state (online/saves/saves.lua), each from the start of its own line as of the last changes(): the
-- slot line's verdict and saves=, the convert= line and our Steam ID; nothing from a peer's line, all nil once the
-- status is gone.
assert(next(link.saves())==nil,'None in these statuses')
files[STATUS]='mod=v proto=8 steam=ready steamid=76561198000000001 appid=3489700 build=24463856\nengine=on\n'
    ..'slot=coop index=2 marker=none saves=coop\nconvert=busy 2/6\nlast=#9 co-op saves: slot 1 copied\n'
link.changes()
local sv=link.saves()
assert(sv.slot=='coop' and sv.saves=='coop' and sv.convert=='busy 2/6' and sv.steamid=='76561198000000001')
assert(sv.marker==nil,'marker=none: no manual co-op slot')
files[STATUS]='mod=v proto=8 steam=waiting\nfriend=1 0 x\nslot=main index=0 marker=4 saves=main\n'
    ..'convert=error:the manifest could not be written\n'
link.changes()
sv=link.saves()
assert(sv.slot=='main' and sv.saves=='main' and sv.convert=='error:the manifest could not be written'
    and sv.steamid==nil,'No Steam ID before Steam')
assert(sv.marker=='4','The manual co-op slot StellarCoopSlot.txt names')
files[STATUS]='mod=v proto=8 steam=ready steamid=7 appid=1\nfriend=1 0 x slot=coop index=1 marker=1 saves=coop\n'
    ..'peer=2 name=y convert=done\n'
link.changes()
sv=link.saves()
assert(sv.slot==nil and sv.saves==nil and sv.convert==nil and sv.steamid=='7','Never from a Steam name')
-- A read refused for a moment (under Proton, the native part's rename of the next status) is tried again at once, then
-- keeps the last state: no ghost removed, no session forgotten. Said once. Past 8 refusals in a row, or with the file
-- gone, nothing is known.
refuse=1
assert(#link.changes()==0 and refuse==0 and link.saves().steamid=='7','Tried again at once')
refuse=2
local said=link.changes()
assert(link.saves().steamid=='7','Refused twice: the last state stays')
assert(said[1]:find('^coop%-status%.txt read refused for a moment %(Permission denied, code 13%)'),tostring(said[1]))
refuse=14
for _=1,7 do assert(#link.changes()==0) end
assert(link.saves().steamid=='7' and refuse==0,'8 refused passes in a row still keep it')
refuse=2
link.changes()
assert(next(link.saves())==nil,'A 9th: nothing known')
refuse=nil
files[STATUS]='mod=v proto=8 steam=ready steamid=7 appid=1\n'
link.changes()
assert(link.saves().steamid=='7')
files[STATUS]=nil
link.changes()
assert(next(link.saves())==nil,'Nothing read: nothing known')
-- A friend's invite held until a save loads (the link line's held=): the question at the title says so.
files[STATUS]='mod=v proto=8 steam=ready\nlink=none lobby=0 held=7000\nslot=none index=? marker=none saves=main\n'
link.changes()
assert(link.saves().held==true and link.saves().saves=='main')
files[STATUS]='mod=v proto=8 steam=ready\nlink=none lobby=0\nfriend=1 0 x held=7\nlast=held=7\n'
link.changes()
assert(link.saves().held==nil,'Only the link line says so')
-- Another game build (a game update): the pose path's line says why the engine is off, so the title can say why the
-- co-op saves are off. coop off and a fault are not another build; a peer's line never counts.
for status,build in pairs({['engine=off reason=build stamp 6512abcd size 0a1b2c3d\nslot=none index=? marker=none saves=off\n']=true,
        ['engine=off reason=code bytes differ\nslot=none index=? marker=none saves=off\n']=true,
        ['engine=off reason=coop_off\nslot=none index=? marker=none saves=off\n']=false,
        ['engine=off reason=engine off: fault 0x1 at StellarCoop.dll+0x2 reading 0x3\n']=false,
        ['peer=2 name=x engine=off reason=build stamp 1 size 2\nengine=on\n']=false}) do
    files[STATUS]='mod=v proto=8 steam=ready\n'..status
    link.changes()
    assert(link.saves().build==(build or nil),status)
end
-- A peer's Steam name is hers to choose: only the pose path's line is read.
files[STATUS]='mod=v\npeer=2 name=x remote=1 1 replay hello=1\nengine=on loopback=on 0 0 0 remote=1799 5 loopback\n'
link.changes()
g,n,source=link.remote()
assert(g==1799 and n==5 and source=='loopback',tostring(g))
files[STATUS]='mod=v\npeer=2 name=x remote=1 1 replay hello=1\nengine=on loopback=waiting\nlast=remote=2 2 replay\n'
link.changes()
assert(link.remote()==nil,'Nor from the last line')
files[STATUS]='mod=v\nengine=on loopback=waiting\nlast=#7 loopback on\n'
link.changes()
g,n,source=link.remote()
assert(g==nil and n==nil and source==nil,'No remote table: all nil')
files[STATUS]=nil
link.changes()
assert(link.remote()==nil,'No status: none either')

-- The shared fight's line (Phase 11), as of the last changes(): from the start of its own line only, as a peer's Steam
-- name is hers to choose; nil without one.
files[STATUS]='mod=v\npeer=2 name=x fight=on mode=on hello=1\nengine=on fight=on 3\n'
    ..'fight=on mode=on role=host enemies=3 claims=0\nlast=#8 x\n'
link.changes()
assert(link.fight()=='fight=on mode=on role=host enemies=3 claims=0',tostring(link.fight()))
files[STATUS]='mod=v\r\nfight=off why=not on the co-op save (slot=main index=0 marker=4)\r\nlast=#9 x\r\n'
link.changes()
assert(link.fight()=='fight=off why=not on the co-op save (slot=main index=0 marker=4)','CRLF')
files[STATUS]='mod=v\npeer=2 name=x fight=off\nlast=fight=on mode=on\n'
link.changes()
assert(link.fight()==nil,'Not from a peer line nor from the last line')
files[STATUS]='mod=v\nfight=on mode=probe actors=1\n'
link.changes()
files[STATUS]=nil
link.changes()
assert(link.fight()==nil,'No status: none either')
-- Same-place enemies' line (stage 3a), likewise from the start of its own line only; nil without one.
files[STATUS]='mod=v\npeer=2 name=x pilot=on piloted=9\nfight=off\npilot=on piloted=3 probe=on\nlast=#10 x\n'
link.changes()
assert(link.pilot()=='pilot=on piloted=3 probe=on',tostring(link.pilot()))
files[STATUS]='mod=v\r\npilot=refused why=build stamp 0 (not the pinned game)\r\nlast=#11 x\r\n'
link.changes()
assert(link.pilot()=='pilot=refused why=build stamp 0 (not the pinned game)','CRLF')
files[STATUS]='mod=v\npeer=2 name=x pilot=on piloted=1\nlast=pilot=on piloted=1\n'
link.changes()
assert(link.pilot()==nil,'Not from a peer line nor from the last line')
files[STATUS]=nil
link.changes()
assert(link.pilot()==nil,'No status: none either')
-- The SBO lobby's line (L1's status_line), from the start of its own line only: '-' reads nil; nil without one.
files[STATUS]='mod=v\nsbo=armed join=2 record=arrived slot=1 arrivals=3 zone=91234:0 loader=3 '
    ..'copy=20261111T201502Z-session.sav last=5 warp done\nlast=#12 x\n'
link.changes()
local sbo=link.sbo()
assert(sbo.state=='armed' and sbo.join==2 and sbo.record=='arrived' and sbo.slot==1 and sbo.arrivals==3
    and sbo.zone=='91234:0' and sbo.loader==3 and sbo.copy=='20261111T201502Z-session.sav' and sbo.last.n==5
    and sbo.last.verb=='warp' and sbo.last.result=='done')
for _,v in ipairs({sbo.join,sbo.slot,sbo.arrivals,sbo.loader,sbo.last.n}) do assert(math.type(v)=='integer') end
files[STATUS]='mod=v\r\nsbo=off join=0 record=closed slot=- arrivals=0 zone=0:0 loader=0 copy=- last=0 - -\r\n'
link.changes()
sbo=link.sbo()
assert(sbo.state=='off' and sbo.join==0 and sbo.record=='closed' and sbo.slot==nil and sbo.zone=='0:0'
    and sbo.copy==nil and sbo.last.n==0 and sbo.last.verb==nil and sbo.last.result==nil)
files[STATUS]='mod=v\npeer=2 name=x sbo=on join=0\nlast=#13 x\n'
link.changes()
assert(link.sbo()==nil,'Not from a peer line')
files[STATUS]=nil
link.changes()
assert(link.sbo()==nil,'No status: none either')
-- Her .pak mods against ours (paks=same|differ <ours> <hers>), from the start of its own line only; nil without one.
files[STATUS]='mod=v\npeer=2 name=x paks=same 1 1\npaks=differ 2 0\nlast=#9 x\n'
link.changes()
local paks=link.paks()
assert(paks and paks.same==false and paks.ours==2 and paks.hers==0)
files[STATUS]='mod=v\npaks=same 3 3\n'
link.changes()
assert(link.paks().same and link.paks().ours==3)
files[STATUS]='mod=v\npeer=2 name=x paks=differ 1 2\npaks=odd\n'
link.changes()
assert(link.paks()==nil,'Not from a peer line, nor a line of another shape')
-- Her mod containers against ours by name (protocol 13: mods_missing=, mods_other=, mods_extra=, each a count then
-- the first names separated by commas), from the start of their own lines; a line not sent reads as none; nil without
-- any (her mod_names=off), nil again once they go.
assert(link.mods()==nil)
files[STATUS]='mod=v\npaks=differ 2 3\nmods_missing=3 ~mods/a_p,logicmods/b/b_p\nmods_other=1 ~mods/c_p\n'
    ..'mods_extra=0\nlast=#9 x\n'
link.changes()
local mods=link.mods()
assert(mods.missing.n==3 and #mods.missing.names==2 and mods.missing.names[1]=='~mods/a_p'
    and mods.missing.names[2]=='logicmods/b/b_p')
assert(mods.other.n==1 and mods.other.names[1]=='~mods/c_p' and mods.extra.n==0 and #mods.extra.names==0)
files[STATUS]='mod=v\nmods_extra=2 a,b\n'
link.changes()
mods=link.mods()
assert(mods.extra.n==2 and mods.extra.names[2]=='b' and mods.missing.n==0 and #mods.other.names==0)
files[STATUS]='mod=v\npeer=2 name=x mods_missing=1 a\nmods_odd=1 a\nmods_missing=x a\nmods_other=1 a b\n'
link.changes()
assert(link.mods()==nil,'Not from a peer line, nor a line of another shape')
files[STATUS]='mod=v\npaks=same 1 1\n'
link.changes()
assert(link.mods()==nil)
-- Her installed DLCs against ours (protocol 21: dlcs=same|differ <ours> <hers>, then a dlc_missing= or dlc_extra= line
-- for each, its app id then its name, which may hold spaces and commas), from the start of their own lines and only
-- after the dlcs= line; nil without one.
assert(link.dlcs()==nil)
files[STATUS]='mod=v\ndlcs=differ 2 3\ndlc_missing=400 Delta, the second\ndlc_missing=500 E\ndlc_extra=100 Alpha\n'
    ..'last=#9 x\n'
link.changes()
local dlcs=link.dlcs()
assert(dlcs.same==false and dlcs.ours==2 and dlcs.hers==3 and #dlcs.missing==2 and dlcs.missing[1]=='Delta, the second'
    and dlcs.missing[2]=='E' and #dlcs.extra==1 and dlcs.extra[1]=='Alpha')
files[STATUS]='mod=v\ndlcs=same 1 1\n'
link.changes()
dlcs=link.dlcs()
assert(dlcs.same and dlcs.ours==1 and #dlcs.missing==0 and #dlcs.extra==0)
files[STATUS]='mod=v\ndlc_missing=400 Delta\npeer=2 name=x dlcs=differ 1 2\ndlcs=odd 1 2\ndlcs=differ x 2\n'
link.changes()
assert(link.dlcs()==nil,'Not from a peer line, nor a line of another shape, nor a dlc_ line alone')
files[STATUS]='mod=v\ndlcs=differ 0 1\ndlc_missing=x Delta\ndlc_odd=4 Delta\ndlc_missing=4 \n'
link.changes()
assert(#link.dlcs().missing==0 and #link.dlcs().extra==0,'No app id, another side, or no name: no DLC')
files[STATUS]='mod=v\n'
link.changes()
assert(link.dlcs()==nil)
-- The cycle lines (protocol 23): mycycle=<count> <difficulty>, then cycle=<SteamID> <count> <difficulty> <name>.
local mine,list=link.cycles()
assert(mine==nil and #list==0)
files[STATUS]='mod=v\nmycycle=1 2\ncycle=1001 0 0 Kaanta the Second\ncycle=2002 3 1 Lily\n'
link.changes()
mine,list=link.cycles()
assert(mine.count==1 and mine.difficulty==2 and #list==2 and list[1].id=='1001' and list[1].count==0
    and list[1].name=='Kaanta the Second' and list[2].id=='2002' and list[2].count==3 and list[2].difficulty==1)
files[STATUS]='mod=v\nmycycle=1 7\ncycle=1001 100 0 X\npeer=2 name=x cycle=1001 1 1 Y\ncycle=x 1 1 Z\n'
link.changes()
mine,list=link.cycles()
assert(mine==nil and #list==0,'Out of range, not from a peer line, nor a line of another shape: dropped')
files[STATUS]='mod=v\n'
link.changes()
-- Our CNS packs (cns=<packs> <outfits>), in words, from the start of their own line; nil without one.
assert(link.cns()==nil)
files[STATUS]='mod=v\ncns=9 242\nlast=#9 x\n'
link.changes()
assert(link.cns()=='CNS detected (9 packs, 242 outfits)')
files[STATUS]='mod=v\npeer=2 name=x cns=1 1\ncns=1\ncns=x 2\n'
link.changes()
assert(link.cns()==nil,'Not from a peer line, nor a line of another shape')
-- The assets they declare (coop-cns.txt): none until the native part wrote the file, then read once, path to outfit.
local CNS='C:\\Mod\\coop-cns.txt'
assert(next(link.cns_assets())==nil,'No file yet: none, and read again next time')
files[CNS]='/Game/OutfitMods/Foo/SK_Foo.SK_Foo Foo_Suit\n/Game/Mods/DekCNS_P/T/T_A.T_A -\nbad line here\n'
local declared=link.cns_assets()
assert(declared['/Game/OutfitMods/Foo/SK_Foo.SK_Foo']=='Foo_Suit' and declared['/Game/Mods/DekCNS_P/T/T_A.T_A']=='-')
assert(declared.bad==nil and declared['line']==nil,'A line of three words is none')
files[CNS]='/Game/X/X.X X\n'
assert(link.cns_assets()==declared and link.cns_assets()['/Game/X/X.X']==nil,'Read once a Lua load')
files[CNS]=nil
-- The assets of mods both players have (coop-shared-assets.txt): {} at version 0, read again at each new shared=
-- version, a line of another shape none; mod_assets() merges them under the CNS ones.
local SHARED='C:\\Mod\\coop-shared-assets.txt'
files[SHARED]='/Game/Mods/Queen/NS_Q.NS_Q ~mods/queen_p\n'
assert(next(link.shared_assets())==nil and link.shared_version()==0,'Version 0: none, the file not read')
files[STATUS]='mod=v\nshared=1 2\n'
link.changes()
files[SHARED]='/Game/Mods/Queen/NS_Q.NS_Q ~mods/queen_p\n/Game/OutfitMods/Foo/SK_Foo.SK_Foo ~mods/foo_p\nbad line here\n'
local got=link.shared_assets()
assert(link.shared_version()==1 and got['/Game/Mods/Queen/NS_Q.NS_Q']=='~mods/queen_p' and got.bad==nil)
files[SHARED]=''
assert(link.shared_assets()==got,'Read once a version')
local all=link.mod_assets()
assert(all['/Game/OutfitMods/Foo/SK_Foo.SK_Foo']=='Foo_Suit' and all['/Game/Mods/Queen/NS_Q.NS_Q']=='~mods/queen_p' and
    all['/Game/Mods/DekCNS_P/T/T_A.T_A']=='-' and link.mod_assets()==all,'CNS first, kept while neither changes')
files[STATUS]='mod=v\npeer=1 shared=9 9\nshared=2 0\n'
link.changes()
assert(link.shared_version()==2 and next(link.shared_assets())==nil and link.mod_assets()['/Game/Mods/Queen/NS_Q.NS_Q']
    ==nil,'A new version: read again')
files[SHARED]=nil
-- The shared quests' line (Phase 12) and their notes, from the start of their own lines only. The first notes call
-- only primes the count (a reload never shows old ones); then each new note once, in order, its zone for kind zone
-- only, the guest's SteamID after a host's ahead note. A note of another shape, or in a peer's name, is none.
files[STATUS]='mod=v\npeer=2 name=x quests=on mode=on role=host partner=on\nquests=waiting mode=on why=save\n'
    ..'quest_note=1 kill 54 Quest_Sub_017 -\nlast=#3 x\n'
link.changes()
assert(link.quests()=='quests=waiting mode=on why=save',tostring(link.quests()))
assert(#link.quest_notes()==0,'The first call primes')
files[STATUS]='mod=v\r\nquests=on mode=on role=guest partner=on\r\nquest_note=1 kill 54 Quest_Sub_017 -\r\n'
    ..'quest_note=2 zone 41 Quest_Sub_001 Zone_WLA_30\r\nquest_note=3 forced_warp 30 Quest_Epic_Hidden -\r\n'
    ..'peer=2 name=x quest_note=9 kill 54 Quest_Sub_017 -\r\nquest_note=10 kill 54 Quest Sub -\r\n'
    ..'quest_note=11 kill 54 Quest_Sub_017\r\nquest_note=12 Kill! 54 Quest_Sub_017 -\r\n'
    ..'quest_note=13 ahead 54 Quest_Sub_017 - 76561198000000003\r\nquest_note=14 ahead 54 Quest_Sub_017 - x\r\n'
link.changes()
assert(link.quests()=='quests=on mode=on role=guest partner=on','CRLF')
local qn=link.quest_notes()
assert(#qn==3 and qn[1].kind=='zone' and qn[1].id=='41' and qn[1].alias=='Quest_Sub_001' and qn[1].zone=='Zone_WLA_30'
    and qn[2].kind=='forced_warp' and qn[2].id=='30' and qn[2].alias=='Quest_Epic_Hidden' and qn[2].zone==nil
    and qn[1].from==nil and qn[3].kind=='ahead' and qn[3].zone==nil and qn[3].from=='76561198000000003',#qn)
assert(#link.quest_notes()==0,'Each once')
files[STATUS]=nil
link.changes()
assert(link.quests()==nil and #link.quest_notes()==0,'No status: none')
-- The shared world's line, from the start of its own line only: a peer's name that holds world= is none.
files[STATUS]='mod=v\npeer=2 name=world=on x\nworld=waiting why=save sent=0 skipped=0\n'
link.changes()
assert(link.world()=='world=waiting why=save sent=0 skipped=0',tostring(link.world()))
files[STATUS]='mod=v\npeer=2 name=world=on x\n'
link.changes()
assert(link.world()==nil,'Only from the start of its own line')
files[STATUS]=nil
link.changes()
assert(link.world()==nil,'No status: none')
-- Story together's line, the same way.
files[STATUS]='mod=v\npeer=2 name=story=on x\nstory=waiting why=partner scene=none sent=0\n'
link.changes()
assert(link.story()=='story=waiting why=partner scene=none sent=0',tostring(link.story()))
files[STATUS]='mod=v\npeer=2 name=story=on x\n'
link.changes()
assert(link.story()==nil,'Only from the start of its own line')
files[STATUS]=nil
link.changes()
assert(link.story()==nil,'No status: none')

assert(link.valid_lobby('109775241234567890') and not link.valid_lobby('12x') and not link.valid_lobby('0'))
-- A join code as typed (the code box, coop join <code>): either case, the dash after the third character, a space there
-- or none, spaces around; given back as the native part takes it, 'XXX-XXXX' in capitals. Its letters and its check
-- are the native part's (it answers a wrong one). Nothing else passes, so no typed text reaches coop-request.txt.
for _,typed in ipairs({'0CS-CBMH','0cs-cbmh','0csCBMH','0CS CBMH','  0cs-cbmh\t'}) do
    assert(link.join_code(typed)=='0CS-CBMH',typed)
end
for _,bad in ipairs({'','0CS-CBM','0CS-CBMHX','0CS--CBMH','0CSC-BMH','0CS-CBM!','0CS-CBMH\nleave','0CS-CBMH\r',
        'é0CS-CBMH','0CS-CBM\0',('0'):rep(1000000),'-0CSCBMH'}) do
    assert(link.join_code(bad)==nil,bad)
end
assert(link.join_code(nil)==nil and link.join_code(7)==nil and require('core.link').join_code('abc1234')=='ABC-1234')
-- I and L read as 1, O as 0, as the native part reads them: the request line UE4SS.log keeps is then masked.
assert(link.join_code('o3n-qk8v')=='03N-QK8V' and link.join_code('lio-0IL1')=='110-0111')
assert(require('core.mask')('OK: asked the native part: join '..link.join_code('o3n-qk8v'))
    =='OK: asked the native part: join 03N-****')

-- coop-settings.txt (N5): free keys, never F10 or ~ (the console on AZERTY); a bad value keeps its default, with a line.
local Link=require('core.link')
local s,notes=Link.parse_settings('')
assert(s.menu_key.key=='F5' and s.menu_key.mod==nil and s.status_key.key=='F6' and s.leave_key.key=='F8' and #notes==0)
assert(s.host_key.key==nil and s.host_key.name=='none','Host is in the menu: no host key unless set')
assert(s.race_key.key=='F9' and s.race_key.mod==nil and s.race_key.name=='F9','A race checkpoint on F9')
s,notes=Link.parse_settings('race_key=Shift+F11\n')
assert(#notes==0 and s.race_key.key=='F11' and s.race_key.mod=='SHIFT' and s.race_key.name=='Shift+F11')
s,notes=Link.parse_settings('race_key=none\n')
assert(#notes==0 and s.race_key.key==nil and s.race_key.name=='none','none: coop race cp only')
s,notes=Link.parse_settings('race_key=F10\n')
assert(#notes==1 and s.race_key.name=='F9' and notes[1]:find("'F10' is not allowed for race_key (F10 opens the "
    ..'console); race_key stays F9',1,true),notes[1])
-- A file from before race_key whose own keys hold F9: race_key has none, and the player's keys stay. A file that names
-- race_key on a taken key: two actions on one key, all five go back.
s,notes=Link.parse_settings('menu_key=F7\nleave_key=F9\n')
assert(#notes==1 and notes[1]=='settings: F9 is leave_key: race_key has no key' and s.race_key.name=='none'
    and s.menu_key.name=='F7' and s.leave_key.name=='F9',notes[1])
s,notes=Link.parse_settings('menu_key=F7\nleave_key=F9\nrace_key=F9\n')
assert(#notes==1 and notes[1]=='settings: F9 is set for two actions: default keys used' and s.menu_key.name=='F5'
    and s.leave_key.name=='F8' and s.race_key.name=='F9',notes[1])
s,notes=Link.parse_settings('race_key=F6\n')
assert(#notes==1 and s.status_key.name=='F6' and s.race_key.name=='F9',notes[1])
-- The bike (vehicles/bike/ride.lua): bike on unless off, bike_key F3 unless set, or none; a file from before bike_key
-- whose own keys hold F3: bike_key has none, the player's keys stay; one that names it on a taken key: all the keys go
-- back. bike_pose rig unless hold, in any case; another word refused with its note, rig kept.
s,notes=Link.parse_settings('')
assert(s.bike==true and s.bike_key.key=='F3' and s.bike_key.mod==nil and s.bike_key.name=='F3' and s.bike_pose=='rig')
s,notes=Link.parse_settings('bike_pose=HOLD\n')
assert(#notes==0 and s.bike_pose=='hold')
s,notes=Link.parse_settings('bike_pose=puppet\n')
assert(#notes==1 and s.bike_pose=='rig'
    and notes[1]:find("'puppet' is not allowed for bike_pose (use rig or hold); bike_pose stays rig",1,true),notes[1])
s,notes=Link.parse_settings('bike=OFF\nbike_key=Alt+F2\n')
assert(#notes==0 and s.bike==false and s.bike_key.key=='F2' and s.bike_key.mod=='ALT' and s.bike_key.name=='Alt+F2')
s,notes=Link.parse_settings('bike=yes\nbike_key=none\n')
assert(#notes==1 and s.bike==true and notes[1]:find("'yes' is not allowed for bike (use on or off); bike stays on",1,true)
    and s.bike_key.key==nil and s.bike_key.name=='none',notes[1])
s,notes=Link.parse_settings('status_key=F3\n')
assert(#notes==1 and notes[1]=='settings: F3 is status_key: bike_key has no key' and s.bike_key.name=='none'
    and s.status_key.name=='F3',notes[1])
s,notes=Link.parse_settings('status_key=F3\nbike_key=F3\n')
assert(#notes==1 and notes[1]=='settings: F3 is set for two actions: default keys used' and s.status_key.name=='F6'
    and s.bike_key.name=='F3',notes[1])
-- Gun mode (fight/gunmode/): gun_mode on unless off; gun_key F4 unless set, or none, an F-key as every key setting (G
-- refused: Stellar Blade binds it), in the two-actions rule both ways; a file from before gun_key whose own keys hold
-- F4: gun_key has none. Its test lines, kept as written for gun mode to check, with no note.
s,notes=Link.parse_settings('')
assert(s.gun_mode==true and s.gun_key.key=='F4' and s.gun_key.mod==nil and s.gun_key.name=='F4')
s,notes=Link.parse_settings('gun_mode=OFF\ngun_key=Shift+F11\n')
assert(#notes==0 and s.gun_mode==false and s.gun_key.key=='F11' and s.gun_key.mod=='SHIFT',notes[1])
s,notes=Link.parse_settings('gun_key=G\n')
assert(#notes==1 and notes[1]=="settings: line 1: 'G' is not allowed for gun_key (use F1 to F12, with at most one of "
    .."Shift+, Ctrl+, Alt+); gun_key stays F4" and s.gun_key.name=='F4',notes[1])
s,notes=Link.parse_settings('gun_key=none\n')
assert(#notes==0 and s.gun_key.key==nil and s.gun_key.name=='none',notes[1])
s,notes=Link.parse_settings('leave_key=F4\n')
assert(#notes==1 and notes[1]=='settings: F4 is leave_key: gun_key has no key' and s.gun_key.name=='none'
    and s.leave_key.name=='F4',notes[1])
s,notes=Link.parse_settings('leave_key=F4\ngun_key=F4\n')
assert(#notes==1 and notes[1]=='settings: F4 is set for two actions: default keys used' and s.leave_key.name=='F8'
    and s.gun_key.name=='F4',notes[1])
s,notes=Link.parse_settings('bike_key=F3\ngun_key=F3\n')
assert(#notes==1 and notes[1]=='settings: F3 is set for two actions: default keys used' and s.gun_key.name=='F4',
    notes[1])
-- The emote wheel (eve/ui/wheel.lua): emote_key F2 unless set, or none, in the two-actions rule; a file from before
-- emote_key whose own keys hold F2: emote_key has none. emote_pad dpad_left unless off.
s,notes=Link.parse_settings('')
assert(#notes==0 and s.emote_key.key=='F2' and s.emote_key.mod==nil and s.emote_key.name=='F2'
    and s.emote_pad=='dpad_left')
s,notes=Link.parse_settings('emote_key=none\nemote_pad=OFF\n')
assert(#notes==0 and s.emote_key.key==nil and s.emote_key.name=='none' and s.emote_pad=='off',notes[1])
s,notes=Link.parse_settings('emote_pad=dpad_right\n')
assert(#notes==1 and notes[1]=="settings: line 1: 'dpad_right' is not allowed for emote_pad (use dpad_left or off); "
    .."emote_pad stays dpad_left" and s.emote_pad=='dpad_left',notes[1])
s,notes=Link.parse_settings('leave_key=F2\n')
assert(#notes==1 and notes[1]=='settings: F2 is leave_key: emote_key has no key' and s.emote_key.name=='none'
    and s.leave_key.name=='F2',notes[1])
s,notes=Link.parse_settings('leave_key=F2\nemote_key=F2\n')
assert(#notes==1 and notes[1]=='settings: F2 is set for two actions: default keys used' and s.leave_key.name=='F8'
    and s.emote_key.name=='F2',notes[1])
s,notes=Link.parse_settings('emote_key=Shift+F2\n')
assert(#notes==0 and s.emote_key.key=='F2' and s.emote_key.mod=='SHIFT',notes[1])
-- The function wheel's key (main/keys.lua): closet_key F1 unless set, or none, in the two-actions rule. A file from
-- before closet_key whose own keys hold F1: closet_key has none.
s,notes=Link.parse_settings('')
assert(#notes==0 and s.closet_key.key=='F1' and s.closet_key.mod==nil and s.closet_key.name=='F1')
s,notes=Link.parse_settings('closet_key=none\n')
assert(#notes==0 and s.closet_key.key==nil and s.closet_key.name=='none',notes[1])
s,notes=Link.parse_settings('leave_key=F1\n')
assert(#notes==1 and notes[1]=='settings: F1 is leave_key: closet_key has no key' and s.closet_key.name=='none'
    and s.leave_key.name=='F1',notes[1])
s,notes=Link.parse_settings('leave_key=F1\ncloset_key=F1\n')
assert(#notes==1 and notes[1]=='settings: F1 is set for two actions: default keys used' and s.leave_key.name=='F8'
    and s.closet_key.name=='F1',notes[1])
s,notes=Link.parse_settings('closet_key=Ctrl+F1\n')
assert(#notes==0 and s.closet_key.key=='F1' and s.closet_key.mod=='CONTROL',notes[1])
local GUN_TESTS={gun_aim_key='LeftMouseButton',gun_zoom='toggle',gun_upper='nikke',gun_fire='own',gun_probe='on',
    gun_trace='on',gun_facts='on',gun_g0='on',gun_bs='X_BS',gun_carry_ovr='off',gun_carry_spare='2',gun_carry_idle='1',
    gun_fire_key='F',gun_airtrace='on',gun_g1='on',gun_g1_tag='v3a',gun_spread='0.5'}
local gun_lines={}
for k,v in pairs(GUN_TESTS) do gun_lines[#gun_lines+1]=k..'='..v end
s,notes=Link.parse_settings(table.concat(gun_lines,'\n')..'\n')
assert(#notes==0,notes[1])
for k,v in pairs(GUN_TESTS) do
    assert(s[k]==v and Link.parse_settings('')[k]=='',k)
    assert(not Link.DEFAULT:find('\n'..k..'=',1,true),k..': a test line, not in a new file')
end
-- drift_keys: the Unreal key names held for a drift in a Doro race, at most 4, or none; R2 and B unless set.
s,notes=Link.parse_settings('')
assert(#s.drift_keys==2 and s.drift_keys[1]=='Gamepad_RightTrigger' and s.drift_keys[2]=='B')
s,notes=Link.parse_settings('drift_keys=RightShift  Gamepad_LeftShoulder\n')
assert(#notes==0 and #s.drift_keys==2 and s.drift_keys[1]=='RightShift' and s.drift_keys[2]=='Gamepad_LeftShoulder')
s,notes=Link.parse_settings('drift_keys=None\n')
assert(#notes==0 and #s.drift_keys==0,'none: steering alone')
for _,bad in ipairs({'B;','1B','A B C D E','',('K'):rep(41)}) do
    s,notes=Link.parse_settings('drift_keys='..bad..'\n')
    assert(#s.drift_keys==2 and #notes==1
        and notes[1]:find("is not allowed for drift_keys (use none, or at most 4 Unreal",1,true),bad..': '..tostring(notes[1]))
end
assert(s.name_tag==true and s.send_rate==60,'Empty text: the defaults')
s,notes=Link.parse_settings('status_key=Shift+F7\n menu_key = f6 \n')
assert(s.status_key.key=='F7' and s.status_key.mod=='SHIFT' and s.status_key.name=='Shift+F7' and #notes==0)
assert(s.menu_key.key=='F6' and s.menu_key.mod==nil and s.leave_key.key=='F8','Spaces and case do not matter')
-- The menu (D-UI2): a file with no menu_key line (every file before it) gives the menu host_key's key, and host_key goes
-- off: Host is the menu's first row. The user's Shift+F5 file opens the menu on Shift+F5; a menu_key line keeps both.
s,notes=Link.parse_settings('host_key=F5\nstatus_key=F6\nleave_key=F8\n')
assert(#notes==0 and s.menu_key.name=='F5' and s.host_key.name=='none' and s.host_key.key==nil)
s,notes=Link.parse_settings('host_key=Shift+F5\nstatus_key=Shift+F6\nleave_key=Shift+F8\n')
assert(#notes==0 and s.menu_key.key=='F5' and s.menu_key.mod=='SHIFT' and s.host_key.name=='none'
    and s.status_key.name=='Shift+F6' and s.leave_key.name=='Shift+F8')
s,notes=Link.parse_settings('menu_key=F7\nhost_key=F5\n')
assert(#notes==0 and s.menu_key.name=='F7' and s.host_key.key=='F5','Both set: both kept, host_key hosts at once')
s,notes=Link.parse_settings('host_key=none\n')
assert(#notes==0 and s.menu_key.name=='F5' and s.host_key.name=='none')
s,notes=Link.parse_settings('menu_key=none\n')
assert(#notes==1 and s.menu_key.name=='F5' and notes[1]:find("'none' is not allowed for menu_key",1,true),notes[1])
s,notes=Link.parse_settings('menu_key=F5\nhost_key=F5\n')
assert(#notes==1 and notes[1]=='settings: F5 is set for two actions: default keys used' and s.host_key.name=='none')
local ANY='use F1 to F12, with at most one of Shift+, Ctrl+, Alt+'
for _,refused in ipairs({{'F10','F10 opens the console'},{'Ctrl+F10','F10 opens the console'},{'~',ANY},{'A',ANY},
    {'F13',ANY},{'Ctrl+Alt+F5',ANY}}) do
    s,notes=Link.parse_settings('# keys\nleave_key='..refused[1]..'\n')
    local want="settings: line 2: '"..refused[1].."' is not allowed for leave_key ("..refused[2].."); leave_key stays F8"
    assert(#notes==1 and notes[1]==want and s.leave_key.key=='F8' and s.leave_key.mod==nil,notes[1])
end
s,notes=Link.parse_settings('host_key=F2\nstatus_key=F11\nleave_key=F11\n')
assert(#notes==2 and notes[1]=='settings: F2 is menu_key: emote_key has no key'
    and notes[2]=='settings: F11 is set for two actions: default keys used',notes[2])
assert(s.menu_key.key=='F5' and s.host_key.name=='none' and s.status_key.key=='F6' and s.leave_key.key=='F8',
    'A shared key: all four go back')
s,notes=Link.parse_settings('status_key=Alt+F7\nleave_key=Ctrl+F7\n')
assert(#notes==0 and s.status_key.mod=='ALT' and s.leave_key.mod=='CONTROL','Another modifier is another key')
for _,rate in ipairs({'9','61','x'}) do
    s,notes=Link.parse_settings('send_rate='..rate)
    local want="settings: line 1: '"..rate.."' is not allowed for send_rate (use 10 to 60); send_rate stays 60"
    assert(#notes==1 and notes[1]==want and s.send_rate==60,notes[1])
end
s,notes=Link.parse_settings('send_rate=30'); assert(#notes==0 and s.send_rate==30)
s,notes=Link.parse_settings('send_rate=60'); assert(#notes==0 and s.send_rate==60)
assert(Link.DEFAULT:find('\nsend_rate=60\n',1,true),'A new file asks for 60')
s,notes=Link.parse_settings('name_tag=maybe')
assert(notes[1]=="settings: line 1: 'maybe' is not allowed for name_tag (use on or off); name_tag stays on" and s.name_tag)
s,notes=Link.parse_settings('NAME_TAG=Off'); assert(#notes==0 and s.name_tag==false)
s,notes=Link.parse_settings('name_tag=off\r\nsend_rate=25\r\nmenu_key=Shift+F2\r\n')
assert(#notes==0 and s.name_tag==false and s.send_rate==25 and s.menu_key.name=='Shift+F2','CRLF')
s,notes=Link.parse_settings('colour=red\n\nnot a setting\n')
assert(#notes==2 and notes[1]=="settings: line 1: unknown setting 'colour', ignored"
    and notes[2]=="settings: line 3: unknown setting 'not a setting', ignored",notes[1])
-- A file of any length is read to its last line.
s,notes=Link.parse_settings('#'..string.rep('x',17000)..'\nsend_rate=25\n')
assert(s.send_rate==25 and #notes==0,notes[1])
-- The default file saved with CRLF and five ids in fight_chars is read to its last line (status_overlay).
local crlf=Link.DEFAULT:gsub('fight_chars=auto','fight_chars=15011001 15011002 15011003 15011004 15011005')
crlf=crlf:gsub('card_details=on','card_details=off'):gsub('status_overlay=compact','status_overlay=detailed')
crlf=crlf:gsub('\n','\r\n')
s,notes=Link.parse_settings(crlf)
assert(#notes==0 and s.card_details==false and s.status_overlay=='detailed' and #crlf>4096,notes[1])
s,notes=Link.parse_settings('\239\187\191menu_key=F7\n')
assert(#notes==0 and s.menu_key.name=='F7','A UTF-8 BOM is skipped')
local keys=0
for name,value in Link.DEFAULT:gmatch('\n(%w+_key)=([^\n]*)') do keys=keys+1; assert(not value:upper():find('F10'),name) end
s,notes=Link.parse_settings(Link.DEFAULT)
assert(keys==10 and #notes==0 and s.closet_key.name=='F1' and s.emote_key.name=='F2'
    and s.emote_pad=='dpad_left' and s.menu_key.name=='F5' and s.host_key.name=='none' and s.status_key.name=='F6'
    and s.leave_key.name=='F8' and s.follow_key.name=='F7' and s.race_key.name=='F9' and s.bike_key.name=='F3'
    and s.gun_key.name=='F4')
assert(Link.DEFAULT:find('\nleave_key=F8\nfollow_key=F7\nrace_key=F9\nbike_key=F3\ngun_key=F4\n',1,true),
    'A new file names the race key, the bike key and the gun key')
assert(s.gun_mode==true and Link.DEFAULT:find('\nbike=on\nbike_pose=rig\n# Gun mode: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\ngun_mode=on\n',1,true),'A new file has gun mode on')
assert(s.bike==true and Link.DEFAULT:find('\ndrift_keys=Gamepad_RightTrigger B\n# The bike: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nbike=on\n',1,true),'A new file has the bike on')
assert(Link.DEFAULT:find('\ndrift_keys=Gamepad_RightTrigger B\n',1,true),'A new file names the drift keys')
assert(Link.DEFAULT:find('\nmenu_key=F5\nhost_key=none\n',1,true),'A new file names the menu key, and no host key')
-- mod_names: on by default, in a new file too; off or on as written, anything else refused.
assert(s.mod_names==true and Link.DEFAULT:find('\nmod_names=on\n',1,true))
local ms,mnotes=Link.parse_settings('mod_names=off\n'); assert(#mnotes==0 and ms.mod_names==false)
ms,mnotes=Link.parse_settings('mod_names=no\n')
assert(mnotes[1]=="settings: line 1: 'no' is not allowed for mod_names (use on or off); mod_names stays on"
    and ms.mod_names)
-- The menu's own: ui_scale 75 to 150 (%), ui_sounds on or off, ui_language game or english; a new file names them.
assert(s.ui_scale==100 and math.type(s.ui_scale)=='integer' and s.ui_sounds==true and s.ui_language=='game')
assert(Link.DEFAULT:find('\nui_scale=100\nui_sounds=on\nui_language=game\n',1,true))
s,notes=Link.parse_settings('UI_Scale=75\nui_sounds=OFF\nui_language=English\n')
assert(#notes==0 and s.ui_scale==75 and s.ui_sounds==false and s.ui_language=='english')
for _,bad in ipairs({{'ui_scale','74','use 75 to 150','100'},{'ui_scale','151','use 75 to 150','100'},
        {'ui_scale','1.5','use 75 to 150','100'},{'ui_sounds','yes','use on or off','on'},
        {'ui_language','french','use game or english','game'},
        {'who_can_join','everyone','use public, friends, invitation or closed','public'},
        {'friends_ask','yes','use on or off','off'},
        {'photo_sync','pause','use both, notice or off','both'},
        {'auto_coop_save','never','use ask, always or off','ask'}}) do
    s,notes=Link.parse_settings(bad[1]..'='..bad[2])
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad[2].."' is not allowed for "..bad[1].." ("..bad[3].."); "
        ..bad[1].." stays "..bad[4],notes[1])
end
-- Who can join a session hosted here: public (the default when the file names none, also a new file's), friends,
-- invitation or closed, as written. The words of 0.11 and older, code (the join code) and private (invited only), both
-- read as invitation; the file keeps them. friends_ask: off by default, on or off as written.
assert(Link.parse_settings('').who_can_join=='public'
    and Link.DEFAULT:find('\nwho_can_join=public\nfriends_ask=off\n',1,true))
for _,word in ipairs({'public','friends','invitation','closed'}) do
    s,notes=Link.parse_settings('who_can_join='..word:upper()..'\n'); assert(#notes==0 and s.who_can_join==word,word)
end
s,notes=Link.parse_settings('Who_Can_Join=PRIVATE\n'); assert(#notes==0 and s.who_can_join=='invitation','private')
s,notes=Link.parse_settings('who_can_join=Code\n'); assert(#notes==0 and s.who_can_join=='invitation','code')
assert(Link.DEFAULT:find(' or closed (nobody; Private in the co-op menu)',1,true),'A new file explains closed')
assert(Link.parse_settings('').friends_ask==false)
s,notes=Link.parse_settings('friends_ask=ON\n'); assert(#notes==0 and s.friends_ask==true)
s,notes=Link.parse_settings('friends_ask=off\n'); assert(#notes==0 and s.friends_ask==false)
-- The co-op saves (online/saves/saves.lua): ask (the default, and an old file's), always or off; a new file names it.
assert(Link.parse_settings('').auto_coop_save=='ask' and Link.DEFAULT:find('\nauto_coop_save=ask\n',1,true))
s,notes=Link.parse_settings('Auto_Coop_Save=ALWAYS\n'); assert(#notes==0 and s.auto_coop_save=='always')
s,notes=Link.parse_settings('auto_coop_save=off\n'); assert(#notes==0 and s.auto_coop_save=='off')
-- The chat: on or off (off hides her lines and sends none); a new file names it.
assert(Link.parse_settings('').chat==true and Link.DEFAULT:find('\nchat=on\n',1,true))
s,notes=Link.parse_settings('Chat=OFF\n'); assert(#notes==0 and s.chat==false)
s,notes=Link.parse_settings('chat=maybe\n')
assert(#notes==1 and s.chat==true and notes[1]=="settings: line 1: 'maybe' is not allowed for chat (use on or off); "
    ..'chat stays on',notes[1])
assert(s.cloth==true and s.dyes==true and s.effects==true,
    'The looks are comments in the defaults: cloth, dyes and effects on, as the code says')
-- The partner HUD's parts (Options > Partner): the HP marker over her, the off-screen arrow, the card and its ping
-- and map, each on or off; a new file names them.
s=Link.parse_settings('')
assert(s.partner_bar==true and s.partner_arrow==true and s.partner_card==true and s.card_details==true)
assert(Link.DEFAULT:find('\npartner_bar=on\npartner_arrow=on\npartner_card=on\ncard_details=on\n',1,true))
s,notes=Link.parse_settings('Partner_Bar=OFF\npartner_arrow=off\npartner_card=off\ncard_details=off\n')
assert(#notes==0 and s.partner_bar==false and s.partner_arrow==false and s.partner_card==false
    and s.card_details==false)
-- The status strip above her card: compact (the default, and an old file's), off or detailed, any case; a bad value
-- keeps compact, with a line; a new file names it after card_details, with its comment.
assert(Link.parse_settings('').status_overlay=='compact')
assert(Link.DEFAULT:find('\ncard_details=on\n# status_overlay[^\n]*\nstatus_overlay=compact\n'))
assert(Link.parse_settings(Link.DEFAULT).status_overlay=='compact')
-- shortcut_load (coop shortcut load, a test tool, no menu row): on or off in any case, on by default, in a new file
-- (after its comment, which names the achievement risk) and in an old one; a bad value keeps on, with a line.
assert(Link.parse_settings('').shortcut_load==true and Link.parse_settings(Link.DEFAULT).shortcut_load==true)
-- daynight (world/daynight/daynight.lua): on or off in any case, on by default, in a new file after status_overlay with
-- its comment and in an old one; a bad value keeps on, with a line.
assert(Link.parse_settings('').daynight==true and Link.parse_settings(Link.DEFAULT).daynight==true)
assert(Link.DEFAULT:find('\nstatus_overlay=compact\n# Day and night: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\ndaynight=on\n',1,true))
assert(Link.parse_settings('daynight=off').daynight==false and Link.parse_settings('DayNight=ON').daynight==true)
s,notes=Link.parse_settings('daynight=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for daynight (use on or off); "
    .."daynight stays on" and s.daynight==true,notes[1])
-- weather (world/weather/weather.lua) and daynight_dark (world/daynight/daynight.lua): on and 50 by default, right
-- after daynight in a new file; the darkness a whole number from 0 to 100, a bad value keeps 50 with a line.
assert(Link.parse_settings('').weather==true and Link.parse_settings(Link.DEFAULT).weather==true)
assert(Link.parse_settings('').daynight_dark==50 and Link.parse_settings(Link.DEFAULT).daynight_dark==50)
assert(Link.DEFAULT:find('\ndaynight=on\n# Night darkness[^\n]*\ndaynight_dark=50\n# Weather: on or off, on by '
    ..'default.[^\n]*\n[^\n]*\nweather=on\n'))
assert(Link.parse_settings('weather=OFF').weather==false and Link.parse_settings('daynight_dark=0').daynight_dark==0)
assert(Link.parse_settings('daynight_dark=100').daynight_dark==100)
for _,bad in ipairs({'101','-1','5.5','dark',''}) do
    s,notes=Link.parse_settings('daynight_dark='..bad)
    assert(s.daynight_dark==50 and #notes==1,bad)
end
-- The pause menu's Online tab: on by default, last in a new file, its comment right after sbo_lobby.
assert(Link.parse_settings('').pause_tab==true and Link.parse_settings('pause_tab=OFF').pause_tab==false
    and Link.DEFAULT:find('\nsbo_lobby=on\n# Online tab: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\npause_tab=on\n',1,true))
-- The game's popups during online play: on by default, last in a new file, its comment right after pause_tab.
assert(Link.parse_settings('').hide_popups==true and Link.parse_settings('hide_popups=off').hide_popups==false
    and Link.DEFAULT:find('\npause_tab=on\n# Popups during online play: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nhide_popups=on\n',1,true))
-- Score attack: on by default, last in a new file, its comment right after hide_popups; read at once, so off sits out
-- the next round (online/modes/scoreattack/game.lua).
assert(Link.parse_settings('').scoreattack==true and Link.parse_settings('scoreattack=OFF').scoreattack==false
    and Link.DEFAULT:find('\nhide_popups=on\n# Score attack: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nscoreattack=on\n',1,true))
s,notes=Link.parse_settings('scoreattack=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for scoreattack (use on or off); "
    .."scoreattack stays on" and s.scoreattack==true,notes[1])
-- Fishing tournament: on by default, its comment right after scoreattack (online/modes/fishing reads it at each go
-- line).
assert(Link.parse_settings('').fishing==true and Link.parse_settings('fishing=OFF').fishing==false
    and Link.DEFAULT:find('\nscoreattack=on\n# Fishing tournament: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nfishing=on\n# Doro races in matches: on or off, on by default.',1,true))
s,notes=Link.parse_settings('fishing=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for fishing (use on or off); "
    .."fishing stays on" and s.fishing==true,notes[1])
-- Doro races in matches: on by default, its comment right after fishing. Session races do not read it
-- (online/modes/race/).
assert(Link.parse_settings('').race_match==true and Link.parse_settings('race_match=OFF').race_match==false
    and Link.DEFAULT:find('\nfishing=on\n# Doro races in matches: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nrace_match=on\n',1,true))
s,notes=Link.parse_settings('race_match=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for race_match (use on or off); "
    .."race_match stays on" and s.race_match==true,notes[1])
-- Photo hunt: on by default, last in a new file, its comment right after race_match (online/modes/photohunt reads it at
-- each go line).
assert(Link.parse_settings('').photohunt==true and Link.parse_settings('photohunt=OFF').photohunt==false
    and Link.DEFAULT:find('\nrace_match=on\n# Photo hunt: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nphotohunt=on\n$'))
s,notes=Link.parse_settings('photohunt=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for photohunt (use on or off); "
    .."photohunt stays on" and s.photohunt==true,notes[1])
assert(Link.DEFAULT:find('\nweather=on\n# Shortcut saves, a test tool: on or off, on by default.',1,true)
    and Link.DEFAULT:find('cannot be taken back',1,true) and Link.DEFAULT:find('\nshortcut_load=on\n'))
assert(Link.parse_settings('shortcut_load=OFF').shortcut_load==false)
s,notes=Link.parse_settings('shortcut_load=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for shortcut_load (use on or off); "
    .."shortcut_load stays on" and s.shortcut_load==true,notes[1])
-- pvp_spike (coop pvp, a test tool, no menu row): on or off in any case, on by default, before sbo_lobby in a new
-- file after shortcut_load, with its comment (which still names shared_enemies=off); a bad value keeps on, with a line.
assert(Link.parse_settings('').pvp_spike==true and Link.parse_settings(Link.DEFAULT).pvp_spike==true)
assert(Link.DEFAULT:find('\nshortcut_load=on\n# PvP test, a test tool: on or off, on by default.',1,true)
    and Link.DEFAULT:find('co-op save with shared_enemies=off.',1,true) and Link.DEFAULT:find('\npvp_spike=on\n'))
assert(Link.parse_settings('pvp_spike=OFF').pvp_spike==false)
s,notes=Link.parse_settings('pvp_spike=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for pvp_spike (use on or off); "
    .."pvp_spike stays on" and s.pvp_spike==true,notes[1])
-- sbo_lobby (the SBO lobby, no menu row): on or off in any case, on by default, after pvp_spike in a new file, with
-- its comment; a bad value keeps on, with a line.
assert(Link.parse_settings('').sbo_lobby==true and Link.parse_settings(Link.DEFAULT).sbo_lobby==true)
assert(Link.DEFAULT:find('\npvp_spike=on\n# SBO lobby: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nsbo_lobby=on\n',1,true))
assert(Link.parse_settings('sbo_lobby=OFF').sbo_lobby==false)
s,notes=Link.parse_settings('sbo_lobby=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for sbo_lobby (use on or off); "
    .."sbo_lobby stays on" and s.sbo_lobby==true,notes[1])
for _,case in ipairs({{'off','off'},{'Compact','compact'},{'DETAILED','detailed'}}) do
    s,notes=Link.parse_settings('status_overlay='..case[1]..'\n')
    assert(#notes==0 and s.status_overlay==case[2],case[1])
end
for _,bad in ipairs({'on','full','2',''}) do
    s,notes=Link.parse_settings('status_overlay='..bad..'\n')
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for status_overlay (use off, "
        .."compact or detailed); status_overlay stays compact" and s.status_overlay=='compact',notes[1])
end
-- The ghost's looks: on or off, any case; a bad value keeps the default (cloth, dyes and effects on). A file that
-- says cloth=off or dyes=off (the menu writes it only when the player picks off) keeps it off.
s,notes=Link.parse_settings('cloth=on'); assert(#notes==0 and s.cloth==true)
s,notes=Link.parse_settings('CLOTH=Off'); assert(#notes==0 and s.cloth==false)
s,notes=Link.parse_settings('dyes=OFF'); assert(#notes==0 and s.dyes==false and s.cloth==true)
s,notes=Link.parse_settings('effects=off'); assert(#notes==0 and s.effects==false and s.dyes==true)
s,notes=Link.parse_settings('cloth=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for cloth (use on or off); cloth stays on"
    and s.cloth==true,notes[1])
s,notes=Link.parse_settings('dyes=maybe')
assert(#notes==1 and notes[1]:find('; dyes stays on$') and s.dyes==true,notes[1])
-- Her drone, her sounds and her face and shape keys: looks too, on unless set. A file with the comment 0.11 wrote gets
-- the one that names them.
s=Link.parse_settings('')
assert(s.drone==true and s.sounds==true and s.faces==true,'drone, sounds and faces are on by default')
s,notes=Link.parse_settings('DRONE=Off\nsounds=OFF\n')
assert(#notes==0 and s.drone==false and s.sounds==false and s.faces==true)
s,notes=Link.parse_settings('faces=maybe')
assert(#notes==1 and notes[1]:find('; faces stays on$') and s.faces==true,notes[1])
local OLD_GHOST="# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in solo; "
    .."it sends\n# nothing), dyes (hair colours and material variants) and effects (her attack and skill effects). "
    .."dyes and effects off\n# also stop sending yours.\n# For example: dyes=off"
assert(Link.migrate_off('send_rate=60\n'..OLD_GHOST..'\n'):find('faces (her eyes, face and shape keys)',1,true),
    'a file with the old comment gets the new one')
assert(Link.DEFAULT:find('faces (her eyes, face and shape keys)',1,true))
-- The shared enemies (Phase 11, experimental): shared_enemies on or off, on by default; fight_chars auto (the default:
-- every common enemy, an empty list for the native part) or at most 16 whole character ids from 1 to 2^32-1 separated
-- by spaces. An empty value is auto too: the files written before auto said fight_chars= and shared nothing. A bad
-- value keeps the default, with a line.
s,notes=Link.parse_settings('')
assert(s.shared_enemies==true and #s.fight_chars==0,'On and auto unless set')
for _,auto in ipairs({'auto','AUTO',' Auto ',''}) do
    s,notes=Link.parse_settings('fight_chars='..auto)
    assert(#notes==0 and type(s.fight_chars)=='table' and #s.fight_chars==0,auto)
end
s,notes=Link.parse_settings('Shared_Enemies=ON\nfight_chars= 15011001  2\t4294967295 \n')
assert(#notes==0 and s.shared_enemies==true and #s.fight_chars==3 and s.fight_chars[1]==15011001
    and s.fight_chars[2]==2 and s.fight_chars[3]==4294967295,notes[1])
assert(math.type(s.fight_chars[1])=='integer','Whole numbers: the request prints them without a decimal point')
s,notes=Link.parse_settings('fight_chars=007 '..string.rep('7 ',15))
assert(#notes==0 and #s.fight_chars==16 and s.fight_chars[1]==7,'16 at most')
s,notes=Link.parse_settings('shared_enemies=off\nfight_chars=\n')
assert(#notes==0 and not s.shared_enemies and #s.fight_chars==0)
local CHARS_RULE='use auto, or at most 16 character ids, whole numbers separated by spaces'
for _,bad in ipairs({string.rep('7 ',17),'0','4294967296','99999999999999999999','1,2','-1','+1','x','1.5','1e3',
        'auto 15011001','autos'}) do
    s,notes=Link.parse_settings('fight_chars='..bad)
    local shown=bad:match('^%s*(.-)%s*$')
    local want="settings: line 1: '"..shown.."' is not allowed for fight_chars ("..CHARS_RULE..'); fight_chars '
        ..'stays auto'
    assert(#notes==1 and notes[1]==want and #s.fight_chars==0,notes[1])
end
s,notes=Link.parse_settings('shared_enemies=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for shared_enemies (use on or off); "
    .."shared_enemies stays on" and s.shared_enemies==true,notes[1])
-- A new file names both, on and auto; a file written before they existed reads them as on and auto, with no line. An
-- explicit off stays off.
assert(Link.DEFAULT:find('\nshared_enemies=on\nfight_chars=auto\n',1,true),'Both written in a new file')
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.shared_enemies==true and #s.fight_chars==0)
s,notes=Link.parse_settings((Link.DEFAULT:gsub('\nshared_enemies=on\n','\nshared_enemies=off\n')))
assert(#notes==0 and s.shared_enemies==false)
local older=Link.DEFAULT:gsub('# Shared enemies.*$','')
assert(older~=Link.DEFAULT and not older:find('fight') and not older:find('shared'))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.shared_enemies==true and #s.fight_chars==0 and s.menu_key.name=='F5' and s.send_rate==60
    and s.name_tag==true and s.cloth==true and s.guest_kills=='at_once')
-- guest_kills: at_once (the default, F4) or confirmed (F4's fallback: the guest's copies hold a 1 HP floor until the
-- host's game confirms the death), in any case; a new file names it; a bad value keeps at_once, with a line.
assert(Link.DEFAULT:find('\nguest_kills=at_once\n',1,true),'Written in a new file')
for _,case in ipairs({{'confirmed','confirmed'},{'Confirmed','confirmed'},{'AT_ONCE','at_once'}}) do
    s,notes=Link.parse_settings('guest_kills='..case[1])
    assert(#notes==0 and s.guest_kills==case[2],case[1])
end
s,notes=Link.parse_settings('guest_kills=later')
assert(#notes==1 and notes[1]=="settings: line 1: 'later' is not allowed for guest_kills (use at_once or confirmed); "
    .."guest_kills stays at_once" and s.guest_kills=='at_once',notes[1])
-- Two-player scaling, the host's for both games: enemy_hp_scale and enemy_balance_scale from 1.0 to 4.0, whole or with
-- decimals (1.35 and 1.15 by default); kill_credit together (the default) or fought, in any case. A new file names
-- all three; a file written before them reads the defaults with no line; a bad value keeps the default, with a line,
-- and so does all, which is gone (a shared enemy dies in your game only if you took part in its fight).
assert(Link.DEFAULT:find('\nenemy_hp_scale=1.35\nenemy_balance_scale=1.15\n',1,true),'Written in a new file')
assert(Link.DEFAULT:find('\nkill_credit=together\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.enemy_hp_scale==1.35 and s.enemy_balance_scale==1.15 and s.kill_credit=='together')
for _,case in ipairs({{'1','4','FOUGHT'},{'2.0','1.5','together'},{'1.05','1.00','Fought'},{'1.','3.999','TOGETHER'}}) do
    s,notes=Link.parse_settings('enemy_hp_scale='..case[1]..'\nenemy_balance_scale='..case[2]..'\nkill_credit='
        ..case[3])
    assert(#notes==0 and s.enemy_hp_scale==tonumber(case[1]) and s.enemy_balance_scale==tonumber(case[2])
        and s.kill_credit==case[3]:lower(),case[1])
end
for _,bad in ipairs({'0.99','4.01','1,35','x','-1.2','1e0','0x1','','1.2.3','.5','135'}) do
    s,notes=Link.parse_settings('enemy_balance_scale='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for enemy_balance_scale (use 1.0 to "
        .."4.0); enemy_balance_scale stays 1.15" and s.enemy_balance_scale==1.15,bad..': '..tostring(notes[1]))
end
-- damage_setting_default_and_range: enemy_damage_scale, the host's two-player damage multiplier: 1.10 by default,
-- written in a new file right after enemy_balance_scale, 1.0 to 2.0; a bad value keeps 1.1, with a line.
assert(Link.DEFAULT:find('\nenemy_balance_scale=1.15\nenemy_damage_scale=1.10\n',1,true),'Written in a new file')
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.enemy_damage_scale==1.1,'An old file reads the default')
for _,ok in ipairs({'1','1.0','1.5','2','2.0'}) do
    s,notes=Link.parse_settings('enemy_damage_scale='..ok)
    assert(#notes==0 and s.enemy_damage_scale==tonumber(ok),ok)
end
for _,bad in ipairs({'0.99','2.01','4','x','','1,5'}) do
    s,notes=Link.parse_settings('enemy_damage_scale='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for enemy_damage_scale (use 1.0 to "
        .."2.0); enemy_damage_scale stays 1.10" and s.enemy_damage_scale==1.1,bad..': '..tostring(notes[1]))
end
for _,bad in ipairs({'mine','all','ALL'}) do
    s,notes=Link.parse_settings('kill_credit='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for kill_credit (use together or "
        .."fought); kill_credit stays together" and s.kill_credit=='together',notes[1])
end
-- same_place (stage 3a, experimental): on or off in any case, on by default and in a file written before it; a new
-- file names it after kill_credit, with its comment; a bad value keeps on, with a line.
assert(Link.DEFAULT:find('\nkill_credit=together\n# Same place, experimental, ',1,true)
    and Link.DEFAULT:find('\nsame_place=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.same_place==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.same_place==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('same_place='..case[1])
    assert(#notes==0 and s.same_place==case[2],case[1])
end
s,notes=Link.parse_settings('same_place=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for same_place (use on or off); "
    .."same_place stays on" and s.same_place==true,notes[1])
-- aggro (stage 3b, the host's): game or host in any case, game by default and in a file written before it; a new
-- file names it right after same_place; a bad value keeps game, with a line.
assert(Link.DEFAULT:find('\nsame_place=on\naggro=game\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.aggro=='game')
for _,case in ipairs({{'host','host'},{'HOST','host'},{'Game','game'}}) do
    s,notes=Link.parse_settings('aggro='..case[1])
    assert(#notes==0 and s.aggro==case[2],case[1])
end
s,notes=Link.parse_settings('aggro=guest')
assert(#notes==1 and notes[1]=="settings: line 1: 'guest' is not allowed for aggro (use game or host); aggro stays "
    .."game" and s.aggro=='game',notes[1])
-- same_spawns (stage 4, experimental, the host's): on or off in any case, on by default and in a file written before
-- it; a new file names it right after aggro, with its comment; a bad value keeps on, with a line.
assert(Link.DEFAULT:find('\naggro=game\n# Same spawns, experimental, ',1,true)
    and Link.DEFAULT:find('\nsame_spawns=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.same_spawns==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.same_spawns==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('same_spawns='..case[1])
    assert(#notes==0 and s.same_spawns==case[2],case[1])
end
s,notes=Link.parse_settings('same_spawns=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for same_spawns (use on or off); "
    .."same_spawns stays on" and s.same_spawns==true,notes[1])
-- enemy_extra (stage 4b, the host's, used with same_spawns only): a whole number from 0 to 3, 0 by default and in a
-- file written before it; a new file names it right after same_spawns, with its comment; a bad value keeps 0, with a
-- line.
assert(Link.DEFAULT:find('\nsame_spawns=on\n# Extra enemies, experimental, ',1,true)
    and Link.DEFAULT:find('\nenemy_extra=0\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.enemy_extra==0)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.enemy_extra==0)
for n=0,3 do
    s,notes=Link.parse_settings('enemy_extra='..n)
    assert(#notes==0 and s.enemy_extra==n and math.type(s.enemy_extra)=='integer',n)
end
for _,bad in ipairs({'4','-1','1.5','two','03'}) do
    s,notes=Link.parse_settings('enemy_extra='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for enemy_extra (use 0 to 3); "
        .."enemy_extra stays 0" and s.enemy_extra==0,notes[1])
end
-- spawn_filter (the guest's own, experimental, no menu row): on or off in any case, on by default and in a file
-- written before it; a new file names it right after enemy_extra, with its comment (one pointer in the game's memory
-- on her PC, not tested in game yet); a bad value keeps on, with a line.
assert(Link.DEFAULT:find('\nenemy_extra=0\n# Spawn filter, experimental, ',1,true)
    and Link.DEFAULT:find('\nspawn_filter=on\n',1,true))
assert(Link.DEFAULT:find('one pointer in the game\'s memory on your PC',1,true)
    and Link.DEFAULT:find('on by\n# default, not tested in game yet.',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.spawn_filter==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.spawn_filter==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('spawn_filter='..case[1])
    assert(#notes==0 and s.spawn_filter==case[2],case[1])
end
s,notes=Link.parse_settings('spawn_filter=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for spawn_filter (use on or off); "
    .."spawn_filter stays on" and s.spawn_filter==true,notes[1])
-- bosses (stage 5, experimental, the host's): on or off in any case, on by default and in a file written before it;
-- boss_hp_scale (the host's) from 1.0 to 4.0 like the other scales, 2.0 by default. A new file names both right after
-- spawn_filter, with their comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nspawn_filter=on\n# Shared bosses, experimental, ',1,true)
    and Link.DEFAULT:find('\nbosses=on\nboss_hp_scale=2.0\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.bosses==true and s.boss_hp_scale==2)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.bosses==true and s.boss_hp_scale==2)
for _,case in ipairs({{'on',true,'1'},{'ON',true,'4'},{'Off',false,'2.55'}}) do
    s,notes=Link.parse_settings('bosses='..case[1]..'\nboss_hp_scale='..case[3])
    assert(#notes==0 and s.bosses==case[2] and s.boss_hp_scale==tonumber(case[3]),case[1])
end
s,notes=Link.parse_settings('bosses=yes\nboss_hp_scale=4.5')
assert(#notes==2 and notes[1]=="settings: line 1: 'yes' is not allowed for bosses (use on or off); bosses stays on"
    and notes[2]=="settings: line 2: '4.5' is not allowed for boss_hp_scale (use 1.0 to 4.0); boss_hp_scale stays 2.0"
    and s.bosses==true and s.boss_hp_scale==2,table.concat(notes,'|'))
-- boss_finish (phase 3, the host's): first or host in any case, first by default and in a file written before it. A
-- new file names it right after boss_hp_scale, under one comment line; a bad value keeps first, with a line.
assert(Link.DEFAULT:find('\nboss_hp_scale=2.0\n#[^\n]*\nboss_finish=first\n'))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.boss_finish=='first')
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.boss_finish=='first')
for _,case in ipairs({{'first','first'},{'HOST','host'},{'First','first'}}) do
    s,notes=Link.parse_settings('boss_finish='..case[1])
    assert(#notes==0 and s.boss_finish==case[2],case[1])
end
s,notes=Link.parse_settings('boss_finish=last')
assert(#notes==1 and notes[1]=="settings: line 1: 'last' is not allowed for boss_finish (use first or host); "
    .."boss_finish stays first" and s.boss_finish=='first',notes[1])
-- hit_reactions and stagger_resist (phase 8, experimental, the host's): on or off, on by default and in a file written
-- before them; the template names them right after boss_finish.
s,notes=Link.parse_settings('')
assert(#notes==0 and s.hit_reactions==true and s.stagger_resist==true)
assert(Link.DEFAULT:find('\nboss_finish=first\n#[^\n]*\n#[^\n]*\n#[^\n]*\n#[^\n]*\n'
    ..'hit_reactions=on\nstagger_resist=on\n'))
s,notes=Link.parse_settings('hit_reactions=off\nstagger_resist=OFF')
assert(#notes==0 and s.hit_reactions==false and s.stagger_resist==false)
s,notes=Link.parse_settings('stagger_resist=yes')
assert(#notes==1 and s.stagger_resist==true,notes[1])

-- shared_quests (Phase 12, experimental): on or off in any case, on by default and in a file written before it;
-- quest_deny (the host's) empty by default, else names or numbers with spaces or commas, at most 200 bytes. A new file
-- names both right after stagger_resist, with their comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nstagger_resist=on\n# Shared quests, experimental: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nshared_quests=on\nquest_deny=\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.shared_quests==true and s.quest_deny=='')
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.shared_quests==true and s.quest_deny=='')
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('shared_quests='..case[1])
    assert(#notes==0 and s.shared_quests==case[2],case[1])
end
s,notes=Link.parse_settings('shared_quests=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for shared_quests (use on or off); "
    .."shared_quests stays on" and s.shared_quests==true,notes[1])
for _,good in ipairs({'Quest_Epic_14_1','Quest_Sub_017, 54 Quest_Epic_14_3','54,55',('1'):rep(200)}) do
    s,notes=Link.parse_settings('quest_deny='..good..'  ')
    assert(#notes==0 and s.quest_deny==good,good)
end
for _,bad in ipairs({'Quest;Sub','a\tb','Quête',('1'):rep(201)}) do
    s,notes=Link.parse_settings('quest_deny='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for quest_deny (use quest names or "
        .."numbers separated by spaces or commas, at most 200 characters); quest_deny stays empty"
        and s.quest_deny=='',notes[1])
end

-- shared_world (experimental, each player's own): on or off in any case, on by default and in a file written before
-- it. A new file names it right after quest_deny, with its comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nquest_deny=\n# Shared world, experimental: on or off, on by default, not tested in game '
    ..'yet.',1,true) and Link.DEFAULT:find('\nshared_world=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.shared_world==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.shared_world==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('shared_world='..case[1])
    assert(#notes==0 and s.shared_world==case[2],case[1])
end
s,notes=Link.parse_settings('shared_world=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for shared_world (use on or off); "
    .."shared_world stays on" and s.shared_world==true,notes[1])

-- shared_story (experimental, each player's own): on or off in any case, on by default and in a file written before
-- it. A new file names it right after shared_world, with its comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nshared_world=on\n# Story together, experimental: on or off, on by default, not tested '
    ..'in game yet.',1,true) and Link.DEFAULT:find('\nshared_story=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.shared_story==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.shared_story==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('shared_story='..case[1])
    assert(#notes==0 and s.shared_story==case[2],case[1])
end
s,notes=Link.parse_settings('shared_story=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for shared_story (use on or off); "
    .."shared_story stays on" and s.shared_story==true,notes[1])

-- revive (experimental, your own): on or off in any case, on by default and in a file written before it. A new file
-- names it right after shared_story, with its comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nshared_story=on\n# Revive, experimental: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\nrevive=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.revive==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.revive==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('revive='..case[1])
    assert(#notes==0 and s.revive==case[2],case[1])
end
s,notes=Link.parse_settings('revive=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for revive (use on or off); revive stays on"
    and s.revive==true,notes[1])
-- spectate (phase 3, your own): on or off in any case, on by default and in a file written before it. A new file names
-- it right after revive, under one comment line; a bad value keeps on, with a line.
assert(Link.DEFAULT:find('\nrevive=on\n#[^\n]*\nspectate=on\n'))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.spectate==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.spectate==true)
for _,case in ipairs({{'on',true},{'ON',true},{'Off',false}}) do
    s,notes=Link.parse_settings('spectate='..case[1])
    assert(#notes==0 and s.spectate==case[2],case[1])
end
s,notes=Link.parse_settings('spectate=yes')
assert(#notes==1 and notes[1]=="settings: line 1: 'yes' is not allowed for spectate (use on or off); spectate stays "
    .."on" and s.spectate==true,notes[1])
-- cutscene_wait (yours, as the guest): on or off in any case, on by default and in a file written before it, named
-- right after photo_pause with its comment (it takes photo sync's pause and its cap).
assert(Link.DEFAULT:find('\nphoto_pause=full\n# Cutscene wait: on or off.',1,true)
    and Link.DEFAULT:find('\ncutscene_wait=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.cutscene_wait==true)
s,notes=Link.parse_settings('CUTSCENE_WAIT=Off')
assert(#notes==0 and s.cutscene_wait==false)
-- max_players: 2 to 4, 4 by default and in a new file; anything else keeps 4, with a line.
assert(Link.DEFAULT:find('\nmax_players=4\n',1,true) and Link.parse_settings('').max_players==4)
for _,case in ipairs({{'2',2},{'3',3},{' 4 ',4}}) do
    s,notes=Link.parse_settings('max_players='..case[1])
    assert(#notes==0 and s.max_players==case[2] and math.type(s.max_players)=='integer',case[1])
end
for _,bad in ipairs({'1','5','8','03','x','3.0',''}) do
    s,notes=Link.parse_settings('max_players='..bad)
    assert(#notes==1 and s.max_players==4 and notes[1]:find('(use 2 to 4); max_players stays 4',1,true),bad)
end
s,notes=Link.parse_settings('cutscene_wait=2')
assert(#notes==1 and s.cutscene_wait==true and notes[1]:find("'2' is not allowed for cutscene_wait",1,true))
-- follow_host (yours, as the guest): ask, always or off in any case, ask by default and in a file written before it;
-- follow_key F7 by default, an F-key as the other keys, or none. A file written before follow_key that holds F7 for
-- another action keeps it there: follow_key reads none, with no line.
assert(Link.DEFAULT:find('\nfollow_host=ask\n',1,true) and Link.DEFAULT:find('\nleave_key=F8\nfollow_key=F7\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.follow_host=='ask' and s.follow_key.name=='F7' and s.follow_key.key=='F7')
s,notes=Link.parse_settings('follow_host=ALWAYS\nfollow_key=Shift+F9\n')
assert(#notes==0 and s.follow_host=='always' and s.follow_key.name=='Shift+F9' and s.follow_key.mod=='SHIFT')
s,notes=Link.parse_settings('follow_host=off\nfollow_key=none\n')
assert(#notes==0 and s.follow_host=='off' and s.follow_key.key==nil and s.follow_key.name=='none')
s,notes=Link.parse_settings('follow_host=yes\n')
assert(#notes==1 and s.follow_host=='ask'
    and notes[1]:find("'yes' is not allowed for follow_host (use ask, always or off)",1,true),notes[1])
s,notes=Link.parse_settings('status_key=F7\n')
assert(#notes==0 and s.status_key.name=='F7' and s.follow_key.name=='none','An older file keeps its F7')
s,notes=Link.parse_settings('status_key=F7\nfollow_key=F7\n')
assert(#notes==1 and notes[1]=='settings: F7 is set for two actions: default keys used' and s.follow_key.name=='F7'
    and s.status_key.name=='F6')
-- collide (experimental, your own): on or off in any case, on by default and in a file written before it, named
-- right after follow_host with its comment; a bad value keeps the default, with a line.
assert(Link.DEFAULT:find('\nfollow_host=ask\n# Solid partner, experimental: on or off, on by default.',1,true)
    and Link.DEFAULT:find('\ncollide=on\n',1,true))
s,notes=Link.parse_settings(older)
assert(#notes==0 and s.collide==true)
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.collide==true)
s,notes=Link.parse_settings('COLLIDE=Off')
assert(#notes==0 and s.collide==false)
s,notes=Link.parse_settings('collide=solid')
assert(#notes==1 and notes[1]=="settings: line 1: 'solid' is not allowed for collide (use on or off); collide stays on"
    and s.collide==true,notes[1])
-- The synced photo mode's: photo_sync both, notice or off (any case, both by default); photo_freeze_max 0 or 30 to
-- 3600 whole seconds (600); photo_ghost and photo_name_tag on. A new file names all four with their defaults; one
-- written before them reads the defaults with no line. A bad value keeps the default, with a line.
s,notes=Link.parse_settings('')
assert(s.photo_sync=='both' and s.photo_freeze_max==600 and s.photo_ghost==true and s.photo_name_tag==true)
assert(math.type(s.photo_freeze_max)=='integer','The state line prints it whole')
s,notes=Link.parse_settings('Photo_Sync=NOTICE\nphoto_freeze_max=0\nphoto_ghost=OFF\nphoto_name_tag=off\n')
assert(#notes==0 and s.photo_sync=='notice' and s.photo_freeze_max==0 and not s.photo_ghost and not s.photo_name_tag)
for _,good in ipairs({{'off','30',30},{'both','3600',3600},{'both','0600',600}}) do
    s,notes=Link.parse_settings('photo_sync='..good[1]..'\nphoto_freeze_max='..good[2])
    assert(#notes==0 and s.photo_sync==good[1] and s.photo_freeze_max==good[3])
    assert(math.type(s.photo_freeze_max)=='integer')
end
for _,bad in ipairs({'29','3601','-1','1.5','10m','99999999999999999999',''}) do
    s,notes=Link.parse_settings('photo_freeze_max='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for photo_freeze_max (use 0 (no "
        .."limit) or 30 to 3600 seconds); photo_freeze_max stays 600" and s.photo_freeze_max==600,notes[1])
end
for _,bad in ipairs({'on','yes','pause',''}) do
    s,notes=Link.parse_settings('photo_sync='..bad)
    assert(#notes==1 and notes[1]=="settings: line 1: '"..bad.."' is not allowed for photo_sync (use both, notice or "
        .."off); photo_sync stays both" and s.photo_sync=='both',notes[1])
end
s,notes=Link.parse_settings('photo_ghost=maybe')
assert(#notes==1 and notes[1]=="settings: line 1: 'maybe' is not allowed for photo_ghost (use on or off); photo_ghost "
    .."stays on" and s.photo_ghost==true,notes[1])
assert(Link.DEFAULT:find('\nphoto_sync=both\nphoto_freeze_max=600\nphoto_ghost=on\nphoto_name_tag=on\n',1,true))
s,notes=Link.parse_settings(Link.DEFAULT)
assert(#notes==0 and s.photo_sync=='both' and s.photo_freeze_max==600 and s.photo_ghost and s.photo_name_tag)
-- photo_pause, experimental: full (the game's whole pause, the default) or scenery (SB's own PauseMethod 1), any case.
-- A new file names it after the other photo settings.
s,notes=Link.parse_settings('')
assert(s.photo_pause=='full')
s,notes=Link.parse_settings('photo_pause=Scenery\n')
assert(#notes==0 and s.photo_pause=='scenery')
s,notes=Link.parse_settings('photo_pause=off\n')
assert(#notes==1 and notes[1]=="settings: line 1: 'off' is not allowed for photo_pause (use full or scenery); "
    .."photo_pause stays full" and s.photo_pause=='full',notes[1])
assert(Link.DEFAULT:find('\nphoto_name_tag=on\nphoto_pause=full\n',1,true))
local before_photo=Link.DEFAULT:gsub('# Synced photo mode.*$','')
assert(before_photo~=Link.DEFAULT and not before_photo:find('photo'))
s,notes=Link.parse_settings(before_photo)
assert(#notes==0 and s.photo_sync=='both' and s.photo_freeze_max==600 and s.shared_enemies==true)

-- The file is the user's: written with the defaults when absent, never written again (but for the old send rate:
-- below).
local SETTINGS,writes='C:\\Mod\\coop-settings.txt',0
fs.write=function(path,text) writes=writes+1; return write(path,text) end
s,notes=link.settings()
assert(files[SETTINGS]==Link.DEFAULT and not files[SETTINGS..'.tmp'] and s.leave_key.key=='F8')
assert(#notes==1 and notes[1]=='settings: coop-settings.txt written with the defaults',notes[1])
files[SETTINGS],writes='send_rate=30\n',0
s,notes=link.settings()
assert(writes==0 and files[SETTINGS]=='send_rate=30\n' and s.send_rate==30 and #notes==0,'An existing file is never written')
local read=fs.read
fs.read=function(path) if path==SETTINGS then return nil end return read(path) end -- There but unreadable.
s,notes=link.settings()
assert(files[SETTINGS]=='send_rate=30\n' and s.send_rate==60,'Not replaced either')
assert(notes[1]=='settings: cannot write coop-settings.txt (cannot write coop-settings.txt: exists): defaults used',notes[1])
fs.read,fs.write=read,write
-- The menu's changes (D-UI4): the text as it is, and the whole file written back through a temporary one; before the
-- first change of a Lua load, the file as it was then is kept as coop-settings.old.txt (never again in that load).
local OLD_FILE=SETTINGS:gsub('%.txt$','.old.txt')
files[SETTINGS]='# mine\nsend_rate=30\n'
assert(link.settings_text()=='# mine\nsend_rate=30\n')
assert(link.write_settings('# mine\nsend_rate=25\n'))
assert(files[SETTINGS]=='# mine\nsend_rate=25\n' and files[OLD_FILE]=='# mine\nsend_rate=30\n' and not files[SETTINGS..'.tmp'])
assert(link.write_settings('# mine\nsend_rate=20\n'))
assert(files[SETTINGS]=='# mine\nsend_rate=20\n' and files[OLD_FILE]=='# mine\nsend_rate=30\n','The backup once a load')
local second=require('core.link').new('C:\\Mod',fs)
fs.write=function() return false end
local saved,why=second.write_settings('x\n')
assert(not saved and why:find('cannot write',1,true) and files[SETTINGS]=='# mine\nsend_rate=20\n','Nothing changed')
fs.write=write
assert(second.write_settings('send_rate=12\n') and files[OLD_FILE]=='# mine\nsend_rate=20\n','A new load backs up again')
-- A rename refused after the old file went (a scanner holding the .tmp): the file is written in place, never missing.
local rename=fs.rename
fs.rename=function(from,to) if to==SETTINGS then return nil,'in use' end return rename(from,to) end
assert(second.write_settings('send_rate=14\n') and files[SETTINGS]=='send_rate=14\n','Written in place')
fs.rename=rename
files[SETTINGS],files[OLD_FILE]=nil,nil
assert(link.settings_text()==nil)
-- send_rate=20, the default up to 30 poses a second: read as 60, and the file rewritten once through settings_file.set,
-- its old comment turned into the new one (or the new one added at the end), the file as it was kept as
-- coop-settings.old.txt. A file with the new comment keeps 20 (picked in the menu), and any other rate stays.
local NOTE,OLD_NOTE='# Poses sent to your friend a second: 10 to 60.','# Poses sent to your friend a second: 10 to 30.'
local old_template=Link.DEFAULT:gsub(NOTE:gsub('%p','%%%0'),OLD_NOTE):gsub('send_rate=60','send_rate=20')
assert(old_template~=Link.DEFAULT and old_template:find(OLD_NOTE,1,true) and old_template:find('\nsend_rate=20\n'))
files[SETTINGS]=old_template
s,notes=require('core.link').new('C:\\Mod',fs).settings()
assert(s.send_rate==60 and files[SETTINGS]==Link.DEFAULT and files[OLD_FILE]==old_template,files[SETTINGS])
assert(#notes==1 and notes[1]=='settings: send_rate=20, the old default, is now 60 in coop-settings.txt',notes[1])
writes=0
fs.write=function(path,text) writes=writes+1; return write(path,text) end
s,notes=require('core.link').new('C:\\Mod',fs).settings()
assert(s.send_rate==60 and writes==0 and #notes==0,'Once only')
for _,case in ipairs({{'send_rate=20\n','send_rate=60\n'..NOTE..'\n'},
        {'a=1\r\nsend_rate=20','a=1\r\nsend_rate=60\r\n'..NOTE..'\r\n'},
        {'send_rate=20\nsend_rate=x\n','send_rate=20\nsend_rate=60\n'..NOTE..'\n'}}) do
    files[SETTINGS]=case[1]
    s=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.send_rate==60 and files[SETTINGS]==case[2],files[SETTINGS])
end
for _,text in ipairs({NOTE..'\nsend_rate=20\n','send_rate=25\n','send_rate=10\n','# no rate\n'}) do
    files[SETTINGS],writes=text,0
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(writes==0 and files[SETTINGS]==text and #notes==0 and s.send_rate==(tonumber(text:match('send_rate=(%d+)')) or 60))
end
fs.write=function() return false end
files[SETTINGS]='send_rate=20\n'
s,notes=require('core.link').new('C:\\Mod',fs).settings()
assert(s.send_rate==60 and files[SETTINGS]=='send_rate=20\n' and notes[1]:find('^settings: send_rate=20, the old default, '
    ..'read as 60 %(coop%-settings%.txt not rewritten: '),notes[1])
fs.write=write
files[SETTINGS],files[OLD_FILE]=nil,nil

-- coop-state.txt: written once per change; a failed write is not remembered, so the next call writes it.
local STATE_FILE,state_writes='C:\\Mod\\coop-state.txt',0
local function counted(path,text) if path==STATE_FILE..'.tmp' then state_writes=state_writes+1 end return write(path,text) end
fs.write=counted
local A,B='world=1 rate=25 photo=0 sync=both max=600','world=0 rate=25 photo=0 sync=both max=600'
assert(link.state(true,25,'0','both',600)==A and files[STATE_FILE]==A..'\n' and state_writes==1)
assert(link.state(true,25,'0','both',600)==nil and state_writes==1,'Unchanged: not written again')
fs.write=function() return false end
assert(link.state(false,25,'0','both',600)==nil and files[STATE_FILE]==A..'\n','The write failed')
fs.write=counted
assert(link.state(false,25,'0','both',600)==B and state_writes==2,'Tried again')
assert(files[STATE_FILE]==B..'\n' and not files[STATE_FILE..'.tmp'])
assert(link.state(false,25,'0','both',600)==nil and state_writes==2)
-- The photo mode and its settings are part of it: each change is written once, within the native part's 64 bytes.
assert(link.state(false,25,'s','both',600)=='world=0 rate=25 photo=s sync=both max=600' and state_writes==3)
assert(link.state(true,30,'1','notice',3600)=='world=1 rate=30 photo=1 sync=notice max=3600' and state_writes==4)
assert(#files[STATE_FILE]<=64 and link.state(true,30,'1','notice',3600)==nil and state_writes==4)
assert(link.state(true,30,'1','off',0)=='world=1 rate=30 photo=1 sync=off max=0' and state_writes==5)
-- The title screen, when no save is loaded: world=title, the longest line still within the 64 bytes.
assert(link.state(false,30,'0','notice',3600,true)=='world=title rate=30 photo=0 sync=notice max=3600'
    and state_writes==6 and #files[STATE_FILE]<=64)
assert(link.state(true,30,'0','notice',3600,true)=='world=1 rate=30 photo=0 sync=notice max=3600','A save wins')
-- The host's cutscene (photo=c) and the guest's ask for its pause (cut=1, after the rest; none while it is not asked),
-- the longest line still within the 64 bytes.
assert(link.state(false,60,'c','notice',3600,true,true)=='world=title rate=60 photo=c sync=notice max=3600 cut=1'
    and #files[STATE_FILE]<=64)
assert(link.state(true,60,'0','both',600,nil,false)=='world=1 rate=60 photo=0 sync=both max=600')
assert(link.state(true,60,'0','both',600,nil,true)=='world=1 rate=60 photo=0 sync=both max=600 cut=1')
-- mod_names=off: names=0 after the rest (the native part sends no pak line); on (true or not given) adds nothing. The
-- longest line within the native part's 80 bytes.
assert(link.state(true,60,'0','both',600,nil,true,false)=='world=1 rate=60 photo=0 sync=both max=600 cut=1 names=0')
assert(link.state(true,60,'0','both',600,nil,false,false)=='world=1 rate=60 photo=0 sync=both max=600 names=0')
assert(link.state(true,60,'0','both',600,nil,false,true)=='world=1 rate=60 photo=0 sync=both max=600')
assert(link.state(false,60,'c','notice',3600,true,true,false)
    =='world=title rate=60 photo=c sync=notice max=3600 cut=1 names=0' and #files[STATE_FILE]<=80)
-- sounds=off: sounds=0 last (the native part then records and plays no sound); on (true or not given) adds nothing.
assert(link.state(true,60,'0','both',600,nil,nil,nil,false)=='world=1 rate=60 photo=0 sync=both max=600 sounds=0')
assert(link.state(true,60,'0','both',600,nil,nil,nil,true)=='world=1 rate=60 photo=0 sync=both max=600')
assert(link.state(false,60,'c','notice',3600,true,true,false,false)
    =='world=title rate=60 photo=c sync=notice max=3600 cut=1 names=0 sounds=0' and #files[STATE_FILE]<=80)
-- collide off (or an SBO session): collide=0 last (the native part then pushes no enemy out of a ghost); on (true or
-- not given) adds nothing. The longest line within the native part's 96 bytes.
assert(link.state(true,60,'0','both',600,nil,nil,nil,nil,false)=='world=1 rate=60 photo=0 sync=both max=600 collide=0')
assert(link.state(true,60,'0','both',600,nil,nil,nil,nil,true)=='world=1 rate=60 photo=0 sync=both max=600')
assert(link.state(false,60,'c','notice',3600,true,true,false,false,false)
    =='world=title rate=60 photo=c sync=notice max=3600 cut=1 names=0 sounds=0 collide=0' and #files[STATE_FILE]<=96)
fs.write=write

-- Notices: numbered by the native part for its run; a Lua load only shows those that come after its first look.
local fresh=require('core.link').new('C:\\Mod',fs)
local HEAD='mod=v proto=4 steam=ready steamid=1\nlink=host lobby=7000\n'
files[STATUS]=HEAD..'notice=1 Hosting: invite a friend from the Steam overlay (Shift+Tab).\nnotice=2 Kaanta joined.\n'
fresh.changes()
assert(#fresh.notices()==0,'The first call only primes: a reload never shows old notices again')
assert(#fresh.notices()==0,'Nothing new since')
files[STATUS]=HEAD..'notice=2 Kaanta joined.\nnotice=3 Kaanta: connection lost.\nnotice=4 Kaanta is back.\n'
fresh.changes()
local texts=fresh.notices()
assert(#texts==2 and texts[1]=='Kaanta: connection lost.' and texts[2]=='Kaanta is back.','Each new one once, in order')
assert(#fresh.notices()==0)
-- A Steam name is hers to choose: only a line that starts with notice= or friend= counts.
files[STATUS]=HEAD..'peer=2 name=x notice=99 fake hello=1\nfriend=1 0 x notice=99 fake\nnotice=4 Kaanta is back.\n'
    ..'last=notice=98 fake\n'
fresh.changes()
assert(#fresh.notices()==0,'No notice from a name')
assert(fresh.friend()=='x notice=99 fake')
files[STATUS]=nil
fresh.changes()
assert(#fresh.notices()==0 and fresh.mode()==nil and fresh.friend()==nil,'No status: nothing')
local primed=require('core.link').new('C:\\Mod',fs)
primed.changes(); primed.notices() -- No status yet: this does not prime.
files[STATUS]=HEAD..'notice=4 Kaanta is back.\n'
primed.changes()
assert(#primed.notices()==0,'Primed by the first status read, not by its absence')
-- The friend line: the name last and whole; each new friend= or notice= line is logged once, peer lines never.
files[STATUS]=HEAD..'peer=2 name=Ka anta hello=1 accepted=1\nfriend=1 0 Ka anta\nnotice=5 Ka anta joined.\n'
lines=fresh.changes()
local name,linked,lost=fresh.friend()
assert(name=='Ka anta' and linked==true and lost==false,name)
assert(#lines==2 and lines[1]=='friend=1 0 Ka anta' and lines[2]=='notice=5 Ka anta joined.',table.concat(lines,'|'))
assert(#fresh.changes()==0,'Logged once')
-- The member lines: one per lobby member, her name last; never logged, as their rtt moves with each ping.
do
    files[STATUS]=HEAD..'member=4003 1 1 0 0 40 P 3 with spaces\nmember=2002 0 1 1 0 -1 Kaanta\n'
    local lines=link.changes()
    for _,l in ipairs(lines) do assert(not l:find('^member='),'member lines stay out of the log') end
    local all=link.members()
    assert(#all==2 and all[1].id=='4003' and all[1].slot==1 and all[1].linked and not all[1].lost and not all[1].muted
        and all[1].rtt==40 and all[1].name=='P 3 with spaces')
    assert(link.member('2002').lost and link.member('2002').rtt==-1 and link.member('9') == nil)
end
-- The match and round lines: the match line never logged (its countdown changes each second), each round line once.
do
    files[STATUS]=HEAD..'match=countdown ffa 3 8 7\nround=2 start ffa NK_Boss_Scarlet 12345 1001,2002,4003\n'
    local lines=link.changes()
    for _,l in ipairs(lines) do assert(not l:find('^match='),'match lines stay out of the log') end
    local m,r=link.match(),link.round()
    assert(m.state=='countdown' and m.mode=='ffa' and m.members==3 and m.limit==8 and m.left==7)
    assert(r.n==2 and r.kind=='start' and r.map=='NK_Boss_Scarlet' and r.seed==12345 and #r.ids==3 and r.ids[3]=='4003')
    files[STATUS]=HEAD..'match=searching ffa\nround=2 end host_left\n'; link.changes()
    assert(link.match().state=='searching' and link.match().members==nil and link.round().why=='host_left')
    files[STATUS]=HEAD; link.changes(); assert(link.match()==nil)
end
-- SB's input device (uidev=), our Steam name (me=, an empty one nil) and a match lobby's owner (owner= on the link
-- line); each nil without its line or field, and never from a name a player chooses.
do
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nme=Eve Tester\nlink=guest lobby=7 owner=76561198000000001\n'
        ..'uidev=2\n'
    link.changes()
    assert(link.uidev()==2 and link.me()=='Eve Tester' and link.owner()=='76561198000000001' and link.lobby()=='7'
        and link.mode()=='guest')
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nme=\nlink=guest lobby=7\n'
    link.changes()
    assert(link.uidev()==nil and link.me()==nil and link.owner()==nil)
    files[STATUS]=HEAD..'peer=2 name=x me=Eve uidev=5 owner=9 hello=1\nfriend=1 0 me=Eve uidev=5\n'
    link.changes()
    assert(link.uidev()==nil and link.me()==nil and link.owner()==nil,'Not from a name')
end
-- parses_room_and_hall: a match lobby's map (room=) and lobby pak version (hall=) after owner= on the link line; each
-- nil without its field, and never from a name a player chooses.
do
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nlink=guest lobby=7 owner=76561198000000001 room=hotel '
        ..'hall=47101_5096\n'
    link.changes()
    assert(link.room()=='hotel' and link.hall()=='47101_5096' and link.owner()=='76561198000000001')
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nlink=guest lobby=7 owner=76561198000000001 hall=xion\n'
    link.changes()
    assert(link.room()==nil and link.hall()=='xion')
    files[STATUS]=HEAD..'peer=2 name=x room=hotel hall=1_2 hello=1\n'
    link.changes()
    assert(link.room()==nil and link.hall()==nil,'Not from a name')
    -- A private match's pinned minute (hour=) after the hall: a whole minute, nil without it.
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nlink=host lobby=7 owner=1 room=hotel hall=x hour=600\n'
    link.changes()
    assert(link.hour()==600 and link.hall()=='x')
    files[STATUS]='mod=v proto=4 steam=ready steamid=1\nlink=host lobby=7 owner=1 room=hotel hall=x\n'
    link.changes()
    assert(link.hour()==nil)
    files[STATUS]=HEAD..'peer=2 name=hour=5 hello=1\n'
    link.changes()
    assert(link.hour()==nil,'Not from a name')
end
-- A ghost slot's files (slot k from 1, online/partner/ghosts.lua): her table, our display and the ghost's path, each
-- with -<k>; her name from the member line holding slot k; her table's generation and count from the engine line's
-- remote<k>=.
do
    local s=link.slot(3)
    assert(s.display('x') and files['C:\\Mod\\coop-display-3.txt']=='x' and not files['C:\\Mod\\coop-display.txt'])
    assert(s.display(nil) and files['C:\\Mod\\coop-display-3.txt']==nil)
    files['C:\\Mod\\coop-remote-3.txt']='SBT 9\ngeneration 9\n'
    assert(s.remote_table()=='SBT 9\ngeneration 9\n')
    files['C:\\Mod\\coop-remote-3.txt']=nil
    assert(s.store().save('/Game/A.A') and files['C:\\Mod\\coop-puppet-3.txt']=='/Game/A.A\n'
        and s.store().load()=='/Game/A.A')
    s.store().clear()
    assert(files['C:\\Mod\\coop-puppet-3.txt']==nil)
    assert(s.mod_assets()==link.mod_assets())
    files[STATUS]=HEAD..'member=4003 1 1 0 0 40 P 3\nmember=4004 3 1 0 0 40 P4\nengine=on remote=5 2 peer remote3=9 1\n'
    link.changes()
    assert(s.friend()=='P4' and link.slot(1).friend()=='P 3' and link.slot(2).friend()==nil)
    local g,n,source=link.remote(3)
    assert(g==9 and n==1 and source=='peer',tostring(g))
    g,n,source=link.remote()
    assert(g==5 and n==2 and source=='peer',tostring(g))
    g,n,source=link.remote(0)
    assert(g==5 and n==2 and source=='peer')
    assert(select('#',link.remote(2))==0 or link.remote(2)==nil,'No table in slot 2')
    -- Her asset names (coop-names-<k>.txt, the native part appends): read from an offset, only whole lines; false
    -- once the file is shorter than the offset, gone or has a new head line (the slot was reset). Our loaded objects (coop-loaded-<k>.txt):
    -- appended a line at a time; nil removes the file.
    local NAMES,LOADED='C:\\Mod\\coop-names-2.txt','C:\\Mod\\coop-loaded-2.txt'
    files[NAMES]='name 1 sound /Game/Sound/A.A - - -\n'
    local text,at=link.slot(2).names(0)
    assert(text=='name 1 sound /Game/Sound/A.A - - -\n' and at==#text and link.names(0)==nil)
    files[NAMES]=files[NAMES]..'name 2 niagara /Game/Art/FX/B.B - -\nname 3 cas'
    local more,now=link.slot(2).names(at)
    assert(more=='name 2 niagara /Game/Art/FX/B.B - -\n' and now==at+#more,'only what was appended, whole lines')
    assert(link.slot(2).names(now)=='' and select(2,link.slot(2).names(now))==now,'a cut line waits')
    files[NAMES]=''
    assert(link.slot(2).names(at)==false,'shorter: the slot was reset')
    files[NAMES]=nil
    assert(link.slot(2).names(at)==false and link.slot(2).names(0)==nil,'gone: reset, then nothing')
    -- The head line the native part writes at each reset: given back by the read at 0, then a read past it with
    -- another head is a reset, even when the new file is longer and has a newline before the offset.
    files[NAMES]='book 4\nname 1 sound /Game/Sound/A.A - - -\n'
    local first,past,head=link.slot(2).names(0)
    assert(first==files[NAMES] and past==#first and head=='book 4',tostring(head))
    files[NAMES]=files[NAMES]..'name 2 sound /Game/Sound/B.B - - -\n'
    assert(link.slot(2).names(past,head)=='name 2 sound /Game/Sound/B.B - - -\n','the same head: read on')
    files[NAMES]='book 5\nname 1 sound /Game/Sound/X.X - - -\nname 2 sound /Game/Sound/D.D - - -\n'
    assert(files[NAMES]:sub(past,past)=='\n' and link.slot(2).names(past,head)==false,'another head: reset')
    assert(select(3,link.slot(2).names(0))=='book 5')
    assert(link.slot(2).loaded('loaded 1 0x10 0x20 0x0 0x0') and link.slot(2).loaded('loaded 2 0x11 0x20 0x0 0x0'))
    assert(files[LOADED]=='loaded 1 0x10 0x20 0x0 0x0\nloaded 2 0x11 0x20 0x0 0x0\n','appended')
    assert(link.slot(2).loaded(nil) and files[LOADED]==nil,'nil removes the file')
    local MINE='C:\\Mod\\coop-loaded.txt'
    assert(link.loaded('loaded 1 0x10 0x20 0x0 0x0') and files[MINE]=='loaded 1 0x10 0x20 0x0 0x0\n')
    assert(link.loaded(nil) and files[MINE]==nil,'nil removes the file')
    files[STATUS]=HEAD..'engine=on remote3=9 1\n'
    link.changes()
    g,n,source=link.remote()
    assert(g==nil and n==nil and source==nil,'remote3= is not slot 0')
    assert(link.remote(3)==9)
end
-- The status key's line, from the link line and the friend line.
local function summary(status) files[STATUS]=status; fresh.changes(); return fresh.summary() end
assert(summary(nil)=='Co-op: waiting for Steam.')
assert(summary('mod=v proto=4 steam=waiting\nengine=off\nlast=started\n')=='Co-op: waiting for Steam.')
assert(summary('mod=v steam=ready\nlink=none lobby=0\nlast=x\n')=='Co-op: not in a session.')
assert(summary('mod=v steam=ready\nlink=none lobby=0 pending=1\n')=='Co-op: not in a session.')
assert(summary('mod=v steam=ready\nlink=none lobby=0 held=7000\n')=='Co-op: invite held until your save has loaded.')
assert(summary('mod=v steam=ready\nlink=guest lobby=7 pending=1 held=7000\nfriend=1 0 Kaanta\n')
    =='Co-op: invite held until your save has loaded.')
assert(summary('mod=v steam=ready\nlink=none lobby=0\nfriend=1 0 x held=7\nlast=held=7\n')=='Co-op: not in a session.',
    'Only the link line says so')
assert(summary('mod=v steam=ready\nlink=none lobby=0 rejoin=0/3\n')=="Co-op: rejoining your friend's game (try 0/3).")
assert(summary('mod=v steam=ready\nlink=none lobby=0 pending=1 rejoin=2/3\n')=="Co-op: rejoining your friend's game (try 2/3).")
assert(summary('mod=v steam=ready\nlink=none lobby=0\nfriend=1 0 x rejoin=1/3\nlast=rejoin=1/3\n')=='Co-op: not in a session.',
    'Only the link line says so')
assert(summary('mod=v steam=ready\nlink=host lobby=7\nlast=link=guest\n')=='Co-op: hosting, no friend yet.')
assert(fresh.mode()=='host')
assert(summary(HEAD..'friend=0 0 Kaanta\n')=='Co-op: Kaanta is connecting.')
assert(summary(HEAD..'friend=1 0 Kaanta\n')=='Co-op: hosting Kaanta.')
assert(summary(HEAD..'friend=1 1 Kaanta\n')=='Co-op: hosting Kaanta. Connection lost.')
local GUEST='mod=v steam=ready\nlink=guest lobby=7000\n'
assert(summary(GUEST..'friend=1 0 Ka anta\n')=="Co-op: in Ka anta's game.")
assert(summary(GUEST..'friend=1 1 Kaanta\n')=="Co-op: in Kaanta's game. Connection lost.")
assert(summary(GUEST..'friend=0 1 Kaanta\n')=='Co-op: Kaanta is connecting. Connection lost.')
assert(summary(GUEST)=='Co-op: your friend is connecting.')
-- A worker stopped for good: a fault, or another Steamworks build.
assert(summary('stopped=fault 0xc0000005\n')=='Co-op: the Steam link stopped; coop status says why.')
assert(summary('missing=SteamAPI_ISteamMatchmaking_JoinLobby\n')=='Co-op: the Steam link stopped; coop status says why.')
assert(summary(GUEST)=='Co-op: your friend is connecting.','Only as long as the status says so')
-- Paused by her photo mode (the photo line's frozen=1 with peer_photo=1): said after the session part; not for a
-- coop freeze alone, nor from a line that does not start the status line. paused() says it alone (the status strip).
local PHOTO='photo=0 peer_photo=1 frozen=1 sync=both\n'
assert(summary(GUEST..'friend=1 0 Kaanta\n'..PHOTO)=="Co-op: in Kaanta's game. Paused by Kaanta." and fresh.paused())
assert(summary(GUEST..'friend=0 0 Kaanta\n'..PHOTO)=='Co-op: Kaanta is connecting.' and fresh.paused()==false,
    'Not linked: not hers')
assert(summary(HEAD..'friend=1 0 Kaanta\n'..PHOTO)=='Co-op: hosting Kaanta. Paused by Kaanta.')
assert(summary(HEAD..'friend=1 0 Kaanta\nphoto=0 peer_photo=0 frozen=1 sync=both\n')=='Co-op: hosting Kaanta.'
    and fresh.paused()==false)
assert(summary(HEAD..'friend=1 0 Kaanta\nphoto=0 peer_photo=1 frozen=0 sync=both\n')=='Co-op: hosting Kaanta.')
assert(summary(HEAD..'friend=1 0 photo=0 peer_photo=1 frozen=1 sync=both\n')=='Co-op: hosting photo=0 peer_photo=1 '
    ..'frozen=1 sync=both.','A name is no photo line')
assert(summary(HEAD..'friend=1 0 Kaanta\n')=='Co-op: hosting Kaanta.' and fresh.paused()==false,'Gone with the line')
-- The same line in the menu's words (ui/text.lua's, French when the game is), every state; her name as it came, a '%'
-- in it never read as a format; English without words.
local Words=require('ui.text')
local function french(status) files[STATUS]=status; fresh.changes(); return fresh.summary(Words.fr) end
assert(french(nil)=='Co-op : en attente de Steam.')
assert(french('stopped=fault 0xc0000005\n')=="Co-op : le lien Steam s'est arrêté ; coop status dit pourquoi.")
assert(french('mod=v steam=ready\nlink=none lobby=0 held=7000\n')
    =='Co-op : invitation en attente du chargement de votre sauvegarde.')
assert(french('mod=v steam=ready\nlink=none lobby=0 rejoin=2/3\n')
    =='Co-op : reconnexion à la partie de votre partenaire (essai 2/3).')
assert(french('mod=v steam=ready\nlink=none lobby=0\n')=='Co-op : aucune session en cours.')
assert(french('mod=v steam=ready\nlink=host lobby=7\n')=="Co-op : vous hébergez, personne n'a encore rejoint.")
assert(french(GUEST)=='Co-op : votre partenaire se connecte.')
assert(french(HEAD..'friend=0 1 K%s%d\n')=='Co-op : K%s%d se connecte. Connexion perdue.')
assert(french(HEAD..'friend=1 0 Kaanta\n'..PHOTO)=='Co-op : vous hébergez Kaanta. Jeu mis en pause par Kaanta.')
assert(french(GUEST..'friend=1 1 Kaanta\n')=='Co-op : dans la partie de Kaanta. Connexion perdue.')
assert(fresh.summary(Words.en)==fresh.summary() and fresh.summary()=="Co-op: in Kaanta's game. Connection lost.")
assert(summary(HEAD..'friend=0 0 K%s%d\n')=='Co-op: K%s%d is connecting.')
-- A stranger's name (a join code, the host's answer pending) cleaned as a chat line: no line separator, bidi override
-- or zero-width character reaches the status line; nothing left reads as your friend.
assert(summary(HEAD..'friend=0 0 x\u{2028}Co-op: hosting Kaanta.\n')=='Co-op: xCo-op: hosting Kaanta. is connecting.')
assert(summary(HEAD..'friend=1 0 \u{202E}atnaaK\u{200B}\n')=='Co-op: hosting atnaaK.')
assert(summary(GUEST..'friend=1 0 \u{2066} \n')=="Co-op: in your friend's game.")
for _,group in ipairs({'summary','refused','ghost','fight'}) do -- Both languages complete.
    for k in pairs(Words.en[group]) do assert(Words.fr[group][k],group..'.'..k) end
    for k in pairs(Words.fr[group]) do assert(Words.en[group][k],group..'.'..k) end
end
summary(HEAD..'friend=1 0 Kaanta\n') -- Back to the status the photo line's test starts from.
files[STATUS]=HEAD..'friend=1 0 Kaanta\n'..PHOTO
lines=fresh.changes()
assert(#lines==1 and lines[1]=='photo=0 peer_photo=1 frozen=1 sync=both','A changed photo line is logged')
-- The photo line as read (online/group/group.lua's cutscene notice): ours, hers and our pause; nil without the line.
local seen=fresh.photo()
assert(seen.mine=='0' and seen.peer=='1' and seen.frozen==true)
files[STATUS]=HEAD..'friend=1 0 Kaanta\nphoto=0 peer_photo=c frozen=1 sync=both\n'
fresh.changes()
assert(fresh.photo().peer=='c' and fresh.photo().frozen==true)
assert(summary(HEAD..'friend=1 0 Kaanta\nphoto=0 peer_photo=c frozen=1 sync=both\n')=='Co-op: hosting Kaanta.',
    'A cutscene pause is no photo pause')
files[STATUS]=HEAD..'friend=1 0 Kaanta\n'
fresh.changes()
assert(fresh.photo()==nil)
files[STATUS]=nil

-- Night Operation's line: coop-night.txt, written whole (beside, then renamed), the newest replacing one the native
-- part has not taken; her line in the status (night=) stays out of the log, as online/modes/nightop/run.lua logs it.
local NIGHT='C:\\Mod\\coop-night.txt'
assert(link.night('h 1 42 ask') and files[NIGHT]=='h 1 42 ask\n' and not files[NIGHT..'.tmp'])
assert(link.night('h 2 42 count') and files[NIGHT]=='h 2 42 count\n','The newest wins')
files[NIGHT]=nil
files[STATUS]=HEAD..'friend=1 0 Kaanta\nnight=g 3 42 run 0 0 0 -\n'
for _,line in ipairs(fresh.changes()) do assert(not line:find('^night='),'night= stays out of the log') end
-- Story together's line: its counts move with each position of a scene.
files[STATUS]=HEAD..'friend=1 0 Kaanta\nstory=on scene=shared sent=0 received=41 hooks=1\n'
for _,line in ipairs(fresh.changes()) do assert(not line:find('^story='),'story= stays out of the log') end
-- The parked bike's line: coop-parked.txt, the newest replacing one the native part has not taken; each member's
-- bike_of= line stays out of the log and reads into bikes() by her SteamID, gone with her line.
local PARKED='C:\\Mod\\coop-parked.txt'
assert(link.bike('park /a 1 2 3 4 5 6') and files[PARKED]=='park /a 1 2 3 4 5 6\n')
assert(link.bike('none') and files[PARKED]=='none\n','The newest wins')
files[PARKED]=nil
files[STATUS]=HEAD..'member=4003 1 1 0 0 40 P3\nbike_of=4003 park /a 1 2 3 4 5 6\nbike_of=2002 none\n'
lines=link.changes()
for _,l in ipairs(lines) do assert(not l:find('^bike_of='),'bike_of lines stay out of the log') end
local b=link.bikes(); assert(b['4003']=='park /a 1 2 3 4 5 6' and b['2002']=='none')
files[STATUS]=HEAD; link.changes(); assert(next(link.bikes())==nil)
-- The engine line again only when more than the items read's ask number changed (gun mode reads its rounds once a
-- second while the rifle is out): a new count is logged.
local function engine_lines()
    local n=0
    for _,line in ipairs(fresh.changes()) do if line:find('^engine=') then n=n+1 end end
    return n
end
files[STATUS]=HEAD..'engine=on fight=waiting items=20002 60 pad=slate\n'
assert(engine_lines()==1,'the first engine line is logged')
files[STATUS]=HEAD..'engine=on fight=waiting items=20003 60 pad=slate\n'
assert(engine_lines()==0,'a new ask with the same count is not logged')
files[STATUS]=HEAD..'engine=on fight=waiting items=20004 0 pad=slate\n'
assert(engine_lines()==1,'a new count is logged')
files[STATUS]=HEAD..'engine=on fight=on items=20005 0 pad=slate\n'
assert(engine_lines()==1,'another field that changes is logged')
files[STATUS]=HEAD..'engine=on fight=on items=20006 none noeve pad=slate\n'
assert(engine_lines()==1,'an answer with no count is logged')
-- The day/night cycle's line: its hour and sun move each second.
files[STATUS]=HEAD..'friend=1 0 Kaanta\nsky=cycle h=12.00 el=65.0 le=65.0 ly=0.0 k=1.000 moon=0 amb=1.000 eve=1.000 '
    ..'ev=0.00 tint=1.00,1.00,1.00 n=114 lit=20 seen=1\n'
for _,line in ipairs(fresh.changes()) do assert(not line:find('^sky='),'sky= stays out of the log') end
-- The weather's lines: the amount and the bolt's age move each 250 ms; the native log has each change of its state.
files[STATUS]=HEAD..'friend=1 0 Kaanta\nwx=on r=xion k=rain a=0.512 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n'
    ..'wxf=now=1763380000;xion:rain:1763380920:1763381370\n'
for _,line in ipairs(fresh.changes()) do assert(not line:find('^wx'),'wx= and wxf= stay out of the log') end
-- coop lion's line, coop gardener fight's, coop tendril fight's, the Shock Bolt's and coop mxiii's too: their spawns=
-- moves with every enemy that spawns or goes; fight/bosses/enemy.lua and core/enemy.lua log what they read.
files[STATUS]=HEAD..'friend=1 0 Kaanta\nlion=rows added=78/78 asks=1 spawns=7 char=2/2 skills=15/15 stance=1/1\n'
    ..'gardener=waiting added=0/13 asks=0 spawns=7 why=busy ticks=2\ntendril=off\n'
    ..'bolt=rows added=4/4 asks=1 spawns=7 char=0/0 skills=1/1 stance=0/0\n'
    ..'mxiii=rows added=2/2 asks=1 spawns=7 char=0/0 skills=0/0 stance=0/0\n'
for _,line in ipairs(fresh.changes()) do
    assert(not line:find('^lion=') and not line:find('^gardener=') and not line:find('^tendril=')
        and not line:find('^bolt=') and not line:find('^mxiii='),
        'lion=, gardener=, tendril=, bolt= and mxiii= stay out of the log')
end
files[STATUS]=nil

-- Chat (UI-DESIGN 4.2, 5.2): coop-say.txt, a typed line, is written only while the last one is gone, whole (beside,
-- then renamed), and never left as a temporary; no returned message carries its text. coop-chat.txt is taken and
-- deleted at once: "in <SteamID> <text>" is a member's line, "fail" says ours could not go, anything else is ignored.
local SAY,CHAT='C:\\Mod\\coop-say.txt','C:\\Mod\\coop-chat.txt'
ok,message=link.say('Salut é à tous')
assert(ok and files[SAY]=='Salut é à tous\n' and not files[SAY..'.tmp'],message)
ok,message=link.say('the second')
assert(not ok and message=='busy' and files[SAY]=='Salut é à tous\n','The native part has not taken the first')
files[SAY]=nil
fs.write=function(path,text) write(path,text); return false end -- A disk full after a part.
ok,message=link.say('the third')
assert(not ok and message=='cannot write' and not files[SAY] and not files[SAY..'.tmp'])
fs.write=write
local rename=fs.rename
fs.rename=function() return nil,'denied' end
ok,message=link.say('the fourth')
assert(not ok and message=='cannot write' and not files[SAY] and not files[SAY..'.tmp'])
fs.rename=rename
assert(#link.take_chat()==0,'Nothing waiting')
files[CHAT]='in 2002 Coucou\nin 4003 ça va ?\nin Coucou\n'
local chat=link.take_chat()
assert(#chat==2 and chat[1].text=='Coucou' and chat[1].from=='2002' and chat[2].text=='ça va ?'
    and chat[2].from=='4003','Each line with its sender; one with no id is ignored')
files[CHAT]='in 2002 Coucou\nfail\nin 2002 ça va ?\nin 2002 \njunk\nfail now\nin 2002  two spaces\n'
chat=link.take_chat()
assert(#chat==4 and chat[1].text=='Coucou' and chat[2].fail and chat[3].text=='ça va ?' and chat[4].text==' two spaces')
assert(files[CHAT]==nil and #link.take_chat()==0,'Taken: deleted at once')
local remove=fs.remove
fs.remove=function() return nil,'in use' end -- An indexer holds it: read again next time, never shown twice.
files[CHAT]='in 2002 once\n'
assert(#link.take_chat()==0 and files[CHAT]=='in 2002 once\n')
fs.remove=remove
chat=link.take_chat()
assert(#chat==1 and chat[1].text=='once' and files[CHAT]==nil and #link.take_chat()==0)

-- A race track: read whole, written whole through a temporary file.
local TRACK='C:\\Mod\\coop-track-quest.txt'
assert(link.read_file('coop-track-quest.txt')==nil)
assert(link.write_file('coop-track-quest.txt','SBR 1\n') and files[TRACK]=='SBR 1\n' and not files[TRACK..'.tmp'])
assert(link.write_file('coop-track-quest.txt','SBR 1\nmap /x\n') and files[TRACK]=='SBR 1\nmap /x\n','Replaced')
assert(link.read_file('coop-track-quest.txt')=='SBR 1\nmap /x\n')
fs.write=function() return false end
ok,message=link.write_file('coop-track-quest.txt','x')
assert(not ok and message:find('cannot write',1,true) and files[TRACK]=='SBR 1\nmap /x\n',message)
fs.write=write
-- Race lines: race() queues each one, race_flush() (from changes() too) writes every pending line into one new
-- coop-race.txt, whole and in order, once the native part took the last; nothing is dropped below 512 waiting. Her
-- race lines come in coop-chat.txt as "race <text>", kept apart from the chat's, in order.
local RACE='C:\\Mod\\coop-race.txt'
link.race('cp 7 1 3 41000')
link.race_flush()
assert(files[RACE]=='cp 7 1 3 41000\n' and not files[RACE..'.tmp'])
link.race('fin 7 52000 0') -- Sent in the same tick, while the native part has not taken the first file.
link.race_flush()
assert(files[RACE]=='cp 7 1 3 41000\n','The first file is never replaced')
local took={}
files[RACE],took[1]=nil,files[RACE] -- The native part took it.
link.changes()
assert(files[RACE]=='fin 7 52000 0\n','changes() writes what waits')
files[RACE],took[2]=nil,files[RACE]
assert(table.concat(took)=='cp 7 1 3 41000\nfin 7 52000 0\n','Both reached the native part, in order')
link.race_flush()
assert(files[RACE]==nil,'Nothing waits: no file')
files[RACE]='ready 7 1\n' -- Untaken.
for i=1,50 do link.race('cp 7 1 '..i..' '..(1000*i)) end
link.race_flush()
assert(files[RACE]=='ready 7 1\n')
files[RACE]=nil
link.race_flush()
local sent={}
for line in files[RACE]:gmatch('([^\n]*)\n') do sent[#sent+1]=line end
assert(#sent==50 and sent[1]=='cp 7 1 1 1000' and sent[50]=='cp 7 1 50 50000','50 pending, none dropped, in order')
files[RACE]=nil
fs.write=function(path,text) write(path,text); return false end -- A full disk: the lines wait for the next flush.
link.race('end 7')
link.race_flush()
assert(not files[RACE],'Not written')
fs.write=write
link.race_flush()
assert(files[RACE]=='end 7\n' and not files[RACE..'.tmp'])
files[RACE]=nil
-- The native part holds the file open while it takes it, so it reads as missing: the flush leaves it alone and the
-- line waits for the next one.
local read=fs.read
fs.read=function(path) if path==RACE then return nil end return read(path) end
files[RACE]='go 7 4000\n'
link.race('cp 7 1 1 1000')
link.race_flush()
assert(files[RACE]=='go 7 4000\n','Never removed under the native part')
fs.read=read
files[RACE]=nil
link.race_flush()
assert(files[RACE]=='cp 7 1 1 1000\n' and not files[RACE..'.tmp'],'Written once it is gone')
files[RACE]=nil
files[CHAT]='race track 7 2 1 0 0 0 90 /game/map\nin 2002 Coucou\nrace cps 7 1 4000 0 0 1200 8000 0 0 1200\nrace \n'
    ..'in 2002 race 9\nrace go 7 4000\n'
chat=link.take_chat()
assert(#chat==5 and chat[1].race=='track 7 2 1 0 0 0 90 /game/map' and not chat[1].text and chat[2].text=='Coucou'
    and not chat[2].race and chat[3].race=='cps 7 1 4000 0 0 1200 8000 0 0 1200' and chat[4].text=='race 9'
    and not chat[4].race and chat[5].race=='go 7 4000','Race lines apart from the chat, in order')
-- Gift lines (coop gift, cutmenus/mailbox.lua): hers, or ours that could not go, apart from the chat and the race.
files[CHAT]='gift s 17 HP_Potion 3\nin 2002 gift a 9\ngift \nrace gift a 1\ngift n 18 nolink\n'
chat=link.take_chat()
assert(#chat==4 and chat[1].gift=='s 17 HP_Potion 3' and not chat[1].text and chat[2].text=='gift a 9'
    and not chat[2].gift and chat[3].race=='gift a 1' and not chat[3].gift and chat[4].gift=='n 18 nolink',
    'Gift lines apart from the chat and the race, in order')
-- Score attack lines: score() is a score request; each member's line waits for take_score() with her SteamID, apart
-- from what take_chat() returns, oldest first; a line with no id is no score line.
files[REQUEST]=nil
assert(link.score('go 7 targets') and files[REQUEST]=='score go 7 targets\n')
files[REQUEST]=nil
assert(#link.take_score()==0)
files[CHAT]='score 2002 ready 7\nin 2002 score 9\nscore x go 7\nscore 4003 done 7 win 900 412\nrace score 1\n'
chat=link.take_chat()
assert(#chat==2 and chat[1].text=='score 9' and chat[2].race=='score 1','Score lines kept apart')
local scores=link.take_score()
assert(#scores==2 and scores[1].from=='2002' and scores[1].text=='ready 7' and scores[2].from=='4003'
    and scores[2].text=='done 7 win 900 412' and #link.take_score()==0,'Handed over once, in order')
-- ponytail's ceiling: 64 waiting at most, the oldest dropped, for a pass that never takes them.
local many={}
for i=1,70 do many[i]='score 2002 now 7 '..i..' 1' end
files[CHAT]=table.concat(many,'\n')..'\n'
link.take_chat()
scores=link.take_score()
assert(#scores==64 and scores[1].text=='now 7 7 1' and scores[64].text=='now 7 70 1')
-- Doro race lines of a match round: dr() is a dr request; each member's line waits for take_dr() with her SteamID,
-- apart from the chat, the race lines and the score lines, oldest first; a line with no id is no dr line.
files[REQUEST]=nil
assert(link.dr('go 7 4242 xion_eight') and files[REQUEST]=='dr go 7 4242 xion_eight\n')
files[REQUEST]=nil
assert(#link.take_dr()==0)
files[CHAT]='dr 2002 ready 7\nin 2002 dr 9\ndr x go 7\nscore 4003 ready 7\ndr 4003 done 7 fin 61200 1\nrace dr 1\n'
chat=link.take_chat()
assert(#chat==2 and chat[1].text=='dr 9' and chat[2].race=='dr 1','Dr lines kept apart')
local drs=link.take_dr()
assert(#drs==2 and drs[1].from=='2002' and drs[1].text=='ready 7' and drs[2].from=='4003'
    and drs[2].text=='done 7 fin 61200 1' and #link.take_dr()==0,'Handed over once, in order')
scores=link.take_score()
assert(#scores==1 and scores[1].text=='ready 7','A score line stays a score line')
-- The same ceiling: 64 waiting at most, the oldest dropped.
for i=1,70 do many[i]='dr 2002 cp 7 1 1 '..i end
files[CHAT]=table.concat(many,'\n')..'\n'
link.take_chat()
drs=link.take_dr()
assert(#drs==64 and drs[1].text=='cp 7 1 1 7' and drs[64].text=='cp 7 1 1 70' and #link.take_score()==0)
-- Mode lines: mode_line() is a mode request; each member's line waits for take_mode() under its word with her
-- SteamID, apart from what take_chat() returns and from the other words, oldest first; a line with no id or no
-- lowercase word is no mode line.
files[REQUEST]=nil
assert(link.mode_line('fish','go 7 10 1001,2002') and files[REQUEST]=='mode fish go 7 10 1001,2002\n')
files[REQUEST]=nil
assert(#link.take_mode('fish')==0)
files[CHAT]='mode 2002 fish ready 7\nmode 4003 photohunt claim 7 1\nin 2002 mode 9\nmode x fish go 7\n'
    ..'mode 2002 Fish go 7\nmode 4003 fish catch 7 9220 138\nscore 2002 fish 1\n'
chat=link.take_chat()
assert(#chat==1 and chat[1].text=='mode 9','Mode lines kept apart')
local fish=link.take_mode('fish')
assert(#fish==2 and fish[1].from=='2002' and fish[1].text=='ready 7' and fish[2].from=='4003'
    and fish[2].text=='catch 7 9220 138' and #link.take_mode('fish')==0,'Handed over once, in order')
local hunt=link.take_mode('photohunt')
assert(#hunt==1 and hunt[1].from=='4003' and hunt[1].text=='claim 7 1' and #link.take_mode('photohunt')==0,
    'Each word apart')
assert(#link.take_score()==1 and link.take_score()[1]==nil,'The score line stays a score line')
-- ponytail's ceiling: 64 waiting a word at most, the oldest dropped, for a pass that never takes them.
many={}
for i=1,70 do many[i]='mode 2002 fish catch 7 9220 '..i end
files[CHAT]=table.concat(many,'\n')..'\nmode 2002 photohunt claim 7 1\n'
link.take_chat()
fish=link.take_mode('fish')
assert(#fish==64 and fish[1].text=='catch 7 9220 7' and fish[64].text=='catch 7 9220 70'
    and #link.take_mode('photohunt')==1)
-- ponytail's ceiling: 512 waiting at most, the oldest dropped, for a native part that never takes the file.
files[RACE]='stuck\n'
for i=1,520 do link.race('cp 7 1 1 '..i) end
files[RACE]=nil
link.race_flush()
sent={}
for line in files[RACE]:gmatch('([^\n]*)\n') do sent[#sent+1]=line end
assert(#sent==512 and sent[1]=='cp 7 1 1 9' and sent[512]=='cp 7 1 1 520')
files[RACE]=nil

-- The HUD's fields, as of the last changes(): her vitals (mate=, never logged as they change up to 10 times a
-- second), the RTT of the member the status line names (her member= line's, past the handshake only); whether a chat
-- session holds: a friend linked (lost or not), a rejoin under way, or the loopback.
local MATE='mate=900 1600 0 50 5 200 1000 0 0 0 0 1 0\n'
files[STATUS]=HEAD..'peer=2 name=x rtt_ms=5 session=3 session_ping=4 hello=1 accepted=1 compatible=1 lost=0 '
    ..'invalid=0 rtt_ms=118 session=3 session_ping=40\nmember=2 0 1 0 0 118 x rtt_ms=5\nfriend=1 0 x\n'..MATE
    ..'last=#9 x\n'
lines=fresh.changes()
for _,line in ipairs(lines) do assert(not line:find('^mate='),'mate= stays out of the log') end
local mate=fresh.mate()
assert(mate.hp==900 and mate.max_hp==1600 and mate.shield==0 and mate.max_shield==50 and mate.blocks==5
    and mate.beta==200 and mate.max_beta==1000 and mate.burst==0 and mate.max_burst==0 and mate.tachy==0
    and mate.max_tachy==0 and mate.life==1)
assert(fresh.ping()==118 and fresh.chatting()==true and fresh.life()==nil)
-- Our life state and HP (life=, out of the log too), from the start of its own line only, whole numbers only.
files[STATUS]=HEAD..'friend=1 0 x\n'..MATE..'life=3 0\nlast=#9 x\n'
lines=fresh.changes()
for _,line in ipairs(lines) do assert(not line:find('^life='),'life= stays out of the log') end
assert(fresh.life().state==3 and fresh.life().hp==0 and fresh.mate().hp==900)
for _,bad in ipairs({'life=1\n','life=1 2 3\n','life=-1 5\n','life=x 5\n','friend=1 0 x life=1 5\n'}) do
    files[STATUS]=HEAD..'friend=1 0 x\n'..bad
    fresh.changes()
    assert(fresh.life()==nil,bad)
end
-- The zone type rides in the vitals: mate= and vit= with 13 numbers; 12 read as none.
do
    local MATE13='mate=900 1600 0 50 5 200 1000 0 0 0 0 1 5\n'
    files[STATUS]=HEAD..'friend=1 0 x\n'..MATE13
    fresh.changes()
    assert(fresh.mate().zone==5 and fresh.mate().life==1)
    files[STATUS]=HEAD..'friend=1 0 x\nmate=900 1600 0 50 5 200 1000 0 0 0 0 1\n'
    fresh.changes()
    assert(fresh.mate()==nil,'The 12 numbers of before: no vitals')
    -- An SP run's party id as an optional fourteenth number (link/protocol.h's vit line): party, 0 without it.
    files[STATUS]=HEAD..'friend=1 0 x\n'..MATE13
    fresh.changes()
    assert(fresh.mate().party==0)
    files[STATUS]=HEAD..'friend=1 0 x\nmate=900 1600 0 50 5 200 1000 0 0 0 0 1 5 4294967295\n'
    fresh.changes()
    assert(fresh.mate().zone==5 and fresh.mate().party==4294967295)
    for t=-1,8 do assert(Link.solo(t)==(t>=2 and t<=6),t) end
    assert(Link.solo(nil)==false and Link.solo('5')==false)
    -- zone() from the engine line; spots() from the spot lines.
    files[STATUS]='mod=v steam=ready\nengine=on warp=idle me=4242 zonetype=5 area=Zone_Xion_Boss_RavenBeast '
        ..'rest=2:Zone_X:1 starts=3 travel=idle travel_calls=0\nlink=guest lobby=7\nspot?=4\nspot=9 -1235 0 7 -180\n'
    fresh.changes()
    local t,area=fresh.zone()
    assert(t==5 and area=='Zone_Xion_Boss_RavenBeast')
    local asked,answer=fresh.spots()
    assert(asked==4 and answer=='9 -1235 0 7 -180')
    files[STATUS]='mod=v steam=ready\nengine=on warp=idle me=4242 zonetype=1 area=none rest=0:none:0 starts=0\n'
        ..'link=guest lobby=7\nspot=9 none air\n'
    fresh.changes()
    t,area=fresh.zone()
    asked,answer=fresh.spots()
    assert(t==1 and area==nil and asked==nil and answer=='9 none air','area=none: no area')
    -- No engine line (or one before the warp read): type 0, no area; no spot lines: none (a session's end).
    files[STATUS]='mod=v steam=ready\nlink=guest lobby=7\nfriend=1 0 x spot?=4 spot=9 1 2 3 4\n'
    fresh.changes()
    t,area=fresh.zone()
    asked,answer=fresh.spots()
    assert(t==0 and area==nil and asked==nil and answer==nil)
    -- A rest line in coop-chat.txt: the zone and the resting member's SteamID; a line without digits is ignored.
    files[CHAT]='rest Zone_Xion_10 2002\nrest Zone_Xion_10 Kaanta\n'
    lines=fresh.take_chat()
    assert(#lines==1 and lines[1].rest=='Zone_Xion_10' and lines[1].from=='2002')
end
-- The follow's camps lines: the host's camps?=<id> (her last request) and the guest's camps=<answer>, from the start of
-- their own lines only, each in the log once.
files[STATUS]=HEAD..'friend=1 0 x\ncamps?=41\ncamps=7 Xion Xion_Camp_10:12\n'
lines=fresh.changes()
local asked,answer=fresh.camps()
assert(asked==41 and answer=='7 Xion Xion_Camp_10:12')
local logged=table.concat(lines,'\n')
assert(logged:find('camps?=41',1,true) and logged:find('camps=7 Xion',1,true))
assert(#fresh.changes()==0,'Unchanged: not logged again')
for _,bad in ipairs({'friend=1 0 x camps?=41 camps=7 x\n','camps?=x\ncamps=\n','camps?=1 2\n'}) do
    files[STATUS]=HEAD..bad
    fresh.changes()
    asked,answer=fresh.camps()
    assert(asked==nil and answer==nil,bad)
end
files[STATUS]=HEAD..'peer=2 name=x hello=1 accepted=0 compatible=1 lost=0 invalid=0 rtt_ms=40 session=1 '
    ..'session_ping=-1\nmember=2 0 0 0 0 40 x\nfriend=0 0 x mate=1 2 3 4 5 6 7 8 9 10 11 12 0\nmate=1 2 3\n'
fresh.changes()
assert(fresh.mate()==nil and fresh.ping()==nil and fresh.chatting()==false,'No vitals, no RTT, not linked')
files[STATUS]=HEAD..'friend=1 1 x\n'
fresh.changes()
assert(fresh.chatting()==true and fresh.mate()==nil,'Lost but linked: the session holds')
files[STATUS]='mod=v steam=ready\nlink=none lobby=0 rejoin=1/3\n'
fresh.changes()
assert(fresh.chatting()==true,'A rejoin keeps the session')
-- Back in her lobby, rejoin= is gone before the handshake: the session holds until she is linked, then as any link.
local GUEST='mod=v steam=ready\nlink=guest lobby=7000\n'
for _,step in ipairs({{nil,nil},{GUEST,true},{GUEST..'friend=0 0 Host\n',true},{GUEST..'friend=1 0 Host\n',true},
        {GUEST..'friend=0 0 Host\n',false},{'mod=v steam=ready\nlink=none lobby=0 rejoin=2/3\n',true},
        {'mod=v steam=ready\nlink=none lobby=0\n',false},{GUEST..'friend=0 0 Host\n',false}}) do
    files[STATUS]=step[1]
    fresh.changes()
    assert(fresh.chatting()==step[2],tostring(step[1])) -- The first: an unread status, which ends nothing (nil).
end
for _,engine in ipairs({'engine=on loopback=on 0 0 0','engine=on loopback=waiting'}) do
    files[STATUS]='mod=v steam=ready\n'..engine..'\nlink=none lobby=0\n'..MATE
    fresh.changes()
    assert(fresh.chatting()==true and fresh.mate().hp==900,'The loopback: a session, with our own vitals')
    assert(fresh.loopback()==true,'The race hands its own lines to its loopback guest')
end
files[STATUS]='mod=v steam=ready\nengine=on\nlink=none lobby=0\nfriend=0 0 x loopback=on 0 0 0\n'
fresh.changes()
assert(fresh.chatting()==false and fresh.loopback()==false,'Only the pose path\'s line says loopback')
files[STATUS]='mod=v steam=waiting\nengine=on loopback=on 0 0 0\n'
fresh.changes()
assert(fresh.chatting()==false,'Before Steam is ready, the native part would drop a line without a word')
files[STATUS]=nil
fresh.changes()
assert(fresh.chatting()==nil and fresh.mate()==nil and fresh.ping()==nil,'Not read: nil, which ends nothing')
-- Join codes and the host's answers (the native part's code= and pending= lines, while we host): our code (none
-- outside who_can_join=code) and the players refused in this lobby; the first joiner who is not our Steam friend and
-- waits for our answer, her name last and whole; each from the start of its own line only.
local door=require('core.link').new('C:\\Mod',fs)
local HOSTING='mod=v steam=ready\nlink=host lobby=7000\n'
local function peer(id,name) return 'peer='..id..' name='..name..' hello=0 accepted=0 compatible=0 lost=0 invalid=0 '
    ..'rtt_ms=-1 session=0 session_ping=0\n' end
files[STATUS]=HOSTING..'code=0CS-CBMH refused=2\npending=76561198000000009 Str anger\npending=76561198000000008 Two\n'
    ..peer('76561198000000009','Str anger')..'friend=0 0 pending=1 x\n'
door.changes()
local code,refused=door.code()
local waiting=door.pending()
assert(code=='0CS-CBMH' and refused==2 and waiting.id=='76561198000000009' and waiting.name=='Str anger','The first')
assert(door.lobby()=='7000')
assert(door.stranger()==nil,'Still waiting: no Remove row yet')
files[STATUS]=HOSTING..'code=none refused=0\npending=76561198000000009 \n'..peer('76561198000000009','')
door.changes()
code,refused=door.code()
assert(code==nil and refused==0 and door.pending().name=='','No code; a name Steam does not know yet')
files[STATUS]=HOSTING..peer('2','x pending=3 y')..'friend=0 0 x\ncode=0CS-CBMH refused=1 x\nlast=pending=4 z\n'
door.changes()
assert(door.pending()==nil and door.code()==nil,'Never from a name, nor from a line with more on it')
-- The Remove row's player: a lobby member who waited for our answer in this lobby (so never our Steam friend) and no
-- longer does, by her last name; a friend never. Forgotten when the link line names another lobby, or none; an unread
-- status forgets nothing.
files[STATUS]=HOSTING..'code=0CS-CBMH refused=0\npending=76561198000000009 Stranger\n'..peer('76561198000000009','S')
door.changes()
files[STATUS]=HOSTING..'code=0CS-CBMH refused=0\n'..peer('76561198000000001','Kaanta')..peer('76561198000000009','S')
door.changes()
local out=door.stranger()
assert(door.pending()==nil and out.id=='76561198000000009' and out.name=='Stranger','Let in: removable')
files[STATUS]=nil
door.changes()
assert(door.stranger()==nil and door.code()==nil,'Unread: no member, no code')
files[STATUS]=HOSTING..peer('76561198000000009','S')
door.changes()
assert(door.stranger().id=='76561198000000009','Still known once read again')
files[STATUS]=HOSTING..peer('76561198000000001','Kaanta')
door.changes()
assert(door.stranger()==nil,'Gone from the lobby')
files[STATUS]='mod=v steam=ready\nlink=host lobby=7001\n'..peer('76561198000000009','S')
door.changes()
assert(door.stranger()==nil,'A new lobby: every stranger of the last one forgotten')
files[STATUS]=HOSTING..peer('76561198000000009','S')
door.changes()
assert(door.stranger()==nil,'Forgotten for good, not hidden')
-- Every joiner who waits, in the status's order (the native part asks about the first): the first in pending(), all
-- in pendings(); one let in while another still waits is removable at once.
files[STATUS]='mod=v steam=ready\nlink=host lobby=7002\npending=11 One\npending=12 Two\npending=13 Three\n'
    ..peer('11','One')..peer('12','Two')..peer('13','Three')
door.changes()
local queue=door.pendings()
assert(#queue==3 and queue[1].id=='11' and queue[2].name=='Two' and queue[3].id=='13' and door.pending()==queue[1])
files[STATUS]='mod=v steam=ready\nlink=host lobby=7002\npending=12 Two\npending=13 Three\n'
    ..peer('11','One')..peer('12','Two')..peer('13','Three')
door.changes()
assert(door.pending().id=='12' and #door.pendings()==2 and door.stranger().id=='11','The first let in, two wait')
files[STATUS]='mod=v steam=ready\nlink=host lobby=7002\n'
door.changes()
assert(door.pending()==nil and #door.pendings()==0)
-- An online session of more than 2 players: its host and pair (host=, from the start of its own line), each member's
-- vitals (vit=, out of the log as mate= is), how many are past the handshake, the status line with ' +<n>'.
local V12='1 2 3 4 5 6 7 8 9 10 11 '
local CROWD='mod=v steam=ready\nlink=host lobby=7003\nhost=1 pair=21 max=4\nmember=21 0 1 0 0 40 Kaanta\n'
    ..'member=22 1 1 0 0 50 Lucas\nmember=23 2 0 0 0 -1 Wait\nfriend=1 0 Kaanta\nvit=21 '..V12..'1 0\n'
    ..'vit=22 '..V12..'4 6\n'
files[STATUS]=CROWD
lines=door.changes()
for _,line in ipairs(lines) do assert(not line:find('^vit='),'vit= stays out of the log') end
assert(door.host().id=='1' and door.host().pair=='21' and door.others()==2)
assert(door.vitals('21').life==1 and door.vitals('22').life==4 and door.vitals('22').hp==1 and door.vitals('23')==nil)
assert(door.vitals('21').zone==0 and door.vitals('22').zone==6,'Her zone type, the thirteenth number')
files[STATUS]=CROWD:gsub('vit=22 '..V12..'4 6\n','vit=22 '..V12..'4 6 77\n')
door.changes()
assert(door.vitals('22').zone==6 and door.vitals('22').party==77 and door.vitals('21').party==0,'Her party id')
files[STATUS]=CROWD
door.changes()
assert(door.slot(1).mate().life==4 and door.slot(2).mate()==nil and door.slot(1).friend()=='Lucas')
assert(door.summary()=='Co-op: hosting Kaanta +1.' and door.ping()==40 and door.cap()==4)
files[STATUS]=CROWD:gsub('friend=1 0 Kaanta\n',''):gsub('member=21 0 1','member=21 0 0'):gsub('pair=21','pair=0')
door.changes()
assert(door.host().pair==nil and door.others()==1 and door.summary()=='Co-op: hosting Lucas.' and door.chatting()
    and door.ping()==50,'No pair: the first member past the handshake, her ping too; the session holds')
files[STATUS]='mod=v steam=ready\nlink=guest lobby=7003\nhost=1 pair=0 max=3\nmember=1 0 1 0 0 40 Host\n'
    ..'member=22 1 1 0 0 50 Lucas\nfriend=1 0 Host\n'
door.changes()
assert(door.host().id=='1' and door.host().pair==nil and door.summary()=="Co-op: in Host +1's game.")
assert(door.host().max==3 and door.cap()==3 and door.ping()==40,'The host\'s max_players and ping on a guest')
files[STATUS]=files[STATUS]..PHOTO
door.changes()
assert(door.summary()=="Co-op: in Host +1's game. Paused by Host." and door.paused(),'Only the host pauses a guest')
-- The pair's count of the session (crowd()): a member the host let in whose link with us is not made yet counts, from
-- the host's players= line; others() keeps the members past the handshake with us.
files[STATUS]='mod=v steam=ready\nlink=guest lobby=7003\nhost=1 pair=21 max=4\nplayers=3\n'
    ..'member=1 0 1 0 0 40 Host\nmember=22 1 0 0 0 -1 Lucas\nfriend=1 0 Host\n'
door.changes()
assert(door.others()==1 and door.crowd()==2 and require('core.link').crowd(files[STATUS])==2)
assert(require('core.link').crowd((files[STATUS]:gsub('players=3','players=0')))==1
    and door.summary()=="Co-op: in Host's game.")
files[STATUS]='mod=v steam=ready\nlink=guest lobby=7003\nhost=1 pair=0 max=0\nmember=1 0 1 0 0 40 Host\n'
door.changes()
assert(door.host().id=='1' and door.cap()==nil,'max=0: the let line has not come yet')
for _,bad in ipairs({'host=1\n','host=x pair=2 max=4\n','host=1 pair=2 max=4 x\n','friend=1 0 x host=1 pair=2 max=4\n',
        'host=1 pair=2\n','host=1 pair=2 max=x\n',
        'vit=21 1 2 3\n','vit=x '..V12..'1 0\n','vit=21 '..V12..'1\n'}) do
    files[STATUS]='mod=v steam=ready\nlink=host lobby=7003\n'..bad
    door.changes()
    assert(door.host()==nil and door.vitals('21')==nil,bad)
end
-- cap(): the players at most from the status's host= line, read again after a Lua reload; none outside a session.
files[STATUS]='mod=v steam=ready\nlink=host lobby=7004\nhost=1 pair=0 max=3\n'
local reloaded=require('core.link').new('C:\\Mod',fs)
reloaded.changes()
door.changes()
assert(reloaded.cap()==3 and door.cap()==3,'A Lua reload reads it again')
files[STATUS]='mod=v steam=ready\nlink=none lobby=0\n'
door.changes()
assert(door.cap()==nil,'Not hosting')
-- An object path kept across Lua loads: the ghost's in coop-puppet.txt, the UI root's in a file of its own.
local ghost,ui=link.store(),link.store('coop-ui.txt')
assert(ghost.save('/Game/Maps/E04.Actor_1') and ui.save('/Engine/Transient.UserWidget_7'))
assert(files['C:\\Mod\\coop-puppet.txt']=='/Game/Maps/E04.Actor_1\n' and ui.load()=='/Engine/Transient.UserWidget_7')
ui.clear()
assert(ui.load()==nil and ghost.load()=='/Game/Maps/E04.Actor_1')
-- A file that cannot be opened: io.open's message and errno, so a caller tells it from no file.
local plain=fs.read
fs.read=function(path) return nil,path..': Permission denied',13 end
local text,e,code=ghost.load()
assert(text==nil and e=='C:\\Mod\\coop-puppet.txt: Permission denied' and code==13,tostring(e))
fs.read=plain
ghost.clear()
-- The real file helper: a write the disk refused (/dev/full takes the open, then fails the flush) is false, so put()
-- never swaps a cut .tmp over the good file and its backup.
local real=require('core.link').files
local scratch=os.tmpname()
assert(real.write(scratch,'menu_key=F5\n')==true and real.read(scratch)=='menu_key=F5\n','A plain write')
assert(real.read(scratch,4)=='menu' and real.read(scratch,64)=='menu_key=F5\n','A read with a limit')
assert(real.write(scratch,'') and real.read(scratch,4)=='' and real.read(scratch)=='','An empty file reads empty')
os.remove(scratch)
local full=io.open('/dev/full','wb')
if full then
    full:close()
    assert(real.write('/dev/full','menu_key=F5\n')==false,'A full disk was reported as written')
end

print('link_test ok')

-- A file from a build before 0.4.0-beta.1 (its same spawns comment says "off until it has been tested in game") gets
-- same_place, same_spawns and bosses on once, and its comment's first sentence as now; any other file, and the file
-- after that, is left alone.
do
    local old=Link.DEFAULT:gsub("# Same spawns, experimental, the host's for both games: on or off%.",
        "# Same spawns, experimental, the host's for both games: on or off, off until it has been tested in game.")
        :gsub('\nsame_place=on\n','\nsame_place=off\n'):gsub('\nsame_spawns=on\n','\nsame_spawns=Off\n')
        :gsub('\nbosses=on\n','\nbosses=off\n')
    assert(old~=Link.DEFAULT and old:find('\nsame_place=off\n',1,true))
    local new=assert(Link.migrate_on(old))
    s,notes=Link.parse_settings(new)
    assert(#notes==0 and s.same_place and s.same_spawns and s.bosses)
    assert(not new:find('off until it has been tested in game. On, while',1,true))
    assert(Link.migrate_on(new)==nil,'once')
    assert(Link.migrate_on('same_place=off\nsame_spawns=off\nbosses=off\n')==nil,'an off picked by hand stays')
    assert(Link.migrate_on(Link.DEFAULT)==nil)
end

-- A file written by 0.4.0-beta.1 or later (its kill_credit comment still names all) gets kill_credit=all set to
-- together once, and its comment as Link.DEFAULT has it, with a log line; fought stays, with the new comment. Any
-- other file is left alone, so a hand-written all is refused when read (together, with a line).
do
    local OLD_NOTE="(no change) to 4.0. kill_credit: all (every\n# shared enemy that dies gives you the kill rewards in your "
        .."game) or fought (only those your EVE hit)."
    local from=assert(Link.DEFAULT:find('(no change) to 4.0. kill_credit',1,true))
    local to=assert(Link.DEFAULT:find('\nenemy_hp_scale=',1,true))
    local old=(Link.DEFAULT:sub(1,from-1)..OLD_NOTE..Link.DEFAULT:sub(to))
        :gsub('\nkill_credit=together\n','\nkill_credit=all\n')
    assert(old~=Link.DEFAULT and old:find(OLD_NOTE,1,true) and old:find('\nkill_credit=all\n',1,true))
    assert(Link.migrate_credit(old)==Link.DEFAULT,'The new defaults, comment and value')
    assert(Link.migrate_credit(Link.DEFAULT)==nil,'once')
    assert(Link.migrate_credit('kill_credit=all\n')==nil,'no old comment: left alone')
    local fought=old:gsub('\nkill_credit=all\n','\nkill_credit=Fought\n')
    local kept=assert(Link.migrate_credit(fought))
    assert(kept==Link.DEFAULT:gsub('\nkill_credit=together\n','\nkill_credit=Fought\n'),'fought kept')
    local crlf=old:gsub('\n','\r\n')
    assert(Link.migrate_credit(crlf)==Link.DEFAULT:gsub('\n','\r\n'),'CRLF kept')
    -- Through settings(): the file rewritten once, the old one kept, one log line.
    local OLD_FILE='C:\\Mod\\coop-settings.old.txt'
    files[SETTINGS]=old
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.kill_credit=='together' and files[SETTINGS]==Link.DEFAULT and files[OLD_FILE]==old)
    assert(#notes==1 and notes[1]=='settings: kill_credit=all is gone: coop-settings.txt now says kill_credit=together '
        ..'(a shared enemy dies in your game only if you took part in its fight)',notes[1])
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.kill_credit=='together' and #notes==0,'Once only')
    files[SETTINGS]=fought
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.kill_credit=='fought' and files[SETTINGS]==kept and #notes==0,'fought: the comment only, no line')
    files[SETTINGS],files[OLD_FILE]=nil,nil
end

-- A file written by 0.5.0-beta.1 to 0.9.0 or a PvP test build (comments that say off by default, and a ghost comment
-- that says dyes and effects are off unless set) gets each of its off lines set to the new default and the comments
-- as Link.DEFAULT has them, once, with a log line. A comment stands for its own settings only, and a file without one
-- is left alone.
do
    local function swap(text,from,to)
        local at,stop=text:find(from,1,true)
        assert(at,from)
        return text:sub(1,at-1)..to..text:sub(stop+1)
    end
    local old=Link.DEFAULT
    for _,name in ipairs({'Shared quests, experimental','Revive, experimental','Solid partner, experimental',
        'Shortcut saves, a test tool','PvP test, a test tool'}) do
        old=swap(old,'# '..name..': on or off, on by default.','# '..name..': on or off, off by default.')
    end
    old=swap(old,'on or off, on by\n# default, not tested in game yet.',
        'on or off, off\n# until it has been tested in game.')
    local NEW_GHOST="# What the ghost shows, each on or off and on unless set here: cloth (her ponytail swings as in "
        .."solo; it sends\n# nothing), dyes (hair colours and material variants), effects (her attack and skill "
        .."effects), drone (her drone),\n# sounds (her steps, voice, swings and hits) and faces (her eyes, face and "
        .."shape keys). Each one but cloth also stops\n# sending yours when off.\n# For example: dyes=off"
    old=swap(old,NEW_GHOST,
        "# What the ghost shows, each on or off: cloth (her ponytail swings as in solo; on unless set here, and it "
        .."sends\n# nothing), dyes (hair colours and material variants) and effects (her attack and skill effects), "
        .."both off unless set\n# here. dyes and effects off also stop sending yours.\n# For example: dyes=on")
    for _,key in ipairs({'spawn_filter','photo_name_tag','shared_quests','collide','shortcut_load','pvp_spike'}) do
        old=swap(old,'\n'..key..'=on\n','\n'..key..'=off\n')
    end
    old=swap(swap(old,'\nrevive=on\n','\nrevive=Off\n'),'\nstatus_overlay=compact\n','\nstatus_overlay=off\n')
    s,notes=Link.parse_settings(old)
    assert(#notes==0 and not s.revive and not s.collide and not s.pvp_spike and s.status_overlay=='off','Old file: off')
    assert(Link.migrate_off(old)==Link.DEFAULT,'The new defaults, comments and values')
    assert(Link.migrate_off((old:gsub('\n','\r\n')))==Link.DEFAULT:gsub('\n','\r\n'),'CRLF kept')
    assert(Link.migrate_off(Link.DEFAULT)==nil,'once')
    assert(Link.migrate_off('revive=off\ncollide=off\nstatus_overlay=off\n')==nil,
        'no old comment: an off picked by hand stays')
    local one='# Revive, experimental: on or off, off by default.\nrevive=off\ncollide=off\n'
    assert(Link.migrate_off(one)=='# Revive, experimental: on or off, on by default.\nrevive=on\ncollide=off\n',
        'its own settings only')
    -- Through settings(): the file rewritten once, the old one kept, one log line.
    local OLD_FILE='C:\\Mod\\coop-settings.old.txt'
    files[SETTINGS]=old
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.revive and s.shared_quests and s.status_overlay=='compact' and files[SETTINGS]==Link.DEFAULT
        and files[OLD_FILE]==old)
    assert(#notes==1 and notes[1]=='settings: spawn_filter, photo_name_tag, shared_quests, revive, collide, '
        ..'shortcut_load and pvp_spike are now on and status_overlay compact in coop-settings.txt, where they said off',
        notes[1])
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(s.revive and #notes==0,'Once only')
    -- A file 0.11 wrote: only its ghost comment changes, an off look stays, the line claims no setting.
    files[SETTINGS],files[OLD_FILE]=swap(Link.DEFAULT,NEW_GHOST,OLD_GHOST)..'faces=off\n',nil
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(files[SETTINGS]==Link.DEFAULT..'faces=off\n' and s.faces==false and #notes==1
        and notes[1]=='settings: the comments in coop-settings.txt now read as this version writes them; no setting '
        ..'changed',notes[1])
    fs.write=function() return false end
    files[SETTINGS],files[OLD_FILE]=swap(Link.DEFAULT,NEW_GHOST,OLD_GHOST),nil
    s,notes=require('core.link').new('C:\\Mod',fs).settings()
    assert(#notes==1 and notes[1]:find('^settings: the comments in coop%-settings%.txt kept as they were %(not '
        ..'rewritten: '),notes[1])
    fs.write=write
    files[SETTINGS],files[OLD_FILE]=nil,nil
end
-- The real read: no such file gives nil with errno 2 (coop-records.txt tells it from a file it cannot open).
do
    local text,e,code=require('core.link').files.read('tests/no such file.txt')
    assert(text==nil and type(e)=='string' and code==2,tostring(code))
end
-- The real read with a limit and an offset (world/maps/matrix13/level/travel.lua reads a container's .ucas window by
-- window).
do
    local path=os.tmpname()
    local f=assert(io.open(path,'wb'))
    f:write('0123456789')
    f:close()
    local read=require('core.link').files.read
    assert(read(path)=='0123456789' and read(path,4)=='0123' and read(path,4,6)=='6789' and read(path,4,8)=='89'
        and read(path,4,20)=='')
    os.remove(path)
end
-- One read of coop-status.txt a 250 ms pass: status() serves the text changes() read until settle() or a request(),
-- which the next status() reads from the disk.
do
    local files,reads={},0
    local STATUS='C:\\Mod\\coop-status.txt'
    local fs={
        read=function(path) if path==STATUS then reads=reads+1 end return files[path] end,
        write=function(path,text) files[path]=text; return true end,
        remove=function(path) files[path]=nil; return true end,
        rename=function(from,to) if files[to] then return nil,'exists' end files[to],files[from]=files[from],nil; return true end,
    }
    local l=require('core.link').new('C:\\Mod',fs)
    assert(l.status()==nil and reads==1,'No pass yet: the disk')
    files[STATUS]='link=host lobby=7\n'
    l.changes()
    files[STATUS]='link=host lobby=8\n'
    reads=0
    assert(l.status()=='link=host lobby=7\n' and l.status()=='link=host lobby=7\n' and reads==0,'The pass text')
    l.request('fight on')
    assert(l.status()=='link=host lobby=8\n' and reads==1,'After a request: the disk')
    assert(l.status()=='link=host lobby=8\n' and reads==2,'And again until the next pass')
    l.changes()
    files[STATUS]='link=host lobby=9\n'
    reads=0
    l.settle()
    assert(l.status()=='link=host lobby=9\n' and reads==1,'After settle: the disk')
    files[STATUS]=nil
    l.changes()
    files[STATUS]='link=host lobby=10\n'
    reads=0
    assert(l.status()=='link=host lobby=10\n' and reads==1,'No status at the pass: the disk')
end
-- The session list (list public, list friends): its list= line, then its session= rows in order, the host's name last
-- and whole, '-' read as none; each from the start of its own line, a row only after a list= line. A joiner's
-- wait= line: the seconds left and the host's name, logged once a wait (its seconds change each second).
do
    local l=require('core.link').new('C:\\Mod',fs)
    local function has(lines,text) for _,line in ipairs(lines) do if line==text then return true end end end
    files[STATUS]='mod=v steam=ready\nlink=none lobby=0\nlist=public done 2\n'
        ..'session=900 76561198000000009 1/2 45 1 b07 WLB10_Camp_01 ebwqr200 Str anger x\n'
        ..'session=901 76561198000000008 2/2 - 0 - - - \n'
    local new=l.changes()
    local search,rows=l.list()
    assert(search.tab=='public' and search.state=='done' and search.rows==2 and #rows==2
        and has(new,'list=public done 2'))
    local r=rows[1]
    assert(r.lobby=='900' and r.owner=='76561198000000009' and r.players=='1/2' and r.ping==45 and r.pal
        and r.zone=='b07' and r.camp=='WLB10_Camp_01' and r.rules=='ebwqr200' and r.name=='Str anger x')
    r=rows[2]
    assert(r.players=='2/2' and r.ping==nil and not r.pal and r.zone==nil and r.camp==nil and r.rules==nil
        and r.name=='')
    files[STATUS]='mod=v steam=ready\nlink=none lobby=0\nsession=902 7 1/2 5 0 a b c x\n'
        ..'member=1 0 1 0 0 5 list=public done 9\nlast=list=friends searching 0\n'
    l.changes()
    assert(l.list()==nil and #select(2,l.list())==0,'Never from a name, nor a row with no list')
    files[STATUS]='mod=v steam=ready\nlink=none lobby=0\nlist=friends searching 0\n'
    l.changes()
    search,rows=l.list()
    assert(search.tab=='friends' and search.state=='searching' and #rows==0)
    files[STATUS]=nil
    l.changes()
    assert(l.list()==nil and l.wait()==nil,'Unread: no list')
    files[STATUS]='mod=v steam=ready\nlink=guest lobby=7\nwait=60 Ho st\n'
    new=l.changes()
    assert(l.wait().left==60 and l.wait().host=='Ho st' and has(new,'wait=60 Ho st'))
    files[STATUS]='mod=v steam=ready\nlink=guest lobby=7\nwait=59 Ho st\n'
    new=l.changes()
    assert(l.wait().left==59 and not has(new,'wait=59 Ho st'),'One log line a wait')
    files[STATUS]='mod=v steam=ready\nlink=guest lobby=7\npeer=2 name=wait=5 x hello=1\n'
    l.changes()
    assert(l.wait()==nil,'Let in, or gone; never from a name')
    files[STATUS]='mod=v steam=ready\nlink=guest lobby=7\nwait=60 Ho st\n'
    assert(has(l.changes(),'wait=60 Ho st'),'A new wait is logged again')
    -- The friend picker's rows (friends): pal= lines after their pals= line, the name last and whole (empty too),
    -- kept out of the log; nil without a pals= line.
    files[STATUS]='mod=v steam=ready\nlink=host lobby=7\npals=2\npal=9001 1 Ann B\npal=9002 3 \n'
    new=l.changes()
    local pals=l.pals()
    assert(#pals==2 and pals[1].id=='9001' and pals[1].state==1 and pals[1].name=='Ann B' and pals[2].name==''
        and pals[2].state==3 and has(new,'pals=2') and not has(new,'pal=9001 1 Ann B'),'The friends, not logged')
    files[STATUS]='mod=v steam=ready\nlink=host lobby=7\npal=9001 1 Ann B\n'
    l.changes()
    assert(l.pals()==nil,'No pals= line: no friends, never a row alone')
    -- where and rules: asked only when changed; a word the native part would refuse is never asked.
    files[STATUS],files[REQUEST]=nil,nil
    assert(l.where('b07','WLB10_Camp_01') and files[REQUEST]=='where b07 WLB10_Camp_01\n')
    files[REQUEST]=nil
    assert(l.where('b07','WLB10_Camp_01')==nil and files[REQUEST]==nil,'Unchanged: not asked')
    assert(l.where('mxiii_p') and files[REQUEST]=='where mxiii_p\n')
    files[REQUEST]=nil
    local ok,why=l.where('e04','bad-camp')
    assert(ok==false and why=='where: not a word of 32 bytes at most: bad-camp' and files[REQUEST]==nil)
    assert(l.where(('a'):rep(33))==false and l.rules('a b')==false and files[REQUEST]==nil)
    ok,why=l.where('e04',('c'):rep(25))
    assert(ok==false and why=='where: not a camp alias of 24 bytes at most: '..('c'):rep(25) and files[REQUEST]==nil)
    assert(l.rules('ebwqr200') and files[REQUEST]=='rules ebwqr200\n')
    files[REQUEST]=nil
    assert(l.rules('ebwqr200')==nil and files[REQUEST]==nil)
end
-- The rules word: a letter for each session rule on (bosses with shared enemies only), then the boss HP scale in
-- percent; read back only in that shape.
local S=Link.parse_settings('')
assert(Link.rules(S)=='ebwsqr200','Every rule on by default')
S.shared_enemies=false
assert(Link.rules(S)=='wsqr200','Bosses go with shared enemies')
S.shared_story,S.boss_hp_scale,S.revive=false,1.35,false
assert(Link.rules(S)=='wq135')
S.shared_story=true
assert(Link.rules(S)=='wsq135')
local rules=Link.read_rules('ebwqr200')
assert(rules.shared_enemies and rules.bosses and rules.shared_world and not rules.shared_story and rules.shared_quests
    and rules.revive and rules.boss_hp_scale==2)
rules=Link.read_rules('100')
assert(rules.boss_hp_scale==1 and next(rules,next(rules))==nil,'Nothing on')
for _,bad in ipairs({'ee200','be200','x200','ebwqr099','ebwqr401','ebwqr2000','EB200','','eb 200'}) do
    assert(Link.read_rules(bad)==nil,bad)
end
assert(Link.read_rules(nil)==nil)
