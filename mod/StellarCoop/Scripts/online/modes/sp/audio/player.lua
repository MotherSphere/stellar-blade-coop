-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's sound inside the game: the announcer voice, the effects and the music as cooked SoundWaves,
-- played as 2D sounds of the player's world. It replaces SP's outside helper (announcer.ps1), which played WAV and MP3
-- files from Mods\RoguelikeMode through request files. legacy/announcer.lua calls it with the helper's words:
--   say(clip, vol)   one voice at a time: a new line cuts the one playing. clip 'pool\<pool>_NN' or a bare name.
--   sfx(clip, vol)   effects overlap each other and the voice.
--   music(track, loop, fade_ms, vol)  one current track; the one before fades out over the same fade_ms. track
--                    'full\<id>' is the camp jukebox's full track (SP's music pak), else a run track of this pak.
--   volume(vol)      the current track's volume at once.  stop(fade_ms)  the track faded out.
--   prefetch(clip)   a voice line loaded ahead of its say.
-- Assets (tools/sp/audio/build.py builds zSBO_SPAudio_P; SP's own SurvivalProtocolMusic_P holds the jukebox tracks):
--   Voice/pool_<pool>_NN, Voice/voice_<name>, Sfx/<name>, Music/<id>_intro + Music/<id>_loop for a looping track of
--   loops.lua, Music/<id> for a track played once, under /Game/Sound/SBO/SurvivalProtocol/; the jukebox's
--   /Game/Sound/World/BGM/SurvivalProtocol/SP_<id> (looping, set when that pak was built).
-- A looping run track starts with its intro and switches to its loop wave at the loop start (loops.lua). The timer runs
-- on the game thread, so the switch is late by up to a frame: the loop wave starts that much into itself, and the
-- intro, which holds loops.lua's TAIL seconds of the loop, fades out over SWITCH seconds under it.
-- A sound that is not in the game (the pak missing) is skipped: logged once per path, the call answers false.
local Player={}
Player.ROOT='/Game/Sound/SBO/SurvivalProtocol/'
Player.JUKEBOX='/Game/Sound/World/BGM/SurvivalProtocol/SP_'
Player.SWITCH=0.03 -- s: the intro's fade under the loop wave.
Player.CLEAN=150 -- ms after a fade out ends: the faded component is destroyed.
Player.SLOW=0.02 -- s: a sound load that took longer is logged.

local LOOPS=require('online.modes.sp.audio.loops')

local function object(path) return path..'.'..path:match('[^/]+$') end
-- The object path of a clip the helper knew, or nil for a word this pak has no sound for.
function Player.voice_path(clip)
    local pool=clip:match('^pool[/\\]([%w_]+)$')
    if pool then return object(Player.ROOT..'Voice/pool_'..pool) end
    if clip:match('^[%w_]+$') then return object(Player.ROOT..'Voice/voice_'..clip) end
end
function Player.sfx_path(clip)
    if clip:match('^[%w_]+$') then return object(Player.ROOT..'Sfx/'..clip) end
end
-- {path} for a track played whole, or {intro, loop, start} for a looping run track; nil for an unknown word.
function Player.music_paths(track,loop)
    local full=track:match('^full[/\\]([%w_]+)$')
    if full then return {path=object(Player.JUKEBOX..full)} end
    if not track:match('^[%w_]+$') then return nil end
    local l=LOOPS.tracks[track]
    if l and loop then
        return {intro=object(Player.ROOT..'Music/'..track..'_intro'),loop=object(Player.ROOT..'Music/'..track..'_loop'),
            start=l.start}
    end
    if l then return {path=object(Player.ROOT..'Music/'..track..'_intro')} end
    return {path=object(Player.ROOT..'Music/'..track)}
end

-- e: the engine (Player.engine, or a test's fake): asset(path), oneshot(wave, vol), spawn(wave, vol, fade_s, start_s),
-- fade_out(c, fade_s), volume(c, vol), stop(c), destroy(c), alive(c), later(ms, fn) on the game thread, clock().
function Player.new(e,log)
    log=log or function() end
    local self={}
    local said={}
    local voice=nil
    local gen,vol,comps=0,1,{}
    local function asset(path)
        local a=path and e.asset(path)
        if not a and path and not said[path] then said[path]=true; log('sp audio: no sound '..path..' in the game') end
        return a
    end
    local function call(what,f,...)
        local ok,r=pcall(f,...)
        if not ok then log('sp audio: '..what..': '..tostring(r)) end
        return ok and r or nil
    end
    -- The track's components faded out over fade_s, then destroyed.
    local function release(fade_s)
        local old=comps
        comps={}
        for _,c in ipairs(old) do
            if call('alive',e.alive,c) then call('fade out',e.fade_out,c,fade_s) end
        end
        if #old>0 then
            e.later(math.floor(fade_s*1000)+Player.CLEAN,function()
                for _,c in ipairs(old) do if call('alive',e.alive,c) then call('destroy',e.destroy,c) end end
            end)
        end
    end
    function self.say(clip,v)
        local w=asset(Player.voice_path(tostring(clip)))
        if not w then return false end
        if voice and call('alive',e.alive,voice) then call('stop',e.stop,voice) end
        voice=call('play',e.oneshot,w,v or 1)
        return voice~=nil
    end
    function self.sfx(clip,v)
        local w=asset(Player.sfx_path(tostring(clip)))
        if not w then return false end
        return call('play',e.oneshot,w,v or 1)~=nil
    end
    function self.music(track,loop,fade_ms,v)
        gen=gen+1
        local my=gen
        local fade=(fade_ms or 1500)/1000
        vol=v or vol
        release(fade)
        local p=Player.music_paths(tostring(track),loop)
        if not p then log('sp audio: no music for '..tostring(track)); return false end
        if p.path then
            local w=asset(p.path)
            local c=w and call('play',e.spawn,w,vol,fade,0)
            comps={c}
            return c~=nil
        end
        -- The loop wave is loaded at the switch: two loads in one frame stalled the game for 82 ms in game on 2026-12-05.
        local intro=asset(p.intro)
        if not intro then return false end
        local c=call('play',e.spawn,intro,vol,fade,0)
        if not c then return false end
        comps={c}
        local t0=e.clock()
        local function switch()
            if my~=gen then return end
            local late=e.clock()-t0-p.start
            if late<0 then return e.later(math.ceil(-late*1000),switch) end
            local body=asset(p.loop)
            local l=body and call('play',e.spawn,body,vol,Player.SWITCH,late)
            if not l then return end
            if call('alive',e.alive,c) then call('fade out',e.fade_out,c,Player.SWITCH) end
            comps={l}
            log(('sp audio: %s switched to its loop %.0f ms late'):format(tostring(track),late*1000))
            e.later(math.floor(Player.SWITCH*1000)+Player.CLEAN,function()
                if call('alive',e.alive,c) then call('destroy',e.destroy,c) end
            end)
        end
        e.later(math.floor(p.start*1000),switch)
        return true
    end
    -- A voice line loaded ahead, on a frame of its own, so say() finds it in memory. The engine's collector may free it
    -- before its turn: say() loads it again then.
    function self.prefetch(clip)
        return asset(Player.voice_path(tostring(clip)))~=nil
    end
    function self.volume(v)
        vol=v
        for _,c in ipairs(comps) do if call('alive',e.alive,c) then call('volume',e.volume,c,v) end end
    end
    function self.stop(fade_ms)
        gen=gen+1
        release((fade_ms or 1500)/1000)
    end
    return self
end

-- The engine through UE4SS. o: later(ms, fn) on the game thread, clock(), log(line). The sounds are 2D sounds
-- of the player controller's world (UGameplayStatics, UE 4.26 GameplayStatics.h: SpawnSound2D and CreateSound2D take
-- WorldContextObject, Sound, VolumeMultiplier, PitchMultiplier, StartTime, ConcurrencySettings,
-- bPersistAcrossLevelTransition, bAutoDestroy). They stop with that world: SP starts its run music after each map
-- load. A track's component is made with bAutoDestroy false, so it can be faded out and destroyed here, and
-- UAudioComponent's FadeIn (FadeInDuration, FadeVolumeLevel, StartTime, FadeCurve) starts it. Curve 3 is
-- EAudioFaderCurve::Sin (equal power), 0 Linear.
function Player.engine(o)
    -- The object itself while it is a live UObject, else nil (SP's own valid answers true or false, not the object).
    local function valid(x)
        local ok,live=pcall(function() return x~=nil and x:IsValid() end)
        return ok and live and x or nil
    end
    local STATICS='/Script/Engine.Default__GameplayStatics'
    local pc=nil
    local function context()
        pc=valid(pc) or valid(FindFirstOf('PlayerController'))
        return assert(pc,'no player controller')
    end
    local e={later=o.later,clock=o.clock}
    -- In memory, else the asset registry helpers' GetAsset, else LoadAsset. In game on 2026-12-05 LoadAsset took about
    -- 35 ms for each of this pak's waves and found none (the cooked registry does not list a mod pak's assets);
    -- GetAsset loaded each in 1 to 4 ms. A load over Player.SLOW seconds is logged with the time of each step.
    function e.asset(path)
        local a=valid(StaticFindObject(path))
        if a then return a end
        local t0=os.clock()
        local ok,got=pcall(function()
            local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
            return helpers:GetAsset({ObjectPath=FName(path)})
        end)
        a=ok and valid(got) or valid(StaticFindObject(path))
        local t1=os.clock()
        if not a then
            local loaded
            ok,loaded=pcall(LoadAsset,path)
            a=ok and valid(loaded) or valid(StaticFindObject(path))
        end
        local t2=os.clock()
        if t2-t0>Player.SLOW and o.log then
            o.log(('sp audio: %s loaded in %.0f ms (GetAsset %.0f ms%s)'):format(path:match('[^.]+$'),(t2-t0)*1000,
                (t1-t0)*1000,t2>t1 and (', LoadAsset %.0f ms'):format((t2-t1)*1000) or ''))
        end
        return a
    end
    local function slow(what,wave,t0)
        local t=os.clock()-t0
        if t>Player.SLOW and o.log then
            o.log(('sp audio: %s of %s took %.0f ms'):format(what,tostring(valid(wave) and wave:GetFName():ToString()),t*1000))
        end
    end
    function e.oneshot(wave,vol)
        local t0=os.clock()
        local c=valid(StaticFindObject(STATICS):SpawnSound2D(context(),wave,vol,1,0,nil,false,true))
        slow('play',wave,t0)
        return c
    end
    function e.spawn(wave,vol,fade,start)
        local t0=os.clock()
        local c=assert(valid(StaticFindObject(STATICS):CreateSound2D(context(),wave,1,1,0,nil,false,false)),'no component')
        c:SetVolumeMultiplier(vol)
        c:FadeIn(fade,1,start,fade>Player.SWITCH and 3 or 0)
        slow('play',wave,t0)
        return c
    end
    function e.fade_out(c,fade) c:FadeOut(fade,0,fade>Player.SWITCH and 3 or 0) end
    function e.volume(c,vol) c:SetVolumeMultiplier(vol) end
    function e.stop(c) c:Stop() end
    function e.destroy(c) c:Stop(); c:K2_DestroyComponent(c) end
    function e.alive(c) return valid(c)~=nil end
    return e
end
return Player
