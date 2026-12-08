# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:d385946d38db5a09 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Reference implementation of the Vigil pairing and request-signing rules (docs/vigil-pairing.md in xdc-dash.server).

Independent from the Rust core on purpose: both must produce the same bytes for the vectors in
core/tests/vectors/vigil-v1.json. Keel can import this module (or copy its few functions) to cross-check.
Requires: pip install cryptography"""
import base64
import hashlib
from urllib.parse import parse_qsl, quote, urlsplit

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

PAIR_LABEL = b'XDC-VIGIL-PAIR-v1'
REQ_LABEL = 'XDC-VIGIL-REQ-v1'
TOKEN_BYTES = 16


def b64u(data: bytes) -> str:
    """base64url without padding (the only form the protocol uses)."""
    return base64.urlsafe_b64encode(data).rstrip(b'=').decode('ascii')


def unb64u(text: str) -> bytes:
    if '=' in text:
        raise ValueError('padding is not allowed')
    return base64.urlsafe_b64decode(text + '=' * (-len(text) % 4))


def public_key(seed: bytes) -> bytes:
    key = Ed25519PrivateKey.from_private_bytes(seed).public_key()
    return key.public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)


def sign(seed: bytes, message: bytes) -> bytes:
    return Ed25519PrivateKey.from_private_bytes(seed).sign(message)


def verify(public: bytes, signature: bytes, message: bytes) -> bool:
    try:
        Ed25519PublicKey.from_public_bytes(public).verify(signature, message)
        return True
    except Exception:
        return False


def pair_uri(url: str, token: bytes, keel_key: bytes) -> str:
    """Same construction as Keel's vigil.pair_uri: `u` percent-encoded with no safe characters."""
    return f'vigil://pair?v=1&u={quote(url, safe="")}&t={b64u(token)}&k={b64u(keel_key)}'


def parse_pair_uri(uri: str) -> dict:
    parts = urlsplit(uri)
    if parts.scheme != 'vigil' or parts.netloc != 'pair':
        raise ValueError('not a vigil pairing URI')
    pairs = parse_qsl(parts.query, strict_parsing=True)
    q = dict(pairs)
    if len(q) != len(pairs) or set(q) != {'v', 'u', 't', 'k'} or q['v'] != '1':
        raise ValueError('bad parameters')
    token, keel_key = unb64u(q['t']), unb64u(q['k'])
    if len(token) != TOKEN_BYTES or len(keel_key) != 32:
        raise ValueError('bad length')
    return {'url': q['u'], 'token': token, 'keel_key': keel_key}


def transcript(token: bytes, keel_key: bytes, device_key: bytes, nonce: bytes) -> bytes:
    return hashlib.sha256(PAIR_LABEL + token + keel_key + device_key + nonce).digest()


def sas(transcript_hash: bytes) -> str:
    return f'{int.from_bytes(transcript_hash[:4], "big") % 1_000_000:06d}'


def request_message(method: str, path: str, time: int, nonce: str, body: bytes) -> bytes:
    return f'{REQ_LABEL}\n{method}\n{path}\n{time}\n{nonce}\n{hashlib.sha256(body).hexdigest()}'.encode()
