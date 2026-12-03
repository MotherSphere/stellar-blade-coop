# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# import_cook.py - imports the FBX files rebind.py wrote into an Unreal 4.26 project and cooks them for LinuxNoEditor.
#
#   python3 import_cook.py --engine ~/UE_4.26 --project <folder>/SB --manifest <rebind out>/manifest.json
#
# Run with plain Python, it is the driver: it makes a small content-only project named SB when the folder has none,
# then runs the editor headless twice, one process at a time, under nice and taskset: first itself inside the editor
# (-run=pythonscript, -nullrhi), then the cook commandlet on the dest folder (-COOKDIR; -DisableUnsolicitedPackages
# would skip cook directories, so the never-cook list below keeps the stand-ins out). The editor hangs at exit, so the
# driver kills the exact PID once the step's last line is written. It stops when less than 6 GB of memory is available
# or another Unreal editor runs. The old Saved/Cooked/LinuxNoEditor folder is deleted before the cook. The cook passes
# only when its log says "Success - 0 error(s)". Then unreal/refpatch.py writes the manifest's bone transforms into
# the cooked meshes.
#
# Inside the editor it makes stand-ins for what the meshes reference but the game already has: one material instance
# per material path and EVE's skeleton at /Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton (the first FBX
# imported without a skeleton under that folder). The project's DefaultGame.ini never cooks /Game/Art/Character/PC or
# /Game/Art/Character/NPC, so only the paths of the stand-ins reach the cooked meshes. Each mesh is imported on that
# skeleton into the manifest's dest folder with its own ref pose, morph targets and vertex colours. Its material slots
# are set from the manifest.
import os, sys, json, time, signal, shutil, subprocess

try:
    import unreal
except ImportError:
    unreal = None

DONE = 'IMPORT_COOK_STEP_DONE'
SKEL = '/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton'

def in_editor():
    man = json.load(open(os.environ['SBO_CHAR_MANIFEST']))
    logf = open(os.environ['SBO_CHAR_LOG'], 'w')
    def log(*a):
        s = ' '.join(str(x) for x in a); unreal.log(s); logf.write(s + '\n'); logf.flush()
    at = unreal.AssetToolsHelpers.get_asset_tools(); eal = unreal.EditorAssetLibrary
    try:
        for part in man['parts'].values():
            for _, path in part['slots']:
                if eal.does_asset_exist(path): continue
                folder, name = path.rsplit('/', 1)
                mi = at.create_asset(name, folder, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
                eal.save_loaded_asset(mi); log('stand-in material', path)

        def task(fbx, folder, name, skeleton):
            t = unreal.AssetImportTask()
            t.set_editor_property('filename', fbx); t.set_editor_property('destination_path', folder)
            t.set_editor_property('destination_name', name); t.set_editor_property('automated', True)
            t.set_editor_property('replace_existing', True); t.set_editor_property('save', True)
            o = unreal.FbxImportUI()
            o.set_editor_property('import_mesh', True); o.set_editor_property('import_as_skeletal', True)
            o.set_editor_property('mesh_type_to_import', unreal.FBXImportType.FBXIT_SKELETAL_MESH)
            o.set_editor_property('skeleton', skeleton); o.set_editor_property('create_physics_asset', False)
            o.set_editor_property('import_materials', False); o.set_editor_property('import_textures', False)
            o.set_editor_property('import_animations', False)
            d = o.get_editor_property('skeletal_mesh_import_data')
            for k, v in (('update_skeleton_reference_pose', False), ('use_t0_as_ref_pose', False), ('import_morph_targets', True),
                         ('preserve_smoothing_groups', True), ('import_meshes_in_bone_hierarchy', True),
                         ('normal_import_method', unreal.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS_AND_TANGENTS),
                         ('vertex_color_import_option', unreal.VertexColorImportOption.REPLACE), ('convert_scene', True),
                         ('force_front_x_axis', False), ('convert_scene_unit', False), ('import_uniform_scale', 1.0),
                         ('reorder_material_to_fbx_order', True)):
                d.set_editor_property(k, v)
            t.set_editor_property('options', o)
            at.import_asset_tasks([t])
            return list(t.get_editor_property('imported_object_paths'))

        # a reimport over an old mesh would add its slots again; the stand-in is made again from this run's armature
        folder = SKEL.rsplit('/', 1)[0]
        for old in [man['dest'] + '/' + p['asset'] for p in man['parts'].values()] + [folder + '/CH_P_EVE_01', SKEL]:
            if eal.does_asset_exist(old): eal.delete_asset(old); log('deleted old', old)
        first = list(man['parts'].values())[0]
        log('stand-in skeleton from', first['fbx'], task(first['fbx'], folder, 'CH_P_EVE_01', None))
        skel = unreal.load_asset(SKEL)
        if skel is None: raise Exception('the stand-in skeleton was not made at ' + SKEL)
        eal.save_directory(folder, only_if_is_dirty=False, recursive=True)
        for key, part in man['parts'].items():
            dest = man['dest'] + '/' + part['asset']
            log('import', key, part['fbx'], task(part['fbx'], man['dest'], part['asset'], skel))
            mesh = unreal.load_asset(dest)
            if mesh is None: raise Exception('import failed: ' + dest)
            if mesh.get_editor_property('skeleton') != skel: raise Exception(dest + ' is not on ' + SKEL)
            mats = list(mesh.get_editor_property('materials'))
            got = [str(m.get_editor_property('material_slot_name')) for m in mats]
            want = [s for s, _ in part['slots']]
            if got != want: raise Exception('%s slots %s, expected %s' % (dest, got, want))
            mesh.set_editor_property('materials', [unreal.SkeletalMaterial(material_interface=unreal.load_asset(p),
                                     material_slot_name=s) for s, p in part['slots']])
            mesh.set_editor_property('physics_asset', None)
            eal.save_loaded_asset(mesh, only_if_is_dirty=False)
            morphs = mesh.get_editor_property('morph_targets')
            log('mesh', dest, 'slots', want, 'morph targets', len(morphs))
        eal.save_directory(man['dest'], only_if_is_dirty=False, recursive=True)
        if not eal.does_asset_exist(SKEL): raise Exception('the stand-in skeleton is not on disk: ' + SKEL)
        log(DONE)
    except Exception:
        import traceback; log('ERROR', traceback.format_exc())
    logf.close()

def driver():
    a = sys.argv[1:]
    def arg(k):
        if k not in a: sys.exit('missing ' + k)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    engine, project, manifest = arg('--engine'), arg('--project'), arg('--manifest')
    man = json.load(open(manifest)); work = os.path.dirname(manifest)
    ed = os.path.join(engine, 'Engine/Binaries/Linux/UE4Editor-Cmd'); up = os.path.join(project, 'SB.uproject')
    if os.path.basename(project) != 'SB': sys.exit('the project folder must be named SB: the cooked tree is SB/Content = /Game')
    if not os.path.exists(up):
        os.makedirs(os.path.join(project, 'Config'), exist_ok=True); os.makedirs(os.path.join(project, 'Content'), exist_ok=True)
        json.dump({'FileVersion': 3, 'EngineAssociation': '', 'Category': '', 'Description': '',
                   'Plugins': [{'Name': 'PythonScriptPlugin', 'Enabled': True}, {'Name': 'EditorScriptingUtilities', 'Enabled': True}]},
                  open(up, 'w'), indent=1)
        open(os.path.join(project, 'Config/DefaultEngine.ini'), 'w').write(
            '[/Script/HardwareTargeting.HardwareTargetingSettings]\nTargetedHardwareClass=Desktop\nAppliedTargetedHardwareClass=Desktop\n'
            'DefaultGraphicsPerformance=Maximum\nAppliedDefaultGraphicsPerformance=Maximum\n\n'
            '[/Script/LinuxTargetPlatform.LinuxTargetSettings]\n!TargetedRHIs=ClearArray\n')
        open(os.path.join(project, 'Config/DefaultGame.ini'), 'w').write(
            '[/Script/UnrealEd.ProjectPackagingSettings]\n'
            '+DirectoriesToNeverCook=(Path="/Game/Art/Character/PC")\n+DirectoriesToNeverCook=(Path="/Game/Art/Character/NPC")\n')
        print('made project', up)

    def guard():
        if subprocess.run(['pgrep', '-x', 'UE4Editor'], capture_output=True).stdout or \
           subprocess.run(['pgrep', '-f', 'UE4Editor-Cmd'], capture_output=True).stdout:
            sys.exit('another Unreal editor runs: stop')
        avail = int([l for l in open('/proc/meminfo') if l.startswith('MemAvailable')][0].split()[1]) // 1024 // 1024
        if avail < 6: sys.exit('MemAvailable %d GB < 6 GB: stop' % avail)

    def run(cmd, logpath, done, env=None, limit=3600):
        guard()
        out = open(logpath, 'w')
        p = subprocess.Popen(['nice', '-n', '10', 'taskset', '-c', '3-7,11-15'] + cmd, stdout=out, stderr=subprocess.STDOUT,
                             env=dict(os.environ, **(env or {})), start_new_session=True)
        t0 = time.time(); ok = False
        while time.time() - t0 < limit:
            time.sleep(5)
            if done(): ok = True; time.sleep(5); break
            if p.poll() is not None: ok = done(); break
        if p.poll() is None: os.kill(p.pid, signal.SIGKILL); p.wait()
        out.close(); return ok

    ilog = os.path.join(work, 'ue_import.log')
    if os.path.exists(ilog): os.remove(ilog)
    def import_done():
        return os.path.exists(ilog) and ('\n' + DONE in open(ilog).read() or 'ERROR' in open(ilog).read())
    imported = run([ed, up, '-run=pythonscript', '-script=' + os.path.abspath(__file__), '-unattended', '-nullrhi', '-NoLogTimes', '-stdout'],
        os.path.join(work, 'ue_import_stdout.log'), import_done,
        env={'SBO_CHAR_MANIFEST': manifest, 'SBO_CHAR_LOG': ilog})
    text = open(ilog).read() if os.path.exists(ilog) else ''
    print(text)
    if not imported or DONE not in text: sys.exit('import failed, see ' + ilog)

    clog = os.path.join(work, 'ue_cook.log')
    rel = man['dest'].replace('/Game/', 'Content/', 1)
    def cook_done():
        s = open(clog, errors='replace').read() if os.path.exists(clog) else ''
        return 'Success - 0 error(s)' in s or 'Failure - ' in s or 'COMMANDLET' in s and 'exited' in s
    out_root = os.path.join(project, 'Saved', 'Cooked', 'LinuxNoEditor')
    if os.path.isdir(out_root): shutil.rmtree(out_root)
    cooked_ok = run([ed, up, '-run=cook', '-targetplatform=LinuxNoEditor', '-COOKDIR=' + os.path.join(project, rel), '-NoDefaultMaps',
         '-NoGameAlwaysCook', '-unattended', '-NoLogTimes', '-stdout'], clog, cook_done, limit=5400)
    tail = [l for l in open(clog, errors='replace').read().splitlines() if 'error' in l.lower() or 'Success' in l or 'Failure' in l]
    print('\n'.join(tail[-20:]))
    if not cooked_ok or 'Success - 0 error(s)' not in open(clog, errors='replace').read():
        sys.exit('cook failed, see ' + clog)
    cooked = os.path.join(project, 'Saved/Cooked/LinuxNoEditor/SB', rel)
    for part in man['parts'].values():
        f = os.path.join(cooked, part['asset'] + '.uasset')
        if not os.path.exists(f): sys.exit('not cooked: ' + f)
        print('cooked', f, os.path.getsize(f), os.path.getsize(f[:-6] + 'uexp'))
    leaked = [r for r, _, fs in os.walk(os.path.join(project, 'Saved/Cooked/LinuxNoEditor/SB/Content'))
              if fs and not r.startswith(cooked)]
    if leaked: sys.exit('stand-ins were cooked: %s' % leaked)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import refpatch
    for part in man['parts'].values(): refpatch.patch(os.path.join(cooked, part['asset'] + '.uasset'), man['bones'])
    print('COOK OK', cooked)

if unreal is not None and os.environ.get('SBO_CHAR_MANIFEST'): in_editor()
elif __name__ == '__main__': driver()
