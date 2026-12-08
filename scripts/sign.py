#!/usr/bin/env python3
# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:a380958e6e10c07f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Adds (or fixes) the "XDC-SIG" header line in every source file.
Usage:  python scripts/sign.py            sign everything that is missing
        python scripts/sign.py --check    only verify (exit 1 if any file is missing a valid signature)"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'scripts'))
import xdc_provenance as provenance  # noqa: E402

OLD = re.compile(r'XDC-SIG:')


def keep_first_line(path: Path, first: str) -> bool:
    """Line 1 must stay where it is (shebang, XML declaration or Python coding declaration)."""
    return first.startswith('#!') or first.startswith('<?xml') or (path.suffix == '.py' and re.match(r'#.*coding[:=]', first) is not None)


def sign(path: Path) -> bool:
    relative = path.relative_to(ROOT).as_posix()
    line = provenance.comment_for(path, provenance.header_text(relative))
    if line is None:
        return False
    raw = path.read_text(encoding='utf-8')
    bom = '﻿' if raw.startswith('﻿') else ''
    raw = raw[len(bom):]
    newline = '\r\n' if '\r\n' in raw else '\n'
    lines = raw.split(newline)
    at = 1 if lines and keep_first_line(path, lines[0]) else 0
    if lines[at:at + 1] == [line]:
        return False
    old = [i for i, x in enumerate(lines[:4]) if OLD.search(x)]
    lines = [x for i, x in enumerate(lines) if i not in old]
    at = 1 if lines and keep_first_line(path, lines[0]) else 0
    lines.insert(at, line)
    path.write_text(bom + newline.join(lines), encoding='utf-8', newline='')
    return True


def main():
    if '--check' in sys.argv:
        bad = provenance.problems(ROOT)
        if bad:
            print('Missing or invalid signatures:', *bad, sep='\n  ')
        else:
            print('All signatures are valid.')
        raise SystemExit(1 if bad else 0)
    changed = [p for p in provenance.sources(ROOT) if sign(p)]
    print(f'{len(changed)} file(s) signed.')


if __name__ == '__main__':
    main()
