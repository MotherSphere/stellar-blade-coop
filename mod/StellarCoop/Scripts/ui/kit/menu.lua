-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The SBO menu's actions (ui/kit/hub.lua forwards set, reset, act, away and bind here): ui/kit/model.lua's rows run
-- with no screen of their own. The SBO menu's tabs (ui/kit/hub_online.lua, hub_settings.lua, hub_help.lua) and the
-- pause menu's Online page (ui/kit/online_page.lua) run their rows through act, away and bind, so every screen changes
-- a value and runs a row with the same code. A setting changed rewrites its own line of coop-settings.txt
-- (core/link.lua keeps the file as it was as coop-settings.old.txt) and applies at once, except the reload rows of
-- ui/kit/model.lua (name_tag, gun_mode and gun_key), which wait for the next load. A key row takes a key pressed
-- (bind), checked against the other keys, or with Enter its default again; Reset all keys puts every key back, in
-- effect at once except gun_key: gun mode reads it at its next load only (fight/gunmode/mode.lua). Leave and Remove
-- <name> (a player let in who is not our Steam friend) ask for a second Select in model.lua; act answers the question's
-- note. A mute row runs coop mute or coop unmute; Copy my code asks the native part to copy our join
-- code; Chat, Join with a code, Find a session and Guide (away) open the chat's box, the code box
-- (online/session/join.lua), the Sessions screen (online/session/ui/sessions.lua) or the first-launch guide
-- (ui/kit/guide.lua). No engine call here: the kit makes them.
local M=require('ui.kit.model')
local Link=require('core.link')
local T=require('ui.text')
local Join=require('core.line')
local Menu={}
local KEYS={'menu_key','host_key','status_key','leave_key','follow_key','race_key','bike_key','emote_key','closet_key'}
local ROW={} -- Options rows by setting name.
for _,row in ipairs(M.OPTIONS) do if row.key then ROW[row.key]=row end end
-- o: {kit=ui.kit.kit's, link=, settings= (main.lua's, changed in place), look= (the ghost's), puppet=,
-- run=function(name, arg) -> ok, message (main.lua's: the console's checks and log line), log=,
-- chat=online/session/chat.lua's view or nil, code=online/session/join.lua's code box, guide=ui/kit/guide.lua's,
-- sessions=online/session/ui/sessions.lua's}. Returns {set, reset, act, away, bind}.
function Menu.new(o)
    local kit,link,settings=o.kit,o.link,o.settings
    local self,note,values,words={},nil,{},T.en
    local function stranger(ctx) return Join.name(ctx.stranger.name) or words.ask.someone end
    -- A change in effect, from the file now written: every key (the file may hold another clash; key nil: all reset),
    -- else the one setting.
    local function apply(text,key)
        local s=Link.parse_settings(text)
        for _,k in ipairs((not key or key:find('_key$')) and KEYS or {key}) do settings[k]=s[k] end
        if o.look[key]~=nil then
            o.look[key]=s[key]
            o.puppet.rebuild('look')
        end
        if key=='ui_scale' then kit.scale(s.ui_scale) elseif key=='ui_sounds' then kit.sounds(s.ui_sounds)
        elseif key=='ui_language' then
            local culture=kit.language()
            words=T.pick(culture,s.ui_language)
        end
    end
    -- A setting's new value, or every key at its default with key nil: its line rewritten in the file as it is now
    -- (D-UI4), then in effect or, for the one read at a load only, said so. true, or false, why in English and the
    -- note in the player's words (the Create a session screen shows it too).
    local function set(key,text)
        local file=link.settings_text()
        if not file then note=words.unreadable; return false,'coop-settings.txt cannot be read',note end
        local what=key and key..'='..text or 'every key at its default'
        local new,why
        if key then new,why=M.write(file,key,text) else new,why=M.reset_keys(file) end
        local saved=new~=nil
        if saved then saved,why=link.write_settings(new) end
        if not saved then
            note=words.not_saved:format(tostring(why))
            o.log('menu: '..what..' not saved: '..tostring(why))
            return false,'not saved: '..tostring(why),note
        end
        values=M.read(new)
        o.log('menu: '..what..' saved in coop-settings.txt')
        if ROW[key or ''] and ROW[key].reload then note=words.reload else apply(new,key) end
        return true
    end
    self.set=set -- The lobby's settings screen (online/lobby/ui/lobby.lua, through main.lua) writes the same way.
    -- A row run in place, as model.lua's select or change gave it (confirm_leave, confirm_remove, confirm_reset_keys,
    -- confirm_host, reset_keys, set, remove, mute, leave, report, copy; host and invite from the Online page only):
    -- true or false, then the note in the player's words or nil. Any other action: false, the note left as it was.
    local function here(action,key,text,ctx)
        note=nil
        local ok,message=true,nil
        if action=='confirm_leave' then note=words.confirm_leave
        elseif action=='confirm_remove' then note=words.confirm_remove:format(stranger(ctx))
        elseif action=='confirm_reset_keys' then note=words.confirm_reset_keys
        elseif action=='confirm_host' then note=words.confirm_host
        elseif action=='reset_keys' then ok=set()
        elseif action=='set' then ok=set(key,text)
        elseif action=='remove' then ok,message=o.run('remove',ctx.stranger.id)
        -- Her chat lines dropped, or heard again, for the game run.
        elseif action=='mute' then ok,message=o.run(text and 'unmute' or 'mute',key)
        -- The Online page hosts here with the Create a session screen's request: online/session/wiring.lua's create
        -- act runs M.run('host',a.host) with Who can join's value in effect (create_model.lua's Start).
        elseif action=='host' then ok,message=o.run('host',M.values(settings).who_can_join)
        -- Invite: Steam's overlay, no screen of ours.
        elseif action=='leave' or action=='report' or action=='copy' or action=='invite' then
            ok,message=o.run(action)
            if ok and action=='report' then note=words.report end
        else return false end
        if not ok and message then note=message end
        return ok,note
    end
    -- A row of M.AWAY, once the menu is closed: the chat's box, the code box, the Sessions screen (in place of the
    -- menu), the guide, coop host or coop invite.
    local function away(action)
        if action=='chat' then return o.chat.open()
        elseif action=='join_code' then return o.code.open()
        elseif action=='find' then
            local ok,why=o.sessions.open()
            if not ok then o.log('menu: no Sessions screen: '..why) end
            return
        elseif action=='guide' then
            local ok,message=o.guide.open()
            return o.log((ok and 'menu: ' or 'menu: no guide: ')..message)
        end
        return o.run(action)
    end
    -- A key pressed (keybind.text's: 'Shift+F7', 'Enter') for key setting key: true when taken as its new key (Enter:
    -- its default), then whether it was written; false when refused, the note in the menu's words.
    local function rebind(key,name)
        local action,a,b=M.rebind(values,key,name)
        if action then return true,set(a,b) end
        if a=='clash' then note=words.clash:format(words.row[b] or b)
        else note=a=='F10 opens the console' and words.f10 or words.keys end
        return false
    end
    -- The words and the values now, read at each call.
    local function fresh()
        local culture=kit.language()
        words=T.pick(culture,settings.ui_language)
        values=M.read(link.settings_text() or '')
    end
    -- The SBO menu's tabs and the pause menu's Online page run their rows with these. act: here's answer. away: a row
    -- of M.AWAY, or report (here's answer), once the screen that asked closed and the game runs. bind: taken, written
    -- and the note.
    function self.act(action,key,text,ctx) fresh(); return here(action,key,text,ctx) end
    function self.away(action)
        fresh()
        if action=='report' then return here('report') end
        return away(action)
    end
    function self.bind(key,name)
        fresh()
        note=nil
        local taken,ok=rebind(key,name)
        return taken,ok,note
    end
    -- coop keys reset: one key setting back to its default, as Enter while its row waits for a key, or every key with
    -- key nil, as the Reset all keys row; true and the keys now, or false and why, in English.
    function self.reset(key)
        local file=link.settings_text()
        if not file then return false,'coop-settings.txt cannot be read' end
        values=M.read(file)
        local a,b
        if key then
            local action
            action,a,b=M.rebind(values,key,'Enter')
            if not action then
                return false,key..' stays '..values[key]..': its default is '..b..'\'s key now; change '..b
                    ..' first, or type coop keys reset all'
            end
        end
        local ok,why=set(a,b)
        if not ok then return false,why end
        local now={}
        for _,k in ipairs(key and {key} or KEYS) do now[#now+1]=k..'='..values[k] end
        return true,table.concat(now,' ')..(key and '' or ': every key at its default')
    end
    return self
end
return Menu
