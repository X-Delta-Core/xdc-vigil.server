// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:45ca499f02c02cf7 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Client for the optional Vigil account in xdc-api (docs/account.md).
//!
//! The account syncs the server list (encrypted, see `vault`) and carries desktop hand-offs. It never grants
//! access to a server: nothing here touches Keel keys or Keel device ids.
//!
//! Every request after sign-in is signed by this device's account key with the label
//! `XDC-VIGIL-ACCOUNT-v1` (same format as Keel requests, different label). There are no bearer tokens.

use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use url::Url;
use zeroize::Zeroizing;

use crate::b64;
use crate::client::{HttpRequest, HttpResponse, Transport, MAX_RESPONSE_BYTES};
use crate::error::{Error, Result};
use crate::keys::{DeviceKey, KeelKey};
use crate::link::{self, Side};
use crate::nonce::NonceGuard;
use crate::pairing::check_device_name;
use crate::signing::sign_labeled;
use crate::time::{parse_http_date, Clock};
use crate::vault::{self, parse_box_key, BoxKey, Vault, VaultDevice, VaultKey, VaultServer, WrapRecord};

pub const ACCOUNT_LABEL: &str = "XDC-VIGIL-ACCOUNT-v1";
pub const API_PREFIX: &str = "/api/vigil";
pub const DEFAULT_BASE: &str = "https://api.xdeltacore.com";
/// `google` signs in through the system browser; `xdc` is the X Delta Core account (e-mail and password).
pub const PROVIDERS: [&str; 2] = ["google", "xdc"];
/// Providers that use the browser flow (`/auth/{p}/start`).
pub const BROWSER_PROVIDERS: [&str; 1] = ["google"];
pub const PLATFORMS: [&str; 5] = ["android", "ios", "windows", "macos", "linux"];
pub const LOOPBACK_PATH: &str = "/vigil-account";
pub const APP_RETURN: &str = "vigil://account";
pub const MAX_MAILBOX_BYTES: usize = 64 * 1024;
const MAX_ACCOUNT_REQUEST_BYTES: usize = 256 * 1024;
const PUT_RETRIES: usize = 3;

// ---- Sign-in helpers -------------------------------------------------------------------------------

/// App-level PKCE pair (RFC 7636, S256). The verifier stays in memory until the exchange.
#[derive(Clone, PartialEq, Eq)]
pub struct Pkce {
    pub verifier: String,
    pub challenge: String,
}

impl std::fmt::Debug for Pkce {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Pkce").field("challenge", &self.challenge).finish_non_exhaustive()
    }
}

impl Pkce {
    pub fn new() -> Result<Self> {
        let mut bytes = [0u8; 32];
        rand_core::RngCore::try_fill_bytes(&mut rand_core::OsRng, &mut bytes).map_err(|_| Error::Random)?;
        let verifier = b64::encode(&bytes);
        Ok(Self { challenge: Self::challenge_of(&verifier), verifier })
    }

    pub fn challenge_of(verifier: &str) -> String {
        use sha2::{Digest, Sha256};
        b64::encode(&Sha256::digest(verifier.as_bytes()))
    }
}

/// The account server address: https, or plain http to this machine only when `allow_loopback_http`.
pub fn check_base(text: &str, allow_loopback_http: bool) -> Result<String> {
    let url = Url::parse(text).map_err(|_| Error::InsecureUrl)?;
    let host = url.host_str().ok_or(Error::InsecureUrl)?;
    let ok = match url.scheme() {
        "https" => true,
        "http" => allow_loopback_http && matches!(host, "127.0.0.1" | "localhost" | "[::1]"),
        _ => false,
    };
    if !ok || url.query().is_some() || url.fragment().is_some() || !url.username().is_empty() || url.password().is_some() {
        return Err(Error::InsecureUrl);
    }
    Ok(url.as_str().trim_end_matches('/').to_owned())
}

/// Where xdc-api may send the browser back to: this app's loopback listener (RFC 8252 section 7.3) or `vigil://account`.
pub fn check_return_url(text: &str) -> Result<()> {
    if text == APP_RETURN {
        return Ok(());
    }
    let url = Url::parse(text).map_err(|_| Error::InvalidInput("return"))?;
    let port = url.port().unwrap_or(0);
    if url.scheme() == "http" && url.host_str() == Some("127.0.0.1") && port >= 1024 && url.path() == LOOPBACK_PATH && url.query().is_none() && url.fragment().is_none() {
        Ok(())
    } else {
        Err(Error::InvalidInput("return"))
    }
}

/// The URL to open in the system browser.
pub fn sign_in_url(base: &str, provider: &str, challenge: &str, return_url: &str, allow_loopback_http: bool) -> Result<String> {
    let base = check_base(base, allow_loopback_http)?;
    if !BROWSER_PROVIDERS.contains(&provider) {
        return Err(Error::InvalidInput("provider"));
    }
    if challenge.len() != 43 || b64::decode_exact::<32>(challenge).is_err() {
        return Err(Error::InvalidInput("challenge"));
    }
    check_return_url(return_url)?;
    let mut url = Url::parse(&format!("{base}{API_PREFIX}/auth/{provider}/start")).map_err(|_| Error::InvalidInput("url"))?;
    url.query_pairs_mut().append_pair("challenge", challenge).append_pair("return", return_url);
    Ok(url.into())
}

/// Reads the one-time code from the URL the browser came back to. Any `error`, or a malformed code, fails.
pub fn parse_callback(received: &str) -> Result<String> {
    let url = Url::parse(received).map_err(|_| Error::BadResponse("callback"))?;
    let mut code = None;
    for (k, v) in url.query_pairs() {
        match k.as_ref() {
            "code" if code.is_none() => code = Some(v.into_owned()),
            "error" => return Err(Error::BadResponse("sign-in refused")),
            _ => {}
        }
    }
    let code = code.ok_or(Error::BadResponse("callback"))?;
    if code.len() == 64 && code.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()) {
        Ok(code)
    } else {
        Err(Error::BadResponse("callback"))
    }
}

fn check_platform(platform: &str) -> Result<()> {
    if PLATFORMS.contains(&platform) { Ok(()) } else { Err(Error::InvalidInput("platform")) }
}

fn check_account_id(id: &str, prefix: &str) -> Result<()> {
    let ok = id.len() == prefix.len() + 24 && id.starts_with(prefix) && id[prefix.len()..].bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    if ok { Ok(()) } else { Err(Error::BadResponse("identifier")) }
}

pub fn check_device_id(id: &str) -> Result<()> {
    check_account_id(id, "ad_")
}

pub fn check_link_id(id: &str) -> Result<()> {
    check_account_id(id, "al_")
}

fn check_uuid(id: &str) -> Result<()> {
    let ok = id.len() == 36 && id.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_hexdigit() });
    if ok { Ok(()) } else { Err(Error::BadResponse("account")) }
}

// ---- Wire types ------------------------------------------------------------------------------------

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct VaultVersion {
    pub version: u64,
    pub epoch: u32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Exchanged {
    pub account: String,
    pub device: String,
    /// `trusted` or `pending`.
    pub state: String,
    pub vault: VaultVersion,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AccountDevice {
    pub id: String,
    pub name: String,
    pub platform: String,
    pub state: String,
    pub sign_key: String,
    pub box_key: String,
    #[serde(default)]
    pub created: i64,
    #[serde(default)]
    pub last_seen: Option<i64>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DeviceState {
    pub id: String,
    pub state: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AccountVault {
    pub version: u64,
    pub epoch: u32,
    #[serde(default)]
    pub updated: Option<i64>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AccountInfo {
    pub account: String,
    pub device: DeviceState,
    pub devices: Vec<AccountDevice>,
    pub vault: AccountVault,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct RemoteVault {
    pub version: u64,
    pub epoch: u32,
    #[serde(default)]
    pub blob: Option<String>,
    #[serde(default)]
    pub wrap: Option<WrapRecord>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct LinkPeer {
    pub id: String,
    pub name: String,
    pub platform: String,
    pub sign_key: String,
    pub box_key: String,
}

impl LinkPeer {
    fn side(&self) -> Result<Side> {
        Ok(Side { sign_key: KeelKey::from_b64(&self.sign_key)?.to_bytes(), box_key: parse_box_key(&self.box_key)? })
    }
}

/// `GET /link`: the pending device's own request.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct OwnLink {
    pub link: String,
    pub state: String,
    #[serde(default)]
    pub approver: Option<LinkPeer>,
    #[serde(default)]
    pub rand: Option<String>,
}

/// `GET /links` and `GET /links/{id}`: a request seen by a trusted device.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct LinkRequest {
    pub link: String,
    pub device: LinkPeer,
    pub commit: String,
    pub state: String,
    #[serde(default)]
    pub created: i64,
    #[serde(default)]
    pub expires: i64,
    #[serde(default)]
    pub reveal: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct MailMessage {
    pub id: String,
    pub from: String,
    #[serde(default)]
    pub created: i64,
    pub body: String,
}

/// This device inside the account. The keys come unsealed from the platform keystore for one call.
#[derive(Debug)]
pub struct Creds {
    pub account: String,
    pub device: String,
    pub sign: DeviceKey,
    pub boxk: BoxKey,
}

impl Creds {
    fn own_side(&self) -> Side {
        Side { sign_key: self.sign.public_bytes(), box_key: self.boxk.public_bytes() }
    }

    fn sign_public(&self) -> Result<KeelKey> {
        KeelKey::from_bytes(&self.sign.public_bytes())
    }
}

/// The decrypted vault on a trusted device.
#[derive(Debug)]
pub struct VaultState {
    pub key: VaultKey,
    pub vault: Vault,
    pub version: u64,
    pub epoch: u32,
}

/// Progress of the new device while it waits for approval.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LinkProgress {
    /// `waiting`, `answered`, `revealed`, `approved`, `rejected` or `expired`.
    pub state: String,
    pub sas: Option<String>,
    pub approver: Option<LinkPeer>,
}

fn error_code(body: &[u8]) -> String {
    let code = serde_json::from_slice::<Value>(body).ok().and_then(|v| v.get("error").and_then(Value::as_str).map(str::to_owned)).unwrap_or_default();
    let clean: String = code.chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_').take(64).collect();
    if clean.is_empty() { "request_failed".to_owned() } else { clean }
}

/// True when the error is xdc-api's answer with this status.
pub fn is_status(e: &Error, wanted: u16) -> bool {
    matches!(e, Error::Http { status, .. } if *status == wanted)
}

fn parse<T: for<'de> Deserialize<'de>>(body: &[u8]) -> Result<T> {
    serde_json::from_slice(body).map_err(|_| Error::BadResponse("account response"))
}

// ---- Client ----------------------------------------------------------------------------------------

#[derive(Debug)]
pub struct AccountClient<T: Transport> {
    transport: T,
    base: String,
    clock: Clock,
    nonces: NonceGuard,
}

enum Signer<'a> {
    /// Before the device exists: `X-Vigil-Device` is the account public key.
    NewKey(&'a DeviceKey),
    Device(&'a Creds),
}

impl<T: Transport> AccountClient<T> {
    pub fn new(transport: T, base: &str, allow_loopback_http: bool) -> Result<Self> {
        Ok(Self { transport, base: check_base(base, allow_loopback_http)?, clock: Clock::default(), nonces: NonceGuard::default() })
    }

    pub fn base(&self) -> &str {
        &self.base
    }

    fn send(&self, request: HttpRequest) -> Result<HttpResponse> {
        let response = self.transport.send(request)?;
        if response.body.len() > MAX_RESPONSE_BYTES {
            return Err(Error::BadResponse("too large"));
        }
        if let Some(t) = response.date.as_deref().and_then(parse_http_date) {
            self.clock.observe_server_time(t);
        }
        Ok(response)
    }

    fn check(response: HttpResponse) -> Result<Vec<u8>> {
        match response.status {
            200..=299 => Ok(response.body),
            status => Err(Error::Http { status, detail: error_code(&response.body) }),
        }
    }

    /// Public, unsigned GET.
    pub fn providers(&self) -> Result<Vec<String>> {
        let response = self.send(HttpRequest { method: "GET", url: format!("{}{API_PREFIX}/auth/providers", self.base), headers: vec![("Accept".into(), "application/json".into())], body: Vec::new() })?;
        let v: Value = parse(&Self::check(response)?)?;
        Ok(v.get("providers")
            .and_then(Value::as_array)
            .map(|a| a.iter().filter_map(Value::as_str).filter(|p| PROVIDERS.contains(p)).map(str::to_owned).collect())
            .unwrap_or_default())
    }

    fn call(&self, signer: Signer<'_>, method: &'static str, suffix: &str, body: Vec<u8>, content_type: &str) -> Result<Vec<u8>> {
        if body.len() > MAX_ACCOUNT_REQUEST_BYTES {
            return Err(Error::InvalidInput("body too large"));
        }
        let url = Url::parse(&format!("{}{API_PREFIX}{suffix}", self.base)).map_err(|_| Error::InvalidInput("url"))?;
        let mut path = url.path().to_owned();
        if let Some(q) = url.query() {
            path.push('?');
            path.push_str(q);
        }
        let (key, header) = match &signer {
            Signer::NewKey(k) => (*k, k.public_b64()),
            Signer::Device(c) => (&c.sign, c.device.clone()),
        };
        let mut attempt = 0;
        loop {
            let offset = self.clock.offset();
            let nonce = self.nonces.next()?;
            let signed = sign_labeled(ACCOUNT_LABEL, key, &header, method, &path, self.clock.now(), &nonce, &body)?;
            let mut headers: Vec<(String, String)> = signed.as_pairs().iter().map(|(k, v)| ((*k).to_owned(), (*v).to_owned())).collect();
            headers.push(("Accept".into(), "application/json".into()));
            if !body.is_empty() {
                headers.push(("Content-Type".into(), content_type.to_owned()));
            }
            let response = self.send(HttpRequest { method, url: url.to_string(), headers, body: body.clone() })?;
            if response.status == 401 && attempt == 0 && self.clock.offset() != offset {
                attempt += 1;
                continue;
            }
            return Self::check(response);
        }
    }

    fn json(&self, c: &Creds, method: &'static str, suffix: &str, body: Option<Value>) -> Result<Vec<u8>> {
        let bytes = match body {
            Some(v) => serde_json::to_vec(&v).map_err(|_| Error::InvalidInput("body"))?,
            None => Vec::new(),
        };
        self.call(Signer::Device(c), method, suffix, bytes, "application/json")
    }

    // ---- Raw endpoints ---------------------------------------------------------------------------

    /// `POST /auth/exchange`: registers this device's account and box keys. Signed with the new account key.
    pub fn exchange(&self, code: &str, verifier: &str, sign: &DeviceKey, boxk: &BoxKey, name: &str, platform: &str) -> Result<Exchanged> {
        check_device_name(name)?;
        check_platform(platform)?;
        let body = json!({"code": code, "verifier": verifier, "sign_key": sign.public_b64(), "box_key": boxk.public_b64(), "name": name, "platform": platform});
        self.register(sign, "/auth/exchange", &body)
    }

    /// `POST /auth/password`: signs in with the X Delta Core account (e-mail, password and, when the account
    /// has two-step verification, the 6-digit code) and registers this device's keys. Signed with the new key.
    /// The password goes only to xdc-api over TLS; it is never stored.
    #[allow(clippy::too_many_arguments)]
    pub fn exchange_password(&self, email: &str, password: &str, totp: Option<&str>, sign: &DeviceKey, boxk: &BoxKey, name: &str, platform: &str) -> Result<Exchanged> {
        check_device_name(name)?;
        check_platform(platform)?;
        let email = email.trim();
        if email.is_empty() || email.len() > 254 || !email.contains('@') || password.is_empty() || password.len() > 1024 {
            return Err(Error::InvalidInput("credentials"));
        }
        let mut body = json!({"email": email, "password": password, "sign_key": sign.public_b64(), "box_key": boxk.public_b64(), "name": name, "platform": platform});
        if let Some(code) = totp.map(str::trim).filter(|c| !c.is_empty()) {
            if code.len() > 32 {
                return Err(Error::InvalidInput("totp"));
            }
            body["totp"] = json!(code);
        }
        self.register(sign, "/auth/password", &body)
    }

    fn register(&self, sign: &DeviceKey, path: &str, body: &Value) -> Result<Exchanged> {
        let bytes = Zeroizing::new(serde_json::to_vec(body).map_err(|_| Error::InvalidInput("body"))?);
        let out: Exchanged = parse(&self.call(Signer::NewKey(sign), "POST", path, bytes.to_vec(), "application/json")?)?;
        check_uuid(&out.account)?;
        check_device_id(&out.device)?;
        if !matches!(out.state.as_str(), "trusted" | "pending") {
            return Err(Error::BadResponse("state"));
        }
        Ok(out)
    }

    pub fn account(&self, c: &Creds) -> Result<AccountInfo> {
        let info: AccountInfo = parse(&self.json(c, "GET", "/account", None)?)?;
        if info.account != c.account || info.device.id != c.device {
            return Err(Error::BadResponse("account"));
        }
        Ok(info)
    }

    /// Recovery: a new, empty vault. Every other device leaves the account.
    pub fn reset(&self, c: &Creds) -> Result<VaultVersion> {
        let v: Value = parse(&self.json(c, "POST", "/account/reset", Some(json!({"confirm": "reset"})))?)?;
        serde_json::from_value(v.get("vault").cloned().unwrap_or(v)).map_err(|_| Error::BadResponse("reset"))
    }

    pub fn delete_account(&self, c: &Creds) -> Result<()> {
        self.json(c, "DELETE", "/account", None).map(|_| ())
    }

    /// This device leaves the account (sign out).
    pub fn leave(&self, c: &Creds) -> Result<()> {
        self.json(c, "DELETE", "/devices/self", None).map(|_| ())
    }

    pub fn vault(&self, c: &Creds) -> Result<RemoteVault> {
        parse(&self.json(c, "GET", "/vault", None)?)
    }

    pub fn put_vault(&self, c: &Creds, version: u64, epoch: u32, blob: &[u8], wraps: Option<Vec<WrapRecord>>) -> Result<()> {
        let mut body = json!({"version": version, "epoch": epoch, "blob": b64::encode(blob)});
        if let Some(w) = wraps {
            body["wraps"] = serde_json::to_value(w).map_err(|_| Error::InvalidInput("wraps"))?;
        }
        self.json(c, "PUT", "/vault", Some(body)).map(|_| ())
    }

    pub fn link_start(&self, c: &Creds, commitment: &[u8; 32]) -> Result<String> {
        let v: Value = parse(&self.json(c, "POST", "/link", Some(json!({"commit": b64::encode(commitment)})))?)?;
        let id = v.get("link").and_then(Value::as_str).ok_or(Error::BadResponse("link"))?.to_owned();
        check_link_id(&id)?;
        Ok(id)
    }

    pub fn own_link(&self, c: &Creds) -> Result<OwnLink> {
        parse(&self.json(c, "GET", "/link", None)?)
    }

    pub fn link_reveal(&self, c: &Creds, r_new: &[u8; 16]) -> Result<()> {
        self.json(c, "POST", "/link/reveal", Some(json!({"reveal": b64::encode(r_new)}))).map(|_| ())
    }

    pub fn links(&self, c: &Creds) -> Result<Vec<LinkRequest>> {
        let v: Value = parse(&self.json(c, "GET", "/links", None)?)?;
        serde_json::from_value(v.get("links").cloned().unwrap_or(Value::Array(vec![]))).map_err(|_| Error::BadResponse("links"))
    }

    pub fn link_answer(&self, c: &Creds, link: &str, r_old: &[u8; 16]) -> Result<()> {
        check_link_id(link)?;
        self.json(c, "POST", &format!("/links/{link}/answer"), Some(json!({"rand": b64::encode(r_old)}))).map(|_| ())
    }

    pub fn link_view(&self, c: &Creds, link: &str) -> Result<LinkRequest> {
        check_link_id(link)?;
        parse(&self.json(c, "GET", &format!("/links/{link}"), None)?)
    }

    pub fn link_reject(&self, c: &Creds, link: &str) -> Result<()> {
        check_link_id(link)?;
        self.json(c, "POST", &format!("/links/{link}/reject"), None).map(|_| ())
    }

    pub fn mailbox_post(&self, c: &Creds, recipient: &str, data: &[u8]) -> Result<()> {
        check_device_id(recipient)?;
        if data.is_empty() || data.len() > MAX_MAILBOX_BYTES {
            return Err(Error::InvalidInput("mailbox size"));
        }
        self.call(Signer::Device(c), "POST", &format!("/mailbox/{recipient}"), data.to_vec(), "application/octet-stream").map(|_| ())
    }

    /// Fetches and deletes this device's waiting messages.
    pub fn mailbox_fetch(&self, c: &Creds) -> Result<Vec<MailMessage>> {
        let v: Value = parse(&self.json(c, "GET", "/mailbox", None)?)?;
        let list: Vec<MailMessage> = serde_json::from_value(v.get("messages").cloned().unwrap_or(Value::Array(vec![]))).map_err(|_| Error::BadResponse("mailbox"))?;
        Ok(list.into_iter().filter(|m| b64::decode(&m.body).map(|b| b.len() <= MAX_MAILBOX_BYTES).unwrap_or(false)).collect())
    }

    // ---- Vault flows -----------------------------------------------------------------------------

    fn seal_state(c: &Creds, key: &VaultKey, vault: &Vault, epoch: u32, version: u64) -> Result<Vec<u8>> {
        vault::seal(key, &c.account, epoch, version, &vault.to_bytes()?)
    }

    /// First trusted device: a new vault key and a vault listing this device and its servers.
    pub fn create_vault(&self, c: &Creds, current: VaultVersion, own: VaultDevice, servers: &[VaultServer]) -> Result<VaultState> {
        let key = VaultKey::generate()?;
        let mut v = Vault::default();
        v.upsert_device(own);
        v.set_device_servers(&c.device, servers);
        let version = current.version + 1;
        let blob = Self::seal_state(c, &key, &v, current.epoch, version)?;
        let wrap = WrapRecord::make(&key, &c.account, current.epoch, &c.device, &c.boxk.public_bytes(), &c.device, &c.sign)?;
        self.put_vault(c, version, current.epoch, &blob, Some(vec![wrap]))?;
        Ok(VaultState { key, vault: v, version, epoch: current.epoch })
    }

    /// Reads and decrypts the vault. `known` is what this device last accepted (its key, device list and
    /// highest version); `approver` is the device it compared codes with when it joined.
    /// Returns `Ok(None)` when the account has no vault yet.
    pub fn pull(&self, c: &Creds, known: Option<&VaultState>, approver: Option<&LinkPeer>) -> Result<(RemoteVault, Option<VaultState>)> {
        let remote = self.vault(c)?;
        let Some(blob_text) = remote.blob.clone() else { return Ok((remote, None)) };
        if let Some(k) = known {
            if remote.version < k.version || remote.epoch < k.epoch {
                return Err(Error::BadResponse("vault rollback"));
            }
        }
        let key = match known {
            Some(k) if k.epoch == remote.epoch => VaultKey::from_bytes(&k.key.bytes_for_sealing()[..])?,
            _ => {
                let wrap = remote.wrap.as_ref().ok_or(Error::BadResponse("no wrap for this device"))?;
                let signer = if wrap.by == c.device {
                    c.sign_public()?
                } else if let Some(a) = approver.filter(|a| a.id == wrap.by) {
                    KeelKey::from_b64(&a.sign_key)?
                } else {
                    known.ok_or(Error::KeelSignature)?.vault.sign_key_of(&wrap.by)?
                };
                wrap.open(&c.device, &c.boxk, &c.account, remote.epoch, &signer)?
            }
        };
        let blob = b64::decode(&blob_text).map_err(|_| Error::BadResponse("vault"))?;
        let plain = vault::open(&key, &c.account, remote.epoch, remote.version, &blob)?;
        let v = Vault::parse(&plain)?;
        let (version, epoch) = (remote.version, remote.epoch);
        Ok((remote, Some(VaultState { key, vault: v, version, epoch })))
    }

    /// Brings the vault up to date with this device: its own entry and the servers it holds a Keel pairing for.
    /// Creates the vault when there is none. Retries on a version conflict.
    pub fn sync(&self, c: &Creds, known: Option<VaultState>, approver: Option<&LinkPeer>, own: VaultDevice, servers: &[VaultServer]) -> Result<VaultState> {
        let mut known = known;
        for _ in 0..PUT_RETRIES {
            let (remote, state) = self.pull(c, known.as_ref(), approver)?;
            let Some(mut st) = state else {
                match self.create_vault(c, VaultVersion { version: remote.version, epoch: remote.epoch }, own.clone(), servers) {
                    Err(e) if is_status(&e, 409) => continue,
                    other => return other,
                }
            };
            let mut changed = st.vault.device(&c.device) != Some(&own);
            if changed {
                st.vault.upsert_device(own.clone());
            }
            changed |= st.vault.set_device_servers(&c.device, servers);
            if !changed {
                return Ok(st);
            }
            let version = st.version + 1;
            let blob = Self::seal_state(c, &st.key, &st.vault, st.epoch, version)?;
            match self.put_vault(c, version, st.epoch, &blob, None) {
                Ok(()) => return Ok(VaultState { version, ..st }),
                Err(e) if is_status(&e, 409) => known = Some(st),
                Err(e) => return Err(e),
            }
        }
        Err(Error::Http { status: 409, detail: "version_conflict".into() })
    }

    // ---- Adding a device -------------------------------------------------------------------------

    /// New device: polls its request, reveals `r_new` once the approver answered, and returns the code to show.
    pub fn link_progress(&self, c: &Creds, r_new: &[u8; 16]) -> Result<LinkProgress> {
        let own = self.own_link(c)?;
        let mut state = own.state.clone();
        let (Some(approver), Some(rand)) = (own.approver.clone(), own.rand.clone()) else {
            return Ok(LinkProgress { state, sas: None, approver: None });
        };
        check_device_id(&approver.id)?;
        let r_old = b64::decode_exact::<16>(&rand).map_err(|_| Error::BadResponse("rand"))?;
        if state == "answered" {
            self.link_reveal(c, r_new)?;
            state = "revealed".into();
        }
        let code = link::sas(&c.account, &own.link, &c.own_side(), &approver.side()?, r_new, &r_old)?;
        Ok(LinkProgress { state, sas: Some(code), approver: Some(approver) })
    }

    /// Trusted device: the code for a request it answered, once the new device revealed. Checks the reveal first.
    pub fn link_code(&self, c: &Creds, link: &str, r_old: &[u8; 16]) -> Result<(LinkRequest, Option<String>)> {
        let req = self.link_view(c, link)?;
        if req.link != link {
            return Err(Error::BadResponse("link"));
        }
        let Some(reveal) = req.reveal.as_deref() else { return Ok((req, None)) };
        let r_new = b64::decode_exact::<16>(reveal).map_err(|_| Error::BadResponse("reveal"))?;
        let commitment = b64::decode_exact::<32>(&req.commit).map_err(|_| Error::BadResponse("commit"))?;
        link::check_reveal(&commitment, &r_new)?;
        let code = link::sas(&c.account, link, &req.device.side()?, &c.own_side(), &r_new, r_old)?;
        Ok((req, Some(code)))
    }

    /// Trusted device, after the user saw the same code on both screens: adds the device to the vault and
    /// gives it the vault key.
    pub fn link_approve(&self, c: &Creds, st: VaultState, link: &str, r_old: &[u8; 16]) -> Result<VaultState> {
        let (req, code) = self.link_code(c, link, r_old)?;
        if code.is_none() || req.state != "revealed" {
            return Err(Error::InvalidInput("link not ready"));
        }
        check_device_id(&req.device.id)?;
        let new_box = parse_box_key(&req.device.box_key)?;
        KeelKey::from_b64(&req.device.sign_key)?;
        let mut v = st.vault.clone();
        v.upsert_device(VaultDevice {
            id: req.device.id.clone(),
            name: req.device.name.clone(),
            platform: req.device.platform.clone(),
            sign_key: req.device.sign_key.clone(),
            box_key: req.device.box_key.clone(),
            handoff_key: None,
        });
        let version = st.version + 1;
        let blob = Self::seal_state(c, &st.key, &v, st.epoch, version)?;
        let wrap = WrapRecord::make(&st.key, &c.account, st.epoch, &req.device.id, &new_box, &c.device, &c.sign)?;
        let body = json!({"vault": {"version": version, "blob": b64::encode(&blob)}, "wrap": wrap});
        self.json(c, "POST", &format!("/links/{link}/approve"), Some(body))?;
        Ok(VaultState { vault: v, version, ..st })
    }

    // ---- Revocation ------------------------------------------------------------------------------

    /// Revokes another device and rotates the vault key for the devices that remain.
    pub fn revoke(&self, c: &Creds, st: VaultState, device: &str) -> Result<VaultState> {
        check_device_id(device)?;
        if device == c.device {
            return Err(Error::InvalidInput("device"));
        }
        let info = self.account(c)?;
        let trusted: Vec<&str> = info.devices.iter().filter(|d| d.state == "trusted" && d.id != device).map(|d| d.id.as_str()).collect();
        let mut v = st.vault.clone();
        v.remove_device(device);
        // Devices that already left the account are dropped from the list too.
        for gone in v.devices.iter().filter(|d| !trusted.contains(&d.id.as_str())).map(|d| d.id.clone()).collect::<Vec<_>>() {
            if gone != c.device {
                v.remove_device(&gone);
            }
        }
        let key = VaultKey::generate()?;
        let epoch = st.epoch + 1;
        let version = st.version + 1;
        let wraps = v
            .recipients()?
            .into_iter()
            .map(|(id, bx)| WrapRecord::make(&key, &c.account, epoch, &id, &bx, &c.device, &c.sign))
            .collect::<Result<Vec<_>>>()?;
        let blob = Self::seal_state(c, &key, &v, epoch, version)?;
        let body = json!({"epoch": epoch, "vault": {"version": version, "blob": b64::encode(&blob)}, "wraps": wraps});
        self.json(c, "DELETE", &format!("/devices/{device}"), Some(body))?;
        Ok(VaultState { key, vault: v, version, epoch })
    }
}

/// The desktop's account device for a hand-off QR code: the vault device whose `handoff_key` is the QR's `k`.
pub fn mailbox_target(vault: &Vault, desktop_key_b64: &str, own_device: &str) -> Option<String> {
    vault
        .devices
        .iter()
        .find(|d| d.id != own_device && d.handoff_key.as_deref() == Some(desktop_key_b64) && matches!(d.platform.as_str(), "windows" | "macos" | "linux"))
        .map(|d| d.id.clone())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn base_and_return_rules() {
        assert_eq!(check_base("https://api.xdeltacore.com/", false).unwrap(), "https://api.xdeltacore.com");
        assert!(check_base("http://api.xdeltacore.com", false).is_err());
        assert!(check_base("http://127.0.0.1:5080", false).is_err());
        assert_eq!(check_base("http://127.0.0.1:5080", true).unwrap(), "http://127.0.0.1:5080");
        assert!(check_base("https://user:pw@api.test", false).is_err());
        check_return_url("http://127.0.0.1:49152/vigil-account").unwrap();
        check_return_url("vigil://account").unwrap();
        assert!(check_return_url("http://127.0.0.1:80/vigil-account").is_err());
        assert!(check_return_url("http://localhost:49152/vigil-account").is_err());
        assert!(check_return_url("https://evil.test/vigil-account").is_err());
        assert!(check_return_url("http://127.0.0.1:49152/other").is_err());
    }

    #[test]
    fn sign_in_url_and_callback() {
        let p = Pkce::new().unwrap();
        assert_eq!(p.challenge, Pkce::challenge_of(&p.verifier));
        let url = sign_in_url("https://api.xdeltacore.com", "google", &p.challenge, "http://127.0.0.1:50000/vigil-account", false).unwrap();
        assert!(url.starts_with("https://api.xdeltacore.com/api/vigil/auth/google/start?challenge="));
        assert!(url.ends_with("&return=http%3A%2F%2F127.0.0.1%3A50000%2Fvigil-account"));
        assert!(sign_in_url("https://api.xdeltacore.com", "github", &p.challenge, "vigil://account", false).is_err());
        // The X Delta Core account signs in with e-mail and password, not through the browser.
        assert!(sign_in_url("https://api.xdeltacore.com", "xdc", &p.challenge, "vigil://account", false).is_err());
        assert!(sign_in_url("https://api.xdeltacore.com", "apple", &p.challenge, "vigil://account", false).is_err());
        let code = "ab".repeat(32);
        assert_eq!(parse_callback(&format!("http://127.0.0.1:50000/vigil-account?code={code}")).unwrap(), code);
        assert!(parse_callback("http://127.0.0.1:50000/vigil-account?error=sign_in_failed").is_err());
        assert!(parse_callback("http://127.0.0.1:50000/vigil-account?code=ABC").is_err());
        assert!(!format!("{p:?}").contains(&p.verifier));
    }

    #[test]
    fn ids() {
        check_device_id("ad_00112233445566778899aabb").unwrap();
        assert!(check_device_id("ad_00112233445566778899AABB").is_err());
        assert!(check_device_id("al_00112233445566778899aabb").is_err());
        check_uuid("00000000-0000-4000-8000-000000000001").unwrap();
        assert!(check_uuid("00000000-0000-4000-8000-00000000000").is_err());
    }
}
