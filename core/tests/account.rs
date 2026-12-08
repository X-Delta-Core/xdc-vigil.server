// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:70b6ccc0d1997775 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
//! Vigil account: shared vectors (tests/vectors/account-v1.json, also checked by xdc-api) and the whole
//! account flow against a small in-memory stand-in for xdc-api.

use std::cell::RefCell;
use std::collections::HashMap;

use serde_json::{json, Value};
use vigil_core::account::{mailbox_target, AccountClient, Creds, Pkce, VaultVersion};
use vigil_core::client::{HttpRequest, HttpResponse, Transport};
use vigil_core::keys::{DeviceKey, KeelKey};
use vigil_core::link::{self, Side};
use vigil_core::signing::labeled_message;
use vigil_core::vault::{self, BoxKey, VaultDevice, VaultKey, VaultServer, WrapRecord};
use vigil_core::{b64, Error};

fn vectors() -> Value {
    serde_json::from_str(include_str!("vectors/account-v1.json")).expect("vectors parse")
}

fn s(v: &Value) -> &str {
    v.as_str().unwrap()
}

fn hx<const N: usize>(v: &Value) -> [u8; N] {
    hex::decode(s(v)).unwrap().try_into().unwrap()
}

fn bx<const N: usize>(v: &Value) -> [u8; N] {
    b64::decode_exact::<N>(s(v)).unwrap()
}

#[test]
fn account_vectors() {
    let all = vectors();
    let k = &all["keys"];
    let new_sign = DeviceKey::from_seed(&hx::<32>(&k["new_sign_seed"])).unwrap();
    let old_sign = DeviceKey::from_seed(&hx::<32>(&k["old_sign_seed"])).unwrap();
    let new_box = BoxKey::from_secret(&hx::<32>(&k["new_box_private"])).unwrap();
    let old_box = BoxKey::from_secret(&hx::<32>(&k["old_box_private"])).unwrap();
    assert_eq!(new_sign.public_b64(), s(&k["new_sign_key"]));
    assert_eq!(old_sign.public_b64(), s(&k["old_sign_key"]));
    assert_eq!(new_box.public_b64(), s(&k["new_box_key"]));
    assert_eq!(old_box.public_b64(), s(&k["old_box_key"]));

    for name in ["request", "exchange_request"] {
        let r = &all[name];
        let m = labeled_message("XDC-VIGIL-ACCOUNT-v1", s(&r["method"]), s(&r["path"]), r["time"].as_i64().unwrap(), s(&r["nonce"]), s(&r["body"]).as_bytes()).unwrap();
        assert_eq!(m, s(&r["message"]));
        // Ed25519 is deterministic: the same seed gives the same signature.
        assert_eq!(b64::encode(&new_sign.sign(m.as_bytes())), s(&r["signature"]));
    }

    assert_eq!(Pkce::challenge_of(s(&all["pkce"]["verifier"])), s(&all["pkce"]["challenge"]));

    let l = &all["link"];
    let r_new = bx::<16>(&l["r_new"]);
    let r_old = bx::<16>(&l["r_old"]);
    assert_eq!(b64::encode(&link::commit(&r_new)), s(&l["commit"]));
    let new = Side { sign_key: new_sign.public_bytes(), box_key: new_box.public_bytes() };
    let old = Side { sign_key: old_sign.public_bytes(), box_key: old_box.public_bytes() };
    assert_eq!(link::sas(s(&l["account"]), s(&l["link"]), &new, &old, &r_new, &r_old).unwrap(), s(&l["sas"]));

    let w = &all["wrap"];
    let vault_key = VaultKey::from_bytes(&hx::<32>(&w["vault_key"])).unwrap();
    let epoch = w["epoch"].as_u64().unwrap() as u32;
    let wrapped = vault::wrap_with(&vault_key, &new_box.public_bytes(), s(&w["account"]), epoch, &hx::<32>(&w["eph_private"]), &hx::<12>(&w["nonce"])).unwrap();
    assert_eq!(b64::encode(&wrapped), s(&w["wrapped"]));
    let msg = vault::wrap_sig_message(s(&w["account"]), s(&w["recipient"]), epoch, &wrapped);
    assert_eq!(msg, s(&w["sig_message"]));
    assert_eq!(b64::encode(&old_sign.sign(msg.as_bytes())), s(&w["sig"]));
    let record = WrapRecord { device: s(&w["recipient"]).into(), epoch, wrapped: s(&w["wrapped"]).into(), by: s(&w["by"]).into(), sig: s(&w["sig"]).into() };
    let opened = record.open(s(&w["recipient"]), &new_box, s(&w["account"]), epoch, &KeelKey::from_bytes(&old_sign.public_bytes()).unwrap()).unwrap();
    assert_eq!(opened.bytes_for_sealing()[..], vault_key.bytes_for_sealing()[..]);

    let v = &all["vault"];
    let blob = vault::seal_with(&vault_key, s(&v["account"]), v["epoch"].as_u64().unwrap() as u32, v["version"].as_u64().unwrap(), s(&v["plain"]).as_bytes(), &hx::<12>(&v["nonce"])).unwrap();
    assert_eq!(b64::encode(&blob), s(&v["blob"]));
    let plain = vault::open(&vault_key, s(&v["account"]), 1, 2, &blob).unwrap();
    assert_eq!(&plain[..], s(&v["plain"]).as_bytes());
}

// ---- A minimal xdc-api stand-in (state only; signatures are xdc-api's job and tested there) --------

#[derive(Default)]
struct Dev {
    sign_key: String,
    box_key: String,
    name: String,
    platform: String,
    trusted: bool,
}

#[derive(Default)]
struct Link {
    device: String,
    commit: String,
    state: String,
    approver: Option<String>,
    rand: Option<String>,
    reveal: Option<String>,
}

#[derive(Default)]
struct State {
    version: u64,
    epoch: u32,
    blob: Option<String>,
    wraps: HashMap<String, Value>,
    devices: Vec<(String, Dev)>,
    links: Vec<(String, Link)>,
    mail: Vec<(String, String, String)>,
    next: u32,
}

#[derive(Default)]
struct FakeApi {
    st: RefCell<State>,
    last_body: RefCell<Vec<u8>>,
}

const ACCOUNT: &str = "00000000-0000-4000-8000-000000000001";

impl FakeApi {
    fn id(&self, prefix: &str) -> String {
        let mut st = self.st.borrow_mut();
        st.next += 1;
        format!("{prefix}{:024x}", st.next)
    }

    fn peer(st: &State, id: &str) -> Value {
        let d = &st.devices.iter().find(|(i, _)| i == id).unwrap().1;
        json!({"id": id, "name": d.name, "platform": d.platform, "sign_key": d.sign_key, "box_key": d.box_key})
    }

    fn handle(&self, r: &HttpRequest) -> (u16, Value) {
        let path = r.url.split("/api/vigil").nth(1).unwrap().to_owned();
        let header = |n: &str| r.headers.iter().find(|(k, _)| k == n).map(|(_, v)| v.clone()).unwrap_or_default();
        let body: Value = serde_json::from_slice(&r.body).unwrap_or(Value::Null);
        if path == "/auth/password" && body["password"] != json!("correct horse") {
            return (401, json!({"error": "invalid_credentials"}));
        }
        if path == "/auth/exchange" || path == "/auth/password" {
            // Signed with the key being registered.
            assert_eq!(header("X-Vigil-Device"), s(&body["sign_key"]));
            let id = self.id("ad_");
            let mut st = self.st.borrow_mut();
            let first = !st.devices.iter().any(|(_, d)| d.trusted);
            if first {
                st.epoch += 1;
                st.blob = None;
                st.wraps.clear();
            }
            st.devices.push((id.clone(), Dev { sign_key: s(&body["sign_key"]).into(), box_key: s(&body["box_key"]).into(), name: s(&body["name"]).into(), platform: s(&body["platform"]).into(), trusted: first }));
            return (200, json!({"account": ACCOUNT, "device": id, "state": if first {"trusted"} else {"pending"}, "vault": {"version": st.version, "epoch": st.epoch}}));
        }
        let me = header("X-Vigil-Device");
        let mut st = self.st.borrow_mut();
        match (r.method, path.as_str()) {
            ("GET", "/account") => {
                let devices: Vec<Value> = st.devices.iter().map(|(i, d)| json!({"id": i, "name": d.name, "platform": d.platform, "state": if d.trusted {"trusted"} else {"pending"}, "sign_key": d.sign_key, "box_key": d.box_key, "created": 1})).collect();
                let state = if st.devices.iter().any(|(i, d)| *i == me && d.trusted) { "trusted" } else { "pending" };
                (200, json!({"account": ACCOUNT, "device": {"id": me, "state": state}, "devices": devices, "vault": {"version": st.version, "epoch": st.epoch}}))
            }
            ("GET", "/vault") => (200, json!({"version": st.version, "epoch": st.epoch, "blob": st.blob, "wrap": st.wraps.get(&me).cloned()})),
            ("PUT", "/vault") => {
                if body["version"].as_u64() != Some(st.version + 1) || body["epoch"].as_u64() != Some(st.epoch as u64) {
                    return (409, json!({"error": "version_conflict"}));
                }
                st.version += 1;
                st.blob = Some(s(&body["blob"]).into());
                if let Some(ws) = body["wraps"].as_array() {
                    for w in ws {
                        st.wraps.insert(s(&w["device"]).into(), w.clone());
                    }
                }
                (200, json!({"version": st.version, "epoch": st.epoch}))
            }
            ("POST", "/link") => {
                drop(st);
                let id = self.id("al_");
                let mut st = self.st.borrow_mut();
                st.links.push((id.clone(), Link { device: me, commit: s(&body["commit"]).into(), state: "waiting".into(), ..Default::default() }));
                (200, json!({"link": id, "expires": 0}))
            }
            ("GET", "/link") => {
                let (id, l) = st.links.iter().find(|(_, l)| l.device == me).unwrap();
                let approver = l.approver.as_ref().map(|a| Self::peer(&st, a));
                (200, json!({"link": id, "state": l.state, "approver": approver, "rand": l.rand}))
            }
            ("POST", "/link/reveal") => {
                let l = &mut st.links.iter_mut().find(|(_, l)| l.device == me).unwrap().1;
                let commit = b64::decode_exact::<32>(&l.commit).unwrap();
                if link::check_reveal(&commit, &b64::decode_exact::<16>(s(&body["reveal"])).unwrap()).is_err() {
                    return (400, json!({"error": "invalid_reveal"}));
                }
                l.reveal = Some(s(&body["reveal"]).into());
                l.state = "revealed".into();
                (200, json!({}))
            }
            ("GET", "/links") => {
                let list: Vec<Value> = st.links.iter().filter(|(_, l)| l.state == "waiting").map(|(i, l)| json!({"link": i, "device": Self::peer(&st, &l.device), "commit": l.commit, "state": l.state})).collect();
                (200, json!({"links": list}))
            }
            (m, p) if p.starts_with("/links/") => {
                let rest = &p[7..];
                let (id, action) = rest.split_once('/').unwrap_or((rest, ""));
                let idx = st.links.iter().position(|(i, _)| i == id).unwrap();
                match (m, action) {
                    ("POST", "answer") => {
                        let l = &mut st.links[idx].1;
                        l.approver = Some(me);
                        l.rand = Some(s(&body["rand"]).into());
                        l.state = "answered".into();
                        (200, json!({}))
                    }
                    ("GET", "") => {
                        let l = &st.links[idx].1;
                        (200, json!({"link": id, "device": Self::peer(&st, &l.device), "commit": l.commit, "state": l.state, "reveal": l.reveal}))
                    }
                    ("POST", "approve") => {
                        if body["vault"]["version"].as_u64() != Some(st.version + 1) {
                            return (409, json!({"error": "version_conflict"}));
                        }
                        st.version += 1;
                        st.blob = Some(s(&body["vault"]["blob"]).into());
                        let new = st.links[idx].1.device.clone();
                        st.wraps.insert(new.clone(), body["wrap"].clone());
                        st.devices.iter_mut().find(|(i, _)| *i == new).unwrap().1.trusted = true;
                        st.links[idx].1.state = "approved".into();
                        (200, json!({}))
                    }
                    _ => (404, json!({"error": "not_found"})),
                }
            }
            ("DELETE", p) if p.starts_with("/devices/") => {
                let gone = &p[9..];
                let remaining: Vec<String> = st.devices.iter().filter(|(i, d)| i != gone && d.trusted).map(|(i, _)| i.clone()).collect();
                let wraps = body["wraps"].as_array().unwrap();
                let mut covered: Vec<String> = wraps.iter().map(|w| s(&w["device"]).to_owned()).collect();
                covered.sort();
                let mut want = remaining.clone();
                want.sort();
                if covered != want || body["epoch"].as_u64() != Some(st.epoch as u64 + 1) {
                    return (409, json!({"error": "wraps_incomplete"}));
                }
                st.devices.retain(|(i, _)| i != gone);
                st.epoch += 1;
                st.version += 1;
                st.blob = Some(s(&body["vault"]["blob"]).into());
                st.wraps = wraps.iter().map(|w| (s(&w["device"]).to_owned(), w.clone())).collect();
                (204, Value::Null)
            }
            ("POST", p) if p.starts_with("/mailbox/") => {
                let to = p[9..].to_owned();
                st.mail.push((to, me, b64::encode(&r.body)));
                (202, json!({}))
            }
            ("GET", "/mailbox") => {
                let (mine, rest): (Vec<_>, Vec<_>) = std::mem::take(&mut st.mail).into_iter().partition(|(to, _, _)| *to == me);
                st.mail = rest;
                (200, json!({"messages": mine.into_iter().map(|(_, from, body)| json!({"id": "m", "from": from, "body": body})).collect::<Vec<_>>()}))
            }
            _ => (404, json!({"error": "not_found"})),
        }
    }
}

impl Transport for &FakeApi {
    fn send(&self, request: HttpRequest) -> vigil_core::Result<HttpResponse> {
        *self.last_body.borrow_mut() = request.body.clone();
        let (status, body) = self.handle(&request);
        Ok(HttpResponse { status, date: None, body: if body.is_null() { Vec::new() } else { serde_json::to_vec(&body).unwrap() } })
    }
}

fn join(client: &AccountClient<&FakeApi>, seed: u8, name: &str, platform: &str) -> (Creds, String, VaultVersion) {
    let sign = DeviceKey::from_seed(&[seed; 32]).unwrap();
    let boxk = BoxKey::from_secret(&[seed + 100; 32]).unwrap();
    let out = client.exchange(&"ab".repeat(32), "verifier", &sign, &boxk, name, platform).unwrap();
    (Creds { account: out.account, device: out.device, sign, boxk }, out.state, out.vault)
}

fn own_entry(c: &Creds, name: &str, platform: &str, handoff: Option<String>) -> VaultDevice {
    VaultDevice { id: c.device.clone(), name: name.into(), platform: platform.into(), sign_key: c.sign.public_b64(), box_key: c.boxk.public_b64(), handoff_key: handoff }
}

fn server(id: &str) -> VaultServer {
    VaultServer { id: id.into(), name: format!("srv {id}"), url: format!("https://{id}.example.test"), keel_key: b64::encode(&DeviceKey::from_seed(&[42; 32]).unwrap().public_bytes()), kind: "vps".into(), devices: vec![], admins: vec![] }
}

#[test]
fn full_account_flow() {
    let api = FakeApi::default();
    let client = AccountClient::new(&api, "https://api.example.test", false).unwrap();

    // Phone: first device, trusted, creates the vault with its servers.
    let (phone, state, ver) = join(&client, 1, "Pixel", "android");
    assert_eq!(state, "trusted");
    let phone_entry = own_entry(&phone, "Pixel", "android", None);
    let st = client.create_vault(&phone, ver, phone_entry.clone(), &[server("a"), server("b")]).unwrap();
    assert_eq!(st.version, 1);

    // Desktop signs in: pending, cannot read the vault.
    let (desk, state, _) = join(&client, 2, "PC", "windows");
    assert_eq!(state, "pending");

    // Commit, answer, reveal: both sides show the same code.
    let r_new = link::random_side().unwrap();
    let link_id = client.link_start(&desk, &link::commit(&r_new)).unwrap();
    assert_eq!(client.link_progress(&desk, &r_new).unwrap().sas, None);
    let requests = client.links(&phone).unwrap();
    assert_eq!(requests.len(), 1);
    let r_old = link::random_side().unwrap();
    client.link_answer(&phone, &link_id, &r_old).unwrap();
    assert_eq!(client.link_code(&phone, &link_id, &r_old).unwrap().1, None, "no code before the reveal");
    let progress = client.link_progress(&desk, &r_new).unwrap();
    let (_, phone_code) = client.link_code(&phone, &link_id, &r_old).unwrap();
    assert_eq!(progress.sas, phone_code);
    assert!(progress.sas.is_some());

    // Approve: the desktop is in the vault and opens its wrap (signed by the approver).
    let st = client.link_approve(&phone, st, &link_id, &r_old).unwrap();
    assert!(st.vault.device(&desk.device).is_some());
    let desk_key = KeelKey::from_bytes(&DeviceKey::from_seed(&[77; 32]).unwrap().public_bytes()).unwrap();
    let desk_entry = own_entry(&desk, "PC", "windows", Some(desk_key.to_b64()));
    let desk_st = client.sync(&desk, None, progress.approver.as_ref(), desk_entry.clone(), &[server("a")]).unwrap();
    assert_eq!(desk_st.vault.servers.iter().find(|s| s.id == "a").unwrap().devices.len(), 2);

    // Mailbox: the phone finds the desktop from the hand-off QR key and posts the sealed bytes.
    let phone_st = client.sync(&phone, Some(st), None, phone_entry.clone(), &[server("a"), server("b")]).unwrap();
    let target = mailbox_target(&phone_st.vault, &desk_key.to_b64(), &phone.device).unwrap();
    assert_eq!(target, desk.device);
    client.mailbox_post(&phone, &target, b"sealed-bundle").unwrap();
    let got = client.mailbox_fetch(&desk).unwrap();
    assert_eq!(b64::decode(&got[0].body).unwrap(), b"sealed-bundle");
    assert!(client.mailbox_fetch(&desk).unwrap().is_empty());

    // A forged wrap (not signed by a known device) is refused.
    {
        let mut s = api.st.borrow_mut();
        let attacker = DeviceKey::from_seed(&[66; 32]).unwrap();
        let fake = WrapRecord::make(&VaultKey::generate().unwrap(), ACCOUNT, s.epoch, &desk.device, &desk.boxk.public_bytes(), "ad_ffffffffffffffffffffffff", &attacker).unwrap();
        s.wraps.insert(desk.device.clone(), serde_json::to_value(fake).unwrap());
    }
    assert!(client.pull(&desk, None, None).is_err());

    // Rollback: the server presents an older version than the device has seen.
    {
        let mut s = api.st.borrow_mut();
        s.version -= 1;
    }
    assert_eq!(client.pull(&desk, Some(&desk_st), None).unwrap_err(), Error::BadResponse("vault rollback"));
    api.st.borrow_mut().version += 1;

    // Revoke the desktop: new epoch, only the phone holds the new key; the desktop's servers drop.
    let after = client.revoke(&phone, phone_st, &desk.device).unwrap();
    assert_eq!(after.epoch, 2);
    assert!(after.vault.device(&desk.device).is_none());
    assert_eq!(after.vault.servers.iter().find(|s| s.id == "a").unwrap().devices, vec![phone.device.clone()]);
    let (_, reread) = client.pull(&phone, Some(&after), None).unwrap();
    assert_eq!(reread.unwrap().vault, after.vault);
}

#[test]
fn xdc_account_sign_in() {
    let api = FakeApi::default();
    let client = AccountClient::new(&api, "https://api.example.test", false).unwrap();
    let sign = DeviceKey::from_seed(&[3; 32]).unwrap();
    let boxk = BoxKey::from_secret(&[4; 32]).unwrap();
    let wrong = client.exchange_password("ana@example.test", "nope", None, &sign, &boxk, "PC", "windows").unwrap_err();
    assert!(vigil_core::account::is_status(&wrong, 401));
    assert!(wrong.to_string().contains("invalid_credentials"));
    let ok = client.exchange_password(" ana@example.test ", "correct horse", Some("123456"), &sign, &boxk, "PC", "windows").unwrap();
    assert_eq!(ok.state, "trusted");
    let sent = String::from_utf8(api.last_body.borrow().clone()).unwrap();
    assert!(sent.contains(r#""email":"ana@example.test""#) && sent.contains(r#""totp":"123456""#));
    assert!(client.exchange_password("not-an-email", "x", None, &sign, &boxk, "PC", "windows").is_err());
}

#[test]
fn second_device_cannot_fake_the_code() {
    // The server swaps the new device's box key: the codes differ, so the user does not approve.
    let r_new = [1u8; 16];
    let r_old = [2u8; 16];
    let new = Side { sign_key: [3; 32], box_key: [4; 32] };
    let old = Side { sign_key: [5; 32], box_key: [6; 32] };
    let swapped = Side { box_key: [9; 32], ..new };
    assert_ne!(link::sas(ACCOUNT, "al_1", &new, &old, &r_new, &r_old).unwrap(), link::sas(ACCOUNT, "al_1", &swapped, &old, &r_new, &r_old).unwrap());
}
