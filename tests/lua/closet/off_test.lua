-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
local M=dofile('tests/lua/main/isolation.lua')('closet')
assert(M.off_modules.closet and M.closet_tab.title(require('ui.text').en)==nil,
    'closet off: its tab has no title, so the SBO menu lists no Closet tab')
assert(M.closet_equip.shown()==nil,'closet off: the Equipment page answers nothing, so the routes of main fall through')
print('closet_off_test ok')
