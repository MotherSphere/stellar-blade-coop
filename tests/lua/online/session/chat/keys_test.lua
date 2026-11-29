-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Keys=require('online.session.chat.keys')
for _,p in ipairs({'letters','shift','accents'}) do
    local r=Keys.PAGES[p]; assert(#r==5)
    for i,n in ipairs({10,10,10,10,6}) do assert(#r[i]==n,p..' row '..i) end
    assert(table.concat(r[5],',')=='shift,accents,space,delete,send,quick')
end
assert(table.concat(Keys.PAGES.letters[2])=='qwertyuiop' and table.concat(Keys.PAGES.letters[3])=="asdfghjkl'")
local k=Keys.new()
assert(k.focus()=='1' and select(3,k.at())=='letters')
k.move('right'); assert(k.focus()=='2'); k.move('left'); k.move('left'); assert(k.focus()=='0','left wraps in the row')
k.move('up'); assert(k.focus()=='0','up on the top row stays')
k.move('right'); k.move('down'); assert(k.focus()=='q')
local kind,ch=k.press(); assert(kind=='type' and ch=='q')
k.shift(); assert(select(3,k.at())=='shift' and select(2,k.press())=='Q'); k.shift(); assert(k.focus()=='q')
k.move('right'); k.page(); assert(k.focus()=='ë' and select(3,k.at())=='accents'); k.page(); assert(k.focus()=='w')
assert(k.rows()==Keys.PAGES.letters)
for _=1,2 do k.move('down') end; k.move('left'); k.move('left'); assert(k.focus()=='?')
k.move('down'); assert(k.focus()=='quick' and select(2,k.at())==6,'column clamped to the short row')
k.move('down'); assert(k.focus()=='quick','down on the last row stays')
assert(k.press()=='quick'); k.move('left'); assert(k.press()=='send'); k.move('left'); assert(k.press()=='delete')
k.move('left'); kind,ch=k.press(); assert(kind=='type' and ch==' ','space types a space')
k.move('left'); assert(k.press()==nil and select(3,k.at())=='accents'); assert(k.press()==nil and select(3,k.at())=='letters')
k.move('left'); assert(k.press()==nil and select(3,k.at())=='shift')
k.move('up'); assert(select(2,k.at())==1 and select(1,k.at())==4)
assert(Keys.type('ab','c')=='abc' and Keys.type(('a'):rep(199),'b')==('a'):rep(199)..'b')
assert(Keys.type(('a'):rep(199),'é')==('a'):rep(199),'201 bytes: refused whole')
assert(Keys.type(('a'):rep(200),'b')==('a'):rep(200))
assert(Keys.type(('a'):rep(198),'é')==('a'):rep(198)..'é','exactly 200 bytes: taken')
local full=('é'):rep(100)
assert(Keys.type(full,'é')==full and Keys.type(full,'a')==full and utf8.len(Keys.type(full,'ß'))==100,'full: refused')
assert(utf8.len(Keys.type(('a'):rep(199),'é'))==199,'never a cut UTF-8 character')
assert(Keys.delete('café')=='caf' and Keys.delete('a😀')=='a' and Keys.delete('')=='' and Keys.delete('é')=='')
assert(Keys.delete(full)==('é'):rep(99),'delete removes a whole multi-byte character')
io.stdout:write('keys_test ok\n')
