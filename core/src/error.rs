// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8a0512ee4c48e865 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Error type. Messages never contain key material, tokens or signatures.

use thiserror::Error;

pub type Result<T> = std::result::Result<T, Error>;

#[derive(Debug, Error, Clone, PartialEq, Eq)]
pub enum Error {
    #[error("invalid pairing code: {0}")]
    InvalidQr(&'static str),
    #[error("unsupported protocol version")]
    UnsupportedVersion,
    #[error("invalid encoding: {0}")]
    Encoding(&'static str),
    #[error("invalid key")]
    InvalidKey,
    #[error("server identity could not be verified")]
    KeelSignature,
    #[error("verification code mismatch")]
    SasMismatch,
    #[error("insecure server address")]
    InsecureUrl,
    #[error("invalid input: {0}")]
    InvalidInput(&'static str),
    #[error("unexpected server response: {0}")]
    BadResponse(&'static str),
    /// Keel's `{"detail": ...}` message (Portuguese, cleaned for display) and the HTTP status.
    #[error("{detail} (HTTP {status})")]
    Http { status: u16, detail: String },
    #[error("network error: {0}")]
    Network(String),
    #[error("random number generator failed")]
    Random,
    #[error("sealed data could not be opened")]
    Seal,
    #[error("nonce reuse prevented")]
    NonceReuse,
    #[error("permission denied for this device role")]
    Forbidden,
    /// The Keel dashboard opens only through the server's own tunnel, and it is not open.
    #[error("tunnel closed")]
    TunnelClosed,
    /// An update was refused (signature, version, platform or file hash).
    #[error("update refused: {0}")]
    Update(&'static str),
}
