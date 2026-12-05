-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's own scripts (the copies in this folder) inside SBO's Lua state, in a private environment: SP's
-- globals, its replacements of the UE4SS functions, its timer queue and its print stay in that env, so _G and every
-- other module see no change. Each copy is loaded as Mods\RoguelikeMode\Scripts\<file>.lua by its chunk name, so SP's
-- own path code finds Mods\RoguelikeMode, where its state files and media stay. No file is read from that Scripts
-- folder. Every callback SP hands to UE4SS returns at once while off() (coop off or the module off). frame() runs SP's
-- loop (its timer queue) only while on. An installed SP that UE4SS also runs, or no RoguelikeMode folder, loads
-- nothing.
local Host={}
-- The copies SP's require and dofile reach by base name. spnet.lua is not one: SP's own online play needs its DLL.
local FILES={announcer=true,coop=true,coopmenu=true,generated=true,hazards=true,main=true,sbo=true,sbonet=true,
    spaudio=true,spmenu=true}
-- SP's spnet.lua as it is without spnet.dll: its net is never available. coopmenu.lua then goes on. With SBO installed
-- it runs SP's co-op on sbonet.lua (SBO's link) and never calls this new().
local SPNET={new=function()
    return {why='spnet.lua is not shipped in SBO',available=function() return false end,
        tick=function() return {loaded=false} end,take=function() return {} end,cmd=function() end}
end}

local function read(path)
    local f=path and io.open(path,'rb')
    if not f then return nil end
    local text=f:read('a')
    f:close()
    return text
end

-- o: folder (M.folder, Mods\StellarCoop), off() true while SP must pause, log(line). Gives {frame, loaded, why, env}.
function Host.start(o)
    local legacy={frame=function() end,loaded=false}
    local function stop(why)
        legacy.why=why
        o.log('legacy: SP\'s scripts not loaded: '..why)
        return legacy
    end
    local mods,sep=tostring(o.folder):match('^(.*)([/\\])[^/\\]+$')
    if not mods then return stop('the mod folder is unknown') end
    local dir=mods..sep..'RoguelikeMode'
    -- Code 13 (Windows, a file in the folder open, as SP's announcer helper keeps its music) means the folder is there.
    local there,_,code=os.rename(dir,dir)
    if not there and code~=13 then return stop(dir..' is missing: SP keeps its state files and media there') end
    local on=read(dir..sep..'enabled.txt')~=nil
    for line in (read(mods..sep..'mods.txt') or ''):gsub('^\239\187\191',''):gmatch('[^\n]+') do -- A UTF-8 BOM skipped.
        on=on or line:match('^%s*RoguelikeMode%s*:%s*1%s*$')~=nil
    end
    if on then
        return stop('the installed Survival Protocol is on: set RoguelikeMode : 0 in Mods'..sep..'mods.txt and remove '
            ..dir..sep..'enabled.txt if it is there')
    end
    local off=o.off
    local function guard(f)
        if type(f)~='function' then return f end
        return function(...)
            if off() then return end
            return f(...)
        end
    end
    local env=setmetatable({},{__index=_G})
    env._G=env
    -- SP's load calls math.randomseed(os.time()): that would reseed the generator every module shares. Lua 5.4 seeds it
    -- at random when it starts, so SP's numbers stay random.
    env.math=setmetatable({randomseed=function() end},{__index=math})
    -- With RL_ONELOOP true, main.lua's NotifyOnNewObject wrap turns on its UE4SS 1.3 gate when IsInGameThread is a
    -- function: it drops new objects made off the game thread. SP alone on this UE4SS never takes that gate.
    env.IsInGameThread=false
    -- SP's UE4SS registrations, each callback behind the guard (only those this UE4SS has: SP checks their type).
    local function last(f,cb,...) return f(guard(cb),...) end
    local wrap={
        RegisterHook=function(f,path,pre,post,...) return f(path,guard(pre),guard(post),...) end,
        NotifyOnNewObject=function(f,class,cb,...) return f(class,guard(cb),...) end,
        RegisterKeyBind=function(f,key,a,b,...)
            if b~=nil then return f(key,a,guard(b),...) end
            return f(key,guard(a),...)
        end,
        RegisterLoadMapPreHook=last,
        RegisterLoadMapPostHook=last,
        ExecuteInGameThread=last,
        ExecuteWithDelay=function(f,ms,cb,...) return f(ms,guard(cb),...) end,
        ExecuteInGameThreadWithDelay=function(f,ms,cb,...) return f(ms,guard(cb),...) end,
    }
    for name,call in pairs(wrap) do
        local f=_G[name]
        if type(f)=='function' then env[name]=function(...) return call(f,...) end end
    end
    -- SP's loops run from frame(), never from UE4SS's own (main/frame.lua and main/pass.lua hold the only two). A loop
    -- that returns true stops, as in UE4SS. shortcut: the delay of LoopInGameThreadWithDelay and LoopAsync is not kept,
    -- SP reaches neither while main.lua sets RL_ONELOOP true; keep their delays if a later SP calls them.
    local loops={}
    local function loop(_,f) loops[#loops+1]=f end
    env.LoopInGameThreadAfterFrames,env.LoopInGameThreadWithDelay,env.LoopAsync=loop,loop,loop
    -- Each copy once, as the file SP's path code expects; its results kept for the next require or dofile.
    local done={}
    local function copy(name)
        if not done[name] then
            local path=package.searchpath('online.modes.sp.legacy.'..name,package.path)
            local text=read(path)
            if not text then error(name..'.lua is missing in online/modes/sp/legacy/',0) end
            local chunk=assert(load(text,'@'..dir..'\\Scripts\\'..name..'.lua','t',env))
            done[name]=table.pack(chunk())
        end
        return table.unpack(done[name],1,done[name].n)
    end
    env.require=function(name)
        if name=='spnet' then return SPNET end
        if FILES[name] then return copy(name) end
        return require(name)
    end
    env.dofile=function(path)
        local name=tostring(path):match('([^/\\]+)%.lua$')
        if name=='spnet' then return SPNET end
        if FILES[name] then return copy(name) end
        return assert(loadfile(path,'t',env))()
    end
    legacy.env=env
    legacy.frame=function()
        if off() then return end
        -- In the order they were added, as in UE4SS. A loop added during the pass first runs at the next frame().
        local stop={}
        for i=1,#loops do
            if loops[i]()==true then stop[#stop+1]=i end
        end
        for j=#stop,1,-1 do table.remove(loops,stop[j]) end
    end
    -- A raise stops the load there: what SP registered before it stays, behind the guard, as with SP on its own.
    local ok,e=pcall(copy,'main')
    if not ok then
        legacy.why=tostring(e)
        o.log('legacy: SP\'s main.lua stopped while it loaded: '..legacy.why)
        return legacy
    end
    legacy.loaded=true
    o.log('legacy: SP\'s scripts loaded from online/modes/sp/legacy/, its files in '..dir)
    return legacy
end
return Host
