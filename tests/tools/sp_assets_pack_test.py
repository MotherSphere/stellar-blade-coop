#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""tools/sp/assets/pack.py on a fake game folder with 7-Zip faked: the files it takes, the ones it refuses, the
sbo-assets.lua stamp, the 7z switches and the check of the archive's list. Nothing runs 7-Zip.
Run: python3 tests/tools/sp_assets_pack_test.py"""
import hashlib
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'sp' / 'assets'))
import pack  # noqa: E402

PAKS = ['SB/Content/Paks/~mods/RoguelikeMode_P', 'SB/Content/Paks/~mods/SurvivalProtocolAudio/zSBO_SPAudio_P',
        'SB/Content/Paks/~mods/SurvivalProtocolMusic/SurvivalProtocolMusic_P',
        'SB/Content/Paks/~mods/SurvivalProtocolOutfits/SurvivalProtocolOutfits_P']
ICONS = 'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Icons/'
LOOSE = [ICONS + n for n in ('sp_icon_1_green.png', 'reward_mystery.png', 'reward_mystery_sil.png',
                             'reward_outfit.png', 'reward_outfit_sil.png', 'reward_outfit_omega.png',
                             'reward_outfit_omega_sil.png', 'reward_outfit_sig.png', 'reward_outfit_sig_sil.png',
                             'reward_outfit_sig_omega.png', 'reward_outfit_sig_omega_sil.png', 'reward_jukebox.png',
                             'reward_jukebox_sil.png', 'reward_music.png', 'reward_music_sil.png',
                             'track_d1_a.png', 'track_d1_a_sil.png', 'mod_fast.png', 'hzb_fog.png', 'hazard_banner.png')]
LOOSE += ['SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Backgrounds/d1/sp_menu_d1_1280x720.png']
FILES = sorted([p + ext for p in PAKS for ext in pack.PAK] + LOOSE)
# Files next to the assets that the archive leaves out: the player's outfit list, SP's switches, other mods' paks,
# SP's scripts, state and old helper.
OTHER = ['SB/Content/Paks/~mods/SurvivalProtocolOutfits/survival_protocol_outfits.dekcns.json',  # player state
         'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/enabled.txt', 'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/beta.txt',
         'SB/Content/Paks/~mods/zSBO_Lobby.pak', 'SB/Content/Paks/~mods/FitBase/FitBase_P.ucas',
         'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Scripts/main.lua',
         'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/sp_state.lua',
         'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Announcer/announcer.ps1',
         # SP's own menu (never opens with SBO), the dropped title videos, the unused accessory icon, the round
         # hazard icons and the background layers.
         ICONS + 'kb_esc.png', ICONS + 'pad_a.png', ICONS + 'hud_key.png', ICONS + 'ps_cross.png',
         ICONS + 'menu_band.png', ICONS + 'reward_video.png', ICONS + 'reward_video_sil.png',
         ICONS + 'reward_video2.png', ICONS + 'reward_outfit_acc.png', ICONS + 'reward_outfit_acc_sil.png',
         ICONS + 'hz_fog.png', ICONS + 'notes.txt',
         'SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Backgrounds/d1/sp_bg_d1_L0_sky_2048x1152_v02.png']


def game_folder(root, files=FILES + OTHER):
    for i, rel in enumerate(files):
        path = Path(root) / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(f'file {i} {rel}'.encode())
    return root


def refuses(fn, words):
    try:
        fn()
    except SystemExit as e:
        assert words in str(e), (words, str(e))
        return
    raise AssertionError(f'no refusal: {words}')


class Fake7z:
    """Records each 7z call. 'a' adds the listed files (from the list file or the argument) to a set per archive and
    writes the archive as their sorted names; 'l -slt -ba' prints them the way 7-Zip does."""

    def __init__(self, drop=None):
        self.calls, self.archives, self.drop, self.stamp = [], {}, drop, None

    def __call__(self, cmd, cwd=None):
        cmd = [str(c) for c in cmd]
        self.calls.append((cmd, cwd))
        if cmd[1] == 'a':
            out, src = cmd[-2], cmd[-1]
            names = (Path(src[1:]).read_text(encoding='utf-8').split() if src.startswith('@') else [src])
            for name in names: assert (Path(cwd) / name).is_file(), name
            if pack.STAMP in names: self.stamp = (Path(cwd) / pack.STAMP).read_text(encoding='utf-8')
            self.archives.setdefault(out, set()).update(n for n in names if n != self.drop)
            Path(out).write_text('\n'.join(sorted(self.archives[out])), encoding='utf-8')
            return ''
        if cmd[1] == 't': return 'Everything is Ok'
        if cmd[1] == 'l':
            blocks = [f'Path = SB\nFolder = +\n']
            blocks += [f'Path = {n.replace("/", chr(92))}\nFolder = -\nSize = 1\n' for n in sorted(self.archives[cmd[-1]])]
            return '\n'.join(blocks)
        raise AssertionError(cmd)


with tempfile.TemporaryDirectory() as tmp:
    game = game_folder(Path(tmp) / 'game')
    # The files of ENTRIES, sorted; nothing else from the game folder.
    assert pack.collect(game) == FILES, pack.collect(game)

    # A full run: two adds (the files from the game folder, then the stamp), a test, a list check, the .sha256.
    fake, out = Fake7z(), Path(tmp) / 'out' / 'SBO-SP-Assets.7z'
    out.parent.mkdir()
    files, digest = pack.pack(game, out, '2026.12.05', 'C:/7z.exe', fake)
    assert files == FILES
    (add1, cwd1), (add2, cwd2), (test, _), (lst, _) = fake.calls
    assert add1[:2] == ['C:/7z.exe', 'a'] and add1[-1].startswith('@') and Path(cwd1) == game
    assert add2[-1] == pack.STAMP and Path(cwd2) != game, 'the stamp is never written in the game folder'
    for switch in ('-t7z', '-mx=9', '-m0=LZMA2:d=256m:fb=273', '-mmt=1', '-ms=on', '-mtm=off', '-mtc=off', '-mta=off'):
        assert switch in add1 and switch in add2, switch
    assert not [c for c in add1 + add2 if c.startswith('-spf')], 'paths stay relative to the game folder'
    assert test[1] == 't' and lst[1:3] == ['l', '-slt']
    assert digest == hashlib.sha256(out.read_bytes()).hexdigest()
    assert Path(f'{out}.sha256').read_text() == f'{digest}  SBO-SP-Assets.7z\n'
    assert not (game / pack.STAMP).exists()

    # The stamp: a .lua (Vortex's UE4SS Combo installer needs one) with the version and each file's size and sha256.
    assert pack.STAMP.endswith('.lua') and pack.STAMP.startswith('SB/')
    assert "version = '2026.12.05'" in fake.stamp
    for rel in FILES:
        data = (game / rel).read_bytes()
        assert f"[{rel!r}] = {{size = {len(data)}, sha256 = {hashlib.sha256(data).hexdigest()!r}}}," in fake.stamp, rel
    assert fake.stamp.count('sha256 =') == len(FILES)

    # A second run over an archive that exists starts over: the same calls, the same archive.
    again = Fake7z()
    assert pack.pack(game, out, '2026.12.05', 'C:/7z.exe', again)[1] == digest

    # An archive that misses a file is refused.
    refuses(lambda: pack.pack(game, out, 'v', 'C:/7z.exe', Fake7z(drop=LOOSE[1])), 'does not list the expected files')

    # A missing pak part, a missing folder, an empty folder or a stray file type stops it.
    g2 = game_folder(Path(tmp) / 'g2', [f for f in FILES if not f.endswith('SurvivalProtocolMusic_P.utoc')])
    refuses(lambda: pack.collect(g2), 'Missing file')
    g3 = game_folder(Path(tmp) / 'g3', [f for f in FILES if '/Backgrounds/' not in f])
    refuses(lambda: pack.collect(g3), 'Missing folder')
    g4 = game_folder(Path(tmp) / 'g4', [f for f in FILES if '/Backgrounds/' not in f] +
                     ['SB/Binaries/Win64/ue4ss/Mods/RoguelikeMode/Backgrounds/d1/sp_bg_d1_L0_sky_2048x1152_v02.png'])
    refuses(lambda: pack.collect(g4), 'No file matches */sp_menu_*_1280x720.png')
    g5 = game_folder(Path(tmp) / 'g5', [f for f in FILES if 'hzb_' not in f])
    refuses(lambda: pack.collect(g5), 'No file matches hzb_*.png')

print('sp_assets_pack_test: ok')
