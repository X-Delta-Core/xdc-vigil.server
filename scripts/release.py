#!/usr/bin/env python3
# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:eee9c460d2391fd9 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Signs Vigil releases for the in-app updater (core/src/update.rs).

  python scripts/release.py keygen <file outside the repository>
      New Ed25519 release key. Writes the private seed (base64url) to the file and prints the public key to
      pin in RELEASE_KEYS (core/src/update.rs). Put the private seed in the GitHub secret VIGIL_RELEASE_KEY.

  python scripts/release.py sign <dist folder> --version X.Y.Z [--ios-url URL]
      Writes <dist>/vigil-update.json listing every known asset in the folder (size, SHA-256) and
      <dist>/vigil-update.json.sig. The private seed comes from the VIGIL_RELEASE_KEY environment variable
      or from --key-file.

  python scripts/release.py sign <dist folder> --version X.Y.Z --tag vX.Y.Z-proto.N --channel prototype --unsigned
      Prototype release without the release key: writes the manifest only (no .sig). The app's updater
      refuses it, so prototype users update by downloading the installer again.

  python scripts/release.py verify <dist folder> --public-key KEY
      Checks the signature and every listed file, like the app does.

Needs: pip install 'cryptography>=42'."""
import argparse
import base64
import hashlib
import json
import os
import re
import sys
from pathlib import Path

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

ROOT = Path(__file__).resolve().parent.parent
DOMAIN = b'XDC-VIGIL-UPDATE-v1\n'
MANIFEST = 'vigil-update.json'
SIGNATURE = 'vigil-update.json.sig'
# Asset file name -> (platform id as in core/src/update.rs Platform, kind). These names are stable: Keel links
# to https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/<name>.
#   update     what the in-app updater downloads and installs
#   installer  first-install download (Android has none: its update APK is also the installer)
ASSETS = {
    'Vigil-Setup-x64.exe': ('windows-x64', 'installer'),
    'Vigil-macOS.dmg': ('macos-universal', 'installer'),
    'vigil-windows-x64.zip': ('windows-x64', 'update'),
    'vigil-macos-universal.zip': ('macos-universal', 'update'),
    'vigil-linux-x64.tar.gz': ('linux-x64', 'update'),
    'vigil-android.apk': ('android', 'update'),
}
VERSION = re.compile(r'^(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})$')


def b64(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b'=').decode()


def unb64(text: str) -> bytes:
    text = text.strip()
    if '=' in text:
        raise SystemExit('base64url must be unpadded')
    return base64.urlsafe_b64decode(text + '=' * (-len(text) % 4))


def private_key(key_file: str | None) -> Ed25519PrivateKey:
    raw = Path(key_file).read_text().strip() if key_file else os.environ.get('VIGIL_RELEASE_KEY', '').strip()
    if not raw:
        raise SystemExit('No release key: set VIGIL_RELEASE_KEY or pass --key-file')
    seed = unb64(raw)
    if len(seed) != 32:
        raise SystemExit('Release key must be a 32-byte Ed25519 seed (base64url)')
    return Ed25519PrivateKey.from_private_bytes(seed)


def public_b64(key: Ed25519PrivateKey) -> str:
    return b64(key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw))


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def app_version() -> str:
    pubspec = (ROOT / 'app' / 'pubspec.yaml').read_text(encoding='utf-8')
    m = re.search(r'^version:\s*([0-9.]+)', pubspec, re.M)
    dart = (ROOT / 'app' / 'lib' / 'version.dart').read_text(encoding='utf-8')
    d = re.search(r"baseVersion = '([0-9.]+)'", dart)
    if not m or not d or m.group(1) != d.group(1):
        raise SystemExit('app/pubspec.yaml and app/lib/version.dart disagree on the version')
    return m.group(1)


def keygen(path: str) -> None:
    out = Path(path).resolve()
    try:
        out.relative_to(ROOT)
        raise SystemExit(f'Refusing to write a private key inside the repository ({ROOT}). Choose a path outside it.')
    except ValueError:
        pass
    if out.exists():
        raise SystemExit(f'{out} already exists')
    key = Ed25519PrivateKey.generate()
    seed = key.private_bytes_raw()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(b64(seed) + '\n')
    try:
        os.chmod(out, 0o600)
    except OSError:
        pass
    print(f'Private seed written to {out} (keep it secret; store it as the VIGIL_RELEASE_KEY secret).')
    print(f'Public key: {public_b64(key)}')


TAG = re.compile(r'^v(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})(-proto\.[1-9][0-9]{0,9})?$')


def sign(dist: str, version: str, ios_url: str | None, key_file: str | None,
         tag: str | None = None, channel: str = 'stable', unsigned: bool = False) -> None:
    """Writes the manifest; signs it unless `unsigned` (prototype releases built without the release key:
    no .sig is published, so the in-app updater refuses them and updates stay manual)."""
    folder = Path(dist)
    if channel not in ('stable', 'prototype'):
        raise SystemExit('--channel must be stable or prototype')
    if tag is not None and (not TAG.match(tag) or not tag.startswith(f'v{version}')):
        raise SystemExit(f'Bad tag {tag!r} for version {version}')
    if not VERSION.match(version):
        raise SystemExit(f'Bad version {version!r}: expected MAJOR.MINOR.PATCH')
    base = app_version()
    if channel == 'prototype':
        # Prototypes are MAJOR.MINOR.<run number> of the pubspec version: always increasing, so apps update.
        bmaj, bmin, bpat = (int(x) for x in base.split('.'))
        vmaj, vmin, vpat = (int(x) for x in version.split('.'))
        if (vmaj, vmin) != (bmaj, bmin) or vpat < bpat:
            raise SystemExit(f'Prototype version {version} must be {bmaj}.{bmin}.<run number> (pubspec {base})')
    elif version != base:
        raise SystemExit(f'Version {version} does not match app/pubspec.yaml ({base})')
    if ios_url and not re.match(r'^https://(apps|testflight)\.apple\.com/', ios_url):
        raise SystemExit('--ios-url must be an https App Store or TestFlight link')
    assets = []
    for name, (platform, kind) in ASSETS.items():
        p = folder / name
        if p.is_file():
            assets.append({'platform': platform, 'kind': kind, 'name': name, 'size': p.stat().st_size, 'sha256': sha256(p)})
    if not assets:
        raise SystemExit(f'No release assets found in {folder} (expected any of {", ".join(ASSETS)})')
    manifest = {'v': 1, 'app': 'xdc-vigil', 'version': version, 'channel': channel, 'assets': assets, 'links': {'ios': ios_url}}
    if tag:
        manifest['tag'] = tag
    data = (json.dumps(manifest, indent=2, sort_keys=True) + '\n').encode()
    if unsigned:
        (folder / MANIFEST).write_bytes(data)
        (folder / SIGNATURE).unlink(missing_ok=True)
        print(f'Unsigned manifest: {len(assets)} asset(s) for {version} ({tag or "no tag"}, {channel})')
    else:
        key = private_key(key_file)
        (folder / MANIFEST).write_bytes(data)
        (folder / SIGNATURE).write_text(b64(key.sign(DOMAIN + data)) + '\n')
        print(f'Signed {len(assets)} asset(s) for {version} ({tag or "no tag"}, {channel}) with key {public_b64(key)}')
    for a in assets:
        print(f"  {a['platform']:16} {a['kind']:9} {a['name']:28} {a['size']:>12} {a['sha256']}")


def verify(dist: str, public_key: str) -> None:
    folder = Path(dist)
    data = (folder / MANIFEST).read_bytes()
    sig = unb64((folder / SIGNATURE).read_text())
    Ed25519PublicKey.from_public_bytes(unb64(public_key)).verify(sig, DOMAIN + data)
    manifest = json.loads(data)
    for a in manifest['assets']:
        p = folder / a['name']
        if p.stat().st_size != a['size'] or sha256(p) != a['sha256']:
            raise SystemExit(f"{a['name']} does not match the manifest")
    print(f"OK: {manifest['version']}, {len(manifest['assets'])} asset(s), signature valid")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    k = sub.add_parser('keygen')
    k.add_argument('path')
    s = sub.add_parser('sign')
    s.add_argument('dist')
    s.add_argument('--version', required=True)
    s.add_argument('--ios-url')
    s.add_argument('--key-file')
    s.add_argument('--tag', help='release tag, e.g. v0.1.0 or v0.1.0-proto.42')
    s.add_argument('--channel', default='stable', help='stable or prototype')
    s.add_argument('--unsigned', action='store_true', help='write the manifest without a signature (prototype without release key)')
    v = sub.add_parser('verify')
    v.add_argument('dist')
    v.add_argument('--public-key', required=True)
    a = ap.parse_args()
    if a.cmd == 'keygen':
        keygen(a.path)
    elif a.cmd == 'sign':
        sign(a.dist, a.version, a.ios_url, a.key_file, a.tag, a.channel, a.unsigned)
    else:
        verify(a.dist, a.public_key)


if __name__ == '__main__':
    sys.exit(main())
