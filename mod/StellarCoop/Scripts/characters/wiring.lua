-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/): coop character, which hands its words to M.characters, the wear of a
-- characters/roster.lua row on EVE (characters/wear.lua), logging [CH] lines. It is built with the Steam link only:
-- its choice lives in coop-character.txt and it reads the status line's theater= field. main/pass.lua runs its tick;
-- coop off stops it. It reads the closet's worn() and coop wear's worn() (module eve) at each call: while either is on,
-- the wear puts no character on. coop character goes through characters/front.lua: a notice on screen for each
-- answer (ui/text's characters words), and a Stellar Closet look set aside first through the closet's exports
-- (choices, off, wear; characters/aside.lua, kept in coop-character-closet.txt) and worn again at coop character off.
-- An off module's stub reads nil: it holds nothing. The stage's DLL calls (coop character stage on|off) go through
-- M.characters too: its tick runs wear's tick, then the stage's (the leave asked again, the menu show), then the
-- character creator's, then the arrival's, each in its own M.guarded (an error in one stops none of the others); its
-- stop closes the creator, gives EVE's look back on the stage and leaves it, then runs wear's stop.
-- The character creator (M.character_creator, characters/ui/creator_view.lua over characters/ui/creator.lua) is built
-- at main/ui.lua's step creator with the Steam link only; coop character pick and the Online page's row
-- (M.character_block) open it on the Character tab. Its
-- guards are read here and passed to the model as functions: EVE in the world, no map load, no cutscene, no photo
-- mode, the game not paused, no fight, nothing of busy_of on, no match, no black hold of the lobby's arrival, no other
-- screen of ours and no other holder of the game's input. Its pick goes to coop-creator.txt, to the SBO server
-- (online.mmo's realm) when signed in, then on EVE through coop character.
-- characters/arrival.lua opens the creator at the first Online arrival with no character stored, fills or follows the
-- server's row, all from the tick. M.character_look() is the worn row's look (0 for EVE): the tick gives it to the
-- realm (online.mmo's realm.look) at its first tick, then at each change.
-- A refused open says one of ui/text's characters.creator notices (notice): no_stage when the map has no menu stage,
-- busy when the stage is taken, later for every other reason. The arrival says only no_stage. The English reason
-- stays in the log. An open from the Online page that finds the stage busy is asked again at each characters tick for
-- Stage.WAIT s before it says busy: SB's menu close FUN_141f89760 calls SB's leave wrapper FUN_1422aa2a0 (call at
-- 0x141f89abd), so the stage is at state 1 until the studio's next Tick runs its finalizer FUN_1424c6880 (build
-- 26123051, characters/stage.lua and native/src/characters/stage.h).
local Roster=require('characters.roster')
local Stage=require('characters.stage')
local made={} -- new's stage and front, for the build step.
local NEAR=3000 -- cm: an engaged enemy that near is a fight (the old closet menu's Menu.NEAR).
-- characters' copy of closet/wiring.lua's busy_of.
-- SBO's own state that holds EVE's body or her rig, read at each call: its key, then the console's words. An off
-- module's stub reads nil: it holds nothing.
local function busy_of(M)
    if M.riding() then return 'bike','EVE rides the bike: bike_key gets her off' end
    if M.doro.active() then return 'doro','the Doro look is on: coop race look off ends it' end
    if M.gun.out() then return 'rifle','the rifle is out: put it away first' end
    if M.emote.active() then return 'emote','coop emote plays: coop emote off ends it' end
    if M.wear.worn() then return 'wear',"a coop wear suit is on: coop wear off suit gives the game's back" end
end
-- Signed in to SBO: the native part's auth= line says ok (online/auth/auth.lua reads the same line).
local function signed(status)
    local line=('\n'..(status or '')):match('\nauth=([^\r\n]*)')
    return line~=nil and (line:match('^local (.*)$') or line):match('^ok ')~=nil
end
-- A refused open's notice in ui/text's characters.creator words.
local function notice(why)
    if why==Stage.MISSING or why==Stage.NONE then return 'no_stage' end
    if why==Stage.BUSY or why==Stage.TWO then return 'busy' end
    return 'later'
end
local function tell(M,key) M.tell(function(w) return w.characters.creator[key] end) end
-- The creator's guards over M, in the order they are checked: each answers true, or false and why.
local function guards(M)
    local U,UE,Player=require('core.unreal'),require('UEHelpers'),require('core.player')
    local sbo=require('main.loader').get(M,'online.lobby','sbo')
    local function eve()
        local ok,e=pcall(function() return U.her(UE.GetPlayer()) end)
        return ok and e or nil
    end
    return {
        function() return M.hud_shown==true,'the character creator opens in the game world only' end,
        function() return eve()~=nil,'EVE is not in the world yet' end,
        function()
            local theater=(M.link.status() or ''):match('theater=(%S+)')
            local e=eve()
            local playing=theater and theater~='none' and theater~='fault'
                or e~=nil and e:IsAttachedToLevelSequenceWithoutPlayable()==true
            return not playing,'a cutscene plays'
        end,
        function() return M.photo_state()=='0','the photo mode is on' end,
        function() return not (M.kit and M.kit.paused(true)),'the game is paused or shows one of its screens' end,
        function()
            local e=eve()
            return not (e and (e:IsBattle()==true or Player.engaged(e,NEAR))),'EVE is in a fight'
        end,
        function()
            local _,why=busy_of(M)
            return why==nil,why
        end,
        function() return M.link.match()==nil,'a match is on' end,
        function()
            local s=sbo()
            local held=s and type(s.arrival_held)=='function' and s.arrival_held()
            return not held,'the lobby arrival is on'
        end,
        function()
            local screen=M.open_screen()
            if screen~=nil and screen~=M.character_creator then return false,'another screen of ours is open' end
            if M.kit and M.kit.holding() and not (M.kit.holding('character_creator')
                or M.kit.holding('character_creator_name')) then
                return false,'another panel of ours has the game\'s input'
            end
            return true
        end}
end
return {
uses={'closet','eve','fight.gunmode','online.modes.race','online.mmo','online.lobby'},
exports={'characters','character_creator','character_look','character_block'},
new=function(M)
if M.link then
    M.characters=require('characters.wear').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
        store=M.link.store('coop-character.txt'),status=function() return M.link.status() end,
        closet_worn=function() return M.closet.worn() end,wear_worn=function() return M.wear.worn() end})
end
-- coop character stage: a row on SB's menu stage (characters/stage.lua). Its post-hook on the stage's
-- NotifyBP_SetupTarget is registered the first time the stage is found and stays while the module is off.
local stage=Stage.new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
    hook=function(path,cb)
        RegisterHook(path,function(ctx)
            if M.off_modules['characters'] then return end
            cb(ctx)
        end)
    end,
    stuck=function() tell(M,'stuck') end,
    native=M.link and M.folder and function(name) return package.loadlib(M.folder..'\\StellarCoop.dll',name) end})
-- The worn row's look for the realm wire, 0 for EVE.
function M.character_look()
    local row=M.characters and Roster.get(M.characters.worn() or '')
    return row and row.look or 0
end
-- The first Online arrival (made after front); the look the realm was last given (nil: none yet in this Lua load,
-- whatever the native part still holds from an earlier one).
local arrival,look=nil,nil
if M.characters then
    local tick,stop=M.characters.tick,M.characters.stop
    function M.characters.tick()
        M.guarded('characters wear',tick)
        M.guarded('characters stage',stage.tick)
        if made.retry then M.guarded('characters creator open',made.retry) end
        if M.character_creator then M.guarded('characters creator',M.character_creator.tick) end
        if arrival then M.guarded('characters arrival',arrival.tick) end
        local realm=require('main.loader').get(M,'online.mmo','realm')()
        local n=M.character_look()
        if realm and n~=look and realm.look(n)==true then look=n end
    end
    function M.characters.stop()
        if M.character_creator then
            local ok,e=pcall(M.character_creator.stop)
            if not ok then M.print('[StellarCoop][CH] creator stop: '..tostring(e)..'\n') end
        end
        made.retry=nil -- coop off: an Online page open still asking ends, so nothing opens by itself after coop on.
        local ok,e=pcall(stage.close)
        if not ok then M.print('[StellarCoop][CH] stage stop: '..tostring(e)..'\n') end
        stop()
    end
end
local commands=require('characters.commands').new({wear=M.characters,stage=stage,
    creator=function() return M.character_creator end})
local aside=M.link and require('characters.aside').new({log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end,
    store=M.link.store('coop-character-closet.txt'),closet=function() return M.closet end})
local front=require('characters.front').new({commands=commands,wear=M.characters,aside=aside,
    tell=function(key,arg) M.tell(function(w) return string.format(w.characters[key],arg) end) end})
made.stage,made.front=stage,front
if M.link and M.characters then
    local loader=require('main.loader')
    arrival=require('characters.arrival').new({now=os.clock,guards=guards(M),
        creator=function() return M.character_creator end,mode=function() return M.link.mode() end,
        lobby=loader.get(M,'online.lobby','sbo'),realm=loader.get(M,'online.mmo','realm'),
        status=function() return M.link.status() end,signed=function() return signed(M.link.status()) end,
        store=M.link.store('coop-creator.txt'),unsent=M.link.store('coop-creator-unsent.txt'),
        put=function(id) return front.character(id) end,
        known=function(id) return id=='eve' or Roster.get(id)~=nil end,
        off=function() if M.characters.worn() then return front.character('off') end end,
        waits=function(why) if notice(why)=='no_stage' then tell(M,'no_stage') end end,
        log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end})
end
return front
end,
build={
-- The creator's model and screen (main/ui.lua's step creator: the kit exists by then), with the Steam link only.
creator=function(M,Ui)
    local stage,front=made.stage,made.front
    local log=function(m) M.print('[StellarCoop][CH] '..tostring(m)..'\n') end
    local store=M.link.store('coop-creator.txt')
    local model=require('characters.ui.creator').new({guards=guards(M),
        signed=function() return signed(M.link.status()) end,
        name_state=function() return M.realm.name_state() end,
        name_check=function(text) return M.realm.name_check(text) end,
        set_name=function(text) return M.realm.name(text) end,
        put_character=function(id) return M.realm.character(id) end,
        store=store,unsent=M.link.store('coop-creator-unsent.txt'),
        put=function(id) return front.character(id) end,
        known=function(id) return id=='eve' or Roster.get(id)~=nil end,
        -- EVE: the worn character off; nothing when none is worn (its notice would say so).
        off=function() if M.characters and M.characters.worn() then return front.character('off') end end,
        show=stage.show,restore=stage.off,leave=stage.leave,warm=stage.warm})
    M.character_creator=require('characters.ui.creator_view').new({kit=M.kit,model=model,words=M.words,log=log,
        -- The stage's tick first: before the first tick of a Lua load, a stage still entered from an earlier load is
        -- left, so that leave never ends this entry.
        enter=function() stage.tick(); return stage.enter() end,
        signed=function() return signed(M.link.status()) end,steam=function() return M.link.me() end,
        stored=function() return store.load() end})
    -- The Online page's open: the creator on its Character tab. A busy stage is asked again from the tick (made.retry)
    -- until os.clock() passes waiting, counted from the press (made.retry not set yet); any other refusal, or busy past
    -- it, says its notice on screen.
    local waiting
    local function open_from_page()
        local ok,why=M.character_creator.open(2)
        if ok then waiting,made.retry=nil,nil return end
        if why==Stage.BUSY then
            local t=os.clock()
            if made.retry~=open_from_page then
                waiting=t+Stage.WAIT
                log('creator: the menu stage is busy: asked again for '..Stage.WAIT..' s')
            end
            if t<waiting then made.retry=open_from_page return end
        end
        waiting,made.retry=nil,nil
        log('creator: not opened from the Online page: '..tostring(why))
        tell(M,notice(why))
    end
    -- The Online page's Characters block (main/input.lua lists it): the stored pick's name, EVE when none is stored.
    -- Its press answers a function that ui/kit/online_page.lua runs once SB's menu closed: open_from_page.
    function M.character_block(w)
        local t=w.characters.creator
        local row=Roster.get(store.load() or '')
        return {id='character',label=t.head,rows={{id='pick',text=t.character,shown=row and row.name or 'EVE',
            desc=t.change,press=function() return true,nil,open_from_page end}}}
    end
end,
},
}
