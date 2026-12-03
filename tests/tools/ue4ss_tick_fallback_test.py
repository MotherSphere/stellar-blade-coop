#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""The timing of the EngineTick fallback in ue4ss/patches/0002: engine_tick_fallback_due as the patch adds it to
UE4SS/src/Mod/LuaMod.cpp, compiled with the host's C++ compiler. The rest of the patch needs the Windows build and a
game test.
Run: python3 tests/tools/ue4ss_tick_fallback_test.py"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PATCH = ROOT / 'ue4ss/patches/0002-fix-Lua-fall-back-to-ProcessEvent-when-the-EngineTick-hook-never-runs.patch'

# The function's added lines, from its signature to its closing brace at the same indent.
added = [line[1:] for line in PATCH.read_text(encoding='utf-8').splitlines()
         if line.startswith('+') and not line.startswith('+++')]
start = added.index('    static auto engine_tick_fallback_due(bool tick_ran, int64_t first_process_event_ns, '
                    'int64_t now_ns) -> bool')
end = added.index('    }', start)
function = '\n'.join(added[start:end + 1])
assert 'wait_ns = 20\'000\'000\'000;' in function, function

# The watchdog watches engine_tick_hook itself. The game thread id stays unset with HookEngineTick = 0 while
# engine_tick_hook runs, so it would switch for nothing.
body = '\n'.join(added)
assert 'IsGameThreadInitialized' not in body
assert '        s_engine_tick_hook_ran.store(true, std::memory_order_relaxed);' in added
assert 'const bool tick_ran = s_engine_tick_hook_ran.load(std::memory_order_relaxed);' in body
# After the switch every watchdog call moves late EngineTick actions, behind process_event_hook's try-lock.
watchdog = body[body.index('auto static engine_tick_watchdog('):]
assert watchdog.index('std::try_to_lock') < watchdog.index('move_engine_tick_actions_to_process_event();') \
    < watchdog.index('process_event_hook(CallbackIterationData'), watchdog

CHECK = '''#include <cstdint>
#include <cstdio>
%s
#define EXPECT(x) if (!(x)) { std::printf("failed: %%s\\n", #x); return 1; }
int main()
{
    const int64_t s = 1'000'000'000, first = 5 * s;
    EXPECT(!engine_tick_fallback_due(false, 0, 100 * s));                 // No ProcessEvent seen yet: no clock.
    EXPECT(!engine_tick_fallback_due(false, first, first));                // First ProcessEvent.
    EXPECT(!engine_tick_fallback_due(false, first, first + 20 * s - 1));   // 1 ns short of 20 s.
    EXPECT(engine_tick_fallback_due(false, first, first + 20 * s));        // 20 s: falls back.
    EXPECT(engine_tick_fallback_due(false, first, first + 3600 * s));
    EXPECT(!engine_tick_fallback_due(true, first, first + 3600 * s));      // The hook ran: never.
    std::printf("ok\\n");
    return 0;
}
''' % function

compiler = shutil.which('g++') or shutil.which('clang++')
if not compiler:
    sys.exit('ue4ss_tick_fallback_test: no g++ or clang++ on PATH')
with tempfile.TemporaryDirectory() as tmp:
    source, binary = Path(tmp) / 'check.cpp', Path(tmp) / 'check'
    source.write_text(CHECK, encoding='utf-8')
    subprocess.run([compiler, '-std=c++20', '-Wall', '-Werror', '-o', str(binary), str(source)], check=True)
    out = subprocess.run([str(binary)], capture_output=True, text=True, timeout=30)
    assert out.returncode == 0 and out.stdout == 'ok\n', (out.returncode, out.stdout)

print('ue4ss_tick_fallback_test: ok')
