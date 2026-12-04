#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""tools/realm_tables.py on the trimmed listing of realm_tables_fixture/ (three NIKKE clips of DLC_2, two shows: the
NIKKE shot with an anim, a sound and a Niagara key plus a vibration key, a conditional sound, an anim key that needs a
show key tag, an other-actor effect and a voice key that must stay out; a sword attack with a trail key). Ids run from 16 with no gap, names are unique, a run
twice writes the same bytes, a later run appends a new name after the last id and keeps the old ones, a name found
twice is refused, the headers carry the rows of the Lua files.
Run: python3 -I tests/tools/realm_tables_test.py"""
import atexit
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / 'tools/realm_tables.py'
FIXTURE = ROOT / 'tests/tools/realm_tables_fixture'
DLC2 = '/Game/DLC_2/Art/Character/PC/CH_P_EVE_01/Animation/'
LUA = 'mod/StellarCoop/Scripts/online/mmo/bodies'
NATIVE = 'native/src/online/mmo/bodies'
FILES = (f'{LUA}/clips.lua', f'{LUA}/shows.lua', f'{NATIVE}/clips_table.h', f'{NATIVE}/shows_table.h')
TEMP = []
atexit.register(lambda: [shutil.rmtree(t, ignore_errors=True) for t in TEMP])
# lua5.4 loads a generated file as the game does and prints it as JSON (names and paths are plain ASCII).
DUMP = r"""
local function j(v)
    if type(v)=='string' then return string.format('%q',v) end
    if type(v)~='table' then return tostring(v) end
    local o={}
    if #v>0 or next(v)==nil then
        for i=1,#v do o[i]=j(v[i]) end
        return '['..table.concat(o,',')..']'
    end
    for k,x in pairs(v) do o[#o+1]=string.format('%q',k)..':'..j(x) end
    return '{'..table.concat(o,',')..'}'
end
io.write(j(dofile(arg[1])))
"""


def temp(prefix):
    TEMP.append(Path(tempfile.mkdtemp(prefix=prefix)))
    return TEMP[-1]


def run(listing, root, *more):
    if not TOOL.exists(): sys.exit(f'No such file {TOOL.relative_to(ROOT)}')
    return subprocess.run([sys.executable, '-I', TOOL, 'tables', '--listing', listing, '--root', root,
                           '--extra', DLC2, *more], capture_output=True, text=True)


def lua(path):
    done = subprocess.run(['lua5.4', '-', path], input=DUMP, capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


def tables(root):
    return lua(root / f'{LUA}/clips.lua'), lua(root / f'{LUA}/shows.lua')


def fresh(listing=FIXTURE):
    root = temp('realm_tables_')
    done = run(listing, root)
    assert done.returncode == 0, done.stderr
    return root


def clip_file(listing, package, seconds):
    path = listing / (package[1:] + '.json')
    path.parent.mkdir(parents=True, exist_ok=True)
    name = package.rsplit('/', 1)[1]
    path.write_text(json.dumps([{'Type': 'AnimSequence', 'Name': name, 'Package': package,
                                 'Properties': {'SequenceLength': seconds}}]))


def test_ids_unique_from_16_no_gap():
    clips, shows = tables(fresh())
    assert [r['id'] for r in clips] == list(range(16, 16 + len(clips))), clips
    assert [r['id'] for r in shows['rows']] == list(range(16, 16 + len(shows['rows']))), shows['rows']
    assert len(clips) == 3 and len(shows['rows']) == 2


def test_names_unique():
    clips, shows = tables(fresh())
    for rows in (clips, shows['rows']):
        names = [r['name'] for r in rows]
        assert len(names) == len(set(names)), names


def test_duplicate_name_refused():
    listing = temp('realm_listing_')
    shutil.copytree(FIXTURE, listing, dirs_exist_ok=True)
    other = '/Game/Art/Character/PC/CH_P_EVE_01/Animation/Aim/P_Eve_GunNikke_Shoot'
    clip_file(listing, other, 0.5)
    done = run(listing, temp('realm_tables_'))
    assert done.returncode == 1, (done.returncode, done.stderr)
    assert other in done.stderr and DLC2 + 'P_Eve_GunNikke_Shoot' in done.stderr, done.stderr


def test_append_twice_same():
    root = fresh()
    first = [(root / f).read_bytes() for f in FILES]
    done = run(FIXTURE, root)
    assert done.returncode == 0, done.stderr
    assert [(root / f).read_bytes() for f in FILES] == first
    assert (root / FILES[0]).read_text().splitlines()[3].startswith('-- Written by tools/realm_tables.py')
    assert 'Do not edit by hand' in (root / FILES[2]).read_text().splitlines()[3]


def test_append_keeps_ids():
    root = fresh()
    old, old_shows = tables(root)
    listing = temp('realm_listing_')
    shutil.copytree(FIXTURE, listing, dirs_exist_ok=True)
    clip_file(listing, DLC2 + 'P_Eve_GunNikke_Hide', 0.3)  # Sorts before every old name.
    clip_file(listing, DLC2 + 'P_Eve_GunNikke_Reload', 1.25)  # A known name with a new length keeps its id.
    done = run(listing, root)
    assert done.returncode == 0, done.stderr
    new, new_shows = tables(root)
    reload = next(r for r in old if r['name'] == 'P_Eve_GunNikke_Reload')
    assert [{**r, 'len': 1250} if r is reload else r for r in old] == new[:len(old)], (old, new)
    assert new[-1] == {'id': old[-1]['id'] + 1, 'name': 'P_Eve_GunNikke_Hide', 'path': DLC2 + 'P_Eve_GunNikke_Hide',
                       'len': 300}, new[-1]
    assert new_shows == old_shows
    # A clip gone from a later listing keeps its row.
    shutil.rmtree(listing / 'Game/DLC_2/Art/Character/PC/CH_P_EVE_01/Animation')
    done = run(listing, root)
    assert done.returncode == 0, done.stderr
    assert tables(root)[0] == new


def header_rows(text, array):
    body = text[text.index(f'{array}[] = {{'):]
    body = body[:body.index('};')]
    return {(int(i), name) for name, i in re.findall(r'\{"([^"]+)", (\d+),', body)}


def test_headers_match_lua():
    root = fresh()
    clips, shows = tables(root)
    clip_h = (root / f'{NATIVE}/clips_table.h').read_text()
    show_h = (root / f'{NATIVE}/shows_table.h').read_text()
    assert header_rows(clip_h, 'kClips') == {(r['id'], r['name']) for r in clips}
    assert header_rows(show_h, 'kShows') == {(r['id'], r['name']) for r in shows['rows']}
    names = sorted(n for _, n in header_rows(clip_h, 'kClips'))
    assert re.findall(r'\{"([^"]+)", \d+,', clip_h[clip_h.index('kClips[]'):]) == names
    # Every kept key of the Lua file is in the header with its show (kind 2 sound, 3 Niagara, 4 trail).
    kinds = {'sound': 2, 'niagara': 3, 'trail': 4}
    lua_keys = sorted((kinds[k['kind']], k['at']) for r in shows['rows'] for k in r['keys'])
    h_keys = sorted((int(k), int(a)) for k, a in re.findall(r'\{(\d), (\d+), \d+,', show_h) if k != '1')
    assert lua_keys == h_keys, (lua_keys, h_keys)


def test_gun_clips_included():
    clips, shows = tables(fresh())
    paths = {r['path']: r for r in clips}
    for name in ('P_Eve_GunNikke_Shoot', 'P_Eve_GunNikke_Shoot_Idle', 'P_Eve_GunNikke_Reload'):
        assert DLC2 + name in paths, (name, paths)
    shot = next(r for r in shows['rows'] if r['name'] == 'P_Eve_GunNikke_ShootSlug1')
    assert shot['clips'] == [{'clip': paths[DLC2 + 'P_Eve_GunNikke_Shoot']['id'], 'at': 0, 'dur': 467}], shot['clips']
    assert paths[DLC2 + 'P_Eve_GunNikke_Shoot']['len'] == 467


def test_kept_keys_only():
    clips, shows = tables(fresh())
    rows = {r['name']: r for r in shows['rows']}
    shot, swing = rows['P_Eve_GunNikke_ShootSlug1'], rows['P_Eve_Sword_Air_LightAttack2']
    assert [k['kind'] for k in shot['keys']] == ['sound', 'niagara'], shot['keys']
    assert [k['kind'] for k in swing['keys']] == ['trail'], swing['keys']
    sound, fire = shot['keys']
    assert shows['assets'][sound['asset'] - 1].endswith('/P_Eve_GunNikke_ShootSlug_Cue.P_Eve_GunNikke_ShootSlug_Cue')
    assert sound['flags'] & 1 and sound['at'] == 17 and sound['loc'] == [0, 0, 15]
    assert shows['assets'][fire['asset'] - 1].endswith('/NS_A_NikkeGunFire.NS_A_NikkeGunFire')
    assert shows['sockets'][fire['sock'] - 1] == 'FX_Fire' and fire['flags'] & 12 == 12, fire
    trail = swing['keys'][0]
    assert shows['assets'][trail['asset'] - 1].endswith('/P_A_AnimTrail_SwordLightAtk_01.P_A_AnimTrail_SwordLightAtk_01')
    assert [shows['sockets'][trail['sock'] - 1], shows['sockets'][trail['sock2'] - 1]] == ['FX_Trail_Begin',
                                                                                          'FX_Trail_End']
    assert (trail['at'], trail['dur'], trail['width_mode']) == (179, 257, 1), trail
    # The anim key that needs a show key tag (the reload clip) stays out of the shot's clips.
    reload = next(r['id'] for r in clips if r['name'] == 'P_Eve_GunNikke_Reload')
    assert reload not in [c['clip'] for c in shot['clips']] and len(shot['clips']) == 1, shot['clips']
    # The dropped keys leave no asset behind: conditional sound, other-actor effect, voice, vibration.
    for gone in ('SwordMechanismOpen', 'FastDraw', 'Flesh_Stab2', 'Haptic'):
        assert not any(gone in a for a in shows['assets']), (gone, shows['assets'])


def test_looks_from_roster():
    # looks writes the repository's looks.lua byte for byte; each row holds the roster row's drawing fields.
    root = temp('realm_looks_')
    done = subprocess.run([sys.executable, '-I', TOOL, 'looks', '--root', root], capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    made = (root / f'{LUA}/looks.lua').read_text()
    assert made == (ROOT / f'{LUA}/looks.lua').read_text(), 'looks.lua is not what the tool writes'
    looks = lua(root / f'{LUA}/looks.lua')
    assert len(looks) == 18, len(looks)
    kaya = looks[2]  # Look 3.
    assert kaya['body'].endswith('SBO_Kaya_Body.SBO_Kaya_Body') and kaya['resize'] is True, kaya
    assert kaya['hair'].endswith('SBO_Kaya_Hair.SBO_Kaya_Hair') and kaya['hair_anim'].endswith('_AnimBP_C'), kaya
    assert kaya['rotation'] == {'Pitch': -90, 'Yaw': 0, 'Roll': -90}, kaya['rotation']


def main():
    for name, test in sorted(globals().items()):
        if name.startswith('test_') and callable(test): test()
    print('realm_tables_test ok')


if __name__ == '__main__':
    main()
