// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:2628a59fd2f8514c - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Adding a device to the account (docs/account.md section 7): commit-then-reveal numeric comparison.
//!
//! The new device commits to `r_new` before it learns `r_old`; the trusted device picks `r_old` before it
//! learns `r_new`. xdc-api relays everything but cannot pick keys or randomness that make both screens show
//! the same 6 digits, except by a 1-in-a-million guess per attempt.

use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;

use crate::error::{Error, Result};
use crate::nonce::random16;

pub const COMMIT_LABEL: &[u8] = b"XDC-VIGIL-LINK-COMMIT-v1";
pub const SAS_LABEL: &str = "XDC-VIGIL-LINK-v1";

pub fn commit(r_new: &[u8; 16]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update(COMMIT_LABEL);
    h.update(r_new);
    h.finalize().into()
}

/// Checks a revealed `r_new` against the commitment, in constant time.
pub fn check_reveal(commitment: &[u8; 32], r_new: &[u8; 16]) -> Result<()> {
    if bool::from(commit(r_new).ct_eq(commitment)) { Ok(()) } else { Err(Error::SasMismatch) }
}

/// The public keys of one side of the link.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Side {
    pub sign_key: [u8; 32],
    pub box_key: [u8; 32],
}

/// The 6-digit code both screens show.
pub fn sas(account: &str, link: &str, new: &Side, old: &Side, r_new: &[u8; 16], r_old: &[u8; 16]) -> Result<String> {
    if account.is_empty() || link.is_empty() || account.contains('\n') || link.contains('\n') {
        return Err(Error::InvalidInput("link id"));
    }
    let mut h = Sha256::new();
    h.update(format!("{SAS_LABEL}\n{account}\n{link}\n").as_bytes());
    h.update(new.sign_key);
    h.update(new.box_key);
    h.update(old.sign_key);
    h.update(old.box_key);
    h.update(r_new);
    h.update(r_old);
    let digest = h.finalize();
    let n = u32::from_be_bytes([digest[0], digest[1], digest[2], digest[3]]) % 1_000_000;
    Ok(format!("{n:06}"))
}

/// Fresh randomness for one side of a link.
pub fn random_side() -> Result<[u8; 16]> {
    random16()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn commit_and_reveal() {
        let r = [9u8; 16];
        let c = commit(&r);
        check_reveal(&c, &r).unwrap();
        assert_eq!(check_reveal(&c, &[8u8; 16]), Err(Error::SasMismatch));
    }

    #[test]
    fn sas_depends_on_every_input() {
        let new = Side { sign_key: [1; 32], box_key: [2; 32] };
        let old = Side { sign_key: [3; 32], box_key: [4; 32] };
        let base = sas("acc", "al_1", &new, &old, &[5; 16], &[6; 16]).unwrap();
        assert_eq!(base.len(), 6);
        let swapped = Side { box_key: [7; 32], ..new };
        assert_ne!(base, sas("acc", "al_1", &swapped, &old, &[5; 16], &[6; 16]).unwrap());
        assert_ne!(base, sas("acc", "al_2", &new, &old, &[5; 16], &[6; 16]).unwrap());
        assert_ne!(base, sas("acc", "al_1", &new, &old, &[5; 16], &[7; 16]).unwrap());
        assert!(sas("acc\n", "al_1", &new, &old, &[5; 16], &[6; 16]).is_err());
    }
}
