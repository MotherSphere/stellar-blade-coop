-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online.modes.sp's copy of closet/equip/icons.lua's PNG import (budget, root-set holder).
-- Survival Protocol menu's PNGs (SP's icons and tier backgrounds in Mods\RoguelikeMode): each file imported once into
-- a Texture2D with the engine's ImportFileAsTexture2D and kept in the brush of a root-set UImage, so the collector
-- keeps it for the Lua load. A texture that reads invalid (its full name changed) is imported again. Imports run only
-- while this engine frame's imports took under BUDGET; a later call in the same frame answers nil with 'later' and the
-- caller asks again at the next frame (after pass()). A missing file or a failed import is said once and answers nil
-- from then on.
--
-- o: {log=function(line), import=fn(file) -> Texture2D, or nil and 'later' with no player controller (tests;
--     default: ImportFileAsTexture2D with the holder), exists=fn(file) -> bool (tests; default io.open),
--     clock (tests; default os.clock)}
-- Icons.new(o) -> {get(file) -> texture | nil, why ('later', 'missing' or 'failed'), exists(file) -> bool (cached),
--     pass() -> ends an engine frame's work, drop(file) -> the next get imports it again, forget()}
local U=require('core.unreal')
local Icons={}
Icons.BUDGET=0.004 -- s of PNG imports a frame (closet/equip/icons.lua's).
Icons.SLOW=0.05 -- s of imports in one frame that is said.
-- KismetRenderingLibrary's ImportFileAsTexture2D(WorldContextObject, Filename) [copy of closet/equip/icons.lua: Ghidra,
-- build 26123051, exec 0x1447fc790, native entry 0x1465a3180, body FUN_144267a10].
local RENDER='/Script/Engine.Default__KismetRenderingLibrary'
local IMAGE='/Script/UMG.Image' -- UImage; SetBrushFromTexture native entry 0x1461e9e70 [R closet/ui/view.lua:87].
local PUBLIC,ROOT_SET=0x1,0x40000000 -- RF_Public; EInternalObjectFlags::RootSet [R ui/kit/pause_tab.lua:51].

local function default_import(file)
    local pc=U.controller()
    if not pc then return nil,'later' end -- A map loads: tried again at a later frame.
    local t=U.valid(U.find(RENDER):ImportFileAsTexture2D(pc,file))
    if not t then return nil end
    -- The holder: a root-set UImage whose brush references the texture, so the collector keeps it.
    local img=U.valid(StaticConstructObject(U.find(IMAGE),t:GetOuter(),FName('None'),PUBLIC,ROOT_SET))
    if img then img:SetBrushFromTexture(t,false) end
    return t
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
    local cache,known,bad,spent,count={},{},{},0,0 -- file -> {o, full}; file -> exists; file -> why; this frame's.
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
        local ok,x,why=pcall(import,file)
        spent,count=spent+clock()-t0,count+1
        if ok and x==nil and why=='later' then return nil,'later' end
        local got=ok and U.valid(x)
        if not got then
            bad[file]='failed'
            log('sp icons: '..file..' did not import ('..tostring(ok and 'no texture' or x)..')')
            return nil,'failed'
        end
        cache[file]={o=got,full=U.text(got:GetFullName())}
        return got
    end
    function self.pass()
        if spent>Icons.SLOW then log(('sp icons: a frame took %.0f ms of imports (%d)'):format(spent*1000,count)) end
        spent,count=0,0
    end
    function self.drop(file) cache[file]=nil end
    function self.forget() cache,known,bad={},{},{} end
    return self
end

return Icons
