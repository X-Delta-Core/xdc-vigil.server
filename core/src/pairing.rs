// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:d698fdc2bb82becf - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Pairing (contract sections 2 and 4): claim body, transcript, SAS, Keel signature and status parsing.

use serde::{Deserialize, Serialize};
use serde_json::Value;
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::{DeviceKey, KeelKey};
use crate::model::Hardware;
use crate::nonce;
use crate::qr::{check_name, display_name, PairOffer, TOKEN_BYTES};

pub const PAIR_LABEL: &[u8] = b"XDC-VIGIL-PAIR-v1";
/// Phones pair by QR code; desktops only through delegation (contract section 6).
pub const PHONE_PLATFORMS: [&str; 2] = ["android", "ios"];
pub const DESKTOP_PLATFORMS: [&str; 3] = ["macos", "windows", "linux"];
/// Polling rules from section 4.
pub const STATUS_POLL_SECONDS: u64 = 2;
pub const STATUS_MAX_SECONDS: u64 = 300;

/// `SHA-256("XDC-VIGIL-PAIR-v1" || t || keel_key || device_key || nonce)` over the raw bytes.
pub fn transcript(token: &[u8; TOKEN_BYTES], keel_key: &[u8; 32], device_key: &[u8; 32], nonce: &[u8; 16]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update(PAIR_LABEL);
    h.update(token);
    h.update(keel_key);
    h.update(device_key);
    h.update(nonce);
    h.finalize().into()
}

/// First 4 bytes as big-endian u32, mod 1 000 000, zero-padded to 6 digits.
pub fn sas(transcript: &[u8; 32]) -> String {
    let n = u32::from_be_bytes([transcript[0], transcript[1], transcript[2], transcript[3]]);
    format!("{:06}", n % 1_000_000)
}

/// Identifiers that Keel returns and Vigil later puts in headers or bodies: short, plain ASCII only.
pub fn check_id(id: &str) -> Result<()> {
    let ok = !id.is_empty() && id.len() <= 128 && id.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b':'));
    if ok { Ok(()) } else { Err(Error::BadResponse("identifier")) }
}

pub fn check_phone_platform(platform: &str) -> Result<()> {
    if PHONE_PLATFORMS.contains(&platform) { Ok(()) } else { Err(Error::InvalidInput("platform")) }
}

pub fn check_desktop_platform(platform: &str) -> Result<()> {
    if DESKTOP_PLATFORMS.contains(&platform) { Ok(()) } else { Err(Error::InvalidInput("platform")) }
}

pub fn check_device_name(name: &str) -> Result<()> {
    check_name(name).map_err(|_| Error::InvalidInput("device name"))
}

/// Body of `POST {u}/api/vigil/pair/claim`. Field order matches the contract.
#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct ClaimRequest {
    pub v: u32,
    pub token: String,
    pub device_key: String,
    pub name: String,
    pub platform: String,
    pub nonce: String,
}

/// State kept between sending the claim and checking Keel's answer.
#[derive(Debug)]
pub struct ClaimSession {
    pub url: String,
    pub keel_key: KeelKey,
    pub device_key: [u8; 32],
    pub transcript: [u8; 32],
    pub sas: String,
    pub request: ClaimRequest,
}

impl ClaimSession {
    pub fn new(offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str) -> Result<Self> {
        Self::with_nonce(offer, device, name, platform, nonce::random16()?)
    }

    /// Deterministic variant for tests and vectors.
    pub fn with_nonce(offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str, nonce: [u8; 16]) -> Result<Self> {
        check_phone_platform(platform)?;
        Self::build(offer, device, name, platform, nonce)
    }

    /// Contract section 1.1 (computer without a phone): the same claim, from a code pasted on a desktop.
    /// Only desktop platforms; Keel refuses a desktop claim on a phone offer and the other way round.
    pub fn new_desktop(offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str) -> Result<Self> {
        Self::desktop_with_nonce(offer, device, name, platform, nonce::random16()?)
    }

    pub fn desktop_with_nonce(offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str, nonce: [u8; 16]) -> Result<Self> {
        check_desktop_platform(platform)?;
        Self::build(offer, device, name, platform, nonce)
    }

    fn build(offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str, nonce: [u8; 16]) -> Result<Self> {
        check_device_name(name)?;
        let device_key = device.public_bytes();
        let th = transcript(&offer.token, &offer.keel_key.to_bytes(), &device_key, &nonce);
        Ok(Self {
            url: offer.url.clone(),
            keel_key: offer.keel_key,
            device_key,
            transcript: th,
            sas: sas(&th),
            request: ClaimRequest {
                v: crate::PROTOCOL_VERSION,
                token: offer.token_b64(),
                device_key: b64::encode(&device_key),
                name: name.to_owned(),
                platform: platform.to_owned(),
                nonce: b64::encode(&nonce),
            },
        })
    }

    pub fn body(&self) -> Vec<u8> {
        serde_json::to_vec(&self.request).expect("claim body serializes")
    }

    /// Checks Keel's answer: the SAS must match ours and `keel_sig` must verify against the pinned key.
    pub fn verify_response(&self, body: &[u8]) -> Result<ClaimVerified> {
        #[derive(Deserialize)]
        struct Raw {
            request: String,
            sas: String,
            keel_sig: String,
        }
        let raw: Raw = serde_json::from_slice(body).map_err(|_| Error::BadResponse("claim"))?;
        check_id(&raw.request)?;
        let signature = b64::decode(&raw.keel_sig).map_err(|_| Error::KeelSignature)?;
        self.keel_key.verify(&self.transcript, &signature)?;
        if raw.sas.len() != 6 || !bool::from(raw.sas.as_bytes().ct_eq(self.sas.as_bytes())) {
            return Err(Error::SasMismatch);
        }
        Ok(ClaimVerified { request_id: raw.request, sas: self.sas.clone() })
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClaimVerified {
    pub request_id: String,
    pub sas: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Role {
    Operator,
    Admin,
}

impl Role {
    pub fn parse(text: &str) -> Result<Self> {
        match text {
            "operator" => Ok(Role::Operator),
            "admin" => Ok(Role::Admin),
            _ => Err(Error::BadResponse("role")),
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Role::Operator => "operator",
            Role::Admin => "admin",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ServerInfo {
    pub id: String,
    pub name: String,
    pub url: String,
    /// Machine type from Keel (display only). Omitted when unknown, so bindings stored before this field
    /// existed, and the bytes of hand-off bundles, stay the same.
    #[serde(default, deserialize_with = "crate::model::lenient_hardware", skip_serializing_if = "Hardware::is_unknown")]
    pub hardware: Hardware,
}

impl ServerInfo {
    pub fn new(id: impl Into<String>, name: impl Into<String>, url: impl Into<String>) -> Self {
        ServerInfo { id: id.into(), name: name.into(), url: url.into(), hardware: Hardware::default() }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum PairState {
    Pending,
    Rejected,
    Expired,
    Approved { device: String, server: ServerInfo, role: Role },
}

impl PairState {
    pub fn is_final(&self) -> bool {
        !matches!(self, PairState::Pending)
    }

    /// Body of `POST pair/status`.
    pub fn request_body(request_id: &str) -> Result<Vec<u8>> {
        check_id(request_id).map_err(|_| Error::InvalidInput("request id"))?;
        Ok(serde_json::to_vec(&serde_json::json!({ "request": request_id })).expect("status body serializes"))
    }

    pub fn parse(body: &[u8]) -> Result<Self> {
        let value: Value = serde_json::from_slice(body).map_err(|_| Error::BadResponse("status"))?;
        let text = |v: &Value, key: &str| v.get(key).and_then(Value::as_str).map(str::to_owned).ok_or(Error::BadResponse("status"));
        match value.get("state").and_then(Value::as_str) {
            Some("pending") => Ok(PairState::Pending),
            Some("rejected") => Ok(PairState::Rejected),
            Some("expired") => Ok(PairState::Expired),
            Some("approved") => {
                let device = text(&value, "device")?;
                check_id(&device)?;
                let server = value.get("server").ok_or(Error::BadResponse("status"))?;
                let info = ServerInfo {
                    id: text(server, "id")?,
                    name: display_name(&text(server, "name")?),
                    url: text(server, "url")?,
                    hardware: Hardware::from_value(server.get("hardware")),
                };
                check_id(&info.id)?;
                if info.url.len() > 2048 {
                    return Err(Error::BadResponse("server url"));
                }
                let role = Role::parse(&text(&value, "role")?)?;
                Ok(PairState::Approved { device, server: info, role })
            }
            _ => Err(Error::BadResponse("status")),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn offer_and_keel() -> (PairOffer, DeviceKey) {
        let keel = DeviceKey::from_seed(&[1u8; 32]).unwrap();
        let uri = format!(
            "vigil://pair?v=1&u={}&t={}&k={}",
            "https%3A%2F%2Fpanel.example.test",
            b64::encode(&[2u8; 16]),
            keel.public_b64()
        );
        (PairOffer::parse(&uri, false).unwrap(), keel)
    }

    fn response(session: &ClaimSession, keel: &DeviceKey, sas: &str) -> Vec<u8> {
        serde_json::to_vec(&serde_json::json!({
            "request": "r-1", "sas": sas, "keel_sig": b64::encode(&keel.sign(&session.transcript))
        }))
        .unwrap()
    }

    #[test]
    fn sas_math() {
        let mut t = [0u8; 32];
        t[..4].copy_from_slice(&0xFFFF_FFFFu32.to_be_bytes());
        assert_eq!(sas(&t), "967295");
        t[..4].copy_from_slice(&42u32.to_be_bytes());
        assert_eq!(sas(&t), "000042");
    }

    #[test]
    fn claim_verifies_good_response() {
        let (offer, keel) = offer_and_keel();
        let device = DeviceKey::from_seed(&[5u8; 32]).unwrap();
        let s = ClaimSession::with_nonce(&offer, &device, "Pixel de teste", "android", [6u8; 16]).unwrap();
        let ok = s.verify_response(&response(&s, &keel, &s.sas)).unwrap();
        assert_eq!(ok.request_id, "r-1");
        assert_eq!(ok.sas, s.sas);
    }

    #[test]
    fn claim_rejects_wrong_key_wrong_sas_and_tampering() {
        let (offer, keel) = offer_and_keel();
        let device = DeviceKey::from_seed(&[5u8; 32]).unwrap();
        let s = ClaimSession::with_nonce(&offer, &device, "Pixel de teste", "android", [6u8; 16]).unwrap();
        let impostor = DeviceKey::from_seed(&[9u8; 32]).unwrap();
        assert_eq!(s.verify_response(&response(&s, &impostor, &s.sas)).unwrap_err(), Error::KeelSignature);
        assert_eq!(s.verify_response(&response(&s, &keel, "000000")).unwrap_err(), Error::SasMismatch);
        assert!(s.verify_response(b"{}").is_err());
        assert!(s.verify_response(b"not json").is_err());
        let bad_id = serde_json::to_vec(&serde_json::json!({"request": "a\r\nb", "sas": s.sas, "keel_sig": b64::encode(&keel.sign(&s.transcript))})).unwrap();
        assert!(s.verify_response(&bad_id).is_err());
    }

    #[test]
    fn desktop_claim_is_the_same_claim_with_desktop_platforms_only() {
        let (offer, keel) = offer_and_keel();
        let device = DeviceKey::from_seed(&[5u8; 32]).unwrap();
        let d = ClaimSession::desktop_with_nonce(&offer, &device, "PC do estudio", "windows", [6u8; 16]).unwrap();
        let p = ClaimSession::with_nonce(&offer, &device, "PC do estudio", "android", [6u8; 16]).unwrap();
        // Same transcript and code: only the platform field differs.
        assert_eq!(d.transcript, p.transcript);
        assert_eq!(d.request.platform, "windows");
        assert!(d.verify_response(&response(&d, &keel, &d.sas)).is_ok());
        assert!(ClaimSession::desktop_with_nonce(&offer, &device, "PC", "android", [6u8; 16]).is_err());
        assert!(ClaimSession::with_nonce(&offer, &device, "PC", "linux", [6u8; 16]).is_err());
    }

    #[test]
    fn claim_input_validation() {
        let (offer, _) = offer_and_keel();
        let device = DeviceKey::from_seed(&[5u8; 32]).unwrap();
        assert!(ClaimSession::with_nonce(&offer, &device, "", "android", [0; 16]).is_err());
        assert!(ClaimSession::with_nonce(&offer, &device, "ok", "plan9", [0; 16]).is_err());
        assert!(ClaimSession::with_nonce(&offer, &device, "ok", "windows", [0; 16]).is_err());
        assert!(ClaimSession::with_nonce(&offer, &device, &"x".repeat(61), "ios", [0; 16]).is_err());
        assert!(ClaimSession::with_nonce(&offer, &device, "bad\nname", "ios", [0; 16]).is_err());
    }

    #[test]
    fn status_parsing() {
        assert_eq!(PairState::parse(br#"{"state":"pending"}"#).unwrap(), PairState::Pending);
        assert_eq!(PairState::parse(br#"{"state":"rejected"}"#).unwrap(), PairState::Rejected);
        assert_eq!(PairState::parse(br#"{"state":"expired"}"#).unwrap(), PairState::Expired);
        let approved = PairState::parse(
            br#"{"state":"approved","device":"d-1","server":{"id":"s-1","name":"demo-web-01","url":"https://panel.example.test"},"role":"admin"}"#,
        )
        .unwrap();
        assert!(matches!(approved, PairState::Approved { role: Role::Admin, .. }));
        // Older Keel: no hardware, which is "unknown" and is not written into the stored binding.
        let PairState::Approved { server, .. } = approved else { unreachable!() };
        assert!(server.hardware.is_unknown());
        assert!(!serde_json::to_string(&server).unwrap().contains("hardware"));
        // Newer Keel: hardware is kept with the binding; a malformed one never rejects the approval.
        let with_hw = PairState::parse(
            br#"{"state":"approved","device":"d-1","server":{"id":"s-1","name":"m","url":"https://panel.example.test","hardware":{"kind":"mac-studio","vendor":"Apple","model":null,"provider":null}},"role":"operator"}"#,
        )
        .unwrap();
        let PairState::Approved { server, .. } = with_hw else { unreachable!() };
        assert_eq!(server.hardware.kind, crate::model::HardwareKind::MacStudio);
        let back: ServerInfo = serde_json::from_str(&serde_json::to_string(&server).unwrap()).unwrap();
        assert_eq!(back, server);
        let bad_hw = PairState::parse(
            br#"{"state":"approved","device":"d-1","server":{"id":"s-1","name":"m","url":"u","hardware":"mac"},"role":"operator"}"#,
        )
        .unwrap();
        assert!(matches!(bad_hw, PairState::Approved { ref server, .. } if server.hardware.is_unknown()));
        assert!(PairState::parse(br#"{"state":"approved","device":"d-1","server":{"id":"s-1","name":"x","url":"u"},"role":"root"}"#).is_err());
        assert!(PairState::parse(br#"{"state":"approved","device":"d 1","server":{"id":"s-1","name":"x","url":"u"},"role":"admin"}"#).is_err());
        assert!(PairState::parse(br#"{"state":"weird"}"#).is_err());
        assert_eq!(PairState::request_body("r-1").unwrap(), br#"{"request":"r-1"}"#.to_vec());
    }
}
