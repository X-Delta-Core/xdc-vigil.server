# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:e1ee18a37a151efd - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Generates core/tests/vectors/account-v1.json (Vigil account, docs/account.md section 10) from fixed inputs.

Usage:  python tools/gen_account_vectors.py            write the file
        python tools/gen_account_vectors.py --check    fail if the committed file differs
xdc-api keeps an identical copy in dotnet/tests/Xdc.Api.Tests/vigil-account-v1.json.
All keys here are test-only values made of counting bytes. Never use them anywhere else."""
import base64
import hashlib
import json
import sys
from pathlib import Path

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
from cryptography.hazmat.primitives.ciphers.aead import ChaCha20Poly1305
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

OUT = Path(__file__).resolve().parent.parent / 'core' / 'tests' / 'vectors' / 'account-v1.json'

REQ_LABEL = 'XDC-VIGIL-ACCOUNT-v1'
COMMIT_LABEL = b'XDC-VIGIL-LINK-COMMIT-v1'
SAS_LABEL = 'XDC-VIGIL-LINK-v1'
WRAP_SIG_LABEL = 'XDC-VIGIL-WRAP-SIG-v1'
WRAP_INFO = b'XDC-VIGIL-VAULT-WRAP-v1'
DATA_INFO = b'XDC-VIGIL-VAULT-DATA-v1'
VAULT_AAD = 'XDC-VIGIL-VAULT-v1'


def counting(start: int, size: int) -> bytes:
    return bytes((start + i) & 0xff for i in range(size))


def b64(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b'=').decode()


def raw(public) -> bytes:
    return public.public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)


def ed_public(seed: bytes) -> bytes:
    return raw(Ed25519PrivateKey.from_private_bytes(seed).public_key())


def ed_sign(seed: bytes, message: bytes) -> bytes:
    return Ed25519PrivateKey.from_private_bytes(seed).sign(message)


def x_public(private: bytes) -> bytes:
    return raw(X25519PrivateKey.from_private_bytes(private).public_key())


def hkdf(ikm: bytes, salt, info: bytes) -> bytes:
    return HKDF(algorithm=hashes.SHA256(), length=32, salt=salt, info=info).derive(ikm)


def request_message(method: str, path: str, time: int, nonce: str, body: bytes) -> str:
    return f'{REQ_LABEL}\n{method}\n{path}\n{time}\n{nonce}\n{hashlib.sha256(body).hexdigest()}'


def commit(r_new: bytes) -> bytes:
    return hashlib.sha256(COMMIT_LABEL + r_new).digest()


def sas(account: str, link: str, new_sign: bytes, new_box: bytes, old_sign: bytes, old_box: bytes, r_new: bytes, r_old: bytes) -> str:
    h = hashlib.sha256(f'{SAS_LABEL}\n{account}\n{link}\n'.encode() + new_sign + new_box + old_sign + old_box + r_new + r_old).digest()
    return f'{int.from_bytes(h[:4], "big") % 1_000_000:06d}'


def wrap(vault_key: bytes, eph_private: bytes, recipient_box: bytes, account: str, epoch: int, nonce: bytes) -> bytes:
    eph = X25519PrivateKey.from_private_bytes(eph_private)
    eph_public = raw(eph.public_key())
    shared = eph.exchange(X25519PublicKey.from_public_bytes(recipient_box))
    assert shared != bytes(32)
    key = hkdf(shared, eph_public + recipient_box, WRAP_INFO + f'{account}\n{epoch}'.encode())
    return eph_public + nonce + ChaCha20Poly1305(key).encrypt(nonce, vault_key, recipient_box)


def wrap_sig_message(account: str, recipient: str, epoch: int, wrapped: bytes) -> str:
    return f'{WRAP_SIG_LABEL}\n{account}\n{recipient}\n{epoch}\n{b64(wrapped)}'


def seal_vault(vault_key: bytes, account: str, epoch: int, version: int, plain: bytes, nonce: bytes) -> bytes:
    key = hkdf(vault_key, None, DATA_INFO)
    aad = f'{VAULT_AAD}\n{account}\n{epoch}\n{version}'.encode()
    return nonce + ChaCha20Poly1305(key).encrypt(nonce, plain, aad)


def build() -> dict:
    account = '00000000-0000-4000-8000-000000000001'
    link = 'al_00112233445566778899aabb'
    new_device = 'ad_00112233445566778899aabb'
    old_device = 'ad_ffeeddccbbaa998877665544'

    new_seed, new_box_private = counting(0x00, 32), counting(0x20, 32)
    old_seed, old_box_private = counting(0x80, 32), counting(0xa0, 32)
    new_sign, new_box = ed_public(new_seed), x_public(new_box_private)
    old_sign, old_box = ed_public(old_seed), x_public(old_box_private)

    nonce16 = counting(0x00, 16)
    body = b'{"version":2,"epoch":1,"blob":"AAEC"}'
    message = request_message('PUT', '/api/vigil/vault', 1765139000, b64(nonce16), body)
    exchange_body = b'{"code":"' + b'ab' * 32 + b'"}'
    exchange_message = request_message('POST', '/api/vigil/auth/exchange', 1765139000, b64(counting(0x10, 16)), exchange_body)

    verifier = b64(counting(0x30, 32))
    r_new, r_old = counting(0x40, 16), counting(0x50, 16)

    vault_key = counting(0xc0, 32)
    wrapped = wrap(vault_key, counting(0x60, 32), new_box, account, 1, counting(0x70, 12))
    wrap_message = wrap_sig_message(account, new_device, 1, wrapped)

    plain = b'{"v":1,"devices":[],"servers":[]}'
    blob = seal_vault(vault_key, account, 1, 2, plain, counting(0x90, 12))

    return {
        'about': 'Vigil account v1 (docs/account.md section 10). Generated by tools/gen_account_vectors.py. Test-only keys.',
        'keys': {
            'new_sign_seed': counting(0x00, 32).hex(), 'new_sign_key': b64(new_sign),
            'new_box_private': new_box_private.hex(), 'new_box_key': b64(new_box),
            'old_sign_seed': old_seed.hex(), 'old_sign_key': b64(old_sign),
            'old_box_private': old_box_private.hex(), 'old_box_key': b64(old_box),
        },
        'request': {
            'device': new_device, 'method': 'PUT', 'path': '/api/vigil/vault', 'time': 1765139000, 'nonce': b64(nonce16),
            'body': body.decode(), 'message': message, 'signature': b64(ed_sign(new_seed, message.encode())),
        },
        'exchange_request': {
            'device': b64(new_sign), 'method': 'POST', 'path': '/api/vigil/auth/exchange', 'time': 1765139000, 'nonce': b64(counting(0x10, 16)),
            'body': exchange_body.decode(), 'message': exchange_message, 'signature': b64(ed_sign(new_seed, exchange_message.encode())),
        },
        'pkce': {'verifier': verifier, 'challenge': b64(hashlib.sha256(verifier.encode()).digest())},
        'link': {
            'account': account, 'link': link, 'r_new': b64(r_new), 'r_old': b64(r_old), 'commit': b64(commit(r_new)),
            'sas': sas(account, link, new_sign, new_box, old_sign, old_box, r_new, r_old),
        },
        'wrap': {
            'account': account, 'epoch': 1, 'recipient': new_device, 'by': old_device, 'vault_key': vault_key.hex(),
            'eph_private': counting(0x60, 32).hex(), 'nonce': counting(0x70, 12).hex(), 'wrapped': b64(wrapped),
            'sig_message': wrap_message, 'sig': b64(ed_sign(old_seed, wrap_message.encode())),
        },
        'vault': {
            'account': account, 'epoch': 1, 'version': 2, 'vault_key': vault_key.hex(), 'plain': plain.decode(),
            'nonce': counting(0x90, 12).hex(), 'blob': b64(blob),
        },
    }


def main() -> None:
    text = json.dumps(build(), indent=2) + '\n'
    if '--check' in sys.argv:
        if not OUT.exists() or OUT.read_text(encoding='utf-8') != text:
            print('account-v1.json is out of date: run python tools/gen_account_vectors.py')
            raise SystemExit(1)
        print('account-v1.json is up to date.')
        return
    OUT.write_text(text, encoding='utf-8', newline='\n')
    print(f'Wrote {OUT}')


if __name__ == '__main__':
    main()
