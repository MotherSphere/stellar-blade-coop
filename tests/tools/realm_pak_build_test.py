#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""tools/realm/realm_pak_build.py kawaii_plugin on a fake KawaiiPhysics clone: no Unreal, nothing downloaded.
Run: python3 tests/tools/realm_pak_build_test.py"""
import json
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'realm'))
import realm_pak_build as rpb  # noqa: E402

HEADER = 'Source/KawaiiPhysics/Public/AnimNode_KawaiiPhysics.h'
BODY = 'struct FAnimNode_KawaiiPhysics\n{\n\tbool bEnableWind = false;\n\tfloat WindScale = 1.0f;\n\tbool bAllowWorldCollision = false;\n};\n'
EDIT = 'Source/KawaiiPhysicsEd/Private/'
# The 3 calls of KawaiiPhysicsEditModeBase.cpp; KawaiiPhysicsEditMode.cpp has the fourth (as in tag 20230830-v1.11.1).
MODE = '\tUSkeleton* S = SkelComp->SkeletalMesh->GetSkeleton();\n' * 3


def clone(root, version='1.11.1', body=BODY, base=MODE):
    plugin = Path(root, 'clone', 'Plugins', 'KawaiiPhysics')
    (plugin / 'Source/KawaiiPhysics/Public').mkdir(parents=True)
    (plugin / EDIT).mkdir(parents=True)
    (plugin / EDIT / 'KawaiiPhysicsEditMode.cpp').write_text('\tSkelMeshComp->SkeletalMesh->GetSkeleton();\n')
    (plugin / EDIT / 'KawaiiPhysicsEditModeBase.cpp').write_text(base)
    (plugin / 'Binaries').mkdir()
    (plugin / 'Binaries' / 'old.so').write_text('stale')
    (plugin / 'KawaiiPhysics.uplugin').write_text(json.dumps({'VersionName': version}))
    (plugin / HEADER).write_text(body)
    return str(Path(root, 'clone'))


def exits(fn):
    try:
        fn()
    except SystemExit as e:
        return str(e.code)
    return None


def test_copies_the_plugin_with_sb_bEnabled():
    with tempfile.TemporaryDirectory() as root:
        dest = rpb.kawaii_plugin(clone(root), os.path.join(root, 'SB'))
        text = Path(dest, HEADER).read_text()
        # SB's field, default false, right after WindScale: the cook then writes bEnabled true by name.
        assert '\tfloat WindScale = 1.0f;\n\n\t// SBO:' in text, text
        assert text.count('bool bEnabled = false;') == 1, text
        assert 'UPROPERTY(EditAnywhere' in text.split('float WindScale')[1]
        assert not Path(dest, 'Binaries').exists()  # Never a binary of another build.
        # Unreal 4.26 has no USkeletalMesh::GetSkeleton(): the edit mode reads the member.
        mode = Path(dest, EDIT, 'KawaiiPhysicsEditMode.cpp').read_text() + Path(dest, EDIT, 'KawaiiPhysicsEditModeBase.cpp').read_text()
        assert 'GetSkeleton' not in mode and mode.count('SkeletalMesh->Skeleton') == 4, mode
        # A second run starts again from the clone: still one field.
        dest = rpb.kawaii_plugin(clone(root + '/2'), os.path.join(root, 'SB'))
        assert Path(dest, HEADER).read_text().count('bEnabled') == 1


def test_refuses_another_plugin_version():
    with tempfile.TemporaryDirectory() as root:
        err = exits(lambda: rpb.kawaii_plugin(clone(root, '1.7.0'), os.path.join(root, 'SB')))
        assert err and '1.7.0' in err and '1.11.1' in err, err
        assert not Path(root, 'SB', 'Plugins').exists()


def test_refuses_a_header_without_the_wind_scale_line():
    with tempfile.TemporaryDirectory() as root:
        err = exits(lambda: rpb.kawaii_plugin(clone(root, body='struct X {};\n'), os.path.join(root, 'SB')))
        assert err and 'WindScale' in err, err


def test_refuses_an_edit_mode_with_another_count_of_get_skeleton():
    with tempfile.TemporaryDirectory() as root:
        err = exits(lambda: rpb.kawaii_plugin(clone(root, base=''), os.path.join(root, 'SB')))
        assert err and 'GetSkeleton' in err, err


def test_refuses_a_folder_without_the_plugin():
    with tempfile.TemporaryDirectory() as root:
        err = exits(lambda: rpb.kawaii_plugin(root, os.path.join(root, 'SB')))
        assert err and 'None' in err, err


def test_fname_text_drops_the_number_suffix_only():
    assert rpb.fname_text('/Game/B/KPhysics_Dn_Cv01_2') == '/Game/B/KPhysics_Dn_Cv01'
    assert rpb.fname_text('/Game/B/KPhysics_Dn_Cv01') == '/Game/B/KPhysics_Dn_Cv01'  # 01: a leading zero, no number.
    assert rpb.fname_text('/Game/B/Proto_Jump_End') == '/Game/B/Proto_Jump_End'
    assert rpb.fname_text('/Game/B/X_0') == '/Game/B/X'


if __name__ == '__main__':
    tests = [v for k, v in sorted(globals().items()) if k.startswith('test_')]
    for t in tests:
        t()
    print('realm_pak_build_test: %d passed' % len(tests))
