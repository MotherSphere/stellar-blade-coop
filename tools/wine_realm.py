#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""Wine test of the realm wire's Windows side: builds tests/wine/realm.exe with the DLL's compiler and xwin sysroot,
then runs it under Proton's wine in the scratch WINEPREFIX of tools/wine_smoke.py. It checks glue/realm_crypt.h's
AES-GCM against SBO-Server docs/relay.md's two test vectors and glue/realm.h's UDP socket on 127.0.0.1. With
--live PORT SESSION KEY it also plays one session against an sbo-world on 127.0.0.1 that seated SESSION (8 hex
digits) with KEY (32 hex digits) over its control socket. Never touches the game folder or the game's prefix."""
import argparse
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import wine_smoke  # noqa: E402  Same toolchain, wine and scratch prefix.

ROOT, XWIN, OUT = wine_smoke.ROOT, wine_smoke.XWIN, wine_smoke.OUT


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    includes = ('crt/include', 'sdk/include/ucrt', 'sdk/include/um', 'sdk/include/shared')
    libs = ('crt/lib/x86_64', 'sdk/lib/um/x86_64', 'sdk/lib/ucrt/x86_64')
    subprocess.run(['clang-cl', '--target=x86_64-pc-windows-msvc', '/std:c++17', '/O2', '/MT', '/EHsc', '/W4', '/WX',
                    *(f'/imsvc{XWIN / d}' for d in includes), f'/I{ROOT / "native/src"}', ROOT / 'tests/wine/realm.cpp',
                    f'/Fo{OUT / "realm.obj"}', f'/Fe{OUT / "realm.exe"}', '-fuse-ld=lld',
                    '/link', *(f'/libpath:{XWIN / d}' for d in libs)], check=True)
    return OUT / 'realm.exe'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--prefix', type=Path, default=OUT / 'prefix', help='Scratch WINEPREFIX (default: %(default)s)')
    parser.add_argument('--wine', type=Path, default=wine_smoke.WINE, help='wine binary (default: %(default)s)')
    parser.add_argument('--live', nargs=3, metavar=('PORT', 'SESSION', 'KEY'))
    args = parser.parse_args()
    prefix = args.prefix.resolve()
    if 'compatdata' in prefix.parts: sys.exit(f'Refusing {prefix}: that looks like a Steam game prefix.')
    exe = build()
    env = {k: v for k, v in os.environ.items() if k not in ('DISPLAY', 'WAYLAND_DISPLAY')}
    env.update(WINEPREFIX=str(prefix), WINEDEBUG='-all', WINEDLLOVERRIDES='mscoree,mshtml=')
    if not (prefix / 'system.reg').is_file():
        prefix.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([args.wine, 'wineboot', '-i'], env=env, check=True, timeout=300,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    result = subprocess.run([args.wine, exe, *(['live', *args.live] if args.live else [])], env=env, timeout=60,
                            capture_output=True, text=True)
    print(result.stdout, end='')
    sys.exit(result.returncode)


if __name__ == '__main__':
    main()
