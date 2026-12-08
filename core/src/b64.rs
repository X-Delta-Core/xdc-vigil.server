// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:f2e87ecaa06190ee - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! base64url helpers. The protocol uses base64url without padding everywhere (contract section 1), so
//! padding and anything else non-canonical (other alphabets, whitespace, stray bits) is rejected.

use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine;

use crate::error::{Error, Result};

pub fn encode(data: &[u8]) -> String {
    URL_SAFE_NO_PAD.encode(data)
}

pub fn decode(text: &str) -> Result<Vec<u8>> {
    if text.contains('=') {
        return Err(Error::Encoding("base64url padding"));
    }
    URL_SAFE_NO_PAD.decode(text).map_err(|_| Error::Encoding("base64url"))
}

/// Decodes and requires an exact length.
pub fn decode_exact<const N: usize>(text: &str) -> Result<[u8; N]> {
    let bytes = decode(text)?;
    bytes.try_into().map_err(|_| Error::Encoding("length"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip_and_padding() {
        let data = b"vigil";
        let text = encode(data);
        assert_eq!(text, "dmlnaWw");
        assert_eq!(decode(&text).unwrap(), data);
        assert!(decode("dmlnaWw=").is_err());
    }

    #[test]
    fn rejects_standard_alphabet_and_junk() {
        assert!(decode("a+b/").is_err());
        assert!(decode("ab cd").is_err());
        assert!(decode("dmlnaWw===").is_err());
        // Non-zero trailing bits are not canonical.
        assert!(decode("dmlnaWx").is_err());
    }

    #[test]
    fn exact_length() {
        assert!(decode_exact::<2>(&encode(&[1, 2])).is_ok());
        assert!(decode_exact::<3>(&encode(&[1, 2])).is_err());
    }
}
