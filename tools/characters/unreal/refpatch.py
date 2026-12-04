# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# refpatch.py - writes the manifest's local bone transforms (a part's own bones when it has them) into the
# RefSkeleton of each cooked mesh, in place.
#
#   python3 -I refpatch.py --manifest <rebind out>/manifest.json --cooked <project>/Saved/Cooked/LinuxNoEditor
#
# Unreal's importer finds the FBX bind pose invalid (the bind of EVE's mirrored bones is mirrored, their nodes are not)
# and makes one again. Some ref pose rotations then come out up to 1.6 degrees off the manifest (cause not found).
# Blender's rest pose has no scale, so 16 EVE helper bones lose theirs too. A cooked 4.26 mesh keeps no
# RefBasesInvMatrix: USkeletalMesh::Serialize skips it and PostLoad rebuilds it from the RefSkeleton
# (SkeletalMesh.cpp:1497-1500 and :2596). So the manifest's transforms written here are the bind the game skins with.
# Layout in the .uexp (ReferenceSkeleton.cpp:32, TransformVectorized.h:645): int32 count, count x (FName index, FName
# number, int32 parent), int32 count, count x (quat xyzw, translation xyz, scale xyz) as float32. The block is found by
# its bone names and parents (an FName number gives the name back its _N suffix); exactly one match is required. The file size does not change. Running it twice is safe.
import json, os, struct, sys

def names_of(uasset):
    b = open(uasset, 'rb').read(); at = [0]
    def i32():
        v = struct.unpack_from('<i', b, at[0])[0]; at[0] += 4; return v
    def fstr():
        n = i32()
        if n >= 0: s = b[at[0]:at[0] + n].rstrip(b'\0').decode('latin-1'); at[0] += n
        else: s = b[at[0]:at[0] - 2 * n].decode('utf-16-le').rstrip('\0'); at[0] += -2 * n
        return s
    if i32() != -1641380927: sys.exit(uasset + ': not a package')
    if i32() != -4: i32()
    i32(); i32(); nc = i32(); at[0] += nc * 20; i32(); fstr(); at[0] += 4
    count, off = i32(), i32(); at[0] = off; names = []
    for _ in range(count): names.append(fstr()); at[0] += 4
    return names

def patch(uasset, bones):
    names = names_of(uasset)
    uexp = uasset[:-6] + 'uexp'; x = bytearray(open(uexp, 'rb').read()); n = len(bones)
    order = [b['name'] for b in bones]
    hits = []
    key, off = struct.pack('<i', n), -1
    while (off := x.find(key, off + 1)) >= 0 and off + 8 + n * 52 <= len(x):
        recs = [struct.unpack_from('<iii', x, off + 4 + 12 * i) for i in range(n)]
        if not all(0 <= r[0] < len(names) and r[1] >= 0 and -1 <= r[2] < i for i, r in enumerate(recs)): continue
        if struct.unpack_from('<i', x, off + 4 + 12 * n)[0] != n: continue
        hits.append((off, recs))
    if len(hits) != 1: sys.exit('%s: %d RefSkeleton blocks found, 1 expected' % (uexp, len(hits)))
    off, recs = hits[0]
    # FName number: a name ending in _N (N without a leading zero) is stored as its base and N + 1 (UE 4.26 UnrealNames.cpp ParseNumber, 1756-1784)
    cooked = [names[r[0]] if r[1] == 0 else '%s_%d' % (names[r[0]], r[1] - 1) for r in recs]
    byname = {b['name']: b for b in bones}
    if set(cooked) != set(order): sys.exit('%s: bones differ from the manifest: %s' % (uexp, sorted(set(cooked) ^ set(order))[:5]))
    bad = [c for c, r in zip(cooked, recs) if (cooked[r[2]] if r[2] >= 0 else None) != byname[c]['parent']]
    if bad: sys.exit('%s: parents differ from the manifest: %s' % (uexp, bad[:5]))
    pose = off + 4 + 12 * n + 4; worst = (0.0, '')
    for i, name in enumerate(cooked):
        b = byname[name]; old = struct.unpack_from('<10f', x, pose + 40 * i)
        new = (*b['q'], *b['t'], *b['s'])
        struct.pack_into('<10f', x, pose + 40 * i, *new)
        q = min(max(abs(o - v) for o, v in zip(old[:4], new[:4])), max(abs(o + v) for o, v in zip(old[:4], new[:4])))
        d = max(q, *(abs(o - v) for o, v in zip(old[4:], new[4:])))
        if d > worst[0]: worst = (d, name)
    open(uexp, 'r+b').write(x)
    print('patched %s: %d bones at 0x%x, largest change %.4f on %s' % (uexp, n, pose, worst[0], worst[1]))

def main(a):
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    man = json.load(open(arg('--manifest')))
    folder = os.path.join(arg('--cooked'), man['dest'].replace('/Game/', 'SB/Content/', 1).lstrip('/'))
    for part in man['parts'].values():
        patch(os.path.join(folder, part['asset'] + '.uasset'), part.get('bones', man['bones']))

if __name__ == '__main__':
    main(sys.argv[1:])
