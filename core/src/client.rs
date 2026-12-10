// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c0b26ae2a2227b4a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Client for Keel: claim, signed status polling and the v1 device API.
//!
//! Transport is a trait so the protocol logic is tested without a network. The real transport (feature
//! `net`) uses rustls, refuses redirects and caps response size. Every URL is checked by
//! `normalize_panel_url` before use (https, or http only on a private network).

use serde::{Deserialize, Serialize};
use serde_json::Value;
use url::Url;

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::{DeviceKey, KeelKey};
use crate::model::{AlertList, DashboardLink, Delegated, Summary, TunnelState};
use crate::nonce::NonceGuard;
use crate::pairing::{check_desktop_platform, check_device_name, check_id, ClaimSession, ClaimVerified, PairState, Role, ServerInfo};
use crate::qr::{display_name, normalize_panel_url, PairOffer};
use crate::signing::sign_request;
use crate::time::{parse_http_date, Clock};

pub const MAX_RESPONSE_BYTES: usize = 1024 * 1024;
pub const MAX_REQUEST_BYTES: usize = 64 * 1024;
pub const TUNNEL_MIN_MINUTES: u32 = 5;
pub const TUNNEL_MAX_MINUTES: u32 = 120;
pub const TUNNEL_DEFAULT_MINUTES: u32 = 15;
/// Polling rules for `POST /v1/tunnel` (contract section 6).
pub const TUNNEL_POLL_SECONDS: u64 = 2;
pub const TUNNEL_START_MAX_SECONDS: u64 = 90;
const OPEN_PATH_PREFIX: &str = "/api/vigil/open/";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HttpRequest {
    pub method: &'static str,
    pub url: String,
    pub headers: Vec<(String, String)>,
    pub body: Vec<u8>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HttpResponse {
    pub status: u16,
    /// Raw `Date` header, used only to correct the request clock.
    pub date: Option<String>,
    pub body: Vec<u8>,
}

pub trait Transport {
    fn send(&self, request: HttpRequest) -> Result<HttpResponse>;
}

/// Everything Vigil keeps about one paired server. Stored by the app (encrypted at rest).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ServerBinding {
    /// Panel URL from the QR code; every request goes here.
    pub url: String,
    /// Pinned Keel identity key (base64url).
    pub keel_key: String,
    pub server: ServerInfo,
    pub device_id: String,
    pub role: Role,
}

impl ServerBinding {
    pub fn validate(&self, allow_loopback_http: bool) -> Result<()> {
        if normalize_panel_url(&self.url, allow_loopback_http)? != self.url {
            return Err(Error::InvalidInput("binding url"));
        }
        KeelKey::from_b64(&self.keel_key)?;
        check_id(&self.device_id).map_err(|_| Error::InvalidInput("device id"))?;
        Ok(())
    }

    pub fn fingerprint(&self) -> Result<String> {
        Ok(KeelKey::from_b64(&self.keel_key)?.fingerprint())
    }
}

/// Keel's error body `{"detail": "..."}`, cleaned: no control characters, at most 200 characters.
fn error_detail(body: &[u8]) -> String {
    let detail = serde_json::from_slice::<Value>(body)
        .ok()
        .and_then(|v| v.get("detail").and_then(Value::as_str).map(str::to_owned))
        .unwrap_or_default();
    let clean: String = detail.chars().filter(|c| !c.is_control()).take(200).collect();
    if clean.trim().is_empty() { "Pedido recusado pelo servidor.".to_owned() } else { clean }
}

#[derive(Debug)]
pub struct KeelClient<T: Transport> {
    transport: T,
    clock: Clock,
    nonces: NonceGuard,
    allow_loopback_http: bool,
}

impl<T: Transport> KeelClient<T> {
    pub fn new(transport: T, allow_loopback_http: bool) -> Self {
        Self { transport, clock: Clock::default(), nonces: NonceGuard::default(), allow_loopback_http }
    }

    pub fn clock(&self) -> &Clock {
        &self.clock
    }

    /// Full URL and the exact path+query that is signed.
    fn target(base: &str, suffix: &str) -> Result<(String, String)> {
        let url = Url::parse(&format!("{base}{suffix}")).map_err(|_| Error::InvalidInput("url"))?;
        let mut path = url.path().to_owned();
        if let Some(q) = url.query() {
            path.push('?');
            path.push_str(q);
        }
        Ok((url.into(), path))
    }

    fn exchange(&self, request: HttpRequest) -> Result<HttpResponse> {
        if request.body.len() > MAX_REQUEST_BYTES {
            return Err(Error::InvalidInput("body too large"));
        }
        let response = self.transport.send(request)?;
        if response.body.len() > MAX_RESPONSE_BYTES {
            return Err(Error::BadResponse("too large"));
        }
        if let Some(t) = response.date.as_deref().and_then(parse_http_date) {
            self.clock.observe_server_time(t);
        }
        Ok(response)
    }

    fn check_status(response: &HttpResponse) -> Result<()> {
        match response.status {
            200..=299 => Ok(()),
            403 => Err(Error::Forbidden),
            status => Err(Error::Http { status, detail: error_detail(&response.body) }),
        }
    }

    /// Sends a signed request. Retries once if Keel refused it (401) and our clock was just corrected.
    fn signed(&self, base: &str, device: &DeviceKey, device_header: &str, method: &'static str, suffix: &str, body: Vec<u8>) -> Result<Vec<u8>> {
        normalize_panel_url(base, self.allow_loopback_http)?;
        let (url, path) = Self::target(base, suffix)?;
        let mut attempt = 0;
        loop {
            let offset_before = self.clock.offset();
            let nonce = self.nonces.next()?;
            let headers = sign_request(device, device_header, method, &path, self.clock.now(), &nonce, &body)?;
            let mut list: Vec<(String, String)> = headers.as_pairs().iter().map(|(k, v)| ((*k).to_owned(), (*v).to_owned())).collect();
            list.push(("Accept".into(), "application/json".into()));
            if !body.is_empty() {
                list.push(("Content-Type".into(), "application/json".into()));
            }
            let response = self.exchange(HttpRequest { method, url: url.clone(), headers: list, body: body.clone() })?;
            if response.status == 401 && attempt == 0 && self.clock.offset() != offset_before {
                attempt += 1;
                continue;
            }
            Self::check_status(&response)?;
            return Ok(response.body);
        }
    }

    fn signed_api(&self, binding: &ServerBinding, device: &DeviceKey, method: &'static str, suffix: &str, body: Vec<u8>) -> Result<Vec<u8>> {
        binding.validate(self.allow_loopback_http)?;
        self.signed(&binding.url, device, &binding.device_id, method, suffix, body)
    }

    fn require_admin(binding: &ServerBinding) -> Result<()> {
        if binding.role == Role::Admin { Ok(()) } else { Err(Error::Forbidden) }
    }

    // ---- Pairing -------------------------------------------------------------------------------

    /// Section 2: claims the offer and verifies Keel's identity signature and the SAS.
    pub fn claim(&self, offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str) -> Result<(ClaimSession, ClaimVerified)> {
        self.send_claim(offer, ClaimSession::new(offer, device, name, platform)?)
    }

    /// Section 1.1: a desktop claims a desktop offer from the pasted `vigil://pair` code. Everything after
    /// the claim (signature check, SAS, approval, status polling) is the same as for a phone.
    pub fn claim_desktop(&self, offer: &PairOffer, device: &DeviceKey, name: &str, platform: &str) -> Result<(ClaimSession, ClaimVerified)> {
        self.send_claim(offer, ClaimSession::new_desktop(offer, device, name, platform)?)
    }

    fn send_claim(&self, offer: &PairOffer, session: ClaimSession) -> Result<(ClaimSession, ClaimVerified)> {
        normalize_panel_url(&offer.url, self.allow_loopback_http)?;
        let (url, _) = Self::target(&offer.url, "/api/vigil/pair/claim")?;
        let response = self.exchange(HttpRequest {
            method: "POST",
            url,
            headers: vec![("Content-Type".into(), "application/json".into()), ("Accept".into(), "application/json".into())],
            body: session.body(),
        })?;
        Self::check_status(&response)?;
        let verified = session.verify_response(&response.body)?;
        Ok((session, verified))
    }

    /// Section 4: one signed status poll. The caller repeats every 2 s for at most 5 min.
    pub fn pair_status(&self, url: &str, device: &DeviceKey, request_id: &str) -> Result<PairState> {
        let body = PairState::request_body(request_id)?;
        let raw = self.signed(url, device, &device.public_b64(), "POST", "/api/vigil/pair/status", body)?;
        PairState::parse(&raw)
    }

    /// Builds the binding to store once the status is approved.
    pub fn binding_from(offer_url: &str, keel_key: &KeelKey, state: &PairState) -> Result<ServerBinding> {
        match state {
            PairState::Approved { device, server, role } => Ok(ServerBinding {
                url: offer_url.to_owned(),
                keel_key: keel_key.to_b64(),
                server: server.clone(),
                device_id: device.clone(),
                role: *role,
            }),
            _ => Err(Error::InvalidInput("pairing not approved")),
        }
    }

    // ---- Device API v1 -------------------------------------------------------------------------

    pub fn summary(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<Summary> {
        let raw = self.signed_api(binding, device, "GET", "/api/vigil/v1/summary", Vec::new())?;
        let mut s: Summary = serde_json::from_slice(&raw).map_err(|_| Error::BadResponse("summary"))?;
        s.server.name = display_name(&s.server.name);
        Ok(s)
    }

    pub fn alerts(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<AlertList> {
        let raw = self.signed_api(binding, device, "GET", "/api/vigil/v1/alerts", Vec::new())?;
        serde_json::from_slice(&raw).map_err(|_| Error::BadResponse("alerts"))
    }

    /// One-time sign-in link for the Keel dashboard (`{"path", "url", "expires"}`).
    ///
    /// The dashboard opens only through this server's own tunnel, never on the panel address (a private or
    /// Tailscale IP): the tunnel state is read first (signed) and, when it is not open, `Error::TunnelClosed` is
    /// returned before a one-time link is even requested. The link opened is always `<tunnel url><path>` where
    /// `path` is a Keel one-time path; a `url` in Keel's answer must be on that same tunnel. Anything else is
    /// refused, so a bad response cannot send the browser elsewhere.
    pub fn dashboard(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<DashboardLink> {
        let base = match self.tunnel_state(binding, device)? {
            TunnelState::Open { url, .. } => url.trim_end_matches('/').to_owned(),
            _ => return Err(Error::TunnelClosed),
        };
        let raw = self.signed_api(binding, device, "POST", "/api/vigil/v1/dashboard", b"{}".to_vec())?;
        let v: Value = serde_json::from_slice(&raw).map_err(|_| Error::BadResponse("dashboard"))?;
        let path = v.get("path").and_then(Value::as_str).ok_or(Error::BadResponse("dashboard"))?;
        let token = path.strip_prefix(OPEN_PATH_PREFIX).ok_or(Error::BadResponse("dashboard path"))?;
        if !(20..=64).contains(&token.len()) || !token.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_') {
            return Err(Error::BadResponse("dashboard path"));
        }
        let expires = v.get("expires").and_then(Value::as_f64).unwrap_or(0.0);
        if let Some(full) = v.get("url").and_then(Value::as_str) {
            // Keel may name the address it expects; it must be this tunnel (an older Keel names the panel).
            let named = full.strip_suffix(path).ok_or(Error::BadResponse("dashboard url"))?.trim_end_matches('/');
            let panel = binding.url.trim_end_matches('/');
            if named != base && named != panel {
                return Err(Error::BadResponse("dashboard link is not on this server's tunnel"));
            }
        }
        let url = format!("{base}{path}");
        let check = Url::parse(&url).map_err(|_| Error::BadResponse("dashboard url"))?;
        if !check.username().is_empty() || check.password().is_some() || check.query().is_some() || check.fragment().is_some() {
            return Err(Error::BadResponse("dashboard url"));
        }
        Ok(DashboardLink { url, expires })
    }

    /// Current tunnel state. An `open` tunnel URL must be https without credentials.
    pub fn tunnel_state(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<TunnelState> {
        let raw = self.signed_api(binding, device, "GET", "/api/vigil/v1/tunnel", Vec::new())?;
        let state = TunnelState::parse(&raw).ok_or(Error::BadResponse("tunnel"))?;
        if let TunnelState::Open { url, .. } = &state {
            let u = Url::parse(url).map_err(|_| Error::BadResponse("tunnel url"))?;
            if u.scheme() != "https" || !u.username().is_empty() || u.password().is_some() || url.len() > 512 {
                return Err(Error::BadResponse("tunnel url"));
            }
        }
        Ok(state)
    }

    /// Starts the tunnel. Keel answers `starting`; poll `tunnel_state` every 2 s for up to 90 s.
    pub fn tunnel_start(&self, binding: &ServerBinding, device: &DeviceKey, minutes: u32) -> Result<TunnelState> {
        Self::require_admin(binding)?;
        if !(TUNNEL_MIN_MINUTES..=TUNNEL_MAX_MINUTES).contains(&minutes) {
            return Err(Error::InvalidInput("minutes"));
        }
        let body = serde_json::to_vec(&serde_json::json!({ "minutes": minutes })).expect("serializes");
        let raw = self.signed_api(binding, device, "POST", "/api/vigil/v1/tunnel", body)?;
        TunnelState::parse(&raw).ok_or(Error::BadResponse("tunnel"))
    }

    pub fn tunnel_close(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<()> {
        Self::require_admin(binding)?;
        self.signed_api(binding, device, "DELETE", "/api/vigil/v1/tunnel", Vec::new()).map(|_| ())
    }

    pub fn restart_site(&self, binding: &ServerBinding, device: &DeviceKey, id: &str) -> Result<()> {
        Self::require_admin(binding)?;
        let body = serde_json::to_vec(&serde_json::json!({ "id": id })).expect("serializes");
        self.signed_api(binding, device, "POST", "/api/vigil/v1/sites/restart", body).map(|_| ())
    }

    /// Delegation: this phone registers a desktop key on the server.
    pub fn delegate(&self, binding: &ServerBinding, device: &DeviceKey, desktop_key_b64: &str, name: &str, platform: &str) -> Result<Delegated> {
        Self::require_admin(binding)?;
        let desktop = KeelKey::from_b64(desktop_key_b64).map_err(|_| Error::InvalidInput("desktop key"))?;
        if desktop.to_bytes() == device.public_bytes() {
            return Err(Error::InvalidInput("desktop key"));
        }
        check_device_name(name)?;
        check_desktop_platform(platform)?;
        let body = serde_json::to_vec(&serde_json::json!({
            "device_key": b64::encode(&desktop.to_bytes()), "name": name, "platform": platform
        }))
        .expect("serializes");
        let raw = self.signed_api(binding, device, "POST", "/api/vigil/v1/devices", body)?;
        let mut out: Delegated = serde_json::from_slice(&raw).map_err(|_| Error::BadResponse("devices"))?;
        check_id(&out.device)?;
        Role::parse(&out.role)?;
        // Contract 6.1: the grant must be signed by the Keel key this phone pinned, for this desktop, id and URL.
        let pinned = KeelKey::from_b64(&binding.keel_key)?;
        if out.keel_key.as_deref() != Some(binding.keel_key.as_str()) {
            return Err(Error::KeelSignature);
        }
        let signature = b64::decode(out.keel_sig.as_deref().unwrap_or("")).map_err(|_| Error::KeelSignature)?;
        pinned.verify(&crate::handoff::delegation_digest(&desktop.to_bytes(), &out.device, &binding.server.id, &binding.url), &signature)?;
        if let Some(s) = out.server.as_mut() {
            check_id(&s.id)?;
            s.name = display_name(&s.name);
        }
        Ok(out)
    }

    pub fn unpair_self(&self, binding: &ServerBinding, device: &DeviceKey) -> Result<()> {
        self.signed_api(binding, device, "DELETE", "/api/vigil/v1/devices/self", Vec::new()).map(|_| ())
    }
}

#[cfg(feature = "net")]
pub mod net {
    //! HTTP transport: rustls with WebPKI roots, no redirects, no cookies, bounded bodies and timeouts.
    //! It does not decide which URLs are allowed; `KeelClient` checks every URL before sending.

    use std::io::Read;
    use std::time::Duration;

    use super::{HttpRequest, HttpResponse, Transport, MAX_RESPONSE_BYTES};
    use crate::error::{Error, Result};

    #[derive(Debug)]
    pub struct HttpsTransport {
        client: reqwest::blocking::Client,
    }

    impl HttpsTransport {
        pub fn new() -> Result<Self> {
            let client = reqwest::blocking::Client::builder()
                .redirect(reqwest::redirect::Policy::none())
                .min_tls_version(reqwest::tls::Version::TLS_1_2)
                .connect_timeout(Duration::from_secs(10))
                .timeout(Duration::from_secs(20))
                .user_agent(concat!("XDC-Vigil/", env!("CARGO_PKG_VERSION")))
                .build()
                .map_err(|e| Error::Network(e.to_string()))?;
            Ok(Self { client })
        }
    }

    impl Transport for HttpsTransport {
        fn send(&self, request: HttpRequest) -> Result<HttpResponse> {
            let method = reqwest::Method::from_bytes(request.method.as_bytes()).map_err(|_| Error::InvalidInput("method"))?;
            let mut builder = self.client.request(method, &request.url);
            for (k, v) in &request.headers {
                builder = builder.header(k.as_str(), v.as_str());
            }
            if !request.body.is_empty() {
                builder = builder.body(request.body);
            }
            let response = builder.send().map_err(|e| Error::Network(e.without_url().to_string()))?;
            let status = response.status().as_u16();
            let date = response.headers().get(reqwest::header::DATE).and_then(|v| v.to_str().ok()).map(str::to_owned);
            let mut body = Vec::new();
            response
                .take(MAX_RESPONSE_BYTES as u64 + 1)
                .read_to_end(&mut body)
                .map_err(|e| Error::Network(e.to_string()))?;
            Ok(HttpResponse { status, date, body })
        }
    }
}

#[cfg(test)]
mod tests {
    use std::cell::RefCell;
    use std::collections::VecDeque;

    use super::*;
    use crate::signing::message;

    /// Records requests and answers from a queue.
    #[derive(Debug, Default)]
    struct Mock {
        sent: RefCell<Vec<HttpRequest>>,
        answers: RefCell<VecDeque<HttpResponse>>,
    }

    impl Mock {
        fn answer(&self, status: u16, body: &str) {
            self.answers.borrow_mut().push_back(HttpResponse { status, date: None, body: body.as_bytes().to_vec() });
        }
    }

    impl Transport for &Mock {
        fn send(&self, request: HttpRequest) -> Result<HttpResponse> {
            self.sent.borrow_mut().push(request);
            self.answers.borrow_mut().pop_front().ok_or(Error::Network("no answer".into()))
        }
    }

    fn header<'a>(r: &'a HttpRequest, name: &str) -> &'a str {
        r.headers.iter().find(|(k, _)| k == name).map(|(_, v)| v.as_str()).unwrap()
    }

    fn binding(role: Role, keel: &DeviceKey) -> ServerBinding {
        ServerBinding {
            url: "https://example.test/keel".into(),
            keel_key: keel.public_b64(),
            server: ServerInfo::new("ks_1", "demo-web-01", "https://example.test/keel"),
            device_id: "vd_0123456789abcdef0123".into(),
            role,
        }
    }

    fn keys() -> (DeviceKey, DeviceKey) {
        (DeviceKey::from_seed(&[1u8; 32]).unwrap(), DeviceKey::from_seed(&[2u8; 32]).unwrap())
    }

    const OPEN: &str = "/api/vigil/open/abcdefghijklmnopqrstuvwxyz012345";

    #[test]
    fn full_pairing_flow() {
        let (keel, device) = keys();
        let uri = format!("vigil://pair?v=1&u={}&t={}&k={}", "https%3A%2F%2Fexample.test%2Fkeel", b64::encode(&[3u8; 16]), keel.public_b64());
        let offer = PairOffer::parse(&uri, false).unwrap();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);

        let session = ClaimSession::new(&offer, &device, "Pixel de teste", "android").unwrap();
        let sig = b64::encode(&keel.sign(&session.transcript));
        let reply = format!(r#"{{"request":"r-1","sas":"{}","keel_sig":"{}"}}"#, session.sas, sig);
        assert_eq!(session.verify_response(reply.as_bytes()).unwrap().request_id, "r-1");

        // A reply signed for a different transcript (another nonce) must fail closed.
        mock.answer(200, &reply);
        assert_eq!(client.claim(&offer, &device, "Pixel de teste", "android").unwrap_err(), Error::KeelSignature);
        let claim = mock.sent.borrow()[0].clone();
        assert_eq!(claim.url, "https://example.test/keel/api/vigil/pair/claim");
        assert!(!claim.headers.iter().any(|(k, _)| k.starts_with("X-Vigil")));

        // Keel's error bodies surface as clean messages.
        mock.answer(410, r#"{"detail":"Código expirado ou já usado.\u0007"}"#);
        assert_eq!(
            client.claim(&offer, &device, "Pixel de teste", "android").unwrap_err(),
            Error::Http { status: 410, detail: "Código expirado ou já usado.".into() }
        );

        mock.answer(200, r#"{"state":"pending"}"#);
        assert_eq!(client.pair_status(&offer.url, &device, "r-1").unwrap(), PairState::Pending);
        let status = mock.sent.borrow()[2].clone();
        assert_eq!(header(&status, "X-Vigil-Device"), device.public_b64());
        let msg = message("POST", "/keel/api/vigil/pair/status", header(&status, "X-Vigil-Time").parse().unwrap(), header(&status, "X-Vigil-Nonce"), &status.body).unwrap();
        KeelKey::from_bytes(&device.public_bytes()).unwrap().verify(msg.as_bytes(), &b64::decode(header(&status, "X-Vigil-Signature")).unwrap()).unwrap();

        mock.answer(200, r#"{"state":"approved","device":"vd_9","role":"operator","server":{"id":"ks_1","name":"web\u0001-01","url":"https://other.test"}}"#);
        let state = client.pair_status(&offer.url, &device, "r-1").unwrap();
        let b = KeelClient::<&Mock>::binding_from(&offer.url, &offer.keel_key, &state).unwrap();
        assert_eq!(b.url, "https://example.test/keel");
        assert_eq!(b.server.name, "web-01");
        assert_eq!(b.role, Role::Operator);
    }

    #[test]
    fn api_calls_are_signed_with_device_id() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        mock.answer(200, r#"{"server":{"name":"demo-web-01"},"metrics":{"cpu":10}}"#);
        let s = client.summary(&binding(Role::Operator, &keel), &device).unwrap();
        assert_eq!(s.server.name, "demo-web-01");
        let r = mock.sent.borrow()[0].clone();
        assert_eq!(r.method, "GET");
        assert_eq!(r.url, "https://example.test/keel/api/vigil/v1/summary");
        assert_eq!(header(&r, "X-Vigil-Device"), "vd_0123456789abcdef0123");
        assert!(r.body.is_empty());
    }

    #[test]
    fn nonces_are_unique_across_requests() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        for _ in 0..20 {
            mock.answer(200, "{}");
            client.summary(&binding(Role::Operator, &keel), &device).unwrap();
        }
        let sent = mock.sent.borrow();
        let mut nonces: Vec<&str> = sent.iter().map(|r| header(r, "X-Vigil-Nonce")).collect();
        nonces.sort_unstable();
        nonces.dedup();
        assert_eq!(nonces.len(), 20);
    }

    #[test]
    fn admin_only_calls_fail_closed_for_operators() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        let op = binding(Role::Operator, &keel);
        assert_eq!(client.tunnel_start(&op, &device, 15).unwrap_err(), Error::Forbidden);
        assert_eq!(client.tunnel_close(&op, &device).unwrap_err(), Error::Forbidden);
        assert_eq!(client.delegate(&op, &device, &keel.public_b64(), "PC", "windows").unwrap_err(), Error::Forbidden);
        assert!(mock.sent.borrow().is_empty());
        let admin = binding(Role::Admin, &keel);
        assert_eq!(client.tunnel_start(&admin, &device, 4).unwrap_err(), Error::InvalidInput("minutes"));
        assert_eq!(client.tunnel_start(&admin, &device, 121).unwrap_err(), Error::InvalidInput("minutes"));
    }

    #[test]
    fn tunnel_start_and_poll() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        let admin = binding(Role::Admin, &keel);
        mock.answer(200, r#"{"state":"starting","job":"j1"}"#);
        assert_eq!(client.tunnel_start(&admin, &device, TUNNEL_DEFAULT_MINUTES).unwrap(), TunnelState::Starting);
        assert_eq!(mock.sent.borrow()[0].body, br#"{"minutes":15}"#.to_vec());
        mock.answer(200, r#"{"state":"open","url":"https://a-b.trycloudflare.com","expires":1765139900.5}"#);
        assert!(matches!(client.tunnel_state(&admin, &device).unwrap(), TunnelState::Open { .. }));
        mock.answer(200, r#"{"state":"open","url":"http://a-b.trycloudflare.com","expires":1}"#);
        assert!(client.tunnel_state(&admin, &device).is_err());
    }

    #[test]
    fn dashboard_link_opens_only_on_the_open_tunnel() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        let b = binding(Role::Operator, &keel);
        const TUNNEL: &str = r#"{"state":"open","url":"https://a-b.trycloudflare.com/","expires":2}"#;

        // Tunnel closed: refused before any one-time link is minted.
        mock.answer(200, r#"{"state":"closed"}"#);
        assert_eq!(client.dashboard(&b, &device).unwrap_err(), Error::TunnelClosed);
        assert_eq!(mock.sent.borrow().len(), 1);
        mock.answer(200, r#"{"state":"starting"}"#);
        assert_eq!(client.dashboard(&b, &device).unwrap_err(), Error::TunnelClosed);

        // Open tunnel: the link is always on the tunnel, even when Keel names the panel (private IP).
        mock.answer(200, TUNNEL);
        mock.answer(200, &format!(r#"{{"path":"{OPEN}","url":"https://example.test/keel{OPEN}","expires":1}}"#));
        assert_eq!(client.dashboard(&b, &device).unwrap().url, format!("https://a-b.trycloudflare.com{OPEN}"));

        mock.answer(200, TUNNEL);
        mock.answer(200, &format!(r#"{{"path":"{OPEN}","url":null,"expires":1}}"#));
        assert_eq!(client.dashboard(&b, &device).unwrap().url, format!("https://a-b.trycloudflare.com{OPEN}"));

        mock.answer(200, TUNNEL);
        mock.answer(200, &format!(r#"{{"path":"{OPEN}","url":"https://a-b.trycloudflare.com{OPEN}","expires":1}}"#));
        assert_eq!(client.dashboard(&b, &device).unwrap().url, format!("https://a-b.trycloudflare.com{OPEN}"));

        mock.answer(200, TUNNEL);
        mock.answer(200, &format!(r#"{{"path":"{OPEN}","url":"https://evil.test{OPEN}","expires":1}}"#));
        assert!(client.dashboard(&b, &device).is_err());

        mock.answer(200, TUNNEL);
        mock.answer(200, r#"{"path":"/elsewhere/abcdefghijklmnopqrstuvwxyz","url":null,"expires":1}"#);
        assert!(client.dashboard(&b, &device).is_err());
    }

    #[test]
    fn delegation_body_and_checks() {
        let (keel, device) = keys();
        let desktop = DeviceKey::from_seed(&[3u8; 32]).unwrap();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        let admin = binding(Role::Admin, &keel);
        let grant = crate::handoff::delegation_digest(&desktop.public_bytes(), "vd_desk", "ks_1", "https://example.test/keel");
        let answer = |sig: &str| {
            format!(
                r#"{{"device":"vd_desk","role":"operator","server":{{"id":"ks_1","name":"web","url":"https://example.test/keel"}},"keel_key":"{}","keel_sig":"{}"}}"#,
                keel.public_b64(),
                sig
            )
        };
        // Unsigned, or signed by another key: the phone refuses to hand it to the desktop.
        mock.answer(200, r#"{"device":"vd_desk","role":"operator"}"#);
        assert_eq!(client.delegate(&admin, &device, &desktop.public_b64(), "PC do estudio", "windows").unwrap_err(), Error::KeelSignature);
        mock.answer(200, &answer(&b64::encode(&device.sign(&grant))));
        assert_eq!(client.delegate(&admin, &device, &desktop.public_b64(), "PC do estudio", "windows").unwrap_err(), Error::KeelSignature);
        mock.sent.borrow_mut().clear();
        mock.answer(200, &answer(&b64::encode(&keel.sign(&grant))));
        let out = client.delegate(&admin, &device, &desktop.public_b64(), "PC do estudio", "windows").unwrap();
        assert_eq!(out.device, "vd_desk");
        assert_eq!(out.server.unwrap().id, "ks_1");
        let body: Value = serde_json::from_slice(&mock.sent.borrow()[0].body).unwrap();
        assert_eq!(body["device_key"], desktop.public_b64());
        assert_eq!(body["platform"], "windows");
        assert!(client.delegate(&admin, &device, &device.public_b64(), "x", "windows").is_err());
        assert!(client.delegate(&admin, &device, &desktop.public_b64(), "x", "android").is_err());
    }

    #[test]
    fn http_errors_and_bad_bindings() {
        let (keel, device) = keys();
        let mock = Mock::default();
        let client = KeelClient::new(&mock, false);
        mock.answer(403, r#"{"detail":"Este dispositivo tem acesso de operador"}"#);
        assert_eq!(client.summary(&binding(Role::Operator, &keel), &device).unwrap_err(), Error::Forbidden);
        mock.answer(500, "not json");
        assert!(matches!(client.alerts(&binding(Role::Operator, &keel), &device).unwrap_err(), Error::Http { status: 500, .. }));
        let mut bad = binding(Role::Operator, &keel);
        bad.url = "http://example.test".into();
        assert!(client.summary(&bad, &device).is_err());
        let mut private = binding(Role::Operator, &keel);
        private.url = "http://192.168.1.20:8095".into();
        mock.answer(200, "{}");
        assert!(client.summary(&private, &device).is_ok());
        let mut bad = binding(Role::Operator, &keel);
        bad.device_id = "vd\n1".into();
        assert!(client.summary(&bad, &device).is_err());
    }
}
