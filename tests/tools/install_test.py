#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""tools/install.py backup, install, uninstall and the release zip on a fake game folder in a temporary directory.
Run: python3 tests/tools/install_test.py"""
import contextlib
import faulthandler
import hashlib
import io
import re
import shutil
import subprocess
import sys
import tempfile
import time
import types
import zipfile
from fnmatch import fnmatch
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import install  # noqa: E402

install.running_game = lambda: False  # The real check would fail this test while Stellar Blade runs.
SAVES_LINE = 'Saves, the co-op copies and StellarCoopSlot.txt are never touched (INSTALL.md: Co-op saves).\n'
CLOSE = 'Close Stellar Blade first: its mods must not change under it.'


def run(fn, *args):
    """(exit code or sys.exit message, stdout + stderr) of fn(*args)."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
        try:
            code = fn(*args)
        except SystemExit as stop:
            code = stop.code
    return code, out.getvalue()


def uninstall(*extra):
    # Never main() without --uninstall: the install path runs every test, this one included.
    return run(install.main, ['--uninstall', *extra, '--game', str(install.GAME)])


def link(path, folder, checks):
    """Makes path a symbolic link to folder: True. Where this user may not make one (Windows without Developer Mode:
    WinError 1314), prints the checks that go untested and returns False. Any other error fails the test."""
    try:
        path.symlink_to(folder, target_is_directory=True)
        return True
    except OSError as error:
        if getattr(error, 'winerror', None) != 1314: raise
        print(f'install_test: {checks} not tested: this user may not make symbolic links ({error})')
        return False


with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    assert not tmp.resolve().is_relative_to('/mnt')  # Never the real game folder.
    install.GAME, install.BACKUPS = tmp / 'game', tmp / 'backups'
    mods = install.GAME / 'SB/Binaries/Win64/ue4ss/Mods'
    target = mods / 'StellarCoop'
    mods.mkdir(parents=True)

    def tree():
        """Every path under the temporary root: a file's bytes, else whether it is a link."""
        return {p.relative_to(tmp).as_posix(): p.read_bytes() if p.is_file() else p.is_symlink()
                for p in sorted(tmp.rglob('*'))}

    def backups():
        return sorted(install.BACKUPS.iterdir()) if install.BACKUPS.exists() else []

    def files_of(root):
        return {p.relative_to(root).as_posix(): p.read_bytes() for p in root.rglob('*') if p.is_file()}

    # 1. A fresh install writes the files and a manifest equal to them, and backs up nothing.
    dropped = 'Scripts/old\u00e9.lua'  # Part 2 drops it. Out of the f-string: Python 3.11 refuses a backslash there.
    v1 = {'enabled.txt': b'', 'Scripts/main.lua': b'main', dropped: b'old', 'StellarCoop.dll': b'dll 1'}
    code, out = run(install.install_files, target, v1)
    assert code is None and out == f'Installed 4 files into {target}\n', out
    manifest = (target / install.MANIFEST).read_bytes()
    assert manifest.decode().splitlines() == sorted(v1)
    assert files_of(target) == {**v1, install.MANIFEST: manifest} and not backups()

    # 2. A reinstall that drops a file removes it, keeps what the mod wrote in game, and backs up first exactly the
    # files it replaces or removes, the manifest included. The dropped file's name is not ASCII: the manifest is UTF-8
    # on every system.
    (target / 'coop-host.log').write_bytes(b'log')
    (target / 'coop-settings.txt').write_bytes(b'send_rate=20\n')
    v2 = {'enabled.txt': b'', 'Scripts/main.lua': b'main 2', 'StellarCoop.dll': b'dll 2'}
    code, out = run(install.install_files, target, v2)
    first, = backups()
    dest = first / 'StellarCoop'
    assert code is None and re.fullmatch(r'\d{8}T\d{6}Z', first.name), out
    assert out == (f'Backed up 5 files into {dest}\nRemoving {target / dropped}\n'
                   f'Installed 3 files into {target}\n'), out
    assert files_of(dest) == {**v1, install.MANIFEST: manifest}  # Not the log or the settings.
    assert files_of(target) == {**v2, install.MANIFEST: b''.join(f'{r}\n'.encode() for r in sorted(v2)),
                                'coop-host.log': b'log', 'coop-settings.txt': b'send_rate=20\n'}

    # 3. Two backups within one second get two folders: a later one never overwrites an earlier one.
    clock = install.time
    install.time = types.SimpleNamespace(strftime=time.strftime, gmtime=lambda: time.gmtime(0))
    try:
        a, b = (run(install.backup, target, ['StellarCoop.dll'])[0] for _ in range(2))
    finally: install.time = clock
    assert (a.parent.name, b.parent.name) == ('19700101T000000Z', '19700101T000000Z-1'), (a, b)
    assert (a / 'StellarCoop.dll').read_bytes() == (b / 'StellarCoop.dll').read_bytes() == b'dll 2'
    for made in (a, b): shutil.rmtree(made.parent)

    # 3b. A backup folder that is a link to an unmounted disk fails at once, before install or uninstall changes
    # anything. It once looped forever, so a timer (exit 1 after a traceback) turns a hang into a failure. Windows has
    # no signal.alarm.
    backups_root, install.BACKUPS = install.BACKUPS, tmp / 'backups-link'
    if link(install.BACKUPS, tmp / 'unmounted', '3b (a backup folder linked to an unmounted disk)'):
        before = tree()
        faulthandler.dump_traceback_later(10, exit=True)
        for call in (lambda: install.install_files(target, v1), lambda: install.uninstall(target, False)):
            try:
                call()
                raise AssertionError('no error')
            except FileExistsError as error:
                assert error.filename == str(install.BACKUPS), error
        faulthandler.cancel_dump_traceback_later()
        assert tree() == before
        install.BACKUPS.unlink()
    install.BACKUPS = backups_root

    # 4. Refusals while the game runs change nothing, for install and uninstall.
    install.running_game = lambda: True
    before = tree()
    assert run(install.install_files, target, v1) == (CLOSE, '')
    assert uninstall() == (CLOSE, '') and tree() == before
    install.running_game = lambda: False

    # 5. An uninstall dry run changes nothing and says what it would do.
    assert uninstall('--dry-run') == (None, f'Dry run: would back up 6 files into {install.BACKUPS} and remove '
                                            f'{target}\n') and tree() == before

    # 6. An uninstall backs up the whole folder, removes it, leaves mods.txt alone (another mod's line is no reason to
    # name it) and always names the saves.
    (mods / 'mods.txt').write_bytes(b'BPModLoaderMod : 1\n')
    code, out = uninstall()
    dest, = set(p / 'StellarCoop' for p in backups()) - {first / 'StellarCoop'}
    assert code is None and out == f'Backed up 6 files into {dest}\nRemoved {target}\n{SAVES_LINE}', out
    assert not target.exists() and (mods / 'mods.txt').read_bytes() == b'BPModLoaderMod : 1\n'
    assert files_of(dest)['coop-host.log'] == b'log' and files_of(dest)['coop-settings.txt'] == b'send_rate=20\n'
    assert len(files_of(dest)) == 6

    # 7. Nothing left to uninstall: said, and nothing changes.
    before = tree()
    assert uninstall() == (None, f'Nothing to uninstall: no StellarCoop folder at {target}\n') and tree() == before

    # 8. An install after an uninstall works, and has nothing to back up.
    count = len(backups())
    assert run(install.install_files, target, v2) == (None, f'Installed 3 files into {target}\n')
    assert files_of(target) == {**v2, install.MANIFEST: b''.join(f'{r}\n'.encode() for r in sorted(v2))}
    assert len(backups()) == count

    # 9. A StellarCoop line in mods.txt is reported, never edited.
    (mods / 'mods.txt').write_bytes(b'BPModLoaderMod : 1\nStellarCoop : 1\n')
    code, out = uninstall()
    assert code is None and out.endswith(f'Removed {target}\nmods.txt still names StellarCoop: remove that line by '
                                         f'hand ({mods / "mods.txt"})\n{SAVES_LINE}'), out
    assert (mods / 'mods.txt').read_bytes() == b'BPModLoaderMod : 1\nStellarCoop : 1\n'

    # 10. A folder this tool did not install (no manifest, or a link to one) is left alone, even by the dry run.
    left_alone = f'{target} was not installed by this tool (no install-manifest.txt, or a link): left alone'
    target.mkdir()
    (target / 'main.lua').write_bytes(b'by hand')
    before = tree()
    assert uninstall() == (left_alone, '') and uninstall('--dry-run') == (left_alone, '') and tree() == before
    target.rename(tmp / 'checkout')
    (tmp / 'checkout' / install.MANIFEST).write_bytes(b'main.lua\n')
    if linked := link(target, tmp / 'checkout', '10 (a mod folder linked to a checkout)'):
        before = tree()
        assert uninstall() == (left_alone, '') and tree() == before

    # 11. The package content check: the shipped files plus the six docs, nothing the mod writes in game, no save
    # and no game file. A stray file in mod/StellarCoop fails here, so it fails the dry run.
    dll = tmp / 'StellarCoop.dll'
    dll.write_bytes(b'dll')
    files = install.package('v', dll)
    # A DLL whose bytes hold the local sign-in test build's load line or host stops a package made without local: a CL,
    # _CL_ or CXXFLAGS variable can define SBO_AUTH_LOCAL behind the CMake option. With local (--auth-local) it goes in.
    local_dll = tmp / 'local/StellarCoop.dll'
    local_dll.parent.mkdir()
    for mark in (b'LOCAL TEST BUILD', b'127.0.0.1'):
        local_dll.write_bytes(b'dll ' + mark + b' dll')
        assert run(install.package, 'v', local_dll) == (
            f'{local_dll} is the local sign-in test build. A CL, _CL_ or CXXFLAGS variable may have defined '
            f'SBO_AUTH_LOCAL: unset it, remove {local_dll.parent}, then run this again.', '')
        assert install.package('v', local_dll, True)['StellarCoop.dll'] == b'dll ' + mark + b' dll'
    docs = {'INSTALL.md', 'LICENSE', 'NOTICE', 'EXCLUDED-PARTIES.md', 'CHANGELOG.md', 'SHA256SUMS.txt'}
    shipped = {'enabled.txt', 'StellarCoop.dll', *docs,
               'Assets/MotherSphere.png', 'Scripts/online/modes/race/match/tracks/xion_eight.txt',
               # Stellar Closet's glyphs (tools/closet_icons/render.py's PNGs).
               *(f'Scripts/closet/ui/icons/{name}.png'
                 for name in ('band', 'belt', 'body', 'bottoms', 'bra', 'bracelet', 'camera_free', 'camera_region',
                              'cape', 'collar', 'curl', 'custom', 'earring', 'ears', 'eyes', 'face', 'full_outfit',
                              'glasses', 'gloves', 'glow', 'hair', 'hair_accessory', 'harness', 'headwear', 'jacket',
                              'jewel', 'legwear', 'light_cool', 'light_game', 'light_rim', 'light_studio', 'light_warm',
                              'makeup', 'mask', 'nails', 'necklace', 'none', 'original', 'piercing', 'ponytail',
                              'ponytail_long', 'ponytail_none', 'ponytail_short', 'ring',
                              'shine', 'shoes', 'skin_suit', 'skin_tone', 'sleeves', 'tan_lines', 'tattoo', 'top',
                              'underwear', 'weapon', 'head', 'torso', 'arms', 'hips', 'legs', 'presets')),
               'Scripts/ui/kit/icons/chat.png',
               *(f'Scripts/{name}.lua' for name in ('ui/kit/commands', 'ui/kit/guide', 'ui/text/guide')),
               *(f'Scripts/{name}.lua'
                 for name in ('vehicles/bike/fetch', 'vehicles/bike/model', 'vehicles/bike/others',
                              'vehicles/bike/paint', 'vehicles/bike/park', 'vehicles/bike/ride',
                              'vehicles/bike/rig', 'vehicles/bike/stand',
                              'online/session/commands', 'online/lobby/commands', 'online/group/commands',
                              'online/saves/commands',
                              'online/partner/commands', 'online/photo/commands', 'online/modes/nightop/commands',
                              'online/modes/race/commands',
                              'fight/enemies/commands', 'fight/enemies/spectate', 'story/quests/commands',
                              'fight/bosses/commands',
                              'eve/commands',
                              'story/scenes/commands', 'cutmenus/commands', 'world/maps/matrix13/commands',
                              'story/together/commands',
                              'world/objects/commands', 'vehicles/bike/commands', 'world/daynight/commands',
                              'world/weather/commands',
                              'world/teamshop/commands', 'world/teamshop/shop',
                              'fight/gunmode/commands',
                              *(f'fight/gunmode/{name}' for name in ('aim', 'aimrot', 'ammo', 'config', 'data',
                                                                     'facts', 'g0', 'g1', 'g1_gates', 'ik', 'input',
                                                                     'laser', 'mode', 'morph', 'nikke',
                                                                     'overlay', 'probe', 'release_check', 'rifle',
                                                                     'rows', 'stance', 'ui/dpad')),
                              'core/keybind', 'core/link',
                              'core/mask', 'core/pak_gate', 'core/settings_file',
                              'core/unreal', 'core/ue4ss_settings', 'eve/chainspin', 'cutmenus/devmenu',
                              'cutmenus/ui/devmenu',
                              'fight/gunmode/ui/wheel', 'vehicles/bike/ui/wheel', 'world/maps/sboxion/ui/wheel',
                              'eve/emote', 'eve/ui/wheel', 'eve/ui/tools', 'core/enemy', 'eve/flight',
                              'eve/glide', 'fight/bosses/gardener', 'fight/bosses/leviathan', 'fight/bosses/ui/viewer',
                              'story/scenes/lines', 'fight/bosses/lion', 'fight/bosses/lion_rows', 'cutmenus/mailbox',
                              'eve/chainspin_rows', 'world/maps/matrix13/level/boss_rows',
                              'story/scenes/scene', 'fight/bosses/tendril', 'eve/wear', 'main',
                              'world/maps/matrix13/culture', 'world/maps/matrix13/words',
                              *(f'world/maps/matrix13/text/{c}'
                                for c in ('ko', 'en-GB', 'de', 'it', 'es', 'es-MX', 'pt', 'pt-BR', 'nl', 'da', 'no',
                                          'sv', 'fi', 'pl', 'ru', 'tr', 'ar', 'th', 'ja', 'zh-Hans', 'zh-Hant')),
                              'world/maps/matrix13/quest/on_time',
                              'world/maps/matrix13/quest/text', 'world/maps/matrix13/quest/zone_talks',
                              *(f'world/maps/matrix13/talks/{talk}' for talk in ('prologue', 'arrival', 'finale',
                                                                                 'zone1', 'zone2', 'zone3', 'zone4')),
                              'world/maps/matrix13/level/boss', 'world/maps/matrix13/level/breakables',
                              'world/maps/matrix13/level/drone', 'world/maps/matrix13/level/fans',
                              'world/maps/matrix13/level/mila', 'world/maps/matrix13/level/move',
                              'world/maps/matrix13/level/rows',
                              'world/maps/matrix13/level/travel',
                              'online/modes/nightop/board', 'online/modes/nightop/challenges',
                              'online/modes/nightop/guard_text',
                              'online/modes/nightop/probe',
                              'online/modes/nightop/recruiter', 'online/modes/nightop/recruiter_text',
                              'online/modes/nightop/roxanne', 'online/modes/nightop/roxanne_text',
                              'online/modes/nightop/run', 'online/modes/nightop/shop',
                              'online/modes/nightop/waves',
                              'online/partner/assets', 'online/partner/capture', 'online/partner/ghosts',
                              'online/partner/hud', 'online/partner/puppet', 'online/partner/sentinel',
                              'vehicles/bike/drive', 'vehicles/bike/drive_model', 'fight/bosses/enemy',
                              'online/partner/bike_part',
                              'online/partner/doro_pick',
                              'online/partner/bench',
                              'online/modes/race/doro',
                              'online/modes/race/drive',
                              'online/modes/race/drive_model', 'online/modes/race/model', 'online/modes/race/run',
                              'online/modes/race/match/model', 'online/modes/race/match/round',
                              'online/modes/race/match/tracks', 'online/modes/race/match/game',
                              'online/modes/race/ui/hud',
                              'online/session/booth', 'online/session/chat', 'online/session/chat/quick', 'online/session/chat/keys',
                              'online/session/ui/chat_pad',
                              'online/group/group', 'online/lobby/halls_rows', 'world/teamshop/rows',
                              'online/session/join',
                              'online/saves/saves', 'online/lobby/sbo', 'online/auth/auth',
                              'online/mmo/commands', 'online/mmo/hash', 'online/mmo/mmo', 'online/mmo/rule',
                              'online/mmo/bodies/clips', 'online/mmo/bodies/shows', 'online/mmo/bodies/paths',
                              'online/mmo/bodies/bodies', 'online/mmo/bodies/build', 'online/mmo/bodies/outfit',
                              'online/mmo/bodies/load', 'online/mmo/bodies/ponytail', 'online/mmo/bodies/display',
                              'online/mmo/bodies/looks', 'online/mmo/bodies/frame',
                              'online/mmo/acts/items',
                              'online/lobby/arrival', 'online/lobby/sbo_maps', 'online/group/travel',
                              'world/daynight/daynight', 'world/daynight/lamps', 'world/daynight/rule',
                              'world/weather/weather', 'world/weather/rule', 'world/weather/rain/rain', 'world/weather/air/engine_fog',
                              'world/weather/storm/storm', 'world/weather/rain/wet', 'world/weather/air/wind',
                              'world/weather/air/clouds', 'world/weather/air/sand', 'world/weather/air/toxic_look', 'world/weather/toxic/toxic', 'world/weather/ui/notice',
                              'world/weather/ui/forecast',
                              'world/weather/aurora/aurora',
                              'story/together/snapshot',
                              'world/maps/matrix13/quest/subtitles', 'online/session/ui/create',
                              'online/session/ui/create_model', 'ui/kit/kit',
                              'online/lobby/ui/lobby',
                              'online/lobby/ui/lobby_model', 'ui/kit/menu', 'ui/kit/model', 'ui/kit/notice',
                              'ui/kit/parts', 'ui/kit/online_model', 'ui/kit/online_page', 'ui/kit/shop_model',
                              'ui/kit/pause_tab', 'ui/kit/wheel', 'ui/kit/hub', 'ui/kit/hub_model',
                              'ui/kit/hub_view', 'ui/kit/rows', 'ui/kit/hub_online', 'ui/kit/hub_settings',
                              'ui/kit/hub_help', 'ui/kit/hub_shop', 'ui/kit/friend_picker',
                              'online/group/region_tabs', 'online/session/ui/sessions',
                              'online/session/ui/sessions_model', 'ui/text',
                              'core/line',
                              'core/player',
                              'core/actors',
                              'core/where',
                              'core/row_edit',
                              'core/picks',
                              'core/items',
                              'core/effect',
                              'core/worlds',
                              'core/regions',
                              'core/keep',
                              'ui/kit/hud_parts', 'ui/kit/menu_hud',
                              'ui/text/culture',
                              *(f'ui/text/{c}' for c in ('en', 'fr', 'ar', 'da', 'de', 'es', 'es-MX', 'fi', 'it',
                                                         'ja', 'ko', 'nl', 'no', 'pl', 'pt', 'pt-BR', 'ru', 'sv',
                                                         'th', 'tr', 'zh-Hans', 'zh-Hant')),
                              *(f'main/{name}' for name in ('boot', 'base', 'loader', 'commands', 'ui', 'input',
                                                             'frame', 'pass', 'keys', 'functions')),
                              'online/modes/scoreattack/commands', 'online/modes/scoreattack/challenges',
                              'online/modes/scoreattack/model', 'online/modes/scoreattack/waves',
                              'online/modes/scoreattack/round', 'online/modes/scoreattack/run',
                              'online/modes/scoreattack/game', 'online/modes/scoreattack/ui/board',
                              'online/modes/fishing/commands', 'online/modes/fishing/model',
                              'online/modes/fishing/records', 'online/modes/fishing/rows',
                              'online/modes/fishing/round', 'online/modes/fishing/game',
                              'online/modes/fishing/ui/board',
                              'online/modes/photohunt/commands', 'online/modes/photohunt/model',
                              'online/modes/photohunt/records', 'online/modes/photohunt/targets',
                              'online/modes/photohunt/round', 'online/modes/photohunt/game',
                              'online/modes/photohunt/ui/board',
                              'world/maps/sboxion/commands', 'world/maps/sboxion/data',
                              'world/maps/sboxion/engine', 'world/maps/sboxion/recover',
                              'world/maps/sboxion/sboxion', 'world/maps/sboxion/rooms/list',
                              'world/maps/sboxion/rooms/rooms', 'world/maps/sboxion/tetrapod',
                              'closet/cns_import', 'closet/commands', 'closet/dress', 'closet/fits', 'closet/json',
                              'closet/slots', 'closet/ui/model', 'closet/ui/probe',
                              'closet/colour', 'closet/shape', 'closet/thumbs', 'closet/packs', 'closet/options',
                              'closet/presets', 'closet/head/cut', 'closet/head/stock',
                              'closet/head/wear', 'closet/head/made', 'closet/head/parts', 'closet/suits', 'closet/pin', 'closet/tints', 'closet/comrade_world',
                              'closet/equip/studio', 'closet/equip/rows', 'closet/equip/list', 'closet/equip/icons',
                              'closet/equip/salon', 'closet/equip/page', 'closet/equip/page_model',
                              'closet/equip/buttons', 'closet/equip/region_list', 'closet/equip/detail',
                              'closet/equip/camera', 'closet/equip/hints', 'closet/equip/names', 'closet/equip/comrades',
                              'closet/equip/frame_guide', 'closet/equip/layout', 'closet/equip/sb_tile',
                              'closet/equip/widget', 'closet/native',
                              'closet/cache/index', 'closet/debug', 'closet/pace', 'closet/reads', 'closet/timer',
                              'world/maps/sboxion/npcs/npcs',
                              'core/eve_bones', 'core/skeleton_size',
                              'characters/aside', 'characters/arrival', 'characters/commands',
                              'characters/front', 'characters/roster', 'characters/stage', 'characters/ui/creator',
                              'characters/ui/creator_view', 'characters/size', 'characters/wear',
                              'world/xionlift/commands', 'world/xionlift/data', 'world/xionlift/engine',
                              'world/xionlift/lift', 'world/xionlift/spot',
                              'online/staff/commands', 'online/staff/hash', 'online/staff/staff',
                              'online/modes/sp/commands', 'online/modes/sp/coop',
                              'online/modes/sp/economy/contract', 'online/modes/sp/economy/economy',
                              'online/modes/sp/economy/ledger', 'online/modes/sp/economy/rules',
                              'online/modes/sp/economy/shop', 'online/modes/sp/outfits/variants',
                              'online/modes/sp/run/run', 'online/modes/sp/ui/notice',
                              'online/modes/sp/ui/icons', 'online/modes/sp/ui/menu', 'online/modes/sp/ui/menu_view',
                              'online/modes/sp/ui/page',
                              'online/modes/sp/xion/clerk', 'online/modes/sp/xion/spots',
                              'online/modes/sp/audio/loops', 'online/modes/sp/audio/player',
                              'online/modes/sp/legacy/announcer', 'online/modes/sp/legacy/coop',
                              'online/modes/sp/legacy/coopmenu', 'online/modes/sp/legacy/generated',
                              'online/modes/sp/legacy/hazards', 'online/modes/sp/legacy/host',
                              'online/modes/sp/legacy/main', 'online/modes/sp/legacy/sbo',
                              'online/modes/sp/legacy/sbonet', 'online/modes/sp/legacy/spaudio',
                              'online/modes/sp/legacy/spmenu',
                              'fight/tiers/commands', 'fight/tiers/paint', 'fight/tiers/pay', 'fight/tiers/tiers',
                              'fight/tiers/ui/page',
                              'world/raids/clock', 'world/raids/commands',
                              'world/raids/kiosk', 'world/raids/raid', 'world/raids/rules', 'world/raids/spots',
                              'world/raids/ui/page',
                              'fight/scaling/commands', 'fight/scaling/scaling',
                              *(f'{module}/wiring' for module in ('online/partner', 'online/modes/nightop',
                                                                  'fight/bosses', 'online/group',
                                                                   'online/modes/race', 'eve', 'story/scenes',
                                                                   'world/maps/matrix13',
                                                                   'online/session', 'online/photo', 'fight/enemies',
                                                                   'story/quests', 'world/objects',
                                                                   'story/together', 'online/lobby', 'vehicles/bike',
                                                                   'world/daynight', 'world/weather', 'cutmenus',
                                                                   'online/saves', 'world/teamshop',
                                                                   'fight/gunmode', 'online/modes/scoreattack',
                                                                   'online/modes/fishing', 'online/modes/photohunt',
                                                                   'world/maps/sboxion', 'closet', 'characters',
                                                                   'world/xionlift', 'online/auth', 'online/mmo',
                                                                   'online/staff', 'online/modes/sp', 'fight/tiers',
                                                                   'world/raids', 'fight/scaling')),
                              'version'))}
    assert set(files) == shipped - docs, sorted(files)
    assert not [rel for rel in files
                if any(fnmatch(Path(rel).name, bad) for bad in ('coop-*', '*.sav', 'steam_api*', '*.pak', '*.uasset'))]
    # closet/thumbs.lua's pictures of creators' outfits, in a checkout that a game's mod folder links to, never ship.
    repo = tmp / 'thumbs-checkout'
    for rel in ('mod/StellarCoop/Scripts/main.lua', 'mod/StellarCoop/closet-thumbs/fit/full.png'):
        (repo / rel).parent.mkdir(parents=True, exist_ok=True)
        (repo / rel).write_bytes(b'x')
    saved, install.ROOT = install.ROOT, repo
    try:
        assert sorted(install.package('v', dll)) == ['Scripts/main.lua', 'Scripts/version.lua', 'StellarCoop.dll']
    finally: install.ROOT = saved

    # 12. The release zip: the same inputs give the same bytes, with the commit's time and one mode on every entry,
    # in sorted names, and SHA256SUMS.txt covers every other entry, the docs included. The art is installed, not zipped.
    when = 1760000000  # An even second: a zip stores times in two-second steps.
    zips = [tmp / 'a/one.zip', tmp / 'b/two.zip']
    for path in zips: install.write_zip(path, files, '# changes\n', when)
    assert zips[0].read_bytes() == zips[1].read_bytes()
    top = install.ZIP_DIR + '/'  # The game's own path, as UE4SS's zip has it.
    assert top == 'SB/Binaries/Win64/ue4ss/Mods/StellarCoop/'
    with zipfile.ZipFile(zips[0]) as archive:
        entries = archive.infolist()
        assert [e.filename for e in entries] == sorted(f'{top}{rel}' for rel in shipped - {install.ART})
        for e in entries:
            assert (e.date_time, e.external_attr, e.compress_type) == (time.gmtime(when)[:6], 0o100644 << 16,
                                                                      zipfile.ZIP_DEFLATED), e
        assert archive.read(top + 'CHANGELOG.md') == b'# changes\n'
        sums = archive.read(top + 'SHA256SUMS.txt').decode()
        assert sums == ''.join(f'{hashlib.sha256(archive.read(e)).hexdigest()}  {e.filename[len(top):]}\n'
                               for e in entries if e.filename != top + 'SHA256SUMS.txt'), sums
        assert all(f'  {name}\n' in sums for name in docs - {'SHA256SUMS.txt'}), sums
        for name in install.DOCS:  # The license files go into the zip as they are in the repository.
            assert archive.read(f'{top}{name}') == (install.ROOT / name).read_bytes(), name
        assert b'SBO License' in archive.read(top + 'LICENSE')

    # 12b. test_zip_with_realm_pak_holds_three_files: write_zip with the realm pak adds its three files at the game's
    # own path SB/Content/Paks/~mods/SBORealm/, with the same time and mode; the mod's entries do not change.
    paks_src = tmp / 'zip-realm'
    paks_src.mkdir()
    for name in install.REALM_PAK: (paks_src / name).write_bytes(f'{name} data'.encode())
    with_pak = tmp / 'c/realm.zip'
    install.write_zip(with_pak, files, '# changes\n', when, [paks_src / name for name in install.REALM_PAK])
    with zipfile.ZipFile(with_pak) as archive, zipfile.ZipFile(zips[0]) as plain:
        realm = [e for e in archive.infolist() if not e.filename.startswith(top)]
        assert [e.filename for e in realm] == [f'SB/Content/Paks/~mods/SBORealm/zSBO_Realm_P.{ext}'
                                               for ext in ('pak', 'ucas', 'utoc')], [e.filename for e in realm]
        for e in realm:
            assert archive.read(e) == f'{e.filename.rsplit("/", 1)[1]} data'.encode()
            assert (e.date_time, e.external_attr) == (time.gmtime(when)[:6], 0o100644 << 16), e
        assert {e.filename: archive.read(e) for e in archive.infolist() if e.filename.startswith(top)} == \
            {e.filename: plain.read(e) for e in plain.infolist()}

    def put(root, files):
        for rel, data in files.items():
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            (root / rel).write_bytes(data)

    # 14. --pak copies the three hall lobby pak files of its folder into ~mods, made when missing, and nothing else of
    # that folder. A fresh copy backs up nothing.
    paks = install.GAME / 'SB/Content/Paks'
    lobby, src = paks / '~mods', tmp / 'pak'
    pak1, pak2 = ({name: f'{name} {n}'.encode() for name in install.PAK} for n in (1, 2))
    put(paks, {'LogicMods/x.pak': b'logic'})
    put(src, {**pak1, 'SHA256SUMS': b'sums'})
    count = len(backups())
    code, out = run(install.install_pak, install.pak_sources(src), lobby, False)
    assert code is None and out == f'Installed 3 pak files into {lobby}\n', out
    assert files_of(paks) == {'LogicMods/x.pak': b'logic', **{f'~mods/{n}': d for n, d in pak1.items()}}
    assert len(backups()) == count

    # 15. A reinstall backs up the three files it replaces and only them: the Matrix XIII pak, another mod's folder in
    # ~mods and LogicMods are never read, backed up or changed.
    others = {**{f'~mods/zMXIII_P.{ext}': f'mxiii {ext}'.encode() for ext in ('pak', 'ucas', 'utoc')},
              '~mods/CustomNanosuitSystem/x.pak': b'cns', 'LogicMods/x.pak': b'logic'}
    put(paks, others)
    put(src, pak2)
    old = set(backups())
    code, out = run(install.install_pak, install.pak_sources(src), lobby, False)
    new, = set(backups()) - old
    assert code is None and out == f'Backed up 3 files into {new / "Paks"}\nInstalled 3 pak files into {lobby}\n', out
    assert files_of(new / 'Paks') == pak1
    assert files_of(paks) == {**others, **{f'~mods/{n}': d for n, d in pak2.items()}}

    # 16. A copy that does not hash like its source stops the install and names the file. A folder without one of the
    # three files is refused before anything is copied.
    shutil_, install.shutil = install.shutil, types.SimpleNamespace(
        copy2=shutil.copy2, copyfile=lambda a, b: Path(b).write_bytes(b'torn'))
    try:
        code, out = run(install.install_pak, install.pak_sources(src), lobby, False)
    finally: install.shutil = shutil_
    assert code == f'{lobby / "zSBO_Lobby.pak"} does not hash like {src / "zSBO_Lobby.pak"}: install it again', code
    assert run(install.install_pak, install.pak_sources(src), lobby, False)[0] is None
    assert files_of(paks) == {**others, **{f'~mods/{n}': d for n, d in pak2.items()}}
    (src / 'zSBO_Lobby.ucas').rename(tmp / 'aside.ucas')
    assert run(install.pak_sources, src) == (f'No zSBO_Lobby.ucas in {src}', '')
    (tmp / 'aside.ucas').rename(src / 'zSBO_Lobby.ucas')

    # 17. A pak dry run says what it would do and changes nothing. While the game runs, a pak install and an uninstall
    # with the pak in ~mods change nothing either.
    before = tree()
    assert run(install.install_pak, install.pak_sources(src), lobby, True) == (
        None, f'Dry run: would back up 3 pak files first\nDry run: would install 3 pak files into {lobby}\n')
    assert tree() == before
    install.running_game = lambda: True
    assert run(install.install_pak, install.pak_sources(src), lobby, False) == (CLOSE, '')
    assert uninstall() == (CLOSE, '') and tree() == before
    install.running_game = lambda: False

    # 18. An uninstall backs up and removes the three pak files and nothing else in ~mods or LogicMods, first without
    # the mod folder, then with an installed one; its dry run says so. With no pak left it says nothing about one.
    if linked: target.unlink()  # The link of 10: no mod folder now.
    nothing = f'Nothing to uninstall: no StellarCoop folder at {target}\n'
    before = tree()
    assert uninstall('--dry-run') == (None, f'Dry run: would back up 3 pak files into {install.BACKUPS} and remove '
                                            f'them from {lobby}\n{nothing}') and tree() == before
    old = set(backups())
    code, out = uninstall()
    new, = set(backups()) - old
    assert code is None and out == (f'Backed up 3 files into {new / "Paks"}\n'
                                    + ''.join(f'Removed {lobby / name}\n' for name in install.PAK) + nothing), out
    assert files_of(new / 'Paks') == pak2 and files_of(paks) == others
    before = tree()
    assert uninstall() == (None, nothing) and tree() == before
    # A tester's uninstall: the pak and an installed mod folder. The pak goes first, each into its own backup folder
    # (one frozen second, so the mod's gets -1).
    (mods / 'mods.txt').write_bytes(b'BPModLoaderMod : 1\n')  # 9's StellarCoop line would add its report.
    assert run(install.install_files, target, v2)[0] is None
    assert run(install.install_pak, install.pak_sources(src), lobby, False)[0] is None
    clock = install.time
    install.time = types.SimpleNamespace(strftime=time.strftime, gmtime=lambda: time.gmtime(0))
    try:
        code, out = uninstall()
    finally: install.time = clock
    pak_dest, mod_dest = install.BACKUPS / '19700101T000000Z/Paks', install.BACKUPS / '19700101T000000Z-1/StellarCoop'
    assert code is None and out == (f'Backed up 3 files into {pak_dest}\n'
                                    + ''.join(f'Removed {lobby / name}\n' for name in install.PAK)
                                    + f'Backed up 4 files into {mod_dest}\nRemoved {target}\n{SAVES_LINE}'), out
    assert files_of(pak_dest) == pak2 and files_of(paks) == others and not target.exists()
    assert files_of(mod_dest) == {**v2, install.MANIFEST: b''.join(f'{r}\n'.encode() for r in sorted(v2))}

    # 19. main with --pak, on a new game folder: no Paks folder, or a folder without the three files, stops it before
    # the tests (a run of them would run this test again). Then its dry run and its install each say the mod's line,
    # then the pak's, and the install copies the pak.
    game2 = tmp / 'game2'
    target2, lobby2 = game2 / 'SB/Binaries/Win64/ue4ss/Mods/StellarCoop', game2 / 'SB/Content/Paks/~mods'
    target2.parent.mkdir(parents=True)
    (tmp / 'empty').mkdir()
    saved = install.subprocess, install.sanitizers, install.version, install.package

    def pak(folder, *extra):
        return run(install.main, ['--pak', str(folder), *extra, '--game', str(game2)])

    def tests_ran(*args, **kwargs):
        raise AssertionError('main ran the tests')

    install.subprocess = types.SimpleNamespace(run=tests_ran)
    try:
        assert pak(src) == (f'No Paks folder at {lobby2.parent}', '')
        lobby2.parent.mkdir(parents=True)
        assert pak(tmp / 'empty') == (f'No {", ".join(install.PAK)} in {tmp / "empty"}', '')
        install.subprocess = types.SimpleNamespace(run=lambda *args, **kwargs: None, DEVNULL=None)
        install.sanitizers, install.version = (lambda: []), (lambda: 'v')
        install.package = lambda ver, dll, local: {'enabled.txt': b''}
        assert pak(src, '--dry-run') == (None, f'Version: v\nDry run: would install 1 files into {target2}\n'
                                               f'Dry run: would install 3 pak files into {lobby2}\n')
        assert not target2.exists() and not lobby2.exists()
        assert pak(src) == (None, f'Version: v\nInstalled 1 files into {target2}\n'
                                  f'Installed 3 pak files into {lobby2}\n')
    finally: install.subprocess, install.sanitizers, install.version, install.package = saved
    assert files_of(lobby2) == pak2

    # 19b. --realm-pak: the realm pak's three files go into ~mods/SBORealm, alone (no lobby pak in its folder) or
    # beside --pak, backed up when replaced. A folder without one of them stops it before the tests and names the
    # file. --pak copies the lobby set only, even from a folder that holds the realm set too. --uninstall backs up and
    # removes the realm set as well. Never with --uninstall; with --zip it goes into the zip (12b).
    realm1, realm2 = ({name: f'{name} {n}'.encode() for name in install.REALM_PAK} for n in (1, 2))
    rsrc, realm_dir = tmp / 'realm', lobby2 / install.REALM_DIR
    put(rsrc, realm1)

    def main2(*args):
        return run(install.main, [*args, '--game', str(game2)])

    saved = install.subprocess, install.sanitizers, install.version, install.package
    install.subprocess = types.SimpleNamespace(run=tests_ran)
    try:
        (rsrc / 'zSBO_Realm_P.utoc').rename(tmp / 'aside.utoc')
        assert main2('--realm-pak', str(rsrc)) == (f'No zSBO_Realm_P.utoc in {rsrc}', '')
        (tmp / 'aside.utoc').rename(rsrc / 'zSBO_Realm_P.utoc')
        assert main2('--realm-pak', str(rsrc), '--uninstall')[0] == 2
        assert not realm_dir.exists()
        install.subprocess = types.SimpleNamespace(run=lambda *args, **kwargs: None, DEVNULL=None)
        install.sanitizers, install.version = (lambda: []), (lambda: 'v')
        install.package = lambda ver, dll, local: {'enabled.txt': b''}
        code, out = main2('--realm-pak', str(rsrc))
        assert code is None and out.endswith(f'Installed 3 pak files into {realm_dir}\n'), out
        assert files_of(lobby2) == {**pak2, **{f'{install.REALM_DIR}/{n}': d for n, d in realm1.items()}}
        put(src, realm2)  # The lobby folder now holds both sets.
        old = set(backups())
        code, out = main2('--pak', str(src), '--realm-pak', str(src))
        new = sorted(set(backups()) - old)
        assert code is None and f'Installed 3 pak files into {lobby2}\n' in out and out.endswith(
            f'Installed 3 pak files into {realm_dir}\n'), out
        assert files_of(lobby2) == {**pak2, **{f'{install.REALM_DIR}/{n}': d for n, d in realm2.items()}}
        assert any(files_of(b / 'Paks') == realm1 for b in new)
        code, out = main2('--pak', str(src))
        assert code is None and f'{realm_dir}' not in out
        assert files_of(lobby2) == {**pak2, **{f'{install.REALM_DIR}/{n}': d for n, d in realm2.items()}}
    finally: install.subprocess, install.sanitizers, install.version, install.package = saved
    old = set(backups())
    code, out = main2('--uninstall')
    assert code is None and ''.join(f'Removed {realm_dir / name}\n' for name in install.REALM_PAK) in out, out
    assert files_of(lobby2) == {} and any(files_of(b / 'Paks') == realm2 for b in set(backups()) - old)

    # 20. --ue4ss writes SBO's UE4SS package (tools/ue4ss.py) into SB/Binaries/Win64 over a 1.3 install. It first
    # backs up each file it replaces or removes. The signature scripts the package lacks (FText_Constructor.lua,
    # another build's) and the 1.3 package's Changelog.md go. The player's ConsoleEnablerMod gives way to the
    # package's: its old main.lua is in the backup. The player's mods.txt, other mods, StellarCoop, the .example
    # files, the log, the usmap and the game stay.
    win64 = tmp / 'game3/SB/Binaries/Win64'
    old13 = {'dwmapi.dll': b'proxy 1.3', 'ue4ss/UE4SS.dll': b'ue4ss 3.0.1', 'ue4ss/UE4SS-settings.ini': b'settings 1.3',
             'ue4ss/MemberVariableLayout.ini': b'layout 1.3', 'ue4ss/VTableLayout.ini': b'vtables 1.3',
             'ue4ss/Changelog.md': b'rc1', 'ue4ss/UE4SS_Signatures/FText_Constructor.lua': b'ftext',
             'ue4ss/UE4SS_Signatures/GNatives.lua': b'gnatives 1.3',
             'ue4ss/Mods/Keybinds/Scripts/main.lua': b'keys 1.3',
             'ue4ss/Mods/ConsoleEnablerMod/Scripts/main.lua': b'console 1.3'}
    kept = {'ue4ss/Mods/mods.txt': b'ConsoleEnablerMod : 1\r\nKeybinds : 1\r\n',
            'ue4ss/Mods/OtherMod/Scripts/main.lua': b'other', 'ue4ss/Mods/StellarCoop/enabled.txt': b'',
            'ue4ss/UE4SS_Signatures/GUObjectArray.lua.example': b'example', 'ue4ss/UE4SS.log': b'log',
            'ue4ss/SB-4.26.2-0+++UE4+Release-4.26-08a0733.usmap': b'usmap', 'SB-Win64-Shipping.exe': b'game'}
    put(win64, {**old13, **kept})
    ue4ss_files = {'dwmapi.dll': b'proxy 4', 'ue4ss/UE4SS.dll': b'ue4ss 4', 'ue4ss/LICENSE': b'MIT',
                   'ue4ss/UE4SS-settings.ini': b'sbo settings', 'ue4ss/MemberVariableLayout.ini': b'sbo layout',
                   'ue4ss/VTableLayout.ini': b'vtables', 'ue4ss/UE4SS_Signatures/GNatives.lua': b'gnatives',
                   'ue4ss/UE4SS_Signatures/GUObjectArray.lua': b'guobjectarray',
                   'ue4ss/Mods/mods.txt': b'Keybinds : 1\r\n', 'ue4ss/Mods/Keybinds/Scripts/main.lua': b'keys 4',
                   'ue4ss/Mods/ConsoleEnablerMod/Scripts/main.lua': b'console 4',
                   'ue4ss/Mods/ConsoleEnablerMod/enabled.txt': b''}
    gone = [win64 / 'ue4ss/Changelog.md', win64 / 'ue4ss/UE4SS_Signatures/FText_Constructor.lua']
    before = tree()
    assert run(install.install_ue4ss, win64, ue4ss_files, True) == (
        None, 'Dry run: would back up 10 UE4SS files first\n' + ''.join(f'Dry run: would remove {p}\n' for p in gone)
        + f'Dry run: would install 11 UE4SS files into {win64}\n') and tree() == before
    install.running_game = lambda: True
    assert run(install.install_ue4ss, win64, ue4ss_files, False) == (CLOSE, '') and tree() == before
    install.running_game = lambda: False
    old = set(backups())
    code, out = run(install.install_ue4ss, win64, ue4ss_files, False)
    new, = set(backups()) - old
    assert code is None and out == (f'Backed up 10 files into {new / "Win64"}\n'
                                    + ''.join(f'Removing {p}\n' for p in gone)
                                    + f'Installed 11 UE4SS files into {win64}\n'), out
    assert files_of(new / 'Win64') == old13
    assert files_of(win64) == {**kept, **{r: d for r, d in ue4ss_files.items() if r != 'ue4ss/Mods/mods.txt'}}
    # A game folder without UE4SS gets the whole package with its mods.txt. Nothing is backed up.
    win64b = tmp / 'game4/SB/Binaries/Win64'
    win64b.mkdir(parents=True)
    old = set(backups())
    assert run(install.install_ue4ss, win64b, ue4ss_files, False) == (
        None, f'Installed 12 UE4SS files into {win64b}\n')
    assert files_of(win64b) == ue4ss_files and set(backups()) == old
    # python3 -I leaves the script's folder out of sys.path, as the gate runs install.py. install.py adds that folder
    # itself, so it still finds tools/ue4ss.py.
    done = subprocess.run([sys.executable, '-I', install.__file__, '--help'], capture_output=True, text=True,
                          timeout=60)
    assert done.returncode == 0 and '--ue4ss' in done.stdout, (done.returncode, done.stderr)

    # 21. main with --ue4ss: never with --zip or --uninstall. A game folder without the executable, an executable with
    # no build set in ue4ss/builds/, a missing UE4SS.dll build, a UE4SS.dll of other bytes and a cached release zip of
    # other bytes each stop it before the tests. Then its dry run and its install each say the mod's lines, then the
    # UE4SS lines. A Win64 folder without UE4SS is enough.
    def header(stamp, size):
        """The first 0x100 bytes of a 64-bit PE file with this TimeDateStamp and SizeOfImage."""
        head = bytearray(0x100)
        head[:2], head[0x3c:0x40], head[0x80:0x84] = b'MZ', (0x80).to_bytes(4, 'little'), b'PE\0\0'
        head[0x88:0x8c], head[0x98:0x9a] = stamp.to_bytes(4, 'little'), (0x20b).to_bytes(2, 'little')
        head[0xd0:0xd4] = size.to_bytes(4, 'little')
        return bytes(head)

    def with_ue4ss(*extra):
        return run(install.main, ['--ue4ss', *extra, '--game', str(tmp / 'game5')])

    win64c = tmp / 'game5/SB/Binaries/Win64'
    target5, exe = win64c / 'ue4ss/Mods/StellarCoop', win64c / 'SB-Win64-Shipping.exe'
    for other in ('--zip', '--uninstall'):
        code, out = with_ue4ss(other)
        assert code == 2 and 'argument --ue4ss: not allowed with --zip or --uninstall' in out, (code, out)
    saved = (install.subprocess, install.sanitizers, install.version, install.package, install.ue4ss.CACHE,
             install.ue4ss.DLL, install.ue4ss.DLL_SHA256)
    install.subprocess = types.SimpleNamespace(run=tests_ran)
    try:
        code, out = with_ue4ss()
        assert code.startswith(f'Cannot read {exe}: ') and out == '', (code, out)
        win64c.mkdir(parents=True)
        exe.write_bytes(header(0x6ad8eff1, 0x15fa3001))
        builds = ', '.join(sorted(p.name for p in install.ue4ss.BUILDS.iterdir()))
        assert with_ue4ss() == (f'SBO has no UE4SS files for this Stellar Blade build (6ad8eff1-15fa3001), only for '
                                f'{builds}. SBO waits for an update. Nothing was written.', '')
        exe.write_bytes(header(0x6ad8eff1, 0x15fa3000))  # Build 26123051's, as check_build() pins it.
        install.ue4ss.DLL = tmp / 'ue4ss-build/UE4SS.dll'
        code, out = with_ue4ss()
        assert code.startswith(f'Cannot read {install.ue4ss.DLL}: ') and code.endswith(
            '. Build it with python3 tools/ue4ss_build.py. Nothing was written.') and out == '', (code, out)
        put(install.ue4ss.DLL.parent, {'UE4SS.dll': b'other bytes'})
        assert with_ue4ss() == (f"{install.ue4ss.DLL} is not SBO's build of UE4SS.dll (SHA-256 "
                                f'{hashlib.sha256(b"other bytes").hexdigest()}, expected '
                                f'{install.ue4ss.DLL_SHA256}): refused. Nothing was written.', '')
        put(install.ue4ss.DLL.parent, {'UE4SS.dll': b'sbo ue4ss'})
        install.ue4ss.DLL_SHA256 = hashlib.sha256(b'sbo ue4ss').hexdigest()
        install.ue4ss.CACHE = tmp / 'cache/UE4SS_v4.0.0.zip'
        put(install.ue4ss.CACHE.parent, {install.ue4ss.CACHE.name: b'not the release'})
        assert with_ue4ss() == (f'{install.ue4ss.CACHE} is not the UE4SS v4.0.0 release zip (SHA-256 '
                                f'{hashlib.sha256(b"not the release").hexdigest()}, expected {install.ue4ss.SHA256}): '
                                'refused', '')
        assert sorted(p.relative_to(tmp / 'game5').as_posix() for p in (tmp / 'game5').rglob('*')) == [
            'SB', 'SB/Binaries', 'SB/Binaries/Win64', 'SB/Binaries/Win64/SB-Win64-Shipping.exe']
        install.subprocess = types.SimpleNamespace(run=lambda *args, **kwargs: None, DEVNULL=None)
        install.sanitizers, install.version = (lambda: []), (lambda: 'v')
        install.package = lambda ver, dll, local: {'enabled.txt': b''}
        packaged = []
        real_package, install.ue4ss.package = install.ue4ss.package, lambda path: packaged.append(path) or ue4ss_files
        try:
            assert with_ue4ss('--dry-run') == (None, f'Version: v\nDry run: would install 1 files into {target5}\n'
                                                     f'Dry run: would install 12 UE4SS files into {win64c}\n')
            assert sorted(p.name for p in win64c.iterdir()) == ['SB-Win64-Shipping.exe']
            assert with_ue4ss() == (None, f'Version: v\nInstalled 1 files into {target5}\n'
                                          f'Installed 12 UE4SS files into {win64c}\n')
        finally: install.ue4ss.package = real_package
        assert packaged == [exe, exe], packaged
    finally:
        (install.subprocess, install.sanitizers, install.version, install.package, install.ue4ss.CACHE,
         install.ue4ss.DLL, install.ue4ss.DLL_SHA256) = saved
    assert files_of(win64c) == {**ue4ss_files, 'SB-Win64-Shipping.exe': header(0x6ad8eff1, 0x15fa3000),
                                'ue4ss/Mods/StellarCoop/enabled.txt': b'',
                                f'ue4ss/Mods/StellarCoop/{install.MANIFEST}': b'enabled.txt\n'}

    # 22. --auth-local: never with --zip, refused before the tests. It configures build/windows-auth-local with
    # -DSBO_AUTH_LOCAL=ON and says so; every other run configures build/windows with OFF. Each run builds the native
    # endpoint test twice: as it is, then with -DSBO_AUTH_LOCAL under a name that ends in _SBO_AUTH_LOCAL. package()
    # gets local only with --auth-local: every other run refuses a DLL of the local test build (part 11).
    saved = install.subprocess, install.sanitizers, install.version, install.package
    install.subprocess = types.SimpleNamespace(run=tests_ran)
    try:
        code, out = run(install.main, ['--auth-local', '--zip', '--game', str(game2)])
        assert code == 2 and ('argument --auth-local: not allowed with --zip: a release never carries the local '
                              'sign-in') in out, (code, out)
        calls = []
        install.subprocess = types.SimpleNamespace(run=lambda argv, **kwargs: calls.append([str(a) for a in argv]),
                                                   DEVNULL=None)
        install.sanitizers, install.version = (lambda: []), (lambda: 'v')
        locals_ = []
        install.package = lambda ver, dll, local: locals_.append(local) or {'enabled.txt': b''}
        endpoint = install.ROOT / 'tests/native/online/auth/endpoint_test.cpp'
        for extra, folder, value in (([], 'build/windows', 'OFF'),
                                     (['--auth-local'], 'build/windows-auth-local', 'ON')):
            calls.clear()
            locals_.clear()
            code, out = run(install.main, [*extra, '--dry-run', '--game', str(game2)])
            assert code is None and out.startswith('Version: v\n'), (code, out)
            assert locals_ == [bool(extra)], locals_  # package() checks the DLL unless --auth-local.
            said = 'Local test build: the SBO sign-in goes to http://127.0.0.1:8787\n' in out
            assert said == bool(extra), out
            configure = [c for c in calls if c[:2] == ['cmake', '-S']]
            assert len(configure) == 1 and configure[0][configure[0].index('-B') + 1] == str(install.ROOT / folder)
            assert [a for a in configure[0] if 'AUTH_LOCAL' in a] == [f'-DSBO_AUTH_LOCAL={value}'], configure
            built = [c for c in calls if c[0] == 'c++' and '-o' in c and Path(c[c.index('-o') - 1]) == endpoint]
            assert sorted(('-DSBO_AUTH_LOCAL' in c, c[-1].endswith('_SBO_AUTH_LOCAL')) for c in built) == [
                (False, False), (True, True)], built
    finally: install.subprocess, install.sanitizers, install.version, install.package = saved

# 13. CHANGELOG.md: features and fixes from the commit subjects, newest first; other types and empty sections left out.
# The subjects are those after the last GPL-3.0 commit: none of 0.9.0's history.
head = '# StellarCoop v1\n\nBuilt from the commit of 2025-10-09; generated from the commits after 0.9.0.\n'
assert install.changelog('v1', 1760000000, ['feat: a', 'feat(native)!: b', 'fix: c', 'docs: d', 'test: e']) == (
    f'{head}\n## Features\n- a\n- native: b (breaking)\n\n## Fixes\n- c\n')
assert install.changelog('v1', 1760000000, ['docs: d', 'fix(tools): c']) == f'{head}\n## Fixes\n- tools: c\n'
install.git('merge-base', '--is-ancestor', install.LAST_GPL, 'HEAD')  # Fails when the range would not start there.
assert install.subjects() and 'chore(main): release 0.9.0' not in install.subjects()

# 14. The dry run's tests run side by side. Each one's output is written in the tests' own order, whatever the order
# they end in. The first failure writes its output, names its command and stops the run: no later test starts.
def wrote(text, wait=0):
    def task():
        time.sleep(wait)
        return text
    return task


def fails():
    raise install.Failed('lua5.4 x_test.lua', 3, b'boom\n')


assert run(install.side_by_side, [wrote(b'a\n', 0.2), wrote(b'b\n'), wrote(b'c\n', 0.1)], 3) == (None, 'a\nb\nc\n')
started = []
assert run(install.side_by_side, [wrote(b'a\n'), fails, lambda: started.append(1) or b'late\n'], 1) == (
    'Failed (exit code 3): lua5.4 x_test.lua', 'a\nboom\n') and not started
assert install.JOBS >= 1

# 15. A native test is built again only when its source, a file it includes, the flags or the compiler changed, and
# it is run every time. When the compiler cannot list what it includes, it is built every time.
with tempfile.TemporaryDirectory() as tmp:
    repo = Path(tmp)
    test, header = repo / 'tests/native/ui/a_test.cpp', repo / 'native/src/h.h'
    for path in (test, header, repo / 'build/host/x'):
        path.parent.mkdir(parents=True)
    test.write_text('#include "h.h"\nint main() {}\n')
    header.write_text('// 1\n')
    exe, built, lists = repo / 'build/host/ui_a_test', [], [0]

    def fake_run(argv, **kwargs):
        if '-MM' in argv:
            return types.SimpleNamespace(returncode=lists[0], stdout=f'a.o: {test} \\\n {header}\n'.encode())
        if '-o' in argv:
            built.append(argv)
            exe.write_bytes(b'built')
        return types.SimpleNamespace(returncode=0, stdout=b'ran\n' if argv == [str(exe)] else b'', stderr=b'')

    saved = install.subprocess, install.ROOT
    install.subprocess, install.ROOT = types.SimpleNamespace(run=fake_run), repo
    try:
        assert install.native_test(test, [], 'c++ 1') == b'ran\n' and len(built) == 1
        assert install.native_test(test, [], 'c++ 1') == b'ran\n' and len(built) == 1, 'Kept: run, not built'
        header.write_text('// 2\n')
        assert install.native_test(test, [], 'c++ 1') == b'ran\n' and len(built) == 2, 'An included file changed'
        assert install.native_test(test, ['-g'], 'c++ 1') == b'ran\n' and len(built) == 3, 'The flags changed'
        assert install.native_test(test, ['-g'], 'c++ 2') == b'ran\n' and len(built) == 4, 'The compiler changed'
        assert install.native_test(test, ['-g'], 'c++ 2') == b'ran\n' and len(built) == 4
        exe.unlink()
        assert install.native_test(test, ['-g'], 'c++ 2') == b'ran\n' and len(built) == 5, 'The built test is gone'
        lists[0] = 1
        assert install.native_test(test, ['-g'], 'c++ 2') == b'ran\n' and len(built) == 6, 'No list: built again'
        assert install.native_test(test, ['-g'], 'c++ 2') == b'ran\n' and len(built) == 7
    finally: install.subprocess, install.ROOT = saved

print('install_test: ok')
