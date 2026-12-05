-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/commands.lua over coop.lua: coop sp status and host words. A bad word is the usage line.
-- A host word asks the link for the normal SBO session: host <who>[ ask] <max_players> (4 when the setting is missing).
-- friends_ask=on adds ask on a public host.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local reqs={}
local link={
    mode=function() return 'none' end,
    friend=function() end,
    loopback=function() return false end,
    notices=function() return {} end,
    changes=function() return {} end,
    take_mode=function() return {} end,
    mode_line=function() return true end,
    request=function(word) reqs[#reqs+1]=word; return true end,
}
local sp=require('online.modes.sp.coop').new({link=link,log=function() end,clock=function() return 0 end})
local Cmd=require('online.modes.sp.commands').new({sp=sp})
local ok,said=Cmd.sp()
assert(ok and said:find('sp: none') and said:find('relay 0 out 0 in'),said)
ok,said=Cmd.sp('status')
assert(ok and said:find('sp: none'),said)
ok,said=Cmd.sp('host')
assert(ok and said=='Survival Protocol: the online session opens (host friends 4)' and reqs[#reqs]=='host friends 4',said)
ok,said=Cmd.sp('host','public')
assert(ok and said:find('(host public 4)',1,true) and reqs[#reqs]=='host public 4',said)
ok,said=Cmd.sp('host','invitation')
assert(ok and reqs[#reqs]=='host invitation 4',said)
ok,said=Cmd.sp('host','closed')
assert(ok and reqs[#reqs]=='host closed 4',said)
ok,said=Cmd.sp('join')
assert(ok and reqs[#reqs]=='join',said)
ok,said=Cmd.sp('stop')
assert(not ok and said:find('Use: coop sp'),said)
local asked={}
local asked_link={
    mode=function() return 'none' end,
    friend=function() end,
    loopback=function() return false end,
    notices=function() return {} end,
    changes=function() return {} end,
    take_mode=function() return {} end,
    mode_line=function() return true end,
    request=function(word) asked[#asked+1]=word; return true end,
}
local asking=require('online.modes.sp.coop').new({link=asked_link,settings={friends_ask=true,max_players=3},
    log=function() end,clock=function() return 0 end})
ok,said=require('online.modes.sp.commands').new({sp=asking}).sp('host','public')
assert(ok and asked[#asked]=='host public ask 3',said)
-- seeds, shop, buy <n|id> and pay reach the economy; buy needs a number or an id (a word with an underscore)
local called={}
local economy={}
for _,word in ipairs({'seeds','shop','buy','pay'}) do
    economy[word]=function(n) called[#called+1]=word..(n and ' '..n or '') return true,word end
end
local Eco=require('online.modes.sp.commands').new({sp=sp,economy=economy})
for _,word in ipairs({'seeds','shop','pay'}) do
    ok,said=Eco.sp(word)
    assert(ok and said==word and called[#called]==word,said)
end
ok,said=Eco.sp('buy','1')
assert(ok and called[#called]=='buy 1',said)
ok,said=Eco.sp('buy','d1_c2')
assert(ok and called[#called]=='buy d1_c2',said)
local n=#called
for _,bad in ipairs({{'buy','x'},{'buy'},{'buy','0'},{'buy','d1.c2'},{'buy','d1c2'},{'buy','d1_c2 x'},{'buy','d1_c2!'},{'seeds','1'}}) do
    ok,said=Eco.sp(bad[1],bad[2])
    assert(not ok and said:find('Use: coop sp') and said:find('buy <n|id>',1,true) and #called==n,said)
end
-- start <tier> reaches the run (online/modes/sp/run/run.lua) through the relay, which picks the role; back reaches
-- the run; a bad word is the usage line
local runs={}
local trip={
    start=function(tier,role) runs[#runs+1]='start '..tostring(tier)..' '..tostring(role) return true,'started' end,
    back=function() runs[#runs+1]='back' return true,'back' end}
local relay=require('online.modes.sp.coop').new({link=link,run=trip,log=function() end})
local Run=require('online.modes.sp.commands').new({sp=relay,economy=economy,run=trip})
ok,said=Run.sp('start','3')
assert(ok and said=='started' and runs[1]=='start 3 solo',said) -- 3, not 3.0: an integer; solo with no session
ok,said=Run.sp('back')
assert(ok and said=='back' and runs[2]=='back',said)
for _,bad in ipairs({{'start'},{'start','x'},{'start','2.5'},{'back','1'},{'start','1','2'}}) do
    ok,said=Run.sp(bad[1],bad[2],bad[3])
    assert(not ok and said:find('start <tier>|back',1,true) and #runs==2,said)
end
-- players_command_range: coop sp players <1-4> sets the fake count, off clears it; anything else is the usage line
local fake
local Pl=require('online.modes.sp.commands').new({sp={set_fake=function(n) fake=n return n end}})
for n=1,4 do
    ok,said=Pl.sp('players',tostring(n))
    assert(ok and fake==n and said:find('n='..n,1,true) and said:find('fake',1,true),said)
end
ok,said=Pl.sp('players','off')
assert(ok and fake==nil and said:find('off',1,true),said)
fake=2
for _,bad in ipairs({{'players'},{'players','0'},{'players','5'},{'players','x'},{'players','2.5'},{'players','1','2'}}) do
    ok,said=Pl.sp(bad[1],bad[2],bad[3])
    assert(not ok and said:find('players <1-4|off>',1,true) and fake==2,said)
end
-- menu_command: coop sp menu [tab] opens SP's menu on that tab (no tab: the last one); a refusal is the menu's why; any
-- other word is the usage line
local opened={}
local answer={true}
local Mn=require('online.modes.sp.commands').new({menu={open=function(tab)
    opened[#opened+1]=tab or 'last'
    return table.unpack(answer)
end}})
ok,said=Mn.sp('menu')
assert(ok and opened[1]=='last' and said=='Survival Protocol: the menu opens',said)
ok,said=Mn.sp('menu','rewards')
assert(ok and opened[2]=='rewards' and said:find('on rewards',1,true),said)
answer={false,'the Survival Protocol menu opens in the game world only'}
ok,said=Mn.sp('menu','jukebox')
assert(not ok and opened[3]=='jukebox' and said=='the Survival Protocol menu opens in the game world only',said)
for _,bad in ipairs({{'menu','shop'},{'menu','protocol','x'}}) do
    ok,said=Mn.sp(bad[1],bad[2],bad[3])
    assert(not ok and said:find('menu [protocol|rewards|jukebox|online|settings]',1,true),said)
end
assert(#opened==3)
-- the tick calls after() once the bridge stepped
local after=0
require('online.modes.sp.coop').new({link=link,log=function() end,clock=function() return 0 end,
    after=function() after=after+1 end}).tick()
assert(after==1)
print('sp_test ok')
