// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:33b260550d9d0eb8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Cross-check against tests/vectors/vigil-v1.json, produced by the independent Python reference
//! (tools/vigil_ref.py), and against the vectors printed in docs/vigil-pairing.md (section "contract").

use serde_json::Value;
use vigil_core::keys::{DeviceKey, KeelKey};
use vigil_core::pairing::{sas, transcript, ClaimSession, PairState};
use vigil_core::signing::{message, sign_request};
use vigil_core::{b64, PairOffer};

fn vectors() -> Value {
    serde_json::from_str(include_str!("vectors/vigil-v1.json")).expect("vectors parse")
}

fn hex_decode(s: &str) -> Vec<u8> {
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect()
}

fn hex32(v: &Value) -> [u8; 32] {
    hex_decode(v.as_str().unwrap()).try_into().unwrap()
}

fn arr<const N: usize>(v: &Value) -> [u8; N] {
    b64::decode(v.as_str().unwrap()).unwrap().try_into().unwrap()
}

#[test]
fn contract_vectors() {
    let all = vectors();
    let c = &all["contract"];
    let token: [u8; 16] = arr(&c["token"]);
    let keel_key: [u8; 32] = arr(&c["keel_key"]);
    let device_key: [u8; 32] = arr(&c["device_key"]);
    let nonce: [u8; 16] = arr(&c["nonce"]);
    assert_eq!(token.to_vec(), (0x00u8..0x10).collect::<Vec<_>>());
    assert_eq!(keel_key.to_vec(), (0x20u8..0x40).collect::<Vec<_>>());
    assert_eq!(device_key.to_vec(), (0x40u8..0x60).collect::<Vec<_>>());
    assert_eq!(nonce.to_vec(), (0x60u8..0x70).collect::<Vec<_>>());
    let th = transcript(&token, &keel_key, &device_key, &nonce);
    assert_eq!(hex::encode(th), "e79ec3962fe89cce8f8dbd17ff6835aa201ffce5beb1134e68315182255504c8");
    assert_eq!(sas(&th), "941654");
    let msg = message("POST", "/api/vigil/v1/tunnel", 1765139000, "AAECAwQFBgcICQoLDA0ODw", br#"{"minutes":15}"#).unwrap();
    assert_eq!(
        msg,
        "XDC-VIGIL-REQ-v1\nPOST\n/api/vigil/v1/tunnel\n1765139000\nAAECAwQFBgcICQoLDA0ODw\n298f7e90007b21b180d5e07bf114076edca73b176505bfb4d5432c27a78e4431"
    );
    assert_eq!(msg, c["message"].as_str().unwrap());
}

#[test]
fn pairing_vectors() {
    let all = vectors();
    let cases = all["pairing"].as_array().unwrap();
    assert!(!cases.is_empty());
    for case in cases {
        let name = case["name"].as_str().unwrap();
        let keel = DeviceKey::from_seed(&hex32(&case["keel_seed"])).unwrap();
        let device = DeviceKey::from_seed(&hex32(&case["device_seed"])).unwrap();
        assert_eq!(keel.public_b64(), case["keel_key"], "{name}: keel key");
        assert_eq!(device.public_b64(), case["device_key"], "{name}: device key");

        let offer = PairOffer::parse(case["uri"].as_str().unwrap(), false).unwrap();
        assert_eq!(offer.url, case["url"].as_str().unwrap(), "{name}: url");
        assert_eq!(offer.token_b64(), case["token"], "{name}: token");
        assert_eq!(offer.keel_key.to_b64(), case["keel_key"], "{name}: pinned key");

        let nonce: [u8; 16] = arr(&case["nonce"]);
        let th = transcript(&offer.token, &offer.keel_key.to_bytes(), &device.public_bytes(), &nonce);
        assert_eq!(hex::encode(th), case["transcript_hex"], "{name}: transcript");
        assert_eq!(sas(&th), case["sas"], "{name}: sas");

        // Keel's signature verifies against the pinned key; Ed25519 is deterministic, so the test seed
        // must reproduce the same bytes.
        let sig = b64::decode(case["keel_sig"].as_str().unwrap()).unwrap();
        offer.keel_key.verify(&th, &sig).unwrap();
        assert_eq!(b64::encode(&keel.sign(&th)), case["keel_sig"], "{name}: keel_sig");

        let claim = &case["claim_body"];
        let session = ClaimSession::with_nonce(&offer, &device, claim["name"].as_str().unwrap(), claim["platform"].as_str().unwrap(), nonce).unwrap();
        let body: Value = serde_json::from_slice(&session.body()).unwrap();
        assert_eq!(&body, claim, "{name}: claim body");
        let wire = String::from_utf8(session.body()).unwrap();
        assert!(wire.starts_with(r#"{"v":1,"token":"#), "{name}: field order");

        let reply = serde_json::json!({"request": "r-1", "sas": case["sas"], "keel_sig": case["keel_sig"]});
        let ok = session.verify_response(reply.to_string().as_bytes()).unwrap();
        assert_eq!(ok.sas, case["sas"].as_str().unwrap());
    }
}

#[test]
fn request_vectors() {
    let all = vectors();
    for case in all["requests"].as_array().unwrap() {
        let name = case["name"].as_str().unwrap();
        let key = DeviceKey::from_seed(&hex32(&case["device_seed"])).unwrap();
        let method = case["method"].as_str().unwrap();
        let path = case["path"].as_str().unwrap();
        let time = case["time"].as_i64().unwrap();
        let nonce_b64 = case["nonce"].as_str().unwrap();
        let body = case["body_utf8"].as_str().unwrap().as_bytes();
        let msg = message(method, path, time, nonce_b64, body).unwrap();
        assert_eq!(msg, case["message"].as_str().unwrap(), "{name}: message");

        let nonce: [u8; 16] = arr(&case["nonce"]);
        let headers = sign_request(&key, "vd_0123456789abcdef0123", method, path, time, &nonce, body).unwrap();
        assert_eq!(headers.signature, case["signature"].as_str().unwrap(), "{name}: signature");
        assert_eq!(headers.nonce, nonce_b64);
        let pk = KeelKey::from_b64(case["device_key"].as_str().unwrap()).unwrap();
        pk.verify(msg.as_bytes(), &b64::decode(&headers.signature).unwrap()).unwrap();
    }
}

#[test]
fn status_body_matches_contract() {
    assert_eq!(PairState::request_body("r-123").unwrap(), br#"{"request":"r-123"}"#.to_vec());
}

/// tests/vectors/update-v1.json is signed by scripts/release.py (tools/gen_update_vector.py, public test
/// seed). The Rust updater must accept it, and must refuse it once anything changes.
#[test]
fn update_vector_from_release_script() {
    use vigil_core::update::{evaluate, verify_download, Platform};
    let v: Value = serde_json::from_str(include_str!("vectors/update-v1.json")).unwrap();
    let key = KeelKey::from_b64(v["public_key"].as_str().unwrap()).unwrap();
    let manifest = v["manifest"].as_str().unwrap().as_bytes();
    let sig = v["signature"].as_str().unwrap();
    let (m, asset) = evaluate(manifest, sig, &[key], "0.1.0", Platform::WindowsX64).unwrap().unwrap();
    assert_eq!(m.version, "0.2.0");
    // Windows updates through the Setup program (installer entry); the .zip is kept for older apps.
    assert_eq!(asset.unwrap().name, "Vigil-Setup-x64.exe");

    let path = std::env::temp_dir().join(format!("vigil-update-vector-{}.zip", std::process::id()));
    std::fs::write(&path, v["asset"].as_str().unwrap()).unwrap();
    assert!(verify_download(manifest, sig, &[key], "0.1.0", Platform::WindowsX64, &path).is_ok());
    let _ = std::fs::remove_file(&path);

    let mut changed = manifest.to_vec();
    let last = changed.len() - 2;
    changed[last] ^= 1;
    assert!(evaluate(&changed, sig, &[key], "0.1.0", Platform::WindowsX64).is_err());
}
