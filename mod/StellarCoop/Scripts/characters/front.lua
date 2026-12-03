-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop character as players meet it: characters/commands.lua's answer, a notice on screen for it (the UE4SS console
-- only writes UE4SS.log), and a Stellar Closet look set aside first (characters/aside.lua) instead of a refusal. A look
-- set aside comes back at coop character off; a character that does not go on gives it back at once.
-- o.commands is Commands.new's, o.aside an Aside (nil without the Steam link), o.tell(key, arg) shows the words of
-- ui/text's characters table, key with arg in its %s.
local Roster=require('characters.roster')
local Front={}
-- characters/wear.lua's and characters/commands.lua's answers -> the notice key and its %s, by their own words.
local SAID={
    {'^EVE plays as (.+)%. ','on'},
    {'^(.+) is off: EVE\'s own look is back%.$','off'},
    {'^No character is worn%.$','none'},
    {'^a coop wear suit is on','wear_on'},
    {'^a cutscene plays','cutscene'},
    {'^no EVE in the world','no_eve'},
    {'^(.+) is missing on this PC$','missing'},
    {'^EVE could not play as (.-):','failed'},
    {'^coop character needs','no_link'},
    {'^Use: coop character','use'},
}
function Front.key(line)
    for _,s in ipairs(SAID) do
        local arg=tostring(line):match(s[1])
        if arg then return s[2],s[1]:find('(',1,true) and arg or nil end
    end
    return nil
end
function Front.new(o)
    local self={}
    local function told(line,name)
        local key,arg=Front.key(line)
        if key then o.tell(key,arg or name) end
    end
    function self.character(sub,extra)
        local row=extra==nil and sub~=nil and Roster.get(sub)
        local took,why=nil,nil
        if row and o.aside and o.wear and not o.wear.worn() then took,why=o.aside.take() end
        if took==false then
            o.tell('closet_stuck')
            return false,'Stellar Closet look not set aside: '..tostring(why)
        end
        local ok,line=o.commands.character(sub,extra)
        if row then
            if ok then o.tell('on',row.name)
            else
                if took then o.aside.give() end
                told(line)
            end
            if ok and took then o.tell('closet_aside') end
        elseif sub=='off' and extra==nil then
            told(line)
            if ok and o.aside and o.aside.kept() then
                local back=o.aside.give()
                o.tell(back and 'closet_back' or 'closet_lost')
            end
        elseif sub=='list' and extra==nil and ok then
            local names={}
            for i,id in ipairs(Roster.list) do names[i]=Roster.get(id).name end
            o.tell('list',table.concat(names,', '))
        elseif not ok then told(line) end
        return ok,line
    end
    return self
end
return Front
