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
    {'^Stellar Closet has a look','closet_stuck'},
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
    -- The notice for an answer: its own words, else the answer itself (English, as the log has it).
    local function told(line)
        local key,arg=Front.key(line)
        if key then o.tell(key,arg) else o.tell('said',tostring(line)) end
    end
    -- A kept closet look back: said when it came back or could not; nothing when there was none or a newer one is on.
    local function give_back()
        local back,why=o.aside.give()
        if back==true then o.tell('closet_back')
        elseif back==false then o.tell('closet_lost') end
        return why
    end
    function self.character(sub,extra)
        local row=(extra==nil or extra=='mix') and sub~=nil and Roster.get(sub)
        local took,why=nil,nil
        if row and o.aside and o.wear then took,why=o.aside.take() end
        if took==false then
            o.tell('closet_stuck')
            return false,'Stellar Closet look not set aside: '..tostring(why)
        end
        local ok,line=o.commands.character(sub,extra)
        if row then
            if ok then o.tell('on',row.name) else told(line) end
            if took then
                if ok then o.tell('closet_aside') else give_back() end
            end
        elseif sub=='off' and extra==nil then
            told(line)
            if ok and o.aside and o.aside.kept() then give_back() end
        elseif sub=='list' and extra==nil and ok then
            local names={}
            for i,id in ipairs(Roster.list) do names[i]=Roster.get(id).name end
            o.tell('list',table.concat(names,', '))
        else told(line) end
        return ok,line
    end
    return self
end
return Front
