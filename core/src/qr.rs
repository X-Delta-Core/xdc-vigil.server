// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:99fca28d25d6beef - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Parsing of the pairing QR code: `vigil://pair?v=1&u=<percent-encoded URL>&t=<16-byte token>&k=<Keel key>`.
//!
//! Strict on purpose: every parameter exactly once, nothing unknown, exact lengths, a valid non-weak
//! Ed25519 key and a panel URL without credentials, query or fragment. `https` always works; plain `http`
//! only for private-network addresses (the administrator typed one on purpose, contract section 1).

use std::collections::BTreeMap;
use std::net::IpAddr;

use url::Url;
use zeroize::Zeroizing;

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::KeelKey;

/// Longest QR payload accepted (Keel keeps v1 URIs under 213 bytes).
pub const MAX_URI_LEN: usize = 1024;
pub const MAX_NAME_CHARS: usize = 60;
pub const TOKEN_BYTES: usize = 16;

pub struct PairOffer {
    /// Panel base URL without a trailing slash. Every later request goes to this URL.
    pub url: String,
    pub token: Zeroizing<[u8; TOKEN_BYTES]>,
    pub keel_key: KeelKey,
}

impl std::fmt::Debug for PairOffer {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("PairOffer").field("url", &self.url).field("keel_key", &self.keel_key).finish_non_exhaustive()
    }
}

/// Splits a `vigil://<kind>?...` URI into its (percent-decoded) parameters, rejecting duplicates and empty values.
pub(crate) fn split_uri(uri: &str, kind: &str) -> Result<BTreeMap<String, String>> {
    if uri.len() > MAX_URI_LEN || uri.chars().any(|c| c.is_whitespace() || c.is_control()) {
        return Err(Error::InvalidQr("format"));
    }
    let parsed = Url::parse(uri).map_err(|_| Error::InvalidQr("format"))?;
    if parsed.scheme() != "vigil" || parsed.host_str() != Some(kind) {
        return Err(Error::InvalidQr("not a Vigil code"));
    }
    if !(parsed.path().is_empty() || parsed.path() == "/") || parsed.fragment().is_some() {
        return Err(Error::InvalidQr("format"));
    }
    if !parsed.username().is_empty() || parsed.password().is_some() || parsed.port().is_some() {
        return Err(Error::InvalidQr("format"));
    }
    let mut params = BTreeMap::new();
    for (key, value) in parsed.query_pairs() {
        if value.is_empty() || params.insert(key.into_owned(), value.into_owned()).is_some() {
            return Err(Error::InvalidQr("duplicate or empty parameter"));
        }
    }
    Ok(params)
}

pub(crate) fn take(params: &mut BTreeMap<String, String>, key: &'static str) -> Result<String> {
    params.remove(key).ok_or(Error::InvalidQr("missing parameter"))
}

pub(crate) fn decode_text(value: &str) -> Result<String> {
    let bytes = b64::decode(value).map_err(|_| Error::InvalidQr("encoding"))?;
    String::from_utf8(bytes).map_err(|_| Error::InvalidQr("encoding"))
}

/// Names Vigil sends (device names): 1..=60 characters, no control characters, no surrounding spaces.
pub(crate) fn check_name(name: &str) -> Result<()> {
    let count = name.chars().count();
    if count == 0 || count > MAX_NAME_CHARS || name.chars().any(char::is_control) || name.trim() != name {
        return Err(Error::InvalidQr("name"));
    }
    Ok(())
}

/// Names Vigil receives (server names): cleaned for display instead of rejected.
pub fn display_name(raw: &str) -> String {
    let clean: String = raw.chars().filter(|c| !c.is_control()).collect();
    let clean = clean.trim();
    let short: String = clean.chars().take(MAX_NAME_CHARS).collect();
    if short.is_empty() { "servidor".to_owned() } else { short }
}

fn is_private_ip(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(v4) => {
            let o = v4.octets();
            v4.is_private() || v4.is_link_local() || (o[0] == 100 && (64..=127).contains(&o[1]))
        }
        IpAddr::V6(v6) => (v6.segments()[0] & 0xfe00) == 0xfc00 || (v6.segments()[0] & 0xffc0) == 0xfe80,
    }
}

fn is_private_host(url: &Url) -> bool {
    match url.host() {
        Some(url::Host::Ipv4(ip)) => is_private_ip(IpAddr::V4(ip)),
        Some(url::Host::Ipv6(ip)) => is_private_ip(IpAddr::V6(ip)),
        Some(url::Host::Domain(name)) => {
            let name = name.to_ascii_lowercase();
            name.ends_with(".local") || name.ends_with(".home.arpa") || name.ends_with(".internal") || name.ends_with(".lan")
        }
        None => false,
    }
}

fn is_loopback(url: &Url) -> bool {
    match url.host() {
        Some(url::Host::Ipv4(ip)) => ip.is_loopback(),
        Some(url::Host::Ipv6(ip)) => ip.is_loopback(),
        Some(url::Host::Domain(name)) => name.eq_ignore_ascii_case("localhost"),
        None => false,
    }
}

/// Which network a panel address lives on. Keel only answers Vigil over a private network, so when such a
/// server cannot be reached the app tells the user to join it (Tailscale or the server's VPN).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NetworkKind {
    /// `*.ts.net` (MagicDNS / Tailscale Serve), `100.64.0.0/10` or Tailscale's `fd7a:115c:a1e0::/48`.
    Tailscale,
    /// RFC 1918, link-local, other ULA (`fc00::/7`), or `.local` / `.lan` / `.internal` / `.home.arpa`.
    Private,
    /// Anything else (including unparseable addresses).
    Public,
}

impl NetworkKind {
    pub fn as_str(self) -> &'static str {
        match self {
            NetworkKind::Tailscale => "tailscale",
            NetworkKind::Private => "private",
            NetworkKind::Public => "public",
        }
    }
}

fn is_tailscale_ip(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(v4) => {
            let o = v4.octets();
            o[0] == 100 && (64..=127).contains(&o[1])
        }
        IpAddr::V6(v6) => {
            let s = v6.segments();
            s[0] == 0xfd7a && s[1] == 0x115c && s[2] == 0xa1e0
        }
    }
}

/// Classifies a panel URL (display only; the security checks are in `normalize_panel_url`).
pub fn network_kind(url: &str) -> NetworkKind {
    let Ok(u) = Url::parse(url) else { return NetworkKind::Public };
    let ip = match u.host() {
        Some(url::Host::Ipv4(ip)) => Some(IpAddr::V4(ip)),
        Some(url::Host::Ipv6(ip)) => Some(IpAddr::V6(ip)),
        Some(url::Host::Domain(name)) => {
            let name = name.to_ascii_lowercase();
            let name = name.trim_end_matches('.');
            if name.ends_with(".ts.net") {
                return NetworkKind::Tailscale;
            }
            None
        }
        None => return NetworkKind::Public,
    };
    match ip {
        Some(ip) if is_tailscale_ip(ip) => NetworkKind::Tailscale,
        Some(ip) if is_private_ip(ip) => NetworkKind::Private,
        Some(_) => NetworkKind::Public,
        None if is_private_host(&u) => NetworkKind::Private,
        None => NetworkKind::Public,
    }
}

/// True when the panel is reached without TLS (private network). The app warns about it.
pub fn is_plain_http(url: &str) -> bool {
    url.starts_with("http://")
}

/// Validates a panel base URL. `allow_loopback_http` is for development builds only (Keel on this machine).
pub fn normalize_panel_url(text: &str, allow_loopback_http: bool) -> Result<String> {
    let url = Url::parse(text).map_err(|_| Error::InsecureUrl)?;
    if url.host().is_none() {
        return Err(Error::InsecureUrl);
    }
    match url.scheme() {
        "https" => {}
        "http" if is_private_host(&url) => {}
        "http" if allow_loopback_http && is_loopback(&url) => {}
        _ => return Err(Error::InsecureUrl),
    }
    if !url.username().is_empty() || url.password().is_some() || url.query().is_some() || url.fragment().is_some() {
        return Err(Error::InsecureUrl);
    }
    let mut out = url.as_str().to_owned();
    while out.ends_with('/') {
        out.pop();
    }
    Ok(out)
}

impl PairOffer {
    pub fn parse(uri: &str, allow_loopback_http: bool) -> Result<Self> {
        let mut params = split_uri(uri, "pair")?;
        if take(&mut params, "v")? != "1" {
            return Err(Error::UnsupportedVersion);
        }
        // `u` is percent-encoded; query_pairs already decoded it.
        let url = normalize_panel_url(&take(&mut params, "u")?, allow_loopback_http)?;
        let token = Zeroizing::new(b64::decode_exact::<TOKEN_BYTES>(&take(&mut params, "t")?).map_err(|_| Error::InvalidQr("token"))?);
        let keel_key = KeelKey::from_b64(&take(&mut params, "k")?).map_err(|_| Error::InvalidQr("server key"))?;
        if !params.is_empty() {
            return Err(Error::InvalidQr("unknown parameter"));
        }
        Ok(Self { url, token, keel_key })
    }

    pub fn token_b64(&self) -> String {
        b64::encode(self.token.as_slice())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn enc(u: &str) -> String {
        url::form_urlencoded::byte_serialize(u.as_bytes()).collect()
    }

    fn uri(u: &str, k: &str) -> String {
        format!("vigil://pair?v=1&u={}&t={}&k={}", enc(u), b64::encode(&[9u8; 16]), k)
    }

    fn good_key() -> String {
        crate::keys::DeviceKey::from_seed(&[3u8; 32]).unwrap().public_b64()
    }

    #[test]
    fn parses_valid_offer() {
        let offer = PairOffer::parse(&uri("https://panel.example.test/", &good_key()), false).unwrap();
        assert_eq!(offer.url, "https://panel.example.test");
        assert_eq!(*offer.token, [9u8; 16]);
    }

    #[test]
    fn contract_uri_structure() {
        // docs/vigil-pairing.md vector. Its key bytes 20..3f are not a valid Ed25519 point, so the full parse
        // must refuse it; the parameters themselves decode as the contract says.
        let contract = "vigil://pair?v=1&u=https%3A%2F%2Fpanel.example.com&t=AAECAwQFBgcICQoLDA0ODw&k=ICEiIyQlJicoKSorLC0uLzAxMjM0NTY3ODk6Ozw9Pj8";
        let mut p = split_uri(contract, "pair").unwrap();
        assert_eq!(take(&mut p, "u").unwrap(), "https://panel.example.com");
        assert_eq!(b64::decode_exact::<16>(&take(&mut p, "t").unwrap()).unwrap().to_vec(), (0u8..16).collect::<Vec<_>>());
        assert_eq!(b64::decode_exact::<32>(&take(&mut p, "k").unwrap()).unwrap().to_vec(), (0x20u8..0x40).collect::<Vec<_>>());
        assert_eq!(PairOffer::parse(contract, false).unwrap_err(), Error::InvalidQr("server key"));
    }

    #[test]
    fn http_only_on_private_networks() {
        assert_eq!(PairOffer::parse(&uri("http://panel.example.test", &good_key()), false).unwrap_err(), Error::InsecureUrl);
        assert_eq!(PairOffer::parse(&uri("http://8.8.8.8", &good_key()), false).unwrap_err(), Error::InsecureUrl);
        assert!(PairOffer::parse(&uri("http://192.168.1.20:8095", &good_key()), false).is_ok());
        assert!(PairOffer::parse(&uri("http://10.0.0.5", &good_key()), false).is_ok());
        assert!(PairOffer::parse(&uri("http://keel.local:8095", &good_key()), false).is_ok());
        assert!(PairOffer::parse(&uri("http://127.0.0.1:8095", &good_key()), false).is_err());
        assert!(PairOffer::parse(&uri("http://127.0.0.1:8095", &good_key()), true).is_ok());
        assert!(is_plain_http("http://10.0.0.5"));
        // Tailscale: CGNAT range and Tailscale's IPv6 ULA count as private for plain http.
        assert!(PairOffer::parse(&uri("http://100.101.102.103:8095", &good_key()), false).is_ok());
        assert!(PairOffer::parse(&uri("http://[fd7a:115c:a1e0::1]:8095", &good_key()), false).is_ok());
        assert!(PairOffer::parse(&uri("http://100.128.0.1:8095", &good_key()), false).is_err());
        // Tailscale Serve: https on a *.ts.net name.
        assert!(PairOffer::parse(&uri("https://keel.tail1234.ts.net", &good_key()), false).is_ok());
    }

    #[test]
    fn network_kinds() {
        for (url, kind) in [
            ("https://keel.tail1234.ts.net", NetworkKind::Tailscale),
            ("https://KEEL.Tail1234.TS.NET.", NetworkKind::Tailscale),
            ("http://100.64.0.1:8095", NetworkKind::Tailscale),
            ("http://100.127.255.254", NetworkKind::Tailscale),
            ("http://[fd7a:115c:a1e0:ab12::1]:8095", NetworkKind::Tailscale),
            ("http://192.168.1.20:8095", NetworkKind::Private),
            ("http://10.1.2.3", NetworkKind::Private),
            ("http://[fd00::1]", NetworkKind::Private),
            ("http://keel.local:8095", NetworkKind::Private),
            ("https://panel.example.test", NetworkKind::Public),
            ("https://ts.net.example.com", NetworkKind::Public),
            ("http://100.128.0.1", NetworkKind::Public),
            ("http://8.8.8.8", NetworkKind::Public),
            ("not a url", NetworkKind::Public),
        ] {
            assert_eq!(network_kind(url), kind, "{url}");
        }
    }

    #[test]
    fn rejects_credentials_query_fragment() {
        assert_eq!(PairOffer::parse(&uri("https://a:b@panel.example.test", &good_key()), false).unwrap_err(), Error::InsecureUrl);
        assert_eq!(PairOffer::parse(&uri("https://panel.example.test/?x=1", &good_key()), false).unwrap_err(), Error::InsecureUrl);
        assert_eq!(PairOffer::parse(&uri("ftp://panel.example.test", &good_key()), false).unwrap_err(), Error::InsecureUrl);
    }

    #[test]
    fn rejects_bad_structure() {
        let good = uri("https://panel.example.test", &good_key());
        assert!(PairOffer::parse(&good.replace("v=1", "v=2"), false).is_err());
        assert!(PairOffer::parse(&good.replace("vigil://pair", "vigil://other"), false).is_err());
        assert!(PairOffer::parse(&good.replace("vigil://", "https://"), false).is_err());
        assert!(PairOffer::parse(&format!("{good}&n=eA"), false).is_err());
        assert!(PairOffer::parse(&format!("{good}&v=1"), false).is_err());
        assert!(PairOffer::parse(&format!("{good}#frag"), false).is_err());
        assert!(PairOffer::parse(&good.replace("&k=", "&q="), false).is_err());
    }

    #[test]
    fn rejects_bad_key_and_token() {
        assert!(PairOffer::parse(&uri("https://panel.example.test", &b64::encode(&[0u8; 31])), false).is_err());
        let mut identity = [0u8; 32];
        identity[0] = 1;
        assert!(PairOffer::parse(&uri("https://panel.example.test", &b64::encode(&identity)), false).is_err());
        let long = uri("https://panel.example.test", &good_key()).replace(&b64::encode(&[9u8; 16]), &b64::encode(&[9u8; 32]));
        assert!(PairOffer::parse(&long, false).is_err());
        let padded = uri("https://panel.example.test", &good_key()).replace(&b64::encode(&[9u8; 16]), &format!("{}==", b64::encode(&[9u8; 16])));
        assert!(PairOffer::parse(&padded, false).is_err());
    }

    #[test]
    fn display_names_are_cleaned() {
        assert_eq!(display_name("  web\u{7}-01 "), "web-01");
        assert_eq!(display_name(""), "servidor");
        assert_eq!(display_name(&"x".repeat(200)).chars().count(), MAX_NAME_CHARS);
    }

    #[test]
    fn debug_hides_token() {
        let offer = PairOffer::parse(&uri("https://panel.example.test", &good_key()), false).unwrap();
        assert!(!format!("{offer:?}").contains(&offer.token_b64()));
    }
}
