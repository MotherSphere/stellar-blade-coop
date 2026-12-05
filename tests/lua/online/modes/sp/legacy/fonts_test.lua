-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/legacy's run splashes and loading card use Stellar Blade's own HUD faces: Bold first for text, the
-- area banner's FRAHV_1_Font for headlines (FZSHANGYTJW after it), Mideum for light lines.
local function read(p)
    local f=assert(io.open('mod/StellarCoop/Scripts/online/modes/sp/legacy/'..p,'r'))
    local s=f:read('a')
    f:close()
    return s
end
local ann=read('announcer.lua')
local body=ann:match('local FONT_PATHS = (%b{})')
assert(body and body:match('^{%s*"([^"]+)"')=='/Game/Art/Font/Bold.Bold','text: Bold first')
local roles=ann:match('local ROLE_FONTS = (%b{})')
local title=roles and roles:match('title = (%b{})')
assert(title and title:match('^{%s*"([^"]+)"')=='/Game/Art/Font/English/FRAHV_1_Font.FRAHV_1_Font','headline: FRAHV')
assert(title:find('FZSHANGYTJW_Font',1,true),'headline: FZSHANGYTJW after it')
assert(roles:find('light = { "/Game/Art/Font/Mideum.Mideum" }',1,true),'light: Mideum')
local menu=read('spmenu.lua')
assert(menu:find('M.TITLE_FONT = "/Game/Art/Font/English/FRAHV_1_Font.FRAHV_1_Font"',1,true),'loading card: FRAHV')
print('online/modes/sp/legacy/fonts_test ok')
