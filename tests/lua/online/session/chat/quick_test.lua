-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Quick,Line,T=require('online.session.chat.quick'),require('core.line'),require('ui.text')
assert(Quick.MARK=='\u{E000}' and Quick.COUNT==8)
assert(Quick.encode(3)=='\u{E000}3 Ready' and Quick.encode(4)=='\u{E000}4 Thanks!')
local EN={'Follow me','Wait here','Ready','Thanks!','Nice!','Need help','Heading to camp','Be right back'}
assert(#T.en.chat.quick==8)
for id=1,8 do
    local s=Quick.encode(id)
    assert(T.en.chat.quick[id]==EN[id] and s==Quick.MARK..id..' '..EN[id])
    assert(Line.clean(s)==s,'U+E000 survives Line.clean: '..id)
    assert(Quick.decode(s)==id)
end
assert(Quick.encode(0)==nil and Quick.encode(9)==nil)
assert(Quick.decode('3 Ready')==nil,'no marker')
assert(Quick.decode('\u{E000}9 Hi')==nil and Quick.decode('\u{E000}0 Hi')==nil,'unknown id')
assert(Quick.decode('\u{E000}3')==nil and Quick.decode('\u{E000}3x')==nil,'no space after the id')
assert(Quick.decode('\u{E000}3 anything')==3,'the id decides, not the English text')
assert(Quick.decode('hi \u{E000}3 Ready')==nil,'only at the start')
-- Review 3: an unknown id shows its plain English text, never the marker
assert(Quick.show('\u{E000}9 x',T.en.chat.quick)=='x' and Quick.plain('\u{E000}9 x')=='x')
assert(Quick.show('\u{E000}3 Ready',T.fr.chat.quick)=='Prêt' and Quick.show('hi',T.en.chat.quick)=='hi')
assert(Quick.plain('\u{E000}')=='' and Quick.plain('\u{E000}x')=='x' and not Quick.show('\u{E000}9 x',T.en.chat.quick):find('\u{E000}',1,true))
io.stdout:write('quick_test ok\n')
