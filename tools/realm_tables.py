#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""realm_tables.py - writes the clip and show tables of the realm bodies from an eve-extract listing of this PC's paks:
mod/StellarCoop/Scripts/online/mmo/bodies/clips.lua and shows.lua, native/src/online/mmo/bodies/clips_table.h and
shows_table.h.

  python3 -I tools/realm_tables.py tables --listing <dir> [--extra <folder>...] [--skip <folder>...] [--root <dir>]
  python3 -I tools/realm_tables.py looks [--root <dir>]

The listing holds one eve-extract json file per package at <dir>/<package path>.json (/Game/Art/X/Y gives
<dir>/Game/Art/X/Y.json). Clips: every AnimSequence under /Game/Art/Character/PC/CH_P_EVE_01/Animation/ and the extra
folders, outside the folders event, RootMotionData, BlendSpace, Facial, Social, PhotoMode and UIStudio (any case).
Shows: every SBShowData under /Game/Art/Show/CH_P_EVE_01/, /Game/Art/Show/Weapon/Eve/ and the extra folders, with
its anim keys (as clip ids; one that needs a show key tag stays out) and the keys the viewer starts: sound, Niagara
and trail. Keys left out: disabled ones, conditional ones (a show key tag), keys on the other actor, hit-side and
physical-particle effects, character particle sets, voice, vibration and every other key class. A field the dump leaves out holds its class default:
StartTime and Duration 0, the multipliers and ParticleScale 1, the flags false. --skip leaves out a folder or a
package.

Ids are append-only: clip and show ids start at 16 (0 to 15 are the fixed actions). The ids of the current Lua files
under --root (the repository by default) are kept. A name met for the first time gets the next id, new names in
package path order. A row whose name is gone from the listing stays as it was. A name found at two paths is refused:
exit 1, both paths on stderr. Only names, paths, times and numbers are written.

looks writes mod/StellarCoop/Scripts/online/mmo/bodies/looks.lua: online.mmo's copy of the drawing fields of
characters/roster.lua's rows (read with lua5.4 from this repository), keyed by each row's look. A row's hair gives
hair (its mesh), hair_anim, rotation and location."""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA_DIR = 'mod/StellarCoop/Scripts/online/mmo/bodies'
NATIVE_DIR = 'native/src/online/mmo/bodies'
EVE_ANIMATION = '/Game/Art/Character/PC/CH_P_EVE_01/Animation/'
CLIP_DIRS = (EVE_ANIMATION,)
SHOW_DIRS = ('/Game/Art/Show/CH_P_EVE_01/', '/Game/Art/Show/Weapon/Eve/')
LEFT_OUT = re.compile(r'/(event|rootmotiondata|blendspace|facial|social|photomode|uistudio)/', re.I)
FIRST_ID = 16
KIND = {'anim': 1, 'sound': 2, 'niagara': 3, 'trail': 4}
WIDTH = {'ETrailWidthMode_FromCentre': 0, 'ETrailWidthMode_FromFirst': 1, 'ETrailWidthMode_FromSecond': 2}
# flags: bit 0 follow (sound), 1 attach (Niagara), 2 target equipment, 3 it names the secondary weapon, 4 Accessory3.
EQUIP = {'EquipmentType_SecondaryWeapon': 8, 'EquipmentType_Accessory3': 16}
PLAIN = re.compile(r"[\x20-\x7e]*")
HEAD = ('Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors',
        'SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later',
        'SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.',
        'Written by tools/realm_tables.py from an eve-extract listing of the paks of build 26123051. Do not edit by hand.')
# lua5.4 loads a generated file and prints it as JSON: its strings are plain ASCII without quote or backslash.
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


def ms(seconds): return int(round((seconds or 0.0) * 1000))


def text(s):
    if not PLAIN.fullmatch(s) or "'" in s or '\\' in s or '"' in s: sys.exit(f'realm_tables: not a plain name: {s!r}')
    return s


def under(package, folder):
    return package.startswith(folder if folder.endswith('/') else folder + '/')


def skipped(package, skips): return any(package == s or under(package, s) for s in skips)


def object_path(ref):
    """A soft path (/Game/A/B.B) or a hard reference ({ObjectName: "Class'B'", ObjectPath: /Game/A/B.3}) as
    /Game/A/B.B; '' when it names nothing."""
    if not ref: return ''
    if 'AssetPathName' in ref: return '' if ref['AssetPathName'] in ('None', '') else ref['AssetPathName']
    if 'NiagaraSystemPath' in ref: return object_path(ref['NiagaraSystemPath'])
    name = ref['ObjectName'].split("'")[1].split(':')[-1].split('.')[-1]
    return ref['ObjectPath'].rsplit('.', 1)[0] + '.' + name


def socket(name): return '' if name in (None, 'None') else name


def enum(value): return (value or '').split('::')[-1]


def read_listing(listing, extras, skips):
    clips, shows = {}, {}  # name -> [rows]; a name at two paths is refused later.
    clip_dirs, show_dirs = CLIP_DIRS + tuple(extras), SHOW_DIRS + tuple(extras)
    for path in sorted(listing.rglob('*.json')):
        package = '/' + path.relative_to(listing).with_suffix('').as_posix()
        if skipped(package, skips): continue
        is_clip = any(under(package, d) and not LEFT_OUT.search(package[len(d) - 1:]) for d in clip_dirs)
        is_show = any(under(package, d) for d in show_dirs)
        if not (is_clip or is_show): continue
        exports = json.loads(path.read_text())
        for e in exports:
            if is_clip and e['Type'] == 'AnimSequence':
                clips.setdefault(e['Name'], []).append({'name': text(e['Name']), 'path': text(package),
                                                        'len': ms(e['Properties'].get('SequenceLength'))})
            if is_show and e['Type'] == 'SBShowData':
                keys = [x for x in exports if x['Type'].startswith('SBShow') and x['Type'] != 'SBShowData']
                shows.setdefault(e['Name'], []).append({'name': text(e['Name']), 'path': package, 'keys': keys})
    twice = [(n, [r['path'] for r in rows]) for table in (clips, shows) for n, rows in table.items() if len(rows) > 1]
    for name, paths in twice: print(f'realm_tables: {name} found twice: {" ".join(paths)}', file=sys.stderr)
    if twice: sys.exit(1)
    return {n: r[0] for n, r in clips.items()}, {n: r[0] for n, r in shows.items()}


def kept_key(e):
    """A show key as the viewer starts it, or None when it stays out."""
    t, p = e['Type'], e.get('Properties', {})
    if p.get('bEnable') is False or p.get('CheckShowKeyTag') or p.get('CheckNoneShowKeyTag'): return None
    key = {'at': ms(p.get('StartTime')), 'dur': ms(p.get('Duration')), 'asset': '', 'att': '', 'sock': '', 'sock2': '',
           'more': [], 'flags': 0, 'width_mode': 0, 'volume': 1.0, 'pitch': 1.0, 'scale': 1.0,
           'loc': [0.0, 0.0, 0.0], 'rot': [0.0, 0.0, 0.0]}
    loc, rot = p.get('RelativeLocation', {}), p.get('RelativeRotation', {})
    key['loc'] = [float(loc.get(a, 0.0)) for a in 'XYZ']
    key['rot'] = [float(rot.get(a, 0.0)) for a in ('Pitch', 'Yaw', 'Roll')]
    if t == 'SBShowSoundKey':
        if 'TargetForSoundOwner' in p or 'bPlayToMainCharacter' in p or p.get('bCheckHitLevel'): return None
        key.update(kind='sound', asset=object_path(p.get('SoundSoftObject')) or object_path(p.get('Sound')),
                   att=object_path(p.get('AttenuationOverride')),
                   sock=socket(p.get('AttachName')) or socket(p.get('SocketName')),
                   flags=1 if p.get('bFollow') else 0, volume=float(p.get('VolumeMultiplier', 1.0)),
                   pitch=float(p.get('PitchMultiplier', 1.0)))
    elif t == 'SBShowParticleKey':
        if (enum(p.get('Target')) == 'ShowParticleTarget_OtherActor' or p.get('bUseCharacterParticleSet')
                or p.get('bPlayPhysParticleOnHitLocation') or p.get('bPlayOnlyPhysParticleOnHit')): return None
        flags = (2 if p.get('bAttach') else 0) | (4 if p.get('bUseTargetEquipment') else 0)
        key.update(kind='niagara', asset=object_path(p.get('NiagaraSystem')), sock=socket(p.get('SocketName')),
                   flags=flags | EQUIP.get(enum(p.get('TargetEquipment')), 0),
                   scale=float(p.get('ParticleScale', 1.0)))
    elif t == 'SBShowTrailKey':
        equip = enum(p.get('TargetEquipment'))
        key.update(kind='trail', asset=object_path(p.get('PSTemplate')), sock=socket(p.get('FirstSocketName')),
                   sock2=socket(p.get('SecondSocketName')), more=[socket(s) for s in p.get('MoreSocketNames', [])],
                   flags=(4 | EQUIP.get(equip, 0)) if equip else 0, width_mode=WIDTH[enum(p.get('WidthScaleMode'))])
    else:
        return None
    if not key['asset']: return None
    for s in (key['asset'], key['att'], key['sock'], key['sock2'], *key['more']): text(s)
    return key


def clip_of(path, by_path):
    """The clip id an anim key plays: its path is absolute (with or without a class prefix) or relative to EVE's
    character folder (Animation/X). 0 when the clip has no row."""
    found = re.search(r"(/Game/[^'.]+)", path)
    package = found.group(1) if found else EVE_ANIMATION.rsplit('/', 2)[0] + '/' + path.split('.')[0]
    return by_path.get(package, 0)


def show_row(show, by_path):
    clips, keys = [], []
    for e in sorted(show['keys'], key=lambda e: e['Name']):
        p = e.get('Properties', {})
        if e['Type'] == 'SBShowAnimKey':
            # A key that needs a show key tag is the other branch of a pair (P_Eve_Sword_Air_Evade1_S): the plain one stays.
            if (p.get('bEnable') is False or enum(p.get('Target')) == 'ShowActorTarget_OtherActor'
                    or p.get('CheckShowKeyTag')): continue
            clip = clip_of(p.get('AnimResourcePath', ''), by_path)
            if clip: clips.append({'clip': clip, 'at': ms(p.get('StartTime')), 'dur': ms(p.get('Duration'))})
        elif (key := kept_key(e)) is not None:
            keys.append(key)
    clips.sort(key=lambda c: (c['at'], c['clip']))
    keys.sort(key=lambda k: (k['at'], KIND[k['kind']]))  # Stable: equal keys stay in export name order.
    return {'name': show['name'], 'clips': clips, 'keys': keys}


def load_lua(path):
    if not path.exists(): return None
    done = subprocess.run(['lua5.4', '-', path], input=DUMP, capture_output=True, text=True)
    if done.returncode != 0: sys.exit(f'realm_tables: {path}: {done.stderr.strip()}')
    return json.loads(done.stdout)


def old_shows(table):
    """shows.lua's rows with their indexes turned back into names."""
    if not table: return []
    name = lambda names, i: names[i - 1] if i else ''
    rows = []
    for r in table['rows']:
        keys = [{**k, 'asset': name(table['assets'], k['asset']), 'att': name(table['assets'], k['att']),
                 'sock': name(table['sockets'], k['sock']), 'sock2': name(table['sockets'], k['sock2']),
                 'more': [name(table['sockets'], i) for i in k['more']]} for k in r['keys']]
        rows.append({'id': r['id'], 'name': r['name'], 'clips': r['clips'], 'keys': keys})
    return rows


def merge(old, new, order):
    """old rows (with ids) updated from new (name -> row); names first met get the next ids in order."""
    rows = {r['name']: r for r in old}
    for name, row in new.items():
        if name in rows: rows[name] = {**row, 'id': rows[name]['id']}
    last = max([r['id'] for r in old], default=FIRST_ID - 1)
    for name in sorted((n for n in new if n not in rows), key=order):
        last += 1
        rows[name] = {**new[name], 'id': last}
    return sorted(rows.values(), key=lambda r: r['id'])


def lua_str(s): return "'" + s + "'"


def num(x): return repr(float(x))


def write_lua(clips, shows, assets, sockets):
    head = ''.join(f'-- {line}\n' for line in HEAD)
    c = [head, '-- The clips a realm body replays. id: 16 up, append-only. name: the clip object. path: its package. len: ms.\n',
         'return {\n']
    c += [f"{{id={r['id']},name={lua_str(r['name'])},path={lua_str(r['path'])},len={r['len']}}},\n" for r in clips]
    c.append('}\n')
    s = [head, '-- The shows a realm body replays. id: 16 up, append-only. clips: the anim keys (clip id, start and\n',
         '-- length in ms). keys: the sound, Niagara and trail keys the viewer starts (kind, at and dur in ms, asset and\n',
         "-- att index into assets, sock, sock2 and more index into sockets, 0 none; flags bit 0 follow, 1 attach,\n",
         '-- 2 target equipment, 3 the secondary weapon, 4 Accessory3; width_mode 0 centre, 1 first, 2 second).\n',
         'return {assets={\n']
    s += [f'{lua_str(a)},\n' for a in assets]
    s.append('},sockets={\n')
    s += [f'{lua_str(x)},\n' for x in sockets]
    s.append('},rows={\n')
    ai, si = index_of(assets), index_of(sockets)
    for r in shows:
        cl = ','.join(f"{{clip={c['clip']},at={c['at']},dur={c['dur']}}}" for c in r['clips'])
        ks = []
        for k in r['keys']:
            more = ','.join(str(si[m]) for m in k['more'])
            ks.append(f"{{kind='{k['kind']}',at={k['at']},dur={k['dur']},asset={ai[k['asset']]},att={ai[k['att']]},"
                      f"sock={si[k['sock']]},sock2={si[k['sock2']]},more={{{more}}},flags={k['flags']},"
                      f"width_mode={k['width_mode']},volume={num(k['volume'])},pitch={num(k['pitch'])},"
                      f"scale={num(k['scale'])},loc={{{','.join(num(v) for v in k['loc'])}}},"
                      f"rot={{{','.join(num(v) for v in k['rot'])}}}}}")
        s.append(f"{{id={r['id']},name={lua_str(r['name'])},clips={{{cl}}},keys={{{','.join(ks)}}}}},\n")
    s.append('}}\n')
    return ''.join(c), ''.join(s)


def index_of(names): return {'': 0, **{n: i + 1 for i, n in enumerate(names)}}


def cf(x): return repr(float(x)) + 'f'


def write_headers(clips, shows, assets, sockets):
    head = ''.join(f'// {line}\n' for line in HEAD)
    c = [head, '// The clip table of the realm bodies, the rows of online/mmo/bodies/clips.lua. kClips is sorted by name\n',
         '// for clip_id; kClipLen holds each length in ms by id - kFirstClip. Ids are append-only, from 16 with no gap.\n',
         '#pragma once\n#include <cstdint>\n#include <string_view>\n\nnamespace coop::mmo::bodies {\n\n',
         'struct ClipRow { const char *name; uint16_t id; uint32_t len_ms; };\n\n',
         f'inline constexpr uint16_t kFirstClip = {FIRST_ID};\n',
         'inline constexpr ClipRow kClips[] = {\n']
    c += [f'    {{"{r["name"]}", {r["id"]}, {r["len"]}}},\n' for r in sorted(clips, key=lambda r: r['name'])]
    c.append('};\n\ninline constexpr uint32_t kClipLen[] = {\n')
    c += [f'    {r["len"]},  // {r["id"]}\n' for r in clips]
    c.append('};\n\n')
    c.append('// The id of a clip object name, 0 when it has no row.\n'
             'inline uint16_t clip_id(std::string_view name) {\n'
             '    size_t lo = 0, hi = sizeof(kClips) / sizeof(kClips[0]);\n'
             '    while (lo < hi) {\n'
             '        size_t mid = (lo + hi) / 2;\n'
             '        int c = name.compare(kClips[mid].name);\n'
             '        if (c == 0) return kClips[mid].id;\n'
             '        if (c < 0) hi = mid; else lo = mid + 1;\n'
             '    }\n'
             '    return 0;\n'
             '}\n\n'
             '// The length in ms of a clip id, 0 when it has no row.\n'
             'inline uint32_t clip_len(uint16_t id) {\n'
             '    if (id < kFirstClip || size_t(id - kFirstClip) >= sizeof(kClipLen) / sizeof(kClipLen[0])) return 0;\n'
             '    return kClipLen[id - kFirstClip];\n'
             '}\n\n}  // namespace coop::mmo::bodies\n')
    ai, si = index_of(assets), index_of(sockets)
    s = [head, '// The show table of the realm bodies, the rows of online/mmo/bodies/shows.lua. kShows is sorted by name\n',
         '// for show_id; kShowById holds each row\'s place in kShows by id - kFirstShow. kShowKeys holds the keys of\n',
         '// each show in start order: kind 1 anim (clip), 2 sound, 3 Niagara, 4 trail. asset indexes kShowAssets,\n',
         '// sock and sock2 index kShowSockets; 0 is none. flags: bit 0 follow, 1 attach, 2 target equipment, 3 the\n',
         '// secondary weapon, 4 Accessory3. width_mode: 0 centre, 1 first, 2 second (the engine\'s ETrailWidthMode).\n',
         '// first_clip: the clip of the show\'s first anim key, 0 when it has none.\n',
         '#pragma once\n#include <cstdint>\n#include <string_view>\n\nnamespace coop::mmo::bodies {\n\n',
         'struct ShowKey {\n    uint8_t kind;\n    uint32_t at_ms, dur_ms;\n    uint16_t asset, clip;\n'
         '    uint8_t sock, sock2, flags, width_mode;\n    float volume, pitch, scale, loc[3], rot[3];\n};\n',
         'struct ShowRow { const char *name; uint16_t id, first_key, key_count, first_clip; };\n\n',
         f'inline constexpr uint16_t kFirstShow = {FIRST_ID};\n',
         'inline constexpr const char *kShowAssets[] = {\n    "",\n']
    if len(sockets) > 255: sys.exit(f'realm_tables: {len(sockets)} sockets do not fit a byte')
    s += [f'    "{a}",\n' for a in assets]
    s.append('};\n\ninline constexpr const char *kShowSockets[] = {\n    "",\n')
    s += [f'    "{x}",\n' for x in sockets]
    s.append('};\n\ninline constexpr ShowKey kShowKeys[] = {\n')
    first = {}
    count = 0
    for r in shows:
        merged = [(c['at'], 1, c) for c in r['clips']] + [(k['at'], KIND[k['kind']], k) for k in r['keys']]
        merged.sort(key=lambda m: (m[0], m[1]))
        first[r['id']] = (count, len(merged), r['clips'][0]['clip'] if r['clips'] else 0)
        for at, kind, k in merged:
            if kind == 1:
                s.append(f'    {{1, {at}, {k["dur"]}, 0, {k["clip"]}, 0, 0, 0, 0, 1.0f, 1.0f, 1.0f, {{0.0f, 0.0f, 0.0f}}, '
                         f'{{0.0f, 0.0f, 0.0f}}}},  // {r["id"]}\n')
            else:
                s.append(f'    {{{kind}, {at}, {k["dur"]}, {ai[k["asset"]]}, 0, {si[k["sock"]]}, {si[k["sock2"]]}, '
                         f'{k["flags"]}, {k["width_mode"]}, {cf(k["volume"])}, {cf(k["pitch"])}, {cf(k["scale"])}, '
                         f'{{{", ".join(cf(v) for v in k["loc"])}}}, {{{", ".join(cf(v) for v in k["rot"])}}}}},'
                         f'  // {r["id"]}\n')
        count += len(merged)
    if count > 65535: sys.exit(f'realm_tables: {count} show keys do not fit 16 bits')
    if not count: s.append('    {0, 0, 0, 0, 0, 0, 0, 0, 0, 0.0f, 0.0f, 0.0f, {0.0f, 0.0f, 0.0f}, {0.0f, 0.0f, 0.0f}},\n')
    s.append('};\n\ninline constexpr ShowRow kShows[] = {\n')
    by_name = sorted(shows, key=lambda r: r['name'])
    for r in by_name:
        k0, n, c0 = first[r['id']]
        s.append(f'    {{"{r["name"]}", {r["id"]}, {k0}, {n}, {c0}}},\n')
    place = {r['id']: i for i, r in enumerate(by_name)}
    s.append('};\n\ninline constexpr uint16_t kShowById[] = {\n')
    s += [f'    {place[r["id"]]},  // {r["id"]}\n' for r in shows]
    s.append('};\n\n'
             '// The id of a show object name, 0 when it has no row.\n'
             'inline uint16_t show_id(std::string_view name) {\n'
             '    size_t lo = 0, hi = sizeof(kShows) / sizeof(kShows[0]);\n'
             '    while (lo < hi) {\n'
             '        size_t mid = (lo + hi) / 2;\n'
             '        int c = name.compare(kShows[mid].name);\n'
             '        if (c == 0) return kShows[mid].id;\n'
             '        if (c < 0) hi = mid; else lo = mid + 1;\n'
             '    }\n'
             '    return 0;\n'
             '}\n\n'
             '// The row of a show id, nullptr when it has none.\n'
             'inline const ShowRow *show_row(uint16_t id) {\n'
             '    if (id < kFirstShow || size_t(id - kFirstShow) >= sizeof(kShowById) / sizeof(kShowById[0])) return nullptr;\n'
             '    return &kShows[kShowById[id - kFirstShow]];\n'
             '}\n\n}  // namespace coop::mmo::bodies\n')
    return ''.join(c), ''.join(s)


def tables(args):
    root = Path(args.root)
    listing = Path(args.listing)
    if not listing.is_dir(): sys.exit(f'realm_tables: no listing folder {listing}')
    found_clips, found_shows = read_listing(listing, args.extra, args.skip)
    lua = root / LUA_DIR
    old_clips = load_lua(lua / 'clips.lua') or []
    clips = merge(old_clips, found_clips, lambda n: found_clips[n]['path'])
    by_path = {r['path']: r['id'] for r in clips}
    rows = {n: show_row(s, by_path) for n, s in found_shows.items()}
    shows = merge(old_shows(load_lua(lua / 'shows.lua')), rows, lambda n: found_shows[n]['path'])
    if clips and clips[-1]['id'] > 4095 or shows and shows[-1]['id'] > 4095: sys.exit('realm_tables: ids past 4095')
    assets, sockets = [], []
    for r in shows:
        for k in r['keys']:
            for a in (k['asset'], k['att']):
                if a and a not in assets: assets.append(a)
            for x in (k['sock'], k['sock2'], *k['more']):
                if x and x not in sockets: sockets.append(x)
    clips_lua, shows_lua = write_lua(clips, shows, assets, sockets)
    clips_h, shows_h = write_headers(clips, shows, assets, sockets)
    for rel, body in ((f'{LUA_DIR}/clips.lua', clips_lua), (f'{LUA_DIR}/shows.lua', shows_lua),
                      (f'{NATIVE_DIR}/clips_table.h', clips_h), (f'{NATIVE_DIR}/shows_table.h', shows_h)):
        (root / rel).parent.mkdir(parents=True, exist_ok=True)
        (root / rel).write_text(body)
    keys = [k for r in shows for k in r['keys']]
    print(f'realm_tables: {len(clips)} clips, {len(shows)} shows, '
          + ', '.join(f'{sum(k["kind"] == kind for k in keys)} {kind}' for kind in ('sound', 'niagara', 'trail'))
          + f' keys in {sum(bool(r["keys"]) for r in shows)} shows, {len(assets)} asset paths, {len(sockets)} sockets')


# lua5.4 loads the roster and prints each row's drawing fields as JSON (paths are plain ASCII).
LOOKS_DUMP = r"""
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
""" + DUMP.replace("io.write(j(dofile(arg[1])))", "") + r"""
local R=require('characters.roster')
local out={}
for _,id in ipairs(R.list) do
    local r=R.get(id)
    local h=r.hair or {}
    out[#out+1]={look=r.look,body=r.body,face=r.face,hair=h.mesh,hair_anim=h.anim,physics=r.physics,
        materials=r.materials,resize=r.resize==true,hide_face=r.hide_face==true,hide_hair=r.hide_hair==true,
        rotation=h.rotation,location=h.location}
end
io.write(j(out))
"""
LOOK_FIELDS = ('body', 'face', 'hair', 'hair_anim', 'physics', 'materials', 'resize', 'hide_face', 'hide_hair',
               'rotation', 'location')


def lua_value(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return str(int(v)) if float(v).is_integer() else repr(float(v))
    if isinstance(v, str): return lua_str(v)
    if isinstance(v, list): return '{' + ','.join(lua_value(x) for x in v) + '}'
    return '{' + ','.join(f'{k}={lua_value(v[k])}' for k in sorted(v)) + '}'


def looks(args):
    done = subprocess.run(['lua5.4', '-'], input=LOOKS_DUMP, cwd=ROOT, capture_output=True, text=True)
    if done.returncode: sys.exit(f'realm_tables: the roster did not load: {done.stderr}')
    rows = sorted(json.loads(done.stdout), key=lambda r: r['look'])
    looks_seen = [r['look'] for r in rows]
    if len(set(looks_seen)) != len(looks_seen): sys.exit('realm_tables: two roster rows share a look')
    head = ''.join(f'-- {h}\n' for h in HEAD[:3])
    body = [head, '-- Written by tools/realm_tables.py looks from characters/roster.lua. Do not edit by hand.\n',
            "-- online.mmo's copy of the roster's drawing fields, keyed by look (DESIGN 10.2).\n", 'return {\n']
    for r in rows:
        fields = ','.join(f'{k}={lua_value(r[k])}' for k in LOOK_FIELDS if r.get(k) is not None)
        body.append(f'[{r["look"]}]={{{fields}}},\n')
    body.append('}\n')
    out = Path(args.root) / LUA_DIR / 'looks.lua'
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(''.join(body))
    print(f'realm_tables: {len(rows)} looks')


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = parser.add_subparsers(dest='command', required=True)
    t = sub.add_parser('tables', help='clip and show tables from an eve-extract listing')
    t.add_argument('--listing', required=True)
    t.add_argument('--extra', action='append', default=[], help='one more folder of clips or shows')
    t.add_argument('--skip', action='append', default=[], help='a folder or package left out')
    t.add_argument('--root', default=str(ROOT), help='where the tables are read and written (the repository)')
    k = sub.add_parser('looks', help="looks.lua from characters/roster.lua")
    k.add_argument('--root', default=str(ROOT), help='where looks.lua is written (the repository)')
    args = parser.parse_args()
    if args.command == 'tables': tables(args)
    if args.command == 'looks': looks(args)


if __name__ == '__main__':
    main()
