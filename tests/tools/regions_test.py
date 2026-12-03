# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""The weather regions in native/src/game/worldclock.h (kRegionTable) and mod/StellarCoop/Scripts/core/regions.lua
(NAMES, the dry rows) name the same regions in the same order; dry is set exactly where a storm brings no rain (the
rain weight 0, the storm weight not)."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def native(text):
    table = text[text.index('kRegionTable[kRegions] = {'):]
    table = table[:table.index('};')]
    rows = re.findall(r'\{"(\w+)", \{([\d, ]+)\}, (true|false), (true|false)\}', table)
    return [(name, [int(w) for w in weights.split(',')]) for name, weights, _, _ in rows]


def lua(text):
    names = re.search(r'Regions\.NAMES=\{\[0\]=([^}]*)\}', text).group(1)
    names = re.findall(r"'(\w+)'", names)
    dry = set(re.findall(r"region\('(\w+)',\{[^}]*\},\{[^}]*dry=true", text))
    return names, dry


def check(native_text, lua_text):
    rows = native(native_text)
    names, dry = lua(lua_text)
    assert [n for n, _ in rows] == names, ([n for n, _ in rows], names)
    want = {n for n, w in rows if w[1] == 0 and w[2] != 0}
    assert dry == want, (dry, want)


def main():
    native_text = (ROOT / 'native/src/game/worldclock.h').read_text()
    lua_text = (ROOT / 'mod/StellarCoop/Scripts/core/regions.lua').read_text()
    check(native_text, lua_text)
    # The check fails on a reorder and on a dry row moved.
    for bad in (lua_text.replace("'desert','eidos7'", "'eidos7','desert'"),
                lua_text.replace('dry=true', 'dry=false')):
        try:
            check(native_text, bad)
        except AssertionError:
            continue
        sys.exit('regions_test: a planted fault passed')
    print('regions_test ok')


if __name__ == '__main__':
    main()
