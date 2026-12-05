-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The fixture every tests/lua/main/*_test.lua loads first: UE4SS stubbed for main.lua (the console command, key binds,
-- game-thread queue, loops, FindAllOf and StaticFindObject), fakes of the link, the ghost and its capture, the notices,
-- the kit, the chat model and the other modules main.lua builds, load_main() to load main.lua again, and the helpers
-- the test files share. Everything is a global, so the test file that runs it with dofile sees it. Run from the
-- repository root. The name has no _test suffix: tools/install.py runs only the test files.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
printed,handler,loops={},nil,{}
print=function(text) printed[#printed+1]=text end
RegisterConsoleCommandHandler=function(name,f) assert(name=='coop'); handler=f end
queued,executes,binds={},0,{}
ExecuteInGameThread=function(f) executes=executes+1; queued[#queued+1]=f end
function flush() local now=queued; queued={}; for _,f in ipairs(now) do f() end end
-- Values unlike the names, so a raw setting string never passes for UE4SS's code.
Key=setmetatable({},{__index=function(_,name) return 'Key.'..name end})
ModifierKey={SHIFT=0x10,CONTROL=0x11,ALT=0x12}
-- As strict as UE4SS: (key, callback) or (key, table, callback), nothing else ("No overload found").
RegisterKeyBind=function(key,...)
    local modifiers,f=...
    if select('#',...)==1 then modifiers,f=nil,modifiers
    else assert(select('#',...)==2 and type(modifiers)=='table','No overload found for RegisterKeyBind') end
    assert(type(f)=='function','No overload found for RegisterKeyBind')
    binds[#binds+1]={key=key,modifiers=modifiers,f=f}
end
function mod(modifiers) return modifiers and modifiers[1] end
IsKeyBindRegistered=function(key,modifiers)
    if key=='Key.F6' and modifiers==nil then return true end -- A mod loaded earlier holds F6.
    for _,bind in ipairs(binds) do if bind.key==key and mod(bind.modifiers)==mod(modifiers) then return true end end
    return false
end
function press(key,modifier) -- The bind of that key with that modifier (UE4SS's name), or alone.
    for _,bind in ipairs(binds) do
        if bind.key=='Key.'..key and mod(bind.modifiers)==(modifier and ModifierKey[modifier]) then return bind.f() end
    end
    error(key)
end
clock=0
os.clock=function() return clock end
settings_text=''
-- Same place, same spawns, shared bosses, shared flinches, stagger resistance and the switches turned on for the
-- 2026-11-12 test build (the looks, the spawn filter, the photo name tag, shared quests, the shared world, revive,
-- collide, the two test tools, the status strip's compact) are on by default (link_test, ui_model_test). This file
-- reads them as off unless a case's own text names them, so each case names the one it tests: the missing ones go
-- after its lines.
function pinned(text)
    for _,key in ipairs({'same_place','same_spawns','bosses','dyes','effects','spawn_filter','photo_name_tag',
            'shared_quests','shared_world','revive','collide','shortcut_load','pvp_spike','status_overlay',
            'hit_reactions','stagger_resist'}) do
        if not ('\n'..text):find('\n%s*'..key..'%s*=') then
            text=text..((text=='' or text:sub(-1)=='\n') and '' or '\n')..key..'=off\n'
        end
    end
    return text
end
-- SB's photo-mode getters on the library's default object (main.lua's photo poll), as UE4SS calls them.
photo_mode,selfie_mode,photo_error,photo_reads=false,false,nil,0
-- The engine's library default object (main.lua's photo pause): SB.PhotoMode.PauseMethod (cv.value) read and set
-- through it, as UE4SS calls them; cv.set: what the console command leaves (nil: the value asked); cv.pc: UEHelpers'
-- player controller (nil: none yet; cv.stale: one whose address now holds another object).
cv={value=0,reads=0,runs={},class={type=function() return 'UObject' end,IsValid=function() return true end}}
cv.PC={type=function() return 'UObject' end,IsValid=function() return true end,
    IsA=function(_,class) return class==cv.class end,K2_GetPawn=function() return nil end} -- No pawn: the booths walk.
cv.stale={type=function() return 'UObject' end,IsValid=function() return true end,IsA=function() return false end}
cv.pc=cv.PC
cv.kismet={type=function() return 'UObject' end,IsValid=function() return true end,
    GetConsoleVariableIntValue=function(_,name)
        assert(name=='SB.PhotoMode.PauseMethod',name)
        cv.reads=cv.reads+1
        if cv.error then error(cv.error,0) end
        return cv.value
    end,
    ExecuteConsoleCommand=function(_,world,command,pc)
        assert(world==cv.PC and pc==cv.PC,'The player controller as the world and the player')
        cv.runs[#cv.runs+1]=command
        cv.value=cv.set or tonumber(command:match('^SB%.PhotoMode%.PauseMethod (%d)$'))
    end}
package.loaded.UEHelpers={GetPlayerController=function() return cv.pc end}
-- The engine's rendering library (the guide's art): ImportFileAsTexture2D gives art.texture (nil: none), each call's
-- world and path kept in art.imports.
art={imports={},texture={type=function() return 'UObject' end,IsValid=function() return true end,
    GetFullName=function() return 'Texture2D /Engine/Transient.Texture2D_0' end}}
art.library={type=function() return 'UObject' end,IsValid=function() return true end,
    ImportFileAsTexture2D=function(_,world,path)
        art.imports[#art.imports+1]={world,path}
        return art.texture
    end}
-- Each engine lookup main.lua's loops make, counted whatever it asks for (UE4SS's FindAllOf walks every object, 25 to
-- 80 ms in game; a StaticFindObject of a path not in memory costs 25 to 35 ms): idle_test pins the counts.
finds={all=0,static=0}
StaticFindObject=function(path)
    finds.static=finds.static+1
    if path=='/Script/Engine.Default__KismetSystemLibrary' then return cv.kismet end
    if path=='/Script/Engine.Default__KismetRenderingLibrary' then return art.library end
    if path=='/Script/Engine.PlayerController' then return cv.class end
    if path=='/Script/SB.Default__SBBlueprintLibrary' then return fades.library end
    if path:find('^/Game/GameDesign/Level/ZoneEnv/Env_Camp_TeleportMachine') then -- The booth classes (in memory).
        return {type=function() return 'UClass' end,IsValid=function() return true end}
    end
    assert(path=='/Script/SB.Default__SBAutomationBlueprintFunctionLibrary',path)
    local function read(value) photo_reads=photo_reads+1; if photo_error then error(photo_error,0) end return value end
    return {type=function() return 'UObject' end,IsValid=function() return true end,
        IsPhotoMode=function() return read(photo_mode) end,IsSelfieMode=function() return read(selfie_mode) end}
end
-- UE4SS's RegisterHook: each callback by its function's path (hooks). SB's blueprint library: each
-- LoadingScreenFadeAuto call's arguments (fades.calls, one text each).
hooks={}
RegisterHook=function(path,f) hooks[path]=f end
-- UE4SS's NotifyOnNewObject: each callback by its class's path (news).
news={}
NotifyOnNewObject=function(class,f) news[class]=f end
fades={calls={}}
fades.library={type=function() return 'UObject' end,IsValid=function() return true end,
    LoadingScreenFadeAuto=function(_,...) fades.calls[#fades.calls+1]=table.concat({...},' ') end}
Link=dofile('mod/StellarCoop/Scripts/core/link.lua') -- The real parser behind the fake link.
LoopInGameThreadWithDelay=function(ms,f) loops[#loops+1]={ms=ms,f=f} end
asked,huds,pausetabs,sessions,ticks,withdrawn,states,photos={},{},{},{},0,{},{},{}
popup_asks,closet_asks,look_asks={},{},{}
status_text='mod=v proto=3 steam=ready\nlink=none lobby=0\nlast=#1 ready\n'
link_mode='none' -- What link.mode() says, as of the last changes().
ping_ms,write_refusal=nil,nil -- link.ping(); why link.write_settings fails (nil: it writes).
mate_v=nil -- link.mate(): her vitals.
paks_v=nil -- link.paks(): her .pak mods against ours.
mods_v,cns_v=nil,nil -- link.mods(): her mod containers against ours by name; link.cns(): our CNS packs in words.
dlcs_v=nil -- link.dlcs(): her installed DLCs against ours.
cycles_mine,cycles_list=nil,{} -- link.cycles(): our New Game+ count and difficulty, then each member's.
friend_name,friend_linked='Kaanta',true -- link.friend()'s name and linked (fake_link.lost: lost, below).
fight_text,fight_reads=nil,0 -- What link.fight() says (the fight= line), and how often it was asked.
pilot_text,pilot_reads=nil,0 -- What link.pilot() says (the pilot= line), and how often it was asked.
chatting,chat_lines,chat_takes=false,{},0 -- link.chatting(), coop-chat.txt's lines, and its takes.
said_lines,say_refusal={},nil -- Our lines link.say wrote into coop-say.txt; why it refuses (nil: it writes).
saves_info={} -- link.saves(): the slot line's verdict and saves=, the convert= line, the Steam ID.
-- Our own files beside coop-settings.txt (link.read_file, link.write_file): coop-guide.txt there unless a test removes
-- it, so the guide does not open by itself at the title.
link_files={['coop-guide.txt']='The co-op guide opens by itself on the title screen while this file is missing.\n'}
-- link.code() (our join code, the players refused), link.pending(), link.stranger(), link.lobby().
link_code,link_refused,link_pending,link_stranger,link_lobby,link_wait=nil,nil,nil,nil,'0',nil
link_notices=nil -- link.notices() when set; nil: a friend's join and lost connection every pass.
fake_link={
    session=function(token) sessions[#sessions+1]=token; return true end,
    components=function(text) if text==nil then withdrawn[#withdrawn+1]='components' end; return true end,
    display=function(text) if text==nil then withdrawn[#withdrawn+1]='display' end; return true end,
    -- coop-creator.txt holds a pick (eve): the character creator never opens by itself in these tests.
    store=function(name)
        if name=='coop-creator.txt' then return {load=function() return 'eve' end,save=function() return true end} end
        return 'store '..name
    end,
    remote=function(k) if (k or 0)==0 then return 3,1,'loopback' end end, -- No table in ghost slots 1 to 6.
    slot=function(k) return {} end, -- A ghost slot's files (online/partner/ghosts.lua): no member holds one in these
    -- tests.
    remote_table=function() return nil end,
    -- The hud requests of the lobby's screens go to huds (tests/lua/online/lobby/wiring_test), the pause menu's Online
    -- tab's to pausetabs, the popups ones (main/pass.lua's switch_pass for hide_popups) to popup_asks, the closet ones
    -- (its switch_pass for the closet's pad tap) to closet_asks, the worn character's look (characters/wiring.lua's
    -- first tick sends it) to look_asks, the others to asked.
    -- hud_refuse: a hud request is refused with that why, as link.request answers when coop-request.txt cannot be
    -- written.
    request=function(line)
        if hud_refuse and line:find('^hud ') then return false,hud_refuse end
        local into=line:find('^hud ') and huds or line:find('^pausetab ') and pausetabs
            or line:find('^popups ') and popup_asks or line:find('^closet ') and closet_asks
            or line:find('^realm look ') and look_asks or asked
        into[#into+1]=line
        return true,'asked the native part: '..line
    end,
    status=function() return status_text end,
    changes=function() return {'link=host lobby=7'} end,
    settle=function() settles=settles+1 end,
    mode=function() return link_mode end,
    saves=function() return saves_info end,
    read_file=function(name) return link_files[name] end,
    write_file=function(name,text) link_files[name]=text; return true end,
    fight=function() fight_reads=fight_reads+1; return fight_text end,
    pilot=function() pilot_reads=pilot_reads+1; return pilot_text end,
    chatting=function() return chatting end,
    take_chat=function() chat_takes=chat_takes+1; local lines=chat_lines; chat_lines={}; return lines end,
    say=function(text)
        if say_refusal then return false,say_refusal end
        said_lines[#said_lines+1]=text
        return true
    end,
    notices=function() return link_notices or {'Kaanta joined.','Kaanta: connection lost.'} end,
    summary=function(words) return words and words.summary.none or 'Co-op: not in a session.' end,
    paused=function() return false end,
    valid_lobby=function(text) return text:match('^%d+$')~=nil end,
    join_code=Link.join_code,
    code=function() return link_code,link_refused end,
    pending=function() return link_pending end,
    wait=function() return link_wait end,
    stranger=function() return link_stranger end,
    lobby=function() return link_lobby end,
    pals=function() return link_pals end, -- The friend picker's (ui/kit/friend_picker.lua); link_pals: nil until set.
    ping=function() return friend_linked and ping_ms or nil end, -- The real one: none before she is linked.
    mate=function() return mate_v end,
    paks=function() return paks_v end,
    mods=function() return mods_v end,
    dlcs=function() return dlcs_v end,
    cycles=function() return cycles_mine,cycles_list end,
    cns=function() return cns_v end,
    shared_version=function() return shared_v or 0 end,
    -- coop-settings.txt for the menu: the same text the settings were read from at load, as written (so the menu
    -- shows the real defaults, On for those that pinned() reads as off).
    settings_text=function() return settings_text end,
    write_settings=function(text)
        if write_refusal then return false,write_refusal end
        settings_text=text
        return true
    end,
    settings=function() return Link.parse_settings(pinned(settings_text)) end,
    -- The real one writes on a change only (link_test): this one says each call.
    state=function(world,rate,photo,sync,max,title,cut,names,sounds,collide)
        photos[#photos+1]=string.format('%s %s %s',photo,sync,max)
        gr.cuts[#gr.cuts+1]=cut
        state_names[#state_names+1]=names
        state_sounds[#state_sounds+1]=sounds
        state_collides[#state_collides+1]=collide
        states[#states+1]=string.format('world=%s rate=%d',world and '1' or title and 'title' or '0',rate)
        return states[#states]
    end,
}
-- link.quests() says Q.line (the quests= line) and link.quest_notes() hands out Q.notes once; in fake_link.Q.
fake_link.Q={notes={}}
-- link.night's lines (coop-night.txt), in fake_link.nights.
fake_link.nights={}
fake_link.night=function(line) fake_link.nights[#fake_link.nights+1]=line; return true end
fake_link.quests=function() return fake_link.Q.line end
fake_link.quest_notes=function() local notes=fake_link.Q.notes; fake_link.Q.notes={}; return notes end
fake_link.world=function() return fake_link.Q.world end -- link.world(): the world= line, in fake_link.Q.world.
fake_link.story=function() return fake_link.Q.story end -- link.story(): the story= line, in fake_link.Q.story.
fake_link.life=function() return fake_link.Q.life end -- link.life(): our life state and HP, in fake_link.Q.life.
fake_link.friend=function() return friend_name,friend_linked,fake_link.lost==true end
fake_link.member=function(id) return nil end -- link.member(id): no member line in these tests.
fake_link.members=function() return {} end
-- link.pendings(): link_pending alone; link.host() and link.vitals(): none; link.cap(): link_cap; link.others(): the
-- friend while linked plus each member line linked past slot 0.
fake_link.pendings=function() return {link_pending} end
fake_link.host=function() return nil end
fake_link.vitals=function() return nil end
fake_link.cap=function() return link_cap end
fake_link.others=function()
    local n=friend_linked and 1 or 0
    for _,m in ipairs(fake_link.members()) do if m.linked and m.slot~=0 then n=n+1 end end
    return n
end
-- link.list(): the session list's search line and rows (list_search, list_rows).
list_search,list_rows=nil,{}
fake_link.list=function() return list_search,list_rows end
-- link.match(), link.round(), link.me(), link.owner() and link.uidev() (SB's input device: 1 QWERTY, 2 AZERTY).
link_match,link_round,link_me,link_owner,link_uidev=nil,nil,nil,nil,nil
fake_link.match=function() return link_match end
fake_link.round=function() return link_round end
fake_link.me=function() return link_me end
fake_link.owner=function() return link_owner end
fake_link.hour=function() return nil end -- link.hour(): a private match's pinned minute; a test sets it.
fake_link.uidev=function() return link_uidev end
-- link.take_score(), the score attack's lines waiting (none in these tests), and link.score(text), each sent in
-- fake_link.scores.
fake_link.scores={}
fake_link.take_score=function() return {} end
fake_link.score=function(text) fake_link.scores[#fake_link.scores+1]=text; return true end
-- link.take_dr() and link.dr(text), the same for the Doro race lines of a match round (fake_link.drs).
fake_link.drs={}
fake_link.take_dr=function() return {} end
fake_link.dr=function(text) fake_link.drs[#fake_link.drs+1]=text; return true end
-- link.take_mode(word), the lines of a mode of online sessions waiting (none in these tests), and
-- link.mode_line(word, text), each sent in fake_link.modes as '<word> <text>'.
fake_link.modes={}
fake_link.take_mode=function() return {} end
fake_link.mode_line=function(word,text) fake_link.modes[#fake_link.modes+1]=word..' '..text; return true end
native_ok=nil
captured,remoted={},nil
-- capture_leave_out and capture_pose_source: what main.lua gave the capture's leave_out (the bike's idle_part) and
-- pose_source (the bike's).
fake_capture={tick=function(on) captured[#captured+1]=on; return true,'Capture 7: 3 parts' end,
    yaw_delta=function() return 0 end,leave_out=function(f) capture_leave_out=f end,
    pose_source=function(f) capture_pose_source=f end}
capture_look=nil
package.loaded['online.partner.capture']={new=function(publish,looks)
    assert(publish==(native_ok and fake_link.components or nil),'The capture publishes through the link, if any')
    capture_look=looks
    return fake_capture
end}
toggles,active,basesuits,wheres,in_world,at_title=0,false,0,0,false,false
toggle_raise=nil -- What the ghost's toggle raises, if anything.
puppet_say=nil -- What the ghost says its notices with.
the_notice,name_tag,look,rebuilds=nil
veils,photo_veils={},{} -- notice.veil's and puppet.photo's arguments, each 250 ms.
her_anchor,markers=nil,{} -- puppet.anchor(); puppet.marker's arguments (the name tag left to the UI marker).
her_map_v='/game/e04' -- puppet.her_map(): her map, from her table (yours is /game/e04).
-- The camp phone booths (online/session/booth.lua for real): FindAllOf of the two booth classes gives bt.world's booths
-- of that class (none by default, so every case scans an empty world) and counts the calls in bt.scans;
-- PlayerController gives none (core/unreal.lua's actors_of then walks, never deciding on the class hash); any other
-- class raises.
-- bt.me: core/where.lua's me(), which puppet.me() also gives.
bt={world={},scans=0,me={at={X=0,Y=0,Z=0},map='/game/e04'}}
FindAllOf=function(class)
    finds.all=finds.all+1
    if class=='PlayerController' then return nil end
    assert(class=='Env_Camp_TeleportMachine_C' or class=='Env_Camp_TeleportMachine_Standalone_C',class)
    bt.scans=bt.scans+1
    local list={}
    for _,b in ipairs(bt.world) do
        if b.class==class then
            list[#list+1]={type=function() return 'UObject' end,IsValid=function() return true end,
                K2_GetActorLocation=function() return b.at end,EnvActorName=b.id}
        end
    end
    return #list>0 and list or nil
end
-- Whether a save is loaded and the title shown (core/where.lua's world; core/where_test tests it): in_world, at_title.
-- Where EVE stands (its me): bt.me.
package.loaded['core.where']={world=function() return in_world,at_title end,me=function() return bt.me end}
package.loaded['online.partner.puppet']={new=function(link,capture,say,tag,looks,_,_,solo)
    assert(link==(native_ok and fake_link or nil),'The ghost reads and writes its files through the link, if any')
    assert(capture==fake_capture,'The ghost gets the capture (its offset in loopback)')
    assert(the_notice and type(say)=='function','The map notice goes on screen')
    puppet_say=say
    puppet_solo=solo -- Whether her vitals put her in a solo area (nil without the link).
    name_tag,look,rebuilds=tag,looks,{}
    return {rebuild=function(why) rebuilds[#rebuilds+1]=why end,toggle=function()
        if toggle_raise then error(toggle_raise,0) end
        toggles=toggles+1; active=not active; return true,'ghost'
    end,tick=function() end,
        active=function() return active end,status=function() return 'ghost='..(active and 'on' or 'off') end,
        -- place: spectate's frames counted when it ran (sp.placed), so a test sees the camera follow it.
        remote=function(g,n,source) remoted={g,n,source} end,place=function() sp.placed=sp.frames end,
        basesuit=function() basesuits=basesuits+1; return true,'base suit' end,
        cns=function(arg) cns_args=arg; return true,'cns '..tostring(arg) end,
        where=function() wheres=wheres+1; return true,'where map=/game/e04' end,
        photo=function(ghost_off,tag_off) photo_veils[#photo_veils+1]={ghost_off,tag_off} end,
        anchor=function() return her_anchor,her_anchor end,her_map=function() return her_map_v end,
        me=function() return bt.me end,marker=function(on) markers[#markers+1]=on end,
        -- Each 250 ms; the last value kept on the module table.
        collide=function(on) package.loaded['online.partner.puppet'].collide=on end,
        doro=function(on,log) dr.ghost,dr.ghost_log=on,log; if dr.ghost_why then return false,dr.ghost_why end end}
end}
-- The real parser; files: the records file on an in-memory disk (disk.files), which say the paths they got (in nr).
-- disk.fail[path]: 'open' (it cannot be opened), 'write' (emptied, then the write fails: a full disk) or 'rename'.
disk={files={},fail={}}
package.loaded['core.link']={new=function() return fake_link end,parse_settings=Link.parse_settings,files={
    read=function(path)
        nr.read=path
        if disk.fail[path]=='open' then return nil,path..': Permission denied',13 end
        if disk.files[path]==nil then return nil,path..': No such file or directory',2 end
        return disk.files[path]
    end,
    write=function(path,text)
        nr.wrote={path,text}
        disk.files[path]=disk.fail[path]~='write' and text or ''
        return disk.fail[path]~='write'
    end,
    remove=function(path) disk.files[path]=nil; return true end,
    rename=function(from,to)
        if disk.fail[from]=='rename' or disk.files[to]~=nil then return nil,'refused',13 end
        disk.files[to],disk.files[from]=disk.files[from],nil
        return true
    end}}
package.loaded['core.link'].solo=Link.solo -- The real rule: which zone types are solo areas.
said,said_en,notice_ticks,notice_result,notice_stops={},{},0,nil,0 -- said_en: the English given with each.
package.loaded['ui.kit.notice']={new=function()
    the_notice={say=function(text,en) said[#said+1]=text; said_en[#said]=en end,stop=function() notice_stops=notice_stops+1 end,
        veil=function(on) veils[#veils+1]=on end,
        tick=function() notice_ticks=notice_ticks+1; if notice_result then return table.unpack(notice_result) end end}
    return the_notice
end}
probe,probe_runs,probe_ticks=nil,{},0 -- What nightop.new got, coop no's arguments, its ticks.
rt={o=nil,ticks=0,stops=0} -- The teleport tabs: what region_tabs.new got, its ticks and stops.
package.loaded['online.group.region_tabs']={new=function(o)
    rt.o,rt.ticks,rt.stops=o,0,0
    return {tick=function() rt.ticks=rt.ticks+1 end,stop=function() rt.stops=rt.stops+1 end}
end}
-- The pause menu's Online tab: what pause_tab.new got, its ticks, the clocks of its events and clicks, its stops,
-- armed() (pt.armed) and the ask its slow writes when the setting changes, as ui/kit/pause_tab.lua's does (pt.asked:
-- the last one written; tests/lua/ui/kit/pause_tab_test.lua tests the module itself); page_shown() (pt.page), the
-- words its nav got (pt.navs) and the keys its capture got (pt.captures), taken while pt.capturing.
pt={o=nil,ticks=0,events={},clicks={},stops=0,armed=false,asked=nil,page=false,navs={},captures={},capturing=false}
package.loaded['ui.kit.pause_tab']={new=function(o)
    pt.o,pt.ticks,pt.events,pt.clicks,pt.stops,pt.armed,pt.asked,pt.page,pt.navs=o,0,{},{},0,false,nil,false,{}
    pt.captures,pt.capturing={},false
    return {tick=function() pt.ticks=pt.ticks+1 end,
        slow=function()
            if pt.stops>0 or o.enabled()==pt.asked then return end
            if o.ask(o.enabled() and 'pausetab on' or 'pausetab off') then pt.asked=o.enabled() end
        end,
        event=function(now) pt.events[#pt.events+1]=now end,click=function(now) pt.clicks[#pt.clicks+1]=now end,
        armed=function() return pt.armed end,stop=function() pt.stops=pt.stops+1 end,
        page_shown=function() return pt.page end,nav=function(word) pt.navs[#pt.navs+1]=word end,
        capture=function(name)
            pt.captures[#pt.captures+1]=name
            return pt.capturing
        end}
end}
package.loaded['online.modes.nightop.probe']={new=function(log,ask,status)
    probe={log=log,ask=ask,status=status}
    return {run=function(sub,extra) probe_runs[#probe_runs+1]={sub,extra}; return true,'probe '..tostring(sub) end,
        tick=function() probe_ticks=probe_ticks+1 end}
end}
-- Night Operation's run: what nightop_run.new got (o), coop nightop's and coop challenge's words, its ticks and stops,
-- a stop that raises.
nr={o=nil,runs={},chs={},ticks=0,stops={},raise=nil}
-- The friend's revive and the cutscene wait (online/group/group.lua): what group.new got (o), its ticks' clocks, coop
-- revive test's answer, the photo states main.lua hands it (owns) and what it gives back (wire, else the same), its
-- cut, the cut each state write got (cuts), its back() calls (backs) and the camp rests the inbox gave it (rests:
-- {zone, from} each).
gr={o=nil,ticks={},tests=0,owns={},cuts={},stops=0,rests={}}
package.loaded['online.group.group']={new=function(o)
    gr.o=o
    return {tick=function(t) gr.ticks[#gr.ticks+1]=t end,stop=function() gr.stops=gr.stops+1 end,
        back=function() gr.backs=(gr.backs or 0)+1; return true,'going back to Kaanta' end,
        test=function() gr.tests=gr.tests+1; return true,'ServerRequest_ActorRespawn asked' end,
        photo=function(own) gr.owns[#gr.owns+1]=own; return gr.wire or own end,cut=function() return gr.cut end,
        rest=function(zone,from) gr.rests[#gr.rests+1]={zone,from} end,
        cutscene_playing=function() return gr.playing==true end}
end}
-- Spectate's camera and respawn (fight/enemies/spectate.lua; spectate_test tests it): what new got (o), its ticks'
-- clocks, its frames, the ways it was asked to switch and whether it watches (watching).
sp={o=nil,ticks={},frames=0,switches={},watching=false}
package.loaded['fight.enemies.spectate']={new=function(o)
    sp.o=o
    return {tick=function(t) sp.ticks[#sp.ticks+1]=t end,frame=function() sp.frames=sp.frames+1 end,
        switch=function(way) sp.switches[#sp.switches+1]=way end,watching=function() return sp.watching==true end,
        test=function() return true,'spectate test asked' end,status=function() return 'spectate: native on' end}
end}
-- The follow (online/group/travel.lua): what travel.new got (o), its ticks' clocks, follow_key's presses, coop
-- travel probe's camps, coop travel spot's words and the member its go(id) got last (gone). Its wheel entry (entry,
-- travel_test tests it) runs as busy.
tv={o=nil,ticks={},presses=0,probes={},spots={}}
package.loaded['online.group.travel']={entry=function(_,words)
    return {title=function(w) return w.travel.camp end,run=function() return false,'last camp: busy',words().travel.busy end}
end,new=function(o)
    tv.o=o
    return {tick=function(t) tv.ticks[#tv.ticks+1]=t end,
        press=function() tv.presses=tv.presses+1; return true,'asked the host for camps' end,
        go=function(id) tv.gone=id; return true,'asked' end,
        probe=function(camp) tv.probes[#tv.probes+1]=camp; return true,'travel '..camp..' asked' end,
        spot=function(a,b,c,d) tv.spots[#tv.spots+1]={a,b,c,d}; return true,'travel spot asked' end}
end}
package.loaded['online.modes.nightop.run']={new=function(o)
    nr.o=o
    return {command=function(sub,a,b,c) nr.runs[#nr.runs+1]={sub,a,b,c}; return true,'nightop '..tostring(sub) end,
        challenge=function(sub,extra) nr.chs[#nr.chs+1]={sub,extra}; return true,'challenge '..tostring(sub) end,
        running=function() return nr.running==true end,phase=function() return nr.phase end,
        seeds=function() return {points=function() end,change=function() end} end,
        tick=function() nr.ticks=nr.ticks+1 end,hud=function(h) nr.hud=h end,
        stop=function(reason)
            nr.stops[#nr.stops+1]=reason
            if nr.raise then error(nr.raise,0) end
        end}
end}
-- The Doro look and probe (online/modes/race/doro.lua; doro_test tests them): what doro.new got (o, its log and store),
-- its calls as words, its restores and ticks, what a tick says, a stop that raises; and the ghost's Doro mode as
-- puppet.doro was last given it, with what it answers.
dr={calls={},restores=0,ticks=0}
package.loaded['online.modes.race.doro']={new=function(o)
    dr.o,dr.log,dr.store=o,o.log,o.store
    return {log=o.log,
        on=function() dr.calls[#dr.calls+1]='on'; if dr.no_eve then return false,'no EVE in the world' end
            return true,'look on' end,
        off=function(why) dr.calls[#dr.calls+1]='off '..why; return true,'look off' end,
        probe=function() dr.calls[#dr.calls+1]='probe'; return true,'probe on' end,
        stop=function() dr.calls[#dr.calls+1]='stop'; if dr.raise then error(dr.raise,0) end end,
        restore=function() dr.restores=dr.restores+1 end,
        tick=function() dr.ticks=dr.ticks+1; if dr.says then return table.unpack(dr.says) end end,
        active=function() return dr.active==true end}
end}
-- The cut model viewer's read, display and free camera (fight/bosses/leviathan.lua; leviathan_test tests it): what new
-- got (log, store, blocked), its commands (each with its creature's word as who), restores, ticks and stops, what a
-- tick says, whether its free camera is on.
lv={}
package.loaded['fight.bosses.leviathan']={new=function(o)
    lv.o=o
    local commands={}
    for _,who in ipairs({'leviathan','gardener','tendril','mann','nier','orcal','enya'}) do
        commands[who]=function(...) lv.cmds[#lv.cmds+1]={who=who,...}; return true,'lv '..tostring((...)) end
    end
    return {commands=commands,
        restore=function() lv.restores=lv.restores+1 end,
        tick=function() lv.ticks=lv.ticks+1; if lv.says then return table.unpack(lv.says) end end,
        stop=function() lv.stops=lv.stops+1 end,filming=function() return lv.filming==true end,
        shown=function() if lv.shown then return lv.shown[1],lv.shown[2] end end,
        skin=function() return 'default' end}
end,
-- The creatures' show and skin words, for the cut models' page (fight/bosses/ui/viewer.lua; its own test has the real
-- ones).
CREATURES={leviathan={meshes={'body','a'},skins={{'statue','x'}}},gardener={meshes={'body'},skins={}},
    tendril={meshes={'body'},skins={}},mann={meshes={'body'},skins={}},nier={meshes={'square'},skins={}},
    orcal={meshes={'test1'},skins={}},enya={meshes={'mech'},skins={}}}}
-- coop lion (fight/bosses/lion.lua; lion_test tests it): what new got (log, ask, status), its commands, ticks and
-- stops, what a tick says, a tick that raises, the seconds a tick takes on the fake clock (cost); its rows (the shop's
-- cut items, with the batch word it was given) answer done at once.
li={}
package.loaded['fight.bosses.lion']={new=function(o)
    li.o=o
    return {command=function(...) li.cmds[#li.cmds+1]={...}; return true,'li '..tostring((...)) end,
        rows=function(done,word) return done(true,'li rows'..(word and ' '..word or '')) end,
        tick=function()
            li.ticks=li.ticks+1
            clock=clock+(li.cost or 0)
            if li.raise then error(li.raise,0) end
            if li.says then return table.unpack(li.says) end
        end,
        stop=function() li.stops=li.stops+1 end}
end}
-- coop gardener fight (fight/bosses/gardener.lua; gardener_test tests it): what new got (log, ask, status), its
-- commands, ticks and stops, what a tick says.
gd={}
package.loaded['fight.bosses.gardener']={new=function(o)
    gd.o=o
    return {command=function(...) gd.cmds[#gd.cmds+1]=table.pack(...); return true,'gd '..tostring((...)) end,
        tick=function() gd.ticks=gd.ticks+1; if gd.says then return table.unpack(gd.says) end end,
        stop=function() gd.stops=gd.stops+1 end}
end}
-- coop tendril fight (fight/bosses/tendril.lua; tendril_test tests it): the same as the Gardener's.
td={}
package.loaded['fight.bosses.tendril']={new=function(o)
    td.o=o
    return {command=function(...) td.cmds[#td.cmds+1]=table.pack(...); return true,'td '..tostring((...)) end,
        tick=function() td.ticks=td.ticks+1; if td.says then return table.unpack(td.says) end end,
        stop=function() td.stops=td.stops+1 end}
end}
-- coop mxiii (world/maps/matrix13/level/travel.lua; world/maps/matrix13/level/travel_test tests it): what new got (log,
-- ask, status, travel, paks, read), the folder core/pak_gate.lua's paks_of was given, its commands, ticks and stops,
-- what a tick says, and its title calls' arguments.
mx={}
package.loaded['core.pak_gate']={paks_of=function(folder) mx.folder=folder; return folder and folder..'|paks' end}
package.loaded['world.maps.matrix13.level.travel']={
    new=function(o)
        mx.o=o
        return {command=function(...) mx.cmds[#mx.cmds+1]=table.pack(...); return true,'mx '..tostring((...)) end,
            tick=function() mx.ticks=mx.ticks+1; if mx.says then return table.unpack(mx.says) end end,
            stop=function() mx.stops=mx.stops+1 end,
            title=function(...) mx.titles[#mx.titles+1]=table.pack(...) end}
    end}
-- coop chainspin (eve/chainspin.lua; chainspin_test tests it): what new got (log, status, rows) and its commands.
cs={}
package.loaded['eve.chainspin']={new=function(o)
    cs.o=o
    return {command=function(...) cs.cmds[#cs.cmds+1]=table.pack(...); return true,'cs '..tostring((...)) end}
end}
-- coop devmenu (cutmenus/devmenu.lua; devmenu_test tests it): what new got (log, status), its commands and stops, and
-- how many native asks there were at its last stop; heal is its one row here.
dm={}
package.loaded['cutmenus.devmenu']={new=function(o)
    dm.o=o
    return {row=function(name) return name=='heal' and {} or nil end,
        command=function(...) dm.cmds[#dm.cmds+1]=table.pack(...); return true,'dm '..tostring((...)) end,
        stop=function() dm.stops=dm.stops+1; dm.asked_at_stop=#asked end,
        on=function(name) return (dm.cmds[#dm.cmds] or {})[1]==name end} -- The last row asked reads On.
end}
-- coop wear (eve/wear.lua; wear_test tests it): what new got (log, store, paused), its commands, restores, ticks
-- and stops, what a tick says.
wr={}
package.loaded['eve.wear']={new=function(o)
    wr.o=o
    return {command=function(...) wr.cmds[#wr.cmds+1]={...}; return true,'wr '..tostring((...)) end,
        restore=function() wr.restores=wr.restores+1 end,
        tick=function() wr.ticks=wr.ticks+1; if wr.says then return table.unpack(wr.says) end end,
        stop=function() wr.stops=wr.stops+1 end}
end}
-- coop closet (closet/dress.lua; closet/dress_test tests it): what new got (log, store, paused), its wears, restores,
-- ticks and stops.
cl={wears={},restores=0,ticks=0,stops=0}
package.loaded['closet.dress']={USE='Use: coop closet wear',parse=function(w) return w end,new=function(o)
    cl.o=o
    return {wear=function(c) cl.wears[#cl.wears+1]=c; return true,'cl wear' end,off=function() return true,'cl off' end,
        restore=function() cl.restores=cl.restores+1 end,tick=function() cl.ticks=cl.ticks+1 end,
        stop=function() cl.stops=cl.stops+1 end,status=function() return 'closet: nothing worn' end,
        installed=function() return true end,game_look=function() end,previewing=function() return false end,
        choices=function() return {} end,plan=function() end,parts=function() return {} end,
        revert=function() return true end}
end}
-- coop character's wear (characters/wear.lua; characters/wear_test tests it): what new got, its ticks and stops. No
-- character is worn. It never runs: link.store here gives a name, not a file.
ch={ticks=0,stops=0}
package.loaded['characters.wear']={new=function(o)
    ch.o=o
    return {put=function(id) return true,'ch put '..id end,off=function() return true,'ch off' end,
        status=function() return true,'ch status' end,worn=function() end,
        tick=function() ch.ticks=ch.ticks+1 end,stop=function() ch.stops=ch.stops+1 end}
end}
-- coop closet thumbs (closet/thumbs.lua; closet/thumbs_test tests it): what new
-- got, its ticks and stops. No picture is there. It never runs: link.store here gives a name, not a file.
th={ticks=0,stops=0}
package.loaded['closet.thumbs']={FILE='coop-closet-thumbs.txt',FULL='full',fs={exists=function() return false end},prepare=function() end,framing_off=function() end,
    file=function(root,id,slot) return root..'\\closet-thumbs\\'..id..'\\'..slot..'.png' end,new=function(o)
    th.o=o
    return {run=function() return true,'th run' end,tick=function() th.ticks=th.ticks+1 end,
        stop=function() th.stops=th.stops+1 end,running=function() return false end}
end}
-- The closet's colour layer (closet/colour.lua; closet/colour_test tests it): what new
-- got, its ticks and stops. Every role is off. It never runs: link.store here gives a name, not a file.
co={ticks=0,stops=0}
package.loaded['closet.colour']={FILE='coop-closet-colour.txt',ROLES={'primary','secondary','accent','glow'},
    SWATCHES={},USE='Use: coop closet colour',new=function(o)
    co.o=o
    return {tick=function() co.ticks=co.ticks+1 end,stop=function() co.stops=co.stops+1 end,
        get=function() return 'off' end,set=function() return true,'co set' end,step=function() return true end,
        off=function() return true,'co off' end,painter=function() return function() return 0 end end,
        words=function() return '' end}
end}
-- The closet's shape layer (closet/shape.lua; closet/shape_test tests it): what new got,
-- its ticks and stops. No row, every value 0. It never runs: link.store here gives a name, not a file.
sh={ticks=0,stops=0}
package.loaded['closet.shape']={FILE='coop-closet-shape.txt',STEP=10,USE='Use: coop closet shape',new=function(o)
    sh.o=o
    return {tick=function() sh.ticks=sh.ticks+1 end,stop=function() sh.stops=sh.stops+1 end,
        rows=function() return {} end,get=function() return 0 end,set=function() return true,'sh set' end,
        step=function() return true end,off=function() return true,'sh off' end,
        painter=function() return function() return 0 end end}
end}
-- The closet's options layer (closet/options.lua; closet/options_test tests it): what new
-- got, its ticks and stops. No outfit has a kept value. It never runs: link.store here gives a name, not a file.
op={ticks=0,stops=0}
package.loaded['closet.options']={FILE='coop-closet-options.txt',USE='Use: coop closet option',new=function(o)
    op.o=o
    return {tick=function() op.ticks=op.ticks+1 end,stop=function() op.stops=op.stops+1 end,
        toggles=function() return {} end,variant=function() return 1 end,get=function() end,
        set=function() return true,'op set' end,set_variant=function() return true,'op variant' end,
        reset=function() return true,'op reset' end,off=function() return true,'op off' end,
        painter=function() return function() return 0 end,{} end}
end}
-- The closet's presets and favourites (closet/presets.lua; closet/presets_test tests it):
-- what new got. No preset and no favourite. It never reads: link.store here gives a name, not a file.
pr={}
package.loaded['closet.presets']={FILE='coop-closet-presets.txt',BACKUP='coop-closet-presets-v1.txt',
    USE='Use: coop closet preset',new=function(o)
    pr.o=o
    return {list=function() return {} end,is_fav=function() return false end,fav=function() return true,'pr fav' end,
        save=function() return 1,'pr save' end,wear=function() return true,'pr wear' end,
        delete=function() return true,'pr delete' end,rename=function() return true,'pr rename' end,
        overwrite=function() return true,'pr overwrite' end,choices=function() return nil end}
end}
-- The studio camera (closet/equip/camera.lua; closet/equip/camera_test tests it): what new got. Each of its fields
-- does nothing.
cc={}
package.loaded['closet.equip.camera']={FILE='coop-closet-studio.txt',new=function(o)
    cc.o=o
    return setmetatable({},{__index=function() return function() end end})
end}
-- The Equipment page's controller (closet/equip/page.lua; closet/equip/page_test tests it): what new got, shown()
-- (ce.shown), the words its pad, key and click got while it shows and what they answer then (ce.answer), its forgets
-- (ce.forgets).
ce={}
package.loaded['closet.equip.page']={TICK=0.1,new=function(o)
    ce.o,ce.shown,ce.answer,ce.pads,ce.keys,ce.clicks,ce.forgets=o,false,true,{},{},{},0
    local function got(list,w) if not ce.shown then return false end list[#list+1]=w; return ce.answer end
    return {shown=function() return ce.shown end,pad=function(w) return got(ce.pads,w) end,
        key=function(w) return got(ce.keys,w) end,click=function(b) return got(ce.clicks,b) end,
        tick=function() end,forget=function() ce.forgets=ce.forgets+1 end,stop=function() end,filter=function() return 'all' end,
        sorting=function() return ce.sorting==true end}
end}
-- The SBO menu's HUD entry (ui/kit/menu_hud.lua; ui/kit/menu_hud_test tests it): the keys its ticks got and its hides.
hu={keys={},hides=0}
package.loaded['ui.kit.menu_hud']={helpers=function(env) hu.env=env; return {} end,new=function()
    return {tick=function(key) hu.keys[#hu.keys+1]=key or 'none' end,hide=function() hu.hides=hu.hides+1 end}
end}
-- coop scene (story/scenes/scene.lua; scene_test tests it): what new got (log), its commands, restores, ticks and
-- stops, what a tick says; its scenes' words.
sc={}
package.loaded['story.scenes.scene']={new=function(o)
    sc.o=o
    return {SCENES={emil=true,orcal=true,lily=true},
        command=function(...) sc.cmds[#sc.cmds+1]={...}; return true,'sc '..tostring((...)) end,
        restore=function() sc.restores=sc.restores+1 end,
        tick=function() sc.ticks=sc.ticks+1; if sc.says then return table.unpack(sc.says) end end,
        stop=function() sc.stops=sc.stops+1 end}
end}
-- coop lines (story/scenes/lines.lua; lines_test tests it): what new got (log, say, ready), its commands, ticks and
-- stops, what a tick says.
ln={}
package.loaded['story.scenes.lines']={new=function(o)
    ln.o=o
    return {command=function(...) ln.cmds[#ln.cmds+1]={...}; return true,'ln '..tostring((...)) end,
        tick=function() ln.ticks=ln.ticks+1; if ln.says then return table.unpack(ln.says) end end,
        stop=function() ln.stops=ln.stops+1 end}
end}
-- coop gift (cutmenus/mailbox.lua; mailbox_test tests it): what new got, its commands, her gift lines, its ticks and
-- stops.
gf={}
package.loaded['cutmenus.mailbox']={new=function(o)
    gf.o=o
    return {command=function(...) gf.cmds[#gf.cmds+1]=table.pack(...); return true,'gf '..tostring((...)) end,
        receive=function(line) gf.received[#gf.received+1]=line end,tick=function() gf.ticks=gf.ticks+1 end,
        stop=function() gf.stops=gf.stops+1 end}
end}
-- coop glide (eve/glide.lua; glide_test tests it): what new got (log, slot), its commands, restores, ticks and
-- stops, what a tick says.
gl={}
package.loaded['eve.glide']={new=function(o)
    gl.o=o
    return {command=function(...) gl.cmds[#gl.cmds+1]={...}; return true,'gl '..tostring((...)) end,
        restore=function() gl.restores=gl.restores+1 end,
        tick=function() gl.ticks=gl.ticks+1; if gl.says then return table.unpack(gl.says) end end,
        stop=function() gl.stops=gl.stops+1 end,active=function() return gl.active==true end}
end}
-- coop emote (eve/emote.lua; emote_test tests it): what new got (log, ask, status), its commands, restores, ticks
-- and stops, what a tick says.
em={}
package.loaded['eve.emote']={new=function(o)
    em.o=o
    return {command=function(...) em.cmds[#em.cmds+1]=table.pack(...); return true,'em '..tostring((...)) end,
        restore=function() em.restores=em.restores+1 end,
        tick=function() em.ticks=em.ticks+1; if em.says then return table.unpack(em.says) end end,
        stop=function() em.stops=em.stops+1 end,
        sit=function(kind) return true,'em sit '..tostring(kind) end,active=function() return em.active==true end,
        preload=function() return true end,busy=function() return em.busy end}
end,
-- Two of its categories, for the emote wheel (eve/ui/wheel.lua; tests/lua/eve/ui/wheel_test.lua has them all).
CATEGORIES={{'Greetings',{{'salute','Salute'},{'wave','Hello_Selfie_L',true}},dir='PhotoMode/'},
    {'Cut',{{'kaligrab','M_Kali_Beta_Grab',true}},dir=''}}}
-- The races' driving (online/modes/race/drive.lua; drive_test tests it): what drive.new got, its restores.
dv={restores=0}
package.loaded['online.modes.race.drive']={new=function(o)
    dv.o=o
    return {name='drive',restore=function() dv.restores=dv.restores+1 end,active=function() return dv.active==true end}
end}
-- The bike's driving (vehicles/bike/drive.lua, its own copy of online/modes/race/drive.lua; vehicles/bike/drive_test
-- tests it): what drive.new got.
bdv={}
package.loaded['vehicles.bike.drive']={new=function(o)
    bdv.o=o
    return {name='bike drive'}
end}
-- The bike (vehicles/bike/ride.lua; vehicles/bike/ride_test tests it): what new got (o), the why of each toggle and
-- stop, its steers, slows and restores, its tunes; whether she rides, what a toggle answers (answer: ok and a line;
-- raise: an error), what a steer or a slow says (an end of the ride); what idle_part answers (idle_part), with the
-- address it got (idle_part_at); what pose_source answers (pose_source), with its address (pose_source_at); the last
-- stop's why at its leave (left).
bk={}
package.loaded['vehicles.bike.ride']={new=function(o)
    bk.o=o
    return {riding=function() return bk.riding==true end,
        idle_part=function(at) bk.idle_part_at=at; return bk.idle_part end,
        pose_source=function(at) bk.pose_source_at=at; return bk.pose_source end,
        toggle=function(why)
            bk.toggles[#bk.toggles+1]=why
            if bk.raise then error(bk.raise,0) end
            return table.unpack(bk.answer or {true,'On the bike: coop bike gets her off.'})
        end,
        stop=function(why) bk.stops[#bk.stops+1]=why end,leave=function() bk.left=bk.stops[#bk.stops] end,
        steer=function() bk.steers=bk.steers+1; if bk.says then return table.unpack(bk.says) end end,
        slow=function() bk.slows=bk.slows+1; if bk.slow_says then return table.unpack(bk.slow_says) end end,
        restore=function() bk.restores=bk.restores+1 end,status=function() return 'bike: preload ready' end,
        tune=function(name,value) bk.tunes[#bk.tunes+1]={name,value}; return true,'bk tune '..tostring(name) end}
end}
-- Gun mode (fight/gunmode/mode.lua; fight/gunmode/helpers_test and hosted_test test it): what new got (o), its
-- starts, its ticks, its restores, the why of each stop, the controllers its hook passed on, its toggles, whether the
-- rifle is out (out), what its hud build step got (hud), its gunshot count and clip (shot_n, shot_clip).
gm={}
package.loaded['fight.gunmode.mode']={new=function(o)
    gm.o=o
    return {tick=function() gm.ticks=gm.ticks+1 end,restore=function() gm.restores=gm.restores+1 end,
        start=function() gm.starts=gm.starts+1 end,out=function() return gm.out==true end,
        stop=function(why) gm.stops[#gm.stops+1]=why end,
        new_controller=function(pc) gm.controllers[#gm.controllers+1]=pc end,
        toggle_now=function() gm.toggles=gm.toggles+1 end,status=function() return 'gun mode off' end,
        hud=function(h) gm.hud=h end,shots=function() return gm.shot_n or 0,gm.shot_clip end}
end}
-- Other players' parked bikes (vehicles/bike/others.lua; vehicles/bike/others_test tests it): what new got (o), its
-- slows and restores, the why of its clear (cleared).
bo={}
package.loaded['vehicles.bike.others']={new=function(o)
    bo.o=o
    return {slow=function() bo.slows=bo.slows+1 end,restore=function() bo.restores=bo.restores+1 end,
        clear=function(why) bo.cleared=why end}
end}
-- The day/night cycle (world/daynight/daynight.lua; world/daynight/daynight_test tests it): what new got (o), each 250
-- ms pass's off, coop daynight's words.
dn={}
package.loaded['world.daynight.daynight']={new=function(o)
    dn.o=o
    return {slow=function(off) dn.slows[#dn.slows+1]=off end,status=function() return 'daynight: test' end,
        command=function(word,arg) dn.words[#dn.words+1]={word,arg}; return true,'dn '..word end}
end}
-- The weather (world/weather/weather.lua; world/weather/weather_test tests it): what new got (o), each 250 ms pass's
-- off, coop weather's words.
wx={}
package.loaded['world.weather.weather']={new=function(o)
    wx.o=o
    return {slow=function(off) wx.slows[#wx.slows+1]=off end,status=function() return 'weather: test' end,
        forecast=function() return 'weather: forecast' end,regions=function() return {} end,sky_bits=function() return false,127 end,
        command=function(word,a,b) wx.words[#wx.words+1]={word,a,b}; return true,'wx '..word end}
end}
-- The Doro race (online/modes/race/run.lua; race_test tests it): what race.new got, coop race's words, her race lines,
-- its ticks, slows, stops and keys, whether it is armed, what a tick or the key answers, a stop, a steer or a tick that
-- raises, its HUD; its steers and the native ticks made before the last one.
ra={}
package.loaded['online.modes.race.run']={new=function(o)
    ra.o=o
    return {command=function(sub,a,extra) ra.cmds[#ra.cmds+1]={sub,a,extra}; return true,'race '..tostring(sub) end,
        receive=function(text) ra.received[#ra.received+1]=text end,
        tick=function()
            ra.ticks=ra.ticks+1
            if ra.tick_raise then error(ra.tick_raise,0) end
            if ra.says then return table.unpack(ra.says) end
        end,
        steer=function()
            ra.steers,ra.steered_at=ra.steers+1,ticks
            if ra.steer_raise then error(ra.steer_raise,0) end
        end,
        slow=function() ra.slows=ra.slows+1 end,
        stop=function() ra.stops=ra.stops+1; if ra.raise then error(ra.raise,0) end end,
        key=function() ra.keys=ra.keys+1; return ra.key_ok,ra.key_why end,
        armed=function() return ra.armed==true end,hud=function(h) ra.hud=h end}
end}
-- Roxanne's choices (online/modes/nightop/roxanne.lua; roxanne_test tests them): what roxanne.new got (o), its ticks
-- (the last one's stopped) and stops, a booking cancel gives back (booked), a stop or a tick that raises.
rx={o=nil,ticks=0,stops=0,booked=nil,raise=nil}
package.loaded['online.modes.nightop.roxanne']={new=function(o)
    rx.o=o
    return {tick=function(stopped)
            rx.ticks,rx.stopped=rx.ticks+1,stopped
            if rx.tick_raise then error(rx.tick_raise,0) end
        end,
        stop=function() rx.stops=rx.stops+1; if rx.raise then error(rx.raise,0) end end,
        cancel=function() local b=rx.booked; rx.booked=nil; return b end}
end}
-- The Xion guard's lines (online/modes/nightop/guard_text.lua; guard_text_test tests it): what guard_text.new got (o),
-- its ticks.
gt={o=nil,ticks=0}
package.loaded['online.modes.nightop.guard_text']={new=function(o) gt.o=o; return {
    tick=function() gt.ticks=gt.ticks+1 end} end}
-- Lily's signal (world/maps/matrix13/quest/on_time.lua; world/maps/matrix13/quest/on_time_test tests it): what lily.new
-- got (o), its ticks (the last one's stopped), title calls, stops and commands.
ly={o=nil,ticks=0,stops=0,titles={},cmds={},talks={},holds={}}
package.loaded['world.maps.matrix13.quest.on_time']={new=function(o)
    ly.o=o
    return {tick=function(stopped) ly.ticks,ly.stopped=ly.ticks+1,stopped end,
        title=function(...) ly.titles[#ly.titles+1]=table.pack(...) end,
        stop=function() ly.stops=ly.stops+1 end,
        command=function(...) ly.cmds[#ly.cmds+1]=table.pack(...); return true,'ly '..tostring((...)) end,
        talk=function(...) ly.talks[#ly.talks+1]=table.pack(...); return true,'talk '..tostring((...)) end,
        hold=function(on) ly.holds[#ly.holds+1]=on; return true,'hold '..tostring(on) end}
end}
-- Lily's talks (world/maps/matrix13/quest/subtitles.lua; subtitles_test tests it): what new got (o), the kit hud, its
-- frame ticks.
ts={o=nil,hud=nil,ticks=0}
package.loaded['world.maps.matrix13.quest.subtitles']={new=function(o)
    ts.o=o
    return {hud=function(h) ts.hud=h end,tick=function() ts.ticks=ts.ticks+1 end}
end}
-- coop story (story/together/snapshot.lua; story/together/snapshot_test tests it): what new got (o), its commands, each
-- poll's world flag, what the next poll answers.
st={o=nil,cmds={},polls={},says=nil}
package.loaded['story.together.snapshot']={new=function(o)
    st.o=o
    return {command=function(...) st.cmds[#st.cmds+1]=table.pack(...); return true,'st '..tostring((...)) end,
        poll=function(world)
            st.polls[#st.polls+1]=world
            local says=st.says
            st.says=nil
            if says then return table.unpack(says) end
        end}
end}
-- recruiter.new's logger and on_ready, coop recruiter's arguments, its stops, ticks and auto spawn passes. The Join's
-- FName: index 4242.
rc_log,rc_ready,rc_runs,rc_stops,rc_ticks,rc_autos,rc_raise=nil,nil,{},0,0,0,nil
package.loaded['online.modes.nightop.recruiter']={JOIN='MultiplayTest_ZoneE_059',
    find_name=function(text) return 'FName '..text end,
    index_of=function(name) return name=='FName MultiplayTest_ZoneE_059' and 4242 or 0 end,new=function(log,on_ready)
    rc_log,rc_ready=log,on_ready
    return {run=function(sub,extra) rc_runs[#rc_runs+1]={sub,extra}; return true,'recruiter '..tostring(sub) end,
        stop=function() rc_stops=rc_stops+1; if rc_raise then error(rc_raise,0) end end,
        tick=function() rc_ticks=rc_ticks+1 end,auto=function() rc_autos=rc_autos+1 end}
end}
-- The SBO lobby (online/lobby/sbo.lua; online/lobby/sbo_test tests it): what new got (o), its console words called, its
-- sbo on calls, ticks, title passes, coop off calls, how many native asks there were at its last one, and what active()
-- says; what hall() says (sb.hall, nil: 'xion') and the last Private match asked (created: its request and room); the
-- hall lobby seats: the free seat within reach (sb.seat; seat_error: what near_seat raises), the seat EVE sits on
-- (sb.sitting), the last seat sat on (sat), the stand-ups asked (stands) and whether SB's interaction runs on EVE
-- (sb.busy); the arrival's hold: what unready() gives (sb.unready, nil: none); the lobby EVE stands in (sb.target).
sb={}
package.loaded['online.lobby.sbo']={OFF='the SBO lobby is off in coop-settings.txt (sbo_lobby=off)',new=function(o)
    sb.o=o
    local function word(name) return function() sb.calls[#sb.calls+1]=name; return true,'sb '..name end end
    return {enter=word('enter'),leave=word('leave'),status=word('status'),hop=word('hop'),back=word('back'),
        view=word('view'),view_set=word('view set'),
        seq=function(alias) sb.calls[#sb.calls+1]='seq '..tostring(alias); return true,'sb seq' end,
        to_menu=function() sb.to_menus=sb.to_menus+1 end,to_room=function() sb.to_rooms=sb.to_rooms+1 end,
        unready=function() return {table.unpack(sb.unready or {})} end,
        in_lobby=function() return sb.here end,
        active=function() return sb.active end,gate=function() return nil,'no zSBO_Lobby (fixture)' end,
        lobby_words=function() return 'hotel 47101_5096' end,hall=function() return sb.hall or 'xion' end,
        target=function() return sb.target end,
        create=function(request,room,minute)
            sb.created=request..' '..tostring(room)..(minute and ' '..minute or '')
            return true,'sb create'
        end,
        near_seat=function() if sb.seat_error then error(sb.seat_error,0) end return sb.seat end,
        seated=function() return sb.sitting end,busy=function() return sb.busy end,
        sit=function(seat) sb.sat=seat; return true,'sb sit' end,
        stand=function() sb.stands=sb.stands+1; return true,'sb stand' end,
        on_load=function() sb.on_loads=sb.on_loads+1 end,tick=function() sb.ticks=sb.ticks+1 end,
        title=function() sb.titles=sb.titles+1 end,off=function() sb.offs=sb.offs+1; sb.asked_at_off=#asked end}
end}
-- The lobby screens (online/lobby/ui/lobby.lua; online/lobby/ui/lobby_test tests them): what new got (o), its calls as
-- words (lb.calls; each frame's tick and each slow counted apart), the screen open ('menu', 'settings' or nil; refuse:
-- why open fails) and, while the leave question asks, its answer function (lb.ask).
lb={}
package.loaded['online.lobby.ui.lobby']={new=function(o)
    lb.o=o
    local function said(...)
        local w={}
        for i=1,select('#',...) do w[i]=tostring((select(i,...))) end
        lb.calls[#lb.calls+1]=table.concat(w,' ')
    end
    return {is_open=function() return lb.ask and 'popup' or lb.screen end,
        open=function(which)
            said('open',which)
            if lb.refuse then return false,lb.refuse end
            if not lb.screen then o.kit.input(true,'lobby',true) end
            lb.screen=which
            return true
        end,
        close=function() -- As the real one, the game's input given back.
            said('close')
            if lb.screen then o.kit.input(false,'lobby') end
            lb.screen,lb.ask=nil,nil
        end,
        nav=function(what) said('nav',what) end,
        popup=function(id,answer) said('popup',id); lb.ask=answer; return true end,
        count=function(left,now) said('count',left,now) end,
        stop_count=function() said('stop_count') end,
        room=function(on) said('room',on) end,
        slow=function() lb.slows=lb.slows+1 end,
        tick=function(now) lb.ticks[#lb.ticks+1]=now end,
        parts_check=function() said('parts'); return true,'lobby parts: 6 of 6 made (the log has each)' end}
end}
-- The Sessions screen (online/session/ui/sessions.lua; online/session/ui/sessions_test tests it): what new got (o), its
-- calls as words (ss.calls; each slow counted apart, with the shown it got), open or not (refuse: why open fails).
ss={}
package.loaded['online.session.ui.sessions']={new=function(o)
    ss.o=o
    local function said(...)
        local w={}
        for i=1,select('#',...) do w[i]=tostring((select(i,...))) end
        ss.calls[#ss.calls+1]=table.concat(w,' ')
    end
    return {is_open=function() return ss.open end,
        open=function()
            said('open')
            if ss.refuse then return false,ss.refuse end
            if not ss.open then o.kit.input(true,'sessions',true) end
            ss.open=true
            return true
        end,
        close=function() said('close'); if ss.open then o.kit.input(false,'sessions') end; ss.open=false end,
        nav=function(what) said('nav',what) end,
        slow=function(shown) ss.slows[#ss.slows+1]=shown end,
        tick=function() end,
        -- The pause menu's Online page's three: ss.texts (or an empty Public list) and ss.ask_ok their answers.
        enter=function() said('enter'); return true end,
        texts=function() return ss.texts or {tab='Public',refresh='Refresh',status='',footer='',rows={}} end,
        ask=function(what,i) said('ask',what,i); return ss.ask_ok~=false end}
end}
-- The Create a session screen (online/session/ui/create.lua; online/session/ui/create_test tests it), the same way:
-- cr.o, cr.calls, cr.slows, cr.open and cr.refuse. As the real one, it opens only once its last slow said a world shows
-- and the kit is up.
cr={}
package.loaded['online.session.ui.create']={new=function(o)
    cr.o=o
    local function said(...)
        local w={}
        for i=1,select('#',...) do w[i]=tostring((select(i,...))) end
        cr.calls[#cr.calls+1]=table.concat(w,' ')
    end
    return {is_open=function() return cr.open end,
        open=function()
            said('open')
            if cr.refuse then return false,cr.refuse end
            if not (cr.slows[#cr.slows] and o.kit.ready()) then
                return false,'Create a session opens in the game world only'
            end
            if not cr.open then o.kit.input(true,'create',true) end
            cr.open=true
            return true,'Create a session is open'
        end,
        close=function() said('close'); if cr.open then o.kit.input(false,'create') end; cr.open=false end,
        nav=function(what) said('nav',what) end,
        slow=function(shown) cr.slows[#cr.slows+1]=shown end,
        tick=function() end}
end}
-- The kit (ui/kit/kit.lua's Ui.kit; ui_kit_test tests it): its calls as words, its input on change only (as the kit
-- makes the engine call), every input asked counted; the menu's view built at once by a builder that keeps what each
-- text and row was last set to. kit_ready: its root is up; kit_whole: false while that root is a build whose look still
-- warms (nil: whole); kit_off: it turned off; kit_language: the game's culture, read only while on (once off the kit
-- gives the last one read). kit_slow_cost: the seconds its slow pass takes on the fake clock.
kit_calls,kit_opts,menu_view,kit_ready,kit_off,kit_paused,kit_language,kit_sounds={},nil,nil,false,false,false,nil,{}
language_reads=0 -- kit.language(): a game call.
menu_place,strip_view,kit_input,input_asks,input_refused=nil,nil,false,0,false -- refused: the kit turns off as it takes it.
kit_language_seen=nil
-- The groups' views by name; who holds the input (nil: the menu); the chat box's text and how often it was focused;
-- the code box's text.
kit_views,kit_holder,box_text,box_focuses,code_text={},nil,'',0,''
kit_order,kit_projects={},0 -- The groups in the order added; the projections asked (the partner marker's).
kit_shown={} -- Each group shown or not, as the kit keeps it.
kit_parts_ok,kit_parts=false,{} -- SB's widget parts: whether they can be made (and stay alive); those made.
FText=FText or function(s) return s end -- The engine's, the identity here.
FName=FName or function(s) return s end
function builder(group)
    local b={}
    function b.panel(x,y,w,h) b.bottom,b.right=y+h,x+w end
    local function gauge()
        local g={set=function() end,tint=function() end,turn=function() end}
        g.show=function(on) g.on=on end
        g.texture=function(t) g.t=t; return true end -- The guide's art.
        return g
    end
    for _,kind in ipairs({'image','dots','hp','shield','cubes','bar','shade'}) do b[kind]=gauge end
    function b.text(_,_,s)
        local t={s=s,on=true}
        t.set,t.color,t.show=function(v) t.s=v end,function(c) t.c=c end,function(on) t.on=on end
        return t
    end
    function b.field()
        if group=='code' then
            return {text=function() return code_text end,set=function(v) code_text=v end,focus=function() end,
                hint=function() end}
        end
        return {text=function() return box_text end,set=function(v) box_text=v end,
            focus=function() box_focuses=box_focuses+1 end,hint=function() end}
    end
    function b.row(x,_,w,cell)
        local r={right=x+w,cell=cell or 300,panel=b}
        r.set=function(l,v,st) r.l,r.v,r.st=l,v,st end
        r.hovered=function() return r.hover==true end
        return r
    end
    -- Its labels; keys: the icons asked, in order ('move enter escape'); icons: their views (on: shown); y: the row's
    -- top; bottom: the panel's.
    function b.hints(_,y,_,list)
        local out,keys={icons={}},{}
        for i,h in ipairs(list) do out[i],keys[i],out.icons[i]=b.text(0,0,h[2]),h[1],gauge() end
        out.keys,out.y,out.bottom=table.concat(keys,' '),y,b.bottom
        return out
    end
    return b
end
function said_kit(word) return function(...) kit_calls[#kit_calls+1]=table.concat({word,tostring((...))},' ') end end
package.loaded['ui.kit.kit']={kit=function(opts)
    kit_opts=opts
    return {add=function(name,place,build)
            kit_order[#kit_order+1]=name
            kit_shown[name]=place.shown==true
            kit_views[name]=build(builder(name))
            -- The SBO menu's body (its rows, detail and status lines) and its strip (tabs and title).
            if name=='sbo_menu_body' then assert(place.hit); menu_place,menu_view=place,kit_views[name] end
            if name=='sbo_menu' then strip_view=kit_views[name] end
        end,
        slow=function(up,title)
            kit_calls[#kit_calls+1]='slow '..tostring(up)..(title and ' title' or '')
            clock=clock+(kit_slow_cost or 0)
        end,
        tick=function() end,ready=function() return kit_ready and not kit_off end,
        whole=function() return kit_ready and not kit_off and kit_whole~=false end,
        view=function(name) return kit_ready and not kit_off and kit_views[name] or nil end,
        off=function() return kit_off end,
        show=function(name,on) -- As the kit: on change only.
            if (kit_shown[name]==true)==(on==true) then return end
            kit_shown[name]=on==true
            kit_calls[#kit_calls+1]='show '..name..' '..tostring(on)
        end,
        input=function(on,who) -- As the kit: each once, given back only by who holds it.
            if who==nil or who=='sbo_menu' then input_asks=input_asks+1 end
            if on and input_refused then kit_off=true; return end
            local word=' '..tostring(on)..(who and ' '..who or '')
            if on and not (kit_input and kit_holder==who) then kit_input,kit_holder=true,who
            elseif on or not kit_input or kit_holder~=who then return
            else kit_input=false end
            kit_calls[#kit_calls+1]='input'..word
        end,scale=said_kit('scale'),
        sounds=said_kit('sounds'),sound=function(name) kit_sounds[#kit_sounds+1]=name end,
        paused=function(always) return kit_paused and (always==true or not kit_off) end,
        language=function()
            language_reads=language_reads+1
            if not kit_off then kit_language_seen=kit_language end
            return kit_language_seen
        end,
        stop=said_kit('stop'),
        -- As the kit: the game's input given back now, no holder.
        reset=function(...) said_kit('reset')(...); kit_input,kit_holder=false,nil end,veil=said_kit('veil'),
        holding=function(who) return kit_input and (who==nil or kit_holder==who) end,click=said_kit('click'),
        azerty=function() return opts.uidev~=nil and opts.uidev()==2 end, -- SB's last keyboard (no language here).
        lost=function() local who=kit_lost; kit_lost=nil; return who~=nil,who end,
        move=function() end,fade=function() end,
        -- The emote wheel's (ui/kit/wheel.lua): the viewport, the mouse there (wh.mouse) and its centring.
        screen=function() return kit_ready and not kit_off and {w=3840,h=2160,s=0.5} or nil end,
        pointer=function() return wh.mouse[1],wh.mouse[2] end,
        centre_pointer=function() wh.centred=wh.centred+1; wh.mouse={1920,1080}; return true end,
        -- SB's widget parts (online/session/join.lua's popups, the menu's and the guide's key hints): while
        -- kit_parts_ok, each made is kept in kit_parts ({group=, class=, text=, actions={a1, a2}}) and alive. Else a
        -- popup is not in this build, so its kit fallback shows (join_test tests the popup itself), and a key hint
        -- cannot be made yet (the UI not up): its kind is never left out here, so a test turns the hints on and off.
        warm_part=function() end,
        part=function(group,class,_,_,_,_,fill)
            local short=class:match('[^.]+$')
            if not kit_parts_ok then
                return nil,'part '..short..(short=='WB_Common_IndicatorBtnDefault_C' and ': the UI is not up'
                    or ': not in this game build')
            end
            local p={group=group,class=class,actions={}}
            local w=setmetatable({SetText=function(_,t) p.text=t end,
                SetResourceAction=function(_,a) p.actions[1]=a end,
                SetResourceAction2=function(_,a) p.actions[2]=a end},
                {__index=function() return function() end end}) -- Any other call: nothing.
            if fill then fill(w) end
            kit_parts[#kit_parts+1]=p
            return {w=w}
        end,
        alive=function(rec) return kit_parts_ok and rec and rec.w or nil end,drop=function() end,refocus=function() end,
        project=function(anchor)
            kit_projects=kit_projects+1
            return {camera={X=0,Y=0,Z=0},rotation={Pitch=0,Yaw=0},fov=90,anchor=anchor,width=3840,height=2160}
        end}
end,THEME={text='white',grey='grey',teal='teal',error='red'}}
-- online/session/chat.lua's model calls as main.lua and the real view make them, each as its words (chat_test tests the
-- model and the view): a session (chat_active), her line given back for the screen, ours queued (chat_out: what take
-- gives).
chat_calls,chat_active,chat_out,chat_new={},false,{},nil
chat_feed=nil -- The model's lines: its notices, once a test asks for them (nil: none kept).
Chat=dofile('mod/StellarCoop/Scripts/online/session/chat.lua')
package.loaded['online.session.chat']={new=function(lines,on)
    chat_new={lines,on}
    local function spy(name,back)
        return function(...)
            local words={name}
            for i=1,select('#',...) do words[#words+1]=tostring((select(i,...))) end
            chat_calls[#chat_calls+1]=table.concat(words,' ')
            if back then return back(...) end
        end
    end
    local function system(text,now)
        if chat_feed then chat_feed[#chat_feed+1]={who='system',text=text,at=now,time='21:04'} end
    end
    return {session=spy('session'),fail=spy('fail'),clear=spy('clear'),system=spy('system',system),
        receive=spy('receive',function(name,text)
            return {who='partner',name=name,text=text,quick=tonumber(text:match('^\u{E000}([1-8]) ')),plain=(text:gsub('^\u{E000}%d? ?',''))}
        end),
        send=spy('send',function() return true end),active=function() return chat_active end,
        enable=function() end,lines=function() return chat_feed or {} end,take=function() return table.remove(chat_out,1) end}
end,view=Chat.view,clean=Chat.clean,wrap=Chat.wrap,entry=Chat.entry}
package.loaded.version='v9-test'
USAGE='Use: coop puppet | host [public|friends|invitation|closed] | invite | list [public|friends] | '
    ..'join [lobby id|code|row] | copy | '
    ..'allow|deny|remove|block <SteamID> | '
    ..'unblock <SteamID>|all | blocked | leave | '
    ..'match search <mode>|create <mode> [hour]|cancel|end|join <code>|leave | mute|unmute <SteamID> | '
    ..'status | report | mark [text] | where | near [metres] | travel host | loopback '
    ..'<delay ms> <jitter ms> <loss %>|off | record [off] | replay [off] | basesuit | look '
    ..'[cloth|dyes|effects|drone|sounds|faces on|off] | cns [reset] | wear [<name>|off [hair|suit]] | '
    ..'scene [emil|orcal|stop] | lines [<name>|stop] | '
    ..'emote [list|<name>|off] | bike [status|tune [<name> <value>]] | gun [status] | '
    ..'no [heal|rule|spawnpt|actor] | '
    ..'nightop [start [easy|normal|hard|nightmare] [noaggro|nomove]|stop|revive|shop|buy [<n> [count]]] | '
    ..'challenge [<name>|stop] | '
    ..'scoreattack [status|pick <challenge>] | '
    ..'fish [status|start [<minutes>]|stop] | '
    ..'photohunt [start [<minutes>]|stop|try [<row> ...]|status] | '
    ..'sp [status|host [public|friends|invitation|closed]|join|leave|invite|start <tier>|back|seeds|shop|buy <n|id>|pay] | '
    ..'tiers [on|off|pay|force <1-3|boss>] | raid [status|list|go <tier>|leave|spot] | '
    ..'recruiter [off] | '
    ..'gift [send <item> [count]|take [n]] | '
    ..'race record <name>|cp|save [laps]|cancel|start <name>|quit|match [status|pick <track>] | '
    ..'fight on|off|status|probe|test|record|replay|pilot|spawn | spectate on|off|status|test | '
    ..'quests on|off|status|probe|record|replay|force <number> | world on|off|status | teamshop | '
    ..'scenes on|off|status | guide | keys reset [<name>|all] | '
    ..'freeze <seconds>|off | ui reset|off | saves probe|convert|coop|main|refresh <0-4>|export <0-4> <0-4> | off'

-- The native part's pad export (coop_pad): each call hands back as many of its arguments as the next count queued
-- (q; 0 once empty), its event; calls: how often it was called; missing: an older DLL without it.
pd={q={},calls=0,missing=false}
-- The native part's emote wheel reads (coop_stick, coop_held, coop_fkey): each hands back that many of its arguments
-- (stick: the right stick's sector, held: 1 D-pad Left, 3 D-pad Right, 4 both, fkey: the F-key held); missing: an older DLL
-- without them.
wh={stick=0,held=0,fkey=0,missing=false,mouse={1920,1080},centred=0}
-- The native part's pad reads for the closet: coop_padbits hands back 1 + bits of its 16 arguments (bits: 1 X, 2 L3, 4
-- R3, 8 Back), coop_levels the next of levels in turn of its 390 (1 + 65 * which + the level, closet/keys.h's pad_level); calls:
-- coop_levels' calls; missing: an older DLL without them.
pr={bits=0,levels={},calls=0,missing=false}
-- The native part's held keys for the closet camera: coop_keys hands back 1 + bits of its 1024 arguments (bits: 1 right
-- mouse, 2 middle mouse, 4 Shift, 8 I, 16 J, 32 K, 64 L, 128 U, 256 O, 512 left mouse); missing: an older DLL without it.
kh={bits=0,missing=false}
-- The native part's mouse wheel for the closet camera: coop_wheel hands back 65 + notches of its 130 arguments (up
-- positive, -64 to 64); missing: an older DLL without it.
mw={notches=0,missing=false}
-- The native part's held menu keys: coop_nav hands back 1 + bits of its 4 arguments (1 up, 2 down); missing: an older
-- DLL without it.
nk={bits=0,missing=false}
-- The native part's Up and Down arrow presses: coop_navpress hands back answer of its 290 arguments (2 + up + 17 *
-- down; 1 not in front or no subclass); missing: an older DLL without it.
np={answer=2,missing=false}
-- The native part's left mouse button presses: coop_clicks hands back answer of its 18 arguments (2 + the presses; 1
-- not in front or no subclass); missing: an older DLL without it.
lc={answer=2,missing=false}
-- coop_navdrop (1 argument, answers 1): drops counts its calls; missing: an older DLL without it.
nd={drops=0,missing=false}
-- The native part's pause menu close (coop_pause_close): each call hands back answer of its three arguments (1 closed,
-- 2 no pause menu, 3 off); calls: how often it was called; missing: an older DLL without it.
pc={answer=1,calls=0,missing=false}
-- The native part's Online and Shop page entries (coop_pause_enter, coop_pause_enter_shop), tab read (coop_pause_page)
-- and asked tab (coop_pause_asked): each call hands back answer of its 5, 5, 13 or 10 arguments (enter: 1 entered to 5
-- off; page: 1 to 10 the tab, 11 other, 12 no pause menu, 13 off; asked: 9 or 10, 0 none); calls: how often it was
-- called; missing: an older DLL without it.
pe={answer=1,calls=0,missing=false}
ps={answer=1,calls=0,missing=false}
pp={answer=12,calls=0,missing=false}
pa={answer=9,calls=0,missing=false}
-- The native part's closet hold (coop_equip_hold_off, _all, _camera, _pick, coop_equip_top_on, _off,
-- coop_equip_sticks_on, _off): each call hands
-- back answer of its 2 arguments (1 set, 2 off); coop_equip_top_read top of its 18; names: the exports called, in
-- order; missing: an older DLL without them.
eh={answer=1,names={},missing=false,top=2}
-- The native part's open of the pause menu on Equipment (coop_pause_open_equip): answer of its 4 arguments (1 opened,
-- 2 shown, 3 locked, 4 off); calls: how often it was called; missing: an older DLL without it.
po={answer=1,calls=0,missing=false}
-- The native part's read of the game's equipped items for the closet (coop_closet_sb): one character of text a call
-- (1 + its byte of 129 arguments), 1 at its end; off: 0 back; missing: an older DLL without it.
cs={text='5=BS_05:0 8=- 10=- 11=-',off=false,missing=false,at=0}
-- source: the chunk name main.lua gets instead of its path in the repository, as UE4SS gives it ('@<path>'), which sets
-- the mod folder.
function load_main(with_native,no_folder,source)
    native_ok=with_native
    package.loadlib=function(_,name)
        if not native_ok then return nil,'no dll' end
        if name=='coop_tick' then return function() ticks=ticks+1; return 0 end end
        if name=='coop_pause_close' then
            if pc.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==3,'Three arguments: the most the native part hands back')
                pc.calls=pc.calls+1
                return table.unpack({...},1,pc.answer)
            end
        end
        local pause_fakes={coop_pause_enter={pe,5},coop_pause_enter_shop={ps,5},coop_pause_page={pp,13},
            coop_pause_asked={pa,10},coop_pause_open_equip={po,4}}
        if pause_fakes[name] then
            local fake,most=table.unpack(pause_fakes[name])
            if fake.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==most,name..': '..most..' arguments, the most it hands back')
                fake.calls=fake.calls+1
                return table.unpack({...},1,fake.answer)
            end
        end
        if name=='coop_closet_sb' then
            if cs.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==129,name..': 129 arguments, the most it hands back')
                if cs.off then return end
                cs.at=cs.at+1
                if cs.at>#cs.text then cs.at=0; return (...) end
                return table.unpack({...},1,1+cs.text:byte(cs.at))
            end
        end
        if name=='coop_equip_top_read' then
            if eh.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==18,name..': 18 arguments, the most it hands back')
                eh.names[#eh.names+1]=name
                return table.unpack({...},1,eh.top)
            end
        end
        if name:find('^coop_equip_hold_') or name:find('^coop_equip_top_') or name:find('^coop_equip_sticks_') then
            if eh.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==2,name..': 2 arguments, the most it hands back')
                eh.names[#eh.names+1]=name
                return table.unpack({...},1,eh.answer)
            end
        end
        if name=='coop_stick' or name=='coop_held' or name=='coop_fkey' then
            if wh.missing then return nil,'not exported' end
            local word,most=name:match('_(%a+)$'),({coop_stick=73,coop_held=4,coop_fkey=13})[name]
            return function(...)
                assert(select('#',...)==most,name..': '..most..' arguments, the most it hands back')
                return table.unpack({...},1,wh[word])
            end
        end
        if name=='coop_padbits' or name=='coop_levels' then
            if pr.missing then return nil,'not exported' end
            local most=name=='coop_padbits' and 16 or 390
            return function(...)
                assert(select('#',...)==most,name..': '..most..' arguments, the most it hands back')
                if name=='coop_padbits' then return table.unpack({...},1,1+pr.bits) end
                pr.calls=pr.calls+1
                return table.unpack({...},1,pr.levels[(pr.calls-1)%6+1])
            end
        end
        if name=='coop_nav' then
            if nk.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==16,'coop_nav: 16 arguments, the most it hands back')
                return table.unpack({...},1,1+nk.bits)
            end
        end
        if name=='coop_navdrop' then
            if nd.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==1,'coop_navdrop: 1 argument')
                nd.drops=nd.drops+1
                return ...
            end
        end
        if name=='coop_clicks' then
            if lc.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==18,'coop_clicks: 18 arguments, the most it hands back')
                return table.unpack({...},1,lc.answer)
            end
        end
        if name=='coop_navpress' then
            if np.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==290,'coop_navpress: 290 arguments, the most it hands back')
                return table.unpack({...},1,np.answer)
            end
        end
        if name=='coop_wheel' then
            if mw.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==130,'coop_wheel: 130 arguments, the most it hands back')
                return table.unpack({...},1,65+mw.notches)
            end
        end
        if name=='coop_keys' then
            if kh.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==1024,'coop_keys: 1024 arguments, the most it hands back')
                return table.unpack({...},1,1+kh.bits)
            end
        end
        if name=='coop_pad' then
            if pd.missing then return nil,'not exported' end
            return function(...)
                assert(select('#',...)==15,'Fifteen arguments: the most the native part hands back')
                pd.calls=pd.calls+1
                return table.unpack({...},1,table.remove(pd.q,1) or 0)
            end
        end
        return true
    end
    pd.q,pd.calls,pc.calls,kit_lost={},0,0,nil
    pe.calls,pp.calls,ps.calls,pa.calls,po.calls=0,0,0,0,0
    eh.names={}
    wh.stick,wh.held,wh.fkey,wh.mouse,wh.centred=0,0,0,{1920,1080},0
    pr.bits,pr.levels,pr.calls=0,{1+32,1+65+32,1+130,1+195},0 -- At rest: the sticks centred, the triggers let go.
    kh.bits=0
    printed,handler,loops,asked,huds,sessions,ticks,active,withdrawn,captured,states={},nil,{},{},{},{},0,false,{},{},{}
    pausetabs,popup_asks,closet_asks,look_asks={},{},{},{}
    state_names={} -- link.state's mod_names argument, each call.
    state_sounds={} -- link.state's sounds look, each call.
    state_collides={} -- link.state's collide (the solid partner on, outside an SBO session), each call.
    settles=0 -- link.settle() calls: the end of each 250 ms pass and the top of each frame.
    photos,veils,photo_veils={},{},{}
    queued,binds,the_notice,probe,probe_runs,probe_ticks={},{},nil,nil,{},0
    rc_log,rc_ready,rc_runs,rc_stops,rc_ticks,rc_autos=nil,nil,{},0,0,0
    sb.o,sb.calls,sb.on_loads,sb.ticks,sb.titles,sb.offs,sb.asked_at_off,sb.active=nil,{},0,0,0,0,nil,false
    sb.to_menus,sb.to_rooms,sb.here,sb.hall,sb.created,sb.unready=0,0,false,nil,nil,nil
    sb.target=nil
    hooks,news,fades.calls={},{},{}
    gm.o,gm.ticks,gm.controllers,gm.toggles,gm.restores,gm.stops,gm.out,gm.hud,gm.starts=nil,0,{},0,0,{},nil,nil,0
    sb.seat,sb.seat_error,sb.sitting,sb.sat,sb.stands,sb.busy=nil,nil,nil,nil,0,false
    lb.o,lb.calls,lb.screen,lb.ask,lb.refuse,lb.slows,lb.ticks=nil,{},nil,nil,nil,0,{}
    ss.o,ss.calls,ss.open,ss.refuse,ss.slows,ss.texts,ss.ask_ok=nil,{},false,nil,{},nil,nil
    cr.o,cr.calls,cr.open,cr.refuse,cr.slows=nil,{},false,nil,{}
    link_match,link_round,link_me,link_owner,link_uidev=nil,nil,nil,nil,nil
    rx.o,rx.ticks,rx.stops,rx.booked,rx.raise,rx.tick_raise,rx.stopped=nil,0,0,nil,nil,nil,nil
    gt.o,gt.ticks=nil,0
    nr.o,nr.runs,nr.chs,nr.ticks,nr.stops=nil,{},{},0,{}
    gr.o,gr.ticks,gr.tests,gr.owns,gr.cuts,gr.wire,gr.cut=nil,{},0,{},{},nil,nil
    sp.o,sp.ticks,sp.frames,sp.switches,sp.watching=nil,{},0,{},false
    dr.calls,dr.restores,dr.ticks,dr.ghost,dr.ghost_log={},0,0,nil,nil
    lv.o,lv.cmds,lv.restores,lv.ticks,lv.stops,lv.says,lv.filming,lv.shown=nil,{},0,0,0,nil,nil,nil
    li.o,li.cmds,li.ticks,li.stops,li.says,li.raise=nil,{},0,0,nil,nil
    gd.o,gd.cmds,gd.ticks,gd.stops,gd.says=nil,{},0,0,nil
    td.o,td.cmds,td.ticks,td.stops,td.says=nil,{},0,0,nil
    mx.o,mx.folder,mx.cmds,mx.ticks,mx.stops,mx.says,mx.titles=nil,nil,{},0,0,nil,{}
    ly.o,ly.ticks,ly.stops,ly.titles,ly.cmds,ly.stopped,ly.talks,ly.holds=nil,0,0,{},{},nil,{},{}
    ts.o,ts.hud,ts.ticks=nil,nil,0
    st.o,st.cmds,st.polls,st.says=nil,{},{},nil
    cs.o,cs.cmds=nil,{}
    dm.o,dm.cmds,dm.stops,dm.asked_at_stop=nil,{},0,nil
    gf.o,gf.cmds,gf.received,gf.ticks,gf.stops=nil,{},{},0,0
    wr.o,wr.cmds,wr.restores,wr.ticks,wr.stops,wr.says=nil,{},0,0,0,nil
    sc.o,sc.cmds,sc.restores,sc.ticks,sc.stops,sc.says=nil,{},0,0,0,nil
    ln.o,ln.cmds,ln.ticks,ln.stops,ln.says=nil,{},0,0,nil
    gl.o,gl.cmds,gl.restores,gl.ticks,gl.stops,gl.says=nil,{},0,0,0,nil
    em.o,em.cmds,em.restores,em.ticks,em.stops,em.says,em.active,em.busy=nil,{},0,0,0,nil,nil,nil
    bk.o,bk.riding,bk.toggles,bk.stops,bk.steers,bk.slows,bk.restores,bk.tunes,bk.left=nil,false,{},{},0,0,0,{},nil
    bk.answer,bk.raise,bk.says,bk.slow_says,bk.idle_part,bk.idle_part_at=nil,nil,nil,nil,nil,nil
    bk.pose_source,bk.pose_source_at=nil,nil
    bo.o,bo.slows,bo.restores,bo.cleared=nil,0,0,nil
    dr.active,gl.active=nil,nil
    dn.o,dn.slows,dn.words=nil,{},{}
    wx.o,wx.slows,wx.words=nil,{},{}
    ra.o,ra.cmds,ra.received,ra.ticks,ra.slows,ra.stops,ra.keys,ra.armed,ra.hud={},{},{},0,0,0,0,false,nil
    ra.tick_raise,ra.steer_raise=nil,nil
    ra.steers,ra.steered_at,dv.restores=0,nil,0
    kit_calls,kit_opts,menu_view,kit_ready,kit_off,kit_paused,kit_language,kit_sounds={},nil,nil,false,false,false,nil,{}
    menu_place,strip_view,kit_input,input_asks,kit_language_seen=nil,nil,false,0,nil
    kit_views,kit_holder,box_text,box_focuses,said_lines,say_refusal,chat_out,code_text={},nil,'',0,{},nil,{},''
    kit_order,kit_projects,her_anchor,markers,mate_v,kit_shown={},0,nil,{},nil,{}
    fake_link.Q={notes={}}
    local chunk
    if no_folder or source then -- no_folder: a chunk name with no Scripts folder in it, the mod folder unknown.
        local f=assert(io.open('mod/StellarCoop/Scripts/main.lua','rb'))
        chunk=assert(load(f:read('a'),source or '=main.lua'))
        f:close()
    else chunk=assert(loadfile('mod/StellarCoop/Scripts/main.lua')) end
    chunk()
end
function last() return printed[#printed] end
function coop(...) assert(handler(nil,{...})==true); flush() end
function logged(text) return table.concat(printed,'|'):find('[StellarCoop] '..text..'\n',1,true)~=nil end

-- Shared by the test files: the status text with no slot line (plain), with one (with_slot) and on a co-op save (COOP);
-- the refusals off a co-op save; the notices said over some 250 ms passes; the co-op menu's keys and rows.
plain=status_text
function with_slot(line) return 'mod=v proto=3 steam=ready\nlink=none lobby=0\nengine=on\n'..line..'last=#1 ready\n' end
STOP='[StellarCoop] STOP: coop no runs only on a co-op save (INSTALL.md: Co-op saves); now '
RC_STOP='[StellarCoop] STOP: coop recruiter runs only on a co-op save (INSTALL.md: Co-op saves); now '
COOP=with_slot('slot=coop index=4 marker=4\n')
function fight_notices_since(n)
    local out={}
    for i=n+1,#said do
        if said[i]:find('^Shared enemies') or said[i]:find('nnemis partagés') then out[#out+1]=said[i] end
    end
    return out
end
function fight_tick(text,ticks)
    fight_text=text
    local n=#said
    for _=1,ticks or 1 do loops[2].f() end
    return table.concat(fight_notices_since(n),'|')
end
function fight_step(text) return fight_tick(text,21) end -- Past the 5 s between two notices of what is missing.
function paks_tick(v)
    paks_v=v
    local n,out=#said,{}
    loops[2].f()
    for i=n+1,#said do if said[i]:find('.pak',1,true) then out[#out+1]=said[i] end end
    return table.concat(out,'|')
end
-- One loop with link.paks() and link.mods() as given: the notices about mods said, in the menu's words.
function mods_tick(paks,mods)
    paks_v,mods_v=paks,mods
    local n,out=#said,{}
    loops[2].f()
    for i=n+1,#said do if said[i]:find('mod',1,true) then out[#out+1]=said[i] end end
    return table.concat(out,'|')
end
-- One loop with link.dlcs() as given: the DLC notices said, in the menu's words.
function dlcs_tick(v)
    dlcs_v=v
    local n,out=#said,{}
    loops[2].f()
    for i=n+1,#said do if said[i]:find('DLC',1,true) then out[#out+1]=said[i] end end
    return table.concat(out,'|')
end
-- One 250 ms pass with link.cycles() as given: every line said in it, in the menu's words, joined by '|'.
function cycles_tick(mine,list)
    cycles_mine,cycles_list=mine,list
    local n,out=#said,{}
    loops[2].f()
    for i=n+1,#said do out[#out+1]=said[i] end
    return table.concat(out,'|')
end
function key(k,modifier) press(k,modifier); flush() end
-- The SBO menu's tabs as the strip draws them (its kit texts: SB's tab parts are never made here), joined by '|', '*'
-- after the active (teal) one.
function tabs()
    local out={}
    for _,t in ipairs(strip_view.tabs) do if t.s~='' then out[#out+1]=t.s..(t.c=='teal' and '*' or '') end end
    return table.concat(out,'|')
end
function tab(label) -- E until that tab is the active one.
    for _=1,6 do if tabs():find(label..'*',1,true) then return end key('E') end
    error('no tab '..label)
end
-- The Settings tab is the active one: its section list is drawn (the other tabs clear it as they leave). In any
-- language, unlike its tab's word.
local function settings_shown()
    for _,r in ipairs(menu_view.list) do if r.l and r.l~='' then return true end end
    return false
end
local function drawn(rows) -- The rows drawn, 'label|value|state', blank slots left out.
    local out={}
    for _,r in ipairs(rows) do if r.l and r.l~='' then out[#out+1]=r.l..'|'..r.v..'|'..r.st end end
    return table.concat(out,'\n')
end
-- The rows drawn: on the Settings tab its rows on the right (side), else the main rows.
function screen() return drawn(settings_shown() and menu_view.side or menu_view.rows) end
function sections() return drawn(menu_view.list) end -- The Settings tab's sections on the left.
-- The label and value of the row with the focus. On the Settings tab, with no row on the right focused (the cursor in
-- the section list), the focused section's label.
function focus()
    for _,r in ipairs(settings_shown() and menu_view.side or menu_view.rows) do
        if r.st=='focus' then return r.l,r.v end
    end
    if settings_shown() then for _,r in ipairs(menu_view.list) do if r.st=='focus' then return r.l,r.v end end end
end
function to(label) -- Down until that row has the focus.
    for _=1,80 do if focus()==label then return end key('DOWN_ARROW') end
    error('no row '..label)
end
function kit_said(word) for i=#kit_calls,1,-1 do if kit_calls[i]==word then return i end end end
function quarter() clock=clock+0.25; loops[2].f() end
function fed() return chat_calls[#chat_calls]:match('^system (.-) [%d.]+$') end -- The newest in the feed.
