#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""No path that builds or ships the mod for other people can make the owner's local sign-in build (CMake option
SBO_AUTH_LOCAL, tools/install.py --auth-local). A text scan, case blind, for auth-local, auth_local or SBO_AUTH_LOCAL
in every file under .github/ (the release workflows), every file under tools/ (release.py, which runs install.py --zip,
and every other build or zip script) and the files at the repository's root. tools/install.py is left out: it owns the
option and refuses it with --zip, which tests/tools/install_test.py checks. It first runs on a planted tree, one bad
file and one good, so the rule cannot pass vacuously, then on this repository.
Run: python3 tests/tools/auth_local_scan_test.py"""
import re
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OPTION = re.compile(rb'auth[-_]local', re.IGNORECASE)
OWNER = 'tools/install.py'
NL = b'\n'


def scan(root):
    """Every release path that names the option, as '<file>:<line>'."""
    paths = [p for p in root.iterdir() if p.is_file()]
    for folder in ('.github', 'tools'):
        if (root / folder).is_dir():
            paths += sorted(p for p in (root / folder).rglob('*') if p.is_file() and '__pycache__' not in p.parts)
    out = []
    for path in paths:
        rel = path.relative_to(root).as_posix()
        if rel == OWNER:
            continue
        data = path.read_bytes()
        out += [f'{rel}:{data.count(NL, 0, m.start()) + 1}' for m in OPTION.finditer(data)]
    return out


with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    (tmp / '.github/workflows').mkdir(parents=True)
    (tmp / 'tools').mkdir()
    (tmp / '.github/workflows/build.yml').write_text('run: |\n  python3 tools/install.py --zip --auth-local\n')
    (tmp / 'tools/release.py').write_text("run([sys.executable, 'tools/install.py', '--zip'])\n")
    (tmp / OWNER).write_text("parser.add_argument('--auth-local')\n")
    (tmp / 'build.sh').write_text('cmake -S native -B build/w -DSBO_AUTH_LOCAL=ON\n')
    assert scan(tmp) == ['build.sh:1', '.github/workflows/build.yml:2'], scan(tmp)

assert scan(ROOT) == [], scan(ROOT)
print('auth_local_scan_test: ok')
