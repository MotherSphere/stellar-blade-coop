# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# realm_pak_build.py - builds the realm bodies' pak zSBO_Realm_P (.utoc, .ucas and the small .pak): the AnimBP
# /Game/Mods/SBORealm/SBO_Realm_AnimBP on EVE's skeleton, made, cooked and packed headless with Unreal 4.26 on Linux.
#
#   SBO_REALM_OUT=<folder> python3 -I tools/realm/realm_pak_build.py --skeleton <folder> --retoc <retoc binary>
#       --kawaii <KawaiiPhysics clone at tag 20230830-v1.11.1> [--engine ~/UE_4.26]
#
# SBO_REALM_OUT is a folder outside this repository. It gets the work project SB/, the logs and the three pak files.
# --skeleton is a folder that holds CH_P_EVE_01.uasset and CH_P_EVE_01_Skeleton.uasset, the stand-ins of EVE's mesh
# and skeleton that tools/characters/unreal/import_cook.py makes (<its project>/Content/Art/Character/PC/CH_P_EVE_01).
# --kawaii is a clone of github.com/pafuhana1213/KawaiiPhysics (MIT) at tag 20230830-v1.11.1, outside this repository
# (tools/realm/README.md). Its plugin goes into the work project only: the pak never holds its code.
# Run with plain Python, it is the driver. Each Unreal step runs alone under nice and taskset and stops when another
# Unreal editor runs or less than 6 GB of memory is available:
#   1. the project: SB.uproject with the editor module of tools/realm/unreal/Source and the KawaiiPhysics plugin
#      (kawaii_plugin: SB's field bEnabled added), the two stand-ins copied in, a DefaultGame.ini that never cooks
#      /Game/Art, the AnimBP of an earlier run removed;
#   2. UnrealBuildTool builds that module and the plugin (SBORealmBuild, editor only: the AnimBP never references it);
#   3. the editor runs this file headless (-run=pythonscript, -nullrhi): empty stand-ins of SB's blend spaces, clips
#      and ponytail curves at their SB package paths (REFS, CURVES), then SBO_Realm_AnimBP made anew (parent
#      AnimInstance) and wired by SBORealmBuildLibrary.WireRealm (variables, the Move state machine, DefaultSlot and
#      UpperSlot, SB's 27 spring bones, EVE's ponytail KawaiiPhysics node: tools/realm/README.md), compiled and saved;
#   4. the cook commandlet cooks /Game/Mods/SBORealm for LinuxNoEditor. It passes only with "Success - 0 error(s)",
#      the AnimBP cooked, nothing cooked outside Mods/SBORealm, every SB path of REFS and CURVES, the skeleton,
#      /Script/KawaiiPhysics and bEnabled named in the cooked AnimBP: SB's assets are referenced, never shipped;
#   5. retoc to-zen packs a stage that holds SB/Content/Mods/SBORealm alone; retoc list must show only that folder;
#      retoc verify must pass.
# The editor hangs at exit, so the driver kills the exact PID once a step's last line is written. It writes nothing in
# the game folder: tools/install.py --realm-pak "$SBO_REALM_OUT" installs the pak.
import os, sys, json, time, signal, shutil, subprocess, tempfile

# The editor runs this file with its own Python 3.7: no syntax newer than that here.
try:
    import unreal
except ImportError:
    unreal = None

DONE = 'REALM_ASSET_DONE'
NAME = 'zSBO_Realm_P'
REL = 'Mods/SBORealm'  # Under /Game: the only folder cooked and packed.
ANIMBP = '/Game/Mods/SBORealm/SBO_Realm_AnimBP'
# SB's own paths (pak data, build 26123051): the AnimBP references them; the stand-ins made here are never cooked.
SKELETON = '/Game/Art/Character/PC/CH_P_EVE_01/CH_P_EVE_01_Skeleton'
STANDINS = ('CH_P_EVE_01.uasset', 'CH_P_EVE_01_Skeleton.uasset')
# SB's assets the AnimBP plays (pak data, build 26123051), each with the stand-in's kind: blend spaces 2D and 1D (their
# Speed axis 0 to 800), clips.
ANIM = '/Game/Art/Character/PC/CH_P_EVE_01/Animation/'
PEACEFUL = ANIM + 'BlendSpace/IdleRun_BS_Peaceful2D'  # Class BlendSpace (2D).
BATTLE = ANIM + 'BlendSpace/IdleRun_BS_Battle'  # Class BlendSpace1D.
CLIPS = {'jump_start': ANIM + 'Proto_Jump_Start', 'jump_double': ANIM + 'Proto_Jump_Double', 'fall': ANIM + 'Proto_Fall',
         'land': ANIM + 'Proto_Jump_End'}
REFS = (PEACEFUL, BATTLE, *CLIPS.values())
# The curves of SB's ponytail KawaiiPhysics node in CH_P_EVE_01_AnimBP_Studio (pak data, build 26123051): radius, limit
# angle. Class CurveFloat.
CURVES = ('/Game/Art/Character/PC/CH_P_EVE_01/Blueprints/KPhysics_Dn_Cv01_2',
          '/Game/Art/Character/PC/CH_P_EVE_01/Blueprints/KPhysics_Dn_Cv01')
KAWAII_VERSION = '1.11.1'  # Tag 20230830-v1.11.1: its node, settings and limits match SB's runtime struct (README).
# SB's runtime node (build 26123051) has a field bEnabled that the plugin lacks: its constructor 0x141749aa0 leaves it
# at 0 (offset 0x544) and the node only evaluates when it is set (0x14174a300, 0x14174a3e0). The plugin copy in the
# work project declares it with default false, so the cook writes bEnabled true by name.
KAWAII_ANCHOR = '\tfloat WindScale = 1.0f;\n'
# Its edit mode (viewport drawing only) calls USkeletalMesh::GetSkeleton(), which Unreal 4.26 lacks: the copy reads the
# Skeleton member instead, in these 4 places.
KAWAII_426 = ('SkeletalMesh->GetSkeleton()', 'SkeletalMesh->Skeleton', 4)
KAWAII_FIELD = '\n\t// SBO: SB\'s own field, written by name so SB\'s runtime reads it.\n\tUPROPERTY(EditAnywhere, Category = "SBO")\n\tbool bEnabled = false;\n'
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))


def in_editor():
    logf = open(os.environ['SBO_REALM_LOG'], 'w')
    def log(*a):
        s = ' '.join(str(x) for x in a); unreal.log(s); logf.write(s + '\n'); logf.flush()
    at = unreal.AssetToolsHelpers.get_asset_tools(); eal = unreal.EditorAssetLibrary
    try:
        skel = unreal.load_asset(SKELETON)
        if skel is None: raise Exception('no stand-in skeleton at ' + SKELETON)
        if not eal.does_asset_exist(PEACEFUL):
            f = unreal.SBORealmBuildLibrary.blend_space_factory(skel)
            bs = at.create_asset(PEACEFUL.rsplit('/', 1)[1], PEACEFUL.rsplit('/', 1)[0], unreal.BlendSpace, f)
            eal.save_loaded_asset(bs); log('stand-in blend space', PEACEFUL)
        lib = unreal.SBORealmBuildLibrary
        def standin(path, cls, factory):
            if not eal.does_asset_exist(path):
                made = at.create_asset(path.rsplit('/', 1)[1], path.rsplit('/', 1)[0], cls, factory(skel))
                if made is None: raise Exception('no stand-in made at ' + path)
                eal.save_loaded_asset(made); log('stand-in', path)
            got = unreal.load_asset(path)
            if got is None: raise Exception('no stand-in at ' + path)
            return got
        battle = standin(BATTLE, unreal.BlendSpace1D, lib.one_axis_blend_space_factory)
        curves = [standin(p, unreal.CurveFloat, lambda _: lib.curve_float_factory()) for p in CURVES]
        clips = {k: standin(p, unreal.AnimSequence, lib.sequence_factory) for k, p in CLIPS.items()}
        bs = unreal.load_asset(PEACEFUL)
        if bs is None: raise Exception('no stand-in blend space at ' + PEACEFUL)
        if eal.does_asset_exist(ANIMBP): eal.delete_asset(ANIMBP); log('deleted old', ANIMBP)
        f = unreal.AnimBlueprintFactory()
        f.set_editor_property('target_skeleton', skel); f.set_editor_property('parent_class', unreal.AnimInstance)
        bp = at.create_asset(ANIMBP.rsplit('/', 1)[1], ANIMBP.rsplit('/', 1)[0], unreal.AnimBlueprint, f)
        if bp is None: raise Exception('the AnimBP was not made at ' + ANIMBP)
        err = lib.wire_realm(bp, bs, battle, clips['jump_start'], clips['jump_double'], clips['fall'], clips['land'], *curves)
        if err: raise Exception('WireRealm: ' + err)
        eal.save_loaded_asset(bp, only_if_is_dirty=False)
        cls = eal.load_blueprint_class(ANIMBP)
        if cls is None: raise Exception('no class for ' + ANIMBP)
        log('AnimBP', ANIMBP, 'class', cls.get_path_name(), 'skeleton', bp.get_editor_property('target_skeleton').get_path_name())
        log(DONE)
    except Exception:
        import traceback; log('ERROR', traceback.format_exc())
    logf.close()


def fname_text(path):
    """The text a cooked name map holds for path: an FName keeps a last '_<number>' (no leading zero) as its number."""
    head, _, tail = path.rpartition('_')
    return head if head and tail.isdigit() and (tail == '0' or tail[0] != '0') else path


def kawaii_plugin(clone, project):
    """Copies the KawaiiPhysics plugin of the clone into <project>/Plugins/KawaiiPhysics, with SB's bEnabled field and
    the 4.26 fix of KAWAII_426. Exits when the clone is not at KAWAII_VERSION or a patched line is not found."""
    src = os.path.join(clone, 'Plugins', 'KawaiiPhysics')
    try:
        version = json.load(open(os.path.join(src, 'KawaiiPhysics.uplugin'))).get('VersionName')
    except (OSError, ValueError):
        version = None
    if version != KAWAII_VERSION:
        sys.exit('--kawaii: %s is KawaiiPhysics %s, not %s (git checkout 20230830-v1.11.1)' % (clone, version, KAWAII_VERSION))
    dest = os.path.join(project, 'Plugins', 'KawaiiPhysics')
    if os.path.isdir(dest): shutil.rmtree(dest)
    shutil.copytree(src, dest, ignore=shutil.ignore_patterns('Binaries', 'Intermediate'))
    header = os.path.join(dest, 'Source/KawaiiPhysics/Public/AnimNode_KawaiiPhysics.h')
    text = open(header).read()
    if text.count(KAWAII_ANCHOR) != 1: sys.exit('--kawaii: no single WindScale line in ' + header)
    open(header, 'w').write(text.replace(KAWAII_ANCHOR, KAWAII_ANCHOR + KAWAII_FIELD))
    old, new, count = KAWAII_426
    edit = os.path.join(dest, 'Source/KawaiiPhysicsEd/Private')
    found = 0
    for name in ('KawaiiPhysicsEditMode.cpp', 'KawaiiPhysicsEditModeBase.cpp'):
        path = os.path.join(edit, name)
        text = open(path).read() if os.path.isfile(path) else ''
        found += text.count(old)
        if old in text: open(path, 'w').write(text.replace(old, new))
    if found != count: sys.exit('--kawaii: %d GetSkeleton() calls in its edit mode, expected %d' % (found, count))
    return dest


def driver():
    a = sys.argv[1:]
    def arg(k, default=None):
        if k not in a:
            if default is None: sys.exit('missing ' + k)
            return os.path.expanduser(default)
        return os.path.abspath(os.path.expanduser(a[a.index(k) + 1]))
    engine, skeleton, retoc, kawaii = arg('--engine', '~/UE_4.26'), arg('--skeleton'), arg('--retoc'), arg('--kawaii')
    out = os.environ.get('SBO_REALM_OUT') or sys.exit('set SBO_REALM_OUT to a folder outside the repository')
    out = os.path.abspath(os.path.expanduser(out))
    if (out + '/').startswith(REPO + '/'): sys.exit('SBO_REALM_OUT is inside the repository: the pak is never committed')
    missing = [f for f in STANDINS if not os.path.isfile(os.path.join(skeleton, f))]
    if missing:
        sys.exit('no %s in %s' % (', '.join(missing), skeleton))
    project = os.path.join(out, 'SB'); up = os.path.join(project, 'SB.uproject')
    ed = os.path.join(engine, 'Engine/Binaries/Linux/UE4Editor-Cmd')

    # 1. The project, written again on every run; the module's source replaced.
    for d in ('Config', 'Content'): os.makedirs(os.path.join(project, d), exist_ok=True)
    json.dump({'FileVersion': 3, 'EngineAssociation': '', 'Category': '', 'Description': '',
               'Modules': [{'Name': 'SBORealmBuild', 'Type': 'Editor', 'LoadingPhase': 'Default'}],
               'Plugins': [{'Name': 'PythonScriptPlugin', 'Enabled': True},
                           {'Name': 'EditorScriptingUtilities', 'Enabled': True},
                           {'Name': 'KawaiiPhysics', 'Enabled': True}]}, open(up, 'w'), indent=1)
    kawaii_plugin(kawaii, project)
    open(os.path.join(project, 'Config/DefaultEngine.ini'), 'w').write(
        '[/Script/HardwareTargeting.HardwareTargetingSettings]\nTargetedHardwareClass=Desktop\nAppliedTargetedHardwareClass=Desktop\n'
        'DefaultGraphicsPerformance=Maximum\nAppliedDefaultGraphicsPerformance=Maximum\n\n'
        '[/Script/LinuxTargetPlatform.LinuxTargetSettings]\n!TargetedRHIs=ClearArray\n')
    open(os.path.join(project, 'Config/DefaultGame.ini'), 'w').write(
        '[/Script/UnrealEd.ProjectPackagingSettings]\n+DirectoriesToNeverCook=(Path="/Game/Art")\n')
    old = os.path.join(project, 'Content', REL)  # The editor crashes when it deletes and remakes the AnimBP in one run.
    if os.path.isdir(old): shutil.rmtree(old)
    src = os.path.join(project, 'Source')
    if os.path.isdir(src): shutil.rmtree(src)
    shutil.copytree(os.path.join(HERE, 'unreal', 'Source'), src)
    dest = os.path.join(project, 'Content/Art/Character/PC/CH_P_EVE_01')
    os.makedirs(dest, exist_ok=True)
    for f in STANDINS: shutil.copyfile(os.path.join(skeleton, f), os.path.join(dest, f))
    print('project', up)

    def guard():
        if subprocess.run(['pgrep', '-x', 'UE4Editor'], capture_output=True).stdout or \
           subprocess.run(['pgrep', '-f', 'UE4Editor-Cm[d]'], capture_output=True).stdout:
            sys.exit('another Unreal editor runs: stop')
        avail = int([l for l in open('/proc/meminfo') if l.startswith('MemAvailable')][0].split()[1]) // 1024 // 1024
        if avail < 6: sys.exit('MemAvailable %d GB < 6 GB: stop' % avail)

    def run(cmd, logpath, done, env=None, limit=3600):
        guard()
        log = open(logpath, 'w')
        p = subprocess.Popen(['nice', '-n', '10', 'taskset', '-c', '3-7,11-15'] + cmd, stdout=log, stderr=subprocess.STDOUT,
                             env=dict(os.environ, **(env or {})), start_new_session=True)
        t0 = time.time(); ok = False
        while time.time() - t0 < limit:
            time.sleep(5)
            if done(): ok = True; time.sleep(5); break
            if p.poll() is not None: ok = done(); break
        if p.poll() is None: os.killpg(p.pid, signal.SIGKILL); p.wait()
        log.close(); return ok

    def text(path): return open(path, errors='replace').read() if os.path.exists(path) else ''

    # 2. The editor module.
    guard()
    blog = os.path.join(out, 'ubt.log')
    with open(blog, 'w') as log:
        built = subprocess.run(['nice', '-n', '10', 'taskset', '-c', '3-7,11-15', 'bash',
                                os.path.join(engine, 'Engine/Build/BatchFiles/Linux/Build.sh'), 'SBEditor', 'Linux',
                                'Development', '-Project=' + up], stdout=log, stderr=subprocess.STDOUT, timeout=1800)
    if built.returncode: print(text(blog)[-3000:]); sys.exit('the module did not build, see ' + blog)

    # 3. The AnimBP.
    alog = os.path.join(out, 'ue_asset.log')
    if os.path.exists(alog): os.remove(alog)
    slog = os.path.join(out, 'ue_asset_stdout.log')
    made = run([ed, up, '-run=pythonscript', '-script=' + os.path.abspath(__file__), '-unattended', '-nullrhi', '-NoLogTimes',
                '-stdout'], slog, lambda: DONE in text(alog) or 'ERROR' in text(alog) or 'LogPython: Error' in text(slog),
               env={'SBO_REALM_LOG': alog})
    print(text(alog))
    if not made or DONE not in text(alog): sys.exit('the AnimBP was not made, see %s and %s' % (alog, slog))

    # 4. The cook.
    clog = os.path.join(out, 'ue_cook.log')
    platform = os.path.join(project, 'Saved/Cooked/LinuxNoEditor')
    if os.path.isdir(platform): shutil.rmtree(platform)  # Never a file of an older cook in the pak.
    root = os.path.join(platform, 'SB/Content')
    cooked = run([ed, up, '-run=cook', '-targetplatform=LinuxNoEditor', '-COOKDIR=' + os.path.join(project, 'Content', REL),
                  '-NoDefaultMaps', '-NoGameAlwaysCook', '-unattended', '-NoLogTimes', '-stdout'], clog,
                 lambda: 'Success - 0 error(s)' in text(clog) or 'Failure - ' in text(clog), limit=3600)
    print('\n'.join([l for l in text(clog).splitlines() if 'Success' in l or 'Failure' in l or 'Error:' in l][-20:]))
    if not cooked or 'Success - 0 error(s)' not in text(clog): sys.exit('the cook failed, see ' + clog)
    files = sorted(os.path.relpath(os.path.join(r, f), root) for r, _, fs in os.walk(root) for f in fs)
    leaked = [f for f in files if not f.startswith(REL + '/')]
    if leaked: sys.exit('cooked outside %s: %s' % (REL, leaked))
    asset = os.path.join(root, REL, 'SBO_Realm_AnimBP.uasset')
    if not os.path.isfile(asset): sys.exit('not cooked: ' + asset)
    names = open(asset, 'rb').read()
    for ref in (*REFS, *CURVES, SKELETON, '/Script/KawaiiPhysics', 'AnimNode_KawaiiPhysics', 'bEnabled'):
        if fname_text(ref).encode() not in names: sys.exit('the cooked AnimBP does not name ' + ref)
    print('cooked', files, '; references', *REFS, *CURVES, SKELETON, '/Script/KawaiiPhysics')

    # 5. The pak.
    def retoc_run(*args):
        r = subprocess.run([retoc, *args], cwd=os.path.dirname(retoc), capture_output=True, text=True)
        if r.returncode: sys.exit('retoc %s failed:\n%s%s' % (args[0], r.stdout, r.stderr))
        return r.stdout + r.stderr
    for ext in ('utoc', 'ucas', 'pak'):
        p = os.path.join(out, NAME + '.' + ext)
        if os.path.exists(p): os.remove(p)
    stage = tempfile.mkdtemp(prefix='stage-', dir=out)
    shutil.copytree(os.path.join(root, REL), os.path.join(stage, 'SB/Content', REL))
    utoc = os.path.join(out, NAME + '.utoc')
    retoc_run('to-zen', '--version', 'UE4_26', stage, utoc)
    listing = retoc_run('list', '--path', utoc)
    print(listing)
    paths = [w for line in listing.splitlines() for w in line.split() if '/' in w]
    if not paths or [p for p in paths if not p.lstrip('./').startswith('SB/Content/' + REL + '/')]:
        sys.exit('the pak holds paths outside SB/Content/%s: %s' % (REL, paths))
    print(retoc_run('verify', utoc))
    shutil.rmtree(stage)
    for ext in ('pak', 'ucas', 'utoc'): print(os.path.join(out, NAME + '.' + ext), os.path.getsize(os.path.join(out, NAME + '.' + ext)))
    print('REALM PAK OK', out)


if unreal is not None and os.environ.get('SBO_REALM_LOG'): in_editor()
elif __name__ == '__main__': driver()
