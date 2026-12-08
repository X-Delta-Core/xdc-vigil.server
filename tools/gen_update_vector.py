# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:f6053627e61a678f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Writes core/tests/vectors/update-v1.json: a release manifest signed exactly like scripts/release.py does,
with a fixed PUBLIC test seed (32 bytes of 0x07; never a real release key). core/tests/vectors.rs checks that
the Rust updater accepts it, so the Python signer and the Rust verifier cannot drift apart.

Usage: python tools/gen_update_vector.py [--check]"""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'scripts'))
import release  # noqa: E402
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey  # noqa: E402

OUT = ROOT / 'core' / 'tests' / 'vectors' / 'update-v1.json'


def build() -> str:
    key = Ed25519PrivateKey.from_private_bytes(bytes([7]) * 32)
    asset = b'vigil test asset\n'
    manifest = {
        'v': 1, 'app': 'xdc-vigil', 'version': '0.2.0',
        'assets': [
            {'platform': 'windows-x64', 'kind': 'installer', 'name': 'Vigil-Setup-x64.exe', 'size': len(asset), 'sha256': hashlib.sha256(asset).hexdigest()},
            {'platform': 'windows-x64', 'kind': 'update', 'name': 'vigil-windows-x64.zip', 'size': len(asset), 'sha256': hashlib.sha256(asset).hexdigest()},
        ],
        'links': {'ios': None},
    }
    data = (json.dumps(manifest, indent=2, sort_keys=True) + '\n').encode()
    vector = {
        'comment': 'Test vector only. Seed is 32 bytes of 0x07 and is public.',
        'public_key': release.public_b64(key),
        'manifest': data.decode(),
        'signature': release.b64(key.sign(release.DOMAIN + data)),
        'asset': asset.decode(),
    }
    return json.dumps(vector, indent=2) + '\n'


if __name__ == '__main__':
    text = build()
    if '--check' in sys.argv:
        ok = OUT.read_text(encoding='utf-8') == text
        print('update vector up to date' if ok else 'update vector differs; run python tools/gen_update_vector.py')
        raise SystemExit(0 if ok else 1)
    OUT.write_text(text, encoding='utf-8', newline='\n')
    print(f'wrote {OUT}')
