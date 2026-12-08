// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:f18cd9e3b98209f4 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Vigil account vault (docs/account.md section 6).
//!
//! The server list synced through the account is encrypted under a random 32-byte vault key that xdc-api
//! never sees. The vault key travels to each trusted device wrapped for that device's X25519 box key, and
//! every wrap record is signed by the account key of the device that made it.
//!
//! ```text
//! data key = HKDF-SHA256(vault key, info = "XDC-VIGIL-VAULT-DATA-v1")
//! AAD      = "XDC-VIGIL-VAULT-v1\n" + account + "\n" + epoch + "\n" + version
//! blob     = nonce (12) || ChaCha20-Poly1305(data key, nonce, plaintext, AAD)
//! wrap key = HKDF-SHA256(X25519(eph, box), salt = eph public || box, info = "XDC-VIGIL-VAULT-WRAP-v1" || account || "\n" || epoch)
//! wrapped  = eph public (32) || nonce (12) || ChaCha20-Poly1305(wrap key, nonce, vault key, AAD = box)
//! ```
//!
//! Keel device keys, Keel device ids, roles and signatures are never written to the vault.

use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};
use curve25519_dalek::montgomery::MontgomeryPoint;
use hkdf::Hkdf;
use rand_core::{OsRng, RngCore};
use serde::{Deserialize, Serialize};
use sha2::Sha256;
use subtle::ConstantTimeEq;
use zeroize::Zeroizing;

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::{DeviceKey, KeelKey};

pub const DATA_INFO: &[u8] = b"XDC-VIGIL-VAULT-DATA-v1";
pub const WRAP_INFO: &[u8] = b"XDC-VIGIL-VAULT-WRAP-v1";
pub const VAULT_AAD_LABEL: &str = "XDC-VIGIL-VAULT-v1";
pub const WRAP_SIG_LABEL: &str = "XDC-VIGIL-WRAP-SIG-v1";
pub const WRAPPED_BYTES: usize = 32 + 12 + 32 + 16;
pub const MAX_BLOB_BYTES: usize = 128 * 1024;
pub const MAX_VAULT_DEVICES: usize = 20;
pub const MAX_VAULT_SERVERS: usize = 256;

fn random<const N: usize>() -> Result<[u8; N]> {
    let mut out = [0u8; N];
    OsRng.try_fill_bytes(&mut out).map_err(|_| Error::Random)?;
    if out.iter().all(|b| *b == 0) {
        return Err(Error::Random);
    }
    Ok(out)
}

fn hkdf32(ikm: &[u8], salt: Option<&[u8]>, info: &[u8]) -> Result<Zeroizing<[u8; 32]>> {
    let mut out = Zeroizing::new([0u8; 32]);
    Hkdf::<Sha256>::new(salt, ikm).expand(info, &mut out[..]).map_err(|_| Error::Seal)?;
    Ok(out)
}

// ---- X25519 box key ---------------------------------------------------------------------------------

/// This device's X25519 key. The private scalar is sealed by the platform keystore like the Ed25519 seed.
pub struct BoxKey {
    private: Zeroizing<[u8; 32]>,
}

impl std::fmt::Debug for BoxKey {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("BoxKey").field("public", &b64::encode(&self.public_bytes())).finish_non_exhaustive()
    }
}

impl BoxKey {
    pub fn generate() -> Result<Self> {
        Ok(Self { private: Zeroizing::new(random::<32>()?) })
    }

    pub fn from_secret(secret: &[u8]) -> Result<Self> {
        let private: [u8; 32] = secret.try_into().map_err(|_| Error::InvalidKey)?;
        Ok(Self { private: Zeroizing::new(private) })
    }

    /// The private scalar, only so the caller can seal it with the platform keystore.
    pub fn secret_for_sealing(&self) -> Zeroizing<[u8; 32]> {
        Zeroizing::new(*self.private)
    }

    pub fn public_bytes(&self) -> [u8; 32] {
        MontgomeryPoint::mul_base_clamped(*self.private).to_bytes()
    }

    pub fn public_b64(&self) -> String {
        b64::encode(&self.public_bytes())
    }

    fn agree(&self, peer: &[u8; 32]) -> Result<Zeroizing<[u8; 32]>> {
        shared(&self.private, peer)
    }

    /// X25519 with a peer key; refuses low-order peers. Used by the account hand-off (handoff::seal_for_box).
    pub fn agree_with(&self, peer: &[u8; 32]) -> Result<Zeroizing<[u8; 32]>> {
        self.agree(peer)
    }
}

fn shared(private: &[u8; 32], peer: &[u8; 32]) -> Result<Zeroizing<[u8; 32]>> {
    let out = Zeroizing::new(MontgomeryPoint(*peer).mul_clamped(*private).to_bytes());
    // An all-zero result means a low-order peer key: refuse it (RFC 7748 section 6.1).
    if bool::from(out.ct_eq(&[0u8; 32])) {
        return Err(Error::InvalidKey);
    }
    Ok(out)
}

/// Checks a peer box key: 32 bytes, and not a low-order point (agreement with it would be all zeros).
pub fn check_box_key(public: &[u8; 32]) -> Result<()> {
    shared(&[0x55u8; 32], public).map(|_| ())
}

pub fn parse_box_key(text: &str) -> Result<[u8; 32]> {
    let key = b64::decode_exact::<32>(text).map_err(|_| Error::InvalidKey)?;
    check_box_key(&key)?;
    Ok(key)
}

// ---- Vault key and wraps --------------------------------------------------------------------------

pub struct VaultKey(Zeroizing<[u8; 32]>);

impl std::fmt::Debug for VaultKey {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("VaultKey(..)")
    }
}

impl VaultKey {
    pub fn generate() -> Result<Self> {
        Ok(Self(Zeroizing::new(random::<32>()?)))
    }

    pub fn from_bytes(bytes: &[u8]) -> Result<Self> {
        Ok(Self(Zeroizing::new(bytes.try_into().map_err(|_| Error::InvalidKey)?)))
    }

    /// The key, only so the caller can seal it with the platform keystore.
    pub fn bytes_for_sealing(&self) -> Zeroizing<[u8; 32]> {
        Zeroizing::new(*self.0)
    }

    fn data_cipher(&self) -> Result<ChaCha20Poly1305> {
        let key = hkdf32(&self.0[..], None, DATA_INFO)?;
        Ok(ChaCha20Poly1305::new(Key::from_slice(&key[..])))
    }
}

fn wrap_info(account: &str, epoch: u32) -> Vec<u8> {
    let mut info = WRAP_INFO.to_vec();
    info.extend_from_slice(format!("{account}\n{epoch}").as_bytes());
    info
}

fn wrap_cipher(shared: &[u8; 32], eph_public: &[u8; 32], recipient: &[u8; 32], account: &str, epoch: u32) -> Result<ChaCha20Poly1305> {
    let salt = [eph_public.as_slice(), recipient.as_slice()].concat();
    let key = hkdf32(shared, Some(&salt), &wrap_info(account, epoch))?;
    Ok(ChaCha20Poly1305::new(Key::from_slice(&key[..])))
}

/// Wraps the vault key for one recipient box key with explicit randomness (tests and vectors).
pub fn wrap_with(vault: &VaultKey, recipient: &[u8; 32], account: &str, epoch: u32, eph_private: &[u8; 32], nonce: &[u8; 12]) -> Result<Vec<u8>> {
    check_box_key(recipient)?;
    let eph_public = MontgomeryPoint::mul_base_clamped(*eph_private).to_bytes();
    let secret = shared(eph_private, recipient)?;
    let sealed = wrap_cipher(&secret, &eph_public, recipient, account, epoch)?
        .encrypt(Nonce::from_slice(nonce), Payload { msg: &vault.0[..], aad: recipient })
        .map_err(|_| Error::Seal)?;
    Ok([eph_public.as_slice(), nonce.as_slice(), &sealed].concat())
}

pub fn wrap(vault: &VaultKey, recipient: &[u8; 32], account: &str, epoch: u32) -> Result<Vec<u8>> {
    let eph = Zeroizing::new(random::<32>()?);
    wrap_with(vault, recipient, account, epoch, &eph, &random::<12>()?)
}

pub fn unwrap(own: &BoxKey, wrapped: &[u8], account: &str, epoch: u32) -> Result<VaultKey> {
    if wrapped.len() != WRAPPED_BYTES {
        return Err(Error::Seal);
    }
    let eph_public: [u8; 32] = wrapped[..32].try_into().map_err(|_| Error::Seal)?;
    let nonce = &wrapped[32..44];
    let recipient = own.public_bytes();
    let secret = own.agree(&eph_public).map_err(|_| Error::Seal)?;
    let plain = Zeroizing::new(
        wrap_cipher(&secret, &eph_public, &recipient, account, epoch)?
            .decrypt(Nonce::from_slice(nonce), Payload { msg: &wrapped[44..], aad: &recipient })
            .map_err(|_| Error::Seal)?,
    );
    VaultKey::from_bytes(&plain).map_err(|_| Error::Seal)
}

/// The text signed for a wrap record (docs/account.md section 6.2).
pub fn wrap_sig_message(account: &str, recipient: &str, epoch: u32, wrapped: &[u8]) -> String {
    format!("{WRAP_SIG_LABEL}\n{account}\n{recipient}\n{epoch}\n{}", b64::encode(wrapped))
}

/// A wrap as stored by xdc-api: who it is for, which epoch, and who made it.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct WrapRecord {
    pub device: String,
    pub epoch: u32,
    pub wrapped: String,
    pub by: String,
    pub sig: String,
}

impl WrapRecord {
    /// Wraps `vault` for `recipient_box` and signs the record with this device's account key.
    pub fn make(vault: &VaultKey, account: &str, epoch: u32, recipient_id: &str, recipient_box: &[u8; 32], signer_id: &str, signer: &DeviceKey) -> Result<Self> {
        let wrapped = wrap(vault, recipient_box, account, epoch)?;
        let sig = signer.sign(wrap_sig_message(account, recipient_id, epoch, &wrapped).as_bytes());
        Ok(Self { device: recipient_id.to_owned(), epoch, wrapped: b64::encode(&wrapped), by: signer_id.to_owned(), sig: b64::encode(&sig) })
    }

    /// Opens a wrap meant for this device, after checking it was signed by `signer_key` (a device this
    /// device already trusts: one in its vault, or the approver it compared codes with).
    pub fn open(&self, own_id: &str, own: &BoxKey, account: &str, epoch: u32, signer_key: &KeelKey) -> Result<VaultKey> {
        if self.device != own_id || self.epoch != epoch {
            return Err(Error::Seal);
        }
        let wrapped = b64::decode(&self.wrapped).map_err(|_| Error::Seal)?;
        let sig = b64::decode(&self.sig).map_err(|_| Error::KeelSignature)?;
        signer_key.verify(wrap_sig_message(account, &self.device, epoch, &wrapped).as_bytes(), &sig)?;
        unwrap(own, &wrapped, account, epoch)
    }
}

// ---- Vault data ------------------------------------------------------------------------------------

fn vault_aad(account: &str, epoch: u32, version: u64) -> Vec<u8> {
    format!("{VAULT_AAD_LABEL}\n{account}\n{epoch}\n{version}").into_bytes()
}

pub fn seal_with(key: &VaultKey, account: &str, epoch: u32, version: u64, plain: &[u8], nonce: &[u8; 12]) -> Result<Vec<u8>> {
    let sealed = key
        .data_cipher()?
        .encrypt(Nonce::from_slice(nonce), Payload { msg: plain, aad: &vault_aad(account, epoch, version) })
        .map_err(|_| Error::Seal)?;
    let out = [nonce.as_slice(), &sealed].concat();
    if out.len() > MAX_BLOB_BYTES {
        return Err(Error::InvalidInput("vault too large"));
    }
    Ok(out)
}

pub fn seal(key: &VaultKey, account: &str, epoch: u32, version: u64, plain: &[u8]) -> Result<Vec<u8>> {
    seal_with(key, account, epoch, version, plain, &random::<12>()?)
}

pub fn open(key: &VaultKey, account: &str, epoch: u32, version: u64, blob: &[u8]) -> Result<Zeroizing<Vec<u8>>> {
    if blob.len() < 12 + 16 || blob.len() > MAX_BLOB_BYTES {
        return Err(Error::Seal);
    }
    let plain = key
        .data_cipher()?
        .decrypt(Nonce::from_slice(&blob[..12]), Payload { msg: &blob[12..], aad: &vault_aad(account, epoch, version) })
        .map_err(|_| Error::Seal)?;
    Ok(Zeroizing::new(plain))
}

/// One trusted device as the devices themselves recorded it inside the vault.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct VaultDevice {
    pub id: String,
    pub name: String,
    pub platform: String,
    pub sign_key: String,
    pub box_key: String,
    /// The device's Keel device public key, used only to find a desktop's mailbox from its hand-off QR code.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub handoff_key: Option<String>,
}

/// One server known to the account. Holds no credentials: only what the user sees and Keel's public key.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct VaultServer {
    pub id: String,
    pub name: String,
    pub url: String,
    pub keel_key: String,
    #[serde(default)]
    pub kind: String,
    /// Account devices that hold their own Keel pairing for this server.
    #[serde(default)]
    pub devices: Vec<String>,
    /// Those of `devices` whose pairing is Administrator (only they can delegate to a computer). In the input
    /// of [`Vault::set_device_servers`], a non-empty list means "this device is Administrator here".
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub admins: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Vault {
    pub v: u32,
    #[serde(default)]
    pub devices: Vec<VaultDevice>,
    #[serde(default)]
    pub servers: Vec<VaultServer>,
}

impl Default for Vault {
    fn default() -> Self {
        Self { v: 1, devices: Vec::new(), servers: Vec::new() }
    }
}

fn clean(text: &str, max: usize) -> String {
    text.chars().filter(|c| !c.is_control()).take(max).collect()
}

impl Vault {
    pub fn parse(plain: &[u8]) -> Result<Self> {
        let vault: Vault = serde_json::from_slice(plain).map_err(|_| Error::BadResponse("vault"))?;
        if vault.v != 1 || vault.devices.len() > MAX_VAULT_DEVICES || vault.servers.len() > MAX_VAULT_SERVERS {
            return Err(Error::BadResponse("vault"));
        }
        for d in &vault.devices {
            KeelKey::from_b64(&d.sign_key).map_err(|_| Error::BadResponse("vault device"))?;
            parse_box_key(&d.box_key).map_err(|_| Error::BadResponse("vault device"))?;
        }
        Ok(vault)
    }

    pub fn to_bytes(&self) -> Result<Zeroizing<Vec<u8>>> {
        Ok(Zeroizing::new(serde_json::to_vec(self).map_err(|_| Error::Seal)?))
    }

    pub fn device(&self, id: &str) -> Option<&VaultDevice> {
        self.devices.iter().find(|d| d.id == id)
    }

    /// Adds or replaces a device entry (by id).
    pub fn upsert_device(&mut self, device: VaultDevice) {
        let device = VaultDevice { name: clean(&device.name, 60), ..device };
        match self.devices.iter_mut().find(|d| d.id == device.id) {
            Some(d) => *d = device,
            None => self.devices.push(device),
        }
    }

    /// Removes a device and its claim on every server; servers nobody holds any more disappear.
    pub fn remove_device(&mut self, id: &str) {
        self.devices.retain(|d| d.id != id);
        for s in &mut self.servers {
            s.devices.retain(|d| d != id);
            s.admins.retain(|d| d != id);
        }
        self.servers.retain(|s| !s.devices.is_empty());
    }

    /// Records exactly which servers `device` holds (its local pairings). Returns true when anything changed.
    pub fn set_device_servers(&mut self, device: &str, held: &[VaultServer]) -> bool {
        let before = self.servers.clone();
        for s in &mut self.servers {
            if !held.iter().any(|h| h.id == s.id && h.url == s.url) {
                s.devices.retain(|d| d != device);
                s.admins.retain(|d| d != device);
            }
        }
        for h in held {
            let admin = !h.admins.is_empty();
            let entry = VaultServer { name: clean(&h.name, 60), kind: clean(&h.kind, 32), devices: Vec::new(), admins: Vec::new(), ..h.clone() };
            let s = match self.servers.iter_mut().position(|s| s.id == h.id && s.url == h.url) {
                Some(i) => {
                    let s = &mut self.servers[i];
                    s.name = entry.name;
                    s.keel_key = entry.keel_key;
                    if !entry.kind.is_empty() {
                        s.kind = entry.kind;
                    }
                    s
                }
                None => {
                    self.servers.push(entry);
                    self.servers.last_mut().expect("just pushed")
                }
            };
            if !s.devices.iter().any(|d| d == device) {
                s.devices.push(device.to_owned());
            }
            s.admins.retain(|d| d != device);
            if admin {
                s.admins.push(device.to_owned());
            }
        }
        self.servers.retain(|s| !s.devices.is_empty());
        self.servers != before
    }

    /// Box keys of every device in the vault list, for wrapping a new vault key.
    pub fn recipients(&self) -> Result<Vec<(String, [u8; 32])>> {
        self.devices.iter().map(|d| Ok((d.id.clone(), parse_box_key(&d.box_key)?))).collect()
    }

    /// The trusted account key of a device in this vault.
    pub fn sign_key_of(&self, id: &str) -> Result<KeelKey> {
        KeelKey::from_b64(&self.device(id).ok_or(Error::KeelSignature)?.sign_key)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn device(id: &str, seed: u8) -> (VaultDevice, DeviceKey, BoxKey) {
        let sign = DeviceKey::from_seed(&[seed; 32]).unwrap();
        let bx = BoxKey::from_secret(&[seed.wrapping_add(1); 32]).unwrap();
        (
            VaultDevice { id: id.into(), name: "Pixel".into(), platform: "android".into(), sign_key: sign.public_b64(), box_key: bx.public_b64(), handoff_key: None },
            sign,
            bx,
        )
    }

    #[test]
    fn wrap_roundtrip_and_tamper() {
        let (_, signer, _) = device("ad_a", 1);
        let (_, _, own) = device("ad_b", 3);
        let vault = VaultKey::generate().unwrap();
        let rec = WrapRecord::make(&vault, "acc", 2, "ad_b", &own.public_bytes(), "ad_a", &signer).unwrap();
        let signer_pub = KeelKey::from_bytes(&signer.public_bytes()).unwrap();
        let got = rec.open("ad_b", &own, "acc", 2, &signer_pub).unwrap();
        assert_eq!(*got.0, *vault.0);
        // Wrong epoch, wrong account, wrong recipient, wrong signer, flipped byte: all refused.
        assert!(rec.open("ad_b", &own, "acc", 3, &signer_pub).is_err());
        assert!(rec.open("ad_b", &own, "other", 2, &signer_pub).is_err());
        assert!(rec.open("ad_c", &own, "acc", 2, &signer_pub).is_err());
        let (_, other, _) = device("ad_x", 9);
        assert_eq!(rec.open("ad_b", &own, "acc", 2, &KeelKey::from_bytes(&other.public_bytes()).unwrap()).unwrap_err(), Error::KeelSignature);
        let mut bad = b64::decode(&rec.wrapped).unwrap();
        bad[50] ^= 1;
        assert_eq!(unwrap(&own, &bad, "acc", 2).unwrap_err(), Error::Seal);
    }

    #[test]
    fn refuses_low_order_box_keys() {
        assert_eq!(check_box_key(&[0u8; 32]), Err(Error::InvalidKey));
        let mut one = [0u8; 32];
        one[0] = 1;
        assert_eq!(check_box_key(&one), Err(Error::InvalidKey));
        let vault = VaultKey::generate().unwrap();
        assert!(wrap(&vault, &[0u8; 32], "acc", 1).is_err());
    }

    #[test]
    fn seal_binds_account_epoch_and_version() {
        let key = VaultKey::generate().unwrap();
        let blob = seal(&key, "acc", 1, 5, b"{}").unwrap();
        assert_eq!(&open(&key, "acc", 1, 5, &blob).unwrap()[..], b"{}");
        assert!(open(&key, "acc", 1, 4, &blob).is_err());
        assert!(open(&key, "acc", 2, 5, &blob).is_err());
        assert!(open(&key, "xyz", 1, 5, &blob).is_err());
    }

    #[test]
    fn server_lists_merge_per_device() {
        let mut v = Vault::default();
        let s1 = VaultServer { id: "s-1".into(), name: "web".into(), url: "https://a.test".into(), keel_key: "k".into(), kind: "vps".into(), devices: vec![], admins: vec!["x".into()] };
        let s2 = VaultServer { id: "s-2".into(), name: "db".into(), url: "https://b.test".into(), keel_key: "k".into(), kind: String::new(), devices: vec![], admins: vec![] };
        assert!(v.set_device_servers("ad_phone", &[s1.clone(), s2.clone()]));
        assert!(v.set_device_servers("ad_desk", std::slice::from_ref(&s1)));
        assert!(!v.set_device_servers("ad_desk", std::slice::from_ref(&s1)));
        assert_eq!(v.servers[0].devices, vec!["ad_phone".to_owned(), "ad_desk".to_owned()]);
        // s1 was held as Administrator by both; s2 as Operator only.
        assert_eq!(v.servers[0].admins, vec!["ad_phone".to_owned(), "ad_desk".to_owned()]);
        assert!(v.servers[1].admins.is_empty());
        // The phone unpairs s-2: nobody holds it, it disappears.
        v.set_device_servers("ad_phone", std::slice::from_ref(&s1));
        assert_eq!(v.servers.len(), 1);
        v.remove_device("ad_phone");
        assert_eq!(v.servers[0].devices, vec!["ad_desk".to_owned()]);
        v.remove_device("ad_desk");
        assert!(v.servers.is_empty());
    }

    #[test]
    fn parse_checks_keys() {
        let (d, _, _) = device("ad_a", 1);
        let mut v = Vault::default();
        v.upsert_device(d.clone());
        assert_eq!(Vault::parse(&v.to_bytes().unwrap()).unwrap(), v);
        v.devices[0].box_key = b64::encode(&[0u8; 32]);
        assert!(Vault::parse(&v.to_bytes().unwrap()).is_err());
    }

    #[test]
    fn debug_does_not_leak() {
        let bx = BoxKey::from_secret(&[7u8; 32]).unwrap();
        assert!(!format!("{bx:?}").contains("0707"));
        assert_eq!(format!("{:?}", VaultKey::from_bytes(&[7u8; 32]).unwrap()), "VaultKey(..)");
    }
}
