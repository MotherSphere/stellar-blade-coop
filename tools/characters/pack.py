# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# pack.py - packs the cooked /Game/Art/Character/SBO/ folder into the IO Store container zSBO_Characters_P (.utoc,
# .ucas and the small .pak) with retoc. Nothing outside that folder goes in.
#
#   python3 -I pack.py --cooked <project>/Saved/Cooked/LinuxNoEditor --retoc <retoc binary> --work <folder> --out <folder>
#
# Run retoc from its own folder (it loads the game's Oodle from there). The stage is a new folder under --work, removed
# once the pack passes. The three old files in --out are deleted first, so a failed run leaves none behind. The
# script checks that retoc lists only SB/Content/Art/Character/SBO/ paths and that retoc verify passes. This mode
# writes nothing in the game folder.
#
#   python3 -I pack.py --install --out <folder> [--game <Stellar Blade folder>]
#
# copies the three files of --out into SB/Content/Paks/~mods and checks each copy's sha256. It refuses while a
# SB-Win64 process runs. tools/install.py --pak copies only the hall lobby pak, so this pak goes in here.
import hashlib, os, sys, shutil, subprocess, tempfile

NAME = 'zSBO_Characters_P'
REL = os.path.join('SB', 'Content', 'Art', 'Character', 'SBO')
GAME = '/mnt/Jeux/SteamLibrary/steamapps/common/StellarBlade'

def running_game():
    for pid in filter(str.isdigit, os.listdir('/proc')):
        try:
            with open('/proc/%s/comm' % pid) as f:
                if f.read().startswith('SB-Win64'): return True
        except OSError: pass
    return False

def sha256(path):
    with open(path, 'rb') as f: return hashlib.sha256(f.read()).hexdigest()

def install(out, game):
    mods = os.path.join(game, 'SB', 'Content', 'Paks', '~mods')
    if not os.path.isdir(os.path.dirname(mods)): sys.exit('No Paks folder at ' + os.path.dirname(mods))
    files = [os.path.join(out, NAME + '.' + ext) for ext in ('pak', 'ucas', 'utoc')]
    if missing := [p for p in files if not os.path.isfile(p)]: sys.exit('missing ' + ', '.join(missing))
    if running_game(): sys.exit('Close Stellar Blade first: its paks must not change under it.')
    os.makedirs(mods, exist_ok=True)
    for p in files:
        dest = os.path.join(mods, os.path.basename(p))
        shutil.copyfile(p, dest)
        if sha256(dest) != sha256(p): sys.exit(dest + ' does not hash like ' + p)
        print('installed', dest, sha256(dest))

def main(a):
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    if '--install' in a:
        return install(arg('--out'), arg('--game') if '--game' in a else GAME)
    cooked, retoc, work, out = arg('--cooked'), arg('--retoc'), arg('--work'), arg('--out')
    src = os.path.join(cooked, REL)
    if not os.path.isdir(src): sys.exit('nothing cooked at ' + src)
    os.makedirs(work, exist_ok=True); os.makedirs(out, exist_ok=True)
    for ext in ('utoc', 'ucas', 'pak'):
        if os.path.exists(p := os.path.join(out, NAME + '.' + ext)): os.remove(p)
    stage = tempfile.mkdtemp(prefix='stage-', dir=work)
    shutil.copytree(src, os.path.join(stage, REL))
    files = sorted(os.path.relpath(os.path.join(r, f), stage) for r, _, fs in os.walk(stage) for f in fs)
    print('staged', len(files), 'files in', stage)
    utoc = os.path.join(out, NAME + '.utoc')
    def retoc_run(*args):
        r = subprocess.run([retoc, *args], cwd=os.path.dirname(retoc), capture_output=True, text=True)
        if r.returncode: sys.exit('retoc %s failed:\n%s%s' % (args[0], r.stdout, r.stderr))
        return r.stdout + r.stderr
    retoc_run('to-zen', '--version', 'UE4_26', stage, utoc)
    for ext in ('utoc', 'ucas', 'pak'):
        p = os.path.join(out, NAME + '.' + ext)
        if not os.path.exists(p): sys.exit('retoc wrote no ' + p)
        print(p, os.path.getsize(p))
    print(retoc_run('info', utoc))
    listing = retoc_run('list', '--path', '--size', '--package', utoc)
    print(listing)
    paths = [w for line in listing.splitlines() for w in line.split() if '/' in w]
    outside = [p for p in paths if not p.lstrip('./').replace('../', '').startswith(REL.replace(os.sep, '/') + '/')]
    if not paths or outside: sys.exit('paths outside %s: %s' % (REL, outside or 'none listed'))
    print(retoc_run('verify', utoc))
    shutil.rmtree(stage)
    print('PACK OK', utoc)

if __name__ == '__main__':
    main(sys.argv[1:])
