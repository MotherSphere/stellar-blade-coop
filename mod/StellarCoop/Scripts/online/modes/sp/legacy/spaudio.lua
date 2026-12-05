-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Survival Protocol's spaudio.lua at sp-port-base (2e9967b), loaded by online/modes/sp/legacy/host.lua; unchanged apart from this header.
-- SP-only audio presets. Normal preserves the current tuned levels.
local A={music=2,sounds=2}
local labels={"Quieter","Normal","Louder"}
local music={0.18,0.30,0.45}
local fx={0.10,0.20,0.30}
local voice={0.225,0.45,0.675}
local file
function A.init(dir)
    file=dir .. "\\audio_settings.txt"
    A.music,A.sounds=2,2
    local f=io.open(file,"r")
    if not f then return end
    for line in f:lines() do
        local key,value=line:match("^(%a+)=(%d+)$")
        value=tonumber(value)
        if (key=="music" or key=="sounds") and value and labels[value] then A[key]=value end
    end
    f:close()
end
function A.label(kind) return labels[A[kind]] or labels[2] end
function A.musicGain() return music[A.music] or music[2] end
function A.soundGain(kind)
    local gains=kind=="voice" and voice or fx
    return gains[A.sounds] or gains[2]
end
function A.cycle(kind)
    if kind~="music" and kind~="sounds" then return false end
    local old=A[kind]
    A[kind]=old%3+1
    local f=file and io.open(file,"w")
    if not f then A[kind]=old;return false,"Could not save audio settings" end
    local written=f:write("music=" .. A.music .. "\nsounds=" .. A.sounds .. "\n")
    local closed=f:close()
    if not written or not closed then A[kind]=old;return false,"Could not save audio settings" end
    if A.onChanged then A.onChanged(kind) end
    return true
end
return A
