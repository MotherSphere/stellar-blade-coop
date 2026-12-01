-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The closet's diagnostic dumps (the studio's material dumps and comrade mesh scan, the hint tree, the Hair Salon's
-- widget tree, Overlay_Root's children): off by default, so the pause menu never pays for them (perf round: 220 ms of
-- the Equipment page's first show were material dumps). coop closet debug on turns them on for this Lua load.
local Debug={on=false}
return Debug
