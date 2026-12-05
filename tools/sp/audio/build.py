# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# build.py - builds zSBO_SPAudio_P, the IO Store container with Survival Protocol's announcer voice, effects and run
# music as cooked SoundWaves under /Game/Sound/SBO/SurvivalProtocol/. online/modes/sp/audio/player.lua plays them in
# the game, so SP needs no outside helper. The camp jukebox plays the 20 full tracks of SP's own music pak
# (SurvivalProtocolMusic_P, /Game/Sound/World/BGM/SurvivalProtocol/SP_<id>), which this pak does not repeat.
#
#   python -I build.py --media <Mods\RoguelikeMode> --work <folder> --out <folder> [--steps wav,project,import,cook,pack]
#       [--ue <UE4Editor-Cmd.exe>] [--retoc <retoc.exe>] [--ffmpeg <ffmpeg.exe>] [--lua <online/modes/sp/audio>]
#   python -I build.py --install --out <folder> [--game <Stellar Blade folder>]
#
# Steps (each one reads only what the step before it wrote under --work):
#   wav      ffmpeg writes 16-bit PCM WAVs under <work>/wav: the 120 pool lines mono 24 kHz (Voice/pool_<pool>_NN), the two
#            test lines (Voice/voice_<name>), the effects SP plays (Sfx/<name>), each looping run track cut from its
#            Music/<id>.mp3 at Music/loops.txt's points into Music/<id>_intro (0 to the loop start, plus TAIL seconds of
#            the loop so the switch has audio under it) and Music/<id>_loop (the loop start to the jump point), and each
#            one-shot track (win, fail) whole as Music/<id>. It writes the loop starts to <lua>/loops.lua.
#   project  a cook-only UE 4.26 project under <work>/project: SB.uproject (ProjectName=SB, so the cook writes SB/Content)
#            and its Config, with an empty Content folder.
#   import   UE4Editor-Cmd runs ue_import.py, which imports every WAV, sets bLooping on the _loop waves and saves.
#   cook     UE4Editor-Cmd -run=cook for WindowsNoEditor into <work>/cooked. The log must say 0 errors.
#   pack     retoc to-zen --version UE4_26 of only SB/Content/Sound/SBO/SurvivalProtocol into <out>. retoc must list no
#            other path, and retoc verify must pass.
# --install copies the three files into SB/Content/Paks/~mods/SurvivalProtocolAudio and checks each sha256. It refuses
# while SB-Win64-Shipping.exe runs. No step writes in the game folder but --install.
import hashlib, json, os, re, shutil, subprocess, sys, tempfile, time

NAME = 'zSBO_SPAudio_P'
SUB = 'Sound/SBO/SurvivalProtocol'          # under /Game and under SB/Content
REL = os.path.join('SB', 'Content', *SUB.split('/'))
POOLS = {'intro': 20, 'wave': 40, 'boss': 20, 'fail': 20, 'victory': 20}  # announcer.lua A.POOLS
VOICE = ['wave_07', 'final_boss']           # the bare clips SP still says (its test splash and F6 test)
SFX = ['boss_impact_1', 'boss_impact_2', 'boss_impact_3', 'boss_impact_4', 'sfx_spawn', 'sfx_warp', 'tier_split',
       'tier_stomp', 'tier_warn', 'tier_quake', 'unlock_fanfare_1', 'unlock_fanfare_2', 'unlock_fanfare_3']
ONCE = ['win_a', 'win_b', 'fail_a', 'fail_b']  # played with loop=0
RATE = 44100                                # every Music/<id>.mp3 is 44.1 kHz stereo
TAIL = 0.25                                 # seconds of the loop kept at the intro's end
GAME = r'C:\Program Files (x86)\Steam\steamapps\common\StellarBlade'
UE = r'C:\Program Files\Epic Games\UE_4.26\Engine\Binaries\Win64\UE4Editor-Cmd.exe'
RETOC = r'C:\Users\skyla\Downloads\Modding Tools\retoc_cli-x86_64-pc-windows-msvc\retoc.exe'
HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, '..', '..', '..', 'mod', 'StellarCoop', 'Scripts', 'online', 'modes', 'sp', 'audio')

def run(cmd, **kw):
    r = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if r.returncode: sys.exit('%s failed (%d):\n%s%s' % (os.path.basename(cmd[0]), r.returncode, r.stdout[-4000:], r.stderr[-4000:]))
    return r.stdout + r.stderr

def read_loops(path):
    """Music/loops.txt: '<track> <jump_at_s> <loop_length_s>' per line, '#' comments. The helper jumped back by the
    loop length when it passed jump_at, so the loop is [jump_at - length, jump_at) and the intro [0, jump_at - length)."""
    loops = {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.split('#', 1)[0].split()
            if not line: continue
            if len(line) != 3: sys.exit('loops.txt: bad line %r' % ' '.join(line))
            track, jump, length = line[0], float(line[1]), float(line[2])
            if not (0 < length <= jump): sys.exit('loops.txt: %s has a loop longer than its jump point' % track)
            loops[track] = (jump, length)
    return loops

def loops_lua(loops):
    rows = ['    %s={start=%.3f,length=%.3f},' % (t, j - l, l) for t, (j, l) in sorted(loops.items())]
    return '\n'.join([
        '-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors',
        '-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later',
        '-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.',
        '-- Written by tools/sp/audio/build.py from SP\'s Music/loops.txt: each looping run track\'s loop start and length in',
        '-- seconds. zSBO_SPAudio_P holds the track as <id>_intro (0 to start, plus %.2f s of the loop) and <id>_loop.' % TAIL,
        'return {', 'TAIL=%.2f,' % TAIL, 'tracks={', *rows, '}}', ''])

def step_wav(media, work, ffmpeg, lua):
    out = os.path.join(work, 'wav')
    if os.path.isdir(out): shutil.rmtree(out)
    for d in ('Voice', 'Sfx', 'Music'): os.makedirs(os.path.join(out, d))
    def conv(src, dst, *af, mono=None, rate=None):
        if not os.path.isfile(src): sys.exit('missing ' + src)
        cmd = [ffmpeg, '-v', 'error', '-y', '-i', src]
        if af: cmd += ['-af', ','.join(af)]
        if mono is not None: cmd += ['-ac', '1' if mono else '2']
        if rate: cmd += ['-ar', str(rate)]
        run(cmd + ['-c:a', 'pcm_s16le', dst])
    ann = os.path.join(media, 'Announcer')
    for pool, n in POOLS.items():
        for i in range(1, n + 1):
            conv(os.path.join(ann, 'pool', '%s_%02d.wav' % (pool, i)), os.path.join(out, 'Voice', 'pool_%s_%02d.wav' % (pool, i)),
                 mono=True, rate=24000)
    for v in VOICE:
        conv(os.path.join(ann, v + '.wav'), os.path.join(out, 'Voice', 'voice_%s.wav' % v), mono=True)
    for s in SFX:
        conv(os.path.join(ann, s + '.wav'), os.path.join(out, 'Sfx', s + '.wav'))
    music = os.path.join(media, 'Music')
    loops = read_loops(os.path.join(music, 'loops.txt'))
    for t, (jump, length) in sorted(loops.items()):
        src = os.path.join(music, t + '.mp3')
        start = round((jump - length) * RATE)
        end = round(jump * RATE)
        trim = 'atrim=start_sample=%d:end_sample=%d,asetpts=PTS-STARTPTS'
        conv(src, os.path.join(out, 'Music', t + '_intro.wav'), trim % (0, start + round(TAIL * RATE)), mono=False, rate=RATE)
        conv(src, os.path.join(out, 'Music', t + '_loop.wav'), trim % (start, end), mono=False, rate=RATE)
    for t in ONCE:
        conv(os.path.join(music, t + '.mp3'), os.path.join(out, 'Music', t + '.wav'), mono=False, rate=RATE)
    os.makedirs(lua, exist_ok=True)
    with open(os.path.join(lua, 'loops.lua'), 'w', encoding='utf-8', newline='\n') as f: f.write(loops_lua(loops))
    files = [os.path.join(r, x) for r, _, fs in os.walk(out) for x in fs]
    print('wav: %d files, %.1f MB, loops.lua written' % (len(files), sum(map(os.path.getsize, files)) / 1e6))

def step_project(work):
    proj = os.path.join(work, 'project')
    if os.path.isdir(proj): shutil.rmtree(proj)
    os.makedirs(os.path.join(proj, 'Config')); os.makedirs(os.path.join(proj, 'Content'))
    with open(os.path.join(proj, 'SB.uproject'), 'w', newline='\n') as f:
        json.dump({'FileVersion': 3, 'EngineAssociation': '4.26', 'Category': '',
                   'Description': 'Survival Protocol audio for SBO (cook only)',
                   'Plugins': [{'Name': 'PythonScriptPlugin', 'Enabled': True},
                               {'Name': 'EditorScriptingUtilities', 'Enabled': True}]}, f, indent=1)
    with open(os.path.join(proj, 'Config', 'DefaultGame.ini'), 'w', newline='\n') as f:
        f.write('[/Script/EngineSettings.GeneralProjectSettings]\nProjectName=SB\n\n'
                '[/Script/UnrealEd.ProjectPackagingSettings]\nbShareMaterialShaderCode=False\n'
                'bSharedMaterialNativeLibraries=False\nbUseIoStore=False\nUsePakFile=False\nbCookAll=True\n')
    with open(os.path.join(proj, 'Config', 'DefaultEngine.ini'), 'w', newline='\n') as f:
        f.write('[/Script/WindowsTargetPlatform.WindowsTargetSettings]\nDefaultGraphicsRHI=DefaultGraphicsRHI_DX11\n'
                '-TargetedRHIs=PCD3D_SM5\n+TargetedRHIs=PCD3D_SM5\n')
    print('project:', proj)

def step_import(work, ue):
    proj = os.path.join(work, 'project', 'SB.uproject')
    wav = os.path.join(work, 'wav')
    logf = os.path.join(work, 'import_log.txt')
    if os.path.exists(logf): os.remove(logf)
    manifest = os.path.join(work, 'import.json')
    tasks = []
    for d in ('Voice', 'Sfx', 'Music'):
        for x in sorted(os.listdir(os.path.join(wav, d))):
            tasks.append({'file': os.path.join(wav, d, x), 'dest': '/Game/%s/%s' % (SUB, d), 'name': x[:-4],
                          'loop': x.endswith('_loop.wav')})
    with open(manifest, 'w') as f: json.dump({'tasks': tasks, 'log': logf}, f)
    script = os.path.join(HERE, 'ue_import.py').replace('\\', '/')
    env = dict(os.environ, SBO_SP_AUDIO_MANIFEST=manifest)
    # -script= is split at spaces by UE, so the path goes through exec(open(...)).
    run([ue, proj, '-run=pythonscript', "-script=exec(open('%s').read())" % script, '-unattended', '-nopause',
         '-nosplash', '-stdout', '-AllowStdOutLogVerbosity'], env=env)
    text = open(logf, encoding='utf-8').read() if os.path.exists(logf) else ''
    if 'DONE' not in text: sys.exit('import did not finish: see ' + logf)
    if 'imported %d of %d' % (len(tasks), len(tasks)) not in text: sys.exit('import incomplete: see ' + logf)
    print('import: %d waves' % len(tasks))

def step_cook(work, ue):
    proj = os.path.join(work, 'project', 'SB.uproject')
    cooked = os.path.join(work, 'cooked')
    if os.path.isdir(cooked): shutil.rmtree(cooked)
    out = run([ue, proj, '-run=cook', '-targetplatform=WindowsNoEditor', '-unversioned', '-unattended', '-nopause',
               '-stdout', '-CookAll', '-OutputDir=' + cooked])
    with open(os.path.join(work, 'cook_log.txt'), 'w', encoding='utf-8') as f: f.write(out)
    m = re.search(r'Success - (\d+) error\(s\)', out)
    if not m or m.group(1) != '0': sys.exit('cook did not succeed: see ' + os.path.join(work, 'cook_log.txt'))
    print('cook: ok')

def find_cooked(work):
    for root, dirs, _ in os.walk(os.path.join(work, 'cooked')):
        if root.replace('\\', '/').endswith('/' + REL.replace(os.sep, '/')): return root
    sys.exit('nothing cooked at */' + REL)

def step_pack(work, out, retoc):
    src = find_cooked(work)
    os.makedirs(out, exist_ok=True)
    for ext in ('utoc', 'ucas', 'pak'):
        if os.path.exists(p := os.path.join(out, NAME + '.' + ext)): os.remove(p)
    stage = tempfile.mkdtemp(prefix='stage-', dir=work)
    shutil.copytree(src, os.path.join(stage, REL))
    utoc = os.path.join(out, NAME + '.utoc')
    def retoc_run(*args): return run([retoc, *args], cwd=os.path.dirname(retoc))
    retoc_run('to-zen', '--version', 'UE4_26', stage, utoc)
    for ext in ('utoc', 'ucas', 'pak'):
        p = os.path.join(out, NAME + '.' + ext)
        if not os.path.exists(p): sys.exit('retoc wrote no ' + p)
        print(p, os.path.getsize(p))
    listing = retoc_run('list', '--path', utoc)
    paths = [w for line in listing.splitlines() for w in line.split() if '/' in w]
    want = REL.replace(os.sep, '/') + '/'
    outside = [p for p in paths if not p.replace('../', '').lstrip('./').startswith(want)]
    if not paths or outside: sys.exit('paths outside %s: %s' % (want, outside or 'none listed'))
    print('pack: %d paths under %s' % (len(paths), want))
    retoc_run('verify', utoc)
    shutil.rmtree(stage)
    print('PACK OK', utoc)

def game_running():
    r = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq SB-Win64-Shipping.exe'], capture_output=True, text=True)
    return 'SB-Win64-Shipping.exe' in r.stdout

def sha256(path):
    with open(path, 'rb') as f: return hashlib.sha256(f.read()).hexdigest()

def install(out, game):
    paks = os.path.join(game, 'SB', 'Content', 'Paks')
    if not os.path.isdir(paks): sys.exit('No Paks folder at ' + paks)
    files = [os.path.join(out, NAME + '.' + ext) for ext in ('pak', 'ucas', 'utoc')]
    if missing := [p for p in files if not os.path.isfile(p)]: sys.exit('missing ' + ', '.join(missing))
    if game_running(): sys.exit('Close Stellar Blade first: its paks must not change under it.')
    dest_dir = os.path.join(paks, '~mods', 'SurvivalProtocolAudio')
    os.makedirs(dest_dir, exist_ok=True)
    for p in files:
        dest = os.path.join(dest_dir, os.path.basename(p))
        shutil.copyfile(p, dest)
        if sha256(dest) != sha256(p): sys.exit(dest + ' does not hash like ' + p)
        print('installed', dest, sha256(dest))

def main(a):
    def arg(k, default=None):
        if k in a: return os.path.abspath(a[a.index(k) + 1])
        if default is None: sys.exit('missing ' + k)
        return default
    if '--install' in a: return install(arg('--out'), arg('--game', GAME))
    work, out = arg('--work'), arg('--out')
    steps = (a[a.index('--steps') + 1] if '--steps' in a else 'wav,project,import,cook,pack').split(',')
    os.makedirs(work, exist_ok=True)
    t0 = time.time()
    for s in steps:
        if s == 'wav': step_wav(arg('--media'), work, arg('--ffmpeg', shutil.which('ffmpeg') or 'ffmpeg'), arg('--lua', LUA))
        elif s == 'project': step_project(work)
        elif s == 'import': step_import(work, arg('--ue', UE))
        elif s == 'cook': step_cook(work, arg('--ue', UE))
        elif s == 'pack': step_pack(work, out, arg('--retoc', RETOC))
        else: sys.exit('unknown step ' + s)
    print('done in %.0f s' % (time.time() - t0))

if __name__ == '__main__':
    main(sys.argv[1:])
