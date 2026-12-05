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
It reads the game folder and never writes in it. A missing pak part, or a pattern that matches no file, stops it.
Only the icons and backgrounds that SBO loads go in (MEDIA_FILES). With SBO installed, SP's own menu never opens
(legacy/main.lua rlSboTitleOff): its key and pad glyphs and its shades are left out. The title video icons are left
out (the title videos are dropped from SP). So is reward_outfit_acc (the new menu shows the accessory versions in the
signature art). So are the round hz_ icons (legacy/hazards.lua shows the hzb_ plates) and the background layers
(ui/menu_view.lua loads them only when the tier's sp_menu_<tier>_1280x720.png is missing).
Also left out on purpose: survival_protocol_outfits.dekcns.json (legacy/spmenu.lua's syncOutfits writes it from the player's
unlocked outfits at each start: shipping it would overwrite them), SP's own Scripts, enabled.txt and beta.txt (SBO
runs its own copy of SP's scripts) and Announcer and Music (the audio pak plays those sounds)."""
import argparse
import fnmatch
import hashlib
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
# Each pak's three IO Store files.
PAKS = (
    f'{MODS}/RoguelikeMode_P',                                # SP's game tables (waves in the arena, items, strings)
    f'{MODS}/SurvivalProtocolAudio/zSBO_SPAudio_P',           # voice, effects, run music (audio/player.lua)
    f'{MODS}/SurvivalProtocolMusic/SurvivalProtocolMusic_P',  # the camp jukebox's full tracks
    f'{MODS}/SurvivalProtocolOutfits/SurvivalProtocolOutfits_P',  # SP's reward outfits, every version
)
# (folder under the game folder, file name patterns): the files SBO loads. Each pattern must match a file.
MEDIA_FILES = (
    (f'{MEDIA}/Icons', (
        'sp_icon_*.png',                # tier icons: ui/menu_view.lua TIER_ICONS, legacy/main.lua ICON_FILES
        'reward_mystery.png', 'reward_mystery_sil.png',  # Omega and unknown rewards (menu_view.lua)
        'reward_outfit.png', 'reward_outfit_sil.png', 'reward_outfit_omega.png', 'reward_outfit_omega_sil.png',
        'reward_outfit_sig.png', 'reward_outfit_sig_sil.png', 'reward_outfit_sig_omega.png',
        'reward_outfit_sig_omega_sil.png', 'reward_jukebox.png', 'reward_jukebox_sil.png',
        'reward_music.png', 'reward_music_sil.png',  # menu_view.lua REWARD_ICONS and art_file, with their _sil
        'track_*.png',                  # each track and its _sil (menu_view.lua art_file)
        'mod_*.png',                    # the run's modifier icons (legacy/announcer.lua)
        'hzb_*.png', 'hazard_*.png',    # hazard plates, banner and screen overlays (legacy/hazards.lua)
    )),
    (f'{MEDIA}/Backgrounds', ('*/sp_menu_*_1280x720.png',)),  # one background per tier (menu_view.lua menu_bg_file)
)
# 7z: LZMA2 at level 9, a 256 MB dictionary, 273-byte words, one thread, one solid block, no file times (the same files
# give the same bytes). On 2026-12-05 the assets packed to 219.8 MB this way: 7z LZMA 220.1, zip LZMA 221.5, 7z LZMA2 on
# several threads 227.9, zip Deflate 277.0.
ARCHIVE = ('-t7z', '-mx=9', '-m0=LZMA2:d=256m:fb=273', '-mmt=1', '-ms=on', '-mtm=off', '-mtc=off', '-mta=off')


def collect(game):
    """The files of PAKS and MEDIA_FILES under game, as sorted forward-slash paths. Stops on a missing pak part, a
    missing folder or a pattern that matches no file."""
    game, found = Path(game), set()
    for rel in PAKS:
        for name in (rel + kind for kind in PAK):
            if not (game / name).is_file(): sys.exit(f'Missing file: {game / name}')
            found.add(name)
    for rel, patterns in MEDIA_FILES:
        folder = game / rel
        if not folder.is_dir(): sys.exit(f'Missing folder: {folder}')
        files = [p.relative_to(folder).as_posix() for p in folder.rglob('*') if p.is_file()]
        for pattern in patterns:
            hits = [f for f in files if fnmatch.fnmatchcase(f, pattern)]
            if not hits: sys.exit(f'No file matches {pattern} in {folder}')
            found.update(f'{rel}/{f}' for f in hits)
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
