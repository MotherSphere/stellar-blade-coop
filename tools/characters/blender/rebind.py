# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# rebind.py - Blender 5.x, background. Rebuilds one character's body and face on EVE's skeleton
# (/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton) and writes one FBX per mesh plus manifest.json.
#
#   blender -b --factory-startup --python-exit-code 1 -P rebind.py -- --body <glb> --face <glb>
#     --eve-skeleton <CH_P_EVE_01_Skeleton.json> --eve-body <CH_P_EVE_08.glb> --eve-ref <CH_P_EVE_01_Body.glb>
#     --map <maps/<id>.json> --sbfbx <folder holding io_scene_fbx of sbfbx_5> --out <folder>
#
# The glb and JSON inputs are eve-extract exports of the game's paks (export and json modes). Bones keep EVE's names,
# parents and local rotations (CH_P_EVE_08's mesh ref pose, else the skeleton's). Joint positions are the character's
# (variant A): a bone mapped from the character sits at her world position, the 8 breast bones of mode Skeleton keep
# EVE's local translation, any other EVE bone keeps EVE's local offset scaled by her limb ratio. Weights move by bone
# name and the map. EVE's breast and hip spring weights are copied from EVE's reference body, morphed onto her joints.
# The script ends with a self-check and exits 1 when it fails.
import bpy, sys, os, json, struct, importlib.util, collections
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree
from bpy_extras.io_utils import axis_conversion

A = sys.argv[sys.argv.index('--') + 1:]
def arg(k):
    if k not in A: sys.exit('missing ' + k)
    return A[A.index(k) + 1]
OUT = arg('--out'); os.makedirs(OUT, exist_ok=True)
LOG = open(os.path.join(OUT, 'rebind.log'), 'w')
def log(*a):
    s = ' '.join(str(x) for x in a); print(s); LOG.write(s + '\n'); LOG.flush()
MAP = json.load(open(arg('--map')))
FAIL = []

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
def sk_local(i):
    p = ref['FinalRefBonePose'][i]; r, t, s = p['Rotation'], p['Translation'], p['Scale3D']
    return (np.array([t['X'], t['Y'], t['Z']]), (r['X'], r['Y'], r['Z'], r['W']), np.array([s['X'], s['Y'], s['Z']]))
E08, _, _ = glb_joints(arg('--eve-body'))
E01, E01W, E01G = glb_joints(arg('--eve-ref'))
KB, KBW, KBG = glb_joints(arg('--body'))
KF, KFW, KFG = glb_joints(arg('--face'))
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

body, body_arms = import_glb(arg('--body')); face, face_arms = import_glb(arg('--face'))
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
fix_positions(body, KBG, 'body'); fix_positions(face, KFG, 'face')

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
BW, BVS = remap(body, 'body', KBG); FW, FVS = remap(face, 'face', KFG)

# ---- bones of the rebuilt armature ----
use = set(E08) | set(E01) | set(MAP['spring']['groups'])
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
    if p in KPOS:
        best = 0
        for c in KIDS[p]:
            le = np.linalg.norm(eve_local(c)[0][0])
            if c in KPOS and le > 1e-3 and le > best: best, r = le, np.linalg.norm(KPOS[c] - KPOS[p]) / le
    if r is None: r = ratio(EN[EP[EI[p]]]) if EP[EI[p]] >= 0 else 1.0
    _ratio[p] = r; return r
NW, BONES = {}, []
for n in ORDER:
    i = EI[n]; (tE, q, s), src = eve_local(n); pn = EN[EP[i]] if EP[i] >= 0 else None
    if pn is None: t, rule = tE, 'root'
    elif MODE[i].endswith('::Skeleton'): t, rule = sk_local(i)[0], 'mode Skeleton: EVE translation'
    elif n in KPOS: t, rule = (np.linalg.inv(NW[pn]) @ np.append(KPOS[n], 1.0))[:3], 'character position'
    elif np.linalg.norm(tE) < 1e-4: t, rule = np.zeros(3), 'zero offset'
    else: t, rule = tE * ratio(pn), f'EVE offset x {ratio(pn):.3f}'
    NW[n] = (NW[pn] if pn else np.eye(4)) @ trs(t, q, s)
    BONES.append({'name': n, 'parent': pn, 't': [float(x) for x in t], 'q': [float(x) for x in q], 's': [float(x) for x in s],
                  'source': src, 'rule': rule, 'world': [float(x) for x in NW[n][:3, 3]],
                  'kaya': [float(x) for x in KPOS[n]] if n in KPOS and rule == 'character position' else None})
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
f0, f1 = SP['fade_cm']; got = collections.Counter(); peak = collections.defaultdict(float)
for vi, v in enumerate(body.data.vertices):
    ws = BW[vi]
    if BVS[vi] in skip or not (set(ws) & only): continue
    near = kd.find_n(v.co, SP['neighbours'])
    d0 = near[0][2] * 100.0
    fade = 1.0 if d0 <= f0 else max(0.0, (f1 - d0) / (f1 - f0))
    if fade <= 0: continue
    sw = sum(1.0 / (d * 100.0 + 0.1) for _, _, d in near); acc = collections.defaultdict(float)
    for _, ei, d in near:
        for g, w in espring[ei].items(): acc[g] += w / (d * 100.0 + 0.1) / sw
    acc = {g: w * fade for g, w in acc.items() if w * fade > 1e-3}
    S = sum(acc.values())
    if S <= 0: continue
    if S > 1: acc = {g: w / S for g, w in acc.items()}; S = 1.0
    new = {b: w * (1 - S) for b, w in ws.items()}
    for g, w in acc.items(): new[g] = new.get(g, 0) + w; got[g] += 1; peak[g] = max(peak[g], w)
    BW[vi] = new
log('spring weights copied:', dict(got), 'peak', {g: round(w, 3) for g, w in peak.items()})

# ---- write the meshes ----
def finish(ob, ws, part, g):
    me = ob.data; slots = MAP[part]['slots']
    for mo in list(ob.modifiers): ob.modifiers.remove(mo)
    ob.parent = arm; ob.matrix_world = Matrix.Identity(4)
    mo = ob.modifiers.new('Armature', 'ARMATURE'); mo.object = arm
    ob.vertex_groups.clear(); vg = {}
    for vi, w in enumerate(ws):
        top = sorted(w.items(), key=lambda x: -x[1])[:4]; tot = sum(x for _, x in top)
        for b, x in top:
            if b not in vg: vg[b] = ob.vertex_groups.new(name=b)
            vg[b].add([vi], x / tot, 'REPLACE')
    # vertex colours straight from the glb bytes: UE stores uint8(255 * value), so value = (byte + 0.5) / 255
    cols = raw(g, 'COLOR_0').astype(float)
    if len(cols) != len(me.vertices): FAIL.append(f'{part}: {len(cols)} glb colours for {len(me.vertices)} vertices')
    for c in list(me.color_attributes): me.color_attributes.remove(c)
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    ca.data.foreach_set('color', ((cols + 0.5) / 255.0).ravel())
    while len(me.uv_layers) > MAP[part]['uv_sets']: me.uv_layers.remove(me.uv_layers[-1])
    for m in list(me.materials):
        if m: m.name = '_glb_' + m.name
    for i, (slot, _) in enumerate(slots):
        m = bpy.data.materials.get(slot) or bpy.data.materials.new(slot); me.materials[i] = m
    ob.name = me.name = MAP[part]['asset']
    tri = collections.Counter(p.material_index for p in me.polygons)
    return {'verts': len(me.vertices), 'tris': len(me.polygons), 'tris_per_slot': [tri.get(i, 0) for i in range(len(slots))],
            'colors_unique': int(len(np.unique(cols, axis=0)))}
stats = {'body': finish(body, BW, 'body', KBG), 'face': finish(face, FW, 'face', KFG)}
for o in body_arms + face_arms: bpy.data.objects.remove(o)

# ---- self-check ----
eve_names = set(EN)
for part, ob in (('body', body), ('face', face)):
    me = ob.data; names = [g.name for g in ob.vertex_groups]
    for n in names:
        if n not in eve_names or n not in arm_data.bones: FAIL.append(f'{part}: group {n} is not an EVE skeleton bone of the armature')
    for v in me.vertices:
        s = sum(g.weight for g in v.groups)
        if abs(s - 1) > 1e-4 or len(v.groups) > 4: FAIL.append(f'{part}: vertex {v.index} sum {s:.5f} with {len(v.groups)} influences'); break
    if [m.name for m in me.materials] != [s for s, _ in MAP[part]['slots']]: FAIL.append(f'{part}: material slots {[m.name for m in me.materials]}')
    if len(me.uv_layers) != MAP[part]['uv_sets']: FAIL.append(f'{part}: {len(me.uv_layers)} UV sets')
    if not me.color_attributes: FAIL.append(f'{part}: no vertex colours')
keys = [k.name for k in face.data.shape_keys.key_blocks][1:] if face.data.shape_keys else []
tn = KFG[0]['meshes'][0].get('extras', {}).get('targetNames') or []
ntg = len(KFG[0]['meshes'][0]['primitives'][0].get('targets', []))
if len(keys) != ntg or (tn and keys != tn): FAIL.append(f'face: {len(keys)} shape keys, glb has {ntg}')
stats['face']['shape_keys'] = keys; stats['body']['shape_keys'] = []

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
arm.scale = (100, 100, 100)   # the meshes are its children: they follow, a scale on them too would make them 100x
bpy.context.view_layer.update()
with bpy.context.temp_override(selected_objects=[arm, body, face], selected_editable_objects=[arm, body, face], active_object=arm, object=arm):
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for part, ob in (('body', body), ('face', face)):
    top = max((ob.matrix_world @ v.co).z for v in ob.data.vertices); head = arm.data.bones['Bip001-Head'].head_local.z
    log(f'{part}: top {top:.2f} cm, Bip001-Head {head:.2f} cm after the x100')
    if not (50 < top < 300 and 50 < head < 300): FAIL.append(f'{part}: wrong scale after x100 (top {top}, head {head})')
gm = axis_conversion(to_forward='-Z', to_up='Y').to_4x4()
manifest = {'character': MAP['character'], 'dest': MAP['dest'], 'skeleton': '/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton',
            'bones': BONES, 'parts': {}}
for part, ob in (('body', body), ('face', face)):
    path = os.path.join(OUT, MAP[part]['asset'] + '.fbx')
    export_fbx_bin.save(Op(), Ctx([arm, ob]), filepath=path, use_selection=True, global_matrix=gm,
        apply_unit_scale=True, global_scale=1.0, apply_scale_options='FBX_SCALE_NONE', axis_up='Y', axis_forward='-Z',
        object_types={'ARMATURE', 'MESH'}, use_mesh_modifiers=False, add_leaf_bones=False, primary_bone_axis='Y',
        secondary_bone_axis='X', use_armature_deform_only=False, armature_nodetype='NULL', path_mode='AUTO',
        embed_textures=False, bake_anim=False, mesh_smooth_type='FACE', use_tspace=True, use_custom_props=False,
        colors_type='LINEAR', prioritize_active_color=False,
        stellar_blade_fix=True, stellar_blade_skeleton='EVE', stellar_blade_show_log=False)
    log('fbx', path, os.path.getsize(path))
    manifest['parts'][part] = dict(stats[part], asset=MAP[part]['asset'], fbx=path, slots=MAP[part]['slots'], uv_sets=MAP[part]['uv_sets'],
                                   source=arg('--' + part))
json.dump(manifest, open(os.path.join(OUT, 'manifest.json'), 'w'), indent=1)
log('stats', {p: {k: v for k, v in s.items() if k != 'shape_keys'} for p, s in stats.items()}, 'face shape keys', len(keys))
if FAIL:
    for f in FAIL[:40]: log('FAIL', f)
    log('SELF-CHECK FAILED', len(FAIL)); LOG.close(); sys.exit(1)
log('SELF-CHECK OK'); LOG.close()
