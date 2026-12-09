// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:6699cc4634b9c168 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Functions exposed to Dart. Thin wrappers: every check lives in vigil-core.
//!
//! The device seed arrives from the platform keystore for each call and is zeroized when the call returns.
//! API responses go back to Dart as JSON strings so the app shares one set of models with demo mode.

use std::sync::OnceLock;

use anyhow::{anyhow, Result};
use vigil_core::client::net::HttpsTransport;
use vigil_core::client::{KeelClient, ServerBinding};
use vigil_core::handoff::{DelegateOffer, HandoffBundle, HandoffEntry};
use vigil_core::keys::{DeviceKey, KeelKey};
use vigil_core::pairing::{PairState, Role};
use vigil_core::qr::{is_plain_http, network_kind};

/// `tailscale`, `private` or `public` for a panel URL (display only: which network to join when unreachable).
#[flutter_rust_bridge::frb(sync)]
pub fn url_network_kind(url: String) -> String {
    network_kind(&url).as_str().to_owned()
}
use vigil_core::PairOffer;
use zeroize::Zeroizing;

struct Core {
    client: KeelClient<HttpsTransport>,
    allow_loopback_http: bool,
}

static CORE: OnceLock<Core> = OnceLock::new();

fn core() -> Result<&'static Core> {
    CORE.get().ok_or_else(|| anyhow!("vigil core not initialised"))
}

fn key(seed: Vec<u8>) -> Result<DeviceKey> {
    let seed = Zeroizing::new(seed);
    Ok(DeviceKey::from_seed(&seed)?)
}

fn binding(json: &str) -> Result<ServerBinding> {
    let b: ServerBinding = serde_json::from_str(json)?;
    b.validate(core()?.allow_loopback_http)?;
    Ok(b)
}

/// Call once at start-up. `allow_loopback_http` is true only in debug builds (Keel on this machine).
pub fn init_core(allow_loopback_http: bool) -> Result<()> {
    let transport = HttpsTransport::new()?;
    let _ = CORE.set(Core { client: KeelClient::new(transport, allow_loopback_http), allow_loopback_http });
    Ok(())
}

pub struct DeviceKeyMaterial {
    pub public_key: String,
    /// 32-byte seed. Dart must hand it straight to the keystore wrapper and drop it.
    pub seed: Vec<u8>,
}

pub fn generate_device_key() -> Result<DeviceKeyMaterial> {
    let key = DeviceKey::generate()?;
    Ok(DeviceKeyMaterial { public_key: key.public_b64(), seed: key.seed_for_sealing().to_vec() })
}

pub fn device_public_key(seed: Vec<u8>) -> Result<String> {
    Ok(key(seed)?.public_b64())
}

pub struct OfferInfo {
    pub url: String,
    pub keel_key: String,
    pub fingerprint: String,
    /// True for `http://` on a private network: the app shows a warning.
    pub plain_http: bool,
}

/// Validates a scanned QR code without contacting the server.
pub fn inspect_pair_uri(uri: String) -> Result<OfferInfo> {
    let offer = PairOffer::parse(&uri, core()?.allow_loopback_http)?;
    Ok(OfferInfo {
        url: offer.url.clone(),
        keel_key: offer.keel_key.to_b64(),
        fingerprint: offer.keel_key.fingerprint(),
        plain_http: is_plain_http(&offer.url),
    })
}

pub struct ClaimResult {
    pub request_id: String,
    pub sas: String,
    pub url: String,
    pub keel_key: String,
}

/// Claims the offer. Fails unless Keel's signature verifies against the key in the QR code.
pub fn pair_claim(uri: String, seed: Vec<u8>, device_name: String, platform: String) -> Result<ClaimResult> {
    let c = core()?;
    let offer = PairOffer::parse(&uri, c.allow_loopback_http)?;
    let device = key(seed)?;
    let (_, verified) = c.client.claim(&offer, &device, &device_name, &platform)?;
    Ok(ClaimResult { request_id: verified.request_id, sas: verified.sas, url: offer.url.clone(), keel_key: offer.keel_key.to_b64() })
}

/// Contract section 1.1: a computer claims a desktop offer from the code pasted from Keel (same URI as the
/// QR code; surrounding whitespace and a trailing newline are ignored). Fails unless Keel's signature
/// verifies against the key inside the pasted code.
pub fn pair_claim_desktop(code: String, seed: Vec<u8>, device_name: String, platform: String) -> Result<ClaimResult> {
    let c = core()?;
    let offer = PairOffer::parse(code.trim(), c.allow_loopback_http)?;
    let device = key(seed)?;
    let (_, verified) = c.client.claim_desktop(&offer, &device, &device_name, &platform)?;
    Ok(ClaimResult { request_id: verified.request_id, sas: verified.sas, url: offer.url.clone(), keel_key: offer.keel_key.to_b64() })
}

/// Plain struct (not a data enum) so the generated Dart needs no code generator of its own.
pub struct PairStatus {
    /// `pending`, `rejected`, `expired` or `approved`.
    pub state: String,
    /// JSON of the `ServerBinding` to store, only when approved.
    pub binding_json: Option<String>,
}

pub fn pair_status(url: String, keel_key: String, seed: Vec<u8>, request_id: String) -> Result<PairStatus> {
    let c = core()?;
    let pinned = KeelKey::from_b64(&keel_key)?;
    let state = c.client.pair_status(&url, &key(seed)?, &request_id)?;
    let simple = |s: &str| PairStatus { state: s.to_owned(), binding_json: None };
    Ok(match state {
        PairState::Pending => simple("pending"),
        PairState::Rejected => simple("rejected"),
        PairState::Expired => simple("expired"),
        approved @ PairState::Approved { .. } => {
            let b = KeelClient::<HttpsTransport>::binding_from(&url, &pinned, &approved)?;
            PairStatus { state: "approved".into(), binding_json: Some(serde_json::to_string(&b)?) }
        }
    })
}

pub fn summary_json(binding_json: String, seed: Vec<u8>) -> Result<String> {
    let c = core()?;
    Ok(serde_json::to_string(&c.client.summary(&binding(&binding_json)?, &key(seed)?)?)?)
}

pub fn alerts_json(binding_json: String, seed: Vec<u8>) -> Result<String> {
    let c = core()?;
    Ok(serde_json::to_string(&c.client.alerts(&binding(&binding_json)?, &key(seed)?)?)?)
}

/// The one-time dashboard URL, already checked to be on the panel or its open tunnel.
pub fn dashboard_url(binding_json: String, seed: Vec<u8>) -> Result<String> {
    let c = core()?;
    Ok(c.client.dashboard(&binding(&binding_json)?, &key(seed)?)?.url)
}

/// `{"state": "open", "url", "expires"}`, `{"state": "starting"}` or `{"state": "closed"}`.
pub fn tunnel_state_json(binding_json: String, seed: Vec<u8>) -> Result<String> {
    let c = core()?;
    Ok(serde_json::to_string(&c.client.tunnel_state(&binding(&binding_json)?, &key(seed)?)?)?)
}

/// Starts the tunnel; the app then polls `tunnel_state_json` every 2 s.
pub fn tunnel_start_json(binding_json: String, seed: Vec<u8>, minutes: u32) -> Result<String> {
    let c = core()?;
    Ok(serde_json::to_string(&c.client.tunnel_start(&binding(&binding_json)?, &key(seed)?, minutes)?)?)
}

pub fn tunnel_close(binding_json: String, seed: Vec<u8>) -> Result<()> {
    let c = core()?;
    Ok(c.client.tunnel_close(&binding(&binding_json)?, &key(seed)?)?)
}

pub fn unpair_self(binding_json: String, seed: Vec<u8>) -> Result<()> {
    let c = core()?;
    Ok(c.client.unpair_self(&binding(&binding_json)?, &key(seed)?)?)
}

// ---- Desktop delegation ---------------------------------------------------------------------------

/// Desktop: builds the QR URI it shows. Keep the URI in memory only; it contains the hand-off secret.
pub fn delegate_offer_uri(seed: Vec<u8>, name: String, platform: String, host: String) -> Result<String> {
    let pk = KeelKey::from_bytes(&key(seed)?.public_bytes())?;
    Ok(DelegateOffer::new(pk, &name, &platform, &host)?.to_uri())
}

pub struct DelegateTarget {
    pub name: String,
    pub platform: String,
    pub host: String,
    pub desktop_key: String,
}

/// Phone: validates a scanned desktop QR code.
pub fn inspect_delegate_uri(uri: String) -> Result<DelegateTarget> {
    let o = DelegateOffer::parse(&uri)?;
    Ok(DelegateTarget { name: o.name.clone(), platform: o.platform.clone(), host: o.host.clone(), desktop_key: o.desktop_key.to_b64() })
}

/// Phone: registers the desktop on one server (admin binding) and returns the hand-off entry JSON
/// (the desktop's binding plus Keel's signature, already checked against this phone's pinned key).
/// The URL and pinned key always come from this phone's own binding, never from the response.
pub fn delegate_to_desktop(binding_json: String, seed: Vec<u8>, delegate_uri: String) -> Result<String> {
    let c = core()?;
    let b = binding(&binding_json)?;
    let o = DelegateOffer::parse(&delegate_uri)?;
    let out = c.client.delegate(&b, &key(seed)?, &o.desktop_key.to_b64(), &o.name, &o.platform)?;
    let mut server = b.server.clone();
    if let Some(s) = out.server.filter(|s| s.id == b.server.id) {
        server.name = s.name;
    }
    let desk = ServerBinding { url: b.url.clone(), keel_key: b.keel_key.clone(), server, device_id: out.device, role: Role::parse(&out.role)? };
    let entry = HandoffEntry { binding: desk, keel_sig: out.keel_sig.unwrap_or_default() };
    Ok(serde_json::to_string(&entry)?)
}

/// Phone: registers a computer of the same Vigil account on one server (admin binding), by the computer's
/// Keel device key from the account vault, with no QR code. Same checks as `delegate_to_desktop`.
pub fn delegate_to_key(binding_json: String, seed: Vec<u8>, desktop_key: String, name: String, platform: String) -> Result<String> {
    let c = core()?;
    let b = binding(&binding_json)?;
    let desk = KeelKey::from_b64(&desktop_key)?;
    vigil_core::pairing::check_desktop_platform(&platform)?;
    let out = c.client.delegate(&b, &key(seed)?, &desk.to_b64(), &name, &platform)?;
    let mut server = b.server.clone();
    if let Some(s) = out.server.filter(|s| s.id == b.server.id) {
        server.name = s.name;
    }
    let desk_binding = ServerBinding { url: b.url.clone(), keel_key: b.keel_key.clone(), server, device_id: out.device, role: Role::parse(&out.role)? };
    let entry = HandoffEntry { binding: desk_binding, keel_sig: out.keel_sig.unwrap_or_default() };
    Ok(serde_json::to_string(&entry)?)
}

/// Phone: seals hand-off entries for a computer of the same account (docs/account.md section 8.2),
/// to its box key from the account vault.
pub fn handoff_seal_box(desktop_key: String, box_key: String, bindings_json: Vec<String>) -> Result<Vec<u8>> {
    let desk = KeelKey::from_b64(&desktop_key)?;
    let bx = vigil_core::vault::parse_box_key(&box_key)?;
    let servers = bindings_json.iter().map(|j| serde_json::from_str(j)).collect::<std::result::Result<Vec<HandoffEntry>, _>>()?;
    Ok(vigil_core::handoff::seal_for_box(&HandoffBundle { v: 1, servers }, &desk, &bx)?)
}

/// Computer: opens a hand-off sealed to its account box key. Returns the binding JSONs to store.
pub fn handoff_open_box(seed: Vec<u8>, box_secret: Vec<u8>, data: Vec<u8>) -> Result<Vec<String>> {
    let c = core()?;
    let desk = KeelKey::from_bytes(&key(seed)?.public_bytes())?;
    let box_secret = Zeroizing::new(box_secret);
    let own = vigil_core::vault::BoxKey::from_secret(&box_secret)?;
    let bundle = vigil_core::handoff::open_from_box(&data, &desk, &own, c.allow_loopback_http)?;
    bundle.servers.iter().map(|e| Ok(serde_json::to_string(&e.binding)?)).collect()
}

/// Linked phone and computer: seals a small JSON object with the code's secret (`reply` = computer to phone).
pub fn link_message_seal(delegate_uri: String, json: String, reply: bool) -> Result<Vec<u8>> {
    Ok(DelegateOffer::parse(&delegate_uri)?.seal_message(json.as_bytes(), reply)?)
}

/// Opens a link message sealed with the code's secret; returns the JSON text.
pub fn link_message_open(delegate_uri: String, data: Vec<u8>, reply: bool) -> Result<String> {
    let plain = DelegateOffer::parse(&delegate_uri)?.open_message(&data, reply)?;
    String::from_utf8(plain).map_err(|_| anyhow::anyhow!("message is not UTF-8"))
}

/// Phone: seals the hand-off entries for the LAN hand-off.
pub fn handoff_seal(delegate_uri: String, bindings_json: Vec<String>) -> Result<Vec<u8>> {
    let o = DelegateOffer::parse(&delegate_uri)?;
    let servers = bindings_json.iter().map(|j| serde_json::from_str(j)).collect::<std::result::Result<Vec<HandoffEntry>, _>>()?;
    Ok(o.seal(&HandoffBundle { v: 1, servers })?)
}

// ---- Application updates (see vigil_core::update) -------------------------------------------------------

/// Result of a check. `available` is false when this build is already the newest signed release.
pub struct UpdateCheck {
    pub available: bool,
    pub version: String,
    pub asset_name: Option<String>,
    pub asset_size: u64,
    /// GitHub release download URL of the asset (already restricted to this repository's releases).
    pub download_url: Option<String>,
    /// App Store / TestFlight page for iOS, when the release lists one.
    pub store_url: Option<String>,
    /// Raw signed manifest and its signature, handed back unchanged to `update_verify_download`.
    pub manifest: Vec<u8>,
    pub signature: String,
}

/// True when this build pins at least one release key (otherwise every update is refused).
pub fn update_keys_pinned() -> bool {
    !vigil_core::update::trusted_keys().is_empty()
}

/// Fetches the latest release and verifies its manifest signature, app, version and platform.
pub fn update_check(current_version: String, platform: String) -> Result<UpdateCheck> {
    use vigil_core::update as up;
    let platform = up::Platform::parse(&platform)?;
    let (release, manifest, signature) = up::net::fetch_latest()?;
    let none = |version: String| UpdateCheck {
        available: false,
        version,
        asset_name: None,
        asset_size: 0,
        download_url: None,
        store_url: None,
        manifest: Vec::new(),
        signature: String::new(),
    };
    match up::evaluate(&manifest, &signature, &up::trusted_keys(), &current_version, platform)? {
        None => Ok(none(current_version)),
        Some((m, asset)) => {
            let offer = up::offer(&release, &m, asset)?;
            Ok(UpdateCheck {
                available: true,
                version: offer.version,
                asset_name: offer.asset.as_ref().map(|a| a.name.clone()),
                asset_size: offer.asset.as_ref().map(|a| a.size).unwrap_or(0),
                download_url: offer.download_url,
                store_url: offer.store_url,
                manifest,
                signature,
            })
        }
    }
}

/// Re-verifies everything (signature, newer version, platform) and the downloaded file's size and SHA-256.
/// Only after this returns Ok may the app install `path`.
pub fn update_verify_download(manifest: Vec<u8>, signature: String, current_version: String, platform: String, path: String) -> Result<String> {
    use vigil_core::update as up;
    let platform = up::Platform::parse(&platform)?;
    let asset = up::verify_download(&manifest, &signature, &up::trusted_keys(), &current_version, platform, std::path::Path::new(&path))?;
    Ok(asset.name)
}

/// Desktop: opens a hand-off received on the LAN listener. Returns the binding JSONs to store.
pub fn handoff_open(delegate_uri: String, data: Vec<u8>) -> Result<Vec<String>> {
    let c = core()?;
    let o = DelegateOffer::parse(&delegate_uri)?;
    let bundle = o.open(&data, c.allow_loopback_http)?;
    bundle.servers.iter().map(|e| Ok(serde_json::to_string(&e.binding)?)).collect()
}
