-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.modes.sp's copy of closet/equip/icons.lua's PNG import (budget, root-set holder).
-- Survival Protocol menu's PNGs (SP's icons and tier backgrounds in Mods\RoguelikeMode): each file imported once into
-- a Texture2D with the engine's ImportFileAsTexture2D and kept in the brush of a root-set UImage, so the collector
-- keeps it for the Lua load. drop(file) empties that holder's brush, so the collector may free the texture. The holder
-- stays for the next import (the menu holds two tiers' backgrounds at most). A texture that reads invalid (its
-- full name changed) is imported again. Imports run only while this engine frame's imports took under BUDGET; a later
-- call in the same frame answers nil with 'later' and the caller asks again at the next frame (after pass()). A missing
-- file or a failed import is said once and answers nil from then on.
--
-- o: {log=function(line), import=fn(file, spare holder or nil) -> Texture2D and its holder, or nil and 'later' with
--     no player controller (tests; default: ImportFileAsTexture2D with the holder), exists=fn(file) -> bool (tests;
--     default io.open), clock (tests; default os.clock)}
-- Icons.new(o) -> {get(file) -> texture | nil, why ('later', 'missing' or 'failed'), exists(file) -> bool (cached),
--     pass() -> ends an engine frame's work, drop(file) -> texture let go, the next get imports it again, forget()}
local U=require('core.unreal')
local Icons={}
Icons.BUDGET=0.004 -- s of PNG imports a frame (closet/equip/icons.lua's).
Icons.SLOW=0.05 -- s of imports in one frame that is said.
-- KismetRenderingLibrary's ImportFileAsTexture2D(WorldContextObject, Filename) [copy of closet/equip/icons.lua: Ghidra,
-- build 26123051, exec 0x1447fc790, native entry 0x1465a3180, body FUN_144267a10].
local RENDER='/Script/Engine.Default__KismetRenderingLibrary'
local IMAGE='/Script/UMG.Image' -- UImage; SetBrushFromTexture native entry 0x1461e9e70 [R closet/equip/icons.lua:52].
local PUBLIC,ROOT_SET=0x1,0x40000000 -- RF_Public; EInternalObjectFlags::RootSet [R ui/kit/pause_tab.lua:51].

local function default_import(file,spare)
    local pc=U.controller()
    if not pc then return nil,'later' end -- A map loads: tried again at a later frame.
    local t=U.valid(U.find(RENDER):ImportFileAsTexture2D(pc,file))
    if not t then return nil end
    -- The holder: a root-set UImage whose brush references the texture, so the collector keeps it.
    local img=U.valid(spare) or U.valid(StaticConstructObject(U.find(IMAGE),t:GetOuter(),FName('None'),PUBLIC,ROOT_SET))
    if img then img:SetBrushFromTexture(t,false) end
    return t,img
end
local function default_exists(file)
    local f=io.open(file,'rb')
    if f then f:close() return true end
    return false
end

function Icons.new(o)
    local log=o.log or function() end
    local import=o.import or default_import
    local file_exists=o.exists or default_exists
    local clock=o.clock or os.clock
    local self={}
    -- file -> {o, full, holder}; file -> exists; file -> why; this frame's.
    local cache,known,bad,spent,count={},{},{},0,0
    local spares,said_keep={},false -- Holders with an empty brush, for the next imports; a failed release said once.
    function self.exists(file)
        local v=known[file]
        if v==nil then v=file_exists(file)==true; known[file]=v end
        return v
    end
    function self.get(file)
        local c=cache[file]
        local t=c and U.valid(c.o)
        if t and U.text(t:GetFullName())==c.full then return t end
        if bad[file] then return nil,bad[file] end
        if spent>=Icons.BUDGET then return nil,'later' end
        if not self.exists(file) then
            bad[file]='missing'
            log('sp icons: '..file..' is missing')
            return nil,'missing'
        end
        local t0=clock()
        local spare=table.remove(spares)
        local ok,x,why=pcall(import,file,spare)
        if spare and not (ok and x~=nil) then spares[#spares+1]=spare end -- Not used: kept for the next import.
        spent,count=spent+clock()-t0,count+1
        if ok and x==nil and why=='later' then return nil,'later' end
        local got=ok and U.valid(x)
        if not got then
            bad[file]='failed'
            log('sp icons: '..file..' did not import ('..tostring(ok and 'no texture' or x)..')')
            return nil,'failed'
        end
        cache[file]={o=got,full=U.text(got:GetFullName()),holder=why}
        return got
    end
    function self.pass()
        if spent>Icons.SLOW then log(('sp icons: a frame took %.0f ms of imports (%d)'):format(spent*1000,count)) end
        spent,count=0,0
    end
    function self.drop(file)
        local c=cache[file]
        cache[file]=nil
        local h=c and U.valid(c.holder)
        if not h then return end
        local ok,err=pcall(function() h:SetBrushFromTexture(nil,false) end)
        if ok then spares[#spares+1]=h
        elseif not said_keep then
            said_keep=true
            log('sp icons: a texture is kept for the Lua load ('..tostring(err)..')')
        end
    end
    function self.forget() cache,known,bad={},{},{} end
    return self
end

return Icons
