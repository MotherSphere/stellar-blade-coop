-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The day/night cycle's table and rules, with no engine call (tests/lua/world/daynight/rule_test.lua). Each map that
-- shows the cycle has a row: its horizon hz (the sun's light goes under it), its noon heading (from the map's main
-- preset, so noon shadows fall the way SB's artists drew them) and how its sky is dressed. A map with no row, or a
-- fixed one, keeps Stellar Blade's own light. The hour and the sun come from the native part's sky= status line
-- (world/daynight/sky.h): Lua never computes the clock.
local Rule={}

local BG='/Game/Art/BG/WorldMap/SubLevel/'
local NK='/Game/DLC_2/Art/BG/WorldMap_NK_MiniGame/SubLevel/'
local HALL={sun='Sun',sky='SkyLight'} -- SBO's halls: engine lights, manual exposure.

-- Xion's lamps (world/daynight/lamps.lua), streaming level packages from E04.umap, all LevelStreamingAlwaysLoaded
-- (weather/ghidra/env.md, Build read 2026-12-04, Task 10.1): night, the 236 and 23 lamps SB's night sequence
-- (EnvObj_Xion01_Light_Phase3_Night) shows; day, the day light levels that sequence hides; power, the level SB's
-- Light_Phase1 and Light_Phase2 show while Xion's power is off in the story (Phase3 and Phase3_Night hide it).
local XION_LAMPS={night={BG..'E04/E04_Area02_Light_Night',BG..'E04/E04_Area04_Light_Night'},
    day={BG..'E04/E04_Area02_Light_A_01',BG..'E04/E04_Area04_Light_A_01'},power=BG..'E04/E04_Area02_Light_OFF_VER'}

-- Keys: the world's package path lowercased, as U.map_of gives it. sky: real (the domes hidden, the SkyAtmosphere
-- draws the sky), creator (SB's SkyCreator turns its own sun, moon and stars), painted (Xion: a day dome and SB's
-- night dome) or engine (SBO's own maps: no SB env settings, Lua drives the Sun and SkyLight actors). stars: layer
-- (SBO's star layer on the first hidden dome), creator, night_dome or none. levels: streamed sublevels with a
-- SkyCreator and no dome, watched as the domes' are (Spire 4's _05). lamps: the lamp levels (XION_LAMPS above).
-- twins: the world's env volumes are searched for night twins (Rule.twins).
Rule.MAPS={
    ['/game/art/bg/worldmap/e03_wasteland_p/e03_wasteland_p']={cycle='on',hz=8,heading=0,sky='real',
        domes={'/Game/Art/BG/WorldMap/E03_WasteLand_P/E03_SubLevel_ENV/E03_ENV.E03_ENV:PersistentLevel.Sky_Sphere'},
        stars='layer'},
    ['/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p']={cycle='on',hz=2,heading=200,sky='creator',
        stars='creator'},
    ['/game/art/bg/worldmap/level_p/f02']={cycle='on',hz=8,heading=88,sky='real',
        domes={BG..'F02/F02_ENV.F02_ENV:PersistentLevel.SM_SkySphere'},stars='creator'},
    ['/game/art/bg/worldmap/level_p/f01']={cycle='on',hz=8,heading=88,sky='real',
        domes={BG..'F01/F01_ENV.F01_ENV:PersistentLevel.SM_SkySphere'},stars='creator'},
    ['/game/art/bg/worldmap/level_p/e04']={cycle='on',hz=8,heading=205,sky='painted',stars='night_dome',
        day_dome=BG..'E04/E04_SkySphere_01.E04_SkySphere_01:PersistentLevel.SM_SkySphere2',
        night_dome=BG..'E04/E04_SkySphere_01.E04_SkySphere_01:PersistentLevel.SM_SkySphere_NIGHT',
        flag=BG..'E04/E04_ENV_VOL.E04_ENV_VOL:PersistentLevel.E04_Area_02_Global_ENV_01_NIGHT',lamps=XION_LAMPS,
        twins=true},
    ['/game/art/bg/worldmap/dungeon_p/matrix_xi']={cycle='on',hz=8,heading=172,sky='real',
        domes={BG..'Matrix_XI/Matrix_XI_ENV.Matrix_XI_ENV:PersistentLevel.SM_SkySphere'},stars='layer'},
    ['/game/art/bg/worldmap/level_p/b07']={cycle='on',hz=8,heading=242,sky='real',stars='creator',domes={
        BG..'B07/B07_Skysphere_01.B07_Skysphere_01:PersistentLevel.SM_SkySphere3',
        BG..'B07/B07_Skysphere_02.B07_Skysphere_02:PersistentLevel.SM_SkySphere2',
        BG..'B07/B07_Skysphere_03.B07_Skysphere_03:PersistentLevel.SM_SkySphere4',
        BG..'B07/B07_Skysphere_04.B07_Skysphere_04:PersistentLevel.SM_SkySphere2'},
        levels={BG..'B07/B07_Skysphere_05'}}, -- B07's sky sublevels stream (LevelStreamingDynamic), as E04's does.
    ['/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_p']={cycle='on',hz=8,heading=60,sky='real',
        domes={NK..'Waste/NK_MiniGame_Waste_ENV.NK_MiniGame_Waste_ENV:PersistentLevel.Sky_Sphere'},stars='layer'},
    ['/game/dlc_2/art/bg/worldmap_nk_minigame/nk_minigame_02_p']={cycle='on',hz=8,heading=76,sky='real',
        domes={NK..'City/NK_MiniGame_City_ENV.NK_MiniGame_City_ENV:PersistentLevel.City_Sky_Sphere_1'},stars='layer'},
    ['/game/art/bg/worldmap_dlc_01/level_p/mxiii_p']={cycle='on',hz=2,heading=85,sky='engine',
        engine={sun='Sun',sky='SkyLight',ppv='Z0_PPV_Desert'}}, -- Zone 0 runs auto exposure.
    ['/game/sbo_lobby/lobby_hotel']={cycle='on',hz=8,heading=308,sky='engine',engine=HALL},
    ['/game/sbo_lobby/lobby_station']={cycle='on',hz=8,heading=61,sky='engine',engine=HALL},
    ['/game/sbo_lobby/lobby_cloister']={cycle='on',hz=8,heading=230,sky='engine',engine=HALL},
    ['/game/sbo_lobby/lobby_foyer']={cycle='on',hz=8,heading=61,sky='engine',engine=HALL},
    ['/game/dlc_2/art/bg/worldmap_nk/nk_p']={cycle='fixed'}, -- Night by design; SBO's FFA arena.
    ['/game/art/bg/worldmap/level_p/g03']={cycle='fixed'}, -- The prologue's beach.
    ['/game/art/bg/worldmap/level_p/c05']={cycle='fixed'}, -- Covered; its ending sunset and night are story.
    ['/game/art/bg/worldmap/dungeon_p/alteslab_p']={cycle='fixed'}, -- No sunlit volume.
    ['/game/art/bg/worldmap/dungeon_p/abysslab_p']={cycle='fixed'},
    ['/game/art/bg/worldmap/dungeon_p/ending_p']={cycle='fixed'},
    ['/game/art/bg/worldmap/dungeon_p/epilogue_p']={cycle='fixed'},
    -- The Terrace hall: its cooked light is a moon (Rule.TERRACE gives its day).
    ['/game/sbo_lobby/lobby_terrace']={cycle='on',hz=8,heading=65,sky='engine',engine=HALL,terrace=true},
    -- SBO Xion: its module's day table picks the live volumes first, then the cycle draws the hour on them. Its pak
    -- streams SB's E04_SkySphere_01, so Xion's domes. No story-night flag: the day table keeps that volume off.
    ['/game/sbo_world/xion_p']={cycle='on',hz=8,heading=205,sky='painted',stars='night_dome',
        day_dome=BG..'E04/E04_SkySphere_01.E04_SkySphere_01:PersistentLevel.SM_SkySphere2',
        night_dome=BG..'E04/E04_SkySphere_01.E04_SkySphere_01:PersistentLevel.SM_SkySphere_NIGHT',
        -- Its pak streams the two night levels (Task 10.3), not SB's power story. alone: no SB light sequence plays
        -- in this world, so the levels keep the shown state they start with (env.md: the AlwaysLoaded constructor
        -- 0x144842F80 calls SetShouldBeVisible(1)) until we write the day side, even while the sky is not ours.
        lamps={night=XION_LAMPS.night,alone=true},twins=true},
    ['/game/lobby/lobby']={cycle='fixed'}, -- The title world.
}
-- SB's star sky of the Nest's night ending, the material of SBO's star layer.
Rule.STARS='/Game/Art/BG/WorldMap/SubLevel/C05/C05_Material/Ending/001_A_MI_C05_Star_SKY.001_A_MI_C05_Star_SKY'
Rule.CREATOR='/Script/SkyCreatorPlugin.SkyCreator'
Rule.STARS_AT=-8 -- The sun's elevation under which the stars show: the sky is dark by then.
Rule.NIGHT_DOME_AT=-4 -- Where the moon takes over from the sun (world/daynight/sky.h).

function Rule.row(map) return map and Rule.MAPS[map] or nil end

-- The Terrace hall's day (DESIGN-A 6.4, from SBO's zSBO_Lobby container read on 2026-11-20): its Sun 7.5 lux at
-- 5000 K by day; its height fog's star cube swapped for SB's day HDRI with a white tint; its lamps, the lights whose
-- actor name starts with night (24 in Lobby_Terrace_Lounge), hidden while the sun is above Rule.NIGHT_DOME_AT.
Rule.TERRACE={sun=7.5,kelvin=5000,cube='/Game/Art/BG/Common/HDRI/01_HDR_12288x6144.01_HDR_12288x6144',lamps='^night'}

-- The Terrace's Sun at the sun's elevation el with the native line's light factor k: its intensity, its temperature
-- (nil: the cooked one) and whether it is the day side. By day 7.5 lux times k at 5000 K. From -4 degrees down the
-- cooked moon (original, its own temperature), faded in to -12 degrees as SB's moon is on the other maps.
function Rule.terrace_sun(el,k,original)
    if el>Rule.NIGHT_DOME_AT then return Rule.TERRACE.sun*k,Rule.TERRACE.kelvin,true end
    local t=math.max(0,math.min(1,(Rule.NIGHT_DOME_AT-el)/8))
    return original*t*t*(3-2*t),nil,false
end

-- The request for the native part with its reason, for s={setting, test ('on'|'off'|nil), solo, pinned (minute|nil),
-- map, photo, frozen, night, lobby, story_night, zt (the native line's zone type, nil before a read), match_hour (a
-- private match's pinned minute, nil for none)}. First match wins. A Boss Challenge zone (zt 5) on a map with SB's env
-- settings and the training room (zt 2) keep SB's light. SBO's own maps (the halls, SBO Xion) are type-5 zones too:
-- they keep the cycle. The setting and coop daynight off count in solo
-- only (solo nil: no link, solo): an online session, a match and the realm keep the cycle. SB's screens, talks and cutscenes are no input: the
-- world stays in view behind them (SB's menu studio has no sun and no fog). Photo mode holds the hour, so does frozen:
-- our pause tag held for another player's photo mode, the host's cutscene or coop freeze (the status's photo line,
-- frozen=1).
function Rule.decide(s)
    local row=Rule.row(s.map)
    local solo=s.solo~=false
    local off=not s.setting and solo and 'daynight=off' or s.test=='off' and solo and 'coop daynight off'
        or not s.map and 'no map'
        or (not row or row.cycle~='on') and 'fixed map' or s.lobby and 'SBO lobby'
        or s.story_night and 'Xion story night'
        or s.zt==5 and row.sky~='engine' and not s.map:find('^/game/sbo_') and 'Boss Challenge'
        or s.zt==2 and 'training room'
    if off then return 'sky off',off end
    if s.photo then return 'sky hold','photo mode' end
    if s.frozen then return 'sky hold',"another player's pause" end
    local tail=' '..row.hz..' '..row.heading
    if s.pinned then return 'sky hour '..s.pinned..tail,'pinned' end
    if s.match_hour then return 'sky hour '..s.match_hour..tail,'match hour' end
    if s.night then return 'sky hour 0'..tail,'Night Operation' end
    return 'sky cycle'..tail,'clock'
end

-- Copy of world/weather/rule.lua's solo, for world.daynight.
-- Solo, for s={mode, members (link.members()), match (link.match()), realm}: no member linked (hosting with nobody
-- linked counts), no match, no realm join (online/mmo's joined flag).
function Rule.solo(s)
    for _,m in ipairs(s.members or {}) do if m.linked then return false end end
    return s.match==nil and not s.realm
end

-- The sky= line of the native status as a table (numbers, tint a list of 3, moon and seen booleans), or nil when the
-- text has none (an older DLL).
function Rule.native(text)
    local line=text and ('\n'..text):match('\nsky=([^\r\n]*)')
    if not line then return nil end
    local t={state=line:match('^(%S+)')}
    for k,v in line:gmatch('(%w+)=(%S+)') do
        if k=='tint' then
            t.tint={}
            for c in v:gmatch('[^,]+') do t.tint[#t.tint+1]=tonumber(c) end
        elseif k=='moon' or k=='seen' then
            t[k]=v=='1'
        else
            t[k]=tonumber(v)
        end
    end
    return t
end

local HOUR='hour: a number from 0 to under 24'
-- The command's hour as a minute of the game day: plain digits with a decimal point, 0 to under 24.
function Rule.minute(text)
    local h=type(text)=='string' and text:match('^%d+%.?%d*$') and tonumber(text)
    if not h or h>=24 then return nil,HOUR end
    return math.floor(h*60)
end

-- The sky dressing at the sun's elevation el: the domes to hide, whether SBO's star layer and SB's night dome show.
function Rule.dress(row,el)
    return {hide=row.sky=='real' and row.domes or {},stars=row.stars=='layer' and el<=Rule.STARS_AT,
        night_dome=row.night_dome~=nil and el<=Rule.NIGHT_DOME_AT}
end

-- How far the star layer has faded in: 0 at the moon's start (-4), 1 at full stars (-8).
function Rule.star_fade(el)
    return math.max(0,math.min(1,(Rule.NIGHT_DOME_AT-el)/(Rule.NIGHT_DOME_AT-Rule.STARS_AT)))
end

-- Our hour on a SkyCreator whose own day runs from rise to set: our 04:00 to 20:00 onto its rise to set, our night onto
-- the rest, so its stars and moon turn with our sun.
function Rule.creator_time(hour,rise,set)
    if hour>=4 and hour<20 then return rise+(hour-4)/16*(set-rise) end
    return (set+(hour-20)%24/8*(24-set+rise))%24
end

-- Xion's night twins (DESIGN-A 6.6) among volumes={{name=actor name, data=its EnvSettingData's name}}: each volume
-- named <stem>_NIGHT or <stem>_Night whose preset's name says night, with the volume named <stem>, as {day=, night=}
-- in the list's order, at most 16 (the native part's kMaxTwins). Xion's E04_ENV_VOL gives 12 (weather/ghidra/env.md
-- #61): a night volume whose day twin has another name, or whose preset is a day one, has none.
function Rule.twins(volumes)
    local by={}
    for _,v in ipairs(volumes) do by[v.name]=v end
    local out={}
    for _,v in ipairs(volumes) do
        local stem=v.name:match('^(.+)_NIGHT$') or v.name:match('^(.+)_Night$')
        if stem and by[stem] and v.data and v.data:lower():find('night',1,true) and #out<16 then
            out[#out+1]={day=stem,night=v.name}
        end
    end
    return out
end

-- Real minutes until 20:00 (one game hour is 2.5 real minutes); 0 from 20:00 to 04:00.
function Rule.until_night(hour)
    if hour<4 or hour>=20 then return 0 end
    return math.floor((20-hour)/0.4+0.5)
end

-- The third-party "Activate Day Night Cycle" plugin's file, three folders up from the mod's (UE4SS's Win64 folder).
function Rule.cps(mod_folder)
    return mod_folder:gsub('[\\/]+$','')..'\\..\\..\\..\\CPS\\Plugins\\activate_day_night_cycle.cps'
end

return Rule
