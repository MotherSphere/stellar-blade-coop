-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The characters' wiring (characters/): coop character, which hands its words to M.characters, the wear of a
-- characters/roster.lua row on EVE. Nothing builds M.characters yet, so every word but list says it is missing.
return {
uses={},
exports={'characters'},
new=function(M)
return require('characters.commands').new({wear=M.characters})
end,
}
