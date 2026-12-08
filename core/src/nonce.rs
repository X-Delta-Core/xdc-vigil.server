// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c1e9a444520192bd - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Nonces: 16 bytes from the OS CSPRNG. A per-process guard also refuses to emit the same nonce twice,
//! so a broken RNG fails closed instead of producing replayable requests.

use std::collections::{HashSet, VecDeque};
use std::sync::Mutex;

use rand_core::{OsRng, RngCore};

use crate::error::{Error, Result};

pub fn random16() -> Result<[u8; 16]> {
    let mut out = [0u8; 16];
    OsRng.try_fill_bytes(&mut out).map_err(|_| Error::Random)?;
    if out.iter().all(|b| *b == 0) {
        return Err(Error::Random);
    }
    Ok(out)
}

/// Nonces seen (for lookup) and their order (for eviction).
type Seen = (HashSet<[u8; 16]>, VecDeque<[u8; 16]>);

/// Remembers the last `capacity` nonces handed out.
#[derive(Debug)]
pub struct NonceGuard {
    inner: Mutex<Seen>,
    capacity: usize,
}

impl Default for NonceGuard {
    fn default() -> Self {
        Self::new(4096)
    }
}

impl NonceGuard {
    pub fn new(capacity: usize) -> Self {
        Self { inner: Mutex::new((HashSet::new(), VecDeque::new())), capacity: capacity.max(1) }
    }

    pub fn next(&self) -> Result<[u8; 16]> {
        self.admit(random16()?)
    }

    /// Records a nonce, failing if it was already used.
    pub fn admit(&self, nonce: [u8; 16]) -> Result<[u8; 16]> {
        let mut guard = self.inner.lock().map_err(|_| Error::NonceReuse)?;
        let (seen, order) = &mut *guard;
        if !seen.insert(nonce) {
            return Err(Error::NonceReuse);
        }
        order.push_back(nonce);
        while order.len() > self.capacity {
            if let Some(old) = order.pop_front() {
                seen.remove(&old);
            }
        }
        Ok(nonce)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn random_nonces_differ() {
        assert_ne!(random16().unwrap(), random16().unwrap());
    }

    #[test]
    fn guard_rejects_reuse() {
        let guard = NonceGuard::new(2);
        guard.admit([1; 16]).unwrap();
        assert_eq!(guard.admit([1; 16]), Err(Error::NonceReuse));
        guard.admit([2; 16]).unwrap();
        guard.admit([3; 16]).unwrap();
        // [1; 16] fell out of the window.
        guard.admit([1; 16]).unwrap();
        assert!(guard.next().is_ok());
    }
}
