# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# pack.py - packs the cooked /Game/Art/Character/SBO/ folder, and nothing else, into the IO Store container
# zSBO_Characters_P (.utoc, .ucas and the small .pak) with retoc.
#
#   python3 -I pack.py --cooked <project>/Saved/Cooked/LinuxNoEditor --retoc <retoc binary> --work <folder> --out <folder>
#
# Run retoc from its own folder (it loads the game's Oodle from there). The stage is a new folder under --work. The
# script checks that retoc lists only SB/Content/Art/Character/SBO/ paths and that retoc verify passes. It does not
# install anything.
import os, sys, shutil, subprocess, tempfile

NAME = 'zSBO_Characters_P'
REL = os.path.join('SB', 'Content', 'Art', 'Character', 'SBO')

def main(a):
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    cooked, retoc, work, out = arg('--cooked'), arg('--retoc'), arg('--work'), arg('--out')
    src = os.path.join(cooked, REL)
    if not os.path.isdir(src): sys.exit('nothing cooked at ' + src)
    os.makedirs(work, exist_ok=True); os.makedirs(out, exist_ok=True)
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
    print('PACK OK', utoc)

if __name__ == '__main__':
    main(sys.argv[1:])
