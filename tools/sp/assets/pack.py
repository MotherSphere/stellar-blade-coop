# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""pack.py - writes one archive with every Survival Protocol asset that SBO's online/modes/sp reads from the game
folder: SP's game-table pak, the audio pak (tools/sp/audio/build.py), SP's music and outfit paks. It also holds the
menu icons and backgrounds in ue4ss/Mods/RoguelikeMode. The repository holds none of these files.

  python -I tools/sp/assets/pack.py --out <file> --version <text> [--game <Stellar Blade folder>] [--sevenzip <7z.exe>]

The archive holds the game's own paths (SB/...), like tools/install.py's release zip: unzipped into the game folder,
every file lands where SBO reads it. It also holds SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/sbo-assets.lua, which
names the version and each file's size and sha256. Vortex's Stellar Blade extension (1.3.x) keeps only the paks of an
archive that holds a .pak, flattened into one ~mods folder, unless the archive also holds a .lua file and an SB
folder: then its UE4SS Combo installer copies every file to its own path. The .lua file keeps this archive in that
installer, so the icons and backgrounds are installed too.
The archive is 7z, LZMA2 at the highest level, solid, without file times: the same files give the same bytes. The
archive's sha256 goes into <file>.sha256. 7-Zip tests the archive and its list must be the expected files.
It reads the game folder and never writes in it. A file missing or a file of another type stops it.
Left out on purpose: survival_protocol_outfits.dekcns.json (legacy/spmenu.lua's syncOutfits writes it from the player's
unlocked outfits at each start: shipping it would overwrite them), SP's own Scripts, enabled.txt and beta.txt (SBO
runs its own copy of SP's scripts) and Announcer and Music (the audio pak plays those sounds)."""
import argparse
import hashlib
import os
import subprocess
import sys
import tempfile
from pathlib import Path

GAME = r'C:\Program Files (x86)\Steam\steamapps\common\StellarBlade'
SEVENZIP = r'C:\Program Files\7-Zip\7z.exe'
MODS = 'SB/Content/Paks/~mods'
MEDIA = 'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode'
STAMP = f'{MEDIA}/sbo-assets.lua'
PAK = ('.pak', '.ucas', '.utoc')
# (path under the game folder, file types): a path ending in / takes every file of those types under it.
ENTRIES = (
    (f'{MODS}/RoguelikeMode_P', PAK),                 # SP's game tables (waves in the arena, items, strings)
    (f'{MODS}/SurvivalProtocolAudio/zSBO_SPAudio_P', PAK),  # voice, effects, run music (audio/player.lua)
    (f'{MODS}/SurvivalProtocolMusic/SurvivalProtocolMusic_P', PAK),  # the camp jukebox's full tracks
    (f'{MODS}/SurvivalProtocolOutfits/SurvivalProtocolOutfits_P', PAK),  # SP's reward outfits
    (f'{MEDIA}/Icons/', ('.png',)),                  # menu, modifier, hazard, track and reward icons
    (f'{MEDIA}/Backgrounds/', ('.png',)),            # the menu backgrounds of each tier
)
# 7z: LZMA2 at level 9, a 256 MB dictionary, one solid block, no file times (the same files give the same bytes).
ARCHIVE = ('-t7z', '-mx=9', '-m0=LZMA2', '-md=256m', '-ms=on', '-mtm=off', '-mtc=off', '-mta=off')


def collect(game):
    """The files of ENTRIES under game, as sorted forward-slash paths. Stops on a missing file or folder, an empty
    folder or a file of another type in a folder."""
    game, found = Path(game), []
    for rel, kinds in ENTRIES:
        if rel.endswith('/'):
            folder = game / rel
            if not folder.is_dir(): sys.exit(f'Missing folder: {folder}')
            files = sorted(p for p in folder.rglob('*') if p.is_file())
            other = [p for p in files if p.suffix.lower() not in kinds]
            if other: sys.exit(f'Not a {"/".join(kinds)} file: {other[0]}')
            if not files: sys.exit(f'Empty folder: {folder}')
            found += [p.relative_to(game).as_posix() for p in files]
        else:
            for name in ([rel + kind for kind in kinds] or [rel]):
                if not (game / name).is_file(): sys.exit(f'Missing file: {game / name}')
                found.append(name)
    return sorted(found)


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''): h.update(block)
    return h.hexdigest()


def stamp(game, files, version):
    """sbo-assets.lua: the version and each file's size and sha256."""
    lines = [f'-- Survival Protocol assets for Stellar Blade Online, version {version}. Written by tools/sp/assets/pack.py.',
             f'return {{version = {version!r}, files = {{']
    for rel in files:
        path = Path(game) / rel
        lines.append(f'    [{rel!r}] = {{size = {path.stat().st_size}, sha256 = {sha256(path)!r}}},')
    return '\n'.join(lines + ['}}', ''])


def run(cmd, cwd=None):
    r = subprocess.run([str(c) for c in cmd], cwd=cwd, capture_output=True, text=True)
    if r.returncode: sys.exit(f'{Path(cmd[0]).name} failed ({r.returncode}):\n{r.stdout[-3000:]}{r.stderr[-3000:]}')
    return r.stdout


def listed(sevenzip, out, runner):
    """The file paths 7-Zip lists in the archive (folders left out), forward slashes."""
    names, path, folder = [], None, False
    for line in runner([sevenzip, 'l', '-slt', '-ba', out]).splitlines() + ['']:
        if line.startswith('Path = '): path = line[7:].replace('\\', '/')
        elif line.startswith('Folder = '): folder = line[9:].strip() == '+'
        elif not line.strip() and path is not None:
            if not folder: names.append(path)
            path, folder = None, False
    return sorted(names)


def pack(game, out, version, sevenzip=SEVENZIP, runner=run):
    files = collect(game)
    out = Path(out).resolve()
    if out.exists(): out.unlink()  # 7z a adds to an archive that exists.
    with tempfile.TemporaryDirectory() as work:
        listfile = Path(work) / 'files.txt'
        listfile.write_text('\n'.join(files) + '\n', encoding='utf-8')
        (Path(work) / STAMP).parent.mkdir(parents=True)
        (Path(work) / STAMP).write_text(stamp(game, files, version), encoding='utf-8', newline='\n')
        runner([sevenzip, 'a', *ARCHIVE, out, f'@{listfile}'], cwd=game)
        runner([sevenzip, 'a', *ARCHIVE, out, STAMP], cwd=work)
    runner([sevenzip, 't', out])
    want = sorted(files + [STAMP])
    got = listed(sevenzip, out, runner)
    if got != want: sys.exit(f'The archive does not list the expected files: {sorted(set(got) ^ set(want))[:10]}')
    digest = sha256(out)
    Path(f'{out}.sha256').write_text(f'{digest}  {out.name}\n', encoding='utf-8', newline='\n')
    return files, digest


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    parser.add_argument('--out', required=True, type=Path, help='the archive to write (.7z)')
    parser.add_argument('--game', type=Path, default=GAME, help='Stellar Blade folder (default: %(default)s)')
    parser.add_argument('--version', required=True, help='the assets version written into sbo-assets.lua')
    parser.add_argument('--sevenzip', type=Path, default=SEVENZIP, help='7z.exe (default: %(default)s)')
    args = parser.parse_args(argv)
    files, digest = pack(args.game, args.out, args.version, args.sevenzip)
    print(f'{args.out}: {len(files) + 1} files, {args.out.stat().st_size} bytes, sha256 {digest}')


if __name__ == '__main__':
    main()
