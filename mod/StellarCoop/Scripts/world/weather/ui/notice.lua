-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's notices, each a builder for M.tell: the words table of a language (ui/text/) in, the line out.
local Notice={}

-- A toxic storm starts where she is (world/weather/toxic/toxic.lua).
function Notice.toxic(w) return w.weather.toxic end

return Notice
