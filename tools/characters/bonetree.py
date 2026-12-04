# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# bonetree.py - writes mod/StellarCoop/Scripts/core/eve_bones.lua, the BoneTree slots core/skeleton_size.lua sets,
# from the eve-extract json of /Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton.
#
#   python3 -I bonetree.py --skeleton <json> --out <eve_bones.lua>
#
# A cooked BoneTree holds no bone names, and EVE's worn body has another bone order than her skeleton. So the slots
# come from the skeleton's own ReferenceSkeleton: Bip001 and every bone under it whose BoneTree byte is Animation,
# minus names with Hair, Skirt, Cape or Tail. The file also lists the slots of the other bytes (Skeleton and
# AnimationRelative); core/skeleton_size.lua checks them on the live skeleton before it writes anything. Slots are
# 1-based.
import json, sys

PHYSICS = ('Hair', 'Skirt', 'Cape', 'Tail')
MODES = {'Animation': 0, 'Skeleton': 1, 'AnimationScaled': 2, 'AnimationRelative': 3, 'OrientAndScale': 4}

def slots(skeleton):
    s = [e for e in skeleton if e.get('Type') == 'Skeleton'][0]
    info = s['ReferenceSkeleton']['FinalRefBoneInfo']
    tree = s['Properties']['BoneTree']
    if len(info) != len(tree): sys.exit('%d bones, %d BoneTree slots' % (len(info), len(tree)))
    mode = [MODES[n['TranslationRetargetingMode'].split('::')[-1]] for n in tree]
    under = []
    for i, b in enumerate(info):
        if b['ParentIndex'] >= i: sys.exit('bone %d has its parent after it' % i)
        under.append(b['Name'] == 'Bip001' or b['ParentIndex'] >= 0 and under[b['ParentIndex']])
    scaled = [i + 1 for i, b in enumerate(info)
              if under[i] and mode[i] == 0 and not any(w in b['Name'] for w in PHYSICS)]
    other = {m: [i + 1 for i in range(len(info)) if mode[i] == m] for m in set(mode) - {0}}
    return len(info), scaled, other

def ranges(xs):
    out, a = [], None
    for x in xs + [None]:
        if a is not None and x == b + 1: b = x; continue
        if a is not None: out.append('{%d,%d}' % (a, b))
        a = b = x
    return out

def lua(count, scaled, other):
    rows = ranges(scaled)
    lines = ['-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors',
             '-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later',
             '-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.',
             '-- Written by tools/characters/bonetree.py from CH_P_EVE_01_Skeleton of build 26123051. Do not edit by hand.',
             '-- count: BoneTree slots. scaled: {first,last} runs of 1-based slots skeleton_size.lua sets to AnimationScaled.',
             '-- modes: the slots whose byte is not Animation, by byte.',
             'return {count=%d,' % count,
             'modes={%s},' % ','.join('[%d]={%s}' % (m, ','.join(map(str, v))) for m, v in sorted(other.items())),
             'scaled={']
    for k in range(0, len(rows), 12): lines.append(','.join(rows[k:k + 12]) + ',')
    lines.append('}}')
    return '\n'.join(lines) + '\n'

def main(a):
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return a[a.index(k) + 1]
    count, scaled, other = slots(json.load(open(arg('--skeleton'))))
    open(arg('--out'), 'w').write(lua(count, scaled, other))
    print(count, 'slots,', len(scaled), 'scaled,', {m: v for m, v in other.items()})

if __name__ == '__main__':
    main(sys.argv[1:])
