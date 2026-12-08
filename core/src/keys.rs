// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:eacd2edecad2bc6d - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Ed25519 keys.
//!
//! `DeviceKey` is this device's identity. Its 32-byte seed is generated here from the OS CSPRNG and is
//! handed out only to be sealed by the platform keystore (Keychain/Secure Enclave access control, Android
//! Keystore, Windows DPAPI). The seed is zeroized on drop.
//!
//! `KeelKey` is a server identity key pinned from the QR code. Weak (small-order) points are rejected and
//! signatures are checked with `verify_strict`.

use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};
use rand_core::{OsRng, RngCore};
use zeroize::Zeroizing;

use crate::b64;
use crate::error::{Error, Result};

pub struct DeviceKey {
    signing: SigningKey,
}

impl std::fmt::Debug for DeviceKey {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("DeviceKey").field("public", &self.public_b64()).finish_non_exhaustive()
    }
}

impl DeviceKey {
    /// New random key from the OS CSPRNG.
    pub fn generate() -> Result<Self> {
        let mut seed = Zeroizing::new([0u8; 32]);
        OsRng.try_fill_bytes(&mut seed[..]).map_err(|_| Error::Random)?;
        if seed.iter().all(|b| *b == 0) {
            return Err(Error::Random);
        }
        Ok(Self { signing: SigningKey::from_bytes(&seed) })
    }

    /// Restores a key from a seed that was unsealed by the platform keystore.
    pub fn from_seed(seed: &[u8]) -> Result<Self> {
        let seed: Zeroizing<[u8; 32]> = Zeroizing::new(seed.try_into().map_err(|_| Error::InvalidKey)?);
        Ok(Self { signing: SigningKey::from_bytes(&seed) })
    }

    /// The seed, only so the caller can seal it with the platform keystore. Never log or send it.
    pub fn seed_for_sealing(&self) -> Zeroizing<[u8; 32]> {
        Zeroizing::new(self.signing.to_bytes())
    }

    pub fn public_bytes(&self) -> [u8; 32] {
        self.signing.verifying_key().to_bytes()
    }

    pub fn public_b64(&self) -> String {
        b64::encode(&self.public_bytes())
    }

    pub fn sign(&self, message: &[u8]) -> [u8; 64] {
        self.signing.sign(message).to_bytes()
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub struct KeelKey {
    key: VerifyingKey,
}

impl std::fmt::Debug for KeelKey {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_tuple("KeelKey").field(&self.to_b64()).finish()
    }
}

impl KeelKey {
    pub fn from_bytes(bytes: &[u8; 32]) -> Result<Self> {
        let key = VerifyingKey::from_bytes(bytes).map_err(|_| Error::InvalidKey)?;
        if key.is_weak() {
            return Err(Error::InvalidKey);
        }
        Ok(Self { key })
    }

    pub fn from_b64(text: &str) -> Result<Self> {
        Self::from_bytes(&b64::decode_exact::<32>(text).map_err(|_| Error::InvalidKey)?)
    }

    pub fn to_bytes(&self) -> [u8; 32] {
        self.key.to_bytes()
    }

    pub fn to_b64(&self) -> String {
        b64::encode(&self.to_bytes())
    }

    /// Short human fingerprint (first 8 bytes of SHA-256, colon hex) for display next to the server.
    pub fn fingerprint(&self) -> String {
        use sha2::{Digest, Sha256};
        let digest = Sha256::digest(self.to_bytes());
        digest[..8].iter().map(|b| format!("{b:02X}")).collect::<Vec<_>>().join(":")
    }

    /// Strict Ed25519 verification. Any failure is an error.
    pub fn verify(&self, message: &[u8], signature: &[u8]) -> Result<()> {
        let bytes: [u8; 64] = signature.try_into().map_err(|_| Error::KeelSignature)?;
        let signature = Signature::from_bytes(&bytes);
        self.key.verify_strict(message, &signature).map_err(|_| Error::KeelSignature)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn generate_sign_verify() {
        let device = DeviceKey::generate().unwrap();
        let keel = KeelKey::from_bytes(&device.public_bytes()).unwrap();
        let sig = device.sign(b"message");
        keel.verify(b"message", &sig).unwrap();
        assert_eq!(keel.verify(b"other", &sig), Err(Error::KeelSignature));
    }

    #[test]
    fn seed_roundtrip() {
        let a = DeviceKey::generate().unwrap();
        let b = DeviceKey::from_seed(&a.seed_for_sealing()[..]).unwrap();
        assert_eq!(a.public_bytes(), b.public_bytes());
        assert!(DeviceKey::from_seed(&[1u8; 31]).is_err());
    }

    #[test]
    fn rejects_weak_key() {
        // The identity point (small order) must never be accepted as a pinned key.
        let mut identity = [0u8; 32];
        identity[0] = 1;
        assert_eq!(KeelKey::from_bytes(&identity), Err(Error::InvalidKey));
    }

    #[test]
    fn debug_does_not_leak_seed() {
        let key = DeviceKey::from_seed(&[7u8; 32]).unwrap();
        let text = format!("{key:?}");
        assert!(!text.contains("0707"));
        assert!(text.contains(&key.public_b64()));
    }
}
