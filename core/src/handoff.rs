// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:448c3e874ec0f467 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Desktop delegation hand-off (contract section 6.1, Keel `docs/vigil-pairing.md`).
//!
//! 1. The desktop shows `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<LAN host:port>&s=<secret>`.
//! 2. The phone scans it and delegates on each chosen server (`POST /api/vigil/v1/devices`). Keel answers with
//!    `keel_sig`, its signature over `delegation_digest(desktop key, device id, server id, url)`.
//! 3. The phone posts a sealed bundle to `http://<h>/vigil/handoff`: ChaCha20-Poly1305 with
//!    key = HKDF-SHA256(s, info = "XDC-VIGIL-HANDOFF-v1" || desktop key), AAD = desktop key.
//!    Only someone who saw the desktop screen knows `s`, so the LAN cannot forge or read it.
//! 4. The desktop opens it, checks every `keel_sig`, pins the key and makes a signed request to the server.

use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};
use hkdf::Hkdf;
use rand_core::{OsRng, RngCore};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use zeroize::Zeroizing;

use crate::b64;
use crate::client::ServerBinding;
use crate::error::{Error, Result};
use crate::keys::KeelKey;
use crate::pairing::{check_desktop_platform, ServerInfo};
use crate::qr::{check_name, decode_text, split_uri, take};

pub const HANDOFF_LABEL: &[u8] = b"XDC-VIGIL-HANDOFF-v1";
pub const MAX_BUNDLE_BYTES: usize = 64 * 1024;
pub const DELEGATE_LABEL: &[u8] = b"XDC-VIGIL-DELEGATE-v1";
/// The desktop stops listening for the hand-off after this long.
pub const LISTEN_SECONDS: u64 = 300;

/// What Keel signs when a phone authorises a desktop (contract 6.1).
pub fn delegation_digest(desktop_key: &[u8; 32], device_id: &str, server_id: &str, url: &str) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update(DELEGATE_LABEL);
    h.update(desktop_key);
    h.update(format!("\n{device_id}\n{server_id}\n{url}").as_bytes());
    h.finalize().into()
}

pub struct DelegateOffer {
    pub desktop_key: KeelKey,
    pub name: String,
    pub platform: String,
    /// `host:port` on the local network where the desktop listens for the hand-off.
    pub host: String,
    pub secret: Zeroizing<[u8; 32]>,
}

impl std::fmt::Debug for DelegateOffer {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("DelegateOffer")
            .field("desktop_key", &self.desktop_key)
            .field("name", &self.name)
            .field("platform", &self.platform)
            .field("host", &self.host)
            .finish_non_exhaustive()
    }
}

/// Most addresses a desktop lists (`h` is `host:port[,host:port...]`: its LAN and Tailscale addresses).
pub const MAX_HOSTS: usize = 4;

fn check_one_host(host: &str) -> Result<()> {
    let (addr, port) = host.rsplit_once(':').ok_or(Error::InvalidQr("host"))?;
    let port: u16 = port.parse().map_err(|_| Error::InvalidQr("host"))?;
    let ip: std::net::IpAddr = addr.trim_start_matches('[').trim_end_matches(']').parse().map_err(|_| Error::InvalidQr("host"))?;
    // Private networks only (LAN, link-local, loopback, Tailscale 100.64.0.0/10 and ULA, which includes
    // Tailscale's fd7a:115c:a1e0::/48): the hand-off must never be sent to the internet.
    let private = match ip {
        std::net::IpAddr::V4(v4) => {
            let o = v4.octets();
            v4.is_private() || v4.is_link_local() || v4.is_loopback() || (o[0] == 100 && (o[1] & 0xc0) == 64)
        }
        std::net::IpAddr::V6(v6) => v6.is_loopback() || (v6.segments()[0] & 0xfe00) == 0xfc00 || (v6.segments()[0] & 0xffc0) == 0xfe80,
    };
    if port == 0 || !private {
        return Err(Error::InvalidQr("host"));
    }
    Ok(())
}

fn check_host(host: &str) -> Result<()> {
    let hosts: Vec<&str> = host.split(',').collect();
    if hosts.is_empty() || hosts.len() > MAX_HOSTS {
        return Err(Error::InvalidQr("host"));
    }
    hosts.into_iter().try_for_each(check_one_host)
}

impl DelegateOffer {
    /// New offer for this desktop with a fresh secret.
    pub fn new(desktop_key: KeelKey, name: &str, platform: &str, host: &str) -> Result<Self> {
        check_name(name).map_err(|_| Error::InvalidInput("name"))?;
        check_desktop_platform(platform)?;
        check_host(host).map_err(|_| Error::InvalidInput("host"))?;
        let mut secret = Zeroizing::new([0u8; 32]);
        OsRng.try_fill_bytes(&mut secret[..]).map_err(|_| Error::Random)?;
        Ok(Self { desktop_key, name: name.to_owned(), platform: platform.to_owned(), host: host.to_owned(), secret })
    }

    pub fn to_uri(&self) -> String {
        format!(
            "vigil://delegate?v=1&k={}&n={}&p={}&h={}&s={}",
            self.desktop_key.to_b64(),
            b64::encode(self.name.as_bytes()),
            self.platform,
            b64::encode(self.host.as_bytes()),
            b64::encode(self.secret.as_slice())
        )
    }

    pub fn parse(uri: &str) -> Result<Self> {
        let mut params = split_uri(uri, "delegate")?;
        if take(&mut params, "v")? != "1" {
            return Err(Error::UnsupportedVersion);
        }
        let desktop_key = KeelKey::from_b64(&take(&mut params, "k")?).map_err(|_| Error::InvalidQr("desktop key"))?;
        let name = decode_text(&take(&mut params, "n")?)?;
        check_name(&name)?;
        let platform = take(&mut params, "p")?;
        if !matches!(platform.as_str(), "windows" | "macos" | "linux") {
            return Err(Error::InvalidQr("platform"));
        }
        let host = decode_text(&take(&mut params, "h")?)?;
        check_host(&host)?;
        let secret = Zeroizing::new(b64::decode_exact::<32>(&take(&mut params, "s")?).map_err(|_| Error::InvalidQr("secret"))?);
        if !params.is_empty() {
            return Err(Error::InvalidQr("unknown parameter"));
        }
        Ok(Self { desktop_key, name, platform, host, secret })
    }

    fn cipher(&self) -> Result<ChaCha20Poly1305> {
        let hk = Hkdf::<Sha256>::new(None, self.secret.as_slice());
        let mut info = HANDOFF_LABEL.to_vec();
        info.extend_from_slice(&self.desktop_key.to_bytes());
        let mut key = Zeroizing::new([0u8; 32]);
        hk.expand(&info, &mut key[..]).map_err(|_| Error::Seal)?;
        Ok(ChaCha20Poly1305::new(Key::from_slice(&key[..])))
    }

    /// Phone side: seals the bindings for the desktop. Output: 12-byte nonce || ciphertext.
    pub fn seal(&self, bundle: &HandoffBundle) -> Result<Vec<u8>> {
        let plain = Zeroizing::new(serde_json::to_vec(bundle).map_err(|_| Error::Seal)?);
        let mut nonce = [0u8; 12];
        OsRng.try_fill_bytes(&mut nonce).map_err(|_| Error::Random)?;
        let aad = self.desktop_key.to_bytes();
        let sealed = self.cipher()?.encrypt(Nonce::from_slice(&nonce), Payload { msg: &plain, aad: &aad }).map_err(|_| Error::Seal)?;
        let mut out = nonce.to_vec();
        out.extend_from_slice(&sealed);
        Ok(out)
    }

    fn message_cipher(&self) -> Result<ChaCha20Poly1305> {
        let hk = Hkdf::<Sha256>::new(None, self.secret.as_slice());
        let mut info = LINK_MESSAGE_LABEL.to_vec();
        info.extend_from_slice(&self.desktop_key.to_bytes());
        let mut key = Zeroizing::new([0u8; 32]);
        hk.expand(&info, &mut key[..]).map_err(|_| Error::Seal)?;
        Ok(ChaCha20Poly1305::new(Key::from_slice(&key[..])))
    }

    /// Linked phone and computer: seals a small JSON object (sync request or reply). A different key from the
    /// hand-off bundle (HKDF label), so a message can never be taken for a bundle or the other way round.
    /// `reply` selects the direction, so a request cannot be reflected back as a reply.
    pub fn seal_message(&self, json: &[u8], reply: bool) -> Result<Vec<u8>> {
        check_message(json)?;
        let mut nonce = [0u8; 12];
        OsRng.try_fill_bytes(&mut nonce).map_err(|_| Error::Random)?;
        let aad = message_aad(&self.desktop_key, reply);
        let sealed = self.message_cipher()?.encrypt(Nonce::from_slice(&nonce), Payload { msg: json, aad: &aad }).map_err(|_| Error::Seal)?;
        Ok([nonce.as_slice(), &sealed].concat())
    }

    pub fn open_message(&self, data: &[u8], reply: bool) -> Result<Vec<u8>> {
        if data.len() < 12 + 16 || data.len() > MAX_MESSAGE_BYTES + 28 {
            return Err(Error::Seal);
        }
        let (nonce, sealed) = data.split_at(12);
        let aad = message_aad(&self.desktop_key, reply);
        let plain = self.message_cipher()?.decrypt(Nonce::from_slice(nonce), Payload { msg: sealed, aad: &aad }).map_err(|_| Error::Seal)?;
        check_message(&plain)?;
        Ok(plain)
    }

    /// Desktop side: opens and validates a bundle. Any failure rejects the whole bundle.
    pub fn open(&self, data: &[u8], allow_loopback_http: bool) -> Result<HandoffBundle> {
        if data.len() < 12 + 16 || data.len() > MAX_BUNDLE_BYTES {
            return Err(Error::Seal);
        }
        let (nonce, sealed) = data.split_at(12);
        let aad = self.desktop_key.to_bytes();
        let plain = Zeroizing::new(self.cipher()?.decrypt(Nonce::from_slice(nonce), Payload { msg: sealed, aad: &aad }).map_err(|_| Error::Seal)?);
        check_bundle(&plain, &self.desktop_key, allow_loopback_http)
    }
}

pub const LINK_MESSAGE_LABEL: &[u8] = b"XDC-VIGIL-LINK-MSG-v1";
pub const MAX_MESSAGE_BYTES: usize = 16 * 1024;

fn message_aad(desktop_key: &KeelKey, reply: bool) -> Vec<u8> {
    let mut aad = desktop_key.to_bytes().to_vec();
    aad.push(if reply { b'R' } else { b'Q' });
    aad
}

/// A link message is a JSON object of at most 16 KiB.
fn check_message(json: &[u8]) -> Result<()> {
    if json.len() > MAX_MESSAGE_BYTES {
        return Err(Error::InvalidInput("message too large"));
    }
    match serde_json::from_slice::<serde_json::Value>(json) {
        Ok(serde_json::Value::Object(_)) => Ok(()),
        _ => Err(Error::InvalidInput("message")),
    }
}

/// Parses an opened bundle and checks every entry exactly as contract 6.1 step 4 says: each `keel_sig` must
/// verify with the `keel_key` sent with it, over this desktop's key, device id, server id and URL.
pub fn check_bundle(plain: &[u8], desktop_key: &KeelKey, allow_loopback_http: bool) -> Result<HandoffBundle> {
    let bundle: HandoffBundle = serde_json::from_slice(plain).map_err(|_| Error::Seal)?;
    if bundle.v != 1 || bundle.servers.is_empty() || bundle.servers.len() > 64 {
        return Err(Error::Seal);
    }
    let desktop = desktop_key.to_bytes();
    for e in &bundle.servers {
        e.binding.validate(allow_loopback_http)?;
        let keel = KeelKey::from_b64(&e.binding.keel_key)?;
        let sig = b64::decode(&e.keel_sig).map_err(|_| Error::KeelSignature)?;
        keel.verify(&delegation_digest(&desktop, &e.binding.device_id, &e.binding.server.id, &e.binding.url), &sig)?;
    }
    Ok(bundle)
}

// ---- Automatic hand-off through the Vigil account (docs/account.md section 8.2) -------------------------
//
// When the phone delegates to a computer of the same account without any QR code, there is no secret `s`.
// The bundle is then sealed to the computer's account box key (X25519), which the phone knows from the
// account vault (the user compared 6 digits when that computer joined):
//
//   shared = X25519(eph, box); key = HKDF-SHA256(shared, salt = eph public || box,
//            info = "XDC-VIGIL-HANDOFF-BOX-v1" || desktop Keel key); AAD = desktop Keel key
//   sealed = eph public (32) || nonce (12) || ChaCha20-Poly1305(key, nonce, bundle, AAD)
//
// The computer checks every `keel_sig` exactly as for the LAN hand-off.

pub const HANDOFF_BOX_LABEL: &[u8] = b"XDC-VIGIL-HANDOFF-BOX-v1";

fn box_cipher(shared: &[u8; 32], eph_public: &[u8; 32], box_key: &[u8; 32], desktop_key: &KeelKey) -> Result<ChaCha20Poly1305> {
    let salt = [eph_public.as_slice(), box_key.as_slice()].concat();
    let mut info = HANDOFF_BOX_LABEL.to_vec();
    info.extend_from_slice(&desktop_key.to_bytes());
    let mut key = Zeroizing::new([0u8; 32]);
    Hkdf::<Sha256>::new(Some(&salt), shared).expand(&info, &mut key[..]).map_err(|_| Error::Seal)?;
    Ok(ChaCha20Poly1305::new(Key::from_slice(&key[..])))
}

/// Phone: seals a bundle for a computer of the same account.
pub fn seal_for_box(bundle: &HandoffBundle, desktop_key: &KeelKey, desktop_box: &[u8; 32]) -> Result<Vec<u8>> {
    use crate::vault::BoxKey;
    crate::vault::check_box_key(desktop_box)?;
    let eph = BoxKey::generate()?;
    let eph_public = eph.public_bytes();
    let shared = eph.agree_with(desktop_box)?;
    let plain = Zeroizing::new(serde_json::to_vec(bundle).map_err(|_| Error::Seal)?);
    let mut nonce = [0u8; 12];
    OsRng.try_fill_bytes(&mut nonce).map_err(|_| Error::Random)?;
    let aad = desktop_key.to_bytes();
    let sealed = box_cipher(&shared, &eph_public, desktop_box, desktop_key)?
        .encrypt(Nonce::from_slice(&nonce), Payload { msg: &plain, aad: &aad })
        .map_err(|_| Error::Seal)?;
    let out = [eph_public.as_slice(), nonce.as_slice(), &sealed].concat();
    if out.len() > MAX_BUNDLE_BYTES {
        return Err(Error::InvalidInput("bundle too large"));
    }
    Ok(out)
}

/// Computer: opens a bundle sealed to its box key and checks it. Any failure rejects the whole bundle.
pub fn open_from_box(data: &[u8], desktop_key: &KeelKey, own_box: &crate::vault::BoxKey, allow_loopback_http: bool) -> Result<HandoffBundle> {
    if data.len() < 32 + 12 + 16 || data.len() > MAX_BUNDLE_BYTES {
        return Err(Error::Seal);
    }
    let eph_public: [u8; 32] = data[..32].try_into().map_err(|_| Error::Seal)?;
    let shared = own_box.agree_with(&eph_public).map_err(|_| Error::Seal)?;
    let aad = desktop_key.to_bytes();
    let plain = Zeroizing::new(
        box_cipher(&shared, &eph_public, &own_box.public_bytes(), desktop_key)?
            .decrypt(Nonce::from_slice(&data[32..44]), Payload { msg: &data[44..], aad: &aad })
            .map_err(|_| Error::Seal)?,
    );
    check_bundle(&plain, desktop_key, allow_loopback_http)
}

/// One server in the hand-off: the desktop's binding plus Keel's signature over the delegation.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HandoffEntry {
    #[serde(flatten)]
    pub binding: ServerBinding,
    pub keel_sig: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HandoffBundle {
    pub v: u32,
    pub servers: Vec<HandoffEntry>,
}

impl HandoffBundle {
    pub fn single(url: &str, keel_key: &KeelKey, server: ServerInfo, device_id: &str, role: crate::pairing::Role, keel_sig: &[u8]) -> Self {
        Self {
            v: 1,
            servers: vec![HandoffEntry {
                binding: ServerBinding { url: url.to_owned(), keel_key: keel_key.to_b64(), server, device_id: device_id.to_owned(), role },
                keel_sig: b64::encode(keel_sig),
            }],
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::keys::DeviceKey;
    use crate::pairing::Role;

    fn offer() -> DelegateOffer {
        let desk = DeviceKey::from_seed(&[7u8; 32]).unwrap();
        DelegateOffer::new(KeelKey::from_bytes(&desk.public_bytes()).unwrap(), "PC do estudio", "windows", "192.168.1.20:48123").unwrap()
    }

    fn bundle() -> HandoffBundle {
        signed_by(&DeviceKey::from_seed(&[1u8; 32]).unwrap(), &DeviceKey::from_seed(&[1u8; 32]).unwrap())
    }

    /// Bundle that claims `keel` but whose grant was signed by `signer`.
    fn signed_by(keel: &DeviceKey, signer: &DeviceKey) -> HandoffBundle {
        let desk = DeviceKey::from_seed(&[7u8; 32]).unwrap();
        let grant = delegation_digest(&desk.public_bytes(), "d-desk", "s-1", "https://panel.example.test");
        HandoffBundle::single(
            "https://panel.example.test",
            &KeelKey::from_bytes(&keel.public_bytes()).unwrap(),
            ServerInfo::new("s-1", "demo-web-01", "https://panel.example.test"),
            "d-desk",
            Role::Operator,
            &signer.sign(&grant),
        )
    }

    #[test]
    fn rejects_a_grant_keel_did_not_sign() {
        let o = offer();
        let forged = signed_by(&DeviceKey::from_seed(&[1u8; 32]).unwrap(), &DeviceKey::from_seed(&[9u8; 32]).unwrap());
        assert_eq!(o.open(&o.seal(&forged).unwrap(), false).unwrap_err(), Error::KeelSignature);
    }

    #[test]
    fn contract_vectors() {
        // Keel docs/vigil-pairing.md, "Test vectors"; same values in Keel tests/test_vigil.py.
        let device: [u8; 32] = core::array::from_fn(|i| 0x40 + i as u8);
        assert_eq!(
            hex(&delegation_digest(&device, "vd_00112233445566778899", "s-1", "https://panel.example.com")),
            "45aa9605356ae1c6286fb46df202d749351b5739528b4a928c43f3387709764b"
        );
        let secret: [u8; 32] = core::array::from_fn(|i| 0x80 + i as u8);
        let mut info = HANDOFF_LABEL.to_vec();
        info.extend_from_slice(&device);
        let mut key = [0u8; 32];
        Hkdf::<Sha256>::new(None, &secret).expand(&info, &mut key).unwrap();
        assert_eq!(hex(&key), "b6f7ea48820b52b187da60d077cf477fd1065540f3d73255879c4b06091b1acb");
        let nonce: [u8; 12] = core::array::from_fn(|i| 0xa0 + i as u8);
        let sealed = ChaCha20Poly1305::new(Key::from_slice(&key)).encrypt(Nonce::from_slice(&nonce), Payload { msg: br#"{"v":1}"#, aad: &device }).unwrap();
        assert_eq!(hex(&[nonce.as_slice(), &sealed].concat()), "a0a1a2a3a4a5a6a7a8a9aaabb65c79c5f0002f86f83483fd496334e75290d737f9fcb6");
    }

    fn hex(bytes: &[u8]) -> String {
        bytes.iter().map(|b| format!("{b:02x}")).collect()
    }

    #[test]
    fn account_box_handoff() {
        use crate::vault::BoxKey;
        let desk = DeviceKey::from_seed(&[7u8; 32]).unwrap();
        let desk_key = KeelKey::from_bytes(&desk.public_bytes()).unwrap();
        let own_box = BoxKey::from_secret(&[11u8; 32]).unwrap();
        let sealed = seal_for_box(&bundle(), &desk_key, &own_box.public_bytes()).unwrap();
        assert_eq!(open_from_box(&sealed, &desk_key, &own_box, false).unwrap(), bundle());
        // Another computer's box key, or another Keel key as AAD, cannot open it.
        assert_eq!(open_from_box(&sealed, &desk_key, &BoxKey::from_secret(&[12u8; 32]).unwrap(), false).unwrap_err(), Error::Seal);
        let other = KeelKey::from_bytes(&DeviceKey::from_seed(&[8u8; 32]).unwrap().public_bytes()).unwrap();
        assert!(open_from_box(&sealed, &other, &own_box, false).is_err());
        let mut bad = sealed.clone();
        bad[40] ^= 1;
        assert_eq!(open_from_box(&bad, &desk_key, &own_box, false).unwrap_err(), Error::Seal);
        // A grant Keel did not sign is refused even when the box opens.
        let forged = signed_by(&DeviceKey::from_seed(&[1u8; 32]).unwrap(), &DeviceKey::from_seed(&[9u8; 32]).unwrap());
        let sealed = seal_for_box(&forged, &desk_key, &own_box.public_bytes()).unwrap();
        assert_eq!(open_from_box(&sealed, &desk_key, &own_box, false).unwrap_err(), Error::KeelSignature);
        // The LAN seal and the box seal are different formats: one never opens as the other.
        assert!(offer().open(&sealed, false).is_err());
    }

    #[test]
    fn uri_roundtrip() {
        let o = offer();
        let p = DelegateOffer::parse(&o.to_uri()).unwrap();
        assert_eq!(p.desktop_key, o.desktop_key);
        assert_eq!(p.host, "192.168.1.20:48123");
        assert_eq!(*p.secret, *o.secret);
    }

    #[test]
    fn rejects_public_hosts_and_bad_platforms() {
        let o = offer();
        let public = o.to_uri().replace(&b64::encode(b"192.168.1.20:48123"), &b64::encode(b"8.8.8.8:443"));
        assert!(DelegateOffer::parse(&public).is_err());
        let phone = o.to_uri().replace("&p=windows", "&p=android");
        assert!(DelegateOffer::parse(&phone).is_err());
    }

    #[test]
    fn link_messages() {
        let o = offer();
        let q = o.seal_message(br#"{"v":1,"remove":[]}"#, false).unwrap();
        assert_eq!(o.open_message(&q, false).unwrap(), br#"{"v":1,"remove":[]}"#.to_vec());
        // A request is not a reply, and neither is a hand-off bundle.
        assert_eq!(o.open_message(&q, true).unwrap_err(), Error::Seal);
        assert!(o.open(&q, false).is_err());
        assert!(o.open_message(&o.seal(&bundle()).unwrap(), false).is_err());
        // Another code cannot open it; only JSON objects are sealed.
        assert!(offer().open_message(&q, false).is_err());
        assert!(o.seal_message(b"[1]", false).is_err());
        assert!(o.seal_message(&vec![b' '; MAX_MESSAGE_BYTES + 1], false).is_err());
    }

    #[test]
    fn host_lists_and_tailscale_addresses() {
        assert!(check_host("192.168.1.20:47390,100.101.102.103:47390").is_ok());
        assert!(check_host("[fd7a:115c:a1e0::1]:47390").is_ok());
        assert!(check_host("100.63.0.1:47390").is_err());
        assert!(check_host("100.128.0.1:47390").is_err());
        assert!(check_host("192.168.1.20:47390,8.8.8.8:47390").is_err());
        assert!(check_host("10.0.0.1:1,10.0.0.2:1,10.0.0.3:1,10.0.0.4:1,10.0.0.5:1").is_err());
        assert!(check_host("").is_err());
    }

    #[test]
    fn seal_open_and_tamper() {
        let o = offer();
        let sealed = o.seal(&bundle()).unwrap();
        assert_eq!(o.open(&sealed, false).unwrap(), bundle());
        let mut bad = sealed.clone();
        let last = bad.len() - 1;
        bad[last] ^= 1;
        assert_eq!(o.open(&bad, false).unwrap_err(), Error::Seal);
        // Another desktop (different key or secret) cannot open it.
        assert!(offer().open(&sealed, false).is_err());
    }
}
