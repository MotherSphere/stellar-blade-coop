-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/economy/rules.lua: Beta Seeds earned per run and reward prices. Pure tables, no state.
local Rules={}
local WAVE={1,2,2,3,4,5}
local SUB={5,7,10,12,15,20}
local FINAL={15,20,25,30,35,60}
local FACTOR={1,1.5,2,2.5,3,4}
local BASE={colour=15,accessory=25,track=15}

-- result: {tier=1..6, waves=0..20, subboss=bool, final=bool, ended='clear'|'fail'|'quit', kind=nil|'raid'}. A raid
-- run earns 0 here: world.raids pays it.
function Rules.earned(result)
    local t=result.tier
    if result.ended=='quit' or result.kind=='raid' or not WAVE[t] then return 0 end
    local n=result.waves*WAVE[t]
    if result.subboss then n=n+SUB[t] end
    if result.final then n=n+FINAL[t] end
    return n
end

-- kind: colour|accessory|track|prime. nil for any other kind or tier.
function Rules.price(kind,tier)
    if not FACTOR[tier] then return nil end
    if kind=='prime' then return 150 end
    if not BASE[kind] then return nil end
    return math.floor(BASE[kind]*FACTOR[tier])
end

return Rules
