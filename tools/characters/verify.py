# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# verify.py - offline checks of a zSBO_Characters_P container against the manifest rebind.py wrote. No game run, no
# write in the game folder.
#
#   python3 -I verify.py --manifest <rebind out>/manifest.json --pak <folder with zSBO_Characters_P.*>
#     --paks <game SB/Content/Paks> --eve-extract <binary> --usmap <file> --oodle <file> --retoc <binary>
#     --cooked <project>/Saved/Cooked/LinuxNoEditor --pak-index <list of the game's pak files> --work <folder>
#
# It mounts a view of the game's base containers plus ours under ~mods (symbolic links in --work), reads each mesh
# back with eve-extract (json and glb) and checks: skeleton path, bone names and parents against the manifest and
# against the game's own skeleton (read from the game's paks in the same run), each bone's local transform against
# the manifest (rotation, mirror, breast bones, character positions; for a rest=eve build, each bone placed by her
# length or the length the map's 'lengths' block sets: that length, along the game skeleton's ref translation; each
# bone of the manifest's 'lengths' at its set length), the local transform of each bone the manifest
# took from the skeleton against the game's skeleton, morph names, material slots, vertex, triangle and colour data,
# the container's package list (every path under SBO's folder, the pak holds every SBO character), package flags and
# imports. A part with its own skeleton and bones (the hair) is
# checked against those.
# Exit 1 on any failure.
import os, sys, json, struct, subprocess, tempfile, re, collections
import numpy as np

FAILS = []
def check(ok, what):
    print(('ok   ' if ok else 'FAIL ') + what)
    if not ok: FAILS.append(what)

def read_glb(path):
    b = open(path, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]
    return json.loads(b[20:20 + n]), b, 20 + n + 8
def raw(g, attr):
    j, b, base = g; out = []
    for p in j['meshes'][0]['primitives']:
        a = j['accessors'][p['attributes'][attr]]; bv = j['bufferViews'][a['bufferView']]
        comps = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        dt = np.dtype({5126: '<f4', 5121: 'u1', 5123: '<u2'}[a['componentType']])
        out.append(np.ndarray((a['count'], comps), dt, b, base + bv.get('byteOffset', 0) + a.get('byteOffset', 0),
                              (bv.get('byteStride') or comps * dt.itemsize, dt.itemsize)))
    return np.concatenate(out)
def qmat(x, y, z, w):
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def trs(t, q, s):
    M = np.eye(4); M[:3, :3] = qmat(*q) @ np.diag(s); M[:3, 3] = t; return M
def glb_bones(g):
    j = g[0]; nodes = j['nodes']; joints = j['skins'][0]['joints']; js = set(joints)
    par = {c: i for i, nd in enumerate(nodes) for c in nd.get('children', [])}
    loc = {}
    for k in joints:
        nd = nodes[k]; q = nd.get('rotation', [0, 0, 0, 1]); t = nd.get('translation', [0, 0, 0]); s = nd.get('scale', [1, 1, 1])
        loc[nd['name']] = (nodes[par[k]]['name'] if par.get(k) in js else None,
                           trs(np.array([t[0], t[2], t[1]]) * 100, (q[0], q[2], q[1], -q[3]), np.array([s[0], s[2], s[1]])))
    W = {}
    def world(n):
        if n not in W: pn, L = loc[n]; W[n] = (world(pn) if pn else np.eye(4)) @ L
        return W[n]
    for n in loc: world(n)
    return loc, W

def main(a):
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    man = json.load(open(arg('--manifest'))); pakdir = arg('--pak'); work = arg('--work'); retoc = arg('--retoc')
    os.makedirs(work, exist_ok=True)
    name = 'zSBO_Characters_P'; utoc = os.path.join(pakdir, name + '.utoc')

    # paks view: links to the base containers, ours under ~mods
    view = os.path.join(work, 'vpaks'); os.makedirs(os.path.join(view, '~mods'), exist_ok=True)
    for d in (view, os.path.join(view, '~mods')):
        for f in os.listdir(d):
            if os.path.islink(os.path.join(d, f)): os.unlink(os.path.join(d, f))
    gp = arg('--paks')
    for f in os.listdir(gp):
        if f.endswith(('.utoc', '.ucas', '.pak', '.sig')) and os.path.isfile(os.path.join(gp, f)):
            os.symlink(os.path.join(gp, f), os.path.join(view, f))
    for ext in ('utoc', 'ucas', 'pak'):
        os.symlink(os.path.join(pakdir, name + '.' + ext), os.path.join(view, '~mods', name + '.' + ext))
    check_dir = tempfile.mkdtemp(prefix='check-', dir=work)
    assets = [man['dest'].replace('/Game/', 'SB/Content/', 1) + '/' + p['asset'] for p in man['parts'].values()]
    skels = sorted({p.get('skeleton', man['skeleton']) for p in man['parts'].values()})
    base = [arg('--eve-extract'), '--paks', view, '--usmap', arg('--usmap'), '--oodle', arg('--oodle'), '--out', check_dir]
    for mode, more in (('json', [x.replace('/Game/', 'SB/Content/', 1) for x in skels]), ('export', [])):
        r = subprocess.run(base + [mode] + assets + more, capture_output=True, text=True)
        print(r.stdout.strip()[-2000:]); check(r.returncode == 0, f'eve-extract {mode} exit {r.returncode}')

    for key, part in man['parts'].items():
        sk = part.get('skeleton', man['skeleton']); bones = {b['name']: b for b in part.get('bones', man['bones'])}
        asset = part['asset']; print(f'--- {key}: {man["dest"]}/{asset}.{asset} on {sk}')
        jf = os.path.join(check_dir, 'json', asset + '.json')
        gf = os.path.join(check_dir, 'export', man['dest'].replace('/Game/', 'SB/Content/', 1).lstrip('/'), asset + '.glb')
        if not (os.path.exists(jf) and os.path.exists(gf)): check(False, f'{key}: re-extracted files missing ({jf}, {gf})'); continue
        js = json.load(open(jf)); mesh = [e for e in js if e.get('Type') == 'SkeletalMesh'][0]
        # 1 skeleton path
        sp = mesh['Properties']['Skeleton']['ObjectPath']
        check(sp.startswith(sk + '.'), f'{key} 1: skeleton {sp}')
        # 2-5 bones
        g = read_glb(gf); loc, W = glb_bones(g)
        check(set(loc) == set(bones), f'{key} 2: {len(loc)} bones, manifest {len(bones)}, missing {sorted(set(bones) - set(loc))[:5]} extra {sorted(set(loc) - set(bones))[:5]}')
        badp = [n for n, (pn, _) in loc.items() if n in bones and pn != bones[n]['parent']]
        check(not badp, f'{key} 2: parents equal the manifest parents (bad: {badp[:5]})')
        gsf = os.path.join(check_dir, 'json', sk.rsplit('/', 1)[1] + '.json')
        if not os.path.exists(gsf): check(False, f'{key} 2: the game skeleton {sk} was not read'); continue
        gs = [e for e in json.load(open(gsf)) if e.get('Type') == 'Skeleton'][0]['ReferenceSkeleton']
        GN = [b['Name'] for b in gs['FinalRefBoneInfo']]; GI = {n: i for i, n in enumerate(GN)}
        gpar = {n: GN[b['ParentIndex']] if b['ParentIndex'] >= 0 else None for n, b in zip(GN, gs['FinalRefBoneInfo'])}
        check(set(loc) <= set(GN), f'{key} 2: bone names in the game skeleton ({len(loc)} of {len(GN)}; not in it: {sorted(set(loc) - set(GN))[:5]})')
        badg = [n for n, (pn, _) in loc.items() if n in gpar and pn != gpar[n]]
        check(not badg, f'{key} 2: parents equal the game skeleton parents (bad: {badg[:5]})')
        worst_g = (0, '')
        for n, (pn, L) in loc.items():
            if n in GI and bones.get(n, {}).get('source') == 'skeleton':
                gp = gs['FinalRefBonePose'][GI[n]]; r, sc = gp['Rotation'], gp['Scale3D']
                G = qmat(r['X'], r['Y'], r['Z'], r['W']) @ np.diag([sc['X'], sc['Y'], sc['Z']])
                if np.abs(L[:3, :3] - G).max() > worst_g[0]: worst_g = (np.abs(L[:3, :3] - G).max(), n)
        nsk = sum(1 for n in loc if bones.get(n, {}).get('source') == 'skeleton')
        check(worst_g[0] < 1e-3, f'{key} 3: local rotation and scale of the {nsk} bones taken from the skeleton vs the game skeleton, worst {worst_g[0]:.5f} on {worst_g[1]}')
        worst_r, worst_t, worst_k, worst_s, worst_l, worst_d = (0, ''), (0, ''), (0, ''), (0, ''), (0, ''), (0, '')
        for n, (pn, L) in loc.items():
            if n not in bones: continue
            b = bones[n]; E = trs(np.array(b['t']), b['q'], np.array(b['s']))
            Ls, Es = np.linalg.norm(L[:3, :3], axis=0), np.linalg.norm(E[:3, :3], axis=0)
            Lr = L[:3, :3] / Ls; Er = E[:3, :3] / Es
            dr = np.abs(Lr - Er).max(); dt = np.linalg.norm(L[:3, 3] - E[:3, 3]); ds = np.abs(Ls - Es).max()
            if dr > worst_r[0]: worst_r = (dr, n)
            if ds > worst_s[0]: worst_s = (ds, n)
            if dt > worst_t[0]: worst_t = (dt, n)
            if b['kaya'] is not None:
                dk = np.linalg.norm(W[n][:3, 3] - np.array(b['kaya']))
                if dk > worst_k[0]: worst_k = (dk, n)
            if b.get('kaya_len') is not None and n in GI:   # variant B: her length along the game skeleton's direction
                gt = gs['FinalRefBonePose'][GI[n]]['Translation']; gd = np.array([gt['X'], gt['Y'], gt['Z']])
                dl = abs(np.linalg.norm(L[:3, 3]) - b['kaya_len'])
                dd = np.abs(L[:3, 3] / max(np.linalg.norm(L[:3, 3]), 1e-9) - gd / np.linalg.norm(gd)).max()
                if dl > worst_l[0]: worst_l = (dl, n)
                if dd > worst_d[0]: worst_d = (dd, n)
        check(worst_r[0] < 1e-3, f'{key} 3: local rotation vs manifest, worst {worst_r[0]:.5f} on {worst_r[1]}')
        check(worst_s[0] < 1e-3, f'{key} 3: local scale vs manifest, worst {worst_s[0]:.5f} on {worst_s[1]}')
        mir = ['Dm-R-Breast-Point', 'Dm-R-Breast', 'Ab-R-Breast-Link', 'Ab-R-Breast']
        dets = {n: round(float(np.linalg.det(W[n][:3, :3])), 3) for n in mir if n in W}
        if any(n in bones for n in mir): check(all(d < 0 for d in dets.values()) and len(dets) == 4, f'{key} 4: mirrored world frames {dets}')
        if 'Dm-R-Breast-Point' in loc:
            s = np.linalg.norm(loc['Dm-R-Breast-Point'][1][:3, :3], axis=0) * np.sign(np.linalg.det(loc['Dm-R-Breast-Point'][1][:3, :3]))
            check(np.linalg.det(loc['Dm-R-Breast-Point'][1][:3, :3]) < 0, f'{key} 4: Dm-R-Breast-Point local determinant negative (scale {np.round(s, 3)})')
        brs = [n for n in bones if bones[n]['rule'].startswith('mode Skeleton')]
        if brs:
            bt = max(np.linalg.norm(loc[n][1][:3, 3] - np.array(bones[n]['t'])) for n in brs)
            check(bt < 0.01, f'{key} 5: the {len(brs)} breast bones keep EVE translation, worst {bt:.4f} cm')
        check(worst_t[0] < 0.01, f'{key} 5: local translation vs manifest, worst {worst_t[0]:.4f} cm on {worst_t[1]}')
        if any(b['kaya'] is not None for b in bones.values()):
            check(worst_k[0] < 0.1, f'{key} 5: mapped bones at the character position, worst {worst_k[0]:.4f} cm on {worst_k[1]}')
        nl = sum(1 for b in bones.values() if b.get('kaya_len') is not None)
        if nl:
            check(worst_l[0] < 0.1, f'{key} 5: the {nl} bones placed by her length (or the map\'s lengths) keep it, worst {worst_l[0]:.4f} cm on {worst_l[1]}')
            check(worst_d[0] < 1e-3, f'{key} 5: and point along the game skeleton, worst {worst_d[0]:.5f} on {worst_d[1]}')
        if man.get('lengths') and 'bones' not in part:   # the map's lengths block: each bone at the length it sets
            ls = man['lengths']; gone = [n for n in ls if n not in loc]
            wl = max([(abs(np.linalg.norm(loc[n][1][:3, 3]) - v), n) for n, v in ls.items() if n in loc] or [(0.0, '')])
            check(not gone and wl[0] < 0.01, f'{key} 5: the {len(ls)} bones of the map\'s lengths block at their set length, '
                  f'worst {wl[0]:.4f} cm on {wl[1]}' + (f', missing {gone}' if gone else ''))
        # 6 morphs
        morphs = [e['Name'] for e in js if e.get('Type') == 'MorphTarget']
        check(morphs == part['shape_keys'] or sorted(morphs) == sorted(part['shape_keys']), f'{key} 6: {len(morphs)} morph targets, expected {len(part["shape_keys"])}')
        # 7 materials
        sm = [(m.get('MaterialSlotName'), (m.get('Material') or {}).get('ObjectPath', '').rsplit('.', 1)[0]) for m in mesh['SkeletalMaterials']]
        check(sm == [tuple(x) for x in part['slots']], f'{key} 7: material slots {sm == [tuple(x) for x in part["slots"]]}' + ('' if sm == [tuple(x) for x in part['slots']] else f' {sm}'))
        pp = (mesh['Properties'].get('PostProcessAnimBlueprint') or {}).get('ObjectPath', '').rsplit('.', 1)[0] or None
        check(pp == part.get('post_process_anim'), f'{key} 7: post-process AnimBP {pp} (expected {part.get("post_process_anim")})')
        # 8 geometry and colours
        lod = mesh['LODModels'][0]; secs = lod['Sections']
        tris = [s.get('NumTriangles') for s in secs]; mats = [s.get('MaterialIndex') for s in secs]
        per = collections.Counter(); [per.update({m: t}) for m, t in zip(mats, tris)]
        check(len(mesh['LODModels']) == 1, f'{key} 8: {len(mesh["LODModels"])} LOD')
        check(sum(tris) == part['tris'] and [per.get(i, 0) for i in range(len(part['slots']))] == part['tris_per_slot'],
              f'{key} 8: triangles {sum(tris)} (expected {part["tris"]}), per slot {[per.get(i, 0) for i in range(len(part["slots"]))]}')
        print(f'info {key} 8: vertices {lod["NumVertices"]} (Blender {part["verts"]}; Unreal welds and splits wedges by normal and UV)')
        check(lod.get('NumTexCoords') == part['uv_sets'], f'{key} 8: UV sets {lod.get("NumTexCoords")} (expected {part["uv_sets"]})')
        sg = read_glb(part['source'])
        try: col = raw(g, 'COLOR_0')
        except KeyError: col = None
        check(col is not None, f'{key} 8: COLOR_0 present')
        if col is not None:
            key_of = lambda p: [tuple(r) for r in np.round(p * 1000).astype(np.int64)]   # glb metres -> 0.1 mm grid
            sp, scol = raw(sg, 'POSITION').astype(float), raw(sg, 'COLOR_0')
            if 'bind_positions' in part:   # variant B: the source posed onto the new joints (UE cm, glb order) -> glb
                sp = (np.load(part['bind_positions']) / 100.0)[:, [0, 2, 1]]
            if 'source_to_mesh' in part:   # glb m (X, Z, Y) -> UE cm -> this mesh's space -> glb
                M = np.array(part['source_to_mesh']); ue = sp[:, [0, 2, 1]] * 100.0
                sp = ((ue @ M[:3, :3].T + M[:3, 3]) / 100.0)[:, [0, 2, 1]]
            src = collections.defaultdict(set)
            for k, c in zip(key_of(sp), map(tuple, scol)): src[k].add(c)
            far = 0.0; miss_col = 0; npos = raw(g, 'POSITION').astype(float)
            for i, (k, c) in enumerate(zip(key_of(npos), map(tuple, col))):
                if k in src and c in src[k]: continue
                # off its 0.1 mm grid cell, or rounded into a neighbour's cell: nearest source vertex by brute force
                d = np.linalg.norm(sp - npos[i], axis=1); j = int(d.argmin()); far = max(far, d[j] * 100)
                miss_col += tuple(scol[j]) != c
            check(far < 0.01, f'{key} 8: every vertex sits on a source vertex, farthest {far:.5f} cm')
            check(miss_col == 0, f'{key} 8: every vertex keeps its source colour bytes (changed: {miss_col})')

    # 9 container listing, 10 flags, 11 imports
    r = subprocess.run([retoc, 'list', '--path', '--package', utoc], cwd=os.path.dirname(retoc), capture_output=True, text=True)
    paths = re.findall(r'(\S*SB/Content/\S+)', r.stdout)
    want = man['dest'].replace('/Game/', 'SB/Content/', 1).lstrip('/') + '/'
    # the pak holds every SBO character: each path under SBO's folder, each part of this manifest among them
    rel = [p.split('SB/Content/', 1)[1] for p in paths]; mine = {want.split('SB/Content/', 1)[1] + q['asset'] + '.uasset' for q in man['parts'].values()}
    check(r.returncode == 0 and paths and all(x.startswith('Art/Character/SBO/') for x in rel) and mine <= set(rel),
          f'9: retoc list, {len(paths)} paths, all under SB/Content/Art/Character/SBO/, this manifest\'s {len(mine)} among them')
    so = subprocess.run([retoc, 'print-script-objects', os.path.join(arg('--paks'), 'global.utoc')], cwd=os.path.dirname(retoc),
                        capture_output=True, text=True).stdout
    entries, cur = {}, None
    for line in so.splitlines():
        if not line.startswith(' '): cur = [line.rstrip(':'), None]
        elif 'global_index' in line: entries[re.search(r'Some\((\d+)\)', line)[1]] = cur
        elif 'outer_index' in line:
            m = re.search(r'Some\((\d+)\)', line); cur[1] = m[1] if m else None
    def so_path(gid):
        nm, outer = entries[gid]; return nm if outer is None else so_path(outer) + '.' + nm
    script = {so_path(x).lower() for x in entries}
    files = {l.strip().lower() for l in open(arg('--pak-index'))}
    cooked = os.path.join(arg('--cooked'), want)
    for part in man['parts'].values():
        f = os.path.join(cooked, part['asset'] + '.uasset'); b = open(f, 'rb').read(); at = [0]
        def i32():
            v = struct.unpack_from('<i', b, at[0])[0]; at[0] += 4; return v
        def fstr():
            n = i32()
            if n >= 0: s = b[at[0]:at[0] + n].rstrip(b'\0').decode('latin-1'); at[0] += n
            else: s = b[at[0]:at[0] - 2 * n].decode('utf-16-le').rstrip('\0'); at[0] += -2 * n
            return s
        assert i32() == -1641380927
        if i32() != -4: i32()
        i32(); i32(); nc = i32(); at[0] += nc * 20; i32(); fstr()
        flags = struct.unpack_from('<I', b, at[0])[0]; at[0] += 4
        ncount, noff = i32(), i32(); at[0] += 8; i32(); i32(); icount, ioff = i32(), i32()
        check(flags & 0x80000000 and not flags & 0x2000, f'10: {part["asset"]} package flags 0x{flags:08x} (cooked, tagged)')
        names = []; at[0] = noff
        for _ in range(ncount): names.append(fstr()); at[0] += 4
        imps = []
        for k in range(icount):
            _, _, cn, _, outer, on, onn = struct.unpack_from('<iiiiiii', b, ioff + 28 * k)
            imps.append((names[cn], outer, names[on] + (f'_{onn - 1}' if onn else '')))
        def ip(k):
            c, o, nm = imps[k]; return nm if o == 0 else ip(-o - 1) + '.' + nm
        miss = []
        for k, (c, o, nm) in enumerate(imps):
            p = ip(k)
            if p.startswith('/Script/'):
                if p.lower() not in script: miss.append(p)
            elif o == 0:
                low = p.lower()
                stem = ('sb/content/' + low[6:]) if low.startswith('/game/') else ('engine/content/' + low[8:]) if low.startswith('/engine/') else low
                if stem + '.uasset' not in files: miss.append(p)
        pk = sorted({ip(k) for k, (c, o, nm) in enumerate(imps) if o == 0 and not ip(k).startswith('/Script/')})
        print('   package imports:', pk)
        if part.get('post_process_anim'):
            check(part['post_process_anim'] in pk, f'11: {part["asset"]} imports its post-process AnimBP {part["post_process_anim"]}')
        check(not miss, f'11: {part["asset"]} {len(imps)} imports, missing from the game: {miss}')
    print('VERIFY', 'OK' if not FAILS else 'FAILED (%d)' % len(FAILS))
    sys.exit(1 if FAILS else 0)

if __name__ == '__main__':
    main(sys.argv[1:])
