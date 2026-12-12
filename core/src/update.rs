// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:a10aaf2665b4046d - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Signed application updates.
//!
//! Every GitHub Release of `X-Delta-Core/xdc-vigil.server` carries two extra assets:
//!
//! * `vigil-update.json`: the release manifest (app id, version, one entry per platform asset with its file
//!   name, size and SHA-256, and optional store links);
//! * `vigil-update.json.sig`: base64url Ed25519 signature over `UPDATE_DOMAIN || manifest bytes`, made with
//!   the release key. Only the public half of that key is in this file.
//!
//! The app installs nothing unless, in this order: the manifest signature verifies against a pinned key,
//! the manifest names this app, its version is strictly newer than the running one, it has an asset for this
//! platform, and the downloaded file has exactly the size and SHA-256 the signed manifest lists. The manifest
//! and its signature are re-verified from the raw bytes at every step, so nothing the UI holds in between is
//! trusted. Any failure is an error; there is no "install anyway".

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

use crate::b64;
use crate::error::{Error, Result};
use crate::keys::KeelKey;

/// Domain separation: a release signature can never be confused with a pairing or request signature.
pub const UPDATE_DOMAIN: &[u8] = b"XDC-VIGIL-UPDATE-v1\n";

/// The repository whose releases Vigil trusts.
pub const REPOSITORY: &str = "X-Delta-Core/xdc-vigil.server";
pub const MANIFEST_NAME: &str = "vigil-update.json";
pub const SIGNATURE_NAME: &str = "vigil-update.json.sig";
pub const APP_ID: &str = "xdc-vigil";

const MAX_MANIFEST: usize = 64 * 1024;
/// Largest asset Vigil will download (a desktop bundle is well under this).
pub const MAX_ASSET: u64 = 512 * 1024 * 1024;

/// Release public keys (base64url, 32 bytes). Generate the pair with `python scripts/release.py keygen`, keep
/// the private half in the `VIGIL_RELEASE_KEY` GitHub secret and put the public half here. While this list is
/// empty, release builds refuse every update with "no release key pinned".
pub const RELEASE_KEYS: &[&str] = &[
    "Smair0F9FbXwqdZKp01Shp4ae5WWpcWBJORWnD4IVNY", // release key 1 (2026-12-08); the private half is the VIGIL_RELEASE_KEY secret
];

/// Debug builds also accept the local development key, set at compile time with the environment variable
/// `VIGIL_DEV_UPDATE_KEY` (public key, base64url). Release builds ignore it.
fn dev_key() -> Option<&'static str> {
    if cfg!(debug_assertions) {
        option_env!("VIGIL_DEV_UPDATE_KEY")
    } else {
        None
    }
}

/// Keys this build trusts for updates.
pub fn trusted_keys() -> Vec<KeelKey> {
    RELEASE_KEYS.iter().copied().chain(dev_key()).filter_map(|k| KeelKey::from_b64(k.trim()).ok()).collect()
}

/// Platforms with an installable asset. iOS has none: it only learns about new versions.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Platform {
    WindowsX64,
    MacosUniversal,
    LinuxX64,
    Android,
    Ios,
}

impl Platform {
    pub fn parse(s: &str) -> Result<Self> {
        Ok(match s {
            "windows-x64" => Platform::WindowsX64,
            "macos-universal" => Platform::MacosUniversal,
            "linux-x64" => Platform::LinuxX64,
            "android" => Platform::Android,
            "ios" => Platform::Ios,
            _ => return Err(Error::InvalidInput("platform")),
        })
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Platform::WindowsX64 => "windows-x64",
            Platform::MacosUniversal => "macos-universal",
            Platform::LinuxX64 => "linux-x64",
            Platform::Android => "android",
            Platform::Ios => "ios",
        }
    }

    /// File extension the asset must have (checked so a signed manifest cannot hand a platform the wrong kind).
    fn extension(self) -> Option<&'static str> {
        match self {
            Platform::WindowsX64 | Platform::MacosUniversal => Some(".zip"),
            Platform::LinuxX64 => Some(".tar.gz"),
            Platform::Android => Some(".apk"),
            Platform::Ios => None,
        }
    }

    /// File extension of a first-install download for this platform. Android has none: its update APK is
    /// also what people install first.
    fn installer_extension(self) -> Option<&'static str> {
        match self {
            Platform::WindowsX64 => Some(".exe"),
            Platform::MacosUniversal => Some(".dmg"),
            Platform::LinuxX64 | Platform::Android | Platform::Ios => None,
        }
    }
}

pub const KIND_UPDATE: &str = "update";
pub const KIND_INSTALLER: &str = "installer";

fn default_kind() -> String {
    KIND_UPDATE.to_owned()
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ManifestAsset {
    pub platform: String,
    /// `update` (what the in-app updater installs) or `installer` (first-install download: Setup .exe, .dmg).
    /// The updater only ever uses `update` entries; installers are listed so that every published file has a
    /// signed SHA-256 (Keel shows it next to its download link).
    #[serde(default = "default_kind")]
    pub kind: String,
    pub name: String,
    pub size: u64,
    /// Lower-case hex.
    pub sha256: String,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct StoreLinks {
    /// App Store or TestFlight page (https on apple.com only).
    pub ios: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Manifest {
    pub v: u32,
    pub app: String,
    pub version: String,
    #[serde(default)]
    pub assets: Vec<ManifestAsset>,
    #[serde(default)]
    pub links: StoreLinks,
}

/// `MAJOR.MINOR.PATCH`, optionally followed by `+build` (ignored). Pre-release versions are not published
/// through the updater, so `-` is rejected.
pub fn parse_version(s: &str) -> Result<(u64, u64, u64)> {
    let core = s.split('+').next().unwrap_or_default();
    let parts: Vec<&str> = core.split('.').collect();
    if parts.len() != 3 || s.len() > 40 {
        return Err(Error::InvalidInput("version"));
    }
    let n = |p: &str| -> Result<u64> {
        if p.is_empty() || p.len() > 9 || !p.bytes().all(|b| b.is_ascii_digit()) || (p.len() > 1 && p.starts_with('0')) {
            return Err(Error::InvalidInput("version"));
        }
        p.parse().map_err(|_| Error::InvalidInput("version"))
    };
    Ok((n(parts[0])?, n(parts[1])?, n(parts[2])?))
}

pub fn is_newer(candidate: &str, current: &str) -> Result<bool> {
    Ok(parse_version(candidate)? > parse_version(current)?)
}

fn valid_asset_name(name: &str) -> bool {
    !name.is_empty()
        && name.len() <= 100
        && !name.starts_with('.')
        && name.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'-' | b'_'))
}

/// Verifies the signature over the raw manifest bytes and its structure. Does not look at versions.
pub fn verify_manifest(bytes: &[u8], signature_b64: &str, keys: &[KeelKey]) -> Result<Manifest> {
    if bytes.len() > MAX_MANIFEST {
        return Err(Error::BadResponse("update manifest too large"));
    }
    if keys.is_empty() {
        return Err(Error::Update("no release key pinned"));
    }
    let sig = b64::decode(signature_b64.trim()).map_err(|_| Error::Update("bad release signature"))?;
    let mut message = Vec::with_capacity(UPDATE_DOMAIN.len() + bytes.len());
    message.extend_from_slice(UPDATE_DOMAIN);
    message.extend_from_slice(bytes);
    if !keys.iter().any(|k| k.verify(&message, &sig).is_ok()) {
        return Err(Error::Update("release signature does not verify"));
    }
    let m: Manifest = serde_json::from_slice(bytes).map_err(|_| Error::BadResponse("update manifest"))?;
    if m.v != 1 {
        return Err(Error::UnsupportedVersion);
    }
    if m.app != APP_ID {
        return Err(Error::Update("manifest is for another app"));
    }
    parse_version(&m.version)?;
    for a in &m.assets {
        let platform = Platform::parse(&a.platform)?;
        let ext = match a.kind.as_str() {
            KIND_UPDATE => platform.extension(),
            KIND_INSTALLER => platform.installer_extension(),
            _ => return Err(Error::BadResponse("update asset kind")),
        };
        let ext_ok = ext.is_some_and(|e| a.name.ends_with(e));
        if !valid_asset_name(&a.name) || !ext_ok || a.size == 0 || a.size > MAX_ASSET {
            return Err(Error::BadResponse("update asset"));
        }
        if a.sha256.len() != 64 || !a.sha256.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
            return Err(Error::BadResponse("update asset hash"));
        }
    }
    if let Some(url) = &m.links.ios {
        if !is_apple_store_url(url) {
            return Err(Error::BadResponse("update link"));
        }
    }
    Ok(m)
}

/// App Store or TestFlight over https, nothing else.
pub fn is_apple_store_url(url: &str) -> bool {
    match url::Url::parse(url) {
        Ok(u) => {
            u.scheme() == "https"
                && u.username().is_empty()
                && u.password().is_none()
                && u.port().is_none()
                && matches!(u.host_str(), Some("apps.apple.com" | "testflight.apple.com"))
        }
        Err(_) => false,
    }
}

/// What the app may act on after a successful check.
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct UpdateOffer {
    pub version: String,
    /// `None` on iOS (no asset; show `store_url` instead).
    pub asset: Option<ManifestAsset>,
    /// Where to download `asset` from (GitHub release download URL), when there is one.
    pub download_url: Option<String>,
    pub store_url: Option<String>,
}

/// Signature, app, newer version and platform: everything that can be decided before downloading.
/// `Ok(None)` means "up to date".
pub fn evaluate(bytes: &[u8], signature_b64: &str, keys: &[KeelKey], current: &str, platform: Platform) -> Result<Option<(Manifest, Option<ManifestAsset>)>> {
    let m = verify_manifest(bytes, signature_b64, keys)?;
    if !is_newer(&m.version, current)? {
        return Ok(None);
    }
    if platform == Platform::Ios {
        return Ok(Some((m, None)));
    }
    // Windows installs through Vigil's own Setup program in update mode (it shows the progress, keeps the
    // previous version and rolls back); the .zip stays in the manifest for older apps and as a fallback.
    let unique = |kind: &str| -> Result<Option<ManifestAsset>> {
        let mut matching = m.assets.iter().filter(|a| a.kind == kind && a.platform == platform.as_str());
        let first = matching.next().cloned();
        if matching.next().is_some() {
            return Err(Error::BadResponse("update asset"));
        }
        Ok(first)
    };
    let preferred = if platform == Platform::WindowsX64 { unique(KIND_INSTALLER)? } else { None };
    let asset = match preferred {
        Some(a) => a,
        None => unique(KIND_UPDATE)?.ok_or(Error::Update("no update for this platform"))?,
    };
    Ok(Some((m, Some(asset))))
}

/// Hashes a downloaded file in chunks and compares it with the signed manifest entry.
pub fn verify_file(path: &std::path::Path, asset: &ManifestAsset) -> Result<()> {
    use std::io::Read;
    let mut f = std::fs::File::open(path).map_err(|_| Error::Update("downloaded file is missing"))?;
    let len = f.metadata().map_err(|_| Error::Update("downloaded file is missing"))?.len();
    if len != asset.size {
        return Err(Error::Update("downloaded file has the wrong size"));
    }
    let mut hasher = Sha256::new();
    let mut buf = vec![0u8; 1 << 16];
    loop {
        let n = f.read(&mut buf).map_err(|_| Error::Update("downloaded file could not be read"))?;
        if n == 0 {
            break;
        }
        hasher.update(&buf[..n]);
    }
    if hex::encode(hasher.finalize()) != asset.sha256 {
        return Err(Error::Update("downloaded file does not match the signed release"));
    }
    Ok(())
}

/// Full re-check right before installing: manifest signature, newer version, platform asset, file hash.
pub fn verify_download(manifest: &[u8], signature_b64: &str, keys: &[KeelKey], current: &str, platform: Platform, path: &std::path::Path) -> Result<ManifestAsset> {
    let (_, asset) = evaluate(manifest, signature_b64, keys, current, platform)?.ok_or(Error::Update("not newer than the installed version"))?;
    let asset = asset.ok_or(Error::Update("no update for this platform"))?;
    verify_file(path, &asset)?;
    Ok(asset)
}

/// Download URL GitHub uses for a release asset. Only this prefix is ever fetched for an update.
pub fn release_download_prefix() -> String {
    format!("https://github.com/{REPOSITORY}/releases/download/")
}

/// Picks the manifest, signature and asset URLs out of the `releases/latest` API answer.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LatestRelease {
    pub tag: String,
    pub manifest_url: String,
    /// `None` for an unsigned prototype: it can be announced, never installed by the app.
    pub signature_url: Option<String>,
    /// `name -> browser_download_url` for every asset.
    pub assets: Vec<(String, String)>,
}

impl LatestRelease {
    pub fn parse(body: &[u8]) -> Result<Self> {
        let v: serde_json::Value = serde_json::from_slice(body).map_err(|_| Error::BadResponse("release"))?;
        let tag = v.get("tag_name").and_then(|t| t.as_str()).ok_or(Error::BadResponse("release"))?.to_owned();
        let prefix = release_download_prefix();
        let mut assets = Vec::new();
        for a in v.get("assets").and_then(|a| a.as_array()).into_iter().flatten() {
            let (Some(name), Some(url)) = (a.get("name").and_then(|x| x.as_str()), a.get("browser_download_url").and_then(|x| x.as_str())) else {
                continue;
            };
            if valid_asset_name(name) && url.starts_with(&prefix) && url.ends_with(&format!("/{name}")) {
                assets.push((name.to_owned(), url.to_owned()));
            }
        }
        let find = |n: &str| assets.iter().find(|(name, _)| name == n).map(|(_, u)| u.clone());
        Ok(LatestRelease {
            manifest_url: find(MANIFEST_NAME).ok_or(Error::Update("release is not signed"))?,
            signature_url: find(SIGNATURE_NAME),
            tag,
            assets,
        })
    }

    /// `v0.2.17-proto.17` / `v0.2.0` -> `0.2.17` / `0.2.0` (what an unsigned release announces; never trusted to install).
    pub fn tag_version(&self) -> Option<String> {
        let v = self.tag.strip_prefix('v').unwrap_or(&self.tag).split('-').next()?;
        parse_version(v).ok().map(|_| v.to_owned())
    }

    pub fn url_for(&self, name: &str) -> Option<&str> {
        self.assets.iter().find(|(n, _)| n == name).map(|(_, u)| u.as_str())
    }
}

/// The file a person downloads by hand for an unsigned release (the stable names the release workflow publishes).
pub fn manual_asset_name(platform: Platform) -> Option<&'static str> {
    match platform {
        Platform::WindowsX64 => Some("Vigil-Setup-x64.exe"),
        Platform::MacosUniversal => Some("Vigil-macOS.dmg"),
        Platform::Android => Some("vigil-android.apk"),
        Platform::LinuxX64 | Platform::Ios => None,
    }
}

/// Builds the offer the UI acts on, given the release listing and the verified manifest.
pub fn offer(release: &LatestRelease, manifest: &Manifest, asset: Option<ManifestAsset>) -> Result<UpdateOffer> {
    let download_url = match &asset {
        Some(a) => Some(release.url_for(&a.name).ok_or(Error::Update("release asset missing"))?.to_owned()),
        None => None,
    };
    Ok(UpdateOffer { version: manifest.version.clone(), asset, download_url, store_url: manifest.links.ios.clone() })
}

#[cfg(feature = "net")]
pub mod net {
    //! Talks to GitHub: the releases API and the two small manifest files. The asset itself is downloaded by
    //! the app (to show progress) and verified with [`super::verify_download`].

    use std::io::Read;
    use std::time::Duration;

    use super::*;

    fn client() -> Result<reqwest::blocking::Client> {
        reqwest::blocking::Client::builder()
            .https_only(true)
            .connect_timeout(Duration::from_secs(10))
            .timeout(Duration::from_secs(30))
            .user_agent(concat!("XDC-Vigil-Updater/", env!("CARGO_PKG_VERSION")))
            .build()
            .map_err(|e| Error::Network(e.to_string()))
    }

    fn get(c: &reqwest::blocking::Client, url: &str, accept: &str, limit: usize) -> Result<Vec<u8>> {
        let resp = c.get(url).header("Accept", accept).send().map_err(|e| Error::Network(e.without_url().to_string()))?;
        let status = resp.status().as_u16();
        if status != 200 {
            return Err(Error::Http { status, detail: "GitHub".into() });
        }
        let mut body = Vec::new();
        resp.take(limit as u64 + 1).read_to_end(&mut body).map_err(|e| Error::Network(e.to_string()))?;
        if body.len() > limit {
            return Err(Error::BadResponse("update file too large"));
        }
        Ok(body)
    }

    /// Raw bytes of the latest release's manifest and signature, plus the release listing.
    pub fn fetch_latest() -> Result<(LatestRelease, Vec<u8>, String)> {
        let c = client()?;
        let api = format!("https://api.github.com/repos/{REPOSITORY}/releases/latest");
        let release = LatestRelease::parse(&get(&c, &api, "application/vnd.github+json", 1024 * 1024)?)?;
        let manifest = get(&c, &release.manifest_url, "application/octet-stream", MAX_MANIFEST)?;
        let sig = match &release.signature_url {
            Some(url) => String::from_utf8(get(&c, url, "application/octet-stream", 1024)?).map_err(|_| Error::Update("bad release signature"))?,
            None => String::new(),
        };
        Ok((release, manifest, sig))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::keys::DeviceKey;

    fn key(seed: u8) -> (DeviceKey, KeelKey) {
        let k = DeviceKey::from_seed(&[seed; 32]).unwrap();
        let p = KeelKey::from_bytes(&k.public_bytes()).unwrap();
        (k, p)
    }

    fn sign(k: &DeviceKey, bytes: &[u8]) -> String {
        let mut m = UPDATE_DOMAIN.to_vec();
        m.extend_from_slice(bytes);
        b64::encode(&k.sign(&m))
    }

    fn manifest(version: &str, file_hash: &str, size: u64) -> Vec<u8> {
        serde_json::to_vec(&serde_json::json!({
            "v": 1, "app": "xdc-vigil", "version": version,
            "assets": [
                // Installers first, so a careless updater that took the first Windows entry would pick the .exe.
                {"platform": "windows-x64", "kind": "installer", "name": "Vigil-Setup-x64.exe", "size": size, "sha256": file_hash},
                {"platform": "macos-universal", "kind": "installer", "name": "Vigil-macOS.dmg", "size": size, "sha256": file_hash},
                {"platform": "windows-x64", "kind": "update", "name": "vigil-windows-x64.zip", "size": size, "sha256": file_hash},
                // No `kind`: defaults to "update".
                {"platform": "android", "name": "vigil-android.apk", "size": size, "sha256": file_hash}
            ],
            "links": {"ios": "https://apps.apple.com/app/id000000000"}
        }))
        .unwrap()
    }

    #[test]
    fn versions() {
        assert!(is_newer("0.2.0", "0.1.9").unwrap());
        assert!(is_newer("1.0.0", "0.99.99").unwrap());
        assert!(is_newer("0.10.0", "0.9.0").unwrap());
        assert!(!is_newer("0.1.0", "0.1.0").unwrap());
        assert!(!is_newer("0.1.0+7", "0.1.0+3").unwrap());
        assert!(!is_newer("0.0.9", "0.1.0").unwrap());
        for bad in ["1.0", "1.0.0.0", "01.0.0", "1.0.0-rc1", "a.b.c", "", "1..0", " 1.0.0"] {
            assert!(parse_version(bad).is_err(), "{bad}");
        }
    }

    #[test]
    fn accepts_a_good_release_and_file() {
        let (k, p) = key(1);
        let data = b"bundle bytes";
        let hash = hex::encode(Sha256::digest(data));
        let m = manifest("0.2.0", &hash, data.len() as u64);
        let sig = sign(&k, &m);
        let (man, asset) = evaluate(&m, &sig, &[p], "0.1.0", Platform::WindowsX64).unwrap().unwrap();
        assert_eq!(man.version, "0.2.0");
        assert_eq!(asset.unwrap().name, "Vigil-Setup-x64.exe");

        let dir = std::env::temp_dir().join(format!("vigil-update-test-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let file = dir.join("good.zip");
        std::fs::write(&file, data).unwrap();
        assert!(verify_download(&m, &sig, &[p], "0.1.0", Platform::WindowsX64, &file).is_ok());

        // A modified file, a truncated file and a missing file are all refused.
        std::fs::write(&file, b"bundle bytez").unwrap();
        assert_eq!(verify_download(&m, &sig, &[p], "0.1.0", Platform::WindowsX64, &file).unwrap_err(), Error::Update("downloaded file does not match the signed release"));
        std::fs::write(&file, b"bundle").unwrap();
        assert_eq!(verify_file(&file, &evaluate(&m, &sig, &[p], "0.1.0", Platform::Android).unwrap().unwrap().1.unwrap()).unwrap_err(), Error::Update("downloaded file has the wrong size"));
        std::fs::remove_file(&file).unwrap();
        assert!(verify_download(&m, &sig, &[p], "0.1.0", Platform::WindowsX64, &file).is_err());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn refuses_bad_signatures_and_keys() {
        let (k, p) = key(1);
        let (other, other_pub) = key(2);
        let m = manifest("0.2.0", &"a".repeat(64), 10);
        // No pinned key: nothing is ever accepted.
        assert_eq!(evaluate(&m, &sign(&k, &m), &[], "0.1.0", Platform::WindowsX64).unwrap_err(), Error::Update("no release key pinned"));
        // Signed by a key that is not pinned.
        assert_eq!(evaluate(&m, &sign(&other, &m), &[p], "0.1.0", Platform::WindowsX64).unwrap_err(), Error::Update("release signature does not verify"));
        // Tampered manifest (one byte changed after signing).
        let sig = sign(&k, &m);
        let tampered = String::from_utf8(m.clone()).unwrap().replace("0.2.0", "0.3.0").into_bytes();
        assert!(evaluate(&tampered, &sig, &[p], "0.1.0", Platform::WindowsX64).is_err());
        // Signature without the domain prefix (e.g. a pairing signature) does not count.
        let raw = b64::encode(&k.sign(&m));
        assert!(evaluate(&m, &raw, &[p], "0.1.0", Platform::WindowsX64).is_err());
        // Garbage signature.
        assert!(evaluate(&m, "!!", &[p], "0.1.0", Platform::WindowsX64).is_err());
        // Any one of several pinned keys may sign (key rotation).
        assert!(evaluate(&m, &sign(&other, &m), &[p, other_pub], "0.1.0", Platform::WindowsX64).is_ok());
    }

    #[test]
    fn refuses_downgrades_and_wrong_platforms() {
        let (k, p) = key(1);
        let m = manifest("0.2.0", &"a".repeat(64), 10);
        let sig = sign(&k, &m);
        assert_eq!(evaluate(&m, &sig, &[p], "0.2.0", Platform::WindowsX64).unwrap(), None);
        assert_eq!(evaluate(&m, &sig, &[p], "0.3.0", Platform::Android).unwrap(), None);
        assert_eq!(evaluate(&m, &sig, &[p], "0.1.0", Platform::LinuxX64).unwrap_err(), Error::Update("no update for this platform"));
        // iOS: no asset, only the store link.
        let (_, asset) = evaluate(&m, &sig, &[p], "0.1.0", Platform::Ios).unwrap().unwrap();
        assert!(asset.is_none());
    }

    #[test]
    fn refuses_bad_manifests() {
        let (k, p) = key(1);
        let check = |v: serde_json::Value| {
            let m = serde_json::to_vec(&v).unwrap();
            evaluate(&m, &sign(&k, &m), &[p], "0.1.0", Platform::WindowsX64)
        };
        let asset = |name: &str, platform: &str, hash: &str| serde_json::json!({"platform": platform, "name": name, "size": 5, "sha256": hash});
        let good = "b".repeat(64);
        assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[asset("vigil-windows-x64.zip","windows-x64",&good)]})).is_ok());
        assert!(check(serde_json::json!({"v":2,"app":"xdc-vigil","version":"0.2.0"})).is_err());
        assert!(check(serde_json::json!({"v":1,"app":"xdc-keel","version":"0.2.0"})).is_err());
        assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"latest"})).is_err());
        for bad in [
            asset("../vigil.zip", "windows-x64", &good),
            asset("vigil-windows-x64.exe", "windows-x64", &good),
            asset("vigil.apk", "windows-x64", &good),
            asset("vigil-windows-x64.zip", "windows-arm", &good),
            asset("vigil-windows-x64.zip", "windows-x64", &"B".repeat(64)),
            asset("vigil-windows-x64.zip", "windows-x64", "abc"),
        ] {
            assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[bad.clone()]})).is_err(), "{bad}");
        }
        // Informational fields written by scripts/release.py (`channel`, `tag`) are accepted and ignored.
        assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","channel":"prototype","tag":"v0.2.0-proto.7","assets":[asset("vigil-windows-x64.zip","windows-x64",&good)]})).is_ok());
        // Installer entries: only Setup .exe (Windows) and .dmg (macOS); unknown kinds are refused.
        let inst = |name: &str, platform: &str, kind: &str| serde_json::json!({"platform": platform, "kind": kind, "name": name, "size": 5, "sha256": good});
        assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[inst("Vigil-Setup-x64.exe","windows-x64","installer"), asset("vigil-windows-x64.zip","windows-x64",&good)]})).is_ok());
        for bad in [
            inst("Vigil-Setup-x64.zip", "windows-x64", "installer"),
            inst("Vigil-macOS.zip", "macos-universal", "installer"),
            inst("vigil-android.apk", "android", "installer"),
            inst("Vigil-Setup-x64.exe", "windows-x64", "update"),
            inst("vigil-windows-x64.zip", "windows-x64", "patch"),
        ] {
            assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[bad.clone()]})).is_err(), "{bad}");
        }
        // Windows may update through the Setup installer alone; macOS (.dmg) has no in-app update from an installer.
        assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[inst("Vigil-Setup-x64.exe","windows-x64","installer")]})).is_ok());
        let mac = serde_json::to_vec(&serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[inst("Vigil-macOS.dmg","macos-universal","installer")]})).unwrap();
        assert_eq!(evaluate(&mac, &sign(&k, &mac), &[p], "0.1.0", Platform::MacosUniversal).unwrap_err(), Error::Update("no update for this platform"));
        // Two assets for the same platform is ambiguous.
        let two = serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","assets":[asset("a.zip","windows-x64",&good), asset("b.zip","windows-x64",&good)]});
        assert!(check(two).is_err());
        // Store links only on Apple's own https hosts.
        for url in ["http://apps.apple.com/x", "https://apps.apple.com.evil.test/x", "https://evil.test/x", "https://user@testflight.apple.com/join/x"] {
            assert!(check(serde_json::json!({"v":1,"app":"xdc-vigil","version":"0.2.0","links":{"ios":url}})).is_err(), "{url}");
        }
        assert!(is_apple_store_url("https://testflight.apple.com/join/AbCdEf"));
    }

    #[test]
    fn release_listing() {
        let base = release_download_prefix();
        let body = serde_json::json!({
            "tag_name": "v0.2.0",
            "assets": [
                {"name": MANIFEST_NAME, "browser_download_url": format!("{base}v0.2.0/{MANIFEST_NAME}")},
                {"name": SIGNATURE_NAME, "browser_download_url": format!("{base}v0.2.0/{SIGNATURE_NAME}")},
                {"name": "vigil-windows-x64.zip", "browser_download_url": format!("{base}v0.2.0/vigil-windows-x64.zip")},
                {"name": "vigil-android.apk", "browser_download_url": "https://evil.test/vigil-android.apk"}
            ]
        });
        let r = LatestRelease::parse(&serde_json::to_vec(&body).unwrap()).unwrap();
        assert_eq!(r.tag, "v0.2.0");
        assert!(r.url_for("vigil-windows-x64.zip").is_some());
        // Assets hosted anywhere but this repository's releases are dropped.
        assert!(r.url_for("vigil-android.apk").is_none());
        assert!(r.signature_url.is_some());
        assert_eq!(r.tag_version().as_deref(), Some("0.2.0"));
        // No manifest at all: nothing to announce.
        let bare = serde_json::json!({"tag_name": "v0.2.0", "assets": [{"name": "vigil-windows-x64.zip", "browser_download_url": format!("{base}v0.2.0/vigil-windows-x64.zip")}]});
        assert_eq!(LatestRelease::parse(&serde_json::to_vec(&bare).unwrap()).unwrap_err(), Error::Update("release is not signed"));
        // An unsigned prototype (manifest, no .sig) is announced by its tag, and carries no signature.
        let proto = serde_json::json!({"tag_name": "v0.2.17-proto.17", "assets": [{"name": MANIFEST_NAME, "browser_download_url": format!("{base}v0.2.17-proto.17/{MANIFEST_NAME}")}]});
        let p = LatestRelease::parse(&serde_json::to_vec(&proto).unwrap()).unwrap();
        assert!(p.signature_url.is_none());
        assert_eq!(p.tag_version().as_deref(), Some("0.2.17"));
        assert_eq!(manual_asset_name(Platform::Android), Some("vigil-android.apk"));
        assert_eq!(manual_asset_name(Platform::Ios), None);
    }

    #[test]
    fn pinned_keys_parse() {
        for k in RELEASE_KEYS {
            assert!(KeelKey::from_b64(k).is_ok(), "pinned release key does not parse: {k}");
        }
    }
}
