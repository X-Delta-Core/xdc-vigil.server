// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:edf4a4d41336a19e - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Signed requests (contract section 5).
//!
//! message = "XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH(with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))

use sha2::{Digest, Sha256};

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::DeviceKey;

pub const REQ_LABEL: &str = "XDC-VIGIL-REQ-v1";
pub const H_DEVICE: &str = "X-Vigil-Device";
pub const H_TIME: &str = "X-Vigil-Time";
pub const H_NONCE: &str = "X-Vigil-Nonce";
pub const H_SIGNATURE: &str = "X-Vigil-Signature";

const METHODS: [&str; 4] = ["GET", "POST", "PUT", "DELETE"];

pub fn message(method: &str, path: &str, time: i64, nonce_b64: &str, body: &[u8]) -> Result<String> {
    labeled_message(REQ_LABEL, method, path, time, nonce_b64, body)
}

/// The same message format under another label (the Vigil account uses `XDC-VIGIL-ACCOUNT-v1`), so a
/// signature made for one service can never be replayed to the other.
pub fn labeled_message(label: &str, method: &str, path: &str, time: i64, nonce_b64: &str, body: &[u8]) -> Result<String> {
    if !METHODS.contains(&method) {
        return Err(Error::InvalidInput("method"));
    }
    if !path.starts_with('/') || path.bytes().any(|b| b <= b' ' || b == 0x7f) {
        return Err(Error::InvalidInput("path"));
    }
    if nonce_b64.len() != 22 || b64::decode_exact::<16>(nonce_b64).is_err() {
        return Err(Error::InvalidInput("nonce"));
    }
    let body_hash = hex::encode(Sha256::digest(body));
    Ok(format!("{label}\n{method}\n{path}\n{time}\n{nonce_b64}\n{body_hash}"))
}

/// The four headers of a signed request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignedHeaders {
    pub device: String,
    pub time: String,
    pub nonce: String,
    pub signature: String,
}

impl SignedHeaders {
    pub fn as_pairs(&self) -> [(&'static str, &str); 4] {
        [(H_DEVICE, &self.device), (H_TIME, &self.time), (H_NONCE, &self.nonce), (H_SIGNATURE, &self.signature)]
    }
}

/// Signs one request. `device_header` is the device id, or the device public key for `pair/status`.
pub fn sign_request(key: &DeviceKey, device_header: &str, method: &str, path: &str, time: i64, nonce: &[u8; 16], body: &[u8]) -> Result<SignedHeaders> {
    sign_labeled(REQ_LABEL, key, device_header, method, path, time, nonce, body)
}

/// [`sign_request`] under another label.
#[allow(clippy::too_many_arguments)]
pub fn sign_labeled(label: &str, key: &DeviceKey, device_header: &str, method: &str, path: &str, time: i64, nonce: &[u8; 16], body: &[u8]) -> Result<SignedHeaders> {
    if device_header.is_empty() || device_header.len() > 128 || !device_header.bytes().all(|b| b.is_ascii_graphic()) {
        return Err(Error::InvalidInput("device header"));
    }
    let nonce_b64 = b64::encode(nonce);
    let msg = labeled_message(label, method, path, time, &nonce_b64, body)?;
    Ok(SignedHeaders {
        device: device_header.to_owned(),
        time: time.to_string(),
        nonce: nonce_b64,
        signature: b64::encode(&key.sign(msg.as_bytes())),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::keys::KeelKey;

    #[test]
    fn message_format() {
        let nonce = b64::encode(&[1u8; 16]);
        let m = message("GET", "/api/vigil/v1/summary", 100, &nonce, b"").unwrap();
        assert_eq!(
            m,
            format!("XDC-VIGIL-REQ-v1\nGET\n/api/vigil/v1/summary\n100\n{nonce}\ne3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        );
    }

    #[test]
    fn rejects_injection() {
        let nonce = b64::encode(&[1u8; 16]);
        assert!(message("get", "/x", 1, &nonce, b"").is_err());
        assert!(message("GET", "x", 1, &nonce, b"").is_err());
        assert!(message("GET", "/x\nGET", 1, &nonce, b"").is_err());
        assert!(message("GET", "/x", 1, "short", b"").is_err());
        let key = DeviceKey::from_seed(&[4u8; 32]).unwrap();
        assert!(sign_request(&key, "d\r\n1", "GET", "/x", 1, &[1; 16], b"").is_err());
    }

    #[test]
    fn signature_verifies() {
        let key = DeviceKey::from_seed(&[4u8; 32]).unwrap();
        let h = sign_request(&key, "d-1", "POST", "/api/vigil/v1/tunnel", 1234, &[8u8; 16], br#"{"minutes":30}"#).unwrap();
        let msg = message("POST", "/api/vigil/v1/tunnel", 1234, &h.nonce, br#"{"minutes":30}"#).unwrap();
        let pk = KeelKey::from_bytes(&key.public_bytes()).unwrap();
        pk.verify(msg.as_bytes(), &b64::decode(&h.signature).unwrap()).unwrap();
        assert_eq!(h.time, "1234");
    }
}
