-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Quick replies on the wire (spec 6.10): a line that starts with U+E000, one digit 1..8 and a space, then the English
-- text. The id decides what the reader sees: the reader's own words for it, else the plain text after the prefix. U+E000
-- survives core/line.lua's clean, so the native part and the protocol need no change.
local T=require('ui.text')
local Quick={MARK='\u{E000}',COUNT=8}
function Quick.encode(id)
    if math.type(id)~='integer' or id<1 or id>Quick.COUNT then return nil end
    return Quick.MARK..id..' '..T.en.chat.quick[id]
end
function Quick.decode(text) return tonumber(text:match('^\u{E000}([1-8]) ')) end
function Quick.plain(text) return (text:gsub('^\u{E000}%d? ?','')) end
function Quick.show(text,quick_words)
    local id=Quick.decode(text)
    return id and quick_words[id] or Quick.plain(text)
end
return Quick
