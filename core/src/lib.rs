// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:d48b00973104f400 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! XDC Vigil security core.
//!
//! Everything that decides whether Vigil trusts a server lives here, so it is written once and shared by
//! every platform: QR parsing, the pairing transcript and SAS, verification of Keel's identity signature,
//! device keys, signed requests and the typed client for the Keel device API.
//!
//! Protocol: `docs/vigil-pairing.md` in xdc-dash.server (v1). Any verification failure is an error;
//! there is no "continue anyway" path.

#![forbid(unsafe_code)]
#![deny(missing_debug_implementations)]

pub mod account;
pub mod b64;
pub mod client;
pub mod error;
pub mod handoff;
pub mod keys;
pub mod link;
pub mod model;
pub mod nonce;
pub mod pairing;
pub mod qr;
pub mod signing;
pub mod time;
pub mod update;
pub mod vault;

pub use client::{HttpRequest, HttpResponse, KeelClient, ServerBinding, Transport};
pub use error::{Error, Result};
pub use keys::{DeviceKey, KeelKey};
pub use pairing::{ClaimRequest, ClaimVerified, PairState};
pub use qr::PairOffer;

/// Protocol version implemented by this crate.
pub const PROTOCOL_VERSION: u32 = 1;
