#!/usr/bin/env python3
# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
"""The SBO login's Web API ticket, its API token and its peer proof never reach a file, a log line or Lua. A text
scan of native/src/glue/steam.cpp, native/src/glue/auth.h and native/src/online/auth/: no argument of a call to
event(, append(, write_text( or notice( names .proof, .token, token(), ticket_hex, web_ticket.bytes or login.proof(.
Comments and the text of string literals are blanked first. It first runs on two planted lines, one bad and one good,
so the rule cannot pass vacuously, then on this repository.
Run: python3 tests/tools/auth_secrets_scan_test.py"""
import re
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FILES = ('native/src/glue/steam.cpp', 'native/src/glue/auth.h')
FOLDER = 'native/src/online/auth'
CALL = re.compile(r'(?<![\w])(event|append|write_text|notice)\(')
SECRET = re.compile(r'\.proof\b|\.token\b|\btoken\(\)|\bticket_hex\b|\bweb_ticket\.bytes\b|\blogin\.proof\(')
RAW = re.compile(r'R"([^()\\\s]{0,16})\(')


def blank(text):
    """text with comments and the inside of string and character literals turned to spaces, line ends kept."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith('//', i):
            end = text.find('\n', i)
            end = n if end < 0 else end
        elif text.startswith('/*', i):
            end = text.find('*/', i + 2)
            end = n if end < 0 else end + 2
        elif (raw := RAW.match(text, i)) and (i == 0 or not (text[i - 1].isalnum() or text[i - 1] == '_')):
            close = text.find(')' + raw.group(1) + '"', raw.end())
            end = n if close < 0 else close + len(raw.group(1)) + 2
            out.append('R""')
            out.append(re.sub(r'[^\n]', ' ', text[i + 3:end]))
            i = end
            continue
        elif c in '"\'' and not (c == "'" and i and text[i - 1].isalnum()):  # 1'000 is no character literal.
            end = i + 1
            while end < n and text[end] != c and text[end] != '\n':
                end += 2 if text[end] == '\\' else 1
            end = min(end + 1, n)
            out.append(c + re.sub(r'[^\n]', ' ', text[i + 1:end - 1]) + c)
            i = end
            continue
        else:
            out.append(c)
            i += 1
            continue
        out.append(re.sub(r'[^\n]', ' ', text[i:end]))
        i = end
    return ''.join(out)


def scan(root):
    """Every call whose arguments name a secret, as '<file>:<line>: <call>'."""
    paths = [root / f for f in FILES] + sorted((root / FOLDER).rglob('*') if (root / FOLDER).is_dir() else [])
    out = []
    for path in paths:
        if not path.is_file():
            continue
        text = blank(path.read_text(encoding='utf-8'))
        for call in CALL.finditer(text):
            depth, end = 1, call.end()
            while end < len(text) and depth:
                depth += {'(': 1, ')': -1}.get(text[end], 0)
                end += 1
            if SECRET.search(text, call.end(), end):
                line = text.count('\n', 0, call.start()) + 1
                out.append(f'{path.relative_to(root).as_posix()}:{line}: {call.group(1)}(')
    return out


BAD = 'event("signed in: " + answer.proof);\n'
GOOD = 'event("signed in until " + utc(proof.exp) + " (.proof)"); // event(job.ticket_hex)\n'
with tempfile.TemporaryDirectory() as tmp:
    (Path(tmp) / 'native/src/glue').mkdir(parents=True)
    (Path(tmp) / 'native/src/glue/steam.cpp').write_text(GOOD + BAD)
    assert scan(Path(tmp)) == ['native/src/glue/steam.cpp:2: event('], scan(Path(tmp))

assert scan(ROOT) == [], scan(ROOT)
print('auth_secrets_scan_test: ok')
