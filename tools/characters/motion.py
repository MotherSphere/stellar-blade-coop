# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# motion.py - Blender 5.x, background. Checks how a rebuilt part sits under the KawaiiPhysics nodes of the AnimBP that
# moves it: the hair rig's AnimBP for the hair, the suit's post-process AnimBP for a body with skirt chains.
#
#   blender -b --factory-startup --python-exit-code 1 -P motion.py -- --build <rebind.py out folder> --part body|hair
#     --anim <AnimBP json> --limits <folder of KawaiiLimitsData_*.json> [--ref <the game mesh of that AnimBP, glb>] [--poses] --out <table.txt>
#
# The AnimBP json and the limits are eve-extract json exports of the game's paks. For each Kawaii node whose root bone
# is in the mesh: the bones it moves (the root's subtree without ExcludeBones; the root stays on the input pose), the
# body bone the chain hangs from (the first ancestor whose name is not the chain's), the part's weight on the moved
# bones, the chain length, and at rest the distance of each moved bone to the node's capsule and sphere limits (its own
# and its LimitsDataAsset's): a bone touches a capsule at Capsule.Radius + PhysicsSettings.Radius from the capsule's
# segment, Length along the Z axis of DrivingBone x (OffsetLocation, OffsetRotation), centred on the offset. Negative =
# inside. The radius is the node's PhysicsSettings.Radius as saved (the AnimBP's blueprint may set another in game).
# Leg capsules are those driven by a Thigh, Calf or Knee bone; a moved bone touches one within 0.5 cm.
# With --ref the same table is printed for the game mesh, for comparison only.
# Opt-in --poses: the legs of each mesh also take posetest.py's walking and running strides (thighs and calves aimed the
# same way; every other bone, the chain bones too, keeps its rest local). Per node with a leg capsule: how many moved
# bones then touch a leg capsule (within 0.5 cm) and the deepest one, the place the Kawaii node pushes them out of.
# Fail: a moved bone of a node that carries the part's weight rests more than DEPTH_CM inside a limit (SB's own worst
# case on the Nier_03 hair rig: 2.5 cm). Exit 1 on a fail.
import bpy, sys, os, json, glob, struct
import numpy as np

A = sys.argv[sys.argv.index('--') + 1:]
def arg(k, default=None):
    if k not in A:
        if default is not None: return default
        sys.exit('missing ' + k)
    return A[A.index(k) + 1]
DEPTH_CM, TOUCH_CM = 2.5, 0.5
LEG = ('Thigh', 'Calf', 'Knee')

def qmat(x, y, z, w):
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def trs(t, q, s):
    M = np.eye(4); M[:3, :3] = qmat(*q) @ np.diag(s); M[:3, 3] = t; return M
def rotator(r):
    """FRotator -> 3x3 whose columns are its X, Y, Z axes (UE FRotationMatrix)."""
    p, y, ro = np.radians([r['Pitch'], r['Yaw'], r['Roll']]); SP, CP, SY, CY, SR, CR = np.sin(p), np.cos(p), np.sin(y), np.cos(y), np.sin(ro), np.cos(ro)
    return np.array([[CP * CY, CP * SY, SP], [SR * SP * CY - CR * SY, SR * SP * SY + CR * CY, -SR * CP],
                     [-(CR * SP * CY + SR * SY), CY * SR - CR * SP * SY, CR * CP]]).T
def axis_angle(a, deg):
    a = a / np.linalg.norm(a); t = np.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K
def swing(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); s = np.linalg.norm(v)
    return np.eye(3) if s < 1e-9 else axis_angle(v, np.degrees(np.arctan2(s, a @ b)))
def worlds(loc):
    W = {}
    def f(n):
        if n not in W: pn, l = loc[n]; W[n] = (f(pn) if pn else np.eye(4)) @ trs(*l)
        return W[n]
    for n in loc: f(n)
    return W

# ---- the meshes: bone parents and worlds (UE cm), per-bone weight sums ----
def read_glb(path):
    b = open(path, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]
    return json.loads(b[20:20 + n]), b, 20 + n + 8
def accessor(g, i):
    j, b, base = g; a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    comps = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    dt = np.dtype({5126: '<f4', 5121: 'u1', 5123: '<u2', 5125: '<u4'}[a['componentType']])
    stride = bv.get('byteStride') or comps * dt.itemsize
    return np.ndarray((a['count'], comps), dt, b, base + bv.get('byteOffset', 0) + a.get('byteOffset', 0), (stride, dt.itemsize))
def glb_mesh(path):
    g = read_glb(path); j = g[0]; nodes = j['nodes']; joints = j['skins'][0]['joints']; js = set(joints)
    par = {c: i for i, nd in enumerate(nodes) for c in nd.get('children', [])}; loc = {}
    for k in joints:
        nd = nodes[k]; q = nd.get('rotation', [0, 0, 0, 1]); t = nd.get('translation', [0, 0, 0]); s = nd.get('scale', [1, 1, 1])
        loc[nd['name']] = (nodes[par[k]]['name'] if par.get(k) in js else None,
                           (np.array([t[0], t[2], t[1]]) * 100.0, (q[0], q[2], q[1], -q[3]), np.array([s[0], s[2], s[1]])))
    prims = j['meshes'][0]['primitives']; names = [nodes[k]['name'] for k in joints]; ws = {n: 0.0 for n in loc}
    for at, wt in (('JOINTS_0', 'WEIGHTS_0'), ('JOINTS_1', 'WEIGHTS_1')):
        if at not in prims[0]['attributes']: continue
        jo = np.concatenate([accessor(g, p['attributes'][at]) for p in prims]).astype(int)
        w = np.concatenate([accessor(g, p['attributes'][wt]) for p in prims]).astype(float)
        wa = j['accessors'][prims[0]['attributes'][wt]]
        if wa.get('normalized'): w /= 255.0 if wa['componentType'] == 5121 else 65535.0
        acc = np.zeros(len(names))
        for k in range(jo.shape[1]): np.add.at(acc, jo[:, k], w[:, k])
        for i in np.nonzero(acc)[0]: ws[names[i]] += acc[i]
    return {'name': os.path.basename(path), 'loc': loc, 'W': worlds(loc), 'weight': ws}
def build_mesh(build, part):
    man = json.load(open(os.path.join(build, 'manifest.json'))); p = man['parts'][part]
    bones = p['bones'] if part == 'hair' else man['bones']
    loc = {b['name']: (b['parent'], (np.array(b['t']), tuple(b['q']), np.array(b['s']))) for b in bones}
    bpy.ops.wm.open_mainfile(filepath=os.path.join(build, 'rebind.blend'))
    ob = bpy.data.objects[p['asset']]; gn = [g.name for g in ob.vertex_groups]; ws = {n: 0.0 for n in loc}
    for v in ob.data.vertices:
        for g in v.groups: ws[gn[g.group]] = ws.get(gn[g.group], 0.0) + g.weight
    return {'name': p['asset'], 'loc': loc, 'W': worlds(loc), 'weight': ws}

# ---- the AnimBP's Kawaii nodes ----
P = [e for e in json.load(open(arg('--anim'))) if e['Type'].endswith('AnimBP_C') and 'Properties' in e][0]['Properties']
LDA = {os.path.basename(f)[:-5]: json.load(open(f))[0]['Properties'] for f in glob.glob(os.path.join(arg('--limits'), 'KawaiiLimitsData_*.json'))}
NODES = []
for k in P:
    if not k.startswith('AnimGraphNode_KawaiiPhysics'): continue
    v = P[k]; caps, sph = list(v['CapsuleLimits']), list(v['SphericalLimits'])
    lda = (v.get('LimitsDataAsset') or {}).get('ObjectName')
    if lda:
        n = lda.split("'")[1]
        if n not in LDA: sys.exit(f'{k} uses {n}: put KawaiiLimitsData_{n[17:]}.json in --limits')
        caps += LDA[n].get('CapsuleLimits', []); sph += LDA[n].get('SphericalLimits', [])
    use = lambda c: c['bEnable'] and c['DrivingBone']['BoneName'] != 'None'
    NODES.append({'k': k, 'root': v['RootBone']['BoneName'], 'excl': {b['BoneName'] for b in v['ExcludeBones']},
                  'R': v['PhysicsSettings']['Radius'], 'caps': [c for c in caps if use(c)], 'sph': [c for c in sph if use(c)]})

def chain(m, nd):
    kids = {}
    for n, (pn, _) in m['loc'].items(): kids.setdefault(pn, []).append(n)
    out, st = [], [nd['root']]
    while st:
        b = st.pop()
        if b in nd['excl']: continue
        out.append(b); st += kids.get(b, [])
    return out
def hung_from(m, root):
    stem = root.rstrip('0123456789').rstrip('-_')
    pn = m['loc'][root][0]
    while pn and pn.rstrip('0123456789').rstrip('-_') == stem: pn = m['loc'][pn][0]
    return pn
def depths(m, nd, p):
    """Distance of point p to each limit of node nd, minus both radii (cm): [(depth, driving bone)]."""
    out = []
    for c in nd['caps']:
        db = c['DrivingBone']['BoneName']
        if db not in m['W']: continue
        W = m['W'][db]; o = W[:3, :3] @ np.array([c['OffsetLocation'][a] for a in 'XYZ']) + W[:3, 3]
        ax = W[:3, :3] @ rotator(c['OffsetRotation'])[:, 2]; a, e = o + ax * c['Length'] / 2, o - ax * c['Length'] / 2
        t = np.clip(np.dot(p - e, a - e) / max(np.dot(a - e, a - e), 1e-9), 0, 1)
        out.append((float(np.linalg.norm(p - (e + t * (a - e))) - c['Radius'] - nd['R']), db))
    for c in nd['sph']:
        db = c['DrivingBone']['BoneName']
        if db not in m['W']: continue
        W = m['W'][db]; o = W[:3, :3] @ np.array([c['OffsetLocation'][a] for a in 'XYZ']) + W[:3, 3]
        out.append((float(np.linalg.norm(p - o) - c['Radius'] - nd['R']), db))
    return out
def table(m, gate):
    tot = sum(m['weight'].values()) or 1.0; rows, fails, mov_w, legn, legt = [], [], 0.0, 0, 0
    out(f'{m["name"]}: {len(m["loc"])} bones')
    out(f'  {"node":32s} {"root":24s} {"hangs from":20s} {"moved":>5s} {"cm":>5s} {"w%":>6s} {"worst cm":>8s} {"inside":>6s} '
        f'{"deep":>5s} {"leg touch":>9s}  verdict')
    for nd in NODES:
        if nd['root'] not in m['loc']: continue
        b = chain(m, nd); mov = b[1:]; W = m['W']
        w = sum(m['weight'].get(x, 0.0) for x in mov) / tot; mov_w += w
        L = max([np.linalg.norm(W[x][:3, 3] - W[b[0]][:3, 3]) for x in b] or [0.0])
        d = [depths(m, nd, W[x][:3, 3]) for x in mov]
        worst = min([min(x)[0] for x in d if x] or [9e9]); inside = sum(1 for x in d if x and min(x)[0] < 0)
        deep = sum(1 for x in d if x and min(x)[0] < -DEPTH_CM)
        legs = [min([dd for dd, db in x if any(s in db for s in LEG)] or [9e9]) for x in d]
        lt = sum(1 for x in legs if x < TOUCH_CM); hasleg = any(x < 9e8 for x in legs)
        if hasleg: legn += len(mov); legt += lt
        bad = gate and w > 0 and deep > 0
        if bad: fails.append(f'{nd["root"]}: {deep} moved bones more than {DEPTH_CM} cm inside a limit (worst {worst:.1f})')
        hf = hung_from(m, nd['root']) or '-'
        out(f'  {nd["k"][len("AnimGraphNode_"):]:32s} {nd["root"]:24s} {hf:20s} {len(mov):5d} {L:5.1f} {w * 100:6.2f} '
            f'{worst:8.1f} {inside:6d} {deep:5d} {(f"{lt}/{len(mov)}" if hasleg else "-"):>9s}  '
            f'{"FAIL" if bad else "ok" if w > 0 else "no weight"}'
            + ('  (moves with the legs)' if any(s in hf for s in LEG) else ''))
        for x, dd in zip(mov, d):
            if dd: v, db = min(dd); out(f'      {x:28s} {v:7.2f} cm to a limit on {db}')
    out(f'  weight on moved bones: {mov_w * 100:.1f} % of the part; moved bones by a leg capsule: {legt} of {legn} touch one')
    return fails

# ---- opt-in --poses: posetest.py's strides, leg contacts of the moved bones ----
def tilt(a, b, deg): return np.cos(np.radians(deg)) * a + np.sin(np.radians(deg)) * b
STRIDES = {'walking stride': {'L-Thigh': ('F', 25), 'L-Calf': ('B', 10), 'R-Thigh': ('B', 15), 'R-Calf': ('B', 40)},
           'running stride': {'L-Thigh': ('F', 60), 'L-Calf': ('B', 40), 'R-Thigh': ('B', 30), 'R-Calf': ('B', 130)}}
def posed(m, aims):
    """Worlds of mesh m with Bip001-<aims key> aimed at its world direction (to the next joint); the rest keeps its locals."""
    W, nxt = {}, {'Thigh': 'Calf', 'Calf': 'Foot'}
    def f(n):
        if n not in W:
            pn, l = m['loc'][n]; M = (f(pn) if pn else np.eye(4)) @ trs(*l); k = n[len('Bip001-'):]
            if n.startswith('Bip001-') and k in aims:
                c = 'Bip001-' + k[:2] + nxt[k[2:]]; M[:3, :3] = swing((M @ trs(*m['loc'][c][1]))[:3, 3] - M[:3, 3], aims[k]) @ M[:3, :3]
            W[n] = M
        return W[n]
    for n in m['loc']: f(n)
    return W
def contacts(m):
    W = m['W']; up = W['Bip001-Head'][:3, 3] - W['Bip001-Pelvis'][:3, 3]; up /= np.linalg.norm(up)
    lat = W['Bip001-L-UpperArm'][:3, 3] - W['Bip001-R-UpperArm'][:3, 3]; lat -= (lat @ up) * up; fwd = np.cross(up, lat / np.linalg.norm(lat))
    if (W['Bip001-L-Toe0'][:3, 3] - W['Bip001-L-Foot'][:3, 3]) @ fwd < 0: fwd = -fwd
    for pose, ops in STRIDES.items():
        pm = dict(m, W=posed(m, {k: tilt(-up, fwd if d == 'F' else -fwd, a) for k, (d, a) in ops.items()})); n_t = n_all = 0
        out(f'  {pose}: leg contacts of the moved bones (negative = the leg pushes the bone)')
        for nd in NODES:
            if nd['root'] not in m['loc']: continue
            mov = chain(m, nd)[1:]
            legs = [min([dd for dd, db in depths(pm, nd, pm['W'][x][:3, 3]) if any(s_ in db for s_ in LEG)] or [9e9]) for x in mov]
            if not mov or min(legs) > 8e9: continue
            t = sum(1 for x in legs if x < TOUCH_CM); n_t += t; n_all += len(mov)
            out(f'    {nd["root"]:24s} {t}/{len(mov)} touch, deepest {min(legs):6.2f} cm')
        out(f'    {pose}: {n_t} of {n_all} moved bones by a leg capsule touch one')

lines = []
def out(s=''): print(s); lines.append(s)
part = arg('--part'); man_m = build_mesh(arg('--build'), part)
out(f'motion {part} build={arg("--build")} anim={os.path.basename(arg("--anim"))}: {len(NODES)} Kawaii nodes')
out(f'fail: a moved bone of a node with weight more than {DEPTH_CM} cm inside a limit at rest; leg touch = within {TOUCH_CM} cm of a leg capsule')
POSES = '--poses' in A
if '--ref' in A:
    out(); ref_m = glb_mesh(arg('--ref')); table(ref_m, False)
    if POSES: contacts(ref_m)
out(); fails = table(man_m, True)
if POSES: contacts(man_m)
out('\nMOTION ' + ('OK' if not fails else 'FAILED: ' + '; '.join(fails)))
open(arg('--out'), 'w').write('\n'.join(lines) + '\n')
sys.exit(1 if fails else 0)
