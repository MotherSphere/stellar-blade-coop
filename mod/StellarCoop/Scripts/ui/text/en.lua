-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- T.en of ui/text.lua (see there).
return {
    title='SBO',
    head={closet='STELLAR CLOSET',tools='TEST TOOLS',
        modes='MODES',
        session='SESSION',settings='SETTINGS',help='HELP',controls='CONTROLS',photo='PHOTO MODE',partner='PARTNER',
        ghost='GHOST',saves='SAVES',combat='COMBAT',display='DISPLAY',chat='CHAT',line='CO-OP LINE'},
    row={closet_key='Function wheel',
        emote_key='Emote wheel key',emote_pad='Emote wheel on a controller',
        scoreattack='Score attack',fishing='Fishing tournament',race_match='Doro race',
        photohunt='Photo hunt',sp='Survival Protocol',
        host='Host a session',leave='Leave the session',invite='Invite a friend (Steam)',find='Find a session',
        copy='Copy my code',remove='Remove %s',join_code='Join with a code',
        chat='Chat',options='Options',report='Write a bug report',close='Close',
        menu_key='Online menu',host_key='Host at once',status_key='Show the status',leave_key='Leave the session',
        photo_sync='Photo sync',photo_freeze_max='Longest pause',photo_ghost='Ghost in my photos',
        photo_name_tag='Name tag in my photos',photo_pause='Photo mode pause (experimental)',name_tag='Name tag',
        cloth='Ponytail cloth',dyes='Outfit colours',
        effects='Attack effects',send_rate='Poses sent a second',shared_enemies='Shared enemies (experimental)',
        drone='Her drone',sounds='Her sounds',faces='Face and shape keys',
        ui_scale='Menu size',ui_sounds='Menu sounds',ui_language='Menu language',partner_bar='HP marker',
        partner_arrow='Off-screen arrow',partner_card='Partner card',card_details='Ping and map on the card',
        who_can_join='Who can join',friends_ask='Friends join without asking',
        max_players='Players',auto_coop_save='Co-op saves',enemy_hp_scale="Enemy HP (host's)",
        enemy_damage_scale="Enemy damage (host's)",enemy_balance_scale="Enemy balance (host's)",kill_credit='My kill rewards',
        same_place='Same place (experimental)',aggro="Enemies attack (host's)",
        hit_reactions='Shared flinches (experimental)',stagger_resist='Stagger resistance (experimental)',
        same_spawns='Same spawns (experimental)',enemy_extra="Extra enemies (host's)",
        bosses='Shared bosses (experimental)',boss_hp_scale="Boss HP (host's)",
        shared_quests='Shared quests (experimental)',
        shared_world='Shared world (experimental)',
        shared_story='Story together (experimental)',
        revive='Friend can revive me',
        cutscene_wait='Wait for host cutscenes',
        collide='Solid partner',
        follow_host='Follow the host',follow_key='Travel to the host',menu='Co-op menu',hangup='Hang up',
        status_overlay='Status line',race_key='Set a race checkpoint',
        bike='Bike',bike_key='Get on or off the bike',bike_pose='Riding pose (test)',
        gun_mode='Gun mode',gun_key='Bring out or put away the rifle',daynight='Day and night',weather='Weather',daynight_dark='Night darkness',
        pause_tab='Online tab in the pause menu',
        hide_popups='Hide popups online',
        spectate='Watch a friend when I fall',
        boss_finish="Boss finisher (host's)",
        reset_keys='Reset all keys'},
    functions={title='Functions',
        busy='No functions now: EVE is in a fight or a cutscene.',
        world='The function wheel opens in the game world only, with no menu open.',
        native='The function wheel needs the native part of this version.',
        off='The function wheel is off (the UI stopped).'},
    value={emote_pad_dpad_left='D-pad Left held',
        on='On',off='Off',both='Both',notice='Notice only',game='Game language',english='English',
        ask='Ask',always='Always',together='Fought or within 30 m',
        fought='Only enemies I fought',aggro_game='Both players',aggro_host='The host only',photo_pause_full='Full',
        photo_pause_scenery='Scenery live',compact='Compact',detailed='Detailed',
        boss_finish_first='First press',
        boss_finish_host='The host only',
        bike_pose_rig='Hidden copy',bike_pose_hold='On EVE',
        who_can_join_public='Public',who_can_join_friends='Friends only',who_can_join_invitation='Invitation',
        who_can_join_closed='Private',friends_ask_on='Off',friends_ask_off='On'},
    no_limit='No limit',minutes='%d min',seconds='%d s',percent='%d %%',press='Press a key',
    hint={move='Move',select='Select',back='Back',default='Default'},
    sit='Sit',stand='Stand up',
    lift_operate='Operate',
    line={prompt='Co-op line',free='The line is free. Host a session or join a friend.',
        open='Your session is open. Invite a friend from here.',linked='On the line with %s.'},
    confirm_host='Select again within 3 s to host an online session.',
    confirm_leave='Select again within 3 s to leave.',confirm_remove='Select again within 3 s to remove and block %s.',
    confirm_reset_keys='Select again within 3 s to reset every key.',
    reload='Saved. It takes effect when the mod reloads (game start or Ctrl+R).',
    capture='Press F1 to F12, with Shift, Ctrl or Alt if you like. Esc cancels.',
    clash='%s already uses this key.',f10='F10 opens the console.',
    keys='Use F1 to F12, with at most one of Shift, Ctrl, Alt.',
    unreadable='Not saved: coop-settings.txt cannot be read.',not_saved='Not saved: %s',
    report='The bug report goes to coop-report.txt in the mod folder.',
    chat={you='You',partner='Partner',said='%s: ',hint='Message · Enter to send · Tab: replies · Esc to close',
        no_session='Chat needs a session or the PvP lobby.',
        alone='No other player is connected yet: your messages stay on your screen.',
        off='Chat is off (SBO menu, Settings, Chat).',not_sent=' (not sent)',
        ui_off='The chat box is off (the UI stopped, see UE4SS.log).',
        -- The pad's keyboard and quick strip (online/session/ui/chat_pad.lua): its special keys, Keyboard.
        keys={shift='Shift',accents='àé¿',letters='abc',space='Space',delete='Delete',send='Send',quick='Replies',
            keyboard='Keyboard'},
        quick={'Follow me','Wait here','Ready','Thanks!','Nice!','Need help','Heading to camp','Be right back'}},
    partner={partner='Partner',down='DOWN',lost='connection lost',elsewhere='elsewhere · %s'},
    -- The status strip above the partner card (online/partner/hud.lua, status_overlay): its second row (detailed) holds
    -- the shared enemies, the same-place enemies (%d: how many), shared quests on and the poses sent a second (%d); its
    -- top row starts with paused while her photo mode pauses your game.
    overlay={enemies='Enemies %d',place='Same place %d',quests='Quests on',rate='%d/s',paused='paused'},
    -- The code box and the host's question (online/session/join.lua).
    join={title='JOIN WITH A CODE',hint='XXX-XXXX',join='Join',cancel='Cancel',
        bad='A join code is 7 letters and digits, like XXX-XXXX.'},
    -- A join Steam refused (T.join_refused, link/core.h's join_refusal() by EChatRoomEnterResponse): 2 gone, 3 closed,
    -- 4 full, 5 error, 6 banned, 7 limited, 8 group, 9 community, 10 blocked_you, 11 you_blocked, 15 rate; other: any
    -- other number (%d).
    join_refused={gone='Could not join: that game no longer exists.',
        closed='Could not join: that game is closed (a private session, or a match that started).',
        full='Could not join: that game is full.',
        error='Could not join: Steam had an unexpected error. Try again.',
        banned="Could not join: Steam has banned you from that game's lobby.",
        limited='Could not join: your Steam account is limited. Spending 5 USD on Steam lifts the limit.',
        group='Could not join: that Steam group is locked or disabled.',
        community='Could not join: your Steam account has a community ban.',
        blocked_you='Could not join: a player in that game has blocked you on Steam.',
        you_blocked='Could not join: you have blocked a player in that game on Steam.',
        rate='Could not join: too many tries in a short time. Wait a moment and try again.',
        other='Could not join: Steam response %d.'},
    -- The join popups (online/session/join.lua): the host's question (title, desc, left, accept and deny when SB's own
    -- words are missing) and the joiner's wait (wait_title with host when the host's name is empty, wait_desc,
    -- wait_left, close when SB's Close is missing).
    ask={title='%s wants to join',someone='A player',accept='Accept',deny='Deny',
        desc='They wait for your answer before they enter your game.',left='Declined in %d s if you do not answer.',
        wait_title="Waiting for %s's answer",host='the host',wait_desc='Close cancels your request to join.',
        wait_left='The host has %d s left to answer.',queue='Players waiting after this one: %d.',close='Close'},
    -- The question at the title (online/saves/saves.lua) and its notices.
    saves={title='CO-OP SAVES',new='Play co-op on copies of your saves?',
        new_about='StellarCoop copies your saves to separate co-op files, and Continue and Load Game then use those '
            ..'copies. Your own saves are not changed.',
        invite="Your friend's invite waits until your save loads.",
        old='Play co-op on your co-op saves?',
        old_about='Continue and Load Game then use your co-op copies. Your own saves are not changed.',
        convert='Convert and play co-op',play='Play co-op',solo='Play solo normally',later='Decide later',
        always="Don't ask again",always_value='Always co-op',
        switching='Switching to the co-op saves.',copying='Making the co-op copies: step %d of %d.',
        failed='The co-op saves could not be switched on. Your own saves were not changed.',
        see_log='coop-link.log says why',
        on='Co-op saves on: you play co-op copies of your saves. Your own saves are not changed.',
        off='Co-op saves off for this load: %s. You play your own saves.',
        build='Co-op saves are off: StellarCoop does not support this version of the game. You play your own saves '
            ..'until StellarCoop is updated.',
        -- The manual co-op slot's digit, twice.
        manual='Co-op now plays StellarBladeCoop0%s.sav. With the game closed, you can move StellarCoopSlot.txt out of '
            ..'the save folder, and StellarBladeSave0%s.sav unless you played it after that copy was made.'},
    -- The status line (core/link.lua's summary(): under the menu, and the status key's notice); %s: her Steam name, or
    -- friend.
    summary={stopped='Co-op: the Steam link stopped; coop status says why.',waiting='Co-op: waiting for Steam.',
        held='Co-op: invite held until your save has loaded.',rejoin="Co-op: rejoining your friend's game (try %s/3).",
        none='Co-op: not in a session.',alone='Co-op: hosting, no friend yet.',connecting='Co-op: %s is connecting.',
        friend='your friend',hosting='Co-op: hosting %s.',guest="Co-op: in %s's game.",paused=' Paused by %s.',
        lost=' Connection lost.'},
    -- Why the menu key did not open the menu (ui/kit/menu.lua).
    refused={off='The SBO menu is off (the UI stopped, see UE4SS.log): use the coop commands.',
        world='The SBO menu opens in the game world only.',
        paused='The SBO menu does not open while the game is paused or shows a menu.'},
    -- The ghost's notices (online/partner/puppet.lua): her name, her map, yours.
    ghost={failed='Ghost failed 3 times: the reason is in UE4SS.log.',away='%s is in %s, you are in %s.',
        mods='%s wears parts from mods your game cannot load: %s. They show on the base suit or are left out.',
        aside='The game crashed last time while the ghost used the mod asset %s. It stays off the ghost until coop cns '
            ..'reset.'},
    -- UE4SS-settings.ini's notices (main.lua, core/ue4ss_settings.lua): HookBeginPlay or bUseUObjectArrayCache on.
    ue4ss={hook='In UE4SS-settings.ini, HookBeginPlay is on: Stellar Blade can crash when EVE lets go of a movable '
            ..'crate. Set it to 0 (the Stellar Blade UE4SS 1.3 value).',
        cache='In UE4SS-settings.ini, bUseUObjectArrayCache is on: it can cause stutter and crashes at startup. Set it '
            ..'to false (the Stellar Blade UE4SS 1.3 value).'},
    -- The notice when a session starts with weather=off or daynight=off (world/weather/weather.lua): both stay on.
    -- toxic: the notice when a toxic storm starts where she is (world/weather/toxic/toxic.lua). forecast: the Online
    -- page's forecast section (world/weather/ui/forecast.lua): its header, the kinds and regions, a spell (kind, start,
    -- end), a running one (kind, end), calm (no spell in 2 hours). arrive and soon: the Xion notices
    -- (world/weather/ui/notice.lua): at an arrival (a spell or calm), 10 minutes before a spell (kind, start).
    weather={lock='Weather and day/night stay on in an online session.',
        toxic='Toxic storm. Get under a roof.',
        forecast='Weather forecast',
        kinds={rain='Rain',storm='Storm',snow='Snow',sand='Sandstorm',toxic='Toxic storm',wind='Wind'},
        regions={wasteland='Wasteland',desert='Great Desert',eidos7='Eidos 7',eidos9='Eidos 9',xion='Xion',matrix11='Matrix 11',spire4='Spire 4',nikke='NIKKE',matrix13='Matrix XIII',halls='SBO lobby'},
        spell='%s %s to %s',now='%s until %s',calm='Clear for 2 hours',
        arrive='Weather in Xion: %s.',soon='%s in Xion at %s.'},
    -- The notice for a module that failed to load (main/loader.lua), said once by main/pass.lua: %s is its name in
    -- modules, which holds one for each module of main.lua's list.
    module_off='%s is off until the mod reloads: it failed to load. UE4SS.log says why.',
    modules={['online.partner']='The ghost',['online.modes.nightop']='Night Operation',['fight.bosses']='Cut enemies',
        ['online.group']='Group play',['online.modes.race']='Doro races',['eve']="EVE's cut moves",
        ['story.scenes']='Cut scenes',['world.maps.matrix13']='Matrix XIII',['online.session']='Online sessions',
        ['online.photo']='Synced photo mode',['fight.enemies']='Shared enemies',['story.quests']='Shared quests',
        ['world.objects']='Shared world',['story.together']='Story together',['online.lobby']='The SBO lobby',
        ['vehicles.bike']='The bike',['world.daynight']='Day and night',['world.weather']='Weather',['cutmenus']='Cut menus',
        ['online.saves']='Co-op saves',
        ['world.teamshop']='Team shop',['fight.gunmode']='Gun mode',['online.modes.scoreattack']='Score attack',
        ['online.modes.fishing']='Fishing tournament',['online.modes.photohunt']='Photo hunt',
        ['world.maps.sboxion']='SBO Xion',['closet']='Stellar Closet',
        ['characters']='Characters',['world.xionlift']='Xion lift',
        ['online.auth']='SBO sign-in',['online.mmo']='Shared world',['online.staff']='Staff tools',
        ['online.modes.sp']='Survival Protocol',['fight.tiers']='World tiers',['world.raids']='Raid bosses',
        ['fight.scaling']='Enemy scaling'},
    -- The shared enemies' notices (main.lua): on, off, stopped, and what keeps coop fight on from sharing (%s: her
    -- name). The title question's buttons are saves.convert and saves.play.
    fight={on='Shared enemies on: %d enemies linked.',one='Shared enemies on: 1 enemy linked.',
        scale="Enemy HP %d %%, balance %d %% (the host's setting).",
        off='Shared enemies off. coop-link.log says why.',
        stopped='Shared enemies stopped until the game restarts. coop-link.log says why.',friend='your friend',
        you='Shared enemies need a co-op save, not your own. Quit to the title screen, choose Convert and play co-op '
            ..'(or Play co-op), then Continue or load the same slot.',
        you_manual='Shared enemies need a co-op save, not your own. With the co-op copies off, only the manual co-op '
            ..'slot counts (see INSTALL.md).',
        her_save='Shared enemies wait: %s plays their own save. They can switch at the title screen with Convert and '
            ..'play co-op (or Play co-op).',
        her_off='Shared enemies wait: %s has them off (SBO menu, Settings, Combat).',
        her_stopped="Shared enemies stopped for this run in %s's game. Their coop-link.log says why.",
        map='Shared enemies wait until you and %s are on the same map.',
        maxhp="Shared enemies: some enemies have another max HP in %s's game (another difficulty or New Game+). They "
            ..'stay unshared.',
        spectate='You are down. Watching %s. You get up when the boss falls or reaches its next phase.',
        watching='%s is down and watching.',
        qte_you='QTE for you.',
        qte_other='QTE for %s.',
        qte_missed='%s failed the QTE. QTE for you.',
        finisher='%s finishes the boss.',
        host_down='Shared enemies: %s is down. If they respawn at a camp, the enemies you share go back to full '
            ..'health.',
        paks='%s loads other .pak mods than you (%d there, %d here). Enemies that differ stay unshared.',
        mods_missing="%s uses mods you don't have: %s. Parts of their outfit from them look different here.",
        mods_other='%s uses other versions of mods you have: %s. Parts of their outfit from them may look different '
            ..'here.'},
    -- The DLC notice (main.lua, T.dlcs): the DLCs she has and you lack (theirs), those you have and she lacks (yours);
    -- %s: her name, then the DLCs' names.
    dlc={theirs="%s has DLCs you don't have: %s.",yours="You have DLCs %s doesn't have: %s."},
    -- The New Game+ notice (main.lua, T.cycle): %s her name, her cycle, her difficulty, your cycle, your difficulty.
    cycle={notice='%s is on %s (%s); you are on %s (%s). Enemies with another max HP stay unshared.',
        their_first='their first playthrough',your_first='your first playthrough',plus='New Game+ %d',
        normal='Normal',story='Story',hard='Hard'},
    -- Same place's notices (main.lua): how many enemies it moves, and why it went off (off with host or stopped; %s
    -- in host: her name, or fight.friend).
    pilot={on='Same place: %d enemies piloted.',one='Same place: 1 enemy piloted.',off='Same place off: %s',
        host="%s's game turned it off.",stopped='stopped by an error until the game restarts. coop-link.log says why.'},
    -- Same spawns' notices (main.lua): on, in the host's words or the guest's, stopped by same place's error, and
    -- enemies that differ between the two games (%s: her name, or fight.friend).
    spawns={host='Same spawns on: where you and %s stand within 100 m of each other in one zone, their game holds '
            ..'the same common enemies as yours.',
        guest='Same spawns on: where you and %s stand within 100 m of each other in one zone, your game holds the '
            ..'same common enemies as theirs.',
        stopped='Same spawns stopped by an error until the game restarts. coop-link.log says why.',
        differ="Same spawns: some enemies differ between your game and %s's (other .pak mods or fight_chars) and "
            ..'stay as they are. coop-link.log names them.'},
    -- Camp rests in a shared area, as the guest (main.lua): the host's rest reset the area in their game, or ours
    -- reset our own only. The revive by the friend (online/group/group.lua): she is down near us, we are down and she
    -- can revive us, she revived us, we revived her; and our game waiting while the host watches a cutscene. (%s: her
    -- name, or fight.friend.) The return after our death: the offer and always's notice (her name, follow_key). A
    -- member in a solo area (her name, then one of places by the zone type) and back from it (her name). A member's
    -- camp rest (online/group/group.lua, %s: her name, or someone): it reset this area in our game, or did not while we
    -- were busy for a minute; then the stop after too many resets. In a Survival Protocol run: the wait and her down
    -- with the bleed-out's seconds left (her name, then the seconds). Then the end of the bleed-out.
    group={rest="Enemies are back: the area reset in %s's game.",
        rest_guest="Shared area: only %s's camp rest brings its enemies back.",
        down='%s is down. Stand next to them for 3 s to revive them.',
        wait='%s can revive you: wait, or respawn at a camp.',
        wait_xion="%s can revive you. Otherwise you get up here in %d s.",
        wait_sp="%s can revive you in the next %d s.",
        down_sp="%s is down: %d s left. Stand next to them for 3 s to revive them.",
        bled="No revive now: you get up when the next wave starts.",
        revived='Revived by %s.',
        you_revived='You revived %s.',
        cutscene='%s is watching a cutscene. Your game waits until it ends.',
        back='%s is alive. Press %s to go back to them.',
        back_auto='Going back to %s in 5 s. Press %s to stay.',
        solo='%s is in %s. Online play waits until they are back.',
        places={training='the training room',spirit='the Matrix 11 demo room',test='a test zone',
            boss='a Boss Challenge',nikke='a NIKKE stage'},
        solo_back='%s is back.',
        rested='%s rested at a camp. The enemies of this area are back.',
        rest_skipped='%s rested at a camp. This area did not reset in your game: you were busy for a minute.',
        rest_stopped="Other players' camp rests no longer reset your area until the game restarts. UE4SS.log says why.",
        someone='A player'},
    -- The follow (online/group/travel.lua), the guest's: the offer when the host is on another map or far on hers (%s:
    -- her name, her map, follow_key), always's notice (her name, follow_key), the travel taken, no camp found, a
    -- guard of the moment, the host's last ground point missing or too old (her name), and the native part's refusal
    -- or a warp that never started. The function wheel's Warp to last camp (camp): going, a guest's press refused
    -- (the host leads), not a co-op save, no camp to warp to.
    travel={offer='%s is in %s. Press %s to travel to them.',
        auto='Following %s in 5 s. Press %s to stay.',going='Travelling to %s.',
        none='No camp you have found is near %s.',busy='You cannot travel now. Try again in a moment.',
        air='%s is not on solid ground. Try again in a moment.',
        noxion="SBO Xion is not ready on this PC: you cannot follow %s there.",
        failed='The travel did not start. UE4SS.log says why.',
        camp='Warp to last camp',camp_going='Warping to your last camp.',
        camp_guest='The host leads the online session. Only the host can warp to the last camp.',
        camp_coop='Warp to last camp works on a co-op save only.',
        camp_none='No camp to warp to yet. Rest at a camp first.'},
    -- The parked bike (vehicles/bike/ride.lua): a mount refused with the bike's distance and side from her camera (%d
    -- metres, then one of the four side words), refused before it is back on her map (2 s after her arrival) or while
    -- it is on another (%s: the map's name); the prompt once she comes within reach of it (%s: bike_key). At a Xion
    -- camp the paid fetch (vehicles/bike/fetch.lua): its offer after the far or another-map refusal (%s: bike_key, %d:
    -- the price, %s: the money's name as SB writes it in the game's language, else betacrystal), the payment under way
    -- and paid (the price, the name), too little money (the name, the price, then her count) and a failure.
    bike={far='Your bike is %d m away, %s.',ahead='ahead of you',behind='behind you',left='to your left',
        right='to your right',not_back='Your bike is not back yet.',other_map='Your bike is on another map: %s.',
        prompt='%s: get on the bike',
        offer='Press %s again within 5 s to pay %d %s to bring it here.',
        paying='Paying %d %s for your bike.',paid='Your bike was brought here for %d %s.',
        poor='Not enough %s: %d needed, you carry %d.',
        unpaid='Your bike was not brought here. UE4SS.log says why.'},
    -- coop gift (cutmenus/mailbox.lua): a send that went (%d, %s: the count and the item's alias); one stopped with the
    -- items still there, with too few of them (the count carried, the alias), with the items maybe gone after the
    -- remove, with the items given back or not given back; a gift back in the inventory; her gift (%s: her name, or
    -- friend), or one to ourselves in coop loopback; our gift kept by her (the same) or by ourselves, or refused. The
    -- log keeps why.
    gift={sent="Gift sent: %d %s. It waits for your friend's answer.",failed='Gift not sent. UE4SS.log says why.',
        few='Gift not sent: you carry %d %s.',gone='Gift not sent. The items may be gone. UE4SS.log says why.',
        back='Gift not sent. The items came back. UE4SS.log says why.',
        lost='Gift not sent. The items could not be given back. UE4SS.log says why.',
        returned='Gift returned: %d %s are back in your inventory.',
        got='%s sent you %d %s: coop gift take puts them in your inventory.',
        got_self='You sent yourself %d %s: coop gift take puts them in your inventory.',kept='%s got your %d %s.',
        kept_self='You got your %d %s.',refused='Gift refused: the %d %s come back. UE4SS.log says why.',
        friend='your friend'},
    -- Gun mode (fight/gunmode/mode.lua): its notices while it is parked for its rebuild (gun_key shows it and does
    -- nothing else) or during an SBO match; one for each refused toggle: the drone aim held, no EVE, a state of hers or
    -- another module that holds her, a start that failed. round, reload and empty go on the reticle's round slot
    -- (fight/gunmode/ammo.lua): the round's name (NIKKE RAPID, a name, kept in every language), the reload, no round
    -- left.
    gun={rebuilding='Gun mode: rebuilding',
        match='Gun mode: not during a match. Rifle hits past 15 m do not count there yet.',
        round='NIKKE RAPID',reload='RELOADING',empty='NO AMMO',
        aim='Gun mode: release the drone aim first.',
        eve='Gun mode: EVE is not in the game world.',
        busy='Gun mode: EVE cannot take the rifle now. UE4SS.log says why.',
        failed='Gun mode: the start failed. UE4SS.log says why.'},
    -- Night Operation's run (online/modes/nightop/run.lua): its card at the top centre (the title, then the countdown,
    -- the wave or the next wave's countdown, each with the time left and the score), its result panel (the heading, the
    -- line under it, the rows) and its notices while the UI is off. success, fail and died are the game's own words,
    -- its StringTable_UI rows UI_Night_OperationSuccess, UI_Night_OperationFail and UI_Night_OperationFail_Des, which
    -- the panel reads from the game when it can; why: what ended a stopped run, by its reason. A run for two linked
    -- players: her card's title with the host's level (title_level, %s: one of levels, each level's word), the host's
    -- card while he waits for her answer, her notice when his countdown starts (%s his name, then his level), his
    -- notice when she cannot join (%s her name, then refuse's word), and whose EVE died (named, so no word agrees with
    -- a player's gender). earned: the points a run gave for the shop (online/modes/nightop/shop.lua), then the player's
    -- total; unpaid: a run's points that could not be credited (UE4SS.log says why).
    -- panel reads from the game when it can; why: what ended a stopped run, by its reason. A challenge (coop challenge)
    -- uses the same card, panel and end notice, with challenge's words: names, its name, the card's title in place of
    -- night.title and the %s of its notices (start, wave, clear); best, the panel's fifth row, which Night Operation
    -- shows too; record, the line under the heading after a success that wrote a new best; stopped, what ended a
    -- challenge stopped with coop challenge stop; coop_notice, her notice when the host starts a co-op challenge (the
    -- Shooting Range): its name, then his.
    night={title='NIGHT OPERATION',title_level='NIGHT OPERATION (%s)',
        levels={easy='Easy',normal='Normal',hard='Hard',nightmare='Nightmare'},
        starts='STARTS IN %d',wave='WAVE %d/%d',next='NEXT WAVE IN %d',score='SCORE %d',
        success='Operation Successful',fail='Operation Failed',died='All players have died.',time_up='Time is up.',
        why={stop='Stopped with coop nightop stop.',map='Ended by a map change or a load.',
            left='You were more than 80 m from the start for 10 s.',slot='This save is no longer a co-op save.',
            link='A Steam session started during a solo run.',
            mate='Your partner left the run.',lost='The link to your partner was lost.',
            error='Stopped by an error. UE4SS.log says why.'},
        waves='Waves cleared',kills='Kills',points='Score',time='Time',start_notice='Night Operation starts in %d s.',
        wave_notice='Night Operation: wave %d/%d.',clear_notice='Night Operation: wave %d cleared.',
        end_notice='%s: %d/%d waves cleared, %d kills, score %d, time %s.',
        waiting='WAITING FOR PARTNER',coop_notice='%s started Night Operation (%s). It begins in %d s.',
        refused='%s cannot join the run: %s.',refuse={far='more than 50 m from you',map='on another map',
        slot='not on a co-op save',busy='already in a run',near='enemies or people within 40 m',
        taken='monsters of an earlier run are still there',none='no answer'},mate_died="Your partner's EVE died.",
        you_died='Your EVE died.',
        earned='Night Operation: +%d points, %d in all.',
        unpaid='Night Operation: the points could not be saved. UE4SS.log says why.',
        booked='Night Operation starts once you leave Xion and no one is within 40 m.',
        host_only='In an online session, only the host starts Night Operation.',
        pair_only='Night Operation does not run in a session of more than 2 players.',
        shop_failed='The Night Operation shop could not open. UE4SS.log says why.'},
    challenge={names={swarm='Antlion Swarm',skulls='Skull Squad',gauntlet='Gauntlet',targets='Target Practice',
        range='Shooting Range'},
        best='Best',record='New personal best.',stopped='Stopped with coop challenge stop.',
        start_notice='%s starts in %d s.',wave_notice='%s: wave %d/%d.',clear_notice='%s: wave %d cleared.',
        coop_notice='%s: %s started the challenge. It begins in %d s.'},
    -- The shared quests' notices (main.lua): on with her, waiting for a co-op save, stopped, her side off, and one
    -- per quest note; %s: her name (or fight.friend), the quest's row name, a zone or the quest's number, in that
    -- order where they appear.
    quests={on='Shared quests on with %s.',
        save='Shared quests need a co-op save, not your own. They start once you load one.',
        stopped='Shared quests stopped until the game restarts. coop-quests.log says why.',
        partner_off='%s stopped sharing quests.',
        ahead_host='%s is ahead of you on %s. Nothing is undone; the step stays in their save.',
        ahead_guest='You are ahead of %s on %s. Nothing is undone; the step stays in your save.',
        behind='You are behind %s on %s. Finish it in your own game to share it again.',
        zone="%s's step on %s waits until you reach %s.",
        board='%s is ready: hand it in at your request board.',
        kill='%s waits until you kill its target yourself. coop quests force %s skips that step.',
        forced='%s: the held step was applied.',
        forced_warp='%s: the held step was applied, and the game moves you for it.',
        not_forced='%s: nothing to force. coop quests status lists what each quest waits for.'},
    world={on='Shared world on with %s.',
        stopped='Shared world stopped until the game restarts. coop-link.log says why.'},
    story={on='Story together on with %s.',
        stopped='Story together stopped until the game restarts. coop-link.log says why.'},
    -- The Doro race's words (online/modes/race/run.lua, ui/hud.lua): its panel, banners and results on the HUD, its
    -- notices (the feed, or the line above EVE), and why a race ended early for you (why), was raced alone (refused:
    -- the host's, her answer) or was not joined (declined: the guest's, the host's track); %s: her name, a track's name
    -- or a key's, in order. A match round's results note (still: the players still racing; best; unranked) and, with
    -- the UI off, our place (placed: ours, of how many). match: the notices of a Doro race round in a match lobby
    -- (online/modes/race/match/game.lua): why we sit out the round, the host's room with no track, the host who left
    -- and a round cancelled before its ranking.
    race={title='DORO RACE',cp='CP %d/%d',lap='LAP %d/%d',pos='POS %d/%d',go='GO!',wrong_way='WRONG WAY',
        missed='MISSED CHECKPOINT %d',finished='FINISHED',dnf='DNF',slot='Your start',waiting='Waiting for %s',
        results='RESULTS',fast='fast run',pause='paused',why={teleport='Moved more than 20 m at once.',
        map='Left the map.',quit='Quit the race.',left='The session ended.',late='Not finished 60 s after the winner.',
        time='Over the 15 min limit.',
        crowd='Doro races do not run in a session of more than 2 players.'},armed='Race ready: walk to your start.',
        armed_guest='%s starts a race: walk to your start.',false_start='False start: back to your start.',
        cancelled='Race cancelled.',out='%s left the race.',refused={map='%s is on another map. You race alone.',
        track='%s could not read the track. You race alone.',save='%s is not on a co-op save. You race alone.',
        silent='%s did not answer. You race alone.'},declined={map='%s started a race on another map.',
        track="%s's track could not be read.",save='%s started a race. Races need a co-op save.'},
        recording='Recording %s: press %s at each checkpoint.',dropped='Checkpoint %d set.',
        too_close='Too close: 15 m at least between checkpoints.',full='64 checkpoints already: save the track.',
        other_map='This track is on another map.',
        saved='Track %s saved, %d checkpoints.',
        still='Results still to come: %d.',best='New personal best.',unranked='Not ranked.',
        placed='Doro race: you placed %d of %d.',
        match={off="Doro races are off in the SBO menu's Settings: you sit out this round.",
            bike='Get off the bike to race in the next round.',
            seat='Get up from your seat to race in the next round.',
            night='A Night Operation run is on: you sit out this round.',
            save='Doro races need a co-op save: you sit out this round.',
            room='You are not in the waiting room: you sit out this round.',
            fence='The track runs outside this room: you sit out this round.',
            map='The track is on another map: you sit out this round.',
            busy='You are recording a track or testing the drive: you sit out this round.',
            refused='Your game could not start the race: you sit out this round. UE4SS.log says why.',
            track='The track did not arrive whole: you sit out this round.',
            notrack='No track here: record one in this room with coop race record.',
            host_left='The host left. This round has no ranking.',cancelled='The round was cancelled.'}},
    -- The SBO lobby's notices (online/lobby/sbo.lua): the co-op save before the entry, why an entry is refused (no),
    -- and what failed (fail). nightop and boss use the game's own name for each mode in each language, its
    -- StringTable_UI rows UI_Night and UI_BossRush_Title.
    sbo={saving='Saving the co-op game. Leaving the lobby brings you back here.',
        no={coop='The PvP lobby needs co-op saves (saves=coop).',
            lobby='The PvP lobby is off (sbo_lobby=off in coop-settings.txt).',steam='Steam is not ready.',
            partner='End the online session first.',fight='Not during a fight.',
            nightop='Not during a Night Operation run.',busy='Not now: the game is loading or travelling.',
            save='The game cannot save here.',boss='Not during a Boss Challenge.',
            queue='The game is saving. Try again in a moment.',
            record='An SBO session is still open. Quit to the title to restore the co-op save.',
            hall='Left the match: its lobby map is missing or a different version here.'},
        fail={save='The game did not save. Nothing changed.',warp='The lobby did not load. Nothing changed.',
            leave='Could not go back to Xion. Quit to the title: the co-op save is restored there.'}},
    -- The lobby menu (mockup B, online/lobby/ui/lobby.lua): its sub and page lines, a mode's name and line (desc), the
    -- rows (more and its tag for the modes not built yet), the status line under them, the members box and the waiting
    -- room's notice (room, %s: the menu key); the settings (mockup C): tabs, each setting's title (set; arena waits for
    -- stage 4) and value (val; race_ranking: the Doro race's ranking); the Leave question (pop). Outside English and
    -- French, Settings, Cancel, Difficulty, Equipment and Change are the game's own StringTable_UI words
    -- (UI_Lobby_Options, UI_Cancel, UI_Setting_GamePlay_Mode, UI_Equipment, UI_Setting_Rolling), and Search, Start and
    -- Normal Mode (UI_Interaction_T_Search, UI_BossRush_Start, UI_NormalMode) where the game's word means the same thing
    -- there.
    lobby={sub='PvP LOBBY · SBO',page='LOBBY · SBO',mode={race='Doro race',
            scoreattack='Score attack',
            ffa='Free-for-all'},
        desc={
            race='2 to 8 players race as Doros on the same track. The shortest time wins.',
            scoreattack='2 to 8 players play the same challenge at once. The best score wins, then the shortest time.',
            ffa='2 to 8 players. First to 20 kills, or the best score after 10 minutes. You respawn after 4 s.',
            more='More modes come in later versions.'},row={track='Track',
            challenge='Challenge',
            search='Search',cancel='Cancel',private='Private match',
            code='Code %s',join_code='Join with a code',room='Waiting room',settings='Settings',leave='Leave',
            more='More modes'},tag={picked='picked',
            soon='soon'},status={idle='Pick a mode, then Search.',searching='Searching…',
            open='In the lobby, %d of %d',full='Lobby full, %d of %d',start='Starting in %d s',
            private='Private match, %d of %d',created='No lobby found. Yours is open.',copied='Code copied.'},
        members='Members',count='%d of %d',you='you',host='host',connecting='connecting…',lost='lost',
        empty='No lobby yet. Search finds one or opens one.',empty_search='Looking for a public lobby of this mode.',
        hint={change='Change',tabs='Tabs'},room='Lobby menu: %s, or hold View',tab={match='MATCH',sbo='SBO'},
        head={lobby='LOBBY'},set={track='Track',
            challenge='Challenge',ranking='Ranking',
            damage='Damage between players',
            room='Map',hour='Hour',players='Players',finish='End',tie='Tie',respawn='Respawn',
            protection='Spawn protection',difficulty='Difficulty',equipment='Equipment',arena='Arena',start='Start',
            lobby='Lobby',version='Version',mute='Mute %s'},val={
            race_ranking='Shortest time, ties within 0.01 s',
            ranking='Best score, then shortest time',
            damage='None',host_pick="Host's pick",
            random='Random',clock='Shared clock',hour='%s:00',
            players='2 to 8',finish='20 kills or 10 min',
            tie='Sudden death, 60 s at most',respawn='4 s',protection='6 s, ends when you attack',
            difficulty='Normal for everyone',equipment='The same for everyone',
            start='10 s from 2 players, 5 s when full',public='Public',private='Private, code %s',
            version='%s, protocol %d'},pop={leave_title='LEAVE THE LOBBY',
            leave='Go back to Xion? You return where you talked to the recruiter.'}},
    -- Find a session (online/session/ui/sessions.lua): the Select and Refresh hints, the host's revive rule as the
    -- joiner reads it, the status line, the friend mark, the version in the details (protocol, game build) and the
    -- footer with ours.
    sessions={ask='Ask to join',refresh='Refresh',empty='No open session.',
        revive='You can revive the host',
        failed='The search failed. Refresh to try again.',idle='Press Refresh to search.',
        wait='You can search again in %d s.',friend='Steam friend',version='Protocol %s, game build %s',
        footer='Your version: protocol %s, game build %s. Sessions of other versions are not listed.'},
    -- Create a session (online/session/ui/create.lua): its page title, the rules header, the Start row, why a locked
    -- row cannot change and Who can join's value explained in the right pane.
    create={title='Create a session',rules='SESSION RULES',start='Start',
        locked='coop-settings.txt cannot be read: this setting cannot change now.',
        who={public='Listed in Find a session for players of your version. Players who are not your Steam friends ask '
            ..'to join.',
            friends='Only your Steam friends can join. They find it in Find a session or in Steam.',
            invitation='Not listed. Players join with a Steam invite or your join code.',
            closed='Nobody can join, not even with an invite or a code.'}},
    -- Score attack (online/modes/scoreattack/ui/board.lua, game.lua): the in-round board's wave and end words (ending:
    -- win, time, dead, stop); the result panel's line under its heading (mine: the end word, the score, the time); its
    -- note (waiting, unranked; the record line is challenge.record); why a round ends without a ranking (host_left,
    -- cancelled); why a player sits out a round (out: off, bike, night, room, refused). With the UI off: her run's end
    -- (end_notice: the challenge, the end word, the score, the time) and her place (placed: hers, of how many).
    scoreattack={wave='Wave %d/%d',ending={win='Cleared',time='Time up',dead='Died',stop='Stopped'},
        mine='%s · score %d · %s',
        waiting='Results still to come: %d.',
        unranked='Not ranked.',
        host_left='The host left. This round has no ranking.',
        cancelled='The round was cancelled.',
        out={off="Score attack is off in the SBO menu's Settings: you sit out this round.",
            bike='Get off the bike to play the next round.',
            seat='Get up from your seat to play the next round.',
            night='A Night Operation run is on: you sit out this round.',
            room='You are not in the waiting room: you sit out this round.',
            refused='Your game could not start the challenge: you sit out this round. UE4SS.log says why.'},
        end_notice='%s: %s, score %d, time %s.',
        placed='Score attack: you placed %d of %d.'},
    -- The fishing tournament (online/modes/fishing/ui/board.lua): the corner board's title line (head, then the
    -- countdown, the time left or up); the result panel's heading (title), the line under it (mine: our points and
    -- fish), a ranking row's fish and its notes (waiting, unranked, best, norank); the notices: the start (start: the
    -- host's name, the minutes), why a player sits out (out: off, slot, table), why a tournament ends with no ranking
    -- (host_left, cancelled), a reloaded game (reloaded). With the UI off: GO (go: the minutes), each change of our
    -- place and points (standing), our end (end_notice: points, fish), the first three (top: their entries, each
    -- place, name and points, joined by sep) and our place (placed: ours, of how many).
    fishing={head='FISHING',count='Starts in %d',up='Time up',title='Fishing tournament',mine='%d points · %d fish',
        fish='%d fish',waiting="Waiting for the host's ranking.",unranked='Not ranked.',best='New personal best.',
        norank='No ranking came from the host.',start='%s starts a fishing tournament: %d min.',
        out={off="Fishing tournament is off in the SBO menu's Settings.",
            slot='Load a co-op save to fish in the tournament.',
            table='Could not read the fish table.'},
        host_left='The host left. This tournament has no ranking.',cancelled='The tournament was cancelled.',
        reloaded='Your game reloaded: your catches no longer count in this tournament.',
        go='Fishing tournament: start fishing. %d min left.',standing='Fishing tournament: place %d, %d points.',
        end_notice='Fishing tournament: time up, %d points, %d fish.',top='Fishing tournament: %s.',entry='%d. %s %d',
        sep=', ',placed='You placed %d of %d.'},
    -- The photo hunt (online/modes/photohunt/ui/board.lua): the card's title line (head, then the countdown, the time
    -- left or up), each target's taker (open, you or her name) and its last line (card: our points and place); the
    -- targets' names (cat, butterfly and fish with the row's number, memory); a world's name with its preposition
    -- (places: Xion, WasteLandA, WasteLandB, other with the alias); the result panel's heading (title), the line under
    -- it (points) and its notes (waiting, unranked, best, norank); the notices: the start (start: the host's name, the
    -- world, the three targets joined by sep, the minutes) and the Camera's after it (camera), a target taken (took:
    -- the taker's name and the target; you_took), why a player sits out (out: off, slot, checks), why our photo checks
    -- stopped (stopped: fault, unpinned, names), why a photo hunt ends with no ranking (host_left, cancelled), a
    -- reloaded game (reloaded), a shot's words for a drawn target once the selfie mode closes (shot: counts, yours,
    -- close with the target; taken with the target and the taker's name). With the UI off: GO (go: the minutes), our
    -- end (end_notice: our points), the first three (top: their entries, each place, name and points, joined by sep)
    -- and our place (placed: ours, of how many). one: card, points and end_notice for 1 point, with no number.
    photohunt={head='PHOTO HUNT',count='Starts in %d',up='Time up',open='open',you='you',card='%d points · place %d',
        cat='Cat %d',butterfly='Butterfly %d',fish='Fish %d',memory='Memory of Xion',
        places={Xion='in Xion',WasteLandA='in the Wasteland',WasteLandB='in the Great Desert',other='in %s'},
        title='Photo hunt',points='%d points',waiting="Waiting for the host's ranking.",unranked='Not ranked.',
        best='New personal best.',norank='No ranking came from the host.',
        start='%s starts a photo hunt %s: %s. %d min.',camera='Use the Camera to take the photos.',
        took='%s took %s.',you_took='You took %s.',
        out={off="Photo hunt is off in the SBO menu's Settings.",
            slot='Load a co-op save to play the photo hunt.',
            checks='Photo checks are off in this game.'},
        stopped={fault='Photo checks stopped in this game: restart the game to play.',
            unpinned='Photo checks are off in this game.',
            names="This game does not know this photo hunt's targets: your photos do not count."},
        host_left='The host left. This photo hunt has no ranking.',cancelled='The photo hunt was cancelled.',
        reloaded='Your game reloaded: your photos no longer count in this photo hunt.',
        shot={counts='%s counts: 1 point.',yours='%s is yours already.',taken='%s was taken by %s.',
            close='%s was in your photo: get closer, centre it and face it.'},
        one={card='1 point · place %d',points='1 point',end_notice='Photo hunt over: 1 point.'},
        go='Photo hunt: take your photos. %d min left.',end_notice='Photo hunt over: %d points.',
        top='Photo hunt: %s.',entry='%d. %s %d',sep=', ',placed='You placed %d of %d.'},
    -- The pause menu's Online tab (ui/kit/pause_tab.lua): its word and the notice when the game stays paused.
    pause_tab={tab='Online',stuck='The game stayed paused, so the SBO menu did not open.',
        shop_stuck='The game stayed paused, so the shop did not open.'},
    -- The pause menu's Online page (ui/kit/online_page.lua): the left list's categories and the section headers.
    online_page={cat={sbo='SBO',session='Session',players='Players',world='Shared world',combat='Combat',modes='Game modes',
        controls='Controls',display='Display',others='Other players',photo='Photo mode',saves='Saves',help='Help'},
        sec={play='Play online',current='This session',hosting='Hosting',members='Members',
        sharing='What is shared',travel='Travel',difficulty='Difficulty',rules='Rules',modes='Modes',
        keyboard='Keyboard and mouse',controller='Controller',features='Features',all='All keys',interface='Interface',
        names='Names',sky='Sky',look='Look',sound='Sound',motion='Motion',chat='Chat',photo='Photo mode',saves='Saves',
        help='Help'}},
    -- The emote wheel (ui/kit/wheel.lua, eve/ui/wheel.lua): its hints, the centre's word while nothing is pointed at
    -- (after StringTable_UI's UI_HUD_Gesture) and why it did not open.
    wheel={title='Social action',release='Release: play',point='Point',next='Next category',
        world='The emote wheel opens in the game world only, with no menu open.',busy='No emote now: EVE is busy.',
        native='The emote wheel needs the native part of this version.',
        off='The emote wheel is off (the UI stopped): use coop emote.'},
    -- The emote wheel's page and slot names where the game has none (the Cut clips) or gives none (ui_language),
    -- after StringTable_UI's UI_Gesture_Category_* and UI_PhotoMode_Pose_*; left and right: the two waves.
    emote={cats={greetings='Greeting',expression='Expression',orders='Orders',emotion='Emotions',pose='Pose',
        dance='Dance',cut='Cut'},
        left='%s (left)',right='%s (right)',
        names={hello='Wave',salute='Salute',kungfu='Kung fu salute',toast='Toast',clap='Clap',heart='Heart hands',
        thumbsup='Thumbs up',victory='Victory',kiss='Kiss',bringiton='Bring it on',giveme='Give me',hush='Hush',
        reach='Reach',omg='OMG',what='What?',worry='Worry',wish='Wish',wedidit='We did it',charm='Charm',
        confident='Confident',cutie='Cutie',sweetie='Sweetie',squat='Squat',stretch='Stretch',warmup='Warm-up',
        walk='Walk',shutter1='Shutter chance 1',shutter2='Shutter chance 2',shutter3='Shutter chance 3',flow='Flow',
        nataraja='Natarajasana',somersault='Somersault',chariotstruggle='Chariot struggle',
        chariotcounter='Chariot counter',chariotfail='Chariot fail',chariottakedown='Chariot takedown',
        kalitakedown='Kali takedown',kaligrab='Kali grab'}},
    -- The co-op menu's TEST TOOLS pages (eve/ui/tools.lua, cutmenus/ui/devmenu.lua, fight/bosses/ui/viewer.lua).
    tools={done='Asked of the game.',
        eve={fly='Debug flight',slowmo='Slow motion',glide='Glide'},
        dev={title='Developer menu',eve='EVE',enemies='ENEMIES NEAR EVE',panels='PANELS',nodamage='No damage',
        stealth='Hidden from enemies',speed150='Speed x1.5',speed200='Speed x2',attack5='Damage x5 (adds up)',
        attack30='Damage x30 (adds up)',gauges='Beta and Burst refill',tachy='Tachy refills',tachyfull='Fill Tachy',
        heal='Full health',hp1='Health to 1',nolockswitch='Lock-on stays off',enemynodamage='Take no damage',
        enemynoai='Stop acting',enemyimmortal='Cannot die',enemyshield1='Shield to 1',enemybalance1='Balance to 1',
        enemyclear='Clear the enemies',clear='Clear all',devinfo='Developer panel',quest='Quests',
        player='Player info'},
        viewer={title='Cut models',model='Model',part='Part',skin='Skin',show='Show',cam='Free camera',
        remove='Remove',nothing='Nothing shown',leviathan='Leviathan',gardener='Gardener',tendril='Tendril',
        mann='Mann',nier='NieR machine',orcal='Orcal prototype',enya='Enya prototype'}},
    -- Stellar Closet on the pause menu's Equipment page (closet/equip/): its rows and pages (equip), a region page's
    -- label for each closet/slots.lua Slots.MENUS id (tabs), a name for each Slots.LIST slot (slots), a region page's
    -- None row (row), the answers of Clear preview pictures (thumbs) and the reset done. Outfit, pack, piece and morph
    -- names stay as their pack writes them.
    closet={
        -- The Equipment page's rows (closet/equip/rows.lua): the closet's own sorts after
        -- SB's (Custom: only the custom outfits; Stock: only the base-game suits), Reset, the preview picture rows and
        -- the suffix of a stock row SB does not own.
        equip={no_open='Open the pause menu: Stellar Closet is on its Equipment tab.',
            sorts={custom='Custom',stock='Stock',sb='Default',fav='Favorites'},
            reset='Reset Stellar Closet',no_favs='No favourites yet.',make_thumbs='Make preview pictures',clear_thumbs='Clear preview pictures',stock='(preview only)',
            -- The closet's pages on the Equipment page (closet/equip/page_model.lua).
            global='Global colours',no_tint='This stock outfit has no tint parameter on the body material.',wear='Wear',rename='Rename',delete='Delete',name='Name',
            save='Save',yes='Yes',no='No',
            reset_ask='Reset Stellar Closet? Every closet piece and colour comes off EVE.',
            clear_ask='Clear every preview picture?',delete_ask='Delete %s?',
            -- The Presets page (closet/equip/page_model.lua): its Save row, a preset's Load and Overwrite rows,
            -- the Overwrite question (%s the preset's name) and the line of a preset with a pack removed.
            save_look='Save current look',save_look_line="Saves EVE's whole look as a new preset.",
            load='Load',overwrite='Overwrite with current look',
            overwrite_ask='Overwrite %s with the current look?',missing='Missing pieces',load_failed='This preset did not load. UE4SS.log says why.',
            -- Our small tiles on the Equipment grid in SB's detail panel (closet/equip/page.lua): presets on the
            -- Presets tile, region on Head, coming on Torso, Arms, Hips, Legs and Body.
            tiles={presets="Save and load EVE's whole look.",region='The outfit pieces for this part of the body.',coming='This page is in beta. It is not ready yet.'},
            -- The hint line of the studio camera (closet/equip/page.lua over closet/equip/hints.lua): a key's word after
            -- its glyph (the pad) or its key name (the keyboard); sort: the closet's sort shown (%s its name); colour:
            -- the D-pad Right or Right arrow hint on a highlighted suit row or salon tile (its Colour and options page);
            -- colour_short: the same hint where the line does not fit two rows (Schizo 1 Dec 2026: 'Customize').
            -- camera: the Camera/Lighting mode's name; move: the keys, Shift + right drag and Square held with the
            -- right stick (the pad's glyphs before it) that move the light around her in it. rotate: the right stick's
            -- turn in it, shown as rotate/zoom (Y zooms); pan: LT held with the right stick there too; bright_hold:
            -- Square held with a trigger press (the Square glyph before it). save_preset:
            -- the top Equipment screen's Save preset (N, the pad's View); preset_saved: its line after a save (%s the
            -- preset's name). fav: a region piece's favourite mark (G, R3); preview: Make preview on a row of ours;
            -- snap and cancel: its framing mode's picture and way out. sorts.fav: a region page's Favorites sort.
            -- apply: the Colour & options page's Apply (Y, F): its piece worn with the options shown.
            hints={colour='Colour & options',colour_short='Customize',camera='Camera/Lighting',pan='Pan/Height',light='Light',bright='Brightness',reset='Reset',leave='Leave',sort='Sort: %s',
                zoom='Zoom',rotate='Rotate',bright_hold='Hold + triggers: Brightness',move='Move light',
                save_preset='Save preset',preset_saved='%s saved',
                fav='Favorite',preview='Make preview',snap='Take picture',cancel='Cancel',select='Select',back='Back',
                letter='Change letter',value='Change value',apply='Apply'}},
        tabs={presets='Presets',head='Head',torso='Torso',arms='Arms',hips='Hips',intimate='Intimate',legs='Legs',body='Body',
            colour='Colour',weapon='Weapon',full='Full outfit'},
        slots={Face='Face',Hair='Hair',Ponytail='Ponytail',Ears='Ears',Eyes='Eyes',Makeup='Makeup',
            FaceTattoo='Face tattoo',HairAccessory='Hair accessory',Headwear='Headwear',Mask='Mask',Glasses='Glasses',
            EarringL='Earring L',EarringR='Earring R',BrowPiercing='Eyebrow piercing',NosePiercing='Nose piercing',
            SeptumPiercing='Septum piercing',LipPiercing='Lip piercing',TonguePiercing='Tongue piercing',
            TattooChest='Chest tattoo',TattooStomach='Stomach tattoo',TattooBack='Back tattoo',
            TattooShoulders='Shoulder tattoo',UndergarmentTop='Bra',Chest='Top',Outerwear='Jacket',Cape='Cape',
            Collar='Collar',Necklace='Necklace',ChestHardware='Harness',NippleL='Nipple piercing L',
            NippleR='Nipple piercing R',Navel='Navel piercing',
            TattooUpperArm='Upper arm tattoo',TattooForearm='Forearm tattoo',TattooHand='Hand tattoo',
            Fingernails='Fingernails',Gloves='Gloves',Sleeves='Sleeves',BraceletL='Bracelet L',BraceletR='Bracelet R',
            Rings='Rings',Armbands='Armbands',
            TattooHips='Hip tattoo',TattooLowerBack='Lower back tattoo',TattooButt='Buttocks tattoo',
            UndergarmentBottom='Underwear',Pants='Bottoms',Belt='Belt',Garter='Garter',
            PubicHair='Pubic hair',Anus='Anus',TattooPubic='Pubic tattoo',ClitPiercing='Clit piercing',
            LabiaPiercing='Labia piercing',AnalPlug='Anal plug',
            TattooThigh='Thigh tattoo',TattooCalf='Calf tattoo',TattooFoot='Foot tattoo',Toenails='Toenails',
            Legs='Legwear',Shoes='Shoes',ThighStraps='Thigh straps',AnkletL='Anklet L',AnkletR='Anklet R',
            BaseBody='Body',SkinSuit='Skin suit',SkinTone='Skin tone',TanLines='Tan lines',SkinShine='Skin shine',
            Dermal='Body glow',TattooFull='Full-body tattoo',Weapon='Weapon',FullOutfit='Full outfit'},
        row={none='None'},
        -- The notice on a pack face not built on EVE's skeleton (closet/head/wear.lua).
        head={face_rig="This face is not built on EVE's skeleton, so it may not move."},
        -- A preset with no name (the Presets page, closet/equip/page_model.lua).
        presets={name='Preset %d'},
        -- An outfit's rows on the Colour and options page (closet/equip/page_model.lua over closet/options.lua): the
        -- Variant row, a piece's value, the Other section, a hair's Parts section, a control row's kind and the title
        -- of one whose name differs from its piece's (the kind, then the name), the Shape section, the Reset this
        -- outfit row, a colour's Pack colour value and the Custom colour's channel rows.
        options={variant='Variant',on='On',off='Off',other='Other',parts='Parts',part='Part %d',part_named='Part %d (%s)',
            kinds={finish='Finish',colour='Colour',number='Number'},named='%s: %s',
            shape='Shape',reset='Reset this outfit',pack='Pack colour',channels={r='Red',g='Green',b='Blue',a='Alpha'}},
        -- The notices of the Preview picture (P or View held, closet/thumbs.lua's snap from the studio camera): a
        -- picture taken, no whole outfit worn and a failure.
        picture={saved='Preview picture saved for %s.',
            none='Wear one whole outfit first: a preview picture shows one outfit.',
            failed='The preview picture could not be taken. UE4SS.log says why.'},
        -- The Global colours section (closet/colour.lua): each role's row and each swatch's name.
        colour={roles={primary='Primary',secondary='Secondary',accent='Accent',glow='Glow'},
            swatches={off='Off',white='White',black='Black',charcoal='Charcoal',silver='Silver',gold='Gold',
                crimson='Crimson',wine='Wine',rose='Rose',violet='Violet',navy='Navy',azure='Azure',teal='Teal',
                emerald='Emerald',sand='Sand'}},
        -- The Shape page's rows (closet/shape.lua): a value in percent.
        shape={value='%d%%'},
        thumbs={cleared='Every preview picture is deleted.',
            busy='Preview pictures are being made. Clear them once that is done.',
            failed='The preview pictures could not be deleted. UE4SS.log says why.'},
        reset_done='Stellar Closet is reset. EVE wears her own look.'},
    -- The Xion lift (world/xionlift/lift.lua): its notices; failed when the cabin went back, arrival when the lift
    -- could not bring EVE to its cabin after the map change.
    -- coop character (characters/front.lua): its answers on screen; %s is a character's name or the roster.
    characters={on='%s is on. coop character off brings EVE back.',off='%s is off. EVE\'s own look is back.',
        none='No character is worn.',list='Characters: %s.',
        wear_on='Take off the coop wear suit first: coop wear off suit.',
        cutscene='Wait for the cutscene to end, then try again.',no_eve='EVE is not in the world yet.',
        missing='%s is missing on this PC.',failed='EVE could not play as %s.',
        no_link='coop character needs the Steam link.',use='Use: coop character [name [mix]|off|list]',
        closet_aside='The Stellar Closet look is set aside. coop character off brings it back.',
        closet_back='The Stellar Closet look is back.',
        closet_lost='The Stellar Closet look could not come back now. coop character off tries again.',
        closet_stuck='The Stellar Closet look could not be set aside. Use coop closet off first.',said='%s',
        -- The character creator (characters/ui/creator_view.lua): its tabs, list, right pane and Identity tab.
        creator={identity='Identity',character='Character',confirm='Confirm',user='Username: %s',name='Username',
            head='Characters',outfits_note='%d outfits',base='Default outfit',size='Size',own='Her own',
            eve_size="EVE's",face='Animated face',yes='Yes',no='No',hair='Hair',physics='Physics',
            body='Part of the body',outfits='Outfits',online='Online',
            note='Other players see you with this character. You can change it later from the Online page of the pause menu.',
            hint='Your SBO name',steam='Steam name: %s',signin='Your SBO name comes with the SBO sign-in.',
            checking='Checking the name...',keep='Keep this choice?',
            change='Opens the character creator on its Character tab once the pause menu closes.',
            later="The character creator cannot open now. Try again once EVE is free to move in the game world.",
            no_stage="This map has no stage for the character creator. It opens on the next map.",
            busy="The character creator's stage is busy. Try again in a moment.",
            stuck="The character creator's view stayed on. Open and close the game menu to get the game view back."}},
    lift={placed='Lift placed here.',removed='Lift removed.',
        no_bottom='The lift has no end in SBO Xion yet.',
        no_top='The lift has no end in Xion yet.',
        busy='The lift cannot run now.',trigger='Too close to a place the story uses.',
        guest='Only the host places the lift in an online session.',
        solo='The lift works on the co-op saves only.',
        failed='The lift went back.',
        arrival='The lift could not bring EVE to its cabin.'},
    -- SBO Xion's NPCs (world/maps/sboxion/npcs/npcs.lua): says is the line with its speaker (%s the name, %s the
    -- words), then each NPC's name and what it says when EVE comes close.
    xion={wheel='Warp to Xion',no_pak='Warp to Xion needs the zSBO_Xion test pak.',says='%s: %s',repairer='Repairer',
        repairer_hello='If it hums or throws sparks, bring it over. I can usually get it running again.',
        plate_gate_guard='Gate guard',plate_gate_guard_hello='You came down the arch stair? Then you found us.',
        plate_storyteller='Storyteller',plate_storyteller_hello='Before the city was hung here, this was all falling air.',
        plate_porter='Porter',plate_porter_hello='Everything that comes down, comes down that stair.',
        plate_welder='Welder',plate_welder_hello='Stand back from the sparks.',
        plate_stall_keeper_1='Stall keeper',plate_stall_keeper_1_hello='Fresh from the upper streets.',
        plate_stall_keeper_2='Stall keeper',plate_stall_keeper_2_hello='Cells, cable, anything that still works.',
        plate_stall_keeper_3='Cook',plate_stall_keeper_3_hello='Find yourself a seat and I\'ll be right with you.',
        plate_resident_a='Resident',plate_resident_a_hello='Come in if you like. Just keep clear of the dartboard.',
        plate_mechanic='Mechanic',plate_mechanic_hello='Bring me what the upper streets threw away.',
        plate_resident_b='Resident',plate_resident_b_hello='We came down when the stairs were finished.'},
    -- The SBO menu (ui/kit/hub.lua): its tab names, why it does not open (refused).
    hub={closet_desc='Opens the pause menu on the Equipment page.',tabs={online='Online',closet='Closet',shop='Shop',modes='Modes',settings='Settings',help='Help'},
        shop={team='Team shop',night='Night Operation shop',locked='Co-op save only'},
        lobby_menu='Lobby menu',
        refused={combat='The SBO menu does not open in combat.',
            cutscene='The SBO menu does not open during a cutscene.',
            photo='The SBO menu does not open in photo mode.',
            busy='The SBO menu does not open while another SBO screen is open.',
            empty='The SBO menu has no tab to show.'}},
    -- The friend picker (ui/kit/friend_picker.lua): Invite a friend in both Online menus.
    picker={title='INVITE A FRIEND',reading='Reading your Steam friends...',empty='No Steam friend is online.',
        sent='Invite sent to %s.',overlay='Invite with the Steam overlay',
        online='Online',busy='Busy',away='Away'},
    -- Survival Protocol's Beta Seeds (online/modes/sp/economy/economy.lua): paid, a run's seeds and the new total;
    -- unpaid, a run's seeds that could not be credited (UE4SS.log says why).
    spseeds={paid='Survival Protocol: +%d Beta Seeds, %d in all.',
        unpaid='Survival Protocol: the Beta Seeds could not be saved. UE4SS.log says why.'},
    -- Survival Protocol's page on the SBO menu's Modes tab (online/modes/sp/ui/page.lua): its headings, a tier's state, the
    -- online rows, the wallet heading, an offer's state or price, the buy's confirm and done notes. cabinet and
    -- vending: the menu's hint at SP's two spots in SBO Xion (online/modes/sp/xion/spots.lua). open_menu: the page's
    -- first row. From title on: SP's own menu (online/modes/sp/ui/menu.lua): its title and subtitle, its five tabs, its
    -- rows and values, the hint bar's verbs, the rows that say why a tab is empty, its refusals to open.
    spmenu={jukebox='Jukebox',jukebox_why='Unlocks when you own every Survival Protocol reward. It plays every track anywhere.',
        runs='Runs',online='Online',shop='Shop',open='Open',locked='Locked',
        locked_why='This tier is locked: clear the one before it in Survival Protocol.',back='Leave the run',
        join='Join a friend',unavailable='Not available now',seeds='Beta Seeds: %d',
        tier='Tier %d',price='%d Beta Seeds',owned='Owned',no_sale='Not for sale',needs='Needs another reward',
        confirm='Select again within 3 s to buy for %d Beta Seeds.',bought='Bought. It shows after a game restart.',
        restart='Outfits show after a game restart',cabinet='Survival Protocol',vending='Beta Seeds shop',
        no_tier='Survival Protocol lists no tier',
        title='SURVIVAL PROTOCOL',open_menu='Open Survival Protocol',subtitle='Combat simulation',
        tab_protocol='PROTOCOL',tab_rewards='REWARDS',tab_jukebox='JUKEBOX',tab_online='ONLINE',tab_settings='SETTINGS',
        start='Start run',verb_start='Start',verb_buy='Buy',record='Record',best='Best wave',clears='Clears',
        rewards='Rewards',colourways='Colourways',accessories='Accessories',tracks='Tracks',
        sp_unavailable='Survival Protocol is unavailable',needs_names='Needs %s',
        no_scripts='Survival Protocol\'s scripts are not loaded',no_tracks='No track is unlocked yet',track='Track',
        play='Play',stop='Stop',now_playing='Now playing',status='Status',not_hosting='Not hosting',hosting='Hosting',
        joined='Joined',no_online='Online play is not available',online_why='The Steam link is not up yet.',
        music='Music volume',sounds='SP sounds',quieter='Quieter',normal='Normal',louder='Louder',change='Change',
        refused_off='The Survival Protocol menu needs the co-op UI, which is off (see UE4SS.log).',
        refused_world='The Survival Protocol menu opens in the game world only.',
        refused_paused='The Survival Protocol menu does not open while the game is paused or shows a menu.',
        refused_photo='The Survival Protocol menu does not open in photo mode.',
        refused_cutscene='The Survival Protocol menu does not open during a cutscene.',
        refused_busy='The Survival Protocol menu does not open while another screen holds the input.'},
    -- World tiers (fight/tiers/tiers.lua): the page's rows (fight/tiers/ui/page.lua): this save's setting and its
    -- notes, the state, the open kills' seeds; the name of the module and of its page; paid, a batch of kills paid
    -- (the seeds, the new total, SP's name of the best kill); cap, the hourly cap of respawned enemies' seeds reached.
    -- The waiting notice (online/modes/sp/ui/notice.lua): the players and the cap are its two numbers. start.pair_only:
    -- coop sp start's refusal while the host has 2 or more guests linked (online/modes/sp/coop.lua).
    sp={notice={open='SP host · open to join (%d/%d)'},start={pair_only='Survival Protocol takes 2 players for now'}},
    tiers={save='This save',state='State',pay='Open kills',on='On',off='Off',
        active='Active',held='Held',seeds='%d Beta Seeds',
        now_on='World tiers are on for this save.',
        now_off='World tiers are off for this save.',
        title='World tiers',paid='World tiers: +%d Beta Seeds, %d in all (%s).',
        cap='World tiers: the Beta Seeds cap of this hour is reached. Respawned enemies pay again next hour.'},
    -- Raid bosses (world/raids/raid.lua): near, the boss is up; paid, its kill paid; refund, the warp's price paid
    -- back (the seeds, the new total). The page (world/raids/ui/page.lua): its title (also the kiosk's hint in SBO
    -- Xion), its headings, a raid's row and state, the Leave the raid and Online rows, the confirm notes and why a
    -- row refuses.
    raids={near='Raid: the boss is here.',
        paid='Raid boss down: +%d Beta Seeds, %d in all.',
        refund='Raid: the warp price is paid back: +%d Beta Seeds, %d in all.',
        title='Raid bosses',seeds='Beta Seeds: %d',wasteland='Wasteland',desert='Great Desert',tier='Tier %d  %s',
        price='%d Beta Seeds',back='Back in %d:%02d',locked='Locked',arena='Arena',unavailable='Not available now',
        missing='Survival Protocol is not installed',no_raid='No raid boss in Survival Protocol',
        under_way='Raid under way',leave='Leave the raid',menu='Online',
        confirm='Select again within 3 s to warp for %d Beta Seeds.',
        confirm_leave='Select again within 3 s to leave the raid.',
        locked_why='This raid is locked: clear its tier in Survival Protocol first.',
        down_why='This boss is back in %d:%02d.'},
    -- The SBO sign-in's notices (online/auth/auth.lua): each state of the sign-in, a public session's host
    -- without a valid sign-in, a player refused for want of one. %s in banned: the server's reason (60 bytes at
    -- most) or no_reason.
    auth={signing='Signing in to SBO for public play.',
        ok='Signed in to SBO: public play is open.',
        banned='SBO has banned this account from public play: %s',
        no_reason='no reason given',
        unreachable='The SBO server does not answer: public play stays closed until it does. Friends only and '
            ..'Invitation sessions still work.',
        expired='Your SBO sign-in expired: public play stays closed until the server answers. Friends only and '
            ..'Invitation sessions still work.',
        host_bad="Could not join: that public session's host has no valid SBO sign-in.",
        player_refused='A player without a valid SBO sign-in was refused.'},
    -- The SBO shared world's notices (online/mmo/mmo.lua): joined with its channel, each refusal of the join, banned
    -- with the ban's end date (YYYY-MM-DD) or no_end, the loss of the server after 60 s.
    mmo={
        joined='Joined the shared world, channel %d.',
        refused='The SBO server refused the join.',
        banned='SBO has banned this account from the shared world. End of the ban: %s.',
        no_end='none',
        update='Update SBO to join the shared world.',
        no_region='No shared world on this map.',
        host_absent='Your host is not in the shared world.',
        full='The shared world is full.',
        unreachable='The SBO server cannot be reached. Friends only and Invitation sessions still work.',
        replaced='You joined the shared world from another game.',
        lost='Lost the SBO server. Your game goes on alone.',
        name_required='Choose an SBO name to join the shared world: type coop name followed by the name you want.',
        kicked='Staff removed you from the shared world.'},
    -- Her SBO name (online/mmo/mmo.lua, rule.lua): the Online page's block, coop name's answers.
    sboname={
        head='SBO name',
        row='Name',
        unknown='Not read yet',
        none='None',
        about='The name other players see in the shared world and in Public sessions. Select to read it again. To choose one, type coop name followed by the name in the console.',
        shown='Your SBO name: %s.',
        empty='You have no SBO name yet. Type coop name followed by the name you want.',
        reset='Staff reset your SBO name. Type coop name followed by a new name.',
        sanction='A name sanction holds: you cannot choose a name for now.',
        set='Your SBO name is now %s.',
        length='A name has 3 to 16 characters, 2 to 8 in Chinese, Japanese or Korean.',
        chars='This name holds a character SBO names do not take.',
        mixed_scripts='This name mixes two alphabets. Use one.',
        digits='A name has at most 4 digits and never starts with one.',
        separators='Spaces, hyphens and apostrophes go between two letters, 2 at most.',
        reserved='This name is reserved.',
        blocked='This name is not allowed.',
        taken='Another player already has this name.',
        too_soon='You can change your name again on %s.',
        rate_limited='Too many name requests. Wait one minute.',
        refused='The SBO server refused the name request.',
        unreachable='The SBO server cannot be reached.',
        busy='A name request is already running.'},
    -- The staff tools (online/staff/): the Online page's block, coop gm's answers.
    staff={
        head='Staff',
        role='Role',
        admin='Admin',
        moderator='Moderator',
        about='Your staff role on SBO. Type coop gm in the console for the staff commands. Each action needs a reason and goes into the moderation log.',
        watch='Hidden watch',
        on='On',
        off='Off',
        watch_about='The other players of your channel do not see you. Your chat is dropped. A change restarts your shared world session.',
        slot='Slot %d',
        slot_about='Type coop gm who %d for this player\'s profile. Type coop gm tp %d to teleport to them.',
        not_staff='You are not staff on this account.',
        me='Staff role: %s.',
        confirm='%s: type the same command again within 10 s to confirm.',
        done='Done: %s',
        refused='Refused: %s',
        world='The world server did not answer: %s',
        unknown='Unknown result. Check the moderation log before you try again.',
        rate_limited='Too many staff requests. Wait one minute.',
        bad_request='The server did not accept this request.',
        usage='Nothing was sent: this command has a word that is not valid.',
        reason='Nothing was sent: the reason is too long or holds a character the server does not take.',
        unreachable='The SBO server cannot be reached.',
        busy='A staff request is already running.',
        no_slot='No player in slot %d of your channel.',
        profile='Profile of %s. Sanctions in force: %s.',
        tp_go='Teleport to %s asked.',
        tp_busy='Teleport refused now: a cutscene, photo mode, a menu, a fight, a load or another travel.',
        tp_failed='Teleport failed. UE4SS.log says why.',
        tp_elsewhere='That player is on another map (%s, channel %d). Go there first, then try again.',
        tp_absent='That player left the shared world.',
        tp_no_seat='Join the shared world first (coop realm on).',
        tp_no_place='That player\'s place is not known yet. Try again in a few seconds.',
        tp_move_group='Leave your group first. A staff teleport moves you alone.',
        tp_move_not_host='Leave your group first. A staff teleport moves you alone.',
        tp_move_no_channel='That channel closed. Try again.',
        tp_move_cooldown='You changed channel less than 30 s ago. Try again soon.',
        tp_move_busy='You cannot change channel during a fight, a cutscene or photo mode.',
        tp_move_full='That channel is full, even with the staff seats.',
        none='none'},
}
