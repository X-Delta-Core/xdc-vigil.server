// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:b6d518cfab0c1f46 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Vigil account functions exposed to Dart (docs/account.md). Thin wrappers over `vigil_core::account`.
//!
//! The account key seed, the box key secret and the vault key arrive from the platform keystore for each
//! call and are zeroized when the call returns. Nothing here touches Keel keys.

use std::sync::OnceLock;

use anyhow::{anyhow, Result};
use vigil_core::account::{self as acc, AccountClient, Creds, LinkPeer, Pkce, VaultState, VaultVersion};
use vigil_core::client::net::HttpsTransport;
use vigil_core::keys::DeviceKey;
use vigil_core::vault::{BoxKey, Vault, VaultDevice, VaultKey, VaultServer};
use zeroize::Zeroizing;

static ACCOUNT: OnceLock<AccountClient<HttpsTransport>> = OnceLock::new();
static LOOPBACK: OnceLock<bool> = OnceLock::new();

fn client() -> Result<&'static AccountClient<HttpsTransport>> {
    ACCOUNT.get().ok_or_else(|| anyhow!("account not initialised"))
}

/// Call once at start-up. `allow_loopback_http` is true only in debug builds (xdc-api on this machine).
pub fn account_init(base: String, allow_loopback_http: bool) -> Result<()> {
    let _ = LOOPBACK.set(allow_loopback_http);
    let _ = ACCOUNT.set(AccountClient::new(HttpsTransport::new()?, &base, allow_loopback_http)?);
    Ok(())
}

/// This device inside the account. Secrets come from the keystore for one call.
pub struct AccountCreds {
    pub account: String,
    pub device: String,
    pub sign_seed: Vec<u8>,
    pub box_secret: Vec<u8>,
}

fn creds(c: AccountCreds) -> Result<Creds> {
    let sign_seed = Zeroizing::new(c.sign_seed);
    let box_secret = Zeroizing::new(c.box_secret);
    Ok(Creds { account: c.account, device: c.device, sign: DeviceKey::from_seed(&sign_seed)?, boxk: BoxKey::from_secret(&box_secret)? })
}

/// The decrypted vault as the app stores it (vault key in the keystore, JSON encrypted at rest).
pub struct VaultSnapshot {
    pub key: Vec<u8>,
    pub vault_json: String,
    pub version: u64,
    pub epoch: u32,
}

fn snapshot(st: VaultState) -> Result<VaultSnapshot> {
    Ok(VaultSnapshot { key: st.key.bytes_for_sealing().to_vec(), vault_json: serde_json::to_string(&st.vault)?, version: st.version, epoch: st.epoch })
}

fn state(s: VaultSnapshot) -> Result<VaultState> {
    let key = Zeroizing::new(s.key);
    Ok(VaultState { key: VaultKey::from_bytes(&key)?, vault: Vault::parse(s.vault_json.as_bytes())?, version: s.version, epoch: s.epoch })
}

pub struct AccountKeys {
    pub sign_public: String,
    /// 32-byte seed. Dart must hand it straight to the keystore wrapper and drop it.
    pub sign_seed: Vec<u8>,
    pub box_public: String,
    pub box_secret: Vec<u8>,
}

/// New account key (Ed25519) and box key (X25519), separate from the Keel device key.
pub fn account_new_keys() -> Result<AccountKeys> {
    let sign = DeviceKey::generate()?;
    let boxk = BoxKey::generate()?;
    Ok(AccountKeys { sign_public: sign.public_b64(), sign_seed: sign.seed_for_sealing().to_vec(), box_public: boxk.public_b64(), box_secret: boxk.secret_for_sealing().to_vec() })
}

pub struct PkcePair {
    pub verifier: String,
    pub challenge: String,
}

pub fn account_pkce() -> Result<PkcePair> {
    let p = Pkce::new()?;
    Ok(PkcePair { verifier: p.verifier.clone(), challenge: p.challenge.clone() })
}

pub fn account_providers() -> Result<Vec<String>> {
    Ok(client()?.providers()?)
}

pub fn account_sign_in_url(provider: String, challenge: String, return_url: String) -> Result<String> {
    let c = client()?;
    Ok(acc::sign_in_url(c.base(), &provider, &challenge, &return_url, *LOOPBACK.get().unwrap_or(&false))?)
}

pub fn account_parse_callback(url: String) -> Result<String> {
    Ok(acc::parse_callback(&url)?)
}

pub struct ExchangeOut {
    pub account: String,
    pub device: String,
    /// `trusted` or `pending`.
    pub state: String,
    pub version: u64,
    pub epoch: u32,
}

pub fn account_exchange(code: String, verifier: String, sign_seed: Vec<u8>, box_secret: Vec<u8>, name: String, platform: String) -> Result<ExchangeOut> {
    let sign_seed = Zeroizing::new(sign_seed);
    let box_secret = Zeroizing::new(box_secret);
    let out = client()?.exchange(&code, &verifier, &DeviceKey::from_seed(&sign_seed)?, &BoxKey::from_secret(&box_secret)?, &name, &platform)?;
    Ok(ExchangeOut { account: out.account, device: out.device, state: out.state, version: out.vault.version, epoch: out.vault.epoch })
}

/// X Delta Core account: e-mail, password and (with two-step verification) the 6-digit code.
pub fn account_exchange_password(email: String, password: String, totp: Option<String>, sign_seed: Vec<u8>, box_secret: Vec<u8>, name: String, platform: String) -> Result<ExchangeOut> {
    let password = Zeroizing::new(password);
    let sign_seed = Zeroizing::new(sign_seed);
    let box_secret = Zeroizing::new(box_secret);
    let out = client()?.exchange_password(&email, &password, totp.as_deref(), &DeviceKey::from_seed(&sign_seed)?, &BoxKey::from_secret(&box_secret)?, &name, &platform)?;
    Ok(ExchangeOut { account: out.account, device: out.device, state: out.state, version: out.vault.version, epoch: out.vault.epoch })
}

/// `GET /account` as JSON (devices, states, vault version).
pub fn account_info_json(creds: AccountCreds) -> Result<String> {
    Ok(serde_json::to_string(&client()?.account(&self::creds(creds)?)?)?)
}

fn servers(json: &str) -> Result<Vec<VaultServer>> {
    Ok(serde_json::from_str(json)?)
}

/// Creates or updates the vault with this device's entry and its locally paired servers.
/// `known` is the last snapshot this device accepted (None the first time); `approver_json` the device
/// it compared codes with when it joined.
pub fn account_sync(creds: AccountCreds, known: Option<VaultSnapshot>, approver_json: Option<String>, own_json: String, servers_json: String) -> Result<VaultSnapshot> {
    let approver: Option<LinkPeer> = approver_json.map(|j| serde_json::from_str(&j)).transpose()?;
    let own: VaultDevice = serde_json::from_str(&own_json)?;
    let st = client()?.sync(&self::creds(creds)?, known.map(state).transpose()?, approver.as_ref(), own, &servers(&servers_json)?)?;
    snapshot(st)
}

pub struct LinkStart {
    pub link: String,
    /// `r_new`: keep in memory only until the request ends.
    pub secret: Vec<u8>,
}

/// New device: opens a link request (commit to fresh randomness).
pub fn account_link_start(creds: AccountCreds) -> Result<LinkStart> {
    let r_new = vigil_core::link::random_side()?;
    let link = client()?.link_start(&self::creds(creds)?, &vigil_core::link::commit(&r_new))?;
    Ok(LinkStart { link, secret: r_new.to_vec() })
}

pub struct LinkProgressOut {
    pub state: String,
    pub sas: Option<String>,
    pub approver_json: Option<String>,
}

fn r16(bytes: Vec<u8>) -> Result<[u8; 16]> {
    bytes.try_into().map_err(|_| anyhow!("invalid link secret"))
}

pub fn account_link_progress(creds: AccountCreds, secret: Vec<u8>) -> Result<LinkProgressOut> {
    let p = client()?.link_progress(&self::creds(creds)?, &r16(secret)?)?;
    Ok(LinkProgressOut { state: p.state, sas: p.sas, approver_json: p.approver.map(|a| serde_json::to_string(&a)).transpose()? })
}

/// Trusted device: open requests as JSON.
pub fn account_links_json(creds: AccountCreds) -> Result<String> {
    Ok(serde_json::to_string(&client()?.links(&self::creds(creds)?)?)?)
}

/// Trusted device: answers a request; returns `r_old` to keep in memory.
pub fn account_link_answer(creds: AccountCreds, link: String) -> Result<Vec<u8>> {
    let r_old = vigil_core::link::random_side()?;
    client()?.link_answer(&self::creds(creds)?, &link, &r_old)?;
    Ok(r_old.to_vec())
}

pub struct LinkCodeOut {
    pub state: String,
    pub sas: Option<String>,
}

/// Trusted device: the code to compare, once the new device revealed (checked against its commitment).
pub fn account_link_code(creds: AccountCreds, link: String, secret: Vec<u8>) -> Result<LinkCodeOut> {
    let (req, sas) = client()?.link_code(&self::creds(creds)?, &link, &r16(secret)?)?;
    Ok(LinkCodeOut { state: req.state, sas })
}

pub fn account_link_approve(creds: AccountCreds, known: VaultSnapshot, link: String, secret: Vec<u8>) -> Result<VaultSnapshot> {
    snapshot(client()?.link_approve(&self::creds(creds)?, state(known)?, &link, &r16(secret)?)?)
}

pub fn account_link_reject(creds: AccountCreds, link: String) -> Result<()> {
    Ok(client()?.link_reject(&self::creds(creds)?, &link)?)
}

/// Revokes another device and rotates the vault key.
pub fn account_revoke(creds: AccountCreds, known: VaultSnapshot, device: String) -> Result<VaultSnapshot> {
    snapshot(client()?.revoke(&self::creds(creds)?, state(known)?, &device)?)
}

pub fn account_leave(creds: AccountCreds) -> Result<()> {
    Ok(client()?.leave(&self::creds(creds)?)?)
}

pub fn account_delete(creds: AccountCreds) -> Result<()> {
    Ok(client()?.delete_account(&self::creds(creds)?)?)
}

pub struct VaultVersionOut {
    pub version: u64,
    pub epoch: u32,
}

/// Recovery: a new, empty vault; every other device leaves the account.
pub fn account_reset(creds: AccountCreds) -> Result<VaultVersionOut> {
    let VaultVersion { version, epoch } = client()?.reset(&self::creds(creds)?)?;
    Ok(VaultVersionOut { version, epoch })
}

/// Phone: the desktop's account device for a hand-off QR key, if it is in this vault.
pub fn account_mailbox_target(vault_json: String, desktop_key: String, own_device: String) -> Result<Option<String>> {
    Ok(acc::mailbox_target(&Vault::parse(vault_json.as_bytes())?, &desktop_key, &own_device))
}

pub fn account_mailbox_post(creds: AccountCreds, device: String, data: Vec<u8>) -> Result<()> {
    Ok(client()?.mailbox_post(&self::creds(creds)?, &device, &data)?)
}

/// Desktop: fetches (and deletes) waiting hand-offs. Returns the sealed bodies.
pub fn account_mailbox_fetch(creds: AccountCreds) -> Result<Vec<Vec<u8>>> {
    let list = client()?.mailbox_fetch(&self::creds(creds)?)?;
    Ok(list.into_iter().filter_map(|m| vigil_core::b64::decode(&m.body).ok()).collect())
}
