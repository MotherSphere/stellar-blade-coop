# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# posetest.py - Blender 5.x, background. Drives a mesh rebuilt by blender/rebind.py and EVE's worn body with the same
# poses, the way Unreal 4.26 drives a mesh on EVE's skeleton. It compares how their skin stretches. EVE's side is her
# worn body and her face, as the character's side is the rebuilt body and face.
#
#   blender -b --factory-startup --python-exit-code 1 -P posetest.py -- --build <rebind.py out folder>
#     --eve-skeleton <CH_P_EVE_01_Skeleton.json> --eve-body <CH_P_EVE_08.glb> --eve-face <CH_P_EVE_Face_Jali3.glb>
#     --out <table.txt>
#
# Bone transforms per pose (AnimCompressionTypes.cpp 800-818 and FAnimationRuntime::RetargetBoneTransform):
# rotation = the ref rotation (CH_P_EVE_08's mesh ref, else the skeleton's) turned by the pose; translation = the
# clip's, taken equal to the skeleton's ref translation (not read from clips), scaled to the worn mesh's ref length for
# the slots characters/size.lua sets to AnimationScaled (bonetree.py), the skeleton's for mode Animation, the mesh's for
# mode Skeleton, shifted by mesh minus skeleton for AnimationRelative. No pose turns a twist bone or Ab-NeckSub.
# Skin = linear blend of pose x inverse mesh ref. Measures, per pose and body region (the dominant bone's limb): edge
# length change of the character's skin and of EVE's (max and p95, %), joint errors (a weighted bone against the place
# its parent's skin carries it), the neck seam (change of distance between each face border vertex over the body and
# its nearest body vertex at rest; that vertex gave the face vertex its weights, so this mostly checks the copy) and
# the split-vertex gap (vertices at one spot in the bind, as UV and normal splits leave them, drawn apart by the pose).
# Pass: the character's max and p95 within EVE's plus 10 points in every region both have, joint errors below 0.1 cm,
# neck seam and split-vertex gap below 0.05 cm. Exit 1 on a fail.
import bpy, sys, os, json, struct, collections
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bonetree

A = sys.argv[sys.argv.index('--') + 1:]
def arg(k):
    if k not in A: sys.exit('missing ' + k)
    return A[A.index(k) + 1]
LIMIT_PTS, JOINT_CM, SEAM_CM = 10.0, 0.1, 0.05

def read_glb(path):
    b = open(path, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]
    return json.loads(b[20:20 + n]), b, 20 + n + 8
def accessor(g, i):
    j, b, base = g; a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    comps = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    dt = np.dtype({5126: '<f4', 5121: 'u1', 5123: '<u2', 5125: '<u4'}[a['componentType']])
    stride = bv.get('byteStride') or comps * dt.itemsize
    return np.ndarray((a['count'], comps), dt, b, base + bv.get('byteOffset', 0) + a.get('byteOffset', 0), (stride, dt.itemsize))
def qmat(x, y, z, w):
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def axis_angle(a, deg):
    a = a / np.linalg.norm(a); t = np.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K
def swing(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); s = np.linalg.norm(v)
    return np.eye(3) if s < 1e-9 else axis_angle(v, np.degrees(np.arctan2(s, a @ b)))
def unit(v): return v / np.linalg.norm(v)

# ---- EVE's skeleton: names, parents, ref pose, retargeting per slot ----
skel = json.load(open(arg('--eve-skeleton')))
sk = [e for e in skel if e.get('Type') == 'Skeleton'][0]; ref = sk['ReferenceSkeleton']
EN = [b['Name'] for b in ref['FinalRefBoneInfo']]; EP = [b['ParentIndex'] for b in ref['FinalRefBoneInfo']]
EI = {n: i for i, n in enumerate(EN)}; PAR = {n: EN[p] if p >= 0 else None for n, p in zip(EN, EP)}
def sk_local(n):
    p = ref['FinalRefBonePose'][EI[n]]; r, t, s = p['Rotation'], p['Translation'], p['Scale3D']
    return np.array([t['X'], t['Y'], t['Z']]), (r['X'], r['Y'], r['Z'], r['W']), np.array([s['X'], s['Y'], s['Z']])
_, scaled, other = bonetree.slots(skel)
SCALED = {EN[i - 1] for i in scaled}; SKMODE = {EN[i - 1] for i in other.get(1, [])}; RELMODE = {EN[i - 1] for i in other.get(3, [])}

def glb_mesh(path):
    """EVE's worn body: mesh ref locals, vertices (UE cm), weights (4 slots), edges."""
    g = read_glb(path); j = g[0]; nodes = j['nodes']; joints = j['skins'][0]['joints']; js = set(joints)
    par = {c: i for i, nd in enumerate(nodes) for c in nd.get('children', [])}; loc = {}
    for k in joints:
        nd = nodes[k]; q = nd.get('rotation', [0, 0, 0, 1]); t = nd.get('translation', [0, 0, 0]); s = nd.get('scale', [1, 1, 1])
        loc[nd['name']] = (nodes[par[k]]['name'] if par.get(k) in js else None,
                           (np.array([t[0], t[2], t[1]]) * 100.0, (q[0], q[2], q[1], -q[3]), np.array([s[0], s[2], s[1]])))
    prims = j['meshes'][0]['primitives']; names = [nodes[k]['name'] for k in joints]
    cat = lambda at: np.concatenate([accessor(g, p['attributes'][at]) for p in prims])
    p = cat('POSITION').astype(float); co = np.stack([p[:, 0], p[:, 2], p[:, 1]], 1) * 100.0
    jo = cat('JOINTS_0').astype(int); w = cat('WEIGHTS_0').astype(float)
    wa = j['accessors'][prims[0]['attributes']['WEIGHTS_0']]
    if wa.get('normalized'): w /= 255.0 if wa['componentType'] == 5121 else 65535.0
    tris, off = [], 0
    for pr in prims:
        tris.append(accessor(g, pr['indices']).reshape(-1, 3).astype(int) + off); off += j['accessors'][pr['attributes']['POSITION']]['count']
    tris = np.concatenate(tris)
    ed = np.unique(np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), axis=1), axis=0)
    bones = list(loc); bi = {n: i for i, n in enumerate(bones)}
    return {'name': 'EVE CH_P_EVE_08', 'loc': loc, 'co': co, 'idx': np.vectorize(lambda a: bi[names[a]])(jo), 'w': w,
            'bones': bones, 'edges': ed, 'border': None}
E08 = glb_mesh(arg('--eve-body')); EFACE = glb_mesh(arg('--eve-face'))
def base_rot(n):
    """The ref rotation the pose turns: CH_P_EVE_08's mesh ref when it has the bone under the same parent, else the skeleton's."""
    if n in E08['loc'] and E08['loc'][n][0] == PAR[n]: return E08['loc'][n][1][1], E08['loc'][n][1][2]
    _, q, s = sk_local(n); return q, s

# ---- the rebuilt character, from rebind.py's blend and manifest ----
build = arg('--build'); man = json.load(open(os.path.join(build, 'manifest.json')))
bpy.ops.wm.open_mainfile(filepath=os.path.join(build, 'rebind.blend'))
C3 = np.diag([1.0, -1.0, 1.0])
kloc = {b['name']: (b['parent'], (np.array(b['t']), tuple(b['q']), np.array(b['s']))) for b in man['bones']}
def blend_mesh(part):
    ob = bpy.data.objects[man['parts'][part]['asset']]; me = ob.data; nv = len(me.vertices)
    co = np.zeros(nv * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3) @ C3 * 100.0
    gn = [g.name for g in ob.vertex_groups]; idx = np.zeros((nv, 4), int); w = np.zeros((nv, 4))
    for v in me.vertices:
        for s, g in enumerate(sorted(v.groups, key=lambda g: -g.weight)[:4]): idx[v.index, s] = g.group; w[v.index, s] = g.weight
    ed = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', ed); ed = ed.reshape(-1, 2)
    le = np.zeros(len(me.loops), int); me.loops.foreach_get('edge_index', le); uses = np.bincount(le, minlength=len(me.edges))
    border = np.unique(ed[uses == 1].ravel())
    bones = list(kloc); bi = {n: i for i, n in enumerate(bones)}
    return {'name': f'{man["character"]} {part}', 'loc': kloc, 'co': co, 'idx': np.vectorize(lambda a: bi[gn[a]])(idx), 'w': w,
            'bones': bones, 'edges': ed, 'border': border}
KBODY, KFACE = blend_mesh('body'), blend_mesh('face')

# ---- poses: local turns computed on EVE's ref, the same for both meshes ----
def world(loc, local_fn):
    W = {}
    def f(n):
        if n not in W:
            pn = loc[n][0]; W[n] = (f(pn) if pn else np.eye(4)) @ local_fn(n)
        return W[n]
    for n in loc: f(n)
    return W
def ref_local(m):
    def fn(n):
        t, q, s = m['loc'][n][1]; M = np.eye(4); M[:3, :3] = qmat(*q) @ np.diag(s); M[:3, 3] = t; return M
    return fn
def anim_local(m, D):
    """Unreal's local transform of bone n on mesh m, with the pose turns D."""
    def fn(n):
        t_m = m['loc'][n][1][0]; tS = sk_local(n)[0]; q, s = base_rot(n)
        if n in SCALED and np.linalg.norm(tS) > 1e-4: t = tS * np.linalg.norm(t_m) / np.linalg.norm(tS)
        elif n in RELMODE or n in SKMODE: t = t_m   # Relative: clip + mesh - skeleton; Skeleton: the mesh's (RetargetBoneTransform)
        else: t = tS                      # Animation and zero-length slots keep the authored translation
        M = np.eye(4); M[:3, :3] = qmat(*q) @ D.get(n, np.eye(3)) @ np.diag(s); M[:3, 3] = t; return M
    return fn
ER = world(E08['loc'], ref_local(E08))
P = lambda n: ER[n][:3, 3]
UP = unit(P('Bip001-Head') - P('Bip001-Pelvis')); LAT = unit(P('Bip001-L-UpperArm') - P('Bip001-R-UpperArm'))
LAT = unit(LAT - (LAT @ UP) * UP); FWD = np.cross(UP, LAT)
if (P('Bip001-L-Toe0') - P('Bip001-L-Foot')) @ FWD < 0: FWD = -FWD
DOWN = -UP
def tilt(a, b, deg): return np.cos(np.radians(deg)) * a + np.sin(np.radians(deg)) * b
CHILD = {'UpperArm': 'Forearm', 'Forearm': 'Hand', 'Hand': 'Finger2', 'Thigh': 'Calf', 'Calf': 'Foot', 'Foot': 'Toe0'}
def S(side, b): return f'Bip001-{side}-{b}'
def sd(side): return 1.0 if side == 'L' else -1.0
POSES = {
    'rest': [],
    'arms raised overhead': [('aim', S(x, 'UpperArm'), lambda x=x: tilt(UP, sd(x) * LAT, 15)) for x in 'LR'],
    'arm forward 90, elbow bent': [op for x in 'LR' for op in (('aim', S(x, 'UpperArm'), lambda: FWD),
                                                             ('aim', S(x, 'Forearm'), lambda: tilt(FWD, UP, 145)))],
    'wrist bent 60': [('turn', S(x, 'Hand'), lambda x=x: np.cross(DIR(S(x, 'Forearm')), FWD), 60) for x in 'LR'],
    'deep crouch': [op for x in 'LR' for op in (('aim', S(x, 'Thigh'), lambda x=x: unit(tilt(DOWN, FWD, 110) + 0.25 * sd(x) * LAT)),
                                                ('aim', S(x, 'Calf'), lambda: tilt(DOWN, -FWD, 20)),
                                                ('aim', S(x, 'Foot'), lambda x=x: REFDIR(S(x, 'Foot'))))],
    'running stride': [('aim', S('L', 'Thigh'), lambda: tilt(DOWN, FWD, 60)), ('aim', S('L', 'Calf'), lambda: tilt(DOWN, -FWD, 40)),
                       ('aim', S('R', 'Thigh'), lambda: tilt(DOWN, -FWD, 30)), ('aim', S('R', 'Calf'), lambda: tilt(DOWN, -FWD, 130))],
    'torso twist 45': [('turn', b, lambda: UP, 15) for b in ('Bip001-Spine', 'Bip001-Spine1', 'Bip001-Spine2')],
    'head turn 60': [('turn', 'Bip001-Neck', lambda: UP, 30), ('turn', 'Bip001-Head', lambda: UP, 30)],
}
def child_of(n): return n.rsplit('-', 1)[0] + '-' + CHILD[n.rsplit('-', 1)[1]]
CUR = {}
def DIR(n): return unit(CUR[child_of(n)][:3, 3] - CUR[n][:3, 3])
def REFDIR(n): return unit(ER[child_of(n)][:3, 3] - ER[n][:3, 3])
def build_pose(ops):
    D = {}
    for op in ops:
        CUR.clear(); CUR.update(world(E08['loc'], anim_local(E08, D)))
        n = op[1]; G = CUR[PAR[n]][:3, :3] @ qmat(*base_rot(n)[0]); G = G / np.linalg.norm(G, axis=0)
        Q = swing(DIR(n), op[2]()) if op[0] == 'aim' else axis_angle(op[2](), op[3])
        D[n] = G.T @ Q @ G @ D.get(n, np.eye(3))
    return D

# ---- skin, measures ----
def skin(m, D):
    Wp, Wr = world(m['loc'], anim_local(m, D)), world(m['loc'], ref_local(m))
    Sk = np.array([(Wp[n] @ np.linalg.inv(Wr[n]))[:3] for n in m['bones']])
    v = np.concatenate([m['co'], np.ones((len(m['co']), 1))], 1)
    out = np.zeros_like(m['co'])
    for s in range(4): out += m['w'][:, s, None] * np.einsum('vij,vj->vi', Sk[m['idx'][:, s]], v)
    return out, Wp, Wr
ROOTS = {'Bip001-Neck': 'neck', 'Ab-NeckSub': 'neck', 'Bip001-Head': 'head', 'Bip001-Spine': 'torso', 'Bip001-Pelvis': 'hips'}
for x in 'LR': ROOTS.update({S(x, 'Clavicle'): x + ' arm', S(x, 'Hand'): x + ' hand', S(x, 'Thigh'): x + ' leg', S(x, 'Foot'): x + ' foot'})
def region(n):
    while n and n not in ROOTS: n = PAR.get(n)
    return ROOTS.get(n, 'root')
def regions(m):
    rb = np.array([region(n) for n in m['bones']]); return rb[m['idx'][np.arange(len(m['co'])), m['w'].argmax(1)]]
def stretch(m, rest, posed, reg):
    e = m['edges']; l0 = np.linalg.norm(rest[e[:, 0]] - rest[e[:, 1]], axis=1); l1 = np.linalg.norm(posed[e[:, 0]] - posed[e[:, 1]], axis=1)
    ok = l0 > 1e-3; return reg[e[ok, 0]], np.abs(l1[ok] / l0[ok] - 1) * 100
def joint_errors(m, Wp, Wr):
    used = {m['bones'][i] for i in np.unique(m['idx'][m['w'] > 0])}; out = {}
    for n in used:
        pn = m['loc'][n][0]
        if pn is None: continue
        carried = (Wp[pn] @ np.linalg.inv(Wr[pn]) @ Wr[n])[:3, 3]
        out[n] = float(np.linalg.norm(Wp[n][:3, 3] - carried))
    return out

# face border vertices over the body's neck, each with its nearest body vertex at rest
fb = KFACE['border']; fco = KFACE['co'][fb]; bco = KBODY['co']
near = np.array([np.linalg.norm(bco - p, axis=1).argmin() for p in fco]); dist = np.linalg.norm(bco[near] - fco, axis=1)
SEAM = (fb[dist < 2.0], near[dist < 2.0])
def spots(m):
    """Pairs of vertices at one spot (within 0.001 cm) in the bind: the first of the spot with each other one."""
    g = collections.defaultdict(list)
    for i, k in enumerate(map(tuple, np.round(m['co'] / 0.001).astype(np.int64))): g[k].append(i)
    return np.array([(v[0], j) for v in g.values() for j in v[1:]], int).reshape(-1, 2)
SPOTS = {'body': spots(KBODY), 'face': spots(KFACE)}
REG = {'E': regions(E08), 'EF': regions(EFACE), 'B': regions(KBODY), 'F': regions(KFACE)}
lines, fails = [], []
def out(s=''): print(s); lines.append(s)
out(f'posetest {man["character"]} rest={man.get("rest", "kaya")} build={build}')
out(f'pass: {man["character"]} max and p95 <= EVE + {LIMIT_PTS:g} points per region, joint error < {JOINT_CM} cm, neck seam < {SEAM_CM} cm')
out(f'neck seam pairs: {len(SEAM[0])} face border vertices within 2 cm of the body')
for pose, ops in POSES.items():
    D = build_pose(ops)
    ep, eWp, eWr = skin(E08, D); bp, bWp, bWr = skin(KBODY, D); fp, fWp, fWr = skin(KFACE, D)
    efp, _, _ = skin(EFACE, D)
    er1, es1 = stretch(E08, E08['co'], ep, REG['E']); er2, es2 = stretch(EFACE, EFACE['co'], efp, REG['EF'])
    er, es = np.concatenate([er1, er2]), np.concatenate([es1, es2])
    kr1, ks1 = stretch(KBODY, KBODY['co'], bp, REG['B']); kr2, ks2 = stretch(KFACE, KFACE['co'], fp, REG['F'])
    kr, ks = np.concatenate([kr1, kr2]), np.concatenate([ks1, ks2])
    out(f'\n== {pose}')
    out(f'  {"region":8s} {"char max":>9s} {"char p95":>9s} {"EVE max":>9s} {"EVE p95":>9s}  verdict')
    for r in sorted(set(kr) | set(er)):
        k, e = ks[kr == r], es[er == r]
        if len(k) == 0: continue
        if len(e) < 50:
            out(f'  {r:8s} {k.max():9.2f} {np.percentile(k, 95):9.2f} {"-":>9s} {"-":>9s}  info (EVE body has {len(e)} edges here)'); continue
        bad = k.max() > e.max() + LIMIT_PTS or np.percentile(k, 95) > np.percentile(e, 95) + LIMIT_PTS
        out(f'  {r:8s} {k.max():9.2f} {np.percentile(k, 95):9.2f} {e.max():9.2f} {np.percentile(e, 95):9.2f}  {"FAIL" if bad else "ok"}')
        if bad: fails.append(f'{pose}: {r} stretch')
    je = joint_errors(KBODY, bWp, bWr); je.update(joint_errors(KFACE, fWp, fWr)); ee = joint_errors(E08, eWp, eWr)
    jw = max(je, key=je.get); ew = max(ee, key=ee.get)
    out(f'  joint error: {man["character"]} max {je[jw]:.4f} cm on {jw}; EVE max {ee[ew]:.4f} cm on {ew}  {"FAIL" if je[jw] >= JOINT_CM else "ok"}')
    if je[jw] >= JOINT_CM: fails.append(f'{pose}: joint error {jw}')
    gap = np.abs(np.linalg.norm(fp[SEAM[0]] - bp[SEAM[1]], axis=1) - np.linalg.norm(KFACE['co'][SEAM[0]] - bco[SEAM[1]], axis=1))
    g = float(gap.max()) if len(gap) else 0.0
    out(f'  neck seam: max change {g:.4f} cm  {"FAIL" if g >= SEAM_CM else "ok"}')
    if g >= SEAM_CM: fails.append(f'{pose}: neck seam')
    for part, m, pp in (('body', KBODY, bp), ('face', KFACE, fp)):
        sp = SPOTS[part]; gp = np.linalg.norm(pp[sp[:, 0]] - pp[sp[:, 1]], axis=1) if len(sp) else np.zeros(1)
        out(f'  split-vertex gap {part}: max {gp.max():.4f} cm, {int((gp >= SEAM_CM).sum())} of {len(sp)} pairs open  '
            f'{"FAIL" if gp.max() >= SEAM_CM else "ok"}')
        if gp.max() >= SEAM_CM: fails.append(f'{pose}: {part} split-vertex gap')
out('\nPOSETEST ' + ('OK' if not fails else 'FAILED: ' + '; '.join(fails)))
open(arg('--out'), 'w').write('\n'.join(lines) + '\n')
sys.exit(1 if fails else 0)
