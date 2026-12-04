# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# rebind.py - Blender 5.x, background. Rebuilds one character's body and face on EVE's skeleton
# (/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton) and writes one FBX per mesh plus manifest.json.
#
#   blender -b --factory-startup --python-exit-code 1 -P rebind.py -- --body <glb> [--face <glb>]
#     --eve-skeleton <CH_P_EVE_01_Skeleton.json> --eve-body <CH_P_EVE_08.glb> --eve-ref <CH_P_EVE_01_Body.glb>
#     --map <bonemaps/<id>.json> --sbfbx <folder holding io_scene_fbx of sbfbx_5> --out <folder>
#     [--rest eve|kaya] [--joints eve|kaya] [--hair <bonemaps/<id>_hair.json> --hair-skeleton <the hair rig's skeleton json>]
#     [--hair-mesh <the hair rig's mesh glb>, for a hair map with weights_from]
#
# The glb and JSON inputs are eve-extract exports of the game's paks (export and json modes). Bones keep EVE's names,
# parents and local rotations (CH_P_EVE_08's mesh ref pose, else the skeleton's). The 8 breast bones of mode Skeleton
# keep EVE's local translation.
# --rest eve (variant B, the default): every Bip001 bone gets her length (from its EVE parent) along the direction of
# EVE's skeleton ref translation, so EVE's moves under AnimationScaled put each joint where her skin expects it. Her
# meshes are first posed onto those joints with her own weights: each Bip001 bone of hers turns so its segment points
# along the new one (one child: the smallest turn added to her parent's; more: the best fit over all children; none:
# her parent's). Bip001 itself, the head and the feet keep their world rotation, so the look, the soles and the hair
# stay as they are. Any other EVE bone keeps EVE's local offset scaled by her limb ratio.
# --rest kaya (variant A): a bone mapped from the character sits at her world position, the rest as above.
# Weights move by bone name and the map. EVE's breast and hip spring weights are copied from EVE's reference body,
# morphed onto her joints. --joints eve (the default) gives her body skin EVE's own skin weights near the joints, from
# bonemaps/joint_zones.json next to the map (README). Then the map's weight smoothing and neck seam band apply (README).
# With --hair, the hair map's slot leaves the body and becomes a third mesh on an SB hair rig's skeleton, worn on
# EVE's SBHair at the map's socket and rotation. Its bones keep the rig's names, parents and local rotations. Each of
# her hair chains is laid on one rig chain: the rig bones sit on her strand at equal arc lengths. A weight on her bone
# goes to the rig bones by the share of her bone's span each one covers. Her root bone's weight goes to the rig root.
# A hair map's weights_from (her hair has no strand bones) gives the vertices on her root bone the weights of the rig's
# own mesh (--hair-mesh), moved by the map's fit, and puts the rig bones where that moved mesh's ref pose has them.
# Its opt-in root_from_mesh also gives the rig root the turn of that mesh's ref pose.
# Without --face only the body is rebuilt (a character whose head is part of her body, as a helmet). A map's 'base' names
# a skeleton family's map next to it (bonemaps/<family>.json): its bones and drop apply under the map's own.
# A map's 'chains' lays her skirt chains on the skirt chains of an EVE suit the same way (EVE's bone names), its
# 'to_nearest_chain' bones follow the nearest of those bones, its body 'post_process_anim' goes into the manifest.
# Opt-in chain options (README): a body chain may share its weight with a rest bone or move its bones at rest by an
# offset; a hair chain may keep the rig chain's own length or give the top of her strand to a second rig chain.
# A map's 'lengths' gives a Bip001 bone another segment length (cm, or {"ratio": x} of hers) in variant B: the joint
# moves, the bones under it follow, her skin is stretched along the segment before the turn (README).
# The script ends with a self-check and exits 1 when it fails.
import bpy, bmesh, sys, os, re, json, struct, importlib.util, collections
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree
from bpy_extras.io_utils import axis_conversion

A = sys.argv[sys.argv.index('--') + 1:]
def arg(k):
    if k not in A: sys.exit('missing ' + k)
    return A[A.index(k) + 1]
OUT = arg('--out'); os.makedirs(OUT, exist_ok=True)
RESTMODE = arg('--rest') if '--rest' in A else 'eve'
if RESTMODE not in ('eve', 'kaya'): sys.exit('--rest takes eve or kaya')
JOINTMODE = arg('--joints') if '--joints' in A else 'eve'
if JOINTMODE not in ('eve', 'kaya'): sys.exit('--joints takes eve or kaya')
VB = RESTMODE == 'eve'
LOG = open(os.path.join(OUT, 'rebind.log'), 'w')
def log(*a):
    s = ' '.join(str(x) for x in a); print(s); LOG.write(s + '\n'); LOG.flush()
MAP = json.load(open(arg('--map')))
if 'base' in MAP:   # the family's bone map, the character's own entries over it
    BASE = json.load(open(os.path.join(os.path.dirname(os.path.abspath(arg('--map'))), MAP['base'])))
    MAP['bones'] = {**BASE.get('bones', {}), **MAP.get('bones', {})}; MAP['drop'] = sorted(set(BASE.get('drop', [])) | set(MAP.get('drop', [])))
FACE = '--face' in A
PARTS = ('body', 'face') if FACE else ('body',)
HAIR = json.load(open(arg('--hair'))) if '--hair' in A else None
FAIL = []
MAXINF = 8   # influences per vertex: UE 4.26's GPU skin draws up to 8 with one shader (GpuSkinVertexFactory.ush); CH_P_EVE_01_Body and CH_P_EVE_08 use 8

# ---- glb and UE helpers (UE: cm, Z up; glb: m, Y up, (X, Z, Y); Blender: m, (X, -Y, Z)) ----
def read_glb(path):
    b = open(path, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]
    return json.loads(b[20:20 + n]), b, 20 + n + 8
def accessor(g, i):
    j, b, base = g; a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    comps = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    dt = np.dtype({5126: '<f4', 5121: 'u1', 5123: '<u2', 5125: '<u4'}[a['componentType']])
    stride = bv.get('byteStride') or comps * dt.itemsize
    return np.ndarray((a['count'], comps), dt, b, base + bv.get('byteOffset', 0) + a.get('byteOffset', 0), (stride, dt.itemsize))
def qmat(x, y, z, w):
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def trs(t, q, s):
    M = np.eye(4); M[:3, :3] = qmat(*q) @ np.diag(s); M[:3, 3] = t; return M
def glb_joints(path):
    """Mesh ref pose of a glb: {name: (parent name, local (t, q, s) in UE)} and {name: world 4x4 in UE}."""
    g = read_glb(path); j = g[0]; nodes = j['nodes']; joints = j['skins'][0]['joints']; js = set(joints)
    par = {c: i for i, nd in enumerate(nodes) for c in nd.get('children', [])}
    loc = {}
    for k in joints:
        nd = nodes[k]; q = nd.get('rotation', [0, 0, 0, 1]); t = nd.get('translation', [0, 0, 0]); s = nd.get('scale', [1, 1, 1])
        p = par.get(k); pn = nodes[p]['name'] if p in js else None
        if p is not None and p not in js:   # a non-joint parent must be neutral, or the joint world is wrong
            pd = nodes[p]
            if np.abs(pd.get('translation', [0, 0, 0])).max() > 1e-6 or np.abs(pd.get('rotation', [0, 0, 0, 1])[:3]).max() > 1e-6:
                FAIL.append(f'{path}: joint {nd["name"]} under a moved non-joint node')
        loc[nd['name']] = (pn, (np.array([t[0], t[2], t[1]]) * 100.0, (q[0], q[2], q[1], -q[3]), np.array([s[0], s[2], s[1]])))
    W = {}
    def world(n):
        if n not in W:
            pn, l = loc[n]; W[n] = (world(pn) if pn else np.eye(4)) @ trs(*l)
        return W[n]
    for n in loc: world(n)
    return loc, W, g

def raw(g, attr):
    return np.concatenate([accessor(g, p['attributes'][attr]) for p in g[0]['meshes'][0]['primitives']])
def raw_weights(g):
    """Per vertex [(joint name, weight)] straight from JOINTS_0 / WEIGHTS_0."""
    j = g[0]; names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
    jo = raw(g, 'JOINTS_0').astype(int); wa = j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['WEIGHTS_0']]
    w = raw(g, 'WEIGHTS_0').astype(float)
    if wa.get('normalized'): w /= 255.0 if wa['componentType'] == 5121 else 65535.0
    return [[(names[a], x) for a, x in zip(jr, wr) if x > 0] for jr, wr in zip(jo, w)]
def raw_co(g):
    # Blender's glb importer bakes scaled or mirrored joints into the vertices; the glb bytes are the game's bind pose
    p = raw(g, 'POSITION').astype(float); return np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)

C3 = np.diag([1.0, -1.0, 1.0])
def bl_point(p): return Vector(C3 @ p / 100.0)
def bl_matrix(W):
    R = C3 @ W[:3, :3] @ C3
    sc = np.linalg.norm(R, axis=0); R = R / sc
    if np.linalg.det(R) < 0: R = -R           # a mirrored frame is stored as its proper part; sbfbx_5 restores the sign
    M = Matrix.Identity(4)
    for r in range(3):
        for c in range(3): M[r][c] = R[r, c]
    M.translation = bl_point(W[:3, 3]); return M

# ---- EVE's skeleton, bodies and the character's ref poses ----
sk = [e for e in json.load(open(arg('--eve-skeleton'))) if e.get('Type') == 'Skeleton'][0]
ref = sk['ReferenceSkeleton']
EN = [b['Name'] for b in ref['FinalRefBoneInfo']]; EP = [b['ParentIndex'] for b in ref['FinalRefBoneInfo']]
EI = {n: i for i, n in enumerate(EN)}
MODE = [str(b.get('TranslationRetargetingMode', 'Animation')) for b in sk['Properties']['BoneTree']]
def ref_local(rs, i):
    p = rs['FinalRefBonePose'][i]; r, t, s = p['Rotation'], p['Translation'], p['Scale3D']
    return (np.array([t['X'], t['Y'], t['Z']]), (r['X'], r['Y'], r['Z'], r['W']), np.array([s['X'], s['Y'], s['Z']]))
def sk_local(i): return ref_local(ref, i)
E08, E08W, E08G = glb_joints(arg('--eve-body'))
E01, E01W, E01G = glb_joints(arg('--eve-ref'))
KB, KBW, KBG = glb_joints(arg('--body'))
KF, KFW, KFG = glb_joints(arg('--face')) if FACE else ({}, {}, None)
log('EVE skeleton', len(EN), 'bones; CH_P_EVE_08', len(E08), '; CH_P_EVE_01_Body', len(E01), '; body', len(KB), '; face', len(KF))
for n in sorted(set(KB) & set(KF)):
    d = np.linalg.norm(KBW[n][:3, 3] - KFW[n][:3, 3])
    if d > 0.01: log(f'  face ref pose differs from the body on {n}: {d:.3f} cm (body positions are used)')

def eve_local(n):
    """Local rotation, scale and EVE translation: CH_P_EVE_08's mesh ref pose when the bone is in it, else the skeleton's."""
    i = EI[n]; pn = EN[EP[i]] if EP[i] >= 0 else None
    if n in E08 and E08[n][0] == pn: return E08[n][1], 'CH_P_EVE_08'
    return sk_local(i), 'skeleton'

# ---- the map: character bone -> {EVE bone: share} ----
def targets(k):
    if k in MAP['drop']: return None
    if k in MAP['bones']:
        v = MAP['bones'][k]; return {v: 1.0} if isinstance(v, str) else dict(v)
    if k in EI: return {k: 1.0}
    return 'unmapped'
KPOS = {}                                 # EVE bone -> character world position (UE cm)
for k, Wk in list(KBW.items()) + [(k, w) for k, w in KFW.items() if k not in KBW]:
    if k in EI and k not in MAP['drop']: KPOS[k] = Wk[:3, 3]
for k, v in sorted(MAP['bones'].items()):
    if isinstance(v, str) and v not in KPOS and k in KBW:
        KPOS[v] = KBW[k][:3, 3]; log(f'  {v} placed at {k}')
# variant B places her Bip001 bones only; helpers follow EVE's offsets scaled by her limb ratio
PLACED = {n: p for n, p in KPOS.items() if not VB or n == 'Root' or n.startswith('Bip001')}
# A map's 'lengths' (variant B only): Bip001 bone -> new length in cm of the segment from its parent joint, or
# {"ratio": x} times her own. The joints move. Her mesh is stretched along her parent bone's segment while it is posed.
LENGTHS = MAP.get('lengths', {})
if LENGTHS and not VB: sys.exit('lengths needs --rest eve')
for n, v in LENGTHS.items():
    ok = v > 0 if isinstance(v, (int, float)) else isinstance(v, dict) and set(v) == {'ratio'} and v['ratio'] > 0
    if n not in PLACED or not n.startswith('Bip001') or not ok: sys.exit(f'lengths: {n} -> {v} names no Bip001 bone placed from her rig or no length')
def new_len(n, L):
    """Her segment length L to bone n, or the map's 'lengths' value."""
    v = LENGTHS.get(n)
    return L if v is None else float(v['ratio']) * L if isinstance(v, dict) else float(v)

# ---- chains: one of her bone chains laid on another rig's chain (the hair; the body's 'chains', a skirt on a suit's) ----
BKIDS = collections.defaultdict(list)
for k, (pn, _) in KB.items():
    if pn: BKIDS[pn].append(k)
def her_chain(kr, what):
    kp = [kr]; ends = set(MAP.get('to_nearest_chain', []))   # a ribbon hung on the chain's last bone (Iberis) ends the chain
    while [c for c in BKIDS[kp[-1]] if c not in ends]:
        kids = [c for c in BKIDS[kp[-1]] if c not in ends]
        if len(kids) > 1: FAIL.append(f'{what}: {kp[-1]} branches'); break
        kp.append(kids[0])
    return kp
def arc(pts): return np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
def lay(pts, kp, npth, t=None, top=False):
    """Rig bones npth at equal arc lengths on her joints pts (of her bones kp), or at the arc lengths t (the rig's own
    bone lengths); her bone's weight goes to the rig bones by the share of her span (her joint to the next) each covers,
    the rest of her strand to the last rig bone. top: only the part of her strand the rig chain spans gets a share
    (a share below 1, none past the chain's end)."""
    s = arc(pts)
    if t is None: t = s[-1] * np.arange(len(npth)) / (len(npth) - 1)
    target, share = {}, {}
    for j, n in enumerate(npth): target[n] = np.array([np.interp(t[j], s, pts[:, a]) for a in range(3)])
    for i, k in enumerate(kp):
        if i == len(kp) - 1 and not top: share[k] = {npth[-1]: 1.0}; continue
        a, b = s[i], s[i + 1] if i + 1 < len(kp) else s[i]; sh = {}
        for j, n in enumerate(npth):
            lo, hi = max(a, t[j]), min(b, t[j + 1] if j + 1 < len(npth) else t[j] if top else np.inf)
            if hi > lo: sh[n] = (hi - lo) / (b - a)
        share[k] = sh if sh or top else {npth[int(np.searchsorted(t, a, 'right')) - 1]: 1.0}
    return target, share, s[-1]
# Body chains: {her first bone: [EVE chain root, bone count]}. The EVE bones go where her joints are (re-laid on her posed
# joints after the rest pose); the suit post-process AnimBP named on the mesh (map body 'post_process_anim') moves them.
# Bones of 'to_nearest_chain' (ribbons) follow the EVE chain bone nearest to their joint.
# Or {her first bone: {"to": EVE chain root, "bones": count, "share": s, "rest": bone, "offset_cm": [x, y, z]}}, each key
# but "to" and "bones" optional: share s (a number, or [top, bottom] from her chain's first joint to its end) of her chain's
# weight goes to the chain, the rest to the EVE bone "rest"; the chain bones after the first move by offset_cm at rest.
CH, CHW, CHW0, BLEND = {}, {}, {}, set()   # CHW0: before offset_cm; BLEND: her bones whose weight the chain shares with a rest bone
CHS = {}   # chain bone -> the spec of a chain that shares its weight with a rest bone
for kr, spec in MAP.get('chains', {}).items():
    c = dict(to=spec[0], bones=spec[1]) if isinstance(spec, list) else spec; er, cnt = c['to'], c['bones']
    if kr not in KB or er not in EI: FAIL.append(f'chains: {kr} -> {er} names a missing bone'); continue
    kp, npth = her_chain(kr, 'chains'), [er]
    while len(npth) < cnt:
        nx = [n for n in EN if EP[EI[n]] == EI[npth[-1]]]
        if len(nx) > 1:   # a spring or accessory bone beside the next link (Ab-L-SkirtE-02, Ab-R-SkirtQ-01): the link keeps the root's name
            nx = [n for n in nx if re.fullmatch(re.escape(er.rstrip('0123456789')) + r'\d+', n)]
        if len(nx) != 1: FAIL.append(f'chains: {npth[-1]} has {len(nx)} children'); break
        npth.append(nx[0])
    if len(kp) < 2 or len(npth) < 2: FAIL.append(f'chains: {kr} or {er} is a single bone'); continue
    pts = np.array([KBW[k][:3, 3] for k in kp]); off = np.array(c.get('offset_cm', [0.0, 0.0, 0.0]), float)
    tp, sh, L = lay(pts, kp, npth); CH[kr] = (kp, npth, off); CHW0.update(tp); tp = dict(tp)
    if 'share' in c: CHS.update({n: c for n in npth})
    for n in npth[1:]: tp[n] = tp[n] + off
    CHW.update(tp)
    if 'share' in c:
        if c.get('rest') not in EI: FAIL.append(f'chains: {kr} shares its weight with {c.get("rest")}, not an EVE bone'); continue
        a, b = (c['share'], c['share']) if isinstance(c['share'], (int, float)) else c['share']; s = arc(pts)
        for i, k in enumerate(kp):   # by the middle of her bone's span along the chain; her last bone at the end
            f = a + (b - a) * ((s[i] + s[i + 1]) / 2 / L if i + 1 < len(kp) else 1.0)
            sh[k] = {n: x * f for n, x in sh[k].items()}; sh[k][c['rest']] = sh[k].get(c['rest'], 0.0) + 1.0 - f; BLEND.add(k)
    for k, v in sh.items(): MAP['bones'][k] = v
    log(f'chains: {kr} ({len(kp)} bones, {L:.1f} cm) on {er} ({len(npth)} bones)'
        + (f', share {c["share"]} (rest on {c["rest"]})' if 'share' in c else '') + (f', offset {off.tolist()} cm' if off.any() else ''))
for k in MAP.get('to_nearest_chain', []):
    if k not in KB or not CHW: FAIL.append(f'chains: {k} has no chain to follow'); continue
    n = min(CHW0, key=lambda c: np.linalg.norm(CHW0[c] - KBW[k][:3, 3])); MAP['bones'][k] = n
    if n in CHS:   # a chain that shares its weight: the ribbon takes the share of the chain's end, as the hem it hangs from
        c = CHS[n]; f = c['share'] if isinstance(c['share'], (int, float)) else c['share'][1]
        MAP['bones'][k] = {n: f, c['rest']: 1.0 - f}; BLEND.add(k)
    log(f'chains: {k} follows {n} ({np.linalg.norm(CHW0[n] - KBW[k][:3, 3]):.1f} cm away)'
        + (f', share {MAP["bones"][k][n]} (rest on {CHS[n]["rest"]})' if n in CHS else ''))
log('rest', RESTMODE, '(variant B)' if VB else '(variant A)', '; bones placed from her rig', len(PLACED))

# ---- weights read from the imported glbs ----
bpy.ops.wm.read_factory_settings(use_empty=True)
def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path, bone_heuristic='TEMPERANCE', guess_original_bind_pose=False)
    new = [o for o in bpy.data.objects if o not in before]
    return [o for o in new if o.type == 'MESH'][0], [o for o in new if o.type == 'ARMATURE']
def vertex_slots(me):
    ps = me.polygons; mi = np.zeros(len(ps), int); ps.foreach_get('material_index', mi)
    lt = np.zeros(len(ps), int); ps.foreach_get('loop_total', lt)
    lv = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', lv)
    vs = np.full(len(me.vertices), -1); vs[lv] = np.repeat(mi, lt); return vs

body, body_arms = import_glb(arg('--body')); face, face_arms = import_glb(arg('--face')) if FACE else (None, [])
def fix_positions(ob, g, part):
    me = ob.data; co = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    rc = raw_co(g)
    if len(rc) != len(co): FAIL.append(f'{part}: glb has {len(rc)} vertices, Blender {len(co)}'); return
    d = rc - co; moved = int((np.abs(d).max(1) > 1e-6).sum())
    me.vertices.foreach_set('co', rc.ravel())
    if me.shape_keys:
        for kb in me.shape_keys.key_blocks:
            kc = np.zeros(len(co) * 3); kb.data.foreach_get('co', kc); kb.data.foreach_set('co', (kc.reshape(-1, 3) + d).ravel())
    log(f'{part}: {moved} vertices put back on the glb bind positions (largest move {np.abs(d).max() * 100:.3f} cm)')
fix_positions(body, KBG, 'body')
if FACE: fix_positions(face, KFG, 'face')

def remap(ob, part, g):
    slots = [s for s, _ in MAP[part]['slots']]; vs = vertex_slots(ob.data); out = []; bad = collections.Counter()
    on_bone = MAP[part].get('slot_on_bone', {})
    for vi, ws in enumerate(raw_weights(g)):
        sl = slots[vs[vi]] if 0 <= vs[vi] < len(slots) else None
        if sl in on_bone: out.append({on_bone[sl]: 1.0}); continue
        acc = collections.defaultdict(float)
        for k, w in ws:
            t = targets(k)
            if t is None or t == 'unmapped': bad[k] += 1; continue
            for e, f in t.items(): acc[e] += w * f
        out.append(dict(acc))
    for k, c in bad.items(): FAIL.append(f'{part}: {c} weights on {k}, which the map drops or does not map')
    return out, vs
BW, BVS = remap(body, 'body', KBG); FW, FVS = remap(face, 'face', KFG) if FACE else ([], None)
BLENDV = np.array([sum(w for k, w in ws if k in BLEND) / (sum(w for _, w in ws) or 1.0) for ws in raw_weights(KBG)])   # skirt share

# ---- bones of the rebuilt armature ----
use = set(E08) | set(E01) | set(MAP['spring']['groups']) | {n for _, npth, _ in CH.values() for n in npth}
for ws in BW + FW: use |= set(ws)
for n in list(use):
    if n not in EI: FAIL.append('target bone not in EVE skeleton: ' + n); use.discard(n); continue
    i = EI[n]
    while EP[i] >= 0: i = EP[i]; use.add(EN[i])
ORDER = [n for n in EN if n in use]
KIDS = collections.defaultdict(list)
for n in ORDER:
    if EP[EI[n]] >= 0: KIDS[EN[EP[EI[n]]]].append(n)
_ratio = {}
def ratio(p):
    """Character over EVE length of bone p, from its longest child that both rigs place; else its parent's."""
    if p in _ratio: return _ratio[p]
    r = None
    if p in PLACED:
        best = 0
        for c in KIDS[p]:
            le = np.linalg.norm(eve_local(c)[0][0])
            if c in PLACED and le > 1e-3 and le > best: best, r = le, new_len(c, np.linalg.norm(PLACED[c] - PLACED[p])) / le
    if r is None: r = ratio(EN[EP[EI[p]]]) if EP[EI[p]] >= 0 else 1.0
    _ratio[p] = r; return r
NW, BONES = {}, []
for n in ORDER:
    i = EI[n]; (tE, q, s), src = eve_local(n); pn = EN[EP[i]] if EP[i] >= 0 else None
    if pn is None: t, rule = tE, 'root'
    elif MODE[i].endswith('::Skeleton'): t, rule = sk_local(i)[0], 'mode Skeleton: EVE translation'
    elif n in PLACED and VB:
        if pn not in PLACED: FAIL.append(f'{n}: its EVE parent {pn} is not placed from her rig')
        tS = sk_local(i)[0]; L = new_len(n, float(np.linalg.norm(PLACED[n] - PLACED.get(pn, PLACED[n]))))
        if n in LENGTHS: log(f'  {n}: length {np.linalg.norm(PLACED[n] - PLACED[pn]):.3f} cm -> {L:.3f} cm by the map')
        if np.linalg.norm(tS) < 1e-4:
            t, rule = np.zeros(3), 'zero offset'
            if L > 0.01: log(f'  {n}: EVE has no offset, hers ({L:.2f} cm) is dropped')
        else: t, rule = tS / np.linalg.norm(tS) * L, 'character length'
    elif n in PLACED: t, rule = (np.linalg.inv(NW[pn]) @ np.append(KPOS[n], 1.0))[:3], 'character position'
    elif np.linalg.norm(tE) < 1e-4: t, rule = np.zeros(3), 'zero offset'
    else: t, rule = tE * ratio(pn), f'EVE offset x {ratio(pn):.3f}'
    NW[n] = (NW[pn] if pn else np.eye(4)) @ trs(t, q, s)
    BONES.append({'name': n, 'parent': pn, 't': [float(x) for x in t], 'q': [float(x) for x in q], 's': [float(x) for x in s],
                  'source': src, 'rule': rule, 'world': [float(x) for x in NW[n][:3, 3]],
                  'kaya': [float(x) for x in KPOS[n]] if n in KPOS and rule == 'character position' else None,
                  'kaya_len': float(np.linalg.norm(t)) if rule == 'character length' else None})
log('armature bones', len(ORDER), collections.Counter(b['rule'].split(' x ')[0] for b in BONES))

arm_data = bpy.data.armatures.new('Armature'); arm = bpy.data.objects.new('Armature', arm_data)
bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT'); eb = {}
for n in ORDER:
    b = arm_data.edit_bones.new(n); b.length = 0.02
    pn = EN[EP[EI[n]]] if EP[EI[n]] >= 0 else None
    if pn: b.parent = eb[pn]
    b.matrix = bl_matrix(NW[n]); eb[n] = b
bpy.ops.object.mode_set(mode='OBJECT')
REST = {n: arm_data.bones[n].head_local.copy() for n in ORDER}

# ---- variant B: pose her meshes onto the new joints with her own weights ----
DELTA = {}                                # her Bip001 bone -> (world rotation, her joint, new joint), UE cm
STRETCH = {}                              # her bone -> 3x3 stretch along her segment (map 'lengths'), applied before the turn
def affine(o):
    R, K, N = DELTA[o]; return (R @ STRETCH[o] if o in STRETCH else R), K, N
KKIDS = collections.defaultdict(list)
for k, (pn, _) in KB.items():
    if pn: KKIDS[pn].append(k)
def swing(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); s, c = np.linalg.norm(v), float(a @ b)
    if s < 1e-9: return np.eye(3)
    k = v / s; K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + s * K + (1 - c) * K @ K
def kabsch(P, Q):
    U, _, Vt = np.linalg.svd(np.array(P).T @ np.array(Q))
    return Vt.T @ np.diag([1, 1, np.sign(np.linalg.det(Vt.T @ U.T))]) @ U.T
def angle(R): return float(np.degrees(np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1))))
def twist_of(R, a):
    """Angle (rad) of R's twist about the unit axis a (swing-twist split)."""
    w = np.sqrt(max(0.0, 1 + np.trace(R))) / 2; v = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / (4 * w)
    return 2 * np.arctan2(v @ a, w)
def axis_angle(a, t):
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K
def twists():
    """Her Twist bones on a one-child limb bone take their share of the child's twist about the new segment, by place."""
    for k in KB:
        if 'Twist' not in k: continue
        a_ = k
        while a_ and not a_.startswith('Bip001'): a_ = KB[a_][0]
        kids = [c for c in KKIDS.get(a_, []) if c.startswith('Bip001') and c in DELTA]   # its twist siblings are not the next joint
        if a_ not in DELTA or len(kids) != 1: continue
        RA, KA, NA = DELTA[a_]; RB, KB_, NB = DELTA[kids[0]]
        seg = KB_ - KA; f = float(np.clip((KBW[k][:3, 3] - KA) @ seg / (seg @ seg), 0, 1))
        ax = (NB - NA) / np.linalg.norm(NB - NA); tw = twist_of(RB @ RA.T, ax)
        DELTA[k] = (axis_angle(ax, f * tw) @ RA, KA, NA)
        if a_ in STRETCH: STRETCH[k] = STRETCH[a_]   # its skin lies on the stretched segment
        log(f'  rest {k}: {f:.2f} of the {np.degrees(tw):.2f} deg twist from {a_} to {kids[0]}')
def solve(k, Rp):
    if k not in NW: FAIL.append(f'rest: her {k} has no bone in the new armature'); return
    K, N = KBW[k][:3, 3], NW[k][:3, 3]; kids = [c for c in KKIDS[k] if c.startswith('Bip001') and c in NW]
    if k == 'Bip001' or k == 'Bip001-Head' or k.endswith('-Foot'): R = np.eye(3)   # look, soles and hair stay as they are
    elif len(kids) >= 2: R = kabsch([KBW[c][:3, 3] - K for c in kids], [NW[c][:3, 3] - N for c in kids])
    elif kids: R = swing(Rp @ (KBW[kids[0]][:3, 3] - K), NW[kids[0]][:3, 3] - N) @ Rp
    else: R = Rp
    DELTA[k] = (R, K, N)
    if any(c in LENGTHS for c in kids):   # the segment gets the map's length: her skin is stretched along it
        if len(kids) != 1: FAIL.append(f'lengths: {k} has {len(kids)} next joints, a segment length needs one')
        else:
            v = KBW[kids[0]][:3, 3] - K; u = v / np.linalg.norm(v); s = np.linalg.norm(NW[kids[0]][:3, 3] - N) / np.linalg.norm(v)
            STRETCH[k] = np.eye(3) + (s - 1) * np.outer(u, u)
            log(f'  rest {k}: skin stretched x{s:.4f} along her segment to {kids[0]}')
    miss = max([np.linalg.norm(affine(k)[0] @ (KBW[c][:3, 3] - K) + N - NW[c][:3, 3]) for c in kids] or [0.0])
    log(f'  rest {k}: turned {angle(R):.2f} deg, moved {np.linalg.norm(N - K):.2f} cm, children off by {miss:.3f} cm')
    for c in kids: solve(c, R)
def owners(k):
    """Her bone -> {Bip001 bone whose turn it takes: share}: by the map's EVE targets, else up her own rig."""
    out = collections.defaultdict(float)
    if k in DELTA: out[k] = 1.0; return out
    t = targets(k) if k in MAP['bones'] else None
    if isinstance(t, dict):
        for e, f in t.items():
            while e not in DELTA and EP[EI[e]] >= 0: e = EN[EP[EI[e]]]
            out[e] += f
    else:
        while k and k not in DELTA: k = KB[k][0] if k in KB else KF.get(k, (None,))[0]
        if k: out[k] = 1.0
    return out
def pose_matrices(ws_list):
    """Per vertex 3x3 and offset (UE cm) blended from her raw weights."""
    Am = np.zeros((len(ws_list), 3, 3)); bm = np.zeros((len(ws_list), 3)); own = {}; dom = []
    for vi, ws in enumerate(ws_list):
        tot = 0.0; sh = collections.defaultdict(float)
        for k, w in ws:
            if k not in own: own[k] = owners(k)
            if not own[k]: FAIL.append(f'rest: her {k} has no Bip001 bone to follow'); continue
            for o, f in own[k].items():
                R, K, N = affine(o); Am[vi] += w * f * R; bm[vi] += w * f * (N - R @ K); tot += w * f; sh[o] += w * f
        if tot > 0: Am[vi] /= tot; bm[vi] /= tot
        else: Am[vi] = np.eye(3)
        dom.append(max(sh, key=sh.get) if sh else '')
    return Am, bm, dom
def pose_point(k, p):
    if not VB: return p
    acc = np.zeros(3)
    for o, f in owners(k).items(): R, K, N = affine(o); acc += f * (R @ (p - K) + N)
    return acc
def pose_mesh(ob, g, part):
    me = ob.data; nv = len(me.vertices)
    Am, bm, dom = pose_matrices(raw_weights(g))
    def move(co_bl):
        ue = co_bl.reshape(-1, 3) @ C3 * 100.0
        return ((np.einsum('vij,vj->vi', Am, ue) + bm) / 100.0 @ C3).ravel()
    co0 = np.zeros(nv * 3); me.vertices.foreach_get('co', co0)
    custom = me.has_custom_normals
    if custom:
        n0 = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get('vector', n0)
        lv = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', lv)
        Bl = np.einsum('ij,vjk,kl->vil', C3, Am, C3)                     # the same blend in Blender axes
        n1 = np.einsum('vji,vj->vi', np.linalg.inv(Bl)[lv], n0.reshape(-1, 3))   # normals by the inverse transpose
        n1 /= np.linalg.norm(n1, axis=1, keepdims=True)
    co1 = move(co0); me.vertices.foreach_set('co', co1)
    if me.shape_keys:
        for kb in me.shape_keys.key_blocks:
            kc = np.zeros(nv * 3); kb.data.foreach_get('co', kc); kb.data.foreach_set('co', move(kc))
    me.update()
    if custom:
        me.normals_split_custom_set(n1.tolist()); me.update()
        n2 = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get('vector', n2)
        de = np.abs(n2 - n1.ravel()).reshape(-1, 3).max(1); dn = float(de.max())
        log(f'  rest {part} normals: error p99.9 {np.percentile(de, 99.9):.6f}, loops over 1e-3: {int((de > 1e-3).sum())} of {len(de)}')
        if dn > 1e-2: FAIL.append(f'rest: {part} normals did not follow the pose ({dn})')   # 16-bit custom normal storage
    else: dn = float('nan')
    ed = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', ed); ed = ed.reshape(-1, 2)
    p0, p1 = co0.reshape(-1, 3), co1.reshape(-1, 3)
    l0 = np.linalg.norm(p0[ed[:, 0]] - p0[ed[:, 1]], axis=1); l1 = np.linalg.norm(p1[ed[:, 0]] - p1[ed[:, 1]], axis=1)
    ok = l0 > 1e-6; st = np.abs(l1[ok] / l0[ok] - 1) * 100
    mv = np.linalg.norm(p1 - p0, axis=1) * 100
    log(f'rest {part}: {nv} vertices moved up to {mv.max():.2f} cm, edge length change p95 {np.percentile(st, 95):.2f} %, '
        f'max {st.max():.2f} %, custom normals {custom} (largest error {dn:.6f})')
    by = collections.defaultdict(list)
    for e, x in zip(ed[ok][:, 0], st): by[dom[e]].append(x)
    for o, xs in sorted(by.items(), key=lambda kv: -max(kv[1]))[:8]:
        log(f'  rest {part} on {o}: {len(xs)} edges, p95 {np.percentile(xs, 95):.2f} %, max {max(xs):.2f} %')
if VB:
    solve('Bip001', np.eye(3)); twists()
    for k in KB:   # every twist bone on a limb bone with one next joint takes its share of that joint's twist
        a_ = k
        while a_ and not a_.startswith('Bip001'): a_ = KB[a_][0]
        if 'Twist' in k and k not in DELTA and len([c for c in KKIDS.get(a_, []) if c.startswith('Bip001')]) == 1:
            FAIL.append(f'rest: her {k} got no share of the twist from {a_}')
    json.dump({k: {'R': R.tolist(), 'from': K.tolist(), 'to': N.tolist(), **({'S': STRETCH[k].tolist()} if k in STRETCH else {})}
               for k, (R, K, N) in DELTA.items()},
              open(os.path.join(OUT, 'rest.json'), 'w'), indent=1)
    pose_mesh(body, KBG, 'body')
    if FACE: pose_mesh(face, KFG, 'face')
    BIND = {}   # posed glb vertex positions (UE cm, glb order): verify.py checks the cooked vertices against them
    for part, ob in (('body', body), ('face', face))[:len(PARTS)]:
        co = np.zeros(len(ob.data.vertices) * 3); ob.data.vertices.foreach_get('co', co)
        BIND[part] = os.path.join(OUT, f'{part}.bind.npy'); np.save(BIND[part], co.reshape(-1, 3) @ C3 * 100.0)
if CH:   # the EVE chain bones go onto her posed joints; their rotations and scales stay EVE's
    for kr, (kp, npth, off) in CH.items():
        tp = lay(np.array([pose_point(k, KBW[k][:3, 3]) for k in kp]), kp, npth)[0]
        CHW.update({n: p + off if n != npth[0] else p for n, p in tp.items()})
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for b in BONES:
        n, pn = b['name'], b['parent']
        if n in CHW:
            t = (np.linalg.inv(NW[pn]) @ np.append(CHW[n], 1.0))[:3]
            b.update(t=[float(x) for x in t], rule='character position', kaya=[float(x) for x in CHW[n]], kaya_len=None, chain=True)
        NW[n] = (NW[pn] if pn else np.eye(4)) @ trs(np.array(b['t']), b['q'], np.array(b['s']))
        b['world'] = [float(x) for x in NW[n][:3, 3]]; arm_data.edit_bones[n].matrix = bl_matrix(NW[n])
    bpy.ops.object.mode_set(mode='OBJECT')
    REST = {n: arm_data.bones[n].head_local.copy() for n in ORDER}
    log('chains: bones on her joints', len(CHW))

# ---- spring weights: EVE's reference body morphed onto the new joints, then copied by proximity ----
SP = MAP['spring']; groups = SP['groups']
ew = raw_weights(E01G); eco = [Vector(v) for v in raw_co(E01G)]
off = {n: REST[n] - bl_point(E01W[n][:3, 3]) for n in E01W if n in REST}
kd = KDTree(len(eco)); espring = []
for vi, ws in enumerate(ew):
    tot = sum(w for _, w in ws) or 1.0
    d = sum((off[n] * (w / tot) for n, w in ws if n in off), Vector())
    kd.insert(eco[vi] + d, vi); espring.append({n: w / tot for n, w in ws if n in groups})
kd.balance()
log('EVE reference body: verts', len(eco), 'with spring weight', sum(1 for s in espring if s))
only = set(SP['only_on']); bslots = [x for x, _ in MAP['body']['slots']]; skip = {bslots.index(s) for s in SP['skip_slots']}
RAWB = raw_weights(KBG); held = MAP.get('joints', {}).get('keep_vertices_on', [])   # her strap and bag bones keep their own weights
hold = np.array([sum(w for k, w in RAWB[vi] if any(k.startswith(h) for h in held)) for vi in range(len(RAWB))])
f0, f1 = SP['fade_cm']; got = collections.Counter(); peak = collections.defaultdict(float)
for vi, v in enumerate(body.data.vertices):
    ws = BW[vi]
    if BVS[vi] in skip or not (set(ws) & only): continue
    near = kd.find_n(v.co, SP['neighbours'])
    d0 = near[0][2] * 100.0
    fade = (1.0 if d0 <= f0 else max(0.0, (f1 - d0) / (f1 - f0))) * (1 - hold[vi])
    if fade <= 0: continue
    sw = sum(1.0 / (d * 100.0 + 0.1) for _, _, d in near); acc = collections.defaultdict(float)
    for _, ei, d in near:
        for g, w in espring[ei].items(): acc[g] += w / (d * 100.0 + 0.1) / sw
    sides = collections.Counter({x: sum(w for b_, w in ws.items() if f'-{x}-' in b_) for x in 'LR'})
    acc = {g: w * fade for g, w in acc.items() if w * fade > 1e-3 and
           not any(f'-{x}-' in g and sides['RL'[x == 'R']] > 0.05 for x in 'LR')}   # none where the other side's limb pulls
    S = sum(acc.values())
    if S <= 0: continue
    if S > 1: acc = {g: w / S for g, w in acc.items()}; S = 1.0
    new = {b: w * (1 - S) for b, w in ws.items()}
    for g, w in acc.items(): new[g] = new.get(g, 0) + w; got[g] += 1; peak[g] = max(peak[g], w)
    BW[vi] = new
log('spring weights copied:', dict(got), 'peak', {g: round(w, 3) for g, w in peak.items()})

# ---- joint zones (--joints eve, bonemaps/joint_zones.json): near the joints her skin takes EVE's own skin weights ----
def glb_tris(g):
    j = g[0]; prims = j['meshes'][0]['primitives']; out, sl, off = [], [], 0
    for i, p in enumerate(prims):
        t = accessor(g, p['indices']).reshape(-1, 3).astype(int) + off; out.append(t); sl += [i] * len(t)
        off += j['accessors'][p['attributes']['POSITION']]['count']
    return np.concatenate(out), np.array(sl)
def smoothstep(x): x = np.clip(x, 0.0, 1.0); return x * x * (3 - 2 * x)
def fit_eve(W0, g):
    """EVE's body moved onto the new joints: each vertex follows its bones' main (Bip001) bones. A main bone with one
    main child is also stretched along its segment, so EVE's child joint lands on hers. UE cm."""
    co = raw_co(g) @ C3 * 100.0; ws = raw_weights(g); M = {}
    def mat(a):
        if a not in M:
            kids = [c for c in KIDS[a] if c in MAINB and c in W0]; L = np.eye(4)
            if len(kids) == 1:
                e = (np.linalg.inv(W0[a]) @ W0[kids[0]])[:3, 3]; n = (np.linalg.inv(NW[a]) @ NW[kids[0]])[:3, 3]
                L[:3, :3] += np.outer(n - e, e) / (e @ e)
            M[a] = NW[a] @ L @ np.linalg.inv(W0[a])
        return M[a]
    out = np.zeros_like(co)
    for vi, w in enumerate(ws):
        tot = sum(x for _, x in w)
        for b_, x in w: out[vi] += x / tot * (mat(group(b_)) @ np.append(co[vi], 1.0))[:3]
    miss = max(np.linalg.norm((mat(group(c)) @ W0[c])[:3, 3] - NW[c][:3, 3]) for c in MAINB if c in W0)
    return out, ws, miss
def diffuse(pos, ed, X, t, tol=1e-8, most=2000):
    """Solves (M / t + L) Y = M / t X by conjugate gradients, column by column at once. L: the graph Laplacian of edges ed
    (node pairs), M: the squared mean edge length at each node, so t (cm2, one per node) means the same at any mesh
    density."""
    n = len(X); r = np.concatenate([ed[:, 0], ed[:, 1]]); c = np.concatenate([ed[:, 1], ed[:, 0]])
    o = np.argsort(r, kind='stable'); r, c = r[o], c[o]
    deg = np.bincount(r, minlength=n).astype(float); ln = np.linalg.norm(pos[ed[:, 0]] - pos[ed[:, 1]], axis=1)
    h = (np.bincount(ed[:, 0], ln, n) + np.bincount(ed[:, 1], ln, n)) / np.maximum(deg, 1)
    m = (np.where(deg > 0, h * h, 1.0) / t)[:, None]; has = np.nonzero(deg > 0)[0]; st = np.searchsorted(r, has)
    def A(Y):
        nb = np.zeros_like(Y)
        if len(has): nb[has] = np.add.reduceat(Y[c], st, axis=0)
        return m * Y + deg[:, None] * Y - nb
    P = 1.0 / (m + deg[:, None]); b = m * X; Y = X.copy(); R = b - A(Y); Z = P * R; D = Z.copy(); rz = (R * Z).sum(0)
    nb0 = np.maximum(np.linalg.norm(b, axis=0), 1e-30)
    for it in range(most):
        AD = A(D); al = rz / np.maximum((D * AD).sum(0), 1e-30); Y += al * D; R -= al * AD
        res = float((np.linalg.norm(R, axis=0) / nb0).max())
        if res < tol: break
        Z = P * R; rz1 = (R * Z).sum(0); D = Z + rz1 / np.maximum(rz, 1e-30) * D; rz = rz1
    return Y, it + 1, res
MAINB = {n for n in PLACED if n.startswith('Bip001') and n in NW}
_group = {}
def group(n):
    """The main bone at or above EVE bone n."""
    if n not in _group:
        i = EI[n]
        while EN[i] not in MAINB and EP[i] >= 0: i = EP[i]
        _group[n] = EN[i]
    return _group[n]
def side(ws):
    s = {x: sum(w for b_, w in ws.items() if f'-{x}-' in b_) for x in 'LR'}
    return 'L' if s['L'] > 0.6 else 'R' if s['R'] > 0.6 else 'C'
if JOINTMODE == 'eve':
    from mathutils.bvhtree import BVHTree
    JZ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(arg('--map'))), 'joint_zones.json')))
    JC = MAP.get('joints', {}); jskip = set(JZ['skip_bones']); jkeep = set(MAP['spring']['groups'])   # her breast and hip spring weights stay
    BW0 = [dict(w) for w in BW]
    jslots = {bslots.index(s) for s in JC.get('skip_slots', [])}
    zoff = set(JC.get('zones_off', []))   # zones whose skin keeps her own weights, by the zone table's names
    if zoff - {z['name'] for z in JZ['zones']}: sys.exit(f'joints.zones_off names no zone: {sorted(zoff - {z["name"] for z in JZ["zones"]})}')
    zfrom = JC.get('from', {})   # zones whose EVE weights come from another EVE body than the zone table's, by name
    if set(zfrom) - {z['name'] for z in JZ['zones']} or set(zfrom.values()) - {'eve-ref', 'eve-body'}: sys.exit(f'joints.from names no zone or source: {zfrom}')
    for z in JZ['zones']: z['from'] = zfrom.get(z['name'], z['from'])
    me = body.data; nv = len(me.vertices); kco = np.zeros(nv * 3); me.vertices.foreach_get('co', kco); kco = kco.reshape(-1, 3)
    kue = kco @ C3 * 100.0
    lv = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', lv)
    cn = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get('vector', cn)
    kn = np.zeros((nv, 3)); np.add.at(kn, lv, cn.reshape(-1, 3))
    kdj = KDTree(nv)
    for i, p in enumerate(kco): kdj.insert(p, i)
    kdj.balance(); rep = np.array([min(j for _, j, _ in kdj.find_range(p, 1e-5)) for p in kco])   # one spot, one normal
    members = collections.defaultdict(list)
    for i, r in enumerate(rep): members[r].append(i)
    sn = np.zeros((nv, 3)); np.add.at(sn, rep, kn); kn = sn[rep] @ C3; kn /= np.maximum(np.linalg.norm(kn, axis=1, keepdims=True), 1e-9)
    SRC = {}
    for key, (W0, g, slots_ok) in {'eve-ref': (E01W, E01G, None), 'eve-body': (E08W, E08G, JZ['eve_body_slots'])}.items():
        if not any(z['from'] == key for z in JZ['zones']): continue
        fco, fws, miss = fit_eve(W0, g); tris, tsl = glb_tris(g)
        if slots_ok is not None:
            names = [g[0]['materials'][p['material']]['name'] for p in g[0]['meshes'][0]['primitives']]
            tris = tris[np.isin(tsl, [i for i, n in enumerate(names) if n in slots_ok])]
        nrm = np.cross(fco[tris[:, 1]] - fco[tris[:, 0]], fco[tris[:, 2]] - fco[tris[:, 0]])
        vn = raw(g, 'NORMAL').astype(float); vn = np.stack([vn[:, 0], vn[:, 2], vn[:, 1]], 1)   # glb axes to UE axes
        nrm *= np.sign(np.einsum('ij,ij->i', nrm, vn[tris].sum(1)))[:, None]                    # outward, as her normals
        nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)
        wd = [dict(w) for w in fws]
        SRC[key] = (fco, wd, tris, nrm)
        log(f'joints: {key} fitted onto the new joints, main joints off by {miss:.4f} cm, {len(tris)} triangles')
        if miss > 0.01: FAIL.append(f'joints: {key} main joints off by {miss:.4f} cm after the fit')
    acc_t = [collections.defaultdict(float) for _ in range(nv)]; acc_f = np.zeros(nv); acc_d = np.zeros(nv); F = np.zeros(nv)
    for z0 in JZ['zones']:
        if z0['name'] in zoff: log(f'joints: zone {z0["name"]} off by the map, her own weights stay'); continue
        for x in (('L', 'R') if 'X' in z0['joint'] else ('',)):
            z = json.loads(json.dumps(z0).replace('-X-', f'-{x}-')); name = z['name'].replace('X', x)
            fco, wd, tris, nrm = SRC[z['from']]; groups = set(z['groups'])
            J = NW[z['joint']][:3, 3]; ax = [unit_ for unit_ in ((NW[e][:3, 3] - J) / np.linalg.norm(NW[e][:3, 3] - J) for e in z['ends'])]
            d = np.maximum(np.linalg.norm(kue - J, axis=1) - z['radius_cm'], 0.0)
            for u in ax: d = np.maximum(d, (kue - J) @ u)
            share = np.array([sum(w for b_, w in ws.items() if group(b_) in groups) for ws in BW])
            f = smoothstep((share - 0.3) / 0.4) * (1 - smoothstep((d - z['full_cm']) / (z['fade_cm'] - z['full_cm']))) * (1 - hold)
            if z.get('exclude'):   # skin mostly on these main bones stays hers (the shoulder zone stops at the neck)
                ex = np.array([sum(w for b_, w in ws.items() if group(b_) in z['exclude']) for ws in BW]); f *= 1 - smoothstep((ex - 0.05) / 0.25)
            f[np.isin(BVS, list(jslots))] = 0.0
            tg = np.array([sum(w for b_, w in wd[v].items() if group(b_) in groups) for v in range(len(wd))])
            tside = np.array([side(wd[v]) for v in range(len(wd))])
            ok = tg[tris].mean(1) >= 0.5; zt = np.nonzero(ok)[0]
            ts = np.array(['L' if (tside[t] == 'L').sum() >= 2 else 'R' if (tside[t] == 'R').sum() >= 2 else 'C' for t in tris[zt]])
            bvh = BVHTree.FromPolygons([tuple(p) for p in fco], [tuple(t) for t in tris[zt]])
            dist, nofit, n_in = [], 0, 0
            for vi in np.nonzero(f > 1e-4)[0]:
                if rep[vi] != vi: continue   # computed once per spot
                p = kue[vi]; first = bvh.find_nearest(p)
                if first[0] is None: nofit += 1; f[vi] = 0; continue
                sv = side(BW[vi]); best = loose = None
                for loc, _, ti, dd in bvh.find_nearest_range(p, first[3] + 4.0):
                    t = zt[ti]
                    if sv != 'C' and ts[ti] not in (sv, 'C'): continue
                    if loose is None or dd < loose[2]: loose = (np.array(loc), t, dd)
                    if nrm[t] @ kn[vi] < 0.3: continue   # the inner knee must not take the outer knee
                    if best is None or dd < best[2]: best = (np.array(loc), t, dd)
                if best is None: best = loose; nofit += 1   # an inner layer of cloth faces in: nearest on her side
                if best is None: f[vi] = 0; continue
                a_, b2, c_ = fco[tris[best[1]]]; v0, v1, v2 = b2 - a_, c_ - a_, best[0] - a_
                d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1; den = d00 * d11 - d01 * d01
                bv = (d11 * d20 - d01 * d21) / den; bw_ = (d00 * d21 - d01 * d20) / den; bc = (1 - bv - bw_, bv, bw_)
                t_ = collections.defaultdict(float)
                for k, vx in zip(bc, tris[best[1]]):
                    for b_, w in wd[vx].items():
                        if b_ not in jskip and b_ not in jkeep: t_[b_] += max(k, 0.0) * w
                tot = sum(t_.values()); kept = {b_: w for b_, w in BW[vi].items() if b_ in jkeep}; sk = sum(kept.values())
                t_ = {b_: w / tot * (1 - sk) for b_, w in t_.items()}
                for b_, w in kept.items(): t_[b_] = t_.get(b_, 0) + w
                for vj in members[vi]:
                    for b_, w in t_.items(): acc_t[vj][b_] += f[vj] * w
                    acc_f[vj] += f[vj]; acc_d[vj] += f[vj] * z.get('diffuse_cm2', JZ['diffuse_cm2']); F[vj] = max(F[vj], f[vj])
                dist.append(best[2]); n_in += f[vi] >= 1 - 1e-6
            dist = np.array(dist or [0.0])
            log(f'joints: {name} from {z["from"]}: {int((f > 1e-4).sum())} vertices ({n_in} spots fully), '
                f'distance to EVE median {np.median(dist):.2f} cm, p95 {np.percentile(dist, 95):.2f} cm, {nofit} spots without a match '
                f'facing their way (nearest on their side taken)')
    # nearest points jump where her skin lies far from EVE's: the EVE weights and the blend are spread over her skin by
    # heat diffusion over the joint zones (one spot, one node), a blur of about sqrt(2 t) cm whatever her mesh density
    zv = np.nonzero(acc_f > 0)[0]; nodes = np.unique(rep[zv]); ni = {r: k for k, r in enumerate(nodes)}
    bn = sorted({b_ for vi in zv for b_ in acc_t[vi]}); bc = {b_: k for k, b_ in enumerate(bn)}
    X = np.zeros((len(nodes), len(bn) + 1))
    for r in nodes:
        for b_, w in acc_t[r].items(): X[ni[r], bc[b_]] = w / acc_f[r]
        X[ni[r], -1] = F[r]
    ed = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', ed); ed = rep[ed.reshape(-1, 2)]
    ed = ed[np.isin(ed[:, 0], nodes) & np.isin(ed[:, 1], nodes) & (ed[:, 0] != ed[:, 1])]
    ed = np.unique(np.sort(np.searchsorted(nodes, ed), axis=1), axis=0)
    ns = np.array([side({bn[k]: X[i, k] for k in np.nonzero(X[i, :-1])[0]}) for i in range(len(nodes))])
    ed = ed[~(((ns[ed[:, 0]] == 'L') & (ns[ed[:, 1]] == 'R')) | ((ns[ed[:, 0]] == 'R') & (ns[ed[:, 1]] == 'L')))]   # no spread across the middle
    Y, its, res = diffuse(kue[nodes], ed, X, acc_d[nodes] / acc_f[nodes])
    log(f'joints: weights spread over {len(nodes)} spots and {len(ed)} edges, t {JZ["diffuse_cm2"]} cm2 (zones may set their own), '
        f'{its} steps, residual {res:.1e}')
    if res > 1e-6: FAIL.append(f'joints: the weight spread did not converge (residual {res:.1e})')
    for vi in zv:
        y = Y[ni[rep[vi]]]; f_ = float(np.clip(y[-1], 0, 1)); tw = np.clip(y[:-1], 0, None); tw /= tw.sum()
        new = collections.defaultdict(float)
        for k in np.nonzero(tw > 1e-5)[0]: new[bn[k]] += f_ * tw[k]
        for b_, w in BW[vi].items(): new[b_] += (1 - f_) * w
        BW[vi] = dict(new); F[vi] = f_
    # left against right: each zone vertex takes the mean of its weights and those of the vertex at its mirror place
    # (bone sides swapped), so both legs and both arms bend alike
    LAT = NW['Bip001-L-UpperArm'][:3, 3] - NW['Bip001-R-UpperArm'][:3, 3]; LAT /= np.linalg.norm(LAT); c0 = NW['Bip001-Pelvis'][:3, 3]
    mir = kue - 2 * ((kue - c0) @ LAT)[:, None] * LAT; kdm = KDTree(nv)
    for i, p in enumerate(kue): kdm.insert(p, i)
    kdm.balance(); sw = lambda b_: b_.replace('-L-', '-#-').replace('-R-', '-L-').replace('-#-', '-R-'); dif = []
    snap = [dict(w) for w in BW]; touched = set(zv.tolist())
    for vi in np.nonzero(F > 0)[0]:
        _, vj, dd = kdm.find(mir[vi])
        if dd > 0.05: continue
        for a_, b2 in ((vi, vj), (vj, vi)):   # both sides, also when only one of them lies in a zone
            new = collections.defaultdict(float)
            for b_, w in snap[a_].items(): new[b_] += w / 2
            for b_, w in snap[b2].items(): new[sw(b_)] += w / 2
            for m_ in members[rep[a_]]: BW[m_] = dict(new); touched.add(int(m_))   # every vertex of the spot
    paired = len(touched) - len(zv)
    # her kept bones get back the weight they had before the zones; the zone weights share the rest
    for vi in touched:
        k0 = {b_: w for b_, w in BW0[vi].items() if b_ in jkeep}; rest_ = {b_: w for b_, w in BW[vi].items() if b_ not in jkeep}
        r = sum(rest_.values()); s_ = 1 - sum(k0.values())
        if r <= 1e-9: BW[vi] = dict(BW0[vi]); continue
        BW[vi] = {**{b_: w * s_ / r for b_, w in rest_.items()}, **k0}
    log(f'joints: zone vertices took the mean with their mirror vertex ({paired} mirror vertices outside the zones too); '
        f'kept bones {sorted(jkeep)} restored')
    for vi in np.nonzero(F > 0.5)[0]:
        _, vj, dd = kdm.find(mir[vi])
        if dd > 0.05: continue
        a_, b2 = BW[vi], {sw(k): w for k, w in BW[vj].items()}
        dif.append(max(abs(a_.get(k, 0) - b2.get(k, 0)) for k in set(a_) | set(b2)))
    dif = np.array(dif or [0.0])
    log(f'joints: {int((F > 0).sum())} body vertices changed, {int((F >= 1 - 1e-6).sum())} fully; left against right on '
        f'{len(dif)} mirror pairs: weight difference p95 {np.percentile(dif, 95):.4f}, max {dif.max():.4f}')
    for vi in np.nonzero(F > 0)[0]:
        bad = [b_ for b_ in BW[vi] if b_ in jskip or b_ not in EI]
        if bad: FAIL.append(f'joints: vertex {vi} carries {bad}'); break

# ---- hair (--hair): the map's slot leaves the body and becomes its own mesh on an SB hair rig's skeleton ----
SPEC = {p: dict(MAP[p]) for p in PARTS}
ROWS = {'body': np.arange(len(BW)), 'face': np.arange(len(FW))}   # glb vertex of each mesh vertex
def keep_only(ob, keep, rows, part, before):
    bm = bmesh.new(); bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context='VERTS')
    bm.to_mesh(ob.data); bm.free()
    co = np.zeros(len(ob.data.vertices) * 3); ob.data.vertices.foreach_get('co', co)
    if len(co) != 3 * len(rows) or np.abs(co.reshape(-1, 3) - before[rows]).max() > 1e-6:
        FAIL.append(f'{part}: the cut changed the vertex order')
def ue_rotator(pitch, yaw, roll):
    """FRotationTranslationMatrix (UE 4.26 RotationTranslationMatrix.h), turned into the column form used here."""
    p, y, r = np.radians([pitch, yaw, roll]); SP, CP, SY, CY, SR, CR = np.sin(p), np.cos(p), np.sin(y), np.cos(y), np.sin(r), np.cos(r)
    M = np.eye(4); M[:3, :3] = np.array([[CP * CY, CP * SY, SP], [SR * SP * CY - CR * SY, SR * SP * SY + CR * CY, -SR * CP],
                                         [-(CR * SP * CY + SR * SY), CY * SR - CR * SP * SY, CR * CP]]).T
    return M
if HAIR:
    # 'from' is one body slot or a list of them (Roxanne: her hair and the hoses cut out of her armour slot)
    froms = [HAIR['from']] if isinstance(HAIR['from'], str) else list(HAIR['from'])
    bslot = [s for s, _ in MAP['body']['slots']]; hs = sorted(bslot.index(s) for s in froms); hm = np.isin(BVS, hs)
    if [s for s, _ in HAIR['slots']] != [bslot[i] for i in hs]: FAIL.append(f'hair: slots {HAIR["slots"]} are not {froms} in body order')
    hair = body.copy(); hair.data = body.data.copy(); bpy.context.scene.collection.objects.link(hair)
    ROWS['body'], ROWS['hair'] = np.nonzero(~hm)[0], np.nonzero(hm)[0]
    before = np.zeros(len(body.data.vertices) * 3); body.data.vertices.foreach_get('co', before); before = before.reshape(-1, 3)
    keep_only(body, ~hm, ROWS['body'], 'body', before); keep_only(hair, hm, ROWS['hair'], 'hair', before)
    BW = [BW[i] for i in ROWS['body']]; BLENDV = BLENDV[ROWS['body']]
    for i in reversed(hs): body.data.materials.pop(index=i)   # faces of later slots move down one slot
    for i in reversed(range(len(bslot))):
        if i not in hs: hair.data.materials.pop(index=i)
    SPEC['body']['slots'] = [s for s in MAP['body']['slots'] if s[0] not in froms]
    SPEC['hair'] = {'asset': HAIR['asset'], 'slots': HAIR['slots'], 'uv_sets': HAIR['uv_sets']}
    log(f'hair: slots {froms} cut out of the body, {len(ROWS["hair"])} vertices')

    hj = [e for e in json.load(open(arg('--hair-skeleton'))) if e.get('Type') == 'Skeleton'][0]['ReferenceSkeleton']
    HN = [b['Name'] for b in hj['FinalRefBoneInfo']]; HPI = [b['ParentIndex'] for b in hj['FinalRefBoneInfo']]; HI = {n: i for i, n in enumerate(HN)}
    T = np.linalg.inv(NW[HAIR['socket']] @ ue_rotator(*HAIR['rotation']))   # body space -> hair component space
    D4 = np.eye(4)                                                             # variant B: her head's move onto the new head
    if VB:
        ho = owners(next(iter(HAIR['root'])))
        if list(ho.values()) != [1.0]: FAIL.append(f'hair: her head bone follows {dict(ho)}')
        R, K, N = affine(next(iter(ho))); D4[:3, :3] = R; D4[:3, 3] = N - R @ K
    hkids = collections.defaultdict(list)
    for i, p in enumerate(HPI):
        if p >= 0: hkids[HN[p]].append(HN[i])   # bone index order: the first child is the one KawaiiPhysics aims at
    target, share = {}, {k: {v: 1.0} for k, v in HAIR['root'].items()}
    def rig_chain(nr):
        npth = [nr]
        while hkids[npth[-1]]: npth.append(hkids[npth[-1]][0])
        if HPI[HI[nr]] < 0 or HN[HPI[HI[nr]]] not in HAIR['root'].values(): FAIL.append(f'hair: {nr} does not hang from the root bone')
        return npth
    def own(npth):   # the rig chain's own bone lengths, as arc lengths from its first bone
        return np.concatenate([[0.0], np.cumsum([np.linalg.norm(ref_local(hj, HI[n])[0]) for n in npth[1:]])])
    # A chain is "her bone": "rig chain root", or {"to": root, "own_length": true, "also": {"to": root, "share": s}}.
    # own_length: the rig chain keeps its bone lengths from her first joint; her strand past its end goes to its last bone.
    # also: a second rig chain at its own lengths on the top of her strand takes share s of the weight it spans.
    # With "whole": true in also, the second chain is laid at equal arc lengths on all of her strand and takes share s of it
    # below its root bone's span.
    for kr, spec in HAIR['chains'].items():
        c = {'to': spec} if isinstance(spec, str) else spec; nr = c['to']; al = c.get('also')
        if kr not in KB or nr not in HI or (al and al['to'] not in HI): FAIL.append(f'hair: chain {kr} -> {spec} names a missing bone'); continue
        kp, npth = her_chain(kr, 'hair'), rig_chain(nr)
        if len(npth) < 2 or len(kp) < 2: FAIL.append(f'hair: {kr} or {nr} is a single bone'); continue
        pts = np.array([(T @ np.append(pose_point(k, KBW[k][:3, 3]), 1.0))[:3] for k in kp]); L = arc(pts)[-1]
        t = own(npth) if c.get('own_length') else None
        if t is not None and t[-1] > L: FAIL.append(f'hair: {nr} ({t[-1]:.1f} cm) is longer than her strand {kr} ({L:.1f} cm)'); continue
        tp, sh, L = lay(pts, kp, npth, t); target.update(tp)
        if al:
            ap = rig_chain(al['to']); ta = None if al.get('whole') else own(ap)
            if ta is not None and ta[-1] > L: FAIL.append(f'hair: {al["to"]} ({ta[-1]:.1f} cm) is longer than her strand {kr} ({L:.1f} cm)'); continue
            tq, sq, _ = lay(pts, kp, ap, ta, top=ta is not None); target.update(tq); f = float(al['share'])
            if ta is None:   # whole: the second chain's root does not move (SB's rigs weight theirs near 0); its span stays on the first chain
                sq = {k: {n: x for n, x in v.items() if n != ap[0]} for k, v in sq.items()}
            for k in kp:
                inside = sum(sq[k].values())
                sh[k] = {**{n: x * (1 - f * inside) for n, x in sh[k].items()}, **{n: x * f for n, x in sq[k].items()}}
        share.update(sh)
        log(f'hair: {kr} ({len(kp)} bones, {L:.1f} cm) on {nr} ({len(npth)} bones' + (f', its own {t[-1]:.1f} cm' if t is not None else '') + ')'
            + ((f', {al["share"]} of its top {ta[-1]:.1f} cm on {al["to"]}' if ta is not None else f', {al["share"]} of all of it on {al["to"]}')
               if al else ''))
    RW = raw_weights(KBG); HWT = []; bad = collections.Counter()
    for vi in ROWS['hair']:
        acc = collections.defaultdict(float)
        for k, w in RW[vi]:
            if k not in share: bad[k] += 1; continue
            for n, f in share[k].items(): acc[n] += w * f
        HWT.append(dict(acc))
    for k, c in bad.items(): FAIL.append(f'hair: {c} weights on {k}, which no chain or root of the hair map holds')
    if VB:   # the hair was posed with her weights; one rigid move keeps it equal to source_to_mesh
        for k in {k for vi in ROWS['hair'] for k, _ in RW[vi]}:
            if dict(owners(k)) != dict(owners(next(iter(HAIR['root'])))): FAIL.append(f'hair: {k} does not follow her head')
    WF = HAIR.get('weights_from')
    if WF:   # the rig's other bones sit where its mesh's ref pose has them (that mesh's frame), moved by the same fit
        if '--hair-mesh' not in A: sys.exit('the hair map has weights_from: pass the rig mesh glb with --hair-mesh')
        RL0, RW0, hg = glb_joints(arg('--hair-mesh')); fit = np.array(WF['fit'], float)
        off = [n for i, n in enumerate(HN) if HPI[i] >= 0 and n not in target and n not in RW0]
        for i, n in enumerate(HN):
            if HPI[i] >= 0 and n not in target and n in RW0: target[n] = fit[:, :3] @ RW0[n][:3, 3] + fit[:, 3]
        if off: log(f'hair: {len(off)} rig bones are not in the rig mesh and keep the skeleton offsets (no weight lands on them): {off}')
    HW, HBONES = {}, []
    for i, n in enumerate(HN):   # rotations and scales stay the rig's; chain bones move onto her strands
        t, q, s = ref_local(hj, i); pn = HN[HPI[i]] if HPI[i] >= 0 else None; src = 'skeleton'
        if pn is None and WF and WF.get('root_from_mesh'):   # the rig mesh's root turn: its limits sit on the head as on the rig mesh
            q = tuple(float(x) for x in RL0[n][1][1]); src = 'rig mesh'
        if n in target: t = (np.linalg.inv(HW[pn]) @ np.append(target[n], 1.0))[:3]
        HW[n] = (HW[pn] if pn else np.eye(4)) @ trs(t, q, s)
        HBONES.append({'name': n, 'parent': pn, 't': [float(x) for x in t], 'q': [float(x) for x in q], 's': [float(x) for x in s],
                       'source': src, 'rule': 'character position' if n in target else src,
                       'world': [float(x) for x in HW[n][:3, 3]], 'kaya': [float(x) for x in target[n]] if n in target else None})
    log('hair bones', len(HN), '; on her strands', len(target))
    me = hair.data; R = C3 @ T[:3, :3] @ C3; Mb = Matrix.Identity(4)
    for r in range(3):
        for c in range(3): Mb[r][c] = R[r, c]
    Mb.translation = Vector(C3 @ T[:3, 3] / 100.0)
    n0 = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get('vector', n0)
    me.transform(Mb)
    n1 = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get('vector', n1)
    de = np.abs(n1.reshape(-1, 3) - n0.reshape(-1, 3) @ R.T).max(1); dn, d999 = float(de.max()), float(np.percentile(de, 99.9))
    log(f'hair: moved into the hair component space, largest normal error {dn:.6f}, p99.9 {d999:.6f}, '
        f'loops over 1e-3: {int((de > 1e-3).sum())} of {len(de)}')
    # same bounds as the rest pose: single loops lose up to 1e-2 in the 16-bit custom normal storage
    if dn > 1e-2 or d999 > 1e-3: FAIL.append(f'hair: normals did not turn with the mesh (max {dn}, p99.9 {d999})')
    if WF:   # hair with no strand bones of its own: a vertex held by her root bone alone takes the rig mesh's weights
        src = raw_co(hg) @ C3 * 100.0 @ fit[:, :3].T + fit[:, 3]; sws = raw_weights(hg)
        kd = KDTree(len(src))
        for i, p in enumerate(src): kd.insert(p, i)
        kd.balance()
        hco = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('co', hco); hco = hco.reshape(-1, 3) @ C3 * 100.0
        roots = set(HAIR['root']); got, dist, moving = 0, [], 0
        for vi, row in enumerate(ROWS['hair']):
            if not {k for k, _ in RW[row]} <= roots: continue
            acc = collections.defaultdict(float); tot = 0.0; near = kd.find_n(hco[vi], WF.get('neighbours', 8))
            for _, i, d in near:   # inverse distance over the nearest rig mesh vertices
                f = 1.0 / max(d, 1e-3); tot += f
                for b_, w in sws[i]: acc[b_] += f * w
            HWT[vi] = {b_: w / tot for b_, w in acc.items()}; got += 1; dist.append(near[0][2])
            moving += HWT[vi].get(HAIR['root'][next(iter(roots))], 0.0) < 0.999
        for b_ in {b_ for ws in sws for b_, _ in ws} - set(HI): FAIL.append(f'hair: the rig mesh weights {b_}, not a rig bone')
        dist = np.array(dist or [0.0])
        log(f'hair: {got} vertices take the rig mesh weights ({len(src)} vertices, fit scale {np.cbrt(np.linalg.det(fit[:, :3])):.4f}), '
            f'distance to it p50 {np.median(dist):.2f} p95 {np.percentile(dist, 95):.2f} max {dist.max():.2f} cm; {moving} move with a chain')
    harm = bpy.data.objects.new('HairArmature', bpy.data.armatures.new('HairArmature'))
    bpy.context.scene.collection.objects.link(harm); bpy.context.view_layer.objects.active = harm
    bpy.ops.object.mode_set(mode='EDIT'); eb = {}
    for i, n in enumerate(HN):   # bone index order keeps each bone's first child first in the FBX and the import
        b = harm.data.edit_bones.new(n); b.length = 0.02
        if HPI[i] >= 0: b.parent = eb[HN[HPI[i]]]
        b.matrix = bl_matrix(HW[n]); eb[n] = b
    bpy.ops.object.mode_set(mode='OBJECT')

# ---- weight smoothing (map 'smooth'): each vertex moves toward its neighbours' mean, which spreads sharp weight steps ----
def smooth(ob, ws, it, lam, part, keep=None):
    """Vertices at one spot (UV and normal splits) are smoothed as one, so they keep equal weights and the skin stays shut.
keep: a mask of vertices that keep their own weights.
"""
    me = ob.data; nv = len(me.vertices); co = np.zeros(nv * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    kd = KDTree(nv)
    for i, p in enumerate(co): kd.insert(p, i)
    kd.balance(); rep = np.array([min(j for _, j, _ in kd.find_range(p, 1e-5)) for p in co])   # 0.001 cm, Blender m
    ed = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', ed); ed = rep[ed.reshape(-1, 2)]
    ed = np.unique(np.sort(ed[ed[:, 0] != ed[:, 1]], axis=1), axis=0)
    names = sorted({b_ for w in ws for b_ in w}); col = {b_: i for i, b_ in enumerate(names)}
    W = np.zeros((nv, len(names)))
    for vi, w in enumerate(ws):
        for b_, x in w.items(): W[vi, col[b_]] = x
    r, cnt = np.unique(rep, return_counts=True); grp = r[cnt > 1]
    differ = int(sum(np.abs(W[rep == g] - W[g]).max() > 1e-4 for g in grp))
    log(f'  smooth {part}: {nv - len(r)} vertices share a spot with another ({len(grp)} spots, {differ} with unequal weights before)')
    S = np.zeros((nv, len(names))); np.add.at(S, rep, W); W = S[r] / cnt[:, None]   # one row per spot, mean of its vertices
    ri = np.searchsorted(r, rep); ed = np.searchsorted(r, ed)
    deg = np.bincount(ed.ravel(), minlength=len(r)).astype(float)[:, None]; has = deg[:, 0] > 0
    la = np.full((len(r), 1), lam)
    held = np.array([sum(x for b_, x in w.items() if b_ in CHW) > 0.5 for w in ws], bool)   # a skirt panel keeps its own chain
    if part == 'body' and BLEND: held |= BLENDV > 0.5   # a panel that shares its weight with a rest bone too
    if held.any(): la[np.searchsorted(r, rep[held])] = 0.0; log(f'  smooth {part}: {int(held.sum())} vertices on the chains keep their weights')
    if keep is not None and keep.any(): la[np.searchsorted(r, rep[keep])] = 0.0; log(f'  smooth {part}: {int(keep.sum())} vertices near the face keep their weights')
    for _ in range(it):
        nb = np.zeros_like(W); np.add.at(nb, ed[:, 0], W[ed[:, 1]]); np.add.at(nb, ed[:, 1], W[ed[:, 0]])
        W[has] = (1 - la[has]) * W[has] + la[has] * nb[has] / deg[has]
    W = W[ri]
    return [{names[c]: float(W[vi, c]) for c in np.nonzero(W[vi] > 1e-4)[0]} for vi in range(nv)]
SM = MAP.get('smooth')
if SM:
    near = None
    if FACE and SM.get('keep_near_face_cm'):   # the body skin under the face border keeps its own weights (neck seam pairs)
        kdf = KDTree(len(face.data.vertices))
        for v in face.data.vertices: kdf.insert(v.co, v.index)
        kdf.balance(); near = np.array([kdf.find(v.co)[2] * 100.0 <= SM['keep_near_face_cm'] for v in body.data.vertices], bool)
    BW = smooth(body, BW, SM['iterations'], SM['factor'], 'body', near)
    if FACE: FW = smooth(face, FW, SM['iterations'], SM['factor'], 'face')
    log(f'weights smoothed: {SM["iterations"]} passes at {SM["factor"]}')

# ---- neck seam (map 'neck_seam'): face vertices over the body's neck take the body's weights, so both layers move as one ----
NS = MAP.get('neck_seam')
if NS and FACE:
    kdb = KDTree(len(body.data.vertices))
    for v in body.data.vertices: kdb.insert(v.co, v.index)
    kdb.balance(); f0, f1 = NS['full_cm'], NS['fade_cm']; n_full = n_fade = 0
    for v in face.data.vertices:
        _, bi, d = kdb.find(v.co); d *= 100.0
        a = 1.0 if d <= f0 else max(0.0, (f1 - d) / (f1 - f0))
        if a <= 0: continue
        new = collections.defaultdict(float)
        for b_, w in BW[bi].items(): new[b_] += a * w
        for b_, w in FW[v.index].items(): new[b_] += (1 - a) * w
        FW[v.index] = dict(new); n_full += a == 1.0; n_fade += a < 1.0
    log(f'neck seam: {n_full} face vertices take the body weights, {n_fade} blend to their own ({f0} to {f1} cm)')

# ---- write the meshes ----
def finish(ob, ws, part, g, armature):
    me = ob.data; slots = SPEC[part]['slots']
    for mo in list(ob.modifiers): ob.modifiers.remove(mo)
    ob.parent = armature; ob.matrix_world = Matrix.Identity(4)
    mo = ob.modifiers.new('Armature', 'ARMATURE'); mo.object = armature
    ob.vertex_groups.clear(); vg = {}; lost = []
    for vi, w in enumerate(ws):
        top = dict(sorted(w.items(), key=lambda x: -x[1])[:MAXINF])
        for b, x in w.items():   # a dropped bone's weight goes to the nearest kept bone above it, which carries it closest
            if b in top: continue
            a = b
            while a in EI and EP[EI[a]] >= 0 and a not in top: a = EN[EP[EI[a]]]
            if a in top: top[a] += x
        tot = sum(top.values()); lost.append(1 - tot / (sum(w.values()) or 1.0))
        for b, x in top.items():
            if b not in vg: vg[b] = ob.vertex_groups.new(name=b)
            vg[b].add([vi], x / tot, 'REPLACE')
    # vertex colours straight from the glb bytes: UE stores uint8(255 * value), so value = (byte + 0.5) / 255
    cols = raw(g, 'COLOR_0').astype(float)[ROWS[part]]
    if len(cols) != len(me.vertices): FAIL.append(f'{part}: {len(cols)} glb colours for {len(me.vertices)} vertices')
    for c in list(me.color_attributes): me.color_attributes.remove(c)
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    ca.data.foreach_set('color', ((cols + 0.5) / 255.0).ravel())
    lost = np.array(lost or [0.0])
    log(f'{part}: {MAXINF}-influence cap: {int((lost > 0.01).sum())} vertices lose over 1 % of their weight, max {lost.max() * 100:.2f} %')
    if lost.max() > 0.05:
        w = ws[int(lost.argmax())]; log(f'  {part} vertex {int(lost.argmax())}:', {b: round(x, 3) for b, x in sorted(w.items(), key=lambda x: -x[1])})
        FAIL.append(f'{part}: the {MAXINF}-influence cap drops {lost.max() * 100:.1f} % of a vertex weight')
    while len(me.uv_layers) > SPEC[part]['uv_sets']: me.uv_layers.remove(me.uv_layers[-1])
    for m in list(me.materials):
        if m: m.name = '_glb_' + m.name
    for i, (slot, _) in enumerate(slots):
        m = bpy.data.materials.get(slot) or bpy.data.materials.new(slot); me.materials[i] = m
    ob.name = me.name = SPEC[part]['asset']
    tri = collections.Counter(p.material_index for p in me.polygons)
    return {'verts': len(me.vertices), 'tris': len(me.polygons), 'tris_per_slot': [tri.get(i, 0) for i in range(len(slots))],
            'colors_unique': int(len(np.unique(cols, axis=0)))}
stats = {'body': finish(body, BW, 'body', KBG, arm)}; OBJ = {'body': (body, arm, set(EN))}
if FACE: stats['face'] = finish(face, FW, 'face', KFG, arm); OBJ['face'] = (face, arm, set(EN))
if HAIR: stats['hair'] = finish(hair, HWT, 'hair', KBG, harm); OBJ['hair'] = (hair, harm, set(HN))
for o in body_arms + face_arms: bpy.data.objects.remove(o)

# ---- self-check ----
for part, (ob, am, skel_names) in OBJ.items():
    me = ob.data; names = [g.name for g in ob.vertex_groups]
    for n in names:
        if n not in skel_names or n not in am.data.bones: FAIL.append(f'{part}: group {n} is not a bone of its skeleton and armature')
    for v in me.vertices:
        s = sum(g.weight for g in v.groups)
        if abs(s - 1) > 1e-4 or len(v.groups) > MAXINF: FAIL.append(f'{part}: vertex {v.index} sum {s:.5f} with {len(v.groups)} influences'); break
    if [m.name for m in me.materials] != [s for s, _ in SPEC[part]['slots']]: FAIL.append(f'{part}: material slots {[m.name for m in me.materials]}')
    if len(me.uv_layers) != SPEC[part]['uv_sets']: FAIL.append(f'{part}: {len(me.uv_layers)} UV sets')
    if not me.color_attributes: FAIL.append(f'{part}: no vertex colours')
keys = [k.name for k in face.data.shape_keys.key_blocks][1:] if FACE and face.data.shape_keys else []
if FACE:
    tn = KFG[0]['meshes'][0].get('extras', {}).get('targetNames') or []
    ntg = len(KFG[0]['meshes'][0]['primitives'][0].get('targets', []))
    if len(keys) != ntg or (tn and keys != tn): FAIL.append(f'face: {len(keys)} shape keys, glb has {ntg}')
for p in stats: stats[p]['shape_keys'] = keys if p == 'face' else []

# ---- FBX export (sbfbx_5, the settings gun mode uses) ----
sbd = os.path.join(arg('--sbfbx'), 'io_scene_fbx')
spec = importlib.util.spec_from_file_location('sbfbx5', os.path.join(sbd, '__init__.py'), submodule_search_locations=[sbd])
mod = importlib.util.module_from_spec(spec); sys.modules['sbfbx5'] = mod; spec.loader.exec_module(mod)
from sbfbx5 import export_fbx_bin
class Op:
    def report(self, t, m): log('REPORT', t, m)
class Ctx:
    def __init__(self, sel): self.selected_objects = sel
    def __getattr__(self, k): return getattr(bpy.context, k)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'rebind.blend'))
scn = bpy.context.scene; scn.unit_settings.scale_length = 0.01
sel = list(dict.fromkeys(o for part in OBJ.values() for o in part[:2]))   # each object once: a repeat crashes transform_apply
for o in {am for _, am, _ in OBJ.values()}: o.scale = (100, 100, 100)   # meshes are children: they follow, a scale on them too would make them 100x
bpy.context.view_layer.update()
with bpy.context.temp_override(selected_objects=sel, selected_editable_objects=sel, active_object=arm, object=arm):
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for part, (ob, am, _) in OBJ.items():
    zs = [(ob.matrix_world @ v.co).z for v in ob.data.vertices]
    if am is not arm:
        log(f'{part}: height {max(zs) - min(zs):.2f} cm after the x100')
        if not 10 < max(zs) - min(zs) < 200: FAIL.append(f'{part}: wrong scale after x100 (height {max(zs) - min(zs)})')
        continue
    top = max(zs); head = arm.data.bones['Bip001-Head'].head_local.z
    log(f'{part}: top {top:.2f} cm, Bip001-Head {head:.2f} cm after the x100')
    if not (50 < top < 300 and 50 < head < 300): FAIL.append(f'{part}: wrong scale after x100 (top {top}, head {head})')
gm = axis_conversion(to_forward='-Z', to_up='Y').to_4x4()
manifest = {'character': MAP['character'], 'dest': MAP['dest'], 'skeleton': '/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton',
            'rest': RESTMODE, 'bones': BONES, 'parts': {}}
if LENGTHS: manifest['lengths'] = {b['name']: b['kaya_len'] for b in BONES if b['name'] in LENGTHS}   # verify.py checks them
for part, (ob, am, _) in OBJ.items():
    path = os.path.join(OUT, SPEC[part]['asset'] + '.fbx')
    for o in {a for _, a, _ in OBJ.values()} - {am}: o.name = 'Unused_' + o.data.name
    am.name = 'Armature'   # UE 4.26 drops a Blender null named Armature, so no extra root bone
    export_fbx_bin.save(Op(), Ctx([am, ob]), filepath=path, use_selection=True, global_matrix=gm,
        apply_unit_scale=True, global_scale=1.0, apply_scale_options='FBX_SCALE_NONE', axis_up='Y', axis_forward='-Z',
        object_types={'ARMATURE', 'MESH'}, use_mesh_modifiers=False, add_leaf_bones=False, primary_bone_axis='Y',
        secondary_bone_axis='X', use_armature_deform_only=False, armature_nodetype='NULL', path_mode='AUTO',
        embed_textures=False, bake_anim=False, mesh_smooth_type='FACE', use_tspace=True, use_custom_props=False,
        colors_type='LINEAR', prioritize_active_color=False,
        stellar_blade_fix=am is arm, stellar_blade_skeleton='EVE', stellar_blade_show_log=False)   # sbfbx_5 knows EVE's mirrored bones only
    log('fbx', path, os.path.getsize(path))
    manifest['parts'][part] = dict(stats[part], asset=SPEC[part]['asset'], fbx=path, slots=SPEC[part]['slots'], uv_sets=SPEC[part]['uv_sets'],
                                   source=arg('--face' if part == 'face' else '--body'))
    if VB and part in BIND: manifest['parts'][part]['bind_positions'] = BIND[part]
    if MAP.get(part, {}).get('post_process_anim'):   # a suit AnimBP of the game, named on the mesh (the 'chains' move with it)
        manifest['parts'][part]['post_process_anim'] = MAP[part]['post_process_anim']
    if am is not arm:   # its own skeleton and bones; source_to_mesh takes a source vertex (UE cm) into this mesh
        manifest['parts'][part].update(skeleton=HAIR['skeleton'], bones=HBONES, source_to_mesh=(T @ D4).tolist(), socket=HAIR['socket'],
                                       rotation=HAIR['rotation'], anim_class=HAIR.get('anim_class'))
json.dump(manifest, open(os.path.join(OUT, 'manifest.json'), 'w'), indent=1)
log('stats', {p: {k: v for k, v in s.items() if k != 'shape_keys'} for p, s in stats.items()}, 'face shape keys', len(keys))
if FAIL:
    for f in FAIL[:40]: log('FAIL', f)
    log('SELF-CHECK FAILED', len(FAIL)); LOG.close(); sys.exit(1)
log('SELF-CHECK OK'); LOG.close()
