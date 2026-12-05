# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
# ue_import.py - runs inside UE4Editor-Cmd -run=pythonscript (started by build.py's import step). It reads the JSON
# manifest named by SBO_SP_AUDIO_MANIFEST ({tasks: [{file, dest, name, loop}], log}), imports each WAV as a SoundWave,
# sets bLooping on the ones marked loop and saves them. It writes 'imported <n> of <m>' and 'DONE' to the log.
import json, os
import unreal

manifest = json.load(open(os.environ['SBO_SP_AUDIO_MANIFEST']))
log = open(manifest['log'], 'w', encoding='utf-8')
def say(line): log.write(line + '\n'); log.flush()

tasks = []
for t in manifest['tasks']:
    task = unreal.AssetImportTask()
    task.filename = t['file']; task.destination_path = t['dest']; task.destination_name = t['name']
    task.replace_existing = True; task.automated = True; task.save = True
    tasks.append((task, t))
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task for task, _ in tasks])
n = 0
for task, t in tasks:
    paths = list(task.imported_object_paths)
    if not paths: say('FAILED %s' % t['file']); continue
    wave = unreal.load_asset(paths[0])
    if not isinstance(wave, unreal.SoundWave): say('NOT A SOUNDWAVE %s' % paths[0]); continue
    wave.set_editor_property('looping', bool(t['loop']))
    unreal.EditorAssetLibrary.save_loaded_asset(wave)
    n += 1
    say('ok %s loop=%s' % (paths[0], t['loop']))
say('imported %d of %d' % (n, len(tasks)))
say('DONE')
log.close()
