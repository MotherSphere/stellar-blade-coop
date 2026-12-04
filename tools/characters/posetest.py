# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# posetest.py - Blender 5.x, background. Drives a mesh rebuilt by blender/rebind.py and EVE's worn body with the same
# poses, the way Unreal 4.26 drives a mesh on EVE's skeleton. It compares how their skin stretches. EVE's side is her
# worn body and her face, as the character's side is the rebuilt body and face.
#
#   blender -b --factory-startup --python-exit-code 1 -P posetest.py -- --build <rebind.py out folder>
#     --eve-skeleton <CH_P_EVE_01_Skeleton.json> --eve-body <CH_P_EVE_08.glb> --eve-face <CH_P_EVE_Face_Jali3.glb>
#     --out <table.txt> [--face <glb>]
#
# --face <glb>: a game face worn as it is on Mesh_Face, for a build without a face of its own (EVE's CH_P_EVE_Face_Jali3
# on Olivia). Mesh_Face is master-posed to the body (DESIGN.md: SetMasterPoseComponent). UE 4.26 gives each of its
# bones the body's transform of the same name and a bone the body lacks its own ref local under its parent
# (UpdateRefToLocalMatricesInner, SkeletalRender.cpp 203-270); skin = that x the face's own inverse ref. Its rest is
# where it lands on the body at rest: stretch, seam and split gaps of the poses are measured from there. The rest pose
# prints how far that rest is from the face's bind (edge stretch, joint error) and how close its border comes to the body.
#
# Bone transforms per pose (AnimCompressionTypes.cpp 800-818 and FAnimationRuntime::RetargetBoneTransform):
# rotation = the ref rotation (CH_P_EVE_08's mesh ref, else the skeleton's) turned by the pose; translation = the
# clip's, taken equal to the skeleton's ref translation (not read from clips), scaled to the worn mesh's ref length for
# the slots characters/size.lua sets to AnimationScaled (bonetree.py), the skeleton's for mode Animation, the mesh's for
# mode Skeleton, shifted by mesh minus skeleton for AnimationRelative. The chain bones of a build (rebind.py 'chains',
# a skirt laid on a suit's chain) have no track in EVE's clips (Walk, proto_sprint_L, proto_Add_BasePose read): they
# keep the worn mesh's ref translation. No pose turns a twist bone or Ab-NeckSub.
# Skin = linear blend of pose x inverse mesh ref. Measures, per pose and body region (the dominant bone's limb): edge
# length change of the character's skin and of EVE's (max and p99, %), joint errors (a weighted bone against the place
# its parent's skin carries it), the neck seam (change of distance between each face border vertex over the body and
# its nearest body vertex at rest; that vertex gave the face vertex its weights, so this mostly checks the copy) and
# the split-vertex gap (vertices at one spot in the bind, as UV and normal splits leave them, drawn apart by the pose)
# and the joint volume at each knee and elbow: the mean distance from the limb's skin around the joint (within 6 cm of
# it along the bones at rest) to the posed bones, squared as an area and compared with rest. The stretch of that ring's
# edges is judged on its own, since a region's p99 hides the knee. EVE's ring leaves out her
# accessory pieces (pads and straps, rigid on one bone), so skin is compared with skin; the line also prints her loss
# with them.
# Pass: the character's p99 stretch within EVE's p99 plus 10 points in every region both have and in every knee and
# elbow ring, the character's joint
# volume loss within EVE's plus 5 points, joint errors below 0.1 cm, neck seam and split-vertex gap below 0.05 cm.
# The max column is printed for the record only. Exit 1 on a fail. A build with no face (rebind.py without --face) has
# no neck seam: the line says so and passes.
import bpy, sys, os, json, struct, collections
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bonetree

A = sys.argv[sys.argv.index('--') + 1:]
def arg(k):
    if k not in A: sys.exit('missing ' + k)
    return A[A.index(k) + 1]
LIMIT_PTS, VOLUME_PTS, JOINT_CM, SEAM_CM = 10.0, 5.0, 0.1, 0.05
MAXINF = 8   # rebind.py writes up to 8 influences per vertex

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
    eds, cnt = np.unique(np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), axis=1), axis=0, return_counts=True)
    ed = eds   # border: edges of one triangle
    bones = list(loc); bi = {n: i for i, n in enumerate(bones)}
    mats = [j['materials'][pr['material']]['name'] if 'material' in pr else '' for pr in prims]
    slot = np.repeat(np.arange(len(prims)), [j['accessors'][pr['attributes']['POSITION']]['count'] for pr in prims])
    return {'name': 'EVE CH_P_EVE_08', 'loc': loc, 'co': co, 'idx': np.vectorize(lambda a: bi[names[a]])(jo), 'w': w,
            'bones': bones, 'edges': ed, 'border': np.unique(eds[cnt == 1].ravel()), 'acc': np.array(['_Acc' in mats[k] for k in slot])}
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
CHAIN = {b['name'] for b in man['bones'] if b.get('chain')}   # rebind.py 'chains' (skirts): no track in EVE's clips
def blend_mesh(part):
    ob = bpy.data.objects[man['parts'][part]['asset']]; me = ob.data; nv = len(me.vertices)
    co = np.zeros(nv * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3) @ C3 * 100.0
    gn = [g.name for g in ob.vertex_groups]; idx = np.zeros((nv, MAXINF), int); w = np.zeros((nv, MAXINF))
    for v in me.vertices:
        for s, g in enumerate(sorted(v.groups, key=lambda g: -g.weight)[:MAXINF]): idx[v.index, s] = g.group; w[v.index, s] = g.weight
    ed = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', ed); ed = ed.reshape(-1, 2)
    le = np.zeros(len(me.loops), int); me.loops.foreach_get('edge_index', le); uses = np.bincount(le, minlength=len(me.edges))
    border = np.unique(ed[uses == 1].ravel())
    bones = list(kloc); bi = {n: i for i, n in enumerate(bones)}
    return {'name': f'{man["character"]} {part}', 'loc': kloc, 'co': co, 'idx': np.vectorize(lambda a: bi[gn[a]])(idx), 'w': w,
            'bones': bones, 'edges': ed, 'border': border}
KBODY, KFACE = blend_mesh('body'), blend_mesh('face') if 'face' in man['parts'] else None
if '--face' in A:
    if KFACE: sys.exit('--face is for a build without a face')
    KFACE = dict(glb_mesh(arg('--face')), name=f'{man["character"]} face (as it is)', master=True)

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
        elif n in CHAIN: t = t_m          # untracked: the worn mesh's ref pose (BoneContainer.cpp:64, BonePose.h:266-270)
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
    'sprint knee 120': [('aim', S('L', 'Thigh'), lambda: tilt(DOWN, FWD, 70)), ('aim', S('L', 'Calf'), lambda: tilt(DOWN, -FWD, 50)),
                        ('aim', S('R', 'Thigh'), lambda: tilt(DOWN, -FWD, 30)), ('aim', S('R', 'Calf'), lambda: tilt(DOWN, -FWD, 150))],
    'knee raise 90/90': [('aim', S('L', 'Thigh'), lambda: FWD), ('aim', S('L', 'Calf'), lambda: DOWN)],
    'walking stride': [('aim', S('L', 'Thigh'), lambda: tilt(DOWN, FWD, 25)), ('aim', S('L', 'Calf'), lambda: tilt(DOWN, -FWD, 10)),
                       ('aim', S('R', 'Thigh'), lambda: tilt(DOWN, -FWD, 15)), ('aim', S('R', 'Calf'), lambda: tilt(DOWN, -FWD, 40))],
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
def skin(m, D, bWp=None):
    Wr = world(m['loc'], ref_local(m))
    if m.get('master'):   # master-posed: the body's transform by name, else the ref local under the parent
        rl, Wp = ref_local(m), {}
        def f(n):
            if n not in Wp: pn = m['loc'][n][0]; Wp[n] = bWp[n] if n in bWp else (f(pn) if pn else np.eye(4)) @ rl(n)
            return Wp[n]
        for n in m['loc']: f(n)
    else: Wp = world(m['loc'], anim_local(m, D))
    Sk = np.array([(Wp[n] @ np.linalg.inv(Wr[n]))[:3] for n in m['bones']])
    co = m.get('bind', m['co']); v = np.concatenate([co, np.ones((len(co), 1))], 1)
    out = np.zeros_like(co)
    for s in range(m['w'].shape[1]): out += m['w'][:, s, None] * np.einsum('vij,vj->vi', Sk[m['idx'][:, s]], v)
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
bco = KBODY['co']; SEAM = (np.zeros(0, int), np.zeros(0, int)); WORN = []
if KFACE and KFACE.get('master'):   # the face's rest is where it lands on the body at rest
    _, rWp, _ = skin(KBODY, {}); wco, fWp0, fWr0 = skin(KFACE, {}, rWp)
    _, s0 = stretch(KFACE, KFACE['co'], wco, np.zeros(len(wco), int)); j0 = joint_errors(KFACE, fWp0, fWr0); jw0 = max(j0, key=j0.get)
    fb0 = KFACE['border']; d0 = np.array([np.linalg.norm(bco - wco[v], axis=1).min() for v in fb0])
    WORN = [f'face worn as it is, at rest against its bind: edge stretch p99 {np.percentile(s0, 99):.2f} % max {s0.max():.2f} %, '
            f'joint error max {j0[jw0]:.4f} cm on {jw0}; border vertices within 0.5 cm of the body {int((d0 < 0.5).sum())}, '
            f'within 2 cm {int((d0 < 2.0).sum())} of {len(fb0)}']
    KFACE['bind'], KFACE['co'] = KFACE['co'], wco
if KFACE:
    fb = KFACE['border']; fco = KFACE['co'][fb]
    near = np.array([np.linalg.norm(bco - p, axis=1).argmin() for p in fco]); dist = np.linalg.norm(bco[near] - fco, axis=1)
    SEAM = (fb[dist < 2.0], near[dist < 2.0])
def spots(m):
    """Pairs of vertices at one spot (within 0.001 cm) in the bind: the first of the spot with each other one."""
    g = collections.defaultdict(list)
    for i, k in enumerate(map(tuple, np.round(m['co'] / 0.001).astype(np.int64))): g[k].append(i)
    return np.array([(v[0], j) for v in g.values() for j in v[1:]], int).reshape(-1, 2)
SPOTS = {'body': spots(KBODY), 'face': spots(KFACE) if KFACE else None}
JOINTS = {f'{x} {j}': (S(x, a), S(x, b), S(x, c), f'{x} {r}') for x in 'LR'
          for j, a, b, c, r in (('knee', 'Thigh', 'Calf', 'Foot', 'leg'), ('elbow', 'UpperArm', 'Forearm', 'Hand', 'arm'))}
def to_bones(co, W, joint):
    """Distance of each point to the limb's bones (the segments upper joint - joint - lower joint) and the arc place of
    its nearest bone point, 0 at the joint (UE cm)."""
    a, b, c, _ = joint; U, J, L = W[a][:3, 3], W[b][:3, 3], W[c][:3, 3]; best = np.full(len(co), np.inf); arc = np.zeros(len(co))
    for P0, P1 in ((J, U), (J, L)):
        d = P1 - P0; t = np.clip((co - P0) @ d / (d @ d), 0, 1); q = np.linalg.norm(co - (P0 + t[:, None] * d), axis=1)
        k = q < best; best[k] = q[k]; arc[k] = t[k] * np.linalg.norm(d)
    return best, arc
def joint_ring(m, W, reg, joint):
    """Skin vertices of the limb around the joint at rest: nearest bone point within 6 cm of the joint, skin within 15 cm.
    EVE's accessory pieces (materials named _Acc: pads and straps) are left out, so skin is compared with skin."""
    r, arc = to_bones(m['co'], W, joint); keep = ~m['acc'] if 'acc' in m else True
    return np.nonzero((reg == joint[3]) & (arc < 6.0) & (r < 15.0) & keep)[0]
def joint_stretch(m, posed, ring):
    """Stretch (%) of the skin edges with both ends in the joint's ring (the one the volume uses). A region's p99 hides
    the knee: the knee holds a few percent of the leg's edges."""
    e = m['edges']; rest = m['co']; inr = np.zeros(len(rest), bool); inr[ring] = True; sel = inr[e[:, 0]] & inr[e[:, 1]]
    l0 = np.linalg.norm(rest[e[sel, 0]] - rest[e[sel, 1]], axis=1); l1 = np.linalg.norm(posed[e[sel, 0]] - posed[e[sel, 1]], axis=1)
    ok = l0 > 1e-3; return np.abs(l1[ok] / l0[ok] - 1) * 100 if ok.any() else np.zeros(1)
def volume_loss(m, co, W, ring, r0, joint):
    """% of the limb's cross-section area lost at the joint: 1 - (mean distance of the ring to the posed bones over the
    same at rest) squared. Flesh that the bend pushes into the bone pulls the mean down."""
    r, _ = to_bones(co[ring], W, joint); return float((1 - (r.mean() / r0) ** 2) * 100)
REG = {'E': regions(E08), 'EF': regions(EFACE), 'B': regions(KBODY), 'F': regions(KFACE) if KFACE else None}
lines, fails = [], []
REST_SEC = {}
def out(s=''): print(s); lines.append(s)
out(f'posetest {man["character"]} rest={man.get("rest", "kaya")} build={build}')
out(f'pass: {man["character"]} p99 stretch <= EVE + {LIMIT_PTS:g} points per region, joint volume loss <= EVE + {VOLUME_PTS:g} points, '
    f'joint error < {JOINT_CM} cm, neck seam and split-vertex gap < {SEAM_CM} cm')
out(f'neck seam pairs: {len(SEAM[0])} face border vertices within 2 cm of the body' if KFACE else 'neck seam: no face in this build')
for s_ in WORN: out(s_)
for pose, ops in POSES.items():
    D = build_pose(ops)
    ep, eWp, eWr = skin(E08, D); bp, bWp, bWr = skin(KBODY, D); fp, fWp, fWr = skin(KFACE, D, bWp) if KFACE else (None, None, None)
    efp, _, _ = skin(EFACE, D)
    er1, es1 = stretch(E08, E08['co'], ep, REG['E']); er2, es2 = stretch(EFACE, EFACE['co'], efp, REG['EF'])
    er, es = np.concatenate([er1, er2]), np.concatenate([es1, es2])
    kr1, ks1 = stretch(KBODY, KBODY['co'], bp, REG['B'])
    kr2, ks2 = stretch(KFACE, KFACE['co'], fp, REG['F']) if KFACE else (kr1[:0], ks1[:0])
    kr, ks = np.concatenate([kr1, kr2]), np.concatenate([ks1, ks2])
    out(f'\n== {pose}')
    out(f'  {"region":8s} {"char max":>9s} {"char p99":>9s} {"EVE max":>9s} {"EVE p99":>9s}  verdict')
    for r in sorted(set(kr) | set(er)):
        k, e = ks[kr == r], es[er == r]
        if len(k) == 0: continue
        if len(e) < 50:
            out(f'  {r:8s} {k.max():9.2f} {np.percentile(k, 99):9.2f} {"-":>9s} {"-":>9s}  info (EVE body has {len(e)} edges here)'); continue
        bad = np.percentile(k, 99) > np.percentile(e, 99) + LIMIT_PTS
        out(f'  {r:8s} {k.max():9.2f} {np.percentile(k, 99):9.2f} {e.max():9.2f} {np.percentile(e, 99):9.2f}  {"FAIL" if bad else "ok"}')
        if bad: fails.append(f'{pose}: {r} stretch')
    je = joint_errors(KBODY, bWp, bWr); je.update({f'face {n}': e for n, e in (joint_errors(KFACE, fWp, fWr) if KFACE else {}).items()}); ee = joint_errors(E08, eWp, eWr)
    jw = max(je, key=je.get); ew = max(ee, key=ee.get)
    out(f'  joint error: {man["character"]} max {je[jw]:.4f} cm on {jw}; EVE max {ee[ew]:.4f} cm on {ew}  {"FAIL" if je[jw] >= JOINT_CM else "ok"}')
    if je[jw] >= JOINT_CM: fails.append(f'{pose}: joint error {jw}')
    gap = np.abs(np.linalg.norm(fp[SEAM[0]] - bp[SEAM[1]], axis=1) - np.linalg.norm(KFACE['co'][SEAM[0]] - bco[SEAM[1]], axis=1)) if KFACE else []
    g = float(gap.max()) if len(gap) else 0.0
    out(f'  neck seam: max change {g:.4f} cm  {"FAIL" if g >= SEAM_CM else "ok"}')
    if g >= SEAM_CM: fails.append(f'{pose}: neck seam')
    for jn, jt in JOINTS.items():
        if pose == 'rest':
            for key, m, W in (('B', KBODY, bWr), ('E', E08, eWr)):
                ring = joint_ring(m, W, REG[key], jt); REST_SEC[jn, key] = (ring, to_bones(m['co'][ring], W, jt)[0].mean())
            continue
        sk_, se_ = joint_stretch(KBODY, bp, REST_SEC[jn, 'B'][0]), joint_stretch(E08, ep, REST_SEC[jn, 'E'][0])
        bad = np.percentile(sk_, 99) > np.percentile(se_, 99) + LIMIT_PTS
        out(f'  stretch {jn:8s}: {man["character"]} p99 {np.percentile(sk_, 99):7.2f} max {sk_.max():8.2f} ({len(sk_)} edges), '
            f'EVE p99 {np.percentile(se_, 99):7.2f} max {se_.max():8.2f} ({len(se_)} edges)  {"FAIL" if bad else "ok"}')
        if bad: fails.append(f'{pose}: {jn} stretch')
        lk = volume_loss(KBODY, bp, bWp, *REST_SEC[jn, 'B'], jt); le = volume_loss(E08, ep, eWp, *REST_SEC[jn, 'E'], jt)
        ra = joint_ring(dict(E08, acc=np.zeros(len(E08['co']), bool)), eWr, REG['E'], jt)
        la = volume_loss(E08, ep, eWp, ra, to_bones(E08['co'][ra], eWr, jt)[0].mean(), jt)
        bad = lk > le + VOLUME_PTS
        out(f'  volume {jn:8s}: {man["character"]} loss {lk:6.2f} % ({len(REST_SEC[jn, "B"][0])} vertices), '
            f'EVE loss {le:6.2f} % ({len(REST_SEC[jn, "E"][0])} vertices; {la:.2f} % with her pads)  {"FAIL" if bad else "ok"}')
        if bad: fails.append(f'{pose}: {jn} volume')
    for part, m, pp in (('body', KBODY, bp), ('face', KFACE, fp))[:2 if KFACE else 1]:
        sp = SPOTS[part]; gp = np.linalg.norm(pp[sp[:, 0]] - pp[sp[:, 1]], axis=1) if len(sp) else np.zeros(1)
        out(f'  split-vertex gap {part}: max {gp.max():.4f} cm, {int((gp >= SEAM_CM).sum())} of {len(sp)} pairs open  '
            f'{"FAIL" if gp.max() >= SEAM_CM else "ok"}')
        if gp.max() >= SEAM_CM: fails.append(f'{pose}: {part} split-vertex gap')
out('\nPOSETEST ' + ('OK' if not fails else 'FAILED: ' + '; '.join(fails)))
open(arg('--out'), 'w').write('\n'.join(lines) + '\n')
sys.exit(1 if fails else 0)
